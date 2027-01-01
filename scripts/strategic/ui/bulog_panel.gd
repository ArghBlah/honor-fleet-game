# Build 109/112 (Slices 2 & 4): BuLog UI Panel — World Production Focuses, Naval Depots, Fleet Resupply & Physical Military Supply Convoys.
class_name BuLogPanel
extends VBoxContainer

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const LogisticsConvoysType = preload("res://scripts/strategic/logistics_convoys.gd")
const ConvoyWarfareType = preload("res://scripts/strategic/convoy_warfare.gd")
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const CicPagedListType = preload("res://scripts/ui/cic_paged_list.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")

signal changed(msg: String)

var state: StrategicStateType
var active_mode := "production" # "production" | "convoys" | "warfare"
var updating_ui := false

var mode_prod_btn: Button
var mode_conv_btn: Button
var mode_warfare_btn: Button
var summary_pills_box: HBoxContainer
var stocks_lbl: Label
var buy_msl_btn: Button
var buy_spr_btn: Button

# Mode 1: Production & Depots
var prod_root: VBoxContainer
var sys_pager: CicPagedListType
var sys_list_box: VBoxContainer
var resupply_pager: CicPagedListType
var resupply_box: VBoxContainer

# Mode 2: Military Supply Convoys
var convoy_root: VBoxContainer
var origin_opt: OptionButton
var cargo_opt: OptionButton
var dest_opt: OptionButton
var escort_opt: OptionButton
var custom_ord_box: HBoxContainer
var custom_ord_labels: Dictionary = {}
var custom_ord_spins: Dictionary = {}
var custom_ord_tot_lbl: Label
var repeat_chk: CheckBox
var cargo_desc_lbl: Label
var dispatch_btn: Button
var convoy_pager: CicPagedListType
var active_convoys_box: VBoxContainer
var civ_summary_lbl: Label

# Mode 3 (Build 287): Convoy Warfare, Raider Pressure & Q-Ship Ambush Patrols
var warfare_root: VBoxContainer
var warfare_pressure_lbl: Label
var qship_pager: CicPagedListType
var qship_list_box: VBoxContainer
var lane_pager: CicPagedListType
var lane_list_box: VBoxContainer
var report_pager: CicPagedListType
var report_list_box: VBoxContainer

var _origin_ids: Array = []
var _dest_specs: Array = [] # [{"kind": "fleet"|"sys", "id": String}]
var _escort_ids: Array = []


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)


func _ready() -> void:
	_build_ui()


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
	# Top mode bar + monthly yield + emergency procurement
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	add_child(mode_row)
	mode_prod_btn = Button.new()
	mode_prod_btn.text = "World Production & Depots"
	mode_prod_btn.pressed.connect(func() -> void:
		active_mode = "production"
		_sync_mode_visibility()
		if state != null:
			refresh(state)
	)
	mode_row.add_child(mode_prod_btn)
	mode_conv_btn = Button.new()
	mode_conv_btn.text = "Military Supply Convoys"
	mode_conv_btn.tooltip_text = "Dispatch physical Missiles, Spares & Personnel supply convoys (escortable & raidable) to deployed fleets or forward systems."
	mode_conv_btn.pressed.connect(func() -> void:
		active_mode = "convoys"
		_sync_mode_visibility()
		if state != null:
			refresh(state)
	)
	mode_row.add_child(mode_conv_btn)
	mode_warfare_btn = Button.new()
	mode_warfare_btn.text = "Convoy Warfare & Q-Ships"
	mode_warfare_btn.tooltip_text = "Monitor active freighter lanes, Silesian/Havenite commerce-raider pressure, interception reports, and automated Q-Ship Ambush Patrols."
	mode_warfare_btn.pressed.connect(func() -> void:
		active_mode = "warfare"
		_sync_mode_visibility()
		if state != null:
			refresh(state)
	)
	mode_row.add_child(mode_warfare_btn)

	summary_pills_box = HBoxContainer.new()
	summary_pills_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary_pills_box.add_theme_constant_override("separation", 6)
	mode_row.add_child(summary_pills_box)

	buy_msl_btn = Button.new()
	buy_msl_btn.text = "Buy +%d Msl (%d Cr)" % [BuLogType.EMERGENCY_MISSILES_QTY, BuLogType.EMERGENCY_MISSILES_CR]
	buy_msl_btn.tooltip_text = "Emergency civilian contract: instantly purchase +%d Missiles for %d Cr." % [BuLogType.EMERGENCY_MISSILES_QTY, BuLogType.EMERGENCY_MISSILES_CR]
	buy_msl_btn.pressed.connect(func() -> void:
		if state == null:
			return
		var res := BuLogType.emergency_procurement(state, state.player_faction, "missiles")
		changed.emit(str(res.get("msg", "")))
	)
	mode_row.add_child(buy_msl_btn)

	buy_spr_btn = Button.new()
	buy_spr_btn.text = "Buy +%d Spr (%d Cr)" % [BuLogType.EMERGENCY_SPARES_QTY, BuLogType.EMERGENCY_SPARES_CR]
	buy_spr_btn.tooltip_text = "Emergency civilian contract: instantly purchase +%d Spares for %d Cr." % [BuLogType.EMERGENCY_SPARES_QTY, BuLogType.EMERGENCY_SPARES_CR]
	buy_spr_btn.pressed.connect(func() -> void:
		if state == null:
			return
		var res := BuLogType.emergency_procurement(state, state.player_faction, "spares")
		changed.emit(str(res.get("msg", "")))
	)
	mode_row.add_child(buy_spr_btn)

	# Build 115: 5 Individual Empire Missile Stockpiles Strip
	var st_panel := PanelContainer.new()
	st_panel.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.28, 0.56, 0.80, 0.78), 0.0, 3, 10.0, 8.0))
	add_child(st_panel)
	stocks_lbl = Label.new()
	stocks_lbl.add_theme_font_size_override("font_size", 12)
	stocks_lbl.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0))
	CicThemeType.apply_bold(stocks_lbl)
	st_panel.add_child(stocks_lbl)

	# --- MODE 1: WORLD PRODUCTION & DEPOTS ---
	prod_root = VBoxContainer.new()
	prod_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prod_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prod_root.add_theme_constant_override("separation", 8)
	add_child(prod_root)

	var sys_panel := PanelContainer.new()
	sys_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sys_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sys_panel.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.28, 0.56, 0.78, 0.82), 0.0, 3, 10.0, 8.0))
	prod_root.add_child(sys_panel)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	sys_panel.add_child(sv)
	var sh_strip := CicWidgetsType.make_header_strip(Color(0.45, 0.88, 1.0), 8.0, 5.0)
	sv.add_child(sh_strip)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 6)
	sh_strip.add_child(sh)
	var sl := Label.new()
	sl.text = "OWNED STAR SYSTEMS — PRODUCTION FOCUS & NAVAL DEPOTS"
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.add_theme_font_size_override("font_size", 14)
	sl.add_theme_color_override("font_color", Color(0.55, 0.90, 1.0))
	CicThemeType.apply_bold(sl)
	sh.add_child(sl)
	var war_preset_btn := Button.new()
	war_preset_btn.text = "Wartime Focus"
	war_preset_btn.modulate = Color(1.0, 0.72, 0.45)
	war_preset_btn.tooltip_text = "Switch all shipyards to Hull Foundry, munition hubs to Munitions, and other worlds to Spares."
	war_preset_btn.pressed.connect(func() -> void:
		if state == null:
			return
		var res := BuLogType.apply_empire_focus_preset(state, state.player_faction, "wartime")
		changed.emit(str(res.get("msg", "")))
		refresh(state)
	)
	sh.add_child(war_preset_btn)
	var peace_preset_btn := Button.new()
	peace_preset_btn.text = "Peacetime Focus"
	peace_preset_btn.modulate = Color(0.55, 0.95, 0.75)
	peace_preset_btn.tooltip_text = "Switch shipyards to Balanced and non-shipyard worlds to Commerce."
	peace_preset_btn.pressed.connect(func() -> void:
		if state == null:
			return
		var res := BuLogType.apply_empire_focus_preset(state, state.player_faction, "peacetime")
		changed.emit(str(res.get("msg", "")))
		refresh(state)
	)
	sh.add_child(peace_preset_btn)
	sys_pager = CicPagedListType.new(5, 1, 5)
	sys_pager.attach_pager_to(sh)
	sv.add_child(sys_pager)
	sys_list_box = sys_pager.content_box as VBoxContainer

	var res_panel := PanelContainer.new()
	res_panel.custom_minimum_size = Vector2(0.0, 138.0)
	res_panel.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.35, 0.72, 0.55, 0.82), 0.0, 3, 10.0, 8.0))
	prod_root.add_child(res_panel)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	res_panel.add_child(rv)
	var rh_strip := CicWidgetsType.make_header_strip(Color(0.52, 1.0, 0.72), 8.0, 5.0)
	rv.add_child(rh_strip)
	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 6)
	rh_strip.add_child(rh)
	var rl := Label.new()
	rl.text = "ORBITING FLEET ORDNANCE RESUPPLY (Instant Rearm at Friendly Systems)"
	rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rl.add_theme_font_size_override("font_size", 14)
	rl.add_theme_color_override("font_color", Color(0.52, 1.0, 0.72))
	CicThemeType.apply_bold(rl)
	rh.add_child(rl)
	resupply_pager = CicPagedListType.new(3, 1, 4)
	resupply_pager.attach_pager_to(rh)
	rv.add_child(resupply_pager)
	resupply_box = resupply_pager.content_box as VBoxContainer

	# --- MODE 2: PHYSICAL MILITARY SUPPLY CONVOYS ---
	convoy_root = VBoxContainer.new()
	convoy_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	convoy_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	convoy_root.add_theme_constant_override("separation", 8)
	convoy_root.visible = false
	add_child(convoy_root)

	var disp_panel := PanelContainer.new()
	disp_panel.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.95, 0.74, 0.32, 0.84), 0.0, 3, 10.0, 8.0))
	convoy_root.add_child(disp_panel)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 6)
	disp_panel.add_child(dv)
	var dl_strip := CicWidgetsType.make_header_strip(Color(1.0, 0.86, 0.44), 8.0, 5.0)
	dv.add_child(dl_strip)
	var dl := Label.new()
	dl.text = "DISPATCH PHYSICAL MILITARY LOGISTICS CONVOY (Resupply Deployed Fleets & Forward Systems)"
	dl.add_theme_font_size_override("font_size", 14)
	dl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44))
	CicThemeType.apply_bold(dl)
	dl_strip.add_child(dl)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	dv.add_child(grid)

	var l_orig := Label.new()
	l_orig.text = "Origin System:"
	grid.add_child(l_orig)
	origin_opt = OptionButton.new()
	origin_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	origin_opt.item_selected.connect(func(_idx: int) -> void: _refresh_escort_picker())
	grid.add_child(origin_opt)

	var l_cargo := Label.new()
	l_cargo.text = "Cargo Package:"
	grid.add_child(l_cargo)
	cargo_opt = OptionButton.new()
	cargo_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for ck in LogisticsConvoysType.CARGO_ORDER:
		var pk: Dictionary = LogisticsConvoysType.CARGO_PACKAGES[ck]
		cargo_opt.add_item(str(pk["label"]))
	cargo_opt.item_selected.connect(func(_idx: int) -> void: _update_cargo_desc())
	grid.add_child(cargo_opt)

	var l_dest := Label.new()
	l_dest.text = "Destination:"
	grid.add_child(l_dest)
	dest_opt = OptionButton.new()
	dest_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(dest_opt)

	var l_esc := Label.new()
	l_esc.text = "Escort Fleet:"
	grid.add_child(l_esc)
	escort_opt = OptionButton.new()
	escort_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(escort_opt)

	# Build 115/116: Custom Per-Missile-Type Convoy Manifest Row with rich working mouseover tooltips
	custom_ord_box = HBoxContainer.new()
	custom_ord_box.add_theme_constant_override("separation", 8)
	custom_ord_box.visible = false
	dv.add_child(custom_ord_box)
	for mt in MissileTypesType.ORDER:
		var m_spec: Dictionary = MissileTypesType.SPECS[mt]
		var tip_txt := "%s (%s)\n%s" % [str(m_spec["name"]), "STD" if mt == "standard" else str(m_spec["tag"]), str(m_spec.get("desc", ""))]
		var ml := Label.new()
		ml.text = "Std:" if mt == "standard" else "%s:" % MissileTypesType.short_tag(mt)
		ml.mouse_filter = Control.MOUSE_FILTER_STOP
		ml.tooltip_text = tip_txt
		custom_ord_box.add_child(ml)
		custom_ord_labels[mt] = ml
		var sp := SpinBox.new()
		sp.min_value = 0
		sp.max_value = LogisticsConvoysType.CUSTOM_ORDNANCE_CAP
		sp.step = 10
		sp.value = 100 if mt == "standard" else (40 if mt == "stealth" else 0)
		sp.custom_minimum_size = Vector2(74.0, 0.0)
		sp.tooltip_text = tip_txt
		sp.get_line_edit().tooltip_text = tip_txt
		sp.value_changed.connect(func(_v: float) -> void: _update_custom_ord_total())
		custom_ord_box.add_child(sp)
		custom_ord_spins[mt] = sp
	custom_ord_tot_lbl = Label.new()
	custom_ord_tot_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
	custom_ord_tot_lbl.add_theme_font_size_override("font_size", 11)
	custom_ord_tot_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	custom_ord_box.add_child(custom_ord_tot_lbl)

	var foot_hb := HBoxContainer.new()
	foot_hb.add_theme_constant_override("separation", 12)
	dv.add_child(foot_hb)
	cargo_desc_lbl = Label.new()
	cargo_desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cargo_desc_lbl.add_theme_font_size_override("font_size", 11)
	cargo_desc_lbl.add_theme_color_override("font_color", Color(0.80, 0.90, 0.98))
	foot_hb.add_child(cargo_desc_lbl)
	repeat_chk = CheckBox.new()
	repeat_chk.text = "Auto-Repeat"
	repeat_chk.tooltip_text = "Automatically launch another convoy along the same route when this delivery completes."
	foot_hb.add_child(repeat_chk)
	dispatch_btn = Button.new()
	dispatch_btn.text = "Dispatch Supply Convoy"
	dispatch_btn.add_theme_color_override("font_color", Color(0.48, 1.0, 0.72))
	dispatch_btn.pressed.connect(_on_dispatch_pressed)
	foot_hb.add_child(dispatch_btn)

	var act_panel := PanelContainer.new()
	act_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	act_panel.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.32, 0.62, 0.85, 0.82), 0.0, 3, 10.0, 8.0))
	convoy_root.add_child(act_panel)
	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 6)
	act_panel.add_child(av)
	var ah_strip := CicWidgetsType.make_header_strip(Color(0.58, 0.92, 1.0), 8.0, 5.0)
	av.add_child(ah_strip)
	var ah := HBoxContainer.new()
	ah.add_theme_constant_override("separation", 6)
	ah_strip.add_child(ah)
	var al := Label.new()
	al.text = "ACTIVE MILITARY SUPPLY CONVOYS IN TRANSIT"
	al.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	al.add_theme_font_size_override("font_size", 14)
	al.add_theme_color_override("font_color", Color(0.58, 0.92, 1.0))
	CicThemeType.apply_bold(al)
	ah.add_child(al)
	convoy_pager = CicPagedListType.new(6, 1, 4)
	convoy_pager.attach_pager_to(ah)
	av.add_child(convoy_pager)
	active_convoys_box = convoy_pager.content_box as VBoxContainer

	var civ_panel := PanelContainer.new()
	civ_panel.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.32, 0.68, 0.64, 0.78), 0.0, 3, 10.0, 8.0))
	convoy_root.add_child(civ_panel)
	civ_summary_lbl = Label.new()
	civ_summary_lbl.add_theme_font_size_override("font_size", 12)
	civ_summary_lbl.add_theme_color_override("font_color", Color(0.76, 0.95, 0.92))
	CicThemeType.apply_bold(civ_summary_lbl)
	civ_panel.add_child(civ_summary_lbl)

	# --- MODE 3 (Build 287): CONVOY WARFARE, RAIDER PRESSURE & Q-SHIP AMBUSH PATROLS ---
	warfare_root = VBoxContainer.new()
	warfare_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	warfare_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	warfare_root.add_theme_constant_override("separation", 8)
	warfare_root.visible = false
	add_child(warfare_root)

	var wp_panel := PanelContainer.new()
	wp_panel.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.96, 0.56, 0.34, 0.84), 0.0, 3, 10.0, 8.0))
	warfare_root.add_child(wp_panel)
	warfare_pressure_lbl = Label.new()
	warfare_pressure_lbl.add_theme_font_size_override("font_size", 12)
	warfare_pressure_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.58))
	warfare_pressure_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	CicThemeType.apply_bold(warfare_pressure_lbl)
	wp_panel.add_child(warfare_pressure_lbl)

	var mid_split := HBoxContainer.new()
	mid_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_split.add_theme_constant_override("separation", 8)
	warfare_root.add_child(mid_split)

	var q_panel := PanelContainer.new()
	q_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	q_panel.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.36, 0.84, 0.92, 0.84), 0.0, 3, 10.0, 8.0))
	mid_split.add_child(q_panel)
	var qv := VBoxContainer.new()
	qv.add_theme_constant_override("separation", 6)
	q_panel.add_child(qv)
	var qh_strip := CicWidgetsType.make_header_strip(Color(0.45, 0.94, 1.0), 8.0, 5.0)
	qv.add_child(qh_strip)
	var qh := HBoxContainer.new()
	qh.add_theme_constant_override("separation", 6)
	qh_strip.add_child(qh)
	var ql := Label.new()
	ql.text = "AUTOMATED Q-SHIP AMBUSH PATROLS"
	ql.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ql.add_theme_font_size_override("font_size", 13)
	ql.add_theme_color_override("font_color", Color(0.55, 0.96, 1.0))
	CicThemeType.apply_bold(ql)
	qh.add_child(ql)
	qship_pager = CicPagedListType.new(4, 1, 4)
	qship_pager.attach_pager_to(qh)
	qv.add_child(qship_pager)
	qship_list_box = qship_pager.content_box as VBoxContainer

	var l_panel := PanelContainer.new()
	l_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l_panel.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.92, 0.74, 0.34, 0.84), 0.0, 3, 10.0, 8.0))
	mid_split.add_child(l_panel)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	l_panel.add_child(lv)
	var lh_strip := CicWidgetsType.make_header_strip(Color(1.0, 0.86, 0.44), 8.0, 5.0)
	lv.add_child(lh_strip)
	var lh := HBoxContainer.new()
	lh.add_theme_constant_override("separation", 6)
	lh_strip.add_child(lh)
	var ll := Label.new()
	ll.text = "ACTIVE FREIGHTER LANES & RAIDER RISK"
	ll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ll.add_theme_font_size_override("font_size", 13)
	ll.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44))
	CicThemeType.apply_bold(ll)
	lh.add_child(ll)
	lane_pager = CicPagedListType.new(4, 1, 4)
	lane_pager.attach_pager_to(lh)
	lv.add_child(lane_pager)
	lane_list_box = lane_pager.content_box as VBoxContainer

	var rep_panel := PanelContainer.new()
	rep_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rep_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rep_panel.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.42, 0.72, 0.62, 0.82), 0.0, 3, 10.0, 8.0))
	warfare_root.add_child(rep_panel)
	var repv := VBoxContainer.new()
	repv.add_theme_constant_override("separation", 6)
	rep_panel.add_child(repv)
	var reph_strip := CicWidgetsType.make_header_strip(Color(0.55, 1.0, 0.78), 8.0, 5.0)
	repv.add_child(reph_strip)
	var reph := HBoxContainer.new()
	reph.add_theme_constant_override("separation", 6)
	reph_strip.add_child(reph)
	var repl := Label.new()
	repl.text = "RAID & ESCORT INTERCEPTION REPORTS"
	repl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	repl.add_theme_font_size_override("font_size", 13)
	repl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.78))
	CicThemeType.apply_bold(repl)
	reph.add_child(repl)
	report_pager = CicPagedListType.new(5, 1, 4)
	report_pager.attach_pager_to(reph)
	repv.add_child(report_pager)
	report_list_box = report_pager.content_box as VBoxContainer

	_sync_mode_visibility()


func _sync_mode_visibility() -> void:
	if prod_root == null or convoy_root == null:
		return
	prod_root.visible = (active_mode == "production")
	convoy_root.visible = (active_mode == "convoys")
	if warfare_root != null:
		warfare_root.visible = (active_mode == "warfare")
	mode_prod_btn.modulate = Color(0.45, 1.0, 0.72) if active_mode == "production" else Color(0.78, 0.84, 0.90)
	mode_conv_btn.modulate = Color(1.0, 0.88, 0.42) if active_mode == "convoys" else Color(0.78, 0.84, 0.90)
	if mode_warfare_btn != null:
		mode_warfare_btn.modulate = Color(0.45, 0.94, 1.0) if active_mode == "warfare" else Color(0.78, 0.84, 0.90)


func _update_cargo_desc() -> void:
	if cargo_opt == null or cargo_desc_lbl == null:
		return
	var idx := clampi(cargo_opt.selected, 0, LogisticsConvoysType.CARGO_ORDER.size() - 1)
	var ck := str(LogisticsConvoysType.CARGO_ORDER[idx])
	var pk: Dictionary = LogisticsConvoysType.CARGO_PACKAGES[ck]
	var man_p := {}
	if ck == "custom_ordnance":
		for mt in MissileTypesType.ORDER:
			if custom_ord_spins.has(mt):
				man_p[mt] = int((custom_ord_spins[mt] as SpinBox).value)
	var load_d := LogisticsConvoysType.compute_load_days(ck, man_p)
	cargo_desc_lbl.text = "%s  (Cargo loading time at dock: %.1f days)" % [str(pk.get("desc", "")), load_d]
	if dispatch_btn != null:
		dispatch_btn.text = "Load & Dispatch (%.1fd)" % load_d
	if custom_ord_box != null:
		custom_ord_box.visible = (ck == "custom_ordnance")
		if custom_ord_box.visible:
			_update_custom_ord_total()


func _update_custom_ord_total() -> void:
	if custom_ord_tot_lbl == null:
		return
	var tot := 0
	var man_c := {}
	for mt in MissileTypesType.ORDER:
		if custom_ord_spins.has(mt):
			var q := int((custom_ord_spins[mt] as SpinBox).value)
			tot += q
			man_c[mt] = q
	var cap := LogisticsConvoysType.CUSTOM_ORDNANCE_CAP
	var load_d := LogisticsConvoysType.compute_load_days("custom_ordnance", man_c)
	custom_ord_tot_lbl.text = "Manifest: %d / %d (%.1fd load)" % [tot, cap, load_d]
	custom_ord_tot_lbl.tooltip_text = "Total missiles loaded onto this Starhauler freighter (max %d). Larger or specialty-heavy manifests take longer to safely load before departure." % cap
	custom_ord_tot_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.40) if tot > cap else Color(0.55, 1.0, 0.76))
	if dispatch_btn != null and cargo_opt != null and str(LogisticsConvoysType.CARGO_ORDER[clampi(cargo_opt.selected, 0, LogisticsConvoysType.CARGO_ORDER.size() - 1)]) == "custom_ordnance":
		dispatch_btn.text = "Load & Dispatch (%.1fd)" % load_d
		dispatch_btn.disabled = (tot <= 0 or tot > cap)
	elif dispatch_btn != null:
		dispatch_btn.disabled = false


func _refresh_escort_picker() -> void:
	if escort_opt == null or state == null:
		return
	var prev_esc := str(_escort_ids[escort_opt.selected]) if (escort_opt.selected >= 0 and escort_opt.selected < _escort_ids.size()) else ""
	escort_opt.clear()
	_escort_ids.clear()
	escort_opt.add_item("None (Unescorted — Vulnerable to Raiders)")
	_escort_ids.append("")
	if origin_opt.selected < 0 or origin_opt.selected >= _origin_ids.size():
		escort_opt.select(0)
		return
	var orig_sid := str(_origin_ids[origin_opt.selected])
	for flt_item in state.fleets_in_system(orig_sid):
		var flt: Dictionary = flt_item
		if str(flt.get("faction", "")) == state.player_faction:
			escort_opt.add_item("%s (%d ships)" % [str(flt["name"]), (flt["ships"] as Array).size()])
			_escort_ids.append(str(flt["id"]))
	if prev_esc != "" and _escort_ids.has(prev_esc):
		escort_opt.select(_escort_ids.find(prev_esc))
	else:
		escort_opt.select(0)


func _on_dispatch_pressed() -> void:
	if state == null or _origin_ids.is_empty() or _dest_specs.is_empty():
		return
	var o_idx := clampi(origin_opt.selected, 0, _origin_ids.size() - 1)
	var c_idx := clampi(cargo_opt.selected, 0, LogisticsConvoysType.CARGO_ORDER.size() - 1)
	var d_idx := clampi(dest_opt.selected, 0, _dest_specs.size() - 1)
	var e_idx := clampi(escort_opt.selected, 0, maxi(0, _escort_ids.size() - 1))
	var orig_sid := str(_origin_ids[o_idx])
	var cargo_k := str(LogisticsConvoysType.CARGO_ORDER[c_idx])
	var dspec: Dictionary = _dest_specs[d_idx]
	var tfid := str(dspec["id"]) if str(dspec["kind"]) == "fleet" else ""
	var tsid := str(dspec["id"]) if str(dspec["kind"]) == "sys" else ""
	var efid := str(_escort_ids[e_idx]) if e_idx < _escort_ids.size() else ""
	var custom_m := {}
	if cargo_k == "custom_ordnance":
		for mt in MissileTypesType.ORDER:
			if custom_ord_spins.has(mt):
				custom_m[mt] = int((custom_ord_spins[mt] as SpinBox).value)
	var res := LogisticsConvoysType.dispatch_convoy(state, state.player_faction, orig_sid, cargo_k, tfid, tsid, efid, repeat_chk.button_pressed, custom_m)
	changed.emit(str(res.get("msg", "")))


func reset_for_state(st: StrategicStateType) -> void:
	state = st
	active_mode = "production"
	_sync_mode_visibility()
	if sys_pager != null:
		sys_pager.reset_page()
	if resupply_pager != null:
		resupply_pager.reset_page()
	if convoy_pager != null:
		convoy_pager.reset_page()
	if qship_pager != null:
		qship_pager.reset_page()
	if lane_pager != null:
		lane_pager.reset_page()
	if report_pager != null:
		report_pager.reset_page()


func refresh(st: StrategicStateType) -> void:
	state = st
	if state == null or sys_list_box == null:
		return
	_sync_mode_visibility()
	var pf := state.player_faction
	var emp: Dictionary = state.empires[pf]
	var emp_st := BuLogType.ensure_missile_stocks(emp)
	var proj := BuLogType.projected_monthly_output(state, pf)
	var pbd: Dictionary = proj.get("missile_breakdown", {})
	var cr_mo := roundi(float(proj["econ_cr"]))
	var msl_mo := int(proj["missiles"])
	var spr_mo := int(proj["spares"])
	if summary_pills_box != null:
		CicWidgetsType.clear_children(summary_pills_box)
		summary_pills_box.add_child(CicWidgetsType.make_stat_pill("credits", "+%d Cr/mo" % cr_mo, Color(1.0, 0.86, 0.44), "Projected monthly Empire economic yield from controlled star systems."))
		summary_pills_box.add_child(CicWidgetsType.make_stat_pill("missiles", "+%d Msl/mo" % msl_mo, Color(0.55, 0.92, 1.0), "Projected monthly total Missile production across all Naval Depots."))
		summary_pills_box.add_child(CicWidgetsType.make_stat_pill("spares", "+%d Spr/mo" % spr_mo, Color(0.55, 1.0, 0.78), "Projected monthly Spares production across controlled systems and depots."))
		var sup_sum := BuLogType.empire_supply_summary(state, pf)
		var s_tot := int(sup_sum.get("total", 0))
		var s_cut := int(sup_sum.get("cut_off", 0))
		var s_str := int(sup_sum.get("strained", 0))
		if s_tot > 0:
			var s_ok := int(sup_sum.get("in_supply", 0))
			var s_lbl := ("CUT OFF: %d" % s_cut) if s_cut > 0 else (("Strained: %d" % s_str) if s_str > 0 else ("Supply: %d/%d OK" % [s_ok, s_tot]))
			var s_col := Color(1.0, 0.38, 0.34) if s_cut > 0 else (Color(1.0, 0.78, 0.34) if s_str > 0 else Color(0.45, 1.0, 0.72))
			var s_notes: PackedStringArray = sup_sum.get("notes", PackedStringArray())
			var s_tip := "Fleet Supply-Line Readiness: %d In Supply · %d Strained · %d Cut Off\nUpgraded forward depots extend reach; delivered logistics convoys sustain forward fleets for 60 days." % [s_ok, s_str, s_cut]
			if not s_notes.is_empty():
				s_tip += "\n" + "\n".join(s_notes)
			summary_pills_box.add_child(CicWidgetsType.make_stat_pill("logistics", s_lbl, s_col, s_tip))
	if stocks_lbl != null:
		stocks_lbl.text = "ORDNANCE STOCKPILES:  Standard %d (+%d/mo)  ·  EXT %d (+%d)  ·  Stealth %d (+%d)  ·  EW %d (+%d)  ·  Probe %d (+%d)" % [
			int(emp_st["standard"]), int(pbd.get("standard", 0)),
			int(emp_st["extended"]), int(pbd.get("extended", 0)),
			int(emp_st["stealth"]), int(pbd.get("stealth", 0)),
			int(emp_st["ew"]), int(pbd.get("ew", 0)),
			int(emp_st["probe"]), int(pbd.get("probe", 0))]
	buy_msl_btn.disabled = float(emp["treasury"]) < float(BuLogType.EMERGENCY_MISSILES_CR)
	buy_spr_btn.disabled = float(emp["treasury"]) < float(BuLogType.EMERGENCY_SPARES_CR)

	if active_mode == "production":
		_refresh_production(pf, emp, proj)
		GameSettingsType.apply_scale_to_tree(prod_root)
	elif active_mode == "warfare":
		_refresh_warfare(pf)
		GameSettingsType.apply_scale_to_tree(warfare_root)
	else:
		_refresh_convoys(pf)
		GameSettingsType.apply_scale_to_tree(convoy_root)


func _refresh_production(pf: String, emp: Dictionary, proj: Dictionary) -> void:
	CicWidgetsType.clear_children(sys_list_box)
	for row_item in (proj["by_system"] as Array):
		var r: Dictionary = row_item
		var sid := str(r["sys_id"])
		var sys: Dictionary = state.systems[sid]
		var cur_foc := str(r["focus"])
		var depot_lv := int(r["depot_level"])
		var raid_m := int(r.get("raid_msl_months", 0))
		var raid_s := int(r.get("raid_spr_months", 0))
		var is_blk := bool(r.get("blockaded", false))
		var occ_mo := int(r.get("occupied_months", 0))
		var pc := PanelContainer.new()
		var b_col := Color(0.98, 0.30, 0.28, 0.92) if is_blk else (Color(0.95, 0.36, 0.32, 0.85) if (raid_m > 0 or raid_s > 0) else (Color(0.95, 0.78, 0.36, 0.82) if occ_mo > 0 else Color(0.24, 0.44, 0.62, 0.72)))
		pc.add_theme_stylebox_override("panel", _card_style(b_col))
		sys_list_box.add_child(pc)
		var card_v := VBoxContainer.new()
		card_v.add_theme_constant_override("separation", 5)
		pc.add_child(card_v)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		card_v.add_child(hb)

		var vb := VBoxContainer.new()
		vb.custom_minimum_size = Vector2(248.0, 0.0)
		hb.add_child(vb)
		var is_hub: bool = bool(r.get("is_hub", false))
		var ord_lv: int = int(r.get("ordnance_works_lv", 0))
		var fnd_lv: int = int(r.get("spares_foundry_lv", 0))
		var ijob: Dictionary = r.get("industry_build_job", {}) as Dictionary
		var yard_tag := " [YARD]" if bool(sys.get("shipyard", false)) else ""
		var blk_tag := " [BLOCKADED -75%%]" if is_blk else ""
		var occ_tag := (" [OCCUPIED %dmo -50%%]" % occ_mo) if occ_mo > 0 else ""
		var depot_tag := "No Depot (T0)" if depot_lv <= 0 else ("Depot Tier %d" % depot_lv)
		var ind_bits := PackedStringArray()
		if ord_lv > 0:
			ind_bits.append("Ord Lv%d" % ord_lv)
		if fnd_lv > 0:
			ind_bits.append("Fnd Lv%d" % fnd_lv)
		var ind_tag: String = ("  ·  " + " / ".join(ind_bits)) if not ind_bits.is_empty() else ""
		var l1 := Label.new()
		l1.text = "%s%s%s%s  —  %s%s" % [str(r["name"]), yard_tag, blk_tag, occ_tag, depot_tag, ind_tag]
		l1.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
		vb.add_child(l1)
		var l2 := Label.new()
		l2.text = "+%d Cr  ·  +%d Msl  ·  +%d Spr / mo" % [roundi(float(r["econ_cr"])), int(r["missiles"]), int(r["spares"])]
		l2.add_theme_font_size_override("font_size", 11)
		l2.add_theme_color_override("font_color", Color(0.95, 0.86, 0.48))
		vb.add_child(l2)
		if raid_m > 0 or raid_s > 0:
			var r_bits := PackedStringArray()
			if raid_m > 0:
				var m_days := maxf(1.0, float(r.get("raid_msl_days", float(raid_m) * 30.0)))
				var m_pct := clampi(roundi(100.0 * (1.0 - m_days / 120.0)), 0, 99)
				r_bits.append("Munitions -50%% (%dd · %d%% repaired)" % [ceili(m_days), m_pct])
			if raid_s > 0:
				var s_days := maxf(1.0, float(r.get("raid_spr_days", float(raid_s) * 30.0)))
				var s_pct := clampi(roundi(100.0 * (1.0 - s_days / 120.0)), 0, 99)
				r_bits.append("Spares/Yard (%dd · %d%% repaired)" % [ceili(s_days), s_pct])
			var l_raid := Label.new()
			l_raid.text = "RAID DAMAGE (Auto-Repairing): " + ", ".join(r_bits)
			l_raid.add_theme_font_size_override("font_size", 10)
			l_raid.add_theme_color_override("font_color", Color(1.0, 0.56, 0.42))
			vb.add_child(l_raid)

		var f_row := HBoxContainer.new()
		f_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		f_row.add_theme_constant_override("separation", 4)
		hb.add_child(f_row)
		var has_yard := bool(sys.get("shipyard", false))
		for fid_f in BuLogType.FOCUS_ORDER:
			if str(fid_f) == "hull_parts" and not has_yard:
				continue
			var fdef: Dictionary = BuLogType.FOCUS_DEFS[fid_f]
			var fb := Button.new()
			fb.text = str(fdef["label"])
			fb.tooltip_text = str(fdef.get("desc", ""))
			fb.modulate = Color(0.45, 1.0, 0.72) if str(fid_f) == cur_foc else Color(0.76, 0.82, 0.88)
			var cap_sid := sid
			var cap_foc := str(fid_f)
			fb.pressed.connect(func() -> void:
				var res := BuLogType.set_system_focus(state, state.player_faction, cap_sid, cap_foc)
				changed.emit(str(res.get("msg", "")))
			)
			f_row.add_child(fb)

		var ubtn := Button.new()
		var djob: Dictionary = r.get("depot_build_job", {})
		if not djob.is_empty():
			var tgt_lv := int(djob.get("target_level", depot_lv + 1))
			var d_left := ceili(maxf(0.0, float(djob.get("days_total", 150.0)) - float(djob.get("days_done", 0.0))))
			ubtn.text = "Building T%d (%dd left)" % [tgt_lv, d_left]
			ubtn.tooltip_text = "Constructing Tier %d Naval Depot at %s (%d days remaining)." % [tgt_lv, str(r["name"]), d_left]
			ubtn.disabled = true
		elif depot_lv >= BuLogType.MAX_DEPOT_LEVEL:
			var max_upkeep := int(BuLogType.DEPOT_ANNUAL_UPKEEP_BY_TIER.get(BuLogType.MAX_DEPOT_LEVEL, 540))
			var max_mcap := int(BuLogType.DEPOT_TIER_MISSILE_CAP.get(BuLogType.MAX_DEPOT_LEVEL, 3400))
			var max_scap := int(BuLogType.DEPOT_TIER_SPARES_CAP.get(BuLogType.MAX_DEPOT_LEVEL, 600))
			ubtn.text = "Depot Max"
			ubtn.tooltip_text = "Tier 3 Fleet Base (Maximum): +50%% local Missiles & Spares output, +%d Msl / +%d Spr storage cap (%d Cr/yr depot upkeep)." % [max_mcap, max_scap, max_upkeep]
			ubtn.disabled = true
		else:
			var uc := BuLogType.depot_upgrade_cost(depot_lv, state.player_faction)
			var next_lv := depot_lv + 1
			var build_d := roundi(float(uc.get("days", 150.0)))
			var next_upkeep := int(BuLogType.DEPOT_ANNUAL_UPKEEP_BY_TIER.get(next_lv, 180))
			var next_mcap := int(BuLogType.DEPOT_TIER_MISSILE_CAP.get(next_lv, 800))
			var next_scap := int(BuLogType.DEPOT_TIER_SPARES_CAP.get(next_lv, 140))
			if depot_lv <= 0:
				ubtn.text = "Build Depot T1 (%dCr/%dSpr)" % [int(uc["cr"]), int(uc["spares"])]
				ubtn.tooltip_text = "Construct a Tier 1 Forward Naval Depot at %s (%d days):\n• Unlocks local missile production (100%%) & full spares output (100%%).\n• Adds +%d Msl / +%d Spr empire storage cap.\n• Annual upkeep: %d Cr/yr." % [
					str(r["name"]), build_d, next_mcap, next_scap, next_upkeep]
			else:
				var next_bonus := (next_lv - 1) * 25
				ubtn.text = "Depot T%d (%dCr/%dSpr)" % [next_lv, int(uc["cr"]), int(uc["spares"])]
				ubtn.tooltip_text = "Upgrade %s Naval Depot to Tier %d (%d days):\n• Boosts local Missiles & Spares output to +%d%%.\n• Raises depot storage cap to +%d Msl / +%d Spr.\n• Total depot upkeep at T%d: %d Cr/yr." % [
					str(r["name"]), next_lv, build_d, next_bonus, next_mcap, next_scap, next_lv, next_upkeep]
			ubtn.disabled = (float(emp["treasury"]) < float(uc["cr"]) or int(emp["spares"]) < int(uc["spares"]))
			var cap_usid := sid
			ubtn.pressed.connect(func() -> void:
				var res := BuLogType.upgrade_depot(state, state.player_faction, cap_usid)
				changed.emit(str(res.get("msg", "")))
			)
		hb.add_child(ubtn)

		# Build 282: Inline Defense Industry Investment buttons (Ordnance Works & Spares Foundry) on major hubs
		if is_hub:
			var job_busy: bool = not ijob.is_empty()
			var job_kind: String = str(ijob.get("kind", "")) if job_busy else ""
			var job_dleft: int = ceili(maxf(0.0, float(ijob.get("days_total", 120.0)) - float(ijob.get("days_done", 0.0)))) if job_busy else 0
			for ikind in ["ordnance", "spares"]:
				var idef: Dictionary = BuLogType.INDUSTRY_DEFS[ikind]
				var cur_ilv: int = ord_lv if ikind == "ordnance" else fnd_lv
				var upkeep_lv: int = int(idef.get("upkeep_per_lv", 0))
				var ibtn := Button.new()
				ibtn.add_theme_font_size_override("font_size", 11)
				if job_busy and job_kind == ikind:
					var tgt_ilv: int = int(ijob.get("target_level", cur_ilv + 1))
					ibtn.text = "%s Lv%d (%dd)" % [str(idef.get("short", ikind)), tgt_ilv, job_dleft]
					ibtn.tooltip_text = "Constructing %s Lv %d at %s (%d days remaining)." % [str(idef.get("label", ikind)), tgt_ilv, str(r["name"]), job_dleft]
					ibtn.disabled = true
				elif cur_ilv >= BuLogType.MAX_INDUSTRY_LEVEL:
					ibtn.text = "%s Max" % str(idef.get("short", ikind))
					ibtn.tooltip_text = "%s Lv %d (Maximum) at %s.\n• %s\n• Annual upkeep: %d Cr/yr." % [
						str(idef.get("label", ikind)), cur_ilv, str(r["name"]), str(idef.get("desc", "")), cur_ilv * upkeep_lv]
					ibtn.disabled = true
				else:
					var ic: Dictionary = BuLogType.industry_upgrade_cost(ikind, cur_ilv)
					var ic_cr: int = int(ic.get("cr", 0))
					var ic_spr: int = int(ic.get("spares", 0))
					var ic_days: int = roundi(float(ic.get("days", 120.0)))
					var nxt_ilv: int = cur_ilv + 1
					ibtn.text = "%s Lv%d (%dCr)" % [str(idef.get("short", ikind)), nxt_ilv, ic_cr]
					ibtn.tooltip_text = "Build %s Lv %d at %s (%d Cr, %d Spares, %d days):\n• %s\n• Annual upkeep: +%d Cr/yr (Total %d Cr/yr)." % [
						str(idef.get("label", ikind)), nxt_ilv, str(r["name"]), ic_cr, ic_spr, ic_days, str(idef.get("desc", "")), upkeep_lv, nxt_ilv * upkeep_lv]
					ibtn.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0) if ikind == "ordnance" else Color(0.55, 1.0, 0.78))
					ibtn.disabled = job_busy or float(emp.get("treasury", 0.0)) < float(ic_cr) or int(emp.get("spares", 0)) < ic_spr
					var cap_isid: String = sid
					var cap_ikind: String = ikind
					ibtn.pressed.connect(func() -> void:
						var ires := BuLogType.upgrade_defense_industry(state, state.player_faction, cap_isid, cap_ikind)
						changed.emit(str(ires.get("msg", "")))
					)
				hb.add_child(ibtn)

		# Build 116: Per-System Missile Production % Sliders (auto-normalizing to 100%, just like BuRes!)
		var ord_row := HBoxContainer.new()
		ord_row.add_theme_constant_override("separation", 6)
		card_v.add_child(ord_row)
		var o_alloc: Dictionary = r.get("ordnance_alloc", BuLogType.ensure_system_ordnance_alloc(sys))
		var o_bd: Dictionary = r.get("missile_breakdown", {})
		var cap_osid := sid
		for mt in MissileTypesType.ORDER:
			var m_sp: Dictionary = MissileTypesType.SPECS[mt]
			var pct_v := float(o_alloc.get(mt, 0.0))
			var mo_y := int(o_bd.get(mt, 0))
			var rate_x := MissileTypesType.prod_mult(mt)
			var tip_o := "%s (%s) — Production Speed: %.2fx\n%s\nDrag slider to allocate %s's missile factory output (all 5 types auto-balance to 100%%)." % [
				str(m_sp["name"]), "STD" if mt == "standard" else str(m_sp["tag"]), rate_x, str(m_sp.get("desc", "")), str(r["name"])]
			var cell := HBoxContainer.new()
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.add_theme_constant_override("separation", 3)
			ord_row.add_child(cell)
			var ml_o := Label.new()
			ml_o.text = "%s %d%%" % ["Std" if mt == "standard" else MissileTypesType.short_tag(mt), roundi(pct_v)]
			ml_o.custom_minimum_size = Vector2(56.0, 0.0)
			ml_o.mouse_filter = Control.MOUSE_FILTER_STOP
			ml_o.tooltip_text = tip_o
			ml_o.add_theme_font_size_override("font_size", 10)
			ml_o.add_theme_color_override("font_color", Color(0.68, 0.92, 1.0) if pct_v > 0.5 else Color(0.55, 0.62, 0.70))
			cell.add_child(ml_o)
			var sl_o := HSlider.new()
			sl_o.min_value = 0.0
			sl_o.max_value = 100.0
			sl_o.step = 5.0
			sl_o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sl_o.custom_minimum_size = Vector2(56.0, 14.0)
			sl_o.tooltip_text = tip_o
			sl_o.set_value_no_signal(pct_v)
			var cap_mt := str(mt)
			var cap_tag := "Std" if mt == "standard" else MissileTypesType.short_tag(mt)
			var cap_lbl := ml_o
			var drag_st := {"dragging": false}
			sl_o.drag_started.connect(func() -> void:
				drag_st["dragging"] = true
			)
			sl_o.value_changed.connect(func(v: float) -> void:
				cap_lbl.text = "%s %d%%" % [cap_tag, roundi(v)]
				cap_lbl.add_theme_color_override("font_color", Color(0.68, 0.92, 1.0) if v > 0.5 else Color(0.55, 0.62, 0.70))
				if updating_ui or state == null or bool(drag_st["dragging"]):
					return
				updating_ui = true
				var res := BuLogType.set_system_ordnance_pct(state, state.player_faction, cap_osid, cap_mt, v)
				updating_ui = false
				changed.emit(str(res.get("msg", "")))
			)
			sl_o.drag_ended.connect(func(val_changed: bool) -> void:
				drag_st["dragging"] = false
				if not val_changed or updating_ui or state == null:
					return
				updating_ui = true
				var res := BuLogType.set_system_ordnance_pct(state, state.player_faction, cap_osid, cap_mt, float(sl_o.value))
				updating_ui = false
				changed.emit(str(res.get("msg", "")))
			)
			cell.add_child(sl_o)
			var yl_o := Label.new()
			yl_o.text = "+%d" % mo_y
			yl_o.custom_minimum_size = Vector2(28.0, 0.0)
			yl_o.mouse_filter = Control.MOUSE_FILTER_STOP
			yl_o.tooltip_text = tip_o
			yl_o.add_theme_font_size_override("font_size", 10)
			yl_o.add_theme_color_override("font_color", Color(0.95, 0.88, 0.48) if mo_y > 0 else Color(0.46, 0.52, 0.60))
			cell.add_child(yl_o)
		for p_spec in [["Std", "standard", "100% Standard Missiles"], ["Mix", "mixed", "Balanced 60% Std / 40% Specialty Mix"]]:
			var pbtn := Button.new()
			pbtn.text = str(p_spec[0])
			pbtn.tooltip_text = str(p_spec[2])
			pbtn.add_theme_font_size_override("font_size", 10)
			var cap_pr := str(p_spec[1])
			pbtn.pressed.connect(func() -> void:
				var res := BuLogType.set_system_ordnance_line(state, state.player_faction, cap_osid, cap_pr)
				changed.emit(str(res.get("msg", "")))
			)
			ord_row.add_child(pbtn)
	if sys_pager != null:
		sys_pager.sync_pages()

	# Orbiting fleet resupply list
	CicWidgetsType.clear_children(resupply_box)
	var any_flt := false
	for flt_id in state.fleets.keys():
		var flt: Dictionary = state.fleets[flt_id]
		if str(flt["faction"]) != pf or str(flt["transit_to"]) != "":
			continue
		var sys: Dictionary = state.systems.get(str(flt["system_id"]), {})
		if sys.is_empty() or str(sys.get("owner", "")) != pf:
			continue
		var min_m := 100.0
		for sh in (flt["ships"] as Array):
			min_m = minf(min_m, minf(float((sh as Dictionary).get("mag_pct", 100.0)), float((sh as Dictionary).get("cm_pct", 100.0))))
		if min_m >= 99.5:
			continue
		any_flt = true
		var rhb := HBoxContainer.new()
		resupply_box.add_child(rhb)
		var rl := Label.new()
		rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var f_sup := BuLogType.evaluate_fleet_supply_line(state, flt)
		rl.text = "%s @ %s — lowest mag %d%% · %s" % [str(flt["name"]), str(sys["name"]), roundi(min_m), str(f_sup.get("label", "In Supply"))]
		rhb.add_child(rl)
		var rbtn := Button.new()
		rbtn.text = "Rearm Fleet Now"
		rbtn.disabled = int(emp["missiles"]) <= 0
		var cap_fid := str(flt_id)
		rbtn.pressed.connect(func() -> void:
			var res := BuLogType.resupply_fleet_now(state, state.player_faction, cap_fid)
			changed.emit(str(res.get("msg", "")))
		)
		rhb.add_child(rbtn)
	if not any_flt:
		var ok := Label.new()
		ok.text = "All friendly fleets stationed in friendly systems have full missile & CM magazines."
		ok.add_theme_font_size_override("font_size", 11)
		ok.add_theme_color_override("font_color", Color(0.58, 0.86, 0.70))
		resupply_box.add_child(ok)
	if resupply_pager != null:
		resupply_pager.sync_pages()


func _refresh_convoys(pf: String) -> void:
	var prev_orig := str(_origin_ids[origin_opt.selected]) if (origin_opt.selected >= 0 and origin_opt.selected < _origin_ids.size()) else ""
	origin_opt.clear()
	_origin_ids.clear()
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		if str(s.get("owner", "")) == pf:
			origin_opt.add_item(str(s["name"]))
			_origin_ids.append(str(sid))
	if prev_orig != "" and _origin_ids.has(prev_orig):
		origin_opt.select(_origin_ids.find(prev_orig))
	elif not _origin_ids.is_empty():
		origin_opt.select(0)

	var prev_dest_kind := ""
	var prev_dest_id := ""
	if dest_opt.selected >= 0 and dest_opt.selected < _dest_specs.size():
		var prev_d: Dictionary = _dest_specs[dest_opt.selected]
		prev_dest_kind = str(prev_d["kind"])
		prev_dest_id = str(prev_d["id"])
	dest_opt.clear()
	_dest_specs.clear()
	for fid in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid]
		if str(flt.get("faction", "")) != pf:
			continue
		var loc_n := str((state.systems.get(str(flt["system_id"]), {}) as Dictionary).get("name", "?"))
		dest_opt.add_item("[Fleet] %s (@ %s)" % [str(flt["name"]), loc_n])
		_dest_specs.append({"kind": "fleet", "id": str(fid)})
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		var ow := str(s.get("owner", ""))
		if ow == pf or ow == "" or ow == "neutral":
			var tag := "Home" if ow == pf else ("Frontier" if ow == "" else "Neutral")
			dest_opt.add_item("[%s] %s" % [tag, str(s["name"])])
			_dest_specs.append({"kind": "sys", "id": str(sid)})
	var restored_dest := -1
	if prev_dest_id != "":
		for di in range(_dest_specs.size()):
			var ds: Dictionary = _dest_specs[di]
			if str(ds["kind"]) == prev_dest_kind and str(ds["id"]) == prev_dest_id:
				restored_dest = di
				break
	if restored_dest >= 0:
		dest_opt.select(restored_dest)
	elif not _dest_specs.is_empty():
		dest_opt.select(0)

	_refresh_escort_picker()
	# Refresh live stockpile numbers inside Custom Specialty Ordnance tooltips
	var emp_st2 := BuLogType.ensure_missile_stocks(state.empires[pf] as Dictionary)
	for mt in MissileTypesType.ORDER:
		var m_sp2: Dictionary = MissileTypesType.SPECS[mt]
		var avail_q := int(emp_st2.get(mt, 0))
		var full_tip := "%s (%s) — Available in Stockpile: %d\n%s" % [
			str(m_sp2["name"]), "STD" if mt == "standard" else str(m_sp2["tag"]), avail_q, str(m_sp2.get("desc", ""))]
		if custom_ord_labels.has(mt):
			(custom_ord_labels[mt] as Label).tooltip_text = full_tip
		if custom_ord_spins.has(mt):
			var sp_t: SpinBox = custom_ord_spins[mt]
			sp_t.tooltip_text = full_tip
			sp_t.get_line_edit().tooltip_text = full_tip
	_update_cargo_desc()
	dispatch_btn.disabled = _origin_ids.is_empty() or _dest_specs.is_empty()

	# Active friendly convoys list
	CicWidgetsType.clear_children(active_convoys_box)
	var my_count := 0
	for cid in state.convoys.keys():
		var cnv: Dictionary = state.convoys[cid]
		if str(cnv.get("faction", "")) != pf:
			continue
		my_count += 1
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _card_style(Color(0.32, 0.56, 0.78, 0.75)))
		active_convoys_box.add_child(pc)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		pc.add_child(hb)
		var info := Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tgt_n := str((state.systems.get(str(cnv.get("target_sys_id", "")), {}) as Dictionary).get("name", "?"))
		var is_loading := str(cnv.get("status", "transit")) == "loading"
		var leg_txt := ""
		if is_loading:
			var l_rem := maxf(0.1, float(cnv.get("load_days_left", 1.0)))
			var orig_n := str((state.systems.get(str(cnv.get("system_id", "")), {}) as Dictionary).get("name", "?"))
			leg_txt = "LOADING AT %s (%.1fd left) -> Final: %s" % [orig_n, l_rem, tgt_n]
		elif str(cnv.get("transit_to", "")) != "":
			var rem := maxf(0.1, float(cnv.get("transit_days", 1.0)) - float(cnv.get("transit_progress", 0.0)))
			var next_n := str((state.systems.get(str(cnv["transit_to"]), {}) as Dictionary).get("name", "?"))
			leg_txt = "-> %s (%.1fd) -> Final: %s" % [next_n, rem, tgt_n]
		else:
			leg_txt = "@ %s" % tgt_n
		var esc_id := str(cnv.get("escort_fleet_id", ""))
		var esc_lbl := "Escort: %s" % str((state.fleets[esc_id] as Dictionary)["name"]) if (esc_id != "" and state.fleets.has(esc_id)) else "UNESCORTED"
		var rep_tag := " [AUTO-REPEAT]" if bool(cnv.get("auto_repeat", false)) else ""
		info.text = "%s [%s]  %s  ·  %s%s" % [str(cnv["name"]), LogisticsConvoysType.cargo_summary(cnv), leg_txt, esc_lbl, rep_tag]
		info.add_theme_color_override("font_color", Color(0.62, 0.94, 1.0) if is_loading else (Color(0.92, 0.96, 1.0) if esc_id != "" else Color(1.0, 0.84, 0.45)))
		hb.add_child(info)
		var rbtn := Button.new()
		rbtn.text = "Cancel (100%)" if is_loading else "Recall (80%)"
		rbtn.tooltip_text = "Cancel loading and return 100% of cargo to stockpiles." if is_loading else "Recall convoy and return 80% of loaded Missiles/Spares (and 100% Crew) to stockpiles."
		var cap_cid := str(cid)
		rbtn.pressed.connect(func() -> void:
			var res := LogisticsConvoysType.cancel_convoy(state, state.player_faction, cap_cid)
			changed.emit(str(res.get("msg", "")))
		)
		hb.add_child(rbtn)
	if my_count == 0:
		var none_l := Label.new()
		none_l.text = "No active military supply convoys. Dispatch one above to rearm, repair, or reinforce deployed forward fleets!"
		none_l.add_theme_font_size_override("font_size", 11)
		none_l.add_theme_color_override("font_color", Color(0.68, 0.82, 0.92))
		active_convoys_box.add_child(none_l)
	if convoy_pager != null:
		convoy_pager.sync_pages()

	# Civilian traffic overview
	var my_traders := 0
	var tot_traders := 0
	var prospectors := 0
	for item in state.civilian_ships:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var cd: Dictionary = item
		if str(cd.get("kind", "trader")) == "prospector":
			prospectors += 1
		else:
			tot_traders += 1
			if str(cd.get("faction", "")) == pf:
				my_traders += 1
	civ_summary_lbl.text = "Autonomous Galaxy Shipping:  %d Friendly Merchants (%d Total Traders)  ·  %d Frontier Prospectors surveying unclaimed systems  ·  Keep patrol fleets on key lanes to deter pirates!" % [
		my_traders, tot_traders, prospectors]


func _refresh_warfare(_pf: String) -> void:
	if warfare_root == null or state == null:
		return
	var cw: Dictionary = ConvoyWarfareType.ensure_warfare(state)
	var st: Dictionary = cw.get("stats", {}) as Dictionary
	var press: Dictionary = ConvoyWarfareType.raider_pressure_summary(state)
	var t_lvl: String = str(press.get("threat_level", "LOW"))
	var fac_bits := PackedStringArray()
	for f_item in (press.get("by_faction", []) as Array):
		var fd: Dictionary = f_item
		fac_bits.append("%s: %d raider%s (P%d)" % [str(fd["name"]), int(fd["raiders"]), "" if int(fd["raiders"]) == 1 else "s", int(fd["pressure"])])
	var fac_str: String = " · ".join(fac_bits) if not fac_bits.is_empty() else "No active hostile commerce raiders detected"
	warfare_pressure_lbl.text = "COMMERCE-RAIDER THREAT: %s (%d active raiders — %s)  |  Escort Intercepts: %d  ·  Q-Ship Ambushes: %d (%d sunk)  ·  Raids Suffered: %d (-%d Cr)  ·  Protected: +%d Cr" % [
		t_lvl, int(press.get("total_raiders", 0)), fac_str,
		int(st.get("escort_interceptions", 0)), int(st.get("qship_ambushes", 0)), int(st.get("qship_raiders_sunk", 0)),
		int(st.get("raids_suffered", 0)), roundi(float(st.get("cr_lost", 0.0))), roundi(float(st.get("cr_protected", 0.0)))]
	var t_col: Color = Color(1.0, 0.38, 0.34) if t_lvl == "SEVERE" else (Color(1.0, 0.72, 0.34) if t_lvl == "ELEVATED" else (Color(1.0, 0.88, 0.52) if t_lvl == "MODERATE" else Color(0.55, 1.0, 0.76)))
	warfare_pressure_lbl.add_theme_color_override("font_color", t_col)

	# 1. Q-Ship Ambush Patrols
	CicWidgetsType.clear_children(qship_list_box)
	var qships: Array = ConvoyWarfareType.player_qship_fleets(state)
	for q_item in qships:
		var qd: Dictionary = q_item
		var q_active: bool = bool(qd.get("ambush_active", false))
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _card_style(Color(0.36, 0.94, 0.82, 0.82) if q_active else Color(0.28, 0.52, 0.72, 0.74)))
		qship_list_box.add_child(pc)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		pc.add_child(hb)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(vb)
		var d_tag: String = "[DISGUISED]" if bool(qd.get("disguised", false)) else "[REVEALED]"
		var l1 := Label.new()
		l1.text = "%s (%d Q-Ship%s)  @ %s  %s" % [str(qd["name"]), int(qd["ship_count"]), "" if int(qd["ship_count"]) == 1 else "s", str(qd["loc_name"]), d_tag]
		l1.add_theme_font_size_override("font_size", 12)
		l1.add_theme_color_override("font_color", Color(0.55, 1.0, 0.84) if q_active else Color(0.86, 0.94, 1.0))
		vb.add_child(l1)
		var l2 := Label.new()
		l2.text = "Ambush Patrol ACTIVE — %s" % str(qd.get("patrol_summary", "Patrolling")) if q_active else "Idle — Assign to patrol raided lanes disguised as a merchantman (+25%% ambush surprise)"
		l2.add_theme_font_size_override("font_size", 10)
		l2.add_theme_color_override("font_color", Color(0.74, 0.88, 0.94))
		vb.add_child(l2)
		var btn := Button.new()
		var cap_qfid: String = str(qd["fleet_id"])
		if q_active:
			btn.text = "Stand Down"
			btn.add_theme_color_override("font_color", Color(1.0, 0.78, 0.45))
			btn.pressed.connect(func() -> void:
				var res := ConvoyWarfareType.stop_qship_ambush_patrol(state, cap_qfid)
				changed.emit(str(res.get("msg", "")))
			)
		else:
			btn.text = "Launch Ambush Patrol"
			btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.78))
			btn.pressed.connect(func() -> void:
				var res := ConvoyWarfareType.start_qship_ambush_patrol(state, cap_qfid)
				changed.emit(str(res.get("msg", "")))
			)
		hb.add_child(btn)
	if qships.is_empty():
		var none_q := Label.new()
		none_q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none_q.text = "No pure Q-Ship squadrons currently in commission. Construct Wayfarer-class Q-Ships via BuShips (requires Q-Ship Conversion tech) and assign them here to lure Havenite, Silesian, and Pirate raiders into ambush traps!"
		none_q.add_theme_font_size_override("font_size", 11)
		none_q.add_theme_color_override("font_color", Color(0.68, 0.82, 0.92))
		qship_list_box.add_child(none_q)
	if qship_pager != null:
		qship_pager.sync_pages()

	# 2. Active Freighter Lanes
	CicWidgetsType.clear_children(lane_list_box)
	var lanes: Array = ConvoyWarfareType.active_freighter_lanes(state)
	for l_item in lanes:
		var ld: Dictionary = l_item
		var r_lbl: String = str(ld.get("risk_label", "SECURED"))
		var l_col: Color = Color(1.0, 0.42, 0.36, 0.84) if r_lbl == "CONTESTED" else (Color(1.0, 0.78, 0.34, 0.82) if r_lbl == "EXPOSED" else Color(0.32, 0.74, 0.62, 0.76))
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _card_style(l_col))
		lane_list_box.add_child(pc)
		var vb := VBoxContainer.new()
		pc.add_child(vb)
		var wh_tag: String = " [WH]" if bool(ld.get("wormhole", false)) else ""
		var l1 := Label.new()
		l1.text = "%s <-> %s%s  [%s · %s]" % [str(ld["a_name"]), str(ld["b_name"]), wh_tag, str(ld["stage_short"]), r_lbl]
		l1.add_theme_font_size_override("font_size", 12)
		l1.add_theme_color_override("font_color", Color(1.0, 0.56, 0.48) if r_lbl == "CONTESTED" else (Color(1.0, 0.88, 0.48) if r_lbl == "EXPOSED" else Color(0.68, 0.96, 0.82)))
		vb.add_child(l1)
		var cov_bits := PackedStringArray()
		if int(ld.get("qships_on", 0)) > 0:
			cov_bits.append("%d Q-Ship" % int(ld["qships_on"]))
		if bool(ld.get("patrolled", false)):
			cov_bits.append("Patrolled")
		if cov_bits.is_empty():
			cov_bits.append("Unescorted")
		var l2 := Label.new()
		l2.text = "+%d Cr/mo  ·  %d traders  ·  Raiders: %d  ·  Raids: %d / Intercepts: %d  ·  %s" % [
			int(ld["cr_mo"]), int(ld["traders_n"]), int(ld["raiders_near"]), int(ld["raids"]), int(ld["interceptions"]), ", ".join(cov_bits)]
		l2.add_theme_font_size_override("font_size", 10)
		l2.add_theme_color_override("font_color", Color(0.76, 0.86, 0.94))
		vb.add_child(l2)
	if lanes.is_empty():
		var none_l := Label.new()
		none_l.text = "No established freighter lanes yet. Civilian merchants will carve active trade lanes as they transit between friendly and neutral systems."
		none_l.add_theme_font_size_override("font_size", 11)
		none_l.add_theme_color_override("font_color", Color(0.68, 0.82, 0.92))
		lane_list_box.add_child(none_l)
	if lane_pager != null:
		lane_pager.sync_pages()

	# 3. Raid & Escort Interception Reports
	CicWidgetsType.clear_children(report_list_box)
	var reps: Array = cw.get("reports", []) as Array
	for r_item in reps:
		var rd: Dictionary = r_item
		var rk: String = str(rd.get("kind", ""))
		var r_col: Color = Color(1.0, 0.48, 0.42) if rk == "raid_loss" else (Color(0.45, 1.0, 0.82) if rk == "qship_ambush" else (Color(0.55, 0.92, 1.0) if rk == "escort_intercept" else Color(1.0, 0.86, 0.46)))
		var rl := Label.new()
		rl.text = "[%s · %s]  %s" % [str(rd.get("date", "")), str(rd.get("outcome", "REPORT")), str(rd.get("summary", ""))]
		rl.add_theme_font_size_override("font_size", 11)
		rl.add_theme_color_override("font_color", r_col)
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		report_list_box.add_child(rl)
	if reps.is_empty():
		var none_r := Label.new()
		none_r.text = "No raid or escort interception reports logged yet. Reports populate automatically as raiders strike trade lanes, escorts drive them off, or Q-Ships spring ambushes."
		none_r.add_theme_font_size_override("font_size", 11)
		none_r.add_theme_color_override("font_color", Color(0.68, 0.82, 0.92))
		report_list_box.add_child(none_r)
	if report_pager != null:
		report_pager.sync_pages()
