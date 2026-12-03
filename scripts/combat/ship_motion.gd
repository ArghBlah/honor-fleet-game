# Ship velocity update. Pure function, so it can be unit-tested without the scene.
class_name ShipMotion
extends RefCounted


# Moves velocity toward the throttle target along the facing. Speed changes by at most max_dv per step,
# so a ship reaches its set speed smoothly and does not overshoot it.
static func next_velocity(vel: Vector2, facing: float, target_speed: float, max_dv: float) -> Vector2:
	var target_vel := Vector2.from_angle(facing) * target_speed
	return vel + (target_vel - vel).limit_length(max_dv)
