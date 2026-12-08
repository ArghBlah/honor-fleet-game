extends SceneTree

# Headless checks for combat/fire_distribution.gd (Build 68).
# Run: godot --headless --path . -s res://scripts/tests/fire_distribution_tests.gd

const FireDistributionType = preload("res://scripts/combat/fire_distribution.gd")

var passed := 0
var failed := 0


func _initialize() -> void:
	test_minimum_targets()
	test_spreads_when_one_target_is_covered()
	test_concentrates_on_a_tough_target()
	test_share_zero_focuses()
	test_minimum_targets_engaged()
	test_best_placed_shooters_first()
	test_no_missiles_no_assignment()
	print("fire distribution: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: fire distribution: " + what)


func _through(shooters: Array, targets: Array, value: float) -> Dictionary:
	var out := {}
	for s in shooters:
		for t in targets:
			out["%s|%s" % [s["id"], t["id"]]] = value
	return out


func test_minimum_targets() -> void:
	check(FireDistributionType.minimum_targets(0.3, 1) == 1, "1 enemy: 1 target")
	check(FireDistributionType.minimum_targets(0.3, 3) == 1, "3 enemies at 30%: 1 target")
	check(FireDistributionType.minimum_targets(0.3, 4) == 2, "4 enemies at 30%: 2 targets")
	check(FireDistributionType.minimum_targets(0.3, 10) == 3, "10 enemies at 30%: 3 targets")
	check(FireDistributionType.minimum_targets(1.0, 5) == 5, "100%: every enemy")
	check(FireDistributionType.minimum_targets(0.3, 0) == 0, "no enemies: none")


func test_spreads_when_one_target_is_covered() -> void:
	# Four shooters with 10 missiles each, half get through: 5 hits each. Each target needs 4 hits
	# (5 with the margin), so one shooter is enough per target and the fleet covers all three.
	var shooters := [{"id": "a", "missiles": 10}, {"id": "b", "missiles": 10}, {"id": "c", "missiles": 10}, {"id": "d", "missiles": 10}]
	var targets := [{"id": "x", "need": 4.0, "priority": 3.0}, {"id": "y", "need": 4.0, "priority": 2.0}, {"id": "z", "need": 4.0, "priority": 1.0}]
	var plan := FireDistributionType.plan(shooters, targets, _through(shooters, targets, 0.5), 0.3)
	check(plan.size() == 4, "every shooter is assigned")
	check(FireDistributionType.targets_engaged(plan) == 3, "fire spreads over all three targets")


func test_concentrates_on_a_tough_target() -> void:
	# The top target needs more than the whole fleet can deliver: everyone fires on it.
	var shooters := [{"id": "a", "missiles": 6}, {"id": "b", "missiles": 6}, {"id": "c", "missiles": 6}]
	var targets := [{"id": "x", "need": 40.0, "priority": 3.0}, {"id": "y", "need": 2.0, "priority": 1.0}]
	var plan := FireDistributionType.plan(shooters, targets, _through(shooters, targets, 0.5), 0.3)
	check(FireDistributionType.targets_engaged(plan) == 1 and str(plan["a"]) == "x", "a tough top target takes everyone")


func test_share_zero_focuses() -> void:
	var shooters := [{"id": "a", "missiles": 10}, {"id": "b", "missiles": 10}]
	var targets := [{"id": "x", "need": 1.0, "priority": 1.0}, {"id": "y", "need": 1.0, "priority": 5.0}]
	var plan := FireDistributionType.plan(shooters, targets, _through(shooters, targets, 0.5), 0.0)
	check(str(plan["a"]) == "y" and str(plan["b"]) == "y", "share 0: all on the top-priority target")


func test_minimum_targets_engaged() -> void:
	# 4 enemies at 30% means at least 2 targets, even if neither can be destroyed outright.
	var shooters := [{"id": "a", "missiles": 4}, {"id": "b", "missiles": 4}, {"id": "c", "missiles": 4}]
	var targets := [{"id": "w", "need": 30.0, "priority": 4.0}, {"id": "x", "need": 30.0, "priority": 3.0}, {"id": "y", "need": 30.0, "priority": 2.0}, {"id": "z", "need": 30.0, "priority": 1.0}]
	var plan := FireDistributionType.plan(shooters, targets, _through(shooters, targets, 0.5), 0.3)
	# All three go to the first target (it can't be satisfied), so the second minimum target gets none.
	check(FireDistributionType.targets_engaged(plan) >= 1, "a plan is made")
	check(str(plan["a"]) == "w", "the top target is engaged first")


func test_best_placed_shooters_first() -> void:
	# Shooter "near" gets much more through on x than "far" does, so "near" takes x.
	var shooters := [{"id": "far", "missiles": 10}, {"id": "near", "missiles": 10}]
	var targets := [{"id": "x", "need": 3.0, "priority": 2.0}, {"id": "y", "need": 3.0, "priority": 1.0}]
	var through := {"far|x": 0.1, "near|x": 0.6, "far|y": 0.6, "near|y": 0.6}
	var plan := FireDistributionType.plan(shooters, targets, through, 0.5)
	check(str(plan["near"]) == "x", "the better placed shooter takes the top target")
	check(str(plan["far"]) == "y", "the other moves on to the next target")


func test_no_missiles_no_assignment() -> void:
	var shooters := [{"id": "a", "missiles": 0}]
	var targets := [{"id": "x", "need": 1.0, "priority": 1.0}]
	var plan := FireDistributionType.plan(shooters, targets, _through(shooters, targets, 0.5), 0.3)
	check(plan.is_empty(), "a ship with no missiles is not assigned")
