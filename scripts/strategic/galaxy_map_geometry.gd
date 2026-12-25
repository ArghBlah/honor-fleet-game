# Build 322: Pure 2D geometry helpers for the living 4X Galaxy Map.
# Zero SceneTree/Control dependencies — computes network zoom-to-fit, clipped Voronoi faction
# territory washes + external border segments, and screen-space label de-cluttering.
class_name GalaxyMapGeometry
extends RefCounted


static func faction_wash_color(owner_id: String) -> Color:
	match owner_id:
		"manticore":
			return Color(0.24, 0.84, 0.92, 1.0)
		"haven":
			return Color(0.88, 0.30, 0.28, 1.0)
		"andermani":
			return Color(0.95, 0.68, 0.22, 1.0)
		"silesia":
			return Color(0.26, 0.84, 0.54, 1.0)
		"neutral":
			return Color(0.50, 0.60, 0.68, 1.0)
		_:
			return Color(0.55, 0.65, 0.72, 1.0)


static func compute_network_fit(
	systems: Dictionary,
	vp_size: Vector2,
	pad_left: float = 28.0,
	pad_right: float = 28.0,
	pad_top: float = 114.0,
	pad_bottom: float = 42.0
) -> Dictionary:
	if systems.is_empty():
		return {"center": Vector2.ZERO, "zoom": 1.0}
	var eff_vp: Vector2 = vp_size
	if eff_vp.x < 120.0 or eff_vp.y < 120.0:
		eff_vp = Vector2(1920.0, 1080.0)
	var min_x: float = INF
	var max_x: float = -INF
	var min_y: float = INF
	var max_y: float = -INF
	for sid_raw in systems.keys():
		var sd: Dictionary = systems[sid_raw] as Dictionary
		var p: Vector2 = Vector2(sd.get("pos", Vector2.ZERO))
		if p.x < min_x:
			min_x = p.x
		if p.x > max_x:
			max_x = p.x
		if p.y < min_y:
			min_y = p.y
		if p.y > max_y:
			max_y = p.y
	# Extra world margins so outer labels (POTSDAM, SCHRONIENIE, BOLTHOLE) never clip
	min_x -= 68.0
	max_x += 136.0
	min_y -= 52.0
	max_y += 56.0
	var span_x: float = maxf(240.0, max_x - min_x)
	var span_y: float = maxf(180.0, max_y - min_y)
	var usable_w: float = maxf(320.0, eff_vp.x - pad_left - pad_right)
	var usable_h: float = maxf(240.0, eff_vp.y - pad_top - pad_bottom)
	var fit_zoom: float = clampf(minf(usable_w / span_x, usable_h / span_y), 0.42, 1.38)
	var world_mid := Vector2((min_x + max_x) * 0.5, (min_y + max_y) * 0.5)
	var scr_shift := Vector2((pad_right - pad_left) * 0.5, (pad_bottom - pad_top) * 0.5)
	return {"center": world_mid + scr_shift / maxf(0.1, fit_zoom), "zoom": fit_zoom}


static func _make_circle_poly(center: Vector2, radius: float, segs: int = 16) -> Dictionary:
	var pts: Array = []
	var tags: Array = []
	for i in range(segs):
		var a: float = (float(i) / float(segs)) * TAU
		pts.append(center + Vector2.from_angle(a) * radius)
		tags.append("outer")
	return {"pts": pts, "tags": tags}


# Half-plane Sutherland-Hodgman clip against dot(p - plane_pt, normal) <= 0.
static func _clip_poly_halfplane(poly_data: Dictionary, plane_pt: Vector2, normal: Vector2, edge_tag: String) -> Dictionary:
	var pts: Array = poly_data["pts"] as Array
	var tags: Array = poly_data["tags"] as Array
	var n: int = pts.size()
	if n < 3:
		return {"pts": [], "tags": []}
	var out_pts: Array = []
	var out_tags: Array = []
	for i in range(n):
		var j: int = (i + 1) % n
		var a: Vector2 = pts[i] as Vector2
		var b: Vector2 = pts[j] as Vector2
		var t_ab: String = str(tags[i])
		var da: float = (a - plane_pt).dot(normal)
		var db: float = (b - plane_pt).dot(normal)
		var a_in: bool = (da <= 0.0)
		var b_in: bool = (db <= 0.0)
		if a_in and b_in:
			out_pts.append(b)
			out_tags.append(t_ab)
		elif a_in and not b_in:
			var denom: float = da - db
			var frac: float = clampf(da / denom, 0.0, 1.0) if absf(denom) > 0.0001 else 0.0
			var hit: Vector2 = a.lerp(b, frac)
			out_pts.append(hit)
			out_tags.append(t_ab)
		elif not a_in and b_in:
			var denom2: float = da - db
			var frac2: float = clampf(da / denom2, 0.0, 1.0) if absf(denom2) > 0.0001 else 0.0
			var hit2: Vector2 = a.lerp(b, frac2)
			out_pts.append(hit2)
			out_tags.append(edge_tag)
			out_pts.append(b)
			out_tags.append(t_ab)
	# Ensure tag[k] describes edge k -> (k + 1) % m accurately:
	# The above loop emits destination vertices matching entering edge tags, so rotate back 1 step.
	var m: int = out_pts.size()
	if m < 3:
		return {"pts": [], "tags": []}
	var fixed_tags: Array = []
	for k in range(m):
		fixed_tags.append(str(out_tags[(k + 1) % m]))
	return {"pts": out_pts, "tags": fixed_tags}


static func _smooth_closed_poly(pts: PackedVector2Array, tags: Array, passes: int = 1) -> PackedVector2Array:
	var cur_pts: PackedVector2Array = pts
	var cur_tags: Array = tags.duplicate()
	for _p in range(passes):
		var n: int = cur_pts.size()
		if n < 3:
			break
		var next_pts := PackedVector2Array()
		var next_tags: Array = []
		for i in range(n):
			var prev_i: int = (i - 1 + n) % n
			var next_i: int = (i + 1) % n
			var p_cur: Vector2 = cur_pts[i]
			var tg_prev: String = str(cur_tags[prev_i])
			var tg_cur: String = str(cur_tags[i])
			# Only bevel outer corners — keep internal Voronoi seam vertices sharp so fills stay watertight!
			if tg_prev != "internal" and tg_cur != "internal":
				next_pts.append(p_cur.lerp(cur_pts[prev_i], 0.18))
				next_tags.append(tg_cur)
				next_pts.append(p_cur.lerp(cur_pts[next_i], 0.18))
				next_tags.append(tg_cur)
			else:
				next_pts.append(p_cur)
				next_tags.append(tg_cur)
		cur_pts = next_pts
		cur_tags = next_tags
	return cur_pts


static func _smooth_border_chains(border_segs: Array) -> Array:
	if border_segs.size() < 2:
		return border_segs
	var out: Array = []
	for i in range(border_segs.size()):
		var s: Array = border_segs[i] as Array
		var a: Vector2 = Vector2(s[0])
		var b: Vector2 = Vector2(s[1])
		out.append([a, b])
	return out


static func build_faction_territories(systems: Dictionary) -> Dictionary:
	var cells: Array = []
	var all_ids: Array = systems.keys()
	for sid_raw in all_ids:
		var sid: String = str(sid_raw)
		var sd: Dictionary = systems[sid] as Dictionary
		var owner: String = str(sd.get("owner", ""))
		if owner == "":
			continue
		var center: Vector2 = Vector2(sd.get("pos", Vector2.ZERO))
		var base_r: float = 92.0 if owner == "neutral" else 148.0
		var poly_data: Dictionary = _make_circle_poly(center, base_r, 18)
		for oid_raw in all_ids:
			var oid: String = str(oid_raw)
			if oid == sid:
				continue
			var od: Dictionary = systems[oid] as Dictionary
			var other_pos: Vector2 = Vector2(od.get("pos", Vector2.ZERO))
			var diff: Vector2 = other_pos - center
			var dist: float = diff.length()
			if dist < 1.0 or dist > base_r * 2.15:
				continue
			var other_owner: String = str(od.get("owner", ""))
			var nrm: Vector2 = diff / dist
			var inset: float = 3.0 if other_owner != owner else 0.0
			var mid: Vector2 = center + diff * 0.5 - nrm * inset
			var tag: String = "internal" if other_owner == owner else "border"
			poly_data = _clip_poly_halfplane(poly_data, mid, nrm, tag)
			if (poly_data["pts"] as Array).size() < 3:
				break
		var pts_arr: Array = poly_data["pts"] as Array
		var tags_arr: Array = poly_data["tags"] as Array
		var cnt: int = pts_arr.size()
		if cnt < 3:
			continue
		var raw_poly := PackedVector2Array()
		var border_segs: Array = []
		for i in range(cnt):
			var pa: Vector2 = pts_arr[i] as Vector2
			var pb: Vector2 = pts_arr[(i + 1) % cnt] as Vector2
			raw_poly.append(pa)
			var tg: String = str(tags_arr[i])
			if tg != "internal" and pa.distance_to(pb) > 2.0:
				var mid_seg: Vector2 = pa.lerp(pb, 0.5)
				var hidden_inside: bool = false
				for cid_chk in all_ids:
					var cs_chk: String = str(cid_chk)
					if cs_chk == sid:
						continue
					var cd_chk: Dictionary = systems[cs_chk] as Dictionary
					if str(cd_chk.get("owner", "")) != owner:
						continue
					var c_pos: Vector2 = Vector2(cd_chk.get("pos", Vector2.ZERO))
					if c_pos.distance_to(mid_seg) < base_r - 1.5:
						hidden_inside = true
						break
				if hidden_inside:
					continue
				var prev_i: int = (i - 1 + cnt) % cnt
				var next_i: int = (i + 1) % cnt
				var prev_tg: String = str(tags_arr[prev_i])
				var next_tg: String = str(tags_arr[next_i])
				var p_prev: Vector2 = pts_arr[prev_i] as Vector2
				var p_next: Vector2 = pts_arr[(i + 2) % cnt] as Vector2
				var sa: Vector2 = pa.lerp(pb, 0.16) if prev_tg != "internal" else pa
				var sb: Vector2 = pb.lerp(pa, 0.16) if next_tg != "internal" else pb
				if prev_tg != "internal":
					var ca_mid: Vector2 = p_prev.lerp(pa, 0.84)
					border_segs.append([ca_mid, sa])
				border_segs.append([sa, sb])
				if next_tg != "internal":
					var cb_mid: Vector2 = pb.lerp(p_next, 0.16)
					border_segs.append([sb, cb_mid])
		var poly: PackedVector2Array = _smooth_closed_poly(raw_poly, tags_arr, 1)
		cells.append({
			"sys_id": sid,
			"owner": owner,
			"poly": poly,
			"border_segs": border_segs,
		})
	return {"cells": cells}


static func _rect_overlap_area(a: Rect2, b: Rect2) -> float:
	if not a.intersects(b):
		return 0.0
	var inter: Rect2 = a.intersection(b)
	return maxf(0.0, inter.size.x) * maxf(0.0, inter.size.y)


static func declutter_screen_labels(items: Array, star_obstacles: Array, vp_size: Vector2, pad: float = 4.0) -> Dictionary:
	var ordered: Array = items.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: int = int(a.get("priority", 0))
		var pb: int = int(b.get("priority", 0))
		if pa != pb:
			return pa > pb
		var aa: Vector2 = Vector2(a.get("anchor", Vector2.ZERO))
		var ab: Vector2 = Vector2(b.get("anchor", Vector2.ZERO))
		return aa.y < ab.y
	)
	var min_x: float = 8.0
	var max_x: float = maxf(200.0, vp_size.x - 8.0)
	var min_y: float = 74.0
	var max_y: float = maxf(200.0, vp_size.y - 30.0)
	var placed: Array = []
	var out: Dictionary = {}
	for raw_it in ordered:
		var it: Dictionary = raw_it as Dictionary
		var lid: String = str(it.get("id", ""))
		if lid == "":
			continue
		var anchor: Vector2 = Vector2(it.get("anchor", Vector2.ZERO))
		var r: float = float(it.get("r", 7.0))
		var w: float = maxf(28.0, float(it.get("w", 80.0)))
		var h: float = maxf(16.0, float(it.get("h", 22.0)))
		var self_obs_idx: int = int(it.get("obs_idx", -1))
		var cands: Array[Vector2] = [
			Vector2(anchor.x + r + 9.0, anchor.y - h * 0.42),
			Vector2(anchor.x - w * 0.5, anchor.y + r + 8.0),
			Vector2(anchor.x - w * 0.5, anchor.y - r - h - 7.0),
			Vector2(anchor.x - r - 9.0 - w, anchor.y - h * 0.42),
			Vector2(anchor.x + r + 6.0, anchor.y + r + 4.0),
			Vector2(anchor.x + r + 6.0, anchor.y - r - h - 3.0),
			Vector2(anchor.x - r - 6.0 - w, anchor.y + r + 4.0),
			Vector2(anchor.x - r - 6.0 - w, anchor.y - r - h - 3.0),
		]
		var best_rect := Rect2(cands[0], Vector2(w, h))
		var best_score: float = INF
		var best_idx: int = 0
		var found_clean: bool = false
		for ci in range(cands.size()):
			var pos_c: Vector2 = cands[ci]
			pos_c.x = clampf(pos_c.x, min_x, maxf(min_x, max_x - w))
			pos_c.y = clampf(pos_c.y, min_y, maxf(min_y, max_y - h))
			var cand_r := Rect2(pos_c, Vector2(w, h))
			var test_r: Rect2 = cand_r.grow(pad * 0.5)
			var score: float = float(ci) * 0.01
			var hit_any: bool = false
			for pr_raw in placed:
				var pr: Rect2 = pr_raw as Rect2
				var ov_a: float = _rect_overlap_area(test_r, pr)
				if ov_a > 0.0:
					hit_any = true
					score += ov_a * 2.0 + 40.0
			for oi in range(star_obstacles.size()):
				if oi == self_obs_idx:
					continue
				var obs_r: Rect2 = star_obstacles[oi] as Rect2
				var ov_o: float = _rect_overlap_area(test_r, obs_r)
				if ov_o > 0.0:
					hit_any = true
					score += ov_o * 1.6 + 30.0
			if not hit_any:
				best_rect = cand_r
				best_idx = ci
				found_clean = true
				break
			if score < best_score:
				best_score = score
				best_rect = cand_r
				best_idx = ci
		# Fallback vertical nudge if all 8 positions still overlapped
		if not found_clean:
			for step_n in range(1, 5):
				for sign_v in [1.0, -1.0]:
					var n_pos := Vector2(
						clampf(best_rect.position.x, min_x, maxf(min_x, max_x - w)),
						clampf(best_rect.position.y + sign_v * float(step_n) * (h + 4.0), min_y, maxf(min_y, max_y - h))
					)
					var nr := Rect2(n_pos, Vector2(w, h))
					var tr_n: Rect2 = nr.grow(pad * 0.5)
					var ok_n: bool = true
					for pr_raw2 in placed:
						if tr_n.intersects(pr_raw2 as Rect2):
							ok_n = false
							break
					if ok_n:
						for oi2 in range(star_obstacles.size()):
							if oi2 == self_obs_idx:
								continue
							if tr_n.intersects(star_obstacles[oi2] as Rect2):
								ok_n = false
								break
					if ok_n:
						best_rect = nr
						best_idx = 9
						found_clean = true
						break
				if found_clean:
					break
		placed.append(best_rect.grow(pad * 0.5))
		out[lid] = {
			"rect": best_rect,
			"displaced": best_idx >= 1 and best_rect.position.distance_to(cands[0]) > 16.0,
		}
	return out
