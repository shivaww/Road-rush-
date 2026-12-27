extends Node3D

const Track = preload("res://logic/track.gd")
const Materials = preload("res://visuals/materials.gd")
const PERSON_GLB: PackedScene = preload("res://assets/models/person.glb")

const SHIRT_TINTS: Array[String] = [
	"#FFFFFF", "#70A8FF", "#FFE066", "#72E89B",
	"#FF9B52", "#C094FF", "#FF85C0", "#E8EDF5",
]

var _people: Array[Dictionary] = []
var _time: float = 0.0


func build_crowd(max_count: int) -> void:
	if max_count <= 0:
		return
	var tr: Track = Track.get_inst()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var spots: Array[Vector2] = [
		Vector2(18.0, 90.0),      # start
		Vector2(1500.0, 1850.0),  # market
		Vector2(3800.0, 3860.0),  # hills tea stall
		Vector2(7960.0, 8085.0),  # finish
	]
	var per_spot: int = maxi(1, max_count / spots.size())

	for sp in spots:
		for _i in range(per_spot):
			if _people.size() >= max_count:
				break
			var s: float = rng.randf_range(sp.x, sp.y)
			var side: float = -1.0 if rng.randf() < 0.5 else 1.0
			var dist: float = rng.randf_range(11.5, 13.5)
			var smp: Dictionary = tr.sample(s)
			var pos: Vector3 = (smp["pos"] as Vector3) + (smp["right"] as Vector3) * (side * dist)

			var root: Node3D = PERSON_GLB.instantiate()
			root.position = pos
			root.rotation.y = -float(smp["heading"]) + (PI * 0.5 if side < 0.0 else -PI * 0.5)
			var tint := Color(SHIRT_TINTS[rng.randi_range(0, SHIRT_TINTS.size() - 1)])
			var lib := Materials.glb_library(Color("#A8141B"), null, Materials.vertex_color_tinted(tint, 0.80, 0.02))
			Materials.apply_materials(root, lib)
			add_child(root)

			var arm_l: Node3D = root.find_child("ArmL", true, false) as Node3D
			var arm_r: Node3D = root.find_child("ArmR", true, false) as Node3D
			_people.append({
				"root": root,
				"arm_l": arm_l,
				"arm_r": arm_r,
				"s": s,
				"base_y": pos.y,
				"phase": rng.randf_range(0.0, TAU),
			})


func update_crowd(delta: float, player_s: float) -> void:
	_time += delta
	for p in _people:
		var ps: float = p["s"]
		if absf(ps - player_s) > 90.0:
			continue
		var phase: float = p["phase"]
		var wave: float = sin(_time * 6.0 + phase)
		var root: Node3D = p["root"]
		root.position.y = float(p["base_y"]) + maxf(0.0, wave) * 0.16
		var al: Node3D = p["arm_l"]
		var ar: Node3D = p["arm_r"]
		if al != null:
			al.rotation.z = 2.4 + wave * 0.45
		if ar != null:
			ar.rotation.z = -2.4 - wave * 0.45
