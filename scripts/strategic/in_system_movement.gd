# Build 129: Physical In-System Fleet Movement, Contact-Triggered Battles & Right-Click POI Orders.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
class_name InSystemMovement
extends RefCounted

const SystemOrreryDataType = preload("res://scripts/strategic/system_orrery_data.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const FrontierOpsType = preload("res://scripts/strategic/frontier_ops.gd")
const ConquestSystemType = preload("res://scripts/strategic/conquest_system.gd")

const CONTACT_RADIUS := 62.0
const POI_ARRIVE_RADIUS := 40.0
const DOCK_ORBIT_RADIUS := 36.0 # Build 137: orbital envelope around stations/depots for repair & resupply
const BASE_SYS_SPEED := 92.0 # Orrery units per day (~3 days Hyper-Limit -> inner orbit)
const SERVICE_STATION_KINDS := ["shipyard", "depot", "fort", "claim_station"]

# Build 142 / Build 233: Off-Axis Entry Vectors & Hyper-Limit Micro-Drop
const ENTRY_VECTOR_ORDER := ["direct", "flank_port", "flank_stbd", "deep_flank", "micro_drop"]
const ENTRY_VECTORS := {
	"direct": {"label": "Direct (1.0x)", "angle_deg": 0.0, "transit_mult": 1.00},
	"flank_port": {"label": "Flank Port -55° (1.30x)", "angle_deg": -55.0, "transit_mult": 1.30},
	"flank_stbd": {"label": "Flank Stbd +55° (1.30x)", "angle_deg": 55.0, "transit_mult": 1.30},
	"deep_flank": {"label": "Deep Flank 180° (1.70x)", "angle_deg": 180.0, "transit_mult": 1.70},
	"micro_drop": {"label": "Hyper Micro-Drop (0.85x · Flash)", "angle_deg": 0.0, "transit_mult": 0.85, "micro_drop": true},
}

# Build 142 / Build 217: Variable Task-Force Speed governed by the slowest hull class in the fleet
const CLASS_SPEED_MULT := {
	"sc": 1.34, "scout": 1.34, "pathfinder": 1.34,
	"lac": 1.28, "dd": 1.24, "ff": 1.24, "fg": 1.24,
	"cl": 1.14, "cl_p": 1.12,
	"ca": 1.04,
	"bc": 0.96, "bc_p": 0.94, "qship": 0.94,
	"bb": 0.86, "dn": 0.84,
	"sd": 0.78, "sd_p": 0.78, "clac": 0.78,
	"freighter": 0.76, "tender": 0.78, "colony_ship": 0.74,
}

const BUILTIN_HULL_CLASS := {
	"pathfinder": "sc",
	"basic_lac": "lac", "shrike_lac": "lac", "ferret_lac": "lac", "katana_lac": "lac",
	"gryf": "fg",
	"falcon": "dd", "bastogne": "dd", "dolch": "dd", "cheslav": "dd", "roland_ddp": "dd",
	"courageous": "cl", "brilliance": "cl", "nachtschatten": "cl", "wroclaw": "cl", "apollo": "cl", "conqueror": "cl",
	"crusader": "ca", "prince_consort": "ca", "telmach": "ca", "emden": "ca",
	"star_knight": "bc", "sword": "bc", "jarmon": "bc",
	"reliant": "bb", "mars_b": "bb", "mendelssohn": "bb", "silesia": "bb",
	"astra": "sd", "medusa_sdp": "sd_p", "minotaur_clac": "clac",
	"liberator": "qship", "wayfarer_q": "qship",
	"starhauler": "freighter", "pegasus": "freighter", "daedalus": "tender", "vauban_minelayer": "tender", "vulcan_tender": "tender", "korsarz_minelayer": "tender",
}


static func entry_vector_def(vec_id: String) -> Dictionary:
	return ENTRY_VECTORS.get(vec_id, ENTRY_VECTORS["direct"]) as Dictionary


static func ship_hull_code(sh: Dictionary) -> String:
	var htype: String = str(sh.get("hull_type", "")).to_lower()
	if htype != "" and CLASS_SPEED_MULT.has(htype):
		return htype
	var hframe: String = str(sh.get("hull_frame", "")).to_lower()
	if hframe != "" and CLASS_SPEED_MULT.has(hframe):
		return hframe
	var cid: String = str(sh.get("class_id", "")).to_lower()
	if BUILTIN_HULL_CLASS.has(cid):
		return str(BUILTIN_HULL_CLASS[cid])
	if CLASS_SPEED_MULT.has(cid):
		return cid
	for k in CLASS_SPEED_MULT.keys():
		var ks: String = str(k)
		if cid.begins_with(ks + "_") or cid.ends_with("_" + ks):
			return ks
	return ""


static func fleet_class_speed_mult(flt: Dictionary) -> float:
	var ships: Array = flt.get("ships", [])
	if ships.is_empty():
		return 1.0
	var slowest := 1.40
	var any_active := false
	var any_imp_dmg := false
	for sh_item in ships:
		var sh: Dictionary = sh_item
		if bool(sh.get("mothballed", false)):
			continue
		any_active = true
		var hc: String = ship_hull_code(sh)
		var mult: float = float(CLASS_SPEED_MULT.get(hc, 1.0))
		slowest = minf(slowest, mult)
		if int(sh.get("impeller_damage", 0)) > 0:
			any_imp_dmg = true
	if not any_active:
		return 1.0
	if any_imp_dmg:
		slowest *= 0.85
	return clampf(slowest, 0.50, 1.38)


static func _get_orrery(state, sys_id: String, cache: Dictionary) -> Dictionary:
	if cache.has(sys_id):
		return cache[sys_id] as Dictionary
	var orr := SystemOrreryDataType.build_system_orrery(state, sys_id)
	cache[sys_id] = orr
	return orr


static func ensure_fleet_pos(state, flt: Dictionary, orrery_cache: Dictionary = {}) -> Vector2:
	if flt.has("sys_pos") and typeof(flt["sys_pos"]) == TYPE_VECTOR2:
		var cur_p := Vector2(flt["sys_pos"])
		if cur_p.length() > 1.0:
			if not flt.has("sys_vel_dir") or typeof(flt["sys_vel_dir"]) != TYPE_VECTOR2:
				flt["sys_vel_dir"] = Vector2.UP
			if not flt.has("sys_speed"):
				flt["sys_speed"] = 0.0
			if not flt.has("loiter_angle"):
				flt["loiter_angle"] = cur_p.angle()
			if not flt.has("loiter_anchor") or typeof(flt["loiter_anchor"]) != TYPE_VECTOR2:
				flt["loiter_anchor"] = cur_p
			if not flt.has("sys_order") or typeof(flt["sys_order"]) != TYPE_DICTIONARY:
				flt["sys_order"] = {}
			return cur_p
	var sid := str(flt.get("system_id", ""))
	var fid := str(flt.get("id", "flt"))
	var fac := str(flt.get("faction", ""))
	var orr := _get_orrery(state, sid, orrery_cache) if state != null and sid != "" else {}
	var prim_r := float(orr.get("primary_orbit_r", 132.0))
	var hl_r := float(orr.get("hyper_limit_radius", SystemOrreryDataType.HYPER_LIMIT_RADIUS))
	var is_owner: bool = (state != null and state.systems.has(sid) and str((state.systems[sid] as Dictionary).get("owner", "")) == fac)
	var ring_r := clampf(prim_r + (34.0 if is_owner else 58.0), 92.0, hl_r - 48.0)
	var h_ang := float(abs(hash(fid + "::" + sid)) % 360) * (PI / 180.0)
	var pos := Vector2.from_angle(h_ang) * ring_r
	var anchor_p: Vector2 = pos
	if is_owner and state != null and sid != "":
		var home_st: Dictionary = pick_best_service_station(state, flt, sid, orrery_cache)
		if not home_st.is_empty():
			anchor_p = Vector2(home_st["pos"])
			pos = anchor_p + Vector2.from_angle(h_ang) * 20.0
	flt["sys_pos"] = pos
	flt["sys_vel_dir"] = Vector2.from_angle(h_ang + PI * 0.5)
	flt["sys_speed"] = 0.0
	flt["loiter_angle"] = h_ang
	flt["loiter_anchor"] = anchor_p
	if not flt.has("sys_order") or typeof(flt["sys_order"]) != TYPE_DICTIONARY:
		flt["sys_order"] = {}
	return pos


static func fleet_needs_repair(flt: Dictionary) -> bool:
	for sh_item in (flt.get("ships", []) as Array):
		var sh: Dictionary = sh_item
		if bool(sh.get("mothballed", false)):
			continue
		if float(sh.get("hull_pct", 100.0)) < 99.5:
			return true
	return false


static func fleet_needs_supplies(flt: Dictionary) -> bool:
	for sh_item in (flt.get("ships", []) as Array):
		var sh: Dictionary = sh_item
		if bool(sh.get("mothballed", false)):
			continue
		if float(sh.get("mag_pct", 100.0)) < 99.5 or float(sh.get("cm_pct", 100.0)) < 99.5:
			return true
	return false


static func pick_best_service_station(state, flt: Dictionary, sys_id: String, orrery_cache: Dictionary = {}) -> Dictionary:
	if state == null or sys_id == "" or not state.systems.has(sys_id):
		return {}
	var orr: Dictionary = _get_orrery(state, sys_id, orrery_cache)
	var insts: Array = orr.get("installations", []) as Array
	var want_repair: bool = fleet_needs_repair(flt)
	var want_supply: bool = fleet_needs_supplies(flt)
	var prio: Array = ["shipyard", "depot", "fort", "claim_station"]
	if not want_repair and want_supply:
		prio = ["depot", "shipyard", "fort", "claim_station"]
	var best: Dictionary = {}
	var best_rank: int = 999
	for inst_item in insts:
		var inst: Dictionary = inst_item
		var k: String = str(inst.get("kind", ""))
		var rk: int = prio.find(k)
		if rk >= 0 and rk < best_rank:
			best_rank = rk
			best = inst
	return best


static func fleet_docked_station(state, flt: Dictionary, orrery_cache: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {"docked": false, "kind": "", "id": "", "name": "", "pos": Vector2.ZERO, "dist": 9999.0}
	if state == null or flt.is_empty() or str(flt.get("transit_to", "")) != "":
		return out
	var sid: String = str(flt.get("system_id", ""))
	if sid == "" or not state.systems.has(sid):
		return out
	var fpos: Vector2 = ensure_fleet_pos(state, flt, orrery_cache)
	var orr: Dictionary = _get_orrery(state, sid, orrery_cache)
	var best_d: float = 9999.0
	for inst_item in (orr.get("installations", []) as Array):
		var inst: Dictionary = inst_item
		var k: String = str(inst.get("kind", ""))
		if not SERVICE_STATION_KINDS.has(k):
			continue
		var ipos: Vector2 = Vector2(inst.get("pos", Vector2.ZERO))
		var d: float = fpos.distance_to(ipos)
		if d <= DOCK_ORBIT_RADIUS and d < best_d:
			best_d = d
			out = {
				"docked": true,
				"kind": k,
				"id": str(inst.get("id", "")),
				"name": str(inst.get("name", k.capitalize())),
				"pos": ipos,
				"dist": d,
			}
	return out


static func save_return_dock_if_applicable(state, flt: Dictionary, sys_id: String, orr_cache: Dictionary = {}) -> void:
	if state == null or flt.is_empty() or sys_id == "":
		return
	var raw_rd: Variant = flt.get("_return_dock", null)
	if typeof(raw_rd) == TYPE_DICTIONARY and str((raw_rd as Dictionary).get("sys_id", "")) == sys_id:
		return
	var raw_pat: Variant = flt.get("patrol", {})
	if typeof(raw_pat) == TYPE_DICTIONARY:
		var pd: Dictionary = raw_pat
		if bool(pd.get("active", false)) and not bool(pd.get("paused", false)):
			return
	var raw_inv: Variant = flt.get("investigate", {})
	if typeof(raw_inv) == TYPE_DICTIONARY and bool((raw_inv as Dictionary).get("active", false)):
		return
	var dock_i: Dictionary = fleet_docked_station(state, flt, orr_cache)
	if bool(dock_i.get("docked", false)):
		flt["_return_dock"] = {
			"sys_id": sys_id,
			"station_id": str(dock_i.get("id", "")),
			"station_name": str(dock_i.get("name", "Station")),
			"station_kind": str(dock_i.get("kind", "depot")),
			"pos": Vector2(dock_i.get("pos", ensure_fleet_pos(state, flt, orr_cache))),
		}
		return
	var raw_o: Variant = flt.get("sys_order", {})
	if typeof(raw_o) == TYPE_DICTIONARY:
		var od: Dictionary = raw_o
		if str(od.get("kind", "")) == "dock":
			var st_lbl: String = str(od.get("label", "Station")).replace("Dock at ", "")
			flt["_return_dock"] = {
				"sys_id": sys_id,
				"station_id": str(od.get("target_id", "")),
				"station_name": st_lbl,
				"station_kind": "station",
				"pos": Vector2(od.get("target_pos", ensure_fleet_pos(state, flt, orr_cache))),
			}


static func resolve_station_pos(state, sys_id: String, station_id: String, fallback_pos: Vector2, orr_cache: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {"id": station_id, "name": "", "pos": fallback_pos}
	if state == null or sys_id == "" or not state.systems.has(sys_id):
		return out
	var orr: Dictionary = _get_orrery(state, sys_id, orr_cache)
	var best_d: float = 20.0
	for inst_item in (orr.get("installations", []) as Array):
		var inst: Dictionary = inst_item
		var k: String = str(inst.get("kind", ""))
		if not SERVICE_STATION_KINDS.has(k):
			continue
		var iid: String = str(inst.get("id", ""))
		var ipos: Vector2 = Vector2(inst.get("pos", fallback_pos))
		if station_id != "" and iid == station_id:
			return {"id": iid, "name": str(inst.get("name", k.capitalize())), "pos": ipos}
		if station_id == "":
			var d: float = fallback_pos.distance_to(ipos)
			if d <= best_d:
				best_d = d
				out = {"id": iid, "name": str(inst.get("name", k.capitalize())), "pos": ipos}
	return out


static func place_on_arrival(state, flt: Dictionary, sys_id: String, from_sys_id: String, via_wormhole: bool) -> Vector2:
	var cache: Dictionary = {}
	var orr := _get_orrery(state, sys_id, cache)
	var hl_r := float(orr.get("hyper_limit_radius", SystemOrreryDataType.HYPER_LIMIT_RADIUS))
	var wh_node: Dictionary = orr.get("wormhole_node", {})
	var fid := str(flt.get("id", "flt"))
	var jitter := float((abs(hash(fid)) % 19) - 9) * 1.8
	var spawn_pos := Vector2.ZERO
	if via_wormhole and not wh_node.is_empty():
		var wh_p := Vector2(wh_node["pos"])
		var wdir := wh_p.normalized() if wh_p.length() > 1.0 else Vector2.RIGHT
		spawn_pos = wh_p + wdir.orthogonal() * (14.0 + jitter * 0.6)
	else:
		var ang := 0.0
		var found_exit := false
		for ex_item in (orr.get("hyper_exits", []) as Array):
			var ex: Dictionary = ex_item
			if str(ex.get("to_id", "")) == from_sys_id:
				ang = float(ex.get("angle", 0.0))
				found_exit = true
				break
		if not found_exit and state != null and state.systems.has(sys_id) and state.systems.has(from_sys_id):
			var p_cur := Vector2((state.systems[sys_id] as Dictionary)["pos"])
			var p_from := Vector2((state.systems[from_sys_id] as Dictionary)["pos"])
			ang = (p_from - p_cur).angle()
		var ev_def := entry_vector_def(str(flt.get("entry_vector", "direct")))
		var off_rad := deg_to_rad(float(ev_def.get("angle_deg", 0.0)))
		spawn_pos = Vector2.from_angle(ang + off_rad + jitter * 0.008) * (hl_r - 8.0)
	flt["sys_pos"] = spawn_pos
	flt["sys_vel_dir"] = (-spawn_pos).normalized() if spawn_pos.length() > 1.0 else Vector2.UP
	flt["sys_order"] = {}
	flt["hyper_cooldown_days"] = 0.6 if via_wormhole else 4.5
	flt["hyper_spool_days"] = 0.0
	flt["hold_station"] = false
	flt.erase("_last_intercept_id")
	flt.erase("_return_dock")
	flt.erase("_neutral_supply_prompted_sys")
	# Build 137/185: On entering a non-hostile system, head to a service station unless an active healthy patrol or investigate sweep is underway
	if state != null and state.systems.has(sys_id):
		var flt_fac: String = str(flt.get("faction", ""))
		var sys_owner: String = str((state.systems[sys_id] as Dictionary).get("owner", ""))
		var is_hostile_sys: bool = (sys_owner != "" and bool(state.is_hostile(flt_fac, sys_owner)))
		if not is_hostile_sys:
			for oflt_item in state.fleets_in_system(sys_id):
				var ofd: Dictionary = oflt_item
				var ofac: String = str(ofd.get("faction", ""))
				if ofac != flt_fac and bool(state.is_hostile(flt_fac, ofac)):
					is_hostile_sys = true
					break
		var raw_pat: Variant = flt.get("patrol", {})
		var active_healthy_patrol: bool = typeof(raw_pat) == TYPE_DICTIONARY and bool((raw_pat as Dictionary).get("active", false)) and not bool((raw_pat as Dictionary).get("paused", false)) and not fleet_needs_repair(flt) and not fleet_needs_supplies(flt)
		var raw_inv: Variant = flt.get("investigate", {})
		var active_sweep_here: bool = typeof(raw_inv) == TYPE_DICTIONARY and bool((raw_inv as Dictionary).get("active", false)) and str((raw_inv as Dictionary).get("target_sys_id", "")) == sys_id
		if not is_hostile_sys and not active_healthy_patrol and not active_sweep_here:
			var best_st: Dictionary = pick_best_service_station(state, flt, sys_id, cache)
			if not best_st.is_empty():
				flt["sys_order"] = {
					"kind": "dock",
					"target_id": str(best_st.get("id", "")),
					"target_pos": Vector2(best_st.get("pos", Vector2.ZERO)),
					"label": "Dock at %s" % str(best_st.get("name", "Station")),
				}
	return spawn_pos


static func fleet_in_system_speed(flt: Dictionary) -> float:
	var spd := BASE_SYS_SPEED * fleet_class_speed_mult(flt)
	var adm_b := BuPersType.admiral_bonuses_for_fleet(flt)
	var t_mult := maxf(0.75, float(adm_b.get("transit_mult", 1.0)))
	if bool(flt.get("silent_approach", false)):
		spd *= 0.62
	return spd * t_mult


static func order_fleet_in_system(state, fleet_id: String, kind: String, target_id: String = "", target_pos: Vector2 = Vector2.ZERO, label: String = "") -> Dictionary:
	if state == null or not state.fleets.has(fleet_id):
		return {"ok": false, "msg": "Fleet not found."}
	var flt: Dictionary = state.fleets[fleet_id]
	if str(flt.get("transit_to", "")) != "":
		return {"ok": false, "msg": "%s is currently in hyperspace transit." % str(flt["name"])}
	if kind == "attack":
		kind = "attack_fleet"
	elif kind == "hyper":
		kind = "retreat_hyper"
	if kind == "hold" or kind == "idle":
		flt["sys_order"] = {}
		flt["hold_station"] = true
		flt.erase("_return_dock")
		return {"ok": true, "msg": "%s holding current in-system station." % str(flt["name"])}
	flt["hold_station"] = (kind == "retreat_hyper")
	var dest := target_pos
	var lbl := label
	var sid := str(flt.get("system_id", ""))
	if kind == "attack_fleet":
		save_return_dock_if_applicable(state, flt, sid)
	else:
		flt.erase("_return_dock")
	if kind == "retreat_hyper":
		var orr := SystemOrreryDataType.build_system_orrery(state, sid)
		var hl_r := float(orr.get("hyper_limit_radius", SystemOrreryDataType.HYPER_LIMIT_RADIUS))
		var cur_p := ensure_fleet_pos(state, flt)
		var out_dir := cur_p.normalized() if cur_p.length() > 1.0 else Vector2.RIGHT
		dest = out_dir * (hl_r + 12.0)
		if lbl == "":
			lbl = "Burn to Hyper-Limit"
	elif kind == "attack_fleet" and state.fleets.has(target_id):
		var tf: Dictionary = state.fleets[target_id]
		dest = ensure_fleet_pos(state, tf)
		if lbl == "":
			lbl = "Intercept %s" % str(tf.get("name", target_id))
	elif kind == "escort" and state.fleets.has(target_id):
		var ef: Dictionary = state.fleets[target_id]
		dest = ensure_fleet_pos(state, ef)
		if lbl == "":
			lbl = "Escort %s" % str(ef.get("name", target_id))
	elif lbl == "":
		lbl = kind.capitalize()
	flt["sys_order"] = {
		"kind": kind,
		"target_id": target_id,
		"target_pos": dest,
		"label": lbl,
	}
	if str(flt.get("faction", "")) == str(state.player_faction):
		state.add_log("%s ordered: %s in %s." % [str(flt["name"]), lbl, str((state.systems.get(sid, {}) as Dictionary).get("name", sid))], "move")
	return {"ok": true, "msg": "%s -> %s" % [str(flt["name"]), lbl]}


static func _point_to_segment_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


# Build 233: Automatic passive Orrery terrain masking (star / gas giant / asteroid belt LOS occlusion).
static func is_terrain_masked(orrery: Dictionary, pos_a: Vector2, pos_b: Vector2, sim_day: float) -> Dictionary:
	if orrery.is_empty() or pos_a.distance_to(pos_b) < 28.0:
		return {"masked": false, "reason": "", "mult": 1.0}
	# 1. Primary star occultation (origin 0,0)
	if _point_to_segment_dist(Vector2.ZERO, pos_a, pos_b) <= 26.0:
		if pos_a.length() > 30.0 and pos_b.length() > 30.0:
			return {"masked": true, "reason": "Star-disc gravitic masking", "mult": 0.58}
	# 2. Gas giant / major planet occultation
	for pl_item in (orrery.get("planets", []) as Array):
		if pl_item is Dictionary:
			var pl: Dictionary = pl_item as Dictionary
			var pl_pos: Vector2 = SystemOrreryDataType.planet_pos_at(pl, sim_day)
			var ptype: String = str(pl.get("type", "")).to_lower()
			var occ_r: float = 24.0 if (ptype == "gas_giant" or ptype == "ice_giant") else 15.0
			if pos_a.distance_to(pl_pos) > occ_r + 6.0 and pos_b.distance_to(pl_pos) > occ_r + 6.0:
				if _point_to_segment_dist(pl_pos, pos_a, pos_b) <= occ_r:
					var pname: String = str(pl.get("name", "Planet"))
					return {"masked": true, "reason": "Planetary masking behind %s" % pname, "mult": 0.64}
	# 3. Asteroid belt / dust nebula system clutter
	for hz_item in (orrery.get("hazards", []) as Array):
		var hz_s: String = str(hz_item).to_lower()
		if hz_s.find("asteroid") >= 0 or hz_s.find("belt") >= 0 or hz_s.find("nebula") >= 0 or hz_s.find("dust") >= 0:
			return {"masked": true, "reason": "Belt / dust clutter masking", "mult": 0.78}
	return {"masked": false, "reason": "", "mult": 1.0}


static func effective_detection_radius(state, sys_id: String, observer_flt: Dictionary, target_flt: Dictionary, orrery_cache: Dictionary = {}) -> Dictionary:
	var pa := ensure_fleet_pos(state, observer_flt, orrery_cache)
	var pb := ensure_fleet_pos(state, target_flt, orrery_cache)
	var base_r := 155.0
	var mult := 1.0
	var reasons := PackedStringArray()
	if bool(target_flt.get("silent_approach", false)):
		mult *= 0.56
		reasons.append("Silent Approach")
	var orr: Dictionary = _get_orrery(state, sys_id, orrery_cache) if state != null and sys_id != "" else {}
	var sim_day: float = float(state.day_float) if state != null and state.get("day_float") != null else 0.0
	var tm: Dictionary = is_terrain_masked(orr, pa, pb, sim_day)
	if bool(tm.get("masked", false)):
		mult *= float(tm.get("mult", 0.72))
		reasons.append(str(tm.get("reason", "Terrain masked")))
	return {"radius": maxf(CONTACT_RADIUS + 8.0, base_r * mult), "masked": bool(tm.get("masked", false)), "reasons": reasons}


# Build 233: Classify enemy CO temperament from admiral / flagship traits for diversion AI.
static func _ai_co_temperament(flt: Dictionary) -> String:
	var blob := ""
	var adm_v = flt.get("admiral", null)
	if typeof(adm_v) == TYPE_DICTIONARY:
		var ad: Dictionary = adm_v as Dictionary
		blob += " " + str(ad.get("trait", "")) + " " + str(ad.get("traits", "")) + " " + str(ad.get("attitude", "")) + " " + str(ad.get("doctrine", ""))
	var ships_a: Array = flt.get("ships", []) as Array
	if not ships_a.is_empty() and ships_a[0] is Dictionary:
		var cap_v = (ships_a[0] as Dictionary).get("captain", null)
		if typeof(cap_v) == TYPE_DICTIONARY:
			var cd: Dictionary = cap_v as Dictionary
			blob += " " + str(cd.get("trait", "")) + " " + str(cd.get("traits", "")) + " " + str(cd.get("attitude", ""))
	var low := blob.to_lower()
	if low.find("aggress") >= 0 or low.find("bold") >= 0 or low.find("reckless") >= 0 or low.find("glory") >= 0 or low.find("audacious") >= 0 or low.find("fiery") >= 0:
		return "aggressive"
	if low.find("cautious") >= 0 or low.find("methodical") >= 0 or low.find("analytic") >= 0 or low.find("prudent") >= 0 or low.find("careful") >= 0:
		return "cautious"
	if low.find("stubborn") >= 0 or low.find("defens") >= 0 or low.find("by-the-book") >= 0 or low.find("steadfast") >= 0 or low.find("rigid") >= 0:
		return "stubborn"
	return "balanced"


static func has_hostile_in_contact(state, sys_id: String, flt_a: Dictionary, flt_b: Dictionary) -> bool:
	var cache: Dictionary = {}
	var pa := ensure_fleet_pos(state, flt_a, cache)
	var pb := ensure_fleet_pos(state, flt_b, cache)
	return pa.distance_to(pb) <= CONTACT_RADIUS


static func step_days(state, dt_days: float) -> void:
	if state == null or dt_days <= 0.0:
		return
	var orr_cache: Dictionary = {}
	var sys_map: Dictionary = state._build_system_fleets_map()
	for sid_k in sys_map.keys():
		var sid := str(sid_k)
		var here: Array = sys_map[sid]
		for flt_item in here:
			var flt: Dictionary = flt_item
			var cur_p := ensure_fleet_pos(state, flt, orr_cache)
			var fac := str(flt.get("faction", ""))
			var ord: Dictionary = flt.get("sys_order", {}) if typeof(flt.get("sys_order", {})) == TYPE_DICTIONARY else {}
			var kind := str(ord.get("kind", ""))

			# Build 233: AI fleets close on detected hostile fleets based on sensor/stealth masking & CO temperament (diversion AI).
			if kind == "" and fac != str(state.player_faction) and str(flt.get("raider_mode", "")) != "skirt":
				var co_temp: String = _ai_co_temperament(flt)
				var own_pwr: float = maxf(1.0, float(state.fleet_power(flt)))
				var sys_d: Dictionary = state.systems.get(sid, {}) as Dictionary
				var has_ai_net: bool = str(sys_d.get("owner", "")) == fac and int(sys_d.get("satellites", 0)) > 0
				var home_st: Dictionary = pick_best_service_station(state, flt, sid, orr_cache)
				var home_anchor: Vector2 = Vector2(home_st["pos"]) if not home_st.is_empty() else Vector2.ZERO
				var nearest_enemy: Dictionary = {}
				var best_score := 1e9
				for other_item in here:
					var ofd: Dictionary = other_item
					var ofac := str(ofd.get("faction", ""))
					if ofac == fac:
						continue
					if not bool(state.is_hostile_in_system(fac, ofac, sid)):
						continue
					var op := ensure_fleet_pos(state, ofd, orr_cache)
					var d_val := cur_p.distance_to(op)
					var det_info: Dictionary = effective_detection_radius(state, sid, flt, ofd, orr_cache)
					var det_r: float = float(det_info["radius"])
					if has_ai_net and not bool(ofd.get("silent_approach", false)):
						det_r = maxf(det_r, 340.0)
					elif has_ai_net:
						det_r = maxf(det_r, 170.0)
					if d_val > det_r:
						continue
					var e_pwr: float = maxf(1.0, float(state.fleet_power(ofd)))
					var is_small_decoy: bool = (e_pwr < own_pwr * 0.35)
					var dist_to_home: float = op.distance_to(home_anchor)
					if co_temp == "cautious" and is_small_decoy and dist_to_home > 115.0:
						continue
					if co_temp == "stubborn" and dist_to_home > 125.0 and cur_p.distance_to(home_anchor) <= 95.0:
						continue
					var score: float = d_val
					if co_temp == "aggressive":
						# Aggressive COs eagerly take diversion bait on nearest contact
						score = d_val * (0.78 if is_small_decoy else 1.0)
					if score < best_score:
						best_score = score
						nearest_enemy = ofd
				if not nearest_enemy.is_empty():
					kind = "attack_fleet"
					ord = {
						"kind": "attack_fleet",
						"target_id": str(nearest_enemy.get("id", "")),
						"target_pos": ensure_fleet_pos(state, nearest_enemy, orr_cache),
						"label": "Intercept %s" % str(nearest_enemy.get("name", "")),
					}
					flt["sys_order"] = ord

			if kind == "" or kind == "spool_hyper":
				# Build 322: Calm station loiter orbits (smooth gentle orbit around docked station or anchor)
				var cur_spd_idle: float = clampf(float(flt.get("sys_speed", 0.0)), 0.0, 1.0)
				flt["sys_speed"] = maxf(0.0, cur_spd_idle - 3.6 * dt_days)
				if kind == "":
					var dock_info: Dictionary = fleet_docked_station(state, flt, orr_cache)
					var l_anchor: Vector2 = Vector2(dock_info["pos"]) if bool(dock_info.get("docked", false)) else Vector2(flt.get("loiter_anchor", cur_p))
					var l_rad: float = 20.0 if bool(dock_info.get("docked", false)) else 14.0
					if cur_p.distance_to(l_anchor) > 42.0:
						l_anchor = cur_p
						flt["loiter_anchor"] = l_anchor
					var l_ang: float = float(flt.get("loiter_angle", (cur_p - l_anchor).angle())) + 0.34 * dt_days
					flt["loiter_angle"] = l_ang
					var tgt_orb: Vector2 = l_anchor + Vector2.from_angle(l_ang) * l_rad
					var blend_t: float = clampf(1.0 - exp(-2.8 * dt_days), 0.0, 1.0)
					flt["sys_pos"] = cur_p.lerp(tgt_orb, blend_t)
					var tang_dir: Vector2 = Vector2.from_angle(l_ang + PI * 0.5)
					var prev_vd: Vector2 = Vector2(flt.get("sys_vel_dir", tang_dir))
					var cur_a: float = prev_vd.angle() if prev_vd.length_squared() > 0.001 else tang_dir.angle()
					var next_a: float = cur_a + clampf(wrapf(tang_dir.angle() - cur_a, -PI, PI), -3.2 * dt_days, 3.2 * dt_days)
					flt["sys_vel_dir"] = Vector2.from_angle(next_a)
				continue

			# Resolve dynamic target position for tracking orders
			var target_id := str(ord.get("target_id", ""))
			var dest := Vector2(ord.get("target_pos", cur_p))
			if kind == "attack_fleet" or kind == "escort":
				if state.fleets.has(target_id):
					var tgt_f: Dictionary = state.fleets[target_id]
					if str(tgt_f.get("system_id", "")) == sid and str(tgt_f.get("transit_to", "")) == "":
						dest = ensure_fleet_pos(state, tgt_f, orr_cache)
						ord["target_pos"] = dest
					else:
						flt["sys_order"] = {}
						continue
				else:
					flt["sys_order"] = {}
					continue

			var delta := dest - cur_p
			var dist := delta.length()
			var max_step := fleet_in_system_speed(flt) * dt_days
			if kind == "attack_fleet" and fac == str(state.player_faction):
				max_step *= 1.18
			if dist > 2.0:
				var desired_dir := delta / dist
				# Build 322: Smooth heading slerp (no instant direction snapping)
				var raw_vd: Variant = flt.get("sys_vel_dir", desired_dir)
				var cur_vd: Vector2 = Vector2(raw_vd) if typeof(raw_vd) == TYPE_VECTOR2 and (raw_vd as Vector2).length_squared() > 0.001 else desired_dir
				var cur_ang: float = cur_vd.angle()
				var ang_diff: float = wrapf(desired_dir.angle() - cur_ang, -PI, PI)
				var max_turn: float = 5.2 * dt_days
				var next_ang: float = cur_ang + clampf(ang_diff, -max_turn, max_turn)
				var smooth_dir: Vector2 = Vector2.from_angle(next_ang)
				flt["sys_vel_dir"] = smooth_dir
				if kind == "escort" and dist <= 22.0:
					flt["sys_speed"] = maxf(0.0, float(flt.get("sys_speed", 0.0)) - 4.0 * dt_days)
					continue
				# Build 322: Eased acceleration & smooth braking curve approaching waypoint
				var brake_frac: float = clampf(dist / 42.0, 0.16, 1.0)
				var eased_tgt: float = brake_frac * brake_frac * (3.0 - 2.0 * brake_frac)
				eased_tgt = clampf(maxf(0.18, eased_tgt), 0.18, 1.0)
				var cur_spd: float = clampf(float(flt.get("sys_speed", 0.2)), 0.0, 1.0)
				var rate: float = 2.8 if eased_tgt > cur_spd else 4.2
				cur_spd = move_toward(cur_spd, eased_tgt, rate * dt_days)
				flt["sys_speed"] = cur_spd
				var move_step: float = max_step * cur_spd
				# Blend slightly toward desired_dir so tight turns still make forward progress
				var move_dir: Vector2 = smooth_dir.lerp(desired_dir, 0.55).normalized()
				if dist <= move_step:
					flt["sys_pos"] = dest
					flt["loiter_anchor"] = dest
				else:
					flt["sys_pos"] = cur_p + move_dir * move_step

			# Check arrival actions for POI orders
			var new_dist := Vector2(flt["sys_pos"]).distance_to(dest)
			if kind == "move" or kind == "orbit" or kind == "retreat_hyper" or kind == "sweep" or kind == "skirt" or kind == "depart_burn":
				if new_dist <= 10.0:
					flt["sys_order"] = {}
					flt["loiter_anchor"] = Vector2(flt["sys_pos"])
					flt["loiter_angle"] = 0.0
			elif kind == "dock" and new_dist <= DOCK_ORBIT_RADIUS:
				var st_lbl: String = str(ord.get("label", "Station")).replace("Dock at ", "")
				flt["sys_order"] = {}
				if fac == str(state.player_faction) and state.systems.has(sid):
					var s_d: Dictionary = state.systems[sid]
					var s_ow: String = str(s_d.get("owner", ""))
					var is_neutral_port: bool = (s_ow != "" and not bool(state.is_system_friendly_port(fac, sid)) and not bool(state.is_hostile(fac, s_ow)))
					if is_neutral_port and fleet_needs_supplies(flt) and str(flt.get("_neutral_supply_prompted_sys", "")) != sid and state.pending_neutral_supply_prompt.is_empty():
						flt["_neutral_supply_prompted_sys"] = sid
						state.pending_neutral_supply_prompt = {
							"fleet_id": str(flt["id"]),
							"fleet_name": str(flt["name"]),
							"sys_id": sid,
							"sys_name": str(s_d.get("name", sid)),
							"station_name": st_lbl,
						}
			elif kind == "raid" and new_dist <= POI_ARRIVE_RADIUS:
				var raid_kind := target_id if (target_id == "munitions" or target_id == "spares") else "munitions"
				var r_res: Dictionary = FrontierOpsType.raid_enemy_depot(state, fac, sid, raid_kind, Vector2(flt["sys_pos"]))
				if not bool(r_res.get("ok", false)) and fac == str(state.player_faction):
					state.add_log("RAID ABORTED: %s" % str(r_res.get("msg", "")), "alert")
				flt["sys_order"] = {}
			elif kind == "capture" and new_dist <= POI_ARRIVE_RADIUS:
				var s_dict: Dictionary = state.systems.get(sid, {})
				if target_id == "pirate_base" or target_id.ends_with("_pirate_base") or (bool(s_dict.get("pirate_den", false)) and bool(s_dict.get("pirate_base_alive", false))):
					var a_res: Dictionary = FrontierOpsType.start_pirate_base_assault(state, fac, sid)
					if not bool(a_res.get("ok", false)) and fac == str(state.player_faction):
						state.add_log("ASSAULT: %s" % str(a_res.get("msg", "")), "alert")
				else:
					var c_res: Dictionary = ConquestSystemType.start_siege(state, fac, sid)
					if not bool(c_res.get("ok", false)) and fac == str(state.player_faction):
						state.add_log("SIEGE: %s" % str(c_res.get("msg", "")), "alert")
				flt["sys_order"] = {}


static func serialize_fleet_in_system(flt: Dictionary) -> void:
	if flt.has("sys_pos") and typeof(flt["sys_pos"]) == TYPE_VECTOR2:
		var sp := Vector2(flt["sys_pos"])
		flt["sys_pos"] = {"x": sp.x, "y": sp.y}
	if flt.has("depart_sys_pos") and typeof(flt["depart_sys_pos"]) == TYPE_VECTOR2:
		var dp := Vector2(flt["depart_sys_pos"])
		flt["depart_sys_pos"] = {"x": dp.x, "y": dp.y}
	if flt.has("sys_vel_dir") and typeof(flt["sys_vel_dir"]) == TYPE_VECTOR2:
		var sv := Vector2(flt["sys_vel_dir"])
		flt["sys_vel_dir"] = {"x": sv.x, "y": sv.y}
	if flt.has("loiter_anchor") and typeof(flt["loiter_anchor"]) == TYPE_VECTOR2:
		var la := Vector2(flt["loiter_anchor"])
		flt["loiter_anchor"] = {"x": la.x, "y": la.y}
	flt["sys_speed"] = clampf(float(flt.get("sys_speed", 0.0)), 0.0, 1.0)
	flt["loiter_angle"] = float(flt.get("loiter_angle", 0.0))
	if flt.has("sys_order") and typeof(flt["sys_order"]) == TYPE_DICTIONARY:
		var ord: Dictionary = (flt["sys_order"] as Dictionary).duplicate(true)
		if ord.has("target_pos") and typeof(ord["target_pos"]) == TYPE_VECTOR2:
			var tp := Vector2(ord["target_pos"])
			ord["target_pos"] = {"x": tp.x, "y": tp.y}
		flt["sys_order"] = ord
	if flt.has("_return_dock") and typeof(flt["_return_dock"]) == TYPE_DICTIONARY:
		var rd: Dictionary = (flt["_return_dock"] as Dictionary).duplicate(true)
		if rd.has("pos") and typeof(rd["pos"]) == TYPE_VECTOR2:
			var rp := Vector2(rd["pos"])
			rd["pos"] = {"x": rp.x, "y": rp.y}
		flt["_return_dock"] = rd


static func _safe_vec2(raw, fallback: Vector2) -> Vector2:
	if typeof(raw) == TYPE_DICTIONARY:
		var vd: Dictionary = raw as Dictionary
		var vx: float = float(vd.get("x", fallback.x))
		var vy: float = float(vd.get("y", fallback.y))
		if is_finite(vx) and is_finite(vy):
			return Vector2(vx, vy)
		return fallback
	elif typeof(raw) == TYPE_VECTOR2:
		var v: Vector2 = raw
		if is_finite(v.x) and is_finite(v.y):
			return v
		return fallback
	return fallback


static func deserialize_fleet_in_system(flt: Dictionary) -> void:
	var sp_raw = flt.get("sys_pos", null)
	if typeof(sp_raw) == TYPE_DICTIONARY or typeof(sp_raw) == TYPE_VECTOR2:
		flt["sys_pos"] = _safe_vec2(sp_raw, Vector2.ZERO)
	else:
		flt.erase("sys_pos")
	var dp_raw = flt.get("depart_sys_pos", null)
	if typeof(dp_raw) == TYPE_DICTIONARY or typeof(dp_raw) == TYPE_VECTOR2:
		flt["depart_sys_pos"] = _safe_vec2(dp_raw, Vector2.ZERO)
	else:
		flt.erase("depart_sys_pos")
	var hc_raw: float = float(flt.get("hyper_cooldown_days", 0.0))
	flt["hyper_cooldown_days"] = clampf(hc_raw, 0.0, 15.0) if is_finite(hc_raw) else 0.0
	var hs_raw: float = float(flt.get("hyper_spool_days", 0.0))
	flt["hyper_spool_days"] = clampf(hs_raw, 0.0, 5.0) if is_finite(hs_raw) else 0.0
	flt["hold_station"] = bool(flt.get("hold_station", false))
	var sv_vec: Vector2 = _safe_vec2(flt.get("sys_vel_dir", null), Vector2.UP)
	flt["sys_vel_dir"] = sv_vec.normalized() if sv_vec.length_squared() > 1e-6 else Vector2.UP
	var ss_raw: float = float(flt.get("sys_speed", 0.0))
	flt["sys_speed"] = clampf(ss_raw, 0.0, 1.0) if is_finite(ss_raw) else 0.0
	var la_f: float = float(flt.get("loiter_angle", 0.0))
	flt["loiter_angle"] = wrapf(la_f, -PI, PI) if is_finite(la_f) else 0.0
	var la_raw = flt.get("loiter_anchor", null)
	if typeof(la_raw) == TYPE_DICTIONARY or typeof(la_raw) == TYPE_VECTOR2:
		flt["loiter_anchor"] = _safe_vec2(la_raw, Vector2.ZERO)
	else:
		flt.erase("loiter_anchor")
	var ord_raw = flt.get("sys_order", {})
	if typeof(ord_raw) == TYPE_DICTIONARY:
		var ord: Dictionary = (ord_raw as Dictionary).duplicate(true)
		var tp_raw = ord.get("target_pos", null)
		if typeof(tp_raw) == TYPE_DICTIONARY or typeof(tp_raw) == TYPE_VECTOR2:
			ord["target_pos"] = _safe_vec2(tp_raw, Vector2.ZERO)
		flt["sys_order"] = ord
	else:
		flt["sys_order"] = {}
	var rd_raw = flt.get("_return_dock", null)
	if typeof(rd_raw) == TYPE_DICTIONARY:
		var rd: Dictionary = (rd_raw as Dictionary).duplicate(true)
		rd["pos"] = _safe_vec2(rd.get("pos", null), Vector2.ZERO)
		flt["_return_dock"] = rd
	elif rd_raw != null:
		flt.erase("_return_dock")
