extends RefCounted

const UITheme = preload("res://ui/theme.gd")


static func make_button(text: String, primary: bool = false, danger: bool = false, font_sz: int = UITheme.SIZE_BUTTON, min_h: int = 144, sfx: Node = null) -> Button:
	var b := Button.new()
	b.text = text
	var bg: Color = UITheme.COL_DANGER if danger else (UITheme.COL_PRIMARY if primary else UITheme.COL_SECONDARY)
	var fg: Color = UITheme.COL_PRIMARY_TEXT if primary else UITheme.COL_SECONDARY_TEXT
	UITheme.style_button(b, bg, fg, font_sz, min_h)
	b.button_down.connect(func() -> void:
		b.pivot_offset = b.size * 0.5
		var tw: Tween = b.create_tween()
		tw.tween_property(b, "scale", Vector2(0.95, 0.95), 0.08)
		Save.vibrate(20)
		if sfx != null and sfx.has_method("play_oneshot"):
			sfx.play_oneshot("click")
	)
	b.button_up.connect(func() -> void:
		var tw: Tween = b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.08)
	)
	return b


static func slide_in(ctrl: Control) -> void:
	ctrl.visible = true
	var target_y: float = ctrl.position.y
	ctrl.position.y = target_y + 60.0
	ctrl.modulate.a = 0.0
	var tw: Tween = ctrl.create_tween().set_parallel(true)
	tw.tween_property(ctrl, "position:y", target_y, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "modulate:a", 1.0, 0.22)


static func format_stars(count: int) -> String:
	var s: String = ""
	for i in range(3):
		s += "★ " if i < count else "☆ "
	return s.strip_edges()


static func format_time(sec: float) -> String:
	var m: int = int(sec) / 60
	var rem: float = sec - float(m * 60)
	return "%d:%04.1f" % [m, rem]
