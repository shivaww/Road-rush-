extends RefCounted

const ControlInput = preload("res://logic/control_input.gd")
const CarModel = preload("res://logic/car_model.gd")
const DT: float = 1.0 / 60.0


func test_passthrough_matches_direct_300_ticks() -> String:
	var inp := ControlInput.new()
	var a := CarModel.new()
	var b := CarModel.new()
	for i in range(300):
		var steer: float = 1.0 if (i % 120) < 60 else (-1.0 if (i % 120) < 90 else 0.0)
		var gas: bool = (i % 40) < 30
		var brake: bool = (i % 200) >= 190 and steer != 0.0
		inp.set_steer(steer)
		inp.set_throttle(gas)
		inp.set_brake(brake)
		a.step(DT, inp.get_throttle(), inp.get_brake(), inp.get_steer())
		b.step(DT, gas, brake, steer)
		if a.s != b.s or a.lat != b.lat or a.speed != b.speed or a.lat_vel != b.lat_vel:
			return "diverged at tick %d: s=%s/%s lat=%s/%s" % [i, a.s, b.s, a.lat, b.lat]
	return ""


func test_release_all_clears() -> String:
	var inp := ControlInput.new()
	inp.set_steer(0.7)
	inp.set_throttle(true)
	inp.set_brake(true)
	inp.release_all()
	if inp.get_steer() != 0.0 or inp.get_throttle() or inp.get_brake():
		return "not cleared"
	return ""


func test_recenter_keeps_pedals() -> String:
	var inp := ControlInput.new()
	inp.set_steer(-0.5)
	inp.set_throttle(true)
	inp.recenter()
	if inp.get_steer() != 0.0 or not inp.get_throttle():
		return "recenter wrong"
	return ""


func test_clamp() -> String:
	var inp := ControlInput.new()
	inp.set_steer(3.0)
	if inp.get_steer() != 1.0:
		return "clamp hi %s" % inp.get_steer()
	inp.set_steer(-3.0)
	if inp.get_steer() != -1.0:
		return "clamp lo %s" % inp.get_steer()
	return ""
