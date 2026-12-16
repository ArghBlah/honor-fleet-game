# Build 113 (Slice 5): Statecraft UI Panel — Inter-Empire Diplomacy, AI Inbox & Admiralty-to-Government Petitions.
class_name DiplomacyPanel
extends VBoxContainer

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const DiplomacyType = preload("res://scripts/strategic/diplomacy_system.gd")
const PoliticsType = preload("res://scripts/strategic/politics_system.gd")
const MinorPolitiesType = preload("res://scripts/strategic/minor_polities.gd")
const BudgetLedgerType = preload("res://scripts/strategic/budget_ledger.gd")
const DomesticFactionsType = preload("res://scripts/strategic/domestic_factions.gd")
const SpotlightChronicleType = preload("res://scripts/strategic/spotlight_chronicle.gd")


class _LeanTugBar extends Control:
	var score: float = 0.0  # -100 (Old Guard) .. 0 (Balanced) .. +100 (Reformers)

	func _init(sc: float = 0.0) -> void:
		score = clampf(sc, -100.0, 100.0)
		custom_minimum_size = Vector2(0.0, 14.0)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 20.0 or h < 4.0:
			return
		var bar_h := 6.0
		var bar_y := (h - bar_h) * 0.5
		var mid_x := w * 0.5
		draw_rect(Rect2(0.0, bar_y, w, bar_h), Color(0.09, 0.14, 0.22, 0.92), true)
		draw_rect(Rect2(0.0, bar_y, w, bar_h), Color(0.28, 0.42, 0.58, 0.55), false, 1.0)
		var frac := clampf(score / 100.0, -1.0, 1.0)
		if absf(frac) > 0.02:
			var fill_w := absf(frac) * (w * 0.5 - 2.0)
			if frac < 0.0:
				draw_rect(Rect2(mid_x - fill_w, bar_y + 1.0, fill_w, bar_h - 2.0), Color(0.96, 0.72, 0.30, 0.92), true)
			else:
				draw_rect(Rect2(mid_x, bar_y + 1.0, fill_w, bar_h - 2.0), Color(0.38, 0.90, 1.0, 0.92), true)
		for t_frac in [-0.90, -0.70, -0.35, 0.35, 0.70, 0.90]:
			var tx := mid_x + float(t_frac) * (w * 0.5 - 2.0)
			var t_col := Color(1.0, 0.82, 0.34, 0.55) if absf(float(t_frac)) >= 0.89 else Color(0.75, 0.85, 0.95, 0.38)
			draw_line(Vector2(tx, bar_y - 1.0), Vector2(tx, bar_y + bar_h + 1.0), t_col, 1.0)
		draw_line(Vector2(mid_x, 1.0), Vector2(mid_x, h - 1.0), Color(0.88, 0.94, 1.0, 0.85), 1.5)
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const PortraitFrameType = preload("res://scripts/ui/portrait_frame.gd")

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
	# Build 147 (Admiralty Chronicle Slice A): 4 Domestic Blocs + Admiralty Mandates
	var df: Dictionary = DomesticFactionsType.ensure_empire_factions(state, pf)
	var blocs: Dictionary = df.get("blocs", {})
	var adm_lean_sc := float(df.get("admiralty_lean_score", 0.0))
	var dir_cd := DomesticFactionsType.directive_cooldown_left(state, pf)
	var dir_cr := float(emp.get("treasury", 0.0))
	var dir_ready := (dir_cd <= 0.5 and dir_cr >= DomesticFactionsType.DIRECTIVE_COST_CR)
	var df_hdr := Label.new()
	if dir_cd > 0.5:
		df_hdr.text = "DOMESTIC COALITION BLOCS  ·  Policy Directive: %dd cd" % ceili(dir_cd)
	elif dir_cr < DomesticFactionsType.DIRECTIVE_COST_CR:
		df_hdr.text = "DOMESTIC COALITION BLOCS  ·  Policy Directive: need %d Cr" % roundi(DomesticFactionsType.DIRECTIVE_COST_CR)
	else:
		df_hdr.text = "DOMESTIC COALITION BLOCS  ·  Policy Directive: READY (%d Cr · click ◀/▶)" % roundi(DomesticFactionsType.DIRECTIVE_COST_CR)
	df_hdr.add_theme_font_size_override("font_size", 11)
	df_hdr.add_theme_color_override("font_color", Color(0.58, 0.92, 1.0))
	petitions_box.add_child(df_hdr)
	for bid_raw in DomesticFactionsType.BLOC_ORDER:
		var bid := str(bid_raw)
		var b: Dictionary = blocs.get(bid, {})
		if b.is_empty():
			continue
		var loy := float(b.get("loyalty", 60.0))
		var wt := roundi(float(b.get("weight", 0.25)) * 100.0)
		var c_act := bool(b.get("crack_active", false))
		var c_days := ceili(maxf(0.0, float(b.get("crack_days_left", 0.0))))
		var fuse_d := float(b.get("crack_fuse_days", 0.0))
		var rally_d := ceili(maxf(0.0, float(b.get("rally_shield_days", 0.0))))
		var b_col := Color(1.0, 0.42, 0.36) if c_act else (Color(1.0, 0.78, 0.34) if fuse_d > 0.5 else (Color(0.45, 0.96, 0.72) if loy >= 65.0 else Color(0.76, 0.86, 0.96)))
		var bcard := PanelContainer.new()
		bcard.add_theme_stylebox_override("panel", _card_style(Color(b_col.r, b_col.g, b_col.b, 0.72)))
		petitions_box.add_child(bcard)
		var b_row := HBoxContainer.new()
		b_row.add_theme_constant_override("separation", 8)
		bcard.add_child(b_row)
		var bp_frame := PortraitFrameType.new()
		var b_disp := str(b.get("name", bid.capitalize()))
		bp_frame.configure(str(b.get("portrait_id", DomesticFactionsType.BLOC_PORTRAITS.get(bid, ""))), pf, b_disp, b_col, Vector2(36.0, 45.0), c_act, false, false, bid)
		var b_axis: Dictionary = DomesticFactionsType.BLOC_LEAN_AXES.get(bid, {})
		var b_lsc := float(b.get("lean_score", adm_lean_sc if bid == "admiralty" else 0.0))
		var b_doc: Dictionary = DomesticFactionsType.bloc_doctrine_info(bid, b_lsc)
		var b_stats: Array = [
			{"text": "Active Doctrine (%s): %s" % [str(b_doc.get("tier_tag", "Neutral")), str(b_doc.get("title", "Drifting"))], "color": Color(0.58, 0.90, 1.0)},
			{"text": str(b_doc.get("summary", "")), "color": Color(0.84, 0.92, 0.98)},
		]
		if not b_axis.is_empty():
			b_stats.append({"text": "Axis: %s (-100)  <->  %s (+100) · Current: %+d" % [str(b_axis.get("left", "Left")), str(b_axis.get("right", "Right")), roundi(b_lsc)], "color": Color(0.76, 0.84, 0.92)})
		if c_act:
			b_stats.append({"text": "CRACK ACTIVE (%dd): %s" % [c_days, str(DomesticFactionsType.CRACK_EFFECT_LABELS.get(bid, "Unrest"))], "color": Color(1.0, 0.45, 0.38)})
		bp_frame.set_dossier({
			"title": b_disp,
			"subtitle": "Domestic Political Bloc · %d%% Cabinet Weight" % wt,
			"meta": "Loyalty: %d%%" % roundi(loy),
			"portrait_caption": "CRACK ACTIVE" if c_act else ("LOYALTY %d%%" % roundi(loy)),
			"stats": b_stats,
		})
		b_row.add_child(bp_frame)
		var bvb := VBoxContainer.new()
		bvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bvb.add_theme_constant_override("separation", 3)
		b_row.add_child(bvb)
		var bhb := HBoxContainer.new()
		bhb.add_theme_constant_override("separation", 6)
		bvb.add_child(bhb)
		var bnl := Label.new()
		bnl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bnl.text = "%s (%d%% wt)" % [str(b.get("name", bid.capitalize())), wt]
		bnl.add_theme_font_size_override("font_size", 11)
		bnl.add_theme_color_override("font_color", b_col)
		bhb.add_child(bnl)
		var bstat := Label.new()
		bstat.add_theme_font_size_override("font_size", 11)
		if c_act:
			bstat.text = "%d%%  ·  CRACK (%dd): %s" % [roundi(loy), c_days, str(DomesticFactionsType.CRACK_EFFECT_LABELS.get(bid, "Unrest"))]
			bstat.add_theme_color_override("font_color", Color(1.0, 0.45, 0.38))
		elif fuse_d > 0.5:
			var f_rem := maxi(1, ceili(75.0 - fuse_d))
			bstat.text = "%d%%  ·  CRACK FUSE: %dd" % [roundi(loy), f_rem]
			bstat.add_theme_color_override("font_color", Color(1.0, 0.82, 0.36))
		elif rally_d > 0:
			bstat.text = "%d%%  ·  RALLY SHIELD (%dd)" % [roundi(loy), rally_d]
			bstat.add_theme_color_override("font_color", Color(0.52, 0.96, 0.84))
		else:
			bstat.text = "%d%%" % roundi(loy)
			bstat.add_theme_color_override("font_color", b_col)
		bhb.add_child(bstat)
		var bpb := ProgressBar.new()
		bpb.min_value = 0.0
		bpb.max_value = 100.0
		bpb.value = loy
		bpb.show_percentage = false
		bpb.custom_minimum_size = Vector2(0.0, 6.0)
		bpb.modulate = b_col
		bvb.add_child(bpb)
		var axis: Dictionary = DomesticFactionsType.BLOC_LEAN_AXES.get(bid, {})
		if not axis.is_empty():
			var b_lean_sc := float(b.get("lean_score", adm_lean_sc if bid == "admiralty" else 0.0))
			var l_wing := str(axis.get("left", "Left"))
			var r_wing := str(axis.get("right", "Right"))
			var l_tag := str(axis.get("left_tag", ""))
			var r_tag := str(axis.get("right_tag", ""))
			var wing_now := r_wing if b_lean_sc >= 20.0 else (l_wing if b_lean_sc <= -20.0 else "Balanced")
			var doc_info: Dictionary = DomesticFactionsType.bloc_doctrine_info(bid, b_lean_sc)
			var doc_tier := str(doc_info.get("tier_tag", "Neutral"))
			var doc_title := str(doc_info.get("title", "Drifting"))
			var doc_sum := str(doc_info.get("summary", ""))
			var cap_bid := bid
			var lhb := HBoxContainer.new()
			lhb.add_theme_constant_override("separation", 4)
			bvb.add_child(lhb)
			var dir_status := ("Cooldown: %dd remaining" % ceili(dir_cd)) if dir_cd > 0.5 else (("Requires %d Cr" % roundi(DomesticFactionsType.DIRECTIVE_COST_CR)) if dir_cr < DomesticFactionsType.DIRECTIVE_COST_CR else "Ready")
			var left_btn := Button.new()
			left_btn.flat = true
			left_btn.text = ("◀ %s (%s)" % [l_wing, l_tag]) if l_tag != "" else ("◀ %s" % l_wing)
			left_btn.disabled = not dir_ready
			left_btn.add_theme_font_size_override("font_size", 10)
			var l_col := Color(0.96, 0.76, 0.38) if b_lean_sc < -10.0 else Color(0.66, 0.76, 0.86)
			left_btn.add_theme_color_override("font_color", l_col)
			left_btn.add_theme_color_override("font_disabled_color", Color(l_col.r, l_col.g, l_col.b, 0.65))
			left_btn.tooltip_text = "Annual Policy Directive (%d Cr · 360d shared cooldown)\nNudge %s %.0f toward %s (-2%% loyalty friction).\nStatus: %s\n\n%s" % [
				roundi(DomesticFactionsType.DIRECTIVE_COST_CR), str(b.get("name", bid.capitalize())), -DomesticFactionsType.DIRECTIVE_SHIFT, l_wing, dir_status, DomesticFactionsType.wing_ladder_tooltip(bid, false)]
			left_btn.pressed.connect(func() -> void:
				var dres: Dictionary = DomesticFactionsType.issue_policy_directive(state, state.player_faction, cap_bid, -1)
				changed.emit(str(dres.get("msg", "")))
				refresh(state)
			)
			lhb.add_child(left_btn)
			var tug := _LeanTugBar.new(b_lean_sc)
			tug.tooltip_text = "%s Internal Pressure: %s (%+.0f)\nActive Doctrine: [%s · %s] %s\nThresholds: Consensus -24..+24 | T1 ±35 | T2 ±70 | APEX ±90\nLeft (-100): %s  |  Right (+100): %s\n%s" % [
				str(b.get("name", bid.capitalize())), wing_now, b_lean_sc, doc_tier, doc_title, doc_sum, l_wing, r_wing, str(axis.get("desc", ""))]
			lhb.add_child(tug)
			var right_btn := Button.new()
			right_btn.flat = true
			right_btn.text = ("(%s) %s ▶" % [r_tag, r_wing]) if r_tag != "" else ("%s ▶" % r_wing)
			right_btn.disabled = not dir_ready
			right_btn.add_theme_font_size_override("font_size", 10)
			var r_col := Color(0.45, 0.92, 1.0) if b_lean_sc > 10.0 else Color(0.66, 0.76, 0.86)
			right_btn.add_theme_color_override("font_color", r_col)
			right_btn.add_theme_color_override("font_disabled_color", Color(r_col.r, r_col.g, r_col.b, 0.65))
			right_btn.tooltip_text = "Annual Policy Directive (%d Cr · 360d shared cooldown)\nNudge %s %+.0f toward %s (-2%% loyalty friction).\nStatus: %s\n\n%s" % [
				roundi(DomesticFactionsType.DIRECTIVE_COST_CR), str(b.get("name", bid.capitalize())), DomesticFactionsType.DIRECTIVE_SHIFT, r_wing, dir_status, DomesticFactionsType.wing_ladder_tooltip(bid, true)]
			right_btn.pressed.connect(func() -> void:
				var dres: Dictionary = DomesticFactionsType.issue_policy_directive(state, state.player_faction, cap_bid, 1)
				changed.emit(str(dres.get("msg", "")))
				refresh(state)
			)
			lhb.add_child(right_btn)
			var doc_l := Label.new()
			doc_l.text = "[%s · %s] %s" % [doc_tier, doc_title, doc_sum]
			doc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			doc_l.add_theme_font_size_override("font_size", 10)
			var d_col := Color(1.0, 0.82, 0.34) if doc_tier == "APEX" else (Color(0.45, 0.96, 0.72) if doc_tier == "Consensus" else ((Color(0.96, 0.76, 0.38) if b_lean_sc < 0.0 else Color(0.48, 0.90, 1.0)) if (doc_tier == "T1" or doc_tier == "T2") else Color(0.64, 0.72, 0.82)))
			doc_l.add_theme_color_override("font_color", d_col)
			bvb.add_child(doc_l)
	petitions_box.add_child(HSeparator.new())
	# Build 149 (Slice B): Active WAC Political Inquiry (max 1 at a time)
	var ch_d: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var inqs_arr: Array = ch_d.get("inquiries", [])
	if not inqs_arr.is_empty():
		var inq: Dictionary = inqs_arr[0]
		var inq_id := str(inq.get("id", ""))
		var icard := PanelContainer.new()
		icard.add_theme_stylebox_override("panel", _card_style(Color(0.98, 0.74, 0.34, 0.88)))
		petitions_box.add_child(icard)
		var ivb := VBoxContainer.new()
		ivb.add_theme_constant_override("separation", 4)
		icard.add_child(ivb)
		var ihdr := Label.new()
		ihdr.text = "★ POLITICAL INQUIRY: %s  (%dd left)" % [str(inq.get("title", "Inquiry")), ceili(maxf(0.0, float(inq.get("days_left", 0.0))))]
		ihdr.add_theme_font_size_override("font_size", 11)
		ihdr.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
		ivb.add_child(ihdr)
		var iwant := Label.new()
		iwant.text = "%s  %s" % [str(inq.get("want", "")), str(inq.get("obstacle", ""))]
		iwant.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		iwant.add_theme_font_size_override("font_size", 10)
		iwant.add_theme_color_override("font_color", Color(0.84, 0.90, 0.96))
		ivb.add_child(iwant)
		var ibrow := HBoxContainer.new()
		ibrow.add_theme_constant_override("separation", 4)
		ivb.add_child(ibrow)
		var cap_iid := inq_id
		for c_def in [
			{"k": "back", "lbl": str(inq.get("back_label", "Back Officer")), "tip": str(inq.get("back_desc", "")), "col": Color(0.45, 1.0, 0.72)},
			{"k": "hearing", "lbl": str(inq.get("hearing_label", "Formal Hearing (45Cr)")), "tip": str(inq.get("hearing_desc", "")), "col": Color(0.55, 0.88, 1.0)},
			{"k": "yield", "lbl": str(inq.get("yield_label", "Yield")), "tip": str(inq.get("yield_desc", "")), "col": Color(1.0, 0.74, 0.42)},
		]:
			var ib := Button.new()
			ib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ib.clip_text = true
			ib.text = str(c_def["lbl"])
			ib.tooltip_text = str(c_def["tip"])
			ib.add_theme_color_override("font_color", c_def["col"] as Color)
			var cap_ck := str(c_def["k"])
			ib.pressed.connect(func() -> void:
				var ires := SpotlightChronicleType.resolve_inquiry(state, cap_iid, cap_ck)
				changed.emit(str(ires.get("msg", "")))
				refresh(state)
			)
			ibrow.add_child(ib)
		petitions_box.add_child(HSeparator.new())
	var mand_arr: Array = df.get("mandates", [])
	var m_hdr := Label.new()
	m_hdr.text = "ADMIRALTY MANDATES (%d / 2 ACTIVE)" % mand_arr.size()
	m_hdr.add_theme_font_size_override("font_size", 11)
	m_hdr.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	petitions_box.add_child(m_hdr)
	if mand_arr.is_empty():
		var nm_l := Label.new()
		nm_l.text = "No active Admiralty Mandates — watch for quarterly political directives triggered by trade lanes, frontier claims, or border tensions."
		nm_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm_l.add_theme_font_size_override("font_size", 11)
		nm_l.add_theme_color_override("font_color", Color(0.68, 0.78, 0.88))
		petitions_box.add_child(nm_l)
	else:
		for m_item in mand_arr:
			if typeof(m_item) != TYPE_DICTIONARY:
				continue
			var md: Dictionary = m_item
			var mid := str(md.get("id", ""))
			var mstat := str(md.get("status", "offered"))
			var m_rem := maxi(1, ceili(float(md.get("expires_day", 0.0)) - float(state.day_float)))
			var mc := PanelContainer.new()
			mc.add_theme_stylebox_override("panel", _card_style(Color(0.45, 0.92, 0.72, 0.85) if mstat == "accepted" else Color(1.0, 0.76, 0.34, 0.88)))
			petitions_box.add_child(mc)
			var mvb := VBoxContainer.new()
			mvb.add_theme_constant_override("separation", 4)
			mc.add_child(mvb)
			var mtl := Label.new()
			var mb_name := str((blocs.get(str(md.get("bloc_id", "")), {}) as Dictionary).get("name", "Council"))
			mtl.text = "%s  [%s · %dd left]" % [str(md.get("title", "Mandate")), mb_name, m_rem]
			mtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			mtl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.78) if mstat == "accepted" else Color(1.0, 0.88, 0.45))
			mvb.add_child(mtl)
			var mrl := Label.new()
			mrl.text = str(md.get("reason", ""))
			mrl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			mrl.add_theme_font_size_override("font_size", 11)
			mrl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.96))
			mvb.add_child(mrl)
			if mstat == "accepted":
				var prog_l := Label.new()
				prog_l.text = "ACTIVE MANDATE: %.0f / %.0fd completed  ·  Deadline: %dd left (-5%% if missed)  (%s)" % [float(md.get("progress_days", 0.0)), float(md.get("need_days", 30.0)), m_rem, str(md.get("comply_desc", ""))]
				prog_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				prog_l.add_theme_font_size_override("font_size", 11)
				prog_l.add_theme_color_override("font_color", Color(0.52, 0.96, 0.84))
				mvb.add_child(prog_l)
			else:
				var m_hb := HBoxContainer.new()
				m_hb.add_theme_constant_override("separation", 6)
				mvb.add_child(m_hb)
				var cap_mid := mid
				var c_btn := Button.new()
				c_btn.text = "Comply"
				c_btn.modulate = Color(0.45, 1.0, 0.72)
				c_btn.tooltip_text = "%s\nDeadline: %d days remaining. If accepted and not completed before the deadline, the Mandate lapses (-5%% %s loyalty; ignoring an unaccepted Mandate costs -3%%)." % [
					str(md.get("comply_desc", "Accept the mandate and fulfill it with naval forces.")), m_rem, mb_name]
				c_btn.pressed.connect(func() -> void:
					var res := DomesticFactionsType.respond_to_mandate(state, state.player_faction, cap_mid, "comply")
					changed.emit(str(res.get("msg", "")))
				)
				m_hb.add_child(c_btn)
				var i_btn := Button.new()
				i_btn.text = "Improvise (%dCr/%dSpr)" % [roundi(float(md.get("improvise_cr", 80.0))), int(md.get("improvise_spares", 15))]
				i_btn.modulate = Color(0.55, 0.90, 1.0)
				i_btn.tooltip_text = str(md.get("improvise_desc", "Resolve using auxiliary LACs, Q-ships, or ONI assets."))
				i_btn.pressed.connect(func() -> void:
					var res := DomesticFactionsType.respond_to_mandate(state, state.player_faction, cap_mid, "improvise")
					changed.emit(str(res.get("msg", "")))
				)
				m_hb.add_child(i_btn)
				var p_btn := Button.new()
				p_btn.text = "Push Back"
				p_btn.modulate = Color(1.0, 0.56, 0.45)
				p_btn.tooltip_text = "Decline the political directive (preserves fleet freedom at the cost of sponsoring bloc loyalty)."
				p_btn.pressed.connect(func() -> void:
					var res := DomesticFactionsType.respond_to_mandate(state, state.player_faction, cap_mid, "push_back")
					changed.emit(str(res.get("msg", "")))
				)
				m_hb.add_child(p_btn)
	petitions_box.add_child(HSeparator.new())
	var p_hdr := Label.new()
	p_hdr.text = "ADMIRALTY PETITIONS TO GOVERNMENT"
	p_hdr.add_theme_font_size_override("font_size", 11)
	p_hdr.add_theme_color_override("font_color", Color(0.52, 1.0, 0.74))
	petitions_box.add_child(p_hdr)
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
		var p_row := HBoxContainer.new()
		p_row.add_theme_constant_override("separation", 8)
		pc.add_child(p_row)
		var mp_frame := PortraitFrameType.new()
		mp_frame.configure(str(pdef.get("portrait_id", "")), "", str(pdef.get("short", sid)), border_c, Vector2(40.0, 50.0), is_hostile, is_ally, false, sid)
		var mp_stats: Array = []
		if status_s == "conquered":
			mp_stats.append({"text": "Subjugated by force — Patron Boons permanently lost.", "color": Color(1.0, 0.56, 0.48)})
		else:
			mp_stats.append({"text": "Ally Boon (100 Inf): %s" % str(pdef.get("ally_summary", "")), "color": Color(0.45, 1.0, 0.72)})
			mp_stats.append({"text": "Friendly Boon (50 Inf): %s" % str(pdef.get("friendly_summary", "")), "color": Color(0.76, 0.90, 1.0)})
		var mp_q: Dictionary = mp.get("active_quest", {})
		if status_s == "independent" and not mp_q.is_empty():
			mp_stats.append({"text": "Active Request: %s — %s" % [str(mp_q.get("title", "")), str(mp_q.get("desc", ""))], "color": Color(1.0, 0.88, 0.45)})
		mp_frame.set_dossier({
			"title": str(pdef.get("name", sid)),
			"subtitle": "Minor Star Polity · %s" % str(sys_d.get("name", sid)),
			"meta": "Status: %s · Our Influence: %d / 100" % [status_s.capitalize(), roundi(my_inf)],
			"portrait_caption": "ALLY" if is_ally else ("HOSTILE" if is_hostile else status_s.to_upper()),
			"stats": mp_stats,
		})
		p_row.add_child(mp_frame)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 5)
		p_row.add_child(vb)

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
