from __future__ import annotations

import random
import time
from dataclasses import dataclass, field
from typing import Any

CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ"  # No I or O
MAX_PLAYERS = 5
MAX_ROOMS = 20
MIN_FINISH_MS = 140000
END_COUNTDOWN_MS = 20000
HARD_CAP_MS = 360000
SILENT_TIMEOUT_S = 30.0
START_LEAD_MS = 2000


def now_ms() -> int:
    return int(time.monotonic() * 1000)


@dataclass
class PlayerState:
    slot: int
    name: str
    user_id: str
    s: float = 0.0
    lat: float = 0.0
    yaw: float = 0.0
    speed: float = 0.0
    flags: int = 0
    finished: bool = False
    finish_ms: int = 0
    last_seen: float = field(default_factory=time.monotonic)


@dataclass
class Room:
    code: str
    host_slot: int
    players: dict[int, PlayerState] = field(default_factory=dict)
    started: bool = False
    seed: int = 0
    start_ms: int = 0
    ending_sent: bool = False
    end_ms: int = 0
    results_sent: bool = False

    def next_free_slot(self) -> int | None:
        for sl in range(MAX_PLAYERS):
            if sl not in self.players:
                return sl
        return None

    def room_payload_for(self, slot: int) -> dict[str, Any]:
        plist = [
            {"slot": p.slot, "name": p.name}
            for p in sorted(self.players.values(), key=lambda x: x.slot)
        ]
        return {
            "t": "room",
            "code": self.code,
            "slot": slot,
            "host": self.host_slot,
            "players": plist,
        }

    def snapshot_entries(self) -> list[dict[str, Any]]:
        return [
            {
                "slot": p.slot,
                "s": p.s,
                "lat": p.lat,
                "yaw": p.yaw,
                "speed": p.speed,
                "flags": p.flags,
            }
            for p in sorted(self.players.values(), key=lambda x: x.slot)
        ]

    def build_results_order(self) -> list[dict[str, Any]]:
        finished = sorted(
            [p for p in self.players.values() if p.finished],
            key=lambda x: x.finish_ms,
        )
        dnf = sorted(
            [p for p in self.players.values() if not p.finished],
            key=lambda x: -x.s,
        )
        order = [{"slot": p.slot, "time_ms": p.finish_ms} for p in finished]
        order.extend([{"slot": p.slot, "time_ms": 0, "dnf_s": round(p.s, 1)} for p in dnf])
        return order


class RoomManager:
    def __init__(self) -> None:
        self.rooms: dict[str, Room] = {}

    def _gen_code(self) -> str:
        for _ in range(100):
            code = "".join(random.choice(CODE_ALPHABET) for _ in range(4))
            if code not in self.rooms:
                return code
        raise RuntimeError("No free room codes")

    def create_room(self, name: str, user_id: str) -> tuple[Room | None, int, str]:
        if len(self.rooms) >= MAX_ROOMS:
            return None, -1, "ROOM_FULL"
        code = self._gen_code()
        room = Room(code=code, host_slot=0)
        room.players[0] = PlayerState(slot=0, name=name[:16] or "Driver", user_id=user_id)
        self.rooms[code] = room
        return room, 0, ""

    def join_room(self, code: str, name: str, user_id: str) -> tuple[Room | None, int, str]:
        code = code.upper().strip()
        room = self.rooms.get(code)
        if room is None:
            return None, -1, "NO_ROOM"
        if room.started:
            return None, -1, "ALREADY_STARTED"
        slot = room.next_free_slot()
        if slot is None:
            return None, -1, "ROOM_FULL"
        room.players[slot] = PlayerState(slot=slot, name=name[:16] or "Driver", user_id=user_id)
        return room, slot, ""

    def start_room(self, code: str, slot: int) -> tuple[Room | None, str]:
        room = self.rooms.get(code)
        if room is None:
            return None, "NO_ROOM"
        if room.host_slot != slot:
            return None, "NOT_HOST"
        if room.started:
            return None, "ALREADY_STARTED"
        if len(room.players) < 2:
            return None, "NEED_2_PLAYERS"
        room.started = True
        room.seed = random.randint(1, 999999)
        room.start_ms = now_ms() + START_LEAD_MS
        return room, ""

    def update_state(self, code: str, slot: int, st: dict[str, Any]) -> None:
        room = self.rooms.get(code)
        if room is None or slot not in room.players:
            return
        p = room.players[slot]
        p.s = float(st["s"])
        p.lat = float(st["lat"])
        p.yaw = float(st["yaw"])
        p.speed = float(st["speed"])
        p.flags = int(st["flags"])
        p.last_seen = time.monotonic()

    def record_finish(self, code: str, slot: int, time_ms: int) -> tuple[bool, bool]:
        """Returns (ending_just_triggered, all_finished)."""
        room = self.rooms.get(code)
        if room is None or not room.started or slot not in room.players:
            return False, False
        if time_ms < MIN_FINISH_MS:
            return False, False
        p = room.players[slot]
        if p.finished:
            return False, False
        p.finished = True
        p.finish_ms = time_ms
        p.last_seen = time.monotonic()

        ending_just = False
        if not room.ending_sent:
            room.ending_sent = True
            room.end_ms = now_ms() + END_COUNTDOWN_MS
            ending_just = True

        all_fin = all(pl.finished for pl in room.players.values())
        return ending_just, all_fin

    def leave_room(self, code: str, slot: int) -> Room | None:
        room = self.rooms.get(code)
        if room is None:
            return None
        room.players.pop(slot, None)
        if not room.players:
            self.rooms.pop(code, None)
            return None
        if room.host_slot == slot:
            room.host_slot = min(room.players.keys())
        return room

    def prune_silent(self, now_s: float | None = None) -> list[tuple[str, int]]:
        t = time.monotonic() if now_s is None else now_s
        removed: list[tuple[str, int]] = []
        for code in list(self.rooms.keys()):
            room = self.rooms[code]
            for sl in list(room.players.keys()):
                if t - room.players[sl].last_seen > SILENT_TIMEOUT_S:
                    removed.append((code, sl))
                    self.leave_room(code, sl)
        return removed
