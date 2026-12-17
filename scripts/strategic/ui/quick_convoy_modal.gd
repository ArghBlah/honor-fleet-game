# Build 126: In-Situ BuLog Fast Transport Dispatch Modal triggered from the 4X Star Map.
# Lets players launch real LogisticsConvoys directly from a right-click on any star
# or fleet without opening the full-screen BuLog Bureau terminal.
class_name QuickConvoyModal
extends Control

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const LogisticsConvoysType = preload("res://scripts/strategic/logistics_convoys.gd")
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const MilspecPanelType = preload("res://scripts/ui/milspec_panel.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

signal convoy_dispatched(msg: String)
signal closed()

const QUICK_CARGO_ORDER := ["missiles", "spares", "personnel", "mixed"]

var state: StrategicStateType
var target_fleet_id := ""
var target_sys_id := ""
var _origin_ids: Array = []
var _escort_ids: Array = []

var _card: MilspecPanelType
var _hdr_lbl: Label
var _dest_lbl: Label
var origin_opt: OptionButton
var cargo_opt: OptionButton
var escort_opt: OptionButton
var repeat_chk: CheckBox
var info_lbl: Label
var feedback_lbl: Label
var _launch_btn: Button


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_build_ui()
	refresh_cic_theme()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.03, 0.68)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = MilspecPanelType.new(false, true, 18.0, 16.0)
	_card.custom_minimum_size = Vector2(520.0, 0.0)
	center.add_child(_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_card.add_child(vb)

	var hdr_strip := CicWidgetsType.make_header_strip(Color(1.0, 0.84, 0.40), 10.0, 6.0)
	vb.add_child(hdr_strip)
	var hdr := HBoxContainer.new()
	hdr_strip.add_child(hdr)
	_hdr_lbl = Label.new()
	_hdr_lbl.text = "BuLog: FAST TRANSPORT DISPATCH"
	_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hdr_lbl.add_theme_font_size_override("font_size", 15)
	CicThemeType.apply_bold(_hdr_lbl)
	hdr.add_child(_hdr_lbl)
	var x_btn := Button.new()
	x_btn.text = "✕"
	x_btn.pressed.connect(close_modal)
	hdr.add_child(x_btn)

	vb.add_child(HSeparator.new())

	var sub_l := Label.new()
	sub_l.text = "Dispatch military resupply convoys directly over the tactical star map."
	sub_l.add_theme_font_size_override("font_size", 11)
	vb.add_child(sub_l)

	var dl_hdr := Label.new()
	dl_hdr.text = "DESTINATION:"
	dl_hdr.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(dl_hdr)
	vb.add_child(dl_hdr)

	var dest_card := MilspecPanelType.new(true, false, 10.0, 6.0)
	dest_card.bracket_length = 5.0
	vb.add_child(dest_card)
	_dest_lbl = Label.new()
	_dest_lbl.text = "—"
	_dest_lbl.add_theme_font_size_override("font_size", 13)
	CicThemeType.apply_bold(_dest_lbl)
	dest_card.add_child(_dest_lbl)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(grid)

	var o_col := VBoxContainer.new()
	o_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o_col.add_theme_constant_override("separation", 4)
	grid.add_child(o_col)
	var o_lbl := Label.new()
	o_lbl.text = "ORIGIN DEPOT:"
	o_lbl.add_theme_font_size_override("font_size", 11)
	o_col.add_child(o_lbl)
	origin_opt = OptionButton.new()
	origin_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	origin_opt.item_selected.connect(func(_i: int) -> void:
		_refresh_escort_options()
		_refresh_preview()
	)
	o_col.add_child(origin_opt)

	var c_col := VBoxContainer.new()
	c_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_col.add_theme_constant_override("separation", 4)
	grid.add_child(c_col)
	var c_lbl := Label.new()
	c_lbl.text = "CARGO PACKAGE:"
	c_lbl.add_theme_font_size_override("font_size", 11)
	c_col.add_child(c_lbl)
	cargo_opt = OptionButton.new()
	cargo_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for ck in QUICK_CARGO_ORDER:
		var pkg: Dictionary = LogisticsConvoysType.CARGO_PACKAGES[str(ck)]
		cargo_opt.add_item(str(pkg["label"]))
	cargo_opt.item_selected.connect(func(_i: int) -> void: _refresh_preview())
	c_col.add_child(cargo_opt)

	var e_lbl := Label.new()
	e_lbl.text = "ANTI-PIRATE ESCORT (Stationed at Origin):"
	e_lbl.add_theme_font_size_override("font_size", 11)
	vb.add_child(e_lbl)
	escort_opt = OptionButton.new()
	escort_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(escort_opt)

	repeat_chk = CheckBox.new()
	repeat_chk.text = "Auto-repeat supply run upon arrival"
	vb.add_child(repeat_chk)

	info_lbl = Label.new()
	info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_lbl.add_theme_font_size_override("font_size", 11)
	vb.add_child(info_lbl)

	feedback_lbl = Label.new()
	feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_lbl.visible = false
	feedback_lbl.add_theme_font_size_override("font_size", 12)
	vb.add_child(feedback_lbl)

	vb.add_child(HSeparator.new())

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", 10)
	vb.add_child(foot)
	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.custom_minimum_size = Vector2(96.0, 34.0)
	cancel_btn.pressed.connect(close_modal)
	foot.add_child(cancel_btn)

	_launch_btn = Button.new()
	_launch_btn.text = "Launch Convoy →"
	_launch_btn.custom_minimum_size = Vector2(150.0, 34.0)
	_launch_btn.pressed.connect(_on_launch_pressed)
	foot.add_child(_launch_btn)


func open_for_target(st: StrategicStateType, p_fleet_id: String = "", p_sys_id: String = "") -> void:
	state = st
	target_fleet_id = p_fleet_id
	target_sys_id = p_sys_id
	if state == null:
		return
	if feedback_lbl != null:
		feedback_lbl.visible = false
		feedback_lbl.text = ""
	if target_fleet_id != "" and state.fleets.has(target_fleet_id):
		var flt: Dictionary = state.fleets[target_fleet_id]
		var dest_sid := str(flt["transit_to"]) if str(flt.get("transit_to", "")) != "" else str(flt.get("system_id", ""))
		target_sys_id = dest_sid
		var sname := str((state.systems.get(dest_sid, {}) as Dictionary).get("name", dest_sid))
		_dest_lbl.text = "Fleet: %s  (at %s)" % [str(flt["name"]), sname]
	elif target_sys_id != "" and state.systems.has(target_sys_id):
		var sd: Dictionary = state.systems[target_sys_id]
		_dest_lbl.text = "Star System: %s Depot" % str(sd["name"])
	else:
		_dest_lbl.text = "No Valid Target"

	_populate_origins()
	_refresh_escort_options()
	_refresh_preview()
	visible = true
	move_to_front()
	refresh_cic_theme()
	GameSettingsType.apply_scale_to_tree(self)


func close_modal() -> void:
	visible = false
	closed.emit()


func _populate_origins() -> void:
	_origin_ids.clear()
	if origin_opt == null or state == null:
		return
	origin_opt.clear()
	var yards: Array = []
	var others: Array = []
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		if str(s.get("owner", "")) != state.player_faction:
			continue
		if target_fleet_id == "" and str(sid) == target_sys_id:
			continue
		if bool(s.get("shipyard", false)):
			yards.append(str(sid))
		else:
			others.append(str(sid))
	yards.sort()
	others.sort()
	for yid in yards:
		_origin_ids.append(str(yid))
	for oid in others:
		_origin_ids.append(str(oid))
	for sid in _origin_ids:
		var s: Dictionary = state.systems[str(sid)]
		var tag := " [Yard]" if bool(s.get("shipyard", false)) else ""
		origin_opt.add_item("%s%s" % [str(s["name"]), tag])


func _selected_origin_id() -> String:
	if _origin_ids.is_empty() or origin_opt == null:
		return ""
	var idx := clampi(origin_opt.selected, 0, _origin_ids.size() - 1)
	return str(_origin_ids[idx])


func _selected_cargo_kind() -> String:
	if cargo_opt == null:
		return "missiles"
	var idx := clampi(cargo_opt.selected, 0, QUICK_CARGO_ORDER.size() - 1)
	return str(QUICK_CARGO_ORDER[idx])


func _refresh_escort_options() -> void:
	_escort_ids.clear()
	if escort_opt == null or state == null:
		return
	escort_opt.clear()
	_escort_ids.append("")
	escort_opt.add_item("None (Unescorted Freighter)")
	var orig_id := _selected_origin_id()
	if orig_id == "":
		return
	for fid in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid]
		if str(flt.get("faction", "")) != state.player_faction:
			continue
		if str(flt.get("transit_to", "")) != "" or str(flt.get("system_id", "")) != orig_id:
			continue
		var has_refit := false
		for sh in (flt.get("ships", []) as Array):
			if bool((sh as Dictionary).get("refitting", false)):
				has_refit = true
				break
		if has_refit:
			continue
		_escort_ids.append(str(fid))
		escort_opt.add_item("%s (%d ships)" % [str(flt["name"]), (flt["ships"] as Array).size()])


func _refresh_preview() -> void:
	if info_lbl == null or state == null:
		return
	var orig_id := _selected_origin_id()
	var cargo_k := _selected_cargo_kind()
	var pkg: Dictionary = LogisticsConvoysType.CARGO_PACKAGES[cargo_k]
	var emp: Dictionary = state.empires[state.player_faction]
	var bp := BuPersType.ensure_empire_bupers(state, state.player_faction)
	var load_d := LogisticsConvoysType.compute_load_days(cargo_k)
	var eta_txt := "N/A"
	if orig_id != "" and target_sys_id != "":
		var path: Array = [] if orig_id == target_sys_id else state.shortest_path(orig_id, target_sys_id, state.player_faction)
		if orig_id == target_sys_id or not path.is_empty():
			var eta := LogisticsConvoysType.estimate_route_days(state, state.player_faction, orig_id, path, LogisticsConvoysType.CONVOY_SPEED_MULT, false, load_d)
			eta_txt = "%.1f days" % eta
		else:
			eta_txt = "No hyper route"
	info_lbl.text = "%s\nETA: %s (Load %.1fd) · Stock: %d Msl · %d Spr · %d Crew" % [
		str(pkg["desc"]), eta_txt, load_d, int(emp["missiles"]), int(emp["spares"]), int(bp["crew_pool"])]


func _on_launch_pressed() -> void:
	if state == null:
		return
	var orig_id := _selected_origin_id()
	if orig_id == "":
		_show_feedback("No player-controlled origin depot available.", true)
		return
	var cargo_k := _selected_cargo_kind()
	var esc_idx := clampi(escort_opt.selected, 0, maxi(0, _escort_ids.size() - 1))
	var escort_id := str(_escort_ids[esc_idx]) if esc_idx < _escort_ids.size() else ""
	var tfid := target_fleet_id if target_fleet_id != "" else ""
	var tsid := "" if tfid != "" else target_sys_id
	var res := LogisticsConvoysType.dispatch_convoy(state, state.player_faction, orig_id, cargo_k, tfid, tsid, escort_id, repeat_chk.button_pressed)
	var msg := str(res.get("msg", ""))
	if not bool(res.get("ok", false)):
		_show_feedback(msg, true)
		return
	visible = false
	convoy_dispatched.emit(msg)
	closed.emit()


func _show_feedback(msg: String, is_err: bool) -> void:
	if feedback_lbl == null:
		return
	feedback_lbl.text = msg
	feedback_lbl.add_theme_color_override("font_color", CicThemeType.token("alert") if is_err else CicThemeType.token("good"))
	feedback_lbl.visible = (msg != "")


func refresh_cic_theme() -> void:
	if _card != null:
		_card.refresh_cic_theme()
	if _hdr_lbl != null:
		_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
	if _dest_lbl != null:
		_dest_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	if info_lbl != null:
		info_lbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	if _launch_btn != null:
		_launch_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
		_launch_btn.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))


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
