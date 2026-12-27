class_name MissileController
extends RefCounted

# HOUSE prototype until authoritative endurance values are available.
const BASE_POWERED_SECONDS := 20.0
const SECONDS_PER_SIZE := 2.5
const IMPACT_DISTANCE := 0.6
# Build 359: Finite lateral acceleration for missile course changes (seconds to swing velocity 90 deg).
const MISSILE_TURN_TIME_90 := 3.0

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

static func turn_accel(drive_speed: float) -> float:
	return (maxf(0.001, drive_speed) * sqrt(2.0)) / MISSILE_TURN_TIME_90

static func retarget_turn_time(cur_vel: Vector2, salvo_pos: Vector2, new_target_pos: Vector2, drive_speed: float, drift_vel: Vector2 = Vector2.ZERO) -> float:
	var delta := new_target_pos - salvo_pos
	if delta.length_squared() <= 1e-6 or cur_vel.length_squared() <= 1e-4:
		return 0.0
	var desired_vel := drift_vel + delta.normalized() * drive_speed
	return cur_vel.distance_to(desired_vel) / maxf(0.001, turn_accel(drive_speed))

static func can_reach_after_turn(cur_vel: Vector2, salvo_pos: Vector2, new_target_pos: Vector2, remaining_seconds: float, drive_speed: float, drift_vel: Vector2 = Vector2.ZERO) -> bool:
	var dist := salvo_pos.distance_to(new_target_pos)
	var turn_t := retarget_turn_time(cur_vel, salvo_pos, new_target_pos, drive_speed, drift_vel)
	return (turn_t + estimated_powered_time(dist, drive_speed)) <= remaining_seconds

static func estimate_flight_time(shooter_pos: Vector2, shooter_vel: Vector2, target_pos: Vector2, target_vel: Vector2, launch_delay: float, ballistic: bool, activation_delay: float, drive_speed: float, ballistic_launch_speed: float) -> Dictionary:
	var launch_pos := shooter_pos + shooter_vel * maxf(0.0, launch_delay)
	var target_at_launch := target_pos + target_vel * maxf(0.0, launch_delay)
	var coast_time := maxf(0.0, activation_delay) if ballistic else 0.0
	var launch_delta := target_at_launch - launch_pos
	var launch_dir := launch_delta.normalized() if launch_delta.length_squared() > 1e-6 else Vector2.RIGHT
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


static func min_coast_for_endurance(shooter_pos: Vector2, shooter_vel: Vector2, target_pos: Vector2, target_vel: Vector2, launch_delay: float, drive_speed: float, ballistic_launch_speed: float, endurance: float, base_coast: float = 0.0) -> Dictionary:
	var est0: Dictionary = estimate_flight_time(
		shooter_pos, shooter_vel, target_pos, target_vel,
		launch_delay, base_coast > 0.0, base_coast, drive_speed, ballistic_launch_speed)
	if float(est0["powered_time"]) <= endurance:
		return {"ok": true, "coast": base_coast, "est": est0}
	var lo: float = maxf(0.5, base_coast)
	var hi: float = -1.0
	for p_item in [2.0, 5.0, 10.0, 16.0, 24.0, 34.0, 46.0, 60.0]:
		var probe: float = float(p_item)
		if probe <= base_coast:
			continue
		var est_p: Dictionary = estimate_flight_time(
			shooter_pos, shooter_vel, target_pos, target_vel,
			launch_delay, true, probe, drive_speed, ballistic_launch_speed)
		if float(est_p["powered_time"]) <= endurance * 0.98:
			hi = probe
			break
		lo = probe
	if hi < 0.0:
		return {"ok": false, "coast": base_coast, "est": est0}
	for _it in range(6):
		var mid: float = (lo + hi) * 0.5
		var est_m: Dictionary = estimate_flight_time(
			shooter_pos, shooter_vel, target_pos, target_vel,
			launch_delay, true, mid, drive_speed, ballistic_launch_speed)
		if float(est_m["powered_time"]) <= endurance * 0.98:
			hi = mid
		else:
			lo = mid
	var best_coast: float = clampf(ceilf(hi * 2.0) * 0.5, maxf(0.5, base_coast), 60.0)
	var est_best: Dictionary = estimate_flight_time(
		shooter_pos, shooter_vel, target_pos, target_vel,
		launch_delay, true, best_coast, drive_speed, ballistic_launch_speed)
	return {"ok": float(est_best["powered_time"]) <= endurance, "coast": best_coast, "est": est_best}


static func _finish_tot_fail_plan(plan: Dictionary, cycle_seconds: float) -> Dictionary:
	var within_cyc: bool = float(plan["launch_delay"]) <= cycle_seconds + 0.01
	var within_end: bool = float(plan["powered_time"]) <= float(plan.get("endurance", 999.0))
	plan["within_cycle"] = within_cyc
	plan["within_endurance"] = within_end
	if not within_end:
		plan["reason"] = "OUT OF FUEL RANGE"
	elif not bool(plan["feasible"]):
		plan["reason"] = "TOO FAR — CLICK AUTO ToT"
	elif not within_cyc:
		plan["reason"] = "LATE — CLICK AUTO ToT"
	else:
		plan["reason"] = ""
	return plan


static func tot_launch_plan(shooter_pos: Vector2, shooter_vel: Vector2, target_pos: Vector2, target_vel: Vector2, desired_impact_delay: float, ballistic: bool, activation_delay: float, drive_speed: float, ballistic_launch_speed: float, cycle_seconds: float, endurance: float) -> Dictionary:
	var plan: Dictionary = launch_delay_for_impact(
		shooter_pos, shooter_vel, target_pos, target_vel,
		desired_impact_delay, ballistic, activation_delay, drive_speed, ballistic_launch_speed)
	plan["endurance"] = endurance
	plan["use_ballistic"] = ballistic
	plan["use_activation"] = activation_delay
	plan["stagger_mode"] = "launch" if bool(plan["feasible"]) else "none"
	plan["reason"] = ""
	var l_delay: float = float(plan["launch_delay"])
	var p_time: float = float(plan["powered_time"])
	if bool(plan["feasible"]) and l_delay <= cycle_seconds + 0.01 and p_time <= endurance:
		plan["within_cycle"] = true
		plan["within_endurance"] = true
		return plan
	# If this ship is much closer than the farthest salvo target, hold at half-cycle and stagger via ballistic coast.
	if bool(plan["feasible"]) and l_delay > cycle_seconds + 0.01:
		var clamped_launch: float = snappedf(clampf(cycle_seconds * 0.5, 0.0, cycle_seconds), 0.05)
		var coast_guess: float = clampf(l_delay - clamped_launch + (activation_delay if ballistic else 0.0), 0.5, 60.0)
		var est: Dictionary = {}
		for _it in range(6):
			est = estimate_flight_time(shooter_pos, shooter_vel, target_pos, target_vel, clamped_launch, true, coast_guess, drive_speed, ballistic_launch_speed)
			var delta_t: float = desired_impact_delay - (clamped_launch + float(est["flight_time"]))
			coast_guess = clampf(coast_guess + delta_t, 0.5, 60.0)
		est = estimate_flight_time(shooter_pos, shooter_vel, target_pos, target_vel, clamped_launch, true, coast_guess, drive_speed, ballistic_launch_speed)
		var coast_snapped: float = snappedf(coast_guess, 0.1)
		var est_p_time: float = float(est["powered_time"])
		if est_p_time <= endurance:
			return {
				"launch_delay": clamped_launch,
				"estimated_impact_delay": clamped_launch + float(est["flight_time"]),
				"powered_time": est_p_time,
				"powered_distance": float(est["powered_distance"]),
				"feasible": true,
				"within_cycle": true,
				"within_endurance": true,
				"endurance": endurance,
				"use_ballistic": true,
				"use_activation": coast_snapped,
				"stagger_mode": "coast",
				"reason": "",
			}
	# Auto-coast range extension: if powered flight exceeds endurance (or launch was tight), coast closer first.
	var base_c: float = activation_delay if ballistic else 0.0
	var mc: Dictionary = min_coast_for_endurance(
		shooter_pos, shooter_vel, target_pos, target_vel,
		0.0, drive_speed, ballistic_launch_speed, endurance, base_c)
	if bool(mc["ok"]):
		var need_coast: float = maxf(0.5, float(mc["coast"]))
		var ext_plan: Dictionary = launch_delay_for_impact(
			shooter_pos, shooter_vel, target_pos, target_vel,
			desired_impact_delay, true, need_coast, drive_speed, ballistic_launch_speed)
		var ext_ld: float = float(ext_plan["launch_delay"])
		var ext_pt: float = float(ext_plan["powered_time"])
		if bool(ext_plan["feasible"]) and ext_ld <= cycle_seconds + 0.01 and ext_pt <= endurance:
			ext_plan["endurance"] = endurance
			ext_plan["within_cycle"] = true
			ext_plan["within_endurance"] = true
			ext_plan["use_ballistic"] = true
			ext_plan["use_activation"] = snappedf(need_coast, 0.1)
			ext_plan["stagger_mode"] = "coast"
			ext_plan["reason"] = ""
			return ext_plan
		if bool(ext_plan["feasible"]) and ext_ld > cycle_seconds + 0.01:
			var cl2: float = snappedf(clampf(cycle_seconds * 0.5, 0.0, cycle_seconds), 0.05)
			var cg2: float = clampf(maxf(need_coast, ext_ld - cl2 + need_coast), 0.5, 60.0)
			var est2: Dictionary = {}
			for _it2 in range(6):
				est2 = estimate_flight_time(shooter_pos, shooter_vel, target_pos, target_vel, cl2, true, cg2, drive_speed, ballistic_launch_speed)
				var dt2: float = desired_impact_delay - (cl2 + float(est2["flight_time"]))
				cg2 = clampf(cg2 + dt2, need_coast, 60.0)
			est2 = estimate_flight_time(shooter_pos, shooter_vel, target_pos, target_vel, cl2, true, cg2, drive_speed, ballistic_launch_speed)
			var pt2: float = float(est2["powered_time"])
			if pt2 <= endurance:
				return {
					"launch_delay": cl2,
					"estimated_impact_delay": cl2 + float(est2["flight_time"]),
					"powered_time": pt2,
					"powered_distance": float(est2["powered_distance"]),
					"feasible": true,
					"within_cycle": true,
					"within_endurance": true,
					"endurance": endurance,
					"use_ballistic": true,
					"use_activation": snappedf(cg2, 0.1),
					"stagger_mode": "coast",
					"reason": "",
				}
		ext_plan["endurance"] = endurance
		ext_plan["use_ballistic"] = true
		ext_plan["use_activation"] = snappedf(need_coast, 0.1)
		ext_plan["stagger_mode"] = "coast"
		if ext_pt <= endurance:
			return _finish_tot_fail_plan(ext_plan, cycle_seconds)
	return _finish_tot_fail_plan(plan, cycle_seconds)


static func auto_tot_impact_delay(ship_entries: Array, base_launch_t: float, ballistic: bool, activation_delay: float, drive_speed: float, ballistic_launch_speed: float) -> float:
	if ship_entries.is_empty():
		return 20.0
	var max_imp: float = 0.0
	for item in ship_entries:
		var e: Dictionary = item
		var sp: Vector2 = Vector2(e["pos"])
		var sv: Vector2 = Vector2(e["vel"])
		var tp: Vector2 = Vector2(e["target_pos"])
		var tv: Vector2 = Vector2(e["target_vel"])
		var endur: float = float(e.get("endurance", 999.0))
		var est: Dictionary = estimate_flight_time(sp, sv, tp, tv, base_launch_t, ballistic, activation_delay, drive_speed, ballistic_launch_speed)
		if float(est["powered_time"]) > endur:
			var mc: Dictionary = min_coast_for_endurance(sp, sv, tp, tv, base_launch_t, drive_speed, ballistic_launch_speed, endur, activation_delay if ballistic else 0.0)
			if bool(mc["ok"]):
				est = mc["est"] as Dictionary
		var imp_t: float = maxf(0.0, base_launch_t) + float(est["flight_time"])
		if imp_t > max_imp:
			max_imp = imp_t
	return snappedf(clampf(max_imp + 0.5, 5.0, 120.0), 0.5)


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
			var act_delta: Vector2 = target_pos - Vector2(m["pos"])
			var activation_dir: Vector2 = act_delta.normalized() if act_delta.length_squared() > 1e-6 else (Vector2(m["vel"]).normalized() if Vector2(m["vel"]).length_squared() > 1e-6 else Vector2.RIGHT)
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
	var aim_delta: Vector2 = aim - Vector2(m["pos"])
	var aim_dir: Vector2 = aim_delta.normalized() if aim_delta.length_squared() > 1e-6 else Vector2.RIGHT
	var desired_vel: Vector2 = Vector2(m.get("drift_velocity", Vector2.ZERO)) + aim_dir * drive_speed
	var cur_vel: Vector2 = Vector2(m.get("vel", Vector2.ZERO))
	if cur_vel.length_squared() <= 1e-4:
		m["vel"] = desired_vel
	else:
		m["vel"] = cur_vel.move_toward(desired_vel, turn_accel(drive_speed) * dt)
	m["pos"] = Vector2(m["pos"]) + Vector2(m["vel"]) * dt
	return {"outcome": "keep", "activated": false, "exhausted": false, "dist": dist}
