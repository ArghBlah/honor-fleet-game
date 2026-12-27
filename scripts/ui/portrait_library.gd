# Build 158 / 159: 3-Layer Deterministic Character Portrait Library, Auto-Scanning Drop-In Pools & Texture Cache.
# Resolves portrait_id strings to 4:5 oil-on-linen raster portraits under res://assets/portraits/
# with _scarred injury variants, auto-discovered faction pools, faction Tier 1 anchor fallback, and zero-crash runtime loading.
class_name PortraitLibrary
extends RefCounted

const CharacterNamesType = preload("res://scripts/combat/character_names.gd")
const OfficerTraitsType = preload("res://scripts/combat/officer_traits.gd")
const TextureCacheLoaderType = preload("res://scripts/ui/texture_cache_loader.gd")

const PORTRAIT_ROOT := "res://assets/portraits/"
const EXTENSIONS := [".webp", ".png", ".jpg", ".jpeg"]
const CORE_FACTIONS := ["manticore", "haven", "andermani", "silesia"]

# Visually verified gender mapping ("m" | "f") for every portrait asset under res://assets/portraits/.
const PORTRAIT_GENDER := {
	"andermani/chien_lu_anderman": "m",
	"andermani/flag_01": "m",
	"andermani/flag_02": "f",
	"andermani/flag_03": "m",
	"andermani/flag_04": "f",
	"andermani/flag_05": "m",
	"andermani/flag_06": "f",
	"andermani/line_01": "m",
	"andermani/line_02": "f",
	"andermani/line_03": "m",
	"andermani/line_04": "f",
	"andermani/line_05": "m",
	"andermani/line_06": "f",
	"andermani/wing_01": "m",
	"andermani/wing_02": "f",
	"andermani/wing_03": "m",
	"andermani/wing_04": "f",
	"andermani/wing_05": "m",
	"andermani/wing_06": "f",
	"civilians/admiralty_01": "m",
	"civilians/admiralty_02": "f",
	"civilians/high_ridge": "m",
	"civilians/klaus_hauptman": "m",
	"civilians/merchants_01": "f",
	"civilians/merchants_02": "m",
	"civilians/merchants_03": "f",
	"civilians/nobility_01": "m",
	"civilians/nobility_02": "f",
	"civilians/nobility_03": "m",
	"civilians/parliament_01": "f",
	"civilians/parliament_02": "m",
	"haven/cordelia_ransom": "f",
	"haven/eloise_pritchart": "f",
	"haven/flag_01": "m",
	"haven/flag_02": "m",
	"haven/flag_03": "f",
	"haven/flag_04": "m",
	"haven/flag_05": "f",
	"haven/flag_06": "m",
	"haven/javier_giscard": "m",
	"haven/lester_tourville": "m",
	"haven/line_01": "f",
	"haven/line_02": "m",
	"haven/line_03": "m",
	"haven/line_04": "f",
	"haven/line_05": "m",
	"haven/line_06": "f",
	"haven/line_07": "m",
	"haven/line_08": "f",
	"haven/oscar_saint_just": "m",
	"haven/rhn_01": "m",
	"haven/rhn_02": "f",
	"haven/shannon_foraker": "f",
	"haven/statesec_01": "f",
	"haven/statesec_02": "m",
	"haven/thomas_theisman": "m",
	"haven/victor_cachat": "m",
	"haven/wing_01": "m",
	"haven/wing_02": "f",
	"haven/wing_03": "f",
	"haven/wing_04": "m",
	"manticore/abigail_hearns": "f",
	"manticore/aivars_terekhov": "m",
	"manticore/alistair_mckeon": "m",
	"manticore/flag_01": "f",
	"manticore/flag_02": "m",
	"manticore/flag_03": "m",
	"manticore/flag_04": "f",
	"manticore/flag_05": "m",
	"manticore/flag_06": "f",
	"manticore/honor_harrington": "f",
	"manticore/line_01": "f",
	"manticore/line_02": "m",
	"manticore/line_03": "m",
	"manticore/line_04": "f",
	"manticore/line_05": "m",
	"manticore/line_06": "f",
	"manticore/line_07": "m",
	"manticore/line_08": "f",
	"manticore/mark_sarnow": "m",
	"manticore/michelle_henke": "f",
	"manticore/queen_elizabeth": "f",
	"manticore/rmmc_01": "m",
	"manticore/rmmc_02": "f",
	"manticore/white_haven": "m",
	"manticore/wing_01": "f",
	"manticore/wing_02": "m",
	"manticore/wing_03": "m",
	"manticore/wing_04": "f",
	"manticore/wing_05": "m",
	"pirates/andre_warnecke": "m",
	"pirates/nemesis_01": "m",
	"pirates/nemesis_02": "f",
	"pirates/nemesis_03": "m",
	"pirates/nemesis_04": "f",
	"pirates/raider_01": "m",
	"pirates/raider_02": "f",
	"pirates/raider_03": "m",
	"pirates/raider_04": "f",
	"pirates/raider_05": "m",
	"polities/alfredo_yu": "m",
	"polities/alizon_01": "f",
	"polities/alizon_02": "m",
	"polities/anton_zilwicki": "m",
	"polities/erewhon_01": "f",
	"polities/erewhon_02": "m",
	"polities/grayson_01": "m",
	"polities/grayson_02": "f",
	"polities/grayson_03": "m",
	"polities/grayson_04": "f",
	"polities/grayson_05": "m",
	"polities/protector_benjamin": "m",
	"polities/torch_01": "f",
	"polities/torch_02": "m",
	"polities/trevors_star_01": "m",
	"polities/trevors_star_02": "f",
	"polities/wesley_matthews": "m",
	"polities/zanzibar_01": "m",
	"polities/zanzibar_02": "f",
	"silesia/corsair_01": "m",
	"silesia/corsair_02": "f",
	"silesia/corsair_03": "m",
	"silesia/flag_01": "f",
	"silesia/flag_02": "m",
	"silesia/flag_03": "m",
	"silesia/flag_04": "f",
	"silesia/flag_05": "m",
	"silesia/flag_06": "f",
	"silesia/line_01": "f",
	"silesia/line_02": "m",
	"silesia/line_03": "m",
	"silesia/line_04": "f",
	"silesia/line_05": "m",
	"silesia/line_06": "f",
	"silesia/wing_01": "m",
	"silesia/wing_02": "f",
	"silesia/wing_03": "m",
	"silesia/wing_04": "f",
	"solarian/albrecht_detweiler": "m",
	"solarian/flag_01": "m",
	"solarian/flag_02": "f",
	"solarian/flag_03": "m",
	"solarian/flag_04": "f",
	"solarian/flag_05": "m",
	"solarian/flag_06": "f",
	"solarian/josef_byng": "m",
	"solarian/line_01": "m",
	"solarian/line_02": "f",
	"solarian/line_03": "m",
	"solarian/line_04": "f",
	"solarian/line_05": "m",
	"solarian/line_06": "f",
	"solarian/sandra_crandall": "f",
}

# Build 283 (Phase C2): Pinned canon character portraits (1-to-1 deterministic mapping).
const CANON_CHARACTER_PORTRAITS := {
	"honor_harrington": "manticore/honor_harrington",
	"white_haven": "manticore/white_haven",
	"michelle_henke": "manticore/michelle_henke",
	"alistair_mckeon": "manticore/alistair_mckeon",
	"mark_sarnow": "manticore/mark_sarnow",
	"aivars_terekhov": "manticore/aivars_terekhov",
	"abigail_hearns": "manticore/abigail_hearns",
	"queen_elizabeth": "manticore/queen_elizabeth",
	"klaus_hauptman": "civilians/klaus_hauptman",
	"high_ridge": "civilians/high_ridge",
	"thomas_theisman": "haven/thomas_theisman",
	"lester_tourville": "haven/lester_tourville",
	"javier_giscard": "haven/javier_giscard",
	"eloise_pritchart": "haven/eloise_pritchart",
	"oscar_saint_just": "haven/oscar_saint_just",
	"cordelia_ransom": "haven/cordelia_ransom",
	"shannon_foraker": "haven/shannon_foraker",
	"protector_benjamin": "polities/protector_benjamin",
	"wesley_matthews": "polities/wesley_matthews",
	"alfredo_yu": "polities/alfredo_yu",
	"chien_lu_anderman": "andermani/chien_lu_anderman",
	"sandra_crandall": "solarian/sandra_crandall",
	"josef_byng": "solarian/josef_byng",
	"andre_warnecke": "pirates/andre_warnecke",
	"anton_zilwicki": "polities/anton_zilwicki",
	"victor_cachat": "haven/victor_cachat",
	"albrecht_detweiler": "solarian/albrecht_detweiler",
}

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
	return TextureCacheLoaderType.try_load_cached(_tex_cache, PORTRAIT_ROOT, cid, EXTENSIONS)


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


static func portrait_gender(pid: String) -> String:
	var key := pid.strip_edges().to_lower()
	if key.ends_with("_scarred"):
		key = key.left(key.length() - 8)
	return str(PORTRAIT_GENDER.get(key, ""))


static func is_portrait_gender_match(pid: String, gender: String) -> bool:
	var g := CharacterNamesType.normalize_gender(gender)
	if g == "":
		return true
	var pg := portrait_gender(pid)
	if pg == "":
		return true
	return pg == g


static func _filter_pool_by_gender(pool: Array, gender: String, fallback_folder: String) -> Array:
	var g := CharacterNamesType.normalize_gender(gender)
	if g == "":
		return pool
	var matched: Array = []
	for raw_pid in pool:
		var pid := str(raw_pid)
		if portrait_gender(pid) == g:
			matched.append(pid)
	if not matched.is_empty():
		return matched
	var all_fac := scan_faction_portraits(fallback_folder)
	for raw_pid2 in all_fac:
		var pid2 := str(raw_pid2)
		if portrait_gender(pid2) == g:
			matched.append(pid2)
	if not matched.is_empty():
		return matched
	return pool


static func assign_officer_portrait_id(faction_id: String, role: String, char_id: String = "", officer_uid: String = "", used_ids: Dictionary = {}, gender: String = "") -> String:
	var cid_key := char_id.strip_edges().to_lower()
	if cid_key != "":
		if CANON_CHARACTER_PORTRAITS.has(cid_key):
			return str(CANON_CHARACTER_PORTRAITS[cid_key])
		if OfficerTraitsType.RARE_CHARACTERS.has(cid_key):
			var pinned_pid := str((OfficerTraitsType.RARE_CHARACTERS[cid_key] as Dictionary).get("portrait_id", "")).strip_edges()
			if pinned_pid != "":
				return pinned_pid
	var fac := faction_id.strip_edges().to_lower()
	if fac not in CORE_FACTIONS and fac != "pirates" and fac != "solarian":
		fac = "manticore"
	var g := CharacterNamesType.normalize_gender(gender)
	if g == "" and char_id != "" and OfficerTraitsType.RARE_CHARACTERS.has(char_id):
		g = CharacterNamesType.normalize_gender(str((OfficerTraitsType.RARE_CHARACTERS[char_id] as Dictionary).get("gender", "")))
	if g == "" and officer_uid != "":
		g = CharacterNamesType.infer_gender_from_name(officer_uid)
	var seed_str := char_id if char_id != "" else (officer_uid if officer_uid != "" else "%s_%s" % [fac, role])
	if fac == "pirates":
		var p_disc := list_tier_portraits("pirates", ["nemesis_", "raider_", "flag_", "pirate_"])
		if p_disc.is_empty():
			p_disc = scan_faction_portraits("pirates")
		if not p_disc.is_empty():
			return _pick_from_pool(_filter_pool_by_gender(p_disc, g, "pirates"), seed_str, used_ids)
		return "pirates/nemesis_02" if g == "f" else "pirates/nemesis_01"
	if fac == "solarian":
		var s_disc := list_tier_portraits("solarian", ["flag_", "line_"])
		if s_disc.is_empty():
			s_disc = scan_faction_portraits("solarian")
		if not s_disc.is_empty():
			return _pick_from_pool(_filter_pool_by_gender(s_disc, g, "solarian"), seed_str, used_ids)
		return "solarian/flag_02" if g == "f" else "solarian/flag_01"

	var pool: Array = []
	var role_up := role.strip_edges().to_upper()
	if role_up == "ADM" or role_up == "ADMIRAL":
		pool = list_tier_portraits(fac, ["flag_", "rhn_"])
		if pool.is_empty():
			pool = ["%s/flag_01" % fac, "%s/flag_02" % fac]
	elif char_id != "":
		pool = list_tier_portraits(fac, ["line_", "co_", "flag_", "rhn_", "corsair_"])
		if pool.is_empty():
			pool = ["%s/line_01" % fac, "%s/line_02" % fac, "%s/flag_02" % fac, "%s/flag_01" % fac]
	elif role_up == "CO":
		pool = list_tier_portraits(fac, ["line_", "co_", "wing_", "rmmc_", "rhn_", "statesec_", "corsair_"])
		if pool.is_empty():
			pool = ["%s/line_01" % fac, "%s/line_02" % fac, "%s/wing_01" % fac, "%s/wing_02" % fac]
	else:
		pool = list_tier_portraits(fac, ["wing_", "line_", "co_", "rmmc_", "rhn_", "statesec_", "corsair_"])
		if pool.is_empty():
			pool = ["%s/wing_01" % fac, "%s/wing_02" % fac, "%s/line_01" % fac, "%s/line_02" % fac]
	pool = _filter_pool_by_gender(pool, g, fac)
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
