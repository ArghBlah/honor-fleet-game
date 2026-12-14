# Build 113 (Slice 5): Statecraft UI Panel — Inter-Empire Diplomacy, AI Inbox & Admiralty-to-Government Petitions.
class_name DiplomacyPanel
extends VBoxContainer

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const DiplomacyType = preload("res://scripts/strategic/diplomacy_system.gd")
const PoliticsType = preload("res://scripts/strategic/politics_system.gd")
const MinorPolitiesType = preload("res://scripts/strategic/minor_polities.gd")
const BudgetLedgerType = preload("res://scripts/strategic/budget_ledger.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

signal changed(msg: String)

var state: StrategicStateType
var _bound_state_id := 0
var _confirm_war_fid := ""
var _confirm_subjugate_sid := ""
var active_subtab := "major"

var major_tab_btn: Button
var polities_tab_btn: Button
var major_container: HBoxContainer
var polities_container: VBoxContainer
var polities_summary_lbl: Label
var polities_box: VBoxContainer
var inbox_scroll: ScrollContainer
var inbox_box: VBoxContainer
var empires_box: VBoxContainer
var gov_header_lbl: Label
var gov_status_lbl: Label
var rescind_acad_btn: Button
var petitions_box: VBoxContainer


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)


func _ready() -> void:
	_build_ui()


func _card_style(border: Color = Color(0.24, 0.48, 0.68, 0.72)) -> StyleBoxFlat:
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
	var sub_bar := HBoxContainer.new()
	sub_bar.add_theme_constant_override("separation", 8)
	add_child(sub_bar)
	major_tab_btn = Button.new()
	major_tab_btn.text = "Major Powers & Government"
	major_tab_btn.pressed.connect(func() -> void:
		active_subtab = "major"
		_update_subtab_vis()
		refresh(state)
	)
	sub_bar.add_child(major_tab_btn)
	polities_tab_btn = Button.new()
	polities_tab_btn.text = "Minor Polities (City-States)"
	polities_tab_btn.tooltip_text = "Court Grayson, Erewhon, Zanzibar, Alizon, Trevor's Star & Torch for unique Empire Boons and Patron Quests — or subjugate them by force."
	polities_tab_btn.pressed.connect(func() -> void:
		active_subtab = "polities"
		_update_subtab_vis()
		refresh(state)
	)
	sub_bar.add_child(polities_tab_btn)

	var cols := HBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	major_container = cols
	add_child(cols)

	# LEFT COLUMN: Foreign Relations, Treaties & Incoming AI Proposals
	var left_v := VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 8)
	cols.add_child(left_v)

	var inbox_panel := PanelContainer.new()
	inbox_panel.add_theme_stylebox_override("panel", _card_style(Color(1.0, 0.76, 0.34, 0.85)))
	left_v.add_child(inbox_panel)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 5)
	inbox_panel.add_child(iv)
	var il := Label.new()
	il.text = "INCOMING FOREIGN DISPATCHES & PROPOSALS"
	il.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	iv.add_child(il)
	inbox_scroll = ScrollContainer.new()
	inbox_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inbox_scroll.custom_minimum_size = Vector2(0.0, 32.0)
	inbox_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	iv.add_child(inbox_scroll)
	inbox_box = VBoxContainer.new()
	inbox_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inbox_box.add_theme_constant_override("separation", 4)
	inbox_scroll.add_child(inbox_box)

	var emp_panel := PanelContainer.new()
	emp_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	emp_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	emp_panel.add_theme_stylebox_override("panel", _card_style(Color(0.28, 0.58, 0.84, 0.78)))
	left_v.add_child(emp_panel)
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 6)
	emp_panel.add_child(ev)
	var el := Label.new()
	el.text = "INTER-EMPIRE DIPLOMACY — RELATIONS & TREATIES"
	el.add_theme_color_override("font_color", Color(0.58, 0.90, 1.0))
	ev.add_child(el)
	var esc := ScrollContainer.new()
	esc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ev.add_child(esc)
	empires_box = VBoxContainer.new()
	empires_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	empires_box.add_theme_constant_override("separation", 6)
	esc.add_child(empires_box)

	# RIGHT COLUMN: Internal Politics & Admiralty Petitions to Government
	var right_p := PanelContainer.new()
	right_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_p.add_theme_stylebox_override("panel", _card_style(Color(0.45, 0.78, 0.62, 0.80)))
	cols.add_child(right_p)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right_p.add_child(rv)

	gov_header_lbl = Label.new()
	gov_header_lbl.text = "INTERNAL POLITICS & GOVERNMENT PETITIONS"
	gov_header_lbl.add_theme_color_override("font_color", Color(0.52, 1.0, 0.74))
	rv.add_child(gov_header_lbl)

	var gstat_hb := HBoxContainer.new()
	gstat_hb.add_theme_constant_override("separation", 8)
	rv.add_child(gstat_hb)
	gov_status_lbl = Label.new()
	gov_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gov_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gov_status_lbl.add_theme_font_size_override("font_size", 12)
	gov_status_lbl.add_theme_color_override("font_color", Color(0.88, 0.95, 1.0))
	gstat_hb.add_child(gov_status_lbl)

	rescind_acad_btn = Button.new()
	rescind_acad_btn.text = "End Accelerated Academy"
	rescind_acad_btn.tooltip_text = "Voluntarily return the Naval Academy to peacetime standards (restores normal crew & officer quality)."
	rescind_acad_btn.visible = false
	rescind_acad_btn.pressed.connect(func() -> void:
		if state == null:
			return
		var res := PoliticsType.rescind_accelerated_academy(state, state.player_faction)
		changed.emit(str(res.get("msg", "")))
	)
	gstat_hb.add_child(rescind_acad_btn)

	rv.add_child(HSeparator.new())
	var psc := ScrollContainer.new()
	psc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(psc)
	petitions_box = VBoxContainer.new()
	petitions_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	petitions_box.add_theme_constant_override("separation", 6)
	psc.add_child(petitions_box)

	# Build 119: Minor Polities / City-States View
	polities_container = VBoxContainer.new()
	polities_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	polities_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	polities_container.add_theme_constant_override("separation", 8)
	polities_container.visible = false
	add_child(polities_container)

	polities_summary_lbl = Label.new()
	polities_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	polities_summary_lbl.add_theme_font_size_override("font_size", 12)
	polities_summary_lbl.add_theme_color_override("font_color", Color(0.68, 0.94, 1.0))
	polities_container.add_child(polities_summary_lbl)

	var mpsc := ScrollContainer.new()
	mpsc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mpsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mpsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	polities_container.add_child(mpsc)
	polities_box = VBoxContainer.new()
	polities_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	polities_box.add_theme_constant_override("separation", 8)
	mpsc.add_child(polities_box)
	_update_subtab_vis()


func _update_subtab_vis() -> void:
	if major_container != null:
		major_container.visible = (active_subtab != "polities")
	if polities_container != null:
		polities_container.visible = (active_subtab == "polities")
	if major_tab_btn != null:
		major_tab_btn.modulate = Color(0.55, 1.0, 0.80) if active_subtab != "polities" else Color(0.75, 0.82, 0.90)
	if polities_tab_btn != null:
		polities_tab_btn.modulate = Color(1.0, 0.88, 0.42) if active_subtab == "polities" else Color(0.75, 0.82, 0.90)


func open_polities_view(st: StrategicStateType) -> void:
	active_subtab = "polities"
	_update_subtab_vis()
	refresh(st)


func reset_for_state(st: StrategicStateType) -> void:
	state = st
	_bound_state_id = st.get_instance_id() if st != null else 0
	_confirm_war_fid = ""
	_confirm_subjugate_sid = ""
	active_subtab = "major"
	_update_subtab_vis()


func refresh(st: StrategicStateType) -> void:
	if st != null:
		var inst_id := st.get_instance_id()
		if _bound_state_id != 0 and inst_id != _bound_state_id:
			_confirm_war_fid = ""
		_bound_state_id = inst_id
	else:
		_bound_state_id = 0
		_confirm_war_fid = ""
	state = st
	if state == null or empires_box == null:
		return
	var pf := state.player_faction
	var emp: Dictionary = state.empires[pf]
	if _confirm_war_fid != "" and (not state.empires.has(_confirm_war_fid) or DiplomacyType.get_treaty(state, pf, _confirm_war_fid) == "war"):
		_confirm_war_fid = ""

	# 1. Incoming Diplomatic Inbox
	for ch in inbox_box.get_children():
		ch.queue_free()
	var inbox_arr: Array = state.diplomatic_inbox
	if inbox_scroll != null:
		var sc_f := GameSettingsType.text_scale()
		inbox_scroll.custom_minimum_size = Vector2(0.0, roundf(32.0 * sc_f)) if inbox_arr.is_empty() else Vector2(0.0, clampf(roundf(165.0 * sc_f), 140.0, 230.0))
	if inbox_arr.is_empty():
		var none_l := Label.new()
		none_l.text = "No pending foreign proposals or border ultimata."
		none_l.add_theme_font_size_override("font_size", 11)
		none_l.add_theme_color_override("font_color", Color(0.68, 0.78, 0.88))
		inbox_box.add_child(none_l)
	else:
		for item in (state.diplomatic_inbox as Array):
			var prop: Dictionary = item
			var pc := PanelContainer.new()
			pc.add_theme_stylebox_override("panel", _card_style(Color(1.0, 0.68, 0.30, 0.90)))
			inbox_box.add_child(pc)
			var vb := VBoxContainer.new()
			vb.add_theme_constant_override("separation", 4)
			pc.add_child(vb)
			var tl := Label.new()
			tl.text = str(prop["title"])
			tl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
			vb.add_child(tl)
			var bl := Label.new()
			bl.text = str(prop["body"])
			bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			bl.add_theme_font_size_override("font_size", 11)
			vb.add_child(bl)
			var bhb := HBoxContainer.new()
			bhb.add_theme_constant_override("separation", 8)
			vb.add_child(bhb)
			var cap_pid := str(prop["id"])
			var acc_b := Button.new()
			acc_b.text = "Accept"
			acc_b.modulate = Color(0.45, 1.0, 0.72)
			acc_b.pressed.connect(func() -> void:
				var res := DiplomacyType.respond_to_proposal(state, cap_pid, true)
				changed.emit(str(res.get("msg", "")))
			)
			bhb.add_child(acc_b)
			var rej_b := Button.new()
			rej_b.text = "Reject"
			rej_b.modulate = Color(1.0, 0.52, 0.45)
			rej_b.pressed.connect(func() -> void:
				var res := DiplomacyType.respond_to_proposal(state, cap_pid, false)
				changed.emit(str(res.get("msg", "")))
			)
			bhb.add_child(rej_b)

	# 2. Rival Empire Cards
	for ch in empires_box.get_children():
		ch.queue_free()
	for other in state.PLAYABLE_FACTIONS:
		var fid := str(other)
		if fid == pf or not state.empires.has(fid):
			continue
		var r_emp: Dictionary = state.empires[fid]
		var rel := DiplomacyType.get_relation(state, pf, fid)
		var tr_s := DiplomacyType.get_treaty(state, pf, fid)
		var tr_lbl := str(DiplomacyType.TREATY_LABELS.get(tr_s, tr_s.capitalize()))
		var tr_rem := DiplomacyType.truce_remaining_days(state, pf, fid)
		var fcol := StrategicStateType.faction_color(fid)
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _card_style(Color(1.0, 0.36, 0.32, 0.88) if tr_s == "war" else Color(fcol.r, fcol.g, fcol.b, 0.65)))
		empires_box.add_child(pc)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 5)
		pc.add_child(vb)

		var hdr := HBoxContainer.new()
		vb.add_child(hdr)
		var nl := Label.new()
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.text = "%s (%s)" % [str(r_emp["name"]), str(r_emp["short"])]
		nl.add_theme_color_override("font_color", fcol)
		hdr.add_child(nl)
		var st_l := Label.new()
		var tr_extra := " (%dd)" % ceili(tr_rem) if (tr_s == "truce" and tr_rem > 0.5) else ""
		var sp_active := DiplomacyType.has_sensor_pact(state, pf, fid)
		var sp_tag := "  ·  [SENSOR PACT]" if sp_active else ""
		st_l.text = "%s%s%s  ·  Relations: %+d" % [tr_lbl, tr_extra, sp_tag, rel]
		st_l.add_theme_color_override("font_color", Color(1.0, 0.42, 0.38) if tr_s == "war" else (Color(0.45, 1.0, 0.72) if rel >= 15 else Color(0.95, 0.85, 0.48)))
		hdr.add_child(st_l)

		var act_hb := HBoxContainer.new()
		act_hb.add_theme_constant_override("separation", 5)
		vb.add_child(act_hb)
		var cap_fid := fid
		var pend_env := DiplomacyType.pending_envoy_for(state, pf, fid)
		var env_busy := not pend_env.is_empty()
		if env_busy:
			var elbl := Label.new()
			elbl.text = "ENVOY IN TALKS: %s (%dd remaining)" % [str(pend_env["label"]), ceili(maxf(0.1, float(pend_env["days_left"])))]
			elbl.add_theme_font_size_override("font_size", 11)
			elbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
			vb.add_child(elbl)
		if tr_s == "war":
			var pbtn := Button.new()
			pbtn.text = "Propose Peace (~%dd)" % int(DiplomacyType.ENVOY_DAYS["peace"])
			pbtn.disabled = env_busy
			pbtn.tooltip_text = "Dispatch an armistice envoy for a 6-month Peace Truce (~35 days transit & negotiations)."
			pbtn.pressed.connect(func() -> void:
				var res := DiplomacyType.propose_peace(state, state.player_faction, cap_fid)
				changed.emit(str(res.get("msg", "")))
			)
			act_hb.add_child(pbtn)
		else:
			if tr_s != "trade":
				var tbtn := Button.new()
				tbtn.text = "Trade Pact (~%dd)" % int(DiplomacyType.ENVOY_DAYS["trade"])
				tbtn.disabled = env_busy
				tbtn.tooltip_text = "Send trade envoys to negotiate a mutual Trade Pact (+12% monthly trade income; ~28 days; requires Relations >= +10)."
				tbtn.pressed.connect(func() -> void:
					var res := DiplomacyType.propose_trade_pact(state, state.player_faction, cap_fid)
					changed.emit(str(res.get("msg", "")))
				)
				act_hb.add_child(tbtn)
			if tr_s != "nap" and tr_s != "trade":
				var nbtn := Button.new()
				nbtn.text = "NAP (~%dd)" % int(DiplomacyType.ENVOY_DAYS["nap"])
				nbtn.disabled = env_busy
				nbtn.tooltip_text = "Send envoys to negotiate a Non-Aggression Pact (+15 Relations; ~18 days; requires Relations >= -10)."
				nbtn.pressed.connect(func() -> void:
					var res := DiplomacyType.propose_nap(state, state.player_faction, cap_fid)
					changed.emit(str(res.get("msg", "")))
				)
				act_hb.add_child(nbtn)
			if not sp_active:
				var sbtn := Button.new()
				sbtn.text = "Sensor Pact (~%dd)" % int(DiplomacyType.ENVOY_DAYS["sensor_pact"])
				sbtn.disabled = env_busy
				sbtn.tooltip_text = "Negotiate a mutual Sensor & Traffic Sharing Pact to see each other's star-system traffic through Fog of War (~14 days; requires Relations >= +15, or +5 with NAP/Trade)."
				sbtn.pressed.connect(func() -> void:
					var res := DiplomacyType.propose_sensor_pact(state, state.player_faction, cap_fid)
					changed.emit(str(res.get("msg", "")))
				)
				act_hb.add_child(sbtn)
			var dbtn := Button.new()
			dbtn.text = "Threat (~%dd)" % int(DiplomacyType.ENVOY_DAYS["threat"])
			dbtn.disabled = env_busy
			dbtn.tooltip_text = "Dispatch a border ultimatum leveraging naval superiority to extract Credit concessions (~10 days; -22 Relations; risks war!)."
			dbtn.pressed.connect(func() -> void:
				var res := DiplomacyType.issue_threat_demand(state, state.player_faction, cap_fid)
				changed.emit(str(res.get("msg", "")))
			)
			act_hb.add_child(dbtn)
			var w_chk := DiplomacyType.can_declare_war(state, pf, fid)
			var w_ok := bool(w_chk["ok"])
			var is_confirming := (w_ok and _confirm_war_fid == fid)
			var wbtn := Button.new()
			wbtn.text = "Confirm War?" if is_confirming else "Declare War"
			wbtn.modulate = Color(1.0, 0.24, 0.20) if is_confirming else Color(1.0, 0.45, 0.40)
			wbtn.disabled = not w_ok
			wbtn.tooltip_text = ("Click again to formally DECLARE WAR on %s!" % str(r_emp["name"])) if is_confirming else str(w_chk["msg"])
			wbtn.pressed.connect(func() -> void:
				if _confirm_war_fid != cap_fid:
					_confirm_war_fid = cap_fid
					refresh(state)
					return
				_confirm_war_fid = ""
				var res := DiplomacyType.declare_war(state, state.player_faction, cap_fid)
				changed.emit(str(res.get("msg", "")))
			)
			act_hb.add_child(wbtn)

	# 3. Internal Politics & Government Petitions
	var pol := PoliticsType.ensure_empire_politics(state, pf)
	var gov_n := PoliticsType.gov_body_name(pf)
	var appr := float(emp.get("approval", 60.0))
	var mult := BudgetLedgerType.approval_multiplier(appr)
	var war_gate_txt := "OFFENSIVE WAR AUTHORIZED" if appr >= DiplomacyType.WAR_APPROVAL_MIN else "OFFENSIVE WAR BLOCKED (<35% Approval)"
	var acad_txt := "ACCELERATED WARTIME (6-Mo Grads · Greener Crews)" if bool(pol["accelerated_academy"]) else "Standard Peacetime (Annual Grads)"
	var sub_txt := " · Trade Act (+20%%, %d mo left)" % int(pol["trade_subsidy_months"]) if int(pol["trade_subsidy_months"]) > 0 else ""
	gov_header_lbl.text = "INTERNAL POLITICS — %s" % gov_n.to_upper()
	gov_status_lbl.text = "Gov Approval: %d%% (Budget %.2fx)  ·  %s\nNaval Academy: %s%s" % [
		roundi(appr), mult, war_gate_txt, acad_txt, sub_txt]
	rescind_acad_btn.visible = bool(pol["accelerated_academy"])

	for ch in petitions_box.get_children():
		ch.queue_free()
	for pet_id in PoliticsType.PETITION_ORDER:
		var pid := str(pet_id)
		var pdef: Dictionary = PoliticsType.PETITION_DEFS[pid]
		var est := PoliticsType.estimate_petition_odds(state, pf, pid)
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _card_style(Color(0.36, 0.68, 0.56, 0.78) if bool(est["ok"]) else Color(0.26, 0.34, 0.44, 0.60)))
		petitions_box.add_child(pc)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		pc.add_child(vb)
		var hl := Label.new()
		hl.text = str(pdef["label"])
		hl.add_theme_color_override("font_color", Color(0.68, 1.0, 0.82))
		vb.add_child(hl)
		var dl := Label.new()
		dl.text = str(pdef["desc"])
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 11)
		dl.add_theme_color_override("font_color", Color(0.80, 0.88, 0.96))
		vb.add_child(dl)
		var fhb := HBoxContainer.new()
		fhb.add_theme_constant_override("separation", 8)
		vb.add_child(fhb)
		var ol := Label.new()
		ol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ol.add_theme_font_size_override("font_size", 11)
		var delib_d := roundi(float(pdef.get("deliberation_days", 25.0)))
		var is_debating := str(est["reason"]).begins_with("Under debate")
		if bool(est["ok"]):
			ol.text = "Est. %s Approval: %d%% · Debate Time: ~%dd (%s)" % [gov_n, int(est["chance"]), delib_d, str(est["reason"])]
			ol.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
		elif is_debating:
			ol.text = "IN DEBATE: %s (%d%% est. approval)" % [str(est["reason"]), int(est["chance"])]
			ol.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
		else:
			ol.text = str(est["reason"])
			ol.add_theme_color_override("font_color", Color(0.76, 0.64, 0.62))
		fhb.add_child(ol)
		var sbtn := Button.new()
		sbtn.text = "In Debate..." if is_debating else "Petition (~%dd)" % delib_d
		sbtn.disabled = not bool(est["ok"])
		var cap_pet := pid
		sbtn.pressed.connect(func() -> void:
			_confirm_war_fid = ""
			var res := PoliticsType.submit_petition(state, state.player_faction, cap_pet)
			changed.emit(str(res.get("msg", "")))
		)
		fhb.add_child(sbtn)
	_refresh_minor_polities(pf)
	GameSettingsType.apply_scale_to_tree(self)


func _refresh_minor_polities(pf: String) -> void:
	if polities_box == null or state == null:
		return
	var boons := MinorPolitiesType.boons_for(state, pf)
	var allies: Array = boons.get("ally_names", [])
	var friends: Array = boons.get("friendly_names", [])
	var a_txt := ", ".join(PackedStringArray(allies)) if not allies.is_empty() else "None yet"
	var f_txt := ", ".join(PackedStringArray(friends)) if not friends.is_empty() else "None"
	if polities_summary_lbl != null:
		polities_summary_lbl.text = "ACTIVE ALLIES (100 Inf — Full Boon + Docking): %s   |   FRIENDLY (50+ Inf — Half Boon): %s" % [a_txt, f_txt]
	if polities_tab_btn != null:
		polities_tab_btn.text = "Minor Polities (%d Allies)" % allies.size() if not allies.is_empty() else "Minor Polities (6)"
	for ch in polities_box.get_children():
		ch.queue_free()
	for sid_raw in MinorPolitiesType.POLITY_ORDER:
		var sid := str(sid_raw)
		var pdef: Dictionary = MinorPolitiesType.POLITY_DEFS[sid]
		var mp: Dictionary = MinorPolitiesType.get_polity(state, sid)
		if mp.is_empty():
			continue
		var sys_d: Dictionary = state.systems.get(sid, {})
		var status_s := str(mp.get("status", "independent"))
		var patron := str(mp.get("patron_faction", ""))
		var my_inf := MinorPolitiesType.get_influence(state, pf, sid)
		var is_ally := (status_s == "independent" and patron == pf)
		var is_hostile := MinorPolitiesType.is_subjugation_hostile(state, pf, sid)
		var border_c := Color(0.45, 1.0, 0.72, 0.90) if is_ally else (Color(1.0, 0.38, 0.34, 0.88) if is_hostile else (Color(0.50, 0.56, 0.64, 0.65) if status_s == "conquered" else Color(0.32, 0.68, 0.92, 0.78)))
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _card_style(border_c))
		polities_box.add_child(pc)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 5)
		pc.add_child(vb)

		var top_h := HBoxContainer.new()
		top_h.add_theme_constant_override("separation", 8)
		vb.add_child(top_h)
		var name_l := Label.new()
		var st_badge := "[CONQUERED by %s]" % str((StrategicStateType.FACTION_DEFS.get(str(sys_d.get("owner", "")), {}) as Dictionary).get("short", "?")) if status_s == "conquered" else ("[ALLY — OUR PATRONAGE]" if is_ally else ("[PATRON: %s]" % str((StrategicStateType.FACTION_DEFS.get(patron, {}) as Dictionary).get("short", patron)) if patron != "" else ("[AT WAR]" if is_hostile else "[INDEPENDENT]")))
		name_l.text = "%s (%s)  %s" % [str(pdef["name"]), str(sys_d.get("name", sid)), st_badge]
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.add_theme_color_override("font_color", Color(0.45, 1.0, 0.72) if is_ally else (Color(1.0, 0.45, 0.38) if is_hostile else Color(0.92, 0.96, 1.0)))
		top_h.add_child(name_l)
		if status_s == "independent":
			# Show leading rival influence if any
			var lead_riv := ""
			var lead_v := 0.0
			var inf_map: Dictionary = mp.get("influence", {})
			for rf in StrategicStateType.PLAYABLE_FACTIONS:
				var rf_s := str(rf)
				if rf_s != pf and float(inf_map.get(rf_s, 0.0)) > lead_v:
					lead_v = float(inf_map.get(rf_s, 0.0))
					lead_riv = str((StrategicStateType.FACTION_DEFS.get(rf_s, {}) as Dictionary).get("short", rf_s))
			var inf_l := Label.new()
			inf_l.text = "Influence: %d / 100%s" % [roundi(my_inf), ("  (Rival %s: %d)" % [lead_riv, roundi(lead_v)]) if lead_v >= 10.0 else ""]
			inf_l.add_theme_font_size_override("font_size", 11)
			inf_l.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
			top_h.add_child(inf_l)

		var pb := ProgressBar.new()
		pb.min_value = 0.0
		pb.max_value = 100.0
		pb.value = my_inf if status_s == "independent" else 0.0
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0.0, 8.0)
		pb.modulate = Color(0.45, 1.0, 0.72) if is_ally else Color(0.42, 0.85, 1.0)
		vb.add_child(pb)

		var boon_l := Label.new()
		if status_s == "conquered":
			boon_l.text = "Subjugated by force — Patron Boon permanently lost (star system yields direct Credits/Missiles/Spares to its conqueror)."
			boon_l.add_theme_color_override("font_color", Color(0.70, 0.72, 0.78))
		else:
			boon_l.text = "Ally Boon (100 Inf): %s  |  Friendly (50 Inf): %s" % [str(pdef["ally_summary"]), str(pdef["friendly_summary"])]
			boon_l.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
		boon_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		boon_l.add_theme_font_size_override("font_size", 11)
		vb.add_child(boon_l)

		if status_s == "independent":
			var q: Dictionary = mp.get("active_quest", {})
			if not q.is_empty():
				var ql := Label.new()
				var q_rem := ceili(maxf(0.0, float(q.get("expires_day", 0.0)) - float(state.day_float)))
				var q_prog := ""
				if str(q.get("kind", "")) == "patrol_orbit":
					q_prog = " (%.0f / %.0fd patrolled)" % [float(q.get("progress", 0.0)), float(q.get("need_amt", 15))]
				ql.text = "PATRON QUEST (+%d Inf · %dd left): %s — %s%s" % [int(q.get("reward_inf", 35)), q_rem, str(q.get("title", "")), str(q.get("desc", "")), q_prog]
				ql.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				ql.add_theme_font_size_override("font_size", 11)
				ql.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
				vb.add_child(ql)
			var act_h := HBoxContainer.new()
			act_h.add_theme_constant_override("separation", 6)
			vb.add_child(act_h)
			var cap_sid := sid
			var env_cd := MinorPolitiesType.envoy_cooldown_left(state, pf, sid)
			var env_btn := Button.new()
			env_btn.text = "Envoy (%dd cd)" % ceili(env_cd) if env_cd > 0.5 else "Send Envoy (80Cr · +14 Inf)"
			env_btn.disabled = is_hostile or env_cd > 0.5
			env_btn.pressed.connect(func() -> void:
				_confirm_subjugate_sid = ""
				var res := MinorPolitiesType.send_envoy(state, state.player_faction, cap_sid)
				changed.emit(str(res.get("msg", "")))
			)
			act_h.add_child(env_btn)
			var aid_cd := MinorPolitiesType.aid_cooldown_left(state, pf, sid)
			var aid_cr_btn := Button.new()
			aid_cr_btn.text = "Aid (%dd cd)" % ceili(aid_cd) if aid_cd > 0.5 else "Grant 150Cr (+22 Inf)"
			aid_cr_btn.disabled = is_hostile or aid_cd > 0.5
			aid_cr_btn.pressed.connect(func() -> void:
				_confirm_subjugate_sid = ""
				var res := MinorPolitiesType.send_aid(state, state.player_faction, cap_sid, "credits")
				changed.emit(str(res.get("msg", "")))
			)
			act_h.add_child(aid_cr_btn)
			var aid_sp_btn := Button.new()
			aid_sp_btn.text = "Send 50 Spr (+22 Inf)"
			aid_sp_btn.disabled = is_hostile or aid_cd > 0.5
			aid_sp_btn.pressed.connect(func() -> void:
				_confirm_subjugate_sid = ""
				var res := MinorPolitiesType.send_aid(state, state.player_faction, cap_sid, "spares")
				changed.emit(str(res.get("msg", "")))
			)
			act_h.add_child(aid_sp_btn)
			var qk := str(q.get("kind", ""))
			if (qk == "deliver_spares" or qk == "deliver_missiles") and not is_hostile:
				var del_btn := Button.new()
				del_btn.text = "Fulfill Quest (+%d Inf)" % int(q.get("reward_inf", 35))
				del_btn.modulate = Color(0.45, 1.0, 0.72)
				del_btn.pressed.connect(func() -> void:
					_confirm_subjugate_sid = ""
					var res := MinorPolitiesType.fulfill_delivery_quest(state, state.player_faction, cap_sid)
					changed.emit(str(res.get("msg", "")))
				)
				act_h.add_child(del_btn)
			if not is_hostile:
				var sub_btn := Button.new()
				var armed := (_confirm_subjugate_sid == sid)
				sub_btn.text = "Confirm Subjugation?" if armed else "Subjugate (War)"
				sub_btn.modulate = Color(1.0, 0.34, 0.30) if armed else Color(1.0, 0.60, 0.50)
				sub_btn.tooltip_text = "Declare subjugation war (-8%% Gov Approval, -20 major empire relations, forfeits Patron Boon). Defeat their Home Guard Squadron and launch an Orbital Siege to seize direct control!"
				sub_btn.pressed.connect(func() -> void:
					if _confirm_subjugate_sid != cap_sid:
						_confirm_subjugate_sid = cap_sid
						refresh(state)
						return
					_confirm_subjugate_sid = ""
					var res := MinorPolitiesType.declare_subjugation(state, state.player_faction, cap_sid)
					changed.emit(str(res.get("msg", "")))
				)
				act_h.add_child(sub_btn)
