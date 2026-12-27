extends RefCounted

const TOP_SPEED: float = 50.0
const BOOST_TOP_SPEED: float = 56.0
const ACCEL_BASE: float = 14.0
const ACCEL_CAP_SPEED: float = 60.0
const BOOST_ACCEL: float = 12.0
const BRAKE_DECEL: float = 30.0
const DRIFT_GAS_DECEL: float = 3.0
const DRIFT_BRAKE_DECEL: float = 8.0
const COAST_DECEL: float = 4.0
const OVER_TOP_DECEL: float = 6.0

const DRIFT_START_SPEED: float = 22.0
const DRIFT_END_SPEED: float = 18.0
const DRIFT_TIER1_TIME: float = 1.0
const DRIFT_TIER2_TIME: float = 2.2
const BOOST_TIER1_DURATION: float = 1.0
const BOOST_TIER2_DURATION: float = 2.0

const STEER_SPEED: float = 9.5
const DRIFT_STEER_SPEED: float = 13.5
const STEER_ACCEL: float = 42.0
const DRIFT_STEER_ACCEL: float = 28.0
const CURVE_PUSH_FACTOR: float = 0.3
const DEFAULT_LAT_LIMIT: float = 9.0
const ASPHALT_LIMIT: float = 7.0
const SHOULDER_MIN_SPEED: float = 18.0
const SHOULDER_DECEL: float = 25.0

var s: float = 0.0
var lat: float = 0.0
var speed: float = 0.0
var lat_vel: float = 0.0
var drift_time: float = 0.0
var drift_dir: float = 0.0
var drift_tier: int = 0 # 0=white (<1s), 1=blue (1..2.2s), 2=orange (>2.2s)
var drift_meters: float = 0.0
var drift_score: int = 0
var drift_combo: int = 0
var boost_left: float = 0.0
var drifting: bool = false
var scraping: bool = false
var boost_triggered: bool = false
var last_boost_tier: int = 0
var last_drift_points: int = 0


func reset(start_s: float = 0.0, start_lat: float = 1.75) -> void:
	s = start_s
	lat = start_lat
	speed = 0.0
	lat_vel = 0.0
	drift_time = 0.0
	drift_dir = 0.0
	drift_tier = 0
	drift_meters = 0.0
	drift_score = 0
	drift_combo = 0
	boost_left = 0.0
	drifting = false
	scraping = false
	boost_triggered = false
	last_boost_tier = 0
	last_drift_points = 0


func cancel_drift_and_combo() -> void:
	drifting = false
	drift_time = 0.0
	drift_dir = 0.0
	drift_tier = 0
	drift_meters = 0.0
	drift_combo = 0
	boost_left = 0.0


func step(dt: float, gas: bool, brake: bool, steer: float, curvature: float = 0.0, lat_limit: float = DEFAULT_LAT_LIMIT) -> void:
	boost_triggered = false
	last_boost_tier = 0
	last_drift_points = 0
	var was_drifting: bool = drifting

	# Drift state machine:
	# Start: tap BRAKE while steering, above 22 m/s
	# Keep: hold steering the same way, speed >= 18 m/s (gas allowed, brake not needed)
	# End: release steering, steer the other way, or drop below 18 m/s
	if not drifting:
		if brake and absf(steer) > 0.1 and speed > DRIFT_START_SPEED:
			drifting = true
			drift_dir = signf(steer)
			drift_time = 0.0
			drift_tier = 0
			drift_meters = 0.0
	else:
		if absf(steer) < 0.1 or signf(steer) != drift_dir or speed < DRIFT_END_SPEED:
			drifting = false

	# Release boost & score calculation on clean drift end
	if was_drifting and not drifting:
		if drift_time >= DRIFT_TIER2_TIME:
			boost_left = BOOST_TIER2_DURATION
			boost_triggered = true
			last_boost_tier = 2
			drift_combo += 1
			last_drift_points = int(round(drift_meters * float(drift_combo)))
			drift_score += last_drift_points
		elif drift_time >= DRIFT_TIER1_TIME:
			boost_left = BOOST_TIER1_DURATION
			boost_triggered = true
			last_boost_tier = 1
			drift_combo += 1
			last_drift_points = int(round(drift_meters * float(drift_combo)))
			drift_score += last_drift_points
		drift_time = 0.0
		drift_dir = 0.0
		drift_tier = 0
		drift_meters = 0.0

	if drifting:
		drift_time += dt
		drift_meters += speed * dt
		if drift_time >= DRIFT_TIER2_TIME:
			drift_tier = 2
		elif drift_time >= DRIFT_TIER1_TIME:
			drift_tier = 1
		else:
			drift_tier = 0

	# Longitudinal speed
	if drifting:
		speed -= (DRIFT_BRAKE_DECEL if brake else DRIFT_GAS_DECEL) * dt
	elif brake:
		speed -= BRAKE_DECEL * dt
	elif boost_left > 0.0:
		speed += BOOST_ACCEL * dt
	elif gas:
		speed += ACCEL_BASE * (1.0 - speed / ACCEL_CAP_SPEED) * dt
	else:
		speed -= COAST_DECEL * dt

	var top: float = BOOST_TOP_SPEED if boost_left > 0.0 else TOP_SPEED
	if speed > top:
		speed = maxf(top, speed - OVER_TOP_DECEL * dt)
	speed = maxf(speed, 0.0)
	boost_left = maxf(boost_left - dt, 0.0)

	# Lateral motion + centrifugal cornering push
	var grip_speed: float = minf(speed / 10.0, 1.0)
	var target: float = steer * (DRIFT_STEER_SPEED if drifting else STEER_SPEED) * grip_speed
	lat_vel = move_toward(lat_vel, target, (DRIFT_STEER_ACCEL if drifting else STEER_ACCEL) * dt)
	var push: float = -curvature * speed * speed * CURVE_PUSH_FACTOR
	lat += (lat_vel + push) * dt

	# Barrier hit cancels drift, combo, and boost
	scraping = false
	if absf(lat) >= lat_limit:
		lat = clampf(lat, -lat_limit, lat_limit)
		lat_vel = 0.0
		if speed > 5.0:
			scraping = true
			if drifting or boost_left > 0.0 or drift_combo > 0:
				cancel_drift_and_combo()

	var asphalt_lim: float = ASPHALT_LIMIT + maxf(0.0, lat_limit - DEFAULT_LAT_LIMIT)
	if absf(lat) > asphalt_lim and speed > SHOULDER_MIN_SPEED:
		speed = maxf(SHOULDER_MIN_SPEED, speed - SHOULDER_DECEL * dt)

	s += speed * dt
