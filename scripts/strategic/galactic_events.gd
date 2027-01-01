extends RefCounted

# Build 152: The Admiralty Chronicle — Slice D: Grounded 3-Act Galactic Events.
# Rare, multi-act Honorverse narrative arcs (max 1 active at a time, ~1 every 240–320d,
# first eligible around day 120). Each arc unfolds across Act I -> Act II -> Act III
# with concrete strategic, logistics, and Domestic Bloc loyalty/lean consequences,
# and records its ending in the permanent Admiralty Service Chronicle.

const SpotlightChronicleType = preload("res://scripts/strategic/spotlight_chronicle.gd")
const DomesticFactionsType = preload("res://scripts/strategic/domestic_factions.gd")
const DiplomacySystemType = preload("res://scripts/strategic/diplomacy_system.gd")
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const SolarianCrisisType = preload("res://scripts/strategic/solarian_crisis.gd")
const NarrativeChainsType = preload("res://scripts/strategic/narrative_chains.gd")
const FactionVoiceType = preload("res://scripts/strategic/faction_voice.gd")
const BuResType = preload("res://scripts/strategic/bures_system.gd")

const FIRST_ELIGIBLE_DAY := 120.0
const COOLDOWN_MIN_DAYS := 240.0
const COOLDOWN_MAX_DAYS := 320.0
const ANOMALY_COOLDOWN_DAYS := 95.0
const LEVIATHAN_COOLDOWN_DAYS := 110.0
const ACT_GAP_MIN_DAYS := 55.0
const ACT_GAP_MAX_DAYS := 85.0
const ACT_RESPONSE_WINDOW_DAYS := 120.0

const CAT_CRISIS := "crisis"
const CAT_ANOMALY := "anomaly"
const CAT_LEVIATHAN := "leviathan"
const CAT_DUEL := "duel"

# Build 379: Populated from NarrativeChainsType (4 Anomalies, 4 Leviathans, 1 Once-Per-Campaign Duel).
const ANOMALY_ARC_DEFS: Array = NarrativeChainsType.ANOMALY_ARC_DEFS
const LEVIATHAN_ARC_DEFS: Array = NarrativeChainsType.LEVIATHAN_ARC_DEFS
const DUEL_ARC_DEFS: Array = [NarrativeChainsType.DUEL_ARC_DEF]

const ARC_DEFS := [
	{
		"arc_id": "torch_liberation",
		"title": "The Torch Slave-World Uprising",
		"short_title": "Torch Uprising",
		"preferred_systems": ["torch", "erewhon", "silesia", "sidmore"],
	},
	{
		"arc_id": "refugee_crisis",
		"title": "Frontier Refugee Armada",
		"short_title": "Refugee Armada",
		"preferred_systems": ["trevors_star", "basilisk", "marsh", "hancock"],
	},
	{
		"arc_id": "solarian_intervention",
		"title": "Solarian League 'Fact-Finding' Commission",
		"short_title": "Solarian Envoys",
		"preferred_systems": ["manticore", "lynx", "silesia", "new_berlin"],
	},
	{
		"arc_id": "junction_disruption",
		"title": "Wormhole Junction Gravity Anomaly",
		"short_title": "Junction Anomaly",
		"preferred_systems": ["manticore", "trevors_star", "lynx", "gregor"],
	},
	{
		"arc_id": "junction_toll_standoff",
		"title": "The Junction Transit Toll Standoff",
		"short_title": "Junction Toll Standoff",
		"preferred_systems": ["manticore", "trevors_star", "lynx", "gregor"],
	},
	{
		"arc_id": "silesian_secession_flashpoint",
		"title": "Silesian Frontier Secession Flashpoint",
		"short_title": "Silesian Secession",
		"preferred_systems": ["silesia", "sidmore", "erewhon", "basilisk"],
	},
	{
		"arc_id": "ghost_rider_breakthrough",
		"title": "The Ghost Rider Recon Breakthrough",
		"short_title": "Ghost Rider Recon",
		"preferred_systems": ["manticore", "hancock", "trevors_star", "new_berlin"],
	},
	{
		"arc_id": "talbott_annexation_crisis",
		"title": "Talbott Cluster Annexation Crisis",
		"short_title": "Talbott Crisis",
		"preferred_systems": ["lynx", "talbott", "manticore", "new_berlin"],
	},
	{
		"arc_id": "grand_alliance_summit",
		"title": "1919/1921 PD Grand Alliance Summit",
		"short_title": "Grand Alliance",
		"preferred_systems": ["manticore", "new_berlin", "haven", "trevors_star"],
	},
]


static func _slot_event(ch: Dictionary, slot_key: String) -> Dictionary:
	var ev_v = ch.get(slot_key, {})
	if typeof(ev_v) != TYPE_DICTIONARY:
		return {}
	var ev: Dictionary = ev_v
	if ev.is_empty() or str(ev.get("id", "")) == "":
		return {}
	return ev


static func _active_slot_key(state) -> String:
	if state == null:
		return ""
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var main_ev: Dictionary = _slot_event(ch, "galactic_event")
	var side_ev: Dictionary = _slot_event(ch, "side_event")
	if not main_ev.is_empty() and bool(main_ev.get("awaiting_choice", false)):
		return "galactic_event"
	if not side_ev.is_empty() and bool(side_ev.get("awaiting_choice", false)):
		return "side_event"
	if not main_ev.is_empty():
		return "galactic_event"
	if not side_ev.is_empty():
		return "side_event"
	return ""


static func active_event(state) -> Dictionary:
	if state == null:
		return {}
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var sk: String = _active_slot_key(state)
	if sk == "":
		return {}
	return _slot_event(ch, sk)


static func has_pending_decision(state) -> bool:
	var ev: Dictionary = active_event(state)
	return (not ev.is_empty()) and bool(ev.get("awaiting_choice", false))


static func _tick_slot(state, ch: Dictionary, slot_key: String, dt_days: float) -> void:
	var ev: Dictionary = _slot_event(ch, slot_key)
	if ev.is_empty():
		return
	if bool(ev.get("awaiting_choice", false)):
		var rem: float = float(ev.get("days_left", ACT_RESPONSE_WINDOW_DAYS)) - dt_days
		ev["days_left"] = rem
		if rem <= 0.0:
			var brief: Dictionary = get_act_brief(ev)
			var ch_list: Array = brief.get("choices", [])
			var fallback_id: String = "cautious"
			if not ch_list.is_empty():
				var last_c: Dictionary = ch_list[ch_list.size() - 1]
				fallback_id = str(last_c.get("id", "cautious"))
			_choose_option_in_slot(state, slot_key, fallback_id, true)
			return
		ch[slot_key] = ev
		return
	if float(state.day_float) >= float(ev.get("next_act_day", 0.0)):
		ev["awaiting_choice"] = true
		ev["days_left"] = ACT_RESPONSE_WINDOW_DAYS
		ch[slot_key] = ev
		var act_num: int = int(ev.get("act", 2))
		var roman: String = _act_roman(act_num)
		state.add_log("GALACTIC EVENT (%s): %s escalates near %s — Admiralty decision required." % [
			roman, str(ev.get("title", "Crisis")), str(ev.get("system_name", "the Frontier"))], "politics")


static func step_days(state, dt_days: float) -> void:
	if state == null or dt_days <= 0.0:
		return
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	_tick_slot(state, ch, "galactic_event", dt_days)
	_tick_slot(state, ch, "side_event", dt_days)
	if not _slot_event(ch, "galactic_event").is_empty():
		return

	# No active event: check once-per-campaign Field of Dishonor duel first, then calendar arc timer
	if float(state.day_float) >= NarrativeChainsType.DUEL_MIN_DAY:
		var trig_d: Array = ch.get("triggered_event_arcs", [])
		if not trig_d.has("field_of_dishonor") and state.rng.randf() < (0.012 * dt_days):
			if trigger_officers_duel(state):
				return
	var next_day: float = float(ch.get("next_galactic_event_day", FIRST_ELIGIBLE_DAY))
	if float(state.day_float) >= next_day:
		_spawn_arc(state, ch)


static func trigger_officers_duel(state) -> bool:
	if state == null or not active_event(state).is_empty():
		return false
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var trig: Array = ch.get("triggered_event_arcs", [])
	if trig.has("field_of_dishonor"):
		return false
	var duel_ctx: Dictionary = NarrativeChainsType.build_duel_context(state)
	if duel_ctx.is_empty():
		return false
	var cap_sid: String = BuPersType.capital_of(state, str(state.player_faction))
	return spawn_specific_arc(state, NarrativeChainsType.DUEL_ARC_DEF, cap_sid, duel_ctx)


static func _act_roman(act: int) -> String:
	if act == 1:
		return "ACT I"
	if act == 2:
		return "ACT II"
	return "ACT III"


static func _pick_arc_def(state, ch: Dictionary) -> Dictionary:
	var hist: Array = ch.get("galactic_history", [])
	var done_ids: Array = []
	for h_item in hist:
		if typeof(h_item) == TYPE_DICTIONARY:
			done_ids.append(str((h_item as Dictionary).get("arc_id", "")))
	var late_war_ready: bool = float(state.day_float) >= 180.0 or SolarianCrisisType.get_pressure(state) >= 25.0
	var all_strat: Array = []
	for a0 in ARC_DEFS:
		all_strat.append(a0)
	for a1 in NarrativeChainsType.STRATEGIC_ARC_DEFS:
		all_strat.append(a1)
	var fresh: Array = []
	for a_item in all_strat:
		var ad: Dictionary = a_item
		var aid: String = str(ad["arc_id"])
		if (aid == "talbott_annexation_crisis" or aid == "grand_alliance_summit") and not late_war_ready:
			continue
		if not done_ids.has(aid):
			fresh.append(ad)
	var pool: Array = fresh if not fresh.is_empty() else all_strat
	var idx: int = int(state.rng.randi_range(0, pool.size() - 1))
	return pool[idx] as Dictionary


static func _pick_focal_system(state, preferred: Array) -> String:
	for sid_v in preferred:
		var sid: String = str(sid_v)
		if state.systems.has(sid):
			return sid
	var keys: Array = state.systems.keys()
	if keys.is_empty():
		return ""
	var idx: int = int(state.rng.randi_range(0, keys.size() - 1))
	return str(keys[idx])


static func category_meta(category: String) -> Dictionary:
	match category:
		CAT_ANOMALY:
			return {"label": "SYSTEM ANOMALY", "color": Color(0.45, 0.92, 1.0)}
		CAT_LEVIATHAN:
			return {"label": "AFTER-ACTION", "color": Color(1.0, 0.56, 0.42)}
		CAT_DUEL:
			return {"label": "FIELD OF HONOR", "color": Color(0.95, 0.72, 1.0)}
		_:
			return {"label": "GALACTIC CRISIS", "color": Color(1.0, 0.85, 0.42)}


static func event_art_path(arc_id: String, act: int = 1) -> String:
	if arc_id == "":
		return ""
	var staged := "res://assets/events/%s_act%d.webp" % [arc_id, clampi(act, 1, 3)]
	if ResourceLoader.exists(staged):
		return staged
	var shared := "res://assets/events/%s.webp" % arc_id
	if ResourceLoader.exists(shared):
		return shared
	return ""


static func set_flag(ev: Dictionary, flag_key: String, val: Variant = true) -> void:
	if flag_key == "":
		return
	if not ev.has("chain_flags") or typeof(ev["chain_flags"]) != TYPE_DICTIONARY:
		ev["chain_flags"] = {}
	(ev["chain_flags"] as Dictionary)[flag_key] = val


static func has_flag(ev: Dictionary, flag_key: String) -> bool:
	if flag_key == "" or typeof(ev.get("chain_flags", null)) != TYPE_DICTIONARY:
		return false
	var fl: Dictionary = ev["chain_flags"]
	if not fl.has(flag_key):
		return false
	var v: Variant = fl[flag_key]
	if typeof(v) == TYPE_BOOL:
		return bool(v)
	return v != null and str(v) != ""


static func get_flag(ev: Dictionary, flag_key: String, default_val: Variant = null) -> Variant:
	if flag_key == "" or typeof(ev.get("chain_flags", null)) != TYPE_DICTIONARY:
		return default_val
	return (ev["chain_flags"] as Dictionary).get(flag_key, default_val)


static func apply_system_modifier(state, sys_id: String, mod: Dictionary) -> bool:
	if state == null or sys_id == "" or not state.systems.has(sys_id):
		return false
	var sys: Dictionary = state.systems[sys_id]
	if typeof(sys.get("modifiers", null)) != TYPE_ARRAY:
		sys["modifiers"] = []
	var mods: Array = sys["modifiers"]
	var mid: String = str(mod.get("id", "")).strip_edges()
	if mid == "":
		mid = "mod_%d" % (mods.size() + 1)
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
	var sum_s: String = format_modifier_summary(entry)
	state.add_log("PERMANENT SYSTEM MODIFIER (%s): %s%s" % [
		str(sys.get("name", sys_id)), str(entry["name"]), (" (%s)" % sum_s) if sum_s != "" else ""], "politics")
	return true


static func get_system_modifiers(state, sys_id: String) -> Array:
	if state == null or not state.systems.has(sys_id):
		return []
	var sys: Dictionary = state.systems[sys_id]
	var m_v = sys.get("modifiers", [])
	return m_v as Array if typeof(m_v) == TYPE_ARRAY else []


static func grant_empire_relic(state, relic: Dictionary) -> bool:
	if state == null:
		return false
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var relics: Array = ch.get("empire_relics", [])
	var rid: String = str(relic.get("id", "")).strip_edges()
	if rid == "":
		rid = "relic_%d" % (relics.size() + 1)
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
	var sum_s: String = format_modifier_summary(entry)
	state.add_log("EMPIRE RELIC UNLOCKED: %s%s" % [
		str(entry["name"]), (" (%s)" % sum_s) if sum_s != "" else ""], "politics")
	return true


static func get_empire_relics(state) -> Array:
	if state == null:
		return []
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var r_v = ch.get("empire_relics", [])
	return r_v as Array if typeof(r_v) == TYPE_ARRAY else []


static func format_modifier_summary(mod: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	var econ_m: float = float(mod.get("econ_mult", 1.0))
	if absf(econ_m - 1.0) >= 0.005:
		parts.append("%+d%% Econ" % roundi((econ_m - 1.0) * 100.0))
	var msl_m: float = float(mod.get("msl_mult", 1.0))
	if absf(msl_m - 1.0) >= 0.005:
		parts.append("%+d%% Missiles" % roundi((msl_m - 1.0) * 100.0))
	var spr_m: float = float(mod.get("spares_mult", 1.0))
	if absf(spr_m - 1.0) >= 0.005:
		parts.append("%+d%% Spares" % roundi((spr_m - 1.0) * 100.0))
	var yd_m: float = float(mod.get("yard_mult", 1.0))
	if absf(yd_m - 1.0) >= 0.005:
		parts.append("%+d%% Yards" % roundi((yd_m - 1.0) * 100.0))
	var rd_m: float = float(mod.get("research_mult", 1.0))
	if absf(rd_m - 1.0) >= 0.005:
		parts.append("%+d%% Research" % roundi((rd_m - 1.0) * 100.0))
	var rd_b: float = float(mod.get("research_bonus", 0.0))
	if absf(rd_b) >= 0.05:
		parts.append("%+.1f RP/mo" % rd_b)
	var sen_b: float = float(mod.get("sensor_bonus", 0.0))
	if absf(sen_b) >= 0.01:
		parts.append("%+d%% Sensors" % roundi(sen_b * 100.0))
	var cmb_m: float = float(mod.get("combat_mult", 1.0))
	if absf(cmb_m - 1.0) >= 0.005:
		parts.append("%+d%% Fleet Combat" % roundi((cmb_m - 1.0) * 100.0))
	return ", ".join(parts)


static func spawn_specific_arc(state, arc_def: Dictionary, sys_id: String, extra_ctx: Dictionary = {}) -> bool:
	if state == null or arc_def.is_empty():
		return false
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var cat_chk: String = str(arc_def.get("category", CAT_CRISIS))
	var target_slot: String = "galactic_event"
	if not _slot_event(ch, "galactic_event").is_empty():
		if (cat_chk == CAT_ANOMALY or cat_chk == CAT_LEVIATHAN) and _slot_event(ch, "side_event").is_empty():
			target_slot = "side_event"
		else:
			return false
	var resolved_sid: String = sys_id
	if resolved_sid == "" or not state.systems.has(resolved_sid):
		resolved_sid = _pick_focal_system(state, arc_def.get("preferred_systems", []) as Array)
	if resolved_sid == "":
		return false
	var sys: Dictionary = state.systems[resolved_sid]
	var sys_name: String = str(sys.get("name", resolved_sid))
	var eid: int = int(ch.get("next_galactic_event_id", 1))
	ch["next_galactic_event_id"] = eid + 1
	var cat: String = str(arc_def.get("category", CAT_CRISIS))
	var aid: String = str(arc_def.get("arc_id", ""))
	var trig: Array = ch.get("triggered_event_arcs", [])
	if aid != "" and not trig.has(aid):
		trig.append(aid)
		ch["triggered_event_arcs"] = trig
	var ev: Dictionary = {
		"id": "ge_%d" % eid,
		"arc_id": aid,
		"category": cat,
		"player_faction": str(state.player_faction),
		"title": str(arc_def.get("title", "Galactic Event")),
		"short_title": str(arc_def.get("short_title", "Event")),
		"system_id": resolved_sid,
		"system_name": sys_name,
		"act": 1,
		"awaiting_choice": true,
		"days_left": ACT_RESPONSE_WINDOW_DAYS,
		"next_act_day": 0.0,
		"act1_choice": "",
		"act2_choice": "",
		"chain_flags": {},
		"context": extra_ctx.duplicate(true),
		"summary_log": [],
	}
	ch[target_slot] = ev
	var cmeta: Dictionary = category_meta(cat)
	state.add_log("%s (ACT I): %s breaks near %s — open the briefing on the Star Map." % [
		str(cmeta["label"]), str(ev["title"]), sys_name], "politics")
	return true


static func on_system_entered(state, flt: Dictionary, sys_id: String) -> bool:
	if state == null or sys_id == "" or not state.systems.has(sys_id):
		return false
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var sys: Dictionary = state.systems[sys_id]
	var owner_s: String = str(sys.get("owner", ""))
	# Only unclaimed/neutral frontier systems trigger first-survey anomalies
	if owner_s != "" and owner_s != "neutral":
		return false
	var surveyed: Dictionary = ch.get("surveyed_anomaly_systems", {})
	if bool(surveyed.get(sys_id, false)):
		return false
	if (not _slot_event(ch, "galactic_event").is_empty() and not _slot_event(ch, "side_event").is_empty()) or ANOMALY_ARC_DEFS.is_empty():
		return false
	var cds: Dictionary = ch.get("event_cooldowns", {})
	if float(state.day_float) < float(cds.get(CAT_ANOMALY, 0.0)):
		return false
	surveyed[sys_id] = true
	ch["surveyed_anomaly_systems"] = surveyed
	var trig: Array = ch.get("triggered_event_arcs", [])
	var candidates: Array = []
	for a_item in ANOMALY_ARC_DEFS:
		var ad: Dictionary = a_item
		var aid: String = str(ad.get("arc_id", ""))
		if trig.has(aid):
			continue
		var pref: Array = ad.get("preferred_systems", []) as Array
		if pref.is_empty() or pref.has(sys_id):
			candidates.append(ad)
	if candidates.is_empty():
		return false
	var pick_idx: int = int(state.rng.randi_range(0, candidates.size() - 1))
	var picked: Dictionary = candidates[pick_idx] as Dictionary
	var ok: bool = spawn_specific_arc(state, picked, sys_id, {"fleet_id": str(flt.get("id", "")), "fleet_name": str(flt.get("name", "Task Force"))})
	if ok:
		cds[CAT_ANOMALY] = float(state.day_float) + ANOMALY_COOLDOWN_DAYS
		ch["event_cooldowns"] = cds
	return ok


static func on_battle_resolved(state, sys_id: String, hostile_faction: String, won: bool, battle_meta: Dictionary = {}) -> bool:
	if state == null or not won:
		return false
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	if (not _slot_event(ch, "galactic_event").is_empty() and not _slot_event(ch, "side_event").is_empty()) or LEVIATHAN_ARC_DEFS.is_empty():
		return false
	var cds: Dictionary = ch.get("event_cooldowns", {})
	if float(state.day_float) < float(cds.get(CAT_LEVIATHAN, 0.0)):
		return false
	var trig: Array = ch.get("triggered_event_arcs", [])
	var enc_kind: String = str(battle_meta.get("encounter_kind", "fleet"))
	var h_lost: int = int(battle_meta.get("h_lost", 0))
	var candidates: Array = []
	for a_item in LEVIATHAN_ARC_DEFS:
		var ad: Dictionary = a_item
		var aid: String = str(ad.get("arc_id", ""))
		if trig.has(aid):
			continue
		var req_facs: Array = ad.get("trigger_factions", []) as Array
		if not req_facs.is_empty() and not req_facs.has(hostile_faction):
			continue
		var req_kind: String = str(ad.get("trigger_encounter_kind", ""))
		if req_kind != "" and req_kind != enc_kind:
			continue
		var min_kills: int = int(ad.get("min_hostile_kills", 0))
		if h_lost < min_kills:
			continue
		candidates.append(ad)
	if candidates.is_empty():
		return false
	var pick_idx: int = int(state.rng.randi_range(0, candidates.size() - 1))
	var picked: Dictionary = candidates[pick_idx] as Dictionary
	var ctx: Dictionary = battle_meta.duplicate(true)
	ctx["hostile_faction"] = hostile_faction
	var ok: bool = spawn_specific_arc(state, picked, sys_id, ctx)
	if ok:
		cds[CAT_LEVIATHAN] = float(state.day_float) + LEVIATHAN_COOLDOWN_DAYS
		ch["event_cooldowns"] = cds
	return ok


static func parse_detail_chips(detail: String) -> Array:
	var out: Array = []
	var clean: String = detail.strip_edges()
	if clean == "":
		return out
	var normalized: String = clean.replace(" -> ", ", ").replace("->", ", ").replace(" · ", ", ").replace("; ", ", ")
	var raw_parts: PackedStringArray = normalized.split(",", false)
	for rp in raw_parts:
		var seg: String = str(rp).strip_edges()
		if seg == "":
			continue
		var low: String = seg.to_lower()
		var tone: String = "info"
		if low.begins_with("unlock") or low.begins_with("branch:") or low.begins_with("path:") or low.contains("sets flag"):
			tone = "branch"
		elif low.begins_with("costs ") or low.begins_with("cost ") or low.begins_with("spend ") or low.contains("cr upfront") or low.contains("pressure +"):
			tone = "warn"
		elif seg.begins_with("-") or low.contains(" - ") or low.contains("loses") or low.contains("penalty") or low.contains("friction") or low.contains("hostile") or low.contains("suspicion"):
			tone = "bad"
		elif seg.begins_with("+") or low.contains(" +") or low.begins_with("gain ") or low.contains("bonus") or low.contains("relic") or low.contains("permanent") or low.contains("pressure -"):
			tone = "good"
		out.append({"text": seg, "tone": tone})
	return out


static func _finalize_brief(ev: Dictionary, brief: Dictionary) -> Dictionary:
	if brief.is_empty():
		return brief
	var out: Dictionary = brief.duplicate(true)
	var arc_id: String = str(ev.get("arc_id", ""))
	var act_n: int = int(ev.get("act", 1))
	var cat: String = str(ev.get("category", out.get("category", CAT_CRISIS)))
	var pf: String = str(ev.get("player_faction", "manticore"))
	out["category"] = cat
	out["art_path"] = event_art_path(arc_id, act_n)
	if out.has("body"):
		out["body"] = FactionVoiceType.localize_prose(str(out["body"]), pf)
	if out.has("act_label"):
		out["act_label"] = FactionVoiceType.localize_prose(str(out["act_label"]), pf)
	var raw_choices: Array = out.get("choices", []) as Array
	var norm_choices: Array = []
	for c_item in raw_choices:
		if typeof(c_item) != TYPE_DICTIONARY:
			continue
		var cd: Dictionary = (c_item as Dictionary).duplicate(true)
		if cd.has("label"):
			cd["label"] = FactionVoiceType.localize_prose(str(cd["label"]), pf)
		if cd.has("detail"):
			cd["detail"] = FactionVoiceType.localize_prose(str(cd["detail"]), pf)
		if not cd.has("chips") or typeof(cd["chips"]) != TYPE_ARRAY or (cd["chips"] as Array).is_empty():
			cd["chips"] = parse_detail_chips(str(cd.get("detail", "")))
		if not cd.has("locked"):
			cd["locked"] = false
		norm_choices.append(cd)
	out["choices"] = norm_choices
	return out


static func _spawn_arc(state, ch: Dictionary) -> void:
	var ad: Dictionary = _pick_arc_def(state, ch)
	var sys_id: String = _pick_focal_system(state, ad.get("preferred_systems", []) as Array)
	if sys_id == "":
		ch["next_galactic_event_day"] = float(state.day_float) + 90.0
		return
	spawn_specific_arc(state, ad, sys_id)


static func get_act_brief(ev: Dictionary) -> Dictionary:
	return _finalize_brief(ev, _raw_act_brief(ev))


static func _raw_act_brief(ev: Dictionary) -> Dictionary:
	var arc_id: String = str(ev.get("arc_id", "torch_liberation"))
	if NarrativeChainsType.handles_arc(arc_id):
		return NarrativeChainsType.get_act_brief(ev)
	var act: int = int(ev.get("act", 1))
	var sys_n: String = str(ev.get("system_name", "the Frontier"))
	var c1: String = str(ev.get("act1_choice", ""))
	var c2: String = str(ev.get("act2_choice", ""))

	if arc_id == "torch_liberation":
		if act == 1:
			return {
				"act": 1,
				"act_label": "ACT I — SPARK ON THE CONGO LINE",
				"body": "Audubon Ballroom abolitionists and local rebels have seized a Manpower-linked transshipment world near %s, appealing to your Admiralty for emergency arms and naval recognition before Mesan-backed mercenaries counter-strike." % sys_n,
				"choices": [
					{"id": "open_back", "label": "Open Naval Recognition & Arms (-160 Cr, -40 Spr)", "detail": "+6% Public & Frontier · +10 Hawks · -3% Nobility · Strongest Act II position", "color": Color(0.45, 1.0, 0.68)},
					{"id": "covert_aid", "label": "Covert ONI Supply Drop (-90 Cr, -25 Spr)", "detail": "+3% Public & Frontier · +6 Reformers · Keeps diplomatic deniability", "color": Color(0.55, 0.92, 1.0)},
					{"id": "stay_clear", "label": "Strict Diplomatic Neutrality", "detail": "+3% Merchant Cartels · -4% Public & Frontier · +6 Doves", "color": Color(0.92, 0.80, 0.52)},
				],
			}
		elif act == 2:
			var lead_in: String = "Your open recognition has rallied abolitionist crews across %s, prompting a furious cartel-backed raider blockade." % sys_n if c1 == "open_back" else ("Covertly armed defenders at %s have stalled a mercenary task group, but their orbital depots are running dry." % sys_n if c1 == "covert_aid" else "Without major-power backing, the fledgling republic near %s faces imminent mercenary encirclement and a wave of distress calls." % sys_n)
			return {
				"act": 2,
				"act_label": "ACT II — MERCENARY COUNTER-STRIKE",
				"body": lead_in + " How does the Admiralty answer the blockade?",
				"choices": [
					{"id": "escort_corridor", "label": "Declare Anti-Slaver Picket Corridor (-120 Cr, -35 Msl)", "detail": "+5% Admiralty · +4% Public & Frontier · +8 Hawks · Breaks the blockade", "color": Color(0.45, 1.0, 0.68)},
					{"id": "sanctions", "label": "Freeze Cartel Clearinghouses (-60 Cr)", "detail": "+4% Public & Frontier · -4% Merchant Cartels · +8 Protectionist", "color": Color(0.55, 0.92, 1.0)},
					{"id": "monitor", "label": "Shadow with Recon Probes Only", "detail": "+3% Merchant Cartels · -3% Public & Frontier · Avoids escalation", "color": Color(0.92, 0.80, 0.52)},
				],
			}
		else:
			var end_in: String = "With the blockade shattered around %s, the Provisional Kingdom of Torch seeks a formal charter and long-term naval compact." % sys_n if c2 == "escort_corridor" else "After months of covert pressure around %s, the uprising has survived as a scrappy frontier sanctuary." % sys_n
			return {
				"act": 3,
				"act_label": "ACT III — A FREE KINGDOM'S CHARTER",
				"body": end_in + " Decide how this chapter enters the Admiralty Chronicle.",
				"choices": [
					{"id": "naval_compact", "label": "Sign Mutual Defense & Crew Exchange (+220 Cr, +95 Crew)", "detail": "+6% Public & Frontier · +4% Admiralty · Lasting abolitionist prestige", "color": Color(0.45, 1.0, 0.68)},
					{"id": "free_port", "label": "Charter Frontier Free-Trade Port (+320 Cr, +55 Spr)", "detail": "+6% Merchant Cartels · +10 Free Trade · Booms frontier commerce", "color": Color(0.55, 0.92, 1.0)},
				],
			}

	elif arc_id == "refugee_crisis":
		if act == 1:
			return {
				"act": 1,
				"act_label": "ACT I — GHOST CONVOY AT THE HYPER-LIMIT",
				"body": "Over forty battered civilian freighters carrying displaced spacers from border unrest have translated into %s with failing life-support and empty reaction mass tanks." % sys_n,
				"choices": [
					{"id": "full_relief", "label": "Mobilize BuLog Relief Convoys (-140 Cr, -45 Spr)", "detail": "+7% Public & Frontier · +65 Crew Pool · +8 Doves", "color": Color(0.45, 1.0, 0.68)},
					{"id": "vetted_entry", "label": "Screen Skilled Technicians Only (-60 Cr)", "detail": "+35 Crew Pool · +3% Admiralty · +6 Reformers", "color": Color(0.55, 0.92, 1.0)},
					{"id": "quarantine", "label": "Enforce Strict Perimeter Quarantine", "detail": "+4% Nobility · -5% Public & Frontier · +8 Conservative", "color": Color(0.92, 0.80, 0.52)},
				],
			}
		elif act == 2:
			var lead_in: String = "The relief camps around %s have drawn praise across the frontier, but yard unions and local magistrates warn that orbital housing is at capacity." % sys_n if c1 == "full_relief" else "Tensions are rising inside the holding orbits of %s as stranded families petition Parliament for permanent settlement." % sys_n
			return {
				"act": 2,
				"act_label": "ACT II — ORBITAL HOUSING STRAIN",
				"body": lead_in + " How do you resolve the bottleneck?",
				"choices": [
					{"id": "frontier_yards", "label": "Sponsor Frontier Yard Apprenticeships (-100 Cr)", "detail": "+70 Spares · +55 Crew Pool · +5% Merchant Cartels", "color": Color(0.45, 1.0, 0.68)},
					{"id": "naval_enlist", "label": "Fast-Track Naval Rating Enlistment (-50 Cr)", "detail": "+110 Crew Pool · +4% Admiralty · +6 Hawks", "color": Color(0.55, 0.92, 1.0)},
					{"id": "relocate", "label": "Charter Third-Party Transport Outward (-80 Cr)", "detail": "+4% Nobility · -3% Public & Frontier · Quietly clears orbit", "color": Color(0.92, 0.80, 0.52)},
				],
			}
		else:
			return {
				"act": 3,
				"act_label": "ACT III — NEW FRONTIER CITIZENS",
				"body": "The refugee armada's long journey at %s has reached its final settlement. Local leaders offer to dedicate a permanent civic tribute to the Fleet." % sys_n,
				"choices": [
					{"id": "civic_charter", "label": "Grant Frontier Settlement Charter (+180 Cr, +80 Crew)", "detail": "+6% Public & Frontier · +4% Merchant Cartels · Lasting goodwill", "color": Color(0.45, 1.0, 0.68)},
					{"id": "mercantile_levy", "label": "Integrate Hulls into Reserve Convoy Pool (+280 Cr, +65 Spr)", "detail": "+5% Admiralty · +5% Merchant Cartels · Bolsters logistics", "color": Color(0.55, 0.92, 1.0)},
				],
			}

	elif arc_id == "solarian_intervention":
		if act == 1:
			return {
				"act": 1,
				"act_label": "ACT I — OFS CRUISER DELEGATION",
				"body": "A Solarian League Office of Frontier Security 'Fact-Finding' Commission has arrived off %s aboard a battlecruiser flagship, issuing a lofty communiqué questioning local naval sovereignty and demanding 'stabilizing' trade concessions." % sys_n,
				"choices": [
					{"id": "firm_pushback", "label": "Deliver Firm Admiralty Rebuttal", "detail": "+6% Admiralty · +5% Public & Frontier · +10 Hawks · -3% Merchant Cartels", "color": Color(0.45, 1.0, 0.68)},
					{"id": "courteous_delay", "label": "Bury Them in Diplomatic Protocol (-70 Cr)", "detail": "+4% Nobility · +4% Merchant Cartels · Buys time without confrontation", "color": Color(0.55, 0.92, 1.0)},
					{"id": "trade_concession", "label": "Grant Limited League Shipping Waivers (+160 Cr)", "detail": "+5% Merchant Cartels · +8 Free Trade · -5% Admiralty", "color": Color(0.92, 0.80, 0.52)},
				],
			}
		elif act == 2:
			var lead_in: String = "Stung by your refusal to bow at %s, the Solarian Commissioner threatens punitive transit tariffs unless your fleet yields customs inspection rights." % sys_n if c1 == "firm_pushback" else "Emboldened by polite talks at %s, the Solarian delegation now presses for a permanent OFS liaison station in-system." % sys_n
			return {
				"act": 2,
				"act_label": "ACT II — THE TRANSIT TARIFF ULTIMATUM",
				"body": lead_in + " Parliament looks to the Admiralty for a clear line.",
				"choices": [
					{"id": "show_flag", "label": "Stage Full-Dress Fleet Review (-80 Cr, -20 Msl)", "detail": "+7% Admiralty · +5% Nobility · +8 Modernizers · Forces OFS to blink", "color": Color(0.45, 1.0, 0.68)},
					{"id": "commercial_counter", "label": "Rally Local Cartels Against League Tariffs (-90 Cr)", "detail": "+6% Merchant Cartels · +8 Protectionist · Undercuts OFS leverage", "color": Color(0.55, 0.92, 1.0)},
					{"id": "compromise", "label": "Sign Narrow Liaison Memorandum (+120 Cr)", "detail": "+4% Public & Frontier · +6 Doves · -4% Admiralty", "color": Color(0.92, 0.80, 0.52)},
				],
			}
		else:
			return {
				"act": 3,
				"act_label": "ACT III — FRONTIER PRECEDENT",
				"body": "The Solarian cruiser delegation has broken orbit from %s, filing its final dispatch to Old Chicago. Your handling of the crisis now sets the precedent for every League bureau on the rim." % sys_n,
				"choices": [
					{"id": "sovereignty_doctrine", "label": "Publish Frontier Sovereignty Doctrine (+200 Cr, +50 Msl)", "detail": "+6% Admiralty · +5% Public & Frontier · Cemented naval independence", "color": Color(0.45, 1.0, 0.68)},
					{"id": "quiet_accord", "label": "Lock In Bilateral Commercial Accord (+340 Cr, +40 Spr)", "detail": "+7% Merchant Cartels · +8 Free Trade · Lucrative rim shipping", "color": Color(0.55, 0.92, 1.0)},
				],
			}

	elif arc_id == "junction_toll_standoff":
		if act == 1:
			return {
				"act": 1,
				"act_label": "ACT I — JUNCTION TARIFF ULTIMATUM",
				"body": "Foreign merchant consortiums and rival transit authorities have staged a coordinated cargo boycott outside %s, demanding deep cuts to wormhole junction transit dues and threatening to reroute rim commerce through hyper-space lanes." % sys_n,
				"choices": [
					{"id": "hold_tolls", "label": "Enforce Full Junction Dues (+180 Cr)", "detail": "+6% Nobility · -5% Merchant Cartels · -4 Neutral Relations · +8 Protectionist", "color": Color(0.92, 0.80, 0.52)},
					{"id": "broker_rebate", "label": "Offer Volume Transit Rebates (-90 Cr)", "detail": "+6% Merchant Cartels · +5 Neutral Relations · -3% War Exhaustion · +8 Free Trade", "color": Color(0.45, 1.0, 0.68)},
					{"id": "customs_escort", "label": "Deploy Naval Customs Cutters (-70 Cr, -20 Msl)", "detail": "+5% Admiralty · +4% Public & Frontier · +6 Hawks · Detains boycott ringleaders", "color": Color(0.55, 0.92, 1.0)},
				],
			}
		elif act == 2:
			var lead_in: String = "Enforcing full dues at %s has filled the treasury, but rival armed merchantmen are now attempting unsanctioned transit approaches." % sys_n if c1 == "hold_tolls" else ("Your transit rebates at %s split the shipping guilds, yet hardline foreign captains are testing the customs perimeter anyway." % sys_n if c1 == "broker_rebate" else "Cutter patrols around %s rattled the boycott leaders, sparking a tense standoff with rival armed merchantmen." % sys_n)
			return {
				"act": 2,
				"act_label": "ACT II — BLOCKADE RUNNERS IN THE APPROACH",
				"body": lead_in + " How should the Admiralty handle the perimeter?",
				"choices": [
					{"id": "board_violators", "label": "Authorize Cutter Boarding Inspections (-60 Cr, -25 Msl)", "detail": "+6% Admiralty · +150 Cr seized duties · -5 Neutral Relations · +4% War Exhaustion", "color": Color(0.92, 0.80, 0.52)},
					{"id": "convene_board", "label": "Convene Joint Maritime Arbitration (-110 Cr)", "detail": "+6% Merchant Cartels · +6 Neutral Relations · -5% War Exhaustion · +8 Doves", "color": Color(0.45, 1.0, 0.68)},
					{"id": "selective_waiver", "label": "Grant Allied Flag Exemptions (-40 Cr, -25 Spr)", "detail": "+5% Nobility · +4% Public & Frontier · +3 Neutral Relations · Splits the boycott", "color": Color(0.55, 0.92, 1.0)},
				],
			}
		else:
			return {
				"act": 3,
				"act_label": "ACT III — THE JUNCTION CHARTER",
				"body": "With commercial traffic normalizing across %s, shipping houses and foreign envoys await the permanent toll framework that will enter the Admiralty Chronicle." % sys_n,
				"choices": [
					{"id": "sovereign_tariff", "label": "Codify Sovereign Naval Toll Act (+300 Cr, +50 Spr)", "detail": "+6% Admiralty · +5% Nobility · Steady treasury windfall", "color": Color(0.55, 0.92, 1.0)},
					{"id": "open_corridor", "label": "Sign Open Transit Accord (+240 Cr, +65 Crew)", "detail": "+7% Merchant Cartels · +6 Neutral Relations · -6% War Exhaustion · Booms rim trade", "color": Color(0.45, 1.0, 0.68)},
				],
			}

	elif arc_id == "silesian_secession_flashpoint":
		if act == 1:
			return {
				"act": 1,
				"act_label": "ACT I — GOVERNOR'S DECLARATION OF AUTONOMY",
				"body": "A wealthy Confederacy sector governor near %s has proclaimed unilateral independence, seizing local customs stations and appealing to major naval powers for immediate protectorate guarantees." % sys_n,
				"choices": [
					{"id": "back_protectorate", "label": "Offer Naval Protectorate Guarantee (-150 Cr, -35 Spr)", "detail": "+6% Admiralty · +5% Public & Frontier · -4 Neutral Relations · +10 Hawks", "color": Color(0.45, 1.0, 0.68)},
					{"id": "mediate_autonomy", "label": "Broker Confederated Autonomy Talks (-80 Cr)", "detail": "+5% Merchant Cartels · +6 Neutral Relations · -4% War Exhaustion · +8 Doves", "color": Color(0.55, 0.92, 1.0)},
					{"id": "hands_off", "label": "Declare Strict Non-Interference", "detail": "+4% Nobility · -4% Public & Frontier · -3% War Exhaustion · Avoids frontier entanglement", "color": Color(0.92, 0.80, 0.52)},
				],
			}
		elif act == 2:
			var lead_in: String = "Your protectorate pledge at %s has galvanized local militia, but a makeshift Confederacy battlecruiser squadron has translated in to crush the breakaway world." % sys_n if c1 == "back_protectorate" else ("Autonomy talks at %s stalled overnight as a makeshift Confederacy battlecruiser squadron translated in to force submission." % sys_n if c1 == "mediate_autonomy" else "With no great power intervening at %s, a Confederacy punitive squadron has arrived to bombard the breakaway orbital stations." % sys_n)
			return {
				"act": 2,
				"act_label": "ACT II — CONFEDERACY PUNITIVE SQUADRON",
				"body": lead_in + " Local anti-piracy pickets await your orders.",
				"choices": [
					{"id": "interpose_wall", "label": "Interpose Heavy Picket Squadron (-110 Cr, -40 Msl)", "detail": "+7% Admiralty · +5% Public & Frontier · +5% War Exhaustion · +8 Hawks", "color": Color(0.45, 1.0, 0.68)},
					{"id": "evacuate_civilians", "label": "Run Humanitarian & VIP Extraction (-90 Cr, -30 Spr)", "detail": "+6% Public & Frontier · +75 Crew Pool · -4% War Exhaustion · +6 Doves", "color": Color(0.55, 0.92, 1.0)},
					{"id": "supply_brokers", "label": "Sell Defensive Munitions via Cutouts (+190 Cr, -30 Msl)", "detail": "+6% Merchant Cartels · -3 Neutral Relations · +8 Free Trade", "color": Color(0.92, 0.80, 0.52)},
				],
			}
		else:
			return {
				"act": 3,
				"act_label": "ACT III — NEW BORDER REALIGNMENT",
				"body": "The frontier standoff off %s has crystallized into a lasting regional settlement. Decide how the Admiralty cements its posture along the Silesian march." % sys_n,
				"choices": [
					{"id": "frontier_treaty", "label": "Ratify Frontier Mutual Security Pact (+230 Cr, +85 Crew)", "detail": "+6% Admiralty · +5% Public & Frontier · +5 Neutral Relations", "color": Color(0.45, 1.0, 0.68)},
					{"id": "trade_monopoly", "label": "Secure Reconstruction Concessions (+350 Cr, +65 Spr)", "detail": "+7% Merchant Cartels · +4% Nobility · Lucrative frontier contracts", "color": Color(0.55, 0.92, 1.0)},
				],
			}

	elif arc_id == "ghost_rider_breakthrough":
		if act == 1:
			return {
				"act": 1,
				"act_label": "ACT I — FTL RECON DRONE PROTOTYPE",
				"body": "BuWeaps and ONI telemetry teams near %s report a breakthrough in miniaturized grav-pulse FTL recon drones capable of relaying real-time hyper-footprint data across a star system, provided the Admiralty funds live field trials." % sys_n,
				"choices": [
					{"id": "crash_program", "label": "Authorize Crash Field-Trial Program (-180 Cr, -45 Spr)", "detail": "+7% Admiralty · +10 Modernizers · Fastest path to full tactical telemetry", "color": Color(0.45, 1.0, 0.68)},
					{"id": "joint_testbed", "label": "Co-Develop with Astrogation Guilds (-100 Cr, -25 Spr)", "detail": "+5% Merchant Cartels · +4% Admiralty · +6 Reformers · Lower upfront cost", "color": Color(0.55, 0.92, 1.0)},
					{"id": "oni_black", "label": "Transfer Prototype to ONI Black Budget (-120 Cr)", "detail": "+5% Nobility · +8 Reformers · Preserves total operational secrecy", "color": Color(0.92, 0.80, 0.52)},
				],
			}
		elif act == 2:
			var lead_in: String = "Rapid live-fire trials near %s produced stunning sensor ranges, but rival listening posts detected the grav-pulse bursts and dispatched stealth sloops." % sys_n if c1 == "crash_program" else ("Commercial testbed relays around %s sped up calibration, yet rival agents have begun probing the beacon frequencies." % sys_n if c1 == "joint_testbed" else "Even under ONI black-budget cover at %s, foreign telemetry ships have picked up anomalous grav-pulse harmonics along the rim." % sys_n)
			return {
				"act": 2,
				"act_label": "ACT II — LEAKED TELEMETRY SIGNATURES",
				"body": lead_in + " How do you protect the breakthrough?",
				"choices": [
					{"id": "counter_sweep", "label": "Launch Counter-Intel Picket Trap (-85 Cr, -30 Msl)", "detail": "+6% Admiralty · +6% Public & Frontier · +8 Hawks · Captures rival recon gear", "color": Color(0.45, 1.0, 0.68)},
					{"id": "spoof_decoys", "label": "Seed Falsified Telemetry Decoys (-75 Cr, -25 Spr)", "detail": "+6% Nobility · +8 Reformers · -3% War Exhaustion · Misleads rival analysts", "color": Color(0.55, 0.92, 1.0)},
					{"id": "share_allies", "label": "Share Degraded Beacon Spec with Neutrals (-50 Cr)", "detail": "+6 Neutral Relations · +5% Merchant Cartels · -4% War Exhaustion · Defuses suspicion", "color": Color(0.92, 0.80, 0.52)},
				],
			}
		else:
			return {
				"act": 3,
				"act_label": "ACT III — FLEET-WIDE GHOST RIDER DOCTRINE",
				"body": "Field trials around %s have concluded successfully. Decide whether to lock the Ghost Rider network into front-line naval doctrine or license its civilian astrogation spin-offs." % sys_n,
				"choices": [
					{"id": "combat_rollout", "label": "Deploy Full Combat Recon Network (+200 Cr, +75 Msl, +55 Crew)", "detail": "+8% Admiralty · +5% Public & Frontier · Decisive C3I advantage", "color": Color(0.45, 1.0, 0.68)},
					{"id": "civilian_spinoff", "label": "License Hyper-Beacon Commercial Tech (+360 Cr, +70 Spr)", "detail": "+8% Merchant Cartels · +5 Neutral Relations · -5% War Exhaustion", "color": Color(0.55, 0.92, 1.0)},
				],
			}

	elif arc_id == "junction_disruption":
		# junction_disruption
		if act == 1:
			return {
				"act": 1,
				"act_label": "ACT I — GRAV-SHEAR WARNING",
				"body": "Astrogation buoys around %s report an unprecedented grav-wave shear rippling across the local transit corridor, delaying merchantmen and rattling shipping insurers." % sys_n,
				"choices": [
					{"id": "bures_survey", "label": "Deploy BuRes Grav-Survey Tenders (-130 Cr, -30 Spr)", "detail": "+6% Admiralty · +10 Reformers · Generates stabilization telemetry", "color": Color(0.45, 1.0, 0.68)},
					{"id": "naval_pickets", "label": "Double Picket Escorts on Detour Lanes (-90 Cr, -25 Msl)", "detail": "+5% Merchant Cartels · +4% Public & Frontier · Keeps trade moving", "color": Color(0.55, 0.92, 1.0)},
					{"id": "ration_tolls", "label": "Impose Emergency Priority Tolls (+150 Cr)", "detail": "-5% Merchant Cartels · +6 Protectionist · Funds treasury immediately", "color": Color(0.92, 0.80, 0.52)},
				],
			}
		elif act == 2:
			var lead_in: String = "BuRes telemetry from %s has mapped the grav-shear harmonics, revealing a narrow window to re-anchor the beacon net before rivals exploit the detour." % sys_n if c1 == "bures_survey" else "With merchant queues backing up outside %s, opportunists and corsairs are probing the unguarded detour lanes." % sys_n
			return {
				"act": 2,
				"act_label": "ACT II — STRANDED MERCHANTS & OPPORTUNISTS",
				"body": lead_in + " Direct the next phase of the response.",
				"choices": [
					{"id": "stabilize_net", "label": "Overhaul Grav-Beacon Array (-110 Cr, -40 Spr)", "detail": "+6% Merchant Cartels · +8 Modernizers · Restores full transit speed", "color": Color(0.45, 1.0, 0.68)},
					{"id": "sweep_detour", "label": "Run Surprise Anti-Raider Sweep (-70 Cr, -25 Msl)", "detail": "+6% Admiralty · +8 Hawks · +140 Cr seized contraband", "color": Color(0.55, 0.92, 1.0)},
					{"id": "subsidize", "label": "Rebate Stranded Freighters (-120 Cr)", "detail": "+7% Merchant Cartels · +5% Public & Frontier · +6 Free Trade", "color": Color(0.92, 0.80, 0.52)},
				],
			}
		else:
			return {
				"act": 3,
				"act_label": "ACT III — STABILIZED CORRIDOR",
				"body": "The grav-wave shear near %s has finally subsided, leaving behind newly charted safe vectors and grateful shipping houses." % sys_n,
				"choices": [
					{"id": "publish_charts", "label": "Publish Open Astrogation Charts (+260 Cr, +60 Spr)", "detail": "+7% Merchant Cartels · +5% Public & Frontier · Boosts rim commerce", "color": Color(0.45, 1.0, 0.68)},
					{"id": "classify_vectors", "label": "Classify Military Approach Vectors (+180 Cr, +60 Msl)", "detail": "+7% Admiralty · +8 Reformers · Lasting tactical edge", "color": Color(0.55, 0.92, 1.0)},
				],
			}

	elif arc_id == "talbott_annexation_crisis":
		if act == 1:
			return {
				"act": 1,
				"act_label": "ACT I — LYNX TERMINUS PLEBISCITE",
				"body": "Constitutional delegates from the Talbott Cluster have arrived through the Lynx Wormhole Terminus near %s, petitioning for formal annexation to escape Solarian League OFS 'protectorship' debt traps." % sys_n,
				"choices": [
					{"id": "back_annexation", "label": "Endorse Full Constitutional Annexation (-120 Cr)", "detail": "+12% OFS Pressure · +7% Public & Frontier · +5% Admiralty · Sets Talbott integration in motion", "color": Color(0.45, 1.0, 0.68)},
					{"id": "trade_protectorate", "label": "Propose Autonomous Trade Protectorate (-60 Cr)", "detail": "+4% OFS Pressure · +6% Merchant Cartels · Calms Old Chicago mandarins", "color": Color(0.55, 0.92, 1.0)},
					{"id": "defer_plebiscite", "label": "Defer Petition to Diplomatic Committee", "detail": "-8% OFS Pressure · +4% Nobility · -5% Public & Frontier", "color": Color(0.92, 0.80, 0.52)},
				],
			}
		elif act == 2:
			var lead_t: String = "Outraged by your annexation vote near %s, Solarian Frontier Fleet Battlecruiser Squadron 11 has crossed the Verge into the Talbott approaches, demanding immediate withdrawal of your naval survey pickets." % sys_n if c1 == "back_annexation" else "Sensing hesitation over Talbott near %s, OFS bureaucrats have dispatched a Frontier Fleet cruiser division to impose League customs tariffs at the Lynx terminus." % sys_n
			return {
				"act": 2,
				"act_label": "ACT II — SLN FRONTIER FLEET STANDOFF",
				"body": lead_t,
				"choices": [
					{"id": "hold_lynx", "label": "Deploy Podnought Deterrent Wall (-100 Cr, -35 Msl)", "detail": "+10% OFS Pressure · +8% Admiralty · +6% Public · Forces SLN battlecruisers to stand down", "color": Color(0.45, 1.0, 0.68)},
					{"id": "old_chicago_backchannel", "label": "Open Old Chicago Back-Channel (-110 Cr)", "detail": "-12% OFS Pressure · +5% Merchant Cartels · +4% Neutral Relations", "color": Color(0.55, 0.92, 1.0)},
					{"id": "yield_customs", "label": "Grant Temporary OFS Transit Inspection (+140 Cr)", "detail": "-14% OFS Pressure · -6% Admiralty · +4% Merchants", "color": Color(0.92, 0.80, 0.52)},
				],
			}
		else:
			return {
				"act": 3,
				"act_label": "ACT III — THE TALBOTT QUADRANT SETTLEMENT",
				"body": "With the Lynx standoff resolved near %s, the Talbott Constitutional Convention awaits final ratification — a decision that will define your standing with the Solarian League for the rest of the war." % sys_n,
				"choices": [
					{"id": "ratify_quadrant", "label": "Ratify Talbott Quadrant Charter (+220 Cr, +60 Msl)", "detail": "+8% OFS Pressure · +7% Admiralty · +7% Public · Secures Talbott as Star Empire quadrant", "color": Color(0.45, 1.0, 0.68)},
					{"id": "free_port_charter", "label": "Establish Lynx Free-Port Accord (+340 Cr, +50 Spr)", "detail": "-10% OFS Pressure · +8% Merchant Cartels · Stabilizes Verge trade", "color": Color(0.55, 0.92, 1.0)},
				],
			}

	elif arc_id == "grand_alliance_summit":
		if act == 1:
			return {
				"act": 1,
				"act_label": "ACT I — SECRET ENVOYS ON THE VERGE",
				"body": "Alarmed by Solarian League OFS expansion and Mesan shadow-ops, senior envoys from neighboring star nations have requested a covert strategic summit near %s to draft a 1919/1921 PD Grand Alliance charter." % sys_n,
				"choices": [
					{"id": "host_summit", "label": "Host Full Tri-Empire Strategic Summit (-130 Cr)", "detail": "+8 Neutral Relations · -8% OFS Pressure · +6% Admiralty · Builds Grand Alliance trust", "color": Color(0.45, 1.0, 0.68)},
					{"id": "bilateral_liaison", "label": "Send Naval Intelligence Liaisons Only (-70 Cr)", "detail": "+4 Neutral Relations · +5% Nobility · Preserves strategic ambiguity", "color": Color(0.55, 0.92, 1.0)},
					{"id": "go_it_alone", "label": "Decline Entangling Coalitions (+120 Cr)", "detail": "+6% OFS Pressure · +5% Nobility · -5 Neutral Relations", "color": Color(0.92, 0.80, 0.52)},
				],
			}
		elif act == 2:
			var lead_g: String = "Coalition delegates near %s now press for a shared multi-drive missile and Ghost Rider sensor standard — requiring your BuRes labs to open classified telemetry vaults." % sys_n if c1 == "host_summit" else "Even without a formal summit at %s, allied naval attachés urge joint convoy escorts to counter Solarian League OFS tariff pressure." % sys_n
			return {
				"act": 2,
				"act_label": "ACT II — JOINT DOCTRINE & SENSOR PACT",
				"body": lead_g,
				"choices": [
					{"id": "share_telemetry", "label": "Share Joint Podnought & Sensor Specs (-90 Cr, -25 Spr)", "detail": "+10 Neutral Relations · -8% OFS Pressure · +6% Admiralty · Accelerates allied R&D", "color": Color(0.45, 1.0, 0.68)},
					{"id": "convoy_escort_pact", "label": "Sign Mutual Convoy Escort Protocol (-80 Cr)", "detail": "+6 Neutral Relations · +6% Merchant Cartels · Offsets OFS trade sanctions", "color": Color(0.55, 0.92, 1.0)},
					{"id": "guard_secrets", "label": "Keep BuRes Designs Strictly Classified (+110 Cr)", "detail": "+5% Admiralty · -4 Neutral Relations · Protects domestic edge", "color": Color(0.92, 0.80, 0.52)},
				],
			}
		else:
			return {
				"act": 3,
				"act_label": "ACT III — THE GRAND ALLIANCE CHARTER",
				"body": "The draft Grand Alliance Treaty sits ready for signature near %s. Ratifying it will rally friendly star nations against Old Chicago's OFS pressure and unlock joint fleet logistics." % sys_n,
				"choices": [
					{"id": "sign_grand_alliance", "label": "Ratify the Grand Alliance Charter (+240 Cr, +70 Msl)", "detail": "-12% OFS Pressure · +10 Neutral Relations · +7% Public & Admiralty · Cements coalition", "color": Color(0.45, 1.0, 0.68)},
					{"id": "commercial_entente", "label": "Sign Verge Commercial Entente (+360 Cr, +60 Spr)", "detail": "-8% OFS Pressure · +8% Merchant Cartels · +6 Neutral Relations", "color": Color(0.55, 0.92, 1.0)},
				],
			}
	return {}


static func choose_option(state, choice_id: String, timed_out: bool = false) -> Dictionary:
	if state == null:
		return {"ok": false, "msg": "No active campaign."}
	var sk: String = _active_slot_key(state)
	if sk == "":
		return {"ok": false, "msg": "No active Galactic Event."}
	return _choose_option_in_slot(state, sk, choice_id, timed_out)


static func _choose_option_in_slot(state, slot_key: String, choice_id: String, timed_out: bool = false) -> Dictionary:
	if state == null:
		return {"ok": false, "msg": "No active campaign."}
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var ev: Dictionary = _slot_event(ch, slot_key)
	if ev.is_empty():
		return {"ok": false, "msg": "No active Galactic Event."}
	var pf: String = str(state.player_faction)
	var emp: Dictionary = state.empires.get(pf, {})
	if emp.is_empty():
		return {"ok": false, "msg": "Empire not found."}

	var arc_id: String = str(ev.get("arc_id", ""))
	var act: int = int(ev.get("act", 1))
	var title_s: String = str(ev.get("title", "Galactic Event"))
	var sys_n: String = str(ev.get("system_name", "the Frontier"))
	var note: String = _apply_choice_effects(state, pf, emp, arc_id, act, choice_id, ev)
	DomesticFactionsType.sync_empire_approval(state, pf)

	var slog: Array = ev.get("summary_log", [])
	slog.append("%s: %s" % [_act_roman(act), note])
	ev["summary_log"] = slog

	var to_tag: String = " (timed out)" if timed_out else ""
	if act < 3:
		if act == 1:
			ev["act1_choice"] = choice_id
		else:
			ev["act2_choice"] = choice_id
		ev["act"] = act + 1
		ev["awaiting_choice"] = false
		var gap: float = float(state.rng.randf_range(ACT_GAP_MIN_DAYS, ACT_GAP_MAX_DAYS))
		ev["next_act_day"] = float(state.day_float) + gap
		ch[slot_key] = ev
		var msg: String = "GALACTIC EVENT %s (%s)%s: %s (Next act in ~%dd)" % [_act_roman(act), title_s, to_tag, note, roundi(gap)]
		state.add_log(msg, "politics")
		return {"ok": true, "finished": false, "msg": msg}

	# Act III concludes the arc and writes to permanent galactic_history
	var hist: Array = ch.get("galactic_history", [])
	hist.append({
		"arc_id": arc_id,
		"title": title_s,
		"date": SpotlightChronicleType._date_str(state),
		"system_name": sys_n,
		"ending": note,
	})
	ch["galactic_history"] = hist
	ch[slot_key] = {}
	if slot_key == "galactic_event":
		ch["next_galactic_event_day"] = float(state.day_float) + float(state.rng.randf_range(COOLDOWN_MIN_DAYS, COOLDOWN_MAX_DAYS))
	var fin_msg: String = "GALACTIC EVENT CONCLUDED (%s)%s: %s" % [title_s, to_tag, note]
	state.add_log(fin_msg, "politics")
	return {"ok": true, "finished": true, "msg": fin_msg}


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


static func _adjust_neutral_relations(state, pf: String, delta: int) -> void:
	if state == null or delta == 0:
		return
	for other_v in state.empires.keys():
		var os: String = str(other_v)
		if os == pf or os == "pirates":
			continue
		var treaty_s: String = DiplomacySystemType.get_treaty(state, pf, os)
		if treaty_s != "war":
			DiplomacySystemType.adjust_relation(state, pf, os, delta)


static func _apply_choice_effects(state, pf: String, emp: Dictionary, arc_id: String, act: int, cid: String, ev: Dictionary = {}) -> String:
	if NarrativeChainsType.handles_arc(arc_id):
		return NarrativeChainsType.apply_choice_effects(state, pf, emp, arc_id, act, cid, ev)
	if arc_id == "torch_liberation":
		if act == 1:
			if cid == "open_back":
				_spend_or_grant(state, pf, emp, -160.0, -40.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", -3.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", 10.0)
				return "Openly recognized Torch rebels (-160 Cr, -40 Spr, +6% Public)."
			elif cid == "covert_aid":
				_spend_or_grant(state, pf, emp, -90.0, -25.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 3.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 6.0)
				return "Dispatched covert ONI arms to Torch (-90 Cr, -25 Spr, +3% Public)."
			else:
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 3.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", -4.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", -6.0)
				return "Maintained strict neutrality (+3% Merchants, -4% Public)."
		elif act == 2:
			if cid == "escort_corridor":
				_spend_or_grant(state, pf, emp, -120.0, 0.0, -35.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 5.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 4.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", 8.0)
				return "Declared anti-slaver picket corridor (-120 Cr, -35 Msl, +5% Admiralty)."
			elif cid == "sanctions":
				_spend_or_grant(state, pf, emp, -60.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 4.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", -4.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "merchants", -8.0)
				return "Froze slaver-linked clearinghouses (-60 Cr, +4% Public, -4% Merchants)."
			else:
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 3.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", -3.0)
				return "Shadowed blockade with recon probes (+3% Merchants, -3% Public)."
		else:
			var sid_t: String = str(ev.get("system_id", ""))
			if cid == "naval_compact":
				_spend_or_grant(state, pf, emp, 220.0, 0.0, 0.0, 95)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 4.0)
				apply_system_modifier(state, sid_t, {"id": "torch_naval_compact", "name": "Torch Naval Compact", "desc": "Joint abolitionist naval depot and recruiting station.", "spares_mult": 1.10, "msl_mult": 1.08})
				return "Signed Torch Naval Compact (+220 Cr, +95 Crew, permanent +10% Spares / +8% Missiles)."
			else:
				_spend_or_grant(state, pf, emp, 320.0, 55.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 6.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "merchants", 10.0)
				apply_system_modifier(state, sid_t, {"id": "torch_free_port", "name": "Torch Free-Trade Charter", "desc": "Booming abolitionist frontier entrepot.", "econ_mult": 1.10})
				return "Chartered Torch Free-Trade Port (+320 Cr, +55 Spr, permanent +10% Econ)."

	elif arc_id == "refugee_crisis":
		if act == 1:
			if cid == "full_relief":
				_spend_or_grant(state, pf, emp, -140.0, -45.0, 0.0, 65)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 7.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", -8.0)
				return "Mobilized full BuLog relief (-140 Cr, -45 Spr, +65 Crew, +7% Public)."
			elif cid == "vetted_entry":
				_spend_or_grant(state, pf, emp, -60.0, 0.0, 0.0, 35)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 3.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 6.0)
				return "Admitted vetted technicians (-60 Cr, +35 Crew, +3% Admiralty)."
			else:
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 4.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", -5.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "nobility", -8.0)
				return "Enforced perimeter quarantine (+4% Nobility, -5% Public)."
		elif act == 2:
			if cid == "frontier_yards":
				_spend_or_grant(state, pf, emp, -100.0, 70.0, 0.0, 55)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 5.0)
				return "Funded frontier yard apprenticeships (-100 Cr, +70 Spr, +55 Crew)."
			elif cid == "naval_enlist":
				_spend_or_grant(state, pf, emp, -50.0, 0.0, 0.0, 110)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 4.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", 6.0)
				return "Fast-tracked spacer enlistments (-50 Cr, +110 Crew, +4% Admiralty)."
			else:
				_spend_or_grant(state, pf, emp, -80.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 4.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", -3.0)
				return "Chartered outward relocation (-80 Cr, +4% Nobility, -3% Public)."
		else:
			var sid_r: String = str(ev.get("system_id", ""))
			if cid == "civic_charter":
				_spend_or_grant(state, pf, emp, 180.0, 0.0, 0.0, 80)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 4.0)
				apply_system_modifier(state, sid_r, {"id": "refugee_spacer_enclave", "name": "Frontier Spacer Enclave", "desc": "Skilled refugee shipyard artisans settled permanently.", "econ_mult": 1.08, "yard_mult": 1.10})
				return "Granted Frontier Settlement Charter (+180 Cr, +80 Crew, permanent +8% Econ / +10% Yards)."
			else:
				_spend_or_grant(state, pf, emp, 280.0, 65.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 5.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 5.0)
				apply_system_modifier(state, sid_r, {"id": "refugee_convoy_pool", "name": "Reserve Convoy Pool", "desc": "Refugee merchant hulls integrated into naval logistics.", "spares_mult": 1.12})
				return "Integrated hulls into Reserve Convoy Pool (+280 Cr, +65 Spr, permanent +12% Spares)."

	elif arc_id == "solarian_intervention":
		if act == 1:
			if cid == "firm_pushback":
				SolarianCrisisType.adjust_pressure(state, 10.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 5.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", -3.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", 10.0)
				return "Rebuked OFS Commission (+10% OFS Pressure, +6% Admiralty, +5% Public, -3% Merchants)."
			elif cid == "courteous_delay":
				_spend_or_grant(state, pf, emp, -70.0)
				SolarianCrisisType.adjust_pressure(state, -6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 4.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 4.0)
				return "Stalled delegation in protocol (-70 Cr, -6% OFS Pressure, +4% Nobility)."
			else:
				_spend_or_grant(state, pf, emp, 160.0)
				SolarianCrisisType.adjust_pressure(state, -10.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 5.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", -5.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "merchants", 8.0)
				return "Granted League shipping waivers (+160 Cr, -10% OFS Pressure, +5% Merchants)."
		elif act == 2:
			if cid == "show_flag":
				_spend_or_grant(state, pf, emp, -80.0, 0.0, -20.0)
				SolarianCrisisType.adjust_pressure(state, 8.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 7.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 5.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "nobility", 8.0)
				return "Staged full-dress fleet review (-80 Cr, -20 Msl, +8% OFS Pressure, +7% Admiralty)."
			elif cid == "commercial_counter":
				_spend_or_grant(state, pf, emp, -90.0)
				SolarianCrisisType.adjust_pressure(state, -4.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 6.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "merchants", -8.0)
				return "Rallied local cartels against tariffs (-90 Cr, -4% OFS Pressure, +6% Merchants)."
			else:
				_spend_or_grant(state, pf, emp, 120.0)
				SolarianCrisisType.adjust_pressure(state, -9.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 4.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", -4.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", -6.0)
				return "Signed narrow liaison memorandum (+120 Cr, -9% OFS Pressure, +4% Public)."
		else:
			if cid == "sovereignty_doctrine":
				_spend_or_grant(state, pf, emp, 200.0, 0.0, 50.0)
				SolarianCrisisType.adjust_pressure(state, 6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 5.0)
				grant_empire_relic(state, {"id": "frontier_sovereignty_doctrine", "name": "Frontier Sovereignty Doctrine", "desc": "Codified naval defiance of Solarian OFS interference.", "combat_mult": 1.04})
				return "Published Frontier Sovereignty Doctrine (+200 Cr, +50 Msl, +4% Fleet Combat Relic)."
			else:
				_spend_or_grant(state, pf, emp, 340.0, 40.0)
				SolarianCrisisType.adjust_pressure(state, -8.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 7.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "merchants", 8.0)
				grant_empire_relic(state, {"id": "bilateral_rim_accord", "name": "Bilateral Rim Commercial Accord", "desc": "Preferred rim shipping tariffs with Verge worlds.", "econ_mult": 1.05})
				return "Locked in Bilateral Commercial Accord (+340 Cr, +40 Spr, -8% OFS, +5% Econ Relic)."

	elif arc_id == "junction_toll_standoff":
		if act == 1:
			if cid == "hold_tolls":
				_spend_or_grant(state, pf, emp, 180.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", -5.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "merchants", -8.0)
				_adjust_neutral_relations(state, pf, -4)
				return "Enforced full junction dues (+180 Cr, +6% Nobility, -5% Merchants, -4 Neutral Rel)."
			elif cid == "broker_rebate":
				_spend_or_grant(state, pf, emp, -90.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 6.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "merchants", 8.0)
				_adjust_neutral_relations(state, pf, 5)
				DiplomacySystemType.adjust_war_exhaustion(state, pf, -3.0)
				return "Offered volume transit rebates (-90 Cr, +6% Merchants, +5 Neutral Rel, -3% Exh)."
			else:
				_spend_or_grant(state, pf, emp, -70.0, 0.0, -20.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 5.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 4.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", 6.0)
				return "Deployed naval customs cutters (-70 Cr, -20 Msl, +5% Admiralty, +4% Public)."
		elif act == 2:
			if cid == "board_violators":
				_spend_or_grant(state, pf, emp, 90.0, 0.0, -25.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				_adjust_neutral_relations(state, pf, -5)
				DiplomacySystemType.adjust_war_exhaustion(state, pf, 4.0)
				return "Boarded blockade runners (+90 Cr net, -25 Msl, +6% Admiralty, -5 Neutral Rel)."
			elif cid == "convene_board":
				_spend_or_grant(state, pf, emp, -110.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 6.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", -8.0)
				_adjust_neutral_relations(state, pf, 6)
				DiplomacySystemType.adjust_war_exhaustion(state, pf, -5.0)
				return "Convened maritime arbitration (-110 Cr, +6% Merchants, +6 Neutral Rel, -5% Exh)."
			else:
				_spend_or_grant(state, pf, emp, -40.0, -25.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 5.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 4.0)
				_adjust_neutral_relations(state, pf, 3)
				return "Granted allied flag exemptions (-40 Cr, -25 Spr, +5% Nobility, +3 Neutral Rel)."
		else:
			var sid_jt: String = str(ev.get("system_id", ""))
			if cid == "sovereign_tariff":
				_spend_or_grant(state, pf, emp, 300.0, 50.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 5.0)
				apply_system_modifier(state, sid_jt, {"id": "sovereign_junction_toll", "name": "Sovereign Naval Toll Act", "desc": "Codified customs revenues at the junction terminus.", "econ_mult": 1.12})
				return "Codified Sovereign Naval Toll Act (+300 Cr, +50 Spr, permanent +12% System Econ)."
			else:
				_spend_or_grant(state, pf, emp, 240.0, 0.0, 0.0, 65)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 7.0)
				_adjust_neutral_relations(state, pf, 6)
				DiplomacySystemType.adjust_war_exhaustion(state, pf, -6.0)
				apply_system_modifier(state, sid_jt, {"id": "open_transit_accord", "name": "Open Transit Accord", "desc": "High-volume commercial transit corridor.", "econ_mult": 1.08, "spares_mult": 1.08})
				return "Signed Open Transit Accord (+240 Cr, +65 Crew, permanent +8% Econ / +8% Spares)."

	elif arc_id == "silesian_secession_flashpoint":
		if act == 1:
			if cid == "back_protectorate":
				_spend_or_grant(state, pf, emp, -150.0, -35.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 5.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", 10.0)
				_adjust_neutral_relations(state, pf, -4)
				return "Offered Silesian protectorate guarantee (-150 Cr, -35 Spr, +6% Admiralty)."
			elif cid == "mediate_autonomy":
				_spend_or_grant(state, pf, emp, -80.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 5.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", -8.0)
				_adjust_neutral_relations(state, pf, 6)
				DiplomacySystemType.adjust_war_exhaustion(state, pf, -4.0)
				return "Brokered autonomy talks (-80 Cr, +5% Merchants, +6 Neutral Rel, -4% Exh)."
			else:
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 4.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", -4.0)
				DiplomacySystemType.adjust_war_exhaustion(state, pf, -3.0)
				return "Declared strict non-interference (+4% Nobility, -4% Public, -3% Exh)."
		elif act == 2:
			if cid == "interpose_wall":
				_spend_or_grant(state, pf, emp, -110.0, 0.0, -40.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 7.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 5.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", 8.0)
				DiplomacySystemType.adjust_war_exhaustion(state, pf, 5.0)
				return "Interposed heavy picket squadron (-110 Cr, -40 Msl, +7% Admiralty, +5% Exh)."
			elif cid == "evacuate_civilians":
				_spend_or_grant(state, pf, emp, -90.0, -30.0, 0.0, 75)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 6.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", -6.0)
				DiplomacySystemType.adjust_war_exhaustion(state, pf, -4.0)
				return "Extracted civilians and VIPs (-90 Cr, -30 Spr, +75 Crew, +6% Public, -4% Exh)."
			else:
				_spend_or_grant(state, pf, emp, 190.0, 0.0, -30.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 6.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "merchants", 8.0)
				_adjust_neutral_relations(state, pf, -3)
				return "Sold defensive munitions via cutouts (+190 Cr, -30 Msl, +6% Merchants)."
		else:
			var sid_ss: String = str(ev.get("system_id", ""))
			if cid == "frontier_treaty":
				_spend_or_grant(state, pf, emp, 230.0, 0.0, 0.0, 85)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 5.0)
				_adjust_neutral_relations(state, pf, 5)
				apply_system_modifier(state, sid_ss, {"id": "silesian_security_pact", "name": "Frontier Security Pact", "desc": "Joint anti-piracy listening posts and ordnance cache.", "sensor_bonus": 0.12, "msl_mult": 1.08})
				return "Ratified Frontier Mutual Security Pact (+230 Cr, +85 Crew, permanent +12% Sensors / +8% Msl)."
			else:
				_spend_or_grant(state, pf, emp, 350.0, 65.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 7.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 4.0)
				apply_system_modifier(state, sid_ss, {"id": "silesian_recon_hub", "name": "Silesian Reconstruction Hub", "desc": "Contracted orbital rebuild yards and trade depots.", "econ_mult": 1.10, "spares_mult": 1.10})
				return "Secured Silesian Reconstruction Concessions (+350 Cr, +65 Spr, permanent +10% Econ/Spares)."

	elif arc_id == "ghost_rider_breakthrough":
		if act == 1:
			if cid == "crash_program":
				_spend_or_grant(state, pf, emp, -180.0, -45.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 7.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "nobility", 10.0)
				return "Authorized crash Ghost Rider trials (-180 Cr, -45 Spr, +7% Admiralty)."
			elif cid == "joint_testbed":
				_spend_or_grant(state, pf, emp, -100.0, -25.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 5.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 4.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 6.0)
				return "Co-developed recon testbed with guilds (-100 Cr, -25 Spr, +5% Merchants)."
			else:
				_spend_or_grant(state, pf, emp, -120.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 5.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 8.0)
				return "Moved Ghost Rider to ONI black budget (-120 Cr, +5% Nobility)."
		elif act == 2:
			if cid == "counter_sweep":
				_spend_or_grant(state, pf, emp, -85.0, 0.0, -30.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 6.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", 8.0)
				return "Sprung counter-intel picket trap (-85 Cr, -30 Msl, +6% Admiralty, +6% Public)."
			elif cid == "spoof_decoys":
				_spend_or_grant(state, pf, emp, -75.0, -25.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 6.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 8.0)
				DiplomacySystemType.adjust_war_exhaustion(state, pf, -3.0)
				return "Seeded falsified telemetry decoys (-75 Cr, -25 Spr, +6% Nobility, -3% Exh)."
			else:
				_spend_or_grant(state, pf, emp, -50.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 5.0)
				_adjust_neutral_relations(state, pf, 6)
				DiplomacySystemType.adjust_war_exhaustion(state, pf, -4.0)
				return "Shared degraded beacon spec (-50 Cr, +6 Neutral Rel, +5% Merchants, -4% Exh)."
		else:
			var br_gr: Dictionary = BuResType.ensure_empire_bures(state, pf)
			br_gr["rp_bank"] = float(br_gr.get("rp_bank", 0.0)) + 35.0
			if cid == "combat_rollout":
				_spend_or_grant(state, pf, emp, 200.0, 0.0, 75.0, 55)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 8.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 5.0)
				grant_empire_relic(state, {"id": "ghost_rider_c3i", "name": "Ghost Rider C3I Network", "desc": "Fleet-wide FTL recon drone telemetry doctrine.", "combat_mult": 1.05, "research_mult": 1.05})
				return "Deployed Ghost Rider combat network (+200 Cr, +75 Msl, +35 RP, +5% Combat/Research Relic)."
			else:
				_spend_or_grant(state, pf, emp, 360.0, 70.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 8.0)
				_adjust_neutral_relations(state, pf, 5)
				DiplomacySystemType.adjust_war_exhaustion(state, pf, -5.0)
				grant_empire_relic(state, {"id": "ghost_rider_beacons", "name": "Hyper-Beacon Commercial Grid", "desc": "Licensed civilian FTL navigation relays.", "econ_mult": 1.06, "research_mult": 1.05})
				return "Licensed Ghost Rider hyper-beacon tech (+360 Cr, +70 Spr, +35 RP, +6% Econ/+5% Research Relic)."

	elif arc_id == "talbott_annexation_crisis":
		if act == 1:
			if cid == "back_annexation":
				_spend_or_grant(state, pf, emp, -120.0)
				SolarianCrisisType.adjust_pressure(state, 12.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 7.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 5.0)
				return "Endorsed Talbott Constitutional Annexation (-120 Cr, +12% OFS Pressure, +7% Public)."
			elif cid == "trade_protectorate":
				_spend_or_grant(state, pf, emp, -60.0)
				SolarianCrisisType.adjust_pressure(state, 4.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 6.0)
				return "Proposed Talbott Trade Protectorate (-60 Cr, +4% OFS Pressure, +6% Merchants)."
			else:
				SolarianCrisisType.adjust_pressure(state, -8.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 4.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", -5.0)
				return "Deferred Talbott petition (-8% OFS Pressure, +4% Nobility, -5% Public)."
		elif act == 2:
			if cid == "hold_lynx":
				_spend_or_grant(state, pf, emp, -100.0, 0.0, -35.0)
				SolarianCrisisType.adjust_pressure(state, 10.0)
				SolarianCrisisType.record_incursion_repelled(state)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 8.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 6.0)
				return "Podnought wall held Lynx against SLN (-100 Cr, -35 Msl, +10% OFS Pressure, +8% Admiralty)."
			elif cid == "old_chicago_backchannel":
				_spend_or_grant(state, pf, emp, -110.0)
				SolarianCrisisType.adjust_pressure(state, -12.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 5.0)
				_adjust_neutral_relations(state, pf, 4)
				return "Opened Old Chicago back-channel (-110 Cr, -12% OFS Pressure, +5% Merchants)."
			else:
				_spend_or_grant(state, pf, emp, 140.0)
				SolarianCrisisType.adjust_pressure(state, -14.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", -6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 4.0)
				return "Granted temporary OFS inspection (+140 Cr, -14% OFS Pressure, -6% Admiralty)."
		else:
			var sid_tb: String = str(ev.get("system_id", ""))
			if cid == "ratify_quadrant":
				_spend_or_grant(state, pf, emp, 220.0, 0.0, 60.0)
				SolarianCrisisType.adjust_pressure(state, 8.0)
				SolarianCrisisType.set_talbott_status(state, "annexed")
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 7.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 7.0)
				apply_system_modifier(state, sid_tb, {"id": "talbott_quadrant_charter", "name": "Talbott Quadrant Integration", "desc": "Constitutional Star Empire quadrant and naval base.", "econ_mult": 1.10, "msl_mult": 1.08})
				return "Ratified Talbott Quadrant Charter (+220 Cr, +60 Msl, +8% OFS, permanent +10% Econ/+8% Msl)."
			else:
				_spend_or_grant(state, pf, emp, 340.0, 50.0)
				SolarianCrisisType.adjust_pressure(state, -10.0)
				SolarianCrisisType.set_talbott_status(state, "protectorate")
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 8.0)
				apply_system_modifier(state, sid_tb, {"id": "lynx_free_port", "name": "Lynx Free-Port Charter", "desc": "High-volume Verge terminus trade hub.", "econ_mult": 1.12})
				return "Signed Lynx Free-Port Accord (+340 Cr, +50 Spr, -10% OFS, permanent +12% System Econ)."

	elif arc_id == "grand_alliance_summit":
		if act == 1:
			if cid == "host_summit":
				_spend_or_grant(state, pf, emp, -130.0)
				_adjust_neutral_relations(state, pf, 8)
				SolarianCrisisType.adjust_pressure(state, -8.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				return "Hosted Tri-Empire Strategic Summit (-130 Cr, +8 Neutral Rel, -8% OFS Pressure)."
			elif cid == "bilateral_liaison":
				_spend_or_grant(state, pf, emp, -70.0)
				_adjust_neutral_relations(state, pf, 4)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 5.0)
				return "Dispatched naval intelligence liaisons (-70 Cr, +4 Neutral Rel, +5% Nobility)."
			else:
				_spend_or_grant(state, pf, emp, 120.0)
				SolarianCrisisType.adjust_pressure(state, 6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 5.0)
				_adjust_neutral_relations(state, pf, -5)
				return "Declined coalition talks (+120 Cr, +6% OFS Pressure, -5 Neutral Rel)."
		elif act == 2:
			if cid == "share_telemetry":
				_spend_or_grant(state, pf, emp, -90.0, -25.0)
				_adjust_neutral_relations(state, pf, 10)
				SolarianCrisisType.adjust_pressure(state, -8.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				return "Shared joint podnought & sensor telemetry (-90 Cr, -25 Spr, +10 Neutral Rel, -8% OFS)."
			elif cid == "convoy_escort_pact":
				_spend_or_grant(state, pf, emp, -80.0)
				_adjust_neutral_relations(state, pf, 6)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 6.0)
				return "Signed mutual convoy escort protocol (-80 Cr, +6 Neutral Rel, +6% Merchants)."
			else:
				_spend_or_grant(state, pf, emp, 110.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 5.0)
				_adjust_neutral_relations(state, pf, -4)
				return "Kept BuRes designs classified (+110 Cr, +5% Admiralty, -4 Neutral Rel)."
		else:
			if cid == "sign_grand_alliance":
				_spend_or_grant(state, pf, emp, 240.0, 0.0, 70.0)
				SolarianCrisisType.adjust_pressure(state, -12.0)
				_adjust_neutral_relations(state, pf, 10)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 7.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 7.0)
				grant_empire_relic(state, {"id": "grand_alliance_standard", "name": "Grand Alliance Naval Standard", "desc": "Joint coalition fire-control, telemetry, and logistics protocol.", "combat_mult": 1.05, "research_mult": 1.05})
				return "Ratified Grand Alliance Charter (+240 Cr, +70 Msl, -12% OFS, +5% Combat/Research Relic)."
			else:
				_spend_or_grant(state, pf, emp, 360.0, 60.0)
				SolarianCrisisType.adjust_pressure(state, -8.0)
				_adjust_neutral_relations(state, pf, 6)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 8.0)
				grant_empire_relic(state, {"id": "verge_commercial_entente", "name": "Verge Commercial Entente", "desc": "Multi-empire merchant protection and spares exchange.", "econ_mult": 1.06, "spares_mult": 1.06})
				return "Signed Verge Commercial Entente (+360 Cr, +60 Spr, -8% OFS, +6% Econ/Spares Relic)."

	else:
		# junction_disruption
		if act == 1:
			if cid == "bures_survey":
				_spend_or_grant(state, pf, emp, -130.0, -30.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 10.0)
				return "Deployed BuRes grav-survey tenders (-130 Cr, -30 Spr, +6% Admiralty)."
			elif cid == "naval_pickets":
				_spend_or_grant(state, pf, emp, -90.0, 0.0, -25.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 5.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 4.0)
				return "Doubled detour picket escorts (-90 Cr, -25 Msl, +5% Merchants)."
			else:
				_spend_or_grant(state, pf, emp, 150.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", -5.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "merchants", -6.0)
				return "Imposed emergency priority tolls (+150 Cr, -5% Merchants)."
		elif act == 2:
			if cid == "stabilize_net":
				_spend_or_grant(state, pf, emp, -110.0, -40.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 6.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "nobility", 8.0)
				return "Overhauled grav-beacon array (-110 Cr, -40 Spr, +6% Merchants)."
			elif cid == "sweep_detour":
				_spend_or_grant(state, pf, emp, 70.0, 0.0, -25.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", 8.0)
				return "Swept detour raiders (+70 Cr net, -25 Msl, +6% Admiralty)."
			else:
				_spend_or_grant(state, pf, emp, -120.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 7.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 5.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "merchants", 6.0)
				return "Rebated stranded freighters (-120 Cr, +7% Merchants, +5% Public)."
		else:
			var sid_jd: String = str(ev.get("system_id", ""))
			if cid == "publish_charts":
				_spend_or_grant(state, pf, emp, 260.0, 60.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 7.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 5.0)
				apply_system_modifier(state, sid_jd, {"id": "open_astrogation_charts", "name": "Charted Safe Vectors", "desc": "Mapped grav-shear corridors boosting freight transit.", "econ_mult": 1.10})
				return "Published Open Astrogation Charts (+260 Cr, +60 Spr, permanent +10% System Econ)."
			else:
				_spend_or_grant(state, pf, emp, 180.0, 0.0, 60.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 7.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 8.0)
				apply_system_modifier(state, sid_jd, {"id": "classified_approach_vectors", "name": "Classified Approach Vectors", "desc": "Encrypted military transit lanes around the grav-shear.", "sensor_bonus": 0.12, "msl_mult": 1.08})
				return "Classified Military Approach Vectors (+180 Cr, +60 Msl, permanent +12% Sensors / +8% Msl)."
