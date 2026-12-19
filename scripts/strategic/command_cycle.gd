# Build 212: Pure 4X Command-Cycle WEGO Heartbeat & Batched Briefing State.
# Zero SceneTree/Control dependencies — fully JSON-serializable via StrategicState.
class_name CommandCycle
extends RefCounted

const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const GalacticEventsType = preload("res://scripts/strategic/galactic_events.gd")
const FlashpointOpsType = preload("res://scripts/strategic/flashpoint_ops.gd")
const OniSystemType = preload("res://scripts/strategic/oni_system.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

const CYCLE_SHORT_DAYS := 10.0
const CYCLE_MONTH_DAYS := 30.0
const MAX_BATCHED_ITEMS := 60

const VALID_CATEGORIES := ["combat", "intel", "research", "diplomacy", "logistics", "politics"]
const VALID_SEVERITIES := ["alert", "warn", "info"]
const HEAVY_HULL_POWER_THRESHOLD := 55.0


static func make_default() -> Dictionary:
	return {
		"cycle_number": 1,
		"active": false,
		"target_days": CYCLE_SHORT_DAYS,
		"remaining_days": 0.0,
		"start_day": 0.0,
		"start_date": "",
		"end_date": "",
		"halt_reason": "",
		"halt_detail": "",
		"batched_items": [],
		"briefing_pending": false,
		"last_briefing": {},
	}


static func ensure_state(st) -> Dictionary:
	if st == null:
		return make_default()
	if typeof(st.command_cycle) != TYPE_DICTIONARY or st.command_cycle.is_empty():
		st.command_cycle = make_default()
	var cc: Dictionary = st.command_cycle
	cc["cycle_number"] = maxi(1, int(cc.get("cycle_number", 1)))
	cc["active"] = bool(cc.get("active", false))
	cc["target_days"] = clampf(float(cc.get("target_days", CYCLE_SHORT_DAYS)), 1.0, CYCLE_MONTH_DAYS)
	cc["remaining_days"] = clampf(float(cc.get("remaining_days", 0.0)), 0.0, CYCLE_MONTH_DAYS)
	cc["start_day"] = maxf(0.0, float(cc.get("start_day", 0.0)))
	cc["start_date"] = str(cc.get("start_date", ""))
	cc["end_date"] = str(cc.get("end_date", ""))
	cc["halt_reason"] = str(cc.get("halt_reason", ""))
	cc["halt_detail"] = str(cc.get("halt_detail", ""))
	if not cc.has("batched_items") or typeof(cc["batched_items"]) != TYPE_ARRAY:
		cc["batched_items"] = []
	cc["briefing_pending"] = bool(cc.get("briefing_pending", false))
	if not cc.has("last_briefing") or typeof(cc["last_briefing"]) != TYPE_DICTIONARY:
		cc["last_briefing"] = {}
	return cc


static func start_cycle(st, duration_days: float) -> Dictionary:
	var cc: Dictionary = ensure_state(st)
	var dur: float = clampf(duration_days, 1.0, CYCLE_MONTH_DAYS)
	cc["active"] = true
	cc["target_days"] = dur
	cc["remaining_days"] = dur
	cc["start_day"] = maxf(0.0, float(st.day_float)) if st != null else 0.0
	cc["start_date"] = st.date_string() if st != null else ""
	cc["end_date"] = ""
	cc["halt_reason"] = ""
	cc["halt_detail"] = ""
	cc["batched_items"] = []
	cc["briefing_pending"] = false
	return cc


static func clamp_step_days(st, requested_dt: float) -> Dictionary:
	var cc: Dictionary = ensure_state(st)
	var rem: float = float(cc.get("remaining_days", 0.0))
	if not bool(cc.get("active", false)) or rem <= 0.0005:
		return {"dt": 0.0, "completed": true}
	var dt: float = clampf(requested_dt, 0.0, rem)
	return {"dt": dt, "completed": (rem - dt) <= 0.0005}


static func consume_step(st, actual_dt: float) -> bool:
	var cc: Dictionary = ensure_state(st)
	var rem: float = float(cc.get("remaining_days", 0.0))
	rem = maxf(0.0, rem - maxf(0.0, actual_dt))
	cc["remaining_days"] = rem
	return rem <= 0.0005


static func pause_mid_cycle(st, reason: String, detail: String = "") -> void:
	var cc: Dictionary = ensure_state(st)
	if not bool(cc.get("active", false)):
		return
	cc["halt_reason"] = reason
	cc["halt_detail"] = detail


static func is_mid_cycle(st) -> bool:
	if st == null:
		return false
	var cc: Dictionary = ensure_state(st)
	return bool(cc.get("active", false)) and float(cc.get("remaining_days", 0.0)) > 0.001


static func record_item(st, category: String, severity: String, title: String, detail: String, system_id: String = "", bureau_tab: String = "") -> void:
	var cc: Dictionary = ensure_state(st)
	var items: Array = cc["batched_items"]
	if items.size() >= MAX_BATCHED_ITEMS:
		return
	var cat: String = category if VALID_CATEGORIES.has(category) else "intel"
	var sev: String = severity if VALID_SEVERITIES.has(severity) else "info"
	var cur_day: int = int(floor(float(st.day_float))) if st != null else 0
	var cur_date: String = st.date_string() if st != null else ""
	for prev in items:
		if typeof(prev) != TYPE_DICTIONARY:
			continue
		var pd: Dictionary = prev
		if str(pd.get("category", "")) == cat and str(pd.get("title", "")) == title and int(pd.get("day", -1)) == cur_day and str(pd.get("detail", "")) == detail:
			return
	items.append({
		"day": cur_day,
		"date": cur_date,
		"category": cat,
		"severity": sev,
		"title": title,
		"detail": detail,
		"system_id": system_id,
		"bureau_tab": bureau_tab,
	})


static func _is_heavy_ship_class(st, cid: String) -> bool:
	if cid == "":
		return false
	if st != null:
		var lbl: String = str(st.class_label_for(cid)).to_upper()
		for tag in [" BC", " BB", " SD", " CLAC", " DN"]:
			if lbl.contains(tag):
				return true
		if st.CLASS_POWER.has(cid) and float(st.CLASS_POWER[cid]) >= HEAVY_HULL_POWER_THRESHOLD:
			return true
	return false


static func classify_system_alert_is_red(st, alrt: Dictionary) -> bool:
	if st == null or alrt.is_empty():
		return false
	var sid: String = str(alrt.get("system_id", ""))
	var pf: String = str(st.player_faction)
	var cap_sid: String = BuPersType.capital_of(st, pf)
	if sid != "" and cap_sid != "" and sid == cap_sid:
		return true
	var sys: Dictionary = st.systems.get(sid, {}) if sid != "" else {}
	if bool(sys.get("is_capital", false)) and str(sys.get("owner", "")) == pf:
		return true
	var fid: String = str(alrt.get("fleet_id", ""))
	if fid != "" and st.fleets.has(fid):
		var flt: Dictionary = st.fleets[fid]
		var ships: Array = flt.get("ships", [])
		if ships.size() >= 4:
			return true
		for sh in ships:
			if typeof(sh) != TYPE_DICTIONARY:
				continue
			var sd: Dictionary = sh
			var cid: String = str(sd.get("class_id", ""))
			if _is_heavy_ship_class(st, cid):
				return true
	var fac: String = str(alrt.get("faction", ""))
	if str(sys.get("owner", "")) == pf and fac != "" and fac != "pirates" and fac != "raiders" and fac != "neutral":
		return true
	return false


static func event_sig(ev: Dictionary) -> String:
	return "%s|%s|%s" % [str(ev.get("day", 0)), str(ev.get("date", "")), str(ev.get("text", ""))]


static func _guess_system_id_from_text(st, txt: String) -> String:
	if st == null or txt == "":
		return ""
	for sid in st.systems.keys():
		var sys: Dictionary = st.systems[sid]
		var sn: String = str(sys.get("name", ""))
		if sn.length() >= 3 and txt.contains(sn):
			return str(sid)
	return ""


static func ingest_new_logs(st, prev_head_sig: String) -> Dictionary:
	var out := {"war_declared": false, "war_detail": ""}
	if st == null or st.events_log.is_empty():
		return out
	var fresh: Array = []
	var max_scan: int = mini(30, st.events_log.size())
	for i in range(max_scan):
		var raw_ev = st.events_log[i]
		if typeof(raw_ev) != TYPE_DICTIONARY:
			continue
		var ev: Dictionary = raw_ev
		var sig: String = event_sig(ev)
		if prev_head_sig != "" and sig == prev_head_sig:
			break
		fresh.append(ev)
	# Process oldest-to-newest so briefing reads chronologically
	for j in range(fresh.size() - 1, -1, -1):
		var ev: Dictionary = fresh[j]
		var kind: String = str(ev.get("kind", "info"))
		var txt: String = str(ev.get("text", ""))
		var tl: String = txt.to_lower()
		if txt == "":
			continue
		if tl.contains("detachment rejoined") or tl.begins_with("autonomous ") or tl.contains("autonomous interdict") or tl.contains("autonomous scout") or tl.contains("autonomous patrol"):
			if not GameSettingsType.is_dispatch_category_enabled("detachments"):
				continue
		if kind == "move" and not tl.contains("discovered") and not tl.contains("pirate base") and not tl.contains("intercept") and not tl.contains("autonomous") and not tl.contains("detachment rejoined") and not tl.contains("scout report"):
			continue
		if tl.contains("merchant") and tl.contains("docked"):
			continue
		if (tl.contains("monthly") or tl.contains("upkeep")) and not tl.contains("crisis") and not tl.contains("austerity") and not tl.contains("deficit"):
			continue
		var sys_id: String = _guess_system_id_from_text(st, txt)
		if tl.contains("declared war") or tl.contains("war declared") or tl.contains("state of war"):
			out["war_declared"] = true
			out["war_detail"] = txt
			record_item(st, "diplomacy", "alert", "War Declaration", txt, sys_id, "diplomacy")
			continue
		var cat: String = "intel"
		var sev: String = "info"
		var title: String = "Admiralty Notice"
		var tab: String = ""
		if tl.contains("bures") or tl.contains("breakthrough") or tl.contains("research"):
			cat = "research"
			sev = "info"
			title = "BuRes Research"
			tab = "bures"
		elif tl.contains("commission") or tl.contains("shipyard") or tl.contains("drydock") or tl.contains("overhaul") or tl.contains("refit") or tl.contains("claim"):
			cat = "logistics"
			sev = "info"
			title = "BuShips / Frontier"
			tab = "buships"
		elif tl.contains("convoy") or tl.contains("rearm") or tl.contains("bulog") or tl.contains("depot") or tl.contains("austerity") or tl.contains("budget") or tl.contains("deficit") or tl.contains("crisis"):
			cat = "logistics"
			sev = "warn" if (tl.contains("austerity") or tl.contains("deficit") or tl.contains("crisis") or tl.contains("ambush")) else "info"
			title = "Logistics & Budget"
			tab = "budget" if (tl.contains("budget") or tl.contains("austerity") or tl.contains("deficit")) else "bulog"
		elif tl.contains("treaty") or tl.contains("alliance") or tl.contains("peace") or tl.contains("ceasefire") or tl.contains("truce") or tl.contains("diploma") or tl.contains("envoy") or tl.contains("polity") or tl.contains("pow"):
			cat = "diplomacy"
			sev = "warn" if kind == "alert" else "info"
			title = "Diplomacy & Statecraft"
			tab = "diplomacy"
		elif tl.contains("mandate") or tl.contains("parliament") or tl.contains("committee") or tl.contains("faction") or tl.contains("approval") or tl.contains("scandal"):
			cat = "politics"
			sev = "warn" if kind == "alert" else "info"
			title = "Domestic Politics"
			tab = "diplomacy"
		elif tl.contains("autonomous interdict"):
			cat = "combat"
			sev = "warn"
			title = "Autonomous Interdiction"
		elif tl.contains("autonomous scout") or tl.contains("scout report") or tl.contains("detachment rejoined") or tl.contains("autonomous patrol"):
			cat = "intel" if tl.contains("scout") else "logistics"
			sev = "info"
			title = "Detached Task Force"
		elif tl.contains("oni") or tl.contains("dossier") or tl.contains("courier") or tl.contains("messenger") or tl.contains("hack") or tl.contains("false flag") or tl.contains("discovered") or tl.contains("pirate base"):
			cat = "intel"
			sev = "warn" if (kind == "alert" or tl.contains("blown") or tl.contains("captured")) else "info"
			title = "ONI & Reconnaissance"
			tab = "oni"
		elif kind == "alert" or kind == "combat" or tl.contains("raid") or tl.contains("blockade") or tl.contains("siege") or tl.contains("pirate") or tl.contains("attack") or tl.contains("prospector") or tl.contains("mine"):
			cat = "combat"
			sev = "warn"
			title = "Fleet & Sector Alert"
		elif tl.contains("officer") or tl.contains("bupers") or tl.contains("graduat") or tl.contains("promoted") or tl.contains("shakedown"):
			cat = "politics"
			sev = "info"
			title = "BuPers Personnel"
			tab = "bupers"
		record_item(st, cat, sev, title, txt, sys_id, tab)
	return out


static func _compute_counts(st, items: Array) -> Dictionary:
	var counts := {
		"combat": 0,
		"intel": 0,
		"research": 0,
		"diplomacy": 0,
		"logistics": 0,
		"politics": 0,
		"pending_galactic_event": false,
		"pending_flashpoint": false,
		"pending_diplo_inbox": 0,
		"unread_oni_dossiers": false,
		"research_count": 0,
	}
	for it in items:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = it
		var cat: String = str(d.get("category", "intel"))
		if counts.has(cat):
			counts[cat] = int(counts[cat]) + 1
	counts["research_count"] = int(counts["research"])
	if st != null:
		counts["pending_galactic_event"] = GalacticEventsType.has_pending_decision(st)
		counts["pending_flashpoint"] = FlashpointOpsType.has_active_flashpoint(st)
		counts["pending_diplo_inbox"] = st.diplomatic_inbox.size()
		var oni_d: Dictionary = OniSystemType.ensure_oni(st)
		counts["unread_oni_dossiers"] = bool(oni_d.get("dossier_unread", false))
	return counts


static func finish_cycle(st, reason: String = "complete", detail: String = "") -> Dictionary:
	var cc: Dictionary = ensure_state(st)
	var items_copy: Array = (cc["batched_items"] as Array).duplicate(true)
	var end_dt: String = st.date_string() if st != null else ""
	var start_d: float = float(cc.get("start_day", 0.0))
	var cur_d: float = float(st.day_float) if st != null else start_d
	var briefing := {
		"cycle_number": int(cc.get("cycle_number", 1)),
		"start_date": str(cc.get("start_date", end_dt)),
		"end_date": end_dt,
		"days_elapsed": maxf(0.0, cur_d - start_d),
		"halt_reason": reason,
		"halt_detail": detail,
		"items": items_copy,
		"counts": _compute_counts(st, items_copy),
	}
	cc["active"] = false
	cc["remaining_days"] = 0.0
	cc["end_date"] = end_dt
	cc["halt_reason"] = reason
	cc["halt_detail"] = detail
	cc["last_briefing"] = briefing.duplicate(true)
	cc["briefing_pending"] = (reason == "complete")
	if reason == "complete":
		cc["cycle_number"] = maxi(1, int(cc["cycle_number"]) + 1)
	return briefing


static func _sanitize_items(raw_items) -> Array:
	var out: Array = []
	if typeof(raw_items) != TYPE_ARRAY:
		return out
	for raw_it in (raw_items as Array):
		if typeof(raw_it) != TYPE_DICTIONARY:
			continue
		if out.size() >= MAX_BATCHED_ITEMS:
			break
		var d: Dictionary = raw_it
		var cat: String = str(d.get("category", "intel"))
		if not VALID_CATEGORIES.has(cat):
			cat = "intel"
		var sev: String = str(d.get("severity", "info"))
		if not VALID_SEVERITIES.has(sev):
			sev = "info"
		out.append({
			"day": maxi(0, int(d.get("day", 0))),
			"date": str(d.get("date", "")),
			"category": cat,
			"severity": sev,
			"title": str(d.get("title", "")),
			"detail": str(d.get("detail", "")),
			"system_id": str(d.get("system_id", "")),
			"bureau_tab": str(d.get("bureau_tab", "")),
		})
	return out


static func _sanitize_briefing(raw) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY or (raw as Dictionary).is_empty():
		return {}
	var b: Dictionary = raw
	var items: Array = _sanitize_items(b.get("items", []))
	var raw_c = b.get("counts", {})
	var c_dict: Dictionary = (raw_c as Dictionary).duplicate(true) if typeof(raw_c) == TYPE_DICTIONARY else {}
	return {
		"cycle_number": maxi(1, int(b.get("cycle_number", 1))),
		"start_date": str(b.get("start_date", "")),
		"end_date": str(b.get("end_date", "")),
		"days_elapsed": clampf(float(b.get("days_elapsed", 0.0)), 0.0, CYCLE_MONTH_DAYS),
		"halt_reason": str(b.get("halt_reason", "")),
		"halt_detail": str(b.get("halt_detail", "")),
		"items": items,
		"counts": c_dict,
	}


static func serialize_dict(raw: Dictionary) -> Dictionary:
	var src: Dictionary = raw if not raw.is_empty() else make_default()
	return {
		"cycle_number": maxi(1, int(src.get("cycle_number", 1))),
		"active": bool(src.get("active", false)),
		"target_days": clampf(float(src.get("target_days", CYCLE_SHORT_DAYS)), 1.0, CYCLE_MONTH_DAYS),
		"remaining_days": clampf(float(src.get("remaining_days", 0.0)), 0.0, CYCLE_MONTH_DAYS),
		"start_day": maxf(0.0, float(src.get("start_day", 0.0))),
		"start_date": str(src.get("start_date", "")),
		"end_date": str(src.get("end_date", "")),
		"halt_reason": str(src.get("halt_reason", "")),
		"halt_detail": str(src.get("halt_detail", "")),
		"batched_items": _sanitize_items(src.get("batched_items", [])),
		"briefing_pending": bool(src.get("briefing_pending", false)),
		"last_briefing": _sanitize_briefing(src.get("last_briefing", {})),
	}


static func deserialize_dict(raw: Dictionary) -> Dictionary:
	if raw.is_empty():
		return make_default()
	return serialize_dict(raw)
