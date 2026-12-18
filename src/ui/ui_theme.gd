class_name UITheme
extends RefCounted
## Shared visual styling helpers for The Crescent Legend Combat Prototype.
## Uses pure programmatic StyleBoxFlat so zero external assets are required.

const BG_PANEL := Color(0.09, 0.11, 0.18, 0.94)
const BG_PANEL_ALT := Color(0.12, 0.15, 0.24, 0.96)
const BORDER_SUBTLE := Color(0.26, 0.32, 0.48, 0.85)
const BORDER_GOLD := Color(0.95, 0.82, 0.42, 1.0)
const COLOR_ALLY := Color(0.32, 0.68, 0.98)
const COLOR_ENEMY := Color(0.92, 0.34, 0.38)
const COLOR_HP := Color(0.24, 0.80, 0.45)
const COLOR_HP_LOW := Color(0.92, 0.30, 0.30)
const COLOR_AP := Color(0.26, 0.64, 0.98)
const COLOR_ULT := Color(0.94, 0.76, 0.26)
const COLOR_TEXT_MUTED := Color(0.68, 0.74, 0.86)


static func make_panel_style(
	bg: Color = BG_PANEL,
	border: Color = BORDER_SUBTLE,
	radius: int = 8,
	border_width: int = 1,
	padding: int = 8
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = padding
	sb.content_margin_right = padding
	sb.content_margin_top = padding
	sb.content_margin_bottom = padding
	return sb


static func make_bar_style(fill_color: Color, radius: int = 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill_color
	sb.set_corner_radius_all(radius)
	return sb


static func style_progress_bar(bar: ProgressBar, fill_color: Color, bg_color: Color = Color(0.05, 0.06, 0.10, 0.95)) -> void:
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", make_bar_style(bg_color, 4))
	bar.add_theme_stylebox_override("fill", make_bar_style(fill_color, 4))


static func style_button(btn: Button, accent: Color = Color(0.20, 0.26, 0.42)) -> void:
	var normal := make_panel_style(accent, BORDER_SUBTLE, 6, 1, 6)
	var hover := make_panel_style(accent.lightened(0.14), BORDER_GOLD, 6, 1, 6)
	var pressed := make_panel_style(accent.darkened(0.15), BORDER_GOLD, 6, 2, 6)
	var disabled := make_panel_style(Color(0.11, 0.12, 0.17, 0.7), Color(0.2, 0.22, 0.28, 0.5), 6, 1, 6)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.45, 0.48, 0.56))
