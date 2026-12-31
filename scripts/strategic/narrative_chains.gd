extends RefCounted

# Build 379: Narrative & Worldbuilding Pass Phase 2 — 12 Multi-Act Branching Chains.
# Houses 4 System Anomaly chains, 4 Post-Battle "Leviathan" chains, 3 Strategic/Faction
# chains, and 1 once-per-campaign Officers' Duel ("Field of Dishonor") pulling 2 live
# valuable officers from BuPersSystem.
#
# All choices expose explicit color-coded effect chips (`good`/`warn`/`bad`/`branch`/`info`)
# and leverage `ev["chain_flags"]` for true branching memory across Act I -> Act II -> Act III.

const SpotlightChronicleType = preload("res://scripts/strategic/spotlight_chronicle.gd")
const DomesticFactionsType = preload("res://scripts/strategic/domestic_factions.gd")
const DiplomacySystemType = preload("res://scripts/strategic/diplomacy_system.gd")
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const SolarianCrisisType = preload("res://scripts/strategic/solarian_crisis.gd")

const CAT_CRISIS := "crisis"
const CAT_ANOMALY := "anomaly"
const CAT_LEVIATHAN := "leviathan"
const CAT_DUEL := "duel"

const DUEL_MIN_DAY := 90.0

const ANOMALY_ARC_DEFS := [
	{
		"arc_id": "basilisk_terminus",
		"category": CAT_ANOMALY,
		"title": "The Medusa Signal",
		"short_title": "Medusa Signal",
		"preferred_systems": [],
	},
	{
		"arc_id": "masadan_hulk",
		"category": CAT_ANOMALY,
		"title": "Derelict of the Zealot",
		"short_title": "Zealot Derelict",
		"preferred_systems": [],
	},
	{
		"arc_id": "enigma_beacon",
		"category": CAT_ANOMALY,
		"title": "The Silent Beacon of the Verge",
		"short_title": "Silent Beacon",
		"preferred_systems": [],
	},
	{
		"arc_id": "monopole_rush",
		"category": CAT_ANOMALY,
		"title": "The Monopole Rush",
		"short_title": "Monopole Rush",
		"preferred_systems": [],
	},
]

const LEVIATHAN_ARC_DEFS := [
	{
		"arc_id": "thunder_of_gregor",
		"category": CAT_LEVIATHAN,
		"title": "Wreck of the Corsair Flagship",
		"short_title": "Corsair Flagship",
		"trigger_factions": ["pirates"],
		"min_hostile_kills": 1,
		"preferred_systems": ["silesia", "gregor", "sidmore"],
	},
	{
		"arc_id": "solarian_blackbox",
		"category": CAT_LEVIATHAN,
		"title": "The Frontier Fleet Telemetry Core",
		"short_title": "Telemetry Core",
		"trigger_factions": ["solarian", "haven", "andermani"],
		"min_hostile_kills": 1,
		"preferred_systems": ["lynx", "silesia", "new_berlin"],
	},
	{
		"arc_id": "mesan_courier_intercept",
		"category": CAT_LEVIATHAN,
		"title": "The Ghost Courier's Manifesto",
		"short_title": "Ghost Manifesto",
		"trigger_factions": [],
		"min_hostile_kills": 2,
		"preferred_systems": ["torch", "erewhon", "basilisk"],
	},
	{
		"arc_id": "podnought_trials",
		"category": CAT_LEVIATHAN,
		"title": "Aftermath of the Salvo Storm",
		"short_title": "Salvo Storm",
		"trigger_factions": [],
		"min_hostile_kills": 3,
		"preferred_systems": ["manticore", "hancock", "trevors_star"],
	},
]

const STRATEGIC_ARC_DEFS := [
	{
		"arc_id": "grayson_covenant",
		"category": CAT_CRISIS,
		"title": "The Grayson Technical Accord",
		"short_title": "Grayson Accord",
		"preferred_systems": ["grayson", "manticore", "trevors_star", "hancock"],
	},
	{
		"arc_id": "silesian_syndicate_audit",
		"category": CAT_CRISIS,
		"title": "The Silesian Cartel Reckoning",
		"short_title": "Cartel Reckoning",
		"preferred_systems": ["silesia", "sidmore", "erewhon", "gregor"],
	},
	{
		"arc_id": "admiralty_white_paper",
		"category": CAT_CRISIS,
		"title": "The Jeune École White Paper",
		"short_title": "Admiralty Paper",
		"preferred_systems": ["manticore", "haven", "new_berlin", "trevors_star"],
	},
]

const DUEL_ARC_DEF := {
	"arc_id": "field_of_dishonor",
	"category": CAT_DUEL,
	"title": "Field of Dishonor",
	"short_title": "Officers' Duel",
	"preferred_systems": ["manticore", "grayson", "haven", "new_berlin"],
}

const ALL_CHAIN_IDS := [
	"basilisk_terminus",
	"masadan_hulk",
	"enigma_beacon",
	"monopole_rush",
	"thunder_of_gregor",
	"solarian_blackbox",
	"mesan_courier_intercept",
	"podnought_trials",
	"grayson_covenant",
	"silesian_syndicate_audit",
	"admiralty_white_paper",
	"field_of_dishonor",
]


static func handles_arc(arc_id: String) -> bool:
	return ALL_CHAIN_IDS.has(arc_id)


static func _chip(txt: String, tone: String) -> Dictionary:
	return {"text": txt, "tone": tone}


static func _set_flag(ev: Dictionary, k: String, v: Variant = true) -> void:
	if not ev.has("chain_flags") or typeof(ev["chain_flags"]) != TYPE_DICTIONARY:
		ev["chain_flags"] = {}
	(ev["chain_flags"] as Dictionary)[k] = v


static func _has_flag(ev: Dictionary, k: String) -> bool:
	if typeof(ev.get("chain_flags", null)) != TYPE_DICTIONARY:
		return false
	var fl: Dictionary = ev["chain_flags"]
	if not fl.has(k):
		return false
	var v: Variant = fl[k]
	if typeof(v) == TYPE_BOOL:
		return bool(v)
	return v != null and str(v) != ""


static func _spend_or_grant(state, pf: String, emp: Dictionary, cr: float = 0.0, spr: float = 0.0, msl: float = 0.0, crew: int = 0) -> void:
	if cr != 0.0:
		emp["treasury"] = maxf(0.0, float(emp.get("treasury", 0.0)) + cr)
	if spr != 0.0:
		emp["spares"] = maxi(0, int(emp.get("spares", 0)) + roundi(spr))
	if msl > 0.0:
		BuLogType.add_empire_missiles(emp, "standard", roundi(msl))
	elif msl < 0.0:
		BuLogType.take_empire_missiles(emp, "standard", roundi(-msl))
	if crew != 0:
		var bp: Dictionary = BuPersType.ensure_empire_bupers(state, pf)
		bp["crew_pool"] = maxi(0, int(bp.get("crew_pool", 0)) + crew)


static func _adj_neutral(state, pf: String, delta: int) -> void:
	if state == null or delta == 0:
		return
	for other_v in state.empires.keys():
		var os: String = str(other_v)
		if os == pf or os == "pirates":
			continue
		if DiplomacySystemType.get_treaty(state, pf, os) != "war":
			DiplomacySystemType.adjust_relation(state, pf, os, delta)


static func _add_sys_mod(state, sys_id: String, mod: Dictionary) -> void:
	if state == null or sys_id == "" or not state.systems.has(sys_id):
		return
	var sys: Dictionary = state.systems[sys_id]
	if typeof(sys.get("modifiers", null)) != TYPE_ARRAY:
		sys["modifiers"] = []
	var mods: Array = sys["modifiers"]
	var mid: String = str(mod.get("id", "mod_event"))
	var entry: Dictionary = {
		"id": mid,
		"name": str(mod.get("name", "System Modifier")),
		"desc": str(mod.get("desc", "")),
		"econ_mult": float(mod.get("econ_mult", 1.0)),
		"msl_mult": float(mod.get("msl_mult", 1.0)),
		"spares_mult": float(mod.get("spares_mult", 1.0)),
		"yard_mult": float(mod.get("yard_mult", 1.0)),
		"sensor_bonus": float(mod.get("sensor_bonus", 0.0)),
		"research_bonus": float(mod.get("research_bonus", 0.0)),
		"date": SpotlightChronicleType._date_str(state),
	}
	var replaced := false
	for i in range(mods.size()):
		if typeof(mods[i]) == TYPE_DICTIONARY and str((mods[i] as Dictionary).get("id", "")) == mid:
			mods[i] = entry
			replaced = true
			break
	if not replaced:
		mods.append(entry)
	sys["modifiers"] = mods
	state.add_log("PERMANENT SYSTEM MODIFIER (%s): %s" % [str(sys.get("name", sys_id)), str(entry["name"])], "politics")


static func _add_relic(state, relic: Dictionary) -> void:
	if state == null:
		return
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var relics: Array = ch.get("empire_relics", [])
	var rid: String = str(relic.get("id", "relic_event"))
	var entry: Dictionary = {
		"id": rid,
		"name": str(relic.get("name", "Admiralty Relic")),
		"desc": str(relic.get("desc", "")),
		"econ_mult": float(relic.get("econ_mult", 1.0)),
		"msl_mult": float(relic.get("msl_mult", 1.0)),
		"spares_mult": float(relic.get("spares_mult", 1.0)),
		"research_mult": float(relic.get("research_mult", 1.0)),
		"combat_mult": float(relic.get("combat_mult", 1.0)),
		"date": SpotlightChronicleType._date_str(state),
	}
	var replaced := false
	for i in range(relics.size()):
		if typeof(relics[i]) == TYPE_DICTIONARY and str((relics[i] as Dictionary).get("id", "")) == rid:
			relics[i] = entry
			replaced = true
			break
	if not replaced:
		relics.append(entry)
	ch["empire_relics"] = relics
	state.add_log("EMPIRE RELIC UNLOCKED: %s — %s" % [str(entry["name"]), str(entry["desc"])], "politics")


# ---------------------------------------------------------------------------
# FIELD OF DISHONOR — Live Valuable Officer Selection & Duel Resolution
# ---------------------------------------------------------------------------

static func pick_duel_officers(state) -> Array:
	if state == null:
		return []
	var pf: String = str(state.player_faction)
	var candidates: Array = []
	var seen_ids: Dictionary = {}
	for raw_f in state.fleets.values():
		if typeof(raw_f) != TYPE_DICTIONARY:
			continue
		var flt: Dictionary = raw_f
		if str(flt.get("faction", "")) != pf:
			continue
		var fid: String = str(flt.get("id", ""))
		var fname: String = str(flt.get("name", "Task Force"))
		var adm_v = flt.get("admiral", {})
		if typeof(adm_v) == TYPE_DICTIONARY and not (adm_v as Dictionary).is_empty():
			var adm: Dictionary = adm_v
			var aid: String = str(adm.get("id", ""))
			if aid != "" and not seen_ids.has(aid) and str(adm.get("casualty", "")) == "":
				seen_ids[aid] = true
				var score: int = 100
				if str(adm.get("character_id", "")) != "":
					score += 40
				if str(adm.get("grade", "")) == "ELITE":
					score += 30
				elif str(adm.get("grade", "")) == "VETERAN":
					score += 18
				score += int(adm.get("battles", 0)) * 5
				candidates.append({
					"id": aid,
					"name": str(adm.get("name", "Flag Officer")),
					"role": "ADM",
					"grade": str(adm.get("grade", "VETERAN")),
					"alignment": str(adm.get("alignment", "conservative")),
					"fleet_id": fid,
					"ship_uid": "",
					"ship_name": fname,
					"score": score,
				})
		for raw_s in (flt.get("ships", []) as Array):
			if typeof(raw_s) != TYPE_DICTIONARY:
				continue
			var sh: Dictionary = raw_s
			var cap_v = sh.get("captain", {})
			if typeof(cap_v) != TYPE_DICTIONARY or (cap_v as Dictionary).is_empty():
				continue
			var cap: Dictionary = cap_v
			var cid: String = str(cap.get("id", ""))
			if cid == "" or seen_ids.has(cid) or str(cap.get("casualty", "")) != "":
				continue
			var grade_s: String = str(cap.get("grade", "REGULAR"))
			var is_rare: bool = str(cap.get("character_id", "")) != ""
			var battles_n: int = int(cap.get("battles", 0))
			var score_c: int = 20
			if is_rare:
				score_c += 55
			if grade_s == "ELITE":
				score_c += 35
			elif grade_s == "VETERAN":
				score_c += 22
			elif grade_s == "REGULAR":
				score_c += 8
			score_c += battles_n * 6
			seen_ids[cid] = true
			candidates.append({
				"id": cid,
				"name": str(cap.get("name", "Captain")),
				"role": "CO",
				"grade": grade_s,
				"alignment": str(cap.get("alignment", "")),
				"fleet_id": fid,
				"ship_uid": str(sh.get("uid", "")),
				"ship_name": str(sh.get("name", "Warship")),
				"score": score_c,
			})
	if candidates.size() < 2:
		return []
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["score"]) > int(b["score"]))
	var first: Dictionary = candidates[0] as Dictionary
	var second: Dictionary = candidates[1] as Dictionary
	# Prefer a second officer with contrasting alignment when available among top 6
	var first_al: String = str(first.get("alignment", ""))
	var limit_n: int = mini(candidates.size(), 6)
	for i in range(1, limit_n):
		var c: Dictionary = candidates[i] as Dictionary
		if str(c.get("alignment", "")) != first_al and str(c.get("alignment", "")) != "":
			second = c
			break
	return [first, second]


static func build_duel_context(state) -> Dictionary:
	var pair: Array = pick_duel_officers(state)
	if pair.size() < 2:
		return {}
	var a: Dictionary = pair[0] as Dictionary
	var b: Dictionary = pair[1] as Dictionary
	var bloc_a: String = "navy" if str(a.get("alignment", "")) == "conservative" else "reformers"
	var bloc_b: String = "crown" if bloc_a == "navy" else "navy"
	return {
		"a_id": str(a["id"]),
		"a_name": str(a["name"]),
		"a_role": str(a["role"]),
		"a_grade": str(a["grade"]),
		"a_fleet_id": str(a["fleet_id"]),
		"a_ship_uid": str(a["ship_uid"]),
		"a_ship": str(a["ship_name"]),
		"a_bloc": bloc_a,
		"b_id": str(b["id"]),
		"b_name": str(b["name"]),
		"b_role": str(b["role"]),
		"b_grade": str(b["grade"]),
		"b_fleet_id": str(b["fleet_id"]),
		"b_ship_uid": str(b["ship_uid"]),
		"b_ship": str(b["ship_name"]),
		"b_bloc": bloc_b,
	}


static func _kill_duel_officer(state, pf: String, off_id: String, off_role: String, fleet_id: String, ship_uid: String, reason: String) -> void:
	if state == null or off_id == "":
		return
	var bp: Dictionary = BuPersType.ensure_empire_bupers(state, pf)
	var kia_arr: Array = bp.get("kia", []) as Array
	var removed_rec: Dictionary = {}
	if off_role == "ADM":
		var flt: Dictionary = state.fleets.get(fleet_id, {})
		if not flt.is_empty():
			var adm_v = flt.get("admiral", {})
			if typeof(adm_v) == TYPE_DICTIONARY and str((adm_v as Dictionary).get("id", "")) == off_id:
				removed_rec = (adm_v as Dictionary).duplicate(true)
				flt["admiral"] = {}
	else:
		var found_sh: Dictionary = BuPersType.find_ship_by_uid(state, pf, ship_uid)
		var sh: Dictionary = found_sh.get("ship", {}) as Dictionary if typeof(found_sh.get("ship", null)) == TYPE_DICTIONARY else {}
		if not sh.is_empty():
			var cap_v = sh.get("captain", {})
			if typeof(cap_v) == TYPE_DICTIONARY and str((cap_v as Dictionary).get("id", "")) == off_id:
				removed_rec = (cap_v as Dictionary).duplicate(true)
				# Promote a replacement regular captain so the ship stays commanded
				sh["captain"] = BuPersType._make_officer(state, pf, "CO", "REGULAR", "")
	if not removed_rec.is_empty():
		removed_rec["casualty"] = "KIA"
		removed_rec["kia_reason"] = reason
		removed_rec["kia_date"] = SpotlightChronicleType._date_str(state)
		kia_arr.append(removed_rec)
		bp["kia"] = kia_arr
	# Update Spotlight Cast if present
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var cast: Dictionary = ch.get("cast", {})
	if cast.has(off_id) and typeof(cast[off_id]) == TYPE_DICTIONARY:
		var crec: Dictionary = cast[off_id]
		crec["status"] = "kia"
		var tl: Array = crec.get("timeline", []) as Array
		tl.append({"date": SpotlightChronicleType._date_str(state), "text": reason})
		crec["timeline"] = tl


static func _reward_duel_survivor(state, pf: String, off_id: String, off_role: String, fleet_id: String, ship_uid: String, note: String) -> void:
	if state == null or off_id == "":
		return
	var target: Dictionary = {}
	if off_role == "ADM":
		var flt: Dictionary = state.fleets.get(fleet_id, {})
		if not flt.is_empty() and typeof(flt.get("admiral", null)) == TYPE_DICTIONARY:
			if str((flt["admiral"] as Dictionary).get("id", "")) == off_id:
				target = flt["admiral"] as Dictionary
	else:
		var found_sh2: Dictionary = BuPersType.find_ship_by_uid(state, pf, ship_uid)
		var sh: Dictionary = found_sh2.get("ship", {}) as Dictionary if typeof(found_sh2.get("ship", null)) == TYPE_DICTIONARY else {}
		if not sh.is_empty() and typeof(sh.get("captain", null)) == TYPE_DICTIONARY:
			if str((sh["captain"] as Dictionary).get("id", "")) == off_id:
				target = sh["captain"] as Dictionary
	if not target.is_empty():
		target["xp"] = int(target.get("xp", 0)) + 40
		var br: Array = target.get("battle_record", []) as Array
		br.append("%s — %s" % [SpotlightChronicleType._date_str(state), note])
		target["battle_record"] = br


# ---------------------------------------------------------------------------
# ACT BRIEFS FOR ALL 12 BRANCHING CHAINS
# ---------------------------------------------------------------------------

static func get_act_brief(ev: Dictionary) -> Dictionary:
	var arc_id: String = str(ev.get("arc_id", ""))
	var act: int = int(ev.get("act", 1))
	var sys_n: String = str(ev.get("system_name", "the Frontier"))
	var ctx: Dictionary = ev.get("context", {}) if typeof(ev.get("context", null)) == TYPE_DICTIONARY else {}

	# 1. SYSTEM ANOMALY: THE MEDUSA SIGNAL
	if arc_id == "basilisk_terminus":
		if act == 1:
			return {
				"act": 1, "category": CAT_ANOMALY,
				"act_label": "ACT I — GHOST HARMONIC AT THE HYPER-LIMIT",
				"body": "Long-range gravitic pickets entering [b]%s[/b] have locked onto a faint, repeating harmonic ping coming from a stealth-shrouded buoy drifting just outside the resonance zone. Its encryption header predates current fleet ciphers." % sys_n,
				"choices": [
					{
						"id": "stealth_decode", "label": "Decode Passively from Range (-25 Cr)",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Costs 25 Cr, Unlocks ONI Telemetry path",
						"chips": [_chip("-25 Cr", "warn"), _chip("+6% Reformers", "good"), _chip("Branch: Stealth Decode", "branch")],
					},
					{
						"id": "seize_buoy", "label": "Board & Seize the Stealth Buoy",
						"color": Color(1.0, 0.80, 0.38),
						"detail": "+35 Spares, -4 Neutral Relations, Sets Seized Buoy",
						"chips": [_chip("+35 Spares", "good"), _chip("-4 Neutral Relations", "bad"), _chip("Branch: Seized Hardware", "branch")],
					},
					{
						"id": "jam_broadcast", "label": "Jam Frequency & Log Admiralty Warning",
						"color": Color(0.75, 0.85, 0.95),
						"detail": "+6% Navy, +4% Crown",
						"chips": [_chip("+6% Navy", "good"), _chip("+4% Crown", "good")],
					},
				],
			}
		if act == 2:
			var lead_txt: String = "Your passive decryptors have silently mapped a hidden smuggler transit corridor threading %s." % sys_n if _has_flag(ev, "stealth_decode") else ("Forensic strips from the seized buoy point to an illicit deep-system relay network in %s." % sys_n if _has_flag(ev, "seize_buoy") else "Despite your jamming, an automated merchant drone just pinged the same coordinates in %s." % sys_n)
			return {
				"act": 2, "category": CAT_ANOMALY,
				"act_label": "ACT II — THE HIDDEN CORRIDOR",
				"body": "%s ONI recommends either laying a silent sting to map every terminal or opening the corridor to licensed star-nation traffic." % lead_txt,
				"choices": [
					{
						"id": "oni_sting", "label": "Run Silent ONI Telemetry Sting (-40 Cr)",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Costs 40 Cr, Unlocks Basilisk Recon Relic in Act III",
						"chips": [_chip("-40 Cr", "warn"), _chip("+6% Navy", "good"), _chip("Unlocks Act III Relic", "branch")],
					},
					{
						"id": "open_corridor", "label": "Open Corridor & Levy Transit Tolls",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "+65 Cr, +8% Merchant, -4% Navy",
						"chips": [_chip("+65 Cr", "good"), _chip("+8% Merchant", "good"), _chip("-4% Navy", "bad")],
					},
				],
			}
		var can_relic_b: bool = _has_flag(ev, "stealth_decode") or _has_flag(ev, "oni_sting")
		return {
			"act": 3, "category": CAT_ANOMALY,
			"act_label": "ACT III — TERMINUS RESOLUTION",
			"body": "The covert relay network in [b]%s[/b] is completely mapped. Your Admiralty staff awaits final orders on how to institutionalize the discovery." % sys_n,
			"choices": [
				{
					"id": "recon_relic", "label": "Codify Basilisk Reconnaissance Protocols (Empire Relic)",
					"color": Color(0.48, 0.92, 1.0),
					"locked": not can_relic_b,
					"lock_reason": "Requires Stealth Decode (Act I) or ONI Sting (Act II)",
					"detail": "Permanent Relic: +10% Research, +5% Fleet Combat",
					"chips": [_chip("Relic: +10% Research", "good"), _chip("+5% Fleet Combat", "good")],
				},
				{
					"id": "telemetry_array", "label": "Convert Buoy into Permanent Telemetry Array",
					"color": Color(0.54, 0.96, 0.68),
					"detail": "Permanent System Modifier: +15% Econ, +15% Sensors, +2.0 RP/mo",
					"chips": [_chip("System: +15% Econ", "good"), _chip("+15% Sensors", "good"), _chip("+2.0 RP/mo", "good")],
				},
				{
					"id": "auction_charts", "label": "Auction Transit Charts to Merchant Guilds",
					"color": Color(1.0, 0.82, 0.42),
					"detail": "+130 Cr, +10% Merchant, -6% Navy",
					"chips": [_chip("+130 Cr", "good"), _chip("+10% Merchant", "good"), _chip("-6% Navy", "bad")],
				},
			],
		}

	# 2. SYSTEM ANOMALY: DERELICT OF THE ZEALOT
	if arc_id == "masadan_hulk":
		if act == 1:
			return {
				"act": 1, "category": CAT_ANOMALY,
				"act_label": "ACT I — DRIFTING BATTLECRUISER HULK",
				"body": "A scorched pre-war battlecruiser hulk has been detected tumbling through the outer cometary belt of [b]%s[/b]. Its fusion bottle is barely idling, and faint gravitic leaks suggest an intact experimental hyper-generator." % sys_n,
				"choices": [
					{
						"id": "marine_sweep", "label": "Send Armored Marine Boarding Party (-20 Spares)",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Costs 20 Spares, +6% Navy, Unlocks Engineering Sweep",
						"chips": [_chip("-20 Spares", "warn"), _chip("+6% Navy", "good"), _chip("Branch: Boarding Party", "branch")],
					},
					{
						"id": "strip_salvage", "label": "Attach Salvage Tugs & Strip Outer Armor",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "+55 Spares, +40 Cr",
						"chips": [_chip("+55 Spares", "good"), _chip("+40 Cr", "good")],
					},
					{
						"id": "remote_scan", "label": "Quarantine Wreck & Run Remote Lidar Sweeps",
						"color": Color(0.75, 0.85, 0.95),
						"detail": "+5% Reformers, safe telemetry",
						"chips": [_chip("+5% Reformers", "good"), _chip("Zero Casualty Risk", "info")],
					},
				],
			}
		if act == 2:
			var deck_txt: String = "Your Marines have cleared the booby-trapped engineering bulkheads and reached an intact bank of experimental alpha-node compensators." if _has_flag(ev, "marine_sweep") else "Deep lidar and salvage probes reveal unstable, booby-trapped alpha-node compensators inside the engineering core."
			return {
				"act": 2, "category": CAT_ANOMALY,
				"act_label": "ACT II — THE ALPHA-NODE CORE",
				"body": "%s Extracting them intact requires specialized cryostabilizers before the containment bottle collapses." % deck_txt,
				"choices": [
					{
						"id": "save_nodes", "label": "Stabilize & Extract Alpha Nodes (-45 Cr)",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Costs 45 Cr, Unlocks Alpha-Node Relic in Act III",
						"chips": [_chip("-45 Cr", "warn"), _chip("Unlocks Act III Relic", "branch")],
					},
					{
						"id": "strip_alloy", "label": "Cut Loose Raw Battle-Steel & Spare Nodes",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "+65 Spares, -4% Reformers",
						"chips": [_chip("+65 Spares", "good"), _chip("-4% Reformers", "bad")],
					},
					{
						"id": "scuttle_core", "label": "Scuttle Reactor Core as Navigation Hazard",
						"color": Color(1.0, 0.80, 0.40),
						"detail": "+8% Navy, +6% Crown",
						"chips": [_chip("+8% Navy", "good"), _chip("+6% Crown", "good")],
					},
				],
			}
		var can_nodes: bool = _has_flag(ev, "nodes_saved")
		return {
			"act": 3, "category": CAT_ANOMALY,
			"act_label": "ACT III — LEGACY OF THE HULK",
			"body": "Work on the derelict in [b]%s[/b] has reached its conclusion. BuShips awaits your decision on the wreck's disposition." % sys_n,
			"choices": [
				{
					"id": "alpha_relic", "label": "Reverse-Engineer Alpha-Node Winding (Empire Relic)",
					"color": Color(0.48, 0.92, 1.0),
					"locked": not can_nodes,
					"lock_reason": "Requires Stabilized Alpha Nodes in Act II",
					"detail": "Permanent Relic: +12% Research, +8% Spares",
					"chips": [_chip("Relic: +12% Research", "good"), _chip("+8% Spares", "good")],
				},
				{
					"id": "salvage_yard", "label": "Establish Permanent Salvage Drydock in System",
					"color": Color(0.54, 0.96, 0.68),
					"detail": "Permanent System Modifier: +18% Yards, +15% Spares",
					"chips": [_chip("System: +18% Yards", "good"), _chip("+15% Spares", "good")],
				},
				{
					"id": "war_memorial", "label": "Dedicate Hulk as Frontier Naval Memorial",
					"color": Color(1.0, 0.82, 0.42),
					"detail": "+12% Navy, +8% Crown, +60 Cr",
					"chips": [_chip("+12% Navy", "good"), _chip("+8% Crown", "good"), _chip("+60 Cr", "good")],
				},
			],
		}

	# 3. SYSTEM ANOMALY: THE SILENT BEACON OF THE VERGE
	if arc_id == "enigma_beacon":
		if act == 1:
			return {
				"act": 1, "category": CAT_ANOMALY,
				"act_label": "ACT I — BLACK-HULL SURVEY BUOY",
				"body": "Your fleet's passive EW suite has snagged a stealth-coated survey buoy in [b]%s[/b] sweeping the system's gravity well with ultra-tight micro-bursts. No star nation admits ownership." % sys_n,
				"choices": [
					{
						"id": "tap_key", "label": "Splice Passive Tap into Cipher Bus (-35 Cr)",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Costs 35 Cr, Sets Cipher Tap for Act III",
						"chips": [_chip("-35 Cr", "warn"), _chip("+6% Reformers", "good"), _chip("Branch: Cipher Tap", "branch")],
					},
					{
						"id": "shatter_beacon", "label": "Destroy Buoy with Countermissile Volley",
						"color": Color(1.0, 0.56, 0.48),
						"detail": "+8% Navy, +6% Old Guard, -4 Neutral Relations",
						"chips": [_chip("+8% Navy", "good"), _chip("+6% Old Guard", "good"), _chip("-4 Neutral Relations", "bad")],
					},
					{
						"id": "shadow_burst", "label": "Record Burst Timing & Stand Off",
						"color": Color(0.75, 0.85, 0.95),
						"detail": "+5% Crown, Sets Relay Traced",
						"chips": [_chip("+5% Crown", "good"), _chip("Branch: Relay Traced", "branch")],
					},
				],
			}
		if act == 2:
			return {
				"act": 2, "category": CAT_ANOMALY,
				"act_label": "ACT II — THE COURIER DRONE",
				"body": "An unmarked high-acceleration courier drone just dropped out of hyper in [b]%s[/b] to harvest the buoy's gravity-shear tables. Your picket destroyers have a narrow intercept window." % sys_n,
				"choices": [
					{
						"id": "capture_drone", "label": "Tractor-Intercept & Capture Drone (-30 Spares)",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Costs 30 Spares, Unlocks Verge Cartography Relic",
						"chips": [_chip("-30 Spares", "warn"), _chip("Unlocks Act III Relic", "branch")],
					},
					{
						"id": "poison_data", "label": "Inject Poisoned Gravitic Telemetry",
						"color": Color(1.0, 0.80, 0.38),
						"detail": "+8% Reformers, -6 Solarian Pressure",
						"chips": [_chip("+8% Reformers", "good"), _chip("-6 Solarian Pressure", "good")],
					},
					{
						"id": "let_depart", "label": "Track Departure Vector & Publish Dossier",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "+8 Neutral Relations, +40 Cr",
						"chips": [_chip("+8 Neutral Relations", "good"), _chip("+40 Cr", "good")],
					},
				],
			}
		var can_carto: bool = _has_flag(ev, "key_tapped") or _has_flag(ev, "drone_captured")
		return {
			"act": 3, "category": CAT_ANOMALY,
			"act_label": "ACT III — GRAVITIC HORIZONS",
			"body": "The Verge survey data from [b]%s[/b] is ready for exploitation. How should the Admiralty archive these shear-lane harmonics?" % sys_n,
			"choices": [
				{
					"id": "verge_relic", "label": "Compile Verge Gravitic Cartography (Empire Relic)",
					"color": Color(0.48, 0.92, 1.0),
					"locked": not can_carto,
					"lock_reason": "Requires Cipher Tap (Act I) or Captured Drone (Act II)",
					"detail": "Permanent Relic: +12% Econ, +10% Research",
					"chips": [_chip("Relic: +12% Econ", "good"), _chip("+10% Research", "good")],
				},
				{
					"id": "listening_post", "label": "Anchor Permanent Harmonic Listening Post",
					"color": Color(0.54, 0.96, 0.68),
					"detail": "Permanent System Modifier: +20% Sensors, +3.5 RP/mo",
					"chips": [_chip("System: +20% Sensors", "good"), _chip("+3.5 RP/mo", "good")],
				},
				{
					"id": "open_dossier", "label": "Expose Black-Ops Survey to the Star Nations",
					"color": Color(1.0, 0.82, 0.42),
					"detail": "+10 Neutral Relations, -8 Solarian Pressure, +6% Crown",
					"chips": [_chip("+10 Neutral Relations", "good"), _chip("-8 Solarian Pressure", "good"), _chip("+6% Crown", "good")],
				},
			],
		}

	# 4. SYSTEM ANOMALY: THE MONOPOLE RUSH
	if arc_id == "monopole_rush":
		if act == 1:
			return {
				"act": 1, "category": CAT_ANOMALY,
				"act_label": "ACT I — GRAVITIC MONOPOLE CONDENSATE",
				"body": "Deep-resonance sweeps in [b]%s[/b] have flagged an extraordinary signature: trace deposits of [b]Gravitic Monopoles[/b] — exotic particles condensed only along ancient binary shear seams. Even grams of the material dramatically improve compensator and missile-drive efficiency." % sys_n,
				"choices": [
					{
						"id": "claim_secret", "label": "Classify Findings & Stake Naval Claim (-40 Cr)",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Costs 40 Cr, +8% Navy, Sets Classified Claim",
						"chips": [_chip("-40 Cr", "warn"), _chip("+8% Navy", "good"), _chip("Branch: Naval Claim", "branch")],
					},
					{
						"id": "claim_charter", "label": "Charter Civilian Prospecting Syndicate",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "+55 Cr, +8% Merchant, -4% Navy",
						"chips": [_chip("+55 Cr", "good"), _chip("+8% Merchant", "good"), _chip("-4% Navy", "bad")],
					},
					{
						"id": "claim_open", "label": "Publish Open Scientific Bulletin",
						"color": Color(0.78, 0.88, 0.96),
						"detail": "+8 Neutral Relations, +6% Reformers",
						"chips": [_chip("+8 Neutral Relations", "good"), _chip("+6% Reformers", "good")],
					},
				],
			}
		if act == 2:
			var rush_txt: String = "Despite your secrecy, rival survey sloops have detected the same shear-band harmonics near %s." % sys_n if _has_flag(ev, "claim_secret") else "Word of the Monopole strike in %s has ignited a frontier rush; rival empires are dispatching armed escorts." % sys_n
			return {
				"act": 2, "category": CAT_ANOMALY,
				"act_label": "ACT II — FRONTIER FRICTION",
				"body": "%s Analysts warn that every deposit across the galaxy is finite and requires sustained fleet presence to extract." % rush_txt,
				"choices": [
					{
						"id": "cordon_held", "label": "Establish Armed Naval Cordon (-35 Spares)",
						"color": Color(1.0, 0.72, 0.36),
						"detail": "Costs 35 Spares, -6 Neutral Relations, Unlocks Monopole Blueprints",
						"chips": [_chip("-35 Spares", "warn"), _chip("-6 Neutral Relations", "bad"), _chip("Unlocks Act III Relic", "branch")],
					},
					{
						"id": "refinery_rights", "label": "Buy Exclusive Orbital Refining Rights (-70 Cr)",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Costs 70 Cr, +8% Merchant, Unlocks Monopole Blueprints",
						"chips": [_chip("-70 Cr", "warn"), _chip("+8% Merchant", "good"), _chip("Unlocks Act III Relic", "branch")],
					},
					{
						"id": "neutral_compact", "label": "Propose Frontier Extraction Compact",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "+8 Neutral Relations, +6% Crown",
						"chips": [_chip("+8 Neutral Relations", "good"), _chip("+6% Crown", "good")],
					},
				],
			}
		var can_mono: bool = _has_flag(ev, "cordon_held") or _has_flag(ev, "refinery_rights")
		return {
			"act": 3, "category": CAT_ANOMALY,
			"act_label": "ACT III — THE MONOPOLE DIVIDEND",
			"body": "The first refined [b]Gravitic Monopole[/b] ingots have been stabilized in [b]%s[/b]. Decide how to channel this breakthrough across your star nation." % sys_n,
			"choices": [
				{
					"id": "monopole_relic", "label": "Issue Monopole Winding Blueprints (Empire Relic)",
					"color": Color(0.48, 0.92, 1.0),
					"locked": not can_mono,
					"lock_reason": "Requires Naval Cordon or Exclusive Refining Rights in Act II",
					"detail": "Permanent Relic: +10% Research, +10% Missiles",
					"chips": [_chip("Relic: +10% Research", "good"), _chip("+10% Missiles", "good")],
				},
				{
					"id": "prospect_boom", "label": "Build Permanent Monopole Conduit in System",
					"color": Color(0.54, 0.96, 0.68),
					"detail": "Permanent System Modifier: +20% Econ, +15% Spares, +10% Yards",
					"chips": [_chip("System: +20% Econ", "good"), _chip("+15% Spares", "good"), _chip("+10% Yards", "good")],
				},
				{
					"id": "sell_ingots", "label": "Auction First Ingots to Galactic Exchanges",
					"color": Color(1.0, 0.82, 0.42),
					"detail": "+150 Cr, +10% Merchant, +6 Neutral Relations",
					"chips": [_chip("+150 Cr", "good"), _chip("+10% Merchant", "good"), _chip("+6 Neutral Relations", "good")],
				},
			],
		}

	# 5. POST-BATTLE LEVIATHAN: WRECK OF THE CORSAIR FLAGSHIP
	if arc_id == "thunder_of_gregor":
		if act == 1:
			return {
				"act": 1, "category": CAT_LEVIATHAN,
				"act_label": "ACT I — THE CORSAIR'S COMMAND GIG",
				"body": "After your victory in [b]%s[/b], rescue cutters pulled the pirate commodore's armored command gig from the debris cloud. Inside sits a fireproof black-market ledger and three surviving quartermasters." % sys_n,
				"choices": [
					{
						"id": "crack_ledger", "label": "Decrypt the Black-Market Ledger (-30 Cr)",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Costs 30 Cr, Unlocks Anti-Corsair Ledger Relic",
						"chips": [_chip("-30 Cr", "warn"), _chip("+6% Navy", "good"), _chip("Branch: Ledger Decrypted", "branch")],
					},
					{
						"id": "interrogate_crew", "label": "Interrogate Corsair Quartermasters",
						"color": Color(1.0, 0.78, 0.38),
						"detail": "+6% Old Guard, +35 Spares",
						"chips": [_chip("+6% Old Guard", "good"), _chip("+35 Spares", "good")],
					},
					{
						"id": "impound_bounty", "label": "Impound Salvage & Claim Prize Bounty",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "+85 Cr, +35 Spares",
						"chips": [_chip("+85 Cr", "good"), _chip("+35 Spares", "good")],
					},
				],
			}
		if act == 2:
			return {
				"act": 2, "category": CAT_LEVIATHAN,
				"act_label": "ACT II — THE FENCE SYNDICATE",
				"body": "The corsair records expose a web of corrupt frontier factors near [b]%s[/b] laundering stolen naval spares and missile telemetry." % sys_n,
				"choices": [
					{
						"id": "oni_network", "label": "Turn Factors into ONI Informants (-45 Cr)",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Costs 45 Cr, Unlocks Anti-Corsair Ledger Relic",
						"chips": [_chip("-45 Cr", "warn"), _chip("Unlocks Act III Relic", "branch")],
					},
					{
						"id": "raid_warehouses", "label": "Raid Factor Warehouses Immediately",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "+70 Spares, +50 Missiles, -4% Merchant",
						"chips": [_chip("+70 Spares", "good"), _chip("+50 Missiles", "good"), _chip("-4% Merchant", "bad")],
					},
					{
						"id": "hand_governors", "label": "Turn Evidence Over to Frontier Governors",
						"color": Color(0.75, 0.85, 0.95),
						"detail": "+8 Neutral Relations, +6% Crown",
						"chips": [_chip("+8 Neutral Relations", "good"), _chip("+6% Crown", "good")],
					},
				],
			}
		var can_corsair: bool = _has_flag(ev, "ledger_cracked") or _has_flag(ev, "oni_network")
		return {
			"act": 3, "category": CAT_LEVIATHAN,
			"act_label": "ACT III — PACIFYING THE CORRIDOR",
			"body": "With the corsair supply ring shattered around [b]%s[/b], merchant traffic is surging back into the sector." % sys_n,
			"choices": [
				{
					"id": "corsair_relic", "label": "Establish Silesian Anti-Corsair Ledger (Empire Relic)",
					"color": Color(0.48, 0.92, 1.0),
					"locked": not can_corsair,
					"lock_reason": "Requires Decrypted Ledger (Act I) or ONI Informants (Act II)",
					"detail": "Permanent Relic: +10% Econ, +10% Spares",
					"chips": [_chip("Relic: +10% Econ", "good"), _chip("+10% Spares", "good")],
				},
				{
					"id": "pacified_port", "label": "Charter Permanent Pacified Trade Anchorage",
					"color": Color(0.54, 0.96, 0.68),
					"detail": "Permanent System Modifier: +18% Econ, +15% Sensors",
					"chips": [_chip("System: +18% Econ", "good"), _chip("+15% Sensors", "good")],
				},
				{
					"id": "prize_windfall", "label": "Distribute Prize-Court Windfall to Fleet",
					"color": Color(1.0, 0.82, 0.42),
					"detail": "+115 Cr, +8% Navy, +8% Merchant",
					"chips": [_chip("+115 Cr", "good"), _chip("+8% Navy", "good"), _chip("+8% Merchant", "good")],
				},
			],
		}

	# 6. POST-BATTLE LEVIATHAN: THE FRONTIER FLEET TELEMETRY CORE
	if arc_id == "solarian_blackbox":
		if act == 1:
			return {
				"act": 1, "category": CAT_LEVIATHAN,
				"act_label": "ACT I — INTACT FLAG-BRIDGE CORE",
				"body": "During post-battle sweeps in [b]%s[/b], salvage crews extracted an unburned enemy Flag-Bridge CIC telemetry core before its thermite charges fired. Its encrypted memory banks hold fleet-level C3I handshakes." % sys_n,
				"choices": [
					{
						"id": "bures_core", "label": "Rush Core to BuRes Cryptography (-45 Cr)",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Costs 45 Cr, +8% Reformers, Sets BuRes Core",
						"chips": [_chip("-45 Cr", "warn"), _chip("+8% Reformers", "good"), _chip("Branch: BuRes Core", "branch")],
					},
					{
						"id": "fleet_cic", "label": "Analyze Tactical Logs in Fleet CIC",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "+8% Navy, +45 Missiles",
						"chips": [_chip("+8% Navy", "good"), _chip("+45 Missiles", "good")],
					},
					{
						"id": "bargaining_chip", "label": "Return War Dead & Hold Core for Leverage",
						"color": Color(1.0, 0.82, 0.42),
						"detail": "+8 Neutral Relations, -6 Solarian Pressure",
						"chips": [_chip("+8 Neutral Relations", "good"), _chip("-6 Solarian Pressure", "good")],
					},
				],
			}
		if act == 2:
			return {
				"act": 2, "category": CAT_LEVIATHAN,
				"act_label": "ACT II — CRACKING THE HANDSHAKE",
				"body": "Cryptanalysts have broken the outer cipher layer of the [b]%s[/b] telemetry core, revealing enemy fire-control timing windows and point-defense handoffs." % sys_n,
				"choices": [
					{
						"id": "counter_doctrine", "label": "Draft Fleetwide Counter-Doctrine (-35 Cr)",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Costs 35 Cr, +10% Reformers, Unlocks C3I Relic",
						"chips": [_chip("-35 Cr", "warn"), _chip("+10% Reformers", "good"), _chip("Unlocks Act III Relic", "branch")],
					},
					{
						"id": "code_exploit", "label": "Exploit Codes for Silent-Running Ambushes",
						"color": Color(1.0, 0.72, 0.36),
						"detail": "+8% Navy, +60 Missiles",
						"chips": [_chip("+8% Navy", "good"), _chip("+60 Missiles", "good")],
					},
					{
						"id": "share_allies", "label": "Share Key Excerpts with Allied Attachés",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "+10 Neutral Relations, +6% Crown",
						"chips": [_chip("+10 Neutral Relations", "good"), _chip("+6% Crown", "good")],
					},
				],
			}
		var can_c3i: bool = _has_flag(ev, "bures_core") or _has_flag(ev, "counter_doctrine")
		return {
			"act": 3, "category": CAT_LEVIATHAN,
			"act_label": "ACT III — BATTLE-FLEET MASTERY",
			"body": "Full decryption of the [b]%s[/b] telemetry core is complete. Your Admiralty Board can now lock in a permanent strategic advantage." % sys_n,
			"choices": [
				{
					"id": "c3i_relic", "label": "Institutionalize Captured C3I Core (Empire Relic)",
					"color": Color(0.48, 0.92, 1.0),
					"locked": not can_c3i,
					"lock_reason": "Requires BuRes Cryptography (Act I) or Counter-Doctrine (Act II)",
					"detail": "Permanent Relic: +15% Research, +6% Fleet Combat",
					"chips": [_chip("Relic: +15% Research", "good"), _chip("+6% Fleet Combat", "good")],
				},
				{
					"id": "sigint_relic", "label": "Archive Signals Exploitation Tables (Empire Relic)",
					"color": Color(0.54, 0.96, 0.68),
					"detail": "Permanent Relic: +12% Missiles, +8% Research",
					"chips": [_chip("Relic: +12% Missiles", "good"), _chip("+8% Research", "good")],
				},
				{
					"id": "diplomatic_settle", "label": "Leverage Findings in Back-Channel Talks",
					"color": Color(1.0, 0.82, 0.42),
					"detail": "+120 Cr, -10 Solarian Pressure, +6% Crown",
					"chips": [_chip("+120 Cr", "good"), _chip("-10 Solarian Pressure", "good"), _chip("+6% Crown", "good")],
				},
			],
		}

	# 7. POST-BATTLE LEVIATHAN: THE GHOST COURIER'S MANIFESTO
	if arc_id == "mesan_courier_intercept":
		if act == 1:
			return {
				"act": 1, "category": CAT_LEVIATHAN,
				"act_label": "ACT I — THE UNMARKED COURIER POD",
				"body": "Amid the wreckage of the engagement in [b]%s[/b], a destroyer pinnace intercepted an unmarked diplomatic courier pod bearing forged transponders and a molecular-sealed data pouch." % sys_n,
				"choices": [
					{
						"id": "read_manifesto", "label": "Crack Molecular Seals in ONI Lab (-40 Cr)",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Costs 40 Cr, Sets Manifesto Decrypted",
						"chips": [_chip("-40 Cr", "warn"), _chip("+6% Reformers", "good"), _chip("Branch: Decrypted Pouch", "branch")],
					},
					{
						"id": "trace_shells", "label": "Trace Transponder Shell Companies",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "+65 Cr, +6% Merchant",
						"chips": [_chip("+65 Cr", "good"), _chip("+6% Merchant", "good")],
					},
					{
						"id": "seal_crown", "label": "Deliver Unopened Under Crown Eyes-Only",
						"color": Color(1.0, 0.82, 0.42),
						"detail": "+10% Crown, -5% Reformers",
						"chips": [_chip("+10% Crown", "good"), _chip("-5% Reformers", "bad")],
					},
				],
			}
		if act == 2:
			return {
				"act": 2, "category": CAT_LEVIATHAN,
				"act_label": "ACT II — SHADOW BROKERS",
				"body": "The pouch outlines a covert lobbying slush fund operating through [b]%s[/b] to inflame border incidents and sabotage naval appropriations." % sys_n,
				"choices": [
					{
						"id": "public_expose", "label": "Leak Full Dossier to Parliamentary Press",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "+10% Reformers, -6% Old Guard, Unlocks Counter-Subversion Charter",
						"chips": [_chip("+10% Reformers", "good"), _chip("-6% Old Guard", "bad"), _chip("Unlocks Act III Relic", "branch")],
					},
					{
						"id": "quiet_purge", "label": "Quietly Purge Compromised Brokers (-50 Cr)",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "Costs 50 Cr, +8% Crown, Unlocks Counter-Subversion Charter",
						"chips": [_chip("-50 Cr", "warn"), _chip("+8% Crown", "good"), _chip("Unlocks Act III Relic", "branch")],
					},
					{
						"id": "escrow_seize", "label": "Freeze & Confiscate Shadow Escrow Accounts",
						"color": Color(1.0, 0.80, 0.38),
						"detail": "+95 Cr, -5 Neutral Relations",
						"chips": [_chip("+95 Cr", "good"), _chip("-5 Neutral Relations", "bad")],
					},
				],
			}
		var can_charter: bool = _has_flag(ev, "public_expose") or _has_flag(ev, "quiet_purge")
		return {
			"act": 3, "category": CAT_LEVIATHAN,
			"act_label": "ACT III — CLOSING THE SHADOW LEDGER",
			"body": "The covert network exposed after the Battle of [b]%s[/b] is cornered. Decide the lasting institutional response." % sys_n,
			"choices": [
				{
					"id": "subversion_relic", "label": "Enact Counter-Subversion Charter (Empire Relic)",
					"color": Color(0.48, 0.92, 1.0),
					"locked": not can_charter,
					"lock_reason": "Requires Public Expose or Quiet Purge in Act II",
					"detail": "Permanent Relic: +10% Econ, +8% Research",
					"chips": [_chip("Relic: +10% Econ", "good"), _chip("+8% Research", "good")],
				},
				{
					"id": "liquidate_escrow", "label": "Liquidate Seized Assets into War Chest",
					"color": Color(0.54, 0.96, 0.68),
					"detail": "+155 Cr, +45 Spares, -6 Neutral Relations",
					"chips": [_chip("+155 Cr", "good"), _chip("+45 Spares", "good"), _chip("-6 Neutral Relations", "bad")],
				},
				{
					"id": "bury_stability", "label": "Seal Archive for Domestic Stability",
					"color": Color(1.0, 0.82, 0.42),
					"detail": "+10% Crown, +8% Old Guard",
					"chips": [_chip("+10% Crown", "good"), _chip("+8% Old Guard", "good")],
				},
			],
		}

	# 8. POST-BATTLE LEVIATHAN: AFTERMATH OF THE SALVO STORM
	if arc_id == "podnought_trials":
		if act == 1:
			return {
				"act": 1, "category": CAT_LEVIATHAN,
				"act_label": "ACT I — SALVO HARMONIZATION ANOMALY",
				"body": "Tactical recorders from your major victory in [b]%s[/b] captured an unexpected fire-control resonance: staggered missile waves saturated enemy point defense far beyond theoretical models." % sys_n,
				"choices": [
					{
						"id": "live_trials", "label": "Fund Live-Fire Ordnance Trials (-55 Cr, -40 Missiles)",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Costs 55 Cr & 40 Missiles, Unlocks Salvo-Storm Relic",
						"chips": [_chip("-55 Cr", "warn"), _chip("-40 Missiles", "warn"), _chip("Branch: Live Trials", "branch")],
					},
					{
						"id": "tank_sim", "label": "Model in BuShips Tactical Tank (-25 Cr)",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "Costs 25 Cr, +6% Reformers",
						"chips": [_chip("-25 Cr", "warn"), _chip("+6% Reformers", "good")],
					},
					{
						"id": "standing_orders", "label": "Issue Immediate Fleet Standing Orders",
						"color": Color(1.0, 0.82, 0.42),
						"detail": "+8% Navy, +40 Missiles",
						"chips": [_chip("+8% Navy", "good"), _chip("+40 Missiles", "good")],
					},
				],
			}
		if act == 2:
			return {
				"act": 2, "category": CAT_LEVIATHAN,
				"act_label": "ACT II — BUWEAPS VS. BUSHIPS",
				"body": "BuWeaps wants a fleetwide software fire-control patch, while BuShips argues for retrofitting orbital ordnance works in [b]%s[/b] to produce harmonized telemetry drives." % sys_n,
				"choices": [
					{
						"id": "fc_patch", "label": "Push Fleetwide Fire-Control Patch (-30 Cr)",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Costs 30 Cr, +10% Reformers, Unlocks Salvo-Storm Relic",
						"chips": [_chip("-30 Cr", "warn"), _chip("+10% Reformers", "good"), _chip("Unlocks Act III Relic", "branch")],
					},
					{
						"id": "works_retrofit", "label": "Retrofit Orbital Ordnance Works (-50 Spares)",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "Costs 50 Spares, +90 Missiles, +6% Old Guard",
						"chips": [_chip("-50 Spares", "warn"), _chip("+90 Missiles", "good"), _chip("+6% Old Guard", "good")],
					},
					{
						"id": "split_program", "label": "Fund Compromise Pilot Across Both Bureaus (-45 Cr)",
						"color": Color(1.0, 0.82, 0.42),
						"detail": "Costs 45 Cr, +6% Navy, +6% Crown",
						"chips": [_chip("-45 Cr", "warn"), _chip("+6% Navy", "good"), _chip("+6% Crown", "good")],
					},
				],
			}
		var can_salvo: bool = _has_flag(ev, "live_trials") or _has_flag(ev, "fc_patch")
		return {
			"act": 3, "category": CAT_LEVIATHAN,
			"act_label": "ACT III — NEW ORDNANCE DOCTRINE",
			"body": "The lessons of the Salvo Storm at [b]%s[/b] are ready to be forged into permanent naval power." % sys_n,
			"choices": [
				{
					"id": "salvo_relic", "label": "Adopt Salvo-Storm Fire-Control Doctrine (Empire Relic)",
					"color": Color(0.48, 0.92, 1.0),
					"locked": not can_salvo,
					"lock_reason": "Requires Live-Fire Trials (Act I) or Fire-Control Patch (Act II)",
					"detail": "Permanent Relic: +15% Missiles, +6% Fleet Combat",
					"chips": [_chip("Relic: +15% Missiles", "good"), _chip("+6% Fleet Combat", "good")],
				},
				{
					"id": "proving_ground", "label": "Dedicate Permanent Ordnance Proving Ground",
					"color": Color(0.54, 0.96, 0.68),
					"detail": "Permanent System Modifier: +22% Missiles, +15% Yards",
					"chips": [_chip("System: +22% Missiles", "good"), _chip("+15% Yards", "good")],
				},
				{
					"id": "export_manual", "label": "License Tactical Manual to Allied Navies",
					"color": Color(1.0, 0.82, 0.42),
					"detail": "+105 Cr, +8 Neutral Relations, +6% Navy",
					"chips": [_chip("+105 Cr", "good"), _chip("+8 Neutral Relations", "good"), _chip("+6% Navy", "good")],
				},
			],
		}

	# 9. STRATEGIC CHAIN: THE GRAYSON TECHNICAL ACCORD
	if arc_id == "grayson_covenant":
		if act == 1:
			return {
				"act": 1, "category": CAT_CRISIS,
				"act_label": "ACT I — ALLIED COMPENSATOR PROPOSAL",
				"body": "Allied engineers from [b]%s[/b] propose a joint technical accord: they will share high-tolerance inertial compensator metallurgy in exchange for shipyard tooling and fleet training." % sys_n,
				"choices": [
					{
						"id": "full_accord", "label": "Sign Full Technical Exchange (-55 Cr, -30 Spares)",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Costs 55 Cr & 30 Spares, +10 Neutral Relations, Sets Full Accord",
						"chips": [_chip("-55 Cr", "warn"), _chip("-30 Spares", "warn"), _chip("+10 Neutral Relations", "good"), _chip("Branch: Full Accord", "branch")],
					},
					{
						"id": "limited_license", "label": "Purchase Limited Materials License (-30 Cr)",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "Costs 30 Cr, +6% Merchant",
						"chips": [_chip("-30 Cr", "warn"), _chip("+6% Merchant", "good")],
					},
					{
						"id": "decline_foreign", "label": "Decline Foreign Dependence",
						"color": Color(1.0, 0.72, 0.40),
						"detail": "+10% Old Guard, +40 Spares, -6 Neutral Relations",
						"chips": [_chip("+10% Old Guard", "good"), _chip("+40 Spares", "good"), _chip("-6 Neutral Relations", "bad")],
					},
				],
			}
		if act == 2:
			return {
				"act": 2, "category": CAT_CRISIS,
				"act_label": "ACT II — SHIPYARD GUILD BACKLASH",
				"body": "Domestic shipyard guilds warn that joint slipway standards threaten home-system contracts, while Reformer admirals hail the compensator performance leap." ,
				"choices": [
					{
						"id": "joint_teams", "label": "Back Joint Engineering Teams",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "+10% Reformers, -6% Old Guard, Unlocks Metallurgy Relic",
						"chips": [_chip("+10% Reformers", "good"), _chip("-6% Old Guard", "bad"), _chip("Unlocks Act III Relic", "branch")],
					},
					{
						"id": "guild_contracts", "label": "Guarantee Domestic Guild Subcontracts (-50 Cr)",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "Costs 50 Cr, +10% Merchant, +6% Old Guard",
						"chips": [_chip("-50 Cr", "warn"), _chip("+10% Merchant", "good"), _chip("+6% Old Guard", "good")],
					},
					{
						"id": "aux_yards", "label": "Restrict Accord to Auxiliary Repair Yards",
						"color": Color(1.0, 0.82, 0.42),
						"detail": "+6% Old Guard, +45 Spares",
						"chips": [_chip("+6% Old Guard", "good"), _chip("+45 Spares", "good")],
					},
				],
			}
		var can_accord: bool = _has_flag(ev, "full_accord") or _has_flag(ev, "joint_teams")
		return {
			"act": 3, "category": CAT_CRISIS,
			"act_label": "ACT III — RATIFYING THE ACCORD",
			"body": "Joint compensator trials tied to [b]%s[/b] have concluded with stellar reliability figures. Parliament awaits final ratification." % sys_n,
			"choices": [
				{
					"id": "accord_relic", "label": "Ratify Compensator Metallurgy Accord (Empire Relic)",
					"color": Color(0.48, 0.92, 1.0),
					"locked": not can_accord,
					"lock_reason": "Requires Full Accord (Act I) or Joint Teams (Act II)",
					"detail": "Permanent Relic: +12% Spares, +10% Research",
					"chips": [_chip("Relic: +12% Spares", "good"), _chip("+10% Research", "good")],
				},
				{
					"id": "joint_slipways", "label": "Commission Permanent Joint Alliance Slipways",
					"color": Color(0.54, 0.96, 0.68),
					"detail": "Permanent System Modifier: +20% Yards, +12% Econ",
					"chips": [_chip("System: +20% Yards", "good"), _chip("+12% Econ", "good")],
				},
				{
					"id": "domestic_act", "label": "Pass Domestic Shipbuilding Protection Act",
					"color": Color(1.0, 0.82, 0.42),
					"detail": "+10% Old Guard, +10% Merchant, +90 Cr",
					"chips": [_chip("+10% Old Guard", "good"), _chip("+10% Merchant", "good"), _chip("+90 Cr", "good")],
				},
			],
		}

	# 10. STRATEGIC CHAIN: THE SILESIAN CARTEL RECKONING
	if arc_id == "silesian_syndicate_audit":
		if act == 1:
			return {
				"act": 1, "category": CAT_CRISIS,
				"act_label": "ACT I — THE SYNDICATE BARGAIN",
				"body": "A wealthy coalition of frontier merchant syndicates centered on [b]%s[/b] offers to underwrite anti-piracy patrols — in exchange for bonded customs immunity across your trade lanes." % sys_n,
				"choices": [
					{
						"id": "audit_books", "label": "Audit Syndicate Ledgers First (-30 Cr)",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Costs 30 Cr, +6% Crown, Sets Ledgers Audited",
						"chips": [_chip("-30 Cr", "warn"), _chip("+6% Crown", "good"), _chip("Branch: Ledgers Audited", "branch")],
					},
					{
						"id": "take_subsidy", "label": "Accept Patrol Subsidy Immediately",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "+110 Cr, +8% Merchant, -8% Navy",
						"chips": [_chip("+110 Cr", "good"), _chip("+8% Merchant", "good"), _chip("-8% Navy", "bad")],
					},
					{
						"id": "reject_cartel", "label": "Reject Cartel Immunity Outright",
						"color": Color(1.0, 0.68, 0.42),
						"detail": "+10% Navy, -6% Merchant",
						"chips": [_chip("+10% Navy", "good"), _chip("-6% Merchant", "bad")],
					},
				],
			}
		if act == 2:
			return {
				"act": 2, "category": CAT_CRISIS,
				"act_label": "ACT II — CONTRABAND IN THE CONVOY",
				"body": "Customs cutters in [b]%s[/b] have uncovered syndicate hulls smuggling military-grade missile seeker heads inside bonded agricultural crates." % sys_n,
				"choices": [
					{
						"id": "bonded_charter", "label": "Negotiate Regulated Bonded Charter (-35 Cr)",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Costs 35 Cr, +8% Merchant, Unlocks Free-Port Modifier",
						"chips": [_chip("-35 Cr", "warn"), _chip("+8% Merchant", "good"), _chip("Branch: Bonded Charter", "branch")],
					},
					{
						"id": "prosecute_factors", "label": "Prosecute Corrupt Factors Publicly",
						"color": Color(1.0, 0.72, 0.36),
						"detail": "+10% Navy, +6% Crown, -8% Merchant",
						"chips": [_chip("+10% Navy", "good"), _chip("+6% Crown", "good"), _chip("-8% Merchant", "bad")],
					},
					{
						"id": "seize_cargo", "label": "Confiscate Contraband for Fleet Magazines",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "+80 Missiles, +45 Spares, -6% Merchant",
						"chips": [_chip("+80 Missiles", "good"), _chip("+45 Spares", "good"), _chip("-6% Merchant", "bad")],
					},
				],
			}
		var can_freeport: bool = _has_flag(ev, "books_audited") or _has_flag(ev, "bonded_charter")
		return {
			"act": 3, "category": CAT_CRISIS,
			"act_label": "ACT III — FRONTIER CUSTOMS ORDER",
			"body": "The syndicate crisis in [b]%s[/b] has reached a settlement. Choose the permanent commercial regime for the sector." % sys_n,
			"choices": [
				{
					"id": "freeport_mod", "label": "Charter Permanent Regulated Free-Port Exchange",
					"color": Color(0.48, 0.92, 1.0),
					"locked": not can_freeport,
					"lock_reason": "Requires Ledger Audit (Act I) or Bonded Charter (Act II)",
					"detail": "Permanent System Modifier: +22% Econ, +12% Spares",
					"chips": [_chip("System: +22% Econ", "good"), _chip("+12% Spares", "good")],
				},
				{
					"id": "prize_relic", "label": "Enact Admiralty Convoy Prize Charter (Empire Relic)",
					"color": Color(0.54, 0.96, 0.68),
					"detail": "Permanent Relic: +12% Econ, +8% Missiles",
					"chips": [_chip("Relic: +12% Econ", "good"), _chip("+8% Missiles", "good")],
				},
				{
					"id": "naval_customs", "label": "Impose Direct Naval Customs Administration",
					"color": Color(1.0, 0.82, 0.42),
					"detail": "+12% Navy, +75 Cr, -8% Merchant",
					"chips": [_chip("+12% Navy", "good"), _chip("+75 Cr", "good"), _chip("-8% Merchant", "bad")],
				},
			],
		}

	# 11. STRATEGIC CHAIN: THE JEUNE ÉCOLE WHITE PAPER
	if arc_id == "admiralty_white_paper":
		if act == 1:
			return {
				"act": 1, "category": CAT_CRISIS,
				"act_label": "ACT I — CHALLENGE TO THE WALL OF BATTLE",
				"body": "A group of decorated junior officers at [b]%s[/b] has published an explosive White Paper arguing that pod-layers and LAC carriers have rendered traditional superdreadnought Walls of Battle obsolete." % sys_n,
				"choices": [
					{
						"id": "back_jeune", "label": "Endorse the Reformer White Paper",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "+12% Reformers, -10% Old Guard, Unlocks Pod & LAC Relic",
						"chips": [_chip("+12% Reformers", "good"), _chip("-10% Old Guard", "bad"), _chip("Branch: Jeune École", "branch")],
					},
					{
						"id": "back_wall", "label": "Defend the Traditional Wall of Battle",
						"color": Color(1.0, 0.72, 0.36),
						"detail": "+12% Old Guard, -10% Reformers, Unlocks Wall of Battle Relic",
						"chips": [_chip("+12% Old Guard", "good"), _chip("-10% Reformers", "bad"), _chip("Branch: Wall of Battle", "branch")],
					},
					{
						"id": "balanced_trials", "label": "Commission Live Fleet Wargames (-45 Cr)",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "Costs 45 Cr, +6% Navy, +6% Crown",
						"chips": [_chip("-45 Cr", "warn"), _chip("+6% Navy", "good"), _chip("+6% Crown", "good")],
					},
				],
			}
		if act == 2:
			return {
				"act": 2, "category": CAT_CRISIS,
				"act_label": "ACT II — PARLIAMENTARY HEARINGS",
				"body": "The doctrinal rift has spilled onto the floor of Parliament, with appropriations committees threatening to freeze capital-ship funding until the Admiralty speaks with one voice." ,
				"choices": [
					{
						"id": "reformer_testimony", "label": "Let Reformer Theorists Testify Live",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "+10% Reformers, -6% Old Guard, Unlocks Pod & LAC Relic",
						"chips": [_chip("+10% Reformers", "good"), _chip("-6% Old Guard", "bad"), _chip("Unlocks Pod/LAC Relic", "branch")],
					},
					{
						"id": "unified_plan", "label": "Present Unified Naval Procurement Plan (-40 Cr)",
						"color": Color(0.54, 0.96, 0.68),
						"detail": "Costs 40 Cr, +10% Crown, +6% Navy",
						"chips": [_chip("-40 Cr", "warn"), _chip("+10% Crown", "good"), _chip("+6% Navy", "good")],
					},
					{
						"id": "gag_order", "label": "Enforce Strict Admiralty Discipline",
						"color": Color(1.0, 0.72, 0.36),
						"detail": "+10% Old Guard, -6% Crown",
						"chips": [_chip("+10% Old Guard", "good"), _chip("-6% Crown", "bad")],
					},
				],
			}
		var can_jeune: bool = _has_flag(ev, "backed_jeune") or _has_flag(ev, "reformer_testimony")
		var can_wall: bool = _has_flag(ev, "backed_wall")
		return {
			"act": 3, "category": CAT_CRISIS,
			"act_label": "ACT III — THE FLEET DOCTRINE ACT",
			"body": "The Admiralty White Paper debate has reached its decisive vote. Lock in the doctrine that will define your navy for a generation." ,
			"choices": [
				{
					"id": "jeune_relic", "label": "Adopt Jeune École Pod & LAC Doctrine (Empire Relic)",
					"color": Color(0.48, 0.92, 1.0),
					"locked": not can_jeune,
					"lock_reason": "Requires endorsing White Paper (Act I) or Reformer Testimony (Act II)",
					"detail": "Permanent Relic: +15% Missiles, +10% Research",
					"chips": [_chip("Relic: +15% Missiles", "good"), _chip("+10% Research", "good")],
				},
				{
					"id": "wall_relic", "label": "Codify Wall of Battle Gunnery Standard (Empire Relic)",
					"color": Color(1.0, 0.78, 0.38),
					"locked": not can_wall,
					"lock_reason": "Requires defending the Wall of Battle in Act I",
					"detail": "Permanent Relic: +10% Spares, +8% Fleet Combat",
					"chips": [_chip("Relic: +10% Spares", "good"), _chip("+8% Fleet Combat", "good")],
				},
				{
					"id": "combined_arms", "label": "Pass Balanced Combined-Arms Naval Act",
					"color": Color(0.54, 0.96, 0.68),
					"detail": "+8% Navy, +8% Crown, +75 Cr, +45 Spares",
					"chips": [_chip("+8% Navy", "good"), _chip("+8% Crown", "good"), _chip("+75 Cr", "good"), _chip("+45 Spares", "good")],
				},
			],
		}

	# 12. ONCE-PER-CAMPAIGN OFFICERS' DUEL: FIELD OF DISHONOR
	if arc_id == "field_of_dishonor":
		var a_name: String = str(ctx.get("a_name", "Senior Officer A"))
		var a_ship: String = str(ctx.get("a_ship", "Flagship"))
		var a_bloc: String = str(ctx.get("a_bloc", "navy")).capitalize()
		var b_name: String = str(ctx.get("b_name", "Senior Officer B"))
		var b_ship: String = str(ctx.get("b_ship", "Cruiser"))
		var b_bloc: String = str(ctx.get("b_bloc", "crown")).capitalize()
		if act == 1:
			return {
				"act": 1, "category": CAT_DUEL,
				"act_label": "ACT I — THE ACCUSATION",
				"body": "A bitter public controversy has erupted at Admiralty House in [b]%s[/b] between [b]%s[/b] (%s) and [b]%s[/b] (%s). Accusations of political sabotage and cowardice have escalated into a formal challenge under the [b]Code Duello[/b]. Both are valuable officers — and one will not walk off the field." % [sys_n, a_name, a_ship, b_name, b_ship],
				"choices": [
					{
						"id": "back_a", "label": "Back %s (%s)" % [a_name, a_ship],
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Win: +%s & +Navy, Lose: -%s & -Crown" % [a_bloc, a_bloc],
						"chips": [_chip("Win: +14%% %s" % a_bloc, "good"), _chip("Lose: -12%% %s" % a_bloc, "bad"), _chip("Branch: Backed %s" % a_name, "branch")],
					},
					{
						"id": "back_b", "label": "Back %s (%s)" % [b_name, b_ship],
						"color": Color(0.95, 0.72, 1.0),
						"detail": "Win: +%s & +Navy, Lose: -%s & -Crown" % [b_bloc, b_bloc],
						"chips": [_chip("Win: +14%% %s" % b_bloc, "good"), _chip("Lose: -12%% %s" % b_bloc, "bad"), _chip("Branch: Backed %s" % b_name, "branch")],
					},
					{
						"id": "abstain", "label": "Abstain — Enforce Strict Admiralty Neutrality",
						"color": Color(0.74, 0.82, 0.90),
						"detail": "No political benefits; one officer will still die",
						"chips": [_chip("No Bloc Benefits", "info"), _chip("1 Valuable Officer Dies", "bad")],
					},
				],
			}
		if act == 2:
			var stance_s: String = ("Your public backing of [b]%s[/b] has galvanized %s circles." % [a_name, a_bloc]) if _has_flag(ev, "backed_a") else (("Your public backing of [b]%s[/b] has galvanized %s circles." % [b_name, b_bloc]) if _has_flag(ev, "backed_b") else "Your refusal to take sides has left both camps icy and determined to settle the matter in blood.")
			return {
				"act": 2, "category": CAT_DUEL,
				"act_label": "ACT II — SECONDS & TERMS",
				"body": "%s Both principals have named their seconds and chosen plasma pistols at twelve paces. How will the Admiralty oversee the grounds?" % stance_s,
				"choices": [
					{
						"id": "private_grounds", "label": "Provide Admiralty Seconds & Private Grounds (-25 Cr)",
						"color": Color(0.48, 0.92, 1.0),
						"detail": "Costs 25 Cr, +10% odds for backed officer, softens scandal",
						"chips": [_chip("-25 Cr", "warn"), _chip("+10% Backed Odds", "good"), _chip("Softens Fallout", "info")],
					},
					{
						"id": "public_duel", "label": "Allow Strict Code Duello in Public View",
						"color": Color(1.0, 0.68, 0.42),
						"detail": "High stakes: amplifies bloc gain on win & loss on defeat",
						"chips": [_chip("Win: +18% Bloc", "good"), _chip("Lose: -16% Bloc", "bad")],
					},
					{
						"id": "mediation_tried", "label": "Send Senior Chaplain for Last-Minute Mediation",
						"color": Color(0.75, 0.85, 0.95),
						"detail": "+4% Crown, reduces fallout if backed officer falls",
						"chips": [_chip("+4% Crown", "good"), _chip("Reduced Fallout", "info")],
					},
				],
			}
		var backed_lbl: String = a_name if _has_flag(ev, "backed_a") else (b_name if _has_flag(ev, "backed_b") else "Neither Officer (Abstained)")
		return {
			"act": 3, "category": CAT_DUEL,
			"act_label": "ACT III — DAWN ON THE FIELD OF HONOR",
			"body": "Mist clings to the dueling ground outside [b]%s[/b]. [b]%s[/b] and [b]%s[/b] stand back to back at twelve paces. Your stated position: [b]%s[/b]. The seconds step clear and raise the signal handkerchief." % [sys_n, a_name, b_name, backed_lbl],
			"choices": [
				{
					"id": "resolve_duel", "label": "Drop the Handkerchief — Resolve the Duel",
					"color": Color(0.95, 0.72, 1.0),
					"detail": "One valuable officer will fall; survivor gains +40 XP",
					"chips": [_chip("1 Officer KIA", "bad"), _chip("Survivor +40 XP", "good"), _chip("Resolves Bloc Stakes", "branch")],
				},
			],
		}

	return {}


# ---------------------------------------------------------------------------
# CHOICE EFFECT RESOLVERS FOR ALL 12 BRANCHING CHAINS
# ---------------------------------------------------------------------------

static func apply_choice_effects(state, pf: String, emp: Dictionary, arc_id: String, act: int, cid: String, ev: Dictionary) -> String:
	var sys_id: String = str(ev.get("system_id", ""))
	var ctx: Dictionary = ev.get("context", {}) if typeof(ev.get("context", null)) == TYPE_DICTIONARY else {}

	# 1. MEDUSA SIGNAL
	if arc_id == "basilisk_terminus":
		if act == 1:
			if cid == "stealth_decode":
				_spend_or_grant(state, pf, emp, -25.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 9.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 3.0)
				_set_flag(ev, "stealth_decode", true)
				return "Passively decoded the Medusa harmonic (-25 Cr, +6% Reformers)."
			if cid == "seize_buoy":
				_spend_or_grant(state, pf, emp, 0.0, 35.0)
				_adj_neutral(state, pf, -4)
				_set_flag(ev, "seize_buoy", true)
				return "Seized the stealth buoy (+35 Spares, -4 Neutral Relations)."
			DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
			DomesticFactionsType.adjust_bloc(state, pf, "nobility", 4.0)
			return "Jammed the rogue signal (+6% Navy, +4% Crown)."
		if act == 2:
			if cid == "oni_sting":
				_spend_or_grant(state, pf, emp, -40.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				_set_flag(ev, "oni_sting", true)
				return "Launched silent ONI telemetry sting (-40 Cr, +6% Navy)."
			_spend_or_grant(state, pf, emp, 65.0)
			DomesticFactionsType.adjust_bloc(state, pf, "merchants", 8.0)
			DomesticFactionsType.adjust_bloc(state, pf, "admiralty", -4.0)
			return "Opened frontier corridor to merchant tolls (+65 Cr, +8% Merchant, -4% Navy)."
		if cid == "recon_relic":
			_add_relic(state, {"id": "basilisk_recon", "name": "Basilisk Reconnaissance Protocols", "desc": "+10% Research, +5% Fleet Combat", "research_mult": 1.10, "combat_mult": 1.05})
			return "Unlocked Empire Relic: Basilisk Reconnaissance Protocols (+10% Research, +5% Combat)."
		if cid == "telemetry_array":
			_add_sys_mod(state, sys_id, {"id": "medusa_telemetry_array", "name": "Medusa Telemetry Array", "desc": "Deep-space stealth picket network.", "econ_mult": 1.15, "sensor_bonus": 0.15, "research_bonus": 2.0})
			return "Established permanent Medusa Telemetry Array (+15% Econ, +15% Sensors, +2.0 RP/mo)."
		_spend_or_grant(state, pf, emp, 130.0)
		DomesticFactionsType.adjust_bloc(state, pf, "merchants", 10.0)
		DomesticFactionsType.adjust_bloc(state, pf, "admiralty", -6.0)
		return "Auctioned corridor charts to guilds (+130 Cr, +10% Merchant, -6% Navy)."

	# 2. DERELICT OF THE ZEALOT
	if arc_id == "masadan_hulk":
		if act == 1:
			if cid == "marine_sweep":
				_spend_or_grant(state, pf, emp, 0.0, -20.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				_set_flag(ev, "marine_sweep", true)
				return "Marines secured the hulk's engineering decks (-20 Spares, +6% Navy)."
			if cid == "strip_salvage":
				_spend_or_grant(state, pf, emp, 40.0, 55.0)
				return "Stripped derelict outer armor (+40 Cr, +55 Spares)."
			DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 7.5)
			DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 2.5)
			return "Quarantined wreck and completed remote lidar sweeps (+5% Reformers)."
		if act == 2:
			if cid == "save_nodes":
				_spend_or_grant(state, pf, emp, -45.0)
				_set_flag(ev, "nodes_saved", true)
				return "Stabilized and extracted the experimental alpha-node bank (-45 Cr)."
			if cid == "strip_alloy":
				_spend_or_grant(state, pf, emp, 0.0, 65.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", -6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", -2.0)
				return "Cut loose battle-steel alloy (+65 Spares, -4% Reformers)."
			DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 8.0)
			DomesticFactionsType.adjust_bloc(state, pf, "nobility", 6.0)
			return "Scuttled unstable fusion bottle safely (+8% Navy, +6% Crown)."
		if cid == "alpha_relic":
			_add_relic(state, {"id": "alpha_node_winding", "name": "Reverse-Engineered Alpha Nodes", "desc": "+12% Research, +8% Spares", "research_mult": 1.12, "spares_mult": 1.08})
			return "Unlocked Empire Relic: Reverse-Engineered Alpha Nodes (+12% Research, +8% Spares)."
		if cid == "salvage_yard":
			_add_sys_mod(state, sys_id, {"id": "hulk_salvage_drydock", "name": "Hulk Salvage Drydock", "desc": "Converted derelict repair gantry.", "yard_mult": 1.18, "spares_mult": 1.15})
			return "Established permanent Hulk Salvage Drydock (+18% Yards, +15% Spares)."
		_spend_or_grant(state, pf, emp, 60.0)
		DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 12.0)
		DomesticFactionsType.adjust_bloc(state, pf, "nobility", 8.0)
		return "Dedicated the derelict as a Frontier Naval Memorial (+60 Cr, +12% Navy, +8% Crown)."

	# 3. SILENT BEACON OF THE VERGE
	if arc_id == "enigma_beacon":
		if act == 1:
			if cid == "tap_key":
				_spend_or_grant(state, pf, emp, -35.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 9.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 3.0)
				_set_flag(ev, "key_tapped", true)
				return "Spliced passive cipher tap into Verge buoy (-35 Cr, +6% Reformers)."
			if cid == "shatter_beacon":
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 8.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", -9.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 3.0)
				_adj_neutral(state, pf, -4)
				return "Shattered black-hull buoy (+8% Navy, +6% Old Guard, -4 Neutral)."
			DomesticFactionsType.adjust_bloc(state, pf, "nobility", 5.0)
			_set_flag(ev, "relay_traced", true)
			return "Logged harmonic burst schedule without alerting operators (+5% Crown)."
		if act == 2:
			if cid == "capture_drone":
				_spend_or_grant(state, pf, emp, 0.0, -30.0)
				_set_flag(ev, "drone_captured", true)
				return "Captured unmarked courier drone intact (-30 Spares)."
			if cid == "poison_data":
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 12.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 4.0)
				SolarianCrisisType.adjust_pressure(state, -6.0)
				return "Fed poisoned telemetry to black-ops relay (+8% Reformers, -6 Solarian Pressure)."
			_spend_or_grant(state, pf, emp, 40.0)
			_adj_neutral(state, pf, 8)
			return "Tracked departure vector and shared findings (+40 Cr, +8 Neutral Relations)."
		if cid == "verge_relic":
			_add_relic(state, {"id": "verge_cartography", "name": "Verge Gravitic Cartography", "desc": "+12% Econ, +10% Research", "econ_mult": 1.12, "research_mult": 1.10})
			return "Unlocked Empire Relic: Verge Gravitic Cartography (+12% Econ, +10% Research)."
		if cid == "listening_post":
			_add_sys_mod(state, sys_id, {"id": "harmonic_listening_post", "name": "Harmonic Listening Post", "desc": "Deep-space gravitic monitoring array.", "sensor_bonus": 0.20, "research_bonus": 3.5})
			return "Anchored permanent Harmonic Listening Post (+20% Sensors, +3.5 RP/mo)."
		_adj_neutral(state, pf, 10)
		SolarianCrisisType.adjust_pressure(state, -8.0)
		DomesticFactionsType.adjust_bloc(state, pf, "nobility", 6.0)
		return "Exposed black-ops survey to the galaxy (+10 Neutral, -8 Solarian Pressure, +6% Crown)."

	# 4. THE MONOPOLE RUSH
	if arc_id == "monopole_rush":
		if act == 1:
			if cid == "claim_secret":
				_spend_or_grant(state, pf, emp, -40.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 8.0)
				_set_flag(ev, "claim_secret", true)
				return "Classified Gravitic Monopole strike and staked naval claim (-40 Cr, +8% Navy)."
			if cid == "claim_charter":
				_spend_or_grant(state, pf, emp, 55.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 8.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", -4.0)
				return "Chartered civilian prospecting syndicate (+55 Cr, +8% Merchant, -4% Navy)."
			_adj_neutral(state, pf, 8)
			DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 9.0)
			DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 3.0)
			return "Published open Monopole scientific bulletin (+8 Neutral Relations, +6% Reformers)."
		if act == 2:
			if cid == "cordon_held":
				_spend_or_grant(state, pf, emp, 0.0, -35.0)
				_adj_neutral(state, pf, -6)
				_set_flag(ev, "cordon_held", true)
				return "Held armed naval cordon around Monopole seam (-35 Spares, -6 Neutral Relations)."
			if cid == "refinery_rights":
				_spend_or_grant(state, pf, emp, -70.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 8.0)
				_set_flag(ev, "refinery_rights", true)
				return "Secured exclusive orbital refining rights (-70 Cr, +8% Merchant)."
			_adj_neutral(state, pf, 8)
			DomesticFactionsType.adjust_bloc(state, pf, "nobility", 6.0)
			return "Proposed Frontier Extraction Compact (+8 Neutral Relations, +6% Crown)."
		if cid == "monopole_relic":
			_add_relic(state, {"id": "monopole_windings", "name": "Monopole Winding Blueprints", "desc": "+10% Research, +10% Missiles", "research_mult": 1.10, "msl_mult": 1.10})
			return "Unlocked Empire Relic: Monopole Winding Blueprints (+10% Research, +10% Missiles)."
		if cid == "prospect_boom":
			_add_sys_mod(state, sys_id, {"id": "monopole_conduit", "name": "Monopole Extraction Conduit", "desc": "Stabilized gravitic monopole refinery.", "econ_mult": 1.20, "spares_mult": 1.15, "yard_mult": 1.10})
			return "Built permanent Monopole Extraction Conduit (+20% Econ, +15% Spares, +10% Yards)."
		_spend_or_grant(state, pf, emp, 150.0)
		DomesticFactionsType.adjust_bloc(state, pf, "merchants", 10.0)
		_adj_neutral(state, pf, 6)
		return "Auctioned first Monopole ingots (+150 Cr, +10% Merchant, +6 Neutral)."

	# 5. WRECK OF THE CORSAIR FLAGSHIP
	if arc_id == "thunder_of_gregor":
		if act == 1:
			if cid == "crack_ledger":
				_spend_or_grant(state, pf, emp, -30.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				_set_flag(ev, "ledger_cracked", true)
				return "Decrypted corsair black-market ledger (-30 Cr, +6% Navy)."
			if cid == "interrogate_crew":
				_spend_or_grant(state, pf, emp, 0.0, 35.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", -9.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 3.0)
				return "Interrogated corsair quartermasters (+35 Spares, +6% Old Guard)."
			_spend_or_grant(state, pf, emp, 85.0, 35.0)
			return "Impounded corsair salvage and prize bounty (+85 Cr, +35 Spares)."
		if act == 2:
			if cid == "oni_network":
				_spend_or_grant(state, pf, emp, -45.0)
				_set_flag(ev, "oni_network", true)
				return "Turned frontier factors into ONI informants (-45 Cr)."
			if cid == "raid_warehouses":
				_spend_or_grant(state, pf, emp, 0.0, 70.0, 50.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", -4.0)
				return "Raided factor warehouses (+70 Spares, +50 Missiles, -4% Merchant)."
			_adj_neutral(state, pf, 8)
			DomesticFactionsType.adjust_bloc(state, pf, "nobility", 6.0)
			return "Delivered factor evidence to local governors (+8 Neutral, +6% Crown)."
		if cid == "corsair_relic":
			_add_relic(state, {"id": "anti_corsair_ledger", "name": "Silesian Anti-Corsair Ledger", "desc": "+10% Econ, +10% Spares", "econ_mult": 1.10, "spares_mult": 1.10})
			return "Unlocked Empire Relic: Silesian Anti-Corsair Ledger (+10% Econ, +10% Spares)."
		if cid == "pacified_port":
			_add_sys_mod(state, sys_id, {"id": "pacified_anchorage", "name": "Pacified Trade Anchorage", "desc": "Secured anti-piracy convoy hub.", "econ_mult": 1.18, "sensor_bonus": 0.15})
			return "Chartered permanent Pacified Trade Anchorage (+18% Econ, +15% Sensors)."
		_spend_or_grant(state, pf, emp, 115.0)
		DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 8.0)
		DomesticFactionsType.adjust_bloc(state, pf, "merchants", 8.0)
		return "Distributed prize-court windfall (+115 Cr, +8% Navy, +8% Merchant)."

	# 6. FRONTIER FLEET TELEMETRY CORE
	if arc_id == "solarian_blackbox":
		if act == 1:
			if cid == "bures_core":
				_spend_or_grant(state, pf, emp, -45.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 12.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 4.0)
				_set_flag(ev, "bures_core", true)
				return "Rushed captured telemetry core to BuRes (-45 Cr, +8% Reformers)."
			if cid == "fleet_cic":
				_spend_or_grant(state, pf, emp, 0.0, 0.0, 45.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 8.0)
				return "Analyzed tactical logs in Fleet CIC (+8% Navy, +45 Missiles)."
			_adj_neutral(state, pf, 8)
			SolarianCrisisType.adjust_pressure(state, -6.0)
			return "Returned war dead while holding core for leverage (+8 Neutral, -6 Pressure)."
		if act == 2:
			if cid == "counter_doctrine":
				_spend_or_grant(state, pf, emp, -35.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 15.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 5.0)
				_set_flag(ev, "counter_doctrine", true)
				return "Drafted fleetwide C3I counter-doctrine (-35 Cr, +10% Reformers)."
			if cid == "code_exploit":
				_spend_or_grant(state, pf, emp, 0.0, 0.0, 60.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 8.0)
				return "Prepared ambush exploit tables (+8% Navy, +60 Missiles)."
			_adj_neutral(state, pf, 10)
			DomesticFactionsType.adjust_bloc(state, pf, "nobility", 6.0)
			return "Shared telemetry excerpts with allied attachés (+10 Neutral, +6% Crown)."
		if cid == "c3i_relic":
			_add_relic(state, {"id": "captured_c3i_core", "name": "Captured Battle-Fleet C3I Core", "desc": "+15% Research, +6% Fleet Combat", "research_mult": 1.15, "combat_mult": 1.06})
			return "Unlocked Empire Relic: Captured Battle-Fleet C3I Core (+15% Research, +6% Combat)."
		if cid == "sigint_relic":
			_add_relic(state, {"id": "sigint_archive", "name": "Signals Exploitation Archive", "desc": "+12% Missiles, +8% Research", "msl_mult": 1.12, "research_mult": 1.08})
			return "Unlocked Empire Relic: Signals Exploitation Archive (+12% Missiles, +8% Research)."
		_spend_or_grant(state, pf, emp, 120.0)
		SolarianCrisisType.adjust_pressure(state, -10.0)
		DomesticFactionsType.adjust_bloc(state, pf, "nobility", 6.0)
		return "Leveraged telemetry core in back-channel talks (+120 Cr, -10 Pressure, +6% Crown)."

	# 7. GHOST COURIER'S MANIFESTO
	if arc_id == "mesan_courier_intercept":
		if act == 1:
			if cid == "read_manifesto":
				_spend_or_grant(state, pf, emp, -40.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 9.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 3.0)
				_set_flag(ev, "manifesto_read", true)
				return "Cracked molecular seals on intercepted courier pouch (-40 Cr, +6% Reformers)."
			if cid == "trace_shells":
				_spend_or_grant(state, pf, emp, 65.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 6.0)
				return "Traced shell-company accounts (+65 Cr, +6% Merchant)."
			DomesticFactionsType.adjust_bloc(state, pf, "nobility", 10.0)
			DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", -7.5)
			DomesticFactionsType.adjust_bloc(state, pf, "admiralty", -2.5)
			return "Delivered pouch unopened under Crown Eyes-Only (+10% Crown, -5% Reformers)."
		if act == 2:
			if cid == "public_expose":
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 15.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 5.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 9.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", -3.0)
				_set_flag(ev, "public_expose", true)
				return "Leaked shadow-lobbying dossier to Parliament (+10% Reformers, -6% Old Guard)."
			if cid == "quiet_purge":
				_spend_or_grant(state, pf, emp, -50.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 8.0)
				_set_flag(ev, "quiet_purge", true)
				return "Quietly purged compromised brokers (-50 Cr, +8% Crown)."
			_spend_or_grant(state, pf, emp, 95.0)
			_adj_neutral(state, pf, -5)
			return "Confiscated shadow escrow funds (+95 Cr, -5 Neutral Relations)."
		if cid == "subversion_relic":
			_add_relic(state, {"id": "counter_subversion_charter", "name": "Counter-Subversion Charter", "desc": "+10% Econ, +8% Research", "econ_mult": 1.10, "research_mult": 1.08})
			return "Unlocked Empire Relic: Counter-Subversion Charter (+10% Econ, +8% Research)."
		if cid == "liquidate_escrow":
			_spend_or_grant(state, pf, emp, 155.0, 45.0)
			_adj_neutral(state, pf, -6)
			return "Liquidated shadow accounts into war chest (+155 Cr, +45 Spares, -6 Neutral)."
		DomesticFactionsType.adjust_bloc(state, pf, "nobility", 10.0)
		DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", -12.0)
		DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 4.0)
		return "Sealed the shadow archive for domestic stability (+10% Crown, +8% Old Guard)."

	# 8. AFTERMATH OF THE SALVO STORM
	if arc_id == "podnought_trials":
		if act == 1:
			if cid == "live_trials":
				_spend_or_grant(state, pf, emp, -55.0, 0.0, -40.0)
				_set_flag(ev, "live_trials", true)
				return "Funded live-fire salvo harmonization trials (-55 Cr, -40 Missiles)."
			if cid == "tank_sim":
				_spend_or_grant(state, pf, emp, -25.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 9.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 3.0)
				return "Modeled salvo resonance in BuShips tank (-25 Cr, +6% Reformers)."
			_spend_or_grant(state, pf, emp, 0.0, 0.0, 40.0)
			DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 8.0)
			return "Issued immediate standing salvo orders (+8% Navy, +40 Missiles)."
		if act == 2:
			if cid == "fc_patch":
				_spend_or_grant(state, pf, emp, -30.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 15.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 5.0)
				_set_flag(ev, "fc_patch", true)
				return "Pushed fleetwide fire-control harmonization patch (-30 Cr, +10% Reformers)."
			if cid == "works_retrofit":
				_spend_or_grant(state, pf, emp, 0.0, -50.0, 90.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", -9.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 3.0)
				return "Retrofitted orbital ordnance works (-50 Spares, +90 Missiles, +6% Old Guard)."
			_spend_or_grant(state, pf, emp, -45.0)
			DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
			DomesticFactionsType.adjust_bloc(state, pf, "nobility", 6.0)
			return "Funded balanced bureau pilot (-45 Cr, +6% Navy, +6% Crown)."
		if cid == "salvo_relic":
			_add_relic(state, {"id": "salvo_storm_doctrine", "name": "Salvo-Storm Fire-Control Doctrine", "desc": "+15% Missiles, +6% Fleet Combat", "msl_mult": 1.15, "combat_mult": 1.06})
			return "Unlocked Empire Relic: Salvo-Storm Fire-Control Doctrine (+15% Missiles, +6% Combat)."
		if cid == "proving_ground":
			_add_sys_mod(state, sys_id, {"id": "ordnance_proving_ground", "name": "Harmonized Ordnance Proving Ground", "desc": "Dedicated salvo-testing range.", "msl_mult": 1.22, "yard_mult": 1.15})
			return "Dedicated permanent Ordnance Proving Ground (+22% Missiles, +15% Yards)."
		_spend_or_grant(state, pf, emp, 105.0)
		_adj_neutral(state, pf, 8)
		DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
		return "Licensed tactical manual to allied navies (+105 Cr, +8 Neutral, +6% Navy)."

	# 9. GRAYSON TECHNICAL ACCORD
	if arc_id == "grayson_covenant":
		if act == 1:
			if cid == "full_accord":
				_spend_or_grant(state, pf, emp, -55.0, -30.0)
				_adj_neutral(state, pf, 10)
				_set_flag(ev, "full_accord", true)
				return "Signed full technical exchange accord (-55 Cr, -30 Spares, +10 Neutral)."
			if cid == "limited_license":
				_spend_or_grant(state, pf, emp, -30.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 6.0)
				return "Licensed hull-materials specs (-30 Cr, +6% Merchant)."
			_spend_or_grant(state, pf, emp, 0.0, 40.0)
			DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", -15.0)
			DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 5.0)
			_adj_neutral(state, pf, -6)
			return "Declined foreign technical dependence (+40 Spares, +10% Old Guard, -6 Neutral)."
		if act == 2:
			if cid == "joint_teams":
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 15.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 5.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 9.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", -3.0)
				_set_flag(ev, "joint_teams", true)
				return "Backed joint engineering teams (+10% Reformers, -6% Old Guard)."
			if cid == "guild_contracts":
				_spend_or_grant(state, pf, emp, -50.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 10.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", -9.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 3.0)
				return "Guaranteed domestic guild subcontracts (-50 Cr, +10% Merchant, +6% Old Guard)."
			_spend_or_grant(state, pf, emp, 0.0, 45.0)
			DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", -9.0)
			DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 3.0)
			return "Restricted accord to auxiliary yards (+45 Spares, +6% Old Guard)."
		if cid == "accord_relic":
			_add_relic(state, {"id": "compensator_metallurgy", "name": "Compensator Metallurgy Accord", "desc": "+12% Spares, +10% Research", "spares_mult": 1.12, "research_mult": 1.10})
			return "Unlocked Empire Relic: Compensator Metallurgy Accord (+12% Spares, +10% Research)."
		if cid == "joint_slipways":
			_add_sys_mod(state, sys_id, {"id": "joint_alliance_slipways", "name": "Joint Alliance Slipways", "desc": "Allied compensator-calibrated yards.", "yard_mult": 1.20, "econ_mult": 1.12})
			return "Commissioned permanent Joint Alliance Slipways (+20% Yards, +12% Econ)."
		_spend_or_grant(state, pf, emp, 90.0)
		DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", -15.0)
		DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 5.0)
		DomesticFactionsType.adjust_bloc(state, pf, "merchants", 10.0)
		return "Passed Domestic Shipbuilding Protection Act (+90 Cr, +10% Old Guard, +10% Merchant)."

	# 10. SILESIAN CARTEL RECKONING
	if arc_id == "silesian_syndicate_audit":
		if act == 1:
			if cid == "audit_books":
				_spend_or_grant(state, pf, emp, -30.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 6.0)
				_set_flag(ev, "books_audited", true)
				return "Audited syndicate ledgers prior to talks (-30 Cr, +6% Crown)."
			if cid == "take_subsidy":
				_spend_or_grant(state, pf, emp, 110.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 8.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", -8.0)
				return "Accepted syndicate patrol subsidy (+110 Cr, +8% Merchant, -8% Navy)."
			DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 10.0)
			DomesticFactionsType.adjust_bloc(state, pf, "merchants", -6.0)
			return "Rejected cartel customs immunity (+10% Navy, -6% Merchant)."
		if act == 2:
			if cid == "bonded_charter":
				_spend_or_grant(state, pf, emp, -35.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 8.0)
				_set_flag(ev, "bonded_charter", true)
				return "Negotiated regulated bonded trade charter (-35 Cr, +8% Merchant)."
			if cid == "prosecute_factors":
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 10.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", -8.0)
				return "Prosecuted corrupt factors publicly (+10% Navy, +6% Crown, -8% Merchant)."
			_spend_or_grant(state, pf, emp, 0.0, 45.0, 80.0)
			DomesticFactionsType.adjust_bloc(state, pf, "merchants", -6.0)
			return "Confiscated contraband cargoes (+80 Missiles, +45 Spares, -6% Merchant)."
		if cid == "freeport_mod":
			_add_sys_mod(state, sys_id, {"id": "regulated_freeport", "name": "Regulated Free-Port Exchange", "desc": "Audited high-volume trade clearinghouse.", "econ_mult": 1.22, "spares_mult": 1.12})
			return "Chartered permanent Regulated Free-Port Exchange (+22% Econ, +12% Spares)."
		if cid == "prize_relic":
			_add_relic(state, {"id": "convoy_prize_charter", "name": "Admiralty Convoy Prize Charter", "desc": "+12% Econ, +8% Missiles", "econ_mult": 1.12, "msl_mult": 1.08})
			return "Unlocked Empire Relic: Admiralty Convoy Prize Charter (+12% Econ, +8% Missiles)."
		_spend_or_grant(state, pf, emp, 75.0)
		DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 12.0)
		DomesticFactionsType.adjust_bloc(state, pf, "merchants", -8.0)
		return "Imposed direct Naval Customs administration (+75 Cr, +12% Navy, -8% Merchant)."

	# 11. JEUNE ÉCOLE WHITE PAPER
	if arc_id == "admiralty_white_paper":
		if act == 1:
			if cid == "back_jeune":
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 18.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 15.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", -5.0)
				_set_flag(ev, "backed_jeune", true)
				return "Endorsed the Jeune École White Paper (+12% Reformers, -10% Old Guard)."
			if cid == "back_wall":
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", -18.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", -15.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", -5.0)
				_set_flag(ev, "backed_wall", true)
				return "Defended the traditional Wall of Battle (+12% Old Guard, -10% Reformers)."
			_spend_or_grant(state, pf, emp, -45.0)
			DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
			DomesticFactionsType.adjust_bloc(state, pf, "nobility", 6.0)
			return "Commissioned live fleet wargames (-45 Cr, +6% Navy, +6% Crown)."
		if act == 2:
			if cid == "reformer_testimony":
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 15.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 5.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 9.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", -3.0)
				_set_flag(ev, "reformer_testimony", true)
				return "Allowed Reformer theorists to testify live (+10% Reformers, -6% Old Guard)."
			if cid == "unified_plan":
				_spend_or_grant(state, pf, emp, -40.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 10.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				return "Presented unified procurement plan (-40 Cr, +10% Crown, +6% Navy)."
			DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", -15.0)
			DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 5.0)
			DomesticFactionsType.adjust_bloc(state, pf, "nobility", -6.0)
			return "Enforced strict Admiralty gag order (+10% Old Guard, -6% Crown)."
		if cid == "jeune_relic":
			_add_relic(state, {"id": "jeune_ecole_doctrine", "name": "Jeune École Pod & LAC Doctrine", "desc": "+15% Missiles, +10% Research", "msl_mult": 1.15, "research_mult": 1.10})
			return "Unlocked Empire Relic: Jeune École Pod & LAC Doctrine (+15% Missiles, +10% Research)."
		if cid == "wall_relic":
			_add_relic(state, {"id": "wall_of_battle_std", "name": "Wall of Battle Gunnery Standard", "desc": "+10% Spares, +8% Fleet Combat", "spares_mult": 1.10, "combat_mult": 1.08})
			return "Unlocked Empire Relic: Wall of Battle Gunnery Standard (+10% Spares, +8% Combat)."
		_spend_or_grant(state, pf, emp, 75.0, 45.0)
		DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 8.0)
		DomesticFactionsType.adjust_bloc(state, pf, "nobility", 8.0)
		return "Passed Balanced Combined-Arms Naval Act (+75 Cr, +45 Spares, +8% Navy, +8% Crown)."

	# 12. FIELD OF DISHONOR — OFFICERS' DUEL
	if arc_id == "field_of_dishonor":
		var a_name: String = str(ctx.get("a_name", "Officer A"))
		var b_name: String = str(ctx.get("b_name", "Officer B"))
		if act == 1:
			if cid == "back_a":
				_set_flag(ev, "backed_a", true)
				return "Publicly backed %s ahead of the duel." % a_name
			if cid == "back_b":
				_set_flag(ev, "backed_b", true)
				return "Publicly backed %s ahead of the duel." % b_name
			_set_flag(ev, "backed_none", true)
			return "Enforced strict Admiralty neutrality — neither officer backed."
		if act == 2:
			if cid == "private_grounds":
				_spend_or_grant(state, pf, emp, -25.0)
				_set_flag(ev, "private_grounds", true)
				return "Provided Admiralty seconds and private grounds (-25 Cr)."
			if cid == "public_duel":
				_set_flag(ev, "public_duel", true)
				return "Sanctioned strict public Code Duello — high political stakes."
			DomesticFactionsType.adjust_bloc(state, pf, "nobility", 4.0)
			_set_flag(ev, "mediation_tried", true)
			return "Last-minute chaplain mediation declined; both principals insist on dawn (+4% Crown)."
		# Act III: Resolve the Duel
		var a_win_chance: float = 0.50
		if _has_flag(ev, "private_grounds"):
			if _has_flag(ev, "backed_a"):
				a_win_chance = 0.60
			elif _has_flag(ev, "backed_b"):
				a_win_chance = 0.40
		var a_won: bool = state.rng.randf() < a_win_chance
		var w_prefix: String = "a_" if a_won else "b_"
		var l_prefix: String = "b_" if a_won else "a_"
		var w_name: String = str(ctx.get(w_prefix + "name", "Survivor"))
		var l_name: String = str(ctx.get(l_prefix + "name", "Fallen Officer"))
		_kill_duel_officer(
			state, pf,
			str(ctx.get(l_prefix + "id", "")),
			str(ctx.get(l_prefix + "role", "CO")),
			str(ctx.get(l_prefix + "fleet_id", "")),
			str(ctx.get(l_prefix + "ship_uid", "")),
			"Killed in a duel of honor by %s." % w_name
		)
		_reward_duel_survivor(
			state, pf,
			str(ctx.get(w_prefix + "id", "")),
			str(ctx.get(w_prefix + "role", "CO")),
			str(ctx.get(w_prefix + "fleet_id", "")),
			str(ctx.get(w_prefix + "ship_uid", "")),
			"Survived Duel of Honor against %s." % l_name
		)
		var player_backed_a: bool = _has_flag(ev, "backed_a")
		var player_backed_b: bool = _has_flag(ev, "backed_b")
		if not player_backed_a and not player_backed_b:
			return "%s fell at dawn to %s (+40 XP). Having abstained, the Admiralty gained no political benefit." % [l_name, w_name]
		var backed_won: bool = (player_backed_a and a_won) or (player_backed_b and not a_won)
		var target_bloc: String = str(ctx.get(("a_" if player_backed_a else "b_") + "bloc", "admiralty"))
		var high_stakes: bool = _has_flag(ev, "public_duel")
		var softened: bool = _has_flag(ev, "mediation_tried") or _has_flag(ev, "private_grounds")
		if backed_won:
			var gain_b: float = 18.0 if high_stakes else 14.0
			DomesticFactionsType.adjust_bloc(state, pf, target_bloc, gain_b)
			DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
			_spend_or_grant(state, pf, emp, 50.0)
			return "%s prevailed; %s fell at dawn! Your backing paid off (+%.0f%% %s, +6%% Navy, +50 Cr)." % [w_name, l_name, gain_b, target_bloc.capitalize()]
		var loss_b: float = (16.0 if high_stakes else 12.0) * (0.75 if softened else 1.0)
		DomesticFactionsType.adjust_bloc(state, pf, target_bloc, -loss_b)
		DomesticFactionsType.adjust_bloc(state, pf, "nobility", -6.0)
		return "Tragedy at dawn: your backed officer %s fell to %s! Political backlash (-%.0f%% %s, -6%% Crown)." % [l_name, w_name, loss_b, target_bloc.capitalize()]

	return "Decision recorded."
