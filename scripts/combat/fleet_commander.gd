# Enemy fleet commander: once per cycle it looks at the whole battle and gives each enemy ship a
# target, picks escorts for damaged ships and tells badly hurt ships to open the range.
# Pure logic on small summaries ("views"), no scene access, so it is cheap with dozens of ships
# and can be tested headless. Cost per cycle: enemy ships x friendly ships.
extends RefCounted

# HOUSE: commander doctrine (not in the book).
const FOCUS_HULL := 0.55        # a target at or under this hull fraction draws focused fire
const OVERWHELM_RATIO := 2.0    # with this many ships per target, everyone focuses anyway
const SPLIT_PENALTY := 1.2      # score cost per ship already on a target when splitting fire
const STICKY_BONUS := 0.4       # a ship keeps its last target unless another is clearly better
const FOCUS_BONUS := 2.0        # pull toward the focus target in focus mode
const RANGE_WEIGHT := 1.0 / 150.0
const WOUNDED_HULL := 0.5       # under this the ship gets an escort if one is free
const WITHDRAW_HULL := 0.3      # under this the ship turns away and opens the range (never the last ship)
const ESCORT_REACH := 60.0      # an escort must be within this many hexes of its ward


# hostile_views: [{"id", "pos", "hull_frac", "alive", "crippled"}]
# friendly_views: [{"id", "pos", "hull_frac", "alive", "known", "threat"}]  (threat = working tubes)
# previous: the last result (for sticky targets and escorts), or {}.
# Returns {"doctrine": "focus"|"split"|"none", "focus_id", "assign": {hostile id: friendly id},
#   "escort": {escort id: ward id}, "withdraw": {hostile id: true}, "blind": bool}
static func plan(hostile_views: Array, friendly_views: Array, previous: Dictionary) -> Dictionary:
	var result := {"doctrine": "none", "focus_id": "", "assign": {}, "escort": {}, "withdraw": {}, "blind": false}
	var ours: Array = hostile_views.filter(func(v) -> bool: return bool(v["alive"]))
	var targets: Array = friendly_views.filter(func(v) -> bool: return bool(v["alive"]) and bool(v.get("known", true)))
	if targets.is_empty():
		# Nothing on sensors: steer for the last known positions of whatever is alive.
		targets = friendly_views.filter(func(v) -> bool: return bool(v["alive"]))
		result["blind"] = true
	if ours.is_empty() or targets.is_empty():
		return result
	ours.sort_custom(func(a, b) -> bool: return str(a["id"]) < str(b["id"]))

	# Fleet centre, for judging which targets are close to the whole squadron.
	var centre := Vector2.ZERO
	for v in ours:
		centre += Vector2(v["pos"])
	centre /= float(ours.size())
	var max_threat := 1.0
	for t in targets:
		max_threat = maxf(max_threat, float(t.get("threat", 0.0)))

	# How much each target is worth shooting: hurt ships (to finish them) and heavy hitters first.
	var worth := {}
	var best_id := ""
	var best_worth := -INF
	for t in targets:
		var w := (1.0 - float(t["hull_frac"])) * 3.0 + float(t.get("threat", 0.0)) / max_threat * 1.5 - Vector2(t["pos"]).distance_to(centre) / 200.0
		worth[str(t["id"])] = w
		if w > best_worth:
			best_worth = w
			best_id = str(t["id"])

	var best_target: Dictionary = targets.filter(func(t) -> bool: return str(t["id"]) == best_id)[0]
	var focus := float(best_target["hull_frac"]) <= FOCUS_HULL or float(ours.size()) >= OVERWHELM_RATIO * float(targets.size()) or targets.size() == 1
	result["doctrine"] = "focus" if focus else "split"
	result["focus_id"] = best_id if focus else ""

	var old_assign: Dictionary = previous.get("assign", {})
	var on_target := {}
	for v in ours:
		var hid := str(v["id"])
		var pick := ""
		var pick_score := -INF
		for t in targets:
			var tid := str(t["id"])
			var score: float = float(worth[tid]) - Vector2(v["pos"]).distance_to(Vector2(t["pos"])) * RANGE_WEIGHT
			if focus and tid == best_id:
				score += FOCUS_BONUS
			if not focus:
				score -= SPLIT_PENALTY * float(on_target.get(tid, 0))
			if str(old_assign.get(hid, "")) == tid:
				score += STICKY_BONUS
			if score > pick_score:
				pick_score = score
				pick = tid
		result["assign"][hid] = pick
		on_target[pick] = int(on_target.get(pick, 0)) + 1

	# Withdraw and escorts: the most damaged ship gets the nearest healthy ship as escort.
	var wounded: Array = []
	var healthy: Array = []
	for v in ours:
		var frac := float(v["hull_frac"])
		if frac < WITHDRAW_HULL and ours.size() >= 2:
			result["withdraw"][str(v["id"])] = true
		if frac < WOUNDED_HULL or bool(v.get("crippled", false)):
			wounded.append(v)
		else:
			healthy.append(v)
	wounded.sort_custom(func(a, b) -> bool: return float(a["hull_frac"]) < float(b["hull_frac"]))
	var old_escort: Dictionary = previous.get("escort", {})
	var busy := {}
	for ward in wounded:
		var wid := str(ward["id"])
		var chosen := ""
		var chosen_d := INF
		for e in healthy:
			var eid := str(e["id"])
			if busy.has(eid):
				continue
			var d: float = Vector2(e["pos"]).distance_to(Vector2(ward["pos"]))
			if d > ESCORT_REACH:
				continue
			# Keep last cycle's pairing when it is still possible.
			if str(old_escort.get(eid, "")) == wid:
				d -= ESCORT_REACH
			if d < chosen_d:
				chosen_d = d
				chosen = eid
		if chosen != "":
			busy[chosen] = true
			result["escort"][chosen] = wid
	return result


# Re-checks an AI salvo's ballistic mode at launch time: if the range closed inside the ballistic
# floor since cycle start, switch to a powered launch with zero activation delay.
static func resolve_fire_mode(planned_ballistic: bool, planned_activation_delay: float, range_now: float, min_ballistic_range: float) -> Dictionary:
	if planned_ballistic and range_now <= min_ballistic_range:
		return {"ballistic": false, "activation_delay": 0.0, "switched": true}
	return {"ballistic": planned_ballistic, "activation_delay": planned_activation_delay, "switched": false}
