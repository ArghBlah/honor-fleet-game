# Bottom-left circular tactical minimap radar (Falling Frontier style).
# Renders friendly ships (cyan), detected hostiles (red), terrain/stations (muted slate),
# and the active camera viewport rectangle. Left-click/drag pans the tactical camera.
class_name TacticalRadar
extends Control

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")

signal pan_requested(world_pos: Vector2)

const RADAR_SIZE := 96.0

var _friendlies: Array = []   # [{pos: Vector2, selected: bool, alive: bool}]
var _hostiles: Array = []     # [{pos: Vector2, alive: bool}]
var _terrain: Array = []      # [{pos: Vector2, r: float, station: bool}]
var _center_w: Vector2 = Vector2.ZERO
var _world_radius: float = 220.0
var _view_rect_w: Rect2 = Rect2()
var _dragging: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(RADAR_SIZE, RADAR_SIZE)
	size = custom_minimum_size
	tooltip_text = "Tactical Radar — click or drag to pan camera."


func update_radar(friendlies: Array, hostiles: Array, terrain: Array, center_w: Vector2, world_radius: float, view_rect_w: Rect2) -> void:
	_friendlies = friendlies
	_hostiles = hostiles
	_terrain = terrain
	_center_w = center_w
	_world_radius = maxf(60.0, world_radius)
	_view_rect_w = view_rect_w
	queue_redraw()


func _world_to_radar(wpos: Vector2) -> Vector2:
	var c := size * 0.5
	var rad: float = minf(size.x, size.y) * 0.5 - 5.0
	var rel: Vector2 = (wpos - _center_w) / _world_radius
	if rel.length() > 0.96:
		rel = rel.normalized() * 0.96
	return c + rel * rad


func _radar_to_world(rpos: Vector2) -> Vector2:
	var c := size * 0.5
	var rad: float = maxf(1.0, minf(size.x, size.y) * 0.5 - 5.0)
	return _center_w + ((rpos - c) / rad) * _world_radius


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var c := size * 0.5
				if mb.position.distance_to(c) <= minf(size.x, size.y) * 0.5:
					_dragging = true
					pan_requested.emit(_radar_to_world(mb.position))
					accept_event()
			else:
				_dragging = false
	elif event is InputEventMouseMotion and _dragging:
		var mm: InputEventMouseMotion = event
		pan_requested.emit(_radar_to_world(mm.position))
		accept_event()


func _draw() -> void:
	var c := size * 0.5
	var rad: float = minf(size.x, size.y) * 0.5 - 3.0
	var font: Font = CicThemeType.mono_font()
	var bg_p: Color = CicThemeType.token("bg_panel")
	var acc: Color = CicThemeType.token("accent_primary")
	var bdr: Color = CicThemeType.token("border_main")

	# Circular dark radar dish
	draw_circle(c, rad, Color(bg_p.r * 0.78, bg_p.g * 0.84, bg_p.b * 0.88, 0.92))
	# Concentric range rings & crosshairs
	var ring_col := Color(acc.r, acc.g, acc.b, 0.16)
	draw_arc(c, rad * 0.35, 0.0, TAU, 36, ring_col, 1.0, true)
	draw_arc(c, rad * 0.68, 0.0, TAU, 48, ring_col, 1.0, true)
	draw_line(Vector2(c.x - rad + 2.0, c.y), Vector2(c.x + rad - 2.0, c.y), Color(acc.r, acc.g, acc.b, 0.13), 1.0, true)
	draw_line(Vector2(c.x, c.y - rad + 2.0), Vector2(c.x, c.y + rad - 2.0), Color(acc.r, acc.g, acc.b, 0.13), 1.0, true)
	# Outer rim + cardinal ticks + N label
	draw_arc(c, rad, 0.0, TAU, 64, Color(bdr.r, bdr.g, bdr.b, 0.88), 1.3, true)
	for ti in range(12):
		var a: float = float(ti) * (TAU / 12.0)
		var tick_len: float = 4.0 if ti % 3 == 0 else 2.2
		draw_line(c + Vector2.from_angle(a) * (rad - tick_len), c + Vector2.from_angle(a) * rad, Color(acc.r, acc.g, acc.b, 0.45), 1.0, true)
	draw_string(font, Vector2(c.x - 3.5, c.y - rad + 9.0), "N", HORIZONTAL_ALIGNMENT_LEFT, 12.0, 8, Color(acc.r, acc.g, acc.b, 0.72))

	# Terrain / stations
	for t_v in _terrain:
		var t: Dictionary = t_v as Dictionary
		var tp: Vector2 = _world_to_radar(Vector2(t.get("pos", Vector2.ZERO)))
		if bool(t.get("station", false)):
			draw_rect(Rect2(tp - Vector2(2.5, 2.5), Vector2(5.0, 5.0)), Color(0.55, 0.82, 0.90, 0.75), false, 1.0)
		else:
			var t_rad: float = clampf(float(t.get("r", 8.0)) / _world_radius * rad, 1.5, 5.5)
			draw_circle(tp, t_rad, Color(0.45, 0.52, 0.56, 0.45))

	# Camera viewport box (clamped inside radar circle)
	if _view_rect_w.size.x > 0.0 and _view_rect_w.size.y > 0.0:
		var tl: Vector2 = _world_to_radar(_view_rect_w.position)
		var br: Vector2 = _world_to_radar(_view_rect_w.end)
		var vr := Rect2(tl, br - tl).abs()
		if vr.size.x >= 4.0 and vr.size.y >= 4.0 and vr.size.x <= rad * 1.85:
			draw_rect(vr, Color(acc.r, acc.g, acc.b, 0.32), false, 1.0)

	# Detected hostiles (alert-colored diamonds for colorblind shape distinction)
	var h_base: Color = CicThemeType.token("alert")
	for h_v in _hostiles:
		var h: Dictionary = h_v as Dictionary
		var hp: Vector2 = _world_to_radar(Vector2(h.get("pos", Vector2.ZERO)))
		var hcol: Color = Color(h_base.r, h_base.g, h_base.b, 0.95) if bool(h.get("alive", true)) else Color(h_base.r * 0.65, h_base.g * 0.65, h_base.b * 0.65, 0.55)
		var diamond := PackedVector2Array([
			hp + Vector2(0.0, -2.9),
			hp + Vector2(2.9, 0.0),
			hp + Vector2(0.0, 2.9),
			hp + Vector2(-2.9, 0.0),
		])
		draw_colored_polygon(diamond, hcol)

	# Friendly ships (accent-colored circles, bright ring on selected)
	var f_base: Color = CicThemeType.token("accent_primary")
	var f_sel_col: Color = f_base.lightened(0.32)
	for f_v in _friendlies:
		var f: Dictionary = f_v as Dictionary
		var fp: Vector2 = _world_to_radar(Vector2(f.get("pos", Vector2.ZERO)))
		var falive: bool = bool(f.get("alive", true))
		var fsel: bool = bool(f.get("selected", false))
		var fcol: Color = Color(f_sel_col.r, f_sel_col.g, f_sel_col.b, 1.0) if fsel else (Color(f_base.r, f_base.g, f_base.b, 0.92) if falive else Color(h_base.r * 0.78, h_base.g * 0.78, h_base.b * 0.78, 0.65))
		draw_circle(fp, 2.6 if fsel else 2.0, fcol)
		if fsel:
			draw_arc(fp, 4.8, 0.0, TAU, 16, Color(f_sel_col.r, f_sel_col.g, f_sel_col.b, 0.85), 1.0, true)
