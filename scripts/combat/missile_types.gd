# Build 99 (Option B): Special missile types for both sides.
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
		"desc": "EM interference warhead: detonates 14 hexes from target, fouling sensors for 15 s (+25% CM lock loss) and disrupting CMs in flight.",
	},
	"probe": {
		"name": "Intel Probe",
		"tag": "PRB",
		"endurance_mult": 1.0,
		"detect_mult": 1.0,
		"mag_cost": 1,
		"mql_mod": 0,
		"cooldown_mult": 1.0,
		"desc": "Telemetry probe salvo (must launch inside sensor range; surviving probes grant +1 intel / -1 future MQL).",
	},
}

const EW_BURST_RANGE := 14.0      # hexes from target where an EW salvo detonates its interference burst
const EW_FOUL_RADIUS := 18.0      # hexes around burst where enemy ships get fouled sensors and CMs are disrupted
const EW_FOUL_DURATION := 15.0    # seconds sensors remain fouled (triggers CmPlanner.FOULED_LOCK_PCT)
const EW_CM_DISRUPT_PCT := 35     # % chance per enemy CM array inside the bubble to lose lock / fizzle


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


# Tactical AI missile-type selection so the enemy uses Extended-Range, EW, and Stealth salvos.
static func choose_ai_type(range_now: float, std_range: float, mag_frac: float, is_lead_salvo: bool, is_light_hull: bool, target_already_fouled: bool, rng: RandomNumberGenerator) -> String:
	if range_now > std_range * 0.95 and mag_frac >= 0.30:
		return "extended"
	if is_lead_salvo and not target_already_fouled and range_now <= std_range * 0.85 and range_now >= 22.0 and rng.randi_range(1, 100) <= 55:
		return "ew"
	if is_light_hull and range_now <= std_range * 0.55 and range_now >= 15.0 and rng.randi_range(1, 100) <= 45:
		return "stealth"
	return "standard"
