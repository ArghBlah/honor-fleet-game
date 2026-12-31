# Build 235: Canonical BattleState lifecycle & reset manager for scripts/playtest.gd.
# Centralizes all ~95 battle-scoped mutable fields, spatial grids, tick caches, and subsystem
# resets into one single source of truth so battle restarts and 4X-to-tactical handoffs
# can never leak stale state across engagements.
class_name BattleState
extends RefCounted

const CycleEventLogType = preload("res://scripts/replay/cycle_event_log.gd")
const TacticalTerrainOpsType = preload("res://scripts/ui/tactical_terrain_ops.gd")
const BattlespaceBackdropType = preload("res://scripts/ui/battlespace_backdrop.gd")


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
	if g.vector_vfx != null:
		g.vector_vfx.reset()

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
	g._audio_threat_accum = 0.0
	g._cached_live_msl_n = 0
	g._cached_threat_close = false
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


static func rebuild_spatial_grids(g: Control) -> void:
	g.spatial_grid_friendly.rebuild_from_ships(g.friendlies)
	g.spatial_grid_hostile.rebuild_from_ships(g.hostiles)
