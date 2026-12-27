extends RefCounted

const Placement = preload("res://logic/placement.gd")
const Track = preload("res://logic/track.gd")


func test_nothing_inside_14m_same_height() -> String:
	var tr: Track = Track.get_inst()
	var world: Dictionary = Placement.generate_world(42, 1.0)
	for group_name in ["buildings", "trees", "props"]:
		var items: Array = world[group_name]
		for item in items:
			var pos: Vector3 = item["pos"]
			if tr.is_near_road_same_height(pos, 13.5, 5.0):
				return "%s at s=%s pos=%s violates 14m road clearance" % [group_name, item.get("s", 0), pos]
	return ""


func test_same_seed_same_world() -> String:
	var w1: Dictionary = Placement.generate_world(99, 1.0)
	var w2: Dictionary = Placement.generate_world(99, 1.0)
	if w1["buildings"].size() != w2["buildings"].size() or w1["trees"].size() != w2["trees"].size():
		return "count mismatch"
	for i in range(mini(20, w1["buildings"].size())):
		if w1["buildings"][i]["s"] != w2["buildings"][i]["s"]:
			return "building mismatch at %d" % i
	return ""


func test_no_hill_intrudes_on_any_road() -> String:
	var tr: Track = Track.get_inst()
	var world: Dictionary = Placement.generate_world(42, 1.0)
	for item in world["props"]:
		if item.get("type", "") != "hill":
			continue
		var pos: Vector3 = item["pos"]
		if tr.is_near_road_same_height(pos, 105.0, 140.0):
			return "hill at s=%s pos=%s intrudes within 105m of road" % [item.get("s", 0), pos]
	return ""
