extends Control

const Track = preload("res://logic/track.gd")

var _poly := PackedVector2Array()
var _cp_pts: Array[Vector2] = []
var _finish_pt := Vector2.ZERO
var _min_xz := Vector2.ZERO
var _scale: float = 1.0
var _offset := Vector2.ZERO

var player_pos := Vector3.ZERO
var rival_positions: Array[Vector3] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_map_geometry()


func _build_map_geometry() -> void:
	var tr: Track = Track.get_inst()
	if tr.points.is_empty():
		return
	var min_x: float = 1e9
	var max_x: float = -1e9
	var min_z: float = 1e9
	var max_z: float = -1e9
	var step: int = 8
	for i in range(0, tr.points.size(), step):
		var p: Vector3 = tr.points[i]
		min_x = minf(min_x, p.x); max_x = maxf(max_x, p.x)
		min_z = minf(min_z, p.z); max_z = maxf(max_z, p.z)
	var span_x: float = maxf(max_x - min_x, 1.0)
	var span_z: float = maxf(max_z - min_z, 1.0)
	var pad: float = 18.0
	var avail_w: float = maxf(size.x - pad * 2.0, 120.0)
	var avail_h: float = maxf(size.y - pad * 2.0, 120.0)
	_scale = minf(avail_w / span_x, avail_h / span_z)
	_min_xz = Vector2(min_x, min_z)
	_offset = Vector2(
		(size.x - span_x * _scale) * 0.5,
		(size.y - span_z * _scale) * 0.5
	)

	_poly.clear()
	for i in range(0, tr.points.size(), step):
		_poly.append(_world_to_map(tr.points[i]))

	_cp_pts.clear()
	for cp in Track.CHECKPOINTS:
		var smp: Dictionary = tr.sample(float(cp["s"]))
		_cp_pts.append(_world_to_map(smp["pos"]))
	_finish_pt = _world_to_map(tr.sample(tr.length)["pos"])


func _world_to_map(p: Vector3) -> Vector2:
	return Vector2(
		_offset.x + (p.x - _min_xz.x) * _scale,
		_offset.y + (p.z - _min_xz.y) * _scale
	)


func update_positions(p_pos: Vector3, rivals: Array[Vector3]) -> void:
	player_pos = p_pos
	rival_positions = rivals
	queue_redraw()


func _draw() -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#0D131FD6")
	bg.border_color = Color(1, 1, 1, 0.22)
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(18)
	draw_style_box(bg, Rect2(Vector2.ZERO, size))

	if _poly.size() >= 2:
		draw_polyline(_poly, Color("#4E5B70"), 7.0, true)
		draw_polyline(_poly, Color("#DCE3EE"), 3.0, true)

	# Checkpoint dots (sky blue)
	for pt in _cp_pts:
		draw_circle(pt, 5.5, Color("#0D131F"))
		draw_circle(pt, 4.0, Color("#38BDF8"))

	# Finish dot (gold)
	draw_circle(_finish_pt, 6.5, Color("#0D131F"))
	draw_circle(_finish_pt, 4.8, Color("#FFC300"))

	# Rival dots
	for rp in rival_positions:
		var mp: Vector2 = _world_to_map(rp)
		draw_circle(mp, 5.5, Color("#0D131F"))
		draw_circle(mp, 4.0, Color("#60A5FA"))

	# Player dot (Ferrari crimson with white ring)
	var pp: Vector2 = _world_to_map(player_pos)
	draw_circle(pp, 7.5, Color.WHITE)
	draw_circle(pp, 5.2, Color("#E5383B"))
