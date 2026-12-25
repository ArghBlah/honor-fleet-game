# Bottom-left tactical fleet silhouette dock (Falling Frontier style).
# Shows all friendly ships in the battle with live status color coding:
#   - Living: crisp cyan-teal silhouette (bright frame + hull bar when selected or in launch_group)
#   - Destroyed: red silhouette
#   - Struck colors: yellow silhouette
#   - Fled / Withdrawn: yellow silhouette with a red diagonal strike-through line
# Clicking selects a ship; Shift+click toggles it in/out of the active launch_group.
class_name FleetSilhouetteDock
extends Control

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const ShipSilhouetteType = preload("res://scripts/ui/ship_silhouette.gd")

signal ship_selected(ship_id: String, shift_held: bool)
signal ship_double_clicked(ship_id: String)

const TILE_W := 56.0
const TILE_H := 40.0
const TILE_GAP := 4.0
const PAD_X := 6.0
const PAD_Y := 4.0
const VEL_H := 18.0

var _ships: Array = []          # [{id, name, cls, tons, alive, struck, withdrawn, hull_frac, selected, in_group}]
var _vel_text: String = "VEL: 0.00 hx/s"
var _tile_rects: Array = []     # [{rect: Rect2, id: String, tip: String}]
var _hover_id: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(180.0, VEL_H + TILE_H + PAD_Y * 2.0 + 4.0)


func update_fleet(entries: Array, vel_label: String) -> void:
	_ships = entries
	_vel_text = vel_label
	var cols: int = maxi(1, mini(_ships.size(), 10))
	var rows: int = maxi(1, ceili(float(_ships.size()) / 10.0)) if not _ships.is_empty() else 1
	var want_w: float = maxf(160.0, PAD_X * 2.0 + float(cols) * TILE_W + float(maxi(0, cols - 1)) * TILE_GAP)
	var want_h: float = VEL_H + PAD_Y * 2.0 + float(rows) * TILE_H + float(maxi(0, rows - 1)) * TILE_GAP + 4.0
	custom_minimum_size = Vector2(want_w, want_h)
	size = custom_minimum_size
	queue_redraw()


func _get_tooltip(at_position: Vector2) -> String:
	for tr_v in _tile_rects:
		var tile_rec: Dictionary = tr_v
		if (tile_rec["rect"] as Rect2).has_point(at_position):
			return str(tile_rec["tip"])
	return ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		var new_hov := ""
		for tr_v in _tile_rects:
			var tile_rec: Dictionary = tr_v
			if (tile_rec["rect"] as Rect2).has_point(mm.position):
				new_hov = str(tile_rec["id"])
				break
		if new_hov != _hover_id:
			_hover_id = new_hov
			queue_redraw()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			for tr_v in _tile_rects:
				var tile_rec: Dictionary = tr_v
				if (tile_rec["rect"] as Rect2).has_point(mb.position):
					var sid: String = str(tile_rec["id"])
					if mb.double_click:
						ship_double_clicked.emit(sid)
					else:
						ship_selected.emit(sid, mb.shift_pressed)
					accept_event()
					return


func _draw() -> void:
	_tile_rects.clear()
	var font: Font = CicThemeType.mono_font()
	var bold_f: Font = CicThemeType.bold_font()
	var bg_p: Color = CicThemeType.token("bg_panel")
	var bdr: Color = CicThemeType.token("border_main")
	var acc: Color = CicThemeType.token("accent_primary")
	var txt_m: Color = CicThemeType.token("text_main")

	# Compact VEL readout pill perched at top-left above the silhouette strip
	var vel_w: float = maxf(118.0, font.get_string_size(_vel_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 16.0)
	var vel_rect := Rect2(0.0, 0.0, vel_w, VEL_H)
	draw_rect(vel_rect, Color(bg_p.r, bg_p.g, bg_p.b, 0.90))
	draw_rect(vel_rect, Color(acc.r, acc.g, acc.b, 0.58), false, 1.0)
	draw_string(font, Vector2(8.0, VEL_H - 5.0), _vel_text, HORIZONTAL_ALIGNMENT_LEFT, vel_w - 12.0, 11, txt_m)

	# Main silhouette tray box
	var tray_rect := Rect2(0.0, VEL_H + 2.0, size.x, maxf(TILE_H + PAD_Y * 2.0, size.y - VEL_H - 2.0))
	draw_rect(tray_rect, Color(bg_p.r, bg_p.g, bg_p.b, 0.90))
	draw_rect(tray_rect, bdr, false, 1.0)

	if _ships.is_empty():
		draw_string(font, Vector2(PAD_X + 4.0, tray_rect.position.y + 20.0), "NO FRIENDLY SHIPS", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, CicThemeType.token("text_dim"))
		return

	var col_idx := 0
	var row_idx := 0
	for s_v in _ships:
		var s: Dictionary = s_v
		var tx: float = PAD_X + float(col_idx) * (TILE_W + TILE_GAP)
		var ty: float = tray_rect.position.y + PAD_Y + float(row_idx) * (TILE_H + TILE_GAP)
		var trect := Rect2(tx, ty, TILE_W, TILE_H)
		var sid: String = str(s.get("id", ""))
		var sname: String = str(s.get("name", "Ship"))
		var scls: String = str(s.get("cls", ""))
		var alive: bool = bool(s.get("alive", true))
		var struck: bool = bool(s.get("struck", false))
		var withdrawn: bool = bool(s.get("withdrawn", false))
		var is_sel: bool = bool(s.get("selected", false))
		var in_grp: bool = bool(s.get("in_group", false))
		var hull_f: float = clampf(float(s.get("hull_frac", 1.0)), 0.0, 1.0)
		var is_hov: bool = (sid == _hover_id)

		# Tile fill & border
		var tile_bg: Color = Color(0.11, 0.22, 0.24, 0.92) if is_sel else (Color(0.08, 0.16, 0.19, 0.88) if (in_grp or is_hov) else Color(0.04, 0.08, 0.10, 0.86))
		var tile_bdr: Color = Color(0.58, 0.96, 0.92, 0.98) if is_sel else (Color(0.95, 0.78, 0.28, 0.90) if in_grp else (Color(0.45, 0.72, 0.74, 0.78) if is_hov else Color(0.22, 0.36, 0.40, 0.65)))
		draw_rect(trect, tile_bg)
		draw_rect(trect, tile_bdr, false, 1.4 if is_sel else 1.0)

		# Silhouette color by status:
		# - Fled/withdrawn: yellow with red diagonal strike-through
		# - Struck colors: yellow
		# - Destroyed: red
		# - Living: bright cyan-mint (or soft teal when unselected)
		var sil_col: Color
		var status_str: String = "Operational"
		if withdrawn:
			sil_col = Color(0.96, 0.82, 0.24, 0.92)
			status_str = "Fled / Withdrawn"
		elif struck:
			sil_col = Color(0.96, 0.82, 0.24, 0.92)
			status_str = "Struck Colors"
		elif not alive:
			sil_col = Color(0.92, 0.28, 0.26, 0.90)
			status_str = "Destroyed"
		else:
			sil_col = Color(0.76, 0.96, 0.94, 0.98) if is_sel else Color(0.56, 0.80, 0.82, 0.88)
			status_str = "%d%% Hull" % roundi(hull_f * 100.0)

		var center := Vector2(trect.position.x + trect.size.x * 0.5, trect.position.y + trect.size.y * 0.52)
		_draw_ship_class_silhouette(s, center, sil_col, tile_bg)

		# Subtle compact class tag tucked in upper-left corner
		if scls != "":
			var tag_col: Color = Color(sil_col.r, sil_col.g, sil_col.b, 0.72)
			draw_string(font, Vector2(trect.position.x + 3.0, trect.position.y + 9.0), scls, HORIZONTAL_ALIGNMENT_LEFT, trect.size.x - 6.0, 8, tag_col)

		# Red diagonal line through fled/withdrawn ships
		if withdrawn:
			draw_line(trect.position + Vector2(5.0, trect.size.y - 6.0), trect.position + Vector2(trect.size.x - 5.0, 5.0), Color(0.96, 0.24, 0.22, 0.95), 2.0, true)

		# Micro hull bar along bottom edge for living ships
		if alive and not withdrawn and not struck:
			var bar_r := Rect2(trect.position.x + 4.0, trect.end.y - 5.0, trect.size.x - 8.0, 2.5)
			draw_rect(bar_r, Color(0.08, 0.14, 0.16, 0.92))
			var hp_c: Color = Color(0.38, 0.86, 0.78, 0.96) if hull_f >= 0.55 else (Color(0.95, 0.72, 0.24, 0.96) if hull_f >= 0.25 else Color(0.95, 0.30, 0.26, 0.96))
			draw_rect(Rect2(bar_r.position, Vector2(bar_r.size.x * hull_f, bar_r.size.y)), hp_c)
		else:
			var st_tag: String = "FLED" if withdrawn else ("STRUCK" if struck else "LOST")
			draw_string(bold_f, Vector2(trect.position.x, trect.end.y - 2.0), st_tag, HORIZONTAL_ALIGNMENT_CENTER, trect.size.x, 8, sil_col)

		var tip := "%s (%s) — %s\nClick to select · Shift+click to toggle launch group" % [sname, scls, status_str]
		_tile_rects.append({"rect": trect, "id": sid, "tip": tip})

		col_idx += 1
		if col_idx >= 10:
			col_idx = 0
			row_idx += 1


func _draw_ship_class_silhouette(s: Dictionary, center: Vector2, sil_col: Color, cut_col: Color) -> void:
	var scls: String = str(s.get("cls", "")).to_upper()
	var tons: int = int(s.get("tons", 100000))
	var is_lac: bool = bool(s.get("is_lac", false)) or scls == "LAC"
	var is_clac: bool = bool(s.get("is_clac", false)) or scls == "CLAC"
	var is_pod: bool = bool(s.get("is_pod", false)) or scls.contains("(P)")
	var is_merchant: bool = bool(s.get("is_merchant", false)) or scls in ["AMC", "MERCH", "FRT", "Q-SHIP"]
	var detail_col := Color(cut_col.r, cut_col.g, cut_col.b, 0.78)
	if is_lac:
		var lac_pts: PackedVector2Array = ShipSilhouetteType.lac_outline()
		draw_colored_polygon(ShipSilhouetteType.place_points(lac_pts, center + Vector2(-3.0, -3.2), 0.0, 7.5), sil_col)
		draw_colored_polygon(ShipSilhouetteType.place_points(lac_pts, center + Vector2(3.5, 3.4), 0.0, 7.5), sil_col)
		return
	if is_merchant:
		var m_half: float = clampf(12.5 + log(maxf(40000.0, float(tons)) / 40000.0) * 2.2, 12.5, 19.0)
		var m_pts: PackedVector2Array = ShipSilhouetteType.place_points(ShipSilhouetteType.transport_outline(), center, 0.0, m_half)
		draw_colored_polygon(m_pts, sil_col)
		var ribs: PackedVector2Array = ShipSilhouetteType.place_points(ShipSilhouetteType.transport_cargo_ribs(), center, 0.0, m_half)
		for ri in range(0, ribs.size() - 1, 2):
			draw_line(ribs[ri], ribs[ri + 1], detail_col, 1.0)
		return
	if is_clac:
		var c_half: float = 23.0
		var c_pts: PackedVector2Array = ShipSilhouetteType.place_points(ShipSilhouetteType.clac_outline(), center, 0.0, c_half)
		draw_colored_polygon(c_pts, sil_col)
		var bays: PackedVector2Array = ShipSilhouetteType.place_points(ShipSilhouetteType.clac_bay_marks(), center, 0.0, c_half)
		for bi in range(0, bays.size() - 1, 2):
			draw_line(bays[bi], bays[bi + 1], detail_col, 1.1)
		return
	# Warships: wide unmistakable log scale from light escorts (9.5px) to superdreadnoughts (24.0px).
	var log_t: float = clampf((log(maxf(20000.0, float(tons))) / log(10.0) - 4.4) / (6.9 - 4.4), 0.0, 1.0)
	var half_len: float = lerpf(9.5, 24.0, log_t)
	var hull_pts: PackedVector2Array = ShipSilhouetteType.placed(tons, center, 0.0, half_len)
	draw_colored_polygon(hull_pts, sil_col)
	if is_pod:
		var pod_w: float = maxf(4.0, half_len * 0.42)
		var pod_y: float = maxf(3.2, half_len * 0.24)
		draw_line(center + Vector2(-pod_w, -pod_y), center + Vector2(pod_w, -pod_y), sil_col, 1.8)
		draw_line(center + Vector2(-pod_w, pod_y), center + Vector2(pod_w, pod_y), sil_col, 1.8)
	if half_len >= 13.0:
		var bars: PackedVector2Array = ShipSilhouetteType.place_points(ShipSilhouetteType.impeller_bars(tons), center, 0.0, half_len)
		for i in range(0, bars.size() - 1, 2):
			draw_line(bars[i], bars[i + 1], detail_col, 1.0)
