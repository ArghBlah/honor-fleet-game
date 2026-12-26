# Build 112 (Slice 4): Frontier Operations — Targeted Depot Raiding, Claim Space Stations & Hidden Pirate Bases.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
class_name FrontierOps
extends RefCounted

const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const PirateOpsType = preload("res://scripts/strategic/pirate_ops.gd")
const CivilianTrafficType = preload("res://scripts/strategic/civilian_traffic.gd")

const CLAIM_COST_CR := 750
const CLAIM_COST_SPARES := 160
const CLAIM_BUILD_DAYS := 180.0
const COLONY_CONVOY_INTERVAL_DAYS := 22.0
const RAID_COOLDOWN_DAYS := 30.0
const RAID_PENALTY_MONTHS := 4
const RAID_REPAIR_DAYS_PER_MONTH := 30.0
const MAX_ACTIVE_PIRATE_FLEETS := 4
const PIRATE_SPAWN_INTERVAL_DAYS := 75.0
const PIRATE_BASE_LOOT_CR := 350
const PIRATE_BASE_LOOT_SPARES := 90
const PIRATE_BASE_LOOT_MISSILES := 250
const PIRATE_BASE_APPROVAL_BONUS := 6.0


static func init_frontier(state) -> void:
	if typeof(state.claim_projects) != TYPE_DICTIONARY:
		state.claim_projects = {}
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		if not s.has("raid_msl_months"):
			s["raid_msl_months"] = 0
		else:
			s["raid_msl_months"] = clampi(int(s["raid_msl_months"]), 0, 12)
		if not s.has("raid_spr_months"):
			s["raid_spr_months"] = 0
		else:
			s["raid_spr_months"] = clampi(int(s["raid_spr_months"]), 0, 12)
		if not s.has("raid_msl_days") or float(s.get("raid_msl_days", 0.0)) <= 0.0:
			s["raid_msl_days"] = float(int(s["raid_msl_months"])) * RAID_REPAIR_DAYS_PER_MONTH
		else:
			s["raid_msl_days"] = clampf(float(s["raid_msl_days"]), 0.0, 12.0 * RAID_REPAIR_DAYS_PER_MONTH)
		if not s.has("raid_spr_days") or float(s.get("raid_spr_days", 0.0)) <= 0.0:
			s["raid_spr_days"] = float(int(s["raid_spr_months"])) * RAID_REPAIR_DAYS_PER_MONTH
		else:
			s["raid_spr_days"] = clampf(float(s["raid_spr_days"]), 0.0, 12.0 * RAID_REPAIR_DAYS_PER_MONTH)
		if not s.has("raid_cooldown_day"):
			s["raid_cooldown_day"] = -999.0
		if not s.has("surveyed"):
			s["surveyed"] = (str(s.get("owner", "")) != "")
		if bool(s.get("pirate_den", false)):
			if not s.has("pirate_base_alive"):
				s["pirate_base_alive"] = true
			if not s.has("pirate_spawn_timer"):
				s["pirate_spawn_timer"] = float(state.rng.randf_range(90.0, 135.0))
		else:
			s["pirate_base_alive"] = false


static func can_raid_depot(state, faction_id: String, sys_id: String, raider_pos: Variant = null) -> Dictionary:
	if not state.systems.has(sys_id):
		return {"ok": false, "msg": "Unknown star system."}
	var s: Dictionary = state.systems[sys_id]
	var owner_id := str(s.get("owner", ""))
	if owner_id == "" or owner_id == faction_id or not state.is_hostile(faction_id, owner_id):
		return {"ok": false, "msg": "System is not controlled by a hostile empire."}
	var has_friendly := false
	for flt_item in state.fleets_in_system(sys_id):
		var flt: Dictionary = flt_item
		var ff := str(flt.get("faction", ""))
		if ff == faction_id:
			has_friendly = true
		elif ff == owner_id or state.is_hostile(faction_id, ff):
			if typeof(raider_pos) == TYPE_VECTOR2:
				var def_raw: Variant = flt.get("sys_pos", null)
				if typeof(def_raw) == TYPE_VECTOR2 and (def_raw as Vector2).distance_to(raider_pos as Vector2) > 115.0:
					continue
			return {"ok": false, "msg": "Clear defending warships from orbit before raiding depots."}
	if not has_friendly:
		return {"ok": false, "msg": "Station a friendly fleet in orbit to raid enemy depots."}
	var last_day := float(s.get("raid_cooldown_day", -999.0))
	var rem := RAID_COOLDOWN_DAYS - (float(state.day_float) - last_day)
	if rem > 0.1:
		return {"ok": false, "msg": "Depots recently hit — next raid ready in %d days." % ceili(rem)}
	return {"ok": true, "msg": "Ready to raid %s depots." % str(s["name"])}


static func raid_enemy_depot(state, faction_id: String, sys_id: String, target_kind: String, raider_pos: Variant = null) -> Dictionary:
	var chk := can_raid_depot(state, faction_id, sys_id, raider_pos)
	if not bool(chk["ok"]):
		return chk
	if target_kind != "munitions" and target_kind != "spares":
		return {"ok": false, "msg": "Choose either 'munitions' or 'spares' as the depot raid target."}
	var s: Dictionary = state.systems[sys_id]
	var victim_id := str(s["owner"])
	var v_emp: Dictionary = state.empires.get(victim_id, {})
	var a_emp: Dictionary = state.empires.get(faction_id, {})
	s["raid_cooldown_day"] = float(state.day_float)
	var destroyed := 0
	var sys_name := str(s["name"])
	if target_kind == "munitions":
		var raw_dmg := int(state.rng.randi_range(180, 320))
		if not v_emp.is_empty():
			destroyed = BuLogType.take_empire_missiles(v_emp, "standard", raw_dmg)
			if destroyed < raw_dmg:
				for mt_r in ["extended", "stealth", "ew", "probe"]:
					if destroyed >= raw_dmg:
						break
					destroyed += BuLogType.take_empire_missiles(v_emp, mt_r, raw_dmg - destroyed)
		else:
			destroyed = raw_dmg
		s["raid_msl_months"] = RAID_PENALTY_MONTHS
		s["raid_msl_days"] = float(RAID_PENALTY_MONTHS) * RAID_REPAIR_DAYS_PER_MONTH
		if faction_id == "pirates":
			if destroyed > 0:
				PirateOpsType.record_pirate_booty(state, "missiles", roundi(float(destroyed) * 0.65), "Raided from %s munitions depot" % sys_name)
			for pf_r in state.fleets_in_system(sys_id):
				if str((pf_r as Dictionary).get("faction", "")) == "pirates":
					(pf_r as Dictionary)["raider_fading"] = true
		if not a_emp.is_empty():
			a_emp["approval"] = clampf(float(a_emp["approval"]) + 1.5, 5.0, 100.0)
		if faction_id == str(state.player_faction):
			state.add_log("DEPOT RAID (MUNITIONS): Struck %s ordnance bunkers — destroyed %d enemy missiles & halved local missile output for %d mo!" % [
				sys_name, destroyed, RAID_PENALTY_MONTHS], "battle")
		elif victim_id == str(state.player_faction):
			state.add_log("ENEMY RAID ALERT: Hostile raiders bombed our %s munitions depot (-%d missiles, -50%% local output for %d mo)!" % [
				sys_name, destroyed, RAID_PENALTY_MONTHS], "alert")
		return {"ok": true, "destroyed": destroyed, "msg": "Raided %s Munitions Depot (-%d enemy missiles, 4 mo output halved)." % [sys_name, destroyed]}
	else:
		var raw_spr := int(state.rng.randi_range(45, 85))
		if not v_emp.is_empty():
			destroyed = mini(int(v_emp["spares"]), raw_spr)
			v_emp["spares"] = maxi(0, int(v_emp["spares"]) - raw_spr)
		else:
			destroyed = raw_spr
		s["raid_spr_months"] = RAID_PENALTY_MONTHS
		s["raid_spr_days"] = float(RAID_PENALTY_MONTHS) * RAID_REPAIR_DAYS_PER_MONTH
		if faction_id == "pirates":
			if destroyed > 0:
				PirateOpsType.record_pirate_booty(state, "spares", roundi(float(destroyed) * 0.65), "Raided from %s spares depot" % sys_name)
			for pf_r2 in state.fleets_in_system(sys_id):
				if str((pf_r2 as Dictionary).get("faction", "")) == "pirates":
					(pf_r2 as Dictionary)["raider_fading"] = true
		if not a_emp.is_empty():
			a_emp["approval"] = clampf(float(a_emp["approval"]) + 1.5, 5.0, 100.0)
		if faction_id == str(state.player_faction):
			state.add_log("DEPOT RAID (SPARES): Hit %s supply yards — destroyed %d enemy spares & slowed local spares/yard work for %d mo!" % [
				sys_name, destroyed, RAID_PENALTY_MONTHS], "battle")
		elif victim_id == str(state.player_faction):
			state.add_log("ENEMY RAID ALERT: Hostile raiders struck our %s spares depot (-%d spares, -50%% spares & -35%% yard speed for %d mo)!" % [
				sys_name, destroyed, RAID_PENALTY_MONTHS], "alert")
		return {"ok": true, "destroyed": destroyed, "msg": "Raided %s Spares Depot (-%d enemy spares, 4 mo yard/spares penalty)." % [sys_name, destroyed]}


static func can_start_claim_station(state, faction_id: String, sys_id: String) -> Dictionary:
	if not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid star system."}
	var s: Dictionary = state.systems[sys_id]
	if str(s.get("owner", "")) != "":
		return {"ok": false, "msg": "%s is already claimed." % str(s["name"])}
	if bool(s.get("pirate_base_alive", false)):
		return {"ok": false, "msg": "Destroy the Pirate Base in %s before constructing a Claim Station." % str(s["name"])}
	if state.claim_projects.has(sys_id):
		var cp: Dictionary = state.claim_projects[sys_id]
		return {"ok": false, "msg": "Claim Station already under construction (%d%%)." % roundi(100.0 * float(cp["days_done"]) / maxf(1.0, float(cp["days_total"])))}
	var has_guard := false
	for flt_item in state.fleets_in_system(sys_id):
		var flt: Dictionary = flt_item
		var ff := str(flt.get("faction", ""))
		if ff == faction_id:
			has_guard = true
		elif state.is_hostile(faction_id, ff):
			return {"ok": false, "msg": "Clear hostile fleets from %s before starting construction." % str(s["name"])}
	if not has_guard:
		return {"ok": false, "msg": "Station a friendly fleet in %s orbit to guard construction." % str(s["name"])}
	var emp: Dictionary = state.empires[faction_id]
	if float(emp["treasury"]) < float(CLAIM_COST_CR):
		return {"ok": false, "msg": "Need %d Cr to commission a Claim Space Station." % CLAIM_COST_CR}
	if int(emp["spares"]) < CLAIM_COST_SPARES:
		return {"ok": false, "msg": "Need %d Spares to fabricate a Claim Space Station." % CLAIM_COST_SPARES}
	return {"ok": true, "msg": "Ready to construct Claim Space Station (%d Cr, %d Spares, %dd)." % [CLAIM_COST_CR, CLAIM_COST_SPARES, int(CLAIM_BUILD_DAYS)]}


static func start_claim_station(state, faction_id: String, sys_id: String) -> Dictionary:
	var chk := can_start_claim_station(state, faction_id, sys_id)
	if not bool(chk["ok"]):
		return chk
	var emp: Dictionary = state.empires[faction_id]
	emp["treasury"] = float(emp["treasury"]) - float(CLAIM_COST_CR)
	emp["spares"] = int(emp["spares"]) - CLAIM_COST_SPARES
	var s: Dictionary = state.systems[sys_id]
	var orig_sys: String = BuPersType.nearest_supply_origin(state, faction_id, sys_id)
	state.claim_projects[sys_id] = {
		"sys_id": sys_id,
		"faction": faction_id,
		"origin_sys_id": orig_sys,
		"days_done": 0.0,
		"days_total": CLAIM_BUILD_DAYS,
		"convoy_timer": 6.0,
		"convoys_delivered": 0,
		"convoys_lost": 0,
		"paused": false,
	}
	if orig_sys != "" and orig_sys != sys_id:
		CivilianTrafficType.spawn_colony_convoy(state, faction_id, orig_sys, sys_id)
	if faction_id == str(state.player_faction):
		state.add_log("FRONTIER EXPANSION: Began heavy Claim Station in %s (%d Cr, %d Spares, %dd base — escort incoming Colony Convoys to accelerate construction!)." % [
			str(s["name"]), CLAIM_COST_CR, CLAIM_COST_SPARES, int(CLAIM_BUILD_DAYS)], "econ")
	return {"ok": true, "msg": "Claim Space Station begun in %s (%dd base, escort colony convoys!)." % [str(s["name"]), int(CLAIM_BUILD_DAYS)]}


static func can_assault_pirate_base(state, faction_id: String, sys_id: String) -> Dictionary:
	if not state.systems.has(sys_id):
		return {"ok": false, "msg": "Unknown system."}
	var s: Dictionary = state.systems[sys_id]
	if not bool(s.get("pirate_base_alive", false)) or not bool(s.get("den_discovered", false)):
		return {"ok": false, "msg": "No discovered Pirate Base in this system."}
	var friendly_here: Array = []
	for flt_item in state.fleets_in_system(sys_id):
		if str((flt_item as Dictionary).get("faction", "")) == faction_id:
			friendly_here.append(flt_item)
	if friendly_here.is_empty():
		return {"ok": false, "msg": "Move a friendly fleet into %s orbit to assault the Pirate Base." % str(s["name"])}
	return {"ok": true, "fleets": friendly_here, "msg": "Ready to assault the Pirate Base in %s." % str(s["name"])}


static func start_pirate_base_assault(state, faction_id: String, sys_id: String) -> Dictionary:
	var chk := can_assault_pirate_base(state, faction_id, sys_id)
	if not bool(chk["ok"]):
		return chk
	if not state.pending_encounter.is_empty():
		return {"ok": false, "msg": "Resolve the current battle first."}
	var s: Dictionary = state.systems[sys_id]
	var pf_ids: Array = []
	var pp := 0.0
	for flt_item in (chk["fleets"] as Array):
		var flt: Dictionary = flt_item
		pf_ids.append(str(flt["id"]))
		pp += float(state.fleet_power(flt))
	var hf_ids: Array = []
	var hp := 92.0 # Armed Schronienie Pirate Transfer Station + garrison
	for flt_item in state.fleets_in_system(sys_id):
		var flt: Dictionary = flt_item
		if str(flt.get("faction", "")) == "pirates":
			hf_ids.append(str(flt["id"]))
			hp += float(state.fleet_power(flt))
	var st_uid := "pbase_%s" % sys_id
	var base_ships := [
		{
			"uid": st_uid,
			"name": "%s Pirate Base" % str(s["name"]),
			"class_id": "schronienie",
			"hull_pct": 100.0,
			"mag_pct": 100.0,
			"cm_pct": 100.0,
			"impeller_damage": 0,
			"kills": 0,
		},
	]
	if hf_ids.is_empty():
		# Always pair the station with a local Corsair defense picket so the battle feels authentic
		base_ships.append({
			"uid": "pguard_%s_1" % sys_id,
			"name": "CRS Base Defender",
			"class_id": "liberator",
			"hull_pct": 100.0,
			"mag_pct": 100.0,
			"cm_pct": 100.0,
			"impeller_damage": 0,
			"kills": 0,
		})
		hp += 20.0
	for bsh in base_ships:
		BuPersType.ensure_ship_staffing(state, bsh as Dictionary, "pirates")
		BuLogType.ensure_ship_ordnance(state, bsh as Dictionary, "pirates")
	var enc := {
		"encounter_kind": "pirate_base",
		"station_uid": st_uid,
		"base_ships": base_ships,
		"system_id": sys_id,
		"system_name": str(s["name"]),
		"player_fleet_id": str(pf_ids[0]),
		"player_fleet_ids": pf_ids,
		"hostile_fleet_id": str(hf_ids[0]) if not hf_ids.is_empty() else "",
		"hostile_fleet_ids": hf_ids,
		"hostile_faction": "pirates",
		"player_power": pp,
		"hostile_power": hp,
	}
	state.pending_encounter = enc
	return {"ok": true, "encounter": enc, "msg": "Launching assault on %s Pirate Base!" % str(s["name"])}


static func resolve_pirate_base_destroyed(state, sys_id: String, victor_faction: String) -> String:
	if not state.systems.has(sys_id):
		return ""
	var s: Dictionary = state.systems[sys_id]
	s["pirate_den"] = false
	s["pirate_base_alive"] = false
	s["den_discovered"] = false
	PirateOpsType.on_pirate_base_destroyed(state, sys_id)
	if state.empires.has(victor_faction):
		var emp: Dictionary = state.empires[victor_faction]
		emp["treasury"] = float(emp["treasury"]) + float(PIRATE_BASE_LOOT_CR)
		emp["spares"] = int(emp["spares"]) + PIRATE_BASE_LOOT_SPARES
		BuLogType.add_empire_missiles(emp, "standard", PIRATE_BASE_LOOT_MISSILES)
		emp["approval"] = clampf(float(emp["approval"]) + PIRATE_BASE_APPROVAL_BONUS, 5.0, 100.0)
	var note := " %s Pirate Base DESTROYED! Seized +%d Cr, +%d Spares, +%d Missiles (+%.0f%% Gov Approval) — system now clear to claim!" % [
		str(s["name"]), PIRATE_BASE_LOOT_CR, PIRATE_BASE_LOOT_SPARES, PIRATE_BASE_LOOT_MISSILES, PIRATE_BASE_APPROVAL_BONUS]
	return note


static func step_days(state, dt_days: float) -> void:
	if dt_days <= 0.0:
		return
	# 1. Step active Claim Space Station construction projects
	var done_ids: Array = []
	var aborted_ids: Array = []
	for sid in state.claim_projects.keys():
		var cp: Dictionary = state.claim_projects[sid]
		if not state.systems.has(sid):
			aborted_ids.append(str(sid))
			continue
		var s: Dictionary = state.systems[sid]
		var fac := str(cp["faction"])
		var has_guard := false
		var has_hostile := false
		for flt_item in state.fleets_in_system(str(sid)):
			var ff := str((flt_item as Dictionary).get("faction", ""))
			if ff == fac:
				has_guard = true
			elif state.is_hostile(fac, ff):
				has_hostile = true
		if has_hostile and not has_guard:
			aborted_ids.append(str(sid))
			if fac == str(state.player_faction):
				state.add_log("CLAIM STATION LOST: Hostile forces destroyed our unguarded Claim Station site in %s!" % str(s["name"]), "alert")
			continue
		cp["paused"] = not has_guard
		if has_guard:
			cp["days_done"] = float(cp.get("days_done", 0.0)) + dt_days
			cp["convoy_timer"] = float(cp.get("convoy_timer", COLONY_CONVOY_INTERVAL_DAYS)) - dt_days
			if float(cp["convoy_timer"]) <= 0.0:
				cp["convoy_timer"] = COLONY_CONVOY_INTERVAL_DAYS
				var orig_s: String = str(cp.get("origin_sys_id", ""))
				if orig_s == "" or not state.systems.has(orig_s):
					orig_s = BuPersType.nearest_supply_origin(state, fac, str(sid))
					cp["origin_sys_id"] = orig_s
				if orig_s != "" and orig_s != str(sid):
					CivilianTrafficType.spawn_colony_convoy(state, fac, orig_s, str(sid))
			if float(cp["days_done"]) >= float(cp.get("days_total", CLAIM_BUILD_DAYS)):
				done_ids.append(str(sid))
	for aid in aborted_ids:
		state.claim_projects.erase(str(aid))
	for dsid in done_ids:
		var cp: Dictionary = state.claim_projects[dsid]
		var fac := str(cp["faction"])
		var s: Dictionary = state.systems[dsid]
		s["owner"] = fac
		s["station"] = true
		s["depot_level"] = maxi(1, int(s.get("depot_level", 1)))
		s["prod_focus"] = str(s.get("prod_focus", "balanced"))
		if state.empires.has(fac):
			var emp: Dictionary = state.empires[fac]
			emp["approval"] = clampf(float(emp["approval"]) + 4.0, 5.0, 100.0)
		# Frontier expansion friction with rival empires bordering the newly claimed system
		var nudged_rivals: Dictionary = {}
		for nb in state.neighbors_of(dsid):
			var nsid := str((nb as Dictionary).get("to", ""))
			if not state.systems.has(nsid):
				continue
			var n_own := str((state.systems[nsid] as Dictionary).get("owner", ""))
			if n_own != "" and n_own != fac and state.PLAYABLE_FACTIONS.has(n_own) and not nudged_rivals.has(n_own):
				nudged_rivals[n_own] = true
				var dk := str(state.diplo_key(fac, n_own))
				state.relations[dk] = clampi(int(state.relations.get(dk, 0)) - 3, -100, 100)
		if fac == str(state.player_faction):
			state.add_log("SYSTEM CLAIMED: Claim Space Station completed in %s! System joined your empire (+4%% Gov Approval)." % str(s["name"]), "econ")
			state.check_command_span_dispatch()
		else:
			var fac_short := str((state.FACTION_DEFS.get(fac, {}) as Dictionary).get("short", fac.capitalize()))
			state.add_log("FRONTIER EXPANSION: %s completed a Claim Space Station in %s." % [fac_short, str(s["name"])], "info")
		state.claim_projects.erase(dsid)

	# 2. Periodic Pirate Base raider pack spawning (cap scales dynamically with living pirate dens)
	var pirate_count := 0
	for fid in state.fleets.keys():
		if str((state.fleets[fid] as Dictionary).get("faction", "")) == "pirates":
			pirate_count += 1
	var alive_dens := 0
	for d_sid in state.systems.keys():
		if bool((state.systems[d_sid] as Dictionary).get("pirate_base_alive", false)):
			alive_dens += 1
	var dyn_pirate_cap: int = PirateOpsType.target_pirate_fleet_cap(state, alive_dens)
	if pirate_count < dyn_pirate_cap:
		var spawn_iv: float = PirateOpsType.pirate_spawn_interval(state)
		for sid in state.systems.keys():
			var s: Dictionary = state.systems[sid]
			if not bool(s.get("pirate_base_alive", false)):
				continue
			s["pirate_spawn_timer"] = float(s.get("pirate_spawn_timer", spawn_iv)) - dt_days
			if float(s["pirate_spawn_timer"]) <= 0.0 and pirate_count < dyn_pirate_cap:
				s["pirate_spawn_timer"] = spawn_iv + float(state.rng.randf_range(-12.0, 22.0))
				var pack_n := "Corsair Pack %d" % int(state.next_fleet_id)
				var p_hulls: Array = PirateOpsType.spawn_tier_hulls(state)
				var new_flt: Dictionary = state._create_fleet("pirates", pack_n, str(sid), "raider", p_hulls)
				for psh in (new_flt.get("ships", []) as Array):
					BuPersType.ensure_ship_staffing(state, psh as Dictionary, "pirates")
					BuLogType.ensure_ship_ordnance(state, psh as Dictionary, "pirates")
				PirateOpsType.apply_escalation_to_fleet(state, new_flt)
				pirate_count += 1
				if bool(s.get("den_discovered", false)):
					state.add_log("PIRATE ALERT: %s Pirate Base launched fresh raider squadron (%s)!" % [str(s["name"]), pack_n], "alert")

	# 3. Daily automatic depot raid repairs (halved while blockaded; syncs integer months + logs restoration)
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		var repair_rate := 0.5 if str(s.get("blockaded_by", "")) != "" else 1.0
		var is_player_sys := str(s.get("owner", "")) == str(state.player_faction)
		for pair in [["raid_msl_months", "raid_msl_days", "munitions"], ["raid_spr_months", "raid_spr_days", "spares"]]:
			var mo_key := str(pair[0])
			var day_key := str(pair[1])
			var kind_lbl := str(pair[2])
			var mo := clampi(int(s.get(mo_key, 0)), 0, 12)
			var days := maxf(0.0, float(s.get(day_key, 0.0)))
			if mo <= 0 and days <= 0.0:
				continue
			if mo > 0 and (days <= 0.0 or ceili(days / RAID_REPAIR_DAYS_PER_MONTH) < mo):
				days = float(mo) * RAID_REPAIR_DAYS_PER_MONTH
			days = maxf(0.0, days - dt_days * repair_rate)
			s[day_key] = days
			if days <= 0.001:
				s[day_key] = 0.0
				s[mo_key] = 0
				if is_player_sys:
					state.add_log("BuLog: %s %s depot completed automatic raid repairs (full output restored)." % [str(s.get("name", sid)), kind_lbl], "econ")
			else:
				s[mo_key] = maxi(1, ceili(days / RAID_REPAIR_DAYS_PER_MONTH))


static func monthly_tick(state) -> void:
	# 1. AI raiders hit undefended hostile border depots (pirates raid aggressively)
	for flt_id in state.fleets.keys():
		var flt: Dictionary = state.fleets[flt_id]
		var ff := str(flt.get("faction", ""))
		if ff == str(state.player_faction) or str(flt.get("transit_to", "")) != "":
			continue
		var sid := str(flt.get("system_id", ""))
		var chk := can_raid_depot(state, ff, sid)
		var raid_chance: float = 0.78 if ff == "pirates" else 0.45
		if bool(chk["ok"]) and float(state.rng.randf()) < raid_chance:
			var kind := "munitions" if float(state.rng.randf()) < 0.55 else "spares"
			raid_enemy_depot(state, ff, sid, kind)
	# 3. AI playable empires organically claim adjacent unclaimed frontier stars
	_ai_frontier_claim_tick(state)


static func _ai_frontier_claim_tick(state) -> void:
	var max_concurrent := 2 if state.systems.size() >= 50 else 1
	for fid in state.PLAYABLE_FACTIONS:
		var f_str := str(fid)
		if f_str == str(state.player_faction) or not state.empires.has(f_str):
			continue
		var emp: Dictionary = state.empires[f_str]
		if float(emp.get("debt_cr", 0.0)) > 0.01:
			continue
		var at_war := false
		for other_f in state.PLAYABLE_FACTIONS:
			var o_str := str(other_f)
			if o_str != f_str and state.empires.has(o_str) and bool(state.is_hostile(f_str, o_str)):
				at_war = true
				break
		var treas := float(emp.get("treasury", 0.0))
		if at_war and treas < float(CLAIM_COST_CR) + 600.0:
			continue
		if treas < float(CLAIM_COST_CR) + 220.0 or int(emp.get("spares", 0)) < CLAIM_COST_SPARES + 45:
			continue
		var active_claims := 0
		for csid in state.claim_projects.keys():
			if str((state.claim_projects[csid] as Dictionary).get("faction", "")) == f_str:
				active_claims += 1
		if active_claims >= max_concurrent:
			continue
		var span_info: Dictionary = state.command_span_info(f_str)
		var excess := int(span_info.get("excess", 0))
		if excess >= 4 and treas < 1800.0:
			continue
		# Find unclaimed, non-pirate-den systems adjacent to owned territory
		var border_scored: Array = []
		var seen_cands: Dictionary = {}
		for sid in state.systems.keys():
			if str((state.systems[sid] as Dictionary).get("owner", "")) != f_str:
				continue
			for nb in state.neighbors_of(str(sid)):
				var nsid := str((nb as Dictionary).get("to", ""))
				if seen_cands.has(nsid) or not state.systems.has(nsid) or state.claim_projects.has(nsid):
					continue
				var ns: Dictionary = state.systems[nsid]
				if str(ns.get("owner", "")) != "" or bool(ns.get("pirate_base_alive", false)):
					continue
				seen_cands[nsid] = true
				var has_wh := false
				var ns_nbs: Array = state.neighbors_of(nsid)
				for n2 in ns_nbs:
					if bool((n2 as Dictionary).get("wormhole", false)):
						has_wh = true
						break
				var has_friendly := false
				for flt_i in state.fleets_in_system(nsid):
					if str((flt_i as Dictionary).get("faction", "")) == f_str:
						has_friendly = true
						break
				var c_sc: float = float(ns.get("econ", 0)) * 1.2 + float(ns.get("spares", 0)) * 0.6 + float(ns.get("missiles", 0)) * 0.3
				if has_wh:
					c_sc += 35.0
				if ns_nbs.size() >= 4:
					c_sc += 12.0
				if has_friendly:
					c_sc += 25.0
				c_sc += float(state.rng.randf_range(0.0, 6.0))
				border_scored.append({"sid": nsid, "score": c_sc})
		if border_scored.is_empty():
			continue
		border_scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return float(a["score"]) > float(b["score"])
		)
		# First try starting a claim where an AI fleet is already on station (highest value first)
		var started := false
		for cs_item in border_scored:
			var csid := str((cs_item as Dictionary)["sid"])
			var chk := can_start_claim_station(state, f_str, csid)
			if bool(chk["ok"]) and float(state.rng.randf()) < 0.72:
				start_claim_station(state, f_str, csid)
				started = true
				break
		if started or float(state.rng.randf()) > 0.45:
			continue
		# Otherwise dispatch one idle patrol fleet to the highest-scoring adjacent unclaimed star
		var target_sid := str((border_scored[0] as Dictionary)["sid"])
		for flt_id in state.fleets.keys():
			var flt: Dictionary = state.fleets[flt_id]
			if str(flt.get("faction", "")) != f_str or str(flt.get("role", "")) != "patrol":
				continue
			if str(flt.get("transit_to", "")) != "" or not (flt.get("route", []) as Array).is_empty():
				continue
			var cur_s := str(flt.get("system_id", ""))
			if state.claim_projects.has(cur_s) or str(flt.get("ai_claim_target", "")) != "":
				continue
			if state.order_fleet_move(str(flt_id), target_sid):
				flt["ai_claim_target"] = target_sid
			break


static func sanitize_claims(state, raw_dict: Dictionary) -> Dictionary:
	var out := {}
	for sid in raw_dict.keys():
		var s_str := str(sid)
		if typeof(raw_dict[sid]) != TYPE_DICTIONARY or not state.systems.has(s_str):
			continue
		if str((state.systems[s_str] as Dictionary).get("owner", "")) != "":
			continue
		var d: Dictionary = (raw_dict[sid] as Dictionary).duplicate(true)
		var fac := str(d.get("faction", ""))
		if fac == "" or not state.PLAYABLE_FACTIONS.has(fac) or not state.empires.has(fac):
			continue
		d["sys_id"] = s_str
		d["faction"] = fac
		d["days_done"] = clampf(float(d.get("days_done", 0.0)), 0.0, 500.0)
		d["days_total"] = clampf(float(d.get("days_total", CLAIM_BUILD_DAYS)), 10.0, 500.0)
		d["paused"] = bool(d.get("paused", false))
		out[s_str] = d
	return out
