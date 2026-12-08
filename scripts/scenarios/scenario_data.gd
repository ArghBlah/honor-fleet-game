# Build 100: Set-piece scenario data, JSON save/load (user://scenarios/), built-in scenarios,
# and pure multi-zone deployment geometry helpers. No scene dependencies so it tests headlessly.
class_name ScenarioData
extends RefCounted

const USER_DIR := "user://scenarios"

const OBJECTIVE_KINDS := [
	["defeat_enemies", "Defeat Enemy Fleet"],
	["escort_vip", "Escort VIP to Station"],
	["hold_zone", "Hold Jump Point for X Turns"],
	["rescue_extract", "Rescue Crippled Crew & Extract"],
	["duel_commander", "Duel Named Enemy Commander"],
	["investigate_neutral", "Investigate Suspicious Neutral Ship"],
]

const TRADER_ROLES := ["neutral", "vip", "suspicious"]
const SUSPICIOUS_TRUTHS := ["random", "smuggler", "pirate", "innocent"]


static func objective_label(kind: String) -> String:
	for row in OBJECTIVE_KINDS:
		if str(row[0]) == kind:
			return str(row[1])
	return kind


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
		"zones": [
			{"id": "fz1", "side": "friendly", "name": "Friendly Zone 1", "rect": {"x": -40.0, "y": -55.0, "w": 60.0, "h": 110.0}},
			{"id": "hz1", "side": "hostile", "name": "Hostile Zone 1", "rect": {"x": 180.0, "y": -55.0, "w": 60.0, "h": 110.0}},
		],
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


# ---------- Built-in Starter Set-Piece Scenarios ----------

static func builtin_scenarios() -> Array:
	return [
		{
			"id": "convoy_meridian",
			"name": "Convoy Run to Station Meridian",
			"description": "Escort VIP freighter MS Meridian Star through a contested asteroid belt to Neutral Station Meridian. Optional: investigate a suspicious neutral vessel operating near the gas pocket.",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": [],
			"hostile_fleet": [],
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "Escort Vanguard", "rect": {"x": -35.0, "y": -55.0, "w": 55.0, "h": 110.0}},
				{"id": "hz1", "side": "hostile", "name": "Raider Ambush North", "rect": {"x": 140.0, "y": -105.0, "w": 65.0, "h": 65.0}},
				{"id": "hz2", "side": "hostile", "name": "Raider Ambush South", "rect": {"x": 155.0, "y": 40.0, "w": 65.0, "h": 65.0}},
			],
			"terrain": [
				{"id": "ast1", "kind": "asteroid", "name": "Meridian Shoals", "pos": {"x": 95.0, "y": -25.0}, "radius": 26.0},
				{"id": "neb1", "kind": "nebula", "name": "Amber Dust Pocket", "pos": {"x": 115.0, "y": 55.0}, "radius": 32.0},
				{"id": "st1", "kind": "station", "name": "Station Meridian", "pos": {"x": 225.0, "y": -10.0}, "radius": 14.0},
				{"id": "mf1", "kind": "minefield", "side": "hostile", "pos": {"x": 150.0, "y": -12.0}, "pods": 6},
			],
			"traders": [
				{
					"id": "tr_vip", "name": "MS Meridian Star (VIP)", "role": "vip", "suspicious_truth": "innocent",
					"speed": 1.05,
					"waypoints": [{"x": 5.0, "y": -5.0}, {"x": 115.0, "y": -8.0}, {"x": 225.0, "y": -10.0}],
				},
				{
					"id": "tr_sus", "name": "MV Kestrel Drift", "role": "suspicious", "suspicious_truth": "random",
					"speed": 0.65,
					"waypoints": [{"x": 85.0, "y": 60.0}, {"x": 140.0, "y": 45.0}, {"x": 95.0, "y": 25.0}],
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
			"description": "Defend Hyper Limit Alpha for 5 consecutive turns against a two-pronged Havenite assault. Friendly forces can deploy across two flanking picket zones with pre-laid defensive mines.",
			"builtin": true,
			"stakes": "must_hold",
			"hidden_enemies": false,
			"friendly_fleet": [],
			"hostile_fleet": [],
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "Jump Picket North", "rect": {"x": -10.0, "y": -75.0, "w": 55.0, "h": 55.0}},
				{"id": "fz2", "side": "friendly", "name": "Jump Picket South", "rect": {"x": -10.0, "y": 20.0, "w": 55.0, "h": 55.0}},
				{"id": "hz1", "side": "hostile", "name": "Assault Wing Alpha", "rect": {"x": 175.0, "y": -90.0, "w": 60.0, "h": 70.0}},
				{"id": "hz2", "side": "hostile", "name": "Assault Wing Beta", "rect": {"x": 175.0, "y": 20.0, "w": 60.0, "h": 70.0}},
			],
			"terrain": [
				{"id": "jp1", "kind": "jump_point", "name": "Hyper Limit Alpha", "pos": {"x": 65.0, "y": 0.0}, "radius": 28.0},
				{"id": "ast1", "kind": "asteroid", "name": "Inner Belt", "pos": {"x": 115.0, "y": -45.0}, "radius": 22.0},
				{"id": "mf1", "kind": "minefield", "side": "friendly", "pos": {"x": 100.0, "y": 22.0}, "pods": 6},
			],
			"traders": [
				{
					"id": "tr_neut", "name": "MV Free Trader", "role": "neutral", "suspicious_truth": "innocent",
					"speed": 0.75,
					"waypoints": [{"x": 55.0, "y": -95.0}, {"x": 65.0, "y": 0.0}, {"x": 55.0, "y": 95.0}],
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
			"description": "HMS Valiant lies crippled near an asteroid shoal. Close within 20 hexes to board and evacuate her surviving crew, then withdraw the rescuing ship safely off the battle map!",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": [],
			"hostile_fleet": [],
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "Rescue Task Force", "rect": {"x": -45.0, "y": -50.0, "w": 55.0, "h": 100.0}},
				{"id": "hz1", "side": "hostile", "name": "Enemy Blockade", "rect": {"x": 165.0, "y": -60.0, "w": 60.0, "h": 120.0}},
			],
			"terrain": [
				{"id": "ast1", "kind": "asteroid", "name": "Valiant Shoal", "pos": {"x": 75.0, "y": -15.0}, "radius": 24.0},
				{"id": "neb1", "kind": "nebula", "name": "Ion Veil", "pos": {"x": 120.0, "y": 35.0}, "radius": 30.0},
			],
			"traders": [],
			"crippled_ships": [
				{"id": "crp1", "name": "HMS Valiant (Crippled)", "pos": {"x": 92.0, "y": 14.0}, "crew_count": 145},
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
			"description": "Legendary commander Alistair Mercer commands the enemy flagship hidden behind the Veil Nebula. Hunt down and destroy or force the surrender of his flagship.",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": true,
			"friendly_fleet": [],
			"hostile_fleet": [],
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "Hunter-Killer West", "rect": {"x": -40.0, "y": -60.0, "w": 55.0, "h": 120.0}},
				{"id": "hz1", "side": "hostile", "name": "Mercer's Flag Group", "rect": {"x": 165.0, "y": -55.0, "w": 60.0, "h": 110.0}},
			],
			"terrain": [
				{"id": "neb1", "kind": "nebula", "name": "The Veil Nebula", "pos": {"x": 95.0, "y": 0.0}, "radius": 44.0},
				{"id": "st1", "kind": "station", "name": "Listening Post Nine", "pos": {"x": 45.0, "y": -75.0}, "radius": 12.0},
			],
			"traders": [],
			"crippled_ships": [],
			"primary_objective": {
				"kind": "duel_commander", "target_id": "", "turns_needed": 1, "commander_id": "iron_duke",
				"label": "Defeat Legendary Commander Alistair Mercer",
			},
			"optional_objectives": [],
		},
	]


# ---------- Save / Load User Scenarios (user://scenarios/*.json) ----------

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
	var path := "%s/%s.json" % [USER_DIR, sid]
	if FileAccess.file_exists(path):
		return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK
	return false


static func load_all_scenarios() -> Array:
	var by_id := {}
	var order: Array[String] = []
	for b in builtin_scenarios():
		var bid := str(b["id"])
		by_id[bid] = b
		order.append(bid)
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


# ---------- Pure Multi-Zone Deployment Geometry Helpers ----------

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
		var clamped := Vector2(clampf(point.x, rect.position.x, rect.end.x), clampf(point.y, rect.position.y, rect.end.y))
		var d := point.distance_squared_to(clamped)
		if d < best_d:
			best_d = d
			best_p = clamped
	return best_p


# Distribute `count` ships evenly across all zones for a side (avoiding clumping into one spot).
# Returns Array of {"pos": Vector2, "zone_idx": int}.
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
