# Build 111 (Slice 3): Modular Ship Designer, Procedural 11x19 SITS Hit-Location Grid Generator
# & Drydock Refit Compatibility Engine. Pure simulation logic — zero SceneTree/Control deps.
class_name ShipDesigner
extends RefCounted

const BuResType = preload("res://scripts/strategic/bures_system.gd")

const FRAME_ORDER := ["lac", "dd", "cl", "ca", "bc", "bb", "sd", "clac"]
const ARCH_CONVENTIONAL := "conventional"
const ARCH_POD_LAYER := "pod_layer"

const REFIT_COST_FRAC := 0.35
const REFIT_DAYS_FRAC := 0.30

const HULL_FRAMES := {
	"lac": {
		"id": "lac", "role": "LAC", "label": "LAC Squadron (6x)",
		"base_tons": 21000, "scale": 2, "space_max": 82, "base_hull": 52,
		"missile_size": 5, "min_yard_tier": 1, "slip_weight": 1,
		"base_cr": 100, "base_spares": 22, "base_crew": 14, "base_days": 98.0, "base_upkeep": 15,
		"base_thrust": 6, "max_bm": 6, "max_bl": 4, "max_bg": 2, "max_cm_w": 6, "max_cl_w": 6, "max_cg_w": 6,
		"max_pd": 5, "max_cml": 5, "max_ecm": 4, "max_decoys": 4, "max_armor": 1, "max_sidewall": 3,
		"max_pod_roll": 0, "max_pods": 0, "max_lac_bays": 0, "max_lac_launch": 0,
		"laser_dmg": "8/5/3L", "graser_dmg": "12/8/4G",
	},
	"dd": {
		"id": "dd", "role": "DD", "label": "Destroyer",
		"base_tons": 82000, "scale": 3, "space_max": 140, "base_hull": 118,
		"missile_size": 4, "min_yard_tier": 1, "slip_weight": 1,
		"base_cr": 220, "base_spares": 42, "base_crew": 38, "base_days": 260.0, "base_upkeep": 33,
		"base_thrust": 4, "max_bm": 8, "max_bl": 6, "max_bg": 2, "max_cm_w": 3, "max_cl_w": 3, "max_cg_w": 0,
		"max_pd": 6, "max_cml": 5, "max_ecm": 3, "max_decoys": 4, "max_armor": 1, "max_sidewall": 3,
		"max_pod_roll": 2, "max_pods": 24,
		"laser_dmg": "8/5/3L", "graser_dmg": "8/4G",
	},
	"cl": {
		"id": "cl", "role": "CL", "label": "Light Cruiser",
		"base_tons": 135000, "scale": 4, "space_max": 220, "base_hull": 148,
		"missile_size": 6, "min_yard_tier": 1, "slip_weight": 1,
		"base_cr": 335, "base_spares": 68, "base_crew": 66, "base_days": 390.0, "base_upkeep": 48,
		"base_thrust": 4, "max_bm": 12, "max_bl": 8, "max_bg": 3, "max_cm_w": 4, "max_cl_w": 4, "max_cg_w": 1,
		"max_pd": 8, "max_cml": 7, "max_ecm": 4, "max_decoys": 6, "max_armor": 2, "max_sidewall": 4,
		"max_pod_roll": 3, "max_pods": 36,
		"laser_dmg": "9/6/4L", "graser_dmg": "9/5G",
	},
	"ca": {
		"id": "ca", "role": "CA", "label": "Heavy Cruiser",
		"base_tons": 275000, "scale": 5, "space_max": 295, "base_hull": 196,
		"missile_size": 7, "min_yard_tier": 1, "slip_weight": 1,
		"base_cr": 545, "base_spares": 112, "base_crew": 115, "base_days": 570.0, "base_upkeep": 72,
		"base_thrust": 3, "max_bm": 16, "max_bl": 8, "max_bg": 6, "max_cm_w": 5, "max_cl_w": 4, "max_cg_w": 2,
		"max_pd": 10, "max_cml": 9, "max_ecm": 4, "max_decoys": 8, "max_armor": 2, "max_sidewall": 5,
		"max_pod_roll": 4, "max_pods": 52,
		"laser_dmg": "10/7/5L", "graser_dmg": "10/6G",
	},
	"bc": {
		"id": "bc", "role": "BC", "label": "Battlecruiser",
		"base_tons": 760000, "scale": 6, "space_max": 470, "base_hull": 295,
		"missile_size": 8, "min_yard_tier": 2, "slip_weight": 2,
		"base_cr": 940, "base_spares": 200, "base_crew": 190, "base_days": 825.0, "base_upkeep": 117,
		"base_thrust": 3, "max_bm": 26, "max_bl": 10, "max_bg": 10, "max_cm_w": 6, "max_cl_w": 4, "max_cg_w": 3,
		"max_pd": 12, "max_cml": 12, "max_ecm": 5, "max_decoys": 8, "max_armor": 3, "max_sidewall": 5,
		"max_pod_roll": 6, "max_pods": 80,
		"laser_dmg": "11/8/5L", "graser_dmg": "13/9/5G",
	},
	"bb": {
		"id": "bb", "role": "BB", "label": "Battleship",
		"base_tons": 1350000, "scale": 7, "space_max": 585, "base_hull": 365,
		"missile_size": 8, "min_yard_tier": 2, "slip_weight": 2,
		"base_cr": 1180, "base_spares": 255, "base_crew": 235, "base_days": 945.0, "base_upkeep": 144,
		"base_thrust": 2, "max_bm": 30, "max_bl": 12, "max_bg": 12, "max_cm_w": 8, "max_cl_w": 4, "max_cg_w": 4,
		"max_pd": 14, "max_cml": 14, "max_ecm": 5, "max_decoys": 8, "max_armor": 3, "max_sidewall": 5,
		"max_pod_roll": 8, "max_pods": 100,
		"laser_dmg": "12/8/5L", "graser_dmg": "14/10/6G",
	},
	"sd": {
		"id": "sd", "role": "SD", "label": "Superdreadnought",
		"base_tons": 6500000, "scale": 8, "space_max": 725, "base_hull": 470,
		"missile_size": 9, "min_yard_tier": 2, "slip_weight": 2,
		"base_cr": 1600, "base_spares": 355, "base_crew": 330, "base_days": 1120.0, "base_upkeep": 188,
		"base_thrust": 2, "max_bm": 36, "max_bl": 12, "max_bg": 16, "max_cm_w": 8, "max_cl_w": 4, "max_cg_w": 6,
		"max_pd": 16, "max_cml": 16, "max_ecm": 5, "max_decoys": 8, "max_armor": 3, "max_sidewall": 5,
		"max_pod_roll": 12, "max_pods": 140,
		"laser_dmg": "12/9/6L", "graser_dmg": "16/12/8/4G",
	},
	"clac": {
		"id": "clac", "role": "CLAC", "label": "LAC Carrier",
		"base_tons": 7800000, "scale": 8, "space_max": 680, "base_hull": 430,
		"missile_size": 8, "min_yard_tier": 2, "slip_weight": 2,
		"base_cr": 1520, "base_spares": 335, "base_crew": 295, "base_days": 1080.0, "base_upkeep": 177,
		"base_thrust": 2, "max_bm": 12, "max_bl": 8, "max_bg": 6, "max_cm_w": 6, "max_cl_w": 4, "max_cg_w": 3,
		"max_pd": 16, "max_cml": 16, "max_ecm": 5, "max_decoys": 8, "max_armor": 3, "max_sidewall": 5,
		"max_pod_roll": 0, "max_pods": 0, "max_lac_bays": 8, "max_lac_launch": 4,
		"laser_dmg": "12/9/6L", "graser_dmg": "14/10/6G",
	},
}

# Maps historical book classes to their hull frame & approximate refit-compatible baseline
const BOOK_CLASS_FRAME := {
	"falcon": "dd", "bastogne": "dd", "dolch": "dd", "gryf": "dd", "cheslav": "dd", "roland_ddp": "dd", "pathfinder": "dd",
	"courageous": "cl", "brilliance": "cl", "nachtschatten": "cl", "wroclaw": "cl",
	"apollo": "cl", "conqueror": "cl", "liberator": "cl",
	"crusader": "ca", "prince_consort": "ca", "telmach": "ca", "emden": "ca",
	"star_knight": "bc", "sword": "bc", "jarmon": "bc",
	"reliant": "bb", "silesia": "bb", "mendelssohn": "bb",
	"mars_b": "bb",
	"astra": "sd", "medusa_sdp": "sd",
	"minotaur_clac": "clac",
	"basic_lac": "lac", "shrike_lac": "lac", "ferret_lac": "lac", "katana_lac": "lac",
	"daedalus": "ca", "vauban_minelayer": "ca", "vulcan_tender": "ca", "korsarz_minelayer": "ca",
}

const BOOK_CLASS_PILOT_PATHS := {
	"falcon": "res://data/rmn/falcon_pilot.json",
	"pathfinder": "res://data/rmn/pathfinder_scout_pilot.json",
	"roland_ddp": "res://data/rmn/roland_ddp_pilot.json",
	"medusa_sdp": "res://data/rmn/medusa_sdp_pilot.json",
	"minotaur_clac": "res://data/rmn/minotaur_clac_pilot.json",
	"basic_lac": "res://data/rmn/basic_lac_pilot.json",
	"shrike_lac": "res://data/rmn/shrike_lac_pilot.json",
	"ferret_lac": "res://data/rmn/ferret_lac_pilot.json",
	"katana_lac": "res://data/rmn/katana_lac_pilot.json",
	"courageous": "res://data/rmn/courageous_pilot.json",
	"apollo": "res://data/rmn/apollo_pilot.json",
	"crusader": "res://data/rmn/crusader_pilot.json",
	"prince_consort": "res://data/rmn/prince_consort_pilot.json",
	"star_knight": "res://data/rmn/star_knight_pilot.json",
	"reliant": "res://data/rmn/reliant_pilot.json",
	"bastogne": "res://data/pn/bastogne_pilot.json",
	"brilliance": "res://data/pn/brilliance_pilot.json",
	"conqueror": "res://data/pn/conqueror_pilot.json",
	"sword": "res://data/pn/sword_pilot.json",
	"mars_b": "res://data/pn/mars_b_pilot.json",
	"astra": "res://data/pn/astra_pilot.json",
	"dolch": "res://data/ian/dolch_pilot.json",
	"nachtschatten": "res://data/ian/nachtschatten_pilot.json",
	"emden": "res://data/ian/emden_pilot.json",
	"mendelssohn": "res://data/ian/mendelssohn_pilot.json",
	"gryf": "res://data/scn/gryf_pilot.json",
	"cheslav": "res://data/scn/cheslav_pilot.json",
	"wroclaw": "res://data/scn/wroclaw_pilot.json",
	"telmach": "res://data/scn/telmach_pilot.json",
	"jarmon": "res://data/scn/jarmon_pilot.json",
	"silesia": "res://data/scn/silesia_pilot.json",
	"liberator": "res://data/misc/liberator_pilot.json",
	"daedalus": "res://data/rmn/daedalus_pilot.json",
	"vauban_minelayer": "res://data/pn/vauban_minelayer_pilot.json",
	"vulcan_tender": "res://data/ian/vulcan_tender_pilot.json",
	"korsarz_minelayer": "res://data/scn/korsarz_minelayer_pilot.json",
}

const SIDEWALL_TRACKS := {
	1: [-2, -1, 0, 1, 2],
	2: [-3, -2, -1, 0, 1, 2],
	3: [-4, -3, -2, -1, 0, 1, 2],
	4: [-4, -4, -3, -2, -1, 0, 1, 2],
	5: [-5, -4, -4, -3, -2, -1, 0, 1, 2],
}

const ROW_BANDS := [
	{"roll": "2-3", "width": 9},
	{"roll": "4-5", "width": 13},
	{"roll": "6-7", "width": 19},
	{"roll": "8", "width": 19},
	{"roll": "9-10", "width": 19},
	{"roll": "11", "width": 19},
	{"roll": "12-13", "width": 19},
	{"roll": "14", "width": 19},
	{"roll": "15-16", "width": 19},
	{"roll": "17-18", "width": 13},
	{"roll": "19-20", "width": 9},
]

static var _pilot_json_cache: Dictionary = {}
static var _eval_cache: Dictionary = {}


static func hull_frame_of(class_id: String, custom_designs: Dictionary = {}) -> String:
	if custom_designs.has(class_id):
		var cd: Dictionary = custom_designs[class_id]
		return str(cd.get("hull_frame", "cl"))
	return str(BOOK_CLASS_FRAME.get(class_id, "cl"))


static func architecture_of(class_id: String, custom_designs: Dictionary = {}) -> String:
	if custom_designs.has(class_id):
		var cd: Dictionary = custom_designs[class_id]
		return str(cd.get("architecture", ARCH_CONVENTIONAL))
	if class_id.ends_with("_sdp") or class_id.ends_with("_ddp") or class_id.ends_with("_bcp"):
		return ARCH_POD_LAYER
	return ARCH_CONVENTIONAL


static func make_default_design(hull_frame: String, faction_id: String = "manticore", arch: String = ARCH_CONVENTIONAL) -> Dictionary:
	var hf := hull_frame if HULL_FRAMES.has(hull_frame) else "ca"
	var fdef: Dictionary = HULL_FRAMES[hf]
	var clean_arch := arch if (arch == ARCH_CONVENTIONAL or arch == ARCH_POD_LAYER) else ARCH_CONVENTIONAL
	if hf == "lac" or hf == "clac":
		clean_arch = ARCH_CONVENTIONAL
	var preset := {
		"lac": {"bm": 2, "bl": 2, "bg": 0, "cmw": 3, "clw": 4, "cgw": 0, "sd": 10, "cmd": 1, "pd": 2, "cml": 2, "ecm": 2, "dcy": 2, "sw": 2, "arm": 0, "drv": 1},
		"dd": {"bm": 4, "bl": 3, "bg": 0, "cmw": 1, "clw": 2, "cgw": 0, "sd": 14, "cmd": 1, "pd": 3, "cml": 2, "ecm": 2, "dcy": 2, "sw": 2, "arm": 0, "drv": 1},
		"cl": {"bm": 6, "bl": 4, "bg": 1, "cmw": 2, "clw": 2, "cgw": 0, "sd": 16, "cmd": 2, "pd": 4, "cml": 4, "ecm": 2, "dcy": 4, "sw": 3, "arm": 1, "drv": 1},
		"ca": {"bm": 8, "bl": 3, "bg": 2, "cmw": 2, "clw": 2, "cgw": 0, "sd": 18, "cmd": 2, "pd": 6, "cml": 6, "ecm": 3, "dcy": 6, "sw": 3, "arm": 1, "drv": 1},
		"bc": {"bm": 18, "bl": 6, "bg": 5, "cmw": 4, "clw": 2, "cgw": 1, "sd": 18, "cmd": 3, "pd": 8, "cml": 8, "ecm": 4, "dcy": 6, "sw": 4, "arm": 2, "drv": 1},
		"bb": {"bm": 22, "bl": 8, "bg": 7, "cmw": 4, "clw": 2, "cgw": 2, "sd": 20, "cmd": 3, "pd": 10, "cml": 10, "ecm": 4, "dcy": 6, "sw": 4, "arm": 2, "drv": 1},
		"sd": {"bm": 24, "bl": 6, "bg": 10, "cmw": 6, "clw": 2, "cgw": 3, "sd": 22, "cmd": 4, "pd": 12, "cml": 12, "ecm": 5, "dcy": 8, "sw": 4, "arm": 3, "drv": 1},
		"clac": {"bm": 8, "bl": 6, "bg": 4, "cmw": 4, "clw": 4, "cgw": 2, "sd": 16, "cmd": 3, "pd": 12, "cml": 12, "ecm": 5, "dcy": 8, "sw": 4, "arm": 3, "drv": 1, "lb": 6, "lr": 3},
	}
	var pod_preset := {
		"dd": {"bm": 2, "bl": 2, "bg": 0, "cmw": 1, "clw": 1, "cgw": 0, "sd": 12, "cmd": 1, "pd": 3, "cml": 2, "ecm": 2, "dcy": 2, "sw": 2, "arm": 0, "drv": 1, "pr": 2, "pc": 16},
		"cl": {"bm": 3, "bl": 2, "bg": 1, "cmw": 1, "clw": 2, "cgw": 0, "sd": 14, "cmd": 2, "pd": 4, "cml": 4, "ecm": 2, "dcy": 4, "sw": 3, "arm": 1, "drv": 1, "pr": 2, "pc": 24},
		"ca": {"bm": 4, "bl": 3, "bg": 2, "cmw": 2, "clw": 2, "cgw": 0, "sd": 14, "cmd": 2, "pd": 6, "cml": 6, "ecm": 3, "dcy": 4, "sw": 3, "arm": 1, "drv": 1, "pr": 3, "pc": 36},
		"bc": {"bm": 9, "bl": 4, "bg": 4, "cmw": 3, "clw": 2, "cgw": 1, "sd": 16, "cmd": 3, "pd": 8, "cml": 8, "ecm": 4, "dcy": 6, "sw": 4, "arm": 2, "drv": 1, "pr": 4, "pc": 52},
		"bb": {"bm": 11, "bl": 6, "bg": 6, "cmw": 4, "clw": 2, "cgw": 2, "sd": 16, "cmd": 3, "pd": 10, "cml": 10, "ecm": 4, "dcy": 6, "sw": 4, "arm": 2, "drv": 1, "pr": 5, "pc": 64},
		"sd": {"bm": 12, "bl": 6, "bg": 8, "cmw": 4, "clw": 2, "cgw": 3, "sd": 18, "cmd": 4, "pd": 12, "cml": 12, "ecm": 5, "dcy": 8, "sw": 4, "arm": 3, "drv": 1, "pr": 8, "pc": 92},
	}
	var is_pod := (clean_arch == ARCH_POD_LAYER)
	var p: Dictionary = pod_preset.get(hf, pod_preset["ca"]) if is_pod else preset.get(hf, preset["ca"])
	var default_name := "Custom %s(P)" % str(fdef["label"]) if is_pod else "Custom %s" % str(fdef["label"])
	return {
		"id": "",
		"name": default_name,
		"faction": faction_id,
		"hull_frame": hf,
		"architecture": clean_arch,
		"broadside_missiles": int(p["bm"]),
		"broadside_lasers": int(p["bl"]),
		"broadside_grasers": int(p["bg"]),
		"chase_missiles": int(p["cmw"]),
		"chase_lasers": int(p["clw"]),
		"chase_grasers": int(p["cgw"]),
		"salvo_depth": int(p["sd"]),
		"cm_depth": int(p["cmd"]),
		"pd_clusters": int(p["pd"]),
		"cm_launchers": int(p["cml"]),
		"ecm_suite": int(p["ecm"]),
		"decoys": int(p["dcy"]),
		"sidewall_tier": int(p["sw"]),
		"core_armor": int(p["arm"]),
		"drive_tier": int(p["drv"]),
		"pod_roll_rate": int(p.get("pr", 0)) if is_pod else 0,
		"pod_capacity": int(p.get("pc", 0)) if is_pod else 0,
		"lac_bays": int(p.get("lb", 6)) if hf == "clac" else 0,
		"lac_launch_rate": int(p.get("lr", 3)) if hf == "clac" else 0,
	}


static func load_book_pilot_json(class_id: String) -> Dictionary:
	if _pilot_json_cache.has(class_id):
		return (_pilot_json_cache[class_id] as Dictionary).duplicate(true)
	var path := str(BOOK_CLASS_PILOT_PATHS.get(class_id, ""))
	if path == "" or not FileAccess.file_exists(path):
		_pilot_json_cache[class_id] = {}
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	var res: Dictionary = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	_pilot_json_cache[class_id] = res.duplicate(true)
	return res


static func clone_from_book_class(class_id: String, faction_id: String = "manticore") -> Dictionary:
	var hf := hull_frame_of(class_id)
	var d := make_default_design(hf, faction_id)
	var pj := load_book_pilot_json(class_id)
	if pj.is_empty():
		d["name"] = "%s Mk.II" % class_id.capitalize()
		return d
	d["name"] = "%s Mk.II" % str(pj.get("name", class_id.capitalize()))
	var mounts: Dictionary = pj.get("mounts", {})
	var port: Dictionary = mounts.get("port_broadside", {})
	var fwd: Dictionary = mounts.get("forward_hammerhead", {})
	var fdef: Dictionary = HULL_FRAMES[hf]
	if not port.is_empty():
		d["broadside_missiles"] = clampi(int(port.get("missile_launchers", d["broadside_missiles"])), 0, int(fdef["max_bm"]))
		d["broadside_lasers"] = clampi(int(port.get("lasers", d["broadside_lasers"])), 0, int(fdef["max_bl"]))
		d["broadside_grasers"] = clampi(int(port.get("grasers", d["broadside_grasers"])), 0, int(fdef["max_bg"]))
		d["pd_clusters"] = clampi((port.get("pd_track", []) as Array).size(), 1, int(fdef["max_pd"]))
		d["cm_launchers"] = clampi((port.get("cm_track", []) as Array).size(), 1, int(fdef["max_cml"]))
		d["decoys"] = clampi((port.get("decoys", []) as Array).size(), 0, int(fdef["max_decoys"]))
		var pmag: Dictionary = port.get("magazine", {})
		if pmag.has("dots"):
			d["salvo_depth"] = clampi(int(pmag["dots"]), 10, 30)
	if not fwd.is_empty():
		d["chase_missiles"] = clampi(int(fwd.get("missile_launchers", d["chase_missiles"])), 0, int(fdef["max_cm_w"]))
		d["chase_lasers"] = clampi(int(fwd.get("lasers", d["chase_lasers"])), 0, int(fdef["max_cl_w"]))
		d["chase_grasers"] = clampi(int(fwd.get("grasers", d["chase_grasers"])), 0, int(fdef["max_cg_w"]))
	var def_s: Dictionary = pj.get("defenses_ship", {})
	var ecm_tr: Array = def_s.get("ecm_track", [])
	if not ecm_tr.is_empty():
		d["ecm_suite"] = clampi(int(ecm_tr[0]), 1, int(fdef["max_ecm"]))
	var hl: Dictionary = pj.get("hit_location", {})
	if hl.has("core_armor"):
		d["core_armor"] = clampi(int(hl["core_armor"]), 0, int(fdef["max_armor"]))
	return sanitize_design(d)


static func sanitize_design(raw: Dictionary, emp: Dictionary = {}) -> Dictionary:
	var hf := str(raw.get("hull_frame", "ca"))
	if not HULL_FRAMES.has(hf):
		hf = "ca"
	var fdef: Dictionary = HULL_FRAMES[hf]
	var max_sw := int(fdef["max_sidewall"])
	if BuResType.field_level(emp, "defenses") < 2 and max_sw > 4:
		max_sw = 4
	var max_drv := 3 if BuResType.field_level(emp, "propulsion") >= 2 else 2
	var arch := str(raw.get("architecture", ARCH_CONVENTIONAL))
	if arch != ARCH_CONVENTIONAL and arch != ARCH_POD_LAYER:
		arch = ARCH_CONVENTIONAL
	if hf == "lac" or hf == "clac":
		arch = ARCH_CONVENTIONAL
	var is_pod := (arch == ARCH_POD_LAYER)
	var is_clac := (hf == "clac")
	var is_lac := (hf == "lac")
	var adv_lac := emp.is_empty() or BuResType.clac_unlocked(emp)
	var max_bm := maxi(0, int(int(fdef["max_bm"]) / 2)) if is_pod else int(fdef["max_bm"])
	var max_bg := 0 if (is_lac and not adv_lac) else int(fdef["max_bg"])
	var max_cgw := 0 if (is_lac and not adv_lac) else int(fdef["max_cg_w"])
	var max_pr := int(fdef.get("max_pod_roll", 2))
	var max_pc := int(fdef.get("max_pods", 24))
	var pod_roll := 0
	var pod_cap := 0
	if is_pod:
		var def_pr := maxi(1, roundi(float(max_pr) * 0.65))
		var def_pc := clampi(roundi(float(max_pc) * 0.65 / 4.0) * 4, 8, max_pc)
		var raw_pr := int(raw.get("pod_roll_rate", 0))
		var raw_pc := int(raw.get("pod_capacity", 0))
		pod_roll = clampi(raw_pr if raw_pr > 0 else def_pr, 1, max_pr)
		pod_cap = clampi(raw_pc if raw_pc > 0 else def_pc, 8, max_pc)
	var lac_bays := 0
	var lac_launch := 0
	if is_clac:
		var max_lb := int(fdef.get("max_lac_bays", 8))
		var max_lr := int(fdef.get("max_lac_launch", 4))
		var raw_lb := int(raw.get("lac_bays", 0))
		var raw_lr := int(raw.get("lac_launch_rate", 0))
		lac_bays = clampi(raw_lb if raw_lb > 0 else 6, 4, max_lb)
		lac_launch = clampi(raw_lr if raw_lr > 0 else 3, 2, max_lr)
	var clean_name := str(raw.get("name", "Custom %s" % str(fdef["label"]))).strip_edges()
	if clean_name == "":
		clean_name = "Custom %s" % str(fdef["label"])
	if clean_name.length() > 28:
		clean_name = clean_name.substr(0, 28)
	return {
		"id": str(raw.get("id", "")),
		"name": clean_name,
		"faction": str(raw.get("faction", "manticore")),
		"hull_frame": hf,
		"architecture": arch,
		"broadside_missiles": clampi(int(raw.get("broadside_missiles", 4)), 0, max_bm),
		"broadside_lasers": clampi(int(raw.get("broadside_lasers", 2)), 0, int(fdef["max_bl"])),
		"broadside_grasers": clampi(int(raw.get("broadside_grasers", 0)), 0, max_bg),
		"chase_missiles": clampi(int(raw.get("chase_missiles", 1)), 0, int(fdef["max_cm_w"])),
		"chase_lasers": clampi(int(raw.get("chase_lasers", 1)), 0, int(fdef["max_cl_w"])),
		"chase_grasers": clampi(int(raw.get("chase_grasers", 0)), 0, max_cgw),
		"salvo_depth": clampi(int(raw.get("salvo_depth", 18)), 10, 30),
		"cm_depth": clampi(int(raw.get("cm_depth", 2)), 1, 4),
		"pd_clusters": clampi(int(raw.get("pd_clusters", 3)), 1, int(fdef["max_pd"])),
		"cm_launchers": clampi(int(raw.get("cm_launchers", 3)), 1, int(fdef["max_cml"])),
		"ecm_suite": clampi(int(raw.get("ecm_suite", 2)), 1, int(fdef["max_ecm"])),
		"decoys": clampi(int(raw.get("decoys", 2)), 0, int(fdef["max_decoys"])),
		"sidewall_tier": clampi(int(raw.get("sidewall_tier", 2)), 1, max_sw),
		"core_armor": clampi(int(raw.get("core_armor", 1)), 0, int(fdef["max_armor"])),
		"drive_tier": clampi(int(raw.get("drive_tier", 1)), 1, max_drv),
		"pod_roll_rate": pod_roll,
		"pod_capacity": pod_cap,
		"lac_bays": lac_bays,
		"lac_launch_rate": lac_launch,
	}


static func evaluate_design(design: Dictionary, emp: Dictionary = {}) -> Dictionary:
	var def_t := 1 if BuResType.field_level(emp, "defenses") >= 2 else 0
	var prop_t := 1 if BuResType.field_level(emp, "propulsion") >= 2 else 0
	var eng_t := 1 if BuResType.field_level(emp, "energy") >= 2 else 0
	var msl_t := 1 if BuResType.field_level(emp, "missiles") >= 2 else 0
	var e2_bc := 1 if (emp.is_empty() or BuResType.era2_bc_unlocked(emp)) else 0
	var e2_bb := 1 if (emp.is_empty() or BuResType.era2_bb_unlocked(emp)) else 0
	var pod_t := 1 if (emp.is_empty() or BuResType.pod_layers_unlocked(emp)) else 0
	var clac_t := 1 if (emp.is_empty() or BuResType.clac_unlocked(emp)) else 0
	var ck := "%s|%s|%s|%s|%s|%d,%d,%d,%d,%d,%d|%d,%d,%d,%d,%d,%d,%d,%d,%d|%d,%d|%d,%d|%d%d%d%d%d%d%d%d" % [
		str(design.get("id", "")), str(design.get("name", "")), str(design.get("faction", "")),
		str(design.get("hull_frame", "")), str(design.get("architecture", "")),
		int(design.get("broadside_missiles", 4)), int(design.get("broadside_lasers", 2)), int(design.get("broadside_grasers", 0)),
		int(design.get("chase_missiles", 1)), int(design.get("chase_lasers", 1)), int(design.get("chase_grasers", 0)),
		int(design.get("salvo_depth", 18)), int(design.get("cm_depth", 2)),
		int(design.get("pd_clusters", 3)), int(design.get("cm_launchers", 3)),
		int(design.get("ecm_suite", 2)), int(design.get("decoys", 2)),
		int(design.get("sidewall_tier", 2)), int(design.get("core_armor", 1)), int(design.get("drive_tier", 1)),
		int(design.get("pod_roll_rate", 0)), int(design.get("pod_capacity", 0)),
		int(design.get("lac_bays", 0)), int(design.get("lac_launch_rate", 0)),
		def_t, prop_t, eng_t, msl_t, e2_bc, e2_bb, pod_t, clac_t,
	]
	if _eval_cache.has(ck):
		return (_eval_cache[ck] as Dictionary).duplicate(true)
	var d := sanitize_design(design, emp)
	var hf := str(d["hull_frame"])
	var fdef: Dictionary = HULL_FRAMES[hf]
	var is_pod := (str(d["architecture"]) == ARCH_POD_LAYER)
	var is_clac := (hf == "clac")
	var is_lac := (hf == "lac")
	var pod_roll := int(d["pod_roll_rate"]) if is_pod else 0
	var pod_cap := int(d["pod_capacity"]) if is_pod else 0
	var lac_bays := int(d["lac_bays"]) if is_clac else 0
	var lac_launch := int(d["lac_launch_rate"]) if is_clac else 0
	var bm := int(d["broadside_missiles"])
	var bl := int(d["broadside_lasers"])
	var bg := int(d["broadside_grasers"])
	var cmw := int(d["chase_missiles"])
	var clw := int(d["chase_lasers"])
	var cgw := int(d["chase_grasers"])
	var sdepth := int(d["salvo_depth"])
	var cmdepth := int(d["cm_depth"])
	var pdc := int(d["pd_clusters"])
	var cml := int(d["cm_launchers"])
	var ecm := int(d["ecm_suite"])
	var dcy := int(d["decoys"])
	var sw := int(d["sidewall_tier"])
	var arm := int(d["core_armor"])
	var drv := int(d["drive_tier"])

	# BuRes breakthroughs reduce component bulk / increase density for newly designed classes
	var graser_space_each := 7.2 if BuResType.field_level(emp, "energy") >= 2 else 8.0
	var mag_density := 1.15 if BuResType.field_level(emp, "missiles") >= 2 else 1.0

	var total_launchers := 2 * bm + 2 * cmw
	var space_weapons := float(bm) * 5.0 + float(bl) * 3.5 + float(bg) * graser_space_each
	space_weapons += float(cmw) * 3.5 + float(clw) * 2.5 + float(cgw) * (graser_space_each * 0.85)
	var space_mags := float(total_launchers) * (float(sdepth) / 14.0) / mag_density + float(cmdepth) * 7.0
	var space_def := float(pdc) * 3.5 + float(cml) * 3.5 + float(ecm) * 6.0 + float(dcy) * 1.5
	space_def += float(sw) * 10.0 + float(arm) * 16.0
	var space_drv := float(drv - 1) * (16.0 + float(int(fdef["scale"])) * 3.0)
	var space_pods := (float(pod_roll) * 11.0 + float(pod_cap) * 1.15) if is_pod else 0.0
	var space_bays := (float(lac_bays) * 24.0 + float(lac_launch) * 14.0) if is_clac else 0.0
	if is_lac:
		space_weapons *= 0.45
		space_mags *= 0.55
		space_def *= 0.55
		space_drv *= 0.45
	var space_used := roundi(space_weapons + space_mags + space_def + space_drv + space_pods + space_bays)
	var space_max := int(fdef["space_max"])
	var space_frac := float(space_used) / maxf(1.0, float(space_max))

	var mass_tons := roundi(float(fdef["base_tons"]) * (0.85 + 0.25 * clampf(space_frac, 0.3, 1.3)))
	var hull_boxes := int(fdef["base_hull"]) + arm * 14 + (sw - 1) * 6
	var pod_missiles := (pod_cap * 10) if is_pod else 0
	var total_missiles := roundi(float(total_launchers * sdepth) * mag_density) + pod_missiles
	var total_cms := roundi(float((2 * cml + 2 * maxi(1, int(cml / 2))) * (45 + cmdepth * 35)))
	var max_thrust := int(fdef["base_thrust"]) + (drv - 1)
	var sw_track: Array = SIDEWALL_TRACKS.get(sw, SIDEWALL_TRACKS[2])

	# Strategic costs & precious-warship build duration (Build 156)
	var cost_cr := roundi(float(fdef["base_cr"]) + float(space_used) * 1.35 + float(bg + cgw) * 17.0 + float(sw * 26 + arm * 42 + (drv - 1) * 56))
	var cost_spares := roundi(float(fdef["base_spares"]) + float(space_used) * 0.30 + float(arm * 15 + (drv - 1) * 19))
	var crew_req := roundi(float(fdef["base_crew"]) + float(total_launchers + 2 * (bl + bg + pdc + cml)) * 0.65)
	var build_days := float(fdef["base_days"]) + float(space_used) * 0.42 + float(arm * 24 + (drv - 1) * 26)
	if is_pod:
		cost_cr = roundi(float(cost_cr) * 1.12)
		cost_spares = roundi(float(cost_spares) * 1.12)
		build_days = build_days * 1.10
	elif is_lac:
		cost_cr = maxi(85, roundi(float(cost_cr) * 0.65))
		cost_spares = maxi(18, roundi(float(cost_spares) * 0.65))
		crew_req = clampi(roundi(float(crew_req) * 0.55), 12, 24)
		build_days = clampf(build_days * 0.75, 60.0, 160.0)
	var upkeep_cr := roundi(float(fdef["base_upkeep"]) + float(cost_cr) * 0.068)

	# Auto-resolve combat power rating calibrated to StrategicState.CLASS_POWER
	var combat_power := 8.0 + float(bm) * 2.1 + float(cmw) * 1.0 + float(bl) * 0.9 + float(bg) * 2.4 + float(cgw) * 1.4
	combat_power += float(pdc) * 0.9 + float(cml) * 0.8 + float(ecm) * 1.6 + float(sw) * 3.0 + float(arm) * 4.5
	combat_power *= (0.88 + 0.06 * float(int(fdef["scale"])))
	if is_pod:
		combat_power += float(pod_roll) * 14.0 + float(pod_cap) * 0.45
	elif is_clac:
		combat_power += float(lac_bays) * 18.0 + float(lac_launch) * 6.0
	elif is_lac:
		combat_power = clampf(combat_power * 0.55, 10.0, 32.0)

	var era_tier := 1
	var unlock_gate := ""
	if is_clac:
		era_tier = 3
		unlock_gate = "clac"
	elif is_pod:
		era_tier = 3
		unlock_gate = "pod"
	elif hf == "bb" or hf == "sd":
		era_tier = 2
		unlock_gate = "era2_bb"
	elif hf == "bc":
		era_tier = 2
		unlock_gate = "era2_bc"
	var gate_spec := {"era_tier": era_tier, "unlock_gate": unlock_gate, "pod_layer": is_pod, "clac_carrier": is_clac}
	var u_stat := BuResType.hull_unlock_status(emp, gate_spec)
	var tech_locked := (not bool(u_stat.get("unlocked", true))) and (not emp.is_empty()) and str(d.get("id", "")) == ""
	var has_weapons := (total_launchers + 2 * (bl + bg + clw + cgw) + pod_roll + lac_bays) > 0
	var valid := (not tech_locked) and (space_used <= space_max) and has_weapons
	var err_msg := ""
	if tech_locked:
		err_msg = str(u_stat.get("reason", "Requires additional BuRes research to design this hull."))
	elif space_used > space_max:
		err_msg = "Over internal space budget (%d / %d) — remove modules or pick a larger hull." % [space_used, space_max]
	elif not has_weapons:
		err_msg = "Warship must carry at least one offensive weapon mount."

	var role_lbl := (str(fdef["role"]) + "(P)") if is_pod else str(fdef["role"])
	var res := {
		"valid": valid,
		"error": err_msg,
		"design": d,
		"role": role_lbl,
		"frame_label": str(fdef["label"]),
		"era_tier": era_tier,
		"unlock_gate": unlock_gate,
		"requires_clac": is_clac,
		"space_used": space_used,
		"space_max": space_max,
		"tons": mass_tons,
		"hull_boxes": hull_boxes,
		"broadside_volley": bm,
		"total_launchers": total_launchers,
		"total_missiles": total_missiles,
		"total_cms": total_cms,
		"pod_layer": is_pod,
		"pod_roll_rate": pod_roll,
		"pod_capacity": pod_cap,
		"pod_missiles": pod_missiles,
		"clac_carrier": is_clac,
		"lac_bays_max": lac_bays,
		"lac_launch_rate": lac_launch,
		"is_lac_squadron": is_lac,
		"max_thrust": max_thrust,
		"sidewall_track": sw_track,
		"sidewall_start": int(sw_track[0]),
		"core_armor": arm,
		"scale": int(fdef["scale"]),
		"missile_size": int(fdef["missile_size"]),
		"combat_power": combat_power,
		"cost_cr": cost_cr,
		"cost_spares": cost_spares,
		"crew_req": crew_req,
		"build_days": build_days,
		"upkeep_cr": upkeep_cr,
		"min_yard_tier": int(fdef["min_yard_tier"]),
		"slip_weight": int(fdef["slip_weight"]),
	}
	if _eval_cache.size() >= 256:
		_eval_cache.clear()
	_eval_cache[ck] = res.duplicate(true)
	return res


# Procedurally generates an authentic, symmetrical 11-row x 19-column SITS hit-location table.
# Guarantees HitLocationGrid.is_valid() == true and supports_depth() == true!
static func generate_hit_location_rows(design: Dictionary) -> Array:
	var d := sanitize_design(design)
	var bm := int(d["broadside_missiles"])
	var bl := int(d["broadside_lasers"])
	var bg := int(d["broadside_grasers"])
	var cmw := int(d["chase_missiles"])
	var clw := int(d["chase_lasers"])
	var sdepth := int(d["salvo_depth"])
	var pdc := int(d["pd_clusters"])
	var cml := int(d["cm_launchers"])
	var ecm := int(d["ecm_suite"])
	var dcy := int(d["decoys"])
	var sw := int(d["sidewall_tier"])
	var drv := int(d["drive_tier"])

	# Row 0 / 10 (9 cells): Outer broadside weapons belt (fcon + M/L/G/PD)
	var r0: Array = ["fcon"]
	var m_cells := clampi(roundi(float(bm) / 4.0), 1 if bm > 0 else 0, 4)
	var g_cells := clampi(roundi(float(bg) / 3.0), 1 if bg > 0 else 0, 2)
	var l_cells := clampi(roundi(float(bl) / 3.0), 1 if bl > 0 else 0, 2)
	for _i in range(l_cells):
		if r0.size() < 8:
			r0.append("L")
	for _i in range(m_cells):
		if r0.size() < 8:
			r0.append("M")
	for _i in range(g_cells):
		if r0.size() < 8:
			r0.append("G")
	while r0.size() < 8:
		r0.append("PD" if r0.size() % 2 == 1 else "hull")
	r0.append("fcon")

	# Row 1 / 9 (13 cells): Sub-outer defense ring (hull, dcy, fcon, CM/PD alternating)
	var r1: Array = ["hull", "dcy" if dcy > 0 else "hull", "fcon"]
	var cm_slots := clampi(roundi(float(cml) / 2.0), 1, 4)
	var pd_slots := clampi(roundi(float(pdc) / 2.0), 1, 3)
	for idx in range(7):
		if idx % 2 == 0 and cm_slots > 0:
			r1.append("CM")
			cm_slots -= 1
		elif pd_slots > 0:
			r1.append("PD")
			pd_slots -= 1
		else:
			r1.append("hull")
	r1.append("fcon")
	r1.append("dcy" if dcy >= 2 else "hull")
	r1.append("hull")

	# Row 2 / 8 (19 cells): Mid-hull belt — magazines (scales with salvo_depth!), ECM, sidewalls, impellers
	var r2: Array = ["CM", "mag", "fwd", "fwd", "hull", "ECM" if ecm >= 1 else "hull"]
	var extra_mags := clampi(roundi(float(sdepth - 10) / 5.0), 1, 5)
	var sw_cells := clampi(sw - 1, 1, 2)
	var mid7: Array = []
	for _m in range(extra_mags):
		if mid7.size() < 7:
			mid7.append("mag")
	for _s in range(sw_cells):
		if mid7.size() < 7:
			mid7.append("sdwl")
	while mid7.size() < 7:
		mid7.append("hull")
	r2.append_array(mid7)
	r2.append("ECM" if ecm >= 2 else "hull")
	r2.append("hull")
	r2.append("aft")
	r2.append("aft")
	r2.append("mag")
	r2.append("CM")

	# Row 3 / 7 (19 cells): Outer armor/hull cushion + extra impeller node for high drive_tier
	var r3: Array = ["PD", "hull", "hull", "fwd" if drv >= 2 else "hull", "fwd"]
	for _h in range(9):
		r3.append("hull")
	r3.append("aft")
	r3.append("aft" if drv >= 2 else "hull")
	r3.append("hull")
	r3.append("hull")
	r3.append("L" if clw > 0 else "PD")

	# Row 4 / 6 (19 cells): Upper/lower core flanking spine (piv, rol, SI, brg, hull)
	var r4: Array = [
		"PD", "mag" if sdepth >= 22 else "hull", "piv", "rol", "SI", "hull", "brg",
		"hull", "SI", "hull", "SI", "hull", "brg", "hull", "SI", "rol", "piv",
		"mag" if sdepth >= 24 else "hull", "PD",
	]

	# Row 5 (19 cells): Central spine (chase weapons on ends, heavy impellers, CIC, flg, hyp, SI)
	var chase_code := "M" if cmw > 0 else ("L" if clw > 0 else "hull")
	var r5: Array = [
		chase_code, "hull", "2fwd" if drv >= 2 else "fwd", "SI", "com", "lif", "SI",
		"CIC", "flg", "hyp", "flg", "CIC", "SI", "lif", "com", "SI",
		"2aft" if drv >= 2 else "aft", "hull", chase_code,
	]

	# Pod-Layer Architecture: replace spine-flanking hull/mag slots symmetrically with "pod" bay cells
	if str(d["architecture"]) == ARCH_POD_LAYER:
		var pod_pairs_needed := maxi(2, int(d["pod_roll_rate"]))
		var placed_pairs := 0
		for ci in [9, 8, 10, 7, 11, 6, 12, 5, 13]:
			if placed_pairs >= pod_pairs_needed:
				break
			if str(r3[ci]) == "hull" or str(r3[ci]) == "mag":
				r3[ci] = "pod"
				placed_pairs += 1
		for ci2 in [9, 8, 10, 7, 11, 6, 12, 4, 14]:
			if placed_pairs >= pod_pairs_needed:
				break
			if str(r2[ci2]) == "hull" or str(r2[ci2]) == "mag":
				r2[ci2] = "pod"
				placed_pairs += 1
		for ci3 in [9, 7, 11, 5, 13]:
			if placed_pairs >= pod_pairs_needed:
				break
			if str(r4[ci3]) == "hull":
				r4[ci3] = "pod"
				placed_pairs += 1
	elif str(d["hull_frame"]) == "clac":
		var bay_pairs_needed := maxi(4, int(d.get("lac_bays", 6)))
		var placed_bays := 0
		for bi in [9, 8, 10, 7, 11, 6, 12]:
			if placed_bays >= bay_pairs_needed:
				break
			if str(r3[bi]) == "hull" or str(r3[bi]) == "mag":
				r3[bi] = "bay"
				placed_bays += 1
		for bi2 in [9, 7, 11, 5, 13]:
			if placed_bays >= bay_pairs_needed:
				break
			if str(r2[bi2]) == "hull" or str(r2[bi2]) == "mag":
				r2[bi2] = "bay"
				placed_bays += 1
		for bi3 in [9, 5, 13]:
			if placed_bays >= bay_pairs_needed:
				break
			if str(r4[bi3]) == "hull":
				r4[bi3] = "bay"
				placed_bays += 1

	var row_arrays: Array = [r0, r1, r2, r3, r4, r5, r4.duplicate(), r3.duplicate(), r2.duplicate(), r1.duplicate(), r0.duplicate()]
	var out: Array = []
	for i in range(ROW_BANDS.size()):
		out.append({
			"roll": str((ROW_BANDS[i] as Dictionary)["roll"]),
			"cells": row_arrays[i],
		})
	return out


static func _desc_track(start_val: int, count: int) -> Array:
	var out: Array = []
	var cur := maxi(1, start_val)
	for i in range(maxi(1, count)):
		var v := maxi(1, roundi(float(cur) * (1.0 - float(i) / float(maxi(1, count)))))
		out.append(v)
	return out


static func _range_bands_for_missile_size(msize: int) -> Array:
	var scale_ext := 0 if msize <= 4 else (3 if msize <= 6 else (6 if msize <= 7 else 9))
	var b6_max := 20 + int(scale_ext / 2)
	var b7_min := 21 + int(scale_ext / 2)
	var b7_max := 26 + scale_ext
	var b8_min := 27 + scale_ext
	var b8_max := 32 + scale_ext
	return [
		{"band": 1, "range": "0-1", "min": 0, "max": 1, "base_mql": 6, "salvos": ["early", "middle", "late"]},
		{"band": 2, "range": "2-4", "min": 2, "max": 4, "base_mql": 4, "salvos": ["early", "middle", "late"]},
		{"band": 3, "range": "5-6", "min": 5, "max": 6, "base_mql": 5, "salvos": ["early", "middle", "late"]},
		{"band": 4, "range": "7-10", "min": 7, "max": 10, "base_mql": 6, "salvos": ["middle", "late"]},
		{"band": 5, "range": "11-15", "min": 11, "max": 15, "base_mql": 7, "salvos": ["middle", "late"]},
		{"band": 6, "range": "16-%d" % b6_max, "min": 16, "max": b6_max, "base_mql": 8, "salvos": ["middle", "late"]},
		{"band": 7, "range": "%d-%d" % [b7_min, b7_max], "min": b7_min, "max": b7_max, "base_mql": 9, "salvos": ["late"]},
		{"band": 8, "range": "%d-%d" % [b8_min, b8_max], "min": b8_min, "max": b8_max, "base_mql": 10, "salvos": ["late"]},
	]


# Compiles a saved custom ship design into a complete, battle-ready SITS pilot JSON dictionary!
static func build_tactical_data(design: Dictionary, emp: Dictionary = {}) -> Dictionary:
	var ev := evaluate_design(design, emp)
	var d: Dictionary = ev["design"]
	var hf := str(d["hull_frame"])
	var fdef: Dictionary = HULL_FRAMES[hf]
	var bm := int(d["broadside_missiles"])
	var bl := int(d["broadside_lasers"])
	var bg := int(d["broadside_grasers"])
	var cmw := int(d["chase_missiles"])
	var clw := int(d["chase_lasers"])
	var cgw := int(d["chase_grasers"])
	var sdepth := int(d["salvo_depth"])
	var pdc := int(d["pd_clusters"])
	var cml := int(d["cm_launchers"])
	var ecm := int(d["ecm_suite"])
	var dcy := int(d["decoys"])
	var msize := int(ev["missile_size"])
	var max_th := int(ev["max_thrust"])

	var broad_pd := _desc_track(maxi(1, roundi(float(pdc) * 0.5)), pdc)
	var broad_cm := _desc_track(maxi(1, roundi(float(cml) * 0.6)), cml)
	var chase_pd := _desc_track(maxi(1, roundi(float(pdc) * 0.35)), maxi(1, int(pdc / 2)))
	var chase_cm := _desc_track(maxi(1, roundi(float(cml) * 0.4)), maxi(1, int(cml / 2)))
	var dcy_arr: Array = []
	for _k in range(dcy):
		dcy_arr.append(3 if int(fdef["scale"]) >= 5 else 2)

	var make_mount := func(m_cnt: int, l_cnt: int, g_cnt: int, pd_t: Array, cm_t: Array, decoys_a: Array) -> Dictionary:
		var m_boxes: Array = []
		for bi in range(m_cnt, 0, -1):
			m_boxes.append(bi)
		var l_boxes: Array = []
		for li in range(l_cnt, 0, -1):
			l_boxes.append(li)
		var g_boxes: Array = []
		for gi in range(g_cnt, 0, -1):
			g_boxes.append(gi)
		var md := {
			"missile_launchers": m_cnt,
			"lasers": l_cnt,
			"grasers": g_cnt,
			"fire_control_track": [0, 0, 1, 2, 3],
			"magazine": {"missile_size": msize, "dots": sdepth, "missile_boxes": m_boxes},
			"cm_track": cm_t.duplicate(),
			"pd_track": pd_t.duplicate(),
		}
		if l_cnt > 0:
			md["laser_damage"] = str(fdef["laser_dmg"])
			md["laser_boxes"] = l_boxes
		if g_cnt > 0:
			md["graser_damage"] = str(fdef["graser_dmg"])
			md["graser_boxes"] = g_boxes
		if not decoys_a.is_empty():
			md["decoys"] = decoys_a.duplicate()
		return md

	var ecm_track: Array = []
	for ei in range(ecm, -1, -1):
		ecm_track.append(ei)

	var thrust_track: Array = []
	for ti in range(12):
		thrust_track.append(maxi(1, max_th - int(ti / 4)))

	var sw_track: Array = (ev["sidewall_track"] as Array).duplicate()
	var end_arm := 1 if int(d["core_armor"]) <= 1 else 0

	return {
		"class_id": str(d["id"]) if str(d["id"]) != "" else "custom_preview",
		"name": str(d["name"]),
		"navy": str(d["faction"]).to_upper(),
		"type": str(ev["role"]),
		"pod_layer": bool(ev["pod_layer"]),
		"pod_roll_rate": int(ev["pod_roll_rate"]),
		"pods_max": int(ev["pod_capacity"]),
		"missiles_per_pod": 10,
		"clac_carrier": bool(ev["clac_carrier"]),
		"lac_bays_max": int(ev["lac_bays_max"]),
		"lac_launch_rate": int(ev["lac_launch_rate"]),
		"is_lac_squadron": bool(ev["is_lac_squadron"]),
		"craft_max": 6 if bool(ev["is_lac_squadron"]) else 1,
		"control_links": 160 if bool(ev["clac_carrier"]) else (12 if bool(ev["is_lac_squadron"]) else 0),
		"mass_tons": int(ev["tons"]),
		"point_value": roundi(float(ev["combat_power"]) * 2.2),
		"hull_boxes": int(ev["hull_boxes"]),
		"crew": {"total": int(ev["crew_req"]) * 5, "officers": maxi(10, int(ev["crew_req"]) / 3), "enlisted": int(ev["crew_req"]) * 3, "marines": int(ev["crew_req"])},
		"range_bands": _range_bands_for_missile_size(msize),
		"mounts": {
			"forward_hammerhead": make_mount.call(cmw, clw, cgw, chase_pd, chase_cm, []),
			"aft_hammerhead": make_mount.call(cmw, clw, cgw, chase_pd, chase_cm, []),
			"port_broadside": make_mount.call(bm, bl, bg, broad_pd, broad_cm, dcy_arr),
			"starboard_broadside": make_mount.call(bm, bl, bg, broad_pd, broad_cm, dcy_arr),
		},
		"defenses_ship": {"ecm_track": ecm_track},
		"command": {"bridge": [0, -1, -2], "flag_bridge": [3, 2, 1]},
		"movement": {
			"pivot": {"track": [5, 4, 3, 2], "second_row": [2, 3, 4, 6]},
			"roll": {"track": [5, 4, 3, 2]},
			"forward_impeller": {"boxes": 4 + int(d["drive_tier"]), "W_marker": true},
			"aft_impeller": {"boxes": 4 + int(d["drive_tier"]), "W_marker": true},
			"max_thrust_track": thrust_track,
		},
		"internals": {
			"structural_integrity": [0, "C", "C", 4, 5, 6, 7, 8, 9, 10],
			"hyper_generator": 1,
			"life_support": 1,
			"communications": 1,
			"bridge": [0, -1, -2],
		},
		"hit_location": {
			"scale": int(ev["scale"]),
			"core_armor": int(d["core_armor"]),
			"sidewall": sw_track,
			"bow_armor": end_arm,
			"stern_armor": end_arm,
			"rows": generate_hit_location_rows(d),
		},
		"magazines_total": {
			"anti_ship_missiles": int(ev["total_missiles"]),
			"countermissiles": int(ev["total_cms"]),
			"recon_drones": 6,
			"ew_drones": 4,
		},
	}


# Refit compatibility check:
# 1. Must share the exact same hull_frame (e.g. CA -> CA; cannot refit a DD into a BC).
# 2. Must share the exact same hull architecture: conventional hulls CANNOT be refitted into pod-layers!
static func can_refit_ship(ship: Dictionary, target_design: Dictionary, custom_designs: Dictionary = {}, emp: Dictionary = {}) -> Dictionary:
	var cur_cid := str(ship.get("class_id", ""))
	var tgt_id := str(target_design.get("id", ""))
	if tgt_id == "" or cur_cid == tgt_id:
		return {"ok": false, "msg": "Ship is already configured to this design."}
	if bool(ship.get("refitting", false)):
		return {"ok": false, "msg": "Ship is already undergoing drydock refit."}
	var cur_frame := hull_frame_of(cur_cid, custom_designs)
	var tgt_frame := str(target_design.get("hull_frame", ""))
	if cur_frame != tgt_frame:
		return {"ok": false, "msg": "Hull frame mismatch: a %s cannot be refitted into a %s." % [cur_frame.to_upper(), tgt_frame.to_upper()]}
	var cur_arch := architecture_of(cur_cid, custom_designs)
	var tgt_arch := str(target_design.get("architecture", ARCH_CONVENTIONAL))
	if cur_arch != tgt_arch:
		return {"ok": false, "msg": "Architectural incompatibility: %s hulls cannot be refitted into %s warships — lay down a new keel instead." % [cur_arch, tgt_arch]}
	var ev := evaluate_design(target_design, emp)
	if not bool(ev["valid"]):
		return {"ok": false, "msg": str(ev["error"])}
	return {
		"ok": true,
		"cost_cr": maxi(35, roundi(float(ev["cost_cr"]) * REFIT_COST_FRAC)),
		"cost_spares": maxi(12, roundi(float(ev["cost_spares"]) * REFIT_COST_FRAC)),
		"refit_days": maxf(30.0, float(ev["build_days"]) * REFIT_DAYS_FRAC),
		"msg": "Compatible %s refit." % tgt_frame.to_upper(),
	}


# Unified read-only summary for the Ship Status Dossier (works for both historical & custom ships!)
static func ship_technical_profile(class_id: String, custom_designs: Dictionary = {}, emp: Dictionary = {}) -> Dictionary:
	if custom_designs.has(class_id):
		var cd: Dictionary = custom_designs[class_id]
		var ev := evaluate_design(cd, emp)
		var td := build_tactical_data(cd, emp)
		var d: Dictionary = ev["design"]
		return {
			"custom": true,
			"name": str(d["name"]),
			"role": str(ev["role"]),
			"hull_frame": str(d["hull_frame"]),
			"architecture": str(d["architecture"]),
			"pod_layer": bool(ev["pod_layer"]),
			"pod_roll_rate": int(ev["pod_roll_rate"]),
			"pods_max": int(ev["pod_capacity"]),
			"clac_carrier": bool(ev["clac_carrier"]),
			"lac_bays_max": int(ev["lac_bays_max"]),
			"lac_launch_rate": int(ev["lac_launch_rate"]),
			"is_lac_squadron": bool(ev["is_lac_squadron"]),
			"tons": int(ev["tons"]),
			"hull_boxes": int(ev["hull_boxes"]),
			"broadside": "%dM · %dL · %dG" % [int(d["broadside_missiles"]), int(d["broadside_lasers"]), int(d["broadside_grasers"])],
			"chase": "%dM · %dL · %dG" % [int(d["chase_missiles"]), int(d["chase_lasers"]), int(d["chase_grasers"])],
			"missiles_max": int(ev["total_missiles"]),
			"cms_max": int(ev["total_cms"]),
			"pd_count": int(d["pd_clusters"]),
			"cm_count": int(d["cm_launchers"]),
			"ecm": int(d["ecm_suite"]),
			"sidewall_start": int(ev["sidewall_start"]),
			"core_armor": int(d["core_armor"]),
			"max_thrust": int(ev["max_thrust"]),
			"rows": (td["hit_location"] as Dictionary)["rows"],
		}
	var pj := load_book_pilot_json(class_id)
	var hf := hull_frame_of(class_id)
	var fdef: Dictionary = HULL_FRAMES.get(hf, HULL_FRAMES["cl"])
	var mounts: Dictionary = pj.get("mounts", {})
	var port: Dictionary = mounts.get("port_broadside", {})
	var fwd: Dictionary = mounts.get("forward_hammerhead", {})
	var tots: Dictionary = pj.get("magazines_total", {})
	var m_max := int(tots.get("anti_ship_missiles", 0))
	if m_max <= 0:
		for mn in mounts.keys():
			var md: Dictionary = mounts[mn]
			var ml := int(md.get("missile_launchers", md.get("missile_box_launchers", 0)))
			var dots := int((md.get("magazine", {}) as Dictionary).get("dots", 16))
			m_max += ml * dots
	var c_max := int(tots.get("countermissiles", 240))
	var ecm_tr: Array = (pj.get("defenses_ship", {}) as Dictionary).get("ecm_track", [2])
	var th_tr: Array = (pj.get("movement", {}) as Dictionary).get("max_thrust_track", [int(fdef["base_thrust"])])
	var hl: Dictionary = pj.get("hit_location", {})
	var rows_out: Array = []
	if hl.has("rows"):
		rows_out = hl["rows"]
	else:
		# Generate a clean approximate visual layout from the book stats when viewing on the Star Map
		rows_out = generate_hit_location_rows(clone_from_book_class(class_id))
	var is_book_pod := bool(pj.get("pod_layer", false)) or class_id.ends_with("_sdp") or class_id.ends_with("_ddp") or class_id.ends_with("_bcp")
	var book_pod_roll := int(pj.get("pod_roll_rate", 0))
	var book_pods_max := int(pj.get("pods_max", 0))
	var is_book_clac := bool(pj.get("clac_carrier", false)) or hf == "clac"
	var book_lac_bays := int(pj.get("lac_bays_max", 6 if is_book_clac else 0))
	var book_lac_launch := int(pj.get("lac_launch_rate", 3 if is_book_clac else 0))
	var is_book_lac := bool(pj.get("is_lac_squadron", false)) or hf == "lac"
	return {
		"custom": false,
		"name": str(pj.get("name", class_id.capitalize())),
		"role": str(pj.get("type", str(fdef["role"]))),
		"hull_frame": hf,
		"architecture": ARCH_POD_LAYER if is_book_pod else ARCH_CONVENTIONAL,
		"pod_layer": is_book_pod,
		"pod_roll_rate": book_pod_roll,
		"pods_max": book_pods_max,
		"clac_carrier": is_book_clac,
		"lac_bays_max": book_lac_bays,
		"lac_launch_rate": book_lac_launch,
		"is_lac_squadron": is_book_lac,
		"tons": int(fdef["base_tons"]),
		"hull_boxes": int(pj.get("hull_boxes", int(fdef["base_hull"]))),
		"broadside": "%dM · %dL · %dG" % [int(port.get("missile_launchers", port.get("missile_box_launchers", 0))), int(port.get("lasers", 0)), int(port.get("grasers", 0))],
		"chase": "%dM · %dL · %dG" % [int(fwd.get("missile_launchers", fwd.get("missile_box_launchers", 0))), int(fwd.get("lasers", 0)), int(fwd.get("grasers", 0))],
		"missiles_max": m_max,
		"cms_max": c_max,
		"pd_count": (port.get("pd_track", []) as Array).size(),
		"cm_count": (port.get("cm_track", []) as Array).size(),
		"ecm": int(ecm_tr[0]) if not ecm_tr.is_empty() else 1,
		"sidewall_start": -4 if int(fdef["scale"]) >= 5 else -3,
		"core_armor": int(hl.get("core_armor", 1)),
		"max_thrust": int(th_tr[0]) if not th_tr.is_empty() else 3,
		"rows": rows_out,
	}
