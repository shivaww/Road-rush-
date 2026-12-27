class_name Track
extends RefCounted

const STEP: float = 2.0
const RUNOFF: float = 200.0
const LANE_CENTERS: Array[float] = [-5.25, -1.75, 1.75, 5.25]
const ASPHALT_HALF: float = 7.0
const SHOULDER_HALF: float = 10.0
const CAR_LAT_LIMIT: float = 9.0
const WIDE_EXTRA: float = 2.0

# straight: ["name", length_m, 0, end_height]   turn: ["turn", degrees (+ right), radius_m, end_height]
const SEGMENTS := [
	["city", 500, 0, 0], ["turn", 45, 300, 0],
	["flyover_up", 150, 0, 7], ["flyover", 300, 0, 7], ["flyover_down", 150, 0, 0],
	["turn", -90, 150, 0], ["market", 350, 0, 0],
	["turn", 60, 90, 0], ["turn", -120, 90, 0], ["turn", 60, 90, 0],
	["loop_approach", 350, 0, 0], ["turn", 270, 100, 9], ["over_the_road", 300, 0, 9], ["ramp_down", 250, 0, 0],
	["hills", 250, 0, 3], ["turn", -180, 60, 6], ["climb", 250, 0, 9], ["turn", 180, 60, 12],
	["climb", 250, 0, 15], ["turn", -180, 60, 18], ["viaduct", 900, 0, 18],
	["turn", -90, 200, 6], ["river_bridge", 800, 0, 6], ["turn", -45, 250, 0], ["finish", 900, 0, 0],
]

# Checkpoint distances (m) and time bonuses (s)
const CHECKPOINTS: Array[Dictionary] = [
	{"s": 1336.0, "bonus": 45.0, "name": "FLYOVER"},
	{"s": 2648.0, "bonus": 45.0, "name": "LOOP"},
	{"s": 3919.0, "bonus": 45.0, "name": "HILLS"},
	{"s": 4985.0, "bonus": 40.0, "name": "VIADUCT"},
	{"s": 6199.0, "bonus": 55.0, "name": "RIVER"},
]

const LENGTH: float = 8095.0
const ROAD_END: float = 8295.0
const CROSS_ROAD_S: float = 1035.0

var points := PackedVector3Array()
var headings := PackedFloat32Array()
var curvatures := PackedFloat32Array()
var distances := PackedFloat32Array()
var seg_names: Array[String] = []
var seg_ranges: Array[Dictionary] = [] # {"name", "start_s", "end_s", "radius", "deg", "turn"}
var sharp_corners: Array[Dictionary] = [] # {"start_s", "end_s", "dir", "radius"}
var length: float = 0.0
var total_length: float = 0.0
var _grid: Dictionary = {} # Vector2i -> Array[int]
const _GRID_CELL: float = 24.0

static var _inst: Track = null


func _init() -> void:
	var pos := Vector3.ZERO
	var heading: float = 0.0
	_add(pos, heading, 0.0, "city")
	for segment in SEGMENTS:
		var sname: String = str(segment[0])
		var value: float = float(segment[1])
		var radius: float = float(segment[2])
		var end_height: float = float(segment[3])
		var turn: bool = sname == "turn"
		var size: float = absf(deg_to_rad(value)) * radius if turn else value
		var curve: float = signf(value) / radius if turn else 0.0
		var start_s: float = length
		var count: int = maxi(1, roundi(size / STEP))
		var ds: float = size / float(count)
		var start_height: float = pos.y
		for i in range(count):
			heading += curve * ds
			pos.x += sin(heading) * ds
			pos.z -= cos(heading) * ds
			pos.y = lerpf(start_height, end_height, smoothstep(0.0, 1.0, float(i + 1) / float(count)))
			length += ds
			_add(pos, heading, curve, sname)
		seg_ranges.append({
			"name": sname,
			"start_s": start_s,
			"end_s": length,
			"radius": radius,
			"deg": value,
			"turn": turn,
		})
		if turn and radius <= 100.0:
			sharp_corners.append({
				"start_s": start_s,
				"end_s": length,
				"dir": signf(value),
				"radius": radius,
			})

	total_length = length
	# Add 200 m straight runoff after finish
	var run_count: int = roundi(RUNOFF / STEP)
	var rds: float = RUNOFF / float(run_count)
	for _i in range(run_count):
		pos.x += sin(heading) * rds
		pos.z -= cos(heading) * rds
		total_length += rds
		_add_at(pos, heading, 0.0, total_length, "finish")

	_build_spatial_grid()


func _add(pos: Vector3, heading: float, curve: float, sname: String) -> void:
	_add_at(pos, heading, curve, length, sname)


func _add_at(pos: Vector3, heading: float, curve: float, dist: float, sname: String) -> void:
	points.append(pos)
	headings.append(heading)
	curvatures.append(curve)
	distances.append(dist)
	seg_names.append(sname)


func _build_spatial_grid() -> void:
	for i in range(0, points.size(), 2):
		var p: Vector3 = points[i]
		var cx: int = int(floor(p.x / _GRID_CELL))
		var cz: int = int(floor(p.z / _GRID_CELL))
		var key := Vector2i(cx, cz)
		if not _grid.has(key):
			_grid[key] = []
		(_grid[key] as Array).append(i)


func sample(s: float) -> Dictionary:
	if s < 0.0:
		var h0: float = headings[0]
		var fwd0 := Vector3(sin(h0), 0.0, -cos(h0))
		return {
			"pos": points[0] + fwd0 * s,
			"heading": h0,
			"curvature": 0.0,
			"right": Vector3(cos(h0), 0.0, sin(h0)),
		}
	if s >= distances[distances.size() - 1]:
		var last: int = distances.size() - 1
		var hl: float = headings[last]
		var fwdl := Vector3(sin(hl), 0.0, -cos(hl))
		return {
			"pos": points[last] + fwdl * (s - distances[last]),
			"heading": hl,
			"curvature": 0.0,
			"right": Vector3(cos(hl), 0.0, sin(hl)),
		}
	var i: int = clampi(distances.bsearch(s) - 1, 0, distances.size() - 2)
	var denom: float = maxf(distances[i + 1] - distances[i], 0.0001)
	var t: float = clampf((s - distances[i]) / denom, 0.0, 1.0)
	var h: float = lerp_angle(headings[i], headings[i + 1], t)
	return {
		"pos": points[i].lerp(points[i + 1], t),
		"heading": h,
		"curvature": curvatures[i + 1],
		"right": Vector3(cos(h), 0.0, sin(h)),
	}


func extra_width_at(s: float) -> float:
	var best: float = 0.0
	for sc in sharp_corners:
		var st: float = float(sc["start_s"])
		var en: float = float(sc["end_s"])
		var r: float = float(sc["radius"])
		if r <= 100.0:
			var ramp: float = 30.0
			if s >= st - ramp and s <= en + ramp:
				var w: float = 1.0
				if s < st:
					w = smoothstep(st - ramp, st, s)
				elif s > en:
					w = 1.0 - smoothstep(en, en + ramp, s)
				best = maxf(best, w * WIDE_EXTRA)
	return best


func is_near_road_same_height(world_p: Vector3, min_dist: float = 14.0, height_tol: float = 5.0) -> bool:
	var cx: int = int(floor(world_p.x / _GRID_CELL))
	var cz: int = int(floor(world_p.z / _GRID_CELL))
	var cell_r: int = maxi(1, int(ceil(min_dist / _GRID_CELL)))
	var min_sq: float = min_dist * min_dist
	for dx in range(-cell_r, cell_r + 1):
		for dz in range(-cell_r, cell_r + 1):
			var key := Vector2i(cx + dx, cz + dz)
			if not _grid.has(key):
				continue
			for idx in _grid[key]:
				var rp: Vector3 = points[idx]
				if absf(rp.y - world_p.y) > height_tol:
					continue
				var ex: float = rp.x - world_p.x
				var ez: float = rp.z - world_p.z
				if ex * ex + ez * ez < min_sq:
					return true
	return false


func is_near_other_road(world_p: Vector3, own_s: float, min_dist: float = 14.0, height_tol: float = 5.5) -> bool:
	var cx: int = int(floor(world_p.x / _GRID_CELL))
	var cz: int = int(floor(world_p.z / _GRID_CELL))
	var cell_r: int = maxi(1, int(ceil(min_dist / _GRID_CELL)))
	var min_sq: float = min_dist * min_dist
	for dx in range(-cell_r, cell_r + 1):
		for dz in range(-cell_r, cell_r + 1):
			var key := Vector2i(cx + dx, cz + dz)
			if not _grid.has(key):
				continue
			for idx in _grid[key]:
				if absf(distances[idx] - own_s) < 60.0:
					continue
				var rp: Vector3 = points[idx]
				if absf(rp.y - world_p.y) > height_tol:
					continue
				var ex: float = rp.x - world_p.x
				var ez: float = rp.z - world_p.z
				if ex * ex + ez * ez < min_sq:
					return true
	return false


func get_zone(s: float) -> String:
	if s < 500.0:
		return "city_start"
	if s < 1336.0:
		return "flyover"
	if s < 2350.0:
		return "market"
	if s < 3500.0:
		return "loop"
	if s < 4985.0:
		return "hills"
	if s < 6199.0:
		return "viaduct"
	if s < 7195.0:
		return "river"
	return "city_finish"


func upcoming_sharp_corner(s: float, look_dist: float = 150.0) -> Dictionary:
	for sc in sharp_corners:
		var st: float = float(sc["start_s"])
		var en: float = float(sc["end_s"])
		if s >= st - look_dist and s <= en - 10.0:
			return {
				"active": true,
				"dir": float(sc["dir"]),
				"dist": maxf(0.0, st - s),
				"radius": float(sc["radius"]),
			}
	return {"active": false, "dir": 0.0, "dist": 999.0, "radius": 999.0}


# --- Static convenience wrappers using lazy singleton ---

static func get_inst() -> Track:
	if _inst == null:
		_inst = Track.new()
	return _inst


static func get_length() -> float:
	return get_inst().length


static func get_road_end() -> float:
	return get_inst().total_length


static func sample_at(s: float) -> Dictionary:
	return get_inst().sample(s)


static func world_pos(s: float, lat: float) -> Vector3:
	var smp: Dictionary = get_inst().sample(s)
	return (smp["pos"] as Vector3) + (smp["right"] as Vector3) * lat


static func road_yaw(s: float) -> float:
	return -float(get_inst().sample(s)["heading"])


static func height(s: float) -> float:
	return (get_inst().sample(s)["pos"] as Vector3).y


static func curvature(s: float) -> float:
	return float(get_inst().sample(s)["curvature"])


static func curve(s: float) -> float:
	return curvature(s)


static func extra_half_width(s: float) -> float:
	return get_inst().extra_width_at(s)


static func lat_limit_at(s: float) -> float:
	return CAR_LAT_LIMIT + get_inst().extra_width_at(s)


static func zone_at(s: float) -> String:
	return get_inst().get_zone(s)


static func get_sharp_corners() -> Array[Dictionary]:
	return get_inst().sharp_corners


static func get_upcoming_corner(s: float, look_dist: float = 150.0) -> Dictionary:
	return get_inst().upcoming_sharp_corner(s, look_dist)
