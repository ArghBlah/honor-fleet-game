# Build 101: Full Visual In-Map Scenario Editor for Honor Fleet.
# Features: right-click object context menus, customizable circular/elliptical terrain up to 250 hx,
# Select/Move/Resize handles, Undo (Cmd+Z/Ctrl+Z), Middle/Space-drag pan, Measurement Rings,
# Timed Reinforcements, Fleets & Per-Ship Overrides popup, Delete Custom Scenarios, and Quick-Test.
extends RefCounted

const ScenarioDataType = preload("res://scripts/scenarios/scenario_data.gd")
const OfficerTraitsType = preload("res://scripts/combat/officer_traits.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")

const TOOLS := [
	["select", "Select / Move / Resize (drag object or handle)"],
	["f_zone", "Draw Friendly Zone (drag rect)"],
	["h_zone", "Draw Hostile Zone (drag rect)"],
	["reinf_zone", "Place Reinforcement Zone (click)"],
	["asteroid", "Draw Asteroid Belt (click or drag size)"],
	["nebula", "Draw Gas Nebula (click or drag size)"],
	["station", "Place Neutral Station (click)"],
	["jump_point", "Place Jump Point (click)"],
	["minefield", "Place Minefield (click)"],
	["trader", "Draw Trader Route (click pts, right-click finish)"],
	["crippled", "Place Crippled Ship (click)"],
	["delete", "Delete Nearest Item (click)"],
]

const UNDO_MAX := 30
const HANDLE_PX := 9.0

# Context menu IDs
const CTX_RENAME := 1
const CTX_DUPLICATE := 2
const CTX_DELETE := 3
const CTX_FLIP_SIDE := 10
const CTX_SHAPE_TOGGLE := 20
const CTX_ROT_M30 := 21
const CTX_ROT_P30 := 22
const CTX_ROT_P45 := 23
const CTX_DENS_LIGHT := 30
const CTX_DENS_STD := 31
const CTX_DENS_DENSE := 32
const CTX_SIZE_40 := 40
const CTX_SIZE_80 := 41
const CTX_SIZE_140 := 42
const CTX_SIZE_220 := 43
const CTX_FACE_AUTO := 50
const CTX_FACE_E := 51
const CTX_FACE_W := 52
const CTX_FACE_N := 53
const CTX_FACE_S := 54
const CTX_MINE_PODS_3 := 60
const CTX_MINE_PODS_6 := 61
const CTX_MINE_PODS_12 := 62
const CTX_MINE_KNOWN := 63
const CTX_ROLE_CYCLE := 70
const CTX_TRUTH_RAND := 71
const CTX_TRUTH_SMUG := 72
const CTX_TRUTH_PIR := 73
const CTX_TRUTH_INNO := 74
const CTX_SPD_SLOW := 75
const CTX_SPD_MED := 76
const CTX_SPD_FAST := 77
const CTX_REINF_T3 := 80
const CTX_REINF_T4 := 81
const CTX_REINF_T6 := 82
const CTX_REINF_CONTACT := 83
const CTX_REINF_VIP := 84
const CTX_CREW_60 := 86
const CTX_CREW_120 := 87
const CTX_CREW_240 := 88
const CTX_SET_PRIM_TGT := 90
const CTX_ADD_OPT_TGT := 91

var g: Control
var draft: Dictionary = {}
var undo_stack: Array = []
var test_return_draft: Dictionary = {}

var panel: PanelContainer
var name_edit: LineEdit
var desc_edit: LineEdit
var tool_option: OptionButton
var radius_spin: SpinBox
var item_name_edit: LineEdit
var density_option: OptionButton
var shape_option: OptionButton
var mine_side_option: OptionButton
var trader_role_option: OptionButton
var trader_truth_option: OptionButton
var reinf_side_option: OptionButton
var reinf_trig_option: OptionButton
var hidden_check: CheckBox
var stakes_option: OptionButton
var measure_check: CheckBox
var status_lbl: Label
var finish_route_btn: Button
var load_option: OptionButton
var del_scen_btn: Button
var undo_btn: Button

var ctx_menu: PopupMenu
var ctx_hit: Dictionary = {}
var rename_popup: PopupPanel
var rename_edit: LineEdit
var obj_popup: PopupPanel
var prim_kind_opt: OptionButton
var prim_target_opt: OptionButton
var prim_turns_spin: SpinBox
var prim_cmdr_opt: OptionButton
var opt_list_box: VBoxContainer
var add_opt_kind: OptionButton
var add_opt_target: OptionButton
var add_opt_req: SpinBox
var fleets_popup: PopupPanel

var selected_ref: Dictionary = {}   # {"arr": String, "idx": int, "wp_idx": int}
var drag_mode := ""                 # "" | "draw_zone" | "draw_terrain" | "move" | "resize" | "pan"
var drag_start_w := Vector2.ZERO
var drag_end_w := Vector2.ZERO
var drag_last_w := Vector2.ZERO
var pan_last_s := Vector2.ZERO
var route_points: Array = []
var id_seq := 1


func _init(host: Control) -> void:
	g = host


func open(seed_scenario: Dictionary = {}) -> void:
	if seed_scenario.is_empty():
		draft = ScenarioDataType.blank_scenario("Custom Scenario %d" % randi_range(1, 99))
	else:
		draft = seed_scenario.duplicate(true)
	_ensure_draft_keys()
	undo_stack = []
	selected_ref = {}
	route_points = []
	drag_mode = ""
	if panel == null:
		_build_panel()
	if ctx_menu == null:
		ctx_menu = PopupMenu.new()
		ctx_menu.id_pressed.connect(_on_ctx_item_selected)
		g.add_child(ctx_menu)
	_sync_panel_from_draft()
	_refresh_load_dropdown()
	g.state = "edit_scenario"
	g.cam_follow = false
	_frame_draft_camera()
	if g.place_panel != null:
		g.place_panel.visible = false
	if g.deploy_popup != null:
		g.deploy_popup.hide()
	panel.visible = true
	g._log("[color=#80f0ff]Scenario Editor open: Left-click/drag to edit, Right-click any object for options, Middle-drag or Space+drag to pan, Cmd/Ctrl+Z to Undo.[/color]")
	g.queue_redraw()


func return_from_test() -> void:
	var restore := test_return_draft.duplicate(true) if not test_return_draft.is_empty() else draft.duplicate(true)
	open(restore)


func close() -> void:
	if panel != null:
		panel.visible = false
	if obj_popup != null:
		obj_popup.hide()
	if fleets_popup != null:
		fleets_popup.hide()
	if rename_popup != null:
		rename_popup.hide()
	if ctx_menu != null:
		ctx_menu.hide()
	route_points = []
	drag_mode = ""
	selected_ref = {}
	g.state = "plan"
	g._update_status()
	g.queue_redraw()


func _frame_draft_camera() -> void:
	var pts: Array[Vector2] = []
	for z in draft.get("zones", []):
		var zr := ScenarioDataType.zone_rect(z)
		pts.append(zr.position)
		pts.append(zr.end)
	for t_item in draft.get("terrain", []):
		var pd: Dictionary = t_item.get("pos", {})
		pts.append(Vector2(float(pd.get("x", 0.0)), float(pd.get("y", 0.0))))
	if pts.is_empty():
		g.cam_pos = Vector2(60.0, 0.0)
		g.zoom = 0.45
		return
	var b := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		b = b.expand(p)
	g.cam_pos = b.get_center()
	g.zoom = 0.45


func _ensure_draft_keys() -> void:
	for k in ["zones", "terrain", "traders", "crippled_ships", "reinforcements", "optional_objectives", "friendly_fleet", "hostile_fleet"]:
		if not draft.has(k):
			draft[k] = []
	if not draft.has("ship_overrides"):
		draft["ship_overrides"] = {"friendly": [], "hostile": []}


func _push_undo() -> void:
	undo_stack.append(draft.duplicate(true))
	if undo_stack.size() > UNDO_MAX:
		undo_stack.remove_at(0)
	if undo_btn != null:
		undo_btn.disabled = undo_stack.is_empty()


func undo() -> void:
	if undo_stack.is_empty():
		return
	draft = (undo_stack.pop_back() as Dictionary)
	_ensure_draft_keys()
	selected_ref = {}
	_sync_panel_from_draft()
	if undo_btn != null:
		undo_btn.disabled = undo_stack.is_empty()
	g.queue_redraw()


func _current_tool() -> String:
	if tool_option == null:
		return "select"
	return str(TOOLS[clampi(tool_option.selected, 0, TOOLS.size() - 1)][0])


# ---------- Editor Control Panel ----------

func _build_panel() -> void:
	panel = PanelContainer.new()
	panel.position = Vector2(12, 48)
	panel.custom_minimum_size = Vector2(375, 0)
	var style: StyleBoxFlat = CicThemeType.make_panel_style(false, true, 10.0, 10.0)
	style.bg_color = Color(style.bg_color.r, style.bg_color.g, style.bg_color.b, 0.90)
	style.border_width_top = 2
	panel.add_theme_stylebox_override("panel", style)
	var ed_theme := Theme.new()
	CicThemeType.apply_cic_theme_styles(ed_theme)
	panel.theme = ed_theme

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var top_bar := HBoxContainer.new()
	var hdr := Label.new()
	hdr.text = "SCENARIO EDITOR"
	hdr.add_theme_font_size_override("font_size", 15)
	hdr.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	CicThemeType.apply_bold(hdr)
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(hdr)
	undo_btn = Button.new()
	undo_btn.text = "Undo"
	undo_btn.tooltip_text = "Undo last change (Cmd+Z / Ctrl+Z)"
	undo_btn.disabled = true
	undo_btn.pressed.connect(undo)
	top_bar.add_child(undo_btn)
	vbox.add_child(top_bar)

	var load_row := HBoxContainer.new()
	load_row.add_theme_constant_override("separation", 5)
	load_option = OptionButton.new()
	load_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	load_option.fit_to_longest_item = false
	load_option.clip_text = true
	load_option.item_selected.connect(func(_i: int) -> void: _update_delete_scen_btn())
	load_row.add_child(load_option)
	var load_btn := Button.new()
	load_btn.text = "Load"
	load_btn.pressed.connect(_on_load_selected)
	load_row.add_child(load_btn)
	del_scen_btn = Button.new()
	del_scen_btn.text = "Del"
	del_scen_btn.tooltip_text = "Delete the selected custom scenario from disk."
	del_scen_btn.add_theme_color_override("font_color", Color(1.0, 0.5, 0.45))
	del_scen_btn.pressed.connect(_on_delete_selected_scenario)
	load_row.add_child(del_scen_btn)
	var new_btn := Button.new()
	new_btn.text = "New"
	new_btn.pressed.connect(func() -> void:
		_push_undo()
		draft = ScenarioDataType.blank_scenario("Custom Scenario %d" % randi_range(1, 99))
		route_points = []
		selected_ref = {}
		_sync_panel_from_draft()
		g.queue_redraw()
	)
	load_row.add_child(new_btn)
	vbox.add_child(load_row)

	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Scenario name..."
	name_edit.text_changed.connect(func(t: String) -> void:
		draft["name"] = t
		draft["id"] = ScenarioDataType.slugify(t)
	)
	vbox.add_child(name_edit)

	desc_edit = LineEdit.new()
	desc_edit.placeholder_text = "Briefing description..."
	desc_edit.text_changed.connect(func(t: String) -> void: draft["description"] = t)
	vbox.add_child(desc_edit)

	tool_option = OptionButton.new()
	for entry in TOOLS:
		tool_option.add_item(str(entry[1]))
	tool_option.item_selected.connect(func(_i: int) -> void:
		route_points = []
		_update_tool_controls()
		g.queue_redraw()
	)
	vbox.add_child(tool_option)

	var param_row := HBoxContainer.new()
	param_row.add_theme_constant_override("separation", 6)
	item_name_edit = LineEdit.new()
	item_name_edit.placeholder_text = "New item / zone name"
	item_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	param_row.add_child(item_name_edit)
	radius_spin = SpinBox.new()
	radius_spin.min_value = ScenarioDataType.TERRAIN_MIN_RADIUS
	radius_spin.max_value = ScenarioDataType.TERRAIN_MAX_RADIUS
	radius_spin.step = 4.0
	radius_spin.value = 32.0
	radius_spin.suffix = " hx"
	param_row.add_child(radius_spin)
	vbox.add_child(param_row)

	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 6)
	shape_option = OptionButton.new()
	shape_option.add_item("Shape: Circle")
	shape_option.add_item("Shape: Belt (Ellipse)")
	sub_row.add_child(shape_option)
	density_option = OptionButton.new()
	density_option.add_item("Density: Light")
	density_option.add_item("Density: Standard")
	density_option.add_item("Density: Dense")
	density_option.select(1)
	sub_row.add_child(density_option)
	mine_side_option = OptionButton.new()
	mine_side_option.add_item("Mine: Friendly")
	mine_side_option.add_item("Mine: Hostile")
	mine_side_option.select(1)
	sub_row.add_child(mine_side_option)
	trader_role_option = OptionButton.new()
	trader_role_option.add_item("Neutral")
	trader_role_option.add_item("VIP Escort")
	trader_role_option.add_item("Suspicious")
	sub_row.add_child(trader_role_option)
	trader_truth_option = OptionButton.new()
	trader_truth_option.add_item("Random")
	trader_truth_option.add_item("Smuggler")
	trader_truth_option.add_item("Pirate Q-Ship")
	trader_truth_option.add_item("Innocent")
	sub_row.add_child(trader_truth_option)
	reinf_side_option = OptionButton.new()
	reinf_side_option.add_item("Side: Hostile")
	reinf_side_option.add_item("Side: Friendly")
	sub_row.add_child(reinf_side_option)
	reinf_trig_option = OptionButton.new()
	reinf_trig_option.add_item("Trigger: Turn 4")
	reinf_trig_option.add_item("Trigger: First Contact")
	reinf_trig_option.add_item("Trigger: VIP Halfway")
	sub_row.add_child(reinf_trig_option)
	vbox.add_child(sub_row)

	finish_route_btn = Button.new()
	finish_route_btn.text = "Finish Trader Route (0 pts)"
	finish_route_btn.pressed.connect(_finish_trader_route)
	vbox.add_child(finish_route_btn)

	var flags_row := HBoxContainer.new()
	flags_row.add_theme_constant_override("separation", 6)
	hidden_check = CheckBox.new()
	hidden_check.text = "Hidden AI"
	hidden_check.toggled.connect(func(on: bool) -> void: draft["hidden_enemies"] = on)
	flags_row.add_child(hidden_check)
	measure_check = CheckBox.new()
	measure_check.text = "Measure Rings"
	measure_check.button_pressed = true
	measure_check.tooltip_text = "Show 28 / 90 / 140 / 180 hx range & sensor rings around selected object or cursor."
	measure_check.toggled.connect(func(_on: bool) -> void: g.queue_redraw())
	flags_row.add_child(measure_check)
	stakes_option = OptionButton.new()
	stakes_option.add_item("Ordinary")
	stakes_option.add_item("Must Hold")
	stakes_option.item_selected.connect(func(idx: int) -> void: draft["stakes"] = "must_hold" if idx == 1 else "ordinary")
	flags_row.add_child(stakes_option)
	vbox.add_child(flags_row)

	status_lbl = Label.new()
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_lbl.add_theme_color_override("font_color", Color(0.72, 0.84, 0.94))
	vbox.add_child(status_lbl)

	var act1 := HBoxContainer.new()
	act1.add_theme_constant_override("separation", 6)
	var obj_btn := Button.new()
	obj_btn.text = "Objectives..."
	obj_btn.pressed.connect(_open_objectives_popup)
	act1.add_child(obj_btn)
	var flt_btn := Button.new()
	flt_btn.text = "Fleets & Staff..."
	flt_btn.tooltip_text = "Configure exact ships, starting damage, magazines, stealth starts, and Rare Commanders."
	flt_btn.pressed.connect(_open_fleets_popup)
	act1.add_child(flt_btn)
	vbox.add_child(act1)

	var act2 := HBoxContainer.new()
	act2.add_theme_constant_override("separation", 6)
	var save_btn := Button.new()
	save_btn.text = "Save"
	save_btn.add_theme_color_override("font_color", Color(0.5, 1.0, 0.65))
	save_btn.pressed.connect(_on_save_pressed)
	act2.add_child(save_btn)
	var test_btn := Button.new()
	test_btn.text = "Test Scenario"
	test_btn.tooltip_text = "Launch immediately into this draft; click 'Back to Scenario Editor' in battle to keep editing."
	test_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	test_btn.pressed.connect(_on_test_scenario)
	act2.add_child(test_btn)
	var play_btn := Button.new()
	play_btn.text = "Save & Play"
	play_btn.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
	play_btn.pressed.connect(_on_save_and_play)
	act2.add_child(play_btn)
	var close_btn := Button.new()
	close_btn.text = "Exit"
	close_btn.pressed.connect(close)
	act2.add_child(close_btn)
	vbox.add_child(act2)

	g.add_child(panel)
	_update_tool_controls()


func _refresh_load_dropdown() -> void:
	if load_option == null:
		return
	load_option.clear()
	var all_sc := ScenarioDataType.load_all_scenarios()
	for i in range(all_sc.size()):
		var sc: Dictionary = all_sc[i]
		var tag := "[Built-in] " if bool(sc.get("builtin", false)) else "[Saved] "
		load_option.add_item(tag + str(sc.get("name", "Scenario")), i)
	_update_delete_scen_btn()


func _update_delete_scen_btn() -> void:
	if del_scen_btn == null or load_option == null:
		return
	var all_sc := ScenarioDataType.load_all_scenarios()
	var idx := clampi(load_option.selected, 0, all_sc.size() - 1)
	if idx >= 0 and idx < all_sc.size():
		del_scen_btn.disabled = bool((all_sc[idx] as Dictionary).get("builtin", false))
	else:
		del_scen_btn.disabled = true


func _on_load_selected() -> void:
	var all_sc := ScenarioDataType.load_all_scenarios()
	var idx := clampi(load_option.selected, 0, all_sc.size() - 1)
	if idx >= 0 and idx < all_sc.size():
		_push_undo()
		draft = (all_sc[idx] as Dictionary).duplicate(true)
		_ensure_draft_keys()
		route_points = []
		selected_ref = {}
		_sync_panel_from_draft()
		_frame_draft_camera()
		g.queue_redraw()


func _on_delete_selected_scenario() -> void:
	var all_sc := ScenarioDataType.load_all_scenarios()
	var idx := clampi(load_option.selected, 0, all_sc.size() - 1)
	if idx < 0 or idx >= all_sc.size():
		return
	var sc: Dictionary = all_sc[idx]
	if bool(sc.get("builtin", false)):
		return
	if ScenarioDataType.delete_user_scenario(str(sc.get("id", ""))):
		g._log("[color=orange]Deleted custom scenario: %s.[/color]" % str(sc.get("name", "")))
		_refresh_load_dropdown()
		g._refresh_scenario_picker()


func _sync_panel_from_draft() -> void:
	if name_edit == null:
		return
	name_edit.text = str(draft.get("name", "Custom Scenario"))
	desc_edit.text = str(draft.get("description", ""))
	hidden_check.set_pressed_no_signal(bool(draft.get("hidden_enemies", false)))
	stakes_option.select(1 if str(draft.get("stakes", "ordinary")) == "must_hold" else 0)
	_update_tool_controls()
	_refresh_status()


func _update_tool_controls() -> void:
	var t := _current_tool()
	radius_spin.visible = t in ["asteroid", "nebula", "station", "jump_point"]
	shape_option.visible = t in ["asteroid", "nebula"]
	density_option.visible = t in ["asteroid", "nebula"]
	mine_side_option.visible = t == "minefield"
	trader_role_option.visible = t == "trader"
	trader_truth_option.visible = t == "trader"
	reinf_side_option.visible = t == "reinf_zone"
	reinf_trig_option.visible = t == "reinf_zone"
	finish_route_btn.visible = t == "trader"
	finish_route_btn.text = "Finish Trader Route (%d pts)" % route_points.size()
	finish_route_btn.disabled = route_points.size() < 2


func _refresh_status() -> void:
	if status_lbl == null:
		return
	var fz := ScenarioDataType.zones_for_side(draft, "friendly").size()
	var hz := ScenarioDataType.zones_for_side(draft, "hostile").size()
	var prim: Dictionary = draft.get("primary_objective", {})
	var flt_txt := "Custom" if (draft.get("friendly_fleet", []) as Array).is_empty() else "%dF/%dH locked" % [(draft["friendly_fleet"] as Array).size(), (draft["hostile_fleet"] as Array).size()]
	status_lbl.text = "Zones: %dF/%dH · Reinf: %d · Terrain: %d · Traders: %d
Primary: %s · Opt: %d · Fleets: %s" % [
		fz, hz, (draft.get("reinforcements", []) as Array).size(), (draft.get("terrain", []) as Array).size(),
		(draft.get("traders", []) as Array).size(), ScenarioDataType.objective_label(str(prim.get("kind", "defeat_enemies"))),
		(draft.get("optional_objectives", []) as Array).size(), flt_txt,
	]


# ---------- Hit-Testing & Selection Handles ----------

func _hit_test(world: Vector2, screen_pos: Vector2) -> Dictionary:
	var px: float = maxf(0.1, float(g.last_px))
	var tol_w := 14.0 / px
	# 1. Traders (individual waypoints first)
	var trs: Array = draft.get("traders", [])
	for i in range(trs.size()):
		var wps: Array = trs[i].get("waypoints", [])
		for wi in range(wps.size()):
			var wp_p := Vector2(float(wps[wi]["x"]), float(wps[wi]["y"]))
			if world.distance_to(wp_p) <= maxf(6.0, tol_w):
				return {"arr": "traders", "idx": i, "wp_idx": wi}
	# 2. Crippled ships & Reinforcements
	for arr_k in ["crippled_ships", "reinforcements"]:
		var arr: Array = draft.get(arr_k, [])
		for i in range(arr.size()):
			var pd: Dictionary = arr[i].get("pos", {})
			if world.distance_to(Vector2(float(pd.get("x", 0.0)), float(pd.get("y", 0.0)))) <= maxf(8.0, tol_w):
				return {"arr": arr_k, "idx": i, "wp_idx": -1}
	# 3. Terrain (small items like minefields/stations first, then nebulae/asteroids)
	var terr: Array = draft.get("terrain", [])
	for i in range(terr.size()):
		var tk := str(terr[i].get("kind", ""))
		if tk in ["minefield", "station"]:
			var pd2: Dictionary = terr[i].get("pos", {})
			if world.distance_to(Vector2(float(pd2.get("x", 0.0)), float(pd2.get("y", 0.0)))) <= maxf(10.0, tol_w):
				return {"arr": "terrain", "idx": i, "wp_idx": -1}
	for i in range(terr.size() - 1, -1, -1):
		var tk2 := str(terr[i].get("kind", ""))
		if tk2 in ["asteroid", "nebula", "jump_point"]:
			var pd3: Dictionary = terr[i].get("pos", {})
			var c_w := Vector2(float(pd3.get("x", 0.0)), float(pd3.get("y", 0.0)))
			var radii := ScenarioDataType.terrain_radii(terr[i])
			var rot := float(terr[i].get("rotation_deg", 0.0))
			if ScenarioDataType.point_in_terrain(world, c_w, radii, rot):
				return {"arr": "terrain", "idx": i, "wp_idx": -1}
	# 4. Deployment zones
	var zones: Array = draft.get("zones", [])
	for i in range(zones.size() - 1, -1, -1):
		if ScenarioDataType.zone_rect(zones[i]).has_point(world):
			return {"arr": "zones", "idx": i, "wp_idx": -1}
	return {}


func _selected_item() -> Dictionary:
	if selected_ref.is_empty():
		return {}
	var arr_k := str(selected_ref.get("arr", ""))
	var idx := int(selected_ref.get("idx", -1))
	var arr: Array = draft.get(arr_k, [])
	if idx < 0 or idx >= arr.size():
		return {}
	return arr[idx]


func _resize_handle_world(ref: Dictionary) -> Vector2:
	if ref.is_empty():
		return Vector2.INF
	var arr_k := str(ref.get("arr", ""))
	var idx := int(ref.get("idx", -1))
	var arr: Array = draft.get(arr_k, [])
	if idx < 0 or idx >= arr.size():
		return Vector2.INF
	var item: Dictionary = arr[idx]
	if arr_k == "zones":
		return ScenarioDataType.zone_rect(item).end
	if arr_k == "terrain" and str(item.get("kind", "")) in ["asteroid", "nebula", "station", "jump_point"]:
		var pd: Dictionary = item.get("pos", {})
		var c := Vector2(float(pd.get("x", 0.0)), float(pd.get("y", 0.0)))
		var radii := ScenarioDataType.terrain_radii(item)
		var rot := deg_to_rad(float(item.get("rotation_deg", 0.0)))
		return c + Vector2(radii.x, 0.0).rotated(rot)
	return Vector2.INF


# ---------- Right-Click Context Menu ----------

func _open_context_menu(screen_pos: Vector2, hit: Dictionary) -> void:
	ctx_hit = hit
	selected_ref = hit.duplicate()
	ctx_menu.clear()
	var arr_k := str(hit["arr"])
	var idx := int(hit["idx"])
	var item: Dictionary = (draft[arr_k] as Array)[idx]
	var title_s := str(item.get("name", item.get("kind", arr_k)))
	ctx_menu.add_item("— %s —" % title_s, -1)
	ctx_menu.set_item_disabled(0, true)
	ctx_menu.add_separator()
	ctx_menu.add_item("Rename...", CTX_RENAME)
	ctx_menu.add_item("Duplicate", CTX_DUPLICATE)

	if arr_k == "zones":
		ctx_menu.add_separator()
		ctx_menu.add_item("Flip Side (Friendly <-> Hostile)", CTX_FLIP_SIDE)
		ctx_menu.add_item("Facing: Auto (toward enemy)", CTX_FACE_AUTO)
		ctx_menu.add_item("Facing: East (0 deg)", CTX_FACE_E)
		ctx_menu.add_item("Facing: West (180 deg)", CTX_FACE_W)
		ctx_menu.add_item("Facing: North (-90 deg)", CTX_FACE_N)
		ctx_menu.add_item("Facing: South (+90 deg)", CTX_FACE_S)
	elif arr_k == "reinforcements":
		ctx_menu.add_separator()
		ctx_menu.add_item("Flip Side (Friendly <-> Hostile)", CTX_FLIP_SIDE)
		ctx_menu.add_item("Trigger: Turn 3", CTX_REINF_T3)
		ctx_menu.add_item("Trigger: Turn 4", CTX_REINF_T4)
		ctx_menu.add_item("Trigger: Turn 6", CTX_REINF_T6)
		ctx_menu.add_item("Trigger: On First Contact", CTX_REINF_CONTACT)
		ctx_menu.add_item("Trigger: When VIP Reaches Halfway", CTX_REINF_VIP)
	elif arr_k == "terrain":
		var tk := str(item.get("kind", ""))
		ctx_menu.add_separator()
		if tk in ["asteroid", "nebula"]:
			var is_ell := str(item.get("shape", "circle")) == "ellipse"
			ctx_menu.add_item("Shape: Switch to %s" % ("Circle" if is_ell else "Elongated Belt (Ellipse)"), CTX_SHAPE_TOGGLE)
			ctx_menu.add_item("Rotate -30 deg", CTX_ROT_M30)
			ctx_menu.add_item("Rotate +30 deg", CTX_ROT_P30)
			ctx_menu.add_item("Rotate +45 deg", CTX_ROT_P45)
			ctx_menu.add_separator()
			ctx_menu.add_item("Size: Small (40 hx)", CTX_SIZE_40)
			ctx_menu.add_item("Size: Medium (80 hx)", CTX_SIZE_80)
			ctx_menu.add_item("Size: Large (140 hx)", CTX_SIZE_140)
			ctx_menu.add_item("Size: Huge (220 hx)", CTX_SIZE_220)
			ctx_menu.add_separator()
			ctx_menu.add_item("Density: Light", CTX_DENS_LIGHT)
			ctx_menu.add_item("Density: Standard", CTX_DENS_STD)
			ctx_menu.add_item("Density: Dense", CTX_DENS_DENSE)
		elif tk == "minefield":
			ctx_menu.add_item("Flip Owner (Friendly <-> Hostile)", CTX_FLIP_SIDE)
			ctx_menu.add_item("Pods: 3", CTX_MINE_PODS_3)
			ctx_menu.add_item("Pods: 6", CTX_MINE_PODS_6)
			ctx_menu.add_item("Pods: 12", CTX_MINE_PODS_12)
			ctx_menu.add_item("Toggle Start Known / Hidden", CTX_MINE_KNOWN)
		elif tk in ["station", "jump_point"]:
			ctx_menu.add_item("Radius: 20 hx", CTX_SIZE_40)
			ctx_menu.add_item("Radius: 36 hx", CTX_SIZE_80)
			ctx_menu.add_item("Set as Primary Objective Target", CTX_SET_PRIM_TGT)
			ctx_menu.add_item("Add as Optional Objective", CTX_ADD_OPT_TGT)
	elif arr_k == "traders":
		ctx_menu.add_separator()
		ctx_menu.add_item("Cycle Role (Neutral -> VIP -> Suspicious)", CTX_ROLE_CYCLE)
		ctx_menu.add_item("Truth: Random", CTX_TRUTH_RAND)
		ctx_menu.add_item("Truth: Smuggler", CTX_TRUTH_SMUG)
		ctx_menu.add_item("Truth: Pirate Q-Ship", CTX_TRUTH_PIR)
		ctx_menu.add_item("Truth: Innocent", CTX_TRUTH_INNO)
		ctx_menu.add_separator()
		ctx_menu.add_item("Speed: Slow (0.5 hx/s)", CTX_SPD_SLOW)
		ctx_menu.add_item("Speed: Standard (0.85 hx/s)", CTX_SPD_MED)
		ctx_menu.add_item("Speed: Fast (1.2 hx/s)", CTX_SPD_FAST)
		ctx_menu.add_item("Set as Primary Objective Target", CTX_SET_PRIM_TGT)
		ctx_menu.add_item("Add as Optional Objective", CTX_ADD_OPT_TGT)
	elif arr_k == "crippled_ships":
		ctx_menu.add_separator()
		ctx_menu.add_item("Survivors: 60 crew", CTX_CREW_60)
		ctx_menu.add_item("Survivors: 120 crew", CTX_CREW_120)
		ctx_menu.add_item("Survivors: 240 crew", CTX_CREW_240)
		ctx_menu.add_item("Set as Primary Rescue Target", CTX_SET_PRIM_TGT)

	ctx_menu.add_separator()
	ctx_menu.add_item("Delete Object", CTX_DELETE)
	ctx_menu.position = Vector2i(screen_pos)
	ctx_menu.popup()
	g.queue_redraw()


func _on_ctx_item_selected(id: int) -> void:
	if ctx_hit.is_empty():
		return
	var arr_k := str(ctx_hit["arr"])
	var idx := int(ctx_hit["idx"])
	var arr: Array = draft.get(arr_k, [])
	if idx < 0 or idx >= arr.size():
		return
	var item: Dictionary = arr[idx]

	if id == CTX_RENAME:
		_open_rename_dialog(item)
		return

	_push_undo()
	match id:
		CTX_DELETE:
			arr.remove_at(idx)
			selected_ref = {}
		CTX_DUPLICATE:
			var dup: Dictionary = item.duplicate(true)
			dup["id"] = "%s_%d" % [arr_k.substr(0, 2), id_seq]
			id_seq += 1
			if dup.has("name"):
				dup["name"] = str(dup["name"]) + " (copy)"
			if dup.has("rect"):
				dup["rect"]["x"] = float(dup["rect"]["x"]) + 18.0
				dup["rect"]["y"] = float(dup["rect"]["y"]) + 18.0
			elif dup.has("pos"):
				dup["pos"]["x"] = float(dup["pos"]["x"]) + 18.0
				dup["pos"]["y"] = float(dup["pos"]["y"]) + 18.0
			elif dup.has("waypoints"):
				for wp in dup["waypoints"]:
					wp["x"] = float(wp["x"]) + 15.0
					wp["y"] = float(wp["y"]) + 15.0
			arr.append(dup)
			selected_ref = {"arr": arr_k, "idx": arr.size() - 1, "wp_idx": -1}
		CTX_FLIP_SIDE:
			item["side"] = "hostile" if str(item.get("side", "friendly")) == "friendly" else "friendly"
		CTX_SHAPE_TOGGLE:
			if str(item.get("shape", "circle")) == "ellipse":
				var r_avg := (float(item.get("radius_x", 30.0)) + float(item.get("radius_y", 30.0))) * 0.5
				item["shape"] = "circle"
				item["radius"] = r_avg
				item["radius_x"] = r_avg
				item["radius_y"] = r_avg
			else:
				var r_cur := float(item.get("radius", 30.0))
				item["shape"] = "ellipse"
				item["radius_x"] = clampf(r_cur * 1.65, 16.0, ScenarioDataType.TERRAIN_MAX_RADIUS)
				item["radius_y"] = clampf(r_cur * 0.55, 10.0, ScenarioDataType.TERRAIN_MAX_RADIUS)
		CTX_ROT_M30:
			item["rotation_deg"] = fmod(float(item.get("rotation_deg", 0.0)) - 30.0, 360.0)
		CTX_ROT_P30:
			item["rotation_deg"] = fmod(float(item.get("rotation_deg", 0.0)) + 30.0, 360.0)
		CTX_ROT_P45:
			item["rotation_deg"] = fmod(float(item.get("rotation_deg", 0.0)) + 45.0, 360.0)
		CTX_DENS_LIGHT:
			item["density"] = "light"
		CTX_DENS_STD:
			item["density"] = "standard"
		CTX_DENS_DENSE:
			item["density"] = "dense"
		CTX_SIZE_40, CTX_SIZE_80, CTX_SIZE_140, CTX_SIZE_220:
			var sz_map := {CTX_SIZE_40: 40.0, CTX_SIZE_80: 80.0, CTX_SIZE_140: 140.0, CTX_SIZE_220: 220.0}
			var new_r: float = float(sz_map[id])
			if str(item.get("kind", "")) in ["station", "jump_point"]:
				new_r = 20.0 if id == CTX_SIZE_40 else 36.0
			item["radius"] = new_r
			if str(item.get("shape", "circle")) == "ellipse":
				item["radius_x"] = new_r
				item["radius_y"] = clampf(new_r * 0.42, 12.0, ScenarioDataType.TERRAIN_MAX_RADIUS)
			else:
				item["radius_x"] = new_r
				item["radius_y"] = new_r
		CTX_FACE_AUTO: item["facing_deg"] = "auto"
		CTX_FACE_E: item["facing_deg"] = 0.0
		CTX_FACE_W: item["facing_deg"] = 180.0
		CTX_FACE_N: item["facing_deg"] = -90.0
		CTX_FACE_S: item["facing_deg"] = 90.0
		CTX_MINE_PODS_3: item["pods"] = 3
		CTX_MINE_PODS_6: item["pods"] = 6
		CTX_MINE_PODS_12: item["pods"] = 12
		CTX_MINE_KNOWN: item["known"] = not bool(item.get("known", false))
		CTX_ROLE_CYCLE:
			var cur_ri: int = ScenarioDataType.TRADER_ROLES.find(str(item.get("role", "neutral")))
			item["role"] = str(ScenarioDataType.TRADER_ROLES[(cur_ri + 1) % ScenarioDataType.TRADER_ROLES.size()])
		CTX_TRUTH_RAND: item["suspicious_truth"] = "random"
		CTX_TRUTH_SMUG: item["suspicious_truth"] = "smuggler"
		CTX_TRUTH_PIR: item["suspicious_truth"] = "pirate"
		CTX_TRUTH_INNO: item["suspicious_truth"] = "innocent"
		CTX_SPD_SLOW: item["speed"] = 0.50
		CTX_SPD_MED: item["speed"] = 0.85
		CTX_SPD_FAST: item["speed"] = 1.20
		CTX_REINF_T3:
			item["trigger"] = "turn"
			item["trigger_turn"] = 3
		CTX_REINF_T4:
			item["trigger"] = "turn"
			item["trigger_turn"] = 4
		CTX_REINF_T6:
			item["trigger"] = "turn"
			item["trigger_turn"] = 6
		CTX_REINF_CONTACT: item["trigger"] = "first_contact"
		CTX_REINF_VIP: item["trigger"] = "vip_halfway"
		CTX_CREW_60: item["crew_count"] = 60
		CTX_CREW_120: item["crew_count"] = 120
		CTX_CREW_240: item["crew_count"] = 240
		CTX_SET_PRIM_TGT:
			_assign_objective_from_item(item, arr_k, true)
		CTX_ADD_OPT_TGT:
			_assign_objective_from_item(item, arr_k, false)
	_refresh_status()
	g.queue_redraw()


func _assign_objective_from_item(item: Dictionary, arr_k: String, is_primary: bool) -> void:
	var obj := {"kind": "defeat_enemies", "target_id": str(item.get("id", "")), "turns_needed": 5, "commander_id": "iron_duke", "reward_req": 10, "label": ""}
	if arr_k == "terrain" and str(item.get("kind", "")) == "station":
		obj["kind"] = "escort_vip"
		obj["label"] = "Escort VIP to %s" % str(item.get("name", "Station"))
	elif arr_k == "terrain" and str(item.get("kind", "")) == "jump_point":
		obj["kind"] = "hold_zone"
		obj["label"] = "Hold %s for 5 turns" % str(item.get("name", "Jump Point"))
	elif arr_k == "traders":
		if str(item.get("role", "")) == "vip":
			obj["kind"] = "escort_vip"
			obj["vip_id"] = str(item.get("id", ""))
			obj["target_id"] = ""
			obj["label"] = "Escort %s to Station" % str(item.get("name", "VIP"))
		else:
			obj["kind"] = "investigate_neutral"
			obj["label"] = "Inspect %s" % str(item.get("name", "Merchant"))
	elif arr_k == "crippled_ships":
		obj["kind"] = "rescue_extract"
		obj["label"] = "Rescue %s crew & withdraw" % str(item.get("name", "Crippled Ship"))
	if is_primary:
		draft["primary_objective"] = obj
	else:
		(draft["optional_objectives"] as Array).append(obj)


func _open_rename_dialog(item: Dictionary) -> void:
	if rename_popup != null:
		rename_popup.queue_free()
	rename_popup = PopupPanel.new()
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(320, 0)
	box.add_theme_constant_override("separation", 8)
	rename_popup.add_child(box)
	box.add_child(_lbl("Rename Object:"))
	rename_edit = LineEdit.new()
	rename_edit.text = str(item.get("name", ""))
	box.add_child(rename_edit)
	var ok := Button.new()
	ok.text = "Apply Name"
	ok.pressed.connect(func() -> void:
		_push_undo()
		item["name"] = rename_edit.text.strip_edges()
		rename_popup.hide()
		_refresh_status()
		g.queue_redraw()
	)
	box.add_child(ok)
	g.add_child(rename_popup)
	rename_popup.popup_centered()
	rename_edit.grab_focus()


# ---------- Map Mouse Input while state == "edit_scenario" ----------

func handle_gui_input(event: InputEvent) -> bool:
	if g.state != "edit_scenario":
		return false
	if drag_mode == "" and panel != null and panel.visible and event is InputEventMouse:
		var mpos: Vector2 = (event as InputEventMouse).position
		if panel.get_global_rect().has_point(mpos):
			return false
	if (obj_popup != null and obj_popup.visible) or (fleets_popup != null and fleets_popup.visible) or (rename_popup != null and rename_popup.visible):
		return false
	if ctx_menu != null and ctx_menu.visible:
		return false

	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if drag_mode == "pan":
			var d_s: Vector2 = mm.position - pan_last_s
			pan_last_s = mm.position
			if float(g.last_px) > 0.0:
				g.cam_pos -= d_s / float(g.last_px)
			g.queue_redraw()
			return true
		if drag_mode in ["draw_zone", "draw_terrain"]:
			drag_end_w = g._screen_to_world(mm.position)
			g.queue_redraw()
			return true
		if drag_mode == "move":
			var cur_w: Vector2 = g._screen_to_world(mm.position)
			var delta_w := cur_w - drag_last_w
			drag_last_w = cur_w
			_move_selected(delta_w)
			g.queue_redraw()
			return true
		if drag_mode == "resize":
			var cur_w2: Vector2 = g._screen_to_world(mm.position)
			_resize_selected(cur_w2)
			g.queue_redraw()
			return true
		if measure_check != null and measure_check.button_pressed:
			g.queue_redraw()
		return false

	if not (event is InputEventMouseButton):
		return false
	var mb := event as InputEventMouseButton
	if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		return false

	# Middle-mouse drag OR Space + Left-drag pans the camera smoothly.
	if mb.button_index == MOUSE_BUTTON_MIDDLE or (mb.button_index == MOUSE_BUTTON_LEFT and Input.is_key_pressed(KEY_SPACE)):
		if mb.pressed:
			drag_mode = "pan"
			pan_last_s = mb.position
		elif drag_mode == "pan":
			drag_mode = ""
		return true

	var world: Vector2 = g._screen_to_world(mb.position)
	var tool := _current_tool()

	# Right-click: finish active trader route OR open object context menu under cursor!
	if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
		if tool == "trader" and route_points.size() >= 2:
			_finish_trader_route()
			return true
		var hit := _hit_test(world, mb.position)
		if not hit.is_empty():
			_open_context_menu(mb.position, hit)
			return true
		return false

	if mb.button_index != MOUSE_BUTTON_LEFT:
		return false

	# Release handlers for drag modes
	if not mb.pressed:
		if drag_mode == "draw_zone":
			drag_mode = ""
			drag_end_w = world
			_finish_draw_zone(tool)
			return true
		elif drag_mode == "draw_terrain":
			drag_mode = ""
			drag_end_w = world
			_finish_draw_terrain(tool)
			return true
		elif drag_mode in ["move", "resize", "pan"]:
			drag_mode = ""
			_refresh_status()
			g.queue_redraw()
			return true
		return false

	# Left-button press
	if tool == "select":
		# Check resize handle on current selection first
		var h_w := _resize_handle_world(selected_ref)
		if h_w.is_finite():
			var h_s: Vector2 = g.last_mid_screen + (h_w - g.last_mid_world) * float(g.last_px)
			if h_s.distance_to(mb.position) <= HANDLE_PX + 5.0:
				_push_undo()
				drag_mode = "resize"
				return true
		var hit_s := _hit_test(world, mb.position)
		selected_ref = hit_s
		if not hit_s.is_empty():
			_push_undo()
			drag_mode = "move"
			drag_last_w = world
		g.queue_redraw()
		return true

	if tool in ["f_zone", "h_zone"]:
		drag_mode = "draw_zone"
		drag_start_w = world
		drag_end_w = world
		g.queue_redraw()
		return true

	if tool in ["asteroid", "nebula"]:
		drag_mode = "draw_terrain"
		drag_start_w = world
		drag_end_w = world
		g.queue_redraw()
		return true

	var custom_nm := item_name_edit.text.strip_edges()
	match tool:
		"station", "jump_point":
			_push_undo()
			var def_n := "Station Alpha" if tool == "station" else "Jump Point Alpha"
			(draft["terrain"] as Array).append({
				"id": "%s_%d" % [tool, id_seq], "kind": tool,
				"name": custom_nm if custom_nm != "" else "%s %d" % [def_n, id_seq],
				"pos": {"x": snappedf(world.x, 0.5), "y": snappedf(world.y, 0.5)},
				"radius": float(radius_spin.value),
			})
			id_seq += 1
		"minefield":
			_push_undo()
			var mside := "friendly" if mine_side_option.selected == 0 else "hostile"
			(draft["terrain"] as Array).append({
				"id": "mf_%d" % id_seq, "kind": "minefield", "side": mside,
				"pos": {"x": snappedf(world.x, 0.5), "y": snappedf(world.y, 0.5)},
				"pods": int(g.MINE_PODS), "known": mside == "friendly",
			})
			id_seq += 1
		"reinf_zone":
			_push_undo()
			var rside := "hostile" if reinf_side_option.selected == 0 else "friendly"
			var rtrig := str(ScenarioDataType.REINF_TRIGGERS[clampi(reinf_trig_option.selected, 0, 2)])
			(draft["reinforcements"] as Array).append({
				"id": "rf_%d" % id_seq, "side": rside,
				"name": custom_nm if custom_nm != "" else "%s Wave %d" % [rside.capitalize(), id_seq],
				"pos": {"x": snappedf(world.x, 0.5), "y": snappedf(world.y, 0.5)},
				"trigger": rtrig, "trigger_turn": 4, "ships": [],
			})
			id_seq += 1
		"trader":
			route_points.append(world)
			_update_tool_controls()
		"crippled":
			_push_undo()
			(draft["crippled_ships"] as Array).append({
				"id": "crp_%d" % id_seq,
				"name": custom_nm if custom_nm != "" else "Crippled Ship %d" % id_seq,
				"pos": {"x": snappedf(world.x, 0.5), "y": snappedf(world.y, 0.5)},
				"crew_count": 120,
			})
			id_seq += 1
		"delete":
			var hit_d := _hit_test(world, mb.position)
			if not hit_d.is_empty():
				_push_undo()
				(draft[str(hit_d["arr"])] as Array).remove_at(int(hit_d["idx"]))
				selected_ref = {}
	_refresh_status()
	g.queue_redraw()
	return true


func _finish_draw_zone(tool: String) -> void:
	_push_undo()
	var x0 := minf(drag_start_w.x, drag_end_w.x)
	var y0 := minf(drag_start_w.y, drag_end_w.y)
	var w := maxf(24.0, absf(drag_end_w.x - drag_start_w.x))
	var h := maxf(24.0, absf(drag_end_w.y - drag_start_w.y))
	var side_s := "friendly" if tool == "f_zone" else "hostile"
	var zname := item_name_edit.text.strip_edges()
	if zname == "":
		zname = "%s Zone %d" % [side_s.capitalize(), id_seq]
	(draft["zones"] as Array).append({
		"id": "%sz%d" % [side_s.substr(0, 1), id_seq],
		"side": side_s, "name": zname, "facing_deg": "auto",
		"rect": {"x": snappedf(x0, 0.5), "y": snappedf(y0, 0.5), "w": snappedf(w, 0.5), "h": snappedf(h, 0.5)},
	})
	id_seq += 1
	selected_ref = {"arr": "zones", "idx": (draft["zones"] as Array).size() - 1, "wp_idx": -1}
	_refresh_status()
	g.queue_redraw()


func _finish_draw_terrain(tool: String) -> void:
	_push_undo()
	var dragged_r := drag_start_w.distance_to(drag_end_w)
	var use_r := clampf(dragged_r if dragged_r >= 8.0 else float(radius_spin.value), ScenarioDataType.TERRAIN_MIN_RADIUS, ScenarioDataType.TERRAIN_MAX_RADIUS)
	var is_ell := shape_option.selected == 1
	var rot_deg := snappedf(rad_to_deg((drag_end_w - drag_start_w).angle()), 5.0) if (is_ell and dragged_r >= 8.0) else 0.0
	var dens := str(ScenarioDataType.DENSITY_LEVELS[clampi(density_option.selected, 0, 2)])
	var def_nm := "Asteroid Belt" if tool == "asteroid" else "Gas Nebula"
	var custom_nm := item_name_edit.text.strip_edges()
	var rx := use_r
	var ry := clampf(use_r * 0.42, 10.0, ScenarioDataType.TERRAIN_MAX_RADIUS) if is_ell else use_r
	(draft["terrain"] as Array).append({
		"id": "%s_%d" % [tool, id_seq],
		"kind": tool,
		"name": custom_nm if custom_nm != "" else "%s %d" % [def_nm, id_seq],
		"shape": "ellipse" if is_ell else "circle",
		"density": dens,
		"pos": {"x": snappedf(drag_start_w.x, 0.5), "y": snappedf(drag_start_w.y, 0.5)},
		"radius": snappedf(use_r, 0.5),
		"radius_x": snappedf(rx, 0.5),
		"radius_y": snappedf(ry, 0.5),
		"rotation_deg": rot_deg,
	})
	id_seq += 1
	selected_ref = {"arr": "terrain", "idx": (draft["terrain"] as Array).size() - 1, "wp_idx": -1}
	_refresh_status()
	g.queue_redraw()


func _move_selected(delta_w: Vector2) -> void:
	var item := _selected_item()
	if item.is_empty():
		return
	var arr_k := str(selected_ref["arr"])
	if arr_k == "zones":
		item["rect"]["x"] = snappedf(float(item["rect"]["x"]) + delta_w.x, 0.5)
		item["rect"]["y"] = snappedf(float(item["rect"]["y"]) + delta_w.y, 0.5)
	elif arr_k == "traders":
		var wi := int(selected_ref.get("wp_idx", -1))
		var wps: Array = item.get("waypoints", [])
		if wi >= 0 and wi < wps.size():
			wps[wi]["x"] = snappedf(float(wps[wi]["x"]) + delta_w.x, 0.5)
			wps[wi]["y"] = snappedf(float(wps[wi]["y"]) + delta_w.y, 0.5)
	elif item.has("pos"):
		item["pos"]["x"] = snappedf(float(item["pos"]["x"]) + delta_w.x, 0.5)
		item["pos"]["y"] = snappedf(float(item["pos"]["y"]) + delta_w.y, 0.5)


func _resize_selected(cur_w: Vector2) -> void:
	var item := _selected_item()
	if item.is_empty():
		return
	var arr_k := str(selected_ref["arr"])
	if arr_k == "zones":
		var x0 := float(item["rect"]["x"])
		var y0 := float(item["rect"]["y"])
		item["rect"]["w"] = snappedf(maxf(20.0, cur_w.x - x0), 0.5)
		item["rect"]["h"] = snappedf(maxf(20.0, cur_w.y - y0), 0.5)
	elif arr_k == "terrain":
		var pd: Dictionary = item.get("pos", {})
		var c := Vector2(float(pd.get("x", 0.0)), float(pd.get("y", 0.0)))
		var new_r := clampf(c.distance_to(cur_w), ScenarioDataType.TERRAIN_MIN_RADIUS, ScenarioDataType.TERRAIN_MAX_RADIUS)
		item["radius"] = snappedf(new_r, 0.5)
		if str(item.get("shape", "circle")) == "ellipse":
			item["radius_x"] = snappedf(new_r, 0.5)
			item["rotation_deg"] = snappedf(rad_to_deg((cur_w - c).angle()), 5.0)
		else:
			item["radius_x"] = snappedf(new_r, 0.5)
			item["radius_y"] = snappedf(new_r, 0.5)


func _finish_trader_route() -> void:
	if route_points.size() < 2:
		return
	_push_undo()
	var role: String = str(ScenarioDataType.TRADER_ROLES[clampi(trader_role_option.selected, 0, 2)])
	var truth: String = str(ScenarioDataType.SUSPICIOUS_TRUTHS[clampi(trader_truth_option.selected, 0, 3)])
	var wps: Array = []
	for p in route_points:
		wps.append({"x": snappedf(Vector2(p).x, 0.5), "y": snappedf(Vector2(p).y, 0.5)})
	var nm := item_name_edit.text.strip_edges()
	if nm == "":
		nm = "VIP Transport %d" % id_seq if role == "vip" else ("Suspicious Craft %d" % id_seq if role == "suspicious" else "Merchant %d" % id_seq)
	(draft["traders"] as Array).append({
		"id": "tr_%d" % id_seq, "name": nm, "role": role, "suspicious_truth": truth,
		"speed": 0.95 if role == "vip" else 0.75, "waypoints": wps,
	})
	id_seq += 1
	route_points = []
	_update_tool_controls()
	_refresh_status()
	g.queue_redraw()


# ---------- Fleets & Per-Ship Starting Overrides Popup ----------

func _open_fleets_popup() -> void:
	if fleets_popup != null:
		fleets_popup.queue_free()
	if (g.ship_catalog as Array).is_empty():
		g._load_ship_catalog()
	fleets_popup = PopupPanel.new()
	var fl_sb: StyleBoxFlat = CicThemeType.make_panel_style(false, true, 12.0, 10.0)
	fl_sb.bg_color = Color(fl_sb.bg_color.r, fl_sb.bg_color.g, fl_sb.bg_color.b, 0.94)
	fleets_popup.add_theme_stylebox_override("panel", fl_sb)
	var fl_th := Theme.new()
	CicThemeType.apply_cic_theme_styles(fl_th)
	fleets_popup.theme = fl_th
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(920, 0)
	box.add_theme_constant_override("separation", 8)
	fleets_popup.add_child(box)

	var hdr := Label.new()
	hdr.text = "SCENARIO FLEETS & PER-SHIP STARTING OVERRIDES"
	hdr.add_theme_font_size_override("font_size", 16)
	hdr.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
	CicThemeType.apply_bold(hdr)
	box.add_child(hdr)
	box.add_child(_lbl("Leave slots empty to let players pick any fleet at Deployment. Add ships here to lock exact forces, starting damage, magazines, stealth starts, or Rare Commanders."))

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	box.add_child(cols)

	var slot_widgets := {"friendly": [], "hostile": []}
	var catalog: Array = g.ship_catalog
	for side_s in ["friendly", "hostile"]:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		cols.add_child(col)
		var sh := _lbl("%s SHIPS (up to 6)" % side_s.to_upper())
		sh.add_theme_color_override("font_color", Color(0.45, 0.85, 1.0) if side_s == "friendly" else Color(1.0, 0.5, 0.45))
		col.add_child(sh)
		var cur_f: Array = draft.get(side_s + "_fleet", [])
		var cur_ov: Array = (draft.get("ship_overrides", {}) as Dictionary).get(side_s, [])
		var row_cnt: int = maxi(6, cur_f.size())
		sh.text = "%s SHIPS (%d slots)" % [side_s.to_upper(), row_cnt]
		var rows_parent: VBoxContainer = col
		if row_cnt > 6:
			var scroller := ScrollContainer.new()
			scroller.custom_minimum_size = Vector2(440, 260)
			scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			var inner_col := VBoxContainer.new()
			inner_col.add_theme_constant_override("separation", 4)
			scroller.add_child(inner_col)
			col.add_child(scroller)
			rows_parent = inner_col
		for i in range(row_cnt):
			var r := HBoxContainer.new()
			r.add_theme_constant_override("separation", 4)
			var ship_opt := OptionButton.new()
			ship_opt.custom_minimum_size = Vector2(145, 0)
			ship_opt.fit_to_longest_item = false
			ship_opt.clip_text = true
			ship_opt.add_item("— open —")
			for c_idx in range(catalog.size()):
				ship_opt.add_item("%s %s" % [str(catalog[c_idx]["navy"]), str(catalog[c_idx]["name"])])
			if i < cur_f.size():
				var found_i := int(g._catalog_index(str(cur_f[i])))
				if found_i >= 0:
					ship_opt.select(found_i + 1)
			r.add_child(ship_opt)

			var ov: Dictionary = cur_ov[i] if i < cur_ov.size() else {}
			var hull_opt := OptionButton.new()
			for hp in [100, 75, 50]:
				hull_opt.add_item("H:%d%%" % hp)
			hull_opt.select(maxi(0, [100, 75, 50].find(int(ov.get("hull_pct", 100)))))
			r.add_child(hull_opt)

			var mag_opt := OptionButton.new()
			for mp in [100, 50, 25]:
				mag_opt.add_item("M:%d%%" % mp)
			mag_opt.select(maxi(0, [100, 50, 25].find(int(ov.get("mag_pct", 100)))))
			r.add_child(mag_opt)

			var mode_opt := OptionButton.new()
			mode_opt.add_item("Loud")
			mode_opt.add_item("Silent")
			mode_opt.add_item("Dark")
			mode_opt.select(maxi(0, ScenarioDataType.START_MODES.find(str(ov.get("start_mode", "normal")))))
			r.add_child(mode_opt)

			var co_opt := OptionButton.new()
			co_opt.custom_minimum_size = Vector2(100, 0)
			co_opt.fit_to_longest_item = false
			co_opt.clip_text = true
			co_opt.add_item("Rnd CO")
			var cur_cid := str(ov.get("commander_id", ""))
			for ci in range(OfficerTraitsType.RARE_ORDER.size()):
				var cid_s: String = str(OfficerTraitsType.RARE_ORDER[ci])
				co_opt.add_item(str(OfficerTraitsType.character_info(cid_s)["name"]))
				if cid_s == cur_cid:
					co_opt.select(ci + 1)
			r.add_child(co_opt)

			rows_parent.add_child(r)
			(slot_widgets[side_s] as Array).append({"ship": ship_opt, "hull": hull_opt, "mag": mag_opt, "mode": mode_opt, "co": co_opt})

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	var copy_cur := Button.new()
	copy_cur.text = "Import Current Deployment Fleets"
	copy_cur.pressed.connect(func() -> void:
		_push_undo()
		draft["friendly_fleet"] = Array(g.deploy.get("friendly", [])).duplicate()
		draft["hostile_fleet"] = Array(g.deploy.get("hostile", [])).duplicate()
		draft["ship_overrides"] = {"friendly": [], "hostile": []}
		fleets_popup.hide()
		_open_fleets_popup()
	)
	btn_row.add_child(copy_cur)
	var apply_btn := Button.new()
	apply_btn.text = "Apply Fleets & Overrides"
	apply_btn.add_theme_color_override("font_color", Color(0.5, 1.0, 0.65))
	apply_btn.pressed.connect(func() -> void:
		_push_undo()
		for side_s in ["friendly", "hostile"]:
			var f_arr: Array = []
			var ov_arr: Array = []
			for w in slot_widgets[side_s]:
				var s_sel: int = (w["ship"] as OptionButton).selected - 1
				if s_sel >= 0 and s_sel < catalog.size():
					f_arr.append(str(catalog[s_sel]["path"]))
					var hp_v: int = [100, 75, 50][clampi((w["hull"] as OptionButton).selected, 0, 2)]
					var mp_v: int = [100, 50, 25][clampi((w["mag"] as OptionButton).selected, 0, 2)]
					var md_v: String = str(ScenarioDataType.START_MODES[clampi((w["mode"] as OptionButton).selected, 0, 2)])
					var co_sel: int = (w["co"] as OptionButton).selected - 1
					var co_v: String = str(OfficerTraitsType.RARE_ORDER[co_sel]) if (co_sel >= 0 and co_sel < OfficerTraitsType.RARE_ORDER.size()) else ""
					ov_arr.append({"hull_pct": hp_v, "impeller_damage": 1 if hp_v <= 50 else 0, "mag_pct": mp_v, "start_mode": md_v, "commander_id": co_v})
			draft[side_s + "_fleet"] = f_arr
			(draft["ship_overrides"] as Dictionary)[side_s] = ov_arr
		fleets_popup.hide()
		_refresh_status()
	)
	btn_row.add_child(apply_btn)
	box.add_child(btn_row)
	g.add_child(fleets_popup)
	fleets_popup.popup_centered()


# ---------- Objectives Popup ----------

func _collect_target_choices() -> Array:
	var out: Array = [{"id": "", "label": "— auto / all —"}]
	for t_item in draft.get("terrain", []):
		if str(t_item.get("kind", "")) in ["station", "jump_point"]:
			out.append({"id": str(t_item["id"]), "label": "[%s] %s" % [str(t_item["kind"]).to_upper(), str(t_item["name"])]})
	for trader in draft.get("traders", []):
		out.append({"id": str(trader["id"]), "label": "[TRADER/%s] %s" % [str(trader["role"]).to_upper(), str(trader["name"])]})
	for crp in draft.get("crippled_ships", []):
		out.append({"id": str(crp["id"]), "label": "[CRIPPLED] %s" % str(crp["name"])})
	return out


func _open_objectives_popup() -> void:
	if obj_popup != null:
		obj_popup.queue_free()
	obj_popup = PopupPanel.new()
	var obj_sb: StyleBoxFlat = CicThemeType.make_panel_style(false, true, 12.0, 10.0)
	obj_sb.bg_color = Color(obj_sb.bg_color.r, obj_sb.bg_color.g, obj_sb.bg_color.b, 0.94)
	obj_popup.add_theme_stylebox_override("panel", obj_sb)
	var obj_th := Theme.new()
	CicThemeType.apply_cic_theme_styles(obj_th)
	obj_popup.theme = obj_th
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(580, 0)
	box.add_theme_constant_override("separation", 8)
	obj_popup.add_child(box)

	var hdr := Label.new()
	hdr.text = "SCENARIO OBJECTIVES & WIN CONDITION"
	hdr.add_theme_font_size_override("font_size", 16)
	hdr.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
	CicThemeType.apply_bold(hdr)
	box.add_child(hdr)

	var targets := _collect_target_choices()
	var prim: Dictionary = draft.get("primary_objective", {"kind": "defeat_enemies", "target_id": "", "turns_needed": 5, "commander_id": "iron_duke"})

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)

	grid.add_child(_lbl("Primary Win Condition"))
	prim_kind_opt = OptionButton.new()
	for i in range(ScenarioDataType.OBJECTIVE_KINDS.size()):
		prim_kind_opt.add_item(str(ScenarioDataType.OBJECTIVE_KINDS[i][1]))
		if str(ScenarioDataType.OBJECTIVE_KINDS[i][0]) == str(prim.get("kind", "defeat_enemies")):
			prim_kind_opt.select(i)
	grid.add_child(prim_kind_opt)

	grid.add_child(_lbl("Target (Station / Jump / Crippled / Trader)"))
	prim_target_opt = OptionButton.new()
	for i in range(targets.size()):
		prim_target_opt.add_item(str(targets[i]["label"]))
		if str(targets[i]["id"]) == str(prim.get("target_id", "")):
			prim_target_opt.select(i)
	grid.add_child(prim_target_opt)

	grid.add_child(_lbl("Hold Turns (for Hold Jump Point)"))
	prim_turns_spin = SpinBox.new()
	prim_turns_spin.min_value = 1
	prim_turns_spin.max_value = 25
	prim_turns_spin.value = float(prim.get("turns_needed", 5))
	grid.add_child(prim_turns_spin)

	grid.add_child(_lbl("Named Commander (for Duel)"))
	prim_cmdr_opt = OptionButton.new()
	for i in range(OfficerTraitsType.RARE_ORDER.size()):
		var cid: String = str(OfficerTraitsType.RARE_ORDER[i])
		var rc: Dictionary = OfficerTraitsType.character_info(cid)
		prim_cmdr_opt.add_item("%s (%s)" % [str(rc["name"]), str(rc["rarity"])])
		if cid == str(prim.get("commander_id", "iron_duke")):
			prim_cmdr_opt.select(i)
	grid.add_child(prim_cmdr_opt)

	box.add_child(HSeparator.new())
	var opt_hdr := Label.new()
	opt_hdr.text = "OPTIONAL OBJECTIVES (bonus Requisition)"
	opt_hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	box.add_child(opt_hdr)

	opt_list_box = VBoxContainer.new()
	opt_list_box.add_theme_constant_override("separation", 4)
	box.add_child(opt_list_box)
	_rebuild_opt_list()

	var add_row := HBoxContainer.new()
	add_row.add_theme_constant_override("separation", 6)
	add_opt_kind = OptionButton.new()
	for row in ScenarioDataType.OBJECTIVE_KINDS:
		add_opt_kind.add_item(str(row[1]))
	add_opt_kind.select(5)
	add_row.add_child(add_opt_kind)
	add_opt_target = OptionButton.new()
	for tc in targets:
		add_opt_target.add_item(str(tc["label"]))
	add_row.add_child(add_opt_target)
	add_opt_req = SpinBox.new()
	add_opt_req.min_value = 0
	add_opt_req.max_value = 50
	add_opt_req.value = 10
	add_opt_req.suffix = " req"
	add_row.add_child(add_opt_req)
	var add_btn := Button.new()
	add_btn.text = "+ Add"
	add_btn.pressed.connect(func() -> void:
		_push_undo()
		var k_s: String = str(ScenarioDataType.OBJECTIVE_KINDS[clampi(add_opt_kind.selected, 0, ScenarioDataType.OBJECTIVE_KINDS.size() - 1)][0])
		var t_s: String = str(targets[clampi(add_opt_target.selected, 0, targets.size() - 1)]["id"])
		(draft["optional_objectives"] as Array).append({
			"kind": k_s, "target_id": t_s, "turns_needed": 4, "commander_id": "iron_duke",
			"reward_req": int(add_opt_req.value), "label": ScenarioDataType.objective_label(k_s),
		})
		_rebuild_opt_list()
	)
	add_row.add_child(add_btn)
	box.add_child(add_row)

	var done_btn := Button.new()
	done_btn.text = "Apply Objectives"
	done_btn.pressed.connect(func() -> void:
		_push_undo()
		var pk: String = str(ScenarioDataType.OBJECTIVE_KINDS[clampi(prim_kind_opt.selected, 0, ScenarioDataType.OBJECTIVE_KINDS.size() - 1)][0])
		var pt_id: String = str(targets[clampi(prim_target_opt.selected, 0, targets.size() - 1)]["id"])
		var pc_id: String = str(OfficerTraitsType.RARE_ORDER[clampi(prim_cmdr_opt.selected, 0, OfficerTraitsType.RARE_ORDER.size() - 1)])
		draft["primary_objective"] = {
			"kind": pk, "target_id": pt_id, "turns_needed": int(prim_turns_spin.value),
			"commander_id": pc_id, "label": ScenarioDataType.objective_label(pk),
		}
		obj_popup.hide()
		_refresh_status()
	)
	box.add_child(done_btn)
	g.add_child(obj_popup)
	obj_popup.popup_centered()


func _rebuild_opt_list() -> void:
	for ch in opt_list_box.get_children():
		opt_list_box.remove_child(ch)
		ch.queue_free()
	var opts: Array = draft.get("optional_objectives", [])
	if opts.is_empty():
		opt_list_box.add_child(_lbl("No optional objectives yet."))
		return
	for i in range(opts.size()):
		var o: Dictionary = opts[i]
		var r := HBoxContainer.new()
		var l := _lbl("• %s (+%d req)" % [str(o.get("label", o.get("kind", ""))), int(o.get("reward_req", 10))])
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(l)
		var del := Button.new()
		del.text = "Remove"
		var idx := i
		del.pressed.connect(func() -> void:
			_push_undo()
			(draft["optional_objectives"] as Array).remove_at(idx)
			_rebuild_opt_list()
		)
		r.add_child(del)
		opt_list_box.add_child(r)


func _lbl(text: String) -> Label:
	var l := Label.new()
	l.text = text
	return l


func _commit_draft_to_disk() -> String:
	var path := ScenarioDataType.save_scenario(draft)
	if path != "":
		g._log("[color=#80ff99]Scenario saved: %s (%s). Available in Deployment![/color]" % [str(draft["name"]), ProjectSettings.globalize_path(path)])
		_refresh_load_dropdown()
		g._refresh_scenario_picker()
	else:
		g._log("[color=red]Could not save scenario file.[/color]")
	return path


func _on_save_pressed() -> void:
	_commit_draft_to_disk()


func _on_test_scenario() -> void:
	test_return_draft = draft.duplicate(true)
	var to_test := draft.duplicate(true)
	close()
	g.scenario_rt.test_mode_active = true
	g._start_scenario_battle(to_test)


func _on_save_and_play() -> void:
	_commit_draft_to_disk()
	test_return_draft = {}
	var to_play := draft.duplicate(true)
	close()
	g.scenario_rt.test_mode_active = false
	g._start_scenario_battle(to_play)


# ---------- Editor Map Overlay Drawing ----------

func draw_editor(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	if g.state != "edit_scenario":
		return
	var sel_arr := str(selected_ref.get("arr", ""))
	var sel_idx := int(selected_ref.get("idx", -1))

	# Tactical Measurement Rings (28 / 90 / 140 / 180 hx) around selected object or hovered cursor
	if measure_check != null and measure_check.button_pressed:
		var m_center_w := Vector2.INF
		var sel_it := _selected_item()
		if not sel_it.is_empty():
			if sel_it.has("rect"):
				m_center_w = ScenarioDataType.zone_rect(sel_it).get_center()
			elif sel_it.has("pos"):
				m_center_w = Vector2(float(sel_it["pos"]["x"]), float(sel_it["pos"]["y"]))
			elif sel_it.has("waypoints") and not (sel_it["waypoints"] as Array).is_empty():
				var w0: Dictionary = (sel_it["waypoints"] as Array)[0]
				m_center_w = Vector2(float(w0["x"]), float(w0["y"]))
		if not m_center_w.is_finite():
			m_center_w = g._screen_to_world(Vector2(g.map_hover))
		var mc_s: Vector2 = mid_screen + (m_center_w - mid_world) * px
		for r_spec in [[28.0, "28", Color(0.35, 1.0, 0.55, 0.24)], [90.0, "90 (mines)", Color(1.0, 0.45, 0.4, 0.20)], [140.0, "140 (passive)", Color(0.45, 0.85, 1.0, 0.18)], [180.0, "180 (ping)", Color(0.75, 0.55, 1.0, 0.16)]]:
			var rr_px: float = float(r_spec[0]) * px
			var rcol: Color = r_spec[2]
			g.draw_arc(mc_s, rr_px, 0.0, TAU, 72, rcol, 1.0, true)
			g.draw_string(font, mc_s + Vector2(rr_px + 3.0, 3.0), str(r_spec[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(rcol.r, rcol.g, rcol.b, 0.72))

	# Deployment Zones
	var zones: Array = draft.get("zones", [])
	for i in range(zones.size()):
		var z: Dictionary = zones[i]
		var rect := ScenarioDataType.zone_rect(z)
		var tl: Vector2 = mid_screen + (rect.position - mid_world) * px
		var br: Vector2 = mid_screen + (rect.end - mid_world) * px
		var srect := Rect2(tl, br - tl)
		var is_sel := sel_arr == "zones" and sel_idx == i
		var col := Color(1.0, 0.85, 0.2) if str(z.get("side", "friendly")) == "friendly" else Color(1.0, 0.35, 0.32)
		g.draw_rect(srect, Color(col, 0.14 if is_sel else 0.08))
		g.draw_rect(srect, Color(1, 1, 1, 0.95) if is_sel else Color(col, 0.85), false, 2.4 if is_sel else 1.8)
		var f_tag := "" if str(z.get("facing_deg", "auto")) == "auto" else " [%d deg]" % roundi(float(z["facing_deg"]))
		g.draw_string(font, tl + Vector2(6, 15), str(z.get("name", "")) + f_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)

	# Reinforcement Zones
	var reinf_arr: Array = draft.get("reinforcements", [])
	for i in range(reinf_arr.size()):
		var rf: Dictionary = reinf_arr[i]
		var rp: Dictionary = rf.get("pos", {})
		var rc: Vector2 = mid_screen + (Vector2(float(rp.get("x", 0.0)), float(rp.get("y", 0.0))) - mid_world) * px
		var is_sel := sel_arr == "reinforcements" and sel_idx == i
		var rcol := Color(0.45, 0.92, 1.0) if str(rf.get("side", "hostile")) == "friendly" else Color(1.0, 0.52, 0.32)
		g.draw_arc(rc, 14.0, 0.0, TAU, 24, Color(1, 1, 1, 0.95) if is_sel else rcol, 2.2)
		g.draw_arc(rc, 8.0, 0.0, TAU, 16, Color(rcol, 0.7), 1.4)
		var tdesc := "Turn %d" % int(rf.get("trigger_turn", 4)) if str(rf.get("trigger", "turn")) == "turn" else str(rf.get("trigger", "")).replace("_", " ")
		g.draw_string(font, rc + Vector2(16, 4), "REINF: %s (%s)" % [str(rf.get("name", "")), tdesc], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, rcol)

	# Active drag previews (Zone rect or Terrain circle/ellipse)
	if drag_mode == "draw_zone":
		var x0 := minf(drag_start_w.x, drag_end_w.x)
		var y0 := minf(drag_start_w.y, drag_end_w.y)
		var x1 := maxf(drag_start_w.x, drag_end_w.x)
		var y1 := maxf(drag_start_w.y, drag_end_w.y)
		var p0: Vector2 = mid_screen + (Vector2(x0, y0) - mid_world) * px
		var p1: Vector2 = mid_screen + (Vector2(x1, y1) - mid_world) * px
		var dcol := Color(1.0, 0.85, 0.2) if _current_tool() == "f_zone" else Color(1.0, 0.35, 0.32)
		g.draw_rect(Rect2(p0, p1 - p0), Color(dcol, 0.14))
		g.draw_rect(Rect2(p0, p1 - p0), Color(dcol, 0.95), false, 2.0)
	elif drag_mode == "draw_terrain":
		var c_s: Vector2 = mid_screen + (drag_start_w - mid_world) * px
		var dr_w := clampf(maxf(8.0, drag_start_w.distance_to(drag_end_w)), ScenarioDataType.TERRAIN_MIN_RADIUS, ScenarioDataType.TERRAIN_MAX_RADIUS)
		var is_ell := shape_option.selected == 1
		var rot_d := rad_to_deg((drag_end_w - drag_start_w).angle()) if is_ell else 0.0
		var r_px := Vector2(dr_w, dr_w * 0.42 if is_ell else dr_w) * px
		var pts_p := ScenarioDataType.ellipse_points(c_s, r_px, rot_d, 48)
		var pcol := Color(0.82, 0.55, 1.0) if _current_tool() == "nebula" else Color(0.84, 0.74, 0.62)
		g.draw_colored_polygon(pts_p, Color(pcol, 0.16))
		var pring := pts_p.duplicate()
		pring.append(pts_p[0])
		g.draw_polyline(pring, Color(pcol, 0.95), 2.0, true)
		g.draw_string(font, c_s + Vector2(10, -8), "Radius: %.0f hx" % dr_w, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, pcol)

	# Terrain previews (rotated ellipses & circles)
	var terr: Array = draft.get("terrain", [])
	for i in range(terr.size()):
		var t_item: Dictionary = terr[i]
		var p: Dictionary = t_item.get("pos", {})
		var c: Vector2 = mid_screen + (Vector2(float(p.get("x", 0.0)), float(p.get("y", 0.0))) - mid_world) * px
		var kind := str(t_item.get("kind", ""))
		var is_sel := sel_arr == "terrain" and sel_idx == i
		var radii := ScenarioDataType.terrain_radii(t_item)
		var r_px := radii * px
		var rot := float(t_item.get("rotation_deg", 0.0))
		if kind == "minefield":
			var mc := Color(0.55, 1.0, 0.65) if str(t_item.get("side", "hostile")) == "friendly" else Color(1.0, 0.45, 0.4)
			g.draw_arc(c, 9.0, 0.0, TAU, 16, Color(1, 1, 1, 0.95) if is_sel else mc, 2.2)
			g.draw_string(font, c + Vector2(12, 4), "MINES (%s · %d pods)" % [str(t_item.get("side", "hostile")).to_upper(), int(t_item.get("pods", 6))], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, mc)
		elif kind in ["asteroid", "nebula"]:
			var epts := ScenarioDataType.ellipse_points(c, r_px, rot, 48)
			var ecol := Color(0.80, 0.52, 1.0) if kind == "nebula" else Color(0.80, 0.72, 0.60)
			g.draw_colored_polygon(epts, Color(ecol, 0.18 if is_sel else 0.13))
			var ering := epts.duplicate()
			ering.append(epts[0])
			g.draw_polyline(ering, Color(1, 1, 1, 0.95) if is_sel else Color(ecol, 0.72), 2.2 if is_sel else 1.5, true)
			g.draw_string(font, c + Vector2(-36, -r_px.y - 5), "%s (%s · %.0fx%.0f)" % [str(t_item.get("name", kind)), str(t_item.get("density", "std")), radii.x, radii.y], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ecol)
		elif kind == "station":
			g.draw_arc(c, 10.0, 0.0, TAU, 8, Color(1, 1, 1, 0.95) if is_sel else Color(0.6, 0.95, 1.0, 0.95), 2.2)
			g.draw_string(font, c + Vector2(12, 4), "STATION: %s" % str(t_item.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.7, 0.96, 1.0))
		elif kind == "jump_point":
			g.draw_arc(c, maxf(r_px.x, r_px.y), 0.0, TAU, 48, Color(1, 1, 1, 0.95) if is_sel else Color(0.45, 0.95, 1.0, 0.8), 2.2)
			g.draw_string(font, c + Vector2(-24, -maxf(r_px.x, r_px.y) - 4), "JUMP: %s" % str(t_item.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.55, 0.96, 1.0))

	# Traders & routes
	var trs: Array = draft.get("traders", [])
	for i in range(trs.size()):
		var trader: Dictionary = trs[i]
		var wps: Array = trader.get("waypoints", [])
		var is_sel := sel_arr == "traders" and sel_idx == i
		var tcol := Color(1.0, 0.85, 0.32) if str(trader["role"]) == "vip" else (Color(1.0, 0.58, 0.25) if str(trader["role"]) == "suspicious" else Color(0.82, 0.82, 0.62))
		for wi in range(wps.size()):
			var wp_s: Vector2 = mid_screen + (Vector2(float(wps[wi]["x"]), float(wps[wi]["y"])) - mid_world) * px
			g.draw_circle(wp_s, 5.0 if is_sel else 4.0, Color(1, 1, 1) if (is_sel and int(selected_ref.get("wp_idx", -1)) == wi) else tcol)
			if wi > 0:
				var prev_s: Vector2 = mid_screen + (Vector2(float(wps[wi - 1]["x"]), float(wps[wi - 1]["y"])) - mid_world) * px
				g.draw_line(prev_s, wp_s, Color(tcol, 0.85 if is_sel else 0.65), 2.0 if is_sel else 1.5)
			if wi == 0:
				g.draw_string(font, wp_s + Vector2(8, 4), "%s [%s]" % [str(trader["name"]), str(trader["role"]).to_upper()], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, tcol)

	for i in range(route_points.size()):
		var rp_s: Vector2 = mid_screen + (Vector2(route_points[i]) - mid_world) * px
		g.draw_circle(rp_s, 4.5, Color(1.0, 0.92, 0.4))
		if i > 0:
			var pr_s: Vector2 = mid_screen + (Vector2(route_points[i - 1]) - mid_world) * px
			g.draw_line(pr_s, rp_s, Color(1.0, 0.92, 0.4, 0.9), 2.0)

	# Crippled ships
	var crps: Array = draft.get("crippled_ships", [])
	for i in range(crps.size()):
		var crp: Dictionary = crps[i]
		var cp: Dictionary = crp.get("pos", {})
		var cs: Vector2 = mid_screen + (Vector2(float(cp.get("x", 0.0)), float(cp.get("y", 0.0))) - mid_world) * px
		var is_sel := sel_arr == "crippled_ships" and sel_idx == i
		g.draw_arc(cs, 8.0, 0.0, TAU, 16, Color(1, 1, 1, 0.95) if is_sel else Color(1.0, 0.75, 0.25), 2.2)
		g.draw_string(font, cs + Vector2(10, 4), "%s (%d crew)" % [str(crp.get("name", "Crippled")), int(crp.get("crew_count", 120))], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.82, 0.4))

	# Draw bright cyan resize handle on currently selected zone or terrain!
	var handle_w := _resize_handle_world(selected_ref)
	if handle_w.is_finite():
		var hs: Vector2 = mid_screen + (handle_w - mid_world) * px
		g.draw_rect(Rect2(hs - Vector2(5, 5), Vector2(10, 10)), Color(0.35, 0.95, 1.0, 0.95))
		g.draw_rect(Rect2(hs - Vector2(5, 5), Vector2(10, 10)), Color(1, 1, 1, 0.95), false, 1.4)
		g.draw_string(font, hs + Vector2(8, 4), "drag to resize", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.55, 0.96, 1.0, 0.85))
