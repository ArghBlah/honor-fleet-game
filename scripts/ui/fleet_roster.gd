# Fleet roster: one row per ship with hull and missile counts, with range and contact in the footer.
# Clicking a row selects that ship, so the map icons are never the only way to pick one. Presentation and input only.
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
const DIM := Color(0.4, 0.46, 0.54)
const BAR_TRACK := Color(0.1, 0.15, 0.21)
const SELECT_BG := Color(0.12, 0.2, 0.28, 0.95)

# Each row: {"key", "name", "hull", "hull_max", "mag", "mag_max" (-1 if unknown), "alive", "known", "hostile", "selected"}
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
		var status_text: String = "DESTROYED" if not alive else ("" if known else "UNDETECTED")
		if status_text != "":
			draw_string(font, Vector2(size.x - 12.0 - 150.0, y + 16.0), status_text, HORIZONTAL_ALIGNMENT_RIGHT, 150.0, 12, HOSTILE if not alive else LABEL)

		var hull: float = float(row.get("hull", 0))
		var hull_max: float = maxf(1.0, float(row.get("hull_max", 1)))
		var bar := Rect2(12.0, y + 22.0, 170.0, 6.0)
		draw_rect(bar, BAR_TRACK)
		var hull_text: String = "%d / %d" % [int(hull), int(hull_max)] if known else "? / %d" % int(hull_max)
		if known:
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(hull / hull_max, 0.0, 1.0), bar.size.y)), accent)
		draw_string(font, Vector2(size.x - 12.0 - 150.0, y + 16.0), hull_text, HORIZONTAL_ALIGNMENT_RIGHT, 150.0, 13, TITLE if known else LABEL)
		if int(row.get("mag_max", -1)) > 0:
			draw_string(font, Vector2(12.0, y + 40.0), "missiles %d / %d" % [int(row.get("mag", 0)), int(row.get("mag_max", 0))], HORIZONTAL_ALIGNMENT_LEFT, 170.0, 11, LABEL)
		y += ROW_H

	draw_line(Vector2(0.0, y), Vector2(size.x, y), EDGE, 1.0)
	draw_string(font, Vector2(12.0, y + 18.0), footer, HORIZONTAL_ALIGNMENT_LEFT, size.x - 24.0, 12, LABEL)
