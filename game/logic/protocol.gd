extends RefCounted

const MSG_STATE: int = 1
const MSG_SNAPSHOT: int = 2
const STATE_SIZE: int = 22
const SNAPSHOT_HEADER_SIZE: int = 6
const SNAPSHOT_ENTRY_SIZE: int = 18

const FLAG_BRAKING: int = 1
const FLAG_FINISHED: int = 2
const FLAG_CRASHED: int = 4
const FLAG_DRIFTING: int = 8
const FLAG_BOOSTING: int = 16


static func encode_state(client_ms: int, s: float, lat: float, yaw: float, speed: float, flags: int) -> PackedByteArray:
	var buf := PackedByteArray()
	buf.resize(STATE_SIZE)
	buf.encode_u8(0, MSG_STATE)
	buf.encode_u32(1, client_ms)
	buf.encode_float(5, s)
	buf.encode_float(9, lat)
	buf.encode_float(13, yaw)
	buf.encode_float(17, speed)
	buf.encode_u8(21, flags & 0xFF)
	return buf


static func decode_state(buf: PackedByteArray) -> Dictionary:
	if buf.size() != STATE_SIZE or buf.decode_u8(0) != MSG_STATE:
		return {}
	return {
		"type": MSG_STATE,
		"client_ms": buf.decode_u32(1),
		"s": buf.decode_float(5),
		"lat": buf.decode_float(9),
		"yaw": buf.decode_float(13),
		"speed": buf.decode_float(17),
		"flags": buf.decode_u8(21),
	}


static func encode_snapshot(server_ms: int, players: Array[Dictionary]) -> PackedByteArray:
	var count: int = players.size()
	var buf := PackedByteArray()
	buf.resize(SNAPSHOT_HEADER_SIZE + count * SNAPSHOT_ENTRY_SIZE)
	buf.encode_u8(0, MSG_SNAPSHOT)
	buf.encode_u32(1, server_ms)
	buf.encode_u8(5, count)
	var offset: int = SNAPSHOT_HEADER_SIZE
	for p in players:
		var slot: int = p["slot"]
		var s: float = p["s"]
		var lat: float = p["lat"]
		var yaw: float = p["yaw"]
		var speed: float = p["speed"]
		var flags: int = p["flags"]
		buf.encode_u8(offset, slot)
		buf.encode_float(offset + 1, s)
		buf.encode_float(offset + 5, lat)
		buf.encode_float(offset + 9, yaw)
		buf.encode_float(offset + 13, speed)
		buf.encode_u8(offset + 17, flags & 0xFF)
		offset += SNAPSHOT_ENTRY_SIZE
	return buf


static func decode_snapshot(buf: PackedByteArray) -> Dictionary:
	if buf.size() < SNAPSHOT_HEADER_SIZE or buf.decode_u8(0) != MSG_SNAPSHOT:
		return {}
	var server_ms: int = buf.decode_u32(1)
	var count: int = buf.decode_u8(5)
	if buf.size() != SNAPSHOT_HEADER_SIZE + count * SNAPSHOT_ENTRY_SIZE:
		return {}
	var players: Array[Dictionary] = []
	var offset: int = SNAPSHOT_HEADER_SIZE
	for _i in range(count):
		players.append({
			"slot": buf.decode_u8(offset),
			"s": buf.decode_float(offset + 1),
			"lat": buf.decode_float(offset + 5),
			"yaw": buf.decode_float(offset + 9),
			"speed": buf.decode_float(offset + 13),
			"flags": buf.decode_u8(offset + 17),
		})
		offset += SNAPSHOT_ENTRY_SIZE
	return {
		"type": MSG_SNAPSHOT,
		"server_ms": server_ms,
		"players": players,
	}
