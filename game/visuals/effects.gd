extends Node3D

const Materials = preload("res://visuals/materials.gd")

const MAX_SKIDS: int = 240

var smoke_l: CPUParticles3D
var smoke_r: CPUParticles3D
var exhaust_p: CPUParticles3D
var sparks_p: CPUParticles3D
var debris_p: CPUParticles3D
var confetti_p: CPUParticles3D
var flame_l: MeshInstance3D
var flame_r: MeshInstance3D
var streak_plane: MeshInstance3D

var _skid_mm: MultiMesh
var _skid_idx: int = 0
var _skids_enabled: bool = true
var _smoke_mat_white: StandardMaterial3D
var _spark_mat_white: StandardMaterial3D
var _spark_mat_blue: StandardMaterial3D
var _spark_mat_orange: StandardMaterial3D
var _streak_mat: StandardMaterial3D


func setup(car_tilt: Node3D, world_root: Node3D, particle_scale: float, skids_on: bool) -> void:
	_skids_enabled = skids_on
	_smoke_mat_white = Materials.solid("#E4E7EC", 1.0)
	_spark_mat_white = Materials.emissive("#F5F8FF", 2.8)
	_spark_mat_blue = Materials.emissive("#38BDF8", 3.2)
	_spark_mat_orange = Materials.emissive("#FF7A00", 3.6)

	var smoke_cnt: int = maxi(4, int(round(16.0 * particle_scale)))
	smoke_l = _make_particles(smoke_cnt, 0.42, Vector3(-0.82, 0.18, 1.45), _smoke_mat_white, 0.22)
	smoke_r = _make_particles(smoke_cnt, 0.42, Vector3(0.82, 0.18, 1.45), _smoke_mat_white, 0.22)
	car_tilt.add_child(smoke_l)
	car_tilt.add_child(smoke_r)

	exhaust_p = _make_particles(maxi(3, int(round(10.0 * particle_scale))), 0.32, Vector3(0.0, 0.36, 2.35), Materials.solid("#C7CCD4", 1.0), 0.12)
	car_tilt.add_child(exhaust_p)

	sparks_p = _make_particles(maxi(4, int(round(16.0 * particle_scale))), 0.28, Vector3(0.0, 0.30, 1.50), _spark_mat_white, 0.085)
	sparks_p.initial_velocity_min = 4.5
	sparks_p.initial_velocity_max = 9.5
	car_tilt.add_child(sparks_p)

	debris_p = _make_particles(10, 0.65, Vector3(0.0, 0.8, 0.0), Materials.solid("#2B303A", 0.7), 0.20)
	debris_p.one_shot = true
	debris_p.explosiveness = 0.95
	debris_p.initial_velocity_min = 6.0
	debris_p.initial_velocity_max = 12.0
	debris_p.gravity = Vector3(0, -18.0, 0)
	car_tilt.add_child(debris_p)

	confetti_p = _make_particles(maxi(8, int(round(32.0 * particle_scale))), 1.5, Vector3(0.0, 2.5, 0.0), Materials.emissive("#FFC300", 1.4), 0.18)
	confetti_p.one_shot = true
	confetti_p.explosiveness = 0.85
	confetti_p.initial_velocity_min = 5.0
	confetti_p.initial_velocity_max = 11.0
	car_tilt.add_child(confetti_p)

	# Blue boost flame cones at twin center-exit exhausts
	flame_l = _make_flame(Vector3(-0.24, 0.34, 2.62))
	flame_r = _make_flame(Vector3(0.24, 0.34, 2.62))
	car_tilt.add_child(flame_l)
	car_tilt.add_child(flame_r)

	# Road-hugging motion streaks plane (Part B #5: fades in above 40 m/s, zero full-screen blur)
	_streak_mat = Materials.motion_streak_material()
	streak_plane = MeshInstance3D.new()
	var sqm := QuadMesh.new()
	sqm.size = Vector2(13.5, 22.0)
	streak_plane.mesh = sqm
	streak_plane.rotation_degrees.x = -90.0
	streak_plane.position = Vector3(0.0, 0.06, -4.5)
	streak_plane.material_override = _streak_mat
	streak_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	streak_plane.visible = false
	car_tilt.add_child(streak_plane)

	# Skid mark ring buffer (pooled MultiMesh — zero allocations in _process)
	_skid_mm = MultiMesh.new()
	_skid_mm.transform_format = MultiMesh.TRANSFORM_3D
	var qm := QuadMesh.new()
	qm.size = Vector2(0.32, 1.15)
	_skid_mm.mesh = qm
	_skid_mm.instance_count = MAX_SKIDS
	var hidden := Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -50, 0))
	for i in range(MAX_SKIDS):
		_skid_mm.set_instance_transform(i, hidden)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _skid_mm
	mmi.material_override = Materials.solid("#14161A", 0.95)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(mmi)


func _make_particles(amount: int, lifetime: float, pos: Vector3, mat: Material, sz: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(sz, sz, sz)
	bm.material = mat
	p.mesh = bm
	p.amount = amount
	p.lifetime = lifetime
	p.position = pos
	p.emitting = false
	p.direction = Vector3(0, 0.6, 1.0)
	p.spread = 35.0
	p.gravity = Vector3(0, 1.5, 0)
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.5
	return p


func _make_flame(pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.01; cm.bottom_radius = 0.13; cm.height = 0.72; cm.radial_segments = 8
	mi.mesh = cm
	mi.rotation_degrees.x = 90.0
	mi.position = pos
	mi.material_override = Materials.emissive("#38B6FF", 3.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	return mi


func warmup_materials() -> void:
	# Part A #10: Briefly activate pooled effects during intro so shaders compile before gameplay
	if smoke_l != null:
		smoke_l.emitting = true
		smoke_l.emitting = false
	if sparks_p != null:
		sparks_p.emitting = true
		sparks_p.emitting = false
	if streak_plane != null:
		streak_plane.visible = true
		streak_plane.visible = false


func update_motion_streaks(speed: float, dt: float) -> void:
	if streak_plane == null or _streak_mat == null:
		return
	var alpha: float = clampf((speed - 40.0) / 14.0, 0.0, 0.72)
	streak_plane.visible = alpha > 0.01
	if streak_plane.visible:
		_streak_mat.albedo_color = Color(1.0, 1.0, 1.0, alpha)
		_streak_mat.uv1_offset.y = fmod(_streak_mat.uv1_offset.y - speed * dt * 0.18, 1.0)


func set_drift_tier(active: bool, tier: int) -> void:
	smoke_l.emitting = active
	smoke_r.emitting = active
	sparks_p.emitting = active
	if active:
		var smat: StandardMaterial3D = _spark_mat_white
		if tier >= 2:
			smat = _spark_mat_orange
		elif tier == 1:
			smat = _spark_mat_blue
		(sparks_p.mesh as BoxMesh).material = smat


func set_drift_smoke(active: bool) -> void:
	set_drift_tier(active, 0)


func set_boost_flames(active: bool, time_sec: float) -> void:
	flame_l.visible = active
	flame_r.visible = active
	if active:
		var pulse: float = 0.85 + 0.35 * sin(time_sec * 42.0)
		flame_l.scale = Vector3(1.0, pulse, 1.0)
		flame_r.scale = Vector3(1.0, pulse, 1.0)


func set_exhaust(_active: bool) -> void:
	pass


func set_boost(active: bool) -> void:
	set_boost_flames(active, Time.get_ticks_msec() * 0.001)


func set_sparks(active: bool, _lat_offset: float = 0.0) -> void:
	sparks_p.emitting = active


func trigger_crash() -> void:
	debris_p.restart()
	debris_p.emitting = true


func trigger_finish_confetti() -> void:
	confetti_p.restart()
	confetti_p.emitting = true


func add_skid_pair(world_pos: Vector3, yaw_rad: float) -> void:
	if not _skids_enabled:
		return
	var right := Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad))
	var b := Basis(Vector3.UP, yaw_rad) * Basis(Vector3.RIGHT, -PI * 0.5)
	for side in [-0.82, 0.82]:
		var p: Vector3 = world_pos + right * side + Vector3(0.0, 0.04, 0.0)
		_skid_mm.set_instance_transform(_skid_idx, Transform3D(b, p))
		_skid_idx = (_skid_idx + 1) % MAX_SKIDS
