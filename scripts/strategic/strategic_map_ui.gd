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
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const BudgetLedgerType = preload("res://scripts/strategic/budget_ledger.gd")
const FleetSyncType = preload("res://scripts/strategic/fleet_sync.gd")
const FrontierOpsType = preload("res://scripts/strategic/frontier_ops.gd")
const LogisticsConvoysType = preload("res://scripts/strategic/logistics_convoys.gd")
const OniSystemType = preload("res://scripts/strategic/oni_system.gd")
const ConquestSystemType = preload("res://scripts/strategic/conquest_system.gd")
const MinorPolitiesType = preload("res://scripts/strategic/minor_polities.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const SettingsOverlayType = preload("res://scripts/ui/settings_overlay.gd")
const FloatingPanelType = preload("res://scripts/ui/floating_panel.gd")
const ShipDossierModalType = preload("res://scripts/strategic/ui/ship_dossier_modal.gd")
const VictoryModalType = preload("res://scripts/strategic/ui/victory_modal.gd")
const FleetOpsType = preload("res://scripts/strategic/fleet_ops.gd")
const FleetOrgModalType = preload("res://scripts/strategic/ui/fleet_org_modal.gd")

const FAST_HEAVY_INTERVAL := 0.28

signal command_battle_requested(encounter: Dictionary)
signal main_menu_requested()
signal quick_tactical_requested()
signal settings_requested()

var state: StrategicStateType
var cam_world := Vector2.ZERO
var map_zoom := 1.0
var drag_panning := false
var drag_start_mouse := Vector2.ZERO
var drag_start_cam := Vector2.ZERO
var hover_sys_id := ""
var selected_sys_id := ""
var selected_fleet_id := ""
var sync_selected_ids: Array = []
var sim_paused := true
var sim_speed := 1.0          # 1x = 1.5 game days / real second
var anim_t := 0.0
var star_dots: Array = []

# Hover pathfinding cache & fast-forward refresh throttle
var _hover_route_key := ""
var _hover_route_cache: Dictionary = {}
var _heavy_refresh_accum := 0.0
var _last_log_head_sig := ""
var _last_layout_scale := -1.0
var _seen_log_count := 0
var _seen_log_head_sig := ""
var _seen_prospector_sigs: Dictionary = {}
var _missing_prospector_sys_id := ""
var _missing_prospector_timer := 0.0

# HUD Nodes
var top_bar: PanelContainer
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
var diplo_btn: Button
var oni_btn: Button
var objectives_btn: Button
var oni_dossier_cue_btn: Button
var speed_btns: Dictionary = {}
var sync_banner: PanelContainer
var sync_banner_lbl: Label
var fleet_list_box: VBoxContainer
var inspector_title: Label
var inspector_body: RichTextLabel
var inspector_ships_box: VBoxContainer
var inspector_actions_box: VBoxContainer
var cancel_route_btn: Button
var log_box: RichTextLabel
var floating_layer: Control
var encounter_panel: PanelContainer
var encounter_hdr: Label
var encounter_body: RichTextLabel
var encounter_cmd_btn: Button
var encounter_auto_btn: Button
var status_toast_lbl: Label
var toast_timer := 0.0
var missing_prospector_banner: PanelContainer
var missing_prospector_btn: Button
var bureau_drawer: BureauDrawerType
var ship_dossier: ShipDossierModalType
var victory_modal: VictoryModalType
var fleet_org_modal: FleetOrgModalType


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
	visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not visible:
		drag_panning = false


func _input(event: InputEvent) -> void:
	if drag_panning and event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if not mb.pressed and (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_MIDDLE):
			drag_panning = false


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


func bind_state(st: StrategicStateType) -> void:
	state = st
	sim_paused = true
	sim_speed = 1.0
	selected_sys_id = ""
	selected_fleet_id = ""
	sync_selected_ids.clear()
	hover_sys_id = ""
	drag_panning = false
	_heavy_refresh_accum = 0.0
	_last_log_head_sig = ""
	_invalidate_hover_route_cache()
	if ship_dossier != null:
		ship_dossier.visible = false
	if fleet_org_modal != null:
		fleet_org_modal.visible = false
	if encounter_panel != null:
		encounter_panel.visible = false
	if victory_modal != null:
		victory_modal.visible = false
	if bureau_drawer != null:
		bureau_drawer.reset_for_state(st)
	_dismiss_missing_prospector_banner()
	_init_seen_log_tracking()
	_center_on_capital()
	_apply_responsive_layout(true)
	_refresh_all(true)
	queue_redraw()


func _center_on_capital() -> void:
	if state == null:
		return
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		if str(s["owner"]) == state.player_faction and bool(s["shipyard"]):
			cam_world = Vector2(s["pos"])
			selected_sys_id = str(sid)
			return
	cam_world = Vector2.ZERO


func _panel_style(bg: Color = Color(0.04, 0.06, 0.10, 0.90), border: Color = Color(0.24, 0.46, 0.65, 0.72)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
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
	# Top strategic bar — compact icon-driven layout with rich tooltips (clean fit at 1920x1080 & 1280x720)
	top_bar = PanelContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_left = 10.0
	top_bar.offset_right = -10.0
	top_bar.offset_top = 8.0
	top_bar.offset_bottom = 54.0
	top_bar.add_theme_stylebox_override("panel", _panel_style(Color(0.03, 0.05, 0.09, 0.94), Color(0.28, 0.56, 0.78, 0.8)))
	add_child(top_bar)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	top_bar.add_child(top_row)

	empire_lbl = Label.new()
	empire_lbl.text = "RMN"
	empire_lbl.add_theme_font_size_override("font_size", 15)
	empire_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
	top_row.add_child(empire_lbl)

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

	# Admiralty Bureau buttons with crisp vector icons & mouseover tooltips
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

	diplo_btn = Button.new()
	diplo_btn.text = "Diplo"
	diplo_btn.icon = StrategicIconsType.get_icon("diplomacy", Color(0.55, 0.94, 0.78))
	diplo_btn.tooltip_text = "Statecraft — Inter-Empire Diplomacy, Treaties & Admiralty Petitions to Government"
	diplo_btn.pressed.connect(func() -> void: _open_bureau("diplomacy"))
	top_row.add_child(diplo_btn)

	oni_btn = Button.new()
	oni_btn.text = "ONI"
	oni_btn.icon = StrategicIconsType.get_icon("oni", Color(0.95, 0.55, 0.85))
	oni_btn.tooltip_text = "Office of Naval Intelligence — Monthly Dossiers, Covert Ops & Timed Naval Prep Quests"
	oni_btn.pressed.connect(func() -> void: _open_bureau("oni"))
	top_row.add_child(oni_btn)

	objectives_btn = Button.new()
	objectives_btn.text = "Goals"
	objectives_btn.modulate = Color(1.0, 0.90, 0.48)
	objectives_btn.tooltip_text = "Campaign Victory Objectives — Track Galactic Dominion, Economic Hegemony & Grand Coalition progress"
	objectives_btn.pressed.connect(_open_objectives_modal)
	top_row.add_child(objectives_btn)

	var sep_v := VSeparator.new()
	top_row.add_child(sep_v)

	date_lbl = Label.new()
	date_lbl.text = "1905 PD · M01 D01"
	date_lbl.add_theme_font_size_override("font_size", 13)
	date_lbl.add_theme_color_override("font_color", Color(0.90, 0.96, 1.0))
	top_row.add_child(date_lbl)

	for spd_item in [[0.0, "||"], [1.0, "1x"], [2.0, "2x"], [4.0, "4x"], [8.0, "8x"]]:
		var sb_btn := Button.new()
		sb_btn.text = str(spd_item[1])
		var sp_val := float(spd_item[0])
		sb_btn.pressed.connect(func() -> void: _set_clock(sp_val))
		top_row.add_child(sb_btn)
		speed_btns[sp_val] = sb_btn

	var save_btn := Button.new()
	save_btn.icon = StrategicIconsType.get_icon("save", Color(0.55, 1.0, 0.72))
	save_btn.tooltip_text = "Save Strategic Campaign"
	save_btn.pressed.connect(func() -> void:
		if state != null and state.save_to_disk():
			_show_toast("Strategic campaign saved.")
	)
	top_row.add_child(save_btn)

	var skirm_btn := Button.new()
	skirm_btn.icon = StrategicIconsType.get_icon("skirmish", Color(1.0, 0.86, 0.42))
	skirm_btn.tooltip_text = "Quick Tactical Skirmish / Scenario Picker"
	skirm_btn.pressed.connect(func() -> void:
		sim_paused = true
		quick_tactical_requested.emit()
	)
	top_row.add_child(skirm_btn)

	var settings_btn := Button.new()
	settings_btn.icon = StrategicIconsType.get_icon("settings", Color(0.68, 0.90, 1.0))
	settings_btn.tooltip_text = "Display & UI Settings (Adjust Text Size)"
	settings_btn.pressed.connect(func() -> void:
		sim_paused = true
		_update_speed_buttons()
		settings_requested.emit()
	)
	top_row.add_child(settings_btn)

	var menu_btn := Button.new()
	menu_btn.icon = StrategicIconsType.get_icon("menu", Color(0.84, 0.90, 0.96))
	menu_btn.tooltip_text = "Save & Return to Main Menu"
	menu_btn.pressed.connect(func() -> void:
		sim_paused = true
		if state != null:
			state.save_to_disk()
		main_menu_requested.emit()
	)
	top_row.add_child(menu_btn)

	# Dedicated layer for movable & resizable FloatingPanels (always stays under modals/BureauDrawer)
	floating_layer = Control.new()
	floating_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	floating_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(floating_layer)

	# Upper-left FloatingPanel: Active Fleets Outliner (movable, resizable, minimizable, auto-saved!)
	var left_v := VBoxContainer.new()
	left_v.add_theme_constant_override("separation", 6)
	var hint_lbl := Label.new()
	hint_lbl.text = "Click fleet -> Right-click star | Check 2+ to Sync Arrival"
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_lbl.add_theme_font_size_override("font_size", 11)
	hint_lbl.add_theme_color_override("font_color", Color(0.65, 0.74, 0.84))
	left_v.add_child(hint_lbl)

	sync_banner = PanelContainer.new()
	sync_banner.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.14, 0.20, 0.94), Color(1.0, 0.86, 0.36, 0.85)))
	sync_banner.visible = false
	left_v.add_child(sync_banner)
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

	fleet_list_box = VBoxContainer.new()
	fleet_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fleet_list_box.add_theme_constant_override("separation", 4)
	left_v.add_child(fleet_list_box)

	var flt_fp := FloatingPanelType.new()
	floating_layer.add_child(flt_fp)
	flt_fp.setup("strat_fleets", "ACTIVE FLEETS", Color(0.55, 0.88, 1.0), left_v, Vector2(12.0, 64.0), 300.0, [], 340.0)

	# Upper-right FloatingPanel: System / Fleet Inspector + Clickable Ship Status Buttons
	var right_v := VBoxContainer.new()
	right_v.add_theme_constant_override("separation", 6)
	inspector_title = Label.new()
	inspector_title.text = "SYSTEM / FLEET INSPECTOR"
	inspector_title.add_theme_font_size_override("font_size", 14)
	inspector_title.add_theme_color_override("font_color", Color(0.60, 0.92, 1.0))
	right_v.add_child(inspector_title)
	inspector_body = RichTextLabel.new()
	inspector_body.bbcode_enabled = true
	inspector_body.fit_content = true
	inspector_body.scroll_active = false
	inspector_body.add_theme_font_size_override("normal_font_size", 12)
	right_v.add_child(inspector_body)
	inspector_ships_box = VBoxContainer.new()
	inspector_ships_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inspector_ships_box.add_theme_constant_override("separation", 3)
	right_v.add_child(inspector_ships_box)
	inspector_actions_box = VBoxContainer.new()
	inspector_actions_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inspector_actions_box.add_theme_constant_override("separation", 4)
	right_v.add_child(inspector_actions_box)
	cancel_route_btn = Button.new()
	cancel_route_btn.text = "Hold / Cancel Route"
	cancel_route_btn.visible = false
	cancel_route_btn.pressed.connect(func() -> void:
		if state != null and selected_fleet_id != "":
			state.cancel_fleet_route(selected_fleet_id)
			_invalidate_hover_route_cache()
			_refresh_all(true)
			queue_redraw()
	)
	right_v.add_child(cancel_route_btn)

	var vp_w := get_viewport_rect().size.x if get_viewport() != null and get_viewport_rect().size.x > 640.0 else 1920.0
	var vp_h := get_viewport_rect().size.y if get_viewport() != null and get_viewport_rect().size.y > 480.0 else 1080.0
	var insp_fp := FloatingPanelType.new()
	floating_layer.add_child(insp_fp)
	insp_fp.setup("strat_inspector", "SYSTEM / FLEET INSPECTOR", Color(0.60, 0.92, 1.0), right_v, Vector2(maxf(340.0, vp_w - 372.0), 64.0), 360.0, [], 440.0)

	# Lower-left FloatingPanel: Admiralty Dispatches Log
	var log_v := VBoxContainer.new()
	log_v.add_theme_constant_override("separation", 4)
	var log_hdr := Label.new()
	log_hdr.text = "Space: Pause · Scroll: Zoom · Drag: Pan · C: Center"
	log_hdr.add_theme_font_size_override("font_size", 11)
	log_hdr.add_theme_color_override("font_color", Color(0.58, 0.78, 0.92))
	log_v.add_child(log_hdr)
	log_box = RichTextLabel.new()
	log_box.bbcode_enabled = true
	log_box.fit_content = true
	log_box.scroll_active = false
	log_box.add_theme_font_size_override("normal_font_size", 11)
	log_v.add_child(log_box)

	var log_fp := FloatingPanelType.new()
	floating_layer.add_child(log_fp)
	log_fp.setup("strat_log", "ADMIRALTY DISPATCHES", Color(0.58, 0.78, 0.92), log_v, Vector2(12.0, maxf(420.0, vp_h - 210.0)), 490.0, [], 195.0)

	# Clickable Visual Cue when fresh Monthly ONI Intelligence Dossiers are ready
	oni_dossier_cue_btn = Button.new()
	oni_dossier_cue_btn.anchor_left = 0.5
	oni_dossier_cue_btn.anchor_right = 0.5
	oni_dossier_cue_btn.anchor_top = 0.0
	oni_dossier_cue_btn.anchor_bottom = 0.0
	oni_dossier_cue_btn.offset_left = -195.0
	oni_dossier_cue_btn.offset_right = 195.0
	oni_dossier_cue_btn.offset_top = 60.0
	oni_dossier_cue_btn.offset_bottom = 94.0
	oni_dossier_cue_btn.text = "NEW ONI INTEL DOSSIERS READY — Click to Review"
	oni_dossier_cue_btn.icon = StrategicIconsType.get_icon("oni", Color(0.95, 0.62, 1.0))
	oni_dossier_cue_btn.tooltip_text = "Fresh monthly Office of Naval Intelligence dossiers have arrived. Click to open ONI Dossiers."
	oni_dossier_cue_btn.add_theme_stylebox_override("normal", _panel_style(Color(0.11, 0.05, 0.19, 0.94), Color(0.88, 0.48, 1.0, 0.95)))
	oni_dossier_cue_btn.add_theme_stylebox_override("hover", _panel_style(Color(0.18, 0.08, 0.28, 0.98), Color(1.0, 0.72, 1.0, 1.0)))
	oni_dossier_cue_btn.add_theme_color_override("font_color", Color(0.96, 0.80, 1.0))
	oni_dossier_cue_btn.visible = false
	oni_dossier_cue_btn.pressed.connect(_open_oni_dossiers)
	add_child(oni_dossier_cue_btn)

	# Build 117: Missing Prospector Amber Alert Banner (clickable to center camera on last-known system)
	missing_prospector_banner = PanelContainer.new()
	missing_prospector_banner.anchor_left = 0.5
	missing_prospector_banner.anchor_right = 0.5
	missing_prospector_banner.anchor_top = 0.0
	missing_prospector_banner.anchor_bottom = 0.0
	missing_prospector_banner.offset_left = -280.0
	missing_prospector_banner.offset_right = 280.0
	missing_prospector_banner.offset_top = 98.0
	missing_prospector_banner.offset_bottom = 136.0
	missing_prospector_banner.add_theme_stylebox_override("panel", _panel_style(Color(0.16, 0.09, 0.02, 0.96), Color(1.0, 0.74, 0.24, 0.95)))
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
	status_toast_lbl.offset_top = 98.0
	status_toast_lbl.offset_bottom = 124.0
	status_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	status_toast_lbl.visible = false
	add_child(status_toast_lbl)

	# Battle Encounter Modal (Command Battle vs. Auto-Resolve)
	encounter_panel = PanelContainer.new()
	encounter_panel.anchor_left = 0.5
	encounter_panel.anchor_right = 0.5
	encounter_panel.anchor_top = 0.5
	encounter_panel.anchor_bottom = 0.5
	encounter_panel.offset_left = -270.0
	encounter_panel.offset_right = 270.0
	encounter_panel.offset_top = -185.0
	encounter_panel.offset_bottom = 185.0
	encounter_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.05, 0.07, 0.12, 0.97), Color(1.0, 0.48, 0.35, 0.92)))
	encounter_panel.visible = false
	add_child(encounter_panel)

	var enc_v := VBoxContainer.new()
	enc_v.add_theme_constant_override("separation", 10)
	encounter_panel.add_child(enc_v)
	encounter_hdr = Label.new()
	encounter_hdr.text = "HOSTILE FLEET ENGAGEMENT"
	encounter_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	encounter_hdr.add_theme_font_size_override("font_size", 17)
	encounter_hdr.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
	enc_v.add_child(encounter_hdr)
	encounter_body = RichTextLabel.new()
	encounter_body.bbcode_enabled = true
	encounter_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	enc_v.add_child(encounter_body)
	var enc_btns := HBoxContainer.new()
	enc_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	enc_btns.add_theme_constant_override("separation", 18)
	enc_v.add_child(enc_btns)
	encounter_cmd_btn = Button.new()
	encounter_cmd_btn.text = "Command Battle (Tactical)"
	encounter_cmd_btn.custom_minimum_size = Vector2(210.0, 38.0)
	encounter_cmd_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.65))
	encounter_cmd_btn.pressed.connect(_on_command_battle_pressed)
	enc_btns.add_child(encounter_cmd_btn)
	encounter_auto_btn = Button.new()
	encounter_auto_btn.text = "Auto-Resolve"
	encounter_auto_btn.custom_minimum_size = Vector2(160.0, 38.0)
	encounter_auto_btn.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	encounter_auto_btn.pressed.connect(_on_auto_resolve_pressed)
	enc_btns.add_child(encounter_auto_btn)

	# Admiralty Bureau Command Drawer (BuPers, BuShips, BuLog, BuRes, Budget)
	bureau_drawer = BureauDrawerType.new()
	bureau_drawer.state_changed.connect(func(msg: String) -> void:
		if msg != "":
			_show_toast(msg)
		_refresh_all(true)
		queue_redraw()
	)
	bureau_drawer.inspect_ship_requested.connect(_open_ship_dossier)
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


func _enforce_modal_z_order() -> void:
	var n := get_child_count()
	if n <= 0:
		return
	if bureau_drawer != null and bureau_drawer.get_parent() == self:
		move_child(bureau_drawer, n - 1)
	if ship_dossier != null and ship_dossier.get_parent() == self:
		move_child(ship_dossier, n - 1)
	if fleet_org_modal != null and fleet_org_modal.get_parent() == self:
		move_child(fleet_org_modal, n - 1)
	if encounter_panel != null and encounter_panel.get_parent() == self:
		move_child(encounter_panel, n - 1)
	if victory_modal != null and victory_modal.get_parent() == self:
		move_child(victory_modal, n - 1)


func _is_modal_blocking() -> bool:
	return (encounter_panel != null and encounter_panel.visible) \
		or (bureau_drawer != null and bureau_drawer.visible) \
		or (ship_dossier != null and ship_dossier.visible) \
		or (fleet_org_modal != null and fleet_org_modal.visible) \
		or (victory_modal != null and victory_modal.visible) \
		or SettingsOverlayType.is_open()


func _apply_responsive_layout(force: bool = false) -> void:
	if top_bar == null:
		return
	var sc := GameSettingsType.text_scale()
	if not force and is_equal_approx(sc, _last_layout_scale):
		return
	_last_layout_scale = sc
	var vp_w := get_viewport_rect().size.x if get_viewport() != null and get_viewport_rect().size.x > 640.0 else 1920.0
	var bar_h := maxf(46.0, roundf(46.0 * sc))
	top_bar.offset_top = 8.0
	top_bar.offset_bottom = 8.0 + bar_h
	var cue_top := top_bar.offset_bottom + 6.0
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
	if bureau_drawer != null:
		bureau_drawer.offset_top = cue_top
	if encounter_panel != null:
		var ew := minf(vp_w - 60.0, maxf(540.0, roundf(520.0 * sc)))
		var eh := maxf(370.0, roundf(360.0 * sc))
		encounter_panel.offset_left = -ew * 0.5
		encounter_panel.offset_right = ew * 0.5
		encounter_panel.offset_top = -eh * 0.5
		encounter_panel.offset_bottom = eh * 0.5
	GameSettingsType.apply_scale_to_tree(top_bar)
	if oni_dossier_cue_btn != null:
		GameSettingsType.apply_scale_to_tree(oni_dossier_cue_btn)
	if missing_prospector_banner != null:
		GameSettingsType.apply_scale_to_tree(missing_prospector_banner)
	if status_toast_lbl != null:
		GameSettingsType.apply_scale_to_tree(status_toast_lbl)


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
		cam_world = Vector2(s["pos"])
		selected_sys_id = _missing_prospector_sys_id
		_refresh_inspector()
		queue_redraw()
	_dismiss_missing_prospector_banner()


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


func _open_bureau(tab_id: String) -> void:
	if state == null or bureau_drawer == null or encounter_panel.visible:
		return
	sim_paused = true
	_update_speed_buttons()
	bureau_drawer.open_tab(tab_id, state)
	_enforce_modal_z_order()
	_refresh_top_bar()


func _open_oni_dossiers() -> void:
	if state == null or bureau_drawer == null or encounter_panel.visible:
		return
	sim_paused = true
	_update_speed_buttons()
	bureau_drawer.open_oni_dossiers(state)
	_enforce_modal_z_order()
	_refresh_top_bar()


func _show_toast(msg: String) -> void:
	if status_toast_lbl == null:
		return
	status_toast_lbl.text = msg
	status_toast_lbl.visible = true
	toast_timer = 3.5
	_reposition_top_banners()


func _set_clock(spd: float) -> void:
	if spd <= 0.0:
		sim_paused = true
		_refresh_all(true)
	else:
		sim_paused = false
		sim_speed = spd
	_update_speed_buttons()


func _update_speed_buttons() -> void:
	for k in speed_btns.keys():
		var btn: Button = speed_btns[k]
		var active := (sim_paused and float(k) == 0.0) or (not sim_paused and is_equal_approx(float(k), sim_speed))
		btn.modulate = Color(0.45, 1.0, 0.72) if active else Color(0.82, 0.86, 0.92)


func _on_command_battle_pressed() -> void:
	if state == null or state.pending_encounter.is_empty():
		return
	sim_paused = true
	encounter_panel.visible = false
	command_battle_requested.emit(state.pending_encounter.duplicate(true))


func _on_auto_resolve_pressed() -> void:
	if state == null or state.pending_encounter.is_empty():
		return
	var res := state.auto_resolve_pending()
	encounter_panel.visible = false
	_invalidate_hover_route_cache()
	_show_toast(str(res.get("summary", "Engagement resolved.")))
	_refresh_all(true)
	queue_redraw()


func _show_encounter_modal(enc: Dictionary) -> void:
	sim_paused = true
	drag_panning = false
	_update_speed_buttons()
	if ship_dossier != null and ship_dossier.visible:
		ship_dossier.close_modal()
	if fleet_org_modal != null and fleet_org_modal.visible:
		fleet_org_modal.close_modal()
	if bureau_drawer != null and bureau_drawer.visible:
		bureau_drawer.close_drawer()
	var enc_kind := str(enc.get("encounter_kind", "fleet"))
	if encounter_hdr != null:
		if enc_kind == "convoy_ambush":
			encounter_hdr.text = "CONVOY AMBUSH — INTERCEPT!"
			encounter_hdr.add_theme_color_override("font_color", Color(1.0, 0.80, 0.32))
		elif enc_kind == "pirate_base":
			encounter_hdr.text = "PIRATE BASE ASSAULT"
			encounter_hdr.add_theme_color_override("font_color", Color(1.0, 0.40, 0.88))
		else:
			encounter_hdr.text = "HOSTILE FLEET ENGAGEMENT"
			encounter_hdr.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
	var pf_ids := state._encounter_fleet_ids(enc, "player_fleet_ids", "player_fleet_id")
	var hf_ids := state._encounter_fleet_ids(enc, "hostile_fleet_ids", "hostile_fleet_id")
	var p_names := PackedStringArray()
	var p_lines := PackedStringArray()
	for fid in pf_ids:
		var pf: Dictionary = state.fleets.get(str(fid), {})
		if pf.is_empty():
			continue
		p_names.append(str(pf["name"]))
		for sh in (pf.get("ships", []) as Array):
			p_lines.append("  • %s (%s) — %d%% hull, %d%% ammo" % [str(sh["name"]), state.class_label_for(str(sh["class_id"])), roundi(float(sh["hull_pct"])), roundi(float(sh["mag_pct"]))])
	var h_names := PackedStringArray()
	var h_lines := PackedStringArray()
	for fid in hf_ids:
		var hf: Dictionary = state.fleets.get(str(fid), {})
		if hf.is_empty():
			continue
		h_names.append(str(hf["name"]))
		for sh in (hf.get("ships", []) as Array):
			h_lines.append("  • %s (%s) — %d%% hull" % [str(sh["name"]), state.class_label_for(str(sh["class_id"])), roundi(float(sh["hull_pct"]))])
	var extra_brief := ""
	if enc_kind == "convoy_ambush":
		var c_side := str(enc.get("convoy_side", "hostile"))
		var c_line := "  • [CARGO] %s (%s)" % [str(enc.get("convoy_name", "Supply Convoy")), str(enc.get("convoy_cargo", ""))]
		if c_side == "friendly":
			p_lines.append(c_line)
			p_names.append(str(enc.get("convoy_name", "Supply Convoy")))
			extra_brief = "\n[color=#ffd266][b]Mission:[/b] Defend our supply convoy [%s] from enemy raiders![/color]" % str(enc.get("convoy_cargo", ""))
		else:
			h_lines.append(c_line)
			h_names.append(str(enc.get("convoy_name", "Supply Convoy")))
			extra_brief = "\n[color=#66ffaa][b]Raiding Opportunity:[/b] Destroy the enemy convoy to seize 60%% of its cargo (%s)![/color]" % str(enc.get("convoy_cargo", ""))
	elif enc_kind == "pirate_base":
		h_names.append("Pirate Base Garrison")
		for bsh in (enc.get("base_ships", []) as Array):
			var bd: Dictionary = bsh
			h_lines.append("  • %s (%s)" % [str(bd["name"]), state.class_label_for(str(bd["class_id"]))])
		extra_brief = "\n[color=#ff88ee][b]Bounty:[/b] Destroying the Pirate Base yields +%d Cr, +%d Spares, +%d Missiles & +%.0f%% Gov Approval — and opens %s to claim![/color]" % [
			FrontierOpsType.PIRATE_BASE_LOOT_CR, FrontierOpsType.PIRATE_BASE_LOOT_SPARES, FrontierOpsType.PIRATE_BASE_LOOT_MISSILES,
			FrontierOpsType.PIRATE_BASE_APPROVAL_BONUS, str(enc["system_name"])]
	var hf_name := str((StrategicStateType.FACTION_DEFS.get(str(enc["hostile_faction"]), {}) as Dictionary).get("name", "Hostiles"))
	var pp := float(enc.get("player_power", 1.0))
	var hp := float(enc.get("hostile_power", 1.0))
	var odds_pct := roundi(100.0 * pp / maxf(1.0, pp + hp))
	var p_hdr := ", ".join(p_names) if not p_names.is_empty() else "Your Force"
	if p_names.size() >= 2:
		p_hdr = "COMBINED FORCE (%d Groups: %s)" % [p_names.size(), p_hdr]
	var h_hdr := ", ".join(h_names) if not h_names.is_empty() else "Hostile Force"
	var oni_brief := OniSystemType.build_pre_battle_dossier(state, enc)
	encounter_body.text = "[b]System:[/b] %s\n[b]Estimated Balance:[/b] %d%% friendly advantage%s\n%s\n\n[color=#66e0ff][b]%s[/b][/color]\n%s\n\n[color=#ff7a6b][b]%s (%s)[/b][/color]\n%s" % [
		str(enc["system_name"]), odds_pct, extra_brief, oni_brief, p_hdr, "\n".join(p_lines),
		h_hdr, hf_name, "\n".join(h_lines)]
	encounter_panel.visible = true
	_enforce_modal_z_order()
	GameSettingsType.apply_scale_to_tree(encounter_panel)


func _process(delta: float) -> void:
	if not visible or state == null:
		return
	anim_t += delta
	if not is_equal_approx(GameSettingsType.text_scale(), _last_layout_scale):
		_apply_responsive_layout(false)
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0 and status_toast_lbl != null:
			status_toast_lbl.visible = false
	if _missing_prospector_timer > 0.0:
		_missing_prospector_timer -= delta
		if _missing_prospector_timer <= 0.0:
			_dismiss_missing_prospector_banner()
	if oni_dossier_cue_btn != null and oni_dossier_cue_btn.visible:
		var cue_pulse := 0.84 + 0.16 * sin(anim_t * 4.5)
		oni_dossier_cue_btn.modulate = Color(1.0, cue_pulse, 1.0, 1.0)
	if _is_modal_blocking():
		drag_panning = false
		return
	var pan := Vector2.ZERO
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		pan.x -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		pan.x += 1.0
	if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		pan.y -= 1.0
	if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		pan.y += 1.0
	if pan != Vector2.ZERO:
		cam_world += pan.normalized() * (340.0 / maxf(0.35, map_zoom)) * delta
		queue_redraw()
	if not sim_paused and state.pending_encounter.is_empty():
		_heavy_refresh_accum += delta
		var old_day := int(floor(state.day_float))
		var enc := state.step_days(delta * 1.5 * sim_speed)
		if not enc.is_empty():
			_show_encounter_modal(enc)
			_refresh_all(true)
		elif int(floor(state.day_float)) != old_day:
			var do_heavy := (sim_speed < 4.0) or (_heavy_refresh_accum >= FAST_HEAVY_INTERVAL)
			if do_heavy:
				_heavy_refresh_accum = 0.0
			_refresh_all(do_heavy)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or state == null:
		return
	if SettingsOverlayType.is_open():
		return
	if ship_dossier != null and ship_dossier.visible:
		return
	if fleet_org_modal != null and fleet_org_modal.visible:
		return
	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner is LineEdit or focus_owner is TextEdit:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev: InputEventKey = event
		if kev.keycode == KEY_ESCAPE and bureau_drawer != null and bureau_drawer.visible:
			bureau_drawer.close_drawer()
			get_viewport().set_input_as_handled()
			return
		if _is_modal_blocking():
			return
		match kev.keycode:
			KEY_SPACE:
				_set_clock(0.0 if not sim_paused else sim_speed)
				get_viewport().set_input_as_handled()
			KEY_C:
				_center_on_capital()
				queue_redraw()
				get_viewport().set_input_as_handled()
			KEY_1:
				_set_clock(0.0)
				get_viewport().set_input_as_handled()
			KEY_2:
				_set_clock(1.0)
				get_viewport().set_input_as_handled()
			KEY_3:
				_set_clock(2.0)
				get_viewport().set_input_as_handled()
			KEY_4:
				_set_clock(4.0)
				get_viewport().set_input_as_handled()
			KEY_5:
				_set_clock(8.0)
				get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if not visible or state == null or _is_modal_blocking():
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			map_zoom = clampf(map_zoom * 1.15, 0.55, 2.6)
			queue_redraw()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			map_zoom = clampf(map_zoom / 1.15, 0.55, 2.6)
			queue_redraw()
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			drag_panning = mb.pressed
			drag_start_mouse = mb.position
			drag_start_cam = cam_world
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var hit_flt := _pick_fleet_at(mb.position)
				var hit_sys := _pick_system_at(mb.position)
				if hit_flt != "":
					selected_fleet_id = hit_flt
					selected_sys_id = str((state.fleets[hit_flt] as Dictionary)["system_id"])
					_invalidate_hover_route_cache()
					_refresh_inspector()
					queue_redraw()
				elif hit_sys != "":
					selected_sys_id = hit_sys
					# If a friendly fleet orbits here, select it only if none selected; keep active fleet if already commanding one
					if selected_fleet_id == "":
						for flt in state.fleets_in_system(hit_sys):
							if str(flt["faction"]) == state.player_faction:
								selected_fleet_id = str(flt["id"])
								break
					_invalidate_hover_route_cache()
					_refresh_inspector()
					queue_redraw()
				else:
					drag_panning = true
					drag_start_mouse = mb.position
					drag_start_cam = cam_world
			else:
				drag_panning = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			var target_sys := _pick_system_at(mb.position)
			if target_sys != "":
				if sync_selected_ids.size() >= 2:
					var res := FleetSyncType.plan_coordinated_arrival(state, sync_selected_ids, target_sys)
					_show_toast(str(res.get("msg", "Coordinated strike plotted.")))
					if bool(res.get("ok", false)):
						sync_selected_ids.clear()
					_invalidate_hover_route_cache()
					_refresh_all(true)
					queue_redraw()
				elif selected_fleet_id != "" and state.fleets.has(selected_fleet_id):
					var flt: Dictionary = state.fleets[selected_fleet_id]
					if str(flt["faction"]) == state.player_faction:
						if state.order_fleet_move(selected_fleet_id, target_sys):
							_invalidate_hover_route_cache()
							_show_toast("%s dispatched to %s." % [str(flt["name"]), str((state.systems[target_sys] as Dictionary)["name"])])
							_refresh_all(true)
							queue_redraw()
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if drag_panning:
			cam_world = drag_start_cam - (mm.position - drag_start_mouse) / maxf(0.35, map_zoom)
			queue_redraw()
		else:
			var nh := _pick_system_at(mm.position)
			if nh != hover_sys_id:
				hover_sys_id = nh
				queue_redraw()


func _world_to_screen(w: Vector2) -> Vector2:
	return size * 0.5 + (w - cam_world) * map_zoom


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


func _pick_fleet_at(mpos: Vector2) -> String:
	if state == null:
		return ""
	var best_id := ""
	var best_d := 16.0
	for fid in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid]
		var fp := _fleet_screen_pos(flt)
		var d := fp.distance_to(mpos)
		if d < best_d:
			best_d = d
			best_id = str(fid)
	return best_id


func _fleet_screen_pos(flt: Dictionary) -> Vector2:
	var base_s := _world_to_screen(Vector2(flt["world_pos"]))
	if str(flt["transit_to"]) != "":
		return base_s
	# Offset orbiting fleets slightly around the star so they stay clickable
	var is_p := str(flt["faction"]) == state.player_faction
	return base_s + (Vector2(18.0, -14.0) if is_p else Vector2(-18.0, -14.0))


func _refresh_top_bar() -> void:
	if state == null:
		return
	var emp: Dictionary = state.empires[state.player_faction]
	var fdef: Dictionary = StrategicStateType.FACTION_DEFS[state.player_faction]
	var fcol := StrategicStateType.faction_color(state.player_faction)
	var m_out := BuLogType.projected_monthly_output(state, state.player_faction)
	var bp := BuPersType.ensure_empire_bupers(state, state.player_faction)
	var ann_grads := BuPersType.annual_crew_graduation(state, state.player_faction)
	var b_proj := BudgetLedgerType.compute_projection(state, state.player_faction)
	empire_lbl.text = "%s (%s)" % [state.player_faction.to_upper(), str(emp["short"])]
	empire_lbl.tooltip_text = "%s (%s)\nPros: %s\nCons: %s" % [str(emp["name"]), str(emp["short"]), str(fdef["pros"]), str(fdef["cons"])]
	empire_lbl.add_theme_color_override("font_color", fcol)
	date_lbl.text = state.date_string()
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
			var want_cue := unread_dos and not drawer_open
			if oni_dossier_cue_btn.visible != want_cue:
				oni_dossier_cue_btn.visible = want_cue
				_reposition_top_banners()
	if objectives_btn != null:
		var vs := ConquestSystemType.ensure_victory_state(state)
		var obj := ConquestSystemType.evaluate_objectives(state, state.player_faction)
		var best_pct := roundi(maxf(float(obj["dominion_pct"]), maxf(float(obj["hegemony_pct"]), float(obj["diplomatic_pct"]))) * 100.0)
		var vs_st := str(vs.get("status", "active"))
		objectives_btn.text = "VICTORY" if vs_st == "victory" else ("Goals %d%%" % best_pct)
		objectives_btn.modulate = Color(0.45, 1.0, 0.65) if vs_st == "victory" else Color(1.0, 0.90, 0.48)
		objectives_btn.tooltip_text = "Campaign Victory Objectives (Click to inspect):\n• Galactic Dominion: %d%% (%d/%d systems)\n• Economic Hegemony: %d%%\n• Grand Coalition: %d%%\nActive Sieges: %d  ·  Our Systems Blockaded: %d" % [
			roundi(float(obj["dominion_pct"]) * 100.0), int(obj["owned_systems"]), ConquestSystemType.VICTORY_DOMINION_SYSTEMS,
			roundi(float(obj["hegemony_pct"]) * 100.0), roundi(float(obj["diplomatic_pct"]) * 100.0),
			int(obj["active_sieges_ours"]), int(obj["blockaded_ours"])]
	_update_speed_buttons()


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
	_check_missing_prospector_logs()
	_check_victory_proclamation()
	if force_heavy:
		_refresh_fleet_list()
		_refresh_inspector()
		_refresh_log()
		if bureau_drawer != null and bureau_drawer.visible:
			bureau_drawer.refresh(state)


func _refresh_fleet_list() -> void:
	for ch in fleet_list_box.get_children():
		ch.queue_free()
	if sync_banner != null:
		sync_banner.visible = sync_selected_ids.size() >= 2
		if sync_banner.visible:
			sync_banner_lbl.text = "SYNC (%d fleets): Right-click target star!" % sync_selected_ids.size()
	for fid in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid]
		if str(flt["faction"]) != state.player_faction:
			continue
		var cap_fid := str(fid)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		fleet_list_box.add_child(row)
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
		row.add_child(cb)
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var loc := ""
		var hold_d := float(flt.get("sync_hold_days", 0.0))
		if str(flt["transit_to"]) != "":
			var rem := maxf(0.1, float(flt["transit_days"]) - float(flt["transit_progress"]))
			var s_tag := " [SYNC]" if str(flt.get("sync_op_id", "")) != "" else ""
			loc = "-> %s (%.1fd)%s" % [str((state.systems[str(flt["transit_to"])] as Dictionary)["name"]), rem, s_tag]
		elif hold_d > 0.01 and str(flt.get("sync_target", "")) != "":
			loc = "HOLD %.1fd -> %s" % [hold_d, str((state.systems[str(flt["sync_target"])] as Dictionary)["name"])]
		else:
			loc = "@ %s" % str((state.systems[str(flt["system_id"])] as Dictionary)["name"])
		btn.text = "%s (%d) %s" % [str(flt["name"]), (flt["ships"] as Array).size(), loc]
		if str(fid) == selected_fleet_id:
			btn.modulate = Color(0.55, 1.0, 0.82)
		elif str(flt.get("sync_op_id", "")) != "":
			btn.modulate = Color(1.0, 0.88, 0.45)
		btn.pressed.connect(func() -> void:
			selected_fleet_id = cap_fid
			selected_sys_id = str((state.fleets[cap_fid] as Dictionary)["system_id"])
			cam_world = Vector2((state.fleets[cap_fid] as Dictionary)["world_pos"])
			_invalidate_hover_route_cache()
			_refresh_fleet_list()
			_refresh_inspector()
			queue_redraw()
		)
		row.add_child(btn)
	GameSettingsType.apply_scale_to_tree(fleet_list_box)


func _refresh_inspector() -> void:
	if state == null:
		return
	var parts := PackedStringArray()
	cancel_route_btn.visible = false
	for ch in inspector_ships_box.get_children():
		ch.queue_free()
	if inspector_actions_box != null:
		for ch in inspector_actions_box.get_children():
			ch.queue_free()
	if selected_fleet_id != "" and state.fleets.has(selected_fleet_id):
		var flt: Dictionary = state.fleets[selected_fleet_id]
		var is_mine := str(flt["faction"]) == state.player_faction
		inspector_title.text = str(flt["name"]).to_upper()
		parts.append("[b]Faction:[/b] %s" % str((StrategicStateType.FACTION_DEFS.get(str(flt["faction"]), {}) as Dictionary).get("name", "?")))
		parts.append("[b]Combat Strength:[/b] %.0f" % state.fleet_power(flt))
		var flt_adm: Dictionary = flt.get("admiral", {})
		if not flt_adm.is_empty():
			parts.append("[color=#ffe066][b]Flag Officer:[/b] RADM %s (%s)[/color]" % [str(flt_adm.get("name", "Admiral")), str(flt_adm.get("doctrine_label", "Flag"))])
		elif is_mine:
			var pax_adm := BuPersType.pending_admiral_transfer_for_fleet(state, str(flt["id"]))
			if not pax_adm.is_empty():
				parts.append("[color=#66eeff][b]Flag Officer:[/b] PAX Admiral En Route — RADM %s (~%.1fd)[/color]" % [str(pax_adm.get("officer_name", "Admiral")), float(pax_adm.get("eta_days", 0.0))])
		if str(flt["transit_to"]) != "":
			var rem := maxf(0.1, float(flt["transit_days"]) - float(flt["transit_progress"]))
			parts.append("[color=#7fe8ff][b]In Transit:[/b] -> %s (%.1f days%s)[/color]" % [
				str((state.systems[str(flt["transit_to"])] as Dictionary)["name"]), rem,
				", Wormhole" if bool(flt["transit_wormhole"]) else ""])
			if is_mine:
				cancel_route_btn.visible = true
		elif float(flt.get("sync_hold_days", 0.0)) > 0.01 and str(flt.get("sync_target", "")) != "":
			parts.append("[color=#ffe066][b]Coordinated Launch Hold:[/b] Departing in %.1f days -> %s[/color]" % [
				float(flt["sync_hold_days"]), str((state.systems[str(flt["sync_target"])] as Dictionary)["name"])])
			if is_mine:
				cancel_route_btn.visible = true
		else:
			parts.append("[b]Stationed:[/b] %s" % str((state.systems[str(flt["system_id"])] as Dictionary)["name"]))
		if is_mine:
			if str(flt["transit_to"]) == "":
				var reorg_btn := Button.new()
				reorg_btn.text = "Reorganize / Rename"
				reorg_btn.modulate = Color(0.60, 0.94, 1.0)
				reorg_btn.tooltip_text = "Split warships into a new task force, transfer hulls, merge same-system fleets (max %d ships), or rename this fleet." % FleetOpsType.MAX_FLEET_SHIPS
				var cap_rfid := str(flt["id"])
				reorg_btn.pressed.connect(func() -> void: _open_fleet_org_modal(cap_rfid))
				inspector_ships_box.add_child(reorg_btn)
			if StrategicStateType.is_qship_fleet(flt):
				var is_disg := bool(flt.get("qship_disguised", false))
				if is_disg:
					parts.append("[color=#ffbe45][b]Merchant Transponder:[/b] ACTIVE (IFF spoofing Starhauler — Perceived Str: %.0f)[/color]" % state.perceived_fleet_power(flt))
				var q_btn := Button.new()
				q_btn.text = "Disguise: Merchant Transponder [%s]" % ("ON" if is_disg else "OFF")
				q_btn.modulate = Color(1.0, 0.82, 0.34) if is_disg else Color(0.76, 0.86, 0.94)
				q_btn.tooltip_text = "Toggle fake civilian Starhauler merchant transponder. When ON, adjacent Pirate raiders perceive this Q-Ship squadron as a helpless freighter and are lured straight into point-blank ambush range!"
				var cap_qfid := str(flt["id"])
				q_btn.pressed.connect(func() -> void:
					var res := state.toggle_fleet_qship_disguise(cap_qfid)
					_show_toast(str(res.get("msg", "")))
					_refresh_all(true)
					queue_redraw()
				)
				inspector_ships_box.add_child(q_btn)
			var sh_hdr := Label.new()
			sh_hdr.text = "SHIPS (%d) — Click any ship for full Dossier:" % (flt["ships"] as Array).size()
			sh_hdr.add_theme_font_size_override("font_size", 11)
			sh_hdr.add_theme_color_override("font_color", Color(0.62, 0.88, 1.0))
			inspector_ships_box.add_child(sh_hdr)
			for sh in (flt["ships"] as Array):
				var sd: Dictionary = sh
				var st_tags := ""
				if bool(sd.get("mothballed", false)):
					st_tags += " [MOTH]"
				elif bool(sd.get("reactivating", false)):
					st_tags += " [REACT %dd]" % maxi(1, ceili(float(sd.get("reactivate_days", 0.0))))
				if bool(sd.get("refitting", false)):
					st_tags += " [REFIT]"
				var sbtn := Button.new()
				sbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
				sbtn.text = "%s (%s) · %d%%H %d%%M%s" % [
					str(sd["name"]), state.class_label_for(str(sd["class_id"])),
					roundi(float(sd["hull_pct"])), roundi(float(sd["mag_pct"])), st_tags]
				sbtn.tooltip_text = "Open full Ship Status Dossier (crew, weapons, ammo, damage, mothball/scrap & drydock refit)"
				var cap_uid := str(sd["uid"])
				sbtn.pressed.connect(func() -> void: _open_ship_dossier(cap_uid))
				inspector_ships_box.add_child(sbtn)
			parts.append("[color=#ffd27a]Right-click any star system to plot a hyper/wormhole route.[/color]")
		else:
			parts.append("\n[b]Ships (%d):[/b]" % (flt["ships"] as Array).size())
			for sh in (flt["ships"] as Array):
				var sd: Dictionary = sh
				parts.append("• %s [color=#9ab4cc](%s)[/color] — %d%% hull" % [
					str(sd["name"]), state.class_label_for(str(sd["class_id"])), roundi(float(sd["hull_pct"]))])
		parts.append("")
	if selected_sys_id != "" and state.systems.has(selected_sys_id):
		var s: Dictionary = state.systems[selected_sys_id]
		if selected_fleet_id == "" or not state.fleets.has(selected_fleet_id):
			inspector_title.text = str(s["name"]).to_upper()
		var owner_id := str(s["owner"])
		var owner_txt := "Unclaimed Frontier"
		if owner_id == "neutral":
			owner_txt = str(s.get("polity", "Independent Polity")) + " (Neutral)"
		elif owner_id != "":
			owner_txt = str((StrategicStateType.FACTION_DEFS.get(owner_id, {}) as Dictionary).get("name", owner_id))
		parts.append("[b]System:[/b] %s" % str(s["name"]))
		parts.append("[b]Control:[/b] %s" % owner_txt)
		if bool(s["shipyard"]):
			parts.append("[color=#7aff9a][b]SHIPYARD:[/b] %s (Drydock & Rearm)[/color]" % str(s["yard_name"]))
		if bool(s["wormhole_hub"]):
			parts.append("[color=#ffe066][b]WORMHOLE JUNCTION HUB[/b] (+Transit Commerce)[/color]")
		if bool(s.get("pirate_base_alive", false)) and bool(s.get("den_discovered", false)):
			parts.append("[color=#ff66dd][b]PIRATE BASE DETECTED![/b] (Armed Schronienie Station)[/color]")
		if state.claim_projects.has(selected_sys_id):
			var cp: Dictionary = state.claim_projects[selected_sys_id]
			var cp_pct := roundi(100.0 * float(cp["days_done"]) / maxf(1.0, float(cp["days_total"])))
			var rem_d := ceili(maxf(0.0, float(cp["days_total"]) - float(cp["days_done"])))
			var pause_tag := " [PAUSED — GUARD NEEDED!]" if bool(cp.get("paused", false)) else ""
			parts.append("[color=#66ffe0][b]CLAIM STATION:[/b] %d%% (%dd left)%s[/color]" % [cp_pct, rem_d, pause_tag])
		var r_msl := int(s.get("raid_msl_months", 0))
		var r_spr := int(s.get("raid_spr_months", 0))
		if r_msl > 0 or r_spr > 0:
			parts.append("[color=#ff7a6b][b]DEPOT RAID DAMAGE:[/b] Msl -50%% (%dmo) · Spr/Yard (%dmo)[/color]" % [r_msl, r_spr])
		var blk_by := str(s.get("blockaded_by", ""))
		if blk_by != "":
			var b_sh := str((StrategicStateType.FACTION_DEFS.get(blk_by, {}) as Dictionary).get("short", blk_by))
			parts.append("[color=#ff5c4a][b]ORBITAL BLOCKADE (%s):[/b] -75%% output · -50%% shipyard speed![/color]" % b_sh)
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
			parts.append("[color=#ff9642][b]ORBITAL SIEGE (%s):[/b] %d%%%s[/color]" % [sg_sh, sg_pct, sg_note])
		var occ_mo := int(s.get("occupied_months", 0))
		if occ_mo > 0:
			parts.append("[color=#ffd27a][b]OCCUPATION STABILIZING:[/b] %d mo left (50%% output · 65%% yard)[/color]" % occ_mo)
		if owner_id == "neutral" and MinorPolitiesType.is_minor_polity(selected_sys_id):
			var mp_d := MinorPolitiesType.get_polity(state, selected_sys_id)
			var mp_def: Dictionary = MinorPolitiesType.POLITY_DEFS[selected_sys_id]
			var my_inf := MinorPolitiesType.get_influence(state, state.player_faction, selected_sys_id)
			var pat_id := str(mp_d.get("patron_faction", ""))
			var pat_txt := str((StrategicStateType.FACTION_DEFS.get(pat_id, {}) as Dictionary).get("short", pat_id)) if pat_id != "" else "None"
			var is_sub_h := MinorPolitiesType.is_subjugation_hostile(state, state.player_faction, selected_sys_id)
			parts.append("[color=#66eeff][b]MINOR POLITY:[/b] Influence %d/100 · Patron: %s%s[/color]" % [roundi(my_inf), pat_txt, " [AT WAR]" if is_sub_h else ""])
			parts.append("[color=#a6f5cc][b]Ally Boon:[/b] %s[/color]" % str(mp_def["ally_summary"]))
			var mp_q: Dictionary = mp_d.get("active_quest", {})
			if not mp_q.is_empty():
				parts.append("[color=#ffe066][b]Quest (+%d Inf):[/b] %s — %s[/color]" % [int(mp_q.get("reward_inf", 35)), str(mp_q.get("title", "")), str(mp_q.get("desc", ""))])
		parts.append("[b]Output/mo:[/b] %d Econ · %d Missiles · %d Spares" % [int(s["econ"]), int(s["msl_prod"]), int(s["spares_prod"])])
		parts.append("[b]Terrain:[/b] %s" % str(s["terrain"]).capitalize())
		_populate_system_actions(selected_sys_id, s)
		var orbit := state.fleets_in_system(selected_sys_id)
		if not orbit.is_empty():
			parts.append("\n[b]Fleets in Orbit:[/b]")
			for oflt in orbit:
				var fshort := str((StrategicStateType.FACTION_DEFS.get(str(oflt["faction"]), {}) as Dictionary).get("short", "?"))
				parts.append("• [%s] %s (%d ships)" % [fshort, str(oflt["name"]), (oflt["ships"] as Array).size()])
	inspector_body.text = "\n".join(parts)
	GameSettingsType.apply_scale_to_tree(inspector_ships_box)
	if inspector_actions_box != null:
		GameSettingsType.apply_scale_to_tree(inspector_actions_box)


func _populate_system_actions(sys_id: String, s: Dictionary) -> void:
	if inspector_actions_box == null or state == null:
		return
	var pf := state.player_faction
	var owner_id := str(s.get("owner", ""))
	var cap_sid := sys_id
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
			var mq: Dictionary = mp_act.get("active_quest", {})
			var mqk := str(mq.get("kind", ""))
			if mqk == "deliver_spares" or mqk == "deliver_missiles":
				var qb := Button.new()
				qb.text = "Fulfill Quest: %s (+%d Inf)" % [str(mq.get("title", "")), int(mq.get("reward_inf", 35))]
				qb.modulate = Color(0.45, 1.0, 0.72)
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
	if state == null or log_box == null:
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


func _draw() -> void:
	if not visible or state == null:
		return
	var font := ThemeDB.fallback_font
	# Deep galactic backdrop
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.018, 0.026, 0.048, 1.0))
	# Subtle background stars
	for st in star_dots:
		var sp := _world_to_screen(Vector2(st["pos"]))
		if sp.x >= -4.0 and sp.x <= size.x + 4.0 and sp.y >= -4.0 and sp.y <= size.y + 4.0:
			draw_circle(sp, float(st["r"]), Color(0.72, 0.84, 1.0, float(st["a"])))
	# Track D: Soft Faction Territory Halos (2 subtle concentric circles) & Nebula / Wormhole Atmosphere
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		var sp := _world_to_screen(Vector2(s["pos"]))
		var owner_id := str(s["owner"])
		if owner_id != "":
			var fcol := StrategicStateType.faction_color(owner_id)
			var is_yard := bool(s["shipyard"])
			var rad_out := (74.0 if is_yard else 54.0) * map_zoom
			var rad_in := (46.0 if is_yard else 34.0) * map_zoom
			var a_out := 0.05 if owner_id != "neutral" else 0.032
			var a_in := 0.09 if owner_id != "neutral" else 0.052
			draw_circle(sp, rad_out, Color(fcol.r, fcol.g, fcol.b, a_out))
			draw_circle(sp, rad_in, Color(fcol.r, fcol.g, fcol.b, a_in))
		if str(s.get("terrain", "open")) == "nebula":
			draw_circle(sp + Vector2(-10.0, -6.0) * map_zoom, 26.0 * map_zoom, Color(0.48, 0.22, 0.74, 0.14))
			draw_circle(sp + Vector2(11.0, 5.0) * map_zoom, 22.0 * map_zoom, Color(0.68, 0.24, 0.62, 0.12))
			draw_circle(sp + Vector2(-2.0, 10.0) * map_zoom, 19.0 * map_zoom, Color(0.32, 0.28, 0.80, 0.13))
		if bool(s.get("wormhole_hub", false)):
			var wh_glow := 0.85 + 0.15 * sin(anim_t * 2.4)
			draw_circle(sp, 30.0 * map_zoom, Color(0.38, 0.92, 1.0, 0.10 * wh_glow))
			draw_circle(sp, 19.0 * map_zoom, Color(1.0, 0.86, 0.42, 0.16 * wh_glow))
	# Hyper-lanes & Wormhole Junction links (batched) + Track D animated traffic pulses (single draw_multiline_colors call)
	var lane_pts := PackedVector2Array()
	var wh_pts := PackedVector2Array()
	var pulse_pts := PackedVector2Array()
	var pulse_cols := PackedColorArray()
	var lane_idx := 0
	for lane in state.hyper_lanes:
		var pa := _world_to_screen(Vector2((state.systems[str(lane["a"])] as Dictionary)["pos"]))
		var pb := _world_to_screen(Vector2((state.systems[str(lane["b"])] as Dictionary)["pos"]))
		var is_wh := bool(lane["wormhole"])
		if is_wh:
			wh_pts.append(pa)
			wh_pts.append(pb)
		else:
			lane_pts.append(pa)
			lane_pts.append(pb)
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
				var ts := fmod(anim_t * 0.12 + phase_off, 1.0)
				var ts_end := minf(1.0, ts + dash_frac)
				var p_a := pa if (lane_idx % 2) == 0 else pb
				var p_b := pb if (lane_idx % 2) == 0 else pa
				pulse_pts.append(p_a.lerp(p_b, ts))
				pulse_pts.append(p_a.lerp(p_b, ts_end))
				pulse_cols.append(Color(0.48, 0.82, 0.98, 0.44))
		lane_idx += 1
	if not lane_pts.is_empty():
		draw_multiline(lane_pts, Color(0.26, 0.42, 0.58, 0.42), 1.3)
	if not wh_pts.is_empty():
		var wh_pulse := 0.55 + 0.35 * sin(anim_t * 3.0)
		draw_multiline(wh_pts, Color(0.35, 0.92, 1.0, 0.25 * wh_pulse), 6.0)
		draw_multiline(wh_pts, Color(1.0, 0.88, 0.42, 0.85), 2.0)
	if not pulse_pts.is_empty():
		draw_multiline_colors(pulse_pts, pulse_cols, 2.0)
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
	# Selected fleet's queued route + hover preview route
	if selected_fleet_id != "" and state.fleets.has(selected_fleet_id):
		var sflt: Dictionary = state.fleets[selected_fleet_id]
		var r_pts := PackedVector2Array([_world_to_screen(Vector2(sflt["world_pos"]))])
		if str(sflt["transit_to"]) != "":
			r_pts.append(_world_to_screen(Vector2((state.systems[str(sflt["transit_to"])] as Dictionary)["pos"])))
		for hop in (sflt["route"] as Array):
			r_pts.append(_world_to_screen(Vector2((state.systems[str(hop)] as Dictionary)["pos"])))
		if r_pts.size() >= 2:
			draw_polyline(r_pts, Color(0.42, 1.0, 0.72, 0.85), 2.5)
		if sync_selected_ids.size() < 2 and hover_sys_id != "" and str(sflt["faction"]) == state.player_faction:
			var from_h := str(sflt["transit_to"]) if str(sflt["transit_to"]) != "" else str(sflt["system_id"])
			var p_path := _get_cached_single_hover_path(from_h, hover_sys_id)
			if not p_path.is_empty():
				var prev_s := _world_to_screen(Vector2((state.systems[from_h] as Dictionary)["pos"]))
				for ph in p_path:
					var cur_s := _world_to_screen(Vector2((state.systems[str(ph)] as Dictionary)["pos"]))
					draw_dashed_line(prev_s, cur_s, Color(1.0, 0.90, 0.45, 0.75), 2.0, 6.0, false)
					prev_s = cur_s
	# Star system nodes
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		var sp := _world_to_screen(Vector2(s["pos"]))
		var owner_id := str(s["owner"])
		var col := Color(0.48, 0.56, 0.66) if owner_id == "" else StrategicStateType.faction_color(owner_id)
		var base_r := 8.5 if bool(s["shipyard"]) else (6.5 if owner_id != "" else 5.0)
		if str(sid) == selected_sys_id:
			draw_arc(sp, base_r + 7.0, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, 0.9), 1.8)
		elif str(sid) == hover_sys_id:
			draw_arc(sp, base_r + 5.0, 0.0, TAU, 24, Color(1.0, 0.90, 0.45, 0.8), 1.4)
		draw_circle(sp, base_r, Color(col.r, col.g, col.b, 0.92))
		draw_circle(sp, base_r * 0.45, Color(1.0, 1.0, 1.0, 0.95))
		if bool(s["shipyard"]):
			# Crisp outer shipyard diamond ring
			var dr := base_r + 4.5
			var d_poly := PackedVector2Array([sp + Vector2(0, -dr), sp + Vector2(dr, 0), sp + Vector2(0, dr), sp + Vector2(-dr, 0), sp + Vector2(0, -dr)])
			draw_polyline(d_poly, Color(0.55, 1.0, 0.72, 0.95), 1.6)
		if bool(s["wormhole_hub"]):
			draw_arc(sp, base_r + 9.0, 0.0, TAU, 24, Color(1.0, 0.88, 0.40, 0.85), 1.5)
		if str(s.get("terrain", "open")) == "asteroid":
			var belt_r := (base_r + 11.5) * clampf(map_zoom, 0.75, 1.45)
			draw_arc(sp, belt_r, 0.0, TAU, 28, Color(0.68, 0.62, 0.52, 0.22), 1.0)
			var rot_base := anim_t * 0.28 + float(str(sid).hash() % 360) * 0.01745
			for k in range(12):
				var ang_a := rot_base + float(k) * (TAU / 12.0)
				var rr := belt_r + (1.4 if (k % 2) == 0 else -1.2)
				var ap := sp + Vector2(cos(ang_a), sin(ang_a)) * rr
				draw_circle(ap, 1.5 if (k % 3) == 0 else 1.1, Color(0.78, 0.72, 0.60, 0.62))
		if owner_id == "neutral" and MinorPolitiesType.is_minor_polity(str(sid)):
			var mp_draw := MinorPolitiesType.get_polity(state, str(sid))
			var pat_f := str(mp_draw.get("patron_faction", ""))
			if pat_f != "":
				var p_col := StrategicStateType.faction_color(pat_f)
				draw_arc(sp, base_r + 8.5, 0.0, TAU, 24, Color(p_col.r, p_col.g, p_col.b, 0.90), 2.0)
				var pat_tag := "ALLY" if pat_f == state.player_faction else str((StrategicStateType.FACTION_DEFS.get(pat_f, {}) as Dictionary).get("short", pat_f))
				draw_string(font, sp + Vector2(-36.0, -base_r - 12.0), pat_tag, HORIZONTAL_ALIGNMENT_CENTER, 72.0, GameSettingsType.scaled_px(8), p_col)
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
		if bool(s.get("pirate_base_alive", false)) and bool(s.get("den_discovered", false)):
			var p_pulse := 0.65 + 0.35 * sin(anim_t * 4.5)
			var pr := base_r + 7.5 + 2.0 * sin(anim_t * 4.5)
			var pcol := Color(1.0, 0.32, 0.86, 0.95 * p_pulse)
			draw_arc(sp, pr, 0.0, TAU, 20, pcol, 2.0)
			draw_line(sp + Vector2(-pr - 3.0, 0.0), sp + Vector2(-pr + 3.0, 0.0), pcol, 1.5)
			draw_line(sp + Vector2(pr - 3.0, 0.0), sp + Vector2(pr + 3.0, 0.0), pcol, 1.5)
			draw_string(font, sp + Vector2(-42.0, -base_r - 12.0), "PIRATE BASE", HORIZONTAL_ALIGNMENT_CENTER, 84.0, GameSettingsType.scaled_px(9), Color(1.0, 0.48, 0.92, 0.95))
		var lbl := str(s["name"])
		draw_string(font, sp + Vector2(-42.0, base_r + 14.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 84.0, GameSettingsType.scaled_px(11), Color(0.92, 0.96, 1.0, 0.92))
	# Build 112: Autonomous Civilian Traders (amber diamonds) & Frontier Prospectors (teal survey pips)
	for civ_item in state.civilian_ships:
		if typeof(civ_item) != TYPE_DICTIONARY:
			continue
		var cd: Dictionary = civ_item
		var cp_sc := _world_to_screen(Vector2(cd.get("world_pos", Vector2.ZERO)))
		var is_prosp := str(cd.get("kind", "trader")) == "prospector"
		var c_col := Color(0.38, 0.95, 0.88, 0.88) if is_prosp else Color(1.0, 0.78, 0.34, 0.82)
		var cr := 3.6 if is_prosp else 3.1
		var c_poly := PackedVector2Array([cp_sc + Vector2(0, -cr), cp_sc + Vector2(cr, 0), cp_sc + Vector2(0, cr), cp_sc + Vector2(-cr, 0)])
		draw_colored_polygon(c_poly, c_col)
		if is_prosp and float(cd.get("survey_days", 0.0)) > 0.0:
			var sr_r := 6.0 + 4.5 * fmod(anim_t * 0.9, 1.0)
			draw_arc(cp_sc, sr_r, 0.0, TAU, 14, Color(0.38, 0.95, 0.88, 0.55), 1.2)
	# Build 112: Physical Military Logistics Convoys (faction cargo-square badges + dotted route)
	for cid in state.convoys.keys():
		var cnv: Dictionary = state.convoys[cid]
		var c_fac := str(cnv.get("faction", ""))
		var c_col := StrategicStateType.faction_color(c_fac)
		var cp_s := _world_to_screen(Vector2(cnv.get("world_pos", Vector2.ZERO)))
		if str(cnv.get("transit_to", "")) == "":
			cp_s += Vector2(0.0, 14.0)
		if c_fac == state.player_faction and str(cnv.get("target_sys_id", "")) != "" and state.systems.has(str(cnv["target_sys_id"])):
			var dst_p := _world_to_screen(Vector2((state.systems[str(cnv["target_sys_id"])] as Dictionary)["pos"]))
			draw_dashed_line(cp_s, dst_p, Color(c_col.r, c_col.g, c_col.b, 0.38), 1.4, 5.0, false)
		var is_load_c := str(cnv.get("status", "transit")) == "loading"
		var is_pax_c := bool(cnv.get("is_pax", false))
		var pax_col := Color(0.35, 0.96, 1.0)
		var badge_col := Color(1.0, 0.85, 0.36) if is_load_c else (pax_col if is_pax_c else c_col)
		var tag_txt := ("PAX·L" if is_pax_c else "LOAD") if is_load_c else ("PAX" if is_pax_c else "CNV")
		if is_pax_c:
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
	# Fleets (orbiting & in transit)
	for fid in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid]
		if (flt["ships"] as Array).is_empty():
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
		elif str(flt.get("sync_op_id", "")) != "" or sync_selected_ids.has(str(fid)):
			draw_arc(fp, 12.0, 0.0, TAU, 20, Color(1.0, 0.88, 0.38, 0.90), 1.5)
		if is_q_disg:
			draw_string(font, fp + Vector2(11.0, 4.0), "%d Q-MERCH" % (flt["ships"] as Array).size(), HORIZONTAL_ALIGNMENT_LEFT, -1, GameSettingsType.scaled_px(9), Color(1.0, 0.82, 0.34, 0.98))
		else:
			draw_string(font, fp + Vector2(9.0, 4.0), "%d" % (flt["ships"] as Array).size(), HORIZONTAL_ALIGNMENT_LEFT, -1, GameSettingsType.scaled_px(10), fcol)
