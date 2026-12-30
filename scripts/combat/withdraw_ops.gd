extends RefCounted

# Build 85 (owner request 2026-12-06): the edge of the battle map, ships that leave it, and the
# fleet commander's order to withdraw (both sides).
#
# - The map is a square 24 times the starting distance across (Build 86; it was 3 times), centred between the two sides.
#   A ship that touches the edge leaves the battle as withdrawn. The other side scores a quarter of
#   its points for it (half if it left disabled), but whoever holds the field still takes the hulks and satellites.
# - A withdrawal order goes from the flagship to every ship of its side at light speed. On arrival
#   a ship makes at full burn for the closest edge that is not toward the enemy. Ships of one
#   formation head the same way together. A cancel order travels the same way; the ship then
#   coasts and awaits new orders. Changing a ship's helm orders by hand also ends its withdrawal.
# - The enemy commander decides by fleet strength, losses and personality (_ai_consider_withdraw).
#
# Reaches the battle state through `g` (the playtest scene), like the other combat/*_ops files.

const LightSpeedType = preload("res://scripts/combat/light_speed.gd")

const HALF_FACTOR := 9.0        # half the square's side, in starting distances (side = 18x; 3x until Build 86, 24x in 86, 25% smaller in Build 87)
const EDGE_TOUCH := 1.0         # hexes: a ship this close to the edge has touched it
const AWAY_DOT := 0.5           # an edge whose direction is this close to the enemy's is not "away"
const ORDER_COL := Color(0.75, 0.9, 1.0)
const CANCEL_COL := Color(1.0, 0.85, 0.5)

# Enemy decision (HOUSE). Needs real losses first, then odds that are bad enough.
const AI_MIN_TURN := 3
const AI_MAX_RATIO := 0.5            # its strength / yours must be under this
const AI_LOSS_FRACTION := 0.75       # and its fleet must be down to this share of where it started
const AI_RATIO_SLOPE := 150.0        # % per cycle per unit of ratio below AI_MAX_RATIO
const AI_CRIPPLED_WEIGHT := 25.0     # % added when every ship is crippled
const AI_PERSONALITY := {"steady": 0, "honourable": -10, "cautious": 20, "compassionate": 15, "hardline": -100, "glory": -100}

var g: Control
var ai_start_strength := -1.0


func _init(host: Control) -> void:
	g = host


# ---------- the edge ----------

func half_size() -> float:
	return g.start_range * HALF_FACTOR


func centre() -> Vector2:
	return Vector2(g.start_range * 0.5, 0.0)


# How far a point is inside the nearest edge (negative once outside).
func edge_margin(p: Vector2) -> float:
	var d := p - centre()
	return half_size() - maxf(absf(d.x), absf(d.y))


# The edge a ship at p should make for: the nearest one that does not face the enemy. Returns
# {"normal": outward unit vector, "dist": hexes to it}.
func choose_edge(p: Vector2, enemy_at: Vector2) -> Dictionary:
	var to_enemy_delta: Vector2 = enemy_at - p
	var to_enemy: Vector2 = to_enemy_delta.normalized() if to_enemy_delta.length_squared() > 0.0001 else Vector2.ZERO
	var best := {"normal": Vector2.LEFT, "dist": INF}
	var c := centre()
	for candidate in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var n: Vector2 = candidate
		if to_enemy.length() > 0.0 and n.dot(to_enemy) > AWAY_DOT:
			continue
		var dist: float = half_size() - (p - c).dot(n)
		if dist < float(best["dist"]):
			best = {"normal": n, "dist": dist}
	if float(best["dist"]) == INF:
		var away_delta: Vector2 = p - enemy_at
		var away_n: Vector2 = away_delta.normalized() if away_delta.length_squared() > 0.0001 else Vector2.LEFT
		best = {"normal": away_n, "dist": half_size()}
	return best


# Every tick: ships that touch the edge leave.
func _check_edges() -> void:
	for s in g.fleet:
		if not bool(s["alive"]):
			continue
		if edge_margin(Vector2(s["pos"])) <= EDGE_TOUCH:
			_leave_battle(s)


func _leave_battle(s: Dictionary) -> void:
	s["alive"] = false
	s["withdrawn"] = true
	s["withdrawing"] = false
	s["withdrawn_disabled"] = g._disabled_reason(s) != ""   # Build 86: scored half points if she left disabled
	g._leave_formation(s)
	var mstate: String = str(s.get("mutiny_state", ""))
	if mstate == "simple_mutiny" or mstate == "defected":
		s["mutiny_escaped"] = true
		g._record_event("mutiny_ship_escaped", {"ship_id": str(s["id"]), "name": str(s["name"]), "mutiny_state": mstate})
		g.flash.append({"pos": Vector2(s["pos"]), "text": "MUTINY ESCAPED!", "age": 0.0})
		g._log("[color=#ffbe44][b]MUTINOUS SHIP ESCAPED:[/b] %s crossed the battle-map edge and fled into deep space! (High risk of turning pirate.)[/color]" % str(s["name"]))
	else:
		g._record_event("ship_withdrawn", {"ship_id": str(s["id"]), "name": str(s["name"])})
		g.flash.append({"pos": Vector2(s["pos"]), "text": "WITHDRAWN", "age": 0.0})
		if g._is_hostile(s):
			g._log("[color=#80ff99]%s leaves the battle at the edge of the map.[/color]" % g._shown_name(s))
		else:
			g._log("[color=#80ff99]%s leaves the battle at the edge of the map. She is out of the fight and safe.[/color]" % s["name"])
	g.battle_end_pending = not g._any_alive(g.friendlies) or not g._any_alive(g.hostiles)


# ---------- orders ----------

func _side_ships(side: String) -> Array:
	return g.friendlies if side == "friendly" else g.hostiles


func _any_withdrawing(side: String) -> bool:
	for s in _side_ships(side):
		if bool(s["alive"]) and bool(s.get("withdrawing", false)):
			return true
	for o in g.withdraw_orders:
		if str(o["side"]) == side and not bool(o["cancel"]):
			return true
	return false


# Where the other side is believed to be: its ships this side holds, else where it started.
func _enemy_centre(side: String) -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for e in _side_ships("hostile" if side == "friendly" else "friendly"):
		if not bool(e["alive"]):
			continue
		if side == "friendly" and not g.contact_manager.is_currently_detected("friendly", str(e["id"])):
			continue
		sum += g._ai_believed_pos(e) if side == "hostile" else Vector2(e["pos"])
		n += 1
	if n > 0:
		return sum / float(n)
	return Vector2(g.start_range if side == "friendly" else 0.0, 0.0)


# The flagship sends the order (or its cancellation) to every living ship of the side.
func issue(side: String, cancel: bool) -> int:
	var flag: Dictionary = g._side_decider(_side_ships(side))
	if flag.is_empty() or not bool(flag["alive"]):
		return 0
	var sent := 0
	for t in _side_ships(side):
		if not bool(t["alive"]) or bool(t.get("struck", false)):
			continue
		var lag: float = LightSpeedType.lag_seconds(Vector2(flag["pos"]).distance_to(Vector2(t["pos"])))
		g.withdraw_orders.append({"ship_id": str(t["id"]), "side": side, "cancel": cancel, "flag_name": str(flag["name"]),
			"arrive_t": g.game_time + lag, "enemy_at": _enemy_centre(side)})
		g._add_light_signal(Vector2(flag["pos"]), str(t["id"]), "", lag, CANCEL_COL if cancel else ORDER_COL, "CANCEL" if cancel else "WITHDRAW")
		if side == "hostile":
			g.light_signals[g.light_signals.size() - 1]["src"] = str(flag["id"])
		sent += 1
	return sent


func _on_withdraw_pressed() -> void:
	if g.state != "plan" or g.replay_mode:
		return
	var flag: Dictionary = g._side_decider(g.friendlies)
	if flag.is_empty() or not bool(flag["alive"]):
		return
	var cancel := _any_withdrawing("friendly")
	var sent := issue("friendly", cancel)
	if sent == 0:
		return
	if cancel:
		g._log("[color=#ffd27a]%s orders the fleet to cancel the withdrawal (%d ship%s). The order reaches each ship at light speed; they coast until you give new orders.[/color]" % [flag["name"], sent, "" if sent == 1 else "s"])
	else:
		g._log("[color=#bfe6ff]%s orders the fleet to withdraw (%d ship%s). Each ship makes at full burn for the closest map edge away from the enemy as the order reaches it. Press again to cancel.[/color]" % [flag["name"], sent, "" if sent == 1 else "s"])
	g._update_status()
	g.queue_redraw()


# At light-speed arrival.
func _step_orders() -> void:
	if g.withdraw_orders.is_empty():
		return
	var waiting: Array = []
	for o in g.withdraw_orders:
		if g.game_time < float(o["arrive_t"]):
			waiting.append(o)
			continue
		var t: Dictionary = g._ship(str(o["ship_id"]))
		if t.is_empty() or not bool(t["alive"]):
			continue
		if bool(o["cancel"]):
			_cancel_ship(t)
		else:
			_start_ship(t, Vector2(o["enemy_at"]))
	g.withdraw_orders = waiting


func _unit_of(s: Dictionary) -> Dictionary:
	var form: Dictionary = g._formation_of(s)
	return form["anchor"] if not form.is_empty() and form.has("anchor") else s


func _start_ship(s: Dictionary, enemy_at: Vector2) -> void:
	if bool(s.get("withdrawing", false)):
		return
	var unit := _unit_of(s)
	# A formation shares one edge, chosen from where the formation is, so it stays together.
	var form: Dictionary = g._formation_of(s)
	var normal: Vector2
	if not form.is_empty() and form.has("wd_normal") and g.game_time - float(form.get("wd_set", -999.0)) < 20.0:
		normal = Vector2(form["wd_normal"])
	else:
		normal = Vector2(choose_edge(Vector2(unit["pos"]), enemy_at)["normal"])
		if not form.is_empty():
			form["wd_normal"] = normal
			form["wd_set"] = g.game_time
	s["withdrawing"] = true
	s["wd_normal"] = normal
	s.erase("dest")
	s.erase("waypoints")
	unit.erase("dest")
	unit.erase("waypoints")
	unit["plan_facing"] = normal.angle()
	unit["plan_thrust"] = 1.0
	unit["coast"] = false
	s["plan_facing"] = normal.angle()
	s["plan_thrust"] = 1.0
	s["coast"] = false
	s["wd_set_facing"] = normal.angle()
	if g._is_hostile(s):
		g._log("[color=#80ff99]%s turns for the edge of the map.[/color]" % g._shown_name(s))
	else:
		g._log("%s receives the order to withdraw and makes for the %s edge, %d hexes away." % [s["name"], _edge_word(normal), roundi(float(half_size() - (Vector2(s["pos"]) - centre()).dot(normal)))])


func _cancel_ship(s: Dictionary) -> void:
	if not bool(s.get("withdrawing", false)):
		return
	s["withdrawing"] = false
	var unit := _unit_of(s)
	unit["coast"] = true
	s["coast"] = true
	if g._is_hostile(s):
		g._log("[color=#ffaa55]%s breaks off its withdrawal.[/color]" % g._shown_name(s))
	else:
		g._log("%s cancels its withdrawal and coasts, awaiting orders." % s["name"])


func _edge_word(n: Vector2) -> String:
	if n.x > 0.5:
		return "east"
	if n.x < -0.5:
		return "west"
	return "north" if n.y < 0.0 else "south"


# At the commit: a friendly ship whose helm orders you changed by hand stops withdrawing.
func _check_player_changes() -> void:
	for s in g.friendlies:
		if not bool(s["alive"]) or not bool(s.get("withdrawing", false)):
			continue
		var unit := _unit_of(s)
		var moved := absf(wrapf(float(unit["plan_facing"]) - float(s.get("wd_set_facing", unit["plan_facing"])), -PI, PI)) > 0.02
		if moved or float(unit["plan_thrust"]) < 0.98 or bool(unit.get("coast", false)):
			s["withdrawing"] = false
			g._log("%s takes new helm orders and is no longer withdrawing." % s["name"])


# ---------- the enemy commander ----------

# At each commit: does the enemy commander give up the field? Needs the fleet to be hurt, the odds
# to be bad, and then a roll weighed by the commander's personality.
func _ai_consider_withdraw() -> void:
	var living: Array = g._living(g.hostiles)
	if living.is_empty():
		return
	var strength: float = g._side_strength(g.hostiles)
	if ai_start_strength < 0.0:
		ai_start_strength = maxf(1.0, strength)
	if g.turn < AI_MIN_TURN or _any_withdrawing("hostile"):
		return
	var theirs: float = g._side_strength(g.friendlies)
	if theirs <= 0.0:
		return
	var ratio := strength / theirs
	if ratio >= AI_MAX_RATIO or strength > ai_start_strength * AI_LOSS_FRACTION:
		return
	var able := 0
	for e in living:
		if g._disabled_reason(e) == "":
			able += 1
	var decider: Dictionary = g._side_decider(g.hostiles)
	if decider.is_empty():
		return
	var personality := str(decider.get("captain", {}).get("personality", "steady"))
	var chance := (AI_MAX_RATIO - ratio) * AI_RATIO_SLOPE + (1.0 - float(able) / float(living.size())) * AI_CRIPPLED_WEIGHT
	chance += float(AI_PERSONALITY.get(personality, 0))
	# Build 243: Pirates/raiders disengage sooner to preserve ships; Havenite battle lines hold longer
	var h_fac_w: String = str(decider.get("faction", "")).to_lower()
	if h_fac_w == "" and typeof(g.active_strategic_encounter) == TYPE_DICTIONARY and not (g.active_strategic_encounter as Dictionary).is_empty():
		h_fac_w = str((g.active_strategic_encounter as Dictionary).get("hostile_faction", "")).to_lower()
	if h_fac_w.contains("pirate") or h_fac_w.contains("silesia") or h_fac_w.contains("corsair"):
		chance += 18.0
	elif h_fac_w.contains("haven") or h_fac_w == "prn":
		chance -= 10.0
	if chance <= 0.0:
		return
	var roll: int = g.damage_rng.randi_range(1, 100)
	g._log("[color=gray]%s's commander weighs withdrawing (strength ratio %.2f): rolled %d, withdraws on %d or less.[/color]" % [g._shown_name(decider), ratio, roll, clampi(roundi(chance), 0, 95)])
	if roll > clampi(roundi(chance), 0, 95):
		return
	var sent := issue("hostile", false)
	if sent > 0:
		g._log("[color=#80ff99]%s orders the enemy fleet to withdraw (%d ship%s).[/color]" % [g._shown_name(decider), sent, "" if sent == 1 else "s"])


# ---------- drawing ----------

func _draw_edge(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	var h := half_size()
	var top_left: Vector2 = mid_screen + (centre() - Vector2(h, h) - mid_world) * px
	var size := Vector2(h * 2.0, h * 2.0) * px
	g.draw_rect(Rect2(top_left, size), Color(1, 1, 1, 0.85), false, 1.5)
	g.draw_string(font, top_left + Vector2(6, 16), "MAP EDGE: ships touching it withdraw", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.7))
	# Withdrawing friendly ships: a line to the edge point they are heading for.
	for s in g.friendlies:
		if not bool(s["alive"]) or not bool(s.get("withdrawing", false)):
			continue
		var n: Vector2 = Vector2(s.get("wd_normal", Vector2.LEFT))
		var from_w := Vector2(s["pos"])
		var dist: float = h - (from_w - centre()).dot(n)
		var a: Vector2 = mid_screen + (from_w - mid_world) * px
		var b: Vector2 = mid_screen + (from_w + n * dist - mid_world) * px
		g.draw_dashed_line(a, b, Color(ORDER_COL, 0.4), 1.0, 6.0)
