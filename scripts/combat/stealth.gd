extends RefCounted

# Stealth (Build 89, item 5 of the owner's 2026-12-06 list). Pure logic on a ship dictionary;
# playtest.gd calls these static functions (like silent_running.gd).
#
# A dark ship has its drive and wedge off and coasts ballistically on its last velocity, heading
# held. Only life support and passive sensors run: no sidewalls, ECM, decoys, point defense or
# countermissiles, and no missiles, beams, pings, probes or boarding craft. The other side's passive
# sensors find it only at DETECT_FACTOR of their usual range (book wedge-down rule, B5.145: a tenth;
# ships 140 -> 14 hexes, probes and satellites 80 -> 8). Pings still find it.
#
# Waking up takes READY_AT_S, in steps (owner): reactors first (seen at WAKE_DETECT_FACTOR of range),
# drive and wedge at DRIVE_AT_S (seen at full range), defenses at DEFENSES_AT_S, weapons at READY_AT_S.
# Firing never ends stealth: it simply can't be done until the ship is fully ready (owner).
#
# State in s["stealth"]: "off", "dark" or "waking"; s["stealth_wake_t0"] is when waking began;
# s["stealth_step"] is the last step reached while waking ("reactor", "drive", "defenses").

const DETECT_FACTOR := 0.1        # HOUSE (owner, B5.145): found at a tenth of the usual passive range
const WAKE_DETECT_FACTOR := 0.5   # HOUSE: reactors coming up, found at the silent-running range
const DRIVE_AT_S := 10.0          # HOUSE (owner): drive and wedge back after 10 s
const DEFENSES_AT_S := 20.0       # HOUSE (owner): sidewalls, ECM, PD, CMs back after 20 s
const READY_AT_S := 30.0          # HOUSE (owner): weapons and active sensors back after 30 s


static func mode(s: Dictionary) -> String:
	return str(s.get("stealth", "off"))


static func is_dark(s: Dictionary) -> bool:
	return mode(s) == "dark"


static func is_waking(s: Dictionary) -> bool:
	return mode(s) == "waking"


static func active(s: Dictionary) -> bool:
	return mode(s) != "off"


static func woken_for(s: Dictionary, now: float) -> float:
	if not is_waking(s):
		return 0.0
	return maxf(0.0, now - float(s.get("stealth_wake_t0", now)))


# Passive range at which the other side finds this ship (pass the usual range).
static func detect_range(base: float, s: Dictionary, now: float) -> float:
	if is_dark(s):
		return base * DETECT_FACTOR
	if is_waking(s) and woken_for(s, now) < DRIVE_AT_S:
		return base * WAKE_DETECT_FACTOR
	return base


static func drive_on(s: Dictionary, now: float) -> bool:
	if is_dark(s):
		return false
	return not is_waking(s) or woken_for(s, now) >= DRIVE_AT_S


static func defenses_on(s: Dictionary, now: float) -> bool:
	if is_dark(s):
		return false
	return not is_waking(s) or woken_for(s, now) >= DEFENSES_AT_S


static func weapons_on(s: Dictionary) -> bool:
	return not active(s)


# What the ship is waiting for next while waking, and how long: {"what": "drive", "left": 4.2}.
# Empty while dark or fully ready.
static func next_step(s: Dictionary, now: float) -> Dictionary:
	if not is_waking(s):
		return {}
	var t := woken_for(s, now)
	if t < DRIVE_AT_S:
		return {"what": "drive", "left": DRIVE_AT_S - t}
	if t < DEFENSES_AT_S:
		return {"what": "defenses", "left": DEFENSES_AT_S - t}
	return {"what": "weapons", "left": maxf(0.0, READY_AT_S - t)}


# Seconds until full readiness (0 when off; READY_AT_S while still dark).
static func ready_left(s: Dictionary, now: float) -> float:
	if is_dark(s):
		return READY_AT_S
	if is_waking(s):
		return maxf(0.0, READY_AT_S - woken_for(s, now))
	return 0.0


# Go dark. Works from normal or from part-way through waking. True if anything changed.
static func go_dark(s: Dictionary) -> bool:
	if is_dark(s):
		return false
	s["stealth"] = "dark"
	s["stealth_wake_t0"] = 0.0
	s["stealth_step"] = ""
	return true


# Start waking up. True if the ship was dark.
static func wake(s: Dictionary, now: float) -> bool:
	if not is_dark(s):
		return false
	s["stealth"] = "waking"
	s["stealth_wake_t0"] = now
	s["stealth_step"] = "reactor"
	return true


# Each tick: returns the step just reached ("drive", "defenses" or "ready"), or "".
static func step(s: Dictionary, now: float) -> String:
	if not is_waking(s):
		return ""
	var t := woken_for(s, now)
	var last := str(s.get("stealth_step", "reactor"))
	if t >= READY_AT_S:
		reset(s)
		return "ready"
	if t >= DEFENSES_AT_S and last != "defenses":
		s["stealth_step"] = "defenses"
		return "defenses"
	if t >= DRIVE_AT_S and last == "reactor":
		s["stealth_step"] = "drive"
		return "drive"
	return ""


static func reset(s: Dictionary) -> void:
	s["stealth"] = "off"
	s["stealth_wake_t0"] = 0.0
	s["stealth_step"] = ""
