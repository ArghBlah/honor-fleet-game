# Build 122 (Track B): Fleet Reorganization Modal — Split, Merge, Transfer Ships & Rename Fleets.
class_name FleetOrgModal
extends Control

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const FleetOpsType = preload("res://scripts/strategic/fleet_ops.gd")
const BuShipsType = preload("res://scripts/strategic/buships_system.gd")
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const CicPagedListType = preload("res://scripts/ui/cic_paged_list.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const SettingsOverlayType = preload("res://scripts/ui/settings_overlay.gd")
const PauseMenuOverlayType = preload("res://scripts/ui/pause_menu_overlay.gd")

signal changed(msg: String)
signal closed()

var state: StrategicStateType
var fleet_id := ""
var _selected_uids: Dictionary = {}
var _peer_fleet_ids: Array = []

var title_lbl: Label
var subtitle_lbl: Label
var rename_edit: LineEdit
var ship_list_pager: CicPagedListType
var ship_list_box: Container
var split_name_edit: LineEdit
var split_btn: Button
var transfer_opt: OptionButton
var transfer_btn: Button
var merge_opt: OptionButton
var merge_btn: Button
var reinforce_btn: Button
var auto_shakedown_btn: Button
var ordnance_preset_opt: OptionButton
var ordnance_apply_btn: Button
var feedback_lbl: Label


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_build_ui()


func _style_box(bg: Color, border: Color, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	return sb


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.03, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(760.0, 500.0)
	card.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.36, 0.78, 0.98, 0.92), 0.24, 3, 14.0, 12.0))
	center.add_child(card)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 9)
	card.add_child(root)

	# Header
	var hdr_strip := CicWidgetsType.make_header_strip(Color(0.45, 0.88, 1.0), 10.0, 6.0)
	root.add_child(hdr_strip)
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	hdr_strip.add_child(hdr)
	var hdr_v := VBoxContainer.new()
	hdr_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_v.add_theme_constant_override("separation", 2)
	hdr.add_child(hdr_v)
	title_lbl = Label.new()
	title_lbl.text = "FLEET REORGANIZATION"
	title_lbl.add_theme_font_size_override("font_size", 17)
	title_lbl.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
	CicThemeType.apply_bold(title_lbl)
	hdr_v.add_child(title_lbl)
	subtitle_lbl = Label.new()
	subtitle_lbl.text = ""
	subtitle_lbl.add_theme_font_size_override("font_size", 11)
	subtitle_lbl.add_theme_color_override("font_color", Color(0.70, 0.82, 0.92))
	hdr_v.add_child(subtitle_lbl)
	var close_btn := Button.new()
	close_btn.text = "Close (Esc)"
	close_btn.pressed.connect(close_modal)
	hdr.add_child(close_btn)

	root.add_child(HSeparator.new())

	# Rename Row
	var ren_row := HBoxContainer.new()
	ren_row.add_theme_constant_override("separation", 8)
	root.add_child(ren_row)
	var ren_lbl := Label.new()
	ren_lbl.text = "Fleet Name:"
	ren_lbl.add_theme_color_override("font_color", Color(0.76, 0.88, 0.96))
	CicThemeType.apply_bold(ren_lbl)
	ren_row.add_child(ren_lbl)
	rename_edit = LineEdit.new()
	rename_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rename_edit.max_length = 30
	rename_edit.placeholder_text = "Enter fleet designation (1-30 chars)"
	rename_edit.text_submitted.connect(func(_t: String) -> void: _on_rename_pressed())
	ren_row.add_child(rename_edit)
	var ren_btn := Button.new()
	ren_btn.text = "Rename"
	ren_btn.modulate = Color(0.60, 0.94, 1.0)
	ren_btn.pressed.connect(_on_rename_pressed)
	ren_row.add_child(ren_btn)

	# Ship Selection Header + Scrollable List
	var sh_hdr_row := HBoxContainer.new()
	sh_hdr_row.add_theme_constant_override("separation", 8)
	root.add_child(sh_hdr_row)
	var sh_lbl := Label.new()
	sh_lbl.text = "SELECT WARSHIPS TO SPLIT OR TRANSFER"
	sh_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh_lbl.add_theme_font_size_override("font_size", 12)
	sh_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	sh_hdr_row.add_child(sh_lbl)
	var sel_all_btn := Button.new()
	sel_all_btn.text = "Select All"
	sel_all_btn.pressed.connect(func() -> void: _set_all_ships_checked(true))
	sh_hdr_row.add_child(sel_all_btn)
	var sel_clr_btn := Button.new()
	sel_clr_btn.text = "Clear"
	sel_clr_btn.pressed.connect(func() -> void: _set_all_ships_checked(false))
	sh_hdr_row.add_child(sel_clr_btn)

	var list_panel := PanelContainer.new()
	list_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_panel.add_theme_stylebox_override("panel", _style_box(Color(0.02, 0.035, 0.065, 0.94), Color(0.22, 0.44, 0.64, 0.75), 1))
	root.add_child(list_panel)
	ship_list_pager = CicPagedListType.new(12, 2, 6)
	list_panel.add_child(ship_list_pager)
	ship_list_pager.attach_pager_to(sh_hdr_row)
	ship_list_box = ship_list_pager.content_box

	# Split Row
	var split_row := HBoxContainer.new()
	split_row.add_theme_constant_override("separation", 8)
	root.add_child(split_row)
	split_name_edit = LineEdit.new()
	split_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split_name_edit.max_length = 30
	split_name_edit.placeholder_text = "New Task Force Name (optional)"
	split_row.add_child(split_name_edit)
	split_btn = Button.new()
	split_btn.text = "Split Selected into New Fleet"
	split_btn.modulate = Color(0.45, 1.0, 0.72)
	split_btn.pressed.connect(_on_split_pressed)
	split_row.add_child(split_btn)

	# Transfer Row
	var tr_row := HBoxContainer.new()
	tr_row.add_theme_constant_override("separation", 8)
	root.add_child(tr_row)
	var tr_lbl := Label.new()
	tr_lbl.text = "Transfer To:"
	tr_lbl.add_theme_color_override("font_color", Color(0.76, 0.88, 0.96))
	tr_row.add_child(tr_lbl)
	transfer_opt = OptionButton.new()
	transfer_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr_row.add_child(transfer_opt)
	transfer_btn = Button.new()
	transfer_btn.text = "Transfer Selected"
	transfer_btn.modulate = Color(0.62, 0.88, 1.0)
	transfer_btn.pressed.connect(_on_transfer_pressed)
	tr_row.add_child(transfer_btn)

	# Merge Row
	var mg_row := HBoxContainer.new()
	mg_row.add_theme_constant_override("separation", 8)
	root.add_child(mg_row)
	var mg_lbl := Label.new()
	mg_lbl.text = "Absorb Fleet:"
	mg_lbl.add_theme_color_override("font_color", Color(0.76, 0.88, 0.96))
	mg_row.add_child(mg_lbl)
	merge_opt = OptionButton.new()
	merge_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	merge_opt.item_selected.connect(func(_idx: int) -> void: _update_action_buttons())
	mg_row.add_child(merge_opt)
	merge_btn = Button.new()
	merge_btn.text = "Merge Into This Fleet (0/48)"
	merge_btn.modulate = Color(1.0, 0.86, 0.42)
	merge_btn.pressed.connect(_on_merge_pressed)
	mg_row.add_child(merge_btn)

	# Packet 16 (Build 415): Late-Game QOL Row — Reinforce Lost Hulls, Auto-Shakedown & Fleet Ordnance Preset
	var qol_row := HBoxContainer.new()
	qol_row.add_theme_constant_override("separation", 8)
	root.add_child(qol_row)
	reinforce_btn = Button.new()
	reinforce_btn.text = "Reinforce Lost Hulls (0)"
	reinforce_btn.modulate = Color(0.55, 1.0, 0.72)
	reinforce_btn.tooltip_text = "Queue replacement hulls for this fleet's combat losses across owned shipyards."
	reinforce_btn.pressed.connect(_on_reinforce_pressed)
	qol_row.add_child(reinforce_btn)
	auto_shakedown_btn = Button.new()
	auto_shakedown_btn.text = "Auto-Shakedown: OFF"
	auto_shakedown_btn.modulate = Color(0.76, 0.88, 1.0)
	auto_shakedown_btn.tooltip_text = "Automatically begin 90d shakedown cruises when new hulls launch or arrive at friendly ports."
	auto_shakedown_btn.pressed.connect(_on_toggle_auto_shakedown)
	qol_row.add_child(auto_shakedown_btn)
	ordnance_preset_opt = OptionButton.new()
	ordnance_preset_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ordnance_preset_opt.add_item("Standard Mix", 0)
	ordnance_preset_opt.add_item("Screen / EW", 1)
	ordnance_preset_opt.add_item("Heavy Strike", 2)
	qol_row.add_child(ordnance_preset_opt)
	ordnance_apply_btn = Button.new()
	ordnance_apply_btn.text = "Apply Loadout"
	ordnance_apply_btn.modulate = Color(1.0, 0.86, 0.45)
	ordnance_apply_btn.tooltip_text = "Reload every warship in this stationary fleet to the selected missile mix."
	ordnance_apply_btn.pressed.connect(_on_apply_ordnance_preset)
	qol_row.add_child(ordnance_apply_btn)

	# Feedback Label
	feedback_lbl = Label.new()
	feedback_lbl.text = ""
	feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_lbl.add_theme_font_size_override("font_size", 12)
	root.add_child(feedback_lbl)


func open_for_fleet(st: StrategicStateType, fid: String) -> void:
	state = st
	fleet_id = fid
	_selected_uids.clear()
	if ship_list_pager != null:
		ship_list_pager.page_idx = 0
	if feedback_lbl != null:
		feedback_lbl.text = ""
	if split_name_edit != null:
		split_name_edit.text = ""
	refresh()
	visible = true
	move_to_front()
	GameSettingsType.apply_scale_to_tree(self)


func close_modal() -> void:
	visible = false
	closed.emit()


func _show_feedback(msg: String, ok: bool) -> void:
	if feedback_lbl == null:
		return
	feedback_lbl.text = msg
	feedback_lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.68) if ok else Color(1.0, 0.48, 0.44))


func _set_all_ships_checked(val: bool) -> void:
	if state == null or not state.fleets.has(fleet_id):
		return
	_selected_uids.clear()
	if val:
		var flt: Dictionary = state.fleets[fleet_id]
		for sh_item in (flt.get("ships", []) as Array):
			var uid := str((sh_item as Dictionary).get("uid", ""))
			if uid != "":
				_selected_uids[uid] = true
	refresh()


func refresh() -> void:
	if state == null or title_lbl == null:
		return
	if fleet_id == "" or not state.fleets.has(fleet_id):
		close_modal()
		return
	var flt: Dictionary = state.fleets[fleet_id]
	var pf := str(state.player_faction)
	var sys_id := str(flt.get("system_id", ""))
	var sys_name := str((state.systems.get(sys_id, {}) as Dictionary).get("name", sys_id))
	var ships: Array = flt.get("ships", [])
	title_lbl.text = "FLEET REORGANIZATION — %s (%d/%d)" % [str(flt["name"]).to_upper(), ships.size(), FleetOpsType.MAX_FLEET_SHIPS]
	var adm: Dictionary = flt.get("admiral", {})
	var adm_txt := " · Flag: RADM %s (%s)" % [str(adm.get("name", "")), str(adm.get("doctrine_label", ""))] if not adm.is_empty() else ""
	subtitle_lbl.text = "Stationed at %s%s" % [sys_name, adm_txt]
	rename_edit.text = str(flt["name"])

	# Prune stale UIDs from selection map
	var valid_uids: Dictionary = {}
	for sh_item in ships:
		var u_s := str((sh_item as Dictionary).get("uid", ""))
		if _selected_uids.has(u_s):
			valid_uids[u_s] = true
	_selected_uids = valid_uids

	# Rebuild ship checkbox list
	CicWidgetsType.clear_children(ship_list_box)
	for sh_item in ships:
		var sd: Dictionary = sh_item
		var uid := str(sd.get("uid", ""))
		var tags := ""
		if bool(sd.get("mothballed", false)):
			tags += " [MOTH]"
		elif bool(sd.get("reactivating", false)):
			tags += " [REACT %dd]" % maxi(1, ceili(float(sd.get("reactivate_days", 0.0))))
		if bool(sd.get("refitting", false)):
			tags += " [REFIT]"
		var cb := CheckBox.new()
		cb.button_pressed = _selected_uids.has(uid)
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.clip_text = true
		var cb_lbl := "%s  (%s)  —  %d%% Hull · %d%% Ammo%s" % [
			str(sd.get("name", uid)), state.class_label_for(str(sd.get("class_id", ""))),
			roundi(float(sd.get("hull_pct", 100.0))), roundi(float(sd.get("mag_pct", 100.0))), tags]
		cb.text = cb_lbl
		cb.tooltip_text = cb_lbl
		var cap_uid := uid
		cb.toggled.connect(func(on: bool) -> void:
			if on:
				_selected_uids[cap_uid] = true
			else:
				_selected_uids.erase(cap_uid)
			_update_action_buttons()
		)
		ship_list_box.add_child(cb)
	if ship_list_pager != null:
		ship_list_pager.sync_pages()

	# Populate same-system stationary peer friendly fleets
	var prev_tr_id := _selected_peer_id(transfer_opt)
	var prev_mg_id := _selected_peer_id(merge_opt)
	_peer_fleet_ids.clear()
	transfer_opt.clear()
	merge_opt.clear()
	for other_fid_raw in state.fleets.keys():
		var other_fid := str(other_fid_raw)
		if other_fid == fleet_id:
			continue
		var oflt: Dictionary = state.fleets[other_fid]
		if str(oflt.get("faction", "")) != pf:
			continue
		if str(oflt.get("transit_to", "")) != "" or str(oflt.get("system_id", "")) != sys_id:
			continue
		var ocnt := (oflt.get("ships", []) as Array).size()
		_peer_fleet_ids.append(other_fid)
		var label := "%s (%d/%d ships)" % [str(oflt["name"]), ocnt, FleetOpsType.MAX_FLEET_SHIPS]
		transfer_opt.add_item(label)
		merge_opt.add_item(label)
	if _peer_fleet_ids.is_empty():
		transfer_opt.add_item("(No other stationary friendly fleet in %s)" % sys_name)
		merge_opt.add_item("(No other stationary friendly fleet in %s)" % sys_name)
	else:
		var tr_idx := _peer_fleet_ids.find(prev_tr_id)
		transfer_opt.select(tr_idx if tr_idx >= 0 else 0)
		var mg_idx := _peer_fleet_ids.find(prev_mg_id)
		merge_opt.select(mg_idx if mg_idx >= 0 else 0)

	_update_action_buttons()
	GameSettingsType.apply_scale_to_tree(self)


func _selected_peer_id(opt: OptionButton) -> String:
	if opt == null or _peer_fleet_ids.is_empty():
		return ""
	var idx := opt.selected
	if idx < 0 or idx >= _peer_fleet_ids.size():
		return ""
	return str(_peer_fleet_ids[idx])


func _update_action_buttons() -> void:
	if state == null or not state.fleets.has(fleet_id):
		return
	var flt: Dictionary = state.fleets[fleet_id]
	var ships_cnt := (flt.get("ships", []) as Array).size()
	var sel_cnt := _selected_uids.size()
	var in_transit := str(flt.get("transit_to", "")) != ""
	split_btn.disabled = in_transit or sel_cnt < 1 or sel_cnt >= ships_cnt
	var has_peers := not _peer_fleet_ids.is_empty()
	transfer_opt.disabled = not has_peers
	var tr_over := false
	var tr_tip := "Transfer selected ships to another friendly fleet in this system."
	if has_peers:
		var tr_fid := _selected_peer_id(transfer_opt)
		if tr_fid != "" and state.fleets.has(tr_fid):
			var tr_flt: Dictionary = state.fleets[tr_fid]
			var tr_cnt := (tr_flt.get("ships", []) as Array).size()
			if tr_cnt + sel_cnt > FleetOpsType.MAX_FLEET_SHIPS:
				tr_over = true
				tr_tip = "Destination fleet cannot exceed %d ships (%d + %d = %d)." % [FleetOpsType.MAX_FLEET_SHIPS, tr_cnt, sel_cnt, tr_cnt + sel_cnt]
	transfer_btn.disabled = in_transit or not has_peers or sel_cnt < 1 or tr_over
	transfer_btn.tooltip_text = tr_tip
	merge_opt.disabled = not has_peers
	if has_peers:
		var mg_fid := _selected_peer_id(merge_opt)
		var mg_cnt := 0
		if mg_fid != "" and state.fleets.has(mg_fid):
			var mg_flt: Dictionary = state.fleets[mg_fid]
			mg_cnt = (mg_flt.get("ships", []) as Array).size()
		var combined := ships_cnt + mg_cnt
		merge_btn.text = "Merge Into This Fleet (%d/%d)" % [combined, FleetOpsType.MAX_FLEET_SHIPS]
		merge_btn.disabled = in_transit or combined > FleetOpsType.MAX_FLEET_SHIPS
	else:
		merge_btn.text = "Merge Into This Fleet (%d/%d)" % [ships_cnt, FleetOpsType.MAX_FLEET_SHIPS]
		merge_btn.disabled = true
	if reinforce_btn != null:
		var lost_cnt: int = (flt.get("lost_hulls", []) as Array).size()
		reinforce_btn.text = "Reinforce Lost Hulls (%d)" % lost_cnt
		reinforce_btn.disabled = lost_cnt <= 0
	if auto_shakedown_btn != null:
		var as_on: bool = BuShipsType.is_auto_shakedown_enabled(state, state.player_faction)
		auto_shakedown_btn.text = "Auto-Shakedown: ON" if as_on else "Auto-Shakedown: OFF"
		auto_shakedown_btn.modulate = Color(0.55, 1.0, 0.72) if as_on else Color(0.76, 0.88, 1.0)
	if ordnance_apply_btn != null:
		var at_port: bool = (not in_transit) and state.is_system_friendly_port(state.player_faction, str(flt.get("system_id", "")))
		ordnance_apply_btn.disabled = not at_port


func _on_rename_pressed() -> void:
	if state == null or fleet_id == "":
		return
	var res := FleetOpsType.rename_fleet(state, state.player_faction, fleet_id, rename_edit.text)
	_show_feedback(str(res.get("msg", "")), bool(res.get("ok", false)))
	if bool(res.get("ok", false)):
		refresh()
		changed.emit(str(res.get("msg", "")))


func _on_split_pressed() -> void:
	if state == null or fleet_id == "":
		return
	var uids: Array = _selected_uids.keys()
	var res := FleetOpsType.split_fleet(state, state.player_faction, fleet_id, uids, split_name_edit.text)
	_show_feedback(str(res.get("msg", "")), bool(res.get("ok", false)))
	if bool(res.get("ok", false)):
		_selected_uids.clear()
		split_name_edit.text = ""
		refresh()
		changed.emit(str(res.get("msg", "")))


func _on_transfer_pressed() -> void:
	if state == null or fleet_id == "":
		return
	var target_fid := _selected_peer_id(transfer_opt)
	if target_fid == "":
		_show_feedback("No destination fleet available in this star system.", false)
		return
	var uids: Array = _selected_uids.keys()
	if uids.is_empty():
		_show_feedback("Select at least 1 warship to transfer.", false)
		return
	var moved_cnt := 0
	var last_msg := ""
	var disbanded := false
	for u_item in uids:
		var res := FleetOpsType.transfer_ship(state, state.player_faction, fleet_id, target_fid, str(u_item))
		last_msg = str(res.get("msg", ""))
		if bool(res.get("ok", false)):
			moved_cnt += 1
			if bool(res.get("disbanded_source", false)):
				disbanded = true
				break
		else:
			break
	_selected_uids.clear()
	if moved_cnt > 0:
		var summary := last_msg if moved_cnt == 1 else "Transferred %d warships to %s.%s" % [
			moved_cnt, str((state.fleets.get(target_fid, {}) as Dictionary).get("name", target_fid)),
			" (Empty source fleet disbanded.)" if disbanded else ""]
		changed.emit(summary)
		if disbanded or not state.fleets.has(fleet_id):
			fleet_id = target_fid
			if state.fleets.has(fleet_id):
				refresh()
				_show_feedback(summary, true)
			else:
				close_modal()
		else:
			refresh()
			_show_feedback(summary, true)
	else:
		_show_feedback(last_msg, false)


func _on_merge_pressed() -> void:
	if state == null or fleet_id == "":
		return
	var absorb_fid := _selected_peer_id(merge_opt)
	if absorb_fid == "":
		_show_feedback("No stationary friendly fleet available to merge.", false)
		return
	var res := FleetOpsType.merge_fleets(state, state.player_faction, fleet_id, absorb_fid)
	_show_feedback(str(res.get("msg", "")), bool(res.get("ok", false)))
	if bool(res.get("ok", false)):
		_selected_uids.clear()
		refresh()
		changed.emit(str(res.get("msg", "")))


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventKey:
		accept_event()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if SettingsOverlayType.is_open() or PauseMenuOverlayType.is_open():
		return
	if event is InputEventKey:
		var kev: InputEventKey = event
		if kev.pressed and not kev.echo and kev.keycode == KEY_ESCAPE:
			close_modal()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()


func _on_reinforce_pressed() -> void:
	if state == null or fleet_id == "":
		return
	var res := BuShipsType.reinforce_fleet_lost_hulls(state, state.player_faction, fleet_id)
	_show_feedback(str(res.get("msg", "")), bool(res.get("ok", false)))
	refresh()
	if bool(res.get("ok", false)):
		changed.emit(str(res.get("msg", "")))


func _on_toggle_auto_shakedown() -> void:
	if state == null:
		return
	var res := BuShipsType.toggle_auto_shakedown(state, state.player_faction)
	_show_feedback(str(res.get("msg", "")), bool(res.get("ok", false)))
	_update_action_buttons()
	if bool(res.get("ok", false)):
		changed.emit(str(res.get("msg", "")))


func _on_apply_ordnance_preset() -> void:
	if state == null or fleet_id == "" or ordnance_preset_opt == null:
		return
	var keys := ["standard", "anti_missile", "heavy_strike"]
	var pid: String = keys[clampi(ordnance_preset_opt.selected, 0, keys.size() - 1)]
	var res := BuLogType.apply_fleet_ordnance_preset(state, state.player_faction, fleet_id, pid)
	_show_feedback(str(res.get("msg", "")), bool(res.get("ok", false)))
	refresh()
	if bool(res.get("ok", false)):
		changed.emit(str(res.get("msg", "")))
