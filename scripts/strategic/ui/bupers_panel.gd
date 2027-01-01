# Build 109 (Slice 2): BuPers UI Panel — Ship Wardroom, Officer Reserve, Rare COs & Crew Drills.
class_name BuPersPanel
extends VBoxContainer

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const HighCommandType = preload("res://scripts/strategic/high_command.gd")
const OfficerTraitsType = preload("res://scripts/combat/officer_traits.gd")
const OfficerPersonalityType = preload("res://scripts/combat/officer_personality.gd")
const SpotlightChronicleType = preload("res://scripts/strategic/spotlight_chronicle.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const StrategicIconsType = preload("res://scripts/strategic/ui/strategic_icons.gd")
const PortraitFrameType = preload("res://scripts/ui/portrait_frame.gd")
const CicPagedListType = preload("res://scripts/ui/cic_paged_list.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const OfficerMoraleType = preload("res://scripts/strategic/officer_morale.gd")

signal changed(msg: String)

var state: StrategicStateType
var _bound_state_id := 0
var selected_ship_uid := ""
var _jump_ship_page := false

var header_pills_box: HBoxContainer
var fsl_portrait: PortraitFrameType
var fsl_lbl: Label
var fsl_doctrine_box: HBoxContainer
var _spotlight_toggle_btn: Button
var _spotlight_panel: PanelContainer
var _spotlight_rt: RichTextLabel
var _spotlight_open := false
var tribunal_bar: PanelContainer
var tribunal_box: VBoxContainer
var academy_row: HBoxContainer
var ship_list_pager: CicPagedListType
var ship_list_box: VBoxContainer
var wardroom_title: Label
var wardroom_box: VBoxContainer
var reserve_pager: CicPagedListType
var reserve_box: VBoxContainer
var recall_vet_btn: Button
var cand_pager: CicPagedListType
var cand_box: VBoxContainer


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)


func _ready() -> void:
	_build_ui()


func _card_style(border: Color = Color(0.24, 0.48, 0.68, 0.7), pad_h: float = 8.0, pad_v: float = 6.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.09, 0.92)
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _grade_color(g: String) -> Color:
	match g:
		"ELITE": return Color(1.0, 0.86, 0.35)
		"VETERAN": return Color(0.45, 1.0, 0.68)
		"POOR": return Color(1.0, 0.52, 0.45)
	return Color(0.78, 0.88, 0.96)


func _make_trait_badge(trait_id: String) -> PanelContainer:
	var info: Dictionary = OfficerTraitsType.trait_badge_info(trait_id)
	var is_good := bool(info.get("good", false))
	var tint := Color(0.45, 0.96, 0.65) if is_good else Color(1.0, 0.52, 0.46)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.16, 0.11, 0.92) if is_good else Color(0.18, 0.06, 0.06, 0.92)
	sb.border_color = Color(0.32, 0.85, 0.55, 0.85) if is_good else Color(0.95, 0.42, 0.38, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 5.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", sb)
	pill.mouse_filter = Control.MOUSE_FILTER_STOP
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.tooltip_text = "%s (%s: %s)\nEffect: %s\nOrigin: %s" % [
		str(info.get("name", trait_id)),
		str(info.get("stat_label", "")),
		str(info.get("value", "")),
		str(info.get("effect", "")),
		str(info.get("how", "")),
	]
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(hb)
	var icon_tr := TextureRect.new()
	icon_tr.texture = StrategicIconsType.get_icon(str(info.get("icon", "trait_salvo")), tint)
	icon_tr.custom_minimum_size = Vector2(15.0, 15.0)
	icon_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(icon_tr)
	var val_lbl := Label.new()
	val_lbl.text = str(info.get("value", ""))
	val_lbl.add_theme_font_size_override("font_size", 11)
	val_lbl.add_theme_color_override("font_color", tint)
	val_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(val_lbl)
	return pill


func _make_fast_learner_badge(role: String) -> PanelContainer:
	var icon_tint := Color(0.45, 0.96, 1.0)
	var text_tint := Color(1.0, 0.90, 0.52)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.15, 0.20, 0.94)
	sb.border_color = Color(0.42, 0.86, 0.96, 0.88)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 5.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", sb)
	pill.mouse_filter = Control.MOUSE_FILTER_STOP
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if role == "CO":
		pill.tooltip_text = "Blank-Slate Potential (Fast Learner)\nThis un-traited AVG/VETERAN Commanding Officer learns faster in battle:\n• +1 bonus combat XP per battle toward VETERAN/ELITE promotion"
	else:
		pill.tooltip_text = "Blank-Slate Potential (Fast Learner)\nThis un-traited AVG/VETERAN officer learns faster in battle:\n• +1 bonus combat XP per battle\n• 38% chance per battle to earn a positive station trait (vs 20% for pre-traited officers)"
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(hb)
	var icon_tr := TextureRect.new()
	icon_tr.texture = StrategicIconsType.get_icon("trait_potential", icon_tint)
	icon_tr.custom_minimum_size = Vector2(15.0, 15.0)
	icon_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(icon_tr)
	var val_lbl := Label.new()
	val_lbl.text = "+XP" if role == "CO" else "+50%"
	val_lbl.add_theme_font_size_override("font_size", 11)
	val_lbl.add_theme_color_override("font_color", text_tint)
	val_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(val_lbl)
	return pill


func _build_ui() -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	add_child(top)
	header_pills_box = HBoxContainer.new()
	header_pills_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_pills_box.add_theme_constant_override("separation", 6)
	top.add_child(header_pills_box)

	academy_row = HBoxContainer.new()
	academy_row.add_theme_constant_override("separation", 6)
	top.add_child(academy_row)

	# Build 138 / 149: Government-Appointed First Space Lord Banner + Inline Spotlight Cast Toggle
	var fsl_p := PanelContainer.new()
	fsl_p.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(1.0, 0.84, 0.34, 0.86), 0.20, 3, 10.0, 6.0))
	add_child(fsl_p)
	var fsl_hb := HBoxContainer.new()
	fsl_hb.add_theme_constant_override("separation", 10)
	fsl_p.add_child(fsl_hb)
	fsl_portrait = PortraitFrameType.new()
	fsl_hb.add_child(fsl_portrait)
	var fsl_vb := VBoxContainer.new()
	fsl_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fsl_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fsl_vb.add_theme_constant_override("separation", 4)
	fsl_hb.add_child(fsl_vb)
	fsl_lbl = Label.new()
	fsl_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fsl_lbl.add_theme_font_size_override("font_size", 14)
	fsl_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	CicThemeType.apply_bold(fsl_lbl)
	fsl_vb.add_child(fsl_lbl)
	fsl_doctrine_box = HBoxContainer.new()
	fsl_doctrine_box.add_theme_constant_override("separation", 6)
	fsl_vb.add_child(fsl_doctrine_box)
	_spotlight_toggle_btn = Button.new()
	_spotlight_toggle_btn.text = "★ Spotlight Cast & Nemeses"
	_spotlight_toggle_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	_spotlight_toggle_btn.tooltip_text = "View your Campaign War Ledger & Battle History, Spotlight Officers (ties & career timeline), and recurring Enemy/Pirate Nemeses."
	_spotlight_toggle_btn.pressed.connect(func() -> void:
		_spotlight_open = not _spotlight_open
		if _spotlight_panel != null:
			_spotlight_panel.visible = _spotlight_open
		if state != null:
			_refresh_spotlight_drawer()
	)
	fsl_hb.add_child(_spotlight_toggle_btn)

	# Build 393: Zero-scroll Post-Battle Naval Tribunal Bar for pending mutiny/traitor/spy cases
	tribunal_bar = PanelContainer.new()
	tribunal_bar.visible = false
	tribunal_bar.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(1.0, 0.42, 0.34, 0.92), 0.24, 3, 10.0, 6.0))
	add_child(tribunal_bar)
	tribunal_box = VBoxContainer.new()
	tribunal_box.add_theme_constant_override("separation", 4)
	tribunal_bar.add_child(tribunal_box)

	var body_host := Control.new()
	body_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_host.clip_contents = true
	add_child(body_host)

	var cols := HBoxContainer.new()
	cols.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	body_host.add_child(cols)

	# Build 206 fix: Floating Spotlight & Nemeses overlay so expanding it never pushes the 3-column body offscreen.
	_spotlight_panel = PanelContainer.new()
	_spotlight_panel.visible = false
	_spotlight_panel.z_index = 20
	_spotlight_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_spotlight_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var sp_sb := _card_style(Color(0.95, 0.78, 0.32, 0.90), 10.0, 8.0)
	sp_sb.bg_color = Color(0.03, 0.06, 0.11, 0.97)
	sp_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	sp_sb.shadow_size = 10
	_spotlight_panel.add_theme_stylebox_override("panel", sp_sb)
	body_host.add_child(_spotlight_panel)
	var sp_hb := HBoxContainer.new()
	sp_hb.add_theme_constant_override("separation", 8)
	_spotlight_panel.add_child(sp_hb)
	_spotlight_rt = RichTextLabel.new()
	_spotlight_rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_spotlight_rt.bbcode_enabled = true
	_spotlight_rt.fit_content = true
	_spotlight_rt.scroll_active = false
	_spotlight_rt.add_theme_font_size_override("normal_font_size", 11)
	sp_hb.add_child(_spotlight_rt)
	var sp_close_btn := Button.new()
	sp_close_btn.text = "×"
	sp_close_btn.tooltip_text = "Close Spotlight Cast & Nemeses"
	sp_close_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	sp_close_btn.custom_minimum_size = Vector2(26.0, 24.0)
	sp_close_btn.pressed.connect(func() -> void:
		_spotlight_open = false
		if _spotlight_panel != null:
			_spotlight_panel.visible = false
		if state != null:
			_refresh_spotlight_drawer()
	)
	sp_hb.add_child(sp_close_btn)

	# Column 1: Active Ships (Build 273: locked proportional width + clipped ship labels)
	var c1 := PanelContainer.new()
	c1.custom_minimum_size = Vector2(250.0, 0.0)
	c1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c1.size_flags_stretch_ratio = 0.72
	c1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c1.clip_contents = true
	c1.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.28, 0.56, 0.80, 0.80), 0.0, 3, 10.0, 8.0))
	cols.add_child(c1)
	var v1 := VBoxContainer.new()
	v1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v1.clip_contents = true
	v1.add_theme_constant_override("separation", 6)
	c1.add_child(v1)
	var h1_strip := CicWidgetsType.make_header_strip(Color(0.45, 0.86, 1.0), 8.0, 5.0)
	v1.add_child(h1_strip)
	var h1 := HBoxContainer.new()
	h1.add_theme_constant_override("separation", 6)
	h1_strip.add_child(h1)
	var l1 := Label.new()
	l1.text = "ACTIVE WARSHIPS"
	l1.clip_text = true
	l1.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l1.custom_minimum_size = Vector2(10.0, 0.0)
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l1.add_theme_font_size_override("font_size", 14)
	l1.add_theme_color_override("font_color", Color(0.58, 0.88, 1.0))
	CicThemeType.apply_bold(l1)
	h1.add_child(l1)
	ship_list_pager = CicPagedListType.new(13, 1, 3)
	ship_list_pager.attach_pager_to(h1)
	v1.add_child(ship_list_pager)
	ship_list_box = ship_list_pager.content_box as VBoxContainer

	# Column 2: Selected Ship Wardroom & Crew
	var c2 := PanelContainer.new()
	c2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c2.size_flags_stretch_ratio = 1.18
	c2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c2.clip_contents = true
	c2.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.32, 0.62, 0.82, 0.84), 0.0, 3, 10.0, 8.0))
	cols.add_child(c2)
	var v2 := VBoxContainer.new()
	v2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v2.clip_contents = true
	v2.add_theme_constant_override("separation", 6)
	c2.add_child(v2)
	var w_strip := CicWidgetsType.make_header_strip(Color(1.0, 0.86, 0.42), 8.0, 5.0)
	v2.add_child(w_strip)
	wardroom_title = Label.new()
	wardroom_title.text = "SHIP WARDROOM"
	wardroom_title.clip_text = true
	wardroom_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	wardroom_title.custom_minimum_size = Vector2(10.0, 0.0)
	wardroom_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wardroom_title.add_theme_font_size_override("font_size", 14)
	wardroom_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52))
	CicThemeType.apply_bold(wardroom_title)
	w_strip.add_child(wardroom_title)
	wardroom_box = VBoxContainer.new()
	wardroom_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wardroom_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wardroom_box.add_theme_constant_override("separation", 4)
	v2.add_child(wardroom_box)

	# Column 3: Reserve Pool + Academy Recruitment Desk
	var c3 := VBoxContainer.new()
	c3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c3.size_flags_stretch_ratio = 1.10
	c3.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c3.clip_contents = true
	c3.add_theme_constant_override("separation", 8)
	cols.add_child(c3)

	var r_panel := PanelContainer.new()
	r_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_panel.size_flags_stretch_ratio = 0.56
	r_panel.clip_contents = true
	r_panel.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.32, 0.72, 0.58, 0.80), 0.0, 3, 8.0, 5.0))
	c3.add_child(r_panel)
	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.clip_contents = true
	rv.add_theme_constant_override("separation", 4)
	r_panel.add_child(rv)
	var r_strip := CicWidgetsType.make_header_strip(Color(0.45, 1.0, 0.72), 8.0, 4.0)
	rv.add_child(r_strip)
	var r_hdr := HBoxContainer.new()
	r_hdr.add_theme_constant_override("separation", 6)
	r_strip.add_child(r_hdr)
	var r_lbl := Label.new()
	r_lbl.text = "OFFICER RESERVE"
	r_lbl.tooltip_text = "BuPers Officer Reserve — Assign to Selected Ship"
	r_lbl.clip_text = true
	r_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	r_lbl.custom_minimum_size = Vector2(10.0, 0.0)
	r_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_lbl.add_theme_font_size_override("font_size", 13)
	r_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.72))
	CicThemeType.apply_bold(r_lbl)
	r_hdr.add_child(r_lbl)
	var auto_staff_btn := Button.new()
	auto_staff_btn.text = "Auto-Staff"
	auto_staff_btn.modulate = Color(0.55, 1.0, 0.72)
	auto_staff_btn.tooltip_text = "Fill vacant/acting billets and upgrade POOR billets on stationary frontline & capital warships from reserve."
	auto_staff_btn.pressed.connect(func() -> void:
		if state == null:
			return
		var res := BuPersType.auto_staff_reserve_officers(state, state.player_faction)
		changed.emit(str(res.get("msg", "")))
		refresh(state)
	)
	r_hdr.add_child(auto_staff_btn)
	reserve_pager = CicPagedListType.new(3, 1, 3)
	reserve_pager.attach_pager_to(r_hdr)
	rv.add_child(reserve_pager)
	reserve_box = reserve_pager.content_box as VBoxContainer

	var d_panel := PanelContainer.new()
	d_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d_panel.size_flags_stretch_ratio = 0.44
	d_panel.clip_contents = true
	d_panel.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.85, 0.66, 0.30, 0.80), 0.0, 3, 8.0, 5.0))
	c3.add_child(d_panel)
	var dv := VBoxContainer.new()
	dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.clip_contents = true
	dv.add_theme_constant_override("separation", 4)
	d_panel.add_child(dv)
	var d_strip := CicWidgetsType.make_header_strip(Color(1.0, 0.85, 0.42), 8.0, 4.0)
	dv.add_child(d_strip)
	var d_hdr := HBoxContainer.new()
	d_hdr.add_theme_constant_override("separation", 4)
	d_strip.add_child(d_hdr)
	var d_lbl := Label.new()
	d_lbl.text = "RECRUITMENT DESK"
	d_lbl.tooltip_text = "Naval Academy & Rare CO Recruitment Desk"
	d_lbl.clip_text = true
	d_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	d_lbl.custom_minimum_size = Vector2(10.0, 0.0)
	d_lbl.add_theme_font_size_override("font_size", 13)
	d_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.42))
	d_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CicThemeType.apply_bold(d_lbl)
	d_hdr.add_child(d_lbl)
	recall_vet_btn = Button.new()
	recall_vet_btn.text = "Recall Veteran"
	recall_vet_btn.modulate = Color(1.0, 0.88, 0.42)
	recall_vet_btn.tooltip_text = "Recall a former active-duty veteran from the civilian sector matching your exact Role, Grade, Personality/Trait, and Name (premium buyout + quarterly cap)."
	recall_vet_btn.pressed.connect(_open_veteran_recall_dialog)
	d_hdr.add_child(recall_vet_btn)
	var ref_btn := Button.new()
	ref_btn.text = "Refresh (%dCr)" % BuPersType.REFRESH_CANDIDATES_COST
	ref_btn.pressed.connect(func() -> void:
		if state == null:
			return
		var res := BuPersType.refresh_candidates(state, state.player_faction, true)
		changed.emit(str(res.get("msg", "")))
	)
	d_hdr.add_child(ref_btn)
	cand_pager = CicPagedListType.new(2, 1, 3)
	cand_pager.attach_pager_to(d_hdr)
	dv.add_child(cand_pager)
	cand_box = cand_pager.content_box as VBoxContainer


func select_ship(uid: String) -> void:
	selected_ship_uid = uid
	_jump_ship_page = true


func reset_for_state(st: StrategicStateType) -> void:
	state = st
	_bound_state_id = st.get_instance_id() if st != null else 0
	selected_ship_uid = ""
	if ship_list_pager != null:
		ship_list_pager.reset_page()
	if reserve_pager != null:
		reserve_pager.reset_page()
	if cand_pager != null:
		cand_pager.reset_page()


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
	if header_pills_box != null:
		CicWidgetsType.clear_children(header_pills_box)
		header_pills_box.add_child(CicWidgetsType.make_stat_pill("crew", "Crew: %d (+%d/yr)" % [int(bp["crew_pool"]), grads], Color(0.55, 0.92, 1.0), "Available ratings in reserve pool and annual Naval Academy graduations."))
		header_pills_box.add_child(CicWidgetsType.make_stat_pill("bupers", "Officers: %d (%d Cr/yr)" % [int(payroll["officer_count"]), int(payroll["officers_cr"])], Color(0.55, 1.0, 0.78), "Total commissioned officers on active roster and annual officer payroll."))
		header_pills_box.add_child(CicWidgetsType.make_stat_pill("credits", "Academy: %d Cr/yr" % int(payroll["academy_cr"]), Color(1.0, 0.86, 0.44), "Annual Naval Academy funding tier cost."))
	if recall_vet_btn != null:
		var q_rem: Dictionary = BuPersType.veteran_recall_remaining(state, pf)
		var r_left: int = int(q_rem.get("remaining", 0))
		var r_cap: int = int(q_rem.get("cap", BuPersType.VETERAN_RECALL_QUARTERLY_CAP))
		recall_vet_btn.text = "Recall Veteran (%d/%d)" % [r_left, r_cap]
		recall_vet_btn.disabled = (r_left <= 0)
		recall_vet_btn.tooltip_text = "Recall a former active-duty veteran from the civilian sector matching your exact Role, Grade, Personality/Trait, and Name.\nQuarterly quota: %d/%d remaining (resets in %dd)." % [r_left, r_cap, int(q_rem.get("days_to_reset", 90))]
	_refresh_tribunal_bar(pf)
	if _spotlight_toggle_btn != null:
		SpotlightChronicleType.sync_cast_from_state(state)
		var ch_bp: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
		var cast_cnt: int = (ch_bp.get("cast", {}) as Dictionary).size()
		var wl_bp: Dictionary = ch_bp.get("war_ledger", {})
		var wl_fought: int = int(wl_bp.get("battles_fought", 0))
		if wl_fought > 0:
			_spotlight_toggle_btn.text = ("▼ " if _spotlight_open else "★ ") + "Spotlight (%d/%d) · War Ledger (%dW-%dL)" % [cast_cnt, SpotlightChronicleType.MAX_SPOTLIGHT_CAST, int(wl_bp.get("victories", 0)), int(wl_bp.get("defeats", 0))]
		else:
			_spotlight_toggle_btn.text = ("▼ " if _spotlight_open else "★ ") + "Spotlight (%d/%d) & Nemeses" % [cast_cnt, SpotlightChronicleType.MAX_SPOTLIGHT_CAST]
		if _spotlight_open:
			_refresh_spotlight_drawer()
	if fsl_lbl != null:
		var fsl: Dictionary = HighCommandType.get_fsl(state, pf)
		if fsl_portrait != null:
			var fsl_pid := str(fsl.get("portrait_id", "%s/flag_01" % pf)) if not fsl.is_empty() else ("%s/flag_01" % pf)
			var fsl_name := str(fsl.get("name", "Admiral")) if not fsl.is_empty() else "FSL"
			fsl_portrait.configure(fsl_pid, pf, fsl_name, Color(1.0, 0.84, 0.34, 0.92), Vector2(56.0, 70.0), false, true, false, fsl_name)
			fsl_portrait.set_ribbon("FSL", Color(1.0, 0.88, 0.42))
			if not fsl.is_empty():
				fsl_portrait.set_dossier({
					"title": fsl_name,
					"subtitle": "%s · %s" % [HighCommandType.title_for_faction(pf), str(fsl.get("trait", "High Command"))],
					"meta": "%d mo in office · Appointed by %s" % [int(fsl.get("tenure_months", 0)), HighCommandType.appointing_body(pf)],
					"portrait_caption": "HIGH COMMAND",
					"stats": [{"text": "Empire-Wide Doctrine: %s" % str(fsl.get("summary", "")), "color": Color(1.0, 0.90, 0.56)}],
				})
			else:
				fsl_portrait.set_dossier({})
		if fsl_doctrine_box != null:
			CicWidgetsType.clear_children(fsl_doctrine_box)
		if not fsl.is_empty():
			fsl_lbl.text = "%s — %s (%s · %d mo · %s)" % [
				HighCommandType.title_for_faction(pf).to_upper(),
				str(fsl.get("name", "Admiral")),
				str(fsl.get("trait", "High Command")),
				int(fsl.get("tenure_months", 0)),
				HighCommandType.appointing_body(pf)]
			if fsl_doctrine_box != null:
				fsl_doctrine_box.visible = true
				fsl_doctrine_box.add_child(CicWidgetsType.make_stat_pill("star_ally", "Empire-Wide: %s" % str(fsl.get("summary", "")), Color(1.0, 0.88, 0.42), "Empire-wide High Command doctrinal bonus granted while this officer holds office."))
		else:
			fsl_lbl.text = "%s: Pending appointment by %s" % [HighCommandType.title_for_faction(pf).to_upper(), HighCommandType.appointing_body(pf)]
			if fsl_doctrine_box != null:
				fsl_doctrine_box.visible = false

	# Academy funding tier buttons
	CicWidgetsType.clear_children(academy_row)
	var al := Label.new()
	al.text = "Academy:"
	al.add_theme_color_override("font_color", Color(0.70, 0.80, 0.90))
	academy_row.add_child(al)
	var cur_tier := str(bp["academy_tier"])
	for tid in ["austerity", "standard", "expanded"]:
		var tdef: Dictionary = BuPersType.ACADEMY_TIERS[tid]
		var tb := Button.new()
		tb.text = "%s (%d/yr)" % [str(tdef["label"]), int(tdef["annual_cost"])]
		var rare_pct := roundi((0.45 + float(tdef.get("rare_bonus", 0.0))) * 100.0)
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
	CicWidgetsType.clear_children(ship_list_box)
	var first_uid := ""
	var selected_ship: Dictionary = {}
	var selected_fleet_name := ""
	var selected_fleet_id := ""
	var selected_child_idx := -1
	for flt_id in state.fleets.keys():
		var flt: Dictionary = state.fleets[flt_id]
		if str(flt["faction"]) != pf:
			continue
		var fl_adm: Dictionary = flt.get("admiral", {})
		var fl_adm_tag := "  [RADM %s]" % str(fl_adm.get("name", "")) if not fl_adm.is_empty() else ""
		var fl_lbl := Label.new()
		fl_lbl.text = str(flt["name"]).to_upper() + fl_adm_tag
		fl_lbl.clip_text = true
		fl_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		fl_lbl.custom_minimum_size = Vector2(10.0, 0.0)
		fl_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fl_lbl.add_theme_font_size_override("font_size", 11)
		fl_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42) if not fl_adm.is_empty() else Color(0.55, 0.78, 0.92))
		ship_list_box.add_child(fl_lbl)
		for sh in (flt["ships"] as Array):
			var sd: Dictionary = sh
			var uid := str(sd["uid"])
			if first_uid == "":
				first_uid = uid
			if uid == selected_ship_uid:
				selected_ship = sd
				selected_fleet_name = str(flt["name"])
				selected_fleet_id = str(flt_id)
				selected_child_idx = ship_list_box.get_child_count()
			var cap: Dictionary = sd.get("captain", {})
			var rare_star := " *" if str(cap.get("character_id", "")) != "" else ""
			var scs: Dictionary = BuPersType.ship_crew_status(sd)
			var crew_warn_tag: String = (" " + str(scs.get("tag", ""))) if bool(scs.get("undercrewed", false)) else ""
			var full_class_lbl: String = state.class_label_for(str(sd["class_id"]))
			var short_role_tag: String = str(sd.get("role", "")).to_upper()
			if short_role_tag == "":
				short_role_tag = str(sd.get("class_id", "")).to_upper()
			var crew_grade_s: String = str(sd.get("crew_grade", "AVG"))
			var crew_pct_i: int = roundi(float(sd.get("crew_pct", 100.0)))
			var btn := Button.new()
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.clip_text = true
			btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			btn.custom_minimum_size = Vector2(10.0, 0.0)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.text = "%s%s (%s · %s %d%%)%s" % [str(sd["name"]), rare_star, short_role_tag, crew_grade_s, crew_pct_i, crew_warn_tag]
			btn.tooltip_text = "%s%s\n%s · Crew: %s (%d%%)%s" % [str(sd["name"]), rare_star, full_class_lbl, crew_grade_s, crew_pct_i, crew_warn_tag]
			if uid == selected_ship_uid:
				btn.modulate = Color(0.55, 1.0, 0.82)
			elif bool(scs.get("undercrewed", false)):
				btn.add_theme_color_override("font_color", scs.get("color", Color(1.0, 0.78, 0.30)) as Color)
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
			var loc_flt: Dictionary = loc["fleet"]
			selected_fleet_name = str(loc_flt["name"])
			selected_fleet_id = str(loc_flt["id"])

	_refresh_wardroom(selected_ship, selected_fleet_name, selected_fleet_id, bp)
	_refresh_reserve(bp)
	_refresh_candidates(bp)
	if ship_list_pager != null:
		if _jump_ship_page and selected_child_idx >= 0:
			ship_list_pager.page_idx = int(selected_child_idx / maxi(1, ship_list_pager.items_per_page))
		_jump_ship_page = false
		ship_list_pager.sync_pages()
	GameSettingsType.apply_scale_to_tree(self)


func _refresh_wardroom(ship: Dictionary, fleet_name: String, fleet_id: String = "", bp: Dictionary = {}) -> void:
	CicWidgetsType.clear_children(wardroom_box)
	if ship.is_empty():
		wardroom_title.text = "SHIP WARDROOM (No Ship Selected)"
		return
	var uid := str(ship["uid"])
	wardroom_title.text = "%s  —  %s (%s)" % [str(ship["name"]), state.class_label_for(str(ship["class_id"])), fleet_name]
	if fleet_id != "" and state.fleets.has(fleet_id):
		_add_flag_officer_card(fleet_id, bp)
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
			pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			pl.custom_minimum_size = Vector2(10.0, 0.0)
			pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pl.add_theme_font_size_override("font_size", 11)
			pl.add_theme_color_override("font_color", Color(0.84, 0.96, 1.0))
			pax_v.add_child(pl)
	var cap: Dictionary = ship.get("captain", {})
	var sname := str(ship.get("name", "Warship"))
	var billet_grid := GridContainer.new()
	billet_grid.columns = 2
	billet_grid.add_theme_constant_override("h_separation", 6)
	billet_grid.add_theme_constant_override("v_separation", 4)
	billet_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	billet_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wardroom_box.add_child(billet_grid)
	_add_billet_row(uid, "CO", cap, sname, billet_grid)
	var offs: Dictionary = ship.get("officers", {})
	for role in BuPersType.STATION_ROLES:
		_add_billet_row(uid, role, offs.get(role, {}) as Dictionary, sname, billet_grid)

	# Ship's company (Crew) card
	var cp := PanelContainer.new()
	var scs_w: Dictionary = BuPersType.ship_crew_status(ship)
	var is_under_w: bool = bool(scs_w.get("undercrewed", false))
	var w_border_col: Color = (scs_w.get("color", Color(1.0, 0.78, 0.30)) as Color) if is_under_w else Color(0.25, 0.65, 0.50, 0.8)
	cp.add_theme_stylebox_override("panel", _card_style(w_border_col, 7.0, 4.0))
	wardroom_box.add_child(cp)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 2)
	cp.add_child(cv)
	var cg := str(ship.get("crew_grade", "AVG"))
	var cpct := roundi(float(ship.get("crew_pct", 100.0)))
	var flt_ref: Dictionary = state.fleets.get(fleet_id, {}) as Dictionary if (fleet_id != "" and state.fleets.has(fleet_id)) else {}
	var m_sum: Dictionary = OfficerMoraleType.ship_morale_summary(state, ship, flt_ref)
	var m_val_i: int = roundi(float(m_sum.get("morale", 75.0)))
	var m_risk_s: String = str(m_sum.get("status", "steady")).to_upper()
	var m_tag: String = "  ·  Morale %d%% [%s]" % [m_val_i, m_risk_s]
	var clbl := Label.new()
	var sev_suffix: String = ""
	if str(scs_w.get("severity", "ok")) == "crit":
		sev_suffix = " — CRITICALLY UNDERCREWED"
	elif is_under_w:
		sev_suffix = " — UNDERCREWED"
	clbl.text = "SHIP'S COMPANY: %s (%d%%)%s%s" % [cg, cpct, m_tag, sev_suffix]
	clbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	clbl.custom_minimum_size = Vector2(10.0, 0.0)
	clbl.add_theme_color_override("font_color", (scs_w.get("color", _grade_color(cg)) as Color) if is_under_w else _grade_color(cg))
	cv.add_child(clbl)
	var cdesc := Label.new()
	cdesc.text = OfficerTraitsType.role_grade_effect("CREW", cg)
	cdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cdesc.custom_minimum_size = Vector2(10.0, 0.0)
	cdesc.add_theme_font_size_override("font_size", 11)
	cdesc.add_theme_color_override("font_color", Color(0.75, 0.84, 0.92))
	cv.add_child(cdesc)
	var brow := HFlowContainer.new()
	brow.add_theme_constant_override("h_separation", 8)
	brow.add_theme_constant_override("v_separation", 4)
	cv.add_child(brow)
	var rep_btn := Button.new()
	rep_btn.text = "Replenish Crew to 100%"
	rep_btn.disabled = cpct >= 100
	if is_under_w and cpct < 100:
		rep_btn.modulate = scs_w.get("color", Color(1.0, 0.80, 0.34)) as Color
	rep_btn.pressed.connect(func() -> void:
		var res := BuPersType.train_or_replenish_crew(state, state.player_faction, uid, "replenish")
		changed.emit(str(res.get("msg", "")))
	)
	brow.add_child(rep_btn)
	var drill_btn := Button.new()
	drill_btn.text = "Drill Crew -> %s" % ("AVG (55 Cr)" if cg == "POOR" else ("VETERAN (115 Cr)" if cg == "AVG" else "MAX DRILL"))
	drill_btn.disabled = (cg == "VETERAN" or cg == "ELITE")
	drill_btn.tooltip_text = BuPersType.preview_crew_drill(cg)
	drill_btn.pressed.connect(func() -> void:
		var res := BuPersType.train_or_replenish_crew(state, state.player_faction, uid, "drill")
		changed.emit(str(res.get("msg", "")))
	)
	brow.add_child(drill_btn)


func _add_billet_row(ship_uid: String, role: String, off: Dictionary, ship_name: String = "", target_box: Container = null) -> void:
	var pc := PanelContainer.new()
	var is_rare := str(off.get("character_id", "")) != ""
	var pf_b := state.player_faction if state != null else "manticore"
	var b_sp := SpotlightChronicleType.get_spotlight_officer(state, str(off.get("id", ""))) if state != null else {}
	var is_sp := not b_sp.is_empty()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var is_exp_op: bool = OfficerMoraleType.is_exposed_operative(off)
	var card_border := Color(1.0, 0.28, 0.32, 0.96) if is_exp_op else (Color(0.95, 0.78, 0.30, 0.88) if (is_rare or is_sp) else Color(0.24, 0.44, 0.64, 0.78))
	pc.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(card_border, 0.28 if is_exp_op else (0.22 if (is_rare or is_sp) else 0.0), 3, 7.0, 4.0))
	pc.clip_contents = true
	var host_box: Container = target_box if target_box != null else wardroom_box
	host_box.add_child(pc)
	var hb := HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 7)
	pc.add_child(hb)
	var b_pframe := PortraitFrameType.new()
	var b_col := Color(1.0, 0.86, 0.36, 0.92) if (is_rare or is_sp) else StrategicStateType.faction_color(pf_b)
	var b_wia := str(off.get("casualty", "")) == "wia"
	var b_scar := bool(b_sp.get("scarred", false)) or bool(off.get("scarred", false))
	var b_seed := str(off.get("id", str(off.get("name", role))))
	b_pframe.configure(str(off.get("portrait_id", "")), pf_b, str(off.get("name", role)), b_col, Vector2(54.0, 68.0), b_scar, is_sp, b_wia, b_seed)
	b_pframe.set_fill_height_aspect(true, 54.0, 76.0)
	b_pframe.set_ribbon(role, b_col)
	if not off.is_empty():
		b_pframe.set_dossier(_build_officer_dossier(off, role, ship_name))
	hb.add_child(b_pframe)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	hb.add_child(vb)
	var grade := str(off.get("grade", "AVG"))
	var cas := str(off.get("casualty", ""))
	var cas_txt := ""
	if cas == "wia":
		cas_txt = " [WIA %dmo]" % int(off.get("wia_months", 2))
	elif cas == "kia":
		cas_txt = " [KIA]"
	var rtag := " [%s]" % str(off.get("rarity", "Rare")) if is_rare else ""
	var sp_rec := SpotlightChronicleType.get_spotlight_officer(state, str(off.get("id", ""))) if state != null else {}
	var sp_tag := " ★SPOTLIGHT" if not sp_rec.is_empty() else ""
	var al_tag := BuPersType.alignment_badge(off)
	var exp_tag := OfficerMoraleType.exposed_badge(off)
	var bloc_tag := OfficerMoraleType.bloc_badge(off)
	var m_pct_b := roundi(float(off.get("morale", 72.0)))
	var m_txt_b := " [M:%d%%]" % m_pct_b if (not off.is_empty() and not bool(off.get("acting", false))) else ""
	var l_top := Label.new()
	l_top.text = "%s: %s (%s)%s%s%s" % [role, str(off.get("name", "Vacant")), grade, sp_tag, cas_txt, exp_tag]
	l_top.tooltip_text = "%s: %s (%s)%s%s%s%s%s%s%s" % [role, str(off.get("name", "Vacant")), grade, m_txt_b, bloc_tag, al_tag, rtag, sp_tag, cas_txt, exp_tag]
	l_top.clip_text = true
	l_top.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l_top.max_lines_visible = 1
	l_top.custom_minimum_size = Vector2(10.0, 0.0)
	l_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_top.add_theme_font_size_override("font_size", 12)
	l_top.add_theme_color_override("font_color", Color(1.0, 0.32, 0.36) if is_exp_op else (Color(1.0, 0.42, 0.42) if cas != "" else (_grade_color(grade) if not is_rare else Color(1.0, 0.88, 0.38))))
	CicThemeType.apply_bold(l_top)
	vb.add_child(l_top)
	var detail_parts := PackedStringArray()
	var meta_bits := PackedStringArray()
	if m_txt_b != "":
		meta_bits.append(m_txt_b.strip_edges())
	if bloc_tag != "":
		meta_bits.append(bloc_tag.strip_edges())
	if al_tag != "":
		meta_bits.append(al_tag.strip_edges())
	if rtag != "":
		meta_bits.append(rtag.strip_edges())
	if not meta_bits.is_empty():
		detail_parts.append(" ".join(meta_bits))
	if role == "CO":
		var pers := str(off.get("personality", "steady"))
		detail_parts.append("Personality: %s" % OfficerPersonalityType.display_name(pers))
		if is_rare:
			detail_parts.append("Perk: %s" % str(off.get("perk", "")))
			detail_parts.append("Drawback: %s" % str(off.get("drawback", "")))
	else:
		detail_parts.append(OfficerTraitsType.role_grade_effect(role, grade))
	var l_sub := Label.new()
	l_sub.text = "  ·  ".join(detail_parts)
	l_sub.tooltip_text = l_sub.text
	l_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_sub.max_lines_visible = 2
	l_sub.clip_text = true
	l_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l_sub.custom_minimum_size = Vector2(10.0, 30.0)
	l_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_sub.add_theme_font_size_override("font_size", 11)
	l_sub.add_theme_color_override("font_color", Color(0.72, 0.82, 0.92))
	vb.add_child(l_sub)

	var traits_arr: Array = off.get("traits", []) if typeof(off.get("traits", [])) == TYPE_ARRAY else []
	var is_fl := BuPersType.is_fast_learner(off)
	if not traits_arr.is_empty() or is_fl:
		var badge_flow := HFlowContainer.new()
		badge_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		badge_flow.add_theme_constant_override("h_separation", 5)
		badge_flow.add_theme_constant_override("v_separation", 4)
		for tid in traits_arr:
			badge_flow.add_child(_make_trait_badge(str(tid)))
		if is_fl:
			badge_flow.add_child(_make_fast_learner_badge(role))
		vb.add_child(badge_flow)

	var v_spacer := Control.new()
	v_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(v_spacer)

	var can_prom := (role == "CO" and BuPersType.can_promote_captain(off))
	var can_rel := (not bool(off.get("acting", false)) and not off.is_empty())
	if can_prom or can_rel:
		var act_hb := HBoxContainer.new()
		act_hb.add_theme_constant_override("separation", 6)
		act_hb.size_flags_vertical = Control.SIZE_SHRINK_END
		vb.add_child(act_hb)
		var h_spacer := Control.new()
		h_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		act_hb.add_child(h_spacer)
		if can_rel and str(off.get("id", "")) != "":
			var ren_btn := Button.new()
			ren_btn.text = "Rename"
			ren_btn.tooltip_text = "Rename this officer on the BuPers service roster."
			var cap_oid_r := str(off.get("id", ""))
			var cap_oname_r := str(off.get("name", "Officer"))
			ren_btn.pressed.connect(func() -> void: _prompt_rename_officer(cap_oid_r, cap_oname_r))
			act_hb.add_child(ren_btn)
		if can_prom:
			var treas_p := float((state.empires[state.player_faction] as Dictionary).get("treasury", 0.0))
			var prom_btn := Button.new()
			prom_btn.text = "Promote RADM (%dCr)" % BuPersType.ADMIRAL_PROMOTION_COST_CR
			prom_btn.modulate = Color(1.0, 0.88, 0.38)
			prom_btn.disabled = treas_p < float(BuPersType.ADMIRAL_PROMOTION_COST_CR)
			var prom_prev: Dictionary = BuPersType.preview_admiral_promotion(off, ship_name)
			prom_btn.tooltip_text = str(prom_prev.get("tooltip", ""))
			var cap_oid_p := str(off.get("id", ""))
			prom_btn.pressed.connect(func() -> void:
				var res := BuPersType.promote_to_admiral(state, state.player_faction, cap_oid_p, ship_uid)
				changed.emit(str(res.get("msg", "")))
			)
			act_hb.add_child(prom_btn)
		if is_exp_op and str(off.get("id", "")) != "":
			var arr_btn := Button.new()
			arr_btn.text = "Arrest"
			arr_btn.modulate = Color(1.0, 0.38, 0.38)
			arr_btn.tooltip_text = "Arrest exposed %s and remove from naval service." % OfficerMoraleType.exposed_label(off)
			var cap_arr_id := str(off.get("id", ""))
			arr_btn.pressed.connect(func() -> void:
				var res := OfficerMoraleType.arrest_exposed_officer(state, state.player_faction, cap_arr_id)
				changed.emit(str(res.get("msg", "")))
			)
			act_hb.add_child(arr_btn)
		if can_rel:
			var rel_btn := Button.new()
			rel_btn.text = "Relieve"
			rel_btn.tooltip_text = "Relieve officer to BuPers Reserve (applies a morale penalty to the relieved officer)."
			var cap_r := role
			rel_btn.pressed.connect(func() -> void:
				var res := BuPersType.unassign_officer(state, state.player_faction, ship_uid, cap_r)
				changed.emit(str(res.get("msg", "")))
			)
			act_hb.add_child(rel_btn)


func _add_flag_officer_card(fleet_id: String, bp: Dictionary) -> void:
	var flt: Dictionary = state.fleets[fleet_id]
	var adm: Dictionary = flt.get("admiral", {})
	var pax_adm := BuPersType.pending_admiral_transfer_for_fleet(state, fleet_id)
	var pc := PanelContainer.new()
	var border_col := Color(1.0, 0.86, 0.36, 0.90) if not adm.is_empty() else (Color(0.32, 0.90, 1.0, 0.88) if not pax_adm.is_empty() else Color(0.55, 0.48, 0.24, 0.72))
	pc.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(border_col, 0.22 if not adm.is_empty() else 0.0, 3, 10.0, 8.0))
	wardroom_box.add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	pc.add_child(vb)
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 10)
	vb.add_child(top_hb)
	var hdr_lbl := Label.new()
	hdr_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr_lbl.custom_minimum_size = Vector2(10.0, 0.0)
	hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_lbl.add_theme_font_size_override("font_size", 13)
	CicThemeType.apply_bold(hdr_lbl)
	if not adm.is_empty():
		var adm_sp := SpotlightChronicleType.get_spotlight_officer(state, str(adm.get("id", "")))
		var adm_pf := PortraitFrameType.new()
		var adm_wia := str(adm.get("casualty", "")) == "wia"
		var adm_scar := bool(adm_sp.get("scarred", false)) or bool(adm.get("scarred", false))
		var adm_seed := str(adm.get("id", str(adm.get("name", "ADM"))))
		adm_pf.configure(str(adm.get("portrait_id", "%s/flag_01" % state.player_faction)), state.player_faction, str(adm.get("name", "Admiral")), Color(1.0, 0.86, 0.36, 0.95), Vector2(52.0, 65.0), adm_scar, not adm_sp.is_empty(), adm_wia, adm_seed)
		adm_pf.set_ribbon("RADM", Color(1.0, 0.88, 0.38))
		adm_pf.set_dossier(_build_officer_dossier(adm, "ADM", str(flt.get("name", "Fleet"))))
		top_hb.add_child(adm_pf)
		var adm_exp: bool = OfficerMoraleType.is_exposed_operative(adm)
		var adm_m_i: int = roundi(float(adm.get("morale", 72.0)))
		hdr_lbl.text = "FLAG OFFICER: RADM %s [M:%d%%]%s%s · %s%s" % [str(adm.get("name", "Admiral")), adm_m_i, OfficerMoraleType.bloc_badge(adm), BuPersType.alignment_badge(adm), str(adm.get("doctrine_label", "Flag")), OfficerMoraleType.exposed_badge(adm)]
		hdr_lbl.add_theme_color_override("font_color", Color(1.0, 0.32, 0.36) if adm_exp else Color(1.0, 0.88, 0.38))
		top_hb.add_child(hdr_lbl)
		if adm_exp and str(adm.get("id", "")) != "":
			var arr_a := Button.new()
			arr_a.text = "Arrest"
			arr_a.modulate = Color(1.0, 0.38, 0.38)
			arr_a.tooltip_text = "Arrest exposed %s and halt fleet-wide intel leaks!" % OfficerMoraleType.exposed_label(adm)
			var cap_aarr := str(adm.get("id", ""))
			arr_a.pressed.connect(func() -> void:
				var res := OfficerMoraleType.arrest_exposed_officer(state, state.player_faction, cap_aarr)
				changed.emit(str(res.get("msg", "")))
			)
			top_hb.add_child(arr_a)
		var rel_a := Button.new()
		rel_a.text = "Relieve"
		rel_a.tooltip_text = "Relieve Flag Officer to BuPers Reserve (applies a morale penalty)."
		var cap_fid := fleet_id
		rel_a.pressed.connect(func() -> void:
			var res := BuPersType.unassign_admiral(state, state.player_faction, cap_fid)
			changed.emit(str(res.get("msg", "")))
		)
		top_hb.add_child(rel_a)
		var sub_a := Label.new()
		sub_a.text = "Doctrine Bonuses (%s): %s" % [str(flt["name"]), str(adm.get("doctrine_summary", ""))]
		sub_a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub_a.custom_minimum_size = Vector2(10.0, 0.0)
		sub_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sub_a.add_theme_font_size_override("font_size", 11)
		sub_a.add_theme_color_override("font_color", Color(0.86, 0.92, 0.98))
		vb.add_child(sub_a)
		# Build 138: Physical Flagship Embarkation Selector
		var cur_flag_uid: String = HighCommandType.ensure_fleet_flagship(state, flt)
		var fl_hb := HBoxContainer.new()
		fl_hb.add_theme_constant_override("separation", 6)
		vb.add_child(fl_hb)
		var fl_l := Label.new()
		fl_l.text = "Embarked Flagship:"
		fl_l.add_theme_font_size_override("font_size", 11)
		fl_l.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44))
		fl_hb.add_child(fl_l)
		var fl_opt := OptionButton.new()
		fl_opt.tooltip_text = "The Admiral physically embarks aboard this ship (without replacing its Captain). If the flagship is destroyed in combat, the Admiral risks WIA or KIA!"
		var flag_uids: Array = []
		var sel_f_idx: int = 0
		for sh_f in (flt.get("ships", []) as Array):
			var sfd: Dictionary = sh_f
			if bool(sfd.get("mothballed", false)):
				continue
			var suid: String = str(sfd.get("uid", ""))
			flag_uids.append(suid)
			var clbl: String = str(StrategicStateType.CLASS_LABELS.get(str(sfd.get("class_id", "")), str(sfd.get("class_id", "")))) 
			fl_opt.add_item("%s (%s)" % [str(sfd.get("name", "Ship")), clbl])
			if suid == cur_flag_uid:
				sel_f_idx = flag_uids.size() - 1
		if not flag_uids.is_empty():
			fl_opt.select(sel_f_idx)
			var cap_ffid: String = fleet_id
			fl_opt.item_selected.connect(func(idx: int) -> void:
				if idx >= 0 and idx < flag_uids.size():
					var res := HighCommandType.set_fleet_flagship(state, state.player_faction, cap_ffid, str(flag_uids[idx]))
					changed.emit(str(res.get("msg", "")))
			)
		fl_hb.add_child(fl_opt)
		if str(adm.get("id", "")) != "":
			var adm_ren_b := Button.new()
			adm_ren_b.text = "Rename"
			adm_ren_b.tooltip_text = "Rename this Flag Officer."
			var cap_aoid := str(adm.get("id", ""))
			var cap_aname := str(adm.get("name", "Admiral"))
			adm_ren_b.pressed.connect(func() -> void: _prompt_rename_officer(cap_aoid, cap_aname))
			fl_hb.add_child(adm_ren_b)
	elif not pax_adm.is_empty():
		var st_tag := "Embarking" if str(pax_adm.get("status", "")) == "loading" else "In Transit"
		hdr_lbl.text = "FLAG OFFICER (PAX EN ROUTE): RADM %s (%s)" % [str(pax_adm.get("officer_name", "Admiral")), str(pax_adm.get("doctrine_label", "Flag"))]
		hdr_lbl.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0))
		top_hb.add_child(hdr_lbl)
		var sub_p := Label.new()
		sub_p.text = "Flag courier from %s — %s · ETA %.1fd" % [str(pax_adm.get("origin_name", "?")), st_tag, float(pax_adm.get("eta_days", 0.0))]
		sub_p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub_p.custom_minimum_size = Vector2(10.0, 0.0)
		sub_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sub_p.add_theme_font_size_override("font_size", 11)
		sub_p.add_theme_color_override("font_color", Color(0.82, 0.95, 1.0))
		vb.add_child(sub_p)
	else:
		hdr_lbl.text = "FLAG OFFICER (FLEET ADMIRAL): Vacant — %s" % str(flt["name"])
		hdr_lbl.add_theme_color_override("font_color", Color(0.85, 0.80, 0.56))
		top_hb.add_child(hdr_lbl)
		var avail_adms: Array = []
		var pool_arr: Array = bp.get("officer_pool", [])
		for o_i in pool_arr:
			var od_a: Dictionary = o_i
			if str(od_a.get("role", "")) == "ADM" and str(od_a.get("casualty", "")) == "":
				avail_adms.append(od_a)
		if avail_adms.is_empty():
			var note_l := Label.new()
			note_l.text = "Promote any fit VETERAN or ELITE Captain (100 Cr) to Rear Admiral, then assign from BuPers Reserve."
			note_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			note_l.custom_minimum_size = Vector2(10.0, 0.0)
			note_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			note_l.add_theme_font_size_override("font_size", 11)
			note_l.add_theme_color_override("font_color", Color(0.70, 0.78, 0.86))
			vb.add_child(note_l)
		else:
			var flt_sys := str(flt.get("system_id", ""))
			var in_transit := str(flt.get("transit_to", "")) != ""
			var cap_home := BuPersType.capital_of(state, state.player_faction)
			var assign_row := HBoxContainer.new()
			assign_row.add_theme_constant_override("separation", 6)
			vb.add_child(assign_row)
			var adm_opt := OptionButton.new()
			adm_opt.clip_text = true
			adm_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var adm_ids: Array = []
			for a_item in avail_adms:
				var ad: Dictionary = a_item
				var a_sid := str(ad.get("location_sys_id", cap_home))
				if a_sid == "" or not state.systems.has(a_sid):
					a_sid = cap_home
				var a_sn := str((state.systems.get(a_sid, {}) as Dictionary).get("name", a_sid))
				var pax_tag := " [PAX]" if (flt_sys != "" and a_sid != flt_sys) else ""
				adm_opt.add_item("RADM %s (%s) @ %s%s" % [str(ad["name"]), str(ad.get("doctrine_label", "Flag")), a_sn, pax_tag])
				adm_ids.append(str(ad["id"]))
			assign_row.add_child(adm_opt)
			var ass_btn := Button.new()
			ass_btn.text = "Hoist Flag"
			ass_btn.modulate = Color(1.0, 0.88, 0.38)
			ass_btn.disabled = in_transit
			var cap_fid2 := fleet_id
			ass_btn.pressed.connect(func() -> void:
				var idx := adm_opt.selected
				if idx < 0 or idx >= adm_ids.size():
					return
				var res := BuPersType.assign_admiral_to_fleet(state, state.player_faction, str(adm_ids[idx]), cap_fid2)
				changed.emit(str(res.get("msg", "")))
			)
			assign_row.add_child(ass_btn)


func _refresh_reserve(bp: Dictionary) -> void:
	CicWidgetsType.clear_children(reserve_box)
	var pool: Array = bp["officer_pool"]
	if pool.is_empty():
		var e := Label.new()
		e.text = "No officers waiting in BuPers reserve. Recruit from the Academy desk below."
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		e.custom_minimum_size = Vector2(10.0, 0.0)
		e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		e.add_theme_font_size_override("font_size", 11)
		e.add_theme_color_override("font_color", Color(0.62, 0.72, 0.82))
		reserve_box.add_child(e)
		if reserve_pager != null:
			reserve_pager.sync_pages()
		return
	var sel_loc := BuPersType.find_ship_by_uid(state, state.player_faction, selected_ship_uid) if selected_ship_uid != "" else {}
	var sel_flt: Dictionary = sel_loc.get("fleet", {}) if not sel_loc.is_empty() else {}
	var sel_flt_id := str(sel_flt.get("id", ""))
	var sel_sys_id := str(sel_flt.get("system_id", ""))
	var sel_in_transit := str(sel_flt.get("transit_to", "")) != ""
	var cap_home := BuPersType.capital_of(state, state.player_faction)
	var treas_r := float((state.empires[state.player_faction] as Dictionary).get("treasury", 0.0))
	for item in pool:
		var o: Dictionary = item
		var role_s := str(o.get("role", "CO"))
		var is_adm := (role_s == "ADM")
		var is_rare := str(o.get("character_id", "")) != ""
		var cas := str(o.get("casualty", ""))
		var off_sid := str(o.get("location_sys_id", cap_home))
		if off_sid == "" or not state.systems.has(off_sid):
			off_sid = cap_home
		var off_sname := str((state.systems.get(off_sid, {}) as Dictionary).get("name", off_sid))
		var is_exp_r: bool = OfficerMoraleType.is_exposed_operative(o)
		var r_m_i: int = roundi(float(o.get("morale", 72.0)))
		var r_bloc_t: String = OfficerMoraleType.bloc_badge(o)
		var r_exp_t: String = OfficerMoraleType.exposed_badge(o)
		var border_col := Color(1.0, 0.28, 0.32, 0.96) if is_exp_r else (Color(1.0, 0.86, 0.36, 0.85) if (is_adm or is_rare) else Color(0.20, 0.36, 0.52, 0.68))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.clip_contents = true
		card.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(border_col, 0.18 if (is_adm or is_rare) else 0.0, 3, 8.0, 4.0))
		reserve_box.add_child(card)
		var card_hb := HBoxContainer.new()
		card_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card_hb.add_theme_constant_override("separation", 8)
		card.add_child(card_hb)
		var r_sp := SpotlightChronicleType.get_spotlight_officer(state, str(o.get("id", "")))
		var r_pframe := PortraitFrameType.new()
		var r_pcol := Color(1.0, 0.86, 0.36, 0.92) if (is_adm or is_rare or not r_sp.is_empty()) else StrategicStateType.faction_color(state.player_faction)
		var r_wia := (cas == "wia")
		var r_scar := bool(r_sp.get("scarred", false)) or bool(o.get("scarred", false))
		r_pframe.configure(str(o.get("portrait_id", "")), state.player_faction, str(o.get("name", role_s)), r_pcol, Vector2(48.0, 60.0), r_scar, not r_sp.is_empty(), r_wia, str(o.get("id", str(o.get("name", role_s)))))
		r_pframe.set_fill_height_aspect(true, 48.0, 66.0)
		r_pframe.set_ribbon("RADM" if is_adm else role_s, r_pcol)
		r_pframe.set_dossier(_build_officer_dossier(o, role_s, "Reserve @ %s" % off_sname))
		card_hb.add_child(r_pframe)
		var cv := VBoxContainer.new()
		cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cv.clip_contents = true
		cv.add_theme_constant_override("separation", 3)
		card_hb.add_child(cv)
		var lbl := Label.new()
		lbl.clip_text = true
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl.max_lines_visible = 1
		lbl.custom_minimum_size = Vector2(10.0, 0.0)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 12)
		CicThemeType.apply_bold(lbl)
		var row2 := HFlowContainer.new()
		row2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row2.add_theme_constant_override("h_separation", 6)
		row2.add_theme_constant_override("v_separation", 3)
		if is_adm:
			var adm_extra := " (WIA %dmo)" % int(o.get("wia_months", 1)) if cas == "wia" else ""
			lbl.text = "[RADM] %s [M:%d%%]%s%s (%s) @ %s%s%s" % [str(o["name"]), r_m_i, r_bloc_t, BuPersType.alignment_badge(o), str(o.get("doctrine_label", "Flag")), off_sname, adm_extra, r_exp_t]
			lbl.tooltip_text = lbl.text + "\n" + str(o.get("doctrine_summary", ""))
			lbl.add_theme_color_override("font_color", Color(1.0, 0.32, 0.36) if is_exp_r else (Color(1.0, 0.48, 0.44) if cas != "" else Color(1.0, 0.88, 0.38)))
			cv.add_child(lbl)
			var doc_sum := str(o.get("doctrine_summary", ""))
			if doc_sum != "":
				var dlbl := Label.new()
				dlbl.text = doc_sum
				dlbl.tooltip_text = doc_sum
				dlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				dlbl.max_lines_visible = 2
				dlbl.clip_text = true
				dlbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				dlbl.custom_minimum_size = Vector2(10.0, 28.0)
				dlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				dlbl.add_theme_font_size_override("font_size", 10)
				dlbl.add_theme_color_override("font_color", Color(0.80, 0.88, 0.96))
				cv.add_child(dlbl)
			cv.add_child(row2)
			var abtn := Button.new()
			var needs_pax_a := (sel_sys_id != "" and off_sid != "" and off_sid != sel_sys_id)
			abtn.text = "Assign Fleet (PAX)" if needs_pax_a else "Assign Fleet"
			abtn.modulate = Color(1.0, 0.88, 0.38)
			abtn.tooltip_text = "Dispatch RADM %s aboard a Pegasus PAX courier from %s to hoist flag on %s." % [str(o["name"]), off_sname, str(sel_flt.get("name", "selected fleet"))] if needs_pax_a else "Instantly hoist RADM %s's flag aboard %s." % [str(o["name"]), str(sel_flt.get("name", "selected fleet"))]
			abtn.disabled = (sel_flt_id == "" or sel_in_transit or cas != "")
			var cap_aid := str(o["id"])
			var cap_aname_r := str(o.get("name", "Admiral"))
			var aren_b := Button.new()
			aren_b.text = "Rename"
			aren_b.tooltip_text = "Rename this Rear Admiral."
			aren_b.pressed.connect(func() -> void: _prompt_rename_officer(cap_aid, cap_aname_r))
			row2.add_child(aren_b)
			var cap_sfid := sel_flt_id
			abtn.pressed.connect(func() -> void:
				var res := BuPersType.assign_admiral_to_fleet(state, state.player_faction, cap_aid, cap_sfid)
				changed.emit(str(res.get("msg", "")))
			)
			row2.add_child(abtn)
			if is_exp_r:
				var arr_ra := Button.new()
				arr_ra.text = "Arrest"
				arr_ra.modulate = Color(1.0, 0.38, 0.38)
				arr_ra.pressed.connect(func() -> void:
					var res := OfficerMoraleType.arrest_exposed_officer(state, state.player_faction, cap_aid)
					changed.emit(str(res.get("msg", "")))
				)
				row2.add_child(arr_ra)
			continue
		var extra := ""
		if is_rare:
			extra = " [%s: %s]" % [str(o.get("rarity", "Rare")), str(o.get("perk", ""))]
		if cas == "wia":
			extra += " (WIA %dmo)" % int(o.get("wia_months", 1))
		lbl.text = "[%s] %s [M:%d%%]%s%s (%s) @ %s%s%s" % [role_s, str(o["name"]), r_m_i, r_bloc_t, BuPersType.alignment_badge(o), str(o["grade"]), off_sname, extra, r_exp_t]
		lbl.add_theme_color_override("font_color", Color(1.0, 0.32, 0.36) if is_exp_r else (Color(1.0, 0.48, 0.44) if cas != "" else (Color(1.0, 0.88, 0.38) if is_rare else _grade_color(str(o["grade"])))))
		cv.add_child(lbl)
		cv.add_child(row2)
		var r_traits: Array = o.get("traits", []) if typeof(o.get("traits", [])) == TYPE_ARRAY else []
		for tid in r_traits:
			row2.add_child(_make_trait_badge(str(tid)))
		if BuPersType.is_fast_learner(o):
			row2.add_child(_make_fast_learner_badge(role_s))
		var cap_oid := str(o["id"])
		if BuPersType.can_promote_captain(o):
			var pbtn := Button.new()
			pbtn.text = "Promote RADM (%dCr)" % BuPersType.ADMIRAL_PROMOTION_COST_CR
			pbtn.modulate = Color(1.0, 0.88, 0.38)
			pbtn.disabled = treas_r < float(BuPersType.ADMIRAL_PROMOTION_COST_CR)
			var r_prev: Dictionary = BuPersType.preview_admiral_promotion(o, "", off_sname)
			pbtn.tooltip_text = str(r_prev.get("tooltip", ""))
			pbtn.pressed.connect(func() -> void:
				var res := BuPersType.promote_to_admiral(state, state.player_faction, cap_oid, "")
				changed.emit(str(res.get("msg", "")))
			)
			row2.add_child(pbtn)
		var rren_b := Button.new()
		rren_b.text = "Rename"
		rren_b.tooltip_text = "Rename this reserve officer."
		var cap_rname := str(o.get("name", "Officer"))
		rren_b.pressed.connect(func() -> void: _prompt_rename_officer(cap_oid, cap_rname))
		row2.add_child(rren_b)
		var btn := Button.new()
		var needs_pax := (sel_sys_id != "" and off_sid != "" and off_sid != sel_sys_id)
		btn.text = "Assign (PAX)" if needs_pax else "Assign"
		btn.tooltip_text = "Dispatch aboard a fast Pegasus PAX transport from %s to the selected ship's system (escortable & interceptable!)." % off_sname if needs_pax else "Instant same-system transfer aboard the selected ship."
		btn.disabled = (selected_ship_uid == "" or cas != "")
		btn.pressed.connect(func() -> void:
			var res := BuPersType.assign_officer_to_ship(state, state.player_faction, cap_oid, selected_ship_uid)
			changed.emit(str(res.get("msg", "")))
		)
		row2.add_child(btn)
		if is_exp_r:
			var arr_ro := Button.new()
			arr_ro.text = "Arrest"
			arr_ro.modulate = Color(1.0, 0.38, 0.38)
			arr_ro.pressed.connect(func() -> void:
				var res := OfficerMoraleType.arrest_exposed_officer(state, state.player_faction, cap_oid)
				changed.emit(str(res.get("msg", "")))
			)
			row2.add_child(arr_ro)
	if reserve_pager != null:
		reserve_pager.sync_pages()


func _make_cic_modal_shell(accent: Color, width_px: float) -> Dictionary:
	var overlay := Control.new()
	overlay.top_level = true
	overlay.z_index = 60
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.03, 0.06, 0.74)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			overlay.queue_free()
	)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(width_px, 0.0)
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var card_sb: StyleBoxFlat = CicWidgetsType.make_card_style(accent, 0.22, 4, 16.0, 14.0)
	card_sb.bg_color = Color(0.025, 0.055, 0.095, 0.98)
	card_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
	card_sb.shadow_size = 16
	card.add_theme_stylebox_override("panel", card_sb)
	center.add_child(card)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	card.add_child(body)
	return {"overlay": overlay, "card": card, "body": body}


func _prompt_rename_officer(officer_id: String, current_name: String) -> void:
	if state == null or officer_id == "":
		return
	var shell: Dictionary = _make_cic_modal_shell(Color(0.45, 0.86, 1.0, 0.92), 440.0)
	var overlay: Control = shell["overlay"] as Control
	var vb: VBoxContainer = shell["body"] as VBoxContainer

	var hdr_strip := CicWidgetsType.make_header_strip(Color(0.45, 0.86, 1.0), 10.0, 6.0)
	vb.add_child(hdr_strip)
	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 8)
	hdr_strip.add_child(hdr_hb)
	var title_lbl := Label.new()
	title_lbl.text = "BuPers ROSTER — RENAME OFFICER"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 14)
	title_lbl.add_theme_color_override("font_color", Color(0.62, 0.92, 1.0))
	CicThemeType.apply_bold(title_lbl)
	hdr_hb.add_child(title_lbl)
	var close_x := Button.new()
	close_x.text = "×"
	close_x.custom_minimum_size = Vector2(28.0, 24.0)
	close_x.pressed.connect(func() -> void: overlay.queue_free())
	hdr_hb.add_child(close_x)

	var lbl := Label.new()
	lbl.text = "Enter new service name for %s:" % current_name
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.80, 0.88, 0.96))
	vb.add_child(lbl)
	var le := LineEdit.new()
	le.text = current_name
	le.max_length = 40
	le.select_all_on_focus = true
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(le)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vb.add_child(btn_row)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_child(sp)
	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.pressed.connect(func() -> void: overlay.queue_free())
	btn_row.add_child(cancel_btn)
	var save_btn := Button.new()
	save_btn.text = "Save Name"
	save_btn.modulate = Color(0.55, 1.0, 0.82)
	var do_save := func() -> void:
		var res: Dictionary = BuPersType.rename_officer(state, state.player_faction, officer_id, le.text)
		changed.emit(str(res.get("msg", "")))
		overlay.queue_free()
	save_btn.pressed.connect(do_save)
	le.text_submitted.connect(func(_t: String) -> void: do_save.call())
	btn_row.add_child(save_btn)

	add_child(overlay)
	GameSettingsType.apply_scale_to_tree(overlay)
	le.grab_focus()
	le.select_all()


func _open_veteran_recall_dialog() -> void:
	if state == null:
		return
	var pf: String = state.player_faction
	var qinfo: Dictionary = BuPersType.veteran_recall_remaining(state, pf)
	var shell: Dictionary = _make_cic_modal_shell(Color(0.95, 0.78, 0.34, 0.94), 560.0)
	var overlay: Control = shell["overlay"] as Control
	var vb: VBoxContainer = shell["body"] as VBoxContainer

	var hdr_strip := CicWidgetsType.make_header_strip(Color(1.0, 0.85, 0.42), 10.0, 6.0)
	vb.add_child(hdr_strip)
	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 8)
	hdr_strip.add_child(hdr_hb)
	var title_lbl := Label.new()
	title_lbl.text = "BuPers INACTIVE RESERVE — RECALL VETERAN"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 15)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52))
	CicThemeType.apply_bold(title_lbl)
	hdr_hb.add_child(title_lbl)
	var close_x := Button.new()
	close_x.text = "×"
	close_x.tooltip_text = "Close Veteran Recall"
	close_x.custom_minimum_size = Vector2(28.0, 24.0)
	close_x.pressed.connect(func() -> void: overlay.queue_free())
	hdr_hb.add_child(close_x)

	var intro := Label.new()
	intro.text = "Call up a former active-duty officer from the civilian sector matching your exact billet criteria. Recalled veterans command a premium buyout fee and higher retention salary."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size = Vector2(10.0, 0.0)
	intro.add_theme_font_size_override("font_size", 12)
	intro.add_theme_color_override("font_color", Color(0.76, 0.86, 0.94))
	vb.add_child(intro)

	var form_panel := PanelContainer.new()
	form_panel.add_theme_stylebox_override("panel", _card_style(Color(0.24, 0.46, 0.66, 0.72), 12.0, 10.0))
	vb.add_child(form_panel)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	form_panel.add_child(grid)

	var make_field_label := func(txt: String) -> Label:
		var fl := Label.new()
		fl.text = txt
		fl.custom_minimum_size = Vector2(130.0, 0.0)
		fl.add_theme_font_size_override("font_size", 12)
		fl.add_theme_color_override("font_color", Color(0.66, 0.86, 0.98))
		CicThemeType.apply_bold(fl)
		return fl

	var role_lbl: Label = make_field_label.call("Billet Role:")
	grid.add_child(role_lbl)
	var role_opt := OptionButton.new()
	role_opt.clip_text = true
	role_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var role_labels := {
		"CO": "CO — Commanding Officer",
		"TAC": "TAC — Tactical Officer",
		"EWO": "EWO — Electronic Warfare",
		"ATO": "ATO — Astrogation / Defense",
		"HELM": "HELM — Helmsman",
		"ENG": "ENG — Chief Engineer",
	}
	for ri in range(BuPersType.ALL_ROLES.size()):
		var rk: String = str(BuPersType.ALL_ROLES[ri])
		role_opt.add_item(str(role_labels.get(rk, rk)))
		role_opt.set_item_metadata(ri, rk)
	grid.add_child(role_opt)

	var grade_lbl: Label = make_field_label.call("Service Grade:")
	grid.add_child(grade_lbl)
	var grade_opt := OptionButton.new()
	grade_opt.clip_text = true
	grade_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var grade_defs := [
		{"id": "AVG", "label": "AVG — Experienced Regular (115 Cr base)"},
		{"id": "VETERAN", "label": "VETERAN — Battle-Tested (210 Cr base)"},
		{"id": "ELITE", "label": "ELITE — Decorated Ace (340 Cr base)"},
	]
	for gi in range(grade_defs.size()):
		var gd: Dictionary = grade_defs[gi]
		grade_opt.add_item(str(gd["label"]))
		grade_opt.set_item_metadata(gi, str(gd["id"]))
	grade_opt.select(1)
	grid.add_child(grade_opt)

	var pers_lbl: Label = make_field_label.call("Command Style:")
	grid.add_child(pers_lbl)
	var pers_opt := OptionButton.new()
	pers_opt.clip_text = true
	pers_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for pi in range(OfficerPersonalityType.ORDER.size()):
		var pk: String = str(OfficerPersonalityType.ORDER[pi])
		pers_opt.add_item(OfficerPersonalityType.display_name(pk))
		pers_opt.set_item_metadata(pi, pk)
	grid.add_child(pers_opt)

	var align_lbl: Label = make_field_label.call("Alignment:")
	grid.add_child(align_lbl)
	var align_opt := OptionButton.new()
	align_opt.clip_text = true
	align_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var align_defs := [
		{"id": "", "label": "Apolitical"},
		{"id": "modernizer", "label": "Modernizer / Reformer"},
		{"id": "conservative", "label": "Old Guard / Conservative"},
	]
	for ai in range(align_defs.size()):
		var ad: Dictionary = align_defs[ai]
		align_opt.add_item(str(ad["label"]))
		align_opt.set_item_metadata(ai, str(ad["id"]))
	grid.add_child(align_opt)

	var trait_lbl: Label = make_field_label.call("Specialist Trait:")
	grid.add_child(trait_lbl)
	var trait_opt := OptionButton.new()
	trait_opt.clip_text = true
	trait_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(trait_opt)

	var name_lbl: Label = make_field_label.call("Officer Name:")
	grid.add_child(name_lbl)
	var name_edit := LineEdit.new()
	name_edit.placeholder_text = "Optional — leave blank for BuPers registry match"
	name_edit.max_length = 40
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(name_edit)

	var quote_panel := PanelContainer.new()
	vb.add_child(quote_panel)
	var quote_vb := VBoxContainer.new()
	quote_vb.add_theme_constant_override("separation", 4)
	quote_panel.add_child(quote_vb)
	var quote_top := Label.new()
	quote_top.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote_top.custom_minimum_size = Vector2(10.0, 0.0)
	quote_top.add_theme_font_size_override("font_size", 13)
	CicThemeType.apply_bold(quote_top)
	quote_vb.add_child(quote_top)
	var quote_sub := Label.new()
	quote_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote_sub.custom_minimum_size = Vector2(10.0, 0.0)
	quote_sub.add_theme_font_size_override("font_size", 11)
	quote_sub.add_theme_color_override("font_color", Color(0.80, 0.88, 0.96))
	quote_vb.add_child(quote_sub)
	var quote_eff := Label.new()
	quote_eff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote_eff.custom_minimum_size = Vector2(10.0, 0.0)
	quote_eff.add_theme_font_size_override("font_size", 11)
	quote_eff.add_theme_color_override("font_color", Color(0.68, 0.88, 0.98))
	quote_vb.add_child(quote_eff)

	var foot_hb := HBoxContainer.new()
	foot_hb.add_theme_constant_override("separation", 8)
	vb.add_child(foot_hb)
	var foot_sp := Control.new()
	foot_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_hb.add_child(foot_sp)
	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.pressed.connect(func() -> void: overlay.queue_free())
	foot_hb.add_child(cancel_btn)
	var ok_btn := Button.new()
	ok_btn.text = "Recall Veteran"
	ok_btn.modulate = Color(1.0, 0.88, 0.42)
	foot_hb.add_child(ok_btn)

	var sync_quote := func() -> void:
		var cur_role: String = str(role_opt.get_item_metadata(role_opt.selected))
		var cur_grade: String = str(grade_opt.get_item_metadata(grade_opt.selected))
		var is_co: bool = (cur_role == "CO")
		pers_lbl.visible = is_co
		pers_opt.visible = is_co
		align_lbl.visible = is_co
		align_opt.visible = is_co
		trait_lbl.visible = not is_co
		trait_opt.visible = not is_co
		var cur_tid: String = ""
		if not is_co and trait_opt.item_count > 0 and trait_opt.selected >= 0:
			cur_tid = str(trait_opt.get_item_metadata(trait_opt.selected))
		var qd: Dictionary = BuPersType.veteran_recall_quote(cur_role, cur_grade, cur_tid)
		var cost_c: int = int(qd["cost_cr"])
		var sal_c: int = int(qd["salary_cr"])
		var treas_now: float = float((state.empires[pf] as Dictionary).get("treasury", 0.0))
		var can_pay: bool = treas_now >= float(cost_c) and int(qinfo["remaining"]) > 0
		var status_col := Color(0.45, 0.96, 0.72) if can_pay else Color(1.0, 0.48, 0.44)
		quote_panel.add_theme_stylebox_override("panel", _card_style(Color(0.32, 0.78, 0.58, 0.88) if can_pay else Color(0.95, 0.42, 0.38, 0.88), 10.0, 8.0))
		quote_top.text = "Buyout Fee: %d Cr  (%s)" % [cost_c, str(qd["breakdown"])]
		quote_top.add_theme_color_override("font_color", status_col)
		quote_sub.text = "Retention Salary: %d Cr/yr  ·  Treasury: %d Cr  ·  Quarterly Quota: %d/%d left (resets in %dd)" % [
			sal_c, roundi(treas_now), int(qinfo["remaining"]), int(qinfo["cap"]), int(qinfo["days_to_reset"])]
		if is_co:
			var p_key: String = str(pers_opt.get_item_metadata(pers_opt.selected))
			quote_eff.text = "Profile: %s Captain (%s command style) — delivered immediately to BuPers Reserve." % [cur_grade, OfficerPersonalityType.display_name(p_key)]
		else:
			quote_eff.text = "Station Baseline: %s" % OfficerTraitsType.role_grade_effect(cur_role, cur_grade)
		ok_btn.disabled = not can_pay
		ok_btn.text = "Recall Veteran (%d Cr)" % cost_c

	var rebuild_traits := func() -> void:
		var cur_role: String = str(role_opt.get_item_metadata(role_opt.selected))
		trait_opt.clear()
		trait_opt.add_item("None (Standard — +0 Cr)")
		trait_opt.set_item_metadata(0, "")
		var tlist: Array = BuPersType.positive_traits_for_role(cur_role)
		for ti in range(tlist.size()):
			var td: Dictionary = tlist[ti]
			trait_opt.add_item("%s (+85 Cr) — %s" % [str(td["name"]), str(td["effect"])])
			trait_opt.set_item_metadata(ti + 1, str(td["id"]))
		trait_opt.select(0)
		sync_quote.call()

	role_opt.item_selected.connect(func(_idx: int) -> void: rebuild_traits.call())
	grade_opt.item_selected.connect(func(_idx: int) -> void: sync_quote.call())
	pers_opt.item_selected.connect(func(_idx: int) -> void: sync_quote.call())
	trait_opt.item_selected.connect(func(_idx: int) -> void: sync_quote.call())
	ok_btn.pressed.connect(func() -> void:
		var r_sel: String = str(role_opt.get_item_metadata(role_opt.selected))
		var g_sel: String = str(grade_opt.get_item_metadata(grade_opt.selected))
		var p_sel: String = str(pers_opt.get_item_metadata(pers_opt.selected)) if r_sel == "CO" else ""
		var a_sel: String = str(align_opt.get_item_metadata(align_opt.selected)) if r_sel == "CO" else ""
		var t_sel: String = str(trait_opt.get_item_metadata(trait_opt.selected)) if (r_sel != "CO" and trait_opt.selected >= 0) else ""
		var res: Dictionary = BuPersType.recall_custom_veteran(state, pf, r_sel, g_sel, p_sel, t_sel, name_edit.text, a_sel)
		changed.emit(str(res.get("msg", "")))
		overlay.queue_free()
	)
	rebuild_traits.call()
	add_child(overlay)
	GameSettingsType.apply_scale_to_tree(overlay)


func _refresh_candidates(bp: Dictionary) -> void:
	CicWidgetsType.clear_children(cand_box)
	var cands: Array = bp["candidate_pool"]
	var pf := state.player_faction
	var treas := float((state.empires[pf] as Dictionary)["treasury"])
	if cands.is_empty():
		var e := Label.new()
		e.text = "Academy desk cleared. Click Refresh or wait for next annual Naval Academy graduation."
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		e.custom_minimum_size = Vector2(10.0, 0.0)
		e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		e.add_theme_font_size_override("font_size", 11)
		cand_box.add_child(e)
		if cand_pager != null:
			cand_pager.sync_pages()
		return
	for item in cands:
		var c: Dictionary = item
		var is_rare := str(c.get("character_id", "")) != ""
		var cost := int(c.get("hire_cost", 55))
		var c_role := str(c.get("role", "CO"))
		var pc := PanelContainer.new()
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		pc.custom_minimum_size = Vector2(0.0, 96.0)
		pc.clip_contents = true
		pc.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.95, 0.78, 0.30, 0.88) if is_rare else Color(0.24, 0.42, 0.60, 0.72), 0.22 if is_rare else 0.0, 3, 8.0, 4.0))
		cand_box.add_child(pc)
		var hb := HBoxContainer.new()
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		hb.add_theme_constant_override("separation", 7)
		pc.add_child(hb)
		var c_pframe := PortraitFrameType.new()
		var c_pcol := Color(1.0, 0.86, 0.36, 0.92) if is_rare else StrategicStateType.faction_color(pf)
		c_pframe.configure(str(c.get("portrait_id", "")), pf, str(c.get("name", c_role)), c_pcol, Vector2(48.0, 60.0), false, is_rare, false, str(c.get("id", str(c.get("name", c_role)))))
		c_pframe.set_fill_height_aspect(true, 48.0, 66.0)
		c_pframe.set_ribbon("RARE" if is_rare else c_role, c_pcol)
		c_pframe.set_dossier(_build_officer_dossier(c, c_role, "Academy Candidate (%d Cr hire)" % cost))
		hb.add_child(c_pframe)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.clip_contents = true
		vb.add_theme_constant_override("separation", 2)
		hb.add_child(vb)
		var t1 := Label.new()
		t1.text = "[%s] %s%s (%s)%s — %d Cr/yr" % [
			c_role, str(c["name"]), BuPersType.alignment_badge(c), str(c["grade"]),
			"  ★ %s CO" % str(c.get("rarity", "Rare")) if is_rare else "",
			int(c.get("salary", 8))]
		t1.tooltip_text = t1.text
		t1.clip_text = true
		t1.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		t1.max_lines_visible = 1
		t1.custom_minimum_size = Vector2(10.0, 0.0)
		t1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t1.add_theme_font_size_override("font_size", 12)
		t1.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38) if is_rare else _grade_color(str(c["grade"])))
		CicThemeType.apply_bold(t1)
		vb.add_child(t1)
		var full_cand_tip: String = t1.text
		if is_rare:
			var t2 := Label.new()
			t2.text = "+ %s  |  - %s" % [str(c.get("perk", "")), str(c.get("drawback", ""))]
			t2.tooltip_text = t2.text
			full_cand_tip += "\n" + t2.text
			t2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			t2.max_lines_visible = 2
			t2.clip_text = true
			t2.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			t2.custom_minimum_size = Vector2(10.0, 30.0)
			t2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t2.add_theme_font_size_override("font_size", 10)
			t2.add_theme_color_override("font_color", Color(0.84, 0.90, 0.96))
			vb.add_child(t2)
		else:
			var c_traits: Array = c.get("traits", []) if typeof(c.get("traits", [])) == TYPE_ARRAY else []
			var c_fl := BuPersType.is_fast_learner(c)
			if not c_traits.is_empty() or c_fl:
				var c_flow := HFlowContainer.new()
				c_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				c_flow.add_theme_constant_override("h_separation", 5)
				c_flow.add_theme_constant_override("v_separation", 4)
				for tid in c_traits:
					c_flow.add_child(_make_trait_badge(str(tid)))
				if c_fl:
					c_flow.add_child(_make_fast_learner_badge(c_role))
				vb.add_child(c_flow)
		pc.tooltip_text = full_cand_tip
		var hbtn := Button.new()
		hbtn.text = "Recruit (%d Cr)" % cost
		hbtn.size_flags_horizontal = Control.SIZE_SHRINK_END
		hbtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hbtn.disabled = treas < float(cost)
		var cap_cid := str(c["id"])
		hbtn.pressed.connect(func() -> void:
			var res := BuPersType.recruit_candidate(state, state.player_faction, cap_cid)
			changed.emit(str(res.get("msg", "")))
		)
		hb.add_child(hbtn)
	if cand_pager != null:
		cand_pager.sync_pages()


func _build_officer_dossier(off: Dictionary, role: String, assignment_label: String = "") -> Dictionary:
	if off.is_empty():
		return {}
	var oid := str(off.get("id", ""))
	var oname := str(off.get("name", "Officer"))
	var grade := str(off.get("grade", "AVG"))
	var is_rare := str(off.get("character_id", "")) != ""
	var is_adm := (role == "ADM")
	var cas := str(off.get("casualty", ""))
	var sp_rec := SpotlightChronicleType.get_spotlight_officer(state, oid) if state != null else {}
	var is_sp := not sp_rec.is_empty()
	var is_scar := bool(sp_rec.get("scarred", false)) or bool(off.get("scarred", false))
	var align_raw := BuPersType.officer_alignment(off)
	var align_txt := align_raw.capitalize() if align_raw != "" else "Apolitical"
	var rank_prefix := "RADM " if is_adm else ("CAPT " if role == "CO" else "")
	var sub_parts := PackedStringArray()
	sub_parts.append("Flag Officer" if is_adm else ("%s (%s)" % [role, grade]))
	if is_rare:
		sub_parts.append(str(off.get("rarity", "Rare")))
	sub_parts.append(align_txt)
	if assignment_label != "":
		sub_parts.append(assignment_label)

	var meta_parts := PackedStringArray()
	meta_parts.append("Morale: %d%%" % roundi(float(off.get("morale", 72.0))))
	meta_parts.append("Salary: %d Cr/yr" % int(off.get("salary", 8)))
	meta_parts.append("XP: %d" % int(off.get("xp", 0)))
	meta_parts.append("Battles: %d" % int(off.get("battles", 0)))
	if cas == "wia":
		meta_parts.append("WIA (%d mo)" % int(off.get("wia_months", 1)))
	elif is_scar:
		meta_parts.append("Battle-Scarred")

	var stats_list: Array = []
	var b_id_d := OfficerMoraleType.officer_bloc(off)
	if b_id_d != "" and state != null:
		stats_list.append({"text": "Domestic Bloc Tie: %s" % OfficerMoraleType.bloc_display_name(state, state.player_faction, b_id_d), "color": Color(0.76, 0.86, 1.0)})
	if OfficerMoraleType.is_exposed_operative(off):
		stats_list.append({"text": "ONI COUNTER-INTEL: %s — Arrest from BuPers immediately!" % OfficerMoraleType.exposed_label(off), "color": Color(1.0, 0.34, 0.38)})
	var canon_bio := str(off.get("bio", ""))
	if canon_bio != "":
		stats_list.append({"text": canon_bio, "color": Color(0.95, 0.91, 0.76)})
	var pref_flag := str(off.get("preferred_flagship", ""))
	if pref_flag != "":
		stats_list.append({"text": "Signature Command: %s" % pref_flag, "color": Color(0.62, 0.90, 1.0)})
	if is_adm:
		var doc_lbl := str(off.get("doctrine_label", "Flag Doctrine"))
		var doc_sum := str(off.get("doctrine_summary", ""))
		stats_list.append({"text": "Doctrine: %s" % doc_lbl, "color": Color(1.0, 0.88, 0.42)})
		if doc_sum != "":
			stats_list.append({"text": doc_sum, "color": Color(0.84, 0.92, 0.98)})
	elif role == "CO":
		var pers := str(off.get("personality", "steady"))
		stats_list.append({"text": "Command Style: %s" % OfficerPersonalityType.display_name(pers), "color": Color(0.76, 0.90, 1.0)})
		if is_rare:
			var perk_s := str(off.get("perk", ""))
			var draw_s := str(off.get("drawback", ""))
			if perk_s != "":
				stats_list.append({"text": "+ Perk: %s" % perk_s, "color": Color(0.50, 0.96, 0.72)})
			if draw_s != "":
				stats_list.append({"text": "- Drawback: %s" % draw_s, "color": Color(1.0, 0.56, 0.48)})
	else:
		stats_list.append({"text": OfficerTraitsType.role_grade_effect(role, grade), "color": Color(0.80, 0.90, 0.98)})
	if BuPersType.is_fast_learner(off):
		stats_list.append({"text": "Fast Learner: +1 bonus XP/battle & higher trait chance", "color": Color(0.48, 0.94, 0.88)})

	var tr_out: Array = []
	var raw_traits: Array = off.get("traits", []) if typeof(off.get("traits", [])) == TYPE_ARRAY else []
	for tid_v in raw_traits:
		var tinfo: Dictionary = OfficerTraitsType.trait_info(str(tid_v))
		var tname := str(tinfo.get("name", str(tid_v)))
		var tdesc := str(tinfo.get("desc", tinfo.get("summary", "")))
		tr_out.append("%s: %s" % [tname, tdesc] if tdesc != "" else tname)

	var nems_out: Array = []
	if state != null and oid != "":
		var ch := SpotlightChronicleType.ensure_chronicle(state)
		for n_v in (ch.get("nemeses", []) as Array):
			var nd: Dictionary = n_v
			if str(nd.get("rivalry_officer_id", "")) == oid:
				nems_out.append("Nemesis: %s (%s) — %dW/%dL vs player" % [
					str(nd.get("name", "Nemesis")), str(nd.get("title", "")),
					int(nd.get("wins_against_player", 0)), int(nd.get("losses_to_player", 0))])

	var cap_s := "★ SPOTLIGHT CAST" if is_sp else ("STATUS: WIA" if cas == "wia" else ("%s · %s" % [role, grade]))
	return {
		"title": "%s%s" % [rank_prefix, oname],
		"subtitle": " · ".join(sub_parts),
		"meta": " · ".join(meta_parts),
		"portrait_caption": cap_s,
		"stats": stats_list,
		"traits": tr_out,
		"show_battle_record": true,
		"battles_total": int(off.get("battles", 0)),
		"battle_record": off.get("battle_record", []),
		"ties": sp_rec.get("ties", []) if is_sp else [],
		"nemeses": nems_out,
		"timeline": sp_rec.get("timeline", []) if is_sp else [],
	}


func _refresh_spotlight_drawer() -> void:
	if _spotlight_rt == null or state == null:
		return
	var ch := SpotlightChronicleType.ensure_chronicle(state)
	var cast: Dictionary = ch.get("cast", {})
	var wl_bp: Dictionary = ch.get("war_ledger", {})
	var wl_fought: int = int(wl_bp.get("battles_fought", 0))
	if _spotlight_toggle_btn != null:
		if wl_fought > 0:
			_spotlight_toggle_btn.text = ("▼ " if _spotlight_open else "★ ") + "Spotlight (%d/%d) · War Ledger (%dW-%dL)" % [cast.size(), SpotlightChronicleType.MAX_SPOTLIGHT_CAST, int(wl_bp.get("victories", 0)), int(wl_bp.get("defeats", 0))]
		else:
			_spotlight_toggle_btn.text = ("▼ " if _spotlight_open else "★ ") + "Spotlight (%d/%d) & Nemeses" % [cast.size(), SpotlightChronicleType.MAX_SPOTLIGHT_CAST]
	var nems: Array = ch.get("nemeses", [])
	var lines := PackedStringArray()
	var wl_bb: String = SpotlightChronicleType.format_war_ledger_bbcode(state, 6)
	if wl_bb != "":
		lines.append(wl_bb)
		lines.append("")
	lines.append("[color=#ffd966][b]SPOTLIGHT CAST (%d / %d)[/b][/color]  [color=#8aa4bc](Earned via Flag Rank, Rare Commission, ELITE grade, or <30%% hull survival)[/color]" % [cast.size(), SpotlightChronicleType.MAX_SPOTLIGHT_CAST])
	for oid in cast.keys():
		var rec: Dictionary = cast[oid]
		var tparts := PackedStringArray()
		for t_item in (rec.get("ties", []) as Array):
			tparts.append(str((t_item as Dictionary).get("label", "")))
		var t_str := "  ·  ".join(tparts) if not tparts.is_empty() else "Independent"
		var tl: Array = rec.get("timeline", [])
		var last_ev := ""
		if not tl.is_empty():
			var le: Dictionary = tl[tl.size() - 1]
			last_ev = "  [color=#84a2bc][%s %s][/color]" % [str(le.get("date", "")), str(le.get("text", ""))]
		var scar_tag := " [color=#ff8a7a][SCARRED][/color]" if bool(rec.get("scarred", false)) else ""
		lines.append("• [color=#ffe680][b]%s %s[/b][/color]%s (%s) — [color=#9ee8ff]%s[/color]%s" % [
			str(rec.get("rank_title", "CO")), str(rec.get("name", "?")), scar_tag, str(rec.get("ship_name", "?")), t_str, last_ev])
	if not nems.is_empty():
		lines.append("[color=#ff8a7a][b]RECURRING NEMESES[/b][/color]")
		for n_item in nems:
			var nem: Dictionary = n_item
			var seen_s := " · Last seen: %s" % str(nem.get("last_seen_sys", "")) if str(nem.get("last_seen_sys", "")) != "" else ""
			lines.append("• [color=#ff9e8e][b]%s %s[/b][/color] [%s] — Clashes: %d (Them %d / Us %d)%s" % [
				str(nem.get("title", "")), str(nem.get("name", "?")), str(nem.get("faction", "")).to_upper(),
				int(nem.get("encounters", 0)), int(nem.get("wins_against_player", 0)), int(nem.get("losses_to_player", 0)), seen_s])
	_spotlight_rt.text = "\n".join(lines)


func _refresh_tribunal_bar(pf: String) -> void:
	if tribunal_bar == null or tribunal_box == null or state == null:
		return
	CicWidgetsType.clear_children(tribunal_box)
	var all_cases: Array = OfficerMoraleType.pending_mutiny_cases(state)
	var mine: Array = []
	for cv in all_cases:
		if typeof(cv) == TYPE_DICTIONARY and str((cv as Dictionary).get("faction", pf)) == pf:
			mine.append(cv as Dictionary)
	if mine.is_empty():
		tribunal_bar.visible = false
		return
	tribunal_bar.visible = true
	var hdr := Label.new()
	hdr.text = "NAVAL TRIBUNAL DOCKET (%d PENDING) — POST-BATTLE MUTINY & TREASON RULINGS" % mine.size()
	hdr.add_theme_font_size_override("font_size", 12)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.72, 0.44))
	CicThemeType.apply_bold(hdr)
	tribunal_box.add_child(hdr)
	var max_show: int = mini(mine.size(), 2)
	for idx in range(max_show):
		var cd: Dictionary = mine[idx] as Dictionary
		var cid: String = str(cd.get("id", ""))
		var kind: String = str(cd.get("kind", "simple_mutiny"))
		var sname: String = str(cd.get("ship_name", "Warship"))
		var cnames: String = str(cd.get("culprit_names", "Bridge Ringleaders"))
		var kind_tag: String = "ENEMY SPY RING" if kind == "spy" else ("HIGH TREASON" if kind == "traitor" else "MUTINY")
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		tribunal_box.add_child(row)
		var lbl := Label.new()
		lbl.text = "[%s] %s — %s" % [kind_tag, sname, cnames]
		lbl.clip_text = true
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl.custom_minimum_size = Vector2(10.0, 0.0)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.74))
		row.add_child(lbl)
		var opts: Array = []
		if kind == "spy":
			opts = [
				{"id": "imprison_interrogate", "txt": "Imprison & Interrogate (+25 Intel)", "col": Color(0.50, 0.94, 1.0), "tip": "Strip spies, +25 ONI Intel, reveal handler fleets / +12% Mesan Exposure, +3% Admiralty."},
				{"id": "exchange", "txt": "Diplomatic Exchange (+120 Cr)", "col": Color(1.0, 0.88, 0.44), "tip": "Trade spies for POWs & reparations: +120 Cr, +5% Public, -4% Admiralty."},
			]
		elif kind == "traitor":
			opts = [
				{"id": "execute", "txt": "Execute for Treason", "col": Color(1.0, 0.42, 0.38), "tip": "Strip traitors, +8% Admiralty, +6% fleet morale, -6% Public (-5% home bloc)."},
				{"id": "imprison", "txt": "Imprison for Life (+15 Intel)", "col": Color(0.58, 0.88, 1.0), "tip": "Strip traitors, +4% Public, +2% Admiralty, +15 ONI Intel."},
			]
		else:
			opts = [
				{"id": "court_martial", "txt": "Court-Martial & Dismiss", "col": Color(1.0, 0.62, 0.38), "tip": "Cashier ringleaders, +6% fleet morale, +3% Admiralty, -4% Public."},
				{"id": "clemency", "txt": "Clemency & Reassign", "col": Color(0.52, 0.96, 0.72), "tip": "Spare dismissal, +8% fleet morale, +6% Public (+5% home bloc), -4% Admiralty."},
			]
		for opt_v in opts:
			var opt: Dictionary = opt_v as Dictionary
			var btn := Button.new()
			btn.text = str(opt["txt"])
			btn.modulate = opt["col"] as Color
			btn.tooltip_text = str(opt["tip"])
			var cap_cid := cid
			var cap_rul := str(opt["id"])
			btn.pressed.connect(func() -> void:
				var res := OfficerMoraleType.resolve_mutiny_case(state, state.player_faction, cap_cid, cap_rul)
				changed.emit(str(res.get("msg", "")))
			)
			row.add_child(btn)
	if mine.size() > max_show:
		var more_l := Label.new()
		more_l.text = "+%d additional tribunal case(s) queued — resolve above to advance docket." % (mine.size() - max_show)
		more_l.add_theme_font_size_override("font_size", 11)
		more_l.add_theme_color_override("font_color", Color(0.86, 0.76, 0.66))
		tribunal_box.add_child(more_l)
