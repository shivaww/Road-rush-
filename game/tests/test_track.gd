extends RefCounted

const Track = preload("res://logic/track.gd")


func test_length_8095() -> String:
	var tr: Track = Track.get_inst()
	var length: float = tr.length
	if absf(length - 8095.0) > 5.0:
		return "length=%s expected 8095+-5" % length
	return ""


func test_no_same_height_crossing() -> String:
	var tr: Track = Track.get_inst()
	var total: float = tr.length
	var pts: Array[Vector3] = []
	var ss: Array[float] = []
	var s: float = 0.0
	while s <= total:
		pts.append(tr.sample(s)["pos"])
		ss.append(s)
		s += 10.0

	var found_flyover_crossing: bool = false
	for i in range(pts.size()):
		for j in range(i + 1, pts.size()):
			if absf(ss[j] - ss[i]) <= 160.0:
				continue
			var dx: float = pts[j].x - pts[i].x
			var dz: float = pts[j].z - pts[i].z
			var dist_xz: float = sqrt(dx * dx + dz * dz)
			if dist_xz < 30.0:
				var dy: float = absf(pts[j].y - pts[i].y)
				if dy < 6.0:
					return "crossing too close in height: s1=%s s2=%s dist_xz=%.1f dy=%.2f" % [ss[i], ss[j], dist_xz, dy]
				found_flyover_crossing = true
	if not found_flyover_crossing:
		return "expected loop flyover self-crossing with >= 6m height diff"
	return ""


func test_widened_hairpins_and_loop() -> String:
	var tr: Track = Track.get_inst()
	if tr.extra_width_at(100.0) != 0.0:
		return "straight should have 0 extra width"
	if tr.sharp_corners.is_empty():
		return "expected sharp corners in track"
	var first_sc: Dictionary = tr.sharp_corners[0]
	var mid_s: float = (float(first_sc["start_s"]) + float(first_sc["end_s"])) * 0.5
	if tr.extra_width_at(mid_s) < 1.9:
		return "sharp corner at s=%s should be widened (+2m), got %s" % [mid_s, tr.extra_width_at(mid_s)]
	return ""


func test_upcoming_sharp_corner() -> String:
	var tr: Track = Track.get_inst()
	var first_sc: Dictionary = tr.sharp_corners[0]
	var look_s: float = float(first_sc["start_s"]) - 80.0
	var info: Dictionary = tr.upcoming_sharp_corner(look_s, 150.0)
	if not bool(info.get("active", false)):
		return "expected sharp corner warning at s=%s before corner at %s" % [look_s, first_sc["start_s"]]
	return ""
