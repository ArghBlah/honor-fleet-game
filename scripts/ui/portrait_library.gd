# Build 158: 3-Layer Deterministic Character Portrait Library & Texture Cache.
# Resolves portrait_id strings to 4:5 oil-on-linen raster portraits under res://assets/portraits/
# with _scarred injury variants, faction Tier 1 anchor fallback, and zero-crash runtime loading.
class_name PortraitLibrary
extends RefCounted

const PORTRAIT_ROOT := "res://assets/portraits/"
const EXTENSIONS := [".webp", ".png", ".jpg"]
const CORE_FACTIONS := ["manticore", "haven", "andermani", "silesia"]

static var _tex_cache: Dictionary = {}


static func clear_cache() -> void:
	_tex_cache.clear()


static func _try_load_exact(cid: String) -> Texture2D:
	if cid == "":
		return null
	if _tex_cache.has(cid):
		var cached = _tex_cache[cid]
		return cached as Texture2D if cached != null else null
	for ext in EXTENSIONS:
		var res_path := "%s%s%s" % [PORTRAIT_ROOT, cid, ext]
		if ResourceLoader.exists(res_path):
			var loaded := ResourceLoader.load(res_path)
			if loaded is Texture2D:
				_tex_cache[cid] = loaded
				return loaded as Texture2D
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.new()
			if img.load(abs_path) == OK:
				var tex := ImageTexture.create_from_image(img)
				_tex_cache[cid] = tex
				return tex
	_tex_cache[cid] = null
	return null


static func load_portrait_texture(portrait_id: String, faction_id: String = "", is_scarred: bool = false) -> Texture2D:
	var pid := portrait_id.strip_edges()
	if pid != "" and is_scarred:
		var scar_tex := _try_load_exact("%s_scarred" % pid)
		if scar_tex != null:
			return scar_tex
	if pid != "":
		var exact_tex := _try_load_exact(pid)
		if exact_tex != null:
			return exact_tex
	var fac := faction_id.strip_edges().to_lower()
	if fac == "" and pid.find("/") > 0:
		fac = pid.split("/")[0].to_lower()
	if fac in CORE_FACTIONS:
		var anchor_tex := _try_load_exact("%s/flag_01" % fac)
		if anchor_tex != null:
			return anchor_tex
	return null


static func assign_officer_portrait_id(faction_id: String, role: String, char_id: String = "", officer_uid: String = "", used_ids: Dictionary = {}) -> String:
	var fac := faction_id.strip_edges().to_lower()
	if fac not in CORE_FACTIONS and fac != "pirates" and fac != "solarian":
		fac = "manticore"
	if fac == "pirates":
		return "pirates/nemesis_01"
	if fac == "solarian":
		return "solarian/flag_01"
	var pool: Array = []
	if role == "ADM":
		pool = ["%s/flag_01" % fac, "%s/flag_02" % fac, "%s/flag_03" % fac]
	elif char_id != "":
		pool = ["%s/line_01" % fac, "%s/line_02" % fac, "%s/line_03" % fac, "%s/flag_02" % fac, "%s/flag_01" % fac]
	elif role == "CO":
		pool = ["%s/line_01" % fac, "%s/line_02" % fac, "%s/line_03" % fac, "%s/line_04" % fac, "%s/wing_01" % fac, "%s/wing_02" % fac]
	else:
		pool = ["%s/wing_01" % fac, "%s/wing_02" % fac, "%s/wing_03" % fac, "%s/wing_04" % fac, "%s/line_01" % fac, "%s/line_02" % fac]
	var seed_str := char_id if char_id != "" else (officer_uid if officer_uid != "" else "%s_%s" % [fac, role])
	var start_idx := absi(seed_str.hash()) % pool.size()
	if not used_ids.is_empty():
		for i in range(pool.size()):
			var cand := str(pool[(start_idx + i) % pool.size()])
			if not used_ids.has(cand):
				return cand
	return str(pool[start_idx])
