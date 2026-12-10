# Build 121: Pure Tactical Q-Ship Operations (HMS Wayfarer — Disguised Merchant Raider).
# Handles merchant disguise initialization, unmasking (manual, weapons fire, or close-scan reveal),
# Surprise Alpha-Strike bonuses (-2 MQL & +25% close-range damage for 1 cycle), close-scan checks,
# cycle-end decay, and boxy merchant-freighter vector silhouette geometry.
# Zero SceneTree or Control dependencies; fully headlessly testable.
class_name QShipOps
extends RefCounted

const CLOSE_SCAN_RANGE := 8.0
const ALPHA_MQL_BONUS := -2
const ALPHA_DAMAGE_MULT := 1.25
const SHOCK_RANGE := 40.0
const RAIDER_BOARD_CLOSE_RANGE := 14.0


static func is_qship(ship: Dictionary) -> bool:
	if ship.is_empty():
		return false
	if ship.has("q_ship"):
		return bool(ship["q_ship"])
	var d_val = ship.get("data", {})
	if typeof(d_val) == TYPE_DICTIONARY:
		return bool((d_val as Dictionary).get("q_ship", false))
	return false


static func is_disguised(ship: Dictionary) -> bool:
	return is_qship(ship) and bool(ship.get("q_disguised", false))


static func _default_disguise_name(real_name: String, spec: Dictionary) -> String:
	var explicit := str(spec.get("q_disguise_name", "")).strip_edges()
	if explicit != "":
		return explicit
	var base := real_name.strip_edges()
	for pref in ["HMS ", "PNS ", "IAN ", "SNS ", "RMN "]:
		if base.begins_with(pref):
			base = base.trim_prefix(pref)
			break
	if base == "":
		base = "Wayfarer"
	if base.begins_with("MV "):
		return base
	return "MV " + base


static func _default_real_name(ship: Dictionary, spec: Dictionary) -> String:
	var cur := str(ship.get("q_real_name", "")).strip_edges()
	if cur != "":
		return cur
	var raw := str(ship.get("name", spec.get("name", "Wayfarer"))).strip_edges()
	if raw == "":
		raw = "Wayfarer"
	var navy := str(spec.get("navy", "")).strip_edges().to_upper()
	if navy == "RMN" and not raw.begins_with("HMS ") and not raw.begins_with("MV "):
		return "HMS " + raw
	return raw


static func init_ship_qship(ship: Dictionary, spec: Dictionary, start_disguised: bool = true) -> void:
	var is_q := bool(spec.get("q_ship", false)) or bool(ship.get("q_ship", false))
	ship["q_ship"] = is_q
	ship["q_alpha_cycles"] = 0
	if not is_q:
		ship["q_disguised"] = false
		return
	var real_n := _default_real_name(ship, spec)
	ship["q_real_name"] = real_n
	var disg_n := _default_disguise_name(real_n, spec)
	ship["q_disguise_name"] = disg_n
	ship["q_disguised"] = start_disguised
	ship["name"] = disg_n if start_disguised else real_n


static func unmask_ship(ship: Dictionary, reason: String = "manual") -> Dictionary:
	if not is_disguised(ship):
		return {
			"ok": false,
			"surprise": false,
			"reason": reason,
			"name": str(ship.get("name", "")),
			"disguise_name": str(ship.get("q_disguise_name", "")),
		}
	var old_disguise := str(ship.get("q_disguise_name", ship.get("name", "MV Wayfarer")))
	var real_n := str(ship.get("q_real_name", ""))
	if real_n == "":
		var d_val = ship.get("data", {})
		var spec: Dictionary = d_val if typeof(d_val) == TYPE_DICTIONARY else {}
		real_n = str(spec.get("name", "Wayfarer"))
	ship["q_disguised"] = false
	var surprise := (reason != "scanned")
	ship["q_alpha_cycles"] = 1 if surprise else 0
	ship["name"] = real_n
	return {
		"ok": true,
		"surprise": surprise,
		"reason": reason,
		"name": real_n,
		"disguise_name": old_disguise,
	}


static func alpha_mql_bonus(ship: Dictionary) -> int:
	return ALPHA_MQL_BONUS if int(ship.get("q_alpha_cycles", 0)) > 0 else 0


static func alpha_damage_mult(ship: Dictionary) -> float:
	return ALPHA_DAMAGE_MULT if int(ship.get("q_alpha_cycles", 0)) > 0 else 1.0


static func check_close_scan_reveal(qship: Dictionary, enemies: Array) -> Dictionary:
	if not is_disguised(qship) or not bool(qship.get("alive", true)):
		return {}
	var qpos := Vector2(qship.get("pos", Vector2.ZERO))
	var best_enemy: Dictionary = {}
	var best_dist := CLOSE_SCAN_RANGE + 0.001
	for item in enemies:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var e: Dictionary = item
		if not bool(e.get("alive", false)) or bool(e.get("withdrawn", false)):
			continue
		var d := qpos.distance_to(Vector2(e.get("pos", Vector2.ZERO)))
		if d <= CLOSE_SCAN_RANGE and d < best_dist:
			best_dist = d
			best_enemy = e
	return best_enemy


static func tick_cycle_end(ships: Array) -> void:
	for item in ships:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var s: Dictionary = item
		var left := int(s.get("q_alpha_cycles", 0))
		if left > 0:
			s["q_alpha_cycles"] = maxi(0, left - 1)


# Boxy modular merchant-freighter silhouette in ship space (+x forward, +y starboard).
static func merchant_outline() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(0.96, 0.24),
		Vector2(0.84, 0.34),
		Vector2(0.62, 0.34),
		Vector2(0.58, 0.42),
		Vector2(-0.56, 0.42),
		Vector2(-0.60, 0.32),
		Vector2(-0.92, 0.32),
		Vector2(-0.98, 0.22),
		Vector2(-0.98, -0.22),
		Vector2(-0.92, -0.32),
		Vector2(-0.60, -0.32),
		Vector2(-0.56, -0.42),
		Vector2(0.58, -0.42),
		Vector2(0.62, -0.34),
		Vector2(0.84, -0.34),
		Vector2(0.96, -0.24),
	])
