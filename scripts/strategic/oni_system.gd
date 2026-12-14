# Build 113 (Slice 5): Office of Naval Intelligence (ONI) — Monthly & Pre-Battle Dossiers,
# High-Stakes Funded Covert Operations, Timed Naval Prep Quests & Counter-Intel Retaliation.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
class_name OniSystem
extends RefCounted

const BuResType = preload("res://scripts/strategic/bures_system.gd")
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const DiplomacyType = preload("res://scripts/strategic/diplomacy_system.gd")
const MinorPolitiesType = preload("res://scripts/strategic/minor_polities.gd")
const SensorNetSystemType = preload("res://scripts/strategic/sensor_net_system.gd")
const FogOfWarType = preload("res://scripts/strategic/fog_of_war.gd")

const MAX_STAGED_OPS := 2
const QUEST_DEADLINE_DAYS := 55.0
const RECON_LOITER_TARGET_DAYS := 5.0

const FUNDING_ORDER := ["standard", "heavy", "black"]
const FUNDING_TIERS := {
	"standard": {"label": "Standard (120 Cr)", "cost_cr": 120, "success_bonus": 0, "risk_reduce": 0},
	"heavy": {"label": "Heavy (240 Cr · +12% / -10% Risk)", "cost_cr": 240, "success_bonus": 12, "risk_reduce": 10},
	"black": {"label": "Black-Budget (380 Cr · +22% / -18% Risk)", "cost_cr": 380, "success_bonus": 22, "risk_reduce": 18},
}

const OP_ORDER := ["intel_intercept", "foul_sensors", "sabotage_munitions", "sabotage_spares", "steal_research", "syndicate_sweep"]
const OP_DEFS := {
	"intel_intercept": {
		"label": "Naval Traffic & Comms Intercept",
		"base_success": 62,
		"base_risk": 20,
		"exec_days": 16.0,
		"quest_kind": "recon_loiter",
		"quest_bonus": 24,
		"quest_risk_reduce": 14,
		"needs_system": false,
		"desc": "Tap rival FTL courier & hyper-beacon relays for 45 days, revealing all target naval fleets, supply convoys, and PAX shuttles across the Star Map & Orrery (16d op).",
	},
	"foul_sensors": {
		"label": "Foul Early-Warning Sensor Net",
		"base_success": 58,
		"base_risk": 24,
		"exec_days": 20.0,
		"quest_kind": "recon_loiter",
		"quest_bonus": 24,
		"quest_risk_reduce": 16,
		"needs_system": true,
		"desc": "Inject ghost-keys & spoofed telemetry into a target system's sensor satellite array for 28 days. Friendly fleets arrive undetected until attack begins (20d op).",
	},
	"sabotage_munitions": {
		"label": "Sabotage Enemy Munitions Depot",
		"base_success": 48,
		"base_risk": 38,
		"exec_days": 32.0,
		"quest_kind": "trojan_capture",
		"quest_bonus": 28,
		"quest_risk_reduce": 24,
		"needs_system": true,
		"desc": "Plant covert charges inside a target enemy system's missile bunkers (-200..360 enemy missiles & -50% local output for 4 mo; 32d op).",
	},
	"sabotage_spares": {
		"label": "Sabotage Enemy Spares & Yard Complex",
		"base_success": 45,
		"base_risk": 42,
		"exec_days": 38.0,
		"quest_kind": "trojan_capture",
		"quest_bonus": 28,
		"quest_risk_reduce": 24,
		"needs_system": true,
		"desc": "Sabotage drydock gantries & supply depots (-55..100 enemy spares, -50% spares & -35% shipyard speed for 4 mo; 38d op).",
	},
	"steal_research": {
		"label": "Industrial R&D Espionage",
		"base_success": 44,
		"base_risk": 36,
		"exec_days": 25.0,
		"quest_kind": "recon_loiter",
		"quest_bonus": 26,
		"quest_risk_reduce": 20,
		"needs_system": false,
		"desc": "Exfiltrate rival Bureau of Research telemetry into your BuRes breakthrough pool (25d op).",
	},
	"syndicate_sweep": {
		"label": "Deep-Space Syndicate Sweep",
		"base_success": 58,
		"base_risk": 18,
		"exec_days": 15.0,
		"quest_kind": "courier_drop",
		"quest_bonus": 24,
		"quest_risk_reduce": 14,
		"needs_system": false,
		"desc": "Infiltrate frontier smuggling rings to unmask hidden Pirate Bases and locate enemy logistics networks (15d op).",
	},
}


static func ensure_oni(state) -> Dictionary:
	if typeof(state.oni) != TYPE_DICTIONARY or state.oni.is_empty():
		state.oni = {
			"next_op_id": 1,
			"staged_ops": [],
			"dossiers": {},
			"history": [],
			"dossier_unread": false,
		}
	var o: Dictionary = state.oni
	o["next_op_id"] = maxi(1, int(o.get("next_op_id", 1)))
	if not o.has("staged_ops") or typeof(o["staged_ops"]) != TYPE_ARRAY:
		o["staged_ops"] = []
	if not o.has("dossiers") or typeof(o["dossiers"]) != TYPE_DICTIONARY:
		o["dossiers"] = {}
	if not o.has("history") or typeof(o["history"]) != TYPE_ARRAY:
		o["history"] = []
	o["dossier_unread"] = bool(o.get("dossier_unread", false))
	return o


static func mark_dossiers_read(state) -> void:
	var o := ensure_oni(state)
	o["dossier_unread"] = false


static func init_oni(state) -> void:
	var o := ensure_oni(state)
	if (o["dossiers"] as Dictionary).is_empty():
		generate_monthly_dossiers(state)


static func sensors_level(state, faction_id: String) -> int:
	var emp: Dictionary = state.empires.get(faction_id, {})
	var br: Dictionary = emp.get("bures", {})
	var lvls: Dictionary = br.get("levels", {})
	return clampi(int(lvls.get("sensors", 0)), 0, 5)


static func intel_error_band_pct(state, faction_id: String) -> int:
	# Lv 0 -> +/-28% fog-of-war uncertainty; Lv 5 -> +/-6% crisp intel!
	var slv := sensors_level(state, faction_id)
	return maxi(6, 28 - slv * 4)


static func generate_monthly_dossiers(state) -> Dictionary:
	var o := ensure_oni(state)
	var pf := str(state.player_faction)
	var err_pct := intel_error_band_pct(state, pf)
	var err_frac := float(err_pct) / 100.0
	var dos := {}
	for other in state.PLAYABLE_FACTIONS:
		var fid := str(other)
		if fid == pf or not state.empires.has(fid):
			continue
		var emp: Dictionary = state.empires[fid]
		var real_fleets := 0
		var real_ships := 0
		var real_pow := 0.0
		for flt_id in state.fleets.keys():
			var flt: Dictionary = state.fleets[flt_id]
			if str(flt.get("faction", "")) == fid:
				real_fleets += 1
				real_ships += (flt.get("ships", []) as Array).size()
				real_pow += float(state.fleet_power(flt))
		var yards := 0
		var sys_cnt := 0
		for sid in state.systems.keys():
			var s: Dictionary = state.systems[sid]
			if str(s.get("owner", "")) == fid:
				sys_cnt += 1
				if bool(s.get("shipyard", false)):
					yards += 1
		var jitter := 1.0 + float(state.rng.randf_range(-err_frac, err_frac))
		var est_pow := maxi(10, roundi(real_pow * jitter))
		var treas := float(emp.get("treasury", 0.0))
		var t_health := "Flush" if treas >= 750.0 else ("Stable" if treas >= 280.0 else "Strained")
		# Detect rival's highest BuRes allocation field
		var top_rd := "Balanced"
		var br: Dictionary = emp.get("bures", {})
		var alloc: Dictionary = br.get("alloc", {})
		var best_a := -1.0
		for fk in alloc.keys():
			if float(alloc[fk]) > best_a:
				best_a = float(alloc[fk])
				var fdef: Dictionary = BuResType.FIELD_DEFS.get(str(fk), {})
				top_rd = str(fdef.get("short", str(fk).capitalize()))
		var rel := DiplomacyType.get_relation(state, pf, fid)
		var tr_s := DiplomacyType.get_treaty(state, pf, fid)
		var intent := "Open Hostilities" if tr_s == "war" else ("Cordial / Trade-Minded" if rel >= 20 else ("Wary & Armed" if rel >= -25 else "Hostile — War Risk"))
		dos[fid] = {
			"faction_id": fid,
			"name": str(emp.get("name", fid)),
			"short": str(emp.get("short", fid.to_upper())),
			"systems": sys_cnt,
			"shipyards": yards,
			"est_fleets": real_fleets,
			"est_ships": maxi(1, roundi(float(real_ships) * clampf(jitter, 0.80, 1.20))),
			"est_power": est_pow,
			"error_pct": err_pct,
			"treasury_health": t_health,
			"suspected_rd": top_rd,
			"intent": intent,
			"updated_date": str(state.date_string()),
		}
	o["dossiers"] = dos
	o["dossier_unread"] = true
	return dos


static func build_pre_battle_dossier(state, enc: Dictionary) -> String:
	var pf := str(state.player_faction)
	var slv := sensors_level(state, pf)
	var enc_kind := str(enc.get("encounter_kind", "fleet"))
	var hf_ids: Array = state._encounter_fleet_ids(enc, "hostile_fleet_ids", "hostile_fleet_id")
	var co_tones := PackedStringArray()
	var low_ammo := 0
	var damaged := 0
	var total_h := 0
	for fid in hf_ids:
		var hf: Dictionary = state.fleets.get(str(fid), {})
		if hf.is_empty():
			continue
		for sh_i in (hf.get("ships", []) as Array):
			var sh: Dictionary = sh_i
			total_h += 1
			if float(sh.get("hull_pct", 100.0)) < 85.0:
				damaged += 1
			if float(sh.get("mag_pct", 100.0)) < 65.0:
				low_ammo += 1
			if slv >= 1 and sh.has("captain") and co_tones.size() < 2:
				var p_str := str((sh["captain"] as Dictionary).get("personality", "steady")).capitalize()
				if not co_tones.has(p_str):
					co_tones.append(p_str)
	var notes := PackedStringArray()
	if enc_kind == "pirate_base":
		notes.append("Schronienie Pirate Station mounts 24 missile launchers + 6 lasers (203 hull boxes, bubble sidewall) — bring heavy CM cover!")
	elif enc_kind == "convoy_ambush":
		if str(enc.get("convoy_side", "hostile")) == "hostile":
			notes.append("Target supply freighter is lightly armed — neutralize escorts or punch through to seize 60%% cargo!")
		else:
			notes.append("Protect our supply freighter until it withdraws or raiders are driven off!")
	if total_h > 0:
		var ready_txt := "Full readiness"
		if damaged > 0 or low_ammo > 0:
			ready_txt = "%d hull(s) pre-damaged, %d low on missiles" % [damaged, low_ammo]
		notes.append("Enemy Readiness: %s." % ready_txt)
	if not co_tones.is_empty():
		notes.append("Detected Enemy CO Temperament: %s." % ", ".join(co_tones))
	else:
		notes.append("CO Profiles: Unclassified (raise BuRes Sensors for officer dossiers).")
	return "[color=#c888ff][b]ONI PRE-BATTLE BRIEF (Sensors Lv %d):[/b][/color] %s" % [slv, " ".join(notes)]


static func compute_op_odds(state, op: Dictionary) -> Dictionary:
	var op_def: Dictionary = OP_DEFS.get(str(op.get("op_kind", "sabotage_munitions")), OP_DEFS["sabotage_munitions"])
	var f_def: Dictionary = FUNDING_TIERS.get(str(op.get("funding_tier", "standard")), FUNDING_TIERS["standard"])
	var op_fac := str(op.get("faction", state.player_faction))
	var slv := sensors_level(state, op_fac)
	var boons: Dictionary = MinorPolitiesType.boons_for(state, op_fac)
	var polity_succ := int(boons.get("oni_succ_bonus", 0))
	var succ := int(op_def["base_success"]) + int(f_def["success_bonus"]) + slv * 4 + polity_succ
	var risk := int(op_def["base_risk"]) - int(f_def["risk_reduce"]) - slv * 3
	if bool(op.get("quest_completed", false)):
		succ += int(op_def["quest_bonus"])
		risk -= int(op_def["quest_risk_reduce"])
	return {
		"success_pct": clampi(succ, 10, 96),
		"risk_pct": clampi(risk, 5, 85),
	}


static func _pick_quest_system(state, quest_kind: String, target_faction: String, target_sys_id: String) -> String:
	if quest_kind == "courier_drop":
		var neutrals: Array = []
		for sid in state.systems.keys():
			if str((state.systems[sid] as Dictionary).get("owner", "")) == "neutral":
				neutrals.append(str(sid))
		if not neutrals.is_empty():
			return str(neutrals[int(state.rng.randi_range(0, neutrals.size() - 1))])
	if quest_kind == "recon_loiter":
		# Prefer a system adjacent to target empire or target_sys_id itself
		for sid in state.systems.keys():
			var s: Dictionary = state.systems[sid]
			if str(s.get("owner", "")) == target_faction and not bool(s.get("shipyard", false)):
				return str(sid)
		if target_sys_id != "" and state.systems.has(target_sys_id):
			return target_sys_id
	if target_sys_id != "" and state.systems.has(target_sys_id):
		return target_sys_id
	for sid in state.systems.keys():
		if str((state.systems[sid] as Dictionary).get("owner", "")) == target_faction:
			return str(sid)
	return "endicott"


static func stage_operation(state, faction_id: String, op_kind: String, target_faction: String, target_sys_id: String, funding_tier: String) -> Dictionary:
	if not OP_DEFS.has(op_kind) or not FUNDING_TIERS.has(funding_tier):
		return {"ok": false, "msg": "Invalid ONI operation or funding tier."}
	if not state.empires.has(faction_id):
		return {"ok": false, "msg": "Unknown empire."}
	var o := ensure_oni(state)
	var staged: Array = o["staged_ops"]
	if staged.size() >= MAX_STAGED_OPS:
		return {"ok": false, "msg": "ONI can manage at most %d active covert operations simultaneously." % MAX_STAGED_OPS}
	var op_def: Dictionary = OP_DEFS[op_kind]
	var clean_target_fac := target_faction
	var clean_target_sys := target_sys_id
	if op_kind == "syndicate_sweep":
		clean_target_fac = ""
		clean_target_sys = ""
	else:
		if clean_target_fac == "" or clean_target_fac == faction_id or not state.PLAYABLE_FACTIONS.has(clean_target_fac) or not state.empires.has(clean_target_fac):
			return {"ok": false, "msg": "Select a valid rival major empire to target."}
		if bool(op_def["needs_system"]):
			if not state.systems.has(clean_target_sys):
				return {"ok": false, "msg": "Select a valid target enemy star system."}
			var ts: Dictionary = state.systems[clean_target_sys]
			if str(ts.get("owner", "")) != clean_target_fac:
				return {"ok": false, "msg": "Target system must belong to the chosen rival empire."}
	var f_def: Dictionary = FUNDING_TIERS[funding_tier]
	var cost := float(f_def["cost_cr"])
	var emp: Dictionary = state.empires[faction_id]
	if float(emp["treasury"]) < cost:
		return {"ok": false, "msg": "Need %d Cr to fund this ONI operation." % roundi(cost)}
	emp["treasury"] = float(emp["treasury"]) - cost

	var oid_num := int(o["next_op_id"])
	o["next_op_id"] = oid_num + 1
	var q_kind := str(op_def["quest_kind"])
	var q_sys := _pick_quest_system(state, q_kind, clean_target_fac, clean_target_sys)
	var q_sys_name := str((state.systems.get(q_sys, {}) as Dictionary).get("name", q_sys))
	var tgt_name := str((state.FACTION_DEFS.get(clean_target_fac, {}) as Dictionary).get("name", "Frontier"))
	var q_desc := ""
	if q_kind == "trojan_capture":
		q_desc = "NAVAL PREP QUEST: Capture/destroy a %s merchant or supply convoy (or win a battle in %s space) for ONI Trojan Horse insertion!" % [tgt_name, tgt_name]
	elif q_kind == "recon_loiter":
		q_desc = "NAVAL PREP QUEST: Hold a friendly naval fleet in %s for %d days to map enemy encryption nets!" % [q_sys_name, int(RECON_LOITER_TARGET_DAYS)]
	else:
		q_desc = "NAVAL PREP QUEST: Send a friendly fleet to %s to extract ONI informants!" % q_sys_name

	var op := {
		"id": "oni_%d" % oid_num,
		"faction": faction_id,
		"op_kind": op_kind,
		"label": str(op_def["label"]),
		"target_faction": clean_target_fac,
		"target_sys_id": clean_target_sys,
		"funding_tier": funding_tier,
		"cost_cr": cost,
		"quest_kind": q_kind,
		"quest_sys_id": q_sys,
		"quest_desc": q_desc,
		"quest_progress": 0.0,
		"quest_target": RECON_LOITER_TARGET_DAYS if q_kind == "recon_loiter" else 1.0,
		"quest_deadline_day": float(state.day_float) + QUEST_DEADLINE_DAYS,
		"quest_completed": false,
		"quest_expired": false,
		"status": "staged", # "staged" | "executing"
		"exec_days_total": float(op_def.get("exec_days", 25.0)),
		"exec_days_left": float(op_def.get("exec_days", 25.0)),
		"force_succ_roll": -1,
		"force_risk_roll": -1,
	}
	staged.append(op)
	state.add_log("ONI OPERATION STAGED: %s (%s). %s (Deadline: %dd)" % [
		str(op["label"]), str(f_def["label"]), q_desc, int(QUEST_DEADLINE_DAYS)], "info")
	return {"ok": true, "op": op, "msg": "Staged %s! Complete the Naval Prep Quest within %dd for +%d%% success." % [
		str(op["label"]), int(QUEST_DEADLINE_DAYS), int(op_def["quest_bonus"])]}


static func abort_operation(state, op_id: String) -> Dictionary:
	var o := ensure_oni(state)
	var staged: Array = o["staged_ops"]
	for i in range(staged.size()):
		if str((staged[i] as Dictionary).get("id", "")) == op_id:
			var op: Dictionary = staged[i]
			staged.remove_at(i)
			var ref := roundi(float(op.get("cost_cr", 0.0)) * 0.50)
			var emp: Dictionary = state.empires[str(op["faction"])]
			emp["treasury"] = float(emp["treasury"]) + float(ref)
			return {"ok": true, "msg": "Aborted %s (+%d Cr unspent funds recovered)." % [str(op["label"]), ref]}
	return {"ok": false, "msg": "Operation not found."}


static func notify_trojan_capture(state, victim_faction: String) -> void:
	var o := ensure_oni(state)
	for item in (o["staged_ops"] as Array):
		var op: Dictionary = item
		if str(op.get("status", "staged")) == "executing":
			continue
		if bool(op.get("quest_completed", false)) or bool(op.get("quest_expired", false)):
			continue
		if str(op.get("quest_kind", "")) == "trojan_capture" and str(op.get("target_faction", "")) == victim_faction:
			op["quest_progress"] = float(op.get("quest_target", 1.0))
			op["quest_completed"] = true
			state.add_log("ONI QUEST COMPLETE: Captured %s vessel/IFF codes! Trojan Horse bonus locked in for %s!" % [
				str((state.FACTION_DEFS.get(victim_faction, {}) as Dictionary).get("short", victim_faction)), str(op["label"])], "econ")


static func step_days(state, dt_days: float) -> void:
	if dt_days <= 0.0:
		return
	var o := ensure_oni(state)
	var pf := str(state.player_faction)
	var completed_exec_ids: Array = []
	for item in (o["staged_ops"] as Array):
		var op: Dictionary = item
		if str(op.get("status", "staged")) == "executing":
			op["exec_days_left"] = float(op.get("exec_days_left", 0.0)) - dt_days
			if float(op["exec_days_left"]) <= 0.0:
				completed_exec_ids.append(str(op["id"]))
			continue
		if bool(op.get("quest_completed", false)) or bool(op.get("quest_expired", false)):
			continue
		if float(state.day_float) > float(op.get("quest_deadline_day", 0.0)):
			op["quest_expired"] = true
			state.add_log("ONI QUEST EXPIRED: Prep window closed for %s (operation can still run at base funded odds)." % str(op["label"]), "alert")
			continue
		var qk := str(op.get("quest_kind", ""))
		var q_sys := str(op.get("quest_sys_id", ""))
		var has_flt := false
		for flt_item in state.fleets_in_system(q_sys):
			if str((flt_item as Dictionary).get("faction", "")) == pf:
				has_flt = true
				break
		if has_flt:
			if qk == "courier_drop":
				op["quest_progress"] = 1.0
				op["quest_completed"] = true
				state.add_log("ONI QUEST COMPLETE: Naval detachment extracted ONI informants at %s! Bonus locked in for %s!" % [
					str((state.systems[q_sys] as Dictionary)["name"]), str(op["label"])], "econ")
			elif qk == "recon_loiter":
				op["quest_progress"] = minf(RECON_LOITER_TARGET_DAYS, float(op.get("quest_progress", 0.0)) + dt_days)
				if float(op["quest_progress"]) >= RECON_LOITER_TARGET_DAYS:
					op["quest_completed"] = true
					state.add_log("ONI QUEST COMPLETE: Electronic recon sweep of %s finished! Bonus locked in for %s!" % [
						str((state.systems[q_sys] as Dictionary)["name"]), str(op["label"])], "econ")
	for cid_e in completed_exec_ids:
		_finish_executing_operation(state, str(cid_e))


# Launch live covert infiltration phase (takes exec_days scaled by operation complexity!)
static func execute_operation(state, op_id: String, force_succ_roll: int = -1, force_risk_roll: int = -1) -> Dictionary:
	var o := ensure_oni(state)
	var staged: Array = o["staged_ops"]
	for item in staged:
		var op: Dictionary = item
		if str(op.get("id", "")) == op_id:
			if str(op.get("status", "staged")) == "executing":
				return {"ok": false, "msg": "Operation is already infiltrating target (%dd remaining)." % ceili(maxf(0.1, float(op.get("exec_days_left", 1.0))))}
			var odef: Dictionary = OP_DEFS.get(str(op.get("op_kind", "")), OP_DEFS["sabotage_munitions"])
			var dur := float(odef.get("exec_days", 25.0))
			op["status"] = "executing"
			op["exec_days_total"] = dur
			op["exec_days_left"] = dur
			op["force_succ_roll"] = force_succ_roll
			op["force_risk_roll"] = force_risk_roll
			var odds := compute_op_odds(state, op)
			state.add_log("ONI LAUNCHED: %s is underway (~%dd infiltration · %d%% odds)." % [str(op["label"]), roundi(dur), int(odds["success_pct"])], "info")
			return {"ok": true, "executing": true, "days": dur, "msg": "Launched %s (~%dd infiltration at %d%% odds)!" % [str(op["label"]), roundi(dur), int(odds["success_pct"])]}
	return {"ok": false, "msg": "Staged ONI operation not found."}


static func _finish_executing_operation(state, op_id: String) -> Dictionary:
	var o := ensure_oni(state)
	var staged: Array = o["staged_ops"]
	var idx := -1
	var op: Dictionary = {}
	for i in range(staged.size()):
		if str((staged[i] as Dictionary).get("id", "")) == op_id:
			idx = i
			op = staged[i]
			break
	if idx < 0:
		return {"ok": false, "msg": "Staged ONI operation not found."}
	staged.remove_at(idx)

	var odds := compute_op_odds(state, op)
	var succ_pct := int(odds["success_pct"])
	var risk_pct := int(odds["risk_pct"])
	var f_sr := int(op.get("force_succ_roll", -1))
	var f_rr := int(op.get("force_risk_roll", -1))
	var s_roll := f_sr if f_sr >= 0 else int(state.rng.randi_range(1, 100))
	var r_roll := f_rr if f_rr >= 0 else int(state.rng.randi_range(1, 100))
	var succeeded := s_roll <= succ_pct
	var blown := r_roll <= risk_pct
	var pf := str(op["faction"])
	var tf := str(op["target_faction"])
	var t_sys_id := str(op["target_sys_id"])
	var kind := str(op["op_kind"])
	var outcome_txt := ""

	if succeeded:
		if kind == "foul_sensors" and state.systems.has(t_sys_id):
			var ts_f: Dictionary = state.systems[t_sys_id]
			SensorNetSystemType.apply_sensor_fouling(state, t_sys_id, pf, SensorNetSystemType.DEFAULT_FOULING_DAYS)
			outcome_txt = "SUCCESS: ONI operatives fouled %s's early-warning sensor net (%d-day stealth entry window active)!" % [str(ts_f["name"]), int(SensorNetSystemType.DEFAULT_FOULING_DAYS)]
		elif kind == "sabotage_munitions" and state.systems.has(t_sys_id):
			var ts: Dictionary = state.systems[t_sys_id]
			var v_emp: Dictionary = state.empires.get(tf, {})
			var raw := int(state.rng.randi_range(200, 360))
			var hit := 0
			if not v_emp.is_empty():
				hit = BuLogType.take_empire_missiles(v_emp, "standard", raw)
				if hit < raw:
					for mt_o in ["extended", "stealth", "ew", "probe"]:
						if hit >= raw:
							break
						hit += BuLogType.take_empire_missiles(v_emp, mt_o, raw - hit)
			else:
				hit = raw
			ts["raid_msl_months"] = 4
			outcome_txt = "SUCCESS: ONI saboteurs detonated %s munitions bunkers (-%d enemy missiles, -50%% output for 4 mo)!" % [str(ts["name"]), hit]
		elif kind == "sabotage_spares" and state.systems.has(t_sys_id):
			var ts2: Dictionary = state.systems[t_sys_id]
			var v_emp2: Dictionary = state.empires.get(tf, {})
			var raw2 := int(state.rng.randi_range(55, 100))
			var hit2 := mini(int(v_emp2.get("spares", raw2)), raw2)
			if not v_emp2.is_empty():
				v_emp2["spares"] = maxi(0, int(v_emp2["spares"]) - raw2)
			ts2["raid_spr_months"] = 4
			outcome_txt = "SUCCESS: ONI saboteurs crippled %s spares & gantries (-%d spares, -50%% spares & -35%% yard speed for 4 mo)!" % [str(ts2["name"]), hit2]
		elif kind == "steal_research":
			var p_emp: Dictionary = state.empires[pf]
			var p_br: Dictionary = BuResType.ensure_empire_bures(p_emp, pf)
			var inv: Dictionary = p_br["invested"]
			var lvls: Dictionary = p_br["levels"]
			var unmaxed: Array = []
			for fk in BuResType.FIELD_ORDER:
				if int(lvls.get(fk, 0)) < BuResType.MAX_LEVEL:
					unmaxed.append(str(fk))
			if not unmaxed.is_empty():
				var pick_f := str(unmaxed[int(state.rng.randi_range(0, unmaxed.size() - 1))])
				inv[pick_f] = float(inv.get(pick_f, 0.0)) + 160.0
				var flbl := str((BuResType.FIELD_DEFS[pick_f] as Dictionary)["label"])
				outcome_txt = "SUCCESS: ONI exfiltrated rival R&D schematics — major breakthrough momentum added to %s!" % flbl
			else:
				p_emp["treasury"] = float(p_emp["treasury"]) + 120.0
				p_emp["approval"] = clampf(float(p_emp["approval"]) + 1.0, 5.0, 100.0)
				outcome_txt = "SUCCESS: ONI exfiltrated rival R&D schematics — all BuRes fields already mastered, licensed commercial patents (+120 Cr, +1%% Gov Approval)!"
		elif kind == "intel_intercept":
			FogOfWarType.grant_oni_intercept(state, pf, tf, "", FogOfWarType.INTERCEPT_DURATION_DAYS)
			var tf_lbl := str((state.FACTION_DEFS.get(tf, {}) as Dictionary).get("short", tf.to_upper()))
			outcome_txt = "SUCCESS: ONI tapped %s naval traffic & FTL relays — all %s fleets, convoys & PAX shuttles revealed for %d days!" % [tf_lbl, tf_lbl, roundi(FogOfWarType.INTERCEPT_DURATION_DAYS)]
		elif kind == "syndicate_sweep":
			var found_name := ""
			for sid in state.systems.keys():
				var s: Dictionary = state.systems[sid]
				if bool(s.get("pirate_base_alive", false)) and not bool(s.get("den_discovered", false)):
					s["den_discovered"] = true
					found_name = str(s["name"])
					break
			if found_name != "":
				outcome_txt = "SUCCESS: ONI Syndicate Sweep unmasked a hidden Pirate Base in %s!" % found_name
			else:
				var p_emp3: Dictionary = state.empires[pf]
				p_emp3["approval"] = clampf(float(p_emp3["approval"]) + 3.0, 5.0, 100.0)
				generate_monthly_dossiers(state)
				outcome_txt = "SUCCESS: ONI disrupted frontier smuggling rings (+3%% Gov Approval & refreshed sector dossiers)."
	else:
		outcome_txt = "FAILED: ONI operatives could not complete %s (%d%% odds)." % [str(op["label"]), succ_pct]

	var retaliation_txt := ""
	if blown and tf != "" and state.empires.has(tf):
		DiplomacyType.adjust_relation(state, pf, tf, -25)
		retaliation_txt = " COVER BLOWN (-25 Relations with %s)!" % str((state.FACTION_DEFS[tf] as Dictionary)["short"])
		# Enemy counter-intelligence retaliation strike against a player border depot!
		var p_systems: Array = []
		for sid in state.systems.keys():
			if str((state.systems[sid] as Dictionary).get("owner", "")) == pf:
				p_systems.append(str(sid))
		if not p_systems.is_empty():
			var hit_sid := str(p_systems[int(state.rng.randi_range(0, p_systems.size() - 1))])
			var hs: Dictionary = state.systems[hit_sid]
			var p_emp4: Dictionary = state.empires[pf]
			var raw_ret := int(state.rng.randi_range(120, 220))
			var lost_m := BuLogType.take_empire_missiles(p_emp4, "standard", raw_ret)
			if lost_m < raw_ret:
				for mt_c in ["extended", "stealth", "ew", "probe"]:
					if lost_m >= raw_ret:
						break
					lost_m += BuLogType.take_empire_missiles(p_emp4, mt_c, raw_ret - lost_m)
			hs["raid_msl_months"] = maxi(int(hs.get("raid_msl_months", 0)), 2)
			retaliation_txt += " Enemy counter-intel retaliated at %s (-%d missiles, 2 mo output hit)!" % [str(hs["name"]), lost_m]

	var full_msg := outcome_txt + retaliation_txt
	var hist: Array = o["history"]
	hist.push_front({"date": str(state.date_string()), "text": full_msg, "success": succeeded, "blown": blown})
	if hist.size() > 16:
		hist.resize(16)
	state.add_log("ONI REPORT: %s" % full_msg, "alert" if blown else ("econ" if succeeded else "info"))
	if succeeded:
		MinorPolitiesType.notify_event(state, pf, "oni_op")
	return {"ok": true, "success": succeeded, "blown": blown, "msg": full_msg}


static func monthly_tick(state) -> void:
	generate_monthly_dossiers(state)


static func sanitize_state(state, d: Dictionary) -> void:
	var raw = d.get("oni", {})
	if typeof(raw) == TYPE_DICTIONARY and not (raw as Dictionary).is_empty():
		state.oni = (raw as Dictionary).duplicate(true)
	else:
		state.oni = {}
	var o := ensure_oni(state)
	var clean_ops: Array = []
	var fallback_sys := "endicott" if state.systems.has("endicott") else (str(state.systems.keys()[0]) if not state.systems.is_empty() else "")
	for op_item in (o["staged_ops"] as Array):
		if typeof(op_item) != TYPE_DICTIONARY:
			continue
		var op: Dictionary = op_item
		op["cost_cr"] = clampf(float(op.get("cost_cr", 0.0)), 0.0, 2000.0)
		op["exec_days_left"] = clampf(float(op.get("exec_days_left", 0.0)), 0.0, 120.0)
		op["exec_days_total"] = clampf(float(op.get("exec_days_total", 25.0)), 1.0, 120.0)
		op["quest_progress"] = maxf(0.0, float(op.get("quest_progress", 0.0)))
		op["force_succ_roll"] = -1
		op["force_risk_roll"] = -1
		var qsid := str(op.get("quest_sys_id", ""))
		if not state.systems.has(qsid):
			op["quest_sys_id"] = fallback_sys
		if str(op.get("op_kind", "")) == "syndicate_sweep":
			op["target_faction"] = ""
			op["target_sys_id"] = ""
		clean_ops.append(op)
	o["staged_ops"] = clean_ops
	if (o["dossiers"] as Dictionary).is_empty():
		generate_monthly_dossiers(state)
