extends SceneTree

# Headless checks for combat/silent_running.gd (Build 65).
# Run: godot --headless --path . -s res://scripts/tests/silent_running_tests.gd
# To fold into headless_tests.gd later: copy the test functions and call each from _initialize().

const SilentRunningType = preload("res://scripts/combat/silent_running.gd")

var passed := 0
var failed := 0


func _initialize() -> void:
	test_silent_running_detection()
	test_silent_running_drive()
	test_silent_running_wake_up()
	test_silent_running_crew_mod()
	print("silent running: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: silent running: " + what)


func test_silent_running_detection() -> void:
	var ship := {}
	check(SilentRunningType.mode(ship) == "loud", "a new ship is loud")
	check(is_equal_approx(SilentRunningType.detect_range(140.0, ship), 140.0), "a loud ship is found at 140")
	check(SilentRunningType.go_silent(ship), "going silent reports a change")
	check(not SilentRunningType.go_silent(ship), "going silent twice reports no change")
	check(is_equal_approx(SilentRunningType.detect_range(140.0, ship), 70.0), "a silent ship is found at 70")
	check(is_equal_approx(SilentRunningType.detect_range(80.0, ship), 40.0), "a probe finds a silent ship at 40")
	SilentRunningType.go_loud(ship, 0.0)
	check(is_equal_approx(SilentRunningType.detect_range(140.0, ship), 140.0), "a ship going loud is found at full range at once")


func test_silent_running_drive() -> void:
	var ship := {}
	check(is_equal_approx(SilentRunningType.drive_factor(ship), 1.0), "a loud ship has full drive")
	SilentRunningType.go_silent(ship)
	check(is_equal_approx(SilentRunningType.drive_factor(ship), 0.25), "a silent ship has a quarter drive")
	SilentRunningType.go_loud(ship, 100.0)
	check(is_equal_approx(SilentRunningType.drive_factor(ship), 0.25), "the drive stays low while going loud")
	SilentRunningType.step(ship, 110.0)
	check(is_equal_approx(SilentRunningType.drive_factor(ship), 1.0), "full drive once loud")


func test_silent_running_wake_up() -> void:
	var ship := {}
	check(not SilentRunningType.go_loud(ship, 0.0), "a loud ship can't go loud")
	SilentRunningType.go_silent(ship)
	check(SilentRunningType.go_loud(ship, 50.0), "a silent ship goes loud")
	check(SilentRunningType.is_waking(ship), "going loud is the waking state")
	check(is_equal_approx(SilentRunningType.wake_left(ship, 54.0), 6.0), "6 s left 4 s after going loud")
	check(not SilentRunningType.step(ship, 59.9), "still waking just before 10 s")
	check(SilentRunningType.step(ship, 60.0), "loud at 10 s")
	check(SilentRunningType.mode(ship) == "loud", "the mode reads loud")
	check(not SilentRunningType.step(ship, 61.0), "step reports the change only once")
	# Going silent again part-way through waking cancels the wake-up.
	SilentRunningType.go_silent(ship)
	SilentRunningType.go_loud(ship, 0.0)
	check(SilentRunningType.go_silent(ship), "a waking ship can go silent again")
	check(SilentRunningType.is_silent(ship) and is_equal_approx(SilentRunningType.wake_left(ship, 1.0), 0.0), "silent again with no wake-up pending")
	SilentRunningType.reset(ship)
	check(SilentRunningType.mode(ship) == "loud", "reset makes a ship loud")


func test_silent_running_crew_mod() -> void:
	var ship := {}
	check(SilentRunningType.alert_mod(1, ship) == 1, "a loud crew keeps its +1")
	SilentRunningType.go_silent(ship)
	check(SilentRunningType.alert_mod(1, ship) == 1, "a silent crew keeps its +1")
	SilentRunningType.go_loud(ship, 0.0)
	check(SilentRunningType.alert_mod(1, ship) == -1, "a crew going loud is at -1")
	check(SilentRunningType.alert_mod(-1, ship) == -1, "a worn-out crew going loud stays at -1")
