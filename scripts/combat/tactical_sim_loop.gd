class_name TacticalSimLoop
extends RefCounted

# Build 419 (Packet 20): Extracted from scripts/playtest.gd.
# Owns fixed-timestep battle execution stepping, cycle-end periodic hooks,
# and continuous-mode plan-pause transitions.

const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const QShipOpsType = preload("res://scripts/combat/qship_ops.gd")

signal cycle_periodic_ticked(turn_number: int)
signal continuous_plan_paused(reason: String, turn_number: int)

const MAX_STEPS_PER_FRAME: int = 24

var p: Node


func _init(playtest_node: Node) -> void:
	p = playtest_node


func step_frame_exec(delta: float) -> void:
	if p == null:
		return
	if bool(p.replay_mode):
		p._sim_interp_alpha = 1.0
		if p.vector_vfx != null:
			p.vector_vfx.step(delta, 0.0, false)
		if bool(p.replay_playing):
			p._set_replay_time(float(p.replay_time) + delta * float(p.replay_speed))
			p.queue_redraw()
		return
	if str(p.state) != "exec":
		p._sim_interp_alpha = 1.0
		if p.sim_store != null:
			p.sim_store.snap_prev_to_current(p.fleet, p.missiles, p.cms, p.pod_ops)
		if p.vector_vfx != null:
			p.vector_vfx.step(delta, 0.0, false)
		return
	# Build 401 (Packet 08): Dramatic real-time micro-hitstop on onscreen capital detonations
	if float(p._hitstop_left) > 0.0:
		p._hitstop_left = maxf(0.0, float(p._hitstop_left) - minf(delta, 0.05))
		if p.vector_vfx != null:
			p.vector_vfx.step(delta, 0.0, false)
		p.queue_redraw()
		return
	var sim_step: float = float(p.SIM_STEP)
	var time_scale: float = float(p.TIME_SCALE)
	var exec_dt: float = minf(delta, 0.1) * time_scale * float(p.sim_speed)
	p._sim_accum = minf(float(p._sim_accum) + exec_dt, sim_step * 32.0)
	var frame_sim_start: int = Time.get_ticks_usec()
	var steps_run: int = 0
	var budget_us: int = int(p.FRAME_SIM_BUDGET_US)
	while float(p._sim_accum) >= sim_step and str(p.state) == "exec" and steps_run < MAX_STEPS_PER_FRAME:
		if steps_run > 0 and Time.get_ticks_usec() - frame_sim_start >= budget_us:
			break
		var step_start: int = Time.get_ticks_usec()
		if p.sim_store != null:
			p.sim_store.capture_prev_transforms(p.fleet, p.missiles, p.cms, p.pod_ops)
		p._step(sim_step)
		p.perf_sim_ms = lerpf(float(p.perf_sim_ms), float(Time.get_ticks_usec() - step_start) / 1000.0, 0.1)
		p._sim_accum = float(p._sim_accum) - sim_step
		steps_run += 1
	p._sim_interp_alpha = clampf(float(p._sim_accum) / maxf(0.0001, sim_step), 0.0, 1.0) if str(p.state) == "exec" else 1.0
	var actual_exec_dt: float = float(steps_run) * sim_step
	var vfx_dt: float = actual_exec_dt / maxf(0.001, time_scale)
	if p.vector_vfx != null:
		p.vector_vfx.step(delta, vfx_dt, str(p.state) == "exec")
	if actual_exec_dt > 0.0:
		p._step_timed_effects(p.flash, actual_exec_dt, 2.5)
		p._step_timed_effects(p.ew_burst_effects, vfx_dt)
		p._step_timed_effects(p.shimmer_effects, vfx_dt)
		p._step_timed_effects(p.explosion_effects, vfx_dt)
		p._step_timed_effects(p.beam_effects, vfx_dt)
		p._step_timed_effects(p.laser_head_effects, vfx_dt)
		p._step_timed_effects(p.ecm_effects, vfx_dt)
		p._step_timed_effects(p.pd_effects, vfx_dt)
		p.light_show_ops._fx_step(vfx_dt)
		if p.showcase_director != null and p.showcase_director.is_active():
			var sc_tick: String = p.showcase_director.tick_guidance(p, vfx_dt)
			if sc_tick == "pause_beat":
				p.state = "pause"
				if p.showcase_overlay != null:
					p.showcase_overlay.sync(p.showcase_director.status(), float(p.sim_speed))
				p._update_status()
	p._flush_log()
	p.queue_redraw()


func run_cycle_end_periodic(elapsed: float) -> void:
	if p == null:
		return
	var cycle_secs: float = float(p.CYCLE_SECONDS)
	p._continuous_periodic_accum = float(p._continuous_periodic_accum) + maxf(0.0, elapsed)
	while float(p._continuous_periodic_accum) >= cycle_secs - 0.001:
		p._continuous_periodic_accum = maxf(0.0, float(p._continuous_periodic_accum) - cycle_secs)
		for s in p.fleet:
			p.engineering_ops._resolve_overthrust_burnout(s)
			p.damage_control_ops._damage_control(s)
			p._update_stamina(s)
		if p.pod_ops != null:
			p.pod_ops.on_cycle_end(cycle_secs)
		QShipOpsType.tick_cycle_end(p.fleet)
		if p.mutiny_ops != null:
			p.mutiny_ops.tick_cycle_end()
		for s in p.hostiles:
			p.strike_ops._ai_consider_surrender(s)
		p.strike_ops._ai_consider_fleet_surrender()
		if GameSettingsType.is_continuous_mode():
			p._escort_checks()
			p._last_escort_check_gt = float(p.game_time)
		if p.scenario_rt != null:
			p.scenario_rt.on_cycle_end()
		cycle_periodic_ticked.emit(int(p.turn))


func enter_continuous_plan_pause(reason: String = "Manual pause") -> void:
	if p == null:
		return
	if bool(p.replay_mode) or (str(p.state) != "exec" and str(p.state) != "pause"):
		return
	var cycle_secs: float = float(p.CYCLE_SECONDS)
	var elapsed: float = clampf(float(p.cycle_t), 0.0, cycle_secs)
	if p.cycle_event_log != null and not bool(p.cycle_event_log.sealed):
		p.cycle_event_log.duration = maxf(0.1, elapsed)
		p.cycle_event_log.finish(p._battle_snapshot())
		if elapsed >= 0.25:
			p.replay_history.append(p.cycle_event_log)
			if p.replay_ops != null:
				p.replay_ops.cache_sealed_cycle(p.cycle_event_log)
			if p.replay_history.size() > 40:
				p.replay_history.remove_at(0)
				if p.replay_cycle_option != null and p.replay_cycle_option.item_count > 0:
					p.replay_cycle_option.remove_item(0)
			if p.replay_cycle_option != null:
				if p.replay_cycle_option.item_count == 0:
					p.replay_cycle_option.clear()
				p.replay_cycle_option.add_item("Cycle %d (%.1fs)" % [int(p.cycle_event_log.cycle_number), elapsed])
				p.replay_cycle_option.select(p.replay_cycle_option.item_count - 1)
				p.replay_cycle_option.disabled = false
	var carry: Array = []
	var q_eps: float = float(p.QUEUE_EPSILON)
	for q in p.queue:
		var qt: float = float(q.get("t", 0.0))
		if qt > elapsed - q_eps:
			q["t"] = maxf(0.0, qt - elapsed)
			carry.append(q)
	p.queue = carry
	run_cycle_end_periodic(elapsed)
	if bool(p.battle_end_pending):
		p._end_game()
		return
	p._sim_accum = 0.0
	p._sim_interp_alpha = 1.0
	if p.sim_store != null:
		p.sim_store.snap_prev_to_current(p.fleet, p.missiles, p.cms, p.pod_ops)
	p.state = "plan"
	p.pause_reason = reason
	p.turn = int(p.turn) + 1
	p.cycle_t = 0.0
	if p.time_slider != null:
		p.time_slider.value = 0.0
	p._sync_launch_spin(p._current_launch_capacity(), bool(p.launch_spin_auto_full))
	if p.tactical_audio != null:
		p.tactical_audio.play("ui_click")
	p._update_status()
	p.queue_redraw()
	continuous_plan_paused.emit(reason, int(p.turn))
