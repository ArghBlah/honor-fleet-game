# Timing strip for the planning cycle: named Early, Middle, and Late bands, queued orders as markers, and a playhead.
# Click or drag to set the planned time. The scene owns the time and the queue; this control only draws and reports clicks.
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
const PLAYHEAD_COLOR := Color(0.96, 0.96, 0.92)
const FONT_SIZE := 12

var cycle_seconds := 10.0
var playhead := 0.0
var markers: Array = []   # each: {"t": float, "kind": "salvo" or "cm", "label": String}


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
		draw_string(font, Vector2(x0 + 6.0, 16.0), BAND_NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, x1 - x0 - 8.0, FONT_SIZE, LABEL)

	draw_line(Vector2(0.0, track_y), Vector2(w, track_y), EDGE, 1.0)
	for tick in [0.0, 5.0, 10.0]:
		var tx := time_to_x(float(tick), cycle_seconds, w)
		draw_line(Vector2(tx, track_y), Vector2(tx, track_y + 5.0), EDGE, 1.0)
		var label_x := clampf(tx, 12.0, w - 12.0)
		draw_string(font, Vector2(label_x - 12.0, h - 2.0), "%d" % int(tick), HORIZONTAL_ALIGNMENT_CENTER, 24.0, FONT_SIZE, LABEL)

	for m in markers:
		var mx := time_to_x(float(m["t"]), cycle_seconds, w)
		var my := 34.0
		var is_salvo := str(m["kind"]) == "salvo"
		var color := SALVO_COLOR if is_salvo else CM_COLOR
		draw_circle(Vector2(mx, my), 9.0, Color(color.r, color.g, color.b, 0.18))
		if is_salvo:
			draw_colored_polygon(PackedVector2Array([Vector2(mx, my - 6.0), Vector2(mx + 6.0, my), Vector2(mx, my + 6.0), Vector2(mx - 6.0, my)]), color)
		else:
			draw_rect(Rect2(mx - 5.0, my - 5.0, 10.0, 10.0), color)
		draw_string(font, Vector2(mx + 9.0, my + 4.0), str(m["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, color)

	var px := time_to_x(playhead, cycle_seconds, w)
	draw_line(Vector2(px, 0.0), Vector2(px, track_y), PLAYHEAD_COLOR, 2.0)
	draw_circle(Vector2(px, track_y), 4.0, PLAYHEAD_COLOR)
