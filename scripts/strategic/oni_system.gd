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
const DomesticFactionsType = preload("res://scripts/strategic/domestic_factions.gd")
const PirateOpsType = preload("res://scripts/strategic/pirate_ops.gd")
const EmpireIdentityType = preload("res://scripts/strategic/empire_identity.gd")
const SystemOrreryDataType = preload("res://scripts/strategic/system_orrery_data.gd")
const OfficerMoraleType = preload("res://scripts/strategic/officer_morale.gd")

const MAX_STAGED_OPS := 2
const COURIER_IN_SYSTEM_SPEED := 135.0
const COURIER_DOCK_RADIUS := 14.0
const QUEST_DEADLINE_DAYS := 55.0
const RECON_LOITER_TARGET_DAYS := 5.0
const RECON_BEACON_COST_CR := 90
const RECON_BEACON_BASE_SLOTS := 2
const RECON_BEACON_UPKEEP_CR := 6
const SIGHTING_MAX_AGE_DAYS := 21.0

const FUNDING_ORDER := ["standard", "heavy", "black"]
const FUNDING_TIERS := {
	"standard": {"label": "Standard (120 Cr)", "cost_cr": 120, "success_bonus": 0, "risk_reduce": 0},
	"heavy": {"label": "Heavy (240 Cr · +12% / -10% Risk)", "cost_cr": 240, "success_bonus": 12, "risk_reduce": 10},
	"black": {"label": "Black-Budget (380 Cr · +22% / -18% Risk)", "cost_cr": 380, "success_bonus": 22, "risk_reduce": 18},
}


static func op_cost_for(faction_id: String, funding_tier: String) -> int:
	var f_def: Dictionary = FUNDING_TIERS.get(funding_tier, FUNDING_TIERS["standard"])
	return roundi(float(f_def.get("cost_cr", 120)) * EmpireIdentityType.get_float(faction_id, "oni_cost_mult", 1.0))


static func funding_tier_label(faction_id: String, funding_tier: String) -> String:
	var f_def: Dictionary = FUNDING_TIERS.get(funding_tier, FUNDING_TIERS["standard"])
	var c: int = op_cost_for(faction_id, funding_tier)
	var sb: int = int(f_def.get("success_bonus", 0))
	var rr: int = int(f_def.get("risk_reduce", 0))
	var base_name: String = "Standard" if funding_tier == "standard" else ("Heavy" if funding_tier == "heavy" else "Black-Budget")
	if sb == 0 and rr == 0:
		return "%s (%d Cr)" % [base_name, c]
	return "%s (%d Cr · +%d%% / -%d%% Risk)" % [base_name, c, sb, rr]

# Build 143: Upgradeable ONI Institutional Directorates (Levels 0..3)
const MAX_CAP_LEVEL := 3
const CAP_ORDER := ["sigint", "deep_cover", "counter_intel", "black_ops"]
const CAP_DEFS := {
	"sigint": {
		"label": "SIGINT & FTL Recon Nets",
		"costs": [220, 420, 680],
		"desc": "Shrinks intel dossier error band (-4%/lv) and extends Traffic Intercept & Sensor Fouling duration (+20%/lv).",
	},
	"deep_cover": {
		"label": "Deep-Cover Station Chiefs",
		"costs": [240, 460, 740],
		"desc": "Adds +5% op success/lv, unlocks False-Flag Lure & Turn Rival Officer at Lv 1 (enemy Admiral at Lv 2), and expands concurrent op slots (+1 at Lv 1, +2 at Lv 3).",
	},
	"counter_intel": {
		"label": "Counter-Intelligence Directorate",
		"costs": [200, 380, 620],
		"desc": "Cuts cover-blown risk (-6%/lv) and mitigates enemy counter-intel retaliation damage & diplomatic blowback (-25%/lv).",
	},
	"black_ops": {
		"label": "Black-Ops & Covert Action Directorate",
		"costs": [260, 500, 800],
		"desc": "Adds +6% sabotage/black-ops success & -12% op duration per level; unlocks Slipway Sabotage & Parliamentary Pressure at Lv 1.",
	},
}

const MESA_PURGE_COST_CR := 110.0
const MESA_MAX_CELLS := 3
const MESA_CELL_ORDER := ["manpower_cell", "diplomatic_provocateur", "whisper_campaign", "yard_mole"]
const MESA_CELL_DEFS := {
	"manpower_cell": {
		"label": "Manpower/Jessyk Smuggling Ring",
		"effect": "-14 Cr/mo trade siphon & frontier unrest",
	},
	"diplomatic_provocateur": {
		"label": "Alignment Diplomatic Provocateur",
		"effect": "-2 Relations/mo with target major power",
	},
	"whisper_campaign": {
		"label": "Parliamentary Whisper Cell",
		"effect": "-2% Loyalty/mo on infiltrated Coalition Bloc",
	},
	"yard_mole": {
		"label": "Drydock Telemetry Mole",
		"effect": "-4 Spares/mo & covert BuRes/BuShips telemetry leak",
	},
}

const OP_ORDER := ["intel_intercept", "foul_sensors", "sabotage_munitions", "sabotage_spares", "slipway_sabotage", "steal_research", "false_flag_lure", "parliamentary_pressure", "syndicate_sweep", "mesa_counter_sweep", "tech_counter_leak", "fleet_vetting", "turn_officer"]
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
	"slipway_sabotage": {
		"label": "Shipyard Slipway Sabotage [Black-Ops Lv 1]",
		"base_success": 46,
		"base_risk": 40,
		"exec_days": 30.0,
		"quest_kind": "trojan_capture",
		"quest_bonus": 26,
		"quest_risk_reduce": 22,
		"needs_system": true,
		"req_cap": "black_ops",
		"req_level": 1,
		"desc": "Disable heavy slipway cranes & fusion welders in an enemy system, delaying active hull builds (+45d) and imposing -50% yard throughput for 6 mo (30d op).",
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
	"false_flag_lure": {
		"label": "False-Flag Diplomatic Lure [Deep-Cover Lv 1]",
		"base_success": 52,
		"base_risk": 32,
		"exec_days": 22.0,
		"quest_kind": "courier_drop",
		"quest_bonus": 24,
		"quest_risk_reduce": 18,
		"needs_system": false,
		"req_cap": "deep_cover",
		"req_level": 1,
		"desc": "Stage forged border provocations implicating the target empire, degrading their diplomatic relations with other rival powers (-18 Relations; 22d op).",
	},
	"parliamentary_pressure": {
		"label": "Parliamentary & Media Pressure [Black-Ops Lv 1]",
		"base_success": 54,
		"base_risk": 28,
		"exec_days": 20.0,
		"quest_kind": "courier_drop",
		"quest_bonus": 22,
		"quest_risk_reduce": 16,
		"needs_system": false,
		"req_cap": "black_ops",
		"req_level": 1,
		"desc": "Leak naval procurement scandals inside the target empire (-12% enemy Gov Approval, +5% your Gov Approval; 20d op).",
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
	"mesa_counter_sweep": {
		"label": "Mesan Alignment Counter-Sweep",
		"base_success": 60,
		"base_risk": 16,
		"exec_days": 18.0,
		"quest_kind": "courier_drop",
		"quest_bonus": 24,
		"quest_risk_reduce": 12,
		"needs_system": false,
		"desc": "Track Manpower Inc. & Jessyk cutouts to neutralize an active Mesan Shadow Cell, gain +22% Alignment Exposure, and seize 80–160 Cr in covert slush funds (18d op).",
	},
	"tech_counter_leak": {
		"label": "ONI Disinformation & Mole Hunt [Counter-Intel Lv 1]",
		"base_success": 58,
		"base_risk": 18,
		"exec_days": 20.0,
		"quest_kind": "recon_loiter",
		"quest_bonus": 24,
		"quest_risk_reduce": 14,
		"needs_system": false,
		"req_cap": "counter_intel",
		"req_level": 1,
		"desc": "Feed poisoned fire-control telemetry to rival spies: purges any Drydock Telemetry Mole, gains +15% Alignment Exposure, and advances BuRes Naval Sensors progress (20d op).",
	},
	"fleet_vetting": {
		"label": "ONI Fleet Security Vetting (Mole Sweep)",
		"base_success": 68,
		"base_risk": 8,
		"exec_days": 14.0,
		"quest_kind": "courier_drop",
		"quest_bonus": 20,
		"quest_risk_reduce": 6,
		"needs_system": false,
		"desc": "Audit officer comms, financial records, and encrypted logs across your fleet to unmask undercover foreign spies, Mesan sleepers, and traitors for arrest in BuPers (14d op).",
	},
	"turn_officer": {
		"label": "Turn Rival Naval Officer [Deep-Cover Lv 1]",
		"base_success": 50,
		"base_risk": 30,
		"exec_days": 24.0,
		"quest_kind": "recon_loiter",
		"quest_bonus": 24,
		"quest_risk_reduce": 16,
		"needs_system": false,
		"req_cap": "deep_cover",
		"req_level": 1,
		"desc": "Recruit a disaffected rival CO or Flag Officer (Admirals at Deep-Cover Lv 2) to leak enemy fleet movements directly to your Star Map (24d op).",
	},
}


static func ensure_oni(state) -> Dictionary:
	if typeof(state.oni) != TYPE_DICTIONARY or state.oni.is_empty():
		state.oni = {
			"next_op_id": 1,
			"staged_ops": [],
			"dossiers": {},
			"history": [],
			"capabilities": {"sigint": 0, "deep_cover": 0, "counter_intel": 0, "black_ops": 0},
			"dossier_unread": false,
			"comms_mode": "radio",
			"pending_couriers": [],
			"pending_radio_orders": [],
			"next_radio_id": 1,
			"recon_beacons": {},
			"fleet_sightings": {},
		}
	var o: Dictionary = state.oni
	o["next_op_id"] = maxi(1, int(o.get("next_op_id", 1)))
	if not o.has("staged_ops") or typeof(o["staged_ops"]) != TYPE_ARRAY:
		o["staged_ops"] = []
	if not o.has("dossiers") or typeof(o["dossiers"]) != TYPE_DICTIONARY:
		o["dossiers"] = {}
	if not o.has("history") or typeof(o["history"]) != TYPE_ARRAY:
		o["history"] = []
	if not o.has("capabilities") or typeof(o["capabilities"]) != TYPE_DICTIONARY:
		o["capabilities"] = {}
	var caps: Dictionary = o["capabilities"]
	for ck in CAP_ORDER:
		caps[ck] = clampi(int(caps.get(ck, 0)), 0, MAX_CAP_LEVEL)
	o["dossier_unread"] = bool(o.get("dossier_unread", false))
	var cm: String = str(o.get("comms_mode", "radio"))
	if cm != "radio" and cm != "messenger":
		cm = "radio"
	o["comms_mode"] = cm
	if not o.has("pending_couriers") or typeof(o["pending_couriers"]) != TYPE_ARRAY:
		o["pending_couriers"] = []
	if not o.has("pending_radio_orders") or typeof(o["pending_radio_orders"]) != TYPE_ARRAY:
		o["pending_radio_orders"] = []
	o["next_radio_id"] = maxi(1, int(o.get("next_radio_id", 1)))
	if not o.has("recon_beacons") or typeof(o["recon_beacons"]) != TYPE_DICTIONARY:
		o["recon_beacons"] = {}
	if not o.has("fleet_sightings") or typeof(o["fleet_sightings"]) != TYPE_DICTIONARY:
		o["fleet_sightings"] = {}
	if not o.has("mole_alerts") or typeof(o["mole_alerts"]) != TYPE_DICTIONARY:
		o["mole_alerts"] = {}
	ensure_mesa_shadow(state, o)
	return o


static func ensure_mesa_shadow(state, oni_dict: Dictionary = {}) -> Dictionary:
	var o: Dictionary = oni_dict if not oni_dict.is_empty() else (state.oni if (state != null and typeof(state.oni) == TYPE_DICTIONARY) else {})
	if not o.has("mesa_shadow") or typeof(o["mesa_shadow"]) != TYPE_DICTIONARY:
		var base_threat: float = 20.0
		if state != null:
			var sy: int = int(state.start_year)
			if sy >= 1921:
				base_threat = 60.0
			elif sy >= 1919:
				base_threat = 42.0
			elif sy <= 1900:
				base_threat = 12.0
		o["mesa_shadow"] = {
			"threat": base_threat,
			"exposure": 0.0,
			"cells": [],
			"cells_purged": 0,
			"alignment_exposed": false,
			"last_infil_month": -1,
			"next_cell_id": 1,
		}
	var ms: Dictionary = o["mesa_shadow"] as Dictionary
	ms["threat"] = clampf(float(ms.get("threat", 20.0)), 0.0, 100.0)
	ms["exposure"] = clampf(float(ms.get("exposure", 0.0)), 0.0, 100.0)
	ms["cells_purged"] = maxi(0, int(ms.get("cells_purged", 0)))
	ms["alignment_exposed"] = bool(ms.get("alignment_exposed", false)) or float(ms["exposure"]) >= 100.0
	ms["last_infil_month"] = int(ms.get("last_infil_month", -1))
	ms["next_cell_id"] = maxi(1, int(ms.get("next_cell_id", 1)))
	if not ms.has("cells") or typeof(ms["cells"]) != TYPE_ARRAY:
		ms["cells"] = []
	var orig_cells: Array = ms["cells"] as Array
	var needs_rebuild: bool = orig_cells.size() > MESA_MAX_CELLS
	var clean_cells: Array = []
	for c_item in orig_cells:
		if typeof(c_item) != TYPE_DICTIONARY:
			needs_rebuild = true
			continue
		var cd: Dictionary = c_item as Dictionary
		var ckind: String = str(cd.get("kind", "manpower_cell"))
		if not MESA_CELL_DEFS.has(ckind):
			needs_rebuild = true
			continue
		cd["kind"] = ckind
		cd["id"] = str(cd.get("id", "mesa_%d" % int(ms["next_cell_id"])))
		cd["label"] = str(cd.get("label", (MESA_CELL_DEFS[ckind] as Dictionary)["label"]))
		cd["target_id"] = str(cd.get("target_id", ""))
		cd["target_name"] = str(cd.get("target_name", "Sector"))
		cd["detected"] = bool(cd.get("detected", false))
		cd["planted_day"] = float(cd.get("planted_day", 0.0))
		clean_cells.append(cd)
		if clean_cells.size() >= MESA_MAX_CELLS:
			break
	if needs_rebuild:
		ms["cells"] = clean_cells
	return ms


static func _add_mesa_exposure(state, ms: Dictionary, delta: float) -> String:
	var was_exp: bool = bool(ms.get("alignment_exposed", false))
	ms["exposure"] = clampf(float(ms.get("exposure", 0.0)) + delta, 0.0, 100.0)
	if not was_exp and float(ms["exposure"]) >= 100.0:
		ms["alignment_exposed"] = true
		ms["threat"] = maxf(8.0, float(ms.get("threat", 20.0)) * 0.5)
		var pf: String = str(state.player_faction)
		for other_raw in state.PLAYABLE_FACTIONS:
			var ofac: String = str(other_raw)
			if ofac != pf and state.empires.has(ofac):
				DiplomacyType.adjust_relation(state, pf, ofac, 12)
		if state.empires.has(pf):
			var p_emp: Dictionary = state.empires[pf] as Dictionary
			p_emp["approval"] = clampf(float(p_emp.get("approval", 60.0)) + 6.0, 5.0, 100.0)
		var expo_msg: String = "MESAN ALIGNMENT EXPOSED (100%%): ONI published verified Alignment dossiers to rival capitals (+12 Relations with major powers, +6%% Gov Approval, Mesan infiltration rate halved)!"
		state.add_log(expo_msg, "intel")
		return " " + expo_msg
	return ""


static func mesa_purge_cost(state) -> float:
	var ci_lv: int = capability_level(state, "counter_intel")
	return 85.0 if ci_lv >= 2 else MESA_PURGE_COST_CR


static func mesa_status_summary(state) -> Dictionary:
	if state == null:
		return {"threat": 0.0, "exposure": 0.0, "alignment_exposed": false, "active_cells": 0, "detected_cells": [], "cells_purged": 0, "diplomatic_cells": [], "political_cells": [], "purge_cost_cr": MESA_PURGE_COST_CR}
	var o: Dictionary = ensure_oni(state)
	var ms: Dictionary = ensure_mesa_shadow(state, o)
	var cells: Array = ms["cells"] as Array
	var det: Array = []
	var dip_c: Array = []
	var pol_c: Array = []
	for c_item in cells:
		var cd: Dictionary = c_item as Dictionary
		if bool(cd.get("detected", false)):
			det.append(cd)
			var ck: String = str(cd.get("kind", ""))
			if ck == "diplomatic_provocateur":
				dip_c.append(cd)
			elif ck == "whisper_campaign":
				pol_c.append(cd)
	return {
		"threat": float(ms.get("threat", 20.0)),
		"exposure": float(ms.get("exposure", 0.0)),
		"alignment_exposed": bool(ms.get("alignment_exposed", false)),
		"active_cells": cells.size(),
		"detected_cells": det,
		"cells_purged": int(ms.get("cells_purged", 0)),
		"diplomatic_cells": dip_c,
		"political_cells": pol_c,
		"purge_cost_cr": mesa_purge_cost(state),
	}


static func purge_mesa_cell(state, faction_id: String, cell_id: String = "", free_op: bool = false) -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid empire."}
	var o: Dictionary = ensure_oni(state)
	var ms: Dictionary = ensure_mesa_shadow(state, o)
	var cells: Array = ms["cells"] as Array
	var pick_idx: int = -1
	for i in range(cells.size()):
		var cd: Dictionary = cells[i] as Dictionary
		if cell_id != "" and str(cd.get("id", "")) == cell_id:
			pick_idx = i
			break
		if cell_id == "" and (free_op or bool(cd.get("detected", false))):
			pick_idx = i
			break
	if pick_idx < 0:
		return {"ok": false, "msg": "No detected Mesan Shadow Cells active to purge."}
	var cost: float = 0.0 if free_op else mesa_purge_cost(state)
	var emp: Dictionary = state.empires[faction_id] as Dictionary
	if cost > 0.0 and float(emp.get("treasury", 0.0)) < cost:
		return {"ok": false, "msg": "Need %d Cr for ONI counter-intel raid." % roundi(cost)}
	if cost > 0.0:
		emp["treasury"] = float(emp["treasury"]) - cost
	var removed: Dictionary = cells[pick_idx] as Dictionary
	cells.remove_at(pick_idx)
	ms["cells_purged"] = int(ms.get("cells_purged", 0)) + 1
	ms["threat"] = maxf(6.0, float(ms.get("threat", 20.0)) - 10.0)
	var exp_gain: float = 22.0 if free_op else 18.0
	var expo_note: String = _add_mesa_exposure(state, ms, exp_gain)
	var msg: String = "ONI COUNTER-INTEL: Neutralized %s (%s) — +%d%% Alignment Exposure!%s" % [
		str(removed.get("label", "Mesan Cell")), str(removed.get("target_name", "Sector")), roundi(exp_gain), expo_note]
	if not free_op:
		state.add_log(msg, "intel")
	return {"ok": true, "msg": msg, "cell": removed}


static func _spawn_mesa_cell(state, ms: Dictionary) -> Dictionary:
	var pf: String = str(state.player_faction)
	var cells: Array = ms["cells"] as Array
	if cells.size() >= MESA_MAX_CELLS:
		return {}
	var kind_pick: String = str(MESA_CELL_ORDER[int(state.rng.randi_range(0, MESA_CELL_ORDER.size() - 1))])
	var tgt_id: String = ""
	var tgt_name: String = "Frontier Sector"
	if kind_pick == "diplomatic_provocateur":
		var rivals: Array = []
		for r_raw in state.PLAYABLE_FACTIONS:
			var rf: String = str(r_raw)
			if rf != pf and state.empires.has(rf):
				rivals.append(rf)
		if not rivals.is_empty():
			tgt_id = str(rivals[int(state.rng.randi_range(0, rivals.size() - 1))])
			tgt_name = str((state.FACTION_DEFS.get(tgt_id, {}) as Dictionary).get("short", tgt_id.to_upper())) + " Embassy"
	elif kind_pick == "whisper_campaign":
		var df: Dictionary = DomesticFactionsType.ensure_empire_factions(state, pf)
		var blocs: Dictionary = df.get("blocs", {}) as Dictionary
		var b_keys: Array = DomesticFactionsType.BLOC_ORDER
		tgt_id = str(b_keys[int(state.rng.randi_range(0, b_keys.size() - 1))])
		var b_full: String = str((blocs.get(tgt_id, {}) as Dictionary).get("name", tgt_id.capitalize()))
		var pi: int = b_full.find(" (")
		tgt_name = b_full.substr(0, pi) if pi > 0 else b_full
	else:
		var my_sys: Array = []
		var my_yards: Array = []
		for sid_raw in state.systems.keys():
			var sid: String = str(sid_raw)
			var sd: Dictionary = state.systems[sid] as Dictionary
			if str(sd.get("owner", "")) == pf:
				my_sys.append(sid)
				if bool(sd.get("shipyard", false)):
					my_yards.append(sid)
		var pool: Array = my_yards if (kind_pick == "yard_mole" and not my_yards.is_empty()) else my_sys
		if not pool.is_empty():
			tgt_id = str(pool[int(state.rng.randi_range(0, pool.size() - 1))])
			tgt_name = str((state.systems[tgt_id] as Dictionary).get("name", tgt_id))
	var cid_n: int = int(ms.get("next_cell_id", 1))
	ms["next_cell_id"] = cid_n + 1
	var ci_lv: int = capability_level(state, "counter_intel")
	var det_on_entry: bool = int(state.rng.randi_range(1, 100)) <= (35 + ci_lv * 20)
	var cell: Dictionary = {
		"id": "mesa_%d" % cid_n,
		"kind": kind_pick,
		"label": str((MESA_CELL_DEFS[kind_pick] as Dictionary)["label"]),
		"target_id": tgt_id,
		"target_name": tgt_name,
		"detected": det_on_entry,
		"planted_day": float(state.day_float),
	}
	(ms["cells"] as Array).append(cell)
	if det_on_entry:
		state.add_log("ONI SHADOW ALERT: Detected %s operating in %s! Purge in ONI or run a Mesan Counter-Sweep." % [str(cell["label"]), tgt_name], "alert")
	return cell


static func _step_mesa_monthly(state) -> void:
	if state == null:
		return
	var o: Dictionary = ensure_oni(state)
	var ms: Dictionary = ensure_mesa_shadow(state, o)
	var pf: String = str(state.player_faction)
	if not state.empires.has(pf):
		return
	var p_emp: Dictionary = state.empires[pf] as Dictionary
	var ci_lv: int = capability_level(state, "counter_intel")
	var cells: Array = ms["cells"] as Array
	# 1. Apply active cell penalties & roll Counter-Intel detection on hidden cells
	for c_item in cells:
		var cd: Dictionary = c_item as Dictionary
		var ck: String = str(cd.get("kind", "manpower_cell"))
		var tid: String = str(cd.get("target_id", ""))
		if ck == "manpower_cell":
			p_emp["treasury"] = maxf(0.0, float(p_emp.get("treasury", 0.0)) - 14.0)
		elif ck == "diplomatic_provocateur" and tid != "" and state.empires.has(tid):
			DiplomacyType.adjust_relation(state, pf, tid, -2)
		elif ck == "whisper_campaign" and tid != "":
			var df: Dictionary = DomesticFactionsType.ensure_empire_factions(state, pf)
			var blocs: Dictionary = df.get("blocs", {}) as Dictionary
			if blocs.has(tid):
				var bd: Dictionary = blocs[tid] as Dictionary
				bd["loyalty"] = clampf(float(bd.get("loyalty", 70.0)) - 2.0, 5.0, 100.0)
		elif ck == "yard_mole":
			p_emp["spares"] = maxi(0, int(p_emp.get("spares", 0)) - 4)
		if not bool(cd.get("detected", false)):
			var det_roll: int = int(state.rng.randi_range(1, 100))
			if det_roll <= (30 + ci_lv * 22):
				cd["detected"] = true
				state.add_log("ONI COUNTER-INTEL: Unmasked covert %s in %s! Purge in ONI to stop ongoing damage." % [str(cd["label"]), str(cd["target_name"])], "alert")
	# 2. Drift Shadow Threat upward during wartime; roll organic cell infiltration every >= 2 months
	var at_war: bool = _faction_at_war(state, pf)
	var drift: float = (2.5 if at_war else 1.0) * (0.5 if bool(ms["alignment_exposed"]) else 1.0)
	ms["threat"] = clampf(float(ms["threat"]) + drift, 5.0, 100.0)
	var cur_m: int = int(state.last_month_tick)
	var last_m: int = int(ms.get("last_infil_month", -1))
	if cur_m >= 2 and (cur_m - last_m) >= 2 and cells.size() < MESA_MAX_CELLS:
		var infil_pct: float = (14.0 + float(ms["threat"]) * 0.28) - float(ci_lv) * 10.0
		if bool(ms["alignment_exposed"]):
			infil_pct *= 0.5
		infil_pct = clampf(infil_pct, 5.0, 48.0)
		if float(state.rng.randi_range(1, 100)) <= infil_pct:
			ms["last_infil_month"] = cur_m
			if ci_lv >= 2 and int(state.rng.randi_range(1, 100)) <= (18 + ci_lv * 10):
				var exp_msg: String = _add_mesa_exposure(state, ms, 8.0)
				state.add_log("ONI COUNTER-INTEL FOIL: Intercepted a Mesan Alignment infiltration attempt (+8%% Exposure)!%s" % exp_msg, "intel")
			else:
				_spawn_mesa_cell(state, ms)


static func capability_level(state, cap_id: String) -> int:
	var o := ensure_oni(state)
	var caps: Dictionary = o["capabilities"]
	return clampi(int(caps.get(cap_id, 0)), 0, MAX_CAP_LEVEL)


static func max_concurrent_ops(state) -> int:
	var dc := capability_level(state, "deep_cover")
	return MAX_STAGED_OPS + (2 if dc >= 3 else (1 if dc >= 1 else 0))


static func upgrade_capability(state, faction_id: String, cap_id: String) -> Dictionary:
	if not CAP_DEFS.has(cap_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Unknown ONI directorate or empire."}
	var o := ensure_oni(state)
	var caps: Dictionary = o["capabilities"]
	var cur_lv := clampi(int(caps.get(cap_id, 0)), 0, MAX_CAP_LEVEL)
	if cur_lv >= MAX_CAP_LEVEL:
		return {"ok": false, "msg": "Directorate is already at maximum Level %d." % MAX_CAP_LEVEL}
	var cdef: Dictionary = CAP_DEFS[cap_id]
	var cost := float((cdef["costs"] as Array)[cur_lv])
	var emp: Dictionary = state.empires[faction_id]
	if float(emp.get("treasury", 0.0)) < cost:
		return {"ok": false, "msg": "Need %d Cr to upgrade %s to Level %d." % [roundi(cost), str(cdef["label"]), cur_lv + 1]}
	emp["treasury"] = float(emp["treasury"]) - cost
	caps[cap_id] = cur_lv + 1
	if cap_id == "sigint":
		generate_monthly_dossiers(state)
	var msg := "ONI UPGRADE: %s expanded to Level %d (-%d Cr)." % [str(cdef["label"]), cur_lv + 1, roundi(cost)]
	state.add_log(msg, "econ")
	return {"ok": true, "level": cur_lv + 1, "msg": msg}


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


static func max_recon_beacons(state) -> int:
	return RECON_BEACON_BASE_SLOTS + capability_level(state, "sigint")


static func has_recon_beacon(state, viewer_faction: String, sys_id: String) -> bool:
	if state == null or sys_id == "":
		return false
	var o: Dictionary = ensure_oni(state)
	var beacons: Dictionary = o["recon_beacons"]
	if not beacons.has(sys_id):
		return false
	var bd: Dictionary = beacons[sys_id] as Dictionary
	return str(bd.get("faction", "")) == viewer_faction


static func beacon_monthly_compromise_pct(state, sys_id: String) -> int:
	if state == null or not state.systems.has(sys_id):
		return 10
	var sys: Dictionary = state.systems[sys_id]
	var owner: String = str(sys.get("owner", ""))
	var base_risk: int = 4 if (owner == "" or owner == "neutral") else 14
	var net_tier: int = int(sys.get("sensor_net_tier", 0))
	var ci_lv: int = capability_level(state, "counter_intel")
	var sig_lv: int = capability_level(state, "sigint")
	return clampi(base_risk + net_tier * 4 - ci_lv * 3 - sig_lv * 2, 2, 45)


static func deploy_recon_beacon(state, faction_id: String, sys_id: String) -> Dictionary:
	if state == null or not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid star system or empire."}
	var sys: Dictionary = state.systems[sys_id]
	if str(sys.get("owner", "")) == faction_id:
		return {"ok": false, "msg": "Owned systems already operate full orbital sensor nets."}
	var o: Dictionary = ensure_oni(state)
	var beacons: Dictionary = o["recon_beacons"]
	if beacons.has(sys_id):
		return {"ok": false, "msg": "An ONI stealth recon beacon is already active in %s." % str(sys["name"])}
	var cap_b: int = max_recon_beacons(state)
	if beacons.size() >= cap_b:
		return {"ok": false, "msg": "Recon Network at capacity (%d/%d beacons — upgrade SIGINT for more slots)." % [beacons.size(), cap_b]}
	var emp: Dictionary = state.empires[faction_id]
	if float(emp.get("treasury", 0.0)) < float(RECON_BEACON_COST_CR):
		return {"ok": false, "msg": "Need %d Cr to deploy a stealth recon beacon." % RECON_BEACON_COST_CR}
	emp["treasury"] = float(emp["treasury"]) - float(RECON_BEACON_COST_CR)
	beacons[sys_id] = {
		"sys_id": sys_id,
		"faction": faction_id,
		"deployed_day": float(state.day_float),
		"risk_pct": beacon_monthly_compromise_pct(state, sys_id),
	}
	update_fleet_sightings(state)
	var msg: String = "ONI RECON NET: Deployed stealth listening beacon in %s (-%d Cr · %d/%d active)." % [str(sys["name"]), RECON_BEACON_COST_CR, beacons.size(), cap_b]
	state.add_log(msg, "intel")
	return {"ok": true, "msg": msg}


static func recall_recon_beacon(state, faction_id: String, sys_id: String) -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid empire."}
	var o: Dictionary = ensure_oni(state)
	var beacons: Dictionary = o["recon_beacons"]
	if not beacons.has(sys_id):
		return {"ok": false, "msg": "No active beacon in that system."}
	beacons.erase(sys_id)
	var ref_cr: int = int(RECON_BEACON_COST_CR / 2)
	var emp: Dictionary = state.empires[faction_id]
	emp["treasury"] = float(emp["treasury"]) + float(ref_cr)
	var s_name: String = str((state.systems.get(sys_id, {}) as Dictionary).get("name", sys_id))
	var msg: String = "ONI RECON NET: Recalled stealth beacon from %s (+%d Cr recovered)." % [s_name, ref_cr]
	state.add_log(msg, "intel")
	return {"ok": true, "msg": msg}


static func sighting_max_age_days(state) -> float:
	return SIGHTING_MAX_AGE_DAYS + 5.0 * float(capability_level(state, "sigint"))


static func update_fleet_sightings(state) -> void:
	if state == null:
		return
	var o: Dictionary = ensure_oni(state)
	var sightings: Dictionary = o["fleet_sightings"]
	var pf: String = str(state.player_faction)
	var now_d: float = float(state.day_float)
	var max_age: float = sighting_max_age_days(state)
	for fid_raw in state.fleets.keys():
		var fid: String = str(fid_raw)
		var flt: Dictionary = state.fleets[fid]
		if str(flt.get("faction", "")) == pf:
			continue
		var ships: Array = flt.get("ships", []) as Array
		if ships.is_empty():
			sightings.erase(fid)
			continue
		if FogOfWarType.is_fleet_visible_galaxy(state, pf, flt):
			var t_to: String = str(flt.get("transit_to", ""))
			var sid: String = t_to if t_to != "" else str(flt.get("system_id", ""))
			sightings[fid] = {
				"fleet_id": fid,
				"name": str(flt.get("name", fid)),
				"faction": str(flt.get("faction", "")),
				"sys_id": sid,
				"ship_count": ships.size(),
				"est_power": roundi(float(state.fleet_power(flt))),
				"last_seen_day": now_d,
				"in_transit": t_to != "",
			}
	var stale_ids: Array = []
	for sfid_raw in sightings.keys():
		var sfid: String = str(sfid_raw)
		if not state.fleets.has(sfid) or (state.fleets[sfid].get("ships", []) as Array).is_empty():
			stale_ids.append(sfid)
			continue
		var srec: Dictionary = sightings[sfid] as Dictionary
		if now_d - float(srec.get("last_seen_day", 0.0)) > max_age:
			stale_ids.append(sfid)
	for rem_id in stale_ids:
		sightings.erase(rem_id)


static func intel_error_band_pct(state, faction_id: String) -> int:
	# BuRes Sensors (-4%/lv) + ONI SIGINT (-4%/lv) + Recon Beacons (-2% each) down to +/-3%!
	var slv := sensors_level(state, faction_id)
	var sig := capability_level(state, "sigint") if faction_id == str(state.player_faction) else 0
	var b_cnt: int = 0
	if faction_id == str(state.player_faction):
		var o: Dictionary = ensure_oni(state)
		b_cnt = mini(4, (o["recon_beacons"] as Dictionary).size())
	return maxi(3, 28 - slv * 4 - sig * 4 - b_cnt * 2)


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
		var hf_crack: Dictionary = DomesticFactionsType.ai_crack_dossier_summary(state, fid, err_pct)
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
			"home_front_status": str(hf_crack.get("status", "Cohesive")),
			"home_front_cracks": str(hf_crack.get("summary", "No major domestic fissures detected.")),
			"cracked_count": int(hf_crack.get("cracked_count", 0)),
			"updated_date": str(state.date_string()),
			"updated_day": float(state.day_float),
		}
	o["dossiers"] = dos
	o["dossier_unread"] = true
	o["last_dossier_month"] = int(state.last_month_tick)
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
	var okind := str(op.get("op_kind", "sabotage_munitions"))
	var op_def: Dictionary = OP_DEFS.get(okind, OP_DEFS["sabotage_munitions"])
	var f_def: Dictionary = FUNDING_TIERS.get(str(op.get("funding_tier", "standard")), FUNDING_TIERS["standard"])
	var op_fac := str(op.get("faction", state.player_faction))
	var slv := sensors_level(state, op_fac)
	var boons: Dictionary = MinorPolitiesType.boons_for(state, op_fac)
	var polity_succ := int(boons.get("oni_succ_bonus", 0))
	var dc_lv := capability_level(state, "deep_cover") if op_fac == str(state.player_faction) else 0
	var ci_lv := capability_level(state, "counter_intel") if op_fac == str(state.player_faction) else 0
	var bo_lv := capability_level(state, "black_ops") if op_fac == str(state.player_faction) else 0
	var is_black_op := okind in ["sabotage_munitions", "sabotage_spares", "slipway_sabotage", "parliamentary_pressure"]
	var id_succ: int = roundi(EmpireIdentityType.get_float(op_fac, "oni_succ_bonus", 0.0) * 100.0)
	var succ := int(op_def["base_success"]) + int(f_def["success_bonus"]) + slv * 4 + polity_succ + id_succ + dc_lv * 5 + (bo_lv * 6 if is_black_op else 0)
	var risk := int(op_def["base_risk"]) - int(f_def["risk_reduce"]) - slv * 3 - ci_lv * 6
	if bool(op.get("quest_completed", false)):
		succ += int(op_def["quest_bonus"])
		risk -= int(op_def["quest_risk_reduce"])
	return {
		"success_pct": clampi(succ, 10, 97),
		"risk_pct": clampi(risk, 3, 85),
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
	var cap_slots := max_concurrent_ops(state)
	if staged.size() >= cap_slots:
		return {"ok": false, "msg": "ONI can manage at most %d active covert operations simultaneously (upgrade Deep-Cover for more slots)." % cap_slots}
	var op_def: Dictionary = OP_DEFS[op_kind]
	var req_cap := str(op_def.get("req_cap", ""))
	var req_lv := int(op_def.get("req_level", 0))
	if req_cap != "" and capability_level(state, req_cap) < req_lv:
		var req_lbl := str((CAP_DEFS.get(req_cap, {}) as Dictionary).get("label", req_cap))
		return {"ok": false, "msg": "Requires %s Level %d in the ONI Directorates & Upgrades tab." % [req_lbl, req_lv]}
	var clean_target_fac := target_faction
	var clean_target_sys := target_sys_id
	if op_kind == "syndicate_sweep" or op_kind == "mesa_counter_sweep" or op_kind == "tech_counter_leak" or op_kind == "fleet_vetting":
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
	var cost := float(op_cost_for(faction_id, funding_tier))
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
	update_fleet_sightings(state)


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
			var bo_mult := maxf(0.60, 1.0 - 0.12 * float(capability_level(state, "black_ops")))
			var id_exec: float = EmpireIdentityType.get_float(str(op.get("faction", state.player_faction)), "oni_exec_days_mult", 1.0)
			var dur := maxf(4.0, float(odef.get("exec_days", 25.0)) * bo_mult * id_exec)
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
			var foul_days := SensorNetSystemType.DEFAULT_FOULING_DAYS * (1.0 + 0.20 * float(capability_level(state, "sigint")))
			SensorNetSystemType.apply_sensor_fouling(state, t_sys_id, pf, foul_days)
			outcome_txt = "SUCCESS: ONI operatives fouled %s's early-warning sensor net (%d-day stealth entry window active)!" % [str(ts_f["name"]), roundi(foul_days)]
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
			var sig_mult := 1.0 + 0.20 * float(capability_level(state, "sigint"))
			var dur_days := FogOfWarType.INTERCEPT_DURATION_DAYS * sig_mult
			FogOfWarType.grant_oni_intercept(state, pf, tf, "", dur_days)
			var tf_lbl := str((state.FACTION_DEFS.get(tf, {}) as Dictionary).get("short", tf.to_upper()))
			outcome_txt = "SUCCESS: ONI tapped %s naval traffic & FTL relays — all %s fleets, convoys & PAX shuttles revealed for %d days!" % [tf_lbl, tf_lbl, roundi(dur_days)]
		elif kind == "slipway_sabotage" and state.systems.has(t_sys_id):
			var ts_sl: Dictionary = state.systems[t_sys_id]
			ts_sl["raid_spr_months"] = maxi(int(ts_sl.get("raid_spr_months", 0)), 6)
			var q_delayed := 0
			for b_item in (ts_sl.get("build_queue", []) as Array):
				var bd: Dictionary = b_item
				bd["days_total"] = float(bd.get("days_total", 120.0)) + 45.0
				q_delayed += 1
			outcome_txt = "SUCCESS: ONI Black-Ops disabled slipways at %s (%d active builds delayed +45d, -50%% yard throughput for 6 mo)!" % [str(ts_sl["name"]), q_delayed]
		elif kind == "false_flag_lure":
			var impacted := 0
			for other_f in state.PLAYABLE_FACTIONS:
				var ofid := str(other_f)
				if ofid != pf and ofid != tf and state.empires.has(ofid):
					DiplomacyType.adjust_relation(state, tf, ofid, -18)
					DiplomacyType.add_grievance(state, tf, ofid, "espionage", "Exposed Border Provocation", 16.0)
					impacted += 1
			var tf_s := str((state.FACTION_DEFS.get(tf, {}) as Dictionary).get("short", tf.to_upper()))
			outcome_txt = "SUCCESS: ONI False-Flag Lure implicated %s in border provocations (-18 Relations across %d rival capitals)!" % [tf_s, impacted]
		elif kind == "parliamentary_pressure":
			DomesticFactionsType.on_oni_parliamentary_pressure(state, tf, pf)
			var tf_p := str((state.FACTION_DEFS.get(tf, {}) as Dictionary).get("short", tf.to_upper()))
			outcome_txt = "SUCCESS: ONI leaked defense procurement scandals in %s (-12%% enemy domestic coalition, +5%% our Gov Approval)!" % tf_p
		elif kind == "syndicate_sweep":
			var sw_res: Dictionary = PirateOpsType.eliminate_decoy_or_unmask(state)
			if bool(sw_res.get("ok", false)):
				outcome_txt = "SUCCESS: %s" % str(sw_res.get("msg", ""))
			elif PirateOpsType.has_undiscovered_den(state):
				PirateOpsType.add_escalation(state, -6.0, "ONI syndicate sweep")
				for pf_k in state.fleets.keys():
					var pfd: Dictionary = state.fleets[pf_k] as Dictionary
					if str(pfd.get("faction", "")) == "pirates":
						pfd["spotted_until_day"] = maxf(float(pfd.get("spotted_until_day", -1.0)), float(state.day_float) + 30.0)
				outcome_txt = "SUCCESS: ONI disrupted pirate logistics (-6 escalation & tracked roving raiders 30d). Capture a pirate vessel in battle to decrypt nav-logs before unmasking hidden dens."
			else:
				var p_emp3: Dictionary = state.empires[pf]
				p_emp3["approval"] = clampf(float(p_emp3["approval"]) + 3.0, 5.0, 100.0)
				generate_monthly_dossiers(state)
				outcome_txt = "SUCCESS: ONI disrupted frontier smuggling rings (+3%% Gov Approval & refreshed sector dossiers)."
		elif kind == "mesa_counter_sweep":
			var ms_op: Dictionary = ensure_mesa_shadow(state, o)
			var slush: int = int(state.rng.randi_range(80, 160))
			var p_emp_m: Dictionary = state.empires[pf] as Dictionary
			p_emp_m["treasury"] = float(p_emp_m.get("treasury", 0.0)) + float(slush)
			var pr: Dictionary = purge_mesa_cell(state, pf, "", true)
			if bool(pr.get("ok", false)):
				outcome_txt = "SUCCESS: %s Seized %d Cr in Manpower/Jessyk slush funds!" % [str(pr["msg"]), slush]
			else:
				var exp_m2: String = _add_mesa_exposure(state, ms_op, 14.0)
				p_emp_m["approval"] = clampf(float(p_emp_m.get("approval", 60.0)) + 3.0, 5.0, 100.0)
				outcome_txt = "SUCCESS: ONI probed Alignment cutouts (+14%% Exposure, +%d Cr seized, +3%% Gov Approval).%s" % [slush, exp_m2]
		elif kind == "tech_counter_leak":
			var ms_t: Dictionary = ensure_mesa_shadow(state, o)
			var mole_purged: String = ""
			for mc_item in (ms_t["cells"] as Array):
				var mcd: Dictionary = mc_item as Dictionary
				if str(mcd.get("kind", "")) == "yard_mole":
					var pm_r: Dictionary = purge_mesa_cell(state, pf, str(mcd["id"]), true)
					if bool(pm_r.get("ok", false)):
						mole_purged = " Purged Drydock Telemetry Mole!"
					break
			var exp_t: String = _add_mesa_exposure(state, ms_t, 15.0)
			var p_emp_t: Dictionary = state.empires[pf] as Dictionary
			var br_t: Dictionary = BuResType.ensure_empire_bures(p_emp_t, pf)
			var inv_t: Dictionary = br_t["invested"] as Dictionary
			var lvls_t: Dictionary = br_t["levels"] as Dictionary
			var sensor_note: String = ""
			if int(lvls_t.get("sensors", 0)) < BuResType.MAX_LEVEL:
				inv_t["sensors"] = float(inv_t.get("sensors", 0.0)) + 120.0
				sensor_note = "+120 BuRes Sensors momentum"
			else:
				p_emp_t["treasury"] = float(p_emp_t.get("treasury", 0.0)) + 90.0
				sensor_note = "+90 Cr counter-telemetry licensing"
			outcome_txt = "SUCCESS: ONI fed poisoned fire-control telemetry to rival spies (+15%% Alignment Exposure, %s).%s%s" % [sensor_note, mole_purged, exp_t]
		elif kind == "fleet_vetting":
			var vet_res: Dictionary = OfficerMoraleType.run_fleet_vetting(state, pf, false)
			outcome_txt = "SUCCESS: %s" % str(vet_res.get("msg", "Fleet Security Vetting completed."))
		elif kind == "turn_officer":
			var turn_res: Dictionary = OfficerMoraleType.run_turn_rival_officer(state, pf, tf)
			outcome_txt = "SUCCESS: %s" % str(turn_res.get("msg", "Covert asset recruited inside rival navy."))
	else:
		outcome_txt = "FAILED: ONI operatives could not complete %s (%d%% odds)." % [str(op["label"]), succ_pct]

	var retaliation_txt := ""
	if blown and tf != "" and state.empires.has(tf):
		var ci_lv := capability_level(state, "counter_intel")
		var ci_mult := maxf(0.25, 1.0 - 0.25 * float(ci_lv))
		var rel_hit := -maxi(6, roundi(25.0 * ci_mult))
		DiplomacyType.adjust_relation(state, pf, tf, rel_hit)
		DiplomacyType.add_grievance(state, pf, tf, "espionage", "Exposed ONI Covert Ops", 16.0)
		retaliation_txt = " COVER BLOWN (%d Relations with %s)!" % [rel_hit, str((state.FACTION_DEFS[tf] as Dictionary)["short"])]
		# Enemy counter-intelligence retaliation strike against a player border depot!
		var p_systems: Array = []
		for sid in state.systems.keys():
			if str((state.systems[sid] as Dictionary).get("owner", "")) == pf:
				p_systems.append(str(sid))
		if not p_systems.is_empty():
			var hit_sid := str(p_systems[int(state.rng.randi_range(0, p_systems.size() - 1))])
			var hs: Dictionary = state.systems[hit_sid]
			var p_emp4: Dictionary = state.empires[pf]
			var raw_ret := maxi(30, roundi(float(state.rng.randi_range(120, 220)) * ci_mult))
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
	# Build 153: Refresh ONI Intel Dossiers quarterly (every 3 months) rather than every month.
	var o := ensure_oni(state)
	# Build 264: Recon Beacon monthly upkeep, liberation recall, and enemy counter-intel sweeps.
	var pf: String = str(state.player_faction)
	var beacons: Dictionary = o["recon_beacons"]
	var rm_sids: Array = []
	for bsid_raw in beacons.keys():
		var bsid: String = str(bsid_raw)
		if not state.systems.has(bsid):
			rm_sids.append(bsid)
			continue
		var bsys: Dictionary = state.systems[bsid]
		if str(bsys.get("owner", "")) == pf:
			rm_sids.append(bsid)
			if state.empires.has(pf):
				(state.empires[pf] as Dictionary)["treasury"] = float((state.empires[pf] as Dictionary).get("treasury", 0.0)) + float(int(RECON_BEACON_COST_CR / 2))
			continue
		var risk_p: int = beacon_monthly_compromise_pct(state, bsid)
		(beacons[bsid] as Dictionary)["risk_pct"] = risk_p
		if int(state.rng.randi_range(1, 100)) <= risk_p:
			rm_sids.append(bsid)
			state.add_log("ONI RECON ALERT: Enemy counter-intel sweep located and destroyed our stealth beacon in %s!" % str(bsys["name"]), "alert")
	for rsid in rm_sids:
		beacons.erase(rsid)
	if not beacons.is_empty() and state.empires.has(pf):
		var upk: float = float(beacons.size() * RECON_BEACON_UPKEEP_CR)
		(state.empires[pf] as Dictionary)["treasury"] = maxf(0.0, float((state.empires[pf] as Dictionary).get("treasury", 0.0)) - upk)
	_step_mesa_monthly(state)
	var last_m: int = int(o.get("last_dossier_month", -3))
	if int(state.last_month_tick) - last_m >= 3 or (o["dossiers"] as Dictionary).is_empty():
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
		var ok_san: String = str(op.get("op_kind", ""))
		if ok_san == "syndicate_sweep" or ok_san == "mesa_counter_sweep" or ok_san == "tech_counter_leak" or ok_san == "fleet_vetting":
			op["target_faction"] = ""
			op["target_sys_id"] = ""
		clean_ops.append(op)
	o["staged_ops"] = clean_ops
	for cr_v in (o["pending_couriers"] as Array):
		if typeof(cr_v) == TYPE_DICTIONARY:
			var cr_d: Dictionary = cr_v
			var wp_raw = cr_d.get("world_pos", null)
			if typeof(wp_raw) == TYPE_DICTIONARY:
				var wpd: Dictionary = wp_raw
				cr_d["world_pos"] = Vector2(float(wpd.get("x", 0.0)), float(wpd.get("y", 0.0)))
			elif typeof(wp_raw) != TYPE_VECTOR2:
				cr_d["world_pos"] = Vector2.ZERO
			var sp_raw = cr_d.get("sys_pos", null)
			if typeof(sp_raw) == TYPE_DICTIONARY:
				var spd_c: Dictionary = sp_raw
				cr_d["sys_pos"] = Vector2(float(spd_c.get("x", 0.0)), float(spd_c.get("y", 0.0)))
	for ro_v in (o["pending_radio_orders"] as Array):
		if typeof(ro_v) == TYPE_DICTIONARY:
			var ro_d: Dictionary = ro_v
			var rwp_raw = ro_d.get("world_pos", null)
			if typeof(rwp_raw) == TYPE_DICTIONARY:
				var rwpd: Dictionary = rwp_raw
				ro_d["world_pos"] = Vector2(float(rwpd.get("x", 0.0)), float(rwpd.get("y", 0.0)))
			elif typeof(rwp_raw) != TYPE_VECTOR2:
				ro_d["world_pos"] = Vector2.ZERO
	if (o["dossiers"] as Dictionary).is_empty():
		generate_monthly_dossiers(state)


# --- Build 202: Strategic Comms Doctrine (Interceptable Radio vs. Messenger Boats) ---

static func get_comms_mode(state) -> String:
	var o: Dictionary = ensure_oni(state)
	return str(o.get("comms_mode", "radio"))


static func set_comms_mode(state, mode: String) -> void:
	var o: Dictionary = ensure_oni(state)
	var clean_m: String = "messenger" if mode == "messenger" else "radio"
	if str(o.get("comms_mode", "radio")) == clean_m:
		return
	o["comms_mode"] = clean_m
	if clean_m == "messenger":
		state.add_log("Admiralty Comms Doctrine switched to Messenger Boats (zero radio intercept risk; courier dispatch delay).", "intel")
	else:
		state.add_log("Admiralty Comms Doctrine switched to Interceptable Radio (instant fleet orders; SIGINT intercept risk during war).", "intel")


static func serialize_oni(raw_oni: Dictionary) -> Dictionary:
	var out: Dictionary = raw_oni.duplicate(true)
	for list_k in ["pending_couriers", "pending_radio_orders"]:
		if out.has(list_k) and typeof(out[list_k]) == TYPE_ARRAY:
			var arr: Array = out[list_k]
			for item_v in arr:
				if typeof(item_v) == TYPE_DICTIONARY:
					var idict: Dictionary = item_v
					for vk in ["world_pos", "sys_pos"]:
						if idict.has(vk) and typeof(idict[vk]) == TYPE_VECTOR2:
							var wp := Vector2(idict[vk])
							idict[vk] = {"x": wp.x, "y": wp.y}
	return out


static func _is_mid_cycle(state) -> bool:
	if state == null or typeof(state.command_cycle) != TYPE_DICTIONARY:
		return false
	var cc: Dictionary = state.command_cycle
	return bool(cc.get("active", false)) and float(cc.get("remaining_days", 0.0)) > 0.001


static func has_gravitic_pulse(state, faction_id: String = "") -> bool:
	var fid: String = faction_id if faction_id != "" else str(state.player_faction)
	if not state.empires.has(fid):
		return false
	var emp: Dictionary = state.empires[fid]
	if not emp.has("bures") or typeof(emp["bures"]) != TYPE_DICTIONARY:
		return false
	var br: Dictionary = emp["bures"]
	var levels: Dictionary = br.get("levels", {}) if typeof(br.get("levels", null)) == TYPE_DICTIONARY else {}
	return int(levels.get("sensors", 0)) >= 2


static func has_empire_ftl_relay(state, faction_id: String = "") -> bool:
	var fid: String = faction_id if faction_id != "" else str(state.player_faction)
	if state == null or not state.empires.has(fid):
		return false
	var emp: Dictionary = state.empires[fid]
	return BuResType.field_level(emp, "sensors") >= 4


static func system_has_friendly_gp_link(state, faction_id: String, sys_id: String) -> bool:
	if state == null or sys_id == "" or not state.systems.has(sys_id):
		return false
	var sys: Dictionary = state.systems[sys_id]
	if not bool(sys.get("sensor_gravitic_pulse", false)):
		return false
	if SensorNetSystemType.is_system_fouled_for(sys, faction_id):
		return false
	var own: String = str(sys.get("owner", ""))
	if own == faction_id:
		return true
	if own != "" and DiplomacyType.has_sensor_pact(state, faction_id, own):
		return true
	return false


static func fleet_comms_status(state, flt: Dictionary) -> Dictionary:
	var mid: bool = _is_mid_cycle(state)
	if state == null or flt.is_empty():
		return {"instant": true, "reason": "capital", "label": "CAPITAL LINK (Instant)", "delay_days": 0.0, "mid_cycle": mid}
	var fid: String = str(flt.get("faction", state.player_faction))
	var sys_id: String = str(flt.get("system_id", ""))
	if has_direct_admiral(flt):
		return {"instant": true, "reason": "admiral", "label": "ADMIRAL DIRECT (Instant)", "delay_days": 0.0, "mid_cycle": mid}
	if sys_id != "" and sys_id == _capital_sys_id(state, fid):
		return {"instant": true, "reason": "capital", "label": "CAPITAL LINK (Instant)", "delay_days": 0.0, "mid_cycle": mid}
	if system_has_friendly_gp_link(state, fid, sys_id):
		return {"instant": true, "reason": "gravitic_pulse", "label": "GRAVITIC PULSE NET (Instant FTL)", "delay_days": 0.0, "mid_cycle": mid}
	var sys_fouled: bool = (sys_id != "" and state.systems.has(sys_id) and SensorNetSystemType.is_system_fouled_for(state.systems[sys_id], fid))
	if has_empire_ftl_relay(state, fid) and not sys_fouled:
		return {"instant": true, "reason": "apollo_relay", "label": "FTL GRAV-RELAY (Instant)", "delay_days": 0.0, "mid_cycle": mid}
	if fid == str(state.player_faction) and get_comms_mode(state) == "messenger":
		var cd: float = courier_delay_days(state, flt)
		return {"instant": false, "reason": "messenger", "label": "MESSENGER BOAT (~%.1fd)" % cd, "delay_days": cd, "mid_cycle": mid}
	var rd: float = maxf(0.25, radio_delay_days(state, flt))
	return {"instant": false, "reason": "radio", "label": "RADIO RELAY (~%.1fd)" % rd, "delay_days": rd, "mid_cycle": mid}


static func pending_order_summary(state, fleet_id: String) -> String:
	if state == null or fleet_id == "":
		return ""
	var o: Dictionary = ensure_oni(state)
	for cr_v in (o["pending_couriers"] as Array):
		if typeof(cr_v) == TYPE_DICTIONARY:
			var cr: Dictionary = cr_v
			if str(cr.get("fleet_id", "")) == fleet_id:
				return "Messenger ETA %.1fd" % maxf(0.1, float(cr.get("days_left", 0.0)))
	for r_v in (o["pending_radio_orders"] as Array):
		if typeof(r_v) == TYPE_DICTIONARY:
			var rd: Dictionary = r_v
			if str(rd.get("fleet_id", "")) == fleet_id:
				return "Radio ETA %.1fd" % maxf(0.1, float(rd.get("days_left", 0.0)))
	return ""


static func _faction_at_war(state, fid: String) -> bool:
	for other in state.empires.keys():
		var ofid: String = str(other)
		if ofid == fid or ofid == "pirates":
			continue
		if state.is_hostile(fid, ofid):
			return true
	return false


static func _capital_sys_id(state, fid: String) -> String:
	for sid in state.systems.keys():
		var sd: Dictionary = state.systems[sid]
		if str(sd.get("owner", "")) == fid and bool(sd.get("is_capital", false)):
			return str(sid)
	for sid in state.systems.keys():
		var sd2: Dictionary = state.systems[sid]
		if str(sd2.get("owner", "")) == fid:
			return str(sid)
	return ""


static func radio_intercept_chance(state, faction_id: String = "") -> float:
	var fid: String = faction_id if faction_id != "" else str(state.player_faction)
	var at_war: bool = _faction_at_war(state, fid)
	var base_p: float = 0.28 if at_war else 0.04
	var ci_lv: int = capability_level(state, "counter_intel") if fid == str(state.player_faction) else 0
	var ci_mult: float = maxf(0.40, 1.0 - 0.18 * float(ci_lv))
	var gp_mult: float = 0.40 if has_gravitic_pulse(state, fid) else 1.0
	return clampf(base_p * ci_mult * gp_mult, 0.01, 0.45)


static func courier_delay_days(state, flt: Dictionary) -> float:
	var fid: String = str(flt.get("faction", state.player_faction))
	var cap_id: String = _capital_sys_id(state, fid)
	var sys_id: String = str(flt.get("system_id", ""))
	var hops: int = 1
	if cap_id != "" and sys_id != "" and cap_id != sys_id:
		var p: Array = state.shortest_path(cap_id, sys_id, fid)
		if not p.is_empty():
			hops = p.size()
		else:
			hops = 3
	var days: float = clampf(1.2 + 0.75 * float(hops), 1.5, 6.0)
	if has_gravitic_pulse(state, fid):
		days = maxf(0.75, days * 0.5)
	return days


static func has_direct_admiral(flt: Dictionary) -> bool:
	var adm_v = flt.get("admiral", {})
	if typeof(adm_v) != TYPE_DICTIONARY:
		return false
	var adm: Dictionary = adm_v as Dictionary
	if adm.is_empty():
		return false
	return str(adm.get("casualty", "")) == ""


static func radio_delay_days(state, flt: Dictionary) -> float:
	var fid: String = str(flt.get("faction", state.player_faction))
	var cap_id: String = _capital_sys_id(state, fid)
	var sys_id: String = str(flt.get("system_id", ""))
	if cap_id == "" or sys_id == "" or cap_id == sys_id:
		return 0.0
	var p: Array = state.shortest_path(cap_id, sys_id, fid)
	var hops: int = p.size() if not p.is_empty() else 3
	var days: float = clampf(0.65 + 0.50 * float(hops), 0.75, 4.2)
	if has_gravitic_pulse(state, fid):
		days = maxf(0.35, days * 0.5)
	return days


static func cancel_pending_courier(state, fleet_id: String, kind_filter: String = "") -> void:
	var o: Dictionary = ensure_oni(state)
	var arr: Array = o["pending_couriers"]
	for i in range(arr.size() - 1, -1, -1):
		var item: Dictionary = arr[i]
		if str(item.get("fleet_id", "")) == fleet_id:
			if kind_filter == "" or str(item.get("kind", "move")) == kind_filter:
				arr.remove_at(i)


static func cancel_pending_radio_order(state, fleet_id: String, kind_filter: String = "") -> void:
	var o: Dictionary = ensure_oni(state)
	var arr: Array = o["pending_radio_orders"]
	for i in range(arr.size() - 1, -1, -1):
		var item: Dictionary = arr[i]
		if str(item.get("fleet_id", "")) == fleet_id:
			if kind_filter == "" or str(item.get("kind", "move")) == kind_filter:
				arr.remove_at(i)


static func _enqueue_courier(state, flt: Dictionary, kind: String, route: Array, new_roe: String = "", sys_order_payload: Dictionary = {}) -> float:
	var fid: String = str(flt.get("faction", state.player_faction))
	var fleet_id: String = str(flt.get("id", ""))
	var delay: float = courier_delay_days(state, flt)
	cancel_pending_courier(state, fleet_id, kind)
	cancel_pending_radio_order(state, fleet_id, kind)
	var cap_id: String = _capital_sys_id(state, fid)
	var dst_sys: String = str(flt.get("system_id", ""))
	var c_path: Array = []
	if cap_id != "" and dst_sys != "" and cap_id != dst_sys:
		c_path = state.shortest_path(cap_id, dst_sys, fid)
	var start_sys: String = cap_id if cap_id != "" else dst_sys
	var next_sys: String = str(c_path.pop_front()) if not c_path.is_empty() else dst_sys
	var start_pos: Vector2 = Vector2((state.systems[start_sys] as Dictionary)["pos"]) if state.systems.has(start_sys) else Vector2.ZERO
	var leg_count: int = maxi(1, c_path.size() + (1 if next_sys != start_sys else 0))
	var o: Dictionary = ensure_oni(state)
	var cid_num: int = int(o.get("next_courier_id", 1))
	o["next_courier_id"] = cid_num + 1
	var cid: String = "cour_%d" % cid_num
	(o["pending_couriers"] as Array).append({
		"id": cid,
		"kind": kind,
		"faction": fid,
		"fleet_id": fleet_id,
		"fleet_name": str(flt.get("name", fleet_id)),
		"route": route.duplicate(),
		"roe": new_roe,
		"sys_order_payload": sys_order_payload.duplicate(true),
		"courier_path": c_path,
		"cur_sys_id": start_sys,
		"next_sys_id": next_sys,
		"target_sys_id": dst_sys,
		"leg_progress": 0.0,
		"leg_days": maxf(0.35, delay / float(leg_count)),
		"world_pos": start_pos,
		"days_left": delay,
		"total_days": delay,
		"gravitic_pulse": has_gravitic_pulse(state, fid),
	})
	return delay


static func _enqueue_radio_order(state, flt: Dictionary, kind: String, route: Array, new_roe: String = "", sys_order_payload: Dictionary = {}) -> float:
	var fid: String = str(flt.get("faction", state.player_faction))
	var fleet_id: String = str(flt.get("id", ""))
	var r_delay: float = maxf(0.35, radio_delay_days(state, flt))
	cancel_pending_courier(state, fleet_id, kind)
	cancel_pending_radio_order(state, fleet_id, kind)
	var cap_id: String = _capital_sys_id(state, fid)
	var dst_sys: String = str(flt.get("system_id", ""))
	var r_path: Array = []
	if cap_id != "" and dst_sys != "" and cap_id != dst_sys:
		r_path = state.shortest_path(cap_id, dst_sys, fid)
	var start_sys: String = cap_id if cap_id != "" else dst_sys
	var rem_path: Array = r_path.duplicate()
	var next_sys: String = str(rem_path.pop_front()) if not rem_path.is_empty() else dst_sys
	var leg_count: int = maxi(1, rem_path.size() + (1 if next_sys != start_sys else 0))
	var hop_d: float = maxf(0.22, r_delay / float(leg_count))
	var start_pos: Vector2 = Vector2((state.systems[start_sys] as Dictionary)["pos"]) if state.systems.has(start_sys) else Vector2.ZERO
	var o: Dictionary = ensure_oni(state)
	var rid_num: int = int(o.get("next_radio_id", 1))
	o["next_radio_id"] = rid_num + 1
	(o["pending_radio_orders"] as Array).append({
		"id": "rad_%d" % rid_num,
		"kind": kind,
		"faction": fid,
		"fleet_id": fleet_id,
		"fleet_name": str(flt.get("name", fleet_id)),
		"route": route.duplicate(),
		"roe": new_roe,
		"sys_order_payload": sys_order_payload.duplicate(true),
		"cur_sys_id": start_sys,
		"next_sys_id": next_sys,
		"remaining_path": rem_path,
		"traversed_path": [start_sys],
		"radio_path": r_path,
		"target_sys_id": dst_sys,
		"leg_progress": 0.0,
		"hop_days": hop_d,
		"world_pos": start_pos,
		"pursuing": false,
		"pursuit_hops": 0,
		"days_left": r_delay,
		"total_days": r_delay,
	})
	return r_delay


static func dispatch_fleet_order(state, flt: Dictionary, path: Array) -> Dictionary:
	var fid: String = str(flt.get("faction", ""))
	if path.is_empty():
		return {"delayed": false, "intercepted": false}
	var fleet_id: String = str(flt.get("id", ""))
	var is_player: bool = (fid == str(state.player_faction))
	var cs: Dictionary = fleet_comms_status(state, flt)
	if is_player and bool(cs.get("instant", false)):
		cancel_pending_courier(state, fleet_id, "move")
		cancel_pending_radio_order(state, fleet_id, "move")
		return {"delayed": false, "intercepted": false, "direct_admiral": str(cs.get("reason", "")) == "admiral", "comms_reason": str(cs.get("reason", ""))}
	var use_messenger: bool = false
	if is_player:
		use_messenger = (get_comms_mode(state) == "messenger")
	elif fid != "pirates" and _faction_at_war(state, fid) and state.rng.randf() < 0.35:
		use_messenger = true
	if use_messenger and str(flt.get("transit_to", "")) == "":
		var delay: float = _enqueue_courier(state, flt, "move", path)
		flt["route"] = []
		if is_player:
			state.add_log("Homeworld Admiralty dispatched messenger boat to %s (ETA %.1fd — zero radio intercept risk)." % [str(flt.get("name", fleet_id)), delay], "move")
		return {"delayed": true, "days": delay, "intercepted": false}
	cancel_pending_courier(state, fleet_id, "move")
	cancel_pending_radio_order(state, fleet_id, "move")
	var intercepted: bool = false
	if is_player:
		var chance: float = radio_intercept_chance(state, fid)
		intercepted = _faction_at_war(state, fid) and state.rng.randf() < chance
		if intercepted:
			flt["sigint_exposed_until"] = float(state.day_float) + 12.0
			state.add_log("SIGINT ALERT: Enemy listening posts intercepted Homeworld radio orders for %s!" % str(flt.get("name", fleet_id)), "alert")
	var r_delay: float = radio_delay_days(state, flt)
	if r_delay > 0.01 and str(flt.get("transit_to", "")) == "":
		_enqueue_radio_order(state, flt, "move", path)
		flt["route"] = []
		if is_player:
			var cap_id: String = _capital_sys_id(state, fid)
			var cap_name: String = str((state.systems.get(cap_id, {}) as Dictionary).get("name", "Homeworld"))
			state.add_log("%s Admiralty transmitted radio orders to %s (ETA %.2fd)." % [cap_name, str(flt.get("name", fleet_id)), r_delay], "move")
		return {"delayed": true, "radio": true, "days": r_delay, "intercepted": intercepted}
	return {"delayed": false, "intercepted": intercepted}


static func dispatch_roe_order(state, flt: Dictionary, new_roe: String) -> Dictionary:
	var fid: String = str(flt.get("faction", state.player_faction))
	var fleet_id: String = str(flt.get("id", ""))
	var is_player: bool = (fid == str(state.player_faction))
	var r_lbl: String = str(state.roe_label(new_roe))
	var cs: Dictionary = fleet_comms_status(state, flt)
	var reason_s: String = str(cs.get("reason", ""))
	if bool(cs.get("instant", false)):
		cancel_pending_courier(state, fleet_id, "roe")
		cancel_pending_radio_order(state, fleet_id, "roe")
		flt["roe"] = new_roe
		var link_lbl: String = "Admiral Direct Control" if reason_s == "admiral" else ("Gravitic Pulse FTL" if (reason_s == "gravitic_pulse" or reason_s == "apollo_relay") else "Homeworld Link")
		if is_player:
			state.add_log("%s (%s): Standing ROE set immediately to %s." % [str(flt.get("name", fleet_id)), link_lbl, r_lbl], "info")
		return {"ok": true, "delayed": false, "comms_reason": reason_s, "msg": "%s ROE -> %s [%s]" % [str(flt.get("name", fleet_id)), r_lbl, link_lbl]}
	var use_messenger: bool = is_player and (get_comms_mode(state) == "messenger")
	if use_messenger:
		var delay: float = _enqueue_courier(state, flt, "roe", [], new_roe)
		if is_player:
			state.add_log("Homeworld Admiralty dispatched messenger boat with ROE [%s] to %s (ETA %.1fd)." % [r_lbl, str(flt.get("name", fleet_id)), delay], "info")
		return {"ok": true, "delayed": true, "messenger": true, "days": delay, "msg": "Messenger Boat dispatched with ROE [%s] -> %s (ETA %.1fd)." % [r_lbl, str(flt.get("name", fleet_id)), delay]}
	var r_delay: float = maxf(0.25, radio_delay_days(state, flt))
	_enqueue_radio_order(state, flt, "roe", [], new_roe)
	if is_player:
		state.add_log("Homeworld Admiralty transmitted ROE [%s] via radio to %s (ETA %.2fd)." % [r_lbl, str(flt.get("name", fleet_id)), r_delay], "info")
	return {"ok": true, "delayed": true, "radio": true, "days": r_delay, "msg": "Radio ROE [%s] transmitted -> %s (ETA %.1fd)." % [r_lbl, str(flt.get("name", fleet_id)), r_delay]}


static func dispatch_in_system_order(state, flt: Dictionary, kind: String, target_id: String = "", target_pos: Vector2 = Vector2.ZERO, label: String = "") -> Dictionary:
	if state == null or flt.is_empty():
		return {"ok": false, "immediate": true, "msg": "Fleet not found."}
	var fleet_id: String = str(flt.get("id", ""))
	if str(flt.get("transit_to", "")) != "":
		return {"ok": false, "immediate": true, "msg": "%s is currently in hyperspace transit." % str(flt.get("name", fleet_id))}
	var cs: Dictionary = fleet_comms_status(state, flt)
	var is_player: bool = (str(flt.get("faction", "")) == str(state.player_faction))
	var reason_s: String = str(cs.get("reason", ""))
	if not is_player or not bool(cs.get("mid_cycle", false)) or bool(cs.get("instant", false)):
		cancel_pending_courier(state, fleet_id, "sys_order")
		cancel_pending_radio_order(state, fleet_id, "sys_order")
		var tag_s: String = " [FTL Instant]" if (is_player and bool(cs.get("mid_cycle", false)) and (reason_s == "gravitic_pulse" or reason_s == "apollo_relay")) else ""
		return {"ok": true, "immediate": true, "delayed": false, "comms_reason": reason_s, "tag": tag_s}
	var payload := {
		"kind": kind,
		"target_id": target_id,
		"target_pos": {"x": target_pos.x, "y": target_pos.y},
		"label": label,
	}
	var use_msg: bool = (get_comms_mode(state) == "messenger")
	var delay: float = _enqueue_courier(state, flt, "sys_order", [], "", payload) if use_msg else _enqueue_radio_order(state, flt, "sys_order", [], "", payload)
	if not use_msg:
		delay = maxf(0.25, delay)
	var chan: String = "Messenger Boat" if use_msg else "Radio Relay"
	var lbl_txt: String = label if label != "" else kind.capitalize()
	state.add_log("Mid-cycle %s dispatched to %s (%s · ETA %.1fd)." % [chan, str(flt.get("name", fleet_id)), lbl_txt, delay], "move")
	return {
		"ok": true,
		"immediate": false,
		"delayed": true,
		"days": delay,
		"comms_reason": reason_s,
		"msg": "MID-CYCLE %s -> %s: %s (ETA %.1fd · Upgrade Gravitic Pulse for instant FTL)" % [chan.to_upper(), str(flt.get("name", fleet_id)), lbl_txt, delay],
	}


static func attack_courier(state, attacker_fleet_id: String, courier_id: String, board_capture: bool = false) -> Dictionary:
	if state == null or not state.fleets.has(attacker_fleet_id):
		return {"ok": false, "msg": "Invalid attacking fleet."}
	var att: Dictionary = state.fleets[attacker_fleet_id]
	var att_fac: String = str(att.get("faction", ""))
	var o: Dictionary = ensure_oni(state)
	var arr: Array = o["pending_couriers"]
	var found_idx: int = -1
	for i in range(arr.size()):
		if str((arr[i] as Dictionary).get("id", "")) == courier_id:
			found_idx = i
			break
	if found_idx < 0:
		return {"ok": false, "msg": "Messenger boat is no longer in range."}
	var item: Dictionary = arr[found_idx]
	var c_fac: String = str(item.get("faction", ""))
	if c_fac == att_fac:
		return {"ok": false, "msg": "Cannot attack your own messenger boat."}
	arr.remove_at(found_idx)
	var tgt_fid: String = str(item.get("fleet_id", ""))
	var tgt_name: String = str(item.get("fleet_name", tgt_fid))
	var route: Array = item.get("route", []) as Array
	var dest_name: String = "unknown"
	if not route.is_empty():
		var last_sid: String = str(route[route.size() - 1])
		if state.systems.has(last_sid):
			dest_name = str((state.systems[last_sid] as Dictionary)["name"])
	elif str(item.get("kind", "")) == "sys_order":
		var raw_pl = item.get("sys_order_payload", {})
		if typeof(raw_pl) == TYPE_DICTIONARY:
			dest_name = str((raw_pl as Dictionary).get("label", "In-System Directive"))
	if board_capture:
		var capture_ok: bool = state.rng.randf() < 0.80
		if capture_ok:
			if state.fleets.has(tgt_fid):
				(state.fleets[tgt_fid] as Dictionary)["spotted_until_day"] = float(state.day_float) + 25.0
			var msg_c: String = "BOARDED & CAPTURED: %s seized %s Messenger Boat! Sealed orders for %s -> %s intercepted & cancelled." % [
				str(att["name"]), c_fac.capitalize(), tgt_name, dest_name
			]
			state.add_log(msg_c, "intel")
			return {"ok": true, "captured": true, "msg": msg_c}
		var msg_f: String = "%s attempted to board %s Messenger Boat — courier scuttled itself, but orders to %s were blocked!" % [
			str(att["name"]), c_fac.capitalize(), tgt_name
		]
		state.add_log(msg_f, "alert")
		return {"ok": true, "captured": false, "msg": msg_f}
	var msg_k: String = "INTERCEPTED: %s destroyed %s Messenger Boat en route to %s — sealed orders never delivered!" % [
		str(att["name"]), c_fac.capitalize(), tgt_name
	]
	state.add_log(msg_k, "alert")
	return {"ok": true, "captured": false, "msg": msg_k}


static func _courier_spawn_pos(state, item: Dictionary, arr_sys_id: String, from_sys_id: String) -> Vector2:
	var orrery: Dictionary = SystemOrreryDataType.build_system_orrery(state, arr_sys_id)
	if orrery.is_empty():
		return Vector2.ZERO
	var hl_r: float = float(orrery.get("hyper_limit_radius", SystemOrreryDataType.HYPER_LIMIT_RADIUS))
	if from_sys_id != "" and from_sys_id != arr_sys_id:
		var entry_ang: float = float(abs(hash(str(item.get("id", arr_sys_id)))) % 360) * (PI / 180.0)
		for ex_v in (orrery.get("hyper_exits", []) as Array):
			var ex: Dictionary = ex_v as Dictionary
			if str(ex.get("to_id", "")) == from_sys_id:
				entry_ang = float(ex.get("angle", entry_ang))
				break
		return Vector2.from_angle(entry_ang - 0.06) * (hl_r - 8.0)
	for inst_v in (orrery.get("installations", []) as Array):
		var inst: Dictionary = inst_v as Dictionary
		var ik: String = str(inst.get("kind", ""))
		if ik == "depot" or ik == "shipyard":
			return Vector2(inst.get("pos", Vector2.ZERO))
	return Vector2(float(orrery.get("primary_orbit_r", 120.0)), 0.0)


static func step_courier_dispatches(state, dt_days: float) -> void:
	if dt_days <= 0.0:
		return
	var o: Dictionary = ensure_oni(state)
	var arr: Array = o["pending_couriers"]
	for i in range(arr.size() - 1, -1, -1):
		var item: Dictionary = arr[i]
		var c_fac: String = str(item.get("faction", state.player_faction))
		var cur_sid: String = str(item.get("cur_sys_id", ""))
		var nxt_sid: String = str(item.get("next_sys_id", cur_sid))
		var fleet_id: String = str(item.get("fleet_id", ""))
		if not bool(item.get("in_system_approach", false)):
			var leg_d: float = maxf(0.25, float(item.get("leg_days", 1.0)))
			var prog: float = float(item.get("leg_progress", 0.0)) + dt_days / leg_d
			if prog >= 1.0:
				if cur_sid != nxt_sid:
					item["prev_sys_id"] = cur_sid
				cur_sid = nxt_sid
				item["cur_sys_id"] = cur_sid
				var c_path: Array = item.get("courier_path", []) as Array
				if not c_path.is_empty():
					nxt_sid = str(c_path.pop_front())
					item["next_sys_id"] = nxt_sid
					prog = maxf(0.0, prog - 1.0)
				else:
					nxt_sid = cur_sid
					item["next_sys_id"] = nxt_sid
					prog = 1.0
			item["leg_progress"] = clampf(prog, 0.0, 1.0)
			if state.systems.has(cur_sid) and state.systems.has(nxt_sid):
				var p0: Vector2 = Vector2((state.systems[cur_sid] as Dictionary)["pos"])
				var p1: Vector2 = Vector2((state.systems[nxt_sid] as Dictionary)["pos"])
				item["world_pos"] = p0.lerp(p1, clampf(prog, 0.0, 1.0))
		# AI hostile fleet interception check in cur_sid (if no friendly escort present)
		if cur_sid != "" and state.systems.has(cur_sid):
			var has_escort: bool = false
			var hunter_id: String = ""
			for flt_item in state.fleets_in_system(cur_sid):
				var fd: Dictionary = flt_item
				var f_fac: String = str(fd.get("faction", ""))
				if f_fac == c_fac:
					has_escort = true
				elif f_fac != str(state.player_faction) and bool(state.is_hostile(c_fac, f_fac)):
					hunter_id = str(fd.get("id", ""))
			if hunter_id != "" and not has_escort and state.rng.randf() < 0.25 * dt_days:
				attack_courier(state, hunter_id, str(item.get("id", "")), state.rng.randf() < 0.45)
				continue
		if not bool(item.get("in_system_approach", false)):
			var rem: float = float(item.get("days_left", 0.0)) - dt_days
			item["days_left"] = rem
			var legs_done: bool = (cur_sid == nxt_sid) and (item.get("courier_path", []) as Array).is_empty()
			if rem > 0.0 or not legs_done:
				continue
			if not state.fleets.has(fleet_id):
				arr.remove_at(i)
				continue
			# Build 391: Transition to physical in-system approach to rendezvous with target fleet
			var flt_chk: Dictionary = state.fleets[fleet_id]
			var flt_now_sid: String = str(flt_chk["transit_to"]) if str(flt_chk.get("transit_to", "")) != "" else str(flt_chk.get("system_id", ""))
			if flt_now_sid != "" and flt_now_sid != cur_sid and state.systems.has(flt_now_sid):
				var chase_p: Array = state.shortest_path(cur_sid, flt_now_sid, c_fac)
				if not chase_p.is_empty():
					item["next_sys_id"] = str(chase_p.pop_front())
					item["courier_path"] = chase_p
					item["target_sys_id"] = flt_now_sid
					item["leg_progress"] = 0.0
					item["days_left"] = maxf(0.5, float(chase_p.size() + 1) * float(item.get("leg_days", 0.8)))
					continue
			item["in_system_approach"] = true
			var sp_init: Vector2 = _courier_spawn_pos(state, item, cur_sid, str(item.get("prev_sys_id", "")))
			item["sys_pos"] = sp_init
			var flt_p0: Vector2 = flt_chk["sys_pos"] as Vector2 if typeof(flt_chk.get("sys_pos", null)) == TYPE_VECTOR2 else Vector2.ZERO
			var d0: float = sp_init.distance_to(flt_p0)
			item["days_left"] = maxf(0.0, d0 / COURIER_IN_SYSTEM_SPEED)
			if d0 > COURIER_DOCK_RADIUS:
				continue
		else:
			if not state.fleets.has(fleet_id):
				arr.remove_at(i)
				continue
			var flt_app: Dictionary = state.fleets[fleet_id]
			var flt_app_sid: String = str(flt_app["transit_to"]) if str(flt_app.get("transit_to", "")) != "" else str(flt_app.get("system_id", ""))
			if flt_app_sid != "" and flt_app_sid != cur_sid and state.systems.has(flt_app_sid):
				var chase_p2: Array = state.shortest_path(cur_sid, flt_app_sid, c_fac)
				if not chase_p2.is_empty():
					item["in_system_approach"] = false
					item.erase("sys_pos")
					item["next_sys_id"] = str(chase_p2.pop_front())
					item["courier_path"] = chase_p2
					item["target_sys_id"] = flt_app_sid
					item["leg_progress"] = 0.0
					item["days_left"] = maxf(0.5, float(chase_p2.size() + 1) * float(item.get("leg_days", 0.8)))
					continue
			var flt_pos: Vector2 = flt_app["sys_pos"] as Vector2 if typeof(flt_app.get("sys_pos", null)) == TYPE_VECTOR2 else Vector2.ZERO
			var cur_sp: Vector2 = item["sys_pos"] as Vector2 if typeof(item.get("sys_pos", null)) == TYPE_VECTOR2 else flt_pos
			var next_sp: Vector2 = cur_sp.move_toward(flt_pos, COURIER_IN_SYSTEM_SPEED * dt_days)
			item["sys_pos"] = next_sp
			var rem_dist: float = next_sp.distance_to(flt_pos)
			item["days_left"] = maxf(0.0, rem_dist / COURIER_IN_SYSTEM_SPEED)
			if rem_dist > COURIER_DOCK_RADIUS:
				continue
		arr.remove_at(i)
		if not state.fleets.has(fleet_id):
			continue
		var flt: Dictionary = state.fleets[fleet_id]
		var c_kind: String = str(item.get("kind", "move"))
		if c_kind == "roe":
			var n_roe: String = str(item.get("roe", "weapons_free"))
			flt["roe"] = n_roe
			if c_fac == str(state.player_faction):
				state.add_log("Messenger boat reached %s — Standing ROE updated to %s." % [str(flt.get("name", fleet_id)), str(state.roe_label(n_roe))], "info")
			continue
		if c_kind == "sys_order":
			var raw_pl = item.get("sys_order_payload", {})
			if typeof(raw_pl) == TYPE_DICTIONARY:
				state.apply_delayed_in_system_order(fleet_id, raw_pl as Dictionary)
				if c_fac == str(state.player_faction):
					state.add_log("Messenger boat reached %s — executing %s." % [str(flt.get("name", fleet_id)), str((raw_pl as Dictionary).get("label", "in-system order"))], "move")
			continue
		var route: Array = (item.get("route", []) as Array).duplicate()
		if route.is_empty():
			continue
		flt["route"] = route
		if str(flt.get("transit_to", "")) == "":
			state._begin_next_leg(flt)
		if c_fac == str(state.player_faction):
			state.add_log("Messenger boat reached %s — fleet departing on sealed orders." % str(flt.get("name", fleet_id)), "move")
	step_radio_dispatches(state, dt_days)


static func step_radio_dispatches(state, dt_days: float) -> void:
	if dt_days <= 0.0:
		return
	var o: Dictionary = ensure_oni(state)
	var r_arr: Array = o["pending_radio_orders"]
	if r_arr.is_empty():
		return
	var pf: String = str(state.player_faction)
	for i in range(r_arr.size() - 1, -1, -1):
		var item: Dictionary = r_arr[i]
		var r_fac: String = str(item.get("faction", pf))
		var fleet_id: String = str(item.get("fleet_id", ""))
		if not state.fleets.has(fleet_id):
			r_arr.remove_at(i)
			continue
		var flt: Dictionary = state.fleets[fleet_id]
		if not item.has("cur_sys_id") or str(item.get("cur_sys_id", "")) == "":
			var fb_s: String = str(item.get("target_sys_id", str(flt.get("system_id", ""))))
			item["cur_sys_id"] = fb_s
			item["next_sys_id"] = fb_s
			item["remaining_path"] = []
			item["traversed_path"] = (item.get("radio_path", []) as Array).duplicate()
			item["leg_progress"] = 1.0
			item["hop_days"] = 0.45
		var cur_sid: String = str(item.get("cur_sys_id", ""))
		var nxt_sid: String = str(item.get("next_sys_id", cur_sid))
		var rem_path: Array = item.get("remaining_path", []) as Array
		var trav_path: Array = item.get("traversed_path", []) as Array
		var hop_d: float = maxf(0.20, float(item.get("hop_days", 0.45)))
		var prog: float = float(item.get("leg_progress", 0.0)) + dt_days / hop_d
		while prog >= 1.0:
			if cur_sid == nxt_sid and rem_path.is_empty():
				prog = 1.0
				break
			cur_sid = nxt_sid
			item["cur_sys_id"] = cur_sid
			if cur_sid != "" and not trav_path.has(cur_sid):
				trav_path.append(cur_sid)
			if not rem_path.is_empty():
				nxt_sid = str(rem_path.pop_front())
				item["next_sys_id"] = nxt_sid
				prog = maxf(0.0, prog - 1.0)
			else:
				nxt_sid = cur_sid
				item["next_sys_id"] = cur_sid
				prog = 1.0
				break
		item["remaining_path"] = rem_path
		item["traversed_path"] = trav_path
		item["leg_progress"] = clampf(prog, 0.0, 1.0)
		if state.systems.has(cur_sid) and state.systems.has(nxt_sid):
			var p0: Vector2 = Vector2((state.systems[cur_sid] as Dictionary)["pos"])
			var p1: Vector2 = Vector2((state.systems[nxt_sid] as Dictionary)["pos"])
			item["world_pos"] = p0.lerp(p1, clampf(prog, 0.0, 1.0))
		var rem_hops_f: float = float(rem_path.size()) + ((1.0 - clampf(prog, 0.0, 1.0)) if cur_sid != nxt_sid else 0.0)
		item["days_left"] = maxf(0.0, rem_hops_f * hop_d)
		if cur_sid != nxt_sid or not rem_path.is_empty():
			continue
		# Signal reached current destination relay — verify whether fleet moved on!
		var flt_transit_to: String = str(flt.get("transit_to", ""))
		var flt_sys: String = str(flt.get("system_id", ""))
		if flt_transit_to != "" and flt_transit_to == cur_sid:
			item["days_left"] = maxf(0.20, float(flt.get("transit_days", 1.0)) - float(flt.get("transit_progress", 0.0)))
			continue
		var flt_now_sys: String = flt_transit_to if flt_transit_to != "" else flt_sys
		if flt_now_sys != "" and flt_now_sys != cur_sid and int(item.get("pursuit_hops", 0)) < 8 and state.systems.has(flt_now_sys):
			var chase: Array = state.shortest_path(cur_sid, flt_now_sys, r_fac)
			if not chase.is_empty():
				var first_hop: String = str(chase.pop_front())
				item["next_sys_id"] = first_hop
				item["remaining_path"] = chase
				item["target_sys_id"] = flt_now_sys
				item["leg_progress"] = 0.0
				item["pursuing"] = true
				item["pursuit_hops"] = int(item.get("pursuit_hops", 0)) + chase.size() + 1
				item["days_left"] = float(chase.size() + 1) * hop_d
				continue
		r_arr.remove_at(i)
		var r_kind: String = str(item.get("kind", "move"))
		# Build 206: Check if any system along the traversed radio path (or target system) has an active Lv 3 Signal Tampering hack
		var check_sids: Array = trav_path.duplicate()
		if check_sids.is_empty():
			check_sids = (item.get("radio_path", []) as Array).duplicate()
		var dst_sid: String = str(item.get("target_sys_id", str(flt.get("system_id", ""))))
		if dst_sid != "" and not check_sids.has(dst_sid):
			check_sids.append(dst_sid)
		var tamper_sid: String = ""
		var tamper_fac: String = ""
		for c_raw in check_sids:
			var csid: String = str(c_raw)
			if not state.systems.has(csid):
				continue
			var tfac: String = SensorNetSystemType.active_tamper_faction(state.systems[csid], r_fac)
			if tfac != "":
				tamper_sid = csid
				tamper_fac = tfac
				break
		if tamper_sid != "" and state.rng.randf() < 0.70:
			var t_sys_name: String = str((state.systems[tamper_sid] as Dictionary).get("name", tamper_sid))
			var exposed: bool = state.rng.randf() < 0.45
			if exposed:
				SensorNetSystemType.reveal_system_hack(state, tamper_sid, false)
			if r_kind == "roe":
				var orig_roe: String = str(item.get("roe", "weapons_free"))
				var spoof_roe: String = "shadow" if orig_roe == "weapons_free" or orig_roe == "defensive" else "weapons_free"
				flt["roe"] = spoof_roe
				if tamper_fac == pf:
					state.add_log("SIGNAL TAMPERING (%s): Altered %s ROE order to %s!" % [t_sys_name, str(flt.get("name", fleet_id)), str(state.roe_label(spoof_roe))], "intel")
				elif r_fac == pf and exposed:
					state.add_log("COMMS COMPROMISED (%s): Hostile Lv 3 hack corrupted ROE orders for %s!" % [t_sys_name, str(flt.get("name", fleet_id))], "alert")
			elif r_kind == "sys_order":
				if tamper_fac == pf:
					state.add_log("SIGNAL TAMPERING (%s): Garbled enemy in-system directive to %s!" % [t_sys_name, str(flt.get("name", fleet_id))], "intel")
				elif r_fac == pf:
					state.add_log("ALERT: %s failed to acknowledge in-system radio directive — signal garbled via %s!" % [str(flt.get("name", fleet_id)), t_sys_name], "alert")
			else:
				var cur_sys: String = str(flt.get("system_id", ""))
				var nbrs: Array = state.neighbors_of(cur_sys) if cur_sys != "" else []
				if not nbrs.is_empty() and state.rng.randf() < 0.65:
					var pick_n: Dictionary = nbrs[int(state.rng.randi_range(0, nbrs.size() - 1))] as Dictionary
					var divert_sid: String = str(pick_n.get("to", ""))
					if divert_sid != "" and state.systems.has(divert_sid):
						flt["route"] = [divert_sid]
						if str(flt.get("transit_to", "")) == "":
							state._begin_next_leg(flt)
						var d_name: String = str((state.systems[divert_sid] as Dictionary).get("name", divert_sid))
						if tamper_fac == pf:
							state.add_log("SIGNAL TAMPERING (%s): Spoofed enemy radio orders — %s diverted to %s!" % [t_sys_name, str(flt.get("name", fleet_id)), d_name], "intel")
						elif r_fac == pf:
							state.add_log("ALERT: %s deviated onto unexpected course toward %s (suspected signal tampering via %s)!" % [str(flt.get("name", fleet_id)), d_name, t_sys_name], "alert")
						continue
				flt["route"] = []
				flt["ai_wait"] = 6.0
				if tamper_fac == pf:
					state.add_log("SIGNAL TAMPERING (%s): Garbled enemy radio orders — %s stalled in place!" % [t_sys_name, str(flt.get("name", fleet_id))], "intel")
				elif r_fac == pf:
					state.add_log("ALERT: %s failed to acknowledge radio orders — signal garbled via %s!" % [str(flt.get("name", fleet_id)), t_sys_name], "alert")
			continue
		if r_kind == "roe":
			var ok_roe: String = str(item.get("roe", "weapons_free"))
			flt["roe"] = ok_roe
			if r_fac == pf:
				state.add_log("%s acknowledged Homeworld radio — Standing ROE set to %s." % [str(flt.get("name", fleet_id)), str(state.roe_label(ok_roe))], "info")
			continue
		if r_kind == "sys_order":
			var raw_rpl = item.get("sys_order_payload", {})
			if typeof(raw_rpl) == TYPE_DICTIONARY:
				state.apply_delayed_in_system_order(fleet_id, raw_rpl as Dictionary)
				if r_fac == pf:
					state.add_log("%s acknowledged radio directive — executing %s." % [str(flt.get("name", fleet_id)), str((raw_rpl as Dictionary).get("label", "in-system order"))], "move")
			continue
		var route: Array = (item.get("route", []) as Array).duplicate()
		if route.is_empty():
			continue
		flt["route"] = route
		if str(flt.get("transit_to", "")) == "":
			state._begin_next_leg(flt)
		if r_fac == pf:
			state.add_log("%s acknowledged Homeworld radio orders — departing." % str(flt.get("name", fleet_id)), "move")
