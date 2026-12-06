extends RefCounted

# How the enemy decides to fire: cycle volleys, fire spreading, per-ship plans and fire decisions.
# Moved out of playtest.gd (Build 80). Same rules, same code; the only change is that it reaches
# the battle state through `g` (the playtest scene). Calls and variables of playtest.gd read as g.something.

const FireDistributionType = preload("res://scripts/combat/fire_distribution.gd")
const FleetCommanderType = preload("res://scripts/combat/fleet_commander.gd")

var g


func _init(host) -> void:
	g = host

# Missiles an enemy ship would put out this cycle (as _ai_plan plans its salvos).
func _ai_cycle_volley(s: Dictionary) -> int:
	var tubes = g._effective_launcher_boxes(s).size()
	var ammo = int(s["magazine"])
	var total = 0
	for _t in g.AI_SALVO_TIMES:
		var n = mini(10, mini(tubes, ammo))
		if n <= 0:
			break
		total += n
		ammo -= n
	return total

# Enemy side: after the commander picks targets, ships that can fire spread over the friendly ships
# the enemy holds, the commander's focus (or the most common pick) first.
func _ai_spread_fire() -> void:
	var volley: Array = []
	var picks = {}
	for s in g.hostiles:
		if not bool(s["alive"]) or bool(s.get("ai_withdraw", false)) or bool(g._bridge_state(s)["gone"]):
			continue
		var n = _ai_cycle_volley(s)
		if n <= 0:
			continue
		volley.append({"ship": s, "missiles": n})
		var pick = str(s.get("ai_target_id", ""))
		picks[pick] = int(picks.get(pick, 0)) + 1
	var known: Array = []
	for f in g.friendlies:
		if bool(f["alive"]) and g.contact_manager.is_currently_detected("hostile", str(f["id"])):
			known.append(f)
	if volley.size() < 2 or known.size() < 2:
		return
	var chosen = g._ship(str(g.commander_plan.get("focus_id", "")))
	if chosen.is_empty() or not bool(chosen["alive"]):
		var best_pick = ""
		for pick in picks.keys():
			if best_pick == "" or int(picks[pick]) > int(picks[best_pick]):
				best_pick = str(pick)
		chosen = g._ship(best_pick)
	var plan = g._spread_fire(volley, known, chosen, g.FIRE_SPREAD_SHARE)
	if plan.is_empty():
		return
	var pairs = PackedStringArray()
	for v in volley:
		var sh: Dictionary = v["ship"]
		if plan.has(str(sh["id"])):
			sh["ai_target_id"] = str(plan[str(sh["id"])])
			pairs.append("%s on %s" % [g._shown_name(sh), g._ship(str(sh["ai_target_id"])).get("name", "?")])
	var note = ", ".join(pairs)
	if FireDistributionType.targets_engaged(plan) > 1 and note != g.ai_spread_note:
		g._log("[color=#ff9070]Enemy commander spreads fire: %s.[/color]" % note)
	g.ai_spread_note = note

func _ai_plan(ai: Dictionary) -> void:
	var plan: Array = []
	ai["ai_fire_plan"] = plan
	if not bool(ai["alive"]):
		return
	var target = g._target_of(ai)
	if target.is_empty():
		return
	ai["ai_target_id"] = str(target["id"])
	# Steering goes for where the enemy believes the target is (it may be hiding or lost).
	var believed = g._ai_believed_pos(target)
	var range_to_target: float = Vector2(ai["pos"]).distance_to(believed)
	ai["coast"] = false
	if bool(ai.get("ai_withdraw", false)):
		# Badly hurt: turn away at full thrust; keep countermissiles for self-defence, fire no salvos.
		ai["plan_facing"] = (Vector2(ai["pos"]) - believed).angle()
		ai["plan_thrust"] = 1.0
		return
	if str(ai.get("ai_escort_of", "")) == "" and g._formation_of(ai).is_empty():
		# Escorts are steered every tick by _ai_steer; everyone else closes, then eases off inside hold range.
		ai["plan_facing"] = (believed - Vector2(ai["pos"])).angle()
		ai["plan_thrust"] = 1.0 if range_to_target > g.AI_HOLD_RANGE else g.AI_HOLD_THRUST
	if bool(g._bridge_state(ai)["gone"]):
		return
	var range_now = int(round(ai["pos"].distance_to(target["pos"])))
	var target_contact = g.contact_manager.quality_name("hostile", str(target["id"]))
	if not g.contact_manager.can_target("hostile", str(target["id"])):
		if range_now <= g.AI_FIRE_RANGE:
			g._log("%s holds missile fire: %s contact quality is %s, not TARGET QUALITY." % [g._shown_name(ai), g._shown_name(target), target_contact])
		return
	# Build 79: the captain judges whether and how to fire (_ai_fire_decision).
	var decision = _ai_fire_decision(ai, target, float(range_now))
	if not bool(decision["fire"]):
		ai["ai_hold_reason"] = str(decision["why"])
		return
	ai["ai_hold_reason"] = ""
	var surviving_launchers = g._effective_launcher_boxes(ai).size()
	var remaining_ammo = int(ai["magazine"])
	var use_ballistic = bool(decision["ballistic"])
	var drift_s = float(decision["delay"])
	for fire_time in g.AI_SALVO_TIMES:
		var salvo_size = mini(10, mini(surviving_launchers, remaining_ammo))
		if salvo_size <= 0:
			break
		var activation_delay = maxf(0.5, drift_s - float(fire_time)) if use_ballistic else 0.0
		plan.append({
			"t": float(fire_time),
			"target_id": str(target["id"]),
			"n": salvo_size,
			"fired": false,
			"ballistic": use_ballistic,
			"activation_delay": activation_delay,
			"activation_time": g.game_time + drift_s if use_ballistic else g.game_time + float(fire_time),
		})
		remaining_ammo -= salvo_size
	if not plan.is_empty():
		if use_ballistic:
			g._log("%s plans %d ballistic salvos at %s at T+0, T+4, and T+8, synchronized to activate at mission %.1f s." % [g._shown_name(ai), plan.size(), g._shown_name(target), g.game_time + drift_s])
		else:
			g._log("%s plans %d powered salvos at %s this cycle at T+0, T+4, and T+8." % [g._shown_name(ai), plan.size(), g._shown_name(target)])

func _ai_fire_decision(ai: Dictionary, target: Dictionary, range_now: float) -> Dictionary:
	if range_now <= g.AI_FIRE_RANGE:
		return {"fire": true, "ballistic": range_now > g.AI_BALLISTIC_MIN_RANGE, "delay": g.AI_COMMON_ACTIVATION_DELAY, "why": ""}
	var to_target: Vector2 = (Vector2(target["pos"]) - Vector2(ai["pos"])).normalized()
	var closing: float = (Vector2(ai["vel"]) - Vector2(target["vel"])).dot(to_target)
	if closing < g.AI_LONG_MIN_CLOSING:
		return {"fire": false, "ballistic": false, "delay": 0.0, "why": "not closing fast enough for a long shot"}
	var drift = (range_now - g.AI_FIRE_RANGE * 0.9) / closing
	if drift > g.AI_LONG_DRIFT_MAX:
		return {"fire": false, "ballistic": false, "delay": 0.0, "why": "too far even for a ballistic shot (%.0f s drift)" % drift}
	var full = float(maxi(1, int(ai.get("magazine_max", ai["magazine"]))))
	if float(ai["magazine"]) / full < g.AI_LONG_SHOT_MAG:
		return {"fire": false, "ballistic": false, "delay": 0.0, "why": "saving missiles for a closer shot"}
	return {"fire": true, "ballistic": true, "delay": maxf(g.AI_COMMON_ACTIVATION_DELAY, drift), "why": ""}

func _run_ai_fire_plan(ai: Dictionary) -> void:
	if not bool(ai["alive"]):
		return
	for order in ai.get("ai_fire_plan", []):
		if bool(order["fired"]) or g.cycle_t + g.QUEUE_EPSILON < float(order["t"]):
			continue
		order["fired"] = true
		var target = g._ship(str(order["target_id"]))
		if target.is_empty() or not bool(target.get("alive", false)):
			target = g._nearest_enemy(ai)
			if target.is_empty():
				continue
		# The ballistic choice was made at cycle start. Re-check the range now that the salvo is fired.
		var range_now = int(round(ai["pos"].distance_to(target["pos"])))
		var mode = FleetCommanderType.resolve_fire_mode(
			bool(order.get("ballistic", false)), float(order.get("activation_delay", 0.0)), float(range_now), g.AI_BALLISTIC_MIN_RANGE)
		var ballistic = bool(mode["ballistic"])
		var activation_delay = float(mode["activation_delay"])
		if bool(mode["switched"]):
			g._log("%s re-checks its salvo at range %d: too close for ballistic, launching powered." % [g._shown_name(ai), range_now])
		# An escort or a turning ship may have nothing bearing; it skips the salvo quietly.
		if int(g._tubes_bearing(ai, target, float(ai["facing"]))["count"]) == 0:
			continue
		# The enemy crew can fumble too: a late salvo goes back on the plan, a botched one is lost.
		if not bool(order.get("fumble_checked", false)):
			order["fumble_checked"] = true
			var slip = g._crew_fumble(ai, "TAC", "a salvo")
			if slip == "fail":
				continue
			if slip.begins_with("delay:"):
				var late = g.cycle_t + float(slip.trim_prefix("delay:"))
				if late < g.CYCLE_SECONDS - g.QUEUE_EPSILON:
					order["t"] = late
					order["fired"] = false
				continue
		g._launch(ai, target, int(order["n"]), false, [], ballistic, activation_delay)

# The enemy commander decides targets, escorts and withdrawals for the whole enemy fleet, then each
# enemy ship plans its own movement and salvos. It only sees friendlies its sensors hold.
func _ai_plan_all() -> void:
	# Before the enemy has seen anything, it expects your fleet where it was when the battle began.
	if g.ai_search_point == null:
		var living_friends = g._living(g.friendlies)
		if not living_friends.is_empty():
			var centre = Vector2.ZERO
			for fr in living_friends:
				centre += Vector2(fr["pos"])
			g.ai_search_point = centre / float(living_friends.size())
	for s in g.hostiles:
		g._ai_choose_alert(s)
	var hostile_views: Array = []
	for s in g.hostiles:
		hostile_views.append({"id": str(s["id"]), "pos": Vector2(s["pos"]), "alive": bool(s["alive"]),
			"hull_frac": g._health_fraction(s), "crippled": g._disabled_reason(s) != ""})
	var friendly_views: Array = []
	for s in g.friendlies:
		# Build 75: the commander judges damage and tubes only as far as it has identified each ship.
		friendly_views.append({"id": str(s["id"]), "pos": g._ai_believed_pos(s), "alive": bool(s["alive"]),
			"hull_frac": g._apparent_health(s), "known": g.contact_manager.is_currently_detected("hostile", str(s["id"])),
			"threat": g._apparent_threat(s)})
	var previous = g.commander_plan
	g.commander_plan = FleetCommanderType.plan(hostile_views, friendly_views, previous)
	g._log_commander(previous, g.commander_plan)
	g._ai_consider_ping()
	var assign: Dictionary = g.commander_plan["assign"]
	var escort: Dictionary = g.commander_plan["escort"]
	var withdraw: Dictionary = g.commander_plan["withdraw"]
	for s in g.hostiles:
		var sid = str(s["id"])
		if assign.has(sid):
			s["ai_target_id"] = str(assign[sid])
		s["ai_escort_of"] = str(escort.get(sid, ""))
		s["escort_partner"] = s["ai_escort_of"] != ""
		s["ai_withdraw"] = withdraw.has(sid)
	_ai_spread_fire()
	# Enemy formation: ships detached to escort or withdraw leave it; the rest steer as one body.
	for s in g.hostiles:
		if not g._formation_of(s).is_empty() and (bool(s.get("ai_withdraw", false)) or str(s.get("ai_escort_of", "")) != ""):
			g._leave_formation(s)
	g._ai_steer_formations()
	for s in g.hostiles:
		_ai_plan(s)
