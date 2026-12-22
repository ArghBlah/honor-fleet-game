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
	"treecat_bond": {
		"name": "Treecat Bond", "role": "CO", "good": true,
		"effect": "-2 crew mistake chance, -20% stamina hit drain (Sphinx treecat empathic warning)",
		"how": "Rare Sphinx treecat adoption on Manticoran officers (always active on Honor Harrington)",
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
	"treecat_bond": {"icon": "trait_dc", "value": "-2", "stat_label": "Empathy"},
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
	# Build 273 (Phase C3) + Build 283 (Phase C2): Canon Honorverse Commanding Officers with pinned portraits
	"honor_harrington": {
		"id": "honor_harrington",
		"name": "Honor Harrington",
		"faction": "manticore",
		"gender": "f",
		"portrait_id": "manticore/honor_harrington",
		"rarity": "Legendary",
		"cost": 28,
		"personality": "honourable",
		"preferred_flagship": "HMS Fearless",
		"bio": "Sphinx-born RMN tactician bonded to the treecat Nimitz; renowned for unbreakable nerve under overwhelming odds.",
		"perk": "-1 MQL on salvos, +1.0 PD power, +1 damage control rolls",
		"drawback": "Frontline Magnet: refuses premature strike orders; +15% crew stamina drain under heavy fire",
		"entourage": {},
	},
	"michelle_henke": {
		"id": "michelle_henke",
		"name": "Michelle Henke",
		"faction": "manticore",
		"gender": "f",
		"portrait_id": "manticore/michelle_henke",
		"rarity": "Legendary",
		"cost": 25,
		"personality": "steady",
		"preferred_flagship": "HMS Nike",
		"bio": "Countess of Gold Peak and cousin to Queen Elizabeth III; aggressive battlecruiser and fleet tactician.",
		"perk": "-15% wedge roll time, -1 MQL on salvos",
		"drawback": "High-Tempo Aggression: +15% crew stamina drain on sustained alert",
		"entourage": {},
	},
	"alistair_mckeon": {
		"id": "alistair_mckeon",
		"name": "Alistair McKeon",
		"faction": "manticore",
		"gender": "m",
		"portrait_id": "manticore/alistair_mckeon",
		"rarity": "Rare",
		"cost": 18,
		"personality": "honourable",
		"preferred_flagship": "HMS Troubadour",
		"bio": "Steadfast RMN veteran of Basilisk and Yeltsin; prized for cool-headed wardroom discipline.",
		"perk": "+1 damage control rolls, -2 crew mistake chance",
		"drawback": "Measured Cadence: -10% top acceleration to preserve hull integrity",
		"entourage": {},
	},
	"mark_sarnow": {
		"id": "mark_sarnow",
		"name": "Mark Sarnow",
		"faction": "manticore",
		"gender": "m",
		"portrait_id": "manticore/mark_sarnow",
		"rarity": "Rare",
		"cost": 18,
		"personality": "steady",
		"preferred_flagship": "HMS Agamemnon",
		"bio": "Master of sensor feints and battlecruiser ambushes at Hancock Station.",
		"perk": "+1 ECM strength, -0.5 s CM lock time",
		"drawback": "Cautious Hands: +1 MQL at close range (<= 28 hexes)",
		"entourage": {},
	},
	"aivars_terekhov": {
		"id": "aivars_terekhov",
		"name": "Aivars Terekhov",
		"faction": "manticore",
		"gender": "m",
		"portrait_id": "manticore/aivars_terekhov",
		"rarity": "Rare",
		"cost": 18,
		"personality": "hardline",
		"preferred_flagship": "HMS Hexapuma",
		"bio": "Hard-charging cruiser commander who shattered the Monican ambush through audacious fire control.",
		"perk": "-1 MQL on salvos, -2 TAC mistake chance",
		"drawback": "Die-Hard: refuses fleet strike orders; +15% stamina drain under fire",
		"entourage": {},
	},
	"thomas_theisman": {
		"id": "thomas_theisman",
		"name": "Thomas Theisman",
		"faction": "haven",
		"gender": "m",
		"portrait_id": "haven/thomas_theisman",
		"rarity": "Legendary",
		"cost": 26,
		"personality": "honourable",
		"preferred_flagship": "PNS Saladin",
		"bio": "Principled Havenite career officer and master strategist respected across both sides of the war.",
		"perk": "-2 crew mistake chance, +1 damage control rolls, +1 ECM strength",
		"drawback": "Measured Cadence: -10% top acceleration to preserve fleet cohesion",
		"entourage": {},
	},
	"lester_tourville": {
		"id": "lester_tourville",
		"name": "Lester Tourville",
		"faction": "haven",
		"gender": "m",
		"portrait_id": "haven/lester_tourville",
		"rarity": "Legendary",
		"cost": 25,
		"personality": "glory",
		"preferred_flagship": "PNS Count Tilly",
		"bio": "Cigar-chomping Havenite raider and bold fleet commander known for unorthodox maneuvers.",
		"perk": "-1 MQL on salvos, -15% wedge roll time",
		"drawback": "Flamboyant Gambler: +15% crew stamina drain under fire",
		"entourage": {},
	},
	"javier_giscard": {
		"id": "javier_giscard",
		"name": "Javier Giscard",
		"faction": "haven",
		"gender": "m",
		"portrait_id": "haven/javier_giscard",
		"rarity": "Rare",
		"cost": 18,
		"personality": "steady",
		"preferred_flagship": "PNS Sovereign",
		"bio": "Brilliant Havenite strategist and defensive tactician with an instinct for timing.",
		"perk": "+1 ECM strength, +1.0 point defense power",
		"drawback": "Deliberate Approach: -10% top acceleration",
		"entourage": {},
	},
	"shannon_foraker": {
		"id": "shannon_foraker",
		"name": "Shannon Foraker",
		"faction": "haven",
		"gender": "f",
		"portrait_id": "haven/shannon_foraker",
		"rarity": "Rare",
		"cost": 18,
		"personality": "steady",
		"preferred_flagship": "PNS Mars",
		"bio": "Haven's premier tactical-systems innovator and fire-control prodigy.",
		"perk": "-0.5 s CM lock time, -1 MQL on salvos",
		"drawback": "Systems Obsession: +15% crew stamina drain during prolonged engagements",
		"entourage": {},
	},
	"chien_lu_anderman": {
		"id": "chien_lu_anderman",
		"name": "Chien-lu Anderman",
		"faction": "andermani",
		"gender": "m",
		"portrait_id": "andermani/chien_lu_anderman",
		"rarity": "Legendary",
		"cost": 25,
		"personality": "honourable",
		"preferred_flagship": "SMS Derfflinger",
		"bio": "Grand Duke of Rabenstrange and premier field commander of the Imperial Andermani Navy.",
		"perk": "-1 MQL on salvos, +1.0 point defense power",
		"drawback": "Imperial Pride: refuses fleet strike orders",
		"entourage": {},
	},
	"alfredo_yu": {
		"id": "alfredo_yu",
		"name": "Alfredo Yu",
		"faction": "silesia",
		"gender": "m",
		"portrait_id": "polities/alfredo_yu",
		"rarity": "Rare",
		"cost": 18,
		"personality": "honourable",
		"preferred_flagship": "GNS Madrigal",
		"bio": "Former Havenite battlecruiser captain famed for bold commerce raiding and cool seamanship.",
		"perk": "-15% wedge roll time, +1 ECM strength",
		"drawback": "Cautious Hands: +1 MQL at close range (<= 28 hexes)",
		"entourage": {},
	},
	"andre_warnecke": {
		"id": "andre_warnecke",
		"name": "Andre Warnecke",
		"faction": "pirates",
		"gender": "m",
		"portrait_id": "pirates/andre_warnecke",
		"rarity": "Rare",
		"cost": 18,
		"personality": "hardline",
		"preferred_flagship": "PSN Warnecke's Pride",
		"bio": "Notorious Silesian corsair commodore who preyed on Manticoran merchant convoys until encountering HMAMC Wayfarer.",
		"perk": "-1 MQL on salvos, -15% wedge roll time",
		"drawback": "Raider Hubris: refuses fleet strike orders; +15% crew stamina drain under fire",
		"entourage": {},
	},
}

const RARE_ORDER := [
	"honor_harrington", "michelle_henke", "alistair_mckeon", "mark_sarnow", "aivars_terekhov",
	"thomas_theisman", "lester_tourville", "javier_giscard", "shannon_foraker",
	"chien_lu_anderman", "alfredo_yu", "andre_warnecke",
	"iron_duke", "ice_queen", "mad_dog", "ghost_captain", "gunnery_ace", "old_salt",
]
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
	if cid in ["iron_duke", "gunnery_ace", "honor_harrington", "michelle_henke", "aivars_terekhov", "lester_tourville", "shannon_foraker", "chien_lu_anderman", "andre_warnecke"]:
		mod -= 1
	elif cid in ["ghost_captain", "mark_sarnow", "alfredo_yu"] and range_hexes <= 28:
		mod += 1
	return mod


static func ewo_ecm_mod(ship: Dictionary) -> int:
	var mod := 0
	if has_officer_trait(ship, "EWO", "ghost_weaver"):
		mod += 1
	if has_officer_trait(ship, "EWO", "noisy_array"):
		mod -= 1
	var cid := ship_character_id(ship)
	if cid in ["iron_duke", "ghost_captain", "mark_sarnow", "thomas_theisman", "javier_giscard", "alfredo_yu"]:
		mod += 1
	return mod


static func ato_pd_mod(ship: Dictionary) -> float:
	var mod := 0.0
	if has_officer_trait(ship, "ATO", "steady_track"):
		mod += 0.5
	if ship_character_id(ship) in ["mad_dog", "honor_harrington", "javier_giscard", "chien_lu_anderman"]:
		mod += 1.0
	return mod


static func ato_lock_mod(ship: Dictionary) -> float:
	var mod := 0.0
	if has_officer_trait(ship, "ATO", "quick_lock"):
		mod -= 0.5
	if has_officer_trait(ship, "ATO", "tunnel_vision"):
		mod += 0.5
	if ship_character_id(ship) in ["ghost_captain", "mark_sarnow", "shannon_foraker"]:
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
	if ship_character_id(ship) in ["ice_queen", "michelle_henke", "lester_tourville", "alfredo_yu", "andre_warnecke"]:
		mult *= 0.85
	return mult


static func eng_dc_mod(ship: Dictionary) -> int:
	var mod := 0
	if has_officer_trait(ship, "ENG", "miracle_worker"):
		mod += 1
	if has_officer_trait(ship, "ENG", "cautious_eng"):
		mod -= 1
	var cid := ship_character_id(ship)
	if cid in ["ice_queen", "old_salt", "honor_harrington", "alistair_mckeon", "thomas_theisman"]:
		mod += 1
	return mod


static func has_co_trait(ship: Dictionary, trait_id: String) -> bool:
	var cap: Dictionary = ship.get("captain", {}) as Dictionary
	if cap.is_empty() or str(cap.get("casualty", "")) != "":
		return false
	if Array(cap.get("traits", [])).has(trait_id):
		return true
	if trait_id == "treecat_bond" and str(cap.get("character_id", "")) == "honor_harrington":
		return true
	return false


static func mistake_mod(ship: Dictionary, role: String = "") -> int:
	var mod := 0
	var cid := ship_character_id(ship)
	if cid in ["mad_dog", "alistair_mckeon", "thomas_theisman"]:
		mod -= 2
	elif cid in ["gunnery_ace", "aivars_terekhov"] and role == "TAC":
		mod -= 2
	if has_co_trait(ship, "treecat_bond"):
		mod -= 2
	if bool(ship.get("statesec_commissar", false)):
		mod += 4
	return mod


static func stamina_drain_mult(ship: Dictionary) -> float:
	var cid := ship_character_id(ship)
	if cid == "ice_queen":
		return 1.25
	if cid in ["michelle_henke", "shannon_foraker"]:
		return 1.15
	return 1.0


static func stamina_hit_mult(ship: Dictionary) -> float:
	var cid := ship_character_id(ship)
	var mult := 1.0
	if cid == "old_salt":
		mult = 0.75
	elif cid in ["gunnery_ace", "honor_harrington", "aivars_terekhov", "lester_tourville", "andre_warnecke"]:
		mult = 1.15
	if has_co_trait(ship, "treecat_bond"):
		mult *= 0.80
	return mult


static func accel_mult(ship: Dictionary) -> float:
	if ship_character_id(ship) in ["old_salt", "alistair_mckeon", "thomas_theisman", "javier_giscard"]:
		return 0.90
	return 1.0


static func refuses_strike_order(ship: Dictionary) -> bool:
	var cid := ship_character_id(ship)
	return cid in ["mad_dog", "gunnery_ace", "honor_harrington", "aivars_terekhov", "chien_lu_anderman", "andre_warnecke"]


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
