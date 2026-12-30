# Build 113 (Slice 5): Office of Naval Intelligence (ONI) UI Panel — Monthly Dossiers,
# High-Stakes Funded Covert Operations & Timed Naval Prep Quests.
class_name OniPanel
extends VBoxContainer

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const OniType = preload("res://scripts/strategic/oni_system.gd")
const PirateOpsType = preload("res://scripts/strategic/pirate_ops.gd")
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const CicPagedListType = preload("res://scripts/ui/cic_paged_list.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const PortraitFrameType = preload("res://scripts/ui/portrait_frame.gd")
const OfficerMoraleType = preload("res://scripts/strategic/officer_morale.gd")

signal changed(msg: String)

var state: StrategicStateType
var active_mode := "dossiers" # "dossiers" | "ops" | "upgrades" | "pirate"

var mode_dos_btn: Button
var mode_ops_btn: Button
var mode_rec_btn: Button
var mode_upg_btn: Button
var mode_pir_btn: Button
var telemetry_pills_box: HBoxContainer
var rec_root: VBoxContainer
var rec_sys_opt: OptionButton
var rec_deploy_btn: Button
var rec_info_lbl: Label
var rec_beacon_pager: CicPagedListType
var rec_beacon_box: VBoxContainer
var rec_sight_pager: CicPagedListType
var rec_sight_box: VBoxContainer
var _rec_sys_ids: Array = []
var upg_root: VBoxContainer
var upg_pager: CicPagedListType
var upg_box: Container
var pir_root: VBoxContainer
var pir_tier_lbl: Label
var pir_tier_pb: ProgressBar
var pir_nem_pf: PortraitFrameType
var pir_hunt_lbl: Label
var pir_interrogate_btn: Button
var _pir_active_hunt_den: String = ""
var ransom_pager: CicPagedListType
var ransom_box: VBoxContainer
var bm_pager: CicPagedListType
var bm_box: VBoxContainer

# Mode 1: Monthly Intelligence Dossiers
var dos_root: VBoxContainer
var dos_pager: CicPagedListType
var dos_list_box: VBoxContainer
var comms_radio_btn: Button
var comms_courier_btn: Button
var comms_status_lbl: Label
var mesa_status_lbl: Label
var mesa_purge_btn: Button
var pirate_summary_lbl: Label

# Mode 2: Covert Operations & Timed Naval Prep Quests
var ops_root: VBoxContainer
var op_kind_opt: OptionButton
var tgt_emp_lbl: Label
var tgt_emp_opt: OptionButton
var tgt_sys_lbl: Label
var tgt_sys_opt: OptionButton
var fund_opt: OptionButton
var op_preview_lbl: Label
var stage_btn: Button
var staged_pager: CicPagedListType
var staged_ops_box: VBoxContainer
var history_pager: CicPagedListType
var history_box: VBoxContainer

var _tgt_emp_ids: Array = []
var _tgt_sys_ids: Array = []


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)


func _ready() -> void:
	_build_ui()


func _card_style(border: Color = Color(0.62, 0.38, 0.85, 0.78)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.045, 0.085, 0.94)
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	return sb


func _build_ui() -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	add_child(top)
	mode_dos_btn = Button.new()
	mode_dos_btn.text = "Monthly Intel Dossiers"
	mode_dos_btn.pressed.connect(func() -> void:
		active_mode = "dossiers"
		_sync_mode()
		if state != null:
			refresh(state)
	)
	top.add_child(mode_dos_btn)
	mode_ops_btn = Button.new()
	mode_ops_btn.text = "Covert Ops & Naval Quests"
	mode_ops_btn.tooltip_text = "Fund ONI espionage & depot sabotage operations, complete timed Naval Prep Quests for huge odds bonuses, and execute strikes."
	mode_ops_btn.pressed.connect(func() -> void:
		active_mode = "ops"
		_sync_mode()
		if state != null:
			refresh(state)
	)
	top.add_child(mode_ops_btn)
	mode_rec_btn = Button.new()
	mode_rec_btn.text = "Recon Network"
	mode_rec_btn.tooltip_text = "Deploy stealth listening beacons in neutral/border systems and review Last-Known Fleet Sightings (LKS)."
	mode_rec_btn.pressed.connect(func() -> void:
		active_mode = "recon"
		_sync_mode()
		if state != null:
			refresh(state)
	)
	top.add_child(mode_rec_btn)
	mode_upg_btn = Button.new()
	mode_upg_btn.text = "Directorates & Upgrades"
	mode_upg_btn.tooltip_text = "Upgrade ONI institutional directorates (SIGINT, Deep-Cover, Counter-Intel, Black-Ops) to boost odds, expand slots, and unlock advanced ops."
	mode_upg_btn.pressed.connect(func() -> void:
		active_mode = "upgrades"
		_sync_mode()
		if state != null:
			refresh(state)
	)
	top.add_child(mode_upg_btn)
	mode_pir_btn = Button.new()
	mode_pir_btn.text = "Pirate Ops & Black Market"
	mode_pir_btn.tooltip_text = "Manage pirate ransom communiqués, launch ONI/Navy officer rescue ops, and monitor the escalating Silesian Black Market."
	mode_pir_btn.pressed.connect(func() -> void:
		active_mode = "pirate"
		_sync_mode()
		if state != null:
			refresh(state)
	)
	top.add_child(mode_pir_btn)

	telemetry_pills_box = HBoxContainer.new()
	telemetry_pills_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	telemetry_pills_box.alignment = BoxContainer.ALIGNMENT_END
	telemetry_pills_box.add_theme_constant_override("separation", 6)
	top.add_child(telemetry_pills_box)

	# --- MODE 1: MONTHLY INTEL DOSSIERS ---
	dos_root = VBoxContainer.new()
	dos_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dos_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dos_root.add_theme_constant_override("separation", 8)
	add_child(dos_root)

	var dos_hdr_strip := CicWidgetsType.make_header_strip(Color(0.84, 0.68, 1.0), 8.0, 5.0)
	dos_root.add_child(dos_hdr_strip)
	var dos_hdr := HBoxContainer.new()
	dos_hdr.add_theme_constant_override("separation", 6)
	dos_hdr_strip.add_child(dos_hdr)
	var dos_hl := Label.new()
	dos_hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dos_hl.text = "MONTHLY INTELLIGENCE DOSSIERS"
	dos_hl.add_theme_font_size_override("font_size", 14)
	dos_hl.add_theme_color_override("font_color", Color(0.84, 0.68, 1.0))
	CicThemeType.apply_bold(dos_hl)
	dos_hdr.add_child(dos_hl)
	dos_pager = CicPagedListType.new(3, 1, 6)
	dos_pager.attach_pager_to(dos_hdr)
	dos_root.add_child(dos_pager)
	dos_list_box = dos_pager.content_box as VBoxContainer

	# Build 202: Compact 1-row Admiralty Comms Doctrine strip (Radio vs. Messenger Boats)
	var comms_p := PanelContainer.new()
	comms_p.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.36, 0.82, 0.96, 0.85), 0.0, 3, 12.0, 6.0))
	dos_root.add_child(comms_p)
	var comms_hb := HBoxContainer.new()
	comms_hb.add_theme_constant_override("separation", 8)
	comms_p.add_child(comms_hb)
	var comms_hdr := Label.new()
	comms_hdr.text = "ADMIRALTY COMMS DOCTRINE"
	comms_hdr.add_theme_font_size_override("font_size", 12)
	comms_hdr.add_theme_color_override("font_color", Color(0.54, 0.92, 1.0))
	CicThemeType.apply_bold(comms_hdr)
	comms_hb.add_child(comms_hdr)
	comms_radio_btn = Button.new()
	comms_radio_btn.text = "Interceptable Radio"
	comms_radio_btn.tooltip_text = "Dispatch fleet orders immediately via hyper-radio. Fast, but enemy SIGINT can intercept wartime orders."
	comms_radio_btn.pressed.connect(func() -> void:
		if state == null:
			return
		OniType.set_comms_mode(state, "radio")
		_refresh_comms_strip()
	)
	comms_hb.add_child(comms_radio_btn)
	comms_courier_btn = Button.new()
	comms_courier_btn.text = "Messenger Boats"
	comms_courier_btn.tooltip_text = "Dispatch fleet orders by physical courier boat. Zero radio intercept risk, at the cost of courier transit delay."
	comms_courier_btn.pressed.connect(func() -> void:
		if state == null:
			return
		OniType.set_comms_mode(state, "messenger")
		_refresh_comms_strip()
	)
	comms_hb.add_child(comms_courier_btn)
	comms_status_lbl = Label.new()
	comms_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	comms_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	comms_status_lbl.add_theme_font_size_override("font_size", 12)
	comms_status_lbl.add_theme_color_override("font_color", Color(0.84, 0.93, 1.0))
	comms_hb.add_child(comms_status_lbl)

	# Build 306: Compact 1-row Mesan Alignment Shadow-Ops counter-intel strip
	var mesa_p := PanelContainer.new()
	mesa_p.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.94, 0.44, 0.72, 0.86), 0.14, 3, 12.0, 6.0))
	dos_root.add_child(mesa_p)
	var mesa_hb := HBoxContainer.new()
	mesa_hb.add_theme_constant_override("separation", 8)
	mesa_p.add_child(mesa_hb)
	var mesa_hdr := Label.new()
	mesa_hdr.text = "MESA SHADOW-OPS"
	mesa_hdr.add_theme_font_size_override("font_size", 12)
	mesa_hdr.add_theme_color_override("font_color", Color(1.0, 0.56, 0.82))
	CicThemeType.apply_bold(mesa_hdr)
	mesa_hb.add_child(mesa_hdr)
	mesa_status_lbl = Label.new()
	mesa_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mesa_status_lbl.clip_text = true
	mesa_status_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mesa_status_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	mesa_status_lbl.add_theme_font_size_override("font_size", 12)
	mesa_status_lbl.add_theme_color_override("font_color", Color(0.92, 0.86, 0.98))
	mesa_hb.add_child(mesa_status_lbl)
	mesa_purge_btn = Button.new()
	mesa_purge_btn.text = "Purge Cell"
	mesa_purge_btn.pressed.connect(func() -> void:
		if state == null:
			return
		var res: Dictionary = OniType.purge_mesa_cell(state, state.player_faction)
		changed.emit(str(res.get("msg", "")))
	)
	mesa_hb.add_child(mesa_purge_btn)

	var pir_p := PanelContainer.new()
	pir_p.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.95, 0.42, 0.85, 0.82), 0.0, 3, 12.0, 6.0))
	dos_root.add_child(pir_p)
	pirate_summary_lbl = Label.new()
	pirate_summary_lbl.add_theme_font_size_override("font_size", 12)
	pirate_summary_lbl.add_theme_color_override("font_color", Color(1.0, 0.68, 0.94))
	CicThemeType.apply_bold(pirate_summary_lbl)
	pir_p.add_child(pirate_summary_lbl)

	# --- MODE 2: COVERT OPS & TIMED NAVAL PREP QUESTS ---
	ops_root = VBoxContainer.new()
	ops_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ops_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ops_root.add_theme_constant_override("separation", 8)
	ops_root.visible = false
	add_child(ops_root)

	var stage_p := PanelContainer.new()
	stage_p.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.82, 0.46, 1.0, 0.86), 0.0, 3, 12.0, 9.0))
	ops_root.add_child(stage_p)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	stage_p.add_child(sv)
	var sh_strip := CicWidgetsType.make_header_strip(Color(0.84, 0.62, 1.0), 8.0, 5.0)
	sv.add_child(sh_strip)
	var sh := Label.new()
	sh.text = "STAGE HIGH-STAKES ONI COVERT OPERATION (Optional Timed Naval Prep Quest Massively Boosts Success!)"
	sh.add_theme_font_size_override("font_size", 14)
	sh.add_theme_color_override("font_color", Color(0.88, 0.68, 1.0))
	CicThemeType.apply_bold(sh)
	sh_strip.add_child(sh)

	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 6)
	sv.add_child(g)

	var l1 := Label.new()
	l1.text = "Operation:"
	g.add_child(l1)
	op_kind_opt = OptionButton.new()
	op_kind_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for ok in OniType.OP_ORDER:
		op_kind_opt.add_item(str((OniType.OP_DEFS[ok] as Dictionary)["label"]))
	op_kind_opt.item_selected.connect(func(_i: int) -> void: _update_stage_preview())
	g.add_child(op_kind_opt)

	tgt_emp_lbl = Label.new()
	tgt_emp_lbl.text = "Target Empire:"
	g.add_child(tgt_emp_lbl)
	tgt_emp_opt = OptionButton.new()
	tgt_emp_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tgt_emp_opt.item_selected.connect(func(_i: int) -> void:
		_refresh_target_systems()
		_update_stage_preview()
	)
	g.add_child(tgt_emp_opt)

	tgt_sys_lbl = Label.new()
	tgt_sys_lbl.text = "Target System:"
	g.add_child(tgt_sys_lbl)
	tgt_sys_opt = OptionButton.new()
	tgt_sys_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(tgt_sys_opt)

	var l4 := Label.new()
	l4.text = "Funding Tier:"
	g.add_child(l4)
	fund_opt = OptionButton.new()
	fund_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for fk in OniType.FUNDING_ORDER:
		fund_opt.add_item(str((OniType.FUNDING_TIERS[fk] as Dictionary)["label"]))
	fund_opt.item_selected.connect(func(_i: int) -> void: _update_stage_preview())
	g.add_child(fund_opt)

	var fhb := HBoxContainer.new()
	fhb.add_theme_constant_override("separation", 10)
	sv.add_child(fhb)
	op_preview_lbl = Label.new()
	op_preview_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	op_preview_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	op_preview_lbl.add_theme_font_size_override("font_size", 11)
	op_preview_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98))
	fhb.add_child(op_preview_lbl)

	stage_btn = Button.new()
	stage_btn.text = "Stage Operation & Issue Quest"
	stage_btn.custom_minimum_size = Vector2(0.0, 32.0)
	stage_btn.modulate = Color(0.75, 1.0, 0.72)
	CicThemeType.apply_bold(stage_btn)
	stage_btn.pressed.connect(_on_stage_pressed)
	fhb.add_child(stage_btn)

	# Bottom split: Active Staged Ops + Recent ONI Reports
	var bot := HBoxContainer.new()
	bot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot.add_theme_constant_override("separation", 8)
	ops_root.add_child(bot)

	var st_p := PanelContainer.new()
	st_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	st_p.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.45, 0.85, 0.95, 0.82), 0.0, 3, 12.0, 9.0))
	bot.add_child(st_p)
	var stv := VBoxContainer.new()
	stv.add_theme_constant_override("separation", 6)
	st_p.add_child(stv)
	var st_hdr_strip := CicWidgetsType.make_header_strip(Color(0.58, 0.92, 1.0), 8.0, 5.0)
	stv.add_child(st_hdr_strip)
	var st_hdr := HBoxContainer.new()
	st_hdr.add_theme_constant_override("separation", 6)
	st_hdr_strip.add_child(st_hdr)
	var stl := Label.new()
	stl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stl.text = "ACTIVE STAGED OPERATIONS & NAVAL PREP QUESTS"
	stl.add_theme_font_size_override("font_size", 14)
	stl.add_theme_color_override("font_color", Color(0.58, 0.92, 1.0))
	CicThemeType.apply_bold(stl)
	st_hdr.add_child(stl)
	staged_pager = CicPagedListType.new(3, 1, 5)
	staged_pager.attach_pager_to(st_hdr)
	stv.add_child(staged_pager)
	staged_ops_box = staged_pager.content_box as VBoxContainer

	var h_p := PanelContainer.new()
	h_p.custom_minimum_size = Vector2(340.0, 0.0)
	h_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h_p.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.55, 0.45, 0.72, 0.78), 0.0, 3, 12.0, 9.0))
	bot.add_child(h_p)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 6)
	h_p.add_child(hv)
	var h_hdr_strip := CicWidgetsType.make_header_strip(Color(0.84, 0.72, 1.0), 8.0, 5.0)
	hv.add_child(h_hdr_strip)
	var h_hdr := HBoxContainer.new()
	h_hdr.add_theme_constant_override("separation", 6)
	h_hdr_strip.add_child(h_hdr)
	var hl := Label.new()
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hl.text = "RECENT ONI AFTER-ACTION REPORTS"
	hl.add_theme_font_size_override("font_size", 14)
	hl.add_theme_color_override("font_color", Color(0.84, 0.72, 1.0))
	CicThemeType.apply_bold(hl)
	h_hdr.add_child(hl)
	history_pager = CicPagedListType.new(5, 1, 4)
	history_pager.attach_pager_to(h_hdr)
	hv.add_child(history_pager)
	history_box = history_pager.content_box as VBoxContainer

	# --- MODE 3: PIRATE RANSOMS, RESCUE OPS & BLACK MARKET (Build 136) ---
	pir_root = VBoxContainer.new()
	pir_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pir_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pir_root.add_theme_constant_override("separation", 8)
	add_child(pir_root)

	var tier_p := PanelContainer.new()
	tier_p.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(1.0, 0.56, 0.24, 0.86), 0.0, 3, 12.0, 8.0))
	pir_root.add_child(tier_p)
	var tier_hb := HBoxContainer.new()
	tier_hb.add_theme_constant_override("separation", 10)
	tier_p.add_child(tier_hb)
	pir_nem_pf = PortraitFrameType.new()
	tier_hb.add_child(pir_nem_pf)
	var tier_vb := VBoxContainer.new()
	tier_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tier_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tier_vb.add_theme_constant_override("separation", 5)
	tier_hb.add_child(tier_vb)
	pir_tier_lbl = Label.new()
	pir_tier_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pir_tier_lbl.add_theme_font_size_override("font_size", 13)
	pir_tier_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.48))
	CicThemeType.apply_bold(pir_tier_lbl)
	tier_vb.add_child(pir_tier_lbl)
	pir_tier_pb = ProgressBar.new()
	pir_tier_pb.min_value = 0.0
	pir_tier_pb.max_value = 100.0
	pir_tier_pb.show_percentage = false
	pir_tier_pb.custom_minimum_size = Vector2(0.0, 8.0)
	tier_vb.add_child(pir_tier_pb)

	# Build 333: Compact Capture-for-Intel Pirate Den Hunt strip (no scrollbars)
	var hunt_p := PanelContainer.new()
	hunt_p.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(1.0, 0.72, 0.28, 0.85), 0.0, 3, 10.0, 5.0))
	pir_root.add_child(hunt_p)
	var hunt_hb := HBoxContainer.new()
	hunt_hb.add_theme_constant_override("separation", 8)
	hunt_p.add_child(hunt_hb)
	pir_hunt_lbl = Label.new()
	pir_hunt_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pir_hunt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pir_hunt_lbl.add_theme_font_size_override("font_size", 11)
	pir_hunt_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.62))
	hunt_hb.add_child(pir_hunt_lbl)
	pir_interrogate_btn = Button.new()
	pir_interrogate_btn.text = "Interrogate Crew (%d Cr · Cut 1 Decoy)" % PirateOpsType.INTERROGATE_COST_CR
	pir_interrogate_btn.visible = false
	CicThemeType.apply_bold(pir_interrogate_btn)
	pir_interrogate_btn.pressed.connect(func() -> void:
		if state == null or _pir_active_hunt_den == "":
			return
		var res := PirateOpsType.interrogate_pirate_crew(state, str(state.player_faction), _pir_active_hunt_den)
		changed.emit(str(res.get("msg", "")))
	)
	hunt_hb.add_child(pir_interrogate_btn)

	var p_cols := HBoxContainer.new()
	p_cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_cols.add_theme_constant_override("separation", 8)
	pir_root.add_child(p_cols)

	var rn_p := PanelContainer.new()
	rn_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rn_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rn_p.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.95, 0.42, 0.42, 0.82), 0.0, 3, 10.0, 8.0))
	p_cols.add_child(rn_p)
	var rnv := VBoxContainer.new()
	rnv.add_theme_constant_override("separation", 6)
	rn_p.add_child(rnv)
	var rn_hdr_strip := CicWidgetsType.make_header_strip(Color(1.0, 0.62, 0.58), 8.0, 5.0)
	rnv.add_child(rn_hdr_strip)
	var rn_hdr := HBoxContainer.new()
	rn_hdr.add_theme_constant_override("separation", 6)
	rn_hdr_strip.add_child(rn_hdr)
	var rnl := Label.new()
	rnl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rnl.text = "ONI RANSOM COMMUNIQUES & RESCUE OPS"
	rnl.add_theme_font_size_override("font_size", 14)
	rnl.add_theme_color_override("font_color", Color(1.0, 0.62, 0.58))
	CicThemeType.apply_bold(rnl)
	rn_hdr.add_child(rnl)
	ransom_pager = CicPagedListType.new(3, 1, 5)
	ransom_pager.attach_pager_to(rn_hdr)
	rnv.add_child(ransom_pager)
	ransom_box = ransom_pager.content_box as VBoxContainer

	var bm_p := PanelContainer.new()
	bm_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bm_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bm_p.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.88, 0.68, 0.25, 0.82), 0.0, 3, 10.0, 8.0))
	p_cols.add_child(bm_p)
	var bmv := VBoxContainer.new()
	bmv.add_theme_constant_override("separation", 6)
	bm_p.add_child(bmv)
	var bm_hdr_strip := CicWidgetsType.make_header_strip(Color(1.0, 0.85, 0.44), 8.0, 5.0)
	bmv.add_child(bm_hdr_strip)
	var bm_hdr := HBoxContainer.new()
	bm_hdr.add_theme_constant_override("separation", 6)
	bm_hdr_strip.add_child(bm_hdr)
	var bml := Label.new()
	bml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bml.text = "SILESIAN BLACK MARKET (SEIZED BOOTY — BUYING ARMS PIRATES)"
	bml.add_theme_font_size_override("font_size", 14)
	bml.add_theme_color_override("font_color", Color(1.0, 0.85, 0.44))
	CicThemeType.apply_bold(bml)
	bm_hdr.add_child(bml)
	bm_pager = CicPagedListType.new(4, 1, 5)
	bm_pager.attach_pager_to(bm_hdr)
	bmv.add_child(bm_pager)
	bm_box = bm_pager.content_box as VBoxContainer

	# --- MODE 4 (Build 143): ONI DIRECTORATES & INSTITUTIONAL UPGRADES ---
	upg_root = VBoxContainer.new()
	upg_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upg_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upg_root.add_theme_constant_override("separation", 8)
	add_child(upg_root)
	var upg_hdr := HBoxContainer.new()
	upg_hdr.add_theme_constant_override("separation", 6)
	upg_root.add_child(upg_hdr)
	var upg_hl := Label.new()
	upg_hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upg_hl.text = "ONI DIRECTORATES & INSTITUTIONAL UPGRADES"
	upg_hl.add_theme_font_size_override("font_size", 12)
	upg_hl.add_theme_color_override("font_color", Color(0.55, 0.90, 1.0))
	upg_hdr.add_child(upg_hl)
	upg_pager = CicPagedListType.new(4, 2, 8)
	upg_pager.attach_pager_to(upg_hdr)
	upg_root.add_child(upg_pager)
	upg_box = upg_pager.content_box as Container

	# --- MODE 5 (Build 264): RECON NETWORK & LAST-KNOWN FLEET SIGHTINGS ---
	rec_root = VBoxContainer.new()
	rec_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rec_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rec_root.add_theme_constant_override("separation", 8)
	rec_root.visible = false
	add_child(rec_root)

	var rec_dep_p := PanelContainer.new()
	rec_dep_p.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.36, 0.88, 1.0, 0.86), 0.0, 3, 12.0, 8.0))
	rec_root.add_child(rec_dep_p)
	var rec_dep_v := VBoxContainer.new()
	rec_dep_v.add_theme_constant_override("separation", 6)
	rec_dep_p.add_child(rec_dep_v)
	var rec_hb := HBoxContainer.new()
	rec_hb.add_theme_constant_override("separation", 8)
	rec_dep_v.add_child(rec_hb)
	var rec_hl := Label.new()
	rec_hl.text = "DEPLOY STEALTH RECON BEACON:"
	rec_hl.add_theme_font_size_override("font_size", 12)
	rec_hl.add_theme_color_override("font_color", Color(0.48, 0.94, 1.0))
	CicThemeType.apply_bold(rec_hl)
	rec_hb.add_child(rec_hl)
	rec_sys_opt = OptionButton.new()
	rec_sys_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rec_hb.add_child(rec_sys_opt)
	rec_deploy_btn = Button.new()
	rec_deploy_btn.text = "Deploy Beacon (%d Cr)" % OniType.RECON_BEACON_COST_CR
	rec_deploy_btn.modulate = Color(0.48, 1.0, 0.82)
	CicThemeType.apply_bold(rec_deploy_btn)
	rec_deploy_btn.pressed.connect(_on_deploy_beacon_pressed)
	rec_hb.add_child(rec_deploy_btn)
	rec_info_lbl = Label.new()
	rec_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rec_info_lbl.add_theme_font_size_override("font_size", 11)
	rec_info_lbl.add_theme_color_override("font_color", Color(0.78, 0.88, 0.96))
	rec_dep_v.add_child(rec_info_lbl)

	var rec_cols := HBoxContainer.new()
	rec_cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rec_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rec_cols.add_theme_constant_override("separation", 8)
	rec_root.add_child(rec_cols)

	var rb_p := PanelContainer.new()
	rb_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rb_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rb_p.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.38, 0.90, 1.0, 0.82), 0.0, 3, 10.0, 8.0))
	rec_cols.add_child(rb_p)
	var rb_v := VBoxContainer.new()
	rb_v.add_theme_constant_override("separation", 6)
	rb_p.add_child(rb_v)
	var rb_hdr_s := CicWidgetsType.make_header_strip(Color(0.48, 0.94, 1.0), 8.0, 5.0)
	rb_v.add_child(rb_hdr_s)
	var rb_hdr := HBoxContainer.new()
	rb_hdr.add_theme_constant_override("separation", 6)
	rb_hdr_s.add_child(rb_hdr)
	var rb_l := Label.new()
	rb_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rb_l.text = "ACTIVE RECON BEACONS (PERSISTENT SURVEILLANCE)"
	rb_l.add_theme_font_size_override("font_size", 13)
	rb_l.add_theme_color_override("font_color", Color(0.55, 0.96, 1.0))
	CicThemeType.apply_bold(rb_l)
	rb_hdr.add_child(rb_l)
	rec_beacon_pager = CicPagedListType.new(4, 1, 5)
	rec_beacon_pager.attach_pager_to(rb_hdr)
	rb_v.add_child(rec_beacon_pager)
	rec_beacon_box = rec_beacon_pager.content_box as VBoxContainer

	var rs_p := PanelContainer.new()
	rs_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rs_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rs_p.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.84, 0.62, 1.0, 0.82), 0.0, 3, 10.0, 8.0))
	rec_cols.add_child(rs_p)
	var rs_v := VBoxContainer.new()
	rs_v.add_theme_constant_override("separation", 6)
	rs_p.add_child(rs_v)
	var rs_hdr_s := CicWidgetsType.make_header_strip(Color(0.86, 0.68, 1.0), 8.0, 5.0)
	rs_v.add_child(rs_hdr_s)
	var rs_hdr := HBoxContainer.new()
	rs_hdr.add_theme_constant_override("separation", 6)
	rs_hdr_s.add_child(rs_hdr)
	var rs_l := Label.new()
	rs_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rs_l.text = "INTEL NETWORK SIGHTINGS (LAST-KNOWN ENEMY CONTACTS)"
	rs_l.add_theme_font_size_override("font_size", 13)
	rs_l.add_theme_color_override("font_color", Color(0.88, 0.72, 1.0))
	CicThemeType.apply_bold(rs_l)
	rs_hdr.add_child(rs_l)
	rec_sight_pager = CicPagedListType.new(5, 1, 5)
	rec_sight_pager.attach_pager_to(rs_hdr)
	rs_v.add_child(rec_sight_pager)
	rec_sight_box = rec_sight_pager.content_box as VBoxContainer

	_sync_mode()


func _sync_mode() -> void:
	if dos_root == null or ops_root == null or pir_root == null or upg_root == null or rec_root == null:
		return
	dos_root.visible = (active_mode == "dossiers")
	ops_root.visible = (active_mode == "ops")
	rec_root.visible = (active_mode == "recon")
	upg_root.visible = (active_mode == "upgrades")
	pir_root.visible = (active_mode == "pirate")
	mode_dos_btn.modulate = Color(0.85, 0.65, 1.0) if active_mode == "dossiers" else Color(0.78, 0.84, 0.90)
	mode_ops_btn.modulate = Color(0.45, 1.0, 0.78) if active_mode == "ops" else Color(0.78, 0.84, 0.90)
	mode_rec_btn.modulate = Color(0.45, 0.94, 1.0) if active_mode == "recon" else Color(0.78, 0.84, 0.90)
	mode_upg_btn.modulate = Color(0.55, 0.90, 1.0) if active_mode == "upgrades" else Color(0.78, 0.84, 0.90)
	mode_pir_btn.modulate = Color(1.0, 0.76, 0.36) if active_mode == "pirate" else Color(0.78, 0.84, 0.90)


func _refresh_target_systems() -> void:
	if tgt_sys_opt == null or state == null:
		return
	var prev_sys := str(_tgt_sys_ids[tgt_sys_opt.selected]) if (tgt_sys_opt.selected >= 0 and tgt_sys_opt.selected < _tgt_sys_ids.size()) else ""
	tgt_sys_opt.clear()
	_tgt_sys_ids.clear()
	if tgt_emp_opt.selected < 0 or tgt_emp_opt.selected >= _tgt_emp_ids.size():
		return
	var tf := str(_tgt_emp_ids[tgt_emp_opt.selected])
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		if str(s.get("owner", "")) == tf:
			var y_tag := " [YARD]" if bool(s.get("shipyard", false)) else ""
			tgt_sys_opt.add_item("%s%s" % [str(s["name"]), y_tag])
			_tgt_sys_ids.append(str(sid))
	if prev_sys != "" and _tgt_sys_ids.has(prev_sys):
		tgt_sys_opt.select(_tgt_sys_ids.find(prev_sys))
	elif not _tgt_sys_ids.is_empty():
		tgt_sys_opt.select(0)


func _update_stage_preview() -> void:
	if state == null or op_preview_lbl == null:
		return
	if fund_opt != null:
		for fi in range(OniType.FUNDING_ORDER.size()):
			var fk_s: String = str(OniType.FUNDING_ORDER[fi])
			if fi < fund_opt.item_count:
				fund_opt.set_item_text(fi, OniType.funding_tier_label(state.player_faction, fk_s))
	var ok_idx := clampi(op_kind_opt.selected, 0, OniType.OP_ORDER.size() - 1)
	var fk_idx := clampi(fund_opt.selected, 0, OniType.FUNDING_ORDER.size() - 1)
	var ok := str(OniType.OP_ORDER[ok_idx])
	var fk := str(OniType.FUNDING_ORDER[fk_idx])
	var odef: Dictionary = OniType.OP_DEFS[ok]
	var base_odds := OniType.compute_op_odds(state, {"op_kind": ok, "funding_tier": fk, "quest_completed": false})
	var q_odds := OniType.compute_op_odds(state, {"op_kind": ok, "funding_tier": fk, "quest_completed": true})
	var is_self_op: bool = (ok == "syndicate_sweep" or ok == "mesa_counter_sweep" or ok == "tech_counter_leak" or ok == "fleet_vetting")
	var dim_col := Color(0.55, 0.58, 0.64, 0.72)
	tgt_emp_opt.disabled = is_self_op
	tgt_emp_opt.modulate = dim_col if is_self_op else Color.WHITE
	tgt_emp_opt.tooltip_text = "Domestic/frontier counter-intel operation — no rival empire target needed." if is_self_op else "Select rival empire to target."
	if tgt_emp_lbl != null:
		tgt_emp_lbl.modulate = dim_col if is_self_op else Color.WHITE
	var sys_dis := is_self_op or not bool(odef["needs_system"])
	tgt_sys_opt.disabled = sys_dis
	tgt_sys_opt.modulate = dim_col if sys_dis else Color.WHITE
	tgt_sys_opt.tooltip_text = "Targets concealed networks automatically — no target system needed." if is_self_op else ("Not required for empire-wide operations." if sys_dis else "Select target enemy star system.")
	if tgt_sys_lbl != null:
		tgt_sys_lbl.modulate = dim_col if sys_dis else Color.WHITE
	op_preview_lbl.text = "%s\nBase Odds: %d%% Success / %d%% Blown-Cover Risk  ->  With Naval Prep Quest: %d%% Success / %d%% Risk!" % [
		str(odef["desc"]), int(base_odds["success_pct"]), int(base_odds["risk_pct"]), int(q_odds["success_pct"]), int(q_odds["risk_pct"])]


func _on_stage_pressed() -> void:
	if state == null or _tgt_emp_ids.is_empty():
		return
	var ok := str(OniType.OP_ORDER[clampi(op_kind_opt.selected, 0, OniType.OP_ORDER.size() - 1)])
	var fk := str(OniType.FUNDING_ORDER[clampi(fund_opt.selected, 0, OniType.FUNDING_ORDER.size() - 1)])
	var tf := str(_tgt_emp_ids[clampi(tgt_emp_opt.selected, 0, _tgt_emp_ids.size() - 1)])
	var tsid := str(_tgt_sys_ids[tgt_sys_opt.selected]) if (tgt_sys_opt.selected >= 0 and tgt_sys_opt.selected < _tgt_sys_ids.size()) else ""
	var res := OniType.stage_operation(state, state.player_faction, ok, tf, tsid, fk)
	changed.emit(str(res.get("msg", "")))


func reset_for_state(st: StrategicStateType) -> void:
	state = st
	active_mode = "dossiers"
	_sync_mode()
	if dos_pager != null:
		dos_pager.reset_page()
	if staged_pager != null:
		staged_pager.reset_page()
	if history_pager != null:
		history_pager.reset_page()
	if ransom_pager != null:
		ransom_pager.reset_page()
	if bm_pager != null:
		bm_pager.reset_page()
	if upg_pager != null:
		upg_pager.reset_page()
	if rec_beacon_pager != null:
		rec_beacon_pager.reset_page()
	if rec_sight_pager != null:
		rec_sight_pager.reset_page()


func _on_deploy_beacon_pressed() -> void:
	if state == null or rec_sys_opt == null or _rec_sys_ids.is_empty():
		return
	var idx: int = clampi(rec_sys_opt.selected, 0, _rec_sys_ids.size() - 1)
	var sid: String = str(_rec_sys_ids[idx])
	var res: Dictionary = OniType.deploy_recon_beacon(state, state.player_faction, sid)
	changed.emit(str(res.get("msg", "")))


func _refresh_recon(pf: String) -> void:
	if rec_beacon_box == null or rec_sight_box == null:
		return
	var o: Dictionary = OniType.ensure_oni(state)
	var beacons: Dictionary = o["recon_beacons"]
	var max_b: int = OniType.max_recon_beacons(state)
	var emp: Dictionary = state.empires.get(pf, {})
	var treas: float = float(emp.get("treasury", 0.0))

	var prev_sid: String = str(_rec_sys_ids[rec_sys_opt.selected]) if (rec_sys_opt.selected >= 0 and rec_sys_opt.selected < _rec_sys_ids.size()) else ""
	rec_sys_opt.clear()
	_rec_sys_ids.clear()
	for sid_raw in state.systems.keys():
		var sid: String = str(sid_raw)
		var s: Dictionary = state.systems[sid]
		var own: String = str(s.get("owner", ""))
		if own == pf or beacons.has(sid):
			continue
		var own_s: String = "Neutral" if (own == "" or own == "neutral") else str((StrategicStateType.FACTION_DEFS.get(own, {}) as Dictionary).get("short", own.to_upper()))
		var r_pct: int = OniType.beacon_monthly_compromise_pct(state, sid)
		rec_sys_opt.add_item("%s [%s · %d%%/mo risk]" % [str(s["name"]), own_s, r_pct])
		_rec_sys_ids.append(sid)
	if prev_sid != "" and _rec_sys_ids.has(prev_sid):
		rec_sys_opt.select(_rec_sys_ids.find(prev_sid))
	elif not _rec_sys_ids.is_empty():
		rec_sys_opt.select(0)
	rec_deploy_btn.disabled = _rec_sys_ids.is_empty() or beacons.size() >= max_b or treas < float(OniType.RECON_BEACON_COST_CR)
	rec_info_lbl.text = "Active Beacons: %d / %d (%d Cr/mo upkeep each) · Reveals system fleets & grants +20 Pre-Battle Dossier Intel & -2%% Dossier Error per beacon. Upgrade SIGINT for more slots & lower sweep risk." % [
		beacons.size(), max_b, OniType.RECON_BEACON_UPKEEP_CR]

	CicWidgetsType.clear_children(rec_beacon_box)
	if beacons.is_empty():
		var nb := Label.new()
		nb.text = "No active ONI stealth recon beacons. Deploy one into a neutral chokepoint or rival border system above to establish persistent passive surveillance."
		nb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nb.add_theme_font_size_override("font_size", 11)
		nb.add_theme_color_override("font_color", Color(0.68, 0.78, 0.88))
		rec_beacon_box.add_child(nb)
	else:
		for bsid_raw in beacons.keys():
			var bsid: String = str(bsid_raw)
			var s_d: Dictionary = state.systems.get(bsid, {})
			var b_d: Dictionary = beacons[bsid] as Dictionary
			var own2: String = str(s_d.get("owner", ""))
			var own2_lbl: String = "Neutral" if (own2 == "" or own2 == "neutral") else str((StrategicStateType.FACTION_DEFS.get(own2, {}) as Dictionary).get("short", own2.to_upper()))
			var risk2: int = OniType.beacon_monthly_compromise_pct(state, bsid)
			var age_b: int = maxi(0, roundi(float(state.day_float) - float(b_d.get("deployed_day", float(state.day_float)))))
			var pc := PanelContainer.new()
			pc.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.38, 0.90, 1.0, 0.80), 0.0, 3, 10.0, 7.0))
			rec_beacon_box.add_child(pc)
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 8)
			pc.add_child(hb)
			var il := Label.new()
			il.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			il.text = "%s (%s) · Active %dd · Sweep Risk %d%%/mo" % [str(s_d.get("name", bsid)), own2_lbl, age_b, risk2]
			il.add_theme_font_size_override("font_size", 12)
			il.add_theme_color_override("font_color", Color(0.86, 0.96, 1.0))
			CicThemeType.apply_bold(il)
			hb.add_child(il)
			var cap_sid: String = bsid
			var rec_b := Button.new()
			rec_b.text = "Recall (+%d Cr)" % int(OniType.RECON_BEACON_COST_CR / 2)
			rec_b.pressed.connect(func() -> void:
				var res := OniType.recall_recon_beacon(state, pf, cap_sid)
				changed.emit(str(res.get("msg", "")))
			)
			hb.add_child(rec_b)
	if rec_beacon_pager != null:
		rec_beacon_pager.sync_pages()

	CicWidgetsType.clear_children(rec_sight_box)
	var sightings: Dictionary = o["fleet_sightings"]
	if sightings.is_empty():
		var ns := Label.new()
		ns.text = "No hostile fleet sightings logged yet. Patrol borders, deploy Recon Beacons, or run Traffic Intercepts to build the contact ledger."
		ns.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ns.add_theme_font_size_override("font_size", 11)
		ns.add_theme_color_override("font_color", Color(0.68, 0.78, 0.88))
		rec_sight_box.add_child(ns)
	else:
		var s_rows: Array = []
		for sfid_raw in sightings.keys():
			s_rows.append(sightings[sfid_raw] as Dictionary)
		s_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return float(a.get("last_seen_day", 0.0)) > float(b.get("last_seen_day", 0.0))
		)
		for sr_item in s_rows:
			var sr: Dictionary = sr_item as Dictionary
			var sfid: String = str(sr.get("fleet_id", ""))
			var sfac: String = str(sr.get("faction", ""))
			var s_col: Color = StrategicStateType.faction_color(sfac)
			var s_sys: String = str((state.systems.get(str(sr.get("sys_id", "")), {}) as Dictionary).get("name", str(sr.get("sys_id", "?"))))
			var age_s: int = maxi(0, roundi(float(state.day_float) - float(sr.get("last_seen_day", float(state.day_float)))))
			var is_live: bool = (age_s == 0)
			var spc := PanelContainer.new()
			spc.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(s_col.r, s_col.g, s_col.b, 0.78), 0.0, 3, 10.0, 6.0))
			rec_sight_box.add_child(spc)
			var shb := HBoxContainer.new()
			shb.add_theme_constant_override("separation", 8)
			spc.add_child(shb)
			var sl := Label.new()
			sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sl.text = "%s · %d ships (~%d pwr) near %s" % [str(sr.get("name", sfid)), int(sr.get("ship_count", 0)), int(sr.get("est_power", 0)), s_sys]
			sl.add_theme_font_size_override("font_size", 11)
			sl.add_theme_color_override("font_color", s_col.lightened(0.28))
			CicThemeType.apply_bold(sl)
			shb.add_child(sl)
			var tag_l := Label.new()
			tag_l.text = "LIVE" if is_live else "%dd ago" % age_s
			tag_l.add_theme_font_size_override("font_size", 11)
			tag_l.add_theme_color_override("font_color", Color(0.45, 1.0, 0.72) if is_live else Color(1.0, 0.82, 0.42))
			CicThemeType.apply_bold(tag_l)
			shb.add_child(tag_l)
	if rec_sight_pager != null:
		rec_sight_pager.sync_pages()


func refresh(st: StrategicStateType) -> void:
	state = st
	if state == null or dos_list_box == null:
		return
	_sync_mode()
	var pf := state.player_faction
	var slv := OniType.sensors_level(state, pf)
	var err_p := OniType.intel_error_band_pct(state, pf)
	var slots := OniType.max_concurrent_ops(state)
	var o_now: Dictionary = OniType.ensure_oni(state)
	var active_ops: Array = o_now.get("staged_ops", []) as Array
	var active_cnt: int = active_ops.size()
	var b_cnt: int = (o_now.get("recon_beacons", {}) as Dictionary).size()
	var b_max: int = OniType.max_recon_beacons(state)
	var emp_d: Dictionary = state.empires.get(pf, {})
	var treas_i := roundi(float(emp_d.get("treasury", 0.0)))
	if telemetry_pills_box != null:
		CicWidgetsType.clear_children(telemetry_pills_box)
		telemetry_pills_box.add_child(CicWidgetsType.make_stat_pill("radar_dish", "Sensors Lv %d" % slv, Color(0.50, 0.90, 1.0), "Effective ONI Intelligence & Recon tier (Naval Sensors BuRes + SIGINT bonuses)."))
		telemetry_pills_box.add_child(CicWidgetsType.make_stat_pill("oni", "Intel ±%d%%" % err_p, Color(0.82, 0.64, 1.0), "Current monthly dossier estimate error band (lower = sharper intel)."))
		telemetry_pills_box.add_child(CicWidgetsType.make_stat_pill("radar_dish", "Beacons %d/%d" % [b_cnt, b_max], Color(0.45, 0.96, 1.0), "Active stealth ONI recon beacons / Recon Network capacity."))
		telemetry_pills_box.add_child(CicWidgetsType.make_stat_pill("spy_mask", "Ops %d/%d" % [active_cnt, slots], Color(0.55, 1.0, 0.78), "Active covert operations / concurrent ONI slot capacity."))
		var ms_sum: Dictionary = OniType.mesa_status_summary(state)
		var m_det_n: int = (ms_sum.get("detected_cells", []) as Array).size()
		if m_det_n > 0:
			telemetry_pills_box.add_child(CicWidgetsType.make_stat_pill("oni", "Mesa %d Cell%s" % [m_det_n, "s" if m_det_n > 1 else ""], Color(1.0, 0.42, 0.68), "Active Mesan Alignment covert cell(s) detected in your territory — purge in Intel Dossiers or Covert Ops!", true))
		elif bool(ms_sum.get("alignment_exposed", false)):
			telemetry_pills_box.add_child(CicWidgetsType.make_stat_pill("oni", "Mesa Exposed", Color(0.48, 0.96, 0.78), "Mesan Alignment covert network exposed (100%%) — infiltration frequency permanently halved."))
		var mole_alerts: Array = OfficerMoraleType.active_mole_alerts(state)
		if not mole_alerts.is_empty():
			var al_names := PackedStringArray()
			for ma_v in mole_alerts:
				var ma: Dictionary = ma_v as Dictionary
				var f_lbl := str(ma.get("fleet_name", "Fleet"))
				if bool(ma.get("is_admiral_leak", false)):
					f_lbl += " (FLAG LEAK)"
				al_names.append(f_lbl)
			var al_tip := "ONI COMMS SECURITY WARNING: Suspected intel leaks detected in: %s.\nStage 'ONI Fleet Security Vetting (Mole Sweep)' in Covert Ops to unmask undercover spies or traitors, then arrest them in BuPers!" % ", ".join(al_names)
			telemetry_pills_box.add_child(CicWidgetsType.make_stat_pill("spy_mask", "Leak Alert (%d)" % mole_alerts.size(), Color(1.0, 0.36, 0.36), al_tip, true))
		telemetry_pills_box.add_child(CicWidgetsType.make_stat_pill("credits", "%d Cr" % treas_i, Color(1.0, 0.86, 0.42), "Available Imperial Treasury for ONI budgets & Directorate upgrades."))

	var r_cnt: int = PirateOpsType.pending_ransom_count(state, pf)
	mode_pir_btn.text = "Pirate Ops & Black Market (%d)" % r_cnt if r_cnt > 0 else "Pirate Ops & Black Market"
	mode_rec_btn.text = "Recon Network (%d/%d)" % [b_cnt, b_max] if b_cnt > 0 else "Recon Network"
	if active_mode == "dossiers":
		_refresh_dossiers()
		GameSettingsType.apply_scale_to_tree(dos_root)
	elif active_mode == "recon":
		_refresh_recon(pf)
		GameSettingsType.apply_scale_to_tree(rec_root)
	elif active_mode == "upgrades":
		_refresh_upgrades(pf)
		GameSettingsType.apply_scale_to_tree(upg_root)
	elif active_mode == "pirate":
		_refresh_pirate_ops(pf)
		GameSettingsType.apply_scale_to_tree(pir_root)
	else:
		_refresh_ops(pf)
		GameSettingsType.apply_scale_to_tree(ops_root)


func _directorate_tooltip(cid: String, lv: int) -> String:
	var cdef: Dictionary = OniType.CAP_DEFS[cid]
	var costs: Array = cdef["costs"]
	var lines := PackedStringArray([
		"%s (Current: Lv %d / %d)" % [str(cdef["label"]), lv, OniType.MAX_CAP_LEVEL],
		str(cdef["desc"]),
		"",
	])
	if cid == "sigint":
		lines.append("Current Effect: -%d%% Dossier Error · +%d%% Intercept & Sensor Fouling Duration" % [lv * 4, lv * 20])
		lines.append("Lv 1 (%d Cr): -4%% Error · +20%% Duration" % int(costs[0]))
		lines.append("Lv 2 (%d Cr): -8%% Error · +40%% Duration" % int(costs[1]))
		lines.append("Lv 3 (%d Cr): -12%% Error (floor +/-3%%) · +60%% Duration" % int(costs[2]))
	elif cid == "deep_cover":
		var cur_slots := OniType.MAX_STAGED_OPS + (2 if lv >= 3 else (1 if lv >= 1 else 0))
		lines.append("Current Effect: +%d%% Op Success · %d Concurrent Op Slots" % [lv * 5, cur_slots])
		lines.append("Lv 1 (%d Cr): +5%% Success · 3 Op Slots · Unlocks False-Flag Lure & Turn Rival Officer" % int(costs[0]))
		lines.append("Lv 2 (%d Cr): +10%% Success · 3 Op Slots · Turn Rival Officer can recruit enemy Admirals" % int(costs[1]))
		lines.append("Lv 3 (%d Cr): +15%% Success · 4 Op Slots" % int(costs[2]))
	elif cid == "counter_intel":
		lines.append("Current Effect: -%d%% Cover-Blown Risk · -%d%% Retaliation Damage & Blowback" % [lv * 6, lv * 25])
		lines.append("Lv 1 (%d Cr): -6%% Risk · -25%% Retaliation & Diplomatic Hit" % int(costs[0]))
		lines.append("Lv 2 (%d Cr): -12%% Risk · -50%% Retaliation & Diplomatic Hit" % int(costs[1]))
		lines.append("Lv 3 (%d Cr): -18%% Risk · -75%% Retaliation & Diplomatic Hit" % int(costs[2]))
	elif cid == "black_ops":
		lines.append("Current Effect: +%d%% Sabotage/Black-Ops Success · -%d%% Infiltration Time" % [lv * 6, lv * 12])
		lines.append("Lv 1 (%d Cr): +6%% Success · -12%% Time · Unlocks Slipway Sabotage & Parliamentary Pressure" % int(costs[0]))
		lines.append("Lv 2 (%d Cr): +12%% Success · -24%% Time" % int(costs[1]))
		lines.append("Lv 3 (%d Cr): +18%% Success · -36%% Time" % int(costs[2]))
	return "\n".join(lines)


func _directorate_card_meta(cid: String, lv: int, is_max: bool, cost: int) -> Dictionary:
	var icon_kind := "radar_dish"
	var accent := Color(0.45, 0.90, 1.0)
	var active_pills: Array = []
	var next_summary := ""
	var unlock_pills: Array = []
	if cid == "sigint":
		icon_kind = "radar_dish"
		accent = Color(0.42, 0.90, 1.0)
		if lv > 0:
			active_pills.append(["oni", "-%d%% Error" % [lv * 4]])
			active_pills.append(["clock_days", "+%d%% Intercept Dur" % [lv * 20]])
		if not is_max:
			var nlv := lv + 1
			next_summary = "-%d%% Dossier Error Band · +%d%% Intercept & Sensor Fouling Duration" % [nlv * 4, nlv * 20]
	elif cid == "deep_cover":
		icon_kind = "spy_mask"
		accent = Color(0.78, 0.62, 1.0)
		var cur_slots := OniType.MAX_STAGED_OPS + (2 if lv >= 3 else (1 if lv >= 1 else 0))
		if lv > 0:
			active_pills.append(["oni", "+%d%% Op Odds" % [lv * 5]])
			active_pills.append(["spy_mask", "%d Op Slots" % cur_slots])
		unlock_pills.append(["diplomacy", "False-Flag Lure", lv >= 1])
		unlock_pills.append(["spy_mask", "Turn Officer", lv >= 1])
		if not is_max:
			var nlv2 := lv + 1
			var nslots := OniType.MAX_STAGED_OPS + (2 if nlv2 >= 3 else (1 if nlv2 >= 1 else 0))
			next_summary = "+%d%% Op Success · %d Op Slots%s" % [nlv2 * 5, nslots, " · Unlocks False-Flag & Turn Officer" if nlv2 == 1 else (" · Turn Enemy Admirals" if nlv2 == 2 else "")]
	elif cid == "counter_intel":
		icon_kind = "shield_check"
		accent = Color(0.45, 0.96, 0.72)
		if lv > 0:
			active_pills.append(["shield_check", "-%d%% Blown Risk" % [lv * 6]])
			active_pills.append(["approval", "-%d%% Retaliation" % [lv * 25]])
		if not is_max:
			var nlv3 := lv + 1
			next_summary = "-%d%% Cover-Blown Risk · -%d%% Retaliation & Blowback" % [nlv3 * 6, nlv3 * 25]
	else:
		icon_kind = "lightning_ops"
		accent = Color(1.0, 0.78, 0.36)
		if lv > 0:
			active_pills.append(["lightning_ops", "+%d%% Sabotage" % [lv * 6]])
			active_pills.append(["clock_days", "-%d%% Op Time" % [lv * 12]])
		unlock_pills.append(["buships", "Slipway Sabotage", lv >= 1])
		unlock_pills.append(["approval", "Parl. Pressure", lv >= 1])
		if not is_max:
			var nlv4 := lv + 1
			next_summary = "+%d%% Sabotage · -%d%% Time%s" % [nlv4 * 6, nlv4 * 12, " · Unlocks 2 Black Ops" if nlv4 == 1 else ""]
	return {
		"icon": icon_kind,
		"accent": accent,
		"active_pills": active_pills,
		"next_summary": next_summary,
		"unlock_pills": unlock_pills,
		"next_cost": cost,
	}


func _directorate_tier_rows(cid: String, cdef: Dictionary) -> Array:
	var costs: Array = cdef["costs"]
	if cid == "sigint":
		return [
			{"lv": 1, "cost": int(costs[0]), "text": "-4% Dossier Error · +20% Intercept & Sensor Fouling Duration"},
			{"lv": 2, "cost": int(costs[1]), "text": "-8% Dossier Error · +40% Intercept & Sensor Fouling Duration"},
			{"lv": 3, "cost": int(costs[2]), "text": "-12% Error (floor ±3%) · +60% Intercept Duration"},
		]
	if cid == "deep_cover":
		return [
			{"lv": 1, "cost": int(costs[0]), "text": "+5% Op Success · 3 Op Slots · Unlocks False-Flag Lure & Turn Rival Officer"},
			{"lv": 2, "cost": int(costs[1]), "text": "+10% Op Success · 3 Op Slots · Turn Rival Officer can recruit Admirals"},
			{"lv": 3, "cost": int(costs[2]), "text": "+15% Op Success · 4 Concurrent Op Slots"},
		]
	if cid == "counter_intel":
		return [
			{"lv": 1, "cost": int(costs[0]), "text": "-6% Cover-Blown Risk · -25% Retaliation & Blowback"},
			{"lv": 2, "cost": int(costs[1]), "text": "-12% Cover-Blown Risk · -50% Retaliation & Blowback"},
			{"lv": 3, "cost": int(costs[2]), "text": "-18% Cover-Blown Risk · -75% Retaliation & Blowback"},
		]
	return [
		{"lv": 1, "cost": int(costs[0]), "text": "+6% Sabotage · -12% Time · Unlocks Slipway Sabotage & Parl. Pressure"},
		{"lv": 2, "cost": int(costs[1]), "text": "+12% Sabotage/Black-Ops · -24% Infiltration Time"},
		{"lv": 3, "cost": int(costs[2]), "text": "+18% Sabotage/Black-Ops · -36% Infiltration Time"},
	]


func _sub_box_style(border: Color, bg_col: Color = Color(0.022, 0.038, 0.072, 0.90)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	return sb


func _refresh_upgrades(pf: String) -> void:
	if upg_box == null:
		return
	CicWidgetsType.clear_children(upg_box)
	var emp: Dictionary = state.empires.get(pf, {})
	var treas := float(emp.get("treasury", 0.0))
	for ck in OniType.CAP_ORDER:
		var cid := str(ck)
		var cdef: Dictionary = OniType.CAP_DEFS[cid]
		var lv := OniType.capability_level(state, cid)
		var is_max := lv >= OniType.MAX_CAP_LEVEL
		var cost := 0 if is_max else int((cdef["costs"] as Array)[lv])
		var can_afford := (not is_max) and treas >= float(cost)
		var tip := _directorate_tooltip(cid, lv)
		var meta: Dictionary = _directorate_card_meta(cid, lv, is_max, cost)
		var accent: Color = meta["accent"] as Color

		var pc := PanelContainer.new()
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		pc.tooltip_text = tip
		var card_sb: StyleBoxFlat = CicWidgetsType.make_card_style(Color(accent.r, accent.g, accent.b, 0.88 if lv > 0 or can_afford else 0.55), 0.22 if can_afford else 0.0, 3, 14.0, 12.0)
		pc.add_theme_stylebox_override("panel", card_sb)
		upg_box.add_child(pc)

		# Strict 3-zone vertical anatomy (Header / 3-Tier Progression Ladder / fixed Footer)
		var card_v := VBoxContainer.new()
		card_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card_v.add_theme_constant_override("separation", 10)
		pc.add_child(card_v)

		# Zone 1: Tinted Header Strip (38x38 Emblem + 17px Bold Title + Chunky LevelPips)
		var hdr_strip := CicWidgetsType.make_header_strip(accent, 10.0, 7.0)
		card_v.add_child(hdr_strip)
		var hdr := HBoxContainer.new()
		hdr.add_theme_constant_override("separation", 10)
		hdr_strip.add_child(hdr)
		hdr.add_child(CicWidgetsType.make_emblem_badge(str(meta["icon"]), accent, 38.0))
		var title := Label.new()
		title.text = str(cdef["label"])
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.add_theme_font_size_override("font_size", 17)
		title.add_theme_color_override("font_color", Color(0.96, 0.99, 1.0) if lv > 0 else accent)
		CicThemeType.apply_bold(title)
		hdr.add_child(title)
		var pips := CicWidgetsType.LevelPips.new(lv, OniType.MAX_CAP_LEVEL, accent)
		pips.tooltip_text = tip
		hdr.add_child(pips)

		# Zone 2: Body (Active Pills + 3-Tier Institutional Progression Ladder + 1-line summary)
		var body_v := VBoxContainer.new()
		body_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body_v.add_theme_constant_override("separation", 7)
		card_v.add_child(body_v)

		var act_row := HBoxContainer.new()
		act_row.add_theme_constant_override("separation", 6)
		body_v.add_child(act_row)
		var act_lbl := Label.new()
		act_lbl.text = "ACTIVE:"
		act_lbl.add_theme_font_size_override("font_size", 11)
		act_lbl.add_theme_color_override("font_color", Color(0.68, 0.78, 0.90))
		CicThemeType.apply_bold(act_lbl)
		act_row.add_child(act_lbl)
		var act_arr: Array = meta["active_pills"] as Array
		if act_arr.is_empty():
			act_row.add_child(CicWidgetsType.make_stat_pill("", "Dormant · Lv 0", Color(0.55, 0.64, 0.76), tip, false))
		else:
			for ap in act_arr:
				var pair: Array = ap
				act_row.add_child(CicWidgetsType.make_stat_pill(str(pair[0]), str(pair[1]), accent, tip, true))

		var ladder_v := VBoxContainer.new()
		ladder_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ladder_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ladder_v.add_theme_constant_override("separation", 6)
		body_v.add_child(ladder_v)

		var tier_rows: Array = _directorate_tier_rows(cid, cdef)
		for t_item in tier_rows:
			var tr_d: Dictionary = t_item
			var t_lv := int(tr_d["lv"])
			var t_cost := int(tr_d["cost"])
			var t_owned := (lv >= t_lv)
			var t_next := (not is_max and t_lv == lv + 1)
			var t_border := Color(0.45, 1.0, 0.72, 0.82) if t_owned else (Color(accent.r, accent.g, accent.b, 0.90 if can_afford else 0.68) if t_next else Color(0.24, 0.34, 0.48, 0.52))
			var t_bg := Color(0.04, 0.12, 0.09, 0.86) if t_owned else (Color(accent.r * 0.22, accent.g * 0.22, accent.b * 0.24, 0.92) if t_next else Color(0.022, 0.036, 0.068, 0.84))
			var t_sb := _sub_box_style(t_border, t_bg)
			if t_next or t_owned:
				t_sb.border_width_left = 3
			var t_box := PanelContainer.new()
			t_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
			t_box.add_theme_stylebox_override("panel", t_sb)
			t_box.tooltip_text = tip
			ladder_v.add_child(t_box)

			var thb := HBoxContainer.new()
			thb.add_theme_constant_override("separation", 10)
			t_box.add_child(thb)
			var tag_l := Label.new()
			tag_l.custom_minimum_size = Vector2(96.0, 0.0)
			tag_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			tag_l.add_theme_font_size_override("font_size", 12)
			CicThemeType.apply_bold(tag_l)
			if t_owned:
				tag_l.text = "LV %d · ACTIVE" % t_lv
				tag_l.add_theme_color_override("font_color", Color(0.48, 1.0, 0.74))
			elif t_next:
				tag_l.text = "NEXT · LV %d" % t_lv
				tag_l.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0) if can_afford else accent)
			else:
				tag_l.text = "LV %d · LOCKED" % t_lv
				tag_l.add_theme_color_override("font_color", Color(0.54, 0.62, 0.74))
			thb.add_child(tag_l)

			var txt_l := Label.new()
			txt_l.text = str(tr_d["text"])
			txt_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			txt_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			txt_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			txt_l.add_theme_font_size_override("font_size", 12)
			txt_l.add_theme_color_override("font_color", Color(0.90, 0.96, 1.0) if (t_owned or t_next) else Color(0.62, 0.70, 0.80))
			thb.add_child(txt_l)

			var cost_l := Label.new()
			cost_l.custom_minimum_size = Vector2(64.0, 0.0)
			cost_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			cost_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			cost_l.add_theme_font_size_override("font_size", 12)
			CicThemeType.apply_bold(cost_l)
			if t_owned:
				cost_l.text = "✓"
				cost_l.add_theme_color_override("font_color", Color(0.48, 1.0, 0.74))
			else:
				cost_l.text = "%d Cr" % t_cost
				cost_l.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45) if (t_next and can_afford) else Color(0.56, 0.64, 0.74))
			thb.add_child(cost_l)

		# Zone 3: Fixed-Height Footer Bar (Unlocks + Crisp 215x36 Upgrade Button)
		var foot := HBoxContainer.new()
		foot.size_flags_vertical = Control.SIZE_SHRINK_END
		foot.add_theme_constant_override("separation", 8)
		card_v.add_child(foot)
		var unl_row := HBoxContainer.new()
		unl_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		unl_row.add_theme_constant_override("separation", 6)
		foot.add_child(unl_row)
		var unl_arr: Array = meta["unlock_pills"] as Array
		for up in unl_arr:
			var up_d: Array = up
			var u_on := bool(up_d[2])
			var u_col := Color(0.45, 1.0, 0.72) if u_on else Color(1.0, 0.82, 0.42)
			var u_txt := ("Unlocked: %s" % str(up_d[1])) if u_on else ("Lv 1: %s" % str(up_d[1]))
			unl_row.add_child(CicWidgetsType.make_stat_pill(str(up_d[0]), u_txt, u_col, tip, u_on))

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(215.0, 36.0)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.add_theme_font_size_override("font_size", 13)
		CicThemeType.apply_bold(btn)
		btn.tooltip_text = tip
		if is_max:
			btn.text = "MAXED (Lv %d)" % OniType.MAX_CAP_LEVEL
			btn.disabled = true
		else:
			btn.text = "Upgrade → Lv %d (%d Cr)" % [lv + 1, cost]
			btn.disabled = not can_afford
			if can_afford:
				btn.modulate = Color(0.55, 1.0, 0.85)
			btn.mouse_entered.connect(func() -> void: pips.set_preview_next(true))
			btn.mouse_exited.connect(func() -> void: pips.set_preview_next(false))
			btn.pressed.connect(func() -> void:
				var res := OniType.upgrade_capability(state, pf, cid)
				changed.emit(str(res.get("msg", "")))
			)
		foot.add_child(btn)
	if upg_pager != null:
		upg_pager.sync_pages()


func _refresh_dossiers() -> void:
	var o := OniType.ensure_oni(state)
	var dos: Dictionary = o["dossiers"]
	if dos.is_empty():
		dos = OniType.generate_monthly_dossiers(state)
	OniType.mark_dossiers_read(state)
	CicWidgetsType.clear_children(dos_list_box)
	for fid in dos.keys():
		var fid_s := str(fid)
		var d: Dictionary = dos[fid]
		var fcol := StrategicStateType.faction_color(fid_s)
		var hf_stat := str(d.get("home_front_status", "Cohesive"))
		var hf_txt := str(d.get("home_front_cracks", "No major domestic fissures detected."))
		var hf_cracked := int(d.get("cracked_count", 0))
		var age_d := maxi(0, roundi(float(state.day_float) - float(d.get("updated_day", float(state.day_float)))))
		var fresh_tag := "Fresh" if age_d <= 21 else ("Aging" if age_d <= 60 else "Stale")
		var fresh_col := Color(0.45, 1.0, 0.72) if age_d <= 21 else (Color(1.0, 0.82, 0.38) if age_d <= 60 else Color(1.0, 0.50, 0.44))

		var pc := PanelContainer.new()
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		pc.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(fcol.r, fcol.g, fcol.b, 0.84), 0.22 if hf_cracked > 0 else 0.0, 3, 12.0, 9.0))
		dos_list_box.add_child(pc)

		var outer_hb := HBoxContainer.new()
		outer_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		outer_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		outer_hb.add_theme_constant_override("separation", 12)
		pc.add_child(outer_hb)

		var emp_pf := PortraitFrameType.new()
		emp_pf.configure("%s/flag_01" % fid_s, fid_s, str(d["short"]), fcol, Vector2(104.0, 130.0), hf_cracked > 0, false, false, fid_s)
		emp_pf.set_fill_height_aspect(true, 96.0, 148.0)
		emp_pf.set_ribbon(str(d["short"]), fcol)
		emp_pf.set_dossier({
			"title": str(d["name"]),
			"subtitle": "ONI Strategic Assessment · %s" % str(d["intent"]),
			"meta": "Updated %s (%dd ago)" % [str(d["updated_date"]), age_d],
			"portrait_caption": str(d["short"]),
			"stats": [
				{"text": "%d Systems (%d Shipyards)" % [int(d["systems"]), int(d["shipyards"])], "color": Color(0.76, 0.90, 1.0)},
				{"text": "~%d Fleets (~%d Ships) · ~%d Est. Power (+/-%d%%)" % [int(d["est_fleets"]), int(d["est_ships"]), int(d["est_power"]), int(d["error_pct"])], "color": Color(0.58, 0.92, 1.0)},
				{"text": "Treasury: %s · R&D Focus: %s" % [str(d["treasury_health"]), str(d["suspected_rd"])], "color": Color(1.0, 0.88, 0.45)},
				{"text": "Home-Front: %s — %s" % [hf_stat, hf_txt], "color": Color(1.0, 0.45, 0.38) if hf_cracked > 0 else Color(0.68, 0.92, 0.78)},
			],
		})
		outer_hb.add_child(emp_pf)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 6)
		outer_hb.add_child(vb)

		var hdr_strip := CicWidgetsType.make_header_strip(fcol, 8.0, 5.0)
		vb.add_child(hdr_strip)
		var hdr_hb := HBoxContainer.new()
		hdr_hb.add_theme_constant_override("separation", 6)
		hdr_strip.add_child(hdr_hb)
		var h1 := Label.new()
		h1.text = "%s (%s)" % [str(d["name"]), str(d["short"])]
		h1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h1.clip_text = true
		h1.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		h1.tooltip_text = h1.text
		h1.add_theme_font_size_override("font_size", 15)
		h1.add_theme_color_override("font_color", fcol)
		CicThemeType.apply_bold(h1)
		hdr_hb.add_child(h1)
		hdr_hb.add_child(CicWidgetsType.make_stat_pill("", str(d["intent"]), fcol, "Assessment Updated: %s" % str(d["updated_date"]), true))
		hdr_hb.add_child(CicWidgetsType.make_stat_pill("clock_days", "%s · %dd" % [fresh_tag, age_d], fresh_col, "Dossier updated %s (%d days ago)." % [str(d["updated_date"]), age_d], age_d <= 60))

		var tel_hb := HBoxContainer.new()
		tel_hb.add_theme_constant_override("separation", 6)
		vb.add_child(tel_hb)
		tel_hb.add_child(CicWidgetsType.make_stat_pill("dock_ring", "%d Sys (%d Yds)" % [int(d["systems"]), int(d["shipyards"])], Color(0.55, 0.88, 1.0), "Estimated controlled star systems and orbital shipyards."))
		tel_hb.add_child(CicWidgetsType.make_stat_pill("lightning_ops", "~%d Flt (~%d Ships)" % [int(d["est_fleets"]), int(d["est_ships"])], Color(0.48, 0.96, 0.84), "Estimated deployed fleet formations and warships."))
		tel_hb.add_child(CicWidgetsType.make_stat_pill("radar_dish", "~%d Pwr (±%d%%)" % [int(d["est_power"]), int(d["error_pct"])], Color(1.0, 0.84, 0.42), "Estimated combined naval combat power within ONI uncertainty band."))
		tel_hb.add_child(CicWidgetsType.make_stat_pill("credits", "Treas: %s" % str(d["treasury_health"]), Color(0.95, 0.86, 0.48), "Assessed fiscal liquidity of %s." % str(d["name"])))
		tel_hb.add_child(CicWidgetsType.make_stat_pill("bures", "R&D: %s" % str(d["suspected_rd"]), Color(0.76, 0.62, 1.0), "Suspected BuRes naval research priority."))

		var h4 := Label.new()
		h4.text = "Home-Front: %s — %s" % [hf_stat, hf_txt]
		h4.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h4.size_flags_vertical = Control.SIZE_EXPAND_FILL
		h4.add_theme_font_size_override("font_size", 12)
		h4.add_theme_color_override("font_color", Color(1.0, 0.45, 0.38) if hf_cracked > 0 else (Color(0.98, 0.78, 0.36) if hf_stat == "Strained" else Color(0.66, 0.84, 0.72)))
		vb.add_child(h4)

	var disc_bases := 0
	var hidden_bases := 0
	var pir_fleets := 0
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		if bool(s.get("pirate_base_alive", false)):
			if bool(s.get("den_discovered", false)):
				disc_bases += 1
			else:
				hidden_bases += 1
	for flt_id in state.fleets.keys():
		if str((state.fleets[flt_id] as Dictionary).get("faction", "")) == "pirates":
			pir_fleets += 1
	_refresh_comms_strip()
	_refresh_mesa_strip()
	pirate_summary_lbl.text = "Frontier Corsair Threat: %d Active Raider Pack(s)  ·  %d Confirmed Pirate Base(s)  ·  %d Suspected Uncharted Hideout(s)" % [
		pir_fleets, disc_bases, hidden_bases]
	if dos_pager != null:
		dos_pager.sync_pages()


func _refresh_mesa_strip() -> void:
	if state == null or mesa_status_lbl == null or mesa_purge_btn == null:
		return
	var ms: Dictionary = OniType.mesa_status_summary(state)
	var det_cells: Array = ms.get("detected_cells", []) as Array
	var threat_i: int = roundi(float(ms.get("threat", 0.0)))
	var exp_i: int = roundi(float(ms.get("exposure", 0.0)))
	var purged_n: int = int(ms.get("cells_purged", 0))
	var exposed: bool = bool(ms.get("alignment_exposed", false))
	var cost_i: int = roundi(float(ms.get("purge_cost_cr", OniType.MESA_PURGE_COST_CR)))
	var emp_d: Dictionary = state.empires.get(state.player_faction, {}) as Dictionary
	var can_pay: bool = float(emp_d.get("treasury", 0.0)) >= float(cost_i)
	var tip_lines: PackedStringArray = PackedStringArray([
		"Mesan Alignment Shadow Network",
		"• Shadow Threat: %d%%  ·  Alignment Exposure: %d%% (%s)" % [threat_i, exp_i, "EXPOSED" if exposed else "Covert"],
		"• Neutralized Cells: %d  ·  Upgrading Counter-Intel detects & blocks infiltrations faster." % purged_n,
	])
	if det_cells.is_empty():
		mesa_status_lbl.text = "Threat %d%% · Exposure %d%%%s · No Active Cells Detected (Purged: %d)" % [threat_i, exp_i, " [EXPOSED]" if exposed else "", purged_n]
		mesa_status_lbl.add_theme_color_override("font_color", Color(0.52, 0.96, 0.80) if exposed else Color(0.84, 0.90, 0.98))
		mesa_purge_btn.text = "Aligned Clear"
		mesa_purge_btn.disabled = true
		mesa_purge_btn.modulate = Color(0.72, 0.78, 0.86)
		tip_lines.append("• Stage 'Mesan Alignment Counter-Sweep' in Covert Ops to raise Exposure toward 100%.")
	else:
		var c0: Dictionary = det_cells[0] as Dictionary
		mesa_status_lbl.text = "ALERT: %d Cell(s) — %s (%s) · Exposure %d%%" % [det_cells.size(), str(c0.get("label", "Mesan Cell")), str(c0.get("target_name", "Sector")), exp_i]
		mesa_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.48, 0.64))
		mesa_purge_btn.text = "Purge Cell (%d Cr)" % cost_i
		mesa_purge_btn.disabled = not can_pay
		mesa_purge_btn.modulate = Color(1.0, 0.52, 0.74) if can_pay else Color(0.72, 0.76, 0.82)
		for c_raw in det_cells:
			var cd: Dictionary = c_raw as Dictionary
			var cdef: Dictionary = OniType.MESA_CELL_DEFS.get(str(cd.get("kind", "")), {}) as Dictionary
			tip_lines.append("• ACTIVE: %s in %s — %s" % [str(cd.get("label", "Cell")), str(cd.get("target_name", "Sector")), str(cdef.get("effect", "Sabotage"))])
	var full_tip: String = "\n".join(tip_lines)
	mesa_status_lbl.tooltip_text = full_tip
	mesa_purge_btn.tooltip_text = full_tip


func _refresh_comms_strip() -> void:
	if state == null or comms_radio_btn == null or comms_courier_btn == null or comms_status_lbl == null:
		return
	var mode: String = OniType.get_comms_mode(state)
	var gp_on: bool = OniType.has_gravitic_pulse(state)
	var risk_pct: int = roundi(OniType.radio_intercept_chance(state) * 100.0)
	var o: Dictionary = OniType.ensure_oni(state)
	var pending_n: int = (o.get("pending_couriers", []) as Array).size()
	comms_radio_btn.modulate = Color(1.0, 0.85, 0.45) if mode == "radio" else Color(0.68, 0.76, 0.86)
	comms_courier_btn.modulate = Color(0.55, 1.0, 0.82) if mode == "messenger" else Color(0.68, 0.76, 0.86)
	var gp_tag: String = "  [GRAVITIC PULSE]" if gp_on else ""
	if mode == "messenger":
		var eta_rng: String = "0.5–2.0d" if gp_on else "1.0–4.0d"
		var pend_txt: String = "  ·  %d courier(s) in flight" % pending_n if pending_n > 0 else ""
		comms_status_lbl.text = "Zero radio intercept  ·  Courier ETA %s%s%s" % [eta_rng, pend_txt, gp_tag]
		comms_status_lbl.add_theme_color_override("font_color", Color(0.48, 0.96, 0.80))
	else:
		comms_status_lbl.text = "Instant orders  ·  Wartime SIGINT risk ~%d%%%s" % [risk_pct, gp_tag]
		comms_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.44) if risk_pct >= 15 else Color(0.68, 0.90, 1.0))


func _refresh_ops(pf: String) -> void:
	var prev_e := str(_tgt_emp_ids[tgt_emp_opt.selected]) if (tgt_emp_opt.selected >= 0 and tgt_emp_opt.selected < _tgt_emp_ids.size()) else ""
	tgt_emp_opt.clear()
	_tgt_emp_ids.clear()
	for other in state.PLAYABLE_FACTIONS:
		var fid := str(other)
		if fid != pf and state.empires.has(fid):
			tgt_emp_opt.add_item(str((state.empires[fid] as Dictionary)["name"]))
			_tgt_emp_ids.append(fid)
	if prev_e != "" and _tgt_emp_ids.has(prev_e):
		tgt_emp_opt.select(_tgt_emp_ids.find(prev_e))
	elif not _tgt_emp_ids.is_empty():
		tgt_emp_opt.select(0)
	_refresh_target_systems()
	_update_stage_preview()

	var o := OniType.ensure_oni(state)
	var staged: Array = o["staged_ops"]
	stage_btn.disabled = staged.size() >= OniType.max_concurrent_ops(state)
	CicWidgetsType.clear_children(staged_ops_box)
	if staged.is_empty():
		var nl := Label.new()
		nl.text = "No staged ONI operations. Stage one above to launch covert sabotage or espionage — complete its optional Naval Prep Quest before the deadline for a huge odds boost!"
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nl.add_theme_font_size_override("font_size", 11)
		nl.add_theme_color_override("font_color", Color(0.68, 0.80, 0.90))
		staged_ops_box.add_child(nl)
	else:
		for item in staged:
			var op: Dictionary = item
			var odds := OniType.compute_op_odds(state, op)
			var is_exec := str(op.get("status", "staged")) == "executing"
			var q_done := bool(op.get("quest_completed", false))
			var q_exp := bool(op.get("quest_expired", false))
			var bcol := Color(0.68, 0.56, 1.0, 0.95) if is_exec else (Color(0.42, 1.0, 0.72, 0.90) if q_done else (Color(0.65, 0.45, 0.50, 0.75) if q_exp else Color(1.0, 0.82, 0.36, 0.88)))
			var pc := PanelContainer.new()
			pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pc.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(bcol, 0.24 if (is_exec or q_done) else 0.0, 3, 12.0, 8.0))
			staged_ops_box.add_child(pc)
			var vb := VBoxContainer.new()
			vb.add_theme_constant_override("separation", 5)
			pc.add_child(vb)
			var tgt_lbl := str((state.systems.get(str(op["target_sys_id"]), {}) as Dictionary).get("name", str(op["target_faction"]).capitalize()))
			var op_hdr_strip := CicWidgetsType.make_header_strip(bcol, 8.0, 4.0)
			vb.add_child(op_hdr_strip)
			var op_hdr_hb := HBoxContainer.new()
			op_hdr_hb.add_theme_constant_override("separation", 6)
			op_hdr_strip.add_child(op_hdr_hb)
			var h1 := Label.new()
			h1.text = "%s (%s)" % [str(op["label"]), tgt_lbl]
			h1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h1.clip_text = true
			h1.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			h1.tooltip_text = h1.text
			h1.add_theme_font_size_override("font_size", 13)
			h1.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
			CicThemeType.apply_bold(h1)
			op_hdr_hb.add_child(h1)
			var succ_pct := int(odds["success_pct"])
			var risk_pct := int(odds["risk_pct"])
			op_hdr_hb.add_child(CicWidgetsType.make_stat_pill("lightning_ops", "%d%% Success" % succ_pct, Color(0.45, 1.0, 0.72) if succ_pct >= 65 else Color(0.48, 0.88, 1.0), "Estimated chance of mission success."))
			op_hdr_hb.add_child(CicWidgetsType.make_stat_pill("spy_mask", "%d%% Risk" % risk_pct, Color(1.0, 0.42, 0.36) if risk_pct >= 25 else Color(1.0, 0.82, 0.38), "Estimated blown-cover and diplomatic retaliation risk."))
			var q_lbl := Label.new()
			q_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			q_lbl.add_theme_font_size_override("font_size", 11)
			if is_exec:
				var e_rem := ceili(maxf(0.1, float(op.get("exec_days_left", 1.0))))
				var e_tot := roundi(float(op.get("exec_days_total", 25.0)))
				q_lbl.text = "OPERATION UNDERWAY — ONI operatives infiltrating target (%d of %d days remaining)..." % [e_rem, e_tot]
				q_lbl.add_theme_color_override("font_color", Color(0.76, 0.68, 1.0))
				vb.add_child(q_lbl)
				var infil_pb := ProgressBar.new()
				infil_pb.min_value = 0.0
				infil_pb.max_value = 100.0
				infil_pb.value = 100.0 * clampf((float(e_tot) - float(op.get("exec_days_left", 1.0))) / maxf(1.0, float(e_tot)), 0.0, 1.0)
				infil_pb.show_percentage = false
				infil_pb.custom_minimum_size = Vector2(0.0, 7.0)
				infil_pb.modulate = Color(0.68, 0.56, 1.0)
				vb.add_child(infil_pb)
			else:
				if q_done:
					q_lbl.text = "PREP QUEST COMPLETE! Massive ONI stealth & success bonus locked in — ready to launch!"
					q_lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.72))
				elif q_exp:
					q_lbl.text = "PREP QUEST EXPIRED — operation can still launch at base funded odds."
					q_lbl.add_theme_color_override("font_color", Color(1.0, 0.58, 0.52))
				else:
					var rem_d := ceili(maxf(0.0, float(op["quest_deadline_day"]) - float(state.day_float)))
					var prog_txt := " (%.1f/%.0fd on station)" % [float(op["quest_progress"]), float(op["quest_target"])] if str(op["quest_kind"]) == "recon_loiter" else ""
					q_lbl.text = "%s%s  [Deadline: %dd left]" % [str(op["quest_desc"]), prog_txt, rem_d]
					q_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
				vb.add_child(q_lbl)
			var bhb := HBoxContainer.new()
			bhb.add_theme_constant_override("separation", 8)
			vb.add_child(bhb)
			var cap_oid := str(op["id"])
			var ex_b := Button.new()
			var exec_d := roundi(float(op.get("exec_days_total", 25.0)))
			ex_b.text = "Infiltrating (%dd left)..." % ceili(maxf(0.1, float(op.get("exec_days_left", 1.0)))) if is_exec else "Launch Operation (~%dd · %d%%)" % [exec_d, succ_pct]
			ex_b.disabled = is_exec
			ex_b.modulate = Color(0.48, 1.0, 0.72) if q_done else Color(1.0, 0.86, 0.48)
			CicThemeType.apply_bold(ex_b)
			ex_b.pressed.connect(func() -> void:
				var res := OniType.execute_operation(state, cap_oid)
				changed.emit(str(res.get("msg", "")))
			)
			bhb.add_child(ex_b)
			var ab_b := Button.new()
			ab_b.text = "Abort (50% Refund)"
			CicThemeType.apply_bold(ab_b)
			ab_b.pressed.connect(func() -> void:
				var res := OniType.abort_operation(state, cap_oid)
				changed.emit(str(res.get("msg", "")))
			)
			bhb.add_child(ab_b)
	if staged_pager != null:
		staged_pager.sync_pages()

	CicWidgetsType.clear_children(history_box)
	var hist: Array = o["history"]
	if hist.is_empty():
		var hl := Label.new()
		hl.text = "No completed ONI operations yet."
		hl.add_theme_font_size_override("font_size", 11)
		hl.add_theme_color_override("font_color", Color(0.66, 0.74, 0.84))
		history_box.add_child(hl)
	else:
		for h_item in hist:
			var hd: Dictionary = h_item
			var l := Label.new()
			l.text = "[%s] %s" % [str(hd["date"]), str(hd["text"])]
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.add_theme_font_size_override("font_size", 11)
			l.add_theme_color_override("font_color", Color(1.0, 0.52, 0.48) if bool(hd["blown"]) else (Color(0.55, 1.0, 0.76) if bool(hd["success"]) else Color(0.84, 0.84, 0.90)))
			history_box.add_child(l)
	if history_pager != null:
		history_pager.sync_pages()


func _refresh_pirate_ops(pf: String) -> void:
	var po: Dictionary = PirateOpsType.ensure_state(state)
	var tinfo: Dictionary = PirateOpsType.current_tier_info(state)
	var tier_i: int = int(tinfo.get("tier", 0))
	var score_f: float = float(tinfo.get("score", 0.0))
	var tw_info: Dictionary = PirateOpsType.galactic_trade_wealth_index(state)
	var alive_dens_p: int = 0
	for dsid_p in state.systems.keys():
		if bool((state.systems[dsid_p] as Dictionary).get("pirate_base_alive", false)):
			alive_dens_p += 1
	var pir_cnt_p: int = 0
	for pfid_p in state.fleets.keys():
		if str((state.fleets[pfid_p] as Dictionary).get("faction", "")) == "pirates":
			pir_cnt_p += 1
	var pir_cap_p: int = PirateOpsType.target_pirate_fleet_cap(state, alive_dens_p)
	pir_tier_lbl.text = "SYNDICATE ESCALATION: Tier %d — %s (%.0f / 100)  ·  Trade Lure: %.0f  ·  Active Raiders: %d/%d  ·  Crews: %s  ·  BM: %d Cr" % [
		tier_i, str(tinfo.get("name", "Corsairs")), score_f, float(tw_info["wealth_score"]), pir_cnt_p, pir_cap_p,
		str(tinfo.get("crew_grade", "regular")).capitalize(), int(po.get("total_bm_spent", 0))]
	if pir_hunt_lbl != null and pir_interrogate_btn != null:
		var cap_cnt_p: int = int(po.get("pirate_ships_captured", 0))
		var h_list: Array = PirateOpsType.active_den_hunts(state)
		var emp_hp: Dictionary = state.empires.get(pf, {})
		var treas_hp: float = float(emp_hp.get("treasury", 0.0))
		_pir_active_hunt_den = ""
		pir_interrogate_btn.visible = false
		var shown_hunt := false
		for h_raw in h_list:
			var hd: Dictionary = h_raw as Dictionary
			if not bool(hd.get("unmasked", false)) and int(hd.get("stage", 0)) >= 1:
				var cands_h: Array = hd.get("candidates", []) as Array
				var c_names_h: String = PirateOpsType._candidate_names(state, cands_h)
				pir_hunt_lbl.text = "ACTIVE DEN HUNT (%d captured): Triangulated suspects — %s. Dispatch a fleet with 'Investigate System' to sweep candidates." % [cap_cnt_p, c_names_h]
				pir_hunt_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44))
				if not bool(hd.get("interrogated", false)) and cands_h.size() > 1:
					_pir_active_hunt_den = str(hd.get("den_sys_id", ""))
					pir_interrogate_btn.visible = true
					pir_interrogate_btn.disabled = treas_hp < float(PirateOpsType.INTERROGATE_COST_CR)
				shown_hunt = true
				break
		if not shown_hunt:
			var unm_names := PackedStringArray()
			for sid_u in state.systems.keys():
				var s_u: Dictionary = state.systems[sid_u] as Dictionary
				if bool(s_u.get("pirate_base_alive", false)) and bool(s_u.get("den_discovered", false)):
					unm_names.append(str(s_u.get("name", sid_u)))
			if not unm_names.is_empty():
				var first_u: String = str(unm_names[0])
				pir_hunt_lbl.text = "PIRATE BASE UNMASKED: %s — send a fleet into %s orbit to assault the Schronienie station!" % [", ".join(unm_names), first_u]
				pir_hunt_lbl.add_theme_color_override("font_color", Color(1.0, 0.52, 0.90))
			elif PirateOpsType.has_undiscovered_den(state):
				pir_hunt_lbl.text = "DEN HUNT (%d captured): Board & capture a pirate ship in battle to decrypt nav-logs and triangulate hidden pirate bases." % cap_cnt_p
				pir_hunt_lbl.add_theme_color_override("font_color", Color(0.76, 0.90, 1.0))
			else:
				pir_hunt_lbl.text = "SECTOR CLEAR: All known pirate bases in this sector have been eradicated."
				pir_hunt_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.78))
	if pir_nem_pf != null:
		pir_nem_pf.configure("pirates/nemesis_01", "pirates", "Syndicate", Color(1.0, 0.56, 0.24, 0.92), Vector2(56.0, 70.0), tier_i >= 2, tier_i >= 3, false, "pirate_syndicate")
		pir_nem_pf.set_ribbon("TIER %d" % tier_i, Color(1.0, 0.80, 0.42))
	if pir_tier_pb != null:
		pir_tier_pb.value = clampf(score_f, 0.0, 100.0)
		pir_tier_pb.modulate = Color(1.0, 0.36, 0.32) if tier_i >= 3 else Color(1.0, 0.68, 0.28)

	CicWidgetsType.clear_children(ransom_box)
	var emp_p: Dictionary = state.empires.get(pf, {})
	var treas_p: float = float(emp_p.get("treasury", 0.0))
	var ransoms: Array = po.get("ransoms", []) as Array
	var shown_r: int = 0
	for r_item in ransoms:
		var rec: Dictionary = r_item
		if str(rec.get("faction", "")) != pf:
			continue
		shown_r += 1
		var off: Dictionary = rec.get("officer_data", {}) as Dictionary
		var den_id: String = str(rec.get("den_sys_id", ""))
		var den_n: String = str((state.systems.get(den_id, {}) as Dictionary).get("name", den_id))
		var rem_d: int = ceili(maxf(0.0, float(rec.get("deadline_day", 0.0)) - float(state.day_float)))
		var st: String = str(rec.get("status", "pending"))
		var odds: int = PirateOpsType.compute_rescue_odds(state, rec)
		var r_col := Color(0.55, 0.82, 1.0, 0.88) if st == "rescue_active" else Color(1.0, 0.45, 0.45, 0.88)
		var pc := PanelContainer.new()
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pc.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(r_col, 0.24, 3, 10.0, 8.0))
		ransom_box.add_child(pc)
		var r_hb := HBoxContainer.new()
		r_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		r_hb.add_theme_constant_override("separation", 10)
		pc.add_child(r_hb)
		var off_pf := PortraitFrameType.new()
		off_pf.configure(str(off.get("portrait_id", "")), pf, str(off.get("name", "Officer")), r_col, Vector2(60.0, 75.0), st != "rescue_active", false, false, str(rec.get("id", "ransom")))
		off_pf.set_fill_height_aspect(true, 56.0, 80.0)
		off_pf.set_ribbon("RESCUE" if st == "rescue_active" else "HELD", r_col)
		r_hb.add_child(off_pf)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 4)
		r_hb.add_child(vb)
		var h1 := Label.new()
		h1.text = "%s (%s) — Held near %s" % [str(off.get("name", "Officer")), str(off.get("role", rec.get("officer_kind", "officer"))), den_n]
		h1.add_theme_font_size_override("font_size", 13)
		h1.add_theme_color_override("font_color", Color(1.0, 0.82, 0.72))
		CicThemeType.apply_bold(h1)
		vb.add_child(h1)
		var h2 := Label.new()
		if st == "rescue_active":
			h2.text = "ONI/NAVY EXTRACTION IN PROGRESS: %d days remaining (Est. %d%% odds — park a fleet at %s to boost!)" % [
				ceili(maxf(0.1, float(rec.get("rescue_days_left", 1.0)))), odds, den_n]
			h2.add_theme_color_override("font_color", Color(0.62, 0.92, 1.0))
		else:
			h2.text = "Ransom Demand: %d Cr  ·  Deadline: %d days  ·  ONI Rescue Odds: %d%% (station fleet at %s for +18%%)" % [
				int(rec.get("ransom_cr", 250)), rem_d, odds, den_n]
			h2.add_theme_color_override("font_color", Color(0.88, 0.88, 0.94))
		h2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h2.add_theme_font_size_override("font_size", 11)
		vb.add_child(h2)
		if st == "pending":
			var bhb := HBoxContainer.new()
			bhb.add_theme_constant_override("separation", 6)
			vb.add_child(bhb)
			var cap_rid: String = str(rec.get("id", ""))
			var r_cost: int = int(rec.get("ransom_cr", 250))
			var pay_b := Button.new()
			pay_b.text = "Pay Ransom (%d Cr · Arms Pirates)" % r_cost
			pay_b.disabled = treas_p < float(r_cost)
			if pay_b.disabled:
				pay_b.tooltip_text = "Need %d Cr to pay pirate ransom." % r_cost
			CicThemeType.apply_bold(pay_b)
			pay_b.pressed.connect(func() -> void:
				var res := PirateOpsType.pay_ransom(state, pf, cap_rid)
				changed.emit(str(res.get("msg", "")))
			)
			bhb.add_child(pay_b)
			var res_b := Button.new()
			res_b.text = "Launch ONI Rescue (%d Cr · 14d · %d%%)" % [PirateOpsType.RESCUE_OP_COST_CR, odds]
			res_b.disabled = treas_p < float(PirateOpsType.RESCUE_OP_COST_CR)
			if res_b.disabled:
				res_b.tooltip_text = "Need %d Cr to launch ONI rescue operation." % PirateOpsType.RESCUE_OP_COST_CR
			CicThemeType.apply_bold(res_b)
			res_b.pressed.connect(func() -> void:
				var res := PirateOpsType.launch_rescue_op(state, pf, cap_rid)
				changed.emit(str(res.get("msg", "")))
			)
			bhb.add_child(res_b)
	if shown_r == 0:
		var nr := Label.new()
		nr.text = "No active pirate ransom communiqués. Escort PAX officer shuttles through border systems!"
		nr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nr.add_theme_font_size_override("font_size", 11)
		nr.add_theme_color_override("font_color", Color(0.68, 0.76, 0.86))
		ransom_box.add_child(nr)
	if ransom_pager != null:
		ransom_pager.sync_pages()

	CicWidgetsType.clear_children(bm_box)
	var lots: Array = po.get("black_market", []) as Array
	if lots.is_empty():
		var nb := Label.new()
		nb.text = "No seized cargo currently listed on the Black Market. Pirate raids on depots and convoys feed illicit lots here."
		nb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nb.add_theme_font_size_override("font_size", 11)
		nb.add_theme_color_override("font_color", Color(0.68, 0.76, 0.86))
		bm_box.add_child(nb)
	else:
		for l_item in lots:
			var lot: Dictionary = l_item
			var pc2 := PanelContainer.new()
			pc2.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.86, 0.66, 0.24, 0.80), 0.0, 3, 10.0, 7.0))
			bm_box.add_child(pc2)
			var hb2 := HBoxContainer.new()
			hb2.add_theme_constant_override("separation", 8)
			pc2.add_child(hb2)
			var kind_s: String = str(lot.get("kind", "spares"))
			var qty_i: int = int(lot.get("qty", 0))
			var mt_s: String = str(lot.get("missile_type", "standard"))
			var mspec2: Dictionary = MissileTypesType.SPECS.get(mt_s, {}) as Dictionary
			var item_txt: String = "%d %s Missiles" % [qty_i, str(mspec2.get("name", mt_s))] if kind_s == "missiles" else "%d Ship Spares" % qty_i
			var exp_d: int = ceili(maxf(0.0, float(lot.get("expires_day", 0.0)) - float(state.day_float)))
			hb2.add_child(CicWidgetsType.make_emblem_badge("missiles" if kind_s == "missiles" else "spares", Color(1.0, 0.82, 0.38), 28.0))
			var info_l := Label.new()
			info_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info_l.text = "%s  ·  %s (%dd left)" % [item_txt, str(lot.get("source_note", "Seized loot")), exp_d]
			info_l.add_theme_font_size_override("font_size", 12)
			info_l.add_theme_color_override("font_color", Color(0.95, 0.90, 0.76))
			CicThemeType.apply_bold(info_l)
			hb2.add_child(info_l)
			var cap_lid: String = str(lot.get("id", ""))
			var b_cost: int = int(lot.get("price_cr", 50))
			var buy_b := Button.new()
			buy_b.text = "Buy (%d Cr)" % b_cost
			buy_b.disabled = treas_p < float(b_cost)
			CicThemeType.apply_bold(buy_b)
			buy_b.tooltip_text = "Need %d Cr to purchase this Black Market lot." % b_cost if buy_b.disabled else "Purchase seized booty below emergency prices — warning: enriches and escalates Silesian pirates!"
			buy_b.pressed.connect(func() -> void:
				var res := PirateOpsType.buy_black_market_lot(state, pf, cap_lid)
				changed.emit(str(res.get("msg", "")))
			)
			hb2.add_child(buy_b)
	if bm_pager != null:
		bm_pager.sync_pages()
