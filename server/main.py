from __future__ import annotations

import asyncio
import json
import time
from collections import deque
from typing import Any

from fastapi import FastAPI, Header, HTTPException, WebSocket, WebSocketDisconnect
from fastapi.responses import HTMLResponse

from auth import delete_supabase_user, verify_user_token
from protocol import decode_state, encode_snapshot
from rooms import HARD_CAP_MS, Room, RoomManager, now_ms

APP_VERSION = 1
MAX_MSG_BYTES = 512
MAX_MSGS_PER_SEC = 30
SNAPSHOT_HZ = 15.0

app = FastAPI(title="Road Rush Multiplayer Server", version="1.0.0")
manager = RoomManager()
# room_code -> {slot: WebSocket}
connections: dict[str, dict[int, WebSocket]] = {}


@app.get("/health")
async def health() -> dict[str, bool]:
    return {"ok": True}


@app.get("/privacy", response_class=HTMLResponse)
async def privacy_page() -> str:
    return """<!doctype html>
<html><head><meta charset="utf-8"><title>Road Rush Privacy Policy</title></head>
<body style="font-family:sans-serif;max-width:720px;margin:40px auto;line-height:1.6;">
<h1>Road Rush — Privacy Policy</h1>
<p>Road Rush uses anonymous guest authentication to store your chosen display name and best solo race times for the leaderboard.</p>
<p>No location data, contacts, photos, or advertising identifiers are collected. Multiplayer room state is held in temporary memory only and discarded when the race ends.</p>
<p>You can delete your account and all saved times at any time inside Settings &rarr; Delete My Account.</p>
</body></html>"""


@app.get("/delete", response_class=HTMLResponse)
async def delete_page() -> str:
    return """<!doctype html>
<html><head><meta charset="utf-8"><title>Delete Account — Road Rush</title></head>
<body style="font-family:sans-serif;max-width:720px;margin:40px auto;line-height:1.6;">
<h1>Account Deletion Instructions</h1>
<p>To permanently delete your anonymous Road Rush account and all associated leaderboard times:</p>
<ol>
  <li>Open <strong>Road Rush</strong> on your Android device.</li>
  <li>Tap <strong>Settings</strong> (top right on the Main Menu).</li>
  <li>Scroll to the bottom and tap <strong>Delete My Account</strong> twice to confirm.</li>
</ol>
<p>Deletion is immediate and removes your profile and race times from the database.</p>
</body></html>"""


@app.delete("/account")
async def delete_account(authorization: str = Header(default="")) -> dict[str, bool]:
    token = authorization.replace("Bearer ", "").strip()
    user = await verify_user_token(token)
    if not user or not user.get("id"):
        raise HTTPException(status_code=401, detail="Invalid token")
    ok = await delete_supabase_user(str(user["id"]))
    if not ok:
        raise HTTPException(status_code=502, detail="Could not delete user")
    return {"deleted": True}


async def _send_json_safe(ws: WebSocket, payload: dict[str, Any]) -> None:
    try:
        await ws.send_text(json.dumps(payload))
    except Exception:
        pass


async def _broadcast_room_state(room: Room) -> None:
    conns = connections.get(room.code, {})
    for sl, ws in list(conns.items()):
        await _send_json_safe(ws, room.room_payload_for(sl))


async def _broadcast_json(code: str, payload: dict[str, Any]) -> None:
    conns = connections.get(code, {})
    for ws in list(conns.values()):
        await _send_json_safe(ws, payload)


async def _broadcast_bytes(code: str, data: bytes) -> None:
    conns = connections.get(code, {})
    for ws in list(conns.values()):
        try:
            await ws.send_bytes(data)
        except Exception:
            pass


async def _snapshot_loop() -> None:
    while True:
        await asyncio.sleep(1.0 / SNAPSHOT_HZ)
        t_ms = now_ms()
        # Prune silent players
        removed = manager.prune_silent()
        for code, sl in removed:
            conns = connections.get(code, {})
            ws = conns.pop(sl, None)
            if ws is not None:
                try:
                    await ws.close()
                except Exception:
                    pass
            room = manager.rooms.get(code)
            if room is not None:
                await _broadcast_room_state(room)
            else:
                connections.pop(code, None)

        # Broadcast snapshots and check ending / hard cap
        for code, room in list(manager.rooms.items()):
            if not room.started or room.results_sent:
                continue
            entries = room.snapshot_entries()
            if entries:
                pkt = encode_snapshot(t_ms, entries)
                await _broadcast_bytes(code, pkt)
            elapsed = t_ms - room.start_ms
            if (room.ending_sent and t_ms >= room.end_ms) or elapsed >= HARD_CAP_MS:
                room.results_sent = True
                await _broadcast_json(code, {"t": "results", "order": room.build_results_order()})


@app.on_event("startup")
async def on_startup() -> None:
    asyncio.create_task(_snapshot_loop())


@app.websocket("/ws")
async def ws_endpoint(ws: WebSocket) -> None:
    await ws.accept()
    authed = False
    user_id = ""
    player_name = "Driver"
    room_code: str | None = None
    slot: int = -1
    msg_times: deque[float] = deque()

    try:
        while True:
            msg = await ws.receive()
            if msg["type"] == "websocket.disconnect":
                break

            now_s = time.monotonic()
            msg_times.append(now_s)
            while msg_times and now_s - msg_times[0] > 1.0:
                msg_times.popleft()
            if len(msg_times) > MAX_MSGS_PER_SEC:
                await ws.close(code=1008)
                break

            raw_bytes = msg.get("bytes")
            raw_text = msg.get("text")

            if raw_bytes is not None:
                if len(raw_bytes) > MAX_MSG_BYTES:
                    continue
                if authed and room_code is not None and slot >= 0:
                    st = decode_state(raw_bytes)
                    if st is not None:
                        manager.update_state(room_code, slot, st)
                continue

            if raw_text is None or len(raw_text.encode("utf-8")) > MAX_MSG_BYTES:
                continue

            try:
                data = json.loads(raw_text)
            except json.JSONDecodeError:
                continue
            if not isinstance(data, dict):
                continue

            mtype = str(data.get("t", ""))

            if mtype == "ping":
                await _send_json_safe(ws, {"t": "pong", "c": int(data.get("c", 0)), "s": now_ms()})
                if room_code and slot >= 0 and room_code in manager.rooms and slot in manager.rooms[room_code].players:
                    manager.rooms[room_code].players[slot].last_seen = now_s
                continue

            if mtype == "hello":
                if int(data.get("v", 0)) != APP_VERSION:
                    await _send_json_safe(ws, {"t": "error", "code": "BAD_VERSION", "msg": "Please update the game"})
                    await ws.close()
                    break
                user = await verify_user_token(str(data.get("token", "")))
                if user is None:
                    await _send_json_safe(ws, {"t": "error", "code": "BAD_TOKEN", "msg": "Invalid session"})
                    await ws.close()
                    break
                authed = True
                user_id = str(user.get("id", "guest"))
                player_name = str(data.get("name", "Driver")).strip()[:16] or "Driver"
                continue

            if not authed:
                await _send_json_safe(ws, {"t": "error", "code": "BAD_TOKEN", "msg": "Send hello first"})
                continue

            if mtype == "create":
                if room_code is not None:
                    continue
                room, new_slot, err = manager.create_room(player_name, user_id)
                if err or room is None:
                    await _send_json_safe(ws, {"t": "error", "code": err, "msg": "Server full"})
                    continue
                room_code = room.code
                slot = new_slot
                connections.setdefault(room.code, {})[slot] = ws
                await _broadcast_room_state(room)

            elif mtype == "join":
                if room_code is not None:
                    continue
                code_in = str(data.get("code", ""))
                room, new_slot, err = manager.join_room(code_in, player_name, user_id)
                if err or room is None:
                    await _send_json_safe(ws, {"t": "error", "code": err, "msg": err})
                    continue
                room_code = room.code
                slot = new_slot
                connections.setdefault(room.code, {})[slot] = ws
                await _broadcast_room_state(room)

            elif mtype == "start":
                if room_code is None:
                    continue
                room, err = manager.start_room(room_code, slot)
                if err or room is None:
                    await _send_json_safe(ws, {"t": "error", "code": err, "msg": err})
                    continue
                await _broadcast_json(
                    room.code,
                    {"t": "start", "seed": room.seed, "start_ms": room.start_ms},
                )

            elif mtype == "finish":
                if room_code is None:
                    continue
                time_ms = int(data.get("time_ms", 0))
                ending_just, all_fin = manager.record_finish(room_code, slot, time_ms)
                room = manager.rooms.get(room_code)
                if room is None:
                    continue
                if ending_just:
                    await _broadcast_json(room.code, {"t": "ending", "end_ms": room.end_ms})
                if all_fin and not room.results_sent:
                    room.results_sent = True
                    await _broadcast_json(room.code, {"t": "results", "order": room.build_results_order()})

    except WebSocketDisconnect:
        pass
    finally:
        if room_code is not None and slot >= 0:
            conns = connections.get(room_code, {})
            conns.pop(slot, None)
            room = manager.leave_room(room_code, slot)
            if room is not None:
                await _broadcast_room_state(room)
            else:
                connections.pop(room_code, None)
