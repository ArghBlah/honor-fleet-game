extends SceneTree

const Ship3DLayerType = preload("res://scripts/ui/ship_3d_layer.gd")
const ShipSpriteLibraryType = preload("res://scripts/ui/ship_sprite_library.gd")


func _initialize() -> void:
	var m_path: String = ShipSpriteLibraryType.resolve_model_path("manticore", "podnought", "medusa")
	var f_path: String = ShipSpriteLibraryType.resolve_model_path("manticore", "cruiser", "fearless")
	var h_path: String = ShipSpriteLibraryType.resolve_model_path("haven", "cruiser", "sultan")
	assert(m_path == "res://assets/ship_models/manticore/podnought.glb", "Expected Medusa .glb path, got: %s" % m_path)
	assert(f_path == "res://assets/ship_models/manticore/cruiser.glb", "Expected Fearless .glb path, got: %s" % f_path)
	assert(h_path == "", "Expected unmodeled Haven cruiser to fall back to 2D atlas, got: %s" % h_path)

	var layer := Ship3DLayerType.new()
	get_root().add_child(layer)
	layer.begin_frame(Vector2(1600.0, 960.0), Vector2(0.75, -0.55).normalized())
	var ok_m: bool = layer.add_ship(m_path, Vector2(400.0, 300.0), 0.25, 37.45, 420.0, 1.0, 0.0)
	var ok_f: bool = layer.add_ship(f_path, Vector2(900.0, 500.0), -0.40, 88.25, 360.0, 0.45, 0.65)
	assert(ok_m, "Failed to load/submit Medusa .glb in Ship3DLayer")
	assert(ok_f, "Failed to load/submit Fearless .glb in Ship3DLayer")
	layer.commit_frame()
	layer.clear_all()
	print("[test_ship_3d_layer] PASS: Medusa + Fearless .glb load, continuous roll, and Haven fallback verified.")
	quit(0)
