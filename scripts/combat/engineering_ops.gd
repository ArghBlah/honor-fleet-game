extends RefCounted

# Engineering ships: which ship carries minefields and satellites.
# Moved out of playtest.gd (Build 80). Same rules, same code; the only change is that it reaches
# the battle state through `g` (the playtest scene). Calls and variables of playtest.gd read as g.something.


var g


func _init(host) -> void:
	g = host

func _is_engineering(s: Dictionary) -> bool:
	return bool(s["data"].get("engineering", false))

func _assign_engineering_stores() -> void:
	for side_ships in [g.friendlies, g.hostiles]:
		var has_eng = false
		for s in side_ships:
			if _is_engineering(s):
				has_eng = true
				break
		if not has_eng:
			if side_ships == g.friendlies and not g.friendlies.is_empty():
				g._log("[color=gray]No engineering ship in your fleet: every ship carries its old %d minefield%s and %d satellite%s for now.[/color]" % [g.MINES_PER_SHIP, "" if g.MINES_PER_SHIP == 1 else "s", g.SATS_PER_SHIP, "" if g.SATS_PER_SHIP == 1 else "s"])
			continue
		for s in side_ships:
			if _is_engineering(s):
				s["mines_left"] = int(s["data"].get("mines", g.ENG_MINES))
				s["sats_left"] = int(s["data"].get("satellites", g.ENG_SATS))
			else:
				s["mines_left"] = 0
				s["sats_left"] = 0
		if side_ships == g.friendlies:
			var parts = PackedStringArray()
			for s in side_ships:
				if _is_engineering(s):
					parts.append("%s (%d minefields, %d satellites)" % [s["name"], int(s["mines_left"]), int(s["sats_left"])])
			g._log("[color=gray]Engineering ships: %s. The battle line carries no mines or satellites.[/color]" % ", ".join(parts))
