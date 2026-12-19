# Build 97: 4-tier trait system (Character / Officer / Crew / Ship), named rare commanders,
# bridge-hit officer casualties, and human-readable station tooltip helpers.
# Pure combat/roster logic with no scene dependencies so it can be verified headlessly.
class_name OfficerTraits
extends RefCounted

# ---------- 1. Officer Traits (per station post: TAC, EWO, ATO, HELM, ENG) ----------
const OFFICER_TRAITS := {
	"sharp_salvo": {
		"name": "Sharp Salvo", "role": "TAC", "good": true,
		"effect": "-1 MQL on offensive missile salvos",
		"how": "Rolled on commissioning or earned through accurate salvo fire",
	},
	"hesitant_tac": {
		"name": "Hesitant", "role": "TAC", "good": false,
		"effect": "+1 MQL on offensive missile salvos",
		"how": "Inexperienced fire control under pressure",
	},
	"ghost_weaver": {
		"name": "Ghost Weaver", "role": "EWO", "good": true,
		"effect": "+1 ECM strength against incoming salvos",
		"how": "Rolled on commissioning or earned defeating heavy missile waves",
	},
	"noisy_array": {
		"name": "Noisy Array", "role": "EWO", "good": false,
		"effect": "-1 ECM strength against incoming salvos",
		"how": "Unrefined jamming discipline",
	},
	"quick_lock": {
		"name": "Quick Lock", "role": "ATO", "good": true,
		"effect": "-0.5 s automatic countermissile lock time",
		"how": "Fast threat triage on the defensive plot",
	},
	"steady_track": {
		"name": "Steady Track", "role": "ATO", "good": true,
		"effect": "+0.5 point defense power on the facing mount",
		"how": "Disciplined close-in point defense coordination",
	},
	"tunnel_vision": {
		"name": "Tunnel Vision", "role": "ATO", "good": false,
		"effect": "+0.5 s automatic countermissile lock time",
		"how": "Slow to switch defensive tracks between salvos",
	},
	"born_helmsman": {
		"name": "Born Helmsman", "role": "HELM", "good": true,
		"effect": "-15% wedge roll time",
		"how": "Instinctive impeller-wedge handling",
	},
	"heavy_handed": {
		"name": "Heavy-Handed", "role": "HELM", "good": false,
		"effect": "+15% wedge roll time",
		"how": "Rough helm inputs slow defensive rolls",
	},
	"miracle_worker": {
		"name": "Miracle Worker", "role": "ENG", "good": true,
		"effect": "+1 to damage control repair rolls",
		"how": "Improvised jury-rigging under fire",
	},
	"cautious_eng": {
		"name": "By-the-Book", "role": "ENG", "good": false,
		"effect": "-1 to damage control repair rolls",
		"how": "Refuses risky field jury-rigs",
	},
}

const ROLE_TRAIT_POOLS := {
	"TAC": ["sharp_salvo", "hesitant_tac"],
	"EWO": ["ghost_weaver", "noisy_array"],
	"ATO": ["quick_lock", "steady_track", "tunnel_vision"],
	"HELM": ["born_helmsman", "heavy_handed"],
	"ENG": ["miracle_worker", "cautious_eng"],
}

const TRAIT_BADGE_META := {
	"sharp_salvo": {"icon": "trait_salvo", "value": "-1", "stat_label": "MQL"},
	"hesitant_tac": {"icon": "trait_salvo", "value": "+1", "stat_label": "MQL"},
	"ghost_weaver": {"icon": "trait_ecm", "value": "+1", "stat_label": "ECM"},
	"noisy_array": {"icon": "trait_ecm", "value": "-1", "stat_label": "ECM"},
	"quick_lock": {"icon": "trait_lock", "value": "-0.5s", "stat_label": "Lock"},
	"steady_track": {"icon": "trait_pd", "value": "+0.5", "stat_label": "PD"},
	"tunnel_vision": {"icon": "trait_lock", "value": "+0.5s", "stat_label": "Lock"},
	"born_helmsman": {"icon": "trait_helm", "value": "-15%", "stat_label": "Roll"},
	"heavy_handed": {"icon": "trait_helm", "value": "+15%", "stat_label": "Roll"},
	"miracle_worker": {"icon": "trait_dc", "value": "+1", "stat_label": "DC"},
	"cautious_eng": {"icon": "trait_dc", "value": "-1", "stat_label": "DC"},
}

# ---------- 2. Named Rare / Legendary Commanding Officers (Characters) ----------
# Each named character brings a signature perk AND a real tactical or staffing drawback.
const RARE_CHARACTERS := {
	"iron_duke": {
		"id": "iron_duke",
		"name": "Alistair Mercer",
		"gender": "m",
		"rarity": "Legendary",
		"cost": 25,
		"personality": "honourable",
		"perk": "-1 MQL on salvos, +1 ECM strength",
		"drawback": "Entourage: replaces HELM and ATO with hand-picked Poor staff on appointment",
		"entourage": {"HELM": "POOR", "ATO": "POOR"},
	},
	"ice_queen": {
		"id": "ice_queen",
		"name": "Helena Vance-Kerr",
		"gender": "f",
		"rarity": "Rare",
		"cost": 15,
		"personality": "steady",
		"perk": "+1 damage control rolls, -15% wedge roll time",
		"drawback": "Strict Taskmaster: crew stamina drains 25% faster on alert",
		"entourage": {},
	},
	"mad_dog": {
		"id": "mad_dog",
		"name": "Viktor Korolev",
		"gender": "m",
		"rarity": "Rare",
		"cost": 15,
		"personality": "hardline",
		"perk": "+1.0 point defense power, -2 crew mistake chance",
		"drawback": "Die-Hard: refuses fleet strike orders and fights to the bitter end",
		"entourage": {},
	},
	"ghost_captain": {
		"id": "ghost_captain",
		"name": "Linnea Solberg",
		"gender": "f",
		"rarity": "Rare",
		"cost": 15,
		"personality": "cautious",
		"perk": "-0.5 s CM lock time, +1 ECM strength",
		"drawback": "Cautious Hands: +1 MQL at close range (<= 28 hexes)",
		"entourage": {},
	},
	"gunnery_ace": {
		"id": "gunnery_ace",
		"name": "Marcus Sterling",
		"gender": "m",
		"rarity": "Rare",
		"cost": 15,
		"personality": "glory",
		"perk": "-1 MQL on salvos, -2 TAC mistake chance",
		"drawback": "Glory Hound: refuses fleet strike orders; +15% stamina drain under fire",
		"entourage": {},
	},
	"old_salt": {
		"id": "old_salt",
		"name": "Harriet Okafor",
		"gender": "f",
		"rarity": "Rare",
		"cost": 15,
		"personality": "compassionate",
		"perk": "-25% stamina drain from hits, +1 damage control rolls",
		"drawback": "Overprotective: -10% top acceleration to spare impeller wear",
		"entourage": {},
	},
}

const RARE_ORDER := ["iron_duke", "ice_queen", "mad_dog", "ghost_captain", "gunnery_ace", "old_salt"]
const BRIDGE_CASUALTY_CHANCE := 35   # % per bridge/flag-bridge hit
const BRIDGE_KIA_CHANCE := 25        # % of casualties that are killed outright (rest wounded/incapacitated)
const STATION_ROLES := ["CO", "TAC", "EWO", "ATO", "HELM", "ENG"]
const GRADE_ORDER := ["POOR", "AVG", "VETERAN", "ELITE"]


static func trait_info(trait_id: String) -> Dictionary:
	return OFFICER_TRAITS.get(trait_id, {})


static func trait_badge_info(trait_id: String) -> Dictionary:
	if not OFFICER_TRAITS.has(trait_id):
		return {}
	var base: Dictionary = OFFICER_TRAITS[trait_id]
	var meta: Dictionary = TRAIT_BADGE_META.get(trait_id, {})
	return {
		"id": trait_id,
		"name": str(base.get("name", trait_id)),
		"role": str(base.get("role", "")),
		"good": bool(base.get("good", false)),
		"effect": str(base.get("effect", "")),
		"how": str(base.get("how", "")),
		"icon": str(meta.get("icon", "trait_salvo")),
		"value": str(meta.get("value", "")),
		"stat_label": str(meta.get("stat_label", "")),
	}


static func character_info(char_id: String) -> Dictionary:
	return RARE_CHARACTERS.get(char_id, {})


static func ship_character_id(ship: Dictionary) -> String:
	var cap: Dictionary = ship.get("captain", {})
	if str(cap.get("casualty", "")) != "":
		return ""
	return str(cap.get("character_id", ""))


# Roll 0 or 1 starting officer trait for a post based on grade.
static func roll_starting_traits(role: String, grade: String, rng: RandomNumberGenerator) -> Array:
	var pool: Array = ROLE_TRAIT_POOLS.get(role, [])
	if pool.is_empty():
		return []
	var chance := 12
	var good_bias := 50
	match grade:
		"POOR":
			chance = 20
			good_bias = 15
		"VETERAN":
			chance = 35
			good_bias = 85
		"ELITE":
			chance = 55
			good_bias = 95
	if rng.randi_range(1, 100) > chance:
		return []
	var want_good := rng.randi_range(1, 100) <= good_bias
	var matches: Array = []
	for tid in pool:
		if bool(OFFICER_TRAITS[tid]["good"]) == want_good:
			matches.append(str(tid))
	if matches.is_empty():
		matches = pool.duplicate()
	return [str(matches[rng.randi_range(0, matches.size() - 1)])]


# Helper: list of active officer trait ids for a given role on a ship (ignored if officer is KIA/WIA).
static func active_role_traits(ship: Dictionary, role: String) -> Array:
	var officers: Dictionary = ship.get("officers", {})
	var o: Dictionary = officers.get(role, {})
	if o.is_empty() or str(o.get("casualty", "")) != "":
		return []
	return Array(o.get("traits", []))


static func has_officer_trait(ship: Dictionary, role: String, trait_id: String) -> bool:
	return active_role_traits(ship, role).has(trait_id)


# ---------- Symmetrical Combat Modifier Aggregators (Friendly & Enemy) ----------

static func tac_mql_mod(ship: Dictionary, range_hexes: int = 100) -> int:
	var mod := 0
	if has_officer_trait(ship, "TAC", "sharp_salvo"):
		mod -= 1
	if has_officer_trait(ship, "TAC", "hesitant_tac"):
		mod += 1
	var cid := ship_character_id(ship)
	if cid == "iron_duke" or cid == "gunnery_ace":
		mod -= 1
	elif cid == "ghost_captain" and range_hexes <= 28:
		mod += 1
	return mod


static func ewo_ecm_mod(ship: Dictionary) -> int:
	var mod := 0
	if has_officer_trait(ship, "EWO", "ghost_weaver"):
		mod += 1
	if has_officer_trait(ship, "EWO", "noisy_array"):
		mod -= 1
	var cid := ship_character_id(ship)
	if cid == "iron_duke" or cid == "ghost_captain":
		mod += 1
	return mod


static func ato_pd_mod(ship: Dictionary) -> float:
	var mod := 0.0
	if has_officer_trait(ship, "ATO", "steady_track"):
		mod += 0.5
	if ship_character_id(ship) == "mad_dog":
		mod += 1.0
	return mod


static func ato_lock_mod(ship: Dictionary) -> float:
	var mod := 0.0
	if has_officer_trait(ship, "ATO", "quick_lock"):
		mod -= 0.5
	if has_officer_trait(ship, "ATO", "tunnel_vision"):
		mod += 0.5
	if ship_character_id(ship) == "ghost_captain":
		mod -= 0.5
	return mod


static func helm_roll_mult(ship: Dictionary) -> float:
	var mult := 1.0
	if has_officer_trait(ship, "HELM", "born_helmsman"):
		mult *= 0.85
	if has_officer_trait(ship, "HELM", "heavy_handed"):
		mult *= 1.15
	if Array(ship.get("traits", [])).has("nimble_hull"):
		mult *= 0.90
	if ship_character_id(ship) == "ice_queen":
		mult *= 0.85
	return mult


static func eng_dc_mod(ship: Dictionary) -> int:
	var mod := 0
	if has_officer_trait(ship, "ENG", "miracle_worker"):
		mod += 1
	if has_officer_trait(ship, "ENG", "cautious_eng"):
		mod -= 1
	var cid := ship_character_id(ship)
	if cid == "ice_queen" or cid == "old_salt":
		mod += 1
	return mod


static func mistake_mod(ship: Dictionary, role: String = "") -> int:
	var mod := 0
	var cid := ship_character_id(ship)
	if cid == "mad_dog":
		mod -= 2
	elif cid == "gunnery_ace" and role == "TAC":
		mod -= 2
	return mod


static func stamina_drain_mult(ship: Dictionary) -> float:
	if ship_character_id(ship) == "ice_queen":
		return 1.25
	return 1.0


static func stamina_hit_mult(ship: Dictionary) -> float:
	var cid := ship_character_id(ship)
	if cid == "old_salt":
		return 0.75
	if cid == "gunnery_ace":
		return 1.15
	return 1.0


static func accel_mult(ship: Dictionary) -> float:
	if ship_character_id(ship) == "old_salt":
		return 0.90
	return 1.0


static func refuses_strike_order(ship: Dictionary) -> bool:
	var cid := ship_character_id(ship)
	return cid == "mad_dog" or cid == "gunnery_ace"


# ---------- 3. Bridge Hit Officer Casualties ----------

static func demote_one_step(grade: String) -> String:
	var idx: int = GRADE_ORDER.find(grade)
	if idx <= 0:
		return "POOR"
	return str(GRADE_ORDER[idx - 1])


static func roll_bridge_casualties(brg_hits: int, flg_hits: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for _i in range(maxi(0, flg_hits)):
		if rng.randi_range(1, 100) <= BRIDGE_CASUALTY_CHANCE:
			var st := "kia" if rng.randi_range(1, 100) <= BRIDGE_KIA_CHANCE else "wia"
			out.append({"role": "CO", "status": st})
	for _j in range(maxi(0, brg_hits)):
		if rng.randi_range(1, 100) <= BRIDGE_CASUALTY_CHANCE:
			var role := str(STATION_ROLES[rng.randi_range(0, STATION_ROLES.size() - 1)])
			var st2 := "kia" if rng.randi_range(1, 100) <= BRIDGE_KIA_CHANCE else "wia"
			out.append({"role": role, "status": st2})
	return out


# ---------- 4. Human-Readable Station Effect Descriptions (Ship Card Tooltips) ----------

static func role_title(role: String) -> String:
	match role:
		"CO": return "Commanding Officer"
		"TAC": return "Tactical Officer"
		"EWO": return "Electronic Warfare Officer"
		"ATO": return "Assistant Tactical Officer"
		"HELM": return "Helmsman"
		"ENG": return "Chief Engineer"
		"CREW": return "Ship's Company"
	return role


static func role_grade_effect(role: String, grade: String) -> String:
	match role:
		"TAC":
			match grade:
				"POOR": return "+1 MQL on salvos (worse accuracy), 15% fumble chance"
				"AVG": return "Base MQL, 5% fumble chance"
				"VETERAN": return "-1 MQL on salvos, 2% fumble chance"
				"ELITE": return "-2 MQL on salvos, 1% fumble chance"
		"EWO":
			match grade:
				"POOR": return "-1 ECM strength"
				"AVG": return "Base ECM strength"
				"VETERAN": return "+1 ECM strength"
				"ELITE": return "+2 ECM strength"
		"ATO":
			match grade:
				"POOR": return "-1 CM probable kills, +1.0 s auto-CM lock, 15% fumble"
				"AVG": return "Base CM & PD performance, 5% fumble"
				"VETERAN": return "+1 CM probable kills, -0.5 s auto-CM lock, 2% fumble"
				"ELITE": return "+1 CM probable kills, +1 PD power, -1.0 s auto-CM lock, 1% fumble"
		"HELM":
			match grade:
				"POOR": return "1.30x wedge roll time, 15% maneuver fumble"
				"AVG": return "1.00x wedge roll time, 5% maneuver fumble"
				"VETERAN": return "0.80x wedge roll time, 2% maneuver fumble"
				"ELITE": return "0.65x wedge roll time, 1% maneuver fumble"
		"ENG":
			match grade:
				"POOR": return "-10% acceleration, -1 damage control roll, 15% thrust fumble"
				"AVG": return "Base acceleration & damage control, 5% thrust fumble"
				"VETERAN": return "+5% acceleration, +1 damage control roll, 2% thrust fumble"
				"ELITE": return "+1 thrust rating, +2 damage control roll, 1% thrust fumble"
		"CREW":
			match grade:
				"POOR": return "Crew check target 4 on d10 (escorts, DC, command)"
				"AVG": return "Crew check target 5 on d10 (escorts, DC, command)"
				"VETERAN": return "Crew check target 6 on d10 (escorts, DC, command)"
				"ELITE": return "Crew check target 7 on d10 (escorts, DC, command)"
	return ""
