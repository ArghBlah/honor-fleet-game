# Build 127 (Phase 3 — Star System View: Option A Strategic Orbital Orrery).
# Full-bleed 2D vector CIC orbital orrery control reusing StrategicMapUI's top ribbon,
# Left Fleet Inspector, Bottom System Dock, and Right-Click BuLog QuickConvoyModal.
class_name StarSystemView
extends Control

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const MilspecPanelType = preload("res://scripts/ui/milspec_panel.gd")
const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const SystemOrreryDataType = preload("res://scripts/strategic/system_orrery_data.gd")
const SensorNetSystemType = preload("res://scripts/strategic/sensor_net_system.gd")
const FogOfWarType = preload("res://scripts/strategic/fog_of_war.gd")
const UiAudioType = preload("res://scripts/audio/ui_audio.gd")

signal exit_to_galaxy()
signal exit_to_galaxy_seamless()
signal jump_to_system(target_sys_id: String)
signal fleet_selected(fleet_id: String)
signal system_body_selected(sys_id: String, body_info: Dictionary)
signal context_menu_requested(screen_pos: Vector2, kind: String, target_id: String)
signal poi_context_menu_requested(screen_pos: Vector2, poi_info: Dictionary)
signal empty_clicked()
signal sensor_net_changed(msg: String)

const ZOOM_MIN := 0.32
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
var show_sensors: bool = true
var show_hyper_limit: bool = true

const ORRERY_PAN_PX_PER_S := 460.0

var cam_center: Vector2 = Vector2.ZERO
var _cam_target_center: Vector2 = Vector2.ZERO
var _cam_pan_lerping: bool = false
var _cam_pan_vel: Vector2 = Vector2.ZERO
var cam_zoom: float = 1.0
var target_cam_zoom: float = 1.0
var dragging: bool = false
var _rmb_down: bool = false
var _both_cam_pan: bool = false
var clock_paused: bool = true
var clock_speed: float = 1.0
var modal_blocking: bool = false
const ENTITY_REFRESH_INTERVAL := 0.08
var anim_time: float = 0.0
var _entity_refresh_accum: float = 0.0
var _zoom_out_notches: int = 0
var _zoom_anchor_screen: Vector2 = Vector2.ZERO
var _zoom_anchor_world: Vector2 = Vector2.ZERO
var _zoom_anchor_active: bool = false
var _entry_fade: float = 1.0
var _exiting_to_galaxy: bool = false
var _stars_bg: Array = []

var breadcrumb_panel: MilspecPanelType = null
var back_btn: Button = null
var sys_title_lbl: Label = null
var toggles_panel: MilspecPanelType = null
var btn_orbits: Button = null
var btn_traffic: Button = null
var btn_sensors: Button = null
var btn_hyper: Button = null
var btn_center: Button = null

# Prominent top-center ONI Telemetry Spoof Countdown Banner
var fouling_panel: MilspecPanelType = null
var _fouling_hdr_strip: PanelContainer = null
var fouling_title_lbl: Label = null
var fouling_sub_lbl: Label = null
var fouling_bar: ProgressBar = null

# Right-side vertically centered Sensor Constellation Control Panel
var sensor_panel: MilspecPanelType = null
var _sensor_hdr_strip: PanelContainer = null
var sensor_hdr_lbl: Label = null
var sensor_pips: CicWidgetsType.LevelPips = null
var _last_sensor_tier: int = -1
var sensor_status_lbl: Label = null
var sensor_work_box: VBoxContainer = null
var sensor_work_lbl: Label = null
var sensor_work_bar: ProgressBar = null
var sensor_upg_btn: Button = null
var sensor_custom_btn: Button = null
var sensor_reposition_btn: Button = null
var sensor_reposition_confirm_btn: Button = null
var sensor_place_cancel_btn: Button = null
var sensor_rep_btn: Button = null
var sensor_max_lbl: Label = null
var _placing_buoys: bool = false
var _placing_target_tier: int = 1
var _placing_needed: int = 0
var _placing_ping_r: float = 98.0
var _placed_buoy_positions: Array = []
var _placing_cursor_world: Vector2 = Vector2.ZERO
var _repositioning_buoys: bool = false
var _selected_repo_slot: int = -1
var _hover_sat_idx: int = -1
var _queued_repo_positions: Dictionary = {}
var _repo_ping_r: float = 98.0
var _right_inset: float = 12.0
var _sensor_panel_docked_left: bool = false
var _vis_fleets: Dictionary = {} # fid -> {"pos": Vector2, "dir": Vector2, "trail": Array, "speed": float}
var _belt_wisp_tex: GradientTexture2D = null
var _sensor_dome_tex_cyan: GradientTexture2D = null
var _sensor_dome_tex_foul: GradientTexture2D = null
var _neb_tex_a: GradientTexture2D = null
var _neb_tex_b: GradientTexture2D = null
var _star_bloom_cache: Dictionary = {}
var _planet_tex_cache: Dictionary = {}
var _atmo_tex: GradientTexture2D = null
var _scratch_poly := PackedVector2Array()
var _scratch_lit := PackedVector2Array()
var _placed_label_rects: Array = []
var _skip_entry_fade_once: bool = false
var _external_dive_control: bool = false
var _base_bar_top: float = 58.0


func _exit_tree() -> void:
	_planet_tex_cache.clear()
	_star_bloom_cache.clear()
	_atmo_tex = null
	_belt_wisp_tex = null
	_sensor_dome_tex_cyan = null
	_sensor_dome_tex_foul = null
	_neb_tex_a = null
	_neb_tex_b = null


static func _planet_hash(x: float, y: float, z: float, s: float) -> float:
	var n: float = sin(x * 127.1 + y * 311.7 + z * 74.7 + s * 19.3) * 43758.5453123
	return n - floorf(n)


static func _planet_noise3(p: Vector3, s: float) -> float:
	var i := Vector3(floorf(p.x), floorf(p.y), floorf(p.z))
	var f := Vector3(p.x - i.x, p.y - i.y, p.z - i.z)
	f = Vector3(f.x * f.x * (3.0 - 2.0 * f.x), f.y * f.y * (3.0 - 2.0 * f.y), f.z * f.z * (3.0 - 2.0 * f.z))
	var n000: float = _planet_hash(i.x, i.y, i.z, s)
	var n100: float = _planet_hash(i.x + 1.0, i.y, i.z, s)
	var n010: float = _planet_hash(i.x, i.y + 1.0, i.z, s)
	var n110: float = _planet_hash(i.x + 1.0, i.y + 1.0, i.z, s)
	var n001: float = _planet_hash(i.x, i.y, i.z + 1.0, s)
	var n101: float = _planet_hash(i.x + 1.0, i.y, i.z + 1.0, s)
	var n011: float = _planet_hash(i.x, i.y + 1.0, i.z + 1.0, s)
	var n111: float = _planet_hash(i.x + 1.0, i.y + 1.0, i.z + 1.0, s)
	var nx00: float = lerpf(n000, n100, f.x)
	var nx10: float = lerpf(n010, n110, f.x)
	var nx01: float = lerpf(n001, n101, f.x)
	var nx11: float = lerpf(n011, n111, f.x)
	return lerpf(lerpf(nx00, nx10, f.y), lerpf(nx01, nx11, f.y), f.z)


func _get_shaded_planet_tex(pid: String, pcol: Color, is_habitable: bool, is_ringed: bool) -> ImageTexture:
	var kind_key: String = "hab" if is_habitable else ("gas" if is_ringed else "rock")
	var cache_key: String = "%s|%s|%s" % [pid, kind_key, pcol.to_html(false)]
	if _planet_tex_cache.has(cache_key):
		return _planet_tex_cache[cache_key] as ImageTexture
	const TEX_SZ: int = 96
	var img: Image = Image.create_empty(TEX_SZ, TEX_SZ, false, Image.FORMAT_RGBA8)
	var seed_f: float = float(absi(pid.hash()) & 255) * 0.37
	var light_dir := Vector3(0.88, -0.14, 0.45).normalized()
	var atmo_col: Color = Color(0.42, 0.80, 1.0) if is_habitable else pcol.lightened(0.35)
	for py in range(TEX_SZ):
		var v: float = ((float(py) + 0.5) / float(TEX_SZ)) * 2.0 - 1.0
		for px_i in range(TEX_SZ):
			var u: float = ((float(px_i) + 0.5) / float(TEX_SZ)) * 2.0 - 1.0
			var r2: float = u * u + v * v
			if r2 > 1.0:
				continue
			var nz: float = sqrt(maxf(0.0, 1.0 - r2))
			var nvec := Vector3(u, v, nz)
			var ndotl: float = nvec.dot(light_dir)
			var diff: float = smoothstep(-0.22, 0.72, ndotl)
			var lit_f: float = 0.08 + 0.92 * diff
			var surf: Color = pcol
			var city_glow: float = 0.0
			if is_ringed:
				# Gas giant turbulent latitudinal bands + subtle storm oval
				var band_n: float = _planet_noise3(Vector3(u * 1.4, v * 5.2, nz * 1.4), seed_f)
				var swirl: float = sin((v * 9.5) + band_n * 2.2) * 0.5 + 0.5
				surf = pcol.darkened(0.28).lerp(pcol.lightened(0.28), swirl)
				var st_d: float = Vector2((u - 0.18) * 1.8, (v - 0.24) * 3.4).length()
				if st_d < 0.35:
					surf = surf.lerp(pcol.lightened(0.42).lerp(Color(0.95, 0.68, 0.44), 0.35), (1.0 - st_d / 0.35) * 0.55)
			elif is_habitable:
				# Terrestrial oceans, fBM continents, polar ice caps & nightside city lights
				var h_n: float = _planet_noise3(nvec * 2.8, seed_f) * 0.65 + _planet_noise3(nvec * 6.0, seed_f + 7.1) * 0.35
				var is_polar: bool = absf(v) + (h_n - 0.5) * 0.18 > 0.78
				if is_polar:
					surf = Color(0.86, 0.92, 0.96)
				elif h_n > 0.50:
					surf = Color(0.22, 0.44, 0.28).lerp(Color(0.48, 0.46, 0.34), clampf((h_n - 0.50) * 3.2, 0.0, 1.0))
					if ndotl < -0.05:
						var cn: float = _planet_noise3(nvec * 18.0, seed_f + 13.7)
						if cn > 0.66:
							city_glow = smoothstep(-0.05, -0.35, ndotl) * ((cn - 0.66) / 0.34)
				else:
					surf = Color(0.08, 0.22, 0.44).lerp(pcol.lerp(Color(0.14, 0.42, 0.62), 0.5), clampf(h_n * 1.8, 0.0, 1.0))
				# Soft wispy cloud deck
				var cl: float = _planet_noise3(Vector3(nvec.x * 3.5, nvec.y * 5.0, nvec.z * 3.5), seed_f + 21.3)
				if cl > 0.60:
					surf = surf.lerp(Color(0.92, 0.96, 1.0), (cl - 0.60) * 1.35)
			else:
				# Cratered rocky / barren world with mineral mottling
				var rk: float = _planet_noise3(nvec * 3.6, seed_f) * 0.6 + _planet_noise3(nvec * 8.5, seed_f + 3.9) * 0.4
				surf = pcol.darkened(0.32).lerp(pcol.lightened(0.22), rk)
			var fresnel: float = pow(clampf(1.0 - nz, 0.0, 1.0), 3.0) * (0.25 + 0.75 * diff)
			var out_c := Color(
				clampf(surf.r * lit_f + atmo_col.r * fresnel * 0.52 + 1.0 * city_glow * 0.85, 0.0, 1.0),
				clampf(surf.g * lit_f + atmo_col.g * fresnel * 0.52 + 0.78 * city_glow * 0.85, 0.0, 1.0),
				clampf(surf.b * lit_f + atmo_col.b * fresnel * 0.52 + 0.34 * city_glow * 0.85, 0.0, 1.0),
				clampf((1.0 - sqrt(r2)) * 28.0, 0.0, 1.0)
			)
			img.set_pixel(px_i, py, out_c)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_planet_tex_cache[cache_key] = tex
	return tex


func _place_orrery_label_rect(base_rect: Rect2, anchor: Vector2) -> Rect2:
	var r: Rect2 = base_rect
	var min_y: float = 104.0
	var max_y: float = maxf(240.0, size.y - 36.0)
	var min_x: float = 12.0
	var max_x: float = maxf(300.0, size.x - 12.0)
	r.position.x = clampf(r.position.x, min_x, maxf(min_x, max_x - r.size.x))
	r.position.y = clampf(r.position.y, min_y, maxf(min_y, max_y - r.size.y))
	for step_i in range(9):
		var tries: int = 1 if step_i == 0 else 2
		for ti in range(tries):
			var dy: float = 0.0 if step_i == 0 else (float(step_i) * (r.size.y + 3.0) * (1.0 if ti == 0 else -1.0))
			var cand := Rect2(r.position.x, clampf(r.position.y + dy, min_y, maxf(min_y, max_y - r.size.y)), r.size.x, r.size.y)
			var test_c: Rect2 = cand.grow(2.0)
			var hit: bool = false
			for pr_raw in _placed_label_rects:
				if test_c.intersects(pr_raw as Rect2):
					hit = true
					break
			if not hit:
				_placed_label_rects.append(cand)
				if cand.position.distance_to(base_rect.position) > 10.0:
					var edge_pt := Vector2(clampf(anchor.x, cand.position.x, cand.end.x), clampf(anchor.y, cand.position.y, cand.end.y))
					draw_line(anchor, edge_pt, Color(0.45, 0.80, 0.84, 0.30), 1.0, true)
				return cand
	var h_step: float = r.size.x + 12.0
	for hs_i in range(1, 3):
		for sx_s in [-1.0, 1.0]:
			var dx_h: float = float(hs_i) * h_step * sx_s
			var cand_h := Rect2(clampf(r.position.x + dx_h, min_x, maxf(min_x, max_x - r.size.x)), r.position.y, r.size.x, r.size.y)
			var test_h: Rect2 = cand_h.grow(2.0)
			var hit_h: bool = false
			for pr_raw_h in _placed_label_rects:
				if test_h.intersects(pr_raw_h as Rect2):
					hit_h = true
					break
			if not hit_h:
				_placed_label_rects.append(cand_h)
				var edge_h := Vector2(clampf(anchor.x, cand_h.position.x, cand_h.end.x), clampf(anchor.y, cand_h.position.y, cand_h.end.y))
				draw_line(anchor, edge_h, Color(0.45, 0.80, 0.84, 0.30), 1.0, true)
				return cand_h
	_placed_label_rects.append(r)
	return r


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
	breadcrumb_panel.anchor_bottom = 0.0
	breadcrumb_panel.grow_vertical = Control.GROW_DIRECTION_END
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
	CicThemeType.apply_bold(sys_title_lbl)
	b_row.add_child(sys_title_lbl)

	# Top-right layer toggles: Orbits | Traffic | Sensors | Hyper-Limit | Center
	toggles_panel = MilspecPanelType.new(false, false, 8.0, 6.0)
	toggles_panel.anchor_left = 1.0
	toggles_panel.anchor_right = 1.0
	toggles_panel.anchor_top = 0.0
	toggles_panel.anchor_bottom = 0.0
	toggles_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	toggles_panel.grow_vertical = Control.GROW_DIRECTION_END
	toggles_panel.offset_left = -12.0
	toggles_panel.offset_right = -12.0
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
		UiAudioType.play_cue("toggle_click")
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
		UiAudioType.play_cue("toggle_click")
		_update_toggle_styles()
		queue_redraw()
	)
	t_row.add_child(btn_traffic)

	btn_sensors = Button.new()
	btn_sensors.text = "Sensors"
	btn_sensors.toggle_mode = true
	btn_sensors.button_pressed = show_sensors
	btn_sensors.custom_minimum_size = Vector2(78.0, 26.0)
	btn_sensors.tooltip_text = "Toggle system sensor satellite arrays & active ping coverage"
	btn_sensors.toggled.connect(func(on: bool) -> void:
		show_sensors = on
		UiAudioType.play_cue("toggle_click")
		_update_toggle_styles()
		queue_redraw()
	)
	t_row.add_child(btn_sensors)

	btn_hyper = Button.new()
	btn_hyper.text = "Hyper-Limit"
	btn_hyper.toggle_mode = true
	btn_hyper.button_pressed = show_hyper_limit
	btn_hyper.custom_minimum_size = Vector2(102.0, 26.0)
	btn_hyper.toggled.connect(func(on: bool) -> void:
		show_hyper_limit = on
		UiAudioType.play_cue("toggle_click")
		_update_toggle_styles()
		queue_redraw()
	)
	t_row.add_child(btn_hyper)

	btn_center = Button.new()
	btn_center.text = "Center"
	btn_center.custom_minimum_size = Vector2(68.0, 26.0)
	btn_center.tooltip_text = "Reset system camera"
	btn_center.pressed.connect(func() -> void:
		UiAudioType.play_cue("toggle_click")
		_zoom_anchor_active = false
		_cam_pan_vel = Vector2.ZERO
		_cam_target_center = Vector2.ZERO
		_cam_pan_lerping = true
		target_cam_zoom = _fit_zoom()
		_zoom_out_notches = 0
		queue_redraw()
	)
	t_row.add_child(btn_center)

	# Top-center prominent ONI Telemetry Spoof Countdown Banner
	fouling_panel = MilspecPanelType.new(true, true, 12.0, 8.0)
	fouling_panel.bracket_length = 6.0
	fouling_panel.anchor_left = 0.5
	fouling_panel.anchor_right = 0.5
	fouling_panel.anchor_top = 0.0
	fouling_panel.anchor_bottom = 0.0
	fouling_panel.offset_left = -210.0
	fouling_panel.offset_right = 210.0
	fouling_panel.offset_top = 52.0
	fouling_panel.visible = false
	add_child(fouling_panel)
	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 4)
	fouling_panel.add_child(fv)
	_fouling_hdr_strip = CicWidgetsType.make_header_strip(Color(1.0, 0.44, 0.90), 8.0, 4.0)
	fv.add_child(_fouling_hdr_strip)
	fouling_title_lbl = Label.new()
	fouling_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fouling_title_lbl.add_theme_font_size_override("font_size", 12)
	_fouling_hdr_strip.add_child(fouling_title_lbl)
	CicWidgetsType.style_console_banner(_fouling_hdr_strip, fouling_title_lbl, Color(0.84, 0.34, 0.76, 0.92))
	fouling_bar = ProgressBar.new()
	fouling_bar.custom_minimum_size = Vector2(0.0, 8.0)
	fouling_bar.show_percentage = false
	var f_bg := StyleBoxFlat.new()
	f_bg.bg_color = Color(0.10, 0.05, 0.14, 0.95)
	f_bg.border_color = Color(0.75, 0.30, 0.68, 0.55)
	f_bg.set_border_width_all(1)
	f_bg.set_corner_radius_all(2)
	fouling_bar.add_theme_stylebox_override("background", f_bg)
	var f_fill := StyleBoxFlat.new()
	f_fill.bg_color = Color(0.96, 0.36, 0.86, 0.95)
	f_fill.set_corner_radius_all(2)
	fouling_bar.add_theme_stylebox_override("fill", f_fill)
	fv.add_child(fouling_bar)
	fouling_sub_lbl = Label.new()
	fouling_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fouling_sub_lbl.add_theme_font_size_override("font_size", 10)
	fouling_sub_lbl.add_theme_color_override("font_color", Color(0.86, 0.78, 0.92))
	fouling_sub_lbl.text = "Early-warning sensor array blinded — friendly fleets arrive undetected"
	fv.add_child(fouling_sub_lbl)

	# Right-side vertically centered Sensor Constellation Control Panel
	sensor_panel = MilspecPanelType.new(true, true, 12.0, 10.0)
	sensor_panel.bracket_length = 6.0
	sensor_panel.anchor_left = 1.0
	sensor_panel.anchor_right = 1.0
	sensor_panel.anchor_top = 0.5
	sensor_panel.anchor_bottom = 0.5
	sensor_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	sensor_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	sensor_panel.custom_minimum_size = Vector2(268.0, 0.0)
	sensor_panel.offset_left = -12.0
	sensor_panel.offset_right = -12.0
	sensor_panel.offset_top = 0.0
	sensor_panel.offset_bottom = 0.0
	add_child(sensor_panel)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	sensor_panel.add_child(sv)
	_sensor_hdr_strip = CicWidgetsType.make_header_strip(Color(0.30, 0.92, 0.88), 8.0, 5.0)
	sv.add_child(_sensor_hdr_strip)
	sensor_hdr_lbl = Label.new()
	sensor_hdr_lbl.text = "[ SENSOR CONSTELLATION ]"
	sensor_hdr_lbl.add_theme_font_size_override("font_size", 12)
	_sensor_hdr_strip.add_child(sensor_hdr_lbl)
	CicWidgetsType.style_console_banner(_sensor_hdr_strip, sensor_hdr_lbl, Color(0.32, 0.58, 0.55, 0.92))
	sensor_pips = CicWidgetsType.LevelPips.new(0, SensorNetSystemType.MAX_TIER, Color(0.32, 0.94, 0.90))
	sv.add_child(sensor_pips)
	sensor_status_lbl = Label.new()
	sensor_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sensor_status_lbl.add_theme_font_size_override("font_size", 11)
	sv.add_child(sensor_status_lbl)
	sensor_work_box = VBoxContainer.new()
	sensor_work_box.add_theme_constant_override("separation", 3)
	sensor_work_box.visible = false
	sv.add_child(sensor_work_box)
	sensor_work_lbl = Label.new()
	sensor_work_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sensor_work_lbl.add_theme_font_size_override("font_size", 10)
	sensor_work_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.40))
	CicThemeType.apply_bold(sensor_work_lbl)
	sensor_work_box.add_child(sensor_work_lbl)
	sensor_work_bar = ProgressBar.new()
	sensor_work_bar.custom_minimum_size = Vector2(0.0, 8.0)
	sensor_work_bar.show_percentage = false
	var w_bg := StyleBoxFlat.new()
	w_bg.bg_color = Color(0.06, 0.10, 0.16, 0.95)
	w_bg.border_color = Color(0.36, 0.48, 0.62, 0.55)
	w_bg.set_border_width_all(1)
	w_bg.set_corner_radius_all(2)
	sensor_work_bar.add_theme_stylebox_override("background", w_bg)
	var w_fill := StyleBoxFlat.new()
	w_fill.bg_color = Color(0.98, 0.80, 0.32, 0.95)
	w_fill.set_corner_radius_all(2)
	sensor_work_bar.add_theme_stylebox_override("fill", w_fill)
	sensor_work_box.add_child(sensor_work_bar)
	sensor_upg_btn = Button.new()
	sensor_upg_btn.custom_minimum_size = Vector2(0.0, 28.0)
	sensor_upg_btn.add_theme_color_override("font_color", Color(0.42, 0.96, 0.90))
	sensor_upg_btn.pressed.connect(func() -> void:
		if state != null and active_sys_id != "":
			_cancel_custom_buoy_placement()
			var res := SensorNetSystemType.upgrade_sensor_net(state, state.player_faction, active_sys_id)
			UiAudioType.play_cue("confirm_chime" if bool(res.get("ok", false)) else "reject_thud")
			refresh_from_state()
			emit_signal("sensor_net_changed", str(res.get("msg", "")))
	)
	sv.add_child(sensor_upg_btn)
	sensor_custom_btn = Button.new()
	sensor_custom_btn.custom_minimum_size = Vector2(0.0, 28.0)
	sensor_custom_btn.add_theme_color_override("font_color", Color(0.62, 0.94, 1.0))
	sensor_custom_btn.pressed.connect(_begin_custom_buoy_placement)
	sv.add_child(sensor_custom_btn)
	sensor_reposition_btn = Button.new()
	sensor_reposition_btn.custom_minimum_size = Vector2(0.0, 28.0)
	sensor_reposition_btn.add_theme_color_override("font_color", Color(0.55, 0.96, 0.92))
	sensor_reposition_btn.pressed.connect(_begin_reposition_buoys)
	sv.add_child(sensor_reposition_btn)
	sensor_reposition_confirm_btn = Button.new()
	sensor_reposition_confirm_btn.custom_minimum_size = Vector2(0.0, 28.0)
	sensor_reposition_confirm_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.72))
	sensor_reposition_confirm_btn.visible = false
	sensor_reposition_confirm_btn.pressed.connect(_confirm_reposition_buoys)
	sv.add_child(sensor_reposition_confirm_btn)
	sensor_place_cancel_btn = Button.new()
	sensor_place_cancel_btn.text = "Cancel Buoy Placement [ESC]"
	sensor_place_cancel_btn.custom_minimum_size = Vector2(0.0, 28.0)
	sensor_place_cancel_btn.add_theme_color_override("font_color", Color(1.0, 0.56, 0.44))
	sensor_place_cancel_btn.visible = false
	sensor_place_cancel_btn.pressed.connect(_cancel_custom_buoy_placement)
	sv.add_child(sensor_place_cancel_btn)
	sensor_rep_btn = Button.new()
	sensor_rep_btn.custom_minimum_size = Vector2(0.0, 28.0)
	sensor_rep_btn.add_theme_color_override("font_color", Color(1.0, 0.82, 0.36))
	sensor_rep_btn.pressed.connect(func() -> void:
		if state != null and active_sys_id != "":
			_cancel_custom_buoy_placement()
			var res := SensorNetSystemType.repair_sensor_net(state, state.player_faction, active_sys_id)
			UiAudioType.play_cue("drydock_order" if bool(res.get("ok", false)) else "reject_thud")
			refresh_from_state()
			emit_signal("sensor_net_changed", str(res.get("msg", "")))
	)
	sv.add_child(sensor_rep_btn)
	sensor_max_lbl = Label.new()
	sensor_max_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sensor_max_lbl.add_theme_font_size_override("font_size", 10)
	sensor_max_lbl.add_theme_color_override("font_color", Color(0.68, 0.78, 0.88))
	sv.add_child(sensor_max_lbl)

	_update_toggle_styles()


func _update_toggle_styles() -> void:
	var prim: Color = CicThemeType.token("accent_primary")
	var muted: Color = CicThemeType.token("text_muted")
	if btn_orbits != null:
		btn_orbits.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", show_orbits))
		btn_orbits.add_theme_stylebox_override("pressed", CicThemeType.make_button_style("pressed", show_orbits))
		btn_orbits.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", show_orbits))
		btn_orbits.add_theme_color_override("font_color", prim if show_orbits else muted)
	if btn_traffic != null:
		btn_traffic.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", show_traffic))
		btn_traffic.add_theme_stylebox_override("pressed", CicThemeType.make_button_style("pressed", show_traffic))
		btn_traffic.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", show_traffic))
		btn_traffic.add_theme_color_override("font_color", prim if show_traffic else muted)
	if btn_sensors != null:
		btn_sensors.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", show_sensors))
		btn_sensors.add_theme_stylebox_override("pressed", CicThemeType.make_button_style("pressed", show_sensors))
		btn_sensors.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", show_sensors))
		btn_sensors.add_theme_color_override("font_color", prim if show_sensors else muted)
	if btn_hyper != null:
		btn_hyper.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", show_hyper_limit))
		btn_hyper.add_theme_stylebox_override("pressed", CicThemeType.make_button_style("pressed", show_hyper_limit))
		btn_hyper.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", show_hyper_limit))
		btn_hyper.add_theme_color_override("font_color", prim if show_hyper_limit else muted)
	if back_btn != null:
		back_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
		back_btn.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", true))
		back_btn.add_theme_color_override("font_color", prim)


func refresh_cic_theme() -> void:
	if breadcrumb_panel != null:
		breadcrumb_panel.refresh_cic_theme()
	if toggles_panel != null:
		toggles_panel.refresh_cic_theme()
	if fouling_panel != null:
		fouling_panel.refresh_cic_theme()
	if sensor_panel != null:
		sensor_panel.refresh_cic_theme()
	if sys_title_lbl != null:
		sys_title_lbl.add_theme_color_override("font_color", CicThemeType.token("text_main"))
	_update_toggle_styles()
	queue_redraw()


func _position_top_bar_ctrl(ctrl: Control, y_pos: float) -> void:
	if ctrl == null:
		return
	var min_h: float = maxf(34.0, ctrl.get_combined_minimum_size().y)
	ctrl.offset_top = y_pos
	ctrl.offset_bottom = y_pos + min_h


func layout_bars(top_offset: float) -> void:
	_base_bar_top = top_offset
	_position_top_bar_ctrl(breadcrumb_panel, _base_bar_top)
	_position_top_bar_ctrl(toggles_panel, _base_bar_top)
	if fouling_panel != null:
		fouling_panel.offset_top = _base_bar_top
		fouling_panel.reset_size()


func set_right_inset(px: float) -> void:
	_right_inset = maxf(12.0, px)
	if sensor_panel == null:
		return
	# Build 322: Dock sensor_panel cleanly bottom-left when a right-edge Fleet Panel is open (zero overlap!)
	var dock_left: bool = _right_inset > 48.0
	if dock_left != _sensor_panel_docked_left:
		_sensor_panel_docked_left = dock_left
		if dock_left:
			sensor_panel.anchor_left = 0.0
			sensor_panel.anchor_right = 0.0
			sensor_panel.anchor_top = 1.0
			sensor_panel.anchor_bottom = 1.0
			sensor_panel.grow_horizontal = Control.GROW_DIRECTION_END
			sensor_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
			sensor_panel.offset_left = 12.0
			sensor_panel.offset_right = 280.0
			sensor_panel.offset_top = -34.0
			sensor_panel.offset_bottom = -34.0
		else:
			sensor_panel.anchor_left = 1.0
			sensor_panel.anchor_right = 1.0
			sensor_panel.anchor_top = 0.5
			sensor_panel.anchor_bottom = 0.5
			sensor_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			sensor_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
			sensor_panel.offset_right = -12.0
			sensor_panel.offset_left = -280.0
			sensor_panel.offset_top = 0.0
			sensor_panel.offset_bottom = 0.0
	elif not dock_left:
		sensor_panel.offset_right = -_right_inset
		sensor_panel.offset_left = -_right_inset


func apply_dive_chrome(alpha: float, slide_px: float = 0.0) -> void:
	var cl_a: float = clampf(alpha, 0.0, 1.0)
	if breadcrumb_panel != null:
		breadcrumb_panel.modulate.a = cl_a
	if toggles_panel != null:
		toggles_panel.modulate.a = cl_a
	if sensor_panel != null:
		sensor_panel.modulate.a = cl_a
	if fouling_panel != null:
		fouling_panel.modulate.a = cl_a
	_position_top_bar_ctrl(breadcrumb_panel, _base_bar_top + slide_px)
	_position_top_bar_ctrl(toggles_panel, _base_bar_top + slide_px)


func _apply_chrome_alpha(a: float) -> void:
	if _external_dive_control:
		return
	var cl_a: float = clampf(a, 0.0, 1.0)
	if breadcrumb_panel != null:
		breadcrumb_panel.modulate.a = cl_a
	if toggles_panel != null:
		toggles_panel.modulate.a = cl_a
	if sensor_panel != null:
		sensor_panel.modulate.a = cl_a
	if fouling_panel != null:
		fouling_panel.modulate.a = cl_a


func _fit_zoom() -> float:
	var vp := size if size.x > 64.0 and size.y > 64.0 else Vector2(1920.0, 1080.0)
	var hl_r := float(orrery.get("hyper_limit_radius", SystemOrreryDataType.HYPER_LIMIT_RADIUS))
	var avail := minf(vp.x * 0.42, (vp.y - 196.0) * 0.45)
	return clampf(avail / maxf(240.0, hl_r + 62.0), 0.70, 1.24)


func open_system(st: StrategicStateType, sys_id: String, p_selected_fleet_id: String = "", seamless: bool = false) -> void:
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
	_zoom_anchor_active = false
	_exiting_to_galaxy = false
	orrery = SystemOrreryDataType.build_system_orrery(state, sys_id)
	cam_center = Vector2.ZERO
	_cam_target_center = Vector2.ZERO
	_cam_pan_lerping = false
	_cam_pan_vel = Vector2.ZERO
	var fit_z: float = _fit_zoom()
	_vis_fleets.clear()
	if _skip_entry_fade_once:
		_skip_entry_fade_once = false
		_entry_fade = 1.0
		cam_zoom = fit_z
		target_cam_zoom = fit_z
	elif seamless:
		_entry_fade = 0.0
		cam_zoom = fit_z * 0.72
		target_cam_zoom = fit_z
	else:
		_entry_fade = 1.0
		cam_zoom = fit_z
		target_cam_zoom = fit_z
	_apply_chrome_alpha(_entry_fade)
	_position_top_bar_ctrl(breadcrumb_panel, _base_bar_top)
	_position_top_bar_ctrl(toggles_panel, _base_bar_top)
	refresh_from_state()
	visible = true
	queue_redraw()


func _clamp_buoy_world_pos(wpos: Vector2) -> Vector2:
	var hl_r := float(orrery.get("hyper_limit_radius", SystemOrreryDataType.HYPER_LIMIT_RADIUS))
	var max_r := maxf(40.0, hl_r - 12.0)
	if wpos.length() > max_r:
		return wpos.normalized() * max_r
	return wpos


func _begin_custom_buoy_placement() -> void:
	if state == null or active_sys_id == "" or not state.systems.has(active_sys_id):
		return
	var sys: Dictionary = state.systems[active_sys_id]
	var upg := SensorNetSystemType.next_upgrade_cost(sys)
	if upg.is_empty():
		return
	var emp: Dictionary = state.empires.get(state.player_faction, {})
	if float(emp.get("treasury", 0.0)) < float(upg["cr"]):
		emit_signal("sensor_net_changed", "Insufficient Treasury (%d Cr required)." % int(upg["cr"]))
		return
	if int(emp.get("spares", 0)) < int(upg["spares"]):
		emit_signal("sensor_net_changed", "Insufficient Spares (%d Sp required)." % int(upg["spares"]))
		return
	_repositioning_buoys = false
	_selected_repo_slot = -1
	_hover_sat_idx = -1
	_queued_repo_positions.clear()
	_placing_buoys = true
	_placing_target_tier = int(upg["next_tier"])
	_placing_needed = maxi(1, int(upg.get("new_sats", 1)))
	_placing_ping_r = float(SensorNetSystemType.tier_def(_placing_target_tier)["ping_radius"])
	_placed_buoy_positions.clear()
	_placing_cursor_world = _clamp_buoy_world_pos(_screen_to_world(get_local_mouse_position()))
	if not show_sensors:
		show_sensors = true
		if btn_sensors != null:
			btn_sensors.button_pressed = true
		_update_toggle_styles()
	_refresh_sensor_hud()
	queue_redraw()


func _begin_reposition_buoys() -> void:
	if state == null or active_sys_id == "" or not state.systems.has(active_sys_id):
		return
	var sys: Dictionary = state.systems[active_sys_id]
	if str(sys.get("owner", "")) != state.player_faction:
		return
	if not SensorNetSystemType.active_work(sys).is_empty():
		return
	var alive: int = SensorNetSystemType.effective_sat_count(sys)
	if alive <= 0:
		return
	var tier: int = clampi(int(sys.get("sensor_net_tier", 0)), 0, SensorNetSystemType.MAX_TIER)
	_placing_buoys = false
	_placing_needed = 0
	_placed_buoy_positions.clear()
	_repositioning_buoys = true
	_selected_repo_slot = -1
	_hover_sat_idx = -1
	_queued_repo_positions.clear()
	_repo_ping_r = float(SensorNetSystemType.tier_def(maxi(1, tier))["ping_radius"])
	_placing_cursor_world = _clamp_buoy_world_pos(_screen_to_world(get_local_mouse_position()))
	if not show_sensors:
		show_sensors = true
		if btn_sensors != null:
			btn_sensors.button_pressed = true
		_update_toggle_styles()
	_refresh_sensor_hud()
	queue_redraw()


func _confirm_reposition_buoys() -> void:
	if state == null or active_sys_id == "" or _queued_repo_positions.is_empty():
		return
	var res: Dictionary = SensorNetSystemType.reposition_sensor_buoys(state, state.player_faction, active_sys_id, _queued_repo_positions)
	UiAudioType.play_cue("confirm_chime" if bool(res.get("ok", false)) else "reject_thud")
	if bool(res.get("ok", false)):
		_repositioning_buoys = false
		_selected_repo_slot = -1
		_hover_sat_idx = -1
		_queued_repo_positions.clear()
		refresh_from_state()
	emit_signal("sensor_net_changed", str(res.get("msg", "")))


func _cancel_custom_buoy_placement() -> void:
	_placing_buoys = false
	_placing_needed = 0
	_placed_buoy_positions.clear()
	_repositioning_buoys = false
	_selected_repo_slot = -1
	_hover_sat_idx = -1
	_queued_repo_positions.clear()
	_refresh_sensor_hud()
	queue_redraw()


func close_system() -> void:
	visible = false
	active_sys_id = ""
	orrery = {}
	live_entities = {}
	dragging = false
	_rmb_down = false
	_both_cam_pan = false
	_placing_buoys = false
	_placed_buoy_positions.clear()
	_repositioning_buoys = false
	_selected_repo_slot = -1
	_hover_sat_idx = -1
	_queued_repo_positions.clear()
	_zoom_out_notches = 0
	_zoom_anchor_active = false
	_exiting_to_galaxy = false
	_entry_fade = 1.0
	_apply_chrome_alpha(1.0)
	_position_top_bar_ctrl(breadcrumb_panel, _base_bar_top)
	_position_top_bar_ctrl(toggles_panel, _base_bar_top)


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
		var vis: Dictionary = FogOfWarType.system_visibility(state, state.player_faction, active_sys_id)
		var intel_lbl := str(vis.get("label", "NO INTEL")).to_upper()
		sys_title_lbl.text = "%s SYSTEM  ·  %s  ·  HYPER-LIMIT %.1f LM  ·  INTEL: %s" % [sname, ow_lbl, hl_lm, intel_lbl]
	_refresh_sensor_hud()
	queue_redraw()


func _refresh_sensor_hud() -> void:
	if state == null or active_sys_id == "" or not state.systems.has(active_sys_id):
		return
	var sys: Dictionary = state.systems[active_sys_id]
	# 1. Prominent top-center ONI Telemetry Spoof Countdown Banner
	var f_rem := float(sys.get("sensor_fouled_days", 0.0))
	var f_tot := maxf(1.0, float(sys.get("sensor_fouled_total_days", SensorNetSystemType.DEFAULT_FOULING_DAYS)))
	if fouling_panel != null:
		fouling_panel.visible = f_rem > 0.01
		if fouling_panel.visible:
			fouling_title_lbl.text = "ONI TELEMETRY SPOOF ACTIVE · %.1f DAYS LEFT" % f_rem
			fouling_bar.max_value = f_tot
			fouling_bar.value = f_rem
	# 2. Right-side Sensor Constellation Control Panel
	if sensor_panel != null:
		var tier := clampi(int(sys.get("sensor_net_tier", 0)), 0, SensorNetSystemType.MAX_TIER)
		if sensor_pips != null and tier != _last_sensor_tier:
			_last_sensor_tier = tier
			sensor_pips.level = tier
			sensor_pips.queue_redraw()
		var td := SensorNetSystemType.tier_def(tier)
		var alive := SensorNetSystemType.effective_sat_count(sys)
		var max_s := int(td["sat_count"])
		var dmg := maxi(0, int(sys.get("sensor_sats_damaged", 0)))
		var upk := int(td["monthly_upkeep"])
		var is_mine := str(sys.get("owner", "")) == state.player_faction
		sensor_status_lbl.text = "Tier %d · %s\nActive Buoys: %d / %d%s\nUpkeep: %d Cr / month" % [
			tier, str(td["label"]), alive, max_s, (" (%d offline)" % dmg) if dmg > 0 else "", upk
		]
		var work := SensorNetSystemType.active_work(sys)
		var has_work := not work.is_empty()
		sensor_work_box.visible = has_work
		if has_work:
			var w_done := float(work.get("days_done", 0.0))
			var w_tot := maxf(1.0, float(work.get("days_total", 14.0)))
			var w_left := maxf(0.0, w_tot - w_done)
			var s_tot := maxi(1, int(work.get("sats_to_deploy", 1)))
			var s_dep := clampi(int(work.get("sats_deployed", 0)), 0, s_tot)
			var w_kind_h: String = str(work.get("kind", "upgrade"))
			var w_lbl := ""
			if w_kind_h == "upgrade":
				w_lbl = "Deploying T%d Buoy %d/%d" % [int(work.get("target_tier", tier + 1)), mini(s_dep + 1, s_tot), s_tot]
			elif w_kind_h == "reposition":
				w_lbl = "Repositioning Buoy %d/%d" % [mini(s_dep + 1, s_tot), s_tot]
			else:
				w_lbl = "Replacing Buoy %d/%d" % [mini(s_dep + 1, s_tot), s_tot]
			sensor_work_lbl.text = "%s · %.1fd left\nTender: %s" % [w_lbl, w_left, str(work.get("ship_name", "MV Sensor Tender"))]
			sensor_work_bar.max_value = w_tot
			sensor_work_bar.value = w_done
		var upg := SensorNetSystemType.next_upgrade_cost(sys)
		var can_upg := is_mine and not has_work and not upg.is_empty()
		if not can_upg and _placing_buoys:
			_placing_buoys = false
			_placed_buoy_positions.clear()
		var can_repo: bool = is_mine and not has_work and alive > 0
		if not can_repo and _repositioning_buoys:
			_repositioning_buoys = false
			_selected_repo_slot = -1
			_hover_sat_idx = -1
			_queued_repo_positions.clear()
		var in_edit_mode: bool = _placing_buoys or _repositioning_buoys
		sensor_upg_btn.visible = can_upg and not in_edit_mode
		if sensor_upg_btn.visible:
			sensor_upg_btn.text = "Auto-Place T%d (%d Cr, %d Sp · %.0fd)" % [int(upg["next_tier"]), int(upg["cr"]), int(upg["spares"]), float(upg["days"])]
			sensor_upg_btn.tooltip_text = "Dispatch a tender immediately using the automated constellation layout (%d Cr/mo upkeep)." % int(upg["monthly_upkeep"])
		if sensor_custom_btn != null:
			sensor_custom_btn.visible = can_upg and not in_edit_mode
			if sensor_custom_btn.visible:
				sensor_custom_btn.text = "Custom Place T%d (%d New Buoys)" % [int(upg["next_tier"]), int(upg.get("new_sats", 1))]
				sensor_custom_btn.tooltip_text = "Preview exact sensor reach circles and click in the system to choose where each new buoy goes."
		if sensor_reposition_btn != null:
			sensor_reposition_btn.visible = can_repo and not in_edit_mode
			if sensor_reposition_btn.visible:
				sensor_reposition_btn.text = "Reposition Buoys (%d Cr/buoy)" % SensorNetSystemType.REPOSITION_COST_CR_PER_SAT
				sensor_reposition_btn.tooltip_text = "Click any existing buoy, then click its new spot inside the Hyper-Limit to relocate your sensor net."
		if sensor_reposition_confirm_btn != null:
			sensor_reposition_confirm_btn.visible = _repositioning_buoys and not _queued_repo_positions.is_empty()
			if sensor_reposition_confirm_btn.visible:
				var rc: Dictionary = SensorNetSystemType.reposition_cost(_queued_repo_positions.size())
				sensor_reposition_confirm_btn.text = "Dispatch Buoy Tug (%d · %d Cr · %.0fd)" % [int(rc["count"]), int(rc["cr"]), float(rc["days"])]
		if sensor_place_cancel_btn != null:
			sensor_place_cancel_btn.visible = in_edit_mode
			if in_edit_mode:
				sensor_place_cancel_btn.text = "Cancel Reposition [ESC]" if _repositioning_buoys else "Cancel Buoy Placement [ESC]"
		var rep := SensorNetSystemType.repair_cost(sys)
		sensor_rep_btn.visible = is_mine and not has_work and not in_edit_mode and not rep.is_empty()
		if sensor_rep_btn.visible:
			sensor_rep_btn.text = "Replace %d Buoy%s (%d Cr, %d Sp · %.0fd)" % [int(rep["count"]), "" if int(rep["count"]) == 1 else "s", int(rep["cr"]), int(rep["spares"]), float(rep["days"])]
			sensor_rep_btn.tooltip_text = "Dispatch a repair tender to replace destroyed sensor satellites."
		if _placing_buoys:
			sensor_max_lbl.visible = true
			sensor_max_lbl.add_theme_color_override("font_color", Color(0.45, 0.98, 0.92))
			sensor_max_lbl.text = "PLACING BUOY %d / %d (Reach %.0f)\nLeft-Click inside Hyper-Limit to place · Right-Click or ESC to cancel." % [_placed_buoy_positions.size() + 1, _placing_needed, _placing_ping_r]
		elif _repositioning_buoys:
			sensor_max_lbl.visible = true
			sensor_max_lbl.add_theme_color_override("font_color", Color(0.45, 0.98, 0.92))
			if _selected_repo_slot >= 0:
				sensor_max_lbl.text = "MOVING BUOY #%d (Reach %.0f)\nLeft-Click new spot inside Hyper-Limit · Right-Click to release." % [_selected_repo_slot + 1, _repo_ping_r]
			else:
				sensor_max_lbl.text = "REPOSITION MODE (%d queued)\nClick any active buoy to move it · ESC cancels." % _queued_repo_positions.size()
		elif not is_mine:
			sensor_max_lbl.visible = true
			sensor_max_lbl.add_theme_color_override("font_color", Color(0.68, 0.78, 0.88))
			sensor_max_lbl.text = "Claim or capture this system to upgrade its sensor array."
		elif has_work:
			sensor_max_lbl.visible = true
			sensor_max_lbl.add_theme_color_override("font_color", Color(0.68, 0.78, 0.88))
			sensor_max_lbl.text = "Escort your tender — hostile fleets can intercept and destroy it!"
		elif upg.is_empty():
			sensor_max_lbl.visible = true
			sensor_max_lbl.add_theme_color_override("font_color", Color(0.68, 0.78, 0.88))
			sensor_max_lbl.text = "MAX COVERAGE (Tier 3 Core Constellation)."
		else:
			sensor_max_lbl.visible = false


func _process(delta: float) -> void:
	if not visible or state == null or active_sys_id == "":
		return
	if modal_blocking:
		return
	var moved_cam := false
	if not clock_paused:
		# Build 322: Calmer Orrery pacing synced to ~0.25 game-days/sec base
		anim_time += delta * clampf(clock_speed * 0.55, 0.22, 2.4)
	var focus_ctrl := get_viewport().gui_get_focus_owner()
	var pan_v := Vector2.ZERO
	if not (focus_ctrl is LineEdit or focus_ctrl is TextEdit):
		if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
			pan_v.x -= 1.0
		if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
			pan_v.x += 1.0
		if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
			pan_v.y -= 1.0
		if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
			pan_v.y += 1.0
	var dt_pan_o: float = minf(delta, 0.1)
	if pan_v != Vector2.ZERO:
		_zoom_anchor_active = false
		_cam_pan_lerping = false
		var target_ov: Vector2 = pan_v.normalized() * (ORRERY_PAN_PX_PER_S / maxf(0.25, cam_zoom))
		_cam_pan_vel = _cam_pan_vel.lerp(target_ov, 1.0 - exp(-14.0 * dt_pan_o))
	elif _cam_pan_vel.length_squared() > 0.25:
		_cam_pan_vel *= exp(-12.0 * dt_pan_o)
		if _cam_pan_vel.length() < 2.0:
			_cam_pan_vel = Vector2.ZERO
	if _cam_pan_vel != Vector2.ZERO:
		cam_center += _cam_pan_vel * dt_pan_o
		moved_cam = true
	if _cam_pan_lerping:
		cam_center = cam_center.lerp(_cam_target_center, 1.0 - exp(-10.0 * delta))
		if cam_center.distance_to(_cam_target_center) < 0.75:
			cam_center = _cam_target_center
			_cam_pan_lerping = false
		moved_cam = true
	if not _external_dive_control:
		if _entry_fade < 1.0:
			_entry_fade = minf(1.0, _entry_fade + delta * 5.2)
			moved_cam = true
		if absf(cam_zoom - target_cam_zoom) > 0.0008:
			cam_zoom = lerpf(cam_zoom, target_cam_zoom, 1.0 - exp(-14.0 * delta))
			if absf(cam_zoom - target_cam_zoom) <= 0.0008:
				cam_zoom = target_cam_zoom
				_zoom_anchor_active = false
			if _zoom_anchor_active:
				cam_center = _zoom_anchor_world - (_zoom_anchor_screen - size * 0.5) / maxf(0.05, cam_zoom)
			moved_cam = true
		var fit_z_p: float = _fit_zoom()
		var exit_z_p: float = maxf(ZOOM_MIN + 0.02, fit_z_p * 0.58)
		var fade_start_z_p: float = fit_z_p * 0.80
		var out_alpha_p: float = clampf((cam_zoom - exit_z_p) / maxf(0.05, fade_start_z_p - exit_z_p), 0.0, 1.0)
		_apply_chrome_alpha(_entry_fade * out_alpha_p)
		if not _exiting_to_galaxy and cam_zoom <= exit_z_p and target_cam_zoom <= exit_z_p + 0.02:
			_exiting_to_galaxy = true
			emit_signal("exit_to_galaxy_seamless")
			return
	# Build 322: Smooth 60fps visual fleet interpolation & wake trails
	_update_visual_fleet_kinematics(delta)
	if not clock_paused or moved_cam or live_entities.is_empty():
		if live_entities.is_empty():
			_entity_refresh_accum = 0.0
			live_entities = SystemOrreryDataType.collect_live_entities(state, active_sys_id, orrery, anim_time)
		elif not clock_paused:
			_entity_refresh_accum += delta
			if _entity_refresh_accum >= ENTITY_REFRESH_INTERVAL:
				_entity_refresh_accum = 0.0
				live_entities = SystemOrreryDataType.collect_live_entities(state, active_sys_id, orrery, anim_time)
		queue_redraw()


func _update_visual_fleet_kinematics(delta: float) -> void:
	var flts: Array = live_entities.get("fleets", []) as Array
	var active_ids: Dictionary = {}
	var pos_alpha: float = 1.0 - exp(-12.0 * delta)
	var dir_alpha: float = 1.0 - exp(-10.0 * delta)
	for f_item in flts:
		var fd: Dictionary = f_item
		var fid: String = str(fd.get("id", ""))
		if fid == "":
			continue
		active_ids[fid] = true
		var tgt_p: Vector2 = Vector2(fd.get("pos", Vector2.ZERO))
		var tgt_d: Vector2 = Vector2(fd.get("vel_dir", Vector2.UP))
		if tgt_d.length_squared() < 0.001:
			tgt_d = Vector2.UP
		else:
			tgt_d = tgt_d.normalized()
		var spd_f: float = float(fd.get("speed_frac", 0.0))
		if bool(fd.get("in_transit", false)):
			spd_f = 1.0
		if not _vis_fleets.has(fid):
			_vis_fleets[fid] = {"pos": tgt_p, "dir": tgt_d, "trail": [tgt_p], "speed": spd_f}
			continue
		var vf: Dictionary = _vis_fleets[fid] as Dictionary
		var cur_p: Vector2 = Vector2(vf["pos"])
		var cur_d: Vector2 = Vector2(vf["dir"])
		if cur_p.distance_to(tgt_p) > 95.0:
			cur_p = tgt_p
			vf["trail"] = [tgt_p]
		else:
			cur_p = cur_p.lerp(tgt_p, pos_alpha)
		var ca: float = cur_d.angle()
		var da: float = wrapf(tgt_d.angle() - ca, -PI, PI)
		cur_d = Vector2.from_angle(ca + da * dir_alpha)
		vf["pos"] = cur_p
		vf["dir"] = cur_d
		vf["speed"] = lerpf(float(vf["speed"]), spd_f, clampf(delta * 6.0, 0.0, 1.0))
		var trail_pts: Array = vf["trail"] as Array
		if trail_pts.is_empty() or Vector2(trail_pts[trail_pts.size() - 1]).distance_to(cur_p) >= 3.2:
			trail_pts.append(cur_p)
			while trail_pts.size() > 14:
				trail_pts.pop_front()
	for old_id in _vis_fleets.keys().duplicate():
		if not active_ids.has(old_id):
			_vis_fleets.erase(old_id)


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


func _pick_sat_idx_at(mpos: Vector2) -> int:
	for qk in _queued_repo_positions.keys():
		var qp_s: Vector2 = _world_to_screen(Vector2(_queued_repo_positions[qk]))
		if qp_s.distance_to(mpos) <= 18.0:
			return int(qk)
	var sats: Array = orrery.get("satellites", []) as Array
	var best_idx: int = -1
	var best_d: float = 18.0
	for si in range(sats.size()):
		var sd: Dictionary = sats[si]
		var sp_s: Vector2 = _world_to_screen(Vector2(sd.get("pos", Vector2.ZERO)))
		var d: float = sp_s.distance_to(mpos)
		if d <= best_d:
			best_d = d
			best_idx = si
	return best_idx


func _gui_input(event: InputEvent) -> void:
	if not visible or state == null or active_sys_id == "":
		return
	if event is InputEventMagnifyGesture:
		var mg := event as InputEventMagnifyGesture
		var mpos_mg: Vector2 = get_local_mouse_position()
		_zoom_anchor_screen = mpos_mg
		_zoom_anchor_world = _screen_to_world(mpos_mg)
		_zoom_anchor_active = true
		target_cam_zoom = clampf(target_cam_zoom * mg.factor, ZOOM_MIN, ZOOM_MAX)
		queue_redraw()
		accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_out_notches = 0
			_zoom_anchor_screen = mb.position
			_zoom_anchor_world = _screen_to_world(mb.position)
			_zoom_anchor_active = true
			var z_step := pow(1.10, maxf(0.25, mb.factor))
			target_cam_zoom = clampf(target_cam_zoom * z_step, ZOOM_MIN, ZOOM_MAX)
			queue_redraw()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_anchor_screen = mb.position
			_zoom_anchor_world = _screen_to_world(mb.position)
			_zoom_anchor_active = true
			var z_step_d := pow(1.10, maxf(0.25, mb.factor))
			target_cam_zoom = clampf(target_cam_zoom / z_step_d, ZOOM_MIN, ZOOM_MAX)
			queue_redraw()
			accept_event()
		elif mb.pressed and ((mb.button_index == MOUSE_BUTTON_RIGHT and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)) or (mb.button_index == MOUSE_BUTTON_LEFT and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))):
			_both_cam_pan = true
			_rmb_down = false
			dragging = false
			accept_event()
			return
		elif _both_cam_pan and not mb.pressed and (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT):
			if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
				_both_cam_pan = false
			_rmb_down = false
			dragging = false
			accept_event()
			return
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			dragging = mb.pressed
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if mb.shift_pressed:
				dragging = true
				accept_event()
				return
			if _placing_buoys:
				var place_w := _clamp_buoy_world_pos(_screen_to_world(mb.position))
				_placed_buoy_positions.append(place_w)
				if _placed_buoy_positions.size() >= _placing_needed:
					var pts_to_use: Array = _placed_buoy_positions.duplicate()
					_placing_buoys = false
					_placed_buoy_positions.clear()
					var u_res := SensorNetSystemType.upgrade_sensor_net(state, state.player_faction, active_sys_id, pts_to_use)
					refresh_from_state()
					emit_signal("sensor_net_changed", str(u_res.get("msg", "")))
				else:
					_refresh_sensor_hud()
					queue_redraw()
				accept_event()
				return
			if _repositioning_buoys:
				if _selected_repo_slot < 0:
					var picked_sat: int = _pick_sat_idx_at(mb.position)
					if picked_sat >= 0:
						_selected_repo_slot = picked_sat
						_placing_cursor_world = _clamp_buoy_world_pos(_screen_to_world(mb.position))
						_refresh_sensor_hud()
						queue_redraw()
				else:
					var dest_w: Vector2 = _clamp_buoy_world_pos(_screen_to_world(mb.position))
					_queued_repo_positions[_selected_repo_slot] = dest_w
					_selected_repo_slot = -1
					_refresh_sensor_hud()
					queue_redraw()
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
			_rmb_down = true
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and not mb.pressed:
			var was_click := _rmb_down
			_rmb_down = false
			if was_click and _repositioning_buoys:
				if _selected_repo_slot >= 0:
					_selected_repo_slot = -1
					_refresh_sensor_hud()
					queue_redraw()
				else:
					_cancel_custom_buoy_placement()
				accept_event()
				return
			if was_click and _placing_buoys:
				_cancel_custom_buoy_placement()
				accept_event()
				return
			if was_click:
				var gmpos := get_global_mouse_position()
				var wpos := _screen_to_world(mb.position)
				var r_flt := _pick_fleet_at(mb.position)
				if r_flt != "":
					emit_signal("poi_context_menu_requested", gmpos, {"kind": "fleet", "id": r_flt, "sys_id": active_sys_id, "pos": wpos})
				elif _is_over_wormhole(mb.position):
					var wh_r: Dictionary = orrery.get("wormhole_node", {})
					emit_signal("poi_context_menu_requested", gmpos, {"kind": "wormhole", "id": str(wh_r.get("id", "")), "name": str(wh_r.get("name", "Wormhole")), "sys_id": active_sys_id, "pos": Vector2(wh_r.get("pos", wpos))})
				else:
					var r_inst := _pick_install_at(mb.position)
					if not r_inst.is_empty():
						emit_signal("poi_context_menu_requested", gmpos, {"kind": "installation", "install_kind": str(r_inst.get("kind", "")), "id": str(r_inst.get("id", "")), "name": str(r_inst.get("name", "")), "owner": str(r_inst.get("owner", "")), "sys_id": active_sys_id, "pos": Vector2(r_inst.get("pos", wpos))})
					else:
						var r_pl := _pick_planet_at(mb.position)
						if not r_pl.is_empty():
							emit_signal("poi_context_menu_requested", gmpos, {"kind": "planet", "id": str(r_pl.get("id", "")), "name": str(r_pl.get("name", "")), "sys_id": active_sys_id, "pos": SystemOrreryDataType.planet_pos_at(r_pl, anim_time)})
						else:
							emit_signal("poi_context_menu_requested", gmpos, {"kind": "empty", "sys_id": active_sys_id, "pos": wpos})
			accept_event()
	elif event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE and (_placing_buoys or _repositioning_buoys):
		_cancel_custom_buoy_placement()
		accept_event()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _placing_buoys or _repositioning_buoys:
			_placing_cursor_world = _clamp_buoy_world_pos(_screen_to_world(mm.position))
		if _repositioning_buoys:
			_hover_sat_idx = _pick_sat_idx_at(mm.position)
		if _both_cam_pan or ((mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and (mm.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0):
			_both_cam_pan = true
			_rmb_down = false
			dragging = false
			_zoom_anchor_active = false
			_cam_pan_lerping = false
			_cam_pan_vel = Vector2.ZERO
			cam_center -= mm.relative / maxf(0.05, cam_zoom)
			queue_redraw()
			accept_event()
			return
		if dragging:
			_zoom_anchor_active = false
			_cam_pan_lerping = false
			_cam_pan_vel = Vector2.ZERO
			cam_center -= mm.relative / maxf(0.05, cam_zoom)
			queue_redraw()
			accept_event()
		else:
			var next_exit: String = _pick_exit_at(mm.position)
			var next_fleet: String = _pick_fleet_at(mm.position)
			var hi: Dictionary = _pick_install_at(mm.position)
			var next_inst: String = str(hi.get("id", "")) if not hi.is_empty() else ""
			var hp: Dictionary = _pick_planet_at(mm.position)
			var next_pl: String = str(hp.get("id", "")) if not hp.is_empty() else ""
			var next_wh: bool = _is_over_wormhole(mm.position)
			var hov_changed: bool = (next_exit != hover_exit_id) or (next_fleet != hover_fleet_id) or (next_inst != hover_install_id) or (next_pl != hover_planet_id) or (next_wh != hover_wormhole) or _placing_buoys or _repositioning_buoys
			var new_target_hov: bool = (next_exit != "" and next_exit != hover_exit_id) or (next_fleet != "" and next_fleet != hover_fleet_id) or (next_inst != "" and next_inst != hover_install_id) or (next_pl != "" and next_pl != hover_planet_id) or (next_wh and not hover_wormhole)
			hover_exit_id = next_exit
			hover_fleet_id = next_fleet
			hover_install_id = next_inst
			hover_planet_id = next_pl
			hover_wormhole = next_wh
			if new_target_hov:
				UiAudioType.play_cue("hover_tick")
			if hov_changed:
				queue_redraw()


func _draw() -> void:
	if not visible or orrery.is_empty():
		return
	_placed_label_rects.clear()
	var font_reg: Font = CicThemeType.mono_font()
	var font_bold: Font = CicThemeType.mono_bold_font()
	var bg_col: Color = CicThemeType.token("bg_space")
	var grid_col: Color = CicThemeType.token("grid_line")
	var accent_p: Color = CicThemeType.token("accent_primary")
	var accent_s: Color = CicThemeType.token("accent_secondary")
	var txt_main: Color = CicThemeType.token("text_main")
	var txt_muted: Color = CicThemeType.token("text_muted")
	var alert_col: Color = CicThemeType.token("alert")
	var good_col: Color = CicThemeType.token("good")

	# 1. Deep-space petrol-slate backdrop, subtle nebula vignette & sparse crisp starfield
	draw_rect(Rect2(Vector2.ZERO, size), bg_col, true)
	if _neb_tex_a == null:
		_neb_tex_a = CicWidgetsType.make_radial_glow_texture(Color(0.08, 0.22, 0.26, 0.22), Color(0.04, 0.13, 0.17, 0.10), Color(0.0, 0.0, 0.0, 0.0), 128)
	if _neb_tex_b == null:
		_neb_tex_b = CicWidgetsType.make_radial_glow_texture(Color(0.14, 0.16, 0.22, 0.16), Color(0.06, 0.10, 0.15, 0.07), Color(0.0, 0.0, 0.0, 0.0), 128)
	draw_texture_rect(_neb_tex_a, Rect2(size * Vector2(0.08, 0.04), size * Vector2(0.68, 0.78)), false)
	draw_texture_rect(_neb_tex_b, Rect2(size * Vector2(0.32, 0.22), size * Vector2(0.62, 0.72)), false)
	for st_i in _stars_bg:
		var sd: Dictionary = st_i
		var sp := Vector2(float(sd["nx"]) * size.x, float(sd["ny"]) * size.y)
		draw_circle(sp, float(sd["sz"]) * 0.85, Color(0.84, 0.92, 0.96, float(sd["al"]) * 0.82))

	var center := _world_to_screen(Vector2.ZERO)
	var hl_r := float(orrery.get("hyper_limit_radius", SystemOrreryDataType.HYPER_LIMIT_RADIUS))
	var hl_px := hl_r * cam_zoom

	# Whisper-faint (3-5% opacity max) polar astrolabe grid
	var spoke_col := Color(grid_col.r, grid_col.g, grid_col.b, 0.032)
	var card_col := Color(accent_p.r, accent_p.g, accent_p.b, 0.046)
	for spk in range(12):
		var sa := float(spk) * (TAU / 12.0)
		var is_card := (spk % 3 == 0)
		var s_dir := Vector2.from_angle(sa)
		var p_in := center + s_dir * (36.0 * cam_zoom)
		var p_out := center + s_dir * (hl_px + (24.0 if is_card else 12.0) * cam_zoom)
		draw_line(p_in, p_out, card_col if is_card else spoke_col, 1.0, false)
		if is_card:
			var s_perp := s_dir.orthogonal()
			var tick_step: float = maxf(28.0, hl_px / 7.0)
			var t_dist: float = tick_step
			while t_dist < hl_px - 6.0:
				var tp := center + s_dir * t_dist
				draw_line(tp - s_perp * 3.5, tp + s_perp * 3.5, Color(accent_p.r, accent_p.g, accent_p.b, 0.048), 1.0, false)
				t_dist += tick_step
	# Subtle cardinal degree callouts (00° / 90° / 180° / 270°)
	var deg_col := Color(txt_muted.r, txt_muted.g, txt_muted.b, 0.34)
	draw_string(font_reg, center + Vector2(-10.0, -hl_px - 22.0), "00°", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, deg_col)
	draw_string(font_reg, center + Vector2(hl_px + 10.0, 4.0), "90°", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, deg_col)
	draw_string(font_reg, center + Vector2(-12.0, hl_px + 18.0), "180°", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, deg_col)
	draw_string(font_reg, center + Vector2(-hl_px - 32.0, 4.0), "270°", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, deg_col)

	# 2. Navigational Hazards (Nebula Clouds & Real Rocky Sunlit 2D Asteroid Belts)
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
			_draw_rocky_asteroid_belt(center, hz, font_reg, font_bold)

	# 3. Hairline Planetary Orbit Rings with Fine Degree Ticks
	if show_orbits:
		for p_item in (orrery.get("planets", []) as Array):
			var pd: Dictionary = p_item
			var orb_px := float(pd.get("orbit_r", 120.0)) * cam_zoom
			var is_sel_p := (str(pd.get("id", "")) == selected_body_id)
			var orb_col := Color(accent_p.r, accent_p.g, accent_p.b, 0.44) if is_sel_p else Color(accent_p.r, accent_p.g, accent_p.b, 0.14)
			draw_arc(center, orb_px, 0.0, TAU, 96, orb_col, 1.2 if is_sel_p else 1.0, true)
			# Fine 15-degree hairline tick marks
			for ti_o in range(24):
				var ta_o: float = float(ti_o) * (TAU / 24.0)
				var td_o := Vector2.from_angle(ta_o)
				var t_half: float = 4.5 if (ti_o % 6 == 0) else 2.4
				var t_alpha: float = 0.28 if (ti_o % 6 == 0) else 0.13
				if is_sel_p:
					t_alpha *= 1.8
				draw_line(center + td_o * (orb_px - t_half), center + td_o * (orb_px + t_half), Color(accent_p.r, accent_p.g, accent_p.b, minf(0.75, t_alpha)), 1.0, true)

	# 4. Glowing Dashed Hyper-Limit Perimeter Ring & Directional Hyper-Lane Exit Arrows
	if show_hyper_limit:
		var segs := 64
		var hl_glow_col := Color(accent_p.r, accent_p.g, accent_p.b, 0.14)
		var hl_col := Color(accent_p.r, accent_p.g, accent_p.b, 0.62)
		for s_i in range(segs):
			if s_i % 2 == 1:
				continue
			var a0 := (float(s_i) / float(segs)) * TAU
			var a1 := (float(s_i) + 0.72) / float(segs) * TAU
			draw_arc(center, hl_px, a0, a1, 4, hl_glow_col, 5.0, true)
			draw_arc(center, hl_px, a0, a1, 4, hl_col, 1.8, true)
		# Crisp degree ticks around the Hyper-Limit Perimeter ring (Falling Frontier orbital telemetry)
		for d_i in range(24):
			var da: float = float(d_i) * (TAU / 24.0)
			var dd := Vector2.from_angle(da)
			var t_len: float = 7.0 if (d_i % 3 == 0) else 3.5
			draw_line(center + dd * (hl_px - t_len), center + dd * (hl_px + 2.0), Color(accent_p.r, accent_p.g, accent_p.b, 0.56 if (d_i % 3 == 0) else 0.28), 1.0, true)
		var hl_lbl := "HYPER-LIMIT PERIMETER · %.1f LM" % float(orrery.get("hyper_limit_lm", 20.0))
		var hl_w: float = font_bold.get_string_size(hl_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		var hl_rect := Rect2(center.x - hl_w * 0.5 - 6.0, center.y - hl_px - 19.0, hl_w + 12.0, 14.0)
		draw_rect(hl_rect, Color(0.016, 0.042, 0.064, 0.84), true)
		draw_rect(hl_rect, Color(accent_p.r, accent_p.g, accent_p.b, 0.34), false, 1.0)
		draw_string(font_bold, Vector2(hl_rect.position.x + 6.0, hl_rect.end.y - 3.5), hl_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(accent_p.r, accent_p.g, accent_p.b, 0.92))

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
			draw_string(font_bold if is_hov else font_reg, Vector2(lbl_x, lbl_p.y + 4.0), tag, lbl_align, 150.0, 11 if is_hov else 10, txt_main if is_hov else arrow_col)

	# 5. Wormhole Junction / Terminus Node (inside the Hyper-Limit)
	var wh_node: Dictionary = orrery.get("wormhole_node", {})
	if not wh_node.is_empty():
		var wh_p := _world_to_screen(Vector2(wh_node["pos"]))
		var wh_sel := (str(wh_node.get("id", "")) == selected_body_id) or hover_wormhole
		var pulse := 1.0 + 0.14 * sin(anim_time * 3.0)
		var wh_r := (16.0 if bool(wh_node.get("is_hub", false)) else 12.0) * pulse
		draw_circle(wh_p, wh_r * 1.45, Color(0.28, 0.86, 1.0, 0.14))
		draw_arc(wh_p, wh_r * 1.32, -anim_time * 0.5, -anim_time * 0.5 + TAU * 0.86, 28, Color(0.42, 0.94, 1.0, 0.42), 1.2, true)
		draw_arc(wh_p, wh_r, anim_time * 0.9, anim_time * 0.9 + TAU * 0.78, 24, Color(0.98, 0.86, 0.36, 0.95), 2.2 if wh_sel else 1.7, true)
		draw_arc(wh_p, wh_r * 0.62, -anim_time * 1.3, -anim_time * 1.3 + TAU * 0.72, 18, Color(0.44, 0.96, 1.0, 0.92), 1.6, true)
		draw_circle(wh_p, 3.6, Color(1.0, 0.98, 0.86, 1.0))
		# Build 322: Visible 0.5d wormhole transit pulse rings inside the Orrery
		if state != null:
			for wp_raw in state.recent_wormhole_pulses:
				if typeof(wp_raw) == TYPE_DICTIONARY:
					var wpd: Dictionary = wp_raw
					if str(wpd.get("sys_id", "")) == active_sys_id:
						var age_w: float = float(state.day_float) - float(wpd.get("born_day", 0.0))
						if age_w >= 0.0 and age_w <= 1.6:
							var wf: float = age_w / 1.6
							draw_arc(wh_p, wh_r + wf * 64.0 * cam_zoom, 0.0, TAU, 36, Color(0.48, 0.98, 1.0, (1.0 - wf) * 0.72), 2.2 * (1.0 - wf * 0.5), true)
		# Build 329: Wormhole Lockout barrier ring inside the Orrery
		var wh_locked: bool = bool(wh_node.get("wormhole_locked", false)) or float(wh_node.get("wormhole_lockout_days", 0.0)) > 0.01
		if wh_locked:
			var wh_lock_col := Color(1.0, 0.34, 0.28, 0.92)
			for li in range(6):
				var la0: float = float(li) * (TAU / 6.0) + 0.12
				draw_arc(wh_p, wh_r * 1.62, la0, la0 + (TAU / 6.0) - 0.24, 6, wh_lock_col, 2.2, true)
		var base_wh_r: float = 16.0 if bool(wh_node.get("is_hub", false)) else 12.0
		var wh_lbl: String = str(wh_node.get("name", "Wormhole")).to_upper()
		if wh_locked:
			wh_lbl += " · LOCKED"
		var wh_w: float = font_bold.get_string_size(wh_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		var wh_base_y: float = wh_p.y + base_wh_r * 1.14 + 14.0
		var raw_wh_rect := Rect2(wh_p.x - wh_w * 0.5 - 5.0, wh_base_y - 10.5, wh_w + 10.0, 14.5)
		var wh_rect: Rect2 = _place_orrery_label_rect(raw_wh_rect, wh_p)
		draw_rect(wh_rect, Color(0.12, 0.024, 0.024, 0.90) if wh_locked else Color(0.016, 0.040, 0.062, 0.86), true)
		draw_rect(wh_rect, Color(1.0, 0.34, 0.28, 0.72) if wh_locked else Color(0.98, 0.86, 0.36, 0.42), false, 1.0)
		draw_string(font_bold, Vector2(wh_rect.position.x + 5.0, wh_rect.end.y - 3.5), wh_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.52, 0.46, 0.98) if wh_locked else Color(0.98, 0.88, 0.44, 0.95))

	# 6. Primary / Binary Star(s) with smooth radial starbloom corona
	var stars: Array = orrery.get("stars", [])
	for s_item in stars:
		var sd: Dictionary = s_item
		var sp := _world_to_screen(Vector2(sd.get("offset", Vector2.ZERO)))
		var sr := maxf(8.0, float(sd.get("radius", 22.0)) * cam_zoom)
		var scol := Color(sd.get("color", Color(1.0, 0.92, 0.68, 1.0)))
		var bloom_r: float = sr * 3.4
		var b_key: String = scol.to_html(false)
		var s_tex: GradientTexture2D = _star_bloom_cache.get(b_key, null) as GradientTexture2D
		if s_tex == null:
			s_tex = CicWidgetsType.make_radial_glow_texture(Color(1.0, 0.99, 0.94, 0.92), Color(scol.r, scol.g, scol.b, 0.42), Color(scol.r, scol.g, scol.b, 0.0), 128)
			_star_bloom_cache[b_key] = s_tex
		draw_texture_rect(s_tex, Rect2(sp - Vector2(bloom_r, bloom_r), Vector2(bloom_r * 2.0, bloom_r * 2.0)), false)
		draw_circle(sp, sr * 0.92, scol)
		draw_circle(sp, sr * 0.54, Color(1.0, 1.0, 0.97, 0.96))
		draw_arc(sp, sr * 1.42, 0.0, TAU, 36, Color(accent_p.r, accent_p.g, accent_p.b, 0.30), 1.0, true)
	if not stars.is_empty():
		var s0: Dictionary = stars[0]
		var star_lbl := "%s · %s" % [str(orrery.get("system_name", "")).to_upper(), str(s0.get("spectral", "G2V"))]
		if stars.size() >= 2:
			star_lbl = "%s A/B · BINARY" % str(orrery.get("system_name", "")).to_upper()
		var sl_w: float = font_bold.get_string_size(star_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		var sl_y: float = center.y + maxf(28.0, 36.0 * cam_zoom) + 18.0
		var raw_sl_rect := Rect2(center.x - sl_w * 0.5 - 5.0, sl_y - 11.0, sl_w + 10.0, 15.0)
		var sl_rect: Rect2 = _place_orrery_label_rect(raw_sl_rect, center)
		draw_rect(sl_rect, Color(0.016, 0.040, 0.062, 0.82), true)
		draw_rect(sl_rect, Color(accent_p.r, accent_p.g, accent_p.b, 0.30), false, 1.0)
		draw_string(font_bold, Vector2(sl_rect.position.x + 5.0, sl_rect.end.y - 4.0), star_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, txt_muted)

	# 7. Planets & Moons (with directional day/night shading facing the primary star)
	for p_item in (orrery.get("planets", []) as Array):
		var pd: Dictionary = p_item
		var pid := str(pd.get("id", ""))
		var pp := _world_to_screen(SystemOrreryDataType.planet_pos_at(pd, anim_time))
		var pr := maxf(4.8, float(pd.get("radius", 8.0)) * cam_zoom)
		var pcol := Color(pd.get("color", Color(0.55, 0.78, 0.92, 1.0)))
		var is_p_sel := (pid == selected_body_id) or (pid == hover_planet_id)
		var to_star: Vector2 = (center - pp).normalized() if center.distance_to(pp) > 1.0 else Vector2(-0.7, -0.7)
		var sun_ang: float = to_star.angle()
		var is_hab_p: bool = bool(pd.get("primary", false)) or bool(pd.get("habitable", false))
		var is_ring_p: bool = bool(pd.get("ringed", false))
		if is_ring_p:
			draw_arc(pp, pr * 1.72, 0.18, TAU - 0.18, 28, Color(pcol.r, pcol.g, pcol.b, 0.44), 1.8, true)
		# Build 401 (Packet 08): Cached procedural shaded planet sphere rotating toward the central star
		var p_tex: ImageTexture = _get_shaded_planet_tex(pid, pcol, is_hab_p, is_ring_p)
		draw_set_transform(pp, sun_ang, Vector2.ONE)
		draw_texture_rect(p_tex, Rect2(-pr, -pr, pr * 2.0, pr * 2.0), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if is_hab_p:
			if _atmo_tex == null:
				_atmo_tex = CicWidgetsType.make_radial_glow_texture(Color(0.36, 0.84, 0.92, 0.0), Color(0.36, 0.84, 0.92, 0.24), Color(0.0, 0.0, 0.0, 0.0), 64)
			var ar_p: float = pr * 1.48
			draw_texture_rect(_atmo_tex, Rect2(pp - Vector2(ar_p, ar_p), Vector2(ar_p * 2.0, ar_p * 2.0)), false)
		if bool(pd.get("primary", false)):
			draw_arc(pp, pr + 4.5, 0.0, TAU, 24, Color(accent_p.r, accent_p.g, accent_p.b, 0.55), 1.0, true)
		if is_p_sel:
			draw_arc(pp, pr + 7.5, 0.0, TAU, 24, accent_s, 1.8, true)
		# Moons
		var m_cnt := int(pd.get("moons", 0))
		for m_i in range(m_cnt):
			var ma := anim_time * (0.45 + float(m_i) * 0.22) + float(m_i) * 2.1
			var mp := pp + Vector2.from_angle(ma) * (pr + 7.0 + float(m_i) * 4.5)
			draw_circle(mp, 1.9, Color(0.84, 0.88, 0.92, 0.85))
		var pl_lbl := str(pd.get("name", ""))
		var is_prim_p: bool = bool(pd.get("primary", false))
		var pl_font: Font = font_bold if (is_prim_p or is_p_sel) else font_reg
		var pl_sz: int = 11 if is_prim_p else 10
		# Build 324: Measure with fixed font_bold/11 so hovering never shifts neighbor labels
		var pl_w: float = font_bold.get_string_size(pl_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var raw_pl_rect := Rect2(pp.x + pr + 8.0 - 4.0, pp.y + 4.0 - 11.5, pl_w + 8.0, 15.5)
		var pl_rect: Rect2 = _place_orrery_label_rect(raw_pl_rect, pp)
		draw_rect(pl_rect, Color(0.016, 0.040, 0.062, 0.86), true)
		draw_rect(pl_rect, Color(accent_p.r, accent_p.g, accent_p.b, 0.38 if (is_prim_p or is_p_sel) else 0.20), false, 1.0)
		draw_string(pl_font, Vector2(pl_rect.position.x + 4.0, pl_rect.end.y - 3.5), pl_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, pl_sz, txt_main if (is_prim_p or is_p_sel) else txt_muted)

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
		var inst_lbl := str(inst.get("name", ""))
		var inst_font: Font = font_bold if i_sel else font_reg
		var inst_w: float = font_bold.get_string_size(inst_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		var raw_inst_rect := Rect2(ip.x + 12.0 - 4.0, ip.y + 4.0 - 10.5, inst_w + 8.0, 14.5)
		var inst_rect: Rect2 = _place_orrery_label_rect(raw_inst_rect, ip)
		draw_rect(inst_rect, Color(0.016, 0.040, 0.062, 0.86), true)
		draw_line(inst_rect.position, Vector2(inst_rect.position.x, inst_rect.end.y), icol, 2.0)
		draw_string(inst_font, Vector2(inst_rect.position.x + 4.0, inst_rect.end.y - 3.5), inst_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, txt_main if i_sel else icol)

	# 8b. System Sensor Satellite Arrays, Baseline Planet/Depot/Station Sensors & Custom Placement Preview
	var fouled_days := float(orrery.get("sensor_fouled_days", 0.0))
	if show_sensors:
		# Baseline orbital traffic-control sensors on owned habitable planets, depots, shipyards, forts & wormholes
		var sys_ow := str(orrery.get("owner", ""))
		if sys_ow != "":
			var base_s_col := Color(0.46, 0.74, 0.96, 1.0)
			for p_s in (orrery.get("planets", []) as Array):
				var pd_s: Dictionary = p_s
				if bool(pd_s.get("primary", false)) or bool(pd_s.get("habitable", false)):
					var p_sc := _world_to_screen(SystemOrreryDataType.planet_pos_at(pd_s, anim_time))
					var p_sr := FogOfWarType.PLANET_SENSOR_RADIUS * cam_zoom
					draw_arc(p_sc, p_sr, 0.0, TAU, 36, Color(base_s_col.r, base_s_col.g, base_s_col.b, 0.18), 1.0, true)
			for inst_s in (orrery.get("installations", []) as Array):
				var id_s: Dictionary = inst_s
				var irad := FogOfWarType.installation_sensor_radius(str(id_s.get("kind", "")))
				if irad > 0.0 and str(id_s.get("owner", "")) == sys_ow:
					var i_sc := _world_to_screen(Vector2(id_s["pos"]))
					var i_sr := irad * cam_zoom
					draw_arc(i_sc, i_sr, 0.0, TAU, 28, Color(base_s_col.r, base_s_col.g, base_s_col.b, 0.16), 1.0, true)
			if not wh_node.is_empty():
				var wh_sc := _world_to_screen(Vector2(wh_node["pos"]))
				var wh_sr := FogOfWarType.WORMHOLE_SENSOR_RADIUS * cam_zoom
				draw_arc(wh_sc, wh_sr, 0.0, TAU, 28, Color(0.96, 0.84, 0.42, 0.18), 1.0, true)
		var sats: Array = orrery.get("satellites", [])
		if _sensor_dome_tex_cyan == null:
			_sensor_dome_tex_cyan = CicWidgetsType.make_radial_glow_texture(Color(0.36, 0.92, 0.88, 0.13), Color(0.32, 0.84, 0.80, 0.055), Color(0.0, 0.0, 0.0, 0.0), 128)
		if _sensor_dome_tex_foul == null:
			_sensor_dome_tex_foul = CicWidgetsType.make_radial_glow_texture(Color(0.96, 0.42, 0.86, 0.14), Color(0.88, 0.32, 0.78, 0.05), Color(0.0, 0.0, 0.0, 0.0), 128)
		for sat_item in sats:
			var sat: Dictionary = sat_item
			var sp_s := _world_to_screen(Vector2(sat["pos"]))
			var pr_px := float(sat.get("ping_radius", 110.0)) * cam_zoom
			var is_fouled := bool(sat.get("fouled", false)) or fouled_days > 0.01
			var sat_col := Color(0.96, 0.42, 0.86, 0.95) if is_fouled else Color(0.32, 0.84, 0.80, 0.90)
			# Translucent cyan radial sensor-coverage dome
			var dome_tex: GradientTexture2D = _sensor_dome_tex_foul if is_fouled else _sensor_dome_tex_cyan
			draw_texture_rect(dome_tex, Rect2(sp_s - Vector2(pr_px, pr_px), Vector2(pr_px * 2.0, pr_px * 2.0)), false)
			var dash_segs := 32
			var ring_a: float = 0.24 if not is_fouled else 0.42
			for ds_i in range(dash_segs):
				if ds_i % 2 == 1:
					continue
				var da0: float = (float(ds_i) / float(dash_segs)) * TAU
				var da1: float = ((float(ds_i) + 0.68) / float(dash_segs)) * TAU
				draw_arc(sp_s, pr_px, da0, da1, 3, Color(sat_col.r, sat_col.g, sat_col.b, ring_a), 1.1, true)
			draw_arc(sp_s, pr_px * 0.5, 0.0, TAU, 32, Color(sat_col.r, sat_col.g, sat_col.b, 0.07), 1.0, true)
			for qi_s in range(8):
				var qd_s := Vector2.from_angle(float(qi_s) * (PI * 0.25))
				var t_in: float = 4.0 if (qi_s % 2 == 0) else 2.2
				var t_out: float = 3.5 if (qi_s % 2 == 0) else 1.8
				draw_line(sp_s + qd_s * (pr_px - t_in), sp_s + qd_s * (pr_px + t_out), Color(sat_col.r, sat_col.g, sat_col.b, 0.34 if (qi_s % 2 == 0) else 0.18), 1.0, true)
			var p_phase := fmod(anim_time * (0.42 if not is_fouled else 0.95) + float(sat.get("phase", 0.0)), 1.0)
			var wave_r := maxf(6.0, pr_px * p_phase)
			var wave_a := (1.0 - p_phase) * (0.34 if not is_fouled else 0.50)
			draw_arc(sp_s, wave_r, 0.0, TAU, 28, Color(sat_col.r, sat_col.g, sat_col.b, wave_a), 1.3, true)
			var b_pts := PackedVector2Array([sp_s + Vector2(0, -4.5), sp_s + Vector2(4.5, 0), sp_s + Vector2(0, 4.5), sp_s + Vector2(-4.5, 0), sp_s + Vector2(0, -4.5)])
			draw_polyline(b_pts, sat_col, 1.5, true)
			draw_circle(sp_s, 1.8, sat_col)
		if fouled_days > 0.01:
			var f_tag := "ONI SENSOR FOULING ACTIVE · %.0fd (BLINDED TO ARRIVALS)" % ceilf(fouled_days)
			draw_string(font_bold, center + Vector2(-150.0, -hl_px - 22.0), f_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.98, 0.50, 0.90, 0.98))
	# 8c. Custom Sensor Buoy Placement Preview (live reach circle + queued custom buoys)
	if _placing_buoys:
		var prev_r_px := _placing_ping_r * cam_zoom
		var prev_col := Color(0.45, 0.98, 0.92, 1.0)
		var prev_pt_scr := Vector2.ZERO
		for pi in range(_placed_buoy_positions.size()):
			var pp_w := Vector2(_placed_buoy_positions[pi])
			var pp_s := _world_to_screen(pp_w)
			draw_circle(pp_s, prev_r_px, Color(prev_col.r, prev_col.g, prev_col.b, 0.065))
			draw_arc(pp_s, prev_r_px, 0.0, TAU, 40, Color(prev_col.r, prev_col.g, prev_col.b, 0.52), 1.4, true)
			draw_circle(pp_s, 4.0, prev_col)
			draw_string(font_bold, pp_s + Vector2(8.0, -4.0), "NEW BUOY #%d" % (pi + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, prev_col)
			if pi > 0:
				draw_dashed_line(prev_pt_scr, pp_s, Color(prev_col.r, prev_col.g, prev_col.b, 0.45), 1.3, 5.0)
			prev_pt_scr = pp_s
		var cur_s := _world_to_screen(_placing_cursor_world)
		if not _placed_buoy_positions.is_empty():
			draw_dashed_line(prev_pt_scr, cur_s, Color(prev_col.r, prev_col.g, prev_col.b, 0.38), 1.2, 5.0)
		draw_circle(cur_s, prev_r_px, Color(0.48, 0.98, 1.0, 0.09))
		draw_arc(cur_s, prev_r_px, 0.0, TAU, 48, Color(0.48, 0.98, 1.0, 0.85), 1.8, true)
		var g_pts := PackedVector2Array([cur_s + Vector2(0, -6.0), cur_s + Vector2(6.0, 0), cur_s + Vector2(0, 6.0), cur_s + Vector2(-6.0, 0), cur_s + Vector2(0, -6.0)])
		draw_polyline(g_pts, Color(0.75, 1.0, 1.0, 0.98), 1.8, true)
		var cur_lbl := "PLACE BUOY %d/%d · REACH %.0f" % [_placed_buoy_positions.size() + 1, _placing_needed, _placing_ping_r]
		draw_string(font_bold, cur_s + Vector2(10.0, -8.0), cur_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.78, 1.0, 1.0, 0.98))
	# 8d. Existing Buoy Repositioning Preview
	if _repositioning_buoys:
		var sats_r: Array = orrery.get("satellites", []) as Array
		var repo_r_px: float = _repo_ping_r * cam_zoom
		if _selected_repo_slot < 0 and _hover_sat_idx >= 0 and _hover_sat_idx < sats_r.size():
			var h_sat: Dictionary = sats_r[_hover_sat_idx]
			var hs_p: Vector2 = _world_to_screen(Vector2(h_sat.get("pos", Vector2.ZERO)))
			draw_arc(hs_p, 11.0, 0.0, TAU, 20, Color(1.0, 0.88, 0.36, 0.95), 2.0, true)
			draw_string(font_bold, hs_p + Vector2(12.0, -6.0), "CLICK TO MOVE BUOY #%d" % (_hover_sat_idx + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.90, 0.44, 0.98))
		for qk in _queued_repo_positions.keys():
			var q_idx: int = int(qk)
			var dst_w: Vector2 = Vector2(_queued_repo_positions[qk])
			var dst_s: Vector2 = _world_to_screen(dst_w)
			var q_col := Color(0.36, 1.0, 0.72, 1.0)
			if q_idx >= 0 and q_idx < sats_r.size():
				var orig_s: Vector2 = _world_to_screen(Vector2((sats_r[q_idx] as Dictionary).get("pos", dst_w)))
				draw_dashed_line(orig_s, dst_s, Color(q_col.r, q_col.g, q_col.b, 0.55), 1.4, 5.0)
				draw_arc(orig_s, 8.0, 0.0, TAU, 16, Color(q_col.r, q_col.g, q_col.b, 0.45), 1.2, true)
			draw_circle(dst_s, repo_r_px, Color(q_col.r, q_col.g, q_col.b, 0.065))
			draw_arc(dst_s, repo_r_px, 0.0, TAU, 40, Color(q_col.r, q_col.g, q_col.b, 0.62), 1.5, true)
			var q_pts := PackedVector2Array([dst_s + Vector2(0, -5.5), dst_s + Vector2(5.5, 0), dst_s + Vector2(0, 5.5), dst_s + Vector2(-5.5, 0), dst_s + Vector2(0, -5.5)])
			draw_polyline(q_pts, q_col, 1.8, true)
			draw_string(font_bold, dst_s + Vector2(9.0, -5.0), "MOVE #%d" % (q_idx + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, q_col)
		if _selected_repo_slot >= 0:
			var cur_rs: Vector2 = _world_to_screen(_placing_cursor_world)
			var act_col := Color(0.48, 0.98, 1.0, 1.0)
			if _selected_repo_slot < sats_r.size():
				var src_s: Vector2 = _world_to_screen(Vector2((sats_r[_selected_repo_slot] as Dictionary).get("pos", _placing_cursor_world)))
				draw_dashed_line(src_s, cur_rs, Color(act_col.r, act_col.g, act_col.b, 0.65), 1.5, 5.0)
				draw_arc(src_s, 10.0, 0.0, TAU, 20, Color(1.0, 0.88, 0.36, 0.95), 1.8, true)
			draw_circle(cur_rs, repo_r_px, Color(act_col.r, act_col.g, act_col.b, 0.09))
			draw_arc(cur_rs, repo_r_px, 0.0, TAU, 48, Color(act_col.r, act_col.g, act_col.b, 0.85), 1.8, true)
			var r_pts := PackedVector2Array([cur_rs + Vector2(0, -6.0), cur_rs + Vector2(6.0, 0), cur_rs + Vector2(0, 6.0), cur_rs + Vector2(-6.0, 0), cur_rs + Vector2(0, -6.0)])
			draw_polyline(r_pts, Color(0.78, 1.0, 1.0, 0.98), 1.8, true)
			draw_string(font_bold, cur_rs + Vector2(10.0, -8.0), "PLACE BUOY #%d · REACH %.0f" % [_selected_repo_slot + 1, _repo_ping_r], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.78, 1.0, 1.0, 0.98))

	# 9. Blockade / Siege Indicator Ring around Primary Orbit
	var blk_by := str(orrery.get("blockaded_by", ""))
	var siege_d: Dictionary = orrery.get("siege", {})
	if blk_by != "" or not siege_d.is_empty():
		var status_r := float(orrery.get("primary_orbit_r", 132.0)) * cam_zoom + 12.0
		var warn_a := 0.45 + 0.25 * sin(anim_time * 3.5)
		draw_arc(center, status_r, 0.0, TAU, 64, Color(alert_col.r, alert_col.g, alert_col.b, warn_a), 2.0, true)
		var st_tag := "ORBITAL SIEGE IN PROGRESS" if not siege_d.is_empty() else "SYSTEM BLOCKADED"
		draw_string(font_bold, center + Vector2(-72.0, -status_r - 8.0), st_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, alert_col)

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
			var civ_txt: String = str(cd.get("name", ""))
			var civ_w: float = font_reg.get_string_size(civ_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
			var raw_civ_r := Rect2(cp.x + 7.0, cp.y - 7.0, civ_w + 6.0, 12.5)
			var civ_r: Rect2 = _place_orrery_label_rect(raw_civ_r, cp)
			draw_rect(civ_r, Color(0.016, 0.040, 0.062, 0.74), true)
			draw_string(font_reg, Vector2(civ_r.position.x + 3.0, civ_r.end.y - 2.5), civ_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, ccol)

		for cnv_item in (live_entities.get("convoys", []) as Array):
			var cv: Dictionary = cnv_item
			var vp := _world_to_screen(Vector2(cv["pos"]))
			var is_pax := bool(cv.get("is_pax", false))
			var is_cour := bool(cv.get("is_courier", false))
			var vcol := Color(0.42, 1.0, 0.70, 0.95) if is_cour else (Color(0.42, 0.94, 1.0, 0.95) if is_pax else Color(0.96, 0.80, 0.32, 0.95))
			if is_cour:
				var d_pts := PackedVector2Array([vp + Vector2(0, -6.5), vp + Vector2(5.5, 5.0), vp + Vector2(0, 2.0), vp + Vector2(-5.5, 5.0)])
				draw_colored_polygon(d_pts, vcol)
			else:
				var v_pts := PackedVector2Array([vp + Vector2(0, -6.0), vp + Vector2(6.0, 0), vp + Vector2(0, 6.0), vp + Vector2(-6.0, 0)])
				draw_colored_polygon(v_pts, vcol)
			var c_lbl := "DISPATCH BOAT" if is_cour else ("PAX SHUTTLE" if is_pax else ("CONVOY [%s]" % str(cv.get("status", "transit")).to_upper()))
			draw_string(font_reg, vp + Vector2(8.0, 3.0), c_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, vcol)

	# 10b. Active Sensor Maintenance Tenders (Build 130: sequential multi-waypoint buoy deployment)
	for tnd_item in (live_entities.get("maintenance_ships", []) as Array):
		var td_ship: Dictionary = tnd_item
		var tp := _world_to_screen(Vector2(td_ship["pos"]))
		var dest_p := _world_to_screen(Vector2(td_ship["target_pos"]))
		var t_col := Color(0.36, 0.96, 0.88, 0.95)
		var wps: Array = td_ship.get("waypoints", []) as Array
		var b_idx := int(td_ship.get("buoy_idx", 0))
		var s_tot := maxi(1, int(td_ship.get("sats_total", 1)))
		var s_dep := clampi(int(td_ship.get("sats_deployed", 0)), 0, s_tot)
		draw_dashed_line(tp, dest_p, Color(t_col.r, t_col.g, t_col.b, 0.58), 1.5, 5.0)
		draw_arc(dest_p, 6.8, 0.0, TAU, 16, Color(t_col.r, t_col.g, t_col.b, 0.78), 1.4, true)
		for wi in range(b_idx + 1, wps.size() - 1):
			var p_a := _world_to_screen(Vector2(wps[wi]))
			var p_b := _world_to_screen(Vector2(wps[wi + 1]))
			draw_dashed_line(p_a, p_b, Color(t_col.r, t_col.g, t_col.b, 0.30), 1.1, 4.0)
			draw_arc(p_b, 5.2, 0.0, TAU, 14, Color(t_col.r, t_col.g, t_col.b, 0.42), 1.0, true)
		var t_box := Rect2(tp - Vector2(5.5, 5.5), Vector2(11.0, 11.0))
		draw_rect(t_box, Color(0.06, 0.14, 0.18, 0.95))
		draw_rect(t_box, t_col, false, 1.8)
		var t_lbl := "%s (Buoy %d/%d · %.0fd)" % [str(td_ship.get("name", "Sensor Tender")), mini(s_dep + 1, s_tot), s_tot, ceilf(float(td_ship.get("days_left", 0.0)))]
		draw_string(font_reg, tp + Vector2(9.0, 3.0), t_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, t_col)

	# 11. Live Naval Fleets (smooth visual kinematics, curved trajectory arcs, drive-plume wakes)
	for f_item in (live_entities.get("fleets", []) as Array):
		var fd: Dictionary = f_item
		var fid := str(fd["id"])
		var fac := str(fd.get("faction", ""))
		var vis_pos_w: Vector2 = Vector2(fd["pos"])
		var vis_dir: Vector2 = Vector2(fd.get("vel_dir", Vector2.UP))
		var vis_trail: Array = []
		var vis_spd: float = float(fd.get("speed_frac", 0.0))
		if _vis_fleets.has(fid):
			var vf_d: Dictionary = _vis_fleets[fid] as Dictionary
			vis_pos_w = Vector2(vf_d["pos"])
			vis_dir = Vector2(vf_d["dir"])
			vis_trail = vf_d["trail"] as Array
			vis_spd = float(vf_d["speed"])
		var fp := _world_to_screen(vis_pos_w)
		var fcol := StrategicStateType.faction_color(fac)
		var is_sel := (fid == selected_fleet_id)
		var is_hov := (fid == hover_fleet_id)
		# Soft drive-plume wake behind moving / in-transit fleets
		if vis_trail.size() >= 2 and (vis_spd > 0.04 or bool(fd.get("in_transit", false))):
			var t_cnt: int = vis_trail.size()
			for ti_w in range(t_cnt - 1):
				var pa_w: Vector2 = _world_to_screen(Vector2(vis_trail[ti_w]))
				var pb_w: Vector2 = _world_to_screen(Vector2(vis_trail[ti_w + 1]))
				var frac_w: float = float(ti_w + 1) / float(t_cnt)
				draw_line(pa_w, pb_w, Color(fcol.r, fcol.g, fcol.b, frac_w * frac_w * 0.42), 1.0 + frac_w * 2.2, true)
		if vis_spd > 0.08 or bool(fd.get("in_transit", false)):
			var stern_dir: Vector2 = -vis_dir.normalized() if vis_dir.length_squared() > 0.001 else Vector2.DOWN
			var plume_len: float = (12.0 + vis_spd * 12.0) * clampf(cam_zoom, 0.7, 1.3)
			draw_line(fp + stern_dir * 4.0, fp + stern_dir * plume_len, Color(fcol.r, fcol.g, fcol.b, 0.36), 3.4, true)
			draw_line(fp + stern_dir * 4.0, fp + stern_dir * (plume_len * 0.65), Color(0.92, 0.99, 1.0, 0.72), 1.5, true)
		# Build 129/184: Friendly fleet sensor ring & active-sweep sonar arc
		var srad := float(fd.get("sensor_radius", 0.0))
		var is_swp := bool(fd.get("sweeping", false))
		if is_swp and srad > 1.0:
			var sr_px: float = srad * cam_zoom
			draw_arc(fp, sr_px, 0.0, TAU, 48, Color(0.35, 0.96, 1.0, 0.34), 1.4, true)
			var scan_a: float = fmod(anim_time * 2.4, TAU)
			draw_arc(fp, sr_px * 0.94, scan_a, scan_a + 0.72, 16, Color(1.0, 0.88, 0.42, 0.62), 2.4, true)
			var ping_frac: float = fmod(anim_time * 0.55, 1.0)
			draw_arc(fp, sr_px * ping_frac, 0.0, TAU, 32, Color(0.35, 0.96, 1.0, 0.45 * (1.0 - ping_frac)), 1.3, true)
		elif show_sensors and srad > 1.0:
			draw_arc(fp, srad * cam_zoom, 0.0, TAU, 36, Color(fcol.r, fcol.g, fcol.b, 0.20 if is_sel else 0.10), 1.0, true)
		# Build 322: Curved dashed quadratic Bézier maneuver trajectory arc with ETA tick marks
		var ord_d: Dictionary = fd.get("sys_order", {})
		var ord_kind := str(ord_d.get("kind", ""))
		if ord_kind != "" and ord_kind != "hold":
			var t_wpos := Vector2(ord_d.get("target_pos", Vector2.ZERO))
			var tid_ord := str(ord_d.get("target_id", ""))
			if (ord_kind == "attack" or ord_kind == "attack_fleet" or ord_kind == "escort") and tid_ord != "" and state.fleets.has(tid_ord):
				var tf_raw = (state.fleets[tid_ord] as Dictionary).get("sys_pos", t_wpos)
				if typeof(tf_raw) == TYPE_VECTOR2:
					t_wpos = tf_raw as Vector2
			var tp_scr := _world_to_screen(t_wpos)
			var ocol := Color(1.0, 0.36, 0.32, 0.88) if (ord_kind == "attack" or ord_kind == "attack_fleet" or ord_kind == "raid" or ord_kind == "capture") else (Color(1.0, 0.84, 0.34, 0.85) if (ord_kind == "hyper" or ord_kind == "retreat_hyper") else (Color(0.98, 0.56, 0.28, 0.84) if ord_kind == "skirt" else (Color(0.45, 1.0, 0.86, 0.88) if ord_kind == "sweep" else Color(0.45, 0.92, 0.96, 0.78))))
			var arc_dist: float = fp.distance_to(tp_scr)
			var bend: float = clampf(arc_dist * 0.34, 22.0, 128.0)
			var dir_norm: Vector2 = vis_dir.normalized() if vis_dir.length_squared() > 0.001 else Vector2.UP
			var ctrl_scr: Vector2 = fp.lerp(tp_scr, 0.42) + dir_norm * bend * 0.45
			var arc_segs: int = 24
			var prev_a: Vector2 = fp
			for ai in range(1, arc_segs + 1):
				var ta_b: float = float(ai) / float(arc_segs)
				var u_b: float = 1.0 - ta_b
				var pt_b: Vector2 = u_b * u_b * fp + 2.0 * u_b * ta_b * ctrl_scr + ta_b * ta_b * tp_scr
				if ai % 2 == 1:
					draw_line(prev_a, pt_b, ocol, 1.7 if is_sel else 1.2, true)
				prev_a = pt_b
			var eta_d: float = float(fd.get("eta_days", 0.0))
			if eta_d > 0.15 and arc_dist > 34.0:
				var tick_cnt: int = mini(6, int(floorf(eta_d)))
				for tk in range(1, tick_cnt + 1):
					var tf_k: float = clampf(float(tk) / maxf(0.1, eta_d), 0.08, 0.94)
					var uk: float = 1.0 - tf_k
					var tk_p: Vector2 = uk * uk * fp + 2.0 * uk * tf_k * ctrl_scr + tf_k * tf_k * tp_scr
					var tang_raw: Vector2 = 2.0 * uk * (ctrl_scr - fp) + 2.0 * tf_k * (tp_scr - ctrl_scr)
					var tang_k: Vector2 = tang_raw.normalized() if tang_raw.length_squared() > 1e-6 else Vector2.RIGHT
					var perp_k: Vector2 = tang_k.orthogonal()
					draw_line(tk_p - perp_k * 4.0, tk_p + perp_k * 4.0, ocol, 1.2, true)
				if is_sel or is_hov:
					var eta_lbl: String = "ETA %.1fd" % eta_d
					var ew: float = font_bold.get_string_size(eta_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
					var er := Rect2(tp_scr.x + 10.0, tp_scr.y - 16.0, ew + 8.0, 13.0)
					draw_rect(er, Color(0.016, 0.040, 0.062, 0.88), true)
					draw_rect(er, ocol, false, 1.0)
					draw_string(font_bold, Vector2(er.position.x + 4.0, er.end.y - 3.0), eta_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, ocol)
			draw_arc(tp_scr, 6.5, 0.0, TAU, 16, ocol, 1.4, true)
		var sz := 9.0 if (is_sel or is_hov) else 7.5
		if bool(fd.get("qship_disguised", false)):
			var q_pts := PackedVector2Array([fp + Vector2(0, -sz), fp + Vector2(sz, 0), fp + Vector2(0, sz), fp + Vector2(-sz, 0)])
			draw_colored_polygon(q_pts, Color(0.96, 0.76, 0.28, 1.0))
		else:
			var ang_rot := vis_dir.angle() + PI * 0.5
			var f_pts := PackedVector2Array([
				fp + Vector2(0, -sz).rotated(ang_rot),
				fp + Vector2(sz * 0.85, sz * 0.78).rotated(ang_rot),
				fp + Vector2(0, sz * 0.35).rotated(ang_rot),
				fp + Vector2(-sz * 0.85, sz * 0.78).rotated(ang_rot)
			])
			draw_colored_polygon(f_pts, fcol)
		if bool(fd.get("has_admiral", false)):
			draw_circle(fp + Vector2(0.0, -sz - 4.0), 2.4, Color(1.0, 0.90, 0.36, 1.0))
		if is_sel or is_hov:
			var br := 14.0
			var bcol := accent_s if is_sel else accent_p
			draw_arc(fp, br, 0.0, TAU, 24, bcol, 1.8 if is_sel else 1.2, true)
		var is_spool := bool(fd.get("spooling", false))
		if is_spool:
			var sp_frac: float = clampf(float(fd.get("spool_pct", 0)) / 100.0, 0.08, 1.0)
			var sp_pulse: float = 0.68 + 0.32 * sin(anim_time * 7.0)
			draw_arc(fp, 17.5, -PI * 0.5, -PI * 0.5 + TAU * sp_frac, 24, Color(0.98, 0.62, 1.0, 0.90 * sp_pulse), 2.1, true)
		var inb_kind := ""
		var inb_days := 0.0
		if state != null and typeof(state.oni) == TYPE_DICTIONARY and str(fd.get("faction", "")) == state.player_faction:
			var oni_s: Dictionary = state.oni as Dictionary
			for ro_v in (oni_s.get("pending_radio_orders", []) as Array):
				if typeof(ro_v) == TYPE_DICTIONARY and str((ro_v as Dictionary).get("fleet_id", "")) == fid:
					inb_kind = "radio"
					inb_days = float((ro_v as Dictionary).get("days_left", 0.1))
					break
			if inb_kind == "":
				for cr_v in (oni_s.get("pending_couriers", []) as Array):
					if typeof(cr_v) == TYPE_DICTIONARY and str((cr_v as Dictionary).get("fleet_id", "")) == fid:
						inb_kind = "courier"
						inb_days = float((cr_v as Dictionary).get("days_left", 0.1))
						break
		if inb_kind != "":
			var inb_col: Color = Color(0.32, 0.95, 1.0, 0.95) if inb_kind == "radio" else Color(0.98, 0.86, 0.42, 0.95)
			var inb_pulse: float = 0.5 + 0.5 * sin(anim_time * 6.5)
			draw_arc(fp, 19.0 + inb_pulse * 3.5, 0.0, TAU, 24, Color(inb_col.r, inb_col.g, inb_col.b, 0.35 + 0.55 * (1.0 - inb_pulse)), 1.6, true)
		var f_lbl := "%s (%d)" % [str(fd.get("name", fid)), int(fd.get("ship_count", 0))]
		if str(fd.get("transit_label", "")) != "":
			f_lbl += " " + str(fd["transit_label"])
		elif is_spool:
			f_lbl += " [HYPER %d%%]" % int(fd.get("spool_pct", 0))
		elif is_swp:
			f_lbl += " [SWEEP %d%%]" % int(fd.get("sweep_pct", 0))
		elif bool(fd.get("patrolling", false)) and (ord_kind == "" or ord_kind == "move"):
			f_lbl += " [PATROL]"
		elif ord_kind != "" and ord_kind != "hold":
			f_lbl += " [%s]" % ord_kind.to_upper()
		if inb_kind == "radio":
			f_lbl += " [ORDERS INBOUND %.1fd]" % maxf(0.1, inb_days)
		elif inb_kind == "courier":
			f_lbl += " [COURIER INBOUND %.1fd]" % maxf(0.1, inb_days)
		var fl_sz: int = 11 if is_sel else 10
		var fl_w: float = font_bold.get_string_size(f_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var raw_fl_rect := Rect2(fp.x - fl_w - 22.0, fp.y - 25.0, fl_w + 8.0, 15.0)
		var fl_rect: Rect2 = _place_orrery_label_rect(raw_fl_rect, fp + Vector2(-6.0, -6.0))
		draw_line(fp + Vector2(-6.0, -6.0), Vector2(fl_rect.end.x, fl_rect.position.y + fl_rect.size.y * 0.5), Color(fcol.r, fcol.g, fcol.b, 0.55), 1.0, true)
		draw_rect(fl_rect, Color(0.016, 0.040, 0.062, 0.88), true)
		draw_line(Vector2(fl_rect.end.x, fl_rect.position.y), fl_rect.end, fcol, 2.0)
		draw_string(font_bold, Vector2(fl_rect.position.x + 4.0, fl_rect.end.y - 3.0), f_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fl_sz, txt_main if is_sel else fcol)
		if is_hov and state != null and state.fleets.has(fid):
			var live_f: Dictionary = state.fleets[fid] as Dictionary
			var pwr_val: int = roundi(float(state.fleet_power(live_f)))
			var hov_txt: String = ""
			if fac == str(state.player_faction):
				var sh_arr_h: Array = live_f.get("ships", []) as Array
				var h_sum := 0.0
				var m_sum := 0.0
				for sh_h in sh_arr_h:
					h_sum += float((sh_h as Dictionary).get("hull_pct", 100.0))
					m_sum += float((sh_h as Dictionary).get("mag_pct", 100.0))
				var n_h: float = maxf(1.0, float(sh_arr_h.size()))
				hov_txt = "PWR %d · HULL %d%% · AMMO %d%%" % [pwr_val, roundi(h_sum / n_h), roundi(m_sum / n_h)]
			else:
				hov_txt = "EST PWR %d · %s" % [pwr_val, fac.to_upper()]
			var hs_pos := Vector2(fl_rect.position.x, fl_rect.end.y + 11.0)
			var hs_w: float = font_reg.get_string_size(hov_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
			var hs_rect := Rect2(hs_pos.x, fl_rect.end.y + 1.0, hs_w + 8.0, 13.0)
			draw_rect(hs_rect, Color(0.014, 0.036, 0.056, 0.90), true)
			draw_rect(hs_rect, Color(fcol.r, fcol.g, fcol.b, 0.55), false, 1.0)
			draw_string(font_reg, Vector2(hs_rect.position.x + 4.0, hs_rect.end.y - 3.0), hov_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.84, 0.94, 0.96, 0.96))


func _draw_rocky_asteroid_belt(center: Vector2, hz: Dictionary, font_reg: Font, font_bold: Font) -> void:
	# 1. Soft mineral dust wisps around the annulus (cached radial glow texture)
	if _belt_wisp_tex == null:
		_belt_wisp_tex = CicWidgetsType.make_radial_glow_texture(Color(0.62, 0.54, 0.44, 0.22), Color(0.46, 0.40, 0.34, 0.09), Color(0.0, 0.0, 0.0, 0.0), 64)
	for w_raw in (hz.get("wisps", []) as Array):
		var w_d: Dictionary = w_raw as Dictionary
		var wa: float = float(w_d["angle"]) + anim_time * 0.0022
		var wr: float = float(w_d["r"]) * cam_zoom
		var w_pos: Vector2 = center + Vector2.from_angle(wa) * wr
		var w_rad: float = float(w_d["rad"]) * cam_zoom
		draw_texture_rect(_belt_wisp_tex, Rect2(w_pos - Vector2(w_rad, w_rad), Vector2(w_rad * 2.0, w_rad * 2.0)), false, Color(1.0, 1.0, 1.0, float(w_d["alpha"]) * 3.8))
	# 2. Fine mineral gravel specks
	for sp_raw in (hz.get("specks", []) as Array):
		var sp_d: Dictionary = sp_raw as Dictionary
		var pa: float = float(sp_d["angle"]) + anim_time * 0.0038
		var pr: float = float(sp_d["r"]) * cam_zoom
		var p_pos: Vector2 = center + Vector2.from_angle(pa) * pr
		draw_circle(p_pos, maxf(0.7, float(sp_d["size"]) * cam_zoom * 0.78), Color(0.72, 0.65, 0.56, float(sp_d["alpha"])))
	# 3. Medium angular rubble shards (directionally lit facing central star)
	for sh_raw in (hz.get("shards", []) as Array):
		var sh_d: Dictionary = sh_raw as Dictionary
		var sa: float = float(sh_d["angle"]) + anim_time * 0.0032
		var sr: float = float(sh_d["r"]) * cam_zoom
		var s_pos: Vector2 = center + Vector2.from_angle(sa) * sr
		var s_rot: float = float(sh_d["rot"]) + anim_time * 0.015
		var s_verts: PackedVector2Array = sh_d["verts"] as PackedVector2Array
		_scratch_poly.clear()
		for sv in s_verts:
			_scratch_poly.append(s_pos + sv.rotated(s_rot) * cam_zoom)
		if _scratch_poly.size() >= 3:
			draw_colored_polygon(_scratch_poly, Color(sh_d["tint"]))
	# 4. Major craggy boulders with basalt shadow side + sunlit starward highlight facet
	for b_raw in (hz.get("boulders", []) as Array):
		var bd: Dictionary = b_raw as Dictionary
		var ba: float = float(bd["angle"]) + anim_time * 0.0028
		var br: float = float(bd["r"]) * cam_zoom
		var b_pos: Vector2 = center + Vector2.from_angle(ba) * br
		var b_rot: float = float(bd["rot"]) + anim_time * float(bd["rot_spd"])
		var b_verts: PackedVector2Array = bd["verts"] as PackedVector2Array
		var b_tint: Color = Color(bd["tint"])
		var to_sun: Vector2 = (center - b_pos).normalized() if center.distance_to(b_pos) > 1.0 else Vector2.LEFT
		_scratch_poly.clear()
		_scratch_lit.clear()
		var v_cnt: int = b_verts.size()
		for vi in range(v_cnt):
			var wv: Vector2 = b_verts[vi].rotated(b_rot) * cam_zoom
			_scratch_poly.append(b_pos + wv)
			var sun_dot: float = wv.normalized().dot(to_sun) if wv.length_squared() > 0.01 else 0.0
			if sun_dot > -0.15:
				_scratch_lit.append(b_pos + wv * 0.92)
		if _scratch_poly.size() >= 3:
			draw_colored_polygon(_scratch_poly, b_tint.darkened(0.45))
			# Bright sunlit core offset starward for instant 3D rocky relief
			var sun_off: Vector2 = to_sun * maxf(0.8, float(bd["size"]) * cam_zoom * 0.24)
			var lit_face := PackedVector2Array()
			for vi2 in range(v_cnt):
				lit_face.append(b_pos + sun_off * 0.65 + b_verts[vi2].rotated(b_rot) * cam_zoom * 0.64)
			draw_colored_polygon(lit_face, b_tint.lightened(0.30))
			if _scratch_lit.size() >= 2:
				draw_polyline(_scratch_lit, Color(0.96, 0.90, 0.78, 0.66), 1.0, true)
	# Subtle belt name label along upper-left annulus
	var belt_name: String = str(hz.get("name", "Asteroid Belt")).to_upper()
	var mid_r_b: float = (float(hz.get("inner_r", 240.0)) + float(hz.get("outer_r", 276.0))) * 0.5 * cam_zoom
	var lbl_b_pos: Vector2 = center + Vector2.from_angle(-2.46) * (mid_r_b + 6.0)
	var bw: float = font_bold.get_string_size(belt_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	var brect := Rect2(lbl_b_pos.x - bw * 0.5 - 5.0, lbl_b_pos.y - 10.0, bw + 10.0, 13.0)
	draw_rect(brect, Color(0.016, 0.040, 0.062, 0.80), true)
	draw_rect(brect, Color(0.76, 0.68, 0.52, 0.34), false, 1.0)
	draw_string(font_bold, Vector2(brect.position.x + 5.0, brect.end.y - 3.0), belt_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.84, 0.78, 0.66, 0.90))
	if font_reg != null:
		pass


# Build 176: Seamless miniature Orrery preview drawn directly on the Galaxy canvas as the player zooms in.
static func draw_orrery_preview(canvas: Control, orr: Dictionary, live: Dictionary, center_scr: Vector2, px_scale: float, alpha: float, t_anim: float) -> void:
	if canvas == null or orr.is_empty() or alpha <= 0.01 or px_scale <= 0.005:
		return
	var font_reg: Font = CicThemeType.regular_font()
	var font_bold: Font = CicThemeType.bold_font()
	var bg_col: Color = CicThemeType.token("bg_space")
	var grid_col: Color = CicThemeType.token("grid_line")
	var accent_p: Color = CicThemeType.token("accent_primary")
	var txt_main: Color = CicThemeType.token("text_main")
	var txt_muted: Color = CicThemeType.token("text_muted")
	var alert_col: Color = CicThemeType.token("alert")
	var good_col: Color = CicThemeType.token("good")

	var hl_r: float = float(orr.get("hyper_limit_radius", SystemOrreryDataType.HYPER_LIMIT_RADIUS))
	var hl_px: float = hl_r * px_scale

	# 1. Soft dark backdrop disc so galaxy lanes gently recede beneath the expanding system
	canvas.draw_circle(center_scr, hl_px * 1.18, Color(bg_col.r, bg_col.g, bg_col.b, alpha * 0.86))

	# 2. Polar azimuth spokes & Hyper-Limit perimeter ring
	var spoke_col := Color(grid_col.r, grid_col.g, grid_col.b, 0.28 * alpha)
	for spk in range(12):
		var sa: float = float(spk) * (TAU / 12.0)
		var p_in: Vector2 = center_scr + Vector2.from_angle(sa) * (24.0 * px_scale)
		var p_out: Vector2 = center_scr + Vector2.from_angle(sa) * (hl_px + 10.0 * px_scale)
		canvas.draw_line(p_in, p_out, spoke_col, 1.0, false)

	var hl_col := Color(accent_p.r, accent_p.g, accent_p.b, 0.42 * alpha)
	var segs: int = 48
	for s_i in range(segs):
		if s_i % 2 == 1:
			continue
		var a0: float = (float(s_i) / float(segs)) * TAU
		var a1: float = (float(s_i) + 0.70) / float(segs) * TAU
		canvas.draw_arc(center_scr, hl_px, a0, a1, 3, hl_col, 1.4, true)
	if alpha > 0.50:
		var lbl_a: float = clampf((alpha - 0.50) * 2.0, 0.0, 1.0)
		var hl_lbl := "HYPER-LIMIT PERIMETER · %.1f LM" % float(orr.get("hyper_limit_lm", 20.0))
		canvas.draw_string(font_bold, center_scr + Vector2(-94.0, -hl_px - 8.0), hl_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(accent_p.r, accent_p.g, accent_p.b, 0.75 * lbl_a))

	# 3. Planetary Orbit Rings
	for p_item in (orr.get("planets", []) as Array):
		var pd: Dictionary = p_item
		var orb_px: float = float(pd.get("orbit_r", 120.0)) * px_scale
		canvas.draw_arc(center_scr, orb_px, 0.0, TAU, 64, Color(grid_col.r, grid_col.g, grid_col.b, 0.55 * alpha), 1.0, true)

	# 4. Wormhole Terminus / Junction
	var wh_node: Dictionary = orr.get("wormhole_node", {}) as Dictionary
	if not wh_node.is_empty() and alpha > 0.12:
		var wh_p: Vector2 = center_scr + Vector2(wh_node["pos"]) * px_scale
		var wh_r: float = clampf((14.0 if bool(wh_node.get("is_hub", false)) else 10.0) * maxf(0.45, px_scale), 3.5, 16.0)
		canvas.draw_arc(wh_p, wh_r, t_anim * 0.9, t_anim * 0.9 + TAU * 0.78, 18, Color(0.98, 0.86, 0.36, 0.90 * alpha), 1.5, true)
		canvas.draw_arc(wh_p, wh_r * 0.60, -t_anim * 1.3, -t_anim * 1.3 + TAU * 0.72, 14, Color(0.44, 0.96, 1.0, 0.88 * alpha), 1.3, true)

	# 5. Primary / Binary Star(s)
	var stars: Array = orr.get("stars", []) as Array
	for s_item in stars:
		var sd: Dictionary = s_item
		var sp: Vector2 = center_scr + Vector2(sd.get("offset", Vector2.ZERO)) * px_scale
		var sr: float = maxf(3.0, float(sd.get("radius", 22.0)) * px_scale)
		var scol: Color = Color(sd.get("color", Color(1.0, 0.92, 0.68, 1.0)))
		canvas.draw_circle(sp, sr * 1.9, Color(scol.r, scol.g, scol.b, 0.12 * alpha))
		canvas.draw_circle(sp, sr, Color(scol.r, scol.g, scol.b, alpha))
		canvas.draw_circle(sp, sr * 0.52, Color(1.0, 1.0, 0.96, 0.90 * alpha))

	# 6. Planets & Moons
	if alpha > 0.08:
		var p_alpha: float = clampf((alpha - 0.08) / 0.92, 0.0, 1.0)
		for p_item in (orr.get("planets", []) as Array):
			var pd: Dictionary = p_item
			var pp: Vector2 = center_scr + SystemOrreryDataType.planet_pos_at(pd, t_anim) * px_scale
			var pr: float = maxf(2.2, float(pd.get("radius", 8.0)) * px_scale)
			var pcol: Color = Color(pd.get("color", Color(0.55, 0.78, 0.92, 1.0)))
			canvas.draw_circle(pp, pr, Color(pcol.r, pcol.g, pcol.b, p_alpha))
			if bool(pd.get("ringed", false)) and pr > 3.2:
				canvas.draw_arc(pp, pr * 1.6, 0.15, TAU - 0.15, 18, Color(pcol.r, pcol.g, pcol.b, 0.50 * p_alpha), 1.2, true)
			if alpha > 0.45 and pr > 3.5:
				var pl_lbl_a: float = clampf((alpha - 0.45) / 0.55, 0.0, 1.0)
				canvas.draw_string(font_reg, pp + Vector2(pr + 6.0, 4.0), str(pd.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(txt_muted.r, txt_muted.g, txt_muted.b, pl_lbl_a))

	# 7. Orbital Installations
	if alpha > 0.14:
		var i_alpha: float = clampf((alpha - 0.14) / 0.86, 0.0, 1.0)
		for inst_item in (orr.get("installations", []) as Array):
			var inst: Dictionary = inst_item
			var ikind: String = str(inst.get("kind", ""))
			var ip: Vector2 = center_scr + Vector2(inst["pos"]) * px_scale
			var sz_i: float = clampf(7.5 * maxf(0.55, px_scale), 3.0, 8.0)
			var icol: Color = accent_p
			if ikind == "shipyard":
				icol = Color(0.98, 0.82, 0.34, i_alpha)
				var d_pts := PackedVector2Array([ip + Vector2(0, -sz_i), ip + Vector2(sz_i, 0), ip + Vector2(0, sz_i), ip + Vector2(-sz_i, 0), ip + Vector2(0, -sz_i)])
				canvas.draw_polyline(d_pts, icol, 1.5, true)
			elif ikind == "depot":
				icol = Color(good_col.r, good_col.g, good_col.b, i_alpha)
				canvas.draw_rect(Rect2(ip - Vector2(sz_i * 0.65, sz_i * 0.65), Vector2(sz_i * 1.3, sz_i * 1.3)), icol, false, 1.4)
			elif ikind == "fort":
				icol = Color(accent_p.r, accent_p.g, accent_p.b, i_alpha)
				canvas.draw_arc(ip, sz_i * 0.9, 0.0, TAU, 8, icol, 1.5, true)
			elif ikind == "claim_station":
				icol = Color(0.45, 0.96, 1.0, i_alpha)
				canvas.draw_arc(ip, sz_i, 0.0, TAU, 16, icol, 1.5, true)
			elif ikind == "pirate_base":
				icol = Color(alert_col.r, alert_col.g, alert_col.b, i_alpha)
				canvas.draw_arc(ip, sz_i, 0.0, TAU, 12, icol, 1.5, true)
			if alpha > 0.52:
				var ilbl_a: float = clampf((alpha - 0.52) / 0.48, 0.0, 1.0)
				canvas.draw_string(font_reg, ip + Vector2(sz_i + 4.0, 3.0), str(inst.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(icol.r, icol.g, icol.b, ilbl_a))

	# 8. Sensor Constellation Buoys
	if alpha > 0.22:
		var s_alpha: float = clampf((alpha - 0.22) / 0.78, 0.0, 1.0)
		for sat_item in (orr.get("satellites", []) as Array):
			var sat: Dictionary = sat_item
			var sp_s: Vector2 = center_scr + Vector2(sat["pos"]) * px_scale
			var pr_px: float = float(sat.get("ping_radius", 110.0)) * px_scale
			var is_f: bool = bool(sat.get("fouled", false))
			var sat_col: Color = Color(0.96, 0.42, 0.86, 0.88 * s_alpha) if is_f else Color(0.28, 0.92, 0.88, 0.84 * s_alpha)
			canvas.draw_arc(sp_s, pr_px, 0.0, TAU, 28, Color(sat_col.r, sat_col.g, sat_col.b, 0.20 * s_alpha), 1.0, true)
			canvas.draw_circle(sp_s, 2.2, sat_col)

	# 9. Live Naval Fleets & Traffic
	if alpha > 0.18:
		var f_alpha: float = clampf((alpha - 0.18) / 0.82, 0.0, 1.0)
		for civ_item in (live.get("civilians", []) as Array):
			var cd: Dictionary = civ_item
			var cp: Vector2 = center_scr + Vector2(cd["pos"]) * px_scale
			canvas.draw_circle(cp, 2.2, Color(0.95, 0.74, 0.34, 0.75 * f_alpha))
		for cnv_item in (live.get("convoys", []) as Array):
			var cv: Dictionary = cnv_item
			var vp: Vector2 = center_scr + Vector2(cv["pos"]) * px_scale
			canvas.draw_circle(vp, 2.8, Color(0.96, 0.80, 0.32, 0.85 * f_alpha))
		for f_item in (live.get("fleets", []) as Array):
			var fd: Dictionary = f_item
			var fp: Vector2 = center_scr + Vector2(fd["pos"]) * px_scale
			var fcol: Color = StrategicStateType.faction_color(str(fd.get("faction", "")))
			fcol.a = f_alpha
			var sz_f: float = clampf(7.0 * maxf(0.55, px_scale), 3.5, 7.5)
			var vdir: Vector2 = Vector2(fd.get("vel_dir", Vector2.UP))
			var ang_r: float = vdir.angle() + PI * 0.5
			var f_pts := PackedVector2Array([
				fp + Vector2(0.0, -sz_f).rotated(ang_r),
				fp + Vector2(sz_f * 0.85, sz_f * 0.78).rotated(ang_r),
				fp + Vector2(0.0, sz_f * 0.35).rotated(ang_r),
				fp + Vector2(-sz_f * 0.85, sz_f * 0.78).rotated(ang_r),
			])
			canvas.draw_colored_polygon(f_pts, fcol)
			if alpha > 0.55:
				var flbl_a: float = clampf((alpha - 0.55) / 0.45, 0.0, 1.0)
				canvas.draw_string(font_bold, fp + Vector2(10.0, 4.0), "%s (%d)" % [str(fd.get("name", "")), int(fd.get("ship_count", 0))], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(txt_main.r, txt_main.g, txt_main.b, flbl_a))
