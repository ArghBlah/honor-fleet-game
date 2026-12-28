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

	# Build 361 regression checks: 3D tactical VFX (damage/stealth shader overlay,
	# roll-synced 3D impeller wedge shimmer, stern thruster plumes, sim-time sync).
	var vfx_layer := Ship3DLayerType.new()
	get_root().add_child(vfx_layer)
	var test_model: String = "res://assets/ship_models/manticore/waller.glb"
	var station_model: String = "res://assets/ship_models/stations/station.glb"
	vfx_layer.begin_frame(Vector2(1280.0, 720.0), Vector2(0.75, -0.55).normalized(), 42.5)
	# 1) Healthy ship under thrust: no damage overlay, wedge & plume visible, no flicker
	assert(vfx_layer.add_ship(test_model, Vector2(200.0, 200.0), 0.0, 0.0, 140.0, 1.0, 0.0, {
		"dmg_seed": 1.25, "wedge_frac": 1.0, "thrust_frac": 0.75,
		"is_hostile": false, "coasting": false, "overthrust": false,
		"impeller_damaged": false, "is_dark": false, "is_station": false,
	}), "Failed to add healthy ship for Build 361 VFX test")
	# 2) Coasting (Hold Vector): wedge stays visible, stern plume off
	assert(vfx_layer.add_ship(test_model, Vector2(400.0, 200.0), 0.0, -90.0, 140.0, 1.0, 0.0, {
		"dmg_seed": 2.5, "wedge_frac": 1.0, "thrust_frac": 0.5,
		"is_hostile": false, "coasting": true, "overthrust": false,
		"impeller_damaged": false, "is_dark": false, "is_station": false,
	}), "Failed to add coasting ship for Build 361 VFX test")
	# 3) Running dark / stealth: stealth dim overlay active, wedge & plume hidden
	assert(vfx_layer.add_ship(test_model, Vector2(600.0, 200.0), 0.0, 0.0, 140.0, 1.0, 0.0, {
		"dmg_seed": 3.5, "wedge_frac": 0.0, "thrust_frac": 0.0,
		"is_hostile": true, "coasting": false, "overthrust": false,
		"impeller_damaged": false, "is_dark": true, "is_station": false,
	}), "Failed to add stealth ship for Build 361 VFX test")
	# 4) Crippled & impeller-damaged ship: damage overlay active, plume flickers
	assert(vfx_layer.add_ship(test_model, Vector2(800.0, 200.0), 0.0, 45.0, 140.0, 0.22, 0.0, {
		"dmg_seed": 4.5, "wedge_frac": 0.5, "thrust_frac": 0.8,
		"is_hostile": true, "coasting": false, "overthrust": true,
		"impeller_damaged": true, "is_dark": false, "is_station": false,
	}), "Failed to add crippled ship for Build 361 VFX test")
	# 5) Station: wedge & plume always hidden even if passed non-zero fractions
	assert(vfx_layer.add_ship(station_model, Vector2(1000.0, 200.0), 0.0, 0.0, 140.0, 1.0, 0.0, {
		"is_station": true, "wedge_frac": 1.0, "thrust_frac": 1.0,
	}), "Failed to add station for Build 361 VFX test")
	vfx_layer.commit_frame()

	var ship_pool: Array = vfx_layer._pools.get(test_model, []) as Array
	assert(ship_pool.size() == 4, "Expected 4 pooled ship instances, got %d" % ship_pool.size())
	var n_healthy: Node3D = ship_pool[0] as Node3D
	var n_coast: Node3D = ship_pool[1] as Node3D
	var n_dark: Node3D = ship_pool[2] as Node3D
	var n_crippled: Node3D = ship_pool[3] as Node3D
	var st_pool: Array = vfx_layer._pools.get(station_model, []) as Array
	assert(st_pool.size() == 1, "Expected 1 pooled station instance, got %d" % st_pool.size())
	var n_station: Node3D = st_pool[0] as Node3D

	# Verify healthy ship
	var h_meshes: Array = n_healthy.get_meta("hull_meshes", []) as Array
	assert(h_meshes.size() > 0, "Healthy ship should cache hull_meshes")
	assert((h_meshes[0] as MeshInstance3D).material_overlay == null, "Healthy ship should have no damage overlay")
	assert((n_healthy.get_meta("vfx_wedge_top") as MeshInstance3D).visible, "Healthy ship wedge top should be visible")
	assert((n_healthy.get_meta("vfx_wedge_bot") as MeshInstance3D).visible, "Healthy ship wedge bot should be visible")
	assert((n_healthy.get_meta("vfx_plume_root") as Node3D).visible, "Healthy ship stern plume should be visible")
	var h_wmat: ShaderMaterial = n_healthy.get_meta("vfx_wedge_mat") as ShaderMaterial
	assert(absf(float(h_wmat.get_shader_parameter("sim_time")) - 42.5) < 0.01, "Wedge sim_time should sync to 42.5")

	# Verify coasting ship
	assert((n_coast.get_meta("vfx_wedge_top") as MeshInstance3D).visible, "Coasting ship wedge should stay visible")
	assert(not (n_coast.get_meta("vfx_plume_root") as Node3D).visible, "Coasting ship stern plume should be hidden")

	# Verify stealth / running dark ship
	var d_meshes: Array = n_dark.get_meta("hull_meshes", []) as Array
	assert((d_meshes[0] as MeshInstance3D).material_overlay != null, "Dark ship should have stealth dim overlay")
	assert(not (n_dark.get_meta("vfx_wedge_top") as MeshInstance3D).visible, "Dark ship wedge should be hidden")
	assert(not (n_dark.get_meta("vfx_plume_root") as Node3D).visible, "Dark ship plume should be hidden")

	# Verify crippled / impeller-damaged ship
	var c_meshes: Array = n_crippled.get_meta("hull_meshes", []) as Array
	assert((c_meshes[0] as MeshInstance3D).material_overlay != null, "Crippled ship should have damage overlay")
	var c_dmat: ShaderMaterial = n_crippled.get_meta("vfx_dmg_mat") as ShaderMaterial
	assert(float(c_dmat.get_shader_parameter("hull_frac")) < 0.25, "Crippled ship hull_frac uniform mismatch")
	assert(absf(float(c_dmat.get_shader_parameter("sim_time")) - 42.5) < 0.01, "Damage sim_time should sync to 42.5")
	assert((n_crippled.get_meta("vfx_plume_root") as Node3D).visible, "Crippled thrusting ship plume should be visible")
	var c_pmat: ShaderMaterial = n_crippled.get_meta("vfx_plume_mat") as ShaderMaterial
	assert(float(c_pmat.get_shader_parameter("flicker_amt")) > 0.4, "Crippled impeller plume should flicker")

	# Verify station
	assert(not (n_station.get_meta("vfx_wedge_top") as MeshInstance3D).visible, "Station wedge should be hidden")
	assert(not (n_station.get_meta("vfx_plume_root") as Node3D).visible, "Station plume should be hidden")

	# Build 362: Verify AABB-anchored stern plume geometry & overthrust ignition at zero throttle
	var stern_x: float = float(n_healthy.get_meta("vfx_stern_x", 0.0))
	assert(absf(stern_x - (-0.5)) < 0.02, "Expected vfx_stern_x near -0.50, got %f" % stern_x)
	var h_plume_root: Node3D = n_healthy.get_meta("vfx_plume_root") as Node3D
	assert(absf(h_plume_root.position.x - stern_x) < 0.001, "SternPlume root should anchor flush at vfx_stern_x")
	assert(h_plume_root.get_child_count() == 2, "SternPlume should have 2 crossed plume planes")
	var p_quad_a: MeshInstance3D = h_plume_root.get_child(0) as MeshInstance3D
	assert(p_quad_a.position.x < -0.1, "Plume quad should extend strictly aft (-X) from stern anchor")

	# Overthrust should light the stern plume in gold-white even when nominal thrust_frac is 0.0
	vfx_layer.begin_frame(Vector2(1280.0, 720.0), Vector2(0.7, -0.5).normalized(), 43.0)
	assert(vfx_layer.add_ship(test_model, Vector2(640.0, 360.0), 0.0, 90.0, 220.0, 1.0, 0.0, {
		"dmg_seed": 1.25, "wedge_frac": 1.0, "thrust_frac": 0.0,
		"is_hostile": false, "coasting": false, "overthrust": true,
		"impeller_damaged": false, "is_dark": false, "is_station": false,
	}), "Failed to add overthrust ship for Build 362 VFX test")
	vfx_layer.commit_frame()
	assert(h_plume_root.visible, "Overthrust should activate 3D stern plume even at zero nominal thrust_frac")
	assert(h_plume_root.scale.x >= 1.5, "Overthrust plume should elongate aft, got scale.x=%f" % h_plume_root.scale.x)

	# Verify VectorVfx suppresses legacy 2D overthrust/hull-breach overlays when 3D hulls are active
	var VectorVfxType = load("res://scripts/ui/vector_vfx.gd")
	var GameSettingsType = load("res://scripts/ui/game_settings.gd")
	var vv = VectorVfxType.new()
	vv.ship_3d_layer = vfx_layer
	vfx_layer.visible = true
	var prev_mode: String = GameSettingsType.ship_render_mode()
	GameSettingsType.set_ship_render_mode("roll3d")
	assert(vv.is_3d_ships_active(), "VectorVfx should detect active 3D ship layer in roll3d mode")
	GameSettingsType.set_ship_render_mode("sprites")
	assert(not vv.is_3d_ships_active(), "VectorVfx should allow 2D overlays when ship_render_mode is sprites")
	GameSettingsType.set_ship_render_mode(prev_mode)

	vfx_layer.clear_all()
	vfx_layer.queue_free()

	print("[test_ship_3d_layer] PASS: All 52/52 .glb models + roll-freeze + Astra SD + Gallery + Build 361/362 3D VFX verified.")
	quit(0)


class _MockRollHost extends Control:
	var state: String = "plan"
	var game_time: float = 0.0
