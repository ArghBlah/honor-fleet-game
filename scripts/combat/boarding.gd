extends RefCounted
# Build 76: Marine boarding craft and the fight aboard (HOUSE rules; owner decisions 2026-12-05,
# PROJECT_NOTES section 6e item 6). Rules only: no scene access. playtest.gd owns the craft list,
# flight, defensive fire, drawing and logging, and calls these functions.
#
# - Craft per ship scale with the Marines in the ship data: one craft per MARINES_PER_CRAFT,
#   at most MAX_CRAFT. A ship with fewer Marines than one craft load carries none.
# - Boarding can be tried against any enemy ship, struck, disabled or still fighting.
# - Boarders get one slight bonus (not stacking) if the target has struck, is disabled, or was
#   caught at ease when the craft were launched at it.
# - The fight aboard runs in rounds. Each side wounds the other in proportion to its strength, and
#   "control" (0-100, the share of the ship the boarders hold) swings toward whoever is winning.
#   Defenders counterattack: control can fall back, and boarders who lose all control are thrown off.
#   Even after a capture, hidden holdouts can rise for a while and try to retake their ship.

const MARINES_PER_CRAFT := 40      # one assault craft carries a platoon
const MAX_CRAFT := 6
const CRAFT_SPEED := 3.0           # hexes per second on top of the target's own velocity (missiles: 6)
const CRAFT_LIFE_S := 90.0         # reaction mass: a craft that hasn't docked by then is lost
const LAUNCH_RANGE := 60.0         # craft are launched only at a target within this range
const DOCK_RANGE := 0.8            # hexes: close enough to dock
const CRAFT_CMS := 2               # countermissiles carried as decoys
const CRAFT_ECM := 0.7             # hit chance against a craft is multiplied by this
const CM_SAVE_CHANCE := 50         # % a decoy countermissile spoils one hit that would have killed it

const DEFENSE_RANGE := 25.0        # hexes: ships this close to a craft shoot at it
const KILL_PER_PD_BOX := 1.5       # % per second per working PD box of one defending ship
const KILL_CAP := 18.0             # % per second at most from one defending ship
const STRUCK_FIRE := 0.0           # a struck ship doesn't shoot

# Build 131: Hardened orbital stations & forts resist capture with heavy layered PD unless
# screened by EW/ECM jamming, decoys, or suppressive salvos.
const STATION_DEFENSE_RANGE := 36.0
const STATION_PD_MULT := 2.6
const STATION_KILL_CAP := 48.0
const STATION_UNSCREENED_CM_SAVE := 25
const STATION_EW_PD_MULT := 0.45
const STATION_DECOY_PD_MULT := 0.65
const STATION_SALVO_PD_MULT := 0.55
const STATION_MIN_PD_MULT := 0.18
const SALVO_SUPPRESS_S := 6.0

const ROUND_S := 5.0               # game seconds per round of fighting aboard
const LOSS_RATE := 0.12            # each side's casualties per round: this share of the other's strength
const CONTROL_SWING := 30.0        # most control can move in one round
const CREW_FIGHT := 0.2            # a ship's rating counts as a fifth of a Marine in a fight
const BONUS := 1.2                 # the slight bonus (struck, disabled or surprised)
const START_CONTROL := 15.0        # the boarders' foothold when they dock
const HOLDOUT_SHARE := 0.5         # share of the beaten defenders who hide and fight on after a capture
const HOLDOUT_S := 40.0            # how long holdouts can rise after a capture
const HOLDOUT_CHANCE := 25         # % per round that holdouts counterattack
const INTEL_HOLD_S := 60.0         # a captured ship's tactical plot: enemy positions until codes change


# Craft a ship carries, from its Marines.
static func craft_for(marines: int) -> int:
	return clampi(floori(float(marines) / float(MARINES_PER_CRAFT)), 0, MAX_CRAFT)


# Fighting strength of a ship's own people: its Marines at full value, its ratings at CREW_FIGHT.
static func defender_strength(marines_aboard: int, enlisted: int) -> float:
	return float(maxi(0, marines_aboard)) + float(maxi(0, enlisted)) * CREW_FIGHT


# The bonus reason for a target, or "" for none. Struck beats disabled beats surprised (no stacking).
static func bonus_reason(struck: bool, disabled: bool, surprised: bool) -> String:
	if struck:
		return "struck"
	if disabled:
		return "disabled"
	if surprised:
		return "caught unaware"
	return ""


# % chance per second one defending ship kills a craft, before the craft's ECM and decoys.
static func kill_chance(pd_boxes: int, at_ease: bool, struck: bool) -> float:
	if struck or at_ease:
		return 0.0
	return minf(KILL_CAP, KILL_PER_PD_BOX * float(pd_boxes))


# Build 131: True for hardened orbital stations, starbases, and orbital fortresses.
static func is_hardened_station(ship: Dictionary) -> bool:
	if ship.is_empty():
		return false
	if bool(ship.get("is_station", false)):
		return true
	var data: Dictionary = ship.get("data", {}) if ship.get("data") is Dictionary else {}
	if bool(data.get("is_station", false)):
		return true
	var stype: String = str(data.get("type", ship.get("type", ""))).to_upper()
	if stype == "SB" or stype == "FORT" or stype == "STATION" or stype == "OF":
		return true
	var cid: String = str(data.get("class_id", ship.get("class_id", ""))).to_lower()
	return cid.contains("schronienie") or cid.contains("station") or cid.contains("fort")


static func defense_range_for(defender: Dictionary) -> float:
	return STATION_DEFENSE_RANGE if is_hardened_station(defender) else DEFENSE_RANGE


# Build 131: Screening profile for a boarding craft approaching a hardened station.
# Unscreened layered PD burns through lone craft ECM and halves decoy effectiveness;
# EW/ECM jamming, friendly decoys, or suppressive salvos degrade station PD and restore craft survivability.
static func station_screen_profile(ew_jammed: bool, decoy_screened: bool, salvo_suppressed: bool) -> Dictionary:
	var pd_mult: float = 1.0
	var reasons := PackedStringArray()
	if ew_jammed:
		pd_mult *= STATION_EW_PD_MULT
		reasons.append("EW jammed")
	if decoy_screened:
		pd_mult *= STATION_DECOY_PD_MULT
		reasons.append("decoy screen")
	if salvo_suppressed:
		pd_mult *= STATION_SALVO_PD_MULT
		reasons.append("suppressive salvo")
	var screened: bool = not reasons.is_empty()
	if screened:
		pd_mult = maxf(STATION_MIN_PD_MULT, pd_mult)
	return {
		"pd_mult": pd_mult,
		"screened": screened,
		"cm_save_chance": CM_SAVE_CHANCE if screened else STATION_UNSCREENED_CM_SAVE,
		"craft_ecm": CRAFT_ECM if screened else 1.0,
		"reasons": Array(reasons),
	}


# Build 131: Effective % per second chance that defender destroys a boarding craft,
# incorporating hardened station layered PD and any active screening profile.
static func kill_chance_for(defender: Dictionary, pd_boxes: int, at_ease: bool, struck: bool, screen: Dictionary = {}) -> float:
	if struck or at_ease or pd_boxes <= 0:
		return 0.0
	if not is_hardened_station(defender):
		return kill_chance(pd_boxes, at_ease, struck) * CRAFT_ECM
	var base_kill: float = minf(STATION_KILL_CAP, KILL_PER_PD_BOX * float(pd_boxes) * STATION_PD_MULT)
	var pd_mult: float = float(screen.get("pd_mult", 1.0))
	var craft_ecm: float = float(screen.get("craft_ecm", 1.0))
	return clampf(base_kill * pd_mult * craft_ecm, 0.0, 95.0)


# One round of fighting aboard. fight: {"marines": float, "defenders": float, "control": float,
# "bonus": String}. rng: a RandomNumberGenerator. Returns {"marines_lost", "defenders_lost",
# "control_change", "result": "" | "captured" | "repelled"} and updates fight in place.
static func fight_round(fight: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var marines := float(fight["marines"])
	var defenders := float(fight["defenders"])
	var bonus := BONUS if str(fight.get("bonus", "")) != "" else 1.0
	var atk := marines * bonus * rng.randf_range(0.75, 1.25)
	var def := defenders * rng.randf_range(0.75, 1.25)
	var def_lost := minf(defenders, atk * LOSS_RATE)
	var atk_lost := minf(marines, def * LOSS_RATE)
	fight["marines"] = marines - atk_lost
	fight["defenders"] = defenders - def_lost
	var total := atk + def
	var swing := 0.0 if total <= 0.0 else CONTROL_SWING * (atk - def) / total
	fight["control"] = clampf(float(fight["control"]) + swing, 0.0, 100.0)
	var result := ""
	if float(fight["marines"]) < 1.0 or float(fight["control"]) <= 0.0:
		result = "repelled"
	elif float(fight["defenders"]) < 1.0 or float(fight["control"]) >= 100.0:
		result = "captured"
	return {"marines_lost": atk_lost, "defenders_lost": def_lost, "control_change": swing, "result": result}


# After a capture: does a holdout counterattack this round? Then it is fought as a fresh fight
# (holdouts as attackers, the prize crew defending at full Marine value, no bonus).
static func holdouts_rise(holdouts: float, rng: RandomNumberGenerator) -> bool:
	return holdouts >= 1.0 and rng.randi_range(1, 100) <= HOLDOUT_CHANCE
