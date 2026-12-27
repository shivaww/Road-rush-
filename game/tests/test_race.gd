extends RefCounted

const Race = preload("res://logic/race.gd")
const Traffic = preload("res://logic/traffic.gd")
const Track = preload("res://logic/track.gd")
const DT: float = 1.0 / 60.0


func test_cannot_move_in_countdown() -> String:
	var r := Race.new()
	r.setup(1, false, 0)
	r.start_countdown()
	for _i in range(60):
		r.step(DT, true, false, 1.0)
	return "" if r.car.s == 0.0 and r.car.speed == 0.0 else "moved s=%s speed=%s" % [r.car.s, r.car.speed]


func test_checkpoint_adds_time() -> String:
	var r := Race.new()
	r.setup(1, false, 0)
	r.traffic_cars = []
	r.start_racing()
	if absf(r.clock_left - 55.0) > 0.01:
		return "start clock should be 55s, got %s" % r.clock_left
	r.car.s = 1335.5
	r.car.speed = 45.0
	r.step(DT, true, false, 0.0)
	if r.next_checkpoint_idx != 1:
		return "checkpoint 1 not triggered"
	if absf(r.clock_left - (55.0 - DT + 45.0)) > 0.1:
		return "checkpoint 1 did not add 45s: clock_left=%s" % r.clock_left
	return ""


func test_win_at_finish_8095() -> String:
	var r := Race.new()
	r.setup(1, false, 0)
	r.traffic_cars = []
	r.start_racing()
	r.race_time = 210.0
	r.clock_left = 30.0
	r.car.s = Track.get_length() - 0.5
	r.car.speed = 50.0
	r.step(DT, true, false, 0.0)
	return "" if r.won and r.stars == 3 else "won=%s stars=%d" % [r.won, r.stars]


func test_loss_at_clock_zero() -> String:
	var r := Race.new()
	r.setup(1, false, 0)
	r.traffic_cars = []
	r.start_racing()
	r.clock_left = 0.01
	r.car.s = 500.0
	r.step(DT, true, false, 0.0)
	return "" if (not r.won) and r.state == Race.State.RESULT else "won=%s state=%d" % [r.won, r.state]


func test_star_borders() -> String:
	var r := Race.new()
	if r.compute_stars(225.0) != 3:
		return "225.0 should be 3 stars"
	if r.compute_stars(225.1) != 2:
		return "225.1 should be 2 stars"
	if r.compute_stars(255.0) != 2:
		return "255.0 should be 2 stars"
	if r.compute_stars(255.1) != 1:
		return "255.1 should be 1 star"
	return ""
