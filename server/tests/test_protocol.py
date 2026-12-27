import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from protocol import decode_snapshot, decode_state, encode_snapshot, encode_state


def test_state_exact_bytes_matches_gdscript() -> None:
    # Exact same byte vector verified in game/tests/test_protocol.gd
    expected = bytes(
        [
            1,
            64, 226, 1, 0,
            0, 32, 0, 68,
            0, 0, 224, 191,
            0, 0, 128, 62,
            0, 0, 40, 66,
            9,
        ]
    )
    encoded = encode_state(123456, 512.5, -1.75, 0.25, 42.0, 9)
    assert encoded == expected
    dec = decode_state(encoded)
    assert dec is not None
    assert dec["client_ms"] == 123456
    assert abs(dec["s"] - 512.5) < 1e-4
    assert abs(dec["lat"] - (-1.75)) < 1e-4
    assert dec["flags"] == 9


def test_snapshot_roundtrip() -> None:
    players = [
        {"slot": 0, "s": 100.0, "lat": 1.75, "yaw": 0.0, "speed": 45.0, "flags": 16},
        {"slot": 2, "s": 95.5, "lat": -1.75, "yaw": -0.1, "speed": 40.0, "flags": 8},
    ]
    enc = encode_snapshot(98765, players)
    assert len(enc) == 6 + 2 * 18
    dec = decode_snapshot(enc)
    assert dec is not None
    assert dec["server_ms"] == 98765
    assert len(dec["players"]) == 2
    assert dec["players"][1]["slot"] == 2
    assert abs(dec["players"][1]["s"] - 95.5) < 1e-4
    assert dec["players"][1]["flags"] == 8
