# Context card for a selected ship. Presentation only: it draws a data snapshot and changes no game state.
# Hull, magazines, tubes, and point defence are shown as visuals, with the numbers beside them.
# Status is a row of small coloured chips (wedge, sidewalls, structure, coasting...), and a CREW
# section shows alert level and stamina, one pip per officer coloured by grade, and the ship's traits.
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
const GOOD_COLOR := Color(0.5, 1.0, 0.6)
const ELITE_COLOR := Color(1.0, 0.84, 0.35)
const DIM_COLOR := Color(0.4, 0.46, 0.54)
const BAR_TRACK := Color(0.1, 0.15, 0.21)
const HEADER_SIZE := 20
const SMALL_SIZE := 13
const CHIP_SIZE := 11
const CHIP_H := 18.0
const CARD_H := 592.0
const BOARDING_H := 92.0
const SHIP_TRAIT_COL := Color(0.42, 0.84, 1.0)
const BAD_TRAIT_COL := Color(1.0, 0.52, 0.32)

# Chip kinds -> colours. "info" for neutral state, "good", "warn", "gold" and "bad" for status cues.
const CHIP_COLORS := {"info": Color(0.35, 0.9, 1.0), "good": Color(0.5, 1.0, 0.6), "warn": Color(1.0, 0.72, 0.2), "gold": Color(1.0, 0.88, 0.30), "bad": Color(1.0, 0.35, 0.3)}
const GRADE_COLORS := {"POOR": Color(1.0, 0.45, 0.38), "AVG": Color(0.62, 0.68, 0.76), "VETERAN": Color(0.5, 1.0, 0.6), "ELITE": Color(1.0, 0.84, 0.35)}

var data: Dictionary = {}
var hull_meter: Control
var magazine_meter: Control
var cm_meter: Control
var tube_grid: Control
var pd_grid: Control
var _pd_extra_h: float = 0.0
var _pod_extra_h: float = 0.0
var _tooltips: Array = []          # Build 97: [{"rect": Rect2, "text": String}] hit regions for hover tooltips


func _init() -> void:
	# Build 97: PASS lets Godot deliver native hover tooltips for CO, station pips, and trait chips.
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true
	custom_minimum_size = Vector2(340.0, CARD_H)


func _get_tooltip(at_position: Vector2) -> String:
	for item in _tooltips:
		if (item["rect"] as Rect2).has_point(at_position):
			return str(item["text"])
	return ""


func _ready() -> void:
	hull_meter = _meter(Vector2(12.0, 84.0), Vector2(316.0, 40.0))
	magazine_meter = _meter(Vector2(12.0, 132.0), Vector2(316.0, 40.0))
	cm_meter = _meter(Vector2(12.0, 180.0), Vector2(316.0, 40.0))
	tube_grid = TubeGridType.new()
	tube_grid.position = Vector2(12.0, 248.0)
	tube_grid.size = Vector2(316.0, 96.0)
	tube_grid.clip_contents = true
	add_child(tube_grid)
	pd_grid = TubeGridType.new()
	pd_grid.position = Vector2(12.0, 372.0)
	pd_grid.size = Vector2(316.0, 36.0)
	pd_grid.max_cell_height = 36.0
	pd_grid.clip_contents = true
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
	var pods_max_n: int = int(data.get("pods_max", 0))
	_pod_extra_h = 34.0 if pods_max_n > 0 else 0.0
	tube_grid.position = Vector2(12.0, 248.0 + _pod_extra_h)
	tube_grid.cells = data.get("tubes", [])
	tube_grid.columns = 7
	var pd_arr: Array = data.get("pd", [])
	pd_grid.cells = pd_arr
	var pd_cols: int = mini(16, maxi(1, pd_arr.size()))
	pd_grid.columns = pd_cols
	var pd_rows: int = maxi(1, ceili(float(pd_arr.size()) / float(pd_cols))) if not pd_arr.is_empty() else 1
	var pd_h: float = 36.0 if pd_rows <= 1 else (52.0 if pd_rows == 2 else float(pd_rows) * 24.0)
	_pd_extra_h = maxf(0.0, pd_h - 36.0)
	pd_grid.position = Vector2(12.0, 372.0 + _pod_extra_h)
	pd_grid.size = Vector2(316.0, pd_h)
	pd_grid.max_cell_height = 36.0 if pd_rows <= 1 else (26.0 if pd_rows == 2 else 24.0)
	# Build 76: an enemy ship not yet identified shows only what its class tells you.
	var intel := str(data.get("intel", "full"))
	if intel != "full":
		hull_meter.value = hull_meter.max_value if intel == "class" else 0.0
		hull_meter.value_text = "? / %d   damage unknown" % int(data.get("hull_max", 0)) if intel == "class" else "unknown"
		magazine_meter.value = 0.0
		magazine_meter.value_text = "unknown"
		cm_meter.value = 0.0
		cm_meter.value_text = "unknown"
	# Build 94/117/119: extend card height cleanly when multi-row PD, pod bay bar, or boarding info is shown,
	# leaving room for a known CO row even when full crew stations are still unknown.
	var binfo: Dictionary = data.get("boarding", {})
	var crew_dict: Dictionary = data.get("crew", {})
	var crew_known := bool(crew_dict.get("known", true))
	var co_d: Dictionary = crew_dict.get("co", {})
	var co_known := not co_d.is_empty() and bool(co_d.get("known", false))
	var want_h: float = CARD_H + _pod_extra_h + _pd_extra_h
	if not binfo.is_empty():
		var b_top: float = (584.0 if crew_known else (512.0 if co_known else 492.0)) + _pod_extra_h + _pd_extra_h
		want_h = b_top + BOARDING_H
	custom_minimum_size = Vector2(340.0, want_h)
	# Children only redraw when asked. Guard with CanvasItem because Godot 4 attaches tooltip PopupPanels (Window) as children.
	for child in get_children():
		if child is CanvasItem:
			(child as CanvasItem).queue_redraw()
	queue_redraw()


func _percent(current, maximum) -> int:
	return roundi(100.0 * float(current) / maxf(1.0, float(maximum)))


func _draw() -> void:
	_tooltips = []
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), CARD_BG)
	draw_rect(Rect2(Vector2.ZERO, size), EDGE, false, 1.5)
	draw_rect(Rect2(0.0, 0.0, size.x, 56.0), Color(1.0, 1.0, 1.0, 0.035))  # glass sheen
	if data.is_empty():
		return
	var side_color := FRIENDLY_COLOR if str(data.get("side", "friendly")) == "friendly" else HOSTILE_COLOR
	draw_rect(Rect2(0.0, 0.0, 4.0, size.y), side_color)
	draw_string(font, Vector2(16.0, 28.0), str(data.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, size.x - 150.0, HEADER_SIZE, TITLE_COLOR)
	_condition(font, str(data.get("condition", "OPERATIONAL")), side_color)
	draw_string(font, Vector2(16.0, 46.0), str(data.get("navy_type", "")), HORIZONTAL_ALIGNMENT_LEFT, size.x - 150.0, SMALL_SIZE, LABEL_COLOR)
	var groups_text: String = str(data.get("groups", ""))
	if groups_text != "":
		_right(font, size.x - 12.0, 46.0, "GROUP " + groups_text, 130.0, SMALL_SIZE, FRIENDLY_COLOR)
	var base_chips: Array = data.get("chips", [])
	var draw_chips: Array = []
	var has_q_chip := false
	for ch_item in base_chips:
		if typeof(ch_item) == TYPE_DICTIONARY:
			var ctxt := str((ch_item as Dictionary).get("text", ""))
			if ctxt.begins_with("Q-SHIP") or ctxt.begins_with("UNMASKED"):
				has_q_chip = true
	if not has_q_chip and bool(data.get("alive", true)):
		if bool(data.get("q_disguised", false)):
			draw_chips.append({"text": "Q-SHIP DISGUISED", "kind": "warn", "tooltip": "Operating under merchant transponder. Unmask or open fire to unleash Surprise Alpha-Strike (-2 MQL, +25% damage)!"})
		elif int(data.get("q_alpha_cycles", 0)) > 0:
			draw_chips.append({"text": "UNMASKED — ALPHA STRIKE!", "kind": "gold", "tooltip": "Surprise Alpha-Strike active this cycle: -2 MQL accuracy bonus & +25% close-range beam/missile damage!"})
	draw_chips.append_array(base_chips)
	_chips(font, draw_chips, Vector2(14.0, 58.0), size.x - 26.0)
	var intel := str(data.get("intel", "full"))
	if int(data.get("pods_max", 0)) > 0:
		_draw_pod_bar(font, intel, 224.0)
	var div_y: float = 420.0 + _pod_extra_h + _pd_extra_h
	var lamp_y: float = 442.0 + _pod_extra_h + _pd_extra_h
	var crew_y: float = 458.0 + _pod_extra_h + _pd_extra_h
	if intel == "full":
		_section(font, 226.0 + _pod_extra_h, 238.0 + _pod_extra_h, "LAUNCHERS", "ready %d / %d" % [int(data.get("ready_launchers", 0)), int(data.get("total_launchers", 0))])
		_section(font, 354.0 + _pod_extra_h, 362.0 + _pod_extra_h, "POINT DEFENSE", "ready %d / %d" % [int(data.get("ready_pd", 0)), int(data.get("total_pd", 0))])
		draw_line(Vector2(12.0, div_y), Vector2(size.x - 12.0, div_y), DIVIDER, 1.0)
		_lamp(font, Vector2(16.0, lamp_y), "ECM", bool(data.get("ecm_ready", true)), float(data.get("ecm_remaining", 0.0)))
		_lamp(font, Vector2(170.0, lamp_y), "CM LAUNCHERS", float(data.get("cm_remaining", 0.0)) <= 0.0, float(data.get("cm_remaining", 0.0)))
	else:
		# Build 76: not identified yet. Classified: the class's counts; otherwise nothing.
		var tubes_text: String = "class: %d tubes" % int(data.get("class_tubes", 0)) if intel == "class" else "unknown"
		var pd_text: String = "class: %d stations" % int(data.get("class_pd", 0)) if intel == "class" else "unknown"
		_section(font, 226.0 + _pod_extra_h, 238.0 + _pod_extra_h, "LAUNCHERS", tubes_text)
		draw_string(font, Vector2(14.0, 270.0 + _pod_extra_h), "Readiness unknown until identified", HORIZONTAL_ALIGNMENT_LEFT, -1.0, CHIP_SIZE, DIM_COLOR)
		_section(font, 354.0 + _pod_extra_h, 362.0 + _pod_extra_h, "POINT DEFENSE", pd_text)
		draw_line(Vector2(12.0, div_y), Vector2(size.x - 12.0, div_y), DIVIDER, 1.0)
		draw_string(font, Vector2(16.0, lamp_y), "ECM and CM launchers unknown", HORIZONTAL_ALIGNMENT_LEFT, -1.0, SMALL_SIZE, DIM_COLOR)
	var crew_dict: Dictionary = data.get("crew", {})
	_crew(font, crew_dict, crew_y)
	var binfo: Dictionary = data.get("boarding", {})
	if not binfo.is_empty():
		var co_d: Dictionary = crew_dict.get("co", {})
		var co_known := not co_d.is_empty() and bool(co_d.get("known", false))
		var b_top: float = (584.0 if bool(crew_dict.get("known", true)) else (512.0 if co_known else 492.0)) + _pod_extra_h + _pd_extra_h
		_boarding(font, binfo, b_top)


# Top-right: a coloured dot and one word. Green-blue when fighting fit, amber when disabled, red when gone.
func _condition(font: Font, condition: String, side_color: Color) -> void:
	var color := side_color
	if condition in ["DISABLED", "STRUCK COLORS"]:
		color = WARN_COLOR
	elif condition == "CAPTURED":
		var cap_by := str((data.get("boarding", {}) as Dictionary).get("captured_by", ""))
		color = GOOD_COLOR if cap_by == "friendly" else HOSTILE_COLOR
	elif condition in ["DESTROYED", "EXPLODED"]:
		color = HOSTILE_COLOR
	var width := font.get_string_size(condition, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SMALL_SIZE).x
	var x := size.x - 12.0 - width
	draw_circle(Vector2(x - 9.0, 23.0), 4.0, color)
	draw_string(font, Vector2(x, 28.0), condition, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SMALL_SIZE, color)


# A wrapping row of rounded chips. Each chip: {"text", "kind", optional "tooltip"}.
func _chips(font: Font, chips: Array, origin: Vector2, max_width: float) -> void:
	var x := origin.x
	var y := origin.y
	for chip in chips:
		var text := str(chip.get("text", ""))
		var color: Color = CHIP_COLORS.get(str(chip.get("kind", "info")), FRIENDLY_COLOR)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, CHIP_SIZE).x + 12.0
		if x + w > origin.x + max_width and x > origin.x:
			x = origin.x
			y += CHIP_H + 3.0
			if y > origin.y + CHIP_H + 3.0:
				return  # two rows at most; the rest would run into the next section
		var rect := Rect2(x, y, w, CHIP_H)
		draw_rect(rect, Color(color.r, color.g, color.b, 0.16))
		draw_rect(rect, Color(color.r, color.g, color.b, 0.7), false, 1.0)
		draw_string(font, Vector2(x + 6.0, y + 13.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, CHIP_SIZE, color)
		var tip := str(chip.get("tooltip", ""))
		if tip != "":
			_tooltips.append({"rect": rect, "text": tip})
		x += w + 4.0


# Build 97 CREW section: alert & stamina, Commanding Officer (Character) line with tooltip,
# 6 station pips (with Officer trait dot & casualty badges + hover tooltips), and Crew/Ship trait chips.
func _crew(font: Font, crew: Dictionary, top: float) -> void:
	draw_line(Vector2(12.0, top), Vector2(size.x - 12.0, top), DIVIDER, 1.0)
	draw_string(font, Vector2(12.0, top + 18.0), "CREW", HORIZONTAL_ALIGNMENT_LEFT, -1.0, SMALL_SIZE, LABEL_COLOR)
	if crew.is_empty() or not bool(crew.get("known", true)):
		var co_unknown: Dictionary = crew.get("co", {})
		if not co_unknown.is_empty() and bool(co_unknown.get("known", false)):
			_right(font, size.x - 12.0, top + 18.0, "CO known · stations unknown", 210.0, CHIP_SIZE, ELITE_COLOR)
			var co_u_line := "CO: %s · %s" % [str(co_unknown.get("label", "")), str(co_unknown.get("personality", ""))]
			draw_string(font, Vector2(14.0, top + 36.0), co_u_line, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28.0, CHIP_SIZE, ELITE_COLOR)
			var co_u_tip := str(co_unknown.get("tooltip", ""))
			if co_u_tip != "":
				_tooltips.append({"rect": Rect2(12.0, top + 22.0, size.x - 24.0, 20.0), "text": co_u_tip})
		else:
			_right(font, size.x - 12.0, top + 18.0, "unknown", 160.0, SMALL_SIZE, DIM_COLOR)
		return
	# Alert and stamina.
	var stamina := clampf(float(crew.get("stamina", 100.0)), 0.0, 100.0)
	var bar_color := FRIENDLY_COLOR
	if stamina <= 0.0:
		bar_color = HOSTILE_COLOR
	elif stamina < 25.0:
		bar_color = WARN_COLOR
	var alert_text := "%s  %d%%" % [str(crew.get("alert", "")), roundi(stamina)]
	if bool(crew.get("worn", false)):
		alert_text += "  WORN OUT"
	_right(font, size.x - 12.0, top + 18.0, alert_text, 200.0, SMALL_SIZE, bar_color)
	var bar := Rect2(60.0, top + 10.0, 90.0, 7.0)
	draw_rect(bar, BAR_TRACK)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * stamina / 100.0, bar.size.y)), bar_color)
	# Character / Commanding Officer row (gold accent; hover for personality + rare perks/drawbacks).
	var co: Dictionary = crew.get("co", {})
	var co_y := top + 36.0
	if not co.is_empty():
		var is_rare := bool(co.get("rare", false))
		var co_cas := str(co.get("casualty", ""))
		var prefix := "* " if is_rare else ""
		var co_col := HOSTILE_COLOR if co_cas != "" else (ELITE_COLOR if is_rare else TITLE_COLOR)
		var co_text := "%sCO: %s · %s" % [prefix, str(co.get("label", "")), str(co.get("personality", ""))]
		if co_cas != "":
			co_text += " (%s)" % co_cas.to_upper()
		draw_string(font, Vector2(14.0, co_y), co_text, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28.0, CHIP_SIZE, co_col)
		var co_tip := str(co.get("tooltip", ""))
		if co_tip != "":
			_tooltips.append({"rect": Rect2(12.0, top + 22.0, size.x - 24.0, 20.0), "text": co_tip})
	# Officer station pips (with Officer trait dot badge + casualty marker + hover tooltip).
	var officers: Array = crew.get("officers", [])
	var pip_x := 14.0
	var pip_step := (size.x - 28.0) / maxf(1.0, float(officers.size()))
	var pip_top := top + 46.0
	for officer in officers:
		var grade := str(officer.get("grade", "AVG"))
		var color: Color = GRADE_COLORS.get(grade, GRADE_COLORS["AVG"])
		var centre := pip_x + pip_step / 2.0
		var pip := Rect2(centre - 14.0, pip_top, 28.0, 10.0)
		draw_rect(pip, Color(color.r, color.g, color.b, 0.85))
		var cas := str(officer.get("casualty", ""))
		if cas != "":
			draw_line(pip.position, pip.end, HOSTILE_COLOR, 2.0)
			draw_rect(pip, HOSTILE_COLOR, false, 1.0)
		var has_good_t := bool(officer.get("has_good_trait", false))
		var has_bad_t := bool(officer.get("has_bad_trait", false))
		if has_good_t:
			draw_circle(Vector2(pip.end.x + 2.0, pip.position.y + 1.0), 3.0, ELITE_COLOR)
		elif has_bad_t:
			draw_circle(Vector2(pip.end.x + 2.0, pip.position.y + 1.0), 3.0, HOSTILE_COLOR)
		var mark := str({"POOR": "-", "VETERAN": "+", "ELITE": "++"}.get(grade, ""))
		var role_text := str(officer.get("role", "")) + mark
		var tw := font.get_string_size(role_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, CHIP_SIZE).x
		draw_string(font, Vector2(centre - tw / 2.0, pip_top + 23.0), role_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, CHIP_SIZE, HOSTILE_COLOR if cas != "" else color)
		var otip := str(officer.get("tooltip", ""))
		if otip != "":
			_tooltips.append({"rect": Rect2(pip_x, pip_top - 4.0, pip_step, 34.0), "text": otip})
		pip_x += pip_step
	# Crew (C·) and Ship Hull (H·) traits as distinct tagged chips with full hover tooltips.
	var trait_chips: Array = []
	for t in crew.get("traits", []):
		var scope := str(t.get("scope", "crew"))
		var good := bool(t.get("good", true))
		var tag_prefix := "H· " if scope == "ship" else "C· "
		var chip_kind := ("info" if good else "warn") if scope == "ship" else ("good" if good else "warn")
		trait_chips.append({"text": tag_prefix + str(t.get("name", "")), "kind": chip_kind, "tooltip": str(t.get("tooltip", ""))})
	if trait_chips.is_empty():
		draw_string(font, Vector2(14.0, top + 96.0), "no crew or hull traits yet  (hover stations for details)", HORIZONTAL_ALIGNMENT_LEFT, -1.0, CHIP_SIZE, DIM_COLOR)
	else:
		_chips(font, trait_chips, Vector2(14.0, top + 82.0), size.x - 26.0)


# Draws text ending at right_edge. Right alignment needs an explicit width; with -1 it just starts at the anchor.
func _right(font: Font, right_edge: float, y: float, text: String, width: float, font_size: int, color: Color) -> void:
	draw_string(font, Vector2(right_edge - width, y), text, HORIZONTAL_ALIGNMENT_RIGHT, width, font_size, color)


func _section(font: Font, divider_y: float, title_y: float, title: String, detail: String) -> void:
	draw_line(Vector2(12.0, divider_y), Vector2(size.x - 12.0, divider_y), DIVIDER, 1.0)
	draw_string(font, Vector2(12.0, title_y), title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SMALL_SIZE, LABEL_COLOR)
	_right(font, size.x - 12.0, title_y, detail, 160.0, SMALL_SIZE, TITLE_COLOR)


func _draw_pod_bar(font: Font, intel: String, top: float) -> void:
	var pmax: int = maxi(1, int(data.get("pods_max", 0)))
	var pleft: int = clampi(int(data.get("pods_left", 0)), 0, pmax)
	var rrate: int = maxi(0, int(data.get("pod_roll_rate", 0)))
	var rmax: int = maxi(rrate, int(data.get("pod_roll_rate_max", rrate)))
	var pill := Rect2(12.0, top, size.x - 24.0, 26.0)
	var frac: float = clampf(float(pleft) / float(pmax), 0.0, 1.0) if intel == "full" else 0.0
	var bar_col: Color = FRIENDLY_COLOR if (rrate > 0 and frac > 0.2) else (WARN_COLOR if pleft > 0 else HOSTILE_COLOR)
	draw_rect(pill, Color(0.05, 0.14, 0.20, 0.88))
	if frac > 0.0:
		draw_rect(Rect2(pill.position.x + 1.0, pill.position.y + 1.0, (pill.size.x - 2.0) * frac, pill.size.y - 2.0), Color(bar_col.r, bar_col.g, bar_col.b, 0.22))
	draw_rect(pill, Color(bar_col.r, bar_col.g, bar_col.b, 0.78), false, 1.2)
	var text_str: String
	if intel == "full":
		text_str = "PODS: %d / %d  (roll %d/cyc)" % [pleft, pmax, rrate]
	elif intel == "class":
		text_str = "PODS: class %d  (roll %d/cyc)" % [pmax, rmax]
	else:
		text_str = "PODS: unknown"
	draw_string(font, Vector2(pill.position.x + 8.0, pill.position.y + 18.0), text_str, HORIZONTAL_ALIGNMENT_LEFT, pill.size.x - 16.0, SMALL_SIZE, bar_col if intel == "full" else DIM_COLOR)
	var dmg_n: int = int(data.get("pod_bays_damaged", 0))
	var tip: String = "Missile Pods: %d / %d remaining (10 missiles/pod).\nRoll rate: %d / %d pods per cycle%s." % [
		pleft, pmax, rrate, rmax, (" (%d pod bay%s damaged)" % [dmg_n, "" if dmg_n == 1 else "s"]) if dmg_n > 0 else ""
	]
	_tooltips.append({"rect": pill, "text": tip})


func _lamp(font: Font, pos: Vector2, label: String, is_ready: bool, remaining: float) -> void:
	var color := FRIENDLY_COLOR if is_ready else WARN_COLOR
	draw_circle(pos + Vector2(4.0, -5.0), 4.5, color)
	var text := "%s  ready" % label if is_ready else "%s  %.1f s" % [label, remaining]
	draw_string(font, pos + Vector2(14.0, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, 150.0, SMALL_SIZE, TITLE_COLOR)

# Build 94: BOARDING section — shows active boarding progress (control bar, Marines vs defenders,
# bridge status, bonus, next round timer), inbound craft, or prize crew vs holdouts on captured ships.
func _boarding(font: Font, binfo: Dictionary, top: float) -> void:
	draw_line(Vector2(12.0, top), Vector2(size.x - 12.0, top), DIVIDER, 1.0)
	draw_string(font, Vector2(12.0, top + 18.0), "BOARDING", HORIZONTAL_ALIGNMENT_LEFT, -1.0, SMALL_SIZE, LABEL_COLOR)
	var mode := str(binfo.get("mode", ""))
	var bside := str(binfo.get("side", "friendly"))
	var bar_col := GOOD_COLOR if bside == "friendly" else HOSTILE_COLOR
	if mode == "active":
		var pct := clampf(float(binfo.get("control", 0.0)), 0.0, 100.0)
		var who := "YOUR MARINES" if bside == "friendly" else "ENEMY BOARDERS"
		var bridge_tag := "  BRIDGE" if pct >= 50.0 else ""
		_right(font, size.x - 12.0, top + 18.0, "%s  %d%%%s" % [who, roundi(pct), bridge_tag], 220.0, SMALL_SIZE, bar_col)
		var track := Rect2(14.0, top + 27.0, size.x - 28.0, 9.0)
		draw_rect(track, BAR_TRACK)
		draw_rect(Rect2(track.position, Vector2(track.size.x * pct / 100.0, track.size.y)), bar_col)
		# 50% bridge-control tick
		var mid_x := track.position.x + track.size.x * 0.5
		draw_line(Vector2(mid_x, track.position.y - 2.0), Vector2(mid_x, track.position.y + track.size.y + 2.0), TITLE_COLOR, 1.0)
		var inbound_n := int(binfo.get("inbound_craft", 0))
		var inbound_txt := "   (+%d craft en route)" % inbound_n if inbound_n > 0 else ""
		var counts_txt := "Marines: %d   Defenders: ~%d%s" % [int(binfo.get("marines", 0)), int(binfo.get("defenders", 0)), inbound_txt]
		draw_string(font, Vector2(14.0, top + 52.0), counts_txt, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28.0, SMALL_SIZE, TITLE_COLOR)
		var bonus_txt := str(binfo.get("bonus", ""))
		var next_s := int(ceil(maxf(0.0, float(binfo.get("next_s", 0.0)))))
		var sub_parts := PackedStringArray()
		if bonus_txt != "":
			sub_parts.append("Bonus: %s" % bonus_txt)
		sub_parts.append("Next round in %ds" % next_s)
		if pct >= 50.0:
			sub_parts.append("Bridge held")
		draw_string(font, Vector2(14.0, top + 72.0), "   ·   ".join(sub_parts), HORIZONTAL_ALIGNMENT_LEFT, size.x - 28.0, CHIP_SIZE, LABEL_COLOR)
	elif mode == "captured":
		var cap_by := str(binfo.get("captured_by", "friendly"))
		var cap_col := GOOD_COLOR if cap_by == "friendly" else HOSTILE_COLOR
		_right(font, size.x - 12.0, top + 18.0, "YOUR PRIZE" if cap_by == "friendly" else "ENEMY PRIZE", 200.0, SMALL_SIZE, cap_col)
		var track := Rect2(14.0, top + 27.0, size.x - 28.0, 9.0)
		draw_rect(track, cap_col)
		var holdouts := int(binfo.get("holdouts", 0))
		var hold_txt := "Holdouts: ~%d" % holdouts if holdouts > 0 else "No holdouts"
		var counts_txt := "Prize crew: %d Marines   %s" % [int(binfo.get("prize_crew", 0)), hold_txt]
		draw_string(font, Vector2(14.0, top + 52.0), counts_txt, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28.0, SMALL_SIZE, TITLE_COLOR)
		var watch_s := int(ceil(maxf(0.0, float(binfo.get("holdout_left", 0.0)))))
		var sub_txt := "Holdout watch: %ds remaining" % watch_s if (watch_s > 0 and holdouts > 0) else "Ship secured"
		draw_string(font, Vector2(14.0, top + 72.0), sub_txt, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28.0, CHIP_SIZE, LABEL_COLOR)
	elif mode == "inbound":
		var inbound_n := int(binfo.get("inbound_craft", 0))
		var inbound_m := int(binfo.get("inbound_marines", 0))
		var eta_s := int(ceil(maxf(0.0, float(binfo.get("inbound_eta", 0.0)))))
		var who_in := "FRIENDLY CRAFT" if bside == "friendly" else "ENEMY CRAFT"
		_right(font, size.x - 12.0, top + 18.0, "%s  %d EN ROUTE" % [who_in, inbound_n], 220.0, SMALL_SIZE, bar_col)
		draw_string(font, Vector2(14.0, top + 46.0), "%d boarding craft (%d Marines) approaching" % [inbound_n, inbound_m], HORIZONTAL_ALIGNMENT_LEFT, size.x - 28.0, SMALL_SIZE, TITLE_COLOR)
		draw_string(font, Vector2(14.0, top + 66.0), "Closest craft arrives in ~%ds" % eta_s, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28.0, CHIP_SIZE, LABEL_COLOR)

