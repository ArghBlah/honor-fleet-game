# Build 113 (Slice 5): Statecraft UI Panel — Inter-Empire Diplomacy, AI Inbox & Admiralty-to-Government Petitions.
class_name DiplomacyPanel
extends VBoxContainer

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const DiplomacyType = preload("res://scripts/strategic/diplomacy_system.gd")
const PoliticsType = preload("res://scripts/strategic/politics_system.gd")
const BudgetLedgerType = preload("res://scripts/strategic/budget_ledger.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

signal changed(msg: String)

var state: StrategicStateType
var _bound_state_id := 0
var _confirm_war_fid := ""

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
	var cols := HBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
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


func reset_for_state(st: StrategicStateType) -> void:
	state = st
	_bound_state_id = st.get_instance_id() if st != null else 0
	_confirm_war_fid = ""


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
		st_l.text = "%s%s  ·  Relations: %+d" % [tr_lbl, tr_extra, rel]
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
	GameSettingsType.apply_scale_to_tree(self)
