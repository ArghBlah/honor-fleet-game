# Fleet roster: one row per ship with a hull bar, a missile bar and (for friendly ships) a small crew
# stamina mark; range and contact quality in the footer. Clicking a row selects that ship, so the
# map icons are never the only way to pick one. Presentation and input only.
# Any number of rows: the owner sizes the panel. With many ships (compact) each row is one line:
# name, hull bar and status, no missile bar.
class_name FleetRoster
extends Control

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")

signal picked(key: String)
signal picked_with_mods(key: String, toggle_mod: bool, remove_mod: bool, double_click: bool)

const HEADER_H := 26.0
const ROW_H := 44.0
const COMPACT_ROW_H := 22.0
const COMPACT_AFTER := 8          # more rows than this switches to compact rows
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
const GROUP_SEL_BG := Color(0.10, 0.17, 0.24, 0.88)
const GROUP_GOLD := Color(1.0, 0.82, 0.30)
const SIDE_GAP := 6.0             # space between the friendly and enemy groups

# Each row: {"key", "name", "hull", "hull_max", "mag", "mag_max" (-1 if unknown), "alive", "known",
# "hostile", "selected", optional "targeted" (the enemy your orders aim at), "condition" (word shown
# when not operational), "stamina" (-1 if unknown) and "alert_ticks" (2 action stations, 1 high
# alert, 0 at ease), optional "hull_known" (Build 75: false hides the hull bar and percentage of an
# enemy ship that isn't identified yet; default true)}
var rows: Array = []
var footer: String = ""
var compact := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(300.0, HEADER_H + FOOTER_H)


func refresh_cic_theme() -> void:
	queue_redraw()


func set_data(new_rows: Array, new_footer: String) -> void:
	rows = new_rows
	footer = new_footer
	queue_redraw()


func row_height() -> float:
	return COMPACT_ROW_H if compact else ROW_H


# Top of each row, leaving a small gap where the enemy rows start.
func _row_top(index: int) -> float:
	var y := HEADER_H + row_height() * float(index)
	if index > 0 and _first_hostile() >= 0 and index >= _first_hostile():
		y += SIDE_GAP
	return y


func _first_hostile() -> int:
	for i in range(rows.size()):
		if bool(rows[i].get("hostile", false)):
			return i if i > 0 else -1
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mb: InputEventMouseButton = event
		for i in range(rows.size()):
			var top := _row_top(i)
			if mb.position.y >= top and mb.position.y < top + row_height():
				var row: Dictionary = rows[i]
				if bool(row.get("known", true)):
					var key := str(row["key"])
					var toggle_mod: bool = bool(mb.ctrl_pressed) or bool(mb.meta_pressed) or bool(mb.shift_pressed)
					var remove_mod: bool = bool(mb.alt_pressed)
					var dbl: bool = bool(mb.double_click)
					picked_with_mods.emit(key, toggle_mod, remove_mod, dbl)
					picked.emit(key)
				accept_event()
				return


# Hull colour follows how much is left: side colour when healthy, amber under two thirds, red under a third.
func _hull_color(fraction: float, accent: Color) -> Color:
	if fraction <= 1.0 / 3.0:
		return CicThemeType.token("alert")
	if fraction <= 2.0 / 3.0:
		return CicThemeType.token("accent_secondary")
	return accent


func _draw() -> void:
	var font: Font = CicThemeType.regular_font()
	var bold_f: Font = CicThemeType.bold_font()
	var c_bg: Color = CicThemeType.token("bg_panel")
	var c_edge: Color = CicThemeType.token("border_main")
	var c_title: Color = CicThemeType.token("text_main")
	var c_label: Color = CicThemeType.token("text_muted")
	var c_dim: Color = CicThemeType.token("text_dim")
	var c_friendly: Color = CicThemeType.token("accent_primary")
	var c_hostile: Color = CicThemeType.token("alert")
	var c_warn: Color = CicThemeType.token("accent_secondary")
	var c_sel: Color = CicThemeType.token("bg_elevated").lerp(c_friendly, 0.18)
	var c_grp: Color = CicThemeType.token("bg_elevated").lerp(c_warn, 0.12)
	draw_rect(Rect2(Vector2.ZERO, size), c_bg)
	draw_rect(Rect2(Vector2.ZERO, size), c_edge, false, 1.0)
	draw_rect(Rect2(0.0, 0.0, size.x, HEADER_H), Color(c_friendly.r * 0.24, c_friendly.g * 0.24, c_friendly.b * 0.24, 0.34))
	draw_line(Vector2(0.0, HEADER_H), Vector2(size.x, HEADER_H), Color(c_friendly.r, c_friendly.g, c_friendly.b, 0.42), 1.0)
	var friendly_count := 0
	var hostile_count := 0
	for row in rows:
		if bool(row.get("hostile", false)):
			hostile_count += 1
		else:
			friendly_count += 1
	draw_string(bold_f, Vector2(12.0, 18.0), "FLEET   %d vs %d" % [friendly_count, hostile_count], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, c_label)
	var row_h := row_height()
	var y := HEADER_H
	for i in range(rows.size()):
		var row: Dictionary = rows[i]
		y = _row_top(i)
		var accent: Color = c_hostile if bool(row.get("hostile", false)) else c_friendly
		var known: bool = bool(row.get("known", true))
		var alive: bool = bool(row.get("alive", true))
		var in_sel_group: bool = bool(row.get("in_group", false))
		if bool(row.get("selected", false)):
			draw_rect(Rect2(0.0, y, size.x, row_h), c_sel)
		elif in_sel_group:
			draw_rect(Rect2(0.0, y, size.x, row_h), c_grp)
		draw_rect(Rect2(0.0, y, 3.0, row_h), c_warn if (in_sel_group and alive and not bool(row.get("hostile", false))) else (accent if alive else c_dim))
		var gnum := int(row.get("group_num", 0))
		var glead := bool(row.get("is_group_lead", false))
		var g_prefix := ("[%d%s] " % [gnum, "*" if glead else ""]) if (gnum > 0 and alive and not bool(row.get("hostile", false))) else ""
		# The enemy your orders aim at gets a red marker at the left edge.
		if bool(row.get("targeted", false)) and alive:
			draw_colored_polygon(PackedVector2Array([Vector2(4.0, y + 4.0), Vector2(10.0, y + row_h * 0.5), Vector2(4.0, y + row_h - 4.0)]), c_hostile)
		var name_color: Color = c_title if alive else c_dim

		# Status word: only when something is wrong or unknown.
		var condition := str(row.get("condition", ""))
		var status_text := ""
		var status_color := c_label
		if not alive:
			status_text = condition if condition != "" else "DESTROYED"
			status_color = c_hostile
		elif not known:
			status_text = "UNDETECTED"
		elif condition != "" and condition != "OPERATIONAL":
			status_text = condition
			status_color = c_warn

		var hull: float = float(row.get("hull", 0))
		var hull_max: float = maxf(1.0, float(row.get("hull_max", 1)))
		var fraction := clampf(hull / hull_max, 0.0, 1.0)
		var hull_shown: bool = known and bool(row.get("hull_known", true))

		var ship_type := str(row.get("type", "")).strip_edges()
		var type_prefix := (ship_type + " ") if ship_type != "" else ""
		var label_x := 12.0
		if compact:
			# One line: group + hull type tag + ship name, a short hull bar, then status word or stamina mark.
			var cur_x := label_x
			var max_right := 172.0
			if g_prefix != "":
				draw_string(font, Vector2(cur_x, y + 15.0), g_prefix, HORIZONTAL_ALIGNMENT_LEFT, maxf(0.0, max_right - cur_x), 12, c_warn if in_sel_group else c_label)
				cur_x += font.get_string_size(g_prefix, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12).x
			if type_prefix != "" and cur_x < max_right - 16.0:
				var type_col: Color = c_friendly.lerp(c_label, 0.35) if not bool(row.get("hostile", false)) else c_hostile.lerp(c_label, 0.35)
				if not alive:
					type_col = c_dim
				draw_string(font, Vector2(cur_x, y + 15.0), type_prefix, HORIZONTAL_ALIGNMENT_LEFT, maxf(0.0, max_right - cur_x), 11, type_col)
				cur_x += font.get_string_size(type_prefix, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11).x
			draw_string(bold_f, Vector2(cur_x, y + 15.0), str(row.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, maxf(20.0, max_right - cur_x), 12, name_color)
			var small_bar := Rect2(176.0, y + 8.0, 62.0, 5.0)
			draw_rect(small_bar, BAR_TRACK)
			if hull_shown and alive:
				draw_rect(Rect2(small_bar.position, Vector2(small_bar.size.x * fraction, small_bar.size.y)), _hull_color(fraction, accent))
			elif known and alive:
				draw_string(font, Vector2(small_bar.end.x + 4.0, y + 15.0), "?", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, c_label)
			if status_text != "":
				draw_string(font, Vector2(size.x - 10.0 - 56.0, y + 15.0), status_text, HORIZONTAL_ALIGNMENT_RIGHT, 56.0, 10, status_color)
			elif alive:
				_stamina_mark(row, Vector2(size.x - 10.0, y + 8.0), 22.0)
			continue

		var full_x := 14.0
		var full_max_right := 214.0
		if g_prefix != "":
			draw_string(font, Vector2(full_x, y + 16.0), g_prefix, HORIZONTAL_ALIGNMENT_LEFT, maxf(0.0, full_max_right - full_x), 13, c_warn if in_sel_group else c_label)
			full_x += font.get_string_size(g_prefix, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13).x
		if type_prefix != "" and full_x < full_max_right - 20.0:
			var full_type_col: Color = c_friendly.lerp(c_label, 0.35) if not bool(row.get("hostile", false)) else c_hostile.lerp(c_label, 0.35)
			if not alive:
				full_type_col = c_dim
			draw_string(font, Vector2(full_x, y + 16.0), type_prefix, HORIZONTAL_ALIGNMENT_LEFT, maxf(0.0, full_max_right - full_x), 12, full_type_col)
			full_x += font.get_string_size(type_prefix, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12).x
		draw_string(bold_f, Vector2(full_x, y + 16.0), str(row.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, maxf(24.0, full_max_right - full_x), 14, name_color)
		if status_text != "":
			draw_string(font, Vector2(size.x - 12.0 - 150.0, y + 16.0), status_text, HORIZONTAL_ALIGNMENT_RIGHT, 150.0, 11, status_color)
		elif alive:
			_stamina_mark(row, Vector2(size.x - 12.0, y + 11.0), 34.0)

		# Hull bar, with the number at its end.
		var bar := Rect2(14.0, y + 23.0, 198.0, 6.0)
		draw_rect(bar, BAR_TRACK)
		if hull_shown and alive:
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * fraction, bar.size.y)), _hull_color(fraction, accent))
		var hull_text: String = "%d%%" % roundi(fraction * 100.0) if hull_shown else "?"
		draw_string(font, Vector2(bar.end.x + 8.0, y + 30.0), hull_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, c_title if hull_shown else c_label)

		# Missile bar underneath, thinner, only when the magazine is known.
		if int(row.get("mag_max", -1)) > 0 and alive:
			var mag_fraction := clampf(float(row.get("mag", 0)) / float(row["mag_max"]), 0.0, 1.0)
			var mag_bar := Rect2(14.0, y + 33.0, 198.0, 3.0)
			draw_rect(mag_bar, BAR_TRACK)
			draw_rect(Rect2(mag_bar.position, Vector2(mag_bar.size.x * mag_fraction, mag_bar.size.y)), MISSILE_BAR)
			draw_string(font, Vector2(mag_bar.end.x + 8.0, y + 40.0), "%d msl" % int(row.get("mag", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, c_label)

	var footer_y := (_row_top(rows.size() - 1) + row_h) if not rows.is_empty() else HEADER_H
	draw_line(Vector2(0.0, footer_y), Vector2(size.x, footer_y), c_edge, 1.0)
	draw_string(font, Vector2(12.0, footer_y + 18.0), footer, HORIZONTAL_ALIGNMENT_LEFT, size.x - 24.0, 12, c_label)


# Crew stamina for friendly rows: a short bar and alert ticks, ending at right_edge.
func _stamina_mark(row: Dictionary, right_edge: Vector2, width: float) -> void:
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
	var origin := right_edge - Vector2(width + tick_space + 2.0, 0.0)
	draw_rect(Rect2(origin, Vector2(width, 4.0)), BAR_TRACK)
	draw_rect(Rect2(origin, Vector2(maxf(1.0, width * stamina / 100.0), 4.0)), color)
	for t in range(ticks):
		draw_rect(Rect2(origin + Vector2(width + 3.0 + 5.0 * t, -2.0), Vector2(2.0, 8.0)), color)
