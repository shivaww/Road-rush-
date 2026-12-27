extends Node

const Protocol = preload("res://logic/protocol.gd")

signal connected_ok
signal waking_server
signal connection_failed(msg: String)
signal room_updated(code: String, slot: int, host: int, players: Array)
signal race_starting(seed_val: int, start_ms: int)
signal ending_received(end_ms: int)
signal results_received(order: Array)
signal error_received(code: String, msg: String)

const WAKE_RETRY_LIMIT: float = 90.0
const SEND_INTERVAL: float = 1.0 / 15.0
const INTERP_DELAY_MS: int = 150

var ws: WebSocketPeer = WebSocketPeer.new()
var is_connected_ws: bool = false
var _connecting: bool = false
var _wake_elapsed: float = 0.0
var _retry_timer: float = 0.0
var _send_accum: float = 0.0

var clock_offset_ms: float = 0.0
var _best_rtt: float = 999999.0
var _pings_sent: int = 0
var _ping_timer: float = 0.0

# Remote snapshots ring buffer: Array of {"server_ms": int, "players": Array}
var snapshots: Array[Dictionary] = []
var room_code: String = ""
var my_slot: int = 0
var host_slot: int = 0


func connect_to_server() -> void:
	_connecting = true
	_wake_elapsed = 0.0
	_retry_timer = 0.0
	_best_rtt = 999999.0
	_pings_sent = 0
	snapshots.clear()
	waking_server.emit()
	_open_ws()


func _open_ws() -> void:
	ws = WebSocketPeer.new()
	ws.connect_to_url(Config.SERVER_WS_URL)


func disconnect_from_server() -> void:
	_connecting = false
	is_connected_ws = false
	ws.close()


func _process(delta: float) -> void:
	if not _connecting and not is_connected_ws:
		return
	ws.poll()
	var st: WebSocketPeer.State = ws.get_ready_state()

	if st == WebSocketPeer.STATE_OPEN:
		if not is_connected_ws:
			is_connected_ws = true
			_connecting = false
			send_json({"t": "hello", "v": Config.APP_VERSION, "token": Save.access_token, "name": Save.player_name})
			connected_ok.emit()
		_poll_packets()
		if _pings_sent < 5:
			_ping_timer += delta
			if _ping_timer >= 0.25:
				_ping_timer = 0.0
				_pings_sent += 1
				send_json({"t": "ping", "c": Time.get_ticks_msec()})
	elif st == WebSocketPeer.STATE_CLOSED:
		if _connecting:
			_wake_elapsed += delta
			_retry_timer += delta
			if _wake_elapsed >= WAKE_RETRY_LIMIT:
				_connecting = false
				connection_failed.emit("Connection lost")
			elif _retry_timer >= 3.0:
				_retry_timer = 0.0
				_open_ws()
		elif is_connected_ws:
			is_connected_ws = false
			connection_failed.emit("Connection lost")


func _poll_packets() -> void:
	while ws.get_available_packet_count() > 0:
		var pkt: PackedByteArray = ws.get_packet()
		if ws.was_string_packet():
			var text: String = pkt.get_string_from_utf8()
			var data: Variant = JSON.parse_string(text)
			if data is Dictionary:
				_handle_json(data)
		else:
			var snap: Dictionary = Protocol.decode_snapshot(pkt)
			if not snap.is_empty():
				snapshots.append(snap)
				if snapshots.size() > 30:
					snapshots.pop_front()


func _handle_json(msg: Dictionary) -> void:
	var t: String = str(msg.get("t", ""))
	match t:
		"room":
			room_code = str(msg.get("code", ""))
			my_slot = int(msg.get("slot", 0))
			host_slot = int(msg.get("host", 0))
			var players: Array = msg.get("players", [])
			room_updated.emit(room_code, my_slot, host_slot, players)
		"start":
			race_starting.emit(int(msg.get("seed", 1)), int(msg.get("start_ms", 0)))
		"pong":
			var c_ms: int = int(msg.get("c", 0))
			var s_ms: int = int(msg.get("s", 0))
			var now_ms: int = Time.get_ticks_msec()
			var rtt: float = float(now_ms - c_ms)
			if rtt < _best_rtt:
				_best_rtt = rtt
				clock_offset_ms = float(s_ms) + rtt * 0.5 - float(now_ms)
		"ending":
			ending_received.emit(int(msg.get("end_ms", 0)))
		"results":
			results_received.emit(msg.get("order", []))
		"error":
			error_received.emit(str(msg.get("code", "")), str(msg.get("msg", "")))


func send_json(d: Dictionary) -> void:
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(d))


func create_room() -> void:
	send_json({"t": "create"})


func join_room(code: String) -> void:
	send_json({"t": "join", "code": code.to_upper()})


func request_start() -> void:
	send_json({"t": "start"})


func send_finish(time_ms: int) -> void:
	send_json({"t": "finish", "time_ms": time_ms})


func send_state_throttled(delta: float, s: float, lat: float, yaw: float, speed: float, flags: int) -> void:
	if not is_connected_ws:
		return
	_send_accum += delta
	if _send_accum < SEND_INTERVAL:
		return
	_send_accum = 0.0
	var pkt: PackedByteArray = Protocol.encode_state(Time.get_ticks_msec(), s, lat, yaw, speed, flags)
	ws.send(pkt)


func get_interpolated_players() -> Dictionary:
	# Draw remote cars 150 ms in the past
	var out: Dictionary = {}
	if snapshots.size() < 2:
		if snapshots.size() == 1:
			for p in snapshots[0]["players"]:
				out[int(p["slot"])] = p
		return out
	var render_ms: float = float(Time.get_ticks_msec()) + clock_offset_ms - float(INTERP_DELAY_MS)
	var a: Dictionary = snapshots[0]
	var b: Dictionary = snapshots[snapshots.size() - 1]
	for i in range(snapshots.size() - 1):
		var s0: float = float(snapshots[i]["server_ms"])
		var s1: float = float(snapshots[i + 1]["server_ms"])
		if s0 <= render_ms and render_ms <= s1:
			a = snapshots[i]
			b = snapshots[i + 1]
			break
	var t0: float = float(a["server_ms"])
	var t1: float = float(b["server_ms"])
	var alpha: float = clampf((render_ms - t0) / maxf(t1 - t0, 1.0), 0.0, 1.0)
	var map_a: Dictionary = {}
	for p in a["players"]:
		map_a[int(p["slot"])] = p
	for pb in b["players"]:
		var sl: int = int(pb["slot"])
		if map_a.has(sl):
			var pa: Dictionary = map_a[sl]
			out[sl] = {
				"slot": sl,
				"s": lerpf(float(pa["s"]), float(pb["s"]), alpha),
				"lat": lerpf(float(pa["lat"]), float(pb["lat"]), alpha),
				"yaw": lerpf(float(pa["yaw"]), float(pb["yaw"]), alpha),
				"speed": lerpf(float(pa["speed"]), float(pb["speed"]), alpha),
				"flags": int(pb["flags"]),
			}
		else:
			out[sl] = pb
	return out
