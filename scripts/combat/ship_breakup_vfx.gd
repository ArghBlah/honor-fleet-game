# Build 288 (Pass #1 / Build 291 pulled forward): Pure decoupled Ship Explosion VFX &
# UV-Sliced Hull Breakup Physics engine. Zero SceneTree/Control dependencies.
# Generates non-self-intersecting jagged fracture shards in normalized sprite space [-1..1]
# with matching [0..1] UVs so destroyed painted hulls shatter into spinning physical sections
# with glowing molten fracture edges, multi-stage detonations, secondary cook-offs, shockwaves,
# turbulent GPU smoke puffs, and camera micro-shake trauma.
class_name ShipBreakupVfx
extends RefCounted

const MAX_WRECK_CHUNKS := 96
const MAX_DETONATIONS := 16
const MAX_SHOCKWAVES := 12
const MAX_FIREBALLS := 192
const MAX_SMOKE_PUFFS := 512

var wreck_chunks: Array = []
var detonations: Array = []
var shockwaves: Array = []
var fireballs: Array = []
var smoke_puffs: Array = []
var pending_audio_events: Array = []

var _smoke_cursor: int = 0
var _fireball_cursor: int = 0
var _det_rng: RandomNumberGenerator = RandomNumberGenerator.new()

var shake_trauma: float = 0.0
var shake_max_px: float = 14.0
var _shake_dir := Vector2.ZERO
var _shake_dir_kick: float = 0.0


var _pause_decay_active: bool = false
var _pause_decay_rate: float = 0.0


func add_trauma(amount: float) -> void:
	if amount <= 0.0:
		return
	_pause_decay_active = false
	shake_trauma = minf(1.0, shake_trauma + amount)


func add_directional_trauma(amount: float, screen_dir: Vector2) -> void:
	add_trauma(amount)
	if screen_dir.length_squared() > 0.0001 and amount > 0.02:
		_shake_dir = screen_dir.normalized()
		_shake_dir_kick = clampf(_shake_dir_kick + amount * 1.25, 0.0, 1.0)


func set_seed(seed_val: int) -> void:
	_det_rng.seed = absi(seed_val) if seed_val != 0 else 19050383


func step_pause_shake_decay(real_dt: float) -> bool:
	if shake_trauma <= 0.001:
		shake_trauma = 0.0
		_pause_decay_active = false
		return false
	if not _pause_decay_active:
		_pause_decay_active = true
		_pause_decay_rate = maxf(shake_trauma / 0.15, 0.01)
	shake_trauma = maxf(0.0, shake_trauma - _pause_decay_rate * real_dt)
	_shake_dir_kick = maxf(0.0, _shake_dir_kick - real_dt * 6.5)
	if shake_trauma <= 0.001:
		shake_trauma = 0.0
		_shake_dir_kick = 0.0
		_pause_decay_active = false
		return false
	return true


func _init() -> void:
	_det_rng.seed = 19050383


func reset() -> void:
	wreck_chunks.clear()
	detonations.clear()
	shockwaves.clear()
	fireballs.clear()
	smoke_puffs.clear()
	pending_audio_events.clear()
	_smoke_cursor = 0
	_fireball_cursor = 0
	shake_trauma = 0.0
	_shake_dir = Vector2.ZERO
	_shake_dir_kick = 0.0
	_pause_decay_active = false
	_pause_decay_rate = 0.0


# ---------- Pure UV-Mapped Sprite Slicing ----------

static func _make_jagged_cut_x(base_x: float, y_lo: float, y_hi: float, steps: int, jitter: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.resize(steps + 1)
	for i in range(steps + 1):
		var frac: float = float(i) / float(maxi(1, steps))
		var yv: float = lerpf(y_lo, y_hi, frac)
		var xv: float = base_x
		if i > 0 and i < steps:
			xv = clampf(base_x + rng.randf_range(-jitter, jitter), -0.92, 0.92)
		pts[i] = Vector2(xv, yv)
	return pts


static func _make_jagged_cut_y(x_lo: float, x_hi: float, base_y: float, steps: int, jitter: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.resize(steps + 1)
	for i in range(steps + 1):
		var frac: float = float(i) / float(maxi(1, steps))
		var xv: float = lerpf(x_lo, x_hi, frac)
		var yv: float = base_y
		if i > 0 and i < steps:
			yv = clampf(base_y + rng.randf_range(-jitter, jitter), -0.92, 0.92)
		pts[i] = Vector2(xv, yv)
	return pts


static func _build_shard_from_strip(
	left_edge: PackedVector2Array,
	right_edge: PackedVector2Array,
	seam_left: bool,
	seam_right: bool,
	rng: RandomNumberGenerator
) -> Dictionary:
	# Both edges run from top (y_lo) to bottom (y_hi).
	# Trace clockwise/counter-clockwise cleanly: left top->bottom, then right bottom->top.
	var raw_pts := PackedVector2Array()
	for i in range(left_edge.size()):
		raw_pts.append(left_edge[i])
	for j in range(right_edge.size() - 1, -1, -1):
		raw_pts.append(right_edge[j])
	if raw_pts.size() < 3:
		return {}

	var centroid := Vector2.ZERO
	for p in raw_pts:
		centroid += p
	centroid /= float(raw_pts.size())

	var local_pts := PackedVector2Array()
	local_pts.resize(raw_pts.size())
	var uvs := PackedVector2Array()
	uvs.resize(raw_pts.size())
	for k in range(raw_pts.size()):
		var pt: Vector2 = raw_pts[k]
		local_pts[k] = pt - centroid
		uvs[k] = Vector2(clampf((pt.x + 1.0) * 0.5, 0.0, 1.0), clampf((pt.y + 1.0) * 0.5, 0.0, 1.0))

	# Store primary glowing torn seam vertices in centroid-local coords
	var seam_pts := PackedVector2Array()
	if seam_right:
		for sri in range(right_edge.size()):
			seam_pts.append(right_edge[sri] - centroid)
	elif seam_left:
		for sli in range(left_edge.size()):
			seam_pts.append(left_edge[sli] - centroid)

	var sep_dir: Vector2 = centroid.normalized() if centroid.length_squared() > 0.002 else Vector2.from_angle(rng.randf_range(0.0, TAU))
	return {
		"local_pts": local_pts,
		"uvs": uvs,
		"seam_pts": seam_pts,
		"centroid_local": centroid,
		"sep_dir": sep_dir,
	}


static func make_textured_shards(exploded: bool, rng: RandomNumberGenerator) -> Array:
	var shards: Array = []
	var y_top: float = -1.0
	var y_bot: float = 1.0

	var edge_far_left := PackedVector2Array([Vector2(-1.0, y_top), Vector2(-1.0, y_bot)])
	var edge_far_right := PackedVector2Array([Vector2(1.0, y_top), Vector2(1.0, y_bot)])

	if not exploded:
		# 3 major recognizable hull sections: aft hammerhead, fractured mid-spine, forward hammerhead
		var x_aft: float = rng.randf_range(-0.36, -0.20)
		var x_fwd: float = rng.randf_range(0.18, 0.36)
		var cut1: PackedVector2Array = _make_jagged_cut_x(x_aft, y_top, y_bot, 5, 0.085, rng)
		var cut2: PackedVector2Array = _make_jagged_cut_x(x_fwd, y_top, y_bot, 5, 0.085, rng)
		var s_aft: Dictionary = _build_shard_from_strip(edge_far_left, cut1, false, true, rng)
		var s_mid: Dictionary = _build_shard_from_strip(cut1, cut2, true, true, rng)
		var s_fwd: Dictionary = _build_shard_from_strip(cut2, edge_far_right, true, false, rng)
		if not s_aft.is_empty():
			s_aft["slice_bounds"] = Vector4(-1.0, x_aft, -1.0, 1.0)
			s_aft["cut_mask"] = Vector4(0.0, 1.0, 0.0, 0.0)
			shards.append(s_aft)
		if not s_mid.is_empty():
			s_mid["slice_bounds"] = Vector4(x_aft, x_fwd, -1.0, 1.0)
			s_mid["cut_mask"] = Vector4(1.0, 1.0, 0.0, 0.0)
			shards.append(s_mid)
		if not s_fwd.is_empty():
			s_fwd["slice_bounds"] = Vector4(x_fwd, 1.0, -1.0, 1.0)
			s_fwd["cut_mask"] = Vector4(1.0, 0.0, 0.0, 0.0)
			shards.append(s_fwd)
		return shards

	# Catastrophic detonation: split into 5-6 jagged painted hull sections (top/bottom halves on bow & stern)
	var x_a: float = rng.randf_range(-0.40, -0.22)
	var x_b: float = rng.randf_range(0.18, 0.38)
	var y_split_aft: float = rng.randf_range(-0.18, 0.18)
	var y_split_fwd: float = rng.randf_range(-0.18, 0.18)

	var cut_aft_top: PackedVector2Array = _make_jagged_cut_x(x_a, y_top, y_split_aft, 3, 0.08, rng)
	var cut_aft_bot: PackedVector2Array = _make_jagged_cut_x(x_a, y_split_aft, y_bot, 3, 0.08, rng)
	var seam_aft_mid: PackedVector2Array = _make_jagged_cut_y(-1.0, float(cut_aft_top[cut_aft_top.size() - 1].x), y_split_aft, 2, 0.07, rng)
	# Assemble aft-top (left vertical edge from -1,y_top to -1,y_split_aft + bottom horizontal seam)
	var aft_top_pts := PackedVector2Array()
	aft_top_pts.append(Vector2(-1.0, y_top))
	for ai in range(seam_aft_mid.size()):
		aft_top_pts.append(seam_aft_mid[ai])
	for aj in range(cut_aft_top.size() - 2, -1, -1):
		aft_top_pts.append(cut_aft_top[aj])
	var s_at: Dictionary = _make_custom_shard(aft_top_pts, cut_aft_top, rng)
	if not s_at.is_empty():
		s_at["slice_bounds"] = Vector4(-1.0, x_a, -1.0, y_split_aft)
		s_at["cut_mask"] = Vector4(0.0, 1.0, 0.0, 1.0)
		shards.append(s_at)

	var aft_bot_pts := PackedVector2Array()
	for bi in range(seam_aft_mid.size()):
		aft_bot_pts.append(seam_aft_mid[bi])
	for bj in range(1, cut_aft_bot.size()):
		aft_bot_pts.append(cut_aft_bot[bj])
	aft_bot_pts.append(Vector2(-1.0, y_bot))
	var s_ab: Dictionary = _make_custom_shard(aft_bot_pts, cut_aft_bot, rng)
	if not s_ab.is_empty():
		s_ab["slice_bounds"] = Vector4(-1.0, x_a, y_split_aft, 1.0)
		s_ab["cut_mask"] = Vector4(0.0, 1.0, 1.0, 0.0)
		shards.append(s_ab)

	# Mid-hull split into two angled chunks for dramatic fragmentation
	var full_cut_a := PackedVector2Array()
	for pa in cut_aft_top:
		full_cut_a.append(pa)
	for pb in range(1, cut_aft_bot.size()):
		full_cut_a.append(cut_aft_bot[pb])
	var cut_fwd_top: PackedVector2Array = _make_jagged_cut_x(x_b, y_top, y_split_fwd, 3, 0.08, rng)
	var cut_fwd_bot: PackedVector2Array = _make_jagged_cut_x(x_b, y_split_fwd, y_bot, 3, 0.08, rng)
	var full_cut_b := PackedVector2Array()
	for fc in cut_fwd_top:
		full_cut_b.append(fc)
	for fd in range(1, cut_fwd_bot.size()):
		full_cut_b.append(cut_fwd_bot[fd])
	var x_mid_split: float = rng.randf_range(-0.08, 0.08)
	var cut_mid: PackedVector2Array = _make_jagged_cut_x(x_mid_split, y_top, y_bot, 4, 0.09, rng)
	var s_m1: Dictionary = _build_shard_from_strip(full_cut_a, cut_mid, true, true, rng)
	var s_m2: Dictionary = _build_shard_from_strip(cut_mid, full_cut_b, true, true, rng)
	if not s_m1.is_empty():
		s_m1["slice_bounds"] = Vector4(x_a, x_mid_split, -1.0, 1.0)
		s_m1["cut_mask"] = Vector4(1.0, 1.0, 0.0, 0.0)
		shards.append(s_m1)
	if not s_m2.is_empty():
		s_m2["slice_bounds"] = Vector4(x_mid_split, x_b, -1.0, 1.0)
		s_m2["cut_mask"] = Vector4(1.0, 1.0, 0.0, 0.0)
		shards.append(s_m2)

	# Forward hammerhead split into upper & lower sections
	var seam_fwd_mid: PackedVector2Array = _make_jagged_cut_y(float(cut_fwd_top[cut_fwd_top.size() - 1].x), 1.0, y_split_fwd, 2, 0.07, rng)
	var fwd_top_pts := PackedVector2Array()
	for fi in range(cut_fwd_top.size()):
		fwd_top_pts.append(cut_fwd_top[fi])
	for fj in range(1, seam_fwd_mid.size()):
		fwd_top_pts.append(seam_fwd_mid[fj])
	fwd_top_pts.append(Vector2(1.0, y_top))
	var s_ft: Dictionary = _make_custom_shard(fwd_top_pts, cut_fwd_top, rng)
	if not s_ft.is_empty():
		s_ft["slice_bounds"] = Vector4(x_b, 1.0, -1.0, y_split_fwd)
		s_ft["cut_mask"] = Vector4(1.0, 0.0, 0.0, 1.0)
		shards.append(s_ft)

	var fwd_bot_pts := PackedVector2Array()
	for fk in range(cut_fwd_bot.size()):
		fwd_bot_pts.append(cut_fwd_bot[fk])
	fwd_bot_pts.append(Vector2(1.0, y_bot))
	for fl in range(seam_fwd_mid.size() - 1, 0, -1):
		fwd_bot_pts.append(seam_fwd_mid[fl])
	var s_fb: Dictionary = _make_custom_shard(fwd_bot_pts, cut_fwd_bot, rng)
	if not s_fb.is_empty():
		s_fb["slice_bounds"] = Vector4(x_b, 1.0, y_split_fwd, 1.0)
		s_fb["cut_mask"] = Vector4(1.0, 0.0, 1.0, 0.0)
		shards.append(s_fb)
	return shards


static func _make_custom_shard(raw_pts: PackedVector2Array, seam_raw: PackedVector2Array, rng: RandomNumberGenerator) -> Dictionary:
	if raw_pts.size() < 3:
		return {}
	var centroid := Vector2.ZERO
	for p in raw_pts:
		centroid += p
	centroid /= float(raw_pts.size())
	var local_pts := PackedVector2Array()
	local_pts.resize(raw_pts.size())
	var uvs := PackedVector2Array()
	uvs.resize(raw_pts.size())
	for k in range(raw_pts.size()):
		var pt: Vector2 = raw_pts[k]
		local_pts[k] = pt - centroid
		uvs[k] = Vector2(clampf((pt.x + 1.0) * 0.5, 0.0, 1.0), clampf((pt.y + 1.0) * 0.5, 0.0, 1.0))
	var seam_pts := PackedVector2Array()
	seam_pts.resize(seam_raw.size())
	for si in range(seam_raw.size()):
		seam_pts[si] = seam_raw[si] - centroid
	var sep_dir: Vector2 = centroid.normalized() if centroid.length_squared() > 0.002 else Vector2.from_angle(rng.randf_range(0.0, TAU))
	return {
		"local_pts": local_pts,
		"uvs": uvs,
		"seam_pts": seam_pts,
		"centroid_local": centroid,
		"sep_dir": sep_dir,
	}


# ---------- Breakup, Detonation & Burst Spawners ----------

func spawn_breakup(
	ship_id: String,
	ship_name: String,
	fac: String,
	tier: String,
	class_id: String,
	tons: int,
	world_pos: Vector2,
	world_vel: Vector2,
	facing: float,
	tint_col: Color,
	exploded: bool,
	heft: float,
	init_roll_deg: float = 0.0
) -> void:
	var shards: Array = make_textured_shards(exploded, _det_rng)
	for i in range(shards.size()):
		var sh: Dictionary = shards[i]
		var sep_local: Vector2 = Vector2(sh["sep_dir"])
		var sep_world: Vector2 = sep_local.rotated(facing)
		if sep_world.length_squared() < 0.001:
			sep_world = Vector2.from_angle(_det_rng.randf_range(0.0, TAU))
		else:
			sep_world = sep_world.normalized()
		var cent_local: Vector2 = Vector2(sh["centroid_local"])
		# Offset slightly in world space proportional to ship size so shards start together and drift apart
		var start_off_hx: float = lerpf(0.28, 0.65, clampf(heft, 0.0, 1.0))
		var start_pos: Vector2 = world_pos + cent_local.rotated(facing) * start_off_hx
		var kick: float = _det_rng.randf_range(0.75, 2.25) if exploded else _det_rng.randf_range(0.20, 0.72)
		var sec_times: Array = []
		var sec_n: int = 3 if exploded else 2
		for k in range(sec_n):
			sec_times.append(_det_rng.randf_range(0.45 + float(k) * 1.15, 1.35 + float(k) * 1.65))
		var tumble_mult: float = 1.85 if exploded else 0.85
		var chunk := {
			"ship_id": ship_id,
			"name": ship_name if i == 0 else "",
			"faction": fac,
			"tier": tier,
			"class_id": class_id,
			"tons": tons,
			"tint_col": tint_col,
			"pos": start_pos,
			"vel": world_vel * (0.68 if exploded else 0.80) + sep_world * kick,
			"facing": facing,
			"spin": _det_rng.randf_range(-0.62, 0.62) * tumble_mult,
			"roll_deg": init_roll_deg,
			"pitch_deg": 0.0,
			"roll_spin": _det_rng.randf_range(-44.0, 44.0) * tumble_mult,
			"pitch_spin": _det_rng.randf_range(-28.0, 28.0) * tumble_mult,
			"slice_bounds": sh.get("slice_bounds", Vector4(-1.0, 1.0, -1.0, 1.0)),
			"cut_mask": sh.get("cut_mask", Vector4.ZERO),
			"dmg_seed": _det_rng.randf_range(0.0, 99.0),
			"z_depth": float(i) * 1.5 - 3.5,
			"local_pts": sh["local_pts"],
			"uvs": sh["uvs"],
			"seam_pts": sh["seam_pts"],
			"centroid_local": cent_local,
			"age": 0.0,
			"fire_life": _det_rng.randf_range(16.0, 26.0),
			"seam_cool_s": _det_rng.randf_range(12.0, 20.0),
			"sec_times": sec_times,
			"sec_flash": 0.0,
		}
		wreck_chunks.append(chunk)
	if wreck_chunks.size() > MAX_WRECK_CHUNKS:
		wreck_chunks = wreck_chunks.slice(wreck_chunks.size() - MAX_WRECK_CHUNKS)
	# For non-catastrophic structural kills, add a crisp localized hull-snap burst + smoke cloud
	if not exploded:
		trigger_detonation(world_pos, world_vel, heft, lerpf(6.0, 13.0, clampf(heft, 0.0, 1.0)), false, false)


func trigger_detonation(
	world_pos: Vector2,
	ship_vel: Vector2,
	heft: float,
	blast_radius_hx: float,
	is_reactor_breach: bool,
	is_catastrophic: bool
) -> void:
	var h: float = clampf(heft, 0.0, 1.0)
	var dur: float = 2.4 if is_catastrophic else 1.25
	var det := {
		"pos": world_pos,
		"vel": ship_vel * 0.25,
		"heft": h,
		"blast_radius": blast_radius_hx,
		"is_reactor": is_reactor_breach,
		"is_catastrophic": is_catastrophic,
		"age": 0.0,
		"duration": dur,
		"stage1_done": false,
		"stage2_done": false,
		"stage3_done": false,
	}
	if detonations.size() >= MAX_DETONATIONS:
		detonations.pop_front()
	detonations.append(det)

	# Stage 0 (immediate): Blinding fusion containment pinch flash (mode = 1.0)
	var pinch_r_hx: float = lerpf(2.2, 5.2, h) if is_catastrophic else lerpf(1.2, 2.8, h)
	var pinch_col := Color(0.82, 0.94, 1.0, 1.0) if is_reactor_breach else Color(1.0, 0.92, 0.72, 1.0)
	add_fireball(world_pos, ship_vel * 0.15, pinch_r_hx * 0.45, pinch_r_hx * 1.45, 0.26 if is_catastrophic else 0.18, pinch_col, 2.6 if is_catastrophic else 1.8, 1.0)

	# Tactile camera micro-shake impulse
	var trauma_add: float = clampf((0.55 + h * 0.45) if is_catastrophic else (0.18 + h * 0.22), 0.0, 1.0)
	add_trauma(trauma_add)


func add_shockwave(
	world_pos: Vector2,
	max_radius_hx: float,
	duration: float,
	strength: float,
	col: Color,
	thickness_frac: float = 0.22
) -> void:
	var sw := {
		"pos": world_pos,
		"max_radius": maxf(2.0, max_radius_hx),
		"age": 0.0,
		"duration": maxf(0.2, duration),
		"strength": clampf(strength, 0.05, 1.0),
		"col": col,
		"thickness_frac": clampf(thickness_frac, 0.08, 0.45),
	}
	if shockwaves.size() >= MAX_SHOCKWAVES:
		shockwaves.pop_front()
	shockwaves.append(sw)


func add_fireball(
	world_pos: Vector2,
	vel: Vector2,
	r0_hx: float,
	r1_hx: float,
	life: float,
	col: Color,
	hdr_boost: float = 1.9,
	mode: float = 0.0
) -> void:
	var fb := {
		"pos": world_pos,
		"vel": vel,
		"r0": maxf(0.15, r0_hx),
		"r1": maxf(r0_hx, r1_hx),
		"age": 0.0,
		"life": maxf(0.10, life),
		"col": col,
		"seed": _det_rng.randf_range(0.0, 99.0),
		"rot": _det_rng.randf_range(0.0, TAU),
		"spin": _det_rng.randf_range(-0.8, 0.8),
		"hdr": hdr_boost,
		"mode": mode,
	}
	if fireballs.size() >= MAX_FIREBALLS:
		fireballs[_fireball_cursor % MAX_FIREBALLS] = fb
		_fireball_cursor = (_fireball_cursor + 1) % MAX_FIREBALLS
	else:
		fireballs.append(fb)


func add_smoke_puff(
	world_pos: Vector2,
	vel: Vector2,
	r0_hx: float,
	r1_hx: float,
	life: float,
	col: Color,
	ember_glow: float = 0.0
) -> void:
	var sp := {
		"pos": world_pos,
		"vel": vel,
		"r0": maxf(0.12, r0_hx),
		"r1": maxf(r0_hx, r1_hx),
		"age": 0.0,
		"life": maxf(0.35, life),
		"col": col,
		"seed": _det_rng.randf_range(0.0, 99.0),
		"rot": _det_rng.randf_range(0.0, TAU),
		"spin": _det_rng.randf_range(-0.45, 0.45),
		"ember": clampf(ember_glow, 0.0, 1.0),
	}
	if smoke_puffs.size() >= MAX_SMOKE_PUFFS:
		smoke_puffs[_smoke_cursor % MAX_SMOKE_PUFFS] = sp
		_smoke_cursor = (_smoke_cursor + 1) % MAX_SMOKE_PUFFS
	else:
		smoke_puffs.append(sp)


# ---------- Real-Time Step & Trauma Decay ----------

func step(delta: float, sim_dt: float) -> bool:
	if delta <= 0.0 and sim_dt <= 0.0:
		return false
	var any_active: bool = false
	pending_audio_events.clear()

	# Decay camera micro-shake trauma smoothly (pauses cleanly when sim_dt == 0)
	if sim_dt > 0.0 and (shake_trauma > 0.001 or _shake_dir_kick > 0.001):
		_pause_decay_active = false
		shake_trauma = maxf(0.0, shake_trauma - sim_dt * 1.45)
		_shake_dir_kick = maxf(0.0, _shake_dir_kick - sim_dt * 4.5)
		any_active = true

	# Multi-stage detonation choreography
	if not detonations.is_empty():
		any_active = true
		var write_d: int = 0
		for i in range(detonations.size()):
			var d: Dictionary = detonations[i]
			var next_age: float = float(d["age"]) + delta
			d["age"] = next_age
			d["pos"] = Vector2(d["pos"]) + Vector2(d["vel"]) * sim_dt
			var h: float = float(d["heft"])
			var is_cat: bool = bool(d["is_catastrophic"])
			var blast_r: float = float(d["blast_radius"])
			var dp: Vector2 = Vector2(d["pos"])
			var dv: Vector2 = Vector2(d["vel"])

			# Stage 1: Main turbulent blackbody fireball + secondary lobes on capitals
			if not bool(d["stage1_done"]) and next_age >= 0.06:
				d["stage1_done"] = true
				var main_r0: float = lerpf(0.8, 2.2, h) if is_cat else lerpf(0.4, 1.1, h)
				var main_r1: float = lerpf(4.8, 10.5, h) if is_cat else lerpf(1.8, 3.8, h)
				add_fireball(dp, dv, main_r0, main_r1, 1.35 if is_cat else 0.72, Color(1.0, 0.92, 0.80, 0.95), 2.3 if is_cat else 1.7, 0.0)
				if is_cat:
					var lobe_n: int = 3 if h >= 0.45 else 2
					for li in range(lobe_n):
						var la: float = _det_rng.randf_range(0.0, TAU)
						var loff: Vector2 = Vector2.from_angle(la) * lerpf(0.8, 2.4, h)
						add_fireball(dp + loff, dv + Vector2.from_angle(la) * 0.4, main_r0 * 0.55, main_r1 * 0.68, _det_rng.randf_range(0.85, 1.30), Color(1.0, 0.82, 0.64, 0.88), 1.9, 0.0)

			# Stage 2: Screen-space gravitational/kinetic shockwave ring
			if not bool(d["stage2_done"]) and next_age >= 0.11:
				d["stage2_done"] = true
				var sw_col := Color(1.0, 0.66, 0.28, 1.0) if is_cat else Color(0.62, 0.88, 1.0, 1.0)
				add_shockwave(dp, blast_r * (1.05 if is_cat else 0.85), 1.35 if is_cat else 0.75, 0.88 if is_cat else 0.40, sw_col, 0.22 if is_cat else 0.18)

			# Stage 3: Billowing warm-lit turbulent smoke & vapor cloud
			if not bool(d["stage3_done"]) and next_age >= 0.22:
				d["stage3_done"] = true
				var puff_n: int = (6 if h >= 0.45 else 4) if is_cat else 3
				for pi in range(puff_n):
					var pa: float = (TAU * float(pi) / float(puff_n)) + _det_rng.randf_range(-0.35, 0.35)
					var pdir: Vector2 = Vector2.from_angle(pa)
					var p_r0: float = lerpf(0.7, 1.8, h) if is_cat else lerpf(0.35, 0.9, h)
					var p_r1: float = lerpf(4.2, 8.8, h) if is_cat else lerpf(1.6, 3.2, h)
					var smoke_col := Color(0.46, 0.48, 0.52, 0.62) if is_cat else Color(0.54, 0.58, 0.64, 0.48)
					add_smoke_puff(dp + pdir * (0.4 * h), dv + pdir * _det_rng.randf_range(0.25, 1.15), p_r0, p_r1, _det_rng.randf_range(2.6, 4.4) if is_cat else _det_rng.randf_range(1.6, 2.8), smoke_col, 0.85 if is_cat else 0.55)

			if next_age < float(d["duration"]):
				detonations[write_d] = d
				write_d += 1
		detonations.resize(write_d)

	# Step screen-space shockwaves
	if not shockwaves.is_empty():
		any_active = true
		var write_sw: int = 0
		for i in range(shockwaves.size()):
			var sw: Dictionary = shockwaves[i]
			var sw_age: float = float(sw["age"]) + delta
			sw["age"] = sw_age
			if sw_age < float(sw["duration"]):
				shockwaves[write_sw] = sw
				write_sw += 1
		shockwaves.resize(write_sw)

	# Step GPU fireballs
	if not fireballs.is_empty():
		any_active = true
		var write_fb: int = 0
		for i in range(fireballs.size()):
			var fb: Dictionary = fireballs[i]
			var fb_age: float = float(fb["age"]) + delta
			fb["age"] = fb_age
			if fb_age < float(fb["life"]):
				fb["pos"] = Vector2(fb["pos"]) + Vector2(fb["vel"]) * sim_dt
				fb["rot"] = float(fb["rot"]) + float(fb["spin"]) * delta
				fireballs[write_fb] = fb
				write_fb += 1
		fireballs.resize(write_fb)

	# Step GPU smoke puffs
	if not smoke_puffs.is_empty():
		any_active = true
		var write_sp: int = 0
		for i in range(smoke_puffs.size()):
			var sp: Dictionary = smoke_puffs[i]
			var sp_age: float = float(sp["age"]) + delta
			sp["age"] = sp_age
			if sp_age < float(sp["life"]):
				sp["pos"] = Vector2(sp["pos"]) + Vector2(sp["vel"]) * sim_dt
				sp["rot"] = float(sp["rot"]) + float(sp["spin"]) * delta
				# Cool internal ember bounce lighting over time
				sp["ember"] = maxf(0.0, float(sp["ember"]) - delta * 0.52)
				smoke_puffs[write_sp] = sp
				write_sp += 1
		smoke_puffs.resize(write_sp)

	# Step drifting textured wreck chunks + staggered secondary cook-offs
	if not wreck_chunks.is_empty():
		any_active = true
		for ch_v in wreck_chunks:
			var ch: Dictionary = ch_v as Dictionary
			var next_age_c: float = float(ch["age"]) + sim_dt
			ch["age"] = next_age_c
			ch["pos"] = Vector2(ch["pos"]) + Vector2(ch["vel"]) * sim_dt
			ch["facing"] = float(ch["facing"]) + float(ch["spin"]) * sim_dt
			ch["roll_deg"] = float(ch.get("roll_deg", 0.0)) + float(ch.get("roll_spin", 0.0)) * sim_dt
			ch["pitch_deg"] = float(ch.get("pitch_deg", 0.0)) + float(ch.get("pitch_spin", 0.0)) * sim_dt
			ch["sec_flash"] = maxf(0.0, float(ch["sec_flash"]) - delta * 2.2)
			var sec_list: Array = ch["sec_times"]
			if not sec_list.is_empty():
				var rem_sec: Array = []
				for st_v in sec_list:
					if next_age_c >= float(st_v):
						ch["sec_flash"] = 1.0
						var cp: Vector2 = Vector2(ch["pos"])
						var cv: Vector2 = Vector2(ch["vel"])
						add_fireball(cp, cv * 0.4, 0.32, 1.55, 0.52, Color(1.0, 0.85, 0.55, 0.96), 2.1, 2.0)
						add_smoke_puff(cp, cv * 0.3 + Vector2.from_angle(_det_rng.randf_range(0.0, TAU)) * 0.25, 0.28, 1.45, 2.1, Color(0.45, 0.46, 0.50, 0.52), 0.72)
						add_shockwave(cp, 8.5, 0.55, 0.28, Color(1.0, 0.62, 0.22, 1.0), 0.20)
						shake_trauma = minf(1.0, shake_trauma + 0.10)
						pending_audio_events.append({"kind": "cookoff", "pos": cp})
					else:
						rem_sec.append(st_v)
				ch["sec_times"] = rem_sec

	return any_active


static func _shake_hash1(n: float) -> float:
	return fract_f(sin(n * 127.1 + 311.7) * 43758.5453123) * 2.0 - 1.0


static func fract_f(v: float) -> float:
	return v - floorf(v)


static func _shake_noise_1d(t: float) -> float:
	var i: float = floorf(t)
	var f: float = t - i
	var u: float = f * f * (3.0 - 2.0 * f)
	return lerpf(_shake_hash1(i), _shake_hash1(i + 1.0), u)


func get_shake_offset(visual_time: float) -> Vector2:
	if shake_trauma <= 0.001 and _shake_dir_kick <= 0.001:
		return Vector2.ZERO
	var power: float = shake_trauma * shake_trauma
	# Smooth 1D value noise replaces periodic sine wobble + directional blast recoil
	var nx: float = _shake_noise_1d(visual_time * 32.0) * 0.68 + _shake_noise_1d(visual_time * 67.0 + 19.3) * 0.32
	var ny: float = _shake_noise_1d(visual_time * 35.0 + 41.7) * 0.68 + _shake_noise_1d(visual_time * 71.0 + 83.1) * 0.32
	var kick: Vector2 = _shake_dir * (_shake_dir_kick * shake_max_px * 0.72)
	return Vector2(nx, ny) * (power * shake_max_px) + kick


func has_urgent_vfx() -> bool:
	return shake_trauma > 0.001 or _shake_dir_kick > 0.001 or not detonations.is_empty() or not shockwaves.is_empty() or not fireballs.is_empty()
