extends RefCounted
# Sensor assets, light-speed signals, recon probes/satellites, and minefields (extracted from playtest.gd, Build 146).

const SAT_HACK_RANGE := 65.0
const SAT_SPOOF_DURATION := 45.0
const SAT_HACK_LOCKOUT := 30.0

var g: Control
var pending_sat_hacks: Array = []


func _init(host: Control) -> void:
	g = host


func reset_sat_hacks() -> void:
	pending_sat_hacks.clear()

# ---------- light-speed signals on the map (owner request) ----------
# Your laser messages (pulse orders, the surrender demand and its answer, probe reports) are drawn as
# a bright pulse travelling from sender to receiver at light speed, so the lag can be seen. Each one
# leaves from where the sender was when it went out and heads for where the receiver is now.

# dest_ship_id or dest_probe_id names the receiver (pass "" for the other). lag: seconds in flight.
func _add_light_signal(origin: Vector2, dest_ship_id: String, dest_probe_id: String, lag: float, col: Color, label: String) -> void:
	var sig = {"origin": origin, "ship": dest_ship_id, "probe": dest_probe_id, "dest_pos": origin, "t0": g.game_time, "t1": g.game_time + maxf(0.05, lag), "color": col, "label": label}
	sig["dest_pos"] = _signal_dest(sig)
	g.light_signals.append(sig)


func _signal_dest(sig: Dictionary) -> Vector2:
	var fallback := Vector2(sig.get("dest_pos", sig["origin"]))
	if str(sig.get("salvo", "")) != "":
		var m = g._find_salvo(int(sig["salvo"]))
		if not m.is_empty():
			sig["dest_pos"] = Vector2(m["pos"])
			return Vector2(m["pos"])
		return fallback
	if str(sig["probe"]) != "":
		var pr := _probe_by_id(str(sig["probe"]))
		if not pr.is_empty():
			sig["dest_pos"] = Vector2(pr["pos"])
			return Vector2(pr["pos"])
		return fallback
	var s = g._ship(str(sig["ship"]))
	if not s.is_empty():
		sig["dest_pos"] = Vector2(s["pos"])
		return Vector2(s["pos"])
	return fallback


func _draw_signal_dot(from_w: Vector2, to_w: Vector2, frac: float, col: Color, label: String, mid_world: Vector2, mid_screen: Vector2, px: float, font: Font, faint: bool = false) -> void:
	var a: Vector2 = mid_screen + (from_w - mid_world) * px
	var b: Vector2 = mid_screen + (to_w - mid_world) * px
	var at := a.lerp(b, clampf(frac, 0.0, 1.0))
	if faint:
		# Build 88: a shared-contact pulse: a thin trail and a small soft dot, no label.
		g.draw_line(a, at, Color(col, 0.22), 1.0)
		g.draw_circle(at, 3.5, Color(col, 0.18))
		g.draw_circle(at, 1.8, Color(col, 0.75))
		return
	# Faint line for the whole path, bright for the part already covered, and the pulse itself.
	g.draw_line(a, b, Color(col, 0.12), 1.0)
	g.draw_line(a, at, Color(col, 0.45), 1.5)
	g.draw_circle(at, 4.0, Color(col, 0.35))
	g.draw_circle(at, 2.2, Color(1, 1, 1, 0.95))
	if label != "":
		g.draw_string(font, at + Vector2(6, -6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(col, 0.9))


func _draw_light_signals(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	if g.replay_mode:
		return
	var live: Array = []
	for sig in g.light_signals:
		if g.game_time > float(sig["t1"]):
			continue
		live.append(sig)
		if bool(sig.get("craft_hostile", false)):
			var seen_craft := false
			for fr in g.friendlies:
				if bool(fr["alive"]) and Vector2(fr["pos"]).distance_to(Vector2(sig["origin"])) <= g.SENSOR_RANGE:
					seen_craft = true
					break
			if not seen_craft:
				continue
		# A message to an enemy ship you can't see doesn't give away where that ship is (unless explicitly always visible, e.g. surrender disarm).
		if not bool(sig.get("always_visible", false)):
			var dest_ship = g._ship(str(sig["ship"]) if not sig.has("src") else str(sig["src"]))
			if not dest_ship.is_empty() and g._is_hostile(dest_ship) and not g.contact_manager.is_currently_detected("friendly", str(dest_ship["id"])):
				continue
		var frac = (g.game_time - float(sig["t0"])) / maxf(0.01, float(sig["t1"]) - float(sig["t0"]))
		var label = "%s %.1fs" % [sig["label"], maxf(0.0, float(sig["t1"]) - g.game_time)]
		_draw_signal_dot(Vector2(sig["origin"]), _signal_dest(sig), frac, sig["color"], label, mid_world, mid_screen, px, font, bool(sig.get("faint", false)))
	g.light_signals = live
	# Build 90: probe and satellite reports live in probe_reports so packets already sent keep flying even if the source is destroyed.
	for rep in g.probe_reports:
		if str(rep.get("side", "")) != "friendly":
			continue
		var receiver = g._report_receiver(rep)
		if receiver.is_empty():
			continue
		var lag := float(rep["lag"])
		var frac = 1.0 - (float(rep["arrive_t"]) - g.game_time) / maxf(0.01, lag)
		_draw_signal_dot(Vector2(rep["origin"]), Vector2(receiver["pos"]), frac, Color(0.4, 0.95, 1.0, 0.7), "", mid_world, mid_screen, px, font)


# ---------- satellites that stay on the map (HOUSE, owner request) ----------
# Satellites still in place when a battle ends stay on that battle map and are there, where they
# were left, the next time it is fought over: yours and the enemy's. They are kept in the campaign
# save. There is one battle map for now (MAP_ID); named maps will come with set-piece missions.
# Positions keep: every battle uses the same frame (your side starts at x = 0).
const MAP_ID := "open_space"


func _map_record() -> Dictionary:
	if not g.campaign.data.has("maps"):
		g.campaign.data["maps"] = {}
	var maps: Dictionary = g.campaign.data["maps"]
	if not maps.has(MAP_ID):
		maps[MAP_ID] = {"satellites": []}
	return maps[MAP_ID]


# Called when the battle ends (before the campaign is saved).
func _save_map_satellites() -> void:
	if not g.active_strategic_encounter.is_empty():
		return
	# HOUSE (owner request): the side that wins the battle takes over the loser's satellites on this map.
	var won = not g._any_alive(g.hostiles) and g._any_alive(g.friendlies)
	var lost = not g._any_alive(g.friendlies) and g._any_alive(g.hostiles)
	var taken := 0
	var kept: Array = []
	for pr in g.probes:
		if str(pr.get("kind", "probe")) == "sat":
			var side := str(pr["side"])
			if won and side == "hostile":
				side = "friendly"
				taken += 1
			elif lost and side == "friendly":
				side = "hostile"
				taken += 1
			kept.append({"side": side, "x": float(Vector2(pr["pos"]).x), "y": float(Vector2(pr["pos"]).y), "laid_by": str(pr.get("parent_name", ""))})
	if taken > 0:
		if won:
			g._log("[color=#80ff99]Victory: you take over %d enemy satellite%s left on this map.[/color]" % [taken, "" if taken == 1 else "s"])
		else:
			g._log("[color=orange]Defeat: the enemy takes over %d of your satellite%s on this map.[/color]" % [taken, "" if taken == 1 else "s"])
	_map_record()["satellites"] = kept
	var ours := kept.filter(func(k) -> bool: return str(k["side"]) == "friendly").size()
	if ours > 0:
		g._log("[color=cyan]%d of your satellite%s stay%s on this map for the next battle here.[/color]" % [ours, "" if ours == 1 else "s", "s" if ours == 1 else ""])


# Called at battle start: puts back the satellites left on this map. Yours report to your flagship;
# the enemy's are hidden like any satellite.
func _load_map_satellites() -> void:
	if not g.active_strategic_encounter.is_empty():
		return
	var saved: Array = _map_record().get("satellites", [])
	var ours := 0
	for k in saved:
		var side := str(k.get("side", "friendly"))
		var owner_ship: Dictionary = g._flagship() if side == "friendly" else (g._side_decider(g.hostiles) if not g.hostiles.is_empty() else {})
		if owner_ship.is_empty():
			continue
		g.probes.append({"id": "S%d" % g.next_probe_id, "kind": "sat", "side": side, "parent_id": str(owner_ship["id"]), "parent_name": str(owner_ship["name"]),
			"pos": Vector2(float(k.get("x", 0.0)), float(k.get("y", 0.0))), "vel": Vector2.ZERO,
			"t0": g.game_time, "sample_acc": 0.0, "reports": [], "known": {}, "pulse_used": false, "pulse_queued": false,
			"pulse_at": -1.0, "revealed_until": -1.0, "spotted": false, "next_pulse_t": -1.0, "inherited": true})
		g.next_probe_id += 1
		if side == "friendly":
			ours += 1
	if ours > 0:
		g._log("[color=cyan]%d satellite%s left on this map in an earlier battle %s still in place and now report%s to %s.[/color]" % [ours, "" if ours == 1 else "s", "is" if ours == 1 else "are", "s" if ours == 1 else "", g._flagship()["name"]])


func spawn_system_satellites(sat_specs: Array) -> int:
	var spawned := 0
	for item in sat_specs:
		var spec: Dictionary = item
		var side: String = str(spec.get("side", "friendly"))
		var owner_ship: Dictionary = g._flagship() if side == "friendly" else (g._side_decider(g.hostiles) if not g.hostiles.is_empty() else {})
		if owner_ship.is_empty():
			continue
		g.probes.append({
			"id": "S%d" % g.next_probe_id,
			"kind": "sat",
			"system_sat": true,
			"system_id": str(spec.get("system_id", "")),
			"orrery_sat_id": str(spec.get("orrery_sat_id", "")),
			"role": str(spec.get("role", "Recon Buoy")),
			"tier": int(spec.get("tier", 1)),
			"sensor_range": float(spec.get("sensor_range", g.PROBE_SENSOR_RANGE)),
			"fouled": bool(spec.get("fouled", false)),
			"gravitic_pulse": bool(spec.get("gravitic_pulse", false)),
			"side": side,
			"parent_id": str(owner_ship["id"]),
			"parent_name": str(owner_ship["name"]),
			"pos": Vector2(spec.get("pos", Vector2.ZERO)),
			"vel": Vector2.ZERO,
			"t0": g.game_time,
			"sample_acc": 0.0,
			"reports": [],
			"known": {},
			"pulse_used": false,
			"pulse_queued": false,
			"pulse_at": -1.0,
			"revealed_until": -1.0,
			"spotted": false,
			"next_pulse_t": -1.0,
			"inherited": false,
		})
		g.next_probe_id += 1
		spawned += 1
	return spawned


# HOUSE: the enemy flagship drops a satellite at the first commit of a battle, where it starts,
# and Build 199: may drop a follow-up satellite later once the fleet has maneuvered >= 90 hexes away.
func _ai_consider_satellite() -> void:
	if int(g.turn) == 1:
		for s in g.hostiles:
			if bool(s["alive"]) and int(s.get("sats_left", 0)) > 0:
				s["sat_queued"] = true
				return
		return
	if int(g.turn) < 4 or int(g.turn) % 3 != 1:
		return
	for s in g.hostiles:
		if not bool(s["alive"]) or int(s.get("sats_left", 0)) <= 0 or bool(s.get("sat_queued", false)):
			continue
		var spos: Vector2 = Vector2(s["pos"])
		var too_close: bool = false
		for pr in g.probes:
			if str(pr["side"]) == "hostile" and str(pr.get("kind", "probe")) == "sat":
				if Vector2(pr["pos"]).distance_to(spos) < 90.0:
					too_close = true
					break
		if not too_close:
			s["sat_queued"] = true
			return


# Build 199 enemy parity: enemy ships lay tactical minefields to cover withdrawals or ambush
# approaching player ships along their closing lane (max 1 minefield per cycle, no stacking).
func _ai_consider_minefield() -> void:
	if int(g.turn) < 2:
		return
	var living_f: Array = g._living(g.friendlies)
	if living_f.is_empty():
		return
	var min_sep: float = float(g.MINE_SENSOR_RANGE) * 1.15
	var m_sens: float = float(g.MINE_SENSOR_RANGE)
	var m_det: float = float(g.MINE_DETECT_RANGE)
	var best_ship: Dictionary = {}
	var best_score: float = 0.0
	for s_item in (g.hostiles as Array):
		var s: Dictionary = s_item
		if not bool(s["alive"]) or int(s.get("mines_left", 0)) <= 0 or bool(s.get("mine_queued", false)):
			continue
		if str(g._disabled_reason(s)) != "":
			continue
		var spos: Vector2 = Vector2(s["pos"])
		var stacked: bool = false
		for mf_item in (g.minefields as Array):
			var mf: Dictionary = mf_item
			if str(mf["side"]) == "hostile" and Vector2(mf["pos"]).distance_to(spos) < min_sep:
				stacked = true
				break
		if stacked:
			continue
		var nearest_f: Dictionary = {}
		var nearest_d: float = INF
		var nearest_closing: float = -INF
		for f_item in living_f:
			var f: Dictionary = f_item
			if not bool(g.contact_manager.is_currently_detected("hostile", str(f["id"]))):
				continue
			var fpos: Vector2 = Vector2(f["pos"])
			var d: float = spos.distance_to(fpos)
			if d < nearest_d:
				nearest_d = d
				nearest_f = f
				var to_s: Vector2 = (spos - fpos).normalized() if d > 0.1 else Vector2.RIGHT
				nearest_closing = Vector2(f["vel"]).dot(to_s)
		if nearest_f.is_empty():
			continue
		var score: float = 0.0
		var damaged_or_retreating: bool = bool(s.get("ai_withdraw", false)) or bool(s.get("withdrawing", false)) or float(g._health_fraction(s)) < 0.72
		if damaged_or_retreating and nearest_d <= m_sens + 55.0 and nearest_closing >= 0.2:
			score = 2.0 + (1.0 - float(g._health_fraction(s)))
		elif nearest_d >= m_det * 0.75 and nearest_d <= m_sens + 65.0 and nearest_closing >= 0.5:
			score = 1.0 + clampf(nearest_closing * 0.2, 0.0, 0.8)
		if score > best_score:
			best_score = score
			best_ship = s
	if not best_ship.is_empty():
		best_ship["mine_queued"] = true


# Build 199 enemy parity: proactively pulse ready hostile satellites/probes when some player ships
# are hidden or lost (not only when 100% blind), and keep pulse cadence disciplined.
func _ai_consider_tactical_pulses() -> void:
	if int(g.turn) < 2 or int(g.turn) % 2 != 0:
		return
	var unheld: Array = []
	for f_item in (g.friendlies as Array):
		var f: Dictionary = f_item
		if bool(f["alive"]) and not bool(g.contact_manager.is_currently_detected("hostile", str(f["id"]))):
			unheld.append(f)
	if unheld.is_empty():
		return
	var gt: float = float(g.game_time)
	var ping_r: float = float(g.LightSpeedType.PING_RADIUS_HEXES)
	for pr_item in (g.probes as Array):
		var pr: Dictionary = pr_item
		if str(pr["side"]) != "hostile" or bool(pr.get("fouled", false)):
			continue
		if bool(pr.get("pulse_queued", false)) or not _pulse_ready(pr):
			continue
		if gt - float(pr.get("t0", gt)) < 20.0:
			continue
		var pr_pos: Vector2 = Vector2(pr["pos"])
		for f_item2 in unheld:
			var f2: Dictionary = f_item2
			var believed: Vector2 = g._ai_believed_pos(f2)
			if pr_pos.distance_to(believed) <= ping_r:
				pr["pulse_queued"] = true
				return


# ---------- minefields (HOUSE; PROJECT_NOTES section 6d item 8, owner spec 2026-12-04) ----------
# A minefield is a cluster of missile pods laid by a ship. It sits where it was laid (no drift).
# Its sensors (MINE_SENSOR_RANGE, the red 90-hex ring) identify enemy ships, and while it has pods
# left it fires one pod (MINE_POD_MISSILES normal missiles of the laying ship's type) at the nearest
# enemy ship in range, then MINE_VOLLEY_GAP seconds later the next. It is partly stealthy: the other
# side only finds it within MINE_DETECT_RANGE, or once it has fired (the launches give it away).
# What it sees within its sensor range is passed to its side.
# Enemy commanders who know of a field, and expect one of their ships to come within its range in
# the next minute, fire missiles at it (_ai_strike_minefields); each one that arrives may wreck a pod.

func _minefield_by_id(id: String) -> Dictionary:
	for f in g.minefields:
		if str(f["id"]) == id:
			return f
	return {}


func _on_mine_pressed() -> void:
	var s = g._active_friendly()
	if s.is_empty() or g.state != "plan" or g.replay_mode or not bool(s["alive"]):
		return
	if bool(s.get("mine_queued", false)):
		s["mine_queued"] = false
		g._log("%s's minefield is cancelled." % s["name"])
	elif int(s.get("mines_left", 0)) <= 0:
		g._log("%s has no minefield left to lay." % s["name"])
	else:
		s["mine_queued"] = true
		g._log("[color=#9cff9c]%s will lay a minefield at the commit, where it is then: %d pods of %d missiles, firing at enemy ships within %d hexes.[/color]" % [s["name"], g.MINE_PODS, g.MINE_POD_MISSILES, int(g.MINE_SENSOR_RANGE)])
	g._update_status()


func _lay_minefield(s: Dictionary) -> void:
	s["mines_left"] = int(s.get("mines_left", 0)) - 1
	var side = "hostile" if g._is_hostile(s) else "friendly"
	var field = {"id": "M%d" % g.next_mine_id, "side": side, "pos": Vector2(s["pos"]), "layer_id": str(s["id"]), "layer_name": str(s["name"]),
		"pods": g.MINE_PODS, "next_volley_t": g.game_time + g.MINE_ARM_S, "known": false, "strike_out": false}
	g.next_mine_id += 1
	g.minefields.append(field)
	g._record_event("minefield_laid", {"ship_id": str(s["id"]), "mine_id": field["id"]})
	if side == "friendly":
		g._log("[color=#9cff9c]%s lays minefield %s. It arms in %d s.[/color]" % [s["name"], field["id"], int(g.MINE_ARM_S)])


# The field's stand-in for a ship when it launches: enough of a ship for the salvo code.
func _mine_shooter(field: Dictionary) -> Dictionary:
	var layer = g._ship(str(field["layer_id"]))
	return {"id": "mine-" + str(field["id"]), "name": "Minefield %s" % field["id"], "side": str(field["side"]),
		"pos": Vector2(field["pos"]), "vel": Vector2.ZERO, "facing": 0.0, "intel": 0,
		"missile_size": int(layer.get("missile_size", 1)) if not layer.is_empty() else 1,
		"data": layer.get("data", {}) if not layer.is_empty() else {}}


func _mine_mql(field: Dictionary, r: int) -> int:
	var layer = g._ship(str(field["layer_id"]))
	var base = g.MINE_BASE_MQL
	var top = g.NEAR_RANGE
	if not layer.is_empty():
		top = g._band_top(layer)
		var band = g._band_for(layer, mini(r, top))
		if not band.is_empty():
			base = int(band["base_mql"])
	return maxi(1, base + maxi(0, int(float(r - top) / 40.0)))


func _mine_fire(field: Dictionary, target: Dictionary) -> void:
	var shooter := _mine_shooter(field)
	var r := int(round(Vector2(field["pos"]).distance_to(Vector2(target["pos"]))))
	var dir: Vector2 = (Vector2(target["pos"]) - Vector2(field["pos"])).normalized()
	var missile_size := int(shooter["missile_size"])
	var endurance = g.MissileControllerType.powered_endurance_for_size(missile_size)
	var salvo := {
		"id": g.next_id, "pos": Vector2(field["pos"]), "vel": dir * g.MISSILE_SPEED, "drift_velocity": Vector2.ZERO,
		"powered": true, "launch_time": g.game_time, "activation_time": g.game_time, "ballistic": false,
		"off_bore": false, "retarget_mql": false, "n": g.MINE_POD_MISSILES, "n_initial": g.MINE_POD_MISSILES,
		"mql": _mine_mql(field, r), "size": missile_size, "powered_seconds_max": endurance,
		"powered_seconds_remaining": endurance, "drive_exhausted": false, "target": target,
		"shooter": shooter, "owner": shooter["name"], "side": str(field["side"]), "launch_r": r,
		"probe": false, "dead": false, "from_mine": str(field["id"]),
	}
	g.next_id += 1
	g.missiles.append(salvo)
	g.salvo_index[int(salvo["id"])] = salvo
	field["pods"] = int(field["pods"]) - 1
	field["next_volley_t"] = g.game_time + g.MINE_VOLLEY_GAP
	field["known"] = true   # the launches give the field away
	g._record_event("minefield_volley", {"mine_id": str(field["id"]), "salvo_id": int(salvo["id"]), "target_id": str(target["id"])})
	if str(field["side"]) == "friendly":
		g._log("[color=#9cff9c]Minefield %s fires a pod: %d missiles at %s, range %d, MQL %d. %d pod%s left.[/color]" % [field["id"], g.MINE_POD_MISSILES, g._shown_name(target), r, int(salvo["mql"]), int(field["pods"]), "" if int(field["pods"]) == 1 else "s"])
	else:
		salvo["prompted"] = true
		salvo["detected_at"] = g.game_time
		g._log("[color=yellow]A hidden enemy minefield fires %d missiles (#%d) at %s from %d hexes! Auto countermissiles will answer.[/color]" % [g.MINE_POD_MISSILES, int(salvo["id"]), g._shown_name(target), r])


func _step_minefields(dt: float) -> void:
	if g.minefields.is_empty() and g.mine_strikes.is_empty():
		return
	for field in g.minefields:
		var side := str(field["side"])
		var enemies: Array = g.hostiles if side == "friendly" else g.friendlies
		var nearest := {}
		var nearest_d = g.MINE_SENSOR_RANGE
		for e in enemies:
			if not bool(e["alive"]):
				continue
			var d := Vector2(e["pos"]).distance_to(Vector2(field["pos"]))
			# The field's sensors share what they see with their side.
			if d <= g.MINE_SENSOR_RANGE:
				g._record_sensor_hold(side, str(e["id"]), Vector2(field["pos"]), g.game_time + 1.0)
				if d < nearest_d and not g._boarders_aboard(e, side):
					nearest_d = d
					nearest = e
			# Found when one of the other side's ships comes close enough.
			if not bool(field["known"]) and d <= g.MINE_DETECT_RANGE:
				field["known"] = true
				if side == "friendly":
					g._log("[color=orange]The enemy has found minefield %s (%s came within %d hexes).[/color]" % [field["id"], g._shown_name(e), roundi(d)])
				else:
					g._log("[color=orange]%s has found an enemy minefield %d hexes away.[/color]" % [g._shown_name(e), roundi(d)])
		if not nearest.is_empty() and int(field["pods"]) > 0 and g.game_time >= float(field["next_volley_t"]):
			_mine_fire(field, nearest)
	_ai_strike_minefields()
	_step_mine_strikes(dt)
	var mf_keep: Array = []
	for mf in g.minefields:
		if int((mf as Dictionary)["pods"]) > 0:
			mf_keep.append(mf)
	g.minefields = mf_keep


# Closest a ship comes to a point over the next `horizon` seconds on its current course.
func _closest_approach(s: Dictionary, point: Vector2, horizon: float) -> float:
	var rel: Vector2 = Vector2(s["pos"]) - point
	var v := Vector2(s["vel"])
	var t := 0.0
	if v.length_squared() > 0.0001:
		t = clampf(-rel.dot(v) / v.length_squared(), 0.0, horizon)
	return (rel + v * t).length()


# HOUSE (owner spec): an enemy commander fires on a minefield it knows about when it expects one
# of its ships to come within the field's range in the next minute (or one already is).
func _ai_strike_minefields() -> void:
	for field in g.minefields:
		if str(field["side"]) != "friendly" or not bool(field["known"]) or bool(field["strike_out"]):
			continue
		var threatened := false
		for s in g.hostiles:
			if bool(s["alive"]) and _closest_approach(s, Vector2(field["pos"]), g.AI_MINE_LOOKAHEAD_S) <= g.MINE_SENSOR_RANGE + g.AI_MINE_MARGIN:
				threatened = true
				break
		if not threatened:
			continue
		var best := {}
		var best_d := INF
		for s in g.hostiles:
			if not bool(s["alive"]) or int(s.get("magazine", 0)) <= 0 or g._disabled_reason(s) != "":
				continue
			var d := Vector2(s["pos"]).distance_to(Vector2(field["pos"]))
			if d < best_d:
				best_d = d
				best = s
		if best.is_empty():
			continue
		# Draw the missiles from the ship's tubes and magazines like a launch.
		var fired := 0
		for launcher in g._effective_launcher_boxes(best):
			if fired >= g.MINE_STRIKE_MISSILES:
				break
			if float(launcher["ready_at"]) > g.game_time:
				continue
			var mount = g._mount_for_tube(best, str(launcher["id"]))
			if g.DamageResolverType.mount_ammo(best, mount) <= 0:
				continue
			g.DamageResolverType.take_ammo(best, mount, 1)
			launcher["ready_at"] = g.game_time + g.LAUNCHER_COOLDOWN
			fired += 1
		if fired == 0:
			continue
		field["strike_out"] = true
		g.mine_strikes.append({
			"pos": Vector2(best["pos"]),
			"field_id": str(field["id"]),
			"n": fired,
			"shooter_name": g._shown_name(best),
			"side": "hostile",
			"trail": [Vector2(best["pos"])],
			"trail_times": [float(g.game_time)],
			"last_trail_t": float(g.game_time),
		})
		g._log("[color=orange]%s fires %d missiles at your minefield %s to clear the way (%d hexes).[/color]" % [g._shown_name(best), fired, field["id"], roundi(best_d)])


func _step_mine_strikes(dt: float) -> void:
	if g.mine_strikes.is_empty():
		return
	var keep: Array = []
	for k in g.mine_strikes:
		var field := _minefield_by_id(str(k["field_id"]))
		if field.is_empty():
			continue
		var to_field: Vector2 = Vector2(field["pos"]) - Vector2(k["pos"])
		var step = g.MISSILE_SPEED * dt
		if to_field.length() > step:
			k["pos"] = Vector2(k["pos"]) + to_field.normalized() * step
			var lt: float = float(k.get("last_trail_t", -1.0))
			if float(g.game_time) - lt >= 0.18:
				var tr: Array = k.get("trail", []) as Array
				var ts: Array = k.get("trail_times", []) as Array
				tr.append(Vector2(k["pos"]))
				ts.append(float(g.game_time))
				if tr.size() > 10:
					tr.pop_front()
					ts.pop_front()
				k["trail"] = tr
				k["trail_times"] = ts
				k["last_trail_t"] = float(g.game_time)
			keep.append(k)
			continue
		field["strike_out"] = false
		var wrecked := 0
		for i in range(int(k["n"])):
			if int(field["pods"]) - wrecked > 0 and g.damage_rng.randi_range(1, 100) <= g.MINE_POD_KILL_CHANCE:
				wrecked += 1
		field["pods"] = int(field["pods"]) - wrecked
		_flash_at(Vector2(field["pos"]), "-%d pods" % wrecked if wrecked > 0 else "miss")
		if str(field["side"]) == "friendly":
			if int(field["pods"]) <= 0:
				g._log("[color=orange]%s's missiles destroy minefield %s.[/color]" % [k["shooter_name"], field["id"]])
			else:
				g._log("[color=orange]%s's missiles hit minefield %s: %d pod%s wrecked, %d left.[/color]" % [k["shooter_name"], field["id"], wrecked, "" if wrecked == 1 else "s", int(field["pods"])])
		g._record_event("minefield_struck", {"mine_id": str(field["id"]), "pods_wrecked": wrecked})
	g.mine_strikes = keep


func _flash_at(pos: Vector2, text: String) -> void:
	g.flash.append({"pos": pos, "text": text, "age": 0.0})


func _draw_minefields(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	var m_clip = Rect2(-g.VIEW_MARGIN, -g.VIEW_MARGIN, g.size.x + 2.0 * g.VIEW_MARGIN, g.size.y + 2.0 * g.VIEW_MARGIN)
	for field in g.minefields:
		var friendly := str(field["side"]) == "friendly"
		if not friendly and not bool(field["known"]) and g.state != "over":
			continue
		var at: Vector2 = mid_screen + (Vector2(field["pos"]) - mid_world) * px
		var col := Color(0.6, 1.0, 0.6) if friendly else Color(1.0, 0.5, 0.35)
		if friendly:
			var r_sens = g.MINE_SENSOR_RANGE * px
			if g.VectorVfxType.circle_perimeter_intersects_rect(at, r_sens, m_clip):
				g.draw_arc(at, r_sens, 0.0, TAU, 96, Color(1.0, 0.4, 0.3, 0.14), 1.0)
			var r_det = g.MINE_DETECT_RANGE * px
			if g.VectorVfxType.circle_perimeter_intersects_rect(at, r_det, m_clip):
				g.draw_arc(at, r_det, 0.0, TAU, 96, Color(col, 0.08), 1.0)
		# One small hexagon per pod left, around the centre.
		var pods := int(field["pods"])
		for i in range(g.MINE_PODS):
			var spot = at + Vector2.from_angle(TAU * float(i) / float(g.MINE_PODS)) * 7.0
			var hexagon := PackedVector2Array()
			for k in range(7):
				hexagon.append(spot + Vector2.from_angle(TAU * float(k) / 6.0) * 3.0)
			if i < pods:
				g.draw_colored_polygon(hexagon, Color(col, 0.55))
			g.draw_polyline(hexagon, Color(col, 0.9 if i < pods else 0.3), 1.0)
		var tag = "%s  %d/%d pods" % [field["id"], pods, g.MINE_PODS]
		if friendly and bool(field["known"]):
			tag += "  (found)"
		g.draw_string(font, at + Vector2(12, -8), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(col, 0.9))
	# Build 376: Mine-sweeping missiles are rendered in the unified countermissile pass in tactical_map_draw_ops.gd.


# ---------- recon probes (HOUSE; PROJECT_NOTES section 6a item D, request 3) ----------
# A probe is launched from a ship at T+0 of a cycle along an aim the player picks with a right-click.
# It coasts with no drive (ballistic), so the other side only notices it within PROBE_DETECT_RANGE.
# Every PROBE_SAMPLE_S it sends what its passive sensor sees (PROBE_SENSOR_RANGE) down a laser link
# to its ship, or to the side's senior surviving ship if its own is gone. The report arrives after
# the light lag for the current distance, so the link follows the ship as it moves. On command (the
# order also travels at light speed) the probe pulses once: a ping from the probe's position whose
# echoes are relayed to the ship. The pulse reveals the probe, not the ship.
# Simplification: a report shows where the enemy ship is when the report arrives, not where it was
# when the probe saw it.

func _probe_by_id(id: String) -> Dictionary:
	if id == "":
		return {}
	for pr in g.probes:
		if str(pr["id"]) == id:
			return pr
	return {}


# The ship a probe reports to: its own ship (if still on the same side), or the side's senior surviving ship.
func _probe_receiver(pr: Dictionary) -> Dictionary:
	var pr_side: String = str(pr.get("side", "friendly"))
	var own: Dictionary = g._ship(str(pr.get("parent_id", "")))
	if not own.is_empty() and bool(own.get("alive", false)):
		var own_side: String = "hostile" if bool(g._is_hostile(own)) else "friendly"
		if own_side == pr_side:
			return own
	return g._side_decider(g.hostiles if pr_side == "hostile" else g.friendlies)


# Build 67: your probes and satellites that have not used up their pulse, the selected ship's first,
# oldest first within each ship. (Before, Pulse only reached the selected ship's newest probe.)
func _pulsable_devices() -> Array:
	var own_id = str(g._active_friendly().get("id", ""))
	var mine: Array = []
	var others: Array = []
	for pr in g.probes:
		if str(pr["side"]) != "friendly" or bool(pr["pulse_used"]) or bool(pr.get("fouled", false)):
			continue
		if str(pr["parent_id"]) == own_id:
			mine.append(pr)
		else:
			others.append(pr)
	return mine + others


# Can be told to pulse at this commit: no pulse order on its way and not recharging.
func _pulse_ready(pr: Dictionary) -> bool:
	return not bool(pr["pulse_used"]) and float(pr.get("pulse_at", -1.0)) < 0.0 and g.game_time >= float(pr.get("next_pulse_t", -1.0))


func _fill_pulse_menu() -> void:
	g.pulse_menu.clear()
	var devices := _pulsable_devices()
	var ready_n := 0
	for pr in devices:
		if _pulse_ready(pr) and not bool(pr["pulse_queued"]):
			ready_n += 1
	g.pulse_menu.add_icon_item(g._icon("pulse"), "Pulse all ready (%d)" % ready_n, g.PULSE_ALL_ID)
	g.pulse_menu.set_item_disabled(g.pulse_menu.get_item_index(g.PULSE_ALL_ID), ready_n == 0)
	g.pulse_menu.add_separator()
	for pr in devices:
		var idx = g.probes.find(pr)
		var is_sat := str(pr.get("kind", "probe")) == "sat"
		var label: String = "%s  %s from %s" % [str(pr["id"]), "satellite" if is_sat else "probe", str(pr.get("parent_name", "?"))]
		if bool(pr.get("system_sat", false)) and str(pr.get("role", "")) != "":
			label = "%s  %s (%s)" % [str(pr["id"]), str(pr.get("role", "System Buoy")), str(pr.get("parent_name", "?"))]
		var lag_note := ""
		var receiver := _probe_receiver(pr)
		if not receiver.is_empty():
			if g._has_gravitic_pulse("friendly"):
				lag_note = "  instant (Gravitic Pulse)"
			else:
				lag_note = "  %.1f s away" % g.LightSpeedType.lag_seconds(Vector2(receiver["pos"]).distance_to(Vector2(pr["pos"])))
		if float(pr.get("pulse_at", -1.0)) >= 0.0:
			label += "  (order on its way)"
		elif g.game_time < float(pr.get("next_pulse_t", -1.0)):
			label += "  (recharging %d s)" % int(ceil(float(pr["next_pulse_t"]) - g.game_time))
		else:
			label += lag_note
		g.pulse_menu.add_icon_check_item(g._icon("satellite" if is_sat else "probe"), label, idx)
		var at = g.pulse_menu.get_item_index(idx)
		g.pulse_menu.set_item_checked(at, bool(pr["pulse_queued"]))
		g.pulse_menu.set_item_disabled(at, not _pulse_ready(pr) and not bool(pr["pulse_queued"]))
	if devices.is_empty():
		g.pulse_menu.add_item("No probes or satellites out that can pulse", -1)
		g.pulse_menu.set_item_disabled(g.pulse_menu.get_item_count() - 1, true)


func _on_pulse_menu_chosen(id: int) -> void:
	if g.state != "plan" or g.replay_mode:
		return
	if id == g.PULSE_ALL_ID:
		var named := PackedStringArray()
		for pr in _pulsable_devices():
			if _pulse_ready(pr) and not bool(pr["pulse_queued"]):
				pr["pulse_queued"] = true
				named.append(str(pr["id"]))
		if not named.is_empty():
			g._log("[color=cyan]%s will be ordered to pulse at the commit.[/color]" % ", ".join(named))
		g.pulse_menu.hide()
	elif id >= 0 and id < g.probes.size():
		var pr: Dictionary = g.probes[id]
		if not bool(pr["pulse_queued"]) and not _pulse_ready(pr):
			return
		pr["pulse_queued"] = not bool(pr["pulse_queued"])
		if bool(pr["pulse_queued"]):
			g._log("[color=cyan]%s %s will be ordered to pulse at the commit.[/color]" % [g._probe_word(pr), pr["id"]])
		else:
			g._log("%s %s's pulse order is cancelled." % [g._probe_word(pr), pr["id"]])
		_fill_pulse_menu()
	g._update_status()
	g.queue_redraw()


func _on_probe_pressed() -> void:
	var s = g._active_friendly()
	if s.is_empty() or g.state != "plan" or g.replay_mode or not bool(s["alive"]):
		return
	if bool(s.get("probe_queued", false)):
		s["probe_queued"] = false
		g.probe_aiming = false
		g._log("%s's probe launch is cancelled." % s["name"])
	elif g.probe_aiming:
		g.probe_aiming = false
		g._log("Probe aiming cancelled.")
	elif int(s.get("probes_left", 0)) <= 0:
		g._log("%s has no probes left." % s["name"])
	else:
		g.probe_aiming = true
		g.fire_aiming = false
		g.blind_aiming = false
		g._log("[color=cyan]Right-click the map to aim %s's probe (press Probe again to cancel).[/color]" % s["name"])
	g._update_status()


func _aim_probe(world: Vector2) -> void:
	var s = g._active_friendly()
	if s.is_empty() or not bool(s["alive"]):
		return
	var aim = (world - Vector2(s["pos"])).angle()
	s["probe_queued"] = true
	s["probe_aim"] = aim
	g._log("[color=cyan]%s will launch a probe at the commit, heading %d deg. It coasts at about %.1f hex/s on top of the ship's own speed.[/color]" % [s["name"], int(round(rad_to_deg(wrapf(aim, 0.0, TAU)))), g.PROBE_LAUNCH_SPEED])


# --- Build 202: Tactical Satellite Hacking (Takeover or Spoof) ---

func _ewo_skill_bonus(sh: Dictionary) -> float:
	var crew_d: Dictionary = sh.get("crew", {}) if typeof(sh.get("crew", null)) == TYPE_DICTIONARY else {}
	var ewo_g: float = float(crew_d.get("ewo", sh.get("ewo_grade", 0.0)))
	var tech_d: Dictionary = sh.get("strategic_tech", {}) if typeof(sh.get("strategic_tech", null)) == TYPE_DICTIONARY else {}
	var sen_m: float = float(tech_d.get("sensor_mult", 1.0))
	return ewo_g * 0.08 + maxf(0.0, sen_m - 1.0) * 0.25


func _best_hacker_for(pr: Dictionary, side: String) -> Dictionary:
	var ships: Array = g.friendlies if side == "friendly" else g.hostiles
	var p_pos: Vector2 = Vector2(pr["pos"])
	var best: Dictionary = {}
	var best_score: float = -1e9
	for item in ships:
		var sh: Dictionary = item
		if not bool(sh.get("alive", false)):
			continue
		var dist: float = Vector2(sh["pos"]).distance_to(p_pos)
		if dist > SAT_HACK_RANGE:
			continue
		var score: float = _ewo_skill_bonus(sh) * 100.0 - dist * 0.25
		if score > best_score:
			best_score = score
			best = sh
	return best


func _hack_chance(hacker: Dictionary, mode: String) -> float:
	var base_p: float = 0.50 if mode == "takeover" else 0.68
	var bonus: float = _ewo_skill_bonus(hacker)
	return clampf(base_p + bonus, 0.25, 0.92 if mode == "takeover" else 0.96)


func _sat_hack_locked(pr: Dictionary, side: String) -> bool:
	return g.game_time < float(pr.get("hack_lockout_until_" + side, -1.0))


func _sat_hack_in_flight(pr: Dictionary, side: String) -> bool:
	var pid: String = str(pr.get("id", ""))
	for item in pending_sat_hacks:
		var h: Dictionary = item
		if str(h.get("probe_id", "")) == pid and str(h.get("side", "")) == side:
			return true
	return false


func _hackable_satellites() -> Array:
	var out: Array = []
	for item in g.probes:
		var pr: Dictionary = item
		if str(pr.get("kind", "probe")) != "sat" or str(pr.get("side", "")) != "hostile":
			continue
		if bool(pr.get("fouled", false)):
			continue
		if not bool(pr.get("spotted", false)) and float(pr.get("revealed_until", -1.0)) <= g.game_time:
			continue
		if _best_hacker_for(pr, "friendly").is_empty():
			continue
		out.append(pr)
	return out


func _fill_hack_menu() -> void:
	g.hack_menu.clear()
	var targets: Array = _hackable_satellites()
	if targets.is_empty():
		g.hack_menu.add_item("No spotted enemy satellites within %d hexes" % int(SAT_HACK_RANGE), -1)
		g.hack_menu.set_item_disabled(0, true)
		return
	var gp_on: bool = g._has_gravitic_pulse("friendly")
	for item in targets:
		var pr: Dictionary = item
		var idx: int = g.probes.find(pr)
		if idx < 0:
			continue
		var hacker: Dictionary = _best_hacker_for(pr, "friendly")
		var dist: float = Vector2(hacker["pos"]).distance_to(Vector2(pr["pos"]))
		var lag_txt: String = "instant" if gp_on else "%.1fs" % g.LightSpeedType.lag_seconds(dist)
		var locked: bool = _sat_hack_locked(pr, "friendly")
		var in_flt: bool = _sat_hack_in_flight(pr, "friendly")
		var q_mode: String = str(pr.get("hack_queued_mode", ""))
		var status_s: String = ""
		if in_flt:
			status_s = " (HACK in flight)"
		elif locked:
			var rem_l: int = int(ceil(float(pr.get("hack_lockout_until_friendly", 0.0)) - g.game_time))
			status_s = " (locked %ds)" % maxi(1, rem_l)
		var p_take: int = roundi(_hack_chance(hacker, "takeover") * 100.0)
		var p_spoof: int = roundi(_hack_chance(hacker, "spoof") * 100.0)
		var take_id: int = idx * 2
		var spoof_id: int = idx * 2 + 1
		g.hack_menu.add_icon_check_item(g._icon("satellite"), "%s  Takeover (~%d%% · %s · %s)%s" % [str(pr["id"]), p_take, str(hacker["name"]), lag_txt, status_s], take_id)
		var at_t: int = g.hack_menu.get_item_index(take_id)
		g.hack_menu.set_item_checked(at_t, q_mode == "takeover")
		g.hack_menu.set_item_disabled(at_t, (locked or in_flt) and q_mode != "takeover")
		g.hack_menu.add_icon_check_item(g._icon("pulse"), "%s  Spoof %ds (~%d%% · %s · %s)%s" % [str(pr["id"]), int(SAT_SPOOF_DURATION), p_spoof, str(hacker["name"]), lag_txt, status_s], spoof_id)
		var at_s: int = g.hack_menu.get_item_index(spoof_id)
		g.hack_menu.set_item_checked(at_s, q_mode == "spoof")
		g.hack_menu.set_item_disabled(at_s, (locked or in_flt) and q_mode != "spoof")


func _on_hack_menu_chosen(id: int) -> void:
	if g.state != "plan" or g.replay_mode or id < 0:
		return
	var idx: int = int(id / 2)
	var mode: String = "takeover" if (id % 2) == 0 else "spoof"
	if idx < 0 or idx >= g.probes.size():
		return
	var pr: Dictionary = g.probes[idx]
	var cur_m: String = str(pr.get("hack_queued_mode", ""))
	if cur_m == mode:
		pr["hack_queued_mode"] = ""
		g._log("Satellite %s hack order cancelled." % str(pr["id"]))
	else:
		if _sat_hack_locked(pr, "friendly") or _sat_hack_in_flight(pr, "friendly"):
			return
		pr["hack_queued_mode"] = mode
		var verb: String = "takeover intrusion" if mode == "takeover" else "telemetry spoof (%ds)" % int(SAT_SPOOF_DURATION)
		g._log("[color=cyan]Satellite %s queued for %s at commit.[/color]" % [str(pr["id"]), verb])
	_fill_hack_menu()
	g._update_status()
	g.queue_redraw()


func _fire_queued_sat_hacks() -> void:
	for item in g.probes:
		var pr: Dictionary = item
		var mode: String = str(pr.get("hack_queued_mode", ""))
		if mode == "":
			continue
		pr["hack_queued_mode"] = ""
		if str(pr.get("side", "")) != "hostile":
			continue
		var hacker: Dictionary = _best_hacker_for(pr, "friendly")
		if hacker.is_empty():
			g._log("[color=#9fb4c8]Satellite %s drifted outside %d-hex hack range.[/color]" % [str(pr["id"]), int(SAT_HACK_RANGE)])
			continue
		_send_sat_hack(pr, hacker, "friendly", mode)


func _send_sat_hack(pr: Dictionary, hacker: Dictionary, side: String, mode: String) -> void:
	var dist: float = Vector2(hacker["pos"]).distance_to(Vector2(pr["pos"]))
	var lag: float = 0.0 if g._has_gravitic_pulse(side) else g.LightSpeedType.lag_seconds(dist)
	pending_sat_hacks.append({
		"probe": pr,
		"probe_id": str(pr["id"]),
		"hacker": hacker,
		"side": side,
		"mode": mode,
		"arrives_at": g.game_time + lag,
	})
	if side == "friendly":
		if lag > 0.05:
			_add_light_signal(Vector2(hacker["pos"]), "", str(pr["id"]), lag, Color(0.98, 0.72, 0.25), "HACK")
			g._log("[color=cyan]%s transmitting %s intrusion to enemy satellite %s (arrives in %.1f s).[/color]" % [str(hacker["name"]), mode, str(pr["id"]), lag])
		else:
			g._log("[color=cyan]%s transmitting instant %s intrusion to enemy satellite %s (Gravitic Pulse).[/color]" % [str(hacker["name"]), mode, str(pr["id"])])


func _step_sat_hacks() -> void:
	if pending_sat_hacks.is_empty():
		return
	var keep: Array = []
	for item in pending_sat_hacks:
		var h: Dictionary = item
		if g.game_time < float(h["arrives_at"]):
			keep.append(h)
			continue
		var pr: Dictionary = h["probe"]
		var side: String = str(h["side"])
		var mode: String = str(h["mode"])
		var hacker: Dictionary = h["hacker"]
		if g.probes.find(pr) < 0 or str(pr.get("side", "")) == side:
			continue
		var chance: float = _hack_chance(hacker, mode)
		if g.damage_rng.randf() < chance:
			if mode == "takeover":
				var new_owner: Dictionary = hacker if (not hacker.is_empty() and bool(hacker.get("alive", false))) else g._side_decider(g.hostiles if side == "hostile" else g.friendlies)
				pr["side"] = side
				pr["parent_id"] = str(new_owner.get("id", ""))
				pr["parent_name"] = str(new_owner.get("name", ""))
				pr["known"] = {}
				pr["reports"] = []
				pr["pulse_queued"] = false
				pr["pulse_at"] = -1.0
				pr["spoofed_until"] = -1.0
				pr["hacked_by"] = side
				pr["spotted"] = true
				pr.erase("hack_lockout_until_friendly")
				pr.erase("hack_lockout_until_hostile")
				if side == "friendly":
					g._log("[color=#6ee7b7]EWO SUCCESS: %s hijacked enemy satellite %s! It now reports to your fleet.[/color]" % [str(hacker["name"]), str(pr["id"])])
				else:
					g._log("[color=orange]COMMS BREACH: Enemy EWO hijacked your satellite %s![/color]" % str(pr["id"]))
			else:
				pr["spoofed_until"] = g.game_time + SAT_SPOOF_DURATION
				pr["reports"] = []
				if side == "friendly":
					g._log("[color=#6ee7b7]EWO SUCCESS: %s spoofed enemy satellite %s — feeding false telemetry for %ds.[/color]" % [str(hacker["name"]), str(pr["id"]), int(SAT_SPOOF_DURATION)])
				else:
					g._log("[color=orange]EWO ALERT: Enemy jamming spoofed your satellite %s for %ds![/color]" % [str(pr["id"]), int(SAT_SPOOF_DURATION)])
		else:
			pr["hack_lockout_until_" + side] = g.game_time + SAT_HACK_LOCKOUT
			if side == "friendly":
				g._log("[color=#f59e0b]%s failed to breach satellite %s (%ds encryption lockout).[/color]" % [str(hacker["name"]), str(pr["id"]), int(SAT_HACK_LOCKOUT)])
	pending_sat_hacks = keep


func _ai_consider_sat_hack() -> void:
	for item in g.probes:
		var pr: Dictionary = item
		if str(pr.get("kind", "probe")) != "sat" or str(pr.get("side", "")) != "friendly":
			continue
		if bool(pr.get("fouled", false)):
			continue
		if not bool(pr.get("spotted", false)) and float(pr.get("revealed_until", -1.0)) <= g.game_time:
			continue
		if _sat_hack_locked(pr, "hostile") or _sat_hack_in_flight(pr, "hostile"):
			continue
		if float(pr.get("spoofed_until", -1.0)) > g.game_time:
			continue
		var hacker: Dictionary = _best_hacker_for(pr, "hostile")
		if hacker.is_empty():
			continue
		if g.damage_rng.randf() < 0.30:
			var mode: String = "spoof" if g.damage_rng.randf() < 0.60 else "takeover"
			_send_sat_hack(pr, hacker, "hostile", mode)
			return


# Build 204: Spawn persistent 4X star-system minefields into tactical combat
func spawn_persistent_minefields(saved_fields: Array, player_faction: String) -> void:
	var added: int = 0
	for mf_v in saved_fields:
		var mf: Dictionary = mf_v as Dictionary
		var pods: int = int(mf.get("pods", 0))
		if pods <= 0:
			continue
		var side: String = "friendly" if str(mf.get("faction", "")) == player_faction else "hostile"
		var pos: Vector2 = Vector2(float(mf.get("pos_x", 0.0)), float(mf.get("pos_y", 0.0)))
		var field: Dictionary = {
			"id": "M%d" % g.next_mine_id,
			"side": side,
			"pos": pos,
			"layer_id": "persistent",
			"layer_name": str(mf.get("layer_name", "System Minefield")),
			"pods": pods,
			"next_volley_t": g.game_time + 5.0,
			"known": side == "friendly",
			"strike_out": false,
		}
		g.next_mine_id += 1
		g.minefields.append(field)
		added += 1
	if added > 0:
		g._log("[color=#ffd27a]%d persistent system minefield%s detected in the battlespace.[/color]" % [added, "" if added == 1 else "s"])


# Build 204: Active Tactical Mine-Sweeping — fires a clearing volley at the nearest spotted enemy minefield
func _on_sweep_mines_pressed() -> void:
	var s: Dictionary = g._active_friendly()
	if s.is_empty() or str(g.state) != "plan" or bool(g.replay_mode) or not bool(s["alive"]):
		return
	var best_field: Dictionary = {}
	var best_d: float = INF
	for mf_v in (g.minefields as Array):
		var mf: Dictionary = mf_v as Dictionary
		if str(mf.get("side", "")) == "friendly" or not bool(mf.get("known", false)) or int(mf.get("pods", 0)) <= 0:
			continue
		if bool(mf.get("strike_out", false)):
			continue
		var d: float = Vector2(s["pos"]).distance_to(Vector2(mf["pos"]))
		if d < best_d:
			best_d = d
			best_field = mf
	if best_field.is_empty():
		g._log("[color=#9fb4c8]No spotted enemy minefield available to sweep.[/color]")
		return
	var fired: int = 0
	for launcher in g._effective_launcher_boxes(s):
		if fired >= g.MINE_STRIKE_MISSILES:
			break
		if float(launcher["ready_at"]) > g.game_time:
			continue
		var mount: String = g._mount_for_tube(s, str(launcher["id"]))
		if g.DamageResolverType.mount_ammo(s, mount) <= 0:
			continue
		g.DamageResolverType.take_ammo(s, mount, 1)
		launcher["ready_at"] = g.game_time + g.LAUNCHER_COOLDOWN
		fired += 1
	if fired <= 0:
		g._log("[color=orange]%s has no ready launchers or missiles to sweep minefield %s.[/color]" % [str(s["name"]), str(best_field["id"])])
		return
	best_field["strike_out"] = true
	g.mine_strikes.append({
		"pos": Vector2(s["pos"]),
		"field_id": str(best_field["id"]),
		"n": fired,
		"shooter_name": str(s["name"]),
		"side": "friendly",
		"trail": [Vector2(s["pos"])],
		"trail_times": [float(g.game_time)],
		"last_trail_t": float(g.game_time),
	})
	g._log("[color=#66f2ff]%s launches %d mine-sweeping missiles at enemy minefield %s (%d hexes)![/color]" % [str(s["name"]), fired, str(best_field["id"]), roundi(best_d)])
	g._update_status()



