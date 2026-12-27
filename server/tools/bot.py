"""Localhost live WebSocket simulation: runs 1 host + 4 bots through a full race."""
from __future__ import annotations

import asyncio
import json
import sys
import time
from pathlib import Path

import websockets

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from protocol import decode_snapshot, encode_state


async def run_bot(
    url: str,
    name: str,
    is_host: bool,
    code_box: dict[str, str],
    ready_ev: asyncio.Event,
    speed_mps: float,
) -> dict:
    async with websockets.connect(url) as ws:
        await ws.send(json.dumps({"t": "hello", "v": 1, "token": f"dev-{name}", "name": name}))
        if is_host:
            await ws.send(json.dumps({"t": "create"}))
            msg = json.loads(await ws.recv())
            assert msg["t"] == "room"
            code_box["code"] = msg["code"]
            ready_ev.set()
            # Wait until 5 players have joined
            while len(msg["players"]) < 5:
                msg = json.loads(await ws.recv())
            await ws.send(json.dumps({"t": "start"}))
        else:
            await ready_ev.wait()
            await ws.send(json.dumps({"t": "join", "code": code_box["code"]}))

        # Wait for start
        while True:
            raw = await ws.recv()
            if isinstance(raw, str):
                m = json.loads(raw)
                if m["t"] == "start":
                    break

        # Drive at 15 Hz for ~1.2 s (fast-forwarded s for quick localhost verification)
        snapshots_seen = 0
        s = 0.0
        for step in range(18):
            s = min(8095.0, s + 460.0)
            pkt = encode_state(int(time.monotonic() * 1000), s, -1.75, 0.0, speed_mps, 0)
            await ws.send(pkt)
            await asyncio.sleep(1.0 / 15.0)
            try:
                while True:
                    raw = await asyncio.wait_for(ws.recv(), timeout=0.005)
                    if isinstance(raw, bytes) and decode_snapshot(raw) is not None:
                        snapshots_seen += 1
            except asyncio.TimeoutError:
                pass

        # Report valid finish time (>= 140000 ms)
        finish_ms = int(8095.0 / speed_mps * 1000.0)
        await ws.send(json.dumps({"t": "finish", "time_ms": finish_ms}))

        results = None
        while results is None:
            raw = await asyncio.wait_for(ws.recv(), timeout=5.0)
            if isinstance(raw, bytes):
                if decode_snapshot(raw) is not None:
                    snapshots_seen += 1
            else:
                m = json.loads(raw)
                if m["t"] == "results":
                    results = m["order"]
        return {"name": name, "snapshots": snapshots_seen, "results": results}


async def simulate_5_player_race(url: str = "ws://127.0.0.1:8000/ws") -> None:
    code_box: dict[str, str] = {}
    ready_ev = asyncio.Event()
    speeds = [48.0, 44.0, 46.0, 42.0, 45.0]
    tasks = [
        run_bot(url, f"Player{i+1}", i == 0, code_box, ready_ev, speeds[i])
        for i in range(5)
    ]
    outcomes = await asyncio.gather(*tasks)
    print(f"Room {code_box['code']} finished with 5 live WebSocket clients!")
    for o in outcomes:
        print(f"  {o['name']}: received {o['snapshots']} binary snapshots")
    print("  Final ranking:", outcomes[0]["results"])
    assert len(outcomes[0]["results"]) == 5
    assert [r["slot"] for r in outcomes[0]["results"]] == [0, 2, 4, 1, 3]
    assert all(o["snapshots"] > 0 for o in outcomes)


if __name__ == "__main__":
    target = sys.argv[1] if len(sys.argv) > 1 else "ws://127.0.0.1:8000/ws"
    asyncio.run(simulate_5_player_race(target))
