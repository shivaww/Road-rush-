extends Node

const SOUNDS: Dictionary = {
	"engine_idle": {"file": "engine_idle.wav", "bus": "SFX", "db": -10.0, "loop": true},
	"engine_drive": {"file": "engine_drive.wav", "bus": "SFX", "db": -10.0, "loop": true},
	"tyre_screech": {"file": "tyre_screech.wav", "bus": "SFX", "db": -8.0, "loop": true},
	"brake": {"file": "brake.wav", "bus": "SFX", "db": -8.0, "loop": false},
	"boost": {"file": "boost.wav", "bus": "SFX", "db": -5.0, "loop": false},
	"pass": {"file": "pass.wav", "bus": "SFX", "db": -6.0, "loop": false},
	"close": {"file": "close.wav", "bus": "UI", "db": -4.0, "loop": false},
	"crash_big": {"file": "crash_big.wav", "bus": "SFX", "db": 0.0, "loop": false},
	"crash_small": {"file": "crash_small.wav", "bus": "SFX", "db": -1.0, "loop": false},
	"scrape": {"file": "scrape.wav", "bus": "SFX", "db": -8.0, "loop": true},
	"horn_car": {"file": "horn_car.wav", "bus": "SFX", "db": -4.0, "loop": false},
	"horn_truck": {"file": "horn_truck.wav", "bus": "SFX", "db": -4.0, "loop": false},
	"horn_auto": {"file": "horn_auto.wav", "bus": "SFX", "db": -4.0, "loop": false},
	"beep": {"file": "beep.wav", "bus": "UI", "db": -6.0, "loop": false},
	"go": {"file": "go.wav", "bus": "UI", "db": -4.0, "loop": false},
	"crowd": {"file": "crowd.wav", "bus": "Ambient", "db": -14.0, "loop": true},
	"win": {"file": "win.wav", "bus": "UI", "db": -5.0, "loop": false},
	"lose": {"file": "lose.wav", "bus": "UI", "db": -6.0, "loop": false},
	"click": {"file": "click.wav", "bus": "UI", "db": -8.0, "loop": false},
	"join": {"file": "join.wav", "bus": "UI", "db": -6.0, "loop": false},
	"ambient_city": {"file": "ambient_city.wav", "bus": "Ambient", "db": -18.0, "loop": true},
	"ambient_rural": {"file": "ambient_rural.wav", "bus": "Ambient", "db": -18.0, "loop": true},
}

const MAX_VOICES: int = 8

var _streams: Dictionary = {}
var _loops: Dictionary = {}
var _loop_targets: Dictionary = {}
var _oneshots: Array[AudioStreamPlayer] = []
var _warned: Dictionary = {}


func _ready() -> void:
	for key in SOUNDS.keys():
		var info: Dictionary = SOUNDS[key]
		var path: String = "res://audio/" + String(info["file"])
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path)
			if stream is AudioStreamWAV and bool(info["loop"]):
				var wav: AudioStreamWAV = stream.duplicate()
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_begin = 0
				wav.loop_end = wav.data.size() / 2
				_streams[key] = wav
			else:
				_streams[key] = stream
		else:
			if not _warned.has(key):
				_warned[key] = true
				push_warning("SFX missing: " + path)

		if bool(info["loop"]) and _streams.has(key):
			var p := AudioStreamPlayer.new()
			p.stream = _streams[key]
			p.bus = String(info["bus"])
			p.volume_db = -60.0
			add_child(p)
			_loops[key] = p
			_loop_targets[key] = -60.0

	for _i in range(MAX_VOICES):
		var op := AudioStreamPlayer.new()
		op.bus = "SFX"
		add_child(op)
		_oneshots.append(op)


func _process(delta: float) -> void:
	var step_db: float = 360.0 * delta # ~0.1s smooth fade
	for key in _loops.keys():
		var p: AudioStreamPlayer = _loops[key]
		var target: float = _loop_targets[key]
		if target > -55.0:
			if not p.playing:
				p.volume_db = -55.0
				p.play()
			p.volume_db = move_toward(p.volume_db, target, step_db)
		else:
			if p.playing:
				p.volume_db = move_toward(p.volume_db, -60.0, step_db)
				if p.volume_db <= -58.0:
					p.stop()


func play_oneshot(key: String, priority: bool = false, pitch: float = 1.0) -> void:
	if not _streams.has(key):
		return
	var info: Dictionary = SOUNDS[key]
	var chosen: AudioStreamPlayer = null
	for p in _oneshots:
		if not p.playing:
			chosen = p
			break
	if chosen == null and priority:
		chosen = _oneshots[0]
	if chosen == null:
		return
	chosen.stream = _streams[key]
	chosen.bus = String(info["bus"])
	chosen.volume_db = float(info["db"])
	chosen.pitch_scale = pitch
	chosen.play()


func update_engine(speed: float, active: bool) -> void:
	if not active:
		_loop_targets["engine_idle"] = -60.0
		_loop_targets["engine_drive"] = -60.0
		return
	var blend: float = clampf((speed - 1.5) / 4.0, 0.0, 1.0)
	_loop_targets["engine_idle"] = lerpf(-10.0, -55.0, blend)
	_loop_targets["engine_drive"] = lerpf(-55.0, -10.0, blend)
	if _loops.has("engine_drive"):
		var drv: AudioStreamPlayer = _loops["engine_drive"]
		drv.pitch_scale = clampf(0.7 + (speed / 50.0) * 1.1, 0.7, 1.85)


func set_loop_active(key: String, active: bool) -> void:
	if not _loops.has(key):
		return
	var info: Dictionary = SOUNDS[key]
	_loop_targets[key] = float(info["db"]) if active else -60.0


func update_ambience(zone: String, s: float, active: bool) -> void:
	if not active:
		set_loop_active("ambient_city", false)
		set_loop_active("ambient_rural", false)
		set_loop_active("crowd", false)
		return
	var is_rural: bool = zone == "hills" or zone == "river" or zone == "s_bends" or zone == "viaduct"
	set_loop_active("ambient_city", not is_rural)
	set_loop_active("ambient_rural", is_rural)
	set_loop_active("crowd", s < 100.0 or s > 7950.0)


func stop_all_loops() -> void:
	for key in _loops.keys():
		_loop_targets[key] = -60.0
		var p: AudioStreamPlayer = _loops[key]
		p.stop()
