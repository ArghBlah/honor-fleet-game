class_name TacticalSimStore
extends RefCounted

# Phase 3 (Build 423): Data-Oriented Structure-of-Arrays (SoA) simulation store
# with contiguous flat ring buffers for ship contrails and missile/CM wakes,
# plus previous-tick transform snapshots for smooth 60 FPS interpolation over
# a 20 Hz (0.05s) fixed simulation tick.
# Pure RefCounted: zero SceneTree/Control dependencies.
# All Packed*Arrays are mutated directly on self to prevent Godot 4 CoW aliasing.

const BeamOpsType = preload("res://scripts/combat/beam_ops.gd")

const TRAIL_CAP: int = 80
const TR_DARK: int = 0
const TR_DRIVE: int = 1
const TR_COAST: int = 2
const TR_OVERTHRUST: int = 3

const MSL_TRAIL_CAP: int = 24
const INITIAL_SHIP_CAP: int = 128
const INITIAL_ORD_CAP: int = 512

# --- Contiguous ship SoA columns ---
var ship_count: int = 0
var ship_cap: int = 0
var ship_ids: PackedStringArray = PackedStringArray()
var ship_idx_by_id: Dictionary = {}
var ship_pos: PackedVector2Array = PackedVector2Array()
var ship_prev_pos: PackedVector2Array = PackedVector2Array()
var ship_vel: PackedVector2Array = PackedVector2Array()
var ship_facing: PackedFloat32Array = PackedFloat32Array()
var ship_prev_facing: PackedFloat32Array = PackedFloat32Array()
var ship_beam_reach: PackedInt32Array = PackedInt32Array()
var ship_world_hl: PackedFloat32Array = PackedFloat32Array()
var ship_tons: PackedFloat32Array = PackedFloat32Array()

# --- Flat ship contrail ring buffers (size = ship_cap * TRAIL_CAP) ---
var trail_pos: PackedVector2Array = PackedVector2Array()
var trail_t: PackedFloat32Array = PackedFloat32Array()
var trail_w: PackedFloat32Array = PackedFloat32Array()
var trail_state: PackedByteArray = PackedByteArray()
var trail_head: PackedInt32Array = PackedInt32Array()
var trail_count: PackedInt32Array = PackedInt32Array()

# --- Flat ordnance (salvo / CM / fading wake) ring buffers ---
var ord_cap: int = 0
var ord_trail_pos: PackedVector2Array = PackedVector2Array()
var ord_trail_t: PackedFloat32Array = PackedFloat32Array()
var ord_trail_head: PackedInt32Array = PackedInt32Array()
var ord_trail_count: PackedInt32Array = PackedInt32Array()
var _ord_free_slots: PackedInt32Array = PackedInt32Array()
var _ord_free_top: int = 0


func _init() -> void:
	ensure_capacity(INITIAL_SHIP_CAP)
	_ensure_ord_capacity(INITIAL_ORD_CAP)


func reset() -> void:
	ship_count = 0
	ship_idx_by_id.clear()
	for i in range(ship_cap):
		trail_head[i] = 0
		trail_count[i] = 0
	# Rebuild free-list so all ordnance trail slots are available again.
	_ord_free_slots.resize(ord_cap)
	for oi in range(ord_cap):
		ord_trail_head[oi] = 0
		ord_trail_count[oi] = 0
		_ord_free_slots[oi] = ord_cap - 1 - oi
	_ord_free_top = ord_cap


func ensure_capacity(min_ships: int) -> void:
	if min_ships <= ship_cap:
		return
	var old_cap: int = ship_cap
	var new_cap: int = maxi(INITIAL_SHIP_CAP, old_cap * 2)
	while new_cap < min_ships:
		new_cap *= 2
	ship_ids.resize(new_cap)
	ship_pos.resize(new_cap)
	ship_prev_pos.resize(new_cap)
	ship_vel.resize(new_cap)
	ship_facing.resize(new_cap)
	ship_prev_facing.resize(new_cap)
	ship_beam_reach.resize(new_cap)
	ship_world_hl.resize(new_cap)
	ship_tons.resize(new_cap)
	trail_pos.resize(new_cap * TRAIL_CAP)
	trail_t.resize(new_cap * TRAIL_CAP)
	trail_w.resize(new_cap * TRAIL_CAP)
	trail_state.resize(new_cap * TRAIL_CAP)
	trail_head.resize(new_cap)
	trail_count.resize(new_cap)
	for i in range(old_cap, new_cap):
		trail_head[i] = 0
		trail_count[i] = 0
		ship_beam_reach[i] = 0
		ship_world_hl[i] = 0.42
		ship_tons[i] = 100000.0
	ship_cap = new_cap


func _ensure_ord_capacity(min_slots: int) -> void:
	if min_slots <= ord_cap:
		return
	var old_cap: int = ord_cap
	var new_cap: int = maxi(INITIAL_ORD_CAP, old_cap * 2)
	while new_cap < min_slots:
		new_cap *= 2
	ord_trail_pos.resize(new_cap * MSL_TRAIL_CAP)
	ord_trail_t.resize(new_cap * MSL_TRAIL_CAP)
	ord_trail_head.resize(new_cap)
	ord_trail_count.resize(new_cap)
	var extra: int = new_cap - old_cap
	var new_free_cap: int = _ord_free_top + extra
	if _ord_free_slots.size() < new_free_cap:
		_ord_free_slots.resize(new_free_cap)
	for oi in range(old_cap, new_cap):
		ord_trail_head[oi] = 0
		ord_trail_count[oi] = 0
		_ord_free_slots[_ord_free_top] = oi
		_ord_free_top += 1
	ord_cap = new_cap


func sync_ship_registry(fleet: Array, ship_tons_cb: Callable) -> void:
	var n: int = fleet.size()
	if n > ship_cap:
		ensure_capacity(n)
	for fi in range(n):
		var s: Dictionary = fleet[fi] as Dictionary
		var existing_i: int = int(s.get("_soa_i", -1))
		var sid: String = str(s.get("id", ""))
		if existing_i >= 0 and existing_i < ship_count and ship_ids[existing_i] == sid:
			continue
		if ship_idx_by_id.has(sid):
			var mapped_i: int = int(ship_idx_by_id[sid])
			s["_soa_i"] = mapped_i
			continue
		if ship_count >= ship_cap:
			ensure_capacity(ship_count + 32)
		var idx: int = ship_count
		ship_count += 1
		ship_ids[idx] = sid
		ship_idx_by_id[sid] = idx
		s["_soa_i"] = idx
		var p: Vector2 = Vector2(s.get("pos", Vector2.ZERO))
		var v: Vector2 = Vector2(s.get("vel", Vector2.ZERO))
		var f: float = float(s.get("facing", 0.0))
		ship_pos[idx] = p
		ship_prev_pos[idx] = p
		ship_vel[idx] = v
		ship_facing[idx] = f
		ship_prev_facing[idx] = f
		ship_beam_reach[idx] = BeamOpsType.beam_reach(s)
		var tons_v: float = float(ship_tons_cb.call(s)) if ship_tons_cb.is_valid() else float((s.get("data", {}) as Dictionary).get("tons", 100000.0))
		ship_tons[idx] = maxf(1.0, tons_v)
		ship_world_hl[idx] = clampf(pow(ship_tons[idx] / 100000.0, 0.28) * 0.42, 0.28, 1.35)
		trail_head[idx] = 0
		trail_count[idx] = 0


func capture_prev_transforms(fleet: Array, missiles: Array, cms: Array, pod_ops: RefCounted) -> void:
	for s_raw in fleet:
		var s: Dictionary = s_raw as Dictionary
		var si: int = int(s.get("_soa_i", -1))
		if si >= 0 and si < ship_count:
			ship_prev_pos[si] = Vector2(s.get("pos", Vector2.ZERO))
			ship_prev_facing[si] = float(s.get("facing", 0.0))
	for m_raw in missiles:
		var m: Dictionary = m_raw as Dictionary
		if not bool(m.get("dead", false)):
			m["_prev_pos"] = Vector2(m.get("pos", Vector2.ZERO))
	for c_raw in cms:
		var c: Dictionary = c_raw as Dictionary
		if not bool(c.get("dead", false)):
			c["_prev_pos"] = Vector2(c.get("pos", Vector2.ZERO))
	if pod_ops != null:
		var pods: Array = pod_ops.active_pods as Array
		for p_raw in pods:
			var pod: Dictionary = p_raw as Dictionary
			if not bool(pod.get("dead", false)):
				pod["_prev_pos"] = Vector2(pod.get("pos", Vector2.ZERO))


func sync_post_step(fleet: Array) -> void:
	for s_raw in fleet:
		var s: Dictionary = s_raw as Dictionary
		var si: int = int(s.get("_soa_i", -1))
		if si >= 0 and si < ship_count:
			ship_pos[si] = Vector2(s.get("pos", Vector2.ZERO))
			ship_vel[si] = Vector2(s.get("vel", Vector2.ZERO))
			ship_facing[si] = float(s.get("facing", 0.0))


func snap_prev_to_current(fleet: Array, missiles: Array, cms: Array, pod_ops: RefCounted) -> void:
	for s_raw in fleet:
		var s: Dictionary = s_raw as Dictionary
		var si: int = int(s.get("_soa_i", -1))
		if si >= 0 and si < ship_count:
			var sp: Vector2 = Vector2(s.get("pos", Vector2.ZERO))
			var sf: float = float(s.get("facing", 0.0))
			ship_pos[si] = sp
			ship_prev_pos[si] = sp
			ship_vel[si] = Vector2(s.get("vel", Vector2.ZERO))
			ship_facing[si] = sf
			ship_prev_facing[si] = sf
	for m_raw in missiles:
		var m: Dictionary = m_raw as Dictionary
		m["_prev_pos"] = Vector2(m.get("pos", Vector2.ZERO))
	for c_raw in cms:
		var c: Dictionary = c_raw as Dictionary
		c["_prev_pos"] = Vector2(c.get("pos", Vector2.ZERO))
	if pod_ops != null:
		var pods: Array = pod_ops.active_pods as Array
		for p_raw in pods:
			var pod: Dictionary = p_raw as Dictionary
			pod["_prev_pos"] = Vector2(pod.get("pos", Vector2.ZERO))


func interp_ship_pos(idx: int, alpha: float) -> Vector2:
	if idx < 0 or idx >= ship_count:
		return Vector2.ZERO
	if alpha >= 0.999:
		return ship_pos[idx]
	if alpha <= 0.001:
		return ship_prev_pos[idx]
	return ship_prev_pos[idx].lerp(ship_pos[idx], alpha)


func interp_ship_facing(idx: int, alpha: float) -> float:
	if idx < 0 or idx >= ship_count:
		return 0.0
	if alpha >= 0.999:
		return ship_facing[idx]
	if alpha <= 0.001:
		return ship_prev_facing[idx]
	return lerp_angle(ship_prev_facing[idx], ship_facing[idx], alpha)


func push_ship_trail(idx: int, pos: Vector2, width_mult: float, state_b: int, now_t: float) -> void:
	if idx < 0 or idx >= ship_cap:
		return
	var base: int = idx * TRAIL_CAP
	var cnt: int = trail_count[idx]
	var hd: int = trail_head[idx]
	if state_b == TR_DARK or not pos.is_finite():
		if cnt == 0:
			return
		var last_slot: int = (hd - 1 + TRAIL_CAP) % TRAIL_CAP
		if int(trail_state[base + last_slot]) == TR_DARK:
			return
		trail_pos[base + hd] = Vector2.INF
		trail_w[base + hd] = 0.0
		trail_state[base + hd] = TR_DARK
		trail_t[base + hd] = now_t
	else:
		trail_pos[base + hd] = pos
		trail_w[base + hd] = width_mult
		trail_state[base + hd] = state_b
		trail_t[base + hd] = now_t
	hd += 1
	if hd >= TRAIL_CAP:
		hd = 0
	trail_head[idx] = hd
	if cnt < TRAIL_CAP:
		trail_count[idx] = cnt + 1


func prune_dead_ship_trail(idx: int, now_t: float, life_s: float) -> void:
	if idx < 0 or idx >= ship_cap:
		return
	var cnt: int = trail_count[idx]
	if cnt <= 0:
		return
	var base: int = idx * TRAIL_CAP
	var hd: int = trail_head[idx]
	while cnt > 0:
		var oldest: int = (hd - cnt + TRAIL_CAP) % TRAIL_CAP
		if (now_t - trail_t[base + oldest]) >= life_s:
			cnt -= 1
		else:
			break
	trail_count[idx] = cnt


# --- Flat ordnance trail ring buffer allocator ---

func alloc_ordnance_trail() -> int:
	if _ord_free_top <= 0:
		_ensure_ord_capacity(ord_cap * 2)
	_ord_free_top -= 1
	var slot: int = _ord_free_slots[_ord_free_top]
	ord_trail_head[slot] = 0
	ord_trail_count[slot] = 0
	return slot


func free_ordnance_trail(slot: int) -> void:
	if slot < 0 or slot >= ord_cap:
		return
	ord_trail_head[slot] = 0
	ord_trail_count[slot] = 0
	if _ord_free_top >= _ord_free_slots.size():
		_ord_free_slots.resize(_ord_free_top + 64)
	_ord_free_slots[_ord_free_top] = slot
	_ord_free_top += 1


func push_ord_trail(slot: int, pos: Vector2, now_t: float) -> void:
	if slot < 0 or slot >= ord_cap:
		return
	var base: int = slot * MSL_TRAIL_CAP
	var hd: int = ord_trail_head[slot]
	var cnt: int = ord_trail_count[slot]
	ord_trail_pos[base + hd] = pos
	ord_trail_t[base + hd] = now_t
	hd += 1
	if hd >= MSL_TRAIL_CAP:
		hd = 0
	ord_trail_head[slot] = hd
	if cnt < MSL_TRAIL_CAP:
		ord_trail_count[slot] = cnt + 1


func prune_ord_trail(slot: int, now_t: float, life_s: float) -> int:
	if slot < 0 or slot >= ord_cap:
		return 0
	var cnt: int = ord_trail_count[slot]
	if cnt <= 0:
		return 0
	var base: int = slot * MSL_TRAIL_CAP
	var hd: int = ord_trail_head[slot]
	while cnt > 0:
		var oldest: int = (hd - cnt + MSL_TRAIL_CAP) % MSL_TRAIL_CAP
		if (now_t - ord_trail_t[base + oldest]) >= life_s:
			cnt -= 1
		else:
			break
	ord_trail_count[slot] = cnt
	return cnt
