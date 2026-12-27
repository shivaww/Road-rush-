import struct
from typing import Any

MSG_STATE = 1
MSG_SNAPSHOT = 2
STATE_STRUCT = struct.Struct("<BIffffB")
SNAP_HDR_STRUCT = struct.Struct("<BIB")
SNAP_ENTRY_STRUCT = struct.Struct("<BffffB")

STATE_SIZE = STATE_STRUCT.size  # 22 bytes


def encode_state(
    client_ms: int, s: float, lat: float, yaw: float, speed: float, flags: int
) -> bytes:
    return STATE_STRUCT.pack(
        MSG_STATE, client_ms & 0xFFFFFFFF, s, lat, yaw, speed, flags & 0xFF
    )


def decode_state(data: bytes) -> dict[str, Any] | None:
    if len(data) != STATE_SIZE or data[0] != MSG_STATE:
        return None
    msg_type, client_ms, s, lat, yaw, speed, flags = STATE_STRUCT.unpack(data)
    return {
        "type": msg_type,
        "client_ms": client_ms,
        "s": s,
        "lat": lat,
        "yaw": yaw,
        "speed": speed,
        "flags": flags,
    }


def encode_snapshot(server_ms: int, players: list[dict[str, Any]]) -> bytes:
    parts = [SNAP_HDR_STRUCT.pack(MSG_SNAPSHOT, server_ms & 0xFFFFFFFF, len(players))]
    for p in players:
        parts.append(
            SNAP_ENTRY_STRUCT.pack(
                int(p["slot"]) & 0xFF,
                float(p["s"]),
                float(p["lat"]),
                float(p["yaw"]),
                float(p["speed"]),
                int(p["flags"]) & 0xFF,
            )
        )
    return b"".join(parts)


def decode_snapshot(data: bytes) -> dict[str, Any] | None:
    if len(data) < SNAP_HDR_STRUCT.size or data[0] != MSG_SNAPSHOT:
        return None
    msg_type, server_ms, count = SNAP_HDR_STRUCT.unpack_from(data, 0)
    expected = SNAP_HDR_STRUCT.size + count * SNAP_ENTRY_STRUCT.size
    if len(data) != expected:
        return None
    players: list[dict[str, Any]] = []
    offset = SNAP_HDR_STRUCT.size
    for _ in range(count):
        slot, s, lat, yaw, speed, flags = SNAP_ENTRY_STRUCT.unpack_from(data, offset)
        players.append(
            {
                "slot": slot,
                "s": s,
                "lat": lat,
                "yaw": yaw,
                "speed": speed,
                "flags": flags,
            }
        )
        offset += SNAP_ENTRY_STRUCT.size
    return {"type": msg_type, "server_ms": server_ms, "players": players}
