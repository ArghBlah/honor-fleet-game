# Build 180 (Option 2 Phase 1): Cached Multi-Layer Procedural CAD Ship Renderer.
# Pre-bakes faction x hull_tier x LOD ArrayMeshes once in unit ship-space (x forward, y starboard)
# and renders each ship in 1 draw_mesh() call so 24v24-50v50+ battles stay fast and razor-sharp.
class_name ShipCadRenderer
extends RefCounted

const ShipSilhouetteType = preload("res://scripts/ui/ship_silhouette.gd")

const LOD_HIGH_MIN_PX := 15.0

const TIER_HEFT := {
	"escort": 0.24,
	"cruiser": 0.56,
	"waller": 0.86,
	"podnought": 0.98,
}

# Vertex color multipliers (multiplied by the ship's live IFF/selection modulate color in draw_mesh).
const COL_HULL_DARK := Color(0.32, 0.36, 0.42, 0.92)
const COL_HULL_ARMOR := Color(0.54, 0.58, 0.64, 0.90)
const COL_SPINE_DECK := Color(0.66, 0.70, 0.76, 0.92)
const COL_CELL_RECESS := Color(0.12, 0.14, 0.18, 0.95)
const COL_CELL_RIM := Color(0.95, 0.98, 1.0, 0.78)
const COL_RIB := Color(0.84, 0.88, 0.94, 0.82)
const COL_IMPELLER_CH := Color(0.14, 0.17, 0.22, 0.92)
const COL_IMPELLER_BAND := Color(1.32, 1.36, 1.42, 0.98)
const COL_TURRET := Color(1.12, 1.16, 1.22, 0.94)
const COL_RIM := Color(1.22, 1.26, 1.32, 0.94)
const COL_LOD_FILL := Color(0.82, 0.86, 0.90, 0.94)
const COL_LOD_RIM := Color(1.30, 1.32, 1.36, 0.90)

static var _mesh_cache: Dictionary = {}


static func clear_cache() -> void:
	_mesh_cache.clear()


static func cached_mesh_count() -> int:
	return _mesh_cache.size()


static func resolve_faction(ship: Dictionary, fallback_faction: String = "manticore") -> String:
	var data_d: Dictionary = ship.get("data", {}) if typeof(ship.get("data", {})) == TYPE_DICTIONARY else {}
	var raw_navy := str(data_d.get("navy", ship.get("faction", ""))).strip_edges().to_lower()
	var fk := _normalize_navy_key(raw_navy)
	if fk != "":
		return fk
	var fb := _normalize_navy_key(fallback_faction.strip_edges().to_lower())
	return fb if fb != "" else "manticore"


static func _normalize_navy_key(raw: String) -> String:
	match raw:
		"rmn", "manticore", "grayson", "gsn":
			return "manticore"
		"prn", "rhn", "haven", "sln", "solarian", "solarian_league":
			return "haven"
		"ian", "andermani":
			return "andermani"
		"scn", "silesia", "pir", "pirate", "pirates", "corsair":
			return "silesia"
		_:
			return ""


static func resolve_tier(ship: Dictionary, tons: int, is_disguised_qship: bool = false) -> String:
	if is_disguised_qship:
		return "merchant"
	if bool(ship.get("is_lac_squadron", false)):
		return "lac"
	if bool(ship.get("clac_carrier", false)):
		return "clac"
	var data_d: Dictionary = ship.get("data", {}) if typeof(ship.get("data", {})) == TYPE_DICTIONARY else {}
	var stype := str(data_d.get("type", "")).strip_edges().to_upper()
	if stype in ["MERCH", "FREIGHTER", "TRANSPORT", "TENDER", "COLLIER", "QSHIP"]:
		return "merchant"
	if bool(ship.get("pod_layer", false)) and (tons >= 1200000 or stype.begins_with("SD") or stype.begins_with("DN")):
		return "podnought"
	if tons >= 1500000 or stype.begins_with("SD") or stype.begins_with("DN") or stype.begins_with("BB"):
		return "waller"
	if tons >= 180000 or stype.begins_with("BC") or stype.begins_with("CA"):
		return "cruiser"
	return "escort"


static func draw_ship(canvas: CanvasItem, ship: Dictionary, tons: int, centre: Vector2, facing: float, half_len: float, col: Color, fallback_faction: String = "manticore", is_disguised_qship: bool = false) -> void:
	if canvas == null or half_len <= 0.1:
		return
	var fk := resolve_faction(ship, fallback_faction)
	var tk := resolve_tier(ship, tons, is_disguised_qship)
	var high_detail := half_len >= LOD_HIGH_MIN_PX
	var mesh := get_mesh(fk, tk, high_detail)
	if mesh == null:
		return
	var c := cos(facing)
	var s := sin(facing)
	var xform := Transform2D(Vector2(c * half_len, s * half_len), Vector2(-s * half_len, c * half_len), centre)
	canvas.draw_mesh(mesh, null, xform, col)


static func get_mesh(faction_key: String, tier_key: String, high_detail: bool) -> ArrayMesh:
	var lod_key := "high" if high_detail else "lod"
	var cache_key := "%s|%s|%s" % [faction_key, tier_key, lod_key]
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key] as ArrayMesh
	var mesh := _build_mesh(faction_key, tier_key, high_detail)
	_mesh_cache[cache_key] = mesh
	return mesh


static func _build_mesh(faction_key: String, tier_key: String, high_detail: bool) -> ArrayMesh:
	var verts := PackedVector2Array()
	var cols := PackedColorArray()

	if tier_key == "merchant":
		_build_merchant(verts, cols, faction_key, high_detail)
	elif tier_key == "lac":
		_build_lac(verts, cols, faction_key, high_detail)
	elif tier_key == "clac":
		_build_clac(verts, cols, faction_key, high_detail)
	else:
		_build_warship(verts, cols, faction_key, tier_key, high_detail)

	var mesh := ArrayMesh.new()
	if not verts.is_empty():
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_COLOR] = cols
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _mirror_polygon(right: Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p_item in right:
		var p: Vector2 = p_item
		pts.append(p)
	for i in range(right.size() - 1, -1, -1):
		var p: Vector2 = right[i]
		pts.append(Vector2(p.x, -p.y))
	return pts


static func _append_polygon(verts: PackedVector2Array, cols: PackedColorArray, poly: PackedVector2Array, col: Color) -> void:
	if poly.size() < 3:
		return
	var tris := Geometry2D.triangulate_polygon(poly)
	if tris.is_empty():
		return
	for idx in tris:
		verts.append(poly[idx])
		cols.append(col)


static func _append_segment(verts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, half_w: float, col: Color) -> void:
	var d := b - a
	var len_d := d.length()
	if len_d <= 0.0001 or half_w <= 0.0:
		return
	var n := Vector2(-d.y, d.x) / len_d * half_w
	var v0 := a - n
	var v1 := a + n
	var v2 := b + n
	var v3 := b - n
	verts.append(v0)
	verts.append(v1)
	verts.append(v2)
	verts.append(v0)
	verts.append(v2)
	verts.append(v3)
	for _i in range(6):
		cols.append(col)


static func _append_polyline_closed(verts: PackedVector2Array, cols: PackedColorArray, poly: PackedVector2Array, half_w: float, col: Color) -> void:
	var n := poly.size()
	if n < 2:
		return
	for i in range(n):
		_append_segment(verts, cols, poly[i], poly[(i + 1) % n], half_w, col)


static func _append_rect(verts: PackedVector2Array, cols: PackedColorArray, cx: float, cy: float, hx: float, hy: float, fill_col: Color, border_col: Color = Color(0, 0, 0, 0), border_w: float = 0.010) -> void:
	var p0 := Vector2(cx - hx, cy - hy)
	var p1 := Vector2(cx + hx, cy - hy)
	var p2 := Vector2(cx + hx, cy + hy)
	var p3 := Vector2(cx - hx, cy + hy)
	verts.append(p0)
	verts.append(p1)
	verts.append(p2)
	verts.append(p0)
	verts.append(p2)
	verts.append(p3)
	for _i in range(6):
		cols.append(fill_col)
	if border_col.a > 0.01 and border_w > 0.0:
		_append_segment(verts, cols, p0, p1, border_w, border_col)
		_append_segment(verts, cols, p1, p2, border_w, border_col)
		_append_segment(verts, cols, p2, p3, border_w, border_col)
		_append_segment(verts, cols, p3, p0, border_w, border_col)


static func _append_oct_blister(verts: PackedVector2Array, cols: PackedColorArray, cx: float, cy: float, r: float, col: Color) -> void:
	var center := Vector2(cx, cy)
	var steps := 8
	for i in range(steps):
		var a0 := float(i) * (TAU / float(steps))
		var a1 := float(i + 1) * (TAU / float(steps))
		verts.append(center)
		verts.append(center + Vector2(cos(a0), sin(a0)) * r)
		verts.append(center + Vector2(cos(a1), sin(a1)) * r)
		cols.append(col)
		cols.append(col)
		cols.append(col)


static func _faction_warship_shape(faction_key: String, h: float) -> Dictionary:
	var fwd := lerpf(0.28, 0.44, h)
	var aft := fwd * 0.86
	var waist := lerpf(0.10, 0.19, h)
	var head := lerpf(0.35, 0.30, h)
	var fwd_start := 1.0 - head
	var aft_start := -1.0 + head * 0.90
	var poly := PackedVector2Array()

	match faction_key:
		"haven":
			# PRN: Heavy blocky prow/stern hammerheads and thicker broadside spine.
			var h_fwd := fwd * 1.08
			var h_aft := aft * 1.08
			var h_waist := waist * 1.18
			poly = _mirror_polygon([
				Vector2(1.00, h_fwd * 0.72),
				Vector2(0.90, h_fwd),
				Vector2(fwd_start, h_fwd),
				Vector2(fwd_start - 0.04, h_waist),
				Vector2(aft_start + 0.04, h_waist),
				Vector2(aft_start, h_aft),
				Vector2(-0.92, h_aft),
				Vector2(-1.00, h_aft * 0.82),
			])
			return {"poly": poly, "fwd": h_fwd, "aft": h_aft, "waist": h_waist, "fwd_start": fwd_start, "aft_start": aft_start, "head": head}
		"andermani":
			# IAN: Sharp delta prow taper and swept-back angular hammerhead flanks.
			var a_fwd := fwd * 1.06
			var a_aft := aft * 0.98
			var a_waist := waist * 0.96
			poly = _mirror_polygon([
				Vector2(1.02, a_fwd * 0.24),
				Vector2(0.76, a_fwd * 0.92),
				Vector2(fwd_start - 0.02, a_fwd),
				Vector2(fwd_start - 0.08, a_waist),
				Vector2(aft_start + 0.08, a_waist),
				Vector2(aft_start, a_aft),
				Vector2(-0.84, a_aft * 0.92),
				Vector2(-1.00, a_aft * 0.56),
			])
			return {"poly": poly, "fwd": a_fwd, "aft": a_aft, "waist": a_waist, "fwd_start": fwd_start, "aft_start": aft_start, "head": head}
		"silesia":
			# SCN / Pirates: Utilitarian frontier dumbbell with subtle asymmetric sponson notch.
			var s_fwd := fwd * 0.98
			var s_aft := aft * 0.95
			var s_waist := waist * 1.05
			poly = PackedVector2Array([
				Vector2(1.00, s_fwd * 0.54),
				Vector2(1.0 - head * 0.26, s_fwd),
				Vector2(fwd_start, s_fwd * 0.98),
				Vector2(fwd_start - 0.05, s_waist * 1.18),
				Vector2(0.08, s_waist * 1.18),
				Vector2(0.02, s_waist * 0.94),
				Vector2(aft_start + 0.05, s_waist * 0.94),
				Vector2(aft_start, s_aft),
				Vector2(-1.0 + head * 0.16, s_aft),
				Vector2(-1.00, s_aft * 0.68),
				Vector2(-1.00, -s_aft * 0.68),
				Vector2(-1.0 + head * 0.16, -s_aft),
				Vector2(aft_start, -s_aft),
				Vector2(aft_start + 0.05, -s_waist),
				Vector2(-0.12, -s_waist),
				Vector2(-0.18, -s_waist * 1.24),
				Vector2(fwd_start - 0.06, -s_waist * 0.94),
				Vector2(fwd_start, -s_fwd),
				Vector2(1.0 - head * 0.26, -s_fwd),
				Vector2(1.00, -s_fwd * 0.54),
			])
			return {"poly": poly, "fwd": s_fwd, "aft": s_aft, "waist": s_waist, "fwd_start": fwd_start, "aft_start": aft_start, "head": head}
		_:
			# RMN (Manticore): Sleek stepped hammerheads and crisp balanced spine.
			poly = _mirror_polygon([
				Vector2(1.00, fwd * 0.44),
				Vector2(0.91, fwd * 0.78),
				Vector2(0.84, fwd),
				Vector2(fwd_start + 0.02, fwd),
				Vector2(fwd_start - 0.03, fwd * 0.64),
				Vector2(fwd_start - 0.08, waist),
				Vector2(aft_start + 0.08, waist),
				Vector2(aft_start + 0.02, aft * 0.64),
				Vector2(aft_start, aft),
				Vector2(-0.88, aft * 0.96),
				Vector2(-1.00, aft * 0.60),
			])
			return {"poly": poly, "fwd": fwd, "aft": aft, "waist": waist, "fwd_start": fwd_start, "aft_start": aft_start, "head": head}


static func _build_warship(verts: PackedVector2Array, cols: PackedColorArray, faction_key: String, tier_key: String, high_detail: bool) -> void:
	var h := float(TIER_HEFT.get(tier_key, 0.40))
	var spec := _faction_warship_shape(faction_key, h)
	var poly: PackedVector2Array = spec["poly"]
	var fwd := float(spec["fwd"])
	var aft := float(spec["aft"])
	var waist := float(spec["waist"])
	var fwd_start := float(spec["fwd_start"])
	var aft_start := float(spec["aft_start"])
	var head := float(spec["head"])

	if not high_detail:
		# Zoomed-out LOD: crisp bold fill + thicker border + high-contrast impeller bands + nose tick.
		_append_polygon(verts, cols, poly, COL_LOD_FILL)
		_append_polyline_closed(verts, cols, poly, 0.034, COL_LOD_RIM)
		for x_f in [fwd_start + head * 0.28, fwd_start + head * 0.62]:
			_append_segment(verts, cols, Vector2(float(x_f), -fwd * 0.88), Vector2(float(x_f), fwd * 0.88), 0.026, COL_IMPELLER_CH)
		for x_a in [aft_start - head * 0.24, aft_start - head * 0.54]:
			_append_segment(verts, cols, Vector2(float(x_a), -aft * 0.88), Vector2(float(x_a), aft * 0.88), 0.026, COL_IMPELLER_CH)
		_append_segment(verts, cols, Vector2(0.98, 0.0), Vector2(1.25, 0.0), 0.026, COL_RIM)
		return

	# High-detail Multi-Layer CAD schematic:
	# 1. Outer armored hull silhouette
	_append_polygon(verts, cols, poly, COL_HULL_DARK)

	# 2. Inner raised dorsal armor deck & spine corridor
	var spine_hy := waist * 0.68
	_append_rect(verts, cols, 0.0, 0.0, (fwd_start - aft_start) * 0.48, spine_hy, COL_HULL_ARMOR)
	_append_rect(verts, cols, (1.0 + fwd_start) * 0.50, 0.0, head * 0.34, fwd * 0.56, COL_HULL_ARMOR)
	_append_rect(verts, cols, (-1.0 + aft_start) * 0.50, 0.0, head * 0.30, aft * 0.54, COL_HULL_ARMOR)

	# Center keel structural ridge
	_append_segment(verts, cols, Vector2(aft_start + 0.05, 0.0), Vector2(fwd_start - 0.05, 0.0), 0.016, COL_SPINE_DECK)

	# 3. Armored dorsal spine ribs (scaled by tier density)
	var rib_count := 3 if tier_key == "escort" else (5 if tier_key == "cruiser" else 7)
	var span_x0 := aft_start + 0.11
	var span_x1 := fwd_start - 0.11
	for ri in range(rib_count):
		var u := 0.5 if rib_count <= 1 else float(ri) / float(rib_count - 1)
		var rx := lerpf(span_x0, span_x1, u)
		_append_segment(verts, cols, Vector2(rx, -waist * 0.92), Vector2(rx, waist * 0.92), 0.010, COL_RIB)

	# 4. Recessed missile / pod bay cell grids
	if tier_key == "podnought":
		# SD(P): Prominent recessed twin midship pod racks + broadside cells
		var pod_cols := 4
		var pod_span := (span_x1 - span_x0) * 0.86
		var cell_hx := pod_span / float(pod_cols * 2) * 0.78
		var cell_hy := maxf(0.036, waist * 0.34)
		for side_sign in [-1.0, 1.0]:
			var cy := float(side_sign) * (waist * 0.82)
			for ci in range(pod_cols):
				var cu := (float(ci) + 0.5) / float(pod_cols)
				var cx := lerpf(span_x0 + 0.04, span_x1 - 0.04, cu)
				_append_rect(verts, cols, cx, cy, cell_hx, cell_hy, COL_CELL_RECESS, COL_CELL_RIM, 0.008)
	elif tier_key != "escort":
		# Cruiser & Waller broadside magazine / launcher recessed cells
		var cell_n := 3 if tier_key == "cruiser" else 4
		var cell_hx := ((span_x1 - span_x0) / float(cell_n * 2)) * 0.64
		var cell_hy := maxf(0.024, waist * 0.22)
		for side_sign in [-1.0, 1.0]:
			var cy := float(side_sign) * (waist * 0.68)
			for ci in range(cell_n):
				var cu := (float(ci) + 0.5) / float(cell_n)
				var cx := lerpf(span_x0 + 0.04, span_x1 - 0.04, cu)
				_append_rect(verts, cols, cx, cy, cell_hx, cell_hy, COL_CELL_RECESS, COL_CELL_RIM, 0.007)

	# 5. Faction-specific CAD superstructure / armor patch accents
	if faction_key == "haven":
		# Heavy boxy dorsal bridge citadel
		_append_rect(verts, cols, 0.14, 0.0, 0.11, maxf(0.042, waist * 0.44), COL_SPINE_DECK, COL_RIM, 0.009)
	elif faction_key == "andermani":
		# Angled dorsal chevron ribs on prow hammerhead
		var px_f := fwd_start + head * 0.14
		_append_segment(verts, cols, Vector2(px_f, -fwd * 0.48), Vector2(px_f + 0.11, 0.0), 0.011, COL_RIB)
		_append_segment(verts, cols, Vector2(px_f, fwd * 0.48), Vector2(px_f + 0.11, 0.0), 0.011, COL_RIB)
	elif faction_key == "silesia":
		# Asymmetric utility patch plate & auxiliary sensor blister
		_append_rect(verts, cols, -0.15, -waist * 0.85, 0.10, maxf(0.032, waist * 0.26), COL_SPINE_DECK, COL_CELL_RIM, 0.008)
	else:
		# RMN sleek stepped forward citadel & aft engineering spine cap
		_append_rect(verts, cols, fwd_start - 0.06, 0.0, 0.08, maxf(0.036, waist * 0.42), COL_SPINE_DECK, COL_RIM, 0.008)

	# 6. Turret blisters & forward/aft chase mount ticks
	var t_r := 0.034 if tier_key == "escort" else (0.042 if tier_key == "cruiser" else 0.048)
	_append_oct_blister(verts, cols, fwd_start + head * 0.14, 0.0, t_r, COL_TURRET)
	_append_oct_blister(verts, cols, aft_start - head * 0.10, 0.0, t_r * 0.88, COL_TURRET)
	if tier_key == "waller" or tier_key == "podnought":
		_append_oct_blister(verts, cols, 0.04, 0.0, t_r * 0.92, COL_TURRET)
	# Chase weapon mount ticks at bow & stern
	_append_segment(verts, cols, Vector2(0.86, -fwd * 0.24), Vector2(0.99, -fwd * 0.24), 0.009, COL_TURRET)
	_append_segment(verts, cols, Vector2(0.86, fwd * 0.24), Vector2(0.99, fwd * 0.24), 0.009, COL_TURRET)
	_append_segment(verts, cols, Vector2(-0.98, -aft * 0.22), Vector2(-0.87, -aft * 0.22), 0.009, COL_TURRET)
	_append_segment(verts, cols, Vector2(-0.98, aft * 0.22), Vector2(-0.87, aft * 0.22), 0.009, COL_TURRET)

	# 7. Crisp outer hull CAD border
	_append_polyline_closed(verts, cols, poly, 0.020, COL_RIM)

	# 8. High-contrast impeller ring bands across forward & aft hammerheads
	var ring_xs_fwd: Array = [fwd_start + head * 0.24, fwd_start + head * 0.50, fwd_start + head * 0.74] if (tier_key == "waller" or tier_key == "podnought") else [fwd_start + head * 0.28, fwd_start + head * 0.62]
	var ring_xs_aft: Array = [aft_start - head * 0.22, aft_start - head * 0.46, aft_start - head * 0.68] if (tier_key == "waller" or tier_key == "podnought") else [aft_start - head * 0.24, aft_start - head * 0.54]
	for x_raw in ring_xs_fwd:
		var xf := float(x_raw)
		_append_segment(verts, cols, Vector2(xf, -fwd * 0.90), Vector2(xf, fwd * 0.90), 0.022, COL_IMPELLER_CH)
		_append_segment(verts, cols, Vector2(xf, -fwd * 0.86), Vector2(xf, fwd * 0.86), 0.011, COL_IMPELLER_BAND)
	for x_raw in ring_xs_aft:
		var xa := float(x_raw)
		_append_segment(verts, cols, Vector2(xa, -aft * 0.90), Vector2(xa, aft * 0.90), 0.022, COL_IMPELLER_CH)
		_append_segment(verts, cols, Vector2(xa, -aft * 0.86), Vector2(xa, aft * 0.86), 0.011, COL_IMPELLER_BAND)

	# 9. Forward nose alignment chevron / heading tick
	_append_segment(verts, cols, Vector2(1.00, 0.0), Vector2(1.24, 0.0), 0.016, COL_RIM)


static func _build_clac(verts: PackedVector2Array, cols: PackedColorArray, _faction_key: String, high_detail: bool) -> void:
	var poly := ShipSilhouetteType.clac_outline()
	if not high_detail:
		_append_polygon(verts, cols, poly, COL_LOD_FILL)
		_append_polyline_closed(verts, cols, poly, 0.032, COL_LOD_RIM)
		_append_segment(verts, cols, Vector2(1.00, 0.0), Vector2(1.22, 0.0), 0.024, COL_RIM)
		return
	_append_polygon(verts, cols, poly, COL_HULL_DARK)
	# Twin internal LAC hangar deck bays
	_append_rect(verts, cols, -0.01, -0.27, 0.34, 0.14, COL_CELL_RECESS, COL_CELL_RIM, 0.010)
	_append_rect(verts, cols, -0.01, 0.27, 0.34, 0.14, COL_CELL_RECESS, COL_CELL_RIM, 0.010)
	# Flight deck recovery rails
	for x_bay in [-0.22, 0.0, 0.22]:
		_append_segment(verts, cols, Vector2(float(x_bay), -0.44), Vector2(float(x_bay), 0.44), 0.010, COL_RIB)
	_append_segment(verts, cols, Vector2(-0.46, 0.0), Vector2(0.56, 0.0), 0.020, COL_SPINE_DECK)
	# Prow & stern impeller bands
	for xi in [0.70, 0.84]:
		_append_segment(verts, cols, Vector2(float(xi), -0.37), Vector2(float(xi), 0.37), 0.020, COL_IMPELLER_CH)
		_append_segment(verts, cols, Vector2(float(xi), -0.35), Vector2(float(xi), 0.35), 0.010, COL_IMPELLER_BAND)
	for xi in [-0.72, -0.84]:
		_append_segment(verts, cols, Vector2(float(xi), -0.35), Vector2(float(xi), 0.35), 0.020, COL_IMPELLER_CH)
		_append_segment(verts, cols, Vector2(float(xi), -0.33), Vector2(float(xi), 0.33), 0.010, COL_IMPELLER_BAND)
	_append_oct_blister(verts, cols, 0.60, 0.0, 0.045, COL_TURRET)
	_append_polyline_closed(verts, cols, poly, 0.020, COL_RIM)
	_append_segment(verts, cols, Vector2(1.00, 0.0), Vector2(1.24, 0.0), 0.016, COL_RIM)


static func _build_lac(verts: PackedVector2Array, cols: PackedColorArray, _faction_key: String, high_detail: bool) -> void:
	var poly := ShipSilhouetteType.lac_outline()
	if not high_detail:
		_append_polygon(verts, cols, poly, COL_LOD_FILL)
		_append_polyline_closed(verts, cols, poly, 0.040, COL_LOD_RIM)
		return
	_append_polygon(verts, cols, poly, COL_HULL_ARMOR)
	_append_segment(verts, cols, Vector2(-0.55, 0.0), Vector2(0.88, 0.0), 0.028, COL_TURRET)
	_append_segment(verts, cols, Vector2(-0.48, -0.34), Vector2(-0.48, 0.34), 0.022, COL_IMPELLER_BAND)
	_append_polyline_closed(verts, cols, poly, 0.028, COL_RIM)


static func _build_merchant(verts: PackedVector2Array, cols: PackedColorArray, _faction_key: String, high_detail: bool) -> void:
	var poly := ShipSilhouetteType.transport_outline()
	if not high_detail:
		_append_polygon(verts, cols, poly, COL_LOD_FILL)
		_append_polyline_closed(verts, cols, poly, 0.030, COL_LOD_RIM)
		_append_segment(verts, cols, Vector2(0.98, 0.0), Vector2(1.20, 0.0), 0.022, COL_RIM)
		return
	_append_polygon(verts, cols, poly, COL_HULL_DARK)
	# Segmented modular cargo containers
	for cx in [-0.30, -0.02, 0.26]:
		_append_rect(verts, cols, float(cx), -0.22, 0.11, 0.17, COL_HULL_ARMOR, COL_CELL_RIM, 0.009)
		_append_rect(verts, cols, float(cx), 0.22, 0.11, 0.17, COL_HULL_ARMOR, COL_CELL_RIM, 0.009)
	_append_segment(verts, cols, Vector2(-0.50, 0.0), Vector2(0.56, 0.0), 0.020, COL_SPINE_DECK)
	_append_rect(verts, cols, 0.72, 0.0, 0.10, 0.14, COL_SPINE_DECK, COL_RIM, 0.009)
	_append_segment(verts, cols, Vector2(-0.82, -0.32), Vector2(-0.82, 0.32), 0.020, COL_IMPELLER_CH)
	_append_segment(verts, cols, Vector2(-0.82, -0.30), Vector2(-0.82, 0.30), 0.010, COL_IMPELLER_BAND)
	_append_polyline_closed(verts, cols, poly, 0.020, COL_RIM)
	_append_segment(verts, cols, Vector2(0.98, 0.0), Vector2(1.20, 0.0), 0.016, COL_RIM)
