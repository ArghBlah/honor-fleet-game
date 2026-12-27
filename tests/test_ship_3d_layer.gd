extends SceneTree

const Ship3DLayerType = preload("res://scripts/ui/ship_3d_layer.gd")
const ShipSpriteLibraryType = preload("res://scripts/ui/ship_sprite_library.gd")


func _initialize() -> void:
	var major_navies: Array[String] = ["manticore", "haven", "andermani", "silesia", "grayson", "solarian"]
	var navy_classes: Array[String] = ["escort", "cruiser", "battlecruiser", "waller", "podnought", "clac", "lac"]
	var pirate_classes: Array[String] = ["escort", "cruiser", "battlecruiser", "station"]
	var station_kinds: Array[String] = ["station", "depot", "shipyard", "fort"]

	var expected_paths: Array[String] = []
	for fac in major_navies:
		for cls in navy_classes:
			var p: String = ShipSpriteLibraryType.resolve_model_path(fac, cls)
			var want: String = "res://assets/ship_models/%s/%s.glb" % [fac, cls]
			assert(p == want, "Expected %s, got: %s" % [want, p])
			expected_paths.append(p)

	for pcls in pirate_classes:
		var p: String = ShipSpriteLibraryType.resolve_model_path("pirates", pcls)
		var want: String = "res://assets/ship_models/pirates/%s.glb" % pcls
		assert(p == want, "Expected %s, got: %s" % [want, p])
		expected_paths.append(p)

	var merch_p: String = ShipSpriteLibraryType.resolve_model_path("manticore", "merchant")
	assert(merch_p == "res://assets/ship_models/misc/merchant.glb", "Expected misc/merchant.glb, got: %s" % merch_p)
	expected_paths.append(merch_p)

	var plat_p: String = ShipSpriteLibraryType.resolve_model_path("manticore", "platform")
	assert(plat_p == "res://assets/ship_models/misc/platform.glb", "Expected misc/platform.glb, got: %s" % plat_p)
	expected_paths.append(plat_p)

	for sk in station_kinds:
		var sp: String = ShipSpriteLibraryType.resolve_station_model_path(sk)
		var want: String = "res://assets/ship_models/stations/%s.glb" % sk
		assert(sp == want, "Expected %s, got: %s" % [want, sp])
		expected_paths.append(sp)

	assert(expected_paths.size() == 52, "Expected 52 unique .glb paths, got %d" % expected_paths.size())

	var layer := Ship3DLayerType.new()
	get_root().add_child(layer)
	layer.begin_frame(Vector2(1920.0, 1080.0), Vector2(0.75, -0.55).normalized())
	var idx: int = 0
	for model_path in expected_paths:
		var col: int = idx % 8
		var row: int = int(idx / 8)
		var pos := Vector2(120.0 + float(col) * 220.0, 120.0 + float(row) * 140.0)
		var roll_deg: float = fmod(float(idx) * 27.5, 360.0)
		var ok: bool = layer.add_ship(model_path, pos, -0.35 + float(col) * 0.1, roll_deg, 180.0, 1.0, 0.0)
		assert(ok, "Failed to load/submit .glb in Ship3DLayer: %s" % model_path)
		idx += 1
	layer.commit_frame()
	layer.clear_all()
	layer.queue_free()

	# Build 356 regression check: longitudinal visual roll must stay completely frozen during
	# "plan" and "pause" (including repeated mouseover redraws) and only advance during "exec"
	# when g.game_time advances.
	var mock_g := _MockRollHost.new()
	var draw_ops := preload("res://scripts/ui/tactical_map_draw_ops.gd").new(mock_g)
	var test_ship: Dictionary = {
		"name": "HMS Fearless",
		"wedge_side": "",
		"wedge_target": "port",
		"wedge_roll_left": 18.0,
		"wedge_roll_total": 18.0,
	}
	# 1) Planning phase: multiple redraw ticks (simulating mouseovers) must NOT roll the ship
	mock_g.state = "plan"
	mock_g.game_time = 10.0
	draw_ops._last_roll_game_time = 10.0
	draw_ops._frame_roll_dt = 0.0
	var r0: float = draw_ops._ship_visual_roll_deg(test_ship)
	assert(absf(r0) < 0.001, "Expected 0 deg initial roll during plan, got %.2f" % r0)
	for _i in range(10):
		draw_ops._frame_roll_dt = 0.0
		var r_hover: float = draw_ops._ship_visual_roll_deg(test_ship)
		assert(absf(r_hover - r0) < 0.001, "Mouseover/plan redraw must not step roll! got %.2f" % r_hover)
	# 2) Pause phase: still frozen
	mock_g.state = "pause"
	draw_ops._frame_roll_dt = 0.0
	var r_pause: float = draw_ops._ship_visual_roll_deg(test_ship)
	assert(absf(r_pause - r0) < 0.001, "Pause redraw must not step roll! got %.2f" % r_pause)
	# 3) Execution phase with game_time advancing: smoothly steps toward -90 deg (port)
	mock_g.state = "exec"
	draw_ops._frame_roll_dt = 0.25
	var r_exec1: float = draw_ops._ship_visual_roll_deg(test_ship)
	assert(r_exec1 < -10.0, "Expected roll to advance toward -90 deg during exec, got %.2f" % r_exec1)
	# Back to plan mid-roll: freezes at exact mid-roll angle without snapping or creeping
	mock_g.state = "plan"
	draw_ops._frame_roll_dt = 0.0
	var r_plan_hold: float = draw_ops._ship_visual_roll_deg(test_ship)
	assert(absf(r_plan_hold - r_exec1) < 0.001, "Expected mid-roll angle to hold in plan, got %.2f vs %.2f" % [r_plan_hold, r_exec1])
	mock_g.free()

	print("[test_ship_3d_layer] PASS: All 52/52 .glb models loaded + planning/mouseover roll-freeze verified.")
	quit(0)


class _MockRollHost extends Control:
	var state: String = "plan"
	var game_time: float = 0.0
