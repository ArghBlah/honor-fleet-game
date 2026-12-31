extends RefCounted

# Build 380: Gravitic Monopole Harvesting System.
# Spawns 6 finite Gravitic Monopole deposits in far-flung unclaimed/neutral frontier
# systems (furthest from major empire capitals) to create natural strategic friction.
#
# Rules:
# - Only ONE fleet can harvest a deposit at a time (single-fleet exclusivity).
# - Harvesting requires 60.0 continuous days stationed in-system.
# - If the claiming fleet leaves the system, is destroyed, or is driven off in a
#   skirmish, progress HARD-RESETS to 0.0 (returning later starts from zero).
# - Completing a deposit grants an immediate windfall (+180 Cr, +75 Spares, +80 Missiles).
# - Tiered empire bonuses:
#     Tier 0 (0-1 collected, X=1): No extra tier bonus (windfall only).
#     Tier I (2-3 collected, Y=2-3): +8% Navy/Merchant bloc burst + passive +5% Econ, +6% Missiles, +6% Research.
#     Tier II (4+ collected, Z=4+): +14% Navy/Reformers/Crown burst + passive +12% Econ, +15% Missiles, +15% Research, +8% Combat.

const DomesticFactionsType = preload("res://scripts/strategic/domestic_factions.gd")
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const MinorPolitiesType = preload("res://scripts/strategic/minor_polities.gd")

const DEPOSIT_COUNT := 6
const HARVEST_DAYS := 60.0
const DEPOSIT_REWARD_CR := 180.0
const DEPOSIT_REWARD_SPARES := 75
const DEPOSIT_REWARD_MISSILES := 80

const DISCOVERY_MIN_DAY := 90.0
const DISCOVERY_MAX_DAY := 420.0

const TIER_1_THRESHOLD := 2
const TIER_2_THRESHOLD := 4

const MAJOR_CAPITALS := ["manticore", "haven", "new_berlin", "sol"]


static func ensure_monopoles(state) -> Dictionary:
	if state == null:
		return {}
	if typeof(state.monopoles) != TYPE_DICTIONARY:
		state.monopoles = {}
	var mp: Dictionary = state.monopoles
	if not mp.has("discovered"):
		mp["discovered"] = false
	if not mp.has("trigger_day"):
		var roll_d: float = state.rng.randf_range(DISCOVERY_MIN_DAY, DISCOVERY_MAX_DAY) if state.rng != null else 180.0
		mp["trigger_day"] = roll_d
	if not mp.has("discovered_day"):
		mp["discovered_day"] = -1.0
	if typeof(mp.get("pending_announcement", null)) != TYPE_DICTIONARY:
		mp["pending_announcement"] = {}
	if typeof(mp.get("deposits", null)) != TYPE_DICTIONARY:
		mp["deposits"] = {}
	if typeof(mp.get("collected_by_faction", null)) != TYPE_DICTIONARY:
		mp["collected_by_faction"] = {}
	if typeof(mp.get("tier_reached_by_faction", null)) != TYPE_DICTIONARY:
		mp["tier_reached_by_faction"] = {}
	return mp


static func init_monopoles(state) -> void:
	if state == null:
		return
	var roll_d: float = state.rng.randf_range(DISCOVERY_MIN_DAY, DISCOVERY_MAX_DAY) if state.rng != null else 180.0
	state.monopoles = {
		"discovered": false,
		"trigger_day": roll_d,
		"discovered_day": -1.0,
		"pending_announcement": {},
		"deposits": {},
		"collected_by_faction": {},
		"tier_reached_by_faction": {},
	}


static func is_discovered(state) -> bool:
	if state == null:
		return false
	return bool(ensure_monopoles(state).get("discovered", false))


static func has_pending_announcement(state) -> bool:
	if state == null:
		return false
	var ann = ensure_monopoles(state).get("pending_announcement", {})
	return typeof(ann) == TYPE_DICTIONARY and not (ann as Dictionary).is_empty()


static func consume_pending_announcement(state) -> Dictionary:
	if state == null:
		return {}
	var mp: Dictionary = ensure_monopoles(state)
	var ann: Dictionary = (mp.get("pending_announcement", {}) as Dictionary).duplicate(true) if typeof(mp.get("pending_announcement", null)) == TYPE_DICTIONARY else {}
	mp["pending_announcement"] = {}
	return ann


static func trigger_discovery(state) -> bool:
	if state == null or state.systems.is_empty():
		return false
	var mp: Dictionary = ensure_monopoles(state)
	if bool(mp.get("discovered", false)):
		return false
	var cap_positions: Array = []
	for cid in MAJOR_CAPITALS:
		if state.systems.has(cid):
			var cs: Dictionary = state.systems[cid]
			cap_positions.append(Vector2(cs.get("pos", Vector2.ZERO)))
	if cap_positions.is_empty():
		for sid_k in state.systems.keys():
			var sd: Dictionary = state.systems[sid_k]
			if str(sd.get("owner", "")) != "" and str(sd.get("owner", "")) != "neutral":
				cap_positions.append(Vector2(sd.get("pos", Vector2.ZERO)))

	var unclaimed: Array = []
	var neutral_fallback: Array = []
	for sid_k in state.systems.keys():
		var sid: String = str(sid_k)
		var sys: Dictionary = state.systems[sid]
		var own_s: String = str(sys.get("owner", ""))
		if own_s != "" and own_s != "neutral":
			continue
		var spos: Vector2 = Vector2(sys.get("pos", Vector2.ZERO))
		var min_d: float = 999999.0
		for cp in cap_positions:
			min_d = minf(min_d, spos.distance_to(cp as Vector2))
		var jitter: float = state.rng.randf_range(0.0, 45.0) if state.rng != null else 0.0
		var rec: Dictionary = {"sid": sid, "name": str(sys.get("name", sid)), "dist": min_d + jitter}
		if own_s == "" and not MinorPolitiesType.is_minor_polity(sid):
			unclaimed.append(rec)
		else:
			neutral_fallback.append(rec)

	unclaimed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dist"]) > float(b["dist"]))
	neutral_fallback.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dist"]) > float(b["dist"]))
	var pool: Array = []
	for u in unclaimed:
		pool.append(u)
	for nf in neutral_fallback:
		pool.append(nf)

	var deposits: Dictionary = {}
	var sys_names: PackedStringArray = PackedStringArray()
	var first_sid: String = ""
	var count_n: int = mini(DEPOSIT_COUNT, pool.size())
	for i in range(count_n):
		var item: Dictionary = pool[i] as Dictionary
		var d_sid: String = str(item["sid"])
		var d_name: String = str(item["name"])
		if first_sid == "":
			first_sid = d_sid
		sys_names.append(d_name)
		deposits[d_sid] = {
			"system_id": d_sid,
			"system_name": d_name,
			"depleted": false,
			"claimed_by": "",
			"claiming_fleet_id": "",
			"claiming_faction": "",
			"progress_days": 0.0,
		}
	mp["deposits"] = deposits
	mp["discovered"] = true
	mp["discovered_day"] = float(state.day_float)
	var list_str: String = ", ".join(sys_names)
	var body_txt: String = "Deep-space gravitic arrays have detected %d finite primordial Gravitic Monopole seams exposed along the outer frontier: %s. Station a fleet for %d continuous days to harvest (departing resets progress to 0). Expect peacetime Gunboat Diplomacy over these seams — secure 2+ seams for Tier I and 4+ for Tier II empire-wide bonuses!" % [
		count_n, list_str, int(HARVEST_DAYS)]
	mp["pending_announcement"] = {
		"headline": "GALACTIC DISCOVERY · GRAVITIC MONOPOLE SEAMS",
		"body": body_txt,
		"first_system_id": first_sid,
		"systems": Array(sys_names),
	}
	state.add_log("GALACTIC DISCOVERY: %d finite Gravitic Monopole seams detected on the frontier (%s)! Station a fleet %dd continuously to harvest." % [
		count_n, list_str, int(HARVEST_DAYS)], "alert")
	return true


static func get_deposit(state, sys_id: String) -> Dictionary:
	if state == null or sys_id == "":
		return {}
	var mp: Dictionary = ensure_monopoles(state)
	var deps: Dictionary = mp.get("deposits", {})
	if deps.has(sys_id) and typeof(deps[sys_id]) == TYPE_DICTIONARY:
		return deps[sys_id] as Dictionary
	return {}


static func has_active_deposit(state, sys_id: String) -> bool:
	var dep: Dictionary = get_deposit(state, sys_id)
	return (not dep.is_empty()) and not bool(dep.get("depleted", false))


static func collected_count(state, faction_id: String) -> int:
	if state == null or faction_id == "":
		return 0
	var mp: Dictionary = ensure_monopoles(state)
	var cdict: Dictionary = mp.get("collected_by_faction", {})
	return int(cdict.get(faction_id, 0))


static func tier_for_count(cnt: int) -> int:
	if cnt >= TIER_2_THRESHOLD:
		return 2
	if cnt >= TIER_1_THRESHOLD:
		return 1
	return 0


static func tier_bonuses(state, faction_id: String) -> Dictionary:
	var cnt: int = collected_count(state, faction_id)
	var tier: int = tier_for_count(cnt)
	if tier == 2:
		return {
			"tier": 2,
			"count": cnt,
			"next_tier_need": 0,
			"label": "Tier II — Monopole Hegemony",
			"econ_mult": 1.12,
			"msl_mult": 1.15,
			"research_mult": 1.15,
			"combat_mult": 1.08,
		}
	if tier == 1:
		return {
			"tier": 1,
			"count": cnt,
			"next_tier_need": TIER_2_THRESHOLD - cnt,
			"label": "Tier I — Monopole Reserve",
			"econ_mult": 1.05,
			"msl_mult": 1.06,
			"research_mult": 1.06,
			"combat_mult": 1.0,
		}
	return {
		"tier": 0,
		"count": cnt,
		"next_tier_need": TIER_1_THRESHOLD - cnt,
		"label": "Tier 0 — No Empire Bonus",
		"econ_mult": 1.0,
		"msl_mult": 1.0,
		"research_mult": 1.0,
		"combat_mult": 1.0,
	}


static func reset_deposit_progress(state, sys_id: String, reason: String = "") -> void:
	var dep: Dictionary = get_deposit(state, sys_id)
	if dep.is_empty() or bool(dep.get("depleted", false)):
		return
	var prev_fac: String = str(dep.get("claiming_faction", ""))
	var prev_prog: float = float(dep.get("progress_days", 0.0))
	dep["claiming_fleet_id"] = ""
	dep["claiming_faction"] = ""
	dep["progress_days"] = 0.0
	if prev_fac != "" and prev_prog > 0.5 and state != null:
		if prev_fac == str(state.player_faction):
			var r_s: String = (" (%s)" % reason) if reason != "" else ""
			state.add_log("MONOPOLE HARVEST INTERRUPTED in %s%s — progress reset to 0/%dd." % [
				str(dep.get("system_name", sys_id)), r_s, int(HARVEST_DAYS)], "alert")


static func _is_fleet_valid_claimer(state, fid: String, sys_id: String) -> bool:
	if fid == "" or state == null or not state.fleets.has(fid):
		return false
	var flt: Dictionary = state.fleets[fid]
	if (flt.get("ships", []) as Array).is_empty():
		return false
	if str(flt.get("transit_to", "")) != "":
		return false
	if str(flt.get("system_id", "")) != sys_id:
		return false
	var fac: String = str(flt.get("faction", ""))
	if fac == "" or fac == "pirates" or fac == "neutral":
		return false
	return true


static func _pick_new_claimer(state, sys_id: String) -> Dictionary:
	var best_flt: Dictionary = {}
	var best_pow: float = -1.0
	for fid_k in state.fleets.keys():
		var fid: String = str(fid_k)
		if not _is_fleet_valid_claimer(state, fid, sys_id):
			continue
		var flt: Dictionary = state.fleets[fid]
		var pw: float = state.fleet_power(flt)
		if pw > best_pow:
			best_pow = pw
			best_flt = flt
	return best_flt


static func _complete_harvest(state, dep: Dictionary, fac: String) -> void:
	dep["depleted"] = true
	dep["claimed_by"] = fac
	dep["claiming_fleet_id"] = ""
	dep["claiming_faction"] = ""
	dep["progress_days"] = HARVEST_DAYS

	var emp: Dictionary = state.empires.get(fac, {})
	if not emp.is_empty():
		emp["treasury"] = float(emp.get("treasury", 0.0)) + DEPOSIT_REWARD_CR
		emp["spares"] = int(emp.get("spares", 0)) + DEPOSIT_REWARD_SPARES
		BuLogType.add_empire_missiles(emp, "standard", DEPOSIT_REWARD_MISSILES)

	var mp: Dictionary = ensure_monopoles(state)
	var cdict: Dictionary = mp["collected_by_faction"]
	var tdict: Dictionary = mp["tier_reached_by_faction"]
	var new_cnt: int = int(cdict.get(fac, 0)) + 1
	cdict[fac] = new_cnt
	var new_tier: int = tier_for_count(new_cnt)
	var prev_tier: int = int(tdict.get(fac, 0))
	var tier_note: String = ""
	if new_tier > prev_tier:
		tdict[fac] = new_tier
		if new_tier == 1:
			DomesticFactionsType.adjust_bloc(state, fac, "admiralty", 8.0)
			DomesticFactionsType.adjust_bloc(state, fac, "merchants", 8.0)
			tier_note = " UNLOCKED TIER I (+8% Admiralty/Merchants, +5% Econ, +6% Missiles, +6% Research)!"
		elif new_tier == 2:
			DomesticFactionsType.adjust_bloc(state, fac, "admiralty", 14.0)
			DomesticFactionsType.nudge_bloc_lean(state, fac, "admiralty", 21.0)
			DomesticFactionsType.adjust_bloc(state, fac, "admiralty", 7.0)
			DomesticFactionsType.adjust_bloc(state, fac, "nobility", 14.0)
			tier_note = " UNLOCKED TIER II (+14% Blocs, +12% Econ, +15% Missiles, +15% Research, +8% Combat)!"

	var fac_name: String = str((state.FACTION_DEFS.get(fac, {}) as Dictionary).get("name", fac.capitalize()))
	state.add_log("GRAVITIC MONOPOLE HARVESTED in %s by %s! (+%.0f Cr, +%d Spares, +%d Missiles | Total: %d).%s" % [
		str(dep.get("system_name", "")), fac_name, DEPOSIT_REWARD_CR, DEPOSIT_REWARD_SPARES, DEPOSIT_REWARD_MISSILES, new_cnt, tier_note],
		"politics" if fac == str(state.player_faction) else "intel")


static func step_days(state, dt_days: float) -> void:
	if state == null or dt_days <= 0.0:
		return
	var mp: Dictionary = ensure_monopoles(state)
	if not bool(mp.get("discovered", false)):
		if float(state.day_float) >= float(mp.get("trigger_day", DISCOVERY_MIN_DAY)):
			trigger_discovery(state)
		return
	var deps: Dictionary = mp.get("deposits", {})
	for sid_k in deps.keys():
		var sid: String = str(sid_k)
		var dep: Dictionary = deps[sid]
		if bool(dep.get("depleted", false)):
			continue
		var cfid: String = str(dep.get("claiming_fleet_id", ""))
		if cfid != "":
			if not _is_fleet_valid_claimer(state, cfid, sid):
				reset_deposit_progress(state, sid, "fleet departed system")
				cfid = ""
		if cfid == "":
			var pick: Dictionary = _pick_new_claimer(state, sid)
			if not pick.is_empty():
				dep["claiming_fleet_id"] = str(pick["id"])
				dep["claiming_faction"] = str(pick["faction"])
				dep["progress_days"] = 0.0
				cfid = str(pick["id"])
				if str(pick["faction"]) == str(state.player_faction):
					state.add_log("MONOPOLE HARVEST STARTED: %s is extracting Gravitic Monopoles in %s (%dd continuous stationing required)." % [
						str(pick.get("name", "Task Force")), str(dep.get("system_name", sid)), int(HARVEST_DAYS)], "intel")
		if cfid != "":
			dep["progress_days"] = float(dep.get("progress_days", 0.0)) + dt_days
			if float(dep["progress_days"]) >= HARVEST_DAYS:
				_complete_harvest(state, dep, str(dep.get("claiming_faction", "")))
