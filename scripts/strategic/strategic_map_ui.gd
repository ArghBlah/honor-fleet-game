# Build 108 (Slice 1): Interactive 2D Vector Galaxy Map & Strategic Command HUD.
# Renders the 30-system Honorverse star map, wormhole junction, hyper-lanes, shipyards,
# moving task forces, multi-hop route plotting, pausable real-time clock, and the
# Command Battle vs. Auto-Resolve encounter bridge.
class_name StrategicMapUI
extends Control

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")

signal command_battle_requested(encounter: Dictionary)
signal main_menu_requested()
signal quick_tactical_requested()

var state: StrategicStateType
var cam_world := Vector2.ZERO
var map_zoom := 1.0
var drag_panning := false
var drag_start_mouse := Vector2.ZERO
var drag_start_cam := Vector2.ZERO
var hover_sys_id := ""
var selected_sys_id := ""
var selected_fleet_id := ""
var sim_paused := true
var sim_speed := 1.0          # 1x = 1.5 game days / real second
var anim_t := 0.0
var star_dots: Array = []

# HUD Nodes
var empire_lbl: Label
var date_lbl: Label
var treasury_lbl: Label
var stocks_lbl: Label
var approval_lbl: Label
var speed_btns: Dictionary = {}
var fleet_list_box: VBoxContainer
var inspector_title: Label
var inspector_body: RichTextLabel
var cancel_route_btn: Button
var log_box: RichTextLabel
var encounter_panel: PanelContainer
var encounter_body: RichTextLabel
var encounter_cmd_btn: Button
var encounter_auto_btn: Button
var status_toast_lbl: Label
var toast_timer := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var sr := RandomNumberGenerator.new()
	sr.seed = 421905
	for _i in range(180):
		star_dots.append({
			"pos": Vector2(sr.randf_range(-900.0, 900.0), sr.randf_range(-560.0, 560.0)),
			"r": sr.randf_range(0.8, 1.9),
			"a": sr.randf_range(0.12, 0.45),
		})


func _ready() -> void:
	_build_hud()
	visible = false


func bind_state(st: StrategicStateType) -> void:
	state = st
	sim_paused = true
	sim_speed = 1.0
	selected_sys_id = ""
	selected_fleet_id = ""
	_center_on_capital()
	_refresh_all()
	queue_redraw()


func _center_on_capital() -> void:
	if state == null:
		return
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		if str(s["owner"]) == state.player_faction and bool(s["shipyard"]):
			cam_world = Vector2(s["pos"])
			selected_sys_id = str(sid)
			return
	cam_world = Vector2.ZERO


func _panel_style(bg: Color = Color(0.04, 0.06, 0.10, 0.90), border: Color = Color(0.24, 0.46, 0.65, 0.72)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	return sb


func _build_hud() -> void:
	# Top strategic bar
	var top_bar := PanelContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_left = 10.0
	top_bar.offset_right = -10.0
	top_bar.offset_top = 8.0
	top_bar.offset_bottom = 54.0
	top_bar.add_theme_stylebox_override("panel", _panel_style(Color(0.03, 0.05, 0.09, 0.94), Color(0.28, 0.56, 0.78, 0.8)))
	add_child(top_bar)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 14)
	top_bar.add_child(top_row)

	empire_lbl = Label.new()
	empire_lbl.text = "STAR KINGDOM OF MANTICORE"
	empire_lbl.add_theme_font_size_override("font_size", 15)
	top_row.add_child(empire_lbl)

	treasury_lbl = Label.new()
	treasury_lbl.add_theme_color_override("font_color", Color(0.95, 0.85, 0.45))
	top_row.add_child(treasury_lbl)

	stocks_lbl = Label.new()
	stocks_lbl.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	top_row.add_child(stocks_lbl)

	approval_lbl = Label.new()
	top_row.add_child(approval_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)

	# Upcoming Bureau tabs preview (Slices 2-5)
	for b_spec in [
		["BuPers", "Bureau of Personnel — Officer & Crew Roster (Slice 2 · Build 109)"],
		["BuShips", "Bureau of Ships — Shipyards & Modular Designer (Slices 2-3 · Builds 109-110)"],
		["BuLog", "Bureau of Logistics — Worlds & Military Convoys (Slices 2 & 4 · Builds 109 & 111)"],
		["BuRes", "Bureau of Research — Undirected R&D Sliders (Slice 2 · Build 109)"],
		["ONI", "Office of Naval Intelligence — Monthly Dossiers (Slice 5 · Build 112)"],
	]:
		var bb := Button.new()
		bb.text = str(b_spec[0])
		bb.tooltip_text = str(b_spec[1])
		var b_tip := str(b_spec[1])
		bb.pressed.connect(func() -> void: _show_toast(b_tip))
		top_row.add_child(bb)

	var sep_v := VSeparator.new()
	top_row.add_child(sep_v)

	date_lbl = Label.new()
	date_lbl.text = "1905 PD · M01 D01"
	date_lbl.add_theme_color_override("font_color", Color(0.90, 0.96, 1.0))
	top_row.add_child(date_lbl)

	for spd_item in [[0.0, "||"], [1.0, "1x"], [2.0, "2x"], [4.0, "4x"], [8.0, "8x"]]:
		var sb_btn := Button.new()
		sb_btn.text = str(spd_item[1])
		var sp_val := float(spd_item[0])
		sb_btn.pressed.connect(func() -> void: _set_clock(sp_val))
		top_row.add_child(sb_btn)
		speed_btns[sp_val] = sb_btn

	var save_btn := Button.new()
	save_btn.text = "Save"
	save_btn.pressed.connect(func() -> void:
		if state != null and state.save_to_disk():
			_show_toast("Strategic campaign saved.")
	)
	top_row.add_child(save_btn)

	var skirm_btn := Button.new()
	skirm_btn.text = "Skirmish"
	skirm_btn.tooltip_text = "Jump straight to the Tactical Deployment / Scenario Picker for quick playtesting."
	skirm_btn.pressed.connect(func() -> void:
		sim_paused = true
		quick_tactical_requested.emit()
	)
	top_row.add_child(skirm_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Main Menu"
	menu_btn.pressed.connect(func() -> void:
		sim_paused = true
		if state != null:
			state.save_to_disk()
		main_menu_requested.emit()
	)
	top_row.add_child(menu_btn)

	# Left panel: Fleet Outliner
	var left_p := PanelContainer.new()
	left_p.anchor_left = 0.0
	left_p.anchor_right = 0.0
	left_p.anchor_top = 0.0
	left_p.anchor_bottom = 0.0
	left_p.offset_left = 10.0
	left_p.offset_right = 260.0
	left_p.offset_top = 64.0
	left_p.offset_bottom = 390.0
	left_p.add_theme_stylebox_override("panel", _panel_style())
	add_child(left_p)

	var left_v := VBoxContainer.new()
	left_p.add_child(left_v)
	var flt_hdr := Label.new()
	flt_hdr.text = "ACTIVE FLEETS"
	flt_hdr.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	left_v.add_child(flt_hdr)
	var hint_lbl := Label.new()
	hint_lbl.text = "Select fleet -> Right-click star to move"
	hint_lbl.add_theme_font_size_override("font_size", 11)
	hint_lbl.add_theme_color_override("font_color", Color(0.65, 0.74, 0.84))
	left_v.add_child(hint_lbl)
	var scroll_f := ScrollContainer.new()
	scroll_f.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_v.add_child(scroll_f)
	fleet_list_box = VBoxContainer.new()
	fleet_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_f.add_child(fleet_list_box)

	# Right panel: System / Fleet Inspector
	var right_p := PanelContainer.new()
	right_p.anchor_left = 1.0
	right_p.anchor_right = 1.0
	right_p.anchor_top = 0.0
	right_p.anchor_bottom = 0.0
	right_p.offset_left = -315.0
	right_p.offset_right = -10.0
	right_p.offset_top = 64.0
	right_p.offset_bottom = 470.0
	right_p.add_theme_stylebox_override("panel", _panel_style())
	add_child(right_p)

	var right_v := VBoxContainer.new()
	right_p.add_child(right_v)
	inspector_title = Label.new()
	inspector_title.text = "SYSTEM / FLEET INSPECTOR"
	inspector_title.add_theme_font_size_override("font_size", 14)
	inspector_title.add_theme_color_override("font_color", Color(0.60, 0.92, 1.0))
	right_v.add_child(inspector_title)
	inspector_body = RichTextLabel.new()
	inspector_body.bbcode_enabled = true
	inspector_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inspector_body.add_theme_font_size_override("normal_font_size", 12)
	right_v.add_child(inspector_body)
	cancel_route_btn = Button.new()
	cancel_route_btn.text = "Hold / Cancel Route"
	cancel_route_btn.visible = false
	cancel_route_btn.pressed.connect(func() -> void:
		if state != null and selected_fleet_id != "":
			state.cancel_fleet_route(selected_fleet_id)
			_refresh_all()
			queue_redraw()
	)
	right_v.add_child(cancel_route_btn)

	# Bottom-left: Strategic Event Log
	var log_p := PanelContainer.new()
	log_p.anchor_left = 0.0
	log_p.anchor_right = 0.0
	log_p.anchor_top = 1.0
	log_p.anchor_bottom = 1.0
	log_p.offset_left = 10.0
	log_p.offset_right = 470.0
	log_p.offset_top = -175.0
	log_p.offset_bottom = -10.0
	log_p.add_theme_stylebox_override("panel", _panel_style(Color(0.03, 0.05, 0.08, 0.86)))
	add_child(log_p)
	var log_v := VBoxContainer.new()
	log_p.add_child(log_v)
	var log_hdr := Label.new()
	log_hdr.text = "ADMIRALTY DISPATCHES  (Space: Pause · Scroll: Zoom · Drag: Pan · C: Center)"
	log_hdr.add_theme_font_size_override("font_size", 11)
	log_hdr.add_theme_color_override("font_color", Color(0.58, 0.78, 0.92))
	log_v.add_child(log_hdr)
	log_box = RichTextLabel.new()
	log_box.bbcode_enabled = true
	log_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_box.add_theme_font_size_override("normal_font_size", 11)
	log_v.add_child(log_box)

	# Status toast banner (center-top)
	status_toast_lbl = Label.new()
	status_toast_lbl.anchor_left = 0.5
	status_toast_lbl.anchor_right = 0.5
	status_toast_lbl.anchor_top = 0.0
	status_toast_lbl.anchor_bottom = 0.0
	status_toast_lbl.offset_left = -280.0
	status_toast_lbl.offset_right = 280.0
	status_toast_lbl.offset_top = 62.0
	status_toast_lbl.offset_bottom = 88.0
	status_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	status_toast_lbl.visible = false
	add_child(status_toast_lbl)

	# Battle Encounter Modal (Command Battle vs. Auto-Resolve)
	encounter_panel = PanelContainer.new()
	encounter_panel.anchor_left = 0.5
	encounter_panel.anchor_right = 0.5
	encounter_panel.anchor_top = 0.5
	encounter_panel.anchor_bottom = 0.5
	encounter_panel.offset_left = -270.0
	encounter_panel.offset_right = 270.0
	encounter_panel.offset_top = -185.0
	encounter_panel.offset_bottom = 185.0
	encounter_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.05, 0.07, 0.12, 0.97), Color(1.0, 0.48, 0.35, 0.92)))
	encounter_panel.visible = false
	add_child(encounter_panel)

	var enc_v := VBoxContainer.new()
	enc_v.add_theme_constant_override("separation", 10)
	encounter_panel.add_child(enc_v)
	var enc_hdr := Label.new()
	enc_hdr.text = "HOSTILE FLEET ENGAGEMENT"
	enc_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	enc_hdr.add_theme_font_size_override("font_size", 17)
	enc_hdr.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
	enc_v.add_child(enc_hdr)
	encounter_body = RichTextLabel.new()
	encounter_body.bbcode_enabled = true
	encounter_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	enc_v.add_child(encounter_body)
	var enc_btns := HBoxContainer.new()
	enc_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	enc_btns.add_theme_constant_override("separation", 18)
	enc_v.add_child(enc_btns)
	encounter_cmd_btn = Button.new()
	encounter_cmd_btn.text = "Command Battle (Tactical)"
	encounter_cmd_btn.custom_minimum_size = Vector2(210.0, 38.0)
	encounter_cmd_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.65))
	encounter_cmd_btn.pressed.connect(_on_command_battle_pressed)
	enc_btns.add_child(encounter_cmd_btn)
	encounter_auto_btn = Button.new()
	encounter_auto_btn.text = "Auto-Resolve"
	encounter_auto_btn.custom_minimum_size = Vector2(160.0, 38.0)
	encounter_auto_btn.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	encounter_auto_btn.pressed.connect(_on_auto_resolve_pressed)
	enc_btns.add_child(encounter_auto_btn)


func _show_toast(msg: String) -> void:
	if status_toast_lbl == null:
		return
	status_toast_lbl.text = msg
	status_toast_lbl.visible = true
	toast_timer = 3.5


func _set_clock(spd: float) -> void:
	if spd <= 0.0:
		sim_paused = true
	else:
		sim_paused = false
		sim_speed = spd
	_update_speed_buttons()


func _update_speed_buttons() -> void:
	for k in speed_btns.keys():
		var btn: Button = speed_btns[k]
		var active := (sim_paused and float(k) == 0.0) or (not sim_paused and is_equal_approx(float(k), sim_speed))
		btn.modulate = Color(0.45, 1.0, 0.72) if active else Color(0.82, 0.86, 0.92)


func _on_command_battle_pressed() -> void:
	if state == null or state.pending_encounter.is_empty():
		return
	sim_paused = true
	encounter_panel.visible = false
	command_battle_requested.emit(state.pending_encounter.duplicate(true))


func _on_auto_resolve_pressed() -> void:
	if state == null or state.pending_encounter.is_empty():
		return
	var res := state.auto_resolve_pending()
	encounter_panel.visible = false
	_show_toast(str(res.get("summary", "Engagement resolved.")))
	_refresh_all()
	queue_redraw()


func _show_encounter_modal(enc: Dictionary) -> void:
	sim_paused = true
	_update_speed_buttons()
	var pf: Dictionary = state.fleets.get(str(enc["player_fleet_id"]), {})
	var hf: Dictionary = state.fleets.get(str(enc["hostile_fleet_id"]), {})
	var p_lines := PackedStringArray()
	for sh in (pf.get("ships", []) as Array):
		p_lines.append("  • %s (%s) — %d%% hull, %d%% ammo" % [str(sh["name"]), StrategicStateType.class_label(str(sh["class_id"])), roundi(float(sh["hull_pct"])), roundi(float(sh["mag_pct"]))])
	var h_lines := PackedStringArray()
	for sh in (hf.get("ships", []) as Array):
		h_lines.append("  • %s (%s) — %d%% hull" % [str(sh["name"]), StrategicStateType.class_label(str(sh["class_id"])), roundi(float(sh["hull_pct"]))])
	var hf_name := str((StrategicStateType.FACTION_DEFS.get(str(enc["hostile_faction"]), {}) as Dictionary).get("name", "Hostiles"))
	var pp := float(enc.get("player_power", 1.0))
	var hp := float(enc.get("hostile_power", 1.0))
	var odds_pct := roundi(100.0 * pp / maxf(1.0, pp + hp))
	encounter_body.text = "[b]System:[/b] %s
[b]Estimated Balance:[/b] %d%% friendly advantage

[color=#66e0ff][b]%s[/b][/color]
%s

[color=#ff7a6b][b]%s (%s)[/b][/color]
%s" % [
		str(enc["system_name"]), odds_pct, str(pf.get("name", "Your Fleet")), "
".join(p_lines),
		str(hf.get("name", "Hostile Fleet")), hf_name, "
".join(h_lines)]
	encounter_panel.visible = true


func _process(delta: float) -> void:
	if not visible or state == null:
		return
	anim_t += delta
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0 and status_toast_lbl != null:
			status_toast_lbl.visible = false
	var pan := Vector2.ZERO
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		pan.x -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		pan.x += 1.0
	if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		pan.y -= 1.0
	if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		pan.y += 1.0
	if pan != Vector2.ZERO:
		cam_world += pan.normalized() * (340.0 / maxf(0.35, map_zoom)) * delta
		queue_redraw()
	if not sim_paused and state.pending_encounter.is_empty():
		var old_day := int(floor(state.day_float))
		var enc := state.step_days(delta * 1.5 * sim_speed)
		if not enc.is_empty():
			_show_encounter_modal(enc)
			_refresh_all()
		elif int(floor(state.day_float)) != old_day:
			_refresh_all()
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or state == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE and not encounter_panel.visible:
			sim_paused = not sim_paused
			_update_speed_buttons()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_C:
			_center_on_capital()
			queue_redraw()
			get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if not visible or state == null or encounter_panel.visible:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			map_zoom = clampf(map_zoom * 1.15, 0.55, 2.6)
			queue_redraw()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			map_zoom = clampf(map_zoom / 1.15, 0.55, 2.6)
			queue_redraw()
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			drag_panning = mb.pressed
			drag_start_mouse = mb.position
			drag_start_cam = cam_world
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var hit_flt := _pick_fleet_at(mb.position)
				var hit_sys := _pick_system_at(mb.position)
				if hit_flt != "":
					selected_fleet_id = hit_flt
					selected_sys_id = str((state.fleets[hit_flt] as Dictionary)["system_id"])
					_refresh_inspector()
					queue_redraw()
				elif hit_sys != "":
					selected_sys_id = hit_sys
					# If a friendly fleet orbits here, select it only if none selected; keep active fleet if already commanding one
					if selected_fleet_id == "":
						for flt in state.fleets_in_system(hit_sys):
							if str(flt["faction"]) == state.player_faction:
								selected_fleet_id = str(flt["id"])
								break
					_refresh_inspector()
					queue_redraw()
				else:
					drag_panning = true
					drag_start_mouse = mb.position
					drag_start_cam = cam_world
			else:
				drag_panning = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			var target_sys := _pick_system_at(mb.position)
			if target_sys != "" and selected_fleet_id != "" and state.fleets.has(selected_fleet_id):
				var flt: Dictionary = state.fleets[selected_fleet_id]
				if str(flt["faction"]) == state.player_faction:
					if state.order_fleet_move(selected_fleet_id, target_sys):
						_show_toast("%s dispatched to %s." % [str(flt["name"]), str((state.systems[target_sys] as Dictionary)["name"])])
						_refresh_all()
						queue_redraw()
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if drag_panning:
			cam_world = drag_start_cam - (mm.position - drag_start_mouse) / maxf(0.35, map_zoom)
			queue_redraw()
		else:
			var nh := _pick_system_at(mm.position)
			if nh != hover_sys_id:
				hover_sys_id = nh
				queue_redraw()


func _world_to_screen(w: Vector2) -> Vector2:
	return size * 0.5 + (w - cam_world) * map_zoom


func _pick_system_at(mpos: Vector2) -> String:
	if state == null:
		return ""
	var best_id := ""
	var best_d := 22.0
	for sid in state.systems.keys():
		var sp := _world_to_screen(Vector2((state.systems[sid] as Dictionary)["pos"]))
		var d := sp.distance_to(mpos)
		if d < best_d:
			best_d = d
			best_id = str(sid)
	return best_id


func _pick_fleet_at(mpos: Vector2) -> String:
	if state == null:
		return ""
	var best_id := ""
	var best_d := 16.0
	for fid in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid]
		var fp := _fleet_screen_pos(flt)
		var d := fp.distance_to(mpos)
		if d < best_d:
			best_d = d
			best_id = str(fid)
	return best_id


func _fleet_screen_pos(flt: Dictionary) -> Vector2:
	var base_s := _world_to_screen(Vector2(flt["world_pos"]))
	if str(flt["transit_to"]) != "":
		return base_s
	# Offset orbiting fleets slightly around the star so they stay clickable
	var is_p := str(flt["faction"]) == state.player_faction
	return base_s + (Vector2(18.0, -14.0) if is_p else Vector2(-18.0, -14.0))


func _refresh_all() -> void:
	if state == null:
		return
	var emp: Dictionary = state.empires[state.player_faction]
	var fcol := StrategicStateType.faction_color(state.player_faction)
	empire_lbl.text = "%s (%s)" % [str(emp["name"]).to_upper(), str(emp["short"])]
	empire_lbl.add_theme_color_override("font_color", fcol)
	date_lbl.text = state.date_string()
	treasury_lbl.text = "Treasury: %d Cr  (Budget: %d/yr)" % [roundi(float(emp["treasury"])), roundi(float(emp["annual_budget"]))]
	stocks_lbl.text = "Missiles: %d   Spares: %d" % [int(emp["missiles"]), int(emp["spares"])]
	var appr := roundi(float(emp["approval"]))
	approval_lbl.text = "Gov Approval: %d%%" % appr
	approval_lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.60) if appr >= 60 else (Color(1.0, 0.78, 0.30) if appr >= 40 else Color(1.0, 0.38, 0.32)))
	_update_speed_buttons()
	_refresh_fleet_list()
	_refresh_inspector()
	_refresh_log()


func _refresh_fleet_list() -> void:
	for ch in fleet_list_box.get_children():
		ch.queue_free()
	for fid in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid]
		if str(flt["faction"]) != state.player_faction:
			continue
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var loc := ""
		if str(flt["transit_to"]) != "":
			var rem := maxf(0.1, float(flt["transit_days"]) - float(flt["transit_progress"]))
			loc = "-> %s (%.1fd)" % [str((state.systems[str(flt["transit_to"])] as Dictionary)["name"]), rem]
		else:
			loc = "@ %s" % str((state.systems[str(flt["system_id"])] as Dictionary)["name"])
		btn.text = "%s (%d)  %s" % [str(flt["name"]), (flt["ships"] as Array).size(), loc]
		if str(fid) == selected_fleet_id:
			btn.modulate = Color(0.55, 1.0, 0.82)
		var cap_fid := str(fid)
		btn.pressed.connect(func() -> void:
			selected_fleet_id = cap_fid
			selected_sys_id = str((state.fleets[cap_fid] as Dictionary)["system_id"])
			cam_world = Vector2((state.fleets[cap_fid] as Dictionary)["world_pos"])
			_refresh_fleet_list()
			_refresh_inspector()
			queue_redraw()
		)
		fleet_list_box.add_child(btn)


func _refresh_inspector() -> void:
	if state == null:
		return
	var parts := PackedStringArray()
	cancel_route_btn.visible = false
	if selected_fleet_id != "" and state.fleets.has(selected_fleet_id):
		var flt: Dictionary = state.fleets[selected_fleet_id]
		var is_mine := str(flt["faction"]) == state.player_faction
		inspector_title.text = str(flt["name"]).to_upper()
		parts.append("[b]Faction:[/b] %s" % str((StrategicStateType.FACTION_DEFS.get(str(flt["faction"]), {}) as Dictionary).get("name", "?")))
		parts.append("[b]Combat Strength:[/b] %.0f" % state.fleet_power(flt))
		if str(flt["transit_to"]) != "":
			var rem := maxf(0.1, float(flt["transit_days"]) - float(flt["transit_progress"]))
			parts.append("[color=#7fe8ff][b]In Transit:[/b] -> %s (%.1f days%s)[/color]" % [
				str((state.systems[str(flt["transit_to"])] as Dictionary)["name"]), rem,
				", Wormhole" if bool(flt["transit_wormhole"]) else ""])
			if is_mine:
				cancel_route_btn.visible = true
		else:
			parts.append("[b]Stationed:[/b] %s" % str((state.systems[str(flt["system_id"])] as Dictionary)["name"]))
		parts.append("
[b]Ships (%d):[/b]" % (flt["ships"] as Array).size())
		for sh in (flt["ships"] as Array):
			parts.append("• %s [color=#9ab4cc](%s)[/color] — %d%% hull, %d%% msl" % [
				str(sh["name"]), StrategicStateType.class_label(str(sh["class_id"])),
				roundi(float(sh["hull_pct"])), roundi(float(sh["mag_pct"]))])
		if is_mine:
			parts.append("
[color=#ffd27a]Right-click any star system to plot a hyper/wormhole route.[/color]")
		parts.append("")
	if selected_sys_id != "" and state.systems.has(selected_sys_id):
		var s: Dictionary = state.systems[selected_sys_id]
		if selected_fleet_id == "" or not state.fleets.has(selected_fleet_id):
			inspector_title.text = str(s["name"]).to_upper()
		var owner_id := str(s["owner"])
		var owner_txt := "Unclaimed Frontier"
		if owner_id == "neutral":
			owner_txt = str(s.get("polity", "Independent Polity")) + " (Neutral)"
		elif owner_id != "":
			owner_txt = str((StrategicStateType.FACTION_DEFS.get(owner_id, {}) as Dictionary).get("name", owner_id))
		parts.append("[b]System:[/b] %s" % str(s["name"]))
		parts.append("[b]Control:[/b] %s" % owner_txt)
		if bool(s["shipyard"]):
			parts.append("[color=#7aff9a][b]SHIPYARD:[/b] %s (Drydock & Rearm)[/color]" % str(s["yard_name"]))
		if bool(s["wormhole_hub"]):
			parts.append("[color=#ffe066][b]WORMHOLE JUNCTION HUB[/b] (+Transit Commerce)[/color]")
		if bool(s.get("pirate_den", false)) and bool(s.get("den_discovered", false)):
			parts.append("[color=#ff66dd][b]PIRATE HIDEOUT DETECTED![/b][/color]")
		parts.append("[b]Output/mo:[/b] %d Econ · %d Missiles · %d Spares" % [int(s["econ"]), int(s["msl_prod"]), int(s["spares_prod"])])
		parts.append("[b]Terrain:[/b] %s" % str(s["terrain"]).capitalize())
		var orbit := state.fleets_in_system(selected_sys_id)
		if not orbit.is_empty():
			parts.append("
[b]Fleets in Orbit:[/b]")
			for oflt in orbit:
				var fshort := str((StrategicStateType.FACTION_DEFS.get(str(oflt["faction"]), {}) as Dictionary).get("short", "?"))
				parts.append("• [%s] %s (%d ships)" % [fshort, str(oflt["name"]), (oflt["ships"] as Array).size()])
	inspector_body.text = "
".join(parts)


func _refresh_log() -> void:
	if state == null or log_box == null:
		return
	var out := PackedStringArray()
	for i in range(mini(14, state.events_log.size())):
		var ev: Dictionary = state.events_log[i]
		var col := "#d2e4f5"
		match str(ev.get("kind", "info")):
			"battle": col = "#ff9a76"
			"alert": col = "#ff66dd"
			"econ": col = "#ffe47a"
			"move": col = "#82e8ff"
		out.append("[color=#7a8fa6][%s][/color] [color=%s]%s[/color]" % [str(ev["date"]), col, str(ev["text"])])
	log_box.text = "
".join(out)


func _draw() -> void:
	if not visible or state == null:
		return
	var font := ThemeDB.fallback_font
	# Deep galactic backdrop
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.018, 0.026, 0.048, 1.0))
	# Subtle background stars
	for st in star_dots:
		var sp := _world_to_screen(Vector2(st["pos"]))
		if sp.x >= -4.0 and sp.x <= size.x + 4.0 and sp.y >= -4.0 and sp.y <= size.y + 4.0:
			draw_circle(sp, float(st["r"]), Color(0.72, 0.84, 1.0, float(st["a"])))
	# Faction territory influence halos
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		var owner_id := str(s["owner"])
		if owner_id == "":
			continue
		var fcol := StrategicStateType.faction_color(owner_id)
		var sp := _world_to_screen(Vector2(s["pos"]))
		var rad := (58.0 if bool(s["shipyard"]) else 42.0) * map_zoom
		draw_circle(sp, rad, Color(fcol.r, fcol.g, fcol.b, 0.075 if owner_id != "neutral" else 0.04))
	# Hyper-lanes & Wormhole Junction links (batched)
	var lane_pts := PackedVector2Array()
	var wh_pts := PackedVector2Array()
	for lane in state.hyper_lanes:
		var pa := _world_to_screen(Vector2((state.systems[str(lane["a"])] as Dictionary)["pos"]))
		var pb := _world_to_screen(Vector2((state.systems[str(lane["b"])] as Dictionary)["pos"]))
		if bool(lane["wormhole"]):
			wh_pts.append(pa)
			wh_pts.append(pb)
		else:
			lane_pts.append(pa)
			lane_pts.append(pb)
	if not lane_pts.is_empty():
		draw_multiline(lane_pts, Color(0.26, 0.42, 0.58, 0.42), 1.3)
	if not wh_pts.is_empty():
		var wh_pulse := 0.55 + 0.35 * sin(anim_t * 3.0)
		draw_multiline(wh_pts, Color(0.35, 0.92, 1.0, 0.25 * wh_pulse), 6.0)
		draw_multiline(wh_pts, Color(1.0, 0.88, 0.42, 0.85), 2.0)
	# Selected fleet's queued route + hover preview route
	if selected_fleet_id != "" and state.fleets.has(selected_fleet_id):
		var sflt: Dictionary = state.fleets[selected_fleet_id]
		var r_pts := PackedVector2Array([_world_to_screen(Vector2(sflt["world_pos"]))])
		if str(sflt["transit_to"]) != "":
			r_pts.append(_world_to_screen(Vector2((state.systems[str(sflt["transit_to"])] as Dictionary)["pos"])))
		for hop in (sflt["route"] as Array):
			r_pts.append(_world_to_screen(Vector2((state.systems[str(hop)] as Dictionary)["pos"])))
		if r_pts.size() >= 2:
			draw_polyline(r_pts, Color(0.42, 1.0, 0.72, 0.85), 2.5)
		if hover_sys_id != "" and str(sflt["faction"]) == state.player_faction:
			var from_h := str(sflt["transit_to"]) if str(sflt["transit_to"]) != "" else str(sflt["system_id"])
			var p_path := state.shortest_path(from_h, hover_sys_id, state.player_faction)
			if not p_path.is_empty():
				var prev_s := _world_to_screen(Vector2((state.systems[from_h] as Dictionary)["pos"]))
				for ph in p_path:
					var cur_s := _world_to_screen(Vector2((state.systems[str(ph)] as Dictionary)["pos"]))
					draw_dashed_line(prev_s, cur_s, Color(1.0, 0.90, 0.45, 0.75), 2.0, 6.0, false)
					prev_s = cur_s
	# Star system nodes
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		var sp := _world_to_screen(Vector2(s["pos"]))
		var owner_id := str(s["owner"])
		var col := Color(0.48, 0.56, 0.66) if owner_id == "" else StrategicStateType.faction_color(owner_id)
		var base_r := 8.5 if bool(s["shipyard"]) else (6.5 if owner_id != "" else 5.0)
		if str(sid) == selected_sys_id:
			draw_arc(sp, base_r + 7.0, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, 0.9), 1.8)
		elif str(sid) == hover_sys_id:
			draw_arc(sp, base_r + 5.0, 0.0, TAU, 24, Color(1.0, 0.90, 0.45, 0.8), 1.4)
		draw_circle(sp, base_r, Color(col.r, col.g, col.b, 0.92))
		draw_circle(sp, base_r * 0.45, Color(1.0, 1.0, 1.0, 0.95))
		if bool(s["shipyard"]):
			# Crisp outer shipyard diamond ring
			var dr := base_r + 4.5
			var d_poly := PackedVector2Array([sp + Vector2(0, -dr), sp + Vector2(dr, 0), sp + Vector2(0, dr), sp + Vector2(-dr, 0), sp + Vector2(0, -dr)])
			draw_polyline(d_poly, Color(0.55, 1.0, 0.72, 0.95), 1.6)
		if bool(s["wormhole_hub"]):
			draw_arc(sp, base_r + 9.0, 0.0, TAU, 24, Color(1.0, 0.88, 0.40, 0.85), 1.5)
		if bool(s.get("pirate_den", false)) and bool(s.get("den_discovered", false)):
			draw_arc(sp, base_r + 6.0, 0.0, TAU, 16, Color(1.0, 0.35, 0.85, 0.95), 1.8)
		var lbl := str(s["name"])
		draw_string(font, sp + Vector2(-34.0, base_r + 14.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 68.0, 11, Color(0.92, 0.96, 1.0, 0.92))
	# Fleets (orbiting & in transit)
	for fid in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid]
		if (flt["ships"] as Array).is_empty():
			continue
		var fcol := StrategicStateType.faction_color(str(flt["faction"]))
		var fp := _fleet_screen_pos(flt)
		var ang := -PI / 2.0
		if str(flt["transit_to"]) != "":
			var dst_s := _world_to_screen(Vector2((state.systems[str(flt["transit_to"])] as Dictionary)["pos"]))
			ang = (dst_s - fp).angle()
		var fwd := Vector2.from_angle(ang)
		var perp := fwd.rotated(PI / 2.0)
		var tri := PackedVector2Array([fp + fwd * 8.0, fp - fwd * 5.5 + perp * 5.0, fp - fwd * 2.5, fp - fwd * 5.5 - perp * 5.0])
		draw_colored_polygon(tri, fcol)
		if str(fid) == selected_fleet_id:
			draw_arc(fp, 11.5, 0.0, TAU, 20, Color(1.0, 1.0, 1.0, 0.95), 1.6)
		draw_string(font, fp + Vector2(9.0, 4.0), "%d" % (flt["ships"] as Array).size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, fcol)
