# Build 151: The Admiralty Chronicle — Slice C: Detached Character Flashpoints (Playable Adventures).
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
# Rare (~1-2/yr), voluntary 3-5 min Honorverse small-unit tactical adventures starring LACs, Q-Ships,
# light cruisers/destroyers, and diplomatic shuttles, with lasting story-hook failure consequences
# (Capture -> live PirateOps ransom/rescue, Scar -> Spotlight Cast scarred flag, Scandal -> domestic fallout).
class_name FlashpointOps
extends RefCounted

const SpotlightChronicleType = preload("res://scripts/strategic/spotlight_chronicle.gd")
const DomesticFactionsType = preload("res://scripts/strategic/domestic_factions.gd")
const PirateOpsType = preload("res://scripts/strategic/pirate_ops.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const FactionVoiceType = preload("res://scripts/strategic/faction_voice.gd")
const DiplomacySystemType = preload("res://scripts/strategic/diplomacy_system.gd")

const FIRST_FLASHPOINT_DAY := 55.0
const COOLDOWN_MIN_DAYS := 170.0
const COOLDOWN_MAX_DAYS := 220.0
const RESPONSE_WINDOW_DAYS := 90.0

const SCENARIOS := [
	{
		"kind": "customs_intercept",
		"title": "Customs Intercept",
		"short_title": "Customs Intercept",
		"friendly_label": "Customs Inspection Detachment",
		"hostile_label": "Syndicate Smuggler Escort",
		"friendly_classes": ["falcon", "basic_lac"],
		"hostile_classes": ["liberator", "gryf"],
		"hostile_faction": "pirates",
		"auto_odds": 68,
		"reward_cr": 140,
		"reward_spares": 30,
		"reward_approval": 3.0,
		"reward_bloc": "merchants",
		"failure_hook": "scandal",
		"brief": "Customs picket sensors flagged an unregistered heavy freighter running dark through the hyper-limit with armed corsair escorts. Intercept and seize the contraband before they make the alpha wall.",
		"stakes_win": "+140 Cr · +30 Spares · +3% Commerce · Officer Renown",
		"stakes_fail": "Scandal — Smugglers slip the cordon (-6% Commerce, Political Fallout)",
	},
	{
		"kind": "diplomatic_gauntlet",
		"title": "Diplomatic Gauntlet",
		"short_title": "Diplomatic Gauntlet",
		"friendly_label": "Diplomatic Escort Squadron",
		"hostile_label": "Raider Interception Wing",
		"friendly_classes": ["courageous", "pegasus"],
		"hostile_classes": ["cheslav", "gryf"],
		"hostile_faction": "pirates",
		"auto_odds": 64,
		"reward_cr": 160,
		"reward_spares": 20,
		"reward_approval": 4.0,
		"reward_bloc": "nobility",
		"failure_hook": "capture",
		"brief": "A high-priority diplomatic courier shuttle carrying Admiralty plenipotentiaries has been ambushed en route to station orbit. Punch through the raider screen and bring the envoy home.",
		"stakes_win": "+160 Cr · +20 Spares · +4% High Council · Officer Renown",
		"stakes_fail": "Capture — Officer taken prisoner by Corsairs (live ONI Ransom / Rescue Op)",
	},
	{
		"kind": "qship_sting",
		"title": "Q-Ship Sting",
		"short_title": "Q-Ship Sting",
		"friendly_label": "Special Operations Q-Ship Cell",
		"hostile_label": "Corsair Commerce Raiders",
		"friendly_classes": ["wayfarer_q", "basic_lac"],
		"hostile_classes": ["liberator", "bastogne"],
		"hostile_faction": "pirates",
		"auto_odds": 66,
		"reward_cr": 180,
		"reward_spares": 35,
		"reward_approval": 3.5,
		"reward_bloc": "admiralty",
		"failure_hook": "scar",
		"brief": "A disguised Wayfarer Q-Ship has baited a notorious commerce-raider pair into closing inside point-blank missile range. Drop the false bulkheads, unmask the broadside, and crush the ambushers.",
		"stakes_win": "+180 Cr · +35 Spares · +3.5% Admiralty · Officer Renown",
		"stakes_fail": "Scar — Heavy bridge damage; officer survives battle-scarred ([SCARRED])",
	},
	{
		"kind": "stealth_extraction",
		"title": "Stealth Extraction",
		"short_title": "Stealth Extraction",
		"friendly_label": "ONI Extraction Detachment",
		"hostile_label": "Frontier Picket Patrol",
		"friendly_classes": ["falcon", "pegasus"],
		"hostile_classes": ["gryf", "bastogne"],
		"hostile_faction": "pirates",
		"auto_odds": 62,
		"reward_cr": 150,
		"reward_spares": 25,
		"reward_approval": 3.5,
		"reward_bloc": "admiralty",
		"failure_hook": "capture",
		"brief": "An ONI deep-cover asset is trapped aboard a crippled courier packet near the frontier dust belt. Slip past the picket, engage their interceptors, and extract the intelligence team.",
		"stakes_win": "+150 Cr · +25 Spares · +3.5% Admiralty · Officer Renown",
		"stakes_fail": "Capture — Officer captured in frontier ambush (live ONI Ransom / Rescue Op)",
	},
]

# Build 416 (Packet 17): 4 Wartime Flashpoint scenarios targeting active major-power war enemies.
const WARTIME_SCENARIOS := [
	{
		"kind": "wartime_commerce_raid",
		"title": "Wartime Commerce Raid",
		"short_title": "Commerce Raid",
		"friendly_label": "Detached Raiding Division",
		"hostile_label": "{enemy} Escort Screen",
		"friendly_classes": ["courageous", "falcon"],
		"hostile_classes": ["falcon", "basic_lac"],
		"auto_odds": 65,
		"reward_cr": 210,
		"reward_spares": 40,
		"reward_approval": 4.0,
		"reward_bloc": "admiralty",
		"failure_hook": "scar",
		"brief": "ONI hyper-footprints place a lightly escorted {enemy} ordnance convoy crossing the frontier near this system. Strike the escort screen, scatter the freighters, and disrupt enemy war logistics.",
		"stakes_win": "+210 Cr · +40 Spares · +4% Admiralty · Officer Renown",
		"stakes_fail": "Scar — Heavy counter-fire on the bridge; officer survives battle-scarred ([SCARRED])",
	},
	{
		"kind": "wartime_blockade_runner",
		"title": "Blockade Runner Intercept",
		"short_title": "Blockade Runner",
		"friendly_label": "Close Blockade Picket",
		"hostile_label": "{enemy} Fast Dispatch Squadron",
		"friendly_classes": ["falcon", "pegasus"],
		"hostile_classes": ["pegasus", "falcon"],
		"auto_odds": 66,
		"reward_cr": 190,
		"reward_spares": 30,
		"reward_approval": 3.5,
		"reward_bloc": "merchants",
		"failure_hook": "scandal",
		"brief": "A high-acceleration {enemy} dispatch squadron is attempting to run our cordon with encrypted fleet codes and critical missile components. Cut them off before they reach the hyper-limit.",
		"stakes_win": "+190 Cr · +30 Spares · +3.5% Commerce · Officer Renown",
		"stakes_fail": "Scandal — Enemy couriers pierce the cordon (-6% Commerce, Political Fallout)",
	},
	{
		"kind": "wartime_picket_ambush",
		"title": "Forward Picket Ambush",
		"short_title": "Picket Ambush",
		"friendly_label": "Reconnaissance-in-Force Cell",
		"hostile_label": "{enemy} Forward Sensor Picket",
		"friendly_classes": ["courageous", "basic_lac"],
		"hostile_classes": ["courageous", "basic_lac"],
		"auto_odds": 63,
		"reward_cr": 200,
		"reward_spares": 35,
		"reward_approval": 4.0,
		"reward_bloc": "admiralty",
		"failure_hook": "scar",
		"brief": "Forward {enemy} picket cruisers have established an observation screen along our approach vector. Roll in under stealth, blind their telemetry array, and shatter the screen.",
		"stakes_win": "+200 Cr · +35 Spares · +4% Admiralty · Officer Renown",
		"stakes_fail": "Scar — Ambush sprung into counter-salvo; officer survives battle-scarred ([SCARRED])",
	},
	{
		"kind": "wartime_rescue_convoy",
		"title": "Merchant Convoy Rescue",
		"short_title": "Convoy Rescue",
		"friendly_label": "Emergency Escort Detachment",
		"hostile_label": "{enemy} Commerce Raiders",
		"friendly_classes": ["courageous", "falcon"],
		"hostile_classes": ["falcon", "gryf"],
		"auto_odds": 67,
		"reward_cr": 185,
		"reward_spares": 35,
		"reward_approval": 4.5,
		"reward_bloc": "public",
		"failure_hook": "scandal",
		"brief": "Civilian freighters flying our colors are under fire from {enemy} commerce raiders just inside the hyper-limit. Interpose your detachment and drive the raiders off the shipping lane.",
		"stakes_win": "+185 Cr · +35 Spares · +4.5% Public · Officer Renown",
		"stakes_fail": "Scandal — Freighters lost to enemy raiders (-6% Public, Political Fallout)",
	},
]


static func active_flashpoint(state) -> Dictionary:
	if state == null:
		return {}
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var fp_raw = ch.get("flashpoint", {})
	if typeof(fp_raw) != TYPE_DICTIONARY:
		return {}
	var fp: Dictionary = fp_raw
	if str(fp.get("id", "")) == "":
		return {}
	return fp


static func has_active_flashpoint(state) -> bool:
	return not active_flashpoint(state).is_empty()


static func step_days(state, dt_days: float) -> void:
	if state == null or dt_days <= 0.0:
		return
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var fp: Dictionary = active_flashpoint(state)
	if not fp.is_empty():
		var left: float = float(fp.get("days_left", 0.0)) - dt_days
		fp["days_left"] = left
		if left <= 0.0:
			var title_s: String = str(fp.get("title", "Flashpoint"))
			var sys_n: String = str(fp.get("system_name", "the frontier"))
			ch["flashpoint"] = {}
			ch["next_flashpoint_day"] = float(state.day_float) + float(state.rng.randf_range(COOLDOWN_MIN_DAYS, COOLDOWN_MAX_DAYS))
			state.add_log("Flashpoint Expired: %s at %s — tactical window closed." % [title_s, sys_n], "intel")
		return
	var next_day: float = float(ch.get("next_flashpoint_day", FIRST_FLASHPOINT_DAY))
	if float(state.day_float) >= next_day:
		_spawn_flashpoint(state, ch)


static func _pick_target_system(state, scenario_kind: String) -> String:
	var pf: String = str(state.player_faction)
	var preferred: Array = []
	var fallback: Array = []
	for sid_raw in state.systems.keys():
		var sid: String = str(sid_raw)
		var sys: Dictionary = state.systems[sid]
		var ow: String = str(sys.get("owner", ""))
		var terr: String = str(sys.get("terrain", "open"))
		if scenario_kind == "customs_intercept":
			if ow == pf or ow == "neutral":
				preferred.append(sid)
		elif scenario_kind == "diplomatic_gauntlet":
			if ow == "neutral" or ow == pf:
				preferred.append(sid)
		elif scenario_kind == "qship_sting":
			if ow == "" or ow == "neutral" or bool(sys.get("pirate_den", false)):
				preferred.append(sid)
		else:
			if terr == "nebula" or terr == "asteroid" or ow == "":
				preferred.append(sid)
		if ow == pf or ow == "neutral" or ow == "":
			fallback.append(sid)
	var pool: Array = preferred if not preferred.is_empty() else fallback
	if pool.is_empty():
		pool = state.systems.keys()
	if pool.is_empty():
		return ""
	var pick_i: int = int(state.rng.randi_range(0, pool.size() - 1))
	return str(pool[pick_i])


static func _is_flag_rank(role: String, rank_title: String) -> bool:
	var r_up: String = role.to_upper()
	if r_up == "FSL" or r_up == "ADMIRAL":
		return true
	var rt_low: String = rank_title.to_lower()
	return rt_low.contains("admiral") or rt_low.contains("space lord")


static func _pick_starring_officer(state, ch: Dictionary) -> Dictionary:
	SpotlightChronicleType.sync_cast_from_state(state)
	var pf: String = str(state.player_faction)
	var light_classes: Array = ["basic_lac", "wayfarer_q", "falcon", "courageous", "pegasus", "apollo", "crusader"]
	var spotlight_cos: Array = []
	var light_cos: Array = []
	var other_cos: Array = []
	# 1. Eligible Spotlight ship COs ONLY (never Flag Officers / Admirals / First Space Lord on small detached ops)
	var cast: Dictionary = ch.get("cast", {})
	for oid_k in cast.keys():
		var rec: Dictionary = cast[oid_k]
		var r_str: String = str(rec.get("role", ""))
		var rt_str: String = str(rec.get("rank_title", "Captain"))
		if _is_flag_rank(r_str, rt_str):
			continue
		spotlight_cos.append({
			"id": str(oid_k),
			"name": str(rec.get("name", "Officer")),
			"rank_title": rt_str,
			"ship_name": str(rec.get("ship_name", "Detachment")),
			"is_spotlight": true,
			"raw_officer": {},
		})
	# 2. Active non-acting ship COs (preferring light/detached warship COs over capital ship captains)
	for fid in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid]
		if str(flt.get("faction", "")) != pf:
			continue
		for sh_i in (flt.get("ships", []) as Array):
			var sh: Dictionary = sh_i
			var cap: Dictionary = sh.get("captain", {})
			if cap.is_empty() or bool(cap.get("acting", false)) or str(cap.get("casualty", "")) != "":
				continue
			var cid: String = str(cap.get("id", ""))
			if cid == "" or cast.has(cid):
				continue
			var entry: Dictionary = {
				"id": cid,
				"name": str(cap.get("name", "Captain")),
				"rank_title": "Captain",
				"ship_name": str(sh.get("name", "Warship")),
				"is_spotlight": false,
				"raw_officer": cap.duplicate(true),
			}
			if light_classes.has(str(sh.get("class_id", ""))):
				light_cos.append(entry)
			else:
				other_cos.append(entry)
	var pool: Array = []
	if not spotlight_cos.is_empty() and not light_cos.is_empty():
		pool = spotlight_cos + light_cos
	elif not spotlight_cos.is_empty():
		pool = spotlight_cos + other_cos
	elif not light_cos.is_empty():
		pool = light_cos
	elif not other_cos.is_empty():
		pool = other_cos
	if pool.is_empty():
		return {
			"id": "",
			"name": "Commander A. Vance",
			"rank_title": "Commander",
			"ship_name": "Detached Squadron",
			"is_spotlight": false,
			"raw_officer": {},
		}
	var pick_i: int = int(state.rng.randi_range(0, pool.size() - 1))
	return pool[pick_i] as Dictionary


static func _spawn_flashpoint(state, ch: Dictionary) -> void:
	var pf: String = str(state.player_faction)
	var war_enemies: Array = []
	for other_v in state.PLAYABLE_FACTIONS:
		var os: String = str(other_v)
		if os != pf and DiplomacySystemType.get_treaty(state, pf, os) == "war":
			war_enemies.append(os)
	var sc: Dictionary = {}
	var hostile_fac: String = "pirates"
	var enemy_short: String = "Corsair"
	if not war_enemies.is_empty() and state.rng.randf() < 0.50:
		var w_idx: int = int(state.rng.randi_range(0, WARTIME_SCENARIOS.size() - 1))
		sc = WARTIME_SCENARIOS[w_idx]
		hostile_fac = str(war_enemies[state.rng.randi_range(0, war_enemies.size() - 1)])
		var hdef: Dictionary = state.FACTION_DEFS.get(hostile_fac, {})
		enemy_short = str(hdef.get("short", hostile_fac.capitalize()))
	else:
		var s_idx: int = int(state.rng.randi_range(0, SCENARIOS.size() - 1))
		sc = SCENARIOS[s_idx]
		hostile_fac = str(sc.get("hostile_faction", "pirates"))
	var sys_id: String = _pick_target_system(state, str(sc["kind"]))
	if sys_id == "":
		ch["next_flashpoint_day"] = float(state.day_float) + 60.0
		return
	var sys: Dictionary = state.systems[sys_id]
	var sys_name: String = str(sys.get("name", sys_id))
	var off: Dictionary = _pick_starring_officer(state, ch)
	var fid: int = int(ch.get("next_flashpoint_id", 1))
	ch["next_flashpoint_id"] = fid + 1
	ch["next_flashpoint_day"] = float(state.day_float) + float(state.rng.randf_range(COOLDOWN_MIN_DAYS, COOLDOWN_MAX_DAYS))

	var title_s: String = FactionVoiceType.localize_prose(str(sc["title"]).replace("{enemy}", enemy_short), pf)
	var friendly_lbl_s: String = FactionVoiceType.localize_prose(str(sc["friendly_label"]), pf)
	var hostile_lbl_s: String = str(sc["hostile_label"]).replace("{enemy}", enemy_short)
	var brief_s: String = FactionVoiceType.localize_prose(str(sc["brief"]).replace("{enemy}", enemy_short), pf)
	var stakes_win_s: String = FactionVoiceType.localize_prose(str(sc["stakes_win"]), pf)
	var stakes_fail_s: String = FactionVoiceType.localize_prose(str(sc["stakes_fail"]), pf)

	var fp: Dictionary = {
		"id": "fp_%d" % fid,
		"kind": str(sc["kind"]),
		"title": title_s,
		"short_title": str(sc["short_title"]),
		"system_id": sys_id,
		"system_name": sys_name,
		"officer_id": str(off.get("id", "")),
		"officer_name": str(off.get("name", "Commander")),
		"officer_rank": str(off.get("rank_title", "Captain")),
		"officer_ship": str(off.get("ship_name", "Detachment")),
		"officer_is_spotlight": bool(off.get("is_spotlight", false)),
		"officer_raw": (off.get("raw_officer", {}) as Dictionary).duplicate(true),
		"friendly_label": friendly_lbl_s,
		"hostile_label": hostile_lbl_s,
		"friendly_classes": (sc["friendly_classes"] as Array).duplicate(),
		"hostile_classes": (sc["hostile_classes"] as Array).duplicate(),
		"hostile_faction": hostile_fac,
		"auto_odds": int(sc["auto_odds"]),
		"reward_cr": int(sc["reward_cr"]),
		"reward_spares": int(sc["reward_spares"]),
		"reward_approval": float(sc["reward_approval"]),
		"reward_bloc": str(sc["reward_bloc"]),
		"failure_hook": str(sc["failure_hook"]),
		"brief": brief_s,
		"stakes_win": stakes_win_s,
		"stakes_fail": stakes_fail_s,
		"days_left": RESPONSE_WINDOW_DAYS,
	}
	ch["flashpoint"] = fp
	state.add_log("FLASHPOINT: %s at %s — %s %s requests orders (%dd window). Click the Star Map Flashpoint charm or select %s." % [
		str(fp["title"]), sys_name, str(fp["officer_rank"]), str(fp["officer_name"]), roundi(RESPONSE_WINDOW_DAYS), sys_name], "intel")


static func _make_detached_ship(state, faction_id: String, class_id: String, name_override: String, captain_override: Dictionary = {}) -> Dictionary:
	var uid: String = "fp_ship_%d" % int(state.next_ship_uid)
	state.next_ship_uid += 1
	var rec: Dictionary = {
		"uid": uid,
		"name": name_override,
		"class_id": class_id,
		"hull_pct": 100.0,
		"mag_pct": 100.0,
		"cm_pct": 100.0,
		"impeller_damage": 0,
		"kills": 0,
	}
	BuPersType.ensure_ship_staffing(state, rec, faction_id)
	BuLogType.ensure_ship_ordnance(state, rec, faction_id)
	if not captain_override.is_empty():
		rec["captain"] = captain_override.duplicate(true)
	return rec


static func build_tactical_encounter(state) -> Dictionary:
	var fp: Dictionary = active_flashpoint(state)
	if fp.is_empty():
		return {}
	var pf: String = str(state.player_faction)
	var fdef: Dictionary = state.FACTION_DEFS.get(pf, state.FACTION_DEFS["manticore"])
	var pref: String = str(fdef.get("prefix", "HMS"))
	var hfac: String = str(fp.get("hostile_faction", "pirates"))
	var hdef: Dictionary = state.FACTION_DEFS.get(hfac, state.FACTION_DEFS["pirates"])
	var hpref: String = str(hdef.get("prefix", "CRS"))

	var star_cap: Dictionary = {}
	var raw_off: Dictionary = fp.get("officer_raw", {})
	if not raw_off.is_empty():
		star_cap = raw_off.duplicate(true)
	elif str(fp.get("officer_id", "")) != "":
		star_cap = {
			"id": str(fp["officer_id"]),
			"name": str(fp.get("officer_name", "Commander")),
			"role": "CO",
			"grade": "VETERAN",
			"xp": 50,
			"acting": false,
			"casualty": "",
		}

	var f_ships: Array = []
	var f_classes: Array = fp.get("friendly_classes", ["falcon", "basic_lac"])
	for i in range(f_classes.size()):
		var cid: String = str(f_classes[i])
		var sname: String = "%s %s" % [pref, "Vigilant" if i == 0 else ("Pegasus Courier" if cid == "pegasus" else ("LAC Wing Alpha" if cid == "basic_lac" else "Escort %d" % (i + 1)))]
		if i == 0 and cid == "wayfarer_q":
			sname = "%s Wayfarer" % pref
		var cap_use: Dictionary = star_cap if i == 0 else {}
		f_ships.append(_make_detached_ship(state, pf, cid, sname, cap_use))

	var h_ships: Array = []
	var h_classes: Array = fp.get("hostile_classes", ["liberator", "gryf"])
	for j in range(h_classes.size()):
		var hcid: String = str(h_classes[j])
		var hname: String = "%s %s" % [hpref, "Black Jack" if j == 0 else "Raider %d" % (j + 1)]
		h_ships.append(_make_detached_ship(state, hfac, hcid, hname))

	return {
		"encounter_kind": "flashpoint",
		"flashpoint_id": str(fp["id"]),
		"flashpoint_kind": str(fp.get("kind", "")),
		"flashpoint_title": str(fp["title"]),
		"flashpoint_brief": str(fp["brief"]),
		"system_id": str(fp["system_id"]),
		"system_name": str(fp["system_name"]),
		"player_fleet_id": "",
		"player_fleet_ids": [],
		"hostile_fleet_id": "",
		"hostile_fleet_ids": [],
		"hostile_faction": hfac,
		"flashpoint_friendly_label": str(fp.get("friendly_label", "Detached Squadron")),
		"flashpoint_hostile_label": str(fp.get("hostile_label", "Hostile Detachment")),
		"flashpoint_friendly_ships": f_ships,
		"flashpoint_hostile_ships": h_ships,
		"caught_off_guard": false,
	}


static func decline_active(state) -> Dictionary:
	if state == null:
		return {"ok": false, "msg": "No active campaign."}
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var fp: Dictionary = active_flashpoint(state)
	if fp.is_empty():
		return {"ok": false, "msg": "No active Flashpoint."}
	var title_s: String = str(fp.get("title", "Flashpoint"))
	var sys_n: String = str(fp.get("system_name", "the frontier"))
	ch["flashpoint"] = {}
	ch["next_flashpoint_day"] = float(state.day_float) + float(state.rng.randf_range(COOLDOWN_MIN_DAYS, COOLDOWN_MAX_DAYS))
	var msg: String = "Stood down from %s at %s — detachment returned to routine patrol." % [title_s, sys_n]
	state.add_log("Flashpoint Declined: %s" % msg, "intel")
	return {"ok": true, "msg": msg}


static func auto_resolve_active(state) -> Dictionary:
	if state == null:
		return {"ok": false, "msg": "No active campaign."}
	var fp: Dictionary = active_flashpoint(state)
	if fp.is_empty():
		return {"ok": false, "msg": "No active Flashpoint."}
	var odds: int = clampi(int(fp.get("auto_odds", 65)), 35, 90)
	var roll: int = int(state.rng.randi_range(1, 100))
	var won: bool = (roll <= odds)
	var summary: String = resolve_tactical_outcome(state, {"flashpoint_id": str(fp["id"]), "encounter_kind": "flashpoint"}, won, {"auto": true})
	return {"ok": true, "won": won, "msg": summary}


static func resolve_tactical_outcome(state, enc: Dictionary, won: bool, _result: Dictionary = {}) -> String:
	if state == null:
		return ""
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var fp: Dictionary = active_flashpoint(state)
	if fp.is_empty():
		return "Flashpoint concluded."
	var pf: String = str(state.player_faction)
	var emp: Dictionary = state.empires.get(pf, {})
	var title_s: String = str(fp.get("title", "Flashpoint"))
	var sys_id: String = str(fp.get("system_id", ""))
	var sys_n: String = str(fp.get("system_name", sys_id))
	var oid: String = str(fp.get("officer_id", ""))
	var oname: String = "%s %s" % [str(fp.get("officer_rank", "Captain")), str(fp.get("officer_name", "Officer"))]
	var oship: String = str(fp.get("officer_ship", "Detached Squadron"))
	var mode_lbl: String = "Auto-Resolved" if bool(_result.get("auto", false)) else "Commanded"

	ch["flashpoint"] = {}
	ch["completed_flashpoints"] = int(ch.get("completed_flashpoints", 0)) + 1
	ch["next_flashpoint_day"] = float(state.day_float) + float(state.rng.randf_range(COOLDOWN_MIN_DAYS, COOLDOWN_MAX_DAYS))

	var summary: String = ""
	if won:
		var r_cr: int = int(fp.get("reward_cr", 150))
		var r_spr: int = int(fp.get("reward_spares", 25))
		var r_app: float = float(fp.get("reward_approval", 3.0))
		var r_bloc: String = str(fp.get("reward_bloc", "admiralty"))
		if not emp.is_empty():
			emp["treasury"] = float(emp.get("treasury", 0.0)) + float(r_cr)
			emp["spares"] = int(emp.get("spares", 0)) + r_spr
		DomesticFactionsType.adjust_bloc(state, pf, r_bloc, r_app)
		DomesticFactionsType.sync_empire_approval(state, pf)
		# Promote non-spotlight hero into Spotlight Cast, or record milestone for existing Spotlight officer
		if oid != "":
			if SpotlightChronicleType.is_spotlight(state, oid):
				SpotlightChronicleType.add_timeline_entry(state, oid, "Led successful Flashpoint: %s at %s." % [title_s, sys_n])
			else:
				var raw_o: Dictionary = fp.get("officer_raw", {})
				if not raw_o.is_empty():
					SpotlightChronicleType.promote_to_spotlight(state, raw_o, "CO", "Flashpoint Hero (%s)" % title_s, oship, sys_n, false)
		summary = "FLASHPOINT VICTORY (%s): %s at %s! %s completed the mission (+%d Cr, +%d Spares, +%.1f%% Bloc Loyalty)." % [
			mode_lbl, title_s, sys_n, oname, r_cr, r_spr, r_app]
		state.add_log(summary, "battle")
		state.record_naval_history("chronicle", "Flashpoint Victory: %s" % title_s, "%s triumphed at %s (+%d Cr, +%d Spares)." % [oname, sys_n, r_cr, r_spr], {"flashpoint": str(fp.get("kind", "")), "won": true})
	else:
		# Story-Hook Failure Consequences (NO cheap RNG permadeath!)
		var hook: String = str(fp.get("failure_hook", "scandal"))
		var hook_note: String = ""
		if hook == "capture":
			hook_note = _apply_capture_hook(state, pf, fp, sys_id, sys_n, oid, oname)
		elif hook == "scar":
			hook_note = _apply_scar_hook(state, fp, sys_n, oid, oname, oship)
		else:
			hook_note = _apply_scandal_hook(state, pf, fp, sys_n, oid, oname)
		summary = "FLASHPOINT SETBACK (%s): %s at %s — %s" % [mode_lbl, title_s, sys_n, hook_note]
		state.add_log(summary, "alert")
		state.record_naval_history("chronicle", "Flashpoint Setback: %s" % title_s, "%s at %s — %s" % [oname, sys_n, hook_note], {"flashpoint": str(fp.get("kind", "")), "won": false, "hook": hook})

	state.save_to_disk()
	return summary


static func _apply_capture_hook(state, pf: String, fp: Dictionary, sys_id: String, sys_n: String, oid: String, oname: String) -> String:
	var po: Dictionary = PirateOpsType.ensure_state(state)
	var nid: int = int(po.get("next_ransom_id", 1))
	po["next_ransom_id"] = nid + 1
	var den_sys: String = PirateOpsType._pick_holding_den(state, sys_id)
	var den_name: String = str((state.systems.get(den_sys, {}) as Dictionary).get("name", den_sys))
	var off_data: Dictionary = (fp.get("officer_raw", {}) as Dictionary).duplicate(true)
	if oid != "":
		var bp_cap: Dictionary = BuPersType.ensure_empire_bupers(state, pf)
		var pool_cap: Array = bp_cap.get("officer_pool", []) as Array
		for pi in range(pool_cap.size() - 1, -1, -1):
			var po_v: Variant = pool_cap[pi]
			if typeof(po_v) == TYPE_DICTIONARY and str((po_v as Dictionary).get("id", "")) == oid:
				off_data = (po_v as Dictionary).duplicate(true)
				pool_cap.remove_at(pi)
		bp_cap["officer_pool"] = pool_cap
		for flt_v in state.fleets.values():
			if typeof(flt_v) != TYPE_DICTIONARY:
				continue
			var flt_c: Dictionary = flt_v
			if str(flt_c.get("faction", "")) != pf:
				continue
			var cur_sys_c: String = str(flt_c.get("system_id", sys_id))
			if cur_sys_c == "" or not state.systems.has(cur_sys_c):
				cur_sys_c = BuPersType.capital_of(state, pf)
			for sh_v in (flt_c.get("ships", []) as Array):
				if typeof(sh_v) != TYPE_DICTIONARY:
					continue
				var sh_c: Dictionary = sh_v
				var cap_v: Variant = sh_c.get("captain", {})
				if typeof(cap_v) == TYPE_DICTIONARY and str((cap_v as Dictionary).get("id", "")) == oid:
					var cur_co: Dictionary = cap_v
					off_data = cur_co.duplicate(true)
					sh_c["last_relieved_co_align"] = BuPersType.officer_alignment(cur_co)
					sh_c["captain"] = {
						"id": BuPersType._next_officer_uid(state, pf),
						"name": "Acting CO",
						"role": "CO",
						"grade": "POOR",
						"personality": "steady",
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
						"location_sys_id": cur_sys_c,
					}
	if off_data.is_empty():
		off_data = {
			"id": oid if oid != "" else "fp_cap_%d" % nid,
			"name": str(fp.get("officer_name", "Naval Officer")),
			"role": "CO",
			"grade": "VETERAN",
			"xp": 50,
			"character_id": "flashpoint_%d" % nid,
			"acting": false,
		}
	var ransom_cr: int = 340
	var rec: Dictionary = {
		"id": "rn_%d" % nid,
		"faction": pf,
		"officer_kind": "officer",
		"officer_data": off_data,
		"den_sys_id": den_sys,
		"capture_sys_id": sys_id,
		"ransom_cr": ransom_cr,
		"deadline_day": float(state.day_float) + PirateOpsType.RANSOM_DURATION_DAYS,
		"status": "pending",
		"rescue_days_left": 0.0,
	}
	(po["ransoms"] as Array).append(rec)
	if oid != "" and SpotlightChronicleType.is_spotlight(state, oid):
		SpotlightChronicleType.add_timeline_entry(state, oid, "Captured by Corsairs during %s at %s (held near %s)." % [str(fp.get("title", "Flashpoint")), sys_n, den_name])
	return "CAPTURE HOOK: %s was taken prisoner by Corsairs near %s! Pay %d Cr ransom or launch an ONI Rescue Op in ONI -> Pirate Ops." % [oname, den_name, ransom_cr]


static func _apply_scar_hook(state, fp: Dictionary, sys_n: String, oid: String, oname: String, oship: String) -> String:
	var reason: String = "Bridge hit during %s at %s" % [str(fp.get("title", "Flashpoint")), sys_n]
	if oid != "":
		if not SpotlightChronicleType.is_spotlight(state, oid):
			var raw_o: Dictionary = fp.get("officer_raw", {})
			if not raw_o.is_empty():
				SpotlightChronicleType.promote_to_spotlight(state, raw_o, "CO", "Survived %s" % str(fp.get("title", "Flashpoint")), oship, sys_n, true)
		SpotlightChronicleType.mark_officer_scarred(state, oid, reason)
	return "SCAR HOOK: %s survived heavy bridge fire at %s and now bears the [SCARRED] service distinction in BuPers." % [oname, sys_n]


static func _apply_scandal_hook(state, pf: String, fp: Dictionary, sys_n: String, oid: String, oname: String) -> String:
	var bloc: String = str(fp.get("reward_bloc", "merchants"))
	DomesticFactionsType.adjust_bloc(state, pf, bloc, -6.0)
	DomesticFactionsType.nudge_admiralty_lean(state, pf, -8.0)
	DomesticFactionsType.sync_empire_approval(state, pf)
	if oid != "" and SpotlightChronicleType.is_spotlight(state, oid):
		SpotlightChronicleType.add_timeline_entry(state, oid, "Political fallout after %s setback at %s." % [str(fp.get("title", "Flashpoint")), sys_n])
	return "SCANDAL HOOK: Public backlash over %s at %s (-6%% Domestic Bloc Loyalty, Old Guard +8)." % [str(fp.get("title", "Flashpoint")), sys_n]
