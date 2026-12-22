extends RefCounted

# Engineering ships (minefields/satellites) + Build 99 Engineer Abilities:
# Emergency Overthrust (+25%..+50% speed/accel with impeller burnout risk) and
# Priority Impeller Repair (+2 to impeller DC rolls, -1 to non-drive DC rolls).
# Moved out of playtest.gd (Build 80); expanded in Build 99.

const OVERTHRUST_BOOST := {"POOR": 1.25, "AVG": 1.35, "VETERAN": 1.45, "ELITE": 1.50}
const OVERTHRUST_TURN_BOOST := {"POOR": 1.15, "AVG": 1.20, "VETERAN": 1.25, "ELITE": 1.30}
const OVERTHRUST_RISK_PCT := {"POOR": 30, "AVG": 20, "VETERAN": 10, "ELITE": 5}
const OVERTHRUST_STREAK_RISK_PER_CYCLE := 10
const DRIVE_PRIORITY_BONUS := 2
const DRIVE_PRIORITY_OTHER_PENALTY := -1
# Build 252: 5-way Damage Control Priority focus (generalizes Build 99 Drive DC).
const DC_PRIORITIES := ["balanced", "drive", "sidewalls", "weapons", "sensors"]
const DC_PRIORITY_DEFS := {
	"balanced": {"label": "Balanced", "chip": "", "desc": "Standard damage control priority order across all damaged systems."},
	"drive": {"label": "Drive & Impeller", "chip": "DC: DRIVE", "desc": "Prioritize impeller nodes and thrusters (+2 repair roll, -1 other systems)."},
	"sidewalls": {"label": "Sidewalls", "chip": "DC: SIDEWALL", "desc": "Prioritize damaged sidewall emitters (+2 repair roll, -1 other systems)."},
	"weapons": {"label": "Weapons & FC", "chip": "DC: WEAPONS", "desc": "Prioritize launchers, beams, fire control, and CIC (+2 repair roll, -1 other systems)."},
	"sensors": {"label": "Sensors & EW", "chip": "DC: SENSORS", "desc": "Prioritize ECM, CM, PD, bridge, and comms (+2 repair roll, -1 others) and scrub 5s off EW sensor fouling each cycle."},
}
# Build 267: Battle-Damage Triage & Emergency DC Surge
const DC_TRIAGE_MODES := ["standard", "stabilize", "surge"]
const DC_SURGE_STAMINA_COST := 12.0
const DC_SURGE_MIN_STAMINA := 25.0
const DC_STABILIZE_RIG_EXTEND := 3
const DC_STABILIZE_MAX_EXTEND := 6

var g: Control
func _init(host: Control) -> void:
	g = host


func _is_engineering(s: Dictionary) -> bool:
	return bool(s["data"].get("engineering", false))


func _assign_engineering_stores() -> void:
	for side_ships in [g.friendlies, g.hostiles]:
		var has_eng = false
		for s in side_ships:
			if _is_engineering(s):
				has_eng = true
				break
		if not has_eng:
			if side_ships == g.friendlies and not g.friendlies.is_empty():
				g._log("[color=gray]No engineering ship in your fleet: every ship carries its old %d minefield%s and %d satellite%s for now.[/color]" % [g.MINES_PER_SHIP, "" if g.MINES_PER_SHIP == 1 else "s", g.SATS_PER_SHIP, "" if g.SATS_PER_SHIP == 1 else "s"])
			continue
		for s in side_ships:
			if _is_engineering(s):
				s["mines_left"] = int(s["data"].get("mines", g.ENG_MINES))
				s["sats_left"] = int(s["data"].get("satellites", g.ENG_SATS))
			else:
				s["mines_left"] = 0
				s["sats_left"] = 0
		if side_ships == g.friendlies:
			var parts = PackedStringArray()
			for s in side_ships:
				if _is_engineering(s):
					parts.append("%s (%d minefields, %d satellites)" % [s["name"], int(s["mines_left"]), int(s["sats_left"])])
			g._log("[color=gray]Engineering ships: %s. The battle line carries no mines or satellites.[/color]" % ", ".join(parts))


static func overthrust_factor(ship: Dictionary, eng_grade: String = "AVG") -> float:
	if not bool(ship.get("overthrust", false)):
		return 1.0
	return float(OVERTHRUST_BOOST.get(eng_grade, 1.35))


static func overthrust_turn_factor(ship: Dictionary, eng_grade: String = "AVG") -> float:
	if not bool(ship.get("overthrust", false)):
		return 1.0
	return float(OVERTHRUST_TURN_BOOST.get(eng_grade, 1.20))


static func overthrust_burnout_chance(eng_grade: String = "AVG", streak: int = 0) -> int:
	return clampi(int(OVERTHRUST_RISK_PCT.get(eng_grade, 20)) + maxi(0, streak) * OVERTHRUST_STREAK_RISK_PER_CYCLE, 5, 85)


static func dc_priority(ship: Dictionary) -> String:
	var p: String = str(ship.get("dc_priority", ""))
	if DC_PRIORITY_DEFS.has(p):
		return p
	return "drive" if bool(ship.get("eng_priority_drive", false)) else "balanced"


static func dc_priority_label(prio: String) -> String:
	var d: Dictionary = DC_PRIORITY_DEFS.get(prio, DC_PRIORITY_DEFS["balanced"]) as Dictionary
	return str(d.get("label", "Balanced"))


static func dc_priority_chip(prio: String) -> String:
	var d: Dictionary = DC_PRIORITY_DEFS.get(prio, DC_PRIORITY_DEFS["balanced"]) as Dictionary
	return str(d.get("chip", ""))


static func is_impeller_repair(key: String) -> bool:
	return key == "code:fwd" or key == "code:aft" or key == "code:2fwd" or key == "code:2aft" 		or key.begins_with("code:fwd:") or key.begins_with("code:aft:") 		or key.begins_with("code:2fwd:") or key.begins_with("code:2aft:")


static func matches_dc_priority(prio: String, key: String) -> bool:
	match prio:
		"drive":
			return is_impeller_repair(key) or key == "code:piv" or key == "code:rol" 				or key.begins_with("code:piv:") or key.begins_with("code:rol:")
		"sidewalls":
			return key.begins_with("sdwl:")
		"weapons":
			return key.begins_with("tube:") or key.begins_with("beam:") 				or key == "code:fcon" or key.begins_with("code:fcon:") 				or key == "code:CIC" or key.begins_with("code:CIC:")
		"sensors":
			return key == "code:ECM" or key.begins_with("code:ECM:") 				or key == "code:CM" or key.begins_with("code:CM:") 				or key == "code:PD" or key.begins_with("code:PD:") 				or key == "code:com" or key.begins_with("code:com:") 				or key == "code:brg" or key.begins_with("code:brg:")
	return false


static func dc_priority_mod(ship: Dictionary, repair_key: String) -> int:
	var prio: String = dc_priority(ship)
	if prio == "balanced":
		return 0
	return DRIVE_PRIORITY_BONUS if matches_dc_priority(prio, repair_key) else DRIVE_PRIORITY_OTHER_PENALTY


static func impeller_dc_mod(ship: Dictionary, repair_key: String) -> int:
	return dc_priority_mod(ship, repair_key)


static func dc_triage_mode(ship: Dictionary) -> String:
	var m: String = str(ship.get("dc_triage_mode", "standard")).strip_edges().to_lower()
	return m if DC_TRIAGE_MODES.has(m) else "standard"


static func dc_triage_label(mode: String) -> String:
	match mode:
		"stabilize":
			return "Stabilize & Reinforce"
		"surge":
			return "All-Hands DC Surge"
	return "Standard"


static func dc_triage_party_bonus(ship: Dictionary, eng_grade: String = "AVG") -> int:
	if dc_triage_mode(ship) != "surge":
		return 0
	return 2 if (eng_grade == "VETERAN" or eng_grade == "ELITE") else 1


static func dc_triage_roll_mod(ship: Dictionary, repair_key: String) -> int:
	var mode: String = dc_triage_mode(ship)
	if mode == "surge":
		return 1
	if mode == "stabilize":
		if is_impeller_repair(repair_key) or repair_key.begins_with("sdwl:") or repair_key.begins_with("code:brg") or repair_key.begins_with("code:lif") or repair_key.begins_with("code:PD") or repair_key.begins_with("code:ECM") or repair_key.begins_with("code:CM"):
			return 1
		if repair_key.begins_with("tube:") or repair_key.begins_with("beam:") or repair_key.begins_with("code:fcon"):
			return -1
	return 0


static func dc_triage_mql_mod(ship: Dictionary) -> int:
	return 1 if dc_triage_mode(ship) == "surge" else 0


func _resolve_overthrust_burnout(s: Dictionary) -> void:
	if not bool(s.get("alive", false)):
		return
	if not bool(s.get("overthrust", false)):
		s["overthrust_streak"] = 0
		return
	var eng_g: String = str(g._grade(s, "ENG"))
	var streak: int = maxi(0, int(s.get("overthrust_streak", 0)))
	var risk: int = overthrust_burnout_chance(eng_g, streak)
	if g.damage_rng.randi_range(1, 100) <= risk:
		var code: String = "fwd" if g.damage_rng.randi_range(0, 1) == 0 else "aft"
		var dstate = g.DamageResolverType.ensure_state(s)
		dstate.record_hit(code, 0, 0)
		g._record_event("overthrust_burnout", {"ship_id": str(s["id"]), "node": code})
		if not g._is_hostile(s) or g.contact_manager.is_currently_detected("friendly", str(s["id"])):
			var stress_note: String = " (sustained thermal stress +%d%%)" % (streak * OVERTHRUST_STREAK_RISK_PER_CYCLE) if streak > 0 else ""
			g._log("[color=orange]%s's %s impeller node burns out under Emergency Overthrust%s![/color]" % [g._shown_name(s), "forward" if code == "fwd" else "aft", stress_note])
	else:
		g._xp(s, "ENG", 1)
	s["overthrust_streak"] = streak + 1
	s["overthrust"] = false


func _ai_manage_engineering() -> void:
	for s in g.hostiles:
		if not bool(s.get("alive", false)):
			continue
		var imp_frac: float = float(g._remaining_impeller_fraction(s))
		var sw_d: Dictionary = s.get("sidewall_lost", {}) as Dictionary
		var sw_lost_n: int = int(sw_d.get("port", 0)) + int(sw_d.get("starboard", 0))
		var fouled_now: bool = bool(g._sensors_fouled(s))
		var launchers_down: int = int(s.get("launchers_lost", 0))
		var prio: String = "balanced"
		if imp_frac < 0.85 or (bool(s.get("ai_withdraw", false)) and imp_frac < 0.99):
			prio = "drive"
		elif fouled_now:
			prio = "sensors"
		elif sw_lost_n >= 2:
			prio = "sidewalls"
		elif launchers_down >= 2:
			prio = "weapons"
		s["dc_priority"] = prio
		s["eng_priority_drive"] = (prio == "drive")
		var stam_ai: float = float(s.get("stamina", 100.0))
		var rigs_ai: Array = s.get("jury_rigs", []) as Array
		if (imp_frac < 0.55 or sw_lost_n >= 3) and stam_ai >= 45.0:
			s["dc_triage_mode"] = "surge"
		elif not rigs_ai.is_empty() and imp_frac < 0.85:
			s["dc_triage_mode"] = "stabilize"
		else:
			s["dc_triage_mode"] = "standard"
		var wants_boost: bool = (bool(s.get("ai_withdraw", false)) or bool(s.get("withdrawing", false))) and imp_frac > 0.35
		s["overthrust"] = wants_boost and not bool(s.get("coast", false))
