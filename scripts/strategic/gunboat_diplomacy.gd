extends RefCounted

# Build 380: Peacetime Gunboat Diplomacy & Minor Skirmishes.
# Active in:
#   1) All unclaimed / neutral frontier systems (owner == "" or "neutral"), AND
#   2) All 6 Minor Polity systems (grayson, erewhon, zanzibar, alizon, trevors_star, torch).
#
# Mechanics:
# - Fleets can initiate a minor peacetime skirmish without declaring full war.
# - Skirmishes fight under Drive-Off ROE: the goal is to damage and scare off the
#   rival fleet (~25-30% damage disengage) rather than annihilate it.
# - Initiating a skirmish substantially raises BOTH empires' inclination toward war
#   (diplomatic relation drop + bilateral grievance spike).
# - If ships are destroyed during a skirmish, the damaged empire's war inclination
#   spikes commensurate with the hull class killed (DD/FF -> SD/CLAC).
# - AI can trigger low-chance gunboat incidents in Minor Polity or frontier systems
#   driven either by AI government/Admiralty hostility OR a rogue CO/officer with
#   a reckless/aggressive personality ("glory" Glory-seeker / "hardline" Hard-liner).

const DiplomacySystemType = preload("res://scripts/strategic/diplomacy_system.gd")
const MinorPolitiesType = preload("res://scripts/strategic/minor_polities.gd")
const MonopoleSystemType = preload("res://scripts/strategic/monopole_system.gd")
const SolarianCrisisType = preload("res://scripts/strategic/solarian_crisis.gd")

const SKIRMISH_INIT_REL_PENALTY := -14
const SKIRMISH_INIT_GRIEVANCE := 18.0
const SKIRMISH_COOLDOWN_DAYS := 30.0

const HULL_CLASS_WAR_WEIGHT := {
	"LAC": 4.0,
	"PT": 4.0,
	"CT": 8.0,
	"FF": 10.0,
	"DD": 10.0,
	"CL": 18.0,
	"CA": 20.0,
	"BC": 28.0,
	"BCP": 30.0,
	"BB": 40.0,
	"DN": 44.0,
	"SD": 55.0,
	"SDP": 55.0,
	"CLAC": 55.0,
}

const ROGUE_PERSONALITIES := ["glory", "hardline"]


static func is_gunboat_zone(state, sys_id: String) -> bool:
	if state == null or sys_id == "" or not state.systems.has(sys_id):
		return false
	if MinorPolitiesType.is_minor_polity(sys_id):
		return true
	var sys: Dictionary = state.systems[sys_id]
	var own_s: String = str(sys.get("owner", ""))
	return own_s == "" or own_s == "neutral"


static func hull_class_war_weight(hull_class: String) -> float:
	var k: String = hull_class.strip_edges().to_upper()
	return float(HULL_CLASS_WAR_WEIGHT.get(k, 14.0))


static func find_rogue_officer(flt: Dictionary) -> Dictionary:
	if flt.is_empty():
		return {}
	var adm_v = flt.get("admiral", {})
	if typeof(adm_v) == TYPE_DICTIONARY and not (adm_v as Dictionary).is_empty():
		var adm: Dictionary = adm_v
		var pers_a: String = str(adm.get("personality", "")).to_lower()
		if ROGUE_PERSONALITIES.has(pers_a):
			return {
				"found": true,
				"name": str(adm.get("name", "Flag Officer")),
				"role": "ADM",
				"personality": pers_a,
				"trait_label": "Glory-seeker" if pers_a == "glory" else "Hard-liner",
				"ship_name": str(flt.get("name", "Task Force")),
			}
	for sh_v in (flt.get("ships", []) as Array):
		if typeof(sh_v) != TYPE_DICTIONARY:
			continue
		var sh: Dictionary = sh_v
		var cap_v = sh.get("captain", {})
		if typeof(cap_v) != TYPE_DICTIONARY or (cap_v as Dictionary).is_empty():
			continue
		var cap: Dictionary = cap_v
		var pers_c: String = str(cap.get("personality", "")).to_lower()
		if ROGUE_PERSONALITIES.has(pers_c):
			return {
				"found": true,
				"name": str(cap.get("name", "Captain")),
				"role": "CO",
				"personality": pers_c,
				"trait_label": "Glory-seeker" if pers_c == "glory" else "Hard-liner",
				"ship_name": str(sh.get("name", "Warship")),
			}
	return {}


static func stationed_factions_in_system(state, sys_id: String) -> Dictionary:
	var by_fac: Dictionary = {}
	if state == null or sys_id == "":
		return by_fac
	for fid_k in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid_k]
		if str(flt.get("transit_to", "")) != "":
			continue
		if str(flt.get("system_id", "")) != sys_id:
			continue
		if (flt.get("ships", []) as Array).is_empty():
			continue
		var fac: String = str(flt.get("faction", ""))
		if fac == "" or fac == "pirates" or fac == "neutral":
			continue
		if not by_fac.has(fac):
			by_fac[fac] = []
		(by_fac[fac] as Array).append(flt)
	return by_fac


static func can_initiate_skirmish(state, attacker_fac: String, target_fac: String, sys_id: String) -> Dictionary:
	if state == null or attacker_fac == "" or target_fac == "" or attacker_fac == target_fac:
		return {"ok": false, "msg": "Invalid factions."}
	if attacker_fac == "pirates" or target_fac == "pirates":
		return {"ok": false, "msg": "Pirates are always hostile."}
	if not is_gunboat_zone(state, sys_id):
		return {"ok": false, "msg": "Gunboat skirmishes are only permitted in unclaimed/neutral or Minor Polity systems."}
	var treaty: String = DiplomacySystemType.get_treaty(state, attacker_fac, target_fac)
	if treaty == "war":
		return {"ok": false, "msg": "Already at open war."}
	if treaty == "alliance" or (SolarianCrisisType.is_in_grand_alliance(state, attacker_fac) and SolarianCrisisType.is_in_grand_alliance(state, target_fac)):
		return {"ok": false, "msg": "Cannot initiate a gunboat skirmish against an ally."}
	var by_fac: Dictionary = stationed_factions_in_system(state, sys_id)
	if not by_fac.has(attacker_fac) or not by_fac.has(target_fac):
		return {"ok": false, "msg": "Both empires must have fleets stationed in system."}
	return {"ok": true, "msg": "Ready to initiate peacetime gunboat skirmish (Drive-Off ROE)."}


static func start_skirmish(state, attacker_fac: String, target_fac: String, sys_id: String, reason_tag: String = "frontier_friction", rogue_off: Dictionary = {}) -> Dictionary:
	var chk: Dictionary = can_initiate_skirmish(state, attacker_fac, target_fac, sys_id)
	if not bool(chk.get("ok", false)):
		return chk
	var by_fac: Dictionary = stationed_factions_in_system(state, sys_id)
	var sys: Dictionary = state.systems[sys_id]
	var sys_name: String = str(sys.get("name", sys_id))
	var pf: String = str(state.player_faction)

	# Raise war inclination & drop relations for BOTH empires immediately (does NOT declare war)
	DiplomacySystemType.adjust_relation(state, attacker_fac, target_fac, SKIRMISH_INIT_REL_PENALTY)
	var g_label: String = "Peacetime gunboat skirmish in %s" % sys_name
	if bool(rogue_off.get("found", false)):
		g_label = "Rogue officer %s (%s) fired on fleet in %s" % [str(rogue_off.get("name", "CO")), str(rogue_off.get("trait_label", "Reckless")), sys_name]
	DiplomacySystemType.add_grievance(state, attacker_fac, target_fac, "gunboat_skirmish", g_label, SKIRMISH_INIT_GRIEVANCE)

	# Record per-system cooldown so AI does not immediately chain skirmishes
	if typeof(state.chronicle) == TYPE_DICTIONARY:
		var cds: Dictionary = state.chronicle.get("gunboat_cooldowns", {}) if typeof(state.chronicle.get("gunboat_cooldowns", null)) == TYPE_DICTIONARY else {}
		cds[sys_id] = float(state.day_float) + SKIRMISH_COOLDOWN_DAYS
		state.chronicle["gunboat_cooldowns"] = cds

	var a_name: String = str((state.FACTION_DEFS.get(attacker_fac, {}) as Dictionary).get("name", attacker_fac.capitalize()))
	var t_name: String = str((state.FACTION_DEFS.get(target_fac, {}) as Dictionary).get("name", target_fac.capitalize()))
	if bool(rogue_off.get("found", false)):
		state.add_log("GUNBOAT INCIDENT in %s: %s %s (%s, %s) exceeded Admiralty orders and initiated a Drive-Off skirmish against %s! (War inclination +%.0f, Relations %d)" % [
			sys_name, str(rogue_off["role"]), str(rogue_off["name"]), str(rogue_off["trait_label"]), a_name, t_name, SKIRMISH_INIT_GRIEVANCE, SKIRMISH_INIT_REL_PENALTY], "alert")
	else:
		state.add_log("GUNBOAT SKIRMISH in %s: %s initiated a Drive-Off skirmish against %s! (War inclination +%.0f, Relations %d — no formal war declared)" % [
			sys_name, a_name, t_name, SKIRMISH_INIT_GRIEVANCE, SKIRMISH_INIT_REL_PENALTY], "alert")

	if attacker_fac == pf or target_fac == pf:
		var p_flts: Array = by_fac.get(pf, []) as Array
		var other_fac: String = target_fac if attacker_fac == pf else attacker_fac
		var h_flts: Array = by_fac.get(other_fac, []) as Array
		var pf_ids: Array = []
		var hf_ids: Array = []
		var p_pow: float = 0.0
		var h_pow: float = 0.0
		for pf_d in p_flts:
			pf_ids.append(str((pf_d as Dictionary)["id"]))
			p_pow += state.fleet_power(pf_d as Dictionary)
		for hf_d in h_flts:
			hf_ids.append(str((hf_d as Dictionary)["id"]))
			h_pow += state.fleet_power(hf_d as Dictionary)
		var enc: Dictionary = {
			"encounter_kind": "skirmish",
			"skirmish_roe": "drive_off",
			"skirmish_initiator": attacker_fac,
			"skirmish_reason": reason_tag,
			"rogue_officer": rogue_off.duplicate(true),
			"system_id": sys_id,
			"system_name": sys_name,
			"player_fleet_id": str(pf_ids[0]) if not pf_ids.is_empty() else "",
			"hostile_fleet_id": str(hf_ids[0]) if not hf_ids.is_empty() else "",
			"player_fleet_ids": pf_ids,
			"hostile_fleet_ids": hf_ids,
			"hostile_faction": other_fac,
			"player_power": p_pow,
			"hostile_power": h_pow,
		}
		state.pending_encounter = enc
		return {"ok": true, "encounter": enc, "msg": "Gunboat skirmish initiated in %s (Drive-Off ROE)." % sys_name}

	# AI vs AI skirmish: resolve Drive-Off immediately without war
	var a_flts: Array = by_fac.get(attacker_fac, []) as Array
	var t_flts: Array = by_fac.get(target_fac, []) as Array
	var ap: float = 0.0
	var tp: float = 0.0
	for af in a_flts:
		ap += state.fleet_power(af as Dictionary)
	for tf in t_flts:
		tp += state.fleet_power(tf as Dictionary)
	var a_won: bool = (ap * state.rng.randf_range(0.85, 1.15)) >= tp
	var losers: Array = t_flts if a_won else a_flts
	_displace_driven_off_fleets(state, sys_id, losers)
	return {"ok": true, "msg": "AI gunboat skirmish resolved in %s." % sys_name}


static func apply_skirmish_aftermath(state, enc: Dictionary, won: bool, p_lost_classes: Array, h_lost_classes: Array, p_flts: Array, h_flts: Array) -> String:
	if state == null:
		return ""
	var sys_id: String = str(enc.get("system_id", ""))
	var sys_name: String = str(enc.get("system_name", sys_id))
	var pf: String = str(state.player_faction)
	var hf_fac: String = str(enc.get("hostile_faction", ""))
	var notes: PackedStringArray = PackedStringArray()

	# 1. Scale war inclination commensurate with hull class of any ships killed
	var h_kill_w: float = 0.0
	for hc in h_lost_classes:
		h_kill_w += hull_class_war_weight(str(hc))
	var p_kill_w: float = 0.0
	for pc in p_lost_classes:
		p_kill_w += hull_class_war_weight(str(pc))
	var total_kill_w: float = h_kill_w + p_kill_w
	if total_kill_w > 0.0 and hf_fac != "" and hf_fac != "pirates":
		var rel_drop: int = -maxi(4, roundi(total_kill_w * 0.40))
		DiplomacySystemType.adjust_relation(state, pf, hf_fac, rel_drop)
		DiplomacySystemType.add_grievance(state, pf, hf_fac, "skirmish_casualties", "Warships destroyed in %s skirmish" % sys_name, clampf(total_kill_w, 6.0, 55.0))
		notes.append("Hull kills escalated war inclination +%.0f (Relations %d)" % [total_kill_w, rel_drop])

	# 2. Drive off the losing fleet(s) to an adjacent system — breaking any Monopole harvest timer!
	var losers: Array = h_flts if won else p_flts
	var displaced: int = _displace_driven_off_fleets(state, sys_id, losers)
	if displaced > 0:
		notes.append("%d defeated fleet%s driven out of %s" % [displaced, "" if displaced == 1 else "s", sys_name])
	return (" " + "; ".join(notes) + ".") if not notes.is_empty() else ""


static func _displace_driven_off_fleets(state, sys_id: String, losers: Array) -> int:
	if state == null or sys_id == "" or not state.systems.has(sys_id):
		return 0
	var raw_nbs: Array = state.neighbors_of(sys_id)
	var nbs: Array = []
	for nb_item in raw_nbs:
		if typeof(nb_item) == TYPE_DICTIONARY:
			var to_id: String = str((nb_item as Dictionary).get("to", ""))
			if to_id != "" and state.systems.has(to_id):
				nbs.append(to_id)
		elif str(nb_item) != "" and state.systems.has(str(nb_item)):
			nbs.append(str(nb_item))
	if nbs.is_empty():
		return 0
	var count_d: int = 0
	var dep: Dictionary = MonopoleSystemType.get_deposit(state, sys_id)
	var claim_fid: String = str(dep.get("claiming_fleet_id", ""))
	for raw_f in losers:
		if typeof(raw_f) != TYPE_DICTIONARY:
			continue
		var flt: Dictionary = raw_f
		var fid: String = str(flt.get("id", ""))
		if not state.fleets.has(fid) or (flt.get("ships", []) as Array).is_empty():
			continue
		var fac: String = str(flt.get("faction", ""))
		# Pick friendly neighbor first, else first valid neighbor
		var dest_sid: String = str(nbs[0])
		for nb_v in nbs:
			var nsid: String = str(nb_v)
			if state.systems.has(nsid) and str((state.systems[nsid] as Dictionary).get("owner", "")) == fac:
				dest_sid = nsid
				break
		if state.systems.has(dest_sid):
			flt["system_id"] = dest_sid
			flt["transit_from"] = ""
			flt["transit_to"] = ""
			flt["transit_progress"] = 0.0
			flt["route"] = []
			flt["world_pos"] = Vector2((state.systems[dest_sid] as Dictionary).get("pos", Vector2.ZERO))
			count_d += 1
			if fid == claim_fid:
				MonopoleSystemType.reset_deposit_progress(state, sys_id, "driven off in skirmish")
	if count_d > 0:
		state.invalidate_fleet_cache()
	return count_d


static func step_days(state, dt_days: float) -> void:
	if state == null or dt_days <= 0.0 or not state.pending_encounter.is_empty():
		return
	var cds: Dictionary = {}
	if typeof(state.chronicle) == TYPE_DICTIONARY and typeof(state.chronicle.get("gunboat_cooldowns", null)) == TYPE_DICTIONARY:
		cds = state.chronicle["gunboat_cooldowns"] as Dictionary

	for sid_k in state.systems.keys():
		var sid: String = str(sid_k)
		if not is_gunboat_zone(state, sid):
			continue
		if float(state.day_float) < float(cds.get(sid, 0.0)):
			continue
		var by_fac: Dictionary = stationed_factions_in_system(state, sid)
		if by_fac.size() < 2:
			continue
		var facs: Array = by_fac.keys()
		var is_polity: bool = MinorPolitiesType.is_minor_polity(sid)
		var has_mono: bool = MonopoleSystemType.has_active_deposit(state, sid)
		var dep: Dictionary = MonopoleSystemType.get_deposit(state, sid) if has_mono else {}
		var mono_claimer: String = str(dep.get("claiming_faction", ""))

		for i in range(facs.size()):
			var fa: String = str(facs[i])
			if fa == str(state.player_faction):
				continue  # Player initiates manually via UI button
			var a_flts: Array = by_fac[fa] as Array
			var rogue_hit: Dictionary = {}
			for af in a_flts:
				var rh: Dictionary = find_rogue_officer(af as Dictionary)
				if bool(rh.get("found", false)):
					rogue_hit = rh
					break
			for j in range(facs.size()):
				if i == j:
					continue
				var fb: String = str(facs[j])
				if not bool(can_initiate_skirmish(state, fa, fb, sid).get("ok", false)):
					continue
				var rel: int = DiplomacySystemType.get_relation(state, fa, fb)
				var daily_p: float = 0.0
				var reason: String = "frontier_friction"
				var use_rogue: Dictionary = {}
				if has_mono and mono_claimer == fb:
					daily_p = 0.038
					reason = "monopole_contest"
				elif is_polity:
					# Low attack chance in Minor Polity systems: either Admiralty policy or a Rogue CO!
					if rel < 15:
						daily_p += 0.007
						reason = "polity_gunboat"
					if bool(rogue_hit.get("found", false)):
						daily_p += 0.012
						use_rogue = rogue_hit
						reason = "rogue_officer"
				else:
					if rel < 10:
						daily_p += 0.012
					if bool(rogue_hit.get("found", false)):
						daily_p += 0.014
						use_rogue = rogue_hit
						reason = "rogue_officer"
				if daily_p > 0.0 and state.rng.randf() < (daily_p * dt_days):
					start_skirmish(state, fa, fb, sid, reason, use_rogue)
					return
