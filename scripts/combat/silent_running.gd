extends RefCounted

# Silent running (Build 65, section 6d item 5, owner's choice of drawbacks).
# Pure logic on a ship dictionary; playtest.gd calls these static functions.
#
# A ship has three emission states, kept in s["silent"]:
#   "loud"    normal: found at the full passive range, full drive.
#   "silent"  emissions cut: the other side's passive sensors find it only at DETECT_FACTOR of
#             their usual range, and the impellers are held to DRIVE_FACTOR of top thrust.
#   "waking"  going loud: emissions are back up (found at full range at once), but the drive is
#             still held down and the crew works at WAKE_MOD until WAKE_S seconds have passed.
# Firing a missile salvo, firing beams or pinging ends silent running at once (it goes to
# "waking"). Countermissiles, point defense, probes, satellites and minefields stay quiet.

const DETECT_FACTOR := 0.5   # HOUSE (owner): a silent ship is found at half range (140 -> 70 hexes)
const DRIVE_FACTOR := 0.25   # HOUSE (owner): a quarter of top thrust (speed and acceleration)
const WAKE_S := 10.0         # HOUSE (owner): one planning cycle to bring everything back up
const WAKE_MOD := -1         # HOUSE: crew actions (ECM, PD, CM lock, crew checks) while going loud


static func mode(s: Dictionary) -> String:
	return str(s.get("silent", "loud"))


static func is_silent(s: Dictionary) -> bool:
	return mode(s) == "silent"


static func is_waking(s: Dictionary) -> bool:
	return mode(s) == "waking"


# Passive range at which the other side finds this ship.
static func detect_range(base: float, s: Dictionary) -> float:
	return base * DETECT_FACTOR if is_silent(s) else base


# Share of top speed and acceleration the drive may use.
static func drive_factor(s: Dictionary) -> float:
	return DRIVE_FACTOR if is_silent(s) or is_waking(s) else 1.0


# The crew's alert modifier while going loud: never better than WAKE_MOD.
static func alert_mod(base: int, s: Dictionary) -> int:
	return mini(base, WAKE_MOD) if is_waking(s) else base


static func wake_left(s: Dictionary, now: float) -> float:
	if not is_waking(s):
		return 0.0
	return maxf(0.0, float(s.get("silent_wake_until", 0.0)) - now)


# Cut emissions. Works from loud or from part-way through going loud. True if anything changed.
static func go_silent(s: Dictionary) -> bool:
	if is_silent(s):
		return false
	s["silent"] = "silent"
	s["silent_wake_until"] = 0.0
	return true


# Start going loud (the player's order, or a launch flare). True if the ship was silent.
static func go_loud(s: Dictionary, now: float) -> bool:
	if not is_silent(s):
		return false
	s["silent"] = "waking"
	s["silent_wake_until"] = now + WAKE_S
	return true


# Each tick: finish going loud once the time is up. True on the tick it finishes.
static func step(s: Dictionary, now: float) -> bool:
	if is_waking(s) and now >= float(s.get("silent_wake_until", 0.0)):
		s["silent"] = "loud"
		s["silent_wake_until"] = 0.0
		return true
	return false


static func reset(s: Dictionary) -> void:
	s["silent"] = "loud"
	s["silent_wake_until"] = 0.0
