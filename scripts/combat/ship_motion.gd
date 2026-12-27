# Ship velocity update. Pure function, so it can be unit-tested without the scene.
class_name ShipMotion
extends RefCounted


const PIVOT_DEG_PER_RATING := 4.5


# Moves velocity toward the throttle target along the facing. Speed changes by at most max_dv per step,
# so a ship reaches its set speed smoothly and does not overshoot it.
static func next_velocity(vel: Vector2, facing: float, target_speed: float, max_dv: float) -> Vector2:
	var target_vel := Vector2.from_angle(facing) * target_speed
	return vel + (target_vel - vel).limit_length(max_dv)


# Rotational inertia multiplier by hull class (with hull_boxes fallback for capital-tonnage hulls).
static func class_inertia_multiplier(ship_class: String, hull_boxes: int = 180) -> float:
	var cls: String = ship_class.strip_edges().to_upper()
	match cls:
		"LAC", "SC":
			return 1.25
		"DD", "DD(P)", "FG":
			return 1.10
		"CL":
			return 1.00
		"CA":
			return 0.72 if hull_boxes >= 230 else 0.88
		"BC":
			return 0.72
		"CLAC", "AMC":
			return 0.62
		"DN", "BB", "SD", "SD(P)":
			return 0.50
		"AUX", "M", "P", "SB":
			return 0.45
	if hull_boxes <= 75:
		return 1.25
	if hull_boxes <= 135:
		return 1.10
	if hull_boxes <= 160:
		return 1.00
	if hull_boxes <= 225:
		return 0.88
	if hull_boxes <= 360:
		return 0.72
	if hull_boxes <= 460:
		return 0.62
	return 0.50


# Vacuum hull pivot rate (deg/s): independent of linear speed, scaled by pivot track, class inertia, Helm, fatigue, and overthrust.
static func pivot_rate_deg(pivot_rating: int, ship_class: String, hull_boxes: int = 180, helm_grade: String = "AVG", tired: bool = false, overthrust_turn_mult: float = 1.0) -> float:
	var rating: float = maxf(0.5, float(pivot_rating))
	var helm_mult: float = float({"POOR": 0.85, "AVG": 1.0, "VETERAN": 1.08, "ELITE": 1.15}.get(helm_grade, 1.0))
	var fatigue_mult: float = 0.85 if tired else 1.0
	return maxf(1.5, PIVOT_DEG_PER_RATING * rating * class_inertia_multiplier(ship_class, hull_boxes) * helm_mult * fatigue_mult * overthrust_turn_mult)


static func pivot_rate_rad(pivot_rating: int, ship_class: String, hull_boxes: int = 180, helm_grade: String = "AVG", tired: bool = false, overthrust_turn_mult: float = 1.0) -> float:
	return deg_to_rad(pivot_rate_deg(pivot_rating, ship_class, hull_boxes, helm_grade, tired, overthrust_turn_mult))


static func turn_seconds(from_heading: float, to_heading: float, rate_rad: float) -> float:
	return absf(wrapf(to_heading - from_heading, -PI, PI)) / maxf(0.0001, rate_rad)
