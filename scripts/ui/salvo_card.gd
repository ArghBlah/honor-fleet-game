# Context card for a salvo in flight. Same visual language as the ship card. Presentation only.
# Shows how many missiles are left, how much powered endurance remains, and whether the salvo can still reach its target.
# Build 133: Unified with CicTheme palettes and Milspec corner brackets.
class_name SalvoCard
extends Control

const ShipMeterType = preload("res://scripts/ui/meter.gd")
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")

const HEADER_SIZE := 18
const SMALL_SIZE := 12

var data: Dictionary = {}
var count_meter: Control
var endurance_meter: Control
var reach_meter: Control
var distance_meter: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(340.0, 420.0)


func _ready() -> void:
	count_meter = _meter(Vector2(12.0, 58.0), Vector2(316.0, 38.0))
	endurance_meter = _meter(Vector2(12.0, 104.0), Vector2(316.0, 38.0))
	reach_meter = _meter(Vector2(12.0, 150.0), Vector2(316.0, 38.0))
	distance_meter = _meter(Vector2(12.0, 196.0), Vector2(316.0, 38.0))
	set_data(data)


func _meter(pos: Vector2, meter_size: Vector2) -> Control:
	var m := ShipMeterType.new()
	m.position = pos
	m.size = meter_size
	add_child(m)
	return m


func refresh_cic_theme() -> void:
	set_data(data)
	queue_redraw()


func set_data(snapshot: Dictionary) -> void:
	data = snapshot
	if count_meter == null or data.is_empty():
		return
	var pal: Dictionary = CicThemeType.palette_def()
	var c_prim: Color = pal.get("accent_primary", Color(0.35, 0.9, 1.0))
	var c_warn: Color = pal.get("accent_secondary", Color(1.0, 0.72, 0.2))

	var count := int(data.get("count", 0))
	var initial := maxi(1, int(data.get("count_initial", 1)))
	count_meter.label_text = "MISSILES IN SALVO"
	count_meter.segments = mini(initial, 24)
	count_meter.value = float(count)
	count_meter.max_value = float(initial)
	count_meter.value_text = "%d / %d" % [count, initial]
	count_meter.fill_color = c_prim

	var endurance_max := maxf(0.001, float(data.get("endurance_max", 0.0)))
	endurance_meter.label_text = "POWERED ENDURANCE"
	endurance_meter.value = float(data.get("endurance_remaining", 0.0))
	endurance_meter.max_value = endurance_max
	endurance_meter.fill_color = c_prim
	if bool(data.get("ballistic", false)):
		endurance_meter.value_text = "coasting"
	elif str(data.get("state", "")) == "DRIVE EXHAUSTED":
		endurance_meter.value_text = "spent"
	else:
		endurance_meter.value_text = "%.1f / %.1f s" % [float(data.get("endurance_remaining", 0.0)), endurance_max]

	var required := maxf(0.001, float(data.get("required", 0.0)))
	var available := float(data.get("available", 0.0))
	reach_meter.label_text = "REACH TO TARGET"
	reach_meter.value = minf(available, required)
	reach_meter.max_value = required
	reach_meter.warn_below = 1.0
	reach_meter.value_text = "needs %.1f s   has %.1f s" % [required, available]
	reach_meter.fill_color = c_prim if bool(data.get("reachable", true)) else c_warn

	var distance_max := maxf(1.0, float(data.get("distance_max", 200.0)))
	distance_meter.label_text = "DISTANCE TO TARGET"
	distance_meter.value = minf(float(data.get("distance", 0.0)), distance_max)
	distance_meter.max_value = distance_max
	distance_meter.fill_color = c_prim
	distance_meter.value_text = "%d hexes   ETA %.1f s" % [int(round(float(data.get("distance", 0.0)))), float(data.get("eta", 0.0))]

	for child in get_children():
		if child is CanvasItem:
			(child as CanvasItem).queue_redraw()
	queue_redraw()


func _draw() -> void:
	var pal: Dictionary = CicThemeType.palette_def()
	var c_bg: Color = pal.get("bg_panel", Color(0.05, 0.08, 0.12, 0.94))
	var c_edge: Color = pal.get("border_main", Color(0.3, 0.55, 0.7, 0.8))
	var c_accent: Color = pal.get("border_accent", Color(0.35, 0.9, 1.0, 0.9))
	var c_title: Color = pal.get("text_main", Color(0.94, 0.93, 0.88))
	var c_label: Color = pal.get("text_muted", Color(0.62, 0.72, 0.8))
	var c_friendly: Color = pal.get("accent_primary", Color(0.35, 0.9, 1.0))
	var c_hostile: Color = pal.get("alert", Color(1.0, 0.35, 0.3))
	var c_warn: Color = pal.get("accent_secondary", Color(1.0, 0.72, 0.2))

	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(c_bg.r, c_bg.g, c_bg.b, 0.94))
	draw_rect(Rect2(Vector2.ZERO, size), c_edge, false, 1.0)
	# Milspec corner ticks
	var k := 7.0
	draw_line(Vector2(0.0, 0.0), Vector2(k, 0.0), c_accent, 1.5)
	draw_line(Vector2(0.0, 0.0), Vector2(0.0, k), c_accent, 1.5)
	draw_line(Vector2(size.x, 0.0), Vector2(size.x - k, 0.0), c_accent, 1.5)
	draw_line(Vector2(size.x, 0.0), Vector2(size.x, k), c_accent, 1.5)
	draw_line(Vector2(0.0, size.y), Vector2(k, size.y), c_accent, 1.5)
	draw_line(Vector2(0.0, size.y), Vector2(0.0, size.y - k), c_accent, 1.5)
	draw_line(Vector2(size.x, size.y), Vector2(size.x - k, size.y), c_accent, 1.5)
	draw_line(Vector2(size.x, size.y), Vector2(size.x, size.y - k), c_accent, 1.5)
	draw_rect(Rect2(0.0, 0.0, size.x, size.y * 0.14), Color(1.0, 1.0, 1.0, 0.03))

	if data.is_empty():
		return
	var side_color := c_friendly if str(data.get("side", "friendly")) == "friendly" else c_hostile
	draw_rect(Rect2(0.0, 0.0, 4.0, size.y), side_color)
	draw_string(font, Vector2(16.0, 26.0), "Salvo #%d" % int(data.get("id", 0)), HORIZONTAL_ALIGNMENT_LEFT, size.x - 150.0, HEADER_SIZE, c_title)
	_right(font, size.x - 12.0, 26.0, str(data.get("state", "")), 130.0, SMALL_SIZE, c_warn if bool(data.get("ballistic", false)) else side_color)
	draw_string(font, Vector2(16.0, 44.0), "%s  to  %s" % [str(data.get("owner", "")), str(data.get("target", ""))], HORIZONTAL_ALIGNMENT_LEFT, size.x - 32.0, SMALL_SIZE, c_label)

	_section(font, 244.0, 258.0, "CONTACT", str(data.get("contact", "")), c_edge, c_label, c_title)
	var badge_x := 12.0
	var mtype := str(data.get("missile_type", "standard"))
	var mtag := MissileTypesType.short_tag(mtype)
	if mtag != "":
		var mt_col := c_friendly
		match mtype:
			"extended":
				mt_col = Color(0.45, 0.95, 1.0)
			"stealth":
				mt_col = Color(0.75, 0.62, 1.0)
			"ew":
				mt_col = Color(0.86, 0.52, 1.0)
			"probe":
				mt_col = c_warn
		badge_x = _badge(font, badge_x, 280.0, mtag, mt_col)
	if bool(data.get("probe", false)) and mtag != "PRB":
		badge_x = _badge(font, badge_x, 280.0, "PROBE", c_warn)
	if bool(data.get("ballistic", false)):
		badge_x = _badge(font, badge_x, 280.0, "BALLISTIC", c_warn)
	if str(data.get("state", "")) == "DRIVE EXHAUSTED":
		badge_x = _badge(font, badge_x, 280.0, "DRIVE SPENT", c_hostile)

	draw_line(Vector2(12.0, 366.0), Vector2(size.x - 12.0, 366.0), c_edge, 1.0)
	var activation := float(data.get("activation_in", -1.0))
	if activation >= 0.0:
		_lamp(font, Vector2(16.0, 392.0), "ACTIVATES", activation <= 0.0, activation, c_friendly, c_warn, c_title)
	else:
		draw_string(font, Vector2(16.0, 392.0), "Drive live", HORIZONTAL_ALIGNMENT_LEFT, 150.0, SMALL_SIZE, c_title)


func _section(font: Font, divider_y: float, title_y: float, title: String, detail: String, divider_col: Color, label_col: Color, title_col: Color) -> void:
	draw_line(Vector2(12.0, divider_y), Vector2(size.x - 12.0, divider_y), divider_col, 1.0)
	draw_string(font, Vector2(12.0, title_y), title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SMALL_SIZE, label_col)
	_right(font, size.x - 12.0, title_y, detail, 200.0, SMALL_SIZE, title_col)


func _right(font: Font, right_edge: float, y: float, text: String, width: float, font_size: int, color: Color) -> void:
	draw_string(font, Vector2(right_edge - width, y), text, HORIZONTAL_ALIGNMENT_RIGHT, width, font_size, color)


# Small outlined tag. Returns the x position for the next tag.
func _badge(font: Font, x: float, y: float, text: String, color: Color) -> float:
	var width := 14.0 + float(text.length()) * 8.0
	var r := Rect2(x, y - 14.0, width, 20.0)
	draw_rect(r, Color(color.r, color.g, color.b, 0.12))
	draw_rect(r, color, false, 1.0)
	draw_string(font, Vector2(x + 7.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, width - 8.0, SMALL_SIZE, color)
	return x + width + 8.0


func _lamp(font: Font, pos: Vector2, label: String, is_ready: bool, remaining: float, ready_col: Color, warn_col: Color, title_col: Color) -> void:
	var color := ready_col if is_ready else warn_col
	draw_circle(pos + Vector2(4.0, -5.0), 4.5, color)
	var text := "%s  now" % label if is_ready else "%s  in %.1f s" % [label, remaining]
	draw_string(font, pos + Vector2(14.0, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, 200.0, SMALL_SIZE, title_col)
