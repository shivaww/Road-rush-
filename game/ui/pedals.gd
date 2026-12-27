extends Control

# Custom-drawn realistic car Accelerator pedal, Brake pedal, and Steering paddles.
# mode: "gas" | "brake" | "left" | "right"
var mode: String = "gas"
var pressed: bool = false:
	set(v):
		if pressed != v:
			pressed = v
			queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	match mode:
		"gas":
			_draw_gas_pedal()
		"brake":
			_draw_brake_pedal()
		"left":
			_draw_steer_paddle(true)
		"right":
			_draw_steer_paddle(false)


func _draw_rounded_rect(r: Rect2, radius: float, fill: Color, border: Color = Color(0, 0, 0, 0), border_w: float = 0.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	var rad := int(radius)
	sb.corner_radius_top_left = rad
	sb.corner_radius_top_right = rad
	sb.corner_radius_bottom_left = rad
	sb.corner_radius_bottom_right = rad
	if border_w > 0.0:
		sb.border_width_left = int(border_w)
		sb.border_width_right = int(border_w)
		sb.border_width_top = int(border_w)
		sb.border_width_bottom = int(border_w)
		sb.border_color = border
	draw_style_box(sb, r)


func _draw_gas_pedal() -> void:
	# Tall, narrow brushed-aluminum sports accelerator pedal with hinged top arm & rubber grip ribs
	var w: float = size.x
	var h: float = size.y
	var shift_y: float = 12.0 if pressed else 0.0
	var inset: float = 6.0 if pressed else 0.0

	# Top metallic linkage stem
	_draw_rounded_rect(Rect2(w * 0.5 - 16.0, 0.0, 32.0, 34.0 + shift_y), 6.0, Color("#4A5362"), Color("#8E9AA8"), 2.0)

	# Drop shadow beneath pedal plate
	var plate := Rect2(14.0 + inset, 26.0 + shift_y, w - 28.0 - inset * 2.0, h - 32.0 - shift_y)
	_draw_rounded_rect(Rect2(plate.position + Vector2(0, 8.0), plate.size), 22.0, Color(0.0, 0.0, 0.0, 0.45))

	# Outer metallic casing with amber/gold glow when pressed
	var border_col := Color("#FFE066") if pressed else Color("#FFC300CC")
	var base_col := Color("#394456E8") if pressed else Color("#242C3AE0")
	_draw_rounded_rect(plate, 22.0, base_col, border_col, 4.0 if pressed else 3.0)

	# Brushed aluminum inner face
	var inner := plate.grow(-10.0)
	var face_col := Color("#B8C4D4EE") if pressed else Color("#8C98AAE0")
	_draw_rounded_rect(inner, 14.0, face_col)
	# Vertical metallic sheen highlight
	_draw_rounded_rect(Rect2(inner.position.x + 8.0, inner.position.y + 6.0, inner.size.x * 0.32, inner.size.y - 12.0), 8.0, Color(1.0, 1.0, 1.0, 0.22))

	# 6 horizontal dark rubber anti-slip grip slots
	var grip_top: float = inner.position.y + 22.0
	var grip_step: float = (inner.size.y - 78.0) / 5.0
	for i in range(6):
		var gy: float = grip_top + float(i) * grip_step
		var gr := Rect2(inner.position.x + 14.0, gy, inner.size.x - 28.0, 14.0)
		_draw_rounded_rect(gr, 7.0, Color("#181D26"))
		# Small gold accent pip when pressed
		if pressed:
			draw_rect(Rect2(gr.position.x + 6.0, gr.position.y + 4.0, gr.size.x - 12.0, 3.0), Color("#FFC300AA"))

	# Bottom glowing throttle strip
	var led_col := Color("#FFC300") if pressed else Color("#FFC30088")
	_draw_rounded_rect(Rect2(inner.position.x + 16.0, inner.end.y - 24.0, inner.size.x - 32.0, 10.0), 5.0, led_col)


func _draw_brake_pedal() -> void:
	# Wider, shorter heavy-duty car brake pedal with thick rubber treads & red LED trim
	var w: float = size.x
	var h: float = size.y
	var shift_y: float = 10.0 if pressed else 0.0
	var inset: float = 5.0 if pressed else 0.0

	# Top steel brake arm
	_draw_rounded_rect(Rect2(w * 0.5 - 22.0, 0.0, 44.0, 30.0 + shift_y), 6.0, Color("#4A5362"), Color("#8E9AA8"), 2.0)

	# Shadow
	var plate := Rect2(6.0 + inset, 24.0 + shift_y, w - 12.0 - inset * 2.0, h - 30.0 - shift_y)
	_draw_rounded_rect(Rect2(plate.position + Vector2(0, 8.0), plate.size), 24.0, Color(0.0, 0.0, 0.0, 0.45))

	# Outer steel frame with crimson brake glow
	var border_col := Color("#FF5C62") if pressed else Color("#E5383BCC")
	var base_col := Color("#4A2026EB") if pressed else Color("#242834E0")
	_draw_rounded_rect(plate, 24.0, base_col, border_col, 4.0 if pressed else 3.0)

	# Cast metal pad face
	var inner := plate.grow(-10.0)
	var face_col := Color("#9A3A40E8") if pressed else Color("#6A7485DC")
	_draw_rounded_rect(inner, 16.0, face_col)

	# 4 wide rubber grip bars (classic brake pedal tread)
	var grip_top: float = inner.position.y + 18.0
	var grip_step: float = (inner.size.y - 68.0) / 3.0
	for i in range(4):
		var gy: float = grip_top + float(i) * grip_step
		var gr := Rect2(inner.position.x + 14.0, gy, inner.size.x - 28.0, 16.0)
		_draw_rounded_rect(gr, 8.0, Color("#151921"))
		if pressed:
			draw_rect(Rect2(gr.position.x + 8.0, gr.position.y + 5.0, gr.size.x - 16.0, 3.0), Color("#FF5C62AA"))

	# Bottom red brake indicator bar
	var led_col := Color("#FF4D52") if pressed else Color("#E5383B99")
	_draw_rounded_rect(Rect2(inner.position.x + 22.0, inner.end.y - 22.0, inner.size.x - 44.0, 10.0), 5.0, led_col)


func _draw_steer_paddle(is_left: bool) -> void:
	# Sleek metallic-carbon steering paddle with crisp chevron arrow
	var w: float = size.x
	var h: float = size.y
	var shift_x: float = (-6.0 if is_left else 6.0) if pressed else 0.0
	var r := Rect2(6.0 + shift_x, 8.0, w - 12.0, h - 16.0)

	_draw_rounded_rect(Rect2(r.position + Vector2(0, 6.0), r.size), 30.0, Color(0.0, 0.0, 0.0, 0.4))
	var bg := Color("#36455EE8") if pressed else Color("#18202ED9")
	var border := Color("#FFC300") if pressed else Color(1.0, 1.0, 1.0, 0.28)
	_draw_rounded_rect(r, 30.0, bg, border, 4.0 if pressed else 2.0)

	# Inner bevel highlight
	_draw_rounded_rect(r.grow(-10.0), 22.0, Color(1.0, 1.0, 1.0, 0.08 if pressed else 0.04))

	# Bold directional chevron polygon
	var cx: float = r.position.x + r.size.x * 0.5
	var cy: float = r.position.y + r.size.y * 0.5
	var dir: float = -1.0 if is_left else 1.0
	var col := Color("#FFC300") if pressed else Color("#F0F4F8")
	var pts := PackedVector2Array([
		Vector2(cx + dir * 32.0, cy),
		Vector2(cx - dir * 18.0, cy - 38.0),
		Vector2(cx - dir * 32.0, cy - 26.0),
		Vector2(cx + dir * 4.0, cy),
		Vector2(cx - dir * 32.0, cy + 26.0),
		Vector2(cx - dir * 18.0, cy + 38.0),
	])
	draw_colored_polygon(pts, col)
