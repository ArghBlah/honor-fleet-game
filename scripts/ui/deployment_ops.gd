extends RefCounted
# Deployment dialog, ship catalog, and scenario fleet pickers (extracted from playtest.gd, Build 146).

const ShipPlatePreviewType = preload("res://scripts/ui/ship_plate_preview.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const MilspecPanelType = preload("res://scripts/ui/milspec_panel.gd")
const CicPagedListType = preload("res://scripts/ui/cic_paged_list.gd")

var g: Control
var _deploy_previews: Dictionary = {}
var _deploy_preview_slot: Dictionary = {"friendly": 0, "hostile": 0}
var _deploy_stars: Array = []
var _deploy_neb_a: GradientTexture2D
var _deploy_neb_b: GradientTexture2D


func _init(host: Control) -> void:
	g = host

# ---------- deployment: choose the ships and the starting distance ----------

const DEPLOY_SIDES := [["friendly", "Friendly"], ["hostile", "Enemy"]]
const DEPLOY_RANGE_MIN := 20.0
const DEPLOY_RANGE_MAX := 400.0


# Every ship file the game can deploy: *_pilot.json anywhere under res://data. Placeholder files
# (incomplete data) are left out. Each entry: {path, name, navy, type, points, launchers}.
func _load_ship_catalog() -> void:
	g.ship_catalog = []
	var paths: Array = []
	_collect_pilot_files("res://data", paths)
	for path in paths:
		var data = g._load_json(str(path))
		if data.is_empty() or not data.has("mounts"):
			continue
		var launchers := 0
		for mname in data["mounts"].keys():
			var m: Dictionary = data["mounts"][mname]
			launchers += int(m.get("missile_launchers", m.get("missile_box_launchers", 0)))
		g.ship_catalog.append({
			"path": str(path),
			"name": str(data.get("name", str(path).get_file())),
			"navy": str(data.get("navy", str(path).get_base_dir().get_file().to_upper())),
			"type": str(data.get("type", "")),
			"points": int(data.get("point_value", 0)),
			"launchers": launchers,
			"hull": int(data.get("hull_boxes", 0)),
			"pod_layer": bool(data.get("pod_layer", false)),
			"pods_max": int(data.get("pods_max", 0)),
			"pod_roll_rate": int(data.get("pod_roll_rate", 0)),
			"q_ship": bool(data.get("q_ship", false)),
			"detailed": _detailed_damage(data, str(path)),
		})
	g.ship_catalog.sort_custom(func(a, b) -> bool:
		if str(a["navy"]) != str(b["navy"]):
			return str(a["navy"]) < str(b["navy"])
		return str(a["name"]) < str(b["name"])
	)


# True when a class will use the book damage model (penetration, sidewalls, SI): its hit location
# table has the full-width rows the depth paths need, it has a scale, and it has a sidewall track.
func _detailed_damage(data: Dictionary, path: String) -> bool:
	var probe := {"id": path.get_file().replace("_pilot.json", ""), "data": data}
	probe["hit_grid"] = g._load_hit_grid_object(data)
	return g.DamageResolverType.uses_book_model(probe)


func _collect_pilot_files(dir: String, out: Array) -> void:
	var da := DirAccess.open(dir)
	if da == null:
		return
	da.list_dir_begin()
	var entry := da.get_next()
	while entry != "":
		if not entry.begins_with("."):
			var full := dir.path_join(entry)
			if da.current_is_dir():
				_collect_pilot_files(full, out)
			elif entry.ends_with("_pilot.json"):
				out.append(full)
		entry = da.get_next()
	da.list_dir_end()


# The same class can be deployed several times (or on both sides). Each ship needs its own id and
# name, because orders, contacts and missiles are matched by them.
func _make_names_unique() -> void:
	var used_ids := {}
	var used_names := {}
	for s in g.fleet:
		var base_id := str(s["id"])
		var base_name := str(s["name"])
		# Damage tables look ships up by class, so keep the class even when the id gets a suffix.
		if not (s["data"] as Dictionary).has("class_id"):
			s["data"]["class_id"] = base_id
		var n := 1
		while used_ids.has(str(s["id"])) or used_names.has(str(s["name"])):
			n += 1
			s["id"] = "%s_%d" % [base_id, n]
			s["name"] = "%s %s" % [base_name, _roman(n)]
		used_ids[str(s["id"])] = true
		used_names[str(s["name"])] = true


func _roman(n: int) -> String:
	var numerals := [[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]
	var out := ""
	var left := n
	for pair in numerals:
		while left >= int(pair[0]):
			out += str(pair[1])
			left -= int(pair[0])
	return out


func _remember_deploy() -> void:
	if g.campaign == null:
		return
	g.campaign.data["deploy"] = g.deploy.duplicate(true)
	g.campaign.save()


# Reads the saved choice. Saves from before Build 46 used one slot per ship ("player", "apollo",
# "ai"); those become a two-ship friendly side and a one-ship enemy side.
func _restore_deploy() -> void:
	if g.campaign == null or not g.campaign.data.has("deploy"):
		return
	var saved: Dictionary = g.campaign.data["deploy"]
	var sides := {"friendly": [], "hostile": []}
	if saved.has("friendly") or saved.has("hostile"):
		for side in sides.keys():
			for path in saved.get(side, []):
				sides[side].append(str(path))
	else:
		for slot in ["player", "apollo"]:
			if saved.has(slot):
				sides["friendly"].append(str(saved[slot]))
		if saved.has("ai"):
			sides["hostile"].append(str(saved["ai"]))
	for side in sides.keys():
		var kept: Array = []
		for p_item in (sides[side] as Array):
			var ps := str(p_item)
			if g._is_safe_data_path(ps, "_pilot.json") and FileAccess.file_exists(ps):
				kept.append(ps)
		if not kept.is_empty():
			g.deploy[side] = kept.slice(0, g.MAX_SHIPS_PER_SIDE)
	g.deploy["range"] = clampf(float(saved.get("range", g.DEFAULT_START_RANGE)), DEPLOY_RANGE_MIN, DEPLOY_RANGE_MAX)
	g.deploy["formation"] = str(saved.get("formation", "none"))
	g.deploy["formation_spacing"] = clampf(float(saved.get("formation_spacing", g.FORMATION_DEFAULT_SPACING)), 2.0, 40.0)
	var saved_stakes := str(saved.get("stakes", "ordinary"))
	g.deploy["stakes"] = saved_stakes if saved_stakes in ["ordinary", "must_hold"] else "ordinary"


func _catalog_index(path_or_id: String) -> int:
	if g.ship_catalog.is_empty():
		_load_ship_catalog()
	var q := path_or_id.strip_edges().to_lower()
	for i in range(g.ship_catalog.size()):
		var entry: Dictionary = g.ship_catalog[i]
		var p := str(entry["path"])
		if p == path_or_id or p.to_lower() == q:
			return i
		var stem := p.get_file().trim_suffix("_pilot.json").to_lower()
		if stem == q or str(entry.get("name", "")).to_lower() == q:
			return i
	return -1


func _resolve_ship_path(path_or_id: String) -> String:
	if path_or_id.begins_with("custom:"):
		return path_or_id
	if g.strategic_state != null and g.strategic_state.custom_designs.has(path_or_id):
		return "custom:" + path_or_id
	var idx := _catalog_index(path_or_id)
	if idx >= 0 and idx < g.ship_catalog.size():
		return str(g.ship_catalog[idx]["path"])
	if g.ShipDesignerType.BOOK_CLASS_PILOT_PATHS.has(path_or_id):
		return str(g.ShipDesignerType.BOOK_CLASS_PILOT_PATHS[path_or_id])
	return path_or_id


func _on_deploy_pressed() -> void:
	if g.deploy_popup == null:
		_build_deploy_popup()
	for side in g.deploy_options.keys():
		var chosen: Array = g.deploy.get(side, [])
		var options: Array = g.deploy_options[side]
		for i in range(options.size()):
			var option: OptionButton = options[i]
			# Item 0 is "none"; catalog entry k is item k + 1.
			option.select(_catalog_index(str(chosen[i])) + 1 if i < chosen.size() else 0)
	g.deploy_range_spin.set_value_no_signal(float(g.deploy.get("range", g.DEFAULT_START_RANGE)))
	var saved_form = str(g.deploy.get("formation", "none"))
	for i in range(g.FORMATION_TYPES.size()):
		if str(g.FORMATION_TYPES[i][0]) == saved_form:
			g.deploy_formation_option.select(i)
	g.deploy_formation_spacing.set_value_no_signal(float(g.deploy.get("formation_spacing", g.FORMATION_DEFAULT_SPACING)))
	if g.deploy_stakes_option != null:
		g.deploy_stakes_option.select(1 if str(g.deploy.get("stakes", "ordinary")) == "must_hold" else 0)
	_refresh_scenario_picker()
	_refresh_deploy_info()
	g.deploy_popup.visible = true
	g.move_child(g.deploy_popup, g.get_child_count() - 1)


func _build_deploy_popup() -> void:
	if g.ship_catalog.is_empty():
		_load_ship_catalog()
	# Build 325 (Pass C): Unified Frontier CIC glassmorphic full-screen overlay with subtle starfield & grid.
	var overlay := Control.new()
	overlay.name = "DeployOverlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.visible = false
	_ensure_deploy_backdrop_assets()
	overlay.draw.connect(func() -> void:
		var sz: Vector2 = overlay.size
		if sz.x < 10.0 or sz.y < 10.0:
			return
		var bg_c: Color = CicThemeType.token("bg_space")
		overlay.draw_rect(Rect2(Vector2.ZERO, sz), bg_c, true)
		if _deploy_neb_a != null:
			overlay.draw_texture_rect(_deploy_neb_a, Rect2(-sz.x * 0.10, -sz.y * 0.12, sz.x * 0.72, sz.y * 0.76), false)
		if _deploy_neb_b != null:
			overlay.draw_texture_rect(_deploy_neb_b, Rect2(sz.x * 0.42, sz.y * 0.34, sz.x * 0.68, sz.y * 0.74), false)
		# Whisper-faint (3-4%) Cartesian + polar CIC grid
		var grid_c := Color(0.455, 0.898, 0.835, 0.032)
		var step_g: float = 64.0
		var gx: float = step_g * 0.5
		while gx < sz.x:
			overlay.draw_line(Vector2(gx, 0.0), Vector2(gx, sz.y), grid_c, 1.0)
			gx += step_g
		var gy: float = step_g * 0.5
		while gy < sz.y:
			overlay.draw_line(Vector2(0.0, gy), Vector2(sz.x, gy), grid_c, 1.0)
			gy += step_g
		var ctr := sz * 0.5
		var ring_c := Color(0.455, 0.898, 0.835, 0.042)
		for rr in [180.0, 340.0, 520.0, 720.0]:
			overlay.draw_arc(ctr, rr, 0.0, TAU, 96, ring_c, 1.0, true)
		for st_raw in _deploy_stars:
			var sd: Dictionary = st_raw
			overlay.draw_circle(Vector2(float(sd["fx"]) * sz.x, float(sd["fy"]) * sz.y), float(sd["r"]), Color(0.82, 0.92, 0.96, float(sd["a"])))
	)
	g.deploy_popup = overlay

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(center)

	var vp_sz: Vector2 = g.get_viewport_rect().size
	var is_compact_vp: bool = (vp_sz.y > 0.0 and vp_sz.y <= 760.0)
	var box_w: float = clampf(vp_sz.x - 64.0, 920.0, 1040.0) if vp_sz.x > 0.0 else 1040.0
	var list_h: float = minf(float(g.DEPLOY_LIST_HEIGHT), 186.0) if is_compact_vp else float(g.DEPLOY_LIST_HEIGHT)
	var col_w: float = (box_w - 22.0) * 0.5

	var panel := MilspecPanelType.new(false, true, 18.0, 14.0)
	panel.bracket_length = 8.0
	var deploy_theme := Theme.new()
	CicThemeType.apply_cic_theme_styles(deploy_theme)
	panel.theme = deploy_theme
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(box_w, 0.0)
	box.add_theme_constant_override("separation", 7 if is_compact_vp else 10)
	panel.add_child(box)
	var title := Label.new()
	title.text = "DEPLOYMENT // TACTICAL ORDER OF BATTLE"
	title.add_theme_font_size_override("font_size", 18 if is_compact_vp else 20)
	title.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
	CicThemeType.apply_bold(title)
	box.add_child(title)
	# Build 100: Scenario pick list + Scenario Editor button right at the top of pre-battle deployment.
	var scen_row := HBoxContainer.new()
	scen_row.add_theme_constant_override("separation", 8)
	var scen_lbl := Label.new()
	scen_lbl.text = "Scenario:"
	scen_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	CicThemeType.apply_bold(scen_lbl)
	scen_row.add_child(scen_lbl)
	g.deploy_scenario_option = OptionButton.new()
	g.deploy_scenario_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.deploy_scenario_option.item_selected.connect(_on_deploy_scenario_selected)
	scen_row.add_child(g.deploy_scenario_option)
	var edit_scen_btn := Button.new()
	edit_scen_btn.text = "Scenario Editor..."
	edit_scen_btn.tooltip_text = "Open the visual Scenario Editor to draw custom deployment zones, place terrain/traders/minefields, set objectives, and save new scenarios."
	edit_scen_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", false))
	edit_scen_btn.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", false))
	edit_scen_btn.pressed.connect(func() -> void:
		if g.scenario_editor != null:
			g.scenario_editor.open(g.selected_scenario)
	)
	scen_row.add_child(edit_scen_btn)
	g.deploy_scenario_del_btn = Button.new()
	g.deploy_scenario_del_btn.text = "Delete"
	g.deploy_scenario_del_btn.tooltip_text = "Delete the selected custom scenario (built-in scenarios cannot be deleted)."
	g.deploy_scenario_del_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", false))
	g.deploy_scenario_del_btn.add_theme_color_override("font_color", CicThemeType.token("alert"))
	g.deploy_scenario_del_btn.pressed.connect(func() -> void:
		if g.selected_scenario.is_empty() or bool(g.selected_scenario.get("builtin", false)):
			return
		if g.ScenarioDataType.delete_user_scenario(str(g.selected_scenario.get("id", ""))):
			g._log("[color=orange]Deleted custom scenario: %s.[/color]" % str(g.selected_scenario.get("name", "")))
			g.selected_scenario = {}
			_refresh_scenario_picker()
	)
	scen_row.add_child(g.deploy_scenario_del_btn)
	box.add_child(scen_row)
	var desc_frame := PanelContainer.new()
	var desc_sb: StyleBoxFlat = CicThemeType.make_panel_style(true, false, 12.0, 7.0)
	desc_sb.border_color = CicThemeType.token("border_main")
	desc_sb.border_width_left = 3
	desc_frame.add_theme_stylebox_override("panel", desc_sb)
	g.deploy_scenario_desc = Label.new()
	g.deploy_scenario_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g.deploy_scenario_desc.custom_minimum_size = Vector2(box_w - 28.0, 0.0)
	g.deploy_scenario_desc.add_theme_font_size_override("font_size", 14 if is_compact_vp else 15)
	g.deploy_scenario_desc.add_theme_constant_override("line_spacing", 3)
	g.deploy_scenario_desc.add_theme_color_override("font_color", CicThemeType.token("text_main"))
	desc_frame.add_child(g.deploy_scenario_desc)
	box.add_child(desc_frame)
	g.deploy_override_fleets_check = CheckBox.new()
	g.deploy_override_fleets_check.text = "Override scenario fleets (let me customize ships for both sides)"
	g.deploy_override_fleets_check.tooltip_text = "Unchecked: uses the scenario's pre-defined curated fleets. Check this box to freely swap or add ships on either side."
	g.deploy_override_fleets_check.toggled.connect(func(_on: bool) -> void: _apply_scenario_fleet_lock())
	box.add_child(g.deploy_override_fleets_check)
	g.deploy_side_tools = {}
	_refresh_scenario_picker()
	# Build 410: One column per side, zero-scrollbar CicPagedList pagination for all fleet slots.
	var sides_row := HBoxContainer.new()
	sides_row.add_theme_constant_override("separation", 18)
	box.add_child(sides_row)
	g.deploy_options = {}
	_deploy_previews = {}
	_deploy_preview_slot = {"friendly": 0, "hostile": 0}
	var slots_per_page: int = 6 if is_compact_vp else 8
	for side_entry in DEPLOY_SIDES:
		var side := str(side_entry[0])
		var side_color: Color = CicThemeType.token("alert") if side == "hostile" else CicThemeType.token("accent_primary")
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 4)
		sides_row.add_child(column)
		var hdr_row := HBoxContainer.new()
		hdr_row.add_theme_constant_override("separation", 6)
		column.add_child(hdr_row)
		var heading := Label.new()
		heading.text = "%s (up to %d)" % [str(side_entry[1]).to_upper(), g.MAX_SHIPS_PER_SIDE]
		heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heading.add_theme_color_override("font_color", side_color)
		CicThemeType.apply_bold(heading)
		hdr_row.add_child(heading)
		var paged := CicPagedListType.new(slots_per_page, 1, 4)
		paged.custom_minimum_size = Vector2(col_w, list_h)
		paged.attach_pager_to(hdr_row)
		column.add_child(paged)
		var options: Array = []
		for i in range(g.MAX_SHIPS_PER_SIDE):
			var row_hb := HBoxContainer.new()
			row_hb.add_theme_constant_override("separation", 8)
			paged.content_box.add_child(row_hb)
			var label := Label.new()
			label.text = "%d%s" % [i + 1, " flag" if side == "friendly" and i == 0 else ""]
			label.custom_minimum_size = Vector2(36, 0)
			label.add_theme_color_override("font_color", side_color)
			row_hb.add_child(label)
			var option := OptionButton.new()
			option.custom_minimum_size = Vector2(col_w - 50.0, 0.0)
			option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			option.fit_to_longest_item = false
			option.clip_text = true
			option.add_item("— none —")
			for ship_entry in g.ship_catalog:
				var pod_tag: String = "  %dpod" % int(ship_entry.get("pods_max", 0)) if bool(ship_entry.get("pod_layer", false)) else ""
				option.add_item("%s  %s %s  %dt%s %dh %dp  %s" % [ship_entry["navy"], ship_entry["name"], ship_entry["type"], int(ship_entry["launchers"]), pod_tag, int(ship_entry["hull"]), int(ship_entry["points"]), "detailed" if bool(ship_entry["detailed"]) else "simple"])
			option.tooltip_text = "Navy, class, type, missile tubes (t), hull boxes (h), points (p), damage model."
			var side_key: String = side
			var slot_idx: int = i
			option.item_selected.connect(func(sel_index: int) -> void:
				if sel_index > 0:
					_deploy_preview_slot[side_key] = slot_idx
				_refresh_deploy_info()
			)
			row_hb.add_child(option)
			options.append(option)
		paged.sync_pages()
		g.deploy_options[side] = options
		# Quick fill: copy slot 1 into every empty slot, or clear the side.
		var tools := HBoxContainer.new()
		tools.add_theme_constant_override("separation", 6)
		var fill12 := Button.new()
		fill12.text = "Fill 12"
		fill12.tooltip_text = "Copy slot 1 into the first 12 slots on this side."
		fill12.pressed.connect(func() -> void:
			var first: OptionButton = g.deploy_options[side][0]
			var opts: Array = g.deploy_options[side]
			for idx in range(mini(12, opts.size())):
				if (opts[idx] as OptionButton).selected == 0:
					(opts[idx] as OptionButton).select(first.selected)
			_refresh_deploy_info()
		)
		tools.add_child(fill12)
		var fill24 := Button.new()
		fill24.text = "Fill 24"
		fill24.tooltip_text = "Build 140: Copy slot 1 into the first 24 slots (Titanic Wall of Battle)."
		fill24.pressed.connect(func() -> void:
			var first: OptionButton = g.deploy_options[side][0]
			var opts: Array = g.deploy_options[side]
			for idx in range(mini(24, opts.size())):
				if (opts[idx] as OptionButton).selected == 0:
					(opts[idx] as OptionButton).select(first.selected)
			_refresh_deploy_info()
		)
		tools.add_child(fill24)
		var fill := Button.new()
		fill.text = "Fill All (%d)" % g.MAX_SHIPS_PER_SIDE
		fill.tooltip_text = "Put the ship in slot 1 into every empty slot on this side."
		fill.pressed.connect(func() -> void:
			var first: OptionButton = g.deploy_options[side][0]
			for o in g.deploy_options[side]:
				if (o as OptionButton).selected == 0:
					(o as OptionButton).select(first.selected)
			_refresh_deploy_info()
		)
		tools.add_child(fill)
		var clear := Button.new()
		clear.text = "Clear"
		clear.pressed.connect(func() -> void:
			for o in g.deploy_options[side]:
				(o as OptionButton).select(0)
			_refresh_deploy_info()
		)
		tools.add_child(clear)
		g.deploy_side_tools[side] = [fill12, fill24, fill, clear]
		column.add_child(tools)
	var preview_row := HBoxContainer.new()
	preview_row.add_theme_constant_override("separation", 18)
	box.add_child(preview_row)
	for p_side_entry in DEPLOY_SIDES:
		var p_side: String = str(p_side_entry[0])
		var prev := ShipPlatePreviewType.new()
		prev.custom_minimum_size = Vector2(490.0, 108.0)
		prev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		preview_row.add_child(prev)
		_deploy_previews[p_side] = prev
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	var range_label := Label.new()
	range_label.text = "Starting distance"
	grid.add_child(range_label)
	g.deploy_range_spin = SpinBox.new()
	g.deploy_range_spin.min_value = DEPLOY_RANGE_MIN
	g.deploy_range_spin.max_value = DEPLOY_RANGE_MAX
	g.deploy_range_spin.step = 10.0
	g.deploy_range_spin.suffix = " hexes"
	g.deploy_range_spin.tooltip_text = "Hexes between the two sides at the start. 200 is the old default; under 100 a ship at ease risks a surprise attack."
	g.deploy_range_spin.value_changed.connect(func(_v: float) -> void: _refresh_deploy_info())
	grid.add_child(g.deploy_range_spin)
	var form_label := Label.new()
	form_label.text = "Starting formation"
	grid.add_child(form_label)
	var form_row := HBoxContainer.new()
	form_row.add_theme_constant_override("separation", 8)
	g.deploy_formation_option = OptionButton.new()
	for entry in g.FORMATION_TYPES:
		g.deploy_formation_option.add_item(str(entry[1]))
	g.deploy_formation_option.tooltip_text = "Your ships start already in this formation round the flagship (needs 2+ friendly ships)."
	form_row.add_child(g.deploy_formation_option)
	g.deploy_formation_spacing = SpinBox.new()
	g.deploy_formation_spacing.min_value = 2.0
	g.deploy_formation_spacing.max_value = 40.0
	g.deploy_formation_spacing.step = 1.0
	g.deploy_formation_spacing.suffix = " hx apart"
	g.deploy_formation_spacing.custom_minimum_size = Vector2(118.0, 0.0)
	g.deploy_formation_spacing.value = g.FORMATION_DEFAULT_SPACING
	form_row.add_child(g.deploy_formation_spacing)
	grid.add_child(form_row)
	var stakes_label := Label.new()
	stakes_label.text = "Battle stakes"
	grid.add_child(stakes_label)
	g.deploy_stakes_option = OptionButton.new()
	g.deploy_stakes_option.add_item("Ordinary — officers value crew lives")
	g.deploy_stakes_option.add_item("Must hold — defend at all costs (striking is rare)")
	g.deploy_stakes_option.tooltip_text = "Ordinary: defeated officers strike to save their people (except Hard-liners & Glory-seekers).\nMust hold: homeworld or vital defense; striking is rare for everyone."
	grid.add_child(g.deploy_stakes_option)
	g.deploy_info = RichTextLabel.new()
	g.deploy_info.bbcode_enabled = true
	g.deploy_info.fit_content = true
	g.deploy_info.scroll_active = false
	g.deploy_info.custom_minimum_size = Vector2(box_w - 20.0, 0.0)
	g.deploy_info.add_theme_font_size_override("normal_font_size", 13 if is_compact_vp else 14)
	g.deploy_info.add_theme_font_size_override("bold_font_size", 13 if is_compact_vp else 14)
	box.add_child(g.deploy_info)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 8)
	var cancel := Button.new()
	cancel.text = "Keep current battle"
	cancel.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", false))
	cancel.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", false))
	cancel.pressed.connect(func() -> void: g.deploy_popup.hide())
	buttons.add_child(cancel)
	g.deploy_go_button = Button.new()
	g.deploy_go_button.text = "Deploy →"
	g.deploy_go_button.custom_minimum_size = Vector2(128.0, 32.0)
	g.deploy_go_button.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
	g.deploy_go_button.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", true))
	g.deploy_go_button.add_theme_color_override("font_color", CicThemeType.token("good"))
	CicThemeType.apply_bold(g.deploy_go_button)
	g.deploy_go_button.pressed.connect(g.strategic_bridge_ops._on_deploy_confirmed)
	buttons.add_child(g.deploy_go_button)
	box.add_child(buttons)
	g.add_child(g.deploy_popup)


func _ensure_deploy_backdrop_assets() -> void:
	if _deploy_stars.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 19051224
		for _i in range(96):
			_deploy_stars.append({
				"fx": rng.randf(),
				"fy": rng.randf(),
				"r": rng.randf_range(0.7, 1.8),
				"a": rng.randf_range(0.14, 0.52),
			})
	if _deploy_neb_a == null:
		var ga := Gradient.new()
		ga.set_color(0, Color(0.14, 0.42, 0.46, 0.14))
		ga.set_color(1, Color(0.02, 0.05, 0.08, 0.0))
		ga.add_point(0.45, Color(0.08, 0.24, 0.28, 0.07))
		_deploy_neb_a = GradientTexture2D.new()
		_deploy_neb_a.gradient = ga
		_deploy_neb_a.fill = GradientTexture2D.FILL_RADIAL
		_deploy_neb_a.fill_from = Vector2(0.5, 0.5)
		_deploy_neb_a.fill_to = Vector2(0.98, 0.5)
		_deploy_neb_a.width = 160
		_deploy_neb_a.height = 160
	if _deploy_neb_b == null:
		var gb := Gradient.new()
		gb.set_color(0, Color(0.48, 0.30, 0.12, 0.09))
		gb.set_color(1, Color(0.02, 0.05, 0.08, 0.0))
		gb.add_point(0.45, Color(0.24, 0.16, 0.08, 0.04))
		_deploy_neb_b = GradientTexture2D.new()
		_deploy_neb_b.gradient = gb
		_deploy_neb_b.fill = GradientTexture2D.FILL_RADIAL
		_deploy_neb_b.fill_from = Vector2(0.5, 0.5)
		_deploy_neb_b.fill_to = Vector2(0.98, 0.5)
		_deploy_neb_b.width = 160
		_deploy_neb_b.height = 160


# Catalog paths currently picked for one side, skipping "none" rows.
func _deploy_choice(side: String) -> Array:
	var out: Array = []
	for option in g.deploy_options.get(side, []):
		var index: int = (option as OptionButton).selected - 1
		if index >= 0 and index < g.ship_catalog.size():
			out.append(str(g.ship_catalog[index]["path"]))
	return out


func _deploy_points(paths: Array) -> int:
	var total := 0
	for path in paths:
		var index := _catalog_index(str(path))
		if index >= 0:
			total += int(g.ship_catalog[index]["points"])
	return total


func _refresh_deploy_info() -> void:
	if g.deploy_info == null or g.ship_catalog.is_empty():
		return
	var ours := _deploy_choice("friendly")
	var theirs := _deploy_choice("hostile")
	var friendly_points := _deploy_points(ours)
	var enemy_points := _deploy_points(theirs)
	var ratio := float(friendly_points) / maxf(1.0, float(enemy_points))
	var balance := "even"
	if ratio >= 1.5:
		balance = "[color=#80ff99]you are much stronger[/color]"
	elif ratio >= 1.15:
		balance = "[color=#80ff99]you have the edge[/color]"
	elif ratio <= 0.67:
		balance = "[color=#ff8070]the enemy is much stronger[/color]"
	elif ratio <= 0.87:
		balance = "[color=#ffaa55]the enemy has the edge[/color]"
	var crossing = float(g.deploy_range_spin.value) / g.MISSILE_SPEED
	var ready_to_go := not ours.is_empty() and not theirs.is_empty()
	g.deploy_go_button.disabled = not ready_to_go
	var warning := "" if ready_to_go else "[color=#ff8070]Pick at least one ship for each side.[/color]\n"
	g.deploy_info.text = "%s%d vs %d ships.   Points: friendly [b]%d[/b] vs enemy [b]%d[/b] (%s).   A missile crosses %d hexes in about %.0f s.\n[color=gray]Each friendly ship keeps its own officers, traits and drydock list in the campaign (a second ship of a class gets its own record). Deploying restarts the battle.[/color]" % [
		warning, ours.size(), theirs.size(), friendly_points, enemy_points, balance, int(g.deploy_range_spin.value), crossing]
	_update_deploy_previews()


static func _navy_to_art_faction(navy_str: String) -> String:
	var n := navy_str.strip_edges().to_lower()
	if n.find("rmn") >= 0 or n.find("manticore") >= 0:
		return "manticore"
	if n.find("prh") >= 0 or n.find("haven") >= 0 or n.find("rhn") >= 0:
		return "haven"
	if n.find("ian") >= 0 or n.find("andermani") >= 0:
		return "andermani"
	if n.find("sc") == 0 or n.find("silesia") >= 0:
		return "silesia"
	if n.find("gsn") >= 0 or n.find("grayson") >= 0:
		return "grayson"
	if n.find("sln") >= 0 or n.find("solarian") >= 0:
		return "solarian"
	if n.find("pir") >= 0 or n.find("corsair") >= 0:
		return "pirates"
	if n.find("q") >= 0 or n.find("merch") >= 0 or n.find("merc") >= 0:
		return "manticore"
	return "manticore"


func _update_deploy_previews() -> void:
	if _deploy_previews.is_empty():
		return
	for side_entry in DEPLOY_SIDES:
		var side: String = str(side_entry[0])
		if not _deploy_previews.has(side):
			continue
		var prev: ShipPlatePreviewType = _deploy_previews[side]
		var opts: Array = g.deploy_options.get(side, [])
		var pick_cat_idx: int = -1
		var pref_slot: int = clampi(int(_deploy_preview_slot.get(side, 0)), 0, maxi(0, opts.size() - 1))
		if pref_slot < opts.size():
			var sel_i: int = (opts[pref_slot] as OptionButton).selected - 1
			if sel_i >= 0 and sel_i < g.ship_catalog.size():
				pick_cat_idx = sel_i
		if pick_cat_idx < 0:
			for o in opts:
				var idx_o: int = (o as OptionButton).selected - 1
				if idx_o >= 0 and idx_o < g.ship_catalog.size():
					pick_cat_idx = idx_o
					break
		var accent: Color = Color(1.0, 0.45, 0.38) if side == "hostile" else Color(0.35, 0.88, 1.0)
		var side_lbl: String = "Enemy Preview" if side == "hostile" else "Friendly Preview"
		if pick_cat_idx < 0:
			var blank_fac: String = "haven" if side == "hostile" else "manticore"
			prev.configure(blank_fac, "cruiser", "", "No Ship Selected (%s)" % side_lbl, "Pick a hull above", accent, false, false, false)
			continue
		var entry: Dictionary = g.ship_catalog[pick_cat_idx]
		var p_str: String = str(entry.get("path", ""))
		var cls_id: String = p_str.get_file().trim_suffix("_pilot.json").to_lower()
		var type_s: String = str(entry.get("type", "CL"))
		var navy_s: String = str(entry.get("navy", ""))
		var cname: String = str(entry.get("name", "Warship"))
		var fac: String = _navy_to_art_faction(navy_s)
		var is_pod: bool = bool(entry.get("pod_layer", false))
		var type_u: String = type_s.to_upper()
		var cname_l: String = cname.to_lower()
		var is_clac: bool = (type_u == "CLAC" or cname_l.find("minotaur") >= 0 or cname_l.find("clac") >= 0 or cls_id.find("clac") >= 0)
		var is_lac: bool = (type_u == "LAC" or cls_id.ends_with("_lac"))
		var title_str: String = "%s %s (%s)" % [navy_s, cname, type_s]
		var sub_str: String = "%dt  %dh  %d pts" % [int(entry.get("launchers", 0)), int(entry.get("hull", 0)), int(entry.get("points", 0))]
		prev.configure(fac, type_s, cls_id, title_str, sub_str, accent, is_pod, is_clac, is_lac)


# Starting formation chosen on the deployment screen: the friendly ships start already on station
# around the flagship (which stays at the start point), so nobody has to move to form up.
func _deploy_start_formation() -> void:
	var type = str(g.deploy.get("formation", "none"))
	var spacing = float(g.deploy.get("formation_spacing", g.FORMATION_DEFAULT_SPACING))
	if type == "none" or g.friendlies.size() < 2:
		return
	var flag = g._flagship()
	var others: Array = g.friendlies.filter(func(s) -> bool: return str(s["id"]) != str(flag["id"]))
	var ordered: Array = [flag] + others
	var offsets = g.FormationPlannerType.slot_offsets(type, ordered.size(), spacing)
	var origin = Vector2(flag["pos"])
	for k in range(ordered.size()):
		ordered[k]["pos"] = origin + (offsets[k] as Vector2).rotated(float(flag["facing"]))
	g._form_up(g.friendlies, type, spacing, true)
	for s in g.friendlies:
		s["formation_settled"] = true
	if g.formation_spacing_spin != null:
		g.formation_spacing_spin.set_value_no_signal(spacing)
	g._log("[color=#9fd8ff]Starting formation: %s, %d hexes apart, led by %s.[/color]" % [g._formation_name(type).to_lower(), int(spacing), flag["name"]])


func _refresh_scenario_picker() -> void:
	if g.deploy_scenario_option == null:
		return
	var keep_id = str(g.selected_scenario.get("id", ""))
	g.deploy_scenario_option.clear()
	g.deploy_scenario_option.add_item("Custom Skirmish (No Scenario — standard battle)")
	var all_sc = g.ScenarioDataType.load_all_scenarios()
	var pick_idx := 0
	for i in range(all_sc.size()):
		var sc: Dictionary = all_sc[i]
		var tag := "[Set-Piece] " if bool(sc.get("builtin", false)) else "[Custom] "
		g.deploy_scenario_option.add_item(tag + str(sc.get("name", "Scenario")))
		if str(sc.get("id", "")) == keep_id:
			pick_idx = i + 1
	g.deploy_scenario_option.select(pick_idx)
	_on_deploy_scenario_selected(pick_idx)


func _on_deploy_scenario_selected(idx: int) -> void:
	if idx <= 0:
		g.selected_scenario = {}
		if g.deploy_scenario_del_btn != null:
			g.deploy_scenario_del_btn.disabled = true
		if g.deploy_override_fleets_check != null:
			g.deploy_override_fleets_check.visible = false
		if g.deploy_scenario_desc != null:
			g.deploy_scenario_desc.text = "Standard open-space engagement with your chosen fleets and starting range."
		_apply_scenario_fleet_lock()
		return
	var all_sc = g.ScenarioDataType.load_all_scenarios()
	if idx - 1 < all_sc.size():
		g.selected_scenario = (all_sc[idx - 1] as Dictionary).duplicate(true)
		if g.deploy_scenario_del_btn != null:
			g.deploy_scenario_del_btn.disabled = bool(g.selected_scenario.get("builtin", false))
		if g.deploy_stakes_option != null:
			g.deploy_stakes_option.select(1 if str(g.selected_scenario.get("stakes", "ordinary")) == "must_hold" else 0)
		if g.deploy_scenario_desc != null:
			var prim: Dictionary = g.selected_scenario.get("primary_objective", {})
			g.deploy_scenario_desc.text = "%s  |  Primary: %s" % [str(g.selected_scenario.get("description", "")), str(prim.get("label", g.ScenarioDataType.objective_label(str(prim.get("kind", "defeat_enemies")))))]
		# Build 102: populate scenario's pre-defined fleets into slot pickers and default to locked (player can override).
		var has_preset = not (g.selected_scenario.get("friendly_fleet", []) as Array).is_empty() or not (g.selected_scenario.get("hostile_fleet", []) as Array).is_empty()
		if g.deploy_override_fleets_check != null:
			g.deploy_override_fleets_check.visible = has_preset
			g.deploy_override_fleets_check.set_pressed_no_signal(false)
		_populate_scenario_fleets_into_pickers()
		_apply_scenario_fleet_lock()
		_refresh_deploy_info()


func _populate_scenario_fleets_into_pickers() -> void:
	if g.selected_scenario.is_empty():
		return
	for side_k in ["friendly", "hostile"]:
		var saved_f: Array = g.selected_scenario.get(side_k + "_fleet", [])
		if not saved_f.is_empty() and g.deploy_options.has(side_k):
			var opts: Array = g.deploy_options[side_k]
			for i in range(opts.size()):
				var idx_c := _catalog_index(str(saved_f[i])) if i < saved_f.size() else -1
				(opts[i] as OptionButton).select(idx_c + 1 if idx_c >= 0 else 0)


func _apply_scenario_fleet_lock() -> void:
	var has_preset = not g.selected_scenario.is_empty() and (not (g.selected_scenario.get("friendly_fleet", []) as Array).is_empty() or not (g.selected_scenario.get("hostile_fleet", []) as Array).is_empty())
	var override_on = g.deploy_override_fleets_check == null or g.deploy_override_fleets_check.button_pressed
	var locked = has_preset and not override_on
	if locked:
		_populate_scenario_fleets_into_pickers()
	for side_k in g.deploy_options.keys():
		for opt in g.deploy_options[side_k]:
			(opt as OptionButton).disabled = locked
		for btn in g.deploy_side_tools.get(side_k, []):
			(btn as Button).disabled = locked
	_refresh_deploy_info()


func _resolve_fleet_list(raw_list: Array) -> Array:
	var out: Array = []
	for entry in raw_list:
		var p := _resolve_ship_path(str(entry))
		if p.begins_with("custom:") or FileAccess.file_exists(p):
			out.append(p)
	return out


