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


static func is_impeller_repair(key: String) -> bool:
	return key == "code:fwd" or key == "code:aft" or key == "code:2fwd" or key == "code:2aft"


static func impeller_dc_mod(ship: Dictionary, repair_key: String) -> int:
	if not bool(ship.get("eng_priority_drive", false)):
		return 0
	return DRIVE_PRIORITY_BONUS if is_impeller_repair(repair_key) else DRIVE_PRIORITY_OTHER_PENALTY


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
		s["eng_priority_drive"] = imp_frac < 0.99
		var wants_boost: bool = (bool(s.get("ai_withdraw", false)) or bool(s.get("withdrawing", false))) and imp_frac > 0.35
		s["overthrust"] = wants_boost and not bool(s.get("coast", false))
