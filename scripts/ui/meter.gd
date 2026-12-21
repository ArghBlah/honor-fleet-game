# Horizontal meter. Segmented for stocks you count (magazines), continuous for values like hull.
# The number always sits beside the bar, because players need the quantity, not only the shape.
class_name ShipMeter
extends Control

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")

const FONT_SIZE := 14
const LABEL_COLOR := Color(0.62, 0.72, 0.8)
const VALUE_COLOR := Color(0.94, 0.93, 0.88)
const TRACK_COLOR := Color(0.09, 0.13, 0.19, 0.9)
const EMPTY_SEGMENT := Color(0.2, 0.26, 0.34, 0.8)
const OUTLINE_COLOR := Color(0.3, 0.4, 0.5)
const FILL_COLOR := Color(0.35, 0.9, 1.0)
const WARN_COLOR := Color(1.0, 0.72, 0.2)
const WARN_BELOW := 0.25

var label_text := ""
var value_text := ""
var value := 0.0
var max_value := 1.0
var segments := 0
var fill_color := FILL_COLOR
var warn_below := WARN_BELOW


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# Lit segment count. Rounds up, so any stock left shows at least one segment.
static func fill_count(current: float, maximum: float, segment_count: int) -> int:
	if maximum <= 0.0 or segment_count <= 0:
		return 0
	var fraction := clampf(current / maximum, 0.0, 1.0)
	return clampi(ceili(fraction * float(segment_count) - 0.000001), 0, segment_count)


func _draw() -> void:
	var font: Font = CicThemeType.bold_font()
	var is_frontier: bool = CicThemeType.active_palette() == "frontier"
	var lbl_col: Color = CicThemeType.token("text_muted") if is_frontier else LABEL_COLOR
	var val_col: Color = CicThemeType.token("text_main") if is_frontier else VALUE_COLOR
	var trk_col: Color = Color(0.05, 0.09, 0.11, 0.94) if is_frontier else TRACK_COLOR
	var emp_col: Color = Color(0.18, 0.28, 0.30, 0.65) if is_frontier else EMPTY_SEGMENT
	draw_string(font, Vector2(0.0, FONT_SIZE), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, lbl_col)
	draw_string(font, Vector2(0.0, FONT_SIZE), value_text, HORIZONTAL_ALIGNMENT_RIGHT, size.x, FONT_SIZE, val_col)
	var bar := Rect2(0.0, 20.0, size.x, maxf(4.0, size.y - 20.0))
	var fraction := 0.0 if max_value <= 0.0 else clampf(value / max_value, 0.0, 1.0)
	var color := WARN_COLOR if fraction < warn_below else fill_color
	draw_rect(bar, trk_col)
	if segments > 0:
		var lit := fill_count(value, max_value, segments)
		var gap := 2.5 if is_frontier else 3.0
		var seg_w := (bar.size.x - gap * float(segments - 1)) / float(segments)
		for i in range(segments):
			var r := Rect2(bar.position.x + float(i) * (seg_w + gap), bar.position.y, seg_w, bar.size.y)
			if i < lit:
				if is_frontier:
					draw_rect(r, color)
				else:
					_glow(r, color)
			else:
				draw_rect(r, emp_col, false, 1.0)
	else:
		var filled := Rect2(bar.position, Vector2(bar.size.x * fraction, bar.size.y))
		if filled.size.x > 0.0:
			if is_frontier:
				draw_rect(filled, color)
			else:
				_glow(filled, color)
		draw_rect(bar, OUTLINE_COLOR, false, 1.0)


# Soft halo under a sharp core: the luminous-line look for the vector style.
func _glow(r: Rect2, color: Color) -> void:
	draw_rect(r.grow(2.0), Color(color.r, color.g, color.b, 0.18))
	draw_rect(r, color)
