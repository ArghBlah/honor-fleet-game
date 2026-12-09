# Build 109 (Slice 2): BuLog UI Panel — World Production Focuses, Naval Depots & Fleet Resupply.
class_name BuLogPanel
extends VBoxContainer

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")

signal changed(msg: String)

var state: StrategicStateType

var summary_lbl: Label
var buy_msl_btn: Button
var buy_spr_btn: Button
var sys_list_box: VBoxContainer
var resupply_box: VBoxContainer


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
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	add_child(top)
	summary_lbl = Label.new()
	summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary_lbl.add_theme_font_size_override("font_size", 14)
	summary_lbl.add_theme_color_override("font_color", Color(0.62, 0.92, 1.0))
	top.add_child(summary_lbl)

	buy_msl_btn = Button.new()
	buy_msl_btn.text = "Buy +%d Missiles (%d Cr)" % [BuLogType.EMERGENCY_MISSILES_QTY, BuLogType.EMERGENCY_MISSILES_CR]
	buy_msl_btn.pressed.connect(func() -> void:
		if state == null:
			return
		var res := BuLogType.emergency_procurement(state, state.player_faction, "missiles")
		changed.emit(str(res.get("msg", "")))
	)
	top.add_child(buy_msl_btn)

	buy_spr_btn = Button.new()
	buy_spr_btn.text = "Buy +%d Spares (%d Cr)" % [BuLogType.EMERGENCY_SPARES_QTY, BuLogType.EMERGENCY_SPARES_CR]
	buy_spr_btn.pressed.connect(func() -> void:
		if state == null:
			return
		var res := BuLogType.emergency_procurement(state, state.player_faction, "spares")
		changed.emit(str(res.get("msg", "")))
	)
	top.add_child(buy_spr_btn)

	var sys_panel := PanelContainer.new()
	sys_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sys_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sys_panel.add_theme_stylebox_override("panel", _card_style(Color(0.28, 0.56, 0.78, 0.78)))
	add_child(sys_panel)
	var sv := VBoxContainer.new()
	sys_panel.add_child(sv)
	var sl := Label.new()
	sl.text = "OWNED STAR SYSTEMS — PRODUCTION FOCUS & NAVAL DEPOTS"
	sl.add_theme_color_override("font_color", Color(0.55, 0.90, 1.0))
	sv.add_child(sl)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sv.add_child(sc)
	sys_list_box = VBoxContainer.new()
	sys_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sys_list_box.add_theme_constant_override("separation", 6)
	sc.add_child(sys_list_box)

	var res_panel := PanelContainer.new()
	res_panel.custom_minimum_size = Vector2(0.0, 130.0)
	res_panel.add_theme_stylebox_override("panel", _card_style(Color(0.35, 0.72, 0.55, 0.78)))
	add_child(res_panel)
	var rv := VBoxContainer.new()
	res_panel.add_child(rv)
	var rl := Label.new()
	rl.text = "ORBITING FLEET ORDNANCE RESUPPLY (Instant Rearm at Friendly Systems)"
	rl.add_theme_color_override("font_color", Color(0.52, 1.0, 0.72))
	rv.add_child(rl)
	var rsc := ScrollContainer.new()
	rsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(rsc)
	resupply_box = VBoxContainer.new()
	resupply_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resupply_box.add_theme_constant_override("separation", 4)
	rsc.add_child(resupply_box)


func refresh(st: StrategicStateType) -> void:
	state = st
	if state == null or sys_list_box == null:
		return
	var pf := state.player_faction
	var emp: Dictionary = state.empires[pf]
	var proj := BuLogType.projected_monthly_output(state, pf)
	summary_lbl.text = "Monthly Empire Yield:  +%d Cr Trade  ·  +%d Missiles/mo  ·  +%d Spares/mo" % [
		roundi(float(proj["econ_cr"])), int(proj["missiles"]), int(proj["spares"])]
	buy_msl_btn.disabled = float(emp["treasury"]) < float(BuLogType.EMERGENCY_MISSILES_CR)
	buy_spr_btn.disabled = float(emp["treasury"]) < float(BuLogType.EMERGENCY_SPARES_CR)

	for ch in sys_list_box.get_children():
		ch.queue_free()
	for row_item in (proj["by_system"] as Array):
		var r: Dictionary = row_item
		var sid := str(r["sys_id"])
		var sys: Dictionary = state.systems[sid]
		var cur_foc := str(r["focus"])
		var depot_lv := int(r["depot_level"])
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _card_style(Color(0.24, 0.44, 0.62, 0.72)))
		sys_list_box.add_child(pc)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		pc.add_child(hb)

		var vb := VBoxContainer.new()
		vb.custom_minimum_size = Vector2(240.0, 0.0)
		hb.add_child(vb)
		var yard_tag := " [YARD]" if bool(sys.get("shipyard", false)) else ""
		var l1 := Label.new()
		l1.text = "%s%s  —  Depot Tier %d" % [str(r["name"]), yard_tag, depot_lv]
		l1.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
		vb.add_child(l1)
		var l2 := Label.new()
		l2.text = "+%d Cr  ·  +%d Msl  ·  +%d Spr / mo" % [roundi(float(r["econ_cr"])), int(r["missiles"]), int(r["spares"])]
		l2.add_theme_font_size_override("font_size", 11)
		l2.add_theme_color_override("font_color", Color(0.95, 0.86, 0.48))
		vb.add_child(l2)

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
			fb.tooltip_text = str(fdef["desc"])
			fb.modulate = Color(0.45, 1.0, 0.72) if str(fid_f) == cur_foc else Color(0.76, 0.82, 0.88)
			var cap_sid := sid
			var cap_foc := str(fid_f)
			fb.pressed.connect(func() -> void:
				var res := BuLogType.set_system_focus(state, state.player_faction, cap_sid, cap_foc)
				changed.emit(str(res.get("msg", "")))
			)
			f_row.add_child(fb)

		var ubtn := Button.new()
		if depot_lv >= BuLogType.MAX_DEPOT_LEVEL:
			ubtn.text = "Depot Max"
			ubtn.tooltip_text = "Tier 3 Naval Depot (Maximum): +50%% local Missiles & Spares output (+%d Cr/yr depot upkeep)." % (2 * BuLogType.DEPOT_ANNUAL_UPKEEP_PER_EXTRA_TIER)
			ubtn.disabled = true
		else:
			var uc := BuLogType.depot_upgrade_cost(depot_lv)
			var next_lv := depot_lv + 1
			var next_bonus := (next_lv - 1) * 25
			ubtn.text = "Depot T%d (%dCr/%dSpr)" % [next_lv, int(uc["cr"]), int(uc["spares"])]
			ubtn.tooltip_text = "Upgrade %s Naval Depot to Tier %d:\n• Permanently boosts local Missiles & Spares output to +%d%%.\n• Adds +%d Cr/yr to annual BuLog depot upkeep." % [
				str(r["name"]), next_lv, next_bonus, BuLogType.DEPOT_ANNUAL_UPKEEP_PER_EXTRA_TIER]
			ubtn.disabled = (float(emp["treasury"]) < float(uc["cr"]) or int(emp["spares"]) < int(uc["spares"]))
			var cap_usid := sid
			ubtn.pressed.connect(func() -> void:
				var res := BuLogType.upgrade_depot(state, state.player_faction, cap_usid)
				changed.emit(str(res.get("msg", "")))
			)
		hb.add_child(ubtn)

	# Orbiting fleet resupply list
	for ch in resupply_box.get_children():
		ch.queue_free()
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
		rl.text = "%s @ %s — lowest magazine %d%%" % [str(flt["name"]), str(sys["name"]), roundi(min_m)]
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
