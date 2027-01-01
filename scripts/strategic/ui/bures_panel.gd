# Build 109 / 168: BuRes UI Panel — Undirected R&D Discipline Cards, Gauges & Breakthrough Archive.
class_name BuResPanel
extends VBoxContainer

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const BuResType = preload("res://scripts/strategic/bures_system.gd")
const EmpireIdentityType = preload("res://scripts/strategic/empire_identity.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const UiAudioType = preload("res://scripts/audio/ui_audio.gd")

signal changed(msg: String)

var state: StrategicStateType
var updating_ui := false
var _dragging_budget := false
var _dragging_fields: Dictionary = {}

var budget_slider: HSlider
var top_pills_hb: HBoxContainer
var license_btn: Button
var fields_grid: GridContainer
var field_widgets: Dictionary = {}
var log_box: RichTextLabel


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)


func _ready() -> void:
	_build_ui()


func _field_visual_meta(fid: String) -> Dictionary:
	match fid:
		"propulsion":
			return {"icon": "trait_helm", "accent": Color(0.38, 0.86, 1.0)}
		"missiles":
			return {"icon": "missiles", "accent": Color(1.0, 0.62, 0.32)}
		"energy":
			return {"icon": "lightning_ops", "accent": Color(0.95, 0.45, 0.88)}
		"defenses":
			return {"icon": "shield_check", "accent": Color(0.45, 1.0, 0.72)}
		"sensors":
			return {"icon": "radar_dish", "accent": Color(0.66, 0.56, 1.0)}
		"logistics":
			return {"icon": "bulog", "accent": Color(1.0, 0.84, 0.38)}
	return {"icon": "bures", "accent": Color(0.45, 0.86, 1.0)}


func _band_progress_value(band: String, pct: float) -> float:
	match band:
		"Mastered":
			return 100.0
		"Breakthrough Imminent":
			return 90.0
		"Promising Leads":
			return 65.0
		"Lab Trials":
			return 38.0
	return 0.0 if pct <= 0.01 else 12.0


func _band_color(band: String) -> Color:
	match band:
		"Mastered":
			return Color(1.0, 0.88, 0.35)
		"Breakthrough Imminent":
			return Color(0.45, 1.0, 0.65)
		"Promising Leads":
			return Color(0.55, 0.92, 1.0)
		"Lab Trials":
			return Color(0.95, 0.85, 0.48)
	return Color(0.68, 0.76, 0.86)


func _build_ui() -> void:
	var note := Label.new()
	note.text = "UNDIRECTED RESEARCH: Allocate % budget across the six naval sciences. Early breakthroughs can occur above 50% momentum and are guaranteed at 100% — unlocking Era II–IV warships and Apollo FTL Fire-Control."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 11)
	note.add_theme_color_override("font_color", Color(0.72, 0.84, 0.94))
	add_child(note)

	var top_card := PanelContainer.new()
	top_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_card.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.32, 0.64, 0.88, 0.78), 0.0, 3, 12.0, 8.0))
	add_child(top_card)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top_card.add_child(top)

	var rd_title := Label.new()
	rd_title.text = "R&D BUDGET"
	rd_title.add_theme_font_size_override("font_size", 13)
	rd_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	CicThemeType.apply_bold(rd_title)
	top.add_child(rd_title)

	budget_slider = HSlider.new()
	budget_slider.min_value = BuResType.MIN_RD_BUDGET_PCT
	budget_slider.max_value = BuResType.MAX_RD_BUDGET_PCT
	budget_slider.step = 1.0
	budget_slider.custom_minimum_size = Vector2(200.0, 0.0)
	budget_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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

	top_pills_hb = HBoxContainer.new()
	top_pills_hb.add_theme_constant_override("separation", 6)
	top.add_child(top_pills_hb)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)

	var eq_btn := Button.new()
	eq_btn.text = "Equalize (16.7%)"
	eq_btn.custom_minimum_size = Vector2(0.0, 30.0)
	eq_btn.add_theme_font_size_override("font_size", 12)
	CicThemeType.apply_bold(eq_btn)
	eq_btn.pressed.connect(func() -> void:
		if state == null:
			return
		UiAudioType.play_cue("toggle_click")
		BuResType.apply_preset(state, state.player_faction, "equal")
		changed.emit("BuRes allocations equalized across all 6 fields.")
	)
	top.add_child(eq_btn)

	var doc_btn := Button.new()
	doc_btn.text = "Faction Doctrine"
	doc_btn.custom_minimum_size = Vector2(0.0, 30.0)
	doc_btn.add_theme_font_size_override("font_size", 12)
	CicThemeType.apply_bold(doc_btn)
	doc_btn.tooltip_text = "Unlocks all sliders and snaps them to your empire's signature naval research priorities (e.g. Manticore favors Missiles & Defenses; Haven favors Logistics & Propulsion; Andermani favors Propulsion & Energy; Silesia favors Logistics & Sensors)."
	doc_btn.pressed.connect(func() -> void:
		if state == null:
			return
		UiAudioType.play_cue("toggle_click")
		BuResType.apply_preset(state, state.player_faction, "doctrine")
		changed.emit("BuRes allocations set to national naval doctrine.")
	)
	top.add_child(doc_btn)

	license_btn = Button.new()
	license_btn.text = "License Tech"
	license_btn.custom_minimum_size = Vector2(0.0, 30.0)
	license_btn.add_theme_font_size_override("font_size", 12)
	license_btn.add_theme_color_override("font_color", Color(0.45, 0.96, 0.68))
	CicThemeType.apply_bold(license_btn)
	license_btn.visible = false
	license_btn.pressed.connect(func() -> void:
		if state == null:
			return
		var tgt_f: String = _pick_license_field()
		if tgt_f == "":
			UiAudioType.play_cue("reject_thud")
			return
		var res := BuResType.purchase_tech_license(state, state.player_faction, tgt_f)
		UiAudioType.play_cue("confirm_chime" if bool(res.get("ok", false)) else "reject_thud")
		changed.emit(str(res.get("msg", "")))
	)
	top.add_child(license_btn)

	fields_grid = GridContainer.new()
	fields_grid.columns = 2
	fields_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fields_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fields_grid.add_theme_constant_override("h_separation", 10)
	fields_grid.add_theme_constant_override("v_separation", 8)
	add_child(fields_grid)

	for f in BuResType.FIELD_ORDER:
		var fid := str(f)
		var fdef: Dictionary = BuResType.FIELD_DEFS[fid]
		var vmeta: Dictionary = _field_visual_meta(fid)
		var accent: Color = vmeta["accent"] as Color
		var pc := PanelContainer.new()
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		pc.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(accent.r, accent.g, accent.b, 0.76), 0.0, 3, 12.0, 9.0))
		fields_grid.add_child(pc)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 6)
		pc.add_child(vb)

		# Zone 1: Tinted Header Strip (32x32 Emblem + 15px Bold Title + Segmented LevelPips)
		var hdr_strip := CicWidgetsType.make_header_strip(accent, 8.0, 5.0)
		vb.add_child(hdr_strip)
		var hdr := HBoxContainer.new()
		hdr.add_theme_constant_override("separation", 8)
		hdr_strip.add_child(hdr)
		hdr.add_child(CicWidgetsType.make_emblem_badge(str(vmeta["icon"]), accent, 32.0))
		var title_l := Label.new()
		title_l.text = str(fdef["label"])
		title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_l.clip_text = true
		title_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title_l.add_theme_font_size_override("font_size", 15)
		title_l.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0))
		CicThemeType.apply_bold(title_l)
		hdr.add_child(title_l)
		var rep_lbl := Label.new()
		rep_lbl.visible = false
		rep_lbl.add_theme_font_size_override("font_size", 11)
		rep_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
		CicThemeType.apply_bold(rep_lbl)
		hdr.add_child(rep_lbl)
		var pips := CicWidgetsType.LevelPips.new(0, BuResType.MAX_LEVEL, accent)
		pips.tooltip_text = str(fdef["summary"])
		hdr.add_child(pips)

		# Zone 2: Discipline Summary + Slider Row + Visual Momentum Gauge
		var desc_l := Label.new()
		desc_l.text = str(fdef["summary"])
		desc_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_l.add_theme_font_size_override("font_size", 11)
		desc_l.add_theme_color_override("font_color", Color(0.76, 0.86, 0.94))
		vb.add_child(desc_l)

		var s_row := HBoxContainer.new()
		s_row.add_theme_constant_override("separation", 8)
		vb.add_child(s_row)
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 100.0
		sl.step = 1.0
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var cap_f := fid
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
		pct_l.add_theme_font_size_override("font_size", 13)
		pct_l.add_theme_color_override("font_color", accent)
		CicThemeType.apply_bold(pct_l)
		s_row.add_child(pct_l)
		var lock_cb := CheckBox.new()
		lock_cb.text = "Lock"
		lock_cb.add_theme_font_size_override("font_size", 11)
		CicThemeType.apply_bold(lock_cb)
		lock_cb.toggled.connect(func(pressed: bool) -> void:
			if updating_ui or state == null:
				return
			UiAudioType.play_cue("toggle_click")
			BuResType.set_field_lock(state, state.player_faction, cap_f, pressed)
			changed.emit("")
		)
		s_row.add_child(lock_cb)

		var mom_pb := ProgressBar.new()
		mom_pb.min_value = 0.0
		mom_pb.max_value = 100.0
		mom_pb.show_percentage = false
		mom_pb.custom_minimum_size = Vector2(0.0, 7.0)
		vb.add_child(mom_pb)

		var mom_hb := HBoxContainer.new()
		mom_hb.add_theme_constant_override("separation", 6)
		vb.add_child(mom_hb)
		var band_l := Label.new()
		band_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		band_l.add_theme_font_size_override("font_size", 11)
		CicThemeType.apply_bold(band_l)
		mom_hb.add_child(band_l)
		var rp_l := Label.new()
		rp_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rp_l.add_theme_font_size_override("font_size", 11)
		rp_l.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0))
		CicThemeType.apply_bold(rp_l)
		mom_hb.add_child(rp_l)

		var doc_row: HBoxContainer = null
		var doc_btn_a: Button = null
		var doc_btn_b: Button = null
		var doc_badge: Label = null
		if BuResType.DOCTRINE_FORKS.has(fid):
			doc_row = HBoxContainer.new()
			doc_row.add_theme_constant_override("separation", 6)
			doc_row.visible = false
			vb.add_child(doc_row)
			var f_opts: Array = (BuResType.DOCTRINE_FORKS[fid] as Dictionary).get("options", []) as Array
			if f_opts.size() >= 2:
				var oa: Dictionary = f_opts[0] as Dictionary
				var ob: Dictionary = f_opts[1] as Dictionary
				var cap_fa := fid
				var id_a := str(oa["id"])
				var id_b := str(ob["id"])
				doc_btn_a = Button.new()
				doc_btn_a.text = str(oa["short"])
				doc_btn_a.tooltip_text = "%s: %s (Mutually exclusive naval doctrine)" % [str(oa["label"]), str(oa["summary"])]
				doc_btn_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				doc_btn_a.custom_minimum_size = Vector2(0, 22)
				doc_btn_a.add_theme_font_size_override("font_size", 10)
				CicThemeType.apply_bold(doc_btn_a)
				doc_btn_a.pressed.connect(func() -> void:
					if state == null:
						return
					var r: Dictionary = BuResType.choose_doctrine_fork(state, state.player_faction, cap_fa, id_a)
					UiAudioType.play_cue("confirm_order" if bool(r.get("ok", false)) else "error_buzz")
					refresh(state)
					changed.emit(str(r.get("msg", "")))
				)
				doc_row.add_child(doc_btn_a)
				doc_btn_b = Button.new()
				doc_btn_b.text = str(ob["short"])
				doc_btn_b.tooltip_text = "%s: %s (Mutually exclusive naval doctrine)" % [str(ob["label"]), str(ob["summary"])]
				doc_btn_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				doc_btn_b.custom_minimum_size = Vector2(0, 22)
				doc_btn_b.add_theme_font_size_override("font_size", 10)
				CicThemeType.apply_bold(doc_btn_b)
				doc_btn_b.pressed.connect(func() -> void:
					if state == null:
						return
					var r: Dictionary = BuResType.choose_doctrine_fork(state, state.player_faction, cap_fa, id_b)
					UiAudioType.play_cue("confirm_order" if bool(r.get("ok", false)) else "error_buzz")
					refresh(state)
					changed.emit(str(r.get("msg", "")))
				)
				doc_row.add_child(doc_btn_b)
			doc_badge = Label.new()
			doc_badge.visible = false
			doc_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			doc_badge.add_theme_font_size_override("font_size", 10)
			doc_badge.add_theme_color_override("font_color", Color(0.55, 0.96, 0.78))
			CicThemeType.apply_bold(doc_badge)
			doc_row.add_child(doc_badge)

		field_widgets[fid] = {
			"card": pc,
			"accent": accent,
			"pips": pips,
			"rep_lbl": rep_lbl,
			"slider": sl,
			"pct": pct_l,
			"lock": lock_cb,
			"mom_pb": mom_pb,
			"band": band_l,
			"rp": rp_l,
			"doc_row": doc_row,
			"doc_btn_a": doc_btn_a,
			"doc_btn_b": doc_btn_b,
			"doc_badge": doc_badge,
		}

	var log_p := PanelContainer.new()
	log_p.custom_minimum_size = Vector2(0.0, 118.0)
	log_p.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.85, 0.72, 0.34, 0.78), 0.0, 3, 12.0, 8.0))
	add_child(log_p)
	var lv_log := VBoxContainer.new()
	lv_log.add_theme_constant_override("separation", 5)
	log_p.add_child(lv_log)
	var log_hdr_strip := CicWidgetsType.make_header_strip(Color(1.0, 0.86, 0.40), 8.0, 4.0)
	lv_log.add_child(log_hdr_strip)
	var lh := Label.new()
	lh.text = "DISCOVERED BREAKTHROUGHS ARCHIVE"
	lh.add_theme_font_size_override("font_size", 13)
	lh.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48))
	CicThemeType.apply_bold(lh)
	log_hdr_strip.add_child(lh)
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
	if not _dragging_budget:
		budget_slider.value = rd_pct

	if top_pills_hb != null:
		CicWidgetsType.clear_children(top_pills_hb)
		var fund_tip := "R&D Allocation: %d%% of Base Budget (%d Cr/mo · %d Cr/yr)" % [roundi(rd_pct), roundi(m_cost), roundi(m_cost * 12.0)]
		top_pills_hb.add_child(CicWidgetsType.make_stat_pill("bures", "%d%% · %d Cr/mo (%d/yr)" % [roundi(rd_pct), roundi(m_cost), roundi(m_cost * 12.0)], Color(1.0, 0.86, 0.42), fund_tip, true))
		var span_txt := "Span %d/%d (+%d%% R&D)" % [span_owned, span_max, roundi((span_mult - 1.0) * 100.0)] if span_excess > 0 else "Span %d/%d (Nominal)" % [span_owned, span_max]
		var span_col := (Color(1.0, 0.42, 0.36) if span_excess >= 4 else Color(1.0, 0.68, 0.34)) if span_excess > 0 else Color(0.45, 1.0, 0.72)
		var drag_pct := roundi((float(span_info.get("upkeep_drag_mult", 1.0)) - 1.0) * 100.0)
		var span_tip := "Admiralty Command Span: %d / %d systems (+%d%% R&D cost, +%d%% upkeep drag). Raise span via BuRes Logistics (+1/lv) & Naval Depots T2/T3." % [span_owned, span_max, roundi((span_mult - 1.0) * 100.0), drag_pct] if span_excess > 0 else "Admiralty Command Span: %d / %d systems (Nominal — raise via BuRes Logistics +1/lv & Naval Depots T2/T3)." % [span_owned, span_max]
		top_pills_hb.add_child(CicWidgetsType.make_stat_pill("dock_ring", span_txt, span_col, span_tip, true))
		if bool(br.get("stalled", false)):
			top_pills_hb.add_child(CicWidgetsType.make_stat_pill("", "LABS STALLED", Color(1.0, 0.36, 0.32), "Treasury exhausted or Emergency Austerity active — R&D labs paused.", true))

	var alloc: Dictionary = br["alloc"]
	var locks: Dictionary = br["locks"]
	var levels: Dictionary = br["levels"]
	var invested: Dictionary = br["invested"]
	for f in BuResType.FIELD_ORDER:
		var fid := str(f)
		var w: Dictionary = field_widgets[fid]
		var lv := int(levels[fid])
		var pct := float(alloc[fid])
		var inv := float(invested[fid])
		var locked := bool(locks[fid])
		var pips: CicWidgetsType.LevelPips = w["pips"]
		pips.level = clampi(lv, 0, BuResType.MAX_LEVEL)
		pips.queue_redraw()
		var rep_l: Label = w.get("rep_lbl", null)
		if rep_l != null:
			if lv > BuResType.MAX_LEVEL:
				rep_l.visible = true
				rep_l.text = "Lv %d (+%d%%)" % [lv, (lv - BuResType.MAX_LEVEL) * 2]
				rep_l.tooltip_text = "Repeatable Mastery: +%d%% cumulative bonus beyond Lv 5 (max Lv %d)." % [(lv - BuResType.MAX_LEVEL) * 2, BuResType.REPEATABLE_MAX_LEVEL]
			else:
				rep_l.visible = false
		var doc_row: HBoxContainer = w.get("doc_row", null)
		if doc_row != null:
			var chosen_doc: String = BuResType.doctrine_fork_for(emp, fid)
			var unlock_lv: int = int((BuResType.DOCTRINE_FORKS[fid] as Dictionary).get("unlock_lv", 3))
			var btn_a: Button = w.get("doc_btn_a", null)
			var btn_b: Button = w.get("doc_btn_b", null)
			var badge: Label = w.get("doc_badge", null)
			if chosen_doc != "":
				doc_row.visible = true
				if btn_a != null:
					btn_a.visible = false
				if btn_b != null:
					btn_b.visible = false
				if badge != null:
					var opt_d: Dictionary = BuResType.doctrine_option_info(fid, chosen_doc)
					badge.visible = true
					badge.text = "Doctrine: %s" % str(opt_d.get("label", chosen_doc))
					badge.tooltip_text = str(opt_d.get("summary", ""))
			elif lv >= unlock_lv:
				doc_row.visible = true
				if btn_a != null:
					btn_a.visible = true
				if btn_b != null:
					btn_b.visible = true
				if badge != null:
					badge.visible = false
			else:
				doc_row.visible = false
		if not bool(_dragging_fields.get(fid, false)):
			(w["slider"] as HSlider).value = pct
		(w["slider"] as HSlider).editable = not locked
		(w["pct"] as Label).text = "%d%%" % roundi(pct)
		(w["lock"] as CheckBox).button_pressed = locked
		var band := BuResType.progress_band(inv, lv, pct, span_mult)
		var band_col := _band_color(band)
		var rp_mo := BuResType.effective_monthly_rp_pool(state, emp, pf) * (pct / 100.0)
		var bl: Label = w["band"]
		bl.text = "Momentum: %s" % band
		bl.add_theme_color_override("font_color", band_col)
		var rpl: Label = w["rp"]
		rpl.text = "%.1f RP/mo" % rp_mo
		var pb: ProgressBar = w["mom_pb"]
		pb.value = _band_progress_value(band, pct)
		pb.modulate = band_col
		var pc: PanelContainer = w["card"]
		var accent: Color = w["accent"] as Color
		var is_hot := (band == "Breakthrough Imminent" or band == "Mastered")
		pc.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(accent.r, accent.g, accent.b, 0.94 if is_hot else 0.76), 0.24 if is_hot else 0.0, 3, 12.0, 9.0))
	updating_ui = false


func refresh(st: StrategicStateType) -> void:
	state = st
	if state == null or budget_slider == null:
		return
	_refresh_slider_readouts()
	var pf := state.player_faction
	var emp: Dictionary = state.empires[pf]
	var br := BuResType.ensure_empire_bures(emp, pf)
	if license_btn != null:
		var can_lic: bool = EmpireIdentityType.get_bool(pf, "can_license_tech", false)
		license_btn.visible = can_lic
		if can_lic:
			var lic_cost: int = EmpireIdentityType.get_int(pf, "tech_license_cost", 260)
			var lic_rp: int = roundi(EmpireIdentityType.get_float(pf, "tech_license_rp", 45.0))
			var cd_rem: float = BuResType.tech_license_cooldown_remaining(state, pf)
			var tgt_f: String = _pick_license_field()
			var tgt_lbl: String = str((BuResType.FIELD_DEFS.get(tgt_f, {}) as Dictionary).get("short", "Tech")) if tgt_f != "" else "All Mastered"
			if cd_rem > 0.01:
				license_btn.text = "License Tech (%dd)" % ceili(cd_rem)
				license_btn.disabled = true
			else:
				license_btn.text = "License %s (+%d RP · %d Cr)" % [tgt_lbl, lic_rp, lic_cost]
				license_btn.disabled = (tgt_f == "" or float(emp.get("treasury", 0.0)) < float(lic_cost))
			license_btn.tooltip_text = "Silesian Mercantile Doctrine: Purchase foreign %s patents (+%d RP for %d Cr, 180-day cooldown). Targets your highest-allocated non-mastered discipline." % [tgt_lbl, lic_rp, lic_cost]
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


func _pick_license_field() -> String:
	if state == null or not state.empires.has(state.player_faction):
		return ""
	var pf: String = str(state.player_faction)
	var emp: Dictionary = state.empires[pf]
	var br: Dictionary = BuResType.ensure_empire_bures(emp, pf)
	var levels: Dictionary = br["levels"]
	var alloc: Dictionary = br["alloc"]
	var best_f := ""
	var best_pct := -1.0
	for cap in [BuResType.MAX_LEVEL, BuResType.REPEATABLE_MAX_LEVEL]:
		for f_v in BuResType.FIELD_ORDER:
			var fid := str(f_v)
			if int(levels.get(fid, 0)) >= cap:
				continue
			var pct: float = float(alloc.get(fid, 0.0))
			if pct > best_pct:
				best_pct = pct
				best_f = fid
		if best_f != "":
			break
	return best_f
