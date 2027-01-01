extends RefCounted

# How the enemy decides to fire: cycle volleys, fire spreading, per-ship plans and fire decisions.
# Moved out of playtest.gd (Build 80). Same rules, same code; the only change is that it reaches
# the battle state through `g` (the playtest scene). Calls and variables of playtest.gd read as g.something.

const DamageResolverType = preload("res://scripts/damage_resolver.gd")
const DefenseResolverType = preload("res://scripts/combat/defense_resolver.gd")
const FireDistributionType = preload("res://scripts/combat/fire_distribution.gd")
const FleetCommanderType = preload("res://scripts/combat/fleet_commander.gd")
const LightSpeedType = preload("res://scripts/combat/light_speed.gd")
const SilentRunningType = preload("res://scripts/combat/silent_running.gd")
const StealthType = preload("res://scripts/combat/stealth.gd")
const MissileControllerType = preload("res://scripts/combat/missile_controller.gd")
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")
const QShipOpsType = preload("res://scripts/combat/qship_ops.gd")

var g: Control
func _init(host: Control) -> void:
	g = host

# Build 243: Faction & captain-personality tactical doctrine profile for SITS AI.
func _ai_doctrine(s: Dictionary) -> Dictionary:
	var fac: String = str(s.get("faction", "")).to_lower()
	if fac == "" and typeof(g.active_strategic_encounter) == TYPE_DICTIONARY and not (g.active_strategic_encounter as Dictionary).is_empty():
		fac = str((g.active_strategic_encounter as Dictionary).get("hostile_faction", "")).to_lower()
	var hold_mult: float = 1.0
	var spread_share: float = float(g.FIRE_SPREAD_SHARE)
	var hold_thrust: float = float(g.AI_HOLD_THRUST)
	var retreat_hp: float = 0.30
	var prefer_crippled: bool = false
	var ew_jam_threshold: int = 7
	var ew_burn_pref: bool = false
	if fac.contains("manticore") or fac == "rmn":
		hold_mult = 1.22
		spread_share = 0.65
		hold_thrust = 0.55
		retreat_hp = 0.34
		ew_jam_threshold = 6
		ew_burn_pref = true
	elif fac.contains("haven") or fac == "prn":
		hold_mult = 0.80
		spread_share = 0.88
		hold_thrust = 0.90
		retreat_hp = 0.24
		ew_jam_threshold = 9
		ew_burn_pref = false
	elif fac.contains("andermani") or fac == "ian":
		hold_mult = 0.96
		spread_share = 0.78
		hold_thrust = 0.75
		retreat_hp = 0.28
		ew_jam_threshold = 7
		ew_burn_pref = true
	elif fac.contains("pirate") or fac.contains("silesia") or fac.contains("corsair"):
		hold_mult = 1.12
		spread_share = 0.92
		hold_thrust = 0.65
		retreat_hp = 0.45
		prefer_crippled = true
		ew_jam_threshold = 5
		ew_burn_pref = false
	var cap_d: Dictionary = s.get("captain", {}) as Dictionary
	var pers: String = str(cap_d.get("personality", "steady"))
	if pers == "hardline" or pers == "glory" or pers == "aggressive":
		hold_mult = maxf(0.62, hold_mult - 0.12)
		retreat_hp = maxf(0.16, retreat_hp - 0.06)
	elif pers == "cautious" or pers == "compassionate":
		hold_mult += 0.14
		retreat_hp = minf(0.55, retreat_hp + 0.08)
	return {
		"hold_mult": hold_mult,
		"spread_share": spread_share,
		"hold_thrust": hold_thrust,
		"retreat_hp": retreat_hp,
		"prefer_crippled": prefer_crippled,
		"ew_jam_threshold": ew_jam_threshold,
		"ew_burn_pref": ew_burn_pref,
	}

# Best single-salvo tube count an enemy ship can bring to bear (Build 90, Option 1: no artificial 10-missile cap).
func _ai_salvo_cap(s: Dictionary, _target_pos: Vector2 = Vector2.INF) -> int:
	# Build 318: max bearing tubes depends only on mount arc geometry (independent of target_pos);
	# evaluate 16 canonical relative bearings against precomputed mount arcs instead of 72 full heading lookups.
	var arc_info: Dictionary = g._mount_arc_specs(s)
	var surviving: int = int(arc_info["total"])
	if surviving <= 0:
		return 0
	var specs: Array = arc_info["specs"]
	var best_n := 0
	for k in range(16):
		var rel := -PI + float(k) * (TAU / 16.0)
		var c := 0
		for sp in specs:
			var hw: float = float(sp["half_rad"])
			if hw >= PI - 0.001 or absf(wrapf(rel - float(sp["center"]), -PI, PI)) <= hw:
				c += int(sp["count"])
		if c > best_n:
			best_n = c
	return maxi(1, best_n) if best_n > 0 else surviving

# Missiles an enemy ship would put out this cycle (as _ai_plan plans its salvos).
func _ai_cycle_volley(s: Dictionary) -> int:
	var per_salvo: int = _ai_salvo_cap(s)
	var ammo: int = int(s["magazine"])
	var total: int = 0
	for _t in g.AI_SALVO_TIMES:
		var n: int = mini(per_salvo, ammo)
		if n <= 0:
			break
		total += n
		ammo -= n
	return total

# Enemy side: after the commander picks targets, ships that can fire spread over the friendly ships
# the enemy holds, the commander's focus (or the most common pick) first.
func _ai_spread_fire() -> void:
	var volley: Array = []
	var picks: Dictionary = {}
	for s in g.hostiles:
		if not bool(s["alive"]) or bool(s.get("ai_withdraw", false)) or bool(g._bridge_state(s)["gone"]):
			continue
		var n: int = _ai_cycle_volley(s)
		if n <= 0:
			continue
		volley.append({"ship": s, "missiles": n})
		var pick: String = str(s.get("ai_target_id", ""))
		picks[pick] = int(picks.get(pick, 0)) + 1
	var known: Array = []
	for f in g.friendlies:
		if bool(f["alive"]) and g.contact_manager.is_currently_detected("hostile", str(f["id"])) and not g._boarders_aboard(f, "hostile"):
			known.append(f)
	if volley.size() < 2 or known.size() < 2:
		return
	var lead_doc: Dictionary = _ai_doctrine((volley[0] as Dictionary)["ship"] as Dictionary)
	var chosen: Dictionary = g._ship(str(g.commander_plan.get("focus_id", "")))
	# Build 412 (Packet 13): EWO Signature Spoof baits hostile AI focus fire onto the spoofing hull beyond 25 hx.
	var lead_pos: Vector2 = Vector2(((volley[0] as Dictionary)["ship"] as Dictionary).get("pos", Vector2.ZERO))
	var spoofer: Dictionary = {}
	for kf_sp in known:
		var ksd: Dictionary = kf_sp as Dictionary
		if DefenseResolverType.ew_mode(ksd) == "spoof" and lead_pos.distance_to(Vector2(ksd["pos"])) > 25.0:
			spoofer = ksd
			break
	if not spoofer.is_empty():
		chosen = spoofer
	elif bool(lead_doc.get("prefer_crippled", false)):
		# Raiders & pirates opportunistically focus the most damaged detected target
		var weakest_hp: float = 2.0
		for kf in known:
			var khp: float = float(g._health_fraction(kf as Dictionary))
			if khp < weakest_hp:
				weakest_hp = khp
				chosen = kf as Dictionary
	if chosen.is_empty() or not bool(chosen["alive"]):
		var best_pick: String = ""
		for pick in picks.keys():
			if best_pick == "" or int(picks[pick]) > int(picks[best_pick]):
				best_pick = str(pick)
		chosen = g._ship(best_pick)
	var plan: Dictionary = g._spread_fire(volley, known, chosen, float(lead_doc.get("spread_share", g.FIRE_SPREAD_SHARE)))
	if plan.is_empty():
		return
	var pairs := PackedStringArray()
	for v in volley:
		var sh: Dictionary = v["ship"]
		if plan.has(str(sh["id"])):
			sh["ai_target_id"] = str(plan[str(sh["id"])])
			pairs.append("%s on %s" % [g._shown_name(sh), g._ship(str(sh["ai_target_id"])).get("name", "?")])
	var note: String = ", ".join(pairs)
	if FireDistributionType.targets_engaged(plan) > 1 and note != g.ai_spread_note:
		g._log("[color=#ff9070]Enemy commander spreads fire: %s.[/color]" % note)
	g.ai_spread_note = note

# Build 83 (owner playtest 2026-12-06): an enemy that closes bow-on has only one to three tubes
# bearing and fired anyway. Now the captain turns broadside first, and fires when the tubes bear.
const BROADSIDE_SETUP_MARGIN := 45.0   # hexes beyond AI_FIRE_RANGE where the captain starts turning
const BROADSIDE_STEP_DEG := 5          # coarse search for the best heading (cheap, once per cycle)
const BROADSIDE_READY_SHARE := 0.6     # fire when at least this share of the best tube count bears
const BROADSIDE_MAX_WAIT_CYCLES := 3   # a ship that cannot get there (damaged helm) fires anyway
const BROADSIDE_WAIT_S := 2.0          # a salvo held for the turn is tried again this much later
const LONG_SHOT_MIN_THROUGH := 0.10    # Build 92: lowered from 0.25 so enemy ships answer long-range duels (and always return fire when under attack)

# The heading (5 degree steps, nearest the current facing on ties) that brings the most surviving
# tubes to bear on a point. Tubes are counted per mount, so this costs a handful of checks a step.
func _ai_best_heading(ship: Dictionary, at: Vector2) -> Dictionary:
	# Build 318: precompute mount arc sectors once and run pure-float sector tests.
	var arc_info: Dictionary = g._mount_arc_specs(ship)
	var specs: Array = arc_info["specs"]
	var total: int = int(arc_info["total"])
	var current := float(ship["facing"])
	var to_at_ang: float = (at - Vector2(ship["pos"])).angle()
	var sw_lost_d: Dictionary = ship.get("sidewall_lost", {}) as Dictionary
	var port_lost: int = int(sw_lost_d.get("port", 0))
	var stbd_lost: int = int(sw_lost_d.get("starboard", 0))
	# Build 343: hysteresis prevents AI ships from spinning 180 deg back and forth on 1-box alternating hits.
	var cur_rel: float = wrapf(to_at_ang - current, -PI, PI)
	var cur_side_sign: float = 0.0
	if absf(cur_rel) > 0.35 and absf(cur_rel) < PI - 0.35:
		cur_side_sign = 1.0 if cur_rel > 0.0 else -1.0
	var cur_side_left: int = 99
	if cur_side_sign != 0.0:
		cur_side_left = DamageResolverType.sidewall_boxes_left(ship, "starboard" if cur_side_sign > 0.0 else "port")
	var allow_sw_flip: bool = absi(port_lost - stbd_lost) >= 2 or cur_side_left <= 1
	var best_score := -9999.0
	var best_count := -1
	var best_turn := INF
	var best := current
	for step in range(0, 360, BROADSIDE_STEP_DEG):
		var heading := deg_to_rad(float(step))
		var rel_ang: float = wrapf(to_at_ang - heading, -PI, PI)
		var count := 0
		for sp in specs:
			var hw: float = float(sp["half_rad"])
			if hw >= PI - 0.001 or absf(wrapf(rel_ang - float(sp["center"]), -PI, PI)) <= hw:
				count += int(sp["count"])
		# Prefer presenting the fresher, less-damaged sidewall toward the enemy when difference is meaningful
		var sw_pen: float = 0.0
		if absf(rel_ang) > 0.35 and absf(rel_ang) < PI - 0.35:
			if allow_sw_flip:
				sw_pen = float(stbd_lost if rel_ang > 0.0 else port_lost) * 0.65
			if cur_side_sign != 0.0 and ((rel_ang > 0.0) == (cur_side_sign > 0.0)):
				sw_pen -= 0.35
		var h_score: float = float(count) - sw_pen
		var turn_amount := absf(wrapf(heading - current, -PI, PI))
		if h_score > best_score + 0.01 or (absf(h_score - best_score) <= 0.01 and turn_amount < best_turn):
			best_score = h_score
			best_count = count
			best_turn = turn_amount
			best = heading
	return {"heading": best, "count": best_count, "total": total}


# Should this ship (or a formation's lead) swing broadside now? Returns {"active", "heading", "count",
# "total", "now"}: "now" is how many tubes bear on the present course (bow-on, toward the target).
# It turns inside firing range plus a margin, but only when that gains tubes, and only while it is
# closing fast enough to keep coming on the drift (otherwise it keeps the drive on and closes).
func _ai_broadside_setup(ship: Dictionary, target: Dictionary, range_now: float) -> Dictionary:
	var none := {"active": false, "heading": float(ship["facing"]), "count": 0, "total": 0, "now": 0}
	if range_now > g.AI_FIRE_RANGE + BROADSIDE_SETUP_MARGIN or int(ship["magazine"]) <= 0:
		return none
	var believed: Vector2 = g._ai_believed_pos(target)
	var bow_heading := (believed - Vector2(ship["pos"])).angle()
	var best := _ai_best_heading(ship, believed)
	var now := int(g._tubes_bearing(ship, {"pos": believed}, bow_heading)["count"])
	if int(best["count"]) <= now:
		return none
	if range_now > g.AI_FIRE_RANGE:
		var to_delta: Vector2 = believed - Vector2(ship["pos"])
		var to_target: Vector2 = to_delta.normalized() if to_delta.length_squared() > 1e-6 else Vector2.RIGHT
		var closing: float = (Vector2(ship["vel"]) - Vector2(target["vel"])).dot(to_target)
		# Build 92: don't cut engines out of firing range if under missile attack or closing slowly; close at full burn first.
		if closing < 1.2 or _ai_under_fire(ship):
			return none
	return {"active": true, "heading": float(best["heading"]), "count": int(best["count"]), "total": int(best["total"]), "now": now}


# One log line when a ship starts turning broadside, and a count of cycles it has waited for the turn.
func _note_broadside(ai: Dictionary, target: Dictionary, setup: Dictionary) -> void:
	var key := "%s:%d" % [str(target["id"]), int(setup["count"])]
	if str(ai.get("ai_bs_logged", "")) != key:
		ai["ai_bs_logged"] = key
		g._log("[color=#ff9070]%s turns broadside to bring %d of %d tubes to bear on %s (%d bear bow-on).[/color]" % [
			g._shown_name(ai), int(setup["count"]), int(setup["total"]), g._shown_name(target), int(setup["now"])])


func _ai_plan(ai: Dictionary) -> void:
	var plan: Array = []
	ai["ai_fire_plan"] = plan
	if not bool(ai["alive"]):
		return
	if bool(ai.get("withdrawing", false)):
		return   # Build 85: the fleet is withdrawing: no salvos, and the helm stays set for the map edge
	var target: Dictionary = g._target_of(ai)
	if target.is_empty():
		return
	ai["ai_target_id"] = str(target["id"])
	# Steering goes for where the enemy believes the target is (it may be hiding or lost).
	var doc: Dictionary = _ai_doctrine(ai)
	var believed: Vector2 = g._ai_believed_pos(target)
	var range_to_target: float = Vector2(ai["pos"]).distance_to(believed)
	ai["coast"] = false
	if not bool(ai.get("ai_withdraw", false)) and float(g._health_fraction(ai)) <= float(doc.get("retreat_hp", 0.30)):
		ai["ai_withdraw"] = true
		g._log("[color=#ff9070]%s breaks off under heavy damage to preserve its hull.[/color]" % g._shown_name(ai))
	if bool(ai.get("ai_withdraw", false)):
		# Badly hurt: duck behind a nearby solid LOS occluder if available, otherwise turn away at full thrust.
		var retreat_hdg: float = (Vector2(ai["pos"]) - believed).angle()
		if g.terrain_ops != null and not g.terrain_ops.get_occluders().is_empty():
			var best_cover_d: float = 85.0
			for occ in g.terrain_ops.get_occluders():
				var oc_p: Vector2 = Vector2(occ["pos"])
				var oc_r: float = float(occ["radius"])
				var d_oc: float = Vector2(ai["pos"]).distance_to(oc_p)
				if d_oc < best_cover_d:
					var away_from_foe: Vector2 = (oc_p - believed).normalized()
					var shelter_pt: Vector2 = oc_p + away_from_foe * (oc_r + 8.0)
					if Vector2(ai["pos"]).distance_to(shelter_pt) > 5.0:
						best_cover_d = d_oc
						retreat_hdg = (shelter_pt - Vector2(ai["pos"])).angle()
		if g.terrain_ops != null:
			var av_ret: Dictionary = g.terrain_ops.avoid_occluders_heading(Vector2(ai["pos"]), Vector2(ai.get("vel", Vector2.ZERO)), retreat_hdg, 24.0)
			retreat_hdg = float(av_ret.get("heading", retreat_hdg))
		ai["plan_facing"] = retreat_hdg
		ai["plan_thrust"] = 1.0
		return
	ai["ai_bs_count"] = 0
	if str(ai.get("ai_escort_of", "")) == "" and g._formation_of(ai).is_empty():
		# Escorts are steered every tick by _ai_steer; everyone else closes to doctrinal hold range.
		var doc_hold_range: float = float(g.AI_HOLD_RANGE) * float(doc.get("hold_mult", 1.0))
		var bow_ang: float = (believed - Vector2(ai["pos"])).angle()
		# Build 411 (Packet 12): Anchor near friendly (hostile-owned) Orbital Forts when holding at range.
		var fort_anchor_hdg: float = bow_ang
		var anchored_fort := false
		if g.scenario_rt != null and range_to_target > doc_hold_range * 0.85:
			for t_item in g.scenario_rt.terrain:
				var td: Dictionary = t_item
				if str(td.get("kind", "")) == "station" and str(td.get("infra_kind", "")) == "fort" and str(td.get("owner_side", "")) == "hostile" and not bool(td.get("fouled", false)) and not bool(td.get("suppressed", false)):
					var fp: Vector2 = Vector2(td["pos"])
					var d_f: float = Vector2(ai["pos"]).distance_to(fp)
					if d_f > 22.0 and d_f <= 95.0:
						fort_anchor_hdg = (fp - Vector2(ai["pos"])).angle()
						anchored_fort = true
						break
		if range_to_target <= 18.0 or (int(ai["magazine"]) <= 0 and range_to_target <= 40.0):
			# Build 343: Close-range or out-of-ammo slashing broadside pass (protects unshielded throat).
			if bool(ai.get("bow_wall_capable", false)):
				ai["bow_wall"] = false
			var p_left: int = DamageResolverType.sidewall_boxes_left(ai, "port")
			var s_left: int = DamageResolverType.sidewall_boxes_left(ai, "starboard")
			var cur_rel_ai: float = wrapf(bow_ang - float(ai["facing"]), -PI, PI)
			var side_sign: float = 1.0 if cur_rel_ai >= 0.0 else -1.0
			if p_left - s_left >= 2:
				side_sign = -1.0
			elif s_left - p_left >= 2:
				side_sign = 1.0
			elif (side_sign > 0.0 and s_left <= 1 and p_left > s_left) or (side_sign < 0.0 and p_left <= 1 and s_left > p_left):
				side_sign = -side_sign
			var slash_deg: float = 72.0 if range_to_target <= 10.0 else 48.0
			var slash_hdg: float = wrapf(bow_ang + deg_to_rad(slash_deg * side_sign), -PI, PI)
			if g.terrain_ops != null:
				var av_sl: Dictionary = g.terrain_ops.avoid_occluders_heading(Vector2(ai["pos"]), Vector2(ai.get("vel", Vector2.ZERO)), slash_hdg, 20.0)
				slash_hdg = float(av_sl.get("heading", slash_hdg))
			ai["plan_facing"] = slash_hdg
			ai["coast"] = false
			if range_to_target <= 10.0:
				var tgt_spd: float = Vector2(target.get("vel", Vector2.ZERO)).length()
				ai["plan_thrust"] = clampf(tgt_spd / maxf(0.1, float(ai["max_speed"])), 0.35, 0.70)
			else:
				ai["plan_thrust"] = 0.75
		else:
			var desired_hdg: float = fort_anchor_hdg if anchored_fort else bow_ang
			# Build 411 (Packet 12): Use Bow Wall on bow-on approach; skirt dense asteroid belts & solid occluders.
			if bool(ai.get("bow_wall_capable", false)):
				ai["bow_wall"] = range_to_target > 22.0
			if g.scenario_rt != null and not g.scenario_rt.terrain.is_empty():
				var probe_pt: Vector2 = Vector2(ai["pos"]) + Vector2.RIGHT.rotated(desired_hdg) * 26.0
				for ti_b in g.scenario_rt.terrain:
					var tdb: Dictionary = ti_b
					if str(tdb.get("kind", "")) == "asteroid" and str(tdb.get("density", "standard")) == "dense":
						var bp: Vector2 = Vector2(tdb["pos"])
						var br: float = float(tdb.get("radius", 18.0))
						if probe_pt.distance_to(bp) < br * 0.95:
							var side_b: float = 1.0 if (bp - Vector2(ai["pos"])).cross(Vector2.RIGHT.rotated(desired_hdg)) >= 0.0 else -1.0
							desired_hdg = wrapf(desired_hdg + deg_to_rad(38.0 * side_b), -PI, PI)
							break
			if g.terrain_ops != null:
				var av_des: Dictionary = g.terrain_ops.avoid_occluders_heading(Vector2(ai["pos"]), Vector2(ai.get("vel", Vector2.ZERO)), desired_hdg, 26.0)
				desired_hdg = float(av_des.get("heading", desired_hdg))
			ai["plan_facing"] = desired_hdg
			ai["plan_thrust"] = 1.0 if (range_to_target > doc_hold_range or anchored_fort) else float(doc.get("hold_thrust", g.AI_HOLD_THRUST))
			# Build 83: close enough to shoot, the captain turns broadside and coasts (as the player's Broadside does).
			var setup := _ai_broadside_setup(ai, target, range_to_target)
			if bool(setup["active"]) and not anchored_fort:
				var bs_hdg: float = float(setup["heading"])
				if g.terrain_ops != null:
					var av_bs: Dictionary = g.terrain_ops.avoid_occluders_heading(Vector2(ai["pos"]), Vector2(ai.get("vel", Vector2.ZERO)), bs_hdg, 20.0)
					bs_hdg = float(av_bs.get("heading", bs_hdg))
				ai["plan_facing"] = bs_hdg
				ai["coast"] = true
				ai["ai_bs_count"] = int(setup["count"])
				if bool(ai.get("bow_wall_capable", false)):
					ai["bow_wall"] = false
				_note_broadside(ai, target, setup)
	elif not g._formation_of(ai).is_empty():
		# A formation member follows its anchor's heading; it knows how many tubes the turn should give it.
		var member_setup := _ai_broadside_setup(ai, target, range_to_target)
		if bool(member_setup["active"]):
			ai["ai_bs_count"] = int(member_setup["count"])
	# Cycles in a row this ship has still had too few tubes bearing for its broadside (a cripple stops waiting).
	if int(ai["ai_bs_count"]) > 0 and float(g._tubes_bearing(ai, target, float(ai["facing"]))["count"]) < float(ai["ai_bs_count"]) * BROADSIDE_READY_SHARE:
		ai["ai_bs_waited"] = int(ai.get("ai_bs_waited", 0)) + 1
	else:
		ai["ai_bs_waited"] = 0
	if bool(g._bridge_state(ai)["gone"]) or not StealthType.weapons_on(ai):
		return
	var range_now: int = int(round(Vector2(ai["pos"]).distance_to(Vector2(target["pos"]))))
	var target_contact: String = g.contact_manager.quality_name("hostile", str(target["id"]))
	if not g.contact_manager.can_target("hostile", str(target["id"])):
		if range_now <= g.AI_FIRE_RANGE:
			g._log("%s holds missile fire: %s contact quality is %s, not TARGET QUALITY." % [g._shown_name(ai), g._shown_name(target), target_contact])
		return
	# Build 79: the captain judges whether and how to fire (_ai_fire_decision).
	var decision: Dictionary = _ai_fire_decision(ai, target, float(range_now))
	if not bool(decision["fire"]):
		ai["ai_hold_reason"] = str(decision["why"])
		return
	ai["ai_hold_reason"] = ""
	var salvo_cap: int = _ai_salvo_cap(ai, Vector2(target["pos"]))
	var remaining_ammo: int = int(ai["magazine"])
	var use_ballistic: bool = bool(decision["ballistic"])
	var drift_s: float = float(decision["delay"])
	for fire_time in g.AI_SALVO_TIMES:
		var salvo_size: int = mini(salvo_cap, remaining_ammo)
		if salvo_size <= 0:
			break
		var activation_delay: float = maxf(0.5, drift_s - float(fire_time)) if use_ballistic else 0.0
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

# Build 92: true when enemy fleet is taking missile fire (in-flight friendly salvos or battle damage).
func _ai_under_fire(ai: Dictionary) -> bool:
	if float(g._health_fraction(ai)) < 0.99:
		return true
	for m in g.missiles:
		if not bool(m["dead"]) and not bool(m.get("lost", false)) and not bool(m.get("probe", false)) and not g._is_hostile_salvo(m):
			return true
	return false

func _ai_fire_decision(ai: Dictionary, target: Dictionary, range_now: float) -> Dictionary:
	if range_now <= g.AI_FIRE_RANGE:
		return {"fire": true, "ballistic": range_now > g.AI_BALLISTIC_MIN_RANGE, "delay": g.AI_COMMON_ACTIVATION_DELAY, "why": ""}
	var fire_delta: Vector2 = Vector2(target["pos"]) - Vector2(ai["pos"])
	var to_target: Vector2 = fire_delta.normalized() if fire_delta.length_squared() > 1e-6 else Vector2.RIGHT
	var closing: float = (Vector2(ai["vel"]) - Vector2(target["vel"])).dot(to_target)
	var under_fire: bool = _ai_under_fire(ai)
	# Build 92: missiles eject at BALLISTIC_LAUNCH_SPEED (~3 hex/s) on top of ship velocity, so even a
	# slow capital ship closing slowly can lob ballistic salvos once the enemy opens fire.
	var eff_closing: float = closing + (g.BALLISTIC_LAUNCH_SPEED if under_fire else 0.0)
	if eff_closing < g.AI_LONG_MIN_CLOSING:
		return {"fire": false, "ballistic": false, "delay": 0.0, "why": "not closing fast enough for a long shot"}
	var drift: float = (range_now - g.AI_FIRE_RANGE * 0.9) / maxf(0.5, closing + g.BALLISTIC_LAUNCH_SPEED * 0.5)
	if drift > g.AI_LONG_DRIFT_MAX:
		return {"fire": false, "ballistic": false, "delay": 0.0, "why": "too far even for a ballistic shot (%.0f s drift)" % drift}
	var full: float = float(maxi(1, int(ai.get("magazine_max", ai["magazine"]))))
	if float(ai["magazine"]) / full < g.AI_LONG_SHOT_MAG:
		return {"fire": false, "ballistic": false, "delay": 0.0, "why": "saving missiles for a closer shot"}
	var salvo: int = _ai_salvo_cap(ai, Vector2(target["pos"]))
	var est_hits: int = int(g._estimate(ai, target, maxi(1, salvo))["hits"])
	var through: float = float(est_hits) / float(maxi(1, salvo))
	if not under_fire and through < LONG_SHOT_MIN_THROUGH:
		return {"fire": false, "ballistic": false, "delay": 0.0, "why": "a long shot would mostly be stopped (about %d%% expected to get through)" % int(round(through * 100.0))}
	return {"fire": true, "ballistic": true, "delay": maxf(g.AI_COMMON_ACTIVATION_DELAY, drift), "why": ""}

func _run_ai_fire_plan(ai: Dictionary) -> void:
	if not bool(ai["alive"]):
		return
	for order in ai.get("ai_fire_plan", []):
		if bool(order["fired"]) or g.cycle_t + g.QUEUE_EPSILON < float(order["t"]):
			continue
		order["fired"] = true
		var target: Dictionary = g._ship(str(order["target_id"]))
		if target.is_empty() or not bool(target.get("alive", false)):
			target = g._nearest_enemy(ai, false, true)
			if target.is_empty():
				continue
		# The ballistic choice was made at cycle start. Re-check the range now that the salvo is fired.
		var range_now: int = int(round(Vector2(ai["pos"]).distance_to(Vector2(target["pos"]))))
		var is_tot_sync: bool = bool(order.get("tot_sync", false))
		var ballistic: bool = bool(order.get("ballistic", false))
		var activation_delay: float = float(order.get("activation_delay", 0.0))
		if not is_tot_sync or float(range_now) < 18.0:
			var mode: Dictionary = FleetCommanderType.resolve_fire_mode(
				ballistic, activation_delay, float(range_now), g.AI_BALLISTIC_MIN_RANGE)
			ballistic = bool(mode["ballistic"])
			activation_delay = float(mode["activation_delay"])
			if bool(mode["switched"]):
				g._log("%s re-checks its salvo at range %d: too close for ballistic, launching powered." % [g._shown_name(ai), range_now])
		# Build 83: a ship still swinging broadside holds the salvo until enough tubes bear, then fires.
		var bearing := int(g._tubes_bearing(ai, target, float(ai["facing"]))["count"])
		var wanted := int(ai.get("ai_bs_count", 0))
		if wanted > 0 and float(bearing) < float(wanted) * BROADSIDE_READY_SHARE and float(range_now) > g.AI_BALLISTIC_MIN_RANGE:
			var turning := absf(wrapf(float(ai["plan_facing"]) - float(ai["facing"]), -PI, PI)) > deg_to_rad(3.0)
			if turning and int(ai.get("ai_bs_waited", 0)) <= BROADSIDE_MAX_WAIT_CYCLES:
				var later: float = g.cycle_t + BROADSIDE_WAIT_S
				if later < g.CYCLE_SECONDS - g.QUEUE_EPSILON:
					order["t"] = later
					order["fired"] = false
					order["activation_delay"] = maxf(0.5, float(order.get("activation_delay", 0.0)) - BROADSIDE_WAIT_S)
				continue
		# Build 97 enemy parity: use off-bore combined tubes (Build 90 Option 1) when ballistic,
		# participating in a linked salvo, or when fewer than half the ship's planned tubes bear.
		var link_id: int = int(order.get("link_id", 0))
		var use_off_bore: bool = ballistic or link_id > 0 or bearing == 0 or (wanted > 0 and bearing * 2 < wanted)
		if bearing == 0 and not use_off_bore:
			continue
		# The enemy crew can fumble too: a late salvo goes back on the plan, a botched one is lost.
		if not bool(order.get("fumble_checked", false)):
			order["fumble_checked"] = true
			var slip: String = str(g._crew_fumble(ai, "TAC", "a salvo"))
			if slip == "fail":
				continue
			if slip.begins_with("delay:"):
				var late: float = g.cycle_t + float(slip.trim_prefix("delay:"))
				if late < g.CYCLE_SECONDS - g.QUEUE_EPSILON:
					order["t"] = late
					order["fired"] = false
				continue
		var m_type: String = str(order.get("missile_type", "standard"))
		g._launch(ai, target, int(order["n"]), m_type == "probe", [], ballistic, activation_delay, use_off_bore, link_id, m_type)

# The enemy commander decides targets, escorts and withdrawals for the whole enemy fleet, then each
# enemy ship plans its own movement and salvos. It only sees friendlies its sensors hold.
func _ai_plan_all() -> void:
	# Before the enemy has seen anything, it expects your fleet where it was when the battle began.
	if g.ai_search_point == null:
		var living_friends: Array = g._living(g.friendlies)
		if not living_friends.is_empty():
			var centre := Vector2.ZERO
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
	var previous: Dictionary = g.commander_plan
	g.commander_plan = FleetCommanderType.plan(hostile_views, friendly_views, previous)
	g._log_commander(previous, g.commander_plan)
	g._ai_consider_ping()
	var assign: Dictionary = g.commander_plan["assign"]
	var escort: Dictionary = g.commander_plan["escort"]
	var withdraw: Dictionary = g.commander_plan["withdraw"]
	for s in g.hostiles:
		var sid: String = str(s["id"])
		if assign.has(sid):
			s["ai_target_id"] = str(assign[sid])
		s["ai_escort_of"] = str(escort.get(sid, ""))
		s["escort_partner"] = s["ai_escort_of"] != ""
		s["ai_withdraw"] = withdraw.has(sid)
	_ai_spread_fire()
	# Enemy formation: ships detached to escort or withdraw leave it; healthy detached ships rejoin.
	for s in g.hostiles:
		if not g._formation_of(s).is_empty() and (bool(s.get("ai_withdraw", false)) or str(s.get("ai_escort_of", "")) != ""):
			g._leave_formation(s)
	_ai_rejoin_formations()
	g._ai_steer_formations()
	_ai_manage_stealth_and_escorts()
	_ai_manage_ew_modes()
	g.engineering_ops._ai_manage_engineering()
	for s in g.hostiles:
		_ai_plan(s)
	_ai_assign_special_missiles()
	_ai_coordinate_linked_salvos()
	_ai_coordinate_tot_salvos()


# Build 200: Healthy enemy ships that previously detached (e.g. finished escorting or rallied)
# smoothly rejoin the main hostile formation if within 70 hexes and not running dark/withdrawing.
func _ai_rejoin_formations() -> void:
	var target_fid: int = 0
	var target_members: Array = []
	for fid_raw in g.formations.keys():
		var fid: int = int(fid_raw)
		var form: Dictionary = g.formations[fid]
		var mems: Array = g._formation_members(form, g.ship_index)
		if mems.is_empty():
			continue
		if not g._is_hostile(mems[0]):
			continue
		if mems.size() > target_members.size():
			target_fid = fid
			target_members = mems
	if target_fid <= 0 or target_members.is_empty():
		return
	var target_form: Dictionary = g.formations[target_fid]
	var anchor: Dictionary = target_form.get("anchor", {})
	var anchor_pos: Vector2 = Vector2(anchor.get("pos", target_members[0]["pos"]))
	var rejoined: bool = false
	for s in g.hostiles:
		if not bool(s.get("alive", false)):
			continue
		if int(s.get("formation_id", 0)) > 0:
			continue
		if bool(s.get("ai_withdraw", false)) or str(s.get("ai_escort_of", "")) != "":
			continue
		if StealthType.active(s) or str(s.get("silent", "loud")) != "loud":
			continue
		if float(g._health_fraction(s)) < 0.60 or str(g._disabled_reason(s)) != "":
			continue
		if Vector2(s["pos"]).distance_to(anchor_pos) > 70.0:
			continue
		s["formation_id"] = target_fid
		s.erase("dest")
		s.erase("waypoints")
		target_members.append(s)
		rejoined = true
	if rejoined:
		g._plan_formation(target_fid, target_members, true)


# Build 99 enemy parity: pick special missile loadouts (Extended-Range, EW / Jammer, Stealth) for AI salvos.
func _ai_assign_special_missiles() -> void:
	var ew_sent_for := {}
	for s in g.hostiles:
		if not bool(s["alive"]):
			continue
		var std_range: float = float(g.MissileControllerType.powered_range(g.MissileControllerType.powered_endurance_for_size(int(s["missile_size"])), g.MISSILE_SPEED))
		var mag_frac: float = float(s["magazine"]) / float(maxi(1, int(s.get("magazine_max", s["magazine"]))))
		var is_light: bool = int(s.get("hull_max", 200)) <= 160
		for order in s.get("ai_fire_plan", []):
			var tid: String = str(order.get("target_id", ""))
			var tgt: Dictionary = g._ship(tid)
			if tgt.is_empty():
				continue
			var r_now: float = Vector2(s["pos"]).distance_to(Vector2(tgt["pos"]))
			var lead_ok: bool = float(order["t"]) < 1.0 and not ew_sent_for.has(tid)
			var fouled_now: bool = bool(g._sensors_fouled(tgt))
			var pick: String = MissileTypesType.choose_ai_type(r_now, std_range, mag_frac, lead_ok, is_light, fouled_now, g.damage_rng, MissileTypesType.ensure_ship_stocks(s))
			order["missile_type"] = pick
			if pick == "ew":
				ew_sent_for[tid] = true
				order["n"] = mini(int(order["n"]), 6)


# Build 97 / 199 enemy parity: enemy ships in formations share CM cover, escorts adapt PD reserves,
# and undetected light/medium enemy ships can run silent or go wedge-down dark for ambushes.
func _ai_manage_stealth_and_escorts() -> void:
	var live_hostiles: int = 0
	for hs in g.hostiles:
		if bool(hs["alive"]):
			live_hostiles += 1
	for s in g.hostiles:
		if not bool(s["alive"]):
			continue
		var sid: String = str(s["id"])
		var in_form: bool = not g._formation_of(s).is_empty()
		var is_esc: bool = str(s.get("ai_escort_of", "")) != ""
		s["cm_cover"] = in_form or is_esc
		var self_threat: bool = g._ship_under_threat(s, g.SCREEN_SELF_THREAT_RANGE)
		s["escort_pd_reserve"] = 50 if (is_esc and self_threat) else (25 if self_threat else 0)
		var ship_seen: bool = bool(g.contact_manager.is_currently_detected("friendly", sid))
		var target: Dictionary = g._target_of(s)
		var believed: Vector2 = g._ai_believed_pos(target) if not target.is_empty() else Vector2(s["pos"])
		var dist_t: float = Vector2(s["pos"]).distance_to(believed) if not target.is_empty() else 999.0
		var to_tgt: Vector2 = (believed - Vector2(s["pos"])).normalized() if dist_t > 0.1 else Vector2.RIGHT
		var closing: float = Vector2(s["vel"]).dot(to_tgt)
		var pers: String = str((s.get("captain", {}) as Dictionary).get("personality", "steady"))
		var light_hull: bool = int(s.get("hull_max", 200)) <= 180
		var under_fire_ship: bool = float(g._health_fraction(s)) < 0.99 or self_threat
		var withdrawing_ship: bool = bool(s.get("ai_withdraw", false)) or bool(s.get("withdrawing", false))
		# Build 199: Wedge-down dark ambush for undetected lone flankers coasting toward the player.
		if StealthType.is_dark(s):
			if ship_seen or under_fire_ship or withdrawing_ship or dist_t <= float(g.AI_FIRE_RANGE) + 35.0:
				if StealthType.wake(s, float(g.game_time)):
					g._record_event("stealth", {"ship_id": sid, "mode": StealthType.mode(s)})
			continue
		if StealthType.is_waking(s):
			continue
		if not ship_seen and light_hull and not in_form and not is_esc and live_hostiles >= 2 \
				and not withdrawing_ship and not under_fire_ship and not QShipOpsType.is_disguised(s) \
				and dist_t > float(g.AI_FIRE_RANGE) + 45.0 and closing >= 0.8 and pers in ["cautious", "steady"]:
			if StealthType.go_dark(s):
				g.sensor_contact_ops._apply_dark(s)
				g._record_event("stealth", {"ship_id": sid, "mode": StealthType.mode(s)})
				continue
		# Per-ship silent running while undetected outside firing range (even if heavier consorts are spotted).
		if not ship_seen and light_hull and not withdrawing_ship and dist_t > float(g.AI_FIRE_RANGE) + 15.0 \
				and pers in ["cautious", "steady", "compassionate"] and not under_fire_ship:
			if SilentRunningType.mode(s) == "loud":
				SilentRunningType.go_silent(s)
				g._record_event("silent_running", {"ship_id": sid, "mode": "silent"})
		elif SilentRunningType.is_silent(s) and (dist_t <= float(g.AI_FIRE_RANGE) or ship_seen or under_fire_ship or withdrawing_ship):
			SilentRunningType.go_loud(s, float(g.game_time))
			g._record_event("silent_running", {"ship_id": sid, "mode": "waking"})


# Build 251: Faction-doctrine Active EW mode decisions for hostile AI ships.
func _ai_manage_ew_modes() -> void:
	var p_range: float = float(g.PASSIVE_SHIP_RANGE)
	var fire_r: float = float(g.AI_FIRE_RANGE)
	const EW_THREAT_R2: float = 45.0 * 45.0
	var friendly_salvos_by_target: Dictionary = {}
	for m_item in (g.missiles as Array):
		var m: Dictionary = m_item
		if bool(m.get("dead", false)) or bool(g._is_hostile_salvo(m)):
			continue
		var mtgt_id: String = str((m.get("target", {}) as Dictionary).get("id", ""))
		if mtgt_id != "":
			if not friendly_salvos_by_target.has(mtgt_id):
				friendly_salvos_by_target[mtgt_id] = []
			(friendly_salvos_by_target[mtgt_id] as Array).append(m)
	for s_item in (g.hostiles as Array):
		var s: Dictionary = s_item
		if not bool(s["alive"]):
			continue
		var sid: String = str(s["id"])
		var cur_mode: String = DefenseResolverType.ew_mode(s)
		var desired: String = "passive"
		if StealthType.active(s) or SilentRunningType.is_silent(s) or QShipOpsType.is_disguised(s):
			desired = "passive"
		else:
			var doc: Dictionary = _ai_doctrine(s)
			var jam_thresh: int = int(doc.get("ew_jam_threshold", 7))
			var burn_pref: bool = bool(doc.get("ew_burn_pref", false))
			var s_pos: Vector2 = Vector2(s["pos"])
			var inbound_n: int = 0
			for m_item in (friendly_salvos_by_target.get(sid, []) as Array):
				var m: Dictionary = m_item
				if s_pos.distance_squared_to(Vector2(m["pos"])) <= EW_THREAT_R2:
					inbound_n += int(m.get("n", 0))
			var withdrawing_ship: bool = bool(s.get("ai_withdraw", false)) or bool(s.get("withdrawing", false))
			var hp_frac: float = float(g._health_fraction(s))
			var target: Dictionary = g._target_of(s)
			var tgt_seen: bool = false
			var tgt_jamming: bool = false
			var dist_t: float = 999.0
			if not target.is_empty():
				var tid: String = str(target["id"])
				tgt_seen = bool(g.contact_manager.is_currently_detected("hostile", tid))
				tgt_jamming = DefenseResolverType.ew_mode(target) == "jamming"
				dist_t = s_pos.distance_to(g._ai_believed_pos(target))
			if inbound_n >= jam_thresh or (withdrawing_ship and inbound_n >= 3) or (hp_frac < 0.55 and inbound_n >= 4):
				desired = "jamming"
			elif inbound_n < 3 and not withdrawing_ship:
				if not tgt_seen and not target.is_empty() and dist_t <= p_range * 1.35:
					desired = "burn_through"
				elif tgt_seen and dist_t <= fire_r + 12.0 and int(s.get("magazine", 0)) > 0 and (burn_pref or tgt_jamming):
					desired = "burn_through"
		if desired != cur_mode:
			s["ew_mode"] = desired
			g._record_event("ew_mode", {"ship_id": sid, "mode": desired})
			if desired != "passive" and int(g._id_stage(s)) >= 2:
				var tag: String = "Active Jamming (+2 ECM)" if desired == "jamming" else "Sensor Burn-Through (+30% sensors)"
				g._log("[color=#ffb86c]EW CONTACT: %s shifts emissions to %s.[/color]" % [g._shown_name(s), tag])


# Build 97 enemy parity (C3.17): when 2+ enemy ships in light-speed comms range plan to fire on the
# same target at the same launch slot (T+0 or T+4), link their salvos via a rendezvous point so
# their missiles arrive as ONE combined wave against player ECM, CMs, and PD.
func _ai_coordinate_linked_salvos() -> void:
	var by_slot_target := {}
	for s in g.hostiles:
		if not bool(s["alive"]):
			continue
		for order in s.get("ai_fire_plan", []):
			var t_slot: float = float(order["t"])
			if t_slot > 4.5 or str(order.get("missile_type", "standard")) in ["ew", "stealth", "probe"]:
				continue
			var tid: String = str(order["target_id"])
			if tid == "":
				continue
			var k: String = "%.1f|%s" % [t_slot, tid]
			if not by_slot_target.has(k):
				by_slot_target[k] = []
			(by_slot_target[k] as Array).append({"ship": s, "order": order})
	for k in by_slot_target.keys():
		var entries: Array = by_slot_target[k]
		if entries.size() < 2:
			continue
		var lead_ship: Dictionary = entries[0]["ship"]
		var target: Dictionary = g._ship(str(entries[0]["order"]["target_id"]))
		if target.is_empty() or not bool(target.get("alive", false)):
			continue
		var joined: Array = []
		var centroid := Vector2.ZERO
		for entry in entries:
			var sh: Dictionary = entry["ship"]
			var lag: float = LightSpeedType.lag_seconds(Vector2(sh["pos"]).distance_to(Vector2(lead_ship["pos"])))
			if lag <= g.LINK_MAX_COORD_S:
				joined.append(entry)
				centroid += Vector2(sh["pos"])
		if joined.size() < 2:
			continue
		centroid /= float(joined.size())
		var to_tgt: Vector2 = Vector2(target["pos"]) - centroid
		var tgt_dist: float = to_tgt.length()
		if tgt_dist < 22.0:
			continue
		var to_dir: Vector2 = to_tgt.normalized()
		var max_proj: float = 0.0
		for entry in joined:
			max_proj = maxf(max_proj, (Vector2(entry["ship"]["pos"]) - centroid).dot(to_dir))
		var rv_dist: float = minf(max_proj + g.LINK_RV_LEAD, maxf(4.0, tgt_dist * 0.42))
		var rv: Vector2 = centroid + to_dir * rv_dist
		var lid: int = int(g.next_link_id)
		g.next_link_id = lid + 1
		var any_ball: bool = bool(joined[0]["order"].get("ballistic", false))
		var act_d: float = float(joined[0]["order"].get("activation_delay", 0.0))
		g.link_groups[lid] = {
			"rv": rv,
			"target_id": str(target["id"]),
			"expected": joined.size(),
			"arrived_at": -1.0,
			"merged": false,
			"ballistic": any_ball,
			"activation_delay": act_d,
			"side": "hostile",
		}
		for entry in joined:
			entry["order"]["link_id"] = lid
			entry["order"]["ballistic"] = any_ball
			entry["order"]["activation_delay"] = act_d


# Build 199 enemy parity: Time-on-Target (ToT) synchronization for 2+ unlinked enemy ships
# engaging the same target from meaningfully different ranges using MissileController.tot_launch_plan().
func _ai_coordinate_tot_salvos() -> void:
	var by_target: Dictionary = {}
	for s in g.hostiles:
		if not bool(s["alive"]) or not StealthType.weapons_on(s):
			continue
		var first_order: Dictionary = {}
		for order_item in (s.get("ai_fire_plan", []) as Array):
			var order: Dictionary = order_item
			if int(order.get("link_id", 0)) > 0:
				continue
			if str(order.get("missile_type", "standard")) in ["ew", "probe"]:
				continue
			if float(order.get("t", 99.0)) <= 1.0:
				first_order = order
				break
		if first_order.is_empty():
			continue
		var tid: String = str(first_order.get("target_id", ""))
		if tid == "":
			continue
		if not by_target.has(tid):
			by_target[tid] = []
		(by_target[tid] as Array).append({"ship": s, "order": first_order})
	var drive_spd: float = float(g.MISSILE_SPEED)
	var ball_spd: float = float(g.BALLISTIC_LAUNCH_SPEED)
	var cyc_s: float = float(g.CYCLE_SECONDS)
	var gt: float = float(g.game_time)
	for tid_key in by_target.keys():
		var entries: Array = by_target[tid_key]
		if entries.size() < 2:
			continue
		var target: Dictionary = g._ship(str(tid_key))
		if target.is_empty() or not bool(target.get("alive", false)):
			continue
		var tgt_pos: Vector2 = Vector2(target["pos"])
		var tgt_vel: Vector2 = Vector2(target["vel"])
		var min_d: float = INF
		var max_d: float = 0.0
		var ship_entries: Array = []
		for item in entries:
			var entry: Dictionary = item
			var sh: Dictionary = entry["ship"]
			var ord: Dictionary = entry["order"]
			var sp: Vector2 = Vector2(sh["pos"])
			var d: float = sp.distance_to(tgt_pos)
			min_d = minf(min_d, d)
			max_d = maxf(max_d, d)
			var m_type: String = str(ord.get("missile_type", "standard"))
			var m_size: int = int(sh.get("missile_size", 1))
			var tech_d: Dictionary = sh.get("strategic_tech", {})
			var endur: float = MissileControllerType.powered_endurance_for_size(m_size) * MissileTypesType.endurance_mult(m_type) * float(tech_d.get("endurance_mult", 1.0))
			ship_entries.append({
				"ship": sh,
				"order": ord,
				"pos": sp,
				"vel": Vector2(sh["vel"]),
				"target_pos": tgt_pos,
				"target_vel": tgt_vel,
				"endurance": endur,
			})
		if max_d - min_d < 12.0:
			continue
		var desired_imp: float = MissileControllerType.auto_tot_impact_delay(
			ship_entries, 0.0, false, 0.0, drive_spd, ball_spd)
		var planned: Array = []
		for se_item in ship_entries:
			var se: Dictionary = se_item
			var plan: Dictionary = MissileControllerType.tot_launch_plan(
				Vector2(se["pos"]), Vector2(se["vel"]), tgt_pos, tgt_vel,
				desired_imp, false, 0.0, drive_spd, ball_spd, cyc_s, float(se["endurance"]))
			if bool(plan["feasible"]) and bool(plan["within_cycle"]) and bool(plan["within_endurance"]):
				planned.append({"ship": se["ship"], "order": se["order"], "plan": plan})
		if planned.size() < 2:
			continue
		var detected_n: int = 0
		for p_item in planned:
			var p_rec: Dictionary = p_item
			var sh_p: Dictionary = p_rec["ship"]
			var ord_p: Dictionary = p_rec["order"]
			var pl: Dictionary = p_rec["plan"]
			var l_delay: float = float(pl["launch_delay"])
			var use_ball: bool = bool(pl["use_ballistic"])
			var use_act: float = float(pl["use_activation"]) if use_ball else 0.0
			ord_p["t"] = l_delay
			ord_p["ballistic"] = use_ball
			ord_p["activation_delay"] = use_act
			ord_p["activation_time"] = gt + l_delay + use_act
			ord_p["tot_sync"] = true
			if bool(g.contact_manager.is_currently_detected("friendly", str(sh_p["id"]))):
				detected_n += 1
		g._record_event("ai_tot_sync", {"target_id": str(tid_key), "ships": planned.size(), "impact_delay": desired_imp})
		if detected_n >= 2:
			g._log("[color=#ff9070]Enemy task group coordinates a Time-on-Target volley (%d ships) timed to impact %s together.[/color]" % [planned.size(), g._shown_name(target)])
