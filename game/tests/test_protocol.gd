extends RefCounted

const Protocol = preload("res://logic/protocol.gd")


func test_state_packet_exact_bytes() -> String:
	# Matches Python struct.pack("<BIffffB", 1, 123456, 512.5, -1.75, 0.25, 42.0, 9)
	var expected: PackedByteArray = PackedByteArray([
		1,
		64, 226, 1, 0,
		0, 32, 0, 68,
		0, 0, 224, 191,
		0, 0, 128, 62,
		0, 0, 40, 66,
		9
	])
	var encoded: PackedByteArray = Protocol.encode_state(123456, 512.5, -1.75, 0.25, 42.0, 9)
	if encoded != expected:
		return "bytes mismatch: %s vs %s" % [encoded, expected]
	var dec: Dictionary = Protocol.decode_state(encoded)
	if int(dec["client_ms"]) != 123456 or absf(float(dec["s"]) - 512.5) > 0.001 or int(dec["flags"]) != 9:
		return "decode mismatch: %s" % dec
	return ""


func test_snapshot_roundtrip() -> String:
	var players: Array[Dictionary] = [
		{"slot": 0, "s": 100.0, "lat": 1.75, "yaw": 0.0, "speed": 45.0, "flags": 16},
		{"slot": 2, "s": 95.5, "lat": -1.75, "yaw": -0.1, "speed": 40.0, "flags": 8},
	]
	var enc: PackedByteArray = Protocol.encode_snapshot(98765, players)
	if enc.size() != 6 + 2 * 18:
		return "bad size %d" % enc.size()
	var dec: Dictionary = Protocol.decode_snapshot(enc)
	if int(dec["server_ms"]) != 98765 or dec["players"].size() != 2:
		return "header mismatch"
	var p1: Dictionary = dec["players"][1]
	if int(p1["slot"]) != 2 or absf(float(p1["s"]) - 95.5) > 0.001 or int(p1["flags"]) != 8:
		return "entry mismatch"
	return ""
