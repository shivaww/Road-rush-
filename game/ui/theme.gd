extends RefCounted

const COL_PANEL := Color("#121722E6") # 90% deep slate glass
const COL_PANEL_CARD := Color("#1A2130E6")
const COL_BORDER := Color(1.0, 1.0, 1.0, 0.14)
const COL_PRIMARY := Color("#FFC300")
const COL_PRIMARY_TEXT := Color("#11151E")
const COL_SECONDARY := Color("#263042")
const COL_SECONDARY_TEXT := Color("#FFFFFF")
const COL_DANGER := Color("#E5383B")
const COL_SUCCESS := Color("#2BB673")
const COL_MUTED := Color("#9BA7B8")

const RADIUS: int = 24
const SIZE_TITLE: int = 96
const SIZE_BUTTON: int = 54
const SIZE_BODY: int = 38
const SIZE_SMALL: int = 30


static func make_panel_style(bg: Color = COL_PANEL, radius: int = RADIUS, border_col: Color = COL_BORDER, border_w: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.border_width_left = border_w
	sb.border_width_right = border_w
	sb.border_width_top = border_w
	sb.border_width_bottom = border_w
	sb.border_color = border_col
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 22
	sb.content_margin_bottom = 22
	return sb


static func style_button(btn: Button, bg: Color, fg: Color, font_sz: int = SIZE_BUTTON, min_h: int = 144) -> void:
	btn.custom_minimum_size = Vector2(maxf(btn.custom_minimum_size.x, 144.0), float(min_h))
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_disabled_color", Color(fg.r, fg.g, fg.b, 0.45))
	var bcol := Color(1.0, 1.0, 1.0, 0.24) if bg == COL_PRIMARY else Color(1.0, 1.0, 1.0, 0.16)
	btn.add_theme_stylebox_override("normal", make_panel_style(bg, RADIUS, bcol, 2))
	btn.add_theme_stylebox_override("hover", make_panel_style(bg.lightened(0.08), RADIUS, Color(1, 1, 1, 0.35), 2))
	btn.add_theme_stylebox_override("pressed", make_panel_style(bg.darkened(0.14), RADIUS, bcol, 2))
	btn.add_theme_stylebox_override("focus", make_panel_style(bg, RADIUS, COL_PRIMARY, 3))
	btn.add_theme_stylebox_override("disabled", make_panel_style(Color(bg.r, bg.g, bg.b, 0.38), RADIUS, Color(1, 1, 1, 0.06), 2))
	btn.pivot_offset = btn.custom_minimum_size * 0.5


static func style_label(lbl: Label, font_sz: int, col: Color = Color.WHITE, outline: bool = true) -> void:
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	if outline:
		lbl.add_theme_color_override("font_outline_color", Color("#0A0D14"))
		lbl.add_theme_constant_override("outline_size", 8)


static func style_line_edit(le: LineEdit, font_sz: int = SIZE_BODY) -> void:
	le.add_theme_font_size_override("font_size", font_sz)
	le.add_theme_color_override("font_color", Color.WHITE)
	le.add_theme_color_override("font_placeholder_color", COL_MUTED)
	le.add_theme_stylebox_override("normal", make_panel_style(Color("#0C1018F0"), 18, Color(1, 1, 1, 0.2), 2))
	le.add_theme_stylebox_override("focus", make_panel_style(Color("#0C1018F5"), 18, COL_PRIMARY, 3))


static func style_progress_bar(bar: ProgressBar, fill_col: Color = COL_PRIMARY, bg_col: Color = Color("#0D121CF0")) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_col
	bg.corner_radius_top_left = 14; bg.corner_radius_top_right = 14
	bg.corner_radius_bottom_left = 14; bg.corner_radius_bottom_right = 14
	bg.border_width_left = 2; bg.border_width_right = 2
	bg.border_width_top = 2; bg.border_width_bottom = 2
	bg.border_color = Color(1, 1, 1, 0.16)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.corner_radius_top_left = 12; fg.corner_radius_top_right = 12
	fg.corner_radius_bottom_left = 12; fg.corner_radius_bottom_right = 12
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)


static func make_accent_bar(col: Color = COL_PRIMARY, height: float = 6.0) -> ColorRect:
	var cr := ColorRect.new()
	cr.color = col
	cr.custom_minimum_size = Vector2(0.0, height)
	return cr
