# Build 127 (Phase 3 — Star System View: Option A Strategic Orbital Orrery).
# Full-bleed 2D vector CIC orbital orrery control reusing StrategicMapUI's top ribbon,
# Left Fleet Inspector, Bottom System Dock, and Right-Click BuLog QuickConvoyModal.
class_name StarSystemView
extends Control

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const MilspecPanelType = preload("res://scripts/ui/milspec_panel.gd")
const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const SystemOrreryDataType = preload("res://scripts/strategic/system_orrery_data.gd")

signal exit_to_galaxy()
signal jump_to_system(target_sys_id: String)
signal fleet_selected(fleet_id: String)
signal system_body_selected(sys_id: String, body_info: Dictionary)
signal context_menu_requested(screen_pos: Vector2, kind: String, target_id: String)
signal empty_clicked()

const ZOOM_MIN := 0.58
const ZOOM_MAX := 2.40

var state: StrategicStateType = null
var active_sys_id: String = ""
var orrery: Dictionary = {}
var live_entities: Dictionary = {}

var selected_fleet_id: String = ""
var selected_body_id: String = ""
var hover_exit_id: String = ""
var hover_fleet_id: String = ""
var hover_install_id: String = ""
var hover_planet_id: String = ""
var hover_wormhole: bool = false

var show_orbits: bool = true
var show_traffic: bool = true
var show_hyper_limit: bool = true

var cam_center: Vector2 = Vector2.ZERO
var cam_zoom: float = 1.0
var target_cam_zoom: float = 1.0
var dragging: bool = false
var anim_time: float = 0.0
var _zoom_out_notches: int = 0
var _stars_bg: Array = []

var breadcrumb_panel: MilspecPanelType = null
var back_btn: Button = null
var sys_title_lbl: Label = null
var toggles_panel: MilspecPanelType = null
var btn_orbits: Button = null
var btn_traffic: Button = null
var btn_hyper: Button = null
var btn_center: Button = null


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	_seed_bg_stars()
	_build_overlay_bars()
	refresh_cic_theme()


func _seed_bg_stars() -> void:
	_stars_bg.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1271905
	for _i in range(110):
		_stars_bg.append({
			"nx": rng.randf(),
			"ny": rng.randf(),
			"sz": rng.randf_range(0.8, 2.0),
			"al": rng.randf_range(0.10, 0.36),
		})


func _build_overlay_bars() -> void:
	if breadcrumb_panel != null:
		return
	# Top-left breadcrumb & system telemetry badge (sits cleanly below StrategicMapUI top_bar)
	breadcrumb_panel = MilspecPanelType.new(true, true, 10.0, 6.0)
	breadcrumb_panel.anchor_left = 0.0
	breadcrumb_panel.anchor_top = 0.0
	breadcrumb_panel.offset_left = 10.0
	breadcrumb_panel.offset_top = 58.0
	breadcrumb_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(breadcrumb_panel)

	var b_row := HBoxContainer.new()
	b_row.add_theme_constant_override("separation", 10)
	breadcrumb_panel.add_child(b_row)

	back_btn = Button.new()
	back_btn.text = "← GALAXY [M]"
	back_btn.custom_minimum_size = Vector2(126.0, 26.0)
	back_btn.tooltip_text = "Return to the 4X Galaxy Map (M or zoom out)"
	back_btn.pressed.connect(func() -> void: emit_signal("exit_to_galaxy"))
	b_row.add_child(back_btn)

	var vsep := VSeparator.new()
	b_row.add_child(vsep)

	sys_title_lbl = Label.new()
	sys_title_lbl.text = "STAR SYSTEM ORRERY"
	sys_title_lbl.add_theme_font_size_override("font_size", 13)
	b_row.add_child(sys_title_lbl)

	# Top-right layer toggles: Orbits | Traffic | Hyper-Limit
	toggles_panel = MilspecPanelType.new(false, false, 8.0, 6.0)
	toggles_panel.anchor_left = 1.0
	toggles_panel.anchor_right = 1.0
	toggles_panel.anchor_top = 0.0
	toggles_panel.offset_left = -362.0
	toggles_panel.offset_right = -10.0
	toggles_panel.offset_top = 58.0
	toggles_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(toggles_panel)

	var t_row := HBoxContainer.new()
	t_row.add_theme_constant_override("separation", 6)
	toggles_panel.add_child(t_row)

	btn_orbits = Button.new()
	btn_orbits.text = "Orbits"
	btn_orbits.toggle_mode = true
	btn_orbits.button_pressed = show_orbits
	btn_orbits.custom_minimum_size = Vector2(70.0, 26.0)
	btn_orbits.toggled.connect(func(on: bool) -> void:
		show_orbits = on
		_update_toggle_styles()
		queue_redraw()
	)
	t_row.add_child(btn_orbits)

	btn_traffic = Button.new()
	btn_traffic.text = "Traffic"
	btn_traffic.toggle_mode = true
	btn_traffic.button_pressed = show_traffic
	btn_traffic.custom_minimum_size = Vector2(72.0, 26.0)
	btn_traffic.toggled.connect(func(on: bool) -> void:
		show_traffic = on
		_update_toggle_styles()
		queue_redraw()
	)
	t_row.add_child(btn_traffic)

	btn_hyper = Button.new()
	btn_hyper.text = "Hyper-Limit"
	btn_hyper.toggle_mode = true
	btn_hyper.button_pressed = show_hyper_limit
	btn_hyper.custom_minimum_size = Vector2(102.0, 26.0)
	btn_hyper.toggled.connect(func(on: bool) -> void:
		show_hyper_limit = on
		_update_toggle_styles()
		queue_redraw()
	)
	t_row.add_child(btn_hyper)

	btn_center = Button.new()
	btn_center.text = "Center"
	btn_center.custom_minimum_size = Vector2(68.0, 26.0)
	btn_center.tooltip_text = "Reset system camera"
	btn_center.pressed.connect(func() -> void:
		cam_center = Vector2.ZERO
		target_cam_zoom = _fit_zoom()
		_zoom_out_notches = 0
		queue_redraw()
	)
	t_row.add_child(btn_center)
	_update_toggle_styles()


func _update_toggle_styles() -> void:
	if btn_orbits != null:
		btn_orbits.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", show_orbits))
		btn_orbits.add_theme_stylebox_override("pressed", CicThemeType.make_button_style("pressed", show_orbits))
		btn_orbits.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", show_orbits))
	if btn_traffic != null:
		btn_traffic.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", show_traffic))
		btn_traffic.add_theme_stylebox_override("pressed", CicThemeType.make_button_style("pressed", show_traffic))
		btn_traffic.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", show_traffic))
	if btn_hyper != null:
		btn_hyper.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", show_hyper_limit))
		btn_hyper.add_theme_stylebox_override("pressed", CicThemeType.make_button_style("pressed", show_hyper_limit))
		btn_hyper.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", show_hyper_limit))
	if back_btn != null:
		back_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
		back_btn.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", true))


func refresh_cic_theme() -> void:
	if breadcrumb_panel != null:
		breadcrumb_panel.refresh_cic_theme()
	if toggles_panel != null:
		toggles_panel.refresh_cic_theme()
	if sys_title_lbl != null:
		sys_title_lbl.add_theme_color_override("font_color", CicThemeType.token("text_main"))
	_update_toggle_styles()
	queue_redraw()


func layout_bars(top_offset: float) -> void:
	if breadcrumb_panel != null:
		breadcrumb_panel.offset_top = top_offset
	if toggles_panel != null:
		toggles_panel.offset_top = top_offset


func _fit_zoom() -> float:
	var vp := size if size.x > 64.0 and size.y > 64.0 else Vector2(1280.0, 720.0)
	var hl_r := float(orrery.get("hyper_limit_radius", SystemOrreryDataType.HYPER_LIMIT_RADIUS))
	var avail := minf(vp.x * 0.44, (vp.y - 120.0) * 0.44)
	return clampf(avail / maxf(240.0, hl_r + 54.0), 0.72, 1.35)


func open_system(st: StrategicStateType, sys_id: String, p_selected_fleet_id: String = "") -> void:
	state = st
	active_sys_id = sys_id
	selected_fleet_id = p_selected_fleet_id
	selected_body_id = ""
	hover_exit_id = ""
	hover_fleet_id = ""
	hover_install_id = ""
	hover_planet_id = ""
	hover_wormhole = false
	_zoom_out_notches = 0
	orrery = SystemOrreryDataType.build_system_orrery(state, sys_id)
	cam_center = Vector2.ZERO
	cam_zoom = _fit_zoom()
	target_cam_zoom = cam_zoom
	refresh_from_state()
	visible = true
	queue_redraw()


func close_system() -> void:
	visible = false
	active_sys_id = ""
	orrery = {}
	live_entities = {}
	dragging = false
	_zoom_out_notches = 0


func refresh_from_state() -> void:
	if state == null or active_sys_id == "" or not state.systems.has(active_sys_id):
		return
	orrery = SystemOrreryDataType.build_system_orrery(state, active_sys_id)
	live_entities = SystemOrreryDataType.collect_live_entities(state, active_sys_id, orrery, anim_time)
	if sys_title_lbl != null:
		var sname := str(orrery.get("system_name", active_sys_id)).to_upper()
		var ow := str(orrery.get("owner", ""))
		var ow_lbl := "UNCLAIMED" if ow == "" else str((StrategicStateType.FACTION_DEFS.get(ow, {}) as Dictionary).get("short", ow.to_upper()))
		var hl_lm := float(orrery.get("hyper_limit_lm", 20.0))
		sys_title_lbl.text = "%s SYSTEM  ·  %s  ·  HYPER-LIMIT %.1f LM" % [sname, ow_lbl, hl_lm]
	queue_redraw()


func _process(delta: float) -> void:
	if not visible or state == null or active_sys_id == "":
		return
	anim_time += delta
	if absf(cam_zoom - target_cam_zoom) > 0.0008:
		cam_zoom = lerpf(cam_zoom, target_cam_zoom, 1.0 - exp(-12.0 * delta))
		if absf(cam_zoom - target_cam_zoom) <= 0.0008:
			cam_zoom = target_cam_zoom
	live_entities = SystemOrreryDataType.collect_live_entities(state, active_sys_id, orrery, anim_time)
	queue_redraw()


func _world_to_screen(w: Vector2) -> Vector2:
	return size * 0.5 + (w - cam_center) * cam_zoom


func _screen_to_world(s: Vector2) -> Vector2:
	return (s - size * 0.5) / maxf(0.05, cam_zoom) + cam_center


func _pick_exit_at(mpos: Vector2) -> String:
	if not show_hyper_limit:
		return ""
	for ex_item in (orrery.get("hyper_exits", []) as Array):
		var ex: Dictionary = ex_item
		var p := _world_to_screen(Vector2(ex["anchor"]))
		if p.distance_to(mpos) <= 28.0:
			return str(ex["to_id"])
	return ""


func _pick_fleet_at(mpos: Vector2) -> String:
	var best_id := ""
	var best_d := 22.0
	for f_item in (live_entities.get("fleets", []) as Array):
		var fd: Dictionary = f_item
		var p := _world_to_screen(Vector2(fd["pos"]))
		var d := p.distance_to(mpos)
		if d < best_d:
			best_d = d
			best_id = str(fd["id"])
	return best_id


func _pick_install_at(mpos: Vector2) -> Dictionary:
	for inst_item in (orrery.get("installations", []) as Array):
		var inst: Dictionary = inst_item
		var p := _world_to_screen(Vector2(inst["pos"]))
		if p.distance_to(mpos) <= 18.0:
			return inst
	return {}


func _pick_planet_at(mpos: Vector2) -> Dictionary:
	for p_item in (orrery.get("planets", []) as Array):
		var pd: Dictionary = p_item
		var p := _world_to_screen(SystemOrreryDataType.planet_pos_at(pd, anim_time))
		var hit_r := maxf(14.0, float(pd.get("radius", 8.0)) * cam_zoom + 6.0)
		if p.distance_to(mpos) <= hit_r:
			return pd
	return {}


func _is_over_wormhole(mpos: Vector2) -> bool:
	var wh: Dictionary = orrery.get("wormhole_node", {})
	if wh.is_empty():
		return false
	return _world_to_screen(Vector2(wh["pos"])).distance_to(mpos) <= 24.0


func _gui_input(event: InputEvent) -> void:
	if not visible or state == null or active_sys_id == "":
		return
	if event is InputEventMagnifyGesture:
		var mg := event as InputEventMagnifyGesture
		target_cam_zoom = clampf(target_cam_zoom * mg.factor, ZOOM_MIN, ZOOM_MAX)
		if mg.factor < 1.0 and target_cam_zoom <= ZOOM_MIN + 0.02:
			emit_signal("exit_to_galaxy")
		queue_redraw()
		accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_out_notches = 0
			var z_step := pow(1.10, maxf(0.25, mb.factor))
			target_cam_zoom = clampf(target_cam_zoom * z_step, ZOOM_MIN, ZOOM_MAX)
			queue_redraw()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			if target_cam_zoom <= ZOOM_MIN + 0.04:
				_zoom_out_notches += 1
				if _zoom_out_notches >= 2:
					_zoom_out_notches = 0
					emit_signal("exit_to_galaxy")
			else:
				var z_step_d := pow(1.10, maxf(0.25, mb.factor))
				target_cam_zoom = clampf(target_cam_zoom / z_step_d, ZOOM_MIN, ZOOM_MAX)
			queue_redraw()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			dragging = mb.pressed
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if mb.shift_pressed:
				dragging = true
				accept_event()
				return
			# 1. Hyper-lane Exit Arrow -> Jump directly to neighboring Star System View
			var hit_exit := _pick_exit_at(mb.position)
			if hit_exit != "":
				emit_signal("jump_to_system", hit_exit)
				accept_event()
				return
			# 2. Fleet -> Select fleet in Left Fleet Inspector
			var hit_flt := _pick_fleet_at(mb.position)
			if hit_flt != "":
				selected_fleet_id = hit_flt
				selected_body_id = ""
				emit_signal("fleet_selected", hit_flt)
				queue_redraw()
				accept_event()
				return
			# 3. Wormhole Junction / Terminus
			if _is_over_wormhole(mb.position):
				var wh: Dictionary = orrery.get("wormhole_node", {})
				selected_body_id = str(wh.get("id", ""))
				emit_signal("system_body_selected", active_sys_id, {"kind": "wormhole", "name": str(wh.get("name", "Wormhole")), "data": wh})
				queue_redraw()
				accept_event()
				return
			# 4. Orbital Installation
			var hit_inst := _pick_install_at(mb.position)
			if not hit_inst.is_empty():
				selected_body_id = str(hit_inst.get("id", ""))
				emit_signal("system_body_selected", active_sys_id, {"kind": str(hit_inst.get("kind", "installation")), "name": str(hit_inst.get("name", "Installation")), "data": hit_inst})
				queue_redraw()
				accept_event()
				return
			# 5. Planet
			var hit_pl := _pick_planet_at(mb.position)
			if not hit_pl.is_empty():
				selected_body_id = str(hit_pl.get("id", ""))
				emit_signal("system_body_selected", active_sys_id, {"kind": "planet", "name": str(hit_pl.get("name", "Planet")), "summary": SystemOrreryDataType.planet_summary(hit_pl), "data": hit_pl})
				queue_redraw()
				accept_event()
				return
			# 6. Empty space -> Retract panels cleanly
			selected_body_id = ""
			emit_signal("empty_clicked")
			queue_redraw()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			dragging = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			var r_flt := _pick_fleet_at(mb.position)
			if r_flt != "":
				emit_signal("context_menu_requested", get_global_mouse_position(), "fleet", r_flt)
			else:
				emit_signal("context_menu_requested", get_global_mouse_position(), "system", active_sys_id)
			accept_event()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if dragging:
			cam_center -= mm.relative / maxf(0.05, cam_zoom)
			queue_redraw()
			accept_event()
		else:
			hover_exit_id = _pick_exit_at(mm.position)
			hover_fleet_id = _pick_fleet_at(mm.position)
			var hi := _pick_install_at(mm.position)
			hover_install_id = str(hi.get("id", "")) if not hi.is_empty() else ""
			var hp := _pick_planet_at(mm.position)
			hover_planet_id = str(hp.get("id", "")) if not hp.is_empty() else ""
			hover_wormhole = _is_over_wormhole(mm.position)
			queue_redraw()


func _draw() -> void:
	if not visible or orrery.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	var bg_col: Color = CicThemeType.token("bg_space")
	var grid_col: Color = CicThemeType.token("grid_line")
	var accent_p: Color = CicThemeType.token("accent_primary")
	var accent_s: Color = CicThemeType.token("accent_secondary")
	var txt_main: Color = CicThemeType.token("text_main")
	var txt_muted: Color = CicThemeType.token("text_muted")
	var alert_col: Color = CicThemeType.token("alert")
	var good_col: Color = CicThemeType.token("good")

	# 1. Deep-space CIC backdrop & faint parallax starfield
	draw_rect(Rect2(Vector2.ZERO, size), bg_col, true)
	for st_i in _stars_bg:
		var sd: Dictionary = st_i
		var sp := Vector2(float(sd["nx"]) * size.x, float(sd["ny"]) * size.y)
		draw_circle(sp, float(sd["sz"]), Color(0.84, 0.92, 1.0, float(sd["al"])))

	var center := _world_to_screen(Vector2.ZERO)
	var hl_r := float(orrery.get("hyper_limit_radius", SystemOrreryDataType.HYPER_LIMIT_RADIUS))
	var hl_px := hl_r * cam_zoom

	# Subtle polar azimuth spokes & range ticks
	var spoke_col := Color(grid_col.r, grid_col.g, grid_col.b, 0.30)
	for spk in range(12):
		var sa := float(spk) * (TAU / 12.0)
		var p_in := center + Vector2.from_angle(sa) * (36.0 * cam_zoom)
		var p_out := center + Vector2.from_angle(sa) * (hl_px + 18.0 * cam_zoom)
		draw_line(p_in, p_out, spoke_col, 1.0, false)

	# 2. Navigational Hazards (Nebula Clouds & Asteroid Belts)
	for hz_item in (orrery.get("hazards", []) as Array):
		var hz: Dictionary = hz_item
		var hkind := str(hz.get("kind", ""))
		if hkind == "nebula":
			for cl_item in (hz.get("clouds", []) as Array):
				var cl: Dictionary = cl_item
				var cp := _world_to_screen(Vector2(cl["pos"]))
				var cr := float(cl["radius"]) * cam_zoom
				var ca := float(cl["alpha"])
				draw_circle(cp, cr, Color(0.46, 0.24, 0.78, ca))
				draw_circle(cp, cr * 0.62, Color(0.62, 0.36, 0.92, ca * 0.85))
		elif hkind == "asteroid_belt":
			var in_r := float(hz.get("inner_r", 160.0)) * cam_zoom
			var out_r := float(hz.get("outer_r", 192.0)) * cam_zoom
			draw_arc(center, in_r, 0.0, TAU, 72, Color(0.66, 0.56, 0.42, 0.22), 1.0, true)
			draw_arc(center, out_r, 0.0, TAU, 72, Color(0.66, 0.56, 0.42, 0.22), 1.0, true)
			for rk_item in (hz.get("rocks", []) as Array):
				var rk: Dictionary = rk_item
				var ra := float(rk["angle"]) + anim_time * 0.004
				var rr := float(rk["r"]) * cam_zoom
				var rpos := center + Vector2.from_angle(ra) * rr
				draw_circle(rpos, maxf(1.2, float(rk["size"]) * cam_zoom * 0.72), Color(0.76, 0.68, 0.54, 0.52))

	# 3. Concentric Planetary Orbit Rings
	if show_orbits:
		for p_item in (orrery.get("planets", []) as Array):
			var pd: Dictionary = p_item
			var orb_px := float(pd.get("orbit_r", 120.0)) * cam_zoom
			var is_sel_p := (str(pd.get("id", "")) == selected_body_id)
			var orb_col := Color(accent_p.r, accent_p.g, accent_p.b, 0.46) if is_sel_p else Color(grid_col.r, grid_col.g, grid_col.b, 0.62)
			draw_arc(center, orb_px, 0.0, TAU, 84, orb_col, 1.3 if is_sel_p else 1.0, true)

	# 4. Hyper-Limit Perimeter Ring & Directional Hyper-Lane Exit Arrows
	if show_hyper_limit:
		var segs := 64
		var hl_col := Color(accent_p.r, accent_p.g, accent_p.b, 0.42)
		for s_i in range(segs):
			if s_i % 2 == 1:
				continue
			var a0 := (float(s_i) / float(segs)) * TAU
			var a1 := (float(s_i) + 0.72) / float(segs) * TAU
			draw_arc(center, hl_px, a0, a1, 4, hl_col, 1.6, true)
		var hl_lbl := "HYPER-LIMIT PERIMETER · %.1f LM" % float(orrery.get("hyper_limit_lm", 20.0))
		draw_string(font, center + Vector2(-98.0, -hl_px - 10.0), hl_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(accent_p.r, accent_p.g, accent_p.b, 0.78))

		# Directional Exit Arrows to Neighboring Star Systems
		for ex_item in (orrery.get("hyper_exits", []) as Array):
			var ex: Dictionary = ex_item
			var to_id := str(ex["to_id"])
			var to_name := str(ex["to_name"])
			var to_owner := str(ex.get("to_owner", ""))
			var is_wh := bool(ex.get("wormhole", false))
			var ang := float(ex["angle"])
			var days := float(ex.get("travel_days", 5.0))
			var is_hov := (to_id == hover_exit_id)
			var dir := Vector2.from_angle(ang)
			var perp := dir.orthogonal()
			var base_p := _world_to_screen(dir * (hl_r + 8.0))
			var tip_p := _world_to_screen(Vector2(ex["anchor"]) + dir * (10.0 if is_hov else 6.0))
			var arrow_col := Color(0.98, 0.86, 0.36, 1.0) if is_wh else (StrategicStateType.faction_color(to_owner) if to_owner != "" else accent_p)
			if is_hov:
				arrow_col = arrow_col.lightened(0.28)
			draw_line(base_p, tip_p, arrow_col, 2.6 if is_hov else 1.8, true)
			var wing_sz := 11.0 if is_hov else 8.0
			var pts := PackedVector2Array([
				tip_p,
				tip_p - dir * wing_sz + perp * (wing_sz * 0.62),
				tip_p - dir * (wing_sz * 0.65),
				tip_p - dir * wing_sz - perp * (wing_sz * 0.62),
			])
			draw_colored_polygon(pts, arrow_col)
			if is_wh:
				# Secondary wormhole chevron ring
				var wh_p := tip_p - dir * 13.0
				draw_arc(wh_p, 6.0, 0.0, TAU, 14, Color(0.45, 0.96, 1.0, 0.9), 1.4, true)
			var lbl_p := tip_p + dir * 10.0
			var lbl_align := HORIZONTAL_ALIGNMENT_LEFT if dir.x >= -0.15 else HORIZONTAL_ALIGNMENT_RIGHT
			var lbl_x := lbl_p.x if dir.x >= -0.15 else lbl_p.x - 150.0
			var tag := ("%s (WH %.2fd)" % [to_name, days]) if is_wh else ("%s (%.1fd)" % [to_name, days])
			if is_hov:
				tag = "JUMP → " + tag
			draw_string(font, Vector2(lbl_x, lbl_p.y + 4.0), tag, lbl_align, 150.0, 11 if is_hov else 10, txt_main if is_hov else arrow_col)

	# 5. Wormhole Junction / Terminus Node (inside the Hyper-Limit)
	var wh_node: Dictionary = orrery.get("wormhole_node", {})
	if not wh_node.is_empty():
		var wh_p := _world_to_screen(Vector2(wh_node["pos"]))
		var wh_sel := (str(wh_node.get("id", "")) == selected_body_id) or hover_wormhole
		var pulse := 1.0 + 0.14 * sin(anim_time * 3.0)
		var wh_r := (16.0 if bool(wh_node.get("is_hub", false)) else 12.0) * pulse
		draw_circle(wh_p, wh_r * 1.45, Color(0.28, 0.86, 1.0, 0.14))
		draw_arc(wh_p, wh_r, anim_time * 0.9, anim_time * 0.9 + TAU * 0.78, 24, Color(0.98, 0.86, 0.36, 0.95), 2.2 if wh_sel else 1.7, true)
		draw_arc(wh_p, wh_r * 0.62, -anim_time * 1.3, -anim_time * 1.3 + TAU * 0.72, 18, Color(0.44, 0.96, 1.0, 0.92), 1.6, true)
		draw_circle(wh_p, 3.6, Color(1.0, 0.98, 0.86, 1.0))
		draw_string(font, wh_p + Vector2(-58.0, wh_r + 14.0), str(wh_node.get("name", "Wormhole")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.98, 0.88, 0.44, 0.95))

	# 6. Primary / Binary Star(s)
	var stars: Array = orrery.get("stars", [])
	for s_item in stars:
		var sd: Dictionary = s_item
		var sp := _world_to_screen(Vector2(sd.get("offset", Vector2.ZERO)))
		var sr := maxf(8.0, float(sd.get("radius", 22.0)) * cam_zoom)
		var scol := Color(sd.get("color", Color(1.0, 0.92, 0.68, 1.0)))
		draw_circle(sp, sr * 2.1, Color(scol.r, scol.g, scol.b, 0.08))
		draw_circle(sp, sr * 1.45, Color(scol.r, scol.g, scol.b, 0.18))
		draw_circle(sp, sr, scol)
		draw_circle(sp, sr * 0.56, Color(1.0, 1.0, 0.96, 0.92))
	if not stars.is_empty():
		var s0: Dictionary = stars[0]
		var star_lbl := "%s · %s" % [str(orrery.get("system_name", "")).to_upper(), str(s0.get("spectral", "G2V"))]
		if stars.size() >= 2:
			star_lbl = "%s A/B · BINARY" % str(orrery.get("system_name", "")).to_upper()
		draw_string(font, center + Vector2(-46.0, 36.0 * cam_zoom + 12.0), star_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, txt_muted)

	# 7. Planets & Moons
	for p_item in (orrery.get("planets", []) as Array):
		var pd: Dictionary = p_item
		var pid := str(pd.get("id", ""))
		var pp := _world_to_screen(SystemOrreryDataType.planet_pos_at(pd, anim_time))
		var pr := maxf(4.5, float(pd.get("radius", 8.0)) * cam_zoom)
		var pcol := Color(pd.get("color", Color(0.55, 0.78, 0.92, 1.0)))
		var is_p_sel := (pid == selected_body_id) or (pid == hover_planet_id)
		if bool(pd.get("ringed", false)):
			draw_arc(pp, pr * 1.65, 0.15, TAU - 0.15, 24, Color(pcol.r, pcol.g, pcol.b, 0.52), 1.6, true)
		draw_circle(pp, pr, pcol)
		draw_arc(pp, pr, 0.0, TAU, 24, pcol.lightened(0.35), 1.2, true)
		if bool(pd.get("primary", false)):
			draw_arc(pp, pr + 4.0, 0.0, TAU, 24, Color(accent_p.r, accent_p.g, accent_p.b, 0.55), 1.0, true)
		if is_p_sel:
			draw_arc(pp, pr + 7.0, 0.0, TAU, 24, accent_s, 1.8, true)
		# Moons
		var m_cnt := int(pd.get("moons", 0))
		for m_i in range(m_cnt):
			var ma := anim_time * (0.45 + float(m_i) * 0.22) + float(m_i) * 2.1
			var mp := pp + Vector2.from_angle(ma) * (pr + 7.0 + float(m_i) * 4.5)
			draw_circle(mp, 1.9, Color(0.84, 0.88, 0.92, 0.85))
		var pl_lbl := str(pd.get("name", ""))
		draw_string(font, pp + Vector2(pr + 7.0, 4.0), pl_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11 if bool(pd.get("primary", false)) else 10, txt_main if is_p_sel else txt_muted)

	# 8. Orbital Installations (Shipyard, BuLog Depot, Fort, Claim Station, Discovered Pirate Base)
	for inst_item in (orrery.get("installations", []) as Array):
		var inst: Dictionary = inst_item
		var iid := str(inst.get("id", ""))
		var ikind := str(inst.get("kind", ""))
		var ip := _world_to_screen(Vector2(inst["pos"]))
		var i_sel := (iid == selected_body_id) or (iid == hover_install_id)
		var icol := accent_p
		if ikind == "shipyard":
			icol = Color(0.98, 0.82, 0.34, 1.0)
			var sz := 9.5 if i_sel else 8.0
			var d_pts := PackedVector2Array([ip + Vector2(0, -sz), ip + Vector2(sz, 0), ip + Vector2(0, sz), ip + Vector2(-sz, 0), ip + Vector2(0, -sz)])
			draw_polyline(d_pts, icol, 2.0, true)
			draw_circle(ip, 2.6, icol)
		elif ikind == "depot":
			icol = good_col
			var r_box := Rect2(ip - Vector2(6.0, 6.0), Vector2(12.0, 12.0))
			draw_rect(r_box, icol, false, 1.8)
			draw_line(ip - Vector2(3.0, 0.0), ip + Vector2(3.0, 0.0), icol, 1.4)
		elif ikind == "fort":
			icol = accent_p
			draw_arc(ip, 7.5, 0.0, TAU, 8, icol, 1.8, true)
			draw_circle(ip, 2.2, icol)
		elif ikind == "claim_station":
			icol = Color(0.45, 0.96, 1.0, 1.0)
			var prog := float(inst.get("progress", 0.0))
			draw_arc(ip, 9.0, -PI * 0.5, -PI * 0.5 + TAU * prog, 24, alert_col if bool(inst.get("paused", false)) else icol, 2.4, true)
			draw_circle(ip, 3.0, icol)
		elif ikind == "pirate_base":
			icol = alert_col
			var pulse_p := 9.0 + 2.5 * sin(anim_time * 4.2)
			draw_arc(ip, pulse_p, 0.0, TAU, 16, icol, 1.8, true)
			draw_line(ip + Vector2(-5, -5), ip + Vector2(5, 5), icol, 1.8)
			draw_line(ip + Vector2(5, -5), ip + Vector2(-5, 5), icol, 1.8)
		if i_sel:
			draw_arc(ip, 14.0, 0.0, TAU, 20, accent_s, 1.4, true)
		draw_string(font, ip + Vector2(11.0, 4.0), str(inst.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, icol)

	# 9. Blockade / Siege Indicator Ring around Primary Orbit
	var blk_by := str(orrery.get("blockaded_by", ""))
	var siege_d: Dictionary = orrery.get("siege", {})
	if blk_by != "" or not siege_d.is_empty():
		var status_r := float(orrery.get("primary_orbit_r", 132.0)) * cam_zoom + 12.0
		var warn_a := 0.45 + 0.25 * sin(anim_time * 3.5)
		draw_arc(center, status_r, 0.0, TAU, 64, Color(alert_col.r, alert_col.g, alert_col.b, warn_a), 2.0, true)
		var st_tag := "ORBITAL SIEGE IN PROGRESS" if not siege_d.is_empty() else "SYSTEM BLOCKADED"
		draw_string(font, center + Vector2(-72.0, -status_r - 8.0), st_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, alert_col)

	# 10. Live Civilian Traffic & Military Convoys (toggleable via Traffic button)
	if show_traffic:
		for civ_item in (live_entities.get("civilians", []) as Array):
			var cd: Dictionary = civ_item
			var cp := _world_to_screen(Vector2(cd["pos"]))
			var is_pr := str(cd.get("kind", "trader")) == "prospector"
			var ccol := Color(0.32, 0.90, 0.84, 0.90) if is_pr else Color(0.95, 0.74, 0.34, 0.85)
			var c_pts := PackedVector2Array([cp + Vector2(0, -4.5), cp + Vector2(4.5, 0), cp + Vector2(0, 4.5), cp + Vector2(-4.5, 0)])
			draw_colored_polygon(c_pts, ccol)
			if bool(cd.get("surveying", false)):
				var sr_p := 6.0 + fmod(anim_time * 12.0, 14.0)
				draw_arc(cp, sr_p, 0.0, TAU, 16, Color(0.32, 0.90, 0.84, 0.55), 1.2, true)
			draw_string(font, cp + Vector2(7.0, 3.0), str(cd.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, ccol)

		for cnv_item in (live_entities.get("convoys", []) as Array):
			var cv: Dictionary = cnv_item
			var vp := _world_to_screen(Vector2(cv["pos"]))
			var is_pax := bool(cv.get("is_pax", false))
			var vcol := Color(0.42, 0.94, 1.0, 0.95) if is_pax else Color(0.96, 0.80, 0.32, 0.95)
			var v_pts := PackedVector2Array([vp + Vector2(0, -6.0), vp + Vector2(6.0, 0), vp + Vector2(0, 6.0), vp + Vector2(-6.0, 0)])
			draw_colored_polygon(v_pts, vcol)
			var c_lbl := "PAX SHUTTLE" if is_pax else ("CONVOY [%s]" % str(cv.get("status", "transit")).to_upper())
			draw_string(font, vp + Vector2(8.0, 3.0), c_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, vcol)

	# 11. Live Naval Fleets (always visible for command clarity)
	for f_item in (live_entities.get("fleets", []) as Array):
		var fd: Dictionary = f_item
		var fid := str(fd["id"])
		var fac := str(fd.get("faction", ""))
		var fp := _world_to_screen(Vector2(fd["pos"]))
		var fcol := StrategicStateType.faction_color(fac)
		var is_sel := (fid == selected_fleet_id)
		var is_hov := (fid == hover_fleet_id)
		var sz := 9.0 if (is_sel or is_hov) else 7.5
		if bool(fd.get("qship_disguised", false)):
			var q_pts := PackedVector2Array([fp + Vector2(0, -sz), fp + Vector2(sz, 0), fp + Vector2(0, sz), fp + Vector2(-sz, 0)])
			draw_colored_polygon(q_pts, Color(0.96, 0.76, 0.28, 1.0))
		else:
			var f_pts := PackedVector2Array([fp + Vector2(0, -sz), fp + Vector2(sz * 0.85, sz * 0.78), fp + Vector2(0, sz * 0.35), fp + Vector2(-sz * 0.85, sz * 0.78)])
			draw_colored_polygon(f_pts, fcol)
		if bool(fd.get("has_admiral", false)):
			draw_circle(fp + Vector2(0.0, -sz - 4.0), 2.4, Color(1.0, 0.90, 0.36, 1.0))
		if is_sel or is_hov:
			var br := 14.0
			var bcol := accent_s if is_sel else accent_p
			draw_arc(fp, br, 0.0, TAU, 24, bcol, 1.8 if is_sel else 1.2, true)
		var f_lbl := "%s (%d)" % [str(fd.get("name", fid)), int(fd.get("ship_count", 0))]
		if str(fd.get("transit_label", "")) != "":
			f_lbl += " " + str(fd["transit_label"])
		draw_string(font, fp + Vector2(12.0, 4.0), f_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11 if is_sel else 10, txt_main if is_sel else fcol)
