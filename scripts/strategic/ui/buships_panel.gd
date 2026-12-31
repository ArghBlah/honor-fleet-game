# Build 109 (Slice 2): BuShips UI Panel — Shipyards, Slipway Expansion, Build Queues & Drydock.
class_name BuShipsPanel
extends VBoxContainer

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const BuShipsType = preload("res://scripts/strategic/buships_system.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const BuResType = preload("res://scripts/strategic/bures_system.gd")
const EmpireIdentityType = preload("res://scripts/strategic/empire_identity.gd")
const ShipDesignerPanelType = preload("res://scripts/strategic/ui/ship_designer_panel.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const ShipSpriteLibraryType = preload("res://scripts/ui/ship_sprite_library.gd")
const CicPagedListType = preload("res://scripts/ui/cic_paged_list.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const UiAudioType = preload("res://scripts/audio/ui_audio.gd")

signal changed(msg: String)
signal inspect_ship_requested(ship_uid: String)

var state: StrategicStateType
var _bound_state_id := 0
var selected_yard_sys := ""
var selected_target_fleet := ""
var mode := "yards"   # "yards" | "designer"
var hide_unbuildable := false
var era_filter := "all"   # "all" | "era1" | "era2" | "era3"

var mode_yards_btn: Button
var mode_designer_btn: Button
var yards_view: VBoxContainer
var designer_panel: ShipDesignerPanelType
var yard_selector_row: HBoxContainer
var yard_info_lbl: Label
var slipway_pips: CicWidgetsType.LevelPips
var expand_btn: Button
var tier_btn: Button
var charter_btn: Button
var privateer_btn: Button
var fleet_opt: OptionButton
var hide_locked_btn: Button
var era_filter_btns: Dictionary = {}
var _catalog_panel: PanelContainer
var cat_pager: CicPagedListType
var catalog_box: VBoxContainer
var queue_pager: CicPagedListType
var queue_box: VBoxContainer
var drydock_header_lbl: Label
var pipeline_bar: HBoxContainer
var drydock_pager: CicPagedListType
var drydock_box: VBoxContainer


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)


func _ready() -> void:
	_build_ui()
	resized.connect(_on_panel_resized)


func _card_style(border: Color = Color(0.24, 0.48, 0.68, 0.7)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.09, 0.92)
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	return sb


func _build_ui() -> void:
	var mode_bar := HBoxContainer.new()
	mode_bar.add_theme_constant_override("separation", 8)
	add_child(mode_bar)
	mode_yards_btn = Button.new()
	mode_yards_btn.text = "Shipyards & Drydock"
	mode_yards_btn.pressed.connect(func() -> void:
		UiAudioType.play_cue("tab_switch")
		mode = "yards"
		refresh(state)
	)
	mode_bar.add_child(mode_yards_btn)
	mode_designer_btn = Button.new()
	mode_designer_btn.text = "Modular Ship Designer"
	mode_designer_btn.pressed.connect(func() -> void:
		UiAudioType.play_cue("tab_switch")
		mode = "designer"
		refresh(state)
	)
	mode_bar.add_child(mode_designer_btn)

	yards_view = VBoxContainer.new()
	yards_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yards_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	yards_view.add_theme_constant_override("separation", 8)
	add_child(yards_view)

	designer_panel = ShipDesignerPanelType.new()
	designer_panel.visible = false
	designer_panel.design_saved.connect(func(msg: String) -> void:
		changed.emit(msg)
	)
	add_child(designer_panel)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	yards_view.add_child(top)
	yard_selector_row = HBoxContainer.new()
	yard_selector_row.add_theme_constant_override("separation", 6)
	top.add_child(yard_selector_row)
	yard_info_lbl = Label.new()
	yard_info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yard_info_lbl.add_theme_color_override("font_color", Color(0.65, 0.92, 1.0))
	top.add_child(yard_info_lbl)

	slipway_pips = CicWidgetsType.LevelPips.new(0, BuShipsType.MAX_SLIPS_PER_YARD, Color(0.50, 1.0, 0.72))
	slipway_pips.visible = false
	top.add_child(slipway_pips)

	expand_btn = Button.new()
	expand_btn.text = "Expand Slipways (+1)"
	expand_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.68))
	expand_btn.pressed.connect(func() -> void:
		if state == null or selected_yard_sys == "":
			return
		var res := BuShipsType.expand_shipyard_slips(state, state.player_faction, selected_yard_sys)
		UiAudioType.play_cue("drydock_order" if bool(res.get("ok", false)) else "reject_thud")
		changed.emit(str(res.get("msg", "")))
	)
	top.add_child(expand_btn)

	tier_btn = Button.new()
	tier_btn.text = "Upgrade -> Capital Yard"
	tier_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	tier_btn.pressed.connect(func() -> void:
		if state == null or selected_yard_sys == "":
			return
		var res := BuShipsType.upgrade_shipyard_tier(state, state.player_faction, selected_yard_sys)
		UiAudioType.play_cue("drydock_order" if bool(res.get("ok", false)) else "reject_thud")
		changed.emit(str(res.get("msg", "")))
	)
	top.add_child(tier_btn)

	charter_btn = Button.new()
	charter_btn.text = "Charter Yard"
	charter_btn.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
	charter_btn.pressed.connect(func() -> void:
		if state == null or selected_yard_sys == "":
			return
		var res := BuShipsType.charter_private_yard(state, state.player_faction, selected_yard_sys)
		UiAudioType.play_cue("drydock_order" if bool(res.get("ok", false)) else "reject_thud")
		changed.emit(str(res.get("msg", "")))
	)
	top.add_child(charter_btn)

	privateer_btn = Button.new()
	privateer_btn.text = "Hire Privateers"
	privateer_btn.add_theme_color_override("font_color", Color(0.45, 0.96, 0.68))
	privateer_btn.visible = false
	privateer_btn.pressed.connect(func() -> void:
		if state == null:
			return
		var res := BuShipsType.hire_privateer_squadron(state, state.player_faction, selected_yard_sys)
		UiAudioType.play_cue("drydock_order" if bool(res.get("ok", false)) else "reject_thud")
		changed.emit(str(res.get("msg", "")))
	)
	top.add_child(privateer_btn)

	var cols := HBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	yards_view.add_child(cols)

	# Left: Hull Construction Catalog
	var left_p := PanelContainer.new()
	_catalog_panel = left_p
	left_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_p.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.28, 0.56, 0.78, 0.82), 0.0, 3, 10.0, 8.0))
	cols.add_child(left_p)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	left_p.add_child(lv)
	var lh_strip := CicWidgetsType.make_header_strip(Color(0.45, 0.88, 1.0), 8.0, 5.0)
	lv.add_child(lh_strip)
	var lh := HBoxContainer.new()
	lh.add_theme_constant_override("separation", 6)
	lh_strip.add_child(lh)
	var ll := Label.new()
	ll.text = "COMMISSION NEW WARSHIPS"
	ll.add_theme_font_size_override("font_size", 14)
	ll.add_theme_color_override("font_color", Color(0.55, 0.90, 1.0))
	ll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CicThemeType.apply_bold(ll)
	lh.add_child(ll)
	hide_locked_btn = Button.new()
	hide_locked_btn.text = "Hide Locked"
	hide_locked_btn.toggle_mode = true
	hide_locked_btn.button_pressed = hide_unbuildable
	hide_locked_btn.add_theme_font_size_override("font_size", 11)
	hide_locked_btn.tooltip_text = "Hide ships that cannot yet be built due to BuRes tech or Tier 2 shipyard requirements."
	hide_locked_btn.toggled.connect(func(pressed: bool) -> void:
		hide_unbuildable = pressed
		if state != null:
			refresh(state)
	)
	lh.add_child(hide_locked_btn)
	var fl_lbl := Label.new()
	fl_lbl.text = "Assign to:"
	fl_lbl.add_theme_font_size_override("font_size", 11)
	lh.add_child(fl_lbl)
	fleet_opt = OptionButton.new()
	fleet_opt.custom_minimum_size = Vector2(165.0, 0.0)
	fleet_opt.item_selected.connect(func(idx: int) -> void:
		selected_target_fleet = str(fleet_opt.get_item_metadata(idx))
	)
	lh.add_child(fleet_opt)
	cat_pager = CicPagedListType.new(10, 1, 4)
	cat_pager.attach_pager_to(lh)
	var era_bar := HBoxContainer.new()
	era_bar.add_theme_constant_override("separation", 5)
	lv.add_child(era_bar)
	var era_lbl := Label.new()
	era_lbl.text = "Era Filter:"
	era_lbl.add_theme_font_size_override("font_size", 11)
	era_lbl.add_theme_color_override("font_color", Color(0.68, 0.80, 0.90))
	era_bar.add_child(era_lbl)
	var era_defs: Array = [
		{"id": "all", "label": "All"},
		{"id": "era1", "label": "Era I (Treaty)"},
		{"id": "era2", "label": "Era II (Wallers)"},
		{"id": "era3", "label": "Era III (Pods/CLAC)"},
	]
	for ed_raw in era_defs:
		var ed: Dictionary = ed_raw
		var eid := str(ed["id"])
		var eb := Button.new()
		eb.text = str(ed["label"])
		eb.add_theme_font_size_override("font_size", 11)
		eb.custom_minimum_size = Vector2(0.0, 22.0)
		var cap_eid := eid
		eb.pressed.connect(func() -> void:
			era_filter = cap_eid
			if state != null:
				refresh(state)
		)
		era_bar.add_child(eb)
		era_filter_btns[eid] = eb
	lv.add_child(cat_pager)
	catalog_box = cat_pager.content_box as VBoxContainer

	# Right: Active Slipways Queue + Drydock Repairs
	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 8)
	cols.add_child(right_v)

	var qp := PanelContainer.new()
	qp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	qp.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.32, 0.72, 0.56, 0.82), 0.0, 3, 10.0, 8.0))
	right_v.add_child(qp)
	var qv := VBoxContainer.new()
	qv.add_theme_constant_override("separation", 6)
	qp.add_child(qv)
	var qh_strip := CicWidgetsType.make_header_strip(Color(0.50, 1.0, 0.72), 8.0, 5.0)
	qv.add_child(qh_strip)
	var qh := HBoxContainer.new()
	qh.add_theme_constant_override("separation", 6)
	qh_strip.add_child(qh)
	var ql := Label.new()
	ql.text = "ACTIVE SLIPWAYS & CONSTRUCTION QUEUE"
	ql.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ql.add_theme_font_size_override("font_size", 14)
	ql.add_theme_color_override("font_color", Color(0.50, 1.0, 0.72))
	CicThemeType.apply_bold(ql)
	qh.add_child(ql)
	queue_pager = CicPagedListType.new(4, 1, 4)
	queue_pager.attach_pager_to(qh)
	qv.add_child(queue_pager)
	queue_box = queue_pager.content_box as VBoxContainer

	var dp := PanelContainer.new()
	dp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dp.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.85, 0.55, 0.30, 0.82), 0.0, 3, 10.0, 8.0))
	right_v.add_child(dp)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 6)
	dp.add_child(dv)
	var dh_strip := CicWidgetsType.make_header_strip(Color(1.0, 0.82, 0.45), 8.0, 5.0)
	dv.add_child(dh_strip)
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 6)
	dh_strip.add_child(dh)
	drydock_header_lbl = Label.new()
	drydock_header_lbl.text = "DRYDOCK & REFIT PIPELINE"
	drydock_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drydock_header_lbl.add_theme_font_size_override("font_size", 14)
	drydock_header_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45))
	CicThemeType.apply_bold(drydock_header_lbl)
	dh.add_child(drydock_header_lbl)
	drydock_pager = CicPagedListType.new(4, 1, 4)
	drydock_pager.attach_pager_to(dh)
	pipeline_bar = HBoxContainer.new()
	pipeline_bar.add_theme_constant_override("separation", 6)
	pipeline_bar.visible = false
	dv.add_child(pipeline_bar)
	dv.add_child(drydock_pager)
	drydock_box = drydock_pager.content_box as VBoxContainer


func reset_for_state(st: StrategicStateType) -> void:
	state = st
	_bound_state_id = st.get_instance_id() if st != null else 0
	selected_yard_sys = ""
	selected_target_fleet = ""
	mode = "yards"
	if designer_panel != null:
		designer_panel.reset_working_design()
	if cat_pager != null:
		cat_pager.reset_page()
	if queue_pager != null:
		queue_pager.reset_page()
	if drydock_pager != null:
		drydock_pager.reset_page()


func refresh(st: StrategicStateType) -> void:
	if st != null:
		var inst_id := st.get_instance_id()
		if _bound_state_id != 0 and inst_id != _bound_state_id:
			selected_yard_sys = ""
			selected_target_fleet = ""
			if designer_panel != null:
				designer_panel.reset_working_design()
		_bound_state_id = inst_id
	else:
		_bound_state_id = 0
		selected_yard_sys = ""
		selected_target_fleet = ""
	state = st
	if state == null or yard_selector_row == null:
		return
	var in_des := (mode == "designer")
	yards_view.visible = not in_des
	designer_panel.visible = in_des
	mode_yards_btn.modulate = Color(0.45, 1.0, 0.72) if not in_des else Color(0.78, 0.84, 0.92)
	mode_designer_btn.modulate = Color(0.45, 1.0, 0.72) if in_des else Color(0.78, 0.84, 0.92)
	if in_des:
		designer_panel.refresh(state)
		return
	var pf := state.player_faction
	CicWidgetsType.clear_children(yard_selector_row)
	var owned_yards: Array = []
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		if str(s.get("owner", "")) == pf and bool(s.get("shipyard", false)):
			owned_yards.append(s)
	if owned_yards.is_empty():
		selected_yard_sys = ""
		selected_target_fleet = ""
		yard_info_lbl.text = "No friendly shipyards under your control!"
		if slipway_pips != null:
			slipway_pips.visible = false
		expand_btn.visible = false
		tier_btn.visible = false
		if charter_btn != null:
			charter_btn.visible = false
		if fleet_opt != null:
			fleet_opt.clear()
		CicWidgetsType.clear_children(catalog_box)
		CicWidgetsType.clear_children(queue_box)
		CicWidgetsType.clear_children(drydock_box)
		var no_cat := Label.new()
		no_cat.text = "Recapture or construct a friendly shipyard to commission warships."
		no_cat.add_theme_font_size_override("font_size", 11)
		no_cat.add_theme_color_override("font_color", Color(0.85, 0.62, 0.58))
		catalog_box.add_child(no_cat)
		var no_q := Label.new()
		no_q.text = "No active slipways."
		no_q.add_theme_font_size_override("font_size", 11)
		no_q.add_theme_color_override("font_color", Color(0.65, 0.75, 0.84))
		queue_box.add_child(no_q)
		var no_d := Label.new()
		no_d.text = "No friendly drydocks available."
		no_d.add_theme_font_size_override("font_size", 11)
		no_d.add_theme_color_override("font_color", Color(0.65, 0.75, 0.84))
		drydock_box.add_child(no_d)
		if cat_pager != null:
			cat_pager.sync_pages()
		if queue_pager != null:
			queue_pager.sync_pages()
		if drydock_pager != null:
			drydock_pager.sync_pages()
		GameSettingsType.apply_scale_to_tree(self)
		return
	var found_cur := false
	for y in owned_yards:
		if str((y as Dictionary)["id"]) == selected_yard_sys:
			found_cur = true
			break
	if not found_cur:
		selected_yard_sys = str((owned_yards[0] as Dictionary)["id"])
	for y in owned_yards:
		var yd: Dictionary = y
		var ysid := str(yd["id"])
		var yb := Button.new()
		yb.text = "%s (%s)" % [str(yd["yard_name"]), str(yd["name"])]
		yb.modulate = Color(0.45, 1.0, 0.72) if ysid == selected_yard_sys else Color(0.80, 0.86, 0.92)
		var cap_sid := ysid
		yb.pressed.connect(func() -> void:
			selected_yard_sys = cap_sid
			if queue_pager != null:
				queue_pager.reset_page()
			if drydock_pager != null:
				drydock_pager.reset_page()
			refresh(state)
		)
		yard_selector_row.add_child(yb)

	var sys: Dictionary = state.systems[selected_yard_sys]
	var tier := int(sys.get("yard_tier", 1))
	var slips := int(sys.get("build_slips", 2))
	var eff_slips: int = BuShipsType.effective_slip_capacity(sys)
	var ch_rem: float = float(sys.get("charter_days_left", 0.0))
	var ch_active: bool = BuShipsType.is_charter_active(sys)
	var used := BuShipsType.active_slips_used(sys)
	var spd := BuShipsType.yard_speed_mult(state, sys, pf)
	var emp: Dictionary = state.empires[pf]
	var bp := BuPersType.ensure_empire_bupers(state, pf)
	var ch_tag: String = " (+1 Charter %dd)" % ceili(ch_rem) if ch_active else ""
	yard_info_lbl.text = "Tier %d %s  ·  Slipways: %d/%d%s  ·  Speed: %.0f%%  ·  Crew: %d" % [
		tier, "Capital Yard" if tier >= 2 else "Cruiser Yard", used, eff_slips, ch_tag, spd * 100.0, int(bp["crew_pool"])]
	if slipway_pips != null:
		slipway_pips.level = used
		slipway_pips.max_level = maxi(1, eff_slips)
		slipway_pips.accent = Color(0.50, 1.0, 0.72) if used < eff_slips else Color(1.0, 0.80, 0.36)
		slipway_pips.tooltip_text = "Slipway Occupancy: %d of %d slipways active at %s%s." % [used, eff_slips, str(sys.get("yard_name", sys.get("name", "Shipyard"))), ch_tag]
		slipway_pips.visible = true
		slipway_pips.queue_redraw()

	var exp_c := BuShipsType.expand_slip_cost(slips)
	expand_btn.visible = true
	if slips >= BuShipsType.MAX_SLIPS_PER_YARD:
		expand_btn.text = "Max Slipways (%d)" % BuShipsType.MAX_SLIPS_PER_YARD
		expand_btn.disabled = true
	else:
		expand_btn.text = "Expand Slipways +1 (%d Cr, %d Spr)" % [int(exp_c["cr"]), int(exp_c["spares"])]
		expand_btn.disabled = (float(emp["treasury"]) < float(exp_c["cr"]) or int(emp["spares"]) < int(exp_c["spares"]))

	if tier >= 2:
		tier_btn.visible = false
	else:
		tier_btn.visible = true
		tier_btn.text = "Upgrade -> Capital Yard (%d Cr, %d Spr)" % [BuShipsType.UPGRADE_TIER2_CR, BuShipsType.UPGRADE_TIER2_SPARES]
		tier_btn.disabled = (float(emp["treasury"]) < float(BuShipsType.UPGRADE_TIER2_CR) or int(emp["spares"]) < BuShipsType.UPGRADE_TIER2_SPARES)

	if charter_btn != null:
		charter_btn.visible = true
		var cname: String = BuShipsType.private_charter_name(pf)
		var c_cost: int = BuShipsType.private_charter_cost(pf)
		var disc_pct: int = roundi((1.0 - BuShipsType.private_charter_escort_discount(pf)) * 100.0)
		if ch_rem > BuShipsType.PRIVATE_CHARTER_RENEW_WINDOW:
			charter_btn.text = "Charter Active (%dd)" % ceili(ch_rem)
			charter_btn.disabled = true
			charter_btn.tooltip_text = "%s contracted at %s (%d days left):\n• +1 temporary construction slipway\n• +20%% build & drydock repair speed\n• -%d%% Credit cost on Era I/II escorts & cruisers (1-slip hulls)\nRenewable when <=60d remain." % [cname, str(sys.get("yard_name", "Shipyard")), ceili(ch_rem), disc_pct]
		else:
			var act_lbl: String = "Renew Charter" if ch_active else "Charter Yard"
			charter_btn.text = "%s (%d Cr)" % [act_lbl, c_cost]
			charter_btn.disabled = float(emp["treasury"]) < float(c_cost)
			charter_btn.tooltip_text = "Contract %s for 1 year (%d Cr, 360 days):\n• +1 temporary construction slipway\n• +20%% build & drydock repair speed\n• -%d%% Credit cost on Era I/II escorts & cruisers (1-slip hulls)." % [cname, c_cost, disc_pct]
	if privateer_btn != null:
		var can_priv: bool = EmpireIdentityType.get_bool(pf, "can_hire_privateers", false)
		privateer_btn.visible = can_priv
		if can_priv:
			var p_cost: int = EmpireIdentityType.get_int(pf, "privateer_cost", 320)
			var p_cd: float = BuShipsType.privateer_cooldown_remaining(state, pf)
			if p_cd > 0.01:
				privateer_btn.text = "Privateers (%dd)" % ceili(p_cd)
				privateer_btn.disabled = true
			else:
				privateer_btn.text = "Hire Privateers (%d Cr)" % p_cost
				privateer_btn.disabled = float(emp["treasury"]) < float(p_cost)
			privateer_btn.tooltip_text = "Silesian Shadow Fleet: Commission an instant combat-ready Privateer Squadron (1 Light Cruiser + 1 Destroyer, shakedown complete) at this shipyard (%d Cr, 180-day cooldown)." % p_cost

	# Build 271: Target fleet dropdown lists ALL active player fleets for automatic delivery (+ Reserve Fleet fallback)
	fleet_opt.clear()
	fleet_opt.tooltip_text = "Deliver newly commissioned warships to any active fleet. If the fleet is elsewhere, the ship transits automatically; if the fleet is lost before completion, it joins a Reserve Fleet."
	fleet_opt.add_item("Local Orbit / Reserve Fleet")
	fleet_opt.set_item_metadata(0, "")
	var local_flts: Array = []
	var remote_flts: Array = []
	for fid_f in state.fleets.keys():
		var flt_f: Dictionary = state.fleets[fid_f]
		if str(flt_f.get("faction", "")) != pf:
			continue
		if str(flt_f.get("delivery_target_fleet_id", "")) != "":
			continue
		if str(flt_f.get("transit_to", "")) == "" and str(flt_f.get("system_id", "")) == selected_yard_sys:
			local_flts.append(flt_f)
		else:
			remote_flts.append(flt_f)
	var sel_idx := 0
	var idx_i := 1
	for flt_l in local_flts:
		var fl_d: Dictionary = flt_l
		fleet_opt.add_item("%s (%d · At Yard)" % [str(fl_d["name"]), (fl_d["ships"] as Array).size()])
		fleet_opt.set_item_metadata(idx_i, str(fl_d["id"]))
		if str(fl_d["id"]) == selected_target_fleet:
			sel_idx = idx_i
		idx_i += 1
	for flt_r in remote_flts:
		var fr_d: Dictionary = flt_r
		var loc_tag: String = ""
		if str(fr_d.get("transit_to", "")) != "":
			var t_sys: String = str((state.systems.get(str(fr_d["transit_to"]), {}) as Dictionary).get("name", "Transit"))
			loc_tag = "-> %s" % t_sys
		else:
			var c_sys: String = str((state.systems.get(str(fr_d["system_id"]), {}) as Dictionary).get("name", "?"))
			loc_tag = "@ %s" % c_sys
		fleet_opt.add_item("%s (%d · %s)" % [str(fr_d["name"]), (fr_d["ships"] as Array).size(), loc_tag])
		fleet_opt.set_item_metadata(idx_i, str(fr_d["id"]))
		if str(fr_d["id"]) == selected_target_fleet:
			sel_idx = idx_i
		idx_i += 1
	fleet_opt.select(sel_idx)
	selected_target_fleet = str(fleet_opt.get_item_metadata(sel_idx))

	_refresh_catalog(sys, emp, bp, spd)
	_refresh_queue(sys, spd)
	_refresh_drydock(sys, spd)
	GameSettingsType.apply_scale_to_tree(self)


# Build 368: Crisp 76x36 Milspec-framed warship thumbnail for BuShips catalog & slipway queue cards.
func _make_ship_thumb(cid: String, tons: int, dimmed: bool = false) -> Control:
	if state == null:
		return null
	var fac: String = ShipSpriteLibraryType.resolve_faction({}, str(state.player_faction))
	var tier: String = ShipSpriteLibraryType.resolve_tier({"class_id": cid}, tons, false)
	var tex: Texture2D = ShipSpriteLibraryType.load_sprite(fac, tier, cid)
	if tex == null:
		return null
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(76.0, 36.0)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.05, 0.08, 0.13, 0.94) if dimmed else Color(0.02, 0.04, 0.07, 0.92)
	fsb.border_color = Color(0.46, 0.44, 0.34, 0.54) if dimmed else Color(0.24, 0.48, 0.68, 0.45)
	fsb.set_border_width_all(1)
	fsb.set_corner_radius_all(2)
	fsb.content_margin_left = 3.0
	fsb.content_margin_right = 3.0
	fsb.content_margin_top = 2.0
	fsb.content_margin_bottom = 2.0
	frame.add_theme_stylebox_override("panel", fsb)
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(70.0, 32.0)
	if dimmed:
		tr.modulate = Color(0.86, 0.89, 0.94, 0.86)
	frame.add_child(tr)
	return frame


func _refresh_catalog(sys: Dictionary, emp: Dictionary, bp: Dictionary, spd: float) -> void:
	CicWidgetsType.clear_children(catalog_box)
	var fdef: Dictionary = StrategicStateType.FACTION_DEFS[state.player_faction]
	var pool: Array = []
	# Show player-designed custom warship classes first!
	for did in state.custom_designs.keys():
		var cd: Dictionary = state.custom_designs[did]
		if str(cd.get("faction", "")) == state.player_faction:
			pool.append(str(did))
	for raw_cid in (fdef.get("ship_pool", []) as Array):
		pool.append(str(raw_cid))
	if hide_locked_btn != null:
		hide_locked_btn.set_pressed_no_signal(hide_unbuildable)
		hide_locked_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.72) if hide_unbuildable else Color(0.84, 0.90, 0.96))
	for eid_k in era_filter_btns.keys():
		var eb: Button = era_filter_btns[eid_k]
		var is_sel: bool = (str(eid_k) == era_filter)
		eb.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42) if is_sel else Color(0.76, 0.86, 0.94))
	var yard_t := int(sys.get("yard_tier", 1))
	var crew_avail := int(bp.get("crew_pool", 0))
	var shown_cnt := 0
	for raw_cid in pool:
		var cid := str(raw_cid)
		var is_custom := state.custom_designs.has(cid)
		var spec := BuShipsType.class_spec_for_state(state, cid, state.player_faction)
		var u_stat: Dictionary = BuResType.hull_unlock_status(emp, spec)
		var hull_era := int(u_stat.get("era", 1))
		var tech_locked := not bool(u_stat.get("unlocked", true))
		var req_t := int(spec["min_yard_tier"])
		var yard_locked := yard_t < req_t
		if hide_unbuildable and (tech_locked or yard_locked):
			continue
		if era_filter == "era1" and hull_era != 1:
			continue
		elif era_filter == "era2" and hull_era != 2:
			continue
		elif era_filter == "era3" and hull_era < 3:
			continue
		shown_cnt += 1
		var cr_c := roundi(BuShipsType.ship_credit_cost_at_yard(state, sys, cid, state.player_faction))
		var has_ch_disc: bool = BuShipsType.is_charter_active(sys) and int(spec.get("era_tier", 1)) <= 2 and int(spec.get("slip_weight", 1)) <= 1
		var ch_disc_pct: int = roundi((1.0 - BuShipsType.private_charter_escort_discount(state.player_faction)) * 100.0)
		var disc_tag := (" [-%d%% Charter]" % ch_disc_pct) if has_ch_disc else ""
		var sp_c := int(spec["cost_spares"])
		var crew_c := int(spec["crew_req"])
		var eff_days := roundi(BuShipsType.effective_build_days(state, float(spec["build_days"])) / maxf(0.25, spd))
		var slip_w := int(spec["slip_weight"])
		var pc := PanelContainer.new()
		var card_col := Color(0.85, 0.72, 0.30, 0.86) if is_custom else (Color(0.54, 0.42, 0.24, 0.72) if (tech_locked or yard_locked) else Color(0.24, 0.44, 0.62, 0.76))
		pc.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(card_col, 0.18 if is_custom else 0.0, 3, 10.0, 7.0))
		catalog_box.add_child(pc)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		pc.add_child(hb)
		var thumb_c: Control = _make_ship_thumb(cid, int(spec.get("tons", 0)), tech_locked or yard_locked)
		if thumb_c != null:
			hb.add_child(thumb_c)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(vb)
		var ctag := " [CUSTOM]" if is_custom else ""
		var l1 := Label.new()
		l1.text = "%s%s  (%d kt · %d slip%s · %dd)" % [
			state.class_label_for(cid), ctag, roundi(float(spec["tons"]) / 1000.0),
			slip_w, "" if slip_w == 1 else "s", eff_days]
		l1.add_theme_font_size_override("font_size", 13)
		l1.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45) if is_custom else (Color(0.76, 0.78, 0.82) if (tech_locked or yard_locked) else Color(0.88, 0.95, 1.0)))
		CicThemeType.apply_bold(l1)
		vb.add_child(l1)
		var lock_tags := PackedStringArray()
		if tech_locked:
			var bdg := str(u_stat.get("badge", "[Tech Locked]"))
			lock_tags.append(bdg)
		if yard_locked:
			lock_tags.append("[Needs T2 Yard]")
		var crew_short := maxi(0, crew_c - crew_avail)
		var crew_hint := "" if (tech_locked or yard_locked or crew_short <= 0) else ("   [Mothball old hull to free %d ratings]" % crew_short)
		var lock_str: String = ("   " + " ".join(lock_tags)) if not lock_tags.is_empty() else crew_hint
		var l2 := Label.new()
		l2.text = "Cost: %d Cr%s · %d Spares · %d Crew   |   Upkeep: %d Cr/yr%s" % [
			cr_c, disc_tag, sp_c, crew_c, int(spec["upkeep_cr"]), lock_str]
		l2.add_theme_font_size_override("font_size", 11)
		l2.add_theme_color_override("font_color", Color(1.0, 0.78, 0.32) if (not lock_tags.is_empty() or crew_short > 0) else Color(0.70, 0.82, 0.92))
		vb.add_child(l2)
		var qbtn := Button.new()
		qbtn.text = "Queue Hull"
		var can_afford: bool = (not tech_locked and not yard_locked and float(emp["treasury"]) >= float(cr_c) and int(emp["spares"]) >= sp_c and crew_avail >= crew_c)
		qbtn.disabled = not can_afford
		if not can_afford:
			if tech_locked:
				qbtn.tooltip_text = "Locked: %s" % str(u_stat.get("reason", "Requires additional BuRes research."))
			elif yard_locked:
				qbtn.tooltip_text = "Locked: requires a Tier 2 Capital Shipyard."
			elif float(emp["treasury"]) < float(cr_c):
				qbtn.tooltip_text = "Insufficient Treasury (%d Cr needed)." % cr_c
			elif int(emp["spares"]) < sp_c:
				qbtn.tooltip_text = "Insufficient Spares (%d needed)." % sp_c
			else:
				qbtn.tooltip_text = "Insufficient BuPers Crew Pool (%d needed — mothball an older hull to free %d ratings)." % [crew_c, crew_short]
		var cap_cid := cid
		qbtn.pressed.connect(func() -> void:
			var res := BuShipsType.queue_ship(state, state.player_faction, selected_yard_sys, cap_cid, selected_target_fleet)
			UiAudioType.play_cue("keel_laid" if bool(res.get("ok", false)) else "reject_thud")
			changed.emit(str(res.get("msg", "")))
		)
		hb.add_child(qbtn)
	if shown_cnt == 0:
		var empty_l := Label.new()
		empty_l.text = "No warships match this filter — turn off 'Hide Locked' or switch Era Filter."
		empty_l.add_theme_font_size_override("font_size", 12)
		empty_l.add_theme_color_override("font_color", Color(0.70, 0.80, 0.90))
		catalog_box.add_child(empty_l)
	if cat_pager != null:
		_sync_catalog_page_capacity()
		cat_pager.sync_pages()


func _sync_catalog_page_capacity() -> void:
	if cat_pager == null:
		return
	var avail_h: float = 0.0
	if _catalog_panel != null and _catalog_panel.size.y > 120.0:
		avail_h = _catalog_panel.size.y - 82.0
	elif is_inside_tree():
		avail_h = maxf(330.0, get_viewport_rect().size.y - 318.0)
	else:
		avail_h = 330.0
	var row_h: float = roundf(48.0 * GameSettingsType.text_scale()) + 4.0
	var per_page: int = clampi(int(floor(avail_h / maxf(40.0, row_h))), 6, 18)
	cat_pager.items_per_page = per_page


func _on_panel_resized() -> void:
	if cat_pager == null or not visible or mode != "yards":
		return
	var prev_cap: int = cat_pager.items_per_page
	_sync_catalog_page_capacity()
	if cat_pager.items_per_page != prev_cap:
		cat_pager.sync_pages()


func _refresh_queue(sys: Dictionary, spd: float) -> void:
	CicWidgetsType.clear_children(queue_box)
	var q: Array = sys.get("build_queue", [])
	if q.is_empty():
		var e := Label.new()
		e.text = "Slipways idle. Queue hulls from the catalog on the left."
		e.add_theme_font_size_override("font_size", 11)
		e.add_theme_color_override("font_color", Color(0.65, 0.75, 0.84))
		queue_box.add_child(e)
		if queue_pager != null:
			queue_pager.sync_pages()
		return
	var max_slips := BuShipsType.effective_slip_capacity(sys)
	var used_s := 0
	for i in range(q.size()):
		var job: Dictionary = q[i]
		var w := int(job.get("slip_weight", 1))
		var active := (used_s == 0 or used_s + w <= max_slips)
		if active:
			used_s += w
		var done := float(job.get("days_done", 0.0))
		var tot := maxf(1.0, float(job.get("days_total", 90.0)))
		var pct := clampf(100.0 * done / tot, 0.0, 100.0)
		var eta := roundi(maxf(0.0, tot - done) / maxf(0.25, spd))
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.38, 0.85, 0.58, 0.86) if active else Color(0.35, 0.42, 0.52, 0.68), 0.18 if active else 0.0, 3, 10.0, 7.0))
		queue_box.add_child(pc)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		pc.add_child(hb)
		var j_cid: String = str(job.get("class_id", ""))
		var j_spec: Dictionary = BuShipsType.class_spec_for_state(state, j_cid, state.player_faction)
		var j_thumb: Control = _make_ship_thumb(j_cid, int(j_spec.get("tons", 0)), not active)
		if j_thumb != null:
			hb.add_child(j_thumb)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(vb)
		var st_tag := "BUILDING (%d%% · %dd left)" % [roundi(pct), eta] if active else "WAITING FOR SLIPWAY"
		var j_tfid := str(job.get("target_fleet_id", ""))
		var del_tag := ""
		if j_tfid != "" and j_tfid != "lac_pool":
			if state.fleets.has(j_tfid):
				del_tag = "  -> %s" % str((state.fleets[j_tfid] as Dictionary).get("name", "Fleet"))
			else:
				del_tag = "  -> Reserve Fleet (target lost)"
		var l1 := Label.new()
		l1.text = "#%d  %s  —  %s%s" % [i + 1, state.class_label_for(str(job["class_id"])), st_tag, del_tag]
		l1.add_theme_font_size_override("font_size", 13)
		l1.add_theme_color_override("font_color", Color(0.50, 1.0, 0.72) if active else Color(0.80, 0.84, 0.90))
		CicThemeType.apply_bold(l1)
		vb.add_child(l1)
		var pb := ProgressBar.new()
		pb.min_value = 0.0
		pb.max_value = 100.0
		pb.value = pct
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0.0, 8.0)
		vb.add_child(pb)
		var cap_jid := str(job["id"])
		var up_b := Button.new()
		up_b.text = "Up"
		up_b.disabled = (i == 0)
		up_b.pressed.connect(func() -> void:
			UiAudioType.play_cue("toggle_click")
			BuShipsType.reorder_build(state, selected_yard_sys, cap_jid, -1)
			changed.emit("Reordered shipyard queue.")
		)
		hb.add_child(up_b)
		var dn_b := Button.new()
		dn_b.text = "Dn"
		dn_b.disabled = (i == q.size() - 1)
		dn_b.pressed.connect(func() -> void:
			UiAudioType.play_cue("toggle_click")
			BuShipsType.reorder_build(state, selected_yard_sys, cap_jid, 1)
			changed.emit("Reordered shipyard queue.")
		)
		hb.add_child(dn_b)
		var cn_b := Button.new()
		cn_b.text = "Cancel"
		cn_b.tooltip_text = "Cancel hull and refund 100% if unstarted (75% if under construction) + 100% crew."
		cn_b.pressed.connect(func() -> void:
			var res := BuShipsType.cancel_build(state, state.player_faction, selected_yard_sys, cap_jid)
			UiAudioType.play_cue("toggle_click" if bool(res.get("ok", false)) else "reject_thud")
			changed.emit(str(res.get("msg", "")))
		)
		hb.add_child(cn_b)
	if queue_pager != null:
		queue_pager.sync_pages()


func _refresh_drydock(sys: Dictionary, spd: float) -> void:
	CicWidgetsType.clear_children(drydock_box)
	var pipe: Dictionary = BuShipsType.fleet_upgrade_pipeline_summary(state, state.player_faction, selected_yard_sys)
	var bays_used: int = int(pipe.get("bays_used", 0))
	var bays_max: int = int(pipe.get("bays_max", 1))
	var q_tot: int = int(pipe.get("queued_total", 0))
	if drydock_header_lbl != null:
		var wait_txt: String = " (+%d queued)" % (q_tot - bays_used) if q_tot > bays_used else ""
		drydock_header_lbl.text = "DRYDOCK & REFIT PIPELINE  ·  Bays: %d/%d%s" % [bays_used, bays_max, wait_txt]
	# Build 262: One-click Fleet Upgrade Pipeline bar (Batch SLEP + Class-to-Class / Custom Upgrades)
	if pipeline_bar != null:
		CicWidgetsType.clear_children(pipeline_bar)
		var slep_cnt: int = int(pipe.get("slep_count", 0))
		var cpaths: Array = pipe.get("class_paths", []) as Array
		if slep_cnt > 0 or not cpaths.is_empty():
			pipeline_bar.visible = true
			var plbl := Label.new()
			plbl.text = "Pipeline:"
			plbl.add_theme_font_size_override("font_size", 11)
			plbl.add_theme_color_override("font_color", Color(0.62, 0.88, 0.96))
			pipeline_bar.add_child(plbl)
			if slep_cnt > 0:
				var smk: int = int(pipe.get("slep_target_mark", 2))
				var scr: int = int(pipe.get("slep_total_cr", 0))
				var ssp: int = int(pipe.get("slep_total_spares", 0))
				var bslep := Button.new()
				bslep.text = "Batch SLEP %d -> Mk.%d (%d Cr)" % [slep_cnt, smk, scr]
				bslep.add_theme_font_size_override("font_size", 11)
				bslep.add_theme_color_override("font_color", Color(0.45, 1.0, 0.78))
				bslep.tooltip_text = "Queue BuRes Mk.%d SLEP modernization for all %d eligible orbiting hulls (%d Cr, %d Spares total; queues as many as treasury/spares allow)." % [smk, slep_cnt, scr, ssp]
				bslep.pressed.connect(func() -> void:
					var bres: Dictionary = BuShipsType.queue_batch_slep(state, state.player_faction, selected_yard_sys)
					UiAudioType.play_cue("drydock_order" if bool(bres.get("ok", false)) else "reject_thud")
					changed.emit(str(bres.get("msg", "")))
				)
				pipeline_bar.add_child(bslep)
			var shown_p: int = 0
			for cp_raw in cpaths:
				if shown_p >= 2:
					break
				var cp: Dictionary = cp_raw as Dictionary
				var pcnt: int = int(cp.get("count", 0))
				if pcnt <= 0:
					continue
				var ubtn := Button.new()
				ubtn.text = "Upgrade %dx -> %s" % [pcnt, str(cp["target_label"])]
				ubtn.add_theme_font_size_override("font_size", 11)
				ubtn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
				ubtn.tooltip_text = "Refit %d orbiting %s hull%s to %s (%d Cr, %d Spares total, ~%dd per hull; keeps veteran crew & wardroom)." % [
					pcnt, str(cp["from_label"]), "" if pcnt == 1 else "s", str(cp["target_label"]), int(cp["total_cr"]), int(cp["total_spares"]), roundi(float(cp["refit_days"]) / maxf(0.25, spd))]
				var cap_fc: String = str(cp["from_class"])
				var cap_tc: String = str(cp["target_class"])
				ubtn.pressed.connect(func() -> void:
					var ures: Dictionary = BuShipsType.queue_batch_class_upgrade(state, state.player_faction, selected_yard_sys, cap_fc, cap_tc)
					UiAudioType.play_cue("drydock_order" if bool(ures.get("ok", false)) else "reject_thud")
					changed.emit(str(ures.get("msg", "")))
				)
				pipeline_bar.add_child(ubtn)
				shown_p += 1
		else:
			pipeline_bar.visible = false
	# 1. Active Drydock Refits (concurrent bays + queued waitlist with Up/Dn/Cancel)
	var rq: Array = sys.get("refit_queue", [])
	for ri in range(rq.size()):
		var rjob: Dictionary = rq[ri]
		var in_bay: bool = ri < bays_max
		var done := float(rjob.get("days_done", 0.0))
		var tot := maxf(1.0, float(rjob.get("days_total", 45.0)))
		var pct := clampf(100.0 * done / tot, 0.0, 100.0)
		var eta := roundi(maxf(0.0, tot - done) / maxf(0.25, spd))
		var rhb := HBoxContainer.new()
		rhb.add_theme_constant_override("separation", 5)
		drydock_box.add_child(rhb)
		var rvb := VBoxContainer.new()
		rvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rhb.add_child(rvb)
		var rl := Label.new()
		var bay_tag: String = "[BAY %d] " % (ri + 1) if in_bay else "[QUEUED] "
		if str(rjob.get("kind", "")) == "slep":
			rl.text = "%sSLEP: %s -> Mk.%d (%d%% · %dd left)" % [
				bay_tag, str(rjob["ship_name"]), int(rjob.get("target_slep_mark", 2)), roundi(pct), eta]
		else:
			rl.text = "%sREFIT: %s -> %s (%d%% · %dd left)" % [
				bay_tag, str(rjob["ship_name"]), state.class_label_for(str(rjob["target_class"])), roundi(pct), eta]
		rl.add_theme_font_size_override("font_size", 12)
		rl.add_theme_color_override("font_color", Color(0.55, 0.94, 1.0) if in_bay else Color(0.76, 0.82, 0.88))
		rvb.add_child(rl)
		if in_bay:
			var rpb := ProgressBar.new()
			rpb.min_value = 0.0
			rpb.max_value = 100.0
			rpb.value = pct
			rpb.show_percentage = false
			rpb.custom_minimum_size = Vector2(0.0, 6.0)
			rvb.add_child(rpb)
		var cap_rid := str(rjob["id"])
		var rup := Button.new()
		rup.text = "Up"
		rup.disabled = (ri == 0)
		rup.pressed.connect(func() -> void:
			BuShipsType.reorder_refit(state, selected_yard_sys, cap_rid, -1)
			changed.emit("Reordered drydock refit queue.")
		)
		rhb.add_child(rup)
		var rdn := Button.new()
		rdn.text = "Dn"
		rdn.disabled = (ri == rq.size() - 1)
		rdn.pressed.connect(func() -> void:
			BuShipsType.reorder_refit(state, selected_yard_sys, cap_rid, 1)
			changed.emit("Reordered drydock refit queue.")
		)
		rhb.add_child(rdn)
		var cbtn := Button.new()
		cbtn.text = "Cancel"
		cbtn.pressed.connect(func() -> void:
			var res := BuShipsType.cancel_refit(state, state.player_faction, selected_yard_sys, cap_rid)
			changed.emit(str(res.get("msg", "")))
		)
		rhb.add_child(cbtn)
	# 2. Orbiting friendly ships (repairs + quick Inspect/Refit button)
	var prio: Array = sys.get("repair_priority_uids", [])
	var any_ship := false
	for flt in state.fleets_in_system(selected_yard_sys):
		if str(flt.get("faction", "")) != state.player_faction:
			continue
		for sh in (flt["ships"] as Array):
			any_ship = true
			var sd: Dictionary = sh
			var hp := float(sd.get("hull_pct", 100.0))
			var uid := str(sd["uid"])
			var is_p := prio.has(uid)
			var is_ref := bool(sd.get("refitting", false))
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 6)
			drydock_box.add_child(hb)
			var lbl := Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var cg_tag: String = str(sd.get("crew_grade", "AVG"))
			var mk_n: int = clampi(int(sd.get("slep_mark", 1)), 1, 5)
			var scs_d: Dictionary = BuPersType.ship_crew_status(sd)
			var crew_badge: String = (" " + str(scs_d.get("tag", ""))) if bool(scs_d.get("undercrewed", false)) else ""
			var badge_txt: String = " [%s · Mk.%d]%s" % [cg_tag, mk_n, crew_badge]
			if is_ref:
				lbl.text = "%s (%s)%s — [IN REFIT DRYDOCK]" % [str(sd["name"]), state.class_label_for(str(sd["class_id"])), badge_txt]
				lbl.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
			elif hp < 99.5:
				var rate := (2.6 if is_p else 1.2) * spd
				var eta := maxi(1, roundi((100.0 - hp) / maxf(0.1, rate)))
				lbl.text = "%s%s — %d%% hull · ETA %dd%s" % [str(sd["name"]), badge_txt, roundi(hp), eta, " [PRIORITY 2x]" if is_p else ""]
				lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.42) if is_p else Color(0.95, 0.72, 0.55))
			else:
				lbl.text = "%s (%s)%s — 100%% hull" % [str(sd["name"]), state.class_label_for(str(sd["class_id"])), badge_txt]
				lbl.add_theme_color_override("font_color", (scs_d.get("color", Color(0.72, 0.86, 0.78)) as Color) if bool(scs_d.get("undercrewed", false)) else Color(0.72, 0.86, 0.78))
			hb.add_child(lbl)
			if bool(sd.get("prize", false)) and not is_ref:
				var cap_puid: String = uid
				var comm_b := Button.new()
				comm_b.text = "Commission"
				comm_b.tooltip_text = "Commission captured prize into active fleet (requires 90d Shakedown)."
				comm_b.pressed.connect(func() -> void:
					var res_c: Dictionary = BuShipsType.commission_prize_ship(state, state.player_faction, selected_yard_sys, cap_puid)
					UiAudioType.play_cue("keel_laid" if bool(res_c.get("ok", false)) else "reject_thud")
					changed.emit(str(res_c.get("msg", "")))
				)
				hb.add_child(comm_b)
				var scrap_b := Button.new()
				scrap_b.text = "Scrap"
				scrap_b.tooltip_text = "Scrap prize hull for Credits & Spares."
				scrap_b.pressed.connect(func() -> void:
					var res_s: Dictionary = BuShipsType.scrap_prize_ship(state, state.player_faction, selected_yard_sys, cap_puid)
					UiAudioType.play_cue("drydock_order" if bool(res_s.get("ok", false)) else "reject_thud")
					changed.emit(str(res_s.get("msg", "")))
				)
				hb.add_child(scrap_b)
				var rev_b := Button.new()
				rev_b.text = "Rev-Eng"
				rev_b.tooltip_text = "Turn prize over to BuRes to Reverse-Engineer an enemy technology lead."
				rev_b.pressed.connect(func() -> void:
					var res_r: Dictionary = BuShipsType.reverse_engineer_prize_ship(state, state.player_faction, selected_yard_sys, cap_puid)
					UiAudioType.play_cue("breakthrough_ping" if bool(res_r.get("ok", false)) else "reject_thud")
					changed.emit(str(res_r.get("msg", "")))
				)
				hb.add_child(rev_b)
			if hp < 99.5 and not is_ref:
				var pbtn := Button.new()
				pbtn.text = "Normal" if is_p else "Prioritize"
				var cap_uid := uid
				pbtn.pressed.connect(func() -> void:
					UiAudioType.play_cue("toggle_click")
					var now_p := BuShipsType.toggle_repair_priority(state, selected_yard_sys, cap_uid)
					changed.emit("Drydock priority %s." % ("enabled" if now_p else "cleared"))
				)
				hb.add_child(pbtn)
			var slep_p: Dictionary = BuShipsType.slep_preview(state, state.player_faction, sd)
			if bool(slep_p.get("can_slep", false)):
				var sbtn := Button.new()
				sbtn.text = "SLEP Mk.%d" % int(slep_p["target_mark"])
				var v_note: String = " (Veteran -15% discount)" if bool(slep_p.get("vet_discount", false)) else ""
				sbtn.tooltip_text = "Modernize hull to BuRes Mk.%d (%d Cr, %d spares, ~%dd)%s — keeps veteran crew & wardroom!" % [
					int(slep_p["target_mark"]), int(slep_p["cost_cr"]), int(slep_p["cost_spares"]), roundi(float(slep_p["refit_days"])), v_note]
				var cap_suid := uid
				var cap_sfid := str(flt["id"])
				sbtn.pressed.connect(func() -> void:
					var res_slep: Dictionary = BuShipsType.queue_slep_modernization(state, state.player_faction, selected_yard_sys, cap_sfid, cap_suid)
					UiAudioType.play_cue("drydock_order" if bool(res_slep.get("ok", false)) else "reject_thud")
					changed.emit(str(res_slep.get("msg", "")))
				)
				hb.add_child(sbtn)
			var ibtn := Button.new()
			ibtn.text = "Inspect / Refit"
			var cap_iuid := uid
			ibtn.pressed.connect(func() -> void: inspect_ship_requested.emit(cap_iuid))
			hb.add_child(ibtn)
	if not any_ship and rq.is_empty():
		var ok_l := Label.new()
		ok_l.text = "No friendly warships orbiting %s." % str(sys["name"])
		ok_l.add_theme_font_size_override("font_size", 11)
		ok_l.add_theme_color_override("font_color", Color(0.58, 0.86, 0.70))
		drydock_box.add_child(ok_l)
	if drydock_pager != null:
		drydock_pager.sync_pages()
