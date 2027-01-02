extends RefCounted
# Countermissile & auto-CM defense subsystem (extracted from playtest.gd).

const DamageResolverType = preload("res://scripts/damage_resolver.gd")
const DefenseResolverType = preload("res://scripts/combat/defense_resolver.gd")
const OfficerTraitsType = preload("res://scripts/combat/officer_traits.gd")
const CmPlannerType = preload("res://scripts/combat/cm_planner.gd")
const StealthType = preload("res://scripts/combat/stealth.gd")
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const ParallelSimKernelsType = preload("res://scripts/combat/parallel_sim_kernels.gd")

const CM_POSTURES := DefenseResolverType.CM_POSTURES
const AUTO_CM_RANGE := DefenseResolverType.AUTO_CM_RANGE

var g: Control
var _parallel_kernels: ParallelSimKernelsType = ParallelSimKernelsType.new()
var _cm_popup: PopupPanel
var _cm_inline_box: VBoxContainer = null
var _cm_hdr_lbl: Label = null
var _cm_small_spin: SpinBox = null
var _cm_med_spin: SpinBox = null
var _cm_large_spin: SpinBox = null
var _cm_res_spin: SpinBox = null
var _cm_res_preview: Label = null
var _cm_cover_chk: CheckBox = null


func _init(host: Control) -> void:
	g = host


# ---------- countermissiles ----------

func _find_salvo(id: int) -> Dictionary:
	if id < 0:
		return {}
	var salvo_index: Dictionary = g.salvo_index
	if salvo_index.has(id):
		var cached: Dictionary = salvo_index[id]
		if cached.is_empty() or bool(cached.get("dead", false)):
			return {}
		return cached
	var missiles: Array = g.missiles
	for m in missiles:
		if int(m["id"]) == id and not bool(m["dead"]):
			salvo_index[id] = m
			return m
	return {}


# Why a ship can't launch countermissiles at a salvo right now, or "" if it can.
func _cm_blocker(ship: Dictionary, salvo: Dictionary) -> String:
	if not bool(ship["alive"]):
		return "destroyed"
	var now: float = float(g.game_time)
	if float(ship.get("cm_ready_at", 0.0)) > now:
		return "launchers cycling, %.1f s" % (float(ship["cm_ready_at"]) - now)
	if bool(g._caught_by_surprise(ship, salvo)):
		return "caught at ease by surprise"
	if DamageResolverType.is_wedge_hit(ship, Vector2(salvo["pos"])):
		return "salvo is on its wedge side"
	if int(ship["cm_magazine"]) < int(g._cm_cost(int(g.cm_spin.value))):
		return "only %d CMs left" % int(ship["cm_magazine"])
	return ""


# ---------- automatic countermissiles ----------

# Each cycle step (Build 70): every friendly ship on an automatic posture whose launchers are ready
# picks the most threatening salvo it may engage (combat/cm_planner.gd) and sizes its array to it.
# A salvo may be engaged by several ships, and by the same ship again later if missiles still leak.
func _auto_cm_respond() -> void:
	var now: float = float(g.game_time)
	var friendlies: Array = g._friendly_ships()
	for ship in friendlies:
		var posture := str(ship.get("cm_posture", "manual"))
		if posture == "manual" or not bool(ship["alive"]):
			continue
		if not StealthType.defenses_on(ship, now):
			continue   # Build 89: dark or still waking, its countermissiles are off
		if float(ship.get("cm_ready_at", 0.0)) > now:
			continue
		var cover_on: bool = bool(ship.get("cm_cover", false))
		if posture == "custom":
			var tbl_c: Dictionary = CmPlannerType.sanitize_custom_table(ship.get("cm_table", {}))
			cover_on = bool(tbl_c["cover_escorts"])
		var options := _cm_options(ship, cover_on, "")
		if options.is_empty():
			continue
		var cands: Array = []
		for opt in options:
			cands.append({"leakers": opt["leakers"], "eta": opt["eta"], "self": opt["self"], "target_id": str(opt.get("target_id", ""))})
		var pick := CmPlannerType.pick(cands)
		if pick < 0:
			continue
		var o: Dictionary = options[pick]
		var m: Dictionary = o["salvo"]
		var sid := str(ship["id"])
		if _manual_cm_queued(ship, int(m["id"])):
			continue
		var trail_cap: int = CmPlannerType.trailing_salvo_cap(cands, pick)
		if trail_cap <= 0:
			if not bool(m.get("auto_cm_hold_trail_%s" % sid, false)):
				m["auto_cm_hold_trail_%s" % sid] = true
				g._log("%s holds countermissiles on small lead salvo #%d to save capacity for a larger trailing wave." % [str(ship["name"]), int(m["id"])])
			continue
		if not bool(m.get("auto_cm_checked_%s" % sid, false)):
			m["auto_cm_checked_%s" % sid] = true
			var slip: String = str(g._crew_fumble(ship, "ATO", "the countermissile launch against salvo #%d" % int(m["id"])))
			if slip == "fail":
				m["auto_cm_skip_%s" % sid] = true
				continue
			if slip.begins_with("delay:"):
				ship["cm_ready_at"] = maxf(float(ship.get("cm_ready_at", 0.0)), now + float(slip.trim_prefix("delay:")))
				continue
		var share := _cm_share_for(ship, m, posture, float(o["leakers"]), trail_cap)
		if share <= 0:
			if not bool(m.get("auto_cm_short_%s" % sid, false)):
				m["auto_cm_short_%s" % sid] = true
				g._log("%s holds its last %d countermissiles in reserve against salvo #%d." % [str(g._shown_name(ship)), int(ship["cm_magazine"]), int(m["id"])])
			continue
		var cm_mode := "screen CM" if bool(o.get("screen", false)) else "auto CM"
		var trail_note: String = " (holding reserve for trailing wave)" if trail_cap < 100 else ""
		g._log("%s (%s, %s): engages salvo #%d at %s, about %.0f of %d missiles expected to leak past ECM and PD, %d hexes and %.0f s out%s." % [
			ship["name"], cm_mode, posture, int(m["id"]), (m["target"] as Dictionary).get("name", "?"), float(o["leakers"]), int(m["n"]),
			int(round(Vector2(m["pos"]).distance_to(Vector2(ship["pos"])))), float(o["eta"]), trail_note])
		_launch_cm(ship, m, share)


# Build 105: precompute per-tick threat flags & in-flight CM expected kills in O(M + C) once per tick,
# eliminating O(S^2 * M^2) redundant scans during 12v12 brawls with 100+ salvos in flight.
func _refresh_tick_defense_caches() -> void:
	var tick_cm_kills: Dictionary = g.tick_cm_kills_by_salvo
	var tick_ql: Dictionary = g.tick_queued_leakers
	var tick_auto_cm: Dictionary = g.tick_threat_auto_cm
	var tick_scr_pd: Dictionary = g.tick_threat_screen_pd
	var by_target: Dictionary = g.tick_salvos_by_target
	var enemy_for_f: Array = g.tick_enemy_salvos_for_friendly
	var enemy_for_h: Array = g.tick_enemy_salvos_for_hostile
	tick_cm_kills.clear()
	tick_ql.clear()
	tick_auto_cm.clear()
	tick_scr_pd.clear()
	by_target.clear()
	enemy_for_f.clear()
	enemy_for_h.clear()
	var cms_arr: Array = g.cms
	for cm in cms_arr:
		if bool(cm["alive"]):
			var csid := int(cm["salvo_id"])
			tick_cm_kills[csid] = float(tick_cm_kills.get(csid, 0.0)) + float(cm.get("expected", 0.0))
	var auto_r_sq := AUTO_CM_RANGE * AUTO_CM_RANGE
	var scr_r: float = float(g.SCREEN_SELF_THREAT_RANGE)
	var scr_r_sq := scr_r * scr_r
	var missiles: Array = g.missiles
	for m in missiles:
		if m["dead"] or bool(m.get("lost", false)) or bool(m.get("probe", false)):
			continue
		var target: Dictionary = m["target"]
		if bool(g._is_blind_point(target)) or not bool(target.get("alive", false)):
			continue
		var target_hostile: bool = bool(g._is_hostile(target))
		var salvo_hostile: bool = bool(g._is_hostile_salvo(m))
		if salvo_hostile == target_hostile:
			continue
		if not target_hostile and not m.has("detected_at"):
			continue
		if salvo_hostile:
			enemy_for_f.append(m)
		else:
			enemy_for_h.append(m)
		var tid := str(target["id"])
		if not by_target.has(tid):
			by_target[tid] = [m]
		else:
			(by_target[tid] as Array).append(m)
		var d_sq := Vector2(m["pos"]).distance_squared_to(Vector2(target["pos"]))
		if d_sq <= auto_r_sq:
			tick_auto_cm[tid] = true
		if d_sq <= scr_r_sq:
			tick_scr_pd[tid] = true
	g.tick_caches_valid = true


# Build 91 / Build 105: true when any tracked enemy salvo is aimed directly at `ship` within `max_range` hexes.
func _ship_under_threat(ship: Dictionary, max_range: float) -> bool:
	var sid := str(ship.get("id", ""))
	if bool(g.tick_caches_valid):
		if is_equal_approx(max_range, AUTO_CM_RANGE):
			return (g.tick_threat_auto_cm as Dictionary).has(sid)
		if is_equal_approx(max_range, float(g.SCREEN_SELF_THREAT_RANGE)):
			return (g.tick_threat_screen_pd as Dictionary).has(sid)
	var hostile_ship: bool = bool(g._is_hostile(ship))
	var r_sq := max_range * max_range
	var missiles: Array = g.missiles
	for m in missiles:
		if m["dead"] or bool(m.get("lost", false)) or bool(m.get("probe", false)):
			continue
		if bool(g._is_hostile_salvo(m)) == hostile_ship:
			continue
		var target: Dictionary = m["target"]
		if bool(g._is_blind_point(target)) or str(target.get("id", "")) != sid:
			continue
		if not hostile_ship and not m.has("detected_at"):
			continue
		if Vector2(m["pos"]).distance_squared_to(Vector2(ship["pos"])) <= r_sq:
			return true
	return false


# Incoming salvos a ship may engage now, with the numbers the planner needs.
# Build 91 (owner): a ship not under threat itself also screens nearby allies by engaging enemy
# salvos aimed at allies that pass within AUTO_CM_RANGE, even without "Cover escorts" ticked.
func _cm_options(ship: Dictionary, cover: bool, ward_id: String) -> Array:
	var out: Array = []
	var queue_leakers := {}
	var sid := str(ship["id"])
	var hostile_ship: bool = bool(g._is_hostile(ship))
	var use_cache: bool = bool(g.tick_caches_valid)
	var cand_salvos: Array = (g.tick_enemy_salvos_for_hostile if hostile_ship else g.tick_enemy_salvos_for_friendly) if use_cache else g.missiles
	if cand_salvos.is_empty():
		return out
	var self_threatened := _ship_under_threat(ship, AUTO_CM_RANGE)
	var now: float = float(g.game_time)
	var ship_pos: Vector2 = Vector2(ship["pos"])
	var auto_range_sq: float = AUTO_CM_RANGE * AUTO_CM_RANGE
	var skip_key := "auto_cm_skip_%s" % sid
	var wait_key := "auto_cm_wait_%s" % sid
	# Build 318: hoist ship-invariant lock-time parameters outside the salvo loop.
	var lock_req_pwr := 0.0
	var lock_req_bal := 0.0
	if not hostile_ship:
		var ato_g: String = str(g._grade(ship, "ATO"))
		var alert_m: int = int(g._alert_mod(ship))
		var hawk: bool = bool(g._has_trait(ship, "hawkeye"))
		var bonus: float = OfficerTraitsType.ato_lock_mod(ship) + (MissileTypesType.EW_FOUL_CM_LOCK_BONUS_S if _sensors_fouled(ship) else 0.0) + DefenseResolverType.ew_cm_lock_mod(ship)
		lock_req_pwr = DefenseResolverType.cm_lock_time(ship, true, ato_g, alert_m, hawk, bonus)
		lock_req_bal = DefenseResolverType.cm_lock_time(ship, false, ato_g, alert_m, hawk, bonus)
	var ql_map: Dictionary = g.tick_queued_leakers if use_cache else queue_leakers
	for m in cand_salvos:
		if not use_cache:
			if m["dead"] or bool(m.get("lost", false)) or bool(m.get("probe", false)):
				continue
			if bool(g._is_hostile_salvo(m)) == hostile_ship:
				continue   # our own side's salvo
			if not hostile_ship and not m.has("detected_at"):
				continue
		var m_pos: Vector2 = Vector2(m["pos"])
		if m_pos.distance_squared_to(ship_pos) > auto_range_sq:
			continue
		var target: Dictionary = m["target"]
		if not use_cache and (bool(g._is_blind_point(target)) or not bool(target.get("alive", false))):
			continue
		var tid := str(target.get("id", ""))
		var aimed_self := tid == sid
		var screening := (not aimed_self) and (not cover) and (tid != ward_id) and (not self_threatened)
		if not aimed_self and not cover and tid != ward_id and not screening:
			continue
		if bool(m.get(skip_key, false)):
			continue
		if not hostile_ship:
			var lock_req := lock_req_pwr if bool(m.get("powered", true)) else lock_req_bal
			if now - float(m["detected_at"]) < lock_req:
				continue
			if now < float(m.get(wait_key, 0.0)):
				continue
		if bool(g._caught_by_surprise(ship, m)) or DamageResolverType.is_wedge_hit(ship, m_pos):
			continue
		# Build 87/91: leakers are judged with every salvo aimed at the ship in arrival order, using
		# the facing mount's SITS pd_track value and per-mount PD cooldown.
		if not ql_map.has(tid):
			ql_map[tid] = _queued_leakers(target)
		var leakers := float((ql_map[tid] as Dictionary).get(int(m["id"]), 0.0))
		if leakers <= 0.0:
			continue
		var speed := maxf(1.0, Vector2(m.get("vel", Vector2.ZERO)).length())
		var eta := m_pos.distance_to(Vector2(target["pos"])) / speed
		out.append({"salvo": m, "leakers": leakers, "eta": eta, "self": aimed_self, "screen": screening, "target_id": tid})
	return out


# Missiles of a salvo (with `left` still flying) expected to get past the target's ECM and facing
# mount point defense at the typical 2d10- roll (3), as in the planning estimate.
func _terminal_leakers(m: Dictionary, target: Dictionary, left: float) -> float:
	var n := int(round(left))
	if n <= 0:
		return 0.0
	var mql := int(m["mql"])
	var from_point := Vector2(m["pos"])
	var on_wedge := DamageResolverType.is_wedge_hit(target, from_point)
	var tgt_fouled := _sensors_fouled(target)
	var ecm_str := DefenseResolverType.ecm_strength(target, str(g._grade(target, "EWO")), int(g._alert_mod(target)))
	ecm_str = maxi(0, ecm_str + DefenseResolverType.ew_ecm_mod(target))
	if tgt_fouled:
		ecm_str = maxi(0, ecm_str + MissileTypesType.EW_FOUL_ECM_PENALTY)
	var ecm_rows: Array = g.ecm_rows
	var active_rows: Array = g.active_rows
	n -= DefenseResolverType.ecm_kills(ecm_rows, n, mql + 3 + (12 if on_wedge else ecm_str))
	var pd_mount := DefenseResolverType.pd_mount_for(target, from_point, on_wedge)
	var pd_power := DefenseResolverType.mount_pd_power(target, pd_mount, str(g._grade(target, "ATO")))
	if pd_power > 0.0:
		var adm: Dictionary = g.strategic_bridge_ops._active_admiral_for(target)
		pd_power += maxf(0.0, float(adm.get("pd_bonus", 0.0)))
		if tgt_fouled:
			pd_power = maxf(0.1, pd_power * MissileTypesType.EW_FOUL_PD_MULT)
	var pd_kills := DefenseResolverType.active_kills(active_rows, n, pd_power, mql + 3 + int(g._alert_mod(target)))
	n -= floori(float(pd_kills) / 2.0) if on_wedge else pd_kills
	return float(maxi(0, n))


# Build 87/91: walks every salvo aimed at `target` in arrival order, spending the ship's ECM window
# and each facing mount's SITS pd_track cooldown as the real resolution does, returning {salvo id: leakers}.
func _queued_leakers(target: Dictionary) -> Dictionary:
	var inbound: Array = []
	var tid := str(target["id"])
	var use_cache: bool = bool(g.tick_caches_valid)
	var src_salvos: Array = (g.tick_salvos_by_target.get(tid, []) as Array) if use_cache else g.missiles
	var target_hostile: bool = bool(g._is_hostile(target))
	var target_pos: Vector2 = Vector2(target["pos"])
	for m in src_salvos:
		if not use_cache:
			if m["dead"] or bool(m.get("lost", false)) or bool(m.get("probe", false)):
				continue
			if bool(g._is_hostile_salvo(m)) == target_hostile:
				continue
			if str((m["target"] as Dictionary).get("id", "")) != tid:
				continue
		var left := int(round(maxf(0.0, float(m["n"]) - _cm_in_flight_kills(int(m["id"])))))
		if left <= 0:
			continue
		var speed := maxf(1.0, Vector2(m.get("vel", Vector2.ZERO)).length())
		inbound.append({"m": m, "left": left, "eta": Vector2(m["pos"]).distance_to(target_pos) / speed})
	if inbound.is_empty():
		return {}
	if inbound.size() > 1:
		inbound.sort_custom(func(a, b) -> bool: return float(a["eta"]) < float(b["eta"]))
	var now: float = float(g.game_time)
	var ecm_boxes_left: int = (target.get("data", {}).get("defenses_ship", {}).get("ecm_track", []) as Array).size() - int(DamageResolverType.ensure_state(target).defense_box_losses("ecm_track"))
	var tgt_fouled := _sensors_fouled(target)
	var ecm_str := DefenseResolverType.ecm_strength(target, str(g._grade(target, "EWO")), int(g._alert_mod(target)))
	ecm_str = maxi(0, ecm_str + DefenseResolverType.ew_ecm_mod(target))
	if tgt_fouled:
		ecm_str = maxi(0, ecm_str + MissileTypesType.EW_FOUL_ECM_PENALTY)
	var ecm_hits_t: Array = []
	for rec_t in target.get("ecm_recent", []):
		var rel_t := float(rec_t) - now
		if rel_t > -DefenseResolverType.ECM_COOLDOWN:
			ecm_hits_t.append(rel_t)
	var ato_grade: String = str(g._grade(target, "ATO"))
	var alert_m: int = int(g._alert_mod(target))
	var mount_free := {}
	for mname in target.get("data", {}).get("mounts", {}).keys():
		mount_free[str(mname)] = maxf(0.0, DefenseResolverType.mount_pd_ready_at(target, str(mname)) - now)
	# Build 89: a dark ship has no ECM or point defense of its own, so escorts should expect it all to leak.
	var def_on := StealthType.defenses_on(target, now)
	var ecm_rows: Array = g.ecm_rows
	var active_rows: Array = g.active_rows
	var out := {}
	for item in inbound:
		var m: Dictionary = item["m"]
		var n := int(item["left"])
		var eta := float(item["eta"])
		var mql := int(m["mql"])
		var from_pt := Vector2(m["pos"])
		var on_wedge := DamageResolverType.is_wedge_hit(target, from_pt)
		if def_on and ecm_boxes_left > 0:
			var sat := 0
			for ht in ecm_hits_t:
				if float(ht) > eta - DefenseResolverType.ECM_COOLDOWN:
					sat += 1
			var eff_ecm := maxi(0, ecm_str - sat)
			n -= DefenseResolverType.ecm_kills(ecm_rows, n, mql + 3 + (12 if on_wedge else eff_ecm))
			ecm_hits_t.append(eta)
		if n > 0 and def_on:
			var pd_mount := DefenseResolverType.pd_mount_for(target, from_pt, on_wedge)
			var pd_power := DefenseResolverType.mount_pd_power(target, pd_mount, ato_grade)
			if pd_power > 0.0:
				var adm: Dictionary = g.strategic_bridge_ops._active_admiral_for(target)
				pd_power += maxf(0.0, float(adm.get("pd_bonus", 0.0)))
				if tgt_fouled:
					pd_power = maxf(0.1, pd_power * MissileTypesType.EW_FOUL_PD_MULT)
			if pd_mount != "" and pd_power > 0.0 and float(mount_free.get(pd_mount, 0.0)) <= eta:
				var kills := DefenseResolverType.active_kills(active_rows, n, pd_power, mql + 3 + alert_m)
				n -= floori(float(kills) / 2.0) if on_wedge else kills
				mount_free[pd_mount] = eta + DefenseResolverType.PD_COOLDOWN
		out[int(m["id"])] = float(maxi(0, n))
	return out


# Expected kills of the countermissiles already on their way to a salvo.
func _cm_in_flight_kills(salvo_id: int) -> float:
	if bool(g.tick_caches_valid):
		return float((g.tick_cm_kills_by_salvo as Dictionary).get(salvo_id, 0.0))
	var total := 0.0
	var cms_arr: Array = g.cms
	for cm in cms_arr:
		if bool(cm["alive"]) and int(cm["salvo_id"]) == salvo_id:
			total += float(cm.get("expected", 0.0))
	return total


func _sensors_fouled(ship: Dictionary) -> bool:
	return float(ship.get("sensors_fouled_until", -1.0)) > float(g.game_time)


# Expected kills of this ship's array at a share against a salvo with `left` missiles.
func _cm_expected_kills(ship: Dictionary, m: Dictionary, share: int, left: int) -> float:
	var probable := _cm_probable(ship, float(share)) * CmPlannerType.expected_lock(str(g._grade(ship, "ATO")), _sensors_fouled(ship))
	var active_rows: Array = g.active_rows
	return float(DefenseResolverType.active_kills(active_rows, left, probable, int(m["mql"]) + 3))


# The share of the array to commit against a salvo: enough for the posture's goal, within the
# posture's cap and the countermissiles above the reserve. 0 = hold.
func _cm_share_for(ship: Dictionary, m: Dictionary, posture: String, leakers: float, max_share_override: int = 100) -> int:
	var left := int(round(maxf(0.0, float(m["n"]) - _cm_in_flight_kills(int(m["id"])))))
	var exp_lock: float = CmPlannerType.expected_lock(str(g._grade(ship, "ATO")), _sensors_fouled(ship))
	var active_rows: Array = g.active_rows
	var mql_eff: int = int(m["mql"]) + 3
	var kills: Array = []
	var costs: Array = []
	for i in range(10):
		var share := (i + 1) * 10
		var probable: float = _cm_probable(ship, float(share)) * exp_lock
		kills.append(float(DefenseResolverType.active_kills(active_rows, left, probable, mql_eff)))
		costs.append(int(g._cm_cost(share)))
	if posture == "custom":
		var tbl: Dictionary = CmPlannerType.sanitize_custom_table(ship.get("cm_table", {}))
		var cm_max_v: int = maxi(1, int(ship.get("cm_magazine_max", ship["cm_magazine"])))
		var res_cnt: int = roundi(float(cm_max_v) * float(tbl["reserve_pct"]) / 100.0)
		var spare_custom: int = int(ship["cm_magazine"]) - res_cnt
		return CmPlannerType.choose_share_custom(tbl, int(m["n"]), leakers, kills, costs, spare_custom, max_share_override)
	var spare := int(ship["cm_magazine"]) - int(ship.get("cm_reserve", 0))
	return CmPlannerType.choose_share(posture, leakers, kills, costs, spare, max_share_override)


# Same checks as the manual blocker, without the size of the manual array setting.
func _cm_blocker_auto(ship: Dictionary, salvo: Dictionary) -> String:
	if float(ship.get("cm_ready_at", 0.0)) > float(g.game_time):
		return "cycling"
	if DamageResolverType.is_wedge_hit(ship, Vector2(salvo["pos"])):
		return "wedge"
	return ""


func _manual_cm_queued(ship: Dictionary, salvo_id: int) -> bool:
	var queue_arr: Array = g.queue
	for q in queue_arr:
		if q.get("kind") == "cm" and str(q.get("ship_id", "")) == str(ship["id"]) and int(q.get("salvo_id", -1)) == salvo_id:
			return true
	return false


# Pause and prompt only when the targeted ship is on manual countermissiles.
func _needs_manual_prompt(salvo: Dictionary) -> bool:
	var target: Dictionary = salvo["target"]
	return str(target.get("cm_posture", "manual")) == "manual"


func _on_cm_posture_selected(index: int) -> void:
	var postures: Array = ["manual", "light", "standard", "heavy", "custom"]
	var posture: String = str(postures[clampi(index, 0, postures.size() - 1)])
	for ship_item in _posture_ships():
		var ship: Dictionary = ship_item
		if ship.is_empty():
			continue
		ship["cm_posture"] = posture
		if posture == "custom":
			var tbl: Dictionary = CmPlannerType.sanitize_custom_table(ship.get("cm_table", {}))
			ship["cm_table"] = tbl
			g._log("%s countermissile posture: custom (%d%% / %d%% / %d%% cap, %d%% reserve, cover=%s)." % [
				ship["name"], int(tbl["small_pct"]), int(tbl["med_pct"]), int(tbl["large_pct"]),
				int(tbl["reserve_pct"]), "on" if bool(tbl["cover_escorts"]) else "off"])
		else:
			g._log("%s countermissile posture: %s%s." % [ship["name"], posture,
				"" if posture == "manual" else " (%d / %d / %d%% of the array for salvos of up to 4 / 5-10 / more)" % CM_POSTURES[posture]])
	g._update_status()
	if posture == "custom":
		if _cm_inline_box != null:
			refresh_inline_cm_table()
			_cm_inline_box.visible = true
			if g.tactical_hud_ops != null:
				g.tactical_hud_ops.open_orders_drawer("point_def")
		else:
			_open_cm_table_popup()


func _open_cm_table_popup() -> void:
	if bool(g.replay_mode):
		return
	var ships := _posture_ships()
	if ships.is_empty() or (ships[0] as Dictionary).is_empty():
		return
	if _cm_inline_box != null:
		refresh_inline_cm_table()
		_cm_inline_box.visible = not _cm_inline_box.visible
		if g.tactical_hud_ops != null:
			g.tactical_hud_ops.open_orders_drawer("point_def")
		return
	if _cm_popup == null:
		_build_cm_table_popup()
	refresh_inline_cm_table()
	_cm_popup.popup_centered()


func refresh_inline_cm_table() -> void:
	if _cm_small_spin == null:
		return
	var ships := _posture_ships()
	if ships.is_empty() or (ships[0] as Dictionary).is_empty():
		return
	var lead: Dictionary = ships[0]
	var tbl: Dictionary = CmPlannerType.sanitize_custom_table(lead.get("cm_table", {}))
	var target_txt: String = str(lead.get("name", "Ship")) if ships.size() == 1 else "%d selected ships" % ships.size()
	if _cm_hdr_lbl != null:
		_cm_hdr_lbl.text = "Auto-CM Response Table — %s" % target_txt
	_cm_small_spin.set_value_no_signal(float(tbl["small_pct"]))
	_cm_med_spin.set_value_no_signal(float(tbl["med_pct"]))
	_cm_large_spin.set_value_no_signal(float(tbl["large_pct"]))
	_cm_res_spin.set_value_no_signal(float(tbl["reserve_pct"]))
	if _cm_cover_chk != null:
		_cm_cover_chk.set_pressed_no_signal(bool(tbl["cover_escorts"]))
	_refresh_cm_reserve_preview()


func build_inline_cm_table(parent: Control) -> Control:
	if _cm_inline_box != null:
		return _cm_inline_box
	_cm_inline_box = VBoxContainer.new()
	_cm_inline_box.add_theme_constant_override("separation", 6)
	_cm_inline_box.visible = false
	var sep := HSeparator.new()
	_cm_inline_box.add_child(sep)
	_cm_hdr_lbl = Label.new()
	_cm_hdr_lbl.text = "Auto-CM Response Table"
	_cm_hdr_lbl.add_theme_font_size_override("font_size", 11)
	_cm_hdr_lbl.add_theme_color_override("font_color", Color(0.55, 0.92, 0.96))
	_cm_inline_box.add_child(_cm_hdr_lbl)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 4)
	_cm_inline_box.add_child(grid)
	var sm_lbl := Label.new()
	sm_lbl.text = "Small salvo (1-4 msl):"
	sm_lbl.add_theme_font_size_override("font_size", 11)
	grid.add_child(sm_lbl)
	_cm_small_spin = SpinBox.new()
	_cm_small_spin.min_value = 0.0
	_cm_small_spin.max_value = 100.0
	_cm_small_spin.step = 10.0
	_cm_small_spin.suffix = "% array"
	grid.add_child(_cm_small_spin)
	var md_lbl := Label.new()
	md_lbl.text = "Medium salvo (5-10 msl):"
	md_lbl.add_theme_font_size_override("font_size", 11)
	grid.add_child(md_lbl)
	_cm_med_spin = SpinBox.new()
	_cm_med_spin.min_value = 0.0
	_cm_med_spin.max_value = 100.0
	_cm_med_spin.step = 10.0
	_cm_med_spin.suffix = "% array"
	grid.add_child(_cm_med_spin)
	var lg_lbl := Label.new()
	lg_lbl.text = "Large salvo (11+ msl):"
	lg_lbl.add_theme_font_size_override("font_size", 11)
	grid.add_child(lg_lbl)
	_cm_large_spin = SpinBox.new()
	_cm_large_spin.min_value = 0.0
	_cm_large_spin.max_value = 100.0
	_cm_large_spin.step = 10.0
	_cm_large_spin.suffix = "% array"
	grid.add_child(_cm_large_spin)
	var res_lbl := Label.new()
	res_lbl.text = "Protected CM Reserve:"
	res_lbl.add_theme_font_size_override("font_size", 11)
	grid.add_child(res_lbl)
	var res_row := HBoxContainer.new()
	res_row.add_theme_constant_override("separation", 6)
	_cm_res_spin = SpinBox.new()
	_cm_res_spin.min_value = 0.0
	_cm_res_spin.max_value = 80.0
	_cm_res_spin.step = 5.0
	_cm_res_spin.suffix = "% mag"
	_cm_res_spin.value_changed.connect(func(_v: float) -> void: _refresh_cm_reserve_preview())
	res_row.add_child(_cm_res_spin)
	_cm_res_preview = Label.new()
	_cm_res_preview.add_theme_font_size_override("font_size", 11)
	_cm_res_preview.add_theme_color_override("font_color", Color(0.75, 0.88, 0.96))
	res_row.add_child(_cm_res_preview)
	grid.add_child(res_row)
	# Bind to the single shared cm_cover_check in POINT DEF (zero duplication)
	_cm_cover_chk = g.cm_cover_check
	var presets_row := HBoxContainer.new()
	presets_row.add_theme_constant_override("separation", 4)
	var p_light := Button.new()
	p_light.text = "Light"
	p_light.tooltip_text = "Light preset: 20/40/60%, 20% reserve"
	p_light.pressed.connect(func() -> void: _apply_cm_table_preset(20, 40, 60, 20, true))
	presets_row.add_child(p_light)
	var p_std := Button.new()
	p_std.text = "Standard"
	p_std.tooltip_text = "Standard preset: 30/60/100%, 15% reserve"
	p_std.pressed.connect(func() -> void: _apply_cm_table_preset(30, 60, 100, 15, true))
	presets_row.add_child(p_std)
	var p_heavy := Button.new()
	p_heavy.text = "Heavy"
	p_heavy.tooltip_text = "Heavy preset: 50/80/100%, 5% reserve"
	p_heavy.pressed.connect(func() -> void: _apply_cm_table_preset(50, 80, 100, 5, true))
	presets_row.add_child(p_heavy)
	var spc := Control.new()
	spc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	presets_row.add_child(spc)
	var apply_b := Button.new()
	apply_b.text = "Apply Table"
	apply_b.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6))
	apply_b.pressed.connect(_apply_cm_table_confirm)
	presets_row.add_child(apply_b)
	_cm_inline_box.add_child(presets_row)
	parent.add_child(_cm_inline_box)
	return _cm_inline_box


func _refresh_cm_reserve_preview() -> void:
	if _cm_res_preview == null or _cm_res_spin == null:
		return
	var ships := _posture_ships()
	if ships.is_empty() or (ships[0] as Dictionary).is_empty():
		_cm_res_preview.text = ""
		return
	var lead: Dictionary = ships[0]
	var cm_max_v: int = maxi(1, int(lead.get("cm_magazine_max", lead.get("cm_magazine", 100))))
	var res_pct: float = float(_cm_res_spin.value)
	var keep_n: int = roundi(float(cm_max_v) * res_pct / 100.0)
	_cm_res_preview.text = "(%d of %d CMs)" % [keep_n, cm_max_v]


func _apply_cm_table_preset(sm: int, md: int, lg: int, res_p: int, cov: bool) -> void:
	_cm_small_spin.set_value_no_signal(float(sm))
	_cm_med_spin.set_value_no_signal(float(md))
	_cm_large_spin.set_value_no_signal(float(lg))
	_cm_res_spin.set_value_no_signal(float(res_p))
	_cm_cover_chk.set_pressed_no_signal(cov)
	_refresh_cm_reserve_preview()


func _apply_cm_table_confirm() -> void:
	var raw_tbl: Dictionary = {
		"small_pct": int(_cm_small_spin.value),
		"med_pct": int(_cm_med_spin.value),
		"large_pct": int(_cm_large_spin.value),
		"reserve_pct": int(_cm_res_spin.value),
		"cover_escorts": _cm_cover_chk.button_pressed if _cm_cover_chk != null else true,
	}
	var clean_tbl: Dictionary = CmPlannerType.sanitize_custom_table(raw_tbl)
	var ships := _posture_ships()
	for s_item in ships:
		var s: Dictionary = s_item
		if s.is_empty():
			continue
		s["cm_table"] = clean_tbl.duplicate(true)
		s["cm_posture"] = "custom"
		s["cm_cover"] = bool(clean_tbl["cover_escorts"])
	g._log("[color=#80f0ff]%s Auto-CM Table set: 1-4 msl <= %d%%, 5-10 msl <= %d%%, 11+ msl <= %d%%, keep %d%% reserve, cover nearby=%s.[/color]" % [
		g._ship_names(ships), int(clean_tbl["small_pct"]), int(clean_tbl["med_pct"]), int(clean_tbl["large_pct"]),
		int(clean_tbl["reserve_pct"]), "ON" if bool(clean_tbl["cover_escorts"]) else "OFF"])
	if _cm_popup != null:
		_cm_popup.hide()
	if _cm_inline_box != null:
		_cm_inline_box.visible = false
	g._update_status()
	g.queue_redraw()


func _build_cm_table_popup() -> void:
	_cm_popup = PopupPanel.new()
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(450, 0)
	box.add_theme_constant_override("separation", 10)
	_cm_popup.add_child(box)

	_cm_hdr_lbl = Label.new()
	_cm_hdr_lbl.text = "Auto-CM Response Table"
	_cm_hdr_lbl.add_theme_font_size_override("font_size", 16)
	_cm_hdr_lbl.add_theme_color_override("font_color", Color(0.45, 0.90, 1.0))
	box.add_child(_cm_hdr_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "Set the maximum CM array share committed per incoming salvo size and protected reserve."
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.add_theme_color_override("font_color", Color(0.75, 0.82, 0.90))
	box.add_child(sub_lbl)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)

	var sm_lbl := Label.new()
	sm_lbl.text = "Small salvo (1-4 missiles):"
	grid.add_child(sm_lbl)
	_cm_small_spin = SpinBox.new()
	_cm_small_spin.min_value = 0.0
	_cm_small_spin.max_value = 100.0
	_cm_small_spin.step = 10.0
	_cm_small_spin.suffix = "% array"
	grid.add_child(_cm_small_spin)

	var md_lbl := Label.new()
	md_lbl.text = "Medium salvo (5-10 missiles):"
	grid.add_child(md_lbl)
	_cm_med_spin = SpinBox.new()
	_cm_med_spin.min_value = 0.0
	_cm_med_spin.max_value = 100.0
	_cm_med_spin.step = 10.0
	_cm_med_spin.suffix = "% array"
	grid.add_child(_cm_med_spin)

	var lg_lbl := Label.new()
	lg_lbl.text = "Large salvo (11+ missiles):"
	grid.add_child(lg_lbl)
	_cm_large_spin = SpinBox.new()
	_cm_large_spin.min_value = 0.0
	_cm_large_spin.max_value = 100.0
	_cm_large_spin.step = 10.0
	_cm_large_spin.suffix = "% array"
	grid.add_child(_cm_large_spin)

	var res_lbl := Label.new()
	res_lbl.text = "Protected CM Reserve:"
	grid.add_child(res_lbl)
	var res_row := HBoxContainer.new()
	res_row.add_theme_constant_override("separation", 8)
	_cm_res_spin = SpinBox.new()
	_cm_res_spin.min_value = 0.0
	_cm_res_spin.max_value = 80.0
	_cm_res_spin.step = 5.0
	_cm_res_spin.suffix = "% mag"
	_cm_res_spin.value_changed.connect(func(_v: float) -> void: _refresh_cm_reserve_preview())
	res_row.add_child(_cm_res_spin)
	_cm_res_preview = Label.new()
	_cm_res_preview.add_theme_color_override("font_color", Color(0.75, 0.88, 0.96))
	res_row.add_child(_cm_res_preview)
	grid.add_child(res_row)

	_cm_cover_chk = CheckBox.new()
	_cm_cover_chk.text = "Cover escorted / nearby friendly ships (C5.143)"
	box.add_child(_cm_cover_chk)

	var presets_row := HBoxContainer.new()
	presets_row.add_theme_constant_override("separation", 6)
	var p_lbl := Label.new()
	p_lbl.text = "Presets:"
	presets_row.add_child(p_lbl)
	var p_light := Button.new()
	p_light.text = "Light (20/40/60, 20%)"
	p_light.pressed.connect(func() -> void: _apply_cm_table_preset(20, 40, 60, 20, true))
	presets_row.add_child(p_light)
	var p_std := Button.new()
	p_std.text = "Std (30/60/100, 15%)"
	p_std.pressed.connect(func() -> void: _apply_cm_table_preset(30, 60, 100, 15, true))
	presets_row.add_child(p_std)
	var p_heavy := Button.new()
	p_heavy.text = "Heavy (50/80/100, 5%)"
	p_heavy.pressed.connect(func() -> void: _apply_cm_table_preset(50, 80, 100, 5, true))
	presets_row.add_child(p_heavy)
	box.add_child(presets_row)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_END
	btns.add_theme_constant_override("separation", 8)
	var cancel_b := Button.new()
	cancel_b.text = "Cancel"
	cancel_b.pressed.connect(func() -> void: _cm_popup.hide())
	btns.add_child(cancel_b)
	var apply_b := Button.new()
	apply_b.text = "Apply Table"
	apply_b.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6))
	apply_b.pressed.connect(_apply_cm_table_confirm)
	btns.add_child(apply_b)
	box.add_child(btns)
	CicThemeType.refresh_milspec_tree(_cm_popup)
	g.add_child(_cm_popup)


func _posture_ships() -> Array:
	var ships: Array = []
	var launch_group: Array = g.launch_group
	var sel_ship: String = str(g.selected_ship)
	if sel_ship in launch_group and launch_group.size() > 1:
		for key in launch_group:
			ships.append(g._ship(str(key)))
	else:
		ships.append(g._active_friendly())
	return ships


# Pause for an incoming enemy salvo and select a friendly ship that can answer it.
func _prompt_incoming(salvo: Dictionary, how: String) -> void:
	g.state = "pause"
	g.pause_reason = "countermissile decision"
	g.selected_id = int(salvo["id"])
	g.selection_focus = "salvo"
	var target: Dictionary = salvo["target"]
	var order: Array = [target]
	var friendlies: Array = g._friendly_ships()
	for f in friendlies:
		if not order.has(f):
			order.append(f)
	var chosen: Dictionary = {}
	var notes := PackedStringArray()
	for f in order:
		var why := _cm_blocker(f, salvo)
		if why == "":
			if chosen.is_empty():
				chosen = f
			notes.append("%s ready" % f["name"])
		else:
			notes.append("%s: %s" % [f["name"], why])
	var pick: Dictionary = target if chosen.is_empty() else chosen
	g.selected_ship = str(pick["id"])
	var r := int(round(Vector2(salvo["pos"]).distance_to(Vector2(target["pos"]))))
	var verb := "launches" if how == "launch" else "salvo picked up:"
	g._log("[color=yellow]Enemy %s %d missiles (#%d) at %s, %d hexes out. Turn paused. Countermissiles: %s. %s selected; press Launch CM, then Resume.[/color]" % [
		verb, int(salvo["n"]), int(salvo["id"]), str(g._shown_name(target)), r, "; ".join(notes), pick["name"]])
	g._update_status()
	g.queue_redraw()


func _launch_cm(shooter: Dictionary, salvo: Dictionary, share_pct: int) -> bool:
	if shooter.is_empty() or not bool(shooter.get("alive", false)) or salvo.is_empty() or bool(salvo.get("dead", false)):
		return false
	var now: float = float(g.game_time)
	if not StealthType.defenses_on(shooter, now):
		g._log("[color=#9fb4c8]%s has its countermissile fire control down (stealth); no launch until its defences are back.[/color]" % str(g._shown_name(shooter)))
		return false
	if float(shooter.get("cm_ready_at", 0.0)) > now:
		g._log("%s countermissile launchers are cycling; ready in %.1f s." % [str(g._shown_name(shooter)), float(shooter["cm_ready_at"]) - now])
		return false
	var share := clampi(share_pct, 10, 100)
	# C5.141: countermissiles cannot be fired through the ship's own wedge.
	if DamageResolverType.is_wedge_hit(shooter, Vector2(salvo["pos"])):
		g._log("%s cannot launch countermissiles at salvo #%d: it is on the wedge side." % [str(g._shown_name(shooter)), salvo["id"]])
		return false
	var used: int = int(g._cm_cost(share))
	if int(shooter["cm_magazine"]) < used:
		g._log("%s: not enough countermissiles for a %d%% array (needs %d)." % [str(g._shown_name(shooter)), share, used])
		return false
	shooter["cm_magazine"] -= used
	shooter["cm_ready_at"] = now + float(g.CM_COOLDOWN)
	var probable := _cm_probable(shooter, float(share))
	# What this array should kill, so other ships don't double up on a salvo already covered (Build 70).
	var left := int(round(maxf(0.0, float(salvo["n"]) - _cm_in_flight_kills(int(salvo["id"])))))
	var expected := _cm_expected_kills(shooter, salvo, share, left)
	# Build 331: Proportional multi-CM volley count (2..12 smaller missiles, capped by surviving CM launcher capacity & salvo ammo)
	var usable_cm_boxes: int = maxi(1, DefenseResolverType.cm_boxes(shooter).size() - int(DamageResolverType.ensure_state(shooter).defense_box_losses("cm_track")))
	var max_launch_vis: int = maxi(2, mini(used, usable_cm_boxes * 2))
	var salvo_n_in: int = maxi(1, int(salvo.get("n", 1)))
	var vis_cnt: int = clampi(maxi(2, ceili(float(salvo_n_in) * 0.65)), 2, mini(12, max_launch_vis))
	var cm_id: int = int(g.next_id)
	g.next_id = cm_id + 1
	var cms_arr: Array = g.cms
	cms_arr.append({
		"id": cm_id,
		"pos": shooter["pos"],
		"vel": Vector2.ZERO,
		"n": used,
		"visual_count": vis_cnt,
		"trail": [Vector2(shooter["pos"])],
		"trail_times": [now],
		"trail_accum": 0.0,
		"launch_time": now,
		"probable": probable,
		"expected": expected,
		"ato": str(g._grade(shooter, "ATO")),
		"salvo_id": salvo["id"],
		"owner": shooter["name"],
		"owner_id": str(shooter["id"]),
		"side": "hostile" if bool(g._is_hostile(shooter)) else "friendly",
		"alive": true,
	})
	if bool(g.tick_caches_valid):
		var l_sid := int(salvo["id"])
		var tick_cm_kills: Dictionary = g.tick_cm_kills_by_salvo
		tick_cm_kills[l_sid] = float(tick_cm_kills.get(l_sid, 0.0)) + expected
		var l_tgt: Dictionary = salvo.get("target", {})
		if not l_tgt.is_empty():
			(g.tick_queued_leakers as Dictionary).erase(str(l_tgt.get("id", "")))
	g._record_event("countermissile_launch", {"ship_id": str(shooter["id"]), "salvo_id": int(salvo["id"]), "share": share, "cm_count": used, "probable": probable})
	if g.tactical_audio != null and (not bool(g._is_hostile(shooter)) or bool(g._detected_ship(shooter))):
		g.tactical_audio.play("cm_launch", Vector2(shooter["pos"]), clampf(0.75 + float(share) * 0.004, 0.75, 1.15))
	g._log("%s commits %d%% of its countermissile array (%d CMs, %.1f probable kills) against salvo #%d." % [str(g._shown_name(shooter)), share, used, probable, salvo["id"]])
	return true


func _cm_probable(ship: Dictionary, share_pct: float) -> float:
	return DefenseResolverType.cm_probable(ship, share_pct, str(g._grade(ship, "ATO")))


func _archive_cm_trail(cm: Dictionary) -> void:
	var store = g.sim_store if g != null else null
	var slot: int = int(cm.get("_tr_slot", -1))
	if store != null and slot >= 0:
		var now_t_s: float = float(g.game_time)
		store.push_ord_trail(slot, Vector2(cm.get("pos", Vector2.ZERO)), now_t_s)
		var cnt_s: int = store.ord_trail_count[slot]
		if cnt_s < 2:
			store.free_ordnance_trail(slot)
			cm["_tr_slot"] = -1
			return
		var fading_s: Array = g.fading_missile_trails
		if fading_s.size() >= 96:
			var old_f: Dictionary = fading_s.pop_front() as Dictionary
			var old_slot: int = int(old_f.get("_tr_slot", -1))
			if old_slot >= 0:
				store.free_ordnance_trail(old_slot)
		fading_s.append({
			"id": int(cm.get("id", 0)),
			"hostile": str(cm.get("side", "friendly")) == "hostile",
			"powered": true,
			"is_cm": true,
			"_tr_slot": slot,
		})
		cm["_tr_slot"] = -1
		return
	var hist: Array = cm.get("trail", []) as Array
	if hist.size() < 2:
		return
	var raw_ts: Array = cm.get("trail_times", []) as Array
	var pts_copy: Array = hist.duplicate()
	var ts_copy: Array = raw_ts.duplicate()
	var now_t: float = float(g.game_time)
	while ts_copy.size() < pts_copy.size():
		ts_copy.insert(0, now_t - float(pts_copy.size() - ts_copy.size()) * 0.14)
	if ts_copy.size() > pts_copy.size():
		ts_copy.resize(pts_copy.size())
	var end_p: Vector2 = Vector2(cm.get("pos", Vector2.ZERO))
	if Vector2(pts_copy[pts_copy.size() - 1]).distance_squared_to(end_p) > 0.01:
		pts_copy.append(end_p)
		ts_copy.append(now_t)
	var fading: Array = g.fading_missile_trails
	if fading.size() >= 96:
		var old_f2: Dictionary = fading.pop_front() as Dictionary
		if store != null:
			var os2: int = int(old_f2.get("_tr_slot", -1))
			if os2 >= 0:
				store.free_ordnance_trail(os2)
	fading.append({
		"id": int(cm.get("id", 0)),
		"hostile": str(cm.get("side", "friendly")) == "hostile",
		"powered": true,
		"is_cm": true,
		"trail": pts_copy,
		"trail_times": ts_copy,
	})


func _step_cms(dt: float) -> void:
	var write_cm := 0
	var cms_arr: Array = g.cms
	var active_rows: Array = g.active_rows
	var cm_intercept: float = float(g.CM_INTERCEPT)
	var cm_speed: float = float(g.CM_SPEED)
	# Build 409: Batch CM kinematics & intercept checks via WorkerThreadPool, then resolve hits deterministically on main thread.
	var live_cms: Array = []
	var live_salvos: Array = []
	for i in range(cms_arr.size()):
		var cm_p: Dictionary = cms_arr[i]
		if not bool(cm_p["alive"]):
			continue
		var salvo_p: Dictionary = _find_salvo(int(cm_p["salvo_id"]))
		if salvo_p.is_empty():
			_archive_cm_trail(cm_p)
			continue
		live_cms.append(cm_p)
		live_salvos.append(salvo_p)
	var live_n: int = live_cms.size()
	if live_n > 0:
		_parallel_kernels.prepare_cms(live_n, dt, cm_speed, cm_intercept)
		for ci in range(live_n):
			var cm_i: Dictionary = live_cms[ci]
			var sv_i: Dictionary = live_salvos[ci]
			_parallel_kernels.set_cm_input(ci, Vector2(cm_i["pos"]), Vector2(cm_i.get("vel", Vector2.ZERO)), Vector2(sv_i["pos"]))
		_parallel_kernels.run_cms(live_n)
	for ci in range(live_n):
		var cm: Dictionary = live_cms[ci]
		var salvo: Dictionary = live_salvos[ci]
		if bool(salvo.get("dead", false)):
			_archive_cm_trail(cm)
			continue
		if int(_parallel_kernels.c_out_intercept[ci]) != 0:
			_archive_cm_trail(cm)
			# Build 70: the array may lose lock on the way in (poor crew, fouled sensors), and only
			# part of it reaches the salvo.
			var cm_owner: Dictionary = g._ship(str(cm.get("owner_id", "")))
			var fouled := not cm_owner.is_empty() and _sensors_fouled(cm_owner)
			var lock := CmPlannerType.roll_lock(str(cm.get("ato", "AVG")), fouled, g.damage_rng)
			# Build 226: High relative closing speed shortens CM intercept windows (up to -35%).
			var closure_mult := 1.0
			if not cm_owner.is_empty():
				var to_def: Vector2 = Vector2(cm_owner.get("pos", Vector2.ZERO)) - Vector2(salvo.get("pos", Vector2.ZERO))
				var def_spd := Vector2(cm_owner.get("vel", Vector2.ZERO)).length()
				var closing_spd := def_spd
				if to_def.length_squared() > 0.01:
					closing_spd = maxf(0.0, -Vector2(cm_owner.get("vel", Vector2.ZERO)).dot(to_def.normalized()))
				if closing_spd > 6.0:
					closure_mult = clampf(1.0 - (closing_spd - 6.0) * 0.035, 0.65, 1.0)
			var probable := float(cm["probable"]) * lock * closure_mult
			# The array's probable kills are looked up on the active defense table (C5.13).
			var kills := DefenseResolverType.active_kills(active_rows, int(salvo["n"]), probable, int(salvo["mql"]) + DamageResolverType.roll_2d10_minus(g.damage_rng))
			salvo["n"] = int(salvo["n"]) - kills
			if kills > 0:
				salvo["cm_kills"] = int(salvo.get("cm_kills", 0)) + kills
			g.light_show_ops._fx_cm_burst(salvo, kills, lock)
			if g.tactical_audio != null and (str(cm.get("side", "friendly")) == "friendly" or bool(g._detected(salvo))):
				g.tactical_audio.play("cm_intercept", Vector2(salvo["pos"]), clampf(0.78 + float(kills) * 0.04, 0.78, 1.25))
			g._record_event("countermissile_resolve", {"salvo_id": int(salvo["id"]), "owner": str(cm["owner"]), "kills": kills, "remaining": int(salvo["n"]), "lock": lock})
			if not cm_owner.is_empty():
				g.wardroom_campaign_ops._xp(cm_owner, "ATO", kills)
			var lock_note := "" if lock >= 1.0 else " (the array lost lock%s; only about %d%% reached the salvo)" % [" through fouled sensors" if fouled else "", int(round(lock * 100.0))]
			if closure_mult < 0.99:
				lock_note += " [high closure -%d%%]" % roundi((1.0 - closure_mult) * 100.0)
			g._log("Countermissiles (%s) destroy %d missiles of salvo #%d%s; %d remain." % [
				cm["owner"], kills, salvo["id"], lock_note, salvo["n"]])
			if int(salvo["n"]) <= 0:
				salvo["dead"] = true
				g._record_event("salvo_destroyed", {"salvo_id": int(salvo["id"]), "stage": "countermissile"})
				var cm_tot: int = int(salvo.get("cm_kills", kills))
				var scr_tot: int = int(salvo.get("screen_pd_kills", 0))
				var n_init: int = maxi(int(salvo.get("n_initial", kills)), cm_tot + scr_tot)
				g._log("[color=#80ff99]Salvo #%d intercepted before impact (%d launched: CM -%d%s => 0 hits, 100%% intercepted).[/color]" % [
					int(salvo["id"]), n_init, cm_tot, (" · Screen PD -%d" % scr_tot) if scr_tot > 0 else ""])
			continue
		cm["vel"] = _parallel_kernels.c_out_vel[ci]
		cm["pos"] = _parallel_kernels.c_out_pos[ci]
		var t_acc: float = float(cm.get("trail_accum", 0.0)) + dt
		if t_acc >= 0.14:
			t_acc = 0.0
			if g.sim_store != null:
				var cm_slot: int = int(cm.get("_tr_slot", -1))
				if cm_slot < 0:
					cm_slot = g.sim_store.alloc_ordnance_trail()
					cm["_tr_slot"] = cm_slot
				g.sim_store.push_ord_trail(cm_slot, Vector2(cm["pos"]), float(g.game_time))
				g.sim_store.prune_ord_trail(cm_slot, float(g.game_time), 2.4)
			else:
				var tr_arr: Array = cm.get("trail", []) as Array
				var ts_arr: Array = cm.get("trail_times", []) as Array
				tr_arr.append(Vector2(cm["pos"]))
				ts_arr.append(float(g.game_time))
				if tr_arr.size() > 14:
					var drop_cm: int = tr_arr.size() - 14
					tr_arr = tr_arr.slice(drop_cm)
					ts_arr = ts_arr.slice(drop_cm)
				cm["trail"] = tr_arr
				cm["trail_times"] = ts_arr
		cm["trail_accum"] = t_acc
		cms_arr[write_cm] = cm
		write_cm += 1
	cms_arr.resize(write_cm)


# Each enemy ship runs this for itself. "ai" here is the enemy ship doing the thinking.
func _ai_respond(ai: Dictionary) -> void:
	# Build 70: an enemy ship picks the most threatening salvo aimed at it (or at the ship it escorts)
	# within 40 hexes and sizes its array like a friendly ship on the standard posture.
	if not bool(ai["alive"]):
		return
	var now: float = float(g.game_time)
	if float(ai.get("cm_ready_at", 0.0)) > now:
		return
	var my_id := str(ai["id"])
	var options := _cm_options(ai, bool(ai.get("cm_cover", false)), str(ai.get("ai_escort_of", "")))   # Build 79: formation ships cover each other
	if options.is_empty():
		return
	var cands: Array = []
	for o in options:
		cands.append({"leakers": o["leakers"], "eta": o["eta"], "self": o["self"], "target_id": str(o.get("target_id", ""))})
	var pick := CmPlannerType.pick(cands)
	if pick < 0:
		return
	var trail_cap: int = CmPlannerType.trailing_salvo_cap(cands, pick)
	if trail_cap <= 0:
		return
	var m: Dictionary = options[pick]["salvo"]
	var answered: Dictionary = m.get("ai_responded_by", {})
	if not answered.has("checked_" + my_id):
		answered["checked_" + my_id] = true
		m["ai_responded_by"] = answered
		var cm_slip: String = str(g._crew_fumble(ai, "ATO", "countermissiles"))
		if cm_slip == "fail":
			m["auto_cm_skip_%s" % my_id] = true
			return
		if cm_slip.begins_with("delay:"):
			ai["cm_ready_at"] = maxf(float(ai.get("cm_ready_at", 0.0)), now + float(cm_slip.trim_prefix("delay:")))
			return
	var share := _cm_share_for(ai, m, str(g.AI_CM_POSTURE), float(options[pick]["leakers"]), trail_cap)
	if share <= 0:
		var short_logged: Dictionary = m.get("ai_cm_short_logged_by", {})
		if not short_logged.has(my_id):
			short_logged[my_id] = true
			m["ai_cm_short_logged_by"] = short_logged
			g._log("%s has too few countermissiles left to answer salvo #%d." % [str(g._shown_name(ai)), m["id"]])
		m["auto_cm_skip_%s" % my_id] = true
		return
	_launch_cm(ai, m, share)
