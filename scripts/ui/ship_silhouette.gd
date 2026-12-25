extends RefCounted

# Ship silhouettes for the battle map (Build 69, section 6e item 9).
# Honorverse warships read as a dumbbell: a hammerhead at each end (impeller rings, chase weapons)
# joined by a narrower spine that carries the broadsides. Drawn in code; no image files.
#
# Size comes from class mass on a log scale (owner: mass, iterate on the look):
#   ~12,000 t                x0.5 (the floor)
#   ~80,000 t                x0.8
#   ~900,000 t               x1.4
#   ~7,500,000 t             x1.9
# Unknown mass draws at x1.0.

const LOG_SMALL := 4.6     # log10 tons that draws at SCALE_SMALL (40,000 t)
const LOG_BIG := 6.9       # log10 tons that draws at SCALE_BIG (~8,000,000 t)
const SCALE_SMALL := 0.56
const SCALE_BIG := 1.92
const SCALE_MIN := 0.44
const SCALE_MAX := 2.45


static func size_factor(tons: int) -> float:
	if tons <= 0:
		return 1.0
	var t := (log(float(tons)) / log(10.0) - LOG_SMALL) / (LOG_BIG - LOG_SMALL)
	return clampf(lerpf(SCALE_SMALL, SCALE_BIG, t), SCALE_MIN, SCALE_MAX)


# 0 for the lightest ships, 1 for the heaviest: small ships are slim, wallers chunky.
static func heft(tons: int) -> float:
	if tons <= 0:
		return 0.4
	return clampf((log(float(tons)) / log(10.0) - LOG_SMALL) / (LOG_BIG - LOG_SMALL), 0.0, 1.0)


# Outline in ship space: x forward, y to starboard, nose at x = +1, stern at x = -1.
# The forward hammerhead is a little larger than the aft one, so the facing reads at a glance.
static func outline(tons: int) -> PackedVector2Array:
	var h := heft(tons)
	var fwd := lerpf(0.26, 0.40, h)     # forward hammerhead half-width
	var aft := fwd * 0.86               # aft hammerhead half-width
	var waist := lerpf(0.08, 0.15, h)   # spine half-width
	var head := lerpf(0.36, 0.30, h)    # hammerhead length (share of the half-length)
	var fwd_start := 1.0 - head
	var aft_start := -1.0 + head * 0.9
	var right: Array = [
		Vector2(1.0, fwd * 0.55),            # blunt nose
		Vector2(1.0 - head * 0.3, fwd),
		Vector2(fwd_start, fwd),
		Vector2(fwd_start - 0.06, waist),    # into the spine
		Vector2(aft_start + 0.06, waist),
		Vector2(aft_start, aft),             # aft hammerhead
		Vector2(-1.0 + head * 0.15, aft),
		Vector2(-1.0, aft * 0.7),            # flat stern
	]
	var pts := PackedVector2Array()
	for p in right:
		pts.append(p)
	for i in range(right.size() - 1, -1, -1):
		var p: Vector2 = right[i]
		pts.append(Vector2(p.x, -p.y))
	return pts


# Outline placed on screen: centre, facing (radians) and half-length in pixels.
static func placed(tons: int, centre: Vector2, facing: float, half_length: float) -> PackedVector2Array:
	return place_points(outline(tons), centre, facing, half_length)


# Any ship-space points placed on screen the same way as the outline.
static func place_points(points: PackedVector2Array, centre: Vector2, facing: float, half_length: float) -> PackedVector2Array:
	var fwd := Vector2.from_angle(facing)
	var stbd := fwd.rotated(PI / 2.0)
	var out := PackedVector2Array()
	for p in points:
		out.append(centre + fwd * p.x * half_length + stbd * p.y * half_length)
	return out


# Build 73 (section 6e item 10): impeller ring marks, two short bars across each hammerhead where
# the books put the impeller rings. Ship space, in pairs: [a0, b0, a1, b1, ...].
static func impeller_bars(tons: int) -> PackedVector2Array:
	var h := heft(tons)
	var fwd := lerpf(0.26, 0.40, h)
	var aft := fwd * 0.86
	var head := lerpf(0.36, 0.30, h)
	var fwd_start := 1.0 - head
	var aft_start := -1.0 + head * 0.9
	var pts := PackedVector2Array()
	for x in [fwd_start + head * 0.3, fwd_start + head * 0.62]:
		pts.append(Vector2(float(x), -fwd * 0.9))
		pts.append(Vector2(float(x), fwd * 0.9))
	for x in [aft_start - head * 0.25, aft_start - head * 0.55]:
		pts.append(Vector2(float(x), -aft * 0.9))
		pts.append(Vector2(float(x), aft * 0.9))
	return pts


# Build 73: the impeller wedge seen from above, a soft band over the hull that runs past both ends
# and opens wider at the bow (the wedge's open "throat") than at the stern (the narrower "kilt").
static func wedge(tons: int) -> PackedVector2Array:
	var h := heft(tons)
	var w := lerpf(0.26, 0.40, h)
	return PackedVector2Array([
		Vector2(1.35, -w * 1.55), Vector2(1.35, w * 1.55),
		Vector2(-1.25, w * 1.05), Vector2(-1.25, -w * 1.05),
	])


# Build 73: unidentified contacts are a plain diamond of one fixed size, so neither size nor shape
# gives the class away. Screen space around the centre; `r` is the half-size in pixels.
static func diamond(centre: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([
		centre + Vector2(0, -r), centre + Vector2(r, 0), centre + Vector2(0, r), centre + Vector2(-r, 0),
	])


# Build 75: the sidewall on one flank, a gently bowed line standing off the hull from stern to bow.
# side_sign: +1 starboard, -1 port. `lift` pushes it further out (0 = resting place); ship space.
static func sidewall_band(tons: int, side_sign: float, lift: float = 0.0) -> PackedVector2Array:
	var w := lerpf(0.26, 0.40, heft(tons))
	var pts := PackedVector2Array()
	var steps := 10
	for i in range(steps + 1):
		var x := lerpf(-1.15, 1.15, float(i) / float(steps))
		var y := w * 1.3 + 0.12 * (1.0 - x * x / 1.3225) + lift
		pts.append(Vector2(x, side_sign * y))
	return pts


# Build 75: where a beam volley leaves the hull, in ship space. `local_dir` is the direction to the
# target in the ship's own frame (x forward, y starboard). Ahead or astern: the hammerhead face.
# Otherwise: the flank of the spine, where the broadside beams sit.
static func muzzle_point(tons: int, local_dir: Vector2) -> Vector2:
	var a := absf(local_dir.angle())
	if a < PI / 4.0:
		return Vector2(1.02, 0.0)
	if a > PI * 0.75:
		return Vector2(-1.02, 0.0)
	var waist := lerpf(0.08, 0.15, heft(tons))
	return Vector2(clampf(local_dir.x * 0.3, -0.3, 0.3), signf(local_dir.y) * (waist + 0.02))


# Build 134: Honorverse merchant freighter / transport silhouette (wide segmented cargo hull,
# tapered command prow, narrower engine waist, and flared impeller stern). Ship space: x forward.
static func transport_outline() -> PackedVector2Array:
	var right: Array = [
		Vector2(1.0, 0.16),             # blunt command prow
		Vector2(0.74, 0.28),
		Vector2(0.56, 0.28),            # forward neck
		Vector2(0.50, 0.46),            # wide cargo bay front shoulder
		Vector2(-0.48, 0.46),           # wide cargo bay aft shoulder
		Vector2(-0.56, 0.24),           # engine waist
		Vector2(-0.74, 0.24),
		Vector2(-0.82, 0.36),           # flared impeller stern ring
		Vector2(-1.0, 0.30),            # flat stern
	]
	var pts := PackedVector2Array()
	for p in right:
		pts.append(p)
	for i in range(right.size() - 1, -1, -1):
		var p: Vector2 = right[i]
		pts.append(Vector2(p.x, -p.y))
	return pts


# Build 134: Cargo-pod bulkhead ribs & center spine for merchant transports. Pairs: [a0, b0, ...].
static func transport_cargo_ribs() -> PackedVector2Array:
	var pts := PackedVector2Array()
	for x in [0.26, 0.0, -0.26]:
		pts.append(Vector2(float(x), -0.43))
		pts.append(Vector2(float(x), 0.43))
	# Central cargo spine
	pts.append(Vector2(0.46, 0.0))
	pts.append(Vector2(-0.46, 0.0))
	return pts


# Build 145: Sleek multi-crew LAC Squadron dart/chevron silhouette.
static func lac_outline() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(1.0, 0.0),
		Vector2(0.18, 0.34),
		Vector2(-0.62, 0.46),
		Vector2(-1.0, 0.28),
		Vector2(-0.74, 0.0),
		Vector2(-1.0, -0.28),
		Vector2(-0.62, -0.46),
		Vector2(0.18, -0.34),
	])


# Build 145: Broad CLAC Carrier silhouette with cavernous midship LAC hangar bays.
static func clac_outline() -> PackedVector2Array:
	var right: Array = [
		Vector2(1.0, 0.24),
		Vector2(0.76, 0.42),
		Vector2(0.58, 0.42),
		Vector2(0.50, 0.34),
		Vector2(0.42, 0.48),
		Vector2(-0.44, 0.48),
		Vector2(-0.54, 0.32),
		Vector2(-0.64, 0.40),
		Vector2(-0.88, 0.40),
		Vector2(-1.0, 0.26),
	]
	var pts := PackedVector2Array()
	for p in right:
		pts.append(p)
	for i in range(right.size() - 1, -1, -1):
		var p: Vector2 = right[i]
		pts.append(Vector2(p.x, -p.y))
	return pts


# Build 145: Twin hangar bay deck lines along the CLAC spine. Pairs: [a0, b0, ...].
static func clac_bay_marks() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(0.34, -0.26), Vector2(-0.36, -0.26),
		Vector2(0.34, 0.26), Vector2(-0.36, 0.26),
		Vector2(0.0, -0.42), Vector2(0.0, 0.42),
	])
