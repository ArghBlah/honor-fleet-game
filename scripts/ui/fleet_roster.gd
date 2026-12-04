# Fleet roster: one row per ship with a hull bar, a missile bar and (for friendly ships) a small crew
# stamina mark; range and contact quality in the footer. Clicking a row selects that ship, so the
# map icons are never the only way to pick one. Presentation and input only.
class_name FleetRoster
extends Control

signal picked(key: String)

const HEADER_H := 26.0
const ROW_H := 44.0
const FOOTER_H := 26.0
const BG := Color(0.05, 0.08, 0.12, 0.92)
const EDGE := Color(0.3, 0.55, 0.7, 0.8)
const TITLE := Color(0.94, 0.93, 0.88)
const LABEL := Color(0.62, 0.72, 0.8)
const FRIENDLY := Color(0.35, 0.9, 1.0)
const HOSTILE := Color(1.0, 0.35, 0.3)
const WARN := Color(1.0, 0.72, 0.2)
const DIM := Color(0.4, 0.46, 0.54)
const BAR_TRACK := Color(0.1, 0.15, 0.21)
const MISSILE_BAR := Color(0.85, 0.85, 0.55)
const SELECT_BG := Color(0.12, 0.2, 0.28, 0.95)

# Each row: {"key", "name", "hull", "hull_max", "mag", "mag_max" (-1 if unknown), "alive", "known",
# "hostile", "selected", optional "condition" (word shown when not operational), "stamina" (-1 if
# unknown) and "alert_ticks" (2 action stations, 1 high alert, 0 at ease)}
var rows: Array = []
var footer: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(300.0, HEADER_H + ROW_H * 3.0 + FOOTER_H)


func set_data(new_rows: Array, new_footer: String) -> void:
	rows = new_rows
	footer = new_footer
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if event.position.y < HEADER_H:
			return
		var index: int = int((event.position.y - HEADER_H) / ROW_H)
		if index >= 0 and index < rows.size():
			var row: Dictionary = rows[index]
			if bool(row.get("known", true)):
				picked.emit(str(row["key"]))
			accept_event()


# Hull colour follows how much is left: side colour when healthy, amber under two thirds, red under a third.
func _hull_color(fraction: float, accent: Color) -> Color:
	if fraction <= 1.0 / 3.0:
		return HOSTILE
	if fraction <= 2.0 / 3.0:
		return WARN
	return accent


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	draw_rect(Rect2(Vector2.ZERO, size), EDGE, false, 1.5)
	draw_string(font, Vector2(12.0, 18.0), "FLEET", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, LABEL)
	var y: float = HEADER_H
	for i in range(rows.size()):
		var row: Dictionary = rows[i]
		var accent: Color = HOSTILE if bool(row.get("hostile", false)) else FRIENDLY
		var known: bool = bool(row.get("known", true))
		var alive: bool = bool(row.get("alive", true))
		if bool(row.get("selected", false)):
			draw_rect(Rect2(0.0, y, size.x, ROW_H), SELECT_BG)
		draw_rect(Rect2(0.0, y, 3.0, ROW_H), accent if alive else DIM)
		var name_color: Color = TITLE if alive else DIM
		draw_string(font, Vector2(12.0, y + 16.0), str(row.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, 150.0, 15, name_color)

		# Right side of the name line: a word only when something is wrong or unknown.
		var condition := str(row.get("condition", ""))
		var status_text := ""
		var status_color := LABEL
		if not alive:
			status_text = condition if condition != "" else "DESTROYED"
			status_color = HOSTILE
		elif not known:
			status_text = "UNDETECTED"
		elif condition != "" and condition != "OPERATIONAL":
			status_text = condition
			status_color = WARN
		if status_text != "":
			draw_string(font, Vector2(size.x - 12.0 - 150.0, y + 16.0), status_text, HORIZONTAL_ALIGNMENT_RIGHT, 150.0, 11, status_color)
		elif alive:
			_stamina_mark(font, row, Vector2(size.x - 12.0, y + 11.0))

		# Hull bar, with the number at its end.
		var hull: float = float(row.get("hull", 0))
		var hull_max: float = maxf(1.0, float(row.get("hull_max", 1)))
		var fraction := clampf(hull / hull_max, 0.0, 1.0)
		var bar := Rect2(12.0, y + 23.0, 200.0, 6.0)
		draw_rect(bar, BAR_TRACK)
		if known and alive:
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * fraction, bar.size.y)), _hull_color(fraction, accent))
		var hull_text: String = "%d%%" % roundi(fraction * 100.0) if known else "?"
		draw_string(font, Vector2(bar.end.x + 8.0, y + 30.0), hull_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, TITLE if known else LABEL)

		# Missile bar underneath, thinner, only when the magazine is known.
		if int(row.get("mag_max", -1)) > 0 and alive:
			var mag_fraction := clampf(float(row.get("mag", 0)) / float(row["mag_max"]), 0.0, 1.0)
			var mag_bar := Rect2(12.0, y + 33.0, 200.0, 3.0)
			draw_rect(mag_bar, BAR_TRACK)
			draw_rect(Rect2(mag_bar.position, Vector2(mag_bar.size.x * mag_fraction, mag_bar.size.y)), MISSILE_BAR)
			draw_string(font, Vector2(mag_bar.end.x + 8.0, y + 40.0), "%d msl" % int(row.get("mag", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, LABEL)
		y += ROW_H

	draw_line(Vector2(0.0, y), Vector2(size.x, y), EDGE, 1.0)
	draw_string(font, Vector2(12.0, y + 18.0), footer, HORIZONTAL_ALIGNMENT_LEFT, size.x - 24.0, 12, LABEL)


# Crew stamina for friendly rows: a short bar and alert ticks, ending at right_edge.
func _stamina_mark(_font: Font, row: Dictionary, right_edge: Vector2) -> void:
	var stamina := float(row.get("stamina", -1.0))
	if stamina < 0.0:
		return
	var color := FRIENDLY
	if stamina <= 0.0:
		color = HOSTILE
	elif stamina < 25.0:
		color = WARN
	var ticks := int(row.get("alert_ticks", 0))
	var tick_space := 5.0 * float(ticks)
	var width := 34.0
	var origin := right_edge - Vector2(width + tick_space + 2.0, 0.0)
	draw_rect(Rect2(origin, Vector2(width, 4.0)), BAR_TRACK)
	draw_rect(Rect2(origin, Vector2(maxf(1.0, width * stamina / 100.0), 4.0)), color)
	for t in range(ticks):
		draw_rect(Rect2(origin + Vector2(width + 3.0 + 5.0 * t, -2.0), Vector2(2.0, 8.0)), color)
