extends RefCounted

# Build 152: The Admiralty Chronicle — Slice D: Grounded 3-Act Galactic Events.
# Rare, multi-act Honorverse narrative arcs (max 1 active at a time, ~1 every 240–320d,
# first eligible around day 120). Each arc unfolds across Act I -> Act II -> Act III
# with concrete strategic, logistics, and Domestic Bloc loyalty/lean consequences,
# and records its ending in the permanent Admiralty Service Chronicle.

const SpotlightChronicleType = preload("res://scripts/strategic/spotlight_chronicle.gd")
const DomesticFactionsType = preload("res://scripts/strategic/domestic_factions.gd")

const FIRST_ELIGIBLE_DAY := 120.0
const COOLDOWN_MIN_DAYS := 240.0
const COOLDOWN_MAX_DAYS := 320.0
const ACT_GAP_MIN_DAYS := 55.0
const ACT_GAP_MAX_DAYS := 85.0
const ACT_RESPONSE_WINDOW_DAYS := 120.0

const ARC_DEFS := [
	{
		"arc_id": "torch_liberation",
		"title": "The Torch Slave-World Uprising",
		"short_title": "Torch Uprising",
		"preferred_systems": ["torch", "erewhon", "silesia", "sidemore"],
	},
	{
		"arc_id": "refugee_crisis",
		"title": "Frontier Refugee Armada",
		"short_title": "Refugee Armada",
		"preferred_systems": ["trevors_star", "basilisk", "marsh_drift", "hancock"],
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
]


static func active_event(state) -> Dictionary:
	if state == null:
		return {}
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var ev_v = ch.get("galactic_event", {})
	if typeof(ev_v) != TYPE_DICTIONARY:
		return {}
	var ev: Dictionary = ev_v
	if ev.is_empty() or str(ev.get("id", "")) == "":
		return {}
	return ev


static func has_pending_decision(state) -> bool:
	var ev: Dictionary = active_event(state)
	return (not ev.is_empty()) and bool(ev.get("awaiting_choice", false))


static func step_days(state, dt_days: float) -> void:
	if state == null or dt_days <= 0.0:
		return
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var ev: Dictionary = active_event(state)
	if not ev.is_empty():
		if bool(ev.get("awaiting_choice", false)):
			var rem: float = float(ev.get("days_left", ACT_RESPONSE_WINDOW_DAYS)) - dt_days
			ev["days_left"] = rem
			if rem <= 0.0:
				# Auto-pick the middle/cautious option on timeout so the arc never stalls
				var brief: Dictionary = get_act_brief(ev)
				var ch_list: Array = brief.get("choices", [])
				var fallback_id: String = "cautious"
				if not ch_list.is_empty():
					var last_c: Dictionary = ch_list[ch_list.size() - 1]
					fallback_id = str(last_c.get("id", "cautious"))
				choose_option(state, fallback_id, true)
				return
			ch["galactic_event"] = ev
			return
		# Waiting between acts
		if float(state.day_float) >= float(ev.get("next_act_day", 0.0)):
			ev["awaiting_choice"] = true
			ev["days_left"] = ACT_RESPONSE_WINDOW_DAYS
			ch["galactic_event"] = ev
			var act_num: int = int(ev.get("act", 2))
			var roman: String = _act_roman(act_num)
			state.add_log("GALACTIC EVENT (%s): %s escalates near %s — Admiralty decision required." % [
				roman, str(ev.get("title", "Crisis")), str(ev.get("system_name", "the Frontier"))], "politics")
		return

	# No active event: check spawn timer
	var next_day: float = float(ch.get("next_galactic_event_day", FIRST_ELIGIBLE_DAY))
	if float(state.day_float) >= next_day:
		_spawn_arc(state, ch)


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
	var fresh: Array = []
	for a_item in ARC_DEFS:
		var ad: Dictionary = a_item
		if not done_ids.has(str(ad["arc_id"])):
			fresh.append(ad)
	var pool: Array = fresh if not fresh.is_empty() else ARC_DEFS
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


static func _spawn_arc(state, ch: Dictionary) -> void:
	var ad: Dictionary = _pick_arc_def(state, ch)
	var sys_id: String = _pick_focal_system(state, ad.get("preferred_systems", []) as Array)
	if sys_id == "":
		ch["next_galactic_event_day"] = float(state.day_float) + 90.0
		return
	var sys: Dictionary = state.systems[sys_id]
	var sys_name: String = str(sys.get("name", sys_id))
	var eid: int = int(ch.get("next_galactic_event_id", 1))
	ch["next_galactic_event_id"] = eid + 1
	var ev: Dictionary = {
		"id": "ge_%d" % eid,
		"arc_id": str(ad["arc_id"]),
		"title": str(ad["title"]),
		"short_title": str(ad["short_title"]),
		"system_id": sys_id,
		"system_name": sys_name,
		"act": 1,
		"awaiting_choice": true,
		"days_left": ACT_RESPONSE_WINDOW_DAYS,
		"next_act_day": 0.0,
		"act1_choice": "",
		"act2_choice": "",
		"summary_log": [],
	}
	ch["galactic_event"] = ev
	state.add_log("GALACTIC EVENT (ACT I): %s breaks near %s — open the Galactic Event briefing on the Star Map." % [
		str(ev["title"]), sys_name], "politics")


static func get_act_brief(ev: Dictionary) -> Dictionary:
	var arc_id: String = str(ev.get("arc_id", "torch_liberation"))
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

	else:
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


static func choose_option(state, choice_id: String, timed_out: bool = false) -> Dictionary:
	if state == null:
		return {"ok": false, "msg": "No active campaign."}
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var ev: Dictionary = active_event(state)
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
	var note: String = _apply_choice_effects(state, pf, emp, arc_id, act, choice_id)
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
		ch["galactic_event"] = ev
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
	ch["galactic_event"] = {}
	ch["next_galactic_event_day"] = float(state.day_float) + float(state.rng.randf_range(COOLDOWN_MIN_DAYS, COOLDOWN_MAX_DAYS))
	var fin_msg: String = "GALACTIC EVENT CONCLUDED (%s)%s: %s" % [title_s, to_tag, note]
	state.add_log(fin_msg, "politics")
	return {"ok": true, "finished": true, "msg": fin_msg}


static func _spend_or_grant(emp: Dictionary, cr: float = 0.0, spr: float = 0.0, msl: float = 0.0, crew: int = 0) -> void:
	if cr != 0.0:
		emp["credits"] = maxf(0.0, float(emp.get("credits", 0.0)) + cr)
	if spr != 0.0:
		emp["spares"] = maxf(0.0, float(emp.get("spares", 0.0)) + spr)
	if msl != 0.0:
		emp["missiles"] = maxf(0.0, float(emp.get("missiles", 0.0)) + msl)
	if crew != 0:
		emp["crew_pool"] = maxi(0, int(emp.get("crew_pool", 0)) + crew)


static func _apply_choice_effects(state, pf: String, emp: Dictionary, arc_id: String, act: int, cid: String) -> String:
	if arc_id == "torch_liberation":
		if act == 1:
			if cid == "open_back":
				_spend_or_grant(emp, -160.0, -40.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", -3.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", 10.0)
				return "Openly recognized Torch rebels (-160 Cr, -40 Spr, +6% Public)."
			elif cid == "covert_aid":
				_spend_or_grant(emp, -90.0, -25.0)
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
				_spend_or_grant(emp, -120.0, 0.0, -35.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 5.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 4.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", 8.0)
				return "Declared anti-slaver picket corridor (-120 Cr, -35 Msl, +5% Admiralty)."
			elif cid == "sanctions":
				_spend_or_grant(emp, -60.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 4.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", -4.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "merchants", -8.0)
				return "Froze slaver-linked clearinghouses (-60 Cr, +4% Public, -4% Merchants)."
			else:
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 3.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", -3.0)
				return "Shadowed blockade with recon probes (+3% Merchants, -3% Public)."
		else:
			if cid == "naval_compact":
				_spend_or_grant(emp, 220.0, 0.0, 0.0, 95)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 4.0)
				return "Signed Torch Naval Compact (+220 Cr, +95 Crew, +6% Public, +4% Admiralty)."
			else:
				_spend_or_grant(emp, 320.0, 55.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 6.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "merchants", 10.0)
				return "Chartered Torch Free-Trade Port (+320 Cr, +55 Spr, +6% Merchants)."

	elif arc_id == "refugee_crisis":
		if act == 1:
			if cid == "full_relief":
				_spend_or_grant(emp, -140.0, -45.0, 0.0, 65)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 7.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", -8.0)
				return "Mobilized full BuLog relief (-140 Cr, -45 Spr, +65 Crew, +7% Public)."
			elif cid == "vetted_entry":
				_spend_or_grant(emp, -60.0, 0.0, 0.0, 35)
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
				_spend_or_grant(emp, -100.0, 70.0, 0.0, 55)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 5.0)
				return "Funded frontier yard apprenticeships (-100 Cr, +70 Spr, +55 Crew)."
			elif cid == "naval_enlist":
				_spend_or_grant(emp, -50.0, 0.0, 0.0, 110)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 4.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", 6.0)
				return "Fast-tracked spacer enlistments (-50 Cr, +110 Crew, +4% Admiralty)."
			else:
				_spend_or_grant(emp, -80.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 4.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", -3.0)
				return "Chartered outward relocation (-80 Cr, +4% Nobility, -3% Public)."
		else:
			if cid == "civic_charter":
				_spend_or_grant(emp, 180.0, 0.0, 0.0, 80)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 4.0)
				return "Granted Frontier Settlement Charter (+180 Cr, +80 Crew, +6% Public)."
			else:
				_spend_or_grant(emp, 280.0, 65.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 5.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 5.0)
				return "Integrated hulls into Reserve Convoy Pool (+280 Cr, +65 Spr)."

	elif arc_id == "solarian_intervention":
		if act == 1:
			if cid == "firm_pushback":
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 5.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", -3.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", 10.0)
				return "Rebuked OFS Commission (+6% Admiralty, +5% Public, -3% Merchants)."
			elif cid == "courteous_delay":
				_spend_or_grant(emp, -70.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 4.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 4.0)
				return "Stalled delegation in protocol (-70 Cr, +4% Nobility, +4% Merchants)."
			else:
				_spend_or_grant(emp, 160.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 5.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", -5.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "merchants", 8.0)
				return "Granted League shipping waivers (+160 Cr, +5% Merchants, -5% Admiralty)."
		elif act == 2:
			if cid == "show_flag":
				_spend_or_grant(emp, -80.0, 0.0, -20.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 7.0)
				DomesticFactionsType.adjust_bloc(state, pf, "nobility", 5.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "nobility", 8.0)
				return "Staged full-dress fleet review (-80 Cr, -20 Msl, +7% Admiralty)."
			elif cid == "commercial_counter":
				_spend_or_grant(emp, -90.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 6.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "merchants", -8.0)
				return "Rallied local cartels against tariffs (-90 Cr, +6% Merchants)."
			else:
				_spend_or_grant(emp, 120.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 4.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", -4.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", -6.0)
				return "Signed narrow liaison memorandum (+120 Cr, +4% Public, -4% Admiralty)."
		else:
			if cid == "sovereignty_doctrine":
				_spend_or_grant(emp, 200.0, 0.0, 50.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 5.0)
				return "Published Frontier Sovereignty Doctrine (+200 Cr, +50 Msl, +6% Admiralty)."
			else:
				_spend_or_grant(emp, 340.0, 40.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 7.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "merchants", 8.0)
				return "Locked in Bilateral Commercial Accord (+340 Cr, +40 Spr, +7% Merchants)."

	else:
		# junction_disruption
		if act == 1:
			if cid == "bures_survey":
				_spend_or_grant(emp, -130.0, -30.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 10.0)
				return "Deployed BuRes grav-survey tenders (-130 Cr, -30 Spr, +6% Admiralty)."
			elif cid == "naval_pickets":
				_spend_or_grant(emp, -90.0, 0.0, -25.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 5.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 4.0)
				return "Doubled detour picket escorts (-90 Cr, -25 Msl, +5% Merchants)."
			else:
				_spend_or_grant(emp, 150.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", -5.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "merchants", -6.0)
				return "Imposed emergency priority tolls (+150 Cr, -5% Merchants)."
		elif act == 2:
			if cid == "stabilize_net":
				_spend_or_grant(emp, -110.0, -40.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 6.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "nobility", 8.0)
				return "Overhauled grav-beacon array (-110 Cr, -40 Spr, +6% Merchants)."
			elif cid == "sweep_detour":
				_spend_or_grant(emp, 70.0, 0.0, -25.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 6.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "public", 8.0)
				return "Swept detour raiders (+70 Cr net, -25 Msl, +6% Admiralty)."
			else:
				_spend_or_grant(emp, -120.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 7.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 5.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "merchants", 6.0)
				return "Rebated stranded freighters (-120 Cr, +7% Merchants, +5% Public)."
		else:
			if cid == "publish_charts":
				_spend_or_grant(emp, 260.0, 60.0)
				DomesticFactionsType.adjust_bloc(state, pf, "merchants", 7.0)
				DomesticFactionsType.adjust_bloc(state, pf, "public", 5.0)
				return "Published Open Astrogation Charts (+260 Cr, +60 Spr, +7% Merchants)."
			else:
				_spend_or_grant(emp, 180.0, 0.0, 60.0)
				DomesticFactionsType.adjust_bloc(state, pf, "admiralty", 7.0)
				DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", 8.0)
				return "Classified Military Approach Vectors (+180 Cr, +60 Msl, +7% Admiralty)."
