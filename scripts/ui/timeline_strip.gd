# Timing strip for the planning cycle: named Early, Middle, and Late bands, queued orders as markers, and a playhead.
# Click or drag to set the planned time. The scene owns the time and the queue; this control only draws and reports clicks.
# Markers are shaped and coloured by kind (salvo diamond, countermissile square, maneuver triangle), underlined in
# the colour of the ship that gives the order, and stacked in up to MAX_ROWS rows so a fleet's orders don't overlap.
# Orders for the selected ship are bright; the rest of the fleet's are dimmed.
class_name TimelineStrip
extends Control

signal scrubbed(time: float)

const BG := Color(0.04, 0.06, 0.09, 0.92)
const EDGE := Color(0.3, 0.55, 0.7, 0.8)
const BAND_TINTS := [Color(0.08, 0.14, 0.18, 0.9), Color(0.06, 0.1, 0.14, 0.9), Color(0.08, 0.12, 0.17, 0.9)]
const BAND_NAMES := ["EARLY", "MIDDLE", "LATE"]
const LABEL := Color(0.62, 0.72, 0.8)
const SALVO_COLOR := Color(0.35, 0.9, 1.0)
const CM_COLOR := Color(1.0, 0.72, 0.2)
const MANEUVER_COLOR := Color(0.75, 0.55, 1.0)
const PLAYHEAD_COLOR := Color(0.96, 0.96, 0.92)
const FONT_SIZE := 12
const SMALL_FONT := 10
const MAX_ROWS := 3
const ROW_TOP := 27.0
const ROW_STEP := 13.0
const DIM_ALPHA := 0.45

var cycle_seconds := 10.0
var playhead := 0.0
# each: {"t": float, "kind": "salvo" | "cm" | "maneuver", "label": String,
#        optional "ship_color": Color (who gives the order), "mine": bool (belongs to the selected ship)}
var markers: Array = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(520.0, 70.0)


# Pure mapping between cycle time and horizontal position, so it can be unit-tested.
static func time_to_x(t: float, cycle: float, width: float) -> float:
	return clampf(t / maxf(0.001, cycle), 0.0, 1.0) * width


static func x_to_time(x: float, cycle: float, width: float) -> float:
	return clampf(x / maxf(0.001, width), 0.0, 1.0) * cycle


func set_state(playhead_time: float, new_markers: Array) -> void:
	playhead = playhead_time
	markers = new_markers
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var pressed: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	var dragging: bool = event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
	if pressed or dragging:
		scrubbed.emit(snappedf(x_to_time(event.position.x, cycle_seconds, size.x), 0.5))
		accept_event()


func _kind_color(kind: String) -> Color:
	match kind:
		"salvo":
			return SALVO_COLOR
		"cm":
			return CM_COLOR
		"maneuver":
			return MANEUVER_COLOR
	return LABEL


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var w := size.x
	var h := size.y
	var track_y := h - 16.0
	draw_rect(Rect2(Vector2.ZERO, size), BG)

	var third := cycle_seconds / 3.0
	for i in range(3):
		var x0 := time_to_x(third * float(i), cycle_seconds, w)
		var x1 := time_to_x(third * float(i + 1), cycle_seconds, w)
		draw_rect(Rect2(x0, 0.0, x1 - x0, track_y), BAND_TINTS[i])
		draw_string(font, Vector2(x0 + 6.0, 14.0), BAND_NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, x1 - x0 - 8.0, SMALL_FONT, LABEL)

	draw_line(Vector2(0.0, track_y), Vector2(w, track_y), EDGE, 1.0)
	for tick in [0.0, 5.0, 10.0]:
		var tx := time_to_x(float(tick), cycle_seconds, w)
		draw_line(Vector2(tx, track_y), Vector2(tx, track_y + 5.0), EDGE, 1.0)
		var label_x := clampf(tx, 12.0, w - 12.0)
		draw_string(font, Vector2(label_x - 12.0, h - 2.0), "%d" % int(tick), HORIZONTAL_ALIGNMENT_CENTER, 24.0, FONT_SIZE, LABEL)

	# Dimmed orders first, so the selected ship's markers sit on top.
	var ordered: Array = markers.duplicate()
	ordered.sort_custom(func(a, b) -> bool: return float(a["t"]) < float(b["t"]))
	var row_end: Array = []        # right edge of the last thing drawn in each row
	for r in range(MAX_ROWS):
		row_end.append(-INF)
	var placed: Array = []
	for m in ordered:
		var mx := time_to_x(float(m["t"]), cycle_seconds, w)
		var text := str(m.get("label", ""))
		var text_w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SMALL_FONT).x
		# First row with room for marker and label; failing that, the row that frees up soonest, without a label.
		var row := -1
		for r in range(MAX_ROWS):
			if float(row_end[r]) < mx - 7.0:
				row = r
				break
		var show_label := true
		if row < 0:
			show_label = false
			row = 0
			for r in range(1, MAX_ROWS):
				if float(row_end[r]) < float(row_end[row]):
					row = r
		row_end[row] = maxf(float(row_end[row]), mx + 7.0 + (text_w + 4.0 if show_label else 0.0))
		placed.append({"m": m, "x": mx, "y": ROW_TOP + ROW_STEP * float(row), "label": show_label, "text": text})
	for pass_mine in [false, true]:
		for p in placed:
			var m: Dictionary = p["m"]
			if bool(m.get("mine", true)) != pass_mine:
				continue
			_draw_marker(font, m, float(p["x"]), float(p["y"]), bool(p["label"]), str(p["text"]))

	var px := time_to_x(playhead, cycle_seconds, w)
	draw_line(Vector2(px, 0.0), Vector2(px, track_y), PLAYHEAD_COLOR, 2.0)
	draw_circle(Vector2(px, track_y), 4.0, PLAYHEAD_COLOR)


func _draw_marker(font: Font, m: Dictionary, mx: float, my: float, show_label: bool, text: String) -> void:
	var kind := str(m.get("kind", ""))
	var color := _kind_color(kind)
	var alpha := 1.0 if bool(m.get("mine", true)) else DIM_ALPHA
	color.a = alpha
	var r := 5.0
	match kind:
		"salvo":
			draw_colored_polygon(PackedVector2Array([Vector2(mx, my - r), Vector2(mx + r, my), Vector2(mx, my + r), Vector2(mx - r, my)]), color)
		"maneuver":
			draw_colored_polygon(PackedVector2Array([Vector2(mx - r, my - r), Vector2(mx + r, my), Vector2(mx - r, my + r)]), color)
		_:
			draw_rect(Rect2(mx - 4.0, my - 4.0, 8.0, 8.0), color)
	# Who gives the order: a short underline in that ship's colour.
	if m.has("ship_color"):
		var ship_color: Color = m["ship_color"]
		ship_color.a = alpha
		draw_line(Vector2(mx - r, my + r + 2.0), Vector2(mx + r, my + r + 2.0), ship_color, 2.0)
	if show_label and text != "":
		draw_string(font, Vector2(mx + 8.0, my + 4.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SMALL_FONT, color)
