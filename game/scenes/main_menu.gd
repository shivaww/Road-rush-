extends Node3D

const CarMesh = preload("res://visuals/car_mesh.gd")
const Materials = preload("res://visuals/materials.gd")
const Scenery = preload("res://visuals/scenery.gd")
const SFX = preload("res://audio/sfx.gd")
const UITheme = preload("res://ui/theme.gd")
const Widgets = preload("res://ui/widgets.gd")
const Supabase = preload("res://net/supabase.gd")

var _car: Node3D
var _cam: Camera3D
var _orbit_t: float = 2.45
var _sfx: Node
var _supa: Node
var _exit_dialog: PanelContainer
var _lb_panel: PanelContainer
var _lb_list: VBoxContainer


func _ready() -> void:
	# Part D: Menu showroom always renders at full native resolution
	get_viewport().scaling_3d_scale = 1.0
	_sfx = SFX.new()
	add_child(_sfx)
	_supa = Supabase.new()
	add_child(_supa)
	_supa.ensure_guest_session()

	_build_3d_showroom()
	_build_ui()


func _build_3d_showroom() -> void:
	# Dramatic 2K cloudy sky panorama + glow ON for showroom reflections
	Scenery.build_sky_and_light(self, 420.0, true)

	# Wet-looking reflective showroom floor
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(180.0, 180.0)
	floor_mi.mesh = pm
	floor_mi.position = Vector3(0.0, 0.0, -4.0)
	floor_mi.material_override = Materials.wet_showroom_floor()
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mi)

	# Subtle showroom plinth ring + golden accent line
	var ring := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 4.2; cm.bottom_radius = 4.35; cm.height = 0.04; cm.radial_segments = 48
	ring.mesh = cm
	ring.position = Vector3(2.2, 0.02, -6.5)
	ring.material_override = Materials.solid("#222834", 0.14, 0.55)
	add_child(ring)

	# Soft studio rim & fill lights so the glossy hypercar gleams
	var rim := OmniLight3D.new()
	rim.position = Vector3(5.6, 3.4, -3.2)
	rim.light_color = Color("#FFE6C2")
	rim.light_energy = 2.6
	rim.omni_range = 16.0
	add_child(rim)

	var fill := OmniLight3D.new()
	fill.position = Vector3(-1.4, 2.6, -9.8)
	fill.light_color = Color("#9CC4F8")
	fill.light_energy = 1.9
	fill.omni_range = 16.0
	add_child(fill)

	_car = CarMesh.build_player_car(Config.CAR_COLORS[clampi(Save.car_color, 0, 4)])
	_car.position = Vector3(2.2, 0.04, -6.5)
	_car.rotation_degrees.y = 32.0
	add_child(_car)

	_cam = Camera3D.new()
	_cam.fov = 44.0
	add_child(_cam)
	_update_orbit_cam()


func _update_orbit_cam() -> void:
	if _cam == null or _car == null:
		return
	var center: Vector3 = _car.position + Vector3(-1.15, 0.72, 0.0)
	var radius: float = 6.2
	var cam_pos := _car.position + Vector3(sin(_orbit_t) * radius - 1.2, 1.55 + sin(_orbit_t * 0.7) * 0.18, cos(_orbit_t) * radius)
	_cam.position = cam_pos
	_cam.look_at(center, Vector3.UP)


func _process(delta: float) -> void:
	_orbit_t += delta * 0.24
	_update_orbit_cam()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _lb_panel.visible:
			_lb_panel.visible = false
		else:
			_exit_dialog.visible = not _exit_dialog.visible


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	# Smooth horizontal gradient scrim on left side
	var scrim := TextureRect.new()
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.04, 0.06, 0.10, 0.80), Color(0.04, 0.06, 0.10, 0.45), Color(0.04, 0.06, 0.10, 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 0.56, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill_from = Vector2(0.0, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	scrim.texture = gtex
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.position = Vector2(0.0, 0.0)
	scrim.size = Vector2(1150.0, 1080.0)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(scrim)

	# Top bar: driver badge left, settings right
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 48.0; top_bar.offset_right = -48.0
	top_bar.offset_top = 42.0; top_bar.offset_bottom = 176.0
	root.add_child(top_bar)

	var name_panel := PanelContainer.new()
	name_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL, 20, Color(1, 1, 1, 0.18), 2))
	var badge_hb := HBoxContainer.new()
	badge_hb.add_theme_constant_override("separation", 16)
	name_panel.add_child(badge_hb)

	var swatch := Panel.new()
	swatch.custom_minimum_size = Vector2(28, 28)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.add_theme_stylebox_override("panel", UITheme.make_panel_style(Config.CAR_COLORS[clampi(Save.car_color, 0, 4)], 14, Color.WHITE, 2))
	badge_hb.add_child(swatch)

	var name_lbl := Label.new()
	name_lbl.text = Save.player_name
	UITheme.style_label(name_lbl, UITheme.SIZE_BODY, Color.WHITE, false)
	badge_hb.add_child(name_lbl)
	top_bar.add_child(name_panel)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(spacer)

	var gear_btn := Widgets.make_button("SETTINGS", false, false, UITheme.SIZE_SMALL, 128, _sfx)
	gear_btn.custom_minimum_size = Vector2(260, 128)
	gear_btn.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/settings.tscn")
	)
	top_bar.add_child(gear_btn)

	# Left column: title, accent stripe, PLAY SOLO, Online + Leaderboard, Best time card
	var col := VBoxContainer.new()
	col.position = Vector2(68.0, 224.0)
	col.size = Vector2(780.0, 790.0)
	col.add_theme_constant_override("separation", 24)
	root.add_child(col)

	var title := Label.new()
	title.text = "ROAD RUSH"
	UITheme.style_label(title, 102, UITheme.COL_PRIMARY, true)
	col.add_child(title)

	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 14)
	col.add_child(sub_row)

	var accent := ColorRect.new()
	accent.color = UITheme.COL_PRIMARY
	accent.custom_minimum_size = Vector2(56, 8)
	accent.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sub_row.add_child(accent)

	var sub := Label.new()
	sub.text = "INDIAN HIGHWAY ARCADE"
	UITheme.style_label(sub, 30, Color("#E8EDF5"), true)
	sub_row.add_child(sub)

	var play_btn := Widgets.make_button("PLAY SOLO", true, false, 62, 166, _sfx)
	play_btn.custom_minimum_size = Vector2(740, 166)
	play_btn.pressed.connect(_on_play_solo)
	col.add_child(play_btn)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 22)
	col.add_child(row2)

	var online_btn := Widgets.make_button("ONLINE ROOM", false, false, 44, 144, _sfx)
	online_btn.custom_minimum_size = Vector2(359, 144)
	online_btn.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	)
	row2.add_child(online_btn)

	var lb_btn := Widgets.make_button("LEADERBOARD", false, false, 44, 144, _sfx)
	lb_btn.custom_minimum_size = Vector2(359, 144)
	lb_btn.pressed.connect(_open_leaderboard)
	row2.add_child(lb_btn)

	var best_panel := PanelContainer.new()
	best_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL_CARD, 22, Color("#FFC30055"), 2))
	var best_vb := VBoxContainer.new()
	best_vb.add_theme_constant_override("separation", 6)
	best_panel.add_child(best_vb)

	var best_tag := Label.new()
	best_tag.text = "SOLO CHALLENGE  •  8.1 KM HIGHWAY"
	UITheme.style_label(best_tag, 24, UITheme.COL_MUTED, false)
	best_vb.add_child(best_tag)

	var best_lbl := Label.new()
	if Save.best_solo_time > 0.0:
		best_lbl.text = "Best: %.1f s    %s" % [Save.best_solo_time, Widgets.format_stars(Save.best_solo_stars)]
	else:
		best_lbl.text = "Beat checkpoints to win — drift to boost!"
	UITheme.style_label(best_lbl, 36, UITheme.COL_PRIMARY, false)
	best_vb.add_child(best_lbl)
	col.add_child(best_panel)

	_build_leaderboard_modal(root)
	_build_exit_dialog(root)


func _on_play_solo() -> void:
	Config.next_mode_online = false
	Config.next_seed = randi_range(1, 99999)
	Config.next_slot = 0
	get_tree().change_scene_to_file("res://scenes/race.tscn")


func _build_leaderboard_modal(root: Control) -> void:
	_lb_panel = PanelContainer.new()
	_lb_panel.visible = false
	_lb_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL, 28, Color("#FFC30066"), 2))
	_lb_panel.position = Vector2(460, 120)
	_lb_panel.size = Vector2(1000, 840)
	root.add_child(_lb_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	_lb_panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = "TOP 20 SOLO TIMES"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(hdr, UITheme.SIZE_BUTTON, UITheme.COL_PRIMARY, false)
	vb.add_child(hdr)
	vb.add_child(UITheme.make_accent_bar(UITheme.COL_PRIMARY, 4.0))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	_lb_list = VBoxContainer.new()
	_lb_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lb_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_lb_list)

	var close_btn := Widgets.make_button("Close", false, false, UITheme.SIZE_BODY, 134, _sfx)
	close_btn.pressed.connect(func() -> void: _lb_panel.visible = false)
	vb.add_child(close_btn)


func _open_leaderboard() -> void:
	for c in _lb_list.get_children():
		c.queue_free()
	var loading := Label.new()
	loading.text = "Loading global Top 20..." if _supa.is_configured() else "Offline mode — host Supabase to enable global Top 20."
	UITheme.style_label(loading, UITheme.SIZE_SMALL, UITheme.COL_MUTED, false)
	_lb_list.add_child(loading)
	Widgets.slide_in(_lb_panel)
	if _supa.is_configured():
		_supa.leaderboard_loaded.connect(_on_leaderboard_loaded, CONNECT_ONE_SHOT)
		_supa.fetch_top_20()


func _on_leaderboard_loaded(rows: Array) -> void:
	for c in _lb_list.get_children():
		c.queue_free()
	if rows.is_empty():
		var empty := Label.new()
		empty.text = "No times recorded yet."
		UITheme.style_label(empty, UITheme.SIZE_SMALL, Color.WHITE, false)
		_lb_list.add_child(empty)
		return
	var medal_cols: Array[Color] = [Color("#FFC300"), Color("#CBD5E1"), Color("#F59E0B")]
	for i in range(rows.size()):
		var r: Dictionary = rows[i]
		var pname: String = "Driver"
		if r.has("profiles") and r["profiles"] is Dictionary:
			pname = str(r["profiles"].get("name", "Driver"))
		var sec: float = float(r.get("time_ms", 0)) / 1000.0
		var row_col: Color = medal_cols[i] if i < 3 else Color.WHITE
		var lbl := Label.new()
		lbl.text = "#%2d   %-16s   %.2f s" % [i + 1, pname, sec]
		UITheme.style_label(lbl, UITheme.SIZE_SMALL, row_col, false)
		_lb_list.add_child(lbl)


func _build_exit_dialog(root: Control) -> void:
	_exit_dialog = PanelContainer.new()
	_exit_dialog.visible = false
	_exit_dialog.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL, 28, Color("#E5383B88"), 2))
	_exit_dialog.position = Vector2(610, 340)
	_exit_dialog.size = Vector2(700, 360)
	root.add_child(_exit_dialog)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 26)
	_exit_dialog.add_child(vb)

	var q := Label.new()
	q.text = "Exit Road Rush?"
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(q, UITheme.SIZE_BUTTON, Color.WHITE, false)
	vb.add_child(q)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 24)
	vb.add_child(hb)

	var cancel := Widgets.make_button("Stay", false, false, UITheme.SIZE_BODY, 144, _sfx)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func() -> void: _exit_dialog.visible = false)
	hb.add_child(cancel)

	var quit_btn := Widgets.make_button("Exit", false, true, UITheme.SIZE_BODY, 144, _sfx)
	quit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quit_btn.pressed.connect(func() -> void: get_tree().quit())
	hb.add_child(quit_btn)
