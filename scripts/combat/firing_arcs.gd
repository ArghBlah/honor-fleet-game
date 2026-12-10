# Two-dimensional firing arcs. Each mount covers a sector relative to the ship's facing.
# Approximation of the rulebook's firing arc diagrams (C1.2), which use altitude; the sectors here are planar.
# Every value here must match what _draw_arcs shows, so the picture and the rule agree.
class_name FiringArcs
extends RefCounted

# Mount -> [centre relative to facing (radians), half-width (degrees)].
# Forward and aft hammerheads cover 60 degrees each; broadsides cover 120 degrees each. Together they cover the full circle.
const MOUNT_SECTORS := {
	"forward_hammerhead": [0.0, 30.0],
	"aft_hammerhead": [PI, 30.0],
	"port_broadside": [-PI / 2.0, 60.0],
	"starboard_broadside": [PI / 2.0, 60.0],
	"weapon_mount": [0.0, 180.0],
}


# True if a bearing (radians, relative to the ship's facing) lies inside a sector.
static func in_sector(relative_bearing: float, centre: float, half_width_deg: float) -> bool:
	if half_width_deg >= 180.0:
		return true
	var diff := wrapf(relative_bearing - centre, -PI, PI)
	return absf(diff) <= deg_to_rad(half_width_deg)


# True if the named mount bears on the target. Unknown mount names do not bear.
static func mount_bears(facing: float, from: Vector2, to: Vector2, mount: String) -> bool:
	if not MOUNT_SECTORS.has(mount):
		return false
	var spec: Array = MOUNT_SECTORS[mount]
	var relative := wrapf((to - from).angle() - facing, -PI, PI)
	return in_sector(relative, float(spec[0]), float(spec[1]))
