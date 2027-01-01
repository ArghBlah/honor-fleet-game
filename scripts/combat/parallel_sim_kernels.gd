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
