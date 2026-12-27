extends RefCounted

const LANE_CENTERS: Array[float] = [-5.25, -1.75, 1.75, 5.25]
const LANE_SPEEDS: Array[float] = [12.0, 15.0, 18.0, 21.0]
const SPAWN_START_S: float = 80.0
const SPAWN_END_S: float = 8200.0
const WALL_WINDOW: float = 12.0
const WALL_CHECK_DT: float = 0.5
const WALL_CHECK_END_T: float = 360.0

const VEHICLE_TYPES: Array[Dictionary] = [
	{"type": "hatchback", "len": 3.6, "wid": 1.7, "hgt": 1.5, "weight": 25, "heavy": false, "colors": 3},
	{"type": "sedan", "len": 4.4, "wid": 1.8, "hgt": 1.45, "weight": 20, "heavy": false, "colors": 3},
	{"type": "auto", "len": 2.7, "wid": 1.4, "hgt": 1.8, "weight": 18, "heavy": false, "colors": 2},
	{"type": "van", "len": 4.6, "wid": 1.9, "hgt": 2.1, "weight": 10, "heavy": false, "colors": 2},
	{"type": "lorry", "len": 7.5, "wid": 2.4, "hgt": 3.0, "weight": 12, "heavy": true, "colors": 1},
	{"type": "tanker", "len": 7.0, "wid": 2.4, "hgt": 2.8, "weight": 5, "heavy": true, "colors": 1},
	{"type": "bus", "len": 10.0, "wid": 2.5, "hgt": 3.1, "weight": 10, "heavy": true, "colors": 2},
]


static func position_at(car: Dictionary, t: float) -> float:
	var s0: float = car["s0"]
	var spd: float = car["speed"]
	return s0 + spd * t


static func _gap_for_s(s0: float, rng: RandomNumberGenerator) -> float:
	if s0 < 1200.0:
		return rng.randf_range(95.0, 155.0)
	if s0 < 4500.0:
		return rng.randf_range(75.0, 130.0)
	return rng.randf_range(65.0, 115.0)


static func _pick_vehicle(lane: int, rng: RandomNumberGenerator) -> Dictionary:
	var allow_heavy: bool = lane <= 1
	var total_weight: int = 0
	for spec in VEHICLE_TYPES:
		var is_heavy: bool = spec["heavy"]
		if allow_heavy or not is_heavy:
			var w: int = spec["weight"]
			total_weight += w
	var roll: int = rng.randi_range(1, total_weight)
	var acc: int = 0
	for spec in VEHICLE_TYPES:
		var is_heavy: bool = spec["heavy"]
		if allow_heavy or not is_heavy:
			var w: int = spec["weight"]
			acc += w
			if roll <= acc:
				return spec
	return VEHICLE_TYPES[0]


static func generate(seed_val: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var lanes: Array = [[], [], [], []]
	var next_id: int = 0

	for lane in range(4):
		var s0: float = SPAWN_START_S + rng.randf_range(0.0, 60.0)
		while s0 <= SPAWN_END_S:
			var spec: Dictionary = _pick_vehicle(lane, rng)
			var num_colors: int = spec["colors"]
			var car: Dictionary = {
				"id": next_id,
				"lane": lane,
				"lat": LANE_CENTERS[lane],
				"s0": s0,
				"speed": LANE_SPEEDS[lane],
				"type": spec["type"],
				"len": spec["len"],
				"wid": spec["wid"],
				"hgt": spec["hgt"],
				"color_idx": rng.randi_range(0, num_colors - 1),
				"honk_roll": rng.randi_range(0, 5) == 0,
			}
			next_id += 1
			lanes[lane].append(car)
			s0 += _gap_for_s(s0, rng)

	_remove_walls(lanes)

	var out: Array[Dictionary] = []
	for lane in range(4):
		for car in lanes[lane]:
			out.append(car)
	return out


static func _remove_walls(lanes: Array) -> void:
	var steps: int = int(WALL_CHECK_END_T / WALL_CHECK_DT) + 1
	for step_i in range(steps):
		var t: float = step_i * WALL_CHECK_DT
		var idx: Array[int] = [0, 0, 0, 0]
		var i0: int = 0
		while i0 < lanes[0].size():
			var c0: Dictionary = lanes[0][i0]
			var s0_t: float = position_at(c0, t)
			if s0_t > SPAWN_END_S + 200.0:
				break
			var blocked_lanes: int = 1
			var offending_lane: int = -1
			var offending_idx: int = -1
			for l in range(1, 4):
				var arr: Array = lanes[l]
				var j: int = idx[l]
				while j < arr.size() and position_at(arr[j], t) < s0_t - WALL_WINDOW:
					j += 1
				idx[l] = j
				if j < arr.size() and absf(position_at(arr[j], t) - s0_t) <= WALL_WINDOW:
					blocked_lanes += 1
					offending_lane = l
					offending_idx = j
			if blocked_lanes == 4:
				lanes[offending_lane].remove_at(offending_idx)
			else:
				i0 += 1


static func has_wall(cars: Array[Dictionary]) -> bool:
	var lanes: Array = [[], [], [], []]
	for car in cars:
		var l: int = car["lane"]
		lanes[l].append(car)
	var steps: int = int(WALL_CHECK_END_T / WALL_CHECK_DT) + 1
	for step_i in range(steps):
		var t: float = step_i * WALL_CHECK_DT
		var idx: Array[int] = [0, 0, 0, 0]
		for c0 in lanes[0]:
			var s0_t: float = position_at(c0, t)
			if s0_t > SPAWN_END_S + 200.0:
				break
			var blocked: int = 1
			for l in range(1, 4):
				var arr: Array = lanes[l]
				var j: int = idx[l]
				while j < arr.size() and position_at(arr[j], t) < s0_t - WALL_WINDOW:
					j += 1
				idx[l] = j
				if j < arr.size() and absf(position_at(arr[j], t) - s0_t) <= WALL_WINDOW:
					blocked += 1
			if blocked == 4:
				return true
	return false
