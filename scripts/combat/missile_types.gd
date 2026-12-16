# Build 99/115 (Option B + Specialty Logistics): Special missile types for both sides,
# finite per-ship ordnance stocks, and BuLog specialty production rates.
# Pure data & tactical selection logic with no scene dependencies so it can be tested headlessly.
class_name MissileTypes
extends RefCounted

const ORDER := ["standard", "extended", "stealth", "ew", "probe"]

const SPECS := {
	"standard": {
		"name": "Standard",
		"tag": "",
		"endurance_mult": 1.0,
		"detect_mult": 1.0,
		"mag_cost": 1,
		"mql_mod": 0,
		"cooldown_mult": 1.0,
		"prod_mult": 1.00,
		"emerg_qty": 250,
		"emerg_cr": 140,
		"desc": "Standard laser-head anti-ship missile.",
	},
	"extended": {
		"name": "Extended-Range",
		"tag": "EXT",
		"endurance_mult": 1.60,
		"detect_mult": 1.0,
		"mag_cost": 2,
		"mql_mod": 1,
		"cooldown_mult": 1.25,
		"prod_mult": 0.55,
		"emerg_qty": 80,
		"emerg_cr": 210,
		"desc": "Multi-stage long-reach bird (+60% powered endurance; uses 2 mag rounds/tube, +1 MQL, +25% reload).",
	},
	"stealth": {
		"name": "Stealth",
		"tag": "STL",
		"endurance_mult": 0.65,
		"detect_mult": 0.30,
		"mag_cost": 1,
		"mql_mod": 0,
		"cooldown_mult": 1.0,
		"prod_mult": 0.40,
		"emerg_qty": 60,
		"emerg_cr": 240,
		"desc": "Low-emission sprint missile (detected at 30% normal range so enemy CMs lock late; -35% powered endurance).",
	},
	"ew": {
		"name": "EW / Jammer",
		"tag": "EW",
		"endurance_mult": 0.90,
		"detect_mult": 1.0,
		"mag_cost": 1,
		"mql_mod": 0,
		"cooldown_mult": 1.0,
		"prod_mult": 0.45,
		"emerg_qty": 70,
		"emerg_cr": 220,
		"desc": "EM interference warhead: detonates 14 hexes from target, fouling sensors for 15 s (-35% sensors, +25% CM lock loss, +1 s CM lock, -30% PD, -2 ECM, +2 launch MQL) and disrupting CMs in flight.",
	},
	"probe": {
		"name": "Intel Probe",
		"tag": "PRB",
		"endurance_mult": 1.0,
		"detect_mult": 1.0,
		"mag_cost": 1,
		"mql_mod": 0,
		"cooldown_mult": 1.0,
		"prod_mult": 0.60,
		"emerg_qty": 90,
		"emerg_cr": 170,
		"desc": "Telemetry probe salvo (must launch inside sensor range; surviving probes grant +1 intel / -1 future MQL).",
	},
}

const EW_BURST_RANGE := 14.0      # hexes from target where an EW salvo detonates its interference burst
const EW_FOUL_RADIUS := 18.0      # hexes around burst where enemy ships get fouled sensors and CMs are disrupted
const EW_FOUL_DURATION := 15.0    # seconds sensors remain fouled (triggers CmPlanner.FOULED_LOCK_PCT)
const EW_CM_DISRUPT_PCT := 35     # % chance per enemy CM array inside the bubble to lose lock / fizzle
const EW_FOUL_SENSOR_MULT := 0.65       # fouled ship passive sensor reach multiplier (-35%)
const EW_FOUL_MQL_PENALTY := 2          # +2 MQL penalty on outgoing salvos launched while fouled
const EW_FOUL_ECM_PENALTY := -2         # -2 terminal ECM strength while fouled (wedge unaffected)
const EW_FOUL_PD_MULT := 0.70           # -30% terminal point-defense fire-control power while fouled
const EW_FOUL_CM_LOCK_BONUS_S := 1.0    # +1.0 s auto-CM lock acquisition delay while fouled


static func spec(type_id: String) -> Dictionary:
	return SPECS.get(type_id, SPECS["standard"])


static func display_name(type_id: String) -> String:
	return str(spec(type_id)["name"])


static func short_tag(type_id: String) -> String:
	return str(spec(type_id)["tag"])


static func endurance_mult(type_id: String) -> float:
	return float(spec(type_id)["endurance_mult"])


static func detect_mult(type_id: String) -> float:
	return float(spec(type_id)["detect_mult"])


static func mag_cost(type_id: String) -> int:
	return int(spec(type_id)["mag_cost"])


static func mql_mod(type_id: String) -> int:
	return int(spec(type_id)["mql_mod"])


static func cooldown_mult(type_id: String) -> float:
	return float(spec(type_id)["cooldown_mult"])


static func prod_mult(type_id: String) -> float:
	return float(spec(type_id).get("prod_mult", 1.0))


static func empty_stocks() -> Dictionary:
	return {"standard": 0, "extended": 0, "stealth": 0, "ew": 0, "probe": 0}


static func total_stocks(stocks: Dictionary) -> int:
	var tot := 0
	for mt in ORDER:
		tot += maxi(0, int(stocks.get(mt, 0)))
	return tot


# Build 115: default ship loadout allocates ~75% Standard + ~25% mixed specialty rounds.
static func default_ship_stocks(mag_cap: int) -> Dictionary:
	var cap := maxi(0, mag_cap)
	if cap <= 0:
		return empty_stocks()
	var ext_n := roundi(float(cap) * 0.09)
	var stl_n := roundi(float(cap) * 0.07)
	var ew_n := roundi(float(cap) * 0.05)
	var prb_n := roundi(float(cap) * 0.04)
	if cap >= 24:
		ext_n = maxi(2, ext_n)
		stl_n = maxi(2, stl_n)
		ew_n = maxi(2, ew_n)
		prb_n = maxi(1, prb_n)
	var spec_tot := ext_n + stl_n + ew_n + prb_n
	if spec_tot > cap:
		var scale := float(cap) / float(maxi(1, spec_tot))
		ext_n = int(floor(float(ext_n) * scale))
		stl_n = int(floor(float(stl_n) * scale))
		ew_n = int(floor(float(ew_n) * scale))
		prb_n = int(floor(float(prb_n) * scale))
		spec_tot = ext_n + stl_n + ew_n + prb_n
	return {
		"standard": maxi(0, cap - spec_tot),
		"extended": ext_n,
		"stealth": stl_n,
		"ew": ew_n,
		"probe": prb_n,
	}


static func sanitize_stocks(raw: Dictionary, max_cap: int = 99999) -> Dictionary:
	var out := empty_stocks()
	var running := 0
	for mt in ORDER:
		var v := maxi(0, int(raw.get(mt, 0)))
		if running + v > max_cap:
			v = maxi(0, max_cap - running)
		out[mt] = v
		running += v
	return out


static func ensure_ship_stocks(ship: Dictionary) -> Dictionary:
	var cap := maxi(0, int(ship.get("magazine_max", ship.get("magazine", 0))))
	if not ship.has("missile_stocks") or typeof(ship["missile_stocks"]) != TYPE_DICTIONARY or (ship["missile_stocks"] as Dictionary).is_empty():
		var cur_m := maxi(0, int(ship.get("magazine", cap)))
		ship["missile_stocks"] = default_ship_stocks(cur_m)
	else:
		ship["missile_stocks"] = sanitize_stocks(ship["missile_stocks"] as Dictionary, maxi(cap, int(ship.get("magazine", 0))))
	return ship["missile_stocks"] as Dictionary


static func stock_of(ship: Dictionary, type_id: String) -> int:
	var stocks := ensure_ship_stocks(ship)
	return maxi(0, int(stocks.get(type_id, 0)))


# Consume per-type rounds on launch (capped to available stock of that type). Returns actual rounds consumed.
static func consume_stock(ship: Dictionary, type_id: String, rounds_needed: int) -> int:
	var stocks := ensure_ship_stocks(ship)
	var k := type_id if SPECS.has(type_id) else "standard"
	var avail := maxi(0, int(stocks.get(k, 0)))
	var used := mini(avail, maxi(0, rounds_needed))
	stocks[k] = avail - used
	return used


# Build 115: AI missile-type selection respects the ship's own finite specialty stocks!
static func choose_ai_type(range_now: float, std_range: float, mag_frac: float, is_lead_salvo: bool, is_light_hull: bool, target_already_fouled: bool, rng: RandomNumberGenerator, ship_stocks: Dictionary = {}) -> String:
	var has_stocks := not ship_stocks.is_empty()
	var can_ext := (not has_stocks) or int(ship_stocks.get("extended", 0)) >= 4
	var can_ew := (not has_stocks) or int(ship_stocks.get("ew", 0)) >= 2
	var can_stl := (not has_stocks) or int(ship_stocks.get("stealth", 0)) >= 2
	if can_ext and range_now > std_range * 0.95 and mag_frac >= 0.30:
		return "extended"
	if can_ew and is_lead_salvo and not target_already_fouled and range_now <= std_range * 0.85 and range_now >= 22.0 and rng.randi_range(1, 100) <= 55:
		return "ew"
	if can_stl and is_light_hull and range_now <= std_range * 0.55 and range_now >= 15.0 and rng.randi_range(1, 100) <= 45:
		return "stealth"
	if has_stocks and int(ship_stocks.get("standard", 0)) <= 0:
		# Fallback to any remaining missile type if standard rounds are spent (e.g. all-stealth warship!)
		for mt in ["stealth", "extended", "ew", "probe"]:
			if int(ship_stocks.get(mt, 0)) > 0:
				return mt
	return "standard"
