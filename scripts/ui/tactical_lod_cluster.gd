# Build 384: 3-Tier Graduated Tactical Icon LOD & Hybrid Formation Clustering.
# Pure simulation/layout module (zero SceneTree/Control dependencies, 100% headlessly testable).
#
# Tier 1 (MODELS):   Full 3D .glb / 2D warship hulls (close & mid zoom).
# Tier 2 (ICONS):    Individual Honorverse/NATO class symbols (mid-far zoom) with tight-overlap auto-clustering.
# Tier 3 (CLUSTERS): Hybrid Control-Group + Spatial Contact Cluster badges (strategic far zoom).
class_name TacticalLodCluster
extends RefCounted

const TIER_MODELS := 1
const TIER_ICONS := 2
const TIER_CLUSTERS := 3

# Build 386: Unified 0..100 logarithmic zoom-meter thresholds with hysteresis deadbands.
# 100..55: Ship models + full close-up overlays (selection shapes, sidewalls, wedges).
#  55..50: Clean ship models only (close-up overlays hidden).
#  50..40: Individual Honorverse/NATO class icons (hysteresis exit at 51.5).
#  40..0 : Control-Group & spatial contact cluster badges (hysteresis exit at 41.5).
const HIDE_OVERLAYS_METER := 55.0
const ENTER_ICONS_METER := 50.0
const EXIT_ICONS_METER := 51.5
const ENTER_GROUPS_METER := 40.0
const EXIT_GROUPS_METER := 41.5
const LOD_CROSSFADE_S := 0.15

# Close-formation auto-clustering inside Tier 2 when ships physically stack on screen.
const TIGHT_OVERLAP_MAX_METER := 47.0
const TIGHT_OVERLAP_RADIUS_PX := 24.0

# Legacy px thresholds retained for fallback callers.
const ENTER_ICONS_PX := 2.2
const EXIT_ICONS_PX := 2.5
const ENTER_ICONS_HALF_LEN := 8.5
const EXIT_ICONS_HALF_LEN := 9.6
const ENTER_CLUSTERS_PX := 1.25
const EXIT_CLUSTERS_PX := 1.50

# Tier 3 clustering radii:
# - Friendly Control Groups cluster generously up to 92px on screen (split groups > 92px stay separate!).
# - Ungrouped friendlies & hostiles cluster spatially within 36px on screen.
const GROUP_CLUSTER_RADIUS_PX := 92.0
const SPATIAL_CLUSTER_RADIUS_PX := 36.0
const CLUSTER_HIT_RADIUS_PX := 24.0

const CLASS_ORDER := ["SD", "DN", "BB", "CLAC", "BC", "CA", "CL", "DD", "FF", "LAC", "STN"]


# Maps tactical camera zoom (ZOOM_MIN..ZOOM_MAX) logarithmically onto a 0..100 scale.
static func zoom_to_meter(zoom: float, zoom_min: float = 0.03, zoom_max: float = 240.0) -> float:
	var z_lo: float = maxf(0.0001, zoom_min)
	var z_hi: float = maxf(z_lo * 1.01, zoom_max)
	var z_clamped: float = clampf(zoom, z_lo, z_hi)
	var denom: float = log(z_hi / z_lo)
	if denom <= 0.0001:
		return 50.0
	return clampf((log(z_clamped / z_lo) / denom) * 100.0, 0.0, 100.0)


static func show_ship_overlays(meter_val: float) -> bool:
	return meter_val >= HIDE_OVERLAYS_METER


static func resolve_lod_tier_from_meter(meter_val: float, prev_tier: int = TIER_MODELS) -> int:
	if prev_tier == TIER_CLUSTERS:
		if meter_val < EXIT_GROUPS_METER:
			return TIER_CLUSTERS
		if meter_val < EXIT_ICONS_METER:
			return TIER_ICONS
		return TIER_MODELS
	if prev_tier == TIER_ICONS:
		if meter_val < ENTER_GROUPS_METER:
			return TIER_CLUSTERS
		if meter_val >= EXIT_ICONS_METER:
			return TIER_MODELS
		return TIER_ICONS
	# Currently in TIER_MODELS
	if meter_val < ENTER_GROUPS_METER:
		return TIER_CLUSTERS
	if meter_val < ENTER_ICONS_METER:
		return TIER_ICONS
	return TIER_MODELS


static func resolve_lod_tier(px: float, sample_half_len: float, prev_tier: int = TIER_MODELS) -> int:
	if prev_tier == TIER_CLUSTERS:
		if px < EXIT_CLUSTERS_PX:
			return TIER_CLUSTERS
		if px < EXIT_ICONS_PX or sample_half_len < EXIT_ICONS_HALF_LEN:
			return TIER_ICONS
		return TIER_MODELS
	if prev_tier == TIER_ICONS:
		if px < ENTER_CLUSTERS_PX:
			return TIER_CLUSTERS
		if px >= EXIT_ICONS_PX and sample_half_len >= EXIT_ICONS_HALF_LEN:
			return TIER_MODELS
		return TIER_ICONS
	if px < ENTER_CLUSTERS_PX:
		return TIER_CLUSTERS
	if px < ENTER_ICONS_PX or sample_half_len < ENTER_ICONS_HALF_LEN:
		return TIER_ICONS
	return TIER_MODELS


static func should_draw_individual_icon(active_tier: int) -> bool:
	return active_tier >= TIER_ICONS


static func class_code_for_ship(s: Dictionary, tons: int) -> String:
	if bool(s.get("is_station", false)):
		return "STN"
	if bool(s.get("is_lac_squadron", false)):
		return "LAC"
	var data_raw: Variant = s.get("data", {})
	var data_d: Dictionary = data_raw if typeof(data_raw) == TYPE_DICTIONARY else {}
	var role: String = str(data_d.get("class_code", data_d.get("type", s.get("class_code", "")))).to_upper().strip_edges()
	if role in CLASS_ORDER:
		return role
	var role_low: String = str(data_d.get("role", data_d.get("hull_class", ""))).to_lower()
	if role_low.find("clac") >= 0 or role_low.find("carrier") >= 0:
		return "CLAC"
	if tons >= 4500000:
		return "SD"
	if tons >= 2500000:
		return "DN"
	if tons >= 1000000:
		return "BB"
	if tons >= 550000:
		return "BC"
	if tons >= 260000:
		return "CA"
	if tons >= 140000:
		return "CL"
	if tons >= 60000:
		return "DD"
	return "FF"


# Connected-components screen-space clustering using Union-Find.
static func _spatial_components(items: Array, radius_px: float) -> Array:
	var n: int = items.size()
	if n == 0:
		return []
	var parent: Array[int] = []
	parent.resize(n)
	for i in range(n):
		parent[i] = i
	var r2: float = radius_px * radius_px
	for i in range(n):
		var pi: Vector2 = Vector2((items[i] as Dictionary)["screen_pos"])
		for j in range(i + 1, n):
			var pj: Vector2 = Vector2((items[j] as Dictionary)["screen_pos"])
			if pi.distance_squared_to(pj) <= r2:
				var ri: int = _uf_find(parent, i)
				var rj: int = _uf_find(parent, j)
				if ri != rj:
					parent[rj] = ri
	var buckets: Dictionary = {}
	for i in range(n):
		var r: int = _uf_find(parent, i)
		if not buckets.has(r):
			buckets[r] = []
		(buckets[r] as Array).append(items[i])
	var out: Array = []
	var keys: Array = buckets.keys()
	keys.sort()
	for k in keys:
		out.append(buckets[k])
	return out


static func _uf_find(parent: Array[int], idx: int) -> int:
	var cur: int = idx
	while parent[cur] != cur:
		parent[cur] = parent[parent[cur]]
		cur = parent[cur]
	return cur


static func _summarize_cluster(members: Array, kind: String, group_num: int, group_name: String) -> Dictionary:
	var count: int = members.size()
	var sum_sc := Vector2.ZERO
	var sum_w := Vector2.ZERO
	var sum_dir := Vector2.ZERO
	var sum_hull: float = 0.0
	var max_tons: int = 0
	var lead_id: String = ""
	var lead_class: String = "CA"
	var lead_priority: int = -1
	var is_hostile: bool = false
	var faction: String = ""
	var any_selected: bool = false
	var all_selected: bool = true
	var any_in_launch: bool = false
	var all_coarse: bool = true
	var base_col := Color.CYAN
	var class_counts: Dictionary = {}
	var member_ids: Array[String] = []

	for m_v in members:
		var m: Dictionary = m_v as Dictionary
		var mid: String = str(m.get("id", ""))
		member_ids.append(mid)
		sum_sc += Vector2(m["screen_pos"])
		sum_w += Vector2(m["world_pos"])
		sum_dir += Vector2.from_angle(float(m.get("facing", 0.0)))
		sum_hull += clampf(float(m.get("hull_frac", 1.0)), 0.0, 1.0)
		is_hostile = bool(m.get("is_hostile", false))
		if faction == "":
			faction = str(m.get("faction", ""))
			base_col = m.get("color", Color.CYAN) as Color
		if bool(m.get("is_selected", false)):
			any_selected = true
		if bool(m.get("in_launch_group", false)):
			any_in_launch = true
		else:
			all_selected = false
		if not bool(m.get("detected_coarse", false)):
			all_coarse = false
		var tons: int = int(m.get("tons", 100000))
		var ccode: String = str(m.get("class_code", "CA"))
		class_counts[ccode] = int(class_counts.get(ccode, 0)) + 1
		var prio: int = (100000000 if bool(m.get("is_lead", false)) else 0) + tons
		if prio > lead_priority:
			lead_priority = prio
			lead_id = mid
			lead_class = ccode
			max_tons = maxi(max_tons, tons)
		else:
			max_tons = maxi(max_tons, tons)

	var centroid_sc: Vector2 = sum_sc / float(maxi(1, count))
	var centroid_w: Vector2 = sum_w / float(maxi(1, count))
	var radius_px: float = 0.0
	for m_v2 in members:
		var d: float = centroid_sc.distance_to(Vector2((m_v2 as Dictionary)["screen_pos"]))
		if d > radius_px:
			radius_px = d
	var avg_facing: float = sum_dir.angle() if sum_dir.length_squared() > 0.0001 else 0.0

	return {
		"id": "%s:%d:%s" % [kind, group_num, lead_id],
		"kind": kind,
		"is_hostile": is_hostile,
		"faction": faction,
		"group_num": group_num,
		"group_name": group_name,
		"count": count,
		"member_ids": member_ids,
		"members": members,
		"lead_id": lead_id,
		"lead_class": lead_class,
		"max_tons": max_tons,
		"screen_pos": centroid_sc,
		"world_pos": centroid_w,
		"radius_px": radius_px,
		"avg_facing": avg_facing,
		"avg_hull_frac": sum_hull / float(maxi(1, count)),
		"class_counts": class_counts,
		"any_selected": any_selected,
		"any_in_launch": any_in_launch,
		"all_selected": all_selected and (not is_hostile),
		"all_coarse": all_coarse and is_hostile,
		"color": base_col,
	}


# Builds hybrid clusters for Tier 3 (strategic zoom) or Tier 2 tight-formation overlap.
# Returns {"clusters": Array[Dictionary], "clustered_ids": Dictionary, "singles": Array[Dictionary]}.
static func build_clusters(entries: Array, meter_val: float, active_tier: int) -> Dictionary:
	var clusters: Array = []
	var clustered_ids: Dictionary = {}
	var singles: Array = []

	var allow_group_cluster: bool = (active_tier >= TIER_CLUSTERS)
	var allow_tight_cluster: bool = (active_tier >= TIER_ICONS) and (meter_val < TIGHT_OVERLAP_MAX_METER)
	if not allow_group_cluster and not allow_tight_cluster:
		for e_v in entries:
			singles.append(e_v)
		return {"clusters": clusters, "clustered_ids": clustered_ids, "singles": singles}

	var grp_radius: float = GROUP_CLUSTER_RADIUS_PX if allow_group_cluster else TIGHT_OVERLAP_RADIUS_PX
	var spa_radius: float = SPATIAL_CLUSTER_RADIUS_PX if allow_group_cluster else TIGHT_OVERLAP_RADIUS_PX

	var by_control_group: Dictionary = {}   # int group_num -> Array[Dictionary]
	var ungrouped_by_key: Dictionary = {}   # "F:fac" or "H:fac" -> Array[Dictionary]

	for e_v in entries:
		var e: Dictionary = e_v as Dictionary
		if bool(e.get("is_station", false)):
			singles.append(e)
			continue
		var is_h: bool = bool(e.get("is_hostile", false))
		var gnum: int = int(e.get("group_num", 0))
		if (not is_h) and gnum > 0:
			if not by_control_group.has(gnum):
				by_control_group[gnum] = []
			(by_control_group[gnum] as Array).append(e)
		else:
			var bucket_key: String = "%s:%s" % ["H" if is_h else "F", str(e.get("faction", ""))]
			if not ungrouped_by_key.has(bucket_key):
				ungrouped_by_key[bucket_key] = []
			(ungrouped_by_key[bucket_key] as Array).append(e)

	# 1. Friendly Control Groups (split-group safe: only cluster members within grp_radius!)
	var gnums: Array = by_control_group.keys()
	gnums.sort()
	for gn_raw in gnums:
		var gn: int = int(gn_raw)
		var g_items: Array = by_control_group[gn] as Array
		var comps: Array = _spatial_components(g_items, grp_radius)
		for comp_v in comps:
			var comp: Array = comp_v as Array
			if comp.size() >= 2:
				var gname: String = str((comp[0] as Dictionary).get("group_name", "Fleet %d" % gn))
				var cl: Dictionary = _summarize_cluster(comp, "control_group", gn, gname)
				clusters.append(cl)
				for mid in (cl["member_ids"] as Array):
					clustered_ids[str(mid)] = true
			else:
				singles.append(comp[0])

	# 2. Ungrouped Friendlies & Hostiles (spatial proximity clustering per faction)
	var ukeys: Array = ungrouped_by_key.keys()
	ukeys.sort()
	for uk in ukeys:
		var u_items: Array = ungrouped_by_key[uk] as Array
		var comps2: Array = _spatial_components(u_items, spa_radius)
		for comp_v2 in comps2:
			var comp2: Array = comp_v2 as Array
			if comp2.size() >= 2:
				var is_h2: bool = bool((comp2[0] as Dictionary).get("is_hostile", false))
				var kind2: String = "hostile_cluster" if is_h2 else "friendly_cluster"
				var cl2: Dictionary = _summarize_cluster(comp2, kind2, 0, "")
				clusters.append(cl2)
				for mid2 in (cl2["member_ids"] as Array):
					clustered_ids[str(mid2)] = true
			else:
				singles.append(comp2[0])

	return {
		"clusters": clusters,
		"clustered_ids": clustered_ids,
		"singles": singles,
	}


static func format_composition(cluster: Dictionary) -> String:
	var count: int = int(cluster.get("count", 0))
	if bool(cluster.get("all_coarse", false)):
		return "UNID ×%d" % count
	var cc: Dictionary = cluster.get("class_counts", {}) as Dictionary
	var parts: Array[String] = []
	for code in CLASS_ORDER:
		if cc.has(code):
			parts.append("%d %s" % [int(cc[code]), code])
			if parts.size() >= 3:
				break
	if parts.is_empty():
		return "×%d" % count
	return ", ".join(parts)


static func format_cluster_label(cluster: Dictionary) -> String:
	var count: int = int(cluster.get("count", 0))
	var comp: String = format_composition(cluster)
	var kind: String = str(cluster.get("kind", ""))
	if kind == "control_group":
		var gn: int = int(cluster.get("group_num", 0))
		var gname: String = str(cluster.get("group_name", "Fleet %d" % gn)).to_upper()
		return "[%d] %s (×%d) · %s" % [gn, gname, count, comp]
	if kind == "hostile_cluster":
		if bool(cluster.get("all_coarse", false)):
			return "UNID CONTACTS (×%d)" % count
		return "HOSTILE GROUP (×%d) · %s" % [count, comp]
	return "TASK GROUP (×%d) · %s" % [count, comp]


static func cluster_at_point(clusters: Array, mouse: Vector2, hit_radius: float = CLUSTER_HIT_RADIUS_PX) -> Dictionary:
	var best_d: float = hit_radius
	var best_cl: Dictionary = {}
	for cl_v in clusters:
		var cl: Dictionary = cl_v as Dictionary
		var d: float = mouse.distance_to(Vector2(cl["screen_pos"]))
		if d <= best_d:
			best_d = d
			best_cl = cl
	return best_cl
