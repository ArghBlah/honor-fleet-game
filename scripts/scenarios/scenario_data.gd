# Build 101: Set-piece scenario data, JSON save/load (user://scenarios/), 10 built-in scenarios,
# rotated elliptical/circular terrain geometry, density modifiers, reinforcements, per-ship overrides,
# and pure multi-zone deployment helpers. No scene dependencies so it tests headlessly.
class_name ScenarioData
extends RefCounted

const ShowcaseDirectorType = preload("res://scripts/scenarios/showcase_director.gd")

const USER_DIR := "user://scenarios"
const TERRAIN_MAX_RADIUS := 250.0
const TERRAIN_MIN_RADIUS := 8.0

const OBJECTIVE_KINDS := [
	["defeat_enemies", "Defeat Enemy Fleet"],
	["escort_vip", "Escort VIP to Station"],
	["hold_zone", "Hold Jump Point for X Turns"],
	["rescue_extract", "Rescue Crippled Crew & Extract"],
	["duel_commander", "Duel Named Enemy Commander"],
	["investigate_neutral", "Investigate Suspicious Neutral Ship"],
	["capture_ship", "Capture Enemy Flagship Intact"],
]

const TRADER_ROLES := ["neutral", "vip", "suspicious"]
const SUSPICIOUS_TRUTHS := ["random", "smuggler", "pirate", "innocent"]
const DENSITY_LEVELS := ["light", "standard", "dense"]
const REINF_TRIGGERS := ["turn", "first_contact", "vip_halfway"]
const START_MODES := ["normal", "silent", "dark"]


static func objective_label(kind: String) -> String:
	for row in OBJECTIVE_KINDS:
		if str(row[0]) == kind:
			return str(row[1])
	return kind


static func is_tutorial_scenario(sc: Dictionary) -> bool:
	if str(sc.get("category", "")).to_lower() == "tutorial":
		return true
	return str(sc.get("id", "")).begins_with("drill_")


static func is_showcase_scenario(sc: Dictionary) -> bool:
	if str(sc.get("category", "")).to_lower() == "showcase":
		return true
	return str(sc.get("id", "")).begins_with("showcase_")


static func slugify(title: String) -> String:
	var s := title.strip_edges().to_lower()
	var out := ""
	for i in range(s.length()):
		var ch := s.substr(i, 1)
		var code := ch.unicode_at(0)
		if (code >= 97 and code <= 122) or (code >= 48 and code <= 57):
			out += ch
		elif ch in [" ", "-", "_"] and not out.ends_with("_") and out != "":
			out += "_"
	return out if out != "" else "custom_scenario"


static func blank_scenario(title: String = "New Custom Scenario") -> Dictionary:
	return {
		"id": slugify(title),
		"name": title,
		"description": "Custom tactical scenario.",
		"builtin": false,
		"stakes": "ordinary",
		"hidden_enemies": false,
		"friendly_fleet": [],
		"hostile_fleet": [],
		"ship_overrides": {"friendly": [], "hostile": []},
		"zones": [
			{"id": "fz1", "side": "friendly", "name": "Friendly Zone 1", "facing_deg": "auto", "rect": {"x": -40.0, "y": -55.0, "w": 60.0, "h": 110.0}},
			{"id": "hz1", "side": "hostile", "name": "Hostile Zone 1", "facing_deg": "auto", "rect": {"x": 180.0, "y": -55.0, "w": 60.0, "h": 110.0}},
		],
		"reinforcements": [],
		"terrain": [],
		"traders": [],
		"crippled_ships": [],
		"primary_objective": {
			"kind": "defeat_enemies",
			"target_id": "",
			"turns_needed": 5,
			"commander_id": "iron_duke",
			"label": "Defeat Enemy Fleet",
		},
		"optional_objectives": [],
	}


# ---------- 10 Built-in Set-Piece Scenarios (4 Build 100 + 6 Build 101) ----------

static func builtin_scenarios() -> Array:
	return [
		{
			"id": "basilisk_station_sweep",
			"name": "The Basilisk Station Sweep",
			"description": "Inspired by On Basilisk Station: a lone RMN light cruiser and two fast picket destroyers patrol Basilisk Terminus while three suspicious merchants weave through the belts and a Havenite cruiser ambush lurks to the northeast.",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": ["courageous", "falcon", "falcon"],
			"hostile_fleet": ["conqueror", "bastogne"],
			"ship_overrides": {"friendly": [], "hostile": []},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "Basilisk Orbit Picket", "facing_deg": -70.0, "rect": {"x": -30.0, "y": 35.0, "w": 65.0, "h": 55.0}},
				{"id": "fz2", "side": "friendly", "name": "Northwest Recon Screen", "facing_deg": 20.0, "rect": {"x": -115.0, "y": -85.0, "w": 55.0, "h": 55.0}},
				{"id": "hz1", "side": "hostile", "name": "Havenite Northeast Ambush", "facing_deg": 140.0, "rect": {"x": 145.0, "y": -150.0, "w": 65.0, "h": 65.0}},
			],
			"reinforcements": [],
			"terrain": [
				{"id": "st_bas", "kind": "station", "name": "Basilisk Terminus", "pos": {"x": 0.0, "y": 5.0}, "radius": 16.0},
				{"id": "ast_n", "kind": "asteroid", "name": "North Belt", "shape": "ellipse", "density": "standard", "pos": {"x": 62.0, "y": -92.0}, "radius": 88.0, "radius_x": 122.0, "radius_y": 38.0, "rotation_deg": -20.0},
				{"id": "ast_s", "kind": "asteroid", "name": "Outer Shoals", "shape": "ellipse", "density": "standard", "pos": {"x": 108.0, "y": 82.0}, "radius": 82.0, "radius_x": 110.0, "radius_y": 38.0, "rotation_deg": 25.0},
			],
			"traders": [
				{
					"id": "tr_b1", "name": "MV Medusa Star", "role": "suspicious", "suspicious_truth": "innocent",
					"speed": 0.65,
					"waypoints": [{"x": -55.0, "y": -30.0}, {"x": 35.0, "y": -15.0}, {"x": -20.0, "y": -65.0}],
				},
				{
					"id": "tr_b2", "name": "MV Red Comet", "role": "suspicious", "suspicious_truth": "smuggler",
					"speed": 0.72,
					"waypoints": [{"x": 45.0, "y": 55.0}, {"x": 90.0, "y": 15.0}, {"x": 65.0, "y": 85.0}],
				},
				{
					"id": "tr_b3", "name": "MV Iron Swan", "role": "suspicious", "suspicious_truth": "pirate",
					"speed": 0.70,
					"waypoints": [{"x": 85.0, "y": -45.0}, {"x": 120.0, "y": 30.0}, {"x": 55.0, "y": -10.0}],
				},
			],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "investigate_neutral", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Board & inspect all 3 suspicious merchants",
			},
			"optional_objectives": [
				{"kind": "defeat_enemies", "target_id": "", "reward_req": 15, "label": "Drive off or destroy the Havenite ambush ships"},
			],
		},
		{
			"id": "convoy_meridian",
			"name": "Convoy Run to Station Meridian",
			"description": "Escort VIP freighter MS Meridian Star diagonally northeast from the outer jump rim to Neutral Station Meridian while Havenite raiders spring a north/south pincer.",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": ["apollo", "chanson", "falcon", "falcon"],
			"hostile_fleet": ["conqueror", "brilliance", "bastogne", "bastogne"],
			"ship_overrides": {"friendly": [], "hostile": []},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "Southwest Convoy Entry", "facing_deg": -35.0, "rect": {"x": -145.0, "y": 55.0, "w": 65.0, "h": 65.0}},
				{"id": "hz1", "side": "hostile", "name": "North Ridge Raiders", "facing_deg": 115.0, "rect": {"x": -15.0, "y": -155.0, "w": 70.0, "h": 55.0}},
				{"id": "hz2", "side": "hostile", "name": "Southeast Flankers", "facing_deg": -135.0, "rect": {"x": 110.0, "y": 65.0, "w": 65.0, "h": 60.0}},
			],
			"reinforcements": [],
			"terrain": [
				{"id": "ast1", "kind": "asteroid", "name": "Meridian Shoals", "shape": "ellipse", "density": "standard", "pos": {"x": 20.0, "y": -15.0}, "radius": 38.0, "radius_x": 52.0, "radius_y": 20.0, "rotation_deg": -30.0},
				{"id": "neb1", "kind": "nebula", "name": "Amber Dust Pocket", "shape": "circle", "density": "standard", "pos": {"x": 85.0, "y": 35.0}, "radius": 36.0, "radius_x": 36.0, "radius_y": 36.0, "rotation_deg": 0.0},
				{"id": "st1", "kind": "station", "name": "Station Meridian", "pos": {"x": 165.0, "y": -115.0}, "radius": 16.0},
				{"id": "mf1", "kind": "minefield", "side": "hostile", "pos": {"x": 85.0, "y": -55.0}, "pods": 6, "known": false},
			],
			"traders": [
				{
					"id": "tr_vip", "name": "MS Meridian Star (VIP)", "role": "vip", "suspicious_truth": "innocent",
					"speed": 1.10,
					"waypoints": [{"x": -95.0, "y": 70.0}, {"x": 45.0, "y": -35.0}, {"x": 165.0, "y": -115.0}],
				},
				{
					"id": "tr_sus", "name": "MV Kestrel Drift", "role": "suspicious", "suspicious_truth": "random",
					"speed": 0.65,
					"waypoints": [{"x": 55.0, "y": 45.0}, {"x": 115.0, "y": 15.0}, {"x": 75.0, "y": 65.0}],
				},
			],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "escort_vip", "target_id": "st1", "vip_id": "tr_vip", "turns_needed": 5, "commander_id": "",
				"label": "Escort MS Meridian Star to Station Meridian",
			},
			"optional_objectives": [
				{"kind": "investigate_neutral", "target_id": "tr_sus", "reward_req": 10, "label": "Inspect suspicious freighter MV Kestrel Drift"},
			],
		},
		{
			"id": "hold_silesia_jump",
			"name": "Hold the Silesia Jump Point",
			"description": "Defend Hyper Limit Alpha at the center of the map for 5 consecutive turns against a two-pronged Havenite assault. Friendly forces hold inner north & south pickets supported by a Daedalus minelayer.",
			"builtin": true,
			"stakes": "must_hold",
			"hidden_enemies": false,
			"friendly_fleet": ["crusader", "apollo", "courageous", "daedalus"],
			"hostile_fleet": ["mars_b", "sword", "conqueror", "brilliance", "bastogne"],
			"ship_overrides": {"friendly": [], "hostile": []},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "Inner Picket North", "facing_deg": 20.0, "rect": {"x": -40.0, "y": -85.0, "w": 75.0, "h": 45.0}},
				{"id": "fz2", "side": "friendly", "name": "Inner Picket South", "facing_deg": -20.0, "rect": {"x": -40.0, "y": 40.0, "w": 75.0, "h": 45.0}},
				{"id": "hz1", "side": "hostile", "name": "Assault Wing Northeast", "facing_deg": 150.0, "rect": {"x": 145.0, "y": -135.0, "w": 65.0, "h": 65.0}},
				{"id": "hz2", "side": "hostile", "name": "Assault Wing Southeast", "facing_deg": -150.0, "rect": {"x": 145.0, "y": 70.0, "w": 65.0, "h": 65.0}},
			],
			"reinforcements": [],
			"terrain": [
				{"id": "jp1", "kind": "jump_point", "name": "Hyper Limit Alpha", "pos": {"x": 0.0, "y": 0.0}, "radius": 30.0},
				{"id": "ast1", "kind": "asteroid", "name": "Inner Belt", "shape": "circle", "density": "standard", "pos": {"x": 75.0, "y": -45.0}, "radius": 24.0, "radius_x": 24.0, "radius_y": 24.0, "rotation_deg": 0.0},
				{"id": "mf1", "kind": "minefield", "side": "friendly", "pos": {"x": 60.0, "y": 24.0}, "pods": 6, "known": true},
			],
			"traders": [
				{
					"id": "tr_neut", "name": "MV Free Trader", "role": "neutral", "suspicious_truth": "innocent",
					"speed": 0.75,
					"waypoints": [{"x": -10.0, "y": -110.0}, {"x": 0.0, "y": 0.0}, {"x": -10.0, "y": 110.0}],
				},
			],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "hold_zone", "target_id": "jp1", "turns_needed": 5, "commander_id": "",
				"label": "Hold Hyper Limit Alpha for 5 turns",
			},
			"optional_objectives": [
				{"kind": "defeat_enemies", "target_id": "", "reward_req": 12, "label": "Destroy or drive off all enemy warships"},
			],
		},
		{
			"id": "operation_lifeboat",
			"name": "Operation Lifeboat",
			"description": "HMS Valiant lies crippled in the southeast quadrant. Sprint down from the northwest with a fast cruiser division to board and evacuate her crew, then withdraw the rescuing ship safely off the map!",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": ["star_knight", "courageous", "chanson", "falcon"],
			"hostile_fleet": ["sword", "conqueror", "brilliance", "bastogne"],
			"ship_overrides": {"friendly": [], "hostile": []},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "Northwest Rescue Force", "facing_deg": 40.0, "rect": {"x": -145.0, "y": -135.0, "w": 65.0, "h": 65.0}},
				{"id": "hz1", "side": "hostile", "name": "East Blockade", "facing_deg": 180.0, "rect": {"x": 135.0, "y": -30.0, "w": 60.0, "h": 75.0}},
				{"id": "hz2", "side": "hostile", "name": "South Blockade", "facing_deg": -105.0, "rect": {"x": 20.0, "y": 120.0, "w": 75.0, "h": 55.0}},
			],
			"reinforcements": [],
			"terrain": [
				{"id": "ast1", "kind": "asteroid", "name": "Valiant Shoal", "shape": "ellipse", "density": "standard", "pos": {"x": -15.0, "y": -15.0}, "radius": 34.0, "radius_x": 44.0, "radius_y": 20.0, "rotation_deg": 45.0},
				{"id": "neb1", "kind": "nebula", "name": "Ion Veil", "shape": "circle", "density": "standard", "pos": {"x": 85.0, "y": 75.0}, "radius": 32.0, "radius_x": 32.0, "radius_y": 32.0, "rotation_deg": 0.0},
			],
			"traders": [],
			"crippled_ships": [
				{"id": "crp1", "name": "HMS Valiant (Crippled)", "pos": {"x": 45.0, "y": 35.0}, "crew_count": 145},
			],
			"primary_objective": {
				"kind": "rescue_extract", "target_id": "crp1", "turns_needed": 1, "commander_id": "",
				"label": "Rescue HMS Valiant's crew & withdraw off map",
			},
			"optional_objectives": [
				{"kind": "defeat_enemies", "target_id": "", "reward_req": 10, "label": "Neutralize the enemy blockade"},
			],
		},
		{
			"id": "duel_iron_duke",
			"name": "Duel of the Iron Duke",
			"description": "North-vs-South clash: Legendary commander Alistair Mercer prowls the northern rim behind an east-west Veil Nebula. Hunt north with your Reliant battlecruiser group and defeat his flagship.",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": true,
			"friendly_fleet": ["reliant", "star_knight", "crusader", "apollo", "falcon"],
			"hostile_fleet": ["mars_b", "sword", "sword", "conqueror", "brilliance"],
			"ship_overrides": {"friendly": [], "hostile": []},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "Southern Hunter-Killers", "facing_deg": -90.0, "rect": {"x": -65.0, "y": 115.0, "w": 130.0, "h": 55.0}},
				{"id": "hz1", "side": "hostile", "name": "Mercer's Northern Flag Group", "facing_deg": 90.0, "rect": {"x": -60.0, "y": -175.0, "w": 130.0, "h": 55.0}},
			],
			"reinforcements": [],
			"terrain": [
				{"id": "neb1", "kind": "nebula", "name": "The Veil Nebula", "shape": "ellipse", "density": "dense", "pos": {"x": 0.0, "y": -25.0}, "radius": 118.0, "radius_x": 158.0, "radius_y": 68.0, "rotation_deg": 0.0},
				{"id": "st1", "kind": "station", "name": "Listening Post Nine", "pos": {"x": -110.0, "y": -20.0}, "radius": 14.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "duel_commander", "target_id": "", "turns_needed": 1, "commander_id": "iron_duke",
				"label": "Defeat Legendary Commander Alistair Mercer",
			},
			"optional_objectives": [],
		},
		{
			"id": "double_blind_dust",
			"name": "Double-Blind in the Dust",
			"description": "A colossal dense dust divide splits the map vertically. Your cruiser pickets deploy at opposite far-west corners (heavy light-speed intel lag), while Ghost Captain Linnea Solberg's squadron lurks Dark inside the cloud.",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": true,
			"friendly_fleet": ["prince_consort", "courageous", "courageous", "chanson", "falcon"],
			"hostile_fleet": ["sword", "conqueror", "brilliance", "bastogne"],
			"ship_overrides": {
				"friendly": [],
				"hostile": [
					{"hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "dark", "commander_id": "ghost_captain"},
					{"hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "dark", "commander_id": ""},
					{"hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "silent", "commander_id": ""},
					{"hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "silent", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "Far Northwest Picket", "facing_deg": 30.0, "rect": {"x": -155.0, "y": -145.0, "w": 60.0, "h": 60.0}},
				{"id": "fz2", "side": "friendly", "name": "Far Southwest Picket", "facing_deg": -30.0, "rect": {"x": -155.0, "y": 85.0, "w": 60.0, "h": 60.0}},
				{"id": "hz1", "side": "hostile", "name": "Central Cloud Ambush", "facing_deg": 180.0, "rect": {"x": -10.0, "y": -55.0, "w": 65.0, "h": 110.0}},
			],
			"reinforcements": [],
			"terrain": [
				{"id": "neb_wall", "kind": "nebula", "name": "The Great Dust Divide", "shape": "ellipse", "density": "dense", "pos": {"x": 20.0, "y": 0.0}, "radius": 148.0, "radius_x": 86.0, "radius_y": 225.0, "rotation_deg": 0.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Locate and defeat the hidden ambush squadron",
			},
			"optional_objectives": [
				{"kind": "duel_commander", "target_id": "", "reward_req": 12, "commander_id": "ghost_captain", "label": "Defeat Ghost Captain Linnea Solberg"},
			],
		},
		{
			"id": "silesian_escort_gauntlet",
			"name": "The Silesian Escort Gauntlet",
			"description": "North-to-South convoy gauntlet: two VIP freighters run hostile minefields straight south toward Station Silesia while raiders strike from east & west flanks and reinforcements drop at the halfway mark.",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": ["star_knight", "apollo", "courageous", "falcon", "falcon"],
			"hostile_fleet": ["conqueror", "brilliance", "bastogne", "bastogne"],
			"ship_overrides": {"friendly": [], "hostile": []},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "North Convoy Entry", "facing_deg": 90.0, "rect": {"x": -65.0, "y": -175.0, "w": 130.0, "h": 50.0}},
				{"id": "hz1", "side": "hostile", "name": "West Flank Raiders", "facing_deg": 15.0, "rect": {"x": -170.0, "y": -45.0, "w": 55.0, "h": 75.0}},
				{"id": "hz2", "side": "hostile", "name": "East Flank Raiders", "facing_deg": 165.0, "rect": {"x": 115.0, "y": 5.0, "w": 55.0, "h": 75.0}},
			],
			"reinforcements": [
				{"id": "rf_s1", "side": "hostile", "name": "Intercept Cruisers", "pos": {"x": 135.0, "y": 115.0}, "trigger": "vip_halfway", "trigger_turn": 5, "ships": ["sword", "brilliance"]},
			],
			"terrain": [
				{"id": "st_sil", "kind": "station", "name": "Station Silesia", "pos": {"x": 0.0, "y": 170.0}, "radius": 18.0},
				{"id": "ast_g1", "kind": "asteroid", "name": "Gauntlet Rocks", "shape": "ellipse", "density": "dense", "pos": {"x": -48.0, "y": 15.0}, "radius": 40.0, "radius_x": 22.0, "radius_y": 56.0, "rotation_deg": 15.0},
				{"id": "mf_g1", "kind": "minefield", "side": "hostile", "pos": {"x": 28.0, "y": 15.0}, "pods": 6, "known": false},
				{"id": "mf_g2", "kind": "minefield", "side": "hostile", "pos": {"x": -22.0, "y": 85.0}, "pods": 6, "known": false},
			],
			"traders": [
				{
					"id": "tr_vip1", "name": "MS Golden Fleece (VIP 1)", "role": "vip", "suspicious_truth": "innocent",
					"speed": 1.05,
					"waypoints": [{"x": -18.0, "y": -135.0}, {"x": -6.0, "y": 15.0}, {"x": 0.0, "y": 170.0}],
				},
				{
					"id": "tr_vip2", "name": "MS Silver Arrow (VIP 2)", "role": "vip", "suspicious_truth": "innocent",
					"speed": 0.92,
					"waypoints": [{"x": 22.0, "y": -150.0}, {"x": 18.0, "y": 35.0}, {"x": 0.0, "y": 170.0}],
				},
			],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "escort_vip", "target_id": "st_sil", "vip_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Escort at least one VIP freighter to Station Silesia",
			},
			"optional_objectives": [
				{"kind": "defeat_enemies", "target_id": "", "reward_req": 14, "label": "Destroy or drive off the raider squadrons"},
			],
		},
		{
			"id": "operation_broken_spear",
			"name": "Operation Broken Spear",
			"description": "HMS Broken Spear lies crippled in the northeast behind a diagonal asteroid screen. Sprint from the southwest on Emergency Overthrust before Havenite reinforcements hyper-translate from the north on Turn 4!",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": ["reliant", "courageous", "falcon", "falcon"],
			"hostile_fleet": ["sword", "conqueror", "bastogne"],
			"ship_overrides": {"friendly": [], "hostile": []},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "Southwest Extraction Force", "facing_deg": -30.0, "rect": {"x": -150.0, "y": 65.0, "w": 65.0, "h": 65.0}},
				{"id": "hz1", "side": "hostile", "name": "Eastern Guard Picket", "facing_deg": 170.0, "rect": {"x": 145.0, "y": -65.0, "w": 60.0, "h": 85.0}},
			],
			"reinforcements": [
				{"id": "rf_bs1", "side": "hostile", "name": "Northern Hunter Wave", "pos": {"x": 35.0, "y": -160.0}, "trigger": "turn", "trigger_turn": 4, "ships": ["mars_b", "brilliance"]},
			],
			"terrain": [
				{"id": "ast_bs", "kind": "asteroid", "name": "Broken Spear Screen", "shape": "ellipse", "density": "standard", "pos": {"x": 0.0, "y": 5.0}, "radius": 52.0, "radius_x": 22.0, "radius_y": 72.0, "rotation_deg": -35.0},
				{"id": "neb_bs", "kind": "nebula", "name": "Refuge Cloud", "shape": "circle", "density": "light", "pos": {"x": -65.0, "y": -65.0}, "radius": 36.0, "radius_x": 36.0, "radius_y": 36.0, "rotation_deg": 0.0},
			],
			"traders": [],
			"crippled_ships": [
				{"id": "crp_bs", "name": "HMS Broken Spear (Crippled)", "pos": {"x": 85.0, "y": -55.0}, "crew_count": 210},
			],
			"primary_objective": {
				"kind": "rescue_extract", "target_id": "crp_bs", "turns_needed": 1, "commander_id": "",
				"label": "Evacuate HMS Broken Spear & withdraw off map",
			},
			"optional_objectives": [
				{"kind": "defeat_enemies", "target_id": "", "reward_req": 15, "label": "Defeat all hostile forces including reinforcements"},
			],
		},
		{
			"id": "admirals_trap",
			"name": "The Admiral's Trap",
			"description": "Legendary Commander Alistair Mercer's Astra-class Superdreadnought holds the east under Must Hold stakes, with a hidden flanking wing in the southern shroud ready to spring on first contact. Optional: capture the flagship intact with Marines!",
			"builtin": true,
			"stakes": "must_hold",
			"hidden_enemies": false,
			"friendly_fleet": ["reliant", "star_knight", "prince_consort", "crusader", "apollo", "courageous"],
			"hostile_fleet": ["astra", "mars_b", "sword", "conqueror"],
			"ship_overrides": {
				"friendly": [],
				"hostile": [
					{"hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "iron_duke"},
				],
			},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "Western Strike Wall", "facing_deg": 0.0, "rect": {"x": -155.0, "y": -60.0, "w": 60.0, "h": 120.0}},
				{"id": "hz1", "side": "hostile", "name": "Mercer's Battle Line", "facing_deg": 180.0, "rect": {"x": 105.0, "y": -60.0, "w": 65.0, "h": 120.0}},
			],
			"reinforcements": [
				{"id": "rf_at1", "side": "hostile", "name": "Southern Shroud Ambush", "pos": {"x": 0.0, "y": 145.0}, "trigger": "first_contact", "trigger_turn": 3, "ships": ["sword", "brilliance", "bastogne"]},
			],
			"terrain": [
				{"id": "neb_at", "kind": "nebula", "name": "Southern Shroud", "shape": "ellipse", "density": "dense", "pos": {"x": 0.0, "y": 125.0}, "radius": 52.0, "radius_x": 72.0, "radius_y": 32.0, "rotation_deg": 0.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "duel_commander", "target_id": "", "turns_needed": 1, "commander_id": "iron_duke",
				"label": "Defeat Legendary Commander Alistair Mercer",
			},
			"optional_objectives": [
				{"kind": "capture_ship", "target_id": "", "reward_req": 20, "label": "Capture enemy flagship intact with Marines"},
			],
		},
		{
			"id": "wormhole_junction_attrition",
			"name": "Wormhole Junction Attrition",
			"description": "Garrison the central Wormhole Junction for 8 turns with a compact RMN division and pre-laid minefields against Wave 1 from the east and a Turn-4 flanking wave hyper-translating from the northwest!",
			"builtin": true,
			"stakes": "must_hold",
			"hidden_enemies": false,
			"friendly_fleet": ["reliant", "crusader", "apollo", "daedalus", "falcon"],
			"hostile_fleet": ["mars_b", "sword", "conqueror", "bastogne"],
			"ship_overrides": {"friendly": [], "hostile": []},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "Central Junction Garrison", "facing_deg": 0.0, "rect": {"x": -35.0, "y": -45.0, "w": 70.0, "h": 90.0}},
				{"id": "hz1", "side": "hostile", "name": "Eastern Assault Wave", "facing_deg": 180.0, "rect": {"x": 165.0, "y": -65.0, "w": 60.0, "h": 130.0}},
			],
			"reinforcements": [
				{"id": "rf_wj1", "side": "hostile", "name": "Northwest Flanking Wave", "pos": {"x": -155.0, "y": -130.0}, "trigger": "turn", "trigger_turn": 4, "ships": ["mars_b", "conqueror", "brilliance"]},
			],
			"terrain": [
				{"id": "jp_wj", "kind": "jump_point", "name": "Wormhole Junction Alpha", "pos": {"x": 0.0, "y": 0.0}, "radius": 34.0},
				{"id": "mf_wj1", "kind": "minefield", "side": "friendly", "pos": {"x": 65.0, "y": -28.0}, "pods": 6, "known": true},
				{"id": "mf_wj2", "kind": "minefield", "side": "friendly", "pos": {"x": 65.0, "y": 28.0}, "pods": 6, "known": true},
				{"id": "ast_wj", "kind": "asteroid", "name": "Junction Debris Field", "shape": "ellipse", "density": "light", "pos": {"x": -35.0, "y": 75.0}, "radius": 38.0, "radius_x": 54.0, "radius_y": 22.0, "rotation_deg": -20.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "hold_zone", "target_id": "jp_wj", "turns_needed": 8, "commander_id": "",
				"label": "Hold Wormhole Junction Alpha for 8 turns",
			},
			"optional_objectives": [
				{"kind": "defeat_enemies", "target_id": "", "reward_req": 18, "label": "Annihilate both enemy waves"},
			],
		},
		{
			"id": "podnought_revolution",
			"name": "The Podnought Revolution",
			"description": "Two RMN Medusa-class SD(P) Podnoughts and two Roland-class DD(P) escorts meet a heavy Havenite battle wall at 150 hexes. Roll stacked missile pod waves with delayed activation timers to unleash overwhelming simultaneous salvos!",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": ["medusa_sdp", "medusa_sdp", "roland_ddp", "roland_ddp"],
			"hostile_fleet": ["astra", "mars_b", "mars_b", "conqueror"],
			"ship_overrides": {"friendly": [], "hostile": []},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "RMN Podnought Wall", "facing_deg": 0.0, "rect": {"x": -105.0, "y": -55.0, "w": 60.0, "h": 110.0}},
				{"id": "hz1", "side": "hostile", "name": "Havenite Battle Wall", "facing_deg": 180.0, "rect": {"x": 45.0, "y": -55.0, "w": 60.0, "h": 110.0}},
			],
			"reinforcements": [],
			"terrain": [],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Defeat the Havenite wall of battle",
			},
			"optional_objectives": [],
		},
		{
			"id": "wayfarer_trap",
			"name": "The Wayfarer Trap (Q-Ship Ambush)",
			"description": "HMS Wayfarer patrols Silesian trade lanes disguised as lone merchant freighter MV Wayfarer. Three Silesian Pirate Raiders (a Liberator CL and two Gryf escorts) close in from 95 hexes expecting an easy prize — hold your disguise until they charge into close range, then UNMASK for a devastating Surprise Alpha-Strike!",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": ["wayfarer_q"],
			"hostile_fleet": ["liberator", "gryf", "gryf"],
			"ship_overrides": {"friendly": [], "hostile": []},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "Q-Ship Trade Lane", "facing_deg": 0.0, "rect": {"x": -65.0, "y": -25.0, "w": 35.0, "h": 50.0}},
				{"id": "hz1", "side": "hostile", "name": "Silesian Raider Pack", "facing_deg": 180.0, "rect": {"x": 30.0, "y": -35.0, "w": 35.0, "h": 70.0}},
			],
			"reinforcements": [],
			"terrain": [
				{"id": "ast_wt1", "kind": "asteroid", "name": "Silesian Drift Shoal", "shape": "ellipse", "density": "light", "pos": {"x": 0.0, "y": -68.0}, "radius": 34.0, "radius_x": 48.0, "radius_y": 18.0, "rotation_deg": -12.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Defeat all Silesian pirate raiders",
			},
			"optional_objectives": [],
		},
		{
			"id": "titanic_wall_of_battle",
			"name": "Titanic Wall of Battle (24v24)",
			"description": "Build 140 Titanic Fleet Fight: a 24-ship RMN Wall of Battle (4 Medusa SD(P)s, 4 Reliant SDs, 4 Star Knight BCs, 6 Crusader CAs, 4 Courageous CLs, 2 Falcon DDs) clashes with a 24-ship Havenite Wall of Battle across open space at 220 hexes.",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": [
				"medusa_sdp", "medusa_sdp", "medusa_sdp", "medusa_sdp",
				"reliant", "reliant", "reliant", "reliant",
				"star_knight", "star_knight", "star_knight", "star_knight",
				"crusader", "crusader", "crusader", "crusader", "crusader", "crusader",
				"courageous", "courageous", "courageous", "courageous",
				"falcon", "falcon",
			],
			"hostile_fleet": [
				"astra", "astra", "astra", "astra",
				"mars_b", "mars_b", "mars_b", "mars_b",
				"sword", "sword", "sword", "sword",
				"conqueror", "conqueror", "conqueror", "conqueror", "conqueror", "conqueror",
				"brilliance", "brilliance", "brilliance", "brilliance",
				"bastogne", "bastogne",
			],
			"ship_overrides": {"friendly": [], "hostile": []},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "RMN Main Wall", "facing_deg": 0.0, "rect": {"x": -145.0, "y": -95.0, "w": 65.0, "h": 190.0}},
				{"id": "hz1", "side": "hostile", "name": "Havenite Main Wall", "facing_deg": 180.0, "rect": {"x": 80.0, "y": -95.0, "w": 65.0, "h": 190.0}},
			],
			"reinforcements": [],
			"terrain": [],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Break the Havenite Wall of Battle",
			},
			"optional_objectives": [],
		},
		{
			"id": "minotaur_clac_wing",
			"name": "The Minotaur's Wing (CLAC & LAC Ops)",
			"description": "Build 145 CLAC Carrier & Multi-Crew LAC Showcase: HMS Minotaur (CLAC carrying 2x Shrike Assault, 2x Ferret Missile, and 2x Katana Escort 6-craft squadrons) with Apollo CL & Falcon DD escorts faces a Havenite raiding squadron at 115 hexes. Launch waves, pool Apollo/CLAC fire-control links, and recover spent squadrons within 6 hexes to rearm.",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": ["minotaur_clac", "apollo", "falcon"],
			"hostile_fleet": ["sword", "conqueror", "brilliance", "bastogne"],
			"ship_overrides": {"friendly": [], "hostile": []},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "RMN Carrier Task Group", "facing_deg": 0.0, "rect": {"x": -72.0, "y": -24.0, "w": 26.0, "h": 48.0}},
				{"id": "hz1", "side": "hostile", "name": "Havenite Raiding Squadron", "facing_deg": 180.0, "rect": {"x": 42.0, "y": -28.0, "w": 26.0, "h": 56.0}},
			],
			"reinforcements": [],
			"terrain": [
				{"kind": "asteroid", "density": "light", "name": "Outer Shoal", "pos": {"x": -8.0, "y": 32.0}, "radii": {"x": 20.0, "y": 11.0}, "rot_deg": -15.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Destroy or rout the Havenite raiding squadron",
			},
			"optional_objectives": [],
		},
		{
			"id": "gravitic_pulse_net",
			"category": "tutorial",
			"name": "Gravitic Pulse Sensor Net (FTL Recon Showcase)",
			"description": "Build 205 Gravitic Pulse Showcase: 5 pre-deployed friendly [GP] satellites span the battlespace with zero light-speed lag for instant pulse orders and real-time sensor returns. Your RMN picket (Star Knight BC, Crusader CA, Apollo CL, and Pathfinder SC Manned Scout) faces a Havenite raiding group closing across a dust cloud — pulse your [GP] net, deploy extra GP Sats, and intercept them.",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"gravitic_pulse": true,
			"friendly_fleet": ["star_knight", "crusader", "apollo", "pathfinder"],
			"hostile_fleet": ["sword", "conqueror", "brilliance", "bastogne"],
			"ship_overrides": {"friendly": [], "hostile": []},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "RMN Gravitic Picket", "facing_deg": 0.0, "rect": {"x": -115.0, "y": -45.0, "w": 45.0, "h": 90.0}},
				{"id": "hz1", "side": "hostile", "name": "Havenite Raider Group", "facing_deg": 180.0, "rect": {"x": 115.0, "y": -55.0, "w": 45.0, "h": 110.0}},
			],
			"starting_satellites": [
				{"side": "friendly", "role": "GP Recon Buoy N", "tier": 2, "gravitic_pulse": true, "pos": Vector2(-10.0, -80.0)},
				{"side": "friendly", "role": "GP Recon Buoy NW", "tier": 2, "gravitic_pulse": true, "pos": Vector2(45.0, -42.0)},
				{"side": "friendly", "role": "GP Recon Buoy C", "tier": 2, "gravitic_pulse": true, "pos": Vector2(62.0, 0.0)},
				{"side": "friendly", "role": "GP Recon Buoy SW", "tier": 2, "gravitic_pulse": true, "pos": Vector2(45.0, 42.0)},
				{"side": "friendly", "role": "GP Recon Buoy S", "tier": 2, "gravitic_pulse": true, "pos": Vector2(-10.0, 80.0)},
				{"side": "hostile", "role": "PRN Recon Buoy", "tier": 1, "gravitic_pulse": false, "pos": Vector2(95.0, -24.0)},
			],
			"reinforcements": [],
			"terrain": [
				{"id": "neb_gp1", "kind": "nebula", "name": "Sensor Shadow Cloud", "shape": "ellipse", "density": "standard", "pos": {"x": 20.0, "y": -10.0}, "radius": 34.0, "radius_x": 26.0, "radius_y": 54.0, "rotation_deg": 10.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Use the Gravitic Pulse sensor net to defeat the Havenite raiders",
			},
			"optional_objectives": [],
		},
			{
			"id": "high_speed_pass_range",
			"category": "tutorial",
			"name": "High-Speed Pass Proving Ground (Long-Range GP Net)",
			"description": "Build 227 High-Speed Pass Showcase: Two fast battlecruiser and cruiser squadrons start 640 hexes apart across open space blanketed by 17 friendly Gravitic Pulse [GP] sensor satellites (0.0 s FTL lag) so you can track the enemy from Turn 1. Build high closing velocity, use ▶ To Contact or full burn to close the gap, and test Honorverse fast-pass missile exchanges and high-closure CM/PD degradation.",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"gravitic_pulse": true,
			"friendly_fleet": ["star_knight", "star_knight", "crusader", "apollo", "falcon"],
			"hostile_fleet": ["mars_b", "sword", "conqueror", "brilliance", "bastogne"],
			"ship_overrides": {"friendly": [], "hostile": []},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "RMN Fast-Pass Squadron", "facing_deg": 0.0, "rect": {"x": -350.0, "y": -45.0, "w": 60.0, "h": 90.0}},
				{"id": "hz1", "side": "hostile", "name": "Havenite Fast Raider Squadron", "facing_deg": 180.0, "rect": {"x": 290.0, "y": -45.0, "w": 60.0, "h": 90.0}},
			],
			"starting_satellites": [
				{"side": "friendly", "role": "GP Grid W-N", "tier": 2, "gravitic_pulse": true, "pos": Vector2(-240.0, -110.0)},
				{"side": "friendly", "role": "GP Grid W-C", "tier": 2, "gravitic_pulse": true, "pos": Vector2(-240.0, 0.0)},
				{"side": "friendly", "role": "GP Grid W-S", "tier": 2, "gravitic_pulse": true, "pos": Vector2(-240.0, 110.0)},
				{"side": "friendly", "role": "GP Grid MW-N", "tier": 2, "gravitic_pulse": true, "pos": Vector2(-120.0, -110.0)},
				{"side": "friendly", "role": "GP Grid MW-C", "tier": 2, "gravitic_pulse": true, "pos": Vector2(-120.0, 0.0)},
				{"side": "friendly", "role": "GP Grid MW-S", "tier": 2, "gravitic_pulse": true, "pos": Vector2(-120.0, 110.0)},
				{"side": "friendly", "role": "GP Grid C-N", "tier": 2, "gravitic_pulse": true, "pos": Vector2(0.0, -110.0)},
				{"side": "friendly", "role": "GP Grid C-C", "tier": 2, "gravitic_pulse": true, "pos": Vector2(0.0, 0.0)},
				{"side": "friendly", "role": "GP Grid C-S", "tier": 2, "gravitic_pulse": true, "pos": Vector2(0.0, 110.0)},
				{"side": "friendly", "role": "GP Grid ME-N", "tier": 2, "gravitic_pulse": true, "pos": Vector2(120.0, -110.0)},
				{"side": "friendly", "role": "GP Grid ME-C", "tier": 2, "gravitic_pulse": true, "pos": Vector2(120.0, 0.0)},
				{"side": "friendly", "role": "GP Grid ME-S", "tier": 2, "gravitic_pulse": true, "pos": Vector2(120.0, 110.0)},
				{"side": "friendly", "role": "GP Grid E-N", "tier": 2, "gravitic_pulse": true, "pos": Vector2(240.0, -110.0)},
				{"side": "friendly", "role": "GP Grid E-C", "tier": 2, "gravitic_pulse": true, "pos": Vector2(240.0, 0.0)},
				{"side": "friendly", "role": "GP Grid E-S", "tier": 2, "gravitic_pulse": true, "pos": Vector2(240.0, 110.0)},
				{"side": "friendly", "role": "GP Forward N", "tier": 2, "gravitic_pulse": true, "pos": Vector2(315.0, -65.0)},
				{"side": "friendly", "role": "GP Forward S", "tier": 2, "gravitic_pulse": true, "pos": Vector2(315.0, 65.0)},
			],
			"reinforcements": [],
			"terrain": [],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Execute a high-speed pass and defeat the Havenite squadron",
			},
			"optional_objectives": [],
		},
		{
			"id": "crossing_the_t_ambush",
			"name": "Crossing the T (Andermani Broadside Ambush)",
			"description": "Build 246 Broadside Ambush: Your RMN fast battlecruiser division holds a perpendicular firing line across the hyper-limit exit vector, crossing the T of an Imperial Andermani Navy battle squadron emerging nose-first from the east. Punish their vulnerable forward throats with full broadsides before an Andermani flanking division translates from the south on Turn 5!",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": ["star_knight", "star_knight", "crusader", "apollo", "falcon", "falcon"],
			"hostile_fleet": ["mendelssohn", "emden", "emden", "nachtschatten", "dolch", "dolch"],
			"ship_overrides": {"friendly": [], "hostile": []},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "RMN Broadside Bar", "facing_deg": 90.0, "rect": {"x": -110.0, "y": -80.0, "w": 40.0, "h": 160.0}},
				{"id": "hz1", "side": "hostile", "name": "IAN Hyper-Exit Column", "facing_deg": 180.0, "rect": {"x": 55.0, "y": -28.0, "w": 115.0, "h": 56.0}},
			],
			"reinforcements": [
				{"id": "rf_ct1", "side": "hostile", "name": "IAN Southern Flank Division", "pos": {"x": 15.0, "y": 145.0}, "trigger": "turn", "trigger_turn": 5, "ships": ["emden", "nachtschatten", "dolch"]},
			],
			"terrain": [
				{"id": "jp_ct1", "kind": "jump_point", "name": "Andermani Exit Vector", "pos": {"x": 120.0, "y": 0.0}, "radius": 26.0},
				{"id": "ast_ct1", "kind": "asteroid", "name": "Northern Flank Ridge", "shape": "ellipse", "density": "standard", "pos": {"x": -10.0, "y": -110.0}, "radius": 44.0, "radius_x": 70.0, "radius_y": 22.0, "rotation_deg": 10.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Break the Imperial Andermani battle squadron",
			},
			"optional_objectives": [
				{"kind": "capture_ship", "target_id": "", "reward_req": 20, "label": "Board and capture an Andermani flagship intact"},
			],
		},
		{
			"id": "qship_convoy_trap",
			"name": "The Silesian Bait (Q-Ship Convoy Trap)",
			"description": "Build 246 Q-Ship Convoy Trap: Two disguised RMN Wayfarer Q-Ships sail alongside VIP freighter MS Star of Silesia toward Station New Breslau while a silent-running escort pair shadows them in the dust. Lure the Silesian pirate raiders into close range, UNMASK your Q-Ships for a devastating alpha-strike, and survive the heavy raider reserve that springs halfway!",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": ["wayfarer_q", "wayfarer_q", "courageous", "falcon"],
			"hostile_fleet": ["telmach", "wroclaw", "liberator", "gryf", "gryf"],
			"ship_overrides": {
				"friendly": [
					{"hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "silent", "commander_id": ""},
					{"hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "silent", "commander_id": ""},
				],
				"hostile": [],
			},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "Q-Ship Convoy Core", "facing_deg": -20.0, "rect": {"x": -145.0, "y": 25.0, "w": 60.0, "h": 65.0}},
				{"id": "hz1", "side": "hostile", "name": "Northern Raider Pack", "facing_deg": 125.0, "rect": {"x": 15.0, "y": -145.0, "w": 70.0, "h": 55.0}},
				{"id": "hz2", "side": "hostile", "name": "Southern Cutout Pack", "facing_deg": -125.0, "rect": {"x": 55.0, "y": 85.0, "w": 65.0, "h": 55.0}},
			],
			"reinforcements": [
				{"id": "rf_qs1", "side": "hostile", "name": "Pirate Heavy Cutout Wing", "pos": {"x": 145.0, "y": 45.0}, "trigger": "vip_halfway", "trigger_turn": 5, "ships": ["silesia", "cheslav", "gryf"]},
			],
			"terrain": [
				{"id": "st_nb", "kind": "station", "name": "Station New Breslau", "pos": {"x": 165.0, "y": -95.0}, "radius": 18.0},
				{"id": "neb_qs1", "kind": "nebula", "name": "Breslau Dust Ribbon", "shape": "ellipse", "density": "standard", "pos": {"x": -55.0, "y": -20.0}, "radius": 36.0, "radius_x": 52.0, "radius_y": 22.0, "rotation_deg": -25.0},
				{"id": "ast_qs1", "kind": "asteroid", "name": "Smuggler's Shoal", "shape": "ellipse", "density": "light", "pos": {"x": 65.0, "y": -25.0}, "radius": 32.0, "radius_x": 42.0, "radius_y": 18.0, "rotation_deg": 20.0},
			],
			"traders": [
				{
					"id": "tr_vip_qs", "name": "MS Star of Silesia (VIP)", "role": "vip", "suspicious_truth": "innocent",
					"speed": 1.05,
					"waypoints": [{"x": -105.0, "y": 50.0}, {"x": 35.0, "y": -20.0}, {"x": 165.0, "y": -95.0}],
				},
			],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "escort_vip", "target_id": "st_nb", "vip_id": "tr_vip_qs", "turns_needed": 5, "commander_id": "",
				"label": "Escort MS Star of Silesia safely to Station New Breslau",
			},
			"optional_objectives": [
				{"kind": "defeat_enemies", "target_id": "", "reward_req": 18, "label": "Spring the Q-Ship trap and wipe out all raiders"},
			],
		},
		{
			"id": "multi_squadron_wall_of_battle",
			"name": "Battle of the Twin Walls (Multi-Squadron Clash)",
			"description": "Build 246 Multi-Squadron Fleet Engagement: Coordinate two distinct RMN divisions — a Heavy Battle Wall in the west and a Fast Battlecruiser Flanking Division in the northwest — against dual Havenite battle divisions split across an Ion Shoal nebula, with a Havenite Turn-5 Reserve Wall arriving from the northeast.",
			"builtin": true,
			"stakes": "must_hold",
			"hidden_enemies": false,
			"friendly_fleet": [
				"medusa_sdp", "reliant", "reliant", "star_knight", "crusader", "apollo",
				"star_knight", "crusader", "courageous", "roland_ddp", "falcon", "falcon",
			],
			"hostile_fleet": [
				"astra", "mars_b", "mars_b", "sword", "conqueror", "conqueror", "brilliance",
				"sword", "conqueror", "brilliance", "bastogne", "bastogne",
			],
			"ship_overrides": {"friendly": [], "hostile": []},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "RMN Main Battle Wall", "facing_deg": 0.0, "rect": {"x": -165.0, "y": -30.0, "w": 55.0, "h": 115.0}},
				{"id": "fz2", "side": "friendly", "name": "RMN Fast Flank Division", "facing_deg": 28.0, "rect": {"x": -135.0, "y": -145.0, "w": 65.0, "h": 65.0}},
				{"id": "hz1", "side": "hostile", "name": "PRN Central Battle Wall", "facing_deg": 180.0, "rect": {"x": 105.0, "y": -85.0, "w": 55.0, "h": 115.0}},
				{"id": "hz2", "side": "hostile", "name": "PRN Southern Envelopment", "facing_deg": -150.0, "rect": {"x": 85.0, "y": 75.0, "w": 65.0, "h": 65.0}},
			],
			"reinforcements": [
				{"id": "rf_tw1", "side": "hostile", "name": "PRN Northeast Reserve Wall", "pos": {"x": 125.0, "y": -155.0}, "trigger": "turn", "trigger_turn": 5, "ships": ["mars_b", "sword", "brilliance"]},
			],
			"terrain": [
				{"id": "neb_tw1", "kind": "nebula", "name": "Central Ion Shoal", "shape": "ellipse", "density": "standard", "pos": {"x": 0.0, "y": 0.0}, "radius": 42.0, "radius_x": 34.0, "radius_y": 58.0, "rotation_deg": -15.0},
				{"id": "ast_tw1", "kind": "asteroid", "name": "North Corridor Rocks", "shape": "ellipse", "density": "light", "pos": {"x": -15.0, "y": -115.0}, "radius": 34.0, "radius_x": 48.0, "radius_y": 18.0, "rotation_deg": 12.0},
				{"id": "ast_tw2", "kind": "asteroid", "name": "South Corridor Rocks", "shape": "ellipse", "density": "light", "pos": {"x": 15.0, "y": 115.0}, "radius": 34.0, "radius_x": 48.0, "radius_y": 18.0, "rotation_deg": -12.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Shatter both Havenite battle divisions and reserves",
			},
			"optional_objectives": [
				{"kind": "capture_ship", "target_id": "", "reward_req": 25, "label": "Capture an enemy capital ship intact with Marines"},
			],
		},
		{
			"id": "veteran_vs_raw_benchmark",
			"category": "tutorial",
			"name": "Crew Experience Benchmark: Veteran vs. Raw",
			"description": "Mirrored 5-ship squadrons (1 Star Knight CA, 2 Courageous CLs, 2 Falcon DDs) in open space. Your squadron is crewed by Veteran/Elite officers and ratings; the opposing squadron is entirely Raw/Poor — built to directly benchmark MQL, ECM, PD, DC, and crew stamina effectiveness.",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": ["star_knight", "courageous", "courageous", "falcon", "falcon"],
			"hostile_fleet": ["star_knight", "courageous", "courageous", "falcon", "falcon"],
			"side_grade_presets": {
				"friendly": {"TAC": "ELITE", "EWO": "ELITE", "ATO": "VETERAN", "HELM": "VETERAN", "ENG": "VETERAN", "CREW": "ELITE"},
				"hostile": {"TAC": "POOR", "EWO": "POOR", "ATO": "POOR", "HELM": "POOR", "ENG": "POOR", "CREW": "POOR"},
			},
			"ship_overrides": {"friendly": [], "hostile": []},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "Veteran/Elite Squadron", "facing_deg": 0.0, "rect": {"x": -115.0, "y": -55.0, "w": 55.0, "h": 110.0}},
				{"id": "hz1", "side": "hostile", "name": "Raw/Poor Squadron", "facing_deg": 180.0, "rect": {"x": 65.0, "y": -55.0, "w": 55.0, "h": 110.0}},
			],
			"reinforcements": [],
			"terrain": [],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Defeat the mirrored Raw/Poor squadron",
			},
			"optional_objectives": [],
		},
		{
			"id": "canon_first_basilisk",
			"name": "Canon: First Battle of Basilisk (1900 PD)",
			"description": "On Basilisk Station — Commander Honor Harrington's modified light cruiser HMS Fearless (CL-56), already scarred from the opening ambush near Basilisk Terminus, closes to knife-fight range against the disguised Havenite Q-ship PNS Sirius and her silent-running destroyer escort in the Medusa belt.",
			"builtin": true,
			"canon": true,
			"stakes": "must_hold",
			"hidden_enemies": false,
			"friendly_fleet": ["courageous"],
			"hostile_fleet": ["wayfarer_q", "bastogne"],
			"side_grade_presets": {
				"friendly": {"TAC": "ELITE", "EWO": "VETERAN", "ATO": "VETERAN", "HELM": "ELITE", "ENG": "VETERAN", "CREW": "ELITE"},
				"hostile": {"TAC": "AVG", "EWO": "AVG", "ATO": "AVG", "HELM": "AVG", "ENG": "AVG", "CREW": "AVG"},
			},
			"ship_overrides": {
				"friendly": [
					{"name": "HMS Fearless (CL-56)", "hull_pct": 84, "impeller_damage": 1, "mag_pct": 75, "start_mode": "normal", "commander_id": "honor_harrington"},
				],
				"hostile": [
					{"name": "PNS Sirius (Q-Ship)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Viper (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "silent", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz_bas1", "side": "friendly", "name": "HMS Fearless Intercept Vector", "facing_deg": 0.0, "rect": {"x": -80.0, "y": -25.0, "w": 40.0, "h": 50.0}},
				{"id": "hz_bas1", "side": "hostile", "name": "PNS Sirius Ambush Point", "facing_deg": 180.0, "rect": {"x": 30.0, "y": -35.0, "w": 45.0, "h": 70.0}},
			],
			"reinforcements": [],
			"terrain": [
				{"id": "st_bas_c", "kind": "station", "infra_kind": "depot", "owner_side": "friendly", "name": "Basilisk Terminus", "pos": {"x": -118.0, "y": 10.0}, "radius": 16.0, "sensor_range": 130.0},
				{"id": "ast_bas_c", "kind": "asteroid", "name": "Medusa Belt Fringe", "shape": "ellipse", "density": "light", "pos": {"x": 5.0, "y": -64.0}, "radius": 34.0, "radius_x": 50.0, "radius_y": 18.0, "rotation_deg": -12.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Destroy or force the surrender of PNS Sirius and her escort",
			},
			"optional_objectives": [
				{"kind": "capture_ship", "target_id": "", "reward_req": 20, "label": "Capture PNS Sirius intact to expose Haven's Basilisk plot"},
			],
		},
		{
			"id": "canon_first_yeltsin",
			"name": "Canon: First Battle of Yeltsin (1903 PD)",
			"description": "The Honor of the Queen — Captain Honor Harrington (HMS Fearless, CA-286) leads RMN cruisers HMS Troubadour and HMS Apollo alongside Grayson light cruisers GNS Covington and GNS Madrigal to shield Blackbird Yard and Grayson's orbital defenses from the Masadan/Havenite battlecruiser MNS Thunder of God.",
			"builtin": true,
			"canon": true,
			"stakes": "must_hold",
			"hidden_enemies": false,
			"friendly_fleet": ["prince_consort", "crusader", "apollo", "courageous", "courageous"],
			"hostile_fleet": ["sword", "conqueror", "brilliance", "bastogne", "bastogne"],
			"side_grade_presets": {
				"friendly": {"TAC": "VETERAN", "EWO": "VETERAN", "ATO": "VETERAN", "HELM": "VETERAN", "ENG": "VETERAN", "CREW": "VETERAN"},
				"hostile": {"TAC": "AVG", "EWO": "AVG", "ATO": "AVG", "HELM": "AVG", "ENG": "AVG", "CREW": "AVG"},
			},
			"ship_overrides": {
				"friendly": [
					{"name": "HMS Fearless (CA-286)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "honor_harrington"},
					{"name": "HMS Troubadour", "hull_pct": 92, "impeller_damage": 0, "mag_pct": 95, "start_mode": "normal", "commander_id": "alistair_mckeon"},
					{"name": "HMS Apollo", "hull_pct": 95, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "GNS Covington", "hull_pct": 85, "impeller_damage": 0, "mag_pct": 90, "start_mode": "normal", "commander_id": ""},
					{"name": "GNS Madrigal", "hull_pct": 85, "impeller_damage": 0, "mag_pct": 90, "start_mode": "normal", "commander_id": ""},
				],
				"hostile": [
					{"name": "MNS Thunder of God (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "thomas_theisman"},
					{"name": "MNS Principality", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "MNS Brimstone", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "MNS Wrath", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "MNS Scourge", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz_yel1", "side": "friendly", "name": "RMN / GSN Grayson Defense Line", "facing_deg": 0.0, "rect": {"x": -115.0, "y": -55.0, "w": 50.0, "h": 110.0}},
				{"id": "hz_yel1", "side": "hostile", "name": "Masadan / PRN Strike Group", "facing_deg": 180.0, "rect": {"x": 95.0, "y": -60.0, "w": 55.0, "h": 120.0}},
			],
			"reinforcements": [],
			"terrain": [
				{"id": "st_bb_y", "kind": "station", "infra_kind": "shipyard", "owner_side": "friendly", "name": "Blackbird Yard", "pos": {"x": -148.0, "y": -44.0}, "radius": 16.0, "sensor_range": 130.0},
				{"id": "st_gr_y", "kind": "station", "infra_kind": "fort", "owner_side": "friendly", "name": "Grayson Orbital Defense", "pos": {"x": -78.0, "y": 42.0}, "radius": 16.0, "sensor_range": 140.0},
				{"id": "ast_yel1", "kind": "asteroid", "name": "Yeltsin Inner Debris", "shape": "ellipse", "density": "light", "pos": {"x": 10.0, "y": -78.0}, "radius": 38.0, "radius_x": 52.0, "radius_y": 18.0, "rotation_deg": -15.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Break MNS Thunder of God and her Masadan/Havenite strike group",
			},
			"optional_objectives": [
				{"kind": "duel_commander", "target_id": "", "reward_req": 18, "commander_id": "thomas_theisman", "label": "Defeat Capt. Thomas Theisman aboard MNS Thunder of God"},
			],
		},
		{
			"id": "canon_hancock_station",
			"name": "Canon: Battle of Hancock Station (1905 PD)",
			"description": "The Short Victorious War — Rear Admiral Mark Sarnow's Battlecruiser Squadron One (HMS Nike, HMS Agamemnon, HMS Prince Consort, and escorts) executes high-speed battlecruiser maneuver warfare and a sensor-feint ambush around Hancock Station against a Havenite raid force and its Turn-5 reserve wing.",
			"builtin": true,
			"canon": true,
			"stakes": "must_hold",
			"hidden_enemies": false,
			"friendly_fleet": ["star_knight", "star_knight", "prince_consort", "apollo", "falcon", "falcon"],
			"hostile_fleet": ["mars_b", "sword", "sword", "conqueror", "brilliance", "bastogne"],
			"side_grade_presets": {
				"friendly": {"TAC": "VETERAN", "EWO": "ELITE", "ATO": "VETERAN", "HELM": "ELITE", "ENG": "VETERAN", "CREW": "VETERAN"},
				"hostile": {"TAC": "AVG", "EWO": "AVG", "ATO": "AVG", "HELM": "AVG", "ENG": "AVG", "CREW": "AVG"},
			},
			"ship_overrides": {
				"friendly": [
					{"name": "HMS Nike (BC-413)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "mark_sarnow"},
					{"name": "HMS Agamemnon (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "honor_harrington"},
					{"name": "HMS Prince Consort", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "michelle_henke"},
					{"name": "HMS Apollo", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Hawkwing", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Madrigal", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
				"hostile": [
					{"name": "PNS Vaillant (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "javier_giscard"},
					{"name": "PNS Sabre (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Scimitar (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Conqueror", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Brilliance", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Bastogne", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz_han1", "side": "friendly", "name": "BatCruRon 1 — Hancock Orbit", "facing_deg": 0.0, "rect": {"x": -145.0, "y": -60.0, "w": 55.0, "h": 120.0}},
				{"id": "hz_han1", "side": "hostile", "name": "PRN Vanguard Raid Force", "facing_deg": 180.0, "rect": {"x": 115.0, "y": -55.0, "w": 55.0, "h": 110.0}},
			],
			"reinforcements": [
				{"id": "rf_han1", "side": "hostile", "name": "PRN Raid Reserve Wing", "pos": {"x": 115.0, "y": -145.0}, "trigger": "turn", "trigger_turn": 5, "ships": ["sword", "conqueror", "bastogne"]},
			],
			"terrain": [
				{"id": "st_han_c", "kind": "station", "infra_kind": "depot", "owner_side": "friendly", "name": "Hancock Station", "pos": {"x": -165.0, "y": 5.0}, "radius": 18.0, "sensor_range": 150.0},
				{"id": "neb_han_c", "kind": "nebula", "name": "Hancock Sensor Feint Cloud", "shape": "ellipse", "density": "standard", "pos": {"x": -5.0, "y": -55.0}, "radius": 44.0, "radius_x": 62.0, "radius_y": 26.0, "rotation_deg": 18.0},
				{"id": "ast_han_c", "kind": "asteroid", "name": "Outer System Belt", "shape": "ellipse", "density": "light", "pos": {"x": 25.0, "y": 85.0}, "radius": 38.0, "radius_x": 56.0, "radius_y": 20.0, "rotation_deg": -14.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Smash the Havenite raid force and defend Hancock Station",
			},
			"optional_objectives": [
				{"kind": "duel_commander", "target_id": "", "reward_req": 20, "commander_id": "javier_giscard", "label": "Neutralize Havenite vanguard flagship PNS Vaillant"},
			],
		},
		{
			"id": "canon_silesian_qship_trap",
			"name": "Canon: The Silesian Q-Ship Trap (1911 PD)",
			"description": "Honor Among Enemies — Captain Honor Harrington's disguised armed merchant cruiser HMAMC Wayfarer cruises the Silesian trade lanes under a civilian transponder while pirate commodore Andre Warnecke's raider pack closes in for an easy prize. Hold your disguise until point-blank range, then UNMASK for a devastating Surprise Alpha-Strike!",
			"builtin": true,
			"canon": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": ["wayfarer_q"],
			"hostile_fleet": ["telmach", "liberator", "cheslav", "gryf"],
			"side_grade_presets": {
				"friendly": {"TAC": "ELITE", "EWO": "ELITE", "ATO": "VETERAN", "HELM": "ELITE", "ENG": "VETERAN", "CREW": "ELITE"},
				"hostile": {"TAC": "AVG", "EWO": "POOR", "ATO": "AVG", "HELM": "AVG", "ENG": "POOR", "CREW": "AVG"},
			},
			"ship_overrides": {
				"friendly": [
					{"name": "HMAMC Wayfarer (Q-Ship)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "honor_harrington"},
				],
				"hostile": [
					{"name": "PSN Warnecke's Pride (CA)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "andre_warnecke"},
					{"name": "PSN Cutlass (CL)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PSN Corsair (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PSN Jackal (FG)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz_qst1", "side": "friendly", "name": "Wayfarer Merchant Track", "facing_deg": 0.0, "rect": {"x": -75.0, "y": -25.0, "w": 38.0, "h": 50.0}},
				{"id": "hz_qst1", "side": "hostile", "name": "Warnecke's Corsair Pack", "facing_deg": 180.0, "rect": {"x": 38.0, "y": -45.0, "w": 45.0, "h": 90.0}},
			],
			"reinforcements": [],
			"terrain": [
				{"id": "st_qst_m", "kind": "station", "infra_kind": "station", "owner_side": "neutral", "name": "Marsh Trade Waystation", "pos": {"x": -120.0, "y": 48.0}, "radius": 15.0, "sensor_range": 60.0},
				{"id": "ast_qst_1", "kind": "asteroid", "name": "Silesian Trade Drift", "shape": "ellipse", "density": "light", "pos": {"x": -5.0, "y": -72.0}, "radius": 36.0, "radius_x": 52.0, "radius_y": 18.0, "rotation_deg": -10.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Spring the Q-Ship trap and destroy Warnecke's raider pack",
			},
			"optional_objectives": [
				{"kind": "duel_commander", "target_id": "", "reward_req": 18, "commander_id": "andre_warnecke", "label": "Defeat Corsair Commodore Andre Warnecke aboard PSN Warnecke's Pride"},
			],
		},
		{
			"id": "canon_battle_of_monica",
			"name": "Canon: Battle of Monica (1920 PD)",
			"description": "The Shadow of Saganami — Captain Aivars Terekhov leads heavy cruiser HMS Hexapuma and an outgunned RMN light cruiser/destroyer squadron straight into Eroica Station to shatter the Monican Navy's leased ex-Solarian battlecruisers using superior fire control, EW, and precision broadside focus.",
			"builtin": true,
			"canon": true,
			"stakes": "must_hold",
			"hidden_enemies": false,
			"friendly_fleet": ["crusader", "apollo", "courageous", "falcon", "falcon"],
			"hostile_fleet": ["mars_b", "mars_b", "sword", "conqueror", "brilliance", "bastogne"],
			"side_grade_presets": {
				"friendly": {"TAC": "ELITE", "EWO": "ELITE", "ATO": "VETERAN", "HELM": "ELITE", "ENG": "VETERAN", "CREW": "ELITE"},
				"hostile": {"TAC": "POOR", "EWO": "POOR", "ATO": "POOR", "HELM": "AVG", "ENG": "POOR", "CREW": "POOR"},
			},
			"ship_overrides": {
				"friendly": [
					{"name": "HMS Hexapuma (CA-412)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "aivars_terekhov"},
					{"name": "HMS Aegis (CL)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Anhur (CL)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Talon (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Hawk (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
				"hostile": [
					{"name": "MNS Eroica (Ex-SLN BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "MNS Valiant (Ex-SLN BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "MNS Defiant (Ex-SLN BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "MNS Monica (CA)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "MNS Liberty (CL)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "MNS Vanguard (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz_mon1", "side": "friendly", "name": "Terekhov's Strike Squadron", "facing_deg": 0.0, "rect": {"x": -130.0, "y": -50.0, "w": 50.0, "h": 100.0}},
				{"id": "hz_mon1", "side": "hostile", "name": "Monican Ex-SLN Battle Line", "facing_deg": 180.0, "rect": {"x": 80.0, "y": -60.0, "w": 55.0, "h": 120.0}},
			],
			"reinforcements": [],
			"terrain": [
				{"id": "st_mon_f", "kind": "station", "infra_kind": "fort", "owner_side": "hostile", "tier": 1, "name": "Eroica Station", "pos": {"x": 148.0, "y": -28.0}, "radius": 16.0, "sensor_range": 95.0},
				{"id": "st_mon_y", "kind": "station", "infra_kind": "shipyard", "owner_side": "hostile", "name": "Monica Orbital Yard", "pos": {"x": 152.0, "y": 44.0}, "radius": 16.0, "sensor_range": 70.0},
				{"id": "ast_mon_1", "kind": "asteroid", "name": "Eroica Outer Debris", "shape": "ellipse", "density": "light", "pos": {"x": -5.0, "y": 76.0}, "radius": 36.0, "radius_x": 54.0, "radius_y": 18.0, "rotation_deg": 14.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Shatter the Monican ex-SLN battlecruiser force at Eroica Station",
			},
			"optional_objectives": [
				{"kind": "capture_ship", "target_id": "", "reward_req": 22, "label": "Board and capture a Monican ex-SLN battlecruiser intact"},
			],
		},
		{
			"id": "canon_fourth_yeltsin",
			"name": "Canon: Fourth Battle of Yeltsin (1907 PD)",
			"description": "Flag in Exile — Steadholder Admiral Honor Harrington anchors the Grayson/RMN Wall of Battle (GNS Jason Alvarez, GNS Benjamin the Great, GNS Courvosier, HMS Nike) beneath Grayson's upgraded orbital fortresses against Admiral Lester Tourville's massive Havenite assault wave and a Turn-5 flanking reserve.",
			"builtin": true,
			"canon": true,
			"stakes": "must_hold",
			"hidden_enemies": false,
			"friendly_fleet": ["reliant", "reliant", "reliant", "star_knight", "crusader", "apollo", "falcon", "falcon"],
			"hostile_fleet": ["astra", "astra", "mars_b", "mars_b", "sword", "sword", "conqueror", "brilliance", "bastogne"],
			"side_grade_presets": {
				"friendly": {"TAC": "ELITE", "EWO": "VETERAN", "ATO": "ELITE", "HELM": "VETERAN", "ENG": "VETERAN", "CREW": "ELITE"},
				"hostile": {"TAC": "VETERAN", "EWO": "AVG", "ATO": "AVG", "HELM": "AVG", "ENG": "AVG", "CREW": "AVG"},
			},
			"ship_overrides": {
				"friendly": [
					{"name": "GNS Jason Alvarez (SD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "honor_harrington"},
					{"name": "GNS Benjamin the Great (SD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "alistair_mckeon"},
					{"name": "GNS Courvosier (SD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Nike (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "michelle_henke"},
					{"name": "GNS Honor Harrington (CA)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Apollo (CL)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "GNS Vigilant (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "GNS Protector (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
				"hostile": [
					{"name": "PNS Count Tilly (SD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "lester_tourville"},
					{"name": "PNS Sovereign (SD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "javier_giscard"},
					{"name": "PNS Mars (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Vaillant (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Sabre (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Scimitar (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Conqueror (CA)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Brilliance (CL)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Bastogne (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz_fy1", "side": "friendly", "name": "GSN / RMN Grayson Wall of Battle", "facing_deg": 0.0, "rect": {"x": -130.0, "y": -65.0, "w": 55.0, "h": 130.0}},
				{"id": "hz_fy1", "side": "hostile", "name": "PRN Assault Wall", "facing_deg": 180.0, "rect": {"x": 95.0, "y": -70.0, "w": 60.0, "h": 140.0}},
			],
			"reinforcements": [
				{"id": "rf_fy1", "side": "hostile", "name": "PRN Second Assault Wave", "pos": {"x": 135.0, "y": 135.0}, "trigger": "turn", "trigger_turn": 5, "ships": ["mars_b", "sword", "conqueror", "brilliance"]},
			],
			"terrain": [
				{"id": "st_fy_fa", "kind": "station", "infra_kind": "fort", "owner_side": "friendly", "tier": 3, "name": "Grayson Orbital Fort Alpha", "pos": {"x": -92.0, "y": -38.0}, "radius": 18.0, "sensor_range": 155.0},
				{"id": "st_fy_fb", "kind": "station", "infra_kind": "fort", "owner_side": "friendly", "tier": 2, "name": "Blackbird Orbital Fort", "pos": {"x": -92.0, "y": 42.0}, "radius": 17.0, "sensor_range": 145.0},
				{"id": "st_fy_yd", "kind": "station", "infra_kind": "shipyard", "owner_side": "friendly", "name": "Blackbird Yard", "pos": {"x": -158.0, "y": 0.0}, "radius": 16.0, "sensor_range": 120.0},
				{"id": "mf_fy1", "kind": "minefield", "side": "friendly", "pos": {"x": -30.0, "y": -26.0}, "pods": 6, "known": true},
				{"id": "ast_fy1", "kind": "asteroid", "name": "Yeltsin Debris Belt", "shape": "ellipse", "density": "light", "pos": {"x": 24.0, "y": -88.0}, "radius": 38.0, "radius_x": 54.0, "radius_y": 18.0, "rotation_deg": -14.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Break both Havenite assault waves and defend Grayson orbit",
			},
			"optional_objectives": [
				{"kind": "duel_commander", "target_id": "", "reward_req": 22, "commander_id": "lester_tourville", "label": "Defeat Admiral Lester Tourville aboard PNS Count Tilly"},
			],
		},
		{
			"id": "canon_breakout_cerberus",
			"name": "Canon: Breakout from Cerberus (1914 PD)",
			"description": "Echoes of Honor — Seizing a battered StateSec cruiser and two prize escorts over the prison world Hades, Honor Harrington must embark 340 escaped prisoners from a crippled shuttle tender and execute a fighting withdrawal past StateSec pickets and a Turn-4 hunter-killer patrol.",
			"builtin": true,
			"canon": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": ["sword", "brilliance", "bastogne"],
			"hostile_fleet": ["conqueror", "conqueror", "brilliance", "bastogne", "bastogne"],
			"side_grade_presets": {
				"friendly": {"TAC": "ELITE", "EWO": "VETERAN", "ATO": "VETERAN", "HELM": "ELITE", "ENG": "VETERAN", "CREW": "ELITE"},
				"hostile": {"TAC": "AVG", "EWO": "AVG", "ATO": "AVG", "HELM": "AVG", "ENG": "POOR", "CREW": "AVG"},
			},
			"ship_overrides": {
				"friendly": [
					{"name": "ENS Hades Breakout (Captured BC)", "hull_pct": 72, "impeller_damage": 1, "mag_pct": 65, "start_mode": "normal", "commander_id": "honor_harrington"},
					{"name": "ENS Liberty Prize (Captured CL)", "hull_pct": 80, "impeller_damage": 0, "mag_pct": 75, "start_mode": "silent", "commander_id": "alistair_mckeon"},
					{"name": "ENS Spark (Captured DD)", "hull_pct": 78, "impeller_damage": 0, "mag_pct": 70, "start_mode": "silent", "commander_id": ""},
				],
				"hostile": [
					{"name": "SSNS Saint-Just's Fist (CA)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "SSNS Cerberus Guard (CA)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "SSNS Vigilance (CL)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "SSNS Hound (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "SSNS Warden (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz_cerb1", "side": "friendly", "name": "Hades Escape Orbit", "facing_deg": 0.0, "rect": {"x": -115.0, "y": -35.0, "w": 45.0, "h": 70.0}},
				{"id": "hz_cerb1", "side": "hostile", "name": "StateSec Inner Picket", "facing_deg": 180.0, "rect": {"x": 80.0, "y": -65.0, "w": 55.0, "h": 130.0}},
			],
			"reinforcements": [
				{"id": "rf_cerb1", "side": "hostile", "name": "StateSec System Patrol", "pos": {"x": -110.0, "y": -135.0}, "trigger": "turn", "trigger_turn": 4, "ships": ["sword", "conqueror", "bastogne"]},
			],
			"terrain": [
				{"id": "st_cerb_f", "kind": "station", "infra_kind": "fort", "owner_side": "hostile", "tier": 1, "name": "Hades Orbital Lockup", "pos": {"x": -142.0, "y": 42.0}, "radius": 16.0, "sensor_range": 105.0},
				{"id": "neb_cerb1", "kind": "nebula", "name": "Cerberus Dust Shroud", "shape": "ellipse", "density": "standard", "pos": {"x": 15.0, "y": -56.0}, "radius": 72.0, "radius_x": 96.0, "radius_y": 46.0, "rotation_deg": -18.0},
				{"id": "ast_cerb1", "kind": "asteroid", "name": "Styx Asteroid Ridge", "shape": "ellipse", "density": "standard", "pos": {"x": 36.0, "y": 78.0}, "radius": 68.0, "radius_x": 94.0, "radius_y": 38.0, "rotation_deg": 16.0},
			],
			"traders": [],
			"crippled_ships": [
				{"id": "crp_hades", "name": "Hades Prisoner Shuttle Tender", "pos": {"x": -15.0, "y": 14.0}, "crew_count": 340},
			],
			"primary_objective": {
				"kind": "rescue_extract", "target_id": "crp_hades", "turns_needed": 1, "commander_id": "",
				"label": "Embark the Hades prisoners & withdraw off the Cerberus map edge",
			},
			"optional_objectives": [
				{"kind": "defeat_enemies", "target_id": "", "reward_req": 20, "label": "Smash the StateSec Cerberus orbital pickets"},
			],
		},
		{
			"id": "canon_battle_of_sidemore",
			"name": "Canon: Battle of Sidemore (1919 PD)",
			"description": "War of Honor — Operation Thunderbolt hits Silesia! Admiral Honor Harrington's outnumbered Sidemore Station command (HMS Werewolf, HMS Crusade, HMAMC Wayfarer, and escorts) fights a desperate delaying action to cover two civilian evacuation liners racing to the Sidemore Hyper-Limit against Admiral Thomas Theisman and Shannon Foraker.",
			"builtin": true,
			"canon": true,
			"stakes": "must_hold",
			"hidden_enemies": false,
			"friendly_fleet": ["star_knight", "crusader", "wayfarer_q", "apollo", "falcon", "falcon"],
			"hostile_fleet": ["astra", "mars_b", "sword", "sword", "conqueror", "brilliance", "bastogne"],
			"side_grade_presets": {
				"friendly": {"TAC": "ELITE", "EWO": "ELITE", "ATO": "VETERAN", "HELM": "ELITE", "ENG": "VETERAN", "CREW": "ELITE"},
				"hostile": {"TAC": "VETERAN", "EWO": "VETERAN", "ATO": "AVG", "HELM": "VETERAN", "ENG": "AVG", "CREW": "VETERAN"},
			},
			"ship_overrides": {
				"friendly": [
					{"name": "HMS Werewolf (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "honor_harrington"},
					{"name": "HMS Crusade (CA)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "michelle_henke"},
					{"name": "HMAMC Wayfarer (Q-Ship)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "alistair_mckeon"},
					{"name": "HMS Apollo (CL)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Talon (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Lance (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
				"hostile": [
					{"name": "PNS Saladin (SD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "thomas_theisman"},
					{"name": "PNS Mars (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "shannon_foraker"},
					{"name": "PNS Thunderbolt (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Tempest (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Conqueror (CA)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Brilliance (CL)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Bastogne (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz_sid1", "side": "friendly", "name": "Sidemore Covering Screen", "facing_deg": -20.0, "rect": {"x": -10.0, "y": 20.0, "w": 55.0, "h": 75.0}},
				{"id": "hz_sid1", "side": "hostile", "name": "RHN Thunderbolt Vanguard", "facing_deg": 165.0, "rect": {"x": 115.0, "y": -55.0, "w": 60.0, "h": 115.0}},
			],
			"reinforcements": [
				{"id": "rf_sid1", "side": "hostile", "name": "RHN Pursuit Cutout", "pos": {"x": 125.0, "y": -125.0}, "trigger": "vip_halfway", "trigger_turn": 5, "ships": ["sword", "conqueror", "brilliance"]},
			],
			"terrain": [
				{"id": "st_sid_hl", "kind": "station", "infra_kind": "station", "owner_side": "friendly", "name": "Sidemore Hyper-Limit Extraction", "pos": {"x": -162.0, "y": -95.0}, "radius": 18.0, "sensor_range": 110.0},
				{"id": "st_sid_st", "kind": "station", "infra_kind": "fort", "owner_side": "friendly", "tier": 1, "name": "Sidemore Station", "pos": {"x": 45.0, "y": 78.0}, "radius": 16.0, "sensor_range": 125.0},
				{"id": "neb_sid1", "kind": "nebula", "name": "Sidemore Dust Veil", "shape": "ellipse", "density": "standard", "pos": {"x": -40.0, "y": -20.0}, "radius": 72.0, "radius_x": 98.0, "radius_y": 46.0, "rotation_deg": -28.0},
				{"id": "ast_sid1", "kind": "asteroid", "name": "Marsh Outer Shoal", "shape": "ellipse", "density": "light", "pos": {"x": 18.0, "y": -90.0}, "radius": 64.0, "radius_x": 88.0, "radius_y": 36.0, "rotation_deg": 18.0},
			],
			"traders": [
				{
					"id": "tr_sid_vip1", "name": "MS Sidemore Evacuation Liner (VIP 1)", "role": "vip", "suspicious_truth": "innocent",
					"speed": 1.05,
					"waypoints": [{"x": 28.0, "y": 66.0}, {"x": -48.0, "y": -18.0}, {"x": -162.0, "y": -95.0}],
				},
				{
					"id": "tr_sid_vip2", "name": "MS Marsh Refugee Freighter (VIP 2)", "role": "vip", "suspicious_truth": "innocent",
					"speed": 0.94,
					"waypoints": [{"x": 52.0, "y": 54.0}, {"x": -30.0, "y": -32.0}, {"x": -162.0, "y": -95.0}],
				},
			],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "escort_vip", "target_id": "st_sid_hl", "vip_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Cover Sidemore Station's evacuation liners to the Hyper-Limit",
			},
			"optional_objectives": [
				{"kind": "duel_commander", "target_id": "", "reward_req": 24, "commander_id": "thomas_theisman", "label": "Force Admiral Thomas Theisman's flagship PNS Saladin out of action"},
			],
		},
		{
			"id": "canon_battle_of_spindle",
			"name": "Canon: Battle of Spindle (1921 PD)",
			"description": "Storm from the Shadows — Admiral Michelle Henke's Tenth Fleet (HMS Medusa, HMS Invictus, HMS Roland, HMS Hexapuma, and Ghost Rider recon scout HMS Pathfinder) unveils RMN Multi-Drive Missiles, Ghost Rider Recon Drones, and Apollo FTL Fire-Control against Admiral Sandra Crandall's arrogant Solarian League Navy Frontier Fleet wall of battle.",
			"builtin": true,
			"canon": true,
			"stakes": "decisive",
			"hidden_enemies": false,
			"friendly_fleet": ["medusa_sdp", "medusa_sdp", "roland_ddp", "apollo", "pathfinder", "falcon"],
			"hostile_fleet": ["astra", "astra", "astra", "mars_b", "sword", "conqueror", "brilliance", "bastogne"],
			"side_grade_presets": {
				"friendly": {"TAC": "ELITE", "EWO": "ELITE", "ATO": "ELITE", "HELM": "ELITE", "ENG": "VETERAN", "CREW": "ELITE"},
				"hostile": {"TAC": "AVG", "EWO": "POOR", "ATO": "AVG", "HELM": "AVG", "ENG": "AVG", "CREW": "AVG"},
			},
			"side_tech": {
				"friendly": {"apollo": true, "gravitic_pulse": true, "mql_mod": -1, "endurance_mult": 1.15, "sensor_mult": 1.45, "ecm_mod": 1, "pd_mod": 0.5},
				"hostile": {"apollo": false, "gravitic_pulse": false, "mql_mod": 0, "endurance_mult": 1.0, "sensor_mult": 1.0},
			},
			"ship_overrides": {
				"friendly": [
					{"name": "HMS Medusa (SD(P))", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "michelle_henke"},
					{"name": "HMS Invictus (SD(P))", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "aivars_terekhov"},
					{"name": "HMS Roland (DD(P))", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Hexapuma (CL)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Pathfinder (Ghost Rider Scout)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "silent", "commander_id": ""},
					{"name": "HMS Falcon (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
				"hostile": [
					{"name": "SLNS Jean Bart (SD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "iron_duke"},
					{"name": "SLNS Agamemnon (SD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "SLNS Dreadnought (SD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "SLNS Lion (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "SLNS Conqueror (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "SLNS Vigilant (CA)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "SLNS Bastion (CL)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "SLNS Arrow (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz_spd1", "side": "friendly", "name": "Tenth Fleet Pod Kill-Box", "facing_deg": 0.0, "rect": {"x": -145.0, "y": -60.0, "w": 55.0, "h": 120.0}},
				{"id": "hz_spd1", "side": "hostile", "name": "SLN Frontier Fleet Approach", "facing_deg": 180.0, "rect": {"x": 110.0, "y": -75.0, "w": 65.0, "h": 150.0}},
			],
			"reinforcements": [],
			"terrain": [
				{"id": "st_spd_f", "kind": "station", "infra_kind": "fort", "owner_side": "friendly", "tier": 2, "name": "Spindle System Defense Fort", "pos": {"x": -155.0, "y": -5.0}, "radius": 18.0, "sensor_range": 145.0},
				{"id": "st_spd_b", "kind": "station", "infra_kind": "station", "owner_side": "friendly", "name": "Spindle Hyper-Limit Buoy", "pos": {"x": -85.0, "y": 82.0}, "radius": 14.0, "sensor_range": 130.0},
				{"id": "neb_spd1", "kind": "nebula", "name": "Talbott Dust Ribbon", "shape": "ellipse", "density": "light", "pos": {"x": -10.0, "y": -68.0}, "radius": 38.0, "radius_x": 58.0, "radius_y": 22.0, "rotation_deg": -14.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Shatter the SLN Frontier Fleet wall of battle with MDM & Ghost Rider fire",
			},
			"optional_objectives": [
				{"kind": "duel_commander", "target_id": "", "reward_req": 28, "commander_id": "iron_duke", "label": "Cripple or destroy the SLN flagship SLNS Jean Bart"},
			],
		},
		{
			"id": "canon_first_battle_of_manticore",
			"name": "Canon: First Battle of Manticore (1921 PD)",
			"description": "At All Costs — Operation Beatrice! Admiral Honor Harrington's Eighth Fleet SD(P) Podnoughts and Minotaur CLACs collide head-on with Admiral Lester Tourville and Admiral Javier Giscard's massive Havenite Wall of Battle in the Manticore Binary System. Use SITS Flagship Signals to turn your Wall together, roll wedges in unison, and hold until Eighth Fleet's flank division arrives on Turn 5.",
			"builtin": true,
			"canon": true,
			"stakes": "must_hold",
			"hidden_enemies": false,
			"friendly_fleet": ["medusa_sdp", "medusa_sdp", "minotaur_clac", "minotaur_clac", "roland_ddp", "star_knight", "falcon", "falcon"],
			"hostile_fleet": ["astra", "astra", "astra", "mars_b", "mars_b", "sword", "conqueror", "brilliance", "bastogne"],
			"side_grade_presets": {
				"friendly": {"TAC": "ELITE", "EWO": "ELITE", "ATO": "ELITE", "HELM": "ELITE", "ENG": "VETERAN", "CREW": "ELITE"},
				"hostile": {"TAC": "VETERAN", "EWO": "VETERAN", "ATO": "VETERAN", "HELM": "VETERAN", "ENG": "VETERAN", "CREW": "VETERAN"},
			},
			"side_tech": {
				"friendly": {"apollo": true, "clac": true, "gravitic_pulse": true, "mql_mod": -1, "endurance_mult": 1.10, "sensor_mult": 1.40, "ecm_mod": 1, "pd_mod": 0.5, "accel_mult": 1.05},
				"hostile": {"apollo": false, "clac": false, "gravitic_pulse": true, "mql_mod": -1, "endurance_mult": 1.05, "sensor_mult": 1.25, "accel_mult": 1.05},
			},
			"ship_overrides": {
				"friendly": [
					{"name": "HMS Imperator (SD(P))", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "honor_harrington"},
					{"name": "HMS Nike (SD(P))", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "alistair_mckeon"},
					{"name": "HMS Minotaur (CLAC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Hydra (CLAC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Roland (DD(P))", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Werewolf (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Talon (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Lance (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
				"hostile": [
					{"name": "RHNS Sovereign of Space (SD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "lester_tourville"},
					{"name": "RHNS DuQuesne (SD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "javier_giscard"},
					{"name": "RHNS Robespierre (SD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "RHNS Mars (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "RHNS Thunderbolt (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "RHNS Sword (BC)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "RHNS Conqueror (CA)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "RHNS Brilliance (CL)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "RHNS Bastogne (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz_mant1", "side": "friendly", "name": "Home Fleet Wall of Battle", "facing_deg": 0.0, "rect": {"x": -140.0, "y": -80.0, "w": 55.0, "h": 160.0}},
				{"id": "hz_mant1", "side": "hostile", "name": "RHN Operation Beatrice Wall", "facing_deg": 180.0, "rect": {"x": 105.0, "y": -85.0, "w": 65.0, "h": 170.0}},
			],
			"reinforcements": [
				{"id": "rf_mant_h1", "side": "hostile", "name": "RHN Second Fleet Reserve Wall", "pos": {"x": 145.0, "y": -135.0}, "trigger": "turn", "trigger_turn": 4, "ships": ["astra", "mars_b", "sword"]},
				{"id": "rf_mant_f1", "side": "friendly", "name": "Eighth Fleet Flank Division", "pos": {"x": -115.0, "y": 140.0}, "trigger": "turn", "trigger_turn": 5, "ships": ["medusa_sdp", "roland_ddp", "apollo"]},
			],
			"terrain": [
				{"id": "st_mant_f1", "kind": "station", "infra_kind": "fort", "owner_side": "friendly", "tier": 3, "name": "Manticore-A Orbital Bastion", "pos": {"x": -158.0, "y": -42.0}, "radius": 20.0, "sensor_range": 150.0},
				{"id": "st_mant_sy", "kind": "station", "infra_kind": "shipyard", "owner_side": "friendly", "name": "HMSS Hephaestus", "pos": {"x": -162.0, "y": 48.0}, "radius": 20.0, "sensor_range": 135.0},
				{"id": "st_mant_jct", "kind": "station", "infra_kind": "station", "owner_side": "friendly", "name": "Manticore Junction Terminus", "pos": {"x": -55.0, "y": -112.0}, "radius": 16.0, "sensor_range": 130.0},
				{"id": "ast_mant1", "kind": "asteroid", "name": "Outer Belt Shoals", "shape": "ellipse", "density": "light", "pos": {"x": 12.0, "y": 92.0}, "radius": 40.0, "radius_x": 58.0, "radius_y": 20.0, "rotation_deg": 12.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Smash Haven's Operation Beatrice Wall of Battle & defend Manticore",
			},
			"optional_objectives": [
				{"kind": "duel_commander", "target_id": "", "reward_req": 30, "commander_id": "lester_tourville", "label": "Force Admiral Lester Tourville's flagship RHNS Sovereign of Space out of action"},
			],
		},
		{
			"id": "drill_fresh_broadside",
			"category": "tutorial",
			"name": "Drill: Roll Ship & Fresh Broadside",
			"description": "Quick Play Tactical Drill 1 — HMS Prince Consort (CA) enters a 46-hex cruiser duel against PNS Conqueror (CL) with her port sidewall already battered (4/5 boxes lost). Roll Wedge: Port to shield the damaged port side, execute Swap Broadside (180° Fresh Sidewall) to swing your fresh starboard wall toward the enemy, then level your wedge and fire a starboard missile salvo to win the duel.",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": ["prince_consort"],
			"hostile_fleet": ["conqueror"],
			"ship_overrides": {
				"friendly": [
					{"name": "HMS Prince Consort (CA)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "", "sidewall_lost": {"port": 4}},
				],
				"hostile": [
					{"name": "PNS Conqueror (CL)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz_drill1", "side": "friendly", "name": "RMN Damaged Port Approach", "facing_deg": 90.0, "rect": {"x": -33.0, "y": -10.0, "w": 20.0, "h": 20.0}},
				{"id": "hz_drill1", "side": "hostile", "name": "PRN Cruiser Contact", "facing_deg": 180.0, "rect": {"x": 13.0, "y": -10.0, "w": 20.0, "h": 20.0}},
			],
			"reinforcements": [],
			"terrain": [],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Defeat or force the surrender of PNS Conqueror",
			},
			"optional_objectives": [],
			"guided_steps": [
				{
					"id": "roll_port",
					"title": "Roll Wedge: Port",
					"hint": "Right-click HMS Prince Consort -> Wedge -> Port to shield damaged port SW.",
					"check": "wedge_rolled_port",
				},
				{
					"id": "swap_broadside",
					"title": "Swap Broadside (180° Fresh Sidewall)",
					"hint": "Right-click -> Swap Broadside (180° Fresh Sidewall) to turn fresh stbd wall.",
					"check": "swap_broadside_ordered",
				},
				{
					"id": "fire_starboard",
					"title": "Wedge: Level & fire starboard salvo",
					"hint": "Set Wedge: Level, execute turn, and fire a starboard missile salvo.",
					"check": "starboard_salvo_fired",
				},
				{
					"id": "win_duel",
					"title": "Win the cruiser duel",
					"hint": "Press your fresh starboard broadside advantage to defeat PNS Conqueror.",
					"check": "defeat_enemies",
				},
			],
		},
		{
			"id": "drill_qship_ambush",
			"category": "tutorial",
			"name": "Drill: Wayfarer Q-Ship & Hidden LACs",
			"description": "Quick Play Tactical Drill 2 — HMAMC Wayfarer cruises disguised as lone merchantman MV Wayfarer with 2 concealed LAC squadrons sealed behind false hull panels while a 3-ship pirate pack closes from 36 hexes to board. Bait the lead raider inside 22 hexes (stay >8 hexes!), Unmask Q-Ship for Surprise Alpha (-2 MQL, +25% dmg, Crew Shock), scramble your hidden LACs, and crush the raiders.",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": ["wayfarer_q"],
			"hostile_fleet": ["telmach", "cheslav", "gryf"],
			"ship_overrides": {
				"friendly": [
					{"name": "HMAMC Wayfarer (Q-Ship)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
				"hostile": [
					{"name": "PSN Reaver (CA)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PSN Cutlass (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PSN Jackal (FG)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz_drill2", "side": "friendly", "name": "Wayfarer Merchant Lane", "facing_deg": 0.0, "rect": {"x": -28.0, "y": -10.0, "w": 20.0, "h": 20.0}},
				{"id": "hz_drill2", "side": "hostile", "name": "Pirate Raider Pack", "facing_deg": 180.0, "rect": {"x": 8.0, "y": -18.0, "w": 20.0, "h": 36.0}},
			],
			"reinforcements": [],
			"terrain": [],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Destroy or rout the pirate raider pack",
			},
			"optional_objectives": [],
			"guided_steps": [
				{
					"id": "bait_22",
					"title": "Hold disguise & bait lead pirate < 22 hx",
					"hint": "Hold fire while disguised until lead raider closes inside 22 hx (stay >8 hx).",
					"check": "qship_bait_close_22",
				},
				{
					"id": "unmask_surprise",
					"title": "Unmask Q-Ship for Surprise Alpha",
					"hint": "Click Unmask Q-Ship (-2 MQL, +25% dmg, Crew Shock) before close-scan blow.",
					"check": "qship_unmasked_surprise",
				},
				{
					"id": "scramble_lacs",
					"title": "Scramble concealed LAC squadrons",
					"hint": "Click Launch LACs in carrier controls to scramble Wayfarer's 2 hidden wings.",
					"check": "qship_lac_launched",
				},
				{
					"id": "alpha_win",
					"title": "Fire alpha salvo & defeat pirates",
					"hint": "Fire your Surprise Alpha salvo and finish off all three pirate raiders.",
					"check": "qship_alpha_salvo_and_win",
				},
			],
		},
		{
			"id": "drill_terrain_ambush",
			"category": "tutorial",
			"name": "Drill: Nebula & Asteroid LOS Ambush",
			"description": "Quick Play Tactical Drill 3 — Learn how nebulae and dense asteroid fields shape naval combat. An RMN patrol (HMS Courageous CL, HMS Falcon DD) hunts a hidden Havenite cruiser force across a dense dust veil and flanking rocky shoals. Use cover to mask your approach, spot the ambushers, and win the engagement.",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": true,
			"friendly_fleet": ["courageous", "falcon"],
			"hostile_fleet": ["conqueror", "brilliance"],
			"ship_overrides": {
				"friendly": [
					{"name": "HMS Courageous (CL)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Falcon (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
				"hostile": [
					{"name": "PNS Conqueror (CL)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Brilliance (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz_drill3", "side": "friendly", "name": "Western Patrol Entry", "facing_deg": 0.0, "rect": {"x": -105.0, "y": -24.0, "w": 28.0, "h": 48.0}},
				{"id": "hz_drill3", "side": "hostile", "name": "Eastern Cloud Ambush", "facing_deg": 180.0, "rect": {"x": 65.0, "y": -28.0, "w": 30.0, "h": 56.0}},
			],
			"reinforcements": [],
			"terrain": [
				{"id": "neb_d3", "kind": "nebula", "name": "Ion Veil", "shape": "ellipse", "density": "dense", "pos": {"x": 0.0, "y": -4.0}, "radius": 112.0, "radius_x": 96.0, "radius_y": 124.0, "rotation_deg": 0.0},
				{"id": "ast_d3", "kind": "asteroid", "name": "Ambush Shoals", "shape": "ellipse", "density": "dense", "pos": {"x": -14.0, "y": 64.0}, "radius": 95.0, "radius_x": 108.0, "radius_y": 52.0, "rotation_deg": -15.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Locate and defeat the Havenite patrol",
			},
			"optional_objectives": [],
			"guided_steps": [
				{
					"id": "use_cover",
					"title": "Use Nebula or Asteroid cover",
					"hint": "Move a ship inside the Ion Veil or Ambush Shoals to mask your approach.",
					"check": "terrain_cover_used",
				},
				{
					"id": "spot_patrol",
					"title": "Detect the Havenite patrol",
					"hint": "Push past the dust or send a sensor probe/ping to spot at least one enemy ship.",
					"check": "enemy_spotted_in_terrain",
				},
				{
					"id": "win_drill3",
					"title": "Defeat the enemy patrol",
					"hint": "Exploit your terrain ambush position to win the battle.",
					"check": "defeat_enemies",
				},
			],
		},
		{
			"id": "drill_layered_defense",
			"category": "tutorial",
			"name": "Drill: Layered Defense, EW & Laser Heads",
			"description": "Quick Play Tactical Drill 4 — Showcase of Honorverse missile warfare & layered defenses. HMS Star Knight (CA) and HMS Falcon (DD) face PNS Sword (CA) and PNS Bastogne (DD) at 50 hexes. Launch an EW Jammer salvo, watch proportional multi-CM volleys with smoke plumes intercept incoming salvos, see laser-cluster PD beams lance at vampires, and strike home with standoff bomb-pumped X-ray laser warheads.",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": ["star_knight", "falcon"],
			"hostile_fleet": ["sword", "bastogne"],
			"ship_overrides": {
				"friendly": [
					{"name": "HMS Star Knight (CA)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Falcon (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
				"hostile": [
					{"name": "PNS Sword (CA)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Bastogne (DD)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz_drill4", "side": "friendly", "name": "RMN Missile Line", "facing_deg": 0.0, "rect": {"x": -38.0, "y": -18.0, "w": 22.0, "h": 36.0}},
				{"id": "hz_drill4", "side": "hostile", "name": "PRN Missile Squadron", "facing_deg": 180.0, "rect": {"x": 16.0, "y": -18.0, "w": 22.0, "h": 36.0}},
			],
			"reinforcements": [],
			"terrain": [],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Win the layered missile & EW exchange",
			},
			"optional_objectives": [],
			"guided_steps": [
				{
					"id": "ew_salvo",
					"title": "Fire an EW Jammer salvo",
					"hint": "Right-click an enemy ship -> Launch EW / Jammer Salvo (or pick EW in Missiles).",
					"check": "drill_ew_fired",
				},
				{
					"id": "cm_volley",
					"title": "Intercept with Countermissiles",
					"hint": "Execute a turn so incoming salvos trigger multi-CM intercept volleys.",
					"check": "drill_cm_intercepted",
				},
				{
					"id": "pd_or_lh",
					"title": "Trigger Laser-Cluster PD or Laser Heads",
					"hint": "Watch friendly PD laser beams engage or fire missiles for standoff X-ray strikes.",
					"check": "drill_pd_or_laser_head",
				},
				{
					"id": "win_drill4",
					"title": "Win the missile duel",
					"hint": "Use layered defenses and EW jamming to destroy or rout the Havenite squadron.",
					"check": "defeat_enemies",
				},
			],
		},
		{
			"id": "asset_inspection_gallery",
			"category": "tutorial",
			"name": "3D Asset Inspection Gallery (All 52 Models)",
			"description": "Build 357 QA & Visual Review Gallery — All 52 real-time 3D .glb assets arranged in clean, labeled grid rows: Rows 1–6 display all 6 major navies (RMN Manticore, RHN Haven, IAN Andermani, SCN Silesia, GSN Grayson, SLN Solarian) across all 7 hull classes (Escort, Cruiser, Battlecruiser, Waller, Podnought, CLAC, LAC); Row 7 displays Pirate raiders, Pirate Station, Civilian Merchant, and Missile Platform; Row 8 displays all 4 Orbital Stations (Station, Depot, Shipyard, Orbital Fort). Zoom, pan, or order longitudinal wedge rolls to inspect any model.",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"gravitic_pulse": true,
			"friendly_fleet": [
				"falcon", "apollo", "star_knight", "reliant", "medusa_sdp", "minotaur_clac", "falcon",
				"falcon", "apollo", "star_knight", "reliant", "medusa_sdp", "minotaur_clac", "falcon",
				"falcon", "apollo", "star_knight", "reliant", "medusa_sdp", "minotaur_clac", "falcon",
				"falcon", "apollo", "star_knight", "reliant", "medusa_sdp", "minotaur_clac", "falcon",
				"falcon", "apollo", "star_knight", "reliant", "medusa_sdp", "minotaur_clac", "falcon",
				"falcon", "apollo", "star_knight", "reliant", "medusa_sdp", "minotaur_clac", "falcon",
				"gryf", "liberator", "telmach", "medusa_sdp", "starhauler", "falcon",
			],
			"hostile_fleet": ["starhauler"],
			"ship_overrides": {
				"friendly": [
					{"name": "RMN Escort (DD)", "faction_override": "manticore", "tier_override": "escort", "pos": {"x": -120.0, "y": -112.0}, "facing_deg": 0.0},
					{"name": "RMN Cruiser (CA/CL)", "faction_override": "manticore", "tier_override": "cruiser", "pos": {"x": -80.0, "y": -112.0}, "facing_deg": 0.0},
					{"name": "RMN Battlecruiser (BC)", "faction_override": "manticore", "tier_override": "battlecruiser", "pos": {"x": -40.0, "y": -112.0}, "facing_deg": 0.0},
					{"name": "RMN Waller (SD)", "faction_override": "manticore", "tier_override": "waller", "pos": {"x": 0.0, "y": -112.0}, "facing_deg": 0.0},
					{"name": "RMN Podnought (SD(P))", "faction_override": "manticore", "tier_override": "podnought", "pos": {"x": 40.0, "y": -112.0}, "facing_deg": 0.0},
					{"name": "RMN CLAC Carrier", "faction_override": "manticore", "tier_override": "clac", "pos": {"x": 80.0, "y": -112.0}, "facing_deg": 0.0},
					{"name": "RMN LAC Wing", "faction_override": "manticore", "tier_override": "lac", "pos": {"x": 120.0, "y": -112.0}, "facing_deg": 0.0},
					{"name": "RHN Escort (DD)", "faction_override": "haven", "tier_override": "escort", "pos": {"x": -120.0, "y": -80.0}, "facing_deg": 0.0},
					{"name": "RHN Cruiser (CA/CL)", "faction_override": "haven", "tier_override": "cruiser", "pos": {"x": -80.0, "y": -80.0}, "facing_deg": 0.0},
					{"name": "RHN Battlecruiser (BC)", "faction_override": "haven", "tier_override": "battlecruiser", "pos": {"x": -40.0, "y": -80.0}, "facing_deg": 0.0},
					{"name": "RHN Waller (SD)", "faction_override": "haven", "tier_override": "waller", "pos": {"x": 0.0, "y": -80.0}, "facing_deg": 0.0},
					{"name": "RHN Podnought (SD(P))", "faction_override": "haven", "tier_override": "podnought", "pos": {"x": 40.0, "y": -80.0}, "facing_deg": 0.0},
					{"name": "RHN CLAC Carrier", "faction_override": "haven", "tier_override": "clac", "pos": {"x": 80.0, "y": -80.0}, "facing_deg": 0.0},
					{"name": "RHN LAC Wing", "faction_override": "haven", "tier_override": "lac", "pos": {"x": 120.0, "y": -80.0}, "facing_deg": 0.0},
					{"name": "IAN Escort (DD)", "faction_override": "andermani", "tier_override": "escort", "pos": {"x": -120.0, "y": -48.0}, "facing_deg": 0.0},
					{"name": "IAN Cruiser (CA/CL)", "faction_override": "andermani", "tier_override": "cruiser", "pos": {"x": -80.0, "y": -48.0}, "facing_deg": 0.0},
					{"name": "IAN Battlecruiser (BC)", "faction_override": "andermani", "tier_override": "battlecruiser", "pos": {"x": -40.0, "y": -48.0}, "facing_deg": 0.0},
					{"name": "IAN Waller (SD)", "faction_override": "andermani", "tier_override": "waller", "pos": {"x": 0.0, "y": -48.0}, "facing_deg": 0.0},
					{"name": "IAN Podnought (SD(P))", "faction_override": "andermani", "tier_override": "podnought", "pos": {"x": 40.0, "y": -48.0}, "facing_deg": 0.0},
					{"name": "IAN CLAC Carrier", "faction_override": "andermani", "tier_override": "clac", "pos": {"x": 80.0, "y": -48.0}, "facing_deg": 0.0},
					{"name": "IAN LAC Wing", "faction_override": "andermani", "tier_override": "lac", "pos": {"x": 120.0, "y": -48.0}, "facing_deg": 0.0},
					{"name": "SCN Escort (DD)", "faction_override": "silesia", "tier_override": "escort", "pos": {"x": -120.0, "y": -16.0}, "facing_deg": 0.0},
					{"name": "SCN Cruiser (CA/CL)", "faction_override": "silesia", "tier_override": "cruiser", "pos": {"x": -80.0, "y": -16.0}, "facing_deg": 0.0},
					{"name": "SCN Battlecruiser (BC)", "faction_override": "silesia", "tier_override": "battlecruiser", "pos": {"x": -40.0, "y": -16.0}, "facing_deg": 0.0},
					{"name": "SCN Waller (SD)", "faction_override": "silesia", "tier_override": "waller", "pos": {"x": 0.0, "y": -16.0}, "facing_deg": 0.0},
					{"name": "SCN Podnought (SD(P))", "faction_override": "silesia", "tier_override": "podnought", "pos": {"x": 40.0, "y": -16.0}, "facing_deg": 0.0},
					{"name": "SCN CLAC Carrier", "faction_override": "silesia", "tier_override": "clac", "pos": {"x": 80.0, "y": -16.0}, "facing_deg": 0.0},
					{"name": "SCN LAC Wing", "faction_override": "silesia", "tier_override": "lac", "pos": {"x": 120.0, "y": -16.0}, "facing_deg": 0.0},
					{"name": "GSN Escort (DD)", "faction_override": "grayson", "tier_override": "escort", "pos": {"x": -120.0, "y": 16.0}, "facing_deg": 0.0},
					{"name": "GSN Cruiser (CA/CL)", "faction_override": "grayson", "tier_override": "cruiser", "pos": {"x": -80.0, "y": 16.0}, "facing_deg": 0.0},
					{"name": "GSN Battlecruiser (BC)", "faction_override": "grayson", "tier_override": "battlecruiser", "pos": {"x": -40.0, "y": 16.0}, "facing_deg": 0.0},
					{"name": "GSN Waller (SD)", "faction_override": "grayson", "tier_override": "waller", "pos": {"x": 0.0, "y": 16.0}, "facing_deg": 0.0},
					{"name": "GSN Podnought (SD(P))", "faction_override": "grayson", "tier_override": "podnought", "pos": {"x": 40.0, "y": 16.0}, "facing_deg": 0.0},
					{"name": "GSN CLAC Carrier", "faction_override": "grayson", "tier_override": "clac", "pos": {"x": 80.0, "y": 16.0}, "facing_deg": 0.0},
					{"name": "GSN LAC Wing", "faction_override": "grayson", "tier_override": "lac", "pos": {"x": 120.0, "y": 16.0}, "facing_deg": 0.0},
					{"name": "SLN Escort (DD)", "faction_override": "solarian", "tier_override": "escort", "pos": {"x": -120.0, "y": 48.0}, "facing_deg": 0.0},
					{"name": "SLN Cruiser (CA/CL)", "faction_override": "solarian", "tier_override": "cruiser", "pos": {"x": -80.0, "y": 48.0}, "facing_deg": 0.0},
					{"name": "SLN Battlecruiser (BC)", "faction_override": "solarian", "tier_override": "battlecruiser", "pos": {"x": -40.0, "y": 48.0}, "facing_deg": 0.0},
					{"name": "SLN Waller (SD)", "faction_override": "solarian", "tier_override": "waller", "pos": {"x": 0.0, "y": 48.0}, "facing_deg": 0.0},
					{"name": "SLN Podnought (SD(P))", "faction_override": "solarian", "tier_override": "podnought", "pos": {"x": 40.0, "y": 48.0}, "facing_deg": 0.0},
					{"name": "SLN CLAC Carrier", "faction_override": "solarian", "tier_override": "clac", "pos": {"x": 80.0, "y": 48.0}, "facing_deg": 0.0},
					{"name": "SLN LAC Wing", "faction_override": "solarian", "tier_override": "lac", "pos": {"x": 120.0, "y": 48.0}, "facing_deg": 0.0},
					{"name": "Pirate Escort (DD)", "faction_override": "pirates", "tier_override": "escort", "pos": {"x": -100.0, "y": 80.0}, "facing_deg": 0.0},
					{"name": "Pirate Cruiser (CL/CA)", "faction_override": "pirates", "tier_override": "cruiser", "pos": {"x": -60.0, "y": 80.0}, "facing_deg": 0.0},
					{"name": "Pirate Battlecruiser (BC)", "faction_override": "pirates", "tier_override": "battlecruiser", "pos": {"x": -20.0, "y": 80.0}, "facing_deg": 0.0},
					{"name": "Pirate Base Station", "faction_override": "pirates", "tier_override": "station", "pos": {"x": 20.0, "y": 80.0}, "facing_deg": 0.0},
					{"name": "Civilian Merchantman", "faction_override": "misc", "tier_override": "merchant", "pos": {"x": 60.0, "y": 80.0}, "facing_deg": 0.0},
					{"name": "Orbital Missile Platform", "faction_override": "misc", "tier_override": "platform", "pos": {"x": 100.0, "y": 80.0}, "facing_deg": 0.0},
				],
				"hostile": [
					{"name": "MV Target Drone (Unarmed)", "pos": {"x": 260.0, "y": 0.0}, "facing_deg": 180.0},
				],
			},
			"zones": [
				{"id": "fz_gallery", "side": "friendly", "name": "3D Asset Inspection Gallery", "facing_deg": 0.0, "rect": {"x": -145.0, "y": -135.0, "w": 290.0, "h": 270.0}},
				{"id": "hz_gallery", "side": "hostile", "name": "Distant Target Drone", "facing_deg": 180.0, "rect": {"x": 240.0, "y": -25.0, "w": 40.0, "h": 50.0}},
			],
			"starting_satellites": [
				{"side": "friendly", "role": "GP Gallery Buoy W", "tier": 2, "gravitic_pulse": true, "pos": Vector2(-120.0, 0.0)},
				{"side": "friendly", "role": "GP Gallery Buoy C", "tier": 2, "gravitic_pulse": true, "pos": Vector2(0.0, 0.0)},
				{"side": "friendly", "role": "GP Gallery Buoy E", "tier": 2, "gravitic_pulse": true, "pos": Vector2(180.0, 0.0)},
			],
			"reinforcements": [],
			"terrain": [
				{"id": "st_gal_station", "kind": "station", "infra_kind": "station", "owner_side": "friendly", "name": "Orbital Station", "pos": {"x": -75.0, "y": 112.0}, "radius": 16.0, "sensor_range": 140.0},
				{"id": "st_gal_depot", "kind": "station", "infra_kind": "depot", "owner_side": "friendly", "name": "Fleet Supply Depot", "pos": {"x": -25.0, "y": 112.0}, "radius": 16.0, "sensor_range": 140.0},
				{"id": "st_gal_shipyard", "kind": "station", "infra_kind": "shipyard", "owner_side": "friendly", "name": "Orbital Shipyard", "pos": {"x": 25.0, "y": 112.0}, "radius": 16.0, "sensor_range": 140.0},
				{"id": "st_gal_fort", "kind": "station", "infra_kind": "fort", "owner_side": "friendly", "tier": 2, "name": "Orbital Defense Fort", "pos": {"x": 75.0, "y": 112.0}, "radius": 16.0, "sensor_range": 140.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
				"label": "Inspect all 52 3D ship & station models (or destroy distant Target Drone to exit)",
			},
			"optional_objectives": [],
		},
	]


# ---------- Save / Load / Delete User Scenarios (user://scenarios/*.json) ----------

static func save_scenario(sc: Dictionary) -> String:
	var copy: Dictionary = sc.duplicate(true)
	copy["builtin"] = false
	var sid := slugify(str(copy.get("name", copy.get("id", "custom_scenario"))))
	copy["id"] = sid
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(USER_DIR))
	var path := "%s/%s.json" % [USER_DIR, sid]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(JSON.stringify(copy, "  "))
	f.close()
	return path


static func delete_user_scenario(sid: String) -> bool:
	var clean_id := slugify(sid)
	var path := "%s/%s.json" % [USER_DIR, clean_id]
	if FileAccess.file_exists(path):
		return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK
	var raw_path := "%s/%s.json" % [USER_DIR, sid]
	if FileAccess.file_exists(raw_path):
		return DirAccess.remove_absolute(ProjectSettings.globalize_path(raw_path)) == OK
	return false


static func load_all_scenarios() -> Array:
	var by_id := {}
	var order: Array[String] = []
	for b in builtin_scenarios():
		var bid := str(b["id"])
		by_id[bid] = b
		order.append(bid)
	for s_raw in ShowcaseDirectorType.builtin_showcase_scenarios():
		var s: Dictionary = s_raw as Dictionary
		var sid := str(s["id"])
		by_id[sid] = s
		order.append(sid)
	var dir := DirAccess.open(USER_DIR)
	if dir != null:
		var files := dir.get_files()
		files.sort()
		for fname in files:
			if not fname.ends_with(".json"):
				continue
			var f := FileAccess.open("%s/%s" % [USER_DIR, fname], FileAccess.READ)
			if f == null:
				continue
			var parsed = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(parsed) == TYPE_DICTIONARY and parsed.has("name"):
				var cid := str(parsed.get("id", slugify(fname.trim_suffix(".json"))))
				parsed["id"] = cid
				parsed["builtin"] = false
				if not by_id.has(cid):
					order.append(cid)
				by_id[cid] = parsed
	var out: Array = []
	for id_k in order:
		out.append(by_id[id_k])
	return out


# ---------- Pure Multi-Zone Deployment & Elliptical Terrain Geometry ----------

static func zone_rect(z: Dictionary) -> Rect2:
	var r: Dictionary = z.get("rect", {})
	return Rect2(float(r.get("x", 0.0)), float(r.get("y", 0.0)), maxf(8.0, float(r.get("w", 40.0))), maxf(8.0, float(r.get("h", 40.0))))


static func zones_for_side(sc: Dictionary, side: String) -> Array:
	var out: Array = []
	for z in sc.get("zones", []):
		if str(z.get("side", "")) == side:
			out.append(z)
	return out


static func contains_any_zone(point: Vector2, zones: Array) -> bool:
	for z in zones:
		if zone_rect(z).has_point(point):
			return true
	return false


static func clamp_to_nearest_zone(point: Vector2, zones: Array) -> Vector2:
	if zones.is_empty():
		return point
	var best_p := point
	var best_d := INF
	for z in zones:
		var rect := zone_rect(z)
		var max_x := maxf(rect.position.x, rect.end.x - 0.01)
		var max_y := maxf(rect.position.y, rect.end.y - 0.01)
		var clamped := Vector2(clampf(point.x, rect.position.x, max_x), clampf(point.y, rect.position.y, max_y))
		var d := point.distance_squared_to(clamped)
		if d < best_d:
			best_d = d
			best_p = clamped
	return best_p


static func distribute_positions(count: int, zones: Array, spacing: float = 8.0) -> Array:
	var out: Array = []
	if count <= 0 or zones.is_empty():
		return out
	var buckets: Array = []
	for _i in range(zones.size()):
		buckets.append([])
	for idx in range(count):
		(buckets[idx % zones.size()] as Array).append(idx)
	out.resize(count)
	for zi in range(zones.size()):
		var rect := zone_rect(zones[zi])
		var members: Array = buckets[zi]
		var center := rect.get_center()
		var n_m := members.size()
		for k in range(n_m):
			var off_y := (float(k) - float(n_m - 1) / 2.0) * minf(spacing, maxf(4.0, (rect.size.y - 8.0) / float(maxi(1, n_m))))
			var pos := Vector2(center.x, clampf(center.y + off_y, rect.position.y + 4.0, rect.end.y - 4.0))
			out[int(members[k])] = {"pos": pos, "zone_idx": zi}
	return out


static func terrain_radii(t_item: Dictionary) -> Vector2:
	var base_r := clampf(float(t_item.get("radius", 24.0)), TERRAIN_MIN_RADIUS, TERRAIN_MAX_RADIUS)
	if str(t_item.get("shape", "circle")) == "ellipse":
		var rx := clampf(float(t_item.get("radius_x", base_r * 1.6)), TERRAIN_MIN_RADIUS, TERRAIN_MAX_RADIUS)
		var ry := clampf(float(t_item.get("radius_y", base_r * 0.65)), TERRAIN_MIN_RADIUS, TERRAIN_MAX_RADIUS)
		return Vector2(rx, ry)
	return Vector2(base_r, base_r)


static func terrain_sensor_mult(kind: String, density: String) -> float:
	if kind == "nebula":
		match density:
			"light": return 0.60
			"dense": return 0.25
		return 0.40
	if kind == "asteroid":
		match density:
			"light": return 0.72
			"dense": return 0.38
		return 0.55
	return 1.0


static func terrain_mql_penalty(kind: String, density: String) -> int:
	if kind == "asteroid":
		match density:
			"light": return 1
			"dense": return 3
		return 2
	if kind == "nebula":
		match density:
			"light": return 0
			"dense": return 2
		return 1
	return 0


static func terrain_beam_accuracy_mult(kind: String, density: String) -> float:
	if kind == "nebula":
		match density:
			"light": return 0.85
			"dense": return 0.55
		return 0.72
	if kind == "asteroid":
		match density:
			"light": return 0.85
			"dense": return 0.50
		return 0.70
	return 1.0


static func point_in_circle(pt: Vector2, center: Vector2, radius: float) -> bool:
	return pt.distance_squared_to(center) <= radius * radius


static func segment_hits_circle(a: Vector2, b: Vector2, center: Vector2, radius: float) -> bool:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq < 0.0001:
		return point_in_circle(a, center, radius)
	var t := clampf((center - a).dot(ab) / len_sq, 0.0, 1.0)
	var closest := a + ab * t
	return closest.distance_squared_to(center) <= radius * radius


# Transform point/segment into unit-circle space of a rotated ellipse (works identically for circles!).
static func point_in_terrain(pt: Vector2, center: Vector2, radii: Vector2, rot_deg: float) -> bool:
	var local := (pt - center).rotated(-deg_to_rad(rot_deg))
	var nx := local.x / maxf(1.0, radii.x)
	var ny := local.y / maxf(1.0, radii.y)
	return nx * nx + ny * ny <= 1.0


static func segment_hits_terrain(a: Vector2, b: Vector2, center: Vector2, radii: Vector2, rot_deg: float) -> bool:
	var rad_rot := -deg_to_rad(rot_deg)
	var la := (a - center).rotated(rad_rot)
	var lb := (b - center).rotated(rad_rot)
	var ua := Vector2(la.x / maxf(1.0, radii.x), la.y / maxf(1.0, radii.y))
	var ub := Vector2(lb.x / maxf(1.0, radii.x), lb.y / maxf(1.0, radii.y))
	return segment_hits_circle(ua, ub, Vector2.ZERO, 1.0)


static func ellipse_points(center: Vector2, radii_px: Vector2, rot_deg: float, segments: int = 56) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var rot := deg_to_rad(rot_deg)
	for i in range(segments):
		var ang := TAU * float(i) / float(segments)
		var local := Vector2(cos(ang) * radii_px.x, sin(ang) * radii_px.y).rotated(rot)
		pts.append(center + local)
	return pts
