extends RefCounted

const Track = preload("res://logic/track.gd")
const CarModel = preload("res://logic/car_model.gd")
const Traffic = preload("res://logic/traffic.gd")

enum State { LOADING, INTRO, COUNTDOWN, RACING, FINISHING, RESULT, PAUSED }

const START_CLOCK: float = 55.0
const STAR_3_TIME: float = 225.0
const STAR_2_TIME: float = 255.0
const ONLINE_HARD_CAP: float = 360.0
const INTRO_DURATION: float = 2.0
const COUNTDOWN_DURATION: float = 3.0
const FINISH_COAST_DURATION: float = 1.5
const HIT_COOLDOWN: float = 1.2
const PLAYER_LEN: float = 4.2
const PLAYER_WID: float = 1.9
const ONLINE_START_LATS: Array[float] = [-6.0, -3.0, 0.0, 3.0, 6.0]

var state: State = State.LOADING
var is_online: bool = false
var race_seed: int = 1
var state_time: float = 0.0
var race_time: float = 0.0
var clock_left: float = START_CLOCK
var next_checkpoint_idx: int = 0
var finish_time: float = 0.0
var won: bool = false
var stars: int = 0
var overtakes: int = 0
var close_overtakes: int = 0
var hit_cooldown: float = 0.0
var countdown_number: int = 3

var car: CarModel = CarModel.new()
var traffic_cars: Array[Dictionary] = []
var _passed_ids: Dictionary = {}
var _prev_s: float = 0.0

# Per-step event flags for visuals and SFX
var ev_hit: bool = false
var ev_hit_heavy: bool = false
var ev_overtake: bool = false
var ev_close_overtake: bool = false
var ev_close_side: float = 0.0
var ev_close_type: String = ""
var ev_close_honk: bool = false
var ev_countdown_tick: int = -1
var ev_go: bool = false
var ev_finished: bool = false
var ev_checkpoint_bonus: float = 0.0
var ev_checkpoint_name: String = ""


func setup(seed_val: int, online: bool = false, slot: int = 0) -> void:
	race_seed = seed_val
	is_online = online
	state = State.INTRO
	state_time = 0.0
	race_time = 0.0
	clock_left = START_CLOCK
	next_checkpoint_idx = 0
	finish_time = 0.0
	won = false
	stars = 0
	overtakes = 0
	close_overtakes = 0
	hit_cooldown = 0.0
	countdown_number = 3
	_passed_ids.clear()
	var start_lat: float = ONLINE_START_LATS[clampi(slot, 0, 4)] if online else 1.75
	car.reset(0.0, start_lat)
	_prev_s = 0.0
	traffic_cars = Traffic.generate(seed_val)


func skip_intro() -> void:
	if state == State.INTRO:
		state = State.COUNTDOWN
		state_time = 0.0
		countdown_number = 3


func start_countdown() -> void:
	state = State.COUNTDOWN
	state_time = 0.0
	countdown_number = 3


func start_racing() -> void:
	state = State.RACING
	state_time = 0.0
	race_time = 0.0
	clock_left = START_CLOCK
	next_checkpoint_idx = 0


func toggle_pause() -> void:
	if is_online:
		return
	if state == State.RACING:
		state = State.PAUSED
	elif state == State.PAUSED:
		state = State.RACING


func compute_stars(t: float) -> int:
	if t <= STAR_3_TIME:
		return 3
	if t <= STAR_2_TIME:
		return 2
	return 1


func step(dt: float, gas: bool, brake: bool, steer: float) -> void:
	ev_hit = false
	ev_hit_heavy = false
	ev_overtake = false
	ev_close_overtake = false
	ev_close_side = 0.0
	ev_close_type = ""
	ev_close_honk = false
	ev_countdown_tick = -1
	ev_go = false
	ev_finished = false
	ev_checkpoint_bonus = 0.0
	ev_checkpoint_name = ""

	if state == State.PAUSED or state == State.LOADING or state == State.RESULT:
		return

	state_time += dt

	if state == State.INTRO:
		if state_time >= INTRO_DURATION:
			state = State.COUNTDOWN
			state_time = 0.0
			countdown_number = 3
			ev_countdown_tick = 3
		return

	if state == State.COUNTDOWN:
		var rem: int = int(ceil(COUNTDOWN_DURATION - state_time))
		if rem < countdown_number and rem >= 1:
			countdown_number = rem
			ev_countdown_tick = rem
		if state_time >= COUNTDOWN_DURATION:
			state = State.RACING
			state_time = 0.0
			ev_go = true
		return

	if state == State.FINISHING:
		car.speed = move_toward(car.speed, 10.0, 15.0 * dt)
		car.s += car.speed * dt
		if state_time >= FINISH_COAST_DURATION:
			state = State.RESULT
			state_time = 0.0
		return

	# RACING
	race_time += dt
	if not is_online:
		clock_left -= dt
	hit_cooldown = maxf(hit_cooldown - dt, 0.0)
	_prev_s = car.s
	var curv: float = Track.curvature(car.s)
	var llim: float = Track.lat_limit_at(car.s)
	car.step(dt, gas, brake, steer, curv, llim)

	# Checkpoints (unused time carries over)
	if not is_online:
		while next_checkpoint_idx < Track.CHECKPOINTS.size():
			var cp: Dictionary = Track.CHECKPOINTS[next_checkpoint_idx]
			if car.s >= float(cp["s"]):
				var bonus: float = float(cp["bonus"])
				clock_left += bonus
				ev_checkpoint_bonus = bonus
				ev_checkpoint_name = str(cp["name"])
				next_checkpoint_idx += 1
			else:
				break

	_check_traffic()

	var track_len: float = Track.get_length()
	if car.s >= track_len:
		finish_time = race_time
		won = true if is_online else (clock_left >= 0.0)
		stars = compute_stars(race_time) if won else 0
		state = State.FINISHING
		state_time = 0.0
		ev_finished = true
		return

	if not is_online and clock_left <= 0.0:
		clock_left = 0.0
		won = false
		stars = 0
		state = State.RESULT
		state_time = 0.0
		ev_finished = true
	elif is_online and race_time >= ONLINE_HARD_CAP:
		won = false
		stars = 0
		state = State.RESULT
		state_time = 0.0
		ev_finished = true


func _check_traffic() -> void:
	for tc in traffic_cars:
		var ts: float = Traffic.position_at(tc, race_time)
		var ds: float = absf(car.s - ts)
		if ds > 20.0:
			continue
		var tlat: float = tc["lat"]
		var tlen: float = tc["len"]
		var twid: float = tc["wid"]
		var dl: float = absf(car.lat - tlat)

		if hit_cooldown <= 0.0 and ds < (PLAYER_LEN + tlen) * 0.5 - 0.3 and dl < (PLAYER_WID + twid) * 0.5 - 0.2:
			car.speed *= 0.35
			var push_dir: float = 1.0 if car.lat >= tlat else -1.0
			car.lat_vel = push_dir * 6.0
			car.cancel_drift_and_combo()
			hit_cooldown = HIT_COOLDOWN
			ev_hit = true
			ev_hit_heavy = tc["heavy"] if tc.has("heavy") else (tc["type"] in ["lorry", "bus", "tanker"])
			var cid_hit: int = tc["id"]
			_passed_ids[cid_hit] = true
			continue

		var cid: int = tc["id"]
		if not _passed_ids.has(cid) and _prev_s < ts and car.s >= ts:
			_passed_ids[cid] = true
			overtakes += 1
			ev_overtake = true
			if dl < (PLAYER_WID + twid) * 0.5 + 0.8:
				close_overtakes += 1
				ev_close_overtake = true
				ev_close_side = 1.0 if tlat > car.lat else -1.0
				ev_close_type = tc["type"]
				ev_close_honk = tc["honk_roll"]


func distance_remaining() -> float:
	return maxf(0.0, Track.get_length() - car.s)


func time_remaining() -> float:
	if is_online:
		return maxf(0.0, ONLINE_HARD_CAP - race_time)
	return maxf(0.0, clock_left)
