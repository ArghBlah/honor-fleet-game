# Who gets to make a surrender demand decision. Pure logic, no scene.
# Order: the player's flagship first, then the other ships by tonnage, heaviest first. Ties keep the order listed.
# Decider: the highest-ranking officer on the first surviving ship in that order. Ties between officers
# on the same ship go to the first one listed (captain first).
class_name CommandChain
extends RefCounted

# US-style rank names for both navies (Havenite names are not in the source books; the game uses US ranks).
const RANKS := [
	"Ensign",
	"Lieutenant (junior grade)",
	"Lieutenant",
	"Lieutenant Commander",
	"Commander",
	"Captain",
	"Commodore",
	"Rear Admiral",
	"Vice Admiral",
	"Admiral",
]


# ships: Array of {"id": String, "tons": int}, listed in the order the ships were deployed.
# flagship_id: the ship the player put at #1 (may be empty; then the heaviest ship leads).
# Returns the ship ids in command order.
static func order(ships: Array, flagship_id: String) -> Array[String]:
	var rest: Array = []
	var flag: String = ""
	for i in range(ships.size()):
		var sid := str(ships[i]["id"])
		if sid == flagship_id and flag == "":
			flag = sid
		else:
			rest.append({"id": sid, "tons": int(ships[i]["tons"]), "index": i})
	# Stable sort by tonnage (heaviest first), keeping deployment order for equal tonnage.
	rest.sort_custom(func(a, b) -> bool:
		if int(a["tons"]) != int(b["tons"]):
			return int(a["tons"]) > int(b["tons"])
		return int(a["index"]) < int(b["index"]))
	var result: Array[String] = []
	if flag != "":
		result.append(flag)
	for entry in rest:
		result.append(str(entry["id"]))
	return result


# The ship that makes the decision: the first surviving ship in command order.
# alive: ship id -> bool. Returns "" if no ship survives.
static func decider_ship(command_order: Array, alive: Dictionary) -> String:
	for sid in command_order:
		if bool(alive.get(str(sid), false)):
			return str(sid)
	return ""


# The rank tier (0 = Ensign ... 9 = Admiral) of the officer who decides. officer_ranks: ship id ->
# Array of rank tiers, captain first. Returns -1 if the ship has no officers listed.
static func decider_rank(decider: String, officer_ranks: Dictionary) -> int:
	var tiers: Array = officer_ranks.get(decider, [])
	if tiers.is_empty():
		return -1
	var best := int(tiers[0])
	for t in tiers:
		if int(t) > best:
			best = int(t)
	return best
