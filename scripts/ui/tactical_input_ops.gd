extends RefCounted
# Pre-battle placement, tactical map mouse/touch/keyboard input, box selection,
# and heading wheel interaction (extracted from playtest.gd, Build 197).

const ControlGroupsType = preload("res://scripts/combat/control_groups.gd")
const DeploymentZoneType = preload("res://scripts/combat/deployment_zone.gd")
const FormationPlannerType = preload("res://scripts/combat/formation_planner.gd")
const ScenarioDataType = preload("res://scripts/scenarios/scenario_data.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const SettingsOverlayType = preload("res://scripts/ui/settings_overlay.gd")
const PauseMenuOverlayType = preload("res://scripts/ui/pause_menu_overlay.gd")
const GlossaryOverlayType = preload("res://scripts/ui/glossary_overlay.gd")
const SaveBrowserOverlayType = preload("res://scripts/ui/save_browser_overlay.gd")
const MutinyOpsType = preload("res://scripts/combat/mutiny_ops.gd")
const DefenseResolverType = preload("res://scripts/combat/defense_resolver.gd")

var g: Control
var _last_hover_redraw_ms: int = 0
var _wp_drag: Dictionary = {}
var _wp_menu: PopupMenu
var _wp_menu_target: Dictionary = {}
func _init(host: Control) -> void:
	g = host


func _waypoint_at(screen_pos: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = 15.0
	var mid_w: Vector2 = Vector2(g.last_mid_world)
	var mid_s: Vector2 = Vector2(g.last_mid_screen)
	var px: float = maxf(0.0001, float(g.last_px))
	for entry_m in (g._friendly_move_orders() as Array):
		var m_arr: Array = entry_m
		var h: Dictionary = m_arr[0]
		var fid: int = int(m_arr[1])
		if h.has("dest"):
			var d_sc: Vector2 = mid_s + (Vector2(h["dest"]) - mid_w) * px
			var dist_d: float = d_sc.distance_to(screen_pos)
			if dist_d < best_d:
				best_d = dist_d
				best = {"helm": h, "fid": fid, "wp_idx": -1}
		var wps: Array = h.get("waypoints", [])
		for i in range(wps.size()):
			var wpd: Dictionary = wps[i] as Dictionary
			var w_sc: Vector2 = mid_s + (Vector2(wpd["pos"]) - mid_w) * px
			var dist_w: float = w_sc.distance_to(screen_pos)
			if dist_w < best_d:
				best_d = dist_w
				best = {"helm": h, "fid": fid, "wp_idx": i}
	return best


func _open_waypoint_action_menu(hit: Dictionary, global_pos: Vector2) -> void:
	_wp_menu_target = hit
	if _wp_menu == null:
		_wp_menu = PopupMenu.new()
		_wp_menu.id_pressed.connect(_on_waypoint_menu_selected)
		g.add_child(_wp_menu)
	_wp_menu.clear()
	var h: Dictionary = hit["helm"] as Dictionary
	var wp_idx: int = int(hit.get("wp_idx", -1))
	var cur_act: String = str(h.get("dest_action", "none")) if wp_idx < 0 else str(((h.get("waypoints", []) as Array)[wp_idx] as Dictionary).get("action", "none"))
	var items: Array = [
		[0, "Clear Arrival Action", "none"],
		[1, "Broadside & Coast", "broadside_coast"],
		[2, "Go Silent", "go_silent"],
		[3, "Roll Wedge", "roll_wedge"],
		[4, "Drop Cold Pods", "drop_cold_pods"],
	]
	for it in items:
		var row: Array = it
		var iid: int = int(row[0])
		var lbl: String = str(row[1])
		var aid: String = str(row[2])
		_wp_menu.add_radio_check_item(lbl, iid)
		_wp_menu.set_item_checked(_wp_menu.get_item_index(iid), cur_act == aid)
	_wp_menu.add_separator()
	_wp_menu.add_item("Remove Waypoint", 99)
	_wp_menu.position = Vector2i(int(global_pos.x), int(global_pos.y))
	_wp_menu.popup()


func _on_waypoint_menu_selected(id: int) -> void:
	if _wp_menu_target.is_empty():
		return
	var h: Dictionary = _wp_menu_target["helm"] as Dictionary
	var wp_idx: int = int(_wp_menu_target.get("wp_idx", -1))
	if id == 99:
		g.formation_ops.remove_waypoint_at(h, wp_idx)
	else:
		var map_acts: Array = ["none", "broadside_coast", "go_silent", "roll_wedge", "drop_cold_pods"]
		if id >= 0 and id < map_acts.size():
			g.formation_ops.set_waypoint_action(h, wp_idx, str(map_acts[id]))
	_wp_menu_target = {}
	g._update_status()
	g.queue_redraw()


func _move_click(event: InputEventMouseButton) -> void:
	if event.pressed:
		var active_f: Dictionary = g._active_friendly()
		if str(g.state) != "plan" or bool(g._over_cmd_panel(event.position)) or not bool(active_f.get("alive", false)):
			return
		g.move_pending = true
		g.move_start_screen = event.position
		g.move_end_screen = event.position
		return
	if not bool(g.move_pending):
		return
	g.move_pending = false
	g.move_end_screen = event.position
	var start_sc: Vector2 = Vector2(g.move_start_screen)
	var end_sc: Vector2 = Vector2(g.move_end_screen)
	var drag: Vector2 = end_sc - start_sc
	var dragged: bool = drag.length() >= float(g.MOVE_DRAG_MIN)
	if bool(g.probe_aiming):
		g.probe_aiming = false
		g.sensor_assets_ops._aim_probe(_screen_to_world(end_sc if dragged else start_sc))
		g._update_status()
		g.queue_redraw()
		return
	if bool(g.blind_aiming):
		g.blind_aiming = false
		g._on_launch(_screen_to_world(end_sc if dragged else start_sc))
		g._update_status()
		g.queue_redraw()
		return
	if bool(g.fire_aiming):
		g.fire_aiming = false
		g._aim_fire(end_sc if dragged else start_sc)
		g._update_status()
		g.queue_redraw()
		return
	if bool(g.board_aiming):
		g.board_aiming = false
		g.boarding_ops._aim_board(end_sc if dragged else start_sc)
		g._update_status()
		g.queue_redraw()
		return
	# Build 261: Shift+Right-Click/Drag chains a waypoint onto the active course (bypassing ship/enemy menus).
	if event.shift_pressed:
		var wp_world: Vector2 = _screen_to_world(start_sc)
		g._issue_move_order(wp_world, dragged, drag.angle(), true)
		if g.tactical_map_draw_ops != null:
			g.tactical_map_draw_ops.add_order_ripple(wp_world, "waypoint")
	else:
		# Build 407 (Packet 10): Plain right-click on an existing waypoint node binds an arrival trigger.
		if not dragged:
			var wp_hit: Dictionary = _waypoint_at(start_sc)
			if not wp_hit.is_empty():
				_open_waypoint_action_menu(wp_hit, event.global_position)
				return
		# Build 77/115: a plain right-click on your own ship opens the Ship Menu; a plain right-click on
		# a detected (or struck/boardable) enemy ship opens the Enemy Target Command Menu (Engage, Kite, Fire, Board, Surrender)!
		var f_under: String = _friendly_at(start_sc)
		if not dragged and f_under != "":
			var f_ship: Dictionary = g._ship(f_under)
			if MutinyOpsType.is_boardable_mutineer(f_ship):
				g.ship_menu_ops._open_enemy_target_menu(f_ship, start_sc, event.global_position)
			else:
				g.ship_menu_ops._open_ship_menu(f_under, event.global_position)
		else:
			var e_under: Dictionary = g._enemy_at_for_menu(start_sc)
			if e_under.is_empty() and not dragged and g.tactical_map_draw_ops != null:
				var h_cl: Dictionary = g.tactical_map_draw_ops.cluster_at_point(start_sc)
				if not h_cl.is_empty() and bool(h_cl.get("is_hostile", false)):
					e_under = g._ship(str(h_cl.get("lead_id", "")))
			if not dragged and not e_under.is_empty():
				g.ship_menu_ops._open_enemy_target_menu(e_under, start_sc, event.global_position)
				if g.tactical_map_draw_ops != null:
					g.tactical_map_draw_ops.add_order_ripple(Vector2(e_under.get("pos", _screen_to_world(start_sc))), "target")
			else:
				var mv_world: Vector2 = _screen_to_world(start_sc)
				g._issue_move_order(mv_world, dragged, drag.angle(), false)
				if g.tactical_map_draw_ops != null:
					g.tactical_map_draw_ops.add_order_ripple(mv_world, "move")
	g._update_status()
	g.queue_redraw()


func _apply_friendly_click_selection(key: String, toggle_group: bool, remove_from_group: bool, select_whole_group: bool) -> void:
	var ship: Dictionary = g._ship(key)
	if ship.is_empty() or not bool(ship["alive"]) or bool(g._is_hostile(ship)):
		return
	var alive: Dictionary = g._alive_map()
	var mode: String = "single"
	var grp_members: Array = []
	var cgroups: Dictionary = g.control_groups
	if remove_from_group:
		mode = "remove"
	elif toggle_group:
		mode = "toggle"
	elif select_whole_group:
		mode = "group"
		var gn: int = ControlGroupsType.group_of(cgroups, key)
		if gn > 0:
			grp_members = cgroups.get(gn, [])
		else:
			grp_members = [key]
	var res: Dictionary = ControlGroupsType.apply_selection_click(g.launch_group, str(g.selected_ship), key, mode, alive, grp_members)
	var new_sel: Array = res["selection"]
	var new_focus: String = str(res["focus"])
	var action: String = str(res["action"])
	g._set_launch_group(new_sel)
	if new_focus != "":
		g.selected_ship = new_focus
	g.selection_focus = "ship"
	var form_of: Dictionary = g._formation_of(ship)
	g.solo_pick = key if (mode == "single" and not form_of.is_empty()) else ""

	var lgroup: Array = g.launch_group
	if mode == "remove":
		if action == "removed" or action == "cleared":
			g._log("[color=#9fd8ff]%s removed from selection (%d selected).[/color]" % [str(ship["name"]), lgroup.size()])
	elif mode == "toggle":
		if action == "added":
			g._log("[color=#9fd8ff]%s added to selection (%d selected).[/color]" % [str(ship["name"]), lgroup.size()])
		elif action == "removed":
			g._log("[color=#9fd8ff]%s removed from selection (%d selected).[/color]" % [str(ship["name"]), lgroup.size()])
	elif mode == "group":
		var gn2: int = ControlGroupsType.group_of(cgroups, key)
		if gn2 > 0:
			var fname: String = ControlGroupsType.fleet_label(g.group_names, gn2)
			g._log("[color=#9fd8ff]Selected %s (Group %d, %d ships).[/color]" % [fname, gn2, lgroup.size()])

	if not lgroup.is_empty():
		var hship: Dictionary = g._helm_ship()
		var t_slider: Range = g.thrust_slider
		t_slider.set_value_no_signal(clampf(float(hship["plan_thrust"]) * float(hship["max_speed"]) / maxf(0.001, float(g._group_slowest())) * 100.0, 0.0, 100.0))
		g._sync_launch_spin(int(g._current_launch_capacity()), true)
	g._update_status()
	g.queue_redraw()


func _on_log_input(event: InputEvent) -> void:
	var lbox: RichTextLabel = g.log_box
	var bar: VScrollBar = lbox.get_v_scroll_bar()
	if bar == null:
		return
	var step: float = 0.0
	if event is InputEventPanGesture:
		var pan_ev: InputEventPanGesture = event as InputEventPanGesture
		step = pan_ev.delta.y * 18.0
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var mb_ev: InputEventMouseButton = event as InputEventMouseButton
		if mb_ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			step = -48.0 * maxf(1.0, mb_ev.factor)
		elif mb_ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			step = 48.0 * maxf(1.0, mb_ev.factor)
	if step != 0.0:
		bar.value = clampf(bar.value + step, 0.0, bar.max_value)
		lbox.scroll_following = bar.value + bar.page >= bar.max_value - 4.0
		lbox.accept_event()


func _gui_input(event: InputEvent) -> void:
	if g.scenario_editor != null and bool(g.scenario_editor.handle_gui_input(event)):
		g.accept_event()
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if g.scenario_rt != null and bool(g.scenario_rt.handle_hud_click((event as InputEventMouseButton).position)):
			g.accept_event()
			return
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var moved_to: Vector2 = mm.position
		var is_interactive_drag: bool = (not _wp_drag.is_empty()) or str(g.drag_key) != "" or bool(g._both_cam_pan) or bool(g.move_pending) or bool(g.box_pending) or bool(g.fire_aiming) or bool(g.blind_aiming) or bool(g.probe_aiming) or bool(g.board_aiming) or bool(g.replay_dragging)
		if is_interactive_drag:
			if moved_to.distance_to(Vector2(g.map_hover)) > 2.0:
				g.map_hover = moved_to
				g.queue_redraw()
		elif not bool(g._over_cmd_panel(moved_to)):
			var now_ms: int = Time.get_ticks_msec()
			if str(g.state) != "exec":
				if moved_to.distance_to(Vector2(g.map_hover)) > 5.0 and (now_ms - _last_hover_redraw_ms) >= 50:
					g.map_hover = moved_to
					_last_hover_redraw_ms = now_ms
					g.queue_redraw()
			elif moved_to.distance_to(Vector2(g.map_hover)) > 2.0:
				g.map_hover = moved_to
				g.queue_redraw()
		if not _wp_drag.is_empty() and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			g.formation_ops.move_waypoint_pos(_wp_drag["helm"] as Dictionary, int(_wp_drag.get("wp_idx", -1)), _screen_to_world(mm.position))
			g.queue_redraw()
			g.accept_event()
			return
		if str(g.drag_key) != "" and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_drag_placed_ships(_screen_to_world(mm.position))
			g.accept_event()
			return
		if not bool(g.replay_mode) and (bool(g._both_cam_pan) or ((mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and (mm.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0)):
			g._both_cam_pan = true
			g.box_pending = false
			g.box_active = false
			g.move_pending = false
			g.cam_follow = false
			g.cam_pos = Vector2(g.cam_pos) - mm.relative / maxf(0.0001, float(g.last_px))
			g.queue_redraw()
			g.accept_event()
			return
		if bool(g.move_pending) and (mm.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
			g.move_end_screen = mm.position
			g.queue_redraw()
			g.accept_event()
			return
		if bool(g.box_pending) and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			g.box_end = mm.position
			if Vector2(g.box_start).distance_to(Vector2(g.box_end)) > 6.0:
				g.box_active = true
			g.queue_redraw()
			g.accept_event()
			return
		if bool(g.replay_mode) and (mm.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_MIDDLE)) != 0:
			g.replay_pan = Vector2(g.replay_pan) + mm.relative
			g.replay_dragging = true
			g.queue_redraw()
			g.accept_event()
		return
	# Mac trackpad: pinch to zoom, two-finger scroll up/down to zoom (like the mouse wheel).
	if event is InputEventMagnifyGesture:
		var mag_ev: InputEventMagnifyGesture = event as InputEventMagnifyGesture
		g._zoom_at(mag_ev.position, clampf(mag_ev.factor, 0.5, 2.0))
		g.accept_event()
		return
	if event is InputEventPanGesture:
		var pan_ev: InputEventPanGesture = event as InputEventPanGesture
		if absf(pan_ev.delta.y) > 0.01:
			g._zoom_at(pan_ev.position, pow(1.15, clampf(-pan_ev.delta.y, -3.0, 3.0) * 0.35))
			g.accept_event()
		return
	if not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	# Clicking the map takes the keyboard back from any number box, so hotkeys work again.
	if mb.pressed and _typing_in_field():
		var fo: Control = g.get_viewport().gui_get_focus_owner()
		if fo != null:
			fo.release_focus()
	if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		if mb.pressed:
			var z_in: bool = (mb.button_index == MOUSE_BUTTON_WHEEL_UP)
			if GameSettingsType.invert_zoom_wheel():
				z_in = not z_in
			var step_z: float = 1.0 + 0.15 * GameSettingsType.camera_zoom_speed()
			var factor: float = step_z if z_in else 1.0 / step_z
			g._zoom_at(mb.position, factor)
			g.accept_event()
		return
	if bool(g.replay_mode):
		if mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE]:
			g.replay_dragging = mb.pressed
			g.accept_event()
		return
	# Build 132: Hold BOTH Left + Right mouse buttons + drag to pan the tactical camera;
	# holding Right mouse button alone + dragging orders selected ship(s) to move and face that direction.
	if mb.pressed and ((mb.button_index == MOUSE_BUTTON_RIGHT and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)) or (mb.button_index == MOUSE_BUTTON_LEFT and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))):
		g._both_cam_pan = true
		g.box_pending = false
		g.box_active = false
		g.move_pending = false
		g.cam_follow = false
		g.accept_event()
		return
	if bool(g._both_cam_pan) and not mb.pressed and (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT):
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			g._both_cam_pan = false
		g.box_pending = false
		g.box_active = false
		g.move_pending = false
		g.accept_event()
		return
	if mb.button_index == MOUSE_BUTTON_RIGHT:
		_move_click(mb)
		g.accept_event()
		return
	if not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not _wp_drag.is_empty():
		_wp_drag = {}
		g._update_status()
		g.queue_redraw()
		g.accept_event()
		return
	if not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and str(g.drag_key) != "":
		g.drag_key = ""
		g.accept_event()
		return
	if not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and bool(g.box_pending):
		g.box_pending = false
		if bool(g.box_active):
			g.box_active = false
			var box_mode: String = "replace"
			if bool(mb.alt_pressed) or bool(g.box_press_remove):
				box_mode = "remove"
			elif bool(mb.ctrl_pressed) or bool(mb.meta_pressed) or bool(mb.shift_pressed) or bool(g.box_press_toggle):
				box_mode = "add"
			_box_select(box_mode)
			g.queue_redraw()
			g.accept_event()
			return
		# Short click (moved <= 6px) in plan mode: resolve ship click, missile click, or heading wheel.
		if str(g.state) == "plan":
			var b_start: Vector2 = Vector2(g.box_start)
			if bool(g._try_select_ship(b_start, bool(g.box_press_toggle), bool(g.box_press_remove), bool(g.box_press_double))):
				g.accept_event()
				return
			if _try_select_missile(b_start):
				g.accept_event()
				return
			var af: Dictionary = g._active_friendly()
			var drift_pivot: bool = bool(mb.alt_pressed) or bool(g.box_press_remove)
			if bool(af.get("alive", false)) and _wheel_click(b_start, drift_pivot):
				g.accept_event()
				return
			# Build 269: Clicking empty space in Battle View clears current ship/salvo selection.
			if not bool(g.box_press_toggle) and not bool(g.box_press_remove) and not bool(g._over_cmd_panel(b_start)):
				g.selected_ship = ""
				(g.launch_group as Array).clear()
				g.selected_id = -1
				g._update_status()
				g.queue_redraw()
				g.accept_event()
				return
		return
	if not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	# Build 124: Cross-platform modifiers:
	# - Cmd (macOS) / Ctrl (Linux/Win) / Shift: add/toggle individual ship
	# - Alt: remove ship from current selection
	var toggle_mod: bool = bool(mb.ctrl_pressed) or bool(mb.meta_pressed) or bool(mb.shift_pressed)
	var remove_mod: bool = bool(mb.alt_pressed)
	var cur_state: String = str(g.state)
	if cur_state == "place":
		var lgroup: Array = g.launch_group
		if not toggle_mod and not remove_mod and lgroup.size() > 1:
			var under: String = _friendly_at(mb.position)
			if under != "" and lgroup.has(under):
				g.drag_key = under
				g.drag_last = _screen_to_world(mb.position)
				g.accept_event()
				return
		if bool(g._try_select_ship(mb.position, toggle_mod, remove_mod, bool(mb.double_click))):
			var sel_ship: Dictionary = g._ship(str(g.selected_ship))
			if not remove_mod and not bool(g._is_hostile(sel_ship)):
				g.drag_key = str(g.selected_ship)
				g.drag_last = _screen_to_world(mb.position)
			g.accept_event()
			return
		if not bool(g._over_cmd_panel(mb.position)):
			g.box_pending = true
			g.box_active = false
			g.box_start = mb.position
			g.box_end = mb.position
			g.box_press_toggle = toggle_mod
			g.box_press_remove = remove_mod
			g.box_press_double = bool(mb.double_click)
		return
	if cur_state == "plan" and not bool(g._over_cmd_panel(mb.position)):
		var wp_drag_hit: Dictionary = _waypoint_at(mb.position)
		if not wp_drag_hit.is_empty():
			_wp_drag = wp_drag_hit
			g.accept_event()
			return
		g.box_pending = true
		g.box_active = false
		g.box_start = mb.position
		g.box_end = mb.position
		g.box_press_toggle = toggle_mod
		g.box_press_remove = remove_mod
		g.box_press_double = bool(mb.double_click)
		return
	if bool(g._try_select_ship(mb.position, toggle_mod, remove_mod, bool(mb.double_click))):
		g.accept_event()
		return
	if _try_select_missile(mb.position):
		g.accept_event()
		return


# ---------- pre-battle placement ----------

func _screen_to_world(p: Vector2) -> Vector2:
	return Vector2(g.last_mid_world) + (p - Vector2(g.last_mid_screen)) / float(g.last_px)


# The friendly ship under the cursor (id), or "" if none.
func _friendly_at(p: Vector2) -> String:
	var best: float = float(g.SHIP_CLICK_RADIUS)
	var found: String = ""
	var mid_sc: Vector2 = Vector2(g.last_mid_screen)
	var mid_w: Vector2 = Vector2(g.last_mid_world)
	var px: float = float(g.last_px)
	for s_item in (g.fleet as Array):
		var s: Dictionary = s_item
		if not bool(s["alive"]) or bool(g._is_hostile(s)):
			continue
		var d: float = p.distance_to(mid_sc + (Vector2(s["pos"]) - mid_w) * px)
		if d < best:
			best = d
			found = str(s["id"])
	return found


func _centroid(ships: Array) -> Vector2:
	var sum: Vector2 = Vector2.ZERO
	var n: int = 0
	for s_item in ships:
		var s: Dictionary = s_item
		if bool(s["alive"]):
			sum += Vector2(s["pos"])
			n += 1
	return sum / float(maxi(1, n))


# Opens the placement step: the clock stops, friendly ships are pulled into their zone, the panel opens.
func _begin_placement() -> void:
	g.state = "place"
	g.drag_key = ""
	var p_anchor: Vector2 = _centroid(g.friendlies)
	var e_anchor: Vector2 = _centroid(g.hostiles)
	g.place_anchor = p_anchor
	g.place_enemy_anchor = e_anchor
	g.cam_follow = true
	var any_clamped: bool = false
	var custom_f_zones: Array = g.scenario_rt.friendly_zones() if g.scenario_rt != null else []
	for s_item in (g.friendlies as Array):
		var s: Dictionary = s_item
		var before_c: Vector2 = Vector2(s["pos"])
		var after_c: Vector2 = ScenarioDataType.clamp_to_nearest_zone(before_c, custom_f_zones) if not custom_f_zones.is_empty() else DeploymentZoneType.clamp_to(before_c, p_anchor, e_anchor)
		if before_c.distance_squared_to(after_c) > 0.01:
			any_clamped = true
		s["pos"] = after_c
	if any_clamped:
		g._reanchor_formations()
	var corners: Array = g._zone_corners()
	var first_corner_str: String = str(Vector2(corners[0]).round()) if not corners.is_empty() else "none"
	g._log("[color=#aaaaaa]Zone debug: anchor %s, enemy %s, %d corners, first corner %s.[/color]" % [str(p_anchor.round()), str(e_anchor.round()), corners.size(), first_corner_str])
	var p_panel: Control = g.place_panel
	p_panel.visible = true
	# Build 313: Sync placement formation & spacing controls with current starting formation.
	var start_form: Dictionary = {}
	for fs_item in (g.friendlies as Array):
		var f_of: Dictionary = g._formation_of(fs_item as Dictionary)
		if not f_of.is_empty():
			start_form = f_of
			break
	if not start_form.is_empty():
		var sf_type: String = str(start_form.get("type", ""))
		var f_types: Array = g.FORMATION_TYPES
		for fi in range(1, f_types.size()):
			if str((f_types[fi] as Array)[0]) == sf_type:
				if g.place_formation_option != null:
					g.place_formation_option.select(fi - 1)
				break
		if g.place_spacing_spin != null and start_form.has("spacing"):
			g.place_spacing_spin.set_value_no_signal(float(start_form["spacing"]))
	g._log("[color=#9fd8ff]Placement: drag ships inside the zone, or pick a formation & spacing to arrange your selected ships, active group, or fleet immediately. Start battle when ready.[/color]")
	g._update_status()
	g.queue_redraw()


# Moves the selected group (or just the dragged ship) with the cursor. A group moves as a unit: if any
# member would leave the zone, the step is halved until everyone fits, so the formation keeps its shape.
func _drag_placed_ships(world: Vector2) -> void:
	var delta: Vector2 = world - Vector2(g.drag_last)
	g.drag_last = world
	var movers: Array = []
	for key_item in (g.launch_group as Array):
		var s: Dictionary = g._ship(str(key_item))
		if not s.is_empty() and not bool(g._is_hostile(s)):
			movers.append(s)
	if movers.is_empty():
		var single: Dictionary = g._ship(str(g.drag_key))
		if not single.is_empty() and not bool(g._is_hostile(single)):
			movers.append(single)
	var applied_step: Vector2 = Vector2.ZERO
	var custom_drag_zones: Array = g.scenario_rt.friendly_zones() if g.scenario_rt != null else []
	var p_anchor: Vector2 = Vector2(g.place_anchor)
	var e_anchor: Vector2 = Vector2(g.place_enemy_anchor)
	if movers.size() == 1:
		var only: Dictionary = movers[0]
		var old_p: Vector2 = Vector2(only["pos"])
		var new_p: Vector2 = ScenarioDataType.clamp_to_nearest_zone(old_p + delta, custom_drag_zones) if not custom_drag_zones.is_empty() else DeploymentZoneType.clamp_to(old_p + delta, p_anchor, e_anchor)
		only["pos"] = new_p
		applied_step = new_p - old_p
	elif movers.size() > 1:
		var step: Vector2 = delta
		var fits: bool = false
		for _i in range(8):
			fits = true
			for s_item in movers:
				var s: Dictionary = s_item
				var cand_p: Vector2 = Vector2(s["pos"]) + step
				var inside: bool = ScenarioDataType.contains_any_zone(cand_p, custom_drag_zones) if not custom_drag_zones.is_empty() else DeploymentZoneType.contains(cand_p, p_anchor, e_anchor)
				if not inside:
					fits = false
					break
			if fits:
				break
			step *= 0.5
		if not fits:
			step = Vector2.ZERO
		for s_item2 in movers:
			var s2: Dictionary = s_item2
			s2["pos"] = Vector2(s2["pos"]) + step
		applied_step = step
	# Build 95: keep formation anchors in sync when dragging during placement so ships never show
	# tether lines back to their start positions or try to fly back when battle begins.
	if applied_step.length_squared() > 0.000001:
		var moved_ids: Dictionary = {}
		var touched_fids: Dictionary = {}
		for s_item3 in movers:
			var s3: Dictionary = s_item3
			moved_ids[str(s3["id"])] = true
			var mf: int = int(s3.get("formation_id", 0))
			if mf > 0:
				touched_fids[mf] = true
		var forms: Dictionary = g.formations
		for tfid in touched_fids.keys():
			if not forms.has(tfid):
				continue
			var form: Dictionary = forms[tfid]
			var f_members: Array = g._formation_members(form, g.ship_index)
			var all_moved: bool = not f_members.is_empty()
			for fm_item in f_members:
				var fm: Dictionary = fm_item
				if not moved_ids.has(str(fm["id"])):
					all_moved = false
					break
			if all_moved:
				var anc: Dictionary = form.get("anchor", {})
				if not anc.is_empty():
					anc["pos"] = Vector2(anc["pos"]) + applied_step
			else:
				# Dragging a single ship or subset away detaches it from the old starting formation.
				for fm_item2 in f_members:
					var fm2: Dictionary = fm_item2
					if moved_ids.has(str(fm2["id"])):
						g._leave_formation(fm2)
	g.queue_redraw()


# Lays a formation out around origin. The shape is kept: the origin is moved inside the zone, then the
# spacing is shrunk until every ship fits. Ships are never squashed onto the zone edge, so they cannot overlap.
func _fit_formation(offsets: Array, origin: Vector2, facing: float) -> Array:
	var spacing_scale: float = 1.0
	var p_anchor: Vector2 = Vector2(g.place_anchor)
	var e_anchor: Vector2 = Vector2(g.place_enemy_anchor)
	var custom_fit_zones: Array = g.scenario_rt.friendly_zones() if g.scenario_rt != null else []
	for _attempt in range(20):
		var pts: Array = []
		var all_in: bool = true
		for o in offsets:
			var p: Vector2 = origin + (o as Vector2).rotated(facing) * spacing_scale
			pts.append(p)
			var p_in: bool = ScenarioDataType.contains_any_zone(p, custom_fit_zones) if not custom_fit_zones.is_empty() else DeploymentZoneType.contains(p, p_anchor, e_anchor)
			if not p_in:
				all_in = false
		if all_in:
			return pts
		spacing_scale *= 0.9
	var fallback: Array = []
	for o in offsets:
		var raw_p: Vector2 = origin + (o as Vector2).rotated(facing) * spacing_scale
		fallback.append(ScenarioDataType.clamp_to_nearest_zone(raw_p, custom_fit_zones) if not custom_fit_zones.is_empty() else DeploymentZoneType.clamp_to(raw_p, p_anchor, e_anchor))
	return fallback


# Build 313: Resolve the friendly ships that placement formation/spacing applies to:
# 1) Selected multi-ship launch_group (>= 2), else 2) Selected ship's control group (>= 2),
# else 3) Entire living friendly fleet. Places the preferred lead/selected ship at index 0.
func _placement_target_ships() -> Array:
	var members: Array = []
	var sel_id: String = str(g.selected_ship)
	for key_item in (g.launch_group as Array):
		var s: Dictionary = g._ship(str(key_item))
		if not s.is_empty() and bool(s["alive"]) and not bool(g._is_hostile(s)):
			members.append(s)
	var target_gn: int = 0
	if members.size() < 2 and sel_id != "":
		target_gn = ControlGroupsType.group_of(g.control_groups, sel_id)
		if target_gn > 0:
			members.clear()
			for gk in ((g.control_groups as Dictionary).get(target_gn, []) as Array):
				var gs: Dictionary = g._ship(str(gk))
				if not gs.is_empty() and bool(gs["alive"]) and not bool(g._is_hostile(gs)):
					members.append(gs)
	if members.size() < 2:
		members.clear()
		for fs_item in (g.friendlies as Array):
			var fs: Dictionary = fs_item
			if bool(fs.get("alive", false)) and not bool(g._is_hostile(fs)):
				members.append(fs)
	if members.size() >= 2:
		var pref_id: String = ""
		if target_gn > 0:
			pref_id = str((g.group_leads as Dictionary).get(target_gn, ""))
		if pref_id == "":
			pref_id = sel_id
		if pref_id != "":
			for idx in range(1, members.size()):
				if str((members[idx] as Dictionary).get("id", "")) == pref_id:
					var guide_s: Dictionary = members[idx]
					members.remove_at(idx)
					members.insert(0, guide_s)
					break
	return members


# Places the selected ships (or active group / whole fleet) in the chosen formation and spacing.
func _on_place_form_pressed() -> void:
	if str(g.state) != "place":
		return
	var members: Array = _placement_target_ships()
	if members.size() < 2:
		return
	var f_opt: OptionButton = g.place_formation_option
	var f_types: Array = g.FORMATION_TYPES
	var f_idx: int = clampi(f_opt.selected + 1, 1, f_types.size() - 1)
	var f_type: String = str((f_types[f_idx] as Array)[0])
	var sp_spin: SpinBox = g.place_spacing_spin
	var spacing: float = float(sp_spin.value)
	var guide: Dictionary = members[0]
	var offsets: Array = FormationPlannerType.slot_offsets(f_type, members.size(), spacing)
	var form_zones: Array = g.scenario_rt.friendly_zones() if g.scenario_rt != null else []
	var origin: Vector2 = ScenarioDataType.clamp_to_nearest_zone(Vector2(guide["pos"]), form_zones) if not form_zones.is_empty() else DeploymentZoneType.clamp_to(Vector2(guide["pos"]), Vector2(g.place_anchor), Vector2(g.place_enemy_anchor))
	var placed: Array = _fit_formation(offsets, origin, float(guide["facing"]))
	for k in range(members.size()):
		(members[k] as Dictionary)["pos"] = placed[k]
	g._form_up(members, f_type, spacing, true)
	var member_ids: Dictionary = {}
	for s_item in members:
		var sm: Dictionary = s_item
		sm["formation_settled"] = true
		member_ids[str(sm["id"])] = true
	# Build 313: Persist chosen formation & spacing into battle controls and control-group layouts
	# so Start Battle preserves the exact setting for every affected group/fleet.
	if g.formation_option != null:
		g.formation_option.select(f_idx)
	if g.formation_spacing_spin != null:
		g.formation_spacing_spin.set_value_no_signal(spacing)
	var cgroups: Dictionary = g.control_groups
	var grp_layouts: Dictionary = g.group_formation_layouts
	for gn_raw in cgroups.keys():
		var gn: int = int(gn_raw)
		var g_list: Array = cgroups[gn_raw] as Array
		var alive_in_g: int = 0
		var all_in_members: bool = true
		for gk in g_list:
			var gs: Dictionary = g._ship(str(gk))
			if gs.is_empty() or not bool(gs.get("alive", false)):
				continue
			alive_in_g += 1
			if not member_ids.has(str(gk)):
				all_in_members = false
				break
		if alive_in_g >= 2 and all_in_members:
			grp_layouts[gn] = {"type": f_type, "spacing": spacing}
	g._log("Placed %d ships in %s (%.0f hx spacing), guided by %s." % [members.size(), str(g._formation_name(f_type)).to_lower(), spacing, str(guide["name"])])
	g.queue_redraw()


# Ends placement: the flagship is the ship at #1 in the deployment list (the first living friendly).
func _on_start_battle_pressed() -> void:
	if str(g.state) != "place":
		return
	g.state = "plan"
	g.drag_key = ""
	var p_panel: Control = g.place_panel
	p_panel.visible = false
	g._split_formations_by_groups()
	g._reanchor_formations()
	g._log("[color=green]Battle begins. Planning turn 1.[/color]")
	g._update_status()
	g.queue_redraw()


func _try_select_missile(mouse: Vector2) -> bool:
	var mid_sc: Vector2 = Vector2(g.last_mid_screen)
	var mid_w: Vector2 = Vector2(g.last_mid_world)
	var px: float = float(g.last_px)
	for m_item in (g.missiles as Array):
		var m: Dictionary = m_item
		if bool(m["dead"]) or (bool(g._is_hostile_salvo(m)) and not bool(g._detected(m))):
			continue
		var ms: Vector2 = mid_sc + (Vector2(m["pos"]) - mid_w) * px
		if ms.distance_to(mouse) < 20.0:
			g.selected_id = int(m["id"])
			g.selection_focus = "salvo"
			var det: String = " (detected)" if bool(g._detected(m)) else ""
			g._log("Selected salvo #%d: %d missiles%s." % [int(m["id"]), int(m["n"]), det])
			g._update_status()
			g.queue_redraw()
			return true
	return false


func _wheel_click(mouse: Vector2, drift_pivot: bool = false) -> bool:
	var helm: Dictionary = g._helm_ship()
	var ship_screen: Vector2 = Vector2(g.last_mid_screen) + (Vector2(helm["pos"]) - Vector2(g.last_mid_world)) * float(g.last_px)
	var d: Vector2 = mouse - ship_screen
	if d.length() <= 10.0 or d.length() >= float(g.WHEEL_R) + 25.0:
		return false
	g._detach_solo()
	helm = g._helm_ship()
	var deg: int = roundi(rad_to_deg(d.angle()))
	# Group order: the heading goes to the formation guide (the others keep station), or to every
	# ship in a linked group, or to the selected ship.
	var ships: Array = g._move_group()
	var coasting_any: bool = drift_pivot
	for ship_item in ships:
		var ship: Dictionary = ship_item
		ship["plan_facing"] = deg_to_rad(float(deg))
		# Steering by hand cancels a move order and any queued waypoints.
		ship.erase("dest")
		ship.erase("waypoints")
		if drift_pivot:
			if float(ship.get("plan_thrust", 0.0)) > 0.01:
				ship["pre_coast_thrust"] = float(ship["plan_thrust"])
			ship["coast"] = true
			var sid: String = str(ship.get("id", ""))
			if sid.begins_with("formation-"):
				var form_d: Dictionary = (g.formations as Dictionary).get(int(sid.trim_prefix("formation-")), {})
				for fm_item in g._formation_members(form_d, g.ship_index):
					var fm: Dictionary = fm_item
					if bool(fm.get("alive", false)) and str(g._disabled_reason(fm)) == "":
						if float(fm.get("plan_thrust", 0.0)) > 0.01:
							fm["pre_coast_thrust"] = float(fm["plan_thrust"])
						fm["coast"] = true
						fm.erase("dest")
						fm.erase("waypoints")
		elif bool(ship.get("coast", false)):
			coasting_any = true
	var form_of: Dictionary = g._formation_of(helm)
	if coasting_any:
		if not form_of.is_empty():
			g._log("Formation drift-pivot planned: %d deg (holding vector, guide %s)." % [deg, str(helm["name"])])
		elif ships.size() > 1:
			g._log("Group drift-pivot planned: %d deg (holding vector) for %s." % [deg, str(g._ship_names(ships))])
		else:
			g._log("Drift-pivot planned: %d deg (holding vector)." % deg)
	else:
		if not form_of.is_empty():
			g._log("Formation heading planned: %d deg (guide %s)." % [deg, str(helm["name"])])
		elif ships.size() > 1:
			g._log("Group heading planned: %d deg for %s." % [deg, str(g._ship_names(ships))])
		else:
			g._log("Heading planned: %d deg." % deg)
	if drift_pivot:
		g._update_status()
	g.queue_redraw()
	return true


func _on_chip_input(event: InputEvent, number: int) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		g._clear_group(number)
		g.accept_event()


func _box_select(mode: String = "replace") -> void:
	var rect: Rect2 = Rect2(Vector2(g.box_start), Vector2(g.box_end) - Vector2(g.box_start)).abs()
	var found: Array[String] = []
	var mid_sc: Vector2 = Vector2(g.last_mid_screen)
	var mid_w: Vector2 = Vector2(g.last_mid_world)
	var px: float = float(g.last_px)
	for ship_item in (g.friendlies as Array):
		var ship: Dictionary = ship_item
		var key: String = str(ship["id"])
		if not bool(ship["alive"]):
			continue
		var sc: Vector2 = mid_sc + (Vector2(ship["pos"]) - mid_w) * px
		if rect.has_point(sc):
			found.append(key)
	var alive: Dictionary = g._alive_map()
	var res: Dictionary = ControlGroupsType.apply_box_selection(g.launch_group, str(g.selected_ship), found, mode, alive)
	var next_sel: Array = res["selection"]
	var next_focus: String = str(res["focus"])
	var action: String = str(res["action"])
	if found.is_empty() and mode == "replace":
		g._set_launch_group([])
		g._log("Box selection found no friendly ships.")
		g._update_status()
		return
	g._set_launch_group(next_sel)
	if next_focus != "":
		g.selected_ship = next_focus
	g.solo_pick = ""
	g.selection_focus = "ship"
	var lgroup: Array = g.launch_group
	if not lgroup.is_empty():
		var hship: Dictionary = g._helm_ship()
		var t_slider: Range = g.thrust_slider
		t_slider.set_value_no_signal(clampf(float(hship["plan_thrust"]) * float(hship["max_speed"]) / maxf(0.001, float(g._group_slowest())) * 100.0, 0.0, 100.0))
		g._sync_launch_spin(int(g._current_launch_capacity()), true)
	if mode == "remove":
		if action == "removed":
			g._log("[color=#9fd8ff]Box removed %d ship%s (%d selected).[/color]" % [found.size(), "" if found.size() == 1 else "s", lgroup.size()])
	elif mode == "add":
		if action == "added":
			g._log("[color=#9fd8ff]Box added: %s (%d selected).[/color]" % [str(g._group_names(found)), lgroup.size()])
	else:
		g._log("[color=#9fd8ff]Box selected: %s.[/color]" % str(g._group_names(lgroup)))
	g._update_status()


func _input(event: InputEvent) -> void:
	# Build 123/141: Global ESC priority for SettingsOverlay & PauseMenuOverlay, and block tactical hotkeys outside tactical mode.
	if SettingsOverlayType.is_open():
		if SettingsOverlayType.is_capturing_hotkey():
			return
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_ESCAPE:
			if g.settings_ui != null:
				g.settings_ui.close_modal()
			g.get_viewport().set_input_as_handled()
		return
	if SaveBrowserOverlayType.is_open():
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_ESCAPE:
			if g.save_browser_ui != null:
				g.save_browser_ui.close_modal()
			g.get_viewport().set_input_as_handled()
		return
	if GlossaryOverlayType.is_open():
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
			var g_kc: int = (event as InputEventKey).keycode
			if g_kc == KEY_ESCAPE or g_kc == KEY_F1:
				if g.glossary_ui != null:
					g.glossary_ui.close_modal()
				g.get_viewport().set_input_as_handled()
		return
	if PauseMenuOverlayType.is_open():
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_ESCAPE:
			if g.pause_menu_ui != null:
				g.pause_menu_ui.close_menu()
			g.get_viewport().set_input_as_handled()
		return
	# Build 370: Global F1 Naval CIC Glossary toggle (works in both Tactical Battle and 4X Strategic Map).
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_F1:
		if not _typing_in_field():
			g.toggle_glossary()
			g.get_viewport().set_input_as_handled()
			return
	if (g.main_menu_ui != null and bool(g.main_menu_ui.visible)) or (g.strategic_ui != null and bool(g.strategic_ui.visible)):
		return
	if not (event is InputEventKey):
		return
	var kev: InputEventKey = event as InputEventKey
	# While a number or text box has focus, the keyboard belongs to it: no map hotkeys.
	if _typing_in_field():
		if kev.pressed and not kev.echo and kev.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			# Enter (SpinBox applies the value first) or Escape: hand the keyboard back to the map.
			var focused: Control = g.get_viewport().gui_get_focus_owner()
			if focused != null:
				focused.call_deferred("release_focus")
		return
	# Camera pan keys belong to the camera when no box is being typed in: take them away from UI focus.
	if not (g.wardroom_popup != null and bool(g.wardroom_popup.visible)):
		if GameSettingsType.hotkey_matches(kev, "cam_left") or GameSettingsType.hotkey_matches(kev, "cam_right") or GameSettingsType.hotkey_matches(kev, "cam_up") or GameSettingsType.hotkey_matches(kev, "cam_down"):
			var holder: Control = g.get_viewport().gui_get_focus_owner()
			if holder != null:
				holder.release_focus()
			g.get_viewport().set_input_as_handled()
			return
	var cur_state: String = str(g.state)
	if g.deploy_popup != null and bool(g.deploy_popup.visible):
		if kev.pressed and not kev.echo and kev.keycode == KEY_ESCAPE:
			g.deploy_popup.hide()
			g.get_viewport().set_input_as_handled()
		return
	if g.wardroom_popup != null and bool(g.wardroom_popup.visible):
		if kev.pressed and not kev.echo and kev.keycode == KEY_ESCAPE:
			g.wardroom_popup.hide()
			g.get_viewport().set_input_as_handled()
		return
	if cur_state == "edit_scenario":
		if kev.pressed and not kev.echo and kev.keycode == KEY_Z and (kev.ctrl_pressed or kev.meta_pressed):
			if g.scenario_editor != null:
				g.scenario_editor.undo()
			g.get_viewport().set_input_as_handled()
		return
	if kev.pressed and not kev.echo and GameSettingsType.hotkey_matches(kev, "commit_turn"):
		if not bool(g.replay_mode):
			if bool(g.approach_active) and (cur_state == "exec" or cur_state == "plan"):
				g._stop_approach("Space pressed", cur_state == "exec")
			elif cur_state == "plan":
				g._on_commit()
			elif cur_state == "exec":
				g._on_commit_or_pause()
			elif cur_state == "pause":
				g._on_resume()
		g.get_viewport().set_input_as_handled()
		return
	if kev.pressed and not kev.echo and GameSettingsType.hotkey_matches(kev, "fire_salvo"):
		if not bool(g.replay_mode) and cur_state == "plan":
			g._on_launch()
		g.get_viewport().set_input_as_handled()
		return
	# Build 407 (Packet 10): 12 core remappable tactical combat hotkeys.
	if kev.pressed and not kev.echo and not bool(g.replay_mode):
		if GameSettingsType.hotkey_matches(kev, "broadside"):
			if cur_state == "plan":
				g._on_broadside()
			g.get_viewport().set_input_as_handled()
			return
		if GameSettingsType.hotkey_matches(kev, "swap_broadside"):
			if cur_state == "plan":
				g._on_swap_broadside()
			g.get_viewport().set_input_as_handled()
			return
		if GameSettingsType.hotkey_matches(kev, "wedge_port") or GameSettingsType.hotkey_matches(kev, "wedge_stbd") or GameSettingsType.hotkey_matches(kev, "wedge_level"):
			if cur_state == "plan" or cur_state == "pause":
				var w_side: String = "port" if GameSettingsType.hotkey_matches(kev, "wedge_port") else ("starboard" if GameSettingsType.hotkey_matches(kev, "wedge_stbd") else "")
				for sh_w in (g._posture_ships() as Array):
					var shd: Dictionary = sh_w as Dictionary
					if not shd.is_empty() and bool(shd.get("alive", false)):
						g._order_wedge(shd, w_side)
				g._update_status()
				g.queue_redraw()
			g.get_viewport().set_input_as_handled()
			return
		if GameSettingsType.hotkey_matches(kev, "toggle_coast"):
			if cur_state == "plan":
				g._on_toggle_coast()
			g.get_viewport().set_input_as_handled()
			return
		if GameSettingsType.hotkey_matches(kev, "toggle_silent"):
			if cur_state == "plan":
				g._on_silent_pressed()
			g.get_viewport().set_input_as_handled()
			return
		if GameSettingsType.hotkey_matches(kev, "cycle_ew_mode"):
			if cur_state == "plan" or cur_state == "pause":
				var act_ew: Dictionary = g._active_friendly()
				if not act_ew.is_empty() and bool(act_ew.get("alive", false)):
					var cur_ew: String = DefenseResolverType.ew_mode(act_ew)
					var ew_modes: Array = DefenseResolverType.EW_MODES
					var ew_i: int = ew_modes.find(cur_ew)
					var nxt_ew: String = str(ew_modes[(ew_i + 1) % ew_modes.size()])
					g.sensor_contact_ops._set_ew_mode(nxt_ew)
			g.get_viewport().set_input_as_handled()
			return
		if GameSettingsType.hotkey_matches(kev, "pod_roll_ignite"):
			var sel_p: Array = g._selected_friendly_keys()
			var staged_p: Dictionary = g.pod_ops.staged_pod_summary("friendly", sel_p) if g.pod_ops != null else {}
			var has_staged: bool = int(staged_p.get("fleet_pods", 0)) > 0
			if (cur_state == "pause" or cur_state == "exec" or kev.shift_pressed) and has_staged:
				g._on_ignite_pods_pressed()
			elif cur_state == "plan":
				var af_p: Dictionary = g._active_friendly()
				var can_roll: bool = not af_p.is_empty() and bool(af_p.get("pod_layer", false)) and int(af_p.get("pods_left", 0)) > 0
				if can_roll:
					g._on_roll_pods_pressed()
				elif has_staged:
					g._on_ignite_pods_pressed()
			g.get_viewport().set_input_as_handled()
			return
		if GameSettingsType.hotkey_matches(kev, "undo_waypoint"):
			if cur_state == "plan" and g.formation_ops != null:
				g.formation_ops._undo_last_waypoint()
			g.get_viewport().set_input_as_handled()
			return
		if GameSettingsType.hotkey_matches(kev, "prev_ship"):
			g._cycle_friendly_ship(-1)
			g.get_viewport().set_input_as_handled()
			return
		if GameSettingsType.hotkey_matches(kev, "next_ship"):
			g._cycle_friendly_ship(1)
			g.get_viewport().set_input_as_handled()
			return
	if kev.pressed and not kev.echo and GameSettingsType.hotkey_matches(kev, "next_incoming"):
		g._select_next()
		g.get_viewport().set_input_as_handled()
		return
	if kev.pressed and not kev.echo and GameSettingsType.hotkey_matches(kev, "follow_camera"):
		g.cam_follow = true
		g.queue_redraw()
		g.get_viewport().set_input_as_handled()
		return
	if kev.pressed and not kev.echo and GameSettingsType.hotkey_matches(kev, "cycle_map_view"):
		g._cycle_map_preset()
		g.get_viewport().set_input_as_handled()
		return
	if kev.pressed and not kev.echo and GameSettingsType.hotkey_matches(kev, "toggle_clear_view"):
		g._toggle_clear_view()
		g.get_viewport().set_input_as_handled()
		return
	if not kev.echo and GameSettingsType.hotkey_matches(kev, "peek_arcs"):
		g.queue_redraw()
		return
	if kev.pressed and not kev.echo and GameSettingsType.hotkey_matches(kev, "toggle_sfx"):
		if g.tactical_audio != null:
			var next_sfx: bool = not bool(g.tactical_audio.enabled)
			g.tactical_audio.set_enabled(next_sfx)
			if g.audio_check != null:
				g.audio_check.set_pressed_no_signal(next_sfx)
			g._log("[color=#9fd8ff]Tactical SFX %s.[/color]" % ("unmuted" if next_sfx else "muted"))
		g.get_viewport().set_input_as_handled()
		return
	# Build 93/141: Remappable game execution speed down/up (0.5x / 1x / 2x / 4x).
	if kev.pressed and not kev.echo and (GameSettingsType.hotkey_matches(kev, "speed_down") or GameSettingsType.hotkey_matches(kev, "speed_up")):
		var choices: Array = g.SPEED_CHOICES
		var cur_i: int = choices.find(float(g.sim_speed))
		if cur_i < 0:
			cur_i = 0
		var delta_i: int = 1 if GameSettingsType.hotkey_matches(kev, "speed_up") else -1
		var next_i: int = clampi(cur_i + delta_i, 0, choices.size() - 1)
		if next_i != cur_i:
			g._set_sim_speed(float(choices[next_i]), "hotkey")
		g.get_viewport().set_input_as_handled()
		return
	# Build 82/123: Escape cancels aiming first, closes open tactical popups next, or opens Game Menu.
	if kev.pressed and not kev.echo and kev.keycode == KEY_ESCAPE:
		if bool(g.blind_aiming) or bool(g.fire_aiming) or bool(g.probe_aiming) or bool(g.board_aiming):
			g.blind_aiming = false
			g.fire_aiming = false
			g.probe_aiming = false
			g.board_aiming = false
			g.move_pending = false
			g._log("Aiming cancelled.")
			g._update_status()
			g.queue_redraw()
			g.get_viewport().set_input_as_handled()
			return
		if g.deploy_popup != null and bool(g.deploy_popup.visible):
			g.deploy_popup.hide()
			g.get_viewport().set_input_as_handled()
			return
		if g.wardroom_popup != null and bool(g.wardroom_popup.visible):
			g.wardroom_popup.hide()
			g.get_viewport().set_input_as_handled()
			return
		if g.intel_briefing_panel != null and bool(g.intel_briefing_panel.visible):
			g.intel_briefing_panel.visible = false
			g.get_viewport().set_input_as_handled()
			return
		if g.orders_drawer_panel != null and bool(g.orders_drawer_panel.visible):
			if g.tactical_hud_ops != null:
				g.tactical_hud_ops.close_orders_drawer()
			else:
				g.orders_drawer_panel.visible = false
			g.get_viewport().set_input_as_handled()
			return
		g.strategic_bridge_ops._open_pause_menu("tactical")
		g.get_viewport().set_input_as_handled()
		return
	if kev.pressed and not kev.echo and ControlGroupsType.digit_for_keycode(kev.keycode) > 0:
		var number: int = ControlGroupsType.digit_for_keycode(kev.keycode)
		if kev.ctrl_pressed or kev.meta_pressed:
			g._assign_group(number)
		elif kev.alt_pressed:
			g._clear_group(number)
		else:
			g._recall_group(number)
		g.get_viewport().set_input_as_handled()


# True while the keyboard focus is in a box you type into (a SpinBox's text field or a LineEdit).
func _typing_in_field() -> bool:
	var focused: Control = g.get_viewport().gui_get_focus_owner()
	return focused is LineEdit or focused is TextEdit
