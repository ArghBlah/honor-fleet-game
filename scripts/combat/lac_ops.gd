# Build 145: Tactical CLAC Carrier & Multi-Crew LAC Squadron Operations.
# Handles hangar bay initialization, staggered squadron launches, 6-hex carrier recovery &
# rearming, 6-craft squadron attrition tracking, AI carrier ops, and tactical map overlays.
class_name LacOps
extends RefCounted

const RECOVERY_RANGE_HEX := 6.0
const AI_LAUNCH_RANGE_HEX := 135.0
const DEFAULT_WING := ["shrike_lac", "shrike_lac", "ferret_lac", "ferret_lac", "katana_lac", "katana_lac"]

var g: Control
var _next_lac_seq: int = 1


func _init(host: Control = null) -> void:
	g = host


func reset() -> void:
	_next_lac_seq = 1


func init_ship_lacs(ship: Dictionary, spec: Dictionary = {}) -> void:
	var src: Dictionary = spec if not spec.is_empty() else (ship.get("data", {}) as Dictionary)
	var is_clac: bool = bool(src.get("clac_carrier", false)) or str(ship.get("hull_type", "")) == "clac" or str(src.get("type", "")).to_upper() == "CLAC"
	var is_lac: bool = bool(src.get("is_lac_squadron", false)) or str(ship.get("hull_type", "")) == "lac" or str(src.get("type", "")).to_upper() == "LAC"
	ship["clac_carrier"] = is_clac
	ship["is_lac_squadron"] = is_lac
	if is_clac:
		var bmax: int = maxi(1, int(src.get("lac_bays_max", 6)))
		var lrate: int = maxi(1, int(src.get("lac_launch_rate", 3)))
		ship["lac_bays_max"] = bmax
		ship["lac_launch_rate"] = lrate
		ship["lac_launch_rate_max"] = lrate
		ship["lac_bays_damaged"] = 0
		ship["lac_deployed_ids"] = []
		if ship.has("strategic_lac_wings") and typeof(ship["strategic_lac_wings"]) == TYPE_ARRAY:
			var emb_s: Array = []
			for w_item in (ship["strategic_lac_wings"] as Array):
				if typeof(w_item) == TYPE_DICTIONARY and emb_s.size() < bmax:
					var wd: Dictionary = (w_item as Dictionary).duplicate(true)
					wd["class_id"] = str(wd.get("class_id", "basic_lac"))
					wd["craft_alive"] = clampi(int(wd.get("craft_alive", 6)), 1, 6)
					wd["mag_pct"] = clampf(float(wd.get("mag_pct", 100.0)), 0.0, 100.0)
					emb_s.append(wd)
			ship["lac_embarked"] = emb_s
		else:
			var def_arr: Array = src.get("default_lac_wing", DEFAULT_WING)
			var emb_d: Array = []
			for i in range(mini(bmax, def_arr.size())):
				emb_d.append({
					"class_id": str(def_arr[i]),
					"craft_alive": 6,
					"mag_pct": 100.0,
				})
			ship["lac_embarked"] = emb_d
	else:
		ship["lac_bays_max"] = 0
		ship["lac_launch_rate"] = 0
		ship["lac_launch_rate_max"] = 0
		ship["lac_bays_damaged"] = 0
		ship["lac_embarked"] = []
		ship["lac_deployed_ids"] = []
	if is_lac:
		var cmax: int = maxi(1, int(src.get("craft_max", 6)))
		ship["craft_max"] = cmax
		ship["craft_alive"] = clampi(int(ship.get("craft_alive", cmax)), 1, cmax)
		ship["lac_role"] = str(src.get("lac_role", "patrol"))


func effective_launch_rate(carrier: Dictionary) -> int:
	if carrier.is_empty() or not bool(carrier.get("clac_carrier", false)):
		return 0
	if not bool(carrier.get("alive", false)) or bool(carrier.get("destroyed", false)) or bool(carrier.get("withdrawn", false)):
		return 0
	if g != null and g.has_method("_bridge_state"):
		var bs: Dictionary = g._bridge_state(carrier)
		if bool(bs.get("gone", false)):
			return 0
	return maxi(0, int(carrier.get("lac_launch_rate", 0)))


func deployed_count(carrier: Dictionary) -> int:
	if carrier.is_empty() or g == null:
		return 0
	var ids: Array = carrier.get("lac_deployed_ids", [])
	var live := 0
	for raw_id in ids:
		var sq: Dictionary = g._ship(str(raw_id))
		if not sq.is_empty() and bool(sq.get("alive", false)) and not bool(sq.get("recovered", false)):
			live += 1
	return live


func launch_squadrons(carrier: Dictionary, count: int = 0) -> int:
	if g == null or carrier.is_empty() or not bool(carrier.get("clac_carrier", false)):
		return 0
	var rate: int = effective_launch_rate(carrier)
	if rate <= 0:
		return 0
	var emb: Array = carrier.get("lac_embarked", [])
	if emb.is_empty():
		return 0
	var want: int = mini(emb.size(), rate if count <= 0 else mini(count, rate))
	if want <= 0:
		return 0
	var launched: int = 0
	var dep_ids: Array = carrier.get("lac_deployed_ids", [])
	for i in range(want):
		if emb.is_empty():
			break
		var wing: Dictionary = emb.pop_front()
		var sq_ship: Dictionary = g._spawn_lac_squadron(carrier, wing, _next_lac_seq, i, want)
		_next_lac_seq += 1
		if not sq_ship.is_empty():
			dep_ids.append(str(sq_ship["id"]))
			launched += 1
	carrier["lac_embarked"] = emb
	carrier["lac_deployed_ids"] = dep_ids
	if launched > 0:
		var side_s := str(carrier.get("side", "friendly"))
		if side_s == "friendly" or bool(g._detected_ship(carrier)):
			g._log("[color=#55f0a8]%s launches %d LAC squadron%s (%d embarked remaining).[/color]" % [
				str(g._shown_name(carrier)), launched, "" if launched == 1 else "s", emb.size()])
	return launched


func recover_squadrons(carrier: Dictionary) -> int:
	if g == null or carrier.is_empty() or not bool(carrier.get("clac_carrier", false)):
		return 0
	var rate: int = effective_launch_rate(carrier)
	if rate <= 0:
		return 0
	var emb: Array = carrier.get("lac_embarked", [])
	var bmax: int = int(carrier.get("lac_bays_max", 6))
	var free_bays: int = maxi(0, bmax - emb.size())
	if free_bays <= 0:
		return 0
	var max_rec: int = mini(rate, free_bays)
	var cpos: Vector2 = Vector2(carrier.get("pos", Vector2.ZERO))
	var cside: String = str(carrier.get("side", "friendly"))
	var cid: String = str(carrier.get("id", ""))
	var r_sq: float = RECOVERY_RANGE_HEX * RECOVERY_RANGE_HEX
	var candidates: Array = []
	var pool: Array = g.friendlies if cside == "friendly" else g.hostiles
	for s_item in pool:
		var s: Dictionary = s_item
		if not bool(s.get("alive", false)) or not bool(s.get("is_lac_squadron", false)):
			continue
		if cpos.distance_squared_to(Vector2(s.get("pos", Vector2.ZERO))) <= r_sq:
			candidates.append(s)
	if candidates.is_empty():
		return 0
	# Prefer own squadrons first, then any friendly LAC squadron
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_own := 0 if str(a.get("lac_parent_id", "")) == cid else 1
		var b_own := 0 if str(b.get("lac_parent_id", "")) == cid else 1
		if a_own != b_own:
			return a_own < b_own
		return cpos.distance_squared_to(Vector2(a["pos"])) < cpos.distance_squared_to(Vector2(b["pos"]))
	)
	var recovered: int = 0
	var dep_ids: Array = carrier.get("lac_deployed_ids", [])
	for sq_item in candidates:
		if recovered >= max_rec:
			break
		var sq: Dictionary = sq_item
		sync_craft_alive(sq)
		var ca: int = clampi(int(sq.get("craft_alive", 6)), 1, int(sq.get("craft_max", 6)))
		emb.append({
			"class_id": str(sq.get("class_id", "basic_lac")),
			"craft_alive": ca,
			"mag_pct": 100.0,
		})
		sq["alive"] = false
		sq["recovered"] = true
		sq["withdrawn"] = true
		dep_ids.erase(str(sq.get("id", "")))
		if g.selected_ship == str(sq.get("id", "")):
			g.selected_ship = cid
		recovered += 1
	carrier["lac_embarked"] = emb
	carrier["lac_deployed_ids"] = dep_ids
	if recovered > 0:
		if cside == "friendly" or bool(g._detected_ship(carrier)):
			g._log("[color=#55f0a8]%s recovers & rearms %d LAC squadron%s (%d/%d bays occupied).[/color]" % [
				str(g._shown_name(carrier)), recovered, "" if recovered == 1 else "s", emb.size(), bmax])
	return recovered


func sync_craft_alive(ship: Dictionary) -> void:
	if ship.is_empty() or not bool(ship.get("is_lac_squadron", false)):
		return
	var cmax: int = maxi(1, int(ship.get("craft_max", 6)))
	var prev: int = int(ship.get("craft_alive", cmax))
	var cur: int = 0
	if bool(ship.get("alive", false)) and not bool(ship.get("destroyed", false)):
		var h: int = maxi(0, int(ship.get("hull", 1)))
		var hmax: int = maxi(1, int(ship.get("hull_max", 1)))
		cur = clampi(ceili(float(cmax) * float(h) / float(hmax)), 1, cmax)
	ship["craft_alive"] = cur
	if cur < prev and cur > 0 and g != null:
		var side_s := str(ship.get("side", "friendly"))
		if side_s == "friendly" or bool(g._detected_ship(ship)):
			g._log("[color=#ffb86c]%s loses %d LAC craft (%d/%d remaining).[/color]" % [
				str(g._shown_name(ship)), prev - cur, cur, cmax])


func handle_carrier_destroyed(carrier: Dictionary) -> void:
	if g == null or carrier.is_empty() or not bool(carrier.get("clac_carrier", false)):
		return
	var cid: String = str(carrier.get("id", ""))
	var cside: String = str(carrier.get("side", "friendly"))
	var orphaned: int = 0
	var pool: Array = g.friendlies if cside == "friendly" else g.hostiles
	for s_item in pool:
		var s: Dictionary = s_item
		if bool(s.get("alive", false)) and bool(s.get("is_lac_squadron", false)) and str(s.get("lac_parent_id", "")) == cid:
			s["lac_orphaned"] = true
			orphaned += 1
	if orphaned > 0 and cside == "friendly":
		g._log("[color=#ff6655]WARNING: %d deployed LAC squadron%s orphaned by loss of %s — recover to another CLAC if available![/color]" % [
			orphaned, "" if orphaned == 1 else "s", str(g._shown_name(carrier))])


func build_post_battle_wings(carrier: Dictionary) -> Array:
	var out: Array = []
	if carrier.is_empty() or not bool(carrier.get("clac_carrier", false)):
		return out
	var bmax: int = int(carrier.get("lac_bays_max", 6))
	for w_item in (carrier.get("lac_embarked", []) as Array):
		if typeof(w_item) == TYPE_DICTIONARY and out.size() < bmax:
			out.append((w_item as Dictionary).duplicate(true))
	if g != null:
		var cid: String = str(carrier.get("id", ""))
		var cside: String = str(carrier.get("side", "friendly"))
		var pool: Array = g.friendlies if cside == "friendly" else g.hostiles
		for s_item in pool:
			var s: Dictionary = s_item
			if out.size() >= bmax:
				break
			if bool(s.get("alive", false)) and bool(s.get("is_lac_squadron", false)) and str(s.get("lac_parent_id", "")) == cid:
				sync_craft_alive(s)
				var ca := clampi(int(s.get("craft_alive", 6)), 1, 6)
				var mmax := maxi(1, int(s.get("mag_max", 1)))
				var mpct := clampf(100.0 * float(int(s.get("magazine", 0))) / float(mmax), 0.0, 100.0)
				out.append({
					"class_id": str(s.get("class_id", "basic_lac")),
					"craft_alive": ca,
					"mag_pct": mpct,
				})
	return out


func step(_dt: float) -> void:
	if g == null:
		return
	for s_item in g.fleet:
		var s: Dictionary = s_item
		if bool(s.get("is_lac_squadron", false)) and bool(s.get("alive", false)):
			sync_craft_alive(s)
		elif bool(s.get("clac_carrier", false)) and not bool(s.get("alive", false)) and not bool(s.get("lac_loss_handled", false)):
			s["lac_loss_handled"] = true
			handle_carrier_destroyed(s)


func ai_step() -> void:
	if g == null:
		return
	var r_sq := AI_LAUNCH_RANGE_HEX * AI_LAUNCH_RANGE_HEX
	for s_item in g.hostiles:
		var c: Dictionary = s_item
		if not bool(c.get("alive", false)) or not bool(c.get("clac_carrier", false)):
			continue
		if effective_launch_rate(c) <= 0:
			continue
		var emb: Array = c.get("lac_embarked", [])
		if not emb.is_empty():
			var cpos := Vector2(c.get("pos", Vector2.ZERO))
			var in_rng := false
			for f_item in g.friendlies:
				var f: Dictionary = f_item
				if bool(f.get("alive", false)) and cpos.distance_squared_to(Vector2(f.get("pos", Vector2.ZERO))) <= r_sq:
					in_rng = true
					break
			if in_rng:
				launch_squadrons(c)


func draw_lacs(canvas: CanvasItem) -> void:
	if g == null or canvas == null:
		return
	var px: float = float(g.last_px)
	if px <= 0.01:
		return
	var mid_world: Vector2 = Vector2(g.last_mid_world)
	var mid_screen: Vector2 = Vector2(g.last_mid_screen)
	var view: Rect2 = Rect2(Vector2.ZERO, Vector2(g.size)).grow(80.0)
	var font := ThemeDB.fallback_font

	# 1. Subtle 6-hex recovery ring around the selected friendly CLAC carrier.
	if g.selected_ship != "":
		var sel: Dictionary = g._ship(g.selected_ship)
		if not sel.is_empty() and bool(sel.get("alive", false)) and bool(sel.get("clac_carrier", false)) and str(sel.get("side", "")) == "friendly":
			var sp_c: Vector2 = mid_screen + (Vector2(sel["pos"]) - mid_world) * px
			var rad: float = RECOVERY_RANGE_HEX * px
			if rad >= 14.0 and view.intersects(Rect2(sp_c - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0))):
				canvas.draw_arc(sp_c, rad, 0.0, TAU, 48, Color(0.24, 0.90, 0.58, 0.30), 1.4, true)
				canvas.draw_string(font, sp_c + Vector2(-34.0, -rad - 4.0), "LAC RECOVERY 6hx", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.32, 0.92, 0.64, 0.65))

	# 2. Compact craft-count pips under visible LAC squadrons.
	for s_item in g.fleet:
		var s: Dictionary = s_item
		if not bool(s.get("alive", false)) or not bool(s.get("is_lac_squadron", false)):
			continue
		var is_h := str(s.get("side", "friendly")) == "hostile"
		if is_h and not bool(g._detected_ship(s)):
			continue
		var sp: Vector2 = mid_screen + (Vector2(s["pos"]) - mid_world) * px
		if not view.has_point(sp):
			continue
		var ca := clampi(int(s.get("craft_alive", 6)), 0, 6)
		var cm := maxi(1, int(s.get("craft_max", 6)))
		var pip_w := 3.5
		var gap := 2.0
		var total_w := float(cm) * pip_w + float(cm - 1) * gap
		var px0 := sp.x - total_w * 0.5
		var py0 := sp.y + 12.0
		var alive_col := Color(0.35, 0.95, 0.68, 0.92) if not is_h else Color(1.0, 0.48, 0.35, 0.92)
		var dead_col := Color(0.28, 0.32, 0.36, 0.55)
		for k in range(cm):
			canvas.draw_rect(Rect2(px0 + float(k) * (pip_w + gap), py0, pip_w, 3.0), alive_col if k < ca else dead_col, true)
