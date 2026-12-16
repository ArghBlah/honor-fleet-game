# Build 109 (Slice 2): BuRes UI Panel — Undirected R&D % Sliders, Locks & Breakthrough Archive.
class_name BuResPanel
extends VBoxContainer

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const BuResType = preload("res://scripts/strategic/bures_system.gd")

signal changed(msg: String)

var state: StrategicStateType
var updating_ui := false
var _dragging_budget := false
var _dragging_fields: Dictionary = {}

var budget_lbl: Label
var budget_slider: HSlider
var stall_lbl: Label
var fields_grid: GridContainer
var field_widgets: Dictionary = {}
var log_box: RichTextLabel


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


func _band_color(band: String) -> Color:
	match band:
		"Mastered": return Color(1.0, 0.88, 0.35)
		"Breakthrough Imminent": return Color(0.45, 1.0, 0.65)
		"Promising Leads": return Color(0.55, 0.92, 1.0)
		"Lab Trials": return Color(0.95, 0.85, 0.48)
	return Color(0.68, 0.76, 0.86)


func _build_ui() -> void:
	var note := Label.new()
	note.text = "UNDIRECTED RESEARCH: Adjust R&D funding % across the six naval sciences. Scientists pursue stochastic breakthroughs—heavier funding accelerates discoveries without fixed tech-tree picking."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 11)
	note.add_theme_color_override("font_color", Color(0.72, 0.84, 0.94))
	add_child(note)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	add_child(top)

	budget_lbl = Label.new()
	budget_lbl.text = "R&D Funding: 15% of Annual Budget"
	budget_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	top.add_child(budget_lbl)

	budget_slider = HSlider.new()
	budget_slider.min_value = BuResType.MIN_RD_BUDGET_PCT
	budget_slider.max_value = BuResType.MAX_RD_BUDGET_PCT
	budget_slider.step = 1.0
	budget_slider.custom_minimum_size = Vector2(200.0, 0.0)
	budget_slider.drag_started.connect(func() -> void:
		_dragging_budget = true
	)
	budget_slider.value_changed.connect(func(v: float) -> void:
		if updating_ui or state == null:
			return
		BuResType.set_rd_budget_pct(state, state.player_faction, v)
		_refresh_slider_readouts()
		if not _dragging_budget:
			changed.emit("")
	)
	budget_slider.drag_ended.connect(func(val_changed: bool) -> void:
		_dragging_budget = false
		if val_changed and state != null:
			changed.emit("")
	)
	top.add_child(budget_slider)

	stall_lbl = Label.new()
	stall_lbl.text = "LABS STALLED (LOW TREASURY)"
	stall_lbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36))
	stall_lbl.visible = false
	top.add_child(stall_lbl)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)

	var eq_btn := Button.new()
	eq_btn.text = "Equalize (16.7%)"
	eq_btn.pressed.connect(func() -> void:
		if state == null:
			return
		BuResType.apply_preset(state, state.player_faction, "equal")
		changed.emit("BuRes allocations equalized across all 6 fields.")
	)
	top.add_child(eq_btn)

	var doc_btn := Button.new()
	doc_btn.text = "Faction Doctrine"
	doc_btn.tooltip_text = "Unlocks all sliders and snaps them to your empire's signature naval research priorities (e.g. Manticore favors Missiles & Defenses; Haven favors Logistics & Propulsion; Andermani favors Propulsion & Energy; Silesia favors Logistics & Sensors)."
	doc_btn.pressed.connect(func() -> void:
		if state == null:
			return
		BuResType.apply_preset(state, state.player_faction, "doctrine")
		changed.emit("BuRes allocations set to national naval doctrine.")
	)
	top.add_child(doc_btn)

	fields_grid = GridContainer.new()
	fields_grid.columns = 2
	fields_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fields_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fields_grid.add_theme_constant_override("h_separation", 10)
	fields_grid.add_theme_constant_override("v_separation", 8)
	add_child(fields_grid)

	for f in BuResType.FIELD_ORDER:
		var fdef: Dictionary = BuResType.FIELD_DEFS[f]
		var pc := PanelContainer.new()
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pc.add_theme_stylebox_override("panel", _card_style(Color(0.28, 0.54, 0.76, 0.78)))
		fields_grid.add_child(pc)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		pc.add_child(vb)

		var hdr := HBoxContainer.new()
		vb.add_child(hdr)
		var title_l := Label.new()
		title_l.text = str(fdef["label"])
		title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_l.add_theme_color_override("font_color", Color(0.62, 0.92, 1.0))
		hdr.add_child(title_l)
		var lv_l := Label.new()
		lv_l.text = "Lv 0/5"
		lv_l.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
		hdr.add_child(lv_l)

		var desc_l := Label.new()
		desc_l.text = str(fdef["summary"])
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_l.add_theme_font_size_override("font_size", 11)
		desc_l.add_theme_color_override("font_color", Color(0.72, 0.82, 0.90))
		vb.add_child(desc_l)

		var s_row := HBoxContainer.new()
		s_row.add_theme_constant_override("separation", 8)
		vb.add_child(s_row)
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 100.0
		sl.step = 1.0
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cap_f := str(f)
		sl.drag_started.connect(func() -> void:
			_dragging_fields[cap_f] = true
		)
		sl.value_changed.connect(func(v: float) -> void:
			if updating_ui or state == null:
				return
			BuResType.set_field_alloc(state, state.player_faction, cap_f, v)
			_refresh_slider_readouts()
			if not bool(_dragging_fields.get(cap_f, false)):
				changed.emit("")
		)
		sl.drag_ended.connect(func(val_changed: bool) -> void:
			_dragging_fields[cap_f] = false
			if val_changed and state != null:
				changed.emit("")
		)
		s_row.add_child(sl)
		var pct_l := Label.new()
		pct_l.custom_minimum_size = Vector2(46.0, 0.0)
		pct_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		s_row.add_child(pct_l)
		var lock_cb := CheckBox.new()
		lock_cb.text = "Lock"
		lock_cb.toggled.connect(func(pressed: bool) -> void:
			if updating_ui or state == null:
				return
			BuResType.set_field_lock(state, state.player_faction, cap_f, pressed)
			changed.emit("")
		)
		s_row.add_child(lock_cb)

		var band_l := Label.new()
		band_l.add_theme_font_size_override("font_size", 11)
		vb.add_child(band_l)

		field_widgets[f] = {
			"lv": lv_l,
			"slider": sl,
			"pct": pct_l,
			"lock": lock_cb,
			"band": band_l,
		}

	var log_p := PanelContainer.new()
	log_p.custom_minimum_size = Vector2(0.0, 125.0)
	log_p.add_theme_stylebox_override("panel", _card_style(Color(0.68, 0.56, 0.28, 0.78)))
	add_child(log_p)
	var lv_log := VBoxContainer.new()
	log_p.add_child(lv_log)
	var lh := Label.new()
	lh.text = "DISCOVERED BREAKTHROUGHS ARCHIVE"
	lh.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	lv_log.add_child(lh)
	log_box = RichTextLabel.new()
	log_box.bbcode_enabled = true
	log_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_box.add_theme_font_size_override("normal_font_size", 11)
	lv_log.add_child(log_box)


func _refresh_slider_readouts() -> void:
	if state == null or budget_slider == null:
		return
	updating_ui = true
	var pf := state.player_faction
	var emp: Dictionary = state.empires[pf]
	var br := BuResType.ensure_empire_bures(emp, pf)
	var rd_pct := float(br["rd_budget_pct"])
	var m_cost := BuResType.monthly_rd_cost(emp, pf)
	var span_info: Dictionary = state.command_span_info(pf)
	var span_mult := float(span_info.get("bures_cost_mult", 1.0))
	var span_owned := int(span_info.get("owned", 0))
	var span_max := int(span_info.get("span", 7))
	var span_excess := int(span_info.get("excess", 0))
	var span_suffix := " · Span %d/%d (+%d%% R&D cost)" % [span_owned, span_max, roundi((span_mult - 1.0) * 100.0)] if span_excess > 0 else " · Span %d/%d (No R&D penalty)" % [span_owned, span_max]
	budget_lbl.text = "R&D Allocation: %d%% of Base Budget (%d Cr/mo · %d Cr/yr)%s" % [roundi(rd_pct), roundi(m_cost), roundi(m_cost * 12.0), span_suffix]
	if not _dragging_budget:
		budget_slider.value = rd_pct
	stall_lbl.visible = bool(br.get("stalled", false))

	var alloc: Dictionary = br["alloc"]
	var locks: Dictionary = br["locks"]
	var levels: Dictionary = br["levels"]
	var invested: Dictionary = br["invested"]
	for f in BuResType.FIELD_ORDER:
		var w: Dictionary = field_widgets[f]
		var lv := int(levels[f])
		var pct := float(alloc[f])
		var inv := float(invested[f])
		var locked := bool(locks[f])
		(w["lv"] as Label).text = "Lv %d/%d" % [lv, BuResType.MAX_LEVEL]
		if not bool(_dragging_fields.get(str(f), false)):
			(w["slider"] as HSlider).value = pct
		(w["slider"] as HSlider).editable = not locked
		(w["pct"] as Label).text = "%d%%" % roundi(pct)
		(w["lock"] as CheckBox).button_pressed = locked
		var band := BuResType.progress_band(inv, lv, pct, span_mult)
		var rp_mo := m_cost * (pct / 100.0)
		var bl: Label = w["band"]
		bl.text = "Momentum: %s   (Funding: %.1f RP/mo)" % [band, rp_mo]
		bl.add_theme_color_override("font_color", _band_color(band))
	updating_ui = false


func refresh(st: StrategicStateType) -> void:
	state = st
	if state == null or budget_slider == null:
		return
	_refresh_slider_readouts()
	var pf := state.player_faction
	var emp: Dictionary = state.empires[pf]
	var br := BuResType.ensure_empire_bures(emp, pf)
	var disc: Array = br["discoveries"]
	if disc.is_empty():
		log_box.text = "[color=#7f94aa]No breakthroughs yet. Fund BuRes labs and advance campaign months to trigger discoveries.[/color]"
	else:
		var lines := PackedStringArray()
		for item in disc:
			var d: Dictionary = item
			var fshort := str((BuResType.FIELD_DEFS.get(str(d["field"]), {}) as Dictionary).get("short", str(d["field"])))
			lines.append("[color=#7a8fa6][%s][/color] [color=#ffd266][b]%s Lv.%d — %s:[/b][/color] %s" % [
				str(d["date"]), fshort, int(d["level"]), str(d["name"]), str(d["effect"])])
		log_box.text = "\n".join(lines)
