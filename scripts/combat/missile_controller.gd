class_name MissileController
extends RefCounted

# HOUSE prototype until authoritative endurance values are available.
const BASE_POWERED_SECONDS := 20.0
const SECONDS_PER_SIZE := 2.5
const IMPACT_DISTANCE := 0.6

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


# Advances one salvo by dt seconds toward target_pos / target_vel.
# Build 93: when powered endurance runs out, the salvo keeps its current flight velocity and heading
# (turning ballistic under inertia) until it hits a ship or leaves the battle map (checked in playtest.gd).
# Returns {"outcome": "keep" | "impact" | "drop", "activated": bool, "exhausted": bool, "dist": float}.
static func step_salvo(m: Dictionary, target_pos: Vector2, target_vel: Vector2, game_time: float, dt: float, drive_speed: float, _start_range: float, impact_dist: float = IMPACT_DISTANCE) -> Dictionary:
	var activated := false
	if not bool(m.get("powered", true)):
		m["pos"] = Vector2(m["pos"]) + Vector2(m["vel"]) * dt
		if not bool(m.get("drive_exhausted", false)) and game_time >= float(m.get("activation_time", game_time)):
			m["powered"] = true
			var activation_dir: Vector2 = (target_pos - Vector2(m["pos"])).normalized()
			m["vel"] = Vector2(m.get("drift_velocity", Vector2.ZERO)) + activation_dir * drive_speed
			activated = true
		if bool(m.get("drive_exhausted", false)):
			var drift_dist: float = Vector2(m["pos"]).distance_to(target_pos)
			if drift_dist < impact_dist:
				return {"outcome": "impact", "activated": activated, "exhausted": false, "dist": drift_dist}
		return {"outcome": "keep", "activated": activated, "exhausted": false, "dist": Vector2(m["pos"]).distance_to(target_pos)}
	var dist: float = Vector2(m["pos"]).distance_to(target_pos)
	m["powered_seconds_remaining"] = maxf(0.0, float(m.get("powered_seconds_remaining", 0.0)) - dt)
	if float(m["powered_seconds_remaining"]) <= 0.0 and dist >= impact_dist:
		m["powered"] = false
		m["drive_exhausted"] = true
		# Build 93: keep current flight velocity (heading & speed) instead of snapping to launcher drift.
		m["pos"] = Vector2(m["pos"]) + Vector2(m["vel"]) * dt
		return {"outcome": "keep", "activated": false, "exhausted": true, "dist": dist}
	if dist < impact_dist:
		return {"outcome": "impact", "activated": false, "exhausted": false, "dist": dist}
	var t_go := dist / maxf(0.001, drive_speed)
	var aim: Vector2 = target_pos + target_vel * t_go
	m["vel"] = Vector2(m.get("drift_velocity", Vector2.ZERO)) + (aim - Vector2(m["pos"])).normalized() * drive_speed
	m["pos"] = Vector2(m["pos"]) + Vector2(m["vel"]) * dt
	return {"outcome": "keep", "activated": false, "exhausted": false, "dist": dist}
