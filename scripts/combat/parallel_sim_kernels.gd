class_name ParallelSimKernels
extends RefCounted
# Build 409: Thread-safe WorkerThreadPool batch kernels for 24v24+ tactical simulation hot loops.
# All worker callbacks read strictly from contiguous Packed*Arrays and write strictly to their own
# disjoint output index (zero shared Dictionary/Array mutations, zero SceneTree/RNG/audio access).

const PARALLEL_THRESHOLD := 16
const MISSILE_TURN_TIME_90 := 3.0
const IMPACT_DISTANCE := 0.6

# --- Salvo kinematics scratch buffers (reused across ticks to avoid GC churn) ---
var _s_in_pos: PackedVector2Array = PackedVector2Array()
var _s_in_vel: PackedVector2Array = PackedVector2Array()
var _s_in_drift: PackedVector2Array = PackedVector2Array()
var _s_in_tgt_pos: PackedVector2Array = PackedVector2Array()
var _s_in_tgt_vel: PackedVector2Array = PackedVector2Array()
var _s_in_act_time: PackedFloat32Array = PackedFloat32Array()
var _s_in_pwr_rem: PackedFloat32Array = PackedFloat32Array()
var _s_in_flags: PackedByteArray = PackedByteArray()

var s_out_pos: PackedVector2Array = PackedVector2Array()
var s_out_vel: PackedVector2Array = PackedVector2Array()
var s_out_pwr_rem: PackedFloat32Array = PackedFloat32Array()
var s_out_dist: PackedFloat32Array = PackedFloat32Array()
var s_out_flags: PackedByteArray = PackedByteArray()

var _s_game_time: float = 0.0
var _s_dt: float = 0.0
var _s_drive_speed: float = 12.0
var _s_turn_step: float = 0.0
var _s_impact_dist: float = IMPACT_DISTANCE

# --- Salvo sensor detection scratch buffers ---
var _d_f_obs_pos: PackedVector2Array = PackedVector2Array()
var _d_h_obs_pos: PackedVector2Array = PackedVector2Array()
var _d_m_pos: PackedVector2Array = PackedVector2Array()
var _d_m_r_sq: PackedFloat32Array = PackedFloat32Array()
var _d_m_side: PackedByteArray = PackedByteArray()
var d_out_detected: PackedByteArray = PackedByteArray()

# --- Countermissile kinematics scratch buffers ---
var _c_in_pos: PackedVector2Array = PackedVector2Array()
var _c_in_vel: PackedVector2Array = PackedVector2Array()
var _c_in_tgt_pos: PackedVector2Array = PackedVector2Array()
var c_out_pos: PackedVector2Array = PackedVector2Array()
var c_out_vel: PackedVector2Array = PackedVector2Array()
var c_out_intercept: PackedByteArray = PackedByteArray()
var _c_dt: float = 0.0
var _c_speed: float = 20.0
var _c_intercept_sq: float = 1.0

# --- Build 423 (Phase 3): Parallel ship-to-ship passive detection buffers ---
var sd_w_pos: PackedVector2Array = PackedVector2Array()
var sd_w_mult: PackedFloat32Array = PackedFloat32Array()
var sd_w_scout: PackedByteArray = PackedByteArray()
var sd_t_pos: PackedVector2Array = PackedVector2Array()
var sd_t_base_r: PackedFloat32Array = PackedFloat32Array()
var sd_t_stealth: PackedByteArray = PackedByteArray()
var sd_t_alive: PackedByteArray = PackedByteArray()
var sd_out_in_range: PackedByteArray = PackedByteArray()
var sd_occ_pos: PackedVector2Array = PackedVector2Array()
var sd_occ_r2: PackedFloat32Array = PackedFloat32Array()
var _sd_occ_count: int = 0
var _sd_w_count: int = 0
var _sd_scout_pen: float = 1.15


func prepare_salvos(count: int, game_time: float, dt: float, drive_speed: float, impact_dist: float = IMPACT_DISTANCE) -> void:
	_s_game_time = game_time
	_s_dt = dt
	_s_drive_speed = maxf(0.001, drive_speed)
	_s_turn_step = ((_s_drive_speed * sqrt(2.0)) / MISSILE_TURN_TIME_90) * dt
	_s_impact_dist = impact_dist
	if _s_in_pos.size() < count:
		_s_in_pos.resize(count)
		_s_in_vel.resize(count)
		_s_in_drift.resize(count)
		_s_in_tgt_pos.resize(count)
		_s_in_tgt_vel.resize(count)
		_s_in_act_time.resize(count)
		_s_in_pwr_rem.resize(count)
		_s_in_flags.resize(count)
		s_out_pos.resize(count)
		s_out_vel.resize(count)
		s_out_pwr_rem.resize(count)
		s_out_dist.resize(count)
		s_out_flags.resize(count)


func set_salvo_input(idx: int, pos: Vector2, vel: Vector2, drift: Vector2, tgt_pos: Vector2, tgt_vel: Vector2, act_time: float, pwr_rem: float, powered: bool, drive_exhausted: bool) -> void:
	_s_in_pos[idx] = pos
	_s_in_vel[idx] = vel
	_s_in_drift[idx] = drift
	_s_in_tgt_pos[idx] = tgt_pos
	_s_in_tgt_vel[idx] = tgt_vel
	_s_in_act_time[idx] = act_time
	_s_in_pwr_rem[idx] = pwr_rem
	_s_in_flags[idx] = (1 if powered else 0) | (2 if drive_exhausted else 0)


func run_salvos(count: int) -> void:
	if count <= 0:
		return
	if count >= PARALLEL_THRESHOLD:
		var tid: int = WorkerThreadPool.add_group_task(Callable(self, "_kernel_step_salvo"), count, -1, true, "HF_StepSalvos")
		WorkerThreadPool.wait_for_group_task_completion(tid)
	else:
		for i in range(count):
			_kernel_step_salvo(i)


func _kernel_step_salvo(i: int) -> void:
	var pos: Vector2 = _s_in_pos[i]
	var vel: Vector2 = _s_in_vel[i]
	var drift: Vector2 = _s_in_drift[i]
	var tgt_pos: Vector2 = _s_in_tgt_pos[i]
	var tgt_vel: Vector2 = _s_in_tgt_vel[i]
	var pwr_rem: float = _s_in_pwr_rem[i]
	var flags: int = int(_s_in_flags[i])
	var powered: bool = (flags & 1) != 0
	var drive_ex: bool = (flags & 2) != 0
	var dt: float = _s_dt
	var drive_spd: float = _s_drive_speed
	var imp_d: float = _s_impact_dist
	var activated: bool = false
	var exhausted: bool = false
	var impact: bool = false

	if not powered:
		pos = pos + vel * dt
		if not drive_ex and _s_game_time >= _s_in_act_time[i]:
			powered = true
			var act_delta: Vector2 = tgt_pos - pos
			var act_dir: Vector2 = act_delta.normalized() if act_delta.length_squared() > 1e-6 else (vel.normalized() if vel.length_squared() > 1e-6 else Vector2.RIGHT)
			vel = drift + act_dir * drive_spd
			activated = true
		var post_dist: float = pos.distance_to(tgt_pos)
		if drive_ex and post_dist < imp_d:
			impact = true
		s_out_pos[i] = pos
		s_out_vel[i] = vel
		s_out_pwr_rem[i] = pwr_rem
		s_out_dist[i] = post_dist
		s_out_flags[i] = (1 if powered else 0) | (2 if drive_ex else 0) | (4 if activated else 0) | (16 if impact else 0)
		return

	var dist: float = pos.distance_to(tgt_pos)
	pwr_rem = maxf(0.0, pwr_rem - dt)
	if pwr_rem <= 0.0 and dist >= imp_d:
		powered = false
		drive_ex = true
		exhausted = true
		pos = pos + vel * dt
		s_out_pos[i] = pos
		s_out_vel[i] = vel
		s_out_pwr_rem[i] = pwr_rem
		s_out_dist[i] = dist
		s_out_flags[i] = (2 if drive_ex else 0) | (8 if exhausted else 0)
		return
	if dist < imp_d:
		s_out_pos[i] = pos
		s_out_vel[i] = vel
		s_out_pwr_rem[i] = pwr_rem
		s_out_dist[i] = dist
		s_out_flags[i] = (1 if powered else 0) | 16
		return

	var t_go: float = dist / drive_spd
	var aim: Vector2 = tgt_pos + tgt_vel * t_go
	var aim_delta: Vector2 = aim - pos
	var aim_dir: Vector2 = aim_delta.normalized() if aim_delta.length_squared() > 1e-6 else Vector2.RIGHT
	var desired_vel: Vector2 = drift + aim_dir * drive_spd
	if vel.length_squared() <= 1e-4:
		vel = desired_vel
	else:
		vel = vel.move_toward(desired_vel, _s_turn_step)
	pos = pos + vel * dt
	s_out_pos[i] = pos
	s_out_vel[i] = vel
	s_out_pwr_rem[i] = pwr_rem
	s_out_dist[i] = dist
	s_out_flags[i] = 1


func prepare_salvo_detection(f_obs: PackedVector2Array, h_obs: PackedVector2Array, count: int) -> void:
	_d_f_obs_pos = f_obs
	_d_h_obs_pos = h_obs
	if _d_m_pos.size() < count:
		_d_m_pos.resize(count)
		_d_m_r_sq.resize(count)
		_d_m_side.resize(count)
		d_out_detected.resize(count)


func set_salvo_detection_input(idx: int, pos: Vector2, det_r_sq: float, watcher_is_friendly: bool) -> void:
	_d_m_pos[idx] = pos
	_d_m_r_sq[idx] = det_r_sq
	_d_m_side[idx] = 0 if watcher_is_friendly else 1


func run_salvo_detection(count: int) -> void:
	if count <= 0:
		return
	if count >= PARALLEL_THRESHOLD:
		var tid: int = WorkerThreadPool.add_group_task(Callable(self, "_kernel_detect_salvo"), count, -1, true, "HF_DetectSalvos")
		WorkerThreadPool.wait_for_group_task_completion(tid)
	else:
		for i in range(count):
			_kernel_detect_salvo(i)


func _kernel_detect_salvo(i: int) -> void:
	var m_pos: Vector2 = _d_m_pos[i]
	var r_sq: float = _d_m_r_sq[i]
	var obs_arr: PackedVector2Array = _d_f_obs_pos if int(_d_m_side[i]) == 0 else _d_h_obs_pos
	var n_obs: int = obs_arr.size()
	var found: int = 0
	for k in range(n_obs):
		if m_pos.distance_squared_to(obs_arr[k]) <= r_sq:
			found = 1
			break
	d_out_detected[i] = found


func prepare_cms(count: int, dt: float, cm_speed: float, cm_intercept: float) -> void:
	_c_dt = dt
	_c_speed = cm_speed
	_c_intercept_sq = cm_intercept * cm_intercept
	if _c_in_pos.size() < count:
		_c_in_pos.resize(count)
		_c_in_vel.resize(count)
		_c_in_tgt_pos.resize(count)
		c_out_pos.resize(count)
		c_out_vel.resize(count)
		c_out_intercept.resize(count)


func set_cm_input(idx: int, cm_pos: Vector2, cm_vel: Vector2, salvo_pos: Vector2) -> void:
	_c_in_pos[idx] = cm_pos
	_c_in_vel[idx] = cm_vel
	_c_in_tgt_pos[idx] = salvo_pos


func run_cms(count: int) -> void:
	if count <= 0:
		return
	if count >= PARALLEL_THRESHOLD:
		var tid: int = WorkerThreadPool.add_group_task(Callable(self, "_kernel_step_cm"), count, -1, true, "HF_StepCMs")
		WorkerThreadPool.wait_for_group_task_completion(tid)
	else:
		for i in range(count):
			_kernel_step_cm(i)


func _kernel_step_cm(i: int) -> void:
	var cm_pos: Vector2 = _c_in_pos[i]
	var cm_vel: Vector2 = _c_in_vel[i]
	var tgt_pos: Vector2 = _c_in_tgt_pos[i]
	var delta: Vector2 = tgt_pos - cm_pos
	var d_sq: float = delta.length_squared()
	if d_sq <= _c_intercept_sq:
		c_out_pos[i] = cm_pos
		c_out_vel[i] = cm_vel
		c_out_intercept[i] = 1
		return
	var cm_dir: Vector2 = delta / sqrt(d_sq) if d_sq > 1e-6 else (cm_vel.normalized() if cm_vel.length_squared() > 1e-6 else Vector2.RIGHT)
	var new_vel: Vector2 = cm_dir * _c_speed
	c_out_vel[i] = new_vel
	c_out_pos[i] = cm_pos + new_vel * _c_dt
	c_out_intercept[i] = 0


func prepare_ship_detection(w_count: int, t_count: int, scout_stealth_pen: float) -> void:
	_sd_w_count = w_count
	_sd_scout_pen = scout_stealth_pen
	if sd_w_pos.size() < w_count:
		sd_w_pos.resize(w_count)
		sd_w_mult.resize(w_count)
		sd_w_scout.resize(w_count)
	if sd_t_pos.size() < t_count:
		sd_t_pos.resize(t_count)
		sd_t_base_r.resize(t_count)
		sd_t_stealth.resize(t_count)
		sd_t_alive.resize(t_count)
	var needed: int = w_count * t_count
	if sd_out_in_range.size() < needed:
		sd_out_in_range.resize(needed)


func set_ship_detection_occluders(occluders: Array) -> void:
	var n: int = occluders.size()
	_sd_occ_count = n
	if n <= 0:
		return
	if sd_occ_pos.size() < n:
		sd_occ_pos.resize(n)
		sd_occ_r2.resize(n)
	for i in range(n):
		var occ: Dictionary = occluders[i] as Dictionary
		sd_occ_pos[i] = Vector2(occ["pos"])
		var r: float = float(occ["radius"]) * 0.94
		sd_occ_r2[i] = r * r


func run_ship_detection(t_count: int) -> void:
	if t_count <= 0 or _sd_w_count <= 0:
		return
	if t_count >= PARALLEL_THRESHOLD:
		var tid: int = WorkerThreadPool.add_group_task(Callable(self, "_kernel_detect_ship"), t_count, -1, true, "HF_DetectShips")
		WorkerThreadPool.wait_for_group_task_completion(tid)
	else:
		for i in range(t_count):
			_kernel_detect_ship(i)


func _kernel_detect_ship(ti: int) -> void:
	var w_n: int = _sd_w_count
	var row_base: int = ti * w_n
	if int(sd_t_alive[ti]) == 0:
		for wi in range(w_n):
			sd_out_in_range[row_base + wi] = 0
		return
	var tp: Vector2 = sd_t_pos[ti]
	var base_r: float = sd_t_base_r[ti]
	var t_st: bool = int(sd_t_stealth[ti]) != 0
	var spen: float = _sd_scout_pen
	var occ_n: int = _sd_occ_count
	for wi in range(w_n):
		var eff_r: float = base_r * sd_w_mult[wi]
		if t_st and int(sd_w_scout[wi]) != 0:
			eff_r *= spen
		var wp: Vector2 = sd_w_pos[wi]
		if tp.distance_squared_to(wp) > eff_r * eff_r:
			sd_out_in_range[row_base + wi] = 0
			continue
		if occ_n > 0:
			var seg: Vector2 = tp - wp
			var seg_len2: float = seg.length_squared()
			if seg_len2 > 0.0001:
				var blocked: bool = false
				for oi in range(occ_n):
					var c: Vector2 = sd_occ_pos[oi]
					var r2: float = sd_occ_r2[oi]
					if wp.distance_squared_to(c) <= r2 or tp.distance_squared_to(c) <= r2:
						continue
					var t_p: float = clampf((c - wp).dot(seg) / seg_len2, 0.0, 1.0)
					if (wp + seg * t_p).distance_squared_to(c) < r2:
						blocked = true
						break
				if blocked:
					sd_out_in_range[row_base + wi] = 0
					continue
		sd_out_in_range[row_base + wi] = 1
