# Build 126 (Phase 1): Reusable Milspec Tactical Panel with Procedural Corner Targeting Brackets [ ].
# Automatically follows the active CicTheme palette and stays razor-sharp at every display scale.
class_name MilspecPanel
extends PanelContainer

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")

var elevated := false
var accent_border := false
var bracket_length := 7.0
var bracket_width := 1.2
var pad_h := 12.0
var pad_v := 10.0
var show_brackets := true
var custom_bracket_color := Color(0.0, 0.0, 0.0, 0.0)


func _init(p_elevated: bool = false, p_accent_border: bool = false, p_pad_h: float = 12.0, p_pad_v: float = 10.0) -> void:
	elevated = p_elevated
	accent_border = p_accent_border
	pad_h = p_pad_h
	pad_v = p_pad_v


func _ready() -> void:
	refresh_cic_theme()


func refresh_cic_theme() -> void:
	add_theme_stylebox_override("panel", CicThemeType.make_panel_style(elevated, accent_border, pad_h, pad_v))
	queue_redraw()


func _draw() -> void:
	if not show_brackets:
		return
	var w: float = size.x
	var h: float = size.y
	if w < 8.0 or h < 8.0:
		return
	var col: Color = custom_bracket_color if custom_bracket_color.a > 0.01 else CicThemeType.token("bracket")
	var arm: float = minf(bracket_length, minf(w * 0.35, h * 0.35))
	var inset: float = 0.75
	var x0: float = inset
	var y0: float = inset
	var x1: float = w - inset
	var y1: float = h - inset

	# Top-left bracket
	draw_line(Vector2(x0, y0), Vector2(x0 + arm, y0), col, bracket_width)
	draw_line(Vector2(x0, y0), Vector2(x0, y0 + arm), col, bracket_width)
	# Top-right bracket
	draw_line(Vector2(x1, y0), Vector2(x1 - arm, y0), col, bracket_width)
	draw_line(Vector2(x1, y0), Vector2(x1, y0 + arm), col, bracket_width)
	# Bottom-left bracket
	draw_line(Vector2(x0, y1), Vector2(x0 + arm, y1), col, bracket_width)
	draw_line(Vector2(x0, y1), Vector2(x0, y1 - arm), col, bracket_width)
	# Bottom-right bracket
	draw_line(Vector2(x1, y1), Vector2(x1 - arm, y1), col, bracket_width)
	draw_line(Vector2(x1, y1), Vector2(x1, y1 - arm), col, bracket_width)
