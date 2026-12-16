# Build 158 / 159: 3-Layer Deterministic Character Portrait Library, Auto-Scanning Drop-In Pools & Texture Cache.
# Resolves portrait_id strings to 4:5 oil-on-linen raster portraits under res://assets/portraits/
# with _scarred injury variants, auto-discovered faction pools, faction Tier 1 anchor fallback, and zero-crash runtime loading.
class_name PortraitLibrary
extends RefCounted

const PORTRAIT_ROOT := "res://assets/portraits/"
const EXTENSIONS := [".webp", ".png", ".jpg", ".jpeg"]
const CORE_FACTIONS := ["manticore", "haven", "andermani", "silesia"]

static var _tex_cache: Dictionary = {}
static var _folder_cache: Dictionary = {}


static func clear_cache() -> void:
	_tex_cache.clear()
	_folder_cache.clear()


static func _strip_known_ext(filename: String) -> String:
	var low := filename.to_lower()
	for ext in EXTENSIONS:
		if low.ends_with(ext):
			return filename.left(filename.length() - ext.length())
	return ""


static func scan_faction_portraits(folder: String) -> Array:
	var key := folder.strip_edges().to_lower()
	if key == "":
		return []
	if _folder_cache.has(key):
		return _folder_cache[key] as Array
	var res_dir := "%s%s" % [PORTRAIT_ROOT, key]
	var found: Dictionary = {}
	var dirs_to_try: Array = [res_dir, ProjectSettings.globalize_path(res_dir)]
	for dpath in dirs_to_try:
		var da := DirAccess.open(str(dpath))
		if da == null:
			continue
		da.list_dir_begin()
		var fname := da.get_next()
		while fname != "":
			if not da.current_is_dir() and not fname.begins_with("."):
				var low := fname.to_lower()
				if not low.ends_with(".import"):
					var stem := _strip_known_ext(fname)
					if stem != "" and not stem.to_lower().ends_with("_scarred"):
						var pid := "%s/%s" % [key, stem]
						found[pid] = true
			fname = da.get_next()
		da.list_dir_end()
		if not found.is_empty():
			break
	var result: Array = found.keys()
	result.sort()
	_folder_cache[key] = result
	return result


static func list_tier_portraits(folder: String, prefixes: Array) -> Array:
	var all_ids := scan_faction_portraits(folder)
	if all_ids.is_empty():
		return []
	var out: Array = []
	for raw_pid in all_ids:
		var pid := str(raw_pid)
		var slash := pid.rfind("/")
		var stem := pid.substr(slash + 1).to_lower() if slash >= 0 else pid.to_lower()
		for raw_pre in prefixes:
			if stem.begins_with(str(raw_pre).to_lower()):
				out.append(pid)
				break
	return out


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


static func has_explicit_scarred_texture(portrait_id: String) -> bool:
	var pid := portrait_id.strip_edges()
	if pid == "":
		return false
	return _try_load_exact("%s_scarred" % pid) != null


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
	if fac != "":
		var discovered := scan_faction_portraits(fac)
		if not discovered.is_empty():
			var fallback_idx := absi(pid.hash()) % discovered.size() if pid != "" else 0
			var disc_tex := _try_load_exact(str(discovered[fallback_idx]))
			if disc_tex != null:
				return disc_tex
	if fac in CORE_FACTIONS:
		var anchor_tex := _try_load_exact("%s/flag_01" % fac)
		if anchor_tex != null:
			return anchor_tex
	return null


static func assign_officer_portrait_id(faction_id: String, role: String, char_id: String = "", officer_uid: String = "", used_ids: Dictionary = {}) -> String:
	var fac := faction_id.strip_edges().to_lower()
	if fac not in CORE_FACTIONS and fac != "pirates" and fac != "solarian":
		fac = "manticore"
	var seed_str := char_id if char_id != "" else (officer_uid if officer_uid != "" else "%s_%s" % [fac, role])
	if fac == "pirates":
		var p_disc := list_tier_portraits("pirates", ["nemesis_", "flag_", "pirate_"])
		if p_disc.is_empty():
			p_disc = scan_faction_portraits("pirates")
		if not p_disc.is_empty():
			return _pick_from_pool(p_disc, seed_str, used_ids)
		return "pirates/nemesis_01"
	if fac == "solarian":
		var s_disc := list_tier_portraits("solarian", ["flag_", "line_"])
		if s_disc.is_empty():
			s_disc = scan_faction_portraits("solarian")
		if not s_disc.is_empty():
			return _pick_from_pool(s_disc, seed_str, used_ids)
		return "solarian/flag_01"

	var pool: Array = []
	if role == "ADM":
		pool = list_tier_portraits(fac, ["flag_"])
		if pool.is_empty():
			pool = ["%s/flag_01" % fac, "%s/flag_02" % fac, "%s/flag_03" % fac]
	elif char_id != "":
		pool = list_tier_portraits(fac, ["line_", "co_", "flag_"])
		if pool.is_empty():
			pool = ["%s/line_01" % fac, "%s/line_02" % fac, "%s/line_03" % fac, "%s/flag_02" % fac, "%s/flag_01" % fac]
	elif role == "CO":
		pool = list_tier_portraits(fac, ["line_", "co_", "wing_"])
		if pool.is_empty():
			pool = ["%s/line_01" % fac, "%s/line_02" % fac, "%s/line_03" % fac, "%s/line_04" % fac, "%s/wing_01" % fac, "%s/wing_02" % fac]
	else:
		pool = list_tier_portraits(fac, ["wing_", "line_", "co_"])
		if pool.is_empty():
			pool = ["%s/wing_01" % fac, "%s/wing_02" % fac, "%s/wing_03" % fac, "%s/wing_04" % fac, "%s/line_01" % fac, "%s/line_02" % fac]
	return _pick_from_pool(pool, seed_str, used_ids)


static func _pick_from_pool(pool: Array, seed_str: String, used_ids: Dictionary) -> String:
	if pool.is_empty():
		return ""
	var start_idx := absi(seed_str.hash()) % pool.size()
	if not used_ids.is_empty():
		for i in range(pool.size()):
			var cand := str(pool[(start_idx + i) % pool.size()])
			if not used_ids.has(cand):
				return cand
	return str(pool[start_idx])
