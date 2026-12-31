# Row of labelled readout tiles. Each tile has a small label above a value, so the numbers read as data rather than sentences.
# A tile can be flagged as a warning, which gives it an amber edge and value.
# Build 133: Unified with CicTheme palettes and centered floating Target Telemetry Pill rendering.
class_name ReadoutStrip
extends Control

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

const LABEL_SIZE := 10
const VALUE_SIZE := 14
const GAP := 6.0
const PAD := 10.0

# Each tile: {"label": String, "value": String, "color": Color (optional), "warn": bool (optional)}
var tiles: Array = []
var center_aligned := true


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0.0, 36.0)


func set_tiles(new_tiles: Array) -> void:
	tiles = new_tiles
	visible = not tiles.is_empty()
	queue_redraw()


func refresh_cic_theme() -> void:
	queue_redraw()


func _draw() -> void:
	if tiles.is_empty():
		return
	var pal: Dictionary = CicThemeType.palette_def()
	var c_bg: Color = pal.get("bg_panel", Color(0.05, 0.08, 0.13, 0.94))
	var c_edge: Color = pal.get("border_main", Color(0.22, 0.38, 0.50, 0.85))
	var c_accent: Color = pal.get("border_accent", Color(0.32, 0.86, 0.98, 0.9))
	var c_label: Color = pal.get("text_muted", Color(0.55, 0.68, 0.78))
	var c_val: Color = pal.get("text_main", Color(0.94, 0.95, 0.92))
	var c_warn: Color = pal.get("accent_secondary", Color(1.0, 0.72, 0.2))
	var c_warn_bg := Color(c_warn.r * 0.22, c_warn.g * 0.16, c_warn.b * 0.06, 0.94)

	var lbl_font: Font = CicThemeType.bold_font()
	var val_font: Font = CicThemeType.mono_bold_font()
	var lbl_sz: int = clampi(GameSettingsType.scaled_px(LABEL_SIZE), 9, 15)
	var val_sz: int = clampi(GameSettingsType.scaled_px(VALUE_SIZE), 11, 21)
	var need_h: float = maxf(36.0, float(lbl_sz + val_sz) + 14.0)
	if absf(custom_minimum_size.y - need_h) > 0.5:
		custom_minimum_size.y = need_h
	var widths: Array[float] = []
	var total_w: float = 0.0
	for tile in tiles:
		var label: String = str(tile.get("label", ""))
		var value: String = str(tile.get("value", ""))
		var label_w: float = lbl_font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz).x
		var value_w: float = val_font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, val_sz).x
		var w: float = maxf(label_w, value_w) + PAD * 2.0
		widths.append(w)
		total_w += w
	if tiles.size() > 1:
		total_w += GAP * float(tiles.size() - 1)

	var x: float = maxf(0.0, (size.x - total_w) * 0.5) if center_aligned else 0.0
	for i in range(tiles.size()):
		var tile: Dictionary = tiles[i]
		var label: String = str(tile.get("label", ""))
		var value: String = str(tile.get("value", ""))
		var warn: bool = bool(tile.get("warn", false))
		var accent: Color = tile.get("color", c_val)
		var w: float = widths[i]
		var bg: Color = c_warn_bg if warn else Color(c_bg.r, c_bg.g, c_bg.b, 0.86)
		var edge: Color = c_warn if warn else c_edge
		var value_color: Color = c_warn if warn else accent
		var r := Rect2(x, 0.0, w, size.y)
		draw_rect(r, bg)
		draw_rect(r, edge, false, 1.0)
		# Crisp top accent rule + milspec corner ticks
		var k := 4.5
		var tick_col: Color = c_warn if warn else c_accent
		draw_line(Vector2(x, 0.5), Vector2(x + w, 0.5), Color(tick_col.r, tick_col.g, tick_col.b, 0.42), 1.0)
		draw_line(Vector2(x, 0.0), Vector2(x + k, 0.0), tick_col, 1.5)
		draw_line(Vector2(x, 0.0), Vector2(x, k), tick_col, 1.5)
		draw_line(Vector2(x + w, size.y), Vector2(x + w - k, size.y), tick_col, 1.5)
		draw_line(Vector2(x + w, size.y), Vector2(x + w, size.y - k), tick_col, 1.5)
		draw_string(lbl_font, Vector2(x + PAD, float(lbl_sz) + 2.0), label, HORIZONTAL_ALIGNMENT_LEFT, w - PAD * 2.0, lbl_sz, c_label)
		draw_string(val_font, Vector2(x + PAD, size.y - 7.0), value, HORIZONTAL_ALIGNMENT_LEFT, w - PAD * 2.0, val_sz, value_color)
		x += w + GAP
