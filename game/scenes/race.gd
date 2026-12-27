extends Node3D

const Track = preload("res://logic/track.gd")
const Traffic = preload("res://logic/traffic.gd")
const RaceLogic = preload("res://logic/race.gd")
const Placement = preload("res://logic/placement.gd")
const Protocol = preload("res://logic/protocol.gd")

const Materials = preload("res://visuals/materials.gd")
const RoadMesh = preload("res://visuals/road_mesh.gd")
const CarMesh = preload("res://visuals/car_mesh.gd")
const VehicleMesh = preload("res://visuals/vehicle_mesh.gd")
const Trees = preload("res://visuals/trees.gd")
const Buildings = preload("res://visuals/buildings.gd")
const Scenery = preload("res://visuals/scenery.gd")
const People = preload("res://visuals/people.gd")
const Effects = preload("res://visuals/effects.gd")
const SFX = preload("res://audio/sfx.gd")
const HUDScene = preload("res://scenes/hud.tscn")
const Supabase = preload("res://net/supabase.gd")

enum CamView { CHASE = 0, HOOD = 1, COCKPIT = 2 }
const CAM_NAMES: Array[String] = ["CHASE", "HOOD", "COCKPIT"]

var race: RaceLogic = RaceLogic.new()
var _sfx: Node
var _hud: CanvasLayer
var _effects: Node3D
var _people: Node3D
var _cam: Camera3D
var _car_root: Node3D
var _car_yaw: Node3D
var _car_tilt: Node3D
var _cockpit_root: Node3D
var _cockpit_wheel: Node3D
var _cockpit_needle: Node3D
var _wheels: Array[Node3D] = []
var _front_wheels: Array[Node3D] = []
var _start_lamps: Array[MeshInstance3D] = []
var _traffic_pool: Array[Dictionary] = []
var _cross_cars: Array[Node3D] = []
var _remote_cars: Dictionary = {}
var _cull_chunks: Array[Dictionary] = []
var _draw_dist: float = 350.0
var _room_client: Node = null
var _supa: Node

# Animation & Camera state
var _vis_yaw: float = 0.0
var _vis_pitch: float = 0.0
var _vis_roll: float = 0.0
var _vis_drop: float = 0.0
var _vis_wheel_steer: float = 0.0
var _steer_smooth: float = 0.0
var _crash_shake: float = 0.0
var _close_roll: float = 0.0
var _close_roll_t: float = 0.0
var _last_drift_tier: int = 0
var _skid_timer: float = 0.0
var _go_hide_timer: float = 0.0
var _last_sec_tick: int = 11
var _was_braking: bool = false
var _result_shown: bool = false
var _idle_t: float = 0.0

var cam_view: int = CamView.CHASE
var _cam_heading: float = 0.0
var _cam_drift_slide: float = 0.0
var _cam_brake_pull: float = 0.0
var _cam_boost_back: float = 0.0
var _cam_fov: float = 68.0
var _cam_blend_t: float = 1.0
var _cam_from_pos := Vector3.ZERO
var _cam_from_look := Vector3.ZERO
var _cam_from_fov: float = 68.0
var _cam_fade_t: float = 0.0
var _pending_cam_view: int = -1
var _bench_t: float = 0.0
var _bench_frames: int = 0
var _intro_warmup_frames: int = 3
var _cull_timer: float = 0.0


func _ready() -> void:
	var preset: Dictionary = Config.get_preset(Save.graphics)
	_draw_dist = float(preset["draw_distance"])
	get_viewport().scaling_3d_scale = float(preset["res_scale"])
	cam_view = clampi(Save.camera_view, 0, 2)

	_sfx = SFX.new()
	add_child(_sfx)
	_supa = Supabase.new()
	add_child(_supa)

	race.setup(Config.next_seed, Config.next_mode_online, Config.next_slot)

	# Build entire 8.1 km world in 100 m distance-culled chunks
	Scenery.build_sky_and_light(self, _draw_dist, bool(preset["glow"]))
	_cull_chunks.append_array(RoadMesh.build_road(self))
	_start_lamps = Scenery.build_gantries(self)
	_cull_chunks.append_array(Scenery.build_lamps_and_poles(self, -1.0, _draw_dist))

	var world_data: Dictionary = Placement.generate_world(Config.next_seed, float(preset["density"]))
	_cull_chunks.append_array(Trees.build_trees(self, world_data["trees"], float(preset["tree_3d_dist"]), _draw_dist))
	_cull_chunks.append_array(Buildings.build_buildings(self, world_data["buildings"]))
	_cull_chunks.append_array(Scenery.build_props(self, world_data["props"], _draw_dist))

	_people = People.new()
	add_child(_people)
	_people.build_crowd(int(preset["people"]))

	# Player Ferrari car + Cockpit interior
	var col_idx: int = Config.next_slot if Config.next_mode_online else Save.car_color
	var paint_col: Color = Config.CAR_COLORS[clampi(col_idx, 0, 4)]
	_car_root = CarMesh.build_player_car(paint_col)
	add_child(_car_root)
	_car_yaw = _car_root.get_node("Yaw")
	_car_tilt = _car_root.get_node("Yaw/Tilt")
	for wname in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
		var wn: Node3D = _car_yaw.get_node(wname)
		_wheels.append(wn.get_node("Spin"))
		if wname == "WheelFL" or wname == "WheelFR":
			_front_wheels.append(wn)

	var ck: Dictionary = CarMesh.build_cockpit(paint_col)
	_cockpit_root = ck["root"]
	_cockpit_wheel = ck["wheel"]
	_cockpit_needle = ck["needle"]
	_car_yaw.add_child(_cockpit_root)

	_effects = Effects.new()
	add_child(_effects)
	_effects.setup(_car_tilt, self, float(preset["particles"]), bool(preset["skids"]))
	_effects.warmup_materials()

	_build_traffic_pool()
	_build_cross_road_cars()

	# Single Camera3D shared across all 3 views
	_cam = Camera3D.new()
	_cam.far = _draw_dist + 90.0
	_cam.near = 0.08
	_cam.fov = 68.0
	add_child(_cam)

	# HUD
	_hud = HUDScene.instantiate()
	add_child(_hud)
	_hud.setup(_sfx, Config.next_mode_online)
	_hud.pause_pressed.connect(_on_pause_toggle)
	_hud.resume_pressed.connect(_on_pause_toggle)
	_hud.restart_pressed.connect(_on_restart)
	_hud.menu_pressed.connect(_on_menu)
	_hud.skip_intro_pressed.connect(func() -> void:
		_intro_warmup_frames = 0
		_hud.set_cam_fade(0.0)
		race.skip_intro()
	)
	_hud.camera_cycle_pressed.connect(cycle_camera_view)

	# Online room client handoff
	if Config.next_mode_online and Config.active_room_client != null:
		_room_client = Config.active_room_client
		Config.active_room_client = null
		add_child(_room_client)
		_room_client.results_received.connect(_on_online_results)
		for p in Config.next_players:
			var sl: int = int(p["slot"])
			if sl != Config.next_slot:
				var rc: Node3D = CarMesh.build_player_car(Config.CAR_COLORS[clampi(sl, 0, 4)], str(p.get("name", "P" + str(sl + 1))))
				rc.position = Track.world_pos(0.0, RaceLogic.ONLINE_START_LATS[clampi(sl, 0, 4)])
				add_child(rc)
				_remote_cars[sl] = rc

	_sync_car_transform()
	_cam_heading = float(Track.sample_at(0.0)["heading"])
	_apply_cockpit_visibility()
	_update_camera(1.0)
	_update_chunk_culling()


func set_camera_view(new_view: int, instant: bool = false) -> void:
	var target: int = clampi(new_view, 0, 2)
	Save.camera_view = target
	Save.save_settings()
	if instant:
		cam_view = target
		_pending_cam_view = -1
		_cam_blend_t = 1.0
		_cam_fade_t = 0.0
		_hud.set_cam_fade(0.0)
		_apply_cockpit_visibility()
		_update_camera(1.0)
		return
	if target == cam_view:
		return
	# Fade 0.1s to/from COCKPIT; blend 0.35s between CHASE and HOOD
	if target == CamView.COCKPIT or cam_view == CamView.COCKPIT:
		_pending_cam_view = target
		_cam_fade_t = 0.1
	else:
		_cam_from_pos = _cam.global_position
		_cam_from_look = _cam.global_position - _cam.global_transform.basis.z * 8.0
		_cam_from_fov = _cam.fov
		cam_view = target
		_cam_blend_t = 0.0
		_apply_cockpit_visibility()
	_hud.show_popup(CAM_NAMES[target] + " VIEW", Color("#38BDF8"), 1.0)


func cycle_camera_view() -> void:
	set_camera_view((cam_view + 1) % 3, false)


func _apply_cockpit_visibility() -> void:
	var in_cockpit: bool = (cam_view == CamView.COCKPIT) and (race.state == RaceLogic.State.RACING or race.state == RaceLogic.State.COUNTDOWN or race.state == RaceLogic.State.PAUSED)
	CarMesh.set_exterior_visible(_car_root, not in_cockpit)
	if _cockpit_root != null:
		_cockpit_root.visible = in_cockpit


func _build_traffic_pool() -> void:
	var types: Array[String] = ["hatchback", "sedan", "auto", "van", "lorry", "tanker", "bus"]
	var counts: Array[int] = [7, 6, 5, 4, 3, 2, 3]
	for i in range(types.size()):
		for c in range(counts[i]):
			var node: Node3D = VehicleMesh.build_vehicle(types[i], c)
			node.visible = false
			add_child(node)
			_traffic_pool.append({"type": types[i], "color_idx": c, "node": node, "in_use": false})


func _build_cross_road_cars() -> void:
	var csmp: Dictionary = Track.sample_at(Track.CROSS_ROAD_S)
	var cpos: Vector3 = csmp["pos"]
	var cright: Vector3 = csmp["right"]
	var chead: float = float(csmp["heading"])
	var cfwd := Vector3(sin(chead), 0.0, -cos(chead))
	for i in range(4):
		var v: Node3D = VehicleMesh.build_vehicle("sedan" if i % 2 == 0 else "hatchback", i)
		var off_lat: float = -55.0 + float(i) * 35.0
		var off_fwd: float = -3.0 if i % 2 == 0 else 3.0
		v.position = Vector3(cpos.x, 0.05, cpos.z) + cright * off_lat + cfwd * off_fwd
		v.rotation.y = -chead + (-PI * 0.5 if i % 2 == 0 else PI * 0.5)
		v.set_meta("lat", off_lat)
		v.set_meta("fwd", off_fwd)
		add_child(v)
		_cross_cars.append(v)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if not Config.next_mode_online and (race.state == RaceLogic.State.RACING or race.state == RaceLogic.State.PAUSED):
			_on_pause_toggle()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		if not Config.next_mode_online and race.state == RaceLogic.State.RACING:
			_on_pause_toggle()


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_idle_t += dt

	var gas: bool = _hud.input.get_throttle()
	var brake: bool = _hud.input.get_brake()
	var steer: float = _hud.input.get_steer()

	race.step(dt, gas, brake, steer)
	_handle_events()
	_sync_car_transform()
	_animate_car(dt, gas, brake, steer)
	_update_traffic_visuals()
	_update_cross_road(dt)
	_people.update_crowd(dt, race.car.s)
	_update_camera(dt)
	_cull_timer += dt
	if _cull_timer >= 0.12:
		_cull_timer = 0.0
		_update_chunk_culling()
	_update_audio()
	_update_online(dt)

	var pos_str: String = "SOLO"
	var rival_pos_arr: Array[Vector3] = []
	if Config.next_mode_online:
		var rank: int = 1
		for rc in _remote_cars.values():
			rival_pos_arr.append((rc as Node3D).position)
			if float((rc as Node3D).get_meta("s", 0.0)) > race.car.s:
				rank += 1
		pos_str = "POS %d/%d" % [rank, _remote_cars.size() + 1]

	_hud.update_hud(
		race.car.s, race.car.speed, race.time_remaining(),
		race.car.drifting, race.car.drift_time, race.car.drift_tier,
		race.car.drift_score, race.car.drift_combo,
		(race.car.boost_left > 0.0 or race.car.speed > 46.0),
		pos_str, race.state == RaceLogic.State.RACING,
		_car_root.position, rival_pos_arr
	)

	if _go_hide_timer > 0.0:
		_go_hide_timer -= dt
		if _go_hide_timer <= 0.0:
			_hud.set_countdown_text("")

	if race.state == RaceLogic.State.RESULT and not _result_shown:
		_result_shown = true
		_sfx.stop_all_loops()
		if not Config.next_mode_online:
			if race.won:
				Save.record_solo_win(race.finish_time, race.stars)
				_supa.submit_solo_time(int(round(race.finish_time * 1000.0)))
				_sfx.play_oneshot("win", true)
			else:
				_sfx.play_oneshot("lose", true)
			_hud.show_solo_result(race.won, race.finish_time, race.stars, race.overtakes, race.close_overtakes, race.distance_remaining(), race.car.drift_score)


func _update_chunk_culling() -> void:
	var cam_p: Vector3 = _cam.global_position
	var cam_fwd: Vector3 = -_cam.global_transform.basis.z
	if race != null and (race.state == RaceLogic.State.INTRO or race.state == RaceLogic.State.COUNTDOWN):
		var h0: float = float(Track.sample_at(race.car.s)["heading"])
		cam_fwd = Vector3(sin(h0), 0.0, -cos(h0))
		cam_p = _car_root.position - cam_fwd * 6.0
	var fx: float = cam_fwd.x
	var fz: float = cam_fwd.z
	var ps: float = race.car.s if race != null else 0.0
	var max_d: float = _draw_dist + 60.0
	var max_d_sq: float = max_d * max_d
	var bld_d_sq: float = minf(_draw_dist, 210.0) * minf(_draw_dist, 210.0)
	for ch in _cull_chunks:
		var cp: Vector3 = ch["center"]
		var dx: float = cp.x - cam_p.x
		var dz: float = cp.z - cam_p.z
		var d2: float = dx * dx + dz * dz
		var dot_fwd: float = dx * fx + dz * fz
		var vis: bool = d2 <= max_d_sq and dot_fwd >= -95.0
		if vis and ch.get("kind", "") == "bld":
			var cs: float = float(ch.get("s", ps))
			vis = d2 <= bld_d_sq and cs >= ps - 80.0 and cs <= ps + 240.0
		(ch["node"] as Node3D).visible = vis


func _handle_events() -> void:
	if race.state == RaceLogic.State.COUNTDOWN:
		_apply_cockpit_visibility()
		_hud.set_countdown_text(str(race.countdown_number))
		if race.ev_countdown_tick > 0:
			_sfx.play_oneshot("beep")
	if race.ev_go:
		_hud.set_countdown_text("GO!")
		_go_hide_timer = 0.8
		_sfx.play_oneshot("go", true)
		var green_m := Materials.emissive("#2BB673", 3.0)
		for lamp in _start_lamps:
			lamp.material_override = green_m
	if race.ev_checkpoint_bonus > 0.0:
		_hud.show_popup("+%ds  %s!" % [int(round(race.ev_checkpoint_bonus)), race.ev_checkpoint_name], Color("#38BDF8"), 1.35)
		_sfx.play_oneshot("go", true)
	if race.car.boost_triggered:
		var bcol: Color = Color("#FF7A00") if race.car.last_boost_tier >= 2 else Color("#38BDF8")
		_hud.show_popup("+%d DRIFT BOOST!" % race.car.last_drift_points, bcol, 0.9)
		_sfx.play_oneshot("boost")
	if race.ev_hit:
		_crash_shake = 0.6
		_effects.trigger_crash()
		if cam_view == CamView.COCKPIT:
			_hud.trigger_windscreen_flash()
		Save.vibrate(120)
		_sfx.play_oneshot("crash_big" if race.ev_hit_heavy else "crash_small", true)
	if race.ev_overtake:
		_sfx.play_oneshot("pass")
	if race.ev_close_overtake:
		_close_roll = -race.ev_close_side * 1.0
		_close_roll_t = 0.2
		_hud.show_popup("CLOSE!", Color("#FFC300"))
		_sfx.play_oneshot("close")
		if race.ev_close_honk:
			if race.ev_close_type in ["lorry", "bus", "tanker"]:
				_sfx.play_oneshot("horn_truck")
			elif race.ev_close_type == "auto":
				_sfx.play_oneshot("horn_auto")
			else:
				_sfx.play_oneshot("horn_car")
	if race.ev_finished:
		_apply_cockpit_visibility()
		if race.won:
			_effects.trigger_confetti()
		if Config.next_mode_online and _room_client != null and race.won:
			_room_client.send_finish(int(round(race.finish_time * 1000.0)))

	# Last 10s countdown tick
	if race.state == RaceLogic.State.RACING and not Config.next_mode_online:
		var rem_i: int = int(ceil(race.time_remaining()))
		if rem_i <= 10 and rem_i < _last_sec_tick and rem_i > 0:
			_last_sec_tick = rem_i
			_sfx.play_oneshot("beep")
		elif rem_i > 10:
			_last_sec_tick = 11


func _sync_car_transform() -> void:
	_car_root.position = Track.world_pos(race.car.s, race.car.lat)
	_car_root.rotation.y = Track.road_yaw(race.car.s)


func _animate_car(dt: float, gas: bool, brake: bool, steer: float) -> void:
	var c := race.car
	_steer_smooth = lerpf(_steer_smooth, steer, 1.0 - exp(-10.0 * dt))

	var target_yaw: float = -25.0 * c.drift_dir if c.drifting else -8.0 * steer
	var target_roll: float = 7.0 * c.drift_dir if c.drifting else 5.0 * steer
	var target_pitch: float = 0.0
	var target_drop: float = 0.0
	var target_wheel: float = 18.0 * c.drift_dir if c.drifting else -25.0 * steer
	var rate: float = 7.0 if c.drifting else 10.0

	if c.boost_left > 0.0:
		target_pitch = 3.0
	elif brake and not c.drifting:
		target_pitch = -4.0
		target_drop = -0.04
	elif gas and c.speed > 2.0:
		target_pitch = 2.0

	if c.scraping:
		target_roll += -3.0 * signf(c.lat)
	if _close_roll_t > 0.0:
		_close_roll_t -= dt
		target_roll += _close_roll

	var k: float = 1.0 - exp(-rate * dt)
	_vis_yaw = lerpf(_vis_yaw, target_yaw, k)
	_vis_pitch = lerpf(_vis_pitch, target_pitch, 1.0 - exp(-8.0 * dt))
	_vis_roll = lerpf(_vis_roll, target_roll, k)
	_vis_drop = lerpf(_vis_drop, target_drop, 1.0 - exp(-10.0 * dt))
	_vis_wheel_steer = lerpf(_vis_wheel_steer, target_wheel, k)

	var shake_yaw: float = 0.0
	if _crash_shake > 0.0:
		_crash_shake = maxf(_crash_shake - dt, 0.0)
		shake_yaw = sin(_crash_shake * 55.0) * 12.0 * (_crash_shake / 0.6)

	var bob: float = sin(_idle_t * TAU * 8.0) * 0.01 if c.speed < 2.0 else 0.0
	_car_yaw.rotation_degrees.y = _vis_yaw + shake_yaw
	_car_tilt.rotation_degrees.x = _vis_pitch
	_car_tilt.rotation_degrees.z = _vis_roll
	_car_tilt.position.y = _vis_drop + bob

	# Crash blink (1.2 s) only when exterior is visible
	if cam_view != CamView.COCKPIT:
		_car_tilt.visible = true if race.hit_cooldown <= 0.0 else (int(race.hit_cooldown * 16.0) % 2 == 0)
	else:
		_car_tilt.visible = true

	# Cockpit animations: SteeringWheel turns steer_smooth * 100 deg (counter-steers 60 deg in drift), NeedleSpeed -120..+120 deg
	if _cockpit_wheel != null:
		var wheel_deg: float = (60.0 * c.drift_dir) if c.drifting else (-_steer_smooth * 100.0)
		_cockpit_wheel.rotation_degrees.z = lerpf(_cockpit_wheel.rotation_degrees.z, wheel_deg, 1.0 - exp(-12.0 * dt))
	if _cockpit_needle != null:
		var kmh: float = clampf(c.speed * 3.6, 0.0, 200.0)
		var needle_deg: float = lerpf(120.0, -120.0, kmh / 200.0)
		_cockpit_needle.rotation_degrees.z = needle_deg

	# Wheels spin & front wheel steer
	for w in _wheels:
		w.rotate_x(-c.speed / 0.36 * dt)
	for fw in _front_wheels:
		fw.rotation_degrees.y = _vis_wheel_steer

	CarMesh.set_braking_lights(_car_root, brake or race.state == RaceLogic.State.FINISHING)
	if brake and not _was_braking and c.speed > 20.0:
		_sfx.play_oneshot("brake")
	_was_braking = brake

	# 3-Tier Drift sparks & effects
	if c.drifting and c.drift_tier > _last_drift_tier:
		_last_drift_tier = c.drift_tier
		if c.drift_tier == 1:
			_hud.show_popup("BLUE SPARKS!", Color("#38BDF8"), 0.55)
		elif c.drift_tier >= 2:
			_hud.show_popup("ORANGE MAX BOOST!", Color("#FF7A00"), 0.65)
	elif not c.drifting:
		_last_drift_tier = 0

	_effects.set_drift_tier(c.drifting, c.drift_tier)
	_effects.set_exhaust(gas or c.speed < 2.0)
	_effects.set_boost(c.boost_left > 0.0)
	_effects.set_sparks(c.scraping or c.drifting, 0.95 * signf(c.lat) if c.scraping else 0.0)

	if c.drifting or (brake and c.speed > 25.0):
		_skid_timer += dt
		if _skid_timer >= 0.05:
			_skid_timer = 0.0
			_effects.add_skid_pair(_car_root.position, _car_root.rotation.y + deg_to_rad(_vis_yaw))


func _update_traffic_visuals() -> void:
	for entry in _traffic_pool:
		entry["in_use"] = false

	var ps: float = race.car.s
	for tc in race.traffic_cars:
		var ts: float = Traffic.position_at(tc, race.race_time)
		if ts < ps - 50.0 or ts > ps + 300.0:
			continue
		var vtype: String = tc["type"]
		var chosen: Dictionary = {}
		for entry in _traffic_pool:
			if not bool(entry["in_use"]) and String(entry["type"]) == vtype:
				chosen = entry
				break
		if chosen.is_empty():
			continue
		chosen["in_use"] = true
		var node: Node3D = chosen["node"]
		node.visible = true
		node.position = Track.world_pos(ts, float(tc["lat"]))
		node.rotation.y = Track.road_yaw(ts)

	for entry in _traffic_pool:
		if not bool(entry["in_use"]):
			(entry["node"] as Node3D).visible = false


func _update_cross_road(dt: float) -> void:
	var csmp: Dictionary = Track.sample_at(Track.CROSS_ROAD_S)
	var cpos: Vector3 = csmp["pos"]
	var cright: Vector3 = csmp["right"]
	var chead: float = float(csmp["heading"])
	var cfwd := Vector3(sin(chead), 0.0, -cos(chead))
	for i in range(_cross_cars.size()):
		var v: Node3D = _cross_cars[i]
		var dir: float = 1.0 if i % 2 == 0 else -1.0
		var lat: float = float(v.get_meta("lat")) + dir * 11.0 * dt
		if lat > 70.0:
			lat = -70.0
		elif lat < -70.0:
			lat = 70.0
		v.set_meta("lat", lat)
		var off_fwd: float = float(v.get_meta("fwd"))
		v.position = Vector3(cpos.x, 0.05, cpos.z) + cright * lat + cfwd * off_fwd


func _compute_view_pose(view: int, dt: float) -> Dictionary:
	var c := race.car
	var speed_t: float = clampf(c.speed / 50.0, 0.0, 1.0)
	var smp: Dictionary = Track.sample_at(c.s)
	var road_head: float = float(smp["heading"])
	_cam_heading = lerp_angle(_cam_heading, road_head, 1.0 - exp(-5.0 * dt))

	var target_slide: float = (-1.2 * c.drift_dir) if c.drifting else 0.0
	var target_pull: float = 0.6 if (_hud.input.get_brake() and not c.drifting) else 0.0
	var target_boost_b: float = 1.5 if c.boost_left > 0.0 else 0.0
	_cam_drift_slide = lerpf(_cam_drift_slide, target_slide, 1.0 - exp(-5.0 * dt))
	_cam_brake_pull = lerpf(_cam_brake_pull, target_pull, 1.0 - exp(-6.0 * dt))
	_cam_boost_back = lerpf(_cam_boost_back, target_boost_b, 1.0 - exp(-5.0 * dt))

	var car_pos: Vector3 = _car_root.position
	var pos := Vector3.ZERO
	var look := Vector3.ZERO
	var fov: float = 68.0
	var shake_amp: float = 0.0

	if view == CamView.CHASE:
		# CHASE (Part B #10): low dramatic (0, 1.8, 5.0) -> looks at (0, 0.95, -6), FOV 68..88 (+6 boost)
		var basis_cam := Basis(Vector3.UP, -_cam_heading)
		var z_dist: float = 5.0 - _cam_brake_pull + _cam_boost_back
		var local_off := Vector3(_cam_drift_slide, 1.8, z_dist)
		pos = car_pos + basis_cam * local_off
		look = car_pos + basis_cam * Vector3(_cam_drift_slide * 0.25, 0.95, -6.0)
		fov = lerpf(68.0, 88.0, speed_t) + (6.0 if c.boost_left > 0.0 else 0.0)
		if _crash_shake > 0.3:
			shake_amp = 0.25
		elif c.speed > 40.0 and race.state == RaceLogic.State.RACING:
			shake_amp = 0.01
	else:
		# HOOD or COCKPIT attached to Yaw with 40% of drift yaw, pitch, and roll
		var part_yaw: float = -road_head + deg_to_rad(_vis_yaw * 0.40)
		var brake_pitch: float = -2.0 if (_hud.input.get_brake() and not c.drifting) else 0.0
		var part_pitch: float = deg_to_rad(_vis_pitch * 0.40 + brake_pitch)
		var part_roll: float = deg_to_rad(_vis_roll * 0.40)
		var b := Basis(Vector3.UP, part_yaw) * Basis(Vector3.RIGHT, part_pitch) * Basis(Vector3.BACK, part_roll)
		if view == CamView.HOOD:
			pos = car_pos + b * Vector3(0.0, 1.30, -0.95)
			look = car_pos + b * Vector3(0.0, 1.05, -12.0)
			fov = lerpf(65.0, 80.0, speed_t) + (6.0 if c.boost_left > 0.0 else 0.0)
			if _crash_shake > 0.3:
				shake_amp = 0.08
			elif c.speed > 40.0 and race.state == RaceLogic.State.RACING:
				shake_amp = 0.006
		else:
			# COCKPIT: right-hand drive (0.38, 1.18, 0.25) -> looks at (0.38, 1.05, -12)
			pos = car_pos + b * Vector3(0.38, 1.18, 0.25)
			look = car_pos + b * Vector3(0.38, 1.05, -12.0)
			fov = lerpf(62.0, 72.0, speed_t) + (4.0 if c.boost_left > 0.0 else 0.0)
			if _crash_shake > 0.3:
				shake_amp = 0.05
			elif c.speed > 40.0 and race.state == RaceLogic.State.RACING:
				shake_amp = 0.004

	if shake_amp > 0.0:
		pos.x += randf_range(-shake_amp, shake_amp)
		pos.y += randf_range(-shake_amp * 0.8, shake_amp * 0.8)

	return {"pos": pos, "look": look, "fov": fov}


func _update_camera(dt: float) -> void:
	var c := race.car
	var car_pos: Vector3 = _car_root.position
	var car_basis := Basis(Vector3.UP, _car_root.rotation.y)

	# 0.1 s fade transition to/from COCKPIT
	if _pending_cam_view >= 0:
		_cam_fade_t -= dt
		var alpha: float = clampf(1.0 - (_cam_fade_t / 0.1), 0.0, 1.0)
		_hud.set_cam_fade(alpha)
		if _cam_fade_t <= 0.0:
			cam_view = _pending_cam_view
			_pending_cam_view = -1
			_cam_fade_t = -0.1
			_apply_cockpit_visibility()
	elif _cam_fade_t < 0.0:
		_cam_fade_t = minf(0.0, _cam_fade_t + dt)
		_hud.set_cam_fade(clampf(-_cam_fade_t / 0.1, 0.0, 1.0))
	elif race.state != RaceLogic.State.INTRO:
		_intro_warmup_frames = 0
		_hud.set_cam_fade(0.0)

	if race.state == RaceLogic.State.INTRO:
		if _intro_warmup_frames > 0:
			_intro_warmup_frames -= 1
			_hud.set_cam_fade(1.0)
			race.state_time = 0.0
		else:
			_hud.set_cam_fade(clampf(1.0 - race.state_time / 0.25, 0.0, 1.0))
		var t: float = clampf(race.state_time / RaceLogic.INTRO_DURATION, 0.0, 1.0)
		var st: float = smoothstep(0.0, 1.0, t)
		var angle: float = lerpf(0.28, PI, st)
		var radius: float = lerpf(5.2, 5.0, st) + sin(st * PI) * 0.65
		var cam_h: float = lerpf(1.5, 1.8, st)
		var local_orbit := Vector3(sin(angle) * radius, cam_h, -cos(angle) * radius)
		_cam.position = car_pos + car_basis * local_orbit
		_cam.fov = lerpf(58.0, 68.0, st)
		var look_start := car_pos + Vector3(0.0, 0.85, 0.0)
		var look_end := car_pos + car_basis * Vector3(0.0, 1.0, -6.0)
		_cam.look_at(look_start.lerp(look_end, st), Vector3.UP)
		return

	if race.state == RaceLogic.State.FINISHING or race.state == RaceLogic.State.RESULT:
		var fin_pos := car_pos + car_basis * Vector3(6.0, 2.5, -4.0)
		_cam.position = _cam.position.lerp(fin_pos, 1.0 - exp(-3.0 * dt))
		_cam.fov = lerpf(_cam.fov, 60.0, 1.0 - exp(-4.0 * dt))
		_cam.look_at(car_pos + Vector3(0, 0.9, 0), Vector3.UP)
		return

	var pose: Dictionary = _compute_view_pose(cam_view, dt)
	var target_pos: Vector3 = pose["pos"]
	var target_look: Vector3 = pose["look"]
	var target_fov: float = float(pose["fov"])

	# Smooth 0.35s blend between CHASE and HOOD
	if _cam_blend_t < 1.0:
		_cam_blend_t = minf(1.0, _cam_blend_t + dt / 0.35)
		var sb: float = smoothstep(0.0, 1.0, _cam_blend_t)
		_cam.position = _cam_from_pos.lerp(target_pos, sb)
		_cam.fov = lerpf(_cam_from_fov, target_fov, sb)
		_cam.look_at(_cam_from_look.lerp(target_look, sb), Vector3.UP)
	else:
		_cam.position = target_pos
		_cam_fov = lerpf(_cam_fov, target_fov, 1.0 - exp(-8.0 * dt))
		_cam.fov = _cam_fov
		_cam.look_at(target_look, Vector3.UP)


func _update_audio() -> void:
	var active: bool = race.state == RaceLogic.State.RACING or race.state == RaceLogic.State.COUNTDOWN
	_sfx.update_engine(race.car.speed, active)
	_sfx.set_loop_active("tyre_screech", race.car.drifting and active)
	_sfx.set_loop_active("scrape", race.car.scraping and active)
	_sfx.update_ambience(Track.zone_at(race.car.s), race.car.s, active)


func _update_online(dt: float) -> void:
	if not Config.next_mode_online or _room_client == null:
		return
	var flags: int = 0
	if _hud.input.get_brake():
		flags |= Protocol.FLAG_BRAKING
	if race.state == RaceLogic.State.FINISHING or race.state == RaceLogic.State.RESULT:
		flags |= Protocol.FLAG_FINISHED
	if race.hit_cooldown > 0.0:
		flags |= Protocol.FLAG_CRASHED
	if race.car.drifting:
		flags |= Protocol.FLAG_DRIFTING
	if race.car.boost_left > 0.0:
		flags |= Protocol.FLAG_BOOSTING
	_room_client.send_state_throttled(dt, race.car.s, race.car.lat, _car_root.rotation.y, race.car.speed, flags)

	var interp: Dictionary = _room_client.get_interpolated_players()
	for sl in interp.keys():
		if _remote_cars.has(sl):
			var p: Dictionary = interp[sl]
			var rc: Node3D = _remote_cars[sl]
			rc.position = Track.world_pos(float(p["s"]), float(p["lat"]))
			rc.rotation.y = float(p["yaw"])
			rc.set_meta("s", float(p["s"]))


func _on_online_results(order: Array) -> void:
	var lines: Array[String] = []
	for i in range(order.size()):
		var o: Dictionary = order[i]
		var sl: int = int(o.get("slot", 0))
		var tms: int = int(o.get("time_ms", 0))
		var status: String = "%.2f s" % (float(tms) / 1000.0) if tms > 0 else "DNF"
		lines.append("%d.  Slot %d   %s" % [i + 1, sl + 1, status])
	_hud.show_online_results(lines)


func _on_pause_toggle() -> void:
	race.toggle_pause()
	_hud.show_pause(race.state == RaceLogic.State.PAUSED)


func _on_restart() -> void:
	Config.next_seed = randi_range(1, 99999)
	get_tree().change_scene_to_file("res://scenes/race.tscn")


func _on_menu() -> void:
	if _room_client != null:
		_room_client.disconnect_from_server()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _step_auto_benchmark(dt: float) -> void:
	if Save.benchmark_done or race.state != RaceLogic.State.RACING:
		return
	_bench_t += dt
	_bench_frames += 1
	if _bench_t >= 5.0:
		var avg_fps: float = float(_bench_frames) / maxf(_bench_t, 0.01)
		var chosen: int = 2 if avg_fps >= 54.0 else (1 if avg_fps >= 36.0 else 0)
		Save.graphics = chosen
		Save.benchmark_done = true
		Save.save_settings()
		var p: Dictionary = Config.get_preset(chosen)
		get_viewport().scaling_3d_scale = float(p["res_scale"])
