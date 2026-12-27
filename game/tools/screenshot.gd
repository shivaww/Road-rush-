extends SceneTree

# Captures screenshots of Main Menu, Settings, all 3 camera views (CHASE, HOOD, COCKPIT),
# loop flyover, hill hairpin drift, and river bridge.
func _init() -> void:
	call_deferred("_run")


func _snap(name: String) -> void:
	for _f in range(6):
		await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://../shots/" + name + ".png"))
	print("Saved shot: ", name)


func _place_and_snap(inst: Node, shot_name: String, s_val: float, lat_val: float, speed_val: float, cam_mode: int, drifting: bool = false, drift_dir: float = 0.0, drift_tier: int = 0, steer_val: float = 0.0) -> void:
	inst.cam_view = cam_mode
	inst._cam_blend_t = 1.0
	inst._pending_cam_view = -1
	inst._cam_fade_t = 0.0
	inst._hud.set_cam_fade(0.0)
	inst._apply_cockpit_visibility()

	inst.race.car.s = s_val
	inst.race.car.lat = lat_val
	inst.race.car.speed = speed_val
	inst.race.car.drifting = drifting
	inst.race.car.drift_dir = drift_dir
	inst.race.car.drift_tier = drift_tier
	inst.race.car.drift_time = 2.5 if drift_tier == 2 else (1.4 if drift_tier == 1 else 0.0)
	inst.race.car.drift_score = 480 if drifting else 0
	inst.race.car.drift_combo = 2 if drifting else 0
	inst._vis_yaw = (drift_dir * 16.0) if drifting else (steer_val * 4.0)
	inst._steer_smooth = steer_val
	inst.race.hit_cooldown = 0.0

	# Snap camera heading to road heading immediately for clean screenshot
	var smp: Dictionary = inst.Track.sample_at(s_val)
	inst._cam_heading = float(smp["heading"])

	inst._sync_car_transform()
	inst._update_camera(1.0)
	inst._update_chunk_culling()
	inst._update_traffic_visuals()
	if inst._cockpit_wheel != null:
		inst._cockpit_wheel.rotation.z = -steer_val * deg_to_rad(55.0)
	if inst._cockpit_needle != null:
		var spd_t: float = clampf(speed_val / 50.0, 0.0, 1.0)
		inst._cockpit_needle.rotation.z = lerpf(deg_to_rad(125.0), deg_to_rad(-125.0), spd_t)
	var empty_rivals: Array[Vector3] = []
	inst._hud.update_hud(
		s_val, speed_val, inst.race.time_remaining(),
		drifting, inst.race.car.drift_time, drift_tier,
		inst.race.car.drift_score, inst.race.car.drift_combo,
		(speed_val > 46.0), "", true,
		inst._car_root.position, empty_rivals
	)
	inst._effects.set_drift_tier(drifting, drift_tier)
	inst._effects.update_motion_streaks(speed_val, 0.016)
	await _snap(shot_name)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../shots"))

	# 1. Main Menu showroom
	var menu_inst: Node = (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu_inst)
	current_scene = menu_inst
	await _snap("00_main_menu")
	menu_inst.queue_free()
	await process_frame

	# 2. Settings / Garage screen (shows Camera View selector)
	var set_inst: Node = (load("res://scenes/settings.tscn") as PackedScene).instantiate()
	root.add_child(set_inst)
	current_scene = set_inst
	await _snap("01_settings")
	set_inst.queue_free()
	await process_frame

	# 3. Race scene: all 3 views + signature track sections
	var inst: Node = (load("res://scenes/race.tscn") as PackedScene).instantiate()
	root.add_child(inst)
	current_scene = inst
	for _i in range(8):
		await process_frame

	inst.race.start_racing()

	# Three camera views on city start straight
	await _place_and_snap(inst, "02_chase_straight", 180.0, 1.75, 48.0, 0)
	await _place_and_snap(inst, "03_hood_straight", 180.0, 1.75, 42.0, 1)
	await _place_and_snap(inst, "04_cockpit_straight", 180.0, 1.75, 42.0, 2)

	# 270-degree Loop Flyover (CHASE view seeing lower road)
	await _place_and_snap(inst, "05_chase_loop_flyover", 3620.0, 0.0, 38.0, 0, true, 1.0, 1, 1.0)

	# Hill Hairpin (COCKPIT view with steering wheel turned + corner warning)
	await _place_and_snap(inst, "06_cockpit_hairpin", 4270.0, 1.75, 34.0, 2, false, 0.0, 0, -1.0)

	# Hill Hairpin Drift (CHASE view with Tier-2 orange sparks + rock wall)
	await _place_and_snap(inst, "07_chase_drift_hairpin", 4350.0, -1.5, 36.0, 0, true, -1.0, 2, -1.0)

	# 800m Cable-Stayed River Bridge (HOOD view)
	await _place_and_snap(inst, "08_hood_river_bridge", 6520.0, 1.75, 46.0, 1)


	# Part A perf telemetry at s = 100, 2700, 5000, 7500
	print("PERF_LOG: s | draw_calls | primitives | vram_mb")
	for ps in [100.0, 2700.0, 5000.0, 7500.0]:
		inst.cam_view = 0
		inst.race.car.s = ps
		inst.race.car.lat = 1.75
		inst.race.car.speed = 46.0
		var psmp: Dictionary = inst.Track.sample_at(ps)
		inst._cam_heading = float(psmp["heading"])
		inst._sync_car_transform()
		inst._update_camera(1.0)
		inst._update_chunk_culling()
		inst._update_traffic_visuals()
		inst._effects.update_motion_streaks(46.0, 0.016)
		for _f in range(4):
			await process_frame
		var dc: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var prim: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		var vram: float = float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0)
		print("PERF_LOG: s=%d | draw_calls=%d | tris=%d | vram=%.1fMB" % [int(ps), dc, prim, vram])

	quit(0)
