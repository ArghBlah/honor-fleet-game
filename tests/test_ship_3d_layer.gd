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
	print("[test_ship_3d_layer] PASS: All 52/52 fleet, pirate, misc, and station .glb models loaded and rolled cleanly.")
	quit(0)
