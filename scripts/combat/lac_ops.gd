# Build 145 / Build 285: Tactical CLAC Carrier & Multi-Crew LAC Wing Command.
# Handles hangar bay initialization, staggered squadron launches, 6-hex carrier recovery &
# rearming, 6-craft squadron attrition tracking, wing doctrines (CAP Screen, Alpha Strike,
# Standoff Recon), Wing Recall (RTB) & auto-recovery, AI carrier doctrine ops, and visual
# wing formations & tactical overlays.
class_name LacOps
extends RefCounted

const DefenseResolverType = preload("res://scripts/combat/defense_resolver.gd")
const QShipOpsType = preload("res://scripts/combat/qship_ops.gd")
const SilentRunningType = preload("res://scripts/combat/silent_running.gd")

const RECOVERY_RANGE_HEX := 6.0
const AI_LAUNCH_RANGE_HEX := 135.0
const DEFAULT_WING := ["shrike_lac", "shrike_lac", "ferret_lac", "ferret_lac", "katana_lac", "katana_lac"]

const WING_DOCTRINES: Array[String] = ["cap_screen", "alpha_strike", "standoff_recon", "hunter_killer"]
const DOCTRINE_LABELS := {
	"cap_screen": "CAP Screen",
	"alpha_strike": "Alpha Strike",
	"standoff_recon": "Standoff Recon",
	"hunter_killer": "Hunter-Killer",
}
const DOCTRINE_SHORT := {
	"cap_screen": "CAP",
	"alpha_strike": "STK",
	"standoff_recon": "RCN",
	"hunter_killer": "HK",
}
const DOCTRINE_COLORS := {
	"cap_screen": Color(0.28, 0.94, 0.68, 0.92),
	"alpha_strike": Color(1.0, 0.56, 0.32, 0.95),
	"standoff_recon": Color(0.42, 0.86, 1.0, 0.92),
	"hunter_killer": Color(1.0, 0.82, 0.28, 0.95),
}
const RTB_COLOR := Color(1.0, 0.80, 0.28, 0.92)

const CAP_RING_HEX := 4.4
const RECON_PICKET_HEX := 18.0
const RECON_STANDOFF_MIN_HEX := 32.0
const ALPHA_STRIKE_RANGE_HEX := 20.0
const ALPHA_COHERENCE_HEX := 11.0
const ALPHA_MQL_BONUS := -1
const RECON_SENSOR_MULT := 1.35
const RECON_STEALTH_MULT := 0.75
const WING_STEER_GAIN := 0.48
const AUTO_RECOVER_INTERVAL_S := 3.2

var g: Control
var _next_lac_seq: int = 1


func _init(host: Control = null) -> void:
	g = host


func reset() -> void:
	_next_lac_seq = 1


static func wing_doctrine(ship: Dictionary) -> String:
	var doc: String = str(ship.get("lac_doctrine", "cap_screen"))
	return doc if doc in WING_DOCTRINES else "cap_screen"


static func doctrine_label(doc: String) -> String:
	return str(DOCTRINE_LABELS.get(doc, "CAP Screen"))


static func doctrine_short(doc: String) -> String:
	return str(DOCTRINE_SHORT.get(doc, "CAP"))


static func doctrine_color(doc: String) -> Color:
	return DOCTRINE_COLORS.get(doc, Color(0.28, 0.94, 0.68, 0.92)) as Color


static func wing_mql_bonus(ship: Dictionary) -> int:
	if ship.is_empty() or not bool(ship.get("is_lac_squadron", false)):
		return 0
	if bool(ship.get("lac_rtb", false)):
		return 0
	if wing_doctrine(ship) == "alpha_strike" and bool(ship.get("lac_alpha_coherent", false)):
		return ALPHA_MQL_BONUS
	return 0


static func wing_sensor_mult(ship: Dictionary) -> float:
	if ship.is_empty() or not bool(ship.get("is_lac_squadron", false)):
		return 1.0
	if bool(ship.get("lac_rtb", false)):
		return 1.0
	if wing_doctrine(ship) == "standoff_recon":
		return RECON_SENSOR_MULT
	return 1.0


static func wing_signature_mult(ship: Dictionary) -> float:
	if ship.is_empty() or not bool(ship.get("is_lac_squadron", false)):
		return 1.0
	if bool(ship.get("lac_rtb", false)):
		return 1.0
	if wing_doctrine(ship) == "standoff_recon":
		return RECON_STEALTH_MULT
	return 1.0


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
		ship["lac_doctrine"] = str(src.get("lac_doctrine", "cap_screen"))
		if not (str(ship["lac_doctrine"]) in WING_DOCTRINES):
			ship["lac_doctrine"] = "cap_screen"
		ship["lac_rtb"] = false
		ship["lac_auto_rec_cd"] = 0.0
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
		ship["lac_doctrine"] = str(ship.get("lac_doctrine", "cap_screen"))
		ship["lac_rtb"] = bool(ship.get("lac_rtb", false))
		ship["lac_alpha_coherent"] = false
		ship["lac_wing_slot"] = int(ship.get("lac_wing_slot", 0))


func effective_launch_rate(carrier: Dictionary) -> int:
	if carrier.is_empty() or not bool(carrier.get("clac_carrier", false)):
		return 0
	if not bool(carrier.get("alive", false)) or bool(carrier.get("destroyed", false)) or bool(carrier.get("withdrawn", false)):
		return 0
	if QShipOpsType.is_disguised(carrier):
		return 0
	if g != null and g.has_method("_bridge_state"):
		var bs: Dictionary = g._bridge_state(carrier)
		if bool(bs.get("gone", false)):
			return 0
	return maxi(0, int(carrier.get("lac_launch_rate", 0)))


func deployed_squadrons(carrier: Dictionary) -> Array:
	var out: Array = []
	if carrier.is_empty() or g == null:
		return out
	var cid: String = str(carrier.get("id", ""))
	var cside: String = str(carrier.get("side", "friendly"))
	var pool: Array = g.friendlies if cside == "friendly" else g.hostiles
	for s_item in pool:
		var sq: Dictionary = s_item
		if bool(sq.get("alive", false)) and bool(sq.get("is_lac_squadron", false)) and not bool(sq.get("recovered", false)):
			if str(sq.get("lac_parent_id", "")) == cid:
				out.append(sq)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("id", "")) < str(b.get("id", ""))
	)
	return out


func deployed_count(carrier: Dictionary) -> int:
	return deployed_squadrons(carrier).size()


func recalled_count(carrier: Dictionary) -> int:
	var n := 0
	for sq_item in deployed_squadrons(carrier):
		var sq: Dictionary = sq_item
		if bool(sq.get("lac_rtb", false)):
			n += 1
	return n


func _apply_squadron_doctrine(sq: Dictionary, carrier: Dictionary, doc: String) -> void:
	sq["lac_doctrine"] = doc
	sq["lac_rtb"] = false
	var cid: String = str(carrier.get("id", ""))
	if doc == "cap_screen":
		sq["escort_partner"] = true
		sq["escort_ward_id"] = cid
		sq["escort_ok"] = true
		sq["cm_cover"] = true
	else:
		sq["escort_partner"] = false
		sq["escort_ward_id"] = ""
		sq["escort_ok"] = false
		sq["cm_cover"] = false
		if doc == "standoff_recon" and DefenseResolverType.ew_mode(sq) == "jamming":
			sq["ew_mode"] = "passive"


func set_wing_doctrine(carrier: Dictionary, doc: String, silent: bool = false) -> void:
	if carrier.is_empty() or not bool(carrier.get("clac_carrier", false)):
		return
	var clean_doc: String = doc if doc in WING_DOCTRINES else "cap_screen"
	var prev_doc: String = wing_doctrine(carrier)
	carrier["lac_doctrine"] = clean_doc
	carrier["lac_rtb"] = false
	var wing: Array = deployed_squadrons(carrier)
	for i in range(wing.size()):
		var sq: Dictionary = wing[i]
		sq["lac_wing_slot"] = i
		_apply_squadron_doctrine(sq, carrier, clean_doc)
	if not silent and g != null and (prev_doc != clean_doc or not wing.is_empty()):
		var side_s := str(carrier.get("side", "friendly"))
		if side_s == "friendly":
			var note := ""
			if clean_doc == "cap_screen":
				note = "protective 4.4-hx PD/CM orbit around carrier"
			elif clean_doc == "alpha_strike":
				note = "attack chevron (-1 MQL coherent wing strike)"
			else:
				note = "18-hx forward picket (+35% sensors, -25% signature)"
			g._log("[color=#55f0a8]%s sets LAC wing doctrine to %s (%s%s).[/color]" % [
				str(g._shown_name(carrier)), doctrine_label(clean_doc), note,
				", %d sqn%s tasked" % [wing.size(), "" if wing.size() == 1 else "s"] if not wing.is_empty() else ""])


func toggle_wing_recall(carrier: Dictionary, force_state: int = -1) -> bool:
	if carrier.is_empty() or not bool(carrier.get("clac_carrier", false)):
		return false
	var wing: Array = deployed_squadrons(carrier)
	if wing.is_empty():
		carrier["lac_rtb"] = false
		return false
	var cur_rtb: bool = bool(carrier.get("lac_rtb", false))
	var next_rtb: bool = (force_state == 1) if force_state >= 0 else (not cur_rtb)
	carrier["lac_rtb"] = next_rtb
	var doc: String = wing_doctrine(carrier)
	for sq_item in wing:
		var sq: Dictionary = sq_item
		if next_rtb:
			sq["lac_rtb"] = true
			sq["escort_partner"] = false
			sq["escort_ok"] = false
			sq.erase("dest")
		else:
			_apply_squadron_doctrine(sq, carrier, doc)
	if g != null and str(carrier.get("side", "friendly")) == "friendly":
		if next_rtb:
			g._log("[color=#ffd266]%s recalls %d LAC squadron%s (RTB — auto-recover within 6 hx).[/color]" % [
				str(g._shown_name(carrier)), wing.size(), "" if wing.size() == 1 else "s"])
		else:
			g._log("[color=#55f0a8]%s cancels LAC recall — %d squadron%s resuming %s.[/color]" % [
				str(g._shown_name(carrier)), wing.size(), "" if wing.size() == 1 else "s", doctrine_label(doc)])
	return next_rtb


func launch_squadrons(carrier: Dictionary, count: int = 0) -> int:
	if g == null or carrier.is_empty() or not bool(carrier.get("clac_carrier", false)):
		return 0
	if QShipOpsType.is_disguised(carrier):
		g._log("[color=orange]%s cannot launch LACs while disguised — concealed bays are sealed behind false merchant hull panels. Unmask Q-Ship first![/color]" % str(carrier.get("name", "Q-Ship")))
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
	var doc: String = wing_doctrine(carrier)
	carrier["lac_rtb"] = false
	var launched: int = 0
	var dep_ids: Array = carrier.get("lac_deployed_ids", [])
	var existing_n: int = deployed_count(carrier)
	for i in range(want):
		if emb.is_empty():
			break
		var wing: Dictionary = emb.pop_front()
		var sq_ship: Dictionary = g._spawn_lac_squadron(carrier, wing, _next_lac_seq, i, want)
		_next_lac_seq += 1
		if not sq_ship.is_empty():
			sq_ship["lac_wing_slot"] = existing_n + launched
			_apply_squadron_doctrine(sq_ship, carrier, doc)
			dep_ids.append(str(sq_ship["id"]))
			launched += 1
	carrier["lac_embarked"] = emb
	carrier["lac_deployed_ids"] = dep_ids
	if launched > 0:
		var side_s := str(carrier.get("side", "friendly"))
		if side_s == "friendly" or bool(g._detected_ship(carrier)):
			if g.tactical_audio != null:
				g.tactical_audio.play("lac_launch", Vector2(carrier["pos"]), clampf(0.85 + float(launched) * 0.08, 0.85, 1.25))
			g._log("[color=#55f0a8]%s launches %d LAC squadron%s on %s (%d embarked remaining).[/color]" % [
				str(g._shown_name(carrier)), launched, "" if launched == 1 else "s", doctrine_label(doc), emb.size()])
	return launched


func recover_squadrons(carrier: Dictionary, max_override: int = 0, rtb_only: bool = false) -> int:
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
	if max_override > 0:
		max_rec = mini(max_rec, max_override)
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
		if rtb_only and not bool(s.get("lac_rtb", false)):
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
		sq["lac_rtb"] = false
		dep_ids.erase(str(sq.get("id", "")))
		if g.selected_ship == str(sq.get("id", "")):
			g.selected_ship = cid
		recovered += 1
	carrier["lac_embarked"] = emb
	carrier["lac_deployed_ids"] = dep_ids
	if deployed_count(carrier) == 0:
		carrier["lac_rtb"] = false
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
				var mmax := maxi(1, int(s.get("magazine_max", 1)))
				var mpct := clampf(100.0 * float(int(s.get("magazine", 0))) / float(mmax), 0.0, 100.0)
				out.append({
					"class_id": str(s.get("class_id", "basic_lac")),
					"craft_alive": ca,
					"mag_pct": mpct,
				})
	return out


func _nearest_enemy_for(ship: Dictionary) -> Dictionary:
	if g == null or ship.is_empty():
		return {}
	var is_f := str(ship.get("side", "friendly")) == "friendly"
	var enemies: Array = g.hostiles if is_f else g.friendlies
	var spos := Vector2(ship.get("pos", Vector2.ZERO))
	var best: Dictionary = {}
	var best_d2 := INF
	for e_item in enemies:
		var e: Dictionary = e_item
		if not bool(e.get("alive", false)):
			continue
		if is_f and not bool(g._detected_ship(e)):
			continue
		var d2 := spos.distance_squared_to(Vector2(e.get("pos", Vector2.ZERO)))
		if d2 < best_d2:
			best_d2 = d2
			best = e
	return best


func _nearest_carrier_for(sq: Dictionary) -> Dictionary:
	if g == null or sq.is_empty():
		return {}
	var pid := str(sq.get("lac_parent_id", ""))
	if pid != "":
		var parent: Dictionary = g._ship(pid)
		if not parent.is_empty() and bool(parent.get("alive", false)) and bool(parent.get("clac_carrier", false)):
			return parent
	var pool: Array = g.friendlies if str(sq.get("side", "friendly")) == "friendly" else g.hostiles
	var spos := Vector2(sq.get("pos", Vector2.ZERO))
	var best: Dictionary = {}
	var best_d2 := INF
	for s_item in pool:
		var c: Dictionary = s_item
		if not bool(c.get("alive", false)) or not bool(c.get("clac_carrier", false)):
			continue
		var bmax := int(c.get("lac_bays_max", 6))
		if (c.get("lac_embarked", []) as Array).size() >= bmax:
			continue
		var d2 := spos.distance_squared_to(Vector2(c.get("pos", Vector2.ZERO)))
		if d2 < best_d2:
			best_d2 = d2
			best = c
	return best


func _threat_dir_for_carrier(carrier: Dictionary) -> Vector2:
	var cpos := Vector2(carrier.get("pos", Vector2.ZERO))
	var cid := str(carrier.get("id", ""))
	var cside := str(carrier.get("side", "friendly"))
	var best_d := INF
	var best_dir := Vector2.ZERO
	if g != null:
		for m_item in g.missiles:
			var m: Dictionary = m_item
			if bool(m.get("dead", false)) or bool(m.get("lost", false)):
				continue
			if str(m.get("side", "")) == cside:
				continue
			if cside == "friendly" and not bool(g._detected(m)):
				continue
			var tgt: Dictionary = m.get("target", {})
			if str(tgt.get("id", "")) != cid:
				continue
			var v := Vector2(m.get("pos", Vector2.ZERO)) - cpos
			var vl := v.length()
			if vl > 0.05 and vl < best_d:
				best_d = vl
				best_dir = v / vl
	if best_dir != Vector2.ZERO:
		return best_dir
	var enemy := _nearest_enemy_for(carrier)
	if not enemy.is_empty():
		var ev := Vector2(enemy.get("pos", Vector2.ZERO)) - cpos
		if ev.length_squared() > 0.01:
			return ev.normalized()
	return Vector2.RIGHT.rotated(float(carrier.get("facing", 0.0)))


func _wing_station_world(carrier: Dictionary, sq: Dictionary, slot_idx: int, wing_n: int, doc: String, threat_dir_in: Vector2 = Vector2.ZERO, has_alpha_tgt: bool = false, alpha_tgt_in: Dictionary = {}) -> Dictionary:
	var cpos := Vector2(carrier.get("pos", Vector2.ZERO))
	var cvel := Vector2(carrier.get("vel", Vector2.ZERO))
	var threat_dir: Vector2 = threat_dir_in if threat_dir_in.length_squared() > 0.001 else _threat_dir_for_carrier(carrier)
	if doc == "cap_screen":
		var spread_deg := 34.0 if wing_n <= 4 else 28.0
		var fan := (float(slot_idx) - float(maxi(1, wing_n) - 1) * 0.5) * deg_to_rad(spread_deg)
		var st_pos := cpos + threat_dir.rotated(fan) * CAP_RING_HEX
		return {"pos": st_pos, "vel": cvel, "face": threat_dir.rotated(fan).angle()}
	if doc == "standoff_recon":
		var fan_r := (float(slot_idx) - float(maxi(1, wing_n) - 1) * 0.5) * deg_to_rad(26.0)
		var picket_dir := threat_dir.rotated(clampf(fan_r, deg_to_rad(-52.0), deg_to_rad(52.0)))
		var st_r := cpos + picket_dir * RECON_PICKET_HEX
		var enemy_r := _nearest_enemy_for(sq)
		if not enemy_r.is_empty():
			var epos_r := Vector2(enemy_r.get("pos", Vector2.ZERO))
			var from_e := st_r - epos_r
			if from_e.length() < RECON_STANDOFF_MIN_HEX:
				var safe_dir := from_e.normalized() if from_e.length_squared() > 0.01 else -picket_dir
				st_r = epos_r + safe_dir * RECON_STANDOFF_MIN_HEX
		return {"pos": st_r, "vel": cvel, "face": picket_dir.angle()}
	# Alpha Strike: V-chevron attack formation closing onto target at ALPHA_STRIKE_RANGE_HEX
	var tgt: Dictionary = {}
	if has_alpha_tgt:
		tgt = alpha_tgt_in
	elif g != null and str(carrier.get("side", "friendly")) == "friendly":
		tgt = g._target_of(carrier)
		if tgt.is_empty() or not bool(tgt.get("alive", false)) or not bool(g._detected_ship(tgt)):
			tgt = _nearest_enemy_for(carrier)
	else:
		tgt = _nearest_enemy_for(carrier)
	var atk_origin := cpos
	var atk_dir := threat_dir
	var base_vel := cvel
	var apex := cpos + threat_dir * 16.0
	if not tgt.is_empty():
		var tpos := Vector2(tgt.get("pos", Vector2.ZERO))
		var tvel := Vector2(tgt.get("vel", Vector2.ZERO))
		var to_t := tpos - cpos
		atk_dir = to_t.normalized() if to_t.length_squared() > 0.01 else threat_dir
		apex = tpos - atk_dir * ALPHA_STRIKE_RANGE_HEX
		base_vel = tvel
	var side_sign := -1.0 if (slot_idx % 2 == 1) else 1.0
	var rank_i := int(ceil(float(slot_idx) * 0.5))
	var lat_off := 0.0 if slot_idx == 0 else side_sign * float(rank_i) * 2.6
	var back_off := -float(rank_i) * 2.2
	var perp := Vector2(-atk_dir.y, atk_dir.x)
	var st_a := apex + atk_dir * back_off + perp * lat_off
	return {"pos": st_a, "vel": base_vel, "face": atk_dir.angle(), "origin": atk_origin}


func _steer_squadron_to(sq: Dictionary, target_pos: Vector2, ref_vel: Vector2, fallback_face: float) -> void:
	if sq.has("dest") or bool(sq.get("withdrawing", false)):
		return
	var spos := Vector2(sq.get("pos", Vector2.ZERO))
	var delta := target_pos - spos
	var desired := ref_vel + delta * WING_STEER_GAIN
	var top := maxf(0.1, float(sq.get("max_speed", 3.5)))
	var dlen := desired.length()
	if dlen > top:
		desired = desired / dlen * top
		dlen = top
	if dlen > 0.06:
		sq["plan_facing"] = desired.angle()
	else:
		sq["plan_facing"] = fallback_face
	sq["plan_thrust"] = clampf(dlen / top, 0.0, 1.0)
	sq["coast"] = false


func _step_wing_formations(dt: float) -> void:
	if g == null:
		return
	# 1. Process every living CLAC carrier and its deployed wing (single linear pass)
	var wings_by_carrier: Dictionary = {}
	var carriers: Array = []
	for f_item in g.fleet:
		var fs: Dictionary = f_item as Dictionary
		if not bool(fs.get("alive", false)):
			continue
		if bool(fs.get("clac_carrier", false)):
			carriers.append(fs)
		elif bool(fs.get("is_lac_squadron", false)) and not bool(fs.get("lac_orphaned", false)):
			var pid: String = str(fs.get("lac_parent_id", ""))
			if pid != "":
				if not wings_by_carrier.has(pid):
					wings_by_carrier[pid] = []
				(wings_by_carrier[pid] as Array).append(fs)
	for c_item in carriers:
		var carrier: Dictionary = c_item as Dictionary
		var cd_left := maxf(0.0, float(carrier.get("lac_auto_rec_cd", 0.0)) - dt)
		carrier["lac_auto_rec_cd"] = cd_left
		var cid := str(carrier.get("id", ""))
		var wing: Array = wings_by_carrier.get(cid, []) as Array
		if wing.is_empty():
			continue
		var cpos := Vector2(carrier.get("pos", Vector2.ZERO))
		var cvel := Vector2(carrier.get("vel", Vector2.ZERO))
		var cside := str(carrier.get("side", "friendly"))
		var doc := wing_doctrine(carrier)
		var any_rtb_near := false

		# Pre-compute Alpha Strike wing coherence (within ALPHA_COHERENCE_HEX of a wingmate)
		var alpha_sqns: Array = []
		for sq_a_item in wing:
			var sq_a: Dictionary = sq_a_item
			if not bool(sq_a.get("lac_rtb", false)) and wing_doctrine(sq_a) == "alpha_strike":
				alpha_sqns.append(sq_a)
		var coh_r2 := ALPHA_COHERENCE_HEX * ALPHA_COHERENCE_HEX
		var carrier_threat_dir: Vector2 = _threat_dir_for_carrier(carrier)
		var carrier_alpha_tgt: Dictionary = {}
		var has_carrier_alpha: bool = not alpha_sqns.is_empty()
		if has_carrier_alpha:
			if cside == "friendly":
				carrier_alpha_tgt = g._target_of(carrier)
				if carrier_alpha_tgt.is_empty() or not bool(carrier_alpha_tgt.get("alive", false)) or not bool(g._detected_ship(carrier_alpha_tgt)):
					carrier_alpha_tgt = _nearest_enemy_for(carrier)
			else:
				carrier_alpha_tgt = _nearest_enemy_for(carrier)

		for i in range(wing.size()):
			var sq: Dictionary = wing[i]
			sq["lac_wing_slot"] = i
			# Auto-RTB winchester AI squadrons (or severely depleted friendly squadrons when winchester)
			var mag_left := int(sq.get("magazine", 0))
			var mag_max := int(sq.get("magazine_max", 0))
			var c_alive := int(sq.get("craft_alive", 6))
			if not bool(sq.get("lac_rtb", false)) and mag_max > 0 and mag_left <= 0:
				if cside == "hostile" or (doc == "alpha_strike" and c_alive <= 2):
					sq["lac_rtb"] = true
					sq["escort_partner"] = false
					sq["escort_ok"] = false
					if cside == "friendly":
						g._log("[color=#ffd266]%s is Winchester & battered (%d craft) — auto-RTB to %s.[/color]" % [
							str(g._shown_name(sq)), c_alive, str(g._shown_name(carrier))])

			if bool(sq.get("lac_rtb", false)):
				sq["lac_alpha_coherent"] = false
				_steer_squadron_to(sq, cpos, cvel, (cpos - Vector2(sq.get("pos", Vector2.ZERO))).angle())
				if cpos.distance_to(Vector2(sq.get("pos", Vector2.ZERO))) <= RECOVERY_RANGE_HEX:
					any_rtb_near = true
				continue

			var sq_doc := wing_doctrine(sq)
			if sq_doc == "alpha_strike":
				var coherent := false
				if alpha_sqns.size() >= 2:
					var sp_a := Vector2(sq.get("pos", Vector2.ZERO))
					for other_item in alpha_sqns:
						var oth: Dictionary = other_item
						if str(oth.get("id", "")) != str(sq.get("id", "")) and sp_a.distance_squared_to(Vector2(oth.get("pos", Vector2.ZERO))) <= coh_r2:
							coherent = true
							break
				sq["lac_alpha_coherent"] = coherent
			else:
				sq["lac_alpha_coherent"] = false

			if sq_doc == "cap_screen":
				sq["escort_partner"] = true
				sq["escort_ward_id"] = cid
				sq["escort_ok"] = true
				sq["cm_cover"] = true
				if not SilentRunningType.is_silent(sq) and cpos.distance_to(Vector2(sq.get("pos", Vector2.ZERO))) <= DefenseResolverType.EW_UMBRELLA_RANGE:
					if DefenseResolverType.ew_mode(sq) == "passive":
						sq["ew_mode"] = "jamming"

			# Build 412 (Packet 13): 4th LAC doctrine Hunter-Killer — hunts enemy cold pods, recon probes, satellites & stragglers.
			if sq_doc == "hunter_killer" and _step_hunter_killer_squadron(sq, cside):
				continue

			var st := _wing_station_world(carrier, sq, i, wing.size(), sq_doc, carrier_threat_dir, has_carrier_alpha, carrier_alpha_tgt)
			_steer_squadron_to(sq, Vector2(st["pos"]), Vector2(st["vel"]), float(st["face"]))

		if any_rtb_near and cd_left <= 0.0 and effective_launch_rate(carrier) > 0:
			var rec_n := recover_squadrons(carrier, 1, true)
			if rec_n > 0:
				carrier["lac_auto_rec_cd"] = AUTO_RECOVER_INTERVAL_S

	# 2. Steer orphaned RTB squadrons toward any surviving friendly CLAC
	for s_item in g.fleet:
		var sq: Dictionary = s_item
		if not bool(sq.get("alive", false)) or not bool(sq.get("is_lac_squadron", false)):
			continue
		if not bool(sq.get("lac_orphaned", false)) or not bool(sq.get("lac_rtb", false)):
			continue
		var alt_c := _nearest_carrier_for(sq)
		if not alt_c.is_empty():
			var apos := Vector2(alt_c.get("pos", Vector2.ZERO))
			_steer_squadron_to(sq, apos, Vector2(alt_c.get("vel", Vector2.ZERO)), (apos - Vector2(sq.get("pos", Vector2.ZERO))).angle())
			if apos.distance_to(Vector2(sq.get("pos", Vector2.ZERO))) <= RECOVERY_RANGE_HEX:
				recover_squadrons(alt_c, 1, true)


func _step_hunter_killer_squadron(sq: Dictionary, cside: String) -> bool:
	var sq_pos: Vector2 = Vector2(sq.get("pos", Vector2.ZERO))
	var best_pos := Vector2.ZERO
	var best_d: float = 120.0
	var best_kind := ""
	var best_ref: Dictionary = {}
	# 1. Hunt enemy drifting/cold missile pods.
	if g.pod_ops != null:
		for p_raw in g.pod_ops.active_pods:
			var pod: Dictionary = p_raw
			if bool(pod.get("dead", false)) or str(pod.get("side", "")) == cside:
				continue
			var d: float = sq_pos.distance_to(Vector2(pod["pos"]))
			if d < best_d:
				best_d = d
				best_pos = Vector2(pod["pos"])
				best_kind = "pod"
				best_ref = pod
	# 2. Hunt enemy recon probes.
	for m_raw in g.missiles:
		var mp: Dictionary = m_raw
		if bool(mp.get("dead", false)) or not bool(mp.get("probe", false)) or str(mp.get("side", "")) == cside:
			continue
		var dm: float = sq_pos.distance_to(Vector2(mp["pos"]))
		if dm < best_d:
			best_d = dm
			best_pos = Vector2(mp["pos"])
			best_kind = "probe"
			best_ref = mp
	# 3. Hunt enemy sensor satellites.
	for sat_raw in (g.satellites as Array):
		var sat: Dictionary = sat_raw
		if not bool(sat.get("alive", false)) or str(sat.get("side", "")) == cside:
			continue
		var ds: float = sq_pos.distance_to(Vector2(sat["pos"]))
		if ds < best_d:
			best_d = ds
			best_pos = Vector2(sat["pos"])
			best_kind = "sat"
			best_ref = sat
	if best_kind == "":
		return false
	_steer_squadron_to(sq, best_pos, Vector2.ZERO, (best_pos - sq_pos).angle())
	if best_d <= 14.0 and float(g.game_time) - float(sq.get("hk_last_shot", -99.0)) >= 2.2:
		sq["hk_last_shot"] = float(g.game_time)
		if best_kind == "pod":
			best_ref["dead"] = true
			g._log("[color=#ffd24c]HUNTER-KILLER: %s sweeps and destroys enemy missile pod![/color]" % g._shown_name(sq))
		elif best_kind == "probe":
			best_ref["dead"] = true
			g._log("[color=#ffd24c]HUNTER-KILLER: %s shoots down enemy recon probe![/color]" % g._shown_name(sq))
		elif best_kind == "sat":
			best_ref["alive"] = false
			g._log("[color=#ffd24c]HUNTER-KILLER: %s destroys enemy sensor satellite![/color]" % g._shown_name(sq))
	return true


var _wing_steer_accum: float = 0.0


func step(dt: float) -> void:
	if g == null:
		return
	for s_item in g.fleet:
		var s: Dictionary = s_item
		if bool(s.get("is_lac_squadron", false)) and bool(s.get("alive", false)):
			var cur_hp: int = int(s.get("hull_hp", -1))
			if int(s.get("_last_craft_hp", -2)) != cur_hp:
				s["_last_craft_hp"] = cur_hp
				sync_craft_alive(s)
		elif bool(s.get("clac_carrier", false)) and not bool(s.get("alive", false)) and not bool(s.get("lac_loss_handled", false)):
			s["lac_loss_handled"] = true
			handle_carrier_destroyed(s)
	_wing_steer_accum += dt
	if _wing_steer_accum >= 0.20:
		var w_dt: float = _wing_steer_accum
		_wing_steer_accum = 0.0
		_step_wing_formations(w_dt)


func ai_step() -> void:
	if g == null:
		return
	var r_sq: float = AI_LAUNCH_RANGE_HEX * AI_LAUNCH_RANGE_HEX
	const SALVO_THREAT_R2: float = 42.0 * 42.0
	var passive_r: float = float(g.PASSIVE_SHIP_RANGE) * 1.1
	var passive_r2: float = passive_r * passive_r
	var salvos_by_carrier: Dictionary = {}
	for m_item in g.missiles:
		var m: Dictionary = m_item
		if not bool(m.get("dead", false)) and str(m.get("side", "")) == "friendly":
			var mt_id: String = str((m.get("target", {}) as Dictionary).get("id", ""))
			if mt_id != "":
				if not salvos_by_carrier.has(mt_id):
					salvos_by_carrier[mt_id] = []
				(salvos_by_carrier[mt_id] as Array).append(m)
	for s_item in g.hostiles:
		var c: Dictionary = s_item
		if not bool(c.get("alive", false)) or not bool(c.get("clac_carrier", false)):
			continue
		var cpos := Vector2(c.get("pos", Vector2.ZERO))
		var cid := str(c.get("id", ""))
		# Determine smart hostile CLAC wing doctrine
		var threatened_salvo := false
		for m_item in (salvos_by_carrier.get(cid, []) as Array):
			var m: Dictionary = m_item
			if cpos.distance_squared_to(Vector2(m.get("pos", Vector2.ZERO))) <= SALVO_THREAT_R2:
				threatened_salvo = true
				break
		var nearest_f_d2: float = INF
		var any_f_detected := false
		for f_item in g.friendlies:
			var f: Dictionary = f_item
			if not bool(f.get("alive", false)):
				continue
			var fd2: float = cpos.distance_squared_to(Vector2(f.get("pos", Vector2.ZERO)))
			if fd2 < nearest_f_d2:
				nearest_f_d2 = fd2
			if fd2 <= passive_r2:
				any_f_detected = true
		var want_doc := "alpha_strike"
		if threatened_salvo or nearest_f_d2 <= 48.0 * 48.0:
			want_doc = "cap_screen"
		elif not any_f_detected:
			want_doc = "standoff_recon"
		if wing_doctrine(c) != want_doc:
			set_wing_doctrine(c, want_doc, true)
		if effective_launch_rate(c) <= 0:
			continue
		var emb: Array = c.get("lac_embarked", [])
		if not emb.is_empty():
			var in_rng: bool = nearest_f_d2 <= r_sq
			if in_rng or want_doc == "standoff_recon":
				launch_squadrons(c)


func _draw_dashed_line_local(canvas: CanvasItem, a: Vector2, b: Vector2, col: Color, width: float = 1.2, dash: float = 6.0, gap: float = 5.0) -> void:
	var v := b - a
	var total := v.length()
	if total < 2.0:
		return
	var dir := v / total
	var pos := 0.0
	while pos < total:
		var seg_end := minf(total, pos + dash)
		canvas.draw_line(a + dir * pos, a + dir * seg_end, col, width, true)
		pos += dash + gap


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

	var sel: Dictionary = g._ship(g.selected_ship) if g.selected_ship != "" else {}
	var focus_carrier_id := ""
	if not sel.is_empty() and bool(sel.get("alive", false)) and str(sel.get("side", "")) == "friendly":
		if bool(sel.get("clac_carrier", false)):
			focus_carrier_id = str(sel.get("id", ""))
		elif bool(sel.get("is_lac_squadron", false)):
			focus_carrier_id = str(sel.get("lac_parent_id", ""))

	# 1. Selected friendly CLAC: 6-hex recovery ring + active Wing Doctrine zone overlay.
	if focus_carrier_id != "":
		var c_foc: Dictionary = g._ship(focus_carrier_id)
		if not c_foc.is_empty() and bool(c_foc.get("alive", false)) and bool(c_foc.get("clac_carrier", false)):
			var sp_c: Vector2 = mid_screen + (Vector2(c_foc["pos"]) - mid_world) * px
			var rad: float = RECOVERY_RANGE_HEX * px
			var doc: String = wing_doctrine(c_foc)
			var dcol: Color = doctrine_color(doc)
			if rad >= 14.0 and view.intersects(Rect2(sp_c - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0))):
				canvas.draw_arc(sp_c, rad, 0.0, TAU, 48, Color(0.24, 0.90, 0.58, 0.28), 1.3, true)
				var hdr_txt := "LAC RECOVERY 6hx · %s%s" % [doctrine_label(doc).to_upper(), " [RTB]" if bool(c_foc.get("lac_rtb", false)) else ""]
				canvas.draw_string(font, sp_c + Vector2(-58.0, -rad - 5.0), hdr_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(dcol.r, dcol.g, dcol.b, 0.78))
			var threat_dir := _threat_dir_for_carrier(c_foc)
			if doc == "cap_screen":
				var cap_r := CAP_RING_HEX * px
				if cap_r >= 10.0:
					canvas.draw_arc(sp_c, cap_r, 0.0, TAU, 40, Color(dcol.r, dcol.g, dcol.b, 0.42), 1.2, true)
			elif doc == "standoff_recon":
				var r_arc := RECON_PICKET_HEX * px
				var base_ang := threat_dir.angle()
				if r_arc >= 18.0:
					canvas.draw_arc(sp_c, r_arc, base_ang - deg_to_rad(46.0), base_ang + deg_to_rad(46.0), 28, Color(dcol.r, dcol.g, dcol.b, 0.42), 1.4, true)
			elif doc == "alpha_strike":
				var tgt: Dictionary = g._target_of(c_foc)
				if tgt.is_empty() or not bool(tgt.get("alive", false)) or not bool(g._detected_ship(tgt)):
					tgt = _nearest_enemy_for(c_foc)
				if not tgt.is_empty():
					var sp_t: Vector2 = mid_screen + (Vector2(tgt["pos"]) - mid_world) * px
					_draw_dashed_line_local(canvas, sp_c, sp_t, Color(dcol.r, dcol.g, dcol.b, 0.34), 1.2, 7.0, 6.0)

	# 2. Visual wing formations & tethers connecting deployed squadrons of each carrier.
	for c_item in g.fleet:
		var c_sh: Dictionary = c_item
		if not bool(c_sh.get("alive", false)) or not bool(c_sh.get("clac_carrier", false)):
			continue
		var is_hc := str(c_sh.get("side", "friendly")) == "hostile"
		if is_hc and not bool(g._detected_ship(c_sh)):
			continue
		var wing: Array = deployed_squadrons(c_sh)
		if wing.is_empty():
			continue
		var cid := str(c_sh.get("id", ""))
		var is_focused := (cid == focus_carrier_id)
		var c_doc := wing_doctrine(c_sh)
		var w_col := doctrine_color(c_doc) if not is_hc else Color(1.0, 0.45, 0.32, 0.55)
		var sp_carrier := mid_screen + (Vector2(c_sh["pos"]) - mid_world) * px
		var active_pts: Array[Vector2] = []
		for sq_item in wing:
			var sq: Dictionary = sq_item
			if is_hc and not bool(g._detected_ship(sq)):
				continue
			var sp_sq := mid_screen + (Vector2(sq["pos"]) - mid_world) * px
			if bool(sq.get("lac_rtb", false)):
				_draw_dashed_line_local(canvas, sp_sq, sp_carrier, Color(RTB_COLOR.r, RTB_COLOR.g, RTB_COLOR.b, 0.65 if is_focused else 0.36), 1.3, 5.0, 4.0)
			else:
				active_pts.append(sp_sq)
				if is_focused and not is_hc:
					# Subtle tether from carrier to wing or station marker
					canvas.draw_line(sp_carrier, sp_sq, Color(w_col.r, w_col.g, w_col.b, 0.16), 1.0, true)
		# Draw wing formation links between adjacent squadrons in the wing
		if active_pts.size() >= 2 and (not is_hc or is_focused):
			var link_alpha := 0.52 if is_focused else 0.24
			var link_col := Color(w_col.r, w_col.g, w_col.b, link_alpha)
			if c_doc == "alpha_strike":
				# Chevron V-links radiating from lead squadron [0]
				var lead_pt: Vector2 = active_pts[0]
				for k in range(1, active_pts.size()):
					var prev_pt: Vector2 = lead_pt if k <= 2 else active_pts[k - 2]
					canvas.draw_line(prev_pt, active_pts[k], link_col, 1.2, true)
			else:
				for k in range(active_pts.size() - 1):
					canvas.draw_line(active_pts[k], active_pts[k + 1], link_col, 1.1, true)

	# 3. Compact craft-count pips + wing doctrine badge under visible LAC squadrons.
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
		var is_rtb := bool(s.get("lac_rtb", false))
		var s_doc := wing_doctrine(s)
		var alive_col := (RTB_COLOR if is_rtb else doctrine_color(s_doc)) if not is_h else Color(1.0, 0.48, 0.35, 0.92)
		var dead_col := Color(0.28, 0.32, 0.36, 0.55)
		for k in range(cm):
			canvas.draw_rect(Rect2(px0 + float(k) * (pip_w + gap), py0, pip_w, 3.0), alive_col if k < ca else dead_col, true)
		if not is_h or px >= 3.2:
			var tag := "RTB" if is_rtb else doctrine_short(s_doc)
			if not is_rtb and s_doc == "alpha_strike" and bool(s.get("lac_alpha_coherent", false)):
				tag = "STK*"
			canvas.draw_string(font, Vector2(px0 + total_w + 4.0, py0 + 4.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(alive_col.r, alive_col.g, alive_col.b, 0.88))


func to_dict() -> Dictionary:
	return {
		"next_lac_seq": _next_lac_seq,
	}


func from_dict(d: Dictionary) -> void:
	_next_lac_seq = maxi(1, int(d.get("next_lac_seq", 1)))
