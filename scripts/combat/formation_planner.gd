# Formation planner: decides where a formation should sit and which ship takes which station, so
# that forming up (or changing formation in flight) costs the least movement overall. Pure logic,
# no scene access, so it can be tested headless.
#
# The method follows the robotics literature on formation assignment:
# - Which ship goes to which station: the assignment that minimises the sum of squared distances,
#   solved exactly with the Hungarian algorithm (O(n^3), a few milliseconds even for dozens of ships).
#   Minimising squared distance (rather than plain distance) also means the straight-line paths
#   don't cross (Turpin, Michael and Kumar, "CAPT: Concurrent assignment and planning of
#   trajectories for multiple robots", IJRR 2014).
# - Where the formation sits: the formation is free to slide, so it is centred on the ships it
#   gathers (the least-squares position, as in Procrustes analysis). That point doesn't depend on
#   the assignment, so the two parts solve separately.
# - Ships here thrust forward only, so a stationary formation is then pushed forward just far
#   enough that nobody has to turn round and back up (HOUSE).
extends RefCounted

const TYPES := ["none", "abreast", "ahead", "wedge", "echelon", "screen", "wall", "diamond"]


# Station offsets for count ships, in the formation's frame (x ahead, y to starboard). Slot 0 is the
# formation's reference point.
static func slot_offsets(type: String, count: int, spacing: float) -> Array:
	var out: Array = []
	for index in range(count):
		var rank := float(int(float(index + 1) / 2.0))
		var side := 1.0 if index % 2 == 1 else -1.0
		var offset := Vector2.ZERO
		match type:
			"abreast":
				offset = Vector2(0.0, side * rank * spacing)
			"ahead":
				offset = Vector2(-float(index) * spacing, 0.0)
			"wedge":
				offset = Vector2(-rank * spacing, side * rank * spacing)
			"echelon":
				offset = Vector2(-float(index) * spacing, float(index) * spacing)
			"screen":
				if index > 0:
					offset = Vector2.from_angle(TAU * float(index - 1) / float(maxi(1, count - 1))) * spacing
			"wall":
				# Build 261: Honorverse Wall of Battle — staggered double-rank broadside line.
				if index > 0:
					var back_row: bool = (index % 2) == 1
					if back_row:
						var pair_idx: int = int(floor(float(index - 1) / 2.0))
						var lat_rank: float = float(int(floor(float(pair_idx) / 2.0))) + 0.5
						var lat_side: float = 1.0 if (pair_idx % 2) == 0 else -1.0
						offset = Vector2(-spacing * 0.55, lat_side * lat_rank * spacing)
					else:
						var front_idx: int = int(floor(float(index) / 2.0))
						var front_rank: float = float(int(floor(float(front_idx + 1) / 2.0)))
						var front_side: float = 1.0 if (front_idx % 2) == 1 else -1.0
						offset = Vector2(0.0, front_side * front_rank * spacing)
			"diamond":
				# Build 261: Escort Diamond — flagship centered at (0,0) with 360-degree PD escort rings.
				if index > 0:
					var escort_idx: int = index - 1
					var ring: int = int(floor(float(escort_idx) / 8.0)) + 1
					var slot_in_ring: int = escort_idx % 8
					var dist: float = spacing * float(ring)
					var diag: float = dist * 0.72
					match slot_in_ring:
						0:
							offset = Vector2(dist, 0.0)
						1:
							offset = Vector2(0.0, dist)
						2:
							offset = Vector2(0.0, -dist)
						3:
							offset = Vector2(-dist, 0.0)
						4:
							offset = Vector2(diag, diag)
						5:
							offset = Vector2(diag, -diag)
						6:
							offset = Vector2(-diag, diag)
						_:
							offset = Vector2(-diag, -diag)
			_:
				if type != "none":
					offset = Vector2(0.0, side * rank * spacing)
		out.append(offset)
	return out


# positions: ship positions (Vector2). heading: the formation's heading (radians).
# moving: true when the formation is under way (then ships can fall back by slowing down).
# Returns {"anchor": Vector2 (world position of slot 0), "slot_of": Array (ship index -> slot),
#   "cost": float (sum of squared distances), "longest": float (longest single move)}.
static func plan(positions: Array, type: String, spacing: float, heading: float, moving: bool) -> Dictionary:
	var n := positions.size()
	if n == 0:
		return {"anchor": Vector2.ZERO, "slot_of": [], "cost": 0.0, "longest": 0.0}
	var offsets := slot_offsets(type, n, spacing)
	var world_offsets: Array = []
	var mean_offset := Vector2.ZERO
	var mean_pos := Vector2.ZERO
	for k in range(n):
		world_offsets.append((offsets[k] as Vector2).rotated(heading))
		mean_offset += world_offsets[k]
		mean_pos += Vector2(positions[k])
	mean_offset /= float(n)
	mean_pos /= float(n)
	var anchor := mean_pos - mean_offset

	var cost: Array = []
	for i in range(n):
		var row: Array = []
		for k in range(n):
			row.append((anchor + Vector2(world_offsets[k])).distance_squared_to(Vector2(positions[i])))
		cost.append(row)
	var slot_of := hungarian(cost)

	if not moving:
		var ahead := Vector2.from_angle(heading)
		var push := 0.0
		for i in range(n):
			var move: Vector2 = anchor + Vector2(world_offsets[slot_of[i]]) - Vector2(positions[i])
			push = maxf(push, -move.dot(ahead))
		anchor += ahead * push

	var total := 0.0
	var longest := 0.0
	for i in range(n):
		var d := (anchor + Vector2(world_offsets[slot_of[i]])).distance_to(Vector2(positions[i]))
		total += d * d
		longest = maxf(longest, d)
	return {"anchor": anchor, "slot_of": slot_of, "cost": total, "longest": longest}


# Hungarian algorithm (Kuhn-Munkres with potentials) for a square cost matrix.
# Returns an Array where result[row] = the column assigned to that row, minimising the total cost.
static func hungarian(cost: Array) -> Array:
	var n := cost.size()
	var u: Array = []
	var v: Array = []
	var p: Array = []
	var way: Array = []
	for j in range(n + 1):
		u.append(0.0)
		v.append(0.0)
		p.append(0)
		way.append(0)
	for i in range(1, n + 1):
		p[0] = i
		var j0 := 0
		var minv: Array = []
		var used: Array = []
		for j in range(n + 1):
			minv.append(INF)
			used.append(false)
		while true:
			used[j0] = true
			var i0: int = p[j0]
			var delta := INF
			var j1 := 0
			for j in range(1, n + 1):
				if not used[j]:
					var cur: float = float(cost[i0 - 1][j - 1]) - float(u[i0]) - float(v[j])
					if cur < float(minv[j]):
						minv[j] = cur
						way[j] = j0
					if float(minv[j]) < delta:
						delta = float(minv[j])
						j1 = j
			for j in range(n + 1):
				if used[j]:
					u[p[j]] = float(u[p[j]]) + delta
					v[j] = float(v[j]) - delta
				else:
					minv[j] = float(minv[j]) - delta
			j0 = j1
			if int(p[j0]) == 0:
				break
		while true:
			var j_prev: int = way[j0]
			p[j0] = p[j_prev]
			j0 = j_prev
			if j0 == 0:
				break
	var result: Array = []
	result.resize(n)
	for j in range(1, n + 1):
		if int(p[j]) != 0:
			result[int(p[j]) - 1] = j - 1
	return result
