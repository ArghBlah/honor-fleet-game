# Build 198: Core missile, salvo, EW burst, ECM, and point defense simulation loops
# extracted from scripts/playtest.gd via host-reference pattern.
extends RefCounted

const DamageResolverType = preload("res://scripts/damage_resolver.gd")
const MissileControllerType = preload("res://scripts/combat/missile_controller.gd")
const DefenseResolverType = preload("res://scripts/combat/defense_resolver.gd")
const OfficerTraitsType = preload("res://scripts/combat/officer_traits.gd")
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")
const QShipOpsType = preload("res://scripts/combat/qship_ops.gd")
const FireControlLinksType = preload("res://scripts/combat/fire_control_links.gd")
const BoardingType = preload("res://scripts/combat/boarding.gd")
const StealthType = preload("res://scripts/combat/stealth.gd")
const SpatialGridType = preload("res://scripts/combat/spatial_grid.gd")
const ParallelSimKernelsType = preload("res://scripts/combat/parallel_sim_kernels.gd")

var g: Control
var _parallel_kernels: ParallelSimKernelsType = ParallelSimKernelsType.new()
var _tick_retarget_active: bool = false
var _tick_retarget_logs: Dictionary = {}
var _tick_lost_logs: Dictionary = {}
var _tick_enemies_by_side: Dictionary = {}

func _init(host: Control) -> void:
	g = host


# Build 75 / Build 301: missile drive trails with timestamped gradual fade-out.
# Powered salvos keep up to MISSILE_TRAIL_MAX positions; coasting/lost salvos and lingering
# fading_missile_trails only drop oldest segments once their full trail_life has elapsed so
# older parts dissolve smoothly to zero opacity instead of popping off.
func _sample_missile_trails(dt: float) -> void:
	g.missile_trail_timer += dt
	if g.missile_trail_timer < g.MISSILE_TRAIL_STEP:
		return
	g.missile_trail_timer = 0.0
	var now_t: float = float(g.game_time)
	var trail_life: float = maxf(0.4, float(g.MISSILE_TRAIL_MAX) * float(g.MISSILE_TRAIL_STEP))
	var store = g.sim_store
	if store != null:
		for m in g.missiles:
			if bool(m["dead"]):
				continue
			var slot: int = int(m.get("_tr_slot", -1))
			var driving: bool = bool(m.get("powered", true)) and not bool(m.get("drive_exhausted", false)) and not bool(m.get("lost", false))
			if driving:
				if slot < 0:
					slot = store.alloc_ordnance_trail()
					m["_tr_slot"] = slot
				store.push_ord_trail(slot, Vector2(m["pos"]), now_t)
				store.prune_ord_trail(slot, now_t, trail_life)
			elif slot >= 0:
				var rem_c: int = store.prune_ord_trail(slot, now_t, trail_life)
				if rem_c <= 0:
					store.free_ordnance_trail(slot)
					m["_tr_slot"] = -1
		var fading_s: Array = g.fading_missile_trails
		if not fading_s.is_empty():
			var w_f: int = 0
			for fi in range(fading_s.size()):
				var fd_s: Dictionary = fading_s[fi] as Dictionary
				var fs_slot: int = int(fd_s.get("_tr_slot", -1))
				if fs_slot >= 0:
					var fs_life: float = 2.4 if bool(fd_s.get("is_cm", false)) else trail_life
					if store.prune_ord_trail(fs_slot, now_t, fs_life) >= 2:
						fading_s[w_f] = fd_s
						w_f += 1
					else:
						store.free_ordnance_trail(fs_slot)
				else:
					var f_pts_fb: Array = fd_s.get("trail", []) as Array
					var f_ts_fb: Array = fd_s.get("trail_times", []) as Array
					var f_drop_fb: int = 0
					while f_drop_fb < f_ts_fb.size() and (now_t - float(f_ts_fb[f_drop_fb])) >= trail_life:
						f_drop_fb += 1
					if f_drop_fb > 0:
						f_pts_fb = f_pts_fb.slice(f_drop_fb)
						f_ts_fb = f_ts_fb.slice(f_drop_fb)
					if f_pts_fb.size() >= 2:
						fd_s["trail"] = f_pts_fb
						fd_s["trail_times"] = f_ts_fb
						fading_s[w_f] = fd_s
						w_f += 1
			fading_s.resize(w_f)
		return
	for m in g.missiles:
		if bool(m["dead"]):
			continue
		var history: Array = m.get("trail", [])
		var times: Array = m.get("trail_times", [])
		while times.size() < history.size():
			var back_i: int = history.size() - times.size()
			times.insert(0, now_t - float(back_i) * float(g.MISSILE_TRAIL_STEP))
		if times.size() > history.size():
			times.resize(history.size())
		var driving: bool = bool(m.get("powered", true)) and not bool(m.get("drive_exhausted", false)) and not bool(m.get("lost", false))
		if driving:
			history.append(Vector2(m["pos"]))
			times.append(now_t)
			var max_tr: int = int(g.MISSILE_TRAIL_MAX)
			if history.size() > max_tr:
				var drop_n: int = history.size() - max_tr
				history = history.slice(drop_n)
				times = times.slice(drop_n)
		else:
			var drop_off: int = 0
			var t_sz: int = times.size()
			while drop_off < t_sz and (now_t - float(times[drop_off])) >= trail_life:
				drop_off += 1
			if drop_off > 0:
				history = history.slice(drop_off)
				times = times.slice(drop_off)
		m["trail"] = history
		m["trail_times"] = times
	var fading: Array = g.fading_missile_trails
	if not fading.is_empty():
		var keep_f: Array = []
		for f_item in fading:
			var fd: Dictionary = f_item
			var f_pts: Array = fd.get("trail", [])
			var f_ts: Array = fd.get("trail_times", [])
			var f_drop: int = 0
			var f_sz: int = f_ts.size()
			while f_drop < f_sz and (now_t - float(f_ts[f_drop])) >= trail_life:
				f_drop += 1
			if f_drop > 0:
				f_pts = f_pts.slice(f_drop)
				f_ts = f_ts.slice(f_drop)
			if f_pts.size() >= 2:
				fd["trail"] = f_pts
				fd["trail_times"] = f_ts
				keep_f.append(fd)
		g.fading_missile_trails = keep_f


func _archive_fading_trail(m: Dictionary) -> void:
	if bool(m.get("probe", false)):
		return
	var store = g.sim_store
	var slot: int = int(m.get("_tr_slot", -1))
	if store != null and slot >= 0:
		var hostile_s: bool = bool(g._is_hostile_salvo(m))
		if hostile_s and not bool(g._detected(m)):
			store.free_ordnance_trail(slot)
			m["_tr_slot"] = -1
			return
		var now_t_s: float = float(g.game_time)
		store.push_ord_trail(slot, Vector2(m["pos"]), now_t_s)
		if store.ord_trail_count[slot] < 2:
			store.free_ordnance_trail(slot)
			m["_tr_slot"] = -1
			return
		var fading_s: Array = g.fading_missile_trails
		if fading_s.size() >= 96:
			var old_f: Dictionary = fading_s.pop_front() as Dictionary
			var old_slot: int = int(old_f.get("_tr_slot", -1))
			if old_slot >= 0:
				store.free_ordnance_trail(old_slot)
		fading_s.append({
			"id": int(m.get("id", 0)),
			"hostile": hostile_s,
			"powered": bool(m.get("powered", true)),
			"_tr_slot": slot,
		})
		m["_tr_slot"] = -1
		return
	var hist: Array = m.get("trail", [])
	if hist.is_empty():
		return
	var hostile_m: bool = bool(g._is_hostile_salvo(m))
	if hostile_m and not bool(g._detected(m)):
		return
	var now_t: float = float(g.game_time)
	var raw_ts: Array = m.get("trail_times", [])
	var pts_copy: Array = hist.duplicate()
	var ts_copy: Array = raw_ts.duplicate()
	while ts_copy.size() < pts_copy.size():
		var back_i: int = pts_copy.size() - ts_copy.size()
		ts_copy.insert(0, now_t - float(back_i) * float(g.MISSILE_TRAIL_STEP))
	if ts_copy.size() > pts_copy.size():
		ts_copy.resize(pts_copy.size())
	var end_p: Vector2 = Vector2(m["pos"])
	if Vector2(pts_copy[pts_copy.size() - 1]).distance_squared_to(end_p) > 0.01:
		pts_copy.append(end_p)
		ts_copy.append(now_t)
	if pts_copy.size() < 2:
		return
	var fading: Array = g.fading_missile_trails
	if fading.size() >= 96:
		var old_f2: Dictionary = fading.pop_front() as Dictionary
		if store != null:
			var os2: int = int(old_f2.get("_tr_slot", -1))
			if os2 >= 0:
				store.free_ordnance_trail(os2)
	fading.append({
		"id": int(m.get("id", 0)),
		"hostile": hostile_m,
		"powered": bool(m.get("powered", true)),
		"trail": pts_copy,
		"trail_times": ts_copy,
	})


# Build 93: step linked sub-salvos toward their shared rendezvous point; once all surviving siblings
# arrive (or LINK_RV_TIMEOUT elapses after the first arrival), merge them into ONE combined salvo (C3.17).
func _step_linked_rendezvous(dt: float) -> void:
	if g.link_groups.is_empty():
		return
	var by_link: Dictionary = {}
	for m in g.missiles:
		if bool(m["dead"]):
			continue
		var lid: int = int(m.get("link_id", 0))
		if lid > 0 and not bool(m.get("link_merged", false)):
			if not by_link.has(lid):
				by_link[lid] = []
			(by_link[lid] as Array).append(m)
	for lid in g.link_groups.keys():
		var grp: Dictionary = g.link_groups[lid]
		if bool(grp.get("merged", false)):
			continue
		var members: Array = by_link.get(lid, [])
		if members.is_empty():
			continue
		var rv: Vector2 = grp["rv"]
		var waiting_count: int = 0
		var earliest_act: float = INF
		var earliest_launch: float = INF
		for m in members:
			var m_act: float = float(m.get("activation_time", 0.0))
			if m_act > 0.0:
				earliest_act = minf(earliest_act, m_act)
			earliest_launch = minf(earliest_launch, float(m.get("launch_time", g.game_time)))
			if bool(m.get("rv_waiting", false)):
				# Hold near RV on drift velocity without burning powered endurance.
				m["pos"] = Vector2(m["pos"]) + Vector2(m["vel"]) * dt
				waiting_count += 1
				continue
			var to_rv: Vector2 = rv - Vector2(m["pos"])
			var d_rv: float = to_rv.length()
			if d_rv <= g.LINK_RV_RADIUS:
				m["rv_waiting"] = true
				m["powered"] = false
				m["vel"] = Vector2(m.get("drift_velocity", Vector2.ZERO))
				if float(grp.get("arrived_at", -1.0)) < 0.0:
					grp["arrived_at"] = g.game_time
				waiting_count += 1
			else:
				var spd: float = g.BALLISTIC_LAUNCH_SPEED if bool(grp.get("ballistic", false)) else g.MISSILE_SPEED
				var step_vel: Vector2 = Vector2(m.get("drift_velocity", Vector2.ZERO)) + to_rv.normalized() * spd
				m["vel"] = step_vel
				m["pos"] = Vector2(m["pos"]) + step_vel * dt
				if not bool(grp.get("ballistic", false)):
					m["powered_seconds_remaining"] = maxf(0.0, float(m.get("powered_seconds_remaining", 0.0)) - dt)
		var expected: int = int(grp.get("expected", members.size()))
		var arrived_at: float = float(grp.get("arrived_at", -1.0))
		var timed_out: bool = arrived_at >= 0.0 and (g.game_time - arrived_at >= g.LINK_RV_TIMEOUT)
		# Build 408: prevent ballistic or stalled linked sub-salvos from remaining unmerged/unpowered past activation_time.
		var activation_due: bool = bool(grp.get("ballistic", false)) and is_finite(earliest_act) and g.game_time >= earliest_act
		var launch_timed_out: bool = is_finite(earliest_launch) and (g.game_time - earliest_launch >= float(g.LINK_RV_TIMEOUT) + 4.0)
		var pending_queued: int = 0
		if str(grp.get("side", "friendly")) == "hostile":
			for h_ship in g.hostiles:
				if not bool(h_ship["alive"]):
					continue
				for h_ord in h_ship.get("ai_fire_plan", []):
					if not bool(h_ord.get("fired", false)) and int(h_ord.get("link_id", 0)) == int(lid):
						pending_queued += 1
		else:
			for q in g.queue:
				if int(q.get("link_id", 0)) == int(lid):
					pending_queued += 1
		var ready_to_merge: bool = (waiting_count >= expected and expected > 0) or (waiting_count >= members.size() and pending_queued == 0) or (timed_out and waiting_count > 0) or activation_due or launch_timed_out
		if not ready_to_merge:
			continue
		grp["merged"] = true
		# Merge all surviving members into the largest/lead salvo.
		members.sort_custom(func(a, b) -> bool: return int(a["n"]) > int(b["n"]))
		var master: Dictionary = members[0]
		var total_n: int = 0
		var total_init: int = 0
		var total_cm_k: int = 0
		var total_scr_pd: int = 0
		var mql_weighted: float = 0.0
		var size_weighted: float = 0.0
		var min_endur: float = float(master.get("powered_seconds_remaining", 30.0))
		var avg_pos: Vector2 = Vector2.ZERO
		var ship_names: PackedStringArray = PackedStringArray()
		for idx in range(members.size()):
			var sub: Dictionary = members[idx]
			var sn: int = int(sub["n"])
			total_n += sn
			total_init += int(sub.get("n_initial", sn))
			total_cm_k += int(sub.get("cm_kills", 0))
			total_scr_pd += int(sub.get("screen_pd_kills", 0))
			mql_weighted += float(int(sub["mql"])) * float(sn)
			size_weighted += float(int(sub["size"])) * float(sn)
			min_endur = minf(min_endur, float(sub.get("powered_seconds_remaining", min_endur)))
			avg_pos += Vector2(sub["pos"]) * float(sn)
			var oname: String = str(sub.get("owner", ""))
			if oname != "" and not ship_names.has(oname):
				ship_names.append(oname)
			if idx > 0:
				sub["dead"] = true
				sub["link_merged"] = true
		if total_n > 0:
			master["pos"] = avg_pos / float(total_n)
			master["n"] = total_n
			master["n_initial"] = total_init
			master["cm_kills"] = total_cm_k
			master["screen_pd_kills"] = total_scr_pd
			master["mql"] = maxi(1, roundi(mql_weighted / float(total_n)))
			master["size"] = maxi(1, roundi(size_weighted / float(total_n)))
			master["powered_seconds_remaining"] = min_endur
		var all_standing_down: bool = not members.is_empty()
		var min_sd_t: float = INF
		var min_sd_from: String = ""
		for sd_sub in members:
			if not (sd_sub as Dictionary).has("stand_down_t"):
				all_standing_down = false
				break
			var sdt: float = float((sd_sub as Dictionary)["stand_down_t"])
			if sdt < min_sd_t:
				min_sd_t = sdt
				min_sd_from = str((sd_sub as Dictionary).get("stand_down_from", "surrendering ship"))
		if all_standing_down and is_finite(min_sd_t):
			master["stand_down_t"] = min_sd_t
			master["stand_down_from"] = min_sd_from
		master["link_merged"] = true
		master["rv_waiting"] = false
		master["linked"] = members.size() > 1
		if ship_names.size() > 1:
			master["owner"] = "%s (+%d linked)" % [ship_names[0], ship_names.size() - 1]
		var tgt: Dictionary = master["target"]
		var rv_delta: Vector2 = Vector2(tgt["pos"]) - Vector2(master["pos"])
		var dir_to_tgt: Vector2 = rv_delta.normalized() if rv_delta.length_squared() > 1e-6 else (Vector2(master.get("vel", Vector2.RIGHT)).normalized() if Vector2(master.get("vel", Vector2.RIGHT)).length_squared() > 1e-6 else Vector2.RIGHT)
		if bool(grp.get("ballistic", false)) and g.game_time < float(master.get("activation_time", 0.0)):
			master["powered"] = false
			master["vel"] = Vector2(master.get("drift_velocity", Vector2.ZERO)) + dir_to_tgt * g.BALLISTIC_LAUNCH_SPEED
		else:
			master["powered"] = true
			master["vel"] = Vector2(master.get("drift_velocity", Vector2.ZERO)) + dir_to_tgt * g.MISSILE_SPEED
		var is_hostile_link: bool = g._is_hostile_salvo(master)
		g._record_event("salvo_linked", {"salvo_id": int(master["id"]), "count": int(master["n"]), "ships": ship_names.size(), "target_id": str(tgt.get("id", "")), "side": "hostile" if is_hostile_link else "friendly"})
		if not is_hostile_link:
			g._log("[color=#80f0ff]Linked salvo #%d formed at rendezvous: %d missiles from %d ship%s (%s) heading for %s (MQL %d).[/color]" % [
				int(master["id"]), int(master["n"]), ship_names.size(), "" if ship_names.size() == 1 else "s", ", ".join(ship_names), g._shown_name(tgt), int(master["mql"])])
		elif g._detected(master):
			g._log("[color=#ff9070]Enemy linked salvo #%d merges at rendezvous: %d missiles from %d ships bearing down on %s![/color]" % [
				int(master["id"]), int(master["n"]), ship_names.size(), g._shown_name(tgt)])


func _step_missiles(dt: float) -> void:
	_step_linked_rendezvous(dt)
	_tick_retarget_active = true
	_tick_retarget_logs.clear()
	_tick_lost_logs.clear()
	_tick_enemies_by_side.clear()
	var keep: Array = []
	var step_salvos: Array = []
	var step_targets: Array = []
	var step_prev_pos := PackedVector2Array()
	for m in g.missiles:
		if bool(m["dead"]):
			_archive_fading_trail(m)
			continue
		if m.has("stand_down_t") and g.game_time >= float(m["stand_down_t"]):
			m["dead"] = true
			var m_cnt: int = int(m.get("n", 0))
			var sd_from: String = str(m.get("stand_down_from", "surrendering ship"))
			g.flash.append({"pos": Vector2(m["pos"]), "text": "DISARMED", "age": 0.0})
			if g.tactical_audio != null:
				g.tactical_audio.play("missile_disarm", Vector2(m["pos"]), 0.90)
			g._record_event("missile_deactivated", {"salvo_id": int(m["id"]), "count": m_cnt, "source": sd_from, "side": str(m.get("side", ""))})
			g._log("[color=#80f5d8]Salvo #%d (%d missile%s) receives %s's stand-down signal and deactivates safely.[/color]" % [int(m["id"]), m_cnt, "" if m_cnt == 1 else "s", sd_from])
			_archive_fading_trail(m)
			continue
		# Sub-salvos still flying to / waiting at a linked-salvo rendezvous are stepped by _step_linked_rendezvous.
		if int(m.get("link_id", 0)) > 0 and not bool(m.get("link_merged", false)):
			keep.append(m)
			continue
		var prev_pos: Vector2 = Vector2(m["pos"])
		var target: Dictionary = m["target"]
		# Build 81/82: a blind salvo flies to its aim point with its own seekers looking for a ship the
		# whole way (passively while it coasts). At the point it cuts its drive and waits, still looking,
		# for BLIND_LOITER_S; if it finds a ship it lights its drive and homes. Otherwise it is lost.
		if g._is_blind_point(target):
			var found: Dictionary = g._blind_seek(m)
			if not found.is_empty():
				target = found
			elif not bool(m.get("lost", false)):
				var at_point: bool = Vector2(m["pos"]).distance_to(Vector2(target["pos"])) <= g.BLIND_ARRIVE
				if bool(m.get("drive_exhausted", false)) or (m.has("blind_loiter_until") and g.game_time >= float(m["blind_loiter_until"])):
					g._blind_lost(m)
				elif at_point and bool(m.get("powered", true)) and not m.has("blind_loiter_until"):
					g._blind_loiter(m)
			if bool(m.get("lost", false)):
				if _drift_lost_salvo(m, dt):
					var stray: Dictionary = g._ballistic_hit_ship(m, prev_pos, Vector2(m["pos"]))
					if not stray.is_empty():
						m["target"] = stray
						g._log("[color=yellow]Ballistic salvo #%d crosses %s's path and impacts![/color]" % [int(m["id"]), g._shown_name(stray)])
						_resolve_salvo(m)
						continue
					keep.append(m)
				continue
		# Build 84: the turn-away order from a boarding craft has reached this salvo: it leaves the ship
		# whose Marines are aboard and finds another target (_retarget_salvo skips that ship), or drifts.
		if m.has("turn_away_t") and g.game_time >= float(m["turn_away_t"]) and not bool(m.get("lost", false)) \
				and g._boarders_aboard(target, "hostile" if g._is_hostile_salvo(m) else "friendly"):
			m.erase("turn_away_t")
			g._record_event("salvo_turned_away", {"salvo_id": int(m["id"]), "ship_id": str(target.get("id", ""))})
			target = _retarget_salvo(m)
			if bool(m.get("lost", false)):
				if _drift_lost_salvo(m, dt):
					var stray2: Dictionary = g._ballistic_hit_ship(m, prev_pos, Vector2(m["pos"]))
					if not stray2.is_empty():
						m["target"] = stray2
						g._log("[color=yellow]Ballistic salvo #%d crosses %s's path and impacts![/color]" % [int(m["id"]), g._shown_name(stray2)])
						_resolve_salvo(m)
						continue
					keep.append(m)
				continue
		# Build 393: Spy takeover IFF redirect signal — incoming enemy missiles divert away from the ship under mutiny.
		if m.has("spy_redirect_t") and g.game_time >= float(m["spy_redirect_t"]) and not bool(m.get("lost", false)) \
				and bool(target.get("spy_missile_redirect", false)):
			m.erase("spy_redirect_t")
			g._record_event("salvo_spy_redirected", {"salvo_id": int(m["id"]), "ship_id": str(target.get("id", ""))})
			target = _retarget_salvo(m)
			if bool(m.get("lost", false)):
				if _drift_lost_salvo(m, dt):
					var stray_r: Dictionary = g._ballistic_hit_ship(m, prev_pos, Vector2(m["pos"]))
					if not stray_r.is_empty():
						m["target"] = stray_r
						g._log("[color=yellow]Redirected ballistic salvo #%d crosses %s's path and impacts![/color]" % [int(m["id"]), g._shown_name(stray_r)])
						_resolve_salvo(m)
						continue
					keep.append(m)
				continue
		# Build 131 / Build 367: Universal Surrender Beacon — ONLY a struck ship whose light-speed
		# surrender beacon (recall_t) hasn't reached the salvo yet keeps missiles homing on it.
		# Destroyed hulks (hulked/going_critical/destroyed) immediately drop lock and trigger retargeting.
		var homing_on_hulk: bool = not target.is_empty() and bool(target.get("struck", false)) and g._is_hulk(target) and m.has("recall_t") and g.game_time < float(m["recall_t"])
		var target_dead_now: bool = target.is_empty() or not bool(target.get("alive", false)) or bool(target.get("destroyed", false)) or bool(target.get("hulked", false)) or bool(target.get("going_critical", false))
		if target_dead_now and not homing_on_hulk:
			var from_beacon: bool = bool(m.get("surrender_beacon", false))
			if from_beacon:
				m.erase("surrender_beacon")
				m.erase("recall_t")
			# Build 66 / 131: the target is gone. Find another in reach, self-destruct (beacon), or drift ballistically.
			if not bool(m.get("lost", false)):
				target = _retarget_salvo(m)
			if from_beacon and (target.is_empty() or bool(m.get("lost", false))):
				m["dead"] = true
				g.flash.append({"pos": Vector2(m["pos"]), "text": "SELF-DESTRUCT", "age": 0.0})
				g._record_event("missile_self_destruct", {"salvo_id": int(m["id"]), "reason": "surrender_beacon_no_target"})
				g._log("[color=#fff38c]Salvo #%d receives the universal surrender beacon with no remaining hostile targets and self-destructs safely.[/color]" % int(m["id"]))
				_archive_fading_trail(m)
				continue
			if bool(m.get("lost", false)):
				if _drift_lost_salvo(m, dt):
					var stray3: Dictionary = g._ballistic_hit_ship(m, prev_pos, Vector2(m["pos"]))
					if not stray3.is_empty():
						m["target"] = stray3
						g._log("[color=yellow]Ballistic salvo #%d crosses %s's path and impacts![/color]" % [int(m["id"]), g._shown_name(stray3)])
						_resolve_salvo(m)
						continue
					keep.append(m)
				continue
		step_salvos.append(m)
		step_targets.append(target)
		step_prev_pos.append(prev_pos)
	# Build 409: Run salvo kinematics in parallel across WorkerThreadPool when 16+ salvos are active,
	# eliminating per-salvo Dictionary allocations and distributing homing math across CPU cores.
	var n_step: int = step_salvos.size()
	if n_step > 0:
		_parallel_kernels.prepare_salvos(n_step, float(g.game_time), dt, float(g.MISSILE_SPEED))
		for si in range(n_step):
			var sm: Dictionary = step_salvos[si]
			var st: Dictionary = step_targets[si]
			_parallel_kernels.set_salvo_input(
				si, Vector2(sm["pos"]), Vector2(sm.get("vel", Vector2.ZERO)),
				Vector2(sm.get("drift_velocity", Vector2.ZERO)), Vector2(st["pos"]), Vector2(st.get("vel", Vector2.ZERO)),
				float(sm.get("activation_time", g.game_time)), float(sm.get("powered_seconds_remaining", 0.0)),
				bool(sm.get("powered", true)), bool(sm.get("drive_exhausted", false)))
		_parallel_kernels.run_salvos(n_step)
	var has_terrain_occ: bool = (g.terrain_ops != null and not g.terrain_ops.get_occluders().is_empty())
	for si in range(n_step):
		var m: Dictionary = step_salvos[si]
		var target: Dictionary = step_targets[si]
		var prev_pos: Vector2 = step_prev_pos[si]
		var out_f: int = int(_parallel_kernels.s_out_flags[si])
		var step_dist: float = float(_parallel_kernels.s_out_dist[si])
		m["pos"] = _parallel_kernels.s_out_pos[si]
		m["vel"] = _parallel_kernels.s_out_vel[si]
		m["powered_seconds_remaining"] = float(_parallel_kernels.s_out_pwr_rem[si])
		m["powered"] = (out_f & 1) != 0
		m["drive_exhausted"] = (out_f & 2) != 0
		var activated_now: bool = (out_f & 4) != 0
		var exhausted_now: bool = (out_f & 8) != 0
		var impact_now: bool = (out_f & 16) != 0
		# Build 411 (Packet 12): Moon gravity-assist slingshots for missiles (powered AND ballistic)
		# plus hard-cover rock scraping / impact when salvos cross solid moons or asteroids.
		if has_terrain_occ and not impact_now and not bool(m.get("probe", false)):
			var m_pos_t: Vector2 = Vector2(m["pos"])
			var m_vel_t: Vector2 = Vector2(m["vel"])
			var gw: Dictionary = g.terrain_ops.gravity_well_at(m_pos_t)
			if bool(gw.get("active", false)):
				var m_boost: float = float(gw.get("missile_boost", 0.30))
				var m_spd_t: float = m_vel_t.length()
				if m_spd_t > 0.05:
					var tang_ccw: Vector2 = Vector2(gw["tang_ccw"])
					var tang_cw: Vector2 = Vector2(gw["tang_cw"])
					var tang_pick: Vector2 = tang_ccw if tang_ccw.dot(m_vel_t) >= tang_cw.dot(m_vel_t) else tang_cw
					var sling_dir: Vector2 = (m_vel_t.normalized() * 0.72 + tang_pick * 0.28).normalized()
					m["pos"] = m_pos_t + sling_dir * (m_spd_t * m_boost * dt)
					if bool(m.get("powered", true)):
						# Free gravity-assist delta-v: zero net drive endurance burn while inside moon well
						m["powered_seconds_remaining"] = float(m["powered_seconds_remaining"]) + dt
					else:
						# Ballistic stealth slingshot: curve & kick drift velocity around the moon limb
						var new_drift: Vector2 = (m_vel_t + tang_pick * (m_spd_t * m_boost * dt * 1.45)).limit_length(float(g.MISSILE_SPEED) * 1.25)
						m["vel"] = new_drift
						m["drift_velocity"] = new_drift
					if not bool(m.get("grav_slingshot_logged", false)):
						m["grav_slingshot_logged"] = true
						g.flash.append({"pos": Vector2(m["pos"]), "text": "SLINGSHOT", "age": 0.0})
						if not g._is_hostile_salvo(m) or g._detected(m):
							g._log("[color=#66f0ff]Salvo #%d executes a moon gravity-assist slingshot (+%d%% speed, free burn)![/color]" % [int(m["id"]), roundi(m_boost * 100.0)])
			var occ_chk: Dictionary = g.terrain_ops.missile_occluder_check(prev_pos, Vector2(m["pos"]), Vector2(target["pos"]), Vector2(m["vel"]))
			if bool(occ_chk.get("hit", false)):
				var hit_p: Vector2 = Vector2(occ_chk["pos"])
				var cur_n: int = int(m.get("n", 0))
				var lost_n: int = cur_n if bool(occ_chk.get("deep_hit", false)) else maxi(1, int(ceil(float(cur_n) * 0.45)))
				m["n"] = maxi(0, cur_n - lost_n)
				g.flash.append({"pos": hit_p, "text": "ROCK IMPACT -%d" % lost_n, "age": 0.0})
				if g.vector_vfx != null:
					g.vector_vfx.add_warp_impulse(hit_p, 8.0, 12.0, Color(1.0, 0.72, 0.36))
				if not g._is_hostile_salvo(m) or g._detected(m):
					g._log("[color=orange]Salvo #%d scrapes hard cover — %d missile%s smashed into rock![/color]" % [int(m["id"]), lost_n, "" if lost_n == 1 else "s"])
				if int(m["n"]) <= 0:
					m["dead"] = true
					_archive_fading_trail(m)
					continue
				# Push surviving warheads outside the rock limb
				var occ_c: Vector2 = Vector2(occ_chk["occ_pos"])
				var occ_r: float = float(occ_chk["occ_rad"])
				var push_dir: Vector2 = (hit_p - occ_c).normalized() if hit_p.distance_squared_to(occ_c) > 0.01 else Vector2.RIGHT
				m["pos"] = occ_c + push_dir * (occ_r + 1.2)
			elif bool(occ_chk.get("skirt", false)) and bool(m.get("powered", true)):
				var s_dir: Vector2 = Vector2(occ_chk["steer_dir"])
				var spd_sk: float = maxf(float(g.MISSILE_SPEED) * 0.85, Vector2(m["vel"]).length())
				var bent_vel: Vector2 = (Vector2(m["vel"]).normalized() * 0.45 + s_dir * 0.55).normalized() * spd_sk
				m["vel"] = bent_vel
				m["pos"] = prev_pos + bent_vel * dt
				m["powered_seconds_remaining"] = maxf(0.0, float(m["powered_seconds_remaining"]) - dt * 0.65)
				if not bool(m.get("rock_scraped", false)):
					m["rock_scraped"] = true
					m["mql"] = int(m["mql"]) + 2
					if not g._is_hostile_salvo(m) or g._detected(m):
						g._log("[color=yellow]Salvo #%d burns wide to skirt rock cover (+2 MQL, extra endurance drain).[/color]" % int(m["id"]))
		if activated_now:
			if bool(m.get("retarget_mql", false)):
				# An off-bore salvo lying in wait sets up its attack now, preserving launch-time type/scenario/retarget MQL mods.
				var src: Dictionary = m["shooter"]
				var r_now: int = int(round(Vector2(m["pos"]).distance_to(Vector2(target["pos"]))))
				var src_alive: bool = not src.is_empty() and bool(src.get("alive", false))
				var base_mql: int = _launch_mql(src, r_now) if src_alive else int(m.get("mql", 6))
				var intel_b: int = int(src.get("intel", m.get("shooter_intel", 0))) if src_alive else int(m.get("shooter_intel", 0))
				var extra_mql: int = int(m.get("launch_extra_mql", MissileTypesType.mql_mod(str(m.get("missile_type", "standard"))))) + int(m.get("retargeted", 0))
				m["mql"] = maxi(1, base_mql + extra_mql - intel_b)
				m["launch_r"] = r_now
			g._record_event("missile_activation", {"salvo_id": int(m["id"]), "target_id": str(target["id"]), "scheduled_time": float(m["activation_time"]), "actual_time": g.game_time})
			g._log("Salvo #%d activates at mission %.2f s (scheduled %.2f) and acquires %s." % [int(m["id"]), g.game_time, float(m["activation_time"]), g._shown_name(target)])
		if exhausted_now:
			m["exhausted_at"] = g.game_time
			g._record_event("missile_drive_exhausted", {"salvo_id": int(m["id"]), "target_id": str(target["id"]), "distance": step_dist})
			g._log("[color=orange]Salvo #%d exhausts powered endurance %.1f units from %s and continues ballistically on its course.[/color]" % [int(m["id"]), step_dist, g._shown_name(target)])
		# Build 99 (Option B): EW / Jammer salvos detonate their EM interference warhead 14 hexes from target.
		if str(m.get("missile_type", "standard")) == "ew" and bool(m.get("powered", true)) and not g._is_blind_point(target) and step_dist <= MissileTypesType.EW_BURST_RANGE:
			_archive_fading_trail(m)
			_detonate_ew_salvo(m)
			continue
		# Build 296: crisp submarine/CIC warning chime once per detected hostile salvo closing inside 28 hexes of a friendly ship.
		if not bool(m.get("danger_alerted", false)) and g._is_hostile_salvo(m) and not g._is_blind_point(target) and not g._is_hostile(target) and bool(target.get("alive", false)) and step_dist <= 28.0 and g._detected(m):
			m["danger_alerted"] = true
			if g.tactical_audio != null:
				g.tactical_audio.play("incoming_alarm", Vector2(m["pos"]), 0.95)
		if impact_now and g._is_blind_point(target):
			# A coasting blind salvo drifted through its aim point: there is nothing there to hit.
			g._blind_lost(m)
			keep.append(m)
			continue
		if impact_now:
			_archive_fading_trail(m)
			_resolve_salvo(m)
			continue
		# Build 93 / Build 408: exhausted ballistic missiles can still strike a ship in their path, but
		# are pruned once they leave the map, pass beyond a 6s post-burnout drift cap, or diverge past 10 hexes.
		if bool(m.get("drive_exhausted", false)):
			var hit_any: Dictionary = g._ballistic_hit_ship(m, prev_pos, Vector2(m["pos"]))
			if not hit_any.is_empty():
				m["target"] = hit_any
				if str(hit_any["id"]) != str(target.get("id", "")):
					g._log("[color=yellow]Exhausted ballistic salvo #%d strikes %s along its course![/color]" % [int(m["id"]), g._shown_name(hit_any)])
				_resolve_salvo(m)
				continue
			if not m.has("exhausted_at"):
				m["exhausted_at"] = g.game_time
			var ex_age: float = float(g.game_time) - float(m.get("exhausted_at", g.game_time))
			var m_pos_ex: Vector2 = Vector2(m["pos"])
			var m_vel_ex: Vector2 = Vector2(m.get("vel", Vector2.ZERO))
			var diverging: bool = false
			if not target.is_empty() and bool(target.get("alive", false)):
				var to_t_ex: Vector2 = Vector2(target["pos"]) - m_pos_ex
				diverging = to_t_ex.length_squared() > 100.0 and m_vel_ex.dot(to_t_ex) <= 0.0
			if g.withdraw_ops.edge_margin(m_pos_ex) < 0.0 or ex_age >= 6.0 or (diverging and ex_age >= 1.5):
				_archive_fading_trail(m)
				continue
		# Build 91: unthreatened allied ships fire point defense at enemy salvos passing within reach.
		if not bool(m.get("probe", false)) and not bool(m.get("lost", false)) and not g._is_blind_point(target):
			_screen_passing_salvo(m)
			if bool(m["dead"]):
				_archive_fading_trail(m)
				continue
		keep.append(m)
	_flush_tick_retarget_logs()
	_tick_retarget_active = false
	_tick_enemies_by_side.clear()
	g.missiles = keep
	g.salvo_index.clear()
	for km in keep:
		g.salvo_index[int(km["id"])] = km


func _salvos_at(target_id: String, side: String) -> Array:
	var out: Array = []
	for m in g.missiles:
		if bool(m["dead"]) or bool(m.get("lost", false)) or bool(m.get("probe", false)):
			continue
		if ("hostile" if g._is_hostile_salvo(m) else "friendly") != side:
			continue
		if str((m["target"] as Dictionary).get("id", "")) == target_id and not m.has("recall_t"):
			out.append(m)
	return out


# Build 79: the MQL penalty for turning on a new target this far away.
func _retarget_penalty(distance: float) -> int:
	return g.RETARGET_MQL_PENALTY + int(floor(distance / g.RETARGET_MQL_PER_HEXES))


# A salvo's target has died or struck. It turns on the nearest enemy of its launching side that its
# remaining drive can reach. A salvo whose drive is spent, or that finds nothing in reach, cuts its
# drive and drifts on along its course ("lost"). Returns the new target, or {} when lost.
func _retarget_salvo(m: Dictionary) -> Dictionary:
	var old: Dictionary = m["target"]
	var shooter: Dictionary = m["shooter"]
	var exhausted: bool = bool(m.get("drive_exhausted", false))
	var available: float = 0.0
	if not exhausted:
		available = float(m.get("powered_seconds_remaining", 0.0)) if bool(m.get("powered", true)) else float(m.get("powered_seconds_max", 0.0))
	var best: Dictionary = {}
	var best_d: float = INF
	var best_total_t: float = INF
	var best_turn_t: float = 0.0
	var cur_vel: Vector2 = Vector2(m.get("vel", Vector2.ZERO))
	var drift_v: Vector2 = Vector2(m.get("drift_velocity", Vector2.ZERO))
	var m_pos: Vector2 = Vector2(m["pos"])
	if available > 0.0:
		var s_side: String = "hostile" if g._is_hostile_salvo(m) else "friendly"
		var candidates: Array = []
		if _tick_retarget_active and _tick_enemies_by_side.has(s_side):
			candidates = _tick_enemies_by_side[s_side] as Array
		else:
			for e_raw in g._enemies_of(shooter):
				var ed: Dictionary = e_raw
				if bool(ed["alive"]) and not bool(ed.get("destroyed", false)) and not bool(ed.get("hulked", false)) and not bool(ed.get("going_critical", false)):
					candidates.append(ed)
			if _tick_retarget_active:
				_tick_enemies_by_side[s_side] = candidates
		var m_powered_rt: bool = bool(m.get("powered", true))
		for e_item in candidates:
			var e: Dictionary = e_item
			var e_pos: Vector2 = Vector2(e["pos"])
			var d: float = m_pos.distance_to(e_pos)
			var turn_t: float = MissileControllerType.retarget_turn_time(cur_vel, m_pos, e_pos, g.MISSILE_SPEED, drift_v) if m_powered_rt else 0.0
			var total_t: float = turn_t + MissileControllerType.estimated_powered_time(d, g.MISSILE_SPEED)
			if total_t <= available and total_t < best_total_t:
				best_total_t = total_t
				best_turn_t = turn_t
				best_d = d
				best = e
	if not best.is_empty():
		var penalty: int = _retarget_penalty(best_d)
		m["target"] = best
		m["mql"] = int(m["mql"]) + penalty
		m["retargeted"] = int(m.get("retargeted", 0)) + 1
		g._record_event("missile_retarget", {"salvo_id": int(m["id"]), "old_target_id": str(old.get("id", "")), "target_id": str(best["id"]), "distance": best_d, "turn_time": best_turn_t})
		var arc_txt: String = ", ~%.1f s turn arc" % best_turn_t if best_turn_t >= 0.8 else ""
		var is_h_rt: bool = g._is_hostile_salvo(m)
		if _tick_retarget_active:
			var rk: String = "%s|%s|%s" % ["h" if is_h_rt else "f", str(old.get("id", "")), str(best.get("id", ""))]
			if not _tick_retarget_logs.has(rk):
				_tick_retarget_logs[rk] = {
					"count": 0, "missiles": 0, "hostile": is_h_rt,
					"old_name": g._shown_name(old), "new_name": g._shown_name(best),
					"sample_id": int(m["id"]), "sample_d": best_d,
					"sample_mql": int(m["mql"]), "sample_pen": penalty, "sample_arc": arc_txt,
				}
			var rb: Dictionary = _tick_retarget_logs[rk]
			rb["count"] = int(rb["count"]) + 1
			rb["missiles"] = int(rb["missiles"]) + int(m["n"])
		else:
			if is_h_rt:
				g._log("[color=yellow]Enemy salvo #%d (%d missiles) loses %s and swings onto %s, %d hexes away%s (MQL %d).[/color]" % [int(m["id"]), int(m["n"]), g._shown_name(old), g._shown_name(best), int(round(best_d)), arc_txt, int(m["mql"])])
			else:
				g._log("Salvo #%d (%d missiles) loses %s and swings onto %s, %d hexes away%s (MQL %d, +%d for the new target)." % [int(m["id"]), int(m["n"]), g._shown_name(old), g._shown_name(best), int(round(best_d)), arc_txt, int(m["mql"]), penalty])
		return best
	m["lost"] = true
	m["lost_at"] = g.game_time
	if bool(m.get("powered", true)):
		m["powered"] = false
		m["drive_exhausted"] = true
		m["exhausted_at"] = g.game_time
		m["powered_seconds_remaining"] = 0.0
	g._record_event("missile_lost", {"salvo_id": int(m["id"]), "old_target_id": str(old.get("id", ""))})
	if not g._is_hostile_salvo(m):
		if _tick_retarget_active:
			var lk: String = str(old.get("id", ""))
			if not _tick_lost_logs.has(lk):
				_tick_lost_logs[lk] = {"count": 0, "missiles": 0, "old_name": g._shown_name(old), "sample_id": int(m["id"])}
			var lb: Dictionary = _tick_lost_logs[lk]
			lb["count"] = int(lb["count"]) + 1
			lb["missiles"] = int(lb["missiles"]) + int(m["n"])
		else:
			g._log("[color=gray]Salvo #%d loses %s with nothing else in reach; it cuts its drive and drifts on ballistically.[/color]" % [int(m["id"]), g._shown_name(old)])
	return {}


func _flush_tick_retarget_logs() -> void:
	for rk in _tick_retarget_logs.keys():
		var rb: Dictionary = _tick_retarget_logs[rk]
		var cnt: int = int(rb["count"])
		var msls: int = int(rb["missiles"])
		if cnt == 1:
			if bool(rb["hostile"]):
				g._log("[color=yellow]Enemy salvo #%d (%d missiles) loses %s and swings onto %s, %d hexes away%s (MQL %d).[/color]" % [int(rb["sample_id"]), msls, str(rb["old_name"]), str(rb["new_name"]), int(round(float(rb["sample_d"]))), str(rb["sample_arc"]), int(rb["sample_mql"])])
			else:
				g._log("Salvo #%d (%d missiles) loses %s and swings onto %s, %d hexes away%s (MQL %d, +%d for the new target)." % [int(rb["sample_id"]), msls, str(rb["old_name"]), str(rb["new_name"]), int(round(float(rb["sample_d"]))), str(rb["sample_arc"]), int(rb["sample_mql"]), int(rb["sample_pen"])])
		else:
			if bool(rb["hostile"]):
				g._log("[color=yellow]%d enemy salvos (%d missiles) lose %s and swing onto %s (~%d hexes away).[/color]" % [cnt, msls, str(rb["old_name"]), str(rb["new_name"]), int(round(float(rb["sample_d"])))])
			else:
				g._log("%d salvos (%d missiles) lose %s and swing onto %s (~%d hexes away)." % [cnt, msls, str(rb["old_name"]), str(rb["new_name"]), int(round(float(rb["sample_d"])))])
	_tick_retarget_logs.clear()
	for lk in _tick_lost_logs.keys():
		var lb: Dictionary = _tick_lost_logs[lk]
		var cnt_l: int = int(lb["count"])
		if cnt_l == 1:
			g._log("[color=gray]Salvo #%d loses %s with nothing else in reach; it cuts its drive and drifts on ballistically.[/color]" % [int(lb["sample_id"]), str(lb["old_name"])])
		else:
			g._log("[color=gray]%d salvos (%d missiles) lose %s with nothing else in reach and drift off ballistically.[/color]" % [cnt_l, int(lb["missiles"]), str(lb["old_name"])])
	_tick_lost_logs.clear()


# Build 93 / Build 408: a lost or exhausted ballistic salvo coasts along its course until it hits a ship, leaves the map, or exceeds the 6s drift cap.
func _drift_lost_salvo(m: Dictionary, dt: float) -> bool:
	m["pos"] = Vector2(m["pos"]) + Vector2(m["vel"]) * dt
	if m.has("lost_at") and (float(g.game_time) - float(m["lost_at"])) >= 6.0:
		return false
	return g.withdraw_ops.edge_margin(Vector2(m["pos"])) >= 0.0


func _launch_mql(shooter: Dictionary, r: int) -> int:
	# The book's bands stop at the ship's top band (26 or 28). HOUSE: beyond that, MQL worsens by
	# 1 per 40 hexes.
	var top: int = g._band_top(shooter)
	var band: Dictionary = g._band_for(shooter, mini(r, top))
	if band.is_empty():
		return 99
	var mql: int = int(band["base_mql"])
	if r > top:
		mql += int(float(r - top) / 40.0)
	var damage_state = DamageResolverType.ensure_state(shooter)
	mql += int(damage_state.fire_control_penalty())
	# Tactical officer (D1.141): Poor +1, Veteran -1, Elite -2 MQL.
	mql += int({"POOR": 1, "VETERAN": -1, "ELITE": -2}.get(g._grade(shooter, "TAC"), 0))
	if g._has_trait(shooter, "deadeye"):
		mql -= 1
	mql += OfficerTraitsType.tac_mql_mod(shooter, r) + int((shooter.get("strategic_tech", {}) as Dictionary).get("mql_mod", 0))
	var side_ships: Array = g.friendlies if str(shooter.get("side", "friendly")) == "friendly" else g.hostiles
	var fc_res: Dictionary = FireControlLinksType.mql_modifier(shooter, side_ships, g.missiles, r)
	mql += int(fc_res["total_mod"])
	var adm_mql: int = int(g.strategic_bridge_ops._active_admiral_for(shooter).get("mql_bonus", 0))
	if adm_mql < 0:
		mql += adm_mql
	mql += QShipOpsType.alpha_mql_bonus(shooter)
	mql += g.LacOpsType.wing_mql_bonus(shooter)
	if g._sensors_fouled(shooter):
		mql += MissileTypesType.EW_FOUL_MQL_PENALTY
	mql += DefenseResolverType.ew_mql_mod(shooter)
	mql += g.EngineeringOpsType.dc_triage_mql_mod(shooter)
	mql += g.EngineeringOpsType.tac_overclock_mql(shooter, float(g.game_time))
	var flag_aura: Dictionary = g._flagship_aura_for(shooter)
	if bool(flag_aura.get("active", false)):
		mql += int(flag_aura.get("mql_bonus", 0))
	var cmd_m: Dictionary = g._active_command_moment(shooter)
	if not cmd_m.is_empty():
		mql += int(cmd_m.get("mql_mod", 0))
	# Build 411 (Packet 12): Terrain Ambush (-2 MQL for 10 s after breaking LOS from cover)
	if float(g.game_time) <= float(shooter.get("terrain_ambush_until", -1.0)):
		mql -= 2
	return maxi(1, mql)


func _effective_launcher_boxes(ship: Dictionary) -> Array:
	var result: Array = []
	for launcher in ship.get("launcher_boxes", []):
		if not bool(launcher.get("destroyed", false)):
			result.append(launcher)
	return result


func _launcher_status(ship: Dictionary) -> Dictionary:
	var boxes: Array = _effective_launcher_boxes(ship)
	var ready_count: int = 0
	var next_ready: float = 0.0
	for box in boxes:
		var remaining: float = maxf(0.0, float(box["ready_at"]) - g.game_time)
		if remaining <= 0.0:
			ready_count += 1
		elif next_ready <= 0.0 or remaining < next_ready:
			next_ready = remaining
	return {"ready": ready_count, "total": boxes.size(), "next": next_ready}


func _launch(shooter: Dictionary, target: Dictionary, n_req: int, probe: bool = false, reserved_ids: Array = [], ballistic: bool = false, activation_delay: float = 0.0, off_bore: bool = false, link_id: int = 0, missile_type: String = "standard") -> void:
	if probe and missile_type == "standard":
		missile_type = "probe"
	elif missile_type == "probe":
		probe = true
	# Build 89 (owner): a ship that is dark or still waking up can't fire. Stealth never ends by firing.
	if not StealthType.weapons_on(shooter):
		if not g._is_hostile(shooter):
			g._log("[color=#9fb4c8]%s holds fire: it is not fully awake from stealth (weapons in %d s).[/color]" % [g._shown_name(shooter), int(ceil(StealthType.ready_left(shooter, g.game_time)))])
		return
	# Build 84: no salvo is fired at a ship the shooter's own Marines are aboard.
	if not probe and not g._is_blind_point(target) and g._boarders_aboard(target, g._side_of(shooter)):
		if not g._is_hostile(shooter):
			g._log("[color=#80ff99]%s holds fire: our Marines are aboard %s.[/color]" % [g._shown_name(shooter), g._shown_name(target)])
		return
	# Build 81: missiles only home on a ship the firing ship holds a track on itself. Without one the
	# enemy holds its fire; your queued salvo flies blind to the last reported position.
	if not probe and not g._is_blind_point(target) and not g._ship_holds(shooter, target):
		if g._is_hostile(shooter):
			return
		var last_report: Dictionary = g.contact_manager.get_contact("friendly", str(target.get("id", "")))
		if last_report.is_empty():
			g._log("%s has no track on %s; the salvo is not fired. With no contact, aim a blind salvo at a point." % [g._shown_name(shooter), g._shown_name(target)])
			return
		var guess: Vector2 = Vector2(last_report.get("estimated_position", last_report.get("last_position", Vector2(target["pos"]))))
		g._log("[color=#ffb070]%s has no track of its own on %s at launch; the salvo flies blind to the last reported position.[/color]" % [g._shown_name(shooter), g._shown_name(target)])
		target = g._blind_point(guess)
	if not g._command_ok(shooter, "launch missiles at %s" % g._shown_name(target)):
		return
	# Each surviving launcher can fire once per launcher cycle.
	var ready_launchers: Array = []
	for launcher in _effective_launcher_boxes(shooter):
		if float(launcher["ready_at"]) <= g.game_time + g.QUEUE_EPSILON and (reserved_ids.is_empty() or str(launcher["id"]) in reserved_ids):
			ready_launchers.append(launcher)
	var in_arc: Array = []
	for launcher in ready_launchers:
		if g._mount_bears(shooter, g._mount_for_tube(shooter, str(launcher["id"])), target):
			in_arc.append(launcher)
	# The ship may have turned since the order was queued. Swap in ready tubes that bear now and
	# are not held for a later order.
	if not reserved_ids.is_empty() and in_arc.size() < n_req:
		for launcher in _effective_launcher_boxes(shooter):
			if in_arc.size() >= n_req:
				break
			var lid: String = str(launcher["id"])
			if lid in reserved_ids or float(launcher["ready_at"]) > g.game_time + g.QUEUE_EPSILON or g._launcher_held_by_queue(str(shooter["id"]), lid):
				continue
			if g._mount_bears(shooter, g._mount_for_tube(shooter, lid), target):
				in_arc.append(launcher)
	if in_arc.is_empty() and not ready_launchers.is_empty() and not off_bore:
		var bear: Dictionary = g._tubes_bearing(shooter, target, float(shooter["facing"]))
		g._log("%s: no ready tube bears on %s at the current heading (%d of %d tubes can bear: %s)." % [
			g._shown_name(shooter), g._shown_name(target), int(bear["count"]), int(bear["total"]),
			"none" if (bear["mounts"] as PackedStringArray).is_empty() else ", ".join(bear["mounts"])])
		return
	# HOUSE RULE (off-bore launch, Build 90 Option 1): with the option on, tubes that do not bear
	# join the same salvo so the ship puts out one larger wave instead of splitting into small packets.
	var off_arc: Array = []
	if off_bore:
		for launcher in ready_launchers:
			if not in_arc.has(launcher):
				off_arc.append(launcher)
		if not reserved_ids.is_empty() and in_arc.size() + off_arc.size() < n_req:
			for launcher in _effective_launcher_boxes(shooter):
				if in_arc.size() + off_arc.size() >= n_req:
					break
				var lid2: String = str(launcher["id"])
				if in_arc.has(launcher) or off_arc.has(launcher) or float(launcher["ready_at"]) > g.game_time + g.QUEUE_EPSILON or g._launcher_held_by_queue(str(shooter["id"]), lid2):
					continue
				off_arc.append(launcher)
	# Each tube draws from its own mount's magazine (accounting for mag_cost, e.g. 2 for Extended-Range).
	var m_cost_chk: int = maxi(1, MissileTypesType.mag_cost(missile_type))
	var ammo_left: Dictionary = {}
	var loaded_arc: Array = _loaded_tubes(shooter, in_arc, ammo_left, m_cost_chk)
	var loaded_off: Array = _loaded_tubes(shooter, off_arc, ammo_left, m_cost_chk)
	if loaded_arc.is_empty() and loaded_off.is_empty() and not (in_arc.is_empty() and off_arc.is_empty()):
		g._log("%s: the tubes that can fire have empty magazines." % g._shown_name(shooter))
		return
	# Build 115: Enforce finite per-ship stocks for every missile type (Standard, EXT, Stealth, EW, Probe)!
	var type_avail: int = MissileTypesType.stock_of(shooter, missile_type)
	var max_tubes_by_type: int = int(type_avail / m_cost_chk)
	if max_tubes_by_type <= 0:
		if not g._is_hostile(shooter):
			g._log("[color=#ffb070]%s has no %s missiles remaining aboard! Switch missile type or reload in BuLog.[/color]" % [g._shown_name(shooter), MissileTypesType.display_name(missile_type)])
		return
	var n_cap: int = mini(n_req, max_tubes_by_type)
	var n_arc: int = mini(n_cap, loaded_arc.size())
	var n_off: int = mini(n_cap - n_arc, loaded_off.size())
	var n: int = n_arc + n_off
	if n <= 0:
		var status: Dictionary = _launcher_status(shooter)
		if int(shooter["magazine"]) <= 0:
			g._log("%s: no missiles remain in the magazine." % g._shown_name(shooter))
		else:
			g._log("%s: all %d surviving launchers are cycling; next ready in %.1f s." % [
				g._shown_name(shooter), int(status["total"]), float(status["next"])])
		return
	if n < n_req:
		var bear_now: Dictionary = g._tubes_bearing(shooter, target, float(shooter["facing"]))
		if not off_bore and int(bear_now["count"]) < n_req:
			g._log("%s requested %d missiles, but only %d tubes bear on %s at this heading (%s). Turn to bring a broadside to bear, or allow off-bore launch." % [
				g._shown_name(shooter), n_req, int(bear_now["count"]), g._shown_name(target),
				"none" if (bear_now["mounts"] as PackedStringArray).is_empty() else ", ".join(bear_now["mounts"])])
		else:
			g._log("%s requested %d missiles, but only %d tubes are loaded and ready." % [g._shown_name(shooter), n_req, n])
	var r: int = int(round(Vector2(shooter["pos"]).distance_to(Vector2(target["pos"]))))
	if probe and float(r) > g.SENSOR_RANGE:
		g._log("Probe refused: target is outside sensor range (%d hexes)." % int(g.SENSOR_RANGE))
		return
	var mql: int = maxi(1, _launch_mql(shooter, r) - int(shooter["intel"]))
	# Build 90 (Option 1): combine bearing and off-bore tubes into one larger salvo instead of splitting them.
	var combined_tubes: Array = []
	if n_arc > 0:
		combined_tubes.append_array(loaded_arc.slice(0, n_arc))
	if n_off > 0:
		combined_tubes.append_array(loaded_off.slice(0, n_off))
	var off_penalty: int = 0 if (ballistic or n_off <= 0) else roundi(float(g.OFF_BORE_MQL_PENALTY) * float(n_off) / float(maxi(1, n)))
	var off_only: bool = n_arc == 0 and n_off > 0
	var terrain_mql: int = g.scenario_rt.missile_mql_mod(Vector2(shooter["pos"]), Vector2(target["pos"])) if g.scenario_rt != null else 0
	# Build 412 (Packet 13): Ghost Rider Over-the-Horizon Spotting — stealthed SC, Recon Probe, or Standoff Recon LAC with clear LOS relays normal-MQL target data.
	if terrain_mql > 0 and _has_ghost_rider_spotter(shooter, target):
		terrain_mql = 0
		if float(g.game_time) - float(shooter.get("last_ghost_rider_log", -99.0)) >= 12.0:
			shooter["last_ghost_rider_log"] = float(g.game_time)
			g._log("[color=#66f2ff]GHOST RIDER SPOTTER: Forward recon relays over-the-horizon target solution to %s (terrain MQL penalty negated)![/color]" % g._shown_name(shooter))
	var type_mql: int = MissileTypesType.mql_mod(missile_type) + terrain_mql + (g.scenario_rt.fort_mql_bonus(Vector2(shooter["pos"]), "hostile" if g._is_hostile(shooter) else "friendly") if g.scenario_rt != null else 0)
	_spawn_salvo(shooter, target, combined_tubes, probe, ballistic, activation_delay, maxi(1, mql + off_penalty + type_mql), off_only, link_id, missile_type, type_mql)


func _has_ghost_rider_spotter(shooter: Dictionary, target: Dictionary) -> bool:
	var sh_side: String = "hostile" if g._is_hostile(shooter) else "friendly"
	var tpos: Vector2 = Vector2(target["pos"])
	var allies: Array = g.hostiles if sh_side == "hostile" else g.friendlies
	for a_raw in allies:
		var a: Dictionary = a_raw
		if not bool(a.get("alive", false)) or str(a.get("id", "")) == str(shooter.get("id", "")):
			continue
		var a_data: Dictionary = a.get("data", {}) as Dictionary
		var is_sc: bool = bool(a_data.get("is_manned_scout", false)) or str(a_data.get("type", "")) == "SC"
		var is_recon_lac: bool = bool(a.get("is_lac_squadron", false)) and g.LacOpsType.wing_doctrine(a) == "standoff_recon"
		if not is_sc and not is_recon_lac:
			continue
		var apos: Vector2 = Vector2(a["pos"])
		var s_rng: float = g.sensor_contact_ops.effective_sensor_range(a) if g.sensor_contact_ops != null else float(g.PASSIVE_SHIP_RANGE)
		if apos.distance_to(tpos) > s_rng * 1.15:
			continue
		var occ_a: bool = (g.terrain_ops != null and bool(g.terrain_ops.is_los_blocked(apos, tpos))) or (g.scenario_rt != null and bool(g.scenario_rt.is_terrain_los_blocked(apos, tpos)))
		if not occ_a:
			return true
	for m_raw in g.missiles:
		var mp: Dictionary = m_raw
		if bool(mp.get("dead", false)) or not bool(mp.get("probe", false)) or str(mp.get("side", "")) != sh_side:
			continue
		var ppos: Vector2 = Vector2(mp["pos"])
		if ppos.distance_to(tpos) <= float(g.PASSIVE_SHIP_RANGE) * 0.85:
			var occ_p: bool = (g.terrain_ops != null and bool(g.terrain_ops.is_los_blocked(ppos, tpos))) or (g.scenario_rt != null and bool(g.scenario_rt.is_terrain_los_blocked(ppos, tpos)))
			if not occ_p:
				return true
	return false


# The tubes in a list that still have enough ammo in their mount's magazine for m_cost rounds per tube.
# ammo_left is shared between calls so two lists drawing on the same mount do not over-count.
func _loaded_tubes(shooter: Dictionary, tubes: Array, ammo_left: Dictionary, m_cost: int = 1) -> Array:
	var cost: int = maxi(1, m_cost)
	var loaded: Array = []
	for launcher in tubes:
		var mount: String = g._mount_for_tube(shooter, str(launcher["id"]))
		if not ammo_left.has(mount):
			ammo_left[mount] = DamageResolverType.mount_ammo(shooter, mount)
		if int(ammo_left[mount]) >= cost:
			loaded.append(launcher)
			ammo_left[mount] = int(ammo_left[mount]) - cost
	return loaded


# Unit vector pointing out of a mount: ahead, astern, out of a broadside, or omnidirectional station mount.
func _mount_direction(sh: Dictionary, mount: String) -> Vector2:
	var f: float = float(sh["facing"])
	match mount:
		"forward_hammerhead":
			return Vector2.from_angle(f)
		"aft_hammerhead":
			return Vector2.from_angle(f + PI)
		"port_broadside":
			return Vector2.from_angle(g._broadside_angle(sh, "port"))
		"starboard_broadside":
			return Vector2.from_angle(g._broadside_angle(sh, "starboard"))
		"weapon_mount":
			return Vector2.from_angle(f)
	return Vector2.from_angle(f)


func _spawn_salvo(shooter: Dictionary, target: Dictionary, tubes: Array, probe: bool, ballistic: bool, activation_delay: float, mql: int, off_bore: bool, link_id: int = 0, missile_type: String = "standard", extra_mql: int = 0) -> void:
	# The launch flare ends silent running (Build 65) and unmasks disguised Q-Ships with Surprise Alpha-Strike (Build 121).
	if not tubes.is_empty():
		g._break_silence(shooter, "a missile launch")
		if QShipOpsType.is_disguised(shooter):
			g._trigger_qship_unmask(shooter, "missile_fire")
			mql = maxi(1, mql + QShipOpsType.alpha_mql_bonus(shooter))
	var n: int = tubes.size()
	var out_dir: Vector2 = Vector2.ZERO
	var m_cost: int = MissileTypesType.mag_cost(missile_type)
	var cd_mult: float = MissileTypesType.cooldown_mult(missile_type) * g.EngineeringOpsType.tac_reload_mult(shooter, float(g.game_time))
	MissileTypesType.consume_stock(shooter, missile_type, n * m_cost)
	var used_mounts: Array[String] = []
	for launcher in tubes:
		var mount: String = g._mount_for_tube(shooter, str(launcher["id"]))
		if mount != "" and not used_mounts.has(mount):
			used_mounts.append(mount)
		DamageResolverType.take_ammo(shooter, mount, m_cost)
		launcher["ready_at"] = g.game_time + g.LAUNCHER_COOLDOWN * cd_mult
		out_dir += _mount_direction(shooter, mount)
	var r: int = int(round(Vector2(shooter["pos"]).distance_to(Vector2(target["pos"]))))
	var dir: Vector2 = (Vector2(target["pos"]) - Vector2(shooter["pos"])).normalized()
	# Off-bore ballistic missiles leave along their tubes and lie in wait.
	if off_bore and ballistic and out_dir.length() > 0.01:
		dir = out_dir.normalized()
	var missile_size: int = int(shooter["missile_size"])
	var aim_mode_s: String = str(shooter.get("aim_mode", "")).strip_edges().to_lower()
	if aim_mode_s in ["drive", "weapons"]:
		mql += 1
	var powered_endurance: float = MissileControllerType.powered_endurance_for_size(missile_size) * MissileTypesType.endurance_mult(missile_type) * float((shooter.get("strategic_tech", {}) as Dictionary).get("endurance_mult", 1.0))
	var act_time: float = g.game_time + maxf(0.0, activation_delay)
	var spawn_pos: Vector2 = Vector2(shooter["pos"])
	var side_s: String = str(shooter.get("side", "friendly"))
	var tgt_id_s: String = str(target.get("id", ""))
	var salvo: Dictionary = {}
	var coalesced: bool = false
	# Build 408: In large battles (16+ ships or 20+ active salvos), coalesce nearby unlinked salvos
	# sharing target, propulsion state, and launch window so 24v24 does not fragment into 300+ tiny salvos.
	if not probe and missile_type != "ew" and link_id == 0 and tgt_id_s != "" and not g._is_blind_point(target) and ((g.fleet as Array).size() >= 16 or (g.missiles as Array).size() >= 20):
		for existing_raw in g.missiles:
			var ex: Dictionary = existing_raw
			if bool(ex["dead"]) or bool(ex.get("lost", false)) or bool(ex.get("drive_exhausted", false)) or bool(ex.get("probe", false)) or bool(ex.get("pod_wave", false)):
				continue
			if int(ex.get("link_id", 0)) != 0 or ex.has("stand_down_t") or ex.has("recall_t"):
				continue
			if str(ex.get("side", "")) != side_s or bool(ex.get("powered", true)) != (not ballistic) or bool(ex.get("ballistic", false)) != ballistic:
				continue
			if str(ex.get("missile_type", "standard")) != missile_type or str(ex.get("aim_mode", "")) != aim_mode_s:
				continue
			if str((ex["target"] as Dictionary).get("id", "")) != tgt_id_s:
				continue
			var ex_n: int = int(ex["n"])
			if ex_n + n > 120:
				continue
			if absf(float(ex.get("launch_time", -99.0)) - float(g.game_time)) > 1.5 or absf(float(ex.get("activation_time", 0.0)) - act_time) > 1.5:
				continue
			if Vector2(ex["pos"]).distance_squared_to(spawn_pos) > 42.25:
				continue
			var tot_n: int = ex_n + n
			ex["pos"] = (Vector2(ex["pos"]) * float(ex_n) + spawn_pos * float(n)) / float(tot_n)
			ex["n"] = tot_n
			ex["n_initial"] = int(ex.get("n_initial", ex_n)) + n
			ex["mql"] = maxi(1, roundi((float(int(ex["mql"])) * float(ex_n) + float(mql) * float(n)) / float(tot_n)))
			ex["size"] = maxi(1, roundi((float(int(ex["size"])) * float(ex_n) + float(missile_size) * float(n)) / float(tot_n)))
			ex["powered_seconds_remaining"] = minf(float(ex.get("powered_seconds_remaining", powered_endurance)), powered_endurance)
			ex["powered_seconds_max"] = minf(float(ex.get("powered_seconds_max", powered_endurance)), powered_endurance)
			salvo = ex
			coalesced = true
			break
	if not coalesced:
		salvo = {
			"id": g.next_id,
			"pos": spawn_pos,
			"vel": Vector2(shooter["vel"]) + dir * (g.BALLISTIC_LAUNCH_SPEED if ballistic else g.MISSILE_SPEED),
			"drift_velocity": Vector2(shooter["vel"]),
			"powered": not ballistic,
			"launch_time": g.game_time,
			"launch_out_dir": out_dir.normalized() if out_dir.length() > 0.01 else dir,
			"launch_origin": spawn_pos,
			"activation_time": act_time,
			"ballistic": ballistic,
			"off_bore": off_bore,
			"retarget_mql": off_bore and ballistic,
			"launch_extra_mql": extra_mql,
			"shooter_intel": int(shooter.get("intel", 0)),
			"aim_mode": aim_mode_s,
			"n": n,
			"n_initial": n,
			"cm_kills": 0,
			"screen_pd_kills": 0,
			"mql": mql,
			"size": missile_size,
			"alpha_mult": QShipOpsType.alpha_damage_mult(shooter),
			"mounts": used_mounts,
			"powered_seconds_max": powered_endurance,
			"powered_seconds_remaining": powered_endurance,
			"drive_exhausted": false,
			"target": target,
			"shooter": shooter,
			"owner": shooter["name"],
			"side": side_s,
			"launch_r": r,
			"probe": probe,
			"missile_type": missile_type,
			"dead": false,
			"link_id": link_id,
			"link_merged": link_id == 0,
			"rv_waiting": false,
			"linked": false,
		}
		g.next_id += 1
		g.missiles.append(salvo)
		g.salvo_index[int(salvo["id"])] = salvo
	g._record_event("salvo_launch", {"ship_id": str(shooter.get("id", "")), "side": side_s, "count": n, "missile_type": missile_type, "pod_wave": false, "coalesced": coalesced})
	if g.tactical_audio != null and (not g._is_hostile(shooter) or g._detected(salvo)):
		var launch_sfx: String = "missile_ripple" if n >= 6 else "missile_launch"
		g.tactical_audio.play(launch_sfx, Vector2(shooter["pos"]), clampf(0.75 + float(n) * 0.03, 0.75, 1.25), 0.0, float(g._ship_tons(shooter)))
	if not g._is_hostile(shooter):
		g._chatter_emit("salvo_launched", shooter, {"count": n, "target_name": g._shown_name(target)})
		var mag_left: int = int(shooter.get("magazine", 0))
		var mag_max: int = maxi(1, int(shooter.get("magazine_max", 1)))
		var sid_ammo: String = str(shooter.get("id", ""))
		if (mag_left == 0 or float(mag_left) / float(mag_max) <= 0.15) and not bool(g.chatter_ammo_warned.get(sid_ammo, false)):
			g.chatter_ammo_warned[sid_ammo] = true
			g._chatter_emit("ammo_low", shooter, {"count": mag_left})
			g._push_tactical_alert("ammo_low", "AMMO LOW: %s (%d)" % [g._shown_name(shooter), mag_left], Vector2(shooter.get("pos", Vector2.ZERO)), sid_ammo)
			g._trigger_auto_pause("friendly_ammo_low", "ammo low: %s (%d left)" % [g._shown_name(shooter), mag_left])
	if g._is_hostile(shooter) and g.state == "exec":
		if g._detected(salvo):
			salvo["prompted"] = true
			salvo["detected_at"] = g.game_time
			g._check_surprise(salvo)
			var warn_s: Dictionary = target if (not target.is_empty() and not g._is_hostile(target) and bool(target.get("alive", false))) else g._nearest_living_friendly(Vector2(salvo["pos"]))
			if not warn_s.is_empty():
				var sv: Vector2 = Vector2(salvo["pos"]) - Vector2(warn_s["pos"])
				g._chatter_emit("salvo_incoming", warn_s, {"count": n, "bearing_deg": rad_to_deg(sv.angle())})
			if Vector2(salvo["pos"]).distance_to(Vector2(target.get("pos", Vector2.ZERO))) <= g.AUTO_CM_RANGE:
				g._trigger_auto_slow("enemy launched salvo #%d" % int(salvo["id"]))
			if g._needs_manual_prompt(salvo):
				g._prompt_incoming(salvo, "launch")
			else:
				g._log("[color=yellow]Enemy launches %d missiles (#%d) at %s. Auto countermissiles will answer.[/color]" % [n, int(salvo["id"]), g._shown_name(target)])
				g._trigger_auto_pause("incoming_salvo", "incoming salvo #%d (%d msl)" % [int(salvo["id"]), n])
		else:
			g._log("Sensors saw %s launch, but salvo #%d is coasting with its drive off and can't be tracked yet. You'll get a prompt when it's picked up (inside %d hexes, or when its drive lights)." % [
				g._shown_name(shooter), int(salvo["id"]), int(g.PASSIVE_BALLISTIC_MISSILE_RANGE)])
	var mtype_lbl: String = MissileTypesType.display_name(missile_type)
	var tag: String = " (%s)" % mtype_lbl if missile_type != "standard" else ""
	if g._is_blind_point(target):
		tag += " (blind, toward the aim point)"
	if off_bore:
		tag += " (off-bore%s)" % ("" if ballistic else ", +%d MQL" % g.OFF_BORE_MQL_PENALTY)
	if ballistic:
		tag += " (ballistic; activates in %.1f s)" % activation_delay
	var intel_note: String = " (intel -%d)" % int(shooter["intel"]) if int(shooter["intel"]) > 0 else ""
	g._log("%s launches %d missiles%s at range %d, MQL %d%s. Magazine: %d/%d." % [
		g._shown_name(shooter), n, tag, r, mql, intel_note, int(shooter["magazine"]), int(shooter["magazine_max"])])


# Build 120 / Build 313 / Build 319: Spawn a unified powered wave salvo from igniting missile pods at `spawn_pos`.
func _spawn_pod_wave_salvo(shooter: Dictionary, target: Dictionary, count: int, missile_type: String, spawn_pos: Vector2, link_id: int = 0, pod_origins: Array = [], drift_vel: Vector2 = Vector2.INF) -> Dictionary:
	if count <= 0 or shooter.is_empty() or target.is_empty():
		return {}
	var tgt_pos: Vector2 = Vector2(target.get("pos", spawn_pos + Vector2.RIGHT * 20.0))
	var r: int = int(round(spawn_pos.distance_to(tgt_pos)))
	var dir: Vector2 = (tgt_pos - spawn_pos).normalized() if spawn_pos.distance_squared_to(tgt_pos) > 0.001 else Vector2.RIGHT
	var eff_drift: Vector2 = drift_vel if drift_vel.is_finite() else Vector2(shooter.get("vel", Vector2.ZERO))
	var missile_size: int = int(shooter.get("missile_size", 7))
	var aim_mode_pw: String = str(shooter.get("aim_mode", "")).strip_edges().to_lower()
	var mql: int = maxi(1, _launch_mql(shooter, r) + MissileTypesType.mql_mod(missile_type) - int(shooter.get("intel", 0)) + (1 if aim_mode_pw in ["drive", "weapons"] else 0))
	var tech_dict: Dictionary = shooter.get("strategic_tech", {})
	var powered_endurance: float = MissileControllerType.powered_endurance_for_size(missile_size) * MissileTypesType.endurance_mult(missile_type) * float(tech_dict.get("endurance_mult", 1.0))
	var salvo: Dictionary = {
		"id": g.next_id,
		"pos": spawn_pos,
		"vel": dir * g.MISSILE_SPEED,
		"drift_velocity": eff_drift,
		"powered": true,
		"launch_time": g.game_time,
		"launch_origin": spawn_pos,
		"launch_out_dir": dir,
		"pod_origins": pod_origins.duplicate(),
		"trail": [spawn_pos],
		"trail_times": [g.game_time],
		"activation_time": g.game_time,
		"ballistic": false,
		"off_bore": false,
		"retarget_mql": false,
		"aim_mode": aim_mode_pw,
		"n": count,
		"n_initial": count,
		"cm_kills": 0,
		"screen_pd_kills": 0,
		"mql": mql,
		"size": missile_size,
		"alpha_mult": QShipOpsType.alpha_damage_mult(shooter),
		"powered_seconds_max": powered_endurance,
		"powered_seconds_remaining": powered_endurance,
		"drive_exhausted": false,
		"target": target,
		"shooter": shooter,
		"owner": str(shooter.get("name", "Ship")),
		"side": str(shooter.get("side", "friendly")),
		"launch_r": r,
		"probe": missile_type == "probe",
		"missile_type": missile_type,
		"pod_wave": true,
		"dead": false,
		"link_id": link_id,
		"link_merged": link_id == 0,
		"rv_waiting": false,
		"linked": false,
	}
	g.next_id += 1
	g.missiles.append(salvo)
	g.salvo_index[int(salvo["id"])] = salvo
	g._record_event("salvo_launch", {"ship_id": str(shooter.get("id", "")), "side": str(shooter.get("side", "friendly")), "count": count, "missile_type": missile_type, "pod_wave": true})
	if g._is_hostile(shooter) and g.state == "exec" and g._detected(salvo):
		salvo["prompted"] = true
		salvo["detected_at"] = g.game_time
		g._check_surprise(salvo)
		if Vector2(salvo["pos"]).distance_to(tgt_pos) <= g.AUTO_CM_RANGE:
			g._trigger_auto_slow("enemy pod wave #%d ignited" % int(salvo["id"]))
		if g._needs_manual_prompt(salvo):
			g._prompt_incoming(salvo, "launch")
		else:
			g._log("[color=yellow]Enemy missile pods ignite! Wave #%d (%d missiles) streaking toward %s.[/color]" % [int(salvo["id"]), count, g._shown_name(target)])
			g._trigger_auto_pause("incoming_salvo", "enemy pod wave #%d (%d msl)" % [int(salvo["id"]), count])
	elif not g._is_hostile(shooter):
		var mt_lbl: String = MissileTypesType.display_name(missile_type)
		var tag_s: String = " (%s)" % mt_lbl if missile_type != "standard" else ""
		g._log("[color=#ffe070]%s pod wave #%d ignites: %d missiles%s at range %d, MQL %d![/color]" % [
			g._shown_name(shooter), int(salvo["id"]), count, tag_s, r, mql])
	return salvo


# Build 99 (Option B): EW / Jammer salvo bursts at 14 hexes, fouling enemy sensors for 15 s
# (+25% CM lock loss via CmPlanner) and immediately disrupting enemy CM arrays inside the bubble.
func _detonate_ew_salvo(m: Dictionary) -> void:
	m["dead"] = true
	var burst_pos: Vector2 = Vector2(m["pos"])
	var shooter_hostile: bool = g._is_hostile_salvo(m)
	# Build 411 (Packet 12): Detonating an EW/Jammer salvo inside a nebula triggers a 2x radius / 25s Ion Storm Surge!
	var in_nebula: bool = (g.scenario_rt != null and g.scenario_rt.point_in_nebula(burst_pos))
	var eff_radius: float = MissileTypesType.EW_FOUL_RADIUS * (2.0 if in_nebula else 1.0)
	var eff_dur: float = 25.0 if in_nebula else MissileTypesType.EW_FOUL_DURATION
	if in_nebula and g.scenario_rt != null:
		g.scenario_rt.spawn_ion_storm(burst_pos, eff_radius, eff_dur, shooter_hostile)
	var enemies: Array = g.friendlies if shooter_hostile else g.hostiles
	var fouled_names: PackedStringArray = PackedStringArray()
	for e in enemies:
		if not bool(e["alive"]):
			continue
		if Vector2(e["pos"]).distance_to(burst_pos) <= eff_radius:
			e["sensors_fouled_until"] = maxf(float(e.get("sensors_fouled_until", -1.0)), g.game_time + eff_dur)
			fouled_names.append(g._shown_name(e))
			if shooter_hostile:
				g._chatter_emit("sensors_fouled", e, {"detail": "nebula ion-storm surge" if in_nebula else "EW jammer burst"})
	var disrupted_cms: int = 0
	for cm in g.cms:
		if not bool(cm.get("alive", false)):
			continue
		var cm_hostile: bool = str(cm.get("side", "friendly")) == "hostile"
		if cm_hostile == shooter_hostile:
			continue
		if Vector2(cm.get("pos", Vector2.ZERO)).distance_to(burst_pos) <= eff_radius:
			if g.damage_rng.randi_range(1, 100) <= MissileTypesType.EW_CM_DISRUPT_PCT:
				cm["alive"] = false
				if g.countermissile_ops != null:
					g.countermissile_ops._archive_cm_trail(cm)
				disrupted_cms += 1
	g.ew_burst_effects.append({"pos": burst_pos, "age": 0.0, "duration": 4.2 if in_nebula else 2.4, "radius": eff_radius, "hostile": shooter_hostile})
	if g.vector_vfx != null:
		g.vector_vfx.add_warp_impulse(burst_pos, 32.0 if in_nebula else 22.0, eff_radius * 1.4, Color(0.65, 0.45, 1.0) if in_nebula else Color(0.8, 0.45, 1.0))
	if g.tactical_audio != null:
		g.tactical_audio.play("ew_burst", burst_pos, 1.15 if in_nebula else 1.05)
	g._record_event("ew_burst", {"salvo_id": int(m["id"]), "ships_fouled": fouled_names.size(), "cms_disrupted": disrupted_cms, "ion_storm": in_nebula, "side": "hostile" if shooter_hostile else "friendly"})
	var cm_note: String = " (%d CM array%s disrupted!)" % [disrupted_cms, "" if disrupted_cms == 1 else "s"] if disrupted_cms > 0 else ""
	var who_txt: String = ", ".join(fouled_names) if not fouled_names.is_empty() else "empty space"
	if in_nebula:
		g._log("[color=#c480ff]NEBULA ION-STORM SURGE! EW salvo #%d ignites the gas cloud (%.0f hx / %.0f s): sensors fouled on %s%s![/color]" % [int(m["id"]), eff_radius, eff_dur, who_txt, cm_note])
	else:
		g._log("[color=#d488ff]EW Jammer salvo #%d bursts! Sensors fouled for %.0f s on %s%s.[/color]" % [int(m["id"]), eff_dur, who_txt, cm_note])


func _resolve_salvo(m: Dictionary) -> void:
	var target: Dictionary = m["target"]
	var n: int = int(m["n"])
	var mql: int = int(m["mql"])
	# The salvo arrives along its velocity, so it comes from a point behind it on that line.
	var incoming_vel: Vector2 = Vector2(m.get("vel", Vector2.ZERO))
	var from_point: Vector2 = Vector2(target["pos"]) - incoming_vel.normalized() * 10.0 if incoming_vel.length() > 0.001 else Vector2(m.get("pos", target["pos"]))
	var on_wedge: bool = DamageResolverType.is_wedge_hit(target, from_point)
	# A ship caught at ease meets a surprise salvo with passive defenses only (its wedge and sidewalls).
	# Build 77 / Build 367: a struck, destroyed, hulked, or going-critical ship NEVER defends itself.
	var target_combat_dead: bool = not bool(target.get("alive", false)) or bool(target.get("destroyed", false)) or bool(target.get("hulked", false)) or bool(target.get("struck", false)) or bool(target.get("going_critical", false))
	var surprised: bool = g._caught_by_surprise(target, m) or target_combat_dead
	# Build 89: a dark ship (or one whose defences aren't back yet) has no ECM, decoys or point defense.
	if not StealthType.defenses_on(target, g.game_time):
		surprised = true
	var ecm_result: Dictionary = {"kills": 0} if surprised else _fire_ecm(target, n, mql, from_point, m.get("shooter", {}) as Dictionary)
	var ecm: int = int(ecm_result["kills"])
	n -= ecm
	# Countermissiles are resolved in flight by _step_cms(). Do not apply the
	# target's CM track again at impact, or the same defense is counted twice.
	var cm_k: int = int(m.get("cm_kills", 0))
	var scr_pd: int = int(m.get("screen_pd_kills", 0))
	var arrived: int = int(m["n"])
	var n_init: int = maxi(arrived + cm_k + scr_pd, int(m.get("n_initial", arrived)))
	var pd_closing := 0.0
	if from_point != null:
		var to_tgt: Vector2 = Vector2(target.get("pos", Vector2.ZERO)) - Vector2(from_point)
		if to_tgt.length_squared() > 0.01:
			pd_closing = maxf(0.0, -Vector2(target.get("vel", Vector2.ZERO)).dot(to_tgt.normalized()))
	# Build 263: Simultaneous Time-on-Target (ToT) PD Saturation — overlapping waves within 2.0s swamp defender PD.
	var pd_sat_scale: float = 1.0
	if not surprised and not bool(m.get("probe", false)) and n > 0:
		var raw_hits: Array = target.get("_tot_hits", []) as Array
		var recent_hits: Array = []
		var now_t: float = float(g.game_time)
		for ht_raw in raw_hits:
			var ht: float = float(ht_raw)
			if now_t - ht <= 2.0:
				recent_hits.append(ht)
		var prior_waves: int = recent_hits.size()
		recent_hits.append(now_t)
		target["_tot_hits"] = recent_hits
		if prior_waves >= 1:
			pd_sat_scale = maxf(0.55, 1.0 - 0.15 * float(prior_waves))
			if prior_waves >= 2:
				mql = maxi(1, mql - 1)
			var sat_pct: int = roundi((1.0 - pd_sat_scale) * 100.0)
			var is_friendly_wave: bool = not g._is_hostile_salvo(m)
			var sat_col: String = "#7cf0ff" if is_friendly_wave else "#ff9966"
			g._log("[color=%s]ToT SATURATION (Wave %d): %s's point defense overloaded (-%d%% PD%s)![/color]" % [
				sat_col, prior_waves + 1, g._shown_name(target), sat_pct, ", -1 MQL" if prior_waves >= 2 else ""])
	# Build 412 (Packet 13): Two-Axis Crossfire Bonus (+15% leakers & bypasses wedge when waves hit >90 deg apart within 4 s).
	var crossfire_triggered := false
	if not bool(m.get("probe", false)) and from_point != null and n > 0:
		var now_cf: float = float(g.game_time)
		var cur_brg: float = (Vector2(from_point) - Vector2(target["pos"])).angle()
		var prev_cf: Array = target.get("_crossfire_hits", []) as Array
		var fresh_cf: Array = []
		for c_raw in prev_cf:
			var cd: Dictionary = c_raw as Dictionary
			if now_cf - float(cd.get("t", -99.0)) <= 4.0:
				fresh_cf.append(cd)
				if absf(wrapf(cur_brg - float(cd.get("b", 0.0)), -PI, PI)) > PI * 0.5:
					crossfire_triggered = true
		fresh_cf.append({"t": now_cf, "b": cur_brg})
		target["_crossfire_hits"] = fresh_cf
		if crossfire_triggered:
			on_wedge = false
			var cf_col: String = "#ffd24c" if not g._is_hostile_salvo(m) else "#ff7855"
			g._log("[color=%s]CROSSFIRE! Dual-axis waves (>90° apart) catch %s out of wedge (+15%% leakers)![/color]" % [cf_col, g._shown_name(target)])
	var pd_result: Dictionary = {"kills": 0} if surprised else _fire_point_defense(target, n, mql, on_wedge, from_point, false, pd_sat_scale, pd_closing)
	var ship_pd: int = int(pd_result["kills"])
	n -= ship_pd
	var escort_pd: int = 0
	if n > 0 and not target_combat_dead:
		escort_pd = g._escort_point_defense(target, n, mql, from_point)
		n -= escort_pd
	var pd: int = ship_pd + escort_pd
	var hits: int = maxi(0, n)
	if crossfire_triggered and (hits > 0 or (arrived >= 4 and pd > 0)):
		var bonus_leakers: int = maxi(1, roundi(float(hits) * 0.15))
		hits = mini(arrived, hits + bonus_leakers)
	# Build 329: Wedge Interposition — screening ally with rolled wedge deflects ~35% of arriving warheads.
	var interpose_k: int = 0
	if hits >= 2 and not target_combat_dead:
		var interposer_m: Dictionary = g._find_wedge_interposer(target, from_point)
		if not interposer_m.is_empty():
			interpose_k = mini(hits - 1, maxi(1, floori(float(hits) * 0.35)))
			hits -= interpose_k
			g._log("[color=#66f2ff]WEDGE INTERPOSITION: %s shields %s, deflecting %d warhead(s) off its wedge![/color]" % [str(g._shown_name(interposer_m)), str(g._shown_name(target)), interpose_k])
			if g.tactical_audio != null and (not g._is_hostile(target) or g._detected_ship(target)):
				g.tactical_audio.play("sidewall_hit", Vector2(interposer_m["pos"]), 0.85)
	# Build 131: Offensive salvos engaging or hitting a defender suppress its layered PD against boarding craft.
	if not bool(m.get("probe", false)) and (pd > 0 or hits > 0):
		target["pd_suppressed_until"] = maxf(float(target.get("pd_suppressed_until", -1.0)), g.game_time + BoardingType.SALVO_SUPPRESS_S)
	# XP: the shooter's tactical officer for hits; the target's EW officer for ECM kills and ATO for PD kills.
	g.wardroom_campaign_ops._xp(m["shooter"], "TAC", hits)
	g.wardroom_campaign_ops._xp(target, "EWO", ecm)
	g.wardroom_campaign_ops._xp(target, "ATO", pd)
	var eff_msl_size: int = int(m["size"])
	var alpha_m: float = float(m.get("alpha_mult", 1.0))
	if alpha_m > 1.001:
		eff_msl_size = maxi(eff_msl_size + 1, int(round(float(eff_msl_size) * alpha_m)))
	var result: Dictionary = DamageResolverType.apply_hits(target, hits, eff_msl_size, g.damage_rng, from_point, str(m.get("aim_mode", "")))
	# Build 68: teach the fire planner what a missile that gets past the active defences is worth
	# (sidewalls and armour included, so hits that do nothing count too).
	if hits > 0:
		g.hit_damage_sum += float(result["hull_damage"])
		g.hit_damage_count += hits
	# Build 331: Standoff Honorverse Bomb-Pumped X-Ray Laser warhead detonation VFX
	if hits > 0 and not bool(m.get("probe", false)) and str(m.get("missile_type", "standard")) != "ew" and (not g._is_hostile(target) or g._detected_ship(target)):
		var tgt_pos_lh: Vector2 = Vector2(target["pos"])
		var from_dir_lh: Vector2 = (from_point - tgt_pos_lh).normalized() if tgt_pos_lh.distance_squared_to(from_point) > 0.001 else Vector2.RIGHT
		(g.laser_head_effects as Array).append({
			"target": target,
			"from_dir": from_dir_lh,
			"hits": hits,
			"penetrated": int(result.get("penetrated", 0)),
			"hull_damage": int(result.get("hull_damage", 0)),
			"hostile": bool(g._is_hostile_salvo(m)),
			"seed": int(m.get("id", -1)),
			"age": 0.0,
			"duration": 0.90,
		})
	if int(result["hull_damage"]) > 0:
		g._stamina_hit(target, hits)
		if g.vector_vfx != null:
			g.vector_vfx.record_hull_breach(target, str(result["side"]), int(result["hull_damage"]), hits)
		if g.tactical_audio != null and (not g._is_hostile(target) or g._detected_ship(target)):
			g.tactical_audio.play("hull_impact", Vector2(target["pos"]), clampf(0.8 + float(result["hull_damage"]) * 0.018, 0.8, 1.35))
			g.tactical_audio.notify_combat_hit(not bool(g._is_hostile(target)), 1.0)
		if not g._is_hostile(target) and bool(target.get("alive", false)):
			g._push_tactical_alert("hull_hit", "HULL HIT: %s (-%d)" % [g._shown_name(target), int(result["hull_damage"])], Vector2(target.get("pos", Vector2.ZERO)), str(target.get("id", "")))
			g._trigger_auto_pause("friendly_hull_hit", "hull breach: %s (-%d)" % [g._shown_name(target), int(result["hull_damage"])])
	elif hits > 0 and g.tactical_audio != null and (not g._is_hostile(target) or g._detected_ship(target)):
		g.tactical_audio.play("sidewall_hit", Vector2(target["pos"]), 0.95)
		g.tactical_audio.notify_combat_hit(not bool(g._is_hostile(target)), 0.55)
	if hits > 0:
		g._add_shimmer(target, str(result["side"]), hits)
	var total_intercepted: int = maxi(0, n_init - hits)
	var int_pct: int = roundi(100.0 * float(total_intercepted) / float(maxi(1, n_init)))
	g._record_event("missile_impact", {
		"salvo_id": int(m.get("id", -1)),
		"shooter_id": str((m.get("shooter", {}) as Dictionary).get("id", "")),
		"target_id": str(target.get("id", "")),
		"launched": n_init,
		"arrived": arrived,
		"cm_kills": cm_k,
		"screen_pd_kills": scr_pd,
		"ecm_kills": ecm,
		"ship_pd_kills": ship_pd,
		"escort_pd_kills": escort_pd,
		"interpose_kills": interpose_k,
		"pd_kills": pd,
		"intercept_pct": int_pct,
		"hits": hits,
		"hull_damage": int(result["hull_damage"]),
		"locations": result["locations"],
		"side": str(result["side"]),
	})
	g._flash(target, "-%d" % int(result["hull_damage"]))
	var locations: PackedStringArray = result["locations"]
	var location_text: String = ", ".join(locations) if not locations.is_empty() else "none"
	# Build 284: Full layered defense breakdown (CM -> Screen PD -> ECM -> Ship PD -> Escort PD => Hits).
	var layers := PackedStringArray()
	if cm_k > 0:
		layers.append("CM -%d" % cm_k)
	if scr_pd > 0:
		layers.append("Screen PD -%d" % scr_pd)
	if ecm > 0:
		layers.append("ECM -%d" % ecm)
	if ship_pd > 0:
		layers.append("Ship PD -%d" % ship_pd)
	if escort_pd > 0:
		layers.append("Escort PD -%d" % escort_pd)
	var layer_str: String = " · ".join(layers) if not layers.is_empty() else "no active intercepts"
	var ctx_tags := PackedStringArray()
	if on_wedge:
		ctx_tags.append("Wedge")
	if surprised:
		ctx_tags.append("Surprised")
	if pd_sat_scale < 0.99:
		ctx_tags.append("ToT")
	var ctx_note: String = " [%s]" % ", ".join(ctx_tags) if not ctx_tags.is_empty() else ""
	var side_lbl: String = str(result["side"]) if str(result["side"]) != "" else "unknown"
	g._log("Impact on %s (%s%s): %d launched (%d arrived) — %s => %d hit%s (%d%% intercepted)." % [
		g._shown_name(target), side_lbl, ctx_note, n_init, arrived, layer_str, hits, "" if hits == 1 else "s", int_pct])
	g._log_damage(target, result, location_text)
	if bool(m["probe"]):
		var shooter: Dictionary = m["shooter"]
		shooter["intel"] = mini(g.INTEL_CAP, int(shooter["intel"]) + 1)
		g._log("[color=cyan]Probe data: enemy ECM stopped %d, countermissiles %d, point defense %d. Intel level now %d (-1 MQL on future salvos).[/color]" % [
			ecm, cm_k, pd, int(shooter["intel"])])
	m["dead"] = true


func _fire_ecm(ship: Dictionary, missiles_n: int, mql: int, from_point = null, shooter: Dictionary = {}) -> Dictionary:
	if not bool(ship.get("alive", false)) or bool(ship.get("destroyed", false)) or bool(ship.get("hulked", false)) or bool(ship.get("struck", false)) or bool(ship.get("going_critical", false)):
		return {"kills": 0, "strength": 0, "fired": false}
	var tech_ecm: int = int((ship.get("strategic_tech", {}) as Dictionary).get("ecm_mod", 0))
	var ew_foul_ecm: int = MissileTypesType.EW_FOUL_ECM_PENALTY if g._sensors_fouled(ship) else 0
	var ew_mode_ecm: int = DefenseResolverType.ew_ecm_mod(ship)
	var allies: Array = g._allies_of(ship)
	var umbrella_ecm: int = DefenseResolverType.ew_umbrella_ecm_bonus(ship, allies)
	var whiteout_ecm: int = 0
	if g.EngineeringOpsType.ewo_whiteout_active(ship, float(g.game_time)):
		whiteout_ecm = 3
	else:
		var sp_w: Vector2 = Vector2(ship.get("pos", Vector2.ZERO))
		for al_raw in allies:
			var al: Dictionary = al_raw as Dictionary
			if bool(al.get("alive", false)) and g.EngineeringOpsType.ewo_whiteout_active(al, float(g.game_time)):
				if sp_w.distance_to(Vector2(al.get("pos", Vector2.ZERO))) <= g.EngineeringOpsType.EWO_WHITEOUT_RANGE_HX:
					whiteout_ecm = 3
					break
	var burn_punch: int = -1 if (not shooter.is_empty() and bool(shooter.get("alive", false)) and DefenseResolverType.ew_mode(shooter) == "burn_through" and (DefenseResolverType.ew_mode(ship) == "jamming" or umbrella_ecm > 0)) else 0
	var decoy_min: int = DefenseResolverType.decoy_min_salvo_for(ship, int(g.DECOY_MIN_SALVO))
	var field_ecm: int = g.scenario_rt.ecm_mod_at(Vector2(ship["pos"])) if g.scenario_rt != null else 0
	var result: Dictionary = DefenseResolverType.resolve_ecm(ship, missiles_n, mql, g.game_time, g.ecm_rows, g.damage_rng, from_point, g._grade(ship, "EWO"), g._alert_mod(ship), g.ECM_COOLDOWN, decoy_min, OfficerTraitsType.ewo_ecm_mod(ship) + tech_ecm + ew_foul_ecm + ew_mode_ecm + umbrella_ecm + whiteout_ecm + burn_punch + field_ecm)
	if float(result["busy_remaining"]) > 0.0:
		g._log("%s ECM is processing another salvo; %.1f s until ready." % [g._shown_name(ship), float(result["busy_remaining"])])
		return {"kills": 0, "strength": 0, "fired": false}
	if not bool(result["fired"]):
		return {"kills": 0, "strength": 0, "fired": false}
	var strength: int = int(result["strength"])
	var kills: int = int(result["kills"])
	if g.tactical_audio != null and (not g._is_hostile(ship) or g._detected_ship(ship)):
		g.tactical_audio.play("ecm_hum", Vector2(ship["pos"]), clampf(0.75 + float(kills) * 0.05, 0.75, 1.15))
	var decoy_note: String = ""
	var decoy_mount: String = ""
	if int(result["decoy_shift"]) > 0:
		var dm: String = str(result["decoy_mount"])
		var shift: int = int(result["decoy_shift"])
		decoy_note = " A %s decoy (+%d) is spent." % [dm.replace("_", " "), shift]
		decoy_mount = dm
		g._record_event("decoy_spent", {"ship_id": str(ship["id"]), "mount": dm, "shift": shift})
	g.ecm_effects.append({"ship": ship, "age": 0.0, "duration": 0.8, "strength": strength})
	g.light_show_ops._fx_ecm_show(ship, strength, kills, from_point, str(result["side"]) == "wedge", decoy_mount)
	g._record_event("ecm_fire", {"ship_id": str(ship["id"]), "strength": strength, "kills": kills})
	var sat_n: int = int(result.get("saturated", 0))
	var sat_note: String = " (-%d sat)" % sat_n if sat_n > 0 else ""
	var foul_note: String = " [EW fouled %d]" % ew_foul_ecm if (ew_foul_ecm < 0 and str(result["side"]) != "wedge") else ""
	if ew_mode_ecm != 0 and str(result["side"]) != "wedge":
		foul_note += " [EW Jam +%d]" % ew_mode_ecm if ew_mode_ecm > 0 else " [Burn-Thru %d]" % ew_mode_ecm
	if umbrella_ecm > 0 and str(result["side"]) != "wedge":
		foul_note += " [Escort Jam +%d]" % umbrella_ecm
	if whiteout_ecm > 0 and str(result["side"]) != "wedge":
		foul_note += " [Whiteout +%d]" % whiteout_ecm
	if burn_punch < 0 and str(result["side"]) != "wedge":
		foul_note += " [Burn-Thru Punch -1]"
	g._log("%s ECM engages at %s; %d missiles defeated.%s" % [
		g._shown_name(ship), "the wedge (+12)" if str(result["side"]) == "wedge" else "strength %d%s%s" % [strength, sat_note, foul_note], kills, decoy_note])
	return {"kills": kills, "strength": strength, "fired": true}


func _fire_point_defense(ship: Dictionary, missiles_n: int, mql: int, on_wedge: bool = false, from_point = null, silent_if_busy: bool = false, power_fraction: float = 1.0, closing_speed: float = 0.0) -> Dictionary:
	if missiles_n <= 0 or power_fraction <= 0.0 or not bool(ship.get("alive", false)) or bool(ship.get("destroyed", false)) or bool(ship.get("hulked", false)) or bool(ship.get("struck", false)) or bool(ship.get("going_critical", false)):
		return {"kills": 0, "boxes": 0, "power": 0.0, "mount": "", "fraction": 0.0}
	var tech_pd: float = float((ship.get("strategic_tech", {}) as Dictionary).get("pd_mod", 0.0))
	var adm_pd: float = maxf(0.0, float(g.strategic_bridge_ops._active_admiral_for(ship).get("pd_bonus", 0.0)))
	var flag_aura_pd: Dictionary = g._flagship_aura_for(ship)
	var flag_pd: float = float(flag_aura_pd.get("pd_bonus", 0.0)) if bool(flag_aura_pd.get("active", false)) else 0.0
	var cmd_pd: float = float(g._active_command_moment(ship).get("pd_mod", 0.0))
	var extra_pd: float = OfficerTraitsType.ato_pd_mod(ship) + tech_pd + adm_pd + flag_pd + cmd_pd
	var ew_fouled: bool = g._sensors_fouled(ship)
	if ew_fouled:
		var pd_m_prev: String = DefenseResolverType.pd_mount_for(ship, from_point, on_wedge)
		var base_pd_p: float = DefenseResolverType.mount_pd_power(ship, pd_m_prev, g._grade(ship, "ATO"))
		if base_pd_p > 0.0:
			extra_pd -= maxf(0.0, base_pd_p + extra_pd) * (1.0 - MissileTypesType.EW_FOUL_PD_MULT)
	# Build 226: High closing speed shortens point-defense tracking windows (up to -35%).
	var pd_closure_mult := 1.0 if closing_speed <= 6.0 else clampf(1.0 - (closing_speed - 6.0) * 0.035, 0.65, 1.0)
	var ato_oc: bool = g.EngineeringOpsType.ato_pd_overcharge_active(ship, float(g.game_time))
	var eff_power_fraction := power_fraction * pd_closure_mult * (1.8 if ato_oc else 1.0)
	var pd_cd_eff: float = float(g.PD_COOLDOWN) * (2.0 if ato_oc else 1.0)
	var result: Dictionary = DefenseResolverType.resolve_point_defense(ship, missiles_n, mql, g.game_time, g.active_rows, g.damage_rng, on_wedge, pd_cd_eff, g._grade(ship, "ATO"), g._alert_mod(ship), from_point, eff_power_fraction, extra_pd)
	var boxes: int = int(result["boxes"])
	var mount: String = str(result.get("mount", ""))
	if boxes <= 0:
		if not silent_if_busy:
			var mlabel: String = mount.replace("_", " ") if mount != "" else "facing"
			g._log("%s %s point defense cannot engage (cooling down or destroyed)." % [g._shown_name(ship), mlabel])
		return {"kills": 0, "boxes": 0, "power": 0.0, "mount": mount, "fraction": 0.0}
	if ato_oc:
		ship["oc_ato_charges"] = maxi(0, int(ship.get("oc_ato_charges", 0)) - 1)
	var kills: int = int(result["kills"])
	var power: float = float(result["power"])
	var frac: float = float(result.get("fraction", 1.0))
	if g.tactical_audio != null and (not g._is_hostile(ship) or g._detected_ship(ship)):
		g.tactical_audio.play("pd_chatter", Vector2(ship["pos"]), clampf(0.78 + float(boxes) * 0.08, 0.78, 1.30))
	var pd_seed: int = int(floor(float(g.game_time) * 100.0)) + boxes * 31 + kills * 7
	g.pd_effects.append({"ship": ship, "age": 0.0, "duration": 0.75, "shots": boxes, "kills": kills, "salvo_n": missiles_n, "seed": pd_seed, "target_pos": from_point})
	g.light_show_ops._fx_pd_show(ship, boxes, kills, from_point)
	g._record_event("point_defense_fire", {"ship_id": str(ship["id"]), "boxes": boxes, "power": power, "kills": kills, "mount": mount, "share": roundi(frac * 100.0)})
	if not silent_if_busy:
		var share_note: String = " (%d%% array)" % roundi(frac * 100.0) if frac < 0.99 else ""
		var foul_pd: String = " [EW fouled -30%]" if ew_fouled else ""
		if ato_oc:
			foul_pd += " [PD OVERCHARGE x1.8]"
		if pd_closure_mult < 0.99:
			foul_pd += " [high closure -%d%%]" % roundi((1.0 - pd_closure_mult) * 100.0)
		g._log("%s %s point defense fires%s (power %.2f%s); %d missiles destroyed. Cooldown %.1f s." % [
			g._shown_name(ship), mount.replace("_", " "), share_note, power, foul_pd, kills, pd_cd_eff])
	return {"kills": kills, "boxes": boxes, "power": power, "mount": mount, "fraction": frac}


# Build 91 (owner): allied ships that are not the target of a salvo and not under immediate threat
# themselves fire point defense at enemy salvos passing within SCREEN_PD_RANGE hexes.
func _screen_passing_salvo(m: Dictionary) -> void:
	if bool(m["dead"]) or int(m["n"]) <= 0:
		return
	var target: Dictionary = m["target"]
	if target.is_empty() or not bool(target.get("alive", false)) or bool(target.get("destroyed", false)) or bool(target.get("hulked", false)) or bool(target.get("struck", false)) or bool(target.get("going_critical", false)):
		return
	var tid: String = str(target.get("id", ""))
	var target_hostile: bool = g._is_hostile(target)
	if not target_hostile and not m.has("detected_at"):
		return
	var mpos: Vector2 = Vector2(m["pos"])
	var screened_by: Dictionary = m.get("screen_pd_by", {})
	var sgrid: SpatialGridType = g.spatial_grid_hostile if target_hostile else g.spatial_grid_friendly
	var screen_candidates: Array = sgrid.query_radius(mpos, g.SCREEN_PD_RANGE) if sgrid.size() > 0 else g._allies_of(target)
	for ally in screen_candidates:
		if bool(m["dead"]) or int(m["n"]) <= 0:
			break
		var aid: String = str(ally["id"])
		if aid == tid or not bool(ally["alive"]) or bool(ally.get("destroyed", false)) or bool(ally.get("hulked", false)) or bool(ally.get("going_critical", false)) or screened_by.has(aid):
			continue
		if not StealthType.defenses_on(ally, g.game_time) or g._alert(ally) == "ease":
			continue
		var dist: float = mpos.distance_to(Vector2(ally["pos"]))
		if dist > g.SCREEN_PD_RANGE:
			continue
		if DamageResolverType.is_wedge_hit(ally, mpos):
			continue
		if g._ship_under_threat(ally, g.SCREEN_SELF_THREAT_RANGE):
			continue
		var r: Dictionary = _fire_point_defense(ally, int(m["n"]), int(m["mql"]), false, mpos, true)
		if int(r["boxes"]) <= 0:
			continue
		screened_by[aid] = true
		m["screen_pd_by"] = screened_by
		var kills: int = int(r["kills"])
		m["n"] = maxi(0, int(m["n"]) - kills)
		if kills > 0:
			m["screen_pd_kills"] = int(m.get("screen_pd_kills", 0)) + kills
		g.wardroom_campaign_ops._xp(ally, "ATO", kills)
		var mlabel: String = str(r.get("mount", "")).replace("_", " ")
		g._log("[color=#9fd8ff]%s screens %s: %s PD engages passing salvo #%d (%.1f hexes, power %.2f); %d destroyed (%d left).[/color]" % [
			g._shown_name(ally), g._shown_name(target), mlabel, int(m["id"]), dist, float(r["power"]), kills, int(m["n"])])
		if int(m["n"]) <= 0:
			m["dead"] = true
			g._record_event("salvo_destroyed", {"salvo_id": int(m["id"]), "stage": "screen_pd"})
			g.flash.append({"pos": mpos, "text": "screened!", "age": 0.0})
			var s_init: int = maxi(1, int(m.get("n_initial", kills)))
			var s_cm_k: int = int(m.get("cm_kills", 0))
			var s_pd_k: int = int(m.get("screen_pd_kills", kills))
			var s_cm_part: String = ("CM -%d · " % s_cm_k) if s_cm_k > 0 else ""
			g._log("[color=#80ff99]Salvo #%d destroyed by %s's screening point defense (%d launched: %sScreen PD -%d => 0 hits, 100%% intercepted)![/color]" % [int(m["id"]), g._shown_name(ally), s_init, s_cm_part, s_pd_k])
