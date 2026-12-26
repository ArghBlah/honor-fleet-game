extends RefCounted
# Geometry-Wars-style defensive light show (sparks, rings, ECM/PD/decoy bursts) (extracted from playtest.gd, Build 146).

var g: Control
func _init(host: Control) -> void:
	g = host

# ---------- Honorverse defensive EW & intercept VFX (Build 332 overhaul) ----------
# Replaces the legacy Geometry-Wars spinning polygon light show with directional EM jamming
# wavefront arcs, spoofed missile veer-off fizzles, and smooth circular PD/CM intercept bursts.
# Purely visual: they use the global random numbers, never the battle dice. Shown for your ships, and
# for enemy ships and salvos only while you can see them. Not in the replay review.

const FX_SPARK_MAX := 700       # oldest sparks are overwritten in O(1), so a 12 v 12 stays fast
const FX_RING_MAX := 120        # Build 103: cap active light-show rings so close-in brawls never spike
const FX_DRAG := 2.6            # per second: how fast sparks slow down
const FX_FRIENDLY_NEON := [Color(0.32, 0.88, 1.0), Color(0.62, 0.94, 1.0), Color(0.84, 0.96, 1.0)]
const FX_HOSTILE_NEON := [Color(1.0, 0.56, 0.24), Color(1.0, 0.36, 0.28), Color(1.0, 0.82, 0.52)]
const FX_WEDGE_NEON := [Color(0.68, 0.88, 1.0), Color(0.40, 0.78, 1.0), Color(0.95, 0.98, 1.0)]
const FX_PD_NEON := [Color(0.75, 0.96, 1.0), Color(1.0, 0.90, 0.58), Color(1.0, 1.0, 1.0)]
const FX_CM_NEON := [Color(0.48, 0.92, 1.0), Color(0.86, 0.96, 1.0), Color(1.0, 1.0, 1.0)]


func _fx_visible_ship(ship: Dictionary) -> bool:
	return not ship.is_empty() and (not g._is_hostile(ship) or g._detected_ship(ship))


func _fx_palette(ship: Dictionary) -> Array:
	return FX_HOSTILE_NEON if g._is_hostile(ship) else FX_FRIENDLY_NEON


# Direction (map frame) from a ship toward where the threat comes from, or ZERO if unknown.
func _fx_threat_dir(ship: Dictionary, from_point) -> Vector2:
	if from_point == null:
		return Vector2.ZERO
	var d: Vector2 = Vector2(from_point) - Vector2(ship["pos"])
	return d.normalized() if d.length() > 0.001 else Vector2.ZERO


func _fx_pick_angle(dir: Vector2, spread: float) -> float:
	if dir == Vector2.ZERO:
		return randf() * TAU
	return dir.angle() + randf_range(-spread, spread)


func _fx_spark(ship: Dictionary, anchor: Vector2, off: Vector2, vel: Vector2, col: Color, life: float, width: float, delay: float = 0.0) -> void:
	var entry := {"ship": ship, "anchor": anchor, "off": off, "vel": vel, "col": col, "life": life, "width": width, "age": -delay}
	if g.fx_sparks.size() >= FX_SPARK_MAX:
		g.fx_sparks[g.fx_spark_cursor % FX_SPARK_MAX] = entry
		g.fx_spark_cursor = (g.fx_spark_cursor + 1) % FX_SPARK_MAX
	else:
		g.fx_sparks.append(entry)


func _fx_burst(ship: Dictionary, anchor: Vector2, off: Vector2, count: int, speed_lo: float, speed_hi: float, cols: Array, life: float, width: float, dir: Vector2 = Vector2.ZERO, spread: float = PI, delay: float = 0.0) -> void:
	for i in range(count):
		var a := _fx_pick_angle(dir, spread)
		var v := Vector2.from_angle(a) * randf_range(speed_lo, speed_hi)
		_fx_spark(ship, anchor, off, v, cols[randi() % cols.size()], life * randf_range(0.7, 1.15), width, delay)


func _fx_ring(ship: Dictionary, anchor: Vector2, off: Vector2, col: Color, sides: int, r0: float, r1: float, life: float, spin: float, delay: float, width: float, arc_center: float = 0.0, arc_half: float = PI, is_intercept: bool = false) -> void:
	var entry := {
		"ship": ship, "anchor": anchor, "off": off, "col": col, "sides": maxi(16, sides),
		"r0": r0, "r1": r1, "life": life, "spin": spin, "rot0": randf() * TAU, "width": width,
		"age": -delay, "arc_center": arc_center, "arc_half": arc_half, "is_intercept": is_intercept,
	}
	if g.fx_rings.size() >= FX_RING_MAX:
		g.fx_rings[g.fx_ring_cursor % FX_RING_MAX] = entry
		g.fx_ring_cursor = (g.fx_ring_cursor + 1) % FX_RING_MAX
	else:
		g.fx_rings.append(entry)


# ECM (Build 332): directed EM jamming wavefront arcs projected toward the incoming threat cone,
# focused EM static/chaff glints, and spoofed missile veer-off fizzles (replaces spinning polygons).
func _fx_ecm_show(ship: Dictionary, strength: int, kills: int, from_point, wedge: bool, decoy_mount: String) -> void:
	if not _fx_visible_ship(ship):
		return
	if g.tactical_audio != null:
		g.tactical_audio.play("ecm_hum", Vector2(ship["pos"]), 1.0)
	var cols: Array = FX_WEDGE_NEON if wedge else _fx_palette(ship)
	var dir: Vector2 = _fx_threat_dir(ship, from_point)
	if dir != Vector2.ZERO:
		var ang: float = dir.angle()
		_fx_ring(ship, Vector2.ZERO, Vector2.ZERO, cols[0], 24, 12.0, 44.0, 0.56, 0.0, 0.0, 1.8, ang, 1.05, false)
		_fx_ring(ship, Vector2.ZERO, Vector2.ZERO, cols[1 % cols.size()], 24, 16.0, 58.0, 0.62, 0.0, 0.07, 1.5, ang, 1.05, false)
		_fx_ring(ship, Vector2.ZERO, Vector2.ZERO, cols[2 % cols.size()], 24, 20.0, 70.0, 0.68, 0.0, 0.14, 1.25, ang, 1.05, false)
		_fx_burst(ship, Vector2.ZERO, dir * 10.0, clampi(8 + strength, 8, 22), 65.0, 195.0, cols, 0.52, 1.1, dir, 0.85)
	else:
		_fx_ring(ship, Vector2.ZERO, Vector2.ZERO, cols[0], 24, 10.0, 42.0, 0.58, 0.0, 0.0, 1.5, 0.0, PI, false)
		_fx_ring(ship, Vector2.ZERO, Vector2.ZERO, cols[1 % cols.size()], 24, 16.0, 58.0, 0.64, 0.0, 0.09, 1.2, 0.0, PI, false)
		_fx_burst(ship, Vector2.ZERO, Vector2.ZERO, clampi(8 + strength, 8, 18), 55.0, 150.0, cols, 0.50, 1.1)
	for k in range(mini(kills, 10)):
		var pick_a: float = _fx_pick_angle(dir, 0.65)
		var spot: Vector2 = Vector2.from_angle(pick_a) * randf_range(36.0, 62.0)
		var c: Color = cols[k % cols.size()]
		var veer_sign: float = 1.0 if (k % 2 == 0) else -1.0
		var veer_dir: Vector2 = Vector2.from_angle(pick_a + veer_sign * randf_range(1.15, 1.75))
		_fx_burst(ship, Vector2.ZERO, spot, 4, 48.0, 135.0, [Color.WHITE, c], 0.42, 1.1, veer_dir, 0.35, 0.08 + 0.035 * float(k))
		_fx_ring(ship, Vector2.ZERO, spot, c, 16, 2.0, 9.0, 0.32, 0.0, 0.08 + 0.035 * float(k), 1.0, 0.0, PI, false)
	if decoy_mount != "":
		_fx_decoy(ship, decoy_mount, cols)


# Decoy: a bright comet streaks off from the mount that launched it and flares where it settles.
func _fx_decoy(ship: Dictionary, mount: String, cols: Array) -> void:
	var facing := float(ship.get("facing", 0.0))
	var a := facing
	if mount.begins_with("port"):
		a = facing - PI / 2.0
	elif mount.begins_with("starboard"):
		a = facing + PI / 2.0
	elif mount.begins_with("aft"):
		a = facing + PI
	var dir := Vector2.from_angle(a)
	var start := dir * 10.0
	for i in range(16):
		var speed := lerpf(40.0, 320.0, float(i) / 15.0)
		var jitter := dir.rotated(PI / 2.0) * randf_range(-12.0, 12.0)
		_fx_spark(ship, Vector2.ZERO, start, dir * speed + jitter, Color.WHITE if i > 12 else cols[i % cols.size()], 0.8, 1.8 if i > 12 else 1.2)
	_fx_ring(ship, Vector2.ZERO, dir * 80.0, Color.WHITE, 20, 3.0, 20.0, 0.45, 0.0, 0.38, 1.5, 0.0, PI, false)
	_fx_burst(ship, Vector2.ZERO, dir * 80.0, 10, 30.0, 120.0, cols, 0.5, 1.2, Vector2.ZERO, PI, 0.38)


# Point defense (Build 332): subtle micro-flecks and crisp circular intercept flashes (no polygons).
func _fx_pd_show(ship: Dictionary, boxes: int, kills: int, from_point) -> void:
	if not _fx_visible_ship(ship):
		return
	if g.tactical_audio != null:
		g.tactical_audio.play("pd_chatter", Vector2(ship["pos"]), clampf(0.8 + float(boxes) * 0.03, 0.8, 1.2))
	var dir := _fx_threat_dir(ship, from_point)
	for i in range(mini(boxes, 12)):
		var a := _fx_pick_angle(dir, 0.48)
		_fx_spark(ship, Vector2.ZERO, Vector2.from_angle(a) * 12.0, Vector2.from_angle(a) * randf_range(520.0, 700.0),
			FX_PD_NEON[i % FX_PD_NEON.size()], 0.24, 1.1, 0.02 * float(i % 5))
	for k in range(mini(kills, 10)):
		var spot := Vector2.from_angle(_fx_pick_angle(dir, 0.42)) * randf_range(44.0, 82.0)
		_fx_burst(ship, Vector2.ZERO, spot, 6, 45.0, 155.0, FX_PD_NEON, 0.42, 1.2, Vector2.ZERO, PI, 0.08 + 0.03 * float(k))
		_fx_ring(ship, Vector2.ZERO, spot, FX_PD_NEON[0], 18, 2.0, 11.0, 0.34, 0.0, 0.08 + 0.03 * float(k), 1.1, 0.0, PI, true)


# Countermissiles meeting a salvo (Build 332): crisp circular shockwave ring, tight shrapnel sparks,
# and miniature mid-air fireball/smoke puffs (no spinning pentagon polygon).
func _fx_cm_burst(salvo: Dictionary, kills: int, lock: float) -> void:
	if g._is_hostile_salvo(salvo) and not g._detected(salvo):
		return
	if g.tactical_audio != null and kills > 0:
		g.tactical_audio.play("cm_intercept", Vector2(salvo["pos"]), clampf(0.8 + float(kills) * 0.05, 0.8, 1.25))
	var at := Vector2(salvo["pos"])
	if kills <= 0:
		_fx_burst({}, at, Vector2.ZERO, 6, 20.0, 80.0, [Color(0.6, 0.65, 0.75)], 0.4, 1.0)
		return
	_fx_burst({}, at, Vector2.ZERO, clampi(6 + kills * 3, 6, 30), 60.0, 240.0, FX_CM_NEON, 0.58, 1.35)
	_fx_ring({}, at, Vector2.ZERO, FX_CM_NEON[0], 24, 4.0, minf(26.0 + float(kills) * 2.8, 52.0), 0.52, 0.0, 0.0, 1.4, 0.0, PI, true)
	# Build 331: Miniature mid-air missile intercept flash & smoke puffs for each destroyed cluster
	if g.vector_vfx != null and g.vector_vfx.breakup_vfx != null:
		var pop_n: int = clampi(kills, 1, 5)
		var is_host_s: bool = bool(g._is_hostile_salvo(salvo))
		for pi in range(pop_n):
			var pop_off: Vector2 = Vector2.from_angle(randf() * TAU) * randf_range(0.0, 2.2)
			var pop_w: Vector2 = at + pop_off
			var pop_col := Color(0.58, 0.96, 1.0, 0.96) if is_host_s else Color(1.0, 0.80, 0.42, 0.96)
			g.vector_vfx.breakup_vfx.add_fireball(pop_w, Vector2.ZERO, 0.45, 1.85, 0.34, pop_col, 2.2, 2.0)
			g.vector_vfx.breakup_vfx.add_smoke_puff(pop_w, Vector2.from_angle(randf() * TAU) * 0.25, 0.55, 2.4, 1.35, Color(0.76, 0.82, 0.90, 0.46), 0.30)
	if lock < 1.0:
		_fx_burst({}, at, Vector2.ZERO, 5, 15.0, 60.0, [Color(0.6, 0.65, 0.75)], 0.4, 1.0)


# Real time, like the other effects: the show plays out even while the battle is paused.
func _fx_step(delta: float) -> void:
	if g.fx_sparks.is_empty() and g.fx_rings.is_empty():
		return
	var damp := exp(-FX_DRAG * delta)
	var sw := 0
	for i in range(g.fx_sparks.size()):
		var p: Dictionary = g.fx_sparks[i]
		var age := float(p["age"]) + delta
		p["age"] = age
		if age >= 0.0:
			var vel := Vector2(p["vel"])
			p["off"] = Vector2(p["off"]) + vel * delta
			p["vel"] = vel * damp
		if age < float(p["life"]):
			if sw != i:
				g.fx_sparks[sw] = p
			sw += 1
	if sw < g.fx_sparks.size():
		g.fx_sparks.resize(sw)
	var rw := 0
	for i in range(g.fx_rings.size()):
		var r: Dictionary = g.fx_rings[i]
		var age := float(r["age"]) + delta
		r["age"] = age
		if age < float(r["life"]):
			if rw != i:
				g.fx_rings[rw] = r
			rw += 1
	if rw < g.fx_rings.size():
		g.fx_rings.resize(rw)
	g.queue_redraw()


func _fx_centre(item: Dictionary, mid_world: Vector2, mid_screen: Vector2, px: float) -> Vector2:
	var ship: Dictionary = item["ship"]
	var world: Vector2 = Vector2(ship["pos"]) if not ship.is_empty() else Vector2(item["anchor"])
	return mid_screen + (world - mid_world) * px


# Build 103: batch ALL light-show rings and sparks into just 4 draw_multiline_colors() calls
# (replaces up to 1,500+ individual draw_line/draw_arc/draw_polyline calls per frame during close-in brawls).
func _draw_light_show(mid_world: Vector2, mid_screen: Vector2, px: float) -> void:
	if g.fx_sparks.is_empty() and g.fx_rings.is_empty():
		return
	var grow := clampf(px / 28.0, 1.0, 2.2)
	var max_ring_r = minf(g.size.x, g.size.y) * 0.35
	var view = Rect2(Vector2.ZERO, g.size).grow(120.0)
	if not g.fx_rings.is_empty():
		var ring_pts := PackedVector2Array()
		var ring_glow_cols := PackedColorArray()
		var ring_core_cols := PackedColorArray()
		var static_tick: int = floori(float(g.game_time) * 14.0)
		for r in g.fx_rings:
			var age := float(r["age"])
			if age < 0.0:
				continue
			var t := clampf(age / float(r["life"]), 0.0, 1.0)
			var c: Vector2 = _fx_centre(r, mid_world, mid_screen, px) + Vector2(r["off"]) * grow
			if not view.has_point(c):
				continue
			var radius: float = minf(max_ring_r, lerpf(float(r["r0"]), float(r["r1"]), 1.0 - pow(1.0 - t, 2.0)) * grow)
			var col: Color = r["col"]
			var alpha: float = 1.0 - t
			var arc_half: float = float(r.get("arc_half", PI))
			var glow_c := Color(col, 0.22 * alpha)
			var core_c := Color(col.lightened(0.32), 0.90 * alpha)
			if arc_half < PI - 0.01:
				var arc_center: float = float(r.get("arc_center", 0.0))
				var a0: float = arc_center - arc_half
				var a1: float = arc_center + arc_half
				var segs_a: int = 16
				var prev_a: Vector2 = c + Vector2.from_angle(a0) * radius
				for ai in range(1, segs_a + 1):
					var ang_i: float = lerpf(a0, a1, float(ai) / float(segs_a))
					var nxt_a: Vector2 = c + Vector2.from_angle(ang_i) * radius
					ring_pts.append(prev_a)
					ring_pts.append(nxt_a)
					ring_glow_cols.append(glow_c)
					ring_core_cols.append(core_c)
					prev_a = nxt_a
				# Crisp radar-static interference ticks along the directional EM wavefront
				var t_rng := RandomNumberGenerator.new()
				t_rng.seed = absi(int(round(float(r.get("rot0", 0.0)) * 1000.0)) + static_tick * 53)
				var tick_glow := Color(col, 0.16 * alpha)
				var tick_core := Color(col.lightened(0.45), 0.72 * alpha)
				for _ti in range(5):
					var ta: float = t_rng.randf_range(a0 + 0.06, a1 - 0.06)
					var dir_t: Vector2 = Vector2.from_angle(ta)
					var t_len: float = t_rng.randf_range(2.8, 6.5) * grow
					var r_off: float = radius + t_rng.randf_range(-1.5, 2.0) * grow
					ring_pts.append(c + dir_t * maxf(2.0, r_off - t_len * 0.4))
					ring_pts.append(c + dir_t * (r_off + t_len * 0.6))
					ring_glow_cols.append(tick_glow)
					ring_core_cols.append(tick_core)
			else:
				var segs: int = maxi(18, int(r["sides"]))
				var unit_pts: PackedVector2Array = g.VectorVfxType.unit_circle(segs)
				var prev: Vector2 = c + unit_pts[0] * radius
				for i in range(1, segs + 1):
					var nxt: Vector2 = c + unit_pts[i] * radius
					ring_pts.append(prev)
					ring_pts.append(nxt)
					ring_glow_cols.append(glow_c)
					ring_core_cols.append(core_c)
					prev = nxt
		if not ring_pts.is_empty():
			g.draw_multiline_colors(ring_pts, ring_glow_cols, 5.0)
			g.draw_multiline_colors(ring_pts, ring_core_cols, 1.4)
	if not g.fx_sparks.is_empty():
		var spark_pts := PackedVector2Array()
		var spark_glow_cols := PackedColorArray()
		var spark_core_cols := PackedColorArray()
		for p in g.fx_sparks:
			var age := float(p["age"])
			if age < 0.0:
				continue
			var c: Vector2 = _fx_centre(p, mid_world, mid_screen, px) + Vector2(p["off"]) * grow
			if not view.has_point(c):
				continue
			var alpha := 1.0 - clampf(age / float(p["life"]), 0.0, 1.0)
			var vel: Vector2 = Vector2(p["vel"]) * grow
			var vlen_sq := vel.length_squared()
			var tail: Vector2 = c - (vel * 0.035 if vlen_sq > 2025.0 else (vel.normalized() * 1.5 if vlen_sq > 0.001 else Vector2(1.5, 0.0)))
			var col: Color = p["col"]
			spark_pts.append(c)
			spark_pts.append(tail)
			spark_glow_cols.append(Color(col, 0.24 * alpha))
			spark_core_cols.append(Color(col.lightened(0.35), alpha))
		if not spark_pts.is_empty():
			g.draw_multiline_colors(spark_pts, spark_glow_cols, 4.5)
			g.draw_multiline_colors(spark_pts, spark_core_cols, 1.4)
	# Build 326 (Pass D): Crisp geometric white/cyan 4-point diamond PD/CM intercept bursts
	if not g.fx_rings.is_empty():
		var burst_pts := PackedVector2Array()
		var burst_cols := PackedColorArray()
		for r_d in g.fx_rings:
			var age_d: float = float(r_d["age"])
			var life_d: float = float(r_d["life"])
			if age_d < 0.0 or age_d > life_d * 0.55 or not bool(r_d.get("is_intercept", false)):
				continue
			var cd: Vector2 = _fx_centre(r_d, mid_world, mid_screen, px) + Vector2(r_d["off"]) * grow
			if not view.has_point(cd):
				continue
			var fd: float = clampf(1.0 - age_d / maxf(0.01, life_d * 0.55), 0.0, 1.0)
			var sr_d: float = lerpf(5.0, 16.0, 1.0 - fd) * grow
			var cr_d: float = sr_d * 0.42
			var dcol_outer := Color(0.55, 0.96, 1.0, fd * 0.88)
			var dcol_core := Color(1.0, 1.0, 1.0, fd * 0.96)
			# Fine axial star-cross spikes
			burst_pts.append(cd + Vector2(-sr_d, 0.0))
			burst_pts.append(cd + Vector2(sr_d, 0.0))
			burst_cols.append(dcol_outer)
			burst_pts.append(cd + Vector2(0.0, -sr_d))
			burst_pts.append(cd + Vector2(0.0, sr_d))
			burst_cols.append(dcol_outer)
			# Tight rotated white-cyan diamond core
			var dp0 := cd + Vector2(0.0, -cr_d)
			var dp1 := cd + Vector2(cr_d, 0.0)
			var dp2 := cd + Vector2(0.0, cr_d)
			var dp3 := cd + Vector2(-cr_d, 0.0)
			burst_pts.append(dp0)
			burst_pts.append(dp1)
			burst_cols.append(dcol_core)
			burst_pts.append(dp1)
			burst_pts.append(dp2)
			burst_cols.append(dcol_core)
			burst_pts.append(dp2)
			burst_pts.append(dp3)
			burst_cols.append(dcol_core)
			burst_pts.append(dp3)
			burst_pts.append(dp0)
			burst_cols.append(dcol_core)
		if not burst_pts.is_empty():
			g.draw_multiline_colors(burst_pts, burst_cols, 1.6)
