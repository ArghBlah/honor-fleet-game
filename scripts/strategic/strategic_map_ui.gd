# Build 108/109 (Slices 1-2): Interactive 2D Vector Galaxy Map & Strategic Command HUD.
# Renders the 30-system Honorverse star map, wormhole junction, hyper-lanes, shipyards,
# moving task forces, multi-hop route plotting, pausable real-time clock, Bureau Drawer
# (BuPers, BuShips, BuLog, BuRes, Budget), and Command Battle vs. Auto-Resolve bridge.
class_name StrategicMapUI
extends Control

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const BureauDrawerType = preload("res://scripts/strategic/ui/bureau_drawer.gd")
const StrategicIconsType = preload("res://scripts/strategic/ui/strategic_icons.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const BuShipsType = preload("res://scripts/strategic/buships_system.gd")
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const BuResType = preload("res://scripts/strategic/bures_system.gd")
const BudgetLedgerType = preload("res://scripts/strategic/budget_ledger.gd")
const FleetSyncType = preload("res://scripts/strategic/fleet_sync.gd")
const FrontierOpsType = preload("res://scripts/strategic/frontier_ops.gd")
const PirateOpsType = preload("res://scripts/strategic/pirate_ops.gd")
const LogisticsConvoysType = preload("res://scripts/strategic/logistics_convoys.gd")
const OniSystemType = preload("res://scripts/strategic/oni_system.gd")
const ConquestSystemType = preload("res://scripts/strategic/conquest_system.gd")
const MinorPolitiesType = preload("res://scripts/strategic/minor_polities.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const SettingsOverlayType = preload("res://scripts/ui/settings_overlay.gd")
const GlossaryOverlayType = preload("res://scripts/ui/glossary_overlay.gd")
const UiAudioType = preload("res://scripts/audio/ui_audio.gd")
const SaveBrowserOverlayType = preload("res://scripts/ui/save_browser_overlay.gd")
const PauseMenuOverlayType = preload("res://scripts/ui/pause_menu_overlay.gd")
const FloatingPanelType = preload("res://scripts/ui/floating_panel.gd")
const ShipDossierModalType = preload("res://scripts/strategic/ui/ship_dossier_modal.gd")
const VictoryModalType = preload("res://scripts/strategic/ui/victory_modal.gd")
const FleetOpsType = preload("res://scripts/strategic/fleet_ops.gd")
const FleetOrgModalType = preload("res://scripts/strategic/ui/fleet_org_modal.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const MilspecPanelType = preload("res://scripts/ui/milspec_panel.gd")
const DispatchBubbleBarType = preload("res://scripts/strategic/ui/dispatch_bubble_bar.gd")
const QuickConvoyModalType = preload("res://scripts/strategic/ui/quick_convoy_modal.gd")
const StarSystemViewType = preload("res://scripts/strategic/ui/star_system_view.gd")
const SystemOrreryDataType = preload("res://scripts/strategic/system_orrery_data.gd")
const SensorNetSystemType = preload("res://scripts/strategic/sensor_net_system.gd")
const FogOfWarType = preload("res://scripts/strategic/fog_of_war.gd")
const InSystemMovementType = preload("res://scripts/strategic/in_system_movement.gd")
const TradeLanesType = preload("res://scripts/strategic/trade_lanes.gd")
const FlashpointOpsType = preload("res://scripts/strategic/flashpoint_ops.gd")
const GalacticEventsType = preload("res://scripts/strategic/galactic_events.gd")
const PatrolOpsType = preload("res://scripts/strategic/patrol_ops.gd")
const CicPagedListType = preload("res://scripts/ui/cic_paged_list.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const PortraitLibraryType = preload("res://scripts/ui/portrait_library.gd")
const PortraitFrameType = preload("res://scripts/ui/portrait_frame.gd")
const BattleDossierType = preload("res://scripts/strategic/battle_dossier.gd")
const BattleDossierPanelType = preload("res://scripts/strategic/ui/battle_dossier_panel.gd")
const CommandCycleType = preload("res://scripts/strategic/command_cycle.gd")
const CycleBriefingModalType = preload("res://scripts/strategic/ui/cycle_briefing_modal.gd")
const AutonomousDetachmentsType = preload("res://scripts/strategic/autonomous_detachments.gd")
const GalaxyMapGeometryType = preload("res://scripts/strategic/galaxy_map_geometry.gd")
const MonopoleSystemType = preload("res://scripts/strategic/monopole_system.gd")
const GunboatDiplomacyType = preload("res://scripts/strategic/gunboat_diplomacy.gd")
const FleetShipRowType = preload("res://scripts/strategic/ui/fleet_ship_row.gd")
const RichTooltipPanelType = preload("res://scripts/ui/rich_tooltip_panel.gd")
const AdmiraltyOutlinerType = preload("res://scripts/strategic/ui/admiralty_outliner.gd")
const CommissionOrdersModalType = preload("res://scripts/strategic/ui/commission_orders_modal.gd")
const FirstCommandAdvisorType = preload("res://scripts/strategic/ui/first_command_advisor.gd")
const GALAXY_BACKDROP_SHADER = preload("res://shaders/galaxy_backdrop.gdshader")

const FAST_HEAVY_INTERVAL := 0.28
const GALAXY_ZOOM_MIN := 0.34
const GALAXY_ZOOM_MAX := 4.10
const ORRERY_PREVIEW_START := 1.45
const ORRERY_HANDOFF_ZOOM := 3.55
const GALAXY_BASE_DAYS_PER_SEC := 0.50
const ORRERY_BASE_DAYS_PER_SEC := 0.25
const SPEED_STEPS: Array[float] = [0.5, 1.0, 2.0, 4.0]
const DIVE_DURATION := 0.45

signal command_battle_requested(encounter: Dictionary)
signal main_menu_requested()
signal quick_tactical_requested()
signal settings_requested()
signal pause_menu_requested()

var state: StrategicStateType
var cam_world := Vector2.ZERO
var map_zoom := 1.0
var target_map_zoom := 1.0
var drag_panning := false
var drag_start_mouse := Vector2.ZERO
var drag_start_cam := Vector2.ZERO
var _box_selecting := false
var _box_start := Vector2.ZERO
var _box_end := Vector2.ZERO
# Build 401 (Packet 08): GPU barred-spiral galaxy shader, build/commission pulses & 0.35s battle star-zoom.
var _galaxy_bg_vp: SubViewport = null
var _galaxy_bg_tex_rect: TextureRect = null
var _galaxy_bg_rect: ColorRect = null
var _galaxy_bg_mat: ShaderMaterial = null
var _last_galaxy_bg_sig: String = ""
var _last_galaxy_vp_size := Vector2i.ZERO
var _strategic_map_pulses: Array = []
var _pulse_seen_forts: Dictionary = {}
var _pulse_seen_yards: Dictionary = {}
var _pulse_seen_jobs: Dictionary = {}
var _pulse_tracker_init: bool = false
var _battle_dive_active: bool = false
var _battle_dive_t: float = 0.0
const BATTLE_DIVE_DUR: float = 0.35
var _battle_dive_enc: Dictionary = {}
var _battle_dive_start_cam := Vector2.ZERO
var _battle_dive_start_zoom: float = 1.0
var _battle_dive_target_cam := Vector2.ZERO
var _box_additive := false
var _rmb_click_down := false
var _rmb_press_shift := false
var _both_cam_pan := false
var hover_sys_id := ""
var hover_fleet_id := ""
var selected_sys_id := ""
var selected_fleet_id := ""
var _quest_charm_rects: Dictionary = {}
var _hover_quest_charm_sid: String = ""
var _flashpoint_charm_rect: Rect2 = Rect2()
var _hover_flashpoint_charm: bool = false
var sync_selected_ids: Array = []
var sim_paused := true
var sim_speed := 1.0          # Playback speed multiplier (1x = 0.50 d/s Galaxy, 0.25 d/s Orrery)
var anim_t := 0.0
var ui_anim_t: float = 0.0
var star_dots: Array = []
var _galaxy_parallax_stars: Array = []
var _neb_a_tex: GradientTexture2D
var _neb_b_tex: GradientTexture2D
var _dust_c_tex: GradientTexture2D
var _dust_d_tex: GradientTexture2D
var _galaxy_core_tex: GradientTexture2D
var _bloom_tex_cache: Dictionary = {}
var _territory_cache: Dictionary = {}
var _territory_cache_sig: String = ""
var _pending_initial_fit: bool = false
var _cam_target_world := Vector2.ZERO
var _cam_pan_lerping: bool = false
var _cam_pan_vel := Vector2.ZERO
var show_cic_grid := true
# Build 322: 0.45s Galaxy <-> Orrery Zoom-Dive Transition state
var _dive_active: bool = false
var _dive_dir: int = 1
var _dive_t: float = 0.0
var _dive_sys_id: String = ""
var _dive_start_cam := Vector2.ZERO
var _dive_start_zoom: float = 1.0
var _dive_end_zoom: float = 1.0
var _pre_dive_zoom: float = 1.0
var _dive_orrery_ready: bool = false
var _dive_bloom_alpha: float = 0.0
var _dive_bloom_pos := Vector2.ZERO
var _dive_bloom_color := Color(1.0, 0.92, 0.72, 1.0)
var _galaxy_dive_fade: float = 1.0
var _dive_fx_overlay: Control = null
var _dive_bloom_tex: GradientTexture2D = null
# Build 322: Smart Auto-Slow / Soft-Pause corner callout
var auto_slow_panel: MilspecPanelType = null
var _auto_slow_hdr_lbl: Label = null
var _auto_slow_body_lbl: Label = null
var _auto_slow_focus_btn: Button = null
var _auto_slow_sys_id: String = ""
var _auto_slow_timer: float = 0.0
var _auto_slow_is_soft_pause: bool = false
var _hover_world_pos: Vector2 = Vector2.ZERO
var fleet_drawer_open := false
var _ctx_target_kind := ""
var _ctx_target_id := ""
var _ctx_sys_id := ""
var _ctx_fleet_id := ""
var _ctx_poi_info: Dictionary = {}
var system_view_active := false
var system_view_sys_id := ""
var _zoom_in_star_notches := 0
var _zoom_anchor_screen := Vector2.ZERO
var _zoom_anchor_world := Vector2.ZERO
var _zoom_anchor_active := false
var _auto_enter_sys_id := ""
var _preview_sys_id := ""
var _preview_orrery: Dictionary = {}
var _preview_refresh_accum := 0.0

# Hover pathfinding cache & fast-forward refresh throttle
var _hover_route_key := ""
var _hover_route_cache: Dictionary = {}
var _heavy_refresh_accum := 0.0
var _obj_cache_day := -999
var _fleet_list_dirty := true
var _last_fleets_btn_active := false
var _last_log_head_sig := ""
var _last_layout_scale := -1.0
var _seen_log_count := 0
var _seen_log_head_sig := ""
var _seen_prospector_sigs: Dictionary = {}
var _missing_prospector_sys_id := ""
var _missing_prospector_timer := 0.0

# HUD Nodes
var top_bar: MilspecPanelType
var _top_crest_badge: PanelContainer
var _top_title_lbl: Label
var _top_row_divider: ColorRect
var empire_lbl: Label
var date_lbl: Label
var treasury_pill: HBoxContainer
var treasury_lbl: Label
var missiles_pill: HBoxContainer
var missiles_lbl: Label
var spares_pill: HBoxContainer
var spares_lbl: Label
var crew_pill: HBoxContainer
var crew_lbl: Label
var approval_pill: HBoxContainer
var approval_icon: TextureRect
var approval_lbl: Label
var fleets_toggle_btn: Button
var clear_view_btn: Button
var diplo_btn: Button
var oni_btn: Button
var _top_bureau_btns: Dictionary = {}
var objectives_btn: Button
var oni_dossier_cue_btn: Button
var speed_btns: Dictionary = {}
var exec_10d_btn: Button
var exec_30d_btn: Button
var cycle_speed_btn: Button
var briefing_btn: Button
var sync_banner: PanelContainer
var sync_banner_lbl: Label
var fleet_list_pager: CicPagedListType
var fleet_list_box: VBoxContainer
var _fleet_list_hdr_lbl: Label
var _fleet_mgr_summary_lbl: Label
var _fleet_mgr_filter: String = "all"
var _fleet_mgr_sort: String = "power"
var _fleet_mgr_filter_btns: Dictionary = {}
var _fleet_mgr_sort_btn: Button
var dispatch_bubble_bar: DispatchBubbleBarType
var admiralty_outliner: AdmiraltyOutlinerType
var commission_orders_modal: CommissionOrdersModalType
var first_command_advisor: FirstCommandAdvisorType
var _advisor_active: bool = false
var _advisor_inspected: bool = false
var _advisor_bures_opened: bool = false
var _advisor_cycle_started: bool = false
var _advisor_init_rd_pct: float = -1.0
var left_fleet_panel: MilspecPanelType
var _left_fleet_banner: PanelContainer
var fleet_panel_title: Label
var right_command_panel: MilspecPanelType
var _right_cmd_banner: PanelContainer
var right_cmd_title_lbl: Label
var _cmd_portrait_frame: PortraitFrameType
var _cmd_flagship_lbl: Label
var _cmd_supply_pill: PanelContainer
var _cmd_supply_lbl: Label
var _cmd_readiness_bar: CicWidgetsType.SegmentedPipBar
var _cmd_ordnance_bar: CicWidgetsType.SegmentedPipBar
var _cmd_silhouette_strip: CicWidgetsType.ShipSilhouetteStrip
var _cmd_action_intercept_btn: Button
var _cmd_action_patrol_btn: Button
var _cmd_action_dock_btn: Button
var _cmd_action_hyper_btn: Button
var fleet_detail_box: VBoxContainer
var fleet_officer_card: MilspecPanelType
var fleet_officer_lbl: Label
var fleet_stats_card: MilspecPanelType
var fleet_hull_lbl: Label
var fleet_hull_fill: ColorRect
var fleet_ammo_lbl: Label
var fleet_ammo_fill: ColorRect
var fleet_status_lbl: Label
var fleet_entry_row: HBoxContainer
var fleet_entry_option: OptionButton
var fleet_silent_btn: Button
var fleet_doctrine_row: HBoxContainer
var fleet_doctrine_option: OptionButton
var fleet_convoy_btn: Button
var fleet_turnaround_btn: Button
var fleet_tech_refit_btn: Button
var fleet_reorg_btn: Button
var fleet_qship_btn: Button
var fleet_mission_box: VBoxContainer
var fleet_mission_lbl: Label
var fleet_sweep_btn: Button
var fleet_patrol_mode_btn: Button
var fleet_patrol_pause_btn: Button
var fleet_patrol_clear_btn: Button
var bottom_system_panel: MilspecPanelType
var sys_panel_title: Label
var sys_panel_sub: Label
var sys_panel_owner: Label
var system_infra_body: RichTextLabel
var system_orbit_pager: CicPagedListType
var system_orbit_box: VBoxContainer
var _system_orbit_hdr_lbl: Label
var inspector_title: Label
var inspector_body: RichTextLabel
var inspector_ships_pager: CicPagedListType
var inspector_ships_box: VBoxContainer
var _inspector_ships_hdr_lbl: Label
var _last_inspected_fleet_id: String = ""
var _last_inspected_sys_id: String = ""
var inspector_actions_box: VBoxContainer
var cancel_route_btn: Button
var log_box: RichTextLabel
var floating_layer: Control
var map_tools_panel: MilspecPanelType
var grid_toggle_btn: Button
var map_hint_panel: MilspecPanelType
var map_hint_lbl: Label
var bottom_telemetry_bar: PanelContainer
var _telem_left_lbl: Label
var _telem_right_lbl: Label
var map_context_menu: PopupMenu
var map_ctx_specops_menu: PopupMenu
var map_ctx_doctrine_menu: PopupMenu
var quick_convoy_modal: QuickConvoyModalType
var neutral_supply_panel: MilspecPanelType
var neutral_supply_lbl: Label
var neutral_supply_focus_btn: Button
var neutral_supply_buy_btn: Button
var neutral_supply_recon_banner: MilspecPanelType
var neutral_supply_recon_btn: Button
var _neutral_supply_fleet_id: String = ""
var _neutral_supply_sys_id: String = ""
var _neutral_supply_prompt: Dictionary = {}
var _neutral_supply_recon_active: bool = false
var modal_dim_backdrop: ColorRect
var encounter_panel: MilspecPanelType
var encounter_hdr: Label
var encounter_dossier_panel: BattleDossierPanelType
var encounter_cmd_btn: Button
var encounter_auto_btn: Button
var encounter_inspect_btn: Button
var encounter_retreat_btn: Button
var encounter_recon_banner: MilspecPanelType
var encounter_recon_btn: Button
var _encounter_recon_active: bool = false
var flashpoint_panel: MilspecPanelType
var flashpoint_hdr: Label
var flashpoint_body: RichTextLabel
var flashpoint_cmd_btn: Button
var flashpoint_auto_btn: Button
var flashpoint_decline_btn: Button
var flashpoint_close_btn: Button
var galactic_event_cue_btn: Button
var galactic_event_panel: MilspecPanelType
var galactic_event_tag_lbl: Label
var galactic_event_hdr: Label
var galactic_event_sub: Label
var galactic_event_banner_frame: PanelContainer
var galactic_event_art: TextureRect
var galactic_event_art_fallback: PanelContainer
var galactic_event_art_fallback_lbl: Label
var galactic_event_body: RichTextLabel
var galactic_event_choices_box: VBoxContainer
var galactic_event_close_btn: Button
var build_version_lbl: Label
var _build_label_str: String = ""
var status_toast_lbl: Label
var toast_timer := 0.0
var missing_prospector_banner: MilspecPanelType
var missing_prospector_btn: Button
var bureau_drawer: BureauDrawerType
var ship_dossier: ShipDossierModalType
var victory_modal: VictoryModalType
var fleet_org_modal: FleetOrgModalType
var cycle_briefing_modal: CycleBriefingModalType
var star_system_view: StarSystemViewType


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var sr := RandomNumberGenerator.new()
	sr.seed = 421905
	for _i in range(180):
		star_dots.append({
			"pos": Vector2(sr.randf_range(-900.0, 900.0), sr.randf_range(-560.0, 560.0)),
			"r": sr.randf_range(0.8, 1.9),
			"a": sr.randf_range(0.12, 0.45),
		})


func _ready() -> void:
	_build_hud()
	if _galaxy_bg_vp == null:
		_galaxy_bg_vp = SubViewport.new()
		_galaxy_bg_vp.name = "GalaxyBackdropSubViewport"
		_galaxy_bg_vp.transparent_bg = false
		_galaxy_bg_vp.use_hdr_2d = false
		_galaxy_bg_vp.msaa_2d = Viewport.MSAA_DISABLED
		_galaxy_bg_vp.handle_input_locally = false
		_galaxy_bg_vp.gui_disable_input = true
		_galaxy_bg_vp.size = Vector2i(960, 540)
		_galaxy_bg_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_galaxy_bg_vp)
	if _galaxy_bg_rect == null:
		_galaxy_bg_rect = ColorRect.new()
		_galaxy_bg_rect.name = "GalaxyBackdropRect"
		_galaxy_bg_rect.position = Vector2.ZERO
		_galaxy_bg_rect.size = Vector2(960.0, 540.0)
		_galaxy_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_galaxy_bg_mat = ShaderMaterial.new()
		_galaxy_bg_mat.shader = GALAXY_BACKDROP_SHADER
		_galaxy_bg_rect.material = _galaxy_bg_mat
		_galaxy_bg_vp.add_child(_galaxy_bg_rect)
	if _galaxy_bg_tex_rect == null:
		_galaxy_bg_tex_rect = TextureRect.new()
		_galaxy_bg_tex_rect.name = "GalaxyBackdropComposite"
		_galaxy_bg_tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_galaxy_bg_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_galaxy_bg_tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
		_galaxy_bg_tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_galaxy_bg_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_galaxy_bg_tex_rect.show_behind_parent = true
		_galaxy_bg_tex_rect.texture = _galaxy_bg_vp.get_texture()
		add_child(_galaxy_bg_tex_rect)
		move_child(_galaxy_bg_tex_rect, 0)
	visible = false


func _exit_tree() -> void:
	_galaxy_bg_mat = null
	_galaxy_bg_rect = null
	_galaxy_bg_tex_rect = null
	_galaxy_bg_vp = null
	_last_galaxy_bg_sig = ""
	_last_galaxy_vp_size = Vector2i.ZERO
	_neb_a_tex = null
	_neb_b_tex = null
	_dust_c_tex = null
	_dust_d_tex = null
	_galaxy_core_tex = null
	_strategic_map_pulses.clear()


func add_map_pulse(sys_id: String, text: String, col: Color = Color(0.45, 1.0, 0.78)) -> void:
	if sys_id == "" or (state != null and not state.systems.has(sys_id)):
		return
	if _strategic_map_pulses.size() >= 14:
		_strategic_map_pulses.pop_front()
	_strategic_map_pulses.append({"sys_id": sys_id, "text": text, "col": col, "age": 0.0, "dur": 2.4})


func _scan_map_pulses() -> void:
	if state == null:
		return
	var pf: String = str(state.player_faction)
	var cur_jobs: Dictionary = {}
	for sid_raw in state.systems.keys():
		var sid: String = str(sid_raw)
		var sys: Dictionary = state.systems[sid_raw] as Dictionary
		if str(sys.get("owner", "")) != pf:
			continue
		var ft: int = int(state.get_system_fort_tier(sys))
		var has_y: bool = bool(sys.get("shipyard", false))
		if _pulse_tracker_init:
			var prev_ft: int = int(_pulse_seen_forts.get(sid, ft))
			if ft > prev_ft:
				add_map_pulse(sid, "+FORT T%d" % ft, Color(0.55, 0.96, 1.0))
			var prev_y: bool = bool(_pulse_seen_yards.get(sid, has_y))
			if has_y and not prev_y:
				add_map_pulse(sid, "+SHIPYARD", Color(0.55, 1.0, 0.72))
		_pulse_seen_forts[sid] = ft
		_pulse_seen_yards[sid] = has_y
		for j_raw in (sys.get("build_queue", []) as Array):
			if j_raw is Dictionary:
				var jd: Dictionary = j_raw as Dictionary
				var jid: String = str(jd.get("id", ""))
				if jid != "":
					cur_jobs[jid] = {"sid": sid, "class_id": str(jd.get("class_id", "")), "days_done": float(jd.get("days_done", 0.0)), "days_total": float(jd.get("days_total", 1.0))}
					if _pulse_tracker_init and not _pulse_seen_jobs.has(jid):
						add_map_pulse(sid, "+KEEL: %s" % str(state.class_label_for(str(jd.get("class_id", "")))).to_upper(), Color(1.0, 0.86, 0.36))
	if _pulse_tracker_init:
		for prev_jid in _pulse_seen_jobs.keys():
			if not cur_jobs.has(prev_jid):
				var pj: Dictionary = _pulse_seen_jobs[prev_jid] as Dictionary
				var d_done: float = float(pj.get("days_done", 0.0))
				var d_tot: float = maxf(1.0, float(pj.get("days_total", 1.0)))
				if d_done / d_tot >= 0.78:
					add_map_pulse(str(pj.get("sid", "")), "+%s" % str(state.class_label_for(str(pj.get("class_id", "")))).to_upper(), Color(0.50, 1.0, 0.76))
	_pulse_seen_jobs = cur_jobs
	_pulse_tracker_init = true


func _start_battle_zoom_dive(enc: Dictionary) -> void:
	if _battle_dive_active:
		return
	var sys_id: String = str(enc.get("system_id", ""))
	if DisplayServer.get_name() == "headless" or system_view_active or sys_id == "" or state == null or not state.systems.has(sys_id):
		command_battle_requested.emit(enc)
		return
	_battle_dive_active = true
	_battle_dive_t = 0.0
	_battle_dive_enc = enc
	_battle_dive_start_cam = cam_world
	_battle_dive_start_zoom = map_zoom
	_battle_dive_target_cam = Vector2((state.systems[sys_id] as Dictionary)["pos"])


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not visible:
		drag_panning = false
		_rmb_click_down = false
		_both_cam_pan = false
		if _dive_active:
			_complete_dive_immediately()
	elif what == NOTIFICATION_RESIZED and _pending_initial_fit and state != null and size.x > 120.0 and size.y > 120.0:
		_pending_initial_fit = false
		_fit_galaxy_view(true)


func _input(event: InputEvent) -> void:
	# Build 322: Instant click or Esc skip during 0.45s Galaxy <-> Orrery zoom-dive (zero stuck input)
	if _dive_active:
		if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
			_complete_dive_immediately()
			get_viewport().set_input_as_handled()
			return
		elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_complete_dive_immediately()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if not mb.pressed:
			if drag_panning and (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_MIDDLE):
				drag_panning = false
			if (_rmb_click_down or _both_cam_pan) and (mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_LEFT) and system_view_active:
				_rmb_click_down = false
				_both_cam_pan = false
	if not visible or state == null:
		return
	if _is_modal_blocking():
		return
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	if focus_owner is LineEdit or focus_owner is TextEdit:
		return
	if event is InputEventKey:
		var kev: InputEventKey = event
		if GameSettingsType.hotkey_matches(kev, "strat_pause_toggle"):
			if kev.pressed and not kev.echo:
				if focus_owner != null:
					focus_owner.release_focus()
				_toggle_cycle_pause_or_start()
			get_viewport().set_input_as_handled()
			return
		if kev.keycode == KEY_LEFT or kev.keycode == KEY_RIGHT or kev.keycode == KEY_UP or kev.keycode == KEY_DOWN:
			if focus_owner != null:
				focus_owner.release_focus()
			get_viewport().set_input_as_handled()
			return


func _invalidate_hover_route_cache() -> void:
	_hover_route_key = ""
	_hover_route_cache.clear()


func _event_sig(ev: Dictionary) -> String:
	return "%s|%s|%s" % [str(ev.get("day", 0)), str(ev.get("date", "")), str(ev.get("text", ""))]


func _init_seen_log_tracking() -> void:
	_seen_prospector_sigs.clear()
	_seen_log_count = 0
	_seen_log_head_sig = ""
	if state == null:
		return
	var logs: Array = state.events_log
	_seen_log_count = logs.size()
	if not logs.is_empty():
		_seen_log_head_sig = _event_sig(logs[0] as Dictionary)
	for item in logs:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var ev: Dictionary = item
		if str(ev.get("text", "")).contains("[MISSING PROSPECTOR]"):
			_seen_prospector_sigs[_event_sig(ev)] = true


func set_build_label(lbl: String) -> void:
	_build_label_str = lbl
	if build_version_lbl != null:
		build_version_lbl.text = ""
		build_version_lbl.visible = false
	_refresh_bottom_telemetry()


func bind_state(st: StrategicStateType) -> void:
	state = st
	sim_paused = true
	sim_speed = 1.0
	if _dive_active:
		_dive_active = false
		_dive_bloom_alpha = 0.0
		_galaxy_dive_fade = 1.0
	_cam_pan_lerping = false
	_territory_cache.clear()
	_territory_cache_sig = ""
	if st != null:
		CommandCycleType.ensure_state(st)
	var fit_d: Dictionary = GalaxyMapGeometryType.compute_network_fit(st.systems if st != null else {}, size, 28.0, 28.0, 114.0, 42.0)
	var init_zoom: float = float(fit_d.get("zoom", 1.0))
	map_zoom = init_zoom
	target_map_zoom = init_zoom
	cam_world = Vector2(fit_d.get("center", Vector2.ZERO))
	_cam_target_world = cam_world
	_pending_initial_fit = (size.x < 120.0 or size.y < 120.0)
	selected_sys_id = ""
	selected_fleet_id = ""
	fleet_drawer_open = false
	system_view_active = false
	system_view_sys_id = ""
	_auto_slow_timer = 0.0
	if auto_slow_panel != null:
		auto_slow_panel.visible = false
	RichTooltipPanelType.close_all_locked()
	_advisor_active = false
	_advisor_inspected = false
	_advisor_bures_opened = false
	_advisor_cycle_started = false
	_advisor_init_rd_pct = -1.0
	if commission_orders_modal != null:
		commission_orders_modal.visible = false
	if first_command_advisor != null:
		first_command_advisor.visible = false
	_zoom_in_star_notches = 0
	_zoom_anchor_active = false
	_auto_enter_sys_id = ""
	_preview_sys_id = ""
	_preview_orrery = {}
	_preview_refresh_accum = 0.0
	sync_selected_ids.clear()
	hover_sys_id = ""
	hover_fleet_id = ""
	_quest_charm_rects.clear()
	_hover_quest_charm_sid = ""
	_flashpoint_charm_rect = Rect2()
	_hover_flashpoint_charm = false
	tooltip_text = ""
	drag_panning = false
	_heavy_refresh_accum = 0.0
	_obj_cache_day = -999
	_fleet_list_dirty = true
	_last_log_head_sig = ""
	_neutral_supply_recon_active = false
	_neutral_supply_prompt.clear()
	_neutral_supply_sys_id = ""
	if neutral_supply_panel != null:
		neutral_supply_panel.visible = false
	if neutral_supply_recon_banner != null:
		neutral_supply_recon_banner.visible = false
	_sync_modal_backdrop()
	_invalidate_hover_route_cache()
	if star_system_view != null:
		star_system_view.close_system()
	if ship_dossier != null:
		ship_dossier.visible = false
	if fleet_org_modal != null:
		fleet_org_modal.visible = false
	if quick_convoy_modal != null:
		quick_convoy_modal.visible = false
	if encounter_panel != null:
		encounter_panel.visible = false
	if flashpoint_panel != null:
		flashpoint_panel.visible = false
	if galactic_event_panel != null:
		galactic_event_panel.visible = false
	if galactic_event_cue_btn != null:
		galactic_event_cue_btn.visible = false
	if victory_modal != null:
		victory_modal.visible = false
	if cycle_briefing_modal != null:
		cycle_briefing_modal.visible = false
	if bureau_drawer != null:
		bureau_drawer.reset_for_state(st)
	if dispatch_bubble_bar != null:
		dispatch_bubble_bar.reset_for_state(st)
	_dismiss_missing_prospector_banner()
	_init_seen_log_tracking()
	_fit_galaxy_view(true)
	_apply_responsive_layout(true)
	_refresh_all(true)
	refresh_cic_theme()
	queue_redraw()


func _fit_galaxy_view(instant: bool = true) -> void:
	if state == null:
		return
	var fit_d: Dictionary = GalaxyMapGeometryType.compute_network_fit(state.systems, size, 28.0, 28.0, 114.0, 42.0)
	var fit_c: Vector2 = Vector2(fit_d.get("center", Vector2.ZERO))
	var fit_z: float = float(fit_d.get("zoom", 1.0))
	_zoom_anchor_active = false
	_auto_enter_sys_id = ""
	target_map_zoom = fit_z
	_cam_target_world = fit_c
	if instant:
		cam_world = fit_c
		map_zoom = fit_z
		_cam_pan_lerping = false
	else:
		_cam_pan_lerping = true


func _center_on_capital(select_sys: bool = false) -> void:
	_fit_galaxy_view(false)
	if state == null or not select_sys:
		return
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		if str(s["owner"]) == state.player_faction and bool(s["shipyard"]):
			selected_sys_id = str(sid)
			return


func _panel_style(bg: Color = Color(0.0, 0.0, 0.0, 0.0), border: Color = Color(0.0, 0.0, 0.0, 0.0)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = CicThemeType.token("bg_panel") if bg.a <= 0.001 else bg
	sb.border_color = CicThemeType.token("border_main") if border.a <= 0.001 else border
	sb.set_border_width_all(1)
	sb.border_width_top = 2
	sb.set_corner_radius_all(1)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	return sb


func _make_stat_pill(icon_kind: String, col: Color, click_tab: String = "") -> Dictionary:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 5)
	hb.mouse_filter = Control.MOUSE_FILTER_STOP
	var tr_ic := TextureRect.new()
	tr_ic.texture = StrategicIconsType.get_icon(icon_kind, col)
	tr_ic.custom_minimum_size = Vector2(18.0, 18.0)
	tr_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr_ic.mouse_filter = Control.MOUSE_FILTER_PASS
	hb.add_child(tr_ic)
	var lbl := Label.new()
	lbl.text = "0"
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", col)
	lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	hb.add_child(lbl)
	if click_tab != "":
		var cap_tab := click_tab
		hb.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				_open_bureau(cap_tab)
		)
	return {"box": hb, "icon": tr_ic, "label": lbl}


func _build_hud() -> void:
	# Full-bleed Star System Orbital Orrery View (mounted at child index 0 behind all CIC HUD chrome)
	star_system_view = StarSystemViewType.new()
	star_system_view.exit_to_galaxy.connect(func() -> void:
		_start_dive_out(false)
	)
	star_system_view.exit_to_galaxy_seamless.connect(func() -> void:
		_start_dive_out(true)
	)
	star_system_view.jump_to_system.connect(func(target_sid: String) -> void:
		if state != null and state.systems.has(target_sid):
			open_system_view(target_sid, false, true)
	)
	star_system_view.fleet_selected.connect(func(fid: String) -> void:
		if state != null and state.fleets.has(fid):
			selected_fleet_id = fid
			fleet_drawer_open = false
			_invalidate_hover_route_cache()
			_refresh_fleet_list()
			_refresh_inspector()
			_sync_panel_visibility()
	)
	star_system_view.system_body_selected.connect(func(sid: String, body_info: Dictionary) -> void:
		if state != null and state.systems.has(sid):
			selected_sys_id = sid
			_refresh_inspector()
			var b_summary := str(body_info.get("summary", body_info.get("name", "")))
			if b_summary != "":
				_show_toast(b_summary)
	)
	star_system_view.context_menu_requested.connect(func(mpos: Vector2, kind: String, target_id: String) -> void:
		var mapped_kind := "sys" if kind == "system" else kind
		_open_map_context_menu(mpos, mapped_kind, target_id)
	)
	star_system_view.poi_context_menu_requested.connect(func(mpos: Vector2, poi_info: Dictionary) -> void:
		_open_poi_context_menu(mpos, poi_info)
	)
	star_system_view.empty_clicked.connect(func() -> void:
		_clear_selection()
	)
	star_system_view.sensor_net_changed.connect(func(msg: String) -> void:
		_show_toast(msg)
		_refresh_all(true)
	)
	add_child(star_system_view)

	# Build 322: Pass-through overlay for the Phase 2 Zoom-Dive star-corona glow bloom
	_dive_fx_overlay = Control.new()
	_dive_fx_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dive_fx_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dive_fx_overlay.draw.connect(_draw_dive_fx_overlay)
	add_child(_dive_fx_overlay)

	# 2-Tier Full-Width Strategic Console Header (Falling Frontier CIC aesthetic)
	top_bar = MilspecPanelType.new(false, false, 10.0, 4.0)
	top_bar.bracket_length = 0.0
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_left = 0.0
	top_bar.offset_right = 0.0
	top_bar.offset_top = 0.0
	top_bar.offset_bottom = 66.0
	add_child(top_bar)

	var top_vbox := VBoxContainer.new()
	top_vbox.add_theme_constant_override("separation", 3)
	top_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(top_vbox)

	# Row 1: Faction Crest + Title Banner | Date & Command Cycle Playback
	var top_row_1 := HBoxContainer.new()
	top_row_1.add_theme_constant_override("separation", 8)
	top_vbox.add_child(top_row_1)

	_top_crest_badge = PanelContainer.new()
	var crest_sb := StyleBoxFlat.new()
	crest_sb.bg_color = Color(0.05, 0.11, 0.15, 0.96)
	crest_sb.border_color = Color(0.76, 0.66, 0.38, 0.88)
	crest_sb.set_border_width_all(1)
	crest_sb.set_corner_radius_all(2)
	crest_sb.content_margin_left = 7.0
	crest_sb.content_margin_right = 7.0
	crest_sb.content_margin_top = 2.0
	crest_sb.content_margin_bottom = 2.0
	_top_crest_badge.add_theme_stylebox_override("panel", crest_sb)
	_top_crest_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_row_1.add_child(_top_crest_badge)

	empire_lbl = Label.new()
	empire_lbl.text = "RMN"
	empire_lbl.add_theme_font_size_override("font_size", 12)
	empire_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
	CicThemeType.apply_bold(empire_lbl)
	_top_crest_badge.add_child(empire_lbl)

	_top_title_lbl = Label.new()
	_top_title_lbl.text = "HONOR OF THE FLEET // ROYAL MANTICORAN NAVY"
	_top_title_lbl.add_theme_font_size_override("font_size", 15)
	_top_title_lbl.add_theme_color_override("font_color", Color(0.88, 0.94, 0.95))
	CicThemeType.apply_bold(_top_title_lbl)
	_top_title_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_row_1.add_child(_top_title_lbl)

	var spacer_r1 := Control.new()
	spacer_r1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row_1.add_child(spacer_r1)

	date_lbl = Label.new()
	date_lbl.text = "DATE: 1905 P.D. · M01 D01 · PAUSED"
	date_lbl.add_theme_font_size_override("font_size", 12)
	date_lbl.add_theme_color_override("font_color", Color(0.84, 0.92, 0.94))
	CicThemeType.apply_mono(date_lbl)
	date_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_row_1.add_child(date_lbl)

	exec_10d_btn = Button.new()
	exec_10d_btn.text = "▶ 10d"
	exec_10d_btn.add_theme_font_size_override("font_size", 11)
	exec_10d_btn.tooltip_text = "Execute a 10-Day Admiralty Command Cycle (3 cycles = 1 month). Press Space to pause/resume."
	exec_10d_btn.pressed.connect(_toggle_cycle_pause_or_start)
	top_row_1.add_child(exec_10d_btn)

	exec_30d_btn = Button.new()
	exec_30d_btn.text = "▶ 1M"
	exec_30d_btn.add_theme_font_size_override("font_size", 11)
	exec_30d_btn.tooltip_text = "Execute a 1-Month (30-Day) Cruise Cycle. Auto-halts on battles or Red Alerts."
	exec_30d_btn.pressed.connect(func() -> void: _start_command_cycle(CommandCycleType.CYCLE_MONTH_DAYS))
	top_row_1.add_child(exec_30d_btn)

	cycle_speed_btn = Button.new()
	cycle_speed_btn.text = "2x"
	cycle_speed_btn.add_theme_font_size_override("font_size", 11)
	cycle_speed_btn.tooltip_text = "Playback speed during Command Cycle execution (Keys 1-4)."
	cycle_speed_btn.pressed.connect(_cycle_playback_speed)
	top_row_1.add_child(cycle_speed_btn)

	briefing_btn = Button.new()
	briefing_btn.text = "Brief"
	briefing_btn.add_theme_font_size_override("font_size", 11)
	briefing_btn.tooltip_text = "Open latest End-of-Cycle Admiralty Briefing"
	briefing_btn.pressed.connect(_open_cycle_briefing)
	top_row_1.add_child(briefing_btn)

	var set_btn := Button.new()
	set_btn.text = "⚙"
	set_btn.tooltip_text = "Settings & CIC Theme Palette"
	set_btn.pressed.connect(func() -> void:
		sim_paused = true
		_update_speed_buttons()
		settings_requested.emit()
	)
	top_row_1.add_child(set_btn)

	var menu_btn := Button.new()
	menu_btn.icon = StrategicIconsType.get_icon("menu", Color(0.84, 0.90, 0.96))
	menu_btn.tooltip_text = "Game Menu (ESC) — Save, Load, Settings, Quick Skirmish, Main Menu, Exit"
	menu_btn.pressed.connect(func() -> void:
		sim_paused = true
		_update_speed_buttons()
		pause_menu_requested.emit()
	)
	top_row_1.add_child(menu_btn)

	_top_row_divider = ColorRect.new()
	_top_row_divider.custom_minimum_size = Vector2(0.0, 1.0)
	_top_row_divider.color = Color(0.28, 0.50, 0.54, 0.42)
	top_vbox.add_child(_top_row_divider)

	# Row 2: Resource Telemetry Strip + Admiralty Bureau Console
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 5)
	top_vbox.add_child(top_row)

	var p_cr := _make_stat_pill("credits", Color(0.98, 0.86, 0.40), "budget")
	treasury_pill = p_cr["box"]
	treasury_lbl = p_cr["label"]
	top_row.add_child(treasury_pill)

	var p_msl := _make_stat_pill("missiles", Color(0.55, 0.90, 1.0), "bulog")
	missiles_pill = p_msl["box"]
	missiles_lbl = p_msl["label"]
	top_row.add_child(missiles_pill)

	var p_spr := _make_stat_pill("spares", Color(1.0, 0.74, 0.36), "bulog")
	spares_pill = p_spr["box"]
	spares_lbl = p_spr["label"]
	top_row.add_child(spares_pill)

	var p_crew := _make_stat_pill("crew", Color(0.68, 0.88, 1.0), "bupers")
	crew_pill = p_crew["box"]
	crew_lbl = p_crew["label"]
	top_row.add_child(crew_pill)

	var p_appr := _make_stat_pill("approval", Color(0.45, 1.0, 0.60), "budget")
	approval_pill = p_appr["box"]
	approval_icon = p_appr["icon"]
	approval_lbl = p_appr["label"]
	top_row.add_child(approval_pill)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)

	fleets_toggle_btn = Button.new()
	fleets_toggle_btn.text = "Fleets"
	fleets_toggle_btn.tooltip_text = "Toggle Fleet Roster & Coordinated Sync drawer on left edge."
	fleets_toggle_btn.pressed.connect(func() -> void:
		fleet_drawer_open = not fleet_drawer_open
		_refresh_fleet_list()
		_sync_panel_visibility()
	)
	top_row.add_child(fleets_toggle_btn)

	# Admiralty Bureau buttons -> open Full-Screen CIC Terminals
	for b_spec in [
		["BuPers", "bupers", "bupers", Color(0.60, 0.92, 1.0), "Bureau of Personnel — Crew Pool, Officers & Rare COs"],
		["BuShips", "buships", "buships", Color(0.52, 1.0, 0.72), "Bureau of Ships — Shipyards, Slipway Expansion & Drydock"],
		["BuLog", "bulog", "bulog", Color(1.0, 0.80, 0.42), "Bureau of Logistics — World Production, Depots & Fleet Rearm"],
		["BuRes", "bures", "bures", Color(0.75, 0.72, 1.0), "Bureau of Research — Undirected R&D Budget Sliders"],
		["Budget", "budget", "budget", Color(1.0, 0.88, 0.42), "Annual Government Budget & Upkeep Ledger"],
	]:
		var bb := Button.new()
		bb.text = str(b_spec[0])
		bb.icon = StrategicIconsType.get_icon(str(b_spec[2]), Color(b_spec[3]))
		bb.tooltip_text = str(b_spec[4])
		var cap_tab := str(b_spec[1])
		bb.pressed.connect(func() -> void: _open_bureau(cap_tab))
		top_row.add_child(bb)
		_top_bureau_btns[cap_tab] = {"btn": bb, "accent": Color(b_spec[3])}

	diplo_btn = Button.new()
	diplo_btn.text = "Diplo"
	diplo_btn.icon = StrategicIconsType.get_icon("diplomacy", Color(0.55, 0.94, 0.78))
	diplo_btn.tooltip_text = "Statecraft — Inter-Empire Diplomacy, Treaties & Admiralty Petitions to Government"
	diplo_btn.pressed.connect(func() -> void: _open_bureau("diplomacy"))
	top_row.add_child(diplo_btn)
	_top_bureau_btns["diplomacy"] = {"btn": diplo_btn, "accent": Color(0.55, 0.94, 0.78)}

	oni_btn = Button.new()
	oni_btn.text = "ONI"
	oni_btn.icon = StrategicIconsType.get_icon("oni", Color(0.95, 0.55, 0.85))
	oni_btn.tooltip_text = "Office of Naval Intelligence — Monthly Dossiers, Covert Ops & Timed Naval Prep Quests"
	oni_btn.pressed.connect(func() -> void: _open_bureau("oni"))
	top_row.add_child(oni_btn)
	_top_bureau_btns["oni"] = {"btn": oni_btn, "accent": Color(0.95, 0.55, 0.85)}

	objectives_btn = Button.new()
	objectives_btn.text = "Goals"
	objectives_btn.modulate = Color(1.0, 0.90, 0.48)
	objectives_btn.tooltip_text = "Campaign Victory Objectives — Track Galactic Dominion, Economic Hegemony & Grand Coalition progress"
	objectives_btn.pressed.connect(_open_objectives_modal)
	top_row.add_child(objectives_btn)

	clear_view_btn = Button.new()
	clear_view_btn.text = "Clear"
	clear_view_btn.tooltip_text = "Retract open side/bottom panels to maximize the full-bleed galaxy map."
	clear_view_btn.pressed.connect(_clear_selection)
	top_row.add_child(clear_view_btn)

	# Overlay pass-through layer (stays below modals & BureauDrawer)
	floating_layer = Control.new()
	floating_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	floating_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(floating_layer)

	# Stellaris-style Notification Bubble Bar directly beneath Top Ribbon
	dispatch_bubble_bar = DispatchBubbleBarType.new()
	dispatch_bubble_bar.anchor_left = 0.0
	dispatch_bubble_bar.anchor_right = 0.0
	dispatch_bubble_bar.anchor_top = 0.0
	dispatch_bubble_bar.anchor_bottom = 0.0
	dispatch_bubble_bar.offset_left = 12.0
	dispatch_bubble_bar.offset_top = 48.0
	dispatch_bubble_bar.focus_system_requested.connect(func(sid: String) -> void:
		if state != null and state.systems.has(sid):
			if bureau_drawer != null and bureau_drawer.visible:
				bureau_drawer.visible = false
			if system_view_active:
				open_system_view(sid)
			else:
				var s: Dictionary = state.systems[sid]
				_cam_target_world = Vector2(s["pos"])
				_cam_pan_lerping = true
				_cam_pan_vel = Vector2.ZERO
				selected_sys_id = sid
				_refresh_inspector()
				queue_redraw()
	)
	dispatch_bubble_bar.open_bureau_requested.connect(func(tab_id: String) -> void:
		_open_bureau(tab_id)
	)
	add_child(dispatch_bubble_bar)

	# Compact Top-Right Map Overlay Controls (Grid / + / - / Reset)
	map_tools_panel = MilspecPanelType.new(true, false, 6.0, 4.0)
	map_tools_panel.bracket_length = 4.0
	map_tools_panel.anchor_left = 1.0
	map_tools_panel.anchor_right = 1.0
	map_tools_panel.anchor_top = 0.0
	map_tools_panel.anchor_bottom = 0.0
	map_tools_panel.offset_left = -210.0
	map_tools_panel.offset_right = -12.0
	map_tools_panel.offset_top = 48.0
	map_tools_panel.offset_bottom = 80.0
	add_child(map_tools_panel)

	var tools_hb := HBoxContainer.new()
	tools_hb.add_theme_constant_override("separation", 4)
	map_tools_panel.add_child(tools_hb)
	grid_toggle_btn = Button.new()
	grid_toggle_btn.text = "Grid"
	grid_toggle_btn.tooltip_text = "Toggle CIC Tactical Azimuth Grid overlay"
	grid_toggle_btn.pressed.connect(func() -> void:
		show_cic_grid = not show_cic_grid
		refresh_cic_theme()
		queue_redraw()
	)
	tools_hb.add_child(grid_toggle_btn)
	var z_in := Button.new()
	z_in.text = "+"
	z_in.pressed.connect(func() -> void:
		target_map_zoom = clampf(target_map_zoom * 1.18, 0.34, 2.6)
		queue_redraw()
	)
	tools_hb.add_child(z_in)
	var z_out := Button.new()
	z_out.text = "-"
	z_out.pressed.connect(func() -> void:
		target_map_zoom = clampf(target_map_zoom / 1.18, 0.34, 2.6)
		queue_redraw()
	)
	tools_hb.add_child(z_out)
	var z_rst := Button.new()
	z_rst.text = "Center"
	z_rst.tooltip_text = "Auto-center and zoom-to-fit the star network"
	z_rst.pressed.connect(func() -> void:
		_fit_galaxy_view(false)
		queue_redraw()
	)
	tools_hb.add_child(z_rst)

	# Full-Width Bottom 1px Console Telemetry Bar (Falling Frontier status strip)
	bottom_telemetry_bar = PanelContainer.new()
	bottom_telemetry_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_telemetry_bar.anchor_left = 0.0
	bottom_telemetry_bar.anchor_right = 1.0
	bottom_telemetry_bar.anchor_top = 1.0
	bottom_telemetry_bar.anchor_bottom = 1.0
	bottom_telemetry_bar.offset_left = 0.0
	bottom_telemetry_bar.offset_right = 0.0
	bottom_telemetry_bar.offset_top = -24.0
	bottom_telemetry_bar.offset_bottom = 0.0
	var telem_sb := StyleBoxFlat.new()
	telem_sb.bg_color = Color(0.020, 0.048, 0.068, 0.96)
	telem_sb.border_color = Color(0.28, 0.50, 0.54, 0.52)
	telem_sb.border_width_top = 1
	telem_sb.content_margin_left = 12.0
	telem_sb.content_margin_right = 12.0
	telem_sb.content_margin_top = 3.0
	telem_sb.content_margin_bottom = 3.0
	bottom_telemetry_bar.add_theme_stylebox_override("panel", telem_sb)
	add_child(bottom_telemetry_bar)
	var telem_hb := HBoxContainer.new()
	telem_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	telem_hb.add_theme_constant_override("separation", 12)
	bottom_telemetry_bar.add_child(telem_hb)
	_telem_left_lbl = Label.new()
	_telem_left_lbl.text = "COORDINATES: 00.000 : 00.000  |  MAP VIEW: STRATEGIC NAVAL NETWORK"
	_telem_left_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_telem_left_lbl.add_theme_font_size_override("font_size", 10)
	_telem_left_lbl.add_theme_color_override("font_color", Color(0.58, 0.72, 0.76))
	CicThemeType.apply_mono(_telem_left_lbl)
	telem_hb.add_child(_telem_left_lbl)
	_telem_right_lbl = Label.new()
	_telem_right_lbl.text = "GRID SCALE: 4.2 LY  |  STATUS: PAUSED  |  SECTOR: MANTICORE"
	_telem_right_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_telem_right_lbl.add_theme_font_size_override("font_size", 10)
	_telem_right_lbl.add_theme_color_override("font_color", Color(0.58, 0.72, 0.76))
	CicThemeType.apply_mono(_telem_right_lbl)
	telem_hb.add_child(_telem_right_lbl)

	# Keep map_hint_panel unobtrusively hidden (telemetry bar replaces it cleanly)
	map_hint_panel = MilspecPanelType.new(false, false, 8.0, 4.0)
	map_hint_panel.bracket_length = 4.0
	map_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_hint_panel.visible = false
	add_child(map_hint_panel)
	map_hint_lbl = Label.new()
	map_hint_lbl.text = ""
	map_hint_panel.add_child(map_hint_lbl)

	# LEFT PANEL: [ FLEET STATUS | <FACTION> ] — Task Force Cards
	left_fleet_panel = MilspecPanelType.new(false, true, 8.0, 8.0)
	left_fleet_panel.bracket_length = 0.0
	left_fleet_panel.visible = false
	left_fleet_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	left_fleet_panel.anchor_left = 0.0
	left_fleet_panel.anchor_right = 0.0
	left_fleet_panel.anchor_top = 0.0
	left_fleet_panel.anchor_bottom = 1.0
	left_fleet_panel.offset_left = 12.0
	left_fleet_panel.offset_right = 326.0
	left_fleet_panel.offset_top = 108.0
	left_fleet_panel.offset_bottom = -30.0
	add_child(left_fleet_panel)

	var lfp_v := VBoxContainer.new()
	lfp_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lfp_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lfp_v.add_theme_constant_override("separation", 6)
	left_fleet_panel.add_child(lfp_v)

	var lfp_close := Button.new()
	lfp_close.text = "✕"
	lfp_close.custom_minimum_size = Vector2(22.0, 20.0)
	lfp_close.tooltip_text = "Retract Fleet Status panel"
	lfp_close.pressed.connect(_close_fleet_panel)
	var lfp_bdict: Dictionary = CicWidgetsType.make_console_banner("[ FLEET STATUS | ROYAL MANTICORAN NAVY ]", Color(0.32, 0.58, 0.55, 0.92), lfp_close)
	_left_fleet_banner = lfp_bdict["panel"] as PanelContainer
	fleet_panel_title = lfp_bdict["label"] as Label
	inspector_title = fleet_panel_title
	lfp_v.add_child(_left_fleet_banner)

	# Sync banner & compact multi-fleet switcher
	sync_banner = PanelContainer.new()
	sync_banner.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.14, 0.20, 0.94), Color(1.0, 0.86, 0.36, 0.85)))
	sync_banner.visible = false
	lfp_v.add_child(sync_banner)
	var sb_hb := HBoxContainer.new()
	sb_hb.add_theme_constant_override("separation", 6)
	sync_banner.add_child(sb_hb)
	sync_banner_lbl = Label.new()
	sync_banner_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sync_banner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sync_banner_lbl.add_theme_font_size_override("font_size", 11)
	sync_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48))
	sb_hb.add_child(sync_banner_lbl)
	var sb_clr := Button.new()
	sb_clr.text = "Clear"
	sb_clr.pressed.connect(func() -> void:
		sync_selected_ids.clear()
		_refresh_fleet_list()
		queue_redraw()
	)
	sb_hb.add_child(sb_clr)

	# Build 371 (AAA Polish #10): 4X Fleet Manager Empire Summary + Filter/Sort Controls
	var fm_sum_card := PanelContainer.new()
	fm_sum_card.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(CicThemeType.token("border_main"), 0.12, 2, 7.0, 4.0))
	lfp_v.add_child(fm_sum_card)
	_fleet_mgr_summary_lbl = Label.new()
	_fleet_mgr_summary_lbl.text = "0 Fleets · 0 Hulls · PWR 0"
	_fleet_mgr_summary_lbl.add_theme_font_size_override("font_size", 10)
	_fleet_mgr_summary_lbl.add_theme_color_override("font_color", CicThemeType.token("text_main"))
	CicThemeType.apply_mono(_fleet_mgr_summary_lbl, true)
	fm_sum_card.add_child(_fleet_mgr_summary_lbl)

	var fm_ctrl_row := HBoxContainer.new()
	fm_ctrl_row.add_theme_constant_override("separation", 3)
	lfp_v.add_child(fm_ctrl_row)
	for f_spec in [
		{"id": "all", "label": "All"},
		{"id": "ready", "label": "Ready"},
		{"id": "transit", "label": "Transit"},
		{"id": "service", "label": "Service"},
	]:
		var fd: Dictionary = f_spec
		var fid_k: String = str(fd["id"])
		var fb := Button.new()
		fb.text = str(fd["label"])
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.add_theme_font_size_override("font_size", 10)
		fb.focus_mode = Control.FOCUS_NONE
		fb.pressed.connect(func() -> void:
			_fleet_mgr_filter = fid_k
			_refresh_fleet_list()
		)
		fm_ctrl_row.add_child(fb)
		_fleet_mgr_filter_btns[fid_k] = fb
	_fleet_mgr_sort_btn = Button.new()
	_fleet_mgr_sort_btn.text = "↕PWR"
	_fleet_mgr_sort_btn.tooltip_text = "Cycle Fleet Manager sort order: Combat Power → Readiness → Name."
	_fleet_mgr_sort_btn.add_theme_font_size_override("font_size", 10)
	_fleet_mgr_sort_btn.focus_mode = Control.FOCUS_NONE
	_fleet_mgr_sort_btn.pressed.connect(func() -> void:
		match _fleet_mgr_sort:
			"power":
				_fleet_mgr_sort = "readiness"
			"readiness":
				_fleet_mgr_sort = "name"
			_:
				_fleet_mgr_sort = "power"
		_refresh_fleet_list()
	)
	fm_ctrl_row.add_child(_fleet_mgr_sort_btn)

	var fl_hdr_row := HBoxContainer.new()
	fl_hdr_row.add_theme_constant_override("separation", 6)
	lfp_v.add_child(fl_hdr_row)
	_fleet_list_hdr_lbl = Label.new()
	_fleet_list_hdr_lbl.text = "FLEET MANAGER (CHECK TO SYNC)"
	_fleet_list_hdr_lbl.clip_text = true
	_fleet_list_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fleet_list_hdr_lbl.add_theme_font_size_override("font_size", 10)
	_fleet_list_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	fl_hdr_row.add_child(_fleet_list_hdr_lbl)

	fleet_list_pager = CicPagedListType.new(4, 1, 6)
	fleet_list_pager.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lfp_v.add_child(fleet_list_pager)
	fleet_list_pager.attach_pager_to(fl_hdr_row)
	fleet_list_box = fleet_list_pager.content_box as VBoxContainer

	# RIGHT PANEL: [ <SELECTED FLEET> | COMMAND CARD ] — Portrait, Segmented Pips, Silhouettes & Orders
	right_command_panel = MilspecPanelType.new(false, true, 8.0, 8.0)
	right_command_panel.bracket_length = 0.0
	right_command_panel.visible = false
	right_command_panel.clip_contents = true
	right_command_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right_command_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	right_command_panel.anchor_left = 1.0
	right_command_panel.anchor_right = 1.0
	right_command_panel.anchor_top = 0.0
	right_command_panel.anchor_bottom = 1.0
	right_command_panel.offset_left = -356.0
	right_command_panel.offset_right = -12.0
	right_command_panel.offset_top = 108.0
	right_command_panel.offset_bottom = -30.0
	add_child(right_command_panel)

	var rcp_v := VBoxContainer.new()
	rcp_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rcp_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rcp_v.add_theme_constant_override("separation", 6)
	right_command_panel.add_child(rcp_v)

	var rcp_close := Button.new()
	rcp_close.text = "✕"
	rcp_close.custom_minimum_size = Vector2(22.0, 20.0)
	rcp_close.tooltip_text = "Close Command Card"
	rcp_close.pressed.connect(func() -> void:
		selected_fleet_id = ""
		_invalidate_hover_route_cache()
		_refresh_fleet_list()
		_refresh_inspector()
		_sync_panel_visibility()
		queue_redraw()
	)
	var rcp_bdict: Dictionary = CicWidgetsType.make_console_banner("[ HOME FLEET | COMMAND CARD ]", Color(0.32, 0.58, 0.55, 0.92), rcp_close)
	_right_cmd_banner = rcp_bdict["panel"] as PanelContainer
	right_cmd_title_lbl = rcp_bdict["label"] as Label
	rcp_v.add_child(_right_cmd_banner)

	fleet_detail_box = VBoxContainer.new()
	fleet_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fleet_detail_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fleet_detail_box.add_theme_constant_override("separation", 5)
	rcp_v.add_child(fleet_detail_box)

	# Build 322: Compact Flag Admiral Portrait + Identity + SUPPLY pill badge (sleek horizontal header)
	var cmd_hdr_hb := HBoxContainer.new()
	cmd_hdr_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cmd_hdr_hb.add_theme_constant_override("separation", 8)
	fleet_detail_box.add_child(cmd_hdr_hb)

	_cmd_portrait_frame = PortraitFrameType.new()
	_cmd_portrait_frame.configure("", "manticore", "FLAG OFFICER", Color(0.74, 0.62, 0.36, 0.95), Vector2(78.0, 92.0))
	cmd_hdr_hb.add_child(_cmd_portrait_frame)

	fleet_officer_card = MilspecPanelType.new(true, false, 6.0, 5.0)
	fleet_officer_card.bracket_length = 0.0
	fleet_officer_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fleet_officer_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cmd_hdr_hb.add_child(fleet_officer_card)
	var off_v := VBoxContainer.new()
	off_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	off_v.add_theme_constant_override("separation", 3)
	fleet_officer_card.add_child(off_v)
	fleet_officer_lbl = Label.new()
	fleet_officer_lbl.text = "SENIOR CAPTAIN"
	fleet_officer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fleet_officer_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(fleet_officer_lbl)
	off_v.add_child(fleet_officer_lbl)
	_cmd_flagship_lbl = Label.new()
	_cmd_flagship_lbl.text = "FLAGSHIP: —"
	_cmd_flagship_lbl.clip_text = true
	_cmd_flagship_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cmd_flagship_lbl.add_theme_font_size_override("font_size", 9)
	_cmd_flagship_lbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	CicThemeType.apply_mono(_cmd_flagship_lbl)
	off_v.add_child(_cmd_flagship_lbl)

	# SUPPLY pill badge with rich hover tooltip
	_cmd_supply_pill = PanelContainer.new()
	_cmd_supply_pill.mouse_filter = Control.MOUSE_FILTER_STOP
	_cmd_supply_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var sup_sb := StyleBoxFlat.new()
	sup_sb.bg_color = Color(0.08, 0.24, 0.20, 0.92)
	sup_sb.border_color = Color(0.32, 0.88, 0.72, 0.82)
	sup_sb.set_border_width_all(1)
	sup_sb.set_corner_radius_all(2)
	sup_sb.content_margin_left = 6.0
	sup_sb.content_margin_right = 6.0
	sup_sb.content_margin_top = 2.0
	sup_sb.content_margin_bottom = 2.0
	_cmd_supply_pill.add_theme_stylebox_override("panel", sup_sb)
	_cmd_supply_lbl = Label.new()
	_cmd_supply_lbl.text = "SUPPLY: FULL"
	_cmd_supply_lbl.add_theme_font_size_override("font_size", 9)
	_cmd_supply_lbl.add_theme_color_override("font_color", Color(0.52, 0.98, 0.82))
	CicThemeType.apply_bold(_cmd_supply_lbl)
	_cmd_supply_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cmd_supply_pill.add_child(_cmd_supply_lbl)
	off_v.add_child(_cmd_supply_pill)

	# Compact 4-button Tactical Action Strip: Intercept | Patrol | Dock | Hyper-Jump
	var act_strip := HBoxContainer.new()
	act_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act_strip.add_theme_constant_override("separation", 3)
	fleet_detail_box.add_child(act_strip)

	_cmd_action_intercept_btn = Button.new()
	_cmd_action_intercept_btn.text = "Intercept"
	_cmd_action_intercept_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cmd_action_intercept_btn.add_theme_font_size_override("font_size", 10)
	_cmd_action_intercept_btn.tooltip_text = "Order fleet to intercept the nearest detected hostile fleet in system (or sweep locally)."
	_cmd_action_intercept_btn.pressed.connect(_on_quick_fleet_intercept)
	act_strip.add_child(_cmd_action_intercept_btn)

	_cmd_action_patrol_btn = Button.new()
	_cmd_action_patrol_btn.text = "Patrol"
	_cmd_action_patrol_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cmd_action_patrol_btn.add_theme_font_size_override("font_size", 10)
	_cmd_action_patrol_btn.tooltip_text = "Toggle active gravitic patrol sweep in the current system."
	_cmd_action_patrol_btn.pressed.connect(_on_quick_fleet_patrol)
	act_strip.add_child(_cmd_action_patrol_btn)

	_cmd_action_dock_btn = Button.new()
	_cmd_action_dock_btn.text = "Dock"
	_cmd_action_dock_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cmd_action_dock_btn.add_theme_font_size_override("font_size", 10)
	_cmd_action_dock_btn.tooltip_text = "Dock at the best friendly shipyard, depot, or station in this system for repairs and rearming."
	_cmd_action_dock_btn.pressed.connect(_on_quick_fleet_dock)
	act_strip.add_child(_cmd_action_dock_btn)

	_cmd_action_hyper_btn = Button.new()
	_cmd_action_hyper_btn.text = "Hyper-Jump"
	_cmd_action_hyper_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cmd_action_hyper_btn.add_theme_font_size_override("font_size", 10)
	_cmd_action_hyper_btn.tooltip_text = "Burn to the Hyper-Limit perimeter to prepare for hyperspace transit."
	_cmd_action_hyper_btn.pressed.connect(_on_quick_fleet_hyper_jump)
	act_strip.add_child(_cmd_action_hyper_btn)

	fleet_stats_card = MilspecPanelType.new(true, false, 6.0, 4.0)
	fleet_stats_card.bracket_length = 0.0
	fleet_detail_box.add_child(fleet_stats_card)
	var st_v := VBoxContainer.new()
	st_v.add_theme_constant_override("separation", 3)
	fleet_stats_card.add_child(st_v)

	_cmd_readiness_bar = CicWidgetsType.SegmentedPipBar.new(100.0, 18, Color(0.32, 0.80, 0.72, 1.0), "HULL READINESS", true, 7.0)
	_cmd_readiness_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	st_v.add_child(_cmd_readiness_bar)
	_cmd_ordnance_bar = CicWidgetsType.SegmentedPipBar.new(100.0, 18, Color(0.88, 0.62, 0.24, 1.0), "ORDNANCE MAGAZINES", true, 7.0)
	_cmd_ordnance_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	st_v.add_child(_cmd_ordnance_bar)

	# Hidden legacy label/fill handles kept so zero external refs break
	fleet_hull_lbl = Label.new()
	fleet_hull_lbl.visible = false
	st_v.add_child(fleet_hull_lbl)
	fleet_hull_fill = ColorRect.new()
	fleet_hull_fill.visible = false
	st_v.add_child(fleet_hull_fill)
	fleet_ammo_lbl = Label.new()
	fleet_ammo_lbl.visible = false
	st_v.add_child(fleet_ammo_lbl)
	fleet_ammo_fill = ColorRect.new()
	fleet_ammo_fill.visible = false
	st_v.add_child(fleet_ammo_fill)

	fleet_status_lbl = Label.new()
	fleet_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fleet_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fleet_status_lbl.custom_minimum_size = Vector2(220.0, 0.0)
	fleet_status_lbl.add_theme_font_size_override("font_size", 10)
	CicThemeType.apply_mono(fleet_status_lbl)
	st_v.add_child(fleet_status_lbl)

	_cmd_silhouette_strip = CicWidgetsType.ShipSilhouetteStrip.new([], Color(0.68, 0.78, 0.84, 0.92), 6, 1)
	_cmd_silhouette_strip.visible = false
	st_v.add_child(_cmd_silhouette_strip)

	fleet_entry_row = HBoxContainer.new()
	fleet_entry_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fleet_entry_row.add_theme_constant_override("separation", 4)
	fleet_entry_row.visible = false
	st_v.add_child(fleet_entry_row)
	var ev_lbl := Label.new()
	ev_lbl.text = "Entry:"
	ev_lbl.add_theme_font_size_override("font_size", 11)
	fleet_entry_row.add_child(ev_lbl)
	fleet_entry_option = OptionButton.new()
	fleet_entry_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fleet_entry_option.clip_text = true
	fleet_entry_option.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	fleet_entry_option.tooltip_text = "Choose hyper-limit arrival bearing. Off-axis flank entries bypass direct pickets at the cost of longer transit time."
	for ev_id in InSystemMovementType.ENTRY_VECTOR_ORDER:
		var ev_d: Dictionary = InSystemMovementType.entry_vector_def(str(ev_id))
		fleet_entry_option.add_item(str(ev_d.get("label", ev_id)))
	fleet_entry_option.item_selected.connect(func(idx: int) -> void:
		if state == null or selected_fleet_id == "" or not state.fleets.has(selected_fleet_id):
			return
		if idx >= 0 and idx < InSystemMovementType.ENTRY_VECTOR_ORDER.size():
			var flt_d: Dictionary = state.fleets[selected_fleet_id]
			if str(flt_d.get("faction", "")) == state.player_faction:
				flt_d["entry_vector"] = str(InSystemMovementType.ENTRY_VECTOR_ORDER[idx])
	)
	fleet_entry_row.add_child(fleet_entry_option)
	fleet_silent_btn = Button.new()
	fleet_silent_btn.text = "Silent"
	fleet_silent_btn.toggle_mode = true
	fleet_silent_btn.tooltip_text = "Silent Approach: 0.62x in-system speed, -44% enemy detection range, unlocks Enemy At Ease ambush."
	fleet_silent_btn.toggled.connect(func(on: bool) -> void:
		if state == null or selected_fleet_id == "" or not state.fleets.has(selected_fleet_id):
			return
		var flt_d: Dictionary = state.fleets[selected_fleet_id]
		if str(flt_d.get("faction", "")) == state.player_faction:
			flt_d["silent_approach"] = on
			_refresh_all()
	)
	fleet_entry_row.add_child(fleet_silent_btn)
	fleet_doctrine_row = HBoxContainer.new()
	fleet_doctrine_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fleet_doctrine_row.add_theme_constant_override("separation", 4)
	fleet_doctrine_row.visible = false
	st_v.add_child(fleet_doctrine_row)
	var doc_lbl := Label.new()
	doc_lbl.text = "Order:"
	doc_lbl.add_theme_font_size_override("font_size", 11)
	fleet_doctrine_row.add_child(doc_lbl)
	fleet_doctrine_option = OptionButton.new()
	fleet_doctrine_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fleet_doctrine_option.clip_text = true
	fleet_doctrine_option.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	fleet_doctrine_option.tooltip_text = "Fleet Standing Order (Build 266): shapes 4X fleet modifiers, opening SITS EW/Decoy posture, and unlocks Admiral Doctrine Alignment Synergy when matched to the assigned Admiral."
	for so_id in BuPersType.STANDING_ORDER_ORDER:
		var so_d: Dictionary = BuPersType.standing_order_def(str(so_id))
		fleet_doctrine_option.add_item(str(so_d.get("label", so_id)))
	fleet_doctrine_option.item_selected.connect(func(idx: int) -> void:
		if state == null or selected_fleet_id == "" or not state.fleets.has(selected_fleet_id):
			return
		if idx >= 0 and idx < BuPersType.STANDING_ORDER_ORDER.size():
			var flt_d: Dictionary = state.fleets[selected_fleet_id]
			if str(flt_d.get("faction", "")) == state.player_faction:
				var res: Dictionary = state.set_fleet_standing_order(selected_fleet_id, str(BuPersType.STANDING_ORDER_ORDER[idx]))
				if bool(res.get("ok", false)):
					_show_toast(str(res.get("msg", "")))
					_refresh_all()
	)
	fleet_doctrine_row.add_child(fleet_doctrine_option)

	fleet_mission_box = VBoxContainer.new()
	fleet_mission_box.add_theme_constant_override("separation", 4)
	fleet_mission_box.visible = false
	fleet_detail_box.add_child(fleet_mission_box)
	fleet_mission_lbl = Label.new()
	fleet_mission_lbl.text = "Patrol: None"
	fleet_mission_lbl.clip_text = true
	fleet_mission_lbl.add_theme_font_size_override("font_size", 11)
	fleet_mission_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	fleet_mission_box.add_child(fleet_mission_lbl)
	var m_btn_row := HBoxContainer.new()
	m_btn_row.add_theme_constant_override("separation", 4)
	fleet_mission_box.add_child(m_btn_row)
	fleet_sweep_btn = Button.new()
	fleet_sweep_btn.text = "Sweep Here"
	fleet_sweep_btn.tooltip_text = "Sweep current system with active gravitic sensors (reveals hidden pirate bases, Q-ships & raiders)."
	fleet_sweep_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fleet_sweep_btn.pressed.connect(func() -> void:
		if state == null or selected_fleet_id == "" or not state.fleets.has(selected_fleet_id):
			return
		var flt_s: Dictionary = state.fleets[selected_fleet_id]
		if PatrolOpsType.is_investigating(flt_s):
			PatrolOpsType.cancel_investigate(flt_s)
			_show_toast("%s active sweep cancelled." % str(flt_s.get("name", "Fleet")))
		else:
			var cur_sid: String = str(flt_s["transit_to"]) if str(flt_s.get("transit_to", "")) != "" else str(flt_s.get("system_id", ""))
			var res: Dictionary = PatrolOpsType.order_investigate_system(state, selected_fleet_id, cur_sid)
			_show_toast(str(res.get("msg", "")))
		_refresh_all(true)
		queue_redraw()
	)
	m_btn_row.add_child(fleet_sweep_btn)
	fleet_patrol_mode_btn = Button.new()
	fleet_patrol_mode_btn.text = "Loop"
	fleet_patrol_mode_btn.tooltip_text = "Toggle between circular Loop and Back-and-Forth patrol."
	fleet_patrol_mode_btn.pressed.connect(func() -> void:
		if state != null and selected_fleet_id != "":
			var res: Dictionary = PatrolOpsType.toggle_patrol_mode(state, selected_fleet_id)
			_show_toast(str(res.get("msg", "")))
			_refresh_inspector()
			queue_redraw()
	)
	m_btn_row.add_child(fleet_patrol_mode_btn)
	fleet_patrol_pause_btn = Button.new()
	fleet_patrol_pause_btn.text = "Pause"
	fleet_patrol_pause_btn.pressed.connect(func() -> void:
		if state == null or selected_fleet_id == "" or not state.fleets.has(selected_fleet_id):
			return
		var flt_p: Dictionary = state.fleets[selected_fleet_id]
		var res: Dictionary = PatrolOpsType.set_patrol_paused(state, selected_fleet_id, PatrolOpsType.is_patrolling(flt_p))
		_show_toast(str(res.get("msg", "")))
		_refresh_all(true)
		queue_redraw()
	)
	m_btn_row.add_child(fleet_patrol_pause_btn)
	fleet_patrol_clear_btn = Button.new()
	fleet_patrol_clear_btn.text = "Clear"
	fleet_patrol_clear_btn.pressed.connect(func() -> void:
		if state != null and selected_fleet_id != "":
			var res: Dictionary = PatrolOpsType.clear_patrol(state, selected_fleet_id)
			_show_toast(str(res.get("msg", "")))
			_refresh_all(true)
			queue_redraw()
	)
	m_btn_row.add_child(fleet_patrol_clear_btn)

	var sh_hdr_row := HBoxContainer.new()
	sh_hdr_row.add_theme_constant_override("separation", 6)
	fleet_detail_box.add_child(sh_hdr_row)
	_inspector_ships_hdr_lbl = Label.new()
	_inspector_ships_hdr_lbl.text = "COMBAT ROSTER"
	_inspector_ships_hdr_lbl.clip_text = true
	_inspector_ships_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inspector_ships_hdr_lbl.add_theme_font_size_override("font_size", 11)
	_inspector_ships_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	sh_hdr_row.add_child(_inspector_ships_hdr_lbl)

	inspector_ships_pager = CicPagedListType.new(6, 1, 3)
	fleet_detail_box.add_child(inspector_ships_pager)
	inspector_ships_pager.attach_pager_to(sh_hdr_row)
	inspector_ships_box = inspector_ships_pager.content_box as VBoxContainer

	fleet_convoy_btn = Button.new()
	fleet_convoy_btn.text = "Request Supply Convoy (BuLog)"
	fleet_convoy_btn.pressed.connect(func() -> void:
		if selected_fleet_id != "":
			_open_convoy_modal(selected_fleet_id, "")
	)
	fleet_detail_box.add_child(fleet_convoy_btn)
	fleet_turnaround_btn = Button.new()
	fleet_turnaround_btn.text = "Emergency Turnaround (Rush Refit)"
	fleet_turnaround_btn.tooltip_text = "Accelerate drydock repairs (+75%%) and magazine replenishment (+60%%) at 1.5x Spares cost and -12 readiness."
	fleet_turnaround_btn.pressed.connect(func() -> void:
		if state != null and selected_fleet_id != "" and state.fleets.has(selected_fleet_id):
			var flt_t: Dictionary = state.fleets[selected_fleet_id]
			var res: Dictionary = BuShipsType.toggle_emergency_turnaround(state, flt_t)
			_show_toast(str(res.get("msg", "")))
			_refresh_inspector()
	)
	fleet_turnaround_btn.visible = false
	fleet_detail_box.add_child(fleet_turnaround_btn)
	fleet_tech_refit_btn = Button.new()
	fleet_tech_refit_btn.text = "BuRes Tech Refit"
	fleet_tech_refit_btn.tooltip_text = "Queue quick BuRes tech upgrade refits for outdated ships in this fleet at a friendly Shipyard or Depot."
	fleet_tech_refit_btn.pressed.connect(func() -> void:
		if state != null and selected_fleet_id != "" and state.fleets.has(selected_fleet_id):
			var flt_tr: Dictionary = state.fleets[selected_fleet_id]
			var res_tr: Dictionary = BuShipsType.queue_fleet_tech_refit(state, state.player_faction, str(flt_tr.get("system_id", "")), selected_fleet_id)
			_show_toast(str(res_tr.get("msg", "")))
			_refresh_all(true)
	)
	fleet_tech_refit_btn.visible = false
	fleet_detail_box.add_child(fleet_tech_refit_btn)

	var flt_btn_row := HBoxContainer.new()
	flt_btn_row.add_theme_constant_override("separation", 6)
	fleet_detail_box.add_child(flt_btn_row)
	fleet_reorg_btn = Button.new()
	fleet_reorg_btn.text = "Reorganize"
	fleet_reorg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fleet_reorg_btn.pressed.connect(func() -> void:
		if selected_fleet_id != "":
			_open_fleet_org_modal(selected_fleet_id)
	)
	flt_btn_row.add_child(fleet_reorg_btn)

	cancel_route_btn = Button.new()
	cancel_route_btn.text = "Hold / Cancel Route"
	cancel_route_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_route_btn.visible = false
	cancel_route_btn.pressed.connect(func() -> void:
		if state != null and selected_fleet_id != "":
			state.cancel_fleet_route(selected_fleet_id)
			_invalidate_hover_route_cache()
			_refresh_all(true)
			queue_redraw()
	)
	flt_btn_row.add_child(cancel_route_btn)

	fleet_qship_btn = Button.new()
	fleet_qship_btn.text = "Disguise: Merchant Transponder [OFF]"
	fleet_qship_btn.visible = false
	fleet_qship_btn.pressed.connect(func() -> void:
		if state != null and selected_fleet_id != "":
			var res := state.toggle_fleet_qship_disguise(selected_fleet_id)
			_show_toast(str(res.get("msg", "")))
			_refresh_all(true)
			queue_redraw()
	)
	fleet_detail_box.add_child(fleet_qship_btn)

	# AUTO-RETRACTING BOTTOM PANEL: STAR SYSTEM TELEMETRY DOCK
	bottom_system_panel = MilspecPanelType.new(false, true, 12.0, 8.0)
	bottom_system_panel.bracket_length = 7.0
	bottom_system_panel.visible = false
	bottom_system_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	bottom_system_panel.anchor_left = 0.0
	bottom_system_panel.anchor_right = 1.0
	bottom_system_panel.anchor_top = 1.0
	bottom_system_panel.anchor_bottom = 1.0
	bottom_system_panel.offset_left = 12.0
	bottom_system_panel.offset_right = -12.0
	bottom_system_panel.offset_top = -196.0
	bottom_system_panel.offset_bottom = -10.0
	add_child(bottom_system_panel)

	var bsp_v := VBoxContainer.new()
	bsp_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bsp_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bsp_v.add_theme_constant_override("separation", 6)
	bottom_system_panel.add_child(bsp_v)

	var bsp_hdr := HBoxContainer.new()
	bsp_hdr.add_theme_constant_override("separation", 10)
	bsp_v.add_child(bsp_hdr)
	sys_panel_title = Label.new()
	sys_panel_title.text = "STAR SYSTEM"
	sys_panel_title.add_theme_font_size_override("font_size", 14)
	bsp_hdr.add_child(sys_panel_title)
	sys_panel_sub = Label.new()
	sys_panel_sub.text = ""
	sys_panel_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sys_panel_sub.add_theme_font_size_override("font_size", 12)
	bsp_hdr.add_child(sys_panel_sub)
	sys_panel_owner = Label.new()
	sys_panel_owner.text = ""
	sys_panel_owner.add_theme_font_size_override("font_size", 12)
	bsp_hdr.add_child(sys_panel_owner)
	var bsp_close := Button.new()
	bsp_close.text = "✕ Close"
	bsp_close.pressed.connect(_close_system_panel)
	bsp_hdr.add_child(bsp_close)

	bsp_v.add_child(HSeparator.new())

	var bsp_cols := HBoxContainer.new()
	bsp_cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bsp_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bsp_cols.add_theme_constant_override("separation", 12)
	bsp_v.add_child(bsp_cols)

	# Column 1: Infrastructure & Output Telemetry
	system_infra_body = RichTextLabel.new()
	system_infra_body.bbcode_enabled = true
	system_infra_body.fit_content = true
	system_infra_body.scroll_active = false
	system_infra_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	system_infra_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	system_infra_body.size_flags_stretch_ratio = 1.25
	system_infra_body.add_theme_font_size_override("normal_font_size", 12)
	bsp_cols.add_child(system_infra_body)
	inspector_body = system_infra_body

	bsp_cols.add_child(VSeparator.new())

	# Column 2: Fleets in Orbit
	var col2_v := VBoxContainer.new()
	col2_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col2_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col2_v.size_flags_stretch_ratio = 1.0
	col2_v.add_theme_constant_override("separation", 4)
	bsp_cols.add_child(col2_v)
	var col2_hdr_row := HBoxContainer.new()
	col2_hdr_row.add_theme_constant_override("separation", 6)
	col2_v.add_child(col2_hdr_row)
	_system_orbit_hdr_lbl = Label.new()
	_system_orbit_hdr_lbl.text = "FLEETS IN ORBIT:"
	_system_orbit_hdr_lbl.clip_text = true
	_system_orbit_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_system_orbit_hdr_lbl.add_theme_font_size_override("font_size", 11)
	_system_orbit_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	col2_hdr_row.add_child(_system_orbit_hdr_lbl)
	system_orbit_pager = CicPagedListType.new(4, 1, 4)
	col2_v.add_child(system_orbit_pager)
	system_orbit_pager.attach_pager_to(col2_hdr_row)
	system_orbit_box = system_orbit_pager.content_box as VBoxContainer

	bsp_cols.add_child(VSeparator.new())

	# Column 3: Admiralty Orders & System Actions (zero-scroll compact layout)
	inspector_actions_box = VBoxContainer.new()
	inspector_actions_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inspector_actions_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inspector_actions_box.size_flags_stretch_ratio = 1.0
	inspector_actions_box.add_theme_constant_override("separation", 3)
	bsp_cols.add_child(inspector_actions_box)

	# Right-click Context Menu + Critic Fix #3 Sub-Menus (Special Ops / Fleet Doctrine)
	map_context_menu = PopupMenu.new()
	map_context_menu.id_pressed.connect(_on_context_menu_id_pressed)
	add_child(map_context_menu)
	map_ctx_specops_menu = PopupMenu.new()
	map_ctx_specops_menu.name = "SpecialOpsSubmenu"
	map_ctx_specops_menu.id_pressed.connect(_on_context_menu_id_pressed)
	map_context_menu.add_child(map_ctx_specops_menu)
	map_ctx_doctrine_menu = PopupMenu.new()
	map_ctx_doctrine_menu.name = "FleetDoctrineSubmenu"
	map_ctx_doctrine_menu.id_pressed.connect(_on_context_menu_id_pressed)
	map_context_menu.add_child(map_ctx_doctrine_menu)

	# In-Situ BuLog Fast Transport Dispatch Modal
	quick_convoy_modal = QuickConvoyModalType.new()
	quick_convoy_modal.convoy_dispatched.connect(func(msg: String) -> void:
		if msg != "":
			_show_toast(msg)
		_refresh_all(true)
		queue_redraw()
	)
	quick_convoy_modal.closed.connect(func() -> void:
		_refresh_all(true)
		queue_redraw()
	)
	add_child(quick_convoy_modal)

	# Clickable Visual Cue when fresh Monthly ONI Intelligence Dossiers are ready
	oni_dossier_cue_btn = Button.new()
	oni_dossier_cue_btn.anchor_left = 0.5
	oni_dossier_cue_btn.anchor_right = 0.5
	oni_dossier_cue_btn.anchor_top = 0.0
	oni_dossier_cue_btn.anchor_bottom = 0.0
	oni_dossier_cue_btn.offset_left = -195.0
	oni_dossier_cue_btn.offset_right = 195.0
	oni_dossier_cue_btn.offset_top = 48.0
	oni_dossier_cue_btn.offset_bottom = 82.0
	oni_dossier_cue_btn.text = "QUARTERLY ONI INTEL DOSSIERS READY — Click to Review"
	oni_dossier_cue_btn.icon = StrategicIconsType.get_icon("oni", Color(0.95, 0.62, 1.0))
	oni_dossier_cue_btn.tooltip_text = "Fresh quarterly Office of Naval Intelligence dossiers have arrived. Click to open ONI Dossiers (mute in Alerts)."
	oni_dossier_cue_btn.add_theme_stylebox_override("normal", _panel_style(Color(0.11, 0.05, 0.19, 0.94), Color(0.88, 0.48, 1.0, 0.95)))
	oni_dossier_cue_btn.add_theme_stylebox_override("hover", _panel_style(Color(0.18, 0.08, 0.28, 0.98), Color(1.0, 0.72, 1.0, 1.0)))
	oni_dossier_cue_btn.add_theme_color_override("font_color", Color(0.96, 0.80, 1.0))
	oni_dossier_cue_btn.visible = false
	oni_dossier_cue_btn.pressed.connect(_open_oni_dossiers)
	add_child(oni_dossier_cue_btn)

	# Build 152: Slim top-center Galactic Event Cue Banner (Zero new Bureaus)
	galactic_event_cue_btn = Button.new()
	galactic_event_cue_btn.anchor_left = 0.5
	galactic_event_cue_btn.anchor_right = 0.5
	galactic_event_cue_btn.anchor_top = 0.0
	galactic_event_cue_btn.anchor_bottom = 0.0
	galactic_event_cue_btn.offset_left = -245.0
	galactic_event_cue_btn.offset_right = 245.0
	galactic_event_cue_btn.offset_top = 86.0
	galactic_event_cue_btn.offset_bottom = 118.0
	galactic_event_cue_btn.text = "✦ GALACTIC EVENT — Click for Admiralty Decision"
	galactic_event_cue_btn.tooltip_text = "A major 3-Act Honorverse Galactic Event requires your Admiralty decision."
	galactic_event_cue_btn.add_theme_stylebox_override("normal", _panel_style(Color(0.20, 0.14, 0.04, 0.94), Color(1.0, 0.80, 0.34, 0.96)))
	galactic_event_cue_btn.add_theme_stylebox_override("hover", _panel_style(Color(0.28, 0.20, 0.06, 0.98), Color(1.0, 0.92, 0.55, 1.0)))
	galactic_event_cue_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68))
	galactic_event_cue_btn.visible = false
	galactic_event_cue_btn.pressed.connect(_show_galactic_event_modal)
	add_child(galactic_event_cue_btn)

	# Hidden legacy build badge (build number now renders cleanly inside bottom_telemetry_bar)
	build_version_lbl = Label.new()
	build_version_lbl.visible = false
	build_version_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(build_version_lbl)

	# Build 117: Missing Prospector Amber Alert Banner
	missing_prospector_banner = MilspecPanelType.new(true, true, 10.0, 6.0)
	missing_prospector_banner.bracket_length = 6.0
	missing_prospector_banner.anchor_left = 0.5
	missing_prospector_banner.anchor_right = 0.5
	missing_prospector_banner.anchor_top = 0.0
	missing_prospector_banner.anchor_bottom = 0.0
	missing_prospector_banner.offset_left = -280.0
	missing_prospector_banner.offset_right = 280.0
	missing_prospector_banner.offset_top = 88.0
	missing_prospector_banner.offset_bottom = 126.0
	missing_prospector_banner.visible = false
	add_child(missing_prospector_banner)
	var mp_hb := HBoxContainer.new()
	mp_hb.add_theme_constant_override("separation", 8)
	missing_prospector_banner.add_child(mp_hb)
	missing_prospector_btn = Button.new()
	missing_prospector_btn.flat = true
	missing_prospector_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	missing_prospector_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	missing_prospector_btn.clip_text = true
	missing_prospector_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	missing_prospector_btn.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	missing_prospector_btn.tooltip_text = "Click to center the Star Map on the prospector's last-known star system."
	missing_prospector_btn.pressed.connect(_on_missing_prospector_banner_clicked)
	mp_hb.add_child(missing_prospector_btn)
	var mp_close := Button.new()
	mp_close.text = "x"
	mp_close.flat = true
	mp_close.tooltip_text = "Dismiss alert"
	mp_close.add_theme_color_override("font_color", Color(1.0, 0.72, 0.45))
	mp_close.pressed.connect(_dismiss_missing_prospector_banner)
	mp_hb.add_child(mp_close)

	# Status toast banner (center-top, below ONI cue)
	status_toast_lbl = Label.new()
	status_toast_lbl.anchor_left = 0.5
	status_toast_lbl.anchor_right = 0.5
	status_toast_lbl.anchor_top = 0.0
	status_toast_lbl.anchor_bottom = 0.0
	status_toast_lbl.offset_left = -280.0
	status_toast_lbl.offset_right = 280.0
	status_toast_lbl.offset_top = 88.0
	status_toast_lbl.offset_bottom = 114.0
	status_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	status_toast_lbl.visible = false
	add_child(status_toast_lbl)

	# Click-blocking dim backdrop for inline modals (Encounter, Flashpoint, Galactic Event, Neutral Supply)
	modal_dim_backdrop = ColorRect.new()
	modal_dim_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_dim_backdrop.color = Color(0.01, 0.02, 0.04, 0.54)
	modal_dim_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_dim_backdrop.visible = false
	add_child(modal_dim_backdrop)

	# Battle Encounter Modal (Command Battle vs. Auto-Resolve)
	encounter_panel = MilspecPanelType.new(false, true, 16.0, 14.0)
	encounter_panel.anchor_left = 0.5
	encounter_panel.anchor_right = 0.5
	encounter_panel.anchor_top = 0.5
	encounter_panel.anchor_bottom = 0.5
	encounter_panel.offset_left = -425.0
	encounter_panel.offset_right = 425.0
	encounter_panel.offset_top = -296.0
	encounter_panel.offset_bottom = 296.0
	encounter_panel.visible = false
	add_child(encounter_panel)

	var enc_v := VBoxContainer.new()
	enc_v.add_theme_constant_override("separation", 8)
	encounter_panel.add_child(enc_v)
	encounter_hdr = Label.new()
	encounter_hdr.text = "HOSTILE FLEET ENGAGEMENT"
	encounter_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	encounter_hdr.add_theme_font_size_override("font_size", 17)
	encounter_hdr.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
	enc_v.add_child(encounter_hdr)
	encounter_dossier_panel = BattleDossierPanelType.new()
	encounter_dossier_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	encounter_dossier_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enc_v.add_child(encounter_dossier_panel)
	var enc_btns := HBoxContainer.new()
	enc_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	enc_btns.add_theme_constant_override("separation", 14)
	enc_v.add_child(enc_btns)
	encounter_cmd_btn = Button.new()
	encounter_cmd_btn.text = "Command Battle (Tactical)"
	encounter_cmd_btn.custom_minimum_size = Vector2(220.0, 36.0)
	encounter_cmd_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.65))
	encounter_cmd_btn.pressed.connect(_on_command_battle_pressed)
	enc_btns.add_child(encounter_cmd_btn)
	encounter_auto_btn = Button.new()
	encounter_auto_btn.text = "Auto-Resolve"
	encounter_auto_btn.custom_minimum_size = Vector2(180.0, 36.0)
	encounter_auto_btn.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	encounter_auto_btn.pressed.connect(_on_auto_resolve_pressed)
	enc_btns.add_child(encounter_auto_btn)
	var enc_btns2 := HBoxContainer.new()
	enc_btns2.alignment = BoxContainer.ALIGNMENT_CENTER
	enc_btns2.add_theme_constant_override("separation", 14)
	enc_v.add_child(enc_btns2)
	encounter_inspect_btn = Button.new()
	encounter_inspect_btn.text = "Inspect System (Orrery)"
	encounter_inspect_btn.custom_minimum_size = Vector2(220.0, 32.0)
	encounter_inspect_btn.add_theme_color_override("font_color", Color(0.48, 0.90, 1.0))
	encounter_inspect_btn.tooltip_text = "Zoom into the star system orrery (paused) to survey the lay of the land before deciding."
	encounter_inspect_btn.pressed.connect(_on_inspect_encounter_system_pressed)
	enc_btns2.add_child(encounter_inspect_btn)
	encounter_retreat_btn = Button.new()
	encounter_retreat_btn.text = "Retreat (Disengage)"
	encounter_retreat_btn.custom_minimum_size = Vector2(180.0, 32.0)
	encounter_retreat_btn.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98))
	encounter_retreat_btn.pressed.connect(_on_retreat_encounter_pressed)
	enc_btns2.add_child(encounter_retreat_btn)

	# Build 130: Slim top-center banner while inspecting a battle's star system orrery
	encounter_recon_banner = MilspecPanelType.new(true, true, 12.0, 6.0)
	encounter_recon_banner.anchor_left = 0.5
	encounter_recon_banner.anchor_right = 0.5
	encounter_recon_banner.anchor_top = 0.0
	encounter_recon_banner.anchor_bottom = 0.0
	encounter_recon_banner.offset_left = -210.0
	encounter_recon_banner.offset_right = 210.0
	encounter_recon_banner.offset_top = 96.0
	encounter_recon_banner.offset_bottom = 140.0
	encounter_recon_banner.visible = false
	add_child(encounter_recon_banner)
	var recon_row := HBoxContainer.new()
	recon_row.alignment = BoxContainer.ALIGNMENT_CENTER
	recon_row.add_theme_constant_override("separation", 12)
	encounter_recon_banner.add_child(recon_row)
	var recon_lbl := Label.new()
	recon_lbl.text = "BATTLE RECON (PAUSED)"
	recon_lbl.add_theme_font_size_override("font_size", 12)
	recon_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.34))
	recon_row.add_child(recon_lbl)
	encounter_recon_btn = Button.new()
	encounter_recon_btn.text = "RETURN TO BATTLE DECISION"
	encounter_recon_btn.custom_minimum_size = Vector2(210.0, 28.0)
	encounter_recon_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.65))
	encounter_recon_btn.pressed.connect(_return_to_encounter_decision)
	recon_row.add_child(encounter_recon_btn)

	# Build 228: Slim top-center banner while inspecting a neutral port supply decision (paused)
	neutral_supply_recon_banner = MilspecPanelType.new(true, true, 12.0, 6.0)
	neutral_supply_recon_banner.anchor_left = 0.5
	neutral_supply_recon_banner.anchor_right = 0.5
	neutral_supply_recon_banner.anchor_top = 0.0
	neutral_supply_recon_banner.anchor_bottom = 0.0
	neutral_supply_recon_banner.offset_left = -235.0
	neutral_supply_recon_banner.offset_right = 235.0
	neutral_supply_recon_banner.offset_top = 96.0
	neutral_supply_recon_banner.offset_bottom = 140.0
	neutral_supply_recon_banner.visible = false
	add_child(neutral_supply_recon_banner)
	var ns_recon_row := HBoxContainer.new()
	ns_recon_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ns_recon_row.add_theme_constant_override("separation", 12)
	neutral_supply_recon_banner.add_child(ns_recon_row)
	var ns_recon_lbl := Label.new()
	ns_recon_lbl.text = "NEUTRAL PORT SUPPLY (PAUSED)"
	ns_recon_lbl.add_theme_font_size_override("font_size", 12)
	ns_recon_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42))
	ns_recon_row.add_child(ns_recon_lbl)
	neutral_supply_recon_btn = Button.new()
	neutral_supply_recon_btn.text = "RETURN TO SUPPLY DECISION"
	neutral_supply_recon_btn.custom_minimum_size = Vector2(210.0, 28.0)
	neutral_supply_recon_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.65))
	neutral_supply_recon_btn.pressed.connect(_return_to_neutral_supply_decision)
	ns_recon_row.add_child(neutral_supply_recon_btn)

	# Build 322: Crisp corner Auto-Slow / Soft-Pause alert callout (bottom-right, inset left of right_command_panel)
	auto_slow_panel = MilspecPanelType.new(true, true, 10.0, 7.0)
	auto_slow_panel.bracket_length = 5.0
	auto_slow_panel.anchor_left = 1.0
	auto_slow_panel.anchor_right = 1.0
	auto_slow_panel.anchor_top = 1.0
	auto_slow_panel.anchor_bottom = 1.0
	auto_slow_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	auto_slow_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	auto_slow_panel.offset_left = -356.0
	auto_slow_panel.offset_right = -12.0
	auto_slow_panel.offset_top = -34.0
	auto_slow_panel.offset_bottom = -34.0
	auto_slow_panel.custom_minimum_size = Vector2(318.0, 0.0)
	auto_slow_panel.visible = false
	add_child(auto_slow_panel)
	var as_v := VBoxContainer.new()
	as_v.add_theme_constant_override("separation", 3)
	auto_slow_panel.add_child(as_v)
	var as_hr := HBoxContainer.new()
	as_hr.add_theme_constant_override("separation", 6)
	as_v.add_child(as_hr)
	_auto_slow_hdr_lbl = Label.new()
	_auto_slow_hdr_lbl.text = "AUTO-SLOW 0.5x"
	_auto_slow_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_auto_slow_hdr_lbl.add_theme_font_size_override("font_size", 11)
	_auto_slow_hdr_lbl.add_theme_color_override("font_color", Color(0.96, 0.68, 0.22))
	CicThemeType.apply_bold(_auto_slow_hdr_lbl)
	as_hr.add_child(_auto_slow_hdr_lbl)
	_auto_slow_focus_btn = Button.new()
	_auto_slow_focus_btn.text = "Focus"
	_auto_slow_focus_btn.add_theme_font_size_override("font_size", 10)
	_auto_slow_focus_btn.pressed.connect(func() -> void:
		if state != null and _auto_slow_sys_id != "" and state.systems.has(_auto_slow_sys_id):
			if system_view_active:
				open_system_view(_auto_slow_sys_id, false, true)
			else:
				_cam_target_world = Vector2((state.systems[_auto_slow_sys_id] as Dictionary)["pos"])
				_cam_pan_lerping = true
				selected_sys_id = _auto_slow_sys_id
				_refresh_inspector()
				_sync_panel_visibility()
				queue_redraw()
		if auto_slow_panel != null:
			auto_slow_panel.visible = false
	)
	as_hr.add_child(_auto_slow_focus_btn)
	var as_close := Button.new()
	as_close.text = "✕"
	as_close.custom_minimum_size = Vector2(20.0, 18.0)
	as_close.add_theme_font_size_override("font_size", 10)
	as_close.pressed.connect(func() -> void:
		_auto_slow_timer = 0.0
		if auto_slow_panel != null:
			auto_slow_panel.visible = false
	)
	as_hr.add_child(as_close)
	_auto_slow_body_lbl = Label.new()
	_auto_slow_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_auto_slow_body_lbl.add_theme_font_size_override("font_size", 10)
	_auto_slow_body_lbl.add_theme_color_override("font_color", CicThemeType.token("text_main"))
	as_v.add_child(_auto_slow_body_lbl)

	# Build 151: Detached Character Flashpoint Briefing Modal
	flashpoint_panel = MilspecPanelType.new(false, true, 16.0, 14.0)
	flashpoint_panel.anchor_left = 0.5
	flashpoint_panel.anchor_right = 0.5
	flashpoint_panel.anchor_top = 0.5
	flashpoint_panel.anchor_bottom = 0.5
	flashpoint_panel.offset_left = -320.0
	flashpoint_panel.offset_right = 320.0
	flashpoint_panel.offset_top = -215.0
	flashpoint_panel.offset_bottom = 215.0
	flashpoint_panel.visible = false
	add_child(flashpoint_panel)
	var fp_v := VBoxContainer.new()
	fp_v.add_theme_constant_override("separation", 8)
	flashpoint_panel.add_child(fp_v)
	flashpoint_hdr = Label.new()
	flashpoint_hdr.text = "DETACHED FLASHPOINT BRIEFING"
	flashpoint_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flashpoint_hdr.add_theme_font_size_override("font_size", 17)
	flashpoint_hdr.add_theme_color_override("font_color", Color(0.55, 0.96, 1.0))
	fp_v.add_child(flashpoint_hdr)
	flashpoint_body = RichTextLabel.new()
	flashpoint_body.bbcode_enabled = true
	flashpoint_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fp_v.add_child(flashpoint_body)
	var fp_btns1 := HBoxContainer.new()
	fp_btns1.alignment = BoxContainer.ALIGNMENT_CENTER
	fp_btns1.add_theme_constant_override("separation", 12)
	fp_v.add_child(fp_btns1)
	flashpoint_cmd_btn = Button.new()
	flashpoint_cmd_btn.text = "Command Mission (Tactical)"
	flashpoint_cmd_btn.custom_minimum_size = Vector2(220.0, 34.0)
	flashpoint_cmd_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.65))
	flashpoint_cmd_btn.pressed.connect(_on_flashpoint_command_pressed)
	fp_btns1.add_child(flashpoint_cmd_btn)
	flashpoint_auto_btn = Button.new()
	flashpoint_auto_btn.text = "Auto-Resolve (~65%)"
	flashpoint_auto_btn.custom_minimum_size = Vector2(190.0, 34.0)
	flashpoint_auto_btn.add_theme_color_override("font_color", Color(1.0, 0.85, 0.42))
	flashpoint_auto_btn.pressed.connect(_on_flashpoint_auto_pressed)
	fp_btns1.add_child(flashpoint_auto_btn)
	var fp_btns2 := HBoxContainer.new()
	fp_btns2.alignment = BoxContainer.ALIGNMENT_CENTER
	fp_btns2.add_theme_constant_override("separation", 12)
	fp_v.add_child(fp_btns2)
	flashpoint_decline_btn = Button.new()
	flashpoint_decline_btn.text = "Stand Down (Decline)"
	flashpoint_decline_btn.custom_minimum_size = Vector2(190.0, 30.0)
	flashpoint_decline_btn.add_theme_color_override("font_color", Color(0.96, 0.62, 0.56))
	flashpoint_decline_btn.pressed.connect(_on_flashpoint_decline_pressed)
	fp_btns2.add_child(flashpoint_decline_btn)
	flashpoint_close_btn = Button.new()
	flashpoint_close_btn.text = "Decide Later"
	flashpoint_close_btn.custom_minimum_size = Vector2(150.0, 30.0)
	flashpoint_close_btn.pressed.connect(func() -> void:
		if flashpoint_panel != null:
			flashpoint_panel.visible = false
		_sync_modal_backdrop()
	)
	fp_btns2.add_child(flashpoint_close_btn)

	# Build 152 / Build 378: Grounded 3-Act Galactic Event Decision Modal with Widescreen Art Banner & Effect Chips
	galactic_event_panel = MilspecPanelType.new(false, true, 16.0, 14.0)
	galactic_event_panel.anchor_left = 0.5
	galactic_event_panel.anchor_right = 0.5
	galactic_event_panel.anchor_top = 0.5
	galactic_event_panel.anchor_bottom = 0.5
	galactic_event_panel.offset_left = -380.0
	galactic_event_panel.offset_right = 380.0
	galactic_event_panel.offset_top = -310.0
	galactic_event_panel.offset_bottom = 310.0
	galactic_event_panel.visible = false
	add_child(galactic_event_panel)
	var ge_v := VBoxContainer.new()
	ge_v.add_theme_constant_override("separation", 7)
	galactic_event_panel.add_child(ge_v)
	var ge_hdr_row := HBoxContainer.new()
	ge_hdr_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ge_hdr_row.add_theme_constant_override("separation", 10)
	ge_v.add_child(ge_hdr_row)
	var ge_tag_box := PanelContainer.new()
	var ge_tag_sb := StyleBoxFlat.new()
	ge_tag_sb.bg_color = Color(0.08, 0.14, 0.22, 0.92)
	ge_tag_sb.border_color = Color(0.45, 0.72, 0.92, 0.75)
	ge_tag_sb.set_border_width_all(1)
	ge_tag_sb.set_corner_radius_all(4)
	ge_tag_sb.content_margin_left = 8.0
	ge_tag_sb.content_margin_right = 8.0
	ge_tag_sb.content_margin_top = 2.0
	ge_tag_sb.content_margin_bottom = 2.0
	ge_tag_box.add_theme_stylebox_override("panel", ge_tag_sb)
	galactic_event_tag_lbl = Label.new()
	galactic_event_tag_lbl.text = "GALACTIC CRISIS"
	galactic_event_tag_lbl.add_theme_font_size_override("font_size", 11)
	galactic_event_tag_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.42))
	ge_tag_box.add_child(galactic_event_tag_lbl)
	ge_hdr_row.add_child(ge_tag_box)
	galactic_event_hdr = Label.new()
	galactic_event_hdr.text = "✦ GALACTIC EVENT"
	galactic_event_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	galactic_event_hdr.add_theme_font_size_override("font_size", 17)
	galactic_event_hdr.add_theme_color_override("font_color", Color(1.0, 0.85, 0.42))
	ge_hdr_row.add_child(galactic_event_hdr)
	galactic_event_sub = Label.new()
	galactic_event_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	galactic_event_sub.add_theme_font_size_override("font_size", 12)
	galactic_event_sub.add_theme_color_override("font_color", Color(0.62, 0.90, 1.0))
	ge_v.add_child(galactic_event_sub)
	# Widescreen Event Art Banner (680x148 framed slot with stylized tactical fallback when plate is absent)
	galactic_event_banner_frame = PanelContainer.new()
	galactic_event_banner_frame.custom_minimum_size = Vector2(0.0, 148.0)
	galactic_event_banner_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ge_ban_sb := StyleBoxFlat.new()
	ge_ban_sb.bg_color = Color(0.04, 0.08, 0.14, 0.96)
	ge_ban_sb.border_color = Color(0.32, 0.54, 0.76, 0.72)
	ge_ban_sb.set_border_width_all(1)
	ge_ban_sb.set_corner_radius_all(4)
	ge_ban_sb.content_margin_left = 2.0
	ge_ban_sb.content_margin_right = 2.0
	ge_ban_sb.content_margin_top = 2.0
	ge_ban_sb.content_margin_bottom = 2.0
	galactic_event_banner_frame.add_theme_stylebox_override("panel", ge_ban_sb)
	ge_v.add_child(galactic_event_banner_frame)
	galactic_event_art = TextureRect.new()
	galactic_event_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	galactic_event_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	galactic_event_art.custom_minimum_size = Vector2(0.0, 144.0)
	galactic_event_art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	galactic_event_art.visible = false
	galactic_event_banner_frame.add_child(galactic_event_art)
	galactic_event_art_fallback = PanelContainer.new()
	galactic_event_art_fallback.custom_minimum_size = Vector2(0.0, 44.0)
	galactic_event_art_fallback.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ge_fb_sb := StyleBoxFlat.new()
	ge_fb_sb.bg_color = Color(0.06, 0.11, 0.19, 0.92)
	ge_fb_sb.border_color = Color(0.24, 0.45, 0.66, 0.45)
	ge_fb_sb.set_border_width_all(1)
	ge_fb_sb.content_margin_left = 12.0
	ge_fb_sb.content_margin_right = 12.0
	ge_fb_sb.content_margin_top = 8.0
	ge_fb_sb.content_margin_bottom = 8.0
	galactic_event_art_fallback.add_theme_stylebox_override("panel", ge_fb_sb)
	galactic_event_art_fallback_lbl = Label.new()
	galactic_event_art_fallback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	galactic_event_art_fallback_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	galactic_event_art_fallback_lbl.add_theme_font_size_override("font_size", 12)
	galactic_event_art_fallback_lbl.add_theme_color_override("font_color", Color(0.58, 0.80, 0.96, 0.90))
	galactic_event_art_fallback.add_child(galactic_event_art_fallback_lbl)
	galactic_event_banner_frame.add_child(galactic_event_art_fallback)
	galactic_event_body = RichTextLabel.new()
	galactic_event_body.bbcode_enabled = true
	galactic_event_body.fit_content = true
	galactic_event_body.scroll_active = false
	galactic_event_body.custom_minimum_size = Vector2(0.0, 74.0)
	ge_v.add_child(galactic_event_body)
	galactic_event_choices_box = VBoxContainer.new()
	galactic_event_choices_box.add_theme_constant_override("separation", 7)
	galactic_event_choices_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ge_v.add_child(galactic_event_choices_box)
	var ge_foot := HBoxContainer.new()
	ge_foot.alignment = BoxContainer.ALIGNMENT_CENTER
	ge_v.add_child(ge_foot)
	galactic_event_close_btn = Button.new()
	galactic_event_close_btn.text = "Decide Later"
	galactic_event_close_btn.custom_minimum_size = Vector2(150.0, 28.0)
	galactic_event_close_btn.pressed.connect(func() -> void:
		if galactic_event_panel != null:
			galactic_event_panel.visible = false
		_sync_modal_backdrop()
	)
	ge_foot.add_child(galactic_event_close_btn)

	# Admiralty Bureau Command Drawer (BuPers, BuShips, BuLog, BuRes, Budget)
	bureau_drawer = BureauDrawerType.new()
	bureau_drawer.state_changed.connect(func(msg: String) -> void:
		if msg != "":
			_show_toast(msg)
		_refresh_all(true)
		queue_redraw()
	)
	bureau_drawer.inspect_ship_requested.connect(_open_ship_dossier)
	bureau_drawer.tab_changed.connect(func(_tid: String) -> void: _sync_top_bureau_highlights())
	bureau_drawer.closed.connect(func() -> void:
		_refresh_all(true)
		queue_redraw()
	)
	add_child(bureau_drawer)

	ship_dossier = ShipDossierModalType.new()
	ship_dossier.open_bupers_requested.connect(func(uid: String) -> void:
		if state != null and bureau_drawer != null:
			sim_paused = true
			_update_speed_buttons()
			bureau_drawer.open_bupers_ship(uid, state)
	)
	ship_dossier.state_changed.connect(func(msg: String) -> void:
		if msg != "":
			_show_toast(msg)
		_refresh_all(true)
		queue_redraw()
	)
	add_child(ship_dossier)

	fleet_org_modal = FleetOrgModalType.new()
	fleet_org_modal.changed.connect(func(msg: String) -> void:
		if msg != "":
			_show_toast(msg)
		_invalidate_hover_route_cache()
		_refresh_all(true)
		queue_redraw()
	)
	fleet_org_modal.closed.connect(func() -> void:
		_refresh_all(true)
		queue_redraw()
	)
	add_child(fleet_org_modal)

	victory_modal = VictoryModalType.new()
	victory_modal.closed.connect(func() -> void:
		_refresh_all(true)
		queue_redraw()
	)
	victory_modal.return_to_menu_requested.connect(func() -> void:
		sim_paused = true
		main_menu_requested.emit()
	)
	add_child(victory_modal)

	cycle_briefing_modal = CycleBriefingModalType.new()
	cycle_briefing_modal.closed.connect(func() -> void:
		_sync_modal_backdrop()
		_update_speed_buttons()
		queue_redraw()
	)
	cycle_briefing_modal.focus_system_requested.connect(func(sid: String) -> void:
		_sync_modal_backdrop()
		_update_speed_buttons()
		if state != null and state.systems.has(sid):
			if system_view_active:
				open_system_view(sid)
			else:
				var s: Dictionary = state.systems[sid]
				_cam_target_world = Vector2(s["pos"])
				_cam_pan_lerping = true
				_cam_pan_vel = Vector2.ZERO
				selected_sys_id = sid
				_refresh_inspector()
				queue_redraw()
	)
	cycle_briefing_modal.open_bureau_requested.connect(func(tab_id: String) -> void:
		_sync_modal_backdrop()
		_open_bureau(tab_id)
	)
	cycle_briefing_modal.open_galactic_event_requested.connect(func() -> void:
		_sync_modal_backdrop()
		_show_galactic_event_modal()
	)
	cycle_briefing_modal.open_flashpoint_requested.connect(func() -> void:
		_sync_modal_backdrop()
		_show_flashpoint_modal()
	)
	cycle_briefing_modal.execute_cycle_requested.connect(func(days: float) -> void:
		_start_command_cycle(days)
	)
	add_child(cycle_briefing_modal)

	# Build 410 (Packet 11): Collapsible Right-Edge 4X Admiralty Outliner
	admiralty_outliner = AdmiraltyOutlinerType.new(self)
	admiralty_outliner.anchor_left = 1.0
	admiralty_outliner.anchor_right = 1.0
	admiralty_outliner.anchor_top = 0.0
	admiralty_outliner.anchor_bottom = 0.0
	admiralty_outliner.offset_left = -12.0 - AdmiraltyOutlinerType.EXPANDED_WIDTH
	admiralty_outliner.offset_right = -12.0
	admiralty_outliner.offset_top = 110.0
	admiralty_outliner.fleet_clicked.connect(func(fid: String) -> void:
		_focus_system_or_fleet("", fid)
	)
	admiralty_outliner.system_clicked.connect(func(sid: String) -> void:
		_focus_system_or_fleet(sid, "")
	)
	admiralty_outliner.bureau_requested.connect(func(tab_id: String) -> void:
		_open_bureau(tab_id)
	)
	admiralty_outliner.collapsed_changed.connect(func(_c: bool) -> void:
		_sync_panel_visibility()
	)
	add_child(admiralty_outliner)

	# Build 410 (Packet 11): Dismissible 4-Step First Command Advisor Card
	first_command_advisor = FirstCommandAdvisorType.new()
	first_command_advisor.anchor_left = 0.0
	first_command_advisor.anchor_right = 0.0
	first_command_advisor.anchor_top = 0.0
	first_command_advisor.anchor_bottom = 0.0
	first_command_advisor.offset_left = 12.0
	first_command_advisor.offset_right = 312.0
	first_command_advisor.offset_top = 116.0
	first_command_advisor.visible = false
	first_command_advisor.step_action_requested.connect(_on_advisor_step_action)
	first_command_advisor.dismissed.connect(func() -> void:
		_advisor_active = false
		_sync_panel_visibility()
	)
	add_child(first_command_advisor)

	# Build 410 (Packet 11): 1-Screen Commission Orders Modal (new_campaign only)
	commission_orders_modal = CommissionOrdersModalType.new()
	commission_orders_modal.inspect_home_fleet_requested.connect(func() -> void:
		_sync_modal_backdrop()
		_focus_home_fleet_and_orrery()
	)
	commission_orders_modal.open_buships_requested.connect(func() -> void:
		_sync_modal_backdrop()
		_open_bureau("buships")
	)
	commission_orders_modal.dismissed.connect(func() -> void:
		_sync_modal_backdrop()
		_update_speed_buttons()
	)
	add_child(commission_orders_modal)

	_enforce_modal_z_order()
	_apply_responsive_layout(true)


func _open_objectives_modal() -> void:
	if state == null or victory_modal == null:
		return
	sim_paused = true
	drag_panning = false
	_update_speed_buttons()
	victory_modal.open_objectives(state)


func _check_victory_proclamation() -> void:
	if state == null or victory_modal == null or victory_modal.visible:
		return
	var vs := ConquestSystemType.ensure_victory_state(state)
	if str(vs.get("status", "active")) != "active" and not bool(vs.get("acknowledged", false)):
		sim_paused = true
		drag_panning = false
		if ship_dossier != null:
			ship_dossier.visible = false
		if fleet_org_modal != null:
			fleet_org_modal.visible = false
		if bureau_drawer != null and bureau_drawer.visible:
			bureau_drawer.close_drawer()
		_update_speed_buttons()
		victory_modal.open_proclamation(state)


func _sync_modal_backdrop() -> void:
	if modal_dim_backdrop == null:
		return
	modal_dim_backdrop.visible = (encounter_panel != null and encounter_panel.visible) \
		or (flashpoint_panel != null and flashpoint_panel.visible) \
		or (galactic_event_panel != null and galactic_event_panel.visible) \
		or (neutral_supply_panel != null and neutral_supply_panel.visible) \
		or (cycle_briefing_modal != null and cycle_briefing_modal.visible) \
		or (commission_orders_modal != null and commission_orders_modal.visible)


func _enforce_modal_z_order() -> void:
	var n := get_child_count()
	if n <= 0:
		return
	_sync_modal_backdrop()
	if bureau_drawer != null and bureau_drawer.get_parent() == self:
		move_child(bureau_drawer, n - 1)
	if quick_convoy_modal != null and quick_convoy_modal.get_parent() == self:
		move_child(quick_convoy_modal, n - 1)
	if ship_dossier != null and ship_dossier.get_parent() == self:
		move_child(ship_dossier, n - 1)
	if fleet_org_modal != null and fleet_org_modal.get_parent() == self:
		move_child(fleet_org_modal, n - 1)
	if encounter_recon_banner != null and encounter_recon_banner.get_parent() == self:
		move_child(encounter_recon_banner, n - 1)
	if neutral_supply_recon_banner != null and neutral_supply_recon_banner.get_parent() == self:
		move_child(neutral_supply_recon_banner, n - 1)
	if modal_dim_backdrop != null and modal_dim_backdrop.get_parent() == self:
		move_child(modal_dim_backdrop, n - 1)
	if encounter_panel != null and encounter_panel.get_parent() == self:
		move_child(encounter_panel, n - 1)
	if flashpoint_panel != null and flashpoint_panel.get_parent() == self:
		move_child(flashpoint_panel, n - 1)
	if galactic_event_panel != null and galactic_event_panel.get_parent() == self:
		move_child(galactic_event_panel, n - 1)
	if neutral_supply_panel != null and neutral_supply_panel.get_parent() == self:
		move_child(neutral_supply_panel, n - 1)
	if victory_modal != null and victory_modal.get_parent() == self:
		move_child(victory_modal, n - 1)
	if cycle_briefing_modal != null and cycle_briefing_modal.get_parent() == self:
		move_child(cycle_briefing_modal, n - 1)
	if commission_orders_modal != null and commission_orders_modal.get_parent() == self:
		move_child(commission_orders_modal, n - 1)


func _is_modal_blocking() -> bool:
	return (encounter_panel != null and encounter_panel.visible) \
		or (flashpoint_panel != null and flashpoint_panel.visible) \
		or (galactic_event_panel != null and galactic_event_panel.visible) \
		or (neutral_supply_panel != null and neutral_supply_panel.visible) \
		or (cycle_briefing_modal != null and cycle_briefing_modal.visible) \
		or (commission_orders_modal != null and commission_orders_modal.visible) \
		or (bureau_drawer != null and bureau_drawer.visible) \
		or (quick_convoy_modal != null and quick_convoy_modal.visible) \
		or (ship_dossier != null and ship_dossier.visible) \
		or (fleet_org_modal != null and fleet_org_modal.visible) \
		or (victory_modal != null and victory_modal.visible) \
		or SettingsOverlayType.is_open() \
		or GlossaryOverlayType.is_open() \
		or SaveBrowserOverlayType.is_open() \
		or PauseMenuOverlayType.is_open()


func _apply_responsive_layout(force: bool = false) -> void:
	if top_bar == null:
		return
	var sc := GameSettingsType.text_scale()
	if not force and is_equal_approx(sc, _last_layout_scale):
		return
	_last_layout_scale = sc
	var vp_w := get_viewport_rect().size.x if get_viewport() != null and get_viewport_rect().size.x > 640.0 else 1920.0
	var vp_h := get_viewport_rect().size.y if get_viewport() != null and get_viewport_rect().size.y > 480.0 else 1080.0
	var bar_h := maxf(66.0, roundf(64.0 * sc))
	top_bar.offset_left = 0.0
	top_bar.offset_right = 0.0
	top_bar.offset_top = 0.0
	top_bar.offset_bottom = bar_h
	var cue_top := top_bar.offset_bottom + 6.0
	if bureau_drawer != null:
		bureau_drawer.set_vertical_bounds(cue_top, -28.0)
	if star_system_view != null:
		star_system_view.layout_bars(cue_top)
	var bubble_top := cue_top + (56.0 if system_view_active else 0.0)
	if dispatch_bubble_bar != null:
		dispatch_bubble_bar.offset_top = bubble_top
	if map_tools_panel != null:
		var tw := minf(240.0, maxf(205.0, roundf(205.0 * sc)))
		var th := maxf(30.0, roundf(28.0 * sc))
		map_tools_panel.offset_left = -12.0 - tw
		map_tools_panel.offset_right = -12.0
		map_tools_panel.offset_top = cue_top
		map_tools_panel.offset_bottom = cue_top + th
	if left_fleet_panel != null:
		var lfw := minf(344.0, maxf(308.0, roundf(312.0 * sc)))
		left_fleet_panel.offset_left = 12.0
		left_fleet_panel.offset_right = 12.0 + lfw
		left_fleet_panel.offset_top = bubble_top + 40.0
		left_fleet_panel.offset_bottom = -30.0
	if right_command_panel != null:
		var rcw := minf(372.0, maxf(336.0, roundf(348.0 * sc)))
		right_command_panel.offset_left = -12.0 - rcw
		right_command_panel.offset_right = -12.0
		right_command_panel.offset_top = cue_top + (44.0 if system_view_active else 38.0)
		right_command_panel.offset_bottom = -30.0
	if bottom_system_panel != null:
		var bsh := minf(242.0, maxf(192.0, roundf(194.0 * sc)))
		bottom_system_panel.offset_top = -bsh - 30.0
		bottom_system_panel.offset_bottom = -30.0
	var cue_w := minf(vp_w - 40.0, maxf(390.0, roundf(390.0 * sc)))
	var cue_h := maxf(34.0, roundf(34.0 * sc))
	if oni_dossier_cue_btn != null:
		oni_dossier_cue_btn.offset_left = -cue_w * 0.5
		oni_dossier_cue_btn.offset_right = cue_w * 0.5
		oni_dossier_cue_btn.offset_top = cue_top
		oni_dossier_cue_btn.offset_bottom = cue_top + cue_h
	var mp_w := minf(vp_w - 40.0, maxf(540.0, roundf(540.0 * sc)))
	var mp_h := maxf(38.0, roundf(38.0 * sc))
	var mp_top := cue_top + ((cue_h + 6.0) if (oni_dossier_cue_btn != null and oni_dossier_cue_btn.visible) else 0.0)
	if missing_prospector_banner != null:
		missing_prospector_banner.offset_left = -mp_w * 0.5
		missing_prospector_banner.offset_right = mp_w * 0.5
		missing_prospector_banner.offset_top = mp_top
		missing_prospector_banner.offset_bottom = mp_top + mp_h
	var toast_w := minf(vp_w - 40.0, maxf(560.0, roundf(520.0 * sc)))
	var toast_h := maxf(26.0, roundf(26.0 * sc))
	var toast_top := mp_top + ((mp_h + 6.0) if (missing_prospector_banner != null and missing_prospector_banner.visible) else 0.0)
	if status_toast_lbl != null:
		status_toast_lbl.offset_left = -toast_w * 0.5
		status_toast_lbl.offset_right = toast_w * 0.5
		status_toast_lbl.offset_top = toast_top
		status_toast_lbl.offset_bottom = toast_top + toast_h
	if encounter_panel != null:
		var ew := minf(vp_w - 44.0, maxf(780.0, roundf(830.0 * sc)))
		var eh := minf(vp_h - 40.0, maxf(520.0, roundf(555.0 * sc)))
		encounter_panel.offset_left = -ew * 0.5
		encounter_panel.offset_right = ew * 0.5
		encounter_panel.offset_top = -eh * 0.5
		encounter_panel.offset_bottom = eh * 0.5
	if galactic_event_panel != null:
		var gew := minf(vp_w - 44.0, maxf(720.0, roundf(760.0 * sc)))
		var geh := minf(vp_h - 40.0, maxf(540.0, roundf(620.0 * sc)))
		galactic_event_panel.offset_left = -gew * 0.5
		galactic_event_panel.offset_right = gew * 0.5
		galactic_event_panel.offset_top = -geh * 0.5
		galactic_event_panel.offset_bottom = geh * 0.5
	GameSettingsType.apply_scale_to_tree(top_bar)
	if map_tools_panel != null:
		GameSettingsType.apply_scale_to_tree(map_tools_panel)
	if left_fleet_panel != null:
		GameSettingsType.apply_scale_to_tree(left_fleet_panel)
	if right_command_panel != null:
		GameSettingsType.apply_scale_to_tree(right_command_panel)
	if bottom_system_panel != null:
		GameSettingsType.apply_scale_to_tree(bottom_system_panel)
	if bottom_telemetry_bar != null:
		GameSettingsType.apply_scale_to_tree(bottom_telemetry_bar)
	if oni_dossier_cue_btn != null:
		GameSettingsType.apply_scale_to_tree(oni_dossier_cue_btn)
	if missing_prospector_banner != null:
		GameSettingsType.apply_scale_to_tree(missing_prospector_banner)
	if status_toast_lbl != null:
		GameSettingsType.apply_scale_to_tree(status_toast_lbl)
	if star_system_view != null:
		GameSettingsType.apply_scale_to_tree(star_system_view)
	_sync_panel_visibility()


func _reposition_top_banners() -> void:
	if top_bar == null:
		return
	var sc := GameSettingsType.text_scale()
	var cue_top := top_bar.offset_bottom + 6.0
	var cue_h := maxf(34.0, roundf(34.0 * sc))
	var mp_h := maxf(38.0, roundf(38.0 * sc))
	var toast_h := maxf(26.0, roundf(26.0 * sc))
	var cur_y := cue_top
	if oni_dossier_cue_btn != null and oni_dossier_cue_btn.visible:
		cur_y += cue_h + 6.0
	if missing_prospector_banner != null:
		missing_prospector_banner.offset_top = cur_y
		missing_prospector_banner.offset_bottom = cur_y + mp_h
		if missing_prospector_banner.visible:
			cur_y += mp_h + 6.0
	if status_toast_lbl != null:
		status_toast_lbl.offset_top = cur_y
		status_toast_lbl.offset_bottom = cur_y + toast_h


func _dismiss_missing_prospector_banner() -> void:
	_missing_prospector_sys_id = ""
	_missing_prospector_timer = 0.0
	if missing_prospector_banner != null:
		missing_prospector_banner.visible = false
	_reposition_top_banners()


func _on_missing_prospector_banner_clicked() -> void:
	if state != null and _missing_prospector_sys_id != "" and state.systems.has(_missing_prospector_sys_id):
		var s: Dictionary = state.systems[_missing_prospector_sys_id]
		_cam_target_world = Vector2(s["pos"])
		_cam_pan_lerping = true
		_cam_pan_vel = Vector2.ZERO
		selected_sys_id = _missing_prospector_sys_id
		_refresh_inspector()
		queue_redraw()
	_dismiss_missing_prospector_banner()


func _open_convoy_modal(p_fleet_id: String = "", p_sys_id: String = "") -> void:
	if state == null or quick_convoy_modal == null or (encounter_panel != null and encounter_panel.visible):
		return
	sim_paused = true
	drag_panning = false
	_update_speed_buttons()
	quick_convoy_modal.open_for_target(state, p_fleet_id, p_sys_id)
	_enforce_modal_z_order()


func _clear_selection() -> void:
	selected_fleet_id = ""
	selected_sys_id = ""
	sync_selected_ids.clear()
	fleet_drawer_open = false
	if dispatch_bubble_bar != null:
		dispatch_bubble_bar.close_popovers()
	_invalidate_hover_route_cache()
	_refresh_fleet_list()
	_refresh_inspector()
	_sync_panel_visibility()
	queue_redraw()


func _close_fleet_panel() -> void:
	fleet_drawer_open = false
	selected_fleet_id = ""
	_invalidate_hover_route_cache()
	_refresh_fleet_list()
	_refresh_inspector()
	_sync_panel_visibility()
	queue_redraw()


func _close_system_panel() -> void:
	selected_sys_id = ""
	_invalidate_hover_route_cache()
	_refresh_inspector()
	_sync_panel_visibility()
	queue_redraw()


func _sync_panel_visibility() -> void:
	var has_flt := (state != null and selected_fleet_id != "" and state.fleets.has(selected_fleet_id))
	var has_sys := (state != null and selected_sys_id != "" and state.systems.has(selected_sys_id))
	# Build 322: Keep left Fleet List tucked closed on single-fleet selection so canvas breathes cleanly
	var show_left := fleet_drawer_open or sync_selected_ids.size() >= 2
	var cue_top := (top_bar.offset_bottom + 6.0) if top_bar != null else 72.0
	var bubble_top := cue_top + (56.0 if system_view_active else 0.0)
	if dispatch_bubble_bar != null:
		dispatch_bubble_bar.offset_top = bubble_top
	if map_tools_panel != null:
		map_tools_panel.visible = not system_view_active
	if left_fleet_panel != null:
		left_fleet_panel.visible = show_left
		left_fleet_panel.offset_top = bubble_top + 40.0
	if show_left and _fleet_list_dirty and state != null:
		_refresh_fleet_list()
	if right_command_panel != null:
		right_command_panel.visible = has_flt
		right_command_panel.offset_top = cue_top + (44.0 if system_view_active else 38.0)
	if admiralty_outliner != null:
		var show_outliner: bool = (not system_view_active) and (not has_flt)
		admiralty_outliner.visible = show_outliner
		var ow: float = admiralty_outliner.get_desired_width()
		admiralty_outliner.offset_top = cue_top + 38.0
		admiralty_outliner.offset_right = -12.0
		admiralty_outliner.offset_left = -12.0 - ow
	if first_command_advisor != null:
		first_command_advisor.visible = _advisor_active and (not first_command_advisor.is_dismissed) and (not show_left) and (not system_view_active)
		first_command_advisor.offset_top = bubble_top + 40.0
	if fleet_detail_box != null:
		fleet_detail_box.visible = has_flt
	if star_system_view != null:
		var rc_w: float = absf(right_command_panel.offset_left - right_command_panel.offset_right) if right_command_panel != null else 336.0
		star_system_view.set_right_inset((rc_w + 22.0) if has_flt else 12.0)
	if auto_slow_panel != null:
		var rc_inset: float = (absf(right_command_panel.offset_left - right_command_panel.offset_right) + 22.0) if (has_flt and right_command_panel != null) else 12.0
		auto_slow_panel.offset_right = -rc_inset
		auto_slow_panel.offset_left = -rc_inset - 332.0
	if bottom_system_panel != null:
		bottom_system_panel.visible = has_sys
		if left_fleet_panel != null and show_left:
			bottom_system_panel.offset_left = left_fleet_panel.offset_right + 10.0
		else:
			bottom_system_panel.offset_left = 12.0
		if right_command_panel != null and has_flt:
			bottom_system_panel.offset_right = right_command_panel.offset_left - 10.0
		elif admiralty_outliner != null and admiralty_outliner.visible:
			bottom_system_panel.offset_right = admiralty_outliner.offset_left - 10.0
		else:
			bottom_system_panel.offset_right = -12.0
	if map_hint_panel != null:
		map_hint_panel.visible = false
	_refresh_bottom_telemetry()


func _ease_out_cubic(t: float) -> float:
	var inv: float = 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - inv * inv * inv


func _set_dive_chrome_alpha(alpha: float, slide_px: float = 0.0) -> void:
	if star_system_view != null:
		star_system_view.apply_dive_chrome(alpha, slide_px)
	if right_command_panel != null:
		right_command_panel.modulate.a = clampf(alpha, 0.0, 1.0)


func _prepare_orrery_for_dive(sys_id: String) -> void:
	if star_system_view == null or state == null or not state.systems.has(sys_id):
		return
	var s_d: Dictionary = state.systems[sys_id] as Dictionary
	var prev_sel_sys: String = selected_sys_id
	system_view_sys_id = sys_id
	selected_sys_id = ""
	star_system_view._external_dive_control = true
	star_system_view._skip_entry_fade_once = true
	star_system_view.clock_paused = sim_paused
	star_system_view.clock_speed = sim_speed
	star_system_view.modal_blocking = _is_modal_blocking()
	star_system_view.open_system(state, sys_id, selected_fleet_id, false)
	if top_bar != null:
		star_system_view.layout_bars(top_bar.offset_bottom + 6.0)
	var fit_z_p: float = star_system_view._fit_zoom()
	star_system_view.cam_zoom = fit_z_p * 0.76
	star_system_view.target_cam_zoom = fit_z_p
	star_system_view.modulate.a = 0.0
	star_system_view.apply_dive_chrome(0.0, 6.0)
	var stars_arr: Array = star_system_view.orrery.get("stars", []) as Array
	if not stars_arr.is_empty():
		var st0: Dictionary = stars_arr[0] as Dictionary
		_dive_bloom_color = Color(st0.get("color", Color(1.0, 0.94, 0.76, 1.0)))
	else:
		_dive_bloom_color = StrategicStateType.faction_color(str(s_d.get("owner", "manticore")))
	_dive_bloom_tex = null
	if map_tools_panel != null:
		map_tools_panel.visible = false
	selected_sys_id = prev_sel_sys


func _start_dive_in(sys_id: String, start_from_scroll: bool = false) -> void:
	if state == null or not state.systems.has(sys_id):
		return
	if _dive_active:
		_complete_dive_immediately()
	if system_view_active and system_view_sys_id == sys_id:
		return
	_dive_active = true
	_dive_dir = 1
	_dive_sys_id = sys_id
	_dive_start_cam = cam_world
	_dive_start_zoom = map_zoom
	_pre_dive_zoom = clampf(map_zoom, 0.55, 1.45)
	_dive_t = 0.08 if (start_from_scroll and map_zoom > 1.75) else 0.0
	_dive_orrery_ready = true
	_dive_bloom_alpha = 0.0
	_cam_pan_lerping = false
	_zoom_anchor_active = false
	_auto_enter_sys_id = ""
	drag_panning = false
	_rmb_click_down = false
	_both_cam_pan = false
	_box_selecting = false
	_prepare_orrery_for_dive(sys_id)
	queue_redraw()


func _start_dive_out(seamless_scroll: bool = false) -> void:
	if not system_view_active or state == null:
		return
	if _dive_active:
		_complete_dive_immediately()
	_dive_active = true
	_dive_dir = -1
	_dive_sys_id = system_view_sys_id
	_dive_t = 0.0
	_dive_orrery_ready = true
	_dive_end_zoom = 1.65 if seamless_scroll else clampf(_pre_dive_zoom, 0.55, 1.45)
	_dive_bloom_alpha = 0.0
	_cam_pan_lerping = false
	_zoom_anchor_active = false
	_auto_enter_sys_id = ""
	drag_panning = false
	_rmb_click_down = false
	_both_cam_pan = false
	if star_system_view != null:
		star_system_view._external_dive_control = true
		star_system_view.dragging = false
		star_system_view._rmb_down = false
		star_system_view._both_cam_pan = false
		var stars_out: Array = star_system_view.orrery.get("stars", []) as Array
		if not stars_out.is_empty():
			var st0_o: Dictionary = stars_out[0] as Dictionary
			_dive_bloom_color = Color(st0_o.get("color", Color(1.0, 0.94, 0.76, 1.0)))
			_dive_bloom_tex = null
	queue_redraw()


func _complete_dive_immediately() -> void:
	if not _dive_active:
		return
	var dir_was: int = _dive_dir
	var sid_was: String = _dive_sys_id
	var end_z: float = _dive_end_zoom
	_dive_active = false
	_dive_bloom_alpha = 0.0
	_galaxy_dive_fade = 1.0
	drag_panning = false
	_rmb_click_down = false
	_both_cam_pan = false
	_box_selecting = false
	_zoom_anchor_active = false
	_auto_enter_sys_id = ""
	if star_system_view != null:
		star_system_view._external_dive_control = false
		star_system_view.modulate.a = 1.0
		star_system_view.apply_dive_chrome(1.0, 0.0)
	if right_command_panel != null:
		right_command_panel.modulate.a = 1.0
	if dir_was == 1:
		system_view_active = true
		system_view_sys_id = sid_was
		selected_sys_id = ""
		if sid_was != "" and state != null and state.systems.has(sid_was):
			cam_world = Vector2((state.systems[sid_was] as Dictionary)["pos"])
		if star_system_view != null:
			var fit_z_f: float = star_system_view._fit_zoom()
			star_system_view.cam_zoom = fit_z_f
			star_system_view.target_cam_zoom = fit_z_f
			star_system_view.visible = true
			star_system_view.modulate.a = 1.0
			star_system_view.queue_redraw()
		_sync_modal_backdrop()
		_sync_panel_visibility()
		_refresh_inspector()
	else:
		close_system_view(false, false, true)
		if sid_was != "" and state != null and state.systems.has(sid_was):
			cam_world = Vector2((state.systems[sid_was] as Dictionary)["pos"])
		map_zoom = end_z
		target_map_zoom = end_z
		_sync_panel_visibility()
	if _dive_fx_overlay != null:
		_dive_fx_overlay.queue_redraw()
	queue_redraw()


func _step_dive(delta: float) -> void:
	if not _dive_active or state == null:
		return
	_dive_t += delta
	if _dive_t >= DIVE_DURATION:
		_complete_dive_immediately()
		return
	var star_pos := Vector2.ZERO
	if _dive_sys_id != "" and state.systems.has(_dive_sys_id):
		star_pos = Vector2((state.systems[_dive_sys_id] as Dictionary)["pos"])
	if _dive_dir == 1:
		# Continuous Galaxy pan/zoom underneath while Orrery cross-dissolves seamlessly on top
		var p_pan: float = _ease_out_cubic(clampf(_dive_t / 0.22, 0.0, 1.0))
		var p_gal_z: float = _ease_out_cubic(clampf(_dive_t / 0.32, 0.0, 1.0))
		cam_world = _dive_start_cam.lerp(star_pos, p_pan)
		map_zoom = lerpf(_dive_start_zoom, maxf(_dive_start_zoom * 1.9, 2.85), p_gal_z)
		target_map_zoom = map_zoom
		if _dive_t < 0.18:
			_galaxy_dive_fade = lerpf(1.0, 0.25, _dive_t / 0.18)
		else:
			_galaxy_dive_fade = lerpf(0.25, 0.0, clampf((_dive_t - 0.18) / 0.14, 0.0, 1.0))
		_dive_bloom_pos = _world_to_screen(star_pos)
		if _dive_t >= 0.16 and _dive_t <= 0.34:
			var pb: float = (_dive_t - 0.16) / 0.18
			_dive_bloom_alpha = sin(pb * PI) * 0.30
		else:
			_dive_bloom_alpha = 0.0
		if star_system_view != null:
			var fit_z_in: float = star_system_view._fit_zoom()
			var p_orr_a: float = smoothstep(0.16, 0.34, _dive_t)
			var p_orr_z: float = _ease_out_cubic(clampf((_dive_t - 0.16) / 0.29, 0.0, 1.0))
			star_system_view.modulate.a = p_orr_a
			star_system_view.cam_zoom = lerpf(fit_z_in * 0.76, fit_z_in, p_orr_z)
			star_system_view.target_cam_zoom = star_system_view.cam_zoom
			var p_chr: float = _ease_out_cubic(clampf((_dive_t - 0.30) / 0.15, 0.0, 1.0))
			_set_dive_chrome_alpha(p_chr, (1.0 - p_chr) * 6.0)
			star_system_view.queue_redraw()
		queue_redraw()
	else:
		# Symmetrical Zoom-Out Reverse (zero white flash, Galaxy drawn cleanly underneath)
		var p_chr_out: float = _ease_out_cubic(clampf(_dive_t / 0.14, 0.0, 1.0))
		if star_system_view != null:
			var fit_zo: float = star_system_view._fit_zoom()
			var p_oz: float = _ease_out_cubic(clampf(_dive_t / 0.28, 0.0, 1.0))
			star_system_view.cam_zoom = lerpf(fit_zo, fit_zo * 0.76, p_oz)
			star_system_view.target_cam_zoom = star_system_view.cam_zoom
			star_system_view.modulate.a = 1.0 - smoothstep(0.12, 0.30, _dive_t)
			_set_dive_chrome_alpha(1.0 - p_chr_out, p_chr_out * 6.0)
			star_system_view.queue_redraw()
		if _dive_t >= 0.12 and _dive_t <= 0.30:
			var pbo: float = (_dive_t - 0.12) / 0.18
			_dive_bloom_alpha = sin(pbo * PI) * 0.26
		else:
			_dive_bloom_alpha = 0.0
		cam_world = star_pos
		var p_gz_out: float = _ease_out_cubic(clampf((_dive_t - 0.14) / 0.31, 0.0, 1.0))
		map_zoom = lerpf(2.65, _dive_end_zoom, p_gz_out)
		target_map_zoom = map_zoom
		_galaxy_dive_fade = smoothstep(0.14, 0.42, _dive_t)
		_dive_bloom_pos = _world_to_screen(star_pos)
		queue_redraw()
	if _dive_fx_overlay != null:
		_dive_fx_overlay.queue_redraw()


func _draw_dive_fx_overlay() -> void:
	if _dive_fx_overlay == null:
		return
	if _dive_bloom_alpha > 0.005:
		if _dive_bloom_tex == null:
			var bc: Color = _dive_bloom_color
			_dive_bloom_tex = CicWidgetsType.make_radial_glow_texture(
				Color(lerpf(bc.r, 1.0, 0.5), lerpf(bc.g, 0.96, 0.5), lerpf(bc.b, 0.80, 0.5), 0.30),
				Color(0.45, 0.88, 0.86, 0.11),
				Color(0.0, 0.0, 0.0, 0.0),
				128
			)
		var r: float = lerpf(42.0, 118.0, clampf(_dive_bloom_alpha / 0.30, 0.0, 1.0))
		_dive_fx_overlay.draw_texture_rect(
			_dive_bloom_tex,
			Rect2(_dive_bloom_pos - Vector2(r, r), Vector2(r * 2.0, r * 2.0)),
			false,
			Color(1.0, 1.0, 1.0, clampf(_dive_bloom_alpha / 0.30, 0.0, 1.0))
		)
	# Build 367/368: Matching 2px tactical amber viewport border + Milspec corner L-brackets when 4X clock is paused.
	if sim_paused and state != null:
		var sz: Vector2 = _dive_fx_overlay.size
		if sz.x > 300.0 and sz.y > 160.0:
			var c_amb: Color = CicThemeType.token("accent_secondary")
			var top_h: float = (top_bar.size.y if top_bar != null and top_bar.visible and top_bar.size.y > 10.0 else 66.0)
			var bot_h: float = (bottom_telemetry_bar.size.y if bottom_telemetry_bar != null and bottom_telemetry_bar.visible and bottom_telemetry_bar.size.y > 4.0 else 24.0)
			var top_y: float = top_h + 1.0
			var bot_y: float = sz.y - bot_h - 1.0
			var left_x: float = 2.0
			var right_x: float = sz.x - 2.0
			var fr := Rect2(left_x, top_y, right_x - left_x, maxf(40.0, bot_y - top_y))
			var vig_col := Color(c_amb.r, c_amb.g, c_amb.b, 0.045)
			var vw: float = 12.0
			_dive_fx_overlay.draw_rect(Rect2(left_x, top_y, fr.size.x, vw), vig_col, true)
			_dive_fx_overlay.draw_rect(Rect2(left_x, bot_y - vw, fr.size.x, vw), vig_col, true)
			_dive_fx_overlay.draw_rect(Rect2(left_x, top_y + vw, vw, maxf(0.0, fr.size.y - vw * 2.0)), vig_col, true)
			_dive_fx_overlay.draw_rect(Rect2(right_x - vw, top_y + vw, vw, maxf(0.0, fr.size.y - vw * 2.0)), vig_col, true)
			_dive_fx_overlay.draw_rect(fr, Color(c_amb.r, c_amb.g, c_amb.b, 0.54), false, 2.0)
			var arm: float = 18.0
			var brk_col := Color(c_amb.r, c_amb.g, c_amb.b, 0.85)
			_dive_fx_overlay.draw_line(Vector2(left_x, top_y), Vector2(left_x + arm, top_y), brk_col, 2.5)
			_dive_fx_overlay.draw_line(Vector2(left_x, top_y), Vector2(left_x, top_y + arm), brk_col, 2.5)
			_dive_fx_overlay.draw_line(Vector2(right_x, top_y), Vector2(right_x - arm, top_y), brk_col, 2.5)
			_dive_fx_overlay.draw_line(Vector2(right_x, top_y), Vector2(right_x, top_y + arm), brk_col, 2.5)
			_dive_fx_overlay.draw_line(Vector2(left_x, bot_y), Vector2(left_x + arm, bot_y), brk_col, 2.5)
			_dive_fx_overlay.draw_line(Vector2(left_x, bot_y), Vector2(left_x, bot_y - arm), brk_col, 2.5)
			_dive_fx_overlay.draw_line(Vector2(right_x, bot_y), Vector2(right_x - arm, bot_y), brk_col, 2.5)
			_dive_fx_overlay.draw_line(Vector2(right_x, bot_y), Vector2(right_x, bot_y - arm), brk_col, 2.5)


func open_system_view(sys_id: String, seamless: bool = false, instant: bool = false) -> void:
	if state == null or not state.systems.has(sys_id):
		return
	if not instant:
		UiAudioType.play_cue("dive_in")
	system_view_active = true
	system_view_sys_id = sys_id
	_zoom_in_star_notches = 0
	_zoom_anchor_active = false
	_auto_enter_sys_id = ""
	drag_panning = false
	_rmb_click_down = false
	_both_cam_pan = false
	# Build 322: Leave bottom_system_panel closed on entry until player clicks a planet/station
	selected_sys_id = ""
	var s: Dictionary = state.systems[sys_id]
	cam_world = Vector2(s["pos"])
	var modal_busy: bool = _is_modal_blocking()
	if star_system_view != null:
		star_system_view.clock_paused = sim_paused
		star_system_view.clock_speed = sim_speed
		star_system_view.modal_blocking = modal_busy
		if instant:
			star_system_view._skip_entry_fade_once = true
		star_system_view.open_system(state, sys_id, selected_fleet_id, seamless and not instant)
		if top_bar != null:
			star_system_view.layout_bars(top_bar.offset_bottom + 6.0)
	_sync_modal_backdrop()
	_sync_panel_visibility()
	_refresh_inspector()
	queue_redraw()


func close_system_view(reset_zoom: bool = true, seamless: bool = false, instant: bool = false) -> void:
	if not system_view_active and not (star_system_view != null and star_system_view.visible):
		return
	if not instant:
		UiAudioType.play_cue("dive_out")
	var prev_sid: String = system_view_sys_id
	system_view_active = false
	_zoom_in_star_notches = 0
	_zoom_anchor_active = false
	_auto_enter_sys_id = ""
	if prev_sid != "" and state != null and state.systems.has(prev_sid):
		cam_world = Vector2((state.systems[prev_sid] as Dictionary)["pos"])
	if not instant:
		if seamless:
			map_zoom = 2.95
			target_map_zoom = 2.20
		elif reset_zoom and (map_zoom > 1.85 or target_map_zoom > 1.85):
			map_zoom = 2.55
			target_map_zoom = 1.20
	if star_system_view != null:
		star_system_view.close_system()
	_sync_panel_visibility()
	_refresh_inspector()
	queue_redraw()


func _on_quick_fleet_intercept() -> void:
	if state == null or selected_fleet_id == "" or not state.fleets.has(selected_fleet_id):
		return
	var flt: Dictionary = state.fleets[selected_fleet_id]
	if str(flt.get("faction", "")) != state.player_faction:
		return
	var sid: String = str(flt.get("system_id", ""))
	if sid == "" or str(flt.get("transit_to", "")) != "":
		_show_toast("Cannot intercept while in hyperspace transit.")
		return
	var my_pos: Vector2 = InSystemMovementType.ensure_fleet_pos(state, flt)
	var best_id: String = ""
	var best_d: float = INF
	for other_raw in state.fleets_in_system(sid):
		var od: Dictionary = other_raw as Dictionary
		var ofac: String = str(od.get("faction", ""))
		if ofac == state.player_faction or not state.is_hostile_in_system(state.player_faction, ofac, sid):
			continue
		var opos: Vector2 = InSystemMovementType.ensure_fleet_pos(state, od)
		var d: float = my_pos.distance_to(opos)
		if d < best_d:
			best_d = d
			best_id = str(od.get("id", ""))
	if best_id != "":
		var res: Dictionary = state.order_fleet_in_system(selected_fleet_id, "attack_fleet", best_id)
		_show_toast(str(res.get("msg", "Intercept plotted.")))
	else:
		var sres: Dictionary = PatrolOpsType.order_investigate_system(state, selected_fleet_id, sid)
		_show_toast(str(sres.get("msg", "No hostile contact — initiating gravitic sweep.")))
	_play_sfx("comms_order", 0.85)
	_refresh_all(true)
	if star_system_view != null and star_system_view.visible:
		star_system_view.refresh_from_state()


func _on_quick_fleet_patrol() -> void:
	if state == null or selected_fleet_id == "" or not state.fleets.has(selected_fleet_id):
		return
	var flt: Dictionary = state.fleets[selected_fleet_id]
	if str(flt.get("faction", "")) != state.player_faction:
		return
	if PatrolOpsType.is_investigating(flt):
		PatrolOpsType.cancel_investigate(flt)
		_show_toast("%s patrol sweep cancelled." % str(flt.get("name", "Fleet")))
	else:
		var cur_sid: String = str(flt["transit_to"]) if str(flt.get("transit_to", "")) != "" else str(flt.get("system_id", ""))
		var res: Dictionary = PatrolOpsType.order_investigate_system(state, selected_fleet_id, cur_sid)
		_show_toast(str(res.get("msg", "Patrol sweep ordered.")))
	_play_sfx("comms_order", 0.85)
	_refresh_all(true)
	if star_system_view != null and star_system_view.visible:
		star_system_view.refresh_from_state()


func _on_quick_fleet_dock() -> void:
	if state == null or selected_fleet_id == "" or not state.fleets.has(selected_fleet_id):
		return
	var flt: Dictionary = state.fleets[selected_fleet_id]
	if str(flt.get("faction", "")) != state.player_faction:
		return
	var sid: String = str(flt.get("system_id", ""))
	if sid == "" or str(flt.get("transit_to", "")) != "":
		_show_toast("Cannot dock while in hyperspace transit.")
		return
	var st_d: Dictionary = InSystemMovementType.pick_best_service_station(state, flt, sid)
	if st_d.is_empty():
		_show_toast("No friendly shipyard or depot available in this system.")
		return
	var res: Dictionary = state.order_fleet_in_system(selected_fleet_id, "dock", str(st_d.get("id", "")), Vector2(st_d.get("pos", Vector2.ZERO)), "Dock at %s" % str(st_d.get("name", "Station")))
	_show_toast(str(res.get("msg", "Docking vector plotted.")))
	_play_sfx("comms_order", 0.85)
	_refresh_all(true)
	if star_system_view != null and star_system_view.visible:
		star_system_view.refresh_from_state()


func _on_quick_fleet_hyper_jump() -> void:
	if state == null or selected_fleet_id == "" or not state.fleets.has(selected_fleet_id):
		return
	var flt: Dictionary = state.fleets[selected_fleet_id]
	if str(flt.get("faction", "")) != state.player_faction:
		return
	if str(flt.get("transit_to", "")) != "":
		_show_toast("Fleet is already in hyperspace transit.")
		return
	var res: Dictionary = state.order_fleet_in_system(selected_fleet_id, "retreat_hyper")
	_show_toast(str(res.get("msg", "Burning to Hyper-Limit.")))
	_play_sfx("comms_order", 0.85)
	_refresh_all(true)
	if star_system_view != null and star_system_view.visible:
		star_system_view.refresh_from_state()


func _open_map_context_menu(mpos: Vector2, kind: String, target_id: String, extra_fleet_id: String = "", extra_sys_id: String = "") -> void:
	if state == null or map_context_menu == null:
		return
	_ctx_target_kind = kind
	_ctx_target_id = target_id
	var sys_id: String = target_id if kind == "sys" else extra_sys_id
	var flt_id: String = target_id if kind == "fleet" else extra_fleet_id
	_ctx_sys_id = sys_id
	_ctx_fleet_id = flt_id
	map_context_menu.clear()
	if map_ctx_specops_menu != null:
		map_ctx_specops_menu.clear()
	if map_ctx_doctrine_menu != null:
		map_ctx_doctrine_menu.clear()
	if sys_id != "":
		var s: Dictionary = state.systems.get(sys_id, {})
		if not s.is_empty():
			var sname := str(s["name"])
			if selected_fleet_id != "" and state.fleets.has(selected_fleet_id):
				var sel_flt: Dictionary = state.fleets[selected_fleet_id]
				if str(sel_flt["faction"]) == state.player_faction:
					var cur_dest := str(sel_flt["transit_to"]) if str(sel_flt["transit_to"]) != "" else str(sel_flt["system_id"])
					if cur_dest != sys_id:
						map_context_menu.add_item("Plot Hyper Route (%s -> %s)" % [str(sel_flt["name"]), sname], 1)
					var ctx_own_d: String = str(s.get("owner", ""))
					if ctx_own_d == "" or not state.is_hostile(state.player_faction, ctx_own_d):
						var best_st_ctx: Dictionary = InSystemMovementType.pick_best_service_station(state, sel_flt, sys_id)
						if not best_st_ctx.is_empty():
							var st_lbl_ctx: String = str(best_st_ctx.get("name", "Station"))
							if str(sel_flt.get("transit_to", "")) == "" and str(sel_flt.get("system_id", "")) == sys_id:
								var dk_now: Dictionary = state.is_fleet_docked_at_station(sel_flt)
								if not bool(dk_now.get("docked", false)):
									map_context_menu.add_item("Dock at %s" % st_lbl_ctx, 45)
							else:
								map_context_menu.add_item("Move & Dock at %s (%s)" % [st_lbl_ctx, sname], 45)
					map_context_menu.add_item("Investigate System (%s)" % sname, 6)
					# Patrol waypoint toggle grouped under Fleet Doctrine sub-menu
					var pat_d: Dictionary = PatrolOpsType.ensure_patrol(state, sel_flt)
					var wps_ctx: Array = pat_d.get("waypoints", []) as Array
					if wps_ctx.has(sys_id):
						map_ctx_doctrine_menu.add_item("Remove from Patrol (%s)" % sname, 7)
					else:
						map_ctx_doctrine_menu.add_item("Add to Patrol Route (%s)" % sname, 7)
					# Secondary in-system ops grouped under Special Ops sub-menu
					if str(sel_flt.get("transit_to", "")) == "" and str(sel_flt.get("system_id", "")) == sys_id:
						var s_own_h: String = str(s.get("owner", ""))
						if s_own_h != "" and s_own_h != state.player_faction and SensorNetSystemType.effective_sat_count(s) > 0:
							map_ctx_specops_menu.add_item("Hack %s Satellites (Lv 1: Ghost Transit)" % sname, 30)
							if SensorNetSystemType.can_traffic_tap(state, state.player_faction):
								map_ctx_specops_menu.add_item("Hack %s Satellites (Lv 2: Ghost + Traffic Tap)" % sname, 31)
							else:
								map_ctx_specops_menu.add_item("Hack %s Satellites (Lv 2 Tap — Needs ONI SIGINT Lv 2)" % sname, 31)
							if SensorNetSystemType.can_signal_tamper(state, state.player_faction):
								map_ctx_specops_menu.add_item("Hack %s Satellites (Lv 3: Signal Tampering)" % sname, 38)
							else:
								map_ctx_specops_menu.add_item("Hack %s Satellites (Lv 3 Tamper — Needs SIGINT Lv 3)" % sname, 38)
						if state.is_system_friendly_port(state.player_faction, sys_id) and state.fleet_needs_shakedown(sel_flt) and not bool(sel_flt.get("shakedown_active", false)):
							map_ctx_specops_menu.add_item("Conduct Shakedown Cruise (90d) in %s" % sname, 37)
						if _find_hostile_courier_in_sys(sys_id) != "":
							map_ctx_specops_menu.add_item("Attack & Destroy Enemy Messenger Boat", 32)
							map_ctx_specops_menu.add_item("Board & Capture Enemy Messenger Boat", 33)
						var has_h_mf: bool = false
						for mf_ctx in (s.get("minefields", []) as Array):
							if str((mf_ctx as Dictionary).get("faction", "")) != state.player_faction:
								has_h_mf = true
								break
						if has_h_mf:
							map_ctx_specops_menu.add_item("Sweep Hostile Minefields (%s)" % sname, 35)
						if state.has_wormhole_link(sys_id):
							if state.is_wormhole_locked(sys_id):
								var lock_rem_d: float = float(s.get("wormhole_lockout_days", 0.0))
								if str(s.get("wormhole_lockout_faction", "")) == state.player_faction:
									map_ctx_specops_menu.add_item("Lift Wormhole Lockout (%s · %.0fd left)" % [sname, lock_rem_d], 48)
							else:
								map_ctx_specops_menu.add_item("Enforce Wormhole Lockout (%d Cr · 30d)" % StrategicStateType.WORMHOLE_LOCKOUT_COST_CR, 48)
			var owner_id := str(s.get("owner", ""))
			var can_convoy := (owner_id == state.player_faction) or (not state.is_hostile(state.player_faction, owner_id))
			if not can_convoy:
				for oflt in state.fleets_in_system(sys_id):
					if str((oflt as Dictionary).get("faction", "")) == state.player_faction:
						can_convoy = true
						break
			if can_convoy:
				map_context_menu.add_item("Dispatch Transports (BuLog) -> %s" % sname, 2)
			if not system_view_active or system_view_sys_id != sys_id:
				map_context_menu.add_item("Enter Star System View (%s)" % sname, 5)
			map_context_menu.add_item("Inspect %s" % sname, 3)
			if owner_id == state.player_faction and bool(s.get("shipyard", false)):
				map_context_menu.add_item("Open BuShips (%s)" % str(s.get("yard_name", "Shipyard")), 4)
			if selected_fleet_id != "" and state.fleets.has(selected_fleet_id) and BuShipsType.is_tech_refit_facility(s, state.player_faction):
				var ctx_flt_tr: Dictionary = state.fleets[selected_fleet_id]
				if str(ctx_flt_tr.get("faction", "")) == state.player_faction and str(ctx_flt_tr.get("transit_to", "")) == "" and str(ctx_flt_tr.get("system_id", "")) == sys_id:
					var tr_need_cnt := 0
					for sh_ctx in (ctx_flt_tr.get("ships", []) as Array):
						if bool(BuShipsType.tech_refit_preview(state, state.player_faction, sh_ctx as Dictionary, s).get("can_refit", false)):
							tr_need_cnt += 1
					if tr_need_cnt > 0:
						map_context_menu.add_item("BuRes Tech Refit Fleet (%d ship%s)" % [tr_need_cnt, "" if tr_need_cnt == 1 else "s"], 49)
			if owner_id == state.player_faction and str(s.get("sensor_hacked_by", "")) != "" and bool(s.get("sensor_hack_detected", false)):
				map_ctx_specops_menu.add_item("Purge Sensor Net Hack (%d Cr)" % SensorNetSystemType.HACK_PURGE_CR, 34)
	if sys_id != "" and flt_id != "":
		map_context_menu.add_separator()
	if flt_id != "":
		var flt: Dictionary = state.fleets.get(flt_id, {})
		if not flt.is_empty():
			var is_mine := str(flt["faction"]) == state.player_faction
			map_context_menu.add_item("Inspect %s" % str(flt["name"]), 11)
			if is_mine:
				map_context_menu.add_item("Request Supply Convoy (BuLog)", 10)
			if is_mine and str(flt["transit_to"]) == "":
				map_context_menu.add_item("Split / Reorganize Fleet", 12)
			if is_mine and (str(flt["transit_to"]) != "" or float(flt.get("sync_hold_days", 0.0)) > 0.01 or PatrolOpsType.is_investigating(flt)):
				map_context_menu.add_item("Hold / Cancel Route", 13)
			if is_mine and PatrolOpsType.has_patrol(flt):
				map_ctx_doctrine_menu.add_item("Pause Patrol" if PatrolOpsType.is_patrolling(flt) else "Resume Patrol", 14)
				var pat_ar: Dictionary = PatrolOpsType.ensure_patrol(state, flt)
				map_ctx_doctrine_menu.add_item("Disable Auto-Rotate (Wear/Fatigue)" if bool(pat_ar.get("auto_rotate", false)) else "Enable Auto-Rotate (Wear/Fatigue)", 44)
				map_ctx_doctrine_menu.add_item("Clear Patrol Route", 15)
			if is_mine:
				if AutonomousDetachmentsType.is_detachment(flt):
					map_ctx_specops_menu.add_item("Recall Detachment to Parent Fleet", 47)
				else:
					map_ctx_doctrine_menu.add_item("Disable Autonomous Detachments" if AutonomousDetachmentsType.is_enabled(flt) else "Enable Autonomous Detachments", 46)
				var cur_ff_m: String = str(flt.get("false_flag_faction", ""))
				var cand_ff_m: String = state.fleet_false_flag_candidate(flt)
				if cur_ff_m != "":
					map_ctx_specops_menu.add_item("Strike False Flag (%s)" % cur_ff_m.capitalize(), 36)
				elif cand_ff_m != "":
					map_ctx_specops_menu.add_item("Hoist False Flag (%s Colors)" % cand_ff_m.capitalize(), 36)
				if map_ctx_doctrine_menu.item_count > 0:
					map_ctx_doctrine_menu.add_separator()
				var cur_roe_m: String = state.get_fleet_roe(flt)
				for r_idx in range(StrategicStateType.ROE_ORDER.size()):
					var r_code: String = str(StrategicStateType.ROE_ORDER[r_idx])
					var r_pfx: String = "✓ " if r_code == cur_roe_m else "   "
					map_ctx_doctrine_menu.add_item("%sROE: %s" % [r_pfx, state.roe_label(r_code)], 40 + r_idx)
	if (map_ctx_specops_menu != null and map_ctx_specops_menu.item_count > 0) or (map_ctx_doctrine_menu != null and map_ctx_doctrine_menu.item_count > 0):
		map_context_menu.add_separator()
		if map_ctx_specops_menu != null and map_ctx_specops_menu.item_count > 0:
			map_context_menu.add_submenu_item("Special Ops", "SpecialOpsSubmenu")
		if map_ctx_doctrine_menu != null and map_ctx_doctrine_menu.item_count > 0:
			map_context_menu.add_submenu_item("Fleet Doctrine", "FleetDoctrineSubmenu")
	if map_context_menu.item_count <= 0:
		return
	map_context_menu.reset_size()
	if is_inside_tree():
		var win := get_window()
		var sc_pos: Vector2 = get_screen_transform() * mpos
		var base_p := Vector2i(roundi(sc_pos.x), roundi(sc_pos.y))
		if not map_context_menu.is_embedded() and win != null:
			base_p += win.position
		map_context_menu.position = base_p
		map_context_menu.popup()


func _open_poi_context_menu(mpos: Vector2, poi_info: Dictionary) -> void:
	if state == null or map_context_menu == null:
		return
	_ctx_poi_info = poi_info.duplicate(true)
	var pkind := str(poi_info.get("kind", "empty"))
	var sid := str(poi_info.get("sys_id", system_view_sys_id))
	_ctx_sys_id = sid
	_ctx_fleet_id = str(poi_info.get("id", "")) if pkind == "fleet" else ""
	_ctx_target_kind = pkind
	_ctx_target_id = str(poi_info.get("id", sid))
	map_context_menu.clear()
	var has_local_flt := false
	var sel_flt: Dictionary = {}
	if selected_fleet_id != "" and state.fleets.has(selected_fleet_id):
		sel_flt = state.fleets[selected_fleet_id]
		if str(sel_flt.get("faction", "")) == state.player_faction and str(sel_flt.get("transit_to", "")) == "" and str(sel_flt.get("system_id", "")) == sid:
			has_local_flt = true
	var pf := state.player_faction
	var sys_d: Dictionary = state.systems.get(sid, {})
	var sys_owner := str(sys_d.get("owner", ""))
	if pkind == "fleet":
		var tfid := str(poi_info.get("id", ""))
		var tflt: Dictionary = state.fleets.get(tfid, {})
		if tflt.is_empty():
			return
		var tfac := str(tflt.get("faction", ""))
		var tname := str(tflt.get("name", tfid))
		var is_mine := (tfac == pf)
		var is_enemy := (not is_mine) and state.is_hostile_in_system(pf, tfac, sid)
		if has_local_flt and tfid != selected_fleet_id:
			if is_enemy:
				map_context_menu.add_item("Attack / Intercept %s" % tname, 20)
			elif is_mine:
				map_context_menu.add_item("Escort %s" % tname, 21)
		if is_mine:
			map_context_menu.add_item("Request Supply Convoy (BuLog)", 10)
		map_context_menu.add_item("Inspect %s" % tname, 11)
		if is_mine and str(tflt.get("transit_to", "")) == "":
			map_context_menu.add_item("Split / Reorganize Fleet", 12)
		if is_mine and (str(tflt.get("transit_to", "")) != "" or float(tflt.get("sync_hold_days", 0.0)) > 0.01):
			map_context_menu.add_item("Hold / Cancel Route", 13)
	elif pkind == "installation":
		var iname := str(poi_info.get("name", "Installation"))
		var ikind := str(poi_info.get("install_kind", ""))
		var iowner := str(poi_info.get("owner", sys_owner))
		var is_hostile_inst := (iowner != "" and iowner != pf and state.is_hostile_in_system(pf, iowner, sid))
		if has_local_flt:
			if ikind == "depot" and is_hostile_inst:
				map_context_menu.add_item("Raid %s (Munitions/Spares)" % iname, 22)
			elif ikind == "pirate_base":
				map_context_menu.add_item("Assault %s" % iname, 23)
			map_context_menu.add_item("Orbit %s" % iname, 24)
		if iowner == pf and ikind == "shipyard":
			map_context_menu.add_item("Open BuShips (%s)" % iname, 4)
	elif pkind == "planet":
		var pname := str(poi_info.get("name", "Planet"))
		var is_hostile_sys := (sys_owner != "" and sys_owner != pf and state.is_hostile_in_system(pf, sys_owner, sid))
		if has_local_flt:
			if is_hostile_sys:
				map_context_menu.add_item("Capture / Siege %s" % pname, 23)
			map_context_menu.add_item("Orbit %s" % pname, 24)
	elif pkind == "wormhole":
		var wname := str(poi_info.get("name", "Wormhole"))
		if has_local_flt:
			map_context_menu.add_item("Orbit %s" % wname, 24)
	else:
		if has_local_flt:
			map_context_menu.add_item("Move Here", 25)
			map_context_menu.add_item("Investigate System (Active Sweep)", 28)
			map_context_menu.add_item("Burn for Hyper-Limit (Retreat)", 26)
			map_context_menu.add_item("Hold Position", 27)
	if pkind != "fleet":
		var can_cnv := (sys_owner == pf) or (not state.is_hostile(pf, sys_owner)) or has_local_flt
		if can_cnv:
			_ctx_target_id = sid
			map_context_menu.add_item("Dispatch Transports (BuLog) -> %s" % str(sys_d.get("name", sid)), 2)
	if map_context_menu.item_count <= 0:
		return
	map_context_menu.reset_size()
	if is_inside_tree():
		var win := get_window()
		var sc_pos: Vector2 = get_screen_transform() * mpos
		var base_p := Vector2i(roundi(sc_pos.x), roundi(sc_pos.y))
		if not map_context_menu.is_embedded() and win != null:
			base_p += win.position
		map_context_menu.position = base_p
		map_context_menu.popup()


func _on_context_menu_id_pressed(id: int) -> void:
	if state == null:
		return
	var sid_ctx: String = _ctx_sys_id if _ctx_sys_id != "" else _ctx_target_id
	var fid_ctx: String = _ctx_fleet_id if _ctx_fleet_id != "" else _ctx_target_id
	match id:
		1:
			if selected_fleet_id != "" and state.fleets.has(selected_fleet_id) and state.systems.has(sid_ctx):
				var flt: Dictionary = state.fleets[selected_fleet_id]
				if state.order_fleet_move(selected_fleet_id, sid_ctx):
					_invalidate_hover_route_cache()
					_dispatch_move_toast(flt, sid_ctx, "dispatched")
					_refresh_all(true)
					queue_redraw()
		2:
			if state.systems.has(sid_ctx):
				_open_convoy_modal("", sid_ctx)
		3:
			if state.systems.has(sid_ctx):
				selected_sys_id = sid_ctx
				_refresh_inspector()
				queue_redraw()
		4:
			_open_bureau("buships")
		5:
			if state.systems.has(sid_ctx):
				open_system_view(sid_ctx)
		6:
			if selected_fleet_id != "" and state.fleets.has(selected_fleet_id) and state.systems.has(sid_ctx):
				var res_i: Dictionary = PatrolOpsType.order_investigate_system(state, selected_fleet_id, sid_ctx)
				_invalidate_hover_route_cache()
				_show_toast(str(res_i.get("msg", "")))
				_refresh_all(true)
				queue_redraw()
		7:
			if selected_fleet_id != "" and state.fleets.has(selected_fleet_id) and state.systems.has(sid_ctx):
				var p_flt: Dictionary = state.fleets[selected_fleet_id]
				var p_d: Dictionary = PatrolOpsType.ensure_patrol(state, p_flt)
				var wps_p: Array = p_d.get("waypoints", []) as Array
				var res_p: Dictionary = PatrolOpsType.remove_patrol_waypoint(state, selected_fleet_id, sid_ctx) if wps_p.has(sid_ctx) else PatrolOpsType.add_patrol_waypoint(state, selected_fleet_id, sid_ctx)
				_invalidate_hover_route_cache()
				_show_toast(str(res_p.get("msg", "")))
				_refresh_all(true)
				queue_redraw()
		30, 31, 38:
			if selected_fleet_id != "" and state.fleets.has(selected_fleet_id) and state.systems.has(sid_ctx):
				var h_mode: String = "ghost" if id == 30 else ("tap" if id == 31 else "tamper")
				var h_res: Dictionary = SensorNetSystemType.start_system_hack(state, selected_fleet_id, sid_ctx, h_mode)
				_show_toast(str(h_res.get("msg", "")))
				_refresh_all(true)
				queue_redraw()
		32, 33:
			if selected_fleet_id != "" and state.fleets.has(selected_fleet_id) and state.systems.has(sid_ctx):
				var cid_h: String = _find_hostile_courier_in_sys(sid_ctx)
				if cid_h != "":
					var c_res: Dictionary = OniSystemType.attack_courier(state, selected_fleet_id, cid_h, id == 33)
					_show_toast(str(c_res.get("msg", "")))
					_refresh_all(true)
					queue_redraw()
		34:
			if state.systems.has(sid_ctx):
				var p_res: Dictionary = SensorNetSystemType.purge_sensor_hack(state, state.player_faction, sid_ctx)
				_show_toast(str(p_res.get("msg", "")))
				_refresh_all(true)
				queue_redraw()
		35:
			if selected_fleet_id != "" and state.fleets.has(selected_fleet_id) and state.systems.has(sid_ctx):
				var sw_res: Dictionary = state.sweep_system_minefields(selected_fleet_id, sid_ctx)
				_show_toast(str(sw_res.get("msg", "")))
				_refresh_all(true)
				queue_redraw()
		36:
			if fid_ctx != "" and state.fleets.has(fid_ctx):
				var ff_res: Dictionary = state.toggle_fleet_false_flag(fid_ctx)
				_show_toast(str(ff_res.get("msg", "")))
				_refresh_all(true)
				queue_redraw()
		37:
			if selected_fleet_id != "" and state.fleets.has(selected_fleet_id) and state.systems.has(sid_ctx):
				var sh_res: Dictionary = state.start_shakedown_cruise(selected_fleet_id, sid_ctx)
				_show_toast(str(sh_res.get("msg", "")))
				_refresh_all(true)
				queue_redraw()
		40, 41, 42, 43:
			if fid_ctx != "" and state.fleets.has(fid_ctx):
				var r_idx_p: int = id - 40
				if r_idx_p >= 0 and r_idx_p < StrategicStateType.ROE_ORDER.size():
					var r_res: Dictionary = state.set_fleet_roe(fid_ctx, str(StrategicStateType.ROE_ORDER[r_idx_p]))
					_show_toast(str(r_res.get("msg", "")))
					_refresh_all(true)
					queue_redraw()
		45:
			if selected_fleet_id != "" and state.fleets.has(selected_fleet_id) and state.systems.has(sid_ctx):
				var d_flt: Dictionary = state.fleets[selected_fleet_id]
				var d_st: Dictionary = InSystemMovementType.pick_best_service_station(state, d_flt, sid_ctx)
				if not d_st.is_empty():
					var st_nm: String = str(d_st.get("name", "Station"))
					if str(d_flt.get("transit_to", "")) == "" and str(d_flt.get("system_id", "")) == sid_ctx:
						var d_res: Dictionary = state.order_fleet_in_system(selected_fleet_id, "dock", str(d_st.get("id", "")), Vector2(d_st.get("pos", Vector2.ZERO)), "Dock at %s" % st_nm)
						_show_toast(str(d_res.get("msg", "")))
						_refresh_all(true)
						queue_redraw()
					elif state.order_fleet_move(selected_fleet_id, sid_ctx):
						_invalidate_hover_route_cache()
						_dispatch_move_toast(d_flt, sid_ctx, "dispatched to dock at")
						_refresh_all(true)
						queue_redraw()
		44:
			if fid_ctx != "" and state.fleets.has(fid_ctx):
				var ar_res: Dictionary = PatrolOpsType.toggle_auto_rotate(state, fid_ctx)
				_show_toast(str(ar_res.get("msg", "")))
				_refresh_all(true)
				queue_redraw()
		46:
			if fid_ctx != "" and state.fleets.has(fid_ctx):
				var ad_res: Dictionary = AutonomousDetachmentsType.toggle_enabled(state, fid_ctx)
				_show_toast(str(ad_res.get("msg", "")))
				_refresh_all(true)
				queue_redraw()
		47:
			if fid_ctx != "" and state.fleets.has(fid_ctx):
				var rec_res: Dictionary = AutonomousDetachmentsType.recall_detachment(state, fid_ctx)
				_show_toast(str(rec_res.get("msg", "")))
				_invalidate_hover_route_cache()
				_refresh_all(true)
				queue_redraw()
		48:
			if state.systems.has(sid_ctx):
				var wh_res: Dictionary
				if state.is_wormhole_locked(sid_ctx):
					wh_res = state.lift_wormhole_lockout(state.player_faction, sid_ctx)
				elif selected_fleet_id != "" and state.fleets.has(selected_fleet_id):
					wh_res = state.enforce_wormhole_lockout(selected_fleet_id, sid_ctx)
				else:
					wh_res = {"ok": false, "msg": "Select a stationed fleet to enforce Wormhole Lockout."}
				_show_toast(str(wh_res.get("msg", "")))
				_invalidate_hover_route_cache()
				_refresh_all(true)
				queue_redraw()
		49:
			if selected_fleet_id != "" and state.fleets.has(selected_fleet_id) and state.systems.has(sid_ctx):
				var tr_res: Dictionary = BuShipsType.queue_fleet_tech_refit(state, state.player_faction, sid_ctx, selected_fleet_id)
				_show_toast(str(tr_res.get("msg", "")))
				_refresh_all(true)
				queue_redraw()
		10:
			if state.fleets.has(fid_ctx):
				selected_fleet_id = fid_ctx
				fleet_drawer_open = true
				_refresh_inspector()
				_open_convoy_modal(fid_ctx, "")
		11:
			if state.fleets.has(fid_ctx):
				selected_fleet_id = fid_ctx
				fleet_drawer_open = true
				_invalidate_hover_route_cache()
				_refresh_fleet_list()
				_refresh_inspector()
				queue_redraw()
		12:
			if state.fleets.has(fid_ctx):
				selected_fleet_id = fid_ctx
				_open_fleet_org_modal(fid_ctx)
		13:
			if state.fleets.has(fid_ctx):
				state.cancel_fleet_route(fid_ctx)
				_invalidate_hover_route_cache()
				_refresh_all(true)
				queue_redraw()
		14:
			if state.fleets.has(fid_ctx):
				var f_p: Dictionary = state.fleets[fid_ctx]
				var res_pp: Dictionary = PatrolOpsType.set_patrol_paused(state, fid_ctx, PatrolOpsType.is_patrolling(f_p))
				_show_toast(str(res_pp.get("msg", "")))
				_refresh_all(true)
				queue_redraw()
		15:
			if state.fleets.has(fid_ctx):
				var res_cp: Dictionary = PatrolOpsType.clear_patrol(state, fid_ctx)
				_show_toast(str(res_cp.get("msg", "")))
				_refresh_all(true)
				queue_redraw()
		28:
			if selected_fleet_id != "" and state.fleets.has(selected_fleet_id):
				var sid_swp: String = str(_ctx_poi_info.get("sys_id", system_view_sys_id))
				var res_swp: Dictionary = PatrolOpsType.order_investigate_system(state, selected_fleet_id, sid_swp)
				_show_toast(str(res_swp.get("msg", "")))
				_refresh_all(true)
				queue_redraw()
		20, 21, 22, 23, 24, 25, 26, 27:
			if selected_fleet_id != "" and state.fleets.has(selected_fleet_id):
				var kind_map := {20: "attack", 21: "escort", 22: "raid", 23: "capture", 24: "orbit", 25: "move", 26: "hyper", 27: "hold"}
				var okind := str(kind_map.get(id, "move"))
				var tid := str(_ctx_poi_info.get("id", ""))
				var tpos := Vector2(_ctx_poi_info.get("pos", Vector2.ZERO))
				var tlbl := str(_ctx_poi_info.get("name", okind.capitalize()))
				var res := state.order_fleet_in_system(selected_fleet_id, okind, tid, tpos, tlbl)
				_show_toast(str(res.get("msg", "")))
				_refresh_all(true)
				queue_redraw()


func refresh_cic_theme() -> void:
	var prim: Color = CicThemeType.token("accent_primary")
	var sec: Color = CicThemeType.token("accent_secondary")
	var muted: Color = CicThemeType.token("text_muted")
	var main_c: Color = CicThemeType.token("text_main")
	for mp in [top_bar, map_tools_panel, map_hint_panel, left_fleet_panel, right_command_panel, bottom_system_panel, fleet_officer_card, fleet_stats_card, encounter_panel, missing_prospector_banner]:
		if mp != null:
			(mp as MilspecPanelType).refresh_cic_theme()
	if admiralty_outliner != null:
		admiralty_outliner.refresh_cic_theme()
	if first_command_advisor != null:
		first_command_advisor.refresh_cic_theme()
	var banner_col: Color = Color(0.32, 0.58, 0.55, 0.92) if CicThemeType.active_palette() == "frontier" else Color(prim.r * 0.62, prim.g * 0.62, prim.b * 0.62, 0.90)
	if _left_fleet_banner != null:
		CicWidgetsType.style_console_banner(_left_fleet_banner, fleet_panel_title, banner_col)
	if _right_cmd_banner != null:
		CicWidgetsType.style_console_banner(_right_cmd_banner, right_cmd_title_lbl, banner_col)
	if _fleet_list_hdr_lbl != null:
		_fleet_list_hdr_lbl.add_theme_color_override("font_color", muted)
	if _inspector_ships_hdr_lbl != null:
		_inspector_ships_hdr_lbl.add_theme_color_override("font_color", prim)
	if _system_orbit_hdr_lbl != null:
		_system_orbit_hdr_lbl.add_theme_color_override("font_color", prim)
	if sys_panel_title != null:
		sys_panel_title.add_theme_color_override("font_color", main_c)
	if sys_panel_sub != null:
		sys_panel_sub.add_theme_color_override("font_color", prim)
	if sys_panel_owner != null:
		sys_panel_owner.add_theme_color_override("font_color", muted)
	if map_hint_lbl != null:
		map_hint_lbl.add_theme_color_override("font_color", CicThemeType.token("text_dim"))
	if fleet_hull_fill != null:
		fleet_hull_fill.color = CicThemeType.token("good")
	if fleet_ammo_fill != null:
		fleet_ammo_fill.color = prim
	if fleet_convoy_btn != null:
		fleet_convoy_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
		fleet_convoy_btn.add_theme_color_override("font_color", sec)
	if fleet_turnaround_btn != null:
		fleet_turnaround_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
		fleet_turnaround_btn.add_theme_color_override("font_color", Color(1.0, 0.80, 0.36))
	if fleet_tech_refit_btn != null:
		fleet_tech_refit_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
		fleet_tech_refit_btn.add_theme_color_override("font_color", Color(0.38, 0.94, 1.0))
	if grid_toggle_btn != null:
		grid_toggle_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", show_cic_grid))
		grid_toggle_btn.add_theme_color_override("font_color", prim if show_cic_grid else muted)
	if dispatch_bubble_bar != null:
		dispatch_bubble_bar.refresh_cic_theme()
	if quick_convoy_modal != null and quick_convoy_modal.visible:
		quick_convoy_modal.refresh_cic_theme()
	if bureau_drawer != null:
		bureau_drawer.refresh_cic_theme()
	if star_system_view != null:
		star_system_view.refresh_cic_theme()
	if cycle_briefing_modal != null:
		cycle_briefing_modal.refresh_cic_theme()
	_update_speed_buttons()
	queue_redraw()


func _show_missing_prospector_banner(ship_name: String, sys_name: String, date_txt: String, sys_id: String, raw_text: String) -> void:
	if missing_prospector_banner == null or missing_prospector_btn == null:
		return
	_missing_prospector_sys_id = sys_id
	_missing_prospector_timer = 14.0
	if ship_name != "" and sys_name != "":
		var loc_hint := "  [Click to Center]" if sys_id != "" else ""
		missing_prospector_btn.text = "MISSING PROSPECTOR: %s — Last seen at %s (%s)%s" % [ship_name, sys_name, date_txt, loc_hint]
	else:
		missing_prospector_btn.text = raw_text
	missing_prospector_btn.tooltip_text = "%s\nClick to center the Star Map on %s." % [raw_text, sys_name if sys_name != "" else "last-known location"]
	missing_prospector_banner.visible = true
	GameSettingsType.apply_scale_to_tree(missing_prospector_banner)
	_reposition_top_banners()


func _check_missing_prospector_logs() -> void:
	if state == null:
		return
	var logs: Array = state.events_log
	if logs.is_empty():
		return
	var head_sig := _event_sig(logs[0] as Dictionary)
	if head_sig == _seen_log_head_sig and logs.size() == _seen_log_count:
		return
	var scan_limit := mini(12, logs.size())
	var newest_match: Dictionary = {}
	for i in range(scan_limit):
		if typeof(logs[i]) != TYPE_DICTIONARY:
			continue
		var ev: Dictionary = logs[i]
		var sig := _event_sig(ev)
		if sig == _seen_log_head_sig and _seen_log_head_sig != "":
			break
		var txt := str(ev.get("text", ""))
		if txt.contains("[MISSING PROSPECTOR]") and not _seen_prospector_sigs.has(sig):
			_seen_prospector_sigs[sig] = true
			if newest_match.is_empty():
				newest_match = ev
	_seen_log_head_sig = head_sig
	_seen_log_count = logs.size()
	if not newest_match.is_empty():
		var raw := str(newest_match.get("text", ""))
		var cleaned := raw.replace("[MISSING PROSPECTOR]", "").strip_edges()
		var ship_n := ""
		var sys_n := ""
		var dt_n := str(newest_match.get("date", ""))
		var ls_idx := cleaned.find(" last seen at ")
		if ls_idx >= 0:
			ship_n = cleaned.substr(0, ls_idx).strip_edges()
			var rest := cleaned.substr(ls_idx + 14)
			var on_idx := rest.find(" on ")
			if on_idx >= 0:
				sys_n = rest.substr(0, on_idx).strip_edges()
				var after_on := rest.substr(on_idx + 4)
				var dash_idx := after_on.find(" — ")
				if dash_idx < 0:
					dash_idx = after_on.find(" - ")
				dt_n = (after_on.substr(0, dash_idx) if dash_idx >= 0 else after_on).strip_edges()
			else:
				sys_n = rest.strip_edges()
		var matched_sid := ""
		for sid in state.systems.keys():
			var sn := str((state.systems[sid] as Dictionary).get("name", ""))
			if sn != "" and ((sys_n != "" and sn.to_lower() == sys_n.to_lower()) or (sys_n == "" and raw.contains(sn))):
				matched_sid = str(sid)
				if sys_n == "":
					sys_n = sn
				break
		_show_missing_prospector_banner(ship_n, sys_n, dt_n, matched_sid, cleaned)


func _open_ship_dossier(uid: String) -> void:
	if state == null or ship_dossier == null or uid == "" or (encounter_panel != null and encounter_panel.visible):
		return
	sim_paused = true
	_update_speed_buttons()
	ship_dossier.open_for_ship(state, uid)
	_enforce_modal_z_order()


func _open_fleet_org_modal(fid: String) -> void:
	if state == null or fleet_org_modal == null or fid == "" or not state.fleets.has(fid) or (encounter_panel != null and encounter_panel.visible):
		return
	sim_paused = true
	drag_panning = false
	_update_speed_buttons()
	fleet_org_modal.open_for_fleet(state, fid)
	_enforce_modal_z_order()


var _audio: Variant = null
var _music_mgr: Variant = null


func set_audio_engine(aud: Variant) -> void:
	_audio = aud


func set_music_manager(mm: Variant) -> void:
	_music_mgr = mm


func _drain_pending_stingers() -> void:
	if state == null or state.pending_stingers.is_empty():
		return
	while not state.pending_stingers.is_empty():
		var sk: String = str(state.pending_stingers.pop_front())
		if _music_mgr != null and _music_mgr.has_method("play_stinger"):
			_music_mgr.play_stinger(sk)


func _play_sfx(kind: String, intensity: float = 0.85) -> void:
	if _audio != null and _audio.has_method("play"):
		_audio.play(kind, null, intensity)


func _open_bureau(tab_id: String) -> void:
	if state == null or bureau_drawer == null or encounter_panel.visible:
		return
	_play_sfx("ui_click", 0.80)
	if bureau_drawer.visible and bureau_drawer.active_tab == tab_id:
		bureau_drawer.close_drawer()
		_refresh_top_bar()
		return
	if tab_id == "bures":
		_advisor_bures_opened = true
	sim_paused = true
	_update_speed_buttons()
	bureau_drawer.open_tab(tab_id, state)
	_enforce_modal_z_order()
	_refresh_top_bar()
	_refresh_advisor_progress()


func _open_oni_dossiers() -> void:
	if state == null or bureau_drawer == null or encounter_panel.visible:
		return
	sim_paused = true
	_update_speed_buttons()
	bureau_drawer.open_oni_dossiers(state)
	_enforce_modal_z_order()
	_refresh_top_bar()


func _dispatch_move_toast(flt: Dictionary, target_sys_id: String, verb: String = "dispatched") -> void:
	if state == null or not state.systems.has(target_sys_id):
		return
	_play_sfx("comms_order", 0.78)
	var sname: String = str((state.systems[target_sys_id] as Dictionary)["name"])
	var pend: String = OniSystemType.pending_order_summary(state, str(flt.get("id", "")))
	if pend != "":
		_show_toast("%s -> %s (%s — Upgrade Gravitic Pulse for instant orders)" % [str(flt["name"]), sname, pend])
		return
	var cs: Dictionary = OniSystemType.fleet_comms_status(state, flt)
	var r_id: String = str(cs.get("reason", ""))
	if r_id == "gravitic_pulse" or r_id == "apollo_relay":
		_show_toast("%s %s to %s [FTL Instant]." % [str(flt["name"]), verb, sname])
	else:
		_show_toast("%s %s to %s." % [str(flt["name"]), verb, sname])


func _show_toast(msg: String) -> void:
	if status_toast_lbl == null:
		return
	status_toast_lbl.text = msg
	status_toast_lbl.visible = true
	toast_timer = 3.5
	_reposition_top_banners()


func _sync_orrery_clock() -> void:
	var modal_busy: bool = _is_modal_blocking()
	if star_system_view != null:
		star_system_view.clock_paused = sim_paused
		star_system_view.clock_speed = sim_speed
		star_system_view.modal_blocking = modal_busy
	_sync_modal_backdrop()
	_update_speed_buttons()


func _start_command_cycle(days: float) -> void:
	if state == null:
		return
	if _encounter_recon_active:
		sim_paused = true
		_show_toast("Resolve or disengage from the pending encounter first.")
		_update_speed_buttons()
		return
	if _neutral_supply_recon_active:
		sim_paused = true
		_show_toast("Decide on the neutral port supply offer first (click Return to Supply Decision).")
		_update_speed_buttons()
		return
	if cycle_briefing_modal != null:
		cycle_briefing_modal.visible = false
	if dispatch_bubble_bar != null:
		dispatch_bubble_bar.close_popovers()
	_advisor_cycle_started = true
	CommandCycleType.start_cycle(state, days)
	_play_sfx("ui_commit", 0.85)
	sim_paused = false
	_sync_orrery_clock()
	_refresh_advisor_progress()


func _toggle_cycle_pause_or_start() -> void:
	if state == null:
		return
	if not sim_paused:
		sim_paused = true
		var cc: Dictionary = CommandCycleType.ensure_state(state)
		CommandCycleType.pause_mid_cycle(state, "manual_pause", "Manual Admiralty pause")
		var rem: float = float(cc.get("remaining_days", 0.0))
		if OniSystemType.has_empire_ftl_relay(state, state.player_faction):
			_show_toast("CYCLE PAUSED (%.1fd left) — FTL Grav-Relay active: Instant real-time command!" % rem)
		else:
			_show_toast("CYCLE PAUSED (%.1fd left) — Instant in Capital/GP Nets/Admirals; frontier orders relay with lag." % rem)
		_refresh_all(true)
		_sync_orrery_clock()
	else:
		if _encounter_recon_active:
			_show_toast("Resolve or disengage from the pending encounter first.")
			_update_speed_buttons()
			return
		if _neutral_supply_recon_active:
			_show_toast("Decide on the neutral port supply offer first (click Return to Supply Decision).")
			_update_speed_buttons()
			return
		var cc: Dictionary = CommandCycleType.ensure_state(state)
		if bool(cc.get("active", false)) and float(cc.get("remaining_days", 0.0)) > 0.001:
			if cycle_briefing_modal != null:
				cycle_briefing_modal.visible = false
			sim_paused = false
			_sync_orrery_clock()
		else:
			_start_command_cycle(CommandCycleType.CYCLE_SHORT_DAYS)


func _format_speed_label(spd: float) -> String:
	if spd <= 0.65:
		return "0.5x"
	if spd <= 1.25:
		return "1x"
	if spd <= 2.5:
		return "2x"
	return "4x"


func _cycle_playback_speed() -> void:
	var idx: int = 0
	for i in range(SPEED_STEPS.size()):
		if is_equal_approx(float(SPEED_STEPS[i]), sim_speed):
			idx = (i + 1) % SPEED_STEPS.size()
			break
	var next_spd: float = float(SPEED_STEPS[idx])
	_set_clock(next_spd)


func _show_auto_slow_callout(hdr: String, body: String, sys_id: String, is_soft_pause: bool) -> void:
	if auto_slow_panel == null:
		return
	_auto_slow_sys_id = sys_id
	_auto_slow_is_soft_pause = is_soft_pause
	_auto_slow_timer = 0.0 if is_soft_pause else 9.0
	var col: Color = Color(0.96, 0.36, 0.34) if is_soft_pause else Color(0.96, 0.68, 0.22)
	if _auto_slow_hdr_lbl != null:
		_auto_slow_hdr_lbl.text = hdr
		_auto_slow_hdr_lbl.add_theme_color_override("font_color", col)
	if _auto_slow_body_lbl != null:
		_auto_slow_body_lbl.text = body
	if _auto_slow_focus_btn != null:
		_auto_slow_focus_btn.visible = (sys_id != "" and state != null and state.systems.has(sys_id))
	auto_slow_panel.visible = true
	_sync_panel_visibility()


func _open_cycle_briefing() -> void:
	if state == null or cycle_briefing_modal == null:
		return
	if encounter_panel != null and encounter_panel.visible:
		return
	if bureau_drawer != null and bureau_drawer.visible:
		bureau_drawer.close_drawer()
	if not sim_paused:
		sim_paused = true
		CommandCycleType.pause_mid_cycle(state, "manual_pause", "Opened Briefing")
	var cc: Dictionary = CommandCycleType.ensure_state(state)
	var raw_lb = cc.get("last_briefing", {})
	var brief: Dictionary = (raw_lb as Dictionary) if typeof(raw_lb) == TYPE_DICTIONARY else {}
	if brief.is_empty():
		var raw_items = cc.get("batched_items", [])
		var items_copy: Array = (raw_items as Array).duplicate(true) if typeof(raw_items) == TYPE_ARRAY else []
		brief = {
			"cycle_number": int(cc.get("cycle_number", 1)),
			"start_date": str(cc.get("start_date", state.date_string())),
			"end_date": state.date_string(),
			"days_elapsed": maxf(0.0, state.day_float - float(cc.get("start_day", state.day_float))),
			"halt_reason": str(cc.get("halt_reason", "")),
			"halt_detail": str(cc.get("halt_detail", "")),
			"items": items_copy,
			"counts": {},
		}
	cycle_briefing_modal.open_briefing(state, brief)
	_play_sfx("comms_chirp", 0.85)
	_enforce_modal_z_order()
	_sync_orrery_clock()


func _set_clock(spd: float) -> void:
	if spd <= 0.0:
		if not sim_paused and state != null:
			CommandCycleType.pause_mid_cycle(state, "manual_pause", "Paused")
		sim_paused = true
		_refresh_all(true)
	else:
		sim_speed = clampf(spd, 0.5, 4.0)
		if sim_paused:
			_show_toast("Cycle playback speed set to %s." % _format_speed_label(sim_speed))
	_sync_orrery_clock()


func _make_compact_top_btn_style(active: bool) -> StyleBoxFlat:
	var sb: StyleBoxFlat = CicThemeType.make_button_style("normal", active)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	return sb


func _update_speed_buttons() -> void:
	var has_active := false
	var rem_days := 0.0
	var brief_pending := false
	var has_brief := false
	if state != null:
		var cc: Dictionary = CommandCycleType.ensure_state(state)
		rem_days = float(cc.get("remaining_days", 0.0))
		has_active = bool(cc.get("active", false)) and rem_days > 0.001
		brief_pending = bool(cc.get("briefing_pending", false))
		var raw_lb = cc.get("last_briefing", {})
		has_brief = (typeof(raw_lb) == TYPE_DICTIONARY and not (raw_lb as Dictionary).is_empty()) or not (cc.get("batched_items", []) as Array).is_empty()
	if exec_10d_btn != null:
		if not sim_paused:
			exec_10d_btn.text = "|| %.1fd" % maxf(0.0, rem_days)
			exec_10d_btn.add_theme_stylebox_override("normal", _make_compact_top_btn_style(true))
			exec_10d_btn.add_theme_color_override("font_color", Color(1.0, 0.85, 0.42))
		elif has_active:
			exec_10d_btn.text = "▶ %.1fd" % rem_days
			exec_10d_btn.add_theme_stylebox_override("normal", _make_compact_top_btn_style(true))
			exec_10d_btn.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
		else:
			exec_10d_btn.text = "▶ 10d"
			exec_10d_btn.add_theme_stylebox_override("normal", _make_compact_top_btn_style(true))
			exec_10d_btn.add_theme_color_override("font_color", CicThemeType.token("good"))
	if exec_30d_btn != null:
		exec_30d_btn.disabled = has_active
		exec_30d_btn.add_theme_stylebox_override("normal", _make_compact_top_btn_style(false))
		exec_30d_btn.add_theme_color_override("font_color", CicThemeType.token("text_dim") if has_active else CicThemeType.token("accent_primary"))
	if cycle_speed_btn != null:
		cycle_speed_btn.text = _format_speed_label(sim_speed)
		var base_dps_t: float = ORRERY_BASE_DAYS_PER_SEC if system_view_active else GALAXY_BASE_DAYS_PER_SEC
		cycle_speed_btn.tooltip_text = "Playback speed (%s = %.2f days/sec in %s). Steps: 0.5x / 1x / 2x / 4x (Keys 1-4)." % [
			_format_speed_label(sim_speed),
			base_dps_t * sim_speed,
			"Orrery" if system_view_active else "Galaxy Map",
		]
		cycle_speed_btn.add_theme_stylebox_override("normal", _make_compact_top_btn_style(not sim_paused))
		cycle_speed_btn.add_theme_color_override("font_color", CicThemeType.token("accent_primary") if not sim_paused else CicThemeType.token("text_main"))
	if briefing_btn != null:
		briefing_btn.text = "Brief ●" if brief_pending else "Brief"
		briefing_btn.add_theme_stylebox_override("normal", _make_compact_top_btn_style(brief_pending))
		var b_col: Color = Color(1.0, 0.86, 0.40) if brief_pending else (CicThemeType.token("text_main") if has_brief else CicThemeType.token("text_muted"))
		briefing_btn.add_theme_color_override("font_color", b_col)
	if _dive_fx_overlay != null:
		_dive_fx_overlay.queue_redraw()


func _on_command_battle_pressed() -> void:
	if state == null or state.pending_encounter.is_empty() or _battle_dive_active:
		return
	sim_paused = true
	_encounter_recon_active = false
	encounter_panel.visible = false
	if encounter_recon_banner != null:
		encounter_recon_banner.visible = false
	_start_battle_zoom_dive(state.pending_encounter.duplicate(true))


func _on_auto_resolve_pressed() -> void:
	if state == null or state.pending_encounter.is_empty():
		return
	_encounter_recon_active = false
	var res := state.auto_resolve_pending()
	encounter_panel.visible = false
	if encounter_recon_banner != null:
		encounter_recon_banner.visible = false
	_invalidate_hover_route_cache()
	_show_toast(str(res.get("summary", "Engagement resolved.")))
	_refresh_all(true)
	queue_redraw()


func _on_inspect_encounter_system_pressed() -> void:
	if state == null or state.pending_encounter.is_empty():
		return
	var sys_id := str(state.pending_encounter.get("system_id", ""))
	if sys_id == "" or not state.systems.has(sys_id):
		return
	sim_paused = true
	_encounter_recon_active = true
	encounter_panel.visible = false
	open_system_view(sys_id)
	if encounter_recon_banner != null:
		encounter_recon_banner.visible = true
	_enforce_modal_z_order()
	_update_speed_buttons()


func _return_to_encounter_decision() -> void:
	_encounter_recon_active = false
	if encounter_recon_banner != null:
		encounter_recon_banner.visible = false
	if state != null and not state.pending_encounter.is_empty():
		_show_encounter_modal(state.pending_encounter)


func _on_retreat_encounter_pressed() -> void:
	if state == null or state.pending_encounter.is_empty():
		return
	var enc: Dictionary = state.pending_encounter
	var is_ambushed := bool(enc.get("caught_off_guard", false)) or (bool(enc.get("convoy_ambush", false)) and str(enc.get("convoy_side", "")) == "friendly")
	if is_ambushed:
		sim_paused = true
		_encounter_recon_active = false
		encounter_panel.visible = false
		if encounter_recon_banner != null:
			encounter_recon_banner.visible = false
		var fw_enc: Dictionary = enc.duplicate(true)
		fw_enc["fighting_withdrawal"] = true
		command_battle_requested.emit(fw_enc)
		return
	var res := state.retreat_pending_encounter()
	_encounter_recon_active = false
	encounter_panel.visible = false
	if encounter_recon_banner != null:
		encounter_recon_banner.visible = false
	_invalidate_hover_route_cache()
	_show_toast(str(res.get("msg", "Fleet disengaged.")))
	_refresh_all(true)
	queue_redraw()


func _show_neutral_supply_modal(prompt: Dictionary) -> void:
	if state == null:
		return
	var fid: String = str(prompt.get("fleet_id", ""))
	var est: Dictionary = BuLogType.estimate_neutral_supply_markup(state, fid)
	var cost_cr: int = int(est.get("cost_cr", 0))
	if cost_cr <= 0:
		return
	sim_paused = true
	drag_panning = false
	_neutral_supply_recon_active = false
	_neutral_supply_prompt = prompt.duplicate(true)
	_neutral_supply_fleet_id = fid
	_neutral_supply_sys_id = str(prompt.get("sys_id", ""))
	if _neutral_supply_sys_id == "" and state.fleets.has(fid):
		_neutral_supply_sys_id = str((state.fleets[fid] as Dictionary).get("system_id", ""))
	if neutral_supply_recon_banner != null:
		neutral_supply_recon_banner.visible = false
	_update_speed_buttons()
	if neutral_supply_panel == null:
		neutral_supply_panel = MilspecPanelType.new()
		neutral_supply_panel.elevated = true
		neutral_supply_panel.accent_border = true
		neutral_supply_panel.anchor_left = 0.5
		neutral_supply_panel.anchor_right = 0.5
		neutral_supply_panel.anchor_top = 0.5
		neutral_supply_panel.anchor_bottom = 0.5
		neutral_supply_panel.offset_left = -295
		neutral_supply_panel.offset_right = 295
		neutral_supply_panel.offset_top = -135
		neutral_supply_panel.offset_bottom = 135
		add_child(neutral_supply_panel)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 10)
		neutral_supply_panel.add_child(vb)
		var hdr := Label.new()
		hdr.text = "NEUTRAL PORT — COMMERCIAL SUPPLY MARKUP"
		hdr.add_theme_font_size_override("font_size", 13)
		hdr.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
		vb.add_child(hdr)
		neutral_supply_lbl = Label.new()
		neutral_supply_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		neutral_supply_lbl.add_theme_font_size_override("font_size", 12)
		neutral_supply_lbl.add_theme_color_override("font_color", CicThemeType.token("text_main"))
		vb.add_child(neutral_supply_lbl)
		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_END
		hb.add_theme_constant_override("separation", 8)
		vb.add_child(hb)
		neutral_supply_focus_btn = Button.new()
		neutral_supply_focus_btn.text = "Focus System (Pause)"
		neutral_supply_focus_btn.tooltip_text = "Keep the simulation paused and zoom straight into this neutral system to inspect your fleet and surroundings before deciding."
		neutral_supply_focus_btn.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
		neutral_supply_focus_btn.pressed.connect(_on_focus_neutral_supply_pressed)
		hb.add_child(neutral_supply_focus_btn)
		var skip_b := Button.new()
		skip_b.text = "Decline (Self-Repair Only)"
		skip_b.pressed.connect(func() -> void:
			_neutral_supply_recon_active = false
			_neutral_supply_prompt.clear()
			neutral_supply_panel.visible = false
			if neutral_supply_recon_banner != null:
				neutral_supply_recon_banner.visible = false
			_sync_modal_backdrop()
			_show_toast("Declined neutral commercial supplies — crews will conduct self-repairs only.")
		)
		hb.add_child(skip_b)
		neutral_supply_buy_btn = Button.new()
		neutral_supply_buy_btn.pressed.connect(func() -> void:
			var res: Dictionary = BuLogType.purchase_neutral_supplies(state, state.player_faction, _neutral_supply_fleet_id)
			_neutral_supply_recon_active = false
			_neutral_supply_prompt.clear()
			neutral_supply_panel.visible = false
			if neutral_supply_recon_banner != null:
				neutral_supply_recon_banner.visible = false
			_sync_modal_backdrop()
			_show_toast(str(res.get("msg", "")))
			_refresh_all(true)
		)
		hb.add_child(neutral_supply_buy_btn)
	neutral_supply_lbl.text = "%s has docked at %s (%s), a neutral port.\n\nNeutral stations do not issue free naval supplies. Your crews can still perform self-repairs in orbit, or you can purchase %d missing missiles & countermissile replenishment at a +65%% commercial markup for %d Cr." % [
		str(prompt.get("fleet_name", "Task Force")),
		str(prompt.get("station_name", "Neutral Station")),
		str(prompt.get("sys_name", "System")),
		int(est.get("missing_missiles", 0)),
		cost_cr]
	if neutral_supply_focus_btn != null:
		var sys_disp: String = str(prompt.get("sys_name", "System"))
		neutral_supply_focus_btn.text = "Focus %s" % sys_disp
		neutral_supply_focus_btn.visible = (_neutral_supply_sys_id != "" and state.systems.has(_neutral_supply_sys_id))
	var emp_ns: Dictionary = state.empires.get(state.player_faction, {})
	var treas_ns: float = float(emp_ns.get("treasury", 0.0))
	neutral_supply_buy_btn.text = "Buy Supplies at Markup (%d Cr)" % cost_cr
	neutral_supply_buy_btn.disabled = treas_ns < float(cost_cr)
	neutral_supply_buy_btn.tooltip_text = "Need %d Cr in treasury." % cost_cr if neutral_supply_buy_btn.disabled else "Purchase commercial ordnance replenishment at neutral port markup."
	neutral_supply_panel.visible = true
	_enforce_modal_z_order()


func _on_focus_neutral_supply_pressed() -> void:
	if state == null:
		return
	sim_paused = true
	_neutral_supply_recon_active = true
	if neutral_supply_panel != null:
		neutral_supply_panel.visible = false
	if _neutral_supply_fleet_id != "" and state.fleets.has(_neutral_supply_fleet_id):
		selected_fleet_id = _neutral_supply_fleet_id
	if _neutral_supply_sys_id != "" and state.systems.has(_neutral_supply_sys_id):
		selected_sys_id = _neutral_supply_sys_id
		var s_d: Dictionary = state.systems[_neutral_supply_sys_id]
		cam_world = Vector2(float(s_d.get("x", 0.0)), float(s_d.get("y", 0.0)))
		open_system_view(_neutral_supply_sys_id)
	if neutral_supply_recon_banner != null:
		neutral_supply_recon_banner.visible = true
	_enforce_modal_z_order()
	_update_speed_buttons()
	_refresh_all(true)
	queue_redraw()


func _return_to_neutral_supply_decision() -> void:
	_neutral_supply_recon_active = false
	if neutral_supply_recon_banner != null:
		neutral_supply_recon_banner.visible = false
	if not _neutral_supply_prompt.is_empty():
		_show_neutral_supply_modal(_neutral_supply_prompt)


func _show_encounter_modal(enc: Dictionary) -> void:
	sim_paused = true
	drag_panning = false
	_update_speed_buttons()
	if ship_dossier != null and ship_dossier.visible:
		ship_dossier.close_modal()
	if fleet_org_modal != null and fleet_org_modal.visible:
		fleet_org_modal.close_modal()
	if quick_convoy_modal != null and quick_convoy_modal.visible:
		quick_convoy_modal.close_modal()
	if dispatch_bubble_bar != null:
		dispatch_bubble_bar.close_popovers()
	if bureau_drawer != null and bureau_drawer.visible:
		bureau_drawer.close_drawer()
	var enc_kind := str(enc.get("encounter_kind", "fleet"))
	if encounter_hdr != null:
		if enc_kind == "skirmish":
			encounter_hdr.text = "PEACETIME GUNBOAT SKIRMISH (DRIVE-OFF ROE)"
			encounter_hdr.add_theme_color_override("font_color", Color(1.0, 0.78, 0.28))
		elif enc_kind == "convoy_ambush":
			encounter_hdr.text = "CONVOY AMBUSH — %s!" % str(enc.get("system_name", "DEEP SPACE")).to_upper()
			encounter_hdr.add_theme_color_override("font_color", Color(1.0, 0.80, 0.32))
		elif enc_kind == "pirate_base":
			encounter_hdr.text = "PIRATE BASE ASSAULT"
			encounter_hdr.add_theme_color_override("font_color", Color(1.0, 0.40, 0.88))
		else:
			encounter_hdr.text = "HOSTILE FLEET ENGAGEMENT"
			encounter_hdr.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
	var is_ambushed := bool(enc.get("caught_off_guard", false)) or (bool(enc.get("convoy_ambush", false)) and str(enc.get("convoy_side", "")) == "friendly")
	if encounter_retreat_btn != null:
		if is_ambushed:
			encounter_retreat_btn.text = "Fighting Withdrawal (Battle)"
			encounter_retreat_btn.add_theme_color_override("font_color", Color(1.0, 0.56, 0.34))
			encounter_retreat_btn.tooltip_text = "Caught off guard — retreating launches tactical combat where ships must burn for the map edge."
		else:
			encounter_retreat_btn.text = "Retreat (Disengage)"
			encounter_retreat_btn.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98))
			encounter_retreat_btn.tooltip_text = "Withdraw friendly fleets to a neighboring system without tactical combat."
	_encounter_recon_active = false
	if encounter_recon_banner != null:
		encounter_recon_banner.visible = false
	var dossier: Dictionary = BattleDossierType.build_dossier(state, enc)
	var oni_log_line: String = str(dossier.get("tactical_log_line", ""))
	var oni_mods: Dictionary = dossier.get("tactical_mods", {}) as Dictionary
	enc["oni_dossier_log"] = oni_log_line
	enc["oni_tactical_mods"] = oni_mods
	if state != null and not state.pending_encounter.is_empty():
		state.pending_encounter["oni_dossier_log"] = oni_log_line
		state.pending_encounter["oni_tactical_mods"] = oni_mods
	if encounter_auto_btn != null and state != null and state.has_method("preview_auto_resolve"):
		var ar_p: Dictionary = state.call("preview_auto_resolve", enc) as Dictionary
		if not ar_p.is_empty():
			var ar_w: int = int(ar_p.get("win_prob_pct", 50))
			encounter_auto_btn.text = "Auto-Resolve (~%d%%)" % ar_w
			encounter_auto_btn.tooltip_text = "%s (%d%% Win)\nEst. Losses: %s Friendly vs %s Hostile\nPower Ratio: %.2f:1" % [
				str(ar_p.get("verdict", "CONTESTED")), ar_w,
				str(ar_p.get("friendly_loss_text", "0")), str(ar_p.get("hostile_loss_text", "0")),
				float(ar_p.get("power_ratio", 1.0)),
			]
		else:
			encounter_auto_btn.text = "Auto-Resolve"
	if encounter_dossier_panel != null:
		encounter_dossier_panel.populate(state, enc, dossier)
	encounter_panel.visible = true
	_play_sfx("contact_alert", 0.90)
	_enforce_modal_z_order()
	GameSettingsType.apply_scale_to_tree(encounter_panel)
	CicThemeType.tween_modal_open(encounter_panel)


func _process(delta: float) -> void:
	if not visible or state == null:
		return
	ui_anim_t += delta
	var modal_busy: bool = _is_modal_blocking()
	if not sim_paused and not modal_busy:
		anim_t += delta
	if star_system_view != null:
		star_system_view.clock_paused = sim_paused
		star_system_view.clock_speed = sim_speed
		star_system_view.modal_blocking = modal_busy
	_sync_modal_backdrop()
	if not is_equal_approx(GameSettingsType.text_scale(), _last_layout_scale):
		_apply_responsive_layout(false)
	if _dive_active:
		_step_dive(minf(delta, 0.05))
		return
	# Build 401 (Packet 08): 0.35s cubic ease-in star-zoom before entering tactical battle
	if _battle_dive_active:
		_battle_dive_t += minf(delta, 0.05)
		var bt: float = clampf(_battle_dive_t / BATTLE_DIVE_DUR, 0.0, 1.0)
		var be: float = bt * bt * bt
		cam_world = _battle_dive_start_cam.lerp(_battle_dive_target_cam, be)
		map_zoom = lerpf(_battle_dive_start_zoom, minf(GALAXY_ZOOM_MAX, _battle_dive_start_zoom * 2.15), be)
		target_map_zoom = map_zoom
		queue_redraw()
		if bt >= 1.0:
			var emit_enc: Dictionary = _battle_dive_enc
			_battle_dive_active = false
			_battle_dive_enc = {}
			command_battle_requested.emit(emit_enc)
		return
	# Step 4X map construction / commissioning pulses
	_drain_pending_stingers()
	_scan_map_pulses()
	if not _strategic_map_pulses.is_empty():
		var wp_i: int = 0
		for pi in range(_strategic_map_pulses.size()):
			var pl: Dictionary = _strategic_map_pulses[pi] as Dictionary
			var pa: float = float(pl["age"]) + delta
			if pa < float(pl["dur"]):
				pl["age"] = pa
				_strategic_map_pulses[wp_i] = pl
				wp_i += 1
		_strategic_map_pulses.resize(wp_i)
		if not system_view_active:
			queue_redraw()
	if _auto_slow_timer > 0.0:
		_auto_slow_timer -= delta
		if _auto_slow_timer <= 0.0 and not _auto_slow_is_soft_pause and auto_slow_panel != null:
			auto_slow_panel.visible = false
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0 and status_toast_lbl != null:
			status_toast_lbl.visible = false
	if _missing_prospector_timer > 0.0:
		_missing_prospector_timer -= delta
		if _missing_prospector_timer <= 0.0:
			_dismiss_missing_prospector_banner()
	if oni_dossier_cue_btn != null and oni_dossier_cue_btn.visible:
		var cue_pulse := 0.84 + 0.16 * sin(ui_anim_t * 4.5)
		oni_dossier_cue_btn.modulate = Color(1.0, cue_pulse, 1.0, 1.0)
	if modal_busy:
		drag_panning = false
		return
	var need_galaxy_redraw := not sim_paused or drag_panning or _auto_enter_sys_id != "" or absf(map_zoom - target_map_zoom) > 0.0008
	if not need_galaxy_redraw and not system_view_active and typeof(state.oni) == TYPE_DICTIONARY:
		var oni_chk: Dictionary = state.oni as Dictionary
		if not (oni_chk.get("pending_radio_orders", []) as Array).is_empty() or not (oni_chk.get("pending_couriers", []) as Array).is_empty():
			need_galaxy_redraw = true
	if not system_view_active:
		_preview_refresh_accum += delta
		if _cam_pan_lerping:
			cam_world = cam_world.lerp(_cam_target_world, 1.0 - exp(-10.0 * delta))
			if cam_world.distance_to(_cam_target_world) < 0.75:
				cam_world = _cam_target_world
				_cam_pan_lerping = false
			queue_redraw()
		if _auto_enter_sys_id != "" and state.systems.has(_auto_enter_sys_id):
			var target_sp: Vector2 = Vector2((state.systems[_auto_enter_sys_id] as Dictionary)["pos"])
			cam_world = cam_world.lerp(target_sp, 1.0 - exp(-9.0 * delta))
		if absf(map_zoom - target_map_zoom) > 0.0008:
			var zooming_in_g: bool = target_map_zoom > map_zoom
			map_zoom = lerpf(map_zoom, target_map_zoom, 1.0 - exp(-14.0 * delta))
			if absf(map_zoom - target_map_zoom) <= 0.0008:
				map_zoom = target_map_zoom
				_zoom_anchor_active = false
			if _zoom_anchor_active:
				cam_world = _zoom_anchor_world - (_zoom_anchor_screen - size * 0.5) / maxf(0.05, map_zoom)
				if zooming_in_g and map_zoom > 2.05:
					var f_sid: String = _focus_preview_system_id()
					if f_sid != "" and state.systems.has(f_sid):
						var f_wpos: Vector2 = Vector2((state.systems[f_sid] as Dictionary)["pos"])
						var pull_t: float = clampf((map_zoom - 2.05) / 1.50, 0.0, 1.0)
						cam_world = cam_world.lerp(f_wpos, pull_t * (1.0 - exp(-5.5 * delta)))
						_zoom_anchor_world = _screen_to_world(_zoom_anchor_screen)
			queue_redraw()
		elif map_zoom > ORRERY_PREVIEW_START and not sim_paused:
			queue_redraw()
		if map_zoom >= ORRERY_HANDOFF_ZOOM and target_map_zoom >= ORRERY_HANDOFF_ZOOM - 0.05:
			var handoff_sid: String = _auto_enter_sys_id if _auto_enter_sys_id != "" else _focus_preview_system_id()
			if handoff_sid != "" and state.systems.has(handoff_sid):
				_auto_enter_sys_id = ""
				_zoom_anchor_active = false
				_start_dive_in(handoff_sid, true)
				return
		var focus_ctrl := get_viewport().gui_get_focus_owner()
		var pan := Vector2.ZERO
		if not (focus_ctrl is LineEdit or focus_ctrl is TextEdit):
			if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
				pan.x -= 1.0
			if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
				pan.x += 1.0
			if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
				pan.y -= 1.0
			if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
				pan.y += 1.0
			if GameSettingsType.edge_scroll_enabled() and not _is_modal_blocking():
				var mp: Vector2 = get_local_mouse_position()
				if mp.x >= 0.0 and mp.y >= 0.0 and mp.x <= size.x and mp.y <= size.y:
					const EDGE_PX: float = 14.0
					if mp.x <= EDGE_PX:
						pan.x -= 1.0
					elif mp.x >= size.x - EDGE_PX:
						pan.x += 1.0
					if mp.y <= EDGE_PX:
						pan.y -= 1.0
					elif mp.y >= size.y - EDGE_PX:
						pan.y += 1.0
		var dt_pan: float = minf(delta, 0.1)
		var max_spd_w: float = (380.0 * GameSettingsType.camera_pan_speed()) / maxf(0.35, map_zoom)
		if pan != Vector2.ZERO:
			_zoom_anchor_active = false
			_cam_pan_lerping = false
			_auto_enter_sys_id = ""
			var target_v: Vector2 = pan.normalized() * max_spd_w
			_cam_pan_vel = _cam_pan_vel.lerp(target_v, 1.0 - exp(-14.0 * dt_pan))
		elif _cam_pan_vel.length_squared() > 0.25:
			_cam_pan_vel *= exp(-12.0 * dt_pan)
			if _cam_pan_vel.length() < 2.0:
				_cam_pan_vel = Vector2.ZERO
		if _cam_pan_vel != Vector2.ZERO:
			cam_world += _cam_pan_vel * dt_pan
			queue_redraw()
	if not state.pending_encounter.is_empty() and encounter_panel != null and not encounter_panel.visible and not _encounter_recon_active:
		_show_encounter_modal(state.pending_encounter)
		_refresh_all(true)
	if not sim_paused and state.pending_encounter.is_empty():
		_heavy_refresh_accum += delta
		var old_day := int(floor(state.day_float))
		var cc_cur: Dictionary = CommandCycleType.ensure_state(state)
		if not bool(cc_cur.get("active", false)):
			CommandCycleType.start_cycle(state, CommandCycleType.CYCLE_SHORT_DAYS)
		var prev_head_sig: String = CommandCycleType.event_sig(state.events_log[0] as Dictionary) if not state.events_log.is_empty() else ""
		var safe_dt := minf(delta, 0.1)
		var base_dps: float = ORRERY_BASE_DAYS_PER_SEC if system_view_active else GALAXY_BASE_DAYS_PER_SEC
		var clamp_res: Dictionary = CommandCycleType.clamp_step_days(state, safe_dt * base_dps * sim_speed)
		var step_dt: float = float(clamp_res.get("dt", 0.0))
		var enc := state.step_days(step_dt)
		var log_scan: Dictionary = CommandCycleType.ingest_new_logs(state, prev_head_sig)
		var halted_mid_cycle: bool = false
		if state.pending_breakthrough_pause:
			state.pending_breakthrough_pause = false
			UiAudioType.play_cue("breakthrough_ping")
			CommandCycleType.record_item(state, "research", "info", "BuRes Breakthrough", "Research breakthrough achieved — inspect BuRes.", "", "bures")
			_show_toast("BuRes Breakthrough logged for Cycle Briefing.")
		if GalacticEventsType.has_pending_decision(state) and galactic_event_cue_btn != null and not galactic_event_cue_btn.visible:
			_refresh_galactic_event_cue()
		if MonopoleSystemType.has_pending_announcement(state):
			var mono_ann: Dictionary = MonopoleSystemType.consume_pending_announcement(state)
			var m_hdr: String = str(mono_ann.get("headline", "GRAVITIC MONOPOLE SEAMS DISCOVERED"))
			var m_body: String = str(mono_ann.get("body", ""))
			var m_sid: String = str(mono_ann.get("first_system_id", ""))
			CommandCycleType.record_item(state, "intel", "alert", m_hdr, m_body, m_sid, "")
			CommandCycleType.pause_mid_cycle(state, "monopole_discovery", m_body)
			sim_paused = true
			halted_mid_cycle = true
			_show_auto_slow_callout(m_hdr, m_body, m_sid, true)
			queue_redraw()
		if not state.pending_system_alert.is_empty():
			var alrt: Dictionary = state.pending_system_alert.duplicate(true)
			state.pending_system_alert.clear()
			var alrt_msg: String = "%s entered %s via %s." % [str(alrt.get("fleet_name", "Hostile")), str(alrt.get("system_name", "System")), str(alrt.get("entry", "Hyper-Limit"))]
			var alrt_sid: String = str(alrt.get("system_id", ""))
			if CommandCycleType.classify_system_alert_is_red(state, alrt):
				CommandCycleType.record_item(state, "combat", "alert", "RED ALERT: Hostile Incursion", alrt_msg, alrt_sid, "")
				CommandCycleType.pause_mid_cycle(state, "red_alert", alrt_msg)
				sim_paused = true
				halted_mid_cycle = true
				_show_auto_slow_callout("SOFT-PAUSE · HOSTILE INCURSION", alrt_msg, alrt_sid, true)
				_play_sfx("contact_alert", 0.72)
			else:
				if sim_speed > 0.5:
					sim_speed = 0.5
				CommandCycleType.record_item(state, "combat", "warn", "Sensor Contact", alrt_msg, alrt_sid, "")
				_show_auto_slow_callout("AUTO-SLOW 0.5x · SENSOR CONTACT", alrt_msg, alrt_sid, false)
				_play_sfx("comms_chirp", 0.65)
		if not state.pending_border_alert.is_empty():
			var balrt: Dictionary = state.pending_border_alert.duplicate(true)
			state.pending_border_alert.clear()
			var b_kind: String = str(balrt.get("kind", "sensor_contact"))
			var b_sid: String = str(balrt.get("system_id", ""))
			var b_msg: String = ""
			var b_hdr: String = ""
			if b_kind == "border_crossing":
				b_hdr = "AUTO-SLOW 0.5x · BORDER CROSSING"
				b_msg = "%s inbound from %s to %s (%s)." % [str(balrt.get("fleet_name", "Hostile")), str(balrt.get("from_name", "?")), str(balrt.get("system_name", "?")), str(balrt.get("entry", "Hyperlane"))]
			else:
				b_hdr = "AUTO-SLOW 0.5x · SENSOR COVERAGE"
				b_msg = "%s detected entering %s via %s." % [str(balrt.get("fleet_name", "Hostile")), str(balrt.get("system_name", "?")), str(balrt.get("entry", "Hyper-Limit"))]
			if sim_speed > 0.5:
				sim_speed = 0.5
			CommandCycleType.record_item(state, "intel", "warn", b_hdr, b_msg, b_sid, "")
			_show_auto_slow_callout(b_hdr, b_msg, b_sid, false)
			_play_sfx("comms_chirp", 0.60)
		if bool(log_scan.get("war_declared", false)) and not halted_mid_cycle:
			CommandCycleType.pause_mid_cycle(state, "war_declared", str(log_scan.get("war_detail", "War declared!")))
			sim_paused = true
			halted_mid_cycle = true
			_show_toast("RED ALERT — WAR DECLARED! Cycle paused.")
		if not state.pending_neutral_supply_prompt.is_empty():
			var nsp: Dictionary = state.pending_neutral_supply_prompt.duplicate(true)
			state.pending_neutral_supply_prompt.clear()
			CommandCycleType.pause_mid_cycle(state, "supply_prompt", "Neutral port supply offer")
			halted_mid_cycle = true
			_show_neutral_supply_modal(nsp)
		if not enc.is_empty():
			CommandCycleType.pause_mid_cycle(state, "encounter", "Fleet engagement triggered")
			halted_mid_cycle = true
			_show_encounter_modal(enc)
		var cycle_done: bool = CommandCycleType.consume_step(state, step_dt)
		if halted_mid_cycle:
			_sync_orrery_clock()
			_refresh_all(true)
		elif cycle_done:
			var brief: Dictionary = CommandCycleType.finish_cycle(state, "complete", "")
			sim_paused = true
			_refresh_all(true)
			if cycle_briefing_modal != null:
				cycle_briefing_modal.open_briefing(state, brief)
				_play_sfx("comms_chirp", 0.85)
				_enforce_modal_z_order()
			_sync_orrery_clock()
		else:
			_update_speed_buttons()
			if int(floor(state.day_float)) != old_day:
				var do_heavy := (sim_speed < 4.0) or (_heavy_refresh_accum >= FAST_HEAVY_INTERVAL)
				if do_heavy:
					_heavy_refresh_accum = 0.0
				_refresh_all(do_heavy)
	if not system_view_active and need_galaxy_redraw:
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or state == null:
		return
	if SettingsOverlayType.is_open() or PauseMenuOverlayType.is_open() or GlossaryOverlayType.is_open() or SaveBrowserOverlayType.is_open():
		return
	if quick_convoy_modal != null and quick_convoy_modal.visible:
		return
	if ship_dossier != null and ship_dossier.visible:
		return
	if fleet_org_modal != null and fleet_org_modal.visible:
		return
	if victory_modal != null and victory_modal.visible:
		return
	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner is LineEdit or focus_owner is TextEdit:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev: InputEventKey = event
		if kev.keycode == KEY_ESCAPE:
			if RichTooltipPanelType.has_locked_cards():
				RichTooltipPanelType.close_all_locked()
				get_viewport().set_input_as_handled()
				return
			if commission_orders_modal != null and commission_orders_modal.visible:
				commission_orders_modal.close_modal(true)
				get_viewport().set_input_as_handled()
				return
			if cycle_briefing_modal != null and cycle_briefing_modal.visible:
				cycle_briefing_modal.close_briefing()
				get_viewport().set_input_as_handled()
				return
			if neutral_supply_panel != null and neutral_supply_panel.visible:
				_neutral_supply_recon_active = false
				_neutral_supply_prompt.clear()
				neutral_supply_panel.visible = false
				if neutral_supply_recon_banner != null:
					neutral_supply_recon_banner.visible = false
				_sync_modal_backdrop()
				get_viewport().set_input_as_handled()
				return
			if flashpoint_panel != null and flashpoint_panel.visible:
				flashpoint_panel.visible = false
				_sync_modal_backdrop()
				get_viewport().set_input_as_handled()
				return
			if galactic_event_panel != null and galactic_event_panel.visible:
				galactic_event_panel.visible = false
				_sync_modal_backdrop()
				get_viewport().set_input_as_handled()
				return
			if encounter_panel != null and encounter_panel.visible:
				sim_paused = true
				_update_speed_buttons()
				pause_menu_requested.emit()
				get_viewport().set_input_as_handled()
				return
			if bureau_drawer != null and bureau_drawer.visible:
				bureau_drawer.close_drawer()
				get_viewport().set_input_as_handled()
				return
			if dispatch_bubble_bar != null and dispatch_bubble_bar.has_open_popover():
				dispatch_bubble_bar.close_popovers()
				get_viewport().set_input_as_handled()
				return
			if selected_fleet_id != "" or selected_sys_id != "" or fleet_drawer_open:
				_clear_selection()
				get_viewport().set_input_as_handled()
				return
			if system_view_active:
				_start_dive_out(false)
				get_viewport().set_input_as_handled()
				return
			sim_paused = true
			_update_speed_buttons()
			pause_menu_requested.emit()
			get_viewport().set_input_as_handled()
			return
		if _is_modal_blocking():
			return
		if GameSettingsType.hotkey_matches(kev, "strat_system_back"):
			if system_view_active:
				_start_dive_out(false)
				get_viewport().set_input_as_handled()
		elif GameSettingsType.hotkey_matches(kev, "strat_center_capital"):
			_fit_galaxy_view(false)
			queue_redraw()
			get_viewport().set_input_as_handled()
		elif GameSettingsType.hotkey_matches(kev, "strat_speed_pause"):
			_set_clock(0.0)
			get_viewport().set_input_as_handled()
		elif GameSettingsType.hotkey_matches(kev, "strat_speed_1"):
			_set_clock(0.5)
			get_viewport().set_input_as_handled()
		elif GameSettingsType.hotkey_matches(kev, "strat_speed_2"):
			_set_clock(1.0)
			get_viewport().set_input_as_handled()
		elif GameSettingsType.hotkey_matches(kev, "strat_speed_4"):
			_set_clock(2.0)
			get_viewport().set_input_as_handled()
		elif GameSettingsType.hotkey_matches(kev, "strat_speed_8"):
			_set_clock(4.0)
			get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if not visible or state == null or _is_modal_blocking() or system_view_active:
		return
	if event is InputEventMagnifyGesture:
		var mg: InputEventMagnifyGesture = event
		var mpos_mg: Vector2 = get_local_mouse_position()
		_zoom_anchor_screen = mpos_mg
		_zoom_anchor_world = _screen_to_world(mpos_mg)
		_zoom_anchor_active = true
		if mg.factor < 1.0:
			_auto_enter_sys_id = ""
		target_map_zoom = clampf(target_map_zoom * mg.factor, GALAXY_ZOOM_MIN, GALAXY_ZOOM_MAX)
		queue_redraw()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN) and mb.pressed:
			var z_in: bool = (mb.button_index == MOUSE_BUTTON_WHEEL_UP)
			if GameSettingsType.invert_zoom_wheel():
				z_in = not z_in
			var z_spd: float = GameSettingsType.camera_zoom_speed()
			var z_step: float = pow(1.0 + 0.13 * z_spd, maxf(0.25, mb.factor))
			_zoom_anchor_screen = mb.position
			_zoom_anchor_world = _screen_to_world(mb.position)
			_zoom_anchor_active = true
			if z_in:
				target_map_zoom = clampf(target_map_zoom * z_step, GALAXY_ZOOM_MIN, GALAXY_ZOOM_MAX)
			else:
				_zoom_in_star_notches = 0
				_auto_enter_sys_id = ""
				target_map_zoom = clampf(target_map_zoom / z_step, GALAXY_ZOOM_MIN, GALAXY_ZOOM_MAX)
			queue_redraw()
		elif mb.pressed and ((mb.button_index == MOUSE_BUTTON_RIGHT and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)) or (mb.button_index == MOUSE_BUTTON_LEFT and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))):
			_both_cam_pan = true
			_rmb_click_down = false
			drag_panning = false
			return
		elif _both_cam_pan and not mb.pressed and (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT):
			if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
				_both_cam_pan = false
			_rmb_click_down = false
			drag_panning = false
			return
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			drag_panning = mb.pressed
			drag_start_mouse = mb.position
			drag_start_cam = cam_world
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _flashpoint_charm_rect.size.x > 0.0 and _flashpoint_charm_rect.has_point(mb.position):
					_show_flashpoint_modal()
					return
				var hit_qcharm := _pick_quest_charm_at(mb.position)
				if hit_qcharm != "":
					var qres := MinorPolitiesType.fulfill_delivery_quest(state, state.player_faction, hit_qcharm)
					_show_toast(str(qres.get("msg", "")))
					selected_sys_id = hit_qcharm
					_invalidate_hover_route_cache()
					_refresh_all(true)
					queue_redraw()
					return
				var hit_flt := _pick_fleet_at(mb.position)
				var hit_sys := _pick_system_at(mb.position)
				if hit_flt != "":
					var is_player_flt: bool = state.fleets.has(hit_flt) and str((state.fleets[hit_flt] as Dictionary).get("faction", "")) == state.player_faction
					if mb.shift_pressed and is_player_flt:
						if sync_selected_ids.is_empty() and selected_fleet_id != "" and selected_fleet_id != hit_flt and state.fleets.has(selected_fleet_id) and str((state.fleets[selected_fleet_id] as Dictionary).get("faction", "")) == state.player_faction:
							sync_selected_ids.append(selected_fleet_id)
						if sync_selected_ids.has(hit_flt):
							sync_selected_ids.erase(hit_flt)
							if selected_fleet_id == hit_flt:
								selected_fleet_id = str(sync_selected_ids[sync_selected_ids.size() - 1]) if not sync_selected_ids.is_empty() else ""
						else:
							sync_selected_ids.append(hit_flt)
							selected_fleet_id = hit_flt
						fleet_drawer_open = (selected_fleet_id != "" or not sync_selected_ids.is_empty())
					else:
						sync_selected_ids.clear()
						selected_fleet_id = hit_flt
						fleet_drawer_open = true
					_invalidate_hover_route_cache()
					_refresh_fleet_list()
					_refresh_inspector()
					_sync_panel_visibility()
					queue_redraw()
				elif hit_sys != "":
					if mb.double_click:
						_start_dive_in(hit_sys, false)
					else:
						selected_sys_id = hit_sys
						_invalidate_hover_route_cache()
						_refresh_inspector()
						queue_redraw()
				else:
					_box_selecting = true
					_box_start = mb.position
					_box_end = mb.position
					_box_additive = mb.shift_pressed
			else:
				if _box_selecting:
					_box_selecting = false
					var drag_dist: float = _box_start.distance_to(mb.position)
					if drag_dist < 6.0:
						if not _box_additive:
							_clear_selection()
					else:
						var sel_rect: Rect2 = Rect2(_box_start, mb.position - _box_start).abs().grow(8.0)
						var matched_ids: Array[String] = []
						for fid_b in state.fleets.keys():
							var flt_b: Dictionary = state.fleets[fid_b]
							if str(flt_b.get("faction", "")) != state.player_faction:
								continue
							if sel_rect.has_point(_fleet_screen_pos(flt_b)):
								matched_ids.append(str(fid_b))
						if not _box_additive:
							sync_selected_ids.clear()
						elif sync_selected_ids.is_empty() and selected_fleet_id != "" and state.fleets.has(selected_fleet_id) and str((state.fleets[selected_fleet_id] as Dictionary).get("faction", "")) == state.player_faction:
							sync_selected_ids.append(selected_fleet_id)
						for mid in matched_ids:
							if not sync_selected_ids.has(mid):
								sync_selected_ids.append(mid)
						if sync_selected_ids.size() >= 2:
							selected_fleet_id = str(sync_selected_ids[0])
							fleet_drawer_open = true
							_show_toast("Selected %d fleets — Right-click a star to coordinate arrival." % sync_selected_ids.size())
						elif sync_selected_ids.size() == 1:
							selected_fleet_id = str(sync_selected_ids[0])
							fleet_drawer_open = true
							_show_toast("Selected %s (Shift+Click or drag to add fleets)." % str((state.fleets[selected_fleet_id] as Dictionary).get("name", "Fleet")))
						elif not _box_additive:
							_clear_selection()
						_invalidate_hover_route_cache()
						_refresh_fleet_list()
						_refresh_inspector()
						_sync_panel_visibility()
					queue_redraw()
				drag_panning = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				_rmb_click_down = true
				_rmb_press_shift = mb.shift_pressed
			else:
				var was_click := _rmb_click_down
				_rmb_click_down = false
				if was_click:
					var hit_flt_r := _pick_fleet_at(mb.position)
					var target_sys := _pick_system_at(mb.position)
					if target_sys != "" and sync_selected_ids.size() >= 2:
						var res := FleetSyncType.plan_coordinated_arrival(state, sync_selected_ids, target_sys)
						_show_toast(str(res.get("msg", "Coordinated strike plotted.")))
						if bool(res.get("ok", false)):
							sync_selected_ids.clear()
						_invalidate_hover_route_cache()
						_refresh_all(true)
						queue_redraw()
					elif target_sys != "" and _rmb_press_shift and selected_fleet_id != "" and state.fleets.has(selected_fleet_id):
						var sflt: Dictionary = state.fleets[selected_fleet_id]
						if str(sflt["faction"]) == state.player_faction and state.order_fleet_move(selected_fleet_id, target_sys):
							_invalidate_hover_route_cache()
							_dispatch_move_toast(sflt, target_sys, "dispatched")
							_refresh_all(true)
							queue_redraw()
					elif hit_flt_r != "":
						var nearby_sys: String = target_sys
						if nearby_sys == "" and state.fleets.has(hit_flt_r):
							var rf: Dictionary = state.fleets[hit_flt_r]
							for cand_k in [str(rf.get("transit_to", "")), str(rf.get("system_id", ""))]:
								if cand_k != "" and state.systems.has(cand_k):
									var csp: Vector2 = _world_to_screen(Vector2((state.systems[cand_k] as Dictionary)["pos"]))
									if csp.distance_to(mb.position) <= 44.0:
										nearby_sys = cand_k
										break
						if nearby_sys != "":
							_open_map_context_menu(mb.position, "sys", nearby_sys, hit_flt_r, nearby_sys)
						else:
							_open_map_context_menu(mb.position, "fleet", hit_flt_r, hit_flt_r, "")
					elif target_sys != "":
						_open_map_context_menu(mb.position, "sys", target_sys, "", target_sys)
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if _both_cam_pan or ((mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and (mm.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0):
			_both_cam_pan = true
			_rmb_click_down = false
			_box_selecting = false
			drag_panning = false
			_zoom_anchor_active = false
			_auto_enter_sys_id = ""
			cam_world -= mm.relative / maxf(0.35, map_zoom)
			queue_redraw()
			return
		if _box_selecting:
			_box_end = mm.position
			queue_redraw()
			return
		if drag_panning:
			_zoom_anchor_active = false
			_cam_pan_lerping = false
			_auto_enter_sys_id = ""
			cam_world = drag_start_cam - (mm.position - drag_start_mouse) / maxf(0.35, map_zoom)
			queue_redraw()
		else:
			_hover_world_pos = _screen_to_world(mm.position)
			_refresh_bottom_telemetry()
			var nh := _pick_system_at(mm.position)
			var nf := _pick_fleet_at(mm.position)
			var nqc := _pick_quest_charm_at(mm.position)
			var nfp := _flashpoint_charm_rect.size.x > 0.0 and _flashpoint_charm_rect.has_point(mm.position)
			var redraw_hover := false
			if nh != hover_sys_id:
				hover_sys_id = nh
				if nh != "":
					UiAudioType.play_cue("hover_tick")
				redraw_hover = true
			if nf != hover_fleet_id:
				hover_fleet_id = nf
				redraw_hover = true
			if nfp != _hover_flashpoint_charm:
				_hover_flashpoint_charm = nfp
				if nfp:
					var fp_h := FlashpointOpsType.active_flashpoint(state)
					if not fp_h.is_empty():
						tooltip_text = "FLASHPOINT: %s (%dd left)\nStarring %s %s (%s)\nClick to open Briefing (Command, Auto-Resolve, or Stand Down)." % [
							str(fp_h.get("title", "Flashpoint")), ceili(float(fp_h.get("days_left", 0.0))),
							str(fp_h.get("officer_rank", "CO")), str(fp_h.get("officer_name", "Officer")), str(fp_h.get("officer_ship", "Detachment"))]
				elif nqc == "":
					tooltip_text = ""
				redraw_hover = true
			if nqc != _hover_quest_charm_sid:
				_hover_quest_charm_sid = nqc
				if nqc != "":
					var qi := _minor_polity_delivery_quest_info(nqc)
					if not qi.is_empty():
						var rdy_str := "Click to fulfill now!" if bool(qi.get("can_afford", false)) else "Insufficient %s in stockpile (%d / %d)." % [str(qi.get("res_name", "")), int(qi.get("have", 0)), int(qi.get("need", 0))]
						tooltip_text = "%s (+%d Inf)\n%s\n%s" % [str(qi.get("title", "Delivery Quest")), int(qi.get("reward_inf", 35)), str(qi.get("desc", "")), rdy_str]
					else:
						tooltip_text = ""
				elif not nfp:
					tooltip_text = ""
				redraw_hover = true
			if redraw_hover:
				queue_redraw()


func _world_to_screen(w: Vector2) -> Vector2:
	return size * 0.5 + (w - cam_world) * map_zoom


func _screen_to_world(spos: Vector2) -> Vector2:
	return cam_world + (spos - size * 0.5) / maxf(0.05, map_zoom)


func _focus_preview_system_id() -> String:
	if state == null:
		return ""
	if _auto_enter_sys_id != "" and state.systems.has(_auto_enter_sys_id):
		return _auto_enter_sys_id
	if hover_sys_id != "" and state.systems.has(hover_sys_id):
		return hover_sys_id
	var best_id: String = ""
	var best_d: float = 175.0
	var mpos: Vector2 = get_local_mouse_position()
	for sid_k in state.systems.keys():
		var sid: String = str(sid_k)
		var sp: Vector2 = _world_to_screen(Vector2((state.systems[sid] as Dictionary)["pos"]))
		var d: float = sp.distance_to(mpos)
		if d < best_d:
			best_d = d
			best_id = sid
	if best_id != "":
		return best_id
	var scr_c: Vector2 = size * 0.5
	var best_cd: float = 220.0
	for sid_k2 in state.systems.keys():
		var sid2: String = str(sid_k2)
		var sp2: Vector2 = _world_to_screen(Vector2((state.systems[sid2] as Dictionary)["pos"]))
		var d2: float = sp2.distance_to(scr_c)
		if d2 < best_cd:
			best_cd = d2
			best_id = sid2
	return best_id


func _pick_system_at(mpos: Vector2) -> String:
	if state == null:
		return ""
	var best_id := ""
	var best_d := 22.0
	for sid in state.systems.keys():
		var sp := _world_to_screen(Vector2((state.systems[sid] as Dictionary)["pos"]))
		var d := sp.distance_to(mpos)
		if d < best_d:
			best_d = d
			best_id = str(sid)
	return best_id


func _minor_polity_delivery_quest_info(sid: String) -> Dictionary:
	if state == null or not state.systems.has(sid):
		return {}
	var s: Dictionary = state.systems[sid]
	if str(s.get("owner", "")) != "neutral" or not MinorPolitiesType.is_minor_polity(sid):
		return {}
	var pf := state.player_faction
	if MinorPolitiesType.is_subjugation_hostile(state, pf, sid):
		return {}
	var mp := MinorPolitiesType.get_polity(state, sid)
	if str(mp.get("status", "independent")) != "independent":
		return {}
	var q: Dictionary = mp.get("active_quest", {})
	var kind := str(q.get("kind", ""))
	if kind != "deliver_spares" and kind != "deliver_missiles":
		return {}
	var emp: Dictionary = state.empires.get(pf, {})
	var need := maxi(1, int(q.get("need_amt", q.get("target_amount", 50))))
	var have := 0
	var res_short := "Spr"
	var res_name := "Spares"
	if kind == "deliver_spares":
		have = int(emp.get("spares", 0))
		res_short = "Spr"
		res_name = "Spares"
	else:
		var ms: Dictionary = emp.get("missile_stocks", {})
		have = int(ms.get("standard", emp.get("missiles", 0))) if not ms.is_empty() else int(emp.get("missiles", 0))
		res_short = "Msl"
		res_name = "Missiles"
	return {
		"kind": kind,
		"title": str(q.get("title", "Delivery Quest")),
		"desc": str(q.get("desc", "")),
		"need": need,
		"have": have,
		"can_afford": have >= need,
		"res_short": res_short,
		"res_name": res_name,
		"reward_inf": int(q.get("reward_inf", 35)),
	}


func _pick_quest_charm_at(mpos: Vector2) -> String:
	for sid_k in _quest_charm_rects.keys():
		var r_val = _quest_charm_rects[sid_k]
		if r_val is Rect2 and (r_val as Rect2).has_point(mpos):
			return str(sid_k)
	return ""


func _show_flashpoint_modal() -> void:
	if state == null or flashpoint_panel == null:
		return
	var fp := FlashpointOpsType.active_flashpoint(state)
	if fp.is_empty():
		flashpoint_panel.visible = false
		return
	sim_paused = true
	_update_speed_buttons()
	flashpoint_hdr.text = "⚡ FLASHPOINT — %s" % str(fp.get("title", "Detached Action")).to_upper()
	var f_cls: Array = fp.get("friendly_classes", [])
	var h_cls: Array = fp.get("hostile_classes", [])
	var f_names := PackedStringArray()
	for fc in f_cls:
		f_names.append(str(StrategicStateType.CLASS_LABELS.get(str(fc), str(fc))))
	var h_names := PackedStringArray()
	for hc in h_cls:
		h_names.append(str(StrategicStateType.CLASS_LABELS.get(str(hc), str(hc))))
	var d_left := ceili(float(fp.get("days_left", 0.0)))
	var odds := int(fp.get("auto_odds", 65))
	var txt := "[color=#9ee8ff][b]System:[/b][/color] %s   |   [color=#ffd966][b]Response Window:[/b][/color] %d days left\n" % [str(fp.get("system_name", "?")), d_left]
	txt += "[color=#ffe680][b]Lead Officer:[/b][/color] %s %s (%s)\n\n" % [str(fp.get("officer_rank", "CO")), str(fp.get("officer_name", "Officer")), str(fp.get("officer_ship", "Detachment"))]
	txt += "%s\n\n" % str(fp.get("brief", ""))
	txt += "[color=#80ffaa][b]Detached Force (%s):[/b][/color] %s\n" % [str(fp.get("friendly_label", "Detachment")), ", ".join(f_names)]
	txt += "[color=#ff8a7a][b]Opposing Force (%s):[/b][/color] %s\n\n" % [str(fp.get("hostile_label", "Hostiles")), ", ".join(h_names)]
	txt += "[color=#80ffaa][b]On Victory:[/b][/color] %s\n" % str(fp.get("stakes_win", ""))
	txt += "[color=#ffaa7a][b]On Defeat (Story Hook — No RNG Permadeath):[/b][/color] %s" % str(fp.get("stakes_fail", ""))
	flashpoint_body.text = txt
	flashpoint_auto_btn.text = "Auto-Resolve (~%d%%)" % odds
	flashpoint_panel.visible = true
	_enforce_modal_z_order()


func _on_flashpoint_command_pressed() -> void:
	if state == null:
		return
	var enc := FlashpointOpsType.build_tactical_encounter(state)
	if enc.is_empty():
		if flashpoint_panel != null:
			flashpoint_panel.visible = false
		return
	if flashpoint_panel != null:
		flashpoint_panel.visible = false
	command_battle_requested.emit(enc)


func _on_flashpoint_auto_pressed() -> void:
	if state == null:
		return
	var res := FlashpointOpsType.auto_resolve_active(state)
	if flashpoint_panel != null:
		flashpoint_panel.visible = false
	_show_toast(str(res.get("msg", "Flashpoint resolved.")))
	_refresh_all(true)
	queue_redraw()


func _on_flashpoint_decline_pressed() -> void:
	if state == null:
		return
	var res := FlashpointOpsType.decline_active(state)
	if flashpoint_panel != null:
		flashpoint_panel.visible = false
	_show_toast(str(res.get("msg", "Flashpoint declined.")))
	_refresh_all(true)
	queue_redraw()


func _refresh_galactic_event_cue() -> void:
	if galactic_event_cue_btn == null or state == null:
		return
	var show_cue := GalacticEventsType.has_pending_decision(state) and not system_view_active
	galactic_event_cue_btn.visible = show_cue
	if show_cue:
		var ev: Dictionary = GalacticEventsType.active_event(state)
		var act_n: int = int(ev.get("act", 1))
		var rom: String = "ACT I" if act_n == 1 else ("ACT II" if act_n == 2 else "ACT III")
		var d_left: int = ceili(float(ev.get("days_left", 0.0)))
		var cmeta: Dictionary = GalacticEventsType.category_meta(str(ev.get("category", "crisis")))
		galactic_event_cue_btn.text = "✦ %s (%s): %s · %dd — Click for Decision" % [str(cmeta["label"]), rom, str(ev.get("short_title", "Crisis")), d_left]
		var oni_on := (oni_dossier_cue_btn != null and oni_dossier_cue_btn.visible)
		galactic_event_cue_btn.offset_top = 86.0 if oni_on else 48.0
		galactic_event_cue_btn.offset_bottom = 118.0 if oni_on else 80.0


func _make_event_effect_chip(text_s: String, tone: String) -> PanelContainer:
	var chip := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	var fg := Color(0.76, 0.85, 0.94)
	var bg := Color(0.10, 0.16, 0.24, 0.92)
	var bd := Color(0.32, 0.46, 0.62, 0.65)
	match tone:
		"good":
			fg = Color(0.54, 0.96, 0.68)
			bg = Color(0.06, 0.20, 0.13, 0.92)
			bd = Color(0.28, 0.72, 0.46, 0.72)
		"warn":
			fg = Color(1.0, 0.84, 0.44)
			bg = Color(0.22, 0.16, 0.06, 0.92)
			bd = Color(0.78, 0.60, 0.22, 0.72)
		"bad":
			fg = Color(1.0, 0.54, 0.52)
			bg = Color(0.24, 0.08, 0.09, 0.92)
			bd = Color(0.78, 0.28, 0.30, 0.72)
		"branch":
			fg = Color(0.46, 0.92, 1.0)
			bg = Color(0.06, 0.18, 0.24, 0.92)
			bd = Color(0.28, 0.74, 0.88, 0.78)
	sb.bg_color = bg
	sb.border_color = bd
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 7.0
	sb.content_margin_right = 7.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	chip.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	lbl.text = text_s
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", fg)
	chip.add_child(lbl)
	return chip


func _show_galactic_event_modal() -> void:
	if state == null or galactic_event_panel == null:
		return
	var ev: Dictionary = GalacticEventsType.active_event(state)
	if ev.is_empty() or not bool(ev.get("awaiting_choice", false)):
		galactic_event_panel.visible = false
		return
	sim_paused = true
	_update_speed_buttons()
	var brief: Dictionary = GalacticEventsType.get_act_brief(ev)
	var act_n: int = int(ev.get("act", 1))
	var pips: String = "● ○ ○" if act_n == 1 else ("● ● ○" if act_n == 2 else "● ● ●")
	var d_left: int = ceili(float(ev.get("days_left", 0.0)))
	var cat_s: String = str(brief.get("category", ev.get("category", "crisis")))
	var cmeta: Dictionary = GalacticEventsType.category_meta(cat_s)
	if galactic_event_tag_lbl != null:
		galactic_event_tag_lbl.text = str(cmeta["label"])
		galactic_event_tag_lbl.add_theme_color_override("font_color", cmeta["color"])
	galactic_event_hdr.text = "✦ %s" % str(ev.get("title", "GALACTIC EVENT")).to_upper()
	galactic_event_sub.text = "%s   |   %s   |   Sector: %s   |   %dd window" % [pips, str(brief.get("act_label", "ACT")), str(ev.get("system_name", "Frontier")), d_left]
	# Widescreen art banner or clean tactical header fallback
	var art_path: String = str(brief.get("art_path", ""))
	var loaded_tex: Texture2D = null
	if art_path != "" and ResourceLoader.exists(art_path):
		loaded_tex = load(art_path) as Texture2D
	if galactic_event_art != null and galactic_event_art_fallback != null and galactic_event_banner_frame != null:
		if loaded_tex != null:
			galactic_event_art.texture = loaded_tex
			galactic_event_art.visible = true
			galactic_event_art_fallback.visible = false
			galactic_event_banner_frame.custom_minimum_size = Vector2(0.0, 148.0)
		else:
			galactic_event_art.texture = null
			galactic_event_art.visible = false
			galactic_event_art_fallback.visible = true
			galactic_event_banner_frame.custom_minimum_size = Vector2(0.0, 44.0)
			galactic_event_art_fallback_lbl.text = "// ADMIRALTY DISPATCH  ·  %s  ·  %s  ·  SECTOR: %s //" % [
				str(cmeta["label"]), str(brief.get("act_label", "ACT")), str(ev.get("system_name", "FRONTIER")).to_upper()]
	galactic_event_body.text = str(brief.get("body", ""))
	CicWidgetsType.clear_children(galactic_event_choices_box)
	for c_item in (brief.get("choices", []) as Array):
		var cd: Dictionary = c_item
		var cid: String = str(cd.get("id", ""))
		var is_locked: bool = bool(cd.get("locked", false))
		var lock_reason: String = str(cd.get("lock_reason", "Locked by prior decision."))
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		galactic_event_choices_box.add_child(box)
		var btn := Button.new()
		btn.text = ("🔒 " + str(cd.get("label", "Choose"))) if is_locked else str(cd.get("label", "Choose"))
		btn.custom_minimum_size = Vector2(0.0, 32.0)
		btn.disabled = is_locked
		var c_col: Color = Color(0.55, 0.60, 0.66) if is_locked else (cd.get("color", Color(0.85, 0.92, 1.0)) as Color)
		btn.add_theme_color_override("font_color", c_col)
		btn.tooltip_text = lock_reason if is_locked else str(cd.get("detail", ""))
		btn.pressed.connect(func() -> void:
			var res := GalacticEventsType.choose_option(state, cid, false)
			if galactic_event_panel != null:
				galactic_event_panel.visible = false
			_show_toast(str(res.get("msg", "Decision recorded.")))
			_refresh_all(true)
			queue_redraw()
		)
		box.add_child(btn)
		var chips: Array = cd.get("chips", []) as Array
		if is_locked:
			var lflow := HFlowContainer.new()
			lflow.add_theme_constant_override("h_separation", 5)
			lflow.add_theme_constant_override("v_separation", 4)
			lflow.add_child(_make_event_effect_chip(lock_reason, "bad"))
			box.add_child(lflow)
		elif not chips.is_empty():
			var flow := HFlowContainer.new()
			flow.add_theme_constant_override("h_separation", 5)
			flow.add_theme_constant_override("v_separation", 4)
			for ch_item in chips:
				if typeof(ch_item) != TYPE_DICTIONARY:
					continue
				var chd: Dictionary = ch_item
				flow.add_child(_make_event_effect_chip(str(chd.get("text", "")), str(chd.get("tone", "info"))))
			box.add_child(flow)
		else:
			var det := Label.new()
			det.text = "   " + str(cd.get("detail", ""))
			det.add_theme_font_size_override("font_size", 11)
			det.add_theme_color_override("font_color", Color(0.70, 0.80, 0.90))
			box.add_child(det)
	galactic_event_panel.visible = true
	_enforce_modal_z_order()


func _pick_fleet_at(mpos: Vector2) -> String:
	if state == null:
		return ""
	var best_id := ""
	var best_score := 24.0
	for fid in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid]
		if (flt.get("ships", []) as Array).is_empty():
			continue
		if not FogOfWarType.is_fleet_visible_galaxy(state, state.player_faction, flt):
			continue
		var fp := _fleet_screen_pos(flt)
		var d := (fp + Vector2(3.0, 0.0)).distance_to(mpos)
		if d <= 24.0:
			var is_mine := str(flt.get("faction", "")) == state.player_faction
			var score := d - (4.0 if is_mine else 0.0)
			if score < best_score:
				best_score = score
				best_id = str(fid)
	return best_id


func _fleet_screen_pos(flt: Dictionary) -> Vector2:
	var base_s := _world_to_screen(Vector2(flt["world_pos"]))
	if str(flt["transit_to"]) != "":
		return base_s
	# Fan multiple visible same-side fleets orbiting the same star so each chevron is cleanly clickable
	var sid: String = str(flt.get("system_id", ""))
	var is_p := str(flt["faction"]) == state.player_faction
	var slot_idx: int = 0
	if state != null and sid != "":
		var peers: Array[String] = []
		for f_item in state.fleets_in_system(sid):
			var peer: Dictionary = f_item
			if str(peer.get("transit_to", "")) != "" or (peer.get("ships", []) as Array).is_empty():
				continue
			if not FogOfWarType.is_fleet_visible_galaxy(state, state.player_faction, peer):
				continue
			var peer_p: bool = str(peer.get("faction", "")) == state.player_faction
			if peer_p == is_p:
				peers.append(str(peer.get("id", "")))
		peers.sort()
		var found_i: int = peers.find(str(flt.get("id", "")))
		if found_i >= 0:
			slot_idx = found_i
	var offsets := [
		Vector2(22.0, -15.0),
		Vector2(27.0, 2.0),
		Vector2(14.0, -29.0),
		Vector2(24.0, 18.0),
		Vector2(4.0, -33.0),
	]
	var off: Vector2 = offsets[slot_idx % offsets.size()]
	if not is_p:
		off.x = -off.x
	return base_s + off


func _sync_top_bureau_highlights() -> void:
	var active_tid := str(bureau_drawer.active_tab) if (bureau_drawer != null and bureau_drawer.visible) else ""
	for tid in _top_bureau_btns.keys():
		var rec: Dictionary = _top_bureau_btns[tid]
		var btn: Button = rec.get("btn", null) as Button
		if btn == null:
			continue
		var is_active := (str(tid) == active_tid and active_tid != "")
		if is_active:
			var sb: StyleBoxFlat = rec.get("active_sb", null) as StyleBoxFlat
			if sb == null:
				var acc: Color = rec.get("accent", Color(0.55, 0.92, 1.0))
				sb = StyleBoxFlat.new()
				sb.bg_color = Color(acc.r * 0.24, acc.g * 0.24, acc.b * 0.24, 0.92)
				sb.border_color = Color(acc.r, acc.g, acc.b, 0.98)
				sb.set_border_width_all(2)
				sb.set_corner_radius_all(4)
				sb.content_margin_left = 8.0
				sb.content_margin_right = 8.0
				sb.content_margin_top = 4.0
				sb.content_margin_bottom = 4.0
				rec["active_sb"] = sb
			btn.add_theme_stylebox_override("normal", sb)
			btn.add_theme_stylebox_override("hover", sb)
			btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
		else:
			btn.remove_theme_stylebox_override("normal")
			btn.remove_theme_stylebox_override("hover")
			btn.remove_theme_color_override("font_color")


func _refresh_top_bar() -> void:
	_sync_top_bureau_highlights()
	if state == null:
		return
	var emp: Dictionary = state.empires[state.player_faction]
	var fdef: Dictionary = StrategicStateType.FACTION_DEFS[state.player_faction]
	var fcol := StrategicStateType.faction_color(state.player_faction)
	var m_out := BuLogType.projected_monthly_output(state, state.player_faction)
	var bp := BuPersType.ensure_empire_bupers(state, state.player_faction)
	var ann_grads := BuPersType.annual_crew_graduation(state, state.player_faction)
	var b_proj := BudgetLedgerType.compute_projection(state, state.player_faction, m_out)
	empire_lbl.text = str(emp["short"])
	empire_lbl.tooltip_text = "%s (%s)\nPros: %s\nCons: %s" % [str(emp["name"]), str(emp["short"]), str(fdef["pros"]), str(fdef["cons"])]
	empire_lbl.add_theme_color_override("font_color", fcol)
	if _top_title_lbl != null:
		_top_title_lbl.text = "HONOR OF THE FLEET // %s" % str(emp["name"]).to_upper()
	if fleet_panel_title != null:
		fleet_panel_title.text = "[ FLEET STATUS | %s ]" % str(emp["name"]).to_upper()
	var run_tag: String = "PAUSED" if sim_paused else "RUNNING %s" % _format_speed_label(sim_speed)
	date_lbl.text = "DATE: %s  ·  %s" % [state.date_string().replace(" PD · ", " P.D. · "), run_tag]
	var debt_cr := float(emp.get("debt_cr", 0.0))
	var f_stage := BudgetLedgerType.fiscal_stage(emp)
	if debt_cr > 0.01:
		treasury_lbl.text = "%d DEBT" % roundi(float(emp["treasury"]))
		treasury_lbl.add_theme_color_override("font_color", Color(1.0, 0.34, 0.32))
		treasury_pill.tooltip_text = "Treasury: %d Cr\nIMPERIAL DEBT: %d Cr (%s · Mo %d · 10%%/yr interest)\nBase Annual Budget: %d Cr/yr\nProjected Full-Year Net: %+d Cr/yr\n(Click to open Budget Ledger & pay down debt)" % [
			roundi(float(emp["treasury"])), roundi(debt_cr), BudgetLedgerType.fiscal_stage_label(f_stage), int(emp.get("debt_months", 0)),
			roundi(float(emp["annual_budget"])), roundi(float(b_proj["full_year_net_est"]))]
	else:
		treasury_lbl.text = "%d" % roundi(float(emp["treasury"]))
		treasury_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.40))
		treasury_pill.tooltip_text = "Treasury: %d Cr\nBase Annual Budget: %d Cr/yr\nProjected Full-Year Net: %+d Cr/yr\n(Click to open Budget Ledger)" % [
			roundi(float(emp["treasury"])), roundi(float(emp["annual_budget"])), roundi(float(b_proj["full_year_net_est"]))]
	var emp_ms := BuLogType.ensure_missile_stocks(emp)
	var mbd: Dictionary = m_out.get("missile_breakdown", {})
	missiles_lbl.text = "%d" % int(emp["missiles"])
	missiles_pill.tooltip_text = "Total Missile Stockpile: %d (+%d/mo)\n• Standard: %d (+%d/mo)\n• Extended-Range (EXT): %d (+%d/mo)\n• Stealth (STL): %d (+%d/mo)\n• EW / Jammer (EW): %d (+%d/mo)\n• Intel Probe (PRB): %d (+%d/mo)\n(Click to open BuLog & set per-world Ordnance Lines)" % [
		int(emp["missiles"]), int(m_out["missiles"]),
		int(emp_ms["standard"]), int(mbd.get("standard", 0)),
		int(emp_ms["extended"]), int(mbd.get("extended", 0)),
		int(emp_ms["stealth"]), int(mbd.get("stealth", 0)),
		int(emp_ms["ew"]), int(mbd.get("ew", 0)),
		int(emp_ms["probe"]), int(mbd.get("probe", 0))]
	spares_lbl.text = "%d" % int(emp["spares"])
	spares_pill.tooltip_text = "Spares Stockpile: %d (+%d/mo)\nUsed for ship construction, drydock/field repairs, slipway expansion & depot upgrades.\n(Click to open BuLog)" % [
		int(emp["spares"]), int(m_out["spares"])]
	crew_lbl.text = "%d" % int(bp["crew_pool"])
	crew_pill.tooltip_text = "BuPers Crew Pool: %d trained ratings\nAnnual Naval Academy Graduation: +%d/yr\nUsed to crew newly built ships & replenish battle losses.\n(Click to open BuPers)" % [
		int(bp["crew_pool"]), ann_grads]
	var appr := roundi(float(emp["approval"]))
	var appr_col := Color(0.45, 1.0, 0.60) if appr >= 60 else (Color(1.0, 0.78, 0.30) if appr >= 40 else Color(1.0, 0.38, 0.32))
	approval_lbl.text = "%d%%" % appr
	approval_lbl.add_theme_color_override("font_color", appr_col)
	approval_icon.texture = StrategicIconsType.get_icon("approval", appr_col)
	approval_pill.tooltip_text = "Government Political Approval: %d%%\nScales Annual Naval Budget by %.2fx (Projected Grant: %d Cr).\nVictories raise approval; defeats, ship losses & deficits lower it.\n(Click to open Budget Ledger)" % [
		appr, float(b_proj["approval_mult"]), roundi(float(b_proj["grant_cr"]))]
	if diplo_btn != null:
		var in_cnt := (state.diplomatic_inbox as Array).size()
		diplo_btn.text = "Diplo (%d)" % in_cnt if in_cnt > 0 else "Diplo"
		diplo_btn.modulate = Color(1.0, 0.88, 0.42) if in_cnt > 0 else Color.WHITE
	if oni_btn != null:
		var o_dict := OniSystemType.ensure_oni(state)
		var q_ready := 0
		var q_act := 0
		for op_i in (o_dict["staged_ops"] as Array):
			var op_d: Dictionary = op_i
			if bool(op_d.get("quest_completed", false)) and str(op_d.get("status", "staged")) != "executing":
				q_ready += 1
			elif not bool(op_d.get("quest_expired", false)):
				q_act += 1
		var unread_dos := bool(o_dict.get("dossier_unread", false))
		oni_btn.text = "ONI (!)" if (q_ready > 0 or unread_dos) else ("ONI (%d)" % q_act if q_act > 0 else "ONI")
		oni_btn.modulate = Color(0.50, 1.0, 0.78) if q_ready > 0 else (Color(0.95, 0.65, 1.0) if unread_dos else Color.WHITE)
		if oni_dossier_cue_btn != null:
			var drawer_open := (bureau_drawer != null and bureau_drawer.visible) or (encounter_panel != null and encounter_panel.visible) or (victory_modal != null and victory_modal.visible)
			var want_cue := unread_dos and GameSettingsType.is_oni_dossier_banner_enabled() and not drawer_open
			if oni_dossier_cue_btn.visible != want_cue:
				oni_dossier_cue_btn.visible = want_cue
				_reposition_top_banners()
	var cur_day_i: int = int(floor(state.day_float))
	if objectives_btn != null and (_obj_cache_day < 0 or abs(cur_day_i - _obj_cache_day) >= 5):
		_obj_cache_day = cur_day_i
		var vs := ConquestSystemType.ensure_victory_state(state)
		var obj := ConquestSystemType.evaluate_objectives(state, state.player_faction)
		var best_pct := roundi(maxf(float(obj["dominion_pct"]), maxf(float(obj["hegemony_pct"]), float(obj["diplomatic_pct"]))) * 100.0)
		var vs_st := str(vs.get("status", "active"))
		objectives_btn.text = "VICTORY" if vs_st == "victory" else ("Goals %d%%" % best_pct)
		objectives_btn.modulate = Color(0.45, 1.0, 0.65) if vs_st == "victory" else Color(1.0, 0.90, 0.48)
		objectives_btn.tooltip_text = "Campaign Victory Objectives (Click to inspect):\n• Galactic Dominion: %d%% (%d/%d systems)\n• Economic Hegemony: %d%%\n• Grand Coalition: %d%%\nActive Sieges: %d  ·  Our Systems Blockaded: %d" % [
			roundi(float(obj["dominion_pct"]) * 100.0), int(obj["owned_systems"]), int(obj.get("dominion_target", ConquestSystemType.dominion_systems_target(state))),
			roundi(float(obj["hegemony_pct"]) * 100.0), roundi(float(obj["diplomatic_pct"]) * 100.0),
			int(obj["active_sieges_ours"]), int(obj["blockaded_ours"])]
	if fleets_toggle_btn != null:
		var flt_cnt := 0
		for fid_c in state.fleets.keys():
			if str((state.fleets[fid_c] as Dictionary).get("faction", "")) == state.player_faction:
				flt_cnt += 1
		fleets_toggle_btn.text = "Fleets (%d)" % flt_cnt
		var want_f_active := fleet_drawer_open or selected_fleet_id != ""
		if want_f_active != _last_fleets_btn_active:
			_last_fleets_btn_active = want_f_active
			fleets_toggle_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", want_f_active))
	_update_speed_buttons()
	_refresh_bottom_telemetry()


func _refresh_bottom_telemetry() -> void:
	if _telem_left_lbl == null or _telem_right_lbl == null:
		return
	var cx: float = _hover_world_pos.x * 0.08
	var cy: float = _hover_world_pos.y * 0.08
	var view_tag: String = "STRATEGIC NAVAL NETWORK"
	if system_view_active and state != null and state.systems.has(system_view_sys_id):
		view_tag = "SYSTEM ORRERY · %s" % str((state.systems[system_view_sys_id] as Dictionary).get("name", system_view_sys_id)).to_upper()
	_telem_left_lbl.text = "COORDINATES: %6.3f : %6.3f  |  MAP VIEW: %s" % [cx, cy, view_tag]
	var grid_ly: float = clampf(4.2 / maxf(0.25, map_zoom), 0.4, 24.0)
	var base_dps_lbl: String = "0.25 d/s" if system_view_active else "0.50 d/s"
	var st_tag: String = "PAUSED" if sim_paused else "ACTIVE %s (%s)" % [_format_speed_label(sim_speed), base_dps_lbl]
	var sec_tag: String = "SECTOR CORE"
	if state != null:
		var sid_t: String = selected_sys_id if selected_sys_id != "" else (system_view_sys_id if system_view_active else "")
		if sid_t != "" and state.systems.has(sid_t):
			sec_tag = str((state.systems[sid_t] as Dictionary).get("name", sid_t)).to_upper()
		else:
			var cap_id: String = str((state.empires.get(state.player_faction, {}) as Dictionary).get("capital", ""))
			if cap_id != "" and state.systems.has(cap_id):
				sec_tag = str((state.systems[cap_id] as Dictionary).get("name", cap_id)).to_upper()
	var b_sfx: String = ("  |  Build %s" % _build_label_str) if _build_label_str != "" else ""
	_telem_right_lbl.text = "GRID SCALE: %.1f LY  |  STATUS: %s  |  SECTOR: %s%s" % [grid_ly, st_tag, sec_tag, b_sfx]


func _refresh_all(force_heavy: bool = true) -> void:
	if state == null:
		return
	# Clear stale fleet selection & sync ids if a fleet was wiped out in battle
	if selected_fleet_id != "" and not state.fleets.has(selected_fleet_id):
		selected_fleet_id = ""
		_invalidate_hover_route_cache()
	var valid_sync: Array = []
	for sid_f in sync_selected_ids:
		if state.fleets.has(str(sid_f)):
			valid_sync.append(str(sid_f))
	sync_selected_ids = valid_sync
	_refresh_top_bar()
	_refresh_galactic_event_cue()
	_check_missing_prospector_logs()
	_check_victory_proclamation()
	if force_heavy:
		_refresh_fleet_list()
		_refresh_inspector()
		_refresh_log()
		if admiralty_outliner != null:
			admiralty_outliner.refresh_from_state(state, selected_fleet_id)
		if bureau_drawer != null and bureau_drawer.visible:
			bureau_drawer.refresh(state)
	_refresh_advisor_progress()
	if system_view_active and star_system_view != null:
		star_system_view.selected_fleet_id = selected_fleet_id
		star_system_view.refresh_from_state()


func show_new_campaign_onboarding() -> void:
	if state == null:
		return
	_advisor_active = true
	_advisor_inspected = false
	_advisor_bures_opened = false
	_advisor_cycle_started = false
	var emp: Dictionary = state.empires.get(state.player_faction, {}) as Dictionary
	var bures: Dictionary = emp.get("bures", {}) as Dictionary
	_advisor_init_rd_pct = float(bures.get("rd_budget_pct", 0.0))
	if first_command_advisor != null:
		first_command_advisor.reset_advisor()
	if commission_orders_modal != null:
		var f_disp: String = str(emp.get("name", str(state.player_faction).capitalize()))
		commission_orders_modal.open_for_faction(str(state.player_faction), f_disp)
	sim_paused = true
	_enforce_modal_z_order()
	_sync_panel_visibility()
	_refresh_advisor_progress()


func _focus_system_or_fleet(sys_id: String, fleet_id: String = "") -> void:
	if state == null:
		return
	var target_sid: String = sys_id
	if fleet_id != "" and state.fleets.has(fleet_id):
		selected_fleet_id = fleet_id
		_advisor_inspected = true
		var flt: Dictionary = state.fleets[fleet_id] as Dictionary
		target_sid = str(flt.get("system_id", ""))
		var t_to: String = str(flt.get("transit_to", ""))
		if t_to != "" and state.systems.has(target_sid) and state.systems.has(t_to):
			var a_pos: Vector2 = Vector2((state.systems[target_sid] as Dictionary)["pos"])
			var b_pos: Vector2 = Vector2((state.systems[t_to] as Dictionary)["pos"])
			_cam_target_world = a_pos.lerp(b_pos, clampf(float(flt.get("transit_progress", 0.0)), 0.0, 1.0))
			_cam_pan_lerping = true
			_cam_pan_vel = Vector2.ZERO
		elif state.systems.has(target_sid):
			selected_sys_id = target_sid
			_cam_target_world = Vector2((state.systems[target_sid] as Dictionary)["pos"])
			_cam_pan_lerping = true
			_cam_pan_vel = Vector2.ZERO
	elif target_sid != "" and state.systems.has(target_sid):
		selected_sys_id = target_sid
		selected_fleet_id = ""
		_cam_target_world = Vector2((state.systems[target_sid] as Dictionary)["pos"])
		_cam_pan_lerping = true
		_cam_pan_vel = Vector2.ZERO
	_refresh_all(true)
	_sync_panel_visibility()
	queue_redraw()


func _focus_home_fleet_and_orrery() -> void:
	if state == null:
		return
	var home_fid: String = ""
	var home_sid: String = ""
	for fid_raw in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid_raw] as Dictionary
		if str(flt.get("faction", "")) == str(state.player_faction):
			home_fid = str(fid_raw)
			home_sid = str(flt.get("system_id", ""))
			break
	if home_fid != "":
		selected_fleet_id = home_fid
		_advisor_inspected = true
	if home_sid != "" and state.systems.has(home_sid):
		selected_sys_id = home_sid
		open_system_view(home_sid)
	else:
		_refresh_all(true)
		_sync_panel_visibility()


func _on_advisor_step_action(step_id: String) -> void:
	if state == null:
		return
	match step_id:
		"inspect":
			_focus_home_fleet_and_orrery()
		"buships":
			_open_bureau("buships")
		"bures":
			_open_bureau("bures")
		"cycle":
			_start_command_cycle(CommandCycleType.CYCLE_SHORT_DAYS)


func _refresh_advisor_progress() -> void:
	if state == null or first_command_advisor == null or not _advisor_active:
		return
	if selected_fleet_id != "" or system_view_active:
		_advisor_inspected = true
	var done_buships: bool = false
	for sid_raw in state.systems.keys():
		var sd: Dictionary = state.systems[sid_raw] as Dictionary
		if str(sd.get("owner", "")) == str(state.player_faction) and not (sd.get("build_queue", []) as Array).is_empty():
			done_buships = true
			break
	var emp: Dictionary = state.empires.get(state.player_faction, {}) as Dictionary
	var bures: Dictionary = emp.get("bures", {}) as Dictionary
	var cur_rd: float = float(bures.get("rd_budget_pct", 0.0))
	var done_bures: bool = _advisor_bures_opened or (_advisor_init_rd_pct >= 0.0 and absf(cur_rd - _advisor_init_rd_pct) > 0.05)
	var done_cycle: bool = _advisor_cycle_started or float(state.day_float) >= 1.0
	first_command_advisor.update_progress(_advisor_inspected, done_buships, done_bures, done_cycle)


func _refresh_fleet_list() -> void:
	if sync_banner != null:
		sync_banner.visible = sync_selected_ids.size() >= 2
		if sync_banner.visible:
			sync_banner_lbl.text = "SYNC (%d fleets): Right-click star! (Drag / Shift+Click)" % sync_selected_ids.size()
	if not fleet_drawer_open and selected_fleet_id == "":
		_fleet_list_dirty = true
		return
	_fleet_list_dirty = false
	CicWidgetsType.clear_children(fleet_list_box)
	# Build 371 (AAA Polish #10): Collect, summarize, filter, and sort all player fleets.
	var all_rows: Array = []
	var tot_hulls: int = 0
	var tot_pwr: float = 0.0
	var srv_alerts: int = 0
	for fid in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid]
		if str(flt["faction"]) != state.player_faction:
			continue
		var ships_a: Array = flt.get("ships", []) as Array
		var hull_s: float = 0.0
		var mag_s: float = 0.0
		var h_classes: Array = []
		for sh_i in ships_a:
			var sh_d: Dictionary = sh_i
			hull_s += float(sh_d.get("hull_pct", 100.0))
			mag_s += float(sh_d.get("mag_pct", 100.0))
			h_classes.append(str(sh_d.get("hull_class", sh_d.get("class", "DD"))))
		var n_sh: int = ships_a.size()
		var avg_rdy: float = hull_s / maxf(1.0, float(n_sh))
		var avg_mag: float = mag_s / maxf(1.0, float(n_sh))
		var f_pwr: float = state.fleet_power(flt)
		var fcs_chk: Dictionary = BuPersType.fleet_crew_status(flt)
		var needs_srv: bool = (avg_rdy < 92.0) or (avg_mag < 70.0) or bool(fcs_chk.get("undercrewed", false))
		var in_trans: bool = str(flt.get("transit_to", "")) != ""
		tot_hulls += n_sh
		tot_pwr += f_pwr
		if needs_srv:
			srv_alerts += 1
		all_rows.append({
			"fid": str(fid),
			"flt": flt,
			"ships": ships_a,
			"h_classes": h_classes,
			"avg_rdy": avg_rdy,
			"avg_mag": avg_mag,
			"pwr": f_pwr,
			"needs_srv": needs_srv,
			"in_trans": in_trans,
			"name": str(flt.get("name", "Fleet")),
		})
	if _fleet_mgr_summary_lbl != null:
		var srv_txt: String = " · %d NEED SERVICE" % srv_alerts if srv_alerts > 0 else " · ALL NOMINAL"
		_fleet_mgr_summary_lbl.text = "%d Fleets · %d Hulls · PWR %.0f%s" % [all_rows.size(), tot_hulls, tot_pwr, srv_txt]
		_fleet_mgr_summary_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_secondary") if srv_alerts > 0 else CicThemeType.token("good"))
	for fkey in _fleet_mgr_filter_btns.keys():
		var fb_i: Button = _fleet_mgr_filter_btns[fkey] as Button
		var is_f_sel: bool = str(fkey) == _fleet_mgr_filter
		fb_i.modulate = CicThemeType.token("good") if is_f_sel else Color(0.80, 0.86, 0.90)
	if _fleet_mgr_sort_btn != null:
		match _fleet_mgr_sort:
			"readiness":
				_fleet_mgr_sort_btn.text = "↕RDY"
			"name":
				_fleet_mgr_sort_btn.text = "↕A-Z"
			_:
				_fleet_mgr_sort_btn.text = "↕PWR"
	var filtered_rows: Array = []
	for row_raw in all_rows:
		var rd: Dictionary = row_raw as Dictionary
		if _fleet_mgr_filter == "ready" and bool(rd["in_trans"]):
			continue
		if _fleet_mgr_filter == "transit" and not bool(rd["in_trans"]):
			continue
		if _fleet_mgr_filter == "service" and not bool(rd["needs_srv"]):
			continue
		filtered_rows.append(rd)
	filtered_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if _fleet_mgr_sort == "readiness":
			return float(a["avg_rdy"]) < float(b["avg_rdy"])
		if _fleet_mgr_sort == "name":
			return str(a["name"]).naturalnocasecmp_to(str(b["name"])) < 0
		return float(a["pwr"]) > float(b["pwr"])
	)
	if filtered_rows.is_empty():
		var empty_l := Label.new()
		empty_l.text = "No task forces match this filter."
		empty_l.add_theme_font_size_override("font_size", 11)
		empty_l.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
		fleet_list_box.add_child(empty_l)
	for row_item in filtered_rows:
		var r_d: Dictionary = row_item as Dictionary
		var cap_fid: String = str(r_d["fid"])
		var flt: Dictionary = r_d["flt"] as Dictionary
		var is_sel_c: bool = (cap_fid == selected_fleet_id)
		var is_sync_c: bool = (str(flt.get("sync_op_id", "")) != "" or sync_selected_ids.has(cap_fid))
		var ships_a: Array = r_d["ships"] as Array
		var h_classes: Array = r_d["h_classes"] as Array
		var avg_rdy: float = float(r_d["avg_rdy"])
		var avg_mag: float = float(r_d["avg_mag"])
		var f_pwr: float = float(r_d["pwr"])

		var card := PanelContainer.new()
		var border_c: Color = Color(0.42, 0.88, 0.80, 0.94) if is_sel_c else (Color(0.95, 0.82, 0.38, 0.78) if is_sync_c else Color(0.24, 0.44, 0.48, 0.52))
		var card_sb := StyleBoxFlat.new()
		card_sb.bg_color = Color(0.036, 0.082, 0.106, 0.94) if is_sel_c else Color(0.022, 0.052, 0.072, 0.90)
		card_sb.border_color = border_c
		card_sb.set_border_width_all(1)
		card_sb.border_width_left = 3 if is_sel_c else 1
		card_sb.set_corner_radius_all(2)
		card_sb.content_margin_left = 7.0
		card_sb.content_margin_right = 7.0
		card_sb.content_margin_top = 5.0
		card_sb.content_margin_bottom = 5.0
		card.add_theme_stylebox_override("panel", card_sb)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fleet_list_box.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 3)
		card.add_child(cv)

		var top_r := HBoxContainer.new()
		top_r.add_theme_constant_override("separation", 4)
		cv.add_child(top_r)
		var cb := CheckBox.new()
		cb.button_pressed = sync_selected_ids.has(cap_fid)
		cb.tooltip_text = "Select 2+ fleets, then right-click a star system to synchronize their simultaneous arrival."
		cb.toggled.connect(func(on: bool) -> void:
			if on:
				if not sync_selected_ids.has(cap_fid):
					sync_selected_ids.append(cap_fid)
			else:
				sync_selected_ids.erase(cap_fid)
			_refresh_fleet_list()
			queue_redraw()
		)
		top_r.add_child(cb)

		var btn := Button.new()
		btn.flat = true
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.text = str(flt["name"]).to_upper()
		btn.add_theme_font_size_override("font_size", 11)
		btn.add_theme_color_override("font_color", Color(0.92, 0.98, 0.98) if is_sel_c else Color(0.80, 0.90, 0.92))
		CicThemeType.apply_bold(btn)
		btn.pressed.connect(func() -> void:
			if Input.is_key_pressed(KEY_SHIFT):
				if sync_selected_ids.is_empty() and selected_fleet_id != "" and selected_fleet_id != cap_fid and state.fleets.has(selected_fleet_id):
					sync_selected_ids.append(selected_fleet_id)
				if sync_selected_ids.has(cap_fid):
					sync_selected_ids.erase(cap_fid)
				else:
					sync_selected_ids.append(cap_fid)
					selected_fleet_id = cap_fid
			else:
				selected_fleet_id = cap_fid
				cam_world = Vector2((state.fleets[cap_fid] as Dictionary)["world_pos"])
			fleet_drawer_open = true
			_invalidate_hover_route_cache()
			_refresh_fleet_list()
			_refresh_inspector()
			queue_redraw()
		)
		top_r.add_child(btn)

		var st_lbl := Label.new()
		var st_txt := "READY ●"
		var st_col := Color(0.36, 0.88, 0.72)
		var loc := ""
		var hold_d := float(flt.get("sync_hold_days", 0.0))
		if str(flt["transit_to"]) != "":
			var rem := maxf(0.1, float(flt["transit_days"]) - float(flt["transit_progress"]))
			st_txt = "TRANSIT ●"
			st_col = Color(0.48, 0.86, 0.98)
			loc = "→ %s (%.1fd)" % [str((state.systems[str(flt["transit_to"])] as Dictionary)["name"]), rem]
		elif hold_d > 0.01 and str(flt.get("sync_target", "")) != "":
			st_txt = "SYNC ●"
			st_col = Color(0.96, 0.84, 0.36)
			loc = "HOLD %.1fd → %s" % [hold_d, str((state.systems[str(flt["sync_target"])] as Dictionary)["name"])]
		else:
			loc = "@ %s" % str((state.systems[str(flt["system_id"])] as Dictionary)["name"])
		if PatrolOpsType.is_investigating(flt):
			st_txt = "SWEEP ●"
			st_col = Color(0.96, 0.78, 0.34)
		elif PatrolOpsType.has_patrol(flt):
			st_txt = "PATROL ●" if PatrolOpsType.is_patrolling(flt) else "PAUSED ●"
			st_col = Color(0.40, 0.92, 0.82) if PatrolOpsType.is_patrolling(flt) else Color(0.84, 0.68, 0.36)
		st_lbl.text = st_txt
		st_lbl.add_theme_font_size_override("font_size", 10)
		st_lbl.add_theme_color_override("font_color", st_col)
		CicThemeType.apply_mono(st_lbl)
		top_r.add_child(st_lbl)

		var sub_lbl := Label.new()
		sub_lbl.text = "%d Ships · %s" % [ships_a.size(), loc]
		sub_lbl.clip_text = true
		sub_lbl.add_theme_font_size_override("font_size", 10)
		sub_lbl.add_theme_color_override("font_color", Color(0.62, 0.74, 0.78))
		CicThemeType.apply_mono(sub_lbl)
		cv.add_child(sub_lbl)

		var strip := CicWidgetsType.ShipSilhouetteStrip.new(h_classes, Color(0.66, 0.78, 0.84, 0.88), 6, 1)
		cv.add_child(strip)

		var rdy_row := HBoxContainer.new()
		rdy_row.add_theme_constant_override("separation", 6)
		cv.add_child(rdy_row)
		var r_lbl := Label.new()
		r_lbl.text = "H:%d%% M:%d%% · PWR %.0f" % [roundi(avg_rdy), roundi(avg_mag), f_pwr]
		r_lbl.add_theme_font_size_override("font_size", 10)
		r_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_secondary") if (avg_rdy < 85.0 or avg_mag < 70.0) else Color(0.66, 0.78, 0.80))
		CicThemeType.apply_mono(r_lbl)
		rdy_row.add_child(r_lbl)
		var pip_b := CicWidgetsType.SegmentedPipBar.new(avg_rdy, 8, CicThemeType.token("good") if avg_rdy >= 85.0 else CicThemeType.token("accent_secondary"), "", false, 7.0)
		rdy_row.add_child(pip_b)
		var fcs_l: Dictionary = BuPersType.fleet_crew_status(flt)
		if bool(fcs_l.get("undercrewed", false)):
			var crew_l := Label.new()
			crew_l.text = "%s %d%%" % [str(fcs_l.get("badge", "CREW")), roundi(float(fcs_l.get("min_pct", 100.0)))]
			crew_l.add_theme_font_size_override("font_size", 10)
			crew_l.add_theme_color_override("font_color", fcs_l.get("color", Color(1.0, 0.78, 0.30)) as Color)
			crew_l.tooltip_text = "%d ship(s) undercrewed (lowest %d%% ratings) — replenish in BuPers." % [int(fcs_l.get("undercrewed_count", 1)), roundi(float(fcs_l.get("min_pct", 100.0)))]
			CicThemeType.apply_bold(crew_l)
			rdy_row.add_child(crew_l)

		# Build 371: Compact Fleet Manager Quick-Action Row (Focus / Reorg / Dock)
		var act_r := HBoxContainer.new()
		act_r.add_theme_constant_override("separation", 4)
		cv.add_child(act_r)
		var adm_d: Dictionary = flt.get("admiral", {}) as Dictionary if typeof(flt.get("admiral", {})) == TYPE_DICTIONARY else {}
		var adm_lbl := Label.new()
		adm_lbl.text = ("%s %s" % [str(adm_d.get("rank", "ADM")), str(adm_d.get("name", ""))]).strip_edges() if not adm_d.is_empty() else "No Flag Officer"
		adm_lbl.clip_text = true
		adm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		adm_lbl.add_theme_font_size_override("font_size", 10)
		adm_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary") if not adm_d.is_empty() else CicThemeType.token("text_dim"))
		act_r.add_child(adm_lbl)
		var foc_b := Button.new()
		foc_b.text = "Focus"
		foc_b.add_theme_font_size_override("font_size", 10)
		foc_b.focus_mode = Control.FOCUS_NONE
		foc_b.pressed.connect(func() -> void:
			selected_fleet_id = cap_fid
			if state.fleets.has(cap_fid):
				var f_pos_sys: String = str((state.fleets[cap_fid] as Dictionary).get("system_id", ""))
				if f_pos_sys != "" and state.systems.has(f_pos_sys):
					_cam_target_world = Vector2((state.systems[f_pos_sys] as Dictionary).get("pos", Vector2.ZERO))
			_refresh_fleet_list()
			_refresh_inspector()
			queue_redraw()
		)
		act_r.add_child(foc_b)
		var org_b := Button.new()
		org_b.text = "Reorg"
		org_b.tooltip_text = "Split, merge, transfer ships, or rename this task force."
		org_b.add_theme_font_size_override("font_size", 10)
		org_b.focus_mode = Control.FOCUS_NONE
		org_b.pressed.connect(func() -> void:
			selected_fleet_id = cap_fid
			_open_fleet_org_modal(cap_fid)
		)
		act_r.add_child(org_b)
		var dck_b := Button.new()
		dck_b.text = "Dock"
		dck_b.tooltip_text = "Dock at best friendly shipyard or depot in-system for repair and rearm."
		dck_b.add_theme_font_size_override("font_size", 10)
		dck_b.focus_mode = Control.FOCUS_NONE
		dck_b.disabled = str(flt.get("transit_to", "")) != ""
		dck_b.pressed.connect(func() -> void:
			selected_fleet_id = cap_fid
			_on_quick_fleet_dock()
		)
		act_r.add_child(dck_b)
	if fleet_list_pager != null:
		fleet_list_pager.sync_pages()
	GameSettingsType.apply_scale_to_tree(fleet_list_box)


func _refresh_inspector() -> void:
	if state == null:
		return
	var sys_parts := PackedStringArray()
	if cancel_route_btn != null:
		cancel_route_btn.visible = false
	if fleet_qship_btn != null:
		fleet_qship_btn.visible = false
	if fleet_reorg_btn != null:
		fleet_reorg_btn.visible = false
	if fleet_entry_row != null:
		fleet_entry_row.visible = false
	if fleet_doctrine_row != null:
		fleet_doctrine_row.visible = false
	if fleet_convoy_btn != null:
		fleet_convoy_btn.visible = false
	if fleet_turnaround_btn != null:
		fleet_turnaround_btn.visible = false
	if fleet_tech_refit_btn != null:
		fleet_tech_refit_btn.visible = false
	if fleet_mission_box != null:
		fleet_mission_box.visible = false
	if inspector_ships_box != null:
		CicWidgetsType.clear_children(inspector_ships_box)
	if inspector_actions_box != null:
		CicWidgetsType.clear_children(inspector_actions_box)
	if system_orbit_box != null:
		CicWidgetsType.clear_children(system_orbit_box)

	if selected_fleet_id != "" and state.fleets.has(selected_fleet_id):
		var flt: Dictionary = state.fleets[selected_fleet_id]
		var is_mine := str(flt["faction"]) == state.player_faction
		var ships_arr: Array = flt.get("ships", [])
		if right_cmd_title_lbl != null:
			right_cmd_title_lbl.text = "[ %s | COMMAND CARD ]" % str(flt["name"]).to_upper()
		var flt_adm: Dictionary = flt.get("admiral", {})
		var flt_fac: String = str(flt.get("faction", state.player_faction))
		if _cmd_portrait_frame != null:
			var p_id: String = str(flt_adm.get("portrait_id", ""))
			var p_name: String = str(flt_adm.get("name", "Senior Captain"))
			var p_uid: String = str(flt_adm.get("uid", flt.get("id", "")))
			if p_id == "":
				p_id = PortraitLibraryType.assign_officer_portrait_id(flt_fac, "ADM" if not flt_adm.is_empty() else "CO", str(flt_adm.get("char_id", "")), p_uid, {}, str(flt_adm.get("gender", "")))
			var p_border: Color = Color(0.76, 0.64, 0.36, 0.96) if is_mine else StrategicStateType.faction_color(flt_fac)
			_cmd_portrait_frame.configure(p_id, flt_fac, p_name, p_border, Vector2(78.0, 92.0), bool(flt_adm.get("scarred", false)), bool(flt_adm.get("rare", false)))
		if _cmd_flagship_lbl != null:
			if not ships_arr.is_empty():
				var flag_d: Dictionary = ships_arr[0]
				var flag_cls: String = state.class_label_for(str(flag_d.get("class_id", "")))
				_cmd_flagship_lbl.text = "FLAGSHIP: %s (%s) · PWR %.0f" % [str(flag_d.get("name", "Flagship")).to_upper(), flag_cls, state.fleet_power(flt)]
			else:
				_cmd_flagship_lbl.text = "FLAGSHIP: NONE"
		if fleet_officer_lbl != null:
			var cmd_tag: String = "" if not is_mine else (" · DIRECT" if OniSystemType.has_direct_admiral(flt) else " · HQ COMMS")
			if not flt_adm.is_empty():
				fleet_officer_lbl.text = "RADM %s (%s)%s" % [str(flt_adm.get("name", "Admiral")).to_upper(), str(flt_adm.get("doctrine_label", "Flag")), cmd_tag]
				fleet_officer_lbl.add_theme_color_override("font_color", Color(0.94, 0.96, 0.92))
			elif is_mine:
				var pax_adm := BuPersType.pending_admiral_transfer_for_fleet(state, str(flt["id"]))
				if not pax_adm.is_empty():
					fleet_officer_lbl.text = "PAX EN ROUTE: RADM %s (~%.1fd)" % [str(pax_adm.get("officer_name", "Admiral")).to_upper(), float(pax_adm.get("eta_days", 0.0))]
					fleet_officer_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
				else:
					fleet_officer_lbl.text = "SENIOR CAPTAIN%s" % cmd_tag
					fleet_officer_lbl.add_theme_color_override("font_color", CicThemeType.token("text_main"))
			else:
				var f_def_name := str((StrategicStateType.FACTION_DEFS.get(str(flt["faction"]), {}) as Dictionary).get("name", "?"))
				fleet_officer_lbl.text = "HOSTILE: %s" % f_def_name.to_upper()
				fleet_officer_lbl.add_theme_color_override("font_color", CicThemeType.token("alert"))

		var hull_sum := 0.0
		var mag_sum := 0.0
		var cmd_classes: Array = []
		for sh in ships_arr:
			var sd_m: Dictionary = sh
			hull_sum += float(sd_m.get("hull_pct", 100.0))
			mag_sum += float(sd_m.get("mag_pct", 100.0))
			cmd_classes.append(str(sd_m.get("hull_class", sd_m.get("class", "DD"))))
		var cnt_sh := maxf(1.0, float(ships_arr.size()))
		var avg_hull := hull_sum / cnt_sh
		var avg_mag := mag_sum / cnt_sh
		if _cmd_readiness_bar != null:
			_cmd_readiness_bar.set_state(avg_hull, Color(0.32, 0.80, 0.72, 1.0), "HULL READINESS")
			_cmd_readiness_bar.tooltip_text = "Average Fleet Hull Integrity: %d%% across %d ship(s).\nRepairs automatically while docked at friendly shipyards or depots." % [roundi(avg_hull), ships_arr.size()]
		if _cmd_ordnance_bar != null:
			_cmd_ordnance_bar.set_state(avg_mag, Color(0.88, 0.62, 0.24, 1.0), "ORDNANCE MAGAZINES")
			_cmd_ordnance_bar.tooltip_text = "Average Missile Magazine Fill: %d%% across %d ship(s).\nReplenishes from system depots or BuLog supply convoys." % [roundi(avg_mag), ships_arr.size()]
		if _cmd_supply_pill != null and _cmd_supply_lbl != null:
			var refit_sup: Dictionary = BuShipsType.fleet_refit_eta(state, flt) if is_mine else {}
			var at_port: bool = bool(refit_sup.get("at_friendly_port", false))
			var sup_col: Color = Color(0.32, 0.90, 0.72) if avg_mag >= 75.0 else (Color(0.96, 0.72, 0.24) if avg_mag >= 40.0 else Color(0.96, 0.36, 0.32))
			var sup_txt: String = "SUPPLY: %d%%" % roundi(avg_mag)
			if at_port and avg_mag >= 98.0 and avg_hull >= 98.0:
				sup_txt = "SUPPLY: FULL · DOCKED"
			elif at_port:
				sup_txt = "SUPPLY: %d%% · DOCKED" % roundi(avg_mag)
			_cmd_supply_lbl.text = sup_txt
			_cmd_supply_lbl.add_theme_color_override("font_color", sup_col.lightened(0.18))
			var pill_sb: StyleBoxFlat = _cmd_supply_pill.get_theme_stylebox("panel") as StyleBoxFlat
			if pill_sb != null:
				pill_sb.bg_color = Color(sup_col.r * 0.22, sup_col.g * 0.22, sup_col.b * 0.22, 0.92)
				pill_sb.border_color = Color(sup_col.r, sup_col.g, sup_col.b, 0.85)
			var raw_sl: String = str(refit_sup.get("supply_label", "Observed"))
			var raw_rf: String = str(refit_sup.get("summary", ""))
			_cmd_supply_pill.tooltip_text = "Fleet Supply Status: %s\nAverage Hull: %d%%  ·  Ordnance: %d%%%s\nDock at a friendly depot/shipyard or dispatch a BuLog convoy to resupply." % [
				raw_sl, roundi(avg_hull), roundi(avg_mag), ("\n" + raw_rf) if raw_rf != "" else ""]
		if _cmd_action_intercept_btn != null:
			_cmd_action_intercept_btn.disabled = not is_mine or str(flt["transit_to"]) != ""
		if _cmd_action_patrol_btn != null:
			_cmd_action_patrol_btn.disabled = not is_mine
			_cmd_action_patrol_btn.text = "End Patrol" if PatrolOpsType.is_investigating(flt) else "Patrol"
		if _cmd_action_dock_btn != null:
			_cmd_action_dock_btn.disabled = not is_mine or str(flt["transit_to"]) != ""
		if _cmd_action_hyper_btn != null:
			_cmd_action_hyper_btn.disabled = not is_mine or str(flt["transit_to"]) != ""
		if _cmd_silhouette_strip != null:
			_cmd_silhouette_strip.set_classes(cmd_classes, Color(0.68, 0.78, 0.84, 0.92))
		if fleet_hull_lbl != null and fleet_hull_fill != null:
			fleet_hull_lbl.text = "%d%%" % roundi(avg_hull)
			fleet_hull_fill.anchor_right = clampf(avg_hull / 100.0, 0.0, 1.0)
		if fleet_ammo_lbl != null and fleet_ammo_fill != null:
			fleet_ammo_lbl.text = "%d%%" % roundi(avg_mag)
			fleet_ammo_fill.anchor_right = clampf(avg_mag / 100.0, 0.0, 1.0)

		var spd_mult := InSystemMovementType.fleet_class_speed_mult(flt)
		var spd_tag := " · Speed %.2fx" % spd_mult
		if fleet_status_lbl != null:
			if str(flt["transit_to"]) != "":
				var rem := maxf(0.1, float(flt["transit_days"]) - float(flt["transit_progress"]))
				fleet_status_lbl.text = "In Transit -> %s (%.1fd%s)%s" % [
					str((state.systems[str(flt["transit_to"])] as Dictionary)["name"]), rem,
					", WH" if bool(flt["transit_wormhole"]) else "", spd_tag]
				if cancel_route_btn != null and is_mine:
					cancel_route_btn.visible = true
			elif float(flt.get("sync_hold_days", 0.0)) > 0.01 and str(flt.get("sync_target", "")) != "":
				fleet_status_lbl.text = "Sync Hold %.1fd -> %s%s" % [
					float(flt["sync_hold_days"]), str((state.systems[str(flt["sync_target"])] as Dictionary)["name"]), spd_tag]
				if cancel_route_btn != null and is_mine:
					cancel_route_btn.visible = true
			else:
				fleet_status_lbl.text = "Orbiting %s%s · Right-click star for orders" % [str((state.systems[str(flt["system_id"])] as Dictionary)["name"]), spd_tag]
			if is_mine:
				fleet_status_lbl.text += " · ROE: %s" % state.roe_label(state.get_fleet_roe(flt))
			if bool(flt.get("shakedown_active", false)):
				fleet_status_lbl.text += " · [SHAKEDOWN CRUISE]"
			if is_mine:
				var det_sum: String = AutonomousDetachmentsType.detachment_summary(flt)
				if det_sum != "":
					fleet_status_lbl.text += "\nDetachment: %s" % det_sum
				else:
					fleet_status_lbl.text += " · Auto-Detach: %s" % ("ON" if AutonomousDetachmentsType.is_enabled(flt) else "OFF")
				var cs_lbl: String = str(OniSystemType.fleet_comms_status(state, flt).get("label", ""))
				var pend_s: String = OniSystemType.pending_order_summary(state, selected_fleet_id)
				if cs_lbl != "":
					fleet_status_lbl.text += "\nComms: %s" % cs_lbl
					if pend_s != "":
						fleet_status_lbl.text += " · ORDERS INBOUND (%s)" % pend_s
				var refit_i: Dictionary = BuShipsType.fleet_refit_eta(state, flt)
				var sup_lbl_f: String = str(refit_i.get("supply_label", ""))
				var refit_sum: String = str(refit_i.get("summary", ""))
				if sup_lbl_f != "" or refit_sum != "":
					fleet_status_lbl.text += "\nSupply: %s%s" % [sup_lbl_f, (" · " + refit_sum) if refit_sum != "" else ""]
				var doc_al: Dictionary = BuPersType.doctrine_alignment(flt)
				var so_short: String = str(doc_al.get("order_short", "Standard"))
				if bool(doc_al.get("aligned", false)):
					fleet_status_lbl.text += "\nDoctrine: %s · ★ %s (%s)" % [so_short, str(doc_al.get("synergy_label", "Aligned")), str(doc_al.get("synergy_summary", ""))]
				elif str(doc_al.get("admiral_doctrine_label", "")) != "":
					fleet_status_lbl.text += "\nDoctrine: %s · Adm: %s" % [so_short, str(doc_al.get("admiral_doctrine_label", ""))]
				else:
					fleet_status_lbl.text += "\nDoctrine: %s" % so_short
				var fcs_i: Dictionary = BuPersType.fleet_crew_status(flt)
				if bool(fcs_i.get("undercrewed", false)):
					fleet_status_lbl.text += "\n⚠ Ratings Shortage: %d/%d hulls undercrewed (lowest %d%%) — Replenish in BuPers" % [
						int(fcs_i.get("undercrewed_count", 1)), int(fcs_i.get("active_count", ships_arr.size())), roundi(float(fcs_i.get("min_pct", 100.0)))]

		if is_mine:
			if fleet_entry_row != null and fleet_entry_option != null:
				fleet_entry_row.visible = true
				var cur_ev := str(flt.get("entry_vector", "direct"))
				var ev_idx := InSystemMovementType.ENTRY_VECTOR_ORDER.find(cur_ev)
				fleet_entry_option.select(maxi(0, ev_idx))
				if fleet_silent_btn != null:
					var is_sil := bool(flt.get("silent_approach", false))
					fleet_silent_btn.set_pressed_no_signal(is_sil)
					fleet_silent_btn.text = "Silent: ON" if is_sil else "Silent"
					fleet_silent_btn.modulate = Color(0.55, 0.92, 1.0) if is_sil else Color(0.84, 0.88, 0.92)
			if fleet_doctrine_row != null and fleet_doctrine_option != null:
				fleet_doctrine_row.visible = true
				var cur_so: String = BuPersType.get_fleet_standing_order(flt)
				var so_idx: int = BuPersType.STANDING_ORDER_ORDER.find(cur_so)
				fleet_doctrine_option.select(maxi(0, so_idx))
				var so_def_t: Dictionary = BuPersType.standing_order_def(cur_so)
				fleet_doctrine_option.tooltip_text = "Standing Order: %s\n%s" % [str(so_def_t.get("label", cur_so)), str(so_def_t.get("summary", ""))]
			if fleet_mission_box != null:
				fleet_mission_box.visible = true
				var is_swp_m := PatrolOpsType.is_investigating(flt)
				var has_pat_m := PatrolOpsType.has_patrol(flt)
				var is_pat_run := PatrolOpsType.is_patrolling(flt)
				if fleet_mission_lbl != null:
					fleet_mission_lbl.text = PatrolOpsType.patrol_status_summary(state, flt)
					var m_col := Color(0.45, 1.0, 0.88) if is_swp_m else (Color(0.48, 0.94, 0.78) if is_pat_run else (Color(1.0, 0.80, 0.36) if has_pat_m else CicThemeType.token("text_muted")))
					fleet_mission_lbl.add_theme_color_override("font_color", m_col)
				if fleet_sweep_btn != null:
					fleet_sweep_btn.text = "Stop Sweep" if is_swp_m else "Sweep Here"
				if fleet_patrol_mode_btn != null:
					fleet_patrol_mode_btn.visible = has_pat_m
					if has_pat_m:
						var p_cfg: Dictionary = PatrolOpsType.ensure_patrol(state, flt)
						fleet_patrol_mode_btn.text = "Ping-Pong" if str(p_cfg.get("mode", "loop")) == "pingpong" else "Loop"
				if fleet_patrol_pause_btn != null:
					fleet_patrol_pause_btn.visible = has_pat_m
					if has_pat_m:
						fleet_patrol_pause_btn.text = "Pause" if is_pat_run else "Resume"
				if fleet_patrol_clear_btn != null:
					fleet_patrol_clear_btn.visible = has_pat_m
				if cancel_route_btn != null and is_swp_m:
					cancel_route_btn.visible = true
			if fleet_convoy_btn != null:
				fleet_convoy_btn.visible = true
			if fleet_turnaround_btn != null:
				var refit_b: Dictionary = BuShipsType.fleet_refit_eta(state, flt)
				var show_rush: bool = bool(refit_b.get("at_friendly_port", false)) and (bool(refit_b.get("needs_repair", false)) or bool(refit_b.get("needs_rearm", false)))
				fleet_turnaround_btn.visible = show_rush
				if show_rush:
					var r_on: bool = bool(refit_b.get("emergency_turnaround", false))
					fleet_turnaround_btn.text = "Cancel Emergency Turnaround (RUSH ON)" if r_on else "Emergency Turnaround (Rush Refit)"
			var flt_emp_tr: Dictionary = state.empires.get(flt_fac, {}) as Dictionary
			var flt_sys_tr: Dictionary = state.systems.get(str(flt.get("system_id", "")), {}) as Dictionary
			var at_tech_fac: bool = (str(flt.get("transit_to", "")) == "") and BuShipsType.is_tech_refit_facility(flt_sys_tr, flt_fac)
			var tech_refit_ships_cnt := 0
			var tech_refit_cr_tot := 0
			var tech_refit_sp_tot := 0
			for sh_tchk in ships_arr:
				var prev_tchk: Dictionary = BuShipsType.tech_refit_preview(state, flt_fac, sh_tchk as Dictionary, flt_sys_tr)
				if bool(prev_tchk.get("can_refit", false)):
					tech_refit_ships_cnt += 1
					tech_refit_cr_tot += int(prev_tchk.get("cost_cr", 0))
					tech_refit_sp_tot += int(prev_tchk.get("cost_spares", 0))
			if fleet_tech_refit_btn != null:
				fleet_tech_refit_btn.visible = (tech_refit_ships_cnt > 0)
				if tech_refit_ships_cnt > 0:
					fleet_tech_refit_btn.disabled = not at_tech_fac
					if at_tech_fac:
						fleet_tech_refit_btn.text = "BuRes Tech Refit (%d ship%s · %dCr/%dSpr)" % [
							tech_refit_ships_cnt, "" if tech_refit_ships_cnt == 1 else "s", tech_refit_cr_tot, tech_refit_sp_tot]
						fleet_tech_refit_btn.tooltip_text = "Queue quick BuRes tech upgrade refits for %d outdated ship(s) at this %s." % [
							tech_refit_ships_cnt, "Shipyard" if bool(flt_sys_tr.get("shipyard", false)) else "Supply Depot"]
					else:
						fleet_tech_refit_btn.text = "BuRes Tech Refit (%d ship%s · Dock at Yard/Depot)" % [
							tech_refit_ships_cnt, "" if tech_refit_ships_cnt == 1 else "s"]
						fleet_tech_refit_btn.tooltip_text = "Move this fleet to a friendly Shipyard or Supply Depot to install newly researched BuRes tech upgrades."
			if fleet_reorg_btn != null:
				fleet_reorg_btn.visible = (str(flt["transit_to"]) == "")
			if fleet_qship_btn != null and StrategicStateType.is_qship_fleet(flt):
				var is_disg := bool(flt.get("qship_disguised", false))
				fleet_qship_btn.text = "Merchant Transponder [%s]" % ("ON" if is_disg else "OFF")
				fleet_qship_btn.visible = true
			if inspector_ships_box != null:
				if _inspector_ships_hdr_lbl != null:
					_inspector_ships_hdr_lbl.text = "COMBAT ROSTER (%d) — Dossier:" % ships_arr.size()
					_inspector_ships_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
				for sh in ships_arr:
					var sd: Dictionary = sh
					var st_tags := ""
					if bool(sd.get("mothballed", false)):
						st_tags += " [MOTH]"
					elif bool(sd.get("reactivating", false)):
						st_tags += " [REACT %dd]" % maxi(1, ceili(float(sd.get("reactivate_days", 0.0))))
					if bool(sd.get("refitting", false)):
						st_tags += " [REFIT]"
					if not bool(sd.get("shakedown_done", true)):
						st_tags += " [SHAKEDOWN %d/90d]" % floori(float(sd.get("shakedown_days", 0.0)))
					var fat_i: float = clampf(float(sd.get("fatigue_pct", 0.0)), 0.0, 100.0)
					if fat_i >= 35.0:
						st_tags += " [FATIGUE %d%%]" % roundi(fat_i)
					var scs_r: Dictionary = BuPersType.ship_crew_status(sd)
					if bool(scs_r.get("undercrewed", false)):
						st_tags += " " + str(scs_r.get("tag", ""))
					var warn_col_r := (scs_r.get("color", Color(1.0, 0.78, 0.30)) as Color) if bool(scs_r.get("undercrewed", false)) else Color(0.0, 0.0, 0.0, 0.0)
					var pend_r: Dictionary = BuResType.ship_pending_tech_upgrades(sd, flt_emp_tr)
					var show_tech_badge: bool = bool(pend_r.get("needs_refit", false)) and not bool(sd.get("refitting", false)) and not bool(sd.get("mothballed", false)) and not bool(sd.get("prize", false))
					if show_tech_badge:
						st_tags += " [TECH ↑%d]" % int(pend_r.get("pending_levels", 1))
						if warn_col_r.a <= 0.05:
							warn_col_r = Color(0.38, 0.94, 1.0)
					var srow := FleetShipRowType.new(
						sd,
						flt_fac,
						state.class_label_for(str(sd["class_id"])),
						st_tags,
						StrategicStateType.faction_color(flt_fac),
						warn_col_r
					)
					if show_tech_badge:
						srow.tooltip_text += "\nBuRes Tech Refit Available: %s (Dock at friendly Shipyard or Depot)" % str(pend_r.get("summary", ""))
					var cap_uid := str(sd["uid"])
					srow.pressed.connect(func() -> void: _open_ship_dossier(cap_uid))
					inspector_ships_box.add_child(srow)
		elif inspector_ships_box != null:
			if _inspector_ships_hdr_lbl != null:
				_inspector_ships_hdr_lbl.text = "OBSERVED ORDER OF BATTLE (%d):" % ships_arr.size()
				_inspector_ships_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("text_main"))
			for sh in ships_arr:
				var sd: Dictionary = sh
				var elbl := Label.new()
				elbl.text = "• %s (%s) — %d%% hull" % [str(sd["name"]), state.class_label_for(str(sd["class_id"])), roundi(float(sd["hull_pct"]))]
				elbl.add_theme_font_size_override("font_size", 11)
				inspector_ships_box.add_child(elbl)
	elif fleet_panel_title != null:
		fleet_panel_title.text = "ACTIVE FLEETS"

	if selected_sys_id != "" and state.systems.has(selected_sys_id):
		var s: Dictionary = state.systems[selected_sys_id]
		var owner_id := str(s["owner"])
		var owner_txt := "Unclaimed Frontier"
		if owner_id == "neutral":
			owner_txt = str(s.get("polity", "Independent Polity")) + " (Neutral)"
		elif owner_id != "":
			owner_txt = str((StrategicStateType.FACTION_DEFS.get(owner_id, {}) as Dictionary).get("name", owner_id))
		if sys_panel_title != null:
			sys_panel_title.text = str(s["name"]).to_upper()
		if sys_panel_sub != null:
			var tags := PackedStringArray()
			if bool(s["shipyard"]):
				tags.append(str(s["yard_name"]))
			if bool(s["wormhole_hub"]):
				tags.append("Wormhole Hub")
			tags.append(str(s["terrain"]).capitalize())
			sys_panel_sub.text = " · ".join(tags)
		if sys_panel_owner != null:
			sys_panel_owner.text = "Control: %s" % owner_txt

		if bool(s["shipyard"]):
			sys_parts.append("[color=#7aff9a][b]SHIPYARD:[/b] %s (Drydock & Rearm)[/color]" % str(s["yard_name"]))
		if bool(s["wormhole_hub"]):
			sys_parts.append("[color=#ffe066][b]WORMHOLE JUNCTION HUB[/b] (+Transit Commerce)[/color]")
		if state.is_wormhole_locked(selected_sys_id):
			sys_parts.append("[color=#ff5a52][b]WORMHOLE LOCKOUT ACTIVE[/b] (%.0fd remaining)[/color]" % ceilf(float(s.get("wormhole_lockout_days", 0.0))))
		if bool(s.get("pirate_base_alive", false)) and bool(s.get("den_discovered", false)):
			sys_parts.append("[color=#ff66dd][b]PIRATE BASE DETECTED![/b] (Armed Schronienie Station)[/color]")
		if state.claim_projects.has(selected_sys_id):
			var cp: Dictionary = state.claim_projects[selected_sys_id]
			var cp_pct := roundi(100.0 * float(cp["days_done"]) / maxf(1.0, float(cp["days_total"])))
			var rem_d := ceili(maxf(0.0, float(cp["days_total"]) - float(cp["days_done"])))
			var pause_tag := " [PAUSED — GUARD NEEDED!]" if bool(cp.get("paused", false)) else ""
			sys_parts.append("[color=#66ffe0][b]CLAIM STATION:[/b] %d%% (%dd left)%s[/color]" % [cp_pct, rem_d, pause_tag])
		var m_dep: Dictionary = MonopoleSystemType.get_deposit(state, selected_sys_id)
		if not m_dep.is_empty():
			var my_m_cnt: int = MonopoleSystemType.collected_count(state, state.player_faction)
			var my_m_tier: int = MonopoleSystemType.tier_for_count(my_m_cnt)
			if bool(m_dep.get("depleted", false)):
				var cl_fac: String = str(m_dep.get("claimed_by_faction", ""))
				var cl_sh: String = str((StrategicStateType.FACTION_DEFS.get(cl_fac, {}) as Dictionary).get("short", cl_fac.capitalize()))
				sys_parts.append("[color=#8ea0b5][b]GRAVITIC MONOPOLE:[/b] Exhausted (Claimed by %s · Your Stock: %d / Tier %d)[/color]" % [cl_sh, my_m_cnt, my_m_tier])
			else:
				var c_fid: String = str(m_dep.get("claiming_fleet_id", ""))
				var m_prog: float = float(m_dep.get("progress_days", 0.0))
				var m_req: float = float(m_dep.get("required_days", MonopoleSystemType.HARVEST_DAYS))
				if c_fid != "":
					var cf_fac: String = str(m_dep.get("claiming_faction", ""))
					var cf_sh: String = str((StrategicStateType.FACTION_DEFS.get(cf_fac, {}) as Dictionary).get("short", cf_fac.capitalize()))
					sys_parts.append("[color=#66f2ff][b]GRAVITIC MONOPOLE:[/b] Harvesting %d/%dd (%s) · Departure resets! (Stock: %d / Tier %d)[/color]" % [int(floor(m_prog)), int(round(m_req)), cf_sh, my_m_cnt, my_m_tier])
				else:
					sys_parts.append("[color=#ffe166][b]GRAVITIC MONOPOLE:[/b] Unclaimed Frontier Seam (Station fleet %dd continuously · Stock: %d / Tier %d)[/color]" % [int(round(m_req)), my_m_cnt, my_m_tier])
		if GunboatDiplomacyType.is_gunboat_zone(state, selected_sys_id):
			sys_parts.append("[color=#ffb357][b]GUNBOAT DIPLOMACY ZONE:[/b] Peacetime Drive-Off skirmishes permitted[/color]")
		var r_msl := int(s.get("raid_msl_months", 0))
		var r_spr := int(s.get("raid_spr_months", 0))
		if r_msl > 0 or r_spr > 0:
			var r_bits := PackedStringArray()
			if r_msl > 0:
				var md := maxf(1.0, float(s.get("raid_msl_days", float(r_msl) * 30.0)))
				var mp := clampi(roundi(100.0 * (1.0 - md / 120.0)), 0, 99)
				r_bits.append("Msl -50%% (%dd · %d%%)" % [ceili(md), mp])
			if r_spr > 0:
				var sd := maxf(1.0, float(s.get("raid_spr_days", float(r_spr) * 30.0)))
				var sp := clampi(roundi(100.0 * (1.0 - sd / 120.0)), 0, 99)
				r_bits.append("Spr/Yard (%dd · %d%%)" % [ceili(sd), sp])
			sys_parts.append("[color=#ff8a6b][b]DEPOT RAID DAMAGE (Auto-Repairing):[/b] %s[/color]" % " · ".join(r_bits))
		var blk_by := str(s.get("blockaded_by", ""))
		if blk_by != "":
			var b_sh := str((StrategicStateType.FACTION_DEFS.get(blk_by, {}) as Dictionary).get("short", blk_by))
			sys_parts.append("[color=#ff5c4a][b]ORBITAL BLOCKADE (%s):[/b] -75%% output · -50%% yard speed![/color]" % b_sh)
		var sg: Dictionary = s.get("siege", {})
		if not sg.is_empty():
			var sg_atk := str(sg.get("attacker", ""))
			var sg_sh := str((StrategicStateType.FACTION_DEFS.get(sg_atk, {}) as Dictionary).get("short", sg_atk))
			var sg_done := float(sg.get("days_done", 0.0))
			var sg_tot := maxf(1.0, float(sg.get("days_total", 45.0)))
			var sg_spd := maxf(0.5, float(sg.get("speed_mult", 1.0)))
			var sg_pct := roundi(100.0 * sg_done / sg_tot)
			var sg_rem := ceili(maxf(0.0, sg_tot - sg_done) / sg_spd)
			var sg_note := " [PAUSED — DECAYING]" if bool(sg.get("paused", false)) else (" (~%dd left · %.2fx)" % [sg_rem, sg_spd])
			sys_parts.append("[color=#ff9642][b]ORBITAL SIEGE (%s):[/b] %d%%%s[/color]" % [sg_sh, sg_pct, sg_note])
		var occ_mo := int(s.get("occupied_months", 0))
		if occ_mo > 0:
			sys_parts.append("[color=#ffd27a][b]OCCUPATION STABILIZING:[/b] %d mo left (50%% output · 65%% yard)[/color]" % occ_mo)
		if owner_id == "neutral" and MinorPolitiesType.is_minor_polity(selected_sys_id):
			var mp_d := MinorPolitiesType.get_polity(state, selected_sys_id)
			var mp_def: Dictionary = MinorPolitiesType.POLITY_DEFS[selected_sys_id]
			var my_inf := MinorPolitiesType.get_influence(state, state.player_faction, selected_sys_id)
			var pat_id := str(mp_d.get("patron_faction", ""))
			var pat_txt := str((StrategicStateType.FACTION_DEFS.get(pat_id, {}) as Dictionary).get("short", pat_id)) if pat_id != "" else "None"
			var is_sub_h := MinorPolitiesType.is_subjugation_hostile(state, state.player_faction, selected_sys_id)
			sys_parts.append("[color=#66eeff][b]MINOR POLITY:[/b] Inf %d/100 · Patron: %s%s[/color]" % [roundi(my_inf), pat_txt, " [AT WAR]" if is_sub_h else ""])
			sys_parts.append("[color=#a6f5cc][b]Ally Boon:[/b] %s[/color]" % str(mp_def["ally_summary"]))
			var mp_q: Dictionary = mp_d.get("active_quest", {})
			if not mp_q.is_empty():
				sys_parts.append("[color=#ffe066][b]Quest (+%d Inf):[/b] %s — %s[/color]" % [int(mp_q.get("reward_inf", 35)), str(mp_q.get("title", "")), str(mp_q.get("desc", ""))])
		var snet_tier := clampi(int(s.get("sensor_net_tier", 0)), 0, SensorNetSystemType.MAX_TIER)
		var snet_def := SensorNetSystemType.tier_def(snet_tier)
		var snet_alive := SensorNetSystemType.effective_sat_count(s)
		var snet_max := int(snet_def["sat_count"])
		var snet_upk := int(snet_def["monthly_upkeep"])
		var gp_tag: String = " [GRAVITIC PULSE · Instant FTL Cmd]" if bool(s.get("sensor_gravitic_pulse", false)) else ""
		var tend_d: Dictionary = s.get("sensor_tender", {}) as Dictionary
		if not tend_d.is_empty() and str(tend_d.get("kind", "")) == "gravitic":
			gp_tag = " · Converting to Gravitic Pulse (%.0fd)" % ceilf(float(tend_d.get("days_left", 0.0)))
		sys_parts.append("[color=#5ce6dc][b]Sensor Net:[/b] %s (%d/%d sats · %d Cr/mo)%s[/color]" % [str(snet_def["label"]), snet_alive, snet_max, snet_upk, gp_tag])
		var hack_by_i: String = str(s.get("sensor_hacked_by", ""))
		var hack_rem_i: float = float(s.get("sensor_hack_days_left", 0.0))
		if hack_by_i == state.player_faction and hack_rem_i > 0.01:
			var h_m_i: String = str(s.get("sensor_hack_mode", "ghost"))
			var hm_lbl: String = "LV 3 SIGNAL TAMPERING + TAP" if h_m_i == "tamper" else ("LV 2 GHOST + TRAFFIC TAP" if h_m_i == "tap" else "LV 1 GHOST TRANSIT (Sats Only)")
			sys_parts.append("[color=#66f2ff][b]SATELLITES HACKED (%s):[/b] %.0fd left (avoid planets/stations)[/color]" % [hm_lbl, ceilf(hack_rem_i)])
		elif str(s.get("owner", "")) == state.player_faction and hack_by_i != "" and bool(s.get("sensor_hack_detected", false)):
			sys_parts.append("[color=#ff5a5a][b]SENSOR NET BREACH DETECTED![/b] Intrusion active (%.0fd) — Purge Hack to restore[/color]" % ceilf(hack_rem_i))
		var fort_tier_i: int = state.get_system_fort_tier(s)
		var mine_posture_i: String = state.get_system_mine_posture(s)
		var mp_lbl_i: String = str((StrategicStateType.MINE_POSTURES.get(mine_posture_i, {}) as Dictionary).get("label", mine_posture_i.capitalize()))
		var fort_lbl_i: String = "T%d Fort" % fort_tier_i if fort_tier_i >= 1 else "No Fort"
		sys_parts.append("[color=#88e2ff][b]Orbital Defenses:[/b] %s · Mine Posture: %s[/color]" % [fort_lbl_i, mp_lbl_i])
		var pers_mfs_i: Array = s.get("minefields", []) as Array
		if not pers_mfs_i.is_empty():
			sys_parts.append("[color=#ffb866][b]Persistent Minefields:[/b] %d active field%s in system[/color]" % [pers_mfs_i.size(), "" if pers_mfs_i.size() == 1 else "s"])
		var fouled_rem := float(s.get("sensor_fouled_days", 0.0))
		if fouled_rem > 0.01:
			sys_parts.append("[color=#ff7ee6][b]ONI SENSOR FOULING:[/b] Active (%.0fd remaining — early-warning net blinded)[/color]" % ceilf(fouled_rem))
		sys_parts.append("[b]Output/mo:[/b] %d Econ · %d Missiles · %d Spares" % [int(s["econ"]), int(s["msl_prod"]), int(s["spares_prod"])])
		var tb := TradeLanesType.system_trade_bonus(state, selected_sys_id, str(s.get("owner", "")))
		if int(tb["active_count"]) > 0:
			var tl_tags := PackedStringArray()
			for tl_i in (tb["lanes"] as Array):
				var tld: Dictionary = tl_i
				tl_tags.append("%s [%s]" % [str(tld["other_name"]), str(tld["stage_short"])])
			sys_parts.append("[color=#5effa8][b]Trade Lanes:[/b] %s (+%d Cr · +%d Spares/mo)[/color]" % [
				", ".join(tl_tags), roundi(float(tb["econ_cr"])), int(tb["spares"])])

		# Column 2: Orbiting Fleets
		if system_orbit_box != null:
			var sys_vis: Dictionary = FogOfWarType.system_visibility(state, state.player_faction, selected_sys_id)
			var raw_orbit: Array = state.fleets_in_system(selected_sys_id)
			var orbit: Array = []
			for oflt_v in raw_orbit:
				var ofd_v: Dictionary = oflt_v
				if FogOfWarType.is_fleet_visible_galaxy(state, state.player_faction, ofd_v):
					orbit.append(ofd_v)
			if orbit.is_empty():
				var none_l := Label.new()
				if not bool(sys_vis.get("visible", false)):
					none_l.text = "No sensor coverage — orbital contacts unknown."
					none_l.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
				else:
					none_l.text = "No task forces currently in orbit."
					none_l.add_theme_color_override("font_color", CicThemeType.token("text_dim"))
				none_l.add_theme_font_size_override("font_size", 11)
				system_orbit_box.add_child(none_l)
			else:
				for oflt in orbit:
					var ofd: Dictionary = oflt
					var fshort := str((StrategicStateType.FACTION_DEFS.get(str(ofd["faction"]), {}) as Dictionary).get("short", "?"))
					var obtn := Button.new()
					obtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
					obtn.text = "[%s] %s (%d ships)" % [fshort, str(ofd["name"]), (ofd["ships"] as Array).size()]
					obtn.add_theme_color_override("font_color", StrategicStateType.faction_color(str(ofd["faction"])))
					var cap_ofid := str(ofd["id"])
					obtn.pressed.connect(func() -> void:
						selected_fleet_id = cap_ofid
						fleet_drawer_open = true
						_refresh_fleet_list()
						_refresh_inspector()
						queue_redraw()
					)
					system_orbit_box.add_child(obtn)
			# Build 265 tweak: Show ONI Last-Known Fleet Sightings (LKS) cleanly inside System Details
			var oni_sys: Dictionary = OniSystemType.ensure_oni(state)
			var lks_all: Dictionary = oni_sys.get("fleet_sightings", {}) as Dictionary
			var lks_max_d: float = OniSystemType.sighting_max_age_days(state)
			for lfid_k in lks_all.keys():
				var lfid_s: String = str(lfid_k)
				if not state.fleets.has(lfid_s):
					continue
				var lflt_d: Dictionary = state.fleets[lfid_s]
				if FogOfWarType.is_fleet_visible_galaxy(state, state.player_faction, lflt_d):
					continue
				var lrec_d: Dictionary = lks_all[lfid_s] as Dictionary
				if str(lrec_d.get("sys_id", "")) != selected_sys_id:
					continue
				var age_d: float = maxf(0.0, float(state.day_float) - float(lrec_d.get("last_seen_day", 0.0)))
				if age_d > lks_max_d:
					continue
				var lfac_s: String = str(lrec_d.get("faction", ""))
				var lf_short: String = str((StrategicStateType.FACTION_DEFS.get(lfac_s, {}) as Dictionary).get("short", "?"))
				var lks_l := Label.new()
				lks_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				lks_l.text = "ONI LKS: [%s] %s · %d ships (~%d pwr) · %dd ago" % [lf_short, str(lrec_d.get("name", "Hostile")), int(lrec_d.get("ship_count", 0)), int(lrec_d.get("est_power", 0)), maxi(1, roundi(age_d))]
				lks_l.add_theme_font_size_override("font_size", 11)
				lks_l.add_theme_color_override("font_color", StrategicStateType.faction_color(lfac_s).lightened(0.25))
				lks_l.tooltip_text = "Last-Known Fleet Sighting logged by ONI Recon Network (contact has since slipped back into Fog of War)."
				system_orbit_box.add_child(lks_l)

		# Column 3: Compact Zero-Scroll Admiralty Orders & Contextual Actions
		if inspector_actions_box != null:
			var act_hdr := Label.new()
			act_hdr.text = "ADMIRALTY ORDERS:"
			act_hdr.add_theme_font_size_override("font_size", 11)
			act_hdr.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
			inspector_actions_box.add_child(act_hdr)
			var cap_sid_btn := selected_sys_id
			var row1 := HBoxContainer.new()
			row1.add_theme_constant_override("separation", 4)
			inspector_actions_box.add_child(row1)
			var sv_btn := Button.new()
			sv_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sv_btn.clip_text = true
			if system_view_active and system_view_sys_id == selected_sys_id:
				sv_btn.text = "← Galaxy Map [M]"
				sv_btn.tooltip_text = "Return to the Strategic Galaxy Map [M]."
				sv_btn.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
				sv_btn.pressed.connect(func() -> void: _start_dive_out(false))
			else:
				sv_btn.text = "System View"
				sv_btn.tooltip_text = "Enter tactical Star System View for orbital inspection."
				sv_btn.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
				sv_btn.pressed.connect(func() -> void: _start_dive_in(cap_sid_btn, false))
			row1.add_child(sv_btn)
			var can_convoy_here := (owner_id == state.player_faction) or (not state.is_hostile(state.player_faction, owner_id))
			if not can_convoy_here:
				for oflt_c in state.fleets_in_system(selected_sys_id):
					if str((oflt_c as Dictionary).get("faction", "")) == state.player_faction:
						can_convoy_here = true
						break
			if can_convoy_here:
				var tr_btn := Button.new()
				tr_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				tr_btn.clip_text = true
				tr_btn.text = "BuLog Convoys"
				tr_btn.tooltip_text = "Dispatch BuLog supply or freighter transports to this system."
				tr_btn.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
				tr_btn.pressed.connect(func() -> void: _open_convoy_modal("", cap_sid_btn))
				row1.add_child(tr_btn)
			if owner_id == state.player_faction:
				var dmg_sats := int(s.get("sensor_sats_damaged", 0))
				var upg_info := SensorNetSystemType.next_upgrade_cost(s)
				var has_yard := bool(s.get("shipyard", false))
				var own_btns: Array = []
				if dmg_sats > 0:
					var rep_s_btn := Button.new()
					rep_s_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					rep_s_btn.clip_text = true
					rep_s_btn.text = "Fix %d Sat%s (%dCr/%dSp)" % [dmg_sats, "" if dmg_sats == 1 else "s", dmg_sats * SensorNetSystemType.REPAIR_COST_CR_PER_SAT, dmg_sats * SensorNetSystemType.REPAIR_COST_SPARES_PER_SAT]
					rep_s_btn.tooltip_text = "Replace %d damaged sensor satellite%s (%d Cr, %d Spares)." % [dmg_sats, "" if dmg_sats == 1 else "s", dmg_sats * SensorNetSystemType.REPAIR_COST_CR_PER_SAT, dmg_sats * SensorNetSystemType.REPAIR_COST_SPARES_PER_SAT]
					rep_s_btn.add_theme_color_override("font_color", Color(0.42, 0.96, 0.90))
					rep_s_btn.pressed.connect(func() -> void:
						var r_res := SensorNetSystemType.repair_sensor_net(state, state.player_faction, cap_sid_btn)
						_show_toast(str(r_res.get("msg", "")))
						_refresh_all(true)
					)
					own_btns.append(rep_s_btn)
				if not upg_info.is_empty():
					var upg_btn := Button.new()
					upg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					upg_btn.clip_text = true
					upg_btn.text = "Sensor T%d (%dCr/%dSp)" % [int(upg_info["next_tier"]), int(upg_info["cr"]), int(upg_info["spares"])]
					upg_btn.tooltip_text = "Upgrade Sensor Net to Tier %d: deploy %d active-ping satellites (%d Cr/mo upkeep)." % [int(upg_info["next_tier"]), int(upg_info["sat_count"]), int(upg_info["monthly_upkeep"])]
					upg_btn.add_theme_color_override("font_color", Color(0.42, 0.96, 0.90))
					upg_btn.pressed.connect(func() -> void:
						var u_res := SensorNetSystemType.upgrade_sensor_net(state, state.player_faction, cap_sid_btn)
						_show_toast(str(u_res.get("msg", "")))
						_refresh_all(true)
					)
					own_btns.append(upg_btn)
				if snet_tier >= 1 and not bool(s.get("sensor_gravitic_pulse", false)) and OniSystemType.has_gravitic_pulse(state, state.player_faction):
					var gp_btn := Button.new()
					gp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					gp_btn.clip_text = true
					gp_btn.text = "Gravitic Net (%dCr/%dSp)" % [SensorNetSystemType.GRAVITIC_CONVERT_CR, SensorNetSystemType.GRAVITIC_CONVERT_SPARES]
					gp_btn.tooltip_text = "Convert this star system's sensor net to Gravitic Pulse tech (2x hack detection, +2 anti-hack resistance, zero-lag battle satellites)."
					gp_btn.add_theme_color_override("font_color", Color(0.45, 0.98, 0.84))
					gp_btn.pressed.connect(func() -> void:
						var g_res: Dictionary = SensorNetSystemType.convert_to_gravitic_pulse(state, state.player_faction, cap_sid_btn)
						_show_toast(str(g_res.get("msg", "")))
						_refresh_all(true)
					)
					own_btns.append(gp_btn)
				if str(s.get("sensor_hacked_by", "")) != "" and bool(s.get("sensor_hack_detected", false)):
					var pg_btn := Button.new()
					pg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					pg_btn.clip_text = true
					pg_btn.text = "Purge Hack (%dCr)" % SensorNetSystemType.HACK_PURGE_CR
					pg_btn.tooltip_text = "Scrub compromised encryption keys and undo the enemy hack on this system's sensor net."
					pg_btn.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
					pg_btn.pressed.connect(func() -> void:
						var pg_res: Dictionary = SensorNetSystemType.purge_sensor_hack(state, state.player_faction, cap_sid_btn)
						_show_toast(str(pg_res.get("msg", "")))
						_refresh_all(true)
					)
					own_btns.append(pg_btn)
				var fort_upg_i: Dictionary = state.fort_upgrade_info(s)
				if not fort_upg_i.is_empty():
					var ft_btn := Button.new()
					ft_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					ft_btn.clip_text = true
					ft_btn.text = "Fort T%d (%dCr/%dSp)" % [int(fort_upg_i["next_tier"]), int(fort_upg_i["cr"]), int(fort_upg_i["spares"])]
					ft_btn.tooltip_text = "Upgrade Orbital Defense Fort to Tier %d (%.0f Cr/yr upkeep). Boosts PD intercept volume/range and MQL fire-control umbrella." % [int(fort_upg_i["next_tier"]), float(fort_upg_i["upkeep_cr"])]
					ft_btn.add_theme_color_override("font_color", Color(0.54, 0.92, 1.0))
					ft_btn.pressed.connect(func() -> void:
						var f_res: Dictionary = state.upgrade_system_fort(state.player_faction, cap_sid_btn)
						_show_toast(str(f_res.get("msg", "")))
						_refresh_all(true)
					)
					own_btns.append(ft_btn)
				var cur_mp_b: String = state.get_system_mine_posture(s)
				var mp_idx_b: int = StrategicStateType.MINE_POSTURE_ORDER.find(cur_mp_b)
				var next_mp_b: String = str(StrategicStateType.MINE_POSTURE_ORDER[(mp_idx_b + 1) % StrategicStateType.MINE_POSTURE_ORDER.size()])
				var cur_mp_lbl_b: String = str((StrategicStateType.MINE_POSTURES[cur_mp_b] as Dictionary)["label"])
				var next_mp_lbl_b: String = str((StrategicStateType.MINE_POSTURES[next_mp_b] as Dictionary)["label"])
				var mp_btn := Button.new()
				mp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				mp_btn.clip_text = true
				mp_btn.text = "Mines: %s -> %s" % [cur_mp_lbl_b, next_mp_lbl_b]
				mp_btn.tooltip_text = "Cycle persistent system minefield posture (None / Guarded 25Cr/yr / Mined 55Cr/yr). Auto-seeds & replenishes friendly minefields for SITS battles."
				mp_btn.add_theme_color_override("font_color", Color(1.0, 0.78, 0.42))
				mp_btn.pressed.connect(func() -> void:
					var m_res: Dictionary = state.set_system_mine_posture(state.player_faction, cap_sid_btn, next_mp_b)
					_show_toast(str(m_res.get("msg", "")))
					_refresh_all(true)
				)
				own_btns.append(mp_btn)
				if has_yard:
					var yd_btn := Button.new()
					yd_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					yd_btn.clip_text = true
					yd_btn.text = "BuShips Shipyard"
					yd_btn.tooltip_text = "Open BuShips Construction & Refit Shipyard."
					yd_btn.add_theme_color_override("font_color", CicThemeType.token("good"))
					yd_btn.pressed.connect(func() -> void: _open_bureau("buships"))
					own_btns.append(yd_btn)
				if not own_btns.is_empty():
					var row_i: int = 0
					while row_i < own_btns.size():
						var row_hb := HBoxContainer.new()
						row_hb.add_theme_constant_override("separation", 4)
						inspector_actions_box.add_child(row_hb)
						row_hb.add_child(own_btns[row_i] as Button)
						if row_i + 1 < own_btns.size():
							row_hb.add_child(own_btns[row_i + 1] as Button)
						row_i += 2
		_populate_system_actions(selected_sys_id, s)

	if selected_sys_id != "" and state.systems.has(selected_sys_id):
		var sys_mods: Array = GalacticEventsType.get_system_modifiers(state, selected_sys_id)
		if not sys_mods.is_empty():
			var mod_strs: PackedStringArray = PackedStringArray()
			for m_item in sys_mods:
				if typeof(m_item) != TYPE_DICTIONARY:
					continue
				var md: Dictionary = m_item
				var ms: String = GalacticEventsType.format_modifier_summary(md)
				mod_strs.append("[color=#7ee0ff]%s[/color]%s" % [str(md.get("name", "Modifier")), (" (%s)" % ms) if ms != "" else ""])
			if not mod_strs.is_empty():
				sys_parts.append("[color=#9eb6cc]System Modifiers:[/color] " + " · ".join(mod_strs))
	if system_infra_body != null:
		system_infra_body.text = "\n".join(sys_parts)
	if inspector_ships_pager != null:
		if selected_fleet_id != _last_inspected_fleet_id:
			_last_inspected_fleet_id = selected_fleet_id
			inspector_ships_pager.page_idx = 0
		inspector_ships_pager.sync_pages()
	if system_orbit_pager != null:
		if selected_sys_id != _last_inspected_sys_id:
			_last_inspected_sys_id = selected_sys_id
			system_orbit_pager.page_idx = 0
		system_orbit_pager.sync_pages()
	if inspector_ships_box != null:
		GameSettingsType.apply_scale_to_tree(inspector_ships_box)
	if system_orbit_box != null:
		GameSettingsType.apply_scale_to_tree(system_orbit_box)
	if inspector_actions_box != null:
		GameSettingsType.apply_scale_to_tree(inspector_actions_box)
	_sync_panel_visibility()


func _populate_system_actions(sys_id: String, s: Dictionary) -> void:
	if inspector_actions_box == null or state == null:
		return
	var pf := state.player_faction
	var owner_id := str(s.get("owner", ""))
	var cap_sid := sys_id
	var fp_act := FlashpointOpsType.active_flashpoint(state)
	if not fp_act.is_empty() and str(fp_act.get("system_id", "")) == sys_id:
		var fp_btn := Button.new()
		fp_btn.text = "⚡ Flashpoint: %s (%dd)" % [str(fp_act.get("short_title", "Mission")), ceili(float(fp_act.get("days_left", 0.0)))]
		fp_btn.modulate = Color(0.55, 0.96, 1.0)
		fp_btn.tooltip_text = "Open Detached Flashpoint Briefing for %s %s (Command Tactical, Auto-Resolve, or Stand Down)." % [str(fp_act.get("officer_rank", "CO")), str(fp_act.get("officer_name", "Officer"))]
		fp_btn.pressed.connect(_show_flashpoint_modal)
		inspector_actions_box.add_child(fp_btn)
	if bool(s.get("pirate_base_alive", false)) and bool(s.get("den_discovered", false)):
		var chk_p := FrontierOpsType.can_assault_pirate_base(state, pf, sys_id)
		var abtn := Button.new()
		abtn.text = "Assault Pirate Base (Schronienie)"
		abtn.modulate = Color(1.0, 0.48, 0.92)
		abtn.disabled = not bool(chk_p["ok"])
		abtn.tooltip_text = str(chk_p["msg"]) + "\nDestroying the armed Pirate Base awards +%d Cr, +%d Spares, +%d Missiles & +%.0f%% Gov Approval." % [
			FrontierOpsType.PIRATE_BASE_LOOT_CR, FrontierOpsType.PIRATE_BASE_LOOT_SPARES, FrontierOpsType.PIRATE_BASE_LOOT_MISSILES, FrontierOpsType.PIRATE_BASE_APPROVAL_BONUS]
		abtn.pressed.connect(func() -> void:
			var res := FrontierOpsType.start_pirate_base_assault(state, state.player_faction, cap_sid)
			if bool(res.get("ok", false)) and res.has("encounter"):
				_show_encounter_modal(res["encounter"] as Dictionary)
			else:
				_show_toast(str(res.get("msg", "")))
			_refresh_all()
			queue_redraw()
		)
		inspector_actions_box.add_child(abtn)
	if owner_id == "" and not bool(s.get("pirate_base_alive", false)) and not state.claim_projects.has(sys_id):
		var chk_c := FrontierOpsType.can_start_claim_station(state, pf, sys_id)
		var cbtn := Button.new()
		cbtn.text = "Build Claim Station (%dCr · %dSpr · %dd)" % [FrontierOpsType.CLAIM_COST_CR, FrontierOpsType.CLAIM_COST_SPARES, int(FrontierOpsType.CLAIM_BUILD_DAYS)]
		cbtn.modulate = Color(0.45, 1.0, 0.82)
		cbtn.disabled = not bool(chk_c["ok"])
		cbtn.tooltip_text = str(chk_c["msg"]) + "\nRequires a friendly fleet on guard in orbit while building. Flips the frontier star to your empire!"
		cbtn.pressed.connect(func() -> void:
			var res := FrontierOpsType.start_claim_station(state, state.player_faction, cap_sid)
			_show_toast(str(res.get("msg", "")))
			_refresh_all()
			queue_redraw()
		)
		inspector_actions_box.add_child(cbtn)
	if GunboatDiplomacyType.is_gunboat_zone(state, sys_id):
		var st_facs: Dictionary = GunboatDiplomacyType.stationed_factions_in_system(state, sys_id)
		if st_facs.has(pf):
			for other_f_v in st_facs.keys():
				var other_f: String = str(other_f_v)
				if other_f == pf:
					continue
				var sk_chk: Dictionary = GunboatDiplomacyType.can_initiate_skirmish(state, pf, other_f, sys_id)
				if bool(sk_chk.get("ok", false)):
					var other_sh: String = str((StrategicStateType.FACTION_DEFS.get(other_f, {}) as Dictionary).get("short", other_f.capitalize()))
					var sk_btn := Button.new()
					sk_btn.text = "Gunboat Skirmish vs %s (Drive-Off ROE)" % other_sh
					sk_btn.modulate = Color(1.0, 0.78, 0.30)
					sk_btn.tooltip_text = "Initiate a peacetime Drive-Off skirmish to scare off %s without declaring war. Raises bilateral war inclination; any ship kills escalate further!" % other_sh
					var cap_other: String = other_f
					sk_btn.pressed.connect(func() -> void:
						var res := GunboatDiplomacyType.start_skirmish(state, state.player_faction, cap_other, cap_sid, "player_gunboat")
						_show_toast(str(res.get("msg", "")))
						if bool(res.get("ok", false)) and res.has("encounter"):
							_show_encounter_modal(res["encounter"] as Dictionary)
						_refresh_all(true)
						queue_redraw()
					)
					inspector_actions_box.add_child(sk_btn)
	if owner_id == "neutral" and MinorPolitiesType.is_minor_polity(sys_id):
		var mp_act := MinorPolitiesType.get_polity(state, sys_id)
		var is_sub_hostile := MinorPolitiesType.is_subjugation_hostile(state, pf, sys_id)
		if not is_sub_hostile and str(mp_act.get("status", "independent")) == "independent":
			var mp_row := HBoxContainer.new()
			mp_row.add_theme_constant_override("separation", 4)
			inspector_actions_box.add_child(mp_row)
			var env_cd := MinorPolitiesType.envoy_cooldown_left(state, pf, sys_id)
			var eb := Button.new()
			eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			eb.text = "Envoy (%dd)" % ceili(env_cd) if env_cd > 0.5 else "Court Envoy (80Cr)"
			eb.disabled = env_cd > 0.5
			eb.tooltip_text = "Send Diplomatic Envoy (+14 Influence after 12d transit)."
			eb.pressed.connect(func() -> void:
				var res := MinorPolitiesType.send_envoy(state, state.player_faction, cap_sid)
				_show_toast(str(res.get("msg", "")))
				_refresh_all(true)
				queue_redraw()
			)
			mp_row.add_child(eb)
			var ob := Button.new()
			ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ob.text = "Polities Desk"
			ob.modulate = Color(1.0, 0.90, 0.45)
			ob.tooltip_text = "Open Diplomacy -> Minor Polities to send Aid, fulfill Quests, or Subjugate."
			ob.pressed.connect(func() -> void:
				_open_bureau("diplomacy")
				if bureau_drawer != null and bureau_drawer.panels.has("diplomacy"):
					var dp = bureau_drawer.panels["diplomacy"]
					if dp != null and dp.has_method("open_polities_view"):
						dp.open_polities_view(state)
			)
			mp_row.add_child(ob)
			var qi := _minor_polity_delivery_quest_info(sys_id)
			if not qi.is_empty():
				var active_del := LogisticsConvoysType.active_polity_delivery_convoy(state, state.player_faction, sys_id)
				var qb := Button.new()
				qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				qb.clip_text = true
				if not active_del.is_empty():
					var eta_del := LogisticsConvoysType.remaining_convoy_eta_days(state, active_del)
					var st_del := "Consolidating" if str(active_del.get("status", "")) == "consolidating" else "En Route"
					qb.text = "★ %s: %s (~%dd)" % [st_del, str(qi.get("title", "Quest")), roundi(eta_del)]
					qb.disabled = true
					qb.modulate = Color(0.55, 0.90, 1.0)
					qb.tooltip_text = "%s is %s to %s (ETA ~%.0fd). Protect it from pirates and hostile fleets en route!" % [
						str(active_del.get("name", "Transport")), st_del.to_lower(), str(s["name"]), eta_del]
				else:
					qb.text = "★ Dispatch: %s (+%d Inf)" % [str(qi.get("title", "Quest")), int(qi.get("reward_inf", 35))]
					qb.modulate = Color(0.45, 1.0, 0.72) if bool(qi.get("can_afford", false)) else Color(0.95, 0.78, 0.42)
					qb.tooltip_text = "%s\nCost: %d %s (Stock: %d) · Dispatches an interceptable transport from your nearest stocked depot (consolidating across depots if needed)." % [
						str(qi.get("desc", "")), int(qi.get("need", 0)), str(qi.get("res_name", "")), int(qi.get("have", 0))]
					qb.pressed.connect(func() -> void:
						var res := MinorPolitiesType.fulfill_delivery_quest(state, state.player_faction, cap_sid)
						_show_toast(str(res.get("msg", "")))
						_refresh_all(true)
						queue_redraw()
					)
				inspector_actions_box.add_child(qb)
	if owner_id != "" and (state.is_hostile(pf, owner_id) or MinorPolitiesType.is_subjugation_hostile(state, pf, sys_id)):
		var cur_sg: Dictionary = s.get("siege", {})
		if cur_sg.is_empty() and (StrategicStateType.PLAYABLE_FACTIONS.has(owner_id) or MinorPolitiesType.is_subjugation_hostile(state, pf, sys_id)):
			var chk_sg := ConquestSystemType.can_start_siege(state, pf, sys_id)
			var sg_btn := Button.new()
			var est_d := int(chk_sg.get("est_days", roundi(ConquestSystemType.base_siege_days(s))))
			sg_btn.text = "Orbital Siege & Conquer (%dCr · %dSpr · ~%dd)" % [ConquestSystemType.SIEGE_COST_CR, ConquestSystemType.SIEGE_COST_SPARES, est_d]
			sg_btn.modulate = Color(1.0, 0.44, 0.36)
			sg_btn.disabled = not bool(chk_sg["ok"])
			sg_btn.tooltip_text = str(chk_sg["msg"]) + "\nHold uncontested orbit until planetary capitulation to permanently capture this star system (including its shipyard!)."
			sg_btn.pressed.connect(func() -> void:
				var res := ConquestSystemType.start_siege(state, state.player_faction, cap_sid)
				_show_toast(str(res.get("msg", "")))
				_refresh_all(true)
				queue_redraw()
			)
			inspector_actions_box.add_child(sg_btn)
		elif not cur_sg.is_empty() and str(cur_sg.get("attacker", "")) == pf:
			var csg_btn := Button.new()
			csg_btn.text = "Cancel Orbital Siege"
			csg_btn.modulate = Color(1.0, 0.78, 0.45)
			csg_btn.tooltip_text = "Stand down orbital siege operations in %s (all siege progress will be lost)." % str(s["name"])
			csg_btn.pressed.connect(func() -> void:
				var res := ConquestSystemType.cancel_siege(state, state.player_faction, cap_sid)
				_show_toast(str(res.get("msg", "")))
				_refresh_all(true)
				queue_redraw()
			)
			inspector_actions_box.add_child(csg_btn)
		var chk_r := FrontierOpsType.can_raid_depot(state, pf, sys_id)
		var r_row := HBoxContainer.new()
		r_row.add_theme_constant_override("separation", 4)
		inspector_actions_box.add_child(r_row)
		var m_btn := Button.new()
		m_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m_btn.text = "Raid Depot: Munitions"
		m_btn.modulate = Color(1.0, 0.72, 0.36)
		m_btn.disabled = not bool(chk_r["ok"])
		m_btn.tooltip_text = str(chk_r["msg"]) + "\nDestroys 180-320 enemy Missiles and halves local missile production for 4 months."
		m_btn.pressed.connect(func() -> void:
			var res := FrontierOpsType.raid_enemy_depot(state, state.player_faction, cap_sid, "munitions")
			_show_toast(str(res.get("msg", "")))
			_refresh_all()
			queue_redraw()
		)
		r_row.add_child(m_btn)
		var s_btn := Button.new()
		s_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s_btn.text = "Raid Depot: Spares"
		s_btn.modulate = Color(1.0, 0.54, 0.42)
		s_btn.disabled = not bool(chk_r["ok"])
		s_btn.tooltip_text = str(chk_r["msg"]) + "\nDestroys 45-85 enemy Spares, halves local spares output & slows local shipyards -35% for 4 months."
		s_btn.pressed.connect(func() -> void:
			var res := FrontierOpsType.raid_enemy_depot(state, state.player_faction, cap_sid, "spares")
			_show_toast(str(res.get("msg", "")))
			_refresh_all()
			queue_redraw()
		)
		r_row.add_child(s_btn)


func _refresh_log() -> void:
	if state == null:
		return
	if dispatch_bubble_bar != null:
		dispatch_bubble_bar.sync_from_state(state)
	if log_box == null:
		return
	var head_sig := _event_sig(state.events_log[0] as Dictionary) if not state.events_log.is_empty() else ""
	var full_sig := "%d|%s" % [state.events_log.size(), head_sig]
	if full_sig == _last_log_head_sig:
		return
	_last_log_head_sig = full_sig
	var out := PackedStringArray()
	for i in range(mini(14, state.events_log.size())):
		var ev: Dictionary = state.events_log[i]
		var col := "#d2e4f5"
		match str(ev.get("kind", "info")):
			"battle": col = "#ff9a76"
			"alert": col = "#ff66dd"
			"econ": col = "#ffe47a"
			"move": col = "#82e8ff"
		out.append("[color=#7a8fa6][%s][/color] [color=%s]%s[/color]" % [str(ev["date"]), col, str(ev["text"])])
	log_box.text = "\n".join(out)


func _get_cached_sync_hover_preview(to_h: String) -> Dictionary:
	var sig_parts := PackedStringArray()
	for sid_f in sync_selected_ids:
		var fid := str(sid_f)
		if state.fleets.has(fid):
			var flt_d: Dictionary = state.fleets[fid]
			sig_parts.append("%s:%s:%s" % [fid, str(flt_d["system_id"]), str(flt_d["transit_to"])])
	var key := "M|%s|%s|%d" % [",".join(sig_parts), to_h, int(floor(state.day_float))]
	if key == _hover_route_key and _hover_route_cache.has("sync_preview"):
		return _hover_route_cache["sync_preview"] as Dictionary
	var prev := FleetSyncType.preview_coordinated_arrival(state, sync_selected_ids, to_h)
	_hover_route_key = key
	_hover_route_cache = {"sync_preview": prev}
	return prev


func _get_cached_single_hover_path(from_h: String, to_h: String) -> Array:
	var key := "S|%s|%s|%s|%d" % [selected_fleet_id, from_h, to_h, int(floor(state.day_float))]
	if key == _hover_route_key and _hover_route_cache.has("path"):
		return _hover_route_cache["path"] as Array
	var p_path := state.shortest_path(from_h, to_h, state.player_faction)
	_hover_route_key = key
	_hover_route_cache = {"path": p_path}
	return p_path


# Build 369: Deterministic 3-layer parallax spectral starfield for Galaxy Map depth.
func _ensure_galaxy_parallax_stars() -> void:
	if not _galaxy_parallax_stars.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 3691905
	var spec_cols: Array[Color] = [
		Color(0.68, 0.84, 1.0),
		Color(0.84, 0.92, 1.0),
		Color(0.98, 0.97, 0.92),
		Color(1.0, 0.90, 0.72),
		Color(1.0, 0.76, 0.56),
	]
	for i in range(240):
		var layer: int = 0 if i < 140 else (1 if i < 220 else 2)
		var depth: float = 0.16 if layer == 0 else (0.36 if layer == 1 else 0.60)
		var rad: float = rng.randf_range(0.65, 1.15) if layer == 0 else (rng.randf_range(1.05, 1.65) if layer == 1 else rng.randf_range(1.55, 2.25))
		var alpha: float = rng.randf_range(0.18, 0.42) if layer == 0 else (rng.randf_range(0.32, 0.62) if layer == 1 else rng.randf_range(0.55, 0.85))
		_galaxy_parallax_stars.append({
			"u": rng.randf(),
			"v": rng.randf(),
			"depth": depth,
			"r": rad,
			"a": alpha,
			"col": spec_cols[rng.randi_range(0, spec_cols.size() - 1)],
			"phase": rng.randf() * TAU,
			"spike": (layer == 2 and i % 2 == 0),
		})


func _draw_galaxy_parallax_stars(dive_fade: float) -> void:
	if dive_fade <= 0.02 or size.x < 100.0 or size.y < 100.0:
		return
	_ensure_galaxy_parallax_stars()
	var z_scale: float = clampf(map_zoom, 0.55, 1.45)
	var t_twinkle: float = ui_anim_t * 1.4
	for st_raw in _galaxy_parallax_stars:
		var st: Dictionary = st_raw
		var depth: float = float(st["depth"])
		var sx: float = fposmod(float(st["u"]) * size.x - cam_world.x * depth * z_scale, size.x)
		var sy: float = fposmod(float(st["v"]) * size.y - cam_world.y * depth * z_scale, size.y)
		var tw: float = 0.78 + 0.22 * sin(t_twinkle + float(st["phase"]))
		var c: Color = st["col"]
		var a: float = float(st["a"]) * tw * dive_fade
		var rad: float = float(st["r"])
		var sp := Vector2(sx, sy)
		draw_circle(sp, rad, Color(c.r, c.g, c.b, a))
		if bool(st["spike"]):
			var spk: float = rad * 3.4
			var sc_c := Color(c.r, c.g, c.b, a * 0.42)
			draw_line(sp - Vector2(spk, 0.0), sp + Vector2(spk, 0.0), sc_c, 1.0, true)
			draw_line(sp - Vector2(0.0, spk), sp + Vector2(0.0, spk), sc_c, 1.0, true)


func _draw() -> void:
	_quest_charm_rects.clear()
	_flashpoint_charm_rect = Rect2()
	if not visible or state == null or (system_view_active and not _dive_active):
		if _galaxy_bg_tex_rect != null:
			_galaxy_bg_tex_rect.visible = false
		if _galaxy_bg_vp != null:
			_galaxy_bg_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if _pending_initial_fit and size.x > 120.0 and size.y > 120.0:
		_pending_initial_fit = false
		_fit_galaxy_view(true)
	var font: Font = CicThemeType.mono_font()
	var font_bold: Font = CicThemeType.mono_bold_font()
	var is_frontier: bool = CicThemeType.active_palette() == "frontier"
	var dive_fade: float = clampf(_galaxy_dive_fade, 0.0, 1.0)
	# Build 404: Cached half-res dirty SubViewport for the GPU barred-spiral galaxy backdrop
	var bg_col_g: Color = CicThemeType.token("bg_space")
	if _galaxy_bg_vp != null and _galaxy_bg_tex_rect != null and _galaxy_bg_rect != null and _galaxy_bg_mat != null and size.y > 1.0:
		var target_gvp := Vector2i(clampi(roundi(size.x * 0.5), 480, 960), clampi(roundi(size.y * 0.5), 270, 540))
		_galaxy_bg_tex_rect.visible = true
		var g_anim_q: float = snappedf(anim_t, 0.05)
		var g_sig: String = "%dx%d|%.1f,%.1f|%.3f|%.2f|%.2f|%d|%s" % [
			target_gvp.x,
			target_gvp.y,
			cam_world.x,
			cam_world.y,
			map_zoom,
			g_anim_q,
			dive_fade,
			1 if is_frontier else 0,
			bg_col_g.to_html(false),
		]
		if g_sig != _last_galaxy_bg_sig or target_gvp != _last_galaxy_vp_size:
			_last_galaxy_bg_sig = g_sig
			if target_gvp != _last_galaxy_vp_size:
				_last_galaxy_vp_size = target_gvp
				_galaxy_bg_vp.size = target_gvp
				_galaxy_bg_rect.size = Vector2(target_gvp)
			_galaxy_bg_mat.set_shader_parameter("u_vp_size", Vector2(target_gvp))
			_galaxy_bg_mat.set_shader_parameter("u_cam_offset", cam_world)
			_galaxy_bg_mat.set_shader_parameter("u_zoom", map_zoom)
			_galaxy_bg_mat.set_shader_parameter("u_aspect", size.x / size.y)
			_galaxy_bg_mat.set_shader_parameter("u_anim_t", g_anim_q)
			_galaxy_bg_mat.set_shader_parameter("u_dive_fade", dive_fade)
			_galaxy_bg_mat.set_shader_parameter("u_frontier_mix", 1.0 if is_frontier else 0.0)
			_galaxy_bg_mat.set_shader_parameter("u_bg_col", bg_col_g)
			_galaxy_bg_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		else:
			_galaxy_bg_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	else:
		draw_rect(Rect2(Vector2.ZERO, size), bg_col_g)
	_draw_galaxy_parallax_stars(dive_fade)
	# Whisper-faint (3-5% opacity max) polar sector coordinate grid beneath territory washes
	if show_cic_grid:
		var step: float = 64.0
		var gx: float = fmod(-cam_world.x * map_zoom + size.x * 0.5, step)
		var cart_col := Color(0.46, 0.78, 0.82, 0.028 * dive_fade)
		while gx <= size.x:
			if gx >= 0.0:
				draw_line(Vector2(gx, 0.0), Vector2(gx, size.y), cart_col, 1.0)
			gx += step
		var gy: float = fmod(-cam_world.y * map_zoom + size.y * 0.5, step)
		while gy <= size.y:
			if gy >= 0.0:
				draw_line(Vector2(0.0, gy), Vector2(size.x, gy), cart_col, 1.0)
			gy += step
		var hub_sp: Vector2 = size * 0.5
		for h_sid in state.systems.keys():
			var hs: Dictionary = state.systems[h_sid] as Dictionary
			if bool(hs.get("wormhole_hub", false)):
				hub_sp = _world_to_screen(Vector2(hs["pos"]))
				break
		var polar_col := Color(0.46, 0.84, 0.86, 0.042 * dive_fade)
		var spoke_col_g := Color(0.46, 0.84, 0.86, 0.032 * dive_fade)
		var card_col_g := Color(0.46, 0.84, 0.86, 0.046 * dive_fade)
		var ring_scale: float = clampf(map_zoom, 0.55, 1.65)
		var radii: Array[float] = [160.0, 320.0, 480.0, 660.0]
		for rr in radii:
			draw_arc(hub_sp, rr * ring_scale, 0.0, TAU, 96, polar_col, 1.0, true)
		var main_r: float = 320.0 * ring_scale
		var outer_r: float = 680.0 * ring_scale
		for ti in range(12):
			var ta: float = float(ti) * (TAU / 12.0) - PI * 0.5
			var tdir := Vector2.from_angle(ta)
			var is_card: bool = (ti % 3 == 0)
			draw_line(hub_sp + tdir * (22.0 * ring_scale), hub_sp + tdir * outer_r, card_col_g if is_card else spoke_col_g, 1.0, true)
			if is_card:
				var deg_lbl: String = "%02d°" % (ti * 30)
				var lbl_p: Vector2 = hub_sp + tdir * (main_r + 14.0)
				draw_string(font, lbl_p + Vector2(-12.0, 4.0), deg_lbl, HORIZONTAL_ALIGNMENT_CENTER, 24.0, 9, Color(0.55, 0.84, 0.86, 0.22 * dive_fade))
	# Build 322: Soft translucent Voronoi faction territory washes & outer borders
	if dive_fade > 0.05:
		var sig_parts := PackedStringArray()
		for tsid in state.systems.keys():
			sig_parts.append("%s:%s" % [str(tsid), str((state.systems[tsid] as Dictionary).get("owner", ""))])
		var cur_sig: String = "|".join(sig_parts)
		if cur_sig != _territory_cache_sig or _territory_cache.is_empty():
			_territory_cache_sig = cur_sig
			_territory_cache = GalaxyMapGeometryType.build_faction_territories(state.systems)
		var terr_cells: Array = _territory_cache.get("cells", []) as Array
		for tc_raw in terr_cells:
			var tc: Dictionary = tc_raw as Dictionary
			var towner: String = str(tc.get("owner", ""))
			var wcol: Color = GalaxyMapGeometryType.faction_wash_color(towner)
			var poly_w: PackedVector2Array = tc.get("poly", PackedVector2Array()) as PackedVector2Array
			if poly_w.size() >= 3:
				var poly_s := PackedVector2Array()
				for wp in poly_w:
					poly_s.append(_world_to_screen(wp))
				var fill_a: float = (0.048 if towner == "neutral" else 0.088) * dive_fade
				draw_colored_polygon(poly_s, Color(wcol.r, wcol.g, wcol.b, fill_a))
			var bsegs: Array = tc.get("border_segs", []) as Array
			var bd_a: float = (0.26 if towner == "neutral" else 0.58) * dive_fade
			var bd_w: float = 1.25 if towner == "neutral" else 1.85
			var bd_col := Color(wcol.r, wcol.g, wcol.b, bd_a)
			var glow_col := Color(wcol.r, wcol.g, wcol.b, (0.06 if towner == "neutral" else 0.15) * dive_fade)
			for seg_raw in bsegs:
				var seg_a: Array = seg_raw as Array
				if seg_a.size() >= 2:
					var sp0: Vector2 = _world_to_screen(Vector2(seg_a[0]))
					var sp1: Vector2 = _world_to_screen(Vector2(seg_a[1]))
					draw_line(sp0, sp1, glow_col, 5.0 if towner != "neutral" else 3.2, true)
					draw_line(sp0, sp1, bd_col, bd_w, true)
	# Subtle background stars
	var cull_r := Rect2(Vector2(-120.0, -120.0), size + Vector2(240.0, 240.0))
	for st in star_dots:
		var sp := _world_to_screen(Vector2(st["pos"]))
		if sp.x >= -4.0 and sp.x <= size.x + 4.0 and sp.y >= -4.0 and sp.y <= size.y + 4.0:
			draw_circle(sp, float(st["r"]), Color(0.72, 0.84, 1.0, float(st["a"])))
	# Restrained Naval-Chart Starbloom Halos (zero heavy territory blobs in frontier palette)
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		var sp := _world_to_screen(Vector2(s["pos"]))
		if not cull_r.has_point(sp):
			continue
		var owner_id := str(s["owner"])
		if owner_id != "":
			var fcol := StrategicStateType.faction_color(owner_id)
			var is_yard := bool(s["shipyard"])
			var is_contested := (str(s.get("blockaded_by", "")) != "") or (not (s.get("siege", {}) as Dictionary).is_empty())
			if is_frontier:
				var bloom_col := Color(0.95, 0.68, 0.24, 1.0) if is_contested else Color(fcol.r, fcol.g, fcol.b, 1.0)
				var bloom_r := (34.0 if (is_yard or is_contested) else 22.0) * clampf(map_zoom, 0.65, 1.45)
				var bkey: String = "%s|%d" % [bloom_col.to_html(false), 1 if is_contested else 0]
				var b_tex: GradientTexture2D = _bloom_tex_cache.get(bkey, null) as GradientTexture2D
				if b_tex == null:
					b_tex = CicWidgetsType.make_radial_glow_texture(Color(bloom_col.r, bloom_col.g, bloom_col.b, 0.34 if is_contested else 0.22), Color(bloom_col.r, bloom_col.g, bloom_col.b, 0.10), Color(0.0, 0.0, 0.0, 0.0), 64)
					_bloom_tex_cache[bkey] = b_tex
				draw_texture_rect(b_tex, Rect2(sp - Vector2(bloom_r, bloom_r), Vector2(bloom_r * 2.0, bloom_r * 2.0)), false)
				if owner_id != "neutral":
					var orbit_r: float = (22.0 if is_yard else 16.0) * clampf(map_zoom, 0.72, 1.35)
					draw_arc(sp, orbit_r, 0.0, TAU, 36, Color(fcol.r, fcol.g, fcol.b, 0.36), 1.0, true)
					if is_yard or bool(s.get("wormhole_hub", false)):
						var tick_rot: float = ui_anim_t * 0.16
						var tick_col := Color(fcol.r, fcol.g, fcol.b, 0.48 * dive_fade)
						for ci in range(4):
							var ca: float = tick_rot + float(ci) * (PI * 0.5)
							var cdir := Vector2.from_angle(ca)
							draw_line(sp + cdir * (orbit_r + 2.0), sp + cdir * (orbit_r + 6.5), tick_col, 1.2, true)
			else:
				var rad_out := (74.0 if is_yard else 54.0) * map_zoom
				var rad_in := (46.0 if is_yard else 34.0) * map_zoom
				var a_out: float = 0.022 if owner_id != "neutral" else 0.014
				var a_in: float = 0.036 if owner_id != "neutral" else 0.022
				draw_circle(sp, rad_out, Color(fcol.r, fcol.g, fcol.b, a_out))
				draw_circle(sp, rad_in, Color(fcol.r, fcol.g, fcol.b, a_in))
				var ring_a: float = 0.24 if owner_id != "neutral" else 0.15
				var ring_col := Color(fcol.r, fcol.g, fcol.b, ring_a)
				for seg_i in range(16):
					var a0: float = (float(seg_i) / 16.0) * TAU
					var a1: float = (float(seg_i) + 0.62) / 16.0 * TAU
					draw_arc(sp, rad_out, a0, a1, 4, ring_col, 1.0, true)
		if str(s.get("terrain", "open")) == "nebula":
			draw_circle(sp + Vector2(-10.0, -6.0) * map_zoom, 26.0 * map_zoom, Color(0.48, 0.22, 0.74, 0.14))
			draw_circle(sp + Vector2(11.0, 5.0) * map_zoom, 22.0 * map_zoom, Color(0.68, 0.24, 0.62, 0.12))
			draw_circle(sp + Vector2(-2.0, 10.0) * map_zoom, 19.0 * map_zoom, Color(0.32, 0.28, 0.80, 0.13))
		if bool(s.get("wormhole_hub", false)):
			var wh_glow := 0.85 + 0.15 * sin(anim_t * 2.4)
			draw_circle(sp, 30.0 * map_zoom, Color(0.38, 0.92, 1.0, 0.10 * wh_glow))
			draw_circle(sp, 19.0 * map_zoom, Color(1.0, 0.86, 0.42, 0.16 * wh_glow))
	# Build 135: Staged Living Trade Lanes & Wormhole Junction links (batched with strict visual cap) + animated pulses
	var stage_pts: Array = [
		PackedVector2Array(), PackedVector2Array(), PackedVector2Array(),
		PackedVector2Array(), PackedVector2Array(),
	]
	var wh_pts := PackedVector2Array()
	var wh_rich_pts := PackedVector2Array()
	var pulse_pts := PackedVector2Array()
	var pulse_cols := PackedColorArray()
	var lane_idx := 0
	for lane in state.hyper_lanes:
		var la := str(lane["a"])
		var lb := str(lane["b"])
		var pa := _world_to_screen(Vector2((state.systems[la] as Dictionary)["pos"]))
		var pb := _world_to_screen(Vector2((state.systems[lb] as Dictionary)["pos"]))
		var is_wh := bool(lane["wormhole"])
		var linfo := TradeLanesType.lane_stage_readonly(state, la, lb)
		var stg := clampi(int(linfo["stage"]), 0, 4)
		var sdef := linfo["sdef"] as Dictionary
		if is_wh:
			wh_pts.append(pa)
			wh_pts.append(pb)
			if stg >= 2:
				wh_rich_pts.append(pa)
				wh_rich_pts.append(pb)
		else:
			var s_arr: PackedVector2Array = stage_pts[stg]
			s_arr.append(pa)
			s_arr.append(pb)
			stage_pts[stg] = s_arr
		var seg_len := pa.distance_to(pb)
		if seg_len >= 12.0:
			var phase_off := fmod(float(lane_idx) * 0.37, 1.0)
			if is_wh:
				var dash_frac_wh := minf(0.18, 18.0 / seg_len)
				var t1 := fmod(anim_t * 0.42 + phase_off, 1.0)
				var t1_end := minf(1.0, t1 + dash_frac_wh)
				pulse_pts.append(pa.lerp(pb, t1))
				pulse_pts.append(pa.lerp(pb, t1_end))
				pulse_cols.append(Color(1.0, 0.94, 0.58, 0.85))
				var t2 := fmod(anim_t * 0.42 + phase_off + 0.5, 1.0)
				var t2_end := minf(1.0, t2 + dash_frac_wh)
				pulse_pts.append(pb.lerp(pa, t2))
				pulse_pts.append(pb.lerp(pa, t2_end))
				pulse_cols.append(Color(0.45, 0.96, 1.0, 0.80))
			else:
				var dash_frac := minf(0.14, 12.0 / seg_len)
				var p_spd := float(sdef.get("pulse_speed", 0.12))
				var p_col: Color = sdef.get("pulse_color", Color(0.48, 0.82, 0.98, 0.44))
				var ts := fmod(anim_t * p_spd + phase_off, 1.0)
				var ts_end := minf(1.0, ts + dash_frac)
				var p_a := pa if (lane_idx % 2) == 0 else pb
				var p_b := pb if (lane_idx % 2) == 0 else pa
				pulse_pts.append(p_a.lerp(p_b, ts))
				pulse_pts.append(p_a.lerp(p_b, ts_end))
				pulse_cols.append(p_col)
		lane_idx += 1
	for s_idx in range(5):
		var pts_s: PackedVector2Array = stage_pts[s_idx]
		if pts_s.is_empty():
			continue
		var sdef := TradeLanesType.stage_def(s_idx)
		if is_frontier:
			var lane_a: float = 0.28 + float(s_idx) * 0.07
			var lane_c := Color(0.56, 0.74, 0.78, lane_a)
			var i_pt: int = 0
			while i_pt + 1 < pts_s.size():
				draw_dashed_line(pts_s[i_pt], pts_s[i_pt + 1], lane_c, 1.0, 4.0, false)
				i_pt += 2
		else:
			var base_col: Color = sdef["color"]
			var glow_w := float(sdef["glow_width"])
			var glow_a := float(sdef["glow_alpha"])
			if glow_w > 0.0 and glow_a > 0.0:
				draw_multiline(pts_s, Color(base_col.r, base_col.g, base_col.b, glow_a), glow_w)
			draw_multiline(pts_s, base_col, float(sdef["line_width"]))
	if not wh_rich_pts.is_empty() and not is_frontier:
		draw_multiline(wh_rich_pts, Color(0.28, 0.92, 0.56, 0.14), 3.6)
	if not wh_pts.is_empty():
		if is_frontier:
			# Double-parallel wormhole conduit rails + directional chevrons + sleek conduit tag
			var wh_col := Color(0.76, 0.92, 0.94, 0.74)
			var wh_sub := Color(0.46, 0.76, 0.80, 0.44)
			var wi: int = 0
			var labeled_wh := false
			while wi + 1 < wh_pts.size():
				var wa: Vector2 = wh_pts[wi]
				var wb: Vector2 = wh_pts[wi + 1]
				var wdir: Vector2 = (wb - wa).normalized() if wa.distance_to(wb) > 1.0 else Vector2.RIGHT
				var wperp: Vector2 = wdir.orthogonal() * 2.1
				draw_line(wa + wperp, wb + wperp, wh_col, 1.0, true)
				draw_line(wa - wperp, wb - wperp, wh_sub, 1.0, true)
				if wa.distance_to(wb) > 64.0:
					var mid_w: Vector2 = wa.lerp(wb, 0.46)
					for ci_w in range(3):
						var cp_w: Vector2 = mid_w + wdir * (float(ci_w - 1) * 5.0)
						var chev := PackedVector2Array([cp_w - wdir * 3.5 + wperp * 1.9, cp_w + wdir * 2.0, cp_w - wdir * 3.5 - wperp * 1.9])
						draw_polyline(chev, wh_col, 1.1, true)
					if not labeled_wh and map_zoom >= 1.15 and wa.distance_to(wb) > 250.0:
						var mid_wh_chk: Vector2 = wa.lerp(wb, 0.56)
						var clear_wh: bool = true
						for c_sid_w in state.systems.keys():
							if _world_to_screen(Vector2((state.systems[c_sid_w] as Dictionary)["pos"])).distance_to(mid_wh_chk) < 58.0:
								clear_wh = false
								break
						if clear_wh:
							labeled_wh = true
							var tag_p: Vector2 = mid_wh_chk + wperp * 5.5
							var tag_r := Rect2(tag_p.x - 54.0, tag_p.y - 8.0, 108.0, 15.0)
							draw_rect(tag_r, Color(0.020, 0.052, 0.074, 0.86 * dive_fade), true)
							draw_rect(tag_r, Color(0.46, 0.76, 0.80, 0.55 * dive_fade), false, 1.0)
							draw_string(font, Vector2(tag_r.position.x, tag_r.position.y + 11.0), "WORMHOLE CONDUIT", HORIZONTAL_ALIGNMENT_CENTER, tag_r.size.x, 9, Color(0.76, 0.90, 0.92, 0.92 * dive_fade))
				wi += 2
		else:
			var wh_pulse := 0.55 + 0.35 * sin(anim_t * 3.0)
			draw_multiline(wh_pts, Color(0.38, 0.92, 0.88, 0.20 * wh_pulse), 3.4)
			draw_multiline(wh_pts, Color(1.0, 0.88, 0.42, 0.88), 1.5)
	if not pulse_pts.is_empty():
		draw_multiline_colors(pulse_pts, pulse_cols, 2.0)
	# Build 322: Animated glowing convoy pips gliding smoothly along active Trade Lanes & Wormhole conduits
	var convoy_flow_t: float = anim_t * 0.078
	var cp_lane_idx: int = 0
	for lane_p in state.hyper_lanes:
		var la_p: String = str(lane_p["a"])
		var lb_p: String = str(lane_p["b"])
		var pa_p: Vector2 = _world_to_screen(Vector2((state.systems[la_p] as Dictionary)["pos"]))
		var pb_p: Vector2 = _world_to_screen(Vector2((state.systems[lb_p] as Dictionary)["pos"]))
		var seg_l_p: float = pa_p.distance_to(pb_p)
		if seg_l_p < 42.0:
			cp_lane_idx += 1
			continue
		var is_wh_p: bool = bool(lane_p["wormhole"])
		var linfo_p: Dictionary = TradeLanesType.lane_stage_readonly(state, la_p, lb_p)
		var stg_p: int = int(linfo_p.get("stage", 0))
		var val_p: float = float(linfo_p.get("value", 0.0))
		if is_wh_p or stg_p >= 1 or val_p >= 12.0:
			var pip_cnt: int = 2 if (is_wh_p or stg_p >= 2) else 1
			if stg_p >= 3:
				pip_cnt = 3
			var p_dir_vec: Vector2 = (pb_p - pa_p) / maxf(1.0, seg_l_p)
			var pip_col: Color = Color(0.45, 0.96, 1.0, 0.92 * dive_fade) if is_wh_p else Color(0.98, 0.80, 0.34, (0.62 + 0.10 * float(stg_p)) * dive_fade)
			for p_k in range(pip_cnt):
				var frac_p: float = fmod(convoy_flow_t * (2.1 if is_wh_p else 1.0) + float(cp_lane_idx) * 0.29 + float(p_k) / float(pip_cnt), 1.0)
				if (cp_lane_idx + p_k) % 2 == 1:
					frac_p = 1.0 - frac_p
				var p_pos: Vector2 = pa_p.lerp(pb_p, frac_p)
				var move_sign: float = -1.0 if ((cp_lane_idx + p_k) % 2 == 1) else 1.0
				draw_line(p_pos - p_dir_vec * (9.0 * move_sign), p_pos, Color(pip_col.r, pip_col.g, pip_col.b, pip_col.a * 0.36), 1.8, true)
				draw_circle(p_pos, 4.0, Color(pip_col.r, pip_col.g, pip_col.b, pip_col.a * 0.24))
				draw_circle(p_pos, 1.8, Color(0.98, 0.99, 1.0, pip_col.a))
		cp_lane_idx += 1
	# Active synchronized fleet holding routes + multi-fleet hover preview
	for fid_s in state.fleets.keys():
		var flt_s: Dictionary = state.fleets[fid_s]
		if str(flt_s.get("sync_op_id", "")) == "" or str(flt_s["faction"]) != state.player_faction:
			continue
		var s_route: Array = flt_s.get("sync_route", []) if float(flt_s.get("sync_hold_days", 0.0)) > 0.01 else flt_s.get("route", [])
		if not s_route.is_empty():
			var prev_p := _world_to_screen(Vector2(flt_s["world_pos"]))
			if str(flt_s["transit_to"]) != "":
				var mid_p := _world_to_screen(Vector2((state.systems[str(flt_s["transit_to"])] as Dictionary)["pos"]))
				draw_dashed_line(prev_p, mid_p, Color(1.0, 0.88, 0.38, 0.65), 2.0, 5.0, false)
				prev_p = mid_p
			for hop_s in s_route:
				var hp_s := _world_to_screen(Vector2((state.systems[str(hop_s)] as Dictionary)["pos"]))
				draw_dashed_line(prev_p, hp_s, Color(1.0, 0.88, 0.38, 0.65), 2.0, 5.0, false)
				prev_p = hp_s
	if sync_selected_ids.size() >= 2 and hover_sys_id != "":
		var sprev := _get_cached_sync_hover_preview(hover_sys_id)
		if bool(sprev.get("ok", false)):
			for item_e in (sprev["entries"] as Array):
				var e: Dictionary = item_e
				var eflt: Dictionary = state.fleets[str(e["fleet_id"])]
				var p_cur := _world_to_screen(Vector2(eflt["world_pos"]))
				for hop_e in (e["path"] as Array):
					var p_nxt := _world_to_screen(Vector2((state.systems[str(hop_e)] as Dictionary)["pos"]))
					draw_dashed_line(p_cur, p_nxt, Color(0.45, 1.0, 0.82, 0.85), 2.4, 6.0, false)
					p_cur = p_nxt
			var tgt_sc := _world_to_screen(Vector2((state.systems[hover_sys_id] as Dictionary)["pos"]))
			var sync_txt := "SYNC ARRIVAL (%d fleets): %.1fd" % [(sprev["entries"] as Array).size(), float(sprev["max_days"])]
			draw_string(font, tgt_sc + Vector2(-95.0, -22.0), sync_txt, HORIZONTAL_ALIGNMENT_CENTER, 190.0, GameSettingsType.scaled_px(11), Color(1.0, 0.92, 0.45, 0.98))
	# Active player fleet transit lines with directional >>> chevrons (Falling Frontier mockup style)
	for fid_tr in state.fleets.keys():
		var flt_tr: Dictionary = state.fleets[fid_tr]
		if str(flt_tr.get("faction", "")) != state.player_faction or str(flt_tr.get("transit_to", "")) == "":
			continue
		var dst_id_tr: String = str(flt_tr["transit_to"])
		if not state.systems.has(dst_id_tr):
			continue
		var tr_a: Vector2 = _world_to_screen(Vector2(flt_tr["world_pos"]))
		var tr_b: Vector2 = _world_to_screen(Vector2((state.systems[dst_id_tr] as Dictionary)["pos"]))
		var tr_col := Color(0.56, 0.94, 0.96, 0.72) if str(fid_tr) == selected_fleet_id else Color(0.46, 0.84, 0.88, 0.45)
		draw_dashed_line(tr_a, tr_b, tr_col, 1.4, 5.0, false)
		_draw_transit_chevrons(tr_a, tr_b, Color(tr_col.r, tr_col.g, tr_col.b, 0.88))
		if tr_a.distance_to(tr_b) >= 54.0:
			var rem_eta: float = maxf(0.1, float(flt_tr.get("transit_days", 1.0)) - float(flt_tr.get("transit_progress", 0.0)))
			var eta_txt: String = ("WH %.1fd" % rem_eta) if bool(flt_tr.get("transit_wormhole", false)) else ("%.1fd" % rem_eta)
			var mid_tr: Vector2 = tr_a.lerp(tr_b, 0.5)
			var eta_sz: int = GameSettingsType.scaled_px(9)
			var eta_w: float = font.get_string_size(eta_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, eta_sz).x
			var eta_rect := Rect2(mid_tr.x - eta_w * 0.5 - 4.0, mid_tr.y - float(eta_sz) * 0.5 - 3.0, eta_w + 8.0, float(eta_sz) + 4.0)
			draw_rect(eta_rect, Color(0.02, 0.06, 0.10, 0.84), true)
			draw_rect(eta_rect, Color(tr_col.r, tr_col.g, tr_col.b, 0.55), false, 1.0)
			draw_string(font, Vector2(eta_rect.position.x + 4.0, eta_rect.end.y - 3.0), eta_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, eta_sz, Color(0.82, 0.96, 0.98, 0.95))
	# Selected fleet's queued route + hover preview route
	if selected_fleet_id != "" and state.fleets.has(selected_fleet_id):
		var sflt: Dictionary = state.fleets[selected_fleet_id]
		var r_pts := PackedVector2Array([_world_to_screen(Vector2(sflt["world_pos"]))])
		if str(sflt["transit_to"]) != "":
			r_pts.append(_world_to_screen(Vector2((state.systems[str(sflt["transit_to"])] as Dictionary)["pos"])))
		for hop in (sflt["route"] as Array):
			r_pts.append(_world_to_screen(Vector2((state.systems[str(hop)] as Dictionary)["pos"])))
		if r_pts.size() >= 2:
			draw_polyline(r_pts, Color(0.42, 1.0, 0.72, 0.85), 2.2, true)
			for ri in range(r_pts.size() - 1):
				_draw_transit_chevrons(r_pts[ri], r_pts[ri + 1], Color(0.55, 1.0, 0.82, 0.92))
		if sync_selected_ids.size() < 2 and hover_sys_id != "" and str(sflt["faction"]) == state.player_faction:
			var from_h := str(sflt["transit_to"]) if str(sflt["transit_to"]) != "" else str(sflt["system_id"])
			var p_path := _get_cached_single_hover_path(from_h, hover_sys_id)
			if not p_path.is_empty():
				var prev_s := _world_to_screen(Vector2((state.systems[from_h] as Dictionary)["pos"]))
				for ph in p_path:
					var cur_s := _world_to_screen(Vector2((state.systems[str(ph)] as Dictionary)["pos"]))
					draw_dashed_line(prev_s, cur_s, Color(1.0, 0.90, 0.45, 0.75), 2.0, 6.0, false)
					prev_s = cur_s
	# Build 184: Automated Fleet Patrol Schedules (dashed teal loop + P1..Pn badges for selected fleet)
	for fid_pat in state.fleets.keys():
		var flt_pat: Dictionary = state.fleets[fid_pat]
		if str(flt_pat.get("faction", "")) != state.player_faction or not PatrolOpsType.has_patrol(flt_pat):
			continue
		var pat_d: Dictionary = flt_pat["patrol"] as Dictionary
		var pat_wps: Array = pat_d.get("waypoints", []) as Array
		if pat_wps.size() < 2:
			continue
		var is_sel_pat: bool = (str(fid_pat) == selected_fleet_id)
		var is_paused_pat: bool = bool(pat_d.get("paused", false))
		var pat_alpha: float = (0.78 if is_sel_pat else 0.28) * (0.55 if is_paused_pat else 1.0)
		var pat_col := Color(0.32, 0.94, 0.88, pat_alpha) if not is_paused_pat else Color(0.95, 0.74, 0.34, pat_alpha)
		var is_loop_pat: bool = str(pat_d.get("mode", "loop")) == "loop"
		var pat_lim: int = pat_wps.size() if is_loop_pat else pat_wps.size() - 1
		for wi in range(pat_lim):
			var sid_a: String = str(pat_wps[wi])
			var sid_b: String = str(pat_wps[(wi + 1) % pat_wps.size()])
			if state.systems.has(sid_a) and state.systems.has(sid_b):
				var pa_pat := _world_to_screen(Vector2((state.systems[sid_a] as Dictionary)["pos"]))
				var pb_pat := _world_to_screen(Vector2((state.systems[sid_b] as Dictionary)["pos"]))
				draw_dashed_line(pa_pat, pb_pat, pat_col, 2.1 if is_sel_pat else 1.3, 7.0, false)
		if is_sel_pat:
			for wi_b in range(pat_wps.size()):
				var sid_w: String = str(pat_wps[wi_b])
				if state.systems.has(sid_w):
					var wp_scr := _world_to_screen(Vector2((state.systems[sid_w] as Dictionary)["pos"]))
					draw_string(font_bold, wp_scr + Vector2(-24.0, -14.0), "P%d" % (wi_b + 1), HORIZONTAL_ALIGNMENT_CENTER, 48.0, GameSettingsType.scaled_px(9), pat_col)
	# Star system nodes (precompute visibility once & collect screen-space label de-clutter items)
	var vis_by_sys: Dictionary = {}
	for sid_v in state.systems.keys():
		var sv_k := str(sid_v)
		vis_by_sys[sv_k] = FogOfWarType.system_visibility(state, state.player_faction, sv_k)
	var fp_d := FlashpointOpsType.active_flashpoint(state)
	var declutter_items: Array = []
	var star_obstacles: Array = []
	var pending_labels: Dictionary = {}
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		var sp := _world_to_screen(Vector2(s["pos"]))
		if not cull_r.has_point(sp):
			continue
		var owner_id := str(s["owner"])
		var col := Color(0.48, 0.56, 0.66) if owner_id == "" else StrategicStateType.faction_color(owner_id)
		var base_r := 8.5 if bool(s["shipyard"]) else (6.5 if owner_id != "" else 5.0)
		var obs_idx: int = star_obstacles.size()
		var obs_r: float = base_r + (14.0 if bool(s["wormhole_hub"]) else 5.0)
		var extra_right: float = 0.0
		var extra_top: float = 0.0
		for flt_obs in state.fleets_in_system(str(sid)):
			if FogOfWarType.is_fleet_visible_galaxy(state, state.player_faction, flt_obs as Dictionary):
				extra_right = 28.0
				extra_top = 18.0
				break
		star_obstacles.append(Rect2(sp.x - obs_r, sp.y - obs_r - extra_top, obs_r * 2.0 + extra_right, obs_r * 2.0 + extra_top))
		var vis_g: Dictionary = vis_by_sys.get(str(sid), {}) as Dictionary
		var sys_vis := bool(vis_g.get("visible", false))
		var vis_reason := str(vis_g.get("reason", "dark"))
		var is_dive_focus: bool = (_dive_active and str(sid) == _dive_sys_id)
		var node_fade: float = 1.0 if is_dive_focus else dive_fade
		var vis_alpha := (0.92 if sys_vis else 0.44) * node_fade
		# Crisp outer orbital telemetry ring around each star system node
		draw_arc(sp, base_r + 3.2, 0.0, TAU, 28, Color(col.r, col.g, col.b, vis_alpha * 0.48), 1.0, true)
		if str(sid) == selected_sys_id:
			var br: float = base_r + 8.5
			var bc: Color = CicThemeType.token("border_accent")
			for qi in range(4):
				var qa: float = float(qi) * (PI * 0.5)
				draw_arc(sp, br, qa + 0.22, qa + PI * 0.5 - 0.22, 10, bc, 1.6, true)
				var qd := Vector2.from_angle(qa)
				draw_line(sp + qd * (br - 3.0), sp + qd * (br + 3.5), bc, 1.3, true)
		elif str(sid) == hover_sys_id:
			draw_arc(sp, base_r + 6.5, 0.0, TAU, 28, Color(0.95, 0.78, 0.34, 0.88), 1.3, true)
		draw_circle(sp, base_r, Color(col.r, col.g, col.b, vis_alpha))
		draw_circle(sp, base_r * 0.48, Color(0.95, 0.99, 1.0, (0.96 if sys_vis else 0.52) * node_fade))
		if vis_reason == "oni_intercept":
			draw_string(font, sp + Vector2(-30.0, -base_r - 12.0), "[ONI]", HORIZONTAL_ALIGNMENT_CENTER, 60.0, GameSettingsType.scaled_px(8), Color(0.95, 0.52, 1.0, 0.92 * node_fade))
		elif vis_reason == "sensor_pact":
			draw_string(font, sp + Vector2(-30.0, -base_r - 12.0), "[PACT]", HORIZONTAL_ALIGNMENT_CENTER, 60.0, GameSettingsType.scaled_px(8), Color(0.45, 0.92, 1.0, 0.88 * node_fade))
		if bool(s["shipyard"]):
			# Crisp outer shipyard diamond ring + Build 401 circular progress arc for active keels
			var dr := base_r + 4.5
			var d_poly := PackedVector2Array([sp + Vector2(0, -dr), sp + Vector2(dr, 0), sp + Vector2(0, dr), sp + Vector2(-dr, 0), sp + Vector2(0, -dr)])
			draw_polyline(d_poly, Color(0.55, 1.0, 0.72, 0.95 * node_fade), 1.6)
			if owner_id == state.player_faction:
				var bq_s: Array = s.get("build_queue", []) as Array
				if not bq_s.is_empty() and (bq_s[0] is Dictionary):
					var job0: Dictionary = bq_s[0] as Dictionary
					var frac_b: float = clampf(float(job0.get("days_done", 0.0)) / maxf(1.0, float(job0.get("days_total", 1.0))), 0.02, 1.0)
					var arc_r: float = dr + 4.2
					draw_arc(sp, arc_r, 0.0, TAU, 28, Color(0.32, 0.60, 0.54, 0.26 * node_fade), 2.0, true)
					draw_arc(sp, arc_r, -PI * 0.5, -PI * 0.5 + TAU * frac_b, 28, Color(1.0, 0.86, 0.34, 0.94 * node_fade), 2.2, true)
		# Build 401 (Packet 08): Expanding pulses & floating callouts for fort upgrades, keels & commissions
		if not _strategic_map_pulses.is_empty():
			for pl_v in _strategic_map_pulses:
				var pl: Dictionary = pl_v as Dictionary
				if str(pl["sys_id"]) != str(sid):
					continue
				var pt_n: float = clampf(float(pl["age"]) / maxf(0.1, float(pl["dur"])), 0.0, 1.0)
				var pc: Color = pl["col"] as Color
				var pa_n: float = (1.0 - pt_n) * node_fade
				draw_arc(sp, base_r + 6.0 + pt_n * 38.0, 0.0, TAU, 32, Color(pc.r, pc.g, pc.b, pa_n * 0.86), 2.2 * (1.0 - pt_n * 0.45), true)
				var p_txt: String = str(pl["text"])
				var py_off: float = -base_r - 16.0 - pt_n * 28.0
				draw_string(font_bold, sp + Vector2(-56.0, py_off), p_txt, HORIZONTAL_ALIGNMENT_CENTER, 112.0, GameSettingsType.scaled_px(10), Color(pc.r, pc.g, pc.b, pa_n))
		# Build 326 (Pass D): Covert hidden yard marker (e.g. Bolthole) — dashed amber-violet inner diamond bracket
		if (str(sid) == "bolthole" or bool(s.get("covert_yard", false))) and (sys_vis or owner_id == state.player_faction):
			var cdr: float = base_r + 9.0
			var cv_col := Color(0.86, 0.46, 0.96, 0.82 * node_fade)
			var cv_pts: Array[Vector2] = [sp + Vector2(0, -cdr), sp + Vector2(cdr, 0), sp + Vector2(0, cdr), sp + Vector2(-cdr, 0)]
			for cvi in range(4):
				draw_dashed_line(cv_pts[cvi], cv_pts[(cvi + 1) % 4], cv_col, 1.35, 4.0, false)
		if bool(s["wormhole_hub"]):
			# Build 322/324: Luminous concentric gravitic lensing rings (paused-frozen via anim_t)
			var l_rot: float = anim_t * 0.55
			draw_circle(sp, base_r + 22.0, Color(0.32, 0.90, 1.0, 0.08 * node_fade))
			draw_circle(sp, base_r + 14.0, Color(0.98, 0.86, 0.40, 0.10 * node_fade))
			draw_arc(sp, base_r + 9.0, 0.0, TAU, 28, Color(0.46, 0.96, 1.0, 0.88 * node_fade), 1.6, true)
			draw_arc(sp, base_r + 13.5, l_rot, l_rot + TAU * 0.72, 24, Color(1.0, 0.88, 0.42, 0.82 * node_fade), 1.3, true)
			draw_arc(sp, base_r + 17.5, -l_rot * 0.7, -l_rot * 0.7 + TAU * 0.58, 22, Color(0.42, 0.94, 1.0, 0.48 * node_fade), 1.0, true)
		# Build 326/329: Wormhole Lockout barrier ring on any locked hub or terminus
		if state.is_wormhole_locked(str(sid)) and state.has_wormhole_link(str(sid)):
			var lock_col := Color(1.0, 0.34, 0.28, 0.92 * node_fade)
			for li in range(6):
				var la0: float = float(li) * (TAU / 6.0) + 0.12
				draw_arc(sp, base_r + 22.5, la0, la0 + (TAU / 6.0) - 0.24, 6, lock_col, 2.2, true)
			draw_string(font_bold, sp + Vector2(-34.0, base_r + 33.0), "WH LOCKED", HORIZONTAL_ALIGNMENT_CENTER, 68.0, GameSettingsType.scaled_px(8), lock_col)
		# Build 322: Visible 0.5d wormhole transit pulse rings on active departure/arrival stars
		for wp_raw_g in state.recent_wormhole_pulses:
			if typeof(wp_raw_g) == TYPE_DICTIONARY:
				var wpd_g: Dictionary = wp_raw_g
				if str(wpd_g.get("sys_id", "")) == str(sid):
					var age_wg: float = float(state.day_float) - float(wpd_g.get("born_day", 0.0))
					if age_wg >= 0.0 and age_wg <= 1.6:
						var wfg: float = age_wg / 1.6
						draw_arc(sp, base_r + 8.0 + wfg * 34.0, 0.0, TAU, 28, Color(0.46, 0.98, 1.0, (1.0 - wfg) * 0.76 * node_fade), 2.0 * (1.0 - wfg * 0.45), true)
		if str(s.get("terrain", "open")) == "asteroid":
			var belt_r := (base_r + 11.5) * clampf(map_zoom, 0.75, 1.45)
			var rot_base := anim_t * 0.28 + float(str(sid).hash() % 360) * 0.01745
			for k in range(14):
				var ang_a := rot_base + float(k) * (TAU / 14.0)
				var rr := belt_r + (1.6 if (k % 2) == 0 else -1.4)
				var ap := sp + Vector2(cos(ang_a), sin(ang_a)) * rr
				draw_circle(ap, 1.6 if (k % 3) == 0 else 1.1, Color(0.78, 0.72, 0.60, 0.68 * node_fade))
		if owner_id == "neutral" and MinorPolitiesType.is_minor_polity(str(sid)):
			var mp_draw := MinorPolitiesType.get_polity(state, str(sid))
			var pat_f := str(mp_draw.get("patron_faction", ""))
			if pat_f != "":
				var p_col := StrategicStateType.faction_color(pat_f)
				draw_arc(sp, base_r + 8.5, 0.0, TAU, 24, Color(p_col.r, p_col.g, p_col.b, 0.90 * node_fade), 2.0)
				var pat_tag := "ALLY" if pat_f == state.player_faction else str((StrategicStateType.FACTION_DEFS.get(pat_f, {}) as Dictionary).get("short", pat_f))
				draw_string(font, sp + Vector2(-36.0, -base_r - 12.0), pat_tag, HORIZONTAL_ALIGNMENT_CENTER, 72.0, GameSettingsType.scaled_px(8), Color(p_col.r, p_col.g, p_col.b, node_fade))
			var qinfo := _minor_polity_delivery_quest_info(str(sid))
			if not qinfo.is_empty():
				var q_rdy := bool(qinfo.get("can_afford", false))
				var q_hov := (_hover_quest_charm_sid == str(sid)) or (hover_sys_id == str(sid)) or (selected_sys_id == str(sid))
				var q_pulse := 0.78 + 0.22 * sin(anim_t * 3.8)
				var q_bg := Color(0.06, 0.22, 0.16, (0.94 if q_hov else 0.88) * node_fade) if q_rdy else Color(0.18, 0.14, 0.06, (0.92 if q_hov else 0.84) * node_fade)
				var q_bd := Color(0.38, 1.0, 0.72, (1.0 if q_hov else q_pulse) * node_fade) if q_rdy else Color(0.95, 0.72, 0.30, (0.95 if q_hov else 0.78) * node_fade)
				var q_fg := Color(0.75, 1.0, 0.86, node_fade) if q_rdy else Color(1.0, 0.86, 0.55, node_fade)
				if q_hov:
					var q_txt := "★ %d %s (+%d)" % [int(qinfo.get("need", 0)), str(qinfo.get("res_short", "Spr")), int(qinfo.get("reward_inf", 35))]
					var q_fsize := GameSettingsType.scaled_px(9)
					var q_tw := font.get_string_size(q_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, q_fsize).x
					var q_w := maxf(76.0, q_tw + 14.0)
					var q_h := maxf(18.0, float(q_fsize) + 8.0)
					var q_rect := Rect2(sp.x - q_w * 0.5, sp.y - base_r - 28.0 - q_h * 0.5, q_w, q_h)
					_quest_charm_rects[str(sid)] = q_rect
					draw_rect(q_rect, q_bg, true)
					draw_rect(q_rect, q_bd, false, 1.6)
					draw_string(font, Vector2(q_rect.position.x, q_rect.position.y + q_h * 0.5 + float(q_fsize) * 0.36), q_txt, HORIZONTAL_ALIGNMENT_CENTER, q_w, q_fsize, q_fg)
				else:
					# Compact tucked star badge so floating pills never cover neighboring stars
					var qb_sz: float = 15.0
					var qb_r := Rect2(sp.x - base_r - qb_sz - 1.0, sp.y - base_r - qb_sz * 0.65, qb_sz, qb_sz)
					_quest_charm_rects[str(sid)] = qb_r
					draw_rect(qb_r, q_bg, true)
					draw_rect(qb_r, q_bd, false, 1.1)
					draw_string(font_bold, Vector2(qb_r.position.x, qb_r.end.y - 3.0), "★", HORIZONTAL_ALIGNMENT_CENTER, qb_sz, 9, q_fg)
		if not fp_d.is_empty() and str(fp_d.get("system_id", "")) == str(sid):
			var fp_txt := "⚡ %s (%dd)" % [str(fp_d.get("short_title", "Flashpoint")), ceili(float(fp_d.get("days_left", 0.0)))]
			var fp_fsize := GameSettingsType.scaled_px(9)
			var fp_tw := font.get_string_size(fp_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fp_fsize).x
			var fp_w := maxf(96.0, fp_tw + 16.0)
			var fp_h := maxf(19.0, float(fp_fsize) + 8.0)
			var fp_y_off := (-base_r - 58.0) if _quest_charm_rects.has(str(sid)) else (-base_r - 28.0)
			var fp_rect := Rect2(sp.x - fp_w * 0.5, sp.y + fp_y_off - fp_h * 0.5, fp_w, fp_h)
			_flashpoint_charm_rect = fp_rect
			var fp_pulse := 0.72 + 0.28 * sin(anim_t * 5.0)
			var fp_bg := Color(0.05, 0.19, 0.26, 0.96 if _hover_flashpoint_charm else 0.90)
			var fp_bd := Color(0.45, 0.96, 1.0, 1.0 if _hover_flashpoint_charm else fp_pulse)
			var fp_fg := Color(0.92, 0.98, 1.0)
			draw_rect(fp_rect, fp_bg, true)
			draw_rect(fp_rect, fp_bd, false, 2.0 if _hover_flashpoint_charm else 1.4)
			draw_string(font, Vector2(fp_rect.position.x, fp_rect.position.y + fp_h * 0.5 + float(fp_fsize) * 0.36), fp_txt, HORIZONTAL_ALIGNMENT_CENTER, fp_w, fp_fsize, fp_fg)
		var f_rem_g := float(s.get("sensor_fouled_days", 0.0))
		if f_rem_g > 0.01:
			var f_pulse := 0.55 + 0.35 * sin(anim_t * 5.0)
			var f_col := Color(0.98, 0.45, 0.90, f_pulse)
			draw_arc(sp, base_r + 14.0, 0.0, TAU, 24, f_col, 2.0)
			draw_string(font, sp + Vector2(-42.0, -base_r - 20.0), "SPOOF %.0fd" % ceilf(f_rem_g), HORIZONTAL_ALIGNMENT_CENTER, 84.0, GameSettingsType.scaled_px(9), Color(1.0, 0.54, 0.94, 0.98))
		var own_s_g: String = str(s.get("owner", ""))
		var h_by_g: String = str(s.get("sensor_hacked_by", ""))
		if h_by_g == state.player_faction and float(s.get("sensor_hack_days_left", 0.0)) > 0.01:
			var h_col := Color(0.38, 0.95, 1.0, 0.65 + 0.25 * sin(anim_t * 4.0))
			draw_arc(sp, base_r + 16.0, 0.0, TAU, 24, h_col, 2.0)
			draw_string(font, sp + Vector2(-46.0, -base_r - 32.0), "NET HACKED", HORIZONTAL_ALIGNMENT_CENTER, 92.0, GameSettingsType.scaled_px(9), Color(0.45, 0.98, 1.0, 0.96))
		elif own_s_g == state.player_faction and h_by_g != "" and bool(s.get("sensor_hack_detected", false)):
			var b_col := Color(1.0, 0.30, 0.34, 0.55 + 0.40 * sin(anim_t * 6.0))
			draw_arc(sp, base_r + 16.0, 0.0, TAU, 24, b_col, 2.4)
			draw_string(font, sp + Vector2(-46.0, -base_r - 32.0), "NET BREACH!", HORIZONTAL_ALIGNMENT_CENTER, 92.0, GameSettingsType.scaled_px(9), Color(1.0, 0.42, 0.42, 0.98))
		if own_s_g == state.player_faction and bool(s.get("sensor_gravitic_pulse", false)):
			draw_arc(sp, base_r + 10.0, 0.0, TAU, 20, Color(0.36, 0.96, 0.80, 0.55), 1.4)
		if OniSystemType.has_recon_beacon(state, state.player_faction, str(sid)):
			var rb_pulse: float = 0.50 + 0.35 * sin(anim_t * 3.8)
			draw_arc(sp, base_r + 12.5, 0.0, TAU, 22, Color(0.45, 0.92, 1.0, rb_pulse), 1.6)
			draw_string(font, sp + Vector2(-28.0, base_r + 22.0), "RECON", HORIZONTAL_ALIGNMENT_CENTER, 56.0, GameSettingsType.scaled_px(8), Color(0.55, 0.96, 1.0, 0.90))
		var blk_s := str(s.get("blockaded_by", ""))
		var sg_d: Dictionary = s.get("siege", {})
		if not sg_d.is_empty():
			var sg_frac := clampf(float(sg_d.get("days_done", 0.0)) / maxf(1.0, float(sg_d.get("days_total", 45.0))), 0.02, 1.0)
			var sg_col := Color(1.0, 0.68, 0.25, 0.88) if bool(sg_d.get("paused", false)) else Color(1.0, 0.34, 0.28, 0.96)
			draw_arc(sp, base_r + 12.0, -PI * 0.5, -PI * 0.5 + TAU * sg_frac, 26, sg_col, 2.8)
			draw_string(font, sp + Vector2(-42.0, -base_r - 14.0), "SIEGE %d%%" % roundi(sg_frac * 100.0), HORIZONTAL_ALIGNMENT_CENTER, 84.0, GameSettingsType.scaled_px(9), sg_col)
		elif blk_s != "":
			var b_pulse := 0.60 + 0.40 * sin(anim_t * 5.0)
			var b_col := Color(1.0, 0.42, 0.28, 0.92 * b_pulse)
			draw_arc(sp, base_r + 11.0, 0.0, TAU, 22, b_col, 2.0)
			draw_string(font, sp + Vector2(-44.0, -base_r - 13.0), "BLOCKADED", HORIZONTAL_ALIGNMENT_CENTER, 88.0, GameSettingsType.scaled_px(9), b_col)
		if state.claim_projects.has(str(sid)):
			var cp: Dictionary = state.claim_projects[str(sid)]
			var c_frac := clampf(float(cp["days_done"]) / maxf(1.0, float(cp["days_total"])), 0.02, 1.0)
			var c_col := Color(1.0, 0.65, 0.25, 0.92) if bool(cp.get("paused", false)) else Color(0.40, 1.0, 0.82, 0.95)
			draw_arc(sp, base_r + 10.5, -PI * 0.5, -PI * 0.5 + TAU * c_frac, 24, c_col, 2.4)
			draw_string(font, sp + Vector2(-36.0, -base_r - 12.0), "CLAIM %d%%" % roundi(c_frac * 100.0), HORIZONTAL_ALIGNMENT_CENTER, 72.0, GameSettingsType.scaled_px(9), c_col)
		if MonopoleSystemType.has_active_deposit(state, str(sid)):
			var m_dep_map: Dictionary = MonopoleSystemType.get_deposit(state, str(sid))
			var m_prog_m: float = float(m_dep_map.get("progress_days", 0.0))
			var m_req_m: float = maxf(1.0, float(m_dep_map.get("required_days", MonopoleSystemType.HARVEST_DAYS)))
			var m_pulse: float = 0.72 + 0.28 * sin(anim_t * 3.4)
			var m_col := Color(0.45, 0.96, 1.0, 0.95) if m_prog_m > 0.01 else Color(1.0, 0.88, 0.35, 0.90 * m_pulse)
			var d_pt := sp + Vector2(base_r + 7.5, -base_r - 2.0)
			var d_r: float = 4.2
			var diamond := PackedVector2Array([d_pt + Vector2(0, -d_r), d_pt + Vector2(d_r, 0), d_pt + Vector2(0, d_r), d_pt + Vector2(-d_r, 0)])
			draw_colored_polygon(diamond, m_col)
			if m_prog_m > 0.01:
				var m_frac: float = clampf(m_prog_m / m_req_m, 0.02, 1.0)
				draw_arc(sp, base_r + 12.5, -PI * 0.5, -PI * 0.5 + TAU * m_frac, 24, m_col, 2.2)
				draw_string(font, sp + Vector2(-40.0, -base_r - 22.0), "MONO %d%%" % roundi(m_frac * 100.0), HORIZONTAL_ALIGNMENT_CENTER, 80.0, GameSettingsType.scaled_px(8), m_col)
			else:
				draw_string(font, sp + Vector2(-40.0, -base_r - 22.0), "MONOPOLE", HORIZONTAL_ALIGNMENT_CENTER, 80.0, GameSettingsType.scaled_px(8), m_col)
		if bool(s.get("pirate_base_alive", false)) and bool(s.get("den_discovered", false)):
			var p_pulse := 0.65 + 0.35 * sin(anim_t * 4.5)
			var pr := base_r + 7.5 + 2.0 * sin(anim_t * 4.5)
			var pcol := Color(1.0, 0.32, 0.86, 0.95 * p_pulse)
			draw_arc(sp, pr, 0.0, TAU, 20, pcol, 2.0)
			draw_line(sp + Vector2(-pr - 3.0, 0.0), sp + Vector2(-pr + 3.0, 0.0), pcol, 1.5)
			draw_line(sp + Vector2(pr - 3.0, 0.0), sp + Vector2(pr + 3.0, 0.0), pcol, 1.5)
			draw_string(font, sp + Vector2(-42.0, -base_r - 12.0), "PIRATE BASE", HORIZONTAL_ALIGNMENT_CENTER, 84.0, GameSettingsType.scaled_px(9), Color(1.0, 0.48, 0.92, 0.95))
		elif PirateOpsType.is_hunt_candidate(state, str(sid)):
			var h_pulse: float = 0.60 + 0.40 * sin(anim_t * 3.8)
			var hr: float = base_r + 9.0 + 1.8 * sin(anim_t * 3.8)
			var hcol := Color(1.0, 0.72, 0.24, 0.90 * h_pulse)
			for seg_h in range(8):
				var ha0: float = float(seg_h) * (TAU / 8.0) + anim_t * 0.45
				draw_arc(sp, hr, ha0, ha0 + (TAU / 16.0), 4, hcol, 1.8)
			draw_string(font, sp + Vector2(-46.0, -base_r - 13.0), "DEN SUSPECT ?", HORIZONTAL_ALIGNMENT_CENTER, 92.0, GameSettingsType.scaled_px(9), Color(1.0, 0.80, 0.36, 0.95))
		var lbl_raw := str(s["name"])
		if is_frontier:
			var lbl_u := lbl_raw.to_upper()
			var lbl_sz: int = GameSettingsType.scaled_px(11)
			var sub_sz: int = GameSettingsType.scaled_px(8)
			var sub_tag := ""
			if not (s.get("siege", {}) as Dictionary).is_empty() or str(s.get("blockaded_by", "")) != "":
				sub_tag = "// CONTESTED"
			elif bool(s.get("wormhole_hub", false)):
				sub_tag = "// TERMINUS"
			elif bool(s.get("shipyard", false)):
				sub_tag = "// SHIPYARD"
			elif owner_id == "neutral":
				sub_tag = "// NEUTRAL"
			elif owner_id != "":
				sub_tag = "// %s" % str((StrategicStateType.FACTION_DEFS.get(owner_id, {}) as Dictionary).get("short", owner_id.to_upper()))
			var tw_u: float = font_bold.get_string_size(lbl_u, HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz).x
			var tw_s: float = font.get_string_size(sub_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_sz).x if (sub_tag != "" and map_zoom >= 0.65) else 0.0
			var box_w: float = maxf(tw_u, tw_s) + 4.0
			var box_h: float = float(lbl_sz) + (float(sub_sz) + 4.0 if tw_s > 0.0 else 3.0)
			# Build 324: Hover/selection-independent priority so neighboring star labels never jump on hover
			var prio: int = 8 if bool(s.get("wormhole_hub", false)) else (6 if bool(s.get("shipyard", false)) else (4 if owner_id != "" else 2))
			declutter_items.append({
				"id": str(sid),
				"anchor": sp,
				"r": base_r,
				"w": box_w,
				"h": box_h,
				"priority": prio,
				"obs_idx": obs_idx,
			})
			pending_labels[str(sid)] = {
				"sp": sp,
				"r": base_r,
				"col": col,
				"lbl_u": lbl_u,
				"lbl_sz": lbl_sz,
				"sub_tag": sub_tag if (sub_tag != "" and map_zoom >= 0.65) else "",
				"sub_sz": sub_sz,
				"sys_vis": sys_vis,
				"fade": node_fade,
			}
		else:
			var lbl_sz_o: int = GameSettingsType.scaled_px(11)
			var tw_o: float = font.get_string_size(lbl_raw, HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz_o).x
			var plate_w: float = tw_o + 10.0
			var plate_h: float = float(lbl_sz_o) + 5.0
			var plate_r := Rect2(sp.x - plate_w * 0.5, sp.y + base_r + 3.0, plate_w, plate_h)
			draw_rect(plate_r, Color(0.018, 0.045, 0.068, 0.78), true)
			draw_line(plate_r.position, Vector2(plate_r.end.x, plate_r.position.y), Color(col.r, col.g, col.b, 0.42 if sys_vis else 0.20), 1.0)
			draw_string(font, Vector2(plate_r.position.x, plate_r.position.y + float(lbl_sz_o) + 1.0), lbl_raw, HORIZONTAL_ALIGNMENT_CENTER, plate_w, lbl_sz_o, Color(0.92, 0.96, 1.0, 0.94 if sys_vis else 0.58))
	# Draw de-cluttered Frontier star labels with subtle leader lines when displaced
	if is_frontier and not declutter_items.is_empty():
		var placed_lbls: Dictionary = GalaxyMapGeometryType.declutter_screen_labels(declutter_items, star_obstacles, size, 5.0)
		for pl_sid in placed_lbls.keys():
			var pl_d: Dictionary = placed_lbls[pl_sid] as Dictionary
			var p_info: Dictionary = pending_labels[pl_sid] as Dictionary
			var rect_l: Rect2 = pl_d["rect"] as Rect2
			var sp_l: Vector2 = p_info["sp"] as Vector2
			var l_fade: float = float(p_info["fade"])
			var l_vis: bool = bool(p_info["sys_vis"])
			var l_col: Color = p_info["col"] as Color
			var r_val_l: float = float(p_info["r"])
			if str(pl_sid) == "manticore" and rect_l.position.x >= sp_l.x - 4.0 and absf(rect_l.position.y - sp_l.y) < r_val_l + 24.0:
				rect_l.position.y = sp_l.y + r_val_l + 22.0
				rect_l.position.x = sp_l.x - rect_l.size.x * 0.5
			if bool(pl_d.get("displaced", false)):
				var edge_p := Vector2(clampf(sp_l.x, rect_l.position.x, rect_l.end.x), clampf(sp_l.y, rect_l.position.y, rect_l.end.y))
				draw_line(sp_l, edge_p, Color(l_col.r, l_col.g, l_col.b, 0.34 * l_fade), 1.0, true)
			var l_sz_d: int = int(p_info["lbl_sz"])
			draw_string(font_bold, Vector2(rect_l.position.x + 1.0, rect_l.position.y + float(l_sz_d)), str(p_info["lbl_u"]), HORIZONTAL_ALIGNMENT_LEFT, -1, l_sz_d, Color(0.90, 0.96, 0.98, (0.96 if l_vis else 0.60) * l_fade))
			var st_d: String = str(p_info["sub_tag"])
			if st_d != "":
				var s_sz_d: int = int(p_info["sub_sz"])
				draw_string(font, Vector2(rect_l.position.x + 1.0, rect_l.position.y + float(l_sz_d) + float(s_sz_d) + 2.0), st_d, HORIZONTAL_ALIGNMENT_LEFT, -1, s_sz_d, Color(0.58, 0.72, 0.76, (0.78 if l_vis else 0.44) * l_fade))
	# Build 112/129: Autonomous Civilian Traders & Frontier Prospectors (FoW-filtered)
	for civ_item in state.civilian_ships:
		if typeof(civ_item) != TYPE_DICTIONARY:
			continue
		var cd: Dictionary = civ_item
		if not FogOfWarType.is_civilian_visible_galaxy(state, state.player_faction, cd):
			continue
		var cp_sc := _world_to_screen(Vector2(cd.get("world_pos", Vector2.ZERO)))
		var civ_k := str(cd.get("kind", "trader"))
		var is_prosp := (civ_k == "prospector")
		var is_col := (civ_k == "colony")
		var c_col := Color(0.38, 0.95, 0.88, 0.88) if is_prosp else (Color(0.55, 1.0, 0.45, 0.94) if is_col else Color(1.0, 0.78, 0.34, 0.82))
		var cr := 4.3 if is_col else (3.6 if is_prosp else 3.1)
		var c_poly := PackedVector2Array([cp_sc + Vector2(0, -cr), cp_sc + Vector2(cr, 0), cp_sc + Vector2(0, cr), cp_sc + Vector2(-cr, 0)])
		draw_colored_polygon(c_poly, c_col)
		if is_col:
			draw_arc(cp_sc, cr + 2.4, 0.0, TAU, 14, Color(0.55, 1.0, 0.45, 0.52), 1.1)
		if is_prosp and float(cd.get("survey_days", 0.0)) > 0.0:
			var sr_r := 6.0 + 4.5 * fmod(anim_t * 0.9, 1.0)
			draw_arc(cp_sc, sr_r, 0.0, TAU, 14, Color(0.38, 0.95, 0.88, 0.55), 1.2)
	# Build 112/129: Physical Military Logistics Convoys (FoW-filtered)
	for cid in state.convoys.keys():
		var cnv: Dictionary = state.convoys[cid]
		var cp_s := _world_to_screen(Vector2(cnv.get("world_pos", Vector2.ZERO)))
		if not cull_r.has_point(cp_s):
			continue
		if not FogOfWarType.is_convoy_visible_galaxy(state, state.player_faction, cnv):
			continue
		var c_fac := str(cnv.get("faction", ""))
		var c_col := StrategicStateType.faction_color(c_fac)
		if str(cnv.get("transit_to", "")) == "":
			cp_s += Vector2(0.0, 14.0)
		if c_fac == state.player_faction and str(cnv.get("target_sys_id", "")) != "" and state.systems.has(str(cnv["target_sys_id"])):
			var dst_p := _world_to_screen(Vector2((state.systems[str(cnv["target_sys_id"])] as Dictionary)["pos"]))
			draw_dashed_line(cp_s, dst_p, Color(c_col.r, c_col.g, c_col.b, 0.38), 1.4, 5.0, false)
		var is_load_c := str(cnv.get("status", "transit")) == "loading"
		var is_pax_c := bool(cnv.get("is_pax", false))
		var is_cour_c := bool(cnv.get("is_courier", false))
		var pax_col := Color(0.35, 0.96, 1.0)
		var cour_col := Color(0.42, 1.0, 0.70)
		var badge_col := cour_col if is_cour_c else (Color(1.0, 0.85, 0.36) if is_load_c else (pax_col if is_pax_c else c_col))
		var tag_txt := "COUR" if is_cour_c else (("PAX·L" if is_pax_c else "LOAD") if is_load_c else ("PAX" if is_pax_c else "CNV"))
		if is_cour_c:
			var c_dart := PackedVector2Array([cp_s + Vector2(0.0, -6.0), cp_s + Vector2(5.2, 4.8), cp_s + Vector2(0.0, 1.8), cp_s + Vector2(-5.2, 4.8)])
			draw_colored_polygon(c_dart, Color(0.05, 0.16, 0.12, 0.95))
			var c_ring := PackedVector2Array([cp_s + Vector2(0.0, -6.0), cp_s + Vector2(5.2, 4.8), cp_s + Vector2(0.0, 1.8), cp_s + Vector2(-5.2, 4.8), cp_s + Vector2(0.0, -6.0)])
			draw_polyline(c_ring, badge_col, 1.8)
		elif is_pax_c:
			var p_tri := PackedVector2Array([cp_s + Vector2(0.0, -5.5), cp_s + Vector2(5.5, 0.0), cp_s + Vector2(0.0, 5.5), cp_s + Vector2(-5.5, 0.0)])
			draw_colored_polygon(p_tri, Color(0.05, 0.14, 0.20, 0.95))
			var p_ring := PackedVector2Array([cp_s + Vector2(0.0, -5.5), cp_s + Vector2(5.5, 0.0), cp_s + Vector2(0.0, 5.5), cp_s + Vector2(-5.5, 0.0), cp_s + Vector2(0.0, -5.5)])
			draw_polyline(p_ring, badge_col, 1.8)
		else:
			var box_r := Rect2(cp_s - Vector2(4.5, 4.5), Vector2(9.0, 9.0))
			draw_rect(box_r, Color(0.05, 0.08, 0.14, 0.92), true)
			draw_rect(box_r, badge_col, false, 1.8)
		draw_string(font, cp_s + Vector2(7.0, 3.0), tag_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, GameSettingsType.scaled_px(8), badge_col)
	# Build 113: Active ONI Naval Prep Quest target reticles on the Star Map
	var oni_d := OniSystemType.ensure_oni(state)
	for op_i in (oni_d["staged_ops"] as Array):
		var op_d: Dictionary = op_i
		if str(op_d.get("status", "staged")) == "executing" or bool(op_d.get("quest_completed", false)) or bool(op_d.get("quest_expired", false)):
			continue
		var q_sid := str(op_d.get("quest_sys_id", ""))
		if q_sid != "" and state.systems.has(q_sid):
			var qsp := _world_to_screen(Vector2((state.systems[q_sid] as Dictionary)["pos"]))
			var qr := 15.0 + 3.0 * sin(anim_t * 5.0)
			var qcol := Color(0.78, 0.52, 1.0, 0.92)
			draw_arc(qsp, qr, 0.0, TAU, 24, qcol, 1.8)
			draw_string(font, qsp + Vector2(-42.0, -qr - 5.0), "ONI QUEST", HORIZONTAL_ALIGNMENT_CENTER, 84.0, GameSettingsType.scaled_px(9), qcol)
	# Build 184: Active "Investigate System" gravitic sweep rings on target stars
	for fid_swp in state.fleets.keys():
		var flt_swp: Dictionary = state.fleets[fid_swp]
		if str(flt_swp.get("faction", "")) != state.player_faction or not PatrolOpsType.is_investigating(flt_swp):
			continue
		var inv_swp: Dictionary = flt_swp["investigate"] as Dictionary
		var t_sid_swp: String = str(inv_swp.get("target_sys_id", ""))
		if t_sid_swp != "" and state.systems.has(t_sid_swp):
			var swp_sp := _world_to_screen(Vector2((state.systems[t_sid_swp] as Dictionary)["pos"]))
			if str(inv_swp.get("phase", "")) == "sweeping":
				var swp_frac: float = clampf(float(inv_swp.get("days_done", 0.0)) / maxf(1.0, float(inv_swp.get("days_total", 8.0))), 0.0, 1.0)
				var ping_r: float = 14.0 + 11.0 * fmod(anim_t * 0.85, 1.0)
				var swp_col := Color(0.35, 0.98, 1.0, 0.92)
				draw_arc(swp_sp, 17.5, -PI * 0.5, -PI * 0.5 + TAU * swp_frac, 26, Color(1.0, 0.88, 0.36, 0.95), 2.2)
				draw_arc(swp_sp, ping_r, 0.0, TAU, 24, Color(swp_col.r, swp_col.g, swp_col.b, 0.55 * (1.0 - fmod(anim_t * 0.85, 1.0))), 1.5)
				draw_string(font_bold, swp_sp + Vector2(-46.0, -25.0), "SWEEP %d%%" % roundi(swp_frac * 100.0), HORIZONTAL_ALIGNMENT_CENTER, 92.0, GameSettingsType.scaled_px(9), swp_col)
			else:
				var tgt_r: float = 15.0 + 2.5 * sin(anim_t * 4.0)
				draw_arc(swp_sp, tgt_r, 0.0, TAU, 22, Color(1.0, 0.86, 0.38, 0.78), 1.5)
				draw_string(font, swp_sp + Vector2(-46.0, -24.0), "SWEEP TGT", HORIZONTAL_ALIGNMENT_CENTER, 92.0, GameSettingsType.scaled_px(8), Color(1.0, 0.86, 0.38, 0.88))
	# Build 216: Pending incoming radio/courier order lookup for destination fleet badges
	var pending_comms_by_fleet: Dictionary = {}
	var p_rad_list: Array = oni_d.get("pending_radio_orders", []) as Array
	for ro_item in p_rad_list:
		if typeof(ro_item) != TYPE_DICTIONARY:
			continue
		var rod: Dictionary = ro_item
		if str(rod.get("faction", "")) == state.player_faction:
			var rfid: String = str(rod.get("fleet_id", ""))
			if rfid != "":
				pending_comms_by_fleet[rfid] = {"kind": "radio", "days": float(rod.get("days_left", 0.1)), "pursuing": bool(rod.get("pursuing", false))}
	var p_cour_list: Array = oni_d.get("pending_couriers", []) as Array
	for cr_item in p_cour_list:
		if typeof(cr_item) != TYPE_DICTIONARY:
			continue
		var crd: Dictionary = cr_item
		if str(crd.get("faction", "")) == state.player_faction:
			var cfid: String = str(crd.get("fleet_id", ""))
			if cfid != "" and not pending_comms_by_fleet.has(cfid):
				pending_comms_by_fleet[cfid] = {"kind": "courier", "days": float(crd.get("days_left", 0.1)), "pursuing": false}
	# Fleets (orbiting & in transit)
	for fid in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid]
		if (flt["ships"] as Array).is_empty():
			continue
		if not FogOfWarType.is_fleet_visible_galaxy(state, state.player_faction, flt):
			continue
		var fcol := StrategicStateType.faction_color(str(flt["faction"]))
		var fp := _fleet_screen_pos(flt)
		var ang := -PI / 2.0
		if str(flt["transit_to"]) != "":
			var dst_s := _world_to_screen(Vector2((state.systems[str(flt["transit_to"])] as Dictionary)["pos"]))
			ang = (dst_s - fp).angle()
		var fwd := Vector2.from_angle(ang)
		var perp := fwd.rotated(PI / 2.0)
		var tri := PackedVector2Array([fp + fwd * 8.0, fp - fwd * 5.5 + perp * 5.0, fp - fwd * 2.5, fp - fwd * 5.5 - perp * 5.0])
		draw_colored_polygon(tri, fcol)
		# Build 416 (Packet 17): Crimson Nemesis diamond badge on hostile fleets commanded by an active Nemesis
		var flt_adm_raw = flt.get("admiral", {})
		var flt_adm: Dictionary = flt_adm_raw as Dictionary if typeof(flt_adm_raw) == TYPE_DICTIONARY else {}
		if bool(flt_adm.get("is_nemesis", false)) and str(flt.get("faction", "")) != state.player_faction:
			var nem_col := Color(1.0, 0.24, 0.26, 0.96)
			var nr_d := 10.5
			var n_dia := PackedVector2Array([
				fp + Vector2(0.0, -nr_d),
				fp + Vector2(nr_d, 0.0),
				fp + Vector2(0.0, nr_d),
				fp + Vector2(-nr_d, 0.0),
				fp + Vector2(0.0, -nr_d),
			])
			draw_polyline(n_dia, nem_col, 2.0)
			draw_string(ThemeDB.fallback_font, fp + Vector2(-11.0, -13.0), "NEM", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, nem_col)
		var is_q_disg := bool(flt.get("qship_disguised", false)) and StrategicStateType.is_qship_fleet(flt)
		if is_q_disg:
			var q_col := Color(1.0, 0.80, 0.30, 0.96)
			var qr_d := 9.5
			var q_dia := PackedVector2Array([
				fp + Vector2(0.0, -qr_d),
				fp + Vector2(qr_d, 0.0),
				fp + Vector2(0.0, qr_d),
				fp + Vector2(-qr_d, 0.0),
				fp + Vector2(0.0, -qr_d),
			])
			draw_polyline(q_dia, q_col, 1.9)
		if str(fid) == selected_fleet_id:
			draw_arc(fp, 11.5, 0.0, TAU, 20, Color(1.0, 1.0, 1.0, 0.95), 1.6)
			if AutonomousDetachmentsType.is_detachment(flt):
				var par_fid: String = str((flt["detachment"] as Dictionary).get("parent_fleet_id", ""))
				if par_fid != "" and state.fleets.has(par_fid):
					var par_sp: Vector2 = _fleet_screen_pos(state.fleets[par_fid] as Dictionary)
					draw_dashed_line(fp, par_sp, Color(0.42, 0.96, 0.88, 0.65), 1.4, 5.0)
		elif str(fid) == hover_fleet_id:
			draw_arc(fp, 12.5, 0.0, TAU, 20, Color(0.55, 0.96, 1.0, 0.94), 1.5)
			var h_tag := "%s (%d)" % [str(flt.get("name", "Fleet")), (flt["ships"] as Array).size()]
			var h_y := -28.0 if pending_comms_by_fleet.has(str(fid)) else -16.0
			draw_string(font_bold, fp + Vector2(-40.0, h_y), h_tag, HORIZONTAL_ALIGNMENT_CENTER, 120.0, GameSettingsType.scaled_px(10), Color(0.88, 0.98, 1.0, 0.98))
		elif str(flt.get("sync_op_id", "")) != "" or sync_selected_ids.has(str(fid)):
			draw_arc(fp, 12.0, 0.0, TAU, 20, Color(1.0, 0.88, 0.38, 0.90), 1.5)
		if pending_comms_by_fleet.has(str(fid)):
			var pc: Dictionary = pending_comms_by_fleet[str(fid)]
			var is_rad: bool = (str(pc.get("kind", "radio")) == "radio")
			var pc_col: Color = Color(0.32, 0.94, 1.0, 0.95) if is_rad else Color(0.98, 0.86, 0.42, 0.95)
			var pc_pulse: float = 0.5 + 0.5 * sin(anim_t * 6.5)
			draw_arc(fp, 14.0 + pc_pulse * 4.5, 0.0, TAU, 24, Color(pc_col.r, pc_col.g, pc_col.b, 0.35 + 0.55 * (1.0 - pc_pulse)), 1.6)
			var inb_fmt: String = "⇣ ORDERS INBOUND (%.1fd)" if is_rad else "⇣ COURIER INBOUND (%.1fd)"
			var inb_lbl: String = inb_fmt % maxf(0.1, float(pc.get("days", 0.1)))
			draw_string(font_bold, fp + Vector2(-72.0, -16.0), inb_lbl, HORIZONTAL_ALIGNMENT_CENTER, 144.0, GameSettingsType.scaled_px(9), pc_col)
		if is_q_disg:
			draw_string(font, fp + Vector2(11.0, 4.0), "%d Q-MERCH" % (flt["ships"] as Array).size(), HORIZONTAL_ALIGNMENT_LEFT, -1, GameSettingsType.scaled_px(9), Color(1.0, 0.82, 0.34, 0.98))
		else:
			var m_tag := ""
			if str(flt.get("faction", "")) == state.player_faction:
				if AutonomousDetachmentsType.is_detachment(flt):
					m_tag = " DET"
				elif PatrolOpsType.is_investigating(flt):
					m_tag = " SWP"
				elif PatrolOpsType.is_patrolling(flt):
					m_tag = " PAT"
			var f_pill_txt := "%d%s" % [(flt["ships"] as Array).size(), m_tag]
			if is_frontier:
				var pill_sz: int = GameSettingsType.scaled_px(9)
				var pw: float = font_bold.get_string_size(f_pill_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, pill_sz).x + 10.0
				var pr_f := Rect2(fp.x + 10.0, fp.y - 7.0, pw, 14.0)
				draw_rect(pr_f, Color(0.022, 0.056, 0.078, 0.90), true)
				draw_rect(pr_f, Color(fcol.r, fcol.g, fcol.b, 0.68), false, 1.0)
				draw_string(font_bold, Vector2(pr_f.position.x, pr_f.position.y + 10.5), f_pill_txt, HORIZONTAL_ALIGNMENT_CENTER, pw, pill_sz, Color(0.90, 0.96, 0.98, 0.96))
			else:
				draw_string(font, fp + Vector2(9.0, 4.0), f_pill_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, GameSettingsType.scaled_px(10), fcol)
		# Build 270: Tier 1 Galaxy Map undercrewed badge pill for player fleets
		if str(flt.get("faction", "")) == state.player_faction:
			var fcs_m: Dictionary = BuPersType.fleet_crew_status(flt)
			if bool(fcs_m.get("undercrewed", false)):
				var cb_txt: String = str(fcs_m.get("badge", "CREW"))
				var cb_col: Color = fcs_m.get("color", Color(1.0, 0.78, 0.30)) as Color
				var cb_sz: int = GameSettingsType.scaled_px(8)
				var cb_w: float = font_bold.get_string_size(cb_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, cb_sz).x + 8.0
				var cb_r := Rect2(fp.x + 10.0, fp.y + 9.0, cb_w, 12.5)
				var cb_alpha: float = (0.78 + 0.22 * sin(anim_t * 5.2)) if str(fcs_m.get("severity", "")) == "crit" else 0.94
				draw_rect(cb_r, Color(0.08, 0.03, 0.03, 0.92), true)
				draw_rect(cb_r, Color(cb_col.r, cb_col.g, cb_col.b, cb_alpha), false, 1.1)
				draw_string(font_bold, Vector2(cb_r.position.x, cb_r.position.y + 9.5), cb_txt, HORIZONTAL_ALIGNMENT_CENTER, cb_w, cb_sz, Color(cb_col.r, cb_col.g, cb_col.b, cb_alpha))
	# Build 265 tweak: Clean, uncluttered Last-Known Fleet Sighting (LKS) diamond badge per system (full details in System panel on click)
	var lks_dict: Dictionary = oni_d.get("fleet_sightings", {}) as Dictionary
	var lks_max_age: float = OniSystemType.sighting_max_age_days(state)
	var lks_best_by_sys: Dictionary = {}
	for lfid_raw in lks_dict.keys():
		var lfid: String = str(lfid_raw)
		if not state.fleets.has(lfid):
			continue
		var lflt: Dictionary = state.fleets[lfid]
		if FogOfWarType.is_fleet_visible_galaxy(state, state.player_faction, lflt):
			continue
		var lrec: Dictionary = lks_dict[lfid] as Dictionary
		var lsid: String = str(lrec.get("sys_id", ""))
		if lsid == "" or not state.systems.has(lsid):
			continue
		var age_f: float = maxf(0.0, float(state.day_float) - float(lrec.get("last_seen_day", 0.0)))
		if age_f > lks_max_age:
			continue
		if not lks_best_by_sys.has(lsid) or age_f < float((lks_best_by_sys[lsid] as Dictionary)["age"]):
			lks_best_by_sys[lsid] = {"faction": str(lrec.get("faction", "")), "age": age_f}
	for lsid_k in lks_best_by_sys.keys():
		var lsid_s: String = str(lsid_k)
		var linfo: Dictionary = lks_best_by_sys[lsid_s] as Dictionary
		var age_b: float = float(linfo["age"])
		var alpha_b: float = clampf(1.0 - (age_b / maxf(1.0, lks_max_age)) * 0.50, 0.45, 0.95)
		var sp_g: Vector2 = _world_to_screen(Vector2((state.systems[lsid_s] as Dictionary)["pos"])) + Vector2(-20.0, -10.0)
		var lcol: Color = StrategicStateType.faction_color(str(linfo["faction"])).lightened(0.20)
		lcol.a = alpha_b
		var dia_fill := PackedVector2Array([sp_g + Vector2(0.0, -6.5), sp_g + Vector2(6.5, 0.0), sp_g + Vector2(0.0, 6.5), sp_g + Vector2(-6.5, 0.0)])
		var dia_out := PackedVector2Array([sp_g + Vector2(0.0, -6.5), sp_g + Vector2(6.5, 0.0), sp_g + Vector2(0.0, 6.5), sp_g + Vector2(-6.5, 0.0), sp_g + Vector2(0.0, -6.5)])
		draw_colored_polygon(dia_fill, Color(0.03, 0.05, 0.09, 0.92 * alpha_b))
		draw_polyline(dia_out, lcol, 1.8)
		draw_string(font_bold, sp_g + Vector2(-3.0, 3.5), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, GameSettingsType.scaled_px(9), lcol)
	# Build 203: Physical Messenger Boats moving on the 4X Galaxy Map
	var pending_couriers: Array = oni_d.get("pending_couriers", []) as Array
	for cr_v in pending_couriers:
		var cr: Dictionary = cr_v as Dictionary
		var cr_fac: String = str(cr.get("faction", ""))
		var cur_s: String = str(cr.get("cur_sys_id", ""))
		var nxt_s: String = str(cr.get("next_sys_id", ""))
		var cr_vis: bool = (cr_fac == state.player_faction)
		if not cr_vis:
			var v_cur: Dictionary = vis_by_sys.get(cur_s, {}) as Dictionary
			var v_nxt: Dictionary = vis_by_sys.get(nxt_s, {}) as Dictionary
			cr_vis = bool(v_cur.get("visible", false)) or bool(v_nxt.get("visible", false))
		if not cr_vis:
			continue
		var cr_wp: Vector2 = Vector2(cr.get("world_pos", Vector2.ZERO))
		var cr_sp: Vector2 = _world_to_screen(cr_wp)
		var cr_col: Color = Color(0.98, 0.86, 0.42, 0.96) if cr_fac == state.player_faction else Color(1.0, 0.48, 0.36, 0.96)
		var tgt_s: String = str(cr.get("target_sys_id", ""))
		if state.systems.has(tgt_s):
			var tgt_sp: Vector2 = _world_to_screen(Vector2((state.systems[tgt_s] as Dictionary)["pos"]))
			draw_dashed_line(cr_sp, tgt_sp, Color(cr_col.r, cr_col.g, cr_col.b, 0.40), 1.2, 5.0)
		var dir_v: Vector2 = Vector2.RIGHT
		if state.systems.has(nxt_s):
			var nxt_sp: Vector2 = _world_to_screen(Vector2((state.systems[nxt_s] as Dictionary)["pos"]))
			if nxt_sp.distance_to(cr_sp) > 1.0:
				dir_v = (nxt_sp - cr_sp).normalized()
		var perp_v: Vector2 = Vector2(-dir_v.y, dir_v.x)
		var dart_pts := PackedVector2Array([
			cr_sp + dir_v * 7.5,
			cr_sp - dir_v * 4.5 + perp_v * 4.2,
			cr_sp - dir_v * 2.0,
			cr_sp - dir_v * 4.5 - perp_v * 4.2
		])
		draw_colored_polygon(dart_pts, cr_col)
		draw_string(font, cr_sp + Vector2(8.0, 3.0), "COURIER", HORIZONTAL_ALIGNMENT_LEFT, -1, GameSettingsType.scaled_px(9), cr_col)
	# Build 216: Hop-by-hop Radio Relay Signals moving along star-system sensor relays
	var sig_pulse: float = 0.5 + 0.5 * sin(anim_t * 8.0)
	for ro_v in p_rad_list:
		if typeof(ro_v) != TYPE_DICTIONARY:
			continue
		var ro: Dictionary = ro_v
		if str(ro.get("faction", "")) != state.player_faction:
			continue
		var r_cur_s: String = str(ro.get("cur_sys_id", ""))
		var r_nxt_s: String = str(ro.get("next_sys_id", ""))
		var r_rem_p: Array = ro.get("remaining_path", []) as Array
		var sig_wp: Vector2 = Vector2(ro.get("world_pos", Vector2.ZERO))
		var sig_sp: Vector2 = _world_to_screen(sig_wp)
		var sig_col := Color(0.32, 0.95, 1.0, 0.96)
		var relay_col := Color(0.28, 0.92, 1.0, 0.48)
		# Relay path preview from signal packet through remaining star hops
		var prev_pt: Vector2 = sig_sp
		if r_nxt_s != "" and r_nxt_s != r_cur_s and state.systems.has(r_nxt_s):
			var nxt_sp_r: Vector2 = _world_to_screen(Vector2((state.systems[r_nxt_s] as Dictionary)["pos"]))
			draw_dashed_line(prev_pt, nxt_sp_r, relay_col, 1.6, 6.0)
			prev_pt = nxt_sp_r
		for hop_raw in r_rem_p:
			var h_sid: String = str(hop_raw)
			if state.systems.has(h_sid):
				var h_sp: Vector2 = _world_to_screen(Vector2((state.systems[h_sid] as Dictionary)["pos"]))
				draw_dashed_line(prev_pt, h_sp, relay_col, 1.6, 6.0)
				prev_pt = h_sp
		# Sensor relay node rings on current & next relay stars
		for relay_sid in [r_cur_s, r_nxt_s]:
			if relay_sid != "" and state.systems.has(relay_sid):
				var rel_sp: Vector2 = _world_to_screen(Vector2((state.systems[relay_sid] as Dictionary)["pos"]))
				draw_arc(rel_sp, 14.0 + sig_pulse * 3.5, 0.0, TAU, 22, Color(0.32, 0.95, 1.0, 0.42 + 0.35 * sig_pulse), 1.4)
		# Signal wavefront packet + directional tail + arcs
		var sdir: Vector2 = Vector2.RIGHT
		if r_nxt_s != "" and state.systems.has(r_nxt_s):
			var s_nxt_sp: Vector2 = _world_to_screen(Vector2((state.systems[r_nxt_s] as Dictionary)["pos"]))
			if s_nxt_sp.distance_to(sig_sp) > 1.0:
				sdir = (s_nxt_sp - sig_sp).normalized()
		var s_ang: float = sdir.angle()
		draw_line(sig_sp - sdir * 18.0, sig_sp, Color(0.32, 0.95, 1.0, 0.55), 2.2)
		draw_circle(sig_sp, 4.2, Color(0.86, 0.99, 1.0, 0.98))
		draw_arc(sig_sp, 7.5, s_ang - 0.85, s_ang + 0.85, 14, sig_col, 1.7)
		draw_arc(sig_sp, 11.5, s_ang - 0.70, s_ang + 0.70, 14, Color(0.32, 0.95, 1.0, 0.65), 1.4)
		var sig_lbl: String = ("SIGNAL (PURSUING) %.1fd" if bool(ro.get("pursuing", false)) else "SIGNAL %.1fd") % maxf(0.1, float(ro.get("days_left", 0.1)))
		draw_string(font_bold, sig_sp + Vector2(12.0, 3.0), sig_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, GameSettingsType.scaled_px(9), sig_col)
	# Build 176: Seamless miniature Star System Orrery preview as the player zooms in on a star
	if map_zoom > ORRERY_PREVIEW_START:
		var focus_sid: String = _focus_preview_system_id()
		if focus_sid != "" and state.systems.has(focus_sid):
			var preview_t: float = clampf((map_zoom - ORRERY_PREVIEW_START) / (ORRERY_HANDOFF_ZOOM - ORRERY_PREVIEW_START), 0.0, 1.0)
			if focus_sid != _preview_sys_id or _preview_orrery.is_empty() or _preview_refresh_accum >= 0.40:
				_preview_sys_id = focus_sid
				_preview_orrery = SystemOrreryDataType.build_system_orrery(state, focus_sid)
				_preview_refresh_accum = 0.0
			var live_prev: Dictionary = SystemOrreryDataType.collect_live_entities(state, focus_sid, _preview_orrery, anim_t)
			var hl_r: float = float(_preview_orrery.get("hyper_limit_radius", SystemOrreryDataType.HYPER_LIMIT_RADIUS))
			var avail: float = minf(size.x * 0.44, (size.y - 120.0) * 0.44)
			var fit_z: float = clampf(avail / maxf(240.0, hl_r + 54.0), 0.72, 1.35)
			var px_scale: float = lerpf(0.065, fit_z, pow(preview_t, 1.55))
			var sp_focus: Vector2 = _world_to_screen(Vector2((state.systems[focus_sid] as Dictionary)["pos"]))
			StarSystemViewType.draw_orrery_preview(self, _preview_orrery, live_prev, sp_focus, px_scale, smoothstep(0.0, 1.0, preview_t), anim_t)
	# Build 322: Falling Frontier-style thin angled leader-line hover/selection telemetry bracket
	var focus_br_sid: String = hover_sys_id if (hover_sys_id != "" and state.systems.has(hover_sys_id)) else (selected_sys_id if (selected_sys_id != "" and state.systems.has(selected_sys_id)) else "")
	if focus_br_sid != "" and not _dive_active and dive_fade > 0.65:
		_draw_telemetry_leader_bracket(focus_br_sid, font, font_bold)
	# Build 270: Left-click-drag marquee multi-fleet selection box
	if _box_selecting and _box_start.distance_to(_box_end) >= 6.0:
		var mrect: Rect2 = Rect2(_box_start, _box_end - _box_start).abs()
		var mcol: Color = Color(1.0, 0.86, 0.36, 0.92) if _box_additive else Color(0.38, 0.94, 0.88, 0.92)
		draw_rect(mrect, Color(mcol.r, mcol.g, mcol.b, 0.13), true)
		draw_rect(mrect, mcol, false, 1.5)
		var hit_cnt: int = 0
		var hit_rect: Rect2 = mrect.grow(8.0)
		for fid_m in state.fleets.keys():
			var flt_m: Dictionary = state.fleets[fid_m]
			if str(flt_m.get("faction", "")) != state.player_faction:
				continue
			var fsp_m: Vector2 = _fleet_screen_pos(flt_m)
			if hit_rect.has_point(fsp_m):
				hit_cnt += 1
				draw_arc(fsp_m, 14.5, 0.0, TAU, 20, mcol, 1.8)
		var m_txt: String = ("ADD %d FLEET%s" if _box_additive else "%d FLEET%s") % [hit_cnt, "" if hit_cnt == 1 else "S"]
		var m_sz: int = GameSettingsType.scaled_px(10)
		var m_w: float = font_bold.get_string_size(m_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, m_sz).x + 12.0
		var m_pill := Rect2(mrect.end.x - m_w, mrect.end.y + 4.0, m_w, 16.0)
		draw_rect(m_pill, Color(0.02, 0.05, 0.08, 0.92), true)
		draw_rect(m_pill, mcol, false, 1.1)
		draw_string(font_bold, Vector2(m_pill.position.x, m_pill.position.y + 12.0), m_txt, HORIZONTAL_ALIGNMENT_CENTER, m_w, m_sz, mcol)

func _format_callout_sys_title(raw_name: String) -> String:
	var up: String = raw_name.strip_edges().to_upper()
	for sfx in [" SYSTEM", " BELT", " TERMINUS", " STATION", " REACH", " DRIFT", " FRINGE", " GATE", " NINE"]:
		if up.ends_with(sfx):
			return up
	return up + " SYSTEM"


func _callout_yard_name(sys_id: String, s: Dictionary) -> String:
	var explicit_y: String = str(s.get("shipyard_name", ""))
	if explicit_y != "":
		return explicit_y.to_upper()
	match sys_id:
		"manticore":
			return "HMSS HEPHAESTUS"
		"haven":
			return "NOUVEAU PARIS YARDS"
		"bolthole":
			return "BOLTHOLE YARDS"
		"new_berlin":
			return "POTSDAM ORBITAL YARDS"
		"silesia":
			return "SIDMORE DOCKS"
		"grayson":
			return "BLACKBIRD YARD"
		"trevors_star":
			return "SAN MARTIN DOCKS"
		_:
			return "ORBITAL SHIPYARD"


func _draw_telemetry_leader_bracket(sys_id: String, font: Font, font_bold: Font) -> void:
	if state == null or not state.systems.has(sys_id):
		return
	var s: Dictionary = state.systems[sys_id] as Dictionary
	var sp: Vector2 = _world_to_screen(Vector2(s["pos"]))
	var owner_id: String = str(s.get("owner", ""))
	var is_sel_br: bool = (sys_id == selected_sys_id and hover_sys_id != sys_id)
	var accent: Color = Color(0.455, 0.898, 0.835, 0.92)
	var top_bar: Color = accent if is_sel_br else Color(0.56, 0.96, 0.90, 0.96)
	var line1: String = _format_callout_sys_title(str(s.get("name", sys_id)))
	var ow_short: String = "UNCLAIMED" if owner_id == "" else str((StrategicStateType.FACTION_DEFS.get(owner_id, {}) as Dictionary).get("short", owner_id.to_upper()))
	var is_capital: bool = (sys_id == "manticore" or sys_id == "haven" or sys_id == "new_berlin" or sys_id == "silesia" or bool(s.get("capital", false)))
	var has_yard: bool = bool(s.get("shipyard", false))
	var line2: String = ""
	if owner_id == "neutral":
		var polity_lbl: String = str(s.get("name", sys_id)).to_upper()
		if MinorPolitiesType.is_minor_polity(sys_id):
			var mp_c: Dictionary = MinorPolitiesType.get_polity(state, sys_id)
			polity_lbl = str(mp_c.get("name", polity_lbl)).to_upper()
		line2 = "INDEPENDENT · %s" % polity_lbl
	elif owner_id == "":
		line2 = "UNCLAIMED FRONTIER · ECON %d" % int(s.get("econ", 0))
	elif is_capital and has_yard:
		line2 = "%s CAPITAL · %s" % [ow_short, _callout_yard_name(sys_id, s)]
	elif is_capital:
		line2 = "%s CAPITAL · ECON %d" % [ow_short, int(s.get("econ", 0))]
	elif has_yard:
		line2 = "%s SHIPYARD · %s" % [ow_short, _callout_yard_name(sys_id, s)]
	else:
		line2 = "%s SYSTEM · ECON %d · MSL %d" % [ow_short, int(s.get("econ", 0)), int(s.get("msl_prod", 0))]
	var caps := PackedStringArray()
	if bool(s.get("wormhole_hub", false)):
		caps.append("WORMHOLE HUB")
	var flt_cnt_br: int = 0
	for flt_v in state.fleets_in_system(sys_id):
		var fd_v: Dictionary = flt_v as Dictionary
		if FogOfWarType.is_fleet_visible_galaxy(state, state.player_faction, fd_v):
			flt_cnt_br += 1
	if flt_cnt_br > 0:
		caps.append("%d FLEET%s" % [flt_cnt_br, "" if flt_cnt_br == 1 else "S"])
	var sn_t: int = int(s.get("sensor_net_tier", 0))
	if sn_t > 0:
		caps.append("T%d SENSOR NET" % sn_t)
	var ft_t: int = int(state.get_system_fort_tier(s))
	if ft_t > 0:
		caps.append("FORT T%d" % ft_t)
	if str(s.get("blockaded_by", "")) != "":
		caps.append("BLOCKADED")
	if not (s.get("siege", {}) as Dictionary).is_empty():
		caps.append("UNDER SIEGE")
	if caps.size() < 2:
		caps.append("ECON %d · MSL %d · SPR %d" % [int(s.get("econ", 0)), int(s.get("msl_prod", 0)), int(s.get("spares_prod", 0))])
	var line3: String = " · ".join(caps)
	var sz1: int = GameSettingsType.scaled_px(14)
	var sz2: int = GameSettingsType.scaled_px(11)
	var sz3: int = GameSettingsType.scaled_px(11)
	var w1: float = font_bold.get_string_size(line1, HORIZONTAL_ALIGNMENT_LEFT, -1, sz1).x
	var w2: float = font.get_string_size(line2, HORIZONTAL_ALIGNMENT_LEFT, -1, sz2).x
	var w3: float = font.get_string_size(line3, HORIZONTAL_ALIGNMENT_LEFT, -1, sz3).x
	var pad_x: float = 13.0
	var box_w: float = maxf(290.0, maxf(w1, maxf(w2, w3)) + pad_x * 2.0)
	var box_h: float = 76.0
	var lead_gap: float = 20.0
	var elbow_off: float = 28.0
	var flip_left: bool = (sp.x + elbow_off + lead_gap + box_w > size.x - 16.0)
	var prefer_left: bool = (sp.x - elbow_off - lead_gap - box_w >= 16.0) and (sp.x > size.x * 0.20 and sp.x < size.x * 0.56)
	if prefer_left:
		flip_left = true
	var flip_up: bool = (sp.y - 84.0 - box_h < 92.0)
	var elbow_x: float = sp.x + (-elbow_off if flip_left else elbow_off)
	var box_x: float = (elbow_x - box_w - lead_gap) if flip_left else (elbow_x + lead_gap)
	var box_y: float = (sp.y + 34.0) if flip_up else (sp.y - box_h * 0.5 - 12.0)
	box_x = clampf(box_x, 16.0, maxf(16.0, size.x - box_w - 16.0))
	box_y = clampf(box_y, 92.0, maxf(92.0, size.y - box_h - 32.0))
	var b_rect := Rect2(box_x, box_y, box_w, box_h)
	# Crisp corner lock ticks around the star
	var br_r: float = 16.0
	draw_line(sp + Vector2(-br_r, -br_r), sp + Vector2(-br_r + 5.5, -br_r), accent, 1.35, true)
	draw_line(sp + Vector2(-br_r, -br_r), sp + Vector2(-br_r, -br_r + 5.5), accent, 1.35, true)
	draw_line(sp + Vector2(br_r, -br_r), sp + Vector2(br_r - 5.5, -br_r), accent, 1.35, true)
	draw_line(sp + Vector2(br_r, -br_r), sp + Vector2(br_r, -br_r + 5.5), accent, 1.35, true)
	draw_line(sp + Vector2(-br_r, br_r), sp + Vector2(-br_r + 5.5, br_r), accent, 1.35, true)
	draw_line(sp + Vector2(-br_r, br_r), sp + Vector2(-br_r, br_r - 5.5), accent, 1.35, true)
	draw_line(sp + Vector2(br_r, br_r), sp + Vector2(br_r - 5.5, br_r), accent, 1.35, true)
	draw_line(sp + Vector2(br_r, br_r), sp + Vector2(br_r, br_r - 5.5), accent, 1.35, true)
	# Thin angled leader line from star ring to box side midpoint (Mockup 3 style)
	var attach_pt := Vector2(b_rect.end.x if flip_left else b_rect.position.x, b_rect.position.y + box_h * 0.42)
	var knee_x: float = (b_rect.end.x + 22.0) if flip_left else (b_rect.position.x - 22.0)
	var knee_pt := Vector2(knee_x, attach_pt.y)
	var lead_v: Vector2 = knee_pt - sp
	var lead_dir: Vector2 = lead_v.normalized() if lead_v.length_squared() > 1e-6 else (Vector2(-1.0, 0.0) if flip_left else Vector2(1.0, 0.0))
	var anchor_start: Vector2 = sp + lead_dir * br_r
	var l_col := Color(accent.r, accent.g, accent.b, 0.80)
	draw_line(anchor_start, knee_pt, l_col, 1.2, true)
	draw_line(knee_pt, attach_pt, l_col, 1.2, true)
	draw_circle(anchor_start, 2.2, accent)
	# Large, crisp Mockup 3 translucent 3-line callout box
	draw_rect(b_rect, Color(0.039, 0.082, 0.110, 0.93), true)
	draw_rect(b_rect, Color(accent.r, accent.g, accent.b, 0.72), false, 1.3)
	draw_line(b_rect.position, Vector2(b_rect.end.x, b_rect.position.y), top_bar, 2.0)
	draw_string(font_bold, Vector2(b_rect.position.x + pad_x, b_rect.position.y + 24.0), line1, HORIZONTAL_ALIGNMENT_LEFT, box_w - pad_x * 2.0, sz1, Color(0.93, 0.97, 0.98, 0.99))
	draw_string(font, Vector2(b_rect.position.x + pad_x, b_rect.position.y + 45.0), line2, HORIZONTAL_ALIGNMENT_LEFT, box_w - pad_x * 2.0, sz2, Color(0.72, 0.86, 0.88, 0.95))
	draw_string(font, Vector2(b_rect.position.x + pad_x, b_rect.position.y + 64.0), line3, HORIZONTAL_ALIGNMENT_LEFT, box_w - pad_x * 2.0, sz3, Color(0.52, 0.78, 0.81, 0.94))


func _find_hostile_courier_in_sys(sys_id: String) -> String:
	var oni_d: Dictionary = OniSystemType.ensure_oni(state)
	var couriers: Array = oni_d.get("pending_couriers", []) as Array
	for cr_v in couriers:
		var cr: Dictionary = cr_v as Dictionary
		var cr_fac: String = str(cr.get("faction", ""))
		if cr_fac == state.player_faction:
			continue
		if str(cr.get("cur_sys_id", "")) == sys_id or str(cr.get("next_sys_id", "")) == sys_id:
			return str(cr.get("id", ""))
	return ""


func _draw_transit_chevrons(a: Vector2, b: Vector2, col: Color) -> void:
	var seg: Vector2 = b - a
	var slen: float = seg.length()
	if slen < 34.0:
		return
	var dir: Vector2 = seg / slen
	var perp := Vector2(-dir.y, dir.x)
	var clusters: int = clampi(int(slen / 95.0), 1, 3)
	for ci in range(clusters):
		var base_frac: float = float(ci) / float(clusters)
		var frac: float = fposmod(base_frac + anim_t * 0.32, 1.0)
		var edge_fade: float = clampf(minf(frac, 1.0 - frac) / 0.14, 0.0, 1.0)
		if edge_fade <= 0.02:
			continue
		var c_col := Color(col.r, col.g, col.b, col.a * edge_fade)
		var base_p: Vector2 = a.lerp(b, frac)
		for k in range(-1, 2):
			var cp: Vector2 = base_p + dir * (float(k) * 5.2)
			var pts := PackedVector2Array([
				cp - dir * 3.8 + perp * 3.2,
				cp + dir * 2.2,
				cp - dir * 3.8 - perp * 3.2,
			])
			draw_polyline(pts, c_col, 1.35, true)
