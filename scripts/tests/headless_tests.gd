# Headless unit tests for the combat math that does not need the UI scene.
# Run from the project folder:
#   godot --headless --path . -s res://scripts/tests/headless_tests.gd
# Exit code 0 means every check passed; 1 means at least one failed.
extends SceneTree

const MissileControllerType = preload("res://scripts/combat/missile_controller.gd")
const DamageResolverType = preload("res://scripts/damage_resolver.gd")
const HitLocationGridType = preload("res://scripts/hit_location_grid.gd")
const ShipDamageStateType = preload("res://scripts/ship_damage_state.gd")
const ContactManagerType = preload("res://scripts/sensors/contact_manager.gd")

# ContactManager.Quality values, copied so the test does not depend on enum access through preload.
const Q_UNDETECTED := 0
const Q_DETECTED := 2
const Q_TARGET_QUALITY := 5
const Q_LOST := 6

var passes := 0
var failures := 0


func _initialize() -> void:
	_test_endurance()
	_test_ballistic_coast_uses_no_powered_time()
	_test_launch_delay_for_impact()
	_test_core_hits_double_damage()
	_test_weapon_hits_destroy_tubes()
	_test_damage_is_deterministic_for_a_seed()
	_test_hit_grid_validity()
	_test_contact_quality_progression()
	_test_damage_state_counts()
	_test_timing_bands()
	_test_tube_status()
	_test_meter_segments()
	_test_ship_motion()
	_test_control_groups()
	_test_timeline_mapping()
	print("Headless tests: %d passed, %d failed." % [passes, failures])
	quit(1 if failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if condition:
		passes += 1
	else:
		failures += 1
		printerr("FAIL: " + label)


func _grid_with_rows(rows: Array) -> HitLocationGrid:
	var grid := HitLocationGrid.new()
	for row in rows:
		grid.rows.append(row)
	return grid


func _ship(hull: int, grid: HitLocationGridType, tubes: int) -> Dictionary:
	var launchers: Array = []
	for i in range(tubes):
		launchers.append({"id": "tube-%02d" % (i + 1), "ready_at": 0.0})
	return {"hull": hull, "hit_grid": grid, "launcher_boxes": launchers, "magazine": 50}


func _test_endurance() -> void:
	_check(is_equal_approx(MissileControllerType.powered_endurance_for_size(4), 30.0), "size-4 missile has 30 powered seconds")
	_check(is_equal_approx(MissileControllerType.powered_range(30.0, 6.0), 180.0), "30 s at drive speed 6 gives 180 units")
	_check(MissileControllerType.can_reach(120.0, 30.0, 6.0), "120 units is reachable in 30 s at speed 6")
	_check(not MissileControllerType.can_reach(200.0, 30.0, 6.0), "200 units is not reachable in 30 s at speed 6")


func _test_ballistic_coast_uses_no_powered_time() -> void:
	# Shooter at origin, stationary target at (60, 0), coast 5 s at 3 units/s, then powered at speed 6.
	var est: Dictionary = MissileControllerType.estimate_flight_time(
		Vector2.ZERO, Vector2.ZERO, Vector2(60.0, 0.0), Vector2.ZERO, 0.0, true, 5.0, 6.0, 3.0)
	_check(is_equal_approx(float(est["coast_time"]), 5.0), "ballistic coast time equals activation delay")
	_check(is_equal_approx(float(est["powered_distance"]), 45.0), "powered leg covers the 45 units left after coasting 15")
	_check(is_equal_approx(float(est["powered_time"]), 7.5), "powered time is 45 / 6 = 7.5 s, separate from coast")


func _test_launch_delay_for_impact() -> void:
	var ok: Dictionary = MissileControllerType.launch_delay_for_impact(
		Vector2.ZERO, Vector2.ZERO, Vector2(60.0, 0.0), Vector2.ZERO, 12.0, false, 0.0, 6.0, 3.0)
	_check(bool(ok["feasible"]), "12 s impact on a 60-unit target at speed 6 is feasible")
	_check(is_equal_approx(float(ok["launch_delay"]), 2.0), "launch 2 s after the cycle start for a 12 s impact")
	var late: Dictionary = MissileControllerType.launch_delay_for_impact(
		Vector2.ZERO, Vector2.ZERO, Vector2(60.0, 0.0), Vector2.ZERO, 5.0, false, 0.0, 6.0, 3.0)
	_check(not bool(late["feasible"]), "5 s impact on a 10 s powered flight is not feasible")
	_check(is_equal_approx(float(late["launch_delay"]), 0.0), "infeasible launch delay is clamped to zero")


func _test_core_hits_double_damage() -> void:
	# Every roll lands on a core location (SI), so a size-4 hit does 1 base damage doubled to 2.
	var grid := _grid_with_rows([{"low": 2, "high": 20, "locations": ["SI"]}])
	var ship := _ship(100, grid, 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var result: Dictionary = DamageResolverType.apply_hits(ship, 3, 4, rng)
	_check(int(result["core_hits"]) == 3, "three core hits recorded")
	_check(int(result["hull_damage"]) == 6, "core hits double damage: 3 hits x 2 = 6")
	_check(int(ship["hull"]) == 94, "hull reduced by the core damage")


func _test_weapon_hits_destroy_tubes() -> void:
	var grid := _grid_with_rows([{"low": 2, "high": 20, "locations": ["M"]}])
	var ship := _ship(100, grid, 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var result: Dictionary = DamageResolverType.apply_hits(ship, 2, 4, rng)
	_check(int(result["weapon_hits"]) == 2, "two weapon hits recorded")
	var destroyed := 0
	for launcher in ship["launcher_boxes"]:
		if bool(launcher.get("destroyed", false)):
			destroyed += 1
	_check(destroyed == 2, "each weapon hit destroys one tube")
	_check(int(ship["launchers_lost"]) == 2, "launchers_lost counts destroyed tubes")


func _test_damage_is_deterministic_for_a_seed() -> void:
	var rows := [
		{"low": 2, "high": 4, "locations": ["hull"]},
		{"low": 5, "high": 9, "locations": ["CM", "PD", "fwd"]},
		{"low": 10, "high": 20, "locations": ["M", "SI", "mag"]},
	]
	var run_a := _roll_sequence(rows, 42)
	var run_b := _roll_sequence(rows, 42)
	_check(run_a == run_b, "same seed gives identical hit locations")
	var run_c := _roll_sequence(rows, 43)
	_check(run_a != run_c, "different seed gives a different sequence (sanity check on the RNG)")


func _roll_sequence(rows: Array, seed_value: int) -> PackedStringArray:
	var grid := _grid_with_rows(rows)
	var ship := _ship(500, grid, 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var result: Dictionary = DamageResolverType.apply_hits(ship, 25, 4, rng)
	return result["locations"]


func _test_hit_grid_validity() -> void:
	var full := _grid_with_rows([
		{"low": 2, "high": 6, "locations": ["a"]},
		{"low": 7, "high": 20, "locations": ["b"]},
	])
	_check(full.is_valid(), "grid covering 2-20 is valid")
	var gap := _grid_with_rows([
		{"low": 2, "high": 6, "locations": ["a"]},
		{"low": 8, "high": 20, "locations": ["b"]},
	])
	_check(not gap.is_valid(), "grid with a gap at 7 is invalid")


func _test_contact_quality_progression() -> void:
	var cm := ContactManagerType.new()
	for i in range(20):
		cm.update_contact("hostile", "salvo-1", true, Vector2(10, 0), Vector2.ZERO, 0.1 * i, 0.1)
	_check(cm.quality("hostile", "salvo-1") == Q_DETECTED, "about 2 s of tracking gives DETECTED")
	for i in range(65):
		cm.update_contact("hostile", "salvo-1", true, Vector2(10, 0), Vector2.ZERO, 2.0 + 0.1 * i, 0.1)
	_check(cm.quality("hostile", "salvo-1") == Q_TARGET_QUALITY, "about 8.5 s of tracking gives TARGET QUALITY")
	cm.update_contact("hostile", "salvo-1", false, Vector2(10, 0), Vector2.ZERO, 9.0, 0.1)
	_check(cm.quality("hostile", "salvo-1") == Q_LOST, "losing the detection marks the contact LOST")
	_check(not cm.is_currently_detected("hostile", "salvo-1"), "a LOST contact is not currently detected")
	_check(cm.quality("hostile", "unknown") == Q_UNDETECTED, "unknown contacts read as UNDETECTED")


const TubeStatusType = preload("res://scripts/ui/tube_status.gd")
const ShipMeterType = preload("res://scripts/ui/meter.gd")
const ShipMotionType = preload("res://scripts/combat/ship_motion.gd")
const FiringArcsType = preload("res://scripts/combat/firing_arcs.gd")
const ControlGroupsType = preload("res://scripts/combat/control_groups.gd")
const TimelineStripType = preload("res://scripts/ui/timeline_strip.gd")


func _test_firing_arcs() -> void:
	var fwd := "forward_hammerhead"
	var aft := "aft_hammerhead"
	var stbd := "starboard_broadside"
	var port := "port_broadside"
	_check(FiringArcsType.mount_bears(0.0, Vector2.ZERO, Vector2(10.0, 0.0), fwd), "target dead ahead is in the forward arc")
	_check(not FiringArcsType.mount_bears(0.0, Vector2.ZERO, Vector2(10.0, 0.0), aft), "target dead ahead is not in the aft arc")
	_check(FiringArcsType.mount_bears(0.0, Vector2.ZERO, Vector2(-10.0, 0.0), aft), "target astern is in the aft arc")
	_check(FiringArcsType.mount_bears(0.0, Vector2.ZERO, Vector2(0.0, 10.0), stbd), "target 90 degrees to starboard is in the starboard arc")
	_check(not FiringArcsType.mount_bears(0.0, Vector2.ZERO, Vector2(0.0, 10.0), port), "target to starboard is not in the port arc")
	_check(FiringArcsType.mount_bears(PI / 2.0, Vector2.ZERO, Vector2(-10.0, 0.0), fwd), "facing rotates the arcs with the ship")
	var gaps := 0
	for step in range(72):
		var a := float(step) * TAU / 72.0
		var target := Vector2.from_angle(a) * 10.0
		var covered := false
		for mname in FiringArcsType.MOUNT_SECTORS.keys():
			if FiringArcsType.mount_bears(0.3, Vector2.ZERO, target, str(mname)):
				covered = true
		if not covered:
			gaps += 1
	_check(gaps == 0, "every bearing around the ship is covered by at least one mount")


func _test_tube_status() -> void:
	var tubes := [{"id": "tube-01", "ready_at": 0.0}, {"id": "tube-02", "ready_at": 5.0}]
	var orders := [{"order_id": 2, "t": 4.0, "launcher_ids": ["tube-01"]}]
	var parts: PackedStringArray = TubeStatusType.tube_states(tubes, orders, 2.0)
	_check(parts[0] == "01:READY [#2 T+4.0]", "ready tube reserved by a queued salvo shows the order")
	_check(parts[1] == "02:3.0s", "cooling tube shows remaining seconds without a reservation")


func _test_timeline_mapping() -> void:
	_check(is_equal_approx(TimelineStripType.time_to_x(5.0, 10.0, 520.0), 260.0), "mid-cycle time maps to mid-width")
	_check(is_equal_approx(TimelineStripType.x_to_time(260.0, 10.0, 520.0), 5.0), "mid-width maps back to mid-cycle")
	_check(is_equal_approx(TimelineStripType.x_to_time(-40.0, 10.0, 520.0), 0.0), "clicks left of the strip clamp to zero")
	_check(is_equal_approx(TimelineStripType.x_to_time(999.0, 10.0, 520.0), 10.0), "clicks right of the strip clamp to the cycle end")


func _test_control_groups() -> void:
	var alive := {"player": true, "apollo": false}
	var living: Array[String] = ControlGroupsType.living_members(["player", "apollo", "player"], alive)
	_check(living.size() == 1 and living[0] == "player", "destroyed ships drop out of a group and duplicates collapse")
	_check(ControlGroupsType.digit_for_keycode(KEY_3) == 3, "number key 3 maps to group 3")
	_check(ControlGroupsType.digit_for_keycode(KEY_0) == 0, "zero is not a group")
	_check(ControlGroupsType.digit_for_keycode(KEY_A) == 0, "letter keys are not groups")


func _test_ship_motion() -> void:
	# From rest, facing east, target 3 units/s, at most 1 unit/s of speed change per step.
	var v := Vector2.ZERO
	for i in range(3):
		v = ShipMotionType.next_velocity(v, 0.0, 3.0, 1.0)
	_check(is_equal_approx(v.x, 3.0), "speed reaches the target in three steps")
	for i in range(10):
		v = ShipMotionType.next_velocity(v, 0.0, 3.0, 1.0)
	_check(is_equal_approx(v.x, 3.0), "holding the target speed does not overshoot")
	var braking := ShipMotionType.next_velocity(Vector2(3.0, 0.0), 0.0, 0.0, 1.0)
	_check(is_equal_approx(braking.x, 2.0), "zero throttle decelerates by the acceleration limit")
	var turned := ShipMotionType.next_velocity(Vector2(3.0, 0.0), PI * 0.5, 3.0, 0.5)
	_check(absf(turned.x) < 3.0 and turned.y > 0.0, "turning at speed bends the velocity toward the new facing")


func _test_meter_segments() -> void:
	_check(ShipMeterType.fill_count(96.0, 240.0, 24) == 10, "96 of 240 missiles lights 10 of 24 segments")
	_check(ShipMeterType.fill_count(0.0, 240.0, 24) == 0, "empty magazine lights no segments")
	_check(ShipMeterType.fill_count(240.0, 240.0, 24) == 24, "full magazine lights every segment")
	_check(ShipMeterType.fill_count(1.0, 240.0, 24) == 1, "one missile left still lights one segment")


func _test_timing_bands() -> void:
	_check(MissileControllerType.timing_band(0.0) == "Early", "T+0 is Early")
	_check(MissileControllerType.timing_band(3.3) == "Early", "T+3.3 is still Early")
	_check(MissileControllerType.timing_band(3.4) == "Middle", "T+3.4 is Middle")
	_check(MissileControllerType.timing_band(5.0) == "Middle", "T+5 (Middle preset) is Middle")
	_check(MissileControllerType.timing_band(6.6) == "Middle", "T+6.6 is still Middle")
	_check(MissileControllerType.timing_band(6.7) == "Late", "T+6.7 is Late")
	_check(MissileControllerType.timing_band(10.0) == "Late", "T+10 (Late preset) is Late")


func _test_damage_state_counts() -> void:
	var state := ShipDamageStateType.new()
	state.record_hit("SI", 5, 2)
	state.record_hit("M", 12, 1)
	state.record_hit("fcon", 9, 1)
	_check(state.hit_count("SI") == 1, "hit_count counts the recorded location")
	_check(state.core_hits() == 1, "core_hits counts SI as a core location")
	_check(state.launcher_losses() == 1, "launcher_losses counts weapon codes")
	_check(state.fire_control_penalty() == 1, "fire-control hits feed the MQL penalty")
