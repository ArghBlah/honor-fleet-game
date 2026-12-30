extends RefCounted

# Boarding craft, boarding fights, captures and the AI's boarding choices.
# Moved out of playtest.gd (Build 80). Same rules, same code; the only change is that it reaches
# the battle state through `g` (the playtest scene). Calls and variables of playtest.gd read as g.something.

const BoardingType = preload("res://scripts/combat/boarding.gd")
const DefenseResolverType = preload("res://scripts/combat/defense_resolver.gd")
const LightSpeedType = preload("res://scripts/combat/light_speed.gd")
const MutinyOpsType = preload("res://scripts/combat/mutiny_ops.gd")
const SilentRunningType = preload("res://scripts/combat/silent_running.gd")

var g: Control
func _init(host: Control) -> void:
	g = host

# A ship the given side can send craft at: an enemy ship that is fighting (and, for you, detected)
# or has struck, and has not been captured. Build 393: friendly Marines can also board a mutinous
# ship undergoing a bridge-fight takeover or traitor defection to retake control.
func _boardable(t: Dictionary, side: String) -> bool:
	if t.is_empty() or bool(t.get("captured", false)):
		return false
	if side == "friendly" and MutinyOpsType.is_boardable_mutineer(t):
		return true
	if g._side_of(t) == side:
		return false
	if bool(t["alive"]):
		return side == "hostile" or g._detected_ship(t)
	return bool(t.get("struck", false))

func _on_board_pressed() -> void:
	var s = g._active_friendly()
	if s.is_empty() or g.state != "plan" or g.replay_mode or not bool(s["alive"]):
		return
	var sc_has_targets: bool = g.scenario_rt != null and g.scenario_rt.has_boardable_scenario_targets()
	if str(s.get("scenario_interact_target_id", "")) != "":
		s.erase("scenario_interact_target_id")
		s.erase("scenario_interact_kind")
		g.board_aiming = false
		g._log("%s's queued scenario boarding shuttle is cancelled." % s["name"])
	elif bool(s.get("board_queued", false)):
		s["board_queued"] = false
		g.board_aiming = false
		g._log("%s's boarding craft launch is cancelled." % s["name"])
	elif g.board_aiming:
		g.board_aiming = false
		g._log("Boarding cancelled.")
	elif int(s.get("craft_left", 0)) <= 0 and not sc_has_targets:
		g._log("%s has no boarding craft aboard (%d Marines; a craft carries %d)." % [s["name"], int(s.get("marines_aboard", 0)), BoardingType.MARINES_PER_CRAFT])
	elif not g._stealth_weapons_on(s):
		g._log("[color=#9fb4c8]%s is running dark; boarding craft can launch once it is fully awake (%d s).[/color]" % [s["name"], int(ceil(g._stealth_ready_left(s)))])
	else:
		g.probe_aiming = false
		g.fire_aiming = false
		g.board_aiming = true
		if sc_has_targets:
			g._log("[color=#80ff99]Right-click an enemy ship, suspicious merchant, or crippled vessel for %s's Marines to board (press Board again to cancel).[/color]" % s["name"])
		else:
			g._log("[color=#80ff99]Right-click an enemy ship for %s's Marines to board (press Board again to cancel).[/color]" % s["name"])
	g._update_status()

func _board_target_at(p: Vector2) -> Dictionary:
	var best = g.SHIP_CLICK_RADIUS
	var found = {}
	for e in g.hostiles:
		if not _boardable(e, "friendly"):
			continue
		var d = p.distance_to(g.last_mid_screen + (Vector2(e["pos"]) - g.last_mid_world) * g.last_px)
		if d < best:
			best = d
			found = e
	for f in g.friendlies:
		if not _boardable(f, "friendly"):
			continue
		var df = p.distance_to(g.last_mid_screen + (Vector2(f["pos"]) - g.last_mid_world) * g.last_px)
		if df < best:
			best = df
			found = f
	return found

func _aim_board(screen_pos: Vector2) -> void:
	var s: Dictionary = g._active_friendly()
	if s.is_empty() or not bool(s["alive"]):
		return
	var t := _board_target_at(screen_pos)
	if t.is_empty():
		if g.scenario_rt != null:
			var sc_tgt: Dictionary = g.scenario_rt.scenario_board_target_at(screen_pos, float(g.SHIP_CLICK_RADIUS) + 12.0)
			if not sc_tgt.is_empty():
				g.scenario_rt.queue_or_trigger_ship_interaction(s, sc_tgt)
				g.board_aiming = false
				g._update_status()
				g.queue_redraw()
				return
		g._log("No enemy ship or boardable merchant there; boarding not set.")
		return
	_queue_board_target(t, [s])


func _queue_board_target(t: Dictionary, ships: Array = []) -> void:
	if not _boardable(t, "friendly"):
		g._log("No enemy ship there to board; boarding not set.")
		return
	var list: Array = ships if not ships.is_empty() else [g._active_friendly()]
	var queued_any := false
	for sh_i in list:
		var s: Dictionary = sh_i
		if s.is_empty() or not bool(s.get("alive", false)):
			continue
		if int(s.get("craft_left", 0)) <= 0:
			continue
		if not bool(g._stealth_weapons_on(s)) or SilentRunningType.is_silent(s):
			continue
		s["board_queued"] = true
		s["board_target_id"] = str(t["id"])
		queued_any = true
		var d: float = Vector2(s["pos"]).distance_to(Vector2(t["pos"]))
		var note: String = "" if d <= BoardingType.LAUNCH_RANGE else " It is %d hexes away now; the craft launch only if it is within %d at the commit." % [roundi(d), int(BoardingType.LAUNCH_RANGE)]
		g._log("[color=#80ff99]%s will launch %d boarding craft at %s at the commit.%s[/color]" % [str(s["name"]), int(s["craft_left"]), str(g._shown_name(t)), note])
	if queued_any and BoardingType.is_hardened_station(t) and bool(t.get("alive", false)):
		g._log("[color=#ffd27a]%s is a hardened orbital station with layered PD — screen your Marine craft with EW/ECM jamming, decoys, or suppressive salvos.[/color]" % str(g._shown_name(t)))
	if not queued_any:
		g._log("No selected ship has ready boarding craft available.")

# Launches all of a ship's craft at a target. Returns {"craft": n, "marines": m}.
func _launch_craft(s: Dictionary, t: Dictionary) -> Dictionary:
	var n = 0
	var total = 0
	var count = int(s.get("craft_left", 0))
	var surprise = bool(t["alive"]) and g._alert(t) == "ease"
	for i in range(count):
		var cargo = mini(BoardingType.MARINES_PER_CRAFT, int(s.get("marines_aboard", 0)))
		if cargo <= 0:
			break
		s["marines_aboard"] = int(s["marines_aboard"]) - cargo
		s["craft_left"] = int(s["craft_left"]) - 1
		var spread = Vector2.from_angle(TAU * float(i) / float(maxi(1, count))) * 0.4
		g.boarding_craft.append({"id": "B%d" % g.next_craft_id, "side": g._side_of(s), "from_id": str(s["id"]),
			"target_id": str(t["id"]), "pos": Vector2(s["pos"]) + spread, "vel": Vector2(s["vel"]),
			"marines": cargo, "cms": BoardingType.CRAFT_CMS, "t0": g.game_time, "mode": "attack", "surprise": surprise})
		g._record_event("craft_launch", {"craft_id": "B%d" % g.next_craft_id, "ship_id": str(s["id"]), "target_id": str(t["id"]), "marines": cargo})
		g.next_craft_id += 1
		n += 1
		total += cargo
	return {"craft": n, "marines": total}

# At commit: your queued boarding launches.
func _launch_queued_boarding() -> void:
	for s in g.friendlies:
		if not bool(s.get("board_queued", false)):
			continue
		s["board_queued"] = false
		if not bool(s["alive"]):
			continue
		# Build 89: no craft leave a ship that is dark or still waking up.
		if not g._stealth_weapons_on(s):
			g._log("[color=#9fb4c8]%s is not fully awake from stealth; its boarding craft stay aboard.[/color]" % s["name"])
			continue
		var t = g._ship(str(s.get("board_target_id", "")))
		if not _boardable(t, "friendly"):
			g._log("%s's boarding target is gone; the craft stay aboard." % s["name"])
			continue
		var d = Vector2(s["pos"]).distance_to(Vector2(t["pos"]))
		if d > BoardingType.LAUNCH_RANGE:
			g._log("%s: %s is %d hexes away, beyond the craft's %d. The craft stay aboard." % [s["name"], g._shown_name(t), roundi(d), int(BoardingType.LAUNCH_RANGE)])
			continue
		var sent = _launch_craft(s, t)
		if int(sent["craft"]) > 0:
			g._log("[color=#80ff99]%s launches %d boarding craft with %d Marines at %s, %d hexes away.[/color]" % [s["name"], int(sent["craft"]), int(sent["marines"]), g._shown_name(t), roundi(d)])

func _craft_out_from(s: Dictionary) -> bool:
	for c in g.boarding_craft:
		if str(c["from_id"]) == str(s["id"]):
			return true
	return false

# At commit: an enemy ship with craft may board one of your struck or disabled ships in range.
func _ai_consider_boarding() -> void:
	for s in g.hostiles:
		if not bool(s["alive"]) or int(s.get("craft_left", 0)) <= 0 or g._disabled_reason(s) != "" or _craft_out_from(s):
			continue
		var best = {}
		var best_d = BoardingType.LAUNCH_RANGE
		for f in g.friendlies:
			if not _boardable(f, "hostile"):
				continue
			var helpless: bool = not bool(f["alive"]) or g._disabled_reason(f) != ""
			if not helpless:
				continue
			if bool(f["alive"]) and not g.contact_manager.is_currently_detected("hostile", str(f["id"])):
				continue
			var d = Vector2(s["pos"]).distance_to(Vector2(f["pos"]))
			if d <= best_d:
				best_d = d
				best = f
		if best.is_empty() or g.damage_rng.randi_range(1, 100) > g.AI_BOARD_CHANCE:
			continue
		var sent = _launch_craft(s, best)
		if int(sent["craft"]) > 0 and g._detected_ship(s):
			g._log("[color=orange]%s launches %d boarding craft at %s![/color]" % [g._shown_name(s), int(sent["craft"]), best["name"]])

# The craft's target is still worth flying to: alive, or struck and not taken by the other side.
func _craft_target_ok(c: Dictionary, t: Dictionary) -> bool:
	if t.is_empty():
		return false
	if bool(t.get("captured", false)):
		return str(t.get("captured_by", "")) == str(c["side"])
	return bool(t["alive"]) or bool(t.get("struck", false))

func _step_boarding_craft(dt: float) -> void:
	if g.boarding_craft.is_empty():
		return
	g.craft_fire_acc += dt
	var roll = g.craft_fire_acc >= 1.0
	if roll:
		g.craft_fire_acc -= 1.0
	var keep: Array = []
	for c in g.boarding_craft:
		var mine = str(c["side"]) == "friendly"
		var target = g._ship(str(c["target_id"]))
		if str(c["mode"]) == "attack" and not _craft_target_ok(c, target):
			var home = g._ship(str(c["from_id"]))
			if not home.is_empty() and bool(home["alive"]):
				c["mode"] = "return"
				c["target_id"] = str(home["id"])
				target = home
				if mine:
					g._log("[color=gray]Boarding craft %s turns back to %s: its target is gone.[/color]" % [c["id"], home["name"]])
			else:
				if mine:
					g._log("[color=orange]Boarding craft %s has no target and no ship to return to; its %d Marines are out of the battle.[/color]" % [c["id"], int(c["marines"])])
				continue
		if str(c["mode"]) == "return" and (target.is_empty() or not bool(target["alive"])):
			if mine:
				g._log("[color=orange]Boarding craft %s has no ship to return to; its %d Marines are out of the battle.[/color]" % [c["id"], int(c["marines"])])
			continue
		if g.game_time - float(c["t0"]) > BoardingType.CRAFT_LIFE_S:
			if mine:
				g._log("[color=orange]Boarding craft %s runs out of reaction mass short of %s; its %d Marines are out of the battle.[/color]" % [c["id"], g._shown_name(target), int(c["marines"])])
			g._record_event("craft_lost", {"craft_id": str(c["id"])})
			continue
		var to: Vector2 = Vector2(target["pos"]) - Vector2(c["pos"])
		if to.length() <= BoardingType.DOCK_RANGE + BoardingType.CRAFT_SPEED * dt:
			_craft_dock(c, target)
			continue
		c["vel"] = Vector2(target["vel"]) + to.normalized() * BoardingType.CRAFT_SPEED
		c["pos"] = Vector2(c["pos"]) + Vector2(c["vel"]) * dt
		if roll and _craft_shot_down(c):
			continue
		keep.append(c)
	g.boarding_craft = keep

# Build 131: Evaluate active EW/ECM jamming, decoy screens, and suppressive salvos against a hardened station.
func _station_screen_for(c: Dictionary, d: Dictionary) -> Dictionary:
	var side: String = str(c["side"])
	var d_pos: Vector2 = Vector2(d["pos"])
	var c_pos: Vector2 = Vector2(c["pos"])
	var ew_jammed: bool = float(d.get("sensors_fouled_until", -1.0)) > g.game_time
	if not ew_jammed:
		for b_i in g.ew_burst_effects:
			var b: Dictionary = b_i
			if str(b.get("side", "")) != side:
				continue
			if float(b.get("age", 999.0)) >= float(b.get("duration", 0.0)):
				continue
			var bp: Vector2 = Vector2(b.get("pos", Vector2.ZERO))
			var br: float = maxf(10.0, float(b.get("radius", 14.0)))
			if bp.distance_to(d_pos) <= br or bp.distance_to(c_pos) <= br:
				ew_jammed = true
				break
	var decoy_screened: bool = false
	for cm_i in g.cms:
		var cm: Dictionary = cm_i
		if bool(cm.get("dead", false)):
			continue
		var cm_src: Variant = cm.get("shooter", null)
		if not (cm_src is Dictionary):
			continue
		var cm_side: String = "hostile" if g._is_hostile(cm_src) else "friendly"
		if cm_side != side:
			continue
		var cm_pos: Vector2 = Vector2(cm.get("pos", Vector2.ZERO))
		if cm_pos.distance_to(d_pos) <= 20.0 or cm_pos.distance_to(c_pos) <= 20.0:
			decoy_screened = true
			break
	if not decoy_screened:
		var allies: Array = g.friendlies if side == "friendly" else g.hostiles
		for sh_i in allies:
			var sh: Dictionary = sh_i
			if not bool(sh.get("alive", false)):
				continue
			if float(sh.get("cm_ready_at", 0.0)) > g.game_time:
				var sp: Vector2 = Vector2(sh.get("pos", Vector2.ZERO))
				if sp.distance_to(d_pos) <= 20.0 or sp.distance_to(c_pos) <= 20.0:
					decoy_screened = true
					break
	var salvo_suppressed: bool = float(d.get("pd_suppressed_until", -1.0)) > g.game_time
	if not salvo_suppressed:
		for m_i in g.missiles:
			var m: Dictionary = m_i
			if bool(m.get("dead", false)) or bool(m.get("probe", false)) or bool(m.get("lost", false)):
				continue
			var m_side: String = "hostile" if g._is_hostile_salvo(m) else "friendly"
			if m_side != side:
				continue
			var mt: Variant = m.get("target", null)
			if mt is Dictionary and str((mt as Dictionary).get("id", "")) == str(d["id"]):
				if Vector2(m.get("pos", Vector2.ZERO)).distance_to(d_pos) <= 28.0:
					salvo_suppressed = true
					break
	return BoardingType.station_screen_profile(ew_jammed, decoy_screened, salvo_suppressed)

# Once a second: every ship of the other side close to the craft shoots at it with point defence.
func _craft_shot_down(c: Dictionary) -> bool:
	var mine: bool = str(c["side"]) == "friendly"
	for d in (g.hostiles if mine else g.friendlies):
		if not bool(d["alive"]) or g._disabled_reason(d) != "":
			continue
		# Build 89: a dark ship's point defence is off until its defenses are back up.
		if not g._stealth_defenses_on(d):
			continue
		var def_range: float = BoardingType.defense_range_for(d)
		if Vector2(d["pos"]).distance_to(Vector2(c["pos"])) > def_range:
			continue
		var hardened: bool = BoardingType.is_hardened_station(d)
		var screen: Dictionary = _station_screen_for(c, d) if hardened else {}
		var chance: float = BoardingType.kill_chance_for(d, DefenseResolverType.effective_pd_boxes(d).size(), g._alert(d) == "ease", false, screen)
		if chance <= 0.0 or g.damage_rng.randf() * 100.0 >= chance:
			continue
		var cm_save: int = int(screen.get("cm_save_chance", BoardingType.CM_SAVE_CHANCE)) if hardened else BoardingType.CM_SAVE_CHANCE
		if int(c["cms"]) > 0:
			c["cms"] = int(c["cms"]) - 1
			if g.damage_rng.randi_range(1, 100) <= cm_save:
				if mine:
					g._log("[color=gray]Boarding craft %s's decoy spoils %s's point defence (%d decoys left).[/color]" % [c["id"], g._shown_name(d), int(c["cms"])])
				continue
		g.flash.append({"pos": Vector2(c["pos"]), "text": "craft destroyed", "age": 0.0})
		g._record_event("craft_destroyed", {"craft_id": str(c["id"]), "by": str(d["id"]), "hardened_station": hardened, "screened": bool(screen.get("screened", false))})
		if mine:
			if hardened and not bool(screen.get("screened", false)):
				g._log("[color=orange]%s's layered station PD shreds unscreened boarding craft %s (%d Marines lost) — use EW/ECM jamming, decoys, or suppressive salvos![/color]" % [g._shown_name(d), c["id"], int(c["marines"])])
			else:
				g._log("[color=orange]%s's point defence destroys boarding craft %s: %d Marines lost.[/color]" % [g._shown_name(d), c["id"], int(c["marines"])])
		else:
			g._log("[color=#80ff99]%s's point defence destroys an enemy boarding craft (%d Marines).[/color]" % [d["name"], int(c["marines"])])
		return true
	return false

# Build 84 (owner 2026-12-06): the moment boarders are aboard, the craft signals every salvo of its
# side still homing on the ship to turn away. The order travels at light speed from the craft to
# each salvo, so a salvo that is too close can still hit the ship before it hears. Reuses the
# strike-notice pattern: a light signal per salvo, and the salvo acts when its signal arrives.
func _send_turn_away(c: Dictionary, t: Dictionary) -> void:
	var side = str(c["side"])
	var mine = side == "friendly"
	var origin = Vector2(c["pos"])
	var sent = 0
	var soonest = INF
	for m in g.missiles:
		if m["dead"] or bool(m.get("lost", false)) or bool(m.get("probe", false)) or m.has("turn_away_t"):
			continue
		if ("hostile" if g._is_hostile_salvo(m) else "friendly") != side:
			continue
		if str((m["target"] as Dictionary).get("id", "")) != str(t["id"]):
			continue
		var lag = LightSpeedType.lag_seconds(origin.distance_to(Vector2(m["pos"])))
		m["turn_away_t"] = g.game_time + lag
		g._add_light_signal(origin, "", "", lag, Color(0.45, 1.0, 0.6), "TURN AWAY")
		var sig: Dictionary = g.light_signals[g.light_signals.size() - 1]
		sig["salvo"] = str(int(m["id"]))
		if not mine:
			sig["craft_hostile"] = true
		soonest = minf(soonest, lag)
		sent += 1
	if sent == 0:
		return
	g.flash.append({"pos": origin, "text": "TURN AWAY", "age": 0.0})
	g._record_event("turn_away_order", {"craft_id": str(c["id"]), "ship_id": str(t["id"]), "salvos": sent})
	if mine:
		g._log("[color=#80ff99]Marines aboard %s: craft %s orders %d salvo%s to turn away. The order reaches the nearest in %.1f s; any salvo too close to hear it in time still hits.[/color]" % [g._shown_name(t), c["id"], sent, "" if sent == 1 else "s", soonest])
	else:
		g._log("[color=orange]Enemy boarders are aboard %s; their craft signals the enemy salvos aimed at her to turn away.[/color]" % t["name"])

func _craft_dock(c: Dictionary, t: Dictionary) -> void:
	var side = str(c["side"])
	var mine = side == "friendly"
	var marines = int(c["marines"])
	if str(c["mode"]) == "return":
		t["craft_left"] = int(t.get("craft_left", 0)) + 1
		t["marines_aboard"] = int(t.get("marines_aboard", 0)) + marines
		if mine:
			g._log("[color=gray]Boarding craft %s is back aboard %s.[/color]" % [c["id"], t["name"]])
		return
	g._record_event("craft_docked", {"craft_id": str(c["id"]), "target_id": str(t["id"]), "marines": marines})
	if bool(t.get("captured", false)):
		t["prize_crew"] = float(t.get("prize_crew", 0.0)) + float(marines)
		if mine:
			g._log("[color=#80ff99]%d more Marines join the prize crew aboard %s.[/color]" % [marines, t["name"]])
		return
	if float(t.get("defenders_left", -1.0)) < 0.0:
		var crew: Dictionary = t["data"].get("crew", {})
		t["defenders_left"] = BoardingType.defender_strength(int(t.get("marines_aboard", 0)), int(crew.get("enlisted", 0)))
	if not t.has("boarding"):
		t["boarding"] = {"side": side, "marines": 0.0, "control": BoardingType.START_CONTROL, "surprised": false,
			"next_t": g.game_time + BoardingType.ROUND_S}
	var f: Dictionary = t["boarding"]
	f["marines"] = float(f["marines"]) + float(marines)
	if bool(c.get("surprise", false)):
		f["surprised"] = true
	if bool(t["alive"]):
		g._set_alert(t, "action", " (boarders aboard)")
	_send_turn_away(c, t)
	if mine:
		g._log("[color=#80ff99]%d Marines from craft %s dock with %s and fight their way aboard (%d Marines aboard, about %d defenders).[/color]" % [marines, c["id"], g._shown_name(t), roundi(float(f["marines"])), roundi(float(t["defenders_left"]))])
	else:
		g._log("[color=orange]Enemy boarders dock with %s: %d Marines (%d aboard). The crew fights back.[/color]" % [t["name"], marines, roundi(float(f["marines"]))])

# Rounds of fighting aboard, and holdouts rising on captured ships.
func _step_boarding_fights() -> void:
	for t in g.fleet:
		if t.has("boarding"):
			var f: Dictionary = t["boarding"]
			if g.game_time < float(f["next_t"]):
				continue
			f["next_t"] = g.game_time + BoardingType.ROUND_S
			if not bool(t["alive"]) and not bool(t.get("struck", false)):
				t.erase("boarding")   # the ship was destroyed with everyone aboard
				continue
			var crippled = bool(t["alive"]) and (bool(g._bridge_state(t)["gone"]) or g._remaining_impeller_fraction(t) <= 0.0)
			var reason = BoardingType.bonus_reason(bool(t.get("struck", false)), crippled, bool(f["surprised"]))
			var fight = {"marines": float(f["marines"]), "defenders": float(t["defenders_left"]), "control": float(f["control"]), "bonus": reason}
			var r = BoardingType.fight_round(fight, g.damage_rng)
			f["marines"] = float(fight["marines"])
			t["defenders_left"] = float(fight["defenders"])
			f["control"] = float(fight["control"])
			var side = str(f["side"])
			g._record_event("boarding_round", {"ship_id": str(t["id"]), "side": side, "control": float(f["control"]), "marines": float(f["marines"]), "defenders": float(t["defenders_left"])})
			match str(r["result"]):
				"captured":
					_capture_ship(t, side, float(f["marines"]))
				"repelled":
					t.erase("boarding")
					g._record_event("boarders_repelled", {"ship_id": str(t["id"]), "side": side})
					if side == "friendly":
						g._log("[color=orange]The boarders aboard %s are thrown back; the survivors are taken prisoner.[/color]" % g._shown_name(t))
					else:
						g._log("[color=#80ff99]%s's crew throws the enemy boarders off the ship (%d defenders left).[/color]" % [t["name"], roundi(float(t["defenders_left"]))])
				_:
					var bonus_note: String = "" if reason == "" else ", bonus: %s" % reason
					if side == "friendly":
						g._log("[color=gray]Aboard %s: your Marines hold %d%% of the ship (%d Marines, about %d defenders%s).[/color]" % [g._shown_name(t), roundi(float(f["control"])), roundi(float(f["marines"])), roundi(float(t["defenders_left"])), bonus_note])
					else:
						g._log("[color=orange]Aboard %s: enemy boarders hold %d%% of the ship (%d boarders, %d of your people%s).[/color]" % [t["name"], roundi(float(f["control"])), roundi(float(f["marines"])), roundi(float(t["defenders_left"])), bonus_note])
		elif bool(t.get("captured", false)) and g.game_time < float(t.get("holdout_until", 0.0)) and g.game_time >= float(t.get("holdout_next", 0.0)):
			_holdout_check(t)

func _capture_ship(t: Dictionary, side: String, crew: float) -> void:
	t.erase("boarding")
	# Build 393: Retaking our own mutinous/defected warship puts her out of the battle as 'struck colors'.
	if side == "friendly" and str(t.get("orig_side", "")) == "friendly" and MutinyOpsType.is_mutinous(t) and g.mutiny_ops != null:
		g.mutiny_ops.complete_mutiny_retake(t, true)
		return
	t["captured"] = true
	t["captured_by"] = side
	t["prize_crew"] = crew
	t["holdouts"] = float(t.get("defenders_left", 0.0)) * BoardingType.HOLDOUT_SHARE
	t["defenders_left"] = 0.0
	t["holdout_until"] = g.game_time + BoardingType.HOLDOUT_S
	t["holdout_next"] = g.game_time + BoardingType.ROUND_S
	t["was_alive"] = bool(t["alive"])
	if bool(t["alive"]):
		t["alive"] = false
		t["struck"] = true
		# Build 89 fix: the strike notice moved to combat/strike_ops.gd when playtest.gd was split.
		if g.strike_ops != null and g.strike_ops.has_method("_send_strike_notice"):
			g.strike_ops._send_strike_notice(t)
		else:
			push_warning("boarding_ops: strike_ops._send_strike_notice not found; no strike notice sent for %s" % t["name"])
	if g._is_hostile(t):
		g.identified_contacts[str(t["id"])] = g.ID_NAMED
	else:
		g.enemy_identified[str(t["id"])] = g.ID_NAMED
	g._record_event("ship_captured", {"ship_id": str(t["id"]), "side": side, "crew": crew})
	g.flash.append({"pos": Vector2(t["pos"]), "text": "CAPTURED", "age": 0.0})
	if side == "friendly":
		g._log("[color=#80ff99][b]Your Marines take %s![/b] Prize crew: %d Marines. Some of her crew may still be hiding aboard.[/color]" % [t["name"], roundi(crew)])
	else:
		g._log("[color=red][b]%s is taken by enemy boarders.[/b][/color]" % t["name"])
	_share_captured_plot(t, side)
	g.battle_end_pending = not g._any_alive(g.friendlies) or not g._any_alive(g.hostiles)

# A captured ship's tactical plot: the capturing side sees and identifies the other fleet for a minute.
func _share_captured_plot(t: Dictionary, side: String) -> void:
	var holds: Dictionary = g.ping_holds[side]
	var report: Array = []
	for e in (g.hostiles if side == "friendly" else g.friendlies):
		if str(e["id"]) == str(t["id"]) or not bool(e["alive"]):
			continue
		var eid = str(e["id"])
		holds[eid] = maxf(float(holds.get(eid, -1.0)), g.game_time + BoardingType.INTEL_HOLD_S)
		if side == "friendly":
			g.identified_contacts[eid] = g.ID_NAMED
		else:
			g.enemy_identified[eid] = g.ID_NAMED
		var p = Vector2(e["pos"])
		report.append({"name": str(e["name"]), "type": str(e["data"].get("type", "")), "pos": [snappedf(p.x, 0.1), snappedf(p.y, 0.1)]})
	if side == "friendly":
		g.battle_intel.append({"from": str(t["name"]), "type": str(t["data"].get("type", "")), "game_time": snappedf(g.game_time, 0.1), "ships": report})
		g._log("[color=cyan]%s's tactical plot is ours: %d enemy ship%s located and identified for the next %d s.[/color]" % [t["name"], report.size(), "" if report.size() == 1 else "s", int(BoardingType.INTEL_HOLD_S)])
	elif not report.is_empty():
		g._log("[color=orange]The enemy has %s's tactical plot: it knows where your fleet is.[/color]" % t["name"])

func _holdout_check(t: Dictionary) -> void:
	t["holdout_next"] = g.game_time + BoardingType.ROUND_S
	if not BoardingType.holdouts_rise(float(t.get("holdouts", 0.0)), g.damage_rng):
		return
	var side = str(t["captured_by"])
	var fight = {"marines": float(t["holdouts"]), "defenders": float(t.get("prize_crew", 0.0)), "control": BoardingType.START_CONTROL, "bonus": ""}
	var result = ""
	for _round in range(40):
		result = str(BoardingType.fight_round(fight, g.damage_rng)["result"])
		if result != "":
			break
	if result == "captured":
		t["captured"] = false
		t.erase("captured_by")
		t["prize_crew"] = 0.0
		t["holdouts"] = 0.0
		t["defenders_left"] = float(fight["marines"])
		if bool(t.get("was_alive", false)):
			t["alive"] = true
			t["struck"] = false
		g._record_event("ship_retaken", {"ship_id": str(t["id"]), "side": g._side_of(t)})
		if side == "friendly":
			g._log("[color=red]Holdouts aboard %s rise and overwhelm the prize crew. She is back in enemy hands%s.[/color]" % [t["name"], " and rejoins the fight" if bool(t["alive"]) else ""])
		else:
			g._log("[color=#80ff99]%s's hidden crew rise and retake the ship from the enemy%s![/color]" % [t["name"], " and she rejoins the fight" if bool(t["alive"]) else ""])
		g.battle_end_pending = not g._any_alive(g.friendlies) or not g._any_alive(g.hostiles)
	else:
		t["prize_crew"] = float(fight["defenders"])
		t["holdouts"] = float(fight["marines"]) if result == "" else 0.0
		if side == "friendly":
			g._log("[color=#80ff99]Holdouts aboard %s rise and are beaten down (prize crew %d).[/color]" % [t["name"], roundi(float(t["prize_crew"]))])
		else:
			g._log("[color=orange]Your people still hiding aboard %s rise, but the enemy prize crew holds.[/color]" % t["name"])

# End of battle: the side holding the field secures the struck ships its Marines are aboard or
# flying to.
func _secure_boardings() -> void:
	var winner = ""
	if not g._any_alive(g.hostiles) and g._any_alive(g.friendlies):
		winner = "friendly"
	elif not g._any_alive(g.friendlies) and g._any_alive(g.hostiles):
		winner = "hostile"
	if winner == "":
		return
	for t in g.fleet:
		if bool(t["alive"]) or bool(t.get("captured", false)) or not bool(t.get("struck", false)):
			continue
		var crew = 0.0
		var f: Dictionary = t.get("boarding", {})
		if str(f.get("side", "")) == winner:
			crew += float(f.get("marines", 0.0))
		for c in g.boarding_craft:
			if str(c["target_id"]) == str(t["id"]) and str(c["side"]) == winner and str(c["mode"]) == "attack":
				crew += float(c["marines"])
		if crew >= 1.0:
			_capture_ship(t, winner, crew)

func _draw_boarding(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	for c in g.boarding_craft:
		var mine = str(c["side"]) == "friendly"
		if not mine:
			var seen = false
			for f in g.friendlies:
				if bool(f["alive"]) and Vector2(f["pos"]).distance_to(Vector2(c["pos"])) <= g.SENSOR_RANGE:
					seen = true
					break
			if not seen:
				continue
		var at: Vector2 = mid_screen + (Vector2(c["pos"]) - mid_world) * px
		var dir = Vector2(c["vel"]).normalized() if Vector2(c["vel"]).length() > 0.001 else Vector2.RIGHT
		var perp = dir.orthogonal()
		var col = Color(0.45, 1.0, 0.6) if mine else Color(1.0, 0.55, 0.3)
		g.draw_colored_polygon(PackedVector2Array([at + dir * 6.0, at - dir * 4.0 + perp * 4.0, at - dir * 4.0 - perp * 4.0]), col)
		if mine:
			var target: Dictionary = g._ship(str(c["target_id"]))
			if not target.is_empty():
				var ts: Vector2 = mid_screen + (Vector2(target["pos"]) - mid_world) * px
				g.draw_dashed_line(at, ts, Color(col, 0.3), 1.0, 4.0)
				if bool(target.get("alive", false)) and BoardingType.is_hardened_station(target):
					var scr: Dictionary = _station_screen_for(c, target)
					if bool(scr.get("screened", false)):
						g.draw_string(font, at + Vector2(6, 7), "SCREENED", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.45, 0.92, 1.0, 0.9))
		g.draw_string(font, at + Vector2(6, -6), str(int(c["marines"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(col, 0.85))
	# Ships with a fight aboard: a ring filled to the boarders' share of the ship. Prizes are labelled.
	for t in g.fleet:
		var fighting: bool = t.has("boarding")
		var prize = bool(t.get("captured", false))
		if not fighting and not prize:
			continue
		if g._is_hostile(t) and bool(t["alive"]) and not g._detected_ship(t):
			continue
		var c_screen: Vector2 = mid_screen + (Vector2(t["pos"]) - mid_world) * px
		var r = maxf(12.0, g._ship_screen_half_length(t, px) * 1.5)
		if fighting:
			var f: Dictionary = t["boarding"]
			var col = Color(0.45, 1.0, 0.6) if str(f["side"]) == "friendly" else Color(1.0, 0.45, 0.3)
			g.draw_arc(c_screen, r, 0.0, TAU, 40, Color(col, 0.25), 2.0, true)
			g.draw_arc(c_screen, r, -PI / 2.0, -PI / 2.0 + TAU * clampf(float(f["control"]) / 100.0, 0.0, 1.0), 40, Color(col, 0.9), 3.0, true)
		else:
			var ours = str(t.get("captured_by", "")) == "friendly"
			g.draw_string(font, c_screen + Vector2(-16, r + 12), "PRIZE" if ours else "TAKEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.45, 1.0, 0.6) if ours else Color(1.0, 0.45, 0.3))
