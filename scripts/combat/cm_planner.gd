extends RefCounted

# Countermissile targeting (Build 70, section 6e item 1). Pure rules; playtest.gd supplies the numbers.
#
# Each ship with ready launchers looks at every incoming salvo it may engage and picks the one most
# likely to hurt: the missiles expected to get past ECM and point defense ("leakers"), less what its
# own side's countermissiles already in flight should kill, weighted up for salvos close to impact
# (the last chance to engage them) and for salvos aimed at the ship itself.
# It then commits the smallest share of its array expected to kill the posture's goal share of
# those leakers, never more than the posture allows or the magazine (above the reserve) holds.
#
# At intercept the array can lose lock: some of it never reaches the salvo. Poor crews lose lock
# more often, and ships whose sensors are fouled (ECM missiles, not built yet) much more often.

# Posture: [share of leakers to aim to kill, largest share of the array to commit]
const POSTURE_GOAL := {
	"light": [0.5, 50],
	"standard": [0.8, 100],
	"heavy": [1.0, 100],
}
const SELF_WEIGHT := 1.5          # HOUSE: a salvo aimed at this ship counts half again
const CLOSE_ETA_S := 10.0         # HOUSE: salvos this close to impact (seconds) count up to double
# Chance (%) an array loses lock on the way in, by the launching ship's ATO grade.
const LOSE_LOCK_PCT := {"POOR": 25, "AVG": 12, "VETERAN": 6, "ELITE": 3}
const FOULED_LOCK_PCT := 25       # HOUSE: added while the ship's sensors are fouled
const LOCK_LOSS_MIN := 0.35       # a lost lock leaves this to LOCK_LOSS_MAX of the array effective
const LOCK_LOSS_MAX := 0.75


static func threat(leakers: float, eta_s: float, aimed_at_self: bool) -> float:
	if leakers <= 0.0:
		return 0.0
	var urgency := 2.0 - clampf(eta_s / CLOSE_ETA_S, 0.0, 1.0)
	return leakers * urgency * (SELF_WEIGHT if aimed_at_self else 1.0)


# Index of the most threatening candidate, or -1. Each candidate: {"leakers", "eta", "self"}.
static func pick(candidates: Array) -> int:
	var best := -1
	var best_score := 0.0
	for i in range(candidates.size()):
		var c: Dictionary = candidates[i]
		var score := threat(float(c["leakers"]), float(c["eta"]), bool(c["self"]))
		if score > best_score:
			best_score = score
			best = i
	return best


# Share (10..100, steps of 10) to commit, or 0 to hold.
#   kills_by_share: expected kills for shares 10, 20, ... 100 (10 entries)
#   cost_by_share:  countermissiles each of those shares uses (10 entries)
#   spare:          countermissiles above the reserve
static func choose_share(posture: String, leakers: float, kills_by_share: Array, cost_by_share: Array, spare: int) -> int:
	var row: Array = POSTURE_GOAL.get(posture, [0.0, 0])
	var cap := int(row[1])
	if cap <= 0 or leakers <= 0.0:
		return 0
	var goal := maxf(1.0, leakers * float(row[0]))
	var best_affordable := 0
	for i in range(kills_by_share.size()):
		var share := (i + 1) * 10
		if share > cap or int(cost_by_share[i]) > spare:
			break
		best_affordable = share
		if float(kills_by_share[i]) >= goal:
			return share
	# Can't reach the goal: commit as much as is allowed and affordable.
	return best_affordable


static func default_custom_table() -> Dictionary:
	return {"small_pct": 30, "med_pct": 60, "large_pct": 100, "reserve_pct": 15, "cover_escorts": true}


static func sanitize_custom_table(raw: Variant) -> Dictionary:
	var d: Dictionary = (raw as Dictionary) if typeof(raw) == TYPE_DICTIONARY else {}
	var sm: int = clampi(int(round(float(d.get("small_pct", 30)) / 10.0)) * 10, 0, 100)
	var md: int = clampi(int(round(float(d.get("med_pct", 60)) / 10.0)) * 10, 0, 100)
	var lg: int = clampi(int(round(float(d.get("large_pct", 100)) / 10.0)) * 10, 0, 100)
	var rv: int = clampi(int(d.get("reserve_pct", 15)), 0, 80)
	var cov: bool = bool(d.get("cover_escorts", true))
	return {"small_pct": sm, "med_pct": md, "large_pct": lg, "reserve_pct": rv, "cover_escorts": cov}


static func choose_share_custom(table: Dictionary, salvo_n: int, leakers: float, kills_by_share: Array, cost_by_share: Array, spare: int) -> int:
	var cap: int = int(table.get("small_pct", 30))
	if salvo_n >= 11:
		cap = int(table.get("large_pct", 100))
	elif salvo_n >= 5:
		cap = int(table.get("med_pct", 60))
	if cap <= 0 or leakers <= 0.0 or spare <= 0:
		return 0
	var goal: float = maxf(1.0, leakers * 0.85)
	var best_affordable: int = 0
	for i in range(kills_by_share.size()):
		var share: int = (i + 1) * 10
		if share > cap or int(cost_by_share[i]) > spare:
			break
		best_affordable = share
		if float(kills_by_share[i]) >= goal:
			return share
	return best_affordable


static func lose_lock_chance(ato_grade: String, fouled: bool) -> int:
	return int(LOSE_LOCK_PCT.get(ato_grade, 12)) + (FOULED_LOCK_PCT if fouled else 0)


# The expected share of an array that stays effective, for planning.
static func expected_lock(ato_grade: String, fouled: bool) -> float:
	var p := float(lose_lock_chance(ato_grade, fouled)) / 100.0
	return 1.0 - p * (1.0 - (LOCK_LOSS_MIN + LOCK_LOSS_MAX) / 2.0)


# At intercept: 1.0, or the share of the array that still reaches the salvo after losing lock.
static func roll_lock(ato_grade: String, fouled: bool, rng: RandomNumberGenerator) -> float:
	if rng.randi_range(1, 100) > lose_lock_chance(ato_grade, fouled):
		return 1.0
	return rng.randf_range(LOCK_LOSS_MIN, LOCK_LOSS_MAX)
