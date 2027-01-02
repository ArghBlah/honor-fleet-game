# Build 120: Tactical Missile Pod Operations (Honorverse SD(P) / DD(P) Pod-Layers).
# Handles pod initialization, wave-stacked programming, staggered ejection, dispersion & target
# orientation, stealthy close-range PD/laser pod interception, simultaneous wave ignition into
# grouped missile salvos, and 100% GPU-batched hexagonal rendering.
class_name PodOps
extends RefCounted

const MissileTypesType = preload("res://scripts/combat/missile_types.gd")
const MissileControllerType = preload("res://scripts/combat/missile_controller.gd")
const LightSpeedType = preload("res://scripts/combat/light_speed.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const OrdnanceSpriteLibraryType = preload("res://scripts/ui/ordnance_sprite_library.gd")

const DEFAULT_MISSILES_PER_POD := 10
const EJECT_DURATION := 1.6
const EJECT_STAGGER := 0.18
const SPENT_FADE_S := 12.0
const STREAK_LIFE_S := 1.25
const POD_DETECT_MULT := 0.25         # un-ignited drifting pods detected inside 25% of SENSOR_RANGE
const POD_INTERCEPT_RANGE := 12.0     # close-range enemy PD/lasers pick off drifting pods <= 12 hexes
const POD_INTERCEPT_INTERVAL := 1.0   # seconds between close-in pod interception bursts per defender
const POD_INTERCEPT_MAX_PER_TICK := 2
const IGNITE_WINDOW_S := 0.15         # pods igniting within 0.15 s merge into one wave salvo
const MAX_WAVE_SALVO_MISSILES := 120  # split massive barrages (> 120 msl) into crisp wave salvos
const POD_CLUSTER_RADIUS := 14.0      # Build 319: 2D spatial clustering radius (hexes)
const POD_CLUSTER_MAX_SPAN := 14.0    # Build 319: max 2D span of a single wave cluster before bisection
const POD_BADGE_CLUSTER_RADIUS := 18.0
const MAX_STAGED_PER_SHIP := 60       # performance safety cap per ship for cold-staged pod stacks
const MINEFIELD_STOP_SPEED := 0.15    # speed (hex/s) below which a cold pod cloud counts as a stationary minefield
const PROXIMITY_AMBUSH_RANGE := 45.0  # Build 412 (Packet 13): auto-ignite cold pods when a hostile enters 45 hx
const AI_POD_MAX_RANGE := 148.0

var g: Control
var active_pods: Array = []
var queued_pod_rolls: Array = []
var queued_pod_ignitions: Array = []
var pod_launch_streaks: Array = []

var _next_pod_id: int = 1
var _next_roll_id: int = 1
var _next_ignite_id: int = 1
var _cycle_rolled_by_ship: Dictionary = {}
var _pod_intercept_cd: Dictionary = {}

# Reusable GPU batching buffers for silky-smooth rendering of 100+ pods.
var _tri_pts := PackedVector2Array()
var _tri_cols := PackedColorArray()
var _tri_idx := PackedInt32Array()
var _line_pts := PackedVector2Array()
var _line_cols := PackedColorArray()
var _hex_pts := PackedVector2Array()
var _det_cache_accum: float = 0.0
var _intercept_accum: float = 0.0

const _HEX_COS := [1.0, 0.5, -0.5, -1.0, -0.5, 0.5]
const _HEX_SIN := [0.0, 0.8660254, 0.8660254, 0.0, -0.8660254, -0.8660254]


func _init(host: Control = null) -> void:
	g = host
	_hex_pts.resize(6)


func reset() -> void:
	active_pods = []
	queued_pod_rolls = []
	queued_pod_ignitions = []
	_intercept_accum = 0.0
	pod_launch_streaks = []
	_next_pod_id = 1
	_next_roll_id = 1
	_next_ignite_id = 1
	_cycle_rolled_by_ship = {}
	_pod_intercept_cd = {}
	_det_cache_accum = 0.0


func on_cycle_end(cycle_seconds: float = 10.0) -> void:
	var carry: Array = []
	for item in queued_pod_rolls:
		var ord: Dictionary = item
		if bool(ord.get("fired", false)):
			continue
		var rd: float = float(ord.get("roll_delay", 0.0))
		if rd > cycle_seconds - 0.001:
			ord["roll_delay"] = maxf(0.0, rd - cycle_seconds)
			carry.append(ord)
	queued_pod_rolls = carry
	var carry_ig: Array = []
	for ig_item in queued_pod_ignitions:
		var ig_ord: Dictionary = ig_item
		if bool(ig_ord.get("fired", false)):
			continue
		var ig_d: float = float(ig_ord.get("ignite_delay", 0.0))
		if ig_d > cycle_seconds - 0.001:
			ig_ord["ignite_delay"] = maxf(0.0, ig_d - cycle_seconds)
			carry_ig.append(ig_ord)
	queued_pod_ignitions = carry_ig
	_cycle_rolled_by_ship.clear()


func init_ship_pods(ship: Dictionary, spec: Dictionary = {}) -> void:
	var src: Dictionary = spec if not spec.is_empty() else (ship.get("data", {}) as Dictionary)
	var is_pod_layer: bool = bool(src.get("pod_layer", false)) or str(src.get("architecture", "")) == "pod_layer"
	var rr: int = maxi(0, int(src.get("pod_roll_rate", 0))) if is_pod_layer else 0
	var rr_max: int = maxi(rr, int(src.get("pod_roll_rate_max", rr))) if is_pod_layer else 0
	var pmax: int = maxi(0, int(src.get("pods_max", 0))) if is_pod_layer else 0
	var pleft: int = clampi(int(src.get("pods_left", pmax)), 0, pmax) if is_pod_layer else 0
	var mpp: int = maxi(1, int(src.get("missiles_per_pod", DEFAULT_MISSILES_PER_POD)))
	ship["pod_layer"] = is_pod_layer
	ship["pod_roll_rate"] = rr
	ship["pod_roll_rate_max"] = rr_max
	ship["pods_max"] = pmax
	ship["pods_left"] = pleft
	ship["missiles_per_pod"] = mpp
	ship["pod_bays_damaged"] = 0


func effective_roll_rate(ship: Dictionary) -> int:
	if ship.is_empty() or not bool(ship.get("pod_layer", false)):
		return 0
	if not bool(ship.get("alive", true)) or bool(ship.get("destroyed", false)) or bool(ship.get("withdrawn", false)):
		return 0
	if int(ship.get("pods_left", 0)) <= 0:
		return 0
	if g != null and g.has_method("_bridge_state"):
		var bstate: Dictionary = g._bridge_state(ship)
		if bool(bstate.get("gone", false)):
			return 0
	return maxi(0, int(ship.get("pod_roll_rate", 0)))


func _unfired_queued_pods(ship_id: String) -> int:
	var total: int = 0
	for item in queued_pod_rolls:
		var ord: Dictionary = item
		if not bool(ord.get("fired", false)) and str(ord.get("ship_id", "")) == ship_id:
			total += int(ord.get("count", 0))
	return total


func _unfired_queued_rounds_of_type(ship_id: String, missile_type: String) -> int:
	var total: int = 0
	for item in queued_pod_rolls:
		var ord: Dictionary = item
		if not bool(ord.get("fired", false)) and str(ord.get("ship_id", "")) == ship_id and str(ord.get("missile_type", "standard")) == missile_type:
			var mpp: int = maxi(1, int(ord.get("missiles_per_pod", DEFAULT_MISSILES_PER_POD)))
			var m_cost: int = maxi(1, MissileTypesType.mag_cost(missile_type))
			total += int(ord.get("count", 0)) * mpp * m_cost
	return total


func _unfired_queued_total_rounds(ship_id: String) -> int:
	var total: int = 0
	for item in queued_pod_rolls:
		var ord: Dictionary = item
		if not bool(ord.get("fired", false)) and str(ord.get("ship_id", "")) == ship_id:
			var mt: String = str(ord.get("missile_type", "standard"))
			var mpp: int = maxi(1, int(ord.get("missiles_per_pod", DEFAULT_MISSILES_PER_POD)))
			var m_cost: int = maxi(1, MissileTypesType.mag_cost(mt))
			total += int(ord.get("count", 0)) * mpp * m_cost
	return total


func has_queued_roll(ship_id: String) -> bool:
	for item in queued_pod_rolls:
		var ord: Dictionary = item
		if not bool(ord.get("fired", false)) and str(ord.get("ship_id", "")) == ship_id:
			return true
	return false


func _active_staged_for_ship(ship_id: String) -> int:
	var cnt: int = 0
	for p_item in active_pods:
		var pod: Dictionary = p_item
		if bool(pod.get("dead", false)):
			continue
		var pst: String = str(pod.get("state", ""))
		if (pst == "ejecting" or pst == "drifting") and bool(pod.get("hold_fire", false)) and str(pod.get("ship_id", "")) == ship_id:
			cnt += 1
	return cnt


func available_pods_to_queue(ship: Dictionary, missile_type: String = "standard") -> int:
	var rate: int = effective_roll_rate(ship)
	if rate <= 0:
		return 0
	var sid: String = str(ship.get("id", ""))
	var unfired: int = _unfired_queued_pods(sid)
	var rolled_this_cyc: int = int(_cycle_rolled_by_ship.get(sid, 0))
	var by_pods: int = maxi(0, int(ship.get("pods_left", 0)) - unfired)
	var by_rate: int = maxi(0, rate - unfired - rolled_this_cyc)
	var by_stage_cap: int = maxi(0, MAX_STAGED_PER_SHIP - _active_staged_for_ship(sid) - unfired)
	var mpp: int = maxi(1, int(ship.get("missiles_per_pod", DEFAULT_MISSILES_PER_POD)))
	var m_cost: int = maxi(1, MissileTypesType.mag_cost(missile_type))
	var rounds_per_pod: int = mpp * m_cost
	var stock_avail: int = maxi(0, MissileTypesType.stock_of(ship, missile_type) - _unfired_queued_rounds_of_type(sid, missile_type))
	var mag_avail: int = maxi(0, int(ship.get("magazine", stock_avail)) - _unfired_queued_total_rounds(sid))
	var by_stock: int = int(floor(float(mini(stock_avail, mag_avail)) / float(rounds_per_pod)))
	return maxi(0, mini(mini(by_pods, by_rate), mini(by_stock, by_stage_cap)))


func queue_pod_roll(ship: Dictionary, target: Dictionary, pod_count: int, missile_type: String, roll_delay: float, ignite_delay: float, link_id: int = 0, hold_fire: bool = false) -> Dictionary:
	if ship.is_empty() or pod_count <= 0:
		return {}
	if not hold_fire and target.is_empty():
		return {}
	var avail: int = available_pods_to_queue(ship, missile_type)
	var count: int = mini(pod_count, avail)
	if count <= 0:
		return {}
	var mpp: int = maxi(1, int(ship.get("missiles_per_pod", DEFAULT_MISSILES_PER_POD)))
	var ord: Dictionary = {
		"order_id": _next_roll_id,
		"ship_id": str(ship.get("id", "")),
		"target_id": str(target.get("id", "")) if not target.is_empty() else "",
		"count": count,
		"missiles_per_pod": mpp,
		"missile_type": missile_type,
		"roll_delay": maxf(0.0, roll_delay),
		"ignite_delay": INF if hold_fire else maxf(0.5, ignite_delay),
		"hold_fire": hold_fire,
		"link_id": link_id,
		"fired": false,
	}
	if not target.is_empty() and bool(target.get("blind", false)):
		ord["blind_point"] = Vector2(target.get("pos", Vector2.ZERO))
	_next_roll_id += 1
	queued_pod_rolls.append(ord)
	return ord


func cancel_pod_roll(order_id: int) -> Dictionary:
	for i in range(queued_pod_rolls.size()):
		var ord: Dictionary = queued_pod_rolls[i]
		if int(ord.get("order_id", 0)) == order_id:
			queued_pod_rolls.remove_at(i)
			return ord
	return {}


# Build 125: Summary of cold-staged ("Hold") pods waiting in space (per selected ships & whole fleet).
func staged_pod_summary(side: String = "friendly", ship_ids: Array = []) -> Dictionary:
	var sel_set: Dictionary = {}
	for raw_id in ship_ids:
		var sid := str(raw_id)
		if sid != "":
			sel_set[sid] = true
	var sel_pods: int = 0
	var sel_msl: int = 0
	var fleet_pods: int = 0
	var fleet_msl: int = 0
	var stationary_pods: int = 0
	var ship_set: Dictionary = {}
	for p_item in active_pods:
		var pod: Dictionary = p_item
		if bool(pod.get("dead", false)) or str(pod.get("side", "friendly")) != side:
			continue
		var pst: String = str(pod.get("state", ""))
		if pst != "ejecting" and pst != "drifting":
			continue
		if not bool(pod.get("hold_fire", false)):
			continue
		var m_cnt: int = int(pod.get("missiles", DEFAULT_MISSILES_PER_POD))
		var psid: String = str(pod.get("ship_id", ""))
		fleet_pods += 1
		fleet_msl += m_cnt
		ship_set[psid] = true
		if Vector2(pod.get("base_vel", Vector2.ZERO)).length() < MINEFIELD_STOP_SPEED:
			stationary_pods += 1
		if sel_set.is_empty() or sel_set.has(psid):
			sel_pods += 1
			sel_msl += m_cnt
	return {
		"pods": sel_pods,
		"missiles": sel_msl,
		"fleet_pods": fleet_pods,
		"fleet_missiles": fleet_msl,
		"ships": ship_set.size(),
		"stationary_pods": stationary_pods,
	}


# Build 125: Queue a command-datalink ignition for cold-staged pods (retargeting onto `target` on fire).
func queue_pod_ignition(side: String, ship_ids: Array, target: Dictionary, ignite_delay: float = 0.0, all_fleet: bool = false) -> Dictionary:
	var summary := staged_pod_summary(side, [] if all_fleet else ship_ids)
	var avail_pods: int = int(summary["fleet_pods"]) if all_fleet else int(summary["pods"])
	if avail_pods <= 0:
		return {}
	var clean_ids: Array[String] = []
	for raw_id in ship_ids:
		var sid := str(raw_id)
		if sid != "" and not clean_ids.has(sid):
			clean_ids.append(sid)
	var ord: Dictionary = {
		"order_id": _next_ignite_id,
		"side": side,
		"ship_ids": clean_ids,
		"all_fleet": all_fleet,
		"target_id": str(target.get("id", "")) if not target.is_empty() else "",
		"ignite_delay": maxf(0.0, ignite_delay),
		"pods": avail_pods,
		"missiles": int(summary["fleet_missiles"]) if all_fleet else int(summary["missiles"]),
		"fired": false,
	}
	if not target.is_empty() and bool(target.get("blind", false)):
		ord["blind_point"] = Vector2(target.get("pos", Vector2.ZERO))
	_next_ignite_id += 1
	queued_pod_ignitions.append(ord)
	return ord


func cancel_pod_ignition(order_id: int) -> Dictionary:
	for i in range(queued_pod_ignitions.size()):
		var ord: Dictionary = queued_pod_ignitions[i]
		if int(ord.get("order_id", 0)) == order_id:
			queued_pod_ignitions.remove_at(i)
			return ord
	return {}


# Build 125: Immediately ignite all matching cold-staged pods onto `target` (or fallback target).
func toggle_proximity_ambush(side: String, ship_ids: Array = []) -> Dictionary:
	var any_off := false
	var affected_pods: int = 0
	for p_item in active_pods:
		var pod: Dictionary = p_item
		if bool(pod.get("dead", false)) or str(pod.get("side", "")) != side or not bool(pod.get("hold_fire", false)):
			continue
		if not ship_ids.is_empty() and not (str(pod.get("ship_id", "")) in ship_ids):
			continue
		if not bool(pod.get("proximity_ambush", false)):
			any_off = true
	var target_state: bool = any_off
	if not any_off and g != null:
		for sid_s in ship_ids:
			var sh_s: Dictionary = g._ship(str(sid_s))
			if not sh_s.is_empty() and not bool(sh_s.get("pod_proximity_ambush", false)):
				target_state = true
				break
	for p_item in active_pods:
		var pod: Dictionary = p_item
		if bool(pod.get("dead", false)) or str(pod.get("side", "")) != side or not bool(pod.get("hold_fire", false)):
			continue
		if not ship_ids.is_empty() and not (str(pod.get("ship_id", "")) in ship_ids):
			continue
		pod["proximity_ambush"] = target_state
		affected_pods += 1
	if g != null:
		for sid_s in ship_ids:
			var sh_s: Dictionary = g._ship(str(sid_s))
			if not sh_s.is_empty():
				sh_s["pod_proximity_ambush"] = target_state
	return {"enabled": target_state, "pods": affected_pods}


func ignite_staged_pods_now(side: String, ship_ids: Array, target: Dictionary = {}, all_fleet: bool = false) -> int:
	var sel_set: Dictionary = {}
	for raw_id in ship_ids:
		var sid := str(raw_id)
		if sid != "":
			sel_set[sid] = true
	var groups: Dictionary = {}
	var ignited_count: int = 0
	var has_new_tgt: bool = not target.is_empty()
	var new_tid: String = str(target.get("id", "")) if has_new_tgt else ""
	var new_blind: Vector2 = Vector2(target.get("pos", Vector2.ZERO)) if (has_new_tgt and bool(target.get("blind", false))) else Vector2.INF
	for p_item in active_pods:
		var pod: Dictionary = p_item
		if bool(pod.get("dead", false)) or str(pod.get("side", "friendly")) != side:
			continue
		var pst: String = str(pod.get("state", ""))
		if pst != "ejecting" and pst != "drifting":
			continue
		if not bool(pod.get("hold_fire", false)):
			continue
		if not all_fleet and not sel_set.is_empty() and not sel_set.has(str(pod.get("ship_id", ""))):
			continue
		pod["hold_fire"] = false
		if has_new_tgt:
			pod["target_id"] = new_tid
			pod["blind_point"] = new_blind
		var gkey: String = _pod_group_key(pod)
		if not groups.has(gkey):
			groups[gkey] = []
		(groups[gkey] as Array).append(pod)
		ignited_count += 1
	for gkey in groups.keys():
		_ignite_pod_group(groups[gkey] as Array)
	return ignited_count


func _deduct_ship_magazine(ship: Dictionary, total_rounds: int) -> void:
	var want: int = maxi(0, total_rounds)
	if want <= 0:
		return
	var cur_mag: int = maxi(0, int(ship.get("magazine", 0)))
	var new_mag: int = maxi(0, cur_mag - want)
	ship["magazine"] = new_mag
	var mm: Dictionary = ship.get("mount_mags", {})
	if mm.is_empty():
		return
	var mm_tot: int = 0
	var keys: Array = mm.keys()
	for k in keys:
		mm_tot += maxi(0, int(mm[k]))
	if mm_tot <= new_mag:
		return
	var excess: int = mm_tot - new_mag
	if new_mag <= 0 or mm_tot <= 0:
		for k in keys:
			mm[k] = 0
		return
	var removed: int = 0
	for i in range(keys.size()):
		var k = keys[i]
		var mv: int = maxi(0, int(mm[k]))
		var cut: int = mini(mv, excess - removed) if i == keys.size() - 1 else mini(mv, int(round(float(mv) * float(excess) / float(mm_tot))))
		mm[k] = mv - cut
		removed += cut
	while removed < excess:
		var best_k := ""
		var best_v: int = 0
		for k in keys:
			var mv: int = maxi(0, int(mm[k]))
			if mv > best_v:
				best_v = mv
				best_k = str(k)
		if best_k == "" or best_v <= 0:
			break
		mm[best_k] = best_v - 1
		removed += 1


func roll_pods_now(ship: Dictionary, target: Dictionary, pod_count: int, missile_type: String, ignite_delay: float, link_id: int = 0, hold_fire: bool = false) -> int:
	if ship.is_empty() or not bool(ship.get("pod_layer", false)) or pod_count <= 0:
		return 0
	if not bool(ship.get("alive", true)) or bool(ship.get("destroyed", false)) or bool(ship.get("withdrawn", false)):
		return 0
	var mpp: int = maxi(1, int(ship.get("missiles_per_pod", DEFAULT_MISSILES_PER_POD)))
	var m_cost: int = maxi(1, MissileTypesType.mag_cost(missile_type))
	var rounds_per_pod: int = mpp * m_cost
	var pods_left: int = maxi(0, int(ship.get("pods_left", 0)))
	var stock_avail: int = MissileTypesType.stock_of(ship, missile_type)
	var mag_avail: int = maxi(0, int(ship.get("magazine", stock_avail)))
	var by_stock: int = int(floor(float(mini(stock_avail, mag_avail)) / float(rounds_per_pod)))
	var sid: String = str(ship.get("id", ""))
	var by_cap: int = maxi(0, MAX_STAGED_PER_SHIP - _active_staged_for_ship(sid)) if hold_fire else pods_left
	var actual: int = mini(mini(pod_count, pods_left), mini(by_stock, by_cap))
	if actual <= 0:
		return 0
	ship["pods_left"] = pods_left - actual
	var total_rounds: int = actual * rounds_per_pod
	MissileTypesType.consume_stock(ship, missile_type, total_rounds)
	_deduct_ship_magazine(ship, total_rounds)
	_cycle_rolled_by_ship[sid] = int(_cycle_rolled_by_ship.get(sid, 0)) + actual

	var sim_now: float = float(g.game_time) if g != null else 0.0
	var ship_pos: Vector2 = Vector2(ship.get("pos", Vector2.ZERO))
	# Build 125: Pods inherit the deploying ship's exact Newtonian momentum & heading.
	# Coming to a complete stop lays a stationary stealth pod minefield!
	var ship_vel: Vector2 = Vector2(ship.get("vel", Vector2.ZERO))
	var facing: float = float(ship.get("facing", 0.0))
	var fwd: Vector2 = Vector2.from_angle(facing)
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var eff_ignite_delay: float = INF if hold_fire else maxf(0.5, ignite_delay)
	var ignite_at: float = INF if hold_fire else (sim_now + eff_ignite_delay)
	var eff_stagger: float = EJECT_STAGGER
	if not hold_fire and float(actual) * eff_stagger + 0.35 > eff_ignite_delay:
		eff_stagger = maxf(0.02, (eff_ignite_delay - 0.35) / float(maxi(1, actual)))
	var tgt_id: String = str(target.get("id", "")) if not target.is_empty() else ""
	var is_blind: bool = (not target.is_empty()) and bool(target.get("blind", false))
	var blind_pt: Vector2 = Vector2(target.get("pos", Vector2.ZERO)) if is_blind else Vector2.INF
	var side_str: String = str(ship.get("side", "friendly"))

	for i in range(actual):
		var side_sign: float = -1.0 if (i % 2 == 0) else 1.0
		var tier: int = int(i / 2)
		var bay_off: Vector2 = -fwd * (0.45 + float(tier) * 0.22) + right * (side_sign * (0.35 + float(tier) * 0.14))
		var fan_v: Vector2 = -fwd * (0.42 + float(tier) * 0.12) + right * (side_sign * (0.72 + float(tier) * 0.20))
		var delay_i: float = float(i) * eff_stagger
		var pod: Dictionary = {
			"id": _next_pod_id,
			"ship_id": sid,
			"ship_name": str(ship.get("name", sid)),
			"missile_size": int(ship.get("missile_size", 7)),
			"side": side_str,
			"target_id": tgt_id,
			"blind_point": blind_pt,
			"missile_type": missile_type,
			"missiles": mpp,
			"link_id": link_id,
			"hold_fire": hold_fire,
			"proximity_ambush": hold_fire and bool(ship.get("pod_proximity_ambush", false)),
			"state": "ejecting",
			"pos": ship_pos + bay_off,
			"bay_off": bay_off,
			"vel": ship_vel + fan_v,
			"base_vel": ship_vel,
			"fan_vel": fan_v,
			"facing": facing if hold_fire else (facing + PI + side_sign * 0.38),
			"deploy_facing": facing,
			"eject_age": -delay_i,
			"ignite_at": ignite_at,
			"spent_age": 0.0,
			"puffed": false,
			"dead": false,
		}
		_next_pod_id += 1
		active_pods.append(pod)

	if g != null:
		var visible_roll: bool = side_str != "hostile" or bool(g._detected_ship(ship))
		if visible_roll and g.tactical_audio != null:
			g.tactical_audio.play("pod_roll", ship_pos, clampf(0.8 + float(actual) * 0.04, 0.8, 1.2))
		if side_str != "hostile" and g.has_method("_chatter_emit"):
			g._chatter_emit("pods_rolled", ship, {"count": actual})
		if visible_roll:
			var mt_tag: String = MissileTypesType.short_tag(missile_type)
			var mt_str: String = (mt_tag + " ") if mt_tag != "" else ""
			if hold_fire:
				var stopped_note: String = " — stationary minefield" if ship_vel.length() < MINEFIELD_STOP_SPEED else (" — coasting at %.1f hx/s" % ship_vel.length())
				var staged_now: int = _active_staged_for_ship(sid)
				g._log("[color=#70e8ff]%s rolls %d %spod%s COLD (HOLD%s; %d staged). Pods left: %d/%d.[/color]" % [
					str(g._shown_name(ship)), actual, mt_str, "" if actual == 1 else "s",
					stopped_note, staged_now, int(ship["pods_left"]), int(ship["pods_max"])])
			else:
				g._log("[color=#70e8ff]%s rolls %d %spod%s (%d missiles; ignite at mission %.1f s). Pods left: %d/%d.[/color]" % [
					str(g._shown_name(ship)), actual, mt_str, "" if actual == 1 else "s",
					actual * mpp, ignite_at, int(ship["pods_left"]), int(ship["pods_max"])])
	return actual


func _resolve_ship(ship_id: String) -> Dictionary:
	if g == null or ship_id == "":
		return {}
	return g._ship(ship_id)


func _resolve_pod_target(pod: Dictionary, shooter: Dictionary) -> Dictionary:
	var bp: Vector2 = Vector2(pod.get("blind_point", Vector2.INF))
	if bp.is_finite():
		if g != null and g.has_method("_blind_point"):
			return g._blind_point(bp)
		return {"id": "blind", "pos": bp, "vel": Vector2.ZERO, "alive": true, "blind": true}
	var tid: String = str(pod.get("target_id", ""))
	if g != null and tid != "":
		var t: Dictionary = g._ship(tid)
		if not t.is_empty() and bool(t.get("alive", false)):
			var side_s: String = str(pod.get("side", "friendly"))
			if not bool(g._boarders_aboard(t, side_s)):
				return t
	if g != null and not shooter.is_empty():
		var fallback: Dictionary = g._target_of(shooter)
		if not fallback.is_empty():
			return fallback
		var nearest: Dictionary = g._nearest_enemy(shooter, false, true)
		if not nearest.is_empty():
			return nearest
	return {}


func _pod_target_pos(pod: Dictionary) -> Vector2:
	var bp: Vector2 = Vector2(pod.get("blind_point", Vector2.INF))
	if bp.is_finite():
		return bp
	var tid: String = str(pod.get("target_id", ""))
	if g != null and tid != "":
		var t: Dictionary = g._ship(tid)
		if not t.is_empty():
			return Vector2(t.get("pos", Vector2.ZERO))
	return Vector2(pod.get("pos", Vector2.ZERO)) + Vector2.from_angle(float(pod.get("facing", 0.0))) * 20.0


func _sensor_range_for_pods() -> float:
	if g != null:
		return float(g.SENSOR_RANGE) * POD_DETECT_MULT
	return 120.0 * POD_DETECT_MULT


func is_pod_detected_by_side(pod: Dictionary, viewer_side: String) -> bool:
	var pside: String = str(pod.get("side", "friendly"))
	if pside == viewer_side:
		return true
	if g == null:
		return false
	var ppos: Vector2 = Vector2(pod.get("pos", Vector2.ZERO))
	var det_r: float = _sensor_range_for_pods()
	var det_r_sq: float = det_r * det_r
	var viewers: Array = g.hostiles if viewer_side == "hostile" else g.friendlies
	for v_item in viewers:
		var v: Dictionary = v_item
		if not bool(v.get("alive", false)):
			continue
		if ppos.distance_squared_to(Vector2(v.get("pos", Vector2.ZERO))) <= det_r_sq:
			return true
	var probe_r_sq: float = pow(float(g.PROBE_SENSOR_RANGE) * POD_DETECT_MULT, 2.0)
	for pr_item in g.probes:
		var pr: Dictionary = pr_item
		if not bool(pr.get("alive", false)) or str(pr.get("side", "")) != viewer_side:
			continue
		if ppos.distance_squared_to(Vector2(pr.get("pos", Vector2.ZERO))) <= probe_r_sq:
			return true
	return false


func schedule_pod_stand_down(side: String, ship_id: String, include_all_side: bool, src_pos: Vector2, now_t: float, src_name: String) -> int:
	for ord_v in queued_pod_rolls:
		var ord: Dictionary = ord_v as Dictionary
		if bool(ord.get("fired", false)):
			continue
		var ord_sid: String = str(ord.get("ship_id", ""))
		var ord_ship: Dictionary = _resolve_ship(ord_sid)
		var ord_side: String = "hostile" if (not ord_ship.is_empty() and g != null and g._is_hostile(ord_ship)) else "friendly"
		if (include_all_side and ord_side == side) or ord_sid == ship_id:
			ord["fired"] = true
	for ig_v in queued_pod_ignitions:
		var ig_ord: Dictionary = ig_v as Dictionary
		if bool(ig_ord.get("fired", false)):
			continue
		if str(ig_ord.get("side", "friendly")) != side:
			continue
		if include_all_side or bool(ig_ord.get("all_fleet", false)):
			ig_ord["fired"] = true
			continue
		var ids: Array = ig_ord.get("ship_ids", [])
		if ids.has(ship_id) and ids.size() <= 1:
			ig_ord["fired"] = true
	var count: int = 0
	for p_item in active_pods:
		var pod: Dictionary = p_item as Dictionary
		if bool(pod.get("dead", false)) or str(pod.get("state", "")) == "spent":
			continue
		if str(pod.get("side", "friendly")) != side:
			continue
		if not include_all_side and str(pod.get("ship_id", "")) != ship_id:
			continue
		var lag: float = LightSpeedType.lag_seconds(src_pos.distance_to(Vector2(pod["pos"])))
		var arrive_t: float = now_t + lag
		if not pod.has("stand_down_t") or arrive_t < float(pod["stand_down_t"]):
			pod["stand_down_t"] = arrive_t
			pod["stand_down_from"] = src_name
		count += 1
	return count


func has_pending_stand_downs(now_t: float) -> bool:
	for p_item in active_pods:
		var pod: Dictionary = p_item as Dictionary
		if bool(pod.get("dead", false)) or str(pod.get("state", "")) == "spent":
			continue
		if pod.has("stand_down_t") and now_t < float(pod["stand_down_t"]) + 0.1:
			return true
	return false


func step(dt: float, sim_t: float) -> void:
	# 1. Execute queued pod rolls whose roll_delay has been reached in the current cycle.
	var due_time: float = float(g.cycle_t) if g != null else sim_t
	for item in queued_pod_rolls:
		var ord: Dictionary = item
		if bool(ord.get("fired", false)):
			continue
		if float(ord.get("roll_delay", 0.0)) <= due_time + 0.001:
			ord["fired"] = true
			var shooter: Dictionary = _resolve_ship(str(ord.get("ship_id", "")))
			if shooter.is_empty():
				continue
			var is_hold: bool = bool(ord.get("hold_fire", false))
			var tgt: Dictionary = _resolve_pod_target(ord, shooter)
			if not is_hold and tgt.is_empty():
				continue
			roll_pods_now(
				shooter,
				tgt,
				int(ord.get("count", 0)),
				str(ord.get("missile_type", "standard")),
				float(ord.get("ignite_delay", 5.0)),
				int(ord.get("link_id", 0)),
				is_hold
			)

	# 1b. Execute queued command-datalink pod ignitions when their ignite_delay is reached.
	for ig_item in queued_pod_ignitions:
		var ig_ord: Dictionary = ig_item
		if bool(ig_ord.get("fired", false)):
			continue
		if float(ig_ord.get("ignite_delay", 0.0)) <= due_time + 0.001:
			ig_ord["fired"] = true
			var ig_tgt: Dictionary = _resolve_pod_target(ig_ord, {})
			ignite_staged_pods_now(
				str(ig_ord.get("side", "friendly")),
				ig_ord.get("ship_ids", []),
				ig_tgt,
				bool(ig_ord.get("all_fleet", false))
			)

	# 2. Age & prune launch/interception streaks (in-place compaction).
	if not pod_launch_streaks.is_empty():
		var write_s: int = 0
		for i in range(pod_launch_streaks.size()):
			var st: Dictionary = pod_launch_streaks[i]
			var next_age: float = float(st.get("age", 0.0)) + dt
			st["age"] = next_age
			if next_age < float(st.get("life", STREAK_LIFE_S)):
				pod_launch_streaks[write_s] = st
				write_s += 1
		pod_launch_streaks.resize(write_s)

	# 3. Advance active pods (ejecting -> drifting -> igniting -> spent).
	_det_cache_accum += dt
	var refresh_det_cache: bool = _det_cache_accum >= 0.20
	if refresh_det_cache:
		_det_cache_accum = 0.0
	var igniting_trigger_keys: Dictionary = {}
	for p_item in active_pods:
		var pod: Dictionary = p_item
		if bool(pod.get("dead", false)):
			continue
		if str(pod.get("side", "friendly")) == "hostile" and (refresh_det_cache or not pod.has("_det_friendly")):
			pod["_det_friendly"] = is_pod_detected_by_side(pod, "friendly")
		var pstate: String = str(pod.get("state", "drifting"))
		if pstate == "spent":
			pod["pos"] = Vector2(pod["pos"]) + Vector2(pod["vel"]) * dt
			pod["spent_age"] = float(pod.get("spent_age", 0.0)) + dt
			if float(pod["spent_age"]) >= SPENT_FADE_S:
				pod["dead"] = true
			continue

		if pod.has("stand_down_t") and sim_t >= float(pod["stand_down_t"]):
			pod["dead"] = true
			pod["state"] = "spent"
			if g != null:
				g.flash.append({"pos": Vector2(pod["pos"]), "text": "POD DISARMED", "age": 0.0})
			continue

		if pstate == "ejecting":
			var ea: float = float(pod.get("eject_age", 0.0)) + dt
			pod["eject_age"] = ea
			if ea < 0.0:
				# Still inside pod bay waiting for staggered ejection rail.
				var parent_s: Dictionary = _resolve_ship(str(pod.get("ship_id", "")))
				if not parent_s.is_empty() and bool(parent_s.get("alive", false)):
					pod["pos"] = Vector2(parent_s["pos"]) + Vector2(pod.get("bay_off", Vector2.ZERO))
					pod["base_vel"] = Vector2(parent_s["vel"])
					pod["vel"] = Vector2(parent_s["vel"]) + Vector2(pod.get("fan_vel", Vector2.ZERO))
				continue
			if not bool(pod.get("puffed", false)):
				pod["puffed"] = true
				if g != null and g.vector_vfx != null and is_pod_detected_by_side(pod, "friendly"):
					g.vector_vfx.spawn_pod_eject_puff(Vector2(pod["pos"]), Vector2(pod["vel"]))
			var fv: Vector2 = Vector2(pod.get("fan_vel", Vector2.ZERO)) * maxf(0.0, 1.0 - dt * 0.85)
			if fv.length_squared() < 0.0004:
				fv = Vector2.ZERO
			pod["fan_vel"] = fv
			pod["vel"] = Vector2(pod.get("base_vel", Vector2.ZERO)) + fv
			pod["pos"] = Vector2(pod["pos"]) + Vector2(pod["vel"]) * dt
			if not bool(pod.get("hold_fire", false)):
				if refresh_det_cache or not pod.has("_tgt_pos_c"):
					pod["_tgt_pos_c"] = _pod_target_pos(pod)
				var tgt_p0: Vector2 = pod["_tgt_pos_c"] as Vector2
				var ang0: float = (tgt_p0 - Vector2(pod["pos"])).angle()
				pod["facing"] = lerp_angle(float(pod.get("facing", 0.0)), ang0, clampf(dt * 1.4, 0.0, 1.0))
			if ea >= EJECT_DURATION:
				pod["state"] = "drifting"
		elif pstate == "drifting":
			var fv2: Vector2 = Vector2(pod.get("fan_vel", Vector2.ZERO)) * maxf(0.0, 1.0 - dt * 1.85)
			if fv2.length_squared() < 0.0004:
				fv2 = Vector2.ZERO
			pod["fan_vel"] = fv2
			pod["vel"] = Vector2(pod.get("base_vel", Vector2.ZERO)) + fv2
			pod["pos"] = Vector2(pod["pos"]) + Vector2(pod["vel"]) * dt
			if not bool(pod.get("hold_fire", false)):
				if refresh_det_cache or not pod.has("_tgt_pos_c"):
					pod["_tgt_pos_c"] = _pod_target_pos(pod)
				var tgt_p: Vector2 = pod["_tgt_pos_c"] as Vector2
				var want_ang: float = (tgt_p - Vector2(pod["pos"])).angle()
				pod["facing"] = lerp_angle(float(pod.get("facing", 0.0)), want_ang, clampf(dt * 3.4, 0.0, 1.0))

		# Build 412 / Build 423: Proximity Ambush Trigger on HOLD cold pods (5 Hz spatial-grid lookup).
		if refresh_det_cache and bool(pod.get("hold_fire", false)) and bool(pod.get("proximity_ambush", false)) and g != null:
			var p_side: String = str(pod.get("side", "friendly"))
			var opp_grid: SpatialGrid = g.spatial_grid_hostile if p_side == "friendly" else g.spatial_grid_friendly
			var ppos: Vector2 = Vector2(pod["pos"])
			var best_foe: Dictionary = opp_grid.nearest(ppos, PROXIMITY_AMBUSH_RANGE) if opp_grid != null else {}
			if not best_foe.is_empty():
				pod["hold_fire"] = false
				pod["proximity_ambush"] = false
				pod["target_id"] = str(best_foe["id"])
				pod["target_pos"] = Vector2(best_foe["pos"])
				pod["ignite_at"] = sim_t
				var gkey_p: String = _pod_group_key(pod)
				igniting_trigger_keys[gkey_p] = true
				if not bool(pod.get("prox_logged", false)):
					pod["prox_logged"] = true
					g._log("[color=#ffd24c]PROXIMITY AMBUSH: Cold pods auto-ignite on %s entering %.0f hx![/color]" % [g._shown_name(best_foe), PROXIMITY_AMBUSH_RANGE])

		if not bool(pod.get("hold_fire", false)) and sim_t >= float(pod.get("ignite_at", INF)):
			var gkey: String = _pod_group_key(pod)
			igniting_trigger_keys[gkey] = true

	# 4. Close-range enemy PD/laser interception of un-ignited drifting pods (<= 12 hexes).
	if g != null and not active_pods.is_empty():
		_intercept_accum += dt
		if _intercept_accum >= 0.15:
			_intercept_accum = 0.0
			_step_pod_interceptions(sim_t)

	# 5. Simultaneous wave ignition: group pods sharing (side, ship_id, target_id, missile_type)
	#    igniting within IGNITE_WINDOW_S into 1-2 crisp wave salvos!
	if not igniting_trigger_keys.is_empty():
		var groups: Dictionary = {}
		for p_item in active_pods:
			var pod: Dictionary = p_item
			if bool(pod.get("dead", false)):
				continue
			var pst: String = str(pod.get("state", ""))
			if pst != "ejecting" and pst != "drifting":
				continue
			var gkey: String = _pod_group_key(pod)
			if not igniting_trigger_keys.has(gkey):
				continue
			if float(pod.get("ignite_at", INF)) <= sim_t + IGNITE_WINDOW_S:
				if not groups.has(gkey):
					groups[gkey] = []
				(groups[gkey] as Array).append(pod)
		for gkey in groups.keys():
			_ignite_pod_group(groups[gkey] as Array)

	# 6. Compact dead pods in-place.
	if not active_pods.is_empty():
		var write_p: int = 0
		for i in range(active_pods.size()):
			var pod: Dictionary = active_pods[i]
			if not bool(pod.get("dead", false)):
				active_pods[write_p] = pod
				write_p += 1
		active_pods.resize(write_p)


func _pod_group_key(pod: Dictionary) -> String:
	var bp: Vector2 = Vector2(pod.get("blind_point", Vector2.INF))
	var tid: String = ("blind:%.0f,%.0f" % [bp.x, bp.y]) if bp.is_finite() else str(pod.get("target_id", ""))
	return "%s|%s|%s|%s" % [
		str(pod.get("side", "friendly")),
		str(pod.get("ship_id", "")),
		tid,
		str(pod.get("missile_type", "standard")),
	]


func _step_pod_interceptions(sim_t: float) -> void:
	var r_sq: float = POD_INTERCEPT_RANGE * POD_INTERCEPT_RANGE
	var kills_by_def: Dictionary = {}
	var def_by_id: Dictionary = {}
	var grid_f = g.spatial_grid_friendly
	var grid_h = g.spatial_grid_hostile
	for p_item in active_pods:
		var pod: Dictionary = p_item
		if bool(pod.get("dead", false)):
			continue
		var pst: String = str(pod.get("state", ""))
		if pst != "ejecting" and pst != "drifting":
			continue
		if float(pod.get("eject_age", 0.0)) < 0.0:
			continue
		var pod_side: String = str(pod.get("side", "friendly"))
		var def_side: String = "hostile" if pod_side == "friendly" else "friendly"
		var ppos: Vector2 = Vector2(pod.get("pos", Vector2.ZERO))
		var opp_grid = grid_h if pod_side == "friendly" else grid_f
		var candidates: Array = opp_grid.query_radius(ppos, POD_INTERCEPT_RANGE) if (opp_grid != null and opp_grid.size() > 0) else (g.hostiles if pod_side == "friendly" else g.friendlies)
		for s_item in candidates:
			var defender: Dictionary = s_item
			if not bool(defender.get("alive", false)):
				continue
			var def_id: String = str(defender.get("id", ""))
			if sim_t < float(_pod_intercept_cd.get(def_id, 0.0)):
				continue
			var cur_kills: int = int(kills_by_def.get(def_id, 0))
			if cur_kills >= POD_INTERCEPT_MAX_PER_TICK:
				continue
			var def_pos: Vector2 = Vector2(defender.get("pos", Vector2.ZERO))
			if def_pos.distance_squared_to(ppos) > r_sq:
				continue
			# POD_INTERCEPT_RANGE (12 hx) is strictly inside close detection unless defender sensors are fouled.
			if bool(g._sensors_fouled(defender)) and not is_pod_detected_by_side(pod, def_side):
				continue
			pod["dead"] = true
			kills_by_def[def_id] = cur_kills + 1
			def_by_id[def_id] = defender
			var beam_col: Color = Color(0.45, 0.95, 1.0) if def_side == "friendly" else Color(1.0, 0.42, 0.28)
			pod_launch_streaks.append({
				"from": def_pos,
				"to": ppos,
				"col": beam_col,
				"age": 0.0,
				"life": 0.28,
				"side": def_side,
			})
			if g.has_method("_fx_ring"):
				g._fx_ring({}, ppos, Vector2.ZERO, Color(1.0, 0.72, 0.3), 6, 2.0, 12.0, 0.35, 3.0, 0.0, 1.6)
			if g.has_method("_fx_burst"):
				g._fx_burst({}, ppos, Vector2.ZERO, 6, 30.0, 110.0, [Color.WHITE, beam_col, Color(1.0, 0.72, 0.25)], 0.35, 1.4)
			break
	for def_id_k in kills_by_def.keys():
		var killed_here: int = int(kills_by_def[def_id_k])
		var defender: Dictionary = def_by_id[def_id_k] as Dictionary
		var def_side: String = str(defender.get("side", "friendly"))
		var def_pos: Vector2 = Vector2(defender.get("pos", Vector2.ZERO))
		_pod_intercept_cd[def_id_k] = sim_t + POD_INTERCEPT_INTERVAL
		if g.tactical_audio != null and (def_side == "friendly" or bool(g._detected_ship(defender))):
			g.tactical_audio.play("pd_chatter", def_pos, 0.85)
		if def_side == "friendly" or bool(g._detected_ship(defender)):
			g._log("[color=#ffd27a]%s close-in PD/lasers destroy %d drifting enemy missile pod%s before ignition![/color]" % [
				str(g._shown_name(defender)), killed_here, "" if killed_here == 1 else "s"])


func _ignite_pod_group(group: Array) -> void:
	if group.is_empty():
		return
	var first_pod: Dictionary = group[0]
	var side_str: String = str(first_pod.get("side", "friendly"))
	var ship_id: String = str(first_pod.get("ship_id", ""))
	var mtype: String = str(first_pod.get("missile_type", "standard"))
	var link_id: int = int(first_pod.get("link_id", 0))
	var shooter: Dictionary = _resolve_ship(ship_id)
	var target: Dictionary = _resolve_pod_target(first_pod, shooter)
	# Allow orphaned friendly cold pods to fire via fleet command even if the mother ship was destroyed!
	if (shooter.is_empty() or not bool(shooter.get("alive", false))) and g != null and side_str == "friendly":
		if target.is_empty():
			for eh in g.hostiles:
				if bool((eh as Dictionary).get("alive", false)):
					target = eh
					break
		if shooter.is_empty():
			shooter = {
				"id": ship_id if ship_id != "" else "pod_field",
				"name": str(first_pod.get("ship_name", "Pod Field")),
				"side": side_str,
				"pos": Vector2(first_pod.get("pos", Vector2.ZERO)),
				"vel": Vector2(first_pod.get("vel", Vector2.ZERO)),
				"missile_size": int(first_pod.get("missile_size", 7)),
				"intel": 0,
				"alive": false,
			}

	var centroid: Vector2 = Vector2.ZERO
	var total_missiles: int = 0
	for p_item in group:
		var pod: Dictionary = p_item
		centroid += Vector2(pod["pos"])
		total_missiles += int(pod.get("missiles", DEFAULT_MISSILES_PER_POD))
	centroid /= float(group.size())

	var tgt_pos: Vector2 = Vector2(target.get("pos", centroid + Vector2.RIGHT * 20.0)) if not target.is_empty() else _pod_target_pos(first_pod)
	var launch_dir: Vector2 = (tgt_pos - centroid).normalized() if centroid.distance_squared_to(tgt_pos) > 0.001 else Vector2.RIGHT
	var perp: Vector2 = Vector2(-launch_dir.y, launch_dir.x)

	# Build 319: True 2D spatial clustering (connected components + recursive dominant-axis
	# bisection) so pods drifted far ahead of the fleet ALWAYS spawn their own wave salvos
	# right at the forward pods instead of averaging down-range with rear pods near the ship.
	var raw_clusters: Array = _cluster_pods_2d(group, POD_CLUSTER_RADIUS, POD_CLUSTER_MAX_SPAN, MAX_WAVE_SALVO_MISSILES, launch_dir)
	var clusters: Array = []
	for rc_v in raw_clusters:
		var c_pods: Array = rc_v as Array
		if c_pods.is_empty():
			continue
		var c_origins: Array = []
		var c_sum: Vector2 = Vector2.ZERO
		var c_vel_sum: Vector2 = Vector2.ZERO
		var c_msl: int = 0
		for cp_v in c_pods:
			var cp: Dictionary = cp_v as Dictionary
			var cpos: Vector2 = Vector2(cp["pos"])
			c_origins.append(cpos)
			c_sum += cpos
			c_vel_sum += Vector2(cp.get("base_vel", Vector2.ZERO))
			c_msl += int(cp.get("missiles", DEFAULT_MISSILES_PER_POD))
		var inv_n: float = 1.0 / float(c_pods.size())
		clusters.append({
			"pods": c_pods,
			"origins": c_origins,
			"centroid": c_sum * inv_n,
			"vel": c_vel_sum * inv_n,
			"missiles": c_msl,
		})

	if g != null and not shooter.is_empty() and not target.is_empty() and g.has_method("_spawn_pod_wave_salvo"):
		for cl_v in clusters:
			var cl: Dictionary = cl_v
			g._spawn_pod_wave_salvo(shooter, target, int(cl["missiles"]), mtype, Vector2(cl["centroid"]), link_id, cl["origins"] as Array, Vector2(cl["vel"]))

	var streak_col: Color = Color(1.0, 0.94, 0.62) if side_str == "friendly" else Color(1.0, 0.56, 0.24)
	var flash_step: int = maxi(1, int(ceil(float(group.size()) / 18.0)))
	var pod_idx: int = 0
	for cl_v in clusters:
		var cl: Dictionary = cl_v
		var cl_center: Vector2 = Vector2(cl["centroid"])
		var cl_dir: Vector2 = (tgt_pos - cl_center).normalized() if cl_center.distance_squared_to(tgt_pos) > 0.001 else launch_dir
		for p_v in (cl["pods"] as Array):
			var pod: Dictionary = p_v
			var ppos: Vector2 = Vector2(pod["pos"])
			var streak_tip: Vector2 = ppos.lerp(cl_center, 0.25) + cl_dir * 4.2
			pod["state"] = "spent"
			pod["spent_age"] = 0.0
			pod["vel"] = Vector2(pod.get("base_vel", Vector2.ZERO)) - cl_dir * 0.45 + Vector2(pod.get("fan_vel", Vector2.ZERO)) * 0.3
			pod_launch_streaks.append({
				"from": ppos,
				"to": streak_tip,
				"col": streak_col,
				"age": 0.0,
				"life": STREAK_LIFE_S,
				"side": side_str,
			})
			if g != null and g.vector_vfx != null and (pod_idx % flash_step == 0):
				g.vector_vfx.spawn_pod_ignite_flash(ppos, streak_col)
			pod_idx += 1

	if g != null and g.tactical_audio != null:
		g.tactical_audio.play("pod_ignite", centroid, clampf(0.85 + float(group.size()) * 0.035, 0.85, 1.4))
	if g != null and side_str != "hostile" and not shooter.is_empty() and g.has_method("_chatter_emit"):
		var t_label: String = str(g._shown_name(target)) if not target.is_empty() else "target"
		g._chatter_emit("pods_ignited", shooter, {"count": total_missiles, "target_name": t_label})


# Build 319: Partition pods into tight 2D spatial clusters via connected components (within `radius`),
# then recursively bisect any elongated or oversized cluster along its dominant 2D spread axis.
func _cluster_pods_2d(pods: Array, radius: float, max_span: float, max_missiles: int, launch_dir: Vector2) -> Array:
	if pods.size() <= 1:
		return [pods.duplicate()] if pods.size() == 1 else []
	var fwd: Vector2 = launch_dir.normalized() if launch_dir.length_squared() > 0.0001 else Vector2.RIGHT
	var perp: Vector2 = Vector2(-fwd.y, fwd.x)
	var r_sq: float = radius * radius
	var n: int = pods.size()
	var visited: Array[bool] = []
	visited.resize(n)
	visited.fill(false)
	var pending: Array = []
	for i in range(n):
		if visited[i]:
			continue
		visited[i] = true
		var comp: Array = []
		var q: Array[int] = [i]
		var head: int = 0
		while head < q.size():
			var idx: int = q[head]
			head += 1
			var p_a: Dictionary = pods[idx] as Dictionary
			comp.append(p_a)
			var pos_a: Vector2 = Vector2(p_a["pos"])
			for j in range(n):
				if visited[j]:
					continue
				var p_b: Dictionary = pods[j] as Dictionary
				if pos_a.distance_squared_to(Vector2(p_b["pos"])) <= r_sq:
					visited[j] = true
					q.append(j)
		pending.append(comp)

	var out: Array = []
	while not pending.is_empty():
		var cl: Array = pending.pop_back() as Array
		if cl.size() <= 1:
			if not cl.is_empty():
				out.append(cl)
			continue
		var min_f: float = INF
		var max_f: float = -INF
		var min_p: float = INF
		var max_p: float = -INF
		var cl_msl: int = 0
		for pv in cl:
			var pd: Dictionary = pv as Dictionary
			var ppos: Vector2 = Vector2(pd["pos"])
			var pf: float = ppos.dot(fwd)
			var pp: float = ppos.dot(perp)
			if pf < min_f:
				min_f = pf
			if pf > max_f:
				max_f = pf
			if pp < min_p:
				min_p = pp
			if pp > max_p:
				max_p = pp
			cl_msl += int(pd.get("missiles", DEFAULT_MISSILES_PER_POD))
		var span_f: float = max_f - min_f
		var span_p: float = max_p - min_p
		var need_split: bool = (max_span > 0.0 and (span_f > max_span or span_p > max_span)) or (max_missiles > 0 and cl_msl > max_missiles)
		if not need_split:
			out.append(cl)
			continue
		var axis: Vector2 = fwd if span_f >= span_p else perp
		cl.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return Vector2(a["pos"]).dot(axis) < Vector2(b["pos"]).dot(axis)
		)
		var split_at: int = int(cl.size() / 2)
		var best_gap: float = 0.0
		var best_idx: int = -1
		for k in range(1, cl.size()):
			var gap: float = Vector2((cl[k] as Dictionary)["pos"]).dot(axis) - Vector2((cl[k - 1] as Dictionary)["pos"]).dot(axis)
			if gap > best_gap:
				best_gap = gap
				best_idx = k
		if best_idx > 0 and best_idx < cl.size() and best_gap >= 2.0:
			split_at = best_idx
		var left_part: Array = cl.slice(0, split_at)
		var right_part: Array = cl.slice(split_at)
		if left_part.is_empty() or right_part.is_empty():
			out.append(cl)
		else:
			pending.append(right_part)
			pending.append(left_part)
	return out


# ---------- 100% GPU-Batched Rendering (RenderingServer + draw_multiline_colors) ----------

func draw_pods(canvas: CanvasItem) -> void:
	if g == null or canvas == null:
		return
	var px: float = float(g.last_px)
	if px <= 0.01:
		return
	if active_pods.is_empty() and pod_launch_streaks.is_empty():
		return
	var mid_world: Vector2 = Vector2(g.last_mid_world)
	var mid_screen: Vector2 = Vector2(g.last_mid_screen)
	var view: Rect2 = Rect2(Vector2.ZERO, Vector2(g.size)).grow(80.0)
	var sim_now: float = float(g.game_time)
	var vis_t: float = float(g.vector_vfx.visual_time) if g.vector_vfx != null else sim_now

	_tri_pts.clear()
	_tri_cols.clear()
	_tri_idx.clear()
	_line_pts.clear()
	_line_cols.clear()

	var use_pod_sprites: bool = GameSettingsType.uses_sprite_assets()
	var pod_r: float = clampf(px * 0.26, 3.0, 8.0)
	var v_base: int = 0

	var interp_a: float = float(g._sim_interp_alpha) if str(g.state) == "exec" else 1.0
	for p_item in active_pods:
		var pod: Dictionary = p_item
		if bool(pod.get("dead", false)):
			continue
		var pst: String = str(pod.get("state", "drifting"))
		if pst == "ejecting" and float(pod.get("eject_age", 0.0)) < 0.0:
			continue
		var p_cur_w: Vector2 = Vector2(pod["pos"])
		var p_draw_w: Vector2 = (pod["_prev_pos"] as Vector2).lerp(p_cur_w, interp_a) if (interp_a < 0.999 and pod.has("_prev_pos")) else p_cur_w
		var sp: Vector2 = mid_screen + (p_draw_w - mid_world) * px
		if not view.has_point(sp):
			continue
		var is_hostile_p: bool = str(pod.get("side", "friendly")) == "hostile"
		if is_hostile_p:
			var det_f: bool = bool(pod["_det_friendly"]) if pod.has("_det_friendly") else is_pod_detected_by_side(pod, "friendly")
			if not det_f:
				continue
		var facing: float = float(pod.get("facing", 0.0))
		var fill_col: Color
		var edge_col: Color
		var draw_nose: bool = true
		if pst == "spent":
			var fade: float = clampf(1.0 - float(pod.get("spent_age", 0.0)) / SPENT_FADE_S, 0.0, 1.0)
			fill_col = Color(0.32, 0.36, 0.42, 0.42 * fade)
			edge_col = Color(0.50, 0.55, 0.62, 0.55 * fade)
			draw_nose = false
		elif pst == "ejecting":
			fill_col = Color(1.0, 0.55, 0.25, 0.85) if is_hostile_p else Color(0.35, 0.92, 1.0, 0.88)
			edge_col = Color(1.0, 0.85, 0.55, 0.98) if is_hostile_p else Color(0.85, 0.98, 1.0, 0.98)
		else:
			var is_hold_p: bool = bool(pod.get("hold_fire", false))
			if is_hold_p:
				var is_prox_p: bool = bool(pod.get("proximity_ambush", false))
				var slow_p: float = 0.55 + 0.25 * sin(vis_t * 2.2 + float(int(pod.get("id", 0))) * 0.7)
				if is_prox_p and not is_hostile_p:
					fill_col = Color(0.85, 0.62, 0.16, 0.52 + 0.18 * slow_p)
					edge_col = Color(1.0, 0.86, 0.38, 0.92)
					if px >= 2.0:
						canvas.draw_arc(sp, PROXIMITY_AMBUSH_RANGE * px, 0.0, TAU, 36, Color(1.0, 0.82, 0.32, 0.11), 1.0, true)
				else:
					fill_col = Color(0.10, 0.45, 0.62, 0.45 + 0.15 * slow_p) if not is_hostile_p else Color(0.65, 0.24, 0.18, 0.50)
					edge_col = Color(0.45, 0.88, 1.0, 0.86) if not is_hostile_p else Color(1.0, 0.52, 0.30, 0.85)
				draw_nose = false
			else:
				var pulse: float = 0.55 + 0.45 * sin(vis_t * 6.5 + float(int(pod.get("id", 0))) * 0.9)
				var time_left: float = maxf(0.0, float(pod.get("ignite_at", sim_now)) - sim_now)
				var hot: float = clampf(1.0 - time_left / 2.0, 0.0, 1.0)
				if is_hostile_p:
					fill_col = Color(0.95, 0.35, 0.22, 0.65 + 0.25 * pulse).lerp(Color(1.0, 0.88, 0.45, 0.95), hot)
					edge_col = Color(1.0, 0.62, 0.32, 0.95)
				else:
					fill_col = Color(0.18, 0.72, 0.88, 0.62 + 0.26 * pulse).lerp(Color(1.0, 0.92, 0.48, 0.96), hot)
					edge_col = Color(0.65, 0.96, 1.0, 0.92).lerp(Color(1.0, 0.95, 0.65, 1.0), hot)

		if use_pod_sprites and g.titanic_vfx_layer != null and bool(g.titanic_vfx_layer.visible) and bool(g.titanic_vfx_layer.has_ordnance_atlas()):
			var pw_p: float = maxf(9.0, pod_r * 2.85)
			var ph_p: float = maxf(4.0, pw_p / OrdnanceSpriteLibraryType.kind_aspect(OrdnanceSpriteLibraryType.KIND_POD))
			g.titanic_vfx_layer.add_ordnance(sp, facing, pw_p, ph_p, fill_col, OrdnanceSpriteLibraryType.KIND_POD, false, vis_t, 1.0)
			if draw_nose:
				var nose_d: Vector2 = Vector2.from_angle(facing)
				_line_pts.append(sp + nose_d * (pw_p * 0.52))
				_line_pts.append(sp + nose_d * (pw_p * 0.52 + pod_r * 0.72))
				_line_cols.append(Color(1.0, 0.94, 0.55, 0.95))
			continue
		if use_pod_sprites and OrdnanceSpriteLibraryType.draw_pod(canvas, sp, facing, pod_r, fill_col, edge_col, draw_nose):
			continue
		# Hexagonal capsule elongated slightly along facing axis (zero per-pod alloc/trig).
		var c_ang: float = cos(facing)
		var s_ang: float = sin(facing)
		var rx: float = pod_r * 1.25
		var ry: float = pod_r * 0.82
		for k in range(6):
			var lx: float = float(_HEX_COS[k]) * rx
			var ly: float = float(_HEX_SIN[k]) * ry
			var pt_k := Vector2(sp.x + lx * c_ang - ly * s_ang, sp.y + lx * s_ang + ly * c_ang)
			_hex_pts[k] = pt_k
			_tri_pts.append(pt_k)
			_tri_cols.append(fill_col)
		# Fan triangulation of convex hexagon (4 triangles).
		_tri_idx.append(v_base)
		_tri_idx.append(v_base + 1)
		_tri_idx.append(v_base + 2)
		_tri_idx.append(v_base)
		_tri_idx.append(v_base + 2)
		_tri_idx.append(v_base + 3)
		_tri_idx.append(v_base)
		_tri_idx.append(v_base + 3)
		_tri_idx.append(v_base + 4)
		_tri_idx.append(v_base)
		_tri_idx.append(v_base + 4)
		_tri_idx.append(v_base + 5)
		v_base += 6

		for k in range(6):
			_line_pts.append(_hex_pts[k])
			_line_pts.append(_hex_pts[(k + 1) % 6])
			_line_cols.append(edge_col)

		if draw_nose:
			var nose_dir: Vector2 = Vector2(c_ang, s_ang)
			var nose_col: Color = Color(1.0, 0.94, 0.55, 0.95)
			_line_pts.append(_hex_pts[0])
			_line_pts.append(_hex_pts[0] + nose_dir * (pod_r * 0.72))
			_line_cols.append(nose_col)

	# Bright converging ignition launch streaks & close-in interception laser flashes.
	for st_item in pod_launch_streaks:
		var st: Dictionary = st_item
		var p0: Vector2 = mid_screen + (Vector2(st["from"]) - mid_world) * px
		var p1: Vector2 = mid_screen + (Vector2(st["to"]) - mid_world) * px
		if not view.intersects(Rect2(p0, Vector2.ZERO).expand(p1)):
			continue
		var alpha: float = clampf(1.0 - float(st["age"]) / maxf(0.01, float(st["life"])), 0.0, 1.0)
		var col: Color = st["col"]
		_line_pts.append(p0)
		_line_pts.append(p1)
		_line_cols.append(Color(col.r, col.g, col.b, alpha))

	if not _tri_idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _tri_idx, _tri_pts, _tri_cols)
	if not _line_pts.is_empty():
		canvas.draw_multiline_colors(_line_pts, _line_cols, 1.8)

	# Build 125 / Build 319: One compact cluster badge per spatially distinct friendly cold-staged pod cloud.
	var hold_by_ship: Dictionary = {}
	for p_item in active_pods:
		var pod: Dictionary = p_item
		if bool(pod.get("dead", false)) or str(pod.get("side", "friendly")) != "friendly":
			continue
		if not bool(pod.get("hold_fire", false)):
			continue
		var pst: String = str(pod.get("state", ""))
		if pst != "ejecting" and pst != "drifting":
			continue
		if pst == "ejecting" and float(pod.get("eject_age", 0.0)) < 0.0:
			continue
		var sid_c: String = str(pod.get("ship_id", ""))
		if not hold_by_ship.has(sid_c):
			hold_by_ship[sid_c] = []
		(hold_by_ship[sid_c] as Array).append(pod)
	if not hold_by_ship.is_empty():
		var font := ThemeDB.fallback_font
		for ship_pods_v in hold_by_ship.values():
			var badge_clusters: Array = _cluster_pods_2d(ship_pods_v as Array, POD_BADGE_CLUSTER_RADIUS, 26.0, 0, Vector2.RIGHT)
			for bc_v in badge_clusters:
				var bc: Array = bc_v as Array
				var cnt: int = bc.size()
				if cnt <= 0:
					continue
				var sum_p: Vector2 = Vector2.ZERO
				var msl_tot: int = 0
				var all_stat: bool = true
				for bp_v in bc:
					var bp: Dictionary = bp_v as Dictionary
					sum_p += Vector2(bp["pos"])
					msl_tot += int(bp.get("missiles", DEFAULT_MISSILES_PER_POD))
					if Vector2(bp.get("base_vel", Vector2.ZERO)).length() >= MINEFIELD_STOP_SPEED:
						all_stat = false
				var wp_c: Vector2 = sum_p / float(cnt)
				var sp_c: Vector2 = mid_screen + (wp_c - mid_world) * px
				if not view.has_point(sp_c):
					continue
				var mode_lbl: String = "MINEFIELD" if all_stat else "HOLD"
				var txt: String = "%d POD%s · %s (%d)" % [cnt, "" if cnt == 1 else "S", mode_lbl, msl_tot]
				var tsz: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
				var box := Rect2(sp_c + Vector2(-tsz.x * 0.5 - 5.0, -24.0), Vector2(tsz.x + 10.0, 16.0))
				canvas.draw_rect(box, Color(0.03, 0.08, 0.13, 0.82), true)
				canvas.draw_rect(box, Color(0.42, 0.88, 1.0, 0.72), false, 1.0)
				canvas.draw_string(font, box.position + Vector2(5.0, 12.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.65, 0.95, 1.0, 0.95))


# ---------- Timeline Markers (Gold Hexagonal Markers for TimelineStrip) ----------

func timeline_markers(selected_ship_id: String = "", launch_group_ids: Array = []) -> Array:
	var out: Array = []
	var gold_roll: Color = Color(1.0, 0.82, 0.28)
	var gold_ignite: Color = Color(1.0, 0.92, 0.45)
	var cycle_len: float = float(g.CYCLE_SECONDS) if g != null else 10.0
	var sim_now: float = float(g.game_time) if g != null else 0.0

	for item in queued_pod_rolls:
		var ord: Dictionary = item
		if bool(ord.get("fired", false)):
			continue
		var sid: String = str(ord.get("ship_id", ""))
		var mine: bool = selected_ship_id == "" or sid == selected_ship_id or launch_group_ids.has(sid)
		var rt: float = float(ord.get("roll_delay", 0.0))
		var cnt: int = int(ord.get("count", 0))
		if rt <= cycle_len + 0.001:
			var is_hold_ord: bool = bool(ord.get("hold_fire", false))
			out.append({
				"time": rt,
				"t": rt,
				"kind": "pod_roll",
				"label": "P%d HOLD" % cnt if is_hold_ord else "P%d" % cnt,
				"ship_id": sid,
				"ship_color": Color(0.45, 0.90, 1.0) if is_hold_ord else gold_roll,
				"mine": mine,
			})
		if not bool(ord.get("hold_fire", false)):
			var ig_t: float = rt + float(ord.get("ignite_delay", 0.0))
			if ig_t <= cycle_len + 0.001:
				out.append({
					"time": ig_t,
					"t": ig_t,
					"kind": "pod_ignite",
					"label": "IGN %d" % (cnt * int(ord.get("missiles_per_pod", DEFAULT_MISSILES_PER_POD))),
					"ship_id": sid,
					"ship_color": gold_ignite,
					"mine": mine,
				})

	# Queued command-datalink ignitions of cold-staged pods.
	for ig_item in queued_pod_ignitions:
		var ig_ord: Dictionary = ig_item
		if bool(ig_ord.get("fired", false)) or str(ig_ord.get("side", "friendly")) != "friendly":
			continue
		var ig_rt: float = float(ig_ord.get("ignite_delay", 0.0))
		if ig_rt <= cycle_len + 0.001:
			out.append({
				"time": ig_rt,
				"t": ig_rt,
				"kind": "pod_ignite",
				"label": "IGN %d" % int(ig_ord.get("missiles", 0)),
				"ship_id": selected_ship_id,
				"ship_color": gold_ignite,
				"mine": true,
			})

	# Also show upcoming ignitions of already-drifting timed friendly pods within the upcoming cycle!
	var ignite_buckets: Dictionary = {}
	for p_item in active_pods:
		var pod: Dictionary = p_item
		if bool(pod.get("dead", false)) or str(pod.get("side", "friendly")) != "friendly":
			continue
		if bool(pod.get("hold_fire", false)):
			continue
		var pst: String = str(pod.get("state", ""))
		if pst != "ejecting" and pst != "drifting":
			continue
		var rel_t: float = float(pod.get("ignite_at", 0.0)) - sim_now
		if rel_t >= 0.0 and rel_t <= cycle_len + 0.001:
			var bkey: String = "%s|%.1f" % [str(pod.get("ship_id", "")), snappedf(rel_t, 0.2)]
			if not ignite_buckets.has(bkey):
				ignite_buckets[bkey] = {"t": rel_t, "ship_id": str(pod.get("ship_id", "")), "msl": 0}
			ignite_buckets[bkey]["msl"] = int(ignite_buckets[bkey]["msl"]) + int(pod.get("missiles", DEFAULT_MISSILES_PER_POD))
	for b_item in ignite_buckets.values():
		var b: Dictionary = b_item
		var sid_b: String = str(b["ship_id"])
		var mine_b: bool = selected_ship_id == "" or sid_b == selected_ship_id or launch_group_ids.has(sid_b)
		out.append({
			"time": float(b["t"]),
			"t": float(b["t"]),
			"kind": "pod_ignite",
			"label": "IGN %d" % int(b["msl"]),
			"ship_id": sid_b,
			"ship_color": gold_ignite,
			"mine": mine_b,
		})
	return out


# ---------- AI & Standing Orders Pod Automation ----------

func ai_plan_hostile_pods() -> void:
	if g == null:
		return
	for s_item in g.hostiles:
		var s: Dictionary = s_item
		if not bool(s.get("alive", false)) or not bool(s.get("pod_layer", false)):
			continue
		if bool(s.get("withdrawing", false)) or bool(s.get("ai_withdraw", false)):
			continue
		var rate: int = effective_roll_rate(s)
		if rate <= 0:
			continue
		var target: Dictionary = g._target_of(s)
		if target.is_empty() or not bool(target.get("alive", false)):
			continue
		if not bool(g.contact_manager.can_target("hostile", str(target["id"]))):
			continue
		var dist: float = Vector2(s["pos"]).distance_to(Vector2(target["pos"]))
		if dist > AI_POD_MAX_RANGE:
			continue
		var mt: String = _pick_ai_pod_missile_type(s, dist)
		var avail: int = available_pods_to_queue(s, mt)
		if avail <= 0:
			continue
		var wave_n: int = mini(avail, rate)
		# Build 411 (Packet 12): Occasionally stage 1 cold-pod flank wave (delayed ignition) for staggered TOT pressure.
		var ig_delay: float = 2.0 if dist <= 55.0 else 8.0
		if not bool(s.get("ai_cold_pod_staged", false)) and dist >= 48.0 and dist <= 135.0 and g.damage_rng.randf() < 0.35:
			s["ai_cold_pod_staged"] = true
			ig_delay = 18.0
		queue_pod_roll(s, target, wave_n, mt, 0.5, ig_delay, 0)


func ai_roll_standing_pods(ship: Dictionary, target: Dictionary) -> bool:
	if g == null or ship.is_empty() or target.is_empty():
		return false
	if not bool(ship.get("pod_layer", false)) or has_queued_roll(str(ship.get("id", ""))):
		return false
	var dist: float = Vector2(ship["pos"]).distance_to(Vector2(target["pos"]))
	if dist > AI_POD_MAX_RANGE:
		return false
	var mt: String = _pick_ai_pod_missile_type(ship, dist)
	var avail: int = available_pods_to_queue(ship, mt)
	if avail <= 0:
		return false
	var ig_delay: float = 2.0 if dist <= 55.0 else 6.0
	var rolled: int = roll_pods_now(ship, target, avail, mt, ig_delay, 0)
	return rolled > 0


func _pick_ai_pod_missile_type(ship: Dictionary, dist: float) -> String:
	var std_end: float = MissileControllerType.powered_endurance_for_size(int(ship.get("missile_size", 7)))
	var std_rng: float = MissileControllerType.powered_range(std_end, float(g.MISSILE_SPEED) if g != null else 6.0)
	if dist > std_rng * 0.92 and available_pods_to_queue(ship, "extended") > 0:
		return "extended"
	if available_pods_to_queue(ship, "standard") > 0:
		return "standard"
	for cand in ["extended", "stealth", "ew"]:
		if available_pods_to_queue(ship, cand) > 0:
			return cand
	return "standard"


func to_dict() -> Dictionary:
	return {
		"active_pods": active_pods,
		"queued_pod_rolls": queued_pod_rolls,
		"queued_pod_ignitions": queued_pod_ignitions,
		"next_pod_id": _next_pod_id,
		"next_roll_id": _next_roll_id,
		"next_ignite_id": _next_ignite_id,
		"cycle_rolled_by_ship": _cycle_rolled_by_ship,
		"pod_intercept_cd": _pod_intercept_cd,
	}


func from_dict(d: Dictionary) -> void:
	active_pods = d.get("active_pods", []) as Array if d.get("active_pods", []) is Array else []
	queued_pod_rolls = d.get("queued_pod_rolls", []) as Array if d.get("queued_pod_rolls", []) is Array else []
	queued_pod_ignitions = d.get("queued_pod_ignitions", []) as Array if d.get("queued_pod_ignitions", []) is Array else []
	_next_pod_id = maxi(1, int(d.get("next_pod_id", 1)))
	_next_roll_id = maxi(1, int(d.get("next_roll_id", 1)))
	_next_ignite_id = maxi(1, int(d.get("next_ignite_id", 1)))
	_cycle_rolled_by_ship = d.get("cycle_rolled_by_ship", {}) as Dictionary if d.get("cycle_rolled_by_ship", {}) is Dictionary else {}
	_pod_intercept_cd = d.get("pod_intercept_cd", {}) as Dictionary if d.get("pod_intercept_cd", {}) is Dictionary else {}
	pod_launch_streaks = []
	_det_cache_accum = 0.0
	_intercept_accum = 0.0
