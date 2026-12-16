# Build 113 (Slice 5): Office of Naval Intelligence (ONI) UI Panel — Monthly Dossiers,
# High-Stakes Funded Covert Operations & Timed Naval Prep Quests.
class_name OniPanel
extends VBoxContainer

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const OniType = preload("res://scripts/strategic/oni_system.gd")
const PirateOpsType = preload("res://scripts/strategic/pirate_ops.gd")
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

signal changed(msg: String)

var state: StrategicStateType
var active_mode := "dossiers" # "dossiers" | "ops" | "upgrades" | "pirate"

var mode_dos_btn: Button
var mode_ops_btn: Button
var mode_upg_btn: Button
var mode_pir_btn: Button
var sensor_lbl: Label
var upg_root: VBoxContainer
var upg_box: VBoxContainer
var pir_root: VBoxContainer
var pir_tier_lbl: Label
var ransom_box: VBoxContainer
var bm_box: VBoxContainer

# Mode 1: Monthly Intelligence Dossiers
var dos_root: VBoxContainer
var dos_list_box: VBoxContainer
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
var staged_ops_box: VBoxContainer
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

	sensor_lbl = Label.new()
	sensor_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sensor_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sensor_lbl.add_theme_font_size_override("font_size", 12)
	sensor_lbl.add_theme_color_override("font_color", Color(0.84, 0.68, 1.0))
	top.add_child(sensor_lbl)

	# --- MODE 1: MONTHLY INTEL DOSSIERS ---
	dos_root = VBoxContainer.new()
	dos_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dos_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dos_root.add_theme_constant_override("separation", 8)
	add_child(dos_root)

	var dsc := ScrollContainer.new()
	dsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dos_root.add_child(dsc)
	dos_list_box = VBoxContainer.new()
	dos_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dos_list_box.add_theme_constant_override("separation", 8)
	dsc.add_child(dos_list_box)

	var pir_p := PanelContainer.new()
	pir_p.add_theme_stylebox_override("panel", _card_style(Color(0.95, 0.42, 0.85, 0.78)))
	dos_root.add_child(pir_p)
	pirate_summary_lbl = Label.new()
	pirate_summary_lbl.add_theme_font_size_override("font_size", 12)
	pirate_summary_lbl.add_theme_color_override("font_color", Color(1.0, 0.68, 0.94))
	pir_p.add_child(pirate_summary_lbl)

	# --- MODE 2: COVERT OPS & TIMED NAVAL PREP QUESTS ---
	ops_root = VBoxContainer.new()
	ops_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ops_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ops_root.add_theme_constant_override("separation", 8)
	ops_root.visible = false
	add_child(ops_root)

	var stage_p := PanelContainer.new()
	stage_p.add_theme_stylebox_override("panel", _card_style(Color(0.82, 0.46, 1.0, 0.85)))
	ops_root.add_child(stage_p)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	stage_p.add_child(sv)
	var sh := Label.new()
	sh.text = "STAGE HIGH-STAKES ONI COVERT OPERATION (Optional Timed Naval Prep Quest Massively Boosts Success!)"
	sh.add_theme_color_override("font_color", Color(0.88, 0.68, 1.0))
	sv.add_child(sh)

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
	stage_btn.modulate = Color(0.75, 1.0, 0.72)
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
	st_p.add_theme_stylebox_override("panel", _card_style(Color(0.45, 0.85, 0.95, 0.80)))
	bot.add_child(st_p)
	var stv := VBoxContainer.new()
	stv.add_theme_constant_override("separation", 5)
	st_p.add_child(stv)
	var stl := Label.new()
	stl.text = "ACTIVE STAGED OPERATIONS & NAVAL PREP QUESTS"
	stl.add_theme_color_override("font_color", Color(0.58, 0.92, 1.0))
	stv.add_child(stl)
	var st_sc := ScrollContainer.new()
	st_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stv.add_child(st_sc)
	staged_ops_box = VBoxContainer.new()
	staged_ops_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	staged_ops_box.add_theme_constant_override("separation", 6)
	st_sc.add_child(staged_ops_box)

	var h_p := PanelContainer.new()
	h_p.custom_minimum_size = Vector2(340.0, 0.0)
	h_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h_p.add_theme_stylebox_override("panel", _card_style(Color(0.55, 0.45, 0.72, 0.72)))
	bot.add_child(h_p)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 4)
	h_p.add_child(hv)
	var hl := Label.new()
	hl.text = "RECENT ONI AFTER-ACTION REPORTS"
	hl.add_theme_color_override("font_color", Color(0.84, 0.72, 1.0))
	hv.add_child(hl)
	var h_sc := ScrollContainer.new()
	h_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hv.add_child(h_sc)
	history_box = VBoxContainer.new()
	history_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	history_box.add_theme_constant_override("separation", 4)
	h_sc.add_child(history_box)

	# --- MODE 3: PIRATE RANSOMS, RESCUE OPS & BLACK MARKET (Build 136) ---
	pir_root = VBoxContainer.new()
	pir_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pir_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pir_root.add_theme_constant_override("separation", 8)
	add_child(pir_root)

	var tier_p := PanelContainer.new()
	tier_p.add_theme_stylebox_override("panel", _card_style(Color(1.0, 0.56, 0.24, 0.85)))
	pir_root.add_child(tier_p)
	pir_tier_lbl = Label.new()
	pir_tier_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pir_tier_lbl.add_theme_font_size_override("font_size", 12)
	pir_tier_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.48))
	tier_p.add_child(pir_tier_lbl)

	var p_cols := HBoxContainer.new()
	p_cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_cols.add_theme_constant_override("separation", 8)
	pir_root.add_child(p_cols)

	var rn_p := PanelContainer.new()
	rn_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rn_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rn_p.add_theme_stylebox_override("panel", _card_style(Color(0.95, 0.42, 0.42, 0.78)))
	p_cols.add_child(rn_p)
	var rnv := VBoxContainer.new()
	rnv.add_theme_constant_override("separation", 6)
	rn_p.add_child(rnv)
	var rnl := Label.new()
	rnl.text = "ONI RANSOM COMMUNIQUES & RESCUE OPS"
	rnl.add_theme_font_size_override("font_size", 12)
	rnl.add_theme_color_override("font_color", Color(1.0, 0.62, 0.58))
	rnv.add_child(rnl)
	var rn_sc := ScrollContainer.new()
	rn_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rnv.add_child(rn_sc)
	ransom_box = VBoxContainer.new()
	ransom_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ransom_box.add_theme_constant_override("separation", 6)
	rn_sc.add_child(ransom_box)

	var bm_p := PanelContainer.new()
	bm_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bm_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bm_p.add_theme_stylebox_override("panel", _card_style(Color(0.88, 0.68, 0.25, 0.78)))
	p_cols.add_child(bm_p)
	var bmv := VBoxContainer.new()
	bmv.add_theme_constant_override("separation", 6)
	bm_p.add_child(bmv)
	var bml := Label.new()
	bml.text = "SILESIAN BLACK MARKET (SEIZED BOOTY — BUYING ARMS PIRATES)"
	bml.add_theme_font_size_override("font_size", 12)
	bml.add_theme_color_override("font_color", Color(1.0, 0.85, 0.44))
	bmv.add_child(bml)
	var bm_sc := ScrollContainer.new()
	bm_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bmv.add_child(bm_sc)
	bm_box = VBoxContainer.new()
	bm_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bm_box.add_theme_constant_override("separation", 6)
	bm_sc.add_child(bm_box)

	# --- MODE 4 (Build 143): ONI DIRECTORATES & INSTITUTIONAL UPGRADES ---
	upg_root = VBoxContainer.new()
	upg_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upg_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upg_root.add_theme_constant_override("separation", 8)
	add_child(upg_root)
	var upg_sc := ScrollContainer.new()
	upg_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upg_root.add_child(upg_sc)
	upg_box = VBoxContainer.new()
	upg_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upg_box.add_theme_constant_override("separation", 8)
	upg_sc.add_child(upg_box)

	_sync_mode()


func _sync_mode() -> void:
	if dos_root == null or ops_root == null or pir_root == null or upg_root == null:
		return
	dos_root.visible = (active_mode == "dossiers")
	ops_root.visible = (active_mode == "ops")
	upg_root.visible = (active_mode == "upgrades")
	pir_root.visible = (active_mode == "pirate")
	mode_dos_btn.modulate = Color(0.85, 0.65, 1.0) if active_mode == "dossiers" else Color(0.78, 0.84, 0.90)
	mode_ops_btn.modulate = Color(0.45, 1.0, 0.78) if active_mode == "ops" else Color(0.78, 0.84, 0.90)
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
	var ok_idx := clampi(op_kind_opt.selected, 0, OniType.OP_ORDER.size() - 1)
	var fk_idx := clampi(fund_opt.selected, 0, OniType.FUNDING_ORDER.size() - 1)
	var ok := str(OniType.OP_ORDER[ok_idx])
	var fk := str(OniType.FUNDING_ORDER[fk_idx])
	var odef: Dictionary = OniType.OP_DEFS[ok]
	var base_odds := OniType.compute_op_odds(state, {"op_kind": ok, "funding_tier": fk, "quest_completed": false})
	var q_odds := OniType.compute_op_odds(state, {"op_kind": ok, "funding_tier": fk, "quest_completed": true})
	var is_sweep := (ok == "syndicate_sweep")
	var dim_col := Color(0.55, 0.58, 0.64, 0.72)
	tgt_emp_opt.disabled = is_sweep
	tgt_emp_opt.modulate = dim_col if is_sweep else Color.WHITE
	tgt_emp_opt.tooltip_text = "Syndicate Sweep targets hidden frontier Pirate Bases rather than a major empire." if is_sweep else "Select rival empire to target."
	if tgt_emp_lbl != null:
		tgt_emp_lbl.modulate = dim_col if is_sweep else Color.WHITE
	var sys_dis := is_sweep or not bool(odef["needs_system"])
	tgt_sys_opt.disabled = sys_dis
	tgt_sys_opt.modulate = dim_col if sys_dis else Color.WHITE
	tgt_sys_opt.tooltip_text = "Syndicate Sweep searches frontier pirate dens automatically — no target system needed." if is_sweep else ("Not required for empire-wide R&D espionage." if sys_dis else "Select target enemy star system.")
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


func refresh(st: StrategicStateType) -> void:
	state = st
	if state == null or dos_list_box == null:
		return
	_sync_mode()
	var pf := state.player_faction
	var slv := OniType.sensors_level(state, pf)
	var err_p := OniType.intel_error_band_pct(state, pf)
	var slots := OniType.max_concurrent_ops(state)
	sensor_lbl.text = "Sensors Lv %d · Intel +/-%d%% · Op Slots: %d" % [slv, err_p, slots]

	var r_cnt: int = PirateOpsType.pending_ransom_count(state, pf)
	mode_pir_btn.text = "Pirate Ops & Black Market (%d)" % r_cnt if r_cnt > 0 else "Pirate Ops & Black Market"
	if active_mode == "dossiers":
		_refresh_dossiers()
		GameSettingsType.apply_scale_to_tree(dos_root)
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
		lines.append("Lv 1 (%d Cr): +5%% Success · 3 Op Slots · Unlocks False-Flag Diplomatic Lure" % int(costs[0]))
		lines.append("Lv 2 (%d Cr): +10%% Success · 3 Op Slots" % int(costs[1]))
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


func _refresh_upgrades(pf: String) -> void:
	if upg_box == null:
		return
	for ch in upg_box.get_children():
		ch.queue_free()
	var emp: Dictionary = state.empires.get(pf, {})
	var treas := float(emp.get("treasury", 0.0))
	for ck in OniType.CAP_ORDER:
		var cid := str(ck)
		var cdef: Dictionary = OniType.CAP_DEFS[cid]
		var lv := OniType.capability_level(state, cid)
		var is_max := lv >= OniType.MAX_CAP_LEVEL
		var tip := _directorate_tooltip(cid, lv)
		var pc := PanelContainer.new()
		pc.tooltip_text = tip
		pc.add_theme_stylebox_override("panel", _card_style(Color(0.45, 0.85, 1.0, 0.78) if lv > 0 else Color(0.50, 0.42, 0.72, 0.65)))
		upg_box.add_child(pc)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		pc.add_child(row)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 3)
		row.add_child(vb)
		var title := Label.new()
		title.text = "%s  —  Level %d / %d" % [str(cdef["label"]), lv, OniType.MAX_CAP_LEVEL]
		title.tooltip_text = tip
		title.mouse_filter = Control.MOUSE_FILTER_PASS
		title.add_theme_color_override("font_color", Color(0.65, 0.92, 1.0) if lv > 0 else Color(0.90, 0.86, 1.0))
		vb.add_child(title)
		var desc := Label.new()
		desc.text = str(cdef["desc"])
		desc.tooltip_text = tip
		desc.mouse_filter = Control.MOUSE_FILTER_PASS
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 12)
		desc.add_theme_color_override("font_color", Color(0.78, 0.86, 0.94))
		vb.add_child(desc)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(165, 34)
		btn.tooltip_text = tip
		if is_max:
			btn.text = "MAXED (Lv %d)" % OniType.MAX_CAP_LEVEL
			btn.disabled = true
		else:
			var cost := int((cdef["costs"] as Array)[lv])
			btn.text = "Upgrade Lv %d (%d Cr)" % [lv + 1, cost]
			btn.disabled = treas < float(cost)
			btn.pressed.connect(func() -> void:
				var res := OniType.upgrade_capability(state, pf, cid)
				changed.emit(str(res.get("msg", "")))
			)
		row.add_child(btn)


func _refresh_dossiers() -> void:
	var o := OniType.ensure_oni(state)
	var dos: Dictionary = o["dossiers"]
	if dos.is_empty():
		dos = OniType.generate_monthly_dossiers(state)
	OniType.mark_dossiers_read(state)
	for ch in dos_list_box.get_children():
		ch.queue_free()
	for fid in dos.keys():
		var d: Dictionary = dos[fid]
		var fcol := StrategicStateType.faction_color(str(fid))
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _card_style(Color(fcol.r, fcol.g, fcol.b, 0.78)))
		dos_list_box.add_child(pc)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		pc.add_child(vb)
		var h1 := Label.new()
		h1.text = "%s (%s)  —  %s  [Updated %s]" % [str(d["name"]), str(d["short"]), str(d["intent"]), str(d["updated_date"])]
		h1.add_theme_color_override("font_color", fcol)
		vb.add_child(h1)
		var h2 := Label.new()
		h2.text = "Systems: %d (%d Shipyards)  ·  Active Fleets: %d (~%d Warships)  ·  Est. Naval Power: ~%d (+/-%d%%)" % [
			int(d["systems"]), int(d["shipyards"]), int(d["est_fleets"]), int(d["est_ships"]), int(d["est_power"]), int(d["error_pct"])]
		h2.add_theme_font_size_override("font_size", 12)
		vb.add_child(h2)
		var h3 := Label.new()
		h3.text = "Treasury Health: %s  ·  Suspected BuRes Focus: %s" % [str(d["treasury_health"]), str(d["suspected_rd"])]
		h3.add_theme_font_size_override("font_size", 11)
		h3.add_theme_color_override("font_color", Color(0.82, 0.88, 0.96))
		vb.add_child(h3)
		var hf_stat := str(d.get("home_front_status", "Cohesive"))
		var hf_txt := str(d.get("home_front_cracks", "No major domestic fissures detected."))
		var hf_cracked := int(d.get("cracked_count", 0))
		var age_d := maxi(0, roundi(float(state.day_float) - float(d.get("updated_day", float(state.day_float)))))
		var fresh_tag := "Fresh" if age_d <= 21 else ("Aging" if age_d <= 60 else "Stale")
		var h4 := Label.new()
		h4.text = "Home-Front: %s — %s (%s · %dd ago)" % [hf_stat, hf_txt, fresh_tag, age_d]
		h4.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h4.add_theme_font_size_override("font_size", 11)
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
	pirate_summary_lbl.text = "Frontier Corsair Threat: %d Active Raider Pack(s)  ·  %d Confirmed Pirate Base(s)  ·  %d Suspected Uncharted Hideout(s)" % [
		pir_fleets, disc_bases, hidden_bases]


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
	stage_btn.disabled = staged.size() >= OniType.MAX_STAGED_OPS
	for ch in staged_ops_box.get_children():
		ch.queue_free()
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
			pc.add_theme_stylebox_override("panel", _card_style(bcol))
			staged_ops_box.add_child(pc)
			var vb := VBoxContainer.new()
			vb.add_theme_constant_override("separation", 4)
			pc.add_child(vb)
			var tgt_lbl := str((state.systems.get(str(op["target_sys_id"]), {}) as Dictionary).get("name", str(op["target_faction"]).capitalize()))
			var h1 := Label.new()
			h1.text = "%s (%s)  —  Odds: %d%% Success / %d%% Blown-Cover Risk" % [
				str(op["label"]), tgt_lbl, int(odds["success_pct"]), int(odds["risk_pct"])]
			h1.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
			vb.add_child(h1)
			var q_lbl := Label.new()
			q_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			q_lbl.add_theme_font_size_override("font_size", 11)
			if is_exec:
				var e_rem := ceili(maxf(0.1, float(op.get("exec_days_left", 1.0))))
				var e_tot := roundi(float(op.get("exec_days_total", 25.0)))
				q_lbl.text = "OPERATION UNDERWAY — ONI operatives infiltrating target (%d of %d days remaining)..." % [e_rem, e_tot]
				q_lbl.add_theme_color_override("font_color", Color(0.76, 0.68, 1.0))
			elif q_done:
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
			ex_b.text = "Infiltrating (%dd left)..." % ceili(maxf(0.1, float(op.get("exec_days_left", 1.0)))) if is_exec else "Launch Operation (~%dd · %d%%)" % [exec_d, int(odds["success_pct"])]
			ex_b.disabled = is_exec
			ex_b.modulate = Color(0.48, 1.0, 0.72) if q_done else Color(1.0, 0.86, 0.48)
			ex_b.pressed.connect(func() -> void:
				var res := OniType.execute_operation(state, cap_oid)
				changed.emit(str(res.get("msg", "")))
			)
			bhb.add_child(ex_b)
			var ab_b := Button.new()
			ab_b.text = "Abort (50% Refund)"
			ab_b.pressed.connect(func() -> void:
				var res := OniType.abort_operation(state, cap_oid)
				changed.emit(str(res.get("msg", "")))
			)
			bhb.add_child(ab_b)

	for ch in history_box.get_children():
		ch.queue_free()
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


func _refresh_pirate_ops(pf: String) -> void:
	var po: Dictionary = PirateOpsType.ensure_state(state)
	var tinfo: Dictionary = PirateOpsType.current_tier_info(state)
	var tier_i: int = int(tinfo.get("tier", 0))
	var score_f: float = float(tinfo.get("score", 0.0))
	pir_tier_lbl.text = "SYNDICATE ESCALATION: Tier %d — %s (%.0f / 100)  ·  Crews: %s  ·  Black Market Spent: %d Cr  ·  Rescues: %d OK / %d Failed" % [
		tier_i, str(tinfo.get("name", "Corsairs")), score_f, str(tinfo.get("crew_grade", "regular")).capitalize(),
		int(po.get("total_bm_spent", 0)), int(po.get("rescues_succeeded", 0)), int(po.get("rescues_failed", 0))]

	for ch in ransom_box.get_children():
		ch.queue_free()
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
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _card_style(Color(0.55, 0.82, 1.0, 0.85) if st == "rescue_active" else Color(1.0, 0.45, 0.45, 0.85)))
		ransom_box.add_child(pc)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		pc.add_child(vb)
		var h1 := Label.new()
		h1.text = "%s (%s) — Held near %s" % [str(off.get("name", "Officer")), str(off.get("role", rec.get("officer_kind", "officer"))), den_n]
		h1.add_theme_font_size_override("font_size", 12)
		h1.add_theme_color_override("font_color", Color(1.0, 0.82, 0.72))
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
			var pay_b := Button.new()
			pay_b.text = "Pay Ransom (%d Cr · Arms Pirates)" % int(rec.get("ransom_cr", 250))
			pay_b.pressed.connect(func() -> void:
				var res := PirateOpsType.pay_ransom(state, pf, cap_rid)
				changed.emit(str(res.get("msg", "")))
			)
			bhb.add_child(pay_b)
			var res_b := Button.new()
			res_b.text = "Launch ONI Rescue (%d Cr · 14d · %d%%)" % [PirateOpsType.RESCUE_OP_COST_CR, odds]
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

	for ch in bm_box.get_children():
		ch.queue_free()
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
			pc2.add_theme_stylebox_override("panel", _card_style(Color(0.86, 0.66, 0.24, 0.72)))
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
			var info_l := Label.new()
			info_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info_l.text = "%s  ·  %s (%dd left)" % [item_txt, str(lot.get("source_note", "Seized loot")), exp_d]
			info_l.add_theme_font_size_override("font_size", 11)
			info_l.add_theme_color_override("font_color", Color(0.95, 0.90, 0.76))
			hb2.add_child(info_l)
			var cap_lid: String = str(lot.get("id", ""))
			var buy_b := Button.new()
			buy_b.text = "Buy (%d Cr)" % int(lot.get("price_cr", 50))
			buy_b.tooltip_text = "Purchase seized booty below emergency prices — warning: enriches and escalates Silesian pirates!"
			buy_b.pressed.connect(func() -> void:
				var res := PirateOpsType.buy_black_market_lot(state, pf, cap_lid)
				changed.emit(str(res.get("msg", "")))
			)
			hb2.add_child(buy_b)
