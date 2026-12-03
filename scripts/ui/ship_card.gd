# Context card for a selected ship. Presentation only: it draws a data snapshot and changes no game state.
# Hull, magazines, tubes, and point defence are shown as visuals, with the numbers beside them.
class_name ShipCard
extends Control

const ShipMeterType = preload("res://scripts/ui/meter.gd")
const TubeGridType = preload("res://scripts/ui/tube_grid.gd")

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
var hull_meter: Control
var magazine_meter: Control
var cm_meter: Control
var tube_grid: Control
var pd_grid: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(340.0, 470.0)


func _ready() -> void:
	hull_meter = _meter(Vector2(12.0, 60.0), Vector2(316.0, 40.0))
	magazine_meter = _meter(Vector2(12.0, 108.0), Vector2(316.0, 40.0))
	cm_meter = _meter(Vector2(12.0, 156.0), Vector2(316.0, 40.0))
	tube_grid = TubeGridType.new()
	tube_grid.position = Vector2(12.0, 224.0)
	tube_grid.size = Vector2(316.0, 96.0)
	add_child(tube_grid)
	pd_grid = TubeGridType.new()
	pd_grid.position = Vector2(12.0, 348.0)
	pd_grid.size = Vector2(316.0, 36.0)
	pd_grid.max_cell_height = 36.0
	add_child(pd_grid)
	set_data(data)


func _meter(pos: Vector2, meter_size: Vector2) -> Control:
	var m := ShipMeterType.new()
	m.position = pos
	m.size = meter_size
	add_child(m)
	return m


func set_data(snapshot: Dictionary) -> void:
	data = snapshot
	if hull_meter == null or data.is_empty():
		return
	hull_meter.label_text = "HULL"
	hull_meter.value = float(data.get("hull", 0))
	hull_meter.max_value = maxf(1.0, float(data.get("hull_max", 1)))
	hull_meter.value_text = "%d / %d   %d%%" % [int(data.get("hull", 0)), int(data.get("hull_max", 0)), _percent(data.get("hull", 0), data.get("hull_max", 1))]
	magazine_meter.label_text = "MISSILES"
	magazine_meter.segments = 24
	magazine_meter.value = float(data.get("magazine", 0))
	magazine_meter.max_value = maxf(1.0, float(data.get("magazine_max", 1)))
	magazine_meter.value_text = "%d / %d" % [int(data.get("magazine", 0)), int(data.get("magazine_max", 0))]
	cm_meter.label_text = "COUNTERMISSILES"
	cm_meter.segments = 16
	cm_meter.value = float(data.get("cm", 0))
	cm_meter.max_value = maxf(1.0, float(data.get("cm_max", 1)))
	cm_meter.value_text = "%d / %d" % [int(data.get("cm", 0)), int(data.get("cm_max", 0))]
	tube_grid.cells = data.get("tubes", [])
	tube_grid.columns = 7
	pd_grid.cells = data.get("pd", [])
	pd_grid.columns = maxi(1, (data.get("pd", []) as Array).size())
	# Children only redraw when asked. Without this, the meters keep showing whatever they last drew.
	for child in get_children():
		child.queue_redraw()
	queue_redraw()


func _percent(current, maximum) -> int:
	return roundi(100.0 * float(current) / maxf(1.0, float(maximum)))


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), CARD_BG)
	draw_rect(Rect2(Vector2.ZERO, size), EDGE, false, 1.5)
	draw_rect(Rect2(0.0, 0.0, size.x, size.y * 0.16), Color(1.0, 1.0, 1.0, 0.035))  # glass sheen
	if data.is_empty():
		return
	var side_color := FRIENDLY_COLOR if str(data.get("side", "friendly")) == "friendly" else HOSTILE_COLOR
	draw_rect(Rect2(0.0, 0.0, 4.0, size.y), side_color)
	draw_string(font, Vector2(16.0, 28.0), str(data.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, size.x - 150.0, HEADER_SIZE, TITLE_COLOR)
	var destroyed := not bool(data.get("alive", true))
	_right(font, size.x - 12.0, 28.0, str(data.get("status", "")), 130.0, SMALL_SIZE, HOSTILE_COLOR if destroyed else side_color)
	draw_string(font, Vector2(16.0, 46.0), str(data.get("navy_type", "")), HORIZONTAL_ALIGNMENT_LEFT, size.x - 150.0, SMALL_SIZE, LABEL_COLOR)
	var groups_text: String = str(data.get("groups", ""))
	if groups_text != "":
		_right(font, size.x - 12.0, 46.0, "GROUP " + groups_text, 130.0, SMALL_SIZE, FRIENDLY_COLOR)
	_section(font, 202.0, 214.0, "LAUNCHERS", "ready %d / %d" % [int(data.get("ready_launchers", 0)), int(data.get("total_launchers", 0))])
	_section(font, 330.0, 338.0, "POINT DEFENSE", "ready %d / %d" % [int(data.get("ready_pd", 0)), int(data.get("total_pd", 0))])
	draw_line(Vector2(12.0, 412.0), Vector2(size.x - 12.0, 412.0), DIVIDER, 1.0)
	_lamp(font, Vector2(16.0, 436.0), "ECM", bool(data.get("ecm_ready", true)), float(data.get("ecm_remaining", 0.0)))
	_lamp(font, Vector2(170.0, 436.0), "CM LAUNCHERS", float(data.get("cm_remaining", 0.0)) <= 0.0, float(data.get("cm_remaining", 0.0)))


# Draws text ending at right_edge. Right alignment needs an explicit width; with -1 it just starts at the anchor.
func _right(font: Font, right_edge: float, y: float, text: String, width: float, font_size: int, color: Color) -> void:
	draw_string(font, Vector2(right_edge - width, y), text, HORIZONTAL_ALIGNMENT_RIGHT, width, font_size, color)


func _section(font: Font, divider_y: float, title_y: float, title: String, detail: String) -> void:
	draw_line(Vector2(12.0, divider_y), Vector2(size.x - 12.0, divider_y), DIVIDER, 1.0)
	draw_string(font, Vector2(12.0, title_y), title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SMALL_SIZE, LABEL_COLOR)
	_right(font, size.x - 12.0, title_y, detail, 160.0, SMALL_SIZE, TITLE_COLOR)


func _lamp(font: Font, pos: Vector2, label: String, ready: bool, remaining: float) -> void:
	var color := FRIENDLY_COLOR if ready else WARN_COLOR
	draw_circle(pos + Vector2(4.0, -5.0), 4.5, color)
	var text := "%s  ready" % label if ready else "%s  %.1f s" % [label, remaining]
	draw_string(font, pos + Vector2(14.0, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, 150.0, SMALL_SIZE, TITLE_COLOR)
