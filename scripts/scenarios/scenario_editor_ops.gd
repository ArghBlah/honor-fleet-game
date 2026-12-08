# Build 100: Visual In-Map Scenario Editor for Honor Fleet.
# Lets the player draw friendly & hostile deployment zones, place space terrain (asteroids,
# gas nebulae, neutral stations, jump points, friendly/hostile minefields), lay out neutral/VIP/
# suspicious trader routes, place crippled ships, configure Primary & Optional objectives,
# and save scenarios to user://scenarios/*.json for selection at pre-battle deployment.
extends RefCounted

const ScenarioDataType = preload("res://scripts/scenarios/scenario_data.gd")
const OfficerTraitsType = preload("res://scripts/combat/officer_traits.gd")

const TOOLS := [
	["f_zone", "Draw Friendly Zone (drag rect)"],
	["h_zone", "Draw Hostile Zone (drag rect)"],
	["asteroid", "Place Asteroid Field (click)"],
	["nebula", "Place Gas Nebula (click)"],
	["station", "Place Neutral Station (click)"],
	["jump_point", "Place Jump Point (click)"],
	["minefield", "Place Minefield (click)"],
	["trader", "Draw Trader Route (click pts, right-click finish)"],
	["crippled", "Place Crippled Ship (click)"],
	["delete", "Delete Nearest Item (click)"],
]

var g
var draft: Dictionary = {}
var panel: PanelContainer
var name_edit: LineEdit
var desc_edit: LineEdit
var tool_option: OptionButton
var radius_spin: SpinBox
var item_name_edit: LineEdit
var mine_side_option: OptionButton
var trader_role_option: OptionButton
var trader_truth_option: OptionButton
var hidden_check: CheckBox
var stakes_option: OptionButton
var save_fleets_check: CheckBox
var status_lbl: Label
var finish_route_btn: Button
var load_option: OptionButton

var obj_popup: PopupPanel
var prim_kind_opt: OptionButton
var prim_target_opt: OptionButton
var prim_turns_spin: SpinBox
var prim_cmdr_opt: OptionButton
var opt_list_box: VBoxContainer
var add_opt_kind: OptionButton
var add_opt_target: OptionButton
var add_opt_req: SpinBox

var drag_active := false
var drag_start_w := Vector2.ZERO
var drag_end_w := Vector2.ZERO
var route_points: Array = []   # in-progress trader waypoints (world Vector2)
var id_seq := 1


func _init(host) -> void:
	g = host


func open(seed_scenario: Dictionary = {}) -> void:
	if seed_scenario.is_empty():
		draft = ScenarioDataType.blank_scenario("Custom Scenario %d" % randi_range(1, 99))
	else:
		draft = seed_scenario.duplicate(true)
	route_points = []
	drag_active = false
	if panel == null:
		_build_panel()
	_sync_panel_from_draft()
	_refresh_load_dropdown()
	g.state = "edit_scenario"
	g.cam_follow = false
	g.cam_pos = Vector2(95.0, 0.0)
	g.cam_zoom = 0.55
	if g.place_panel != null:
		g.place_panel.visible = false
	if g.deploy_popup != null:
		g.deploy_popup.hide()
	panel.visible = true
	g._log("[color=#80f0ff]Scenario Editor open: draw zones, place terrain/traders, configure Objectives, and click Save Scenario.[/color]")
	g.queue_redraw()


func close() -> void:
	if panel != null:
		panel.visible = false
	if obj_popup != null:
		obj_popup.hide()
	route_points = []
	drag_active = false
	g.state = "plan"
	g._update_status()
	g.queue_redraw()


func _current_tool() -> String:
	if tool_option == null:
		return "f_zone"
	return str(TOOLS[clampi(tool_option.selected, 0, TOOLS.size() - 1)][0])


func _build_panel() -> void:
	panel = PanelContainer.new()
	panel.position = Vector2(12, 48)
	panel.custom_minimum_size = Vector2(360, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.08, 0.14, 0.94)
	style.border_color = Color(0.32, 0.62, 0.92, 0.85)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var hdr := Label.new()
	hdr.text = "SCENARIO EDITOR (Build 100)"
	hdr.add_theme_font_size_override("font_size", 15)
	hdr.add_theme_color_override("font_color", Color(0.55, 0.90, 1.0))
	vbox.add_child(hdr)

	var load_row := HBoxContainer.new()
	load_row.add_theme_constant_override("separation", 6)
	load_option = OptionButton.new()
	load_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	load_row.add_child(load_option)
	var load_btn := Button.new()
	load_btn.text = "Load"
	load_btn.pressed.connect(_on_load_selected)
	load_row.add_child(load_btn)
	var new_btn := Button.new()
	new_btn.text = "New"
	new_btn.pressed.connect(func() -> void:
		draft = ScenarioDataType.blank_scenario("Custom Scenario %d" % randi_range(1, 99))
		route_points = []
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

	var tool_lbl := Label.new()
	tool_lbl.text = "Map Placement Tool:"
	tool_lbl.add_theme_color_override("font_color", Color(0.75, 0.85, 0.95))
	vbox.add_child(tool_lbl)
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
	item_name_edit.placeholder_text = "Item / Zone name"
	item_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	param_row.add_child(item_name_edit)
	radius_spin = SpinBox.new()
	radius_spin.min_value = 8.0
	radius_spin.max_value = 80.0
	radius_spin.step = 2.0
	radius_spin.value = 24.0
	radius_spin.suffix = " hx"
	param_row.add_child(radius_spin)
	vbox.add_child(param_row)

	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 6)
	mine_side_option = OptionButton.new()
	mine_side_option.add_item("Mine owner: Friendly")
	mine_side_option.add_item("Mine owner: Hostile")
	mine_side_option.select(1)
	sub_row.add_child(mine_side_option)

	trader_role_option = OptionButton.new()
	trader_role_option.add_item("Role: Neutral")
	trader_role_option.add_item("Role: VIP Escort")
	trader_role_option.add_item("Role: Suspicious")
	sub_row.add_child(trader_role_option)

	trader_truth_option = OptionButton.new()
	trader_truth_option.add_item("Truth: Random")
	trader_truth_option.add_item("Truth: Smuggler")
	trader_truth_option.add_item("Truth: Pirate Q-Ship")
	trader_truth_option.add_item("Truth: Innocent")
	sub_row.add_child(trader_truth_option)
	vbox.add_child(sub_row)

	finish_route_btn = Button.new()
	finish_route_btn.text = "Finish Trader Route (0 pts)"
	finish_route_btn.pressed.connect(_finish_trader_route)
	vbox.add_child(finish_route_btn)

	var flags_row := HBoxContainer.new()
	flags_row.add_theme_constant_override("separation", 8)
	hidden_check = CheckBox.new()
	hidden_check.text = "Hidden enemies"
	hidden_check.toggled.connect(func(on: bool) -> void: draft["hidden_enemies"] = on)
	flags_row.add_child(hidden_check)
	stakes_option = OptionButton.new()
	stakes_option.add_item("Stakes: Ordinary")
	stakes_option.add_item("Stakes: Must Hold")
	stakes_option.item_selected.connect(func(idx: int) -> void: draft["stakes"] = "must_hold" if idx == 1 else "ordinary")
	flags_row.add_child(stakes_option)
	vbox.add_child(flags_row)

	save_fleets_check = CheckBox.new()
	save_fleets_check.text = "Lock current Deployment fleets into scenario"
	save_fleets_check.tooltip_text = "Unchecked: players can deploy any fleet in this scenario. Checked: saves the current friendly & enemy ship lists."
	vbox.add_child(save_fleets_check)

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
	var save_btn := Button.new()
	save_btn.text = "Save Scenario"
	save_btn.add_theme_color_override("font_color", Color(0.5, 1.0, 0.65))
	save_btn.pressed.connect(_on_save_pressed)
	act1.add_child(save_btn)
	var play_btn := Button.new()
	play_btn.text = "Save & Play"
	play_btn.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
	play_btn.pressed.connect(_on_save_and_play)
	act1.add_child(play_btn)
	var close_btn := Button.new()
	close_btn.text = "Exit"
	close_btn.pressed.connect(close)
	act1.add_child(close_btn)
	vbox.add_child(act1)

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


func _on_load_selected() -> void:
	var all_sc := ScenarioDataType.load_all_scenarios()
	var idx := clampi(load_option.selected, 0, all_sc.size() - 1)
	if idx >= 0 and idx < all_sc.size():
		draft = (all_sc[idx] as Dictionary).duplicate(true)
		route_points = []
		_sync_panel_from_draft()
		g.queue_redraw()


func _sync_panel_from_draft() -> void:
	if name_edit == null:
		return
	name_edit.text = str(draft.get("name", "Custom Scenario"))
	desc_edit.text = str(draft.get("description", ""))
	hidden_check.set_pressed_no_signal(bool(draft.get("hidden_enemies", false)))
	stakes_option.select(1 if str(draft.get("stakes", "ordinary")) == "must_hold" else 0)
	save_fleets_check.set_pressed_no_signal(not (draft.get("friendly_fleet", []) as Array).is_empty())
	_update_tool_controls()
	_refresh_status()


func _update_tool_controls() -> void:
	var t := _current_tool()
	radius_spin.visible = t in ["asteroid", "nebula", "station", "jump_point"]
	mine_side_option.visible = t == "minefield"
	trader_role_option.visible = t == "trader"
	trader_truth_option.visible = t == "trader"
	finish_route_btn.visible = t == "trader"
	finish_route_btn.text = "Finish Trader Route (%d pts)" % route_points.size()
	finish_route_btn.disabled = route_points.size() < 2


func _refresh_status() -> void:
	if status_lbl == null:
		return
	var fz := ScenarioDataType.zones_for_side(draft, "friendly").size()
	var hz := ScenarioDataType.zones_for_side(draft, "hostile").size()
	var prim: Dictionary = draft.get("primary_objective", {})
	status_lbl.text = "Zones: %dF / %dH · Terrain: %d · Traders: %d · Crippled: %d
Primary: %s · Optional: %d" % [
		fz, hz, (draft.get("terrain", []) as Array).size(), (draft.get("traders", []) as Array).size(),
		(draft.get("crippled_ships", []) as Array).size(),
		ScenarioDataType.objective_label(str(prim.get("kind", "defeat_enemies"))),
		(draft.get("optional_objectives", []) as Array).size(),
	]


# ---------- Map Mouse Input while state == "edit_scenario" ----------

func handle_gui_input(event: InputEvent) -> bool:
	if g.state != "edit_scenario":
		return false
	if panel != null and panel.visible and event is InputEventMouse:
		var mpos: Vector2 = (event as InputEventMouse).position
		if panel.get_global_rect().has_point(mpos):
			return false
	if obj_popup != null and obj_popup.visible:
		return false
	if event is InputEventMouseMotion:
		if drag_active and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			drag_end_w = g._screen_to_world((event as InputEventMouseMotion).position)
			g.queue_redraw()
			return true
		return false
	if not (event is InputEventMouseButton):
		return false
	var mb := event as InputEventMouseButton
	if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		return false   # let playtest zoom normally
	var world: Vector2 = g._screen_to_world(mb.position)
	var tool := _current_tool()
	if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
		if tool == "trader" and route_points.size() >= 2:
			_finish_trader_route()
			return true
		return false
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return false
	if tool in ["f_zone", "h_zone"]:
		if mb.pressed:
			drag_active = true
			drag_start_w = world
			drag_end_w = world
			g.queue_redraw()
			return true
		elif drag_active:
			drag_active = false
			drag_end_w = world
			var x0 := minf(drag_start_w.x, drag_end_w.x)
			var y0 := minf(drag_start_w.y, drag_end_w.y)
			var w := maxf(20.0, absf(drag_end_w.x - drag_start_w.x))
			var h := maxf(20.0, absf(drag_end_w.y - drag_start_w.y))
			var side_s := "friendly" if tool == "f_zone" else "hostile"
			var zname := item_name_edit.text.strip_edges()
			if zname == "":
				zname = "%s Zone %d" % [side_s.capitalize(), id_seq]
			(draft["zones"] as Array).append({
				"id": "%sz%d" % [side_s.substr(0, 1), id_seq],
				"side": side_s, "name": zname,
				"rect": {"x": snappedf(x0, 0.5), "y": snappedf(y0, 0.5), "w": snappedf(w, 0.5), "h": snappedf(h, 0.5)},
			})
			id_seq += 1
			_refresh_status()
			g.queue_redraw()
			return true
	if not mb.pressed:
		return false
	var custom_nm := item_name_edit.text.strip_edges()
	match tool:
		"asteroid", "nebula", "station", "jump_point":
			var default_nm: String = str({"asteroid": "Asteroid Belt", "nebula": "Gas Nebula", "station": "Station Alpha", "jump_point": "Jump Point Alpha"}.get(tool, "Feature"))
			(draft["terrain"] as Array).append({
				"id": "%s_%d" % [tool, id_seq],
				"kind": tool,
				"name": custom_nm if custom_nm != "" else "%s %d" % [default_nm, id_seq],
				"pos": {"x": snappedf(world.x, 0.5), "y": snappedf(world.y, 0.5)},
				"radius": float(radius_spin.value),
			})
			id_seq += 1
		"minefield":
			var mside := "friendly" if mine_side_option.selected == 0 else "hostile"
			(draft["terrain"] as Array).append({
				"id": "mf_%d" % id_seq,
				"kind": "minefield",
				"side": mside,
				"pos": {"x": snappedf(world.x, 0.5), "y": snappedf(world.y, 0.5)},
				"pods": g.MINE_PODS,
			})
			id_seq += 1
		"trader":
			route_points.append(world)
			_update_tool_controls()
		"crippled":
			(draft["crippled_ships"] as Array).append({
				"id": "crp_%d" % id_seq,
				"name": custom_nm if custom_nm != "" else "Crippled Ship %d" % id_seq,
				"pos": {"x": snappedf(world.x, 0.5), "y": snappedf(world.y, 0.5)},
				"crew_count": 120,
			})
			id_seq += 1
		"delete":
			_delete_nearest(world)
	_refresh_status()
	g.queue_redraw()
	return true


func _finish_trader_route() -> void:
	if route_points.size() < 2:
		return
	var role: String = str(ScenarioDataType.TRADER_ROLES[clampi(trader_role_option.selected, 0, 2)])
	var truth: String = str(ScenarioDataType.SUSPICIOUS_TRUTHS[clampi(trader_truth_option.selected, 0, 3)])
	var wps: Array = []
	for p in route_points:
		wps.append({"x": snappedf(Vector2(p).x, 0.5), "y": snappedf(Vector2(p).y, 0.5)})
	var nm := item_name_edit.text.strip_edges()
	if nm == "":
		nm = "VIP Transport %d" % id_seq if role == "vip" else ("Suspicious Craft %d" % id_seq if role == "suspicious" else "Merchant %d" % id_seq)
	(draft["traders"] as Array).append({
		"id": "tr_%d" % id_seq,
		"name": nm,
		"role": role,
		"suspicious_truth": truth,
		"speed": 0.95 if role == "vip" else 0.75,
		"waypoints": wps,
	})
	id_seq += 1
	route_points = []
	_update_tool_controls()
	_refresh_status()
	g.queue_redraw()


func _delete_nearest(world: Vector2) -> void:
	var best_arr := ""
	var best_idx := -1
	var best_d := 26.0
	var zones: Array = draft.get("zones", [])
	for i in range(zones.size()):
		var rect := ScenarioDataType.zone_rect(zones[i])
		if rect.has_point(world):
			var d := world.distance_to(rect.get_center())
			if d < best_d + 40.0:
				best_d = d
				best_arr = "zones"
				best_idx = i
	for arr_name in ["terrain", "crippled_ships"]:
		var arr: Array = draft.get(arr_name, [])
		for i in range(arr.size()):
			var p: Dictionary = arr[i].get("pos", {})
			var d := world.distance_to(Vector2(float(p.get("x", 0.0)), float(p.get("y", 0.0))))
			if d < best_d:
				best_d = d
				best_arr = arr_name
				best_idx = i
	var trs: Array = draft.get("traders", [])
	for i in range(trs.size()):
		for wp in trs[i].get("waypoints", []):
			var d := world.distance_to(Vector2(float(wp.get("x", 0.0)), float(wp.get("y", 0.0))))
			if d < best_d:
				best_d = d
				best_arr = "traders"
				best_idx = i
	if best_arr != "" and best_idx >= 0:
		(draft[best_arr] as Array).remove_at(best_idx)


# ---------- Objectives Configuration Popup ----------

func _collect_target_choices() -> Array:
	var out: Array = [{"id": "", "label": "— auto / none —"}]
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
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(560, 0)
	box.add_theme_constant_override("separation", 8)
	obj_popup.add_child(box)

	var hdr := Label.new()
	hdr.text = "SCENARIO OBJECTIVES & WIN CONDITION"
	hdr.add_theme_font_size_override("font_size", 16)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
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
	add_opt_kind.select(5)   # default to Investigate Suspicious Neutral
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
	if save_fleets_check != null and save_fleets_check.button_pressed:
		draft["friendly_fleet"] = Array(g.deploy.get("friendly", [])).duplicate()
		draft["hostile_fleet"] = Array(g.deploy.get("hostile", [])).duplicate()
	else:
		draft["friendly_fleet"] = []
		draft["hostile_fleet"] = []
	var path := ScenarioDataType.save_scenario(draft)
	if path != "":
		g._log("[color=#80ff99]Scenario saved: %s (%s). Available in the Deployment scenario pick list![/color]" % [str(draft["name"]), ProjectSettings.globalize_path(path)])
		_refresh_load_dropdown()
		g._refresh_scenario_picker()
	else:
		g._log("[color=red]Could not save scenario file.[/color]")
	return path


func _on_save_pressed() -> void:
	_commit_draft_to_disk()


func _on_save_and_play() -> void:
	_commit_draft_to_disk()
	var to_play := draft.duplicate(true)
	close()
	g._start_scenario_battle(to_play)


# ---------- Editor Map Overlay Drawing ----------

func draw_editor(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	if g.state != "edit_scenario":
		return
	# Draw all Friendly (yellow) and Hostile (red) deployment zones
	for z in draft.get("zones", []):
		var rect := ScenarioDataType.zone_rect(z)
		var tl: Vector2 = mid_screen + (rect.position - mid_world) * px
		var br: Vector2 = mid_screen + (rect.end - mid_world) * px
		var srect := Rect2(tl, br - tl)
		var col := Color(1.0, 0.85, 0.2) if str(z.get("side", "friendly")) == "friendly" else Color(1.0, 0.35, 0.32)
		g.draw_rect(srect, Color(col, 0.08))
		g.draw_rect(srect, Color(col, 0.85), false, 2.0)
		g.draw_string(font, tl + Vector2(6, 15), str(z.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)
	# Active drag rectangle preview
	if drag_active:
		var x0 := minf(drag_start_w.x, drag_end_w.x)
		var y0 := minf(drag_start_w.y, drag_end_w.y)
		var x1 := maxf(drag_start_w.x, drag_end_w.x)
		var y1 := maxf(drag_start_w.y, drag_end_w.y)
		var p0: Vector2 = mid_screen + (Vector2(x0, y0) - mid_world) * px
		var p1: Vector2 = mid_screen + (Vector2(x1, y1) - mid_world) * px
		var dcol := Color(1.0, 0.85, 0.2) if _current_tool() == "f_zone" else Color(1.0, 0.35, 0.32)
		g.draw_rect(Rect2(p0, p1 - p0), Color(dcol, 0.14))
		g.draw_rect(Rect2(p0, p1 - p0), Color(dcol, 0.95), false, 2.0)
	# Terrain preview
	for t_item in draft.get("terrain", []):
		var p: Dictionary = t_item.get("pos", {})
		var c: Vector2 = mid_screen + (Vector2(float(p.get("x", 0.0)), float(p.get("y", 0.0))) - mid_world) * px
		var kind := str(t_item.get("kind", ""))
		var r := float(t_item.get("radius", 20.0)) * px
		if kind == "minefield":
			var mc := Color(0.55, 1.0, 0.65) if str(t_item.get("side", "hostile")) == "friendly" else Color(1.0, 0.45, 0.4)
			g.draw_arc(c, 9.0, 0.0, TAU, 16, mc, 2.0)
			g.draw_string(font, c + Vector2(12, 4), "MINEFIELD (%s)" % str(t_item.get("side", "hostile")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, mc)
		elif kind == "asteroid":
			g.draw_circle(c, r, Color(0.65, 0.58, 0.48, 0.14))
			g.draw_arc(c, r, 0.0, TAU, 48, Color(0.8, 0.72, 0.6, 0.7), 1.6)
			g.draw_string(font, c + Vector2(-24, -r - 4), str(t_item.get("name", "Asteroids")), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.88, 0.8, 0.7))
		elif kind == "nebula":
			g.draw_circle(c, r, Color(0.6, 0.3, 0.88, 0.16))
			g.draw_arc(c, r, 0.0, TAU, 48, Color(0.8, 0.52, 1.0, 0.7), 1.6)
			g.draw_string(font, c + Vector2(-24, -r - 4), str(t_item.get("name", "Nebula")), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.85, 0.68, 1.0))
		elif kind == "station":
			g.draw_arc(c, 10.0, 0.0, TAU, 8, Color(0.6, 0.95, 1.0, 0.95), 2.0)
			g.draw_string(font, c + Vector2(12, 4), "STATION: %s" % str(t_item.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.7, 0.96, 1.0))
		elif kind == "jump_point":
			g.draw_arc(c, r, 0.0, TAU, 48, Color(0.45, 0.95, 1.0, 0.8), 2.0)
			g.draw_string(font, c + Vector2(-24, -r - 4), "JUMP: %s" % str(t_item.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.55, 0.96, 1.0))
	# Traders & routes preview
	for trader in draft.get("traders", []):
		var wps: Array = trader.get("waypoints", [])
		var tcol := Color(1.0, 0.85, 0.32) if str(trader["role"]) == "vip" else (Color(1.0, 0.58, 0.25) if str(trader["role"]) == "suspicious" else Color(0.82, 0.82, 0.62))
		for i in range(wps.size()):
			var wp_s: Vector2 = mid_screen + (Vector2(float(wps[i]["x"]), float(wps[i]["y"])) - mid_world) * px
			g.draw_circle(wp_s, 4.0, tcol)
			if i > 0:
				var prev_s: Vector2 = mid_screen + (Vector2(float(wps[i - 1]["x"]), float(wps[i - 1]["y"])) - mid_world) * px
				g.draw_line(prev_s, wp_s, Color(tcol, 0.75), 1.6)
			if i == 0:
				g.draw_string(font, wp_s + Vector2(8, 4), "%s [%s]" % [str(trader["name"]), str(trader["role"]).to_upper()], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, tcol)
	# In-progress trader route
	for i in range(route_points.size()):
		var rp_s: Vector2 = mid_screen + (Vector2(route_points[i]) - mid_world) * px
		g.draw_circle(rp_s, 4.5, Color(1.0, 0.92, 0.4))
		if i > 0:
			var pr_s: Vector2 = mid_screen + (Vector2(route_points[i - 1]) - mid_world) * px
			g.draw_line(pr_s, rp_s, Color(1.0, 0.92, 0.4, 0.9), 2.0)
	# Crippled ships preview
	for crp in draft.get("crippled_ships", []):
		var cp: Dictionary = crp.get("pos", {})
		var cs: Vector2 = mid_screen + (Vector2(float(cp.get("x", 0.0)), float(cp.get("y", 0.0))) - mid_world) * px
		g.draw_arc(cs, 8.0, 0.0, TAU, 16, Color(1.0, 0.75, 0.25), 2.0)
		g.draw_string(font, cs + Vector2(10, 4), str(crp.get("name", "Crippled Ship")), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.82, 0.4))
