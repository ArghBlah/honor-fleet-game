# Row of labelled readout tiles. Each tile has a small label above a value, so the numbers read as data rather than sentences.
# A tile can be flagged as a warning, which gives it an amber edge and value.
class_name ReadoutStrip
extends Control

const LABEL_SIZE := 11
const VALUE_SIZE := 16
const GAP := 6.0
const PAD := 10.0
const TILE_BG := Color(0.06, 0.09, 0.13, 0.95)
const WARN_BG := Color(0.22, 0.16, 0.05, 0.95)
const TILE_EDGE := Color(0.2, 0.34, 0.45, 0.85)
const LABEL_COLOR := Color(0.55, 0.66, 0.74)
const VALUE_COLOR := Color(0.94, 0.93, 0.88)
const WARN_COLOR := Color(1.0, 0.72, 0.2)

# Each tile: {"label": String, "value": String, "color": Color (optional), "warn": bool (optional)}
var tiles: Array = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0.0, 38.0)


func set_tiles(new_tiles: Array) -> void:
	tiles = new_tiles
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var x: float = 0.0
	for tile in tiles:
		var label: String = str(tile.get("label", ""))
		var value: String = str(tile.get("value", ""))
		var warn: bool = bool(tile.get("warn", false))
		var accent: Color = tile.get("color", VALUE_COLOR)
		var label_w: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE).x
		var value_w: float = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_SIZE).x
		var w: float = maxf(label_w, value_w) + PAD * 2.0
		var bg: Color = WARN_BG if warn else TILE_BG
		var edge: Color = WARN_COLOR if warn else TILE_EDGE
		var value_color: Color = WARN_COLOR if warn else accent
		var r := Rect2(x, 0.0, w, size.y)
		draw_rect(r, bg)
		draw_rect(r, edge, false, 1.0)
		draw_string(font, Vector2(x + PAD, 13.0), label, HORIZONTAL_ALIGNMENT_LEFT, w - PAD * 2.0, LABEL_SIZE, LABEL_COLOR)
		draw_string(font, Vector2(x + PAD, size.y - 8.0), value, HORIZONTAL_ALIGNMENT_LEFT, w - PAD * 2.0, VALUE_SIZE, value_color)
		x += w + GAP
