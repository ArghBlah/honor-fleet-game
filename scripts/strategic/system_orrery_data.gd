# Build 127 (Phase 3 — Star System View: Strategic Orbital Orrery).
# Pure RefCounted deterministic orbital data generator — zero SceneTree/Control dependencies.
class_name SystemOrreryData
extends RefCounted

const SensorNetSystemType = preload("res://scripts/strategic/sensor_net_system.gd")
const FogOfWarType = preload("res://scripts/strategic/fog_of_war.gd")

const HYPER_LIMIT_RADIUS := 360.0
const HYPER_LIMIT_BINARY_RADIUS := 388.0
const INNER_ORBIT_MIN := 72.0
const OUTER_ORBIT_MAX := 302.0

const PLANET_TYPE_COLORS := {
	"terran": Color(0.28, 0.72, 0.92, 1.0),
	"ocean": Color(0.20, 0.56, 0.96, 1.0),
	"alpine": Color(0.56, 0.80, 0.94, 1.0),
	"arid": Color(0.84, 0.62, 0.36, 1.0),
	"rocky": Color(0.62, 0.58, 0.54, 1.0),
	"ice": Color(0.74, 0.88, 0.98, 1.0),
	"gas_giant": Color(0.86, 0.68, 0.44, 1.0),
	"ice_giant": Color(0.46, 0.78, 0.86, 1.0),
}

const PLANET_TYPE_LABELS := {
	"terran": "Terran World",
	"ocean": "Oceanic World",
	"alpine": "Alpine Terran",
	"arid": "Arid World",
	"rocky": "Barren Rocky",
	"ice": "Cryogenic World",
	"gas_giant": "Gas Giant",
	"ice_giant": "Ice Giant",
}

const STAR_SPECTRAL_POOL := [
	{"spectral": "G0V", "color": Color(1.00, 0.95, 0.78, 1.0), "radius": 24.0},
	{"spectral": "G2V", "color": Color(1.00, 0.92, 0.68, 1.0), "radius": 22.0},
	{"spectral": "F8V", "color": Color(0.95, 0.97, 1.00, 1.0), "radius": 25.0},
	{"spectral": "K1V", "color": Color(1.00, 0.78, 0.48, 1.0), "radius": 20.0},
	{"spectral": "K4V", "color": Color(0.98, 0.66, 0.38, 1.0), "radius": 19.0},
	{"spectral": "M1V", "color": Color(0.96, 0.48, 0.34, 1.0), "radius": 16.0},
	{"spectral": "A7V", "color": Color(0.82, 0.90, 1.00, 1.0), "radius": 26.0},
]

const ROMAN_NUMERALS := ["I", "II", "III", "IV", "V", "VI", "VII"]

# Curated Honorverse orbital layouts for iconic systems.
const CURATED_SYSTEMS := {
	"manticore": {
		"stars": [
			{"name": "Manticore A", "spectral": "G0V", "color": Color(1.00, 0.94, 0.74, 1.0), "radius": 23.0, "offset": Vector2(-14.0, -4.0)},
			{"name": "Manticore B", "spectral": "G2V", "color": Color(1.00, 0.84, 0.56, 1.0), "radius": 17.0, "offset": Vector2(16.0, 5.0)},
		],
		"hyper_limit_lm": 22.8,
		"planets": [
			{"name": "Manticore (HMSS Hephaestus)", "type": "terran", "orbit_r": 112.0, "radius": 9.5, "moons": 1, "habitable": true, "primary": true},
			{"name": "Sphinx (HMSS Vulcan)", "type": "alpine", "orbit_r": 166.0, "radius": 8.8, "moons": 2, "habitable": true, "primary": false},
			{"name": "Gryphon (HMSS Weyland)", "type": "ice", "orbit_r": 224.0, "radius": 7.6, "moons": 1, "habitable": true, "primary": false},
			{"name": "Unicorn IV", "type": "gas_giant", "orbit_r": 318.0, "radius": 13.5, "moons": 3, "habitable": false, "primary": false, "ringed": true},
		],
		"belts": [
			{"name": "Unicorn Belt", "inner_r": 254.0, "outer_r": 292.0},
		],
	},
	"haven": {
		"stars": [
			{"name": "Haven", "spectral": "G5V", "color": Color(1.00, 0.88, 0.62, 1.0), "radius": 23.0, "offset": Vector2.ZERO},
		],
		"hyper_limit_lm": 19.4,
		"planets": [
			{"name": "Toulon", "type": "arid", "orbit_r": 86.0, "radius": 6.2, "moons": 0, "habitable": false, "primary": false},
			{"name": "Haven", "type": "terran", "orbit_r": 144.0, "radius": 9.6, "moons": 1, "habitable": true, "primary": true},
			{"name": "Danton", "type": "gas_giant", "orbit_r": 222.0, "radius": 13.0, "moons": 2, "habitable": false, "primary": false, "ringed": true},
			{"name": "Robespierre", "type": "ice_giant", "orbit_r": 286.0, "radius": 10.2, "moons": 1, "habitable": false, "primary": false},
		],
	},
	"grayson": {
		"stars": [
			{"name": "Yeltsin", "spectral": "G3V", "color": Color(1.00, 0.90, 0.66, 1.0), "radius": 22.0, "offset": Vector2.ZERO},
		],
		"hyper_limit_lm": 20.6,
		"planets": [
			{"name": "Grayson", "type": "terran", "orbit_r": 116.0, "radius": 8.8, "moons": 1, "habitable": true, "primary": true},
			{"name": "Yeltsin III", "type": "arid", "orbit_r": 182.0, "radius": 6.5, "moons": 0, "habitable": false, "primary": false},
			{"name": "Yeltsin IV", "type": "gas_giant", "orbit_r": 266.0, "radius": 12.8, "moons": 2, "habitable": false, "primary": false},
		],
	},
	"basilisk": {
		"stars": [
			{"name": "Basilisk", "spectral": "F9V", "color": Color(0.96, 0.96, 1.00, 1.0), "radius": 23.0, "offset": Vector2.ZERO},
		],
		"hyper_limit_lm": 21.5,
		"planets": [
			{"name": "Basilisk I", "type": "rocky", "orbit_r": 84.0, "radius": 5.5, "moons": 0, "habitable": false, "primary": false},
			{"name": "Medusa", "type": "terran", "orbit_r": 152.0, "radius": 8.6, "moons": 1, "habitable": true, "primary": true},
			{"name": "Basilisk III", "type": "ice_giant", "orbit_r": 248.0, "radius": 11.2, "moons": 2, "habitable": false, "primary": false},
		],
	},
	"new_berlin": {
		"stars": [
			{"name": "New Berlin", "spectral": "G1V", "color": Color(1.00, 0.93, 0.72, 1.0), "radius": 23.0, "offset": Vector2.ZERO},
		],
		"hyper_limit_lm": 20.2,
		"planets": [
			{"name": "New Berlin", "type": "terran", "orbit_r": 118.0, "radius": 9.4, "moons": 1, "habitable": true, "primary": true},
			{"name": "Potsdam Minor", "type": "alpine", "orbit_r": 186.0, "radius": 7.2, "moons": 1, "habitable": true, "primary": false},
			{"name": "Bismarck", "type": "gas_giant", "orbit_r": 274.0, "radius": 13.4, "moons": 3, "habitable": false, "primary": false, "ringed": true},
		],
	},
	"trevors_star": {
		"stars": [
			{"name": "Trevor's Star", "spectral": "K0V", "color": Color(1.00, 0.82, 0.54, 1.0), "radius": 21.0, "offset": Vector2.ZERO},
		],
		"hyper_limit_lm": 18.8,
		"planets": [
			{"name": "San Martin", "type": "terran", "orbit_r": 122.0, "radius": 9.0, "moons": 1, "habitable": true, "primary": true},
			{"name": "Trevor II", "type": "rocky", "orbit_r": 196.0, "radius": 6.4, "moons": 0, "habitable": false, "primary": false},
			{"name": "Trevor III", "type": "ice_giant", "orbit_r": 276.0, "radius": 11.0, "moons": 2, "habitable": false, "primary": false},
		],
	},
	"endicott": {
		"stars": [
			{"name": "Endicott", "spectral": "K1V", "color": Color(1.00, 0.80, 0.50, 1.0), "radius": 21.0, "offset": Vector2.ZERO},
		],
		"hyper_limit_lm": 19.2,
		"planets": [
			{"name": "Masada", "type": "arid", "orbit_r": 126.0, "radius": 8.4, "moons": 1, "habitable": true, "primary": true},
			{"name": "Endicott III", "type": "rocky", "orbit_r": 208.0, "radius": 6.6, "moons": 0, "habitable": false, "primary": false},
		],
	},
	"erewhon": {
		"stars": [
			{"name": "Erewhon", "spectral": "G2V", "color": Color(1.00, 0.91, 0.68, 1.0), "radius": 22.0, "offset": Vector2.ZERO},
		],
		"hyper_limit_lm": 20.8,
		"planets": [
			{"name": "Maytag", "type": "terran", "orbit_r": 132.0, "radius": 9.1, "moons": 1, "habitable": true, "primary": true},
			{"name": "Erewhon IV", "type": "gas_giant", "orbit_r": 244.0, "radius": 12.6, "moons": 3, "habitable": false, "primary": false, "ringed": true},
		],
	},
	"gregor": {
		"stars": [
			{"name": "Gregor A", "spectral": "G0V", "color": Color(1.00, 0.95, 0.76, 1.0), "radius": 22.0, "offset": Vector2(-12.0, -3.0)},
			{"name": "Gregor B", "spectral": "K2V", "color": Color(1.00, 0.76, 0.46, 1.0), "radius": 15.0, "offset": Vector2(14.0, 4.0)},
		],
		"hyper_limit_lm": 21.8,
		"planets": [
			{"name": "Gregor", "type": "terran", "orbit_r": 134.0, "radius": 8.9, "moons": 1, "habitable": true, "primary": true},
			{"name": "Gregor Outer", "type": "ice_giant", "orbit_r": 264.0, "radius": 11.4, "moons": 2, "habitable": false, "primary": false},
		],
	},
	"beowulf": {
		"stars": [
			{"name": "Sigma Draconis", "spectral": "K0V", "color": Color(1.00, 0.84, 0.56, 1.0), "radius": 22.0, "offset": Vector2.ZERO},
		],
		"hyper_limit_lm": 20.4,
		"planets": [
			{"name": "Beowulf", "type": "terran", "orbit_r": 124.0, "radius": 9.4, "moons": 1, "habitable": true, "primary": true},
			{"name": "Sigma Draconis IV", "type": "gas_giant", "orbit_r": 252.0, "radius": 13.0, "moons": 3, "habitable": false, "primary": false, "ringed": true},
		],
	},
	"cerberus": {
		"stars": [
			{"name": "Cerberus", "spectral": "K4V", "color": Color(0.98, 0.64, 0.36, 1.0), "radius": 20.0, "offset": Vector2.ZERO},
		],
		"hyper_limit_lm": 18.6,
		"planets": [
			{"name": "Styx", "type": "rocky", "orbit_r": 88.0, "radius": 5.8, "moons": 0, "habitable": false, "primary": false},
			{"name": "Hades", "type": "arid", "orbit_r": 154.0, "radius": 8.6, "moons": 1, "habitable": true, "primary": true},
			{"name": "Charon", "type": "ice", "orbit_r": 246.0, "radius": 7.4, "moons": 0, "habitable": false, "primary": false},
		],
	},
	"congo": {
		"stars": [
			{"name": "Congo", "spectral": "G1V", "color": Color(1.00, 0.92, 0.70, 1.0), "radius": 22.0, "offset": Vector2.ZERO},
		],
		"hyper_limit_lm": 20.0,
		"planets": [
			{"name": "Torch", "type": "terran", "orbit_r": 128.0, "radius": 9.0, "moons": 1, "habitable": true, "primary": true},
			{"name": "Congo III", "type": "gas_giant", "orbit_r": 248.0, "radius": 12.2, "moons": 2, "habitable": false, "primary": false},
		],
	},
	"lynx": {
		"stars": [
			{"name": "Lynx", "spectral": "F8V", "color": Color(0.96, 0.97, 1.00, 1.0), "radius": 24.0, "offset": Vector2.ZERO},
		],
		"hyper_limit_lm": 22.0,
		"planets": [
			{"name": "Lynx", "type": "terran", "orbit_r": 136.0, "radius": 8.8, "moons": 1, "habitable": true, "primary": true},
			{"name": "Lynx Terminus Belt", "type": "rocky", "orbit_r": 232.0, "radius": 6.4, "moons": 0, "habitable": false, "primary": false},
		],
	},
	"spindle": {
		"stars": [
			{"name": "Spindle", "spectral": "G2V", "color": Color(1.00, 0.92, 0.68, 1.0), "radius": 22.0, "offset": Vector2.ZERO},
		],
		"hyper_limit_lm": 20.5,
		"planets": [
			{"name": "Spindle (Talbott Capital)", "type": "terran", "orbit_r": 130.0, "radius": 9.2, "moons": 1, "habitable": true, "primary": true},
			{"name": "Spindle IV", "type": "ice_giant", "orbit_r": 256.0, "radius": 11.0, "moons": 2, "habitable": false, "primary": false},
		],
	},
	"monica": {
		"stars": [
			{"name": "Monica", "spectral": "G4V", "color": Color(1.00, 0.89, 0.64, 1.0), "radius": 21.0, "offset": Vector2.ZERO},
		],
		"hyper_limit_lm": 19.6,
		"planets": [
			{"name": "Monica", "type": "ocean", "orbit_r": 126.0, "radius": 8.7, "moons": 1, "habitable": true, "primary": true},
			{"name": "Eroica Station Belt", "type": "rocky", "orbit_r": 214.0, "radius": 6.2, "moons": 0, "habitable": false, "primary": false},
		],
	},
	"mesa": {
		"stars": [
			{"name": "Mesa", "spectral": "K1V", "color": Color(1.00, 0.78, 0.48, 1.0), "radius": 20.0, "offset": Vector2.ZERO},
		],
		"hyper_limit_lm": 19.0,
		"planets": [
			{"name": "Mesa", "type": "arid", "orbit_r": 122.0, "radius": 8.8, "moons": 1, "habitable": true, "primary": true},
			{"name": "Mesa IV", "type": "gas_giant", "orbit_r": 242.0, "radius": 12.4, "moons": 2, "habitable": false, "primary": false},
		],
	},
}


static func _make_craggy_poly(rng: RandomNumberGenerator, radius: float, vert_count: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for vi in range(vert_count):
		var a: float = (float(vi) / float(vert_count)) * TAU + rng.randf_range(-0.18, 0.18)
		var rr: float = radius * rng.randf_range(0.58, 1.16)
		pts.append(Vector2.from_angle(a) * rr)
	return pts


# Build 322: Deterministic rocky sunlit 2D asteroid belt generator (boulders, rubble shards, mineral specks & dust wisps).
static func _build_rocky_belt(rng: RandomNumberGenerator, belt_name: String, inner_r: float, outer_r: float) -> Dictionary:
	var mid_r: float = (inner_r + outer_r) * 0.5
	var half_w: float = maxf(8.0, (outer_r - inner_r) * 0.5)
	var boulders: Array = []
	var shards: Array = []
	var specks: Array = []
	var wisps: Array = []

	for _wi in range(22):
		var wa: float = rng.randf_range(0.0, TAU)
		var wr: float = mid_r + rng.randf_range(-half_w * 0.55, half_w * 0.55)
		wisps.append({
			"angle": wa,
			"r": wr,
			"rad": rng.randf_range(26.0, 48.0),
			"alpha": rng.randf_range(0.055, 0.105),
		})

	for _bi in range(52):
		var ba: float = rng.randf_range(0.0, TAU)
		var gauss: float = (rng.randf() + rng.randf() + rng.randf()) / 3.0 - 0.5
		var br: float = mid_r + gauss * (half_w * 1.9)
		var bsz: float = rng.randf_range(3.2, 6.6)
		var warm: float = rng.randf_range(-0.06, 0.08)
		boulders.append({
			"angle": ba,
			"r": br,
			"size": bsz,
			"rot": rng.randf_range(0.0, TAU),
			"rot_spd": rng.randf_range(-0.18, 0.18),
			"tint": Color(clampf(0.46 + warm, 0.30, 0.62), clampf(0.42 + warm * 0.7, 0.28, 0.58), clampf(0.38 + warm * 0.4, 0.26, 0.54), 1.0),
			"verts": _make_craggy_poly(rng, bsz, 7),
		})

	for _si in range(118):
		var sa: float = rng.randf_range(0.0, TAU)
		var gauss_s: float = (rng.randf() + rng.randf()) * 0.5 - 0.5
		var sr: float = mid_r + gauss_s * (half_w * 2.1)
		var ssz: float = rng.randf_range(1.4, 3.0)
		var tint_v: float = rng.randf_range(0.42, 0.68)
		shards.append({
			"angle": sa,
			"r": sr,
			"size": ssz,
			"rot": rng.randf_range(0.0, TAU),
			"tint": Color(tint_v, tint_v * 0.92, tint_v * 0.82, rng.randf_range(0.62, 0.90)),
			"verts": _make_craggy_poly(rng, ssz, rng.randi_range(4, 5)),
		})

	for _pi in range(160):
		var pa: float = rng.randf_range(0.0, TAU)
		var pr: float = mid_r + rng.randf_range(-half_w * 1.15, half_w * 1.15)
		specks.append({
			"angle": pa,
			"r": pr,
			"size": rng.randf_range(0.75, 1.45),
			"alpha": rng.randf_range(0.28, 0.64),
		})

	return {
		"kind": "asteroid_belt",
		"name": belt_name,
		"inner_r": inner_r,
		"outer_r": outer_r,
		"boulders": boulders,
		"shards": shards,
		"specks": specks,
		"wisps": wisps,
	}


static func _make_system_rng(sys_id: String, galaxy_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	var h := hash("%s::%d::orrery_v1" % [sys_id, galaxy_seed])
	rng.seed = int(abs(h)) + 17
	return rng


static var _static_geo_cache: Dictionary = {}


static func _get_or_build_static_geo(state, sys_id: String, sys: Dictionary) -> Dictionary:
	var owner := str(sys.get("owner", ""))
	var terrain := str(sys.get("terrain", "open"))
	var cache_key := "%d|%s|%s|%d|%s" % [int(state.galaxy_seed), sys_id, terrain, 1 if owner != "" else 0, str(state.systems.size())]
	if _static_geo_cache.has(cache_key):
		return _static_geo_cache[cache_key] as Dictionary
	if _static_geo_cache.size() > 160:
		_static_geo_cache.clear()
	var sys_name := str(sys.get("name", sys_id))
	var rng := _make_system_rng(sys_id, int(state.galaxy_seed))
	var stars: Array = []
	var planets: Array = []
	var hyper_limit_r := HYPER_LIMIT_RADIUS
	var hyper_limit_lm := 18.0 + rng.randf_range(0.5, 8.2)

	var norm_name_key: String = sys_name.to_lower().replace("'", "").replace(" ", "_")
	var cur_key: String = sys_id if CURATED_SYSTEMS.has(sys_id) else (norm_name_key if CURATED_SYSTEMS.has(norm_name_key) else "")
	if cur_key != "":
		var cur: Dictionary = CURATED_SYSTEMS[cur_key]
		hyper_limit_lm = float(cur.get("hyper_limit_lm", 20.0))
		for s_item in (cur.get("stars", []) as Array):
			stars.append((s_item as Dictionary).duplicate(true))
		if stars.size() >= 2:
			hyper_limit_r = HYPER_LIMIT_BINARY_RADIUS
		var p_idx := 0
		for p_item in (cur.get("planets", []) as Array):
			var pd: Dictionary = (p_item as Dictionary).duplicate(true)
			var orbit_r := float(pd.get("orbit_r", 120.0))
			var ptype := str(pd.get("type", "rocky"))
			pd["id"] = "%s_body_%d" % [sys_id, p_idx]
			pd["base_angle"] = rng.randf_range(0.0, TAU)
			pd["angular_speed"] = 0.032 / sqrt(maxf(40.0, orbit_r) / 100.0)
			pd["color"] = PLANET_TYPE_COLORS.get(ptype, Color(0.68, 0.72, 0.78, 1.0))
			pd["type_label"] = str(PLANET_TYPE_LABELS.get(ptype, "Planet"))
			pd["ringed"] = bool(pd.get("ringed", false))
			planets.append(pd)
			p_idx += 1
	else:
		var is_binary := rng.randf() < 0.20
		var st0: Dictionary = STAR_SPECTRAL_POOL[rng.randi_range(0, STAR_SPECTRAL_POOL.size() - 1)]
		if is_binary:
			hyper_limit_r = HYPER_LIMIT_BINARY_RADIUS
			var st1: Dictionary = STAR_SPECTRAL_POOL[rng.randi_range(0, STAR_SPECTRAL_POOL.size() - 1)]
			stars.append({
				"name": "%s A" % sys_name,
				"spectral": str(st0["spectral"]),
				"color": Color(st0["color"]),
				"radius": float(st0["radius"]) * 0.92,
				"offset": Vector2(-13.0, -4.0),
			})
			stars.append({
				"name": "%s B" % sys_name,
				"spectral": str(st1["spectral"]),
				"color": Color(st1["color"]),
				"radius": float(st1["radius"]) * 0.72,
				"offset": Vector2(15.0, 5.0),
			})
		else:
			stars.append({
				"name": sys_name,
				"spectral": str(st0["spectral"]),
				"color": Color(st0["color"]),
				"radius": float(st0["radius"]),
				"offset": Vector2.ZERO,
			})
		var body_count := rng.randi_range(3, 5)
		var primary_idx := 0 if owner != "" else -1
		if owner != "" and body_count >= 3:
			primary_idx = 1
		var r_span := OUTER_ORBIT_MAX - INNER_ORBIT_MIN
		for i in range(body_count):
			var frac := float(i) / float(maxi(1, body_count - 1))
			var orbit_r := INNER_ORBIT_MIN + r_span * (0.12 + frac * 0.84) + rng.randf_range(-10.0, 10.0)
			orbit_r = clampf(orbit_r, INNER_ORBIT_MIN, OUTER_ORBIT_MAX)
			var is_prim := (i == primary_idx)
			var ptype := "rocky"
			if is_prim:
				var hab_pool := ["terran", "ocean", "alpine", "arid"]
				ptype = str(hab_pool[rng.randi_range(0, hab_pool.size() - 1)])
			elif i == body_count - 1:
				ptype = "gas_giant" if rng.randf() < 0.65 else "ice_giant"
			elif i == 0:
				ptype = "rocky" if rng.randf() < 0.65 else "arid"
			else:
				var mid_pool := ["arid", "rocky", "ice", "ocean", "gas_giant"]
				ptype = str(mid_pool[rng.randi_range(0, mid_pool.size() - 1)])
			var p_rad := 6.2
			var moons := 0
			var ringed := false
			if ptype == "gas_giant":
				p_rad = rng.randf_range(11.5, 14.0)
				moons = rng.randi_range(2, 3)
				ringed = rng.randf() < 0.45
			elif ptype == "ice_giant":
				p_rad = rng.randf_range(9.5, 11.8)
				moons = rng.randi_range(1, 2)
				ringed = rng.randf() < 0.25
			elif is_prim:
				p_rad = rng.randf_range(8.2, 9.6)
				moons = rng.randi_range(1, 2)
			else:
				p_rad = rng.randf_range(5.2, 7.6)
				moons = 1 if rng.randf() < 0.35 else 0
			var pname := sys_name if is_prim else "%s %s" % [sys_name, str(ROMAN_NUMERALS[mini(i, ROMAN_NUMERALS.size() - 1)])]
			planets.append({
				"id": "%s_body_%d" % [sys_id, i],
				"name": pname,
				"type": ptype,
				"type_label": str(PLANET_TYPE_LABELS.get(ptype, "Planet")),
				"orbit_r": orbit_r,
				"radius": p_rad,
				"moons": moons,
				"habitable": is_prim or ptype == "terran" or ptype == "ocean" or ptype == "alpine",
				"primary": is_prim,
				"ringed": ringed,
				"base_angle": rng.randf_range(0.0, TAU),
				"angular_speed": 0.032 / sqrt(maxf(40.0, orbit_r) / 100.0),
				"color": PLANET_TYPE_COLORS.get(ptype, Color(0.68, 0.72, 0.78, 1.0)),
			})

	var prim_planet: Dictionary = planets[0] if not planets.is_empty() else {}
	for p_item in planets:
		var pd: Dictionary = p_item
		if bool(pd.get("primary", false)):
			prim_planet = pd
			break
	var prim_orbit_r := float(prim_planet.get("orbit_r", 132.0))
	var prim_base_ang := float(prim_planet.get("base_angle", 0.6))

	var hazards: Array = []
	if cur_key != "":
		var cur_belts: Dictionary = CURATED_SYSTEMS[cur_key] as Dictionary
		for b_raw in (cur_belts.get("belts", []) as Array):
			var bd: Dictionary = b_raw as Dictionary
			hazards.append(_build_rocky_belt(rng, str(bd.get("name", "%s Belt" % sys_name)), float(bd.get("inner_r", 240.0)), float(bd.get("outer_r", 276.0))))
	if terrain == "asteroid":
		var belt_r := clampf(prim_orbit_r + 74.0, 170.0, hyper_limit_r - 58.0)
		hazards.append(_build_rocky_belt(rng, "%s Asteroid Belt" % sys_name, belt_r - 19.0, belt_r + 19.0))
	elif terrain == "nebula":
		var clouds: Array = []
		for c_i in range(4):
			var ca := float(c_i) * (TAU / 4.0) + rng.randf_range(-0.4, 0.4)
			var cr := rng.randf_range(115.0, hyper_limit_r * 0.72)
			clouds.append({"pos": Vector2.from_angle(ca) * cr, "radius": rng.randf_range(68.0, 108.0), "alpha": rng.randf_range(0.09, 0.16)})
		hazards.append({"kind": "nebula", "name": "%s Dust Nebula" % sys_name, "clouds": clouds})

	var geo: Dictionary = {
		"stars": stars,
		"planets": planets,
		"primary_orbit_r": prim_orbit_r,
		"prim_base_ang": prim_base_ang,
		"hyper_limit_radius": hyper_limit_r,
		"hyper_limit_lm": hyper_limit_lm,
		"hazards": hazards,
	}
	_static_geo_cache[cache_key] = geo
	return geo


static func hyper_limit_radius_for(state, sys_id: String) -> float:
	if state == null or not state.systems.has(sys_id):
		return HYPER_LIMIT_RADIUS
	var geo: Dictionary = _get_or_build_static_geo(state, sys_id, state.systems[sys_id] as Dictionary)
	return float(geo.get("hyper_limit_radius", HYPER_LIMIT_RADIUS))


static func build_system_orrery(state, sys_id: String) -> Dictionary:
	if state == null or not state.systems.has(sys_id):
		return {}
	var sys: Dictionary = state.systems[sys_id]
	var sys_name := str(sys.get("name", sys_id))
	var owner := str(sys.get("owner", ""))
	var terrain := str(sys.get("terrain", "open"))
	var sys_pos := Vector2(sys.get("pos", Vector2.ZERO))
	var geo: Dictionary = _get_or_build_static_geo(state, sys_id, sys)
	var stars: Array = geo["stars"] as Array
	var planets: Array = geo["planets"] as Array
	var hyper_limit_r := float(geo["hyper_limit_radius"])
	var hyper_limit_lm := float(geo["hyper_limit_lm"])
	var prim_orbit_r := float(geo["primary_orbit_r"])
	var prim_base_ang := float(geo["prim_base_ang"])
	var hazards: Array = geo["hazards"] as Array

	# Directional Hyper-Lane Exit Arrows on the Hyper-Limit Perimeter
	var hyper_exits: Array = []
	var wh_destinations: Array = []
	var neighbors: Array = state.neighbors_of(sys_id)
	for nb_item in neighbors:
		var nb: Dictionary = nb_item
		var to_id := str(nb.get("to", ""))
		if not state.systems.has(to_id):
			continue
		var nb_sys: Dictionary = state.systems[to_id]
		var nb_pos := Vector2(nb_sys.get("pos", Vector2.ZERO))
		var bearing := (nb_pos - sys_pos).angle()
		var leg: Dictionary = state.leg_travel_days(sys_id, to_id, str(state.player_faction))
		var is_wh := bool(nb.get("wormhole", false))
		var entry := {
			"to_id": to_id,
			"to_name": str(nb_sys.get("name", to_id)),
			"to_owner": str(nb_sys.get("owner", "")),
			"wormhole": is_wh,
			"travel_days": float(leg.get("days", 5.0)),
			"angle": bearing,
			"anchor": Vector2.from_angle(bearing) * (hyper_limit_r + 24.0),
		}
		hyper_exits.append(entry)
		if is_wh:
			wh_destinations.append({
				"to_id": to_id,
				"to_name": str(nb_sys.get("name", to_id)),
				"to_owner": str(nb_sys.get("owner", "")),
				"travel_days": float(leg.get("days", 0.25)),
			})

	# Gently spread exit arrows that share nearly identical bearings
	hyper_exits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["angle"]) < float(b["angle"])
	)
	for i in range(1, hyper_exits.size()):
		var prev_a := float((hyper_exits[i - 1] as Dictionary)["angle"])
		var cur_a := float((hyper_exits[i] as Dictionary)["angle"])
		if absf(cur_a - prev_a) < 0.19:
			var adj := prev_a + 0.19
			(hyper_exits[i] as Dictionary)["angle"] = adj
			(hyper_exits[i] as Dictionary)["anchor"] = Vector2.from_angle(adj) * (hyper_limit_r + 24.0)

	# Wormhole Junction / Terminus node inside the Hyper-Limit
	var wormhole_node: Dictionary = {}
	var has_wh := bool(sys.get("wormhole_hub", false)) or not wh_destinations.is_empty()
	if has_wh:
		var wh_ang := -0.78
		if not wh_destinations.is_empty():
			# Point broadly toward first wormhole link
			var first_wh_id := str((wh_destinations[0] as Dictionary)["to_id"])
			if state.systems.has(first_wh_id):
				wh_ang = (Vector2((state.systems[first_wh_id] as Dictionary)["pos"]) - sys_pos).angle()
		var wh_r := hyper_limit_r * 0.76
		var wh_name := "Manticore Wormhole Junction" if sys_id == "manticore" else ("%s Wormhole Junction" % sys_name if bool(sys.get("wormhole_hub", false)) else "%s Wormhole Terminus" % sys_name)
		wormhole_node = {
			"id": "%s_wormhole" % sys_id,
			"name": wh_name,
			"is_hub": bool(sys.get("wormhole_hub", false)),
			"pos": Vector2.from_angle(wh_ang) * wh_r,
			"angle": wh_ang,
			"orbit_r": wh_r,
			"destinations": wh_destinations,
			"wormhole_locked": bool(sys.get("wormhole_locked", false)),
			"wormhole_lockout_days": float(sys.get("wormhole_lockout_days", 0.0)),
		}

	# Orbital Installations (Shipyard, Depot, Fort/Station, Claim Station, Discovered Pirate Base)
	var installations: Array = []
	if bool(sys.get("shipyard", false)):
		var y_name := str(sys.get("yard_name", ""))
		if y_name == "":
			y_name = "%s Naval Shipyard" % sys_name
		var y_tier := int(sys.get("yard_tier", 1))
		var slips := int(sys.get("build_slips", sys.get("slipways", 1)))
		var q_cnt := (sys.get("build_queue", []) as Array).size()
		var y_ang := prim_base_ang + 0.34
		var y_r := clampf(prim_orbit_r + 24.0, INNER_ORBIT_MIN + 14.0, hyper_limit_r - 56.0)
		installations.append({
			"id": "%s_shipyard" % sys_id,
			"kind": "shipyard",
			"name": y_name,
			"owner": owner,
			"tier": y_tier,
			"slips": slips,
			"queue_count": q_cnt,
			"orbit_r": y_r,
			"angle": y_ang,
			"pos": Vector2.from_angle(y_ang) * y_r,
		})

	var depot_tier: int = int(sys.get("depot_level", sys.get("depot_tier", 0)))
	if owner != "" and (depot_tier >= 1 or owner != "neutral"):
		var eff_depot := maxi(1, depot_tier)
		var d_ang := prim_base_ang - 0.38
		var d_r := clampf(prim_orbit_r + 18.0, INNER_ORBIT_MIN + 10.0, hyper_limit_r - 62.0)
		installations.append({
			"id": "%s_depot" % sys_id,
			"kind": "depot",
			"name": "%s BuLog Depot (T%d)" % [sys_name, eff_depot],
			"owner": owner,
			"tier": eff_depot,
			"orbit_r": d_r,
			"angle": d_ang,
			"pos": Vector2.from_angle(d_ang) * d_r,
		})

	var fort_tier: int = int(state.get_system_fort_tier(sys)) if state.has_method("get_system_fort_tier") else (1 if (bool(sys.get("station", false)) or terrain == "station") else 0)
	if fort_tier >= 1:
		var f_ang := prim_base_ang + 1.15
		var f_r := clampf(prim_orbit_r + 36.0, INNER_ORBIT_MIN + 22.0, hyper_limit_r - 48.0)
		installations.append({
			"id": "%s_fort" % sys_id,
			"kind": "fort",
			"tier": fort_tier,
			"name": "%s Orbital Defense Fort (T%d)" % [sys_name, fort_tier],
			"owner": owner,
			"orbit_r": f_r,
			"angle": f_ang,
			"pos": Vector2.from_angle(f_ang) * f_r,
		})

	if state.claim_projects.has(sys_id):
		var cp: Dictionary = state.claim_projects[sys_id]
		var days_done := float(cp.get("days_done", 0.0))
		var days_tot := maxf(1.0, float(cp.get("days_total", 180.0)))
		var pct := clampf(days_done / days_tot, 0.0, 1.0)
		var c_ang := prim_base_ang + 2.15
		var c_r := clampf(prim_orbit_r + 30.0, 105.0, hyper_limit_r - 55.0)
		installations.append({
			"id": "%s_claim" % sys_id,
			"kind": "claim_station",
			"name": "Claim Station (%d%%)" % roundi(pct * 100.0),
			"owner": str(cp.get("faction", "")),
			"progress": pct,
			"paused": bool(cp.get("paused", false)),
			"orbit_r": c_r,
			"angle": c_ang,
			"pos": Vector2.from_angle(c_ang) * c_r,
		})

	if bool(sys.get("pirate_den", false)) and bool(sys.get("pirate_base_alive", false)) and bool(sys.get("den_discovered", false)):
		var pb_ang := float(abs(hash(sys_id + "::pirate_base_pos")) % 360) * (PI / 180.0)
		var pb_r := hyper_limit_r * 0.84
		installations.append({
			"id": "%s_pirate_base" % sys_id,
			"kind": "pirate_base",
			"name": "Schronienie Pirate Base",
			"owner": "pirates",
			"orbit_r": pb_r,
			"angle": pb_ang,
			"pos": Vector2.from_angle(pb_ang) * pb_r,
		})

	var satellites: Array = SensorNetSystemType.build_orrery_satellites(sys, sys_id, hyper_limit_r, prim_orbit_r, wormhole_node)

	return {
		"system_id": sys_id,
		"system_name": sys_name,
		"owner": owner,
		"terrain": terrain,
		"stars": stars,
		"planets": planets,
		"primary_orbit_r": prim_orbit_r,
		"hyper_limit_radius": hyper_limit_r,
		"hyper_limit_lm": hyper_limit_lm,
		"wormhole_node": wormhole_node,
		"installations": installations,
		"satellites": satellites,
		"sensor_net_tier": int(sys.get("sensor_net_tier", 0)),
		"sensor_fouled_days": float(sys.get("sensor_fouled_days", 0.0)),
		"sensor_fouled_total_days": float(sys.get("sensor_fouled_total_days", 0.0)),
		"sensor_fouled_by": str(sys.get("sensor_fouled_by", "")),
		"sensor_work": SensorNetSystemType.active_work(sys).duplicate(true),
		"hazards": hazards,
		"hyper_exits": hyper_exits,
		"blockaded_by": str(sys.get("blockaded_by", "")),
		"siege": (sys.get("siege", {}) as Dictionary).duplicate(true),
		"occupied_months": int(sys.get("occupied_months", 0)),
	}


static func planet_pos_at(planet: Dictionary, sim_time: float) -> Vector2:
	var r := float(planet.get("orbit_r", 120.0))
	var ang := float(planet.get("base_angle", 0.0)) + float(planet.get("angular_speed", 0.02)) * sim_time
	return Vector2.from_angle(ang) * r


static func _exit_angle_for_neighbor(orrery: Dictionary, neighbor_id: String) -> float:
	for ex_item in (orrery.get("hyper_exits", []) as Array):
		var ex: Dictionary = ex_item
		if str(ex.get("to_id", "")) == neighbor_id:
			return float(ex.get("angle", 0.0))
	return 0.0


static func _entry_vector_angle_deg(vec_id: String) -> float:
	match vec_id:
		"flank_port":
			return -55.0
		"flank_stbd":
			return 55.0
		"deep_flank":
			return 180.0
		_:
			return 0.0


static func collect_live_entities(state, sys_id: String, orrery: Dictionary, sim_time: float = 0.0) -> Dictionary:
	var out_fleets: Array = []
	var out_convoys: Array = []
	var out_civilians: Array = []
	if state == null or orrery.is_empty():
		return {"fleets": out_fleets, "convoys": out_convoys, "civilians": out_civilians}

	var hl_r := float(orrery.get("hyper_limit_radius", HYPER_LIMIT_RADIUS))
	var prim_r := float(orrery.get("primary_orbit_r", 132.0))
	var wh_node: Dictionary = orrery.get("wormhole_node", {})
	var pf := str(state.player_faction)

	# 1. Physical In-System Fleets (Build 129: real sys_pos + Fog-of-War sensor filtering)
	var orb_fleets: Array = state.fleets_in_system(sys_id)
	var orb_count := orb_fleets.size()
	for idx in range(orb_count):
		var flt: Dictionary = orb_fleets[idx]
		var fid := str(flt.get("id", ""))
		var fac := str(flt.get("faction", ""))
		var is_hostile: bool = fac != pf and bool(state.is_hostile_in_system(pf, fac, sys_id))
		var pos := Vector2.ZERO
		var raw_sp = flt.get("sys_pos", null)
		if typeof(raw_sp) == TYPE_VECTOR2:
			pos = raw_sp as Vector2
		else:
			var ring_r := clampf(prim_r + (64.0 if is_hostile else 38.0), 96.0, hl_r - 44.0)
			var base_a := (float(idx) / float(maxi(1, orb_count))) * TAU + (0.45 if is_hostile else -0.35)
			pos = Vector2.from_angle(base_a + sim_time * 0.008) * ring_r
		var is_spotted: bool = float(flt.get("spotted_until_day", -1.0)) >= float(state.day_float)
		var stealth_m: float = 1.0 if is_spotted else (0.62 if (fac != pf and str(flt.get("raider_mode", "")) == "skirt" and not bool(flt.get("raider_exposed", false))) else 1.0)
		if not FogOfWarType.is_entity_detected_in_system(state, pf, sys_id, pos, fac, orrery, sim_time, stealth_m):
			continue
		var vdir := Vector2.UP
		var raw_vd = flt.get("sys_vel_dir", null)
		if typeof(raw_vd) == TYPE_VECTOR2 and (raw_vd as Vector2).length_squared() > 0.001:
			vdir = (raw_vd as Vector2).normalized()
		var raw_ord = flt.get("sys_order", {})
		var ord_copy: Dictionary = (raw_ord as Dictionary) if typeof(raw_ord) == TYPE_DICTIONARY else {}
		var raw_inv: Variant = flt.get("investigate", {})
		var is_swp: bool = typeof(raw_inv) == TYPE_DICTIONARY and bool((raw_inv as Dictionary).get("active", false)) and str((raw_inv as Dictionary).get("phase", "")) == "sweeping" and str((raw_inv as Dictionary).get("target_sys_id", "")) == sys_id
		var swp_pct: int = 0
		if is_swp:
			var inv_d: Dictionary = raw_inv as Dictionary
			swp_pct = roundi(clampf(float(inv_d.get("days_done", 0.0)) / maxf(1.0, float(inv_d.get("days_total", 8.0))), 0.0, 1.0) * 100.0)
		var raw_pat: Variant = flt.get("patrol", {})
		var is_pat: bool = typeof(raw_pat) == TYPE_DICTIONARY and bool((raw_pat as Dictionary).get("active", false)) and not bool((raw_pat as Dictionary).get("paused", false))
		var sp_days: float = float(flt.get("hyper_spool_days", 0.0))
		var spd_frac: float = clampf(float(flt.get("sys_speed", 0.0)), 0.0, 1.0)
		var eta_d: float = 0.0
		if not ord_copy.is_empty():
			var okind_e: String = str(ord_copy.get("kind", ""))
			if okind_e != "" and okind_e != "hold":
				var tgt_p_e: Vector2 = Vector2(ord_copy.get("target_pos", pos))
				var dist_e: float = pos.distance_to(tgt_p_e)
				var base_s_e: float = 92.0 * maxf(0.50, 1.0 - (0.38 if bool(flt.get("silent_approach", false)) else 0.0))
				eta_d = dist_e / maxf(24.0, base_s_e)
		out_fleets.append({
			"id": fid,
			"name": str(flt.get("name", fid)),
			"faction": fac,
			"ship_count": (flt.get("ships", []) as Array).size(),
			"pos": pos,
			"vel_dir": vdir,
			"speed_frac": spd_frac,
			"eta_days": eta_d,
			"sys_order": ord_copy,
			"sensor_radius": FogOfWarType.fleet_sensor_radius(state, flt) if fac == pf else 0.0,
			"in_transit": false,
			"transit_label": "",
			"qship_disguised": bool(flt.get("qship_disguised", false)),
			"has_admiral": not (flt.get("admiral", {}) as Dictionary).is_empty(),
			"sweeping": is_swp,
			"sweep_pct": swp_pct,
			"patrolling": is_pat,
			"raider_skirt": str(flt.get("raider_mode", "")) == "skirt",
			"spooling": sp_days > 0.01,
			"spool_pct": roundi(clampf(sp_days / 1.6, 0.0, 1.0) * 100.0),
		})

	# Also include fleets currently departing from or arriving at sys_id near the Hyper-Limit / Wormhole.
	# Build 141: Gate visibility by transit progress so ships in hyperspace never teleport-appear in the
	# destination system immediately upon departure.
	for fid_k in state.fleets.keys():
		var flt_t: Dictionary = state.fleets[fid_k]
		var t_from := str(flt_t.get("transit_from", ""))
		var t_to := str(flt_t.get("transit_to", ""))
		if t_to == "":
			continue
		if t_from != sys_id and t_to != sys_id:
			continue
		var frac := clampf(float(flt_t.get("transit_progress", 0.0)) / maxf(0.05, float(flt_t.get("transit_days", 1.0))), 0.0, 1.0)
		var departing := (t_from == sys_id)
		var is_wh_t := bool(flt_t.get("transit_wormhole", false))
		if is_wh_t:
			if departing and frac >= 0.50:
				continue
			if not departing and frac < 0.50:
				continue
		else:
			if departing and frac > 0.22:
				continue
			if not departing and frac < 0.85:
				continue
		var other_id := t_to if departing else t_from
		var pos_t := Vector2.ZERO
		var vel_t := Vector2.UP
		if departing:
			var dep_start := Vector2.ZERO
			var dep_raw: Variant = flt_t.get("depart_sys_pos", null)
			if typeof(dep_raw) == TYPE_VECTOR2 and (dep_raw as Vector2).length() > 1.0:
				dep_start = dep_raw as Vector2
			elif is_wh_t and not wh_node.is_empty():
				var wh_pd := Vector2(wh_node["pos"])
				var dir_d := wh_pd.normalized() if wh_pd.length() > 1.0 else Vector2.RIGHT
				dep_start = wh_pd + dir_d.orthogonal() * 28.0
			else:
				var ex_ang_fb := _exit_angle_for_neighbor(orrery, other_id)
				dep_start = Vector2.from_angle(ex_ang_fb + 0.06) * (hl_r * 0.72)
			var exit_pos := Vector2.ZERO
			if is_wh_t and not wh_node.is_empty():
				exit_pos = Vector2(wh_node["pos"])
			elif dep_start.length() >= hl_r - 22.0:
				exit_pos = dep_start.normalized() * (hl_r + 24.0)
			else:
				var ex_ang_d := _exit_angle_for_neighbor(orrery, other_id)
				exit_pos = Vector2.from_angle(ex_ang_d + 0.06) * (hl_r + 14.0)
			var dep_t := clampf(frac / (0.50 if is_wh_t else 0.22), 0.0, 1.0)
			pos_t = dep_start.lerp(exit_pos, dep_t)
			var d_vec := exit_pos - dep_start
			vel_t = d_vec.normalized() if d_vec.length_squared() > 0.01 else pos_t.normalized()
		else:
			var fid_t := str(flt_t.get("id", fid_k))
			var jitter_t := float((abs(hash(fid_t)) % 19) - 9) * 1.8
			if is_wh_t and not wh_node.is_empty():
				var wh_pa := Vector2(wh_node["pos"])
				var dir_a := wh_pa.normalized() if wh_pa.length() > 1.0 else Vector2.RIGHT
				var local_fa := clampf((frac - 0.50) / 0.50, 0.0, 1.0)
				var arr_wh := wh_pa + dir_a.orthogonal() * (14.0 + jitter_t * 0.6)
				pos_t = wh_pa.lerp(arr_wh, local_fa)
				vel_t = (-pos_t).normalized() if pos_t.length() > 1.0 else Vector2.UP
			else:
				var ex_ang_a := _exit_angle_for_neighbor(orrery, other_id)
				var off_rad := deg_to_rad(_entry_vector_angle_deg(str(flt_t.get("entry_vector", "direct")))) if (flt_t.get("route", []) as Array).is_empty() else 0.0
				var arr_ang := ex_ang_a + off_rad + jitter_t * 0.008
				var local_fa2 := clampf((frac - 0.85) / 0.15, 0.0, 1.0)
				var radial := lerpf(hl_r + 16.0, hl_r - 8.0, local_fa2)
				pos_t = Vector2.from_angle(arr_ang) * radial
				vel_t = (-pos_t).normalized() if pos_t.length() > 1.0 else Vector2.UP
		var tfac := str(flt_t.get("faction", ""))
		var t_spotted: bool = float(flt_t.get("spotted_until_day", -1.0)) >= float(state.day_float)
		var t_stealth: float = 1.0 if t_spotted else (0.62 if (tfac != pf and str(flt_t.get("raider_mode", "")) == "skirt" and not bool(flt_t.get("raider_exposed", false))) else 1.0)
		if not FogOfWarType.is_entity_detected_in_system(state, pf, sys_id, pos_t, tfac, orrery, sim_time, t_stealth):
			continue
		var other_name := str((state.systems.get(other_id, {}) as Dictionary).get("name", other_id))
		out_fleets.append({
			"id": str(flt_t.get("id", fid_k)),
			"name": str(flt_t.get("name", fid_k)),
			"faction": tfac,
			"ship_count": (flt_t.get("ships", []) as Array).size(),
			"pos": pos_t,
			"vel_dir": vel_t,
			"sys_order": {},
			"sensor_radius": FogOfWarType.fleet_sensor_radius(state, flt_t) if tfac == pf else 0.0,
			"in_transit": true,
			"transit_label": ("→ %s" % other_name) if departing else ("← %s" % other_name),
			"qship_disguised": bool(flt_t.get("qship_disguised", false)),
			"has_admiral": not (flt_t.get("admiral", {}) as Dictionary).is_empty(),
		})

	# 2. Military Convoys & PAX Shuttles
	var c_idx := 0
	for cid_k in state.convoys.keys():
		var cnv: Dictionary = state.convoys[cid_k]
		var c_sys := str(cnv.get("system_id", ""))
		var c_from := str(cnv.get("transit_from", ""))
		var c_to := str(cnv.get("transit_to", ""))
		var relevant := (c_sys == sys_id and c_to == "") or c_from == sys_id or c_to == sys_id
		if not relevant:
			continue
		var c_pos := Vector2.ZERO
		var c_status := str(cnv.get("status", "transit"))
		if c_to == "":
			if c_status == "approaching" and typeof(cnv.get("sys_pos", null)) == TYPE_VECTOR2:
				c_pos = cnv["sys_pos"] as Vector2
			else:
				var ca := 1.85 + float(c_idx) * 0.42 + sim_time * 0.0055
				c_pos = Vector2.from_angle(ca) * clampf(prim_r + 22.0, 88.0, hl_r - 55.0)
		else:
			var c_dep := (c_from == sys_id)
			var c_frac := clampf(float(cnv.get("transit_progress", 0.0)) / maxf(0.05, float(cnv.get("transit_days", 1.0))), 0.0, 1.0)
			if c_dep and c_frac > 0.22:
				continue
			if not c_dep and c_frac < 0.85:
				continue
			var other_c := c_to if c_dep else c_from
			var ex_a := _exit_angle_for_neighbor(orrery, other_c)
			var cr := lerpf(hl_r * 0.68, hl_r + 10.0, c_frac / 0.22) if c_dep else lerpf(hl_r + 10.0, hl_r - 8.0, (c_frac - 0.85) / 0.15)
			c_pos = Vector2.from_angle(ex_a + 0.11) * cr
		var cfac := str(cnv.get("faction", ""))
		if not FogOfWarType.is_entity_detected_in_system(state, pf, sys_id, c_pos, cfac, orrery, sim_time):
			continue
		out_convoys.append({
			"id": str(cnv.get("id", cid_k)),
			"name": str(cnv.get("name", "")),
			"faction": cfac,
			"is_pax": bool(cnv.get("is_pax", false)),
			"is_courier": bool(cnv.get("is_courier", false)),
			"status": c_status,
			"cargo": str(cnv.get("cargo_kind", cnv.get("cargo", "mixed"))),
			"pos": c_pos,
		})
		c_idx += 1

	# 2b. Build 203: Physical Messenger Boats passing through or arriving in this system
	if typeof(state.oni) == TYPE_DICTIONARY:
		var m_couriers: Array = (state.oni as Dictionary).get("pending_couriers", []) as Array
		for mc_raw in m_couriers:
			if typeof(mc_raw) != TYPE_DICTIONARY:
				continue
			var mc: Dictionary = mc_raw
			var mc_cur: String = str(mc.get("cur_sys_id", ""))
			var mc_nxt: String = str(mc.get("next_sys_id", mc_cur))
			if mc_cur != sys_id and mc_nxt != sys_id:
				continue
			var mc_fac: String = str(mc.get("faction", ""))
			var mc_prog: float = clampf(float(mc.get("leg_progress", 0.0)), 0.0, 1.0)
			var mc_pos: Vector2 = Vector2.ZERO
			if mc_cur == sys_id and bool(mc.get("in_system_approach", false)) and typeof(mc.get("sys_pos", null)) == TYPE_VECTOR2:
				mc_pos = mc["sys_pos"] as Vector2
			elif mc_cur == sys_id and mc_nxt == sys_id:
				var ang_c: float = float(abs(hash(str(mc.get("id", "")))) % 360) * (PI / 180.0) + sim_time * 0.04
				mc_pos = Vector2.from_angle(ang_c) * lerpf(hl_r * 0.85, prim_r + 22.0, mc_prog)
			elif mc_cur == sys_id:
				var ex_a: float = _exit_angle_for_neighbor(orrery, mc_nxt)
				mc_pos = Vector2.from_angle(ex_a) * lerpf(prim_r + 24.0, hl_r + 12.0, mc_prog)
			else:
				var in_a: float = _exit_angle_for_neighbor(orrery, mc_cur)
				mc_pos = Vector2.from_angle(in_a) * lerpf(hl_r + 12.0, prim_r + 24.0, mc_prog)
			if not FogOfWarType.is_entity_detected_in_system(state, pf, sys_id, mc_pos, mc_fac, orrery, sim_time):
				continue
			out_convoys.append({
				"id": str(mc.get("id", "")),
				"courier_id": str(mc.get("id", "")),
				"name": "%s Messenger Boat" % mc_fac.capitalize(),
				"faction": mc_fac,
				"is_pax": false,
				"is_courier": true,
				"status": "dispatch",
				"cargo": "sealed orders",
				"pos": mc_pos,
			})

	# 3. Civilian Traders & Frontier Prospectors
	var civ_idx := 0
	for civ_item in (state.civilian_ships as Array):
		if typeof(civ_item) != TYPE_DICTIONARY:
			continue
		var civ: Dictionary = civ_item
		var cv_sys := str(civ.get("system_id", ""))
		var cv_from := str(civ.get("transit_from", ""))
		var cv_to := str(civ.get("transit_to", ""))
		var relevant_c := (cv_sys == sys_id and cv_to == "") or cv_from == sys_id or cv_to == sys_id
		if not relevant_c:
			continue
		var cv_pos := Vector2.ZERO
		if cv_to == "":
			var va := -2.1 + float(civ_idx) * 0.55 + sim_time * 0.0035
			cv_pos = Vector2.from_angle(va) * clampf(prim_r + 52.0, 108.0, hl_r - 54.0)
		else:
			var v_dep := (cv_from == sys_id)
			var v_wh := bool(civ.get("transit_wormhole", false))
			var v_frac := clampf(float(civ.get("transit_progress", 0.0)) / maxf(0.05, float(civ.get("transit_days", 1.0))), 0.0, 1.0)
			if v_wh:
				if v_dep and v_frac >= 0.50:
					continue
				if not v_dep and v_frac < 0.50:
					continue
			else:
				if v_dep and v_frac > 0.22:
					continue
				if not v_dep and v_frac < 0.85:
					continue
			var other_v := cv_to if v_dep else cv_from
			if v_wh and not wh_node.is_empty():
				var wh_pv := Vector2(wh_node["pos"])
				var dir_v := wh_pv.normalized() if wh_pv.length() > 1.0 else Vector2.RIGHT
				var inner_p := dir_v * clampf(prim_r + 24.0, 88.0, wh_pv.length() * 0.72)
				cv_pos = inner_p.lerp(wh_pv, v_frac / 0.50) if v_dep else wh_pv.lerp(inner_p, (v_frac - 0.50) / 0.50)
			else:
				var ex_v := _exit_angle_for_neighbor(orrery, other_v)
				var vr := lerpf(hl_r * 0.64, hl_r + 6.0, v_frac / 0.22) if v_dep else lerpf(hl_r + 6.0, hl_r - 8.0, (v_frac - 0.85) / 0.15)
				cv_pos = Vector2.from_angle(ex_v - 0.10) * vr
		var cvfac := str(civ.get("faction", "neutral"))
		if not FogOfWarType.is_entity_detected_in_system(state, pf, sys_id, cv_pos, cvfac, orrery, sim_time):
			continue
		out_civilians.append({
			"id": str(civ.get("id", "civ_%d" % civ_idx)),
			"name": str(civ.get("name", "Civilian")),
			"kind": str(civ.get("kind", "trader")),
			"faction": cvfac,
			"surveying": float(civ.get("survey_days", 0.0)) > 0.05,
			"pos": cv_pos,
		})
		civ_idx += 1

	# 4. Active Sensor Maintenance Tenders (Build 130: sequential buoy-by-buoy waypoint flight)
	var out_tenders: Array = []
	if state.systems.has(sys_id):
		var sys_w: Dictionary = state.systems[sys_id]
		var work := SensorNetSystemType.active_work(sys_w)
		if not work.is_empty():
			var w_done := float(work.get("days_done", 0.0))
			var w_tot := maxf(1.0, float(work.get("days_total", 14.0)))
			var w_frac := clampf(w_done / w_tot, 0.0, 1.0)
			var t_ang := float(work.get("target_angle", 0.85))
			var origin_p := Vector2.from_angle(t_ang - 0.18) * clampf(prim_r + 14.0, 76.0, hl_r * 0.48)
			var tgt_tier := clampi(int(work.get("target_tier", maxi(1, int(sys_w.get("sensor_net_tier", 1))))), 1, SensorNetSystemType.MAX_TIER)
			var raw_cs_w = sys_w.get("sensor_custom_slots", {})
			var cslots_w: Dictionary = raw_cs_w as Dictionary if typeof(raw_cs_w) == TYPE_DICTIONARY else {}
			var slots: Array = SensorNetSystemType.constellation_slots(tgt_tier, sys_id, hl_r, prim_r, wh_node, cslots_w)
			var b_queue: Array = work.get("buoy_queue", []) as Array
			var w_kind_t: String = str(work.get("kind", "upgrade"))
			var pend_raw = work.get("pending_targets", {})
			var pend_t: Dictionary = pend_raw as Dictionary if typeof(pend_raw) == TYPE_DICTIONARY else {}
			var waypoints: Array = [origin_p]
			for q_item in b_queue:
				var si := int(q_item)
				if w_kind_t == "reposition" and pend_t.has(str(si)) and typeof(pend_t[str(si)]) == TYPE_DICTIONARY:
					var pt_d: Dictionary = pend_t[str(si)] as Dictionary
					waypoints.append(Vector2(float(pt_d.get("x", 0.0)), float(pt_d.get("y", 0.0))))
				elif si >= 0 and si < slots.size():
					waypoints.append(Vector2((slots[si] as Dictionary)["pos"]))
			if waypoints.size() < 2:
				var fallback_dest := Vector2.from_angle(t_ang) * clampf(hl_r * 0.80, prim_r + 55.0, hl_r - 36.0)
				waypoints.append(fallback_dest)
			var seg_count := waypoints.size() - 1
			var b_idx := clampi(int(work.get("buoy_idx", 0)), 0, maxi(0, seg_count - 1))
			var d_per := maxf(1.0, float(work.get("days_per_buoy", SensorNetSystemType.UPGRADE_DAYS_PER_SAT)))
			var b_seg_frac := clampf(float(work.get("buoy_days_done", 0.0)) / d_per, 0.0, 1.0)
			var seg_from := Vector2(waypoints[b_idx])
			var seg_to := Vector2(waypoints[mini(b_idx + 1, waypoints.size() - 1)])
			var cur_p := seg_from.lerp(seg_to, b_seg_frac)
			out_tenders.append({
				"id": "%s_sensor_tender" % sys_id,
				"name": str(work.get("ship_name", "MV Sensor Tender")),
				"kind": str(work.get("kind", "upgrade")),
				"faction": str(work.get("faction", str(sys_w.get("owner", "")))),
				"progress": w_frac,
				"days_left": maxf(0.0, w_tot - w_done),
				"buoy_idx": int(work.get("buoy_idx", 0)),
				"sats_deployed": int(work.get("sats_deployed", 0)),
				"sats_total": maxi(1, seg_count),
				"waypoints": waypoints,
				"origin_pos": origin_p,
				"target_pos": seg_to,
				"pos": cur_p,
			})

	return {
		"fleets": out_fleets,
		"convoys": out_convoys,
		"civilians": out_civilians,
		"maintenance_ships": out_tenders,
	}


static func planet_summary(planet: Dictionary) -> String:
	var pname := str(planet.get("name", "Body"))
	var t_lbl := str(planet.get("type_label", "Planet"))
	var moons := int(planet.get("moons", 0))
	var moon_str := "%d moon%s" % [moons, "" if moons == 1 else "s"] if moons > 0 else "no moons"
	var hab := " · Habitable" if bool(planet.get("habitable", false)) else ""
	return "%s — %s (%s%s)" % [pname, t_lbl, moon_str, hab]
