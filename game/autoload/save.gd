extends Node

const SETTINGS_PATH: String = "user://settings.cfg"
const SESSION_PATH: String = "user://session.cfg"

var volume: float = 0.85
var vibration: bool = true
var graphics: int = 1 # 0=Low, 1=Medium, 2=High
var benchmark_done: bool = false
var swap_controls: bool = false
var camera_view: int = 0 # 0=CHASE, 1=HOOD, 2=COCKPIT
var car_color: int = 0
var player_name: String = "Driver"
var best_solo_time: float = 0.0
var best_solo_stars: int = 0
var seen_hints: bool = false

var access_token: String = ""
var refresh_token: String = ""
var user_id: String = ""


func _ready() -> void:
	load_all()
	apply_audio_volume()


func load_all() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		volume = float(cfg.get_value("audio", "volume", 0.85))
		vibration = bool(cfg.get_value("controls", "vibration", true))
		swap_controls = bool(cfg.get_value("controls", "swap_controls", false))
		graphics = clampi(int(cfg.get_value("video", "graphics", 1)), 0, 2)
		benchmark_done = bool(cfg.get_value("video", "benchmark_done", false))
		camera_view = clampi(int(cfg.get_value("video", "camera_view", 0)), 0, 2)
		car_color = clampi(int(cfg.get_value("profile", "car_color", 0)), 0, 4)
		player_name = str(cfg.get_value("profile", "player_name", "Driver"))
		best_solo_time = float(cfg.get_value("progress", "best_solo_time", 0.0))
		best_solo_stars = int(cfg.get_value("progress", "best_solo_stars", 0))
		seen_hints = bool(cfg.get_value("progress", "seen_hints", false))

	var scfg := ConfigFile.new()
	if scfg.load(SESSION_PATH) == OK:
		refresh_token = str(scfg.get_value("auth", "refresh_token", ""))
		user_id = str(scfg.get_value("auth", "user_id", ""))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("controls", "vibration", vibration)
	cfg.set_value("controls", "swap_controls", swap_controls)
	cfg.set_value("video", "graphics", graphics)
	cfg.set_value("video", "benchmark_done", benchmark_done)
	cfg.set_value("video", "camera_view", camera_view)
	cfg.set_value("profile", "car_color", car_color)
	cfg.set_value("profile", "player_name", player_name)
	cfg.set_value("progress", "best_solo_time", best_solo_time)
	cfg.set_value("progress", "best_solo_stars", best_solo_stars)
	cfg.set_value("progress", "seen_hints", seen_hints)
	cfg.save(SETTINGS_PATH)
	apply_audio_volume()


func save_session() -> void:
	var scfg := ConfigFile.new()
	scfg.set_value("auth", "refresh_token", refresh_token)
	scfg.set_value("auth", "user_id", user_id)
	scfg.save(SESSION_PATH)


func clear_session() -> void:
	access_token = ""
	refresh_token = ""
	user_id = ""
	if FileAccess.file_exists(SESSION_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SESSION_PATH))


func record_solo_win(time_sec: float, stars: int) -> void:
	if best_solo_time <= 0.0 or time_sec < best_solo_time:
		best_solo_time = time_sec
	if stars > best_solo_stars:
		best_solo_stars = stars
	save_settings()


func apply_audio_volume() -> void:
	var bus_idx: int = AudioServer.get_bus_index("Master")
	if bus_idx >= 0:
		AudioServer.set_bus_mute(bus_idx, volume <= 0.01)
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(maxf(volume, 0.001)))


func vibrate(ms: int = 20) -> void:
	if vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
