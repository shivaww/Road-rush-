extends CanvasLayer

const Track = preload("res://logic/track.gd")
const UITheme = preload("res://ui/theme.gd")
const Widgets = preload("res://ui/widgets.gd")
const PedalControl = preload("res://ui/pedals.gd")
const ControlInput = preload("res://logic/control_input.gd")
const MinimapControl = preload("res://ui/minimap.gd")

signal pause_pressed
signal resume_pressed
signal restart_pressed
signal menu_pressed
signal skip_intro_pressed
signal camera_cycle_pressed

var input: ControlInput = ControlInput.new()

var _touches: Dictionary = {} # finger_id -> Vector2
var _btn_left: Control
var _btn_right: Control
var _btn_brake: Control
var _btn_gas: Control
var _pause_btn: Button
var _cam_btn: Button

var _time_lbl: Label
var _dist_lbl: Label
var _speed_lbl: Label
var _rpm_bar: ProgressBar
var _pos_lbl: Label
var _fps_lbl: Label
var _prog_bar: ProgressBar
var _drift_bar: ProgressBar
var _drift_lbl: Label
var _corner_lbl: Label
var _popup_lbl: Label
var _countdown_lbl: Label
var _hint_lbl: Label
var _speed_lines: Control
var _cam_fade: ColorRect
var _crash_flash: ColorRect
var _minimap: Control

var _pause_panel: PanelContainer
var _result_panel: PanelContainer
var _res_title: Label
var _res_body: Label
var _popup_timer: float = 0.0
var _flash_timer: float = 0.0
var _sfx: Node = null
var _is_online: bool = false
var _hint_stage: int = 0


func setup(sfx: Node, is_online: bool) -> void:
	_sfx = sfx
	_is_online = is_online
	_hint_stage = 3 if Save.seen_hints else 0
	_build_ui()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Soft cinematic vignette overlay (Part B #9)
	if ResourceLoader.exists("res://assets/textures/vignette.png"):
		var vig := TextureRect.new()
		vig.texture = load("res://assets/textures/vignette.png")
		vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		vig.set_anchors_preset(Control.PRESET_FULL_RECT)
		vig.stretch_mode = TextureRect.STRETCH_SCALE
		vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(vig)

	# Speed lines overlay (edges only, shown during boost)
	_speed_lines = Control.new()
	_speed_lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	_speed_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speed_lines.visible = false
	root.add_child(_speed_lines)
	for side_x in [0.0, 1876.0]:
		var bar := ColorRect.new()
		bar.color = Color(0.22, 0.78, 1.0, 0.38)
		bar.position = Vector2(side_x, 0.0)
		bar.size = Vector2(44.0, 1080.0)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_speed_lines.add_child(bar)

	# Windscreen crash flash (for COCKPIT) & 0.1s camera switch fade
	_crash_flash = ColorRect.new()
	_crash_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crash_flash.color = Color(1.0, 0.18, 0.12, 0.0)
	_crash_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_crash_flash)

	_cam_fade = ColorRect.new()
	_cam_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cam_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_cam_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_cam_fade)

	# Top telemetry bar (safe area 48 px)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 48.0; top.offset_right = -48.0
	top.offset_top = 36.0; top.offset_bottom = 160.0
	top.add_theme_constant_override("separation", 16)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)

	_pause_btn = Widgets.make_button("II", false, false, UITheme.SIZE_BODY, 118, _sfx)
	_pause_btn.custom_minimum_size = Vector2(118, 118)
	_pause_btn.visible = not _is_online
	_pause_btn.pressed.connect(func() -> void: pause_pressed.emit())
	top.add_child(_pause_btn)

	# Camera switch button right next to Pause (cycles CHASE -> HOOD -> COCKPIT)
	_cam_btn = Widgets.make_button("CAM", false, false, 32, 118, _sfx)
	_cam_btn.custom_minimum_size = Vector2(130, 118)
	_cam_btn.pressed.connect(func() -> void: camera_cycle_pressed.emit())
	top.add_child(_cam_btn)

	# Glass telemetry pill
	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#0E141FD4"), 24, Color(1, 1, 1, 0.16), 2))
	top.add_child(pill)

	var pill_hb := HBoxContainer.new()
	pill_hb.add_theme_constant_override("separation", 20)
	pill_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(pill_hb)

	_time_lbl = Label.new()
	_time_lbl.text = "0:55.0"
	_time_lbl.custom_minimum_size = Vector2(195, 0)
	UITheme.style_label(_time_lbl, 52, Color.WHITE, true)
	pill_hb.add_child(_time_lbl)

	var prog_vb := VBoxContainer.new()
	prog_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prog_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prog_vb.add_theme_constant_override("separation", 6)
	prog_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_hb.add_child(prog_vb)

	var tlen: float = Track.get_length()
	_prog_bar = ProgressBar.new()
	_prog_bar.min_value = 0.0
	_prog_bar.max_value = tlen
	_prog_bar.show_percentage = false
	_prog_bar.custom_minimum_size = Vector2(320, 24)
	UITheme.style_progress_bar(_prog_bar, UITheme.COL_PRIMARY)
	prog_vb.add_child(_prog_bar)

	_dist_lbl = Label.new()
	_dist_lbl.text = "0 / %d m" % int(round(tlen))
	_dist_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_dist_lbl, 24, UITheme.COL_MUTED, false)
	prog_vb.add_child(_dist_lbl)

	_pos_lbl = Label.new()
	_pos_lbl.text = "SOLO"
	UITheme.style_label(_pos_lbl, 34, UITheme.COL_PRIMARY, true)
	pill_hb.add_child(_pos_lbl)

	_fps_lbl = Label.new()
	_fps_lbl.text = "60 FPS"
	UITheme.style_label(_fps_lbl, 22, UITheme.COL_MUTED, false)
	pill_hb.add_child(_fps_lbl)

	# Top-right Minimap (below top bar)
	_minimap = MinimapControl.new()
	_minimap.anchor_left = 1.0
	_minimap.anchor_right = 1.0
	_minimap.anchor_top = 0.0
	_minimap.anchor_bottom = 0.0
	_minimap.offset_left = -296.0
	_minimap.offset_right = -36.0
	_minimap.offset_top = 178.0
	_minimap.offset_bottom = 398.0
	root.add_child(_minimap)

	# Sharp Corner Warning Arrow (150m before corners of radius <= 100m)
	_corner_lbl = Label.new()
	_corner_lbl.text = ""
	_corner_lbl.visible = false
	_corner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_corner_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_corner_lbl.offset_left = -360.0; _corner_lbl.offset_right = 360.0
	_corner_lbl.offset_top = 175.0; _corner_lbl.offset_bottom = 250.0
	UITheme.style_label(_corner_lbl, 52, Color("#FFC300"), true)
	root.add_child(_corner_lbl)

	# Center popups (CHECKPOINT, CLOSE, BOOST, Camera View Name)
	_popup_lbl = Label.new()
	_popup_lbl.text = ""
	_popup_lbl.visible = false
	_popup_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_popup_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_popup_lbl.offset_left = -420.0; _popup_lbl.offset_right = 420.0
	_popup_lbl.offset_top = 255.0; _popup_lbl.offset_bottom = 350.0
	UITheme.style_label(_popup_lbl, 68, UITheme.COL_PRIMARY, true)
	root.add_child(_popup_lbl)

	_countdown_lbl = Label.new()
	_countdown_lbl.text = ""
	_countdown_lbl.visible = false
	_countdown_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown_lbl.set_anchors_preset(Control.PRESET_CENTER)
	_countdown_lbl.offset_left = -260.0; _countdown_lbl.offset_right = 260.0
	_countdown_lbl.offset_top = -120.0; _countdown_lbl.offset_bottom = 120.0
	UITheme.style_label(_countdown_lbl, 168, UITheme.COL_PRIMARY, true)
	root.add_child(_countdown_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.text = ""
	_hint_lbl.visible = false
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_hint_lbl.offset_left = -460.0; _hint_lbl.offset_right = 460.0
	_hint_lbl.offset_top = 345.0; _hint_lbl.offset_bottom = 410.0
	UITheme.style_label(_hint_lbl, 40, Color.WHITE, true)
	root.add_child(_hint_lbl)

	# Digital Speedometer + RPM bar cluster above left controls
	var speed_card := PanelContainer.new()
	speed_card.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	speed_card.offset_left = 48.0; speed_card.offset_right = 350.0
	speed_card.offset_top = -415.0; speed_card.offset_bottom = -280.0
	speed_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speed_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#0E141FD0"), 20, Color(1, 1, 1, 0.16), 2))
	root.add_child(speed_card)

	var spd_vb := VBoxContainer.new()
	spd_vb.add_theme_constant_override("separation", 6)
	spd_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speed_card.add_child(spd_vb)

	var spd_row := HBoxContainer.new()
	spd_row.add_theme_constant_override("separation", 10)
	spd_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spd_vb.add_child(spd_row)

	_speed_lbl = Label.new()
	_speed_lbl.text = "0"
	UITheme.style_label(_speed_lbl, 64, Color.WHITE, true)
	spd_row.add_child(_speed_lbl)

	var unit_lbl := Label.new()
	unit_lbl.text = "km/h"
	unit_lbl.size_flags_vertical = Control.SIZE_SHRINK_END
	UITheme.style_label(unit_lbl, 26, UITheme.COL_MUTED, false)
	spd_row.add_child(unit_lbl)

	_rpm_bar = ProgressBar.new()
	_rpm_bar.min_value = 0.0
	_rpm_bar.max_value = 210.0
	_rpm_bar.show_percentage = false
	_rpm_bar.custom_minimum_size = Vector2(220, 14)
	UITheme.style_progress_bar(_rpm_bar, Color("#38BDF8"))
	spd_vb.add_child(_rpm_bar)

	# Drift boost charge bar + drift score label
	_drift_lbl = Label.new()
	_drift_lbl.text = ""
	_drift_lbl.visible = false
	_drift_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_drift_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_drift_lbl.offset_left = -260.0; _drift_lbl.offset_right = 260.0
	_drift_lbl.offset_top = -225.0; _drift_lbl.offset_bottom = -175.0
	UITheme.style_label(_drift_lbl, 34, Color("#38BDF8"), true)
	root.add_child(_drift_lbl)

	_drift_bar = ProgressBar.new()
	_drift_bar.min_value = 0.0
	_drift_bar.max_value = 2.2
	_drift_bar.show_percentage = false
	_drift_bar.visible = false
	_drift_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_drift_bar.offset_left = -200.0; _drift_bar.offset_right = 200.0
	_drift_bar.offset_top = -170.0; _drift_bar.offset_bottom = -134.0
	UITheme.style_progress_bar(_drift_bar, Color.WHITE)
	root.add_child(_drift_bar)

	# Ergonomic car controls: Steering Paddles + Real-Car Brake & Accelerator Pedals
	var steer_left_x: float = 1412.0 if Save.swap_controls else 48.0
	var pedal_base_x: float = 48.0 if Save.swap_controls else 1428.0

	_btn_left = _make_pedal("left", Vector2(steer_left_x, 836.0), Vector2(215.0, 196.0))
	_btn_right = _make_pedal("right", Vector2(steer_left_x + 235.0, 836.0), Vector2(215.0, 196.0))
	_btn_brake = _make_pedal("brake", Vector2(pedal_base_x, 830.0), Vector2(210.0, 202.0))
	_btn_gas = _make_pedal("gas", Vector2(pedal_base_x + 244.0, 742.0), Vector2(180.0, 290.0))

	root.add_child(_btn_left)
	root.add_child(_btn_right)
	root.add_child(_btn_brake)
	root.add_child(_btn_gas)

	_build_pause_panel(root)
	_build_result_panel(root)


func _make_pedal(pedal_mode: String, pos: Vector2, sz: Vector2) -> Control:
	var p: Control = PedalControl.new()
	p.mode = pedal_mode
	p.position = pos
	p.size = sz
	return p


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var te: InputEventScreenTouch = event
		if te.pressed:
			skip_intro_pressed.emit()
			_touches[te.index] = te.position
		else:
			_touches.erase(te.index)
	elif event is InputEventScreenDrag:
		var de: InputEventScreenDrag = event
		_touches[de.index] = de.position
	elif event is InputEventKey:
		var ke: InputEventKey = event
		if ke.pressed and not ke.echo and ke.keycode == KEY_C:
			camera_cycle_pressed.emit()


func _process(delta: float) -> void:
	_update_controls()
	if _popup_timer > 0.0:
		_popup_timer -= delta
		if _popup_timer <= 0.0:
			_popup_lbl.visible = false
	if _flash_timer > 0.0:
		_flash_timer = maxf(_flash_timer - delta, 0.0)
		_crash_flash.color.a = (_flash_timer / 0.25) * 0.42


func _update_controls() -> void:
	var t_left: bool = false
	var t_right: bool = false
	var t_brake: bool = false
	var t_gas: bool = false

	var r_left: Rect2 = _btn_left.get_global_rect().grow(22.0)
	var r_right: Rect2 = _btn_right.get_global_rect().grow(22.0)
	var r_brake: Rect2 = _btn_brake.get_global_rect().grow(22.0)
	var r_gas: Rect2 = _btn_gas.get_global_rect().grow(24.0)

	for pos in _touches.values():
		var p: Vector2 = pos
		if r_left.has_point(p):
			t_left = true
		elif r_right.has_point(p):
			t_right = true
		if r_brake.has_point(p):
			t_brake = true
		if r_gas.has_point(p):
			t_gas = true

	var k_left: bool = Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)
	var k_right: bool = Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)
	var k_gas: bool = Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)
	var k_brake: bool = Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_SPACE)

	input.set_throttle(t_gas or k_gas)
	input.set_brake(t_brake or k_brake)
	var steer_val: float = 0.0
	if t_left or k_left:
		steer_val -= 1.0
	if t_right or k_right:
		steer_val += 1.0
	input.set_steer(steer_val)

	_btn_left.pressed = t_left or k_left
	_btn_right.pressed = t_right or k_right
	_btn_brake.pressed = input.get_brake()
	_btn_gas.pressed = input.get_throttle()


func update_hud(s: float, speed: float, time_left: float, drifting: bool, drift_time: float, drift_tier: int, drift_score: int, drift_combo: int, boosting: bool, pos_text: String, racing: bool, player_pos: Vector3, rival_positions: Array[Vector3]) -> void:
	var kmh: float = speed * 3.6
	_speed_lbl.text = "%d" % int(round(kmh))
	_rpm_bar.value = clampf(kmh, 0.0, 210.0)
	if boosting:
		UITheme.style_progress_bar(_rpm_bar, Color("#FF7A00"))
	elif kmh > 155.0:
		UITheme.style_progress_bar(_rpm_bar, UITheme.COL_PRIMARY)
	else:
		UITheme.style_progress_bar(_rpm_bar, Color("#38BDF8"))

	var tlen: float = Track.get_length()
	_prog_bar.value = clampf(s, 0.0, tlen)
	_dist_lbl.text = "%d / %d m" % [int(clampf(s, 0.0, tlen)), int(round(tlen))]
	_pos_lbl.text = pos_text
	_fps_lbl.text = "%d FPS" % Engine.get_frames_per_second()
	_time_lbl.text = Widgets.format_time(time_left)
	_time_lbl.add_theme_color_override("font_color", UITheme.COL_DANGER if time_left <= 10.0 else Color.WHITE)

	_minimap.update_positions(player_pos, rival_positions)

	# Upcoming sharp corner warning (150m ahead, radius <= 100m)
	var cw: Dictionary = Track.get_upcoming_corner(s, 150.0)
	if racing and bool(cw["active"]):
		var dir: float = float(cw["dir"])
		var r: float = float(cw["radius"])
		var d: int = int(round(float(cw["dist"])))
		var cname: String = "HAIRPIN" if r <= 70.0 else "SHARP TURN"
		_corner_lbl.text = ("%s >>>  %dm" % [cname, d]) if dir > 0.0 else ("<<< %s  %dm" % [cname, d])
		_corner_lbl.add_theme_color_override("font_color", Color("#FF5252") if r <= 70.0 else Color("#FFC300"))
		_corner_lbl.visible = true
	else:
		_corner_lbl.visible = false

	# 3-Tier Drift bar + combo/score
	_drift_bar.visible = drifting
	_drift_lbl.visible = drifting or drift_score > 0
	if drifting:
		_drift_bar.value = clampf(drift_time, 0.0, 2.2)
		var bar_col: Color = Color.WHITE
		var tier_txt: String = "DRIFT"
		if drift_tier == 1:
			bar_col = Color("#38BDF8")
			tier_txt = "BLUE BOOST (1s)"
		elif drift_tier >= 2:
			bar_col = Color("#FF7A00")
			tier_txt = "ORANGE BOOST (2s)"
		UITheme.style_progress_bar(_drift_bar, bar_col)
		_drift_lbl.text = "%s  •  x%d" % [tier_txt, maxi(1, drift_combo + 1)]
		_drift_lbl.add_theme_color_override("font_color", bar_col)
	elif drift_score > 0:
		_drift_lbl.text = "DRIFT SCORE %d  (x%d)" % [drift_score, maxi(1, drift_combo)]
		_drift_lbl.add_theme_color_override("font_color", Color("#CBD5E1"))

	_speed_lines.visible = false

	# First-run hints
	if racing and _hint_stage < 3:
		_hint_lbl.visible = true
		if _hint_stage == 0:
			_hint_lbl.text = "Hold the Accelerator pedal"
			if input.get_throttle() and speed > 8.0:
				_hint_stage = 1
		elif _hint_stage == 1:
			_hint_lbl.text = "Steer around traffic & corners"
			if absf(input.get_steer()) > 0.5:
				_hint_stage = 2
		elif _hint_stage == 2:
			_hint_lbl.text = "Tap BRAKE + steer to DRIFT (hold steer on gas!)"
			if drifting:
				_hint_stage = 3
				_hint_lbl.visible = false
				Save.seen_hints = true
				Save.save_settings()
	else:
		_hint_lbl.visible = false


func set_cam_fade(alpha: float) -> void:
	_cam_fade.color.a = clampf(alpha, 0.0, 1.0)


func trigger_windscreen_flash() -> void:
	_flash_timer = 0.25


func show_popup(txt: String, col: Color = UITheme.COL_PRIMARY, duration: float = 0.85) -> void:
	_popup_lbl.text = txt
	_popup_lbl.add_theme_color_override("font_color", col)
	_popup_lbl.visible = true
	_popup_timer = duration


func set_countdown_text(txt: String) -> void:
	_countdown_lbl.text = txt
	_countdown_lbl.visible = txt != ""


func show_pause(visible_now: bool) -> void:
	if visible_now:
		Widgets.slide_in(_pause_panel)
	else:
		_pause_panel.visible = false


func show_solo_result(won: bool, time_sec: float, stars: int, overtakes: int, close_ov: int, dist_left: float, drift_score: int = 0) -> void:
	if won:
		_res_title.text = "YOU WIN!   " + Widgets.format_stars(stars)
		_res_title.add_theme_color_override("font_color", UITheme.COL_PRIMARY)
		_res_body.text = "Time: %.1f s    Best: %.1f s\nOvertakes: %d    Close: %d    Drift: %d" % [time_sec, Save.best_solo_time, overtakes, close_ov, drift_score]
	else:
		_res_title.text = "%d m TO GO" % int(round(dist_left))
		_res_title.add_theme_color_override("font_color", UITheme.COL_DANGER)
		_res_body.text = "Time up!    Overtakes: %d    Drift: %d" % [overtakes, drift_score]
	Widgets.slide_in(_result_panel)


func show_online_results(lines: Array[String]) -> void:
	_res_title.text = "RACE RESULTS"
	_res_title.add_theme_color_override("font_color", UITheme.COL_PRIMARY)
	_res_body.text = "\n".join(lines)
	Widgets.slide_in(_result_panel)


func _build_pause_panel(root: Control) -> void:
	_pause_panel = PanelContainer.new()
	_pause_panel.visible = false
	_pause_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL, 28, Color("#FFC30066"), 2))
	_pause_panel.position = Vector2(610, 175)
	_pause_panel.size = Vector2(700, 730)
	root.add_child(_pause_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 22)
	_pause_panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = "RACE PAUSED"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(hdr, 60, UITheme.COL_PRIMARY, false)
	vb.add_child(hdr)
	vb.add_child(UITheme.make_accent_bar(UITheme.COL_PRIMARY, 4.0))

	var b_res := Widgets.make_button("Resume", true, false, UITheme.SIZE_BODY, 134, _sfx)
	b_res.pressed.connect(func() -> void: resume_pressed.emit())
	vb.add_child(b_res)

	var b_rst := Widgets.make_button("Restart", false, false, UITheme.SIZE_BODY, 134, _sfx)
	b_rst.pressed.connect(func() -> void: restart_pressed.emit())
	vb.add_child(b_rst)

	var b_menu := Widgets.make_button("Main Menu", false, true, UITheme.SIZE_BODY, 134, _sfx)
	b_menu.pressed.connect(func() -> void: menu_pressed.emit())
	vb.add_child(b_menu)


func _build_result_panel(root: Control) -> void:
	_result_panel = PanelContainer.new()
	_result_panel.visible = false
	_result_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL, 28, Color("#FFC30066"), 2))
	_result_panel.position = Vector2(460, 195)
	_result_panel.size = Vector2(1000, 670)
	root.add_child(_result_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 26)
	_result_panel.add_child(vb)

	_res_title = Label.new()
	_res_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_res_title, 70, UITheme.COL_PRIMARY, false)
	vb.add_child(_res_title)
	vb.add_child(UITheme.make_accent_bar(UITheme.COL_PRIMARY, 4.0))

	_res_body = Label.new()
	_res_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_res_body, UITheme.SIZE_BODY, Color.WHITE, false)
	vb.add_child(_res_body)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 24)
	vb.add_child(hb)

	var retry := Widgets.make_button("RETRY", true, false, UITheme.SIZE_BUTTON, 150, _sfx)
	retry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retry.pressed.connect(func() -> void: restart_pressed.emit())
	hb.add_child(retry)

	var menu := Widgets.make_button("Menu", false, false, UITheme.SIZE_BUTTON, 150, _sfx)
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.pressed.connect(func() -> void: menu_pressed.emit())
	hb.add_child(menu)
