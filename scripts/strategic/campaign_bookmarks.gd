# Build 281 (Phase C6): Historical 4X Campaign Start Bookmarks
# Optional New Campaign era presets: 1900 PD, 1905 PD (default), 1919 PD, and 1921 PD.
class_name CampaignBookmarks
extends RefCounted

const DEFAULT_BOOKMARK := "1905_haven_war"

const BOOKMARK_ORDER := [
	"1900_basilisk",
	"1905_haven_war",
	"1919_thunderbolt",
	"1921_solarian_crisis",
]

const BOOKMARK_DEFS := {
	"1900_basilisk": {
		"id": "1900_basilisk",
		"year": 1900,
		"short": "1900 · Basilisk",
		"title": "1900 PD — The Basilisk Crisis",
		"desc": "Pre-war cold peace & border friction around Basilisk Station. Era I tech (Lv 0), leaner starting treasuries (0.88x), Grayson unaligned, and a slow-burn buildup before the First Havenite War.",
		"treasury_mult": 0.88,
		"treasury_flat": 0.0,
		"budget_mult": 0.94,
		"manticore_haven_war": false,
		"manticore_haven_rel": -20.0,
		"grayson_ally_manticore": false,
		"grayson_manticore_inf": 20.0,
		"capital_fort_tier": 0,
		"bures_levels": {},
		"bonus_ships": {},
	},
	"1905_haven_war": {
		"id": "1905_haven_war",
		"year": 1905,
		"short": "1905 · 1st War",
		"title": "1905 PD — First Havenite War (Default)",
		"desc": "Classic outbreak of the First Havenite War. Standard Era I fleets, balanced treasuries, and full tech progression from Beta-Node Impeller Rings to Podnoughts & Apollo.",
		"treasury_mult": 1.0,
		"treasury_flat": 0.0,
		"budget_mult": 1.0,
		"manticore_haven_war": false,
		"manticore_haven_rel": 0.0,
		"grayson_ally_manticore": false,
		"grayson_manticore_inf": -1.0,
		"capital_fort_tier": 0,
		"bures_levels": {},
		"bonus_ships": {},
	},
	"1919_thunderbolt": {
		"id": "1919_thunderbolt",
		"year": 1919,
		"short": "1919 · Thunderbolt",
		"title": "1919 PD — Operation Thunderbolt",
		"desc": "Second Havenite War erupts! Manticore & Haven start AT WAR, Grayson is Allied to Manticore, empires begin with Mid-War Era II/III BuRes tech (Grayson Compensators, Podnought SD(P)s, FTL Pulse Nets), +250 Cr war chest, and flagship reinforcements.",
		"treasury_mult": 1.0,
		"treasury_flat": 250.0,
		"budget_mult": 1.22,
		"manticore_haven_war": true,
		"manticore_haven_rel": -85.0,
		"grayson_ally_manticore": true,
		"grayson_manticore_inf": 100.0,
		"capital_fort_tier": 1,
		"bures_levels": {
			"manticore": {"propulsion": 2, "missiles": 3, "energy": 2, "defenses": 2, "sensors": 2, "logistics": 2},
			"haven": {"propulsion": 2, "missiles": 2, "energy": 2, "defenses": 2, "sensors": 1, "logistics": 2},
			"andermani": {"propulsion": 2, "missiles": 2, "energy": 2, "defenses": 2, "sensors": 2, "logistics": 2},
			"silesia": {"propulsion": 1, "missiles": 1, "energy": 1, "defenses": 1, "sensors": 1, "logistics": 1},
		},
		"bonus_ships": {
			"manticore": ["medusa_sdp", "star_knight"],
			"haven": ["astra", "mars_b"],
			"andermani": ["mendelssohn", "emden"],
			"silesia": ["silesia", "telmach"],
		},
	},
	"1921_solarian_crisis": {
		"id": "1921_solarian_crisis",
		"year": 1921,
		"short": "1921 · Solarian",
		"title": "1921 PD — The Solarian Crisis",
		"desc": "Peak late-war super-tech showdown! Manticore & Haven locked in total war, Grayson Allied to Manticore, Era III/IV BuRes unlocked (Apollo/Keyhole FTL FC, Ghost Rider Drones, SD(P)s, CLACs & Strike LACs), T2 capital forts, +450 Cr war chest, and late-war capital divisions.",
		"treasury_mult": 1.0,
		"treasury_flat": 450.0,
		"budget_mult": 1.32,
		"manticore_haven_war": true,
		"manticore_haven_rel": -95.0,
		"grayson_ally_manticore": true,
		"grayson_manticore_inf": 100.0,
		"capital_fort_tier": 2,
		"bures_levels": {
			"manticore": {"propulsion": 3, "missiles": 4, "energy": 3, "defenses": 3, "sensors": 4, "logistics": 3},
			"haven": {"propulsion": 3, "missiles": 3, "energy": 3, "defenses": 3, "sensors": 3, "logistics": 3},
			"andermani": {"propulsion": 3, "missiles": 3, "energy": 3, "defenses": 3, "sensors": 3, "logistics": 3},
			"silesia": {"propulsion": 2, "missiles": 2, "energy": 2, "defenses": 2, "sensors": 2, "logistics": 2},
		},
		"bonus_ships": {
			"manticore": ["medusa_sdp", "minotaur_clac", "roland_ddp"],
			"haven": ["astra", "astra", "mars_b"],
			"andermani": ["mendelssohn", "mendelssohn", "emden"],
			"silesia": ["silesia", "roland_ddp", "telmach"],
		},
	},
}


static func sanitize_id(raw_id: String) -> String:
	var clean := raw_id.strip_edges().to_lower()
	return clean if BOOKMARK_DEFS.has(clean) else DEFAULT_BOOKMARK


static func bookmark_def(bookmark_id: String) -> Dictionary:
	return BOOKMARK_DEFS[sanitize_id(bookmark_id)] as Dictionary


static func start_year_for(bookmark_id: String) -> int:
	return int(bookmark_def(bookmark_id).get("year", 1905))


# Add era-appropriate capital reinforcements to each empire's Home Fleet before BuPers staffing.
static func apply_pre_slice2(state, bookmark_id: String) -> void:
	var bdef: Dictionary = bookmark_def(bookmark_id)
	var bonus_map: Dictionary = bdef.get("bonus_ships", {}) as Dictionary
	if bonus_map.is_empty():
		return
	for fid_raw in bonus_map.keys():
		var fid := str(fid_raw)
		var cids: Array = bonus_map[fid] as Array
		if cids.is_empty():
			continue
		var target_flt: Dictionary = {}
		for flt_id in state.fleets.keys():
			var flt: Dictionary = state.fleets[flt_id]
			if str(flt.get("faction", "")) == fid:
				target_flt = flt
				if str(flt.get("role", "")) == "guard":
					break
		if target_flt.is_empty():
			continue
		var ships_arr: Array = target_flt.get("ships", []) as Array
		for cid_raw in cids:
			var rec: Dictionary = state._make_ship_record(fid, str(cid_raw))
			ships_arr.append(rec)
		target_flt["ships"] = ships_arr


# Apply era BuRes tech, diplomacy, Grayson alliance, treasuries, and capital orbital forts.
static func apply_post_slice2(state, bookmark_id: String) -> void:
	var clean_id := sanitize_id(bookmark_id)
	var bdef: Dictionary = bookmark_def(clean_id)
	if clean_id == DEFAULT_BOOKMARK:
		return

	# 1. Treasury & wartime mobilization annual budget adjustments
	var t_mult := float(bdef.get("treasury_mult", 1.0))
	var t_flat := float(bdef.get("treasury_flat", 0.0))
	var b_mult := float(bdef.get("budget_mult", 1.0))
	for fid_raw in state.PLAYABLE_FACTIONS:
		var fid := str(fid_raw)
		if not state.empires.has(fid):
			continue
		var emp: Dictionary = state.empires[fid]
		emp["treasury"] = maxf(100.0, float(emp.get("treasury", 500.0)) * t_mult + t_flat)
		if absf(b_mult - 1.0) > 0.001:
			emp["annual_budget"] = roundf(maxf(400.0, float(emp.get("annual_budget", 1000.0)) * b_mult))

	# 2. Starting BuRes breakthrough levels
	var bures_map: Dictionary = bdef.get("bures_levels", {}) as Dictionary
	for fid_raw in bures_map.keys():
		var fid := str(fid_raw)
		if not state.empires.has(fid):
			continue
		var emp: Dictionary = state.empires[fid]
		var br: Dictionary = emp.get("bures", {}) as Dictionary
		var levels: Dictionary = br.get("levels", {}) as Dictionary
		var target_lvs: Dictionary = bures_map[fid] as Dictionary
		for field_k in target_lvs.keys():
			levels[str(field_k)] = clampi(int(target_lvs[field_k]), 0, 5)
		br["levels"] = levels

	# 3. Diplomacy & starting war / tension
	var mh_key: String = str(state.diplo_key("manticore", "haven"))
	if bool(bdef.get("manticore_haven_war", false)):
		state.diplomacy[mh_key] = "war"
		state.treaties[mh_key] = "war"
	var mh_rel := float(bdef.get("manticore_haven_rel", 0.0))
	if absf(mh_rel) > 0.1:
		state.relations[mh_key] = roundi(clampf(mh_rel, -100.0, 100.0))

	# 4. Grayson alignment
	if typeof(state.minor_polities) == TYPE_DICTIONARY and state.minor_polities.has("grayson"):
		var gr: Dictionary = state.minor_polities["grayson"] as Dictionary
		var inf_d: Dictionary = gr.get("influence", {}) as Dictionary
		var gr_inf := float(bdef.get("grayson_manticore_inf", -1.0))
		if gr_inf >= 0.0:
			inf_d["manticore"] = clampf(gr_inf, 0.0, 100.0)
			gr["influence"] = inf_d
		if bool(bdef.get("grayson_ally_manticore", false)):
			gr["patron_faction"] = "manticore"

	# 5. Capital Orbital Fort tier upgrades for late-war bookmarks
	var fort_t: int = clampi(int(bdef.get("capital_fort_tier", 0)), 0, 3)
	if fort_t > 0:
		for fid_raw in state.PLAYABLE_FACTIONS:
			var fid: String = str(fid_raw)
			if not state.empires.has(fid):
				continue
			var emp_c: Dictionary = state.empires[fid]
			var cap_sid: String = str(emp_c.get("capital", ""))
			if cap_sid != "" and state.systems.has(cap_sid):
				var s_d: Dictionary = state.systems[cap_sid]
				s_d["fort_tier"] = maxi(int(state.get_system_fort_tier(s_d)), fort_t)
				s_d["station"] = true
