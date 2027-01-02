# Build 235: Canonical BattleState lifecycle & reset manager for scripts/playtest.gd.
# Centralizes all ~95 battle-scoped mutable fields, spatial grids, tick caches, and subsystem
# resets into one single source of truth so battle restarts and 4X-to-tactical handoffs
# can never leak stale state across engagements.
class_name BattleState
extends RefCounted

const CycleEventLogType = preload("res://scripts/replay/cycle_event_log.gd")
const TacticalTerrainOpsType = preload("res://scripts/ui/tactical_terrain_ops.gd")
const BattlespaceBackdropType = preload("res://scripts/ui/battlespace_backdrop.gd")
const ShipDamageStateType = preload("res://scripts/ship_damage_state.gd")
const ControlGroupsType = preload("res://scripts/combat/control_groups.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

const BATTLE_SAVE_PATH := "user://battle_save.json"
const BATTLE_SAVE_TMP_PATH := "user://battle_save.json.tmp"
const BATTLE_SAVE_BAK_PATH := "user://battle_save.json.bak"
const BATTLE_SAVE_VERSION := 1


static func reset_host(g: Control) -> void:
	# 1. Spatial grids & per-tick defense caches
	g.spatial_grid_friendly.clear()
	g.spatial_grid_hostile.clear()
	g.tick_cm_kills_by_salvo.clear()
	g.tick_queued_leakers.clear()
	g.tick_threat_auto_cm.clear()
	g.tick_threat_screen_pd.clear()
	g.tick_salvos_by_target.clear()
	g.tick_enemy_salvos_for_friendly.clear()
	g.tick_enemy_salvos_for_hostile.clear()
	g.tick_caches_valid = false
	g.frame_detected_cache.clear()
	g.frame_detected_frame = -1
	g.last_ship_card_sig = ""
	g.last_salvo_card_sig = ""

	# 2. Combat, projectiles, salvos & link groups
	g.missiles = []
	g.salvo_index.clear()
	g.cms = []
	g.queue = []
	g.pending_blasts = []
	g.next_order_id = 1
	g.next_link_id = 1
	g.link_groups = {}
	g.hit_damage_sum = 0.0
	g.hit_damage_count = 0
	g._reset_battle_telemetry()

	# 3. Sensors, contacts, intel, probes & mines
	g.contact_manager.reset()
	g.pings = []
	g.ping_holds = {"friendly": {}, "hostile": {}}
	g.sensor_holds = {"friendly": {}, "hostile": {}}
	g.sightings = {"friendly": {}, "hostile": {}}
	g.sighting_events = []
	g.spotted_ship_ids = {"friendly": {}, "hostile": {}}
	g.identified_contacts = {}
	g.contact_numbers = {}
	g.enemy_identified = {}
	g.known_enemy_ships = {}
	g.target_history = {}
	g.target_hist_accum = 0.0
	g.intel_relay_until = {}
	g.contact_pulse_until = {}
	g.probes = []
	g.probe_reports = []
	g.probe_known = {}
	g.next_probe_id = 1
	g.probe_killers = []
	g.minefields = []
	g.mine_strikes = []
	g.next_mine_id = 1
	g.light_signals = []
	g.battle_intel = []
	g.initial_bearing_intel = {"cleared": true}

	# 4. VFX, trails & timed effect buffers
	g.beam_effects = []
	g.laser_head_effects = []
	g.explosion_effects = []
	g.ew_burst_effects = []
	g.shimmer_effects = []
	g.ecm_effects = []
	g.pd_effects = []
	g.flash = []
	g.escape_pods = []
	g.debris_pieces = []
	g.fx_sparks = []
	g.fx_rings = []
	g.fx_spark_cursor = 0
	g.fx_ring_cursor = 0
	g.trails = {}
	g.trail_timer = 0.0
	g.missile_trail_timer = 0.0
	g.fading_missile_trails.clear()
	if g.sim_store != null:
		g.sim_store.reset()
	g._sim_interp_alpha = 1.0
	if g.vector_vfx != null:
		g.vector_vfx.reset()
	if g.tactical_map_draw_ops != null:
		g.tactical_map_draw_ops.reset_battle_caches()

	# 5. Boarding, surrender demands, withdrawal & AI state
	g.boarding_craft = []
	g.next_craft_id = 1
	g.craft_fire_acc = 0.0
	g.demand_queued = false
	g.pending_demand = {}
	g.last_demand_t = -1000.0
	g.enemy_refusals = 0
	g.withdraw_orders = []
	g.strike_notices = []
	g.fleet_strike_orders = []
	g.ai_last_seen = {}
	g.ai_search_point = null
	g.ai_blind_cycles = 0
	g.ai_fleet_alerted = false
	g.ai_start_formation = ""
	g.ai_spread_note = ""
	g.ai_ping_answers = []
	g.ai_cooldown = 0.0
	if g.withdraw_ops != null:
		g.withdraw_ops.ai_start_strength = -1.0
	if g.strike_ops != null:
		g.strike_ops.reset_enemy_demand()
	if g.sensor_assets_ops != null:
		g.sensor_assets_ops.reset_sat_hacks()

	# 6. Command, control groups, formations, chatter & replay
	g.control_groups = {}
	g.group_leads = {}
	g.group_names = {}
	g.group_formations = {}
	g.group_formation_layouts = {}
	g.formations = {}
	g.next_formation_id = 1
	g.launch_group.clear()
	g.commander_plan = {}
	g.chatter_ammo_warned = {}
	g.chatter_hull_stage = {}
	if g.bridge_chatter != null:
		g.bridge_chatter.reset()
	if g.comms_panel != null:
		g.comms_panel.rebuild([])
	g.cycle_event_log = CycleEventLogType.new()
	g.replay_history = []
	g.replay_cycle_json_cache.clear()
	g.replay_mode = false
	g.replay_playing = false
	g.replay_time = 0.0
	g.replay_log = null
	g.replay_pan = Vector2.ZERO
	g.replay_dragging = false

	# 7. Cycle timers, accumulators, targeting modes & battle flags
	g.turn = 1
	g.cycle_t = 0.0
	g.game_time = 0.0
	g._sim_accum = 0.0
	g.state = "plan"
	g.banner = ""
	g.battle_end_pending = false
	g.stand_down_resolve_until = -1.0
	g.battle_saved = false
	g.approach_active = false
	g.approach_cycles = 0
	g.approach_prev_speed = 1.0
	g.status_refresh_accum = 0.0
	if g.audio_orchestrator != null:
		g.audio_orchestrator.reset_battle_threat_cache()
	g.event_sample_accum = 0.0
	g.cm_decision_accum = g.CM_DECISION_INTERVAL
	g.contact_update_accum = g.CONTACT_UPDATE_INTERVAL
	g.intel_pulse_accum = g.INTEL_PULSE_SCAN_INTERVAL
	g.sighting_prune_accum = 0.0
	g.blind_aiming = false
	g.probe_aiming = false
	g.fire_aiming = false
	g.board_aiming = false
	g.solo_pick = ""
	g.strike_armed_ship = ""
	g.box_pending = false
	g.box_active = false
	g.move_pending = false
	g.drag_key = ""
	g._both_cam_pan = false
	g._pod_ui_ship_id = ""
	g.gravitic_pulse_override = false
	g.swap_broadside_ordered = false
	g.clear_view_active = false
	g.replay_cleanup_done = false
	g.cam_follow = true
	g.selected_id = -1
	g.sync_launch_enabled = true
	g.pending_log_lines.clear()
	if g.terrain_ops != null:
		g.terrain_ops.reset()


static func init_terrain_for_battle(g: Control) -> void:
	if g == null:
		return
	if g.terrain_ops == null:
		g.terrain_ops = TacticalTerrainOpsType.new()
	var bd_probe := BattlespaceBackdropType.new()
	var info: Dictionary = bd_probe.resolve_context_info(g)
	var ctx_key: String = str(info.get("key", ""))
	var ctx_spec: Dictionary = info.get("spec", {}) as Dictionary
	g.terrain_ops.ensure_for_context(g, ctx_key, ctx_spec)


static func init_fleet_subsystems(g: Control) -> void:
	if g.pod_ops != null:
		g.pod_ops.reset()
		for s in g.fleet:
			g.pod_ops.init_ship_pods(s, s.get("data", {}))
	if g.lac_ops != null:
		g.lac_ops.reset()
		for s in g.fleet:
			g.lac_ops.init_ship_lacs(s, s.get("data", {}))
	g.trails = {}
	for s in g.fleet:
		g.trails[str(s["id"])] = []
	if g.sim_store != null:
		g.sim_store.reset()
		g.sim_store.sync_ship_registry(g.fleet, Callable(g, "_ship_tons"))
		g._sim_interp_alpha = 1.0


static func rebuild_spatial_grids(g: Control) -> void:
	g.spatial_grid_friendly.rebuild_from_ships(g.friendlies)
	g.spatial_grid_hostile.rebuild_from_ships(g.hostiles)


# ---------- Build 397 (Packet 04): Mid-Battle Save / Load & Atomic JSON Persistence ----------

static func _encode_val(val: Variant, ship_id_set: Dictionary, encode_ship_inline: bool = false) -> Variant:
	var t: int = typeof(val)
	if val == null:
		return null
	if t == TYPE_BOOL or t == TYPE_INT or t == TYPE_STRING or t == TYPE_STRING_NAME:
		return str(val) if t == TYPE_STRING_NAME else val
	if t == TYPE_FLOAT:
		var fv: float = float(val)
		if is_nan(fv):
			return 0.0
		if is_inf(fv):
			return {"__t": "inf", "neg": fv < 0.0}
		return fv
	if t == TYPE_VECTOR2:
		var v2: Vector2 = val as Vector2
		if not v2.is_finite():
			return {"__t": "v2_inf"}
		return {"__t": "v2", "x": v2.x, "y": v2.y}
	if t == TYPE_VECTOR2I:
		var v2i: Vector2i = val as Vector2i
		return {"__t": "v2i", "x": v2i.x, "y": v2i.y}
	if t == TYPE_COLOR:
		var col: Color = val as Color
		return {"__t": "col", "r": col.r, "g": col.g, "b": col.b, "a": col.a}
	if t == TYPE_OBJECT:
		if val is ShipDamageStateType:
			return {"__t": "dmg", "d": (val as ShipDamageStateType).to_dict()}
		return null
	if t == TYPE_PACKED_VECTOR2_ARRAY:
		var pv2: PackedVector2Array = val as PackedVector2Array
		var out_pv: Array = []
		for i in range(pv2.size()):
			var pt: Vector2 = pv2[i]
			out_pv.append([pt.x, pt.y])
		return {"__t": "pv2", "a": out_pv}
	if t == TYPE_PACKED_STRING_ARRAY or t == TYPE_PACKED_FLOAT32_ARRAY or t == TYPE_PACKED_INT32_ARRAY:
		var out_pa: Array = []
		for item in val:
			out_pa.append(_encode_val(item, ship_id_set, false))
		return out_pa
	if t == TYPE_ARRAY:
		var arr: Array = val as Array
		var out_a: Array = []
		for item in arr:
			out_a.append(_encode_val(item, ship_id_set, false))
		return out_a
	if t == TYPE_DICTIONARY:
		var d: Dictionary = val as Dictionary
		if not encode_ship_inline and d.has("id") and d.has("hull_max") and d.has("data"):
			var sid: String = str(d.get("id", ""))
			if sid != "" and ship_id_set.has(sid):
				return {"__t": "ship_ref", "id": sid}
		var out_d: Dictionary = {}
		for k in d.keys():
			var ks: String = str(k)
			if encode_ship_inline and ks == "hit_grid":
				continue
			out_d[ks] = _encode_val(d[k], ship_id_set, false)
		return out_d
	return null


static func _decode_val(val: Variant, ship_idx: Dictionary) -> Variant:
	var t: int = typeof(val)
	if val == null or t == TYPE_BOOL or t == TYPE_INT or t == TYPE_FLOAT or t == TYPE_STRING:
		return val
	if t == TYPE_ARRAY:
		var arr: Array = val as Array
		var out_a: Array = []
		for item in arr:
			out_a.append(_decode_val(item, ship_idx))
		return out_a
	if t == TYPE_DICTIONARY:
		var d: Dictionary = val as Dictionary
		if d.has("__t"):
			var tag: String = str(d.get("__t", ""))
			match tag:
				"v2":
					var vx: float = float(d.get("x", 0.0))
					var vy: float = float(d.get("y", 0.0))
					if not is_finite(vx) or not is_finite(vy):
						return Vector2.ZERO
					return Vector2(vx, vy)
				"v2_inf":
					return Vector2.INF
				"v2i":
					return Vector2i(int(d.get("x", 0)), int(d.get("y", 0)))
				"col":
					return Color(
						clampf(float(d.get("r", 1.0)), 0.0, 4.0),
						clampf(float(d.get("g", 1.0)), 0.0, 4.0),
						clampf(float(d.get("b", 1.0)), 0.0, 4.0),
						clampf(float(d.get("a", 1.0)), 0.0, 1.0)
					)
				"inf":
					return -INF if bool(d.get("neg", false)) else INF
				"dmg":
					var ds := ShipDamageStateType.new()
					var raw_dd: Variant = d.get("d", {})
					if raw_dd is Dictionary:
						ds.from_dict(raw_dd as Dictionary)
					return ds
				"pv2":
					var pv := PackedVector2Array()
					var raw_arr: Variant = d.get("a", [])
					if raw_arr is Array:
						for p_raw in (raw_arr as Array):
							if p_raw is Array and (p_raw as Array).size() >= 2:
								var pa: Array = p_raw as Array
								pv.append(Vector2(float(pa[0]), float(pa[1])))
					return pv
				"ship_ref":
					var rid: String = str(d.get("id", ""))
					if ship_idx.has(rid):
						return ship_idx[rid]
					return {}
		var out_d: Dictionary = {}
		for k in d.keys():
			out_d[str(k)] = _decode_val(d[k], ship_idx)
		return out_d
	return val


static func _restore_int_keyed_dict(raw: Variant, ship_idx: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	if not (raw is Dictionary):
		return out
	var d: Dictionary = raw as Dictionary
	for k in d.keys():
		var ks: String = str(k)
		if ks.is_valid_int():
			out[int(ks)] = _decode_val(d[k], ship_idx)
	return out


static func _battle_title(g: Control) -> String:
	var enc: Dictionary = g.active_strategic_encounter as Dictionary if g.active_strategic_encounter is Dictionary else {}
	if not enc.is_empty():
		var sys_n: String = str(enc.get("system_name", enc.get("system_id", "Contested System")))
		return "4X: %s" % sys_n
	var sc: Dictionary = g.selected_scenario as Dictionary if g.selected_scenario is Dictionary else {}
	if not sc.is_empty():
		return str(sc.get("name", "Scenario Battle"))
	return "Quick Skirmish"


static func to_dict(g: Control) -> Dictionary:
	var ship_id_set: Dictionary = {}
	var fleet_encoded: Array = []
	var f_alive: int = 0
	var h_alive: int = 0
	var friendly_ids: Array = []
	var hostile_ids: Array = []
	for s_v in (g.fleet as Array):
		var s: Dictionary = s_v as Dictionary
		var sid: String = str(s.get("id", ""))
		if sid != "":
			ship_id_set[sid] = true
	for f_v in (g.friendlies as Array):
		var f: Dictionary = f_v as Dictionary
		friendly_ids.append(str(f.get("id", "")))
		if bool(f.get("alive", false)) and not bool(f.get("withdrawn", false)):
			f_alive += 1
	for h_v in (g.hostiles as Array):
		var h: Dictionary = h_v as Dictionary
		hostile_ids.append(str(h.get("id", "")))
		if bool(h.get("alive", false)) and not bool(h.get("withdrawn", false)):
			h_alive += 1
	for s_v2 in (g.fleet as Array):
		fleet_encoded.append(_encode_val(s_v2, ship_id_set, true))

	var saved_state: String = str(g.state)
	var saved_reason: String = str(g.pause_reason)
	if saved_state == "exec":
		saved_state = "plan" if GameSettingsType.is_continuous_mode() else "pause"
		saved_reason = "Saved mid-cycle"

	var visual_rolls: Dictionary = {}
	if g.tactical_map_draw_ops != null:
		visual_rolls = (g.tactical_map_draw_ops._ship_roll_deg as Dictionary).duplicate()

	var cg_dict: Dictionary = ControlGroupsType.to_dict(g.control_groups, g.group_leads, g.group_names)
	var now_unix: int = int(Time.get_unix_time_from_system())
	var dt_d: Dictionary = Time.get_datetime_dict_from_system()
	var ts_text: String = "%04d-%02d-%02d %02d:%02d" % [
		int(dt_d.get("year", 2026)), int(dt_d.get("month", 1)), int(dt_d.get("day", 1)),
		int(dt_d.get("hour", 0)), int(dt_d.get("minute", 0)),
	]
	var enc_d: Dictionary = g.active_strategic_encounter as Dictionary if g.active_strategic_encounter is Dictionary else {}
	var summary: Dictionary = {
		"title": _battle_title(g),
		"turn": int(g.turn),
		"game_time": float(g.game_time),
		"friendly_alive": f_alive,
		"hostile_alive": h_alive,
		"friendly_total": friendly_ids.size(),
		"hostile_total": hostile_ids.size(),
		"is_strategic": not enc_d.is_empty(),
		"tactical_flow_mode": GameSettingsType.tactical_flow_mode(),
		"saved_at_unix": now_unix,
		"saved_at_text": ts_text,
	}

	var raw_payload: Dictionary = {
		"version": BATTLE_SAVE_VERSION,
		"summary": summary,
		"turn": int(g.turn),
		"cycle_t": float(g.cycle_t),
		"game_time": float(g.game_time),
		"continuous_periodic_accum": float(g._continuous_periodic_accum),
		"state": saved_state,
		"pause_reason": saved_reason,
		"sim_speed": float(g.sim_speed),
		"battle_seed": int(g.battle_seed),
		"damage_rng_seed": str(g.damage_rng.seed),
		"damage_rng_state": str(g.damage_rng.state),
		"start_range": float(g.start_range),
		"battle_stakes": str(g.battle_stakes),
		"gravitic_pulse_override": bool(g.gravitic_pulse_override),
		"battle_end_pending": bool(g.battle_end_pending),
		"stand_down_resolve_until": float(g.stand_down_resolve_until),
		"selected_scenario": _encode_val(g.selected_scenario, ship_id_set),
		"deploy": _encode_val(g.deploy, ship_id_set),
		"active_strategic_encounter": _encode_val(g.active_strategic_encounter, ship_id_set),
		"active_friendly_admiral": _encode_val(g.active_friendly_admiral, ship_id_set),
		"active_hostile_admiral": _encode_val(g.active_hostile_admiral, ship_id_set),
		"cam_pos": _encode_val(g.cam_pos, ship_id_set),
		"zoom": float(g.zoom),
		"cam_follow": bool(g.cam_follow),
		"selected_ship": str(g.selected_ship),
		"player_target_id": str(g.player_target_id),
		"sync_launch_enabled": bool(g.sync_launch_enabled),
		"fire_priority_mode": str(g.fire_priority_mode),
		"fleet": fleet_encoded,
		"friendly_ids": friendly_ids,
		"hostile_ids": hostile_ids,
		"visual_rolls": _encode_val(visual_rolls, ship_id_set),
		"missiles": _encode_val(g.missiles, ship_id_set),
		"cms": _encode_val(g.cms, ship_id_set),
		"queue": _encode_val(g.queue, ship_id_set),
		"pending_blasts": _encode_val(g.pending_blasts, ship_id_set),
		"next_id": int(g.next_id),
		"next_order_id": int(g.next_order_id),
		"next_link_id": int(g.next_link_id),
		"link_groups": _encode_val(g.link_groups, ship_id_set),
		"hit_damage_sum": float(g.hit_damage_sum),
		"hit_damage_count": int(g.hit_damage_count),
		"battle_telemetry": _encode_val(g.battle_telemetry, ship_id_set),
		"contacts": g.contact_manager.to_dict() if g.contact_manager != null else {},
		"pings": _encode_val(g.pings, ship_id_set),
		"ping_holds": _encode_val(g.ping_holds, ship_id_set),
		"sensor_holds": _encode_val(g.sensor_holds, ship_id_set),
		"sightings": _encode_val(g.sightings, ship_id_set),
		"sighting_events": _encode_val(g.sighting_events, ship_id_set),
		"spotted_ship_ids": _encode_val(g.spotted_ship_ids, ship_id_set),
		"identified_contacts": _encode_val(g.identified_contacts, ship_id_set),
		"contact_numbers": _encode_val(g.contact_numbers, ship_id_set),
		"enemy_identified": _encode_val(g.enemy_identified, ship_id_set),
		"known_enemy_ships": _encode_val(g.known_enemy_ships, ship_id_set),
		"target_history": _encode_val(g.target_history, ship_id_set),
		"target_hist_accum": float(g.target_hist_accum),
		"intel_relay_until": _encode_val(g.intel_relay_until, ship_id_set),
		"contact_pulse_until": _encode_val(g.contact_pulse_until, ship_id_set),
		"probes": _encode_val(g.probes, ship_id_set),
		"probe_reports": _encode_val(g.probe_reports, ship_id_set),
		"probe_known": _encode_val(g.probe_known, ship_id_set),
		"next_probe_id": int(g.next_probe_id),
		"probe_killers": _encode_val(g.probe_killers, ship_id_set),
		"minefields": _encode_val(g.minefields, ship_id_set),
		"mine_strikes": _encode_val(g.mine_strikes, ship_id_set),
		"next_mine_id": int(g.next_mine_id),
		"light_signals": _encode_val(g.light_signals, ship_id_set),
		"battle_intel": _encode_val(g.battle_intel, ship_id_set),
		"initial_bearing_intel": _encode_val(g.initial_bearing_intel, ship_id_set),
		"boarding_craft": _encode_val(g.boarding_craft, ship_id_set),
		"next_craft_id": int(g.next_craft_id),
		"craft_fire_acc": float(g.craft_fire_acc),
		"demand_queued": bool(g.demand_queued),
		"pending_demand": _encode_val(g.pending_demand, ship_id_set),
		"last_demand_t": float(g.last_demand_t),
		"enemy_refusals": int(g.enemy_refusals),
		"withdraw_orders": _encode_val(g.withdraw_orders, ship_id_set),
		"strike_notices": _encode_val(g.strike_notices, ship_id_set),
		"fleet_strike_orders": _encode_val(g.fleet_strike_orders, ship_id_set),
		"ai_last_seen": _encode_val(g.ai_last_seen, ship_id_set),
		"ai_search_point": _encode_val(g.ai_search_point, ship_id_set),
		"ai_blind_cycles": int(g.ai_blind_cycles),
		"ai_fleet_alerted": bool(g.ai_fleet_alerted),
		"ai_start_formation": str(g.ai_start_formation),
		"ai_spread_note": str(g.ai_spread_note),
		"ai_ping_answers": _encode_val(g.ai_ping_answers, ship_id_set),
		"ai_cooldown": float(g.ai_cooldown),
		"commander_plan": _encode_val(g.commander_plan, ship_id_set),
		"withdraw_ai_start_strength": float(g.withdraw_ops.ai_start_strength) if g.withdraw_ops != null else -1.0,
		"strike_enemy_pending_demand": _encode_val(g.strike_ops.enemy_pending_demand, ship_id_set) if g.strike_ops != null else {},
		"strike_last_enemy_demand_t": float(g.strike_ops.last_enemy_demand_t) if g.strike_ops != null else -1000.0,
		"sat_hacks": _encode_val(g.sensor_assets_ops.pending_sat_hacks, ship_id_set) if g.sensor_assets_ops != null else [],
		"control_groups": _encode_val(cg_dict, ship_id_set),
		"group_formations": _encode_val(g.group_formations, ship_id_set),
		"group_formation_layouts": _encode_val(g.group_formation_layouts, ship_id_set),
		"formations": _encode_val(g.formations, ship_id_set),
		"next_formation_id": int(g.next_formation_id),
		"launch_group": _encode_val(g.launch_group, ship_id_set),
		"trails": _encode_val(g.trails, ship_id_set),
		"trail_timer": float(g.trail_timer),
		"missile_trail_timer": float(g.missile_trail_timer),
		"chatter_ammo_warned": _encode_val(g.chatter_ammo_warned, ship_id_set),
		"chatter_hull_stage": _encode_val(g.chatter_hull_stage, ship_id_set),
		"bridge_chatter": _encode_val(g.bridge_chatter.to_dict(), ship_id_set) if g.bridge_chatter != null else {},
		"pod_ops": _encode_val(g.pod_ops.to_dict(), ship_id_set) if g.pod_ops != null else {},
		"lac_ops": _encode_val(g.lac_ops.to_dict(), ship_id_set) if g.lac_ops != null else {},
		"scenario_rt": _encode_val(g.scenario_rt.to_dict(), ship_id_set) if g.scenario_rt != null else {},
		"cm_decision_accum": float(g.cm_decision_accum),
		"contact_update_accum": float(g.contact_update_accum),
		"intel_pulse_accum": float(g.intel_pulse_accum),
		"sighting_prune_accum": float(g.sighting_prune_accum),
		"event_sample_accum": float(g.event_sample_accum),
	}
	return raw_payload


static func from_dict(g: Control, data: Dictionary) -> Dictionary:
	if data.is_empty():
		return {"ok": false, "error": "Save data is empty."}
	var ver: int = int(data.get("version", 0))
	if ver < 1 or ver > BATTLE_SAVE_VERSION:
		return {"ok": false, "error": "Incompatible battle save version (%d)." % ver}
	var raw_fleet: Variant = data.get("fleet", [])
	if not (raw_fleet is Array) or (raw_fleet as Array).is_empty():
		return {"ok": false, "error": "Battle save contains no ships."}

	reset_host(g)
	g.selected_scenario = _decode_val(data.get("selected_scenario", {}), {}) as Dictionary
	g.deploy = _decode_val(data.get("deploy", {}), {}) as Dictionary
	g.active_strategic_encounter = _decode_val(data.get("active_strategic_encounter", {}), {}) as Dictionary
	g.active_friendly_admiral = _decode_val(data.get("active_friendly_admiral", {}), {}) as Dictionary
	g.active_hostile_admiral = _decode_val(data.get("active_hostile_admiral", {}), {}) as Dictionary
	g.start_range = clampf(float(data.get("start_range", g.DEFAULT_START_RANGE)), 20.0, 2000.0)
	g.battle_stakes = str(data.get("battle_stakes", "ordinary"))
	g.gravitic_pulse_override = bool(data.get("gravitic_pulse_override", false))
	if g.gravitic_pulse_check != null:
		g.gravitic_pulse_check.button_pressed = g.gravitic_pulse_override

	# 1. Restore all ships inline and build live ship_index + friendly/hostile views
	g.fleet = []
	g.friendlies = []
	g.hostiles = []
	g.ship_index = {}
	var empty_idx: Dictionary = {}
	for raw_s in (raw_fleet as Array):
		if not (raw_s is Dictionary):
			continue
		var s: Dictionary = _decode_val(raw_s, empty_idx) as Dictionary
		var hmax: int = maxi(1, int(s.get("hull_max", 100)))
		s["hull_max"] = hmax
		s["hull"] = clampi(int(s.get("hull", hmax)), 0, hmax)
		s["magazine"] = maxi(0, int(s.get("magazine", 0)))
		s["magazine_max"] = maxi(0, int(s.get("magazine_max", int(s["magazine"]))))
		s["cm_magazine"] = maxi(0, int(s.get("cm_magazine", 0)))
		s["cm_magazine_max"] = maxi(0, int(s.get("cm_magazine_max", int(s["cm_magazine"]))))
		s["stamina"] = clampf(float(s.get("stamina", 100.0)), 0.0, 100.0)
		s["plan_thrust"] = clampf(float(s.get("plan_thrust", 0.0)), 0.0, 1.0)
		s["wedge_roll_left"] = maxf(0.0, float(s.get("wedge_roll_left", 0.0)))
		var sp_v: Vector2 = s.get("pos", Vector2.ZERO) as Vector2 if s.get("pos", Vector2.ZERO) is Vector2 else Vector2.ZERO
		var sv_v: Vector2 = s.get("vel", Vector2.ZERO) as Vector2 if s.get("vel", Vector2.ZERO) is Vector2 else Vector2.ZERO
		s["pos"] = sp_v if sp_v.is_finite() else Vector2.ZERO
		s["vel"] = sv_v if sv_v.is_finite() else Vector2.ZERO
		var fac_f: float = float(s.get("facing", 0.0))
		var pfac_f: float = float(s.get("plan_facing", fac_f))
		s["facing"] = fac_f if is_finite(fac_f) else 0.0
		s["plan_facing"] = pfac_f if is_finite(pfac_f) else 0.0
		s["hit_grid"] = g._load_hit_grid_object(s.get("data", {}) as Dictionary)
		var sid: String = str(s.get("id", ""))
		g.fleet.append(s)
		if sid != "":
			g.ship_index[sid] = s
	if g.fleet.is_empty():
		return {"ok": false, "error": "Failed to restore any ships from battle save."}

	var f_ids: Array = data.get("friendly_ids", []) as Array if data.get("friendly_ids", []) is Array else []
	var h_ids: Array = data.get("hostile_ids", []) as Array if data.get("hostile_ids", []) is Array else []
	var placed: Dictionary = {}
	for fid_v in f_ids:
		var fid_s: String = str(fid_v)
		if g.ship_index.has(fid_s) and not placed.has(fid_s):
			g.friendlies.append(g.ship_index[fid_s])
			placed[fid_s] = true
	for hid_v in h_ids:
		var hid_s: String = str(hid_v)
		if g.ship_index.has(hid_s) and not placed.has(hid_s):
			g.hostiles.append(g.ship_index[hid_s])
			placed[hid_s] = true
	for s_rem_v in g.fleet:
		var s_rem: Dictionary = s_rem_v as Dictionary
		var rsid: String = str(s_rem.get("id", ""))
		if placed.has(rsid):
			continue
		if str(s_rem.get("side", "friendly")) == "hostile":
			g.hostiles.append(s_rem)
		else:
			g.friendlies.append(s_rem)

	# 2. Decode all ship-referencing arrays & dictionaries with live g.ship_index
	var si: Dictionary = g.ship_index
	g.missiles = _decode_val(data.get("missiles", []), si) as Array
	g.salvo_index.clear()
	for m_v in g.missiles:
		if m_v is Dictionary:
			var md: Dictionary = m_v as Dictionary
			if md.has("id"):
				g.salvo_index[int(md["id"])] = md
	g.cms = _decode_val(data.get("cms", []), si) as Array
	g.queue = _decode_val(data.get("queue", []), si) as Array
	g.pending_blasts = _decode_val(data.get("pending_blasts", []), si) as Array
	g.next_id = maxi(1, int(data.get("next_id", 1)))
	g.next_order_id = maxi(1, int(data.get("next_order_id", 1)))
	g.next_link_id = maxi(1, int(data.get("next_link_id", 1)))
	g.link_groups = _restore_int_keyed_dict(data.get("link_groups", {}), si)
	g.hit_damage_sum = maxf(0.0, float(data.get("hit_damage_sum", 0.0)))
	g.hit_damage_count = maxi(0, int(data.get("hit_damage_count", 0)))
	g.battle_telemetry = _decode_val(data.get("battle_telemetry", {}), si) as Dictionary

	if g.contact_manager != null and data.get("contacts", {}) is Dictionary:
		g.contact_manager.from_dict(data.get("contacts", {}) as Dictionary)
	g.pings = _decode_val(data.get("pings", []), si) as Array
	g.ping_holds = _decode_val(data.get("ping_holds", {"friendly": {}, "hostile": {}}), si) as Dictionary
	g.sensor_holds = _decode_val(data.get("sensor_holds", {"friendly": {}, "hostile": {}}), si) as Dictionary
	g.sightings = _decode_val(data.get("sightings", {"friendly": {}, "hostile": {}}), si) as Dictionary
	g.sighting_events = _decode_val(data.get("sighting_events", []), si) as Array
	g.spotted_ship_ids = _decode_val(data.get("spotted_ship_ids", {"friendly": {}, "hostile": {}}), si) as Dictionary
	g.identified_contacts = _decode_val(data.get("identified_contacts", {}), si) as Dictionary
	g.contact_numbers = _decode_val(data.get("contact_numbers", {}), si) as Dictionary
	g.enemy_identified = _decode_val(data.get("enemy_identified", {}), si) as Dictionary
	g.known_enemy_ships = _decode_val(data.get("known_enemy_ships", {}), si) as Dictionary
	g.target_history = _decode_val(data.get("target_history", {}), si) as Dictionary
	g.target_hist_accum = clampf(float(data.get("target_hist_accum", 0.0)), 0.0, 10.0)
	g.intel_relay_until = _decode_val(data.get("intel_relay_until", {}), si) as Dictionary
	g.contact_pulse_until = _decode_val(data.get("contact_pulse_until", {}), si) as Dictionary
	g.probes = _decode_val(data.get("probes", []), si) as Array
	g.probe_reports = _decode_val(data.get("probe_reports", []), si) as Array
	g.probe_known = _decode_val(data.get("probe_known", {}), si) as Dictionary
	g.next_probe_id = maxi(1, int(data.get("next_probe_id", 1)))
	g.probe_killers = _decode_val(data.get("probe_killers", []), si) as Array
	g.minefields = _decode_val(data.get("minefields", []), si) as Array
	g.mine_strikes = _decode_val(data.get("mine_strikes", []), si) as Array
	g.next_mine_id = maxi(1, int(data.get("next_mine_id", 1)))
	g.light_signals = _decode_val(data.get("light_signals", []), si) as Array
	g.battle_intel = _decode_val(data.get("battle_intel", []), si) as Array
	g.initial_bearing_intel = _decode_val(data.get("initial_bearing_intel", {"cleared": true}), si) as Dictionary

	g.boarding_craft = _decode_val(data.get("boarding_craft", []), si) as Array
	g.next_craft_id = maxi(1, int(data.get("next_craft_id", 1)))
	g.craft_fire_acc = clampf(float(data.get("craft_fire_acc", 0.0)), 0.0, 10.0)
	g.demand_queued = bool(data.get("demand_queued", false))
	g.pending_demand = _decode_val(data.get("pending_demand", {}), si) as Dictionary
	g.last_demand_t = float(data.get("last_demand_t", -1000.0))
	g.enemy_refusals = maxi(0, int(data.get("enemy_refusals", 0)))
	g.withdraw_orders = _decode_val(data.get("withdraw_orders", []), si) as Array
	g.strike_notices = _decode_val(data.get("strike_notices", []), si) as Array
	g.fleet_strike_orders = _decode_val(data.get("fleet_strike_orders", []), si) as Array
	g.ai_last_seen = _decode_val(data.get("ai_last_seen", {}), si) as Dictionary
	g.ai_search_point = _decode_val(data.get("ai_search_point", null), si)
	g.ai_blind_cycles = maxi(0, int(data.get("ai_blind_cycles", 0)))
	g.ai_fleet_alerted = bool(data.get("ai_fleet_alerted", false))
	g.ai_start_formation = str(data.get("ai_start_formation", ""))
	g.ai_spread_note = str(data.get("ai_spread_note", ""))
	g.ai_ping_answers = _decode_val(data.get("ai_ping_answers", []), si) as Array
	g.ai_cooldown = maxf(0.0, float(data.get("ai_cooldown", 0.0)))
	g.commander_plan = _decode_val(data.get("commander_plan", {}), si) as Dictionary
	if g.withdraw_ops != null:
		g.withdraw_ops.ai_start_strength = float(data.get("withdraw_ai_start_strength", -1.0))
	if g.strike_ops != null:
		g.strike_ops.enemy_pending_demand = _decode_val(data.get("strike_enemy_demand", data.get("strike_enemy_pending_demand", {})), si) as Dictionary
		g.strike_ops.last_enemy_demand_t = float(data.get("strike_last_enemy_demand_t", -1000.0))
	if g.sensor_assets_ops != null:
		g.sensor_assets_ops.pending_sat_hacks = _decode_val(data.get("sat_hacks", []), si) as Array

	var cg_raw: Variant = data.get("control_groups", {})
	if cg_raw is Dictionary:
		var cg_res: Dictionary = ControlGroupsType.from_dict(cg_raw as Dictionary)
		g.control_groups = cg_res.get("groups", {}) as Dictionary
		g.group_leads = cg_res.get("leads", {}) as Dictionary
		g.group_names = cg_res.get("names", {}) as Dictionary
	g.group_formations = _restore_int_keyed_dict(data.get("group_formations", {}), si)
	g.group_formation_layouts = _restore_int_keyed_dict(data.get("group_formation_layouts", {}), si)
	g.formations = _restore_int_keyed_dict(data.get("formations", {}), si)
	g.next_formation_id = maxi(1, int(data.get("next_formation_id", 1)))
	g.launch_group = _decode_val(data.get("launch_group", []), si) as Array
	g.trails = _decode_val(data.get("trails", {}), si) as Dictionary
	g.trail_timer = clampf(float(data.get("trail_timer", 0.0)), 0.0, 10.0)
	g.missile_trail_timer = clampf(float(data.get("missile_trail_timer", 0.0)), 0.0, 10.0)
	g.chatter_ammo_warned = _decode_val(data.get("chatter_ammo_warned", {}), si) as Dictionary
	g.chatter_hull_stage = _decode_val(data.get("chatter_hull_stage", {}), si) as Dictionary
	if g.bridge_chatter != null and data.get("bridge_chatter", {}) is Dictionary:
		g.bridge_chatter.from_dict(_decode_val(data.get("bridge_chatter", {}), si) as Dictionary)
	if g.pod_ops != null and data.get("pod_ops", {}) is Dictionary:
		g.pod_ops.from_dict(_decode_val(data.get("pod_ops", {}), si) as Dictionary)
	if g.lac_ops != null and data.get("lac_ops", {}) is Dictionary:
		g.lac_ops.from_dict(_decode_val(data.get("lac_ops", {}), si) as Dictionary)
	if g.scenario_rt != null and data.get("scenario_rt", {}) is Dictionary:
		g.scenario_rt.from_dict(_decode_val(data.get("scenario_rt", {}), si) as Dictionary)

	g.turn = maxi(1, int(data.get("turn", 1)))
	g.cycle_t = clampf(float(data.get("cycle_t", 0.0)), 0.0, float(g.CYCLE_SECONDS))
	g.game_time = maxf(0.0, float(data.get("game_time", 0.0)))
	g._sim_accum = 0.0
	g._continuous_periodic_accum = clampf(float(data.get("continuous_periodic_accum", 0.0)), 0.0, float(g.CYCLE_SECONDS))
	g.sim_speed = clampf(float(data.get("sim_speed", 1.0)), 0.5, 8.0)
	g.battle_end_pending = bool(data.get("battle_end_pending", false))
	g.stand_down_resolve_until = float(data.get("stand_down_resolve_until", -1.0))
	g.cm_decision_accum = clampf(float(data.get("cm_decision_accum", g.CM_DECISION_INTERVAL)), 0.0, 10.0)
	g.contact_update_accum = clampf(float(data.get("contact_update_accum", g.CONTACT_UPDATE_INTERVAL)), 0.0, 10.0)
	g.intel_pulse_accum = clampf(float(data.get("intel_pulse_accum", g.INTEL_PULSE_SCAN_INTERVAL)), 0.0, 10.0)
	g.sighting_prune_accum = clampf(float(data.get("sighting_prune_accum", 0.0)), 0.0, 10.0)
	g.event_sample_accum = clampf(float(data.get("event_sample_accum", 0.0)), 0.0, 10.0)

	var b_seed: int = int(data.get("battle_seed", 19050001))
	g.seed_battle_rng(b_seed)
	var d_seed_str: String = str(data.get("damage_rng_seed", ""))
	var d_state_str: String = str(data.get("damage_rng_state", ""))
	if d_seed_str.is_valid_int():
		g.damage_rng.seed = int(d_seed_str)
	if d_state_str.is_valid_int():
		g.damage_rng.state = int(d_state_str)

	var cpos_v: Variant = _decode_val(data.get("cam_pos", Vector2.ZERO), si)
	g.cam_pos = cpos_v as Vector2 if (cpos_v is Vector2 and (cpos_v as Vector2).is_finite()) else Vector2.ZERO
	g.zoom = clampf(float(data.get("zoom", 1.0)), float(g.ZOOM_MIN), float(g.ZOOM_MAX))
	g._zoom_target = -1.0
	g.cam_follow = bool(data.get("cam_follow", false))
	g.selected_ship = str(data.get("selected_ship", ""))
	if g.selected_ship == "" or not g.ship_index.has(g.selected_ship):
		var fl: Dictionary = g._flagship()
		g.selected_ship = str(fl.get("id", ""))
	g.player_target_id = str(data.get("player_target_id", ""))
	g.sync_launch_enabled = bool(data.get("sync_launch_enabled", true))
	g.fire_priority_mode = str(data.get("fire_priority_mode", "balanced"))

	if g.tactical_map_draw_ops != null:
		var vr: Variant = _decode_val(data.get("visual_rolls", {}), si)
		if vr is Dictionary:
			g.tactical_map_draw_ops._ship_roll_deg = (vr as Dictionary).duplicate()
		g.tactical_map_draw_ops._last_roll_game_time = g.game_time

	var req_state: String = str(data.get("state", "plan"))
	if req_state == "plan":
		g.state = "plan"
		g.pause_reason = str(data.get("pause_reason", ""))
	elif req_state == "pause":
		g.state = "pause"
		g.pause_reason = str(data.get("pause_reason", "Battle loaded"))
	elif GameSettingsType.is_continuous_mode():
		g.state = "plan"
		g.pause_reason = "Battle loaded"
	else:
		g.state = "pause"
		g.pause_reason = "Battle loaded"

	rebuild_spatial_grids(g)
	if g.sim_store != null:
		g.sim_store.reset()
		g.sim_store.sync_ship_registry(g.fleet, Callable(g, "_ship_tons"))
		g.sim_store.snap_prev_to_current(g.fleet, g.missiles, g.cms, g.pod_ops)
		g._sim_interp_alpha = 1.0
	init_terrain_for_battle(g)
	if g.cycle_event_log != null:
		g.cycle_event_log.begin(g.turn, g.game_time, g._battle_snapshot(), g.CYCLE_SECONDS)
	g._prewarm_fleet_3d_models(g.fleet)
	g._sync_speed_buttons()
	g._sync_launch_spin(g._current_launch_capacity(), g.launch_spin_auto_full)
	if g.time_slider != null:
		g.time_slider.value = g.cycle_t
	g._update_status()
	g._refresh_tactical_radar()
	g.queue_redraw()
	var sum_d: Dictionary = data.get("summary", {}) as Dictionary if data.get("summary", {}) is Dictionary else {}
	return {
		"ok": true,
		"error": "",
		"summary": "%s — Turn %d (%.1fs)" % [str(sum_d.get("title", _battle_title(g))), g.turn, g.game_time],
	}


static func save_to_disk(g: Control) -> Dictionary:
	var payload: Dictionary = to_dict(g)
	var text: String = JSON.stringify(payload)
	var tmp_f: FileAccess = FileAccess.open(BATTLE_SAVE_TMP_PATH, FileAccess.WRITE)
	if tmp_f == null:
		return {"ok": false, "error": "Could not write temporary battle save file."}
	tmp_f.store_string(text)
	tmp_f.close()
	var abs_save: String = ProjectSettings.globalize_path(BATTLE_SAVE_PATH)
	var abs_tmp: String = ProjectSettings.globalize_path(BATTLE_SAVE_TMP_PATH)
	var abs_bak: String = ProjectSettings.globalize_path(BATTLE_SAVE_BAK_PATH)
	if FileAccess.file_exists(BATTLE_SAVE_PATH):
		if FileAccess.file_exists(BATTLE_SAVE_BAK_PATH):
			DirAccess.remove_absolute(abs_bak)
		DirAccess.copy_absolute(abs_save, abs_bak)
	var err: int = DirAccess.rename_absolute(abs_tmp, abs_save)
	if err != OK:
		return {"ok": false, "error": "Failed to finalize battle save file (err %d)." % err}
	var sum_d: Dictionary = payload.get("summary", {}) as Dictionary
	return {
		"ok": true,
		"error": "",
		"summary": "%s — Turn %d (%.1fs)" % [str(sum_d.get("title", "Battle")), int(sum_d.get("turn", 1)), float(sum_d.get("game_time", 0.0))],
	}


static func _try_read_json_file(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var txt: String = f.get_as_text()
	f.close()
	if txt.strip_edges() == "":
		return null
	return JSON.parse_string(txt)


static func load_from_disk(g: Control) -> Dictionary:
	var parsed: Variant = _try_read_json_file(BATTLE_SAVE_PATH)
	var used_bak: bool = false
	if not (parsed is Dictionary):
		parsed = _try_read_json_file(BATTLE_SAVE_BAK_PATH)
		used_bak = (parsed is Dictionary)
	if not (parsed is Dictionary):
		return {"ok": false, "error": "No valid mid-battle save found on disk."}
	var res: Dictionary = from_dict(g, parsed as Dictionary)
	res["used_backup"] = used_bak
	return res


static func save_summary() -> Dictionary:
	var parsed: Variant = _try_read_json_file(BATTLE_SAVE_PATH)
	if not (parsed is Dictionary):
		parsed = _try_read_json_file(BATTLE_SAVE_BAK_PATH)
	if not (parsed is Dictionary):
		return {}
	var d: Dictionary = parsed as Dictionary
	var ver: int = int(d.get("version", 0))
	if ver < 1 or ver > BATTLE_SAVE_VERSION:
		return {}
	var sum_v: Variant = d.get("summary", {})
	if sum_v is Dictionary and not (sum_v as Dictionary).is_empty():
		return (sum_v as Dictionary).duplicate()
	return {}


static func has_battle_save() -> bool:
	return not save_summary().is_empty()
