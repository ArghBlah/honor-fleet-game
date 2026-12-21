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


# Returns [centre_rad, half_width_deg] for a mount, honoring per-class ship JSON overrides
# under ship_data["mounts"][mount]["arc"] = {"center_deg": float, "half_width_deg": float} (Phase 3 calibration).
static func mount_sector(mount: String, ship_data: Dictionary = {}) -> Array:
	if not MOUNT_SECTORS.has(mount):
		return []
	var base: Array = MOUNT_SECTORS[mount]
	var mounts_d: Dictionary = ship_data.get("mounts", {}) if typeof(ship_data.get("mounts", null)) == TYPE_DICTIONARY else {}
	if mounts_d.has(mount) and typeof(mounts_d[mount]) == TYPE_DICTIONARY:
		var m_d: Dictionary = mounts_d[mount]
		var arc_v = m_d.get("arc", null)
		if typeof(arc_v) == TYPE_DICTIONARY:
			var arc_d: Dictionary = arc_v
			var c_rad: float = deg_to_rad(float(arc_d.get("center_deg", rad_to_deg(float(base[0])))))
			var hw_deg: float = clampf(float(arc_d.get("half_width_deg", float(base[1]))), 5.0, 180.0)
			return [c_rad, hw_deg]
	return base


# True if the named mount bears on the target. Unknown mount names do not bear.
static func mount_bears(facing: float, from: Vector2, to: Vector2, mount: String, ship_data: Dictionary = {}) -> bool:
	var spec: Array = mount_sector(mount, ship_data)
	if spec.size() < 2:
		return false
	var relative := wrapf((to - from).angle() - facing, -PI, PI)
	return in_sector(relative, float(spec[0]), float(spec[1]))
