extends RefCounted

const Traffic = preload("res://logic/traffic.gd")


func test_same_seed_identical() -> String:
	var a: Array[Dictionary] = Traffic.generate(7)
	var b: Array[Dictionary] = Traffic.generate(7)
	if a.size() != b.size():
		return "size mismatch %d vs %d" % [a.size(), b.size()]
	for i in range(a.size()):
		if a[i]["s0"] != b[i]["s0"] or a[i]["lane"] != b[i]["lane"] or a[i]["type"] != b[i]["type"]:
			return "diff at %d" % i
	return ""


func test_no_walls_20_seeds() -> String:
	for seed_val in range(1, 21):
		var cars: Array[Dictionary] = Traffic.generate(seed_val)
		if Traffic.has_wall(cars):
			return "wall found on seed %d" % seed_val
	return ""


func test_nothing_starts_below_80() -> String:
	for seed_val in range(1, 11):
		var cars: Array[Dictionary] = Traffic.generate(seed_val)
		for c in cars:
			var s0: float = c["s0"]
			if s0 < 80.0:
				return "car at s0=%s on seed %d" % [s0, seed_val]
	return ""


func test_heavy_only_lanes_0_and_1() -> String:
	for seed_val in range(1, 11):
		var cars: Array[Dictionary] = Traffic.generate(seed_val)
		for c in cars:
			var t: String = c["type"]
			var lane: int = c["lane"]
			if (t == "bus" or t == "lorry" or t == "tanker") and lane > 1:
				return "heavy %s in lane %d" % [t, lane]
	return ""
