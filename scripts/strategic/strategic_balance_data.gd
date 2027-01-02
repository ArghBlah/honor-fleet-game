# Build 419 (Packet 20): Data-Driven 4X Balance Table Loader & Schema Validator.
# Loads validated JSON tables from res://data/strategic/*.json with clean fallback defaults.
class_name StrategicBalanceData
extends RefCounted

const FACTIONS_PATH := "res://data/strategic/factions.json"
const CLASS_POWER_PATH := "res://data/strategic/class_power.json"
const COMMAND_FORTS_PATH := "res://data/strategic/command_and_forts.json"
const SHIP_CATALOG_PATH := "res://data/strategic/ship_catalog.json"
const BURES_BALANCE_PATH := "res://data/strategic/bures_balance.json"

static var _loaded: bool = false
static var _errors: Array[String] = []
static var _loaded_files: Array[String] = []

static var _factions: Dictionary = {}
static var _class_power: Dictionary = {}
static var _command_span: Dictionary = {}
static var _fort_tiers: Dictionary = {}
static var _ship_catalog: Dictionary = {}
static var _bures_balance: Dictionary = {}


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		_errors.append("Missing balance table: %s" % path)
		return {}
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		_errors.append("Unable to open balance table: %s" % path)
		return {}
	var raw_text: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(raw_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		_errors.append("Invalid JSON root in %s (expected Object)" % path)
		return {}
	_loaded_files.append(path)
	return parsed as Dictionary


static func _parse_color(raw: Variant, fallback: Color = Color(0.72, 0.76, 0.84)) -> Color:
	if typeof(raw) == TYPE_COLOR:
		return raw as Color
	if typeof(raw) == TYPE_ARRAY:
		var arr: Array = raw as Array
		if arr.size() >= 3:
			var a: float = clampf(float(arr[3]), 0.0, 1.0) if arr.size() >= 4 else 1.0
			return Color(clampf(float(arr[0]), 0.0, 1.0), clampf(float(arr[1]), 0.0, 1.0), clampf(float(arr[2]), 0.0, 1.0), a)
	return fallback


static func _ensure_loaded() -> void:
	if _loaded:
		return
	reload_all()


static func reload_all() -> void:
	_loaded = true
	_errors.clear()
	_loaded_files.clear()
	_factions = _load_factions()
	_class_power = _load_class_power()
	_load_command_and_forts()
	_ship_catalog = _load_ship_catalog()
	_bures_balance = _load_bures_balance()


static func _load_factions() -> Dictionary:
	var root: Dictionary = _read_json(FACTIONS_PATH)
	var out: Dictionary = {}
	var raw_factions: Variant = root.get("factions", {})
	if typeof(raw_factions) != TYPE_DICTIONARY or (raw_factions as Dictionary).is_empty():
		_errors.append("factions.json missing non-empty 'factions' dictionary")
		return out
	for fid_raw in (raw_factions as Dictionary).keys():
		var fid: String = str(fid_raw)
		var entry_v: Variant = (raw_factions as Dictionary)[fid_raw]
		if typeof(entry_v) != TYPE_DICTIONARY:
			_errors.append("factions.json[%s] is not an Object" % fid)
			continue
		var src: Dictionary = entry_v as Dictionary
		var pool_out: Array = []
		var raw_pool: Variant = src.get("ship_pool", [])
		if typeof(raw_pool) == TYPE_ARRAY:
			for sp_v in (raw_pool as Array):
				var sp_s: String = str(sp_v).strip_edges()
				if sp_s != "":
					pool_out.append(sp_s)
		out[fid] = {
			"name": str(src.get("name", fid.capitalize())),
			"short": str(src.get("short", fid.left(3).to_upper())),
			"prefix": str(src.get("prefix", "INS")),
			"color": _parse_color(src.get("color", [0.72, 0.76, 0.84])),
			"pros": str(src.get("pros", "")),
			"cons": str(src.get("cons", "")),
			"annual_budget": maxi(0, int(src.get("annual_budget", 0))),
			"start_treasury": maxi(0, int(src.get("start_treasury", 0))),
			"start_missiles": maxi(0, int(src.get("start_missiles", 0))),
			"start_spares": maxi(0, int(src.get("start_spares", 0))),
			"start_approval": clampf(float(src.get("start_approval", 60.0)), 5.0, 100.0),
			"trade_mult": clampf(float(src.get("trade_mult", 1.0)), 0.1, 5.0),
			"yard_mult": clampf(float(src.get("yard_mult", 1.0)), 0.1, 5.0),
			"upkeep_mult": clampf(float(src.get("upkeep_mult", 1.0)), 0.1, 5.0),
			"crew_bonus": clampf(float(src.get("crew_bonus", 1.0)), 0.2, 3.0),
			"ship_pool": pool_out,
		}
	return out


static func _load_class_power() -> Dictionary:
	var root: Dictionary = _read_json(CLASS_POWER_PATH)
	var out: Dictionary = {}
	var raw_cp: Variant = root.get("class_power", {})
	if typeof(raw_cp) != TYPE_DICTIONARY or (raw_cp as Dictionary).is_empty():
		_errors.append("class_power.json missing non-empty 'class_power' dictionary")
		return out
	for cid_raw in (raw_cp as Dictionary).keys():
		var cid: String = str(cid_raw)
		var pwr: float = float((raw_cp as Dictionary)[cid_raw])
		out[cid] = clampf(pwr, 0.5, 2000.0)
	return out


static func _load_command_and_forts() -> void:
	var root: Dictionary = _read_json(COMMAND_FORTS_PATH)
	var raw_cs: Variant = root.get("command_span", {})
	if typeof(raw_cs) == TYPE_DICTIONARY:
		var cs: Dictionary = raw_cs as Dictionary
		_command_span = {
			"base": clampi(int(cs.get("base", 7)), 1, 64),
			"bures_pct_per_excess": clampf(float(cs.get("bures_pct_per_excess", 0.08)), 0.0, 1.0),
			"admin_cr_base": clampf(float(cs.get("admin_cr_base", 45.0)), 0.0, 500.0),
			"admin_cr_high": clampf(float(cs.get("admin_cr_high", 65.0)), 0.0, 500.0),
		}
	else:
		_errors.append("command_and_forts.json missing 'command_span' dictionary")
		_command_span = {}
	_fort_tiers = {}
	var raw_ft: Variant = root.get("fort_tiers", {})
	if typeof(raw_ft) == TYPE_DICTIONARY and not (raw_ft as Dictionary).is_empty():
		for tier_raw in (raw_ft as Dictionary).keys():
			var tier_i: int = int(str(tier_raw))
			var td_v: Variant = (raw_ft as Dictionary)[tier_raw]
			if tier_i <= 0 or typeof(td_v) != TYPE_DICTIONARY:
				_errors.append("command_and_forts.json invalid fort_tiers entry '%s'" % str(tier_raw))
				continue
			var td: Dictionary = td_v as Dictionary
			_fort_tiers[tier_i] = {
				"cr": clampf(float(td.get("cr", 140.0)), 0.0, 10000.0),
				"spares": clampi(int(td.get("spares", 35)), 0, 5000),
				"upkeep_cr": clampf(float(td.get("upkeep_cr", 20.0)), 0.0, 2000.0),
				"label": str(td.get("label", "Orbital Fort T%d" % tier_i)),
			}
	else:
		_errors.append("command_and_forts.json missing non-empty 'fort_tiers' dictionary")


static func _load_ship_catalog() -> Dictionary:
	var root: Dictionary = _read_json(SHIP_CATALOG_PATH)
	var out: Dictionary = {}
	var raw_cat: Variant = root.get("ship_catalog", {})
	if typeof(raw_cat) != TYPE_DICTIONARY or (raw_cat as Dictionary).is_empty():
		_errors.append("ship_catalog.json missing non-empty 'ship_catalog' dictionary")
		return out
	for cid_raw in (raw_cat as Dictionary).keys():
		var cid: String = str(cid_raw)
		var sp_v: Variant = (raw_cat as Dictionary)[cid_raw]
		if typeof(sp_v) != TYPE_DICTIONARY:
			_errors.append("ship_catalog.json[%s] is not an Object" % cid)
			continue
		var src: Dictionary = sp_v as Dictionary
		var item: Dictionary = {
			"role": str(src.get("role", "CL")),
			"tons": maxi(1000, int(src.get("tons", 100000))),
			"cost_cr": maxi(1, int(src.get("cost_cr", 200))),
			"cost_spares": maxi(0, int(src.get("cost_spares", 40))),
			"crew_req": maxi(1, int(src.get("crew_req", 40))),
			"build_days": clampf(float(src.get("build_days", 200.0)), 10.0, 5000.0),
			"upkeep_cr": maxi(0, int(src.get("upkeep_cr", 30))),
			"min_yard_tier": clampi(int(src.get("min_yard_tier", 1)), 1, 2),
			"slip_weight": clampi(int(src.get("slip_weight", 1)), 1, 4),
			"era_tier": clampi(int(src.get("era_tier", 1)), 1, 4),
			"unlock_gate": str(src.get("unlock_gate", "")),
		}
		if src.has("label"):
			item["label"] = str(src["label"])
		for bkey in ["pod_layer", "q_ship", "clac_carrier", "is_lac_squadron", "requires_clac", "is_manned_scout", "engineering"]:
			if src.has(bkey):
				item[bkey] = bool(src[bkey])
		if src.has("lac_bays_max"):
			item["lac_bays_max"] = clampi(int(src["lac_bays_max"]), 0, 24)
		if src.has("lac_launch_rate"):
			item["lac_launch_rate"] = clampi(int(src["lac_launch_rate"]), 0, 12)
		if src.has("default_lac_wing") and typeof(src["default_lac_wing"]) == TYPE_ARRAY:
			var wing_out: Array = []
			for w_v in (src["default_lac_wing"] as Array):
				wing_out.append(str(w_v))
			item["default_lac_wing"] = wing_out
		out[cid] = item
	return out


static func _load_bures_balance() -> Dictionary:
	var root: Dictionary = _read_json(BURES_BALANCE_PATH)
	if root.is_empty():
		return {}
	var out: Dictionary = {
		"max_level": clampi(int(root.get("max_level", 5)), 1, 10),
		"repeatable_max_level": clampi(int(root.get("repeatable_max_level", 20)), 5, 50),
		"repeatable_bonus_per_lv": clampf(float(root.get("repeatable_bonus_per_lv", 0.02)), 0.001, 0.25),
		"base_monthly_lab_floor": clampf(float(root.get("base_monthly_lab_floor", 18.0)), 1.0, 200.0),
		"faction_rp_mult": {},
		"campaign_scale_rp_mult": {},
		"difficulty_ai_rd_mult": {},
		"faction_doctrine_alloc": {},
	}
	for dict_key in ["faction_rp_mult", "campaign_scale_rp_mult", "difficulty_ai_rd_mult"]:
		var raw_m: Variant = root.get(dict_key, {})
		if typeof(raw_m) == TYPE_DICTIONARY:
			var dst_m: Dictionary = {}
			for k in (raw_m as Dictionary).keys():
				dst_m[str(k)] = clampf(float((raw_m as Dictionary)[k]), 0.1, 5.0)
			out[dict_key] = dst_m
		else:
			_errors.append("bures_balance.json missing '%s' dictionary" % dict_key)
	var raw_doc: Variant = root.get("faction_doctrine_alloc", {})
	if typeof(raw_doc) == TYPE_DICTIONARY:
		var dst_doc: Dictionary = {}
		for fid_raw in (raw_doc as Dictionary).keys():
			var fid: String = str(fid_raw)
			var fv: Variant = (raw_doc as Dictionary)[fid_raw]
			if typeof(fv) == TYPE_DICTIONARY:
				var fdict: Dictionary = {}
				for fk in (fv as Dictionary).keys():
					fdict[str(fk)] = clampf(float((fv as Dictionary)[fk]), 0.0, 100.0)
				dst_doc[fid] = fdict
		out["faction_doctrine_alloc"] = dst_doc
	else:
		_errors.append("bures_balance.json missing 'faction_doctrine_alloc' dictionary")
	return out


static func get_faction_defs(fallback: Dictionary = {}) -> Dictionary:
	_ensure_loaded()
	return _factions if not _factions.is_empty() else fallback


static func get_class_power(fallback: Dictionary = {}) -> Dictionary:
	_ensure_loaded()
	return _class_power if not _class_power.is_empty() else fallback


static func get_command_span(fallback: Dictionary = {}) -> Dictionary:
	_ensure_loaded()
	return _command_span if not _command_span.is_empty() else fallback


static func get_fort_tiers(fallback: Dictionary = {}) -> Dictionary:
	_ensure_loaded()
	return _fort_tiers if not _fort_tiers.is_empty() else fallback


static func get_ship_catalog(fallback: Dictionary = {}) -> Dictionary:
	_ensure_loaded()
	return _ship_catalog if not _ship_catalog.is_empty() else fallback


static func get_bures_balance(fallback: Dictionary = {}) -> Dictionary:
	_ensure_loaded()
	return _bures_balance if not _bures_balance.is_empty() else fallback


static func validate_all() -> Dictionary:
	_ensure_loaded()
	return {
		"ok": _errors.is_empty() and _loaded_files.size() == 5,
		"errors": _errors.duplicate(),
		"loaded_files": _loaded_files.duplicate(),
		"faction_count": _factions.size(),
		"class_power_count": _class_power.size(),
		"fort_tier_count": _fort_tiers.size(),
		"ship_catalog_count": _ship_catalog.size(),
		"bures_loaded": not _bures_balance.is_empty(),
	}
