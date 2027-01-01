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
# Build 413 (Packet 14): Active Station Overclocks ("Push the Crew")
const OVERCLOCK_COOLDOWN_S := 60.0
const OVERCLOCK_STAMINA_COST := 12.0
const OVERCLOCK_MIN_STAMINA := 18.0
const TAC_OC_DUR_S := 10.0
const EWO_OC_DUR_S := 8.0
const EWO_WHITEOUT_RANGE_HX := 25.0
const HELM_OC_DUR_S := 8.0
const ATO_OC_DUR_S := 15.0
const ENG_SHUNT_DUR_S := 15.0
const ENG_SHUNT_TARGETS := ["sidewalls", "beams", "drive"]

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


# ---------- Build 413 (Packet 14): Active Station Overclocks ----------

static func overclock_cd_left(ship: Dictionary, now_t: float) -> float:
	return maxf(0.0, float(ship.get("overclock_cd_until", 0.0)) - now_t)


static func tac_overclock_active(ship: Dictionary, now_t: float) -> bool:
	return float(ship.get("oc_tac_until", 0.0)) > now_t


static func tac_reload_mult(ship: Dictionary, now_t: float) -> float:
	return 0.60 if tac_overclock_active(ship, now_t) else 1.0


static func tac_overclock_mql(ship: Dictionary, now_t: float) -> int:
	return 1 if tac_overclock_active(ship, now_t) else 0


static func ewo_whiteout_active(ship: Dictionary, now_t: float) -> bool:
	return float(ship.get("oc_ewo_until", 0.0)) > now_t


static func helm_overclock_active(ship: Dictionary, now_t: float) -> bool:
	return float(ship.get("oc_helm_until", 0.0)) > now_t


static func helm_overclock_turn_mult(ship: Dictionary, now_t: float) -> float:
	return 2.0 if helm_overclock_active(ship, now_t) else 1.0


static func helm_overclock_roll_mult(ship: Dictionary, now_t: float) -> float:
	return 0.50 if helm_overclock_active(ship, now_t) else 1.0


static func ato_pd_overcharge_active(ship: Dictionary, now_t: float) -> bool:
	return int(ship.get("oc_ato_charges", 0)) > 0 and float(ship.get("oc_ato_until", 0.0)) > now_t


static func eng_shunt_mode(ship: Dictionary, now_t: float) -> String:
	if float(ship.get("oc_eng_until", 0.0)) <= now_t:
		return ""
	return str(ship.get("oc_eng_target", ""))


static func eng_shunt_accel_mult(ship: Dictionary, now_t: float) -> float:
	var mode: String = eng_shunt_mode(ship, now_t)
	if mode == "drive":
		return 1.35
	if mode == "sidewalls" or mode == "beams":
		return 0.85
	return 1.0


static func eng_shunt_beam_bonus(ship: Dictionary, now_t: float) -> int:
	var mode: String = eng_shunt_mode(ship, now_t)
	if mode == "beams":
		return 2
	if mode == "sidewalls" or mode == "drive":
		return -1
	return 0


static func eng_shunt_sidewall_shift(ship: Dictionary, now_t: float) -> int:
	var mode: String = eng_shunt_mode(ship, now_t)
	if mode == "sidewalls":
		return 1
	if mode == "beams" or mode == "drive":
		return -1
	return 0


static func active_overclock_tag(ship: Dictionary, now_t: float) -> String:
	if tac_overclock_active(ship, now_t):
		return "OC:TAC %.0fs" % maxf(1.0, float(ship.get("oc_tac_until", 0.0)) - now_t)
	if ewo_whiteout_active(ship, now_t):
		return "OC:EWO %.0fs" % maxf(1.0, float(ship.get("oc_ewo_until", 0.0)) - now_t)
	if helm_overclock_active(ship, now_t):
		return "OC:HELM %.0fs" % maxf(1.0, float(ship.get("oc_helm_until", 0.0)) - now_t)
	if ato_pd_overcharge_active(ship, now_t):
		return "OC:PD x1.8"
	var sm: String = eng_shunt_mode(ship, now_t)
	if not sm.is_empty():
		return "SHUNT:%s" % sm.substr(0, 3).to_upper()
	return ""


func trigger_station_overclock(s: Dictionary, kind: String, shunt_target: String = "") -> Dictionary:
	if s.is_empty() or not bool(s.get("alive", false)) or bool(s.get("struck", false)):
		return {"ok": false, "reason": "ship_unavailable"}
	var now_t: float = float(g.game_time)
	var cd_left: float = overclock_cd_left(s, now_t)
	if cd_left > 0.05:
		return {"ok": false, "reason": "cooldown", "cd_left": cd_left}
	var stam: float = float(s.get("stamina", 100.0))
	if stam < OVERCLOCK_MIN_STAMINA:
		return {"ok": false, "reason": "low_stamina", "stamina": stam}
	var k: String = kind.to_lower()
	var grade_key: String = {"tac": "TAC", "ewo": "EWO", "helm": "HELM", "ato": "ATO", "eng": "ENG"}.get(k, "TAC")
	var grade: String = str(g._grade(s, grade_key))
	var dur_scale: float = float({"POOR": 0.85, "AVG": 1.0, "VETERAN": 1.15, "ELITE": 1.25}.get(grade, 1.0))
	var risk_scale: float = float({"POOR": 1.35, "AVG": 1.0, "VETERAN": 0.65, "ELITE": 0.35}.get(grade, 1.0))
	s["stamina"] = maxf(0.0, stam - OVERCLOCK_STAMINA_COST)
	s["overclock_cd_until"] = now_t + OVERCLOCK_COOLDOWN_S
	var ship_name: String = str(s.get("name", "Ship"))
	var msg: String = ""
	match k:
		"tac":
			var dur: float = TAC_OC_DUR_S * dur_scale
			s["oc_tac_until"] = now_t + dur
			msg = "[color=#ffd27a]%s — TAC RAPID CYCLE (%.0fs): launcher reload -40%% (+1 MQL while pushed).[/color]" % [ship_name, dur]
		"ewo":
			var dur: float = EWO_OC_DUR_S * dur_scale
			s["oc_ewo_until"] = now_t + dur
			# Breaks stealth emissions immediately
			s["emcon"] = false
			s["silent_running"] = false
			var risk_pct: int = clampi(roundi(20.0 * risk_scale), 5, 35)
			var burned: bool = g.damage_rng.randi_range(1, 100) <= risk_pct
			if burned:
				var dstate = g.DamageResolverType.ensure_state(s)
				dstate.record_hit("ECM", 0, 0)
				msg = "[color=#ff9e66]%s — EWO BARRAGE WHITEOUT (%.0fs, +3 ECM in 25 hx) — emitter overload burned out an ECM node![/color]" % [ship_name, dur]
			else:
				msg = "[color=#7ee8ff]%s — EWO BARRAGE WHITEOUT (%.0fs): +3 terminal ECM blanket across 25 hx (stealth broken).[/color]" % [ship_name, dur]
		"helm":
			var dur: float = HELM_OC_DUR_S * dur_scale
			s["oc_helm_until"] = now_t + dur
			# Halve any in-progress wedge roll timer immediately
			if float(s.get("wedge_roll_left", 0.0)) > 0.0:
				s["wedge_roll_left"] = float(s["wedge_roll_left"]) * 0.5
			var risk_pct: int = clampi(roundi(10.0 * risk_scale), 3, 20)
			if g.damage_rng.randi_range(1, 100) <= risk_pct:
				var node_code: String = "fwd" if g.damage_rng.randi_range(0, 1) == 0 else "aft"
				var dstate = g.DamageResolverType.ensure_state(s)
				dstate.record_hit(node_code, 0, 0)
				msg = "[color=#ff9e66]%s — HELM SNAP-ROLL (%.0fs, 2x turn / 0.5x roll) — thermal spike damaged %s impeller![/color]" % [ship_name, dur, node_code]
			else:
				msg = "[color=#9ef0b8]%s — HELM SNAP-ROLL (%.0fs): wedge roll halved, 2.0x drift-pivot rate.[/color]" % [ship_name, dur]
		"ato":
			var dur: float = ATO_OC_DUR_S * dur_scale
			s["oc_ato_until"] = now_t + dur
			s["oc_ato_charges"] = 1
			msg = "[color=#7ee8ff]%s — ATO PD OVERCHARGE: next point-defense intercept at 1.8x power (2x mount cooldown after).[/color]" % ship_name
		"eng":
			var tgt: String = shunt_target.to_lower()
			if not ENG_SHUNT_TARGETS.has(tgt):
				tgt = "sidewalls"
			var dur: float = ENG_SHUNT_DUR_S * dur_scale
			s["oc_eng_until"] = now_t + dur
			s["oc_eng_target"] = tgt
			s["eng_shunt_sw_shift"] = eng_shunt_sidewall_shift(s, now_t)
			var detail: String = "Sidewalls +1 / Beams -1, Drive -15%" if tgt == "sidewalls" else ("Beams +2 / Sidewalls -1, Drive -15%" if tgt == "beams" else "Drive +35% / Sidewalls -1, Beams -1")
			msg = "[color=#ffd27a]%s — ENG POWER SHUNT [%s] (%.0fs): %s.[/color]" % [ship_name, tgt.to_upper(), dur, detail]
		_:
			return {"ok": false, "reason": "unknown_kind"}
	g._xp(s, grade_key, 1)
	g._record_event("station_overclock", {"ship_id": str(s.get("id", "")), "kind": k, "target": shunt_target})
	g._log(msg)
	return {"ok": true, "kind": k, "target": shunt_target, "msg": msg}
