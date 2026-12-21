extends RefCounted

# Command-bar icons (Build 67), drawn in code so there are no image files to import.
# Vectrex-like: thin luminous strokes with a soft glow underneath (section 3, UI style).
# Each icon is a list of shapes on a 40 x 40 grid. Buttons show them at 20 px
# (icon_max_width), which stays sharp on a 2x display.

const SIZE := 40
const STROKE := 2.6        # line width in grid units
const GLOW := 5.0          # how far the glow reaches beyond a stroke
const GLOW_ALPHA := 0.22

# Shapes:
#   ["seg", a, b]                line from a to b
#   ["ring", centre, r]          circle outline
#   ["disc", centre, r]          filled circle
#   ["arc", centre, r, from, to] circle outline from angle `from` to `to` (radians, clockwise on screen)


static func texture(icon: String, color: Color, flat: bool = false) -> ImageTexture:
	var shapes := shapes_for(icon)
	var img := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(SIZE):
		for x in range(SIZE):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var alpha := 0.0
			for shape in shapes:
				alpha = maxf(alpha, coverage(shape, p, flat))
				if alpha >= 1.0:
					break
			if alpha > 0.0:
				img.set_pixel(x, y, Color(color.r, color.g, color.b, color.a * alpha))
	return ImageTexture.create_from_image(img)


# How much of the pixel at p a shape covers: 1 on the stroke, fading glow beside it (unless flat), 0 far away.
static func coverage(shape: Array, p: Vector2, flat: bool = false) -> float:
	var kind := str(shape[0])
	if kind == "disc":
		var inside := p.distance_to(Vector2(shape[1])) - float(shape[2])
		var sharp_d := clampf(0.5 - inside, 0.0, 1.0)
		return sharp_d if flat else maxf(sharp_d, _glow(maxf(inside, 0.0)))
	var d := distance(shape, p)
	var sharp := clampf(STROKE * 0.5 + 0.5 - d, 0.0, 1.0)
	return sharp if flat else maxf(sharp, _glow(d - STROKE * 0.5))


static func _glow(d: float) -> float:
	if d >= GLOW:
		return 0.0
	return GLOW_ALPHA * (1.0 - maxf(d, 0.0) / GLOW)


static func distance(shape: Array, p: Vector2) -> float:
	match str(shape[0]):
		"seg":
			return _segment_distance(p, Vector2(shape[1]), Vector2(shape[2]))
		"ring":
			return absf(p.distance_to(Vector2(shape[1])) - float(shape[2]))
		"arc":
			var c := Vector2(shape[1])
			var r := float(shape[2])
			var from := float(shape[3])
			var to := float(shape[4])
			var span := wrapf(to - from, 0.0, TAU)
			if wrapf((p - c).angle() - from, 0.0, TAU) <= span:
				return absf(p.distance_to(c) - r)
			var a := c + Vector2.from_angle(from) * r
			var b := c + Vector2.from_angle(to) * r
			return minf(p.distance_to(a), p.distance_to(b))
	return INF


static func _segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len2 := ab.length_squared()
	if len2 <= 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / len2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func _polyline(points: Array, closed: bool = false) -> Array:
	var out: Array = []
	for i in range(points.size() - 1):
		out.append(["seg", points[i], points[i + 1]])
	if closed and points.size() > 2:
		out.append(["seg", points[points.size() - 1], points[0]])
	return out


static func shapes_for(icon: String) -> Array:
	var c := Vector2(20, 20)
	match icon:
		"salvo":
			# A missile climbing to the upper right, with fins and an exhaust trail.
			return [["seg", Vector2(13, 27), Vector2(29, 11)], ["seg", Vector2(29, 11), Vector2(23, 12)], ["seg", Vector2(29, 11), Vector2(28, 17)],
				["seg", Vector2(13, 27), Vector2(10, 24)], ["seg", Vector2(13, 27), Vector2(16, 30)],
				["seg", Vector2(9, 31), Vector2(6, 34)]]
		"manual_fire":
			# Crosshair.
			return [["ring", c, 10.0], ["disc", c, 2.2], ["seg", Vector2(20, 3), Vector2(20, 12)], ["seg", Vector2(20, 28), Vector2(20, 37)],
				["seg", Vector2(3, 20), Vector2(12, 20)], ["seg", Vector2(28, 20), Vector2(37, 20)]]
		"ping":
			# A source with two wavefronts.
			return [["disc", Vector2(10, 20), 3.0], ["arc", Vector2(10, 20), 10.0, -0.9, 0.9], ["arc", Vector2(10, 20), 19.0, -0.8, 0.8]]
		"silent":
			# Wavefronts struck through.
			return [["disc", Vector2(10, 20), 3.0], ["arc", Vector2(10, 20), 10.0, -0.9, 0.9], ["arc", Vector2(10, 20), 19.0, -0.8, 0.8],
				["seg", Vector2(6, 34), Vector2(34, 6)]]
		"probe":
			# A small diamond trailing a dotted wake.
			return _polyline([Vector2(29, 7), Vector2(35, 13), Vector2(29, 19), Vector2(23, 13)], true) + [
				["disc", Vector2(19, 21), 1.6], ["disc", Vector2(13, 27), 1.6], ["disc", Vector2(7, 33), 1.6]]
		"pulse":
			# A diamond inside a ring burst.
			return _polyline([Vector2(20, 13), Vector2(27, 20), Vector2(20, 27), Vector2(13, 20)], true) + [
				["arc", c, 15.0, -2.4, -0.7], ["arc", c, 15.0, 0.7, 2.4]]
		"satellite":
			# Body with two solar panels.
			return _polyline([Vector2(16, 16), Vector2(24, 16), Vector2(24, 24), Vector2(16, 24)], true) + [
				["seg", Vector2(4, 13), Vector2(12, 13)], ["seg", Vector2(4, 27), Vector2(12, 27)], ["seg", Vector2(4, 13), Vector2(4, 27)], ["seg", Vector2(12, 13), Vector2(12, 27)], ["seg", Vector2(12, 20), Vector2(16, 20)],
				["seg", Vector2(28, 13), Vector2(36, 13)], ["seg", Vector2(28, 27), Vector2(36, 27)], ["seg", Vector2(28, 13), Vector2(28, 27)], ["seg", Vector2(36, 13), Vector2(36, 27)], ["seg", Vector2(24, 20), Vector2(28, 20)]]
		"mine":
			# A ring of pods round a sensor.
			var pods: Array = [["ring", c, 3.5]]
			for i in range(6):
				pods.append(["disc", c + Vector2.from_angle(TAU * float(i) / 6.0 - PI / 2.0) * 13.0, 2.8])
			return pods
		"broadside":
			# A hull side-on with its guns pointing out both ways.
			return _polyline([Vector2(5, 20), Vector2(11, 15), Vector2(32, 15), Vector2(36, 20), Vector2(32, 25), Vector2(11, 25)], true) + [
				["seg", Vector2(15, 15), Vector2(15, 7)], ["seg", Vector2(21, 15), Vector2(21, 7)], ["seg", Vector2(27, 15), Vector2(27, 7)],
				["seg", Vector2(15, 25), Vector2(15, 33)], ["seg", Vector2(21, 25), Vector2(21, 33)], ["seg", Vector2(27, 25), Vector2(27, 33)]]
		"commit":
			# Play.
			return _polyline([Vector2(13, 8), Vector2(32, 20), Vector2(13, 32)], true)
		"resume":
			# Pause bars becoming play.
			return [["seg", Vector2(9, 9), Vector2(9, 31)], ["seg", Vector2(15, 9), Vector2(15, 31)]] + _polyline([Vector2(21, 10), Vector2(35, 20), Vector2(21, 30)], true)
		"options":
			# Three sliders.
			return [["seg", Vector2(6, 10), Vector2(34, 10)], ["seg", Vector2(6, 20), Vector2(34, 20)], ["seg", Vector2(6, 30), Vector2(34, 30)],
				["disc", Vector2(26, 10), 3.4], ["disc", Vector2(13, 20), 3.4], ["disc", Vector2(22, 30), 3.4]]
		"campaign":
			# A flag on a staff.
			return [["seg", Vector2(10, 5), Vector2(10, 36)]] + _polyline([Vector2(10, 7), Vector2(32, 11), Vector2(10, 21)])
		"sync":
			# Two missiles side by side, leaving together.
			return [["seg", Vector2(8, 32), Vector2(8, 10)], ["seg", Vector2(8, 10), Vector2(4, 15)], ["seg", Vector2(8, 10), Vector2(12, 15)],
				["seg", Vector2(24, 32), Vector2(24, 10)], ["seg", Vector2(24, 10), Vector2(20, 15)], ["seg", Vector2(24, 10), Vector2(28, 15)],
				["seg", Vector2(32, 6), Vector2(32, 34)]]
		"wedge_level":
			# Ship seen end-on, wedge flat above and below.
			return [["disc", c, 3.0], ["seg", Vector2(5, 9), Vector2(35, 9)], ["seg", Vector2(5, 31), Vector2(35, 31)]]
		"wedge_port":
			# Wedge rolled to cover the port (left) side.
			return [["disc", c, 3.0], ["seg", Vector2(7, 5), Vector2(7, 35)], ["seg", Vector2(13, 9), Vector2(13, 31)]]
		"wedge_starboard":
			return [["disc", c, 3.0], ["seg", Vector2(33, 5), Vector2(33, 35)], ["seg", Vector2(27, 9), Vector2(27, 31)]]
		"cm_0":
			# Manual countermissiles: an open hand-off ring.
			return [["arc", c, 12.0, 0.6, -0.6]]
		"cm_1":
			return [["arc", c, 14.0, 0.0, TAU - 0.01], ["disc", c, 3.2]]
		"cm_2":
			return [["arc", c, 14.0, 0.0, TAU - 0.01], ["disc", Vector2(14, 20), 3.2], ["disc", Vector2(26, 20), 3.2]]
		"cm_3":
			return [["arc", c, 14.0, 0.0, TAU - 0.01], ["disc", Vector2(20, 13), 3.2], ["disc", Vector2(14, 24), 3.2], ["disc", Vector2(26, 24), 3.2]]
		"alert":
			# A lamp: filled for the alert colours.
			return [["disc", c, 8.0], ["ring", c, 13.5]]
		"formation":
			# Three ships in a wedge.
			return [["disc", Vector2(20, 9), 3.4], ["disc", Vector2(10, 28), 3.4], ["disc", Vector2(30, 28), 3.4], ["seg", Vector2(20, 9), Vector2(10, 28)], ["seg", Vector2(20, 9), Vector2(30, 28)]]
		"groups":
			# Stacked selection brackets.
			var brackets: Array = [["disc", c, 4.0]]
			brackets += _polyline([Vector2(6, 12), Vector2(6, 6), Vector2(12, 6)])
			brackets += _polyline([Vector2(28, 6), Vector2(34, 6), Vector2(34, 12)])
			brackets += _polyline([Vector2(6, 28), Vector2(6, 34), Vector2(12, 34)])
			brackets += _polyline([Vector2(28, 34), Vector2(34, 34), Vector2(34, 28)])
			return brackets
		"board":
			# Build 76: a boarding craft (chevron) closing on a hull, with a grapple line.
			return _polyline([Vector2(4, 32), Vector2(13, 27), Vector2(4, 22)]) + [["seg", Vector2(13, 27), Vector2(22, 22)]] + _polyline([
				Vector2(22, 8), Vector2(36, 8), Vector2(36, 22), Vector2(22, 22)], true) + [["disc", Vector2(29, 15), 2.6]]
		# Build 78: icons for the Weapons Options drawer.
		"ballistic":
			# A missile drifting with a dotted (unpowered) path behind it.
			return [["seg", Vector2(24, 16), Vector2(34, 6)], ["seg", Vector2(34, 6), Vector2(28, 7)], ["seg", Vector2(34, 6), Vector2(33, 12)],
				["disc", Vector2(18, 22), 1.6], ["disc", Vector2(12, 28), 1.6], ["disc", Vector2(6, 34), 1.6]]
		"off_bore":
			# A hull with a missile leaving at a right angle to its bore.
			return _polyline([Vector2(6, 26), Vector2(30, 26), Vector2(34, 30), Vector2(30, 34), Vector2(6, 34)], true) + [
				["seg", Vector2(18, 24), Vector2(18, 6)], ["seg", Vector2(18, 6), Vector2(14, 11)], ["seg", Vector2(18, 6), Vector2(22, 11)]]
		"wait_bear":
			# A firing arc with a target dot about to enter it.
			return [["seg", c, Vector2(36, 8)], ["seg", c, Vector2(36, 32)], ["arc", c, 13.0, -0.55, 0.55], ["disc", Vector2(31, 4), 2.6],
				["disc", c, 2.6]]
		"timer":
			# A stopwatch.
			return [["ring", Vector2(20, 22), 13.0], ["seg", Vector2(20, 22), Vector2(20, 13)], ["seg", Vector2(20, 22), Vector2(26, 26)],
				["seg", Vector2(17, 5), Vector2(23, 5)], ["seg", Vector2(20, 5), Vector2(20, 9)]]
		"spread":
			# One source fanning out to three targets.
			return [["disc", Vector2(6, 20), 3.0], ["seg", Vector2(8, 20), Vector2(30, 7)], ["seg", Vector2(8, 20), Vector2(32, 20)],
				["seg", Vector2(8, 20), Vector2(30, 33)], ["ring", Vector2(33, 6), 3.0], ["ring", Vector2(35, 20), 3.0], ["ring", Vector2(33, 34), 3.0]]
		"reserve":
			# Countermissiles held back behind a bar.
			return [["disc", Vector2(10, 14), 3.2], ["disc", Vector2(20, 14), 3.2], ["disc", Vector2(30, 14), 3.2],
				["seg", Vector2(4, 24), Vector2(36, 24)], ["disc", Vector2(15, 31), 3.2], ["disc", Vector2(25, 31), 3.2]]
		"escort":
			# A small ship's shield arc covering a larger one.
			return [["disc", Vector2(26, 22), 5.0], ["disc", Vector2(10, 12), 2.8], ["arc", Vector2(26, 22), 11.0, PI * 0.75, PI * 1.6]]
	# Unknown name: a plain ring, so a typo shows up without crashing.
	return [["ring", c, 10.0]]
