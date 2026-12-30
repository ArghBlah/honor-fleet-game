# Build 392 (Phase 1): Officer-Level Morale, Domestic Bloc Ties, Covert Operatives & ONI Counter-Intel.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
class_name OfficerMorale
extends RefCounted

const DomesticFactionsType = preload("res://scripts/strategic/domestic_factions.gd")

const DEFAULT_MORALE := 75.0
const RELIEF_PENALTY_BASE := 15.0
const RELIEF_PENALTY_PROUD := 20.0
const RELIEF_PENALTY_STEADY := 12.0
const MUTINY_MORALE_THRESHOLD := 35.0
const CRITICAL_MORALE_THRESHOLD := 20.0

const LOYALTY_LOYAL := "loyal"
const LOYALTY_RIVAL_MOLE := "rival_mole"
const LOYALTY_MESA_SLEEPER := "mesa_sleeper"
const LOYALTY_TRAITOR := "traitor"

const BLOC_SHORT := {
	"merchants": "Merchants",
	"nobility": "Nobility",
	"admiralty": "Admiralty",
	"public": "Public",
}


static func has_treecat_bond(off: Dictionary) -> bool:
	if off.is_empty():
		return false
	var raw_tr: Variant = off.get("traits", [])
	if typeof(raw_tr) != TYPE_ARRAY:
		return false
	return (raw_tr as Array).has("treecat_bond")


static func is_compromised(off: Dictionary) -> bool:
	if off.is_empty() or bool(off.get("acting", false)) or bool(off.get("entourage", false)):
		return false
	if has_treecat_bond(off):
		return false
	var st: String = str(off.get("loyalty_status", LOYALTY_LOYAL))
	return st == LOYALTY_RIVAL_MOLE or st == LOYALTY_MESA_SLEEPER or st == LOYALTY_TRAITOR


static func is_exposed_operative(off: Dictionary) -> bool:
	return is_compromised(off) and bool(off.get("loyalty_exposed", false))


static func exposed_badge(off: Dictionary) -> String:
	if not is_exposed_operative(off):
		return ""
	var st: String = str(off.get("loyalty_status", ""))
	match st:
		LOYALTY_RIVAL_MOLE:
			return " [EXPOSED MOLE]"
		LOYALTY_MESA_SLEEPER:
			return " [EXPOSED MESAN]"
		LOYALTY_TRAITOR:
			return " [EXPOSED TRAITOR]"
	return ""


static func exposed_label(off: Dictionary) -> String:
	if not is_exposed_operative(off):
		return ""
	var st: String = str(off.get("loyalty_status", ""))
	var h: String = str(off.get("loyalty_handler", ""))
	match st:
		LOYALTY_RIVAL_MOLE:
			return "Rival Mole (%s)" % (h.capitalize() if h != "" else "Foreign")
		LOYALTY_MESA_SLEEPER:
			return "Mesan Alignment Sleeper"
		LOYALTY_TRAITOR:
			return "Traitor (%s)" % (h.capitalize() if h != "" else "Turned")
	return ""


static func officer_bloc(off: Dictionary) -> String:
	if off.is_empty() or bool(off.get("acting", false)):
		return ""
	var b: String = str(off.get("bloc", ""))
	if DomesticFactionsType.BLOC_ORDER.has(b):
		return b
	var seed_s: String = str(off.get("id", off.get("name", "off")))
	var idx: int = absi(seed_s.hash()) % DomesticFactionsType.BLOC_ORDER.size()
	return str(DomesticFactionsType.BLOC_ORDER[idx])


static func bloc_badge(off: Dictionary) -> String:
	var b: String = officer_bloc(off)
	if b == "":
		return ""
	return " [%s]" % str(BLOC_SHORT.get(b, b.capitalize()))


static func bloc_display_name(state, faction_id: String, bloc_id: String) -> String:
	if bloc_id == "":
		return "Unaligned"
	if state != null and state.empires.has(faction_id):
		var df: Dictionary = DomesticFactionsType.ensure_empire_factions(state, faction_id)
		var blocs: Dictionary = df.get("blocs", {}) as Dictionary
		if blocs.has(bloc_id):
			var raw_n: String = str((blocs[bloc_id] as Dictionary).get("name", bloc_id.capitalize()))
			var pi: int = raw_n.find(" (")
			return raw_n.substr(0, pi) if pi > 0 else raw_n
	return str(BLOC_SHORT.get(bloc_id, bloc_id.capitalize()))


static func morale_color(m_val: float) -> Color:
	if m_val >= 65.0:
		return Color(0.45, 0.96, 0.68)
	if m_val >= 45.0:
		return Color(0.80, 0.90, 0.98)
	if m_val >= 25.0:
		return Color(1.0, 0.80, 0.34)
	return Color(1.0, 0.40, 0.38)


static func _count_empire_officers_and_moles(state, faction_id: String) -> Dictionary:
	var total := 0
	var moles := 0
	if state == null:
		return {"total": 0, "moles": 0}
	for flt_v in state.fleets.values():
		var flt: Dictionary = flt_v as Dictionary
		if str(flt.get("faction", "")) != faction_id:
			continue
		var adm: Dictionary = flt.get("admiral", {}) as Dictionary
		if not adm.is_empty():
			total += 1
			if is_compromised(adm):
				moles += 1
		for sh_v in (flt.get("ships", []) as Array):
			var sh: Dictionary = sh_v as Dictionary
			var cap: Dictionary = sh.get("captain", {}) as Dictionary
			if not cap.is_empty() and not bool(cap.get("acting", false)):
				total += 1
				if is_compromised(cap):
					moles += 1
			var offs: Dictionary = sh.get("officers", {}) as Dictionary
			for rk in offs.keys():
				var od: Dictionary = offs[rk] as Dictionary
				if not od.is_empty() and not bool(od.get("acting", false)):
					total += 1
					if is_compromised(od):
						moles += 1
	var emp: Dictionary = state.empires.get(faction_id, {}) as Dictionary
	var bp: Dictionary = emp.get("bupers", {}) as Dictionary
	for o_v in (bp.get("officer_pool", []) as Array):
		if typeof(o_v) == TYPE_DICTIONARY:
			var od2: Dictionary = o_v as Dictionary
			total += 1
			if is_compromised(od2):
				moles += 1
	return {"total": total, "moles": moles}


static func _seeded_rng(state, salt: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	var base_seed: int = int(state.galaxy_seed) if (state != null and "galaxy_seed" in state) else 1905
	r.seed = int(hash("%d:%s" % [base_seed, salt]))
	return r


static func _pick_rival_handler(state, faction_id: String, salt: String = "") -> String:
	if state == null:
		return "haven" if faction_id != "haven" else "manticore"
	var hostiles: Array = []
	var others: Array = []
	for f_raw in state.PLAYABLE_FACTIONS:
		var fid: String = str(f_raw)
		if fid == faction_id or not state.empires.has(fid):
			continue
		others.append(fid)
		if bool(state.is_hostile(faction_id, fid)):
			hostiles.append(fid)
	var pool: Array = hostiles if not hostiles.is_empty() else others
	if pool.is_empty():
		return "mesa"
	var r := _seeded_rng(state, "handler:%s:%s" % [faction_id, salt])
	return str(pool[int(r.randi_range(0, pool.size() - 1))])


static func ensure_officer_fields(state, off: Dictionary, faction_id: String, allow_covert_roll: bool = false) -> void:
	if off.is_empty():
		return
	if not off.has("morale"):
		off["morale"] = DEFAULT_MORALE
	else:
		off["morale"] = clampf(float(off.get("morale", DEFAULT_MORALE)), 0.0, 100.0)
	if bool(off.get("acting", false)) or bool(off.get("entourage", false)):
		off["bloc"] = ""
		off["loyalty_status"] = LOYALTY_LOYAL
		off["loyalty_handler"] = ""
		off["loyalty_exposed"] = false
		return
	var oid_salt: String = str(off.get("id", off.get("name", "off")))
	var cur_b: String = str(off.get("bloc", ""))
	if not DomesticFactionsType.BLOC_ORDER.has(cur_b):
		if state != null:
			var brng := _seeded_rng(state, "bloc:%s:%s" % [faction_id, oid_salt])
			var b_idx: int = int(brng.randi_range(0, DomesticFactionsType.BLOC_ORDER.size() - 1))
			off["bloc"] = str(DomesticFactionsType.BLOC_ORDER[b_idx])
		else:
			off["bloc"] = officer_bloc(off)
	var cur_l: String = str(off.get("loyalty_status", ""))
	if cur_l == "":
		off["loyalty_status"] = LOYALTY_LOYAL
	if not off.has("loyalty_handler"):
		off["loyalty_handler"] = ""
	if not off.has("loyalty_exposed"):
		off["loyalty_exposed"] = false
	if has_treecat_bond(off):
		off["loyalty_status"] = LOYALTY_LOYAL
		off["loyalty_handler"] = ""
		off["loyalty_exposed"] = false
		return
	if allow_covert_roll and state != null and str(off.get("character_id", "")) == "" and str(off.get("loyalty_status", LOYALTY_LOYAL)) == LOYALTY_LOYAL:
		var counts: Dictionary = _count_empire_officers_and_moles(state, faction_id)
		var max_moles: int = maxi(1, int(counts["total"]) / 12)
		if int(counts["moles"]) < max_moles:
			var mesa_threat: float = 20.0
			var has_mesa_cell := false
			if typeof(state.oni) == TYPE_DICTIONARY and (state.oni as Dictionary).has("mesa_shadow"):
				var ms: Dictionary = (state.oni as Dictionary)["mesa_shadow"] as Dictionary
				mesa_threat = float(ms.get("threat", 20.0))
				has_mesa_cell = not (ms.get("cells", []) as Array).is_empty()
			var mesa_p: float = 0.03 if (mesa_threat >= 35.0 or has_mesa_cell) else 0.01
			var rival_p: float = 0.035
			var crng := _seeded_rng(state, "covert:%s:%s" % [faction_id, oid_salt])
			var r_val: float = float(crng.randf())
			if r_val < mesa_p:
				off["loyalty_status"] = LOYALTY_MESA_SLEEPER
				off["loyalty_handler"] = "mesa"
				off["loyalty_exposed"] = false
			elif r_val < mesa_p + rival_p:
				off["loyalty_status"] = LOYALTY_RIVAL_MOLE
				off["loyalty_handler"] = _pick_rival_handler(state, faction_id, oid_salt)
				off["loyalty_exposed"] = false


static func plant_covert_status(off: Dictionary, status: String, handler_faction: String, exposed: bool = false) -> bool:
	if off.is_empty() or bool(off.get("acting", false)) or bool(off.get("entourage", false)):
		return false
	if has_treecat_bond(off):
		return false
	if status != LOYALTY_LOYAL and status != LOYALTY_RIVAL_MOLE and status != LOYALTY_MESA_SLEEPER and status != LOYALTY_TRAITOR:
		return false
	off["loyalty_status"] = status
	off["loyalty_handler"] = "" if status == LOYALTY_LOYAL else handler_faction
	off["loyalty_exposed"] = false if status == LOYALTY_LOYAL else exposed
	return true


static func relief_penalty_for(off: Dictionary) -> float:
	var pers: String = str(off.get("personality", "")).to_lower()
	if pers == "glory" or pers == "hardline":
		return RELIEF_PENALTY_PROUD
	if pers == "steady" or pers == "cautious":
		return RELIEF_PENALTY_STEADY
	return RELIEF_PENALTY_BASE


static func on_officer_relieved(state, faction_id: String, off: Dictionary, context_label: String = "") -> float:
	if off.is_empty() or bool(off.get("acting", false)) or bool(off.get("entourage", false)):
		return DEFAULT_MORALE
	if str(off.get("casualty", "")) == "kia":
		return float(off.get("morale", DEFAULT_MORALE))
	ensure_officer_fields(state, off, faction_id, false)
	var pen: float = relief_penalty_for(off)
	var old_m: float = float(off.get("morale", DEFAULT_MORALE))
	var new_m: float = clampf(old_m - pen, 0.0, 100.0)
	off["morale"] = new_m
	if state != null and faction_id == str(state.player_faction):
		var role_s: String = str(off.get("role", "Officer"))
		var ctx: String = (" from %s" % context_label) if context_label != "" else ""
		state.add_log("BuPers MORALE: Relieving %s %s%s reduced their morale (-%d -> %d%%)." % [
			role_s, str(off.get("name", "Officer")), ctx, roundi(pen), roundi(new_m)], "info")
	return new_m


static func on_admiral_battle_outcome(adm: Dictionary, won: bool) -> void:
	if adm.is_empty() or str(adm.get("casualty", "")) == "kia":
		return
	var cur_m: float = float(adm.get("morale", DEFAULT_MORALE))
	var pers: String = str(adm.get("personality", "")).to_lower()
	var delta: float = (10.0 if pers == "glory" else 8.0) if won else (-7.0 if (pers == "steady" or pers == "honourable" or has_treecat_bond(adm)) else -10.0)
	adm["morale"] = clampf(cur_m + delta, 0.0, 100.0)


static func on_battle_outcome(state, ship: Dictionary, won: bool, faction_id: String = "") -> void:
	if ship.is_empty():
		return
	var hull_pct: float = float(ship.get("hull_pct", 100.0))
	var crew_pct: float = float(ship.get("crew_pct", 100.0))
	var heavy_shock: float = -4.0 if (not won and (hull_pct < 50.0 or crew_pct < 65.0)) else 0.0
	var targets: Array = []
	var cap: Dictionary = ship.get("captain", {}) as Dictionary
	if not cap.is_empty():
		targets.append(cap)
	var offs: Dictionary = ship.get("officers", {}) as Dictionary
	for rk in offs.keys():
		var od: Variant = offs[rk]
		if typeof(od) == TYPE_DICTIONARY and not (od as Dictionary).is_empty():
			targets.append(od as Dictionary)
	for o_raw in targets:
		var o: Dictionary = o_raw as Dictionary
		if bool(o.get("acting", false)) or bool(o.get("entourage", false)) or str(o.get("casualty", "")) == "kia":
			continue
		ensure_officer_fields(state, o, faction_id, false)
		var pers: String = str(o.get("personality", "")).to_lower()
		var delta: float = 0.0
		if won:
			delta = 10.0 if pers == "glory" else 8.0
		else:
			delta = -10.0 + heavy_shock
			if pers == "steady" or pers == "honourable" or has_treecat_bond(o):
				delta += 3.0
		o["morale"] = clampf(float(o.get("morale", DEFAULT_MORALE)) + delta, 0.0, 100.0)


static func _bloc_loyalty_info(state, faction_id: String, bloc_id: String) -> Dictionary:
	if state == null or bloc_id == "" or not state.empires.has(faction_id):
		return {"loyalty": 70.0, "crack_active": false}
	var df: Dictionary = DomesticFactionsType.ensure_empire_factions(state, faction_id)
	var blocs: Dictionary = df.get("blocs", {}) as Dictionary
	if not blocs.has(bloc_id):
		return {"loyalty": 70.0, "crack_active": false}
	var bd: Dictionary = blocs[bloc_id] as Dictionary
	return {
		"loyalty": float(bd.get("loyalty", 70.0)),
		"crack_active": bool(bd.get("crack_active", false)) or float(bd.get("loyalty", 70.0)) <= DomesticFactionsType.CRACK_THRESHOLD,
	}


static func ship_morale_summary(state, ship: Dictionary, flt: Dictionary = {}) -> Dictionary:
	if ship.is_empty():
		return {
			"morale": DEFAULT_MORALE,
			"mutiny_risk_pct": 0,
			"unhappy_bloc_count": 0,
			"conspirator_count": 0,
			"exposed_count": 0,
			"has_co_conspirator": false,
			"bridge_fight_eligible": false,
			"status": "steady",
			"color": morale_color(DEFAULT_MORALE),
			"tag": "",
		}
	var fid: String = str(flt.get("faction", ""))
	if fid == "" and state != null:
		fid = str(state.player_faction)
	var cap: Dictionary = ship.get("captain", {}) as Dictionary
	var co_morale: float = float(cap.get("morale", DEFAULT_MORALE)) if not cap.is_empty() else 55.0
	var unhappy_blocs: int = 0
	var conspirators: int = 0
	var exposed_cnt: int = 0
	var co_consp: bool = false
	var has_treecat: bool = false
	if not cap.is_empty() and not bool(cap.get("acting", false)):
		var cb: Dictionary = _bloc_loyalty_info(state, fid, officer_bloc(cap))
		if float(cb["loyalty"]) < 45.0 or bool(cb["crack_active"]):
			unhappy_blocs += 1
		if is_compromised(cap):
			conspirators += 1
			co_consp = true
			if is_exposed_operative(cap):
				exposed_cnt += 1
		if has_treecat_bond(cap):
			has_treecat = true
	var bridge_sum: float = 0.0
	var bridge_cnt: int = 0
	var offs: Dictionary = ship.get("officers", {}) as Dictionary
	for rk in offs.keys():
		var od_v: Variant = offs[rk]
		if typeof(od_v) != TYPE_DICTIONARY or (od_v as Dictionary).is_empty():
			continue
		var od: Dictionary = od_v as Dictionary
		bridge_sum += float(od.get("morale", DEFAULT_MORALE))
		bridge_cnt += 1
		if not bool(od.get("acting", false)):
			var ob: Dictionary = _bloc_loyalty_info(state, fid, officer_bloc(od))
			if float(ob["loyalty"]) < 45.0 or bool(ob["crack_active"]):
				unhappy_blocs += 1
			if is_compromised(od):
				conspirators += 1
				if is_exposed_operative(od):
					exposed_cnt += 1
			if has_treecat_bond(od):
				has_treecat = true
	var bridge_avg: float = bridge_sum / float(bridge_cnt) if bridge_cnt > 0 else DEFAULT_MORALE
	var crew_pct: float = clampf(float(ship.get("crew_pct", 100.0)), 10.0, 100.0)
	var adm_aura: float = crew_pct
	if not flt.is_empty():
		var adm: Dictionary = flt.get("admiral", {}) as Dictionary
		if not adm.is_empty() and str(adm.get("casualty", "")) == "":
			adm_aura = lerpf(crew_pct, float(adm.get("morale", DEFAULT_MORALE)), 0.50)
	var eff_morale: float = clampf(co_morale * 0.40 + bridge_avg * 0.40 + adm_aura * 0.20, 0.0, 100.0)
	var risk: float = 0.0
	if eff_morale < MUTINY_MORALE_THRESHOLD:
		risk = (MUTINY_MORALE_THRESHOLD - eff_morale) * 1.8
		if eff_morale < CRITICAL_MORALE_THRESHOLD:
			risk += (CRITICAL_MORALE_THRESHOLD - eff_morale) * 1.4
	if unhappy_blocs > 0 and eff_morale < 50.0:
		risk += float(unhappy_blocs) * 4.5
	if conspirators > 0 and eff_morale < 55.0:
		risk += float(conspirators) * 8.0
	if has_treecat:
		risk = maxf(0.0, risk - 12.0)
	var risk_i: int = clampi(roundi(risk), 0, 95)
	var st_lbl: String = "high" if eff_morale >= 65.0 else ("steady" if eff_morale >= 45.0 else ("strained" if eff_morale >= 25.0 else "mutinous"))
	var tag_s: String = "[!MUTINY %d%%]" % risk_i if risk_i >= 25 else ("[LOW MORALE]" if eff_morale < 40.0 else "")
	return {
		"morale": eff_morale,
		"mutiny_risk_pct": risk_i,
		"unhappy_bloc_count": unhappy_blocs,
		"conspirator_count": conspirators,
		"exposed_count": exposed_cnt,
		"has_co_conspirator": co_consp,
		"bridge_fight_eligible": conspirators >= 2 or (co_consp and conspirators >= 1 and eff_morale < 45.0),
		"status": st_lbl,
		"color": morale_color(eff_morale),
		"tag": tag_s,
	}


static func fleet_morale_summary(state, flt: Dictionary) -> Dictionary:
	if flt.is_empty():
		return {"morale": DEFAULT_MORALE, "max_mutiny_risk": 0, "at_risk_ships": 0, "exposed_count": 0, "color": morale_color(DEFAULT_MORALE)}
	var sum_m: float = 0.0
	var cnt: int = 0
	var max_risk: int = 0
	var at_risk: int = 0
	var exposed_tot: int = 0
	var adm: Dictionary = flt.get("admiral", {}) as Dictionary
	if not adm.is_empty() and is_exposed_operative(adm):
		exposed_tot += 1
	for sh_v in (flt.get("ships", []) as Array):
		var sh: Dictionary = sh_v as Dictionary
		if bool(sh.get("mothballed", false)):
			continue
		var sm: Dictionary = ship_morale_summary(state, sh, flt)
		sum_m += float(sm["morale"])
		cnt += 1
		var r: int = int(sm["mutiny_risk_pct"])
		if r > max_risk:
			max_risk = r
		if r >= 15:
			at_risk += 1
		exposed_tot += int(sm["exposed_count"])
	var avg_m: float = sum_m / float(cnt) if cnt > 0 else DEFAULT_MORALE
	return {
		"morale": avg_m,
		"max_mutiny_risk": max_risk,
		"at_risk_ships": at_risk,
		"exposed_count": exposed_tot,
		"color": morale_color(avg_m),
	}


static func _tick_single_officer_monthly(state, fid: String, off: Dictionary, ship: Dictionary, flt: Dictionary, emp_delta: float, command_aura: float) -> void:
	if off.is_empty() or bool(off.get("acting", false)) or bool(off.get("entourage", false)):
		return
	if str(off.get("casualty", "")) == "kia":
		return
	ensure_officer_fields(state, off, fid, false)
	var b_info: Dictionary = _bloc_loyalty_info(state, fid, officer_bloc(off))
	var b_loy: float = float(b_info["loyalty"])
	var b_crack: bool = bool(b_info["crack_active"])
	var delta: float = emp_delta + command_aura
	if b_crack:
		delta -= 5.0
	elif b_loy < 45.0:
		delta -= 2.5
	elif b_loy >= 75.0:
		delta += 1.5
	if not ship.is_empty():
		var fat: float = float(ship.get("fatigue_pct", 0.0))
		var in_friendly_port: bool = false
		if not flt.is_empty() and str(flt.get("transit_to", "")) == "":
			var sid: String = str(flt.get("system_id", ""))
			if sid != "" and state.systems.has(sid) and str((state.systems[sid] as Dictionary).get("owner", "")) == fid:
				in_friendly_port = true
		if fat >= 65.0:
			delta -= 3.5
		elif fat >= 40.0:
			delta -= 1.5
		elif in_friendly_port and fat <= 15.0:
			delta += 4.0
		if float(ship.get("crew_pct", 100.0)) < 65.0:
			delta -= 3.0
		if float(ship.get("hull_pct", 100.0)) < 50.0:
			delta -= 2.5
	var new_m: float = clampf(float(off.get("morale", DEFAULT_MORALE)) + delta, 0.0, 100.0)
	off["morale"] = new_m
	# Homegrown traitor risk: severely disaffected officer from a cracking bloc can turn traitor
	if str(off.get("loyalty_status", LOYALTY_LOYAL)) == LOYALTY_LOYAL and not has_treecat_bond(off) and str(off.get("character_id", "")) == "":
		if new_m < CRITICAL_MORALE_THRESHOLD and b_crack and state != null:
			var trng := _seeded_rng(state, "traitor:%s:%d" % [str(off.get("id", "")), roundi(float(state.day_float))])
			if trng.randf() < 0.06:
				off["loyalty_status"] = LOYALTY_TRAITOR
				off["loyalty_handler"] = _pick_rival_handler(state, fid, str(off.get("id", "")))
				off["loyalty_exposed"] = false


static func monthly_tick(state) -> void:
	if state == null:
		return
	for f_raw in state.PLAYABLE_FACTIONS:
		var fid: String = str(f_raw)
		if not state.empires.has(fid):
			continue
		var emp: Dictionary = state.empires[fid] as Dictionary
		var bp: Dictionary = emp.get("bupers", {}) as Dictionary
		var pol: Dictionary = emp.get("politics", {}) as Dictionary
		var emp_delta: float = 0.0
		if int(emp.get("debt_months", 0)) > 0:
			emp_delta -= 3.0
		if float(bp.get("war_weariness", 0.0)) >= 0.55:
			emp_delta -= 2.0
		if int(pol.get("statesec_commissar_months", 0)) > 0:
			emp_delta -= 2.5
		# Reserve officers recover gently toward 72% while ashore
		for o_v in (bp.get("officer_pool", []) as Array):
			if typeof(o_v) == TYPE_DICTIONARY:
				var od: Dictionary = o_v as Dictionary
				ensure_officer_fields(state, od, fid, false)
				var cur_m: float = float(od.get("morale", DEFAULT_MORALE))
				if cur_m < 72.0:
					od["morale"] = minf(72.0, cur_m + 3.0)
		# Active fleet officers
		for flt_v in state.fleets.values():
			var flt: Dictionary = flt_v as Dictionary
			if str(flt.get("faction", "")) != fid:
				continue
			var adm: Dictionary = flt.get("admiral", {}) as Dictionary
			var adm_aura: float = 0.0
			if not adm.is_empty() and str(adm.get("casualty", "")) == "":
				_tick_single_officer_monthly(state, fid, adm, {}, flt, emp_delta, 0.0)
				var apers: String = str(adm.get("personality", "")).to_lower()
				if apers == "steady" or apers == "honourable" or apers == "compassionate":
					adm_aura += 1.0
				if has_treecat_bond(adm):
					adm_aura += 1.5
			for sh_v in (flt.get("ships", []) as Array):
				var sh: Dictionary = sh_v as Dictionary
				if bool(sh.get("mothballed", false)):
					continue
				var cap: Dictionary = sh.get("captain", {}) as Dictionary
				var co_aura: float = adm_aura
				if not cap.is_empty() and str(cap.get("casualty", "")) == "":
					var cpers: String = str(cap.get("personality", "")).to_lower()
					if cpers == "steady" or cpers == "honourable":
						co_aura += 1.5
					if has_treecat_bond(cap):
						co_aura += 2.0
				_tick_single_officer_monthly(state, fid, cap, sh, flt, emp_delta, adm_aura)
				var offs: Dictionary = sh.get("officers", {}) as Dictionary
				for rk in offs.keys():
					var od_s: Variant = offs[rk]
					if typeof(od_s) == TYPE_DICTIONARY:
						_tick_single_officer_monthly(state, fid, od_s as Dictionary, sh, flt, emp_delta, co_aura)
	step_intel_leaks_monthly(state)


static func _record_mole_alert(state, fleet_id: String, fleet_name: String, clue_text: String, is_admiral: bool) -> void:
	if state == null or typeof(state.oni) != TYPE_DICTIONARY:
		return
	var o: Dictionary = state.oni as Dictionary
	if not o.has("mole_alerts") or typeof(o["mole_alerts"]) != TYPE_DICTIONARY:
		o["mole_alerts"] = {}
	var alerts: Dictionary = o["mole_alerts"] as Dictionary
	var prev: Dictionary = alerts.get(fleet_id, {}) as Dictionary
	var leak_cnt: int = int(prev.get("leak_count", 0)) + 1
	alerts[fleet_id] = {
		"fleet_id": fleet_id,
		"fleet_name": fleet_name,
		"clue": clue_text,
		"leak_count": leak_cnt,
		"admiral_suspect": is_admiral or bool(prev.get("admiral_suspect", false)),
		"last_day": float(state.day_float),
	}


static func active_mole_alerts(state) -> Array:
	var out: Array = []
	if state == null or typeof(state.oni) != TYPE_DICTIONARY:
		return out
	var alerts: Variant = (state.oni as Dictionary).get("mole_alerts", {})
	if typeof(alerts) != TYPE_DICTIONARY:
		return out
	for fid_raw in (alerts as Dictionary).keys():
		var fid: String = str(fid_raw)
		if state.fleets.has(fid):
			out.append((alerts as Dictionary)[fid])
	return out


static func step_intel_leaks_monthly(state) -> void:
	if state == null:
		return
	var pf: String = str(state.player_faction)
	var ci_lv: int = 0
	if typeof(state.oni) == TYPE_DICTIONARY:
		var caps: Dictionary = (state.oni as Dictionary).get("capabilities", {}) as Dictionary
		ci_lv = int(caps.get("counter_intel", 0))
	var now_d: float = float(state.day_float)
	for fid_raw in state.fleets.keys():
		var fid: String = str(fid_raw)
		var flt: Dictionary = state.fleets[fid] as Dictionary
		var flt_fac: String = str(flt.get("faction", ""))
		var flt_name: String = str(flt.get("name", fid))
		var adm: Dictionary = flt.get("admiral", {}) as Dictionary
		var adm_leaking: bool = false
		var has_treecat_in_flt: bool = (not adm.is_empty() and has_treecat_bond(adm))
		var treecat_officer_name: String = str(adm.get("name", "")) if has_treecat_in_flt else ""

		# 1. Admiral-level spy/traitor leaks the ENTIRE fleet's whereabouts continuously!
		if not adm.is_empty() and str(adm.get("casualty", "")) == "" and is_compromised(adm):
			adm_leaking = true
			var handler: String = str(adm.get("loyalty_handler", "mesa"))
			flt["spotted_until_day"] = maxf(float(flt.get("spotted_until_day", -1.0)), now_d + 35.0)
			flt["sigint_exposed_until"] = maxf(float(flt.get("sigint_exposed_until", -1.0)), now_d + 35.0)
			flt["mole_leaked_to"] = handler
			flt["mole_leak_until_day"] = now_d + 35.0
			flt["admiral_leaking"] = true
			if flt_fac == pf:
				var clue: String = "Flag-level encrypted tight-beam burst traced to %s command net — entire fleet whereabouts exposed! Run ONI Fleet Vetting." % flt_name if ci_lv >= 1 else "ONI COMMS ANOMALY: Unexplained fleet-wide telemetry leak from %s — consider running ONI Fleet Vetting!" % flt_name
				_record_mole_alert(state, fid, flt_name, clue, true)
				state.add_log("ONI COUNTER-INTEL ALERT: %s" % clue, "alert")
		else:
			flt["admiral_leaking"] = false

		# 2. Ship-level CO or bridge officer periodic leaks
		var leaked_ship_name: String = ""
		for sh_v in (flt.get("ships", []) as Array):
			var sh: Dictionary = sh_v as Dictionary
			if bool(sh.get("mothballed", false)):
				continue
			var sh_name: String = str(sh.get("name", "Warship"))
			var cap: Dictionary = sh.get("captain", {}) as Dictionary
			var sh_treecat: String = ""
			if not cap.is_empty() and has_treecat_bond(cap):
				sh_treecat = str(cap.get("name", "Captain"))
				if not has_treecat_in_flt:
					has_treecat_in_flt = true
					treecat_officer_name = sh_treecat
			var ship_officers: Array = []
			if not cap.is_empty():
				ship_officers.append({"off": cap, "chance": 0.45})
			var offs: Dictionary = sh.get("officers", {}) as Dictionary
			for rk in offs.keys():
				var od_v: Variant = offs[rk]
				if typeof(od_v) == TYPE_DICTIONARY and not (od_v as Dictionary).is_empty():
					var od: Dictionary = od_v as Dictionary
					if has_treecat_bond(od) and sh_treecat == "":
						sh_treecat = str(od.get("name", "Officer"))
					ship_officers.append({"off": od, "chance": 0.25})
			for entry_v in ship_officers:
				var entry: Dictionary = entry_v as Dictionary
				var od_c: Dictionary = entry["off"] as Dictionary
				if str(od_c.get("casualty", "")) != "" or not is_compromised(od_c):
					continue
				var lrng := _seeded_rng(state, "leak:%s:%d" % [str(od_c.get("id", "")), roundi(now_d)])
				if float(lrng.randf()) <= float(entry["chance"]):
					var h_ship: String = str(od_c.get("loyalty_handler", "mesa"))
					flt["spotted_until_day"] = maxf(float(flt.get("spotted_until_day", -1.0)), now_d + 18.0)
					if str(flt.get("mole_leaked_to", "")) == "" or float(flt.get("mole_leak_until_day", -1.0)) < now_d:
						flt["mole_leaked_to"] = h_ship
					flt["mole_leak_until_day"] = maxf(float(flt.get("mole_leak_until_day", -1.0)), now_d + 18.0)
					leaked_ship_name = sh_name
					if flt_fac == pf and sh_treecat != "" and float(lrng.randf()) < 0.45:
						var tc_clue: String = "TREECAT WARNING: %s's treecat reacted with unmistakable hostility on %s's bridge (%s) — run ONI Fleet Vetting!" % [sh_treecat, sh_name, flt_name]
						_record_mole_alert(state, fid, flt_name, tc_clue, false)
						state.add_log(tc_clue, "alert")

		if leaked_ship_name != "" and not adm_leaking and flt_fac == pf:
			var ship_clue: String = "Encrypted tight-beam burst traced to %s in %s — run ONI Fleet Vetting." % [leaked_ship_name, flt_name] if ci_lv >= 1 else "ONI COMMS ANOMALY: Suspected position leak detected from %s — consider running ONI Fleet Vetting." % flt_name
			_record_mole_alert(state, fid, flt_name, ship_clue, false)
			state.add_log("ONI COUNTER-INTEL: %s" % ship_clue, "alert")
		elif adm_leaking and flt_fac == pf and has_treecat_in_flt and treecat_officer_name != "":
			state.add_log("TREECAT WARNING: %s's treecat hissed violently during %s's flag staff briefing!" % [treecat_officer_name, flt_name], "alert")


static func fleet_leaked_to_viewer(state, viewer_faction: String, flt: Dictionary) -> bool:
	if state == null or flt.is_empty() or viewer_faction == "":
		return false
	var adm: Dictionary = flt.get("admiral", {}) as Dictionary
	if not adm.is_empty() and str(adm.get("casualty", "")) == "" and is_compromised(adm):
		if str(adm.get("loyalty_handler", "")) == viewer_faction:
			return true
	if str(flt.get("mole_leaked_to", "")) == viewer_faction and float(flt.get("mole_leak_until_day", -1.0)) >= float(state.day_float):
		return true
	return false


static func run_fleet_vetting(state, faction_id: String, force_all: bool = false) -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "exposed_count": 0, "msg": "Unknown empire."}
	var ci_lv: int = 0
	var alerts: Dictionary = {}
	if typeof(state.oni) == TYPE_DICTIONARY:
		var o: Dictionary = state.oni as Dictionary
		ci_lv = int((o.get("capabilities", {}) as Dictionary).get("counter_intel", 0))
		if typeof(o.get("mole_alerts", null)) == TYPE_DICTIONARY:
			alerts = o["mole_alerts"] as Dictionary
	var target_fids: Array = []
	var sweep_all: bool = force_all or ci_lv >= 2
	if sweep_all:
		for fid_raw in state.fleets.keys():
			var flt: Dictionary = state.fleets[fid_raw] as Dictionary
			if str(flt.get("faction", "")) == faction_id:
				target_fids.append(str(fid_raw))
	else:
		# Prioritize alerted fleets first, then lowest-morale fleet
		for afid_raw in alerts.keys():
			var afid: String = str(afid_raw)
			if state.fleets.has(afid) and str((state.fleets[afid] as Dictionary).get("faction", "")) == faction_id:
				target_fids.append(afid)
		if target_fids.is_empty():
			var worst_fid: String = ""
			var worst_m: float = 101.0
			for fid_raw in state.fleets.keys():
				var flt2: Dictionary = state.fleets[fid_raw] as Dictionary
				if str(flt2.get("faction", "")) != faction_id:
					continue
				var fm: float = float(fleet_morale_summary(state, flt2)["morale"])
				if fm < worst_m:
					worst_m = fm
					worst_fid = str(fid_raw)
			if worst_fid != "":
				target_fids.append(worst_fid)

	var found_names: PackedStringArray = PackedStringArray()
	for tfid_raw in target_fids:
		var tfid: String = str(tfid_raw)
		if not state.fleets.has(tfid):
			continue
		var flt: Dictionary = state.fleets[tfid] as Dictionary
		var flt_name: String = str(flt.get("name", tfid))
		var adm: Dictionary = flt.get("admiral", {}) as Dictionary
		if not adm.is_empty() and is_compromised(adm):
			adm["loyalty_exposed"] = true
			found_names.append("RADM %s (%s · %s)" % [str(adm.get("name", "Admiral")), flt_name, exposed_label(adm)])
		for sh_v in (flt.get("ships", []) as Array):
			var sh: Dictionary = sh_v as Dictionary
			var sname: String = str(sh.get("name", "Warship"))
			var cap: Dictionary = sh.get("captain", {}) as Dictionary
			if not cap.is_empty() and is_compromised(cap):
				cap["loyalty_exposed"] = true
				found_names.append("CO %s (%s · %s)" % [str(cap.get("name", "Captain")), sname, exposed_label(cap)])
			var offs: Dictionary = sh.get("officers", {}) as Dictionary
			for rk in offs.keys():
				var od: Dictionary = offs[rk] as Dictionary
				if is_compromised(od):
					od["loyalty_exposed"] = true
					found_names.append("%s %s (%s · %s)" % [str(rk), str(od.get("name", "Officer")), sname, exposed_label(od)])
		alerts.erase(tfid)

	if found_names.is_empty():
		# Mild witch-hunt morale dip on swept clean fleets
		for tfid_raw in target_fids:
			var flt_c: Dictionary = state.fleets.get(str(tfid_raw), {}) as Dictionary
			for sh_v in (flt_c.get("ships", []) as Array):
				var sh_c: Dictionary = sh_v as Dictionary
				var cap_c: Dictionary = sh_c.get("captain", {}) as Dictionary
				if not cap_c.is_empty() and not bool(cap_c.get("acting", false)):
					cap_c["morale"] = clampf(float(cap_c.get("morale", DEFAULT_MORALE)) - 4.0, 0.0, 100.0)
		return {
			"ok": true,
			"exposed_count": 0,
			"msg": "ONI Fleet Vetting swept %d fleet(s) and found no moles or traitors (-4%% fleet morale from intrusive loyalty checks)." % target_fids.size(),
		}
	return {
		"ok": true,
		"exposed_count": found_names.size(),
		"exposed": found_names,
		"msg": "ONI FLEET VETTING EXPOSED %d OPERATIVE(S): %s — arrest & strip command in BuPers!" % [found_names.size(), "; ".join(found_names)],
	}


static func _make_acting_stub(role: String, cur_sys: String) -> Dictionary:
	return {
		"id": "acting_%s_%d" % [role.to_lower(), randi() % 99999],
		"name": "Acting %s" % role,
		"role": role,
		"grade": "POOR",
		"personality": "steady" if role == "CO" else "",
		"character_id": "",
		"rarity": "Acting",
		"perk": "",
		"drawback": "",
		"traits": [],
		"xp": 0,
		"battles": 0,
		"casualty": "",
		"wia_months": 0,
		"hire_cost": 0,
		"salary": 0,
		"acting": true,
		"morale": DEFAULT_MORALE,
		"bloc": "",
		"loyalty_status": LOYALTY_LOYAL,
		"loyalty_handler": "",
		"loyalty_exposed": false,
		"location_sys_id": cur_sys,
	}


static func _fleet_has_any_compromised(flt: Dictionary, handler_filter: String = "") -> bool:
	var adm: Dictionary = flt.get("admiral", {}) as Dictionary
	if not adm.is_empty() and is_compromised(adm):
		if handler_filter == "" or str(adm.get("loyalty_handler", "")) == handler_filter:
			return true
	for sh_v in (flt.get("ships", []) as Array):
		var sh: Dictionary = sh_v as Dictionary
		var cap: Dictionary = sh.get("captain", {}) as Dictionary
		if is_compromised(cap) and (handler_filter == "" or str(cap.get("loyalty_handler", "")) == handler_filter):
			return true
		var offs: Dictionary = sh.get("officers", {}) as Dictionary
		for rk in offs.keys():
			var od: Dictionary = offs[rk] as Dictionary
			if is_compromised(od) and (handler_filter == "" or str(od.get("loyalty_handler", "")) == handler_filter):
				return true
	return false


static func arrest_exposed_officer(state, faction_id: String, officer_id: String) -> Dictionary:
	if state == null or not state.empires.has(faction_id) or officer_id == "":
		return {"ok": false, "msg": "Invalid officer."}
	var arrested: Dictionary = {}
	var arrested_flt: Dictionary = {}
	var where_lbl: String = ""
	for fid_raw in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid_raw] as Dictionary
		if str(flt.get("faction", "")) != faction_id:
			continue
		var adm: Dictionary = flt.get("admiral", {}) as Dictionary
		if not adm.is_empty() and str(adm.get("id", "")) == officer_id:
			if not is_exposed_operative(adm):
				return {"ok": false, "msg": "Officer is not an exposed operative."}
			arrested = adm
			arrested_flt = flt
			where_lbl = str(flt.get("name", "Fleet"))
			flt["admiral"] = {}
			flt["admiral_leaking"] = false
			break
		for sh_v in (flt.get("ships", []) as Array):
			var sh: Dictionary = sh_v as Dictionary
			var cur_sys: String = str(flt.get("system_id", ""))
			var cap: Dictionary = sh.get("captain", {}) as Dictionary
			if not cap.is_empty() and str(cap.get("id", "")) == officer_id:
				if not is_exposed_operative(cap):
					return {"ok": false, "msg": "Officer is not an exposed operative."}
				arrested = cap
				arrested_flt = flt
				where_lbl = str(sh.get("name", "Warship"))
				sh["captain"] = _make_acting_stub("CO", cur_sys)
				break
			var offs: Dictionary = sh.get("officers", {}) as Dictionary
			for rk in offs.keys():
				var od: Dictionary = offs[rk] as Dictionary
				if str(od.get("id", "")) == officer_id:
					if not is_exposed_operative(od):
						return {"ok": false, "msg": "Officer is not an exposed operative."}
					arrested = od
					arrested_flt = flt
					where_lbl = str(sh.get("name", "Warship"))
					offs[rk] = _make_acting_stub(str(rk), cur_sys)
					break
			if not arrested.is_empty():
				break
		if not arrested.is_empty():
			break
	if arrested.is_empty():
		var emp_r: Dictionary = state.empires[faction_id] as Dictionary
		var bp_r: Dictionary = emp_r.get("bupers", {}) as Dictionary
		var pool: Array = bp_r.get("officer_pool", []) as Array
		for i in range(pool.size()):
			var od_p: Dictionary = pool[i] as Dictionary
			if str(od_p.get("id", "")) == officer_id:
				if not is_exposed_operative(od_p):
					return {"ok": false, "msg": "Officer is not an exposed operative."}
				arrested = od_p
				where_lbl = "BuPers Reserve"
				pool.remove_at(i)
				break
	if arrested.is_empty():
		return {"ok": false, "msg": "Exposed operative not found."}
	if not arrested_flt.is_empty():
		var cur_leak_handler: String = str(arrested_flt.get("mole_leaked_to", ""))
		if cur_leak_handler != "" and not _fleet_has_any_compromised(arrested_flt, cur_leak_handler):
			arrested_flt["mole_leaked_to"] = ""
			arrested_flt["mole_leak_until_day"] = -1.0
		var rem_adm: Dictionary = arrested_flt.get("admiral", {}) as Dictionary
		if rem_adm.is_empty() or not is_compromised(rem_adm):
			arrested_flt["admiral_leaking"] = false
	var st_kind: String = str(arrested.get("loyalty_status", ""))
	var bonus_txt: String = ""
	if st_kind == LOYALTY_MESA_SLEEPER and typeof(state.oni) == TYPE_DICTIONARY and (state.oni as Dictionary).has("mesa_shadow"):
		var ms: Dictionary = (state.oni as Dictionary)["mesa_shadow"] as Dictionary
		ms["exposure"] = clampf(float(ms.get("exposure", 0.0)) + 10.0, 0.0, 100.0)
		bonus_txt = " (+10%% Mesan Alignment Exposure from interrogation)"
	else:
		DomesticFactionsType.adjust_bloc(state, faction_id, "admiralty", 2.0)
		bonus_txt = " (+2%% Admiralty Loyalty)"
	var msg: String = "ONI ARREST: Stripped %s (%s) from %s and remanded to naval prison%s." % [
		str(arrested.get("name", "Officer")), exposed_label(arrested), where_lbl, bonus_txt]
	if faction_id == str(state.player_faction):
		state.add_log(msg, "intel")
	return {"ok": true, "arrested": arrested, "msg": msg}


static func run_turn_rival_officer(state, player_faction: String, target_faction: String) -> Dictionary:
	if state == null or target_faction == "" or target_faction == player_faction or not state.empires.has(target_faction):
		return {"ok": false, "msg": "Invalid rival empire."}
	var dc_lv: int = 0
	if typeof(state.oni) == TYPE_DICTIONARY:
		dc_lv = int(((state.oni as Dictionary).get("capabilities", {}) as Dictionary).get("deep_cover", 0))
	var best_target: Dictionary = {}
	var best_score: float = -9999.0
	var best_flt: Dictionary = {}
	var best_ship_name: String = ""
	var best_is_adm: bool = false
	for fid_raw in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid_raw] as Dictionary
		if str(flt.get("faction", "")) != target_faction:
			continue
		var flt_name: String = str(flt.get("name", str(fid_raw)))
		# Deep-Cover Lv 2+ can recruit a rival Fleet Admiral (leaks the entire fleet!)
		var adm: Dictionary = flt.get("admiral", {}) as Dictionary
		if dc_lv >= 2 and not adm.is_empty() and str(adm.get("casualty", "")) == "" and not is_compromised(adm) and not has_treecat_bond(adm):
			ensure_officer_fields(state, adm, target_faction, false)
			var a_sc: float = 130.0 - float(adm.get("morale", DEFAULT_MORALE))
			if a_sc > best_score:
				best_score = a_sc
				best_target = adm
				best_flt = flt
				best_ship_name = flt_name
				best_is_adm = true
		for sh_v in (flt.get("ships", []) as Array):
			var sh: Dictionary = sh_v as Dictionary
			if bool(sh.get("mothballed", false)):
				continue
			var sname: String = str(sh.get("name", "Warship"))
			var cap: Dictionary = sh.get("captain", {}) as Dictionary
			if not cap.is_empty() and not bool(cap.get("acting", false)) and str(cap.get("casualty", "")) == "" and not is_compromised(cap) and not has_treecat_bond(cap):
				ensure_officer_fields(state, cap, target_faction, false)
				var c_sc: float = 110.0 - float(cap.get("morale", DEFAULT_MORALE))
				if c_sc > best_score:
					best_score = c_sc
					best_target = cap
					best_flt = flt
					best_ship_name = sname
					best_is_adm = false
			var offs: Dictionary = sh.get("officers", {}) as Dictionary
			for rk in offs.keys():
				var od: Dictionary = offs[rk] as Dictionary
				if not od.is_empty() and not bool(od.get("acting", false)) and str(od.get("casualty", "")) == "" and not is_compromised(od) and not has_treecat_bond(od):
					ensure_officer_fields(state, od, target_faction, false)
					var o_sc: float = 95.0 - float(od.get("morale", DEFAULT_MORALE))
					if o_sc > best_score:
						best_score = o_sc
						best_target = od
						best_flt = flt
						best_ship_name = sname
						best_is_adm = false
	if best_target.is_empty():
		return {"ok": false, "msg": "No eligible rival naval officers found to recruit in %s." % target_faction.capitalize()}
	plant_covert_status(best_target, LOYALTY_RIVAL_MOLE, player_faction, false)
	var now_d: float = float(state.day_float)
	var dur: float = 35.0 if best_is_adm else 18.0
	best_flt["spotted_until_day"] = maxf(float(best_flt.get("spotted_until_day", -1.0)), now_d + dur)
	best_flt["mole_leaked_to"] = player_faction
	best_flt["mole_leak_until_day"] = now_d + dur
	if best_is_adm:
		best_flt["sigint_exposed_until"] = maxf(float(best_flt.get("sigint_exposed_until", -1.0)), now_d + dur)
		best_flt["admiral_leaking"] = true
	var role_lbl: String = "RADM" if best_is_adm else str(best_target.get("role", "Officer"))
	var scope_note: String = "ENTIRE FLEET whereabouts continuously exposed!" if best_is_adm else "%s's fleet location leaked!" % str(best_flt.get("name", "Enemy Fleet"))
	var msg: String = "ONI ASSET RECRUITED: Turned %s %s aboard %s (%s) — %s" % [
		role_lbl, str(best_target.get("name", "Officer")), best_ship_name, str(best_flt.get("name", "Fleet")), scope_note]
	return {"ok": true, "officer": best_target, "fleet_id": str(best_flt.get("id", "")), "is_admiral": best_is_adm, "msg": msg}


# ---------- Build 393 (Phase 2): Escaped Mutineer Pirate Conversion & Post-Battle Naval Tribunal ----------

const PIRATE_ESCAPE_CHANCE := 0.65


static func _pick_pirate_spawn_system(state, origin_sys_id: String) -> String:
	if state == null:
		return origin_sys_id
	var candidates: Array = []
	for sid_raw in state.systems.keys():
		var sid: String = str(sid_raw)
		var sd: Dictionary = state.systems[sid] as Dictionary
		var owner_f: String = str(sd.get("owner", ""))
		if owner_f == "" or owner_f == "pirates" or owner_f == "silesia" or owner_f == "independent":
			candidates.append(sid)
	if not candidates.is_empty():
		var rng := _seeded_rng(state, "pirate_sys:%s:%d" % [origin_sys_id, roundi(float(state.day_float))])
		return str(candidates[int(rng.randi_range(0, candidates.size() - 1))])
	if origin_sys_id != "" and state.systems.has(origin_sys_id):
		return origin_sys_id
	if not state.systems.is_empty():
		return str(state.systems.keys()[0])
	return ""


static func handle_escaped_mutineer(state, ship: Dictionary, origin_sys_id: String, force_pirate: int = -1) -> Dictionary:
	if state == null or ship.is_empty():
		return {"became_pirate": false, "msg": ""}
	var sname: String = str(ship.get("name", "Warship"))
	var suid: String = str(ship.get("uid", sname))
	var becomes_pirate: bool = false
	if force_pirate == 1:
		becomes_pirate = true
	elif force_pirate == 0:
		becomes_pirate = false
	else:
		var rng := _seeded_rng(state, "mutiny_pirate:%s:%d" % [suid, roundi(float(state.day_float))])
		becomes_pirate = float(rng.randf()) < PIRATE_ESCAPE_CHANCE
	if not becomes_pirate:
		var vanish_msg: String = "MUTINY ESCAPE: %s crossed the hyper-limit and vanished beyond pursuit — struck from the active Naval List." % sname
		state.add_log(vanish_msg, "alert")
		return {"became_pirate": false, "fleet_id": "", "system_id": "", "msg": vanish_msg}
	var spawn_sys: String = _pick_pirate_spawn_system(state, origin_sys_id)
	var pirate_ship: Dictionary = ship.duplicate(true)
	pirate_ship["faction"] = "pirates"
	pirate_ship["mutineer_origin"] = true
	pirate_ship["hull_pct"] = maxf(35.0, float(pirate_ship.get("hull_pct", 65.0)))
	pirate_ship["crew_pct"] = maxf(50.0, float(pirate_ship.get("crew_pct", 70.0)))
	var fid: String = "pirate_mut_%s_%d" % [suid.replace(" ", "_"), roundi(float(state.day_float))]
	while state.fleets.has(fid):
		fid += "_r"
	var sys_name: String = str((state.systems.get(spawn_sys, {}) as Dictionary).get("name", spawn_sys))
	var pirate_flt: Dictionary = {
		"id": fid,
		"name": "Renegade %s" % sname,
		"faction": "pirates",
		"system_id": spawn_sys,
		"ships": [pirate_ship],
		"is_pirate": true,
		"mutineer_origin": true,
		"orders": "raid",
		"transit_to": "",
		"transit_days": 0.0,
		"transit_total": 0.0,
		"spotted_until_day": float(state.day_float) + 60.0,
	}
	state.fleets[fid] = pirate_flt
	var msg: String = "RENEGADE PIRATE: Escaped mutinous warship %s turned pirate and was last sighted raiding near %s!" % [sname, sys_name]
	state.add_log(msg, "alert")
	return {"became_pirate": true, "fleet_id": fid, "system_id": spawn_sys, "msg": msg}


static func pending_mutiny_cases(state) -> Array:
	if state == null or typeof(state.oni) != TYPE_DICTIONARY:
		return []
	var raw: Variant = (state.oni as Dictionary).get("mutiny_cases", [])
	if typeof(raw) != TYPE_ARRAY:
		return []
	return raw as Array


static func record_mutiny_case(state, faction_id: String, fleet_id: String, ship: Dictionary, mutiny_state: String) -> Dictionary:
	if state == null or ship.is_empty():
		return {}
	if typeof(state.oni) != TYPE_DICTIONARY:
		state.oni = {}
	var o: Dictionary = state.oni as Dictionary
	if not o.has("mutiny_cases") or typeof(o["mutiny_cases"]) != TYPE_ARRAY:
		o["mutiny_cases"] = []
	var cases: Array = o["mutiny_cases"] as Array
	var suid: String = str(ship.get("uid", ship.get("id", "")))
	for existing_v in cases:
		if typeof(existing_v) == TYPE_DICTIONARY and str((existing_v as Dictionary).get("ship_uid", "")) == suid:
			return existing_v as Dictionary
	var sname: String = str(ship.get("name", "Warship"))
	var culprits: Array = []
	var culprit_names: PackedStringArray = PackedStringArray()
	var has_spy: bool = false
	var has_traitor: bool = false
	var handler_fac: String = ""
	var primary_bloc: String = ""
	var check_offs: Array = []
	var cap: Dictionary = ship.get("captain", {}) as Dictionary
	if not cap.is_empty() and not bool(cap.get("acting", false)):
		check_offs.append({"role": "CO", "off": cap})
	var offs: Dictionary = ship.get("officers", {}) as Dictionary
	for rk in offs.keys():
		var od_v: Variant = offs[rk]
		if typeof(od_v) == TYPE_DICTIONARY and not (od_v as Dictionary).is_empty() and not bool((od_v as Dictionary).get("acting", false)):
			check_offs.append({"role": str(rk), "off": od_v as Dictionary})
	for item_v in check_offs:
		var item: Dictionary = item_v as Dictionary
		var od: Dictionary = item["off"] as Dictionary
		var st_l: String = str(od.get("loyalty_status", LOYALTY_LOYAL))
		if st_l == LOYALTY_RIVAL_MOLE or st_l == LOYALTY_MESA_SLEEPER:
			has_spy = true
			od["loyalty_exposed"] = true
			if handler_fac == "":
				handler_fac = str(od.get("loyalty_handler", "mesa"))
			culprits.append({"id": str(od.get("id", "")), "name": str(od.get("name", "Officer")), "role": str(item["role"]), "status": st_l, "bloc": officer_bloc(od)})
			culprit_names.append("%s %s" % [str(item["role"]), str(od.get("name", "Officer"))])
		elif st_l == LOYALTY_TRAITOR:
			has_traitor = true
			od["loyalty_exposed"] = true
			if handler_fac == "":
				handler_fac = str(od.get("loyalty_handler", ""))
			if primary_bloc == "":
				primary_bloc = officer_bloc(od)
			culprits.append({"id": str(od.get("id", "")), "name": str(od.get("name", "Officer")), "role": str(item["role"]), "status": st_l, "bloc": officer_bloc(od)})
			culprit_names.append("%s %s" % [str(item["role"]), str(od.get("name", "Officer"))])
	# For simple mutiny with no spies/traitors, identify the lowest-morale ringleader(s)
	if culprits.is_empty():
		var worst_off: Dictionary = {}
		var worst_role: String = "CO"
		var worst_m: float = 101.0
		for item_v in check_offs:
			var item: Dictionary = item_v as Dictionary
			var od: Dictionary = item["off"] as Dictionary
			var om: float = float(od.get("morale", DEFAULT_MORALE))
			if om < worst_m:
				worst_m = om
				worst_off = od
				worst_role = str(item["role"])
		if not worst_off.is_empty():
			primary_bloc = officer_bloc(worst_off)
			culprits.append({"id": str(worst_off.get("id", "")), "name": str(worst_off.get("name", "Officer")), "role": worst_role, "status": "mutineer", "bloc": primary_bloc})
			culprit_names.append("%s %s" % [worst_role, str(worst_off.get("name", "Officer"))])
	var case_kind: String = "spy" if has_spy else ("traitor" if (has_traitor or mutiny_state in ["bridge_fight", "defected", "retaken"]) else "simple_mutiny")
	var cid: String = "trib_%s_%d" % [suid.replace(" ", "_"), roundi(float(state.day_float))]
	var cdict: Dictionary = {
		"id": cid,
		"faction": faction_id,
		"fleet_id": fleet_id,
		"ship_uid": suid,
		"ship_name": sname,
		"mutiny_state": mutiny_state,
		"kind": case_kind,
		"handler": handler_fac,
		"bloc": primary_bloc,
		"culprits": culprits,
		"culprit_names": ", ".join(culprit_names) if not culprit_names.is_empty() else "Bridge Ringleaders",
		"day": float(state.day_float),
	}
	cases.append(cdict)
	var kind_lbl: String = "Enemy Spy Ring" if case_kind == "spy" else ("High Treason / Takeover" if case_kind == "traitor" else "Shipboard Mutiny")
	state.add_log("NAVAL TRIBUNAL PENDING (%s): %s aboard %s — convene ruling in BuPers." % [kind_lbl, str(cdict["culprit_names"]), sname], "alert")
	return cdict


static func _strip_case_culprits(state, faction_id: String, case_d: Dictionary) -> void:
	var culprit_ids: Array = []
	for cv in (case_d.get("culprits", []) as Array):
		if typeof(cv) == TYPE_DICTIONARY:
			var oid: String = str((cv as Dictionary).get("id", ""))
			if oid != "":
				culprit_ids.append(oid)
	if culprit_ids.is_empty():
		return
	for flt_v in state.fleets.values():
		var flt: Dictionary = flt_v as Dictionary
		if str(flt.get("faction", "")) != faction_id:
			continue
		var cur_sys: String = str(flt.get("system_id", ""))
		for sh_v in (flt.get("ships", []) as Array):
			var sh: Dictionary = sh_v as Dictionary
			var cap: Dictionary = sh.get("captain", {}) as Dictionary
			if not cap.is_empty() and str(cap.get("id", "")) in culprit_ids:
				sh["captain"] = _make_acting_stub("CO", cur_sys)
			var offs: Dictionary = sh.get("officers", {}) as Dictionary
			for rk in offs.keys():
				var od: Dictionary = offs[rk] as Dictionary
				if str(od.get("id", "")) in culprit_ids:
					offs[rk] = _make_acting_stub(str(rk), cur_sys)


static func _adjust_fleet_officers_morale(state, faction_id: String, fleet_id: String, delta: float) -> void:
	if state == null or not state.fleets.has(fleet_id):
		return
	var flt: Dictionary = state.fleets[fleet_id] as Dictionary
	if str(flt.get("faction", "")) != faction_id:
		return
	for sh_v in (flt.get("ships", []) as Array):
		var sh: Dictionary = sh_v as Dictionary
		var cap: Dictionary = sh.get("captain", {}) as Dictionary
		if not cap.is_empty() and not bool(cap.get("acting", false)):
			cap["morale"] = clampf(float(cap.get("morale", DEFAULT_MORALE)) + delta, 0.0, 100.0)
		var offs: Dictionary = sh.get("officers", {}) as Dictionary
		for rk in offs.keys():
			var od: Dictionary = offs[rk] as Dictionary
			if not od.is_empty() and not bool(od.get("acting", false)):
				od["morale"] = clampf(float(od.get("morale", DEFAULT_MORALE)) + delta, 0.0, 100.0)


static func resolve_mutiny_case(state, faction_id: String, case_id: String, ruling: String) -> Dictionary:
	if state == null or typeof(state.oni) != TYPE_DICTIONARY:
		return {"ok": false, "msg": "No tribunal state."}
	var cases: Array = pending_mutiny_cases(state)
	var idx: int = -1
	var case_d: Dictionary = {}
	for i in range(cases.size()):
		if typeof(cases[i]) == TYPE_DICTIONARY and str((cases[i] as Dictionary).get("id", "")) == case_id:
			idx = i
			case_d = cases[i] as Dictionary
			break
	if idx < 0:
		return {"ok": false, "msg": "Tribunal case not found."}
	var sname: String = str(case_d.get("ship_name", "Warship"))
	var cnames: String = str(case_d.get("culprit_names", "Officers"))
	var flt_id: String = str(case_d.get("fleet_id", ""))
	var bloc_id: String = str(case_d.get("bloc", ""))
	var handler_f: String = str(case_d.get("handler", ""))
	var msg: String = ""
	match ruling:
		"court_martial":
			_strip_case_culprits(state, faction_id, case_d)
			_adjust_fleet_officers_morale(state, faction_id, flt_id, 6.0)
			DomesticFactionsType.adjust_bloc(state, faction_id, "admiralty", 3.0)
			DomesticFactionsType.adjust_bloc(state, faction_id, "public", -4.0)
			if bloc_id != "" and bloc_id != "admiralty" and bloc_id != "public":
				DomesticFactionsType.adjust_bloc(state, faction_id, bloc_id, -4.0)
			msg = "COURT-MARTIAL (%s): %s cashiered & imprisoned (+6%% fleet morale, +3%% Admiralty, -4%% Public)." % [sname, cnames]
		"clemency":
			_adjust_fleet_officers_morale(state, faction_id, flt_id, 8.0)
			DomesticFactionsType.adjust_bloc(state, faction_id, "public", 6.0)
			DomesticFactionsType.adjust_bloc(state, faction_id, "admiralty", -4.0)
			if bloc_id != "" and bloc_id != "admiralty" and bloc_id != "public":
				DomesticFactionsType.adjust_bloc(state, faction_id, bloc_id, 5.0)
			msg = "CLEMENCY & REASSIGN (%s): %s spared dismissal (+8%% fleet morale, +6%% Public, -4%% Admiralty)." % [sname, cnames]
		"execute":
			_strip_case_culprits(state, faction_id, case_d)
			_adjust_fleet_officers_morale(state, faction_id, flt_id, 6.0)
			DomesticFactionsType.adjust_bloc(state, faction_id, "admiralty", 8.0)
			DomesticFactionsType.adjust_bloc(state, faction_id, "public", -6.0)
			if bloc_id != "" and bloc_id != "admiralty" and bloc_id != "public":
				DomesticFactionsType.adjust_bloc(state, faction_id, bloc_id, -5.0)
			msg = "EXECUTED FOR HIGH TREASON (%s): %s shot by firing squad (+8%% Admiralty, +6%% fleet morale, -6%% Public)." % [sname, cnames]
		"imprison":
			_strip_case_culprits(state, faction_id, case_d)
			DomesticFactionsType.adjust_bloc(state, faction_id, "public", 4.0)
			DomesticFactionsType.adjust_bloc(state, faction_id, "admiralty", 2.0)
			var oni_d: Dictionary = state.oni as Dictionary
			oni_d["intel_points"] = int(oni_d.get("intel_points", 0)) + 15
			if oni_d.has("mesa_shadow"):
				var ms: Dictionary = oni_d["mesa_shadow"] as Dictionary
				ms["exposure"] = clampf(float(ms.get("exposure", 0.0)) + 5.0, 0.0, 100.0)
			msg = "IMPRISONED FOR LIFE (%s): %s remanded to naval prison (+4%% Public, +2%% Admiralty, +15 ONI Intel)." % [sname, cnames]
		"imprison_interrogate":
			_strip_case_culprits(state, faction_id, case_d)
			DomesticFactionsType.adjust_bloc(state, faction_id, "admiralty", 3.0)
			var oni_d2: Dictionary = state.oni as Dictionary
			oni_d2["intel_points"] = int(oni_d2.get("intel_points", 0)) + 25
			var extra_s: String = "+25 ONI Intel"
			if handler_f == "mesa" and oni_d2.has("mesa_shadow"):
				var ms2: Dictionary = oni_d2["mesa_shadow"] as Dictionary
				ms2["exposure"] = clampf(float(ms2.get("exposure", 0.0)) + 12.0, 0.0, 100.0)
				extra_s += ", +12%% Mesan Exposure"
			elif handler_f != "":
				for hflt_v in state.fleets.values():
					var hflt: Dictionary = hflt_v as Dictionary
					if str(hflt.get("faction", "")) == handler_f:
						hflt["spotted_until_day"] = maxf(float(hflt.get("spotted_until_day", -1.0)), float(state.day_float) + 25.0)
				extra_s += ", %s fleets revealed 25d" % handler_f.capitalize()
			msg = "SPY IMPRISONED & INTERROGATED (%s): %s broken by ONI (%s, +3%% Admiralty)." % [sname, cnames, extra_s]
		"exchange":
			_strip_case_culprits(state, faction_id, case_d)
			DomesticFactionsType.adjust_bloc(state, faction_id, "public", 5.0)
			DomesticFactionsType.adjust_bloc(state, faction_id, "admiralty", -4.0)
			if state.empires.has(faction_id):
				var emp: Dictionary = state.empires[faction_id] as Dictionary
				emp["treasury"] = float(emp.get("treasury", 0.0)) + 120.0
			msg = "DIPLOMATIC SPY EXCHANGE (%s): %s traded for POWs & reparations (+120 Cr, +5%% Public, -4%% Admiralty)." % [sname, cnames]
		_:
			return {"ok": false, "msg": "Unknown tribunal ruling: %s" % ruling}
	cases.remove_at(idx)
	state.add_log("NAVAL TRIBUNAL: %s" % msg, "intel")
	return {"ok": true, "ruling": ruling, "msg": msg}
