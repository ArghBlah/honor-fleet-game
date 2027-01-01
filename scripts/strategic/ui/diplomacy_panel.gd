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
const CicPagedListType = preload("res://scripts/ui/cic_paged_list.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const OniType = preload("res://scripts/strategic/oni_system.gd")
const SolarianCrisisType = preload("res://scripts/strategic/solarian_crisis.gd")
const UiAudioType = preload("res://scripts/audio/ui_audio.gd")

static var _lc_cache: Script = null


static func _logistics_convoys_cached() -> Script:
	if _lc_cache == null:
		_lc_cache = load("res://scripts/strategic/logistics_convoys.gd") as Script
	return _lc_cache


class _LeanTugBar extends Control:
	var score: float = 0.0  # -100 (Old Guard) .. 0 (Balanced) .. +100 (Reformers)
	var preview_shift: float = 0.0

	func _init(sc: float = 0.0) -> void:
		score = clampf(sc, -100.0, 100.0)
		custom_minimum_size = Vector2(0.0, 22.0)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func set_preview_shift(delta: float) -> void:
		if not is_equal_approx(preview_shift, delta):
			preview_shift = delta
			queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 20.0 or h < 4.0:
			return
		var bar_h: float = 11.0
		var bar_y: float = (h - bar_h) * 0.5
		var mid_x: float = w * 0.5
		var half_w: float = w * 0.5 - 2.0
		draw_rect(Rect2(0.0, bar_y, w, bar_h), Color(0.09, 0.14, 0.22, 0.92), true)
		draw_rect(Rect2(0.0, bar_y, w, bar_h), Color(0.28, 0.42, 0.58, 0.55), false, 1.0)
		var frac: float = clampf(score / 100.0, -1.0, 1.0)
		if absf(frac) > 0.02:
			var fill_w: float = absf(frac) * half_w
			if frac < 0.0:
				draw_rect(Rect2(mid_x - fill_w, bar_y + 1.0, fill_w, bar_h - 2.0), Color(0.96, 0.72, 0.30, 0.92), true)
			else:
				draw_rect(Rect2(mid_x, bar_y + 1.0, fill_w, bar_h - 2.0), Color(0.38, 0.90, 1.0, 0.92), true)
		if absf(preview_shift) > 0.1:
			var target_sc: float = clampf(score + preview_shift, -100.0, 100.0)
			var x_cur: float = mid_x + frac * half_w
			var x_tgt: float = mid_x + clampf(target_sc / 100.0, -1.0, 1.0) * half_w
			var p_x0: float = minf(x_cur, x_tgt)
			var p_w: float = absf(x_tgt - x_cur)
			var p_fill: Color = Color(1.0, 0.84, 0.32, 0.48) if preview_shift < 0.0 else Color(0.42, 0.94, 1.0, 0.48)
			var p_edge: Color = Color(1.0, 0.88, 0.45, 0.95) if preview_shift < 0.0 else Color(0.55, 0.98, 1.0, 0.95)
			if p_w > 0.5:
				draw_rect(Rect2(p_x0, bar_y + 1.0, p_w, bar_h - 2.0), p_fill, true)
				draw_rect(Rect2(p_x0, bar_y + 1.0, p_w, bar_h - 2.0), p_edge, false, 1.0)
			draw_line(Vector2(x_tgt, bar_y - 2.0), Vector2(x_tgt, bar_y + bar_h + 2.0), p_edge, 1.5)
		for t_frac in [-0.90, -0.70, -0.35, 0.35, 0.70, 0.90]:
			var tx: float = mid_x + float(t_frac) * half_w
			var t_col: Color = Color(1.0, 0.82, 0.34, 0.55) if absf(float(t_frac)) >= 0.89 else Color(0.75, 0.85, 0.95, 0.38)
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
var solarian_tab_btn: Button
var major_container: HBoxContainer
var polities_container: VBoxContainer
var solarian_container: HBoxContainer
var solarian_left_box: VBoxContainer
var solarian_right_box: VBoxContainer
var polities_summary_lbl: Label
var polities_pager: CicPagedListType
var polities_box: Container
var inbox_pager: CicPagedListType
var inbox_box: VBoxContainer
var empires_pager: CicPagedListType
var empires_box: VBoxContainer
var gov_header_lbl: Label
var gov_pills_row: HBoxContainer
var cabinet_bar: CicWidgetsType.CabinetBar
var rescind_acad_btn: Button
var _politics_view := "blocs"
var blocs_view_btn: Button
var mandates_view_btn: Button
var blocs_container: VBoxContainer
var blocs_hdr_lbl: Label
var blocs_grid: GridContainer
var mandates_container: VBoxContainer
var mandates_hdr_lbl: Label
var petitions_pager: CicPagedListType
var petitions_box: VBoxContainer


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 6)


func _ready() -> void:
	_build_ui()


func _card_style(border: Color = Color(0.24, 0.48, 0.68, 0.72), is_hero: bool = false, pad_y: float = -1.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.042, 0.066, 0.118, 0.96) if is_hero else Color(0.03, 0.05, 0.09, 0.92)
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 12.0 if is_hero else 8.0
	sb.content_margin_right = 12.0 if is_hero else 8.0
	var py: float = pad_y if pad_y >= 0.0 else (10.0 if is_hero else 6.0)
	sb.content_margin_top = py
	sb.content_margin_bottom = py
	return sb


func _build_ui() -> void:
	var sub_bar := HBoxContainer.new()
	sub_bar.add_theme_constant_override("separation", 8)
	add_child(sub_bar)
	major_tab_btn = Button.new()
	major_tab_btn.text = "Major Powers & Government"
	major_tab_btn.custom_minimum_size = Vector2(0.0, 28.0)
	major_tab_btn.add_theme_font_size_override("font_size", 12)
	major_tab_btn.pressed.connect(func() -> void:
		UiAudioType.play_cue("tab_switch")
		active_subtab = "major"
		_update_subtab_vis()
		refresh(state)
	)
	sub_bar.add_child(major_tab_btn)
	polities_tab_btn = Button.new()
	polities_tab_btn.text = "Minor Polities (City-States)"
	polities_tab_btn.custom_minimum_size = Vector2(0.0, 28.0)
	polities_tab_btn.add_theme_font_size_override("font_size", 12)
	polities_tab_btn.tooltip_text = "Court Grayson, Erewhon, Zanzibar, Alizon, Trevor's Star & Torch for unique Empire Boons and Patron Quests — or subjugate them by force."
	polities_tab_btn.pressed.connect(func() -> void:
		UiAudioType.play_cue("tab_switch")
		active_subtab = "polities"
		_update_subtab_vis()
		refresh(state)
	)
	sub_bar.add_child(polities_tab_btn)
	solarian_tab_btn = Button.new()
	solarian_tab_btn.text = "Solarian League & Grand Alliance"
	solarian_tab_btn.custom_minimum_size = Vector2(0.0, 28.0)
	solarian_tab_btn.add_theme_font_size_override("font_size", 12)
	solarian_tab_btn.tooltip_text = "Track Solarian League OFS escalation, Talbott Cluster annexation plebiscite, and 1919/1921 PD Grand Alliance coalition diplomacy."
	solarian_tab_btn.pressed.connect(func() -> void:
		UiAudioType.play_cue("tab_switch")
		active_subtab = "solarian"
		_update_subtab_vis()
		refresh(state)
	)
	sub_bar.add_child(solarian_tab_btn)

	var cols := HBoxContainer.new()
	cols.clip_contents = true
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 8)
	major_container = cols
	add_child(cols)

	# LEFT COLUMN: Foreign Relations, Treaties & Incoming AI Proposals
	var left_v := VBoxContainer.new()
	left_v.clip_contents = true
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 6)
	cols.add_child(left_v)

	var inbox_panel := PanelContainer.new()
	inbox_panel.add_theme_stylebox_override("panel", _card_style(Color(1.0, 0.76, 0.34, 0.85), false, 4.0))
	left_v.add_child(inbox_panel)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 3)
	inbox_panel.add_child(iv)
	var ihdr := HBoxContainer.new()
	ihdr.add_theme_constant_override("separation", 6)
	iv.add_child(ihdr)
	var il := Label.new()
	il.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	il.text = "INCOMING FOREIGN DISPATCHES & PROPOSALS"
	il.add_theme_font_size_override("font_size", 12)
	il.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	CicThemeType.apply_bold(il)
	ihdr.add_child(il)
	inbox_pager = CicPagedListType.new(1, 1, 3)
	inbox_pager.size_flags_vertical = Control.SIZE_FILL
	inbox_pager.content_box.size_flags_vertical = Control.SIZE_FILL
	inbox_pager.attach_pager_to(ihdr)
	iv.add_child(inbox_pager)
	inbox_box = inbox_pager.content_box as VBoxContainer

	var emp_panel := PanelContainer.new()
	emp_panel.clip_contents = true
	emp_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	emp_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	emp_panel.add_theme_stylebox_override("panel", _card_style(Color(0.28, 0.58, 0.84, 0.78), false, 5.0))
	left_v.add_child(emp_panel)
	var ev := VBoxContainer.new()
	ev.clip_contents = true
	ev.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ev.add_theme_constant_override("separation", 4)
	emp_panel.add_child(ev)
	var ehdr := HBoxContainer.new()
	ehdr.add_theme_constant_override("separation", 6)
	ev.add_child(ehdr)
	var el := Label.new()
	el.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	el.text = "INTER-EMPIRE DIPLOMACY — RELATIONS & TREATIES"
	el.add_theme_font_size_override("font_size", 12)
	el.add_theme_color_override("font_color", Color(0.58, 0.90, 1.0))
	CicThemeType.apply_bold(el)
	ehdr.add_child(el)
	empires_pager = CicPagedListType.new(3, 1, 4)
	empires_pager.attach_pager_to(ehdr)
	ev.add_child(empires_pager)
	empires_box = empires_pager.content_box as VBoxContainer

	# RIGHT COLUMN: Internal Politics & Admiralty Petitions to Government
	var right_p := PanelContainer.new()
	right_p.clip_contents = true
	right_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_p.add_theme_stylebox_override("panel", _card_style(Color(0.45, 0.78, 0.62, 0.80), false, 5.0))
	cols.add_child(right_p)
	var rv := VBoxContainer.new()
	rv.clip_contents = true
	rv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 5)
	right_p.add_child(rv)

	gov_header_lbl = Label.new()
	gov_header_lbl.text = "INTERNAL POLITICS & GOVERNMENT PETITIONS"
	gov_header_lbl.add_theme_font_size_override("font_size", 12)
	gov_header_lbl.add_theme_color_override("font_color", Color(0.52, 1.0, 0.74))
	CicThemeType.apply_bold(gov_header_lbl)
	rv.add_child(gov_header_lbl)

	gov_pills_row = HBoxContainer.new()
	gov_pills_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gov_pills_row.add_theme_constant_override("separation", 5)
	rv.add_child(gov_pills_row)

	rescind_acad_btn = Button.new()
	rescind_acad_btn.text = "End Accelerated Academy"
	rescind_acad_btn.custom_minimum_size = Vector2(0.0, 24.0)
	rescind_acad_btn.add_theme_font_size_override("font_size", 11)
	rescind_acad_btn.tooltip_text = "Voluntarily return the Naval Academy to peacetime standards (restores normal crew & officer quality)."
	rescind_acad_btn.visible = false
	rescind_acad_btn.pressed.connect(func() -> void:
		if state == null:
			return
		var res := PoliticsType.rescind_accelerated_academy(state, state.player_faction)
		changed.emit(str(res.get("msg", "")))
	)
	gov_pills_row.add_child(rescind_acad_btn)

	cabinet_bar = CicWidgetsType.CabinetBar.new()
	cabinet_bar.custom_minimum_size = Vector2(200.0, 14.0)
	rv.add_child(cabinet_bar)

	var pol_toggle_hb := HBoxContainer.new()
	pol_toggle_hb.add_theme_constant_override("separation", 6)
	rv.add_child(pol_toggle_hb)
	blocs_view_btn = Button.new()
	blocs_view_btn.text = "Coalition Blocs (2×2)"
	blocs_view_btn.custom_minimum_size = Vector2(0.0, 26.0)
	blocs_view_btn.add_theme_font_size_override("font_size", 12)
	blocs_view_btn.tooltip_text = "Inspect the 4 Domestic Coalition Blocs, internal faction leans, doctrines & Policy Directives."
	blocs_view_btn.pressed.connect(func() -> void:
		UiAudioType.play_cue("tab_switch")
		_politics_view = "blocs"
		_update_politics_subview()
	)
	pol_toggle_hb.add_child(blocs_view_btn)
	mandates_view_btn = Button.new()
	mandates_view_btn.text = "Mandates & Petitions"
	mandates_view_btn.custom_minimum_size = Vector2(0.0, 26.0)
	mandates_view_btn.add_theme_font_size_override("font_size", 12)
	mandates_view_btn.tooltip_text = "Review active WAC Political Inquiries, Admiralty Mandates & Admiralty Petitions to Government."
	mandates_view_btn.pressed.connect(func() -> void:
		UiAudioType.play_cue("tab_switch")
		_politics_view = "mandates"
		_update_politics_subview()
	)
	pol_toggle_hb.add_child(mandates_view_btn)

	blocs_container = VBoxContainer.new()
	blocs_container.clip_contents = true
	blocs_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	blocs_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	blocs_container.add_theme_constant_override("separation", 4)
	rv.add_child(blocs_container)
	blocs_hdr_lbl = Label.new()
	blocs_hdr_lbl.add_theme_font_size_override("font_size", 11)
	blocs_hdr_lbl.add_theme_color_override("font_color", Color(0.58, 0.92, 1.0))
	blocs_container.add_child(blocs_hdr_lbl)
	blocs_grid = GridContainer.new()
	blocs_grid.columns = 2
	blocs_grid.add_theme_constant_override("h_separation", 6)
	blocs_grid.add_theme_constant_override("v_separation", 5)
	blocs_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	blocs_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	blocs_container.add_child(blocs_grid)

	mandates_container = VBoxContainer.new()
	mandates_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mandates_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mandates_container.add_theme_constant_override("separation", 6)
	mandates_container.visible = false
	rv.add_child(mandates_container)
	var mhdr := HBoxContainer.new()
	mhdr.add_theme_constant_override("separation", 6)
	mandates_container.add_child(mhdr)
	mandates_hdr_lbl = Label.new()
	mandates_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mandates_hdr_lbl.text = "INQUIRIES, MANDATES & GOVERNMENT PETITIONS"
	mandates_hdr_lbl.add_theme_font_size_override("font_size", 11)
	mandates_hdr_lbl.add_theme_color_override("font_color", Color(0.52, 1.0, 0.74))
	mhdr.add_child(mandates_hdr_lbl)
	petitions_pager = CicPagedListType.new(5, 1, 5)
	petitions_pager.attach_pager_to(mhdr)
	mandates_container.add_child(petitions_pager)
	petitions_box = petitions_pager.content_box as VBoxContainer

	# Build 119: Minor Polities / City-States View
	polities_container = VBoxContainer.new()
	polities_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	polities_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	polities_container.add_theme_constant_override("separation", 8)
	polities_container.visible = false
	add_child(polities_container)

	var mp_hdr := HBoxContainer.new()
	mp_hdr.add_theme_constant_override("separation", 8)
	polities_container.add_child(mp_hdr)
	polities_summary_lbl = Label.new()
	polities_summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	polities_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	polities_summary_lbl.add_theme_font_size_override("font_size", 12)
	polities_summary_lbl.add_theme_color_override("font_color", Color(0.68, 0.94, 1.0))
	mp_hdr.add_child(polities_summary_lbl)

	polities_pager = CicPagedListType.new(6, 2, 8)
	polities_pager.attach_pager_to(mp_hdr)
	polities_container.add_child(polities_pager)
	polities_box = polities_pager.content_box as Container

	# Build 307: Solarian League OFS Escalation, Talbott Crisis & Grand Alliance Sub-Tab (no-scroll 2-column)
	solarian_container = HBoxContainer.new()
	solarian_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	solarian_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	solarian_container.add_theme_constant_override("separation", 10)
	solarian_container.visible = false
	add_child(solarian_container)

	solarian_left_box = VBoxContainer.new()
	solarian_left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	solarian_left_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	solarian_left_box.add_theme_constant_override("separation", 8)
	solarian_container.add_child(solarian_left_box)

	solarian_right_box = VBoxContainer.new()
	solarian_right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	solarian_right_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	solarian_right_box.add_theme_constant_override("separation", 8)
	solarian_container.add_child(solarian_right_box)

	_update_politics_subview()
	_update_subtab_vis()


func _update_subtab_vis() -> void:
	if major_container != null:
		major_container.visible = (active_subtab == "major")
	if polities_container != null:
		polities_container.visible = (active_subtab == "polities")
	if solarian_container != null:
		solarian_container.visible = (active_subtab == "solarian")
	if major_tab_btn != null:
		major_tab_btn.modulate = Color(0.55, 1.0, 0.80) if active_subtab == "major" else Color(0.75, 0.82, 0.90)
	if polities_tab_btn != null:
		polities_tab_btn.modulate = Color(1.0, 0.88, 0.42) if active_subtab == "polities" else Color(0.75, 0.82, 0.90)
	if solarian_tab_btn != null:
		solarian_tab_btn.modulate = Color(1.0, 0.62, 0.36) if active_subtab == "solarian" else Color(0.75, 0.82, 0.90)


func open_polities_view(st: StrategicStateType) -> void:
	active_subtab = "polities"
	_update_subtab_vis()
	refresh(st)


func _update_politics_subview() -> void:
	if blocs_container != null:
		blocs_container.visible = (_politics_view != "mandates")
	if mandates_container != null:
		mandates_container.visible = (_politics_view == "mandates")
	if blocs_view_btn != null:
		blocs_view_btn.modulate = Color(0.58, 0.96, 1.0) if _politics_view != "mandates" else Color(0.75, 0.82, 0.90)
	if mandates_view_btn != null:
		var has_attn := mandates_view_btn.text.contains("(")
		if _politics_view == "mandates":
			mandates_view_btn.modulate = Color(1.0, 0.88, 0.44) if has_attn else Color(0.55, 1.0, 0.80)
		else:
			mandates_view_btn.modulate = Color(1.0, 0.84, 0.36) if has_attn else Color(0.75, 0.82, 0.90)


func reset_for_state(st: StrategicStateType) -> void:
	state = st
	_bound_state_id = st.get_instance_id() if st != null else 0
	_confirm_war_fid = ""
	_confirm_subjugate_sid = ""
	active_subtab = "major"
	_politics_view = "blocs"
	_update_politics_subview()
	_update_subtab_vis()
	if inbox_pager != null:
		inbox_pager.reset_page()
	if empires_pager != null:
		empires_pager.reset_page()
	if petitions_pager != null:
		petitions_pager.reset_page()
	if polities_pager != null:
		polities_pager.reset_page()


static func _apply_gov_rec_style(btn: Button, gov: Dictionary, base_label: String, base_tip: String) -> void:
	var sc: int = int(gov.get("score", 50))
	var ok: bool = bool(gov.get("approved", true))
	btn.text = "Rec: %s [%d%%]" % [base_label, sc]
	btn.modulate = Color(0.76, 1.0, 0.84) if ok else Color(1.0, 0.78, 0.56)
	var reasons: Array = gov.get("reasons", [])
	var lines := PackedStringArray()
	lines.append("Admiralty Recommendation → Government Decision")
	lines.append(str(gov.get("summary", "")))
	for r in reasons:
		lines.append("  • %s" % str(r))
	if not ok:
		lines.append("How to swing Cabinet: raise Admiralty Standing, fulfill Mandates, or use Coalition Policy Directives.")
	lines.append("")
	lines.append(base_tip)
	btn.tooltip_text = "\n".join(lines)


func refresh(st: StrategicStateType) -> void:
	if st != null:
		var inst_id := st.get_instance_id()
		if _bound_state_id != 0 and inst_id != _bound_state_id:
			_confirm_war_fid = ""
			_confirm_subjugate_sid = ""
		_bound_state_id = inst_id
	else:
		_bound_state_id = 0
		_confirm_war_fid = ""
		_confirm_subjugate_sid = ""
	state = st
	if state == null or empires_box == null:
		return
	var pf := state.player_faction
	var emp: Dictionary = state.empires[pf]
	if _confirm_war_fid != "" and (not state.empires.has(_confirm_war_fid) or DiplomacyType.get_treaty(state, pf, _confirm_war_fid) == "war"):
		_confirm_war_fid = ""

	if polities_tab_btn != null:
		var p_boons: Dictionary = MinorPolitiesType.boons_for(state, pf)
		var p_allies: Array = p_boons.get("ally_names", [])
		polities_tab_btn.text = "Minor Polities (%d Allies)" % p_allies.size() if not p_allies.is_empty() else "Minor Polities (6)"
	if solarian_tab_btn != null:
		var ofs_t: int = SolarianCrisisType.get_tier(state)
		var ofs_p: int = int(round(SolarianCrisisType.get_pressure(state)))
		var ga_n: int = SolarianCrisisType.grand_alliance_members(state).size()
		solarian_tab_btn.text = "Solarian League (T%d · %d%% | GA %d)" % [ofs_t, ofs_p, ga_n]
	if active_subtab == "polities":
		_refresh_minor_polities(pf)
		GameSettingsType.apply_scale_to_tree(self)
		return
	if active_subtab == "solarian":
		_refresh_solarian_view(pf)
		GameSettingsType.apply_scale_to_tree(self)
		return

	# 1. Incoming Diplomatic Inbox
	CicWidgetsType.clear_children(inbox_box)
	var inbox_arr: Array = state.diplomatic_inbox
	if inbox_arr.is_empty():
		var none_l := Label.new()
		none_l.text = "No pending foreign proposals or border ultimata."
		none_l.add_theme_font_size_override("font_size", 11)
		none_l.add_theme_color_override("font_color", Color(0.68, 0.78, 0.88))
		inbox_box.add_child(none_l)
	else:
		for item in (state.diplomatic_inbox as Array):
			var prop: Dictionary = item
			var p_kind: String = str(prop.get("kind", ""))
			var is_ofs := (p_kind == "ofs_ultimatum")
			var is_motion := (p_kind == "bloc_war_motion")
			var is_border := (p_kind == "border_demand")
			var pc := PanelContainer.new()
			var p_bcol: Color = Color(1.0, 0.78, 0.28, 0.92) if is_motion else Color(1.0, 0.68, 0.30, 0.90)
			pc.add_theme_stylebox_override("panel", _card_style(p_bcol, false, 4.0))
			inbox_box.add_child(pc)
			var vb := VBoxContainer.new()
			vb.add_theme_constant_override("separation", 3)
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
			acc_b.text = "Pay Indemnity" if is_ofs else ("Endorse Motion" if is_motion else ("Concede" if is_border else "Accept"))
			acc_b.custom_minimum_size = Vector2(0.0, 26.0)
			acc_b.add_theme_font_size_override("font_size", 11)
			acc_b.modulate = Color(1.0, 0.74, 0.34) if is_motion else Color(0.45, 1.0, 0.72)
			acc_b.pressed.connect(func() -> void:
				var res := DiplomacyType.respond_to_proposal(state, cap_pid, true)
				changed.emit(str(res.get("msg", "")))
			)
			bhb.add_child(acc_b)
			var rej_b := Button.new()
			rej_b.text = "Defy OFS" if is_ofs else ("Counsel Restraint" if is_motion else ("Defy" if is_border else "Reject"))
			rej_b.custom_minimum_size = Vector2(0.0, 26.0)
			rej_b.add_theme_font_size_override("font_size", 11)
			rej_b.modulate = Color(0.45, 0.94, 0.80) if is_motion else Color(1.0, 0.52, 0.45)
			rej_b.pressed.connect(func() -> void:
				var res := DiplomacyType.respond_to_proposal(state, cap_pid, false)
				changed.emit(str(res.get("msg", "")))
			)
			bhb.add_child(rej_b)
	if inbox_pager != null:
		inbox_pager.sync_pages()

	# 2. Rival Empire Cards (3 Heroic Dossier Cards)
	CicWidgetsType.clear_children(empires_box)
	var oni_root: Dictionary = OniType.ensure_oni(state)
	var oni_dossiers: Dictionary = oni_root.get("dossiers", {}) as Dictionary
	for other in state.PLAYABLE_FACTIONS:
		var fid := str(other)
		if fid == pf or not state.empires.has(fid):
			continue
		var r_emp: Dictionary = state.empires[fid]
		var emp_name := str(r_emp.get("name", fid))
		var emp_short := str(r_emp.get("short", fid.to_upper()))
		var rel := DiplomacyType.get_relation(state, pf, fid)
		var tr_s := DiplomacyType.get_treaty(state, pf, fid)
		var tr_lbl := str(DiplomacyType.TREATY_LABELS.get(tr_s, tr_s.capitalize()))
		var tr_rem := DiplomacyType.truce_remaining_days(state, pf, fid)
		var sp_active := DiplomacyType.has_sensor_pact(state, pf, fid)
		var cb_info: Dictionary = DiplomacyType.get_casus_belli_info(state, pf, fid)
		var bp_us: Dictionary = DomesticFactionsType.compute_bloc_war_pressure(state, pf, fid)
		var bp_them: Dictionary = DomesticFactionsType.compute_bloc_war_pressure(state, fid, pf)
		var fd_them: Dictionary = BudgetLedgerType.fiscal_desperation_info(state, fid)
		var cb_stg: int = int(cb_info.get("stage", 0))
		var cb_stg_lbl: String = str(cb_info.get("stage_label", "Normal"))
		var cb_sc: int = roundi(float(cb_info.get("score", 0.0)))
		var cb_tariff: bool = bool(cb_info.get("tariff_active", false))
		var fcol := StrategicStateType.faction_color(fid)
		var emp_border: Color = Color(1.0, 0.36, 0.32, 0.88) if tr_s == "war" else Color(fcol.r, fcol.g, fcol.b, 0.72)

		var raw_oni: Variant = oni_dossiers.get(fid, {})
		var oni_d: Dictionary = raw_oni as Dictionary if typeof(raw_oni) == TYPE_DICTIONARY else {}
		var live_sys := 0
		if oni_d.is_empty():
			for sid_k in state.systems.keys():
				var sys_d: Dictionary = state.systems[sid_k]
				if str(sys_d.get("owner", "")) == fid:
					live_sys += 1

		var pc := PanelContainer.new()
		pc.clip_contents = true
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var emp_glow: float = 0.30 if tr_s == "war" else (0.18 if (tr_s == "trade" or tr_s == "nap") else 0.0)
		var card_sb: StyleBoxFlat = CicWidgetsType.make_card_style(emp_border, emp_glow, 3, 10.0, 6.0)
		pc.add_theme_stylebox_override("panel", card_sb)
		empires_box.add_child(pc)

		var main_row := HBoxContainer.new()
		main_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		main_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		main_row.add_theme_constant_override("separation", 10)
		pc.add_child(main_row)

		# Left: 4:5 PortraitFrame with built-in bottom status ribbon
		var p_cap := "AT WAR" if tr_s == "war" else ("TRUCE" if tr_s == "truce" else ("TRADE" if tr_s == "trade" else ("NAP" if tr_s == "nap" else "PEACE")))
		var dos_stats: Array = [
			{"text": "Treaty Status: %s%s" % [tr_lbl, (" (%dd left)" % ceili(tr_rem)) if (tr_s == "truce" and tr_rem > 0.5) else ""], "color": Color(1.0, 0.45, 0.38) if tr_s == "war" else Color(0.58, 0.90, 1.0)},
			{"text": "Relations: %+d  ·  Sensor Pact: %s" % [rel, "Active" if sp_active else "None"], "color": Color(0.45, 1.0, 0.72) if rel >= 15 else (Color(1.0, 0.52, 0.44) if rel <= -25 else Color(0.84, 0.92, 0.98))},
			{"text": "Escalation: L%d %s · Grievances: %d%s" % [cb_stg, cb_stg_lbl, cb_sc, " · TARIFFS" if cb_tariff else ""], "color": Color(1.0, 0.46, 0.36) if cb_stg >= 3 else (Color(1.0, 0.72, 0.34) if cb_stg >= 2 else (Color(0.95, 0.86, 0.48) if cb_stg == 1 else Color(0.68, 0.88, 0.98)))},
		]
		if not oni_d.is_empty():
			dos_stats.append({
				"text": "ONI (%s, ±%d%%): %d Sys (%d Yds) · ~%d Flt (~%d Ships, ~%d Pwr)" % [
					str(oni_d.get("updated_date", "Recent")),
					int(oni_d.get("error_pct", 20)),
					int(oni_d.get("systems", 0)),
					int(oni_d.get("shipyards", 0)),
					int(oni_d.get("est_fleets", 0)),
					int(oni_d.get("est_ships", 0)),
					int(oni_d.get("est_power", 0)),
				],
				"color": Color(0.76, 0.88, 1.0),
			})
			dos_stats.append({
				"text": "Treasury: %s · R&D Focus: %s · Home Front: %s" % [
					str(oni_d.get("treasury_health", "Unknown")),
					str(oni_d.get("suspected_rd", "Balanced")),
					str(oni_d.get("home_front_status", "Cohesive")),
				],
				"color": Color(0.96, 0.86, 0.54),
			})
		else:
			dos_stats.append({"text": "ONI Telemetry: %d Star Systems (no recent dossier scan)." % live_sys, "color": Color(0.68, 0.76, 0.86)})

		var emp_pf := PortraitFrameType.new()
		emp_pf.configure("%s/flag_01" % fid, fid, emp_short, emp_border, Vector2(124.0, 155.0), tr_s == "war", false, false, fid)
		emp_pf.set_dossier({
			"title": emp_name,
			"subtitle": "Major Star Empire · %s" % PoliticsType.gov_body_name(fid),
			"meta": "Relations: %+d  ·  %s" % [rel, p_cap],
			"portrait_caption": p_cap,
			"stats": dos_stats,
		})
		var rib_txt: String = "PEACE"
		var rib_col: Color = Color(0.68, 0.78, 0.88)
		if tr_s == "war":
			rib_txt = "AT WAR"
			rib_col = Color(1.0, 0.42, 0.36)
		elif tr_s == "truce":
			rib_txt = ("TRUCE %dd" % ceili(tr_rem)) if tr_rem > 0.5 else "TRUCE"
			rib_col = Color(1.0, 0.80, 0.36)
		elif tr_s == "trade":
			rib_txt = "TRADE"
			rib_col = Color(0.45, 1.0, 0.72)
		elif tr_s == "nap":
			rib_txt = "NAP"
			rib_col = Color(0.42, 0.88, 1.0)
		emp_pf.set_ribbon(rib_txt, rib_col)
		main_row.add_child(emp_pf)

		# Right: Strict 3-Zone Vertical Stack (Header -> Relations & ONI -> Footer Actions)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 4)
		main_row.add_child(vb)

		# Zone 1: Tinted Header Strip
		var hdr_strip := CicWidgetsType.make_header_strip(fcol, 8.0, 3.0)
		vb.add_child(hdr_strip)
		var hdr := HBoxContainer.new()
		hdr.add_theme_constant_override("separation", 6)
		hdr_strip.add_child(hdr)

		var nl := Label.new()
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.clip_text = true
		nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nl.text = "%s (%s)" % [emp_name, emp_short]
		nl.tooltip_text = nl.text
		nl.add_theme_font_size_override("font_size", 14)
		nl.add_theme_color_override("font_color", fcol)
		CicThemeType.apply_bold(nl)
		hdr.add_child(nl)

		var war_lev: Dictionary = {}
		if tr_s == "war":
			hdr.add_child(CicWidgetsType.make_stat_pill("", "AT WAR", Color(1.0, 0.36, 0.32), "Open hostilities — rival fleets engage on sight.", true))
			war_lev = DiplomacyType.war_leverage(state, pf, fid)
			var l_sc := float(war_lev.get("score", 0.0))
			var l_lbl := str(war_lev.get("label", "Even"))
			var l_col := Color(0.45, 1.0, 0.72) if l_sc >= 12.0 else (Color(0.42, 0.88, 1.0) if l_sc > -12.0 else (Color(1.0, 0.78, 0.34) if l_sc > -35.0 else Color(1.0, 0.38, 0.34)))
			var rep_est: int = int(war_lev.get("reparations_cr", 0))
			var sunk_l: int = int(war_lev.get("ships_sunk", 0))
			var lost_l: int = int(war_lev.get("ships_lost", 0))
			var cas_line: String = ("\n• War Ledger Toll: %d enemy sunk · %d friendly lost (%+d lev)" % [sunk_l, lost_l, roundi(float(war_lev.get("casualty_term", 0.0)))]) if (sunk_l + lost_l) > 0 else ""
			var rep_line: String = ("\n• Projected War Reparations: +%d Cr on peace" % rep_est) if rep_est >= 40 else ""
			var we_b_t: String = str(DiplomacyType.war_exhaustion_tier(float(war_lev.get("we_b", 0.0))).get("label", "Steady"))
			var l_tip: String = "Peace-Table Leverage: %+d (%s)\n• Enemy War Exhaustion: %d%% (%s) · Ours: %d%%\n• Blockades/Sieges: %d on enemy · %d on us%s%s" % [
				roundi(l_sc), l_lbl, roundi(float(war_lev.get("we_b", 0.0))), we_b_t, roundi(float(war_lev.get("we_a", 0.0))),
				int(war_lev.get("blk_on_b", 0)), int(war_lev.get("blk_on_a", 0)), cas_line, rep_line]
			hdr.add_child(CicWidgetsType.make_stat_pill("", "LEV %+d" % roundi(l_sc), l_col, l_tip, true))
		elif tr_s == "truce":
			var tr_tag := ("TRUCE %dd" % ceili(tr_rem)) if tr_rem > 0.5 else "TRUCE"
			hdr.add_child(CicWidgetsType.make_stat_pill("", tr_tag, Color(1.0, 0.78, 0.34), "Armistice truce in effect — offensive war declarations blocked until expiry.", true))
		elif tr_s == "trade":
			hdr.add_child(CicWidgetsType.make_stat_pill("", "TRADE", Color(0.45, 1.0, 0.72), "Mutual Trade Pact active (+12% monthly trade revenue).", true))
		elif tr_s == "nap":
			hdr.add_child(CicWidgetsType.make_stat_pill("", "NAP", Color(0.38, 0.88, 1.0), "Non-Aggression Pact active.", true))

		if sp_active:
			hdr.add_child(CicWidgetsType.make_stat_pill("", "SENSORS", Color(0.74, 0.54, 1.0), "Mutual Sensor & Traffic Sharing Pact active through Fog of War.", true))

		var rel_col := Color(1.0, 0.38, 0.34) if (tr_s == "war" or rel <= -25) else (Color(0.45, 1.0, 0.72) if rel >= 15 else (Color(0.42, 0.88, 1.0) if rel >= 0 else Color(1.0, 0.78, 0.34)))
		hdr.add_child(CicWidgetsType.make_stat_pill("", "%+d" % rel, rel_col, "Diplomatic Relations: %+d (-100 Hostile .. +100 Allied)" % rel, true))

		# Zone 2: Relations & Recessed CIC Intel Telemetry Box
		var mid_vb := VBoxContainer.new()
		mid_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		mid_vb.add_theme_constant_override("separation", 4)
		vb.add_child(mid_vb)

		var rel_bar := CicWidgetsType.RelationsBar.new(rel, tr_s == "war")
		rel_bar.custom_minimum_size = Vector2(150.0, 15.0)
		rel_bar.tooltip_text = "Relations with %s: %+d\nThresholds: NAP >= -10 · Trade Pact >= +10 · Sensor Pact >= +15 (+5 w/ NAP/Trade) · War Risk <= -25" % [emp_name, rel]
		mid_vb.add_child(rel_bar)

		var intel_box: PanelContainer = PanelContainer.new()
		intel_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		intel_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var intel_sb: StyleBoxFlat = StyleBoxFlat.new()
		intel_sb.bg_color = Color(0.022, 0.038, 0.072, 0.94)
		intel_sb.border_color = Color(fcol.r, fcol.g, fcol.b, 0.35)
		intel_sb.set_border_width_all(1)
		intel_sb.set_corner_radius_all(3)
		intel_sb.content_margin_left = 10.0
		intel_sb.content_margin_right = 10.0
		intel_sb.content_margin_top = 5.0
		intel_sb.content_margin_bottom = 5.0
		intel_box.add_theme_stylebox_override("panel", intel_sb)
		mid_vb.add_child(intel_box)

		var intel_vb: VBoxContainer = VBoxContainer.new()
		intel_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		intel_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		intel_vb.add_theme_constant_override("separation", 2)
		intel_box.add_child(intel_vb)

		var oni_l := Label.new()
		oni_l.clip_text = true
		oni_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		oni_l.add_theme_font_size_override("font_size", 12)
		oni_l.mouse_filter = Control.MOUSE_FILTER_PASS
		if not oni_d.is_empty():
			var o_sys := int(oni_d.get("systems", 0))
			var o_yds := int(oni_d.get("shipyards", 0))
			var o_flt := int(oni_d.get("est_fleets", 0))
			var o_shp := int(oni_d.get("est_ships", 0))
			var o_pwr := int(oni_d.get("est_power", 0))
			var o_err := int(oni_d.get("error_pct", 20))
			var o_tr := str(oni_d.get("treasury_health", "Stable"))
			var o_rd := str(oni_d.get("suspected_rd", "Balanced"))
			var o_int := str(oni_d.get("intent", "Wary & Armed"))
			var o_hf := str(oni_d.get("home_front_status", "Cohesive"))
			var o_hfc := str(oni_d.get("home_front_cracks", "No major domestic fissures detected."))
			var o_date := str(oni_d.get("updated_date", "Recent"))
			oni_l.text = "INTEL: %d Sys · ~%d Flt · ~%d Pwr · Treasury: %s" % [o_sys, o_flt, o_pwr, o_tr]
			oni_l.add_theme_color_override("font_color", Color(0.82, 0.95, 1.0))
			oni_l.tooltip_text = "ONI Strategic Dossier (Updated %s · Error Band ±%d%%)\n• Territory & Yards: %d Systems · %d Shipyards\n• Naval Strength: ~%d Fleets · ~%d Ships · ~%d Est. Power\n• Economy & R&D: Treasury %s · Suspected Focus: %s\n• Intent Assessment: %s\n• Home Front: %s — %s" % [
				o_date, o_err, o_sys, o_yds, o_flt, o_shp, o_pwr, o_tr, o_rd, o_int, o_hf, o_hfc]
		else:
			oni_l.text = "INTEL: %d Sys · Run ONI Dossier for fleet scan" % live_sys
			oni_l.add_theme_color_override("font_color", Color(0.76, 0.90, 0.98))
			oni_l.tooltip_text = "No monthly ONI dossier cached yet for %s. Live star-chart shows %d controlled systems." % [emp_name, live_sys]
		intel_vb.add_child(oni_l)

		var mood_l := Label.new()
		mood_l.clip_text = true
		mood_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		mood_l.add_theme_font_size_override("font_size", 12)
		mood_l.mouse_filter = Control.MOUSE_FILTER_PASS
		if tr_s == "war":
			var l_sc_m: int = roundi(float(war_lev.get("score", 0.0)))
			var we_them: int = roundi(float(war_lev.get("we_b", 0.0)))
			var we_them_lbl: String = str(DiplomacyType.war_exhaustion_tier(float(war_lev.get("we_b", 0.0))).get("label", "Steady"))
			var we_us: int = roundi(float(war_lev.get("we_a", 0.0)))
			var sunk_m: int = int(war_lev.get("ships_sunk", 0))
			var lost_m: int = int(war_lev.get("ships_lost", 0))
			var toll_s: String = (" · Toll %d/%d" % [sunk_m, lost_m]) if (sunk_m + lost_m) > 0 else ""
			mood_l.text = "Exhaustion: Enemy %d%% (%s) · Ours %d%% · Lev %s (%+d)%s" % [we_them, we_them_lbl, we_us, str(war_lev.get("label", "Even")), l_sc_m, toll_s]
			mood_l.tooltip_text = "Active Casus Belli: %s" % str(cb_info.get("headline", "Open War"))
			mood_l.add_theme_color_override("font_color", Color(0.58, 0.96, 0.78) if l_sc_m >= 12 else Color(1.0, 0.62, 0.56))
		else:
			var top_c: String = str(cb_info.get("top_causes", "No active grievances"))
			var bp_us_p: int = roundi(float(bp_us.get("pressure", 0.0)))
			var bp_th_p: int = roundi(float(bp_them.get("pressure", 0.0)))
			var max_bp: int = maxi(bp_us_p, bp_th_p)
			var stg_tag: String = "L%d %s" % [cb_stg, cb_stg_lbl.to_upper() if cb_stg >= 2 else cb_stg_lbl]
			mood_l.text = "%s · Griev %d · Blocs %d%% — %s" % [stg_tag, cb_sc, max_bp, top_c]
			if cb_stg >= 3:
				mood_l.add_theme_color_override("font_color", Color(1.0, 0.44, 0.34))
			elif cb_stg == 2:
				mood_l.add_theme_color_override("font_color", Color(1.0, 0.68, 0.30))
			elif cb_stg == 1:
				mood_l.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42))
			else:
				mood_l.add_theme_color_override("font_color", Color(0.68, 0.88, 0.96))
			var tip_lines := PackedStringArray([
				"Escalation Ladder: L%d %s (Index %d/100)" % [cb_stg, cb_stg_lbl, roundi(float(cb_info.get("escalation_index", 0.0)))],
				"Tariff Squeeze: %s" % ("ACTIVE (-8% Empire Trade / -35% Cross-Border Lanes)" if cb_tariff else "None"),
				"Grievance Ledger (%d/100):" % cb_sc,
			])
			var r_list: Array = cb_info.get("reasons", []) as Array
			if r_list.is_empty():
				tip_lines.append("• None — trade & peace dividend active")
			else:
				for rv in r_list:
					var rd: Dictionary = rv as Dictionary
					tip_lines.append("• %s (+%d)" % [str(rd.get("label", "Friction")), roundi(float(rd.get("weight", 0.0)))])
			tip_lines.append("%s Fiscal State: %s — %s" % [emp_short, str(fd_them.get("label", "Solvent")), str(fd_them.get("summary", "Solvent Treasury"))])
			var cb_hub_them: String = str(cb_info.get("hub_f2", ""))
			var cb_hub_us: String = str(cb_info.get("hub_f1", ""))
			if cb_hub_them != "":
				tip_lines.append("Wormhole Magnet: %s controls %s Junction (+Transit Tolls — prime target for strained rivals)" % [emp_short, cb_hub_them])
			elif cb_hub_us != "":
				tip_lines.append("Strategic Prize: We control %s Junction (+Transit Tolls — coveting rivals escalate faster)" % cb_hub_us)
			tip_lines.append("Our Bloc War Pressure: %s" % str(bp_us.get("summary", "Calm (0%)")))
			tip_lines.append("%s Bloc War Pressure: %s" % [emp_short, str(bp_them.get("summary", "Calm (0%)"))])
			mood_l.tooltip_text = "\n".join(tip_lines)
		intel_vb.add_child(mood_l)

		var cap_fid := fid
		var pend_env := DiplomacyType.pending_envoy_for(state, pf, fid)
		var env_busy := not pend_env.is_empty()
		if env_busy:
			var env_strip := PanelContainer.new()
			var esb := StyleBoxFlat.new()
			esb.bg_color = Color(0.14, 0.10, 0.03, 0.88)
			esb.border_color = Color(1.0, 0.80, 0.34, 0.82)
			esb.set_border_width_all(1)
			esb.set_corner_radius_all(3)
			esb.content_margin_left = 7.0
			esb.content_margin_right = 7.0
			esb.content_margin_top = 3.0
			esb.content_margin_bottom = 3.0
			env_strip.add_theme_stylebox_override("panel", esb)
			intel_vb.add_child(env_strip)
			var elbl := Label.new()
			elbl.text = "ENVOY IN TALKS: %s (%dd remaining)" % [str(pend_env["label"]), ceili(maxf(0.1, float(pend_env["days_left"])))]
			elbl.clip_text = true
			elbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			elbl.tooltip_text = elbl.text
			elbl.add_theme_font_size_override("font_size", 11)
			elbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
			env_strip.add_child(elbl)

		# Zone 3: Fixed-Height Footer Action Bar
		var act_hb := HBoxContainer.new()
		act_hb.size_flags_vertical = Control.SIZE_SHRINK_END
		act_hb.add_theme_constant_override("separation", 5)
		vb.add_child(act_hb)
		if tr_s == "war":
			var pbtn := Button.new()
			pbtn.disabled = env_busy
			pbtn.custom_minimum_size = Vector2(0.0, 26.0)
			pbtn.add_theme_font_size_override("font_size", 11)
			CicThemeType.apply_bold(pbtn)
			var p_rep := int(war_lev.get("reparations_cr", 0))
			var p_tip := "Recommend an armistice envoy for a 6-month Peace Truce (~35 days transit & negotiations).\nCurrent Leverage: %+d (%s)%s" % [
				roundi(float(war_lev.get("score", 0.0))), str(war_lev.get("label", "Even")),
				("\nStrong leverage — enemy may pay ~%d Cr war reparations." % p_rep) if p_rep >= 40 else ""]
			_apply_gov_rec_style(pbtn, DiplomacyType.evaluate_government_approval(state, pf, fid, "peace"), "Peace", p_tip)
			pbtn.pressed.connect(func() -> void:
				var res := DiplomacyType.propose_peace(state, state.player_faction, cap_fid)
				UiAudioType.play_cue("diplomacy_seal" if bool(res.get("ok", false)) else "reject_thud")
				changed.emit(str(res.get("msg", "")))
			)
			act_hb.add_child(pbtn)
			for pt_v in DiplomacyType.peace_term_options(state, pf, fid):
				var pt: Dictionary = pt_v as Dictionary
				var pt_id: String = str(pt["id"])
				var pt_ok: bool = bool(pt.get("available", false))
				var pt_btn := Button.new()
				pt_btn.text = str(pt["short"])
				pt_btn.disabled = env_busy or not pt_ok
				pt_btn.custom_minimum_size = Vector2(0.0, 26.0)
				pt_btn.add_theme_font_size_override("font_size", 10)
				CicThemeType.apply_bold(pt_btn)
				pt_btn.modulate = Color(0.55, 0.96, 0.78) if pt_ok else Color(0.65, 0.72, 0.78)
				pt_btn.tooltip_text = "%s — %s" % [str(pt["label"]), str(pt["detail"])]
				pt_btn.pressed.connect(func() -> void:
					var res := DiplomacyType.propose_peace(state, state.player_faction, cap_fid, pt_id)
					UiAudioType.play_cue("diplomacy_seal" if bool(res.get("ok", false)) else "reject_thud")
					changed.emit(str(res.get("msg", "")))
				)
				act_hb.add_child(pt_btn)
			var w_spacer := Control.new()
			w_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			act_hb.add_child(w_spacer)
		else:
			if tr_s != "trade" and tr_s != "alliance":
				var tbtn := Button.new()
				tbtn.disabled = env_busy
				tbtn.custom_minimum_size = Vector2(0.0, 26.0)
				tbtn.add_theme_font_size_override("font_size", 11)
				CicThemeType.apply_bold(tbtn)
				_apply_gov_rec_style(tbtn, DiplomacyType.evaluate_government_approval(state, pf, fid, "trade"), "Trade", "Recommend a mutual Trade Pact (+12% monthly trade income; ~28 days; requires Relations >= +10).")
				tbtn.pressed.connect(func() -> void:
					var res := DiplomacyType.propose_trade_pact(state, state.player_faction, cap_fid)
					UiAudioType.play_cue("diplomacy_seal" if bool(res.get("ok", false)) else "reject_thud")
					changed.emit(str(res.get("msg", "")))
				)
				act_hb.add_child(tbtn)
			if tr_s != "nap" and tr_s != "trade" and tr_s != "alliance":
				var nbtn := Button.new()
				nbtn.disabled = env_busy
				nbtn.custom_minimum_size = Vector2(0.0, 26.0)
				nbtn.add_theme_font_size_override("font_size", 11)
				CicThemeType.apply_bold(nbtn)
				_apply_gov_rec_style(nbtn, DiplomacyType.evaluate_government_approval(state, pf, fid, "nap"), "NAP", "Recommend a Non-Aggression Pact (+15 Relations; ~18 days; requires Relations >= -10).")
				nbtn.pressed.connect(func() -> void:
					var res := DiplomacyType.propose_nap(state, state.player_faction, cap_fid)
					UiAudioType.play_cue("diplomacy_seal" if bool(res.get("ok", false)) else "reject_thud")
					changed.emit(str(res.get("msg", "")))
				)
				act_hb.add_child(nbtn)
			if tr_s == "nap" or tr_s == "trade":
				var abtn := Button.new()
				abtn.disabled = env_busy or rel < 45
				abtn.custom_minimum_size = Vector2(0.0, 26.0)
				abtn.add_theme_font_size_override("font_size", 11)
				CicThemeType.apply_bold(abtn)
				abtn.modulate = Color(0.45, 0.96, 0.84) if rel >= 45 else Color(0.70, 0.78, 0.84)
				_apply_gov_rec_style(abtn, DiplomacyType.evaluate_government_approval(state, pf, fid, "alliance"), "Alliance", "Propose a Defensive Alliance (~24 days; requires Relations >= +45 & NAP/Trade). Allies automatically join defensive wars and share sensors.")
				abtn.pressed.connect(func() -> void:
					var res := DiplomacyType.propose_alliance(state, state.player_faction, cap_fid)
					UiAudioType.play_cue("diplomacy_seal" if bool(res.get("ok", false)) else "reject_thud")
					changed.emit(str(res.get("msg", "")))
				)
				act_hb.add_child(abtn)
			if rel >= 0:
				var llbtn := Button.new()
				llbtn.text = "Aid"
				llbtn.custom_minimum_size = Vector2(0.0, 26.0)
				llbtn.add_theme_font_size_override("font_size", 11)
				CicThemeType.apply_bold(llbtn)
				llbtn.modulate = Color(0.68, 0.92, 1.0)
				llbtn.tooltip_text = "Lend-Lease & Tech Exchange: Send 200 Cr + 15 Spares to %s for +14 Relations, -20 Grievances, and +15 BuRes liaison RP (90d cooldown)." % emp_name
				llbtn.pressed.connect(func() -> void:
					var res := DiplomacyType.send_lend_lease(state, state.player_faction, cap_fid)
					UiAudioType.play_cue("diplomacy_seal" if bool(res.get("ok", false)) else "reject_thud")
					changed.emit(str(res.get("msg", "")))
				)
				act_hb.add_child(llbtn)
			if not sp_active:
				var sbtn := Button.new()
				sbtn.disabled = env_busy
				sbtn.custom_minimum_size = Vector2(0.0, 26.0)
				sbtn.add_theme_font_size_override("font_size", 11)
				CicThemeType.apply_bold(sbtn)
				_apply_gov_rec_style(sbtn, DiplomacyType.evaluate_government_approval(state, pf, fid, "sensor_pact"), "Sensors", "Recommend a mutual Sensor & Traffic Sharing Pact (~14 days; requires Relations >= +15, or +5 with NAP/Trade).")
				sbtn.pressed.connect(func() -> void:
					var res := DiplomacyType.propose_sensor_pact(state, state.player_faction, cap_fid)
					UiAudioType.play_cue("diplomacy_seal" if bool(res.get("ok", false)) else "reject_thud")
					changed.emit(str(res.get("msg", "")))
				)
				act_hb.add_child(sbtn)
			if tr_s != "truce":
				var tf_btn := Button.new()
				tf_btn.text = "End Tariffs" if cb_tariff else "Tariffs"
				tf_btn.custom_minimum_size = Vector2(0.0, 26.0)
				tf_btn.add_theme_font_size_override("font_size", 11)
				tf_btn.modulate = Color(0.45, 0.96, 0.78) if cb_tariff else Color(1.0, 0.72, 0.34)
				tf_btn.tooltip_text = ("Lift the punitive Tariff Squeeze on %s (+8 Relations, cools grievances & eases cross-border trade)." % emp_name) if cb_tariff else ("Impose a punitive Tariff Squeeze on %s (-8%% Empire Trade, -35%% cross-border lanes, Escalation -> L2, -10 Relations)." % emp_name)
				tf_btn.pressed.connect(func() -> void:
					var res: Dictionary = DiplomacyType.lift_tariff_squeeze(state, state.player_faction, cap_fid) if cb_tariff else DiplomacyType.impose_tariff_squeeze(state, state.player_faction, cap_fid)
					UiAudioType.play_cue(("diplomacy_seal" if cb_tariff else "war_ultimatum") if bool(res.get("ok", false)) else "reject_thud")
					changed.emit(str(res.get("msg", "")))
				)
				act_hb.add_child(tf_btn)
			var dbtn := Button.new()
			dbtn.disabled = env_busy
			dbtn.custom_minimum_size = Vector2(0.0, 26.0)
			dbtn.add_theme_font_size_override("font_size", 11)
			_apply_gov_rec_style(dbtn, DiplomacyType.evaluate_government_approval(state, pf, fid, "threat"), "Threat", "Recommend a border ultimatum leveraging naval superiority to extract Credit concessions (~10 days; -22 Relations; risks war!).")
			dbtn.pressed.connect(func() -> void:
				var res := DiplomacyType.issue_threat_demand(state, state.player_faction, cap_fid)
				UiAudioType.play_cue("war_ultimatum" if bool(res.get("ok", false)) else "reject_thud")
				changed.emit(str(res.get("msg", "")))
			)
			act_hb.add_child(dbtn)
			var act_spacer := Control.new()
			act_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			act_hb.add_child(act_spacer)
			var w_chk := DiplomacyType.can_declare_war(state, pf, fid)
			var w_ok := bool(w_chk["ok"])
			var is_confirming := (w_ok and _confirm_war_fid == fid)
			var wbtn := Button.new()
			wbtn.text = "Confirm War?" if is_confirming else "Declare War"
			wbtn.modulate = Color(1.0, 0.24, 0.20) if is_confirming else Color(1.0, 0.45, 0.40)
			wbtn.disabled = not w_ok
			wbtn.custom_minimum_size = Vector2(0.0, 26.0)
			wbtn.add_theme_font_size_override("font_size", 11)
			wbtn.tooltip_text = ("Click again to formally DECLARE WAR on %s!" % emp_name) if is_confirming else str(w_chk["msg"])
			wbtn.pressed.connect(func() -> void:
				if _confirm_war_fid != cap_fid:
					UiAudioType.play_cue("war_ultimatum")
					_confirm_war_fid = cap_fid
					refresh(state)
					return
				_confirm_war_fid = ""
				var res := DiplomacyType.declare_war(state, state.player_faction, cap_fid)
				if not bool(res.get("ok", false)):
					UiAudioType.play_cue("reject_thud")
				changed.emit(str(res.get("msg", "")))
			)
			act_hb.add_child(wbtn)
		var pow_c: Dictionary = DiplomacyType.pow_counts_with(state, state.player_faction, fid)
		var pow_we: int = int(pow_c.get("we_hold", 0))
		var pow_they: int = int(pow_c.get("they_hold", 0))
		if pow_we > 0 or pow_they > 0:
			var pow_btn := Button.new()
			pow_btn.text = "POW (%d/%d)" % [pow_they, pow_we]
			pow_btn.custom_minimum_size = Vector2(0.0, 26.0)
			pow_btn.add_theme_font_size_override("font_size", 11)
			CicThemeType.apply_bold(pow_btn)
			pow_btn.modulate = Color(0.70, 0.94, 1.0)
			pow_btn.tooltip_text = "Propose Cartel POW Exchange (They hold %d of ours · We hold %d of theirs). Returns rescued officers to BuPers Reserve." % [pow_they, pow_we]
			pow_btn.pressed.connect(func() -> void:
				var pres: Dictionary = DiplomacyType.propose_pow_exchange(state, state.player_faction, cap_fid)
				UiAudioType.play_cue("diplomacy_seal" if bool(pres.get("ok", false)) else "reject_thud")
				changed.emit(str(pres.get("msg", "")))
			)
			act_hb.add_child(pow_btn)
	if empires_pager != null:
		empires_pager.sync_pages()

	# 3. Internal Politics & Government Petitions
	_refresh_politics(pf, emp)
	GameSettingsType.apply_scale_to_tree(self)


func _refresh_politics(pf: String, emp: Dictionary) -> void:
	var pol := PoliticsType.ensure_empire_politics(state, pf)
	var gov_n := PoliticsType.gov_body_name(pf)
	var appr := float(emp.get("approval", 60.0))
	var mult := BudgetLedgerType.approval_multiplier(appr)
	var war_ok: bool = appr >= DiplomacyType.WAR_APPROVAL_MIN
	var acad_fast := bool(pol["accelerated_academy"])
	var acad_txt := "Accelerated" if acad_fast else "Peacetime"
	var sub_mo := int(pol["trade_subsidy_months"])
	var sub_note := ("\n• Maritime Trade Protection Act active (+20%% trade revenue, %d mo left)." % sub_mo) if sub_mo > 0 else ""
	gov_header_lbl.text = "INTERNAL POLITICS — %s" % gov_n.to_upper()

	if gov_pills_row != null:
		for ch in gov_pills_row.get_children():
			if ch != rescind_acad_btn:
				gov_pills_row.remove_child(ch)
				ch.queue_free()
		var appr_col := Color(0.45, 1.0, 0.72) if appr >= 65.0 else (Color(0.42, 0.88, 1.0) if war_ok else Color(1.0, 0.38, 0.34))
		var appr_tip := "Weighted Cabinet Approval: %d%%\nBudget Multiplier: %.2fx%s" % [roundi(appr), mult, sub_note]
		gov_pills_row.add_child(CicWidgetsType.make_stat_pill("approval", "Approval %d%% (%.2fx Budget)" % [roundi(appr), mult], appr_col, appr_tip, true))
		var war_col := Color(0.45, 1.0, 0.72) if war_ok else Color(1.0, 0.38, 0.34)
		var war_tip := "Offensive war declarations require >= %d%% Government Approval (currently %d%%)." % [roundi(DiplomacyType.WAR_APPROVAL_MIN), roundi(appr)]
		gov_pills_row.add_child(CicWidgetsType.make_stat_pill("star_ally" if war_ok else "shield_check", "War Authorized" if war_ok else "War Blocked (<%d%%)" % roundi(DiplomacyType.WAR_APPROVAL_MIN), war_col, war_tip, true))
		var acad_col := Color(1.0, 0.78, 0.34) if acad_fast else Color(0.58, 0.90, 1.0)
		var acad_tip := "Naval Academy: %s%s" % ["ACCELERATED WARTIME (6-month grads, greener starting crews)" if acad_fast else "Standard Peacetime (annual grads)", sub_note]
		gov_pills_row.add_child(CicWidgetsType.make_stat_pill("bupers", "Academy: %s" % acad_txt, acad_col, acad_tip, true))
		var my_we: float = DiplomacyType.get_war_exhaustion(state, pf)
		if my_we >= 1.0 or DiplomacyType.is_at_war_with_any_major(state, pf):
			var we_tier: Dictionary = DiplomacyType.war_exhaustion_tier(my_we)
			var we_col: Color = we_tier.get("color", Color(0.45, 1.0, 0.72)) as Color
			var we_lbl: String = str(we_tier.get("label", "Steady"))
			var we_tip: String = "National War Exhaustion: %d%% (%s)\n• Driven by battle casualties, enemy blockades, debt, and prolonged multi-front wars.\n• >= 60%% drains monthly Government Approval (-1.5%%/mo; -3%%/mo at >= 80%%).\n• >= 85%% blocks new offensive war declarations; boosts Cabinet Peace support." % [roundi(my_we), we_lbl]
			gov_pills_row.add_child(CicWidgetsType.make_stat_pill("shield_check", "Exhaustion %d%% · %s" % [roundi(my_we), we_lbl], we_col, we_tip, true))
		var fd_pf: Dictionary = BudgetLedgerType.fiscal_desperation_info(state, pf)
		var fd_pf_sc: float = float(fd_pf.get("score", 0.0))
		if fd_pf_sc >= 25.0:
			var fd_col: Color = Color(1.0, 0.42, 0.34) if fd_pf_sc >= 55.0 else Color(1.0, 0.78, 0.34)
			var fd_tip: String = "Imperial Fiscal Stress: %d%% (%s)\n• %s\n• Debt Pressure: %d · Runway Pressure: %d · Structural/Dole Pressure: %d" % [
				roundi(fd_pf_sc), str(fd_pf.get("label", "Budget Strain")), str(fd_pf.get("summary", "")),
				roundi(float(fd_pf.get("debt_pressure", 0.0))), roundi(float(fd_pf.get("runway_pressure", 0.0))), roundi(float(fd_pf.get("structural_pressure", fd_pf.get("dole_pressure", 0.0))))]
			gov_pills_row.add_child(CicWidgetsType.make_stat_pill("credits", "%s %d%%" % [str(fd_pf.get("label", "Strain")), roundi(fd_pf_sc)], fd_col, fd_tip, true))
		var top_bp_val: float = 0.0
		var top_bp_short: String = ""
		var top_bp_info: Dictionary = {}
		for rv_p in state.PLAYABLE_FACTIONS:
			var rvs: String = str(rv_p)
			if rvs == pf or not state.empires.has(rvs) or DiplomacyType.get_treaty(state, pf, rvs) == "war":
				continue
			var bpi: Dictionary = DomesticFactionsType.compute_bloc_war_pressure(state, pf, rvs)
			var bpv: float = float(bpi.get("pressure", 0.0))
			if bpv > top_bp_val:
				top_bp_val = bpv
				top_bp_short = str((state.FACTION_DEFS.get(rvs, {}) as Dictionary).get("short", rvs.to_upper()))
				top_bp_info = bpi
		if top_bp_val >= 25.0:
			var bp_col: Color = Color(1.0, 0.42, 0.34) if top_bp_val >= 60.0 else Color(1.0, 0.76, 0.34)
			var bp_tip: String = "Highest Domestic Bloc War Pressure: %s vs %s\n• At >= 45%%, Hawks & Protectionists submit Parliamentary/Senate motions demanding sanctions or war footing." % [str(top_bp_info.get("summary", "")), top_bp_short]
			gov_pills_row.add_child(CicWidgetsType.make_stat_pill("shield_check", "Hawks %d%% (%s)" % [roundi(top_bp_val), top_bp_short], bp_col, bp_tip, true))
		var heg_i: Dictionary = DiplomacyType.hegemon_threat_info(state, pf)
		if bool(heg_i.get("is_hegemon", false)):
			var wary_a: Array = heg_i.get("wary_empires", []) as Array
			var w_names: PackedStringArray = PackedStringArray()
			for wf_raw in wary_a:
				w_names.append(str((state.FACTION_DEFS.get(str(wf_raw), {}) as Dictionary).get("short", str(wf_raw).to_upper())))
			var c_risk: String = str(heg_i.get("coalition_risk", "Rising"))
			var c_col: Color = Color(1.0, 0.38, 0.34) if c_risk == "Coalition Alert" else Color(1.0, 0.78, 0.36)
			var c_tip: String = "Coalition Tension: %s\nRapid territorial expansion or dominant fleet strength has alarmed rival powers (%s).\nWary empires lose -2 Relations/mo and may sign mutual Non-Aggression Pacts." % [c_risk, ", ".join(w_names) if not w_names.is_empty() else "None"]
			gov_pills_row.add_child(CicWidgetsType.make_stat_pill("oni", "Coalition: %s" % c_risk, c_col, c_tip, true))
		var ss_mo := int(pol.get("statesec_commissar_months", 0))
		if ss_mo > 0:
			var ss_tip := "StateSec Commissars active (%d mo left): domestic bloc cracks suppressed & loyalty floor raised to 25%%, at the cost of +4%% tactical crew mistake chance." % ss_mo
			gov_pills_row.add_child(CicWidgetsType.make_stat_pill("oni", "StateSec (%dmo)" % ss_mo, Color(1.0, 0.78, 0.34), ss_tip, true))
		var lom_mo := int(pol.get("letters_of_marque_months", 0))
		if lom_mo > 0:
			var lom_tip := "Privateer Letters of Marque active (%d mo left): +65 Cr/mo anti-piracy bounty revenue." % lom_mo
			gov_pills_row.add_child(CicWidgetsType.make_stat_pill("credits", "Letters of Marque (%dmo)" % lom_mo, Color(0.45, 1.0, 0.72), lom_tip, true))
		var ms_d: Dictionary = OniType.mesa_status_summary(state)
		var m_pol: Array = ms_d.get("political_cells", []) as Array
		var m_dip: Array = ms_d.get("diplomatic_cells", []) as Array
		var m_cnt: int = m_pol.size() + m_dip.size()
		if m_cnt > 0:
			var m_tips: PackedStringArray = PackedStringArray(["Mesan Alignment covert interference detected — purge in ONI!"])
			for mc_item in m_pol:
				var mcd: Dictionary = mc_item as Dictionary
				m_tips.append("• %s targeting %s (-2%% Loyalty/mo)" % [str(mcd.get("label", "Whisper Cell")), str(mcd.get("target_name", "Cabinet"))])
			for md_item in m_dip:
				var mdd: Dictionary = md_item as Dictionary
				m_tips.append("• %s at %s (-2 Relations/mo)" % [str(mdd.get("label", "Provocateur")), str(mdd.get("target_name", "Embassy"))])
			gov_pills_row.add_child(CicWidgetsType.make_stat_pill("oni", "Mesa Cell (%d)" % m_cnt, Color(1.0, 0.42, 0.68), "\n".join(m_tips), true))
		if rescind_acad_btn != null:
			rescind_acad_btn.visible = acad_fast
			gov_pills_row.move_child(rescind_acad_btn, -1)

	# Sub-view 1: Coalition Blocs (2x2 GridContainer)
	if blocs_grid != null:
		CicWidgetsType.clear_children(blocs_grid)
	var df: Dictionary = DomesticFactionsType.ensure_empire_factions(state, pf)
	var blocs: Dictionary = df.get("blocs", {})
	var adm_lean_sc := float(df.get("admiralty_lean_score", 0.0))

	if cabinet_bar != null:
		var seg_arr: Array = []
		var cab_tips := PackedStringArray()
		for bid_raw in DomesticFactionsType.BLOC_ORDER:
			var s_bid := str(bid_raw)
			var s_b: Dictionary = blocs.get(s_bid, {})
			if s_b.is_empty():
				continue
			var s_loy := float(s_b.get("loyalty", 60.0))
			var s_wt := float(s_b.get("weight", 0.25))
			var s_cact := bool(s_b.get("crack_active", false))
			var s_fuse := float(s_b.get("crack_fuse_days", 0.0))
			var s_col := Color(1.0, 0.36, 0.32) if s_cact else (Color(1.0, 0.78, 0.34) if s_fuse > 0.5 else (Color(0.45, 0.96, 0.72) if s_loy >= 65.0 else Color(0.42, 0.86, 1.0)))
			seg_arr.append({"weight": s_wt, "color": s_col})
			var s_stat := "CRACK ACTIVE" if s_cact else (("FUSE %dd" % maxi(1, ceili(75.0 - s_fuse))) if s_fuse > 0.5 else "Healthy")
			cab_tips.append("• %s (%d%% weight): %d%% loyalty (%s)" % [str(s_b.get("name", s_bid.capitalize())), roundi(s_wt * 100.0), roundi(s_loy), s_stat])
		cabinet_bar.set_segments(seg_arr)
		cabinet_bar.tooltip_text = "Cabinet Hemicycle Breakdown (Weighted Approval: %d%%)\n%s" % [roundi(appr), "\n".join(cab_tips)]

	var dir_cd := DomesticFactionsType.directive_cooldown_left(state, pf)
	var dir_cr := float(emp.get("treasury", 0.0))
	var dir_ready := (dir_cd <= 0.5 and dir_cr >= DomesticFactionsType.DIRECTIVE_COST_CR)
	if blocs_hdr_lbl != null:
		if dir_cd > 0.5:
			blocs_hdr_lbl.text = "DOMESTIC COALITION BLOCS (2×2)  ·  Policy Directive: %dd cd" % ceili(dir_cd)
		elif dir_cr < DomesticFactionsType.DIRECTIVE_COST_CR:
			blocs_hdr_lbl.text = "DOMESTIC COALITION BLOCS (2×2)  ·  Policy Directive: need %d Cr" % roundi(DomesticFactionsType.DIRECTIVE_COST_CR)
		else:
			blocs_hdr_lbl.text = "DOMESTIC COALITION BLOCS (2×2)  ·  Policy Directive: READY (%d Cr · click ◀/▶)" % roundi(DomesticFactionsType.DIRECTIVE_COST_CR)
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
		var b_col := Color(1.0, 0.36, 0.32) if c_act else (Color(1.0, 0.78, 0.34) if fuse_d > 0.5 else (Color(0.45, 0.96, 0.72) if loy >= 65.0 else Color(0.45, 0.86, 1.0)))

		var bcard := PanelContainer.new()
		bcard.clip_contents = true
		bcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bcard.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var b_glow: float = 0.30 if c_act else (0.18 if fuse_d > 0.5 else 0.0)
		var b_sb: StyleBoxFlat = CicWidgetsType.make_card_style(Color(b_col.r, b_col.g, b_col.b, 0.84), b_glow, 3, 10.0, 6.0)
		bcard.add_theme_stylebox_override("panel", b_sb)
		blocs_grid.add_child(bcard)

		var b_outer := VBoxContainer.new()
		b_outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b_outer.add_theme_constant_override("separation", 4)
		bcard.add_child(b_outer)

		var b_disp: String = str(b.get("name", bid.capitalize()))
		var b_title: String = b_disp
		var b_leader: String = ""
		var paren_i: int = b_disp.find(" (")
		if paren_i > 0:
			b_title = b_disp.substr(0, paren_i).strip_edges()
			b_leader = b_disp.substr(paren_i + 2).trim_suffix(")").strip_edges()

		# Full-Width Card Header Strip (prevents mid-word truncation next to portrait)
		var bhb_strip := CicWidgetsType.make_header_strip(b_col, 8.0, 3.0)
		b_outer.add_child(bhb_strip)
		var bhb_v := VBoxContainer.new()
		bhb_v.add_theme_constant_override("separation", 1)
		bhb_strip.add_child(bhb_v)
		var bhb := HBoxContainer.new()
		bhb.add_theme_constant_override("separation", 6)
		bhb_v.add_child(bhb)
		var bnl := Label.new()
		bnl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bnl.clip_text = true
		bnl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		bnl.text = b_title
		bnl.tooltip_text = b_disp
		bnl.mouse_filter = Control.MOUSE_FILTER_PASS
		bnl.add_theme_font_size_override("font_size", 13)
		bnl.add_theme_color_override("font_color", b_col)
		CicThemeType.apply_bold(bnl)
		bhb.add_child(bnl)
		bhb.add_child(CicWidgetsType.make_stat_pill("", "%d%%" % wt, Color(0.55, 0.84, 1.0), "Cabinet Voting Weight: %d%%" % wt, false))
		var bstat := Label.new()
		bstat.add_theme_font_size_override("font_size", 12)
		CicThemeType.apply_bold(bstat)
		if c_act:
			bstat.text = "%d%% · CRACK %dd" % [roundi(loy), c_days]
			bstat.tooltip_text = str(DomesticFactionsType.CRACK_EFFECT_LABELS.get(bid, "Unrest"))
			bstat.mouse_filter = Control.MOUSE_FILTER_PASS
			bstat.add_theme_color_override("font_color", Color(1.0, 0.45, 0.38))
		elif fuse_d > 0.5:
			var f_rem := maxi(1, ceili(75.0 - fuse_d))
			bstat.text = "%d%% · FUSE %dd" % [roundi(loy), f_rem]
			bstat.add_theme_color_override("font_color", Color(1.0, 0.82, 0.36))
		elif rally_d > 0:
			bstat.text = "%d%% · SHIELD %dd" % [roundi(loy), rally_d]
			bstat.add_theme_color_override("font_color", Color(0.52, 0.96, 0.84))
		else:
			bstat.text = "%d%%" % roundi(loy)
			bstat.add_theme_color_override("font_color", b_col)
		bhb.add_child(bstat)
		if b_leader != "":
			var bsub := Label.new()
			bsub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bsub.clip_text = true
			bsub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			bsub.text = b_leader
			bsub.add_theme_font_size_override("font_size", 11)
			bsub.add_theme_color_override("font_color", Color(0.74, 0.84, 0.94))
			bhb_v.add_child(bsub)

		# Middle Row: 4:5 PortraitFrame + Loyalty Bar & Doctrine
		var b_top := HBoxContainer.new()
		b_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_top.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b_top.add_theme_constant_override("separation", 8)
		b_outer.add_child(b_top)

		var bp_frame := PortraitFrameType.new()
		bp_frame.configure(str(b.get("portrait_id", DomesticFactionsType.BLOC_PORTRAITS.get(bid, ""))), pf, b_disp, b_col, Vector2(112.0, 140.0), c_act, false, false, bid)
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
		var bp_rib_txt: String = "%d%%" % roundi(loy)
		var bp_rib_col: Color = b_col
		if c_act:
			bp_rib_txt = "CRACK"
			bp_rib_col = Color(1.0, 0.45, 0.38)
		elif fuse_d > 0.5:
			bp_rib_txt = "FUSE"
			bp_rib_col = Color(1.0, 0.82, 0.36)
		elif rally_d > 0:
			bp_rib_txt = "SHIELD"
			bp_rib_col = Color(0.52, 0.96, 0.84)
		bp_frame.set_ribbon(bp_rib_txt, bp_rib_col)
		b_top.add_child(bp_frame)

		var bvb := VBoxContainer.new()
		bvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bvb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		bvb.add_theme_constant_override("separation", 4)
		b_top.add_child(bvb)

		var bpb := ProgressBar.new()
		bpb.min_value = 0.0
		bpb.max_value = 100.0
		bpb.value = loy
		bpb.show_percentage = false
		bpb.custom_minimum_size = Vector2(0.0, 8.0)
		bpb.modulate = b_col
		bvb.add_child(bpb)

		var doc_tier := str(b_doc.get("tier_tag", "Neutral"))
		var doc_title := str(b_doc.get("title", "Drifting"))
		var doc_sum := str(b_doc.get("summary", ""))
		var d_col := Color(1.0, 0.82, 0.34) if doc_tier == "APEX" else (Color(0.45, 0.96, 0.72) if doc_tier == "Consensus" else ((Color(0.96, 0.76, 0.38) if b_lsc < 0.0 else Color(0.48, 0.90, 1.0)) if (doc_tier == "T1" or doc_tier == "T2") else Color(0.64, 0.72, 0.82)))
		var doc_pc := PanelContainer.new()
		var doc_sb := StyleBoxFlat.new()
		doc_sb.bg_color = Color(d_col.r, d_col.g, d_col.b, 0.10)
		doc_sb.border_color = Color(d_col.r, d_col.g, d_col.b, 0.45)
		doc_sb.set_border_width_all(1)
		doc_sb.set_corner_radius_all(3)
		doc_sb.content_margin_left = 7.0
		doc_sb.content_margin_right = 7.0
		doc_sb.content_margin_top = 4.0
		doc_sb.content_margin_bottom = 4.0
		doc_pc.add_theme_stylebox_override("panel", doc_sb)
		doc_pc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bvb.add_child(doc_pc)
		var doc_l := Label.new()
		doc_l.text = "[%s · %s] %s" % [doc_tier, doc_title, doc_sum]
		doc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		doc_l.add_theme_font_size_override("font_size", 11)
		doc_l.add_theme_color_override("font_color", d_col)
		doc_l.tooltip_text = doc_l.text
		doc_l.mouse_filter = Control.MOUSE_FILTER_PASS
		doc_pc.add_child(doc_l)

		var hint_l: Label = Label.new()
		hint_l.clip_text = true
		hint_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		hint_l.add_theme_font_size_override("font_size", 10)
		if doc_tier == "APEX":
			hint_l.text = "APEX DOCTRINE ACTIVE"
			hint_l.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42))
		elif doc_tier == "T2":
			hint_l.text = "Next Tier: Shift ±90 for APEX Doctrine"
			hint_l.add_theme_color_override("font_color", Color(0.64, 0.74, 0.86))
		elif doc_tier == "T1":
			hint_l.text = "Next Tier: ±70 for T2 · ±90 for APEX"
			hint_l.add_theme_color_override("font_color", Color(0.64, 0.74, 0.86))
		else:
			var l_hint: String = str(b_axis.get("left_tag", ""))
			if l_hint == "":
				l_hint = str(b_axis.get("left", "Left"))
			var r_hint: String = str(b_axis.get("right_tag", ""))
			if r_hint == "":
				r_hint = str(b_axis.get("right", "Right"))
			hint_l.text = "Next Tier: Shift ±35 for T1 (%s / %s)" % [l_hint, r_hint]
			hint_l.add_theme_color_override("font_color", Color(0.64, 0.74, 0.86))
		hint_l.tooltip_text = hint_l.text
		hint_l.mouse_filter = Control.MOUSE_FILTER_PASS
		bvb.add_child(hint_l)

		# Bottom Row (FULL WIDTH underneath portrait+header): ◀ Wing + _LeanTugBar + Wing ▶
		if not b_axis.is_empty():
			var l_wing := str(b_axis.get("left", "Left"))
			var r_wing := str(b_axis.get("right", "Right"))
			var l_tag := str(b_axis.get("left_tag", ""))
			var r_tag := str(b_axis.get("right_tag", ""))
			var wing_now := r_wing if b_lsc >= 20.0 else (l_wing if b_lsc <= -20.0 else "Balanced")
			var cap_bid := bid
			var lhb := HBoxContainer.new()
			lhb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lhb.size_flags_vertical = Control.SIZE_SHRINK_END
			lhb.add_theme_constant_override("separation", 4)
			b_outer.add_child(lhb)
			var dir_status := ("Cooldown: %dd remaining" % ceili(dir_cd)) if dir_cd > 0.5 else (("Requires %d Cr" % roundi(DomesticFactionsType.DIRECTIVE_COST_CR)) if dir_cr < DomesticFactionsType.DIRECTIVE_COST_CR else "Ready")
			var left_btn := Button.new()
			left_btn.flat = false
			left_btn.custom_minimum_size = Vector2(0.0, 26.0)
			left_btn.text = ("◀ %s" % l_tag) if l_tag != "" else ("◀ %s" % l_wing)
			left_btn.disabled = not dir_ready
			left_btn.add_theme_font_size_override("font_size", 11)
			CicThemeType.apply_bold(left_btn)
			var l_col := Color(0.96, 0.76, 0.38) if b_lsc < -10.0 else Color(0.74, 0.84, 0.94)
			left_btn.add_theme_color_override("font_color", l_col)
			left_btn.add_theme_color_override("font_disabled_color", Color(l_col.r, l_col.g, l_col.b, 0.58))
			left_btn.tooltip_text = "Annual Policy Directive (%d Cr · 360d shared cooldown)\nNudge %s %.0f toward %s (-2%% loyalty friction).\nStatus: %s\n\n%s" % [
				roundi(DomesticFactionsType.DIRECTIVE_COST_CR), b_disp, -DomesticFactionsType.DIRECTIVE_SHIFT, l_wing, dir_status, DomesticFactionsType.wing_ladder_tooltip(bid, false)]
			left_btn.pressed.connect(func() -> void:
				var dres: Dictionary = DomesticFactionsType.issue_policy_directive(state, state.player_faction, cap_bid, -1)
				changed.emit(str(dres.get("msg", "")))
			)
			lhb.add_child(left_btn)

			var tug := _LeanTugBar.new(b_lsc)
			tug.custom_minimum_size = Vector2(36.0, 20.0)
			tug.tooltip_text = "%s Internal Pressure: %s (%+.0f)\nActive Doctrine: [%s · %s] %s\nThresholds: Consensus -24..+24 | T1 ±35 | T2 ±70 | APEX ±90\nLeft (-100): %s  |  Right (+100): %s\n%s" % [
				b_disp, wing_now, b_lsc, doc_tier, doc_title, doc_sum, l_wing, r_wing, str(b_axis.get("desc", ""))]
			lhb.add_child(tug)

			var right_btn := Button.new()
			right_btn.flat = false
			right_btn.custom_minimum_size = Vector2(0.0, 26.0)
			right_btn.text = ("%s ▶" % r_tag) if r_tag != "" else ("%s ▶" % r_wing)
			right_btn.disabled = not dir_ready
			right_btn.add_theme_font_size_override("font_size", 11)
			CicThemeType.apply_bold(right_btn)
			var r_col := Color(0.45, 0.92, 1.0) if b_lsc > 10.0 else Color(0.74, 0.84, 0.94)
			right_btn.add_theme_color_override("font_color", r_col)
			right_btn.add_theme_color_override("font_disabled_color", Color(r_col.r, r_col.g, r_col.b, 0.58))
			right_btn.tooltip_text = "Annual Policy Directive (%d Cr · 360d shared cooldown)\nNudge %s %+.0f toward %s (-2%% loyalty friction).\nStatus: %s\n\n%s" % [
				roundi(DomesticFactionsType.DIRECTIVE_COST_CR), b_disp, DomesticFactionsType.DIRECTIVE_SHIFT, r_wing, dir_status, DomesticFactionsType.wing_ladder_tooltip(bid, true)]
			right_btn.pressed.connect(func() -> void:
				var dres: Dictionary = DomesticFactionsType.issue_policy_directive(state, state.player_faction, cap_bid, 1)
				changed.emit(str(dres.get("msg", "")))
			)
			lhb.add_child(right_btn)

			var cap_tug: _LeanTugBar = tug
			left_btn.mouse_entered.connect(func() -> void:
				cap_tug.set_preview_shift(-DomesticFactionsType.DIRECTIVE_SHIFT)
			)
			left_btn.mouse_exited.connect(func() -> void:
				cap_tug.set_preview_shift(0.0)
			)
			right_btn.mouse_entered.connect(func() -> void:
				cap_tug.set_preview_shift(DomesticFactionsType.DIRECTIVE_SHIFT)
			)
			right_btn.mouse_exited.connect(func() -> void:
				cap_tug.set_preview_shift(0.0)
			)

	# Sub-view 2: Active WAC Inquiry + Admiralty Mandates + 4 Admiralty Petitions
	CicWidgetsType.clear_children(petitions_box)
	var ch_d: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var inqs_arr: Array = ch_d.get("inquiries", [])
	var mand_arr: Array = df.get("mandates", [])
	var attn_cnt: int = inqs_arr.size() + mand_arr.size()
	if mandates_view_btn != null:
		mandates_view_btn.text = ("Mandates & Petitions (%d)" % attn_cnt) if attn_cnt > 0 else "Mandates & Petitions"
	_update_politics_subview()
	if mandates_hdr_lbl != null:
		if attn_cnt > 0:
			mandates_hdr_lbl.text = "INQUIRIES (%d) · MANDATES (%d / 2) · GOVERNMENT PETITIONS" % [inqs_arr.size(), mand_arr.size()]
		else:
			mandates_hdr_lbl.text = "ADMIRALTY PETITIONS TO GOVERNMENT (No Active Inquiries or Mandates)"
	if not inqs_arr.is_empty():
		var inq: Dictionary = inqs_arr[0]
		var inq_id := str(inq.get("id", ""))
		var inq_oid := str(inq.get("officer_id", ""))
		var odos: Dictionary = SpotlightChronicleType.resolve_officer_dossier(state, inq_oid)
		var icard := PanelContainer.new()
		icard.add_theme_stylebox_override("panel", _card_style(Color(0.98, 0.74, 0.34, 0.88)))
		petitions_box.add_child(icard)
		var i_outer := VBoxContainer.new()
		i_outer.add_theme_constant_override("separation", 5)
		icard.add_child(i_outer)
		var ihdr_l := Label.new()
		ihdr_l.text = "★ POLITICAL INQUIRY: %s  (%dd left)" % [str(inq.get("title", "Inquiry")), ceili(maxf(0.0, float(inq.get("days_left", 0.0))))]
		ihdr_l.add_theme_font_size_override("font_size", 11)
		ihdr_l.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
		CicThemeType.apply_bold(ihdr_l)
		i_outer.add_child(ihdr_l)
		if not odos.is_empty():
			var o_row := HBoxContainer.new()
			o_row.add_theme_constant_override("separation", 8)
			i_outer.add_child(o_row)
			var o_grade: String = str(odos.get("grade", "VETERAN"))
			var o_role: String = str(odos.get("role", "CO"))
			var o_col: Color = Color(1.0, 0.84, 0.36) if (o_grade == "ELITE" or bool(odos.get("is_fsl", false))) else (Color(0.45, 0.96, 0.76) if o_grade == "VETERAN" else Color(0.58, 0.86, 1.0))
			var o_pf := PortraitFrameType.new()
			var o_name_full: String = "%s %s" % [str(odos.get("rank_title", "Officer")), str(odos.get("name", "Officer"))]
			o_pf.configure(str(odos.get("portrait_id", "")), pf, o_name_full, o_col, Vector2(68.0, 85.0), bool(odos.get("scarred", false)), o_grade == "ELITE", false, inq_oid)
			var rib_t: String = "FSL" if bool(odos.get("is_fsl", false)) else ("RADM" if o_role == "ADM" else o_grade)
			o_pf.set_ribbon(rib_t, o_col)
			var dos_lines: Array = [
				{"text": "Assignment: %s" % str(odos.get("assignment", "Active Duty")), "color": Color(0.74, 0.90, 1.0)},
				{"text": "Grade: %s · Alignment: %s%s" % [o_grade, str(odos.get("alignment", "Non-Aligned")), (" · Personality: %s" % str(odos.get("personality", ""))) if str(odos.get("personality", "")) != "" else ""], "color": o_col},
			]
			if bool(odos.get("is_fsl", false)):
				dos_lines.append({"text": "Trait: %s — %s" % [str(odos.get("fsl_trait", "")), str(odos.get("fsl_summary", ""))], "color": Color(0.52, 1.0, 0.78)})
			else:
				var o_bat: int = int(odos.get("battles", 0))
				var o_w: int = int(odos.get("wins", 0))
				var o_l: int = int(odos.get("losses", 0))
				var o_xp: int = int(odos.get("xp", 0))
				var rec_txt: String = ("%dW-%dL" % [o_w, o_l]) if (o_w + o_l) > 0 else "No recorded engagements"
				dos_lines.append({"text": "Combat Record: %d Battles (%s) · XP: %d" % [o_bat, rec_txt, o_xp], "color": Color(0.84, 0.92, 0.98)})
				if str(odos.get("doctrine_label", "")) != "":
					dos_lines.append({"text": "Flag Doctrine (%s): %s" % [str(odos.get("doctrine_label", "")), str(odos.get("doctrine_summary", ""))], "color": Color(0.52, 1.0, 0.78)})
				if str(odos.get("perk", "")) != "":
					dos_lines.append({"text": "Signature Perk: %s" % str(odos.get("perk", "")), "color": Color(0.45, 1.0, 0.72)})
				if str(odos.get("drawback", "")) != "":
					dos_lines.append({"text": "Drawback: %s" % str(odos.get("drawback", "")), "color": Color(1.0, 0.66, 0.44)})
				var tr_arr: Array = odos.get("traits", []) as Array
				if not tr_arr.is_empty():
					dos_lines.append({"text": "Traits: %s" % ", ".join(PackedStringArray(tr_arr)), "color": Color(0.68, 0.94, 1.0)})
			var ties_arr: Array = odos.get("ties", []) as Array
			if not ties_arr.is_empty():
				dos_lines.append({"text": "Political Ties: %s" % " · ".join(PackedStringArray(ties_arr)), "color": Color(1.0, 0.86, 0.48)})
			for tl_v in (odos.get("timeline", []) as Array):
				if typeof(tl_v) == TYPE_DICTIONARY:
					dos_lines.append({"text": "[%s] %s" % [str((tl_v as Dictionary).get("date", "")), str((tl_v as Dictionary).get("text", ""))], "color": Color(0.72, 0.80, 0.90)})
			o_pf.set_dossier({
				"title": o_name_full,
				"subtitle": "%s · %s" % [str(odos.get("assignment", "Active Duty")), str(odos.get("rarity", "Standard"))],
				"meta": "Click outside or ESC to close · %s" % str(odos.get("alignment", "Non-Aligned")),
				"portrait_caption": rib_t,
				"stats": dos_lines,
			})
			o_row.add_child(o_pf)
			var o_vb := VBoxContainer.new()
			o_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			o_vb.add_theme_constant_override("separation", 2)
			o_row.add_child(o_vb)
			var o_id_l := Label.new()
			var cas_tag := ""
			if str(odos.get("casualty", "")) == "wia":
				cas_tag = " [WIA %dmo]" % int(odos.get("wia_months", 1))
			elif str(odos.get("casualty", "")) == "kia":
				cas_tag = " [KIA]"
			var scar_tag := " [SCARRED]" if bool(odos.get("scarred", false)) else ""
			var align_tag := " [%s]" % str(odos.get("alignment", "")) if str(odos.get("alignment", "Non-Aligned")) != "Non-Aligned" else ""
			o_id_l.text = "%s · %s%s%s%s" % [o_name_full, o_grade, align_tag, scar_tag, cas_tag]
			o_id_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			o_id_l.add_theme_font_size_override("font_size", 11)
			o_id_l.add_theme_color_override("font_color", o_col)
			CicThemeType.apply_bold(o_id_l)
			o_vb.add_child(o_id_l)
			var o_loc_l := Label.new()
			var stat_parts := PackedStringArray()
			stat_parts.append(str(odos.get("assignment", "Active Duty")))
			if str(odos.get("personality", "")) != "":
				stat_parts.append("Personality: %s" % str(odos.get("personality", "")))
			if not bool(odos.get("is_fsl", false)):
				var b_cnt: int = int(odos.get("battles", 0))
				var w_cnt: int = int(odos.get("wins", 0))
				var l_cnt: int = int(odos.get("losses", 0))
				var rec_s: String = ("%dB (%dW-%dL)" % [b_cnt, w_cnt, l_cnt]) if (w_cnt + l_cnt) > 0 else ("%d Battles" % b_cnt)
				stat_parts.append("%s · %d XP" % [rec_s, int(odos.get("xp", 0))])
			o_loc_l.text = "  ·  ".join(stat_parts)
			o_loc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			o_loc_l.add_theme_font_size_override("font_size", 10)
			o_loc_l.add_theme_color_override("font_color", Color(0.76, 0.90, 1.0))
			o_vb.add_child(o_loc_l)
			var bonus_parts := PackedStringArray()
			if bool(odos.get("is_fsl", false)):
				bonus_parts.append("%s (%s)" % [str(odos.get("fsl_trait", "")), str(odos.get("fsl_summary", ""))])
			else:
				if str(odos.get("doctrine_label", "")) != "":
					bonus_parts.append("Flag: %s (%s)" % [str(odos.get("doctrine_label", "")), str(odos.get("doctrine_summary", ""))])
				if str(odos.get("perk", "")) != "":
					bonus_parts.append("Perk: %s" % str(odos.get("perk", "")))
				if str(odos.get("drawback", "")) != "":
					bonus_parts.append("Drawback: %s" % str(odos.get("drawback", "")))
				var o_tr_arr: Array = odos.get("traits", []) as Array
				if not o_tr_arr.is_empty():
					bonus_parts.append("Traits: %s" % ", ".join(PackedStringArray(o_tr_arr)))
			if not ties_arr.is_empty():
				bonus_parts.append("Ties: %s" % " · ".join(PackedStringArray(ties_arr)))
			if not bonus_parts.is_empty():
				var o_bon_l := Label.new()
				o_bon_l.text = "  |  ".join(bonus_parts)
				o_bon_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				o_bon_l.add_theme_font_size_override("font_size", 10)
				o_bon_l.add_theme_color_override("font_color", Color(0.56, 0.96, 0.80))
				o_vb.add_child(o_bon_l)
			var o_tip_l := Label.new()
			o_tip_l.text = "Click portrait for full Service Chronicle & Battle Record"
			o_tip_l.add_theme_font_size_override("font_size", 9)
			o_tip_l.add_theme_color_override("font_color", Color(0.60, 0.72, 0.84))
			o_vb.add_child(o_tip_l)
		var iwant := Label.new()
		iwant.text = "%s  %s" % [str(inq.get("want", "")), str(inq.get("obstacle", ""))]
		iwant.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		iwant.add_theme_font_size_override("font_size", 10)
		iwant.add_theme_color_override("font_color", Color(0.84, 0.90, 0.96))
		i_outer.add_child(iwant)
		var ibrow := HBoxContainer.new()
		ibrow.add_theme_constant_override("separation", 4)
		i_outer.add_child(ibrow)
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
			)
			ibrow.add_child(ib)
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
		mtl.text = "ADMIRALTY MANDATE: %s  [%s · %dd left]" % [str(md.get("title", "Mandate")), mb_name, m_rem]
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
	for pet_id in PoliticsType.PETITION_ORDER:
		var pid := str(pet_id)
		var pdef: Dictionary = PoliticsType.PETITION_DEFS[pid]
		var req_f := str(pdef.get("requires_faction", ""))
		if req_f != "" and req_f != pf:
			continue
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
	if petitions_pager != null:
		petitions_pager.sync_pages()


func _polity_boon_pills(sid: String, tier: String) -> Array:
	match sid:
		"grayson":
			if tier == "friendly":
				return [["bures", "+10% Def/Msl · +8% Prop", "Friendly Boon (50 Inf): +10% BuRes Defenses/Missiles RP & +8% Propulsion RP (Grayson Compensator Lend-Lease)"]]
			elif tier == "ally":
				return [
					["shield_check", "+15% Armor · +5% Accel", "Ally Boon (100 Inf): +15% Tactical Sidewall & Hull Armor + +5% Tactical Accel (High-G Compensators)"],
					["bures", "+20% Def/Msl · +15% Prop", "+20% BuRes Defenses/Missiles RP & +15% Propulsion RP"],
					["bupers", "+1 Vet CO/yr", "+1 Free Veteran Officer per year"],
				]
		"erewhon":
			if tier == "friendly":
				return [["credits", "+9% Trade Cr", "Friendly Boon (50 Inf): +9% Monthly Trade Credits"]]
			elif tier == "ally":
				return [
					["credits", "+18% Trade Cr", "Ally Boon (100 Inf): +18% Monthly Trade Credits"],
					["credits", "+150 Cr/yr", "+150 Cr/yr Tariff Grant"],
					["dock_ring", "Docking", "Friendly Fleet Resupply & Docking"],
				]
		"zanzibar":
			if tier == "friendly":
				return [["spares", "+12% Spares", "Friendly Boon (50 Inf): +12% Empire-wide Spares Production"]]
			elif tier == "ally":
				return [
					["spares", "+25% Spares", "Ally Boon (100 Inf): +25% Empire-wide Spares Production"],
					["bulog", "+15% Convoy Spd", "+15% Military Convoy Speed"],
					["dock_ring", "Docking", "Friendly Fleet Resupply & Docking"],
				]
		"alizon":
			if tier == "friendly":
				return [["bures", "+10% Sensors RP", "Friendly Boon (50 Inf): +10% BuRes Sensors/Comms RP"]]
			elif tier == "ally":
				return [
					["oni", "+20% ONI Odds", "Ally Boon (100 Inf): +20% ONI Covert Op Success"],
					["bures", "+20% Sensors RP", "+20% BuRes Sensors/Comms RP"],
					["dock_ring", "Docking", "Friendly Fleet Resupply & Docking"],
				]
		"trevors_star":
			if tier == "friendly":
				return [["bupers", "+15 Grads/yr", "Friendly Boon (50 Inf): +15 Annual Naval Academy Graduates/yr"]]
			elif tier == "ally":
				return [
					["bupers", "+35 Grads/yr", "Ally Boon (100 Inf): +35 Annual Naval Academy Graduates/yr"],
					["crew", "+15% Crew Eff.", "+15% Crew Combat Effectiveness"],
					["dock_ring", "Docking", "Friendly Fleet Resupply & Docking"],
				]
		"torch":
			if tier == "friendly":
				return [["missiles", "+12% Spec Msl", "Friendly Boon (50 Inf): +12% Stealth & EW Missile Production"]]
			elif tier == "ally":
				return [
					["missiles", "+25% Spec Msl", "Ally Boon (100 Inf): +25% Stealth & EW Missile Production"],
					["skirmish", "+20% Boarding", "+20% Marine Boarding Strength"],
					["dock_ring", "Docking", "Friendly Fleet Resupply & Docking"],
				]
	return []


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
	CicWidgetsType.clear_children(polities_box)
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
		var q: Dictionary = mp.get("active_quest", {})
		var qk := str(q.get("kind", ""))
		var quest_ready := (status_s == "independent" and not is_hostile and (qk == "deliver_spares" or qk == "deliver_missiles"))

		var border_c := Color(0.32, 0.68, 0.92, 0.78)
		if is_hostile:
			border_c = Color(1.0, 0.38, 0.34, 0.88)
		elif quest_ready:
			border_c = Color(1.0, 0.80, 0.30, 0.92)
		elif is_ally:
			border_c = Color(0.45, 1.0, 0.72, 0.90)
		elif status_s == "conquered":
			border_c = Color(0.50, 0.56, 0.64, 0.65)

		var pc := PanelContainer.new()
		pc.clip_contents = true
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var mp_glow: float = 0.28 if quest_ready else (0.20 if is_ally else (0.26 if is_hostile else 0.0))
		var card_sb: StyleBoxFlat = CicWidgetsType.make_card_style(border_c, mp_glow, 3 if (quest_ready or is_ally or is_hostile) else 1, 10.0, 6.0)
		pc.add_theme_stylebox_override("panel", card_sb)
		polities_box.add_child(pc)

		var p_row := HBoxContainer.new()
		p_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		p_row.add_theme_constant_override("separation", 10)
		pc.add_child(p_row)

		# Left flush full-height 4:5 PortraitFrame with built-in status ribbon
		var mp_frame := PortraitFrameType.new()
		mp_frame.configure(str(pdef.get("portrait_id", "")), "", str(pdef.get("short", sid)), border_c, Vector2(116.0, 145.0), is_hostile, is_ally, false, sid)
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

		var ribbon_txt := "INDEPENDENT"
		var ribbon_col := Color(0.60, 0.86, 1.0)
		if is_hostile:
			ribbon_txt = "AT WAR"
			ribbon_col = Color(1.0, 0.45, 0.38)
		elif status_s == "conquered":
			ribbon_txt = "CONQUERED"
			ribbon_col = Color(0.62, 0.68, 0.76)
		elif is_ally:
			ribbon_txt = "ALLY"
			ribbon_col = Color(0.45, 1.0, 0.72)
		elif quest_ready:
			ribbon_txt = "QUEST READY"
			ribbon_col = Color(1.0, 0.82, 0.34)
		elif my_inf >= 50.0:
			ribbon_txt = "FRIENDLY"
			ribbon_col = Color(0.45, 0.94, 0.88)
		mp_frame.set_ribbon(ribbon_txt, ribbon_col)
		p_row.add_child(mp_frame)

		# Right Telemetry Column
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 4)
		p_row.add_child(vb)

		# 1. Tinted Header Strip
		var mp_hdr_strip := CicWidgetsType.make_header_strip(border_c, 8.0, 3.0)
		vb.add_child(mp_hdr_strip)
		var top_h := HBoxContainer.new()
		top_h.add_theme_constant_override("separation", 6)
		mp_hdr_strip.add_child(top_h)

		var name_l := Label.new()
		name_l.text = str(pdef["name"])
		name_l.clip_text = true
		name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.add_theme_font_size_override("font_size", 14)
		name_l.add_theme_color_override("font_color", Color(0.45, 1.0, 0.72) if is_ally else (Color(1.0, 0.45, 0.38) if is_hostile else Color(0.94, 0.98, 1.0)))
		CicThemeType.apply_bold(name_l)
		top_h.add_child(name_l)

		var badge_txt := str(sys_d.get("name", str(pdef.get("short", sid))))
		var badge_col := Color(0.42, 0.84, 1.0)
		if status_s == "conquered":
			var conq_owner := str(sys_d.get("owner", ""))
			var conq_short := str((StrategicStateType.FACTION_DEFS.get(conq_owner, {}) as Dictionary).get("short", conq_owner))
			badge_txt = "CONQ: %s" % conq_short
			badge_col = Color(0.56, 0.62, 0.70)
		elif is_ally:
			badge_txt = "ALLY"
			badge_col = Color(0.45, 1.0, 0.72)
		elif patron != "":
			var pat_short := str((StrategicStateType.FACTION_DEFS.get(patron, {}) as Dictionary).get("short", patron))
			badge_txt = "PATRON: %s" % pat_short
			badge_col = Color(1.0, 0.78, 0.36)
		elif is_hostile:
			badge_txt = "AT WAR"
			badge_col = Color(1.0, 0.38, 0.34)
		var badge_pill := CicWidgetsType.make_stat_pill("", badge_txt, badge_col, "Star System: %s" % str(sys_d.get("name", sid)), status_s != "conquered")
		top_h.add_child(badge_pill)

		var lead_riv := ""
		var lead_fid := ""
		var lead_v := 0.0
		var lead_col := Color(1.0, 0.46, 0.36)
		if status_s == "independent":
			var inf_map: Dictionary = mp.get("influence", {})
			for rf in StrategicStateType.PLAYABLE_FACTIONS:
				var rf_s := str(rf)
				var rf_v := float(inf_map.get(rf_s, 0.0))
				if rf_s != pf and rf_v > lead_v:
					lead_v = rf_v
					lead_fid = rf_s
			if lead_fid != "":
				var ldef: Dictionary = StrategicStateType.FACTION_DEFS.get(lead_fid, {})
				lead_riv = str(ldef.get("short", lead_fid))
				var raw_col: Variant = ldef.get("color", Color(1.0, 0.46, 0.36))
				if raw_col is Color:
					lead_col = raw_col as Color
			var inf_l := Label.new()
			inf_l.text = "%d / 100" % roundi(my_inf)
			inf_l.add_theme_font_size_override("font_size", 14)
			inf_l.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
			CicThemeType.apply_bold(inf_l)
			top_h.add_child(inf_l)
			if lead_v >= 10.0:
				var riv_l := Label.new()
				riv_l.text = "[%s %d]" % [lead_riv, roundi(lead_v)]
				riv_l.add_theme_font_size_override("font_size", 11)
				riv_l.add_theme_color_override("font_color", lead_col)
				riv_l.tooltip_text = "Leading Rival Influence: %s (%d / 100)" % [lead_riv, roundi(lead_v)]
				top_h.add_child(riv_l)

		# 2. Visual Milestone Bar
		var fill_c := Color(0.45, 1.0, 0.72) if is_ally else (Color(1.0, 0.38, 0.34) if is_hostile else (Color(0.50, 0.56, 0.64) if status_s == "conquered" else Color(0.36, 0.86, 1.0)))
		var bar_val := my_inf if status_s == "independent" else 0.0
		var bar_lead_v := lead_v if status_s == "independent" else 0.0
		var mbar := CicWidgetsType.MilestoneBar.new(bar_val, bar_lead_v, lead_riv, lead_col, fill_c)
		if status_s == "conquered":
			mbar.tooltip_text = "Subjugated by force — Patron Boons permanently lost.\nDirect system Credits/Missiles/Spares yield goes to its conqueror."
		else:
			var riv_tip := (" · Rival %s: %d" % [lead_riv, roundi(lead_v)]) if lead_v >= 10.0 else ""
			mbar.tooltip_text = "Our Influence: %d / 100%s\n• Friendly (50 Inf): %s\n• Ally (100 Inf): %s + Fleet Docking" % [
				roundi(my_inf), riv_tip, str(pdef.get("friendly_summary", "")), str(pdef.get("ally_summary", ""))]
		vb.add_child(mbar)

		# 3. Next-Milestone Pill Row (single fixed row, max 3 pills, NO wrapping)
		var pill_row := HBoxContainer.new()
		pill_row.add_theme_constant_override("separation", 5)
		vb.add_child(pill_row)
		if status_s == "conquered":
			pill_row.add_child(CicWidgetsType.make_stat_pill("", "Subjugated · Direct System Output Only", Color(0.56, 0.62, 0.70), "Subjugated by force — Patron Boon permanently lost (star system yields direct Credits/Missiles/Spares to its conqueror).", false))
		elif is_ally:
			var ally_lbl := Label.new()
			ally_lbl.text = "ALLY:"
			ally_lbl.add_theme_font_size_override("font_size", 11)
			ally_lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.72))
			CicThemeType.apply_bold(ally_lbl)
			pill_row.add_child(ally_lbl)
			for p_item in _polity_boon_pills(sid, "ally"):
				var p_arr: Array = p_item
				pill_row.add_child(CicWidgetsType.make_stat_pill(str(p_arr[0]), str(p_arr[1]), Color(0.45, 1.0, 0.72), str(p_arr[2]), true))
		elif my_inf >= 50.0:
			var next_lbl := Label.new()
			next_lbl.text = "NEXT 100:"
			next_lbl.add_theme_font_size_override("font_size", 11)
			next_lbl.add_theme_color_override("font_color", Color(0.45, 0.92, 1.0))
			CicThemeType.apply_bold(next_lbl)
			pill_row.add_child(next_lbl)
			for p_item in _polity_boon_pills(sid, "ally"):
				var p_arr: Array = p_item
				var friendly_note := "Friendly Boon ACTIVE: %s\n\n%s" % [str(pdef.get("friendly_summary", "")), str(p_arr[2])]
				pill_row.add_child(CicWidgetsType.make_stat_pill(str(p_arr[0]), str(p_arr[1]), Color(0.45, 0.92, 1.0), friendly_note, false))
		else:
			var next50_lbl := Label.new()
			next50_lbl.text = "NEXT 50:"
			next50_lbl.add_theme_font_size_override("font_size", 11)
			next50_lbl.add_theme_color_override("font_color", Color(0.45, 0.92, 1.0))
			CicThemeType.apply_bold(next50_lbl)
			pill_row.add_child(next50_lbl)
			for p_item in _polity_boon_pills(sid, "friendly"):
				var p_arr: Array = p_item
				pill_row.add_child(CicWidgetsType.make_stat_pill(str(p_arr[0]), str(p_arr[1]), Color(0.45, 0.92, 1.0), str(p_arr[2]), false))
			var next_tag_l := Label.new()
			next_tag_l.text = "(100: Full Ally + Dock)"
			next_tag_l.add_theme_font_size_override("font_size", 11)
			next_tag_l.add_theme_color_override("font_color", Color(0.62, 0.70, 0.80))
			next_tag_l.mouse_filter = Control.MOUSE_FILTER_PASS
			next_tag_l.tooltip_text = "Ally Boon (100 Inf): %s + Fleet Docking" % str(pdef.get("ally_summary", ""))
			pill_row.add_child(next_tag_l)

		# 4. Compact 1-Line Quest Strip / Flavor Voice Line (absorbs spare vertical height)
		var mid_box := VBoxContainer.new()
		mid_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		mid_box.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_child(mid_box)

		var cap_sid := sid
		var cap_mbar: CicWidgetsType.MilestoneBar = mbar
		if status_s == "independent" and not q.is_empty():
			var q_box := PanelContainer.new()
			var q_sb := StyleBoxFlat.new()
			q_sb.bg_color = Color(0.11, 0.08, 0.025, 0.85)
			q_sb.border_color = Color(1.0, 0.80, 0.30, 0.88) if quest_ready else Color(0.88, 0.68, 0.28, 0.60)
			q_sb.set_border_width_all(1)
			q_sb.set_corner_radius_all(3)
			q_sb.content_margin_left = 8.0
			q_sb.content_margin_right = 8.0
			q_sb.content_margin_top = 6.0
			q_sb.content_margin_bottom = 6.0
			q_box.add_theme_stylebox_override("panel", q_sb)
			mid_box.add_child(q_box)

			var q_hb := HBoxContainer.new()
			q_hb.add_theme_constant_override("separation", 6)
			q_box.add_child(q_hb)

			var q_rem := ceili(maxf(0.0, float(q.get("expires_day", 0.0)) - float(state.day_float)))
			var q_prog := ""
			if qk == "patrol_orbit":
				q_prog = " (%.0f/%.0fd)" % [float(q.get("progress", 0.0)), float(q.get("need_amt", 15))]
			var reward_inf := int(q.get("reward_inf", 35))
			var ql := Label.new()
			ql.text = "QUEST (%dd): %s%s → +%d Inf" % [q_rem, str(q.get("desc", "")), q_prog, reward_inf]
			ql.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ql.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ql.add_theme_font_size_override("font_size", 12)
			ql.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
			ql.tooltip_text = "%s — %s" % [str(q.get("title", "")), str(q.get("desc", ""))]
			q_hb.add_child(ql)

			if quest_ready:
				var lc_mod: Script = state.LogisticsConvoysType if (state != null and "LogisticsConvoysType" in state) else _logistics_convoys_cached()
				var active_del: Dictionary = lc_mod.active_polity_delivery_convoy(state, state.player_faction, cap_sid)
				var del_btn := Button.new()
				if not active_del.is_empty():
					var eta_del: float = float(lc_mod.remaining_convoy_eta_days(state, active_del))
					var st_del := "Consolidating" if str(active_del.get("status", "")) == "consolidating" else "En Route"
					del_btn.text = "%s (~%dd)" % [st_del, roundi(eta_del)]
					del_btn.disabled = true
					del_btn.modulate = Color(0.55, 0.90, 1.0)
					del_btn.tooltip_text = "%s is %s to %s (ETA ~%.0fd). Watch for pirates or hostile fleets along its route!" % [
						str(active_del.get("name", "Transport")), st_del.to_lower(), str(pdef.get("name", cap_sid)), eta_del]
				else:
					del_btn.text = "Dispatch (+%d)" % reward_inf
					del_btn.modulate = Color(0.45, 1.0, 0.72)
					del_btn.tooltip_text = "Dispatch a physical supply transport from your nearest stocked depot (or consolidate across depots if needed). Vulnerable to pirates and hostile fleets en route; partial deliveries grant commensurate rewards."
					del_btn.pressed.connect(func() -> void:
						_confirm_subjugate_sid = ""
						var res := MinorPolitiesType.fulfill_delivery_quest(state, state.player_faction, cap_sid)
						changed.emit(str(res.get("msg", "")))
					)
				del_btn.custom_minimum_size = Vector2(0.0, 24.0)
				del_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				CicThemeType.apply_bold(del_btn)
				var cap_q_inf := float(reward_inf)
				del_btn.mouse_entered.connect(func() -> void:
					cap_mbar.set_preview_delta(cap_q_inf)
				)
				del_btn.mouse_exited.connect(func() -> void:
					cap_mbar.set_preview_delta(0.0)
				)
				q_hb.add_child(del_btn)
		else:
			var flav_l := Label.new()
			flav_l.text = str(pdef.get("flavor", ""))
			flav_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			flav_l.add_theme_font_size_override("font_size", 11)
			flav_l.add_theme_color_override("font_color", Color(0.68, 0.76, 0.86))
			mid_box.add_child(flav_l)

		# 5. Fixed-Height Footer Action Bar
		if status_s == "independent":
			var act_h := HBoxContainer.new()
			act_h.size_flags_vertical = Control.SIZE_SHRINK_END
			act_h.add_theme_constant_override("separation", 5)
			vb.add_child(act_h)

			var env_cd := MinorPolitiesType.envoy_cooldown_left(state, pf, sid)
			var env_btn := Button.new()
			env_btn.text = "Envoy %dd" % ceili(env_cd) if env_cd > 0.5 else "Envoy 80Cr (+14)"
			env_btn.disabled = is_hostile or env_cd > 0.5
			env_btn.custom_minimum_size = Vector2(0.0, 26.0)
			env_btn.add_theme_font_size_override("font_size", 11)
			CicThemeType.apply_bold(env_btn)
			env_btn.tooltip_text = "Send Diplomatic Envoy (80 Cr · 12d transit · +14 Inf · 60d cd)"
			env_btn.pressed.connect(func() -> void:
				_confirm_subjugate_sid = ""
				var res := MinorPolitiesType.send_envoy(state, state.player_faction, cap_sid)
				changed.emit(str(res.get("msg", "")))
			)
			if not env_btn.disabled:
				env_btn.mouse_entered.connect(func() -> void:
					cap_mbar.set_preview_delta(14.0)
				)
				env_btn.mouse_exited.connect(func() -> void:
					cap_mbar.set_preview_delta(0.0)
				)
			act_h.add_child(env_btn)

			var aid_cd := MinorPolitiesType.aid_cooldown_left(state, pf, sid)
			var aid_cr_btn := Button.new()
			aid_cr_btn.text = "Aid %dd" % ceili(aid_cd) if aid_cd > 0.5 else "Aid 150Cr (+22)"
			aid_cr_btn.disabled = is_hostile or aid_cd > 0.5
			aid_cr_btn.custom_minimum_size = Vector2(0.0, 26.0)
			aid_cr_btn.add_theme_font_size_override("font_size", 11)
			CicThemeType.apply_bold(aid_cr_btn)
			aid_cr_btn.tooltip_text = "Grant 150 Cr Aid (14d transit · +22 Inf · 90d cd)"
			aid_cr_btn.pressed.connect(func() -> void:
				_confirm_subjugate_sid = ""
				var res := MinorPolitiesType.send_aid(state, state.player_faction, cap_sid, "credits")
				changed.emit(str(res.get("msg", "")))
			)
			if not aid_cr_btn.disabled:
				aid_cr_btn.mouse_entered.connect(func() -> void:
					cap_mbar.set_preview_delta(22.0)
				)
				aid_cr_btn.mouse_exited.connect(func() -> void:
					cap_mbar.set_preview_delta(0.0)
				)
			act_h.add_child(aid_cr_btn)

			var aid_sp_btn := Button.new()
			aid_sp_btn.text = "Spr %dd" % ceili(aid_cd) if aid_cd > 0.5 else "50 Spr (+22)"
			aid_sp_btn.disabled = is_hostile or aid_cd > 0.5
			aid_sp_btn.custom_minimum_size = Vector2(0.0, 26.0)
			aid_sp_btn.add_theme_font_size_override("font_size", 11)
			CicThemeType.apply_bold(aid_sp_btn)
			aid_sp_btn.tooltip_text = "Send 50 Spares Aid (14d transit · +22 Inf · 90d cd)"
			aid_sp_btn.pressed.connect(func() -> void:
				_confirm_subjugate_sid = ""
				var res := MinorPolitiesType.send_aid(state, state.player_faction, cap_sid, "spares")
				changed.emit(str(res.get("msg", "")))
			)
			if not aid_sp_btn.disabled:
				aid_sp_btn.mouse_entered.connect(func() -> void:
					cap_mbar.set_preview_delta(22.0)
				)
				aid_sp_btn.mouse_exited.connect(func() -> void:
					cap_mbar.set_preview_delta(0.0)
				)
			act_h.add_child(aid_sp_btn)

			var act_spacer := Control.new()
			act_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			act_h.add_child(act_spacer)

			if not is_hostile:
				var sub_btn := Button.new()
				var armed := (_confirm_subjugate_sid == sid)
				sub_btn.text = "Confirm?" if armed else "⚔ War"
				sub_btn.modulate = Color(1.0, 0.34, 0.30) if armed else Color(1.0, 0.60, 0.50)
				sub_btn.custom_minimum_size = Vector2(0.0, 26.0)
				sub_btn.add_theme_font_size_override("font_size", 11)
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
	if polities_pager != null:
		polities_pager.sync_pages()


func _refresh_solarian_view(pf: String) -> void:
	if solarian_left_box == null or solarian_right_box == null or state == null:
		return
	CicWidgetsType.clear_children(solarian_left_box)
	CicWidgetsType.clear_children(solarian_right_box)
	var sc: Dictionary = SolarianCrisisType.ensure_crisis(state)
	var p_val: float = float(sc.get("ofs_pressure", 0.0))
	var tier: int = SolarianCrisisType.get_tier(state)
	var t_info: Dictionary = SolarianCrisisType.tier_info(tier)
	var t_col: Color = t_info.get("color", Color(0.55, 0.90, 1.0)) as Color
	var drift: float = SolarianCrisisType.monthly_drift_estimate(state)
	var tariff_m: float = SolarianCrisisType.trade_tariff_mult(state, pf)
	var tariff_pct: int = int(round((tariff_m - 1.0) * 100.0))
	var rd_m: float = SolarianCrisisType.grand_alliance_rd_mult(state, pf)
	var rd_pct: int = int(round((rd_m - 1.0) * 100.0))

	# LEFT 1: Solarian League OFS & Frontier Fleet Escalation Card
	var ofs_card := PanelContainer.new()
	ofs_card.add_theme_stylebox_override("panel", _card_style(t_col, true))
	solarian_left_box.add_child(ofs_card)
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 6)
	ofs_card.add_child(ov)
	var ohdr := HBoxContainer.new()
	ohdr.add_theme_constant_override("separation", 8)
	ov.add_child(ohdr)
	var otitle := Label.new()
	otitle.text = "SOLARIAN LEAGUE — OFFICE OF FRONTIER SECURITY (OFS)"
	otitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	otitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	otitle.add_theme_font_size_override("font_size", 13)
	otitle.add_theme_color_override("font_color", t_col)
	ohdr.add_child(otitle)
	var p_kowtow: bool = SolarianCrisisType.is_kowtowed(state, pf)
	var stance_tag: String = "KOW-TOWED" if p_kowtow else "DEFIANT"
	var obadge := Label.new()
	_style_ofs_badge(obadge, "TIER %d · %s (%d%%) · %s" % [tier, str(t_info.get("label", "")), int(round(p_val)), stance_tag], t_col)
	ohdr.add_child(obadge)

	var pbar := ProgressBar.new()
	pbar.min_value = 0.0
	pbar.max_value = 100.0
	pbar.value = p_val
	pbar.show_percentage = false
	pbar.custom_minimum_size = Vector2(0.0, 12.0)
	pbar.modulate = t_col
	ov.add_child(pbar)

	var odesc := Label.new()
	odesc.text = "%s  |  Monthly Drift: %+.1f%%/mo  |  Trade Impact: %+d%%  |  SLN Incursions Repelled: %d" % [
		str(t_info.get("summary", "")), drift, tariff_pct, int(sc.get("sln_incursions_repelled", 0))]
	odesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	odesc.add_theme_font_size_override("font_size", 11)
	odesc.add_theme_color_override("font_color", Color(0.84, 0.92, 0.98))
	ov.add_child(odesc)

	var sln_live: Array = SolarianCrisisType.active_sln_fleets(state)
	var sln_lbl := Label.new()
	if not sln_live.is_empty():
		var locs: PackedStringArray = PackedStringArray()
		for sf_v in sln_live:
			var sf: Dictionary = sf_v
			var sid_s: String = str(sf.get("system_id", ""))
			var sname_s: String = str((state.systems.get(sid_s, {}) as Dictionary).get("name", sid_s))
			locs.append("%s (%d ships @ %s)" % [str(sf.get("name", "SLN Fleet")), (sf.get("ships", []) as Array).size(), sname_s])
		sln_lbl.text = "ACTIVE SLN INVASION FLEETS (%d): %s — attacking all empires that refused to kow-tow!" % [sln_live.size(), ", ".join(locs)]
		sln_lbl.add_theme_color_override("font_color", Color(1.0, 0.48, 0.36))
	else:
		sln_lbl.text = "SLN Frontier Fleet Status: No active invasion squadrons on map (Tier 3 at 80%% OFS triggers 4X map invasion)."
		sln_lbl.add_theme_color_override("font_color", Color(0.70, 0.82, 0.92))
	sln_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sln_lbl.add_theme_font_size_override("font_size", 11)
	ov.add_child(sln_lbl)

	var oact := HBoxContainer.new()
	oact.add_theme_constant_override("separation", 8)
	ov.add_child(oact)
	var cd_left: int = int(ceil(SolarianCrisisType.envoy_cooldown_left(state)))
	var envoy_btn := Button.new()
	envoy_btn.text = "Send Old Chicago Envoy (-120 Cr, -16%% OFS)" if cd_left <= 0 else "Old Chicago Envoy (%dd cd)" % cd_left
	envoy_btn.disabled = (cd_left > 0)
	envoy_btn.modulate = Color(0.55, 0.95, 1.0)
	envoy_btn.tooltip_text = "Dispatch a diplomatic delegation to Old Chicago to pacify OFS mandarins (-16%% OFS Pressure, 90d cooldown)."
	envoy_btn.pressed.connect(func() -> void:
		var res: Dictionary = SolarianCrisisType.send_old_chicago_envoy(state)
		changed.emit(str(res.get("msg", "")))
	)
	oact.add_child(envoy_btn)
	var kt_btn := Button.new()
	if p_kowtow:
		kt_btn.text = "Repudiate OFS Tribute (Defy SLN)"
		kt_btn.modulate = Color(1.0, 0.62, 0.38)
		kt_btn.tooltip_text = "Break free from Old Chicago's tribute (+15%% OFS Pressure, +6%% Admiralty & Public). SLN Frontier Fleets will immediately turn hostile!"
		kt_btn.pressed.connect(func() -> void:
			var res: Dictionary = SolarianCrisisType.repudiate_kowtow(state)
			changed.emit(str(res.get("msg", "")))
		)
	else:
		kt_btn.text = "Kow-Tow to OFS (-15%% Trade)"
		kt_btn.disabled = (p_val < 45.0 and sln_live.is_empty())
		kt_btn.modulate = Color(0.98, 0.80, 0.42)
		kt_btn.tooltip_text = "Submit to Old Chicago's OFS demands (-15%% trade tribute, -8%% Admiralty, dissolves Grand Alliance) so SLN invasion fleets will not attack you. Available at >=45%% OFS Pressure or during invasion."
		kt_btn.pressed.connect(func() -> void:
			var res: Dictionary = SolarianCrisisType.kowtow_to_ofs(state)
			changed.emit(str(res.get("msg", "")))
		)
	oact.add_child(kt_btn)

	# LEFT 2: Talbott Cluster Annexation Crisis Card
	var tal_st: String = str(sc.get("talbott_status", "inactive"))
	var tal_card := PanelContainer.new()
	tal_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tal_card.add_theme_stylebox_override("panel", _card_style(Color(0.96, 0.78, 0.36, 0.85), true))
	solarian_left_box.add_child(tal_card)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 6)
	tal_card.add_child(tv)
	var ttitle := Label.new()
	ttitle.text = "TALBOTT CLUSTER ANNEXATION CRISIS (LYNX TERMINUS)"
	ttitle.add_theme_font_size_override("font_size", 13)
	ttitle.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	tv.add_child(ttitle)
	var tstatus := Label.new()
	tstatus.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tstatus.add_theme_font_size_override("font_size", 11)
	tstatus.add_theme_color_override("font_color", Color(0.84, 0.92, 0.98))
	if tal_st == "inactive" or tal_st == "unclaimed":
		tstatus.text = "Status: DORMANT — The Talbott Cluster constitutional plebiscite activates once OFS Pressure reaches 35% or the 1919 PD era arrives."
	elif tal_st == "plebiscite":
		tstatus.text = "Status: PLEBISCITE ACTIVE — Talbott Cluster delegates have petitioned to join your Star Empire to escape Solarian OFS debt-protectorship. Choose your constitutional response below."
	elif tal_st == "annexed":
		tstatus.text = "Status: ANNEXED QUADRANT — The Talbott Cluster is formally integrated into your Star Empire. Old Chicago's OFS mandarins remain bitterly resentful."
	else:
		tstatus.text = "Status: AUTONOMOUS PROTECTORATE — The Talbott Cluster operates under a free-port trade charter, enriching Verge commerce while limiting OFS provocation."
	tv.add_child(tstatus)

	if tal_st == "plebiscite":
		var tact := HBoxContainer.new()
		tact.add_theme_constant_override("separation", 8)
		tv.add_child(tact)
		var annex_btn := Button.new()
		annex_btn.text = "Annex Talbott (-150 Cr, +18%% OFS)"
		annex_btn.modulate = Color(0.55, 1.0, 0.72)
		annex_btn.tooltip_text = "Formally annex the Talbott Cluster (+6%% Public, +5%% Admiralty, claims Talbott if on map, +18%% OFS Pressure)."
		annex_btn.pressed.connect(func() -> void:
			var res: Dictionary = SolarianCrisisType.resolve_talbott_plebiscite(state, "annex")
			changed.emit(str(res.get("msg", "")))
		)
		tact.add_child(annex_btn)
		var prot_btn := Button.new()
		prot_btn.text = "Trade Protectorate (+50 Cr Net, +6%% OFS)"
		prot_btn.modulate = Color(0.55, 0.92, 1.0)
		prot_btn.tooltip_text = "Establish an Autonomous Trade Protectorate (+50 Cr net trade charter, +5%% Merchants, +6%% OFS Pressure)."
		prot_btn.pressed.connect(func() -> void:
			var res: Dictionary = SolarianCrisisType.resolve_talbott_plebiscite(state, "protectorate")
			changed.emit(str(res.get("msg", "")))
		)
		tact.add_child(prot_btn)

	# RIGHT: 1919/1921 PD Grand Alliance Coalition Panel
	var ga_card := PanelContainer.new()
	ga_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ga_card.add_theme_stylebox_override("panel", _card_style(Color(0.38, 0.86, 0.98, 0.86), true))
	solarian_right_box.add_child(ga_card)
	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 8)
	ga_card.add_child(gv)
	var gtitle := Label.new()
	gtitle.text = "1919/1921 PD GRAND ALLIANCE COALITION"
	gtitle.add_theme_font_size_override("font_size", 13)
	gtitle.add_theme_color_override("font_color", Color(0.58, 0.96, 1.0))
	gv.add_child(gtitle)
	var gsum := Label.new()
	var ga_members: Array = SolarianCrisisType.grand_alliance_members(state)
	gsum.text = "Active Coalition Allies: %d  |  Joint BuRes R&D Bonus: +%d%%  |  OFS Tariff Offset: +%d%% trade recovery" % [
		ga_members.size(), rd_pct, ga_members.size() * 4]
	gsum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gsum.add_theme_font_size_override("font_size", 11)
	gsum.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
	gv.add_child(gsum)

	for other_v in state.PLAYABLE_FACTIONS:
		var fid: String = str(other_v)
		if fid == pf or not state.empires.has(fid):
			continue
		var r_emp: Dictionary = state.empires[fid]
		var in_ga: bool = SolarianCrisisType.is_in_grand_alliance(state, fid)
		var rel: int = DiplomacyType.get_relation(state, pf, fid)
		var tr_s: String = DiplomacyType.get_treaty(state, pf, fid)
		var row_p := PanelContainer.new()
		row_p.add_theme_stylebox_override("panel", _card_style(Color(0.42, 1.0, 0.72, 0.85) if in_ga else Color(0.26, 0.44, 0.62, 0.72)))
		gv.add_child(row_p)
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 8)
		row_p.add_child(rh)
		var rv := VBoxContainer.new()
		rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rv.add_theme_constant_override("separation", 2)
		rh.add_child(rv)
		var rl := Label.new()
		var is_kt: bool = SolarianCrisisType.is_kowtowed(state, fid)
		var st_s: String = "KOW-TOWED" if is_kt else "DEFIANT"
		rl.text = "%s (%s) — Rel %+d · %s · [%s]" % [str(r_emp.get("name", fid)), str(r_emp.get("short", fid.to_upper())), rel, tr_s.capitalize(), st_s]
		rl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		rl.add_theme_font_size_override("font_size", 12)
		rl.add_theme_color_override("font_color", Color(0.98, 0.78, 0.42) if is_kt else (Color(0.55, 1.0, 0.76) if in_ga else Color(0.88, 0.94, 1.0)))
		rv.add_child(rl)
		var sub := Label.new()
		if in_ga:
			sub.text = "GRAND ALLIANCE MEMBER · Joint Sensor Pact & +6%% BuRes R&D active."
			sub.add_theme_color_override("font_color", Color(0.58, 0.96, 0.78))
		else:
			var chk: Dictionary = SolarianCrisisType.can_invite_grand_alliance(state, fid)
			sub.text = "Eligible for Grand Alliance Charter (+6%% R&D, -6%% OFS Pressure)." if bool(chk.get("ok", false)) else str(chk.get("msg", "Not eligible"))
			sub.add_theme_color_override("font_color", Color(0.74, 0.84, 0.94))
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub.add_theme_font_size_override("font_size", 11)
		rv.add_child(sub)
		if not in_ga:
			var chk2: Dictionary = SolarianCrisisType.can_invite_grand_alliance(state, fid)
			var inv_b := Button.new()
			inv_b.text = "Invite to Alliance"
			inv_b.disabled = not bool(chk2.get("ok", false))
			inv_b.modulate = Color(0.50, 1.0, 0.78)
			var cap_fid: String = fid
			inv_b.pressed.connect(func() -> void:
				var res: Dictionary = SolarianCrisisType.invite_grand_alliance(state, cap_fid)
				changed.emit(str(res.get("msg", "")))
			)
			rh.add_child(inv_b)


func _style_ofs_badge(lbl: Label, txt: String, col: Color) -> void:
	lbl.text = txt
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", col)
