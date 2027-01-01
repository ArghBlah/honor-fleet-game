# Build 111 (Slice 3): Detailed Ship Status Dossier Modal — Crew, Weapons, Ammo, Damage, Grid & Drydock Refit.
class_name ShipDossierModal
extends Control

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const ShipDesignerType = preload("res://scripts/strategic/ship_designer.gd")
const BuShipsType = preload("res://scripts/strategic/buships_system.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const BuResType = preload("res://scripts/strategic/bures_system.gd")
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")
const OfficerTraitsType = preload("res://scripts/combat/officer_traits.gd")
const OfficerPersonalityType = preload("res://scripts/combat/officer_personality.gd")
const HighCommandType = preload("res://scripts/strategic/high_command.gd")
const SpotlightChronicleType = preload("res://scripts/strategic/spotlight_chronicle.gd")
const HitGridPreviewType = preload("res://scripts/strategic/ui/hit_grid_preview.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")

signal open_bupers_requested(ship_uid: String)
signal state_changed(msg: String)
signal closed()

var state: StrategicStateType
var ship_uid := ""

var title_lbl: Label
var rename_btn: Button
var rename_row: HBoxContainer
var rename_edit: LineEdit
var bars_box: VBoxContainer
var tech_box: RichTextLabel
var grid_preview: HitGridPreviewType
var crew_box: RichTextLabel
var ord_spins: Dictionary = {}
var ord_sel_lbl: Label
var ord_status_lbl: Label
var ord_apply_btn: Button
var lac_panel: VBoxContainer
var lac_hdr_lbl: Label
var lac_list_box: VBoxContainer
var lac_embark_row: HBoxContainer
var lac_pool_opt: OptionButton
var lac_embark_btn: Button
var tech_refit_btn: Button
var refit_row: HBoxContainer
var refit_opt: OptionButton
var refit_btn: Button
var refit_note: Label
var disp_row: HBoxContainer
var mothball_btn: Button
var scrap_btn: Button
var feedback_lbl: Label
var _cur_mag_cap := 0
var _cur_at_friendly := false
var _scrap_confirm_uid := ""


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_build_ui()


func _style_box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	return sb


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.03, 0.70)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(820.0, 560.0)
	card.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.36, 0.76, 0.98, 0.92), 0.24, 3, 14.0, 12.0))
	center.add_child(card)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	card.add_child(root)

	var hdr_strip := CicWidgetsType.make_header_strip(Color(0.45, 0.88, 1.0), 10.0, 6.0)
	root.add_child(hdr_strip)
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	hdr_strip.add_child(hdr)
	title_lbl = Label.new()
	title_lbl.text = "SHIP STATUS DOSSIER"
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CicThemeType.apply_bold(title_lbl)
	hdr.add_child(title_lbl)
	rename_btn = Button.new()
	rename_btn.text = "Rename"
	rename_btn.tooltip_text = "Rename this warship in the fleet registry."
	rename_btn.pressed.connect(_on_toggle_rename)
	hdr.add_child(rename_btn)
	var bup_btn := Button.new()
	bup_btn.text = "Manage Wardroom (BuPers)"
	CicThemeType.apply_bold(bup_btn)
	bup_btn.pressed.connect(func() -> void:
		var uid_c := ship_uid
		close_modal()
		open_bupers_requested.emit(uid_c)
	)
	hdr.add_child(bup_btn)
	var close_b := Button.new()
	close_b.text = "Close (Esc)"
	CicThemeType.apply_bold(close_b)
	close_b.pressed.connect(close_modal)
	hdr.add_child(close_b)

	rename_row = HBoxContainer.new()
	rename_row.add_theme_constant_override("separation", 6)
	rename_row.visible = false
	root.add_child(rename_row)
	var rlbl := Label.new()
	rlbl.text = "New Ship Name:"
	rlbl.add_theme_color_override("font_color", Color(0.65, 0.90, 1.0))
	rename_row.add_child(rlbl)
	rename_edit = LineEdit.new()
	rename_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rename_edit.max_length = 42
	rename_edit.placeholder_text = "e.g. HMS Fearless"
	rename_edit.text_submitted.connect(func(_t: String) -> void: _on_save_rename())
	rename_row.add_child(rename_edit)
	var rsave := Button.new()
	rsave.text = "Save Name"
	rsave.modulate = Color(0.50, 1.0, 0.78)
	rsave.pressed.connect(_on_save_rename)
	rename_row.add_child(rsave)
	var rcancel := Button.new()
	rcancel.text = "Cancel"
	rcancel.pressed.connect(func() -> void: rename_row.visible = false)
	rename_row.add_child(rcancel)

	root.add_child(HSeparator.new())

	bars_box = VBoxContainer.new()
	bars_box.add_theme_constant_override("separation", 4)
	root.add_child(bars_box)

	var cols := HBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 12)
	root.add_child(cols)

	# Left: Armament, Defenses & 11x19 Hit-Location Grid
	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 6)
	cols.add_child(lv)
	tech_box = RichTextLabel.new()
	tech_box.bbcode_enabled = true
	tech_box.fit_content = true
	tech_box.scroll_active = false
	tech_box.add_theme_font_size_override("normal_font_size", 12)
	lv.add_child(tech_box)
	var gl_strip := CicWidgetsType.make_header_strip(Color(0.45, 0.88, 1.0), 8.0, 4.0)
	lv.add_child(gl_strip)
	var gl := Label.new()
	gl.text = "INTERNAL HIT-LOCATION LAYOUT"
	gl.add_theme_font_size_override("font_size", 12)
	gl.add_theme_color_override("font_color", Color(0.62, 0.88, 1.0))
	CicThemeType.apply_bold(gl)
	gl_strip.add_child(gl)
	grid_preview = HitGridPreviewType.new()
	lv.add_child(grid_preview)

	# Right: Bridge Officers & Crew
	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 6)
	cols.add_child(rv)
	var rl_strip := CicWidgetsType.make_header_strip(Color(1.0, 0.88, 0.45), 8.0, 4.0)
	rv.add_child(rl_strip)
	var rl := Label.new()
	rl.text = "BRIDGE WARDROOM & SHIP'S COMPANY"
	rl.add_theme_font_size_override("font_size", 13)
	rl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	CicThemeType.apply_bold(rl)
	rl_strip.add_child(rl)
	crew_box = RichTextLabel.new()
	crew_box.bbcode_enabled = true
	crew_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	crew_box.add_theme_font_size_override("normal_font_size", 12)
	rv.add_child(crew_box)

	# Build 115: Per-Ship Specialty Missile Magazine Loadout Editor
	rv.add_child(HSeparator.new())
	var ol_row := HBoxContainer.new()
	ol_row.add_theme_constant_override("separation", 8)
	rv.add_child(ol_row)
	var ol_hdr := Label.new()
	ol_hdr.text = "MISSILE MAGAZINE LOADOUT"
	ol_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ol_hdr.add_theme_font_size_override("font_size", 11)
	ol_hdr.add_theme_color_override("font_color", Color(0.58, 0.92, 1.0))
	ol_row.add_child(ol_hdr)
	ord_sel_lbl = Label.new()
	ord_sel_lbl.text = "Selected: 0 / 0"
	ord_sel_lbl.add_theme_font_size_override("font_size", 11)
	ord_sel_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.78))
	ol_row.add_child(ord_sel_lbl)
	var ord_grid := GridContainer.new()
	ord_grid.columns = 5
	ord_grid.add_theme_constant_override("h_separation", 6)
	ord_grid.add_theme_constant_override("v_separation", 4)
	rv.add_child(ord_grid)
	for mt in MissileTypesType.ORDER:
		var m_sp_d: Dictionary = MissileTypesType.SPECS[mt]
		var tip_d := "%s (%s)\n%s" % [str(m_sp_d["name"]), "STD" if mt == "standard" else str(m_sp_d["tag"]), str(m_sp_d["desc"])]
		var vb_m := VBoxContainer.new()
		ord_grid.add_child(vb_m)
		var l_m := Label.new()
		l_m.text = "Std" if mt == "standard" else MissileTypesType.short_tag(mt)
		l_m.mouse_filter = Control.MOUSE_FILTER_STOP
		l_m.add_theme_font_size_override("font_size", 11)
		l_m.tooltip_text = tip_d
		vb_m.add_child(l_m)
		var sp_m := SpinBox.new()
		sp_m.min_value = 0
		sp_m.max_value = 900
		sp_m.step = 5
		sp_m.custom_minimum_size = Vector2(68.0, 0.0)
		sp_m.tooltip_text = tip_d
		sp_m.get_line_edit().tooltip_text = tip_d
		sp_m.value_changed.connect(func(_v: float) -> void: _update_ord_selected_readout())
		vb_m.add_child(sp_m)
		ord_spins[mt] = sp_m
	var ord_foot := HBoxContainer.new()
	ord_foot.add_theme_constant_override("separation", 8)
	rv.add_child(ord_foot)
	ord_status_lbl = Label.new()
	ord_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ord_status_lbl.add_theme_font_size_override("font_size", 11)
	ord_status_lbl.add_theme_color_override("font_color", Color(0.84, 0.92, 0.98))
	ord_foot.add_child(ord_status_lbl)
	ord_apply_btn = Button.new()
	ord_apply_btn.text = "Apply Loadout"
	ord_apply_btn.modulate = Color(0.55, 1.0, 0.78)
	ord_apply_btn.pressed.connect(_on_apply_ordnance_pressed)
	ord_foot.add_child(ord_apply_btn)

	# Build 145: CLAC LAC Wing Roster Panel (shown only for CLAC carriers)
	lac_panel = VBoxContainer.new()
	lac_panel.add_theme_constant_override("separation", 4)
	lac_panel.visible = false
	root.add_child(lac_panel)
	lac_hdr_lbl = Label.new()
	lac_hdr_lbl.text = "LAC WING ROSTER"
	lac_hdr_lbl.add_theme_font_size_override("font_size", 12)
	lac_hdr_lbl.add_theme_color_override("font_color", Color(0.38, 0.96, 0.68))
	lac_panel.add_child(lac_hdr_lbl)
	lac_list_box = VBoxContainer.new()
	lac_list_box.add_theme_constant_override("separation", 3)
	lac_panel.add_child(lac_list_box)
	lac_embark_row = HBoxContainer.new()
	lac_embark_row.add_theme_constant_override("separation", 6)
	lac_panel.add_child(lac_embark_row)
	lac_pool_opt = OptionButton.new()
	lac_pool_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lac_embark_row.add_child(lac_pool_opt)
	lac_embark_btn = Button.new()
	lac_embark_btn.text = "Embark Squadron"
	lac_embark_btn.modulate = Color(0.45, 1.0, 0.72)
	lac_embark_btn.pressed.connect(_on_embark_lac_pressed)
	lac_embark_row.add_child(lac_embark_btn)

	root.add_child(HSeparator.new())

	# Build 353: Quick BuRes Tech Upgrade Refit button (available at Shipyard or Supply Depot)
	tech_refit_btn = Button.new()
	tech_refit_btn.text = "BuRes Tech Refit"
	tech_refit_btn.visible = false
	tech_refit_btn.pressed.connect(_on_tech_refit_pressed)
	root.add_child(tech_refit_btn)

	# Bottom: Drydock Refit Bar
	refit_row = HBoxContainer.new()
	refit_row.add_theme_constant_override("separation", 8)
	root.add_child(refit_row)
	var rfl := Label.new()
	rfl.text = "Drydock Refit:"
	rfl.add_theme_color_override("font_color", Color(0.50, 1.0, 0.72))
	refit_row.add_child(rfl)
	refit_opt = OptionButton.new()
	refit_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refit_row.add_child(refit_opt)
	refit_btn = Button.new()
	refit_btn.text = "Queue Drydock Refit"
	refit_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.68))
	refit_btn.pressed.connect(_on_refit_pressed)
	refit_row.add_child(refit_btn)

	refit_note = Label.new()
	refit_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	refit_note.add_theme_font_size_override("font_size", 11)
	refit_note.add_theme_color_override("font_color", Color(0.72, 0.82, 0.90))
	root.add_child(refit_note)

	# Build 121: Admiralty Hull Disposition Row (Mothball / Reactivate & Two-Click Scrap Hull)
	disp_row = HBoxContainer.new()
	disp_row.add_theme_constant_override("separation", 8)
	root.add_child(disp_row)
	var disp_lbl := Label.new()
	disp_lbl.text = "Admiralty Hull Disposition:"
	disp_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42))
	disp_row.add_child(disp_lbl)
	mothball_btn = Button.new()
	mothball_btn.text = "Mothball (-65% Upkeep)"
	mothball_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mothball_btn.pressed.connect(_on_mothball_pressed)
	disp_row.add_child(mothball_btn)
	scrap_btn = Button.new()
	scrap_btn.text = "Scrap Hull"
	scrap_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scrap_btn.pressed.connect(_on_scrap_pressed)
	disp_row.add_child(scrap_btn)

	feedback_lbl = Label.new()
	feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_lbl.add_theme_font_size_override("font_size", 12)
	feedback_lbl.add_theme_color_override("font_color", Color(0.48, 1.0, 0.72))
	feedback_lbl.visible = false
	root.add_child(feedback_lbl)


func _show_feedback(msg: String, is_ok: bool) -> void:
	if feedback_lbl == null:
		return
	feedback_lbl.text = msg
	feedback_lbl.visible = (msg != "")
	feedback_lbl.add_theme_color_override("font_color", Color(0.48, 1.0, 0.72) if is_ok else Color(1.0, 0.52, 0.42))


func _update_ord_selected_readout() -> void:
	if ord_sel_lbl == null:
		return
	var sel_tot := 0
	for mt in MissileTypesType.ORDER:
		if ord_spins.has(mt):
			sel_tot += int((ord_spins[mt] as SpinBox).value)
	var over := sel_tot > _cur_mag_cap
	ord_sel_lbl.text = "Selected: %d / %d%s" % [sel_tot, _cur_mag_cap, " [OVER CAP]" if over else ""]
	if over:
		ord_sel_lbl.add_theme_color_override("font_color", Color(1.0, 0.44, 0.36))
	elif sel_tot == _cur_mag_cap and _cur_mag_cap > 0:
		ord_sel_lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.72))
	else:
		ord_sel_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	if ord_apply_btn != null:
		ord_apply_btn.disabled = (not _cur_at_friendly) or _cur_mag_cap <= 0 or over


func _on_toggle_rename() -> void:
	if rename_row == null or rename_edit == null or state == null or ship_uid == "":
		return
	if rename_row.visible:
		rename_row.visible = false
		return
	var loc := BuPersType.find_ship_by_uid(state, state.player_faction, ship_uid)
	if loc.is_empty():
		return
	var ship: Dictionary = loc["ship"]
	rename_edit.text = str(ship.get("name", ""))
	rename_row.visible = true
	rename_edit.grab_focus()
	rename_edit.select_all()


func _on_save_rename() -> void:
	if state == null or ship_uid == "" or rename_edit == null:
		return
	var res: Dictionary = state.rename_ship(state.player_faction, ship_uid, rename_edit.text)
	if bool(res.get("ok", false)):
		rename_row.visible = false
		refresh()
		_show_feedback(str(res.get("msg", "")), true)
		state_changed.emit(str(res.get("msg", "")))
	else:
		_show_feedback(str(res.get("msg", "Could not rename ship.")), false)


func open_for_ship(st: StrategicStateType, uid: String) -> void:
	state = st
	ship_uid = uid
	_scrap_confirm_uid = ""
	if rename_row != null:
		rename_row.visible = false
	if feedback_lbl != null:
		feedback_lbl.text = ""
		feedback_lbl.visible = false
	visible = true
	move_to_front()
	refresh()


func close_modal() -> void:
	_scrap_confirm_uid = ""
	if rename_row != null:
		rename_row.visible = false
	if feedback_lbl != null:
		feedback_lbl.text = ""
		feedback_lbl.visible = false
	visible = false
	closed.emit()


func _add_bar(label_txt: String, pct: float, bar_col: Color) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	bars_box.add_child(hb)
	var l := Label.new()
	l.text = label_txt
	l.custom_minimum_size = Vector2(280.0, 0.0)
	l.add_theme_color_override("font_color", bar_col)
	hb.add_child(l)
	var pb := ProgressBar.new()
	pb.min_value = 0.0
	pb.max_value = 100.0
	pb.value = clampf(pct, 0.0, 100.0)
	pb.show_percentage = false
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.custom_minimum_size = Vector2(0.0, 12.0)
	hb.add_child(pb)


func refresh() -> void:
	if state == null or ship_uid == "" or bars_box == null:
		return
	var loc := BuPersType.find_ship_by_uid(state, state.player_faction, ship_uid)
	if loc.is_empty():
		close_modal()
		return
	var flt: Dictionary = loc["fleet"]
	var ship: Dictionary = loc["ship"]
	var cid := str(ship["class_id"])
	var emp: Dictionary = state.empires[state.player_faction]
	var prof := ShipDesignerType.ship_technical_profile(cid, state.custom_designs, emp)
	var badges := ""
	if bool(prof["custom"]):
		badges += " [CUSTOM]"
	if StrategicStateType.is_qship_class(cid):
		badges += " [Q-SHIP]"
	if bool(ship.get("mothballed", false)):
		badges += " [MOTHBALLED]"
	elif bool(ship.get("reactivating", false)):
		badges += " [REACTIVATING %dd]" % maxi(1, ceili(float(ship.get("reactivate_days", 0.0))))
	if bool(ship.get("refitting", false)):
		badges += " [REFITTING]"
	if bool(ship.get("prize", false)):
		badges += " [PRIZE]"
	var sys_name := str((state.systems.get(str(flt["system_id"]), {}) as Dictionary).get("name", "?"))
	title_lbl.text = "%s — %s%s  (%s @ %s)" % [str(ship["name"]), state.class_label_for(cid), badges, str(flt["name"]), sys_name]

	CicWidgetsType.clear_children(bars_box)
	var hull_p := float(ship.get("hull_pct", 100.0))
	var mag_p := float(ship.get("mag_pct", 100.0))
	var cm_p := float(ship.get("cm_pct", 100.0))
	var crew_p := float(ship.get("crew_pct", 100.0))
	var m_max := BuLogType.ship_magazine_capacity(state, ship)
	var ord_now := BuLogType.ensure_ship_ordnance(state, ship)
	var ord_tot := MissileTypesType.total_stocks(ord_now)
	var c_max := int(prof["cms_max"])
	_add_bar("Hull Integrity: %d%% (%d / %d boxes)" % [roundi(hull_p), roundi(float(prof["hull_boxes"]) * hull_p / 100.0), int(prof["hull_boxes"])], hull_p, Color(0.45, 1.0, 0.65) if hull_p >= 70.0 else Color(1.0, 0.55, 0.38))
	_add_bar("Missile Magazines: %d%% (%d / %d msl)" % [roundi(mag_p), ord_tot, m_max], mag_p, Color(0.55, 0.90, 1.0))
	_add_bar("Countermissiles: %d%% (%d / %d CMs)" % [roundi(cm_p), roundi(float(c_max) * cm_p / 100.0), c_max], cm_p, Color(0.68, 0.84, 1.0))
	_add_bar("Ship's Company: %d%% (%s)" % [roundi(crew_p), str(ship.get("crew_grade", "AVG"))], crew_p, Color(1.0, 0.88, 0.45))

	var arch_lbl_txt := "Pod-Layer" if bool(prof.get("pod_layer", false)) else str(prof["architecture"]).capitalize()
	var tech_lines := PackedStringArray([
		"[b]Hull Frame:[/b] %s (%d kt · %s architecture)" % [str(prof["role"]), roundi(float(prof["tons"]) / 1000.0), arch_lbl_txt],
		"[b]Broadside Armament:[/b] %s   |   [b]Chase:[/b] %s" % [str(prof["broadside"]), str(prof["chase"])],
	])
	if bool(prof.get("pod_layer", false)):
		var p_roll := int(prof.get("pod_roll_rate", 0))
		var p_max := int(prof.get("pods_max", 0))
		tech_lines.append("[color=#45f0ff][b]Pod-Layer Bay:[/b] Rolls %d pods/cycle · %d external pods (%d pod missiles)[/color]" % [p_roll, p_max, p_max * 10])
	if bool(prof.get("clac_carrier", false)):
		var lb_max := int(prof.get("lac_bays_max", 6))
		var lr_max := int(prof.get("lac_launch_rate", 3))
		var emb_cnt := (ship.get("lac_wings", []) as Array).size()
		tech_lines.append("[color=#45f0a8][b]CLAC Hangar Bays:[/b] %d / %d Squadrons embarked · Launch %d/cyc · 160 Control Links[/color]" % [emb_cnt, lb_max, lr_max])
	elif bool(prof.get("is_lac_squadron", false)):
		tech_lines.append("[color=#45f0a8][b]LAC Squadron:[/b] 6 Multi-Crew Craft · Shares Carrier/Fleet Fire-Control Links[/color]")
	tech_lines.append("[b]Defenses:[/b] Sidewall %d · Core Armor %d · PD %d · CM %d · ECM %d" % [
		int(prof["sidewall_start"]), int(prof["core_armor"]), int(prof["pd_count"]), int(prof["cm_count"]), int(prof["ecm"])])
	tech_lines.append("[b]Propulsion:[/b] Max Thrust %d" % int(prof["max_thrust"]))
	var pend_tech: Dictionary = BuResType.ship_pending_tech_upgrades(ship, emp)
	if bool(pend_tech.get("needs_refit", false)):
		tech_lines.append("[color=#60f0ff][b]BuRes Refit Available:[/b] %s (dock at Shipyard or Depot)[/color]" % str(pend_tech.get("summary", "")))
	else:
		tech_lines.append("[color=#70e8a8][b]BuRes Tech:[/b] Current[/color]")
	# Build 416 (Packet 17): Display Ship Battle Honors & survived battle count
	var b_surv: int = int(ship.get("battles_survived", 0))
	var honors_arr: Array = ship.get("battle_honors", []) if typeof(ship.get("battle_honors", null)) == TYPE_ARRAY else []
	if b_surv > 0 or not honors_arr.is_empty():
		var h_names := PackedStringArray()
		for h_i in honors_arr:
			h_names.append(str(h_i))
		var h_txt := ", ".join(h_names) if not h_names.is_empty() else "Active Combat Record"
		tech_lines.append("[color=#ffd966][b]Battle Honors (%d battles):[/b] %s[/color]" % [b_surv, h_txt])
	tech_box.text = "\n".join(tech_lines)
	grid_preview.set_rows(prof["rows"] as Array)

	# Wardroom summary (including embarked Flag Officer when this ship is the fleet flagship)
	var wlines := PackedStringArray()
	var fl_adm: Dictionary = flt.get("admiral", {}) if typeof(flt.get("admiral", {})) == TYPE_DICTIONARY else {}
	if not fl_adm.is_empty() and HighCommandType.ensure_fleet_flagship(state, flt) == ship_uid:
		var a_stat := " [color=#ff5555][%s][/color]" % str(fl_adm["casualty"]).to_upper() if str(fl_adm.get("casualty", "")) != "" else ""
		var sp_adm := SpotlightChronicleType.get_spotlight_officer(state, str(fl_adm.get("id", "")))
		var sp_a_badge := " [color=#ffd966][b]★ SPOTLIGHT[/b][/color]" if not sp_adm.is_empty() else ""
		wlines.append("[color=#ffd966][b]EMBARKED FLAG OFFICER:[/b][/color] RADM %s (%s)%s%s" % [
			str(fl_adm.get("name", "Admiral")), str(fl_adm.get("doctrine_label", "Fleet Command")), sp_a_badge, a_stat])
		if not sp_adm.is_empty():
			var at_arr: Array = sp_adm.get("ties", [])
			if not at_arr.is_empty():
				var at_lbls := PackedStringArray()
				for at_i in at_arr:
					at_lbls.append(str((at_i as Dictionary).get("label", "")))
				wlines.append("  [color=#8ee6ff]Ties: %s[/color]" % " · ".join(at_lbls))
			var atl_arr: Array = sp_adm.get("timeline", [])
			var a_start := maxi(0, atl_arr.size() - 2)
			for ati in range(a_start, atl_arr.size()):
				var aev: Dictionary = atl_arr[ati]
				wlines.append("  [color=#9fb6cc]• [%s] %s[/color]" % [str(aev.get("date", "")), str(aev.get("text", ""))])
	var cap: Dictionary = ship.get("captain", {})
	if not cap.is_empty():
		var cstat := " [color=#ff5555][%s][/color]" % str(cap["casualty"]).to_upper() if str(cap.get("casualty", "")) != "" else ""
		var rare := " [color=#ffe066](%s: %s)[/color]" % [str(cap.get("rarity", "Rare")), str(cap.get("perk", ""))] if str(cap.get("character_id", "")) != "" else ""
		var sp_co := SpotlightChronicleType.get_spotlight_officer(state, str(cap.get("id", "")))
		var sp_badge := " [color=#ffd966][b]★ SPOTLIGHT[/b][/color]" if not sp_co.is_empty() else ""
		wlines.append("[b]CO:[/b] %s (%s · %s)%s%s%s" % [
			str(cap.get("name", "?")), str(cap.get("grade", "AVG")),
			OfficerPersonalityType.display_name(str(cap.get("personality", "steady"))), sp_badge, rare, cstat])
		if not sp_co.is_empty():
			var t_arr: Array = sp_co.get("ties", [])
			if not t_arr.is_empty():
				var t_lbls := PackedStringArray()
				for t_i in t_arr:
					t_lbls.append(str((t_i as Dictionary).get("label", "")))
				wlines.append("  [color=#8ee6ff]Ties: %s[/color]" % " · ".join(t_lbls))
			var tl_arr: Array = sp_co.get("timeline", [])
			var start_idx := maxi(0, tl_arr.size() - 2)
			for ti in range(start_idx, tl_arr.size()):
				var ev_d: Dictionary = tl_arr[ti]
				wlines.append("  [color=#9fb6cc]• [%s] %s[/color]" % [str(ev_d.get("date", "")), str(ev_d.get("text", ""))])
	var offs: Dictionary = ship.get("officers", {})
	for r in BuPersType.STATION_ROLES:
		var od: Dictionary = offs.get(r, {})
		if od.is_empty():
			continue
		var tr_txt := ""
		for tid in (od.get("traits", []) as Array):
			var ti: Dictionary = OfficerTraitsType.trait_info(str(tid))
			if not ti.is_empty():
				tr_txt += " [%s]" % str(ti["name"])
		var ostat := " [color=#ff5555][%s][/color]" % str(od["casualty"]).to_upper() if str(od.get("casualty", "")) != "" else ""
		wlines.append("[b]%s:[/b] %s (%s)%s%s" % [r, str(od.get("name", "?")), str(od.get("grade", "AVG")), tr_txt, ostat])
	var pax_in := BuPersType.pending_transfers_for_ship(state, ship_uid)
	for pt_i in pax_in:
		var pt: Dictionary = pt_i
		if str(pt.get("kind", "")) == "officer_transfer":
			wlines.append("[color=#66eeff][b]PAX EN ROUTE (%s):[/b] %s from %s (ETA %.1fd)[/color]" % [str(pt["role"]), str(pt["officer_name"]), str(pt["origin_name"]), float(pt["eta_days"])])
		else:
			wlines.append("[color=#66eeff][b]PAX CREW EN ROUTE:[/b] +%d ratings from %s (ETA %.1fd)[/color]" % [int(pt["crew"]), str(pt["origin_name"]), float(pt["eta_days"])])
	crew_box.text = "\n".join(wlines)

	# Build 115/119: Populate Per-Ship Ordnance Spinners (owned systems OR allied Minor Polities)
	var at_friendly := str(flt.get("transit_to", "")) == "" and state.is_system_friendly_port(state.player_faction, str(flt["system_id"]))
	_cur_mag_cap = m_max
	_cur_at_friendly = at_friendly
	var emp_msl := BuLogType.ensure_missile_stocks(emp)
	for mt in MissileTypesType.ORDER:
		if ord_spins.has(mt):
			var sp: SpinBox = ord_spins[mt]
			sp.max_value = float(m_max)
			sp.set_value_no_signal(float(ord_now.get(mt, 0)))
			sp.editable = at_friendly and m_max > 0
			var tip_r := "%s — Empire Stockpile: %d available\n%s" % [MissileTypesType.display_name(mt), int(emp_msl.get(mt, 0)), str((MissileTypesType.SPECS[mt] as Dictionary)["desc"])]
			sp.tooltip_text = tip_r
			sp.get_line_edit().tooltip_text = tip_r
	_update_ord_selected_readout()
	if ord_status_lbl != null:
		ord_status_lbl.text = "Cap: %d/%d · Emp Std:%d EXT:%d STL:%d EW:%d PRB:%d" % [
			ord_tot, m_max, int(emp_msl["standard"]), int(emp_msl["extended"]), int(emp_msl["stealth"]), int(emp_msl["ew"]), int(emp_msl["probe"])]
	if ord_apply_btn != null:
		var sel_chk := 0
		for mt2 in MissileTypesType.ORDER:
			if ord_spins.has(mt2):
				sel_chk += int((ord_spins[mt2] as SpinBox).value)
		ord_apply_btn.disabled = (not at_friendly) or m_max <= 0 or sel_chk > m_max
		ord_apply_btn.tooltip_text = "Load custom missile quantities from your empire's individual stockpiles." if at_friendly else "Orbit a friendly star system to change onboard missile loadout."

	_refresh_lac_roster(ship, flt, prof, emp, at_friendly)

	# Build 353: Quick BuRes Tech Upgrade Refit availability (Shipyard OR Supply Depot)
	var sys: Dictionary = state.systems.get(str(flt["system_id"]), {})
	var at_tech_fac: bool = (str(flt.get("transit_to", "")) == "" and BuShipsType.is_tech_refit_facility(sys, state.player_faction))
	if tech_refit_btn != null:
		var tprev: Dictionary = BuShipsType.tech_refit_preview(state, state.player_faction, ship, sys)
		var show_tref: bool = bool(tprev.get("needs_refit", false)) and not bool(ship.get("refitting", false)) and not bool(ship.get("mothballed", false)) and not bool(ship.get("prize", false))
		tech_refit_btn.visible = show_tref
		if show_tref:
			tech_refit_btn.disabled = (not at_tech_fac) or (not bool(tprev.get("can_refit", false)))
			tech_refit_btn.modulate = Color(0.42, 0.96, 1.0) if at_tech_fac else Color(0.76, 0.82, 0.88)
			if at_tech_fac:
				tech_refit_btn.text = "BuRes Tech Refit (%s · %d Cr, %d Spr, ~%dd)" % [
					str(tprev["summary"]), int(tprev["cost_cr"]), int(tprev["cost_spares"]), roundi(float(tprev["refit_days"]))]
				tech_refit_btn.tooltip_text = "Install newly researched BuRes performance upgrades at this %s." % ("Shipyard" if bool(sys.get("shipyard", false)) else "Supply Depot")
			else:
				tech_refit_btn.text = "BuRes Tech Refit Available (%s) — Dock at Shipyard or Depot" % str(tprev["summary"])
				tech_refit_btn.tooltip_text = "Move this fleet to a friendly Shipyard or Supply Depot to install newly researched BuRes tech upgrades."

	# Drydock refit availability
	refit_opt.clear()
	var at_yard := (str(flt.get("transit_to", "")) == "" and str(sys.get("owner", "")) == state.player_faction and bool(sys.get("shipyard", false)))
	var compat_cnt := 0
	if at_yard and not bool(ship.get("refitting", false)):
		var ref_tgts: Array = BuShipsType.compatible_refit_targets(state, state.player_faction, str(flt["system_id"]), ship)
		for rt_raw in ref_tgts:
			var rt: Dictionary = rt_raw as Dictionary
			var c_tag: String = " [Custom]" if bool(rt.get("is_custom", false)) else " [Class Upgrade]"
			refit_opt.add_item("%s%s — %d Cr, %d Spr, %dd" % [str(rt["label"]), c_tag, int(rt["cost_cr"]), int(rt["cost_spares"]), roundi(float(rt["refit_days"]))])
			refit_opt.set_item_metadata(compat_cnt, str(rt["target_class"]))
			compat_cnt += 1
	refit_row.visible = (compat_cnt > 0)
	if bool(ship.get("refitting", false)):
		refit_note.text = "Currently in drydock refit — fleet cannot depart until refit completes."
	elif not at_yard:
		refit_note.text = "Move this fleet to a friendly Shipyard to refit into a newer custom design of the same hull frame."
	elif compat_cnt == 0:
		refit_note.text = "No compatible custom %s designs saved yet. Open BuShips -> Ship Designer to create a refit variant!" % str(prof["role"])
	else:
		refit_note.text = "Refits preserve this ship's name, veteran crew, and BuPers officers (conventional hulls cannot refit into future pod-layers)."

	# Build 121: Admiralty Hull Disposition Controls (Mothball / Reactivate & Scrap Hull)
	var is_refitting := bool(ship.get("refitting", false))
	var is_mothballed := bool(ship.get("mothballed", false))
	var is_reactivating := bool(ship.get("reactivating", false))
	var can_dispose := at_yard and not is_refitting
	if mothball_btn != null:
		if is_mothballed:
			mothball_btn.text = "Reactivate (15d)"
			mothball_btn.disabled = is_refitting
			mothball_btn.modulate = Color(0.50, 1.0, 0.78)
			mothball_btn.tooltip_text = "Pull %s from reserve mothballs (draws crew from BuPers Crew Pool; 15-day workup before fleet can deploy)." % str(ship["name"])
		elif is_reactivating:
			var r_days := maxi(1, ceili(float(ship.get("reactivate_days", 0.0))))
			mothball_btn.text = "Reactivating (%dd)..." % r_days
			mothball_btn.disabled = true
			mothball_btn.modulate = Color(0.65, 0.88, 1.0)
			mothball_btn.tooltip_text = "%s is undergoing reserve reactivation workup (%d days remaining)." % [str(ship["name"]), r_days]
		else:
			mothball_btn.text = "Mothball (-65% Upkeep)"
			mothball_btn.disabled = not can_dispose
			mothball_btn.modulate = Color(1.0, 0.88, 0.45) if can_dispose else Color(0.75, 0.78, 0.84)
			mothball_btn.tooltip_text = "Place %s in reserve mothballs: cuts annual upkeep by -65%% and returns ship's company to BuPers Crew Pool. Fleet cannot move while mothballed." % str(ship["name"]) if can_dispose else "Station this fleet at a friendly Shipyard (not refitting) to mothball this hull."
	if scrap_btn != null:
		var est := BuShipsType.scrap_estimate(state, state.player_faction, ship)
		var e_cr := int(est["cr"])
		var e_sp := int(est["spares"])
		var e_cw := int(est["crew"])
		var confirming := (_scrap_confirm_uid == ship_uid)
		if confirming and can_dispose:
			scrap_btn.text = "Confirm Scrap? (+%dCr · +%dSpr · +%dCrew)" % [e_cr, e_sp, e_cw]
			scrap_btn.modulate = Color(1.0, 0.34, 0.30)
		else:
			scrap_btn.text = "Scrap Hull (+%dCr / +%dSpr / +%dCrew)" % [e_cr, e_sp, e_cw]
			scrap_btn.modulate = Color(1.0, 0.56, 0.44) if can_dispose else Color(0.75, 0.78, 0.84)
		scrap_btn.disabled = not can_dispose
		scrap_btn.tooltip_text = "Permanently dismantle %s at shipyard for salvage:\n• +%d Cr (40%% hull value × hull integrity)\n• +%d Spares (35%% spares value × hull integrity)\n• +%d Crew ratings returned to BuPers Crew Pool\n• Surviving commissioned officers returned to BuPers Reserve\n• Loaded ship ordnance (%d missiles) recovered to empire stockpiles\nClick twice to confirm." % [
			str(ship["name"]), e_cr, e_sp, e_cw, ord_tot] if can_dispose else "Station this fleet at a friendly Shipyard (not refitting) to scrap this hull for salvage."
	GameSettingsType.apply_scale_to_tree(self)


func _on_apply_ordnance_pressed() -> void:
	if state == null or ship_uid == "":
		return
	var loc := BuPersType.find_ship_by_uid(state, state.player_faction, ship_uid)
	if loc.is_empty():
		return
	var flt: Dictionary = loc["fleet"]
	var desired := {}
	for mt in MissileTypesType.ORDER:
		if ord_spins.has(mt):
			desired[mt] = int((ord_spins[mt] as SpinBox).value)
	var res := BuLogType.load_ship_ordnance(state, state.player_faction, str(flt["id"]), ship_uid, desired)
	refresh()
	_show_feedback(str(res.get("msg", "")), bool(res.get("ok", false)))
	state_changed.emit(str(res.get("msg", "")))


func _refresh_lac_roster(ship: Dictionary, _flt: Dictionary, prof: Dictionary, emp: Dictionary, at_friendly: bool) -> void:
	if lac_panel == null:
		return
	var is_clac := bool(prof.get("clac_carrier", false))
	lac_panel.visible = is_clac
	if not is_clac:
		return
	BuShipsType.ensure_clac_wings(state, ship, state.player_faction)
	var wings: Array = ship.get("lac_wings", [])
	var max_b := int(prof.get("lac_bays_max", 6))
	var lr := int(prof.get("lac_launch_rate", 3))
	lac_hdr_lbl.text = "LAC WING ROSTER (%d / %d bays · Launch %d sqns/cyc)" % [wings.size(), max_b, lr]
	CicWidgetsType.clear_children(lac_list_box)
	if wings.is_empty():
		var empty_l := Label.new()
		empty_l.text = "  No LAC squadrons embarked. Build LACs at a shipyard or embark from Empire Pool."
		empty_l.add_theme_font_size_override("font_size", 11)
		empty_l.add_theme_color_override("font_color", Color(0.68, 0.78, 0.86))
		lac_list_box.add_child(empty_l)
	else:
		for i in range(wings.size()):
			var wd: Dictionary = wings[i]
			var w_cid := str(wd.get("class_id", "basic_lac"))
			var ca := int(wd.get("craft_alive", 6))
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			lac_list_box.add_child(row)
			var wl := Label.new()
			wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			wl.add_theme_font_size_override("font_size", 11)
			wl.text = "Bay %d: %s  (%d/6 craft · %d%% ammo)" % [i + 1, state.class_label_for(w_cid), ca, roundi(float(wd.get("mag_pct", 100.0)))]
			wl.add_theme_color_override("font_color", Color(0.45, 0.96, 0.72) if ca >= 6 else Color(1.0, 0.82, 0.38))
			row.add_child(wl)
			var dis_b := Button.new()
			dis_b.text = "Disembark"
			dis_b.disabled = not at_friendly
			dis_b.tooltip_text = "Transfer squadron to Empire LAC Reserve Pool." if at_friendly else "Orbit a friendly system to disembark LACs."
			var cap_i := i
			dis_b.pressed.connect(func() -> void:
				var res := BuShipsType.disembark_lac_to_pool(state, state.player_faction, ship_uid, cap_i)
				refresh()
				_show_feedback(str(res.get("msg", "")), bool(res.get("ok", false)))
				state_changed.emit(str(res.get("msg", "")))
			)
			row.add_child(dis_b)
	lac_pool_opt.clear()
	var pool: Array = emp.get("lac_pool", [])
	for pi in range(pool.size()):
		var pd: Dictionary = pool[pi]
		var p_cid := str(pd.get("class_id", "basic_lac"))
		lac_pool_opt.add_item("%s (%d/6 craft)" % [state.class_label_for(p_cid), int(pd.get("craft_alive", 6))], pi)
	var can_emb := at_friendly and (not pool.is_empty()) and wings.size() < max_b
	lac_pool_opt.disabled = pool.is_empty()
	lac_embark_btn.disabled = not can_emb
	if pool.is_empty():
		lac_pool_opt.add_item("(Empire LAC Reserve Pool empty)", 0)
		lac_embark_btn.tooltip_text = "No LAC squadrons in Empire Reserve Pool."
	elif wings.size() >= max_b:
		lac_embark_btn.tooltip_text = "All LAC hangar bays are full."
	elif not at_friendly:
		lac_embark_btn.tooltip_text = "Orbit a friendly system to embark LAC squadrons."
	else:
		lac_embark_btn.tooltip_text = "Embark selected LAC squadron into an open carrier bay."


func _on_embark_lac_pressed() -> void:
	if state == null or ship_uid == "" or lac_pool_opt.item_count == 0:
		return
	var res := BuShipsType.embark_lac_from_pool(state, state.player_faction, ship_uid, lac_pool_opt.selected)
	refresh()
	_show_feedback(str(res.get("msg", "")), bool(res.get("ok", false)))
	state_changed.emit(str(res.get("msg", "")))


func _on_tech_refit_pressed() -> void:
	if state == null or ship_uid == "":
		return
	_scrap_confirm_uid = ""
	var loc := BuPersType.find_ship_by_uid(state, state.player_faction, ship_uid)
	if loc.is_empty():
		return
	var flt: Dictionary = loc["fleet"]
	var res := BuShipsType.queue_tech_refit(state, state.player_faction, str(flt["system_id"]), str(flt["id"]), ship_uid)
	refresh()
	_show_feedback(str(res.get("msg", "")), bool(res.get("ok", false)))
	state_changed.emit(str(res.get("msg", "")))


func _on_refit_pressed() -> void:
	if state == null or ship_uid == "" or refit_opt.item_count == 0:
		return
	_scrap_confirm_uid = ""
	var loc := BuPersType.find_ship_by_uid(state, state.player_faction, ship_uid)
	if loc.is_empty():
		return
	var flt: Dictionary = loc["fleet"]
	var tgt_id := str(refit_opt.get_item_metadata(refit_opt.selected))
	var res := BuShipsType.queue_refit(state, state.player_faction, str(flt["system_id"]), str(flt["id"]), ship_uid, tgt_id)
	refresh()
	_show_feedback(str(res.get("msg", "")), bool(res.get("ok", false)))
	state_changed.emit(str(res.get("msg", "")))


func _on_mothball_pressed() -> void:
	if state == null or ship_uid == "":
		return
	_scrap_confirm_uid = ""
	var loc := BuPersType.find_ship_by_uid(state, state.player_faction, ship_uid)
	if loc.is_empty():
		return
	var ship: Dictionary = loc["ship"]
	var res: Dictionary = BuShipsType.reactivate_ship(state, state.player_faction, ship_uid) if bool(ship.get("mothballed", false)) else BuShipsType.mothball_ship(state, state.player_faction, ship_uid)
	refresh()
	_show_feedback(str(res.get("msg", "")), bool(res.get("ok", false)))
	state_changed.emit(str(res.get("msg", "")))


func _on_scrap_pressed() -> void:
	if state == null or ship_uid == "":
		return
	if _scrap_confirm_uid != ship_uid:
		_scrap_confirm_uid = ship_uid
		refresh()
		_show_feedback("Click 'Confirm Scrap?' again to permanently dismantle this hull for salvage.", false)
		return
	_scrap_confirm_uid = ""
	var res := BuShipsType.scrap_ship(state, state.player_faction, ship_uid)
	if bool(res.get("ok", false)):
		state_changed.emit(str(res.get("msg", "")))
		close_modal()
	else:
		refresh()
		_show_feedback(str(res.get("msg", "")), false)


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventKey:
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var kev: InputEventKey = event
		if kev.pressed and not kev.echo and kev.keycode == KEY_ESCAPE:
			close_modal()
		get_viewport().set_input_as_handled()
