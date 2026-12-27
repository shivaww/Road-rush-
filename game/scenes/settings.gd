extends Control

const UITheme = preload("res://ui/theme.gd")
const Widgets = preload("res://ui/widgets.gd")
const SFX = preload("res://audio/sfx.gd")
const Supabase = preload("res://net/supabase.gd")

var _sfx: Node
var _supa: Node
var _delete_step: int = 0
var _del_btn: Button
var _status_lbl: Label
var _col_btns: Array[Button] = []


func _ready() -> void:
	_sfx = SFX.new()
	add_child(_sfx)
	_supa = Supabase.new()
	add_child(_supa)
	_build_ui()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#0B0F18")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Subtle top accent stripe
	var top_bar := ColorRect.new()
	top_bar.color = UITheme.COL_PRIMARY
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 6.0
	add_child(top_bar)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 64.0; scroll.offset_right = -64.0
	scroll.offset_top = 44.0; scroll.offset_bottom = -44.0
	add_child(scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 22)
	scroll.add_child(vb)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 28)
	vb.add_child(hdr)

	var back := Widgets.make_button("< BACK", false, false, UITheme.SIZE_BODY, 128, _sfx)
	back.custom_minimum_size = Vector2(230, 128)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	hdr.add_child(back)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr.add_child(title_vb)

	var title := Label.new()
	title.text = "GARAGE & SETTINGS"
	UITheme.style_label(title, 54, UITheme.COL_PRIMARY, false)
	title_vb.add_child(title)

	var sub := Label.new()
	sub.text = "Tune audio, camera view, graphics, controls, and your supercar finish"
	UITheme.style_label(sub, 26, UITheme.COL_MUTED, false)
	title_vb.add_child(sub)

	# Section 1: Audio & Haptics
	_add_section_header(vb, "AUDIO & HAPTICS")

	var vol_row := _make_row(vb, "Master Volume")
	var vol_pct := Label.new()
	vol_pct.text = "%d%%" % int(round(Save.volume * 100.0))
	vol_pct.custom_minimum_size = Vector2(100, 0)
	UITheme.style_label(vol_pct, UITheme.SIZE_BODY, UITheme.COL_PRIMARY, false)
	vol_row.add_child(vol_pct)

	var vol_slider := HSlider.new()
	vol_slider.min_value = 0.0; vol_slider.max_value = 1.0; vol_slider.step = 0.05
	vol_slider.value = Save.volume
	vol_slider.custom_minimum_size = Vector2(460, 64)
	vol_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vol_slider.value_changed.connect(func(v: float) -> void:
		Save.volume = v
		Save.save_settings()
		vol_pct.text = "%d%%" % int(round(v * 100.0))
	)
	vol_row.add_child(vol_slider)

	var vib_row := _make_row(vb, "Crash Vibration")
	var vib_btn := Widgets.make_button("ON" if Save.vibration else "OFF", Save.vibration, false, UITheme.SIZE_BODY, 108, _sfx)
	vib_btn.custom_minimum_size = Vector2(240, 108)
	vib_btn.pressed.connect(func() -> void:
		Save.vibration = not Save.vibration
		Save.save_settings()
		vib_btn.text = "ON" if Save.vibration else "OFF"
		UITheme.style_button(vib_btn, UITheme.COL_PRIMARY if Save.vibration else UITheme.COL_SECONDARY, UITheme.COL_PRIMARY_TEXT if Save.vibration else Color.WHITE, UITheme.SIZE_BODY, 108)
	)
	vib_row.add_child(vib_btn)

	# Section 2: Graphics & Controls
	_add_section_header(vb, "CAMERA, GRAPHICS & CONTROLS")

	var cam_row := _make_row(vb, "Camera View")
	var cam_names: Array[String] = ["Chase", "Hood", "Cockpit"]
	var cam_btns: Array[Button] = []
	for i in range(3):
		var b := Widgets.make_button(cam_names[i], Save.camera_view == i, false, UITheme.SIZE_SMALL, 108, _sfx)
		b.custom_minimum_size = Vector2(200, 108)
		var idx: int = i
		b.pressed.connect(func() -> void:
			Save.camera_view = idx
			Save.save_settings()
			for j in range(3):
				UITheme.style_button(cam_btns[j], UITheme.COL_PRIMARY if j == idx else UITheme.COL_SECONDARY, UITheme.COL_PRIMARY_TEXT if j == idx else Color.WHITE, UITheme.SIZE_SMALL, 108)
			_status_lbl.text = "Camera set to %s view!" % cam_names[idx]
		)
		cam_btns.append(b)
		cam_row.add_child(b)

	var gfx_row := _make_row(vb, "Graphics Quality")
	var gfx_names: Array[String] = ["Low", "Medium", "High"]
	var gfx_btns: Array[Button] = []
	for i in range(3):
		var b := Widgets.make_button(gfx_names[i], Save.graphics == i, false, UITheme.SIZE_SMALL, 108, _sfx)
		b.custom_minimum_size = Vector2(200, 108)
		var idx: int = i
		b.pressed.connect(func() -> void:
			Save.graphics = idx
			Save.save_settings()
			for j in range(3):
				UITheme.style_button(gfx_btns[j], UITheme.COL_PRIMARY if j == idx else UITheme.COL_SECONDARY, UITheme.COL_PRIMARY_TEXT if j == idx else Color.WHITE, UITheme.SIZE_SMALL, 108)
		)
		gfx_btns.append(b)
		gfx_row.add_child(b)

	var swap_row := _make_row(vb, "Pedal & Steering Layout")
	var swap_btn := Widgets.make_button("SWAPPED" if Save.swap_controls else "STANDARD", Save.swap_controls, false, UITheme.SIZE_SMALL, 108, _sfx)
	swap_btn.custom_minimum_size = Vector2(280, 108)
	swap_btn.pressed.connect(func() -> void:
		Save.swap_controls = not Save.swap_controls
		Save.save_settings()
		swap_btn.text = "SWAPPED" if Save.swap_controls else "STANDARD"
		UITheme.style_button(swap_btn, UITheme.COL_PRIMARY if Save.swap_controls else UITheme.COL_SECONDARY, UITheme.COL_PRIMARY_TEXT if Save.swap_controls else Color.WHITE, UITheme.SIZE_SMALL, 108)
	)
	swap_row.add_child(swap_btn)

	# Section 3: Garage & Profile
	_add_section_header(vb, "GARAGE & DRIVER PROFILE")

	var col_row := _make_row(vb, "Sports Car Paint")
	var col_names: Array[String] = ["Red", "Blue", "Yellow", "Green", "Purple"]
	for i in range(5):
		var b := Widgets.make_button(col_names[i], false, false, UITheme.SIZE_SMALL, 108, _sfx)
		b.custom_minimum_size = Vector2(168, 108)
		var idx: int = i
		b.pressed.connect(func() -> void:
			Save.car_color = idx
			Save.save_settings()
			_refresh_color_swatches(col_names)
			_status_lbl.text = "Selected %s Clearcoat paint!" % col_names[idx]
		)
		_col_btns.append(b)
		col_row.add_child(b)
	_refresh_color_swatches(col_names)

	var name_row := _make_row(vb, "Driver Name")
	var name_edit := LineEdit.new()
	name_edit.text = Save.player_name
	name_edit.max_length = 16
	name_edit.custom_minimum_size = Vector2(460, 96)
	UITheme.style_line_edit(name_edit, UITheme.SIZE_BODY)
	name_edit.text_changed.connect(func(nt: String) -> void:
		Save.player_name = nt.strip_edges() if nt.strip_edges().length() >= 3 else "Driver"
		Save.save_settings()
	)
	name_row.add_child(name_edit)

	# Section 4: Info & Account
	_add_section_header(vb, "ACCOUNT & CREDITS")

	var info_card := PanelContainer.new()
	info_card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL_CARD, 22))
	var info_vb := VBoxContainer.new()
	info_vb.add_theme_constant_override("separation", 18)
	info_card.add_child(info_vb)
	vb.add_child(info_card)

	var info_lbl := Label.new()
	info_lbl.text = "Privacy Policy: %s/privacy\nBuilt with Godot 4.8 — 8.1 km multi-turn Indian highway, 3 camera views, and 24 Three.js 3D models." % Config.SERVER_HTTP_URL
	info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	UITheme.style_label(info_lbl, 28, UITheme.COL_MUTED, false)
	info_vb.add_child(info_lbl)

	_del_btn = Widgets.make_button("Delete My Account", false, true, UITheme.SIZE_BODY, 128, _sfx)
	_del_btn.pressed.connect(_on_delete_pressed)
	info_vb.add_child(_del_btn)

	_status_lbl = Label.new()
	_status_lbl.text = ""
	UITheme.style_label(_status_lbl, UITheme.SIZE_SMALL, UITheme.COL_SUCCESS, false)
	vb.add_child(_status_lbl)


func _refresh_color_swatches(col_names: Array[String]) -> void:
	for i in range(_col_btns.size()):
		var b: Button = _col_btns[i]
		var selected: bool = (i == Save.car_color)
		b.text = ("✓ " + col_names[i]) if selected else col_names[i]
		var fg := Color.WHITE if i != 2 else Color("#11151E")
		UITheme.style_button(b, Config.CAR_COLORS[i], fg, UITheme.SIZE_SMALL, 108)
		if selected:
			b.add_theme_stylebox_override("normal", UITheme.make_panel_style(Config.CAR_COLORS[i], UITheme.RADIUS, Color.WHITE, 5))


func _add_section_header(parent: VBoxContainer, txt: String) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	parent.add_child(hb)
	var bar := ColorRect.new()
	bar.color = UITheme.COL_PRIMARY
	bar.custom_minimum_size = Vector2(8, 28)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(bar)
	var lbl := Label.new()
	lbl.text = txt
	UITheme.style_label(lbl, 28, UITheme.COL_PRIMARY, false)
	hb.add_child(lbl)


func _make_row(parent: VBoxContainer, label_text: String) -> HBoxContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL_CARD, 22))
	parent.add_child(pc)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	pc.add_child(hb)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.style_label(lbl, UITheme.SIZE_BODY, Color.WHITE, false)
	hb.add_child(lbl)
	return hb


func _on_delete_pressed() -> void:
	if _delete_step == 0:
		_delete_step = 1
		_del_btn.text = "Tap again to confirm deletion"
		return
	_delete_step = 0
	_del_btn.text = "Delete My Account"
	_supa.account_deleted.connect(func(_ok: bool, msg: String) -> void:
		_status_lbl.text = msg
	, CONNECT_ONE_SHOT)
	_supa.delete_account()
