# Build 118: Star System Conquest, Orbital Blockades & Campaign Victory Conditions.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
class_name ConquestSystem
extends RefCounted

const BuShipsType = preload("res://scripts/strategic/buships_system.gd")
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const MinorPolitiesType = preload("res://scripts/strategic/minor_polities.gd")
const EmpireIdentityType = preload("res://scripts/strategic/empire_identity.gd")

const CAPITAL_SYSTEMS := {
	"manticore": "manticore",
	"haven": "haven",
	"new_berlin": "andermani",
	"silesia": "silesia",
}

const SIEGE_COST_CR := 120
const SIEGE_COST_SPARES := 30
const SIEGE_MIN_APPROVAL := 40.0
const SIEGE_MIN_POWER := 45.0
const SIEGE_BASE_DAYS_STANDARD := 45.0
const SIEGE_BASE_DAYS_SHIPYARD := 75.0
const SIEGE_BASE_DAYS_CAPITAL := 110.0
const SIEGE_DECAY_PER_DAY := 1.5
const OCCUPIED_STABILIZE_MONTHS := 6

const VICTORY_DOMINION_SYSTEMS := 16
const VICTORY_HEGEMONY_SYSTEMS := 10
const VICTORY_HEGEMONY_BUDGET := 4800.0
const VICTORY_HEGEMONY_BUDGET_BY_SCALE := {
	"quick": 4200.0,
	"standard": 4800.0,
	"grand": 5600.0,
}
const VICTORY_HEGEMONY_APPROVAL := 75.0
const VICTORY_HEGEMONY_SHIPYARDS := 3
const VICTORY_DIPLO_SYSTEMS := 8
const VICTORY_DIPLO_APPROVAL := 80.0


static func hegemony_budget_target(state) -> float:
	var sc: String = str(state.campaign_scale) if (state != null and state.get("campaign_scale") != null) else "standard"
	return float(VICTORY_HEGEMONY_BUDGET_BY_SCALE.get(sc, VICTORY_HEGEMONY_BUDGET))


# Build 414 (Packet 15): Galaxy-scaled victory system targets so random/large galaxies scale proportionally.
static func dominion_systems_target(state) -> int:
	var total: int = state.systems.size() if (state != null and state.systems is Dictionary) else 30
	return maxi(10, roundi(float(total) * 0.52))


static func hegemony_systems_target(state) -> int:
	var total: int = state.systems.size() if (state != null and state.systems is Dictionary) else 30
	return maxi(7, roundi(float(total) * 0.34))


static func diplomatic_systems_target(state) -> int:
	var total: int = state.systems.size() if (state != null and state.systems is Dictionary) else 30
	return maxi(6, roundi(float(total) * 0.27))


static func is_capital(sys_id: String) -> bool:
	return CAPITAL_SYSTEMS.has(sys_id)


static func base_siege_days(sys: Dictionary) -> float:
	var sid := str(sys.get("id", ""))
	if is_capital(sid) or bool(sys.get("wormhole_hub", false)):
		return SIEGE_BASE_DAYS_CAPITAL
	if bool(sys.get("shipyard", false)):
		return SIEGE_BASE_DAYS_SHIPYARD
	return SIEGE_BASE_DAYS_STANDARD


static func siege_speed_mult(power_val: float) -> float:
	return clampf(0.85 + maxf(0.0, power_val) / 320.0, 0.85, 1.80)


static func ensure_victory_state(state) -> Dictionary:
	if typeof(state.victory_state) != TYPE_DICTIONARY:
		state.victory_state = {}
	var vs: Dictionary = state.victory_state
	var st_val := str(vs.get("status", "active"))
	if st_val != "active" and st_val != "victory" and st_val != "defeat":
		st_val = "active"
	vs["status"] = st_val
	vs["kind"] = str(vs.get("kind", ""))
	vs["title"] = str(vs.get("title", ""))
	vs["summary"] = str(vs.get("summary", ""))
	vs["achieved_day"] = maxf(0.0, float(vs.get("achieved_day", 0.0)))
	vs["acknowledged"] = bool(vs.get("acknowledged", false))
	vs["systems_conquered"] = maxi(0, int(vs.get("systems_conquered", 0)))
	vs["capitals_captured"] = maxi(0, int(vs.get("capitals_captured", 0)))
	vs["empires_eliminated"] = maxi(0, int(vs.get("empires_eliminated", 0)))
	if not vs.has("rival_warnings") or typeof(vs["rival_warnings"]) != TYPE_DICTIONARY:
		vs["rival_warnings"] = {}
	return vs


static func _can_siege_target(state, attacker: String, sys_id: String, owner_id: String) -> bool:
	if not state.PLAYABLE_FACTIONS.has(attacker) or attacker == owner_id:
		return false
	if state.PLAYABLE_FACTIONS.has(owner_id):
		return state.is_hostile(attacker, owner_id)
	if owner_id == "neutral":
		return MinorPolitiesType.is_subjugation_hostile(state, attacker, sys_id)
	return false


static func init_conquest(state) -> void:
	ensure_victory_state(state)
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		var blk := str(s.get("blockaded_by", ""))
		if blk != "" and not state.PLAYABLE_FACTIONS.has(blk):
			blk = ""
		s["blockaded_by"] = blk
		s["occupied_months"] = clampi(int(s.get("occupied_months", 0)), 0, 24)
		var raw_siege = s.get("siege", {})
		if typeof(raw_siege) != TYPE_DICTIONARY or (raw_siege as Dictionary).is_empty():
			s["siege"] = {}
		else:
			var sg: Dictionary = raw_siege
			var atk := str(sg.get("attacker", ""))
			var own_id := str(s.get("owner", ""))
			if not _can_siege_target(state, atk, str(sid), own_id):
				s["siege"] = {}
			else:
				var d_tot := clampf(float(sg.get("days_total", base_siege_days(s))), 15.0, 240.0)
				sg["attacker"] = atk
				sg["days_total"] = d_tot
				sg["days_done"] = clampf(float(sg.get("days_done", 0.0)), 0.0, d_tot)
				sg["paused"] = bool(sg.get("paused", false))
				sg["speed_mult"] = clampf(float(sg.get("speed_mult", 1.0)), 0.5, 2.5)
				s["siege"] = sg


static func _orbit_status(state, faction_id: String, sys_id: String) -> Dictionary:
	var own_power := 0.0
	var own_ships := 0
	var own_fleets := 0
	var best_siege_mult := 1.0
	var hostile_present := false
	for flt_item in state.fleets_in_system(sys_id):
		var flt: Dictionary = flt_item
		var ff := str(flt.get("faction", ""))
		var sh_cnt := (flt.get("ships", []) as Array).size()
		if sh_cnt <= 0:
			continue
		if ff == faction_id:
			own_fleets += 1
			own_ships += sh_cnt
			own_power += float(state.fleet_power(flt))
			var adm_b: Dictionary = BuPersType.admiral_bonuses_for_fleet(flt)
			best_siege_mult = maxf(best_siege_mult, float(adm_b.get("siege_mult", 1.0)))
		elif state.is_hostile_in_system(faction_id, ff, sys_id):
			hostile_present = true
	return {
		"fleets": own_fleets,
		"ships": own_ships,
		"power": own_power,
		"admiral_siege_mult": best_siege_mult,
		"hostile_present": hostile_present,
	}


static func can_start_siege(state, faction_id: String, sys_id: String) -> Dictionary:
	if not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid star system or empire."}
	if not state.PLAYABLE_FACTIONS.has(faction_id):
		return {"ok": false, "msg": "Only major empires can conduct orbital occupation sieges."}
	var s: Dictionary = state.systems[sys_id]
	var owner_id := str(s.get("owner", ""))
	if owner_id == "":
		return {"ok": false, "msg": "Orbital Siege targets hostile star systems (use Claim Station for unclaimed frontier stars)."}
	if owner_id == faction_id:
		return {"ok": false, "msg": "You already control %s." % str(s["name"])}
	if owner_id == "neutral":
		if not MinorPolitiesType.is_subjugation_hostile(state, faction_id, sys_id):
			return {"ok": false, "msg": "Declare Subjugation War on %s via Diplomacy before besieging this independent polity." % str(s["name"])}
	elif not state.PLAYABLE_FACTIONS.has(owner_id) or not state.is_hostile(faction_id, owner_id):
		return {"ok": false, "msg": "Must be at active War with %s to besiege %s." % [
			str((state.FACTION_DEFS.get(owner_id, {}) as Dictionary).get("short", owner_id)), str(s["name"])]}
	var existing_sg: Dictionary = s.get("siege", {})
	if not existing_sg.is_empty():
		var pct := roundi(100.0 * float(existing_sg.get("days_done", 0.0)) / maxf(1.0, float(existing_sg.get("days_total", 45.0))))
		return {"ok": false, "msg": "Orbital siege of %s is already underway (%d%%)." % [str(s["name"]), pct]}
	var orb := _orbit_status(state, faction_id, sys_id)
	if bool(orb["hostile_present"]):
		return {"ok": false, "msg": "Clear defending enemy warships from %s orbit before starting an orbital siege." % str(s["name"])}
	if int(orb["fleets"]) <= 0:
		return {"ok": false, "msg": "Station a friendly fleet in %s orbit to initiate orbital siege." % str(s["name"])}
	if float(orb["power"]) < SIEGE_MIN_POWER and int(orb["ships"]) < 2:
		return {"ok": false, "msg": "Need at least 2 warships (or %.0f combat power) in orbit to enforce planetary surrender." % SIEGE_MIN_POWER}
	var emp: Dictionary = state.empires[faction_id]
	if faction_id == str(state.player_faction) and float(emp.get("approval", 60.0)) < SIEGE_MIN_APPROVAL:
		return {"ok": false, "msg": "Government Approval must be at least %.0f%% to authorize planetary occupation (currently %.0f%%)." % [
			SIEGE_MIN_APPROVAL, float(emp.get("approval", 60.0))]}
	if float(emp.get("treasury", 0.0)) < float(SIEGE_COST_CR):
		return {"ok": false, "msg": "Need %d Cr for marine landing pods and orbital occupation logistics." % SIEGE_COST_CR}
	if int(emp.get("spares", 0)) < SIEGE_COST_SPARES:
		return {"ok": false, "msg": "Need %d Spares for orbital siege infrastructure." % SIEGE_COST_SPARES}
	var dur := base_siege_days(s)
	var spd := siege_speed_mult(float(orb["power"])) * float(orb.get("admiral_siege_mult", 1.0))
	var est := ceili(dur / spd)
	return {
		"ok": true,
		"base_days": dur,
		"speed_mult": spd,
		"est_days": est,
		"msg": "Ready to besiege %s (%d Cr, %d Spares, ~%dd at %.2fx fleet speed)." % [str(s["name"]), SIEGE_COST_CR, SIEGE_COST_SPARES, est, spd],
	}


static func start_siege(state, faction_id: String, sys_id: String) -> Dictionary:
	var chk := can_start_siege(state, faction_id, sys_id)
	if not bool(chk["ok"]):
		return chk
	var emp: Dictionary = state.empires[faction_id]
	emp["treasury"] = maxf(0.0, float(emp["treasury"]) - float(SIEGE_COST_CR))
	emp["spares"] = maxi(0, int(emp["spares"]) - SIEGE_COST_SPARES)
	var s: Dictionary = state.systems[sys_id]
	var dur := base_siege_days(s)
	var spd := float(chk.get("speed_mult", 1.0))
	s["siege"] = {
		"attacker": faction_id,
		"days_done": 0.0,
		"days_total": dur,
		"paused": false,
		"speed_mult": spd,
	}
	s["blockaded_by"] = faction_id
	var owner_id := str(s["owner"])
	var atk_short := str((state.FACTION_DEFS.get(faction_id, {}) as Dictionary).get("short", faction_id))
	if faction_id == str(state.player_faction):
		state.add_log("ORBITAL SIEGE BEGUN: Task force established orbital dominance over %s (~%dd to planetary capitulation — keep fleet on station!)." % [
			str(s["name"]), ceili(dur / spd)], "battle")
	elif owner_id == str(state.player_faction):
		state.add_log("SIEGE ALERT: %s warships have begun an orbital siege of %s! Dispatch a relief fleet immediately!" % [
			atk_short, str(s["name"])], "alert")
	return {"ok": true, "msg": "Orbital siege of %s begun (~%dd at %.2fx speed)." % [str(s["name"]), ceili(dur / spd), spd]}


static func cancel_siege(state, faction_id: String, sys_id: String) -> Dictionary:
	if not state.systems.has(sys_id):
		return {"ok": false, "msg": "Unknown star system."}
	var s: Dictionary = state.systems[sys_id]
	var sg: Dictionary = s.get("siege", {})
	if sg.is_empty() or str(sg.get("attacker", "")) != faction_id:
		return {"ok": false, "msg": "No active siege by your empire in %s." % str(s["name"])}
	s["siege"] = {}
	if faction_id == str(state.player_faction):
		state.add_log("ORBITAL SIEGE LIFTED: Stood down occupation operations in %s." % str(s["name"]), "move")
	return {"ok": true, "msg": "Cancelled orbital siege of %s." % str(s["name"])}


static func clear_hostilities_between(state, f1: String, f2: String) -> void:
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		var own_id := str(s.get("owner", ""))
		var blk := str(s.get("blockaded_by", ""))
		if (own_id == f1 and blk == f2) or (own_id == f2 and blk == f1):
			s["blockaded_by"] = ""
		var sg: Dictionary = s.get("siege", {})
		if not sg.is_empty():
			var atk := str(sg.get("attacker", ""))
			if (own_id == f1 and atk == f2) or (own_id == f2 and atk == f1):
				s["siege"] = {}


static func step_days(state, dt_days: float) -> void:
	if dt_days <= 0.0:
		return
	var fleets_by_sys: Dictionary = {}
	for fid_k in state.fleets.keys():
		var flt_k: Dictionary = state.fleets[fid_k]
		if str(flt_k.get("transit_to", "")) != "":
			continue
		if (flt_k.get("ships", []) as Array).is_empty():
			continue
		var fsid := str(flt_k.get("system_id", ""))
		if not fleets_by_sys.has(fsid):
			fleets_by_sys[fsid] = []
		(fleets_by_sys[fsid] as Array).append(flt_k)
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		var own_id := str(s.get("owner", ""))
		if own_id == "":
			s["blockaded_by"] = ""
			s["siege"] = {}
			continue
		# Inspect stationary fleets orbiting this system
		var owner_defenders := false
		var hostile_by_fac: Dictionary = {} # fac -> {"power": float, "ships": int}
		var orb_list: Array = fleets_by_sys.get(str(sid), [])
		for flt_item in orb_list:
			var flt: Dictionary = flt_item
			var ff := str(flt.get("faction", ""))
			var sh_cnt := (flt.get("ships", []) as Array).size()
			if sh_cnt <= 0:
				continue
			if ff == own_id:
				owner_defenders = true
			elif state.PLAYABLE_FACTIONS.has(ff) and _can_siege_target(state, ff, str(sid), own_id):
				if not hostile_by_fac.has(ff):
					hostile_by_fac[ff] = {"power": 0.0, "ships": 0, "siege_mult": 1.0}
				var rec: Dictionary = hostile_by_fac[ff]
				rec["power"] = float(rec["power"]) + float(state.fleet_power(flt))
				rec["ships"] = int(rec["ships"]) + sh_cnt
				var adm_bs: Dictionary = BuPersType.admiral_bonuses_for_fleet(flt)
				rec["siege_mult"] = maxf(float(rec["siege_mult"]), float(adm_bs.get("siege_mult", 1.0)))
		# 1. Update Orbital Blockade status
		var prev_blk := str(s.get("blockaded_by", ""))
		var new_blk := ""
		var best_pow := -1.0
		if not owner_defenders and not hostile_by_fac.is_empty():
			for hf in hostile_by_fac.keys():
				var hp := float((hostile_by_fac[hf] as Dictionary)["power"])
				if hp > best_pow:
					best_pow = hp
					new_blk = str(hf)
		s["blockaded_by"] = new_blk
		if new_blk != prev_blk:
			if new_blk != "" and own_id == str(state.player_faction):
				var b_short := str((state.FACTION_DEFS.get(new_blk, {}) as Dictionary).get("short", new_blk))
				state.add_log("ORBITAL BLOCKADE: %s warships are blockading %s (-75%% output, -50%% yard speed)!" % [b_short, str(s["name"])], "alert")
			elif new_blk == str(state.player_faction) and prev_blk == "":
				state.add_log("BLOCKADE ESTABLISHED: Friendly task force cut off %s (-75%% enemy output)." % str(s["name"]), "battle")
			elif prev_blk != "" and new_blk == "" and own_id == str(state.player_faction):
				state.add_log("BLOCKADE BROKEN: Orbital lanes to %s are open again." % str(s["name"]), "info")
		# 2. AI empires automatically initiate sieges when holding uncontested orbit over a hostile empire's system
		var sg: Dictionary = s.get("siege", {})
		if sg.is_empty() and new_blk != "" and new_blk != str(state.player_faction) and (state.PLAYABLE_FACTIONS.has(own_id) or own_id == "neutral"):
			var ai_chk := can_start_siege(state, new_blk, str(sid))
			if bool(ai_chk["ok"]):
				start_siege(state, new_blk, str(sid))
				sg = s.get("siege", {})
		# 3. Advance / pause / cancel active Orbital Siege
		if not sg.is_empty():
			var atk := str(sg.get("attacker", ""))
			if not _can_siege_target(state, atk, str(sid), own_id):
				s["siege"] = {}
				continue
			if owner_defenders:
				# Defender reclaimed orbit — siege broken!
				s["siege"] = {}
				if atk == str(state.player_faction):
					state.add_log("SIEGE BROKEN: Enemy defenders relieved %s and forced our occupation cordon back." % str(s["name"]), "alert")
				elif own_id == str(state.player_faction):
					state.add_log("SIEGE LIFTED: Friendly warships broke the enemy siege of %s!" % str(s["name"]), "battle")
				continue
			if hostile_by_fac.has(atk):
				var atk_rec: Dictionary = hostile_by_fac[atk]
				var spd := siege_speed_mult(float(atk_rec["power"])) * float(atk_rec.get("siege_mult", 1.0))
				sg["paused"] = false
				sg["speed_mult"] = spd
				sg["days_done"] = float(sg.get("days_done", 0.0)) + dt_days * spd
				if float(sg["days_done"]) >= float(sg.get("days_total", SIEGE_BASE_DAYS_STANDARD)):
					_complete_conquest(state, str(sid), atk, own_id)
			else:
				# Besieging fleet left orbit — progress pauses and decays slowly
				sg["paused"] = true
				sg["days_done"] = maxf(0.0, float(sg.get("days_done", 0.0)) - dt_days * SIEGE_DECAY_PER_DAY)
				if float(sg["days_done"]) <= 0.01:
					s["siege"] = {}
					if atk == str(state.player_faction):
						state.add_log("SIEGE ABANDONED: Unattended orbital siege of %s collapsed." % str(s["name"]), "info")
	# 4. Check Victory & Defeat milestones
	check_victory_or_defeat(state)


static func _complete_conquest(state, sys_id: String, winner_id: String, loser_id: String) -> void:
	var s: Dictionary = state.systems[sys_id]
	var sys_name := str(s["name"])
	var was_cap := is_capital(sys_id)
	var was_yard := bool(s.get("shipyard", false))
	var was_polity := (loser_id == "neutral" and MinorPolitiesType.is_minor_polity(sys_id))
	# Flip ownership and initialize occupation stabilization period
	s["owner"] = winner_id
	s["blockaded_by"] = ""
	s["siege"] = {}
	s["occupied_months"] = OCCUPIED_STABILIZE_MONTHS
	if was_polity:
		MinorPolitiesType.mark_conquered(state, sys_id, winner_id)
	# Captured shipyard loses queued enemy hulls/refits and suffers 1 slipway of scuttling damage (min 1)
	if was_yard:
		s["build_queue"] = []
		var old_rq: Array = s.get("refit_queue", [])
		for rj_i in old_rq:
			var rj: Dictionary = rj_i
			var r_uid := str(rj.get("ship_uid", ""))
			for fid in state.fleets.keys():
				var flt: Dictionary = state.fleets[fid]
				for sh_i in (flt.get("ships", []) as Array):
					if str((sh_i as Dictionary).get("uid", "")) == r_uid:
						(sh_i as Dictionary)["refitting"] = false
		s["refit_queue"] = []
		s["repair_priority_uids"] = []
		var cur_slips := clampi(int(s.get("slipways", 1)), 1, 6)
		s["slipways"] = maxi(1, cur_slips - 1)
	BuLogType.init_systems(state)
	BuShipsType.init_shipyards(state)
	# War spoils & political impact (Build 340: asymmetric conquest bonuses e.g. Haven expansion relief)
	var spoils_cr := (400 if (was_cap or was_yard) else 180) + EmpireIdentityType.get_int(winner_id, "conquest_cr_bonus", 0)
	var appr_win := (12.0 if was_cap else 6.0) + EmpireIdentityType.get_float(winner_id, "conquest_approval_bonus", 0.0)
	var appr_lose := -16.0 if was_cap else -8.0
	if state.empires.has(winner_id):
		var w_emp: Dictionary = state.empires[winner_id]
		w_emp["treasury"] = float(w_emp["treasury"]) + float(spoils_cr)
		w_emp["approval"] = clampf(float(w_emp["approval"]) + appr_win, 5.0, 100.0)
		var debt_rel: int = EmpireIdentityType.get_int(winner_id, "conquest_debt_relief", 0)
		if debt_rel > 0 and int(w_emp.get("debt_months", 0)) > 0:
			w_emp["debt_months"] = maxi(0, int(w_emp.get("debt_months", 0)) - debt_rel)
	if state.empires.has(loser_id) and state.PLAYABLE_FACTIONS.has(loser_id):
		var l_emp: Dictionary = state.empires[loser_id]
		l_emp["approval"] = clampf(float(l_emp["approval"]) + appr_lose, 5.0, 100.0)
	# Relations shock (only for major empire targets)
	if state.PLAYABLE_FACTIONS.has(loser_id):
		var rk: String = str(state.diplo_key(winner_id, loser_id))
		state.relations[rk] = clampf(float(state.relations.get(rk, 0.0)) - 35.0, -100.0, 100.0)
	var vs := ensure_victory_state(state)
	if winner_id == str(state.player_faction):
		vs["systems_conquered"] = int(vs["systems_conquered"]) + 1
		if was_cap:
			vs["capitals_captured"] = int(vs["capitals_captured"]) + 1
	var w_short := str((state.FACTION_DEFS.get(winner_id, {}) as Dictionary).get("short", winner_id))
	var l_short := str((state.FACTION_DEFS.get(loser_id, {}) as Dictionary).get("short", loser_id))
	var yard_note := " Captured orbital shipyard!" if was_yard else ""
	var polity_note := " Independent Patron Boon permanently forfeited!" if was_polity else ""
	if winner_id == str(state.player_faction):
		state.queue_stinger("system_captured_lost")
		state.add_log("SYSTEM CONQUERED! %s has capitulated to %s (+%d Cr spoils, +%.0f%% Gov Approval; 50%% output for %d mo while stabilizing).%s%s" % [
			sys_name, w_short, spoils_cr, appr_win, OCCUPIED_STABILIZE_MONTHS, yard_note, polity_note], "battle")
		state.record_naval_history(
			"conquest",
			"Conquest of %s" % sys_name,
			"%s captured from %s (+%d Cr spoils)%s" % [sys_name, l_short, spoils_cr, " · Shipyard captured" if was_yard else ""],
			{"system_name": sys_name, "enemy_faction": loser_id, "won": true}
		)
	elif loser_id == str(state.player_faction):
		state.queue_stinger("system_captured_lost")
		state.add_log("SYSTEM LOST! %s has fallen to %s forces (%.0f%% Gov Approval)!%s" % [
			sys_name, w_short, appr_lose, yard_note], "alert")
		state.record_naval_history(
			"system_lost",
			"Loss of %s" % sys_name,
			"%s fell to %s forces%s" % [sys_name, w_short, " · Shipyard lost" if was_yard else ""],
			{"system_name": sys_name, "enemy_faction": winner_id, "won": false}
		)
	else:
		state.add_log("GALACTIC NEWS: %s conquered %s from %s!" % [w_short, sys_name, l_short], "info")
	# Check if loser has 0 star systems remaining -> Empire Elimination!
	if _count_owned_systems(state, loser_id) == 0 and state.PLAYABLE_FACTIONS.has(loser_id):
		_handle_empire_eliminated(state, loser_id, winner_id)


static func _handle_empire_eliminated(state, loser_id: String, winner_id: String) -> void:
	var l_name := str((state.FACTION_DEFS.get(loser_id, {}) as Dictionary).get("name", loser_id))
	var w_name := str((state.FACTION_DEFS.get(winner_id, {}) as Dictionary).get("name", winner_id))
	# Disband orphaned fleets & active convoys of the collapsed empire
	var dead_fids: Array = []
	for fid in state.fleets.keys():
		if str((state.fleets[fid] as Dictionary).get("faction", "")) == loser_id:
			dead_fids.append(str(fid))
	for dfid in dead_fids:
		state.fleets.erase(dfid)
	var dead_cids: Array = []
	for cid in state.convoys.keys():
		if str((state.convoys[cid] as Dictionary).get("faction", "")) == loser_id:
			dead_cids.append(str(cid))
	for dcid in dead_cids:
		state.convoys.erase(dcid)
	# Clear diplomacy wars with the fallen empire
	for other in state.PLAYABLE_FACTIONS:
		var o_str := str(other)
		if o_str != loser_id:
			var dk: String = str(state.diplo_key(loser_id, o_str))
			state.diplomacy[dk] = "peace"
			state.treaties[dk] = "peace"
			clear_hostilities_between(state, loser_id, o_str)
	if winner_id == str(state.player_faction):
		var vs := ensure_victory_state(state)
		vs["empires_eliminated"] = int(vs["empires_eliminated"]) + 1
	state.add_log("EMPIRE COLLAPSE! With the fall of its last star system, the %s has capitulated to the %s!" % [l_name, w_name], "battle")


static func monthly_tick(state) -> void:
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		var occ := clampi(int(s.get("occupied_months", 0)), 0, 24)
		if occ > 0:
			occ -= 1
			s["occupied_months"] = occ
			if occ == 0 and str(s.get("owner", "")) == str(state.player_faction):
				state.add_log("OCCUPATION STABILIZED: %s has integrated into imperial administration (100%% production restored)." % str(s["name"]), "econ")


static func _count_owned_systems(state, faction_id: String) -> int:
	var n := 0
	for sid in state.systems.keys():
		if str((state.systems[sid] as Dictionary).get("owner", "")) == faction_id:
			n += 1
	return n


static func evaluate_objectives(state, faction_id: String = "") -> Dictionary:
	var fid := faction_id if faction_id != "" else str(state.player_faction)
	var emp: Dictionary = state.empires.get(fid, {})
	var owned_sys := 0
	var owned_yards := 0
	var owned_hubs := 0
	var total_hubs := 0
	var pirate_bases_left := 0
	var blockaded_ours := 0
	var active_sieges_ours := 0
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		var ow := str(s.get("owner", ""))
		if bool(s.get("wormhole_hub", false)):
			total_hubs += 1
		if bool(s.get("pirate_base_alive", false)):
			pirate_bases_left += 1
		if ow == fid:
			owned_sys += 1
			if bool(s.get("shipyard", false)):
				owned_yards += 1
			if bool(s.get("wormhole_hub", false)):
				owned_hubs += 1
			if str(s.get("blockaded_by", "")) != "":
				blockaded_ours += 1
		var sg: Dictionary = s.get("siege", {})
		if not sg.is_empty() and str(sg.get("attacker", "")) == fid:
			active_sieges_ours += 1
	var surviving_rivals := 0
	var allied_rivals := 0
	for other in state.PLAYABLE_FACTIONS:
		var o_str := str(other)
		if o_str == fid:
			continue
		if _count_owned_systems(state, o_str) > 0:
			surviving_rivals += 1
			var dk: String = str(state.diplo_key(fid, o_str))
			var tr_s := str(state.treaties.get(dk, "peace"))
			if str(state.diplomacy.get(dk, "peace")) != "war" and (tr_s == "trade" or tr_s == "nap" or tr_s == "alliance"):
				allied_rivals += 1
	var proj := BuLogType.projected_monthly_output(state, fid)
	var est_annual_gross := float(emp.get("annual_budget", 0.0)) + float(proj.get("econ_cr", 0.0)) * 12.0
	var appr := float(emp.get("approval", 60.0))
	var ship_cnt := 0
	var flt_cnt := 0
	for flt_id in state.fleets.keys():
		var flt: Dictionary = state.fleets[flt_id]
		if str(flt.get("faction", "")) == fid:
			var sc := (flt.get("ships", []) as Array).size()
			if sc > 0:
				flt_cnt += 1
				ship_cnt += sc
	var heg_budget: float = hegemony_budget_target(state)
	var dom_target: int = dominion_systems_target(state)
	var heg_target: int = hegemony_systems_target(state)
	var dip_target: int = diplomatic_systems_target(state)
	var dom_met := (owned_sys >= dom_target) or (surviving_rivals == 0 and owned_sys > 0)
	var heg_met := (owned_sys >= heg_target and est_annual_gross >= heg_budget and appr >= VICTORY_HEGEMONY_APPROVAL and owned_yards >= VICTORY_HEGEMONY_SHIPYARDS)
	var dip_met := (owned_sys >= dip_target and appr >= VICTORY_DIPLO_APPROVAL and pirate_bases_left == 0 and surviving_rivals > 0 and allied_rivals == surviving_rivals)
	var defeated := (owned_sys == 0)
	var vs := ensure_victory_state(state)
	return {
		"faction": fid,
		"owned_systems": owned_sys,
		"total_systems": state.systems.size(),
		"dominion_target": dom_target,
		"hegemony_target": heg_target,
		"diplomatic_target": dip_target,
		"owned_shipyards": owned_yards,
		"owned_hubs": owned_hubs,
		"total_hubs": total_hubs,
		"surviving_rivals": surviving_rivals,
		"allied_rivals": allied_rivals,
		"pirate_bases_left": pirate_bases_left,
		"est_annual_gross": est_annual_gross,
		"hegemony_budget_target": heg_budget,
		"approval": appr,
		"fleet_count": flt_cnt,
		"ship_count": ship_cnt,
		"blockaded_ours": blockaded_ours,
		"active_sieges_ours": active_sieges_ours,
		"systems_conquered": int(vs.get("systems_conquered", 0)),
		"capitals_captured": int(vs.get("capitals_captured", 0)),
		"empires_eliminated": int(vs.get("empires_eliminated", 0)),
		"dominion_met": dom_met,
		"hegemony_met": heg_met,
		"diplomatic_met": dip_met,
		"defeated": defeated,
		"dominion_pct": clampf(float(owned_sys) / float(dom_target), 0.0, 1.0) if surviving_rivals > 0 else 1.0,
		"hegemony_pct": clampf(
			0.35 * minf(1.0, float(owned_sys) / float(heg_target))
			+ 0.30 * minf(1.0, est_annual_gross / heg_budget)
			+ 0.20 * minf(1.0, appr / VICTORY_HEGEMONY_APPROVAL)
			+ 0.15 * minf(1.0, float(owned_yards) / float(VICTORY_HEGEMONY_SHIPYARDS)),
			0.0, 1.0),
		"diplomatic_pct": clampf(
			0.30 * minf(1.0, float(owned_sys) / float(dip_target))
			+ 0.20 * minf(1.0, appr / VICTORY_DIPLO_APPROVAL)
			+ 0.20 * (1.0 if pirate_bases_left == 0 else 0.0)
			+ 0.30 * (float(allied_rivals) / float(maxi(1, surviving_rivals)) if surviving_rivals > 0 else 0.0),
			0.0, 1.0),
	}


static func check_victory_or_defeat(state) -> Dictionary:
	var vs := ensure_victory_state(state)
	var obj := evaluate_objectives(state, str(state.player_faction))
	if str(vs["status"]) != "active":
		return vs
	var pf_name := str((state.FACTION_DEFS.get(str(state.player_faction), {}) as Dictionary).get("name", str(state.player_faction)))
	if bool(obj["defeated"]):
		vs["status"] = "defeat"
		vs["kind"] = "collapse"
		vs["title"] = "IMPERIAL COLLAPSE — CAMPAIGN DEFEAT"
		vs["summary"] = "The last star system of the %s has fallen. Your fleets scatter into the hyper-lanes as history turns the page." % pf_name
		vs["achieved_day"] = float(state.day_float)
		vs["acknowledged"] = false
		state.add_log("CAMPAIGN DEFEAT: The %s has lost its final star system." % pf_name, "alert")
	elif bool(obj["dominion_met"]):
		vs["status"] = "victory"
		vs["kind"] = "dominion"
		vs["title"] = "GALACTIC DOMINION VICTORY"
		vs["summary"] = "Through steel, missiles, and unbreakable naval supremacy, the %s commands %d star systems and stands unchallenged across known space!" % [pf_name, int(obj["owned_systems"])]
		vs["achieved_day"] = float(state.day_float)
		vs["acknowledged"] = false
		state.add_log("CAMPAIGN VICTORY (GALACTIC DOMINION): %s reigns supreme!" % pf_name, "battle")
	elif bool(obj["hegemony_met"]):
		vs["status"] = "victory"
		vs["kind"] = "hegemony"
		vs["title"] = "COMMERCIAL & NAVAL HEGEMONY VICTORY"
		vs["summary"] = "Controlling %d star systems, %d major shipyards, and %.0f Cr/yr in imperial revenue with %.0f%% public mandate, the %s sets the terms of interstellar trade!" % [
			int(obj["owned_systems"]), int(obj["owned_shipyards"]), float(obj["est_annual_gross"]), float(obj["approval"]), pf_name]
		vs["achieved_day"] = float(state.day_float)
		vs["acknowledged"] = false
		state.add_log("CAMPAIGN VICTORY (ECONOMIC HEGEMONY): %s dominates interstellar commerce and industry!" % pf_name, "econ")
	elif bool(obj["diplomatic_met"]):
		vs["status"] = "victory"
		vs["kind"] = "diplomatic"
		vs["title"] = "GRAND COALITION — DIPLOMATIC VICTORY"
		vs["summary"] = "With every Pirate Base swept from the frontier and every surviving major power bound in solemn Trade or Non-Aggression Pacts, the %s ushers in a golden age of interstellar peace!" % pf_name
		vs["achieved_day"] = float(state.day_float)
		vs["acknowledged"] = false
		state.add_log("CAMPAIGN VICTORY (GRAND COALITION): %s forged lasting galactic peace!" % pf_name, "info")
	else:
		# Build 414 (Packet 15): Evaluate rival AI victory progress (75% warning + AI victory race).
		var warnings: Dictionary = vs.get("rival_warnings", {}) as Dictionary
		for rival in state.PLAYABLE_FACTIONS:
			var rf: String = str(rival)
			if rf == str(state.player_faction) or not state.empires.has(rf):
				continue
			var r_obj: Dictionary = evaluate_objectives(state, rf)
			if bool(r_obj.get("defeated", false)):
				continue
			var r_name: String = str((state.FACTION_DEFS.get(rf, {}) as Dictionary).get("name", rf.capitalize()))
			var r_win_kind: String = ""
			if bool(r_obj.get("dominion_met", false)):
				r_win_kind = "Galactic Dominion"
			elif bool(r_obj.get("hegemony_met", false)):
				r_win_kind = "Commercial & Naval Hegemony"
			elif bool(r_obj.get("diplomatic_met", false)):
				r_win_kind = "Grand Coalition"
			if r_win_kind != "":
				vs["status"] = "defeat"
				vs["kind"] = "rival_victory"
				vs["title"] = "RIVAL GALACTIC VICTORY — CAMPAIGN DEFEAT"
				vs["summary"] = "The %s achieved %s Victory (%d star systems) before the %s could secure galactic supremacy." % [
					r_name, r_win_kind, int(r_obj.get("owned_systems", 0)), pf_name]
				vs["achieved_day"] = float(state.day_float)
				vs["acknowledged"] = false
				state.add_log("CAMPAIGN DEFEAT: The %s achieved %s Victory!" % [r_name, r_win_kind], "alert")
				break
			var tracks := [
				["dominion", "Galactic Dominion", float(r_obj.get("dominion_pct", 0.0))],
				["hegemony", "Economic Hegemony", float(r_obj.get("hegemony_pct", 0.0))],
				["diplomatic", "Grand Coalition", float(r_obj.get("diplomatic_pct", 0.0))],
			]
			for tr_i in tracks:
				var tk: String = str(tr_i[0])
				var t_lbl: String = str(tr_i[1])
				var pct_v: float = float(tr_i[2])
				var wkey: String = "%s:%s" % [rf, tk]
				if pct_v >= 0.75 and not bool(warnings.get(wkey, false)):
					warnings[wkey] = true
					state.add_log("RIVAL VICTORY WARNING: The %s has reached %d%% toward %s Victory!" % [
						r_name, roundi(pct_v * 100.0), t_lbl], "alert")
		vs["rival_warnings"] = warnings
	return vs
