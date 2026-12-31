# Build 393 (Roadmap #2, Phase 2): Tactical Mutiny, Bridge-Fight Takeover,
# Spy Missile-Redirection Signal, Boarding Retake & Defector Handling.
# Pure RefCounted combat-ops module using the host-reference pattern (`var g: Control`).
class_name MutinyOps
extends RefCounted

const LightSpeedType = preload("res://scripts/combat/light_speed.gd")

const BRIDGE_FIGHT_DURATION_S := 30.0
const MUTINY_HIGHLIGHT_COLOR := Color(1.0, 0.92, 0.32)
const BRIDGE_FIGHT_COLOR := Color(1.0, 0.56, 0.18)
const DEFECTOR_COLOR := Color(1.0, 0.22, 0.32)
const RETAKEN_COLOR := Color(0.55, 0.88, 1.0)

var g: Control


func _init(host: Control) -> void:
	g = host


static func is_mutinous(s: Dictionary) -> bool:
	return str(s.get("mutiny_state", "")) != ""


static func is_player_locked(s: Dictionary) -> bool:
	var ms: String = str(s.get("mutiny_state", ""))
	return ms == "simple_mutiny" or ms == "bridge_fight" or ms == "defected" or ms == "retaken"


static func is_boardable_mutineer(s: Dictionary) -> bool:
	var ms: String = str(s.get("mutiny_state", ""))
	return bool(s.get("alive", false)) and (ms == "bridge_fight" or ms == "defected")


static func color_override_for(s: Dictionary) -> Color:
	var ms: String = str(s.get("mutiny_state", ""))
	match ms:
		"simple_mutiny":
			return MUTINY_HIGHLIGHT_COLOR
		"bridge_fight":
			return BRIDGE_FIGHT_COLOR
		"defected":
			return DEFECTOR_COLOR
		"retaken":
			return RETAKEN_COLOR
	return Color(0, 0, 0, 0)


# Called once per 10.0s of simulated battle time inside playtest._run_cycle_end_periodic()
# so it runs identically in both 10s WeGo and Continuous Pause-and-Order modes.
func tick_cycle_end() -> void:
	if g.replay_mode:
		return
	if g.showcase_director != null and g.showcase_director.is_active():
		return
	# 1. Step active Bridge Fights first
	var bf_ships: Array = []
	for s_v in g.friendlies:
		var s: Dictionary = s_v as Dictionary
		if bool(s.get("alive", false)) and str(s.get("mutiny_state", "")) == "bridge_fight":
			bf_ships.append(s)
	for s_bf in bf_ships:
		if float(g.game_time) >= float((s_bf as Dictionary).get("bridge_fight_until", 0.0)):
			_resolve_bridge_fight(s_bf as Dictionary)

	# 2. Evaluate mutiny / traitor takeover checks on loyal living friendly ships
	var lost_friendlies: int = 0
	for fs_v in g.friendlies:
		var fs: Dictionary = fs_v as Dictionary
		if not bool(fs.get("alive", false)) and not bool(fs.get("withdrawn", false)) and not bool(fs.get("mutiny_retaken", false)):
			lost_friendlies += 1

	var loyal_candidates: Array = []
	for s_v in g.friendlies:
		var s: Dictionary = s_v as Dictionary
		if not bool(s.get("alive", false)) or bool(s.get("withdrawn", false)) or is_mutinous(s):
			continue
		loyal_candidates.append(s)

	for s_c_v in loyal_candidates:
		var s: Dictionary = s_c_v as Dictionary
		# A. Multi-traitor / spy Bridge Fight takeover check
		var consp_cnt: int = int(s.get("conspirator_count", 0))
		var bf_elig: bool = bool(s.get("bridge_fight_eligible", false)) or consp_cnt >= 2
		if bf_elig and float(g.game_time) >= 10.0:
			var hp_frac: float = float(s.get("hull", 1)) / maxf(1.0, float(s.get("hull_max", 1)))
			var m_val: float = float(s.get("ship_morale", 75.0))
			var bf_chance: float = 18.0 + float(maxi(0, consp_cnt - 1)) * 12.0
			if hp_frac < 0.70 or m_val < 45.0:
				bf_chance += 10.0
			bf_chance = clampf(bf_chance, 10.0, 55.0)
			if g.damage_rng.randf() * 100.0 < bf_chance:
				trigger_bridge_fight(s)
				continue

		# B. Simple Morale / Unhappy-Bloc Mutiny check
		var base_risk: int = int(s.get("mutiny_risk_pct", 0))
		var ship_m: float = float(s.get("ship_morale", 75.0))
		if base_risk <= 0 and ship_m >= 35.0:
			continue
		var hp_f: float = float(s.get("hull", 1)) / maxf(1.0, float(s.get("hull_max", 1)))
		var eff_risk: float = float(base_risk)
		if hp_f < 0.60:
			eff_risk += 8.0
		eff_risk += float(lost_friendlies) * 5.0
		# Scale to a reasonable per-10s-cycle probability
		var cycle_prob: float = clampf(eff_risk * 0.25, 0.0, 45.0)
		if cycle_prob > 0.0 and g.damage_rng.randf() * 100.0 < cycle_prob:
			trigger_simple_mutiny(s)


func _strip_player_control(s: Dictionary) -> void:
	var sid: String = str(s.get("id", ""))
	if sid == "":
		return
	g._leave_formation(s)
	var new_lg: Array = []
	for lid in g.launch_group:
		if str(lid) != sid:
			new_lg.append(lid)
	g.launch_group = new_lg
	if str(g.selected_ship) == sid:
		var next_sel: String = ""
		for f_v in g.friendlies:
			var fd: Dictionary = f_v as Dictionary
			if bool(fd.get("alive", false)) and not is_player_locked(fd) and str(fd.get("id", "")) != sid:
				next_sel = str(fd.get("id", ""))
				break
		g.selected_ship = next_sel
	# Clear queued player launch/fire/board/probe orders for this ship
	s["fire_queued"] = false
	s["board_queued"] = false
	s["probe_queued"] = false
	s["ping_queued"] = false
	s["sat_queued"] = false
	s["mine_queued"] = false
	var keep_q: Array = []
	for q_v in g.queue:
		var qd: Dictionary = q_v as Dictionary
		if str(qd.get("ship_id", "")) != sid:
			keep_q.append(qd)
	g.queue = keep_q


func trigger_simple_mutiny(s: Dictionary) -> void:
	if s.is_empty() or not bool(s.get("alive", false)):
		return
	s["mutiny_state"] = "simple_mutiny"
	s["mutiny_struck"] = true
	s["orig_side"] = str(s.get("orig_side", "friendly"))
	_strip_player_control(s)
	# Stand down any missiles this ship had in flight
	if g.strike_ops != null and g.strike_ops.has_method("_broadcast_missile_stand_down"):
		g.strike_ops._broadcast_missile_stand_down(s, false)
	# Strike colors and flee toward the nearest map edge ASAP
	var enemy_c: Vector2 = g.withdraw_ops._enemy_centre("friendly") if g.withdraw_ops != null else Vector2.ZERO
	if g.withdraw_ops != null:
		g.withdraw_ops._start_ship(s, enemy_c)
	else:
		s["withdrawing"] = true
		s["plan_thrust"] = 1.0
	g.flash.append({"pos": Vector2(s["pos"]), "text": "MUTINY — FLEEING!", "age": 0.0})
	g._record_event("ship_mutiny", {"ship_id": str(s["id"]), "kind": "simple_mutiny"})
	if g.tactical_audio != null:
		g.tactical_audio.play("surrender_chime", Vector2(s["pos"]), 1.0)
	g._log("[color=#ffeb55][b]MUTINY ABOARD %s![/b] Disaffected crew and officers have struck colors and are burning for the map edge! You have lost control of the ship.[/color]" % str(s["name"]))
	g._push_tactical_alert("mutiny", "MUTINY: %s" % str(s["name"]), Vector2(s.get("pos", Vector2.ZERO)), str(s.get("id", "")))
	g._trigger_auto_pause("surrender_demand", "MUTINY: %s fleeing field" % str(s["name"]))
	g._update_status()
	g.queue_redraw()


func trigger_bridge_fight(s: Dictionary) -> void:
	if s.is_empty() or not bool(s.get("alive", false)):
		return
	s["mutiny_state"] = "bridge_fight"
	s["bridge_fight_until"] = float(g.game_time) + BRIDGE_FIGHT_DURATION_S
	s["spy_missile_redirect"] = true
	s["orig_side"] = str(s.get("orig_side", "friendly"))
	_strip_player_control(s)
	# Ship drifts while bridge crew and conspirators fight for control
	s["plan_thrust"] = 0.0
	s["coast"] = true
	# Special spy signal: redirect all incoming enemy missiles away from this ship!
	var redirected_n: int = _broadcast_spy_missile_redirect(s)
	g.flash.append({"pos": Vector2(s["pos"]), "text": "BRIDGE FIGHT!", "age": 0.0})
	g._record_event("ship_mutiny", {"ship_id": str(s["id"]), "kind": "bridge_fight", "redirected_salvos": redirected_n})
	if g.tactical_audio != null:
		g.tactical_audio.play("contact_alert", Vector2(s["pos"]), 1.1)
	var redir_txt: String = " Spies transmitted an IFF redirect signal diverting %d incoming enemy salvo%s!" % [redirected_n, "" if redirected_n == 1 else "s"] if redirected_n > 0 else " Spies transmitted an IFF redirect signal — enemy missiles will temporarily avoid targeting her!"
	g._log("[color=#ff9838][b]TRAITOR TAKEOVER ATTEMPT ON %s![/b] Loyal bridge crew are resisting conspirators (%d s window).%s Send Marine BOARDING PARTIES now to retake her (she will count as struck colors).[/color]" % [
		str(s["name"]), int(BRIDGE_FIGHT_DURATION_S), redir_txt])
	g._push_tactical_alert("mutiny", "BRIDGE FIGHT: %s" % str(s["name"]), Vector2(s.get("pos", Vector2.ZERO)), str(s.get("id", "")))
	g._trigger_auto_pause("surrender_demand", "BRIDGE FIGHT: %s — board to retake!" % str(s["name"]))
	g._update_status()
	g.queue_redraw()


# Spies aboard the ship under takeover transmit an encrypted redirect signal to every incoming
# hostile salvo homing on the ship so enemy missiles temporarily divert off her.
func _broadcast_spy_missile_redirect(s: Dictionary) -> int:
	var sid: String = str(s.get("id", ""))
	var origin: Vector2 = Vector2(s.get("pos", Vector2.ZERO))
	var sent: int = 0
	for m_v in g.missiles:
		var m: Dictionary = m_v as Dictionary
		if bool(m.get("dead", false)) or bool(m.get("lost", false)) or bool(m.get("probe", false)):
			continue
		if not g._is_hostile_salvo(m):
			continue
		var mt: Variant = m.get("target", null)
		if not (mt is Dictionary) or str((mt as Dictionary).get("id", "")) != sid:
			continue
		var lag: float = LightSpeedType.lag_seconds(origin.distance_to(Vector2(m["pos"])))
		m["spy_redirect_t"] = float(g.game_time) + lag
		g._add_light_signal(origin, "", "", lag, Color(1.0, 0.72, 0.25), "IFF REDIRECT")
		var sig: Dictionary = g.light_signals[g.light_signals.size() - 1]
		sig["salvo"] = str(int(m["id"]))
		sig["always_visible"] = true
		sent += 1
	if sent > 0:
		g.flash.append({"pos": origin, "text": "IFF REDIRECT", "age": 0.0})
	return sent


func _resolve_bridge_fight(s: Dictionary) -> void:
	if s.is_empty() or not bool(s.get("alive", false)) or str(s.get("mutiny_state", "")) != "bridge_fight":
		return
	# If friendly Marines are currently aboard fighting, extend the window until boarding resolves
	if s.has("boarding") and str((s["boarding"] as Dictionary).get("side", "")) == "friendly":
		s["bridge_fight_until"] = float(g.game_time) + 10.0
		return
	var ship_m: float = float(s.get("ship_morale", 50.0))
	var marines: int = int(s.get("marines_aboard", 0))
	var consp: int = maxi(1, int(s.get("conspirator_count", 2)))
	var loyal_chance: float = clampf(42.0 + (ship_m - 40.0) * 0.40 + minf(15.0, float(marines) * 0.25) - float(consp) * 12.0, 15.0, 75.0)
	if g.damage_rng.randf() * 100.0 < loyal_chance:
		complete_mutiny_retake(s, false)
	else:
		complete_traitor_defection(s)


func complete_mutiny_retake(s: Dictionary, by_marines: bool) -> void:
	if s.is_empty():
		return
	var was_defected: bool = str(s.get("mutiny_state", "")) == "defected"
	s["mutiny_state"] = "retaken"
	s["mutiny_retaken"] = true
	s["spy_missile_redirect"] = false
	s.erase("boarding")
	s["captured"] = false
	s.erase("captured_by")
	# Restore to friendlies array if she had defected to hostiles
	if was_defected or str(s.get("side", "")) == "hostile":
		s["side"] = "friendly"
		g.hostiles.erase(s)
		if not g.friendlies.has(s):
			g.friendlies.append(s)
	# Ship is out for the duration of the battle and counts as "struck colors"
	s["alive"] = false
	s["struck"] = true
	s["withdrawing"] = false
	if g.strike_ops != null and g.strike_ops.has_method("_broadcast_missile_stand_down"):
		g.strike_ops._broadcast_missile_stand_down(s, false)
	g.flash.append({"pos": Vector2(s["pos"]), "text": "RETAKEN · STRUCK", "age": 0.0})
	g._record_event("mutiny_retaken", {"ship_id": str(s["id"]), "by_marines": by_marines})
	if g.tactical_audio != null:
		g.tactical_audio.play("surrender_chime", Vector2(s["pos"]), 0.95)
	if by_marines:
		g._log("[color=#66f2ff][b]MARINES RETAKE %s![/b] Conspirators are in the brig — the ship is out for the duration of the battle and counts as struck colors.[/color]" % str(s["name"]))
	else:
		g._log("[color=#66f2ff][b]LOYAL BRIDGE CREW RETAIN %s![/b] Conspirators subdued — the ship is out for the duration of the battle and counts as struck colors.[/color]" % str(s["name"]))
	g.battle_end_pending = not g._any_alive(g.friendlies) or not g._any_alive(g.hostiles)
	g._update_status()
	g.queue_redraw()


func complete_traitor_defection(s: Dictionary) -> void:
	if s.is_empty() or not bool(s.get("alive", false)):
		return
	s["mutiny_state"] = "defected"
	s["spy_missile_redirect"] = false
	s["orig_side"] = "friendly"
	s["side"] = "hostile"
	_strip_player_control(s)
	g.friendlies.erase(s)
	if not g.hostiles.has(s):
		g.hostiles.append(s)
	var sid: String = str(s.get("id", ""))
	if sid != "":
		g.identified_contacts[sid] = g.ID_NAMED
		g._contact_number(sid)
	s["coast"] = false
	s["withdrawing"] = false
	g.flash.append({"pos": Vector2(s["pos"]), "text": "DEFECTED!", "age": 0.0})
	g._record_event("mutiny_defected", {"ship_id": sid, "name": str(s["name"])})
	if g.tactical_audio != null:
		g.tactical_audio.play("incoming_alarm", Vector2(s["pos"]), 1.15)
	g._log("[color=#ff4050][b]BRIDGE FALLEN — %s HAS DEFECTED![/b] Traitors have seized the bridge and are turning her weapons on our fleet! Board with Marines to retake or neutralize her![/color]" % str(s["name"]))
	if g.enemy_fire_ops != null and g.enemy_fire_ops.has_method("_ai_plan"):
		g.enemy_fire_ops._ai_plan(s)
	g._push_tactical_alert("mutiny", "DEFECTOR: %s" % str(s["name"]), Vector2(s.get("pos", Vector2.ZERO)), str(s.get("id", "")))
	g._trigger_auto_pause("surrender_demand", "DEFECTOR: %s firing on friendlies!" % str(s["name"]))
	g.battle_end_pending = not g._any_alive(g.friendlies) or not g._any_alive(g.hostiles)
	g._update_status()
	g.queue_redraw()


func draw_mutiny_overlays(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	if font == null:
		return
	var pulse: float = 0.65 + 0.35 * sin(float(Time.get_ticks_msec()) * 0.008)
	for s_v in g.fleet:
		var s: Dictionary = s_v as Dictionary
		var ms: String = str(s.get("mutiny_state", ""))
		if ms == "":
			continue
		if bool(s.get("withdrawn", false)) or bool(s.get("destroyed", false)):
			continue
		var c_screen: Vector2 = mid_screen + (Vector2(s["pos"]) - mid_world) * px
		var r: float = maxf(16.0, g._ship_screen_half_length(s, px) * 1.45)
		match ms:
			"simple_mutiny":
				g.draw_arc(c_screen, r + 3.0, 0.0, TAU, 36, Color(MUTINY_HIGHLIGHT_COLOR, 0.85 * pulse), 2.5, true)
				g.draw_arc(c_screen, r + 7.0, 0.0, TAU, 36, Color(1.0, 1.0, 1.0, 0.45 * pulse), 1.5, true)
				g.draw_string(font, c_screen + Vector2(-46.0, -r - 10.0), "MUTINY · FLEEING", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.95, 0.45))
			"bridge_fight":
				g.draw_arc(c_screen, r + 4.0, 0.0, TAU, 36, Color(BRIDGE_FIGHT_COLOR, 0.92 * pulse), 3.0, true)
				g.draw_arc(c_screen, r + 9.0, 0.0, TAU, 36, Color(0.45, 0.95, 1.0, 0.60 * pulse), 1.6, true)
				var rem_s: int = maxi(0, ceili(float(s.get("bridge_fight_until", 0.0)) - float(g.game_time)))
				g.draw_string(font, c_screen + Vector2(-64.0, -r - 22.0), "BRIDGE FIGHT (%ds) · BOARD!" % rem_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.72, 0.30))
				if bool(s.get("spy_missile_redirect", false)):
					g.draw_string(font, c_screen + Vector2(-58.0, -r - 10.0), "IFF REDIRECT · MSL DIVERTED", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.55, 0.96, 1.0))
			"defected":
				g.draw_arc(c_screen, r + 3.0, 0.0, TAU, 36, Color(DEFECTOR_COLOR, 0.95 * pulse), 3.0, true)
				g.draw_arc(c_screen, r + 8.0, 0.0, TAU, 36, Color(1.0, 0.85, 0.28, 0.80 * pulse), 2.0, true)
				g.draw_string(font, c_screen + Vector2(-54.0, -r - 10.0), "MUTINOUS DEFECTOR!", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.38, 0.42))
			"retaken":
				g.draw_arc(c_screen, r + 2.0, 0.0, TAU, 32, Color(RETAKEN_COLOR, 0.55), 1.6, true)
				g.draw_string(font, c_screen + Vector2(-52.0, -r - 10.0), "RETAKEN · STRUCK", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, RETAKEN_COLOR)
