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

	# Build 357 regression checks:
	# 1) Haven Astra SD must resolve to haven/waller.glb (not misc/merchant.glb)
	var astra_f := FileAccess.open("res://data/pn/astra_pilot.json", FileAccess.READ)
	assert(astra_f != null, "Missing res://data/pn/astra_pilot.json")
	var astra_data: Variant = JSON.parse_string(astra_f.get_as_text())
	astra_f.close()
	assert(typeof(astra_data) == TYPE_DICTIONARY, "Failed to parse astra_pilot.json")
	var astra_d: Dictionary = astra_data as Dictionary
	assert(str(astra_d.get("type", "")) == "SD", "Expected Astra type SD, got %s" % str(astra_d.get("type", "")))
	var astra_ship: Dictionary = {"data": astra_d, "faction": "haven"}
	var astra_fac: String = ShipSpriteLibraryType.resolve_faction(astra_ship, "haven")
	var astra_tier: String = ShipSpriteLibraryType.resolve_tier(astra_ship, 7579500, false)
	var astra_glb: String = ShipSpriteLibraryType.resolve_model_path(astra_fac, astra_tier, "astra")
	assert(astra_fac == "haven", "Expected Astra faction haven, got %s" % astra_fac)
	assert(astra_tier == "waller", "Expected Astra tier waller, got %s" % astra_tier)
	assert(astra_glb == "res://assets/ship_models/haven/waller.glb", "Expected Astra .glb haven/waller.glb, got %s" % astra_glb)

	# 2) Quick Play 3D Asset Inspection Gallery must cover all 52/52 unique .glb models
	var ScenarioDataType := preload("res://scripts/scenarios/scenario_data.gd")
	var gallery_sc: Dictionary = {}
	for sc_raw in ScenarioDataType.builtin_scenarios():
		var sc_d: Dictionary = sc_raw as Dictionary
		if str(sc_d.get("id", "")) == "asset_inspection_gallery":
			gallery_sc = sc_d
			break
	assert(not gallery_sc.is_empty(), "Missing asset_inspection_gallery scenario in builtin_scenarios()")
	var gal_fleet: Array = gallery_sc.get("friendly_fleet", []) as Array
	var gal_ov: Array = (gallery_sc.get("ship_overrides", {}) as Dictionary).get("friendly", []) as Array
	assert(gal_fleet.size() == 48, "Expected 48 friendly ships in gallery, got %d" % gal_fleet.size())
	assert(gal_ov.size() == 48, "Expected 48 friendly ship overrides in gallery, got %d" % gal_ov.size())
	var covered_glbs: Dictionary = {}
	for ov_raw in gal_ov:
		var ov: Dictionary = ov_raw as Dictionary
		var sh_mock: Dictionary = {
			"faction_override": str(ov.get("faction_override", "")),
			"tier_override": str(ov.get("tier_override", "")),
		}
		var fac_k: String = ShipSpriteLibraryType.resolve_faction(sh_mock)
		var tier_k: String = ShipSpriteLibraryType.resolve_tier(sh_mock, 500000, false)
		var glb_k: String = ShipSpriteLibraryType.resolve_model_path(fac_k, tier_k)
		assert(glb_k != "", "Gallery ship failed to resolve .glb: %s" % str(ov.get("name", "")))
		covered_glbs[glb_k] = true
	for t_raw in (gallery_sc.get("terrain", []) as Array):
		var td: Dictionary = t_raw as Dictionary
		if str(td.get("kind", "")) == "station":
			var st_glb: String = ShipSpriteLibraryType.resolve_station_model_path(str(td.get("infra_kind", "station")))
			assert(st_glb != "", "Gallery station failed to resolve .glb: %s" % str(td.get("name", "")))
			covered_glbs[st_glb] = true
	for ep in expected_paths:
		assert(covered_glbs.has(ep), "asset_inspection_gallery missing .glb model: %s" % ep)
	assert(covered_glbs.size() == 52, "Expected 52 unique .glb models in gallery, got %d" % covered_glbs.size())

	print("[test_ship_3d_layer] PASS: All 52/52 .glb models loaded + roll-freeze + Astra SD fix + 52-asset Gallery verified.")
	quit(0)


class _MockRollHost extends Control:
	var state: String = "plan"
	var game_time: float = 0.0
