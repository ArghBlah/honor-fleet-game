class_name MissileController
extends RefCounted

# HOUSE prototype until authoritative endurance values are available.
const BASE_POWERED_SECONDS := 20.0
const SECONDS_PER_SIZE := 2.5

static func powered_endurance_for_size(missile_size: int) -> float:
	return BASE_POWERED_SECONDS + maxf(0.0, float(missile_size)) * SECONDS_PER_SIZE

# Named launch timing bands within a planning cycle: thirds of the cycle, so the
# Early/Middle/Late presets (T+0, T+5, T+10 on a 10 s cycle) map to their own band.
static func timing_band(t: float, cycle_seconds: float = 10.0) -> String:
	var third := cycle_seconds / 3.0
	if t < third:
		return "Early"
	if t < 2.0 * third:
		return "Middle"
	return "Late"


static func powered_range(remaining_seconds: float, drive_speed: float) -> float:
	return maxf(0.0, remaining_seconds) * drive_speed

static func estimated_powered_time(distance: float, drive_speed: float) -> float:
	if drive_speed <= 0.0:
		return INF
	return maxf(0.0, distance) / drive_speed

static func can_reach(distance: float, remaining_seconds: float, drive_speed: float) -> bool:
	return estimated_powered_time(distance, drive_speed) <= remaining_seconds

static func estimate_flight_time(shooter_pos: Vector2, shooter_vel: Vector2, target_pos: Vector2, target_vel: Vector2, launch_delay: float, ballistic: bool, activation_delay: float, drive_speed: float, ballistic_launch_speed: float) -> Dictionary:
	var launch_pos := shooter_pos + shooter_vel * maxf(0.0, launch_delay)
	var target_at_launch := target_pos + target_vel * maxf(0.0, launch_delay)
	var coast_time := maxf(0.0, activation_delay) if ballistic else 0.0
	var launch_dir := (target_at_launch - launch_pos).normalized()
	var coast_velocity := shooter_vel + launch_dir * ballistic_launch_speed
	var activation_pos := launch_pos + coast_velocity * coast_time
	var target_at_activation := target_pos + target_vel * (maxf(0.0, launch_delay) + coast_time)
	var powered_distance := activation_pos.distance_to(target_at_activation)
	var powered_time := estimated_powered_time(powered_distance, drive_speed)
	return {
		"flight_time": coast_time + powered_time,
		"coast_time": coast_time,
		"powered_time": powered_time,
		"powered_distance": powered_distance,
	}

static func launch_delay_for_impact(shooter_pos: Vector2, shooter_vel: Vector2, target_pos: Vector2, target_vel: Vector2, desired_impact_delay: float, ballistic: bool, activation_delay: float, drive_speed: float, ballistic_launch_speed: float) -> Dictionary:
	var launch_delay := maxf(0.0, desired_impact_delay * 0.5)
	var estimate := {}
	for _iteration in range(6):
		estimate = estimate_flight_time(shooter_pos, shooter_vel, target_pos, target_vel, launch_delay, ballistic, activation_delay, drive_speed, ballistic_launch_speed)
		launch_delay = desired_impact_delay - float(estimate["flight_time"])
	var feasible := launch_delay >= 0.0
	launch_delay = maxf(0.0, launch_delay)
	estimate = estimate_flight_time(shooter_pos, shooter_vel, target_pos, target_vel, launch_delay, ballistic, activation_delay, drive_speed, ballistic_launch_speed)
	return {
		"launch_delay": launch_delay,
		"estimated_impact_delay": launch_delay + float(estimate["flight_time"]),
		"powered_time": float(estimate["powered_time"]),
		"powered_distance": float(estimate["powered_distance"]),
		"feasible": feasible,
	}
