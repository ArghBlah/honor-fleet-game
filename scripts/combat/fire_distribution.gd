extends RefCounted

# Fleet fire distribution (Build 68, section 6e item 2).
# Pure logic: playtest.gd builds the inputs from the battle and applies the result.
#
# Ships firing together spread their missiles over just enough enemy ships to have a good chance of
# destroying at least SHARE of the enemy group, rather than all piling onto one ship.
#
# Inputs
#   shooters: [{"id": String, "missiles": int}]          missiles it can put in the air this cycle
#   targets:  [{"id": String, "need": float, "priority": float}]
#             need: penetrating hits expected to destroy it; priority: higher is engaged first
#   through:  {"shooter_id|target_id": float}           share of a shooter's missiles expected to get
#             through that target's defences (0..1). Missing pairs count as 0.
#   share:    0..1, the share of the enemy group to aim to destroy. 0 = no spreading.
# Result: {shooter_id: target_id}, every shooter with missiles assigned to exactly one target.
#
# Method
#   1. Targets are taken in priority order.
#   2. Each target gets shooters (the best placed for it first) until the hits expected to get through
#      reach need x OVERKILL. Then the next target.
#   3. The first `minimum_targets(share, n)` targets are always engaged (if there are shooters left).
#      Beyond that, a further target is only started if the shooters still free can destroy it on
#      their own; otherwise they reinforce the targets already engaged, least certain first.
#   4. A target the whole fleet can't destroy simply takes everyone who is left.

const OVERKILL := 1.25   # HOUSE: aim for a quarter more hits than the estimate needs (defences vary)


static func minimum_targets(share: float, living: int) -> int:
	if living <= 0:
		return 0
	if share <= 0.0:
		return 1
	return clampi(int(ceil(share * float(living) - 0.0001)), 1, living)


static func expected_hits(shooter: Dictionary, target_id: String, through: Dictionary) -> float:
	return float(shooter["missiles"]) * float(through.get("%s|%s" % [shooter["id"], target_id], 0.0))


static func plan(shooters: Array, targets: Array, through: Dictionary, share: float) -> Dictionary:
	var result := {}
	var free: Array = shooters.filter(func(s) -> bool: return int(s["missiles"]) > 0)
	if free.is_empty() or targets.is_empty():
		return result
	var order: Array = targets.duplicate()
	order.sort_custom(func(a, b) -> bool: return float(a["priority"]) > float(b["priority"]))
	if share <= 0.0:
		# No spreading: everyone on the top target.
		for s in free:
			result[str(s["id"])] = str(order[0]["id"])
		return result
	var must := minimum_targets(share, order.size())
	var engaged: Array = []      # [target, hits planned]
	for i in range(order.size()):
		if free.is_empty():
			break
		var t: Dictionary = order[i]
		var tid := str(t["id"])
		var goal := float(t["need"]) * OVERKILL
		if i >= must:
			# Optional extra target: only if the free shooters can destroy it by themselves.
			var could := 0.0
			for spare in free:
				could += expected_hits(spare, tid, through)
			if could < goal:
				break
		# Best placed shooters for this target first.
		free.sort_custom(func(a, b) -> bool: return expected_hits(a, tid, through) > expected_hits(b, tid, through))
		var planned := 0.0
		while not free.is_empty() and planned < goal:
			var picked: Dictionary = free.pop_front()
			result[str(picked["id"])] = tid
			planned += expected_hits(picked, tid, through)
		engaged.append([t, planned])
	# Anyone still free reinforces the engaged target furthest from its goal.
	for s in free:
		var worst := -1
		var worst_ratio := INF
		for k in range(engaged.size()):
			var t: Dictionary = engaged[k][0]
			var ratio := float(engaged[k][1]) / maxf(0.001, float(t["need"]) * OVERKILL)
			if ratio < worst_ratio:
				worst_ratio = ratio
				worst = k
		if worst < 0:
			worst = 0
			engaged.append([order[0], 0.0])
		var tgt: Dictionary = engaged[worst][0]
		result[str(s["id"])] = str(tgt["id"])
		engaged[worst][1] = float(engaged[worst][1]) + expected_hits(s, str(tgt["id"]), through)
	return result


# How many distinct targets a plan engages.
static func targets_engaged(assignment: Dictionary) -> int:
	var seen := {}
	for sid in assignment.keys():
		seen[str(assignment[sid])] = true
	return seen.size()
