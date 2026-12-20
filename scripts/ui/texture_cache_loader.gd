# Build 234: Shared cached texture loader with ResourceLoader + raw disk Image fallback.
# Consolidates identical loading/caching logic from PortraitLibrary, ShipArtLibrary, and ShipSpriteLibrary.
class_name TextureCacheLoader
extends RefCounted


static func try_load_cached(cache: Dictionary, root_dir: String, rel_id: String, extensions: Array) -> Texture2D:
	if rel_id == "":
		return null
	if cache.has(rel_id):
		var cached = cache[rel_id]
		return cached as Texture2D if cached != null else null
	for ext in extensions:
		var res_path := "%s%s%s" % [root_dir, rel_id, str(ext)]
		if ResourceLoader.exists(res_path):
			var loaded := ResourceLoader.load(res_path)
			if loaded is Texture2D:
				cache[rel_id] = loaded
				return loaded as Texture2D
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.new()
			if img.load(abs_path) == OK:
				var tex := ImageTexture.create_from_image(img)
				cache[rel_id] = tex
				return tex
	cache[rel_id] = null
	return null
