# Build 109 (Slice 2): Annual Government Budget & Upkeep Ledger UI Panel.
class_name BudgetPanel
extends VBoxContainer

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const BudgetLedgerType = preload("res://scripts/strategic/budget_ledger.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const BuResType = preload("res://scripts/strategic/bures_system.gd")

signal changed(msg: String)

var state: StrategicStateType
var updating_ui := false
var _dragging_rd := false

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


func _card_style(border: Color = Color(0.24, 0.48, 0.68, 0.7)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.09, 0.92)
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	return sb


func _build_ui() -> void:
	var cols := HBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	add_child(cols)

	# Left: Projected Annual Budget Statement & Inline Policy Controls
	var lp := PanelContainer.new()
	lp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lp.add_theme_stylebox_override("panel", _card_style(Color(0.85, 0.72, 0.34, 0.8)))
	cols.add_child(lp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	lp.add_child(lv)
	var lh := Label.new()
	lh.text = "PROJECTED ANNUAL GOVERNMENT BUDGET & CASHFLOW"
	lh.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	lv.add_child(lh)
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
	rd_row.add_child(rdl)
	rd_slider = HSlider.new()
	rd_slider.min_value = BuResType.MIN_RD_BUDGET_PCT
	rd_slider.max_value = BuResType.MAX_RD_BUDGET_PCT
	rd_slider.step = 1.0
	rd_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	fp.add_theme_stylebox_override("panel", _card_style(Color(0.28, 0.56, 0.78, 0.78)))
	rv.add_child(fp)
	var fv := VBoxContainer.new()
	fp.add_child(fv)
	var fl := Label.new()
	fl.text = "ANNUAL FLEET HULL UPKEEP BY SQUADRON"
	fl.add_theme_color_override("font_color", Color(0.58, 0.90, 1.0))
	fv.add_child(fl)
	fleet_box = RichTextLabel.new()
	fleet_box.bbcode_enabled = true
	fleet_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fleet_box.add_theme_font_size_override("normal_font_size", 12)
	fv.add_child(fleet_box)

	var hp := PanelContainer.new()
	hp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hp.add_theme_stylebox_override("panel", _card_style(Color(0.32, 0.65, 0.55, 0.78)))
	rv.add_child(hp)
	var hv := VBoxContainer.new()
	hp.add_child(hv)
	var hl := Label.new()
	hl.text = "HISTORICAL ANNUAL SETTLEMENTS"
	hl.add_theme_color_override("font_color", Color(0.50, 1.0, 0.72))
	hv.add_child(hl)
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
	var days_to_yr := state.DAYS_PER_YEAR - (int(floor(state.day_float)) % state.DAYS_PER_YEAR)
	var net_col := "#66ff99" if float(p["full_year_net_est"]) >= 0.0 else "#ff6b5e"
	var settle_col := "#66ff99" if float(p["annual_settlement_net"]) >= 0.0 else "#ff9966"
	var rw_txt := "Self-Sustaining (Surplus)" if float(p["runway_months"]) < 0.0 else "%.1f months at current burn" % float(p["runway_months"])
	stmt_box.text = "\n".join(PackedStringArray([
		"[b]Current Treasury:[/b] [color=#ffe066]%d Cr[/color]   (Next Annual Budget in %d days)" % [roundi(float(p["treasury"])), days_to_yr],
		"",
		"[color=#7fe8ff][b]ANNUAL SETTLEMENT (Settled each New Year)[/b][/color]",
		"  Base Naval Appropriation:      +%d Cr" % roundi(float(p["base_budget"])),
		"  Gov Approval (%d%% -> %.2fx):    [color=#7aff9a]+%d Cr Grant[/color]" % [roundi(float(p["approval"])), float(p["approval_mult"]), roundi(float(p["grant_cr"]))],
		"  Fleet Hull Upkeep (%d ships):   [color=#ff8a75]-%d Cr[/color]" % [int(p["ship_count"]), roundi(float(p["hull_upkeep_cr"]))],
		"  BuPers Payroll (%d off) + Acad: [color=#ff8a75]-%d Cr[/color]  (%d + %d)" % [int(p["officer_count"]), roundi(float(p["bupers_cr"])), int(p["bupers_officers_cr"]), int(p["bupers_academy_cr"])],
		"  BuShips Shipyard Maintenance:  [color=#ff8a75]-%d Cr[/color]" % roundi(float(p["yard_upkeep_cr"])),
		"  BuLog Upgraded Depots:         [color=#ff8a75]-%d Cr[/color]" % roundi(float(p["depot_upkeep_cr"])),
		"  [b]Projected New Year Settlement:[/b] [color=%s][b]%+d Cr[/b][/color]" % [settle_col, roundi(float(p["annual_settlement_net"]))],
		"",
		"[color=#7fe8ff][b]MONTHLY CASHFLOW (Annualized x12)[/b][/color]",
		"  Trade & Wormhole Commerce:     [color=#7aff9a]+%d Cr/yr[/color] (+%d/mo)" % [roundi(float(p["annual_trade_est"])), roundi(float(p["monthly_trade_cr"]))],
		"  BuRes R&D Expenditure:         [color=#ff8a75]-%d Cr/yr[/color] (-%d/mo)" % [roundi(float(p["rd_annual_cr"])), roundi(float(p["rd_monthly_cr"]))],
		"",
		"[b]COMBINED FULL-YEAR NET:[/b] [color=%s][b]%+d Cr / year[/b][/color]" % [net_col, roundi(float(p["full_year_net_est"]))],
		"[b]Treasury Runway:[/b] %s" % rw_txt,
	]))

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

	for ch in acad_row.get_children():
		ch.queue_free()
	var al := Label.new()
	al.text = "BuPers Academy:"
	acad_row.add_child(al)
	var bp := BuPersType.ensure_empire_bupers(state, pf)
	var cur_t := str(bp["academy_tier"])
	for tid in ["austerity", "standard", "expanded"]:
		var td: Dictionary = BuPersType.ACADEMY_TIERS[tid]
		var b := Button.new()
		b.text = "%s (%d Cr/yr)" % [str(td["label"]), int(td["annual_cost"])]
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
			hlines.append("[b]%d PD:[/b] Grant +%d Cr (Appr %d%%)  |  Upkeep -%d Cr  ->  [color=#ffe47a]%+d Cr[/color]%s" % [
				int(h["year"]), roundi(float(h["grant_cr"])), roundi(float(h["approval"])),
				roundi(float(h["hull_upkeep_cr"]) + float(h["bupers_cr"]) + float(h["yard_upkeep_cr"]) + float(h["depot_upkeep_cr"])),
				roundi(float(h["annual_settlement_net"])), def_tag])
		history_box.text = "\n".join(hlines)
	updating_ui = false
