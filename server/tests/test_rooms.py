import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from fastapi.testclient import TestClient
import main
from protocol import encode_state
from rooms import MAX_PLAYERS, MAX_ROOMS, RoomManager


def test_room_lifecycle_and_limits() -> None:
    mgr = RoomManager()
    room, slot, err = mgr.create_room("Ravi", "u1")
    assert err == "" and room is not None and slot == 0
    assert len(room.code) == 4
    assert "I" not in room.code and "O" not in room.code

    # Join up to MAX_PLAYERS
    for i in range(1, MAX_PLAYERS):
        r2, sl, e2 = mgr.join_room(room.code, f"P{i}", f"u{i+1}")
        assert e2 == "" and r2 is not None and sl == i

    # 6th player rejected
    _, _, e_full = mgr.join_room(room.code, "Extra", "u6")
    assert e_full == "ROOM_FULL"

    # Host leaves -> lowest remaining slot (1) becomes host
    r_after = mgr.leave_room(room.code, 0)
    assert r_after is not None and r_after.host_slot == 1

    # Non-host cannot start
    _, e_nh = mgr.start_room(room.code, 2)
    assert e_nh == "NOT_HOST"

    # Host starts
    r_st, e_st = mgr.start_room(room.code, 1)
    assert e_st == "" and r_st is not None and r_st.started

    # Reject finish below 140000 ms
    ending, all_fin = mgr.record_finish(room.code, 1, 139000)
    assert not ending and not all_fin and not r_st.players[1].finished

    # Valid finish triggers ending
    ending, all_fin = mgr.record_finish(room.code, 1, 218210)
    assert ending and not all_fin and r_st.players[1].finished

    # Empty room deleted
    for sl in list(r_st.players.keys()):
        mgr.leave_room(room.code, sl)
    assert room.code not in mgr.rooms


def test_max_20_rooms() -> None:
    mgr = RoomManager()
    for i in range(MAX_ROOMS):
        r, _, err = mgr.create_room(f"H{i}", f"u{i}")
        assert err == "" and r is not None
    _, _, err = mgr.create_room("Overflow", "u99")
    assert err == "ROOM_FULL"


def test_http_endpoints() -> None:
    client = TestClient(main.app)
    r = client.get("/health")
    assert r.status_code == 200 and r.json() == {"ok": True}
    assert client.get("/privacy").status_code == 200
    assert client.get("/delete").status_code == 200


def test_five_fake_clients_full_race() -> None:
    main.manager.rooms.clear()
    main.connections.clear()
    client = TestClient(main.app)

    with client.websocket_connect("/ws") as ws0:
        ws0.send_json({"t": "hello", "v": 1, "token": "t0", "name": "Host"})
        ws0.send_json({"t": "create"})
        msg = ws0.receive_json()
        assert msg["t"] == "room" and msg["slot"] == 0
        code = msg["code"]

        with (
            client.websocket_connect("/ws") as ws1,
            client.websocket_connect("/ws") as ws2,
            client.websocket_connect("/ws") as ws3,
            client.websocket_connect("/ws") as ws4,
        ):
            others = [ws1, ws2, ws3, ws4]
            for idx, ws in enumerate(others, start=1):
                ws.send_json({"t": "hello", "v": 1, "token": f"t{idx}", "name": f"Bot{idx}"})
                ws.send_json({"t": "join", "code": code})
                # Drain room broadcasts
                got_room = ws.receive_json()
                assert got_room["t"] == "room" and got_room["slot"] == idx

            # Host starts the race
            ws0.send_json({"t": "start"})
            all_ws = [ws0, ws1, ws2, ws3, ws4]

            # Verify each client receives start (draining prior room updates)
            for ws in all_ws:
                while True:
                    m = ws.receive_json()
                    if m["t"] == "start":
                        assert "seed" in m and "start_ms" in m
                        break

            # Each client sends binary STATE packets and finishes
            finish_times = [195100, 207200, 201300, 219400, 212500]
            for idx, ws in enumerate(all_ws):
                ws.send_bytes(encode_state(1000 + idx, 1500.0 + idx * 10, 1.75, 0.0, 48.0, 0))
                ws.send_json({"t": "finish", "time_ms": finish_times[idx]})

            # Host receives ending + results ordered by time_ms
            got_results = None
            for _ in range(10):
                m = ws0.receive_json()
                if m["t"] == "results":
                    got_results = m["order"]
                    break
            assert got_results is not None
            assert [r["slot"] for r in got_results] == [0, 2, 1, 4, 3]
