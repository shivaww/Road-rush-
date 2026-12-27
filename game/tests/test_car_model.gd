extends RefCounted

const CarModel = preload("res://logic/car_model.gd")
const DT: float = 1.0 / 60.0


func test_top_speed() -> String:
	var car := CarModel.new()
	for _i in range(600):
		car.step(DT, true, false, 0.0)
	return "" if absf(car.speed - 50.0) <= 0.5 else "speed=%s" % car.speed


func test_brake() -> String:
	var car := CarModel.new()
	car.speed = 50.0
	for _i in range(120):
		car.step(DT, false, true, 0.0)
	return "" if car.speed == 0.0 else "speed=%s" % car.speed


func test_coast() -> String:
	var car := CarModel.new()
	car.speed = 50.0
	for _i in range(60):
		car.step(DT, false, false, 0.0)
	return "" if absf(car.speed - 46.0) <= 0.2 else "speed=%s" % car.speed


func test_no_steer_at_rest() -> String:
	var car := CarModel.new()
	car.speed = 0.0
	for _i in range(60):
		car.step(DT, false, false, 1.0)
	return "" if car.lat == 0.0 else "lat=%s" % car.lat


func test_steering_inertia() -> String:
	var car := CarModel.new()
	car.speed = 50.0
	for _i in range(30):
		car.step(DT, true, false, 1.0)
	return "" if absf(car.lat - 3.5) <= 0.3 else "lat=%s" % car.lat


func test_edge_clamp() -> String:
	var car := CarModel.new()
	for _i in range(300):
		car.step(DT, true, false, 1.0)
	return "" if absf(car.lat - 9.0) < 0.001 else "lat=%s" % car.lat


func test_shoulder_slow() -> String:
	var car := CarModel.new()
	car.lat = 8.5
	car.speed = 50.0
	for _i in range(180):
		car.step(DT, true, false, 0.0)
	return "" if absf(car.speed - 18.0) <= 0.5 else "speed=%s" % car.speed


func test_brake_beats_gas() -> String:
	var car := CarModel.new()
	car.speed = 30.0
	for _i in range(30):
		car.step(DT, true, true, 0.0)
	return "" if absf(car.speed - 15.0) <= 0.5 else "speed=%s" % car.speed


func test_drift_continues_on_gas() -> String:
	var car := CarModel.new()
	car.speed = 42.0
	# Tap brake + steer to enter drift
	for _i in range(6):
		car.step(DT, false, true, 1.0)
		car.lat = 0.0
	if not car.drifting:
		return "did not enter drift on brake + steer"
	var spd_after_tap: float = car.speed
	# Release brake, hold gas + same steer -> stays drifting, decel ~3 m/s^2
	for _i in range(60):
		car.step(DT, true, false, 1.0)
		car.lat = 0.0
	if not car.drifting:
		return "drift dropped when brake released while holding steer"
	if absf((spd_after_tap - car.speed) - 3.0) > 0.5:
		return "expected ~3 m/s^2 decel on gas drift, got %.2f" % (spd_after_tap - car.speed)
	return ""


func test_drift_ends_on_steer_release() -> String:
	var car := CarModel.new()
	car.speed = 42.0
	for _i in range(6):
		car.step(DT, false, true, 1.0)
		car.lat = 0.0
	car.step(DT, true, false, 0.0)
	return "" if not car.drifting else "drift did not end on steer release"


func test_no_slow_drift() -> String:
	var car := CarModel.new()
	car.speed = 20.0
	for _i in range(30):
		car.step(DT, false, true, 1.0)
	return "" if (not car.drifting) and absf(car.speed - 5.0) <= 0.5 else "drifting=%s speed=%s" % [car.drifting, car.speed]


func test_drift_tier1_and_tier2_boosts() -> String:
	# Tier 1: 1.2s drift -> 1.0s boost
	var car1 := CarModel.new()
	car1.speed = 45.0
	for _i in range(6):
		car1.step(DT, false, true, 1.0)
		car1.lat = 0.0
	for _i in range(68):
		car1.step(DT, true, false, 1.0)
		car1.lat = 0.0
	car1.step(DT, true, false, 0.0)
	if absf(car1.boost_left - 1.0) > 0.1:
		return "tier1 boost_left=%s expected ~1.0" % car1.boost_left

	# Tier 2: 2.4s drift -> 2.0s boost
	var car2 := CarModel.new()
	car2.speed = 45.0
	for _i in range(6):
		car2.step(DT, false, true, 1.0)
		car2.lat = 0.0
	for _i in range(140):
		car2.step(DT, true, false, 1.0)
		car2.lat = 0.0
	car2.step(DT, true, false, 0.0)
	if absf(car2.boost_left - 2.0) > 0.1:
		return "tier2 boost_left=%s expected ~2.0" % car2.boost_left
	return ""


func test_short_drift_no_boost() -> String:
	var car := CarModel.new()
	car.speed = 45.0
	for _i in range(30):
		car.step(DT, false, true, 1.0)
		car.lat = 0.0
	car.step(DT, true, false, 0.0)
	return "" if car.boost_left <= 0.01 else "unexpected boost_left=%s" % car.boost_left


func test_barrier_cancels_drift_and_combo() -> String:
	var car := CarModel.new()
	car.speed = 45.0
	car.drift_combo = 3
	car.boost_left = 1.5
	car.lat = 8.9
	car.step(DT, false, true, 1.0)
	# Push into barrier at lat=9.0
	for _i in range(10):
		car.step(DT, true, false, 1.0)
	if car.drifting or car.drift_combo != 0 or car.boost_left > 0.0:
		return "barrier did not cancel drift/combo/boost: drifting=%s combo=%d boost=%s" % [car.drifting, car.drift_combo, car.boost_left]
	return ""


func test_bend_pushes_out() -> String:
	var car := CarModel.new()
	car.speed = 50.0
	# push = -curvature * speed * speed * 0.3 = -0.001 * 2500 * 0.3 = -0.75 m/s -> -0.75m in 1s
	for _i in range(60):
		car.step(DT, true, false, 0.0, 0.001)
	return "" if absf(car.lat - (-0.75)) <= 0.1 else "lat=%s expected ~-0.75" % car.lat
