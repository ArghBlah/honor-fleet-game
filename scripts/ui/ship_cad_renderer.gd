# Build 181 / 182 (Option 2 Phases 1 & 2): Holographic Blueprint CAD Ship Renderer + Dynamic FX.
# Pre-bakes faction x hull_tier x LOD 2D ArrayMeshes once in unit ship-space (x forward, y starboard)
# and layers cached impeller-ring and pod-load overlays so every ship animates throttle shimmer,
# pod magazine depletion, impact hit-flash, and hull-damage flicker at 24v24-50v50+ frame rates.
class_name ShipCadRenderer
extends RefCounted

const ShipSilhouetteType = preload("res://scripts/ui/ship_silhouette.gd")

const LOD_HIGH_MIN_PX := 13.0

const TIER_HEFT := {
	"escort": 0.22,
	"cruiser": 0.54,
	"waller": 0.84,
	"podnought": 1.00,
}

# Luminous holographic blueprint vertex colors (multiplied by the ship's IFF/group color in draw_mesh).
const COL_GLASS_FILL := Color(0.55, 0.65, 0.75, 0.22)
const COL_INNER_FILL := Color(0.75, 0.85, 0.95, 0.28)
const COL_CELL_GLASS := Color(0.18, 0.24, 0.30, 0.42)
const COL_POD_LOAD := Color(0.85, 0.95, 1.05, 0.82)
const COL_GLOW_HALO := Color(1.05, 1.12, 1.20, 0.22)
const COL_LINE_MAIN := Color(1.22, 1.28, 1.35, 0.96)
const COL_LINE_FINE := Color(1.02, 1.08, 1.15, 0.84)
const COL_LINE_MICRO := Color(0.92, 0.98, 1.05, 0.68)
const COL_IMPELLER_CH := Color(0.32, 0.38, 0.44, 0.42)
const COL_PIP_BRIGHT := Color(1.38, 1.42, 1.48, 0.98)
const COL_LOD_FILL := Color(0.68, 0.76, 0.84, 0.42)
const COL_LOD_RIM := Color(1.26, 1.30, 1.36, 0.95)

static var _mesh_cache: Dictionary = {}
static var _impeller_cache: Dictionary = {}
static var _podfill_cache: Dictionary = {}


static func clear_cache() -> void:
	_mesh_cache.clear()
	_impeller_cache.clear()
	_podfill_cache.clear()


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


static func draw_ship(
	canvas: CanvasItem,
	ship: Dictionary,
	tons: int,
	centre: Vector2,
	facing: float,
	half_len: float,
	col: Color,
	fallback_faction: String = "manticore",
	is_disguised_qship: bool = false,
	wedge_strength: float = 0.0,
	hit_flash: float = 0.0,
	hull_frac: float = 1.0
) -> void:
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

	var phase := float(absi(str(ship.get("id", "0")).hash()) % 1000) * 0.017
	var now_s: float = float(canvas.get("game_time")) if canvas != null and canvas.get("game_time") != null else 0.0
	var draw_col := col

	# Phase 2: Damaged hull electrical flicker (< 55% integrity on living ships).
	var alive := bool(ship.get("alive", true))
	var clean_hull := clampf(hull_frac, 0.0, 1.0)
	if alive and clean_hull < 0.55:
		var dmg_sev := clampf((0.55 - clean_hull) / 0.45, 0.0, 1.0)
		var flk := maxf(0.0, sin(now_s * 17.0 + phase) * sin(now_s * 43.0 + phase * 1.7))
		if flk > (0.72 - 0.30 * dmg_sev):
			var dmg_col := Color(1.0, 0.40, 0.22, draw_col.a)
			draw_col = draw_col.lerp(dmg_col, dmg_sev * 0.52)

	# Phase 2: Impact hit-flash boost toward white-gold on incoming strikes.
	var flash_amt := clampf(hit_flash, 0.0, 1.0)
	if flash_amt > 0.01:
		var flash_col := Color(1.42, 1.38, 1.24, draw_col.a)
		draw_col = draw_col.lerp(flash_col, flash_amt * 0.72)

	# Layer 1: Base cached CAD blueprint mesh.
	canvas.draw_mesh(mesh, null, xform, draw_col)

	# Layer 2: Dynamic pod-bay load fill for Podnoughts (dims proportionally as pods are expended).
	if tk == "podnought" and high_detail:
		var pod_mesh := get_podfill_mesh(fk, tk, high_detail)
		if pod_mesh != null:
			var pods_max := int(ship.get("pods_max", 0))
			var pods_left := int(ship.get("pods_left", pods_max))
			var p_frac := clampf(float(pods_left) / float(maxi(1, pods_max)), 0.0, 1.0) if pods_max > 0 else 1.0
			if p_frac > 0.02:
				var pod_col := Color(
					draw_col.r * (0.95 + 0.25 * p_frac),
					draw_col.g * (0.95 + 0.28 * p_frac),
					draw_col.b * (1.00 + 0.30 * p_frac),
					clampf(draw_col.a * (0.14 + 0.62 * p_frac), 0.0, 1.0)
				)
				canvas.draw_mesh(pod_mesh, null, xform, pod_col)

	# Layer 3: Animated impeller ring shimmer proportional to active throttle / wedge power.
	var imp_mesh := get_impeller_mesh(fk, tk, high_detail)
	if imp_mesh != null:
		var imp_w := clampf(wedge_strength, 0.0, 1.0)
		var imp_pulse := 0.38 if imp_w <= 0.01 else lerpf(0.72, 1.28, imp_w) * (0.86 + 0.14 * sin(now_s * 7.5 + phase))
		if alive and clean_hull < 0.35:
			imp_pulse *= lerpf(0.72, 1.0, clean_hull / 0.35)
		imp_pulse = maxf(imp_pulse, 1.0 + flash_amt * 0.40) if flash_amt > 0.01 else imp_pulse
		var imp_col := Color(
			draw_col.r * imp_pulse,
			draw_col.g * imp_pulse,
			draw_col.b * imp_pulse,
			clampf(draw_col.a * maxf(0.45, imp_pulse), 0.0, 1.0)
		)
		canvas.draw_mesh(imp_mesh, null, xform, imp_col)


static func get_mesh(faction_key: String, tier_key: String, high_detail: bool) -> ArrayMesh:
	var lod_key := "high" if high_detail else "lod"
	var cache_key := "%s|%s|%s" % [faction_key, tier_key, lod_key]
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key] as ArrayMesh
	_bake_cache_entry(faction_key, tier_key, high_detail, cache_key)
	return _mesh_cache[cache_key] as ArrayMesh


static func get_impeller_mesh(faction_key: String, tier_key: String, high_detail: bool) -> ArrayMesh:
	var lod_key := "high" if high_detail else "lod"
	var cache_key := "%s|%s|%s" % [faction_key, tier_key, lod_key]
	if _impeller_cache.has(cache_key):
		return _impeller_cache[cache_key] as ArrayMesh
	_bake_cache_entry(faction_key, tier_key, high_detail, cache_key)
	return _impeller_cache.get(cache_key, null) as ArrayMesh


static func get_podfill_mesh(faction_key: String, tier_key: String, high_detail: bool) -> ArrayMesh:
	var lod_key := "high" if high_detail else "lod"
	var cache_key := "%s|%s|%s" % [faction_key, tier_key, lod_key]
	if _podfill_cache.has(cache_key):
		return _podfill_cache[cache_key] as ArrayMesh
	_bake_cache_entry(faction_key, tier_key, high_detail, cache_key)
	return _podfill_cache.get(cache_key, null) as ArrayMesh


static func _pack_mesh(verts: PackedVector2Array, cols: PackedColorArray) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if not verts.is_empty():
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_COLOR] = cols
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _bake_cache_entry(faction_key: String, tier_key: String, high_detail: bool, cache_key: String) -> void:
	var verts := PackedVector2Array()
	var cols := PackedColorArray()
	var imp_verts := PackedVector2Array()
	var imp_cols := PackedColorArray()
	var pod_verts := PackedVector2Array()
	var pod_cols := PackedColorArray()

	if tier_key == "merchant":
		_build_merchant(verts, cols, imp_verts, imp_cols, faction_key, high_detail)
	elif tier_key == "lac":
		_build_lac(verts, cols, imp_verts, imp_cols, faction_key, high_detail)
	elif tier_key == "clac":
		_build_clac(verts, cols, imp_verts, imp_cols, faction_key, high_detail)
	else:
		_build_warship(verts, cols, imp_verts, imp_cols, pod_verts, pod_cols, faction_key, tier_key, high_detail)

	_mesh_cache[cache_key] = _pack_mesh(verts, cols)
	_impeller_cache[cache_key] = _pack_mesh(imp_verts, imp_cols) if not imp_verts.is_empty() else null
	_podfill_cache[cache_key] = _pack_mesh(pod_verts, pod_cols) if not pod_verts.is_empty() else null


static func _mirror_polygon(right: Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p_item in right:
		var p: Vector2 = p_item
		pts.append(p)
	for i in range(right.size() - 1, -1, -1):
		var p: Vector2 = right[i]
		pts.append(Vector2(p.x, -p.y))
	return pts


static func _inset_poly(poly: PackedVector2Array, scale_x: float, scale_y: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in poly:
		out.append(Vector2(p.x * scale_x, p.y * scale_y))
	return out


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


static func _append_glow_segment(verts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, core_hw: float, core_col: Color, halo_mult: float = 2.5, halo_col: Color = COL_GLOW_HALO) -> void:
	if halo_mult > 1.0 and halo_col.a > 0.005:
		_append_segment(verts, cols, a, b, core_hw * halo_mult, halo_col)
	_append_segment(verts, cols, a, b, core_hw, core_col)


static func _append_glow_polyline_closed(verts: PackedVector2Array, cols: PackedColorArray, poly: PackedVector2Array, core_hw: float, core_col: Color, add_halo: bool = true) -> void:
	var n := poly.size()
	if n < 2:
		return
	if add_halo:
		for i in range(n):
			_append_segment(verts, cols, poly[i], poly[(i + 1) % n], core_hw * 2.5, COL_GLOW_HALO)
	for i in range(n):
		_append_segment(verts, cols, poly[i], poly[(i + 1) % n], core_hw, core_col)


static func _append_wire_rect(verts: PackedVector2Array, cols: PackedColorArray, cx: float, cy: float, hx: float, hy: float, fill_col: Color, line_hw: float, line_col: Color, add_halo: bool = false) -> void:
	var p0 := Vector2(cx - hx, cy - hy)
	var p1 := Vector2(cx + hx, cy - hy)
	var p2 := Vector2(cx + hx, cy + hy)
	var p3 := Vector2(cx - hx, cy + hy)
	if fill_col.a > 0.005:
		verts.append(p0)
		verts.append(p1)
		verts.append(p2)
		verts.append(p0)
		verts.append(p2)
		verts.append(p3)
		for _i in range(6):
			cols.append(fill_col)
	if line_col.a > 0.005 and line_hw > 0.0:
		var loop := PackedVector2Array([p0, p1, p2, p3])
		_append_glow_polyline_closed(verts, cols, loop, line_hw, line_col, add_halo)


static func _append_ring_node(verts: PackedVector2Array, cols: PackedColorArray, cx: float, cy: float, r_outer: float, r_inner: float, ring_col: Color, core_col: Color) -> void:
	var center := Vector2(cx, cy)
	var steps := 10
	var hw_ring := maxf(0.004, r_outer * 0.14)
	for i in range(steps):
		var a0 := float(i) * (TAU / float(steps))
		var a1 := float(i + 1) * (TAU / float(steps))
		var p0 := center + Vector2(cos(a0), sin(a0)) * r_outer
		var p1 := center + Vector2(cos(a1), sin(a1)) * r_outer
		_append_segment(verts, cols, p0, p1, hw_ring, ring_col)
	if r_inner > 0.001:
		for i in range(steps):
			var a0 := float(i) * (TAU / float(steps))
			var a1 := float(i + 1) * (TAU / float(steps))
			verts.append(center)
			verts.append(center + Vector2(cos(a0), sin(a0)) * r_inner)
			verts.append(center + Vector2(cos(a1), sin(a1)) * r_inner)
			cols.append(core_col)
			cols.append(core_col)
			cols.append(core_col)


static func _faction_warship_shape(faction_key: String, h: float) -> Dictionary:
	var fwd := lerpf(0.40, 0.64, h)
	var aft := fwd * 0.91
	var waist := lerpf(0.13, 0.26, h)
	var head := lerpf(0.34, 0.31, h)
	var fwd_start := 1.0 - head
	var aft_start := -1.0 + head * 0.94
	var poly := PackedVector2Array()

	match faction_key:
		"haven":
			var h_fwd := fwd * 1.05
			var h_aft := aft * 1.06
			var h_waist := waist * 1.15
			poly = _mirror_polygon([
				Vector2(1.00, h_fwd * 0.78),
				Vector2(0.92, h_fwd),
				Vector2(fwd_start, h_fwd),
				Vector2(fwd_start - 0.04, h_waist),
				Vector2(aft_start + 0.04, h_waist),
				Vector2(aft_start, h_aft),
				Vector2(-0.92, h_aft),
				Vector2(-1.00, h_aft * 0.84),
			])
			return {"poly": poly, "fwd": h_fwd, "aft": h_aft, "waist": h_waist, "fwd_start": fwd_start, "aft_start": aft_start, "head": head}
		"andermani":
			var a_fwd := fwd * 1.05
			var a_aft := aft * 0.98
			var a_waist := waist * 0.95
			poly = _mirror_polygon([
				Vector2(1.04, a_fwd * 0.26),
				Vector2(0.84, a_fwd * 0.88),
				Vector2(fwd_start - 0.02, a_fwd),
				Vector2(fwd_start - 0.08, a_waist),
				Vector2(aft_start + 0.08, a_waist),
				Vector2(aft_start, a_aft),
				Vector2(-0.84, a_aft * 0.92),
				Vector2(-1.00, a_aft * 0.56),
			])
			return {"poly": poly, "fwd": a_fwd, "aft": a_aft, "waist": a_waist, "fwd_start": fwd_start, "aft_start": aft_start, "head": head}
		"silesia":
			var s_fwd := fwd * 0.97
			var s_aft := aft * 0.95
			var s_waist := waist * 1.05
			poly = PackedVector2Array([
				Vector2(1.00, s_fwd * 0.56),
				Vector2(0.90, s_fwd * 0.92),
				Vector2(0.80, s_fwd),
				Vector2(fwd_start, s_fwd * 0.96),
				Vector2(fwd_start - 0.06, s_waist * 1.16),
				Vector2(0.08, s_waist * 1.16),
				Vector2(0.02, s_waist * 0.94),
				Vector2(aft_start + 0.05, s_waist * 0.94),
				Vector2(aft_start, s_aft),
				Vector2(-0.88, s_aft * 0.96),
				Vector2(-1.00, s_aft * 0.66),
				Vector2(-1.00, -s_aft * 0.66),
				Vector2(-0.88, -s_aft * 0.96),
				Vector2(aft_start, -s_aft),
				Vector2(aft_start + 0.05, -s_waist),
				Vector2(-0.12, -s_waist),
				Vector2(-0.18, -s_waist * 1.22),
				Vector2(fwd_start - 0.06, -s_waist * 0.94),
				Vector2(fwd_start, -s_fwd),
				Vector2(0.80, -s_fwd),
				Vector2(0.90, -s_fwd * 0.92),
				Vector2(1.00, -s_fwd * 0.56),
			])
			return {"poly": poly, "fwd": s_fwd, "aft": s_aft, "waist": s_waist, "fwd_start": fwd_start, "aft_start": aft_start, "head": head}
		_:
			poly = _mirror_polygon([
				Vector2(1.00, fwd * 0.44),
				Vector2(0.94, fwd * 0.78),
				Vector2(0.84, fwd),
				Vector2(fwd_start + 0.03, fwd),
				Vector2(fwd_start - 0.02, fwd * 0.74),
				Vector2(fwd_start - 0.08, waist),
				Vector2(aft_start + 0.08, waist),
				Vector2(aft_start + 0.02, aft * 0.74),
				Vector2(aft_start, aft),
				Vector2(-0.86, aft),
				Vector2(-0.95, aft * 0.80),
				Vector2(-1.00, aft * 0.52),
			])
			return {"poly": poly, "fwd": fwd, "aft": aft, "waist": waist, "fwd_start": fwd_start, "aft_start": aft_start, "head": head}


static func _build_warship(
	verts: PackedVector2Array,
	cols: PackedColorArray,
	imp_verts: PackedVector2Array,
	imp_cols: PackedColorArray,
	pod_verts: PackedVector2Array,
	pod_cols: PackedColorArray,
	faction_key: String,
	tier_key: String,
	high_detail: bool
) -> void:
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
		_append_polygon(verts, cols, poly, COL_LOD_FILL)
		_append_glow_polyline_closed(verts, cols, poly, 0.018, COL_LOD_RIM, true)
		_append_segment(verts, cols, Vector2(aft_start + 0.02, 0.0), Vector2(fwd_start - 0.02, 0.0), 0.012, COL_LINE_FINE)
		for x_f in [fwd_start + head * 0.30, fwd_start + head * 0.64]:
			_append_segment(verts, cols, Vector2(float(x_f), -fwd * 0.86), Vector2(float(x_f), fwd * 0.86), 0.015, COL_IMPELLER_CH)
			_append_segment(imp_verts, imp_cols, Vector2(float(x_f), -fwd * 0.86), Vector2(float(x_f), fwd * 0.86), 0.012, COL_PIP_BRIGHT)
		for x_a in [aft_start - head * 0.28, aft_start - head * 0.60]:
			_append_segment(verts, cols, Vector2(float(x_a), -aft * 0.86), Vector2(float(x_a), aft * 0.86), 0.015, COL_IMPELLER_CH)
			_append_segment(imp_verts, imp_cols, Vector2(float(x_a), -aft * 0.86), Vector2(float(x_a), aft * 0.86), 0.012, COL_PIP_BRIGHT)
		_append_segment(verts, cols, Vector2(0.99, 0.0), Vector2(1.20, 0.0), 0.016, COL_LINE_MAIN)
		return

	# High-detail Holographic Blueprint CAD Ship:
	_append_polygon(verts, cols, poly, COL_GLASS_FILL)
	_append_wire_rect(verts, cols, 0.0, 0.0, (fwd_start - aft_start) * 0.49, waist * 0.56, COL_INNER_FILL, 0.005, COL_LINE_MICRO, false)
	_append_wire_rect(verts, cols, (1.0 + fwd_start) * 0.49, 0.0, head * 0.34, fwd * 0.60, COL_INNER_FILL, 0.005, COL_LINE_FINE, false)
	_append_wire_rect(verts, cols, (-1.0 + aft_start) * 0.49, 0.0, head * 0.32, aft * 0.58, COL_INNER_FILL, 0.005, COL_LINE_FINE, false)

	_append_glow_polyline_closed(verts, cols, poly, 0.011, COL_LINE_MAIN, true)
	var inset_poly := _inset_poly(poly, 0.94, 0.88)
	_append_glow_polyline_closed(verts, cols, inset_poly, 0.005, COL_LINE_FINE, false)

	# Impeller structural channels on base mesh + animated pulsing bands in imp_verts
	var ring_xs_fwd: Array = [fwd_start + head * 0.18, fwd_start + head * 0.42, fwd_start + head * 0.66, fwd_start + head * 0.86] if (tier_key == "waller" or tier_key == "podnought") else ([fwd_start + head * 0.24, fwd_start + head * 0.52, fwd_start + head * 0.80] if tier_key == "cruiser" else [fwd_start + head * 0.28, fwd_start + head * 0.68])
	var ring_xs_aft: Array = [aft_start - head * 0.16, aft_start - head * 0.38, aft_start - head * 0.60, aft_start - head * 0.80] if (tier_key == "waller" or tier_key == "podnought") else ([aft_start - head * 0.22, aft_start - head * 0.48, aft_start - head * 0.74] if tier_key == "cruiser" else [aft_start - head * 0.26, aft_start - head * 0.62])
	for x_raw in ring_xs_fwd:
		var xf := float(x_raw)
		_append_segment(verts, cols, Vector2(xf, -fwd * 0.88), Vector2(xf, fwd * 0.88), 0.009, COL_IMPELLER_CH)
		_append_glow_segment(imp_verts, imp_cols, Vector2(xf, -fwd * 0.88), Vector2(xf, fwd * 0.88), 0.006, COL_PIP_BRIGHT, 2.2, COL_GLOW_HALO)
	for x_raw in ring_xs_aft:
		var xa := float(x_raw)
		_append_segment(verts, cols, Vector2(xa, -aft * 0.88), Vector2(xa, aft * 0.88), 0.009, COL_IMPELLER_CH)
		_append_glow_segment(imp_verts, imp_cols, Vector2(xa, -aft * 0.88), Vector2(xa, aft * 0.88), 0.006, COL_PIP_BRIGHT, 2.2, COL_GLOW_HALO)
	for y_s in [-0.74, 0.74]:
		_append_segment(verts, cols, Vector2(fwd_start + head * 0.10, fwd * float(y_s)), Vector2(0.92, fwd * float(y_s)), 0.004, COL_LINE_MICRO)
		_append_segment(verts, cols, Vector2(-0.90, aft * float(y_s)), Vector2(aft_start - head * 0.10, aft * float(y_s)), 0.004, COL_LINE_MICRO)

	var span_x0 := aft_start + 0.08
	var span_x1 := fwd_start - 0.08
	_append_glow_segment(verts, cols, Vector2(-0.92, 0.0), Vector2(0.94, 0.0), 0.006, COL_LINE_MAIN, 2.0, COL_GLOW_HALO)
	for y_rail in [-waist * 0.34, waist * 0.34]:
		_append_segment(verts, cols, Vector2(span_x0, float(y_rail)), Vector2(span_x1, float(y_rail)), 0.004, COL_LINE_FINE)

	var rib_count := 5 if tier_key == "escort" else (7 if tier_key == "cruiser" else (9 if tier_key == "waller" else 11))
	for ri in range(rib_count):
		var u := 0.5 if rib_count <= 1 else float(ri) / float(rib_count - 1)
		var rx := lerpf(span_x0 + 0.02, span_x1 - 0.02, u)
		_append_segment(verts, cols, Vector2(rx, -waist * 0.90), Vector2(rx, waist * 0.90), 0.0045, COL_LINE_FINE)
		if (tier_key == "waller" or tier_key == "podnought") and ri < rib_count - 1:
			var rx_next := lerpf(span_x0 + 0.02, span_x1 - 0.02, float(ri + 1) / float(rib_count - 1))
			_append_segment(verts, cols, Vector2(rx, -waist * 0.34), Vector2(rx_next, waist * 0.34), 0.003, COL_LINE_MICRO)
			_append_segment(verts, cols, Vector2(rx, waist * 0.34), Vector2(rx_next, -waist * 0.34), 0.003, COL_LINE_MICRO)

	var grid_cols := 6 if tier_key == "podnought" else (5 if (tier_key == "waller" or tier_key == "cruiser") else 3)
	var grid_rows := 2 if (tier_key == "podnought" or tier_key == "waller") else 1
	var bay_hx := (span_x1 - span_x0) * 0.44
	var bay_cx := (span_x0 + span_x1) * 0.50
	var bay_hy := waist * (0.28 if grid_rows == 2 else 0.17)
	var bay_y_offset := waist * (0.76 if grid_rows == 2 else 0.66)
	for side_sign in [-1.0, 1.0]:
		var b_cy := float(side_sign) * bay_y_offset
		_append_wire_rect(verts, cols, bay_cx, b_cy, bay_hx, bay_hy, COL_CELL_GLASS, 0.0055, COL_LINE_MAIN, false)
		if tier_key == "podnought":
			_append_wire_rect(pod_verts, pod_cols, bay_cx, b_cy, bay_hx * 0.94, bay_hy * 0.84, COL_POD_LOAD, 0.0, Color(0, 0, 0, 0), false)
		for ci in range(1, grid_cols):
			var gx := bay_cx - bay_hx + (2.0 * bay_hx) * (float(ci) / float(grid_cols))
			_append_segment(verts, cols, Vector2(gx, b_cy - bay_hy), Vector2(gx, b_cy + bay_hy), 0.004, COL_LINE_FINE)
		if grid_rows == 2:
			_append_segment(verts, cols, Vector2(bay_cx - bay_hx, b_cy), Vector2(bay_cx + bay_hx, b_cy), 0.004, COL_LINE_FINE)

	if faction_key == "haven":
		_append_wire_rect(verts, cols, 0.16, 0.0, 0.10, maxf(0.05, waist * 0.46), COL_INNER_FILL, 0.006, COL_LINE_MAIN, false)
	elif faction_key == "andermani":
		var px_f := fwd_start + head * 0.12
		_append_glow_segment(verts, cols, Vector2(px_f, -fwd * 0.54), Vector2(px_f + 0.14, 0.0), 0.0055, COL_LINE_MAIN, 1.8, COL_GLOW_HALO)
		_append_glow_segment(verts, cols, Vector2(px_f, fwd * 0.54), Vector2(px_f + 0.14, 0.0), 0.0055, COL_LINE_MAIN, 1.8, COL_GLOW_HALO)
	elif faction_key == "silesia":
		_append_wire_rect(verts, cols, -0.14, -waist * 0.88, 0.11, maxf(0.036, waist * 0.24), COL_INNER_FILL, 0.005, COL_LINE_MAIN, false)
	else:
		_append_wire_rect(verts, cols, fwd_start - 0.04, 0.0, 0.06, maxf(0.042, waist * 0.40), COL_INNER_FILL, 0.005, COL_LINE_FINE, false)

	var r_cit := 0.046 if tier_key == "escort" else (0.056 if tier_key == "cruiser" else 0.068)
	_append_ring_node(verts, cols, fwd_start + head * 0.22, 0.0, r_cit, r_cit * 0.28, COL_LINE_MAIN, COL_PIP_BRIGHT)
	_append_ring_node(verts, cols, aft_start - head * 0.18, 0.0, r_cit * 0.88, r_cit * 0.25, COL_LINE_MAIN, COL_PIP_BRIGHT)
	if tier_key == "waller" or tier_key == "podnought":
		_append_ring_node(verts, cols, 0.0, 0.0, r_cit * 0.96, r_cit * 0.28, COL_LINE_MAIN, COL_PIP_BRIGHT)
		_append_ring_node(verts, cols, fwd_start + head * 0.56, -fwd * 0.34, r_cit * 0.52, r_cit * 0.18, COL_LINE_FINE, COL_PIP_BRIGHT)
		_append_ring_node(verts, cols, fwd_start + head * 0.56, fwd * 0.34, r_cit * 0.52, r_cit * 0.18, COL_LINE_FINE, COL_PIP_BRIGHT)

	for y_ch in [-fwd * 0.22, fwd * 0.22]:
		_append_segment(verts, cols, Vector2(0.84, float(y_ch)), Vector2(1.03, float(y_ch)), 0.005, COL_PIP_BRIGHT)
	for y_st in [-aft * 0.20, aft * 0.20]:
		_append_segment(verts, cols, Vector2(-1.02, float(y_st)), Vector2(-0.85, float(y_st)), 0.005, COL_PIP_BRIGHT)

	_append_glow_segment(verts, cols, Vector2(1.00, 0.0), Vector2(1.18, 0.0), 0.008, COL_LINE_MAIN, 2.0, COL_GLOW_HALO)


static func _build_clac(verts: PackedVector2Array, cols: PackedColorArray, imp_verts: PackedVector2Array, imp_cols: PackedColorArray, _faction_key: String, high_detail: bool) -> void:
	var poly := ShipSilhouetteType.clac_outline()
	if not high_detail:
		_append_polygon(verts, cols, poly, COL_LOD_FILL)
		_append_glow_polyline_closed(verts, cols, poly, 0.018, COL_LOD_RIM, true)
		_append_segment(imp_verts, imp_cols, Vector2(0.76, -0.35), Vector2(0.76, 0.35), 0.012, COL_PIP_BRIGHT)
		_append_segment(imp_verts, imp_cols, Vector2(-0.78, -0.33), Vector2(-0.78, 0.33), 0.012, COL_PIP_BRIGHT)
		_append_segment(verts, cols, Vector2(0.99, 0.0), Vector2(1.18, 0.0), 0.015, COL_LINE_MAIN)
		return
	_append_polygon(verts, cols, poly, COL_GLASS_FILL)
	_append_glow_polyline_closed(verts, cols, poly, 0.011, COL_LINE_MAIN, true)
	_append_glow_polyline_closed(verts, cols, _inset_poly(poly, 0.94, 0.88), 0.005, COL_LINE_FINE, false)
	for side_y in [-0.27, 0.27]:
		_append_wire_rect(verts, cols, -0.01, float(side_y), 0.34, 0.14, COL_CELL_GLASS, 0.006, COL_LINE_MAIN, false)
		for cx_b in [-0.18, -0.01, 0.16]:
			_append_segment(verts, cols, Vector2(float(cx_b), float(side_y) - 0.14), Vector2(float(cx_b), float(side_y) + 0.14), 0.004, COL_LINE_FINE)
	_append_glow_segment(verts, cols, Vector2(-0.52, 0.0), Vector2(0.58, 0.0), 0.006, COL_LINE_MAIN, 2.0, COL_GLOW_HALO)
	for xi in [0.68, 0.82]:
		_append_segment(verts, cols, Vector2(float(xi), -0.36), Vector2(float(xi), 0.36), 0.009, COL_IMPELLER_CH)
		_append_glow_segment(imp_verts, imp_cols, Vector2(float(xi), -0.36), Vector2(float(xi), 0.36), 0.006, COL_PIP_BRIGHT, 2.0, COL_GLOW_HALO)
	for xi in [-0.70, -0.84]:
		_append_segment(verts, cols, Vector2(float(xi), -0.34), Vector2(float(xi), 0.34), 0.009, COL_IMPELLER_CH)
		_append_glow_segment(imp_verts, imp_cols, Vector2(float(xi), -0.34), Vector2(float(xi), 0.34), 0.006, COL_PIP_BRIGHT, 2.0, COL_GLOW_HALO)
	_append_ring_node(verts, cols, 0.62, 0.0, 0.060, 0.020, COL_LINE_MAIN, COL_PIP_BRIGHT)
	_append_glow_segment(verts, cols, Vector2(1.00, 0.0), Vector2(1.18, 0.0), 0.008, COL_LINE_MAIN, 2.0, COL_GLOW_HALO)


static func _build_lac(verts: PackedVector2Array, cols: PackedColorArray, imp_verts: PackedVector2Array, imp_cols: PackedColorArray, _faction_key: String, high_detail: bool) -> void:
	var poly := ShipSilhouetteType.lac_outline()
	if not high_detail:
		_append_polygon(verts, cols, poly, COL_LOD_FILL)
		_append_glow_polyline_closed(verts, cols, poly, 0.022, COL_LOD_RIM, true)
		_append_segment(imp_verts, imp_cols, Vector2(-0.50, -0.32), Vector2(-0.50, 0.32), 0.012, COL_PIP_BRIGHT)
		return
	_append_polygon(verts, cols, poly, COL_INNER_FILL)
	_append_glow_polyline_closed(verts, cols, poly, 0.015, COL_LINE_MAIN, true)
	_append_glow_segment(verts, cols, Vector2(-0.62, 0.0), Vector2(0.88, 0.0), 0.010, COL_PIP_BRIGHT, 1.8, COL_GLOW_HALO)
	_append_glow_segment(imp_verts, imp_cols, Vector2(-0.48, -0.34), Vector2(-0.48, 0.34), 0.010, COL_PIP_BRIGHT, 1.8, COL_GLOW_HALO)


static func _build_merchant(verts: PackedVector2Array, cols: PackedColorArray, imp_verts: PackedVector2Array, imp_cols: PackedColorArray, _faction_key: String, high_detail: bool) -> void:
	var poly := ShipSilhouetteType.transport_outline()
	if not high_detail:
		_append_polygon(verts, cols, poly, COL_LOD_FILL)
		_append_glow_polyline_closed(verts, cols, poly, 0.018, COL_LOD_RIM, true)
		_append_segment(imp_verts, imp_cols, Vector2(-0.82, -0.30), Vector2(-0.82, 0.30), 0.012, COL_PIP_BRIGHT)
		_append_segment(verts, cols, Vector2(0.98, 0.0), Vector2(1.16, 0.0), 0.014, COL_LINE_MAIN)
		return
	_append_polygon(verts, cols, poly, COL_GLASS_FILL)
	_append_glow_polyline_closed(verts, cols, poly, 0.010, COL_LINE_MAIN, true)
	for cx in [-0.30, -0.02, 0.26]:
		_append_wire_rect(verts, cols, float(cx), -0.22, 0.11, 0.17, COL_INNER_FILL, 0.005, COL_LINE_FINE, false)
		_append_wire_rect(verts, cols, float(cx), 0.22, 0.11, 0.17, COL_INNER_FILL, 0.005, COL_LINE_FINE, false)
	_append_glow_segment(verts, cols, Vector2(-0.54, 0.0), Vector2(0.58, 0.0), 0.006, COL_LINE_MAIN, 1.8, COL_GLOW_HALO)
	_append_wire_rect(verts, cols, 0.72, 0.0, 0.09, 0.13, COL_INNER_FILL, 0.005, COL_LINE_MAIN, false)
	_append_segment(verts, cols, Vector2(-0.82, -0.32), Vector2(-0.82, 0.32), 0.010, COL_IMPELLER_CH)
	_append_glow_segment(imp_verts, imp_cols, Vector2(-0.82, -0.32), Vector2(-0.82, 0.32), 0.008, COL_PIP_BRIGHT, 1.8, COL_GLOW_HALO)
	_append_glow_segment(verts, cols, Vector2(0.98, 0.0), Vector2(1.16, 0.0), 0.008, COL_LINE_MAIN, 1.8, COL_GLOW_HALO)
