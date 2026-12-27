extends Control

const UITheme = preload("res://ui/theme.gd")
const Widgets = preload("res://ui/widgets.gd")
const SFX = preload("res://audio/sfx.gd")
const RoomClient = preload("res://net/room_client.gd")

var _sfx: Node
var _client: Node
var _mode_box: HBoxContainer
var _join_box: PanelContainer
var _wake_box: PanelContainer
var _room_box: VBoxContainer
var _code_input: LineEdit
var _join_go_btn: Button
var _code_tiles: Array[Label] = []
var _slot_labels: Array[Label] = []
var _slot_cards: Array[PanelContainer] = []
var _start_btn: Button
var _wait_lbl: Label
var _err_lbl: Label
var _pending_action: String = ""
var _pending_code: String = ""


func _ready() -> void:
	_sfx = SFX.new()
	add_child(_sfx)
	_client = RoomClient.new()
	add_child(_client)
	_client.waking_server.connect(_on_waking)
	_client.connected_ok.connect(_on_connected)
	_client.connection_failed.connect(_on_conn_failed)
	_client.room_updated.connect(_on_room_updated)
	_client.race_starting.connect(_on_race_starting)
	_client.error_received.connect(_on_error)
	_build_ui()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_leave_to_menu()


func _leave_to_menu() -> void:
	_client.disconnect_from_server()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#0B0F18")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var top_bar := ColorRect.new()
	top_bar.color = UITheme.COL_PRIMARY
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 6.0
	add_child(top_bar)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 68.0; root.offset_right = -68.0
	root.offset_top = 44.0; root.offset_bottom = -44.0
	root.add_theme_constant_override("separation", 24)
	add_child(root)

	# Header
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 26)
	root.add_child(top)

	var back := Widgets.make_button("< BACK", false, false, UITheme.SIZE_BODY, 128, _sfx)
	back.custom_minimum_size = Vector2(230, 128)
	back.pressed.connect(_leave_to_menu)
	top.add_child(back)

	var hdr_vb := VBoxContainer.new()
	hdr_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(hdr_vb)

	var hdr := Label.new()
	hdr.text = "ONLINE PRIVATE ROOM"
	UITheme.style_label(hdr, 54, UITheme.COL_PRIMARY, false)
	hdr_vb.add_child(hdr)

	var hsub := Label.new()
	hsub.text = "Race 2–5 friends head-to-head on the same seeded highway"
	UITheme.style_label(hsub, 26, UITheme.COL_MUTED, false)
	hdr_vb.add_child(hsub)

	_err_lbl = Label.new()
	_err_lbl.text = ""
	UITheme.style_label(_err_lbl, UITheme.SIZE_SMALL, UITheme.COL_DANGER, false)
	root.add_child(_err_lbl)

	# 1. Create / Join hero cards
	_mode_box = HBoxContainer.new()
	_mode_box.add_theme_constant_override("separation", 32)
	_mode_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_mode_box)

	var create_card := _make_mode_card(
		"CREATE ROOM",
		"Host a private room and share your 4-letter code with friends.",
		"CREATE ROOM",
		true,
		func() -> void:
			_pending_action = "create"
			_client.connect_to_server()
	)
	_mode_box.add_child(create_card)

	var join_card := _make_mode_card(
		"JOIN ROOM",
		"Enter a friend's 4-letter room code to jump onto the starting grid.",
		"ENTER CODE",
		false,
		func() -> void:
			_mode_box.visible = false
			_join_box.visible = true
			_code_input.grab_focus()
	)
	_mode_box.add_child(join_card)

	# 2. Join 4-letter code card
	_join_box = PanelContainer.new()
	_join_box.visible = false
	_join_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL_CARD, 28, Color("#FFC30066"), 2))
	root.add_child(_join_box)

	var jvb := VBoxContainer.new()
	jvb.add_theme_constant_override("separation", 24)
	_join_box.add_child(jvb)

	var jlbl := Label.new()
	jlbl.text = "ENTER 4-LETTER ROOM CODE"
	UITheme.style_label(jlbl, UITheme.SIZE_BODY, UITheme.COL_PRIMARY, false)
	jvb.add_child(jlbl)

	_code_input = LineEdit.new()
	_code_input.max_length = 4
	_code_input.placeholder_text = "KQXM"
	_code_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_input.custom_minimum_size = Vector2(460, 128)
	UITheme.style_line_edit(_code_input, 68)
	_code_input.text_changed.connect(func(txt: String) -> void:
		var up: String = txt.to_upper()
		if up != txt:
			_code_input.text = up
			_code_input.caret_column = up.length()
		_join_go_btn.disabled = up.length() != 4
	)
	jvb.add_child(_code_input)

	var jbtns := HBoxContainer.new()
	jbtns.add_theme_constant_override("separation", 20)
	jvb.add_child(jbtns)

	_join_go_btn = Widgets.make_button("JOIN ROOM", true, false, UITheme.SIZE_BUTTON, 144, _sfx)
	_join_go_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_join_go_btn.disabled = true
	_join_go_btn.pressed.connect(func() -> void:
		_pending_action = "join"
		_pending_code = _code_input.text.to_upper()
		_client.connect_to_server()
	)
	jbtns.add_child(_join_go_btn)

	var jback := Widgets.make_button("Back", false, false, UITheme.SIZE_BODY, 144, _sfx)
	jback.custom_minimum_size = Vector2(240, 144)
	jback.pressed.connect(func() -> void:
		_join_box.visible = false
		_mode_box.visible = true
	)
	jbtns.add_child(jback)

	# 3. Waking server card
	_wake_box = PanelContainer.new()
	_wake_box.visible = false
	_wake_box.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL_CARD, 28, Color("#FFC30066"), 2))
	root.add_child(_wake_box)

	var wvb := VBoxContainer.new()
	wvb.add_theme_constant_override("separation", 22)
	_wake_box.add_child(wvb)

	var wlbl := Label.new()
	wlbl.text = "Waking multiplayer server..."
	UITheme.style_label(wlbl, 48, UITheme.COL_PRIMARY, false)
	wvb.add_child(wlbl)

	var wsub := Label.new()
	wsub.text = "Free-tier cloud servers can take 30–60 seconds to wake up. Solo mode always works offline."
	wsub.autowrap_mode = TextServer.AUTOWRAP_WORD
	UITheme.style_label(wsub, 30, UITheme.COL_MUTED, false)
	wvb.add_child(wsub)

	var cancel_btn := Widgets.make_button("Cancel", false, false, UITheme.SIZE_BODY, 134, _sfx)
	cancel_btn.custom_minimum_size = Vector2(280, 134)
	cancel_btn.pressed.connect(func() -> void:
		_client.disconnect_from_server()
		_wake_box.visible = false
		_mode_box.visible = true
	)
	wvb.add_child(cancel_btn)

	# 4. Room lobby view with 4-tile code + color-coded player grid
	_room_box = VBoxContainer.new()
	_room_box.visible = false
	_room_box.add_theme_constant_override("separation", 16)
	root.add_child(_room_box)

	var code_row := HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 14)
	_room_box.add_child(code_row)

	var clbl := Label.new()
	clbl.text = "ROOM CODE"
	clbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.style_label(clbl, 32, UITheme.COL_MUTED, false)
	code_row.add_child(clbl)

	for i in range(4):
		var tile := PanelContainer.new()
		tile.custom_minimum_size = Vector2(88, 96)
		tile.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#0E1420"), 16, UITheme.COL_PRIMARY, 2))
		var tl := Label.new()
		tl.text = "-"
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		UITheme.style_label(tl, 52, UITheme.COL_PRIMARY, false)
		tile.add_child(tl)
		code_row.add_child(tile)
		_code_tiles.append(tl)

	var copy_btn := Widgets.make_button("COPY CODE", false, false, UITheme.SIZE_SMALL, 96, _sfx)
	copy_btn.custom_minimum_size = Vector2(230, 96)
	copy_btn.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(_client.room_code)
	)
	code_row.add_child(copy_btn)

	var color_names: Array[String] = ["Red", "Blue", "Yellow", "Green", "Purple"]
	for i in range(Config.MAX_PLAYERS):
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL_CARD, 18))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 18)
		card.add_child(hb)

		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(30, 30)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.add_theme_stylebox_override("panel", UITheme.make_panel_style(Config.CAR_COLORS[i], 15, Color.WHITE, 2))
		hb.add_child(dot)

		var sl := Label.new()
		sl.text = "Grid %d  •  Waiting for driver... (%s)" % [i + 1, color_names[i]]
		UITheme.style_label(sl, 34, UITheme.COL_MUTED, false)
		hb.add_child(sl)

		_room_box.add_child(card)
		_slot_cards.append(card)
		_slot_labels.append(sl)

	_start_btn = Widgets.make_button("START (needs 2 players)", true, false, UITheme.SIZE_BUTTON, 144, _sfx)
	_start_btn.disabled = true
	_start_btn.pressed.connect(func() -> void: _client.request_start())
	_room_box.add_child(_start_btn)

	_wait_lbl = Label.new()
	_wait_lbl.text = "Waiting for host to start the race..."
	_wait_lbl.visible = false
	UITheme.style_label(_wait_lbl, UITheme.SIZE_BODY, UITheme.COL_PRIMARY, false)
	_room_box.add_child(_wait_lbl)


func _make_mode_card(title_txt: String, desc_txt: String, btn_txt: String, primary: bool, on_click: Callable) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", UITheme.make_panel_style(UITheme.COL_PANEL_CARD, 28, Color("#FFC30066") if primary else UITheme.COL_BORDER, 2))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 20)
	pc.add_child(vb)

	var t := Label.new()
	t.text = title_txt
	UITheme.style_label(t, 48, UITheme.COL_PRIMARY if primary else Color.WHITE, false)
	vb.add_child(t)
	vb.add_child(UITheme.make_accent_bar(UITheme.COL_PRIMARY if primary else UITheme.COL_SECONDARY, 4.0))

	var d := Label.new()
	d.text = desc_txt
	d.autowrap_mode = TextServer.AUTOWRAP_WORD
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UITheme.style_label(d, 32, UITheme.COL_MUTED, false)
	vb.add_child(d)

	var btn := Widgets.make_button(btn_txt, primary, false, 46, 150, _sfx)
	btn.pressed.connect(on_click)
	vb.add_child(btn)
	return pc


func _on_waking() -> void:
	_err_lbl.text = ""
	_mode_box.visible = false
	_join_box.visible = false
	_wake_box.visible = true


func _on_connected() -> void:
	if _pending_action == "create":
		_client.create_room()
	elif _pending_action == "join":
		_client.join_room(_pending_code)


func _on_conn_failed(msg: String) -> void:
	_wake_box.visible = false
	_room_box.visible = false
	_mode_box.visible = true
	_err_lbl.text = msg + " — Solo still works."


func _on_room_updated(code: String, slot: int, host: int, players: Array) -> void:
	_sfx.play_oneshot("join")
	_wake_box.visible = false
	_room_box.visible = true
	for i in range(4):
		_code_tiles[i].text = code.substr(i, 1) if i < code.length() else "-"
	var color_names: Array[String] = ["Red", "Blue", "Yellow", "Green", "Purple"]
	var by_slot: Dictionary = {}
	for p in players:
		by_slot[int(p["slot"])] = str(p.get("name", "Driver"))
	for i in range(Config.MAX_PLAYERS):
		if by_slot.has(i):
			var tag: String = "  ★ HOST" if i == host else ""
			var you: String = "  (YOU)" if i == slot else ""
			_slot_labels[i].text = "Grid %d  •  %s%s%s   [%s]" % [i + 1, by_slot[i], you, tag, color_names[i]]
			_slot_labels[i].add_theme_color_override("font_color", Color.WHITE)
		else:
			_slot_labels[i].text = "Grid %d  •  Waiting for driver... (%s)" % [i + 1, color_names[i]]
			_slot_labels[i].add_theme_color_override("font_color", UITheme.COL_MUTED)
	var is_host: bool = slot == host
	_start_btn.visible = is_host
	_wait_lbl.visible = not is_host
	_start_btn.disabled = players.size() < 2
	_start_btn.text = "START RACE" if players.size() >= 2 else "START (needs 2 players)"
	Config.next_players = []
	for p in players:
		Config.next_players.append(p)


func _on_race_starting(seed_val: int, _start_ms: int) -> void:
	Config.next_mode_online = true
	Config.next_seed = seed_val
	Config.next_slot = _client.my_slot
	remove_child(_client)
	Config.active_room_client = _client
	get_tree().change_scene_to_file("res://scenes/race.tscn")


func _on_error(code: String, msg: String) -> void:
	_wake_box.visible = false
	_mode_box.visible = true
	match code:
		"NO_ROOM":
			_err_lbl.text = "No room with that code"
		"ROOM_FULL":
			_err_lbl.text = "This room is full"
		"BAD_VERSION":
			_err_lbl.text = "Please update the game"
		_:
			_err_lbl.text = msg if msg != "" else "Could not join room"
