# Grid of launcher tubes or point-defence boxes. One cell per item, coloured by state.
# Each cell carries a label and a short detail (cooldown seconds or the reserving order).
class_name TubeGrid
extends Control

const DETAIL_SIZE := 12
const EMPTY_FILL := Color(0.07, 0.1, 0.15, 0.9)
const LABEL_COLOR := Color(0.85, 0.88, 0.9)
const STATE_COLORS := {
	"ready": Color(0.35, 0.9, 1.0),
	"cooling": Color(1.0, 0.72, 0.2),
	"reserved": Color(0.75, 0.6, 1.0),
	"destroyed": Color(0.95, 0.3, 0.25),
}

# Each cell: {"label": String, "state": String, "fraction": float (cooldown left, 0..1), "detail": String}
var cells: Array = []
var columns := 7
var max_cell_height := 46.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if cells.is_empty():
		return
	var font := ThemeDB.fallback_font
	var cols := mini(columns, cells.size())
	var rows := ceili(float(cells.size()) / float(cols))
	var cell_w := size.x / float(cols)
	var cell_h := minf(size.y / float(rows), max_cell_height)
	for i in range(cells.size()):
		var cell: Dictionary = cells[i]
		var state := str(cell.get("state", "ready"))
		var color: Color = STATE_COLORS.get(state, LABEL_COLOR)
		var col := i % cols
		var row := int(float(i) / float(cols))  # whole rows above this cell
		var r := Rect2(float(col) * cell_w + 3.0, float(row) * cell_h + 3.0, cell_w - 6.0, cell_h - 6.0)
		draw_rect(r, EMPTY_FILL)
		if state == "cooling":
			# Cooldown drains from the top: the fill is what is still waiting.
			var fill_h := r.size.y * clampf(float(cell.get("fraction", 0.0)), 0.0, 1.0)
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, fill_h), Color(color.r, color.g, color.b, 0.35))
		if state == "destroyed":
			draw_line(r.position, r.end, color, 2.0)
			draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), color, 2.0)
		else:
			draw_rect(r.grow(2.0), Color(color.r, color.g, color.b, 0.15))
			draw_rect(r, color, false, 1.5)
		draw_string(font, r.position + Vector2(4.0, 13.0), str(cell.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, -1.0, DETAIL_SIZE, LABEL_COLOR)
		var detail := str(cell.get("detail", ""))
		if detail != "":
			draw_string(font, Vector2(r.position.x + 4.0, r.end.y - 5.0), detail, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8.0, DETAIL_SIZE, color)
