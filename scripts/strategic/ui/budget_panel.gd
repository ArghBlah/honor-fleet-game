# Build 109 / 168: Annual Government Budget & Upkeep Ledger UI Panel.
class_name BudgetPanel
extends VBoxContainer

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const BudgetLedgerType = preload("res://scripts/strategic/budget_ledger.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const BuResType = preload("res://scripts/strategic/bures_system.gd")
const EmpireIdentityType = preload("res://scripts/strategic/empire_identity.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")

signal changed(msg: String)

var state: StrategicStateType
var updating_ui := false
var _dragging_rd := false

var debt_card: PanelContainer
var debt_hdr_strip: PanelContainer
var debt_stage_lbl: Label
var summary_pills_hb: HBoxContainer
var debt_info_box: RichTextLabel
var pay_debt_btn: Button
var exp_bar: CicWidgetsType.CabinetBar
var exp_legend_lbl: Label
var stmt_box: RichTextLabel
var rd_slider: HSlider
var rd_val_lbl: Label
var acad_row: HBoxContainer
var fleet_box: RichTextLabel
var history_box: RichTextLabel


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)


func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
	# Top: Fiscal Health, Summary Pills & Imperial War Debt Card
	debt_card = PanelContainer.new()
	debt_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	debt_card.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.32, 0.78, 0.52, 0.85), 0.0, 3, 12.0, 9.0))
	add_child(debt_card)

	var debt_outer := VBoxContainer.new()
	debt_outer.add_theme_constant_override("separation", 6)
	debt_card.add_child(debt_outer)

	debt_hdr_strip = CicWidgetsType.make_header_strip(Color(0.45, 1.0, 0.65), 8.0, 5.0)
	debt_outer.add_child(debt_hdr_strip)
	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 8)
	debt_hdr_strip.add_child(hdr_hb)

	debt_stage_lbl = Label.new()
	debt_stage_lbl.text = "FISCAL HEALTH: SOLVENT"
	debt_stage_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	debt_stage_lbl.clip_text = true
	debt_stage_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	debt_stage_lbl.add_theme_font_size_override("font_size", 15)
	debt_stage_lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.65))
	CicThemeType.apply_bold(debt_stage_lbl)
	hdr_hb.add_child(debt_stage_lbl)

	summary_pills_hb = HBoxContainer.new()
	summary_pills_hb.add_theme_constant_override("separation", 5)
	hdr_hb.add_child(summary_pills_hb)

	var d_hb := HBoxContainer.new()
	d_hb.add_theme_constant_override("separation", 12)
	debt_outer.add_child(d_hb)
	debt_info_box = RichTextLabel.new()
	debt_info_box.bbcode_enabled = true
	debt_info_box.fit_content = true
	debt_info_box.scroll_active = false
	debt_info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	debt_info_box.add_theme_font_size_override("normal_font_size", 12)
	d_hb.add_child(debt_info_box)
	pay_debt_btn = Button.new()
	pay_debt_btn.text = "Pay Down Debt"
	pay_debt_btn.custom_minimum_size = Vector2(180.0, 36.0)
	pay_debt_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pay_debt_btn.add_theme_font_size_override("font_size", 12)
	CicThemeType.apply_bold(pay_debt_btn)
	pay_debt_btn.pressed.connect(func() -> void:
		if state == null:
			return
		var res := BudgetLedgerType.pay_debt(state, state.player_faction, -1.0)
		_refresh_statement_and_rd()
		changed.emit(str(res.get("msg", "")))
	)
	d_hb.add_child(pay_debt_btn)

	var cols := HBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	add_child(cols)

	# Left: Projected Annual Budget Statement, Expenditure Breakdown Bar & Policy Controls
	var lp := PanelContainer.new()
	lp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lp.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.85, 0.72, 0.34, 0.82), 0.0, 3, 12.0, 9.0))
	cols.add_child(lp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 7)
	lp.add_child(lv)
	var lp_hdr_strip := CicWidgetsType.make_header_strip(Color(1.0, 0.86, 0.40), 8.0, 5.0)
	lv.add_child(lp_hdr_strip)
	var lh := Label.new()
	lh.text = "PROJECTED ANNUAL GOVERNMENT BUDGET & CASHFLOW"
	lh.add_theme_font_size_override("font_size", 14)
	lh.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48))
	CicThemeType.apply_bold(lh)
	lp_hdr_strip.add_child(lh)

	exp_bar = CicWidgetsType.CabinetBar.new()
	exp_bar.custom_minimum_size = Vector2(200.0, 14.0)
	lv.add_child(exp_bar)
	exp_legend_lbl = Label.new()
	exp_legend_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	exp_legend_lbl.add_theme_font_size_override("font_size", 11)
	exp_legend_lbl.add_theme_color_override("font_color", Color(0.76, 0.86, 0.94))
	exp_legend_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	lv.add_child(exp_legend_lbl)

	stmt_box = RichTextLabel.new()
	stmt_box.bbcode_enabled = true
	stmt_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stmt_box.add_theme_font_size_override("normal_font_size", 12)
	lv.add_child(stmt_box)

	lv.add_child(HSeparator.new())
	var rd_row := HBoxContainer.new()
	rd_row.add_theme_constant_override("separation", 8)
	lv.add_child(rd_row)
	var rdl := Label.new()
	rdl.text = "BuRes R&D Budget:"
	rdl.add_theme_font_size_override("font_size", 12)
	CicThemeType.apply_bold(rdl)
	rd_row.add_child(rdl)
	rd_slider = HSlider.new()
	rd_slider.min_value = BuResType.MIN_RD_BUDGET_PCT
	rd_slider.max_value = BuResType.MAX_RD_BUDGET_PCT
	rd_slider.step = 1.0
	rd_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rd_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rd_slider.drag_started.connect(func() -> void:
		_dragging_rd = true
	)
	rd_slider.value_changed.connect(func(v: float) -> void:
		if updating_ui or state == null:
			return
		BuResType.set_rd_budget_pct(state, state.player_faction, v)
		_refresh_statement_and_rd()
		if not _dragging_rd:
			changed.emit("")
	)
	rd_slider.drag_ended.connect(func(val_changed: bool) -> void:
		_dragging_rd = false
		if val_changed and state != null:
			changed.emit("")
	)
	rd_row.add_child(rd_slider)
	rd_val_lbl = Label.new()
	rd_val_lbl.custom_minimum_size = Vector2(95.0, 0.0)
	rd_val_lbl.add_theme_font_size_override("font_size", 12)
	rd_val_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	CicThemeType.apply_bold(rd_val_lbl)
	rd_row.add_child(rd_val_lbl)

	acad_row = HBoxContainer.new()
	acad_row.add_theme_constant_override("separation", 6)
	lv.add_child(acad_row)

	# Right: Fleet Upkeep Breakdown + Multi-Year History
	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 8)
	cols.add_child(rv)

	var fp := PanelContainer.new()
	fp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fp.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.28, 0.56, 0.78, 0.80), 0.0, 3, 12.0, 9.0))
	rv.add_child(fp)
	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 6)
	fp.add_child(fv)
	var fp_hdr_strip := CicWidgetsType.make_header_strip(Color(0.45, 0.86, 1.0), 8.0, 5.0)
	fv.add_child(fp_hdr_strip)
	var fl := Label.new()
	fl.text = "ANNUAL FLEET HULL UPKEEP BY SQUADRON"
	fl.add_theme_font_size_override("font_size", 14)
	fl.add_theme_color_override("font_color", Color(0.58, 0.90, 1.0))
	CicThemeType.apply_bold(fl)
	fp_hdr_strip.add_child(fl)
	fleet_box = RichTextLabel.new()
	fleet_box.bbcode_enabled = true
	fleet_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fleet_box.add_theme_font_size_override("normal_font_size", 12)
	fv.add_child(fleet_box)

	var hp := PanelContainer.new()
	hp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hp.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.32, 0.65, 0.55, 0.80), 0.0, 3, 12.0, 9.0))
	rv.add_child(hp)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 6)
	hp.add_child(hv)
	var hp_hdr_strip := CicWidgetsType.make_header_strip(Color(0.45, 1.0, 0.72), 8.0, 5.0)
	hv.add_child(hp_hdr_strip)
	var hl := Label.new()
	hl.text = "HISTORICAL ANNUAL SETTLEMENTS"
	hl.add_theme_font_size_override("font_size", 14)
	hl.add_theme_color_override("font_color", Color(0.50, 1.0, 0.72))
	CicThemeType.apply_bold(hl)
	hp_hdr_strip.add_child(hl)
	history_box = RichTextLabel.new()
	history_box.bbcode_enabled = true
	history_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	history_box.add_theme_font_size_override("normal_font_size", 11)
	hv.add_child(history_box)


func _refresh_statement_and_rd() -> Dictionary:
	updating_ui = true
	var pf := state.player_faction
	var emp: Dictionary = state.empires[pf]
	var p := BudgetLedgerType.compute_projection(state, pf)
	var debt_cr := float(p.get("debt_cr", 0.0))
	var debt_mo := int(p.get("debt_months", 0))
	var debt_int := float(p.get("debt_interest_cr", 0.0))
	var f_stage := int(p.get("fiscal_stage", 0))
	var treas := float(p.get("treasury", 0.0))
	var days_to_yr := state.DAYS_PER_YEAR - (int(floor(state.day_float)) % state.DAYS_PER_YEAR)
	var full_net := float(p["full_year_net_est"])
	var runway_mo := float(p["runway_months"])

	if debt_card != null:
		var stage_col := Color(0.45, 1.0, 0.65)
		var stage_hex := "#73ff9e"
		var stage_hdr := "FISCAL HEALTH: SOLVENT"
		var glow_alpha := 0.0
		var pen_txt := "No Imperial War Debt. All Admiralty Bureaus, R&D labs, and shipyard slipways operating at full authorization."
		if f_stage == 1:
			stage_col = Color(1.0, 0.84, 0.34)
			stage_hex = "#ffd657"
			stage_hdr = "FISCAL HEALTH: STAGE 1 — IMPERIAL DEBT (GRACE WINDOW)"
			glow_alpha = 0.20
			pen_txt = "[color=#ffd657]Active Penalties:[/color] -0.5%% Gov Approval/mo. Balance the budget, mothball ships (-65%% upkeep), scrap hulls, or pass War Bonds before Month 4 Emergency Austerity!"
		elif f_stage == 2:
			stage_col = Color(1.0, 0.56, 0.24)
			stage_hex = "#ff8f3d"
			stage_hdr = "FISCAL HEALTH: STAGE 2 — EMERGENCY AUSTERITY"
			glow_alpha = 0.28
			pen_txt = "[color=#ff8f3d]Active Penalties:[/color] -1.2%% Gov Approval/mo · [b]BuRes R&D PAUSED[/b] · [b]Shipyards FROZEN from laying new keels[/b] (existing hulls & repairs continue). Clear debt before Month 7!"
		elif f_stage >= 3:
			stage_col = Color(1.0, 0.30, 0.28)
			stage_hex = "#ff4d47"
			stage_hdr = "FISCAL HEALTH: STAGE 3 — FLEET DECAY & CREW DESERTION"
			glow_alpha = 0.34
			pen_txt = "[color=#ff4d47]CRITICAL CRISIS:[/color] -2.0%% Gov Approval/mo · R&D paused & keels frozen · [b]Every active warship loses -4%% hull (min 25%%) & -5%% crew desertion (min 20%%) monthly![/b]"
		debt_card.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(stage_col.r, stage_col.g, stage_col.b, 0.88), glow_alpha, 3, 12.0, 9.0))
		if debt_hdr_strip != null:
			var cur_sb: StyleBox = debt_hdr_strip.get_theme_stylebox("panel")
			if cur_sb is StyleBoxFlat:
				var hsb := (cur_sb as StyleBoxFlat).duplicate() as StyleBoxFlat
				hsb.bg_color = Color(stage_col.r * 0.30, stage_col.g * 0.30, stage_col.b * 0.30, 0.38)
				hsb.border_color = Color(stage_col.r, stage_col.g, stage_col.b, 0.45)
				debt_hdr_strip.add_theme_stylebox_override("panel", hsb)
		debt_stage_lbl.text = stage_hdr
		debt_stage_lbl.add_theme_color_override("font_color", stage_col)
		if summary_pills_hb != null:
			CicWidgetsType.clear_children(summary_pills_hb)
			summary_pills_hb.add_child(CicWidgetsType.make_stat_pill("credits", "%d Cr" % roundi(treas), Color(1.0, 0.86, 0.42), "Current Imperial Treasury reserve.", true))
			var net_pill_col := Color(0.45, 1.0, 0.72) if full_net >= 0.0 else Color(1.0, 0.40, 0.36)
			summary_pills_hb.add_child(CicWidgetsType.make_stat_pill("budget", "%+d Cr/yr" % roundi(full_net), net_pill_col, "Projected combined full-year net cashflow (Settlement + Monthly Trade - R&D).", true))
			var rw_pill_txt := "Surplus" if runway_mo < 0.0 else "%.1f mo" % runway_mo
			var rw_pill_col := Color(0.45, 1.0, 0.72) if runway_mo < 0.0 else (Color(1.0, 0.40, 0.36) if runway_mo < 6.0 else Color(1.0, 0.78, 0.34))
			summary_pills_hb.add_child(CicWidgetsType.make_stat_pill("clock_days", rw_pill_txt, rw_pill_col, "Treasury Runway: %s." % ("Self-sustaining surplus" if runway_mo < 0.0 else "%.1f months at current burn" % runway_mo), true))
			summary_pills_hb.add_child(CicWidgetsType.make_stat_pill("clock_days", "New Year: %dd" % days_to_yr, Color(0.45, 0.88, 1.0), "Days remaining until the next Annual Government Settlement.", true))
			var pf_id: String = str(state.player_faction)
			var f_col: Color = (StrategicStateType.FACTION_DEFS.get(pf_id, {}) as Dictionary).get("color", Color(0.55, 0.88, 1.0)) as Color
			summary_pills_hb.add_child(CicWidgetsType.make_stat_pill("star", EmpireIdentityType.get_short_tag(pf_id), f_col, EmpireIdentityType.build_tooltip(pf_id), true))

		debt_info_box.text = "[b]Debt:[/b] [color=%s]%d Cr[/color] (10%%/yr interest: +%d Cr at Year-End)   ·   [b]Months in Debt:[/b] %d\n%s" % [
			stage_hex, roundi(debt_cr), roundi(debt_int), debt_mo, pen_txt]
		if debt_cr > 0.01:
			var max_pay := mini(roundi(treas), roundi(debt_cr))
			pay_debt_btn.text = "Pay Down Debt (%d Cr)" % max_pay if treas >= 1.0 else "Pay Down Debt (0 Cr)"
			pay_debt_btn.disabled = (treas < 1.0)
			pay_debt_btn.modulate = Color(0.55, 1.0, 0.72) if treas >= 1.0 else Color(0.75, 0.78, 0.84)
			pay_debt_btn.tooltip_text = "Apply available Treasury credits immediately toward Imperial War Debt. Clearing all debt restores Solvency and lifts Emergency Austerity."
		else:
			pay_debt_btn.text = "Solvent (No Debt)"
			pay_debt_btn.disabled = true
			pay_debt_btn.modulate = Color(0.70, 0.82, 0.76)
			pay_debt_btn.tooltip_text = "Your empire currently holds no Imperial War Debt."

	var e_hull := maxf(0.0, float(p["hull_upkeep_cr"]))
	var e_bupers := maxf(0.0, float(p["bupers_cr"]))
	var e_infra := maxf(0.0, float(p["yard_upkeep_cr"]) + float(p["depot_upkeep_cr"]) + float(p.get("stockpile_upkeep_cr", 0.0)))
	var e_rd := 0.0 if f_stage >= 2 else maxf(0.0, float(p["rd_annual_cr"]))
	var e_span := maxf(0.0, float(p.get("overextension_cr", 0.0)))
	var e_total := e_hull + e_bupers + e_infra + e_rd + e_span
	if exp_bar != null:
		var segs: Array = []
		var leg_parts := PackedStringArray()
		var tip_parts := PackedStringArray(["ANNUAL EXPENDITURE BREAKDOWN (%d Cr/yr):" % roundi(e_total)])
		var exp_items: Array = [
			{"label": "Hulls", "val": e_hull, "col": Color(1.0, 0.54, 0.36)},
			{"label": "BuPers", "val": e_bupers, "col": Color(0.38, 0.86, 1.0)},
			{"label": "Yards/Depots", "val": e_infra, "col": Color(1.0, 0.82, 0.38)},
			{"label": "BuRes R&D", "val": e_rd, "col": Color(0.72, 0.54, 1.0)},
		]
		if e_span > 0.1:
			exp_items.append({"label": "Cmd Span", "val": e_span, "col": Color(1.0, 0.36, 0.34)})
		for ei_raw in exp_items:
			var ei: Dictionary = ei_raw
			var ev := float(ei["val"])
			if ev > 0.1 or e_total <= 0.1:
				var wt := ev if e_total > 0.1 else 1.0
				segs.append({"weight": wt, "color": ei["col"]})
				var pct_share := roundi((ev / maxf(1.0, e_total)) * 100.0) if e_total > 0.1 else 0
				leg_parts.append("%s %d%%" % [str(ei["label"]), pct_share])
				tip_parts.append("• %s: %d Cr/yr (%d%%)" % [str(ei["label"]), roundi(ev), pct_share])
		exp_bar.set_segments(segs)
		var exp_tip := "\n".join(tip_parts)
		exp_bar.tooltip_text = exp_tip
		if exp_legend_lbl != null:
			exp_legend_lbl.text = "Spending Split: " + " · ".join(leg_parts)
			exp_legend_lbl.tooltip_text = exp_tip

	var net_col := "#66ff99" if full_net >= 0.0 else "#ff6b5e"
	var settle_col := "#66ff99" if float(p["annual_settlement_net"]) >= 0.0 else "#ff9966"
	var rw_txt := "Self-Sustaining (Surplus)" if runway_mo < 0.0 else "%.1f months at current burn" % runway_mo
	var stmt_lines := PackedStringArray([
		"[b]Current Treasury:[/b] [color=#ffe066]%d Cr[/color]   (Next Annual Budget in %d days)" % [roundi(treas), days_to_yr],
		"",
		"[color=#7fe8ff][b]ANNUAL SETTLEMENT (Settled each New Year)[/b][/color]",
		"  Base Naval Appropriation:      +%d Cr" % roundi(float(p["base_budget"])),
		"  Gov Approval (%d%% -> %.2fx):    [color=#7aff9a]+%d Cr Grant[/color]" % [roundi(float(p["approval"])), float(p["approval_mult"]), roundi(float(p["grant_cr"]))],
		"  Fleet Hull Upkeep (%d ships):   [color=#ff8a75]-%d Cr[/color]" % [int(p["ship_count"]), roundi(float(p["hull_upkeep_cr"]))],
		"  BuPers Payroll (%d off) + Acad: [color=#ff8a75]-%d Cr[/color]  (%d + %d)" % [int(p["officer_count"]), roundi(float(p["bupers_cr"])), int(p["bupers_officers_cr"]), int(p["bupers_academy_cr"])],
		"  BuShips Shipyard Maintenance:  [color=#ff8a75]-%d Cr[/color]" % roundi(float(p["yard_upkeep_cr"])),
		"  BuLog Naval Depots:            [color=#ff8a75]-%d Cr[/color]" % roundi(float(p["depot_upkeep_cr"])),
		"  Stockpile Storage (%d msl/%d spr): [color=#ff8a75]-%d Cr[/color]" % [int(p.get("stored_missiles", 0)), int(p.get("stored_spares", 0)), roundi(float(p.get("stockpile_upkeep_cr", 0.0)))],
	])
	var owned_sys := int(p.get("owned_systems", 0))
	var cmd_span := int(p.get("command_span", 7))
	var excess_sys := int(p.get("excess_systems", 0))
	if excess_sys > 0:
		var r_pct := roundi((float(p.get("bures_cost_mult", 1.0)) - 1.0) * 100.0)
		stmt_lines.append("  Admiralty Command Span (%d/%d sys, +%d%% R&D): [color=#ffaa55]-%d Cr[/color]" % [owned_sys, cmd_span, r_pct, roundi(float(p.get("overextension_cr", 0.0)))])
	else:
		stmt_lines.append("  Admiralty Command Span (%d/%d sys): [color=#7aff9a]Nominal (0 Cr, +0%% R&D until >%d sys)[/color]" % [owned_sys, cmd_span, cmd_span])
	stmt_lines.append("  [b]Projected New Year Settlement:[/b] [color=%s][b]%+d Cr[/b][/color]" % [settle_col, roundi(float(p["annual_settlement_net"]))])
	if debt_cr > 0.01:
		stmt_lines.append("  [color=#ff6b5e][b]Imperial Debt Interest (10%%):[/b]  +%d Cr added to Debt at Year-End[/color]" % roundi(debt_int))
	stmt_lines.append_array(PackedStringArray([
		"",
		"[color=#7fe8ff][b]MONTHLY CASHFLOW (Annualized x12)[/b][/color]",
		"  Trade & Wormhole Commerce:     [color=#7aff9a]+%d Cr/yr[/color] (+%d/mo)" % [roundi(float(p["annual_trade_est"])), roundi(float(p["monthly_trade_cr"]))],
		"  BuRes R&D Expenditure:         [color=#ff8a75]-%d Cr/yr[/color] (-%d/mo)%s" % [roundi(float(p["rd_annual_cr"])), roundi(float(p["rd_monthly_cr"])), " [PAUSED: AUSTERITY]" if f_stage >= 2 else ""],
		"",
		"[b]COMBINED FULL-YEAR NET:[/b] [color=%s][b]%+d Cr / year[/b][/color]" % [net_col, roundi(full_net)],
		"[b]Treasury Runway:[/b] %s" % rw_txt,
	]))
	stmt_box.text = "\n".join(stmt_lines)

	var br := BuResType.ensure_empire_bures(emp, pf)
	if not _dragging_rd:
		rd_slider.value = float(br["rd_budget_pct"])
	rd_val_lbl.text = "%d%% (%d/yr)" % [roundi(float(br["rd_budget_pct"])), roundi(float(p["rd_annual_cr"]))]
	updating_ui = false
	return p


func refresh(st: StrategicStateType) -> void:
	state = st
	if state == null or stmt_box == null:
		return
	var pf := state.player_faction
	var emp: Dictionary = state.empires[pf]
	var p := _refresh_statement_and_rd()
	updating_ui = true

	CicWidgetsType.clear_children(acad_row)
	var al := Label.new()
	al.text = "BuPers Academy:"
	al.add_theme_font_size_override("font_size", 12)
	CicThemeType.apply_bold(al)
	acad_row.add_child(al)
	var bp := BuPersType.ensure_empire_bupers(state, pf)
	var cur_t := str(bp["academy_tier"])
	for tid in ["austerity", "standard", "expanded"]:
		var td: Dictionary = BuPersType.ACADEMY_TIERS[tid]
		var b := Button.new()
		b.text = "%s (%d Cr/yr)" % [str(td["label"]), int(td["annual_cost"])]
		b.custom_minimum_size = Vector2(0.0, 28.0)
		b.add_theme_font_size_override("font_size", 11)
		CicThemeType.apply_bold(b)
		var rare_pct := roundi((0.35 + float(td.get("rare_bonus", 0.0))) * 100.0)
		b.tooltip_text = "%s Naval Academy (%d Cr/yr):\n• Crew intake multiplier: %.0f%%\n• Rare/Legendary CO desk refresh chance: %d%%" % [
			str(td["label"]), int(td["annual_cost"]), float(td["intake_mult"]) * 100.0, rare_pct]
		b.modulate = Color(0.45, 1.0, 0.72) if str(tid) == cur_t else Color(0.80, 0.84, 0.90)
		var cap_t := str(tid)
		b.pressed.connect(func() -> void:
			BuPersType.set_academy_tier(state, state.player_faction, cap_t)
			changed.emit("Academy funding updated.")
		)
		acad_row.add_child(b)

	var fl_lines := PackedStringArray()
	for fitem in (p["by_fleet"] as Array):
		var fd: Dictionary = fitem
		fl_lines.append("• [b]%s[/b] (%d ships) — [color=#ff9a76]-%d Cr/yr[/color]" % [str(fd["name"]), int(fd["ships"]), roundi(float(fd["upkeep_cr"]))])
	if fl_lines.is_empty():
		fl_lines.append("No active fleets.")
	fleet_box.text = "\n".join(fl_lines)

	var hist: Array = BudgetLedgerType.ensure_empire_ledger(emp)
	if hist.is_empty():
		history_box.text = "[color=#7f94aa]No annual budgets settled yet. The first Parliamentary/Imperial budget settles at Year %d PD.[/color]" % (state.START_YEAR + 1)
	else:
		var hlines := PackedStringArray()
		for hitem in hist:
			var h: Dictionary = hitem
			var def_tag := " [color=#ff5555][SHORTFALL][/color]" if bool(h.get("deficit", false)) else ""
			var h_debt := float(h.get("debt_cr", 0.0))
			var debt_tag := " [color=#ff8a55][DEBT: %d Cr][/color]" % roundi(h_debt) if h_debt > 0.01 else ""
			hlines.append("[b]%d PD:[/b] Grant +%d Cr (Appr %d%%)  |  Upkeep -%d Cr  ->  [color=#ffe47a]%+d Cr[/color]%s%s" % [
				int(h["year"]), roundi(float(h["grant_cr"])), roundi(float(h["approval"])),
				roundi(float(h["hull_upkeep_cr"]) + float(h["bupers_cr"]) + float(h["yard_upkeep_cr"]) + float(h["depot_upkeep_cr"]) + float(h.get("stockpile_upkeep_cr", 0.0)) + float(h.get("sensor_net_upkeep_cr", 0.0))),
				roundi(float(h["annual_settlement_net"])), def_tag, debt_tag])
		history_box.text = "\n".join(hlines)
	updating_ui = false
