extends RefCounted

# Striking colours: strike orders, fleet strikes, strike notices, demands to surrender and the AI's surrender choice.
# Moved out of playtest.gd (Build 80). Same rules, same code; the only change is that it reaches
# the battle state through `g` (the playtest scene). Calls and variables of playtest.gd read as g.something.

const DamageResolverType = preload("res://scripts/damage_resolver.gd")
const LightSpeedType = preload("res://scripts/combat/light_speed.gd")
const OfficerPersonalityType = preload("res://scripts/combat/officer_personality.gd")
const OfficerTraitsType = preload("res://scripts/combat/officer_traits.gd")

var g: Control
var enemy_pending_demand: Dictionary = {}
var last_enemy_demand_t: float = -1000.0
var enemy_demand_dialog: ConfirmationDialog = null
var _enemy_demand_prev_state: String = ""
var _morale_loss_frame: int = -1
var _morale_loss_frac: float = 0.0


func _init(host: Control) -> void:
	g = host


func reset_enemy_demand() -> void:
	enemy_pending_demand = {}
	last_enemy_demand_t = -1000.0
	_enemy_demand_prev_state = ""
	if enemy_demand_dialog != null and is_instance_valid(enemy_demand_dialog):
		enemy_demand_dialog.hide()

func _strike_colors(s: Dictionary, reason: String, fleet_order: bool = true) -> void:
	if not bool(s["alive"]):
		return
	var side_ships: Array = g.hostiles if g._is_hostile(s) else g.friendlies
	var was_flag = str(g._side_decider(side_ships).get("id", "")) == str(s["id"])
	s["alive"] = false
	s["struck"] = true
	g._record_event("ship_struck", {"ship_id": str(s["id"]), "name": str(s["name"]), "reason": reason})
	# Build 74: a ship that strikes answers your hail, so you learn who she is.
	if g._is_hostile(s):
		g.identified_contacts[str(s["id"])] = g.ID_NAMED
	else:
		g.enemy_identified[str(s["id"])] = g.ID_NAMED
	g._log("[color=yellow]%s strikes her colors (%s).[/color]" % [s["name"], reason])
	if g.tactical_audio != null:
		g.tactical_audio.play("surrender_chime", Vector2(s.get("pos", Vector2.ZERO)), 1.0)
	if g.music_manager != null and g._is_hostile(s):
		g.music_manager.play_stinger("enemy_surrender")
	if g.has_method("_chatter_emit"):
		if not g._is_hostile(s):
			g._chatter_emit("strike_colors", s, {"detail": reason, "force": true})
		else:
			var rep_f: Dictionary = g._nearest_living_friendly(Vector2(s.get("pos", Vector2.ZERO)))
			if not rep_f.is_empty():
				g._chatter_emit("enemy_destroyed", rep_f, {"target_name": str(s["name"]), "detail": "struck colors"})
	if g.has_method("_launch_escape_pods") and (float(g._health_fraction(s)) < 0.65 or str(g._disabled_reason(s)) != ""):
		g._launch_escape_pods(s, false, "from the battered hulk")
	_send_strike_notice(s)
	if was_flag and fleet_order:
		_order_fleet_strike(s, side_ships)
	var include_all_side_salvos: bool = (was_flag and fleet_order) or (not g._any_alive(side_ships))
	_broadcast_missile_stand_down(s, include_all_side_salvos)
	g.battle_end_pending = not g._any_alive(g.friendlies) or not g._any_alive(g.hostiles)


func _broadcast_missile_stand_down(s: Dictionary, include_all_side: bool) -> void:
	var src_pos: Vector2 = Vector2(s.get("pos", Vector2.ZERO))
	var s_id: String = str(s.get("id", ""))
	var is_host: bool = g._is_hostile(s)
	var s_name: String = g._shown_name(s) if is_host else str(s.get("name", "Ship"))
	var side_str: String = "hostile" if is_host else "friendly"
	var salvo_count: int = 0
	var soonest_lag: float = INF
	for m_v in g.missiles:
		var m: Dictionary = m_v as Dictionary
		if bool(m.get("dead", false)) or bool(m.get("probe", false)):
			continue
		var m_side: String = "hostile" if g._is_hostile_salvo(m) else "friendly"
		if m_side != side_str:
			continue
		var shooter_id: String = str((m.get("shooter", {}) as Dictionary).get("id", ""))
		if not include_all_side and shooter_id != s_id:
			continue
		var lag: float = LightSpeedType.lag_seconds(src_pos.distance_to(Vector2(m["pos"])))
		var arrive_t: float = g.game_time + lag
		if m.has("stand_down_t") and arrive_t >= float(m["stand_down_t"]):
			continue
		m["stand_down_t"] = arrive_t
		m["stand_down_from"] = s_name
		g._add_light_signal(src_pos, "", "", lag, Color(0.55, 0.96, 0.85), "DISARM")
		var sig: Dictionary = g.light_signals[g.light_signals.size() - 1]
		sig["salvo"] = str(int(m["id"]))
		sig["src"] = s_id
		sig["always_visible"] = true
		salvo_count += 1
		soonest_lag = minf(soonest_lag, lag)
	var pod_count: int = 0
	if g.pod_ops != null:
		pod_count = int(g.pod_ops.schedule_pod_stand_down(side_str, s_id, include_all_side, src_pos, g.game_time, s_name))
	if salvo_count > 0 or pod_count > 0:
		g.flash.append({"pos": src_pos, "text": "STAND-DOWN SIGNAL", "age": 0.0})
		g._record_event("missile_stand_down_broadcast", {
			"ship_id": s_id,
			"side": side_str,
			"salvos": salvo_count,
			"pods": pod_count,
			"soonest_s": snappedf(soonest_lag if is_finite(soonest_lag) else 0.0, 0.1),
		})
		var pod_note: String = ""
		if pod_count > 0:
			pod_note = " and %d staged pod%s" % [pod_count, "" if pod_count == 1 else "s"]
		var eta_note: String = ""
		if is_finite(soonest_lag):
			eta_note = " (nearest deactivates in %.1f s)" % soonest_lag
		g._log("[color=#80f5d8]%s transmits light-speed missile stand-down codes to %d active salvo%s%s%s.[/color]" % [
			s_name, salvo_count, "" if salvo_count == 1 else "s", pod_note, eta_note])

func _order_fleet_strike(flag: Dictionary, side_ships: Array) -> void:
	var sent = 0
	for t in side_ships:
		if str(t["id"]) == str(flag["id"]) or not bool(t["alive"]):
			continue
		var lag = LightSpeedType.lag_seconds(Vector2(flag["pos"]).distance_to(Vector2(t["pos"])))
		g.fleet_strike_orders.append({"ship_id": str(t["id"]), "flag_name": str(flag["name"]), "arrive_t": g.game_time + lag})
		g._add_light_signal(Vector2(flag["pos"]), str(t["id"]), "", lag, Color(1.0, 0.6, 0.3), "STRIKE")
		if g._is_hostile(t):
			g.light_signals[g.light_signals.size() - 1]["src"] = str(flag["id"])
		sent += 1
	if sent > 0:
		if g._is_hostile(flag):
			g._log("[color=#80ff99]%s orders the rest of her fleet (%d ship%s) to strike.[/color]" % [flag["name"], sent, "" if sent == 1 else "s"])
		else:
			g._log("[color=orange]Your flagship %s orders the rest of the fleet (%d ship%s) to strike. Hard-line captains may fight on.[/color]" % [flag["name"], sent, "" if sent == 1 else "s"])

func _step_fleet_strike_orders() -> void:
	if g.fleet_strike_orders.is_empty():
		return
	var waiting: Array = []
	for o in g.fleet_strike_orders:
		if g.game_time < float(o["arrive_t"]):
			waiting.append(o)
			continue
		var t = g._ship(str(o["ship_id"]))
		if t.is_empty() or not bool(t["alive"]):
			continue
		var cap: Dictionary = t.get("captain", {})
		var personality = str(cap.get("personality", "steady"))
		var pname: String = str(OfficerPersonalityType.display_name(personality)).to_lower()
		if pname.begins_with("hard") or pname.begins_with("glory") or OfficerTraitsType.refuses_strike_order(t):
			var who = "%s %s" % [g._captain_rank(t, g.hostiles if g._is_hostile(t) else g.friendlies), str(cap.get("name", "her captain"))]
			if g._is_hostile(t):
				cap["known"] = true
				g._log("[color=#ffaa55]%s refuses the order to strike: %s (%s) fights on.[/color]" % [g._shown_name(t), who, OfficerPersonalityType.display_name(personality)])
			else:
				g._log("[color=#80ff99]%s ignores the order to strike: %s (%s) fights on.[/color]" % [t["name"], who, OfficerPersonalityType.display_name(personality)])
			continue
		_strike_colors(t, "ordered by %s" % str(o["flag_name"]), false)
	g.fleet_strike_orders = waiting

# Build 93 (section 6d item 10 + Mars-B II flagship fix):
# Individual crippled AI ships weigh striking ONLY for themselves (`fleet_order = false`), handing
# fleet command to the next senior healthy ship instead of surrendering undamaged consorts.
func _ai_consider_surrender(ai: Dictionary) -> void:
	if not bool(ai["alive"]):
		return
	var reasons = PackedStringArray()
	var base_chance = 0
	var disabled = g._disabled_reason(ai)
	if disabled != "":
		reasons.append(disabled)
		base_chance = maxi(base_chance, g.AI_SURRENDER_DISABLED)
	var si_low := false
	var si_track: Array = ai["data"].get("internals", {}).get("structural_integrity", [])
	if not si_track.is_empty() and DamageResolverType.uses_book_model(ai):
		var si_left = si_track.size() - int(ai.get("si_hits", 0))
		if si_left * 3 <= si_track.size():
			reasons.append("structure failing, %d of %d left" % [si_left, si_track.size()])
			base_chance = maxi(base_chance, g.AI_SURRENDER_CRIPPLED)
			si_low = true
	var ammo_dry := false
	if int(ai["magazine"]) <= 0 and g._effective_launcher_boxes(ai).is_empty():
		reasons.append("no missiles left")
		base_chance = maxi(base_chance, g.AI_SURRENDER_CRIPPLED)
		ammo_dry = true
	if si_low and ammo_dry:
		base_chance = maxi(base_chance, g.AI_SURRENDER_DISABLED)
	if reasons.is_empty():
		return
	var personality = str(ai.get("captain", {}).get("personality", "steady"))
	var stakes = str(g.battle_stakes)
	var chance = OfficerPersonalityType.individual_strike_chance(base_chance, personality, stakes)
	if chance <= 0:
		return
	var roll: int = g.damage_rng.randi_range(1, 10)
	var stakes_note = " [%s]" % ("must hold" if stakes == "must_hold" else "ordinary")
	g._log("%s's captain weighs striking (%s%s): rolled %d, strikes on %d or less." % [g._shown_name(ai), ", ".join(reasons), stakes_note, roll, chance])
	if roll <= chance:
		_strike_colors(ai, ", ".join(reasons), false)


# Build 93: fleet-wide AI surrender check at end of cycle. The senior living officer only orders
# the whole fleet to strike when the FLEET as a whole is genuinely beaten (not just because one
# flagship took damage while healthy cruisers remain). Respects battle stakes and personality.
func _ai_consider_fleet_surrender() -> void:
	var flag = g._side_decider(g.hostiles)
	if flag.is_empty() or not bool(flag.get("alive", false)):
		return
	var total = 0
	var able = 0
	var unhurt = 0
	for e in g.hostiles:
		if bool(e["alive"]):
			total += 1
			if g._disabled_reason(e) == "":
				able += 1
			if float(g._health_fraction(e)) >= 0.95 and g._disabled_reason(e) == "":
				unhurt += 1
	if total <= 1:
		return   # a lone surviving ship uses _ai_consider_surrender instead
	var their_str = float(g._side_strength(g.hostiles))
	var our_str = float(g._side_strength(g.friendlies))
	if our_str <= 0.0:
		return
	var ratio = their_str / our_str
	var start_n = maxi(1, g.hostiles.size())
	var lost_or_crippled = start_n - able
	var stakes = str(g.battle_stakes)
	var shock_f: float = float(g.hostile_morale_shock)
	var ratio_gate: float = (0.30 if stakes == "must_hold" else 0.42) + (0.14 if shock_f >= 20.0 else 0.0)
	# Don't surrender a largely intact fleet: must be heavily outmatched AND have taken real fleet losses (or have zero able ships / heavy morale shock).
	if able > 0 and (ratio >= ratio_gate or (lost_or_crippled * 2 < start_n and unhurt > 0 and shock_f < 22.0)):
		return
	var personality = str(flag.get("captain", {}).get("personality", "steady"))
	if stakes == "must_hold" and OfficerPersonalityType.is_diehard(personality):
		return
	var morale_bonus: int = clampi(roundi(shock_f * 0.75), 0, 32)
	var chance: int = mini(95, int(OfficerPersonalityType.surrender_chance(their_str, our_str, able, total, personality, g.enemy_refusals, "", stakes)) + morale_bonus)
	# Voluntary fleet surrender (without a player demand) happens at half the demand chance per cycle.
	var cycle_chance = int(round(float(chance) * 0.5))
	if cycle_chance <= 0:
		return
	var roll: int = g.damage_rng.randi_range(1, 100)
	if roll <= cycle_chance:
		g._log("[color=#80ff99]Enemy commander aboard %s judges the fleet beaten (%d/%d able, %s): orders a general surrender (rolled %d <= %d).[/color]" % [
			g._shown_name(flag), able, start_n, "must hold" if stakes == "must_hold" else "ordinary stakes", roll, cycle_chance])
		_strike_colors(flag, "fleet beaten", true)

func _on_strike_pressed() -> void:
	if g.state != "plan" or g.replay_mode:
		return
	var ship = g._active_friendly()
	if not bool(ship["alive"]):
		return
	var now = Time.get_ticks_msec()
	if now < g.strike_armed_until and g.strike_armed_ship == str(ship["id"]):
		g.strike_armed_until = 0
		g.strike_btn.text = "Strike colors..."
		_strike_colors(ship, "ordered by you")
		if g.battle_end_pending:
			g._end_game()
		g._update_status()
		g.queue_redraw()
		return
	g.strike_armed_until = now + 3000
	g.strike_armed_ship = str(ship["id"])
	g.strike_btn.text = "Confirm: strike %s" % ship["name"]
	g._log("Press again within 3 seconds to surrender %s. A surrendered ship gives the enemy fewer points than one destroyed (D2.224)." % ship["name"])

# Build 131: Pure helpers for the one-hop light-speed universal surrender beacon.
static func beacon_lag_seconds(src_pos: Vector2, salvo_pos: Vector2) -> float:
	return LightSpeedType.lag_seconds(src_pos.distance_to(salvo_pos))

static func resolve_beacon_action(has_other_target: bool) -> String:
	return "retarget" if has_other_target else "self_destruct"

# Build 131: Universal Surrender Beacon — replaces Build 77's two-hop flagship relay.
# The striking ship broadcasts directly at light speed to every incoming missile salvo homing
# on it; on receipt, each salvo retargets onto another living hostile or self-destructs.
func _send_strike_notice(s: Dictionary) -> void:
	var other: String = "friendly" if g._is_hostile(s) else "hostile"
	var salvos: Array = g._salvos_at(str(s["id"]), other)
	if salvos.is_empty():
		return
	var src_pos: Vector2 = Vector2(s["pos"])
	var soonest: float = INF
	var count: int = 0
	for m_i in salvos:
		var m: Dictionary = m_i
		var lag: float = beacon_lag_seconds(src_pos, Vector2(m["pos"]))
		m["recall_t"] = g.game_time + lag
		m["surrender_beacon"] = true
		g._add_light_signal(src_pos, "", "", lag, g.STRIKE_NOTICE_COL, "SURRENDER")
		var sig: Dictionary = g.light_signals[g.light_signals.size() - 1]
		sig["salvo"] = str(int(m["id"]))
		sig["src"] = str(s["id"])
		soonest = minf(soonest, lag)
		count += 1
	g.flash.append({"pos": src_pos, "text": "SURRENDER BEACON", "age": 0.0})
	g._record_event("surrender_beacon", {"ship_id": str(s["id"]), "side": other, "salvos": count, "soonest_s": snappedf(soonest, 0.1)})
	if other == "friendly":
		g._log("[color=#fff38c]%s broadcasts the universal surrender beacon to %d incoming salvo%s (nearest hears in %.1f s — salvos will retarget onto other hostiles or self-destruct).[/color]" % [g._shown_name(s), count, "" if count == 1 else "s", soonest])
	else:
		g._log("[color=#fff38c]%s broadcasts the universal surrender beacon to %d incoming enemy salvo%s (nearest hears in %.1f s).[/color]" % [str(s["name"]), count, "" if count == 1 else "s", soonest])

# Build 131: Retained as a no-op for call compatibility; surrender beacons are now one-hop direct to salvos.
func _step_strike_notices() -> void:
	if not g.strike_notices.is_empty():
		g.strike_notices.clear()

func _demand_wait() -> int:
	return int(ceil(maxf(0.0, g.DEMAND_COOLDOWN_S - (g.game_time - g.last_demand_t))))

func _on_demand_pressed() -> void:
	if g.state != "plan" or g.replay_mode or not g.pending_demand.is_empty():
		return
	if g.demand_queued:
		g.demand_queued = false
		g._log("Demand to surrender cancelled.")
	elif _demand_wait() > 0:
		g._log("You demanded surrender recently. You can try again in %d s." % _demand_wait())
	elif not g._enemy_on_sensors():
		g._log("No enemy ship is on your sensors, so there is nobody to hail.")
	else:
		g.demand_queued = true
		g._log("[color=#ffd27a]At the commit, your flagship will hail the enemy and demand their fleet's surrender.[/color]")
	g._update_status()

func _send_queued_demand() -> void:
	if not g.demand_queued:
		return
	g.demand_queued = false
	var sender = g._side_decider(g.friendlies)
	var decider = g._side_decider(g.hostiles)
	if sender.is_empty() or decider.is_empty():
		return
	var lag = LightSpeedType.lag_seconds(Vector2(sender["pos"]).distance_to(Vector2(decider["pos"])))
	g.last_demand_t = g.game_time
	g.pending_demand = {"sender_id": str(sender["id"]), "deliver_t": g.game_time + lag, "reply_t": -1.0, "decided": false}
	g._add_light_signal(Vector2(sender["pos"]), str(decider["id"]), "", lag, Color(1.0, 0.82, 0.48), "DEMAND")
	var cap: Dictionary = sender.get("captain", {})
	g._log("[color=#ffd27a]%s %s of %s demands the enemy's surrender. The message reaches them in %.1f s; their answer takes as long to come back.[/color]" % [g._captain_rank(sender, g.friendlies), cap.get("name", "the captain"), sender["name"], lag])
	g._record_event("demand_surrender", {"ship_id": str(sender["id"])})

# Delivers a demand when the light gets there, decides it on the state of the battle at that moment,
# and acts on the answer when it reaches you.
func _step_demand() -> void:
	if g.pending_demand.is_empty():
		return
	if not bool(g.pending_demand["decided"]):
		if g.game_time < float(g.pending_demand["deliver_t"]):
			return
		var decider = g._side_decider(g.hostiles)
		if decider.is_empty():
			g.pending_demand = {}
			return
		var cap: Dictionary = decider.get("captain", {})
		var personality = str(cap.get("personality", "steady"))
		var sender = g._ship(str(g.pending_demand["sender_id"]))
		var demander = str(sender.get("captain", {}).get("personality", ""))
		var able = 0
		var total = 0
		for e in g.hostiles:
			if bool(e["alive"]):
				total += 1
				if g._disabled_reason(e) == "":
					able += 1
		var morale_bonus: int = clampi(roundi(float(g.hostile_morale_shock) * 0.85), 0, 36)
		var chance: int = mini(95, int(OfficerPersonalityType.surrender_chance(g._side_strength(g.hostiles), g._side_strength(g.friendlies), able, total, personality, g.enemy_refusals, demander, str(g.battle_stakes))) + morale_bonus)
		var roll: int = g.damage_rng.randi_range(1, 100)
		g.pending_demand["decided"] = true
		g.pending_demand["accepted"] = roll <= chance
		g.pending_demand["chance"] = chance
		g.pending_demand["roll"] = roll
		g.pending_demand["decider_id"] = str(decider["id"])
		# Build 90: if the hailing ship was lost while the demand was in flight, route the reply to the surviving flagship.
		var reply_to = sender if (not sender.is_empty() and bool(sender.get("alive", false))) else g._side_decider(g.friendlies)
		var back_from = Vector2(reply_to["pos"]) if not reply_to.is_empty() else (Vector2(sender["pos"]) if not sender.is_empty() else Vector2(decider["pos"]))
		g.pending_demand["reply_t"] = g.game_time + LightSpeedType.lag_seconds(Vector2(decider["pos"]).distance_to(back_from))
		g._add_light_signal(Vector2(decider["pos"]), str(reply_to.get("id", "")), "", float(g.pending_demand["reply_t"]) - g.game_time, Color(1.0, 0.82, 0.48), "REPLY")
		g.light_signals[g.light_signals.size() - 1]["src"] = str(decider["id"])
		return
	if g.game_time < float(g.pending_demand["reply_t"]):
		return
	var answer = g.pending_demand
	g.pending_demand = {}
	var decider_ship = g._ship(str(answer["decider_id"]))
	var dcap: Dictionary = decider_ship.get("captain", {})
	var personality_id = str(dcap.get("personality", "steady"))
	dcap["known"] = true
	var who = "%s %s of %s" % [g._captain_rank(decider_ship, g.hostiles), dcap.get("name", "the enemy commander"), decider_ship.get("name", "the enemy flagship")]
	var odds = "(%s; needed %d or less on d100, rolled %d)" % [OfficerPersonalityType.display_name(personality_id), int(answer["chance"]), int(answer["roll"])]
	if bool(answer["accepted"]):
		g._log("[color=#80ff99]%s answers: %s %s[/color]" % [who, OfficerPersonalityType.field(personality_id, "accept"), odds])
		for e in g.hostiles:
			if bool(e["alive"]):
				_strike_colors(e, "fleet surrender to your demand", false)
	else:
		g.enemy_refusals += 1
		g._log("[color=#ffaa55]%s answers: %s %s[/color]" % [who, OfficerPersonalityType.field(personality_id, "refuse"), odds])
		if int(answer["chance"]) == 0:
			g._log("[color=gray]They still think they can win. Weaken their fleet before you ask again.[/color]")
	g._update_status()


# Build 200: Enemy Surrender Demands — when the enemy decisively outmatches a battered player fleet,
# the enemy commander transmits a light-speed demand for surrender.
func _ai_consider_demand() -> void:
	if bool(g.replay_mode) or not enemy_pending_demand.is_empty():
		return
	var now: float = float(g.game_time)
	if now < 10.0 or now - last_enemy_demand_t < float(g.DEMAND_COOLDOWN_S) * 2.0:
		return
	var sender: Dictionary = g._side_decider(g.hostiles)
	var target: Dictionary = g._side_decider(g.friendlies)
	if sender.is_empty() or target.is_empty():
		return
	var sees_player: bool = false
	var battered: bool = false
	for f in g.friendlies:
		if not bool(f.get("alive", false)):
			battered = true
			continue
		if g.contact_manager.is_currently_detected("hostile", str(f["id"])):
			sees_player = true
		if str(g._disabled_reason(f)) != "" or float(g._health_fraction(f)) < 0.65:
			battered = true
	if not sees_player or not battered:
		return
	var our_str: float = float(g._side_strength(g.friendlies))
	var their_str: float = float(g._side_strength(g.hostiles))
	if their_str <= 0.0 or our_str <= 0.0:
		return
	if our_str / their_str >= 0.42:
		return
	var lag: float = LightSpeedType.lag_seconds(Vector2(sender["pos"]).distance_to(Vector2(target["pos"])))
	last_enemy_demand_t = now
	enemy_pending_demand = {"sender_id": str(sender["id"]), "target_id": str(target["id"]), "deliver_t": now + lag}
	g._add_light_signal(Vector2(sender["pos"]), str(target["id"]), "", lag, Color(1.0, 0.56, 0.36), "DEMAND")
	g.light_signals[g.light_signals.size() - 1]["src"] = str(sender["id"])


func _step_enemy_demand() -> void:
	if enemy_pending_demand.is_empty():
		return
	if float(g.game_time) < float(enemy_pending_demand.get("deliver_t", INF)):
		return
	var req: Dictionary = enemy_pending_demand
	enemy_pending_demand = {}
	if not g._any_alive(g.friendlies) or not g._any_alive(g.hostiles):
		return
	var sender: Dictionary = g._ship(str(req.get("sender_id", "")))
	if sender.is_empty() or not bool(sender.get("alive", false)):
		sender = g._side_decider(g.hostiles)
	if sender.is_empty():
		return
	var cap: Dictionary = sender.get("captain", {})
	cap["known"] = true
	var personality_id: String = str(cap.get("personality", "steady"))
	var rank_str: String = str(g._captain_rank(sender, g.hostiles))
	var who: String = "%s %s of %s" % [rank_str, str(cap.get("name", "the enemy commander")), str(sender.get("name", "the enemy flagship"))]
	g._log("[color=#ff9e66]INCOMING HAIL — %s demands your fleet's immediate surrender![/color]" % who)
	g._record_event("enemy_demand_surrender", {"ship_id": str(sender["id"])})
	_show_enemy_demand_dialog(who, OfficerPersonalityType.display_name(personality_id))


func _show_enemy_demand_dialog(who: String, personality_label: String) -> void:
	if str(g.state) == "exec" and g._is_auto_pause_enabled("surrender_demand"):
		_enemy_demand_prev_state = "exec"
		g.state = "pause"
		g.pause_reason = "surrender demand"
	else:
		_enemy_demand_prev_state = ""
	if enemy_demand_dialog == null or not is_instance_valid(enemy_demand_dialog):
		enemy_demand_dialog = ConfirmationDialog.new()
		enemy_demand_dialog.title = "INCOMING SURRENDER DEMAND"
		enemy_demand_dialog.ok_button_text = "Reject Demand"
		enemy_demand_dialog.get_cancel_button().visible = false
		enemy_demand_dialog.add_button("Strike Colors", false, "strike_colors")
		enemy_demand_dialog.confirmed.connect(_on_enemy_demand_rejected)
		enemy_demand_dialog.canceled.connect(_on_enemy_demand_rejected)
		enemy_demand_dialog.custom_action.connect(_on_enemy_demand_custom)
		g.add_child(enemy_demand_dialog)
	enemy_demand_dialog.dialog_text = "%s (%s) is hailing on the open guard channel:\n\n\"Your force is outmatched and taking heavy damage. Strike your colors now to spare your crews, or we will continue the engagement.\"\n\nHow do you respond?" % [who, personality_label]
	enemy_demand_dialog.popup_centered(Vector2i(480, 190))


func _on_enemy_demand_rejected() -> void:
	g._log("[color=#80ff99]You reject the enemy's surrender demand. All ships continue fighting.[/color]")
	if _enemy_demand_prev_state == "exec" and str(g.state) == "pause":
		g.state = "exec"
	_enemy_demand_prev_state = ""
	g._update_status()
	g.queue_redraw()


func _on_enemy_demand_custom(action: StringName) -> void:
	if str(action) != "strike_colors":
		return
	if enemy_demand_dialog != null and is_instance_valid(enemy_demand_dialog):
		enemy_demand_dialog.hide()
	var prev_st: String = _enemy_demand_prev_state
	_enemy_demand_prev_state = ""
	var flag: Dictionary = g._side_decider(g.friendlies)
	if not flag.is_empty() and bool(flag.get("alive", false)):
		_strike_colors(flag, "accepted enemy surrender demand", true)
		if bool(g.battle_end_pending):
			g._end_game()
		elif prev_st == "exec" and str(g.state) == "pause":
			g.state = "exec"
	elif prev_st == "exec" and str(g.state) == "pause":
		g.state = "exec"
	g._update_status()
	g.queue_redraw()


# Build 413 (Packet 14) / Build 422: Enemy morale / resolve indicator (loss fraction cached per frame).
func enemy_morale_state(s: Dictionary) -> Dictionary:
	var cur_f: int = Engine.get_process_frames()
	if cur_f != _morale_loss_frame:
		_morale_loss_frame = cur_f
		var start_n: int = maxi(1, (g.hostiles as Array).size())
		var able: int = 0
		for e_raw in g.hostiles:
			var e: Dictionary = e_raw as Dictionary
			if bool(e.get("alive", false)) and str(g._disabled_reason(e)) == "":
				able += 1
		_morale_loss_frac = clampf(float(start_n - able) / float(start_n), 0.0, 1.0)
	var imp_frac: float = float(g._remaining_impeller_fraction(s))
	var drive_shock: float = 35.0 if imp_frac <= 0.05 else (18.0 if imp_frac < 0.50 else 0.0)
	var shock: float = clampf(float(g.hostile_morale_shock) + _morale_loss_frac * 38.0 + drive_shock, 0.0, 100.0)
	if shock >= 68.0:
		return {"label": "BROKEN", "shock": shock, "color": Color(1.0, 0.38, 0.38)}
	if shock >= 44.0:
		return {"label": "WAVERING", "shock": shock, "color": Color(1.0, 0.68, 0.32)}
	if shock >= 22.0:
		return {"label": "SHAKEN", "shock": shock, "color": Color(1.0, 0.90, 0.45)}
	return {"label": "FIRM", "shock": shock, "color": Color(0.68, 0.80, 0.90)}
