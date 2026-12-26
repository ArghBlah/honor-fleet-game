extends RefCounted
# Geometry-Wars-style defensive light show (sparks, rings, ECM/PD/decoy bursts) (extracted from playtest.gd, Build 146).

var g: Control
func _init(host: Control) -> void:
	g = host

# ---------- light show (Build 89, owner: "a coloured light show around the ship", Geometry Wars) ----------
# Neon sparks and spinning polygon rings for ECM, decoys, point defense and countermissile kills.
# Sparks live in screen pixels around an anchor (a ship, or a fixed map point), so they read the same
# at every zoom and grow a little when you zoom in. They slow down as they fly (FX_DRAG) and fade.
# Purely visual: they use the global random numbers, never the battle dice. Shown for your ships, and
# for enemy ships and salvos only while you can see them. Not in the replay review.

const FX_SPARK_MAX := 700       # oldest sparks are overwritten in O(1), so a 12 v 12 stays fast
const FX_RING_MAX := 120        # Build 103: cap active light-show rings so close-in brawls never spike
const FX_DRAG := 2.6            # per second: how fast sparks slow down
const FX_FRIENDLY_NEON := [Color(0.25, 0.95, 1.0), Color(1.0, 0.3, 0.9), Color(0.45, 1.0, 0.4), Color(0.55, 0.6, 1.0)]
const FX_HOSTILE_NEON := [Color(1.0, 0.45, 0.15), Color(1.0, 0.25, 0.55), Color(1.0, 0.9, 0.25), Color(1.0, 0.6, 0.85)]
const FX_WEDGE_NEON := [Color(0.7, 0.85, 1.0), Color(0.35, 0.7, 1.0), Color(1.0, 1.0, 1.0)]
const FX_PD_NEON := [Color(1.0, 0.85, 0.3), Color(1.0, 0.6, 0.15), Color(1.0, 1.0, 0.85)]
const FX_CM_NEON := [Color(0.35, 0.9, 1.0), Color(0.8, 0.95, 1.0), Color(0.6, 0.5, 1.0), Color(1.0, 1.0, 1.0)]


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


func _fx_ring(ship: Dictionary, anchor: Vector2, off: Vector2, col: Color, sides: int, r0: float, r1: float, life: float, spin: float, delay: float, width: float) -> void:
	var entry := {"ship": ship, "anchor": anchor, "off": off, "col": col, "sides": sides, "r0": r0, "r1": r1,
		"life": life, "spin": spin, "rot0": randf() * TAU, "width": width, "age": -delay}
	if g.fx_rings.size() >= FX_RING_MAX:
		g.fx_rings[g.fx_ring_cursor % FX_RING_MAX] = entry
		g.fx_ring_cursor = (g.fx_ring_cursor + 1) % FX_RING_MAX
	else:
		g.fx_rings.append(entry)


# ECM: three neon polygons spin out from the hull, sparks spray all round, and each missile the
# jamming defeats pops in a small burst on the side the salvo comes from. Over the wedge: blue-white.
func _fx_ecm_show(ship: Dictionary, strength: int, kills: int, from_point, wedge: bool, decoy_mount: String) -> void:
	if not _fx_visible_ship(ship):
		return
	if g.tactical_audio != null:
		g.tactical_audio.play("ecm_hum", Vector2(ship["pos"]), 1.0)
	var cols: Array = FX_WEDGE_NEON if wedge else _fx_palette(ship)
	var spin_dir := 1.0 if randf() < 0.5 else -1.0
	_fx_ring(ship, Vector2.ZERO, Vector2.ZERO, cols[0], 6, 10.0, 46.0, 0.85, 2.2 * spin_dir, 0.0, 2.0)
	_fx_ring(ship, Vector2.ZERO, Vector2.ZERO, cols[1 % cols.size()], 4, 14.0, 56.0, 0.9, -3.2 * spin_dir, 0.08, 1.6)
	_fx_ring(ship, Vector2.ZERO, Vector2.ZERO, cols[2 % cols.size()], 3, 18.0, 66.0, 0.95, 4.4 * spin_dir, 0.16, 1.4)
	_fx_burst(ship, Vector2.ZERO, Vector2.ZERO, clampi(14 + strength * 2, 14, 44), 70.0, 230.0, cols, 0.75, 1.6)
	var dir := _fx_threat_dir(ship, from_point)
	for k in range(mini(kills, 12)):
		var spot := Vector2.from_angle(_fx_pick_angle(dir, 0.6)) * randf_range(34.0, 60.0)
		var c: Color = cols[k % cols.size()]
		_fx_burst(ship, Vector2.ZERO, spot, 7, 40.0, 140.0, [Color.WHITE, c], 0.5, 1.3, Vector2.ZERO, PI, 0.1 + 0.04 * k)
		_fx_ring(ship, Vector2.ZERO, spot, c, 8, 2.0, 12.0, 0.4, 0.0, 0.1 + 0.04 * k, 1.2)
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
	_fx_ring(ship, Vector2.ZERO, dir * 80.0, Color.WHITE, 12, 3.0, 22.0, 0.45, 0.0, 0.38, 1.6)
	_fx_burst(ship, Vector2.ZERO, dir * 80.0, 10, 30.0, 120.0, cols, 0.5, 1.2, Vector2.ZERO, PI, 0.38)


# Point defense: gold tracers stream toward the threat; each kill is a white-gold burst out there.
func _fx_pd_show(ship: Dictionary, boxes: int, kills: int, from_point) -> void:
	if not _fx_visible_ship(ship):
		return
	if g.tactical_audio != null:
		g.tactical_audio.play("pd_chatter", Vector2(ship["pos"]), clampf(0.8 + float(boxes) * 0.03, 0.8, 1.2))
	var dir := _fx_threat_dir(ship, from_point)
	for i in range(mini(boxes, 18)):
		var a := _fx_pick_angle(dir, 0.5)
		_fx_spark(ship, Vector2.ZERO, Vector2.from_angle(a) * 12.0, Vector2.from_angle(a) * randf_range(520.0, 700.0),
			FX_PD_NEON[i % FX_PD_NEON.size()], 0.28, 1.4, 0.02 * float(i % 6))
	for k in range(mini(kills, 12)):
		var spot := Vector2.from_angle(_fx_pick_angle(dir, 0.45)) * randf_range(45.0, 85.0)
		_fx_burst(ship, Vector2.ZERO, spot, 9, 50.0, 170.0, FX_PD_NEON, 0.55, 1.5, Vector2.ZERO, PI, 0.1 + 0.03 * k)
		_fx_ring(ship, Vector2.ZERO, spot, FX_PD_NEON[0], 6, 2.0, 14.0, 0.4, 3.0, 0.1 + 0.03 * k, 1.2)


# Countermissiles meeting a salvo: an ice-blue starburst where they meet, bigger with more kills.
# A miss (or an array that lost lock) only fizzles.
func _fx_cm_burst(salvo: Dictionary, kills: int, lock: float) -> void:
	if g._is_hostile_salvo(salvo) and not g._detected(salvo):
		return
	if g.tactical_audio != null and kills > 0:
		g.tactical_audio.play("cm_intercept", Vector2(salvo["pos"]), clampf(0.8 + float(kills) * 0.05, 0.8, 1.25))
	var at := Vector2(salvo["pos"])
	if kills <= 0:
		_fx_burst({}, at, Vector2.ZERO, 6, 20.0, 80.0, [Color(0.6, 0.65, 0.75)], 0.4, 1.0)
		return
	_fx_burst({}, at, Vector2.ZERO, clampi(6 + kills * 4, 6, 40), 60.0, 260.0, FX_CM_NEON, 0.7, 1.6)
	_fx_ring({}, at, Vector2.ZERO, FX_CM_NEON[0], 12, 4.0, minf(30.0 + kills * 3.0, 60.0), 0.6, 1.5, 0.0, 1.6)
	_fx_ring({}, at, Vector2.ZERO, FX_CM_NEON[2], 5, 2.0, minf(18.0 + kills * 2.0, 40.0), 0.5, -4.0, 0.06, 1.2)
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
		for r in g.fx_rings:
			var age := float(r["age"])
			if age < 0.0:
				continue
			var t := clampf(age / float(r["life"]), 0.0, 1.0)
			var c: Vector2 = _fx_centre(r, mid_world, mid_screen, px) + Vector2(r["off"]) * grow
			if not view.has_point(c):
				continue
			var radius = minf(max_ring_r, lerpf(float(r["r0"]), float(r["r1"]), 1.0 - pow(1.0 - t, 2.0)) * grow)
			var col: Color = r["col"]
			var alpha := 1.0 - t
			var segs := 20 if int(r["sides"]) >= 10 else int(r["sides"])
			var rot := 0.0 if int(r["sides"]) >= 10 else float(r["rot0"]) + float(r["spin"]) * age
			var glow_c := Color(col, 0.22 * alpha)
			var core_c := Color(col.lightened(0.32), 0.92 * alpha)
			var unit_pts = g.VectorVfxType.unit_circle(segs)
			if absf(rot) < 0.0001:
				var prev = c + unit_pts[0] * radius
				for i in range(1, segs + 1):
					var nxt = c + unit_pts[i] * radius
					ring_pts.append(prev)
					ring_pts.append(nxt)
					ring_glow_cols.append(glow_c)
					ring_core_cols.append(core_c)
					prev = nxt
			else:
				var cr = cos(rot) * radius
				var sr = sin(rot) * radius
				var u0: Vector2 = unit_pts[0]
				var prev = Vector2(c.x + u0.x * cr - u0.y * sr, c.y + u0.x * sr + u0.y * cr)
				for i in range(1, segs + 1):
					var ui: Vector2 = unit_pts[i]
					var nxt = Vector2(c.x + ui.x * cr - ui.y * sr, c.y + ui.x * sr + ui.y * cr)
					ring_pts.append(prev)
					ring_pts.append(nxt)
					ring_glow_cols.append(glow_c)
					ring_core_cols.append(core_c)
					prev = nxt
		if not ring_pts.is_empty():
			g.draw_multiline_colors(ring_pts, ring_glow_cols, 5.5)
			g.draw_multiline_colors(ring_pts, ring_core_cols, 1.5)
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
			if age_d < 0.0 or age_d > life_d * 0.55 or int(r_d["sides"]) < 6:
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
