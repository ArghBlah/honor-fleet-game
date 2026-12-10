# Context card for a salvo in flight. Same visual language as the ship card. Presentation only.
# Shows how many missiles are left, how much powered endurance remains, and whether the salvo can still reach its target.
class_name SalvoCard
extends Control

const ShipMeterType = preload("res://scripts/ui/meter.gd")
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")

const CARD_BG := Color(0.05, 0.08, 0.12, 0.92)
const EDGE := Color(0.3, 0.55, 0.7, 0.8)
const DIVIDER := Color(0.2, 0.32, 0.42, 0.8)
const TITLE_COLOR := Color(0.94, 0.93, 0.88)
const LABEL_COLOR := Color(0.62, 0.72, 0.8)
const FRIENDLY_COLOR := Color(0.35, 0.9, 1.0)
const HOSTILE_COLOR := Color(1.0, 0.35, 0.3)
const WARN_COLOR := Color(1.0, 0.72, 0.2)
const HEADER_SIZE := 20
const SMALL_SIZE := 13

var data: Dictionary = {}
var count_meter: Control
var endurance_meter: Control
var reach_meter: Control
var distance_meter: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(340.0, 470.0)


func _ready() -> void:
	count_meter = _meter(Vector2(12.0, 60.0), Vector2(316.0, 40.0))
	endurance_meter = _meter(Vector2(12.0, 108.0), Vector2(316.0, 40.0))
	reach_meter = _meter(Vector2(12.0, 156.0), Vector2(316.0, 40.0))
	distance_meter = _meter(Vector2(12.0, 204.0), Vector2(316.0, 40.0))
	set_data(data)


func _meter(pos: Vector2, meter_size: Vector2) -> Control:
	var m := ShipMeterType.new()
	m.position = pos
	m.size = meter_size
	add_child(m)
	return m


func set_data(snapshot: Dictionary) -> void:
	data = snapshot
	if count_meter == null or data.is_empty():
		return
	var count := int(data.get("count", 0))
	var initial := maxi(1, int(data.get("count_initial", 1)))
	count_meter.label_text = "MISSILES IN SALVO"
	count_meter.segments = mini(initial, 24)
	count_meter.value = float(count)
	count_meter.max_value = float(initial)
	count_meter.value_text = "%d / %d" % [count, initial]

	var endurance_max := maxf(0.001, float(data.get("endurance_max", 0.0)))
	endurance_meter.label_text = "POWERED ENDURANCE"
	endurance_meter.value = float(data.get("endurance_remaining", 0.0))
	endurance_meter.max_value = endurance_max
	if bool(data.get("ballistic", false)):
		endurance_meter.value_text = "coasting"
	elif str(data.get("state", "")) == "DRIVE EXHAUSTED":
		endurance_meter.value_text = "spent"
	else:
		endurance_meter.value_text = "%.1f / %.1f s" % [float(data.get("endurance_remaining", 0.0)), endurance_max]

	# Reach: fraction is available time over required time. Below full means the target cannot be reached.
	var required := maxf(0.001, float(data.get("required", 0.0)))
	var available := float(data.get("available", 0.0))
	reach_meter.label_text = "REACH TO TARGET"
	reach_meter.value = minf(available, required)
	reach_meter.max_value = required
	reach_meter.warn_below = 1.0
	reach_meter.value_text = "needs %.1f s   has %.1f s" % [required, available]
	reach_meter.fill_color = FRIENDLY_COLOR if bool(data.get("reachable", true)) else WARN_COLOR

	var distance_max := maxf(1.0, float(data.get("distance_max", 200.0)))
	distance_meter.label_text = "DISTANCE TO TARGET"
	distance_meter.value = minf(float(data.get("distance", 0.0)), distance_max)
	distance_meter.max_value = distance_max
	distance_meter.value_text = "%d hexes   ETA %.1f s" % [int(round(float(data.get("distance", 0.0)))), float(data.get("eta", 0.0))]

	for child in get_children():
		if child is CanvasItem:
			(child as CanvasItem).queue_redraw()
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), CARD_BG)
	draw_rect(Rect2(Vector2.ZERO, size), EDGE, false, 1.5)
	draw_rect(Rect2(0.0, 0.0, size.x, size.y * 0.16), Color(1.0, 1.0, 1.0, 0.035))
	if data.is_empty():
		return
	var side_color := FRIENDLY_COLOR if str(data.get("side", "friendly")) == "friendly" else HOSTILE_COLOR
	draw_rect(Rect2(0.0, 0.0, 4.0, size.y), side_color)
	draw_string(font, Vector2(16.0, 28.0), "Salvo #%d" % int(data.get("id", 0)), HORIZONTAL_ALIGNMENT_LEFT, size.x - 150.0, HEADER_SIZE, TITLE_COLOR)
	_right(font, size.x - 12.0, 28.0, str(data.get("state", "")), 130.0, SMALL_SIZE, WARN_COLOR if bool(data.get("ballistic", false)) else side_color)
	draw_string(font, Vector2(16.0, 46.0), "%s  to  %s" % [str(data.get("owner", "")), str(data.get("target", ""))], HORIZONTAL_ALIGNMENT_LEFT, size.x - 32.0, SMALL_SIZE, LABEL_COLOR)

	_section(font, 252.0, 264.0, "CONTACT", str(data.get("contact", "")))
	var badge_x := 12.0
	var mtype := str(data.get("missile_type", "standard"))
	var mtag := MissileTypesType.short_tag(mtype)
	if mtag != "":
		var mt_col := FRIENDLY_COLOR
		match mtype:
			"extended":
				mt_col = Color(0.45, 0.95, 1.0)
			"stealth":
				mt_col = Color(0.75, 0.62, 1.0)
			"ew":
				mt_col = Color(0.86, 0.52, 1.0)
			"probe":
				mt_col = WARN_COLOR
		badge_x = _badge(font, badge_x, 280.0, mtag, mt_col)
	if bool(data.get("probe", false)) and mtag != "PRB":
		badge_x = _badge(font, badge_x, 280.0, "PROBE", WARN_COLOR)
	if bool(data.get("ballistic", false)):
		badge_x = _badge(font, badge_x, 280.0, "BALLISTIC", WARN_COLOR)
	if str(data.get("state", "")) == "DRIVE EXHAUSTED":
		badge_x = _badge(font, badge_x, 280.0, "DRIVE SPENT", HOSTILE_COLOR)

	draw_line(Vector2(12.0, 412.0), Vector2(size.x - 12.0, 412.0), DIVIDER, 1.0)
	var activation := float(data.get("activation_in", -1.0))
	if activation >= 0.0:
		_lamp(font, Vector2(16.0, 436.0), "ACTIVATES", activation <= 0.0, activation)
	else:
		draw_string(font, Vector2(16.0, 436.0), "Drive live", HORIZONTAL_ALIGNMENT_LEFT, 150.0, SMALL_SIZE, TITLE_COLOR)


func _section(font: Font, divider_y: float, title_y: float, title: String, detail: String) -> void:
	draw_line(Vector2(12.0, divider_y), Vector2(size.x - 12.0, divider_y), DIVIDER, 1.0)
	draw_string(font, Vector2(12.0, title_y), title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SMALL_SIZE, LABEL_COLOR)
	_right(font, size.x - 12.0, title_y, detail, 200.0, SMALL_SIZE, TITLE_COLOR)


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


func _lamp(font: Font, pos: Vector2, label: String, is_ready: bool, remaining: float) -> void:
	var color := FRIENDLY_COLOR if is_ready else WARN_COLOR
	draw_circle(pos + Vector2(4.0, -5.0), 4.5, color)
	var text := "%s  now" % label if is_ready else "%s  in %.1f s" % [label, remaining]
	draw_string(font, pos + Vector2(14.0, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, 200.0, SMALL_SIZE, TITLE_COLOR)
