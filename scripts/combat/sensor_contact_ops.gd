extends RefCounted
# Active pings, silent running, stealth/dark mode, contact tracking, light-speed intel pulses,
# and blind-salvo seeker logic (extracted from playtest.gd, Build 190).

const DefenseResolverType = preload("res://scripts/combat/defense_resolver.gd")
const LightSpeedType = preload("res://scripts/combat/light_speed.gd")
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")
const SilentRunningType = preload("res://scripts/combat/silent_running.gd")
const StealthType = preload("res://scripts/combat/stealth.gd")
const VectorVfxType = preload("res://scripts/ui/vector_vfx.gd")
const ParallelSimKernelsType = preload("res://scripts/combat/parallel_sim_kernels.gd")

const CONTACT_PULSE_GAP_S := 6.0
const CONTACT_PULSE_COL_FRIENDLY := Color(0.55, 0.85, 1.0)
const CONTACT_PULSE_COL_HOSTILE := Color(1.0, 0.55, 0.4)
const SCOUT_SENSOR_MULT := 1.25
const SCOUT_TRACK_RATE_MULT := 1.60
const BURN_THROUGH_TRACK_RATE_MULT := 1.40
const SCOUT_STEALTH_PENETRATION := 1.15

var g: Control
var _sight_cache_t: float = -999.0
var _sight_cache: Dictionary = {}
var _parallel_kernels: ParallelSimKernelsType = ParallelSimKernelsType.new()
var _f_obs_buf: PackedVector2Array = PackedVector2Array()
var _h_obs_buf: PackedVector2Array = PackedVector2Array()
var _live_salvos: Array = []
var _live_cids: PackedStringArray = PackedStringArray()
var _live_is_f: PackedByteArray = PackedByteArray()
var _live_pos: PackedVector2Array = PackedVector2Array()
var _live_r_sq: PackedFloat32Array = PackedFloat32Array()
var _sight_events_buf: Array = []


func _init(host: Control) -> void:
	g = host


# ---------- active ping (HOUSE, PROJECT_NOTES section 6a item B) ----------

func _can_ping(s: Dictionary) -> bool:
	if not StealthType.weapons_on(s):
		return false
	return bool(s.get("alive", false)) and float(g.game_time) - float(s.get("last_ping_t", -1000.0)) >= float(g.PING_COOLDOWN_S)


# ---------- silent running (Build 65, section 6d item 5) ----------

func _on_silent_pressed() -> void:
	var active: Dictionary = g._active_friendly()
	if active.is_empty() or str(g.state) != "plan" or bool(g.replay_mode) or not bool(active["alive"]):
		return
	if StealthType.active(active):
		g._log("[color=#9fb4c8]%s is running dark; silent running can't be changed until it is fully awake.[/color]" % active["name"])
		return
	var to_silent: bool = not SilentRunningType.is_silent(active)
	var changed: Array = []
	var gt: float = float(g.game_time)
	var p_range: float = float(g.PASSIVE_SHIP_RANGE)
	for ship_item in (g._posture_ships() as Array):
		var ship: Dictionary = ship_item
		if ship.is_empty() or not bool(ship["alive"]):
			continue
		var did: bool = SilentRunningType.go_silent(ship) if to_silent else SilentRunningType.go_loud(ship, gt)
		if did:
			if to_silent:
				ship["ew_mode"] = "passive"
			changed.append(ship)
			g._record_event("silent_running", {"ship_id": str(ship["id"]), "mode": SilentRunningType.mode(ship)})
	if not changed.is_empty():
		if to_silent:
			g._log("[color=#b8a8ff]%s run%s silent: enemy passive sensors now find %s only within %d hexes. Drive held to %d%%.[/color]" % [
				g._ship_names(changed), "s" if changed.size() == 1 else "", "it" if changed.size() == 1 else "them",
				int(SilentRunningType.detect_range(p_range, changed[0])), int(round(SilentRunningType.DRIVE_FACTOR * 100.0))])
		else:
			g._log("[color=#b8a8ff]%s go%s loud. Full drive and a ready crew in %d s; %s can be seen at the full %d hexes from now.[/color]" % [
				g._ship_names(changed), "es" if changed.size() == 1 else "", int(SilentRunningType.WAKE_S), "it" if changed.size() == 1 else "they", int(p_range)])
	g._update_status()
	g.queue_redraw()


# Build 250: Active Electronic Warfare mode toggle (Passive / Active Jamming / Sensor Burn-Through).
func _set_ew_mode(mode: String) -> void:
	var active: Dictionary = g._active_friendly()
	var cur_st: String = str(g.state)
	if active.is_empty() or (cur_st != "plan" and cur_st != "pause") or bool(g.replay_mode) or not bool(active["alive"]):
		return
	var norm: String = mode if DefenseResolverType.EW_MODE_DEFS.has(mode) else "passive"
	if norm != "passive" and StealthType.active(active):
		g._log("[color=#9fb4c8]%s is running dark; active EW emissions cannot be engaged until awake.[/color]" % str(active["name"]))
		g._update_status()
		return
	var changed: Array = []
	for ship_item in (g._posture_ships() as Array):
		var ship: Dictionary = ship_item
		if ship.is_empty() or not bool(ship["alive"]):
			continue
		if norm != "passive" and StealthType.active(ship):
			continue
		if DefenseResolverType.ew_mode(ship) == norm:
			continue
		ship["ew_mode"] = norm
		if norm != "passive":
			_break_silence(ship, "active EW emissions")
		changed.append(ship)
		g._record_event("ew_mode", {"ship_id": str(ship["id"]), "mode": norm})
	if not changed.is_empty():
		var lbl: String = DefenseResolverType.ew_mode_label(norm)
		var effect: String = "baseline ECM, MQL, sensors, and signature."
		if norm == "jamming":
			effect = "+2 ECM (+1 umbrella to allies within 6 hx), +1 outgoing MQL, -15% passive sensor range, +45% emission signature."
		elif norm == "burn_through":
			effect = "+30% sensor range, -1 outgoing MQL, -0.4s Auto-CM lock, -1 ECM punch vs enemy active jamming, -1 own ECM, +55% signature."
		g._log("[color=#74d8ff]EW MODE (%s): %s switched to %s — %s[/color]" % [
			lbl, g._ship_names(changed), lbl, effect])
	g._update_status()
	g.queue_redraw()


func _set_decoy_mode(mode: String) -> void:
	var cur_st: String = str(g.state)
	if bool(g.replay_mode) or (cur_st != "plan" and cur_st != "pause"):
		return
	var norm: String = mode.strip_edges().to_lower()
	if not DefenseResolverType.DECOY_MODES.has(norm):
		norm = "auto"
	var changed: Array = []
	for sh in g._posture_ships():
		var ship: Dictionary = sh as Dictionary
		if not bool(ship.get("alive", false)):
			continue
		if DefenseResolverType.decoy_mode(ship) == norm:
			continue
		ship["decoy_mode"] = norm
		changed.append(ship)
		g._record_event("decoy_mode", {"ship_id": str(ship["id"]), "mode": norm})
	if not changed.is_empty():
		var lbl: String = "Auto (4+)"
		var effect: String = "deploys decoys automatically against incoming salvos of 4+ missiles."
		if norm == "heavy":
			lbl = "Heavy Only (10+)"
			effect = "conserves decoys for heavy salvos of 10+ missiles."
		elif norm == "hold":
			lbl = "Hold Fire"
			effect = "holds all decoys in reserve until re-authorized."
		g._log("[color=#74d8ff]DECOY DOCTRINE (%s): %s — %s[/color]" % [
			lbl, g._ship_names(changed), effect])
	g._update_status()
	g.queue_redraw()


func _break_silence(s: Dictionary, why: String) -> void:
	if not SilentRunningType.go_loud(s, float(g.game_time)):
		return
	g._record_event("silent_running", {"ship_id": str(s["id"]), "mode": "waking", "why": why})
	if not bool(g._is_hostile(s)):
		g._log("[color=orange]%s gives itself away with %s and is no longer running silent. Full drive and a ready crew in %d s.[/color]" % [s["name"], why, int(SilentRunningType.WAKE_S)])


func _step_silence() -> void:
	var gt: float = float(g.game_time)
	for s_item in (g.fleet as Array):
		var s: Dictionary = s_item
		if SilentRunningType.step(s, gt) and bool(s["alive"]) and not bool(g._is_hostile(s)):
			g._log("%s is fully loud again: full drive, crew ready." % s["name"])


# ---------- stealth (Build 89, item 5 of the owner's 2026-12-06 list) ----------

func _on_stealth_pressed() -> void:
	var active: Dictionary = g._active_friendly()
	if active.is_empty() or str(g.state) != "plan" or bool(g.replay_mode) or not bool(active["alive"]):
		return
	var to_dark: bool = not StealthType.is_dark(active)
	var changed: Array = []
	var gt: float = float(g.game_time)
	var p_range: float = float(g.PASSIVE_SHIP_RANGE)
	for ship_item in (g._posture_ships() as Array):
		var ship: Dictionary = ship_item
		if ship.is_empty() or not bool(ship["alive"]):
			continue
		var did: bool = StealthType.go_dark(ship) if to_dark else StealthType.wake(ship, gt)
		if not did:
			continue
		changed.append(ship)
		if to_dark:
			_apply_dark(ship)
		g._record_event("stealth", {"ship_id": str(ship["id"]), "mode": StealthType.mode(ship)})
	if not changed.is_empty():
		var one: bool = changed.size() == 1
		if to_dark:
			g._log("[color=#9fb4c8]%s go%s dark: drive, wedge, sidewalls and active defences off, coasting at %.1f hex/s. Enemy sensors find %s only within %d hexes. No firing until fully awake again.[/color]" % [
				g._ship_names(changed), "es" if one else "", Vector2((changed[0] as Dictionary)["vel"]).length(), "it" if one else "them",
				int(round(p_range * StealthType.DETECT_FACTOR))])
		else:
			g._log("[color=#9fb4c8]%s begin%s waking up: drive and wedge in %d s, defences in %d s, weapons in %d s. Until the drive is lit %s can be found at %d hexes.[/color]" % [
				g._ship_names(changed), "s" if one else "", int(StealthType.DRIVE_AT_S), int(StealthType.DEFENSES_AT_S), int(StealthType.READY_AT_S),
				"it" if one else "they", int(round(p_range * StealthType.WAKE_DETECT_FACTOR))])
	g._update_status()
	g.queue_redraw()


func _apply_dark(s: Dictionary) -> void:
	SilentRunningType.reset(s)
	s["ew_mode"] = "passive"
	s["coast"] = true
	s["sidewalls_down"] = true
	s["wedge_side"] = ""
	s["wedge_target"] = ""
	s["wedge_roll_left"] = 0.0
	s.erase("dest")
	s.erase("waypoints")
	s.erase("move_arrived")
	s["ping_queued"] = false
	s["probe_queued"] = false
	s["board_queued"] = false


func _step_stealth() -> void:
	var gt: float = float(g.game_time)
	var p_range: float = float(g.PASSIVE_SHIP_RANGE)
	for s_item in (g.fleet as Array):
		var s: Dictionary = s_item
		if not StealthType.active(s):
			continue
		s["sidewalls_down"] = not StealthType.defenses_on(s, gt)
		var reached: String = StealthType.step(s, gt)
		if reached == "":
			continue
		if reached == "ready":
			s["sidewalls_down"] = false
		g._record_event("stealth", {"ship_id": str(s["id"]), "mode": StealthType.mode(s), "step": reached})
		if bool(g._is_hostile(s)) or not bool(s["alive"]):
			continue
		match reached:
			"drive":
				g._log("[color=#9fb4c8]%s lights its drive and wedge; it can be seen at the full %d hexes again. Helm answers (throttle to resume thrust).[/color]" % [s["name"], int(p_range)])
			"defenses":
				g._log("[color=#9fb4c8]%s has its sidewalls, ECM, point defense and countermissiles back.[/color]" % s["name"])
			"ready":
				g._log("[color=#9fb4c8]%s is fully awake: weapons, pings, probes and boarding craft ready.[/color]" % s["name"])


func _stealth_drive_on(s: Dictionary) -> bool:
	return StealthType.drive_on(s, float(g.game_time))


func _stealth_defenses_on(s: Dictionary) -> bool:
	return StealthType.defenses_on(s, float(g.game_time))


func _stealth_weapons_on(s: Dictionary) -> bool:
	return StealthType.weapons_on(s)


func _stealth_ready_left(s: Dictionary) -> float:
	return StealthType.ready_left(s, float(g.game_time))


func _is_scout_ship(s: Dictionary) -> bool:
	var s_data: Dictionary = s.get("data", {}) as Dictionary
	return bool(s_data.get("is_manned_scout", false)) or str(s_data.get("type", "")) == "SC"


func effective_sensor_range(s: Dictionary) -> float:
	var base_r: float = float(g.PASSIVE_SHIP_RANGE)
	var tech_sen: float = float((s.get("strategic_tech", {}) as Dictionary).get("sensor_mult", 1.0))
	var adm_d: Dictionary = g.strategic_bridge_ops._active_admiral_for(s)
	var adm_sen: float = maxf(1.0, float(adm_d.get("sensor_mult", 1.0)))
	var ew_foul: float = MissileTypesType.EW_FOUL_SENSOR_MULT if bool(g._sensors_fouled(s)) else 1.0
	var ew_mode_sen: float = DefenseResolverType.ew_sensor_mult(s)
	var scout_sen: float = SCOUT_SENSOR_MULT if _is_scout_ship(s) else 1.0
	var lac_sen: float = g.LacOpsType.wing_sensor_mult(s)
	var shock_sen: float = 0.45 if float(s.get("translation_shock_until", -1.0)) > float(g.game_time) else 1.0
	return base_r * tech_sen * adm_sen * ew_foul * ew_mode_sen * scout_sen * lac_sen * shock_sen


func effective_signature_range(s: Dictionary) -> float:
	return _detect_range(float(g.PASSIVE_SHIP_RANGE), s)


func _detect_range(base: float, t: Dictionary) -> float:
	var eff_base: float = base
	var t_data: Dictionary = t.get("data", {}) as Dictionary
	if bool(t_data.get("is_manned_scout", false)) or str(t_data.get("type", "")) == "SC":
		eff_base *= float(t_data.get("stealth_mult", 0.60))
	eff_base *= g.LacOpsType.wing_signature_mult(t)
	# Build 411 (Packet 12): Overthrust or Burn-Through inside a nebula spikes signature 1.5x.
	if g.scenario_rt != null and g.scenario_rt.point_in_nebula(Vector2(t["pos"])):
		if bool(t.get("overthrust", false)) or DefenseResolverType.ew_mode(t) == "burn_through":
			eff_base *= 1.50
	if StealthType.active(t):
		return StealthType.detect_range(eff_base, t, float(g.game_time))
	eff_base *= DefenseResolverType.ew_signature_mult(t)
	return SilentRunningType.detect_range(eff_base, t)


func _ship_drive_factor(s: Dictionary) -> float:
	if not StealthType.drive_on(s, float(g.game_time)):
		return 0.0
	return SilentRunningType.drive_factor(s)


func _drive_factor(s: Dictionary) -> float:
	if not bool(s.get("_is_form_anchor", false)):
		return _ship_drive_factor(s)
	var sid: String = str(s.get("id", ""))
	if not sid.begins_with("formation-"):
		return _ship_drive_factor(s)
	var forms: Dictionary = g.formations
	var form: Dictionary = forms.get(int(sid.trim_prefix("formation-")), {})
	if form.is_empty():
		return 1.0
	var members: Array = g._formation_members(form, g.ship_index)
	var raw: float = float(g._formation_speed_cap(members))
	if members.is_empty() or raw <= 0.0:
		return 1.0
	var limited: float = INF
	for m_item in members:
		var m: Dictionary = m_item
		limited = minf(limited, float(m["max_speed"]) * _ship_drive_factor(m))
	return clampf(limited * float(g.FORMATION_SPEED_MARGIN) / raw, 0.0, 1.0)


func _ai_believed_pos(target: Dictionary) -> Vector2:
	var tid: String = str(target.get("id", ""))
	if bool(g.contact_manager.is_currently_detected("hostile", tid)):
		return Vector2(target["pos"])
	var last_seen: Dictionary = g.ai_last_seen
	if last_seen.has(tid):
		var rec: Array = last_seen[tid]
		return Vector2(rec[0]) + Vector2(rec[1]) * minf(float(g.AI_DEAD_RECKON_S), float(g.game_time) - float(rec[2]))
	if g.ai_search_point != null:
		return Vector2(g.ai_search_point)
	return Vector2(target["pos"])


func _ping_wait(s: Dictionary) -> int:
	return int(ceil(maxf(0.0, float(g.PING_COOLDOWN_S) - (float(g.game_time) - float(s.get("last_ping_t", -1000.0))))))


func _on_ping_pressed() -> void:
	var s: Dictionary = g._active_friendly()
	if s.is_empty() or str(g.state) != "plan" or bool(g.replay_mode) or not bool(s["alive"]):
		return
	if bool(s.get("ping_queued", false)):
		s["ping_queued"] = false
		g._log("%s's ping is cancelled." % s["name"])
	elif not StealthType.weapons_on(s):
		g._log("[color=#9fb4c8]%s is running dark; it can ping once it is fully awake.[/color]" % s["name"])
	elif not _can_ping(s):
		g._log("%s pinged recently and can ping again in %d s." % [s["name"], _ping_wait(s)])
	else:
		s["ping_queued"] = true
		g._log("[color=cyan]%s will ping at the start of the cycle. The pulse reaches %d hexes in %d s, and every enemy ship it touches will know where %s is.[/color]" % [s["name"], int(LightSpeedType.PING_RADIUS_HEXES), int(LightSpeedType.lag_seconds(LightSpeedType.PING_RADIUS_HEXES)), s["name"]])
	g._update_status()


func _fire_queued_pings() -> void:
	for s_item in (g.fleet as Array):
		var s: Dictionary = s_item
		if bool(s.get("ping_queued", false)):
			s["ping_queued"] = false
			if _can_ping(s):
				_emit_ping(s)


func _emit_ping(s: Dictionary) -> void:
	_break_silence(s, "its ping")
	var gt: float = float(g.game_time)
	s["last_ping_t"] = gt
	var is_host: bool = bool(g._is_hostile(s))
	(g.pings as Array).append({"origin": Vector2(s["pos"]), "t0": gt, "side": "hostile" if is_host else "friendly",
		"emitter_id": str(s["id"]), "emitter_name": str(s["name"]), "reached": {}, "returned": {}, "heard": false, "done": false})
	g._record_event("ping", {"ship_id": str(s["id"])})
	if g.tactical_audio != null and not is_host:
		g.tactical_audio.play("sensor_ping", Vector2(s["pos"]))
	if not is_host:
		g._log("[color=cyan]%s pings.[/color]" % s["name"])


func _step_pings() -> void:
	var gt: float = float(g.game_time)
	var p_hold_s: float = float(g.PING_HOLD_S)
	var ai_ans: Array = g.ai_ping_answers
	if not ai_ans.is_empty():
		var due: Array = []
		var pending_ans: Array = []
		for x_item in ai_ans:
			var x_arr: Array = x_item
			if gt >= float(x_arr[0]):
				due.append(x_arr)
			else:
				pending_ans.append(x_arr)
		g.ai_ping_answers = pending_ans
		for x_item2 in due:
			var x: Array = x_item2
			var heard_by: Dictionary = g._ship(str(x[1]))
			if not heard_by.is_empty() and bool(heard_by["alive"]):
				g._ai_answer_ping(heard_by, Vector2(x[2]))
	var cur_pings: Array = g.pings
	if cur_pings.is_empty():
		return
	var echo_all: float = LightSpeedType.echo_seconds(LightSpeedType.PING_RADIUS_HEXES)
	var answers: Array = []
	for p_item in cur_pings:
		var p: Dictionary = p_item
		if bool(p["done"]):
			continue
		var age: float = gt - float(p["t0"])
		var front: float = LightSpeedType.front_radius(age)
		var origin: Vector2 = p["origin"]
		var side: String = str(p["side"])
		var listener_side: String = "hostile" if side == "friendly" else "friendly"
		var reached: Dictionary = p["reached"]
		var returned: Dictionary = p["returned"]
		var reached_m: Dictionary = p.get("reached_missiles", {}) as Dictionary
		var returned_m: Dictionary = p.get("returned_missiles", {}) as Dictionary
		p["reached_missiles"] = reached_m
		p["returned_missiles"] = returned_m
		var target_pool: Array = (g.hostiles as Array) if side == "friendly" else (g.friendlies as Array)
		for t_item in target_pool:
			var t: Dictionary = t_item
			var tid: String = str(t["id"])
			if reached.has(tid) or not bool(t["alive"]):
				continue
			var d: float = origin.distance_to(Vector2(t["pos"]))
			if d > front:
				continue
			reached[tid] = gt + LightSpeedType.lag_seconds(d)
			_ping_heard(p, t, listener_side)
			if listener_side == "hostile" and not bool(p.get("answered", false)):
				p["answered"] = true
				answers.append([t, Vector2(p["origin"])])
		# Build 277: Active pings also sweep opposing undetected missile salvos within PING_RADIUS_HEXES.
		for m_item in (g.missiles as Array):
			var m: Dictionary = m_item
			if bool(m.get("dead", false)) or int(m.get("n", 0)) <= 0:
				continue
			if bool(g._is_hostile_salvo(m)) != (side == "friendly"):
				continue
			var mcid: String = "salvo-%d" % int(m["id"])
			if reached_m.has(mcid):
				continue
			var md: float = origin.distance_to(Vector2(m["pos"]))
			if md <= front and md <= LightSpeedType.PING_RADIUS_HEXES:
				reached_m[mcid] = gt + LightSpeedType.lag_seconds(md)
		var ping_rx: Dictionary = g._ship(str(p.get("emitter_id", "")))
		var ping_origin: Vector2 = Vector2(ping_rx["pos"]) if not ping_rx.is_empty() else Vector2(p["origin"])
		var relay_d: float = float(p.get("relay_delay", 0.0))
		for tid_k in reached.keys():
			if not returned.has(tid_k) and gt >= float(reached[tid_k]) + relay_d:
				returned[tid_k] = true
				_record_sensor_hold(side, str(tid_k), ping_origin, gt + p_hold_s)
		for mcid_k in reached_m.keys():
			if not returned_m.has(mcid_k) and gt >= float(reached_m[mcid_k]) + relay_d:
				returned_m[mcid_k] = true
				var ms: Dictionary = g._find_salvo(int(str(mcid_k).trim_prefix("salvo-")))
				if not ms.is_empty() and not bool(ms.get("dead", false)):
					var rev_key: String = "ping_reveal_until_%s" % side
					ms[rev_key] = maxf(float(ms.get(rev_key, 0.0)), gt + p_hold_s)
					if side == "friendly" and not bool(ms.get("_det_f", false)):
						ms["_det_f"] = true
						g.contact_manager.update_contact("friendly", str(mcid_k), true, Vector2(ms["pos"]), Vector2(ms["vel"]), gt, 0.0, bool(ms.get("powered", true)))
						var mn: int = int(ms.get("n", 0))
						g._log("[color=cyan]%s's active ping revealed undetected Salvo #%d (%d missile%s)![/color]" % [str(p["emitter_name"]), int(ms["id"]), mn, "" if mn == 1 else "s"])
		if age >= echo_all + relay_d and returned.size() == reached.size() and returned_m.size() == reached_m.size():
			p["done"] = true
			if side == "hostile" and returned.is_empty() and p.has("reply_to"):
				g._ai_probe_toward(Vector2(p["reply_to"]))
			if side == "friendly":
				var m_cnt: int = returned_m.size()
				if returned.is_empty() and m_cnt == 0:
					g._log("%s's ping is back: no enemy ships or missiles within %d hexes." % [p["emitter_name"], int(LightSpeedType.PING_RADIUS_HEXES)])
				elif returned.is_empty():
					g._log("[color=cyan]%s's ping is back: %d enemy missile salvo%s illuminated for the next %d s.[/color]" % [p["emitter_name"], m_cnt, "" if m_cnt == 1 else "s", int(p_hold_s)])
				else:
					var m_note: String = " and %d missile salvo%s" % [m_cnt, "" if m_cnt == 1 else "s"] if m_cnt > 0 else ""
					g._log("[color=cyan]%s's ping is back: %d enemy ship%s%s found, tracked for the next %d s.[/color]" % [p["emitter_name"], returned.size(), "" if returned.size() == 1 else "s", m_note, int(p_hold_s)])
	for ans_item in answers:
		var answer: Array = ans_item
		var ans_ship: Dictionary = answer[0]
		(g.ai_ping_answers as Array).append([gt + float(g.AI_PING_ANSWER_DELAY), str(ans_ship["id"]), answer[1]])
	var keep_pings: Array = []
	for q_item in cur_pings:
		var q: Dictionary = q_item
		if not bool(q["done"]) or gt - float(q["t0"]) < echo_all + float(q.get("relay_delay", 0.0)) + 3.0:
			keep_pings.append(q)
	g.pings = keep_pings


func _ping_heard(p: Dictionary, listener: Dictionary, listener_side: String) -> void:
	var emitter: Dictionary = g._ship(str(p["emitter_id"]))
	var p_hold_s: float = float(g.PING_HOLD_S)
	var gt: float = float(g.game_time)
	if not emitter.is_empty() and bool(emitter["alive"]):
		var eid: String = str(emitter["id"])
		_record_sensor_hold(listener_side, eid, Vector2(listener["pos"]), gt + p_hold_s)
	var probe: Dictionary = g.sensor_assets_ops._probe_by_id(str(p.get("probe_id", "")))
	if not probe.is_empty():
		probe["revealed_until"] = maxf(float(probe.get("revealed_until", -1.0)), gt + p_hold_s)
	if bool(g._is_hostile(listener)):
		g._set_alert(listener, "action")
	if not bool(p["heard"]):
		p["heard"] = true
		if listener_side == "friendly":
			if g.tactical_audio != null:
				g.tactical_audio.play("sensor_ping", Vector2(listener["pos"]))
			g._log("[color=orange]Enemy ping from %s! It has reached %s, and its echoes will show the enemy where your ships are.[/color]" % [g._shown_name(g._ship(str(p["emitter_id"]))), listener["name"]])


func _ai_consider_ping() -> void:
	var plan: Dictionary = g.commander_plan
	if not bool(plan.get("blind", false)):
		g.ai_blind_cycles = 0
		return
	g.ai_blind_cycles = int(g.ai_blind_cycles) + 1
	var blind_c: int = int(g.ai_blind_cycles)
	var gt: float = float(g.game_time)
	var probe_after: int = int(g.AI_PROBE_AFTER_BLIND)
	for pr_item in (g.probes as Array):
		var pr: Dictionary = pr_item
		if str(pr["side"]) == "hostile" and str(pr.get("kind", "probe")) == "sat" and not bool(pr["pulse_queued"]) and float(pr["pulse_at"]) < 0.0 and gt >= float(pr.get("next_pulse_t", -1.0)) and blind_c >= probe_after:
			pr["pulse_queued"] = true
			g.ai_blind_cycles = 0
			return
	var out_probe: Dictionary = {}
	for pr_item2 in (g.probes as Array):
		var pr2: Dictionary = pr_item2
		if str(pr2["side"]) == "hostile" and str(pr2.get("kind", "probe")) != "sat" and not bool(pr2["pulse_used"]) and not bool(pr2["pulse_queued"]) and float(pr2["pulse_at"]) < 0.0:
			out_probe = pr2
	if not out_probe.is_empty():
		if gt - float(out_probe["t0"]) >= float(g.AI_PROBE_PULSE_AFTER_S):
			out_probe["pulse_queued"] = true
			g.ai_blind_cycles = 0
		return
	if blind_c >= probe_after:
		for s_item in (g.hostiles as Array):
			var s: Dictionary = s_item
			if bool(s["alive"]) and int(s.get("probes_left", 0)) > 0 and not bool(s.get("probe_queued", false)):
				var centre: Vector2 = Vector2.ZERO
				var count: int = 0
				for f_item in (g.friendlies as Array):
					var f: Dictionary = f_item
					if bool(f["alive"]):
						centre += Vector2(f["pos"])
						count += 1
				if count == 0:
					return
				centre /= float(count)
				s["probe_queued"] = true
				s["probe_aim"] = (centre - Vector2(s["pos"])).angle() + deg_to_rad(g.damage_rng.randf_range(-15.0, 15.0))
				return
	if blind_c < int(g.AI_PING_AFTER_BLIND):
		return
	for s_item2 in (g.hostiles as Array):
		var s2: Dictionary = s_item2
		if _can_ping(s2):
			s2["ping_queued"] = true
			g.ai_blind_cycles = 0
			return


func _prune_old_sightings() -> void:
	var cutoff: float = float(g.game_time) - float(g.SIGHTING_MAX_AGE_S)
	if cutoff <= 0.0:
		return
	var sight_dict: Dictionary = g.sightings
	for side in ["friendly", "hostile"]:
		var by_target: Dictionary = sight_dict[side]
		for target_id in by_target.keys():
			var per_target: Dictionary = by_target[target_id]
			for observer_id in per_target.keys():
				var spans: Array = per_target[observer_id]
				var w: int = 0
				for i in range(spans.size()):
					var sp: Array = spans[i]
					if float(sp[1]) >= cutoff:
						spans[w] = sp
						w += 1
				if w < spans.size():
					spans.resize(w)


func _los_blocked(obs_pos: Vector2, tgt_pos: Vector2) -> bool:
	if g.terrain_ops != null and bool(g.terrain_ops.is_los_blocked(obs_pos, tgt_pos)):
		return true
	if g.scenario_rt != null and bool(g.scenario_rt.is_terrain_los_blocked(obs_pos, tgt_pos)):
		return true
	return false


func _update_contacts(dt: float, side_filter: String = "both") -> void:
	var run_shared: bool = (side_filter == "both" or side_filter == "friendly")
	if run_shared:
		g.sighting_prune_accum = float(g.sighting_prune_accum) + dt
		if float(g.sighting_prune_accum) >= float(g.SIGHTING_PRUNE_INTERVAL):
			g.sighting_prune_accum = 0.0
			_prune_old_sightings()
	var gt: float = float(g.game_time)
	var has_scenario_rt: bool = (g.scenario_rt != null)
	var p_range: float = float(g.PASSIVE_SHIP_RANGE)
	var passive_hulk_r2: float = p_range * p_range
	var surprise_r: float = float(g.SURPRISE_RANGE)
	var sides_to_run: Array = ["friendly", "hostile"] if side_filter == "both" else [side_filter]
	var any_sighting_added: bool = false
	for side in sides_to_run:
		var side_list: Array = (g.friendlies as Array) if side == "friendly" else (g.hostiles as Array)
		var opp_list: Array = (g.hostiles as Array) if side == "friendly" else (g.friendlies as Array)
		var watchers: Array = g._living(side_list)
		var w_count: int = watchers.size()
		var t_count: int = opp_list.size()
		var w_id: PackedStringArray = PackedStringArray()
		var w_burn: PackedByteArray = PackedByteArray()
		w_id.resize(w_count)
		w_burn.resize(w_count)
		var adm_sen_side: float = 1.0
		if w_count > 0:
			var adm_d0: Dictionary = g.strategic_bridge_ops._active_admiral_for(watchers[0] as Dictionary)
			adm_sen_side = maxf(1.0, float(adm_d0.get("sensor_mult", 1.0)))
		_parallel_kernels.prepare_ship_detection(w_count, t_count, SCOUT_STEALTH_PENETRATION)
		for wi in range(w_count):
			var obs: Dictionary = watchers[wi] as Dictionary
			var obs_p: Vector2 = Vector2(obs["pos"])
			var obs_tech_sen: float = float((obs.get("strategic_tech", {}) as Dictionary).get("sensor_mult", 1.0))
			var ew_sen: float = MissileTypesType.EW_FOUL_SENSOR_MULT if bool(g._sensors_fouled(obs)) else 1.0
			var ew_mode_sen: float = DefenseResolverType.ew_sensor_mult(obs)
			var is_sc: bool = _is_scout_ship(obs)
			var is_bt: bool = DefenseResolverType.ew_mode(obs) == "burn_through"
			var sc_sen: float = SCOUT_SENSOR_MULT if is_sc else 1.0
			var lac_sen: float = float(g.LacOpsType.wing_sensor_mult(obs))
			var shock_sen: float = 0.45 if float(obs.get("translation_shock_until", -1.0)) > gt else 1.0
			_parallel_kernels.sd_w_pos[wi] = obs_p
			_parallel_kernels.sd_w_mult[wi] = obs_tech_sen * adm_sen_side * ew_sen * ew_mode_sen * sc_sen * lac_sen * shock_sen
			_parallel_kernels.sd_w_scout[wi] = 1 if is_sc else 0
			w_burn[wi] = 1 if is_bt else 0
			w_id[wi] = str(obs["id"])
		for ti in range(t_count):
			var t_sh: Dictionary = opp_list[ti] as Dictionary
			var t_alive: bool = bool(t_sh["alive"])
			_parallel_kernels.sd_t_alive[ti] = 1 if t_alive else 0
			_parallel_kernels.sd_t_pos[ti] = Vector2(t_sh["pos"])
			if t_alive:
				_parallel_kernels.sd_t_base_r[ti] = _detect_range(p_range, t_sh)
				_parallel_kernels.sd_t_stealth[ti] = 1 if (StealthType.active(t_sh) or SilentRunningType.is_silent(t_sh)) else 0
			else:
				_parallel_kernels.sd_t_base_r[ti] = 0.0
				_parallel_kernels.sd_t_stealth[ti] = 0
		if w_count > 0 and t_count > 0:
			_parallel_kernels.set_ship_detection_occluders(g.terrain_ops.get_occluders() if g.terrain_ops != null else [])
			_parallel_kernels.run_ship_detection(t_count)
		var side_grid: SpatialGrid = g.spatial_grid_friendly if side == "friendly" else g.spatial_grid_hostile
		var use_broadphase: bool = (side_grid != null and side_grid.size() > 12)
		var p_holds_side: Dictionary = (g.ping_holds as Dictionary)[side]
		var spotted_side: Dictionary = (g.spotted_ship_ids as Dictionary)[side]
		var known_enemies: Dictionary = g.known_enemy_ships
		var by_target_side: Dictionary = (g.sightings as Dictionary)[side] as Dictionary
		var s_join_s: float = float(g.SIGHT_JOIN_S)
		var s_keep_s: float = float(g.SIGHT_KEEP_S)
		var sight_ev_arr: Array = g.sighting_events as Array
		for ti in range(t_count):
			var target: Dictionary = opp_list[ti] as Dictionary
			var seen: bool = false
			var best_track_rate: float = 1.0
			var sight_id: String = str(target["id"])
			var tgt_pos: Vector2 = _parallel_kernels.sd_t_pos[ti]
			var tgt_alive: bool = bool(target["alive"])
			var is_hulk: bool = (not tgt_alive) and bool(g._is_hulk(target))
			if tgt_alive:
				var row_base: int = ti * w_count
				var base_pr: float = _parallel_kernels.sd_t_base_r[ti]
				var tgt_st: bool = int(_parallel_kernels.sd_t_stealth[ti]) != 0
				var per_t: Dictionary
				var has_per_t: bool = by_target_side.has(sight_id)
				if has_per_t:
					per_t = by_target_side[sight_id] as Dictionary
				for wi in range(w_count):
					if int(_parallel_kernels.sd_out_in_range[row_base + wi]) == 0:
						continue
					var obs_pos: Vector2 = _parallel_kernels.sd_w_pos[wi]
					if has_scenario_rt:
						var scen_m: float = float(g.scenario_rt.sensor_range_mult(obs_pos, tgt_pos))
						if scen_m < 0.999:
							var sp_m: float = SCOUT_STEALTH_PENETRATION if (tgt_st and int(_parallel_kernels.sd_w_scout[wi]) != 0) else 1.0
							var eff_p: float = base_pr * _parallel_kernels.sd_w_mult[wi] * scen_m * sp_m
							if obs_pos.distance_squared_to(tgt_pos) > eff_p * eff_p:
								continue
					if (not has_scenario_rt) or (not bool(g.scenario_rt.is_terrain_los_blocked(obs_pos, tgt_pos))):
						seen = true
						var is_sc_w: bool = int(_parallel_kernels.sd_w_scout[wi]) != 0
						var is_bt_w: bool = int(w_burn[wi]) != 0
						if is_sc_w or is_bt_w:
							var tr_m: float = (SCOUT_TRACK_RATE_MULT if is_sc_w else 1.0) * (BURN_THROUGH_TRACK_RATE_MULT if is_bt_w else 1.0)
							if tr_m > best_track_rate:
								best_track_rate = tr_m
						if not has_per_t:
							per_t = {}
							by_target_side[sight_id] = per_t
							has_per_t = true
						var obs_id_s: String = w_id[wi]
						if per_t.has(obs_id_s):
							var spans: Array = per_t[obs_id_s] as Array
							var sp_cnt: int = spans.size()
							if sp_cnt > 0:
								var last_sp: Array = spans[sp_cnt - 1] as Array
								if gt - float(last_sp[1]) <= s_join_s:
									last_sp[1] = gt
									if last_sp.size() >= 3:
										last_sp[2] = obs_pos
									continue
							spans.append([gt, gt, obs_pos])
							sight_ev_arr.append([side, sight_id, obs_id_s])
							while spans.size() > 1 and float((spans[0] as Array)[1]) < gt - s_keep_s:
								spans.pop_front()
						else:
							per_t[obs_id_s] = [[gt, gt, obs_pos]]
							sight_ev_arr.append([side, sight_id, obs_id_s])
						any_sighting_added = true
				if not seen and float(p_holds_side.get(sight_id, -1.0)) > gt:
					seen = true
			elif is_hulk:
				if use_broadphase:
					var cand_h: Array = side_grid.query_radius(tgt_pos, p_range)
					for ch_raw in cand_h:
						var ch: Dictionary = ch_raw as Dictionary
						var ch_p: Vector2 = Vector2(ch["pos"])
						if not _los_blocked(ch_p, tgt_pos):
							seen = true
							_note_sighting(side, sight_id, str(ch["id"]), ch_p, false)
							any_sighting_added = true
				else:
					for wi in range(w_count):
						var hp_w: Vector2 = _parallel_kernels.sd_w_pos[wi]
						if hp_w.distance_squared_to(tgt_pos) <= passive_hulk_r2 and not _los_blocked(hp_w, tgt_pos):
							seen = true
							_note_sighting(side, sight_id, w_id[wi], hp_w, false)
							any_sighting_added = true
			if not seen and (tgt_alive or is_hulk):
				var has_relayed_data: bool = (not (((g.sightings as Dictionary)[side] as Dictionary).get(sight_id, {}) as Dictionary).is_empty()) or (not (((g.sensor_holds as Dictionary)[side] as Dictionary).get(sight_id, []) as Array).is_empty()) or (float(p_holds_side.get(sight_id, -1.0)) > gt)
				if has_relayed_data:
					for watcher_item in watchers:
						var watcher: Dictionary = watcher_item
						if _ship_holds(watcher, target):
							seen = true
							break
			var tgt_powered: bool = tgt_alive and not bool(target.get("coast", false)) and not StealthType.is_dark(target)
			g.contact_manager.update_contact(side, sight_id, seen, tgt_pos, Vector2(target["vel"]), gt, dt, tgt_powered, best_track_rate)
			if seen and tgt_alive and not spotted_side.has(sight_id):
				spotted_side[sight_id] = true
				for watcher_item2 in watchers:
					var watcher2: Dictionary = watcher_item2
					if str(g._alert(watcher2)) == "ease":
						var s_dist: float = Vector2(watcher2["pos"]).distance_to(tgt_pos)
						if s_dist <= surprise_r:
							g._trigger_ship_surprise(watcher2, target, s_dist)
						else:
							g._set_alert(watcher2, "action", ": enemy contact %s spotted at %d hexes" % [g._shown_name(target), roundi(s_dist)])
			if side == "friendly" and seen:
				g._note_identification(sight_id)
				if tgt_alive and not known_enemies.has(sight_id):
					known_enemies[sight_id] = true
					if g.tactical_audio != null:
						g.tactical_audio.play("contact_alert", null, 0.95)
					g._trigger_auto_slow("new contact %s" % g._shown_name(target))
					g._push_tactical_alert("new_contact", "NEW CONTACT: %s" % g._shown_name(target), tgt_pos, sight_id)
					g._trigger_auto_pause("new_contact", "new contact: %s" % g._shown_name(target))
					var spotter: Dictionary = g._nearest_living_friendly(tgt_pos)
					if not spotter.is_empty():
						var dvec: Vector2 = tgt_pos - Vector2(spotter["pos"])
						g._chatter_emit("contact_new", spotter, {
							"range": dvec.length(),
							"bearing_deg": rad_to_deg(dvec.angle()),
							"target_name": g._shown_name(target),
						})
			if side == "hostile" and seen:
				g._note_enemy_identification(sight_id)
			if seen and side == "hostile":
				(g.ai_last_seen as Dictionary)[sight_id] = [tgt_pos, Vector2(target["vel"]), gt]
	if any_sighting_added:
		_sight_cache.clear()
	_spawn_contact_pulses()
	if not run_shared:
		return
	g.intel_pulse_accum = float(g.intel_pulse_accum) + dt
	var eff_intel_iv: float = maxf(float(g.INTEL_PULSE_SCAN_INTERVAL), 1.0) if (g.friendlies as Array).size() >= 16 else float(g.INTEL_PULSE_SCAN_INTERVAL)
	if float(g.intel_pulse_accum) >= eff_intel_iv:
		g.intel_pulse_accum = 0.0
		_step_continuous_intel_pulses()
	var friendly_eyes: Array = g._living(g.friendlies)
	var hostile_eyes: Array = g._living(g.hostiles)
	var active_salvo_ids: Dictionary = {}
	var s_range: float = float(g.SENSOR_RANGE)
	var bm_range: float = float(g.PASSIVE_BALLISTIC_MISSILE_RANGE)
	var auto_cm_r: float = float(g.AUTO_CM_RANGE)
	# Build 409 / Build 423: Reuse persistent observer position buffers for WorkerThreadPool salvo detection.
	_f_obs_buf.resize(friendly_eyes.size())
	for fi in range(friendly_eyes.size()):
		_f_obs_buf[fi] = Vector2((friendly_eyes[fi] as Dictionary)["pos"])
	_h_obs_buf.resize(hostile_eyes.size())
	for hi in range(hostile_eyes.size()):
		_h_obs_buf[hi] = Vector2((hostile_eyes[hi] as Dictionary)["pos"])
	var f_obs_pos: PackedVector2Array = _f_obs_buf
	var h_obs_pos: PackedVector2Array = _h_obs_buf
	_live_salvos.clear()
	var missiles_arr: Array = g.missiles as Array
	var m_total: int = missiles_arr.size()
	if _live_cids.size() < m_total:
		var cap_m: int = maxi(128, m_total * 2)
		_live_cids.resize(cap_m)
		_live_is_f.resize(cap_m)
		_live_pos.resize(cap_m)
		_live_r_sq.resize(cap_m)
	var live_n: int = 0
	for mi in range(m_total):
		var missile_p: Dictionary = missiles_arr[mi] as Dictionary
		if bool(missile_p["dead"]):
			continue
		var cid_p: String = "salvo-%d" % int(missile_p["id"])
		active_salvo_ids[cid_p] = true
		var watcher_f: bool = (str(missile_p.get("side", "")) == "hostile")
		var base_det: float = s_range if bool(missile_p.get("powered", true)) else bm_range
		var det_r: float = base_det * MissileTypesType.detect_mult(str(missile_p.get("missile_type", "standard")))
		_live_salvos.append(missile_p)
		_live_cids[live_n] = cid_p
		_live_is_f[live_n] = 1 if watcher_f else 0
		_live_pos[live_n] = Vector2(missile_p["pos"])
		_live_r_sq[live_n] = det_r * det_r
		live_n += 1
	if live_n > 0:
		_parallel_kernels.prepare_salvo_detection(f_obs_pos, h_obs_pos, live_n)
		for li in range(live_n):
			_parallel_kernels.set_salvo_detection_input(li, _live_pos[li], _live_r_sq[li], int(_live_is_f[li]) == 1)
		_parallel_kernels.run_salvo_detection(live_n)
	for li in range(live_n):
		var missile: Dictionary = _live_salvos[li] as Dictionary
		var cid: String = _live_cids[li]
		var is_f_sal: bool = (int(_live_is_f[li]) == 1)
		var side_m: String = "friendly" if is_f_sal else "hostile"
		var m_pos_v: Vector2 = _live_pos[li]
		var detected: bool = int(_parallel_kernels.d_out_detected[li]) != 0
		if not detected:
			var rev_k: String = "ping_reveal_until_friendly" if is_f_sal else "ping_reveal_until_hostile"
			if gt <= float(missile.get(rev_k, -1.0)):
				detected = true
		g.contact_manager.update_contact(side_m, cid, detected, m_pos_v, Vector2(missile["vel"]), gt, dt, bool(missile.get("powered", true)))
		if side_m == "friendly":
			missile["_det_f"] = detected
		else:
			missile["_det_f"] = false
		if side_m == "hostile" and detected and not missile.has("enemy_saw_at"):
			missile["enemy_saw_at"] = gt
			g._check_surprise(missile)
		if side_m == "friendly" and detected and not missile.has("detected_at"):
			missile["detected_at"] = gt
			g._check_surprise(missile)
			var m_tgt: Dictionary = missile.get("target", {})
			if not m_tgt.is_empty() and m_pos_v.distance_to(Vector2(m_tgt.get("pos", Vector2.ZERO))) <= auto_cm_r:
				g._trigger_auto_slow("incoming salvo #%d" % int(missile["id"]))
			var warn_ship: Dictionary = m_tgt if (not m_tgt.is_empty() and not bool(g._is_hostile(m_tgt)) and bool(m_tgt.get("alive", false))) else g._nearest_living_friendly(m_pos_v)
			if not warn_ship.is_empty():
				var wvec: Vector2 = m_pos_v - Vector2(warn_ship["pos"])
				g._chatter_emit("salvo_incoming", warn_ship, {"count": int(missile.get("n", 0)), "bearing_deg": rad_to_deg(wvec.angle())})
		if side_m == "friendly" and detected and not bool(missile.get("prompted", false)) and str(g.state) == "exec":
			missile["prompted"] = true
			if bool(g._needs_manual_prompt(missile)):
				g._prompt_incoming(missile, "detected")
			else:
				var log_tgt: Dictionary = missile.get("target", {})
				if not log_tgt.is_empty():
					g._log("[color=yellow]Salvo #%d (%d missiles) picked up, %d hexes from %s. Auto countermissiles will answer.[/color]" % [
						int(missile["id"]), int(missile["n"]), int(round(m_pos_v.distance_to(Vector2(log_tgt.get("pos", Vector2.ZERO))))), str(log_tgt.get("name", "target"))])
				else:
					g._log("[color=yellow]Salvo #%d (%d missiles) picked up. Auto countermissiles will answer.[/color]" % [
						int(missile["id"]), int(missile["n"])])
				g._trigger_auto_pause("incoming_salvo", "incoming salvo #%d (%d msl)" % [int(missile["id"]), int(missile["n"])])
	g.contact_manager.prune_salvos(active_salvo_ids)


# ---------- each ship's own sensor picture (Build 81, HOUSE; owner 2026-12-06) ----------

func _note_sighting(side: String, target_id: String, observer_id: String, obs_pos_override: Variant = null, clear_cache: bool = true) -> void:
	if clear_cache:
		_sight_cache.clear()
	var gt: float = float(g.game_time)
	var by_target: Dictionary = (g.sightings as Dictionary)[side]
	if not by_target.has(target_id):
		by_target[target_id] = {}
	var per_target: Dictionary = by_target[target_id]
	if not per_target.has(observer_id):
		per_target[observer_id] = []
	var spans: Array = per_target[observer_id]
	if not spans.is_empty():
		var last_span: Array = spans[spans.size() - 1]
		if gt - float(last_span[1]) <= float(g.SIGHT_JOIN_S):
			last_span[1] = gt
			if last_span.size() >= 3:
				if obs_pos_override is Vector2:
					last_span[2] = obs_pos_override as Vector2
				else:
					var obs_upd: Dictionary = g._ship(observer_id)
					if not obs_upd.is_empty():
						last_span[2] = Vector2(obs_upd["pos"])
			return
	var obs_pos: Vector2 = Vector2.ZERO
	if obs_pos_override is Vector2:
		obs_pos = obs_pos_override as Vector2
	else:
		var obs: Dictionary = g._ship(observer_id)
		obs_pos = Vector2(obs["pos"]) if not obs.is_empty() else Vector2.ZERO
	spans.append([gt, gt, obs_pos])
	(g.sighting_events as Array).append([side, target_id, observer_id])
	while spans.size() > 1 and float((spans[0] as Array)[1]) < gt - float(g.SIGHT_KEEP_S):
		spans.pop_front()


func _spawn_contact_pulses() -> void:
	var raw_events: Array = g.sighting_events
	if raw_events.is_empty():
		return
	var events: Array = raw_events
	g.sighting_events = []
	if bool(g.replay_mode):
		return
	var gt: float = float(g.game_time)
	var groups: Dictionary = {}
	for ev_item in events:
		var ev: Array = ev_item
		var key: String = "%s|%s" % [ev[0], ev[1]]
		if not groups.has(key):
			groups[key] = {"side": str(ev[0]), "target": str(ev[1]), "observers": []}
		(groups[key]["observers"] as Array).append(str(ev[2]))
	var pulse_until: Dictionary = g.contact_pulse_until
	var l_sigs: Array = g.light_signals
	var living_f: Array = g._living(g.friendlies as Array)
	var living_h: Array = g._living(g.hostiles as Array)
	for key in groups.keys():
		var grp: Dictionary = groups[key]
		var side: String = str(grp["side"])
		var target: Dictionary = g._ship(str(grp["target"]))
		if target.is_empty():
			continue
		var observers: Array = grp["observers"]
		var rx_list: Array = living_f if side == "friendly" else living_h
		for rx_item in rx_list:
			var receiver: Dictionary = rx_item
			var rid: String = str(receiver["id"])
			if rid in observers or _ship_holds(receiver, target):
				continue
			var pair: String = "%s|%s|%s" % [side, str(grp["target"]), rid]
			if gt < float(pulse_until.get(pair, -1.0)):
				continue
			var nearest: Dictionary = {}
			var nearest_d: float = INF
			for oid in observers:
				var o: Dictionary = g._ship(str(oid))
				if o.is_empty():
					continue
				var d: float = Vector2(o["pos"]).distance_to(Vector2(receiver["pos"]))
				if d < nearest_d:
					nearest_d = d
					nearest = o
			if nearest.is_empty():
				continue
			var lag: float = LightSpeedType.lag_seconds(nearest_d)
			pulse_until[pair] = gt + maxf(lag, CONTACT_PULSE_GAP_S)
			g.sensor_assets_ops._add_light_signal(Vector2(nearest["pos"]), rid, "", lag, CONTACT_PULSE_COL_FRIENDLY if side == "friendly" else CONTACT_PULSE_COL_HOSTILE, "")
			if not l_sigs.is_empty():
				var sig: Dictionary = l_sigs[l_sigs.size() - 1]
				sig["faint"] = true
				if side == "hostile":
					sig["src"] = str(nearest["id"])


func _sample_target_history(dt: float) -> void:
	g.target_hist_accum = float(g.target_hist_accum) + dt
	var t_hist: Dictionary = g.target_history
	var need_init: bool = t_hist.is_empty()
	if not need_init and float(g.target_hist_accum) < float(g.TARGET_HIST_STEP):
		return
	g.target_hist_accum = 0.0
	var gt: float = float(g.game_time)
	var cutoff: float = gt - (float(g.SIGHT_KEEP_S) + 10.0)
	for s_item in (g.fleet as Array):
		var s: Dictionary = s_item
		var tid: String = str(s["id"])
		if not t_hist.has(tid):
			t_hist[tid] = []
		var arr: Array = t_hist[tid]
		arr.append({"t": gt, "pos": Vector2(s["pos"]), "facing": float(s["facing"])})
		var trim_n: int = 0
		var max_trim: int = arr.size() - 2
		while trim_n < max_trim and float((arr[trim_n] as Dictionary)["t"]) < cutoff:
			trim_n += 1
		if trim_n >= 8 or (trim_n > 0 and trim_n == max_trim):
			t_hist[tid] = arr.slice(trim_n)


func _enemy_state_at(target: Dictionary, at_t: float) -> Dictionary:
	var gt: float = float(g.game_time)
	var tid: String = str(target.get("id", ""))
	var arr: Array = (g.target_history as Dictionary).get(tid, [])
	var n: int = arr.size()
	if n == 0 or at_t >= gt - 0.05:
		return {"pos": Vector2(target["pos"]), "facing": float(target["facing"])}
	if at_t <= float((arr[0] as Dictionary)["t"]):
		var first: Dictionary = arr[0] as Dictionary
		return {"pos": Vector2(first["pos"]), "facing": float(first["facing"])}
	var lo_i: int = 0
	var hi_i: int = n - 1
	if n > 12:
		while hi_i - lo_i > 1:
			var mid_i: int = (lo_i + hi_i) >> 1
			if float((arr[mid_i] as Dictionary)["t"]) <= at_t:
				lo_i = mid_i
			else:
				hi_i = mid_i
		var lo_b: Dictionary = arr[lo_i] as Dictionary
		var hi_b: Dictionary = arr[hi_i] as Dictionary
		var span_b: float = maxf(0.001, float(hi_b["t"]) - float(lo_b["t"]))
		var wb: float = clampf((at_t - float(lo_b["t"])) / span_b, 0.0, 1.0)
		return {
			"pos": Vector2(lo_b["pos"]).lerp(Vector2(hi_b["pos"]), wb),
			"facing": lerp_angle(float(lo_b["facing"]), float(hi_b["facing"]), wb),
		}
	for i in range(n - 1, 0, -1):
		var hi: Dictionary = arr[i] as Dictionary
		var lo: Dictionary = arr[i - 1] as Dictionary
		if at_t >= float(lo["t"]):
			var span_t: float = maxf(0.001, float(hi["t"]) - float(lo["t"]))
			var w: float = clampf((at_t - float(lo["t"])) / span_t, 0.0, 1.0)
			return {
				"pos": Vector2(lo["pos"]).lerp(Vector2(hi["pos"]), w),
				"facing": lerp_angle(float(lo["facing"]), float(hi["facing"]), w),
			}
	return {"pos": Vector2(target["pos"]), "facing": float(target["facing"])}


func _record_sensor_hold(side: String, target_id: String, origin_pos: Vector2, expire_t: float) -> void:
	_sight_cache.clear()
	var gt: float = float(g.game_time)
	var p_holds: Dictionary = (g.ping_holds as Dictionary)[side]
	p_holds[target_id] = maxf(float(p_holds.get(target_id, -1.0)), expire_t)
	var s_holds: Dictionary = (g.sensor_holds as Dictionary)[side]
	if not s_holds.has(target_id):
		s_holds[target_id] = []
	var list: Array = s_holds[target_id]
	if not list.is_empty():
		var last_h: Dictionary = list[list.size() - 1]
		if Vector2(last_h["origin"]).distance_to(origin_pos) <= 10.0 and gt - float(last_h["t1"]) <= 2.0:
			last_h["t1"] = maxf(float(last_h["t1"]), expire_t)
			last_h["origin"] = origin_pos
			return
	list.append({"origin": origin_pos, "t0": gt, "t1": expire_t})
	var drop_before: float = gt - (float(g.SIGHT_KEEP_S) + 10.0)
	while list.size() > 1 and float((list[0] as Dictionary)["t1"]) < drop_before:
		list.pop_front()


func _step_continuous_intel_pulses() -> void:
	if bool(g.replay_mode) or str(g.state) != "exec":
		return
	var live_f: Array = g._living(g.friendlies)
	if live_f.size() < 2:
		return
	var gt: float = float(g.game_time)
	var relay_until: Dictionary = g.intel_relay_until
	# Build ready receivers first; bail in O(1) when all ships are still on pulse cooldown.
	var ready_receivers: Array = []
	var seen_fids: Dictionary = {}
	var forms: Dictionary = g.formations
	for fr_item in live_f:
		var fr: Dictionary = fr_item as Dictionary
		var rx: Dictionary = fr
		var fid: int = int(fr.get("formation_id", 0))
		if fid > 0 and forms.has(fid):
			if seen_fids.has(fid):
				continue
			seen_fids[fid] = true
			var guide: Dictionary = g._formation_guide(fr)
			if not guide.is_empty():
				rx = guide
		var rx_id_c: String = str(rx["id"])
		if gt >= float(relay_until.get(rx_id_c, -1.0)):
			ready_receivers.append(rx)
	if ready_receivers.is_empty():
		return
	var join_s: float = float(g.SIGHT_JOIN_S)
	var spotters_by_enemy: Dictionary = {}
	var enemy_by_id: Dictionary = {}
	var by_target: Dictionary = (g.sightings as Dictionary)["friendly"] as Dictionary
	for e_item in (g.hostiles as Array):
		var e: Dictionary = e_item as Dictionary
		if not bool(e["alive"]) and not bool(g._is_hulk(e)):
			continue
		var eid: String = str(e["id"])
		if not by_target.has(eid):
			continue
		var per_t: Dictionary = by_target[eid] as Dictionary
		var active_obs: Array = []
		for oid in per_t.keys():
			var spans: Array = per_t[oid] as Array
			if not spans.is_empty() and gt - float((spans[spans.size() - 1] as Array)[1]) <= join_s:
				var obs_ship: Dictionary = g._ship(str(oid))
				if not obs_ship.is_empty() and bool(obs_ship["alive"]):
					active_obs.append(obs_ship)
					if active_obs.size() >= 4:
						break
		if not active_obs.is_empty():
			spotters_by_enemy[eid] = active_obs
			enemy_by_id[eid] = e
	if spotters_by_enemy.is_empty():
		return
	var min_dist: float = float(g.INTEL_RELAY_MIN_DIST)
	var pulse_int: float = float(g.INTEL_PULSE_INTERVAL_S)
	var l_sigs: Array = g.light_signals
	for rx_item in ready_receivers:
		var rx: Dictionary = rx_item as Dictionary
		var rx_id: String = str(rx["id"])
		var rx_pos: Vector2 = Vector2(rx["pos"])
		var best_src: Dictionary = {}
		var best_d2: float = INF
		var any_unseen: bool = false
		var any_new_intel: bool = false
		for eid in spotters_by_enemy.keys():
			var per_t_e: Dictionary = by_target[eid] as Dictionary
			if per_t_e.has(rx_id):
				var rx_spans: Array = per_t_e[rx_id] as Array
				if not rx_spans.is_empty() and gt - float((rx_spans[rx_spans.size() - 1] as Array)[1]) <= join_s:
					continue
			any_unseen = true
			if not any_new_intel and not _ship_holds(rx, enemy_by_id[eid] as Dictionary):
				any_new_intel = true
			for obs_item in (spotters_by_enemy[eid] as Array):
				var obs_s: Dictionary = obs_item as Dictionary
				var d2: float = Vector2(obs_s["pos"]).distance_squared_to(rx_pos)
				if d2 < best_d2:
					best_d2 = d2
					best_src = obs_s
		if not any_unseen or best_src.is_empty() or best_d2 < min_dist * min_dist:
			continue
		var lag: float = LightSpeedType.lag_seconds(sqrt(best_d2))
		relay_until[rx_id] = gt + pulse_int
		var lbl: String = "INTEL" if any_new_intel else ""
		g.sensor_assets_ops._add_light_signal(Vector2(best_src["pos"]), rx_id, "", lag, CONTACT_PULSE_COL_FRIENDLY, lbl)
		if not l_sigs.is_empty():
			var sig: Dictionary = l_sigs[l_sigs.size() - 1] as Dictionary
			sig["faint"] = not any_new_intel


func _ship_sighting_info(ship: Dictionary, target: Dictionary) -> Dictionary:
	if ship.is_empty() or target.is_empty() or _is_blind_point(target):
		return {"held": false, "lag": INF, "pos": Vector2.ZERO, "facing": 0.0, "direct": false}
	var gt: float = float(g.game_time)
	if not is_equal_approx(gt, _sight_cache_t):
		_sight_cache_t = gt
		_sight_cache.clear()
	var eps: float = float(g.QUEUE_EPSILON)
	var join_s: float = float(g.SIGHT_JOIN_S)
	var side: String = "hostile" if bool(g._is_hostile(ship)) else "friendly"
	var target_id: String = str(target.get("id", ""))
	var own_id: String = str(ship["id"])
	var cache_key: String = "%s|%s|%s" % [side, own_id, target_id]
	if _sight_cache.has(cache_key):
		return _sight_cache[cache_key] as Dictionary
	var here: Vector2 = Vector2(ship["pos"])
	var best_lag: float = INF
	var is_direct: bool = false
	var per_target: Dictionary = ((g.sightings as Dictionary)[side] as Dictionary).get(target_id, {})
	if per_target.has(own_id):
		var own_spans: Array = per_target[own_id]
		for oi in range(own_spans.size() - 1, -1, -1):
			var ospan: Array = own_spans[oi]
			if gt >= float(ospan[0]) - eps and gt <= float(ospan[1]) + join_s:
				var res_dir: Dictionary = {"held": true, "lag": 0.0, "pos": Vector2(target["pos"]), "facing": float(target["facing"]), "direct": true}
				_sight_cache[cache_key] = res_dir
				return res_dir
	for observer_id in per_target.keys():
		if str(observer_id) == own_id:
			continue
		var fallback_pos: Vector2 = here
		var observer: Dictionary = g._ship(str(observer_id))
		if not observer.is_empty():
			fallback_pos = Vector2(observer["pos"])
		var obs_spans: Array = per_target[observer_id] as Array
		for si in range(obs_spans.size() - 1, -1, -1):
			var span: Array = obs_spans[si]
			var tx_pos: Vector2 = fallback_pos if span.size() < 3 else Vector2(span[2])
			var lag: float = LightSpeedType.lag_seconds(here.distance_to(tx_pos))
			if lag >= best_lag:
				continue
			var news_from: float = gt - lag
			if news_from >= float(span[0]) - eps and news_from <= float(span[1]) + join_s:
				best_lag = lag
				is_direct = false
				break
	var s_list: Array = ((g.sensor_holds as Dictionary)[side] as Dictionary).get(target_id, [])
	var max_sensor_t1: float = -1.0
	for hi in range(s_list.size() - 1, -1, -1):
		var hold: Dictionary = s_list[hi]
		max_sensor_t1 = maxf(max_sensor_t1, float(hold["t1"]))
		var h_lag: float = LightSpeedType.lag_seconds(here.distance_to(Vector2(hold["origin"])))
		var h_news: float = gt - h_lag
		if h_news >= float(hold["t0"]) - eps and h_news <= float(hold["t1"]):
			if h_lag < best_lag:
				best_lag = h_lag
				is_direct = h_lag < 0.5
	var raw_ping_t1: float = float(((g.ping_holds as Dictionary)[side] as Dictionary).get(target_id, -1.0))
	if raw_ping_t1 > gt and raw_ping_t1 > max_sensor_t1 + 0.05:
		best_lag = 0.0
		is_direct = true
	if best_lag == INF:
		var res_miss: Dictionary = {"held": false, "lag": INF, "pos": Vector2(target["pos"]), "facing": float(target["facing"]), "direct": false}
		_sight_cache[cache_key] = res_miss
		return res_miss
	var reported: Dictionary = _enemy_state_at(target, gt - best_lag)
	var res_hit: Dictionary = {"held": true, "lag": best_lag, "pos": reported["pos"], "facing": reported["facing"], "direct": is_direct}
	_sight_cache[cache_key] = res_hit
	return res_hit


func _ship_holds(ship: Dictionary, target: Dictionary) -> bool:
	if ship.is_empty() or target.is_empty() or _is_blind_point(target):
		return false
	var gt: float = float(g.game_time)
	var eps: float = float(g.QUEUE_EPSILON)
	var join_s: float = float(g.SIGHT_JOIN_S)
	var side: String = "hostile" if bool(g._is_hostile(ship)) else "friendly"
	var target_id: String = str(target.get("id", ""))
	var own_id: String = str(ship["id"])
	if is_equal_approx(gt, _sight_cache_t):
		var ck: String = "%s|%s|%s" % [side, own_id, target_id]
		if _sight_cache.has(ck):
			return bool((_sight_cache[ck] as Dictionary)["held"])
	var by_t: Dictionary = (g.sightings as Dictionary)[side] as Dictionary
	var here: Vector2 = Vector2(ship["pos"])
	if by_t.has(target_id):
		var per_target: Dictionary = by_t[target_id] as Dictionary
		if per_target.has(own_id):
			var own_spans: Array = per_target[own_id] as Array
			for oi in range(own_spans.size() - 1, -1, -1):
				var ospan: Array = own_spans[oi] as Array
				if gt >= float(ospan[0]) - eps and gt <= float(ospan[1]) + join_s:
					return true
		for observer_id in per_target.keys():
			if str(observer_id) == own_id:
				continue
			var fallback_pos: Vector2 = here
			var observer: Dictionary = g._ship(str(observer_id))
			if not observer.is_empty():
				fallback_pos = Vector2(observer["pos"])
			var obs_spans: Array = per_target[observer_id] as Array
			for si in range(obs_spans.size() - 1, -1, -1):
				var span: Array = obs_spans[si] as Array
				var tx_pos: Vector2 = fallback_pos if span.size() < 3 else Vector2(span[2])
				var lag: float = LightSpeedType.lag_seconds(here.distance_to(tx_pos))
				var news_from: float = gt - lag
				if news_from >= float(span[0]) - eps and news_from <= float(span[1]) + join_s:
					return true
	var p_holds_s: Dictionary = (g.ping_holds as Dictionary)[side] as Dictionary
	if float(p_holds_s.get(target_id, -1.0)) > gt:
		return true
	var s_holds_s: Dictionary = (g.sensor_holds as Dictionary)[side] as Dictionary
	if s_holds_s.has(target_id):
		var s_list: Array = s_holds_s[target_id] as Array
		for hi in range(s_list.size() - 1, -1, -1):
			var hold: Dictionary = s_list[hi] as Dictionary
			var h_lag: float = LightSpeedType.lag_seconds(here.distance_to(Vector2(hold["origin"])))
			var h_news: float = gt - h_lag
			if h_news >= float(hold["t0"]) - eps and h_news <= float(hold["t1"]):
				return true
	return false


func _viewer_sighting_info(e: Dictionary) -> Dictionary:
	if not bool(g._is_hostile(e)):
		return {"held": true, "lag": 0.0, "pos": Vector2(e["pos"]), "facing": float(e["facing"]), "direct": true}
	if (e.has("boarding") and str((e["boarding"] as Dictionary).get("side", "")) == "friendly") or (bool(e.get("captured", false)) and str(e.get("captured_by", "")) == "friendly"):
		return {"held": true, "lag": 0.0, "pos": Vector2(e["pos"]), "facing": float(e["facing"]), "direct": true}
	var target_id: String = str(e.get("id", ""))
	var per_target: Dictionary = ((g.sightings as Dictionary)["friendly"] as Dictionary).get(target_id, {})
	var s_list: Array = ((g.sensor_holds as Dictionary)["friendly"] as Dictionary).get(target_id, [])
	var gt: float = float(g.game_time)
	var raw_ping_t1: float = float(((g.ping_holds as Dictionary)["friendly"] as Dictionary).get(target_id, -1.0))
	if per_target.is_empty() and s_list.is_empty() and raw_ping_t1 <= gt:
		return {"held": false, "lag": INF, "pos": Vector2(e["pos"]), "facing": float(e["facing"]), "direct": false}
	var p_ships: Array = g._posture_ships() as Array
	# Fast direct-hold pass avoids relayed light-lag computation when any selected viewer sees the target directly.
	var eps: float = float(g.QUEUE_EPSILON)
	var join_s: float = float(g.SIGHT_JOIN_S)
	if not per_target.is_empty():
		for v_fast in p_ships:
			var vf: Dictionary = v_fast
			if vf.is_empty():
				continue
			var vfid: String = str(vf.get("id", ""))
			if per_target.has(vfid):
				var ospans: Array = per_target[vfid] as Array
				for oi in range(ospans.size() - 1, -1, -1):
					var ospan: Array = ospans[oi]
					if gt >= float(ospan[0]) - eps and gt <= float(ospan[1]) + join_s:
						return {"held": true, "lag": 0.0, "pos": Vector2(e["pos"]), "facing": float(e["facing"]), "direct": true}
	var best: Dictionary = {"held": false, "lag": INF, "pos": Vector2(e["pos"]), "facing": float(e["facing"]), "direct": false}
	for v_item in p_ships:
		var viewer: Dictionary = v_item
		if viewer.is_empty():
			continue
		var info: Dictionary = _ship_sighting_info(viewer, e)
		if bool(info["held"]) and float(info["lag"]) < float(best["lag"]):
			best = info
			if float(best["lag"]) <= 0.0:
				break
	return best


func _displayed_ship_pos(s: Dictionary) -> Vector2:
	if not bool(g._is_hostile(s)):
		return Vector2(s["pos"])
	var info: Dictionary = _viewer_sighting_info(s)
	if bool(info["held"]) and float(info["lag"]) >= 1.0:
		return Vector2(info["pos"])
	return Vector2(s["pos"])


func _viewer_holds(e: Dictionary) -> bool:
	return bool(_viewer_sighting_info(e)["held"])


func _nearest_held(s: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = INF
	for e_item in (g._enemies_of(s) as Array):
		var e: Dictionary = e_item
		if not bool(e["alive"]) or not _ship_holds(s, e):
			continue
		var d: float = Vector2(s["pos"]).distance_to(Vector2(e["pos"]))
		if d < best_d:
			best_d = d
			best = e
	return best


func _held_any(s: Dictionary) -> bool:
	return not _nearest_held(s).is_empty()


func _blind_point(pos: Vector2) -> Dictionary:
	var aid: int = int(g.next_aim_point_id)
	var point: Dictionary = {"id": "aim-%d" % aid, "name": "the aim point", "pos": pos, "vel": Vector2.ZERO,
		"alive": true, "blind_point": true, "side": "none", "data": {}}
	g.next_aim_point_id = aid + 1
	return point


func _is_blind_point(t: Dictionary) -> bool:
	return bool(t.get("blind_point", false))


func _blind_seek(m: Dictionary) -> Dictionary:
	if bool(m.get("lost", false)) or bool(m.get("drive_exhausted", false)):
		return {}
	var shooter: Dictionary = m["shooter"]
	var best: Dictionary = {}
	var best_d: float = float(g.BLIND_SEEKER_RANGE)
	for e_item in (g._enemies_of(shooter) as Array):
		var e: Dictionary = e_item
		if not bool(e["alive"]):
			continue
		var d: float = Vector2(m["pos"]).distance_to(Vector2(e["pos"]))
		if d <= best_d:
			best_d = d
			best = e
	if best.is_empty():
		return {}
	m["target"] = best
	m["mql"] = int(m["mql"]) + int(g.BLIND_ACQUIRE_MQL)
	m["blind_acquired"] = true
	m.erase("blind_loiter_until")
	var lit: String = ""
	if not bool(m.get("powered", true)):
		m["powered"] = true
		m["activation_time"] = float(g.game_time)
		lit = " and lights its drive"
	g._record_event("missile_blind_acquire", {"salvo_id": int(m["id"]), "target_id": str(best["id"]), "distance": best_d})
	if not bool(g._is_hostile_salvo(m)):
		g._log("[color=#ffb070]Blind salvo #%d (%d missiles): its seekers find %s, %d hexes away%s (MQL %d, +%d for finding it alone).[/color]" % [int(m["id"]), int(m["n"]), g._shown_name(best), int(round(best_d)), lit, int(m["mql"]), int(g.BLIND_ACQUIRE_MQL)])
	return best


func _blind_loiter(m: Dictionary) -> void:
	var gt: float = float(g.game_time)
	var loiter_s: float = float(g.BLIND_LOITER_S)
	m["powered"] = false
	m["vel"] = Vector2(m.get("drift_velocity", Vector2.ZERO))
	m["blind_loiter_until"] = gt + loiter_s
	m["activation_time"] = gt + loiter_s + 1.0
	if not bool(g._is_hostile_salvo(m)):
		g._log("[color=gray]Blind salvo #%d reaches its aim point with nothing in sight; it cuts its drive and waits %d s, seekers on.[/color]" % [int(m["id"]), int(loiter_s)])


func _blind_lost(m: Dictionary) -> void:
	m["lost"] = true
	m["lost_at"] = float(g.game_time)
	if bool(m.get("powered", true)):
		m["powered"] = false
		m["drive_exhausted"] = true
		m["powered_seconds_remaining"] = 0.0
	g._record_event("missile_lost", {"salvo_id": int(m["id"]), "old_target_id": ""})
	if not bool(g._is_hostile_salvo(m)):
		g._log("[color=gray]Blind salvo #%d reaches its aim point and its seekers find nothing; it cuts its drive and drifts on.[/color]" % int(m["id"]))
