# Build 109 (Slice 2): BuPers UI Panel — Ship Wardroom, Officer Reserve, Rare COs & Crew Drills.
class_name BuPersPanel
extends VBoxContainer

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const OfficerTraitsType = preload("res://scripts/combat/officer_traits.gd")
const OfficerPersonalityType = preload("res://scripts/combat/officer_personality.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

signal changed(msg: String)

var state: StrategicStateType
var _bound_state_id := 0
var selected_ship_uid := ""

var header_lbl: Label
var academy_row: HBoxContainer
var ship_list_box: VBoxContainer
var wardroom_title: Label
var wardroom_box: VBoxContainer
var reserve_box: VBoxContainer
var cand_box: VBoxContainer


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


func _grade_color(g: String) -> Color:
	match g:
		"ELITE": return Color(1.0, 0.86, 0.35)
		"VETERAN": return Color(0.45, 1.0, 0.68)
		"POOR": return Color(1.0, 0.52, 0.45)
	return Color(0.78, 0.88, 0.96)


func _build_ui() -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	add_child(top)
	header_lbl = Label.new()
	header_lbl.text = "BUREAU OF PERSONNEL (BuPers)"
	header_lbl.add_theme_font_size_override("font_size", 14)
	header_lbl.add_theme_color_override("font_color", Color(0.55, 0.90, 1.0))
	header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(header_lbl)

	academy_row = HBoxContainer.new()
	academy_row.add_theme_constant_override("separation", 6)
	top.add_child(academy_row)

	var cols := HBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	add_child(cols)

	# Column 1: Active Ships
	var c1 := PanelContainer.new()
	c1.custom_minimum_size = Vector2(260.0, 0.0)
	c1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c1.add_theme_stylebox_override("panel", _card_style())
	cols.add_child(c1)
	var v1 := VBoxContainer.new()
	c1.add_child(v1)
	var l1 := Label.new()
	l1.text = "ACTIVE WARSHIPS"
	l1.add_theme_color_override("font_color", Color(0.58, 0.88, 1.0))
	v1.add_child(l1)
	var sc1 := ScrollContainer.new()
	sc1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v1.add_child(sc1)
	ship_list_box = VBoxContainer.new()
	ship_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc1.add_child(ship_list_box)

	# Column 2: Selected Ship Wardroom & Crew
	var c2 := PanelContainer.new()
	c2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c2.add_theme_stylebox_override("panel", _card_style(Color(0.32, 0.62, 0.82, 0.8)))
	cols.add_child(c2)
	var v2 := VBoxContainer.new()
	c2.add_child(v2)
	wardroom_title = Label.new()
	wardroom_title.text = "SHIP WARDROOM"
	wardroom_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52))
	v2.add_child(wardroom_title)
	var sc2 := ScrollContainer.new()
	sc2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v2.add_child(sc2)
	wardroom_box = VBoxContainer.new()
	wardroom_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wardroom_box.add_theme_constant_override("separation", 6)
	sc2.add_child(wardroom_box)

	# Column 3: Reserve Pool + Academy Recruitment Desk
	var c3 := VBoxContainer.new()
	c3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c3.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c3.add_theme_constant_override("separation", 8)
	cols.add_child(c3)

	var r_panel := PanelContainer.new()
	r_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_panel.add_theme_stylebox_override("panel", _card_style())
	c3.add_child(r_panel)
	var rv := VBoxContainer.new()
	r_panel.add_child(rv)
	var r_lbl := Label.new()
	r_lbl.text = "BuPers OFFICER RESERVE (Assign to Selected Ship)"
	r_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.72))
	rv.add_child(r_lbl)
	var sc3a := ScrollContainer.new()
	sc3a.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(sc3a)
	reserve_box = VBoxContainer.new()
	reserve_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reserve_box.add_theme_constant_override("separation", 5)
	sc3a.add_child(reserve_box)

	var d_panel := PanelContainer.new()
	d_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d_panel.add_theme_stylebox_override("panel", _card_style(Color(0.75, 0.58, 0.28, 0.75)))
	c3.add_child(d_panel)
	var dv := VBoxContainer.new()
	d_panel.add_child(dv)
	var d_hdr := HBoxContainer.new()
	dv.add_child(d_hdr)
	var d_lbl := Label.new()
	d_lbl.text = "ACADEMY & RARE CO RECRUITMENT DESK"
	d_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.42))
	d_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_hdr.add_child(d_lbl)
	var ref_btn := Button.new()
	ref_btn.text = "Refresh (%d Cr)" % BuPersType.REFRESH_CANDIDATES_COST
	ref_btn.pressed.connect(func() -> void:
		if state == null:
			return
		var res := BuPersType.refresh_candidates(state, state.player_faction, true)
		changed.emit(str(res.get("msg", "")))
	)
	d_hdr.add_child(ref_btn)
	var sc3b := ScrollContainer.new()
	sc3b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(sc3b)
	cand_box = VBoxContainer.new()
	cand_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cand_box.add_theme_constant_override("separation", 5)
	sc3b.add_child(cand_box)


func reset_for_state(st: StrategicStateType) -> void:
	state = st
	_bound_state_id = st.get_instance_id() if st != null else 0
	selected_ship_uid = ""


func refresh(st: StrategicStateType) -> void:
	if st != null:
		var inst_id := st.get_instance_id()
		if _bound_state_id != 0 and inst_id != _bound_state_id:
			selected_ship_uid = ""
		_bound_state_id = inst_id
	else:
		_bound_state_id = 0
		selected_ship_uid = ""
	state = st
	if state == null or ship_list_box == null:
		return
	var pf := state.player_faction
	var bp := BuPersType.ensure_empire_bupers(state, pf)
	var grads := BuPersType.annual_crew_graduation(state, pf)
	var payroll := BuPersType.annual_payroll(state, pf)
	header_lbl.text = "Crew Pool: %d ratings (+%d/yr graduation)   ·   Officers: %d (%d Cr/yr)   ·   Academy: %d Cr/yr" % [
		int(bp["crew_pool"]), grads, int(payroll["officer_count"]), int(payroll["officers_cr"]), int(payroll["academy_cr"])]

	# Academy funding tier buttons
	for ch in academy_row.get_children():
		ch.queue_free()
	var al := Label.new()
	al.text = "Academy:"
	al.add_theme_color_override("font_color", Color(0.70, 0.80, 0.90))
	academy_row.add_child(al)
	var cur_tier := str(bp["academy_tier"])
	for tid in ["austerity", "standard", "expanded"]:
		var tdef: Dictionary = BuPersType.ACADEMY_TIERS[tid]
		var tb := Button.new()
		tb.text = "%s (%d/yr)" % [str(tdef["label"]), int(tdef["annual_cost"])]
		var rare_pct := roundi((0.35 + float(tdef.get("rare_bonus", 0.0))) * 100.0)
		tb.tooltip_text = "%s Naval Academy (%d Cr/yr):\n• Annual graduation crew intake: %.0f%% (+%d/yr)\n• Chance of a Rare/Legendary CO at annual graduation / desk refresh: %d%%" % [
			str(tdef["label"]), int(tdef["annual_cost"]), float(tdef["intake_mult"]) * 100.0,
			roundi(float(grads) * float(tdef["intake_mult"]) / maxf(0.1, float((BuPersType.ACADEMY_TIERS[cur_tier] as Dictionary)["intake_mult"]))), rare_pct]
		tb.modulate = Color(0.45, 1.0, 0.72) if str(tid) == cur_tier else Color(0.80, 0.84, 0.90)
		var cap_t := str(tid)
		tb.pressed.connect(func() -> void:
			BuPersType.set_academy_tier(state, state.player_faction, cap_t)
			changed.emit("Naval Academy funding set to %s." % str((BuPersType.ACADEMY_TIERS[cap_t] as Dictionary)["label"]))
		)
		academy_row.add_child(tb)

	# Build ship list & pick default ship
	for ch in ship_list_box.get_children():
		ch.queue_free()
	var first_uid := ""
	var selected_ship: Dictionary = {}
	var selected_fleet_name := ""
	for flt_id in state.fleets.keys():
		var flt: Dictionary = state.fleets[flt_id]
		if str(flt["faction"]) != pf:
			continue
		var fl_lbl := Label.new()
		fl_lbl.text = str(flt["name"]).to_upper()
		fl_lbl.add_theme_font_size_override("font_size", 11)
		fl_lbl.add_theme_color_override("font_color", Color(0.55, 0.78, 0.92))
		ship_list_box.add_child(fl_lbl)
		for sh in (flt["ships"] as Array):
			var sd: Dictionary = sh
			var uid := str(sd["uid"])
			if first_uid == "":
				first_uid = uid
			if uid == selected_ship_uid:
				selected_ship = sd
				selected_fleet_name = str(flt["name"])
			var cap: Dictionary = sd.get("captain", {})
			var rare_star := " *" if str(cap.get("character_id", "")) != "" else ""
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.text = "%s%s (%s · %s %d%%)" % [str(sd["name"]), rare_star, state.class_label_for(str(sd["class_id"])), str(sd.get("crew_grade", "AVG")), roundi(float(sd.get("crew_pct", 100.0)))]
			if uid == selected_ship_uid:
				btn.modulate = Color(0.55, 1.0, 0.82)
			var cap_uid := uid
			btn.pressed.connect(func() -> void:
				selected_ship_uid = cap_uid
				refresh(state)
			)
			ship_list_box.add_child(btn)

	if selected_ship.is_empty() and first_uid != "":
		selected_ship_uid = first_uid
		var loc := BuPersType.find_ship_by_uid(state, pf, selected_ship_uid)
		if not loc.is_empty():
			selected_ship = loc["ship"]
			selected_fleet_name = str((loc["fleet"] as Dictionary)["name"])

	_refresh_wardroom(selected_ship, selected_fleet_name)
	_refresh_reserve(bp)
	_refresh_candidates(bp)
	GameSettingsType.apply_scale_to_tree(self)


func _refresh_wardroom(ship: Dictionary, fleet_name: String) -> void:
	for ch in wardroom_box.get_children():
		ch.queue_free()
	if ship.is_empty():
		wardroom_title.text = "SHIP WARDROOM (No Ship Selected)"
		return
	var uid := str(ship["uid"])
	wardroom_title.text = "%s  —  %s (%s)" % [str(ship["name"]), state.class_label_for(str(ship["class_id"])), fleet_name]
	var pax_list := BuPersType.pending_transfers_for_ship(state, uid)
	if not pax_list.is_empty():
		var pax_p := PanelContainer.new()
		pax_p.add_theme_stylebox_override("panel", _card_style(Color(0.32, 0.90, 1.0, 0.88)))
		wardroom_box.add_child(pax_p)
		var pax_v := VBoxContainer.new()
		pax_v.add_theme_constant_override("separation", 3)
		pax_p.add_child(pax_v)
		var pax_h := Label.new()
		pax_h.text = "PAX PERSONNEL SHUTTLES EN ROUTE (%d)" % pax_list.size()
		pax_h.add_theme_font_size_override("font_size", 11)
		pax_h.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0))
		pax_v.add_child(pax_h)
		for pt_item in pax_list:
			var pt: Dictionary = pt_item
			var pl := Label.new()
			var st_tag := "Embarking" if str(pt.get("status", "")) == "loading" else "In Transit"
			if str(pt.get("kind", "")) == "officer_transfer":
				pl.text = "• [%s] %s (%s) from %s — %s · ETA %.1fd" % [str(pt["role"]), str(pt["officer_name"]), str(pt["kind"]).replace("_transfer", "").to_upper(), str(pt["origin_name"]), st_tag, float(pt["eta_days"])]
			else:
				pl.text = "• +%d Replacement Ratings from %s — %s · ETA %.1fd" % [int(pt["crew"]), str(pt["origin_name"]), st_tag, float(pt["eta_days"])]
			pl.add_theme_font_size_override("font_size", 11)
			pl.add_theme_color_override("font_color", Color(0.84, 0.96, 1.0))
			pax_v.add_child(pl)
	var cap: Dictionary = ship.get("captain", {})
	_add_billet_row(uid, "CO", cap)
	var offs: Dictionary = ship.get("officers", {})
	for role in BuPersType.STATION_ROLES:
		_add_billet_row(uid, role, offs.get(role, {}) as Dictionary)

	# Ship's company (Crew) card
	var cp := PanelContainer.new()
	cp.add_theme_stylebox_override("panel", _card_style(Color(0.25, 0.65, 0.50, 0.8)))
	wardroom_box.add_child(cp)
	var cv := VBoxContainer.new()
	cp.add_child(cv)
	var cg := str(ship.get("crew_grade", "AVG"))
	var cpct := roundi(float(ship.get("crew_pct", 100.0)))
	var clbl := Label.new()
	clbl.text = "SHIP'S COMPANY: %s  (%d%% strength)" % [cg, cpct]
	clbl.add_theme_color_override("font_color", _grade_color(cg))
	cv.add_child(clbl)
	var cdesc := Label.new()
	cdesc.text = OfficerTraitsType.role_grade_effect("CREW", cg)
	cdesc.add_theme_font_size_override("font_size", 11)
	cdesc.add_theme_color_override("font_color", Color(0.75, 0.84, 0.92))
	cv.add_child(cdesc)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 8)
	cv.add_child(brow)
	var rep_btn := Button.new()
	rep_btn.text = "Replenish Crew to 100%"
	rep_btn.disabled = cpct >= 100
	rep_btn.pressed.connect(func() -> void:
		var res := BuPersType.train_or_replenish_crew(state, state.player_faction, uid, "replenish")
		changed.emit(str(res.get("msg", "")))
	)
	brow.add_child(rep_btn)
	var drill_btn := Button.new()
	drill_btn.text = "Drill Crew -> %s" % ("AVG (55 Cr)" if cg == "POOR" else ("VETERAN (115 Cr)" if cg == "AVG" else "MAX DRILL"))
	drill_btn.disabled = (cg == "VETERAN" or cg == "ELITE")
	drill_btn.pressed.connect(func() -> void:
		var res := BuPersType.train_or_replenish_crew(state, state.player_faction, uid, "drill")
		changed.emit(str(res.get("msg", "")))
	)
	brow.add_child(drill_btn)


func _add_billet_row(ship_uid: String, role: String, off: Dictionary) -> void:
	var pc := PanelContainer.new()
	var is_rare := str(off.get("character_id", "")) != ""
	pc.add_theme_stylebox_override("panel", _card_style(Color(0.95, 0.78, 0.30, 0.85) if is_rare else Color(0.22, 0.38, 0.54, 0.7)))
	wardroom_box.add_child(pc)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	pc.add_child(hb)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	var grade := str(off.get("grade", "AVG"))
	var cas := str(off.get("casualty", ""))
	var cas_txt := ""
	if cas == "wia":
		cas_txt = " [WIA %dmo]" % int(off.get("wia_months", 2))
	elif cas == "kia":
		cas_txt = " [KIA]"
	var rtag := " [%s]" % str(off.get("rarity", "Rare")) if is_rare else ""
	var l_top := Label.new()
	l_top.text = "%s: %s (%s)%s%s" % [role, str(off.get("name", "Vacant")), grade, rtag, cas_txt]
	l_top.add_theme_color_override("font_color", Color(1.0, 0.42, 0.42) if cas != "" else (_grade_color(grade) if not is_rare else Color(1.0, 0.88, 0.38)))
	vb.add_child(l_top)
	var detail_parts := PackedStringArray()
	if role == "CO":
		var pers := str(off.get("personality", "steady"))
		detail_parts.append("Personality: %s" % OfficerPersonalityType.display_name(pers))
		if is_rare:
			detail_parts.append("Perk: %s" % str(off.get("perk", "")))
			detail_parts.append("Drawback: %s" % str(off.get("drawback", "")))
	else:
		detail_parts.append(OfficerTraitsType.role_grade_effect(role, grade))
		for tid in (off.get("traits", []) as Array):
			var ti: Dictionary = OfficerTraitsType.trait_info(str(tid))
			if not ti.is_empty():
				detail_parts.append("Trait: %s (%s)" % [str(ti["name"]), str(ti["effect"])])
	var l_sub := Label.new()
	l_sub.text = "  ·  ".join(detail_parts)
	l_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_sub.add_theme_font_size_override("font_size", 11)
	l_sub.add_theme_color_override("font_color", Color(0.72, 0.82, 0.92))
	vb.add_child(l_sub)

	if not bool(off.get("acting", false)) and not off.is_empty():
		var rel_btn := Button.new()
		rel_btn.text = "Relieve"
		var cap_r := role
		rel_btn.pressed.connect(func() -> void:
			var res := BuPersType.unassign_officer(state, state.player_faction, ship_uid, cap_r)
			changed.emit(str(res.get("msg", "")))
		)
		hb.add_child(rel_btn)


func _refresh_reserve(bp: Dictionary) -> void:
	for ch in reserve_box.get_children():
		ch.queue_free()
	var pool: Array = bp["officer_pool"]
	if pool.is_empty():
		var e := Label.new()
		e.text = "No officers waiting in BuPers reserve. Recruit from the Academy desk below."
		e.add_theme_font_size_override("font_size", 11)
		e.add_theme_color_override("font_color", Color(0.62, 0.72, 0.82))
		reserve_box.add_child(e)
		return
	var sel_loc := BuPersType.find_ship_by_uid(state, state.player_faction, selected_ship_uid) if selected_ship_uid != "" else {}
	var sel_sys_id := str((sel_loc["fleet"] as Dictionary).get("system_id", "")) if not sel_loc.is_empty() else ""
	var cap_home := BuPersType.capital_of(state, state.player_faction)
	for item in pool:
		var o: Dictionary = item
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		reserve_box.add_child(hb)
		var is_rare := str(o.get("character_id", "")) != ""
		var cas := str(o.get("casualty", ""))
		var off_sid := str(o.get("location_sys_id", cap_home))
		if off_sid == "" or not state.systems.has(off_sid):
			off_sid = cap_home
		var off_sname := str((state.systems.get(off_sid, {}) as Dictionary).get("name", off_sid))
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var extra := ""
		if is_rare:
			extra = " [%s: %s]" % [str(o.get("rarity", "Rare")), str(o.get("perk", ""))]
		elif not (o.get("traits", []) as Array).is_empty():
			var ti: Dictionary = OfficerTraitsType.trait_info(str((o["traits"] as Array)[0]))
			extra = " [%s]" % str(ti.get("name", ""))
		if cas == "wia":
			extra += " (WIA %dmo)" % int(o.get("wia_months", 1))
		lbl.text = "[%s] %s (%s) @ %s%s" % [str(o["role"]), str(o["name"]), str(o["grade"]), off_sname, extra]
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38) if is_rare else _grade_color(str(o["grade"])))
		hb.add_child(lbl)
		var btn := Button.new()
		var needs_pax := (sel_sys_id != "" and off_sid != "" and off_sid != sel_sys_id)
		btn.text = "Assign (PAX)" if needs_pax else "Assign"
		btn.tooltip_text = "Dispatch aboard a fast Pegasus PAX transport from %s to the selected ship's system (escortable & interceptable!)." % off_sname if needs_pax else "Instant same-system transfer aboard the selected ship."
		btn.disabled = (selected_ship_uid == "" or cas != "")
		var cap_oid := str(o["id"])
		btn.pressed.connect(func() -> void:
			var res := BuPersType.assign_officer_to_ship(state, state.player_faction, cap_oid, selected_ship_uid)
			changed.emit(str(res.get("msg", "")))
		)
		hb.add_child(btn)


func _refresh_candidates(bp: Dictionary) -> void:
	for ch in cand_box.get_children():
		ch.queue_free()
	var cands: Array = bp["candidate_pool"]
	var treas := float((state.empires[state.player_faction] as Dictionary)["treasury"])
	if cands.is_empty():
		var e := Label.new()
		e.text = "Academy desk cleared. Click Refresh or wait for next annual Naval Academy graduation."
		e.add_theme_font_size_override("font_size", 11)
		cand_box.add_child(e)
		return
	for item in cands:
		var c: Dictionary = item
		var is_rare := str(c.get("character_id", "")) != ""
		var cost := int(c.get("hire_cost", 55))
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _card_style(Color(0.95, 0.78, 0.30, 0.85) if is_rare else Color(0.20, 0.35, 0.50, 0.65)))
		cand_box.add_child(pc)
		var hb := HBoxContainer.new()
		pc.add_child(hb)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(vb)
		var t1 := Label.new()
		t1.text = "[%s] %s (%s)%s — %d Cr/yr salary" % [
			str(c["role"]), str(c["name"]), str(c["grade"]),
			"  ★ %s CO" % str(c.get("rarity", "Rare")) if is_rare else "",
			int(c.get("salary", 8))]
		t1.add_theme_font_size_override("font_size", 12)
		t1.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38) if is_rare else _grade_color(str(c["grade"])))
		vb.add_child(t1)
		if is_rare:
			var t2 := Label.new()
			t2.text = "+ %s  |  - %s" % [str(c.get("perk", "")), str(c.get("drawback", ""))]
			t2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			t2.add_theme_font_size_override("font_size", 11)
			t2.add_theme_color_override("font_color", Color(0.84, 0.90, 0.96))
			vb.add_child(t2)
		elif not (c.get("traits", []) as Array).is_empty():
			var ti: Dictionary = OfficerTraitsType.trait_info(str((c["traits"] as Array)[0]))
			var t2 := Label.new()
			t2.text = "Trait: %s — %s" % [str(ti.get("name", "")), str(ti.get("effect", ""))]
			t2.add_theme_font_size_override("font_size", 11)
			t2.add_theme_color_override("font_color", Color(0.75, 0.86, 0.94))
			vb.add_child(t2)
		var hbtn := Button.new()
		hbtn.text = "Recruit (%d Cr)" % cost
		hbtn.disabled = treas < float(cost)
		var cap_cid := str(c["id"])
		hbtn.pressed.connect(func() -> void:
			var res := BuPersType.recruit_candidate(state, state.player_faction, cap_cid)
			changed.emit(str(res.get("msg", "")))
		)
		hb.add_child(hbtn)
