extends RefCounted
# Tactical map canvas rendering, replay visualization, silhouettes, trails, arcs, wedge glow,
# and stealth/ping overlays (extracted from playtest.gd, Build 190).

const BattlespaceBackdropType = preload("res://scripts/ui/battlespace_backdrop.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const ContactManagerType = preload("res://scripts/sensors/contact_manager.gd")
const ControlGroupsType = preload("res://scripts/combat/control_groups.gd")
const DamageResolverType = preload("res://scripts/damage_resolver.gd")
const DefenseResolverType = preload("res://scripts/combat/defense_resolver.gd")
const FireControlLinksType = preload("res://scripts/combat/fire_control_links.gd")
const FiringArcsType = preload("res://scripts/combat/firing_arcs.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const LightSpeedType = preload("res://scripts/combat/light_speed.gd")
const MapOverlayConfigType = preload("res://scripts/ui/map_overlay_config.gd")
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")
const OfficerPersonalityType = preload("res://scripts/combat/officer_personality.gd")
const OrdnanceSpriteLibraryType = preload("res://scripts/ui/ordnance_sprite_library.gd")
const QShipOpsType = preload("res://scripts/combat/qship_ops.gd")
const ShipCadRendererType = preload("res://scripts/ui/ship_cad_renderer.gd")
const ShipSilhouetteType = preload("res://scripts/ui/ship_silhouette.gd")
const ShipSpriteLibraryType = preload("res://scripts/ui/ship_sprite_library.gd")
const SilentRunningType = preload("res://scripts/combat/silent_running.gd")
const StealthType = preload("res://scripts/combat/stealth.gd")
const TacticalLodClusterType = preload("res://scripts/ui/tactical_lod_cluster.gd")
const TacticalTerrainOpsType = preload("res://scripts/ui/tactical_terrain_ops.gd")
const VectorVfxType = preload("res://scripts/ui/vector_vfx.gd")

const CONTACT_PULSE_COL_FRIENDLY := Color(0.55, 0.85, 1.0)

var g: Control
var _backdrop: BattlespaceBackdropType = null
var _deferred_labels: Array = []
var _deferred_placed: Dictionary = {}
var _deferred_font: Font = null
var _deferred_px: float = 10.0
var _deferred_map_h: float = 600.0
# Build 303: per-frame FX lookup caches & leaker projection cache for M3 60 FPS in 48v48 brawls.
var _frame_beams_by_ship: Dictionary = {}
var _frame_pds_by_ship: Dictionary = {}
var _frame_launch_puffs: int = 0
var _leaker_cache: Dictionary = {}
# Build 345/356: smoothed longitudinal roll angles (degrees) driven strictly by simulation time during exec.
var _ship_roll_deg: Dictionary = {}
var _ship_roll_rate: Dictionary = {}
var _last_roll_game_time: float = -1.0
var _frame_roll_dt: float = 0.0
# Build 401 (Packet 08): Kinetic ship weight, RCS attitude puffs, damped impact shudder & order ripples.
var _rcs_puffs: Array = []
var _rcs_last_emit: Dictionary = {}
var _ship_shudder: Dictionary = {}
var _order_ripples: Array = []
var _last_real_ms: int = 0
# Build 384/385: 3-tier graduated tactical icon LOD + 0-100 zoom meter + hybrid formation clustering state.
var _lod_tier: int = TacticalLodClusterType.TIER_MODELS
var _lod_ovl_alpha: float = 1.0
var _lod_icon_alpha: float = 0.0
var _lod_cluster_alpha: float = 0.0
var _lod_last_ms: int = 0
var _zoom_meter_val: float = 39.0
var _frame_clusters: Array = []
var _hovered_cluster: Dictionary = {}
# Build 421 / Build 422 (Phase 2): Pre-sized ribbon batch buffers, 4-tier LOD cutoffs & string-width cache.
const MODEL3D_MIN_DRAW_LEN_PX := 36.0
const MODEL3D_MIN_STATION_LEN_PX := 24.0
const SPRITE2D_MIN_DRAW_LEN_PX := 24.0
var _ribbon_pts := PackedVector2Array()
var _ribbon_cols := PackedColorArray()
var _ribbon_idx := PackedInt32Array()
var _ribbon_vtx: int = 0
var _ribbon_icnt: int = 0
var _ribbon_vcap: int = 0
var _trail_smoke_puffs: int = 0
var _str_width_cache: Dictionary = {}
var _lbl_cache_ms: int = -1
var _lbl_cache_key: String = ""
var _lbl_cache_mid_world := Vector2.ZERO
var _lbl_cache_mid_screen := Vector2.ZERO
var _lbl_cache_px: float = -1.0
var _lbl_cache_placed: Dictionary = {}
var _lbl_cache_items: Array = []
# Build 422 / Build 424: Per-ship visual asset cache, throttled intel/cluster caches & hoisted per-frame invariants.
var _ship_vis_cache: Dictionary = {}
var _ship_static_cache: Dictionary = {}
var _ship_vis_fleet_cnt: int = -1
var _f_active_fr: Dictionary = {}
var _f_ship_mode: String = "roll3d"
var _f_use_cad: bool = false
var _f_use_sprite: bool = true
var _f_pal: String = "frontier"
var _f_is_frontier: bool = true
var _f_fac_f: String = "manticore"
var _f_fac_h: String = "haven"
var _f_show_ovl: bool = true
var _f_ship_scale: float = 10.0
var _f_fleet_cnt: int = 0
var _f_sel_ship: String = ""
var _f_lg_set: Dictionary = {}
var _f_hover_pt: Vector2 = Vector2.ZERO
var _f_game_time: float = 0.0
var _f_state: String = ""
var _f_is_3d_active: bool = false
var _f_titanic_vis: bool = false
var _f_ship_sprite_vis: bool = false
var _drift_pts := PackedVector2Array()
var _drift_cols := PackedColorArray()
var _msl_threat_pts := PackedVector2Array()
var _msl_threat_cols := PackedColorArray()
var _frame_launch_eruptions: int = 0
var _cached_intel_map: Dictionary = {}
var _cached_intel_gt: float = -999.0
var _cached_intel_sel: String = ""
var _cached_intel_lg_sz: int = -1
var _cached_intel_fleet_sz: int = -1
var _cl_cache_ms: int = -1
var _cl_cache_px: float = -1.0
var _cl_cache_mid_world := Vector2.ZERO
var _cl_cache_sel: String = ""
var _cl_cache_lg_sz: int = -1
var _cl_cache_tier: int = -1
var _cl_cache_clusters: Array = []
var _cl_cache_ids: Dictionary = {}
const MAX_EXEC_LABELS_LARGE := 24
const MAX_TRAIL_SMOKE_PUFFS := 192
const MAX_FLASH_TEXTS := 24
const MAX_LAUNCH_ERUPTIONS := 16


func _get_ship_static_info(s: Dictionary, sid: String, tons_in: int = -1) -> Dictionary:
	if _ship_static_cache.has(sid):
		return _ship_static_cache[sid] as Dictionary
	var tons_v: int = tons_in if tons_in >= 0 else int(g._ship_tons(s))
	var base_c: Color = Color(g._ship_color(s))
	var data_raw: Variant = s.get("data", {})
	var data_d: Dictionary = data_raw if typeof(data_raw) == TYPE_DICTIONARY else {}
	var si_len_v: int = 0
	if DamageResolverType.uses_book_model(s):
		var internals_v: Variant = data_d.get("internals", {})
		if typeof(internals_v) == TYPE_DICTIONARY:
			var si_arr_v: Variant = (internals_v as Dictionary).get("structural_integrity", [])
			if si_arr_v is Array:
				si_len_v = (si_arr_v as Array).size()
	var info := {
		"base_col": base_c,
		"hl_unit": float(g.SHIP_HALF_LENGTH) * ShipSilhouetteType.size_factor(tons_v),
		"class_code": TacticalLodClusterType.class_code_for_ship(s, tons_v),
		"si_len": si_len_v,
		"tons": tons_v,
	}
	_ship_static_cache[sid] = info
	return info


func _fast_ship_color(s: Dictionary, sid: String) -> Color:
	if str(s.get("mutiny_state", "")) != "":
		return Color(g._ship_color(s))
	return _get_ship_static_info(s, sid)["base_col"] as Color


func _cached_str_width(font: Font, txt: String, fsize: int) -> float:
	var key: String = "%d:%s" % [fsize, txt]
	if _str_width_cache.has(key):
		return float(_str_width_cache[key])
	if _str_width_cache.size() > 512:
		_str_width_cache.clear()
	var w: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	_str_width_cache[key] = w
	return w


func _append_ribbon_seg(p0: Vector2, p1: Vector2, half_w: float, col: Color) -> void:
	var dx: float = p1.x - p0.x
	var dy: float = p1.y - p0.y
	var lsq: float = dx * dx + dy * dy
	if lsq < 0.25:
		return
	if _ribbon_vtx + 4 > _ribbon_vcap:
		_ribbon_vcap = maxi(2048, _ribbon_vcap * 2)
		_ribbon_pts.resize(_ribbon_vcap)
		_ribbon_cols.resize(_ribbon_vcap)
		_ribbon_idx.resize((_ribbon_vcap >> 2) * 6)
	var inv_l: float = half_w / sqrt(lsq)
	var nx: float = -dy * inv_l
	var ny: float = dx * inv_l
	var vb: int = _ribbon_vtx
	var ib: int = _ribbon_icnt
	_ribbon_pts[vb] = Vector2(p0.x + nx, p0.y + ny)
	_ribbon_pts[vb + 1] = Vector2(p1.x + nx, p1.y + ny)
	_ribbon_pts[vb + 2] = Vector2(p1.x - nx, p1.y - ny)
	_ribbon_pts[vb + 3] = Vector2(p0.x - nx, p0.y - ny)
	_ribbon_cols[vb] = col
	_ribbon_cols[vb + 1] = col
	_ribbon_cols[vb + 2] = col
	_ribbon_cols[vb + 3] = col
	_ribbon_idx[ib] = vb
	_ribbon_idx[ib + 1] = vb + 1
	_ribbon_idx[ib + 2] = vb + 2
	_ribbon_idx[ib + 3] = vb
	_ribbon_idx[ib + 4] = vb + 2
	_ribbon_idx[ib + 5] = vb + 3
	_ribbon_vtx = vb + 4
	_ribbon_icnt = ib + 6


static func _icon_shape_idx(ccode: String) -> int:
	match ccode:
		"SD", "DN", "BB":
			return 0
		"CLAC":
			return 1
		"BC", "CA", "CL":
			return 2
		"LAC":
			return 4
		"STN":
			return 5
		_:
			return 3


func _init(host: Control) -> void:
	g = host


func is_los_blocked(from_world: Vector2, to_world: Vector2) -> bool:
	if g == null or g.terrain_ops == null:
		return false
	return bool(g.terrain_ops.is_los_blocked(from_world, to_world))


func cluster_at_point(mouse: Vector2) -> Dictionary:
	if _frame_clusters.is_empty():
		return {}
	return TacticalLodClusterType.cluster_at_point(_frame_clusters, mouse)


func active_lod_tier() -> int:
	return _lod_tier


func get_backdrop_spec() -> Dictionary:
	return _backdrop.get_spec() if _backdrop != null else {}


func poll_backdrop_bake() -> void:
	if _backdrop != null and g != null:
		_backdrop.poll_bake(g)


func trigger_hull_shudder(sid: String, hit_dir: Vector2) -> void:
	if sid == "":
		return
	var d: Vector2 = hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else Vector2.RIGHT
	_ship_shudder[sid] = {"age": 0.0, "dur": 0.18, "dir": d}


func add_order_ripple(world_pos: Vector2, kind: String = "move") -> void:
	if not world_pos.is_finite():
		return
	var col := Color(0.32, 0.94, 0.88, 0.92)
	if kind == "waypoint":
		col = Color(1.0, 0.80, 0.34, 0.92)
	elif kind == "target":
		col = Color(1.0, 0.38, 0.30, 0.94)
	if _order_ripples.size() >= 18:
		_order_ripples.pop_front()
	_order_ripples.append({"pos": world_pos, "age": 0.0, "dur": 0.35, "col": col, "kind": kind})


func reset_battle_caches() -> void:
	_leaker_cache.clear()
	_str_width_cache.clear()
	_ship_vis_cache.clear()
	_ship_static_cache.clear()
	_ship_vis_fleet_cnt = -1
	_cached_intel_map.clear()
	_cached_intel_gt = -999.0
	_cached_intel_sel = ""
	_cached_intel_lg_sz = -1
	_cached_intel_fleet_sz = -1
	_cl_cache_ms = -1
	_cl_cache_px = -1.0
	_cl_cache_tier = -1
	_cl_cache_clusters.clear()
	_cl_cache_ids.clear()
	_lbl_cache_ms = -1
	_lbl_cache_key = ""
	_lbl_cache_placed.clear()
	_lbl_cache_items.clear()
	_frame_clusters.clear()
	_hovered_cluster.clear()
	_f_lg_set.clear()


func shutdown() -> void:
	if _backdrop != null:
		_backdrop.shutdown()
		_backdrop = null
	_deferred_font = null
	_deferred_labels.clear()
	_deferred_placed.clear()
	_rcs_puffs.clear()
	_rcs_last_emit.clear()
	_ship_shudder.clear()
	_order_ripples.clear()
	reset_battle_caches()
	g = null


func draw_map() -> void:
	var draw_start_us: int = Time.get_ticks_usec()
	var prof_on: bool = bool(g.perf_profile_enabled)
	var prof_t0: int = draw_start_us
	var cur_gt: float = float(g.game_time)
	var now_real_ms: int = Time.get_ticks_msec()
	var real_dt: float = clampf(float(now_real_ms - _last_real_ms) / 1000.0, 0.0, 0.08) if _last_real_ms > 0 else 0.016
	_last_real_ms = now_real_ms
	if _last_roll_game_time < 0.0 or cur_gt < _last_roll_game_time:
		_ship_roll_deg.clear()
		_ship_roll_rate.clear()
		_rcs_puffs.clear()
		_rcs_last_emit.clear()
		_ship_shudder.clear()
		_order_ripples.clear()
		_frame_roll_dt = 0.0
	elif str(g.state) == "exec" and cur_gt > _last_roll_game_time:
		_frame_roll_dt = clampf(cur_gt - _last_roll_game_time, 0.0, 0.25)
	else:
		_frame_roll_dt = 0.0
	_last_roll_game_time = cur_gt
	# Step order ripples in real time (orders happen while paused)
	if not _order_ripples.is_empty():
		var w_rip: int = 0
		for ri in range(_order_ripples.size()):
			var rip: Dictionary = _order_ripples[ri] as Dictionary
			var r_age: float = float(rip["age"]) + real_dt
			if r_age < float(rip["dur"]):
				rip["age"] = r_age
				_order_ripples[w_rip] = rip
				w_rip += 1
		_order_ripples.resize(w_rip)
	# Step RCS attitude puffs & damped hull impact shudder strictly with sim time (freezes on pause)
	if _frame_roll_dt > 0.0:
		if not _rcs_puffs.is_empty():
			var w_p: int = 0
			for pi in range(_rcs_puffs.size()):
				var pf: Dictionary = _rcs_puffs[pi] as Dictionary
				var pa: float = float(pf["age"]) + _frame_roll_dt
				if pa < float(pf["life"]):
					pf["age"] = pa
					pf["pos"] = Vector2(pf["pos"]) + Vector2(pf["vel"]) * _frame_roll_dt
					_rcs_puffs[w_p] = pf
					w_p += 1
			_rcs_puffs.resize(w_p)
		if not _ship_shudder.is_empty():
			var drop_sh: Array = []
			for sk in _ship_shudder.keys():
				var sh: Dictionary = _ship_shudder[sk] as Dictionary
				var sa: float = float(sh["age"]) + _frame_roll_dt
				if sa >= float(sh["dur"]):
					drop_sh.append(sk)
				else:
					sh["age"] = sa
					_ship_shudder[sk] = sh
			for dsk in drop_sh:
				_ship_shudder.erase(dsk)
	_frame_beams_by_ship.clear()
	_frame_pds_by_ship.clear()
	_frame_launch_puffs = 0
	_frame_launch_eruptions = 0
	_drift_pts.clear()
	_drift_cols.clear()
	_msl_threat_pts.clear()
	_msl_threat_cols.clear()
	for fx_bi in (g.beam_effects as Array):
		var fxb: Dictionary = fx_bi
		var f_shb: Dictionary = fxb.get("from", {}) as Dictionary
		var bid: String = str(f_shb.get("id", ""))
		if bid != "":
			if not _frame_beams_by_ship.has(bid):
				_frame_beams_by_ship[bid] = []
			(_frame_beams_by_ship[bid] as Array).append(fxb)
	for fx_pi in (g.pd_effects as Array):
		var fxp: Dictionary = fx_pi
		var p_shb: Dictionary = fxp.get("ship", {}) as Dictionary
		var pid: String = str(p_shb.get("id", ""))
		if pid != "":
			if not _frame_pds_by_ship.has(pid):
				_frame_pds_by_ship[pid] = []
			(_frame_pds_by_ship[pid] as Array).append(fxp)
	var g_size: Vector2 = g.size
	var map_h: float = g_size.y - float(g._cmd_panel_h())
	var overlay_covers_map: bool = (g.main_menu_ui != null and bool(g.main_menu_ui.visible)) or (g.strategic_ui != null and bool(g.strategic_ui.visible))
	var show_battle_layers: bool = (not overlay_covers_map) and not bool(g.replay_mode) and str(g.state) != "edit_scenario"
	if overlay_covers_map:
		if g.titanic_vfx_layer != null:
			g.titanic_vfx_layer.visible = false
			g.titanic_vfx_layer.clear_all()
		if g.vector_vfx != null:
			if g.vector_vfx.neon_canvas != null:
				g.vector_vfx.neon_canvas.visible = false
			if g.vector_vfx.label_overlay_canvas != null:
				g.vector_vfx.label_overlay_canvas.visible = false
			if g.vector_vfx.back_buffer_copy != null:
				g.vector_vfx.back_buffer_copy.visible = false
			if g.vector_vfx.shockwave_canvas != null:
				g.vector_vfx.shockwave_canvas.visible = false
			if g.vector_vfx.vignette_canvas != null:
				g.vector_vfx.vignette_canvas.visible = false
			if g.vector_vfx.nebula_canvas != null:
				g.vector_vfx.set_nebula_visible(false)
			if g.vector_vfx.ship_sprite_layer != null:
				g.vector_vfx.ship_sprite_layer.visible = false
			if g.vector_vfx.ship_3d_layer != null:
				g.vector_vfx.ship_3d_layer.visible = false
				g.vector_vfx.ship_3d_layer.clear_all()
		return
	if g.titanic_vfx_layer != null:
		g.titanic_vfx_layer.visible = show_battle_layers
		g.titanic_vfx_layer.begin_frame()
	if g.vector_vfx != null:
		if g.vector_vfx.neon_canvas != null:
			g.vector_vfx.neon_canvas.visible = show_battle_layers
		if g.vector_vfx.label_overlay_canvas != null:
			g.vector_vfx.label_overlay_canvas.visible = show_battle_layers
		if not show_battle_layers:
			if g.vector_vfx.back_buffer_copy != null:
				g.vector_vfx.back_buffer_copy.visible = false
			if g.vector_vfx.shockwave_canvas != null:
				g.vector_vfx.shockwave_canvas.visible = false
			if g.vector_vfx.vignette_canvas != null:
				g.vector_vfx.vignette_canvas.visible = false
			if g.vector_vfx.nebula_canvas != null:
				g.vector_vfx.set_nebula_visible(false)
	var bd_spec: Dictionary = _backdrop.get_spec() if _backdrop != null else {}
	var l_dir: Vector2 = _backdrop.get_light_dir() if _backdrop != null else Vector2(0.75, -0.55).normalized()
	if g.vector_vfx != null and g.vector_vfx.ship_sprite_layer != null:
		g.vector_vfx.ship_sprite_layer.visible = show_battle_layers
		g.vector_vfx.ship_sprite_layer.begin_frame(l_dir, float(g.game_time), bool(g.vector_vfx.bloom_enabled))
	if g.vector_vfx != null and g.vector_vfx.ship_3d_layer != null:
		g.vector_vfx.ship_3d_layer.visible = show_battle_layers
		var ibl_colors: Dictionary = {
			"sun_color": bd_spec.get("sun_color", Color(1.0, 0.94, 0.84)),
			"neb_col_a": bd_spec.get("neb_col_a", Color(0.16, 0.28, 0.42)),
			"neb_col_b": bd_spec.get("neb_col_b", Color(0.28, 0.36, 0.48)),
		}
		g.vector_vfx.ship_3d_layer.begin_frame(g_size, l_dir, float(g.game_time), ibl_colors, str(g.state) != "exec")
	var fleet_arr: Array = g.fleet
	var bounds := Rect2()
	var bounds_init: bool = false
	for s_item in fleet_arr:
		var s_f: Dictionary = s_item
		if bool(s_f["alive"]):
			var sp_f := Vector2(s_f["pos"])
			if not bounds_init:
				bounds = Rect2(sp_f, Vector2.ZERO)
				bounds_init = true
			else:
				bounds = bounds.expand(sp_f)
	if not bounds_init:
		for s_item in fleet_arr:
			var sp_f2 := Vector2((s_item as Dictionary)["pos"])
			if not bounds_init:
				bounds = Rect2(sp_f2, Vector2.ZERO)
				bounds_init = true
			else:
				bounds = bounds.expand(sp_f2)
	var cur_state: String = str(g.state)
	if cur_state == "place":
		if g.scenario_rt != null and not (g.scenario_rt.friendly_zones() as Array).is_empty():
			for zp in (g.scenario_rt.all_zone_and_terrain_points() as Array):
				bounds = bounds.expand(Vector2(zp))
		else:
			for zp2 in (g._zone_corners() as Array):
				bounds = bounds.expand(Vector2(zp2))
	if bool(g.cam_follow):
		g.cam_pos = bounds.get_center()
	var mid_world: Vector2 = Vector2(g.cam_pos)
	var span: float = maxf(60.0, maxf(bounds.size.x, bounds.size.y) * 1.4)
	var px: float = minf(g_size.x, map_h) * 0.8 / span * float(g.zoom) * (1.0 + float(g._zoom_pulse))
	var mid_screen: Vector2 = Vector2(g_size.x * 0.5, map_h * 0.5)
	if g.vector_vfx != null and not bool(g.replay_mode):
		mid_screen += g.vector_vfx.get_camera_shake_offset()
	var font: Font = CicThemeType.mono_font()

	_draw_background(g_size.y, mid_world, px)
	if g.vector_vfx != null and not bool(g.replay_mode) and cur_state != "edit_scenario":
		g.vector_vfx.draw_warp_grid(g, mid_world, mid_screen, px, map_h)
	if bool(g.replay_mode) and g.replay_log != null:
		if g.vector_vfx != null:
			if g.vector_vfx.neon_canvas != null:
				g.vector_vfx.neon_canvas.visible = false
			if g.vector_vfx.label_overlay_canvas != null:
				g.vector_vfx.label_overlay_canvas.visible = false
			if g.vector_vfx.back_buffer_copy != null:
				g.vector_vfx.back_buffer_copy.visible = false
			if g.vector_vfx.shockwave_canvas != null:
				g.vector_vfx.shockwave_canvas.visible = false
			if g.vector_vfx.nebula_canvas != null:
				g.vector_vfx.set_nebula_visible(false)
			if g.vector_vfx.ship_3d_layer != null:
				g.vector_vfx.ship_3d_layer.clear_all()
		if g.titanic_vfx_layer != null:
			g.titanic_vfx_layer.clear_all()
		_draw_replay_snapshot(map_h, mid_screen, px, font)
		return

	g.last_px = px
	g.last_mid_world = mid_world
	g.last_mid_screen = mid_screen
	if cur_state == "place":
		g._draw_friendly_zones()
	var store = g.sim_store
	var interp_a: float = float(g._sim_interp_alpha) if cur_state == "exec" else 1.0
	var sel_ship: String = str(g.selected_ship)
	var lg: Array = g.launch_group
	var screen: Dictionary = {}
	var det_cache: Dictionary = g.frame_detected_cache
	det_cache.clear()
	var need_intel_refresh: bool = (
		cur_state != "exec"
		or _cached_intel_map.is_empty()
		or absf(cur_gt - _cached_intel_gt) >= 0.049
		or sel_ship != _cached_intel_sel
		or lg.size() != _cached_intel_lg_sz
		or fleet_arr.size() != _cached_intel_fleet_sz
	)
	if need_intel_refresh:
		_cached_intel_map.clear()
		_cached_intel_gt = cur_gt
		_cached_intel_sel = sel_ship
		_cached_intel_lg_sz = lg.size()
		_cached_intel_fleet_sz = fleet_arr.size()
	var enemy_intel_map: Dictionary = _cached_intel_map
	var use_interp_pos: bool = (cur_state == "exec" and interp_a < 0.999 and store != null)
	for s_item2 in fleet_arr:
		var s: Dictionary = s_item2
		var sid_k: String = str(s["id"])
		var si_k: int = int(s.get("_soa_i", -1)) if use_interp_pos else -1
		if bool(g._is_hostile(s)):
			var einfo: Dictionary
			if need_intel_refresh or not enemy_intel_map.has(sid_k):
				einfo = g._viewer_sighting_info(s)
				enemy_intel_map[sid_k] = einfo
			else:
				einfo = enemy_intel_map[sid_k] as Dictionary
			det_cache[sid_k] = bool(einfo["held"])
			var e_live_p: Vector2 = store.interp_ship_pos(si_k, interp_a) if (si_k >= 0 and si_k < store.ship_count) else Vector2(s["pos"])
			var e_wpos: Vector2 = Vector2(einfo["pos"]) if (bool(einfo["held"]) and float(einfo["lag"]) >= 1.0) else e_live_p
			screen[sid_k] = mid_screen + (e_wpos - mid_world) * px
		else:
			var f_live_p: Vector2 = store.interp_ship_pos(si_k, interp_a) if (si_k >= 0 and si_k < store.ship_count) else Vector2(s["pos"])
			screen[sid_k] = mid_screen + (f_live_p - mid_world) * px
	g.frame_detected_frame = Engine.get_process_frames()
	g.frame_detected_sel = sel_ship
	g.frame_detected_lg_size = lg.size()
	var active: Dictionary = g._active_friendly()
	var active_screen: Vector2 = Vector2(screen.get(str(active.get("id", "")), mid_screen))
	g.last_player_screen = active_screen
	var v_margin: float = float(g.VIEW_MARGIN)
	var view: Rect2 = Rect2(-v_margin, -v_margin, g_size.x + 2.0 * v_margin, g_size.y + 2.0 * v_margin)

	_zoom_meter_val = TacticalLodClusterType.zoom_to_meter(float(g.zoom), float(g.ZOOM_MIN), float(g.ZOOM_MAX))
	var show_ship_ovl: bool = TacticalLodClusterType.show_ship_overlays(_zoom_meter_val)
	if show_ship_ovl and bool(g.map_overlay.layer_enabled("selection_web")) and lg.size() > 1 and screen.has(str(lg[0])):
		for i in range(1, lg.size()):
			if screen.has(str(lg[i])):
				_draw_dotted_link(Vector2(screen[str(lg[0])]), Vector2(screen[str(lg[i])]), Color(0.9, 0.75, 0.2, 0.9))

	var is_aiming_now: bool = bool(g.fire_aiming) or bool(g.blind_aiming) or bool(g.probe_aiming) or bool(g.board_aiming)
	var peek_rings: bool = bool(g.arcs_pinned) or (GameSettingsType.hotkey_held("peek_arcs") and not bool(g._typing_in_field()))
	var ringed: Dictionary = g._ship(sel_ship)
	if bool(g.map_overlay.show_range_rings(is_aiming_now, peek_rings)) and not ringed.is_empty() and (not bool(g._is_hostile(ringed)) or bool(g._detected_ship(ringed))):
		var rc: Vector2 = Vector2(screen[str(ringed["id"])])
		_draw_range_ring(ringed, 28.0, Color(0.3, 1.0, 0.3), "28: book band limit", rc, mid_world, mid_screen, px, font)
		_draw_range_ring(ringed, 56.0, Color(1.0, 0.9, 0.3), "56", rc, mid_world, mid_screen, px, font)
		_draw_range_ring(ringed, 90.0, Color(1.0, 0.4, 0.3), "90", rc, mid_world, mid_screen, px, font)
		var b_reach: int = int(g._beam_reach(ringed))
		_draw_range_ring(ringed, float(b_reach), Color(0.6, 0.9, 1.0), "beam reach %d" % b_reach, rc, mid_world, mid_screen, px, font)
	# Build 255: Contextual Auto-CM & Screen-PD Intercept Envelope rings around the active friendly ship
	# whenever hostile salvos are inbound (or when range rings are pinned/peeked).
	if not active.is_empty() and bool(active.get("alive", false)):
		var any_hostile_salvo: bool = false
		for hm_item in (g.missiles as Array):
			var hm: Dictionary = hm_item
			if not bool(hm.get("dead", false)) and bool(g._is_hostile_salvo(hm)) and bool(g._detected(hm)):
				any_hostile_salvo = true
				break
		if any_hostile_salvo or peek_rings:
			var pd_r_hex: float = float(g.SCREEN_PD_RANGE)
			var cm_r_hex: float = float(g.SCREEN_SELF_THREAT_RANGE)
			if pd_r_hex * px >= 16.0:
				_draw_range_ring(active, pd_r_hex, Color(0.32, 0.94, 0.78, 0.55), "PD screen %.0f" % pd_r_hex, active_screen, mid_world, mid_screen, px, font)
			if cm_r_hex * px >= 28.0:
				_draw_range_ring(active, cm_r_hex, Color(0.45, 0.82, 1.0, 0.42), "Auto-CM envelope %.0f" % cm_r_hex, active_screen, mid_world, mid_screen, px, font)
		# Build 259: Contextual EW Burn-Through / Scout sensor reach & Emission Signature rings.
		var act_ewm: String = DefenseResolverType.ew_mode(active)
		var act_is_scout: bool = bool(g.sensor_contact_ops._is_scout_ship(active))
		if act_ewm != "passive" or act_is_scout or peek_rings:
			var sen_r_hex: float = float(g.sensor_contact_ops.effective_sensor_range(active))
			var sen_col: Color = Color(0.38, 0.95, 1.0, 0.48) if act_ewm == "burn_through" else (Color(0.50, 0.92, 0.72, 0.42) if act_is_scout else Color(0.52, 0.82, 0.98, 0.30))
			var sen_lbl: String = ("Burn-through %.0f" % sen_r_hex) if act_ewm == "burn_through" else (("Scout sensors %.0f" % sen_r_hex) if act_is_scout else ("Sensors %.0f" % sen_r_hex))
			if sen_r_hex * px >= 32.0:
				_draw_range_ring(active, sen_r_hex, sen_col, sen_lbl, active_screen, mid_world, mid_screen, px, font)
			var act_silent: bool = StealthType.active(active) or SilentRunningType.is_silent(active)
			if not act_silent and (act_ewm != "passive" or peek_rings):
				var sig_r_hex: float = float(g.sensor_contact_ops.effective_signature_range(active))
				var sig_col: Color = Color(1.0, 0.62, 0.28, 0.44) if act_ewm != "passive" else Color(1.0, 0.80, 0.48, 0.28)
				var sig_lbl: String = ("EW signature %.0f" % sig_r_hex) if act_ewm != "passive" else ("Signature %.0f" % sig_r_hex)
				if sig_r_hex * px >= 32.0:
					_draw_range_ring(active, sig_r_hex, sig_col, sig_lbl, active_screen, mid_world, mid_screen, px, font)

	(g._frame_ship_labels as Array).clear()
	for p_item in (g.pings as Array):
		_draw_ping(p_item as Dictionary, mid_world, mid_screen, px, font)
	_draw_probes_clustered(mid_world, mid_screen, px, font)
	_draw_relay_telemetry(mid_world, mid_screen, px, view, font)
	g.withdraw_ops._draw_edge(mid_world, mid_screen, px, font)
	g.sensor_assets_ops._draw_light_signals(mid_world, mid_screen, px, font)
	if g.scenario_rt != null:
		g.scenario_rt.draw_terrain_and_entities(mid_world, mid_screen, px, font)
	if _backdrop != null:
		if g.terrain_ops == null:
			g.terrain_ops = TacticalTerrainOpsType.new()
		g.terrain_ops.ensure_for_context(g, _backdrop.get_context_key(), _backdrop.get_spec())
		g.terrain_ops.draw_terrain_and_los(g, mid_world, mid_screen, px, view, font, _backdrop.get_light_dir())
	g.sensor_assets_ops._draw_minefields(mid_world, mid_screen, px, font)
	_draw_move_orders(mid_world, mid_screen, px, font)
	_draw_initial_bearing_cone(mid_world, mid_screen, px, font)

	var has_hdr_contrails: bool = (g.vector_vfx != null and g.vector_vfx.neon_canvas != null and bool(g.vector_vfx.neon_canvas.visible))
	if not has_hdr_contrails:
		var ship_trail_pts := PackedVector2Array()
		var ship_trail_cols := PackedColorArray()
		for s_tr in fleet_arr:
			var s_t: Dictionary = s_tr
			if not bool(g._is_hostile(s_t)) or bool(g._detected_ship(s_t)):
				_append_trail_batch(str(s_t["id"]), mid_world, mid_screen, px, Color(g._ship_color(s_t)), view, ship_trail_pts, ship_trail_cols)
		if not ship_trail_pts.is_empty():
			g.draw_multiline_colors(ship_trail_pts, ship_trail_cols, 1.5)

	var use_realistic_missiles: bool = GameSettingsType.uses_sprite_assets() and g.titanic_vfx_layer != null and bool(g.titanic_vfx_layer.visible)
	var use_ordnance_sprites: bool = GameSettingsType.uses_sprite_assets()
	var msl_bloom: bool = g.vector_vfx != null and bool(g.vector_vfx.bloom_enabled)
	# Build 376: Unified countermissile rendering pass (standard CMs + anti-probe CMs + mine-sweeping missiles).
	if prof_on:
		var prof_t1: int = Time.get_ticks_usec()
		var pd1: Dictionary = g.perf_profile_draw
		pd1["setup_backdrop_terrain"] = int(pd1.get("setup_backdrop_terrain", 0)) + (prof_t1 - prof_t0)
		prof_t0 = prof_t1
	var pk_arr: Array = g.probe_killers
	var ms_arr: Array = g.mine_strikes
	var cms_arr: Array
	if pk_arr.is_empty() and ms_arr.is_empty():
		cms_arr = g.cms as Array
	else:
		cms_arr = (g.cms as Array).duplicate()
		for pk_i in range(pk_arr.size()):
			var pk: Dictionary = pk_arr[pk_i]
			var pr_t: Dictionary = g.sensor_assets_ops._probe_by_id(str(pk.get("probe_id", "")))
			if pr_t.is_empty():
				continue
			var pk_pos: Vector2 = Vector2(pk["pos"])
			if str(pk.get("side", "friendly")) == "hostile":
				var vis_pk: bool = false
				for f_pk in (g.friendlies as Array):
					var f_d: Dictionary = f_pk
					if bool(f_d["alive"]) and Vector2(f_d["pos"]).distance_to(pk_pos) <= float(g.PASSIVE_SHIP_RANGE):
						vis_pk = true
						break
				if not vis_pk:
					continue
			var pk_delta: Vector2 = Vector2(pr_t["pos"]) - pk_pos
			var pk_dir: Vector2 = pk_delta.normalized() if pk_delta.length_squared() > 0.0001 else Vector2.RIGHT
			cms_arr.append({
				"id": 900000 + pk_i,
				"pos": pk_pos,
				"vel": pk_dir * float(g.CM_SPEED),
				"side": str(pk.get("side", "friendly")),
				"n": 1,
				"visual_count": 1,
				"trail": pk.get("trail", []),
				"trail_times": pk.get("trail_times", []),
				"label_override": "",
			})
		for ms_i in range(ms_arr.size()):
			var msk: Dictionary = ms_arr[ms_i]
			var mf_t: Dictionary = g.sensor_assets_ops._minefield_by_id(str(msk.get("field_id", "")))
			if mf_t.is_empty():
				continue
			var msk_pos: Vector2 = Vector2(msk["pos"])
			var msk_delta: Vector2 = Vector2(mf_t["pos"]) - msk_pos
			var msk_dir: Vector2 = msk_delta.normalized() if msk_delta.length_squared() > 0.0001 else Vector2.RIGHT
			var msk_n: int = maxi(1, int(msk.get("n", 2)))
			cms_arr.append({
				"id": 950000 + ms_i,
				"pos": msk_pos,
				"vel": msk_dir * float(g.MISSILE_SPEED),
				"side": str(msk.get("side", "friendly")),
				"n": msk_n,
				"visual_count": mini(8, msk_n),
				"trail": msk.get("trail", []),
				"trail_times": msk.get("trail_times", []),
				"label_override": "SWEEP ×%d" % msk_n,
			})
	var tri_pts: PackedVector2Array = g._batch_tri_pts
	var tri_cols: PackedColorArray = g._batch_tri_cols
	var tri_idx: PackedInt32Array = g._batch_tri_idx
	_ribbon_vtx = 0
	_ribbon_icnt = 0
	if _ribbon_vcap < 2048:
		_ribbon_vcap = 2048
		_ribbon_pts.resize(_ribbon_vcap)
		_ribbon_cols.resize(_ribbon_vcap)
		_ribbon_idx.resize((_ribbon_vcap >> 2) * 6)
	_trail_smoke_puffs = 0
	var use_ordnance_atlas: bool = use_ordnance_sprites and g.titanic_vfx_layer != null and bool(g.titanic_vfx_layer.visible) and bool(g.titanic_vfx_layer.has_ordnance_atlas())
	var cm_smoke_outer_hw: float = clampf(1.9 + px * 0.0375, 1.9, 4.1)
	var cm_smoke_core_hw: float = clampf(0.9 + px * 0.02, 0.9, 2.1)
	var cm_wake_hw: float = 0.725
	if not cms_arr.is_empty():
		var cm_crowd: bool = cms_arr.size() > 24
		tri_pts.clear()
		tri_cols.clear()
		tri_idx.clear()
		var cm_len: float = clampf(7.5 + px * 0.14, 7.5, 22.0)
		var cm_w: float = clampf(2.6 + px * 0.045, 2.6, 7.2)
		var cm_hdr: float = 1.32 if msl_bloom else 1.08
		var cm_trail_life: float = 2.4
		var now_cm_t: float = float(g.game_time)
		var host_cm_col: Color = g.HOSTILE_CM_COL
		var frnd_cm_col: Color = g.FRIENDLY_CM_COL
		var cm_atlas_w: float = maxf(2.5, (cm_len * 1.25) / OrdnanceSpriteLibraryType.kind_aspect(OrdnanceSpriteLibraryType.KIND_CM))
		for cm_item in cms_arr:
			var cm: Dictionary = cm_item
			var cm_cur_w: Vector2 = Vector2(cm["pos"])
			var cm_draw_w: Vector2 = (cm["_prev_pos"] as Vector2).lerp(cm_cur_w, interp_a) if (interp_a < 0.999 and cm.has("_prev_pos")) else cm_cur_w
			var cs: Vector2 = mid_screen + (cm_draw_w - mid_world) * px
			if not view.grow(80.0).has_point(cs):
				continue
			var cm_hostile: bool = str(cm.get("side", "friendly")) == "hostile"
			var cm_col: Color = host_cm_col if cm_hostile else frnd_cm_col
			var cm_vel: Vector2 = Vector2(cm["vel"])
			var cm_dir: Vector2 = cm_vel.normalized() if cm_vel.length_squared() > 0.0001 else Vector2.RIGHT
			var cm_perp := Vector2(-cm_dir.y, cm_dir.x)
			var cm_slot: int = int(cm.get("_tr_slot", -1)) if store != null else -1
			var cm_use_ring: bool = (store != null and cm_slot >= 0)
			var cm_tr: Array = [] if cm_use_ring else (cm.get("trail", []) as Array)
			var cm_ts: Array = [] if cm_use_ring else (cm.get("trail_times", []) as Array)
			var cm_tc: int = store.ord_trail_count[cm_slot] if cm_use_ring else cm_tr.size()
			var cm_base: int = cm_slot * store.MSL_TRAIL_CAP if cm_use_ring else 0
			var cm_hd: int = store.ord_trail_head[cm_slot] if cm_use_ring else 0
			var ord_cap_r: int = store.MSL_TRAIL_CAP if store != null else 24
			if cm_tc > 0:
				var cm_seed: float = float(int(cm.get("id", 0))) * 1.71
				var cm_p0: Vector2 = store.ord_trail_pos[cm_base + ((cm_hd - cm_tc + ord_cap_r) % ord_cap_r)] if cm_use_ring else Vector2(cm_tr[0])
				var prev_ct: Vector2 = mid_screen + (cm_p0 - mid_world) * px
				var prev_csm: Vector2 = prev_ct
				var cm_stride: int = 1 if (not cm_crowd and px >= 5.0) else 2
				var cti: int = cm_stride
				var cm_first: bool = true
				while cti < cm_tc or cm_first:
					if cm_first:
						cm_first = false
						cti = mini(cm_tc - 1, cm_stride)
						if cti <= 0:
							break
					var c_ridx: int = cm_base + ((cm_hd - cm_tc + cti + ord_cap_r) % ord_cap_r)
					var c_pt_t: float = store.ord_trail_t[c_ridx] if cm_use_ring else (float(cm_ts[cti]) if cm_ts.size() == cm_tc else -1.0)
					var c_age: float = clampf(1.0 - (now_cm_t - c_pt_t) / cm_trail_life, 0.0, 1.0) if c_pt_t >= 0.0 else (float(cti) / float(cm_tc))
					var c_fade: float = c_age * c_age
					var c_pw: Vector2 = store.ord_trail_pos[c_ridx] if cm_use_ring else Vector2(cm_tr[cti])
					var cur_ct: Vector2 = mid_screen + (c_pw - mid_world) * px
					if c_fade > 0.02 and (view.has_point(prev_ct) or view.has_point(cur_ct)):
						_append_ribbon_seg(prev_ct, cur_ct, cm_wake_hw, Color(cm_col, 0.50 * c_fade))
						var curl_c: float = (1.0 - c_age) * clampf(1.5 + px * 0.05, 1.2, 4.2)
						var cur_csm: Vector2 = cur_ct + cm_perp * (sin(float(cti) * 1.65 + cm_seed) * curl_c)
						if not cm_crowd and px >= 4.0:
							_append_ribbon_seg(prev_csm, cur_csm, cm_smoke_outer_hw, Color(0.86, 0.91, 0.95, 0.136 * c_fade))
						_append_ribbon_seg(prev_csm, cur_csm, cm_smoke_core_hw, Color(0.86, 0.91, 0.95, 0.34 * c_fade))
						prev_csm = cur_csm
					prev_ct = cur_ct
					if cti >= cm_tc - 1:
						break
					cti = mini(cm_tc - 1, cti + cm_stride)
				_append_ribbon_seg(prev_ct, cs, cm_wake_hw, Color(cm_col, 0.65))
				_append_ribbon_seg(prev_csm, cs - cm_dir * (cm_len * 0.45), cm_smoke_core_hw, Color(0.92, 0.96, 0.99, 0.38))
				if use_realistic_missiles and px >= 2.0 and _trail_smoke_puffs < MAX_TRAIL_SMOKE_PUFFS:
					var cp_step: int = maxi(1, int(cm_tc / 3))
					for cpi in range(0, cm_tc, cp_step):
						if _trail_smoke_puffs >= MAX_TRAIL_SMOKE_PUFFS:
							break
						var cp_ridx: int = cm_base + ((cm_hd - cm_tc + cpi + ord_cap_r) % ord_cap_r)
						var cp_t: float = store.ord_trail_t[cp_ridx] if cm_use_ring else (float(cm_ts[cpi]) if cm_ts.size() == cm_tc else -1.0)
						var cp_age: float = clampf(1.0 - (now_cm_t - cp_t) / cm_trail_life, 0.0, 1.0) if cp_t >= 0.0 else (float(cpi + 1) / float(cm_tc + 1))
						var cp_fade: float = cp_age * cp_age
						if cp_fade > 0.05:
							var cp_pw: Vector2 = store.ord_trail_pos[cp_ridx] if cm_use_ring else Vector2(cm_tr[cpi])
							var cpt_s: Vector2 = mid_screen + (cp_pw - mid_world) * px
							var cp_r: float = clampf((1.15 - cp_age * 0.55) * (1.4 + px * 0.038), 1.3, 6.8)
							var cp_seed: float = float(int(cm.get("id", 0)) * 7 + cpi * 3) * 0.49
							g.titanic_vfx_layer.add_smoke_puff(cpt_s, cp_r * 1.4, cp_seed, Color(0.84, 0.90, 0.95, 0.28 * cp_fade), clampf(1.0 - cp_age * 0.72, 0.16, 0.88), cp_seed, 0.20 * cp_fade)
							_trail_smoke_puffs += 1
			elif cm_vel.length_squared() > 0.0001:
				_append_ribbon_seg(cs, cs - cm_dir * 12.0, cm_wake_hw, Color(cm_col, 0.55))
			# Build 331 / Build 376 / Build 421: Proportional multi-CM volley via bulk MultiMesh atlas
			var vis_n: int = clampi(int(cm.get("visual_count", mini(6, maxi(2, int(cm.get("n", 4)))))), 1, 12)
			if cm_crowd:
				vis_n = mini(vis_n, 4)
			elif px < 1.6:
				vis_n = mini(vis_n, 3)
			var spread_cm: float = clampf(2.8 + px * 0.075, 2.8, 9.5)
			var cm_ang: float = cm_dir.angle()
			for ci in range(vis_n):
				var row_i: int = int(ceil(float(ci) * 0.5))
				var side_s: float = 0.0 if ci == 0 else (-1.0 if (ci % 2 == 1) else 1.0)
				var sub_off: Vector2 = (-cm_dir * (float(row_i) * spread_cm * 0.85)) + (cm_perp * (side_s * float(row_i) * spread_cm * 0.62))
				var sub_cs: Vector2 = cs + sub_off
				if use_ordnance_atlas:
					g.titanic_vfx_layer.add_ordnance(sub_cs, cm_ang, cm_len * 1.25, cm_atlas_w, cm_col, OrdnanceSpriteLibraryType.KIND_CM, true, now_cm_t + float(ci) * 0.27, cm_hdr)
				elif use_ordnance_sprites and OrdnanceSpriteLibraryType.draw_missile(g, "cm", sub_cs, cm_ang, cm_len * 1.25, cm_col, true, now_cm_t + float(ci) * 0.27):
					if use_realistic_missiles:
						g.titanic_vfx_layer.add_salvo_glow(sub_cs - cm_dir * (cm_len * 0.5), cm_len * 0.58, Color(cm_col.r, cm_col.g, cm_col.b, 0.19))
				elif use_realistic_missiles:
					g.titanic_vfx_layer.add_missile_body(sub_cs, cm_ang, cm_len, cm_w, cm_col, true, now_cm_t + float(ci) * 0.27, 1.0, cm_hdr)
				else:
					var dart_l: float = clampf(3.6 + px * 0.09, 3.6, 8.2)
					var dart_w: float = dart_l * 0.42
					var d_nose: Vector2 = sub_cs + cm_dir * dart_l
					var d_l: Vector2 = sub_cs - cm_dir * (dart_l * 0.65) + cm_perp * dart_w
					var d_r: Vector2 = sub_cs - cm_dir * (dart_l * 0.65) - cm_perp * dart_w
					var d_base: int = tri_pts.size()
					tri_pts.append(d_nose)
					tri_pts.append(d_l)
					tri_pts.append(d_r)
					tri_cols.append(cm_col.lightened(0.25))
					tri_cols.append(cm_col)
					tri_cols.append(cm_col)
					tri_idx.append(d_base)
					tri_idx.append(d_base + 1)
					tri_idx.append(d_base + 2)
			if px >= 3.0 and cms_arr.size() <= 16:
				var cm_tag: String = str(cm.get("label_override", "CM ×%d" % vis_n))
				if cm_tag != "":
					g.draw_string(font, cs + Vector2(8.0, -5.0), cm_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(cm_col.r, cm_col.g, cm_col.b, 0.78))
		if not tri_idx.is_empty():
			RenderingServer.canvas_item_add_triangle_array(g.get_canvas_item(), tri_idx, tri_pts, tri_cols)

	var missiles_arr: Array = g.missiles
	var salvos_in_view: int = 0
	for m_v in missiles_arr:
		var mv_d: Dictionary = m_v
		if not bool(mv_d["dead"]) and view.has_point(mid_screen + (Vector2(mv_d["pos"]) - mid_world) * px):
			salvos_in_view += 1
	var label_cap: int = maxi(8, int(g.map_overlay.salvo_label_limit()))
	var crowded: bool = salvos_in_view > label_cap
	var heavy_crowd: bool = salvos_in_view > label_cap * 2
	var extreme_crowd: bool = salvos_in_view > 60
	var tel_paths_drawn: int = 0
	var msl_outline_pts := PackedVector2Array()
	var msl_outline_cols := PackedColorArray()
	var msl_smoke_outer_hw: float = clampf(3.1 + px * 0.055, 3.1, 6.75)
	var msl_smoke_core_hw: float = clampf(1.4 + px * 0.0275, 1.4, 3.4)
	var msl_halo_hw: float = clampf(2.1 + px * 0.03, 2.1, 4.4)
	var msl_core_hw: float = clampf(0.725 + px * 0.0125, 0.725, 1.5)
	tri_pts.clear()
	tri_cols.clear()
	tri_idx.clear()
	var missile_len: float = clampf(5.0 + px * 0.13, 5.0, 19.0)
	var missile_w: float = clampf(2.4 + px * 0.045, 2.4, 7.5)
	var msl_labels: Array = []
	var sel_id: int = int(g.selected_id)
	var m_speed: float = float(g.MISSILE_SPEED)
	var hover_pt: Vector2 = Vector2(g.map_hover)
	var frnd_msl_col: Color = g.FRIENDLY_MSL_COL
	var frnd_coast_col: Color = g.FRIENDLY_MSL_COAST_COL
	var host_close_col: Color = g.HOSTILE_MSL_CLOSE_COL
	var host_mid_col: Color = g.HOSTILE_MSL_MID_COL
	var host_far_col: Color = g.HOSTILE_MSL_FAR_COL
	var host_coast_col: Color = g.HOSTILE_MSL_COAST_COL
	var frnd_trail_col: Color = g.FRIENDLY_MSL_TRAIL_COL
	var host_trail_col: Color = g.HOSTILE_MSL_TRAIL_COL
	var show_salvo_tel: bool = bool(g.map_overlay.layer_enabled("salvo_telemetry"))
	var now_t: float = float(g.game_time)
	var trail_life: float = maxf(0.4, float(g.MISSILE_TRAIL_MAX) * float(g.MISSILE_TRAIL_STEP))
	var use_frame_cm_map: bool = not bool(g.tick_caches_valid) and not (g.cms as Array).is_empty()
	var frame_cm_kills: Dictionary = {}
	if use_frame_cm_map:
		for cm_k_item in (g.cms as Array):
			var cm_kd: Dictionary = cm_k_item
			if bool(cm_kd.get("alive", true)):
				var c_sid: int = int(cm_kd.get("salvo_id", -1))
				frame_cm_kills[c_sid] = float(frame_cm_kills.get(c_sid, 0.0)) + float(cm_kd.get("expected", 0.0))
	for m_item in missiles_arr:
		var m: Dictionary = m_item
		if bool(m["dead"]) or (bool(g._is_hostile_salvo(m)) and not bool(g._detected(m))):
			continue
		var m_cur_w: Vector2 = Vector2(m["pos"])
		var m_draw_w: Vector2 = (m["_prev_pos"] as Vector2).lerp(m_cur_w, interp_a) if (interp_a < 0.999 and m.has("_prev_pos")) else m_cur_w
		var ms: Vector2 = mid_screen + (m_draw_w - mid_world) * px
		if not view.has_point(ms):
			continue
		if int(m["id"]) == sel_id:
			g.draw_arc(ms, 9.5, 0.0, TAU, 24, Color(1, 1, 1), 1.5)
		var tgt: Dictionary = m["target"]
		var d: float = m_cur_w.distance_to(Vector2(tgt["pos"]))
		var hostile_msl: bool = bool(g._is_hostile_salvo(m))
		var m_powered: bool = bool(m.get("powered", true))
		var col: Color = frnd_msl_col
		if hostile_msl:
			if not m_powered:
				col = host_coast_col
			elif d <= 28.0:
				col = host_close_col
			elif d <= 56.0:
				col = host_mid_col
			else:
				col = host_far_col
		else:
			col = frnd_msl_col if m_powered else frnd_coast_col
		var trail_base_col: Color = host_trail_col if hostile_msl else frnd_trail_col
		var m_vel: Vector2 = Vector2(m["vel"])
		var missile_dir: Vector2 = m_vel.normalized() if m_vel.length_squared() > 0.000001 else Vector2.RIGHT
		var missile_perp := Vector2(-missile_dir.y, missile_dir.x)
		var m_slot: int = int(m.get("_tr_slot", -1)) if store != null else -1
		var m_use_ring: bool = (store != null and m_slot >= 0)
		var trail: Array = [] if m_use_ring else (m.get("trail", []) as Array)
		var trail_times: Array = [] if m_use_ring else (m.get("trail_times", []) as Array)
		var m_ord_cap: int = store.MSL_TRAIL_CAP if store != null else 24
		var t_count: int = store.ord_trail_count[m_slot] if m_use_ring else trail.size()
		var m_base: int = m_slot * m_ord_cap if m_use_ring else 0
		var m_hd: int = store.ord_trail_head[m_slot] if m_use_ring else 0
		var has_t_times: bool = m_use_ring or (trail_times.size() == t_count and t_count > 0)
		if t_count > 0:
			var m_seed: float = float(int(m["id"])) * 1.13
			var m_r0: int = m_base + ((m_hd - t_count + m_ord_cap) % m_ord_cap)
			var m_p0: Vector2 = store.ord_trail_pos[m_r0] if m_use_ring else Vector2(trail[0])
			var m_t0: float = store.ord_trail_t[m_r0] if m_use_ring else (float(trail_times[0]) if has_t_times else -1.0)
			var prev_tp: Vector2 = mid_screen + (m_p0 - mid_world) * px
			var prev_sm: Vector2 = prev_tp
			var m_stride: int = 1 if (not crowded and px >= 6.0) else (3 if salvos_in_view > 120 else 2)
			var m_thin_ribbon: bool = (crowded or px < 6.0)
			var last_age_frac: float = clampf(1.0 - (now_t - m_t0) / trail_life, 0.0, 1.0) if m_t0 >= 0.0 else (1.0 / float(t_count + 1))
			if t_count > 1:
				var ti: int = mini(t_count - 1, m_stride)
				while true:
					var m_ri: int = m_base + ((m_hd - t_count + ti + m_ord_cap) % m_ord_cap)
					var m_ti_t: float = store.ord_trail_t[m_ri] if m_use_ring else (float(trail_times[ti]) if has_t_times else -1.0)
					var age_frac: float = clampf(1.0 - (now_t - m_ti_t) / trail_life, 0.0, 1.0) if m_ti_t >= 0.0 else (float(ti) / float(t_count))
					var seg_fade: float = age_frac * age_frac
					var m_pi: Vector2 = store.ord_trail_pos[m_ri] if m_use_ring else Vector2(trail[ti])
					var cur_tp: Vector2 = mid_screen + (m_pi - mid_world) * px
					if seg_fade > 0.02 and (view.has_point(prev_tp) or view.has_point(cur_tp)):
						if not m_thin_ribbon:
							_append_ribbon_seg(prev_tp, cur_tp, msl_halo_hw, Color(trail_base_col, 0.19 * seg_fade))
						_append_ribbon_seg(prev_tp, cur_tp, msl_core_hw, Color(minf(1.0, trail_base_col.r + 0.25), minf(1.0, trail_base_col.g + 0.25), minf(1.0, trail_base_col.b + 0.20), minf(1.0, 0.64 * seg_fade)))
					if m_powered or age_frac > 0.08:
						var curl_amp: float = (1.0 - age_frac) * clampf(2.0 + px * 0.065, 1.6, 5.4)
						var cur_sm: Vector2 = cur_tp + missile_perp * (sin(float(ti) * 1.45 + m_seed) * curl_amp)
						if seg_fade > 0.02 and (view.has_point(prev_sm) or view.has_point(cur_sm)):
							var sm_a: float = (0.38 if m_powered else 0.24) * seg_fade
							if not m_thin_ribbon:
								_append_ribbon_seg(prev_sm, cur_sm, msl_smoke_outer_hw, Color(0.86, 0.90, 0.92, sm_a * 0.42))
							_append_ribbon_seg(prev_sm, cur_sm, msl_smoke_core_hw, Color(0.86, 0.90, 0.92, sm_a))
						prev_sm = cur_sm
					prev_tp = cur_tp
					last_age_frac = age_frac
					if ti >= t_count - 1:
						break
					ti = mini(t_count - 1, ti + m_stride)
			var head_fade: float = 1.0 if m_powered else (last_age_frac * last_age_frac)
			if head_fade > 0.02:
				_append_ribbon_seg(prev_tp, ms, msl_halo_hw, Color(trail_base_col, 0.24 * head_fade))
				_append_ribbon_seg(prev_tp, ms, msl_core_hw, Color(minf(1.0, trail_base_col.r + 0.25), minf(1.0, trail_base_col.g + 0.25), minf(1.0, trail_base_col.b + 0.20), minf(1.0, 0.82 * head_fade)))
			if m_powered:
				_append_ribbon_seg(prev_sm, ms - missile_dir * (missile_len * 0.45), msl_smoke_core_hw, Color(0.92, 0.95, 0.97, 0.44))
		var launch_age: float = maxf(0.0, now_t - float(m.get("launch_time", 0.0)))
		if m_powered and launch_age < 2.6 and (px >= 1.2 or (bool(m.get("pod_wave", false)) and px >= 0.45)):
			_draw_missile_launch_eruption(m, ms, missile_dir, mid_world, mid_screen, px, launch_age, col)
		if px >= 2.2 and t_count > 0 and _trail_smoke_puffs < MAX_TRAIL_SMOKE_PUFFS and (not heavy_crowd or int(m["n"]) >= 12):
			var puff_step: int = maxi(1, int(t_count / (3 if heavy_crowd else 5)))
			for pi in range(0, t_count, puff_step):
				if _trail_smoke_puffs >= MAX_TRAIL_SMOKE_PUFFS:
					break
				var p_ri: int = m_base + ((m_hd - t_count + pi + m_ord_cap) % m_ord_cap)
				var p_ti_t: float = store.ord_trail_t[p_ri] if m_use_ring else (float(trail_times[pi]) if has_t_times else -1.0)
				var p_age: float = clampf(1.0 - (now_t - p_ti_t) / trail_life, 0.0, 1.0) if p_ti_t >= 0.0 else (float(pi + 1) / float(t_count + 1))
				if not m_powered and p_age <= 0.12:
					continue
				var p_fade: float = p_age * p_age
				if p_fade <= 0.01:
					continue
				var p_pw: Vector2 = store.ord_trail_pos[p_ri] if m_use_ring else Vector2(trail[pi])
				var pt_s: Vector2 = mid_screen + (p_pw - mid_world) * px
				var puff_r: float = clampf((1.28 - p_age * 0.65) * (2.2 + px * 0.06), 2.0, 11.5)
				if use_realistic_missiles:
					var p_seed: float = float(int(m["id"]) * 11 + pi * 5) * 0.63
					g.titanic_vfx_layer.add_smoke_puff(pt_s, puff_r * 1.45, p_seed, Color(0.84, 0.88, 0.92, (0.34 if m_powered else 0.22) * p_fade), clampf(1.0 - p_age * 0.72, 0.14, 0.92), p_seed, 0.25 * p_fade)
					_trail_smoke_puffs += 1
				else:
					g.draw_circle(pt_s, puff_r, Color(0.84, 0.88, 0.92, (0.16 if m_powered else 0.10) * p_fade))
		if use_ordnance_sprites:
			var is_probe_m: bool = bool(m.get("probe", false))
			var salvo_n: int = int(m["n"])
			var cluster_n: int = 1
			if not is_probe_m and salvo_n > 2:
				if salvo_n <= 12:
					cluster_n = 3
				elif salvo_n <= 36:
					cluster_n = 5
				else:
					cluster_n = 7
			if px < 1.8:
				cluster_n = 1
			elif extreme_crowd:
				cluster_n = mini(cluster_n, 3)
			var m_ang: float = missile_dir.angle()
			var r_len: float = clampf(12.0 + px * 0.22, 12.0, 34.0)
			var r_w: float = clampf(4.6 + px * 0.08, 4.6, 13.0)
			var m_hdr: float = 1.35 if msl_bloom else 1.08
			var m_var: float = 2.0 if is_probe_m else 0.0
			var m_kind: String = "probe" if is_probe_m else "antiship"
			var m_kind_idx: int = OrdnanceSpriteLibraryType.KIND_PROBE if is_probe_m else OrdnanceSpriteLibraryType.KIND_ANTISHIP
			var m_atlas_w: float = maxf(2.5, (r_len * 1.15) / OrdnanceSpriteLibraryType.kind_aspect(m_kind_idx))
			var spread_lat: float = clampf(3.2 + px * 0.08, 3.2, 11.0)
			var spread_back: float = clampf(3.6 + px * 0.09, 3.6, 12.5)
			for ci in range(cluster_n):
				var sub_off := Vector2.ZERO
				if ci > 0:
					var rank: int = (ci + 1) / 2
					var side_s: float = 1.0 if (ci % 2 == 1) else -1.0
					sub_off = missile_perp * (side_s * float(rank) * spread_lat) - missile_dir * (float(rank) * spread_back)
				var sub_pos: Vector2 = ms + sub_off
				if use_ordnance_atlas:
					g.titanic_vfx_layer.add_ordnance(sub_pos, m_ang, r_len * 1.15, m_atlas_w, col, m_kind_idx, m_powered, now_t + float(int(m["id"]) + ci) * 0.37, m_hdr)
				elif OrdnanceSpriteLibraryType.draw_missile(g, m_kind, sub_pos, m_ang, r_len * 1.15, col, m_powered, now_t + float(int(m["id"]) + ci) * 0.37):
					if use_realistic_missiles and m_powered:
						g.titanic_vfx_layer.add_salvo_glow(sub_pos - missile_dir * (r_len * 0.46), r_len * 0.50, Color(col.r, col.g, col.b, 0.18))
				elif use_realistic_missiles:
					g.titanic_vfx_layer.add_missile_body(sub_pos, m_ang, r_len, r_w, col, m_powered, now_t + float(int(m["id"]) + ci) * 0.37, m_var, m_hdr)
		else:
			if m_powered and px >= 2.0:
				var motor_pt: Vector2 = ms - missile_dir * (missile_len * 0.48)
				var flame_r: float = clampf(missile_w * 1.15, 1.8, 4.6)
				g.draw_circle(motor_pt, flame_r * 1.45, Color(1.0, 0.62, 0.22, 0.14))
				g.draw_circle(motor_pt, flame_r * 0.78, Color(1.0, 0.94, 0.76, 0.74))
			if g.titanic_vfx_layer != null and bool(g.titanic_vfx_layer.visible) and m_powered:
				g.titanic_vfx_layer.add_salvo_glow(ms, missile_len * 0.78, Color(col.r, col.g, col.b, 0.16))
			if hostile_msl:
				var e_w: float = missile_w * 1.25
				var v0: Vector2 = ms + missile_dir * (missile_len * 1.1)
				var v1: Vector2 = ms - missile_dir * (missile_len * 0.65) + missile_perp * e_w
				var v2: Vector2 = ms - missile_dir * (missile_len * 0.25)
				var v3: Vector2 = ms - missile_dir * (missile_len * 0.65) - missile_perp * e_w
				_append_quad_tri(v0, v1, v2, v3, col)
				var ocol: Color = Color(1.0, 0.92, 0.45, 0.95) if d <= 28.0 else Color(1.0, 0.72, 0.55, 0.65)
				msl_outline_pts.append(v0)
				msl_outline_pts.append(v1)
				msl_outline_cols.append(ocol)
				msl_outline_pts.append(v1)
				msl_outline_pts.append(v2)
				msl_outline_cols.append(ocol)
				msl_outline_pts.append(v2)
				msl_outline_pts.append(v3)
				msl_outline_cols.append(ocol)
				msl_outline_pts.append(v3)
				msl_outline_pts.append(v0)
				msl_outline_cols.append(ocol)
			else:
				var f0: Vector2 = ms + missile_dir * missile_len
				var f1: Vector2 = ms - missile_dir * (missile_len * 0.55) + missile_perp * missile_w
				var f2: Vector2 = ms - missile_dir * (missile_len * 0.35)
				var f3: Vector2 = ms - missile_dir * (missile_len * 0.55) - missile_perp * missile_w
				_append_quad_tri(f0, f1, f2, f3, col)
		var eta: float = d / m_speed
		var mt_t: String = MissileTypesType.short_tag(str(m.get("missile_type", "standard")))
		var m_pfx: String = (mt_t + " ") if mt_t != "" else ""
		var ltag: String = m_pfx + ("LINK " if bool(m.get("linked", false)) else ("RV " if (int(m.get("link_id", 0)) > 0 and not bool(m.get("link_merged", false))) else ""))
		if bool(m.get("linked", false)) and not crowded and px >= 3.0:
			var link_ring_col: Color = Color(1.0, 0.42, 0.3, 0.9) if hostile_msl else Color(0.5, 0.94, 1.0, 0.85)
			g.draw_arc(ms, 7.5, 0.0, TAU, 16, link_ring_col, 1.5)
		# Build 255: Inbound hostile salvo TTI countdown, projected terminal leaker badge, and threat vector line.
		var is_sel_or_hover: bool = (int(m["id"]) == sel_id or ms.distance_to(hover_pt) <= 14.0)
		var tgt_is_sel: bool = (str(tgt.get("id", "")) == sel_ship)
		var leak_tag: String = ""
		var leak_n: int = 0
		var lbl_col: Color = col
		if hostile_msl and not tgt.is_empty() and bool(tgt.get("alive", false)) and (d <= 56.0 or is_sel_or_hover or tgt_is_sel):
			var m_id_k: int = int(m["id"])
			var cm_kills_est: float = float(frame_cm_kills.get(m_id_k, 0.0)) if use_frame_cm_map else float(g.countermissile_ops._cm_in_flight_kills(m_id_k))
			var rem_m: float = maxf(0.0, float(m["n"]) - cm_kills_est)
			var rem_key: int = roundi(rem_m)
			var proj_leakers: float = 0.0
			var lc_hit: bool = false
			if _leaker_cache.has(m_id_k):
				var lc_e: Dictionary = _leaker_cache[m_id_k]
				if int(lc_e.get("n", -1)) == int(m["n"]) and int(lc_e.get("cm", -1)) == rem_key and absf(now_t - float(lc_e.get("t", -99.0))) < 0.25:
					proj_leakers = float(lc_e.get("val", 0.0))
					lc_hit = true
			if not lc_hit:
				proj_leakers = float(g.countermissile_ops._terminal_leakers(m, tgt, rem_m))
				_leaker_cache[m_id_k] = {"n": int(m["n"]), "cm": rem_key, "t": now_t, "val": proj_leakers}
			leak_n = roundi(proj_leakers)
			if leak_n >= 4:
				leak_tag = " [~%d LEAK]" % leak_n
				lbl_col = Color(1.0, 0.36, 0.32, 0.96)
			elif leak_n >= 1:
				leak_tag = " [~%d LEAK]" % leak_n
				lbl_col = Color(1.0, 0.80, 0.34, 0.95)
			else:
				leak_tag = " [OK]"
				lbl_col = Color(0.52, 0.94, 0.78, 0.90)
			if not show_salvo_tel and (d <= 36.0 or tgt_is_sel or is_sel_or_hover):
				var tgt_s: Vector2 = mid_screen + (Vector2(tgt["pos"]) - mid_world) * px
				var vec_a: float = 0.34 if (leak_n >= 1 and eta <= 10.0) else 0.16
				_msl_threat_pts.append(ms)
				_msl_threat_pts.append(tgt_s)
				_msl_threat_cols.append(Color(lbl_col.r, lbl_col.g, lbl_col.b, vec_a))
			if leak_n >= 1 and eta <= 6.0:
				var pulse_r: float = 8.5 + 3.0 * sin(float(g.game_time) * 9.0)
				g.draw_arc(ms, pulse_r, 0.0, TAU, 16, Color(lbl_col.r, lbl_col.g, lbl_col.b, 0.85), 1.6)
		# Build 284/288: Live Salvo Telemetry — dashed lead-intercept flight path, burn-out tick, and T-Xs intercept reticle.
		# In Clean mode (show_salvo_tel == false), show strictly for the currently selected or hovered salvo.
		if (show_salvo_tel or is_sel_or_hover) and not tgt.is_empty() and bool(tgt.get("alive", false)) and not bool(m.get("lost", false)):
			var shooter_is_sel: bool = str((m["shooter"] as Dictionary).get("id", "")) == sel_ship
			var draw_tel_path: bool = is_sel_or_hover or (show_salvo_tel and (tel_paths_drawn < 24 or tgt_is_sel) and (tgt_is_sel or (not heavy_crowd and shooter_is_sel) or (hostile_msl and ((leak_n >= 1 or d <= 28.0) if heavy_crowd else d <= 64.0)) or (not crowded and bool(m.get("linked", false)))))
			if draw_tel_path:
				tel_paths_drawn += 1
				var tgt_vel_w: Vector2 = Vector2(tgt.get("vel", Vector2.ZERO))
				var lead_t: float = clampf(eta, 0.0, 25.0)
				var intercept_w: Vector2 = Vector2(tgt["pos"]) + tgt_vel_w * lead_t
				var intercept_s: Vector2 = mid_screen + (intercept_w - mid_world) * px
				var tel_col: Color = lbl_col if hostile_msl else Color(0.45, 0.92, 1.0, 0.85)
				var tel_a: float = 0.56 if is_sel_or_hover else (0.38 if (hostile_msl and leak_n >= 1) else 0.24)
				var tel_seg: PackedVector2Array = VectorVfxType.clip_segment_to_rect(ms, intercept_s, view)
				if tel_seg.size() >= 2:
					g.draw_dashed_line(tel_seg[0], tel_seg[1], Color(tel_col.r, tel_col.g, tel_col.b, tel_a), 1.35 if is_sel_or_hover else 1.05, 6.0, false)
				var pwr_rem_bo: float = float(m.get("powered_seconds_remaining", 0.0))
				if m_powered and not bool(m.get("drive_exhausted", false)) and pwr_rem_bo > 0.0 and eta > pwr_rem_bo:
					var bo_frac: float = clampf(pwr_rem_bo / maxf(0.01, eta), 0.05, 0.95)
					var bo_s: Vector2 = ms.lerp(intercept_s, bo_frac)
					if view.has_point(bo_s):
						var bo_dir: Vector2 = (intercept_s - ms).normalized() if ms.distance_squared_to(intercept_s) > 1.0 else missile_dir
						var bo_perp := Vector2(-bo_dir.y, bo_dir.x)
						var bo_col := Color(1.0, 0.76, 0.26, 0.85)
						g.draw_line(bo_s - bo_perp * 5.0, bo_s + bo_perp * 5.0, bo_col, 1.6, true)
						if is_sel_or_hover:
							g.draw_string(font, bo_s + Vector2(6.0, -4.0), "BO", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, bo_col)
				if view.has_point(intercept_s) and ms.distance_to(intercept_s) >= 18.0:
					var ret_r: float = 4.5 if is_sel_or_hover else 3.2
					var ret_c := Color(tel_col.r, tel_col.g, tel_col.b, minf(0.92, tel_a + 0.35))
					g.draw_polyline(PackedVector2Array([intercept_s + Vector2(0.0, -ret_r), intercept_s + Vector2(ret_r, 0.0), intercept_s + Vector2(0.0, ret_r), intercept_s + Vector2(-ret_r, 0.0), intercept_s + Vector2(0.0, -ret_r)]), ret_c, 1.25)
					if is_sel_or_hover or (hostile_msl and eta <= 18.0 and (tgt_is_sel or leak_n >= 1)):
						g.draw_string(font, intercept_s + Vector2(7.0, 4.0), "T-%.0fs" % eta, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, ret_c)
		if is_sel_or_hover:
			var pwr_tag: String = " · BURN-OUT" if bool(m.get("drive_exhausted", false)) else (" · COAST" if not m_powered else " · PWR %.0fs" % float(m.get("powered_seconds_remaining", 0.0)))
			msl_labels.append([ms + Vector2(8, -6), "%s#%d  ×%d  %d hexes  %.0fs%s%s" % [ltag, int(m["id"]), int(m["n"]), int(round(d)), eta, pwr_tag, leak_tag], lbl_col, 100000.0])
		elif hostile_msl and (d <= 56.0 or tgt_is_sel):
			var h_prio: float = (10000.0 if (tgt_is_sel or leak_n >= 1) else 2000.0) + float(int(m["n"])) * 5.0 - d
			msl_labels.append([ms + Vector2(8, -6), "%s×%d · %.0fs%s" % [ltag, int(m["n"]), eta, leak_tag], lbl_col, h_prio])
		elif not crowded or bool(m.get("linked", false)) or tgt_is_sel or str((m["shooter"] as Dictionary).get("id", "")) == sel_ship:
			var f_prio: float = (500.0 if bool(m.get("linked", false)) else 0.0) + float(int(m["n"])) * 2.0 - d
			msl_labels.append([ms + Vector2(8, -6), "%s×%d" % [ltag, int(m["n"])], col, f_prio])

	# Build 301 / Build 423: Render lingering wakes from flat ring buffers (or legacy arrays).
	for fm_item in (g.fading_missile_trails as Array):
		var fm: Dictionary = fm_item
		var fm_slot: int = int(fm.get("_tr_slot", -1)) if store != null else -1
		var fm_use_ring: bool = (store != null and fm_slot >= 0)
		var f_pts: Array = [] if fm_use_ring else (fm.get("trail", []) as Array)
		var f_ts: Array = [] if fm_use_ring else (fm.get("trail_times", []) as Array)
		var fm_cap: int = store.MSL_TRAIL_CAP if store != null else 24
		var fc: int = store.ord_trail_count[fm_slot] if fm_use_ring else f_pts.size()
		var fm_base: int = fm_slot * fm_cap if fm_use_ring else 0
		var fm_hd: int = store.ord_trail_head[fm_slot] if fm_use_ring else 0
		if fc < 2 or (not fm_use_ring and f_ts.size() != fc):
			continue
		var is_cm_f: bool = bool(fm.get("is_cm", false))
		var f_base_col: Color = (Color(1.0, 0.72, 0.42) if bool(fm.get("hostile", false)) else Color(0.55, 0.96, 1.0)) if is_cm_f else (host_trail_col if bool(fm.get("hostile", false)) else frnd_trail_col)
		var f_alpha_m: float = 0.72 if is_cm_f else 1.0
		var f_pow: bool = bool(fm.get("powered", true))
		var f_seed: float = float(int(fm.get("id", 0))) * 1.13
		var f_life: float = 2.4 if is_cm_f else trail_life
		var f_p0: Vector2 = store.ord_trail_pos[fm_base + ((fm_hd - fc + fm_cap) % fm_cap)] if fm_use_ring else Vector2(f_pts[0])
		var f_prev: Vector2 = mid_screen + (f_p0 - mid_world) * px
		var f_prev_sm: Vector2 = f_prev
		for fi in range(1, fc):
			var f_ri: int = fm_base + ((fm_hd - fc + fi + fm_cap) % fm_cap)
			var f_t_i: float = store.ord_trail_t[f_ri] if fm_use_ring else float(f_ts[fi])
			var f_pi: Vector2 = store.ord_trail_pos[f_ri] if fm_use_ring else Vector2(f_pts[fi])
			var f_cur: Vector2 = mid_screen + (f_pi - mid_world) * px
			var f_age: float = clampf(1.0 - (now_t - f_t_i) / f_life, 0.0, 1.0)
			if f_age <= 0.06:
				f_prev = f_cur
				f_prev_sm = f_cur
				continue
			if view.has_point(f_prev) or view.has_point(f_cur):
				var f_fade: float = f_age * f_age * f_alpha_m
				var f_seg: Vector2 = f_cur - f_prev
				var f_perp: Vector2 = Vector2(-f_seg.y, f_seg.x).normalized() if f_seg.length_squared() > 0.01 else Vector2.UP
				_append_ribbon_seg(f_prev, f_cur, msl_core_hw, Color(f_base_col, 0.44 * f_fade))
				var f_curl: float = (1.0 - f_age) * clampf(2.0 + px * 0.065, 1.6, 5.4)
				var f_sm: Vector2 = f_cur + f_perp * (sin(float(fi) * 1.45 + f_seed) * f_curl)
				var f_sm_a: float = (0.30 if f_pow else 0.18) * f_fade
				_append_ribbon_seg(f_prev_sm, f_sm, msl_smoke_outer_hw, Color(0.84, 0.88, 0.92, f_sm_a * 0.42))
				_append_ribbon_seg(f_prev_sm, f_sm, msl_smoke_core_hw, Color(0.84, 0.88, 0.92, f_sm_a))
				f_prev_sm = f_sm
			else:
				f_prev_sm = f_cur
			f_prev = f_cur
	if _ribbon_icnt > 0:
		_ribbon_pts.resize(_ribbon_vtx)
		_ribbon_cols.resize(_ribbon_vtx)
		_ribbon_idx.resize(_ribbon_icnt)
		RenderingServer.canvas_item_add_triangle_array(g.get_canvas_item(), _ribbon_idx, _ribbon_pts, _ribbon_cols)
		_ribbon_vcap = _ribbon_pts.size()
	if not _msl_threat_pts.is_empty():
		g.draw_multiline_colors(_msl_threat_pts, _msl_threat_cols, 1.1)
	if not tri_idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(g.get_canvas_item(), tri_idx, tri_pts, tri_cols)
	if not msl_outline_pts.is_empty():
		g.draw_multiline_colors(msl_outline_pts, msl_outline_cols, 1.2)
	if msl_labels.size() > label_cap:
		msl_labels.sort_custom(func(a: Array, b: Array) -> bool: return float(a[3]) > float(b[3]))
	var drawn_labels: int = 0
	for lbl_item in msl_labels:
		var lbl_arr: Array = lbl_item
		if drawn_labels >= label_cap and float(lbl_arr[3]) < 99999.0:
			break
		drawn_labels += 1
		g.draw_string(font, lbl_arr[0] as Vector2, str(lbl_arr[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, lbl_arr[2] as Color)

	var l_groups: Dictionary = g.link_groups
	for lid_k in l_groups.keys():
		var lgrp: Dictionary = l_groups[lid_k]
		if bool(lgrp.get("merged", false)) or str(lgrp.get("side", "friendly")) == "hostile":
			continue
		var rv_s: Vector2 = mid_screen + (Vector2(lgrp["rv"]) - mid_world) * px
		if view.has_point(rv_s):
			g.draw_arc(rv_s, 10.0, 0.0, TAU, 24, Color(0.5, 0.94, 1.0, 0.65), 1.5)
			g.draw_string(font, rv_s + Vector2(12, 4), "RV #%d" % int(lid_k), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.5, 0.94, 1.0, 0.85))
	if prof_on:
		var prof_t2: int = Time.get_ticks_usec()
		var pd2: Dictionary = g.perf_profile_draw
		pd2["cms_missiles_trails"] = int(pd2.get("cms_missiles_trails", 0)) + (prof_t2 - prof_t0)
		prof_t0 = prof_t2
	var neon_beams_active: bool = g.vector_vfx != null and g.vector_vfx.neon_canvas != null and bool(g.vector_vfx.neon_canvas.visible)
	var fallback_beam_pts := PackedVector2Array()
	var fallback_beam_cols := PackedColorArray()
	for fx_b in (g.beam_effects as Array):
		var effect: Dictionary = fx_b
		var from_ship: Dictionary = effect["from"]
		var to_ship: Dictionary = effect["to"]
		var a: Vector2 = mid_screen + (Vector2(from_ship["pos"]) - mid_world) * px
		var b: Vector2 = mid_screen + (Vector2(to_ship["pos"]) - mid_world) * px
		if not view.intersects(Rect2(a, Vector2.ZERO).expand(b)):
			continue
		var shooter_half: float = float(g._ship_screen_half_length(from_ship, px))
		a = Vector2(g._muzzle_screen(from_ship, Vector2(to_ship["pos"]), a, float(from_ship["facing"]), shooter_half, int(g._ship_tons(from_ship))))
		if not neon_beams_active:
			var alpha: float = 1.0 - float(effect["age"]) / float(effect["duration"])
			var is_graser: bool = bool(effect.get("graser", false))
			var is_et: bool = bool(effect.get("energy_torpedo", false))
			var is_gl: bool = bool(effect.get("grav_lance", false))
			var beam_col: Color = Color(0.95, 0.35, 1.0, alpha) if is_et else (Color(0.65, 0.98, 1.0, alpha) if is_gl else (Color(1.0, 0.86, 0.35, alpha) if is_graser else Color(0.3, 0.85, 1.0, alpha)))
			for beam_index in range(mini(5, int(effect["count"]))):
				var offset := Vector2(0, float(beam_index - 2) * 2.0)
				fallback_beam_pts.append(a + offset)
				fallback_beam_pts.append(b + offset)
				fallback_beam_cols.append(beam_col)
		if not bool(g._is_hostile(from_ship)) or bool(g._detected_ship(from_ship)):
			g._draw_muzzle_flash(a, float(effect["age"]), shooter_half)
		if not bool(g._is_hostile(to_ship)) or bool(g._detected_ship(to_ship)):
			_draw_beam_impact_scorch(b, a, float(effect["age"]), float(effect["duration"]), bool(effect.get("graser", false)), bool(effect.get("energy_torpedo", false)), bool(effect.get("grav_lance", false)), int(effect.get("count", 1)), px)
	if not fallback_beam_pts.is_empty():
		g.draw_multiline_colors(fallback_beam_pts, fallback_beam_cols, 2.4)
	_draw_laser_head_detonations(mid_world, mid_screen, px, view)
	g._draw_explosions(mid_world, mid_screen, px)
	g._draw_ew_bursts_pods_and_debris(mid_world, mid_screen, px, view, font)
	if g.pod_ops != null:
		g.pod_ops.draw_pods(g)
	if g.lac_ops != null:
		g.lac_ops.draw_lacs(g)
	if g.vector_vfx != null:
		g.vector_vfx.draw_wreck_chunks(g, mid_world, mid_screen, px, view, font)
		g.vector_vfx.draw_impact_puffs(g, mid_world, mid_screen, px, view)

	if prof_on:
		var prof_t3: int = Time.get_ticks_usec()
		var pd3: Dictionary = g.perf_profile_draw
		pd3["beams_fx_pods_lacs"] = int(pd3.get("beams_fx_pods_lacs", 0)) + (prof_t3 - prof_t0)
		prof_t0 = prof_t3
	var frame_lbls: Array = g._frame_ship_labels
	var friendlies_arr: Array = g.friendlies
	var hostiles_arr: Array = g.hostiles
	# Build 384/385: Update 0-100 log zoom meter, 3-tier LOD with hysteresis, and hybrid formation clusters when zoomed out.
	_zoom_meter_val = TacticalLodClusterType.zoom_to_meter(float(g.zoom), float(g.ZOOM_MIN), float(g.ZOOM_MAX))
	_lod_tier = TacticalLodClusterType.resolve_lod_tier_from_meter(_zoom_meter_val, _lod_tier)
	var now_lod_ms: int = Time.get_ticks_msec()
	var lod_dt: float = clampf(float(now_lod_ms - _lod_last_ms) / 1000.0, 0.0, 0.1) if _lod_last_ms > 0 else 0.016
	_lod_last_ms = now_lod_ms
	var fade_step: float = lod_dt / TacticalLodClusterType.LOD_CROSSFADE_S
	var tgt_ovl: float = 1.0 if TacticalLodClusterType.show_ship_overlays(_zoom_meter_val) else 0.0
	var tgt_icon: float = 1.0 if _lod_tier == TacticalLodClusterType.TIER_ICONS else 0.0
	var tgt_cl: float = 1.0 if _lod_tier >= TacticalLodClusterType.TIER_CLUSTERS else 0.0
	_lod_ovl_alpha = move_toward(_lod_ovl_alpha, tgt_ovl, fade_step)
	_lod_icon_alpha = move_toward(_lod_icon_alpha, tgt_icon, fade_step)
	_lod_cluster_alpha = move_toward(_lod_cluster_alpha, tgt_cl, fade_step)
	if not is_equal_approx(_lod_ovl_alpha, tgt_ovl) or not is_equal_approx(_lod_icon_alpha, tgt_icon) or not is_equal_approx(_lod_cluster_alpha, tgt_cl):
		g.queue_redraw()
	# Build 422 / Build 424: Hoist per-frame invariants & O(1) launch-group set BEFORE clustering & ship loops.
	_f_fleet_cnt = fleet_arr.size()
	if _f_fleet_cnt != _ship_vis_fleet_cnt or _ship_vis_cache.size() > 256:
		_ship_vis_cache.clear()
		_ship_static_cache.clear()
		_ship_vis_fleet_cnt = _f_fleet_cnt
	_f_lg_set.clear()
	for lg_id_v in lg:
		_f_lg_set[str(lg_id_v)] = true
	_f_active_fr = g._active_friendly()
	_f_ship_mode = GameSettingsType.ship_render_mode()
	_f_use_cad = (_f_ship_mode == "cad")
	_f_use_sprite = GameSettingsType.uses_sprite_assets()
	_f_pal = CicThemeType.active_palette()
	_f_is_frontier = (_f_pal == "frontier")
	_f_fac_f = str(g._side_faction(false))
	_f_fac_h = str(g._side_faction(true))
	_f_show_ovl = TacticalLodClusterType.show_ship_overlays(_zoom_meter_val)
	_f_ship_scale = float(g._ship_scale(float(g.last_px)))
	_f_sel_ship = sel_ship
	_f_hover_pt = Vector2(g.map_hover)
	_f_game_time = cur_gt
	_f_state = cur_state
	_f_is_3d_active = (g.vector_vfx != null and g.vector_vfx.is_3d_ships_active())
	_f_titanic_vis = (g.titanic_vfx_layer != null and bool(g.titanic_vfx_layer.visible))
	_f_ship_sprite_vis = (g.vector_vfx != null and g.vector_vfx.ship_sprite_layer != null and bool(g.vector_vfx.ship_sprite_layer.visible))
	_frame_clusters = []
	_hovered_cluster = {}
	var clustered_ids: Dictionary = {}
	if _lod_tier >= TacticalLodClusterType.TIER_ICONS and _zoom_meter_val < TacticalLodClusterType.TIGHT_OVERLAP_MAX_METER and cur_state != "place":
		var can_reuse_cl: bool = (
			cur_state == "exec"
			and (now_real_ms - _cl_cache_ms < 100)
			and _lod_tier == _cl_cache_tier
			and sel_ship == _cl_cache_sel
			and lg.size() == _cl_cache_lg_sz
			and absf(px - _cl_cache_px) < 0.02
			and mid_world.distance_squared_to(_cl_cache_mid_world) < 0.25
			and not _cl_cache_ids.is_empty()
		)
		if can_reuse_cl:
			_frame_clusters = _cl_cache_clusters
			clustered_ids = _cl_cache_ids
			for cl_rv in _frame_clusters:
				var cl_r: Dictionary = cl_rv as Dictionary
				cl_r["screen_pos"] = mid_screen + (Vector2(cl_r["world_pos"]) - mid_world) * px
		else:
			var cl_entries: Array = []
			var cgroups_c: Dictionary = g.control_groups
			var gleads_c: Dictionary = g.group_leads
			var gnames_c: Dictionary = g.group_names
			for s_fc in friendlies_arr:
				var sf_c: Dictionary = s_fc
				if not bool(sf_c.get("alive", false)):
					continue
				var sid_c: String = str(sf_c["id"])
				var sc_c: Vector2 = Vector2(screen[sid_c])
				if not view.has_point(sc_c):
					continue
				var gnum_c: int = ControlGroupsType.group_of(cgroups_c, sid_c)
				var si_fc: int = int(sf_c.get("_soa_i", -1)) if store != null else -1
				var tons_c: int = int(store.ship_tons[si_fc]) if (si_fc >= 0 and si_fc < store.ship_count) else int(g._ship_tons(sf_c))
				var hf_c: float = clampf(float(g._health_fraction(sf_c)), 0.0, 1.0)
				cl_entries.append({
					"id": sid_c,
					"name": str(sf_c.get("name", "Ship")),
					"is_hostile": false,
					"faction": _f_fac_f,
					"class_code": TacticalLodClusterType.class_code_for_ship(sf_c, tons_c),
					"tons": tons_c,
					"hull_frac": hf_c,
					"facing": float(sf_c.get("facing", 0.0)),
					"screen_pos": sc_c,
					"world_pos": Vector2(sf_c.get("pos", Vector2.ZERO)),
					"group_num": gnum_c,
					"group_name": ControlGroupsType.fleet_label(gnames_c, gnum_c) if gnum_c > 0 else "",
					"is_lead": gnum_c > 0 and str(gleads_c.get(gnum_c, "")) == sid_c,
					"is_station": bool(sf_c.get("is_station", false)),
					"is_selected": sel_ship == sid_c,
					"in_launch_group": _f_lg_set.has(sid_c),
					"detected_coarse": false,
					"color": _fast_ship_color(sf_c, sid_c),
				})
			for e_hc in hostiles_arr:
				var eh_c: Dictionary = e_hc
				if not bool(eh_c.get("alive", false)):
					continue
				var eid_c: String = str(eh_c["id"])
				if not bool(det_cache.get(eid_c, false)):
					continue
				var esc_c: Vector2 = Vector2(screen[eid_c])
				if not view.has_point(esc_c):
					continue
				var si_hc: int = int(eh_c.get("_soa_i", -1)) if store != null else -1
				var etons_c: int = int(store.ship_tons[si_hc]) if (si_hc >= 0 and si_hc < store.ship_count) else int(g._ship_tons(eh_c))
				var ehf_c: float = clampf(float(g._health_fraction(eh_c)), 0.0, 1.0)
				var id_st: int = int(g._id_stage(eh_c))
				var is_coarse: bool = id_st < int(g.ID_CLASSED)
				var einfo_cl: Dictionary = enemy_intel_map.get(eid_c, {}) as Dictionary
				var e_disp_w: Vector2 = Vector2(einfo_cl["pos"]) if (bool(einfo_cl.get("held", false)) and float(einfo_cl.get("lag", 0.0)) >= 1.0) else Vector2(eh_c.get("pos", Vector2.ZERO))
				cl_entries.append({
					"id": eid_c,
					"name": str(g._shown_name(eh_c)),
					"is_hostile": true,
					"faction": _f_fac_h,
					"class_code": TacticalLodClusterType.class_code_for_ship(eh_c, etons_c),
					"tons": etons_c,
					"hull_frac": ehf_c,
					"facing": float(eh_c.get("facing", 0.0)),
					"screen_pos": esc_c,
					"world_pos": e_disp_w,
					"group_num": 0,
					"group_name": "",
					"is_lead": false,
					"is_station": bool(eh_c.get("is_station", false)),
					"is_selected": sel_ship == eid_c,
					"in_launch_group": false,
					"detected_coarse": is_coarse,
					"color": _fast_ship_color(eh_c, eid_c),
				})
			var cl_res: Dictionary = TacticalLodClusterType.build_clusters(cl_entries, _zoom_meter_val, _lod_tier)
			_frame_clusters = cl_res["clusters"] as Array
			clustered_ids = cl_res["clustered_ids"] as Dictionary
			_cl_cache_ms = now_real_ms
			_cl_cache_tier = _lod_tier
			_cl_cache_sel = sel_ship
			_cl_cache_lg_sz = lg.size()
			_cl_cache_px = px
			_cl_cache_mid_world = mid_world
			_cl_cache_clusters = _frame_clusters
			_cl_cache_ids = clustered_ids
		if not _frame_clusters.is_empty():
			_hovered_cluster = TacticalLodClusterType.cluster_at_point(_frame_clusters, _f_hover_pt)
	for s_fr in friendlies_arr:
		var sf: Dictionary = s_fr
		var sf_id: String = str(sf["id"])
		if clustered_ids.has(sf_id):
			continue
		if view.has_point(Vector2(screen[sf_id])):
			_draw_ship(sf, Vector2(screen[sf_id]), _fast_ship_color(sf, sf_id), font, false)
	for e_hs in hostiles_arr:
		var e: Dictionary = e_hs
		var e_id: String = str(e["id"])
		if clustered_ids.has(e_id):
			continue
		if bool(det_cache.get(e_id, false)) and view.has_point(Vector2(screen[e_id])):
			var einfo2: Dictionary = enemy_intel_map.get(e_id, {})
			var e_lag: float = float(einfo2.get("lag", 0.0)) if bool(einfo2.get("held", false)) else 0.0
			var e_face: float = float(einfo2.get("facing", float(e["facing"]))) if e_lag >= 1.0 else NAN
			_draw_ship(e, Vector2(screen[e_id]), _fast_ship_color(e, e_id), font, true, e_lag, e_face)
		elif int(g.contact_manager.quality("friendly", e_id)) == ContactManagerType.Quality.LOST:
			var e_destroyed_turn: int = int(e.get("destroyed_turn", -1))
			if not bool(e.get("alive", false)) and not bool(g._is_hulk(e)) and e_destroyed_turn > 0 and int(g.turn) >= e_destroyed_turn + 2:
				continue
			var g_info: Dictionary = g.contact_manager.ghost_decay_info("friendly", e_id, float(g.game_time))
			if not bool(g_info.get("active", false)) or bool(g_info.get("stale", false)):
				continue
			var g_alpha: float = clampf(float(g_info.get("alpha", 0.5)), 0.14, 1.0)
			var g_age_s: int = int(round(float(g_info.get("age_s", 0.0))))
			var g_unc_hx: float = float(g_info.get("uncertainty_hx", 0.0))
			var last_w: Vector2 = Vector2(g_info.get("last_pos", e["pos"]))
			var est_w: Vector2 = Vector2(g_info.get("est_pos", e["pos"]))
			var g_vel: Vector2 = Vector2(g_info.get("vel", Vector2.ZERO))
			var last_screen: Vector2 = mid_screen + (last_w - mid_world) * px
			var lost_screen: Vector2 = mid_screen + (est_w - mid_world) * px
			var uncertainty: float = maxf(10.0, g_unc_hx * px)
			var ghost_col: Color = Color(1.0, 0.56, 0.34, 0.78 * g_alpha)
			# Last-known anchor X + dashed dead-reckoning drift vector
			if last_screen.distance_to(lost_screen) >= 6.0:
				var drift_seg: PackedVector2Array = VectorVfxType.clip_segment_to_rect(last_screen, lost_screen, view)
				if drift_seg.size() >= 2:
					g.draw_dashed_line(drift_seg[0], drift_seg[1], Color(1.0, 0.58, 0.34, 0.45 * g_alpha), 1.4, 5.0, false)
				if view.has_point(last_screen):
					var xr: float = 4.0
					g.draw_line(last_screen + Vector2(-xr, -xr), last_screen + Vector2(xr, xr), Color(1.0, 0.58, 0.34, 0.52 * g_alpha), 1.2)
					g.draw_line(last_screen + Vector2(-xr, xr), last_screen + Vector2(xr, -xr), Color(1.0, 0.58, 0.34, 0.52 * g_alpha), 1.2)
			# Fading segmented uncertainty perimeter
			if VectorVfxType.circle_perimeter_intersects_rect(lost_screen, uncertainty, view):
				var seg_n: int = 24
				var step_a: float = TAU / float(seg_n)
				var arc_col: Color = Color(1.0, 0.52, 0.32, 0.42 * g_alpha)
				for si in range(0, seg_n, 2):
					var a0: float = float(si) * step_a
					g.draw_arc(lost_screen, uncertainty, a0, a0 + step_a * 0.75, 4, arc_col, 1.8)
			# Fading ghost diamond marker + velocity heading tick + age/uncertainty tag
			if view.has_point(lost_screen):
				var dr: float = 6.0
				var g_poly: PackedVector2Array = PackedVector2Array([
					lost_screen + Vector2(0.0, -dr),
					lost_screen + Vector2(dr, 0.0),
					lost_screen + Vector2(0.0, dr),
					lost_screen + Vector2(-dr, 0.0),
					lost_screen + Vector2(0.0, -dr),
				])
				g.draw_polyline(g_poly, ghost_col, 1.5)
				if g_vel.length() > 0.05:
					var g_dir: Vector2 = g_vel.normalized()
					g.draw_line(lost_screen + g_dir * dr, lost_screen + g_dir * (dr + 10.0), ghost_col, 1.3)
				var los_hid: bool = (not active.is_empty()) and is_los_blocked(Vector2(active["pos"]), est_w)
				var lost_lbl: String = "GHOST: %s (-%ds · ±%d hx)%s" % [g._shown_name(e), g_age_s, roundi(g_unc_hx), " [LOS SHADOW]" if los_hid else ""]
				var g_bw: float = _cached_str_width(font, lost_lbl, 11) + 10.0
				frame_lbls.append({
					"id": "ghost:" + e_id,
					"kind": "ghost",
					"anchor": lost_screen,
					"ring": 10.0,
					"pos": lost_screen + Vector2(10.0, -10.0),
					"alt_x": lost_screen.x - g_bw - 10.0,
					"text": lost_lbl,
					"w": g_bw,
					"h": 16.0,
					"font_size": 11,
					"color": Color(1.0, 0.70, 0.44, 0.90 * g_alpha),
					"priority": 55,
					"droppable": false,
				})
	# Build 384: Paint hybrid formation & contact cluster badges
	var hov_cl_id: String = str(_hovered_cluster.get("id", ""))
	for cl_v in _frame_clusters:
		var cl: Dictionary = cl_v as Dictionary
		_draw_cluster_badge(cl, font, frame_lbls, str(cl.get("id", "")) == hov_cl_id)
	if not _drift_pts.is_empty():
		g.draw_multiline_colors(_drift_pts, _drift_cols, 1.3)
	if prof_on:
		var prof_t4: int = Time.get_ticks_usec()
		var pd4: Dictionary = g.perf_profile_draw
		pd4["ships_lod_3d_submit"] = int(pd4.get("ships_lod_3d_submit", 0)) + (prof_t4 - prof_t0)
		prof_t0 = prof_t4
	_deferred_labels.clear()
	_deferred_placed.clear()
	_deferred_font = font
	_deferred_px = px
	_deferred_map_h = map_h
	var use_deferred_lbl: bool = g.vector_vfx != null and g.vector_vfx.label_overlay_canvas != null and bool(g.vector_vfx.label_overlay_canvas.visible)
	if not frame_lbls.is_empty():
		var in_exec_large: bool = (cur_state == "exec") and (fleet_arr.size() >= 32)
		if in_exec_large and frame_lbls.size() > MAX_EXEC_LABELS_LARGE:
			frame_lbls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("priority", 0)) > int(b.get("priority", 0)))
			frame_lbls.resize(MAX_EXEC_LABELS_LARGE)
		var l_key: String = "%d|%d|%d|%d|%s|%d" % [frame_lbls.size(), roundi(px * 10.0), roundi(mid_world.x), roundi(mid_world.y), sel_ship, 1 if in_exec_large else 0]
		var can_reuse_lbl: bool = in_exec_large and (l_key == _lbl_cache_key) and (now_real_ms - _lbl_cache_ms < 100) and (not _lbl_cache_placed.is_empty())
		if can_reuse_lbl:
			_deferred_labels = _lbl_cache_items
			_deferred_placed = _lbl_cache_placed
		else:
			var safe_left: float = 12.0
			if g != null and g.roster_frame != null and g.roster_frame.visible:
				safe_left = g.roster_frame.position.x + g.roster_frame.size.x + (96.0 if GameSettingsType.show_zoom_meter() else 12.0)
			var safe_right: float = g_size.x - 12.0
			if g != null and g.card_frame != null and g.card_frame.visible:
				safe_right = minf(safe_right, g.card_frame.position.x - 10.0)
			var safe_bounds := Rect2(safe_left, 44.0, maxf(160.0, safe_right - safe_left), maxf(120.0, map_h - 56.0))
			var placed_lbls: Dictionary = MapOverlayConfigType.layout_non_overlapping_labels(frame_lbls, 4.0, 10, safe_bounds)
			_deferred_labels = frame_lbls.duplicate()
			_deferred_placed = placed_lbls
			_lbl_cache_ms = now_real_ms
			_lbl_cache_key = l_key
			_lbl_cache_mid_world = mid_world
			_lbl_cache_mid_screen = mid_screen
			_lbl_cache_px = px
			_lbl_cache_items = _deferred_labels
			_lbl_cache_placed = _deferred_placed
		if not use_deferred_lbl:
			_paint_ship_labels(g, _deferred_labels, _deferred_placed, font, px)
			if not _hovered_cluster.is_empty():
				_paint_cluster_hover_card(g, _hovered_cluster, font)
	if not use_deferred_lbl and GameSettingsType.show_zoom_meter():
		_paint_zoom_meter(g, font, map_h)
	if prof_on:
		var prof_t5: int = Time.get_ticks_usec()
		var pd5: Dictionary = g.perf_profile_draw
		pd5["labels_layout"] = int(pd5.get("labels_layout", 0)) + (prof_t5 - prof_t0)
		prof_t0 = prof_t5
	var use_gpu_sw: bool = g.titanic_vfx_layer != null and bool(g.titanic_vfx_layer.visible)
	for fx_sh in (g.shimmer_effects as Array):
		var fx: Dictionary = fx_sh
		var hit_ship: Dictionary = fx["ship"]
		if not bool(hit_ship["alive"]) or (bool(g._is_hostile(hit_ship)) and (not bool(g._detected_ship(hit_ship)) or int(g._id_stage(hit_ship)) == int(g.ID_NONE))):
			continue
		var hit_screen: Vector2 = Vector2(screen[str(hit_ship["id"])])
		if not view.has_point(hit_screen):
			continue
		var sh_side: String = str(fx["side"])
		var sh_t: float = clampf(float(fx["age"]) / float(fx["duration"]), 0.0, 1.0)
		var sh_str: float = float(fx["strength"])
		var sh_hl: float = float(g._ship_screen_half_length(hit_ship, px))
		if use_gpu_sw:
			var flank_mode: float = 0.0
			if sh_side == "port":
				flank_mode = -1.0
			elif sh_side == "starboard":
				flank_mode = 1.0
			var sw_col := Color(0.32, 0.88, 1.0, 0.92)
			var lost_map_v: Variant = hit_ship.get("sidewall_lost", {})
			if typeof(lost_map_v) == TYPE_DICTIONARY and sh_side != "wedge":
				var sw_lost: float = float((lost_map_v as Dictionary).get(sh_side, 0.0))
				if sw_lost >= 0.55:
					sw_col = Color(1.0, 0.34, 0.24, 0.94)
				elif sw_lost >= 0.25:
					sw_col = Color(1.0, 0.72, 0.24, 0.94)
			var sw_hdr: float = 2.0 if (g.vector_vfx != null and bool(g.vector_vfx.bloom_enabled)) else 1.2
			g.titanic_vfx_layer.add_sidewall_ripple(hit_screen, float(hit_ship["facing"]), sh_hl, sw_col, sh_t, sh_str, flank_mode, sw_hdr)
		else:
			g._draw_shimmer(sh_side, int(g._ship_tons(hit_ship)), hit_screen, float(hit_ship["facing"]), sh_hl, sh_t, sh_str)
	if g.vector_vfx == null or g.vector_vfx.neon_canvas == null:
		g.light_show_ops._draw_light_show(mid_world, mid_screen, px)
	g.boarding_ops._draw_boarding(mid_world, mid_screen, px, font)
	if g.mutiny_ops != null:
		g.mutiny_ops.draw_mutiny_overlays(mid_world, mid_screen, px, font)
	if g.scenario_editor != null:
		g.scenario_editor.draw_editor(mid_world, mid_screen, px, font)
	if g.scenario_rt != null:
		g.scenario_rt.draw_objectives_hud(font)

	var forms: Dictionary = g.formations
	if bool(g.map_overlay.layer_enabled("formation_guides")):
		for fid_f in forms.keys():
			var f_dict: Dictionary = forms[fid_f]
			if bool(g._is_hostile(g._ship(str(f_dict.get("lead_id", ""))))):
				continue
			var centre: Vector2 = mid_screen + (Vector2((f_dict["anchor"] as Dictionary)["pos"]) - mid_world) * px
			g.draw_line(centre + Vector2(-5, 0), centre + Vector2(5, 0), Color(0.6, 0.85, 1.0, 0.5), 1.0)
			g.draw_line(centre + Vector2(0, -5), centre + Vector2(0, 5), Color(0.6, 0.85, 1.0, 0.5), 1.0)
	if not forms.is_empty():
		for s_st in friendlies_arr:
			var ss: Dictionary = s_st
			var station: Variant = g._formation_station(ss)
			if station == null or not bool(ss["alive"]):
				continue
			var on_station: bool = bool(ss.get("formation_settled", false))
			if not bool(g.map_overlay.show_formation_station(on_station)):
				continue
			var st_vec: Vector2 = Vector2(station)
			var station_screen: Vector2 = mid_screen + (st_vec - mid_world) * px
			var ring_color: Color = Color(0.6, 0.85, 1.0, 0.35) if on_station else Color(1.0, 0.72, 0.2, 0.7)
			g.draw_arc(station_screen, 5.0, 0.0, TAU, 16, ring_color, 1.0 if on_station else 1.5)
			if Vector2(ss["pos"]).distance_to(st_vec) > 1.5:
				g.draw_line(Vector2(screen[str(ss["id"])]), station_screen, Color(ring_color.r, ring_color.g, ring_color.b, 0.3), 1.0)

	for e_esc in hostiles_arr:
		var ee: Dictionary = e_esc
		var ward_key: String = str(ee.get("ai_escort_of", ""))
		if ward_key != "" and bool(ee["alive"]) and screen.has(ward_key) and bool(g._detected_ship(ee)) and bool(g._detected_ship(g._ship(ward_key))):
			_draw_dotted_link(Vector2(screen[str(ee["id"])]), Vector2(screen[ward_key]), Color(1.0, 0.55, 0.35, 0.55))

	# Build 277: Cyan-emerald screening tether between friendly escorts and their assigned consort.
	for f_esc in friendlies_arr:
		var fe: Dictionary = f_esc
		if not bool(fe.get("alive", false)) or str(fe.get("standing_order", "none")) != "screen":
			continue
		var f_ward: Dictionary = g._escort_partner(fe)
		if f_ward.is_empty() or not bool(f_ward.get("alive", false)):
			continue
		var fe_id: String = str(fe.get("id", ""))
		var fw_id: String = str(f_ward.get("id", ""))
		if screen.has(fe_id) and screen.has(fw_id):
			var p_esc: Vector2 = Vector2(screen[fe_id])
			var p_ward: Vector2 = Vector2(screen[fw_id])
			_draw_dotted_link(p_esc, p_ward, Color(0.32, 0.94, 0.80, 0.62))
			var mid_s: Vector2 = (p_esc + p_ward) * 0.5
			g.draw_string(font, mid_s + Vector2(-12.0, -4.0), "SCRN", HORIZONTAL_ALIGNMENT_CENTER, 24.0, 9, Color(0.45, 0.98, 0.86, 0.82))

	var aim: Dictionary = g._target_of(active) if not active.is_empty() else {}
	if not aim.is_empty() and bool(g._detected_ship(aim)) and bool(g._is_hostile(aim)):
		var tc: Vector2 = Vector2(screen[str(aim["id"])])
		var tgt_r: float = maxf(18.0, float(g._ship_screen_half_length(aim, px)) + 8.0)
		var t_arm: float = clampf(tgt_r * 0.38, 6.0, 14.0)
		var t_col := Color(1.0, 0.34, 0.28, 0.92)
		var t_glow := Color(1.0, 0.30, 0.24, 0.26)
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var corner := tc + Vector2(sx * tgt_r, sy * tgt_r)
				var h_end := corner - Vector2(sx * t_arm, 0.0)
				var v_end := corner - Vector2(0.0, sy * t_arm)
				g.draw_line(corner, h_end, t_glow, 4.2, true)
				g.draw_line(corner, v_end, t_glow, 4.2, true)
				g.draw_line(corner, h_end, t_col, 1.8, true)
				g.draw_line(corner, v_end, t_col, 1.8, true)
		# Build 326 (Pass D): AIM: DRV / AIM: WPN reticle tag when active ship targets a specific subsystem
		var aim_raw: String = str(active.get("aim_mode", active.get("target_part", ""))).to_lower()
		var aim_tag: String = ""
		if aim_raw in ["drive", "drv", "impellers"]:
			aim_tag = "AIM: DRV"
		elif aim_raw in ["weapons", "wpn", "broadside"]:
			aim_tag = "AIM: WPN"
		if aim_tag != "":
			var at_w: float = font.get_string_size(aim_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 10.0
			var at_r := Rect2(tc.x + tgt_r + 4.0, tc.y - tgt_r - 2.0, at_w, 14.0)
			g.draw_rect(at_r, Color(0.14, 0.05, 0.04, 0.90), true)
			g.draw_rect(at_r, t_col, false, 1.0)
			g.draw_string(font, Vector2(at_r.position.x + 5.0, at_r.end.y - 3.5), aim_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.82, 0.56, 0.98))

	# Build 401 / Build 421: Capped, viewport-culled outlined floating damage text
	var fl_arr: Array = g.flash as Array
	var fl_start: int = maxi(0, fl_arr.size() - MAX_FLASH_TEXTS)
	for fl_i in range(fl_start, fl_arr.size()):
		var fl: Dictionary = fl_arr[fl_i]
		var fl_age: float = float(fl["age"])
		var jitter_x: float = sin(float(fl_i) * 2.399) * 18.0
		var fs: Vector2 = mid_screen + (Vector2(fl["pos"]) - mid_world) * px + Vector2(jitter_x - 10.0, -20.0 - 18.0 * fl_age)
		if not view.has_point(fs):
			continue
		var fl_txt: String = str(fl["text"])
		var fl_up: String = fl_txt.to_upper()
		var base_sz: int = 16
		var fl_col := Color(1.0, 0.44, 0.34)
		if fl_up.find("KILL") >= 0 or fl_up.find("CRIT") >= 0 or fl_up.find("BREACH") >= 0 or fl_up.find("MAG") >= 0 or fl_up.find("DESTR") >= 0:
			base_sz = 20
			fl_col = Color(1.0, 0.84, 0.28) if fl_up.find("MAG") >= 0 else Color(1.0, 0.28, 0.24)
		elif fl_up.find("SIDE") >= 0 or fl_up.find("GLANC") >= 0 or fl_up.find("SHIELD") >= 0 or fl_up.find("BLOCK") >= 0:
			base_sz = 13
			fl_col = Color(0.60, 0.90, 1.0)
		var pop_s: float = lerpf(1.35, 1.0, clampf(fl_age / 0.16, 0.0, 1.0))
		var draw_sz: int = maxi(11, roundi(float(base_sz) * pop_s))
		var fl_alpha: float = clampf(1.0 - fl_age / 2.5, 0.0, 1.0)
		var sh_col := Color(0.01, 0.02, 0.04, fl_alpha * 0.92)
		g.draw_string_outline(font, fs, fl_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, draw_sz, 2, sh_col)
		g.draw_string(font, fs, fl_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, draw_sz, Color(fl_col.r, fl_col.g, fl_col.b, fl_alpha))
	# Build 401 (Packet 08): Subtle cyan-white RCS attitude puffs (px >= 6.0)
	if px >= 6.0 and not _rcs_puffs.is_empty():
		for pf_v in _rcs_puffs:
			var pf: Dictionary = pf_v as Dictionary
			var psc: Vector2 = mid_screen + (Vector2(pf["pos"]) - mid_world) * px
			if not view.has_point(psc):
				continue
			var pt: float = clampf(float(pf["age"]) / maxf(0.05, float(pf["life"])), 0.0, 1.0)
			var pr_px: float = lerpf(1.6, 5.0, pt) * clampf(px / 14.0, 0.7, 1.6)
			g.draw_circle(psc, pr_px, Color(0.72, 0.94, 1.0, (1.0 - pt) * 0.42))
	# Build 401 (Packet 08): 0.35s expanding reticle ripples on right-click move/waypoint/target orders
	if not _order_ripples.is_empty():
		for rip_v in _order_ripples:
			var rip: Dictionary = rip_v as Dictionary
			var rsc: Vector2 = mid_screen + (Vector2(rip["pos"]) - mid_world) * px
			var rt: float = clampf(float(rip["age"]) / maxf(0.05, float(rip["dur"])), 0.0, 1.0)
			var rc: Color = rip["col"] as Color
			var ra: float = (1.0 - rt) * rc.a
			var r_rad: float = lerpf(6.0, 34.0, 1.0 - pow(1.0 - rt, 2.2))
			g.draw_arc(rsc, r_rad, 0.0, TAU, 32, Color(rc.r, rc.g, rc.b, ra), maxf(1.0, 2.2 * (1.0 - rt * 0.5)), true)
			var br_in: float = lerpf(18.0, 5.0, rt)
			var br_out: float = br_in + 6.0
			for bi in range(4):
				var ba: float = float(bi) * PI * 0.5 + PI * 0.25
				var bd := Vector2.from_angle(ba)
				g.draw_line(rsc + bd * br_in, rsc + bd * br_out, Color(rc.r, rc.g, rc.b, ra), 1.6, true)

	if GameSettingsType.chatter_callouts_enabled() and g.bridge_chatter != null and not (g.bridge_chatter.active_callouts as Array).is_empty():
		_draw_bridge_callouts(mid_world, mid_screen, px, view, font)
	if bool(g.box_active):
		_draw_marquee_box(mid_world, mid_screen, px, font)

	if bool(g.map_overlay.show_firing_arcs(is_aiming_now, peek_rings)) and not ringed.is_empty() and (not bool(g._is_hostile(ringed)) or bool(g._detected_ship(ringed))):
		_draw_arcs(ringed, Vector2(screen[str(ringed["id"])]), px, Color(g._ship_color(ringed)))
	if show_ship_ovl:
		var wedge_view: Rect2 = view.grow(48.0)
		for s_w in fleet_arr:
			var sw: Dictionary = s_w
			if not bool(sw.get("alive", false)):
				continue
			var sw_id: String = str(sw["id"])
			var sw_sc: Vector2 = Vector2(screen[sw_id])
			if wedge_view.has_point(sw_sc) and (not bool(g._is_hostile(sw)) or bool(det_cache.get(sw_id, false))):
				_draw_wedge(sw, sw_sc)
	if cur_state == "plan" and bool(active.get("alive", false)) and not ringed.is_empty() and not bool(g._is_hostile(ringed)):
		var helm_s: Dictionary = g._helm_ship()
		if not helm_s.is_empty() and helm_s.has("pos"):
			_draw_wheel(mid_screen + (Vector2(helm_s["pos"]) - mid_world) * px, font)
	var tl_hover: bool = g.timeline_strip != null and bool(g.timeline_strip.visible) and (g.timeline_strip.get_global_rect() as Rect2).has_point(g.get_global_mouse_position())
	if cur_state == "plan" and bool(g._any_alive(friendlies_arr)) and bool(g.map_overlay.show_ghost_paths(tl_hover)):
		_draw_ghosts(mid_world, mid_screen, px, font)

	var p_draw_ms: float = lerpf(float(g.perf_draw_ms), float(Time.get_ticks_usec() - draw_start_us) / 1000.0, 0.15)
	g.perf_draw_ms = p_draw_ms
	if bool(g.map_overlay.layer_enabled("perf_readout")):
		var s_spd: float = float(g.sim_speed)
		var spd_tag: String = "   %s" % str(g.speed_label(s_spd)) if not is_equal_approx(s_spd, 1.0) else ""
		var view_tag: String = "   [%s]" % MapOverlayConfigType.label_for(str(g.map_overlay.preset))
		var p_sim_ms: float = float(g.perf_sim_ms)
		var p_pred_ms: float = float(g.perf_predict_ms)
		var perf_text: String = "Build %s%s%s   %d fps   sim %.1f ms   draw %.1f ms   preview %.1f ms   %d ships" % [str(g.BUILD_LABEL), view_tag, spd_tag, Engine.get_frames_per_second(), p_sim_ms, p_draw_ms, p_pred_ms, (g._living(fleet_arr) as Array).size()]
		var perf_color: Color = Color(0.62, 0.72, 0.8, 0.8) if p_sim_ms < 10.0 and p_draw_ms < 12.0 and Engine.get_frames_per_second() >= 30 else Color(1.0, 0.72, 0.2, 0.9)
		g.draw_string(font, Vector2(g_size.x - 590.0, map_h - 8.0), perf_text, HORIZONTAL_ALIGNMENT_RIGHT, 580.0, 11, perf_color)
	if g.vector_vfx != null and g.vector_vfx.ship_sprite_layer != null:
		g.vector_vfx.ship_sprite_layer.commit_frame()
	if g.vector_vfx != null and g.vector_vfx.ship_3d_layer != null:
		g.vector_vfx.ship_3d_layer.commit_frame()
	if g.vector_vfx != null and not bool(g.replay_mode):
		g.vector_vfx.sync_gpu_vfx(g.titanic_vfx_layer, mid_world, mid_screen, px, map_h, view)
	if g.titanic_vfx_layer != null:
		g.titanic_vfx_layer.commit_frame()
	if g.vector_vfx != null:
		g.vector_vfx.sync_overlay(mid_world, mid_screen, px, map_h)
	if (cur_state == "plan" or cur_state == "pause") and not bool(g.replay_mode):
		_draw_pause_framing(g_size, map_h, font, cur_state)
	if prof_on:
		var prof_t6: int = Time.get_ticks_usec()
		var pd6: Dictionary = g.perf_profile_draw
		pd6["overlays_and_commit"] = int(pd6.get("overlays_and_commit", 0)) + (prof_t6 - prof_t0)
		pd6["draw_total_us"] = int(pd6.get("draw_total_us", 0)) + (prof_t6 - draw_start_us)


# Build 367: Unmistakable Pause UX Framing — amber viewport border, corner L-brackets, subtle edge vignette, and status pill.
func _draw_pause_framing(g_size: Vector2, map_h: float, font: Font, cur_state: String) -> void:
	if map_h < 120.0 or g_size.x < 300.0:
		return
	var pal: Dictionary = CicThemeType.palette_def()
	var c_amb: Color = pal.get("accent_secondary", Color(1.0, 0.72, 0.2))
	var is_mid_pause: bool = (cur_state == "pause")
	var pulse: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.0045) if is_mid_pause else 0.35
	var hdr_h: float = 36.0
	if g.tactical_header != null and bool(g.tactical_header.visible) and float(g.tactical_header.size.y) > 10.0:
		hdr_h = float(g.tactical_header.position.y) + float(g.tactical_header.size.y)
	var top_y: float = hdr_h + 1.0
	var bot_y: float = maxf(top_y + 40.0, map_h - 2.0)
	var left_x: float = 2.0
	var right_x: float = g_size.x - 2.0
	var frame_rect := Rect2(left_x, top_y, right_x - left_x, bot_y - top_y)

	# Subtle amber edge vignette strips
	var vig_a: float = lerpf(0.055, 0.10, pulse) if is_mid_pause else 0.045
	var vig_col := Color(c_amb.r, c_amb.g, c_amb.b, vig_a)
	var vw: float = 14.0
	g.draw_rect(Rect2(left_x, top_y, frame_rect.size.x, vw), vig_col, true)
	g.draw_rect(Rect2(left_x, bot_y - vw, frame_rect.size.x, vw), vig_col, true)
	g.draw_rect(Rect2(left_x, top_y + vw, vw, maxf(0.0, frame_rect.size.y - vw * 2.0)), vig_col, true)
	g.draw_rect(Rect2(right_x - vw, top_y + vw, vw, maxf(0.0, frame_rect.size.y - vw * 2.0)), vig_col, true)

	# Crisp 2px tactical amber viewport border
	var border_a: float = lerpf(0.68, 0.90, pulse) if is_mid_pause else 0.62
	g.draw_rect(frame_rect, Color(c_amb.r, c_amb.g, c_amb.b, border_a), false, 2.0)

	# Milspec corner L-brackets
	var arm: float = 18.0
	var brk_col := Color(c_amb.r, c_amb.g, c_amb.b, 0.94 if is_mid_pause else 0.85)
	var brk_w: float = 2.5
	g.draw_line(Vector2(left_x, top_y), Vector2(left_x + arm, top_y), brk_col, brk_w)
	g.draw_line(Vector2(left_x, top_y), Vector2(left_x, top_y + arm), brk_col, brk_w)
	g.draw_line(Vector2(right_x, top_y), Vector2(right_x - arm, top_y), brk_col, brk_w)
	g.draw_line(Vector2(right_x, top_y), Vector2(right_x, top_y + arm), brk_col, brk_w)
	g.draw_line(Vector2(left_x, bot_y), Vector2(left_x + arm, bot_y), brk_col, brk_w)
	g.draw_line(Vector2(left_x, bot_y), Vector2(left_x, bot_y - arm), brk_col, brk_w)
	g.draw_line(Vector2(right_x, bot_y), Vector2(right_x - arm, bot_y), brk_col, brk_w)
	g.draw_line(Vector2(right_x, bot_y), Vector2(right_x, bot_y - arm), brk_col, brk_w)

	# Top-center compact status pill (anchored cleanly below readout_strip so it never overlaps)
	var commit_key: String = GameSettingsType.hotkey_label("commit_turn")
	var is_cont: bool = GameSettingsType.is_continuous_mode()
	var pill_txt: String = ""
	if is_mid_pause:
		var pr: String = str(g.pause_reason).strip_edges()
		if pr == "":
			pr = "MID-CYCLE HOLD"
		elif pr.length() > 36:
			pr = pr.substr(0, 35) + "…"
		pill_txt = "❚❚ PAUSED · %s · REACTIONS ON · [%s] RESUME" % [pr.to_upper(), commit_key]
	elif is_cont:
		var pr_c: String = str(g.pause_reason).strip_edges()
		if pr_c != "":
			if pr_c.length() > 38:
				pr_c = pr_c.substr(0, 37) + "…"
			pill_txt = "❚❚ PAUSED · %s (ISSUE ORDERS)  ·  [%s] RESUME" % [pr_c.to_upper(), commit_key]
		else:
			pill_txt = "❚❚ PAUSED · CONTINUOUS ORDERS  ·  [%s] PLAY" % [commit_key]
	else:
		var cyc: int = maxi(1, int(g.turn))
		pill_txt = "❚❚ PAUSED · PLANNING CYCLE %02d  ·  [%s] COMMIT" % [cyc, commit_key]
	var fsize: int = 12
	var txt_sz: Vector2 = font.get_string_size(pill_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
	var pill_w: float = clampf(txt_sz.x + 28.0, 220.0, g_size.x - 40.0)
	var pill_h: float = 24.0
	var pill_x: float = (g_size.x - pill_w) * 0.5
	var pill_y: float = top_y + 8.0
	if g.estimate_strip != null and bool(g.estimate_strip.visible) and float(g.estimate_strip.size.y) > 4.0:
		pill_y = maxf(pill_y, float(g.estimate_strip.position.y) + float(g.estimate_strip.size.y) + 6.0)
	var pill_rect := Rect2(pill_x, pill_y, pill_w, pill_h)
	g.draw_rect(pill_rect, Color(0.05, 0.06, 0.09, 0.86), true)
	g.draw_rect(pill_rect, Color(c_amb.r, c_amb.g, c_amb.b, 0.82 if is_mid_pause else 0.65), false, 1.5)
	g.draw_string(font, Vector2(pill_x, pill_y + 16.0), pill_txt, HORIZONTAL_ALIGNMENT_CENTER, pill_w, fsize, c_amb)


# Build 284 / Build 384: Deferred top-layer CIC ship labels & hovered cluster composition card.
func draw_deferred_ship_labels(canvas: CanvasItem) -> void:
	if _deferred_font == null:
		return
	if not _deferred_labels.is_empty():
		_paint_ship_labels(canvas, _deferred_labels, _deferred_placed, _deferred_font, _deferred_px)
	if not _hovered_cluster.is_empty():
		_paint_cluster_hover_card(canvas, _hovered_cluster, _deferred_font)
	if GameSettingsType.show_zoom_meter():
		_paint_zoom_meter(canvas, _deferred_font, _deferred_map_h)


func _paint_ship_labels(canvas: CanvasItem, frame_lbls: Array, placed_lbls: Dictionary, font: Font, px: float) -> void:
	var is_frontier_lbl: bool = CicThemeType.active_palette() == "frontier"
	for lbl_raw in frame_lbls:
		var litem: Dictionary = lbl_raw
		var lid: String = str(litem["id"])
		if not placed_lbls.has(lid):
			continue
		var lpos: Vector2 = Vector2(placed_lbls[lid])
		var ltxt: String = str(litem["text"])
		var lfsize: int = int(litem["font_size"])
		var lcol: Color = litem["color"] as Color
		var lkind: String = str(litem.get("kind", "ship"))
		var box_w: float = float(litem.get("w", 80.0))
		var box_h: float = float(litem.get("h", 16.0))
		var box_rect := Rect2(lpos.x, lpos.y - box_h + 3.0, box_w, box_h)
		var anc: Vector2 = Vector2(litem.get("anchor", lpos))
		var anc_r: float = float(litem.get("ring", 14.0))
		if lkind == "ship":
			if is_frontier_lbl:
				var is_host_l: bool = bool(litem.get("is_hostile", false))
				var is_sel_l: bool = bool(litem.get("selected", false))
				var is_hulk_l: bool = bool(litem.get("is_hulk", false))
				var pill_bg: Color = Color(0.06, 0.06, 0.07, 0.80) if is_hulk_l else (Color(0.11, 0.03, 0.04, 0.88) if is_host_l else Color(0.035, 0.086, 0.110, 0.88))
				var pill_bdr: Color = Color(lcol.r, lcol.g, lcol.b, 0.52) if is_hulk_l else (Color(0.94, 0.29, 0.26, 0.90) if is_host_l else (Color(0.56, 0.96, 0.94, 0.96) if is_sel_l else Color(0.43, 0.89, 0.84, 0.72)))
				var txt_col: Color = lcol if is_hulk_l else (Color(1.0, 0.62, 0.57, 0.98) if is_host_l else (Color(0.95, 0.99, 0.99, 1.0) if is_sel_l else Color(0.88, 0.96, 0.96, 0.95)))
				var flipped_left: bool = (box_rect.position.x + box_rect.size.x * 0.5) < anc.x
				var box_edge_pt := Vector2(box_rect.end.x if flipped_left else box_rect.position.x, box_rect.position.y + box_rect.size.y * 0.5)
				if anc.distance_to(box_edge_pt) > anc_r + 4.0 and anc.distance_to(box_edge_pt) < 200.0:
					var to_box: Vector2 = (box_edge_pt - anc).normalized()
					var stem_start: Vector2 = anc + to_box * (anc_r * 0.72)
					var knee := Vector2(box_edge_pt.x + (8.0 if flipped_left else -8.0), box_edge_pt.y)
					var stem_col := Color(pill_bdr.r, pill_bdr.g, pill_bdr.b, 0.62)
					canvas.draw_line(stem_start, knee, stem_col, 1.0, true)
					canvas.draw_line(knee, box_edge_pt, stem_col, 1.0, true)
					canvas.draw_circle(stem_start, 1.8, pill_bdr)
				canvas.draw_rect(box_rect, pill_bg)
				canvas.draw_rect(box_rect, pill_bdr, false, 1.15 if is_sel_l else 1.0)
				canvas.draw_string(font, Vector2(box_rect.position.x + 6.0, lpos.y), ltxt, HORIZONTAL_ALIGNMENT_LEFT, -1, lfsize, txt_col)
				if is_sel_l and not is_host_l and not is_hulk_l and px >= 8.5:
					var hp_pct: int = int(litem.get("hull_pct", 100))
					var sw_pos := Vector2(anc.x + anc_r + 10.0, anc.y + anc_r * 0.72 + 12.0)
					var sw_rect := Rect2(sw_pos.x, sw_pos.y - 12.0, 92.0, 20.0)
					var sw_start := anc + Vector2(anc_r * 0.5, anc_r * 0.55)
					canvas.draw_line(sw_start, Vector2(sw_rect.position.x - 6.0, sw_rect.position.y + 10.0), Color(0.56, 0.94, 0.90, 0.62), 1.0, true)
					canvas.draw_line(Vector2(sw_rect.position.x - 6.0, sw_rect.position.y + 10.0), Vector2(sw_rect.position.x, sw_rect.position.y + 10.0), Color(0.56, 0.94, 0.90, 0.62), 1.0, true)
					canvas.draw_circle(sw_start, 1.8, Color(0.56, 0.94, 0.90, 0.92))
					canvas.draw_rect(sw_rect, Color(0.03, 0.07, 0.09, 0.86))
					canvas.draw_rect(sw_rect, Color(0.45, 0.78, 0.76, 0.78), false, 1.0)
					canvas.draw_string(font, Vector2(sw_rect.position.x + 5.0, sw_rect.position.y + 10.0), "HULL %d%%" % hp_pct, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.88, 0.96, 0.95, 0.95))
					canvas.draw_rect(Rect2(sw_rect.position.x + 5.0, sw_rect.position.y + 14.0, 82.0, 3.0), Color(0.12, 0.22, 0.24, 0.90))
					var hp_col: Color = Color(0.44, 0.92, 0.86, 0.95) if hp_pct >= 55 else (Color(0.95, 0.72, 0.24, 0.95) if hp_pct >= 25 else Color(0.95, 0.34, 0.28, 0.95))
					canvas.draw_rect(Rect2(sw_rect.position.x + 5.0, sw_rect.position.y + 14.0, 82.0 * clampf(float(hp_pct) / 100.0, 0.0, 1.0), 3.0), hp_col)
			else:
				canvas.draw_string(font, lpos, ltxt, HORIZONTAL_ALIGNMENT_LEFT, -1, lfsize, lcol)
		elif lkind == "station":
			var st_bdr := Color(lcol.r, lcol.g, lcol.b, 0.52)
			var st_center := box_rect.position + box_rect.size * 0.5
			if anc.distance_to(st_center) > anc_r + 22.0 and anc.distance_to(st_center) < 180.0:
				var st_dir: Vector2 = (st_center - anc).normalized()
				canvas.draw_line(anc + st_dir * (anc_r * 0.85), st_center - st_dir * (box_h * 0.55), Color(st_bdr.r, st_bdr.g, st_bdr.b, 0.45), 1.0, true)
			canvas.draw_rect(box_rect, Color(0.016, 0.042, 0.066, 0.86), true)
			canvas.draw_rect(box_rect, st_bdr, false, 1.0)
			canvas.draw_string(font, Vector2(box_rect.position.x + 6.0, lpos.y - 1.0), ltxt, HORIZONTAL_ALIGNMENT_LEFT, -1, lfsize, lcol)
		else:
			var tag_bg_a: float = 0.72 if lkind == "terrain" else 0.80
			var tag_bdr_a: float = 0.24 if lkind == "terrain" else 0.36
			canvas.draw_rect(box_rect, Color(0.014, 0.036, 0.056, tag_bg_a), true)
			canvas.draw_rect(box_rect, Color(lcol.r, lcol.g, lcol.b, tag_bdr_a), false, 1.0)
			canvas.draw_string(font, Vector2(box_rect.position.x + 5.0, lpos.y - 1.0), ltxt, HORIZONTAL_ALIGNMENT_LEFT, -1, lfsize, lcol)


func _draw_probes_clustered(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	var probes_arr: Array = g.probes as Array
	if probes_arr.is_empty():
		return
	var collapse_active: bool = (px < 10.5)
	var cluster_candidates: Array = []
	var solo_probes: Array = []
	var hover_pt: Vector2 = Vector2(g.map_hover)
	var cur_t: float = float(g.game_time)
	for pr_raw in probes_arr:
		var pr: Dictionary = pr_raw as Dictionary
		var is_friendly: bool = (str(pr.get("side", "")) == "friendly")
		var is_sat: bool = (str(pr.get("kind", "probe")) == "sat")
		var is_alert: bool = bool(pr.get("fouled", false)) or float(pr.get("spoofed_until", -1.0)) > cur_t or str(pr.get("hacked_by", "")) != "" or bool(pr.get("pulse_queued", false))
		var pw: Vector2 = Vector2(pr.get("pos", Vector2.ZERO))
		if not pw.is_finite() or not is_finite(px) or px <= 0.0:
			continue
		var sp: Vector2 = mid_screen + (pw - mid_world) * px
		if collapse_active and is_friendly and is_sat and not is_alert:
			cluster_candidates.append({"pr": pr, "sp": sp})
		else:
			solo_probes.append(pr)
	# Cluster friendly orbital buoys within 120px screen radius (Mockup 1 "5 BUOYS" pill)
	var used: PackedInt32Array = PackedInt32Array()
	used.resize(cluster_candidates.size())
	var hovered_tip: Array = []
	var p_clip := Rect2(-float(g.VIEW_MARGIN), -float(g.VIEW_MARGIN), float(g.size.x) + 2.0 * float(g.VIEW_MARGIN), float(g.size.y) + 2.0 * float(g.VIEW_MARGIN))
	for i in range(cluster_candidates.size()):
		if used[i] != 0:
			continue
		var grp: Array = [cluster_candidates[i]]
		used[i] = 1
		var sum_sp: Vector2 = (cluster_candidates[i] as Dictionary)["sp"] as Vector2
		for j in range(i + 1, cluster_candidates.size()):
			if used[j] != 0:
				continue
			var sp_j: Vector2 = (cluster_candidates[j] as Dictionary)["sp"] as Vector2
			var cent_now: Vector2 = sum_sp / float(grp.size())
			if cent_now.distance_to(sp_j) <= 135.0:
				used[j] = 1
				grp.append(cluster_candidates[j])
				sum_sp += sp_j
		if grp.size() < 2:
			solo_probes.append((grp[0] as Dictionary)["pr"])
			continue
		var centroid: Vector2 = sum_sp / float(grp.size())
		var buoy_col := Color(0.56, 0.86, 0.90, 0.82)
		# Draw subtle combined sensor perimeter ring (keep quiet & clean)
		var max_sr_px: float = 0.0
		for mem_raw in grp:
			var m_pr: Dictionary = (mem_raw as Dictionary)["pr"] as Dictionary
			var sr_v: float = float(m_pr.get("sensor_range", float(g.PROBE_SENSOR_RANGE))) * px
			if sr_v > max_sr_px:
				max_sr_px = sr_v
		if max_sr_px >= 16.0 and VectorVfxType.circle_perimeter_intersects_rect(centroid, max_sr_px, p_clip):
			g.draw_arc(centroid, max_sr_px, 0.0, TAU, 64, Color(0.42, 0.88, 0.94, 0.08), 1.0, true)
		var badge_txt: String = "%d BUOYS" % grp.size()
		var tw: float = font.get_string_size(badge_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		var pill_r := Rect2(centroid.x + 9.0, centroid.y - 8.0, tw + 12.0, 16.0)
		var is_hov: bool = pill_r.grow(6.0).has_point(hover_pt) or centroid.distance_to(hover_pt) <= 22.0
		if is_hov:
			# Show faint dots at member buoys' true positions on hover
			for mem_raw in grp:
				var mp: Vector2 = (mem_raw as Dictionary)["sp"] as Vector2
				g.draw_line(centroid, mp, Color(0.45, 0.90, 0.96, 0.34), 1.0, true)
				g.draw_circle(mp, 3.0, Color(0.45, 0.94, 1.0, 0.82))
		# Clean tactical buoy/antenna icon
		g.draw_circle(centroid, 4.2, Color(0.05, 0.14, 0.18, 0.92))
		g.draw_arc(centroid, 4.2, 0.0, TAU, 16, Color(0.72, 0.94, 0.96, 0.96 if is_hov else 0.78), 1.3, true)
		g.draw_line(centroid + Vector2(0.0, -4.2), centroid + Vector2(0.0, -9.0), buoy_col, 1.2, true)
		g.draw_circle(centroid + Vector2(0.0, -9.5), 1.6, Color(0.72, 0.98, 1.0, 0.95))
		# Compact muted pill badge
		g.draw_rect(pill_r, Color(0.035, 0.082, 0.106, 0.90 if is_hov else 0.78), true)
		g.draw_rect(pill_r, Color(0.48, 0.88, 0.92, 0.88 if is_hov else 0.38), false, 1.0)
		g.draw_string(font, Vector2(pill_r.position.x + 6.0, pill_r.end.y - 4.0), badge_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.88, 0.96, 0.96, 0.98 if is_hov else 0.86))
		if is_hov:
			hovered_tip.append({"pos": pill_r.position + Vector2(0.0, pill_r.size.y + 6.0), "grp": grp})
	for spr_raw in solo_probes:
		g._draw_probe(spr_raw as Dictionary, mid_world, mid_screen, px, font)
	# Render hover tooltip listing every buoy in the hovered cluster
	for ht_raw in hovered_tip:
		var ht: Dictionary = ht_raw as Dictionary
		var grp_t: Array = ht["grp"] as Array
		var lines: Array[String] = ["ORBITAL SENSOR CLUSTER (%d BUOYS)" % grp_t.size()]
		for m_raw in grp_t:
			var m_d: Dictionary = (m_raw as Dictionary)["pr"] as Dictionary
			var b_id: String = str(m_d.get("id", "S?"))
			var b_sr: int = roundi(float(m_d.get("sensor_range", float(g.PROBE_SENSOR_RANGE))))
			var b_stat: String = "Inherited" if bool(m_d.get("inherited", false)) else ("Pulsed" if bool(m_d.get("pulse_used", false)) else "Ready")
			if cur_t < float(m_d.get("next_pulse_t", -1.0)):
				b_stat = "Recharging %ds" % int(ceil(float(m_d["next_pulse_t"]) - cur_t))
			lines.append("%s · Sensor %d hx · %s" % [b_id, b_sr, b_stat])
		var max_w: float = 0.0
		for ln in lines:
			var lw: float = font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			if lw > max_w:
				max_w = lw
		var tp: Vector2 = ht["pos"] as Vector2
		var t_rect := Rect2(tp.x, tp.y, max_w + 18.0, float(lines.size()) * 14.5 + 12.0)
		if t_rect.end.x > float(g.size.x) - 12.0:
			t_rect.position.x = float(g.size.x) - t_rect.size.x - 12.0
		if t_rect.end.y > float(g.size.y) - 12.0:
			t_rect.position.y = tp.y - t_rect.size.y - 26.0
		g.draw_rect(t_rect, Color(0.035, 0.078, 0.106, 0.95), true)
		g.draw_rect(t_rect, Color(0.46, 0.90, 0.86, 0.78), false, 1.1)
		for li in range(lines.size()):
			var lcol_t := Color(0.88, 0.98, 0.98, 0.98) if li == 0 else Color(0.68, 0.84, 0.88, 0.94)
			g.draw_string(font, Vector2(t_rect.position.x + 9.0, t_rect.position.y + 16.0 + float(li) * 14.5), lines[li], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, lcol_t)


func _ship_visual_roll_deg(s: Dictionary) -> float:
	var sid: String = str(s.get("id", ""))
	var settled_side: String = str(s.get("wedge_side", ""))
	var settled_deg: float = 90.0 if settled_side == "starboard" else (-90.0 if settled_side == "port" else 0.0)
	if not _ship_roll_deg.has(sid):
		_ship_roll_deg[sid] = settled_deg
	var cur_deg: float = float(_ship_roll_deg[sid])
	if str(g.state) != "exec" or _frame_roll_dt <= 0.0:
		return cur_deg
	var rolling: bool = float(s.get("wedge_roll_left", 0.0)) > 0.0
	var wside: String = str(s.get("wedge_target", "")) if rolling else settled_side
	var target_deg: float = 0.0
	var roll_k: float = 4.2
	if wside == "starboard":
		target_deg = 90.0
		roll_k = 5.5
	elif wside == "port":
		target_deg = -90.0
		roll_k = 5.5
	else:
		var cur_f: float = float(s.get("facing", 0.0))
		var plan_f: float = float(s.get("plan_facing", cur_f))
		var turn_diff: float = wrapf(plan_f - cur_f, -PI, PI)
		if absf(turn_diff) > 0.04:
			target_deg = clampf(rad_to_deg(turn_diff) * 0.65, -24.0, 24.0)
	var next_deg: float = lerpf(cur_deg, target_deg, 1.0 - exp(-roll_k * _frame_roll_dt))
	if absf(next_deg - target_deg) < 0.08:
		next_deg = target_deg
	var ang_vel: float = absf(next_deg - cur_deg) / maxf(0.001, _frame_roll_dt)
	_ship_roll_deg[sid] = next_deg
	_ship_roll_rate[sid] = ang_vel
	# Emit subtle bow/stern RCS attitude puffs during active pivots/rolls (px >= 14.0)
	if float(g.last_px) >= 14.0 and not bool(s.get("is_station", false)) and bool(s.get("alive", false)):
		var cur_f_p: float = float(s.get("facing", 0.0))
		var turn_diff_p: float = absf(wrapf(float(s.get("plan_facing", cur_f_p)) - cur_f_p, -PI, PI))
		if turn_diff_p > 0.12 or ang_vel > 18.0:
			var cur_gt_p: float = float(g.game_time)
			var last_t_p: float = float(_rcs_last_emit.get(sid, -99.0))
			if cur_gt_p - last_t_p >= 0.09:
				_rcs_last_emit[sid] = cur_gt_p
				var fwd_p := Vector2.from_angle(cur_f_p)
				var side_p := Vector2(-fwd_p.y, fwd_p.x)
				var s_pos := Vector2(s.get("pos", Vector2.ZERO))
				var s_vel := Vector2(s.get("vel", Vector2.ZERO))
				var half_w: float = maxf(0.45, float(g._ship_half_length(int(g._ship_tons(s)), 1.0)) * 0.65)
				var s_sign: float = 1.0 if wrapf(float(s.get("plan_facing", cur_f_p)) - cur_f_p, -PI, PI) >= 0.0 else -1.0
				for end_i in [-1.0, 1.0]:
					if _rcs_puffs.size() >= 64:
						_rcs_puffs.pop_front()
					var p_off: Vector2 = fwd_p * (end_i * half_w)
					var jet_dir: Vector2 = side_p * (-end_i * s_sign)
					_rcs_puffs.append({"pos": s_pos + p_off, "vel": s_vel + jet_dir * 0.65, "age": 0.0, "life": 0.34})
	return next_deg


func _submit_sprite_hull(s: Dictionary, tons: int, sc: Vector2, facing: float, half_len: float, tint_col: Color, fac_str: String, is_disguised_qship: bool, wedge_frac: float, hit_flash: float, hull_frac: float) -> bool:
	if g.vector_vfx != null and g.vector_vfx.ship_sprite_layer != null and bool(g.vector_vfx.ship_sprite_layer.visible):
		var sid_vc: String = str(s.get("id", ""))
		var vc_key: String = "%s:%d" % [sid_vc, 1 if is_disguised_qship else 0]
		var vc: Dictionary
		if _ship_vis_cache.has(vc_key):
			vc = _ship_vis_cache[vc_key] as Dictionary
		else:
			var fac_c: String = ShipSpriteLibraryType.resolve_faction(s, fac_str)
			var tier_c: String = ShipSpriteLibraryType.resolve_tier(s, tons, is_disguised_qship)
			var data_raw: Variant = s.get("data", {})
			var data_d: Dictionary = data_raw if typeof(data_raw) == TYPE_DICTIONARY else {}
			var cid_c: String = str(data_d.get("id", s.get("class_id", "")))
			var m3d_c: String = ShipSpriteLibraryType.resolve_model_path(fac_c, tier_c, cid_c)
			vc = {
				"fac": fac_c,
				"tier": tier_c,
				"cid": cid_c,
				"m3d_path": m3d_c,
				"is_station": tier_c in ["platform", "station"],
				"dmg_seed": float(sid_vc.hash() & 1023) * 0.13,
				"roll_tex_loaded": false,
				"roll_tex": null,
				"spr_tex_loaded": false,
				"spr_tex": null,
			}
			_ship_vis_cache[vc_key] = vc
		var tier: String = str(vc["tier"])
		var dmg_seed: float = float(vc["dmg_seed"])
		var is_station_v: bool = bool(vc["is_station"])
		if _f_ship_mode == "roll3d":
			var r_deg: float = _ship_visual_roll_deg(s)
			var draw_len: float = ShipSpriteLibraryType.model3d_draw_length(tier, half_len)
			var min_3d_px: float = MODEL3D_MIN_STATION_LEN_PX if is_station_v else MODEL3D_MIN_DRAW_LEN_PX
			if draw_len >= min_3d_px and g.vector_vfx.ship_3d_layer != null and bool(g.vector_vfx.ship_3d_layer.visible):
				var m3d_path: String = str(vc["m3d_path"])
				if m3d_path != "":
					var is_host_3d: bool = bool(g._is_hostile(s))
					var is_coast_3d: bool = bool(s.get("coast", false))
					var is_dark_3d: bool = (wedge_frac <= 0.02) and (not bool(s.get("is_station", false)))
					var is_over_3d: bool = bool(s.get("overthrust", false))
					var thrust_3d: float = 0.0 if (is_coast_3d or is_dark_3d) else clampf(float(s.get("plan_thrust", 0.0)), 0.0, 1.35)
					var imp_dmg_3d: bool = (hull_frac < 0.35) or (float(s.get("impeller_damage", 0.0)) > 0.0) or (hull_frac < 0.99 and str(g._disabled_reason(s)) != "")
					var vfx_3d: Dictionary = {
						"dmg_seed": dmg_seed,
						"wedge_frac": wedge_frac,
						"thrust_frac": thrust_3d,
						"is_hostile": is_host_3d,
						"coasting": is_coast_3d,
						"overthrust": is_over_3d,
						"impeller_damaged": imp_dmg_3d,
						"is_dark": is_dark_3d,
						"is_station": is_station_v,
					}
					if g.vector_vfx.ship_3d_layer.add_ship(m3d_path, sc, facing, r_deg, draw_len, hull_frac, hit_flash, vfx_3d):
						if _f_show_ovl:
							_draw_3d_grounding_halo(sc, facing, half_len, tint_col, _f_sel_ship == sid_vc)
						return true
			if draw_len >= SPRITE2D_MIN_DRAW_LEN_PX:
				if not bool(vc["roll_tex_loaded"]):
					vc["roll_tex_loaded"] = true
					vc["roll_tex"] = ShipSpriteLibraryType.load_roll3d_sheet(str(vc["fac"]), tier, str(vc["cid"]))
				var roll_tex: Texture2D = vc["roll_tex"] as Texture2D
				if roll_tex != null:
					var r_rect: Rect2 = ShipSpriteLibraryType.roll3d_region_rect(roll_tex, r_deg)
					var r_dims: Vector2 = ShipSpriteLibraryType.roll3d_draw_dims(tier, r_rect.size, half_len)
					var want_sh: bool = not (_f_fleet_cnt >= 32 and half_len < 16.0)
					g.vector_vfx.ship_sprite_layer.add_ship(roll_tex, sc, facing, r_dims, tint_col, hull_frac, hit_flash, dmg_seed, half_len, r_rect, want_sh)
					return true
		if not bool(vc["spr_tex_loaded"]):
			vc["spr_tex_loaded"] = true
			vc["spr_tex"] = ShipSpriteLibraryType.load_sprite(str(vc["fac"]), tier, str(vc["cid"]))
		var tex: Texture2D = vc["spr_tex"] as Texture2D
		if tex != null:
			var dims: Vector2 = ShipSpriteLibraryType.sprite_draw_dims(tier, tex, half_len)
			var want_sh2: bool = not (_f_fleet_cnt >= 32 and half_len < 16.0)
			g.vector_vfx.ship_sprite_layer.add_ship(tex, sc, facing, dims, tint_col, hull_frac, hit_flash, dmg_seed, half_len, Rect2(), want_sh2)
			return true
	return ShipSpriteLibraryType.draw_ship(g, s, tons, sc, facing, half_len, tint_col, fac_str, is_disguised_qship, wedge_frac, hit_flash, hull_frac)


# Build 368: 2D/3D Seam Tightening — subtle tactical baseplate ring & soft drop shadow anchoring 3D hulls to the 2D plot.
func _draw_3d_grounding_halo(sc: Vector2, facing: float, half_len: float, col: Color, is_sel: bool) -> void:
	if half_len < 7.0:
		return
	if not is_sel and _f_fleet_cnt >= 32:
		return
	var fwd := Vector2.from_angle(facing)
	var rgt := Vector2(-fwd.y, fwd.x)
	var ring_r: float = clampf(half_len * 0.92, 9.0, 44.0)
	# Soft dark contact drop shadow slightly offset along hull
	g.draw_circle(sc + Vector2(1.5, 2.5), ring_r * 0.62, Color(0.01, 0.02, 0.04, 0.28))
	# Thin translucent tactical baseplate ring
	var ring_a: float = 0.42 if is_sel else 0.24
	g.draw_arc(sc, ring_r, 0.0, TAU, 32, Color(col.r, col.g, col.b, ring_a), 1.15, true)
	# Crisp bow & stern orientation ticks on the baseplate
	var tick_a: float = 0.68 if is_sel else 0.40
	var t_col := Color(col.r, col.g, col.b, tick_a)
	g.draw_line(sc + fwd * (ring_r - 2.0), sc + fwd * (ring_r + 4.5), t_col, 1.5, true)
	g.draw_line(sc - fwd * (ring_r - 1.5), sc - fwd * (ring_r + 2.5), Color(col.r, col.g, col.b, tick_a * 0.7), 1.2, true)
	g.draw_line(sc + rgt * (ring_r - 1.5), sc + rgt * (ring_r + 2.0), Color(col.r, col.g, col.b, tick_a * 0.5), 1.0, true)
	g.draw_line(sc - rgt * (ring_r - 1.5), sc - rgt * (ring_r + 2.0), Color(col.r, col.g, col.b, tick_a * 0.5), 1.0, true)


# Build 368/369/384: Tier-2 Naval Tactical Class Icons — crisp Honorverse/NATO symbols + heading tick + health arc.
func _draw_class_symbol(ccode: String, sc: Vector2, facing: float, col: Color, scale_mult: float = 1.0) -> void:
	var fwd := Vector2.from_angle(facing)
	var rgt := Vector2(-fwd.y, fwd.x)
	var fill_c := Color(0.03, 0.06, 0.10, 0.92)
	var rim_c := Color(col.r, col.g, col.b, 0.98)
	if ccode == "STN":
		var rad: float = 10.0 * scale_mult
		var pts := PackedVector2Array()
		for i in range(8):
			var ang: float = float(i) * TAU / 8.0 + PI / 8.0
			pts.append(sc + Vector2.from_angle(ang) * rad)
		g.draw_colored_polygon(pts, fill_c)
		pts.append(pts[0])
		g.draw_polyline(pts, rim_c, 2.0, true)
		g.draw_circle(sc, 3.0 * scale_mult, rim_c)
	elif ccode == "CLAC":
		# Carrier (CLAC): broad naval diamond + twin flight-deck wing ticks
		var sz: float = 11.0 * scale_mult
		var pts := PackedVector2Array([
			sc + fwd * sz,
			sc + rgt * (sz * 0.72),
			sc - fwd * (sz * 0.76),
			sc - rgt * (sz * 0.72),
		])
		g.draw_colored_polygon(pts, fill_c)
		var ol := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
		g.draw_polyline(ol, rim_c, 2.1, true)
		g.draw_line(sc + fwd * (sz * 0.25) - rgt * (sz * 0.45), sc - fwd * (sz * 0.35) - rgt * (sz * 0.45), rim_c, 1.4, true)
		g.draw_line(sc + fwd * (sz * 0.25) + rgt * (sz * 0.45), sc - fwd * (sz * 0.35) + rgt * (sz * 0.45), rim_c, 1.4, true)
	elif ccode in ["SD", "DN", "BB"]:
		# Wall of Battle (SD/DN/BB): bold heavy chevron + core pip + stern stabilizer ticks
		var sz: float = 11.5 * scale_mult
		var pts := PackedVector2Array([
			sc + fwd * sz,
			sc - fwd * (sz * 0.55) + rgt * (sz * 0.76),
			sc - fwd * (sz * 0.16),
			sc - fwd * (sz * 0.55) - rgt * (sz * 0.76),
		])
		g.draw_colored_polygon(pts, fill_c)
		var ol := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
		g.draw_polyline(ol, rim_c, 2.2, true)
		g.draw_circle(sc + fwd * (1.4 * scale_mult), 2.7 * scale_mult, rim_c)
	elif ccode == "LAC":
		# LAC Wing: crisp triple nested micro-chevrons
		var sz: float = 6.2 * scale_mult
		for li in range(-1, 2):
			var off: Vector2 = -fwd * (absf(float(li)) * 3.0 * scale_mult) + rgt * (float(li) * 4.4 * scale_mult)
			var tip: Vector2 = sc + off + fwd * (sz * 0.75)
			var p_l: Vector2 = sc + off - fwd * (sz * 0.45) - rgt * (sz * 0.52)
			var p_r: Vector2 = sc + off - fwd * (sz * 0.45) + rgt * (sz * 0.52)
			g.draw_polyline(PackedVector2Array([p_l, tip, p_r]), rim_c, 1.6, true)
	elif ccode in ["BC", "CA", "CL"]:
		# Cruiser (BC/CA/CL): crisp naval diamond-chevron
		var sz: float = 9.5 * scale_mult
		var pts := PackedVector2Array([
			sc + fwd * sz,
			sc + rgt * (sz * 0.60),
			sc - fwd * (sz * 0.68),
			sc - rgt * (sz * 0.60),
		])
		g.draw_colored_polygon(pts, fill_c)
		var ol := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
		g.draw_polyline(ol, rim_c, 1.9, true)
	else:
		# Escort (DD/FF): tight dart chevron
		var sz: float = 7.6 * scale_mult
		var pts := PackedVector2Array([
			sc + fwd * sz,
			sc - fwd * (sz * 0.65) + rgt * (sz * 0.64),
			sc - fwd * (sz * 0.24),
			sc - fwd * (sz * 0.65) - rgt * (sz * 0.64),
		])
		g.draw_colored_polygon(pts, fill_c)
		var ol := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
		g.draw_polyline(ol, rim_c, 1.65, true)


func _draw_tactical_lod_icon(s: Dictionary, tons: int, sc: Vector2, facing: float, col: Color, hull_frac: float) -> void:
	var ccode: String = TacticalLodClusterType.class_code_for_ship(s, tons)
	if g.titanic_vfx_layer != null and bool(g.titanic_vfx_layer.visible):
		g.titanic_vfx_layer.add_tactical_icon(sc, facing, col, _icon_shape_idx(ccode), hull_frac, ccode != "STN", 28.0)
		return
	var icon_scale: float = 1.5 # Build 389: +50% larger tactical class icons
	_draw_class_symbol(ccode, sc, facing, col, icon_scale)
	# Subtle forward heading tick for instant course readability at mid-far zoom
	if ccode != "STN":
		var fwd := Vector2.from_angle(facing)
		g.draw_line(sc + fwd * (12.0 * icon_scale), sc + fwd * (17.5 * icon_scale), Color(col.r, col.g, col.b, 0.58), 1.6, true)
	if hull_frac < 0.99:
		var dmg_c := Color(0.32, 0.92, 0.56, 0.88) if hull_frac >= 0.6 else (Color(1.0, 0.78, 0.24, 0.92) if hull_frac >= 0.3 else Color(1.0, 0.30, 0.25, 0.96))
		g.draw_arc(sc, 13.5 * icon_scale, PI * 0.15, PI * 0.15 + PI * 0.70 * clampf(hull_frac, 0.05, 1.0), 18, dmg_c, 2.4, true)


# Build 384: Tier-3 Hybrid Control-Group & Spatial Contact Cluster Badge.
func _draw_cluster_badge(cl: Dictionary, font: Font, frame_lbls: Array, is_hovered: bool) -> void:
	var sc: Vector2 = Vector2(cl["screen_pos"])
	var col: Color = cl.get("color", Color.CYAN) as Color
	var is_host: bool = bool(cl.get("is_hostile", false))
	var gnum: int = int(cl.get("group_num", 0))
	var count: int = int(cl.get("count", 2))
	var facing: float = float(cl.get("avg_facing", 0.0))
	var avg_hull: float = clampf(float(cl.get("avg_hull_frac", 1.0)), 0.0, 1.0)
	var is_sel: bool = bool(cl.get("any_selected", false)) or bool(cl.get("any_in_launch", false))
	var lead_code: String = str(cl.get("lead_class", "CA"))
	var rad: float = 16.5

	# On hover, draw the physical footprint spread ring + faint member tethers
	if is_hovered:
		var foot_r: float = maxf(26.0, float(cl.get("radius_px", 18.0)) + 10.0)
		var segs: int = 24
		var step_a: float = TAU / float(segs)
		for si in range(0, segs, 2):
			g.draw_arc(sc, foot_r, float(si) * step_a, (float(si) + 0.72) * step_a, 4, Color(col.r, col.g, col.b, 0.55), 1.4, true)
		for m_v in (cl.get("members", []) as Array):
			var mp: Vector2 = Vector2((m_v as Dictionary)["screen_pos"])
			g.draw_line(sc, mp, Color(col.r, col.g, col.b, 0.28), 1.0, true)
			g.draw_circle(mp, 2.4, Color(col.r, col.g, col.b, 0.72))

	# Hexagonal CIC task-group frame (friendlies) or diamond contact frame (hostiles)
	var frame_pts := PackedVector2Array()
	var sides: int = 4 if is_host else 6
	var ang_off: float = 0.0 if is_host else (PI / 6.0)
	var f_rad: float = rad * (1.16 if is_host else 1.06)
	for i in range(sides):
		frame_pts.append(sc + Vector2.from_angle(float(i) * TAU / float(sides) + ang_off) * f_rad)
	g.draw_colored_polygon(frame_pts, Color(0.03, 0.06, 0.11, 0.94))
	var closed_pts := frame_pts.duplicate()
	closed_pts.append(frame_pts[0])
	var rim_col: Color = Color(1.0, 0.90, 0.45, 0.98) if is_sel else Color(col.r, col.g, col.b, 0.96)
	g.draw_polyline(closed_pts, rim_col, 2.3 if (is_sel or is_hovered) else 1.85, true)
	if is_sel or is_hovered:
		g.draw_arc(sc, f_rad + 4.0, 0.0, TAU, 24, Color(rim_col.r, rim_col.g, rim_col.b, 0.55), 1.5, true)

	# Flagship-class emblem inside the badge
	_draw_class_symbol(lead_code, sc, facing, col, 0.78)

	# Directional heading pointer on the outer rim
	var fwd := Vector2.from_angle(facing)
	var rgt := Vector2(-fwd.y, fwd.x)
	var tip: Vector2 = sc + fwd * (f_rad + 8.5)
	var b_l: Vector2 = sc + fwd * (f_rad + 1.5) - rgt * 4.2
	var b_r: Vector2 = sc + fwd * (f_rad + 1.5) + rgt * 4.2
	g.draw_colored_polygon(PackedVector2Array([tip, b_l, b_r]), rim_col)

	# Composite hull integrity arc along bottom perimeter
	var hull_c := Color(0.32, 0.92, 0.56, 0.90) if avg_hull >= 0.65 else (Color(1.0, 0.78, 0.24, 0.94) if avg_hull >= 0.35 else Color(1.0, 0.30, 0.25, 0.98))
	g.draw_arc(sc, f_rad + 1.8, PI * 0.18, PI * 0.18 + PI * 0.64 * clampf(avg_hull, 0.05, 1.0), 16, hull_c, 2.2, true)

	# Ship count pill (top-right): ×N
	var cnt_txt: String = "×%d" % count
	var cnt_w: float = _cached_str_width(font, cnt_txt, 10)
	var cnt_rect := Rect2(sc.x + f_rad * 0.52, sc.y - f_rad - 5.0, cnt_w + 7.0, 14.0)
	g.draw_rect(cnt_rect, Color(0.04, 0.07, 0.12, 0.96), true)
	g.draw_rect(cnt_rect, rim_col, false, 1.2)
	g.draw_string(font, Vector2(cnt_rect.position.x + 3.5, cnt_rect.position.y + 11.0), cnt_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.95, 0.97, 1.0, 0.98))

	# Friendly Control Group pip (top-left): [1]..[9]
	if not is_host and gnum > 0:
		var grp_txt: String = str(gnum)
		var grp_rect := Rect2(sc.x - f_rad - 4.0, sc.y - f_rad - 5.0, 14.0, 14.0)
		g.draw_rect(grp_rect, Color(0.09, 0.22, 0.34, 0.96), true)
		g.draw_rect(grp_rect, Color(0.62, 0.90, 1.0, 0.95), false, 1.2)
		g.draw_string(font, Vector2(grp_rect.position.x, grp_rect.position.y + 11.0), grp_txt, HORIZONTAL_ALIGNMENT_CENTER, grp_rect.size.x, 10, Color(0.95, 0.99, 1.0, 1.0))

	# Queue non-overlapping CIC callout label
	var lbl_txt: String = TacticalLodClusterType.format_cluster_label(cl)
	var bw: float = _cached_str_width(font, lbl_txt, 11) + 10.0
	frame_lbls.append({
		"id": "cluster:" + str(cl.get("id", "")),
		"kind": "cluster",
		"is_hostile": is_host,
		"selected": is_sel,
		"anchor": sc,
		"ring": f_rad + 6.0,
		"pos": sc + Vector2(f_rad + 10.0, 4.0),
		"alt_x": sc.x - f_rad - 10.0 - bw,
		"text": lbl_txt,
		"w": bw,
		"h": 17.0,
		"font_size": 11,
		"color": rim_col if is_sel else col,
		"priority": 98 if is_sel else (92 if is_hovered else (86 if gnum > 0 else 78)),
		"droppable": false,
	})


func _paint_cluster_hover_card(canvas: CanvasItem, cl: Dictionary, font: Font) -> void:
	if cl.is_empty():
		return
	var sc: Vector2 = Vector2(cl["screen_pos"])
	var col: Color = cl.get("color", Color.CYAN) as Color
	var is_host: bool = bool(cl.get("is_hostile", false))
	var all_coarse: bool = bool(cl.get("all_coarse", false))
	var title: String = TacticalLodClusterType.format_cluster_label(cl)
	var lines: Array[String] = [title]
	if all_coarse:
		lines.append("Unresolved gravitic contacts (zoom or ping)")
	else:
		var members: Array = cl.get("members", []) as Array
		var shown: int = mini(6, members.size())
		for mi in range(shown):
			var m: Dictionary = members[mi] as Dictionary
			var hp_pct: int = roundi(clampf(float(m.get("hull_frac", 1.0)), 0.0, 1.0) * 100.0)
			lines.append("• %s (%s) · %d%%" % [str(m.get("name", "Ship")), str(m.get("class_code", "?")), hp_pct])
		if members.size() > shown:
			lines.append("  +%d more vessels" % (members.size() - shown))
	var hint: String = "Click: Target Lead · Double-Click: Zoom In" if is_host else "Click: Select Group · Double-Click: Zoom In"
	lines.append(hint)

	var max_w: float = 180.0
	for ln in lines:
		var lw: float = font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		if lw > max_w:
			max_w = lw
	var box_w: float = max_w + 18.0
	var line_h: float = 15.0
	var box_h: float = float(lines.size()) * line_h + 12.0
	var vp_sz: Vector2 = g.size
	var bx: float = clampf(sc.x + 24.0, 10.0, maxf(10.0, vp_sz.x - box_w - 10.0))
	var by: float = clampf(sc.y - box_h * 0.5, 48.0, maxf(48.0, vp_sz.y - box_h - 90.0))
	var rect := Rect2(bx, by, box_w, box_h)
	canvas.draw_rect(rect, Color(0.03, 0.05, 0.09, 0.95), true)
	canvas.draw_rect(rect, Color(col.r, col.g, col.b, 0.85), false, 1.4)
	for li in range(lines.size()):
		var lcol: Color = col if li == 0 else (Color(0.68, 0.76, 0.86, 0.88) if li == lines.size() - 1 else Color(0.90, 0.94, 0.98, 0.96))
		canvas.draw_string(font, Vector2(bx + 9.0, by + 17.0 + float(li) * line_h), lines[li], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, lcol)


func _paint_zoom_meter(canvas: CanvasItem, font: Font, map_h: float) -> void:
	# Build 385/386: Toggleable left-side 0-100 tactical zoom gauge with OVL/ICN/GRP threshold marks & live camera needle.
	if map_h < 220.0:
		return
	var panel_x: float = 14.0
	if g != null and g.roster_frame != null and g.roster_frame.visible:
		panel_x = maxf(panel_x, g.roster_frame.position.x + g.roster_frame.size.x + 12.0)
	var panel_w: float = 76.0
	var track_h: float = clampf((map_h - 120.0) * 0.60, 190.0, 290.0)
	var panel_h: float = track_h + 48.0
	var top_bound: float = 56.0
	var avail_h: float = maxf(panel_h, map_h - top_bound - 16.0)
	var panel_y: float = top_bound + (avail_h - panel_h) * 0.5
	var panel_rect := Rect2(panel_x, panel_y, panel_w, panel_h)
	canvas.draw_rect(panel_rect, Color(0.03, 0.05, 0.09, 0.86), true)
	canvas.draw_rect(panel_rect, Color(0.32, 0.54, 0.78, 0.55), false, 1.0)
	# Title
	canvas.draw_string(font, Vector2(panel_x + 20.0, panel_y + 14.0), "ZOOM", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.76, 0.88, 0.98, 0.92))
	var rail_x: float = panel_x + 25.0
	var rail_w: float = 5.0
	var rail_top: float = panel_y + 24.0
	var rail_bot: float = rail_top + track_h
	# Rail background
	canvas.draw_rect(Rect2(rail_x, rail_top, rail_w, track_h), Color(0.10, 0.14, 0.22, 0.95), true)
	# Color-coded LOD zones along the 0..100 vertical rail (0 = bottom, 100 = top)
	var y_ovl: float = rail_bot - (TacticalLodClusterType.HIDE_OVERLAYS_METER / 100.0) * track_h
	var y_icn: float = rail_bot - (TacticalLodClusterType.ENTER_ICONS_METER / 100.0) * track_h
	var y_grp: float = rail_bot - (TacticalLodClusterType.ENTER_GROUPS_METER / 100.0) * track_h
	# Full Models + Overlays zone (OVL..100): emerald/teal
	canvas.draw_rect(Rect2(rail_x, rail_top, rail_w, maxf(1.0, y_ovl - rail_top)), Color(0.24, 0.78, 0.56, 0.76), true)
	# Clean Models zone (ICN..OVL): mint/steel-teal
	canvas.draw_rect(Rect2(rail_x, y_ovl, rail_w, maxf(1.0, y_icn - y_ovl)), Color(0.42, 0.84, 0.78, 0.76), true)
	# Icons zone (GRP..ICN): cyan
	canvas.draw_rect(Rect2(rail_x, y_icn, rail_w, maxf(1.0, y_grp - y_icn)), Color(0.26, 0.78, 0.98, 0.85), true)
	# Groups zone (0..GRP): amber/gold
	canvas.draw_rect(Rect2(rail_x, y_grp, rail_w, maxf(1.0, rail_bot - y_grp)), Color(0.95, 0.66, 0.24, 0.88), true)
	canvas.draw_rect(Rect2(rail_x, rail_top, rail_w, track_h), Color(0.45, 0.62, 0.80, 0.50), false, 1.0)
	# Scale ticks every 10 on the left side of the rail (100, 50, 0 labeled)
	for step in range(0, 101, 10):
		var ty: float = rail_bot - (float(step) / 100.0) * track_h
		var is_major: bool = (step == 0 or step == 50 or step == 100)
		var tick_len: float = 5.0 if is_major else 3.0
		var tcol: Color = Color(0.70, 0.80, 0.92, 0.78) if is_major else Color(0.48, 0.58, 0.70, 0.52)
		canvas.draw_line(Vector2(rail_x - tick_len, ty), Vector2(rail_x, ty), tcol, 1.0, true)
		if is_major:
			var lbl_s: String = str(step)
			var lbl_x: float = panel_x + (3.0 if step == 100 else (7.0 if step == 50 else 12.0))
			canvas.draw_string(font, Vector2(lbl_x, ty + 3.0), lbl_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.68, 0.78, 0.88, 0.82))
	# Horizontal threshold tick marks & labels for Overlays (OVL), Icons (ICN), and Groups (GRP)
	var ovl_col := Color(0.62, 0.96, 0.82, 0.95)
	var ovl_lbl_y: float = y_ovl + (1.0 if (y_icn - y_ovl) < 12.0 else 3.0)
	canvas.draw_line(Vector2(rail_x - 2.0, y_ovl), Vector2(rail_x + rail_w + 6.0, y_ovl), ovl_col, 1.5, true)
	canvas.draw_string(font, Vector2(rail_x + rail_w + 8.0, ovl_lbl_y), "OVL %d" % int(round(TacticalLodClusterType.HIDE_OVERLAYS_METER)), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, ovl_col)
	var icn_col := Color(0.38, 0.90, 1.0, 0.96)
	var icn_lbl_y: float = y_icn + (5.0 if (y_icn - y_ovl) < 12.0 else 3.0)
	canvas.draw_line(Vector2(rail_x - 2.0, y_icn), Vector2(rail_x + rail_w + 6.0, y_icn), icn_col, 1.6, true)
	canvas.draw_string(font, Vector2(rail_x + rail_w + 8.0, icn_lbl_y), "ICN %d" % int(round(TacticalLodClusterType.ENTER_ICONS_METER)), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, icn_col)
	var grp_col := Color(1.0, 0.76, 0.32, 0.96)
	canvas.draw_line(Vector2(rail_x - 2.0, y_grp), Vector2(rail_x + rail_w + 6.0, y_grp), grp_col, 1.6, true)
	canvas.draw_string(font, Vector2(rail_x + rail_w + 8.0, y_grp + 3.0), "GRP %d" % int(round(TacticalLodClusterType.ENTER_GROUPS_METER)), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, grp_col)
	# Live camera zoom position horizontal tick + pointer
	var cur_m: float = clampf(_zoom_meter_val, 0.0, 100.0)
	var cur_y: float = rail_bot - (cur_m / 100.0) * track_h
	var needle_col: Color = Color(0.45, 0.96, 0.72, 1.0)
	var tier_tag: String = "3D+" if TacticalLodClusterType.show_ship_overlays(cur_m) else "3D"
	if _lod_tier == TacticalLodClusterType.TIER_ICONS:
		needle_col = Color(0.45, 0.92, 1.0, 1.0)
		tier_tag = "ICN"
	elif _lod_tier >= TacticalLodClusterType.TIER_CLUSTERS:
		needle_col = Color(1.0, 0.80, 0.34, 1.0)
		tier_tag = "GRP"
	# Subtle dark halo behind needle for contrast over threshold lines
	canvas.draw_line(Vector2(rail_x - 6.0, cur_y), Vector2(rail_x + rail_w + 8.0, cur_y), Color(0.02, 0.03, 0.06, 0.92), 4.0, true)
	canvas.draw_line(Vector2(rail_x - 5.0, cur_y), Vector2(rail_x + rail_w + 7.0, cur_y), Color(0.98, 0.99, 1.0, 0.98), 2.0, true)
	var ptr_tip := Vector2(rail_x + rail_w + 1.0, cur_y)
	var ptr_pts := PackedVector2Array([
		ptr_tip,
		Vector2(rail_x + rail_w + 7.0, cur_y - 3.5),
		Vector2(rail_x + rail_w + 7.0, cur_y + 3.5),
	])
	canvas.draw_colored_polygon(ptr_pts, needle_col)
	# Bottom numeric + active tier readout
	var readout: String = "%02d · %s" % [int(round(cur_m)), tier_tag]
	var r_w: float = font.get_string_size(readout, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	canvas.draw_string(font, Vector2(panel_x + (panel_w - r_w) * 0.5, panel_y + panel_h - 7.0), readout, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, needle_col)


func _draw_curved_dashed_arc(a: Vector2, b: Vector2, bend: float, col: Color, width: float = 1.35, steps: int = 16) -> void:
	var chord: Vector2 = b - a
	var chord_len: float = chord.length()
	if chord_len < 12.0:
		return
	var perp := Vector2(-chord.y, chord.x) / chord_len
	var ctrl: Vector2 = (a + b) * 0.5 + perp * (clampf(chord_len * 0.14, 10.0, 56.0) * bend)
	var prev: Vector2 = a
	for si in range(1, steps + 1):
		var t: float = float(si) / float(steps)
		var it: float = 1.0 - t
		var pt: Vector2 = it * it * a + 2.0 * it * t * ctrl + t * t * b
		if (si % 2) == 1:
			g.draw_line(prev, pt, col, width, true)
		prev = pt


# Build 284: Draw Ghost Rider recon probe relay links and Apollo FTL fire-control telemetry arcs.
func _draw_relay_telemetry(mid_world: Vector2, mid_screen: Vector2, px: float, view: Rect2, font: Font) -> void:
	if bool(g.replay_mode) or not bool(g.map_overlay.layer_enabled("salvo_telemetry")):
		return
	var sel_ship: String = str(g.selected_ship)
	var active: Dictionary = g._active_friendly()
	var friendlies_arr: Array = g.friendlies
	var hostiles_arr: Array = g.hostiles
	# 1) Ghost Rider / Recon Probe relay arcs: friendly probe -> parent/nearest friendly ship & probe -> spotted hostile.
	for pr_item in (g.probes as Array):
		var pr: Dictionary = pr_item
		if str(pr.get("side", "friendly")) != "friendly" or not bool(pr.get("alive", true)):
			continue
		var pr_w: Vector2 = Vector2(pr.get("pos", Vector2.ZERO))
		var pr_s: Vector2 = mid_screen + (pr_w - mid_world) * px
		var is_gr: bool = bool(pr.get("ghost_rider", false)) or str(pr.get("kind", "")).to_lower().find("ghost") >= 0
		var relay_col: Color = Color(0.42, 0.96, 1.0, 0.52) if is_gr else Color(0.40, 0.88, 0.95, 0.34)
		var owner_sh: Dictionary = g._ship(str(pr.get("owner_id", "")))
		if owner_sh.is_empty() or not bool(owner_sh.get("alive", false)):
			owner_sh = active
		if not owner_sh.is_empty() and bool(owner_sh.get("alive", false)):
			var ow_s: Vector2 = mid_screen + (Vector2(owner_sh["pos"]) - mid_world) * px
			if view.intersects(Rect2(pr_s, Vector2.ZERO).expand(ow_s)):
				_draw_curved_dashed_arc(ow_s, pr_s, 1.0, relay_col, 1.25, 16)
				if is_gr or str(owner_sh.get("id", "")) == sel_ship:
					var mid_lbl: Vector2 = (ow_s + pr_s) * 0.5 + Vector2(6.0, -6.0)
					if view.has_point(mid_lbl):
						g.draw_string(font, mid_lbl, "GHOST RIDER" if is_gr else "PROBE RELAY", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(relay_col.r, relay_col.g, relay_col.b, 0.82))
		var pr_range: float = float(pr.get("sensor_range", float(g.PROBE_SENSOR_RANGE)))
		for h_item in hostiles_arr:
			var h: Dictionary = h_item
			if not bool(h.get("alive", false)) or not bool(g._detected_ship(h)):
				continue
			var h_w: Vector2 = Vector2(h["pos"])
			if pr_w.distance_to(h_w) <= pr_range:
				var h_s: Vector2 = mid_screen + (h_w - mid_world) * px
				if view.intersects(Rect2(pr_s, Vector2.ZERO).expand(h_s)):
					_draw_curved_dashed_arc(pr_s, h_s, -0.75, Color(0.50, 0.96, 1.0, 0.42), 1.1, 14)
	# 2) Apollo FTL Fire-Control relay arcs: Apollo-equipped friendly ship -> in-flight friendly salvos & shared consort.
	var apollo_nodes: Array = []
	for s_item in friendlies_arr:
		var sh: Dictionary = s_item
		if bool(sh.get("alive", false)) and FireControlLinksType.has_apollo(sh):
			apollo_nodes.append(sh)
	if apollo_nodes.is_empty():
		return
	var apollo_col := Color(0.98, 0.84, 0.36, 0.52)
	var apollo_lbl_col := Color(1.0, 0.90, 0.48, 0.88)
	for ap_item in apollo_nodes:
		var ap_sh: Dictionary = ap_item
		var ap_id: String = str(ap_sh.get("id", ""))
		var ap_w: Vector2 = Vector2(ap_sh["pos"])
		var ap_s: Vector2 = mid_screen + (ap_w - mid_world) * px
		var ap_sel: bool = (ap_id == sel_ship)
		var arc_drawn: int = 0
		for m_item in (g.missiles as Array):
			var m: Dictionary = m_item
			if bool(m.get("dead", false)) or bool(m.get("lost", false)) or bool(g._is_hostile_salvo(m)):
				continue
			var m_w: Vector2 = Vector2(m["pos"])
			var m_dist: float = ap_w.distance_to(m_w)
			if m_dist < 18.0 or m_dist > FireControlLinksType.APOLLO_SHARE_RANGE_HEX:
				continue
			var shooter_d: Dictionary = m.get("shooter", {}) as Dictionary
			if str(shooter_d.get("id", "")) != ap_id and not ap_sel:
				continue
			var m_s: Vector2 = mid_screen + (m_w - mid_world) * px
			if not view.intersects(Rect2(ap_s, Vector2.ZERO).expand(m_s)):
				continue
			_draw_curved_dashed_arc(ap_s, m_s, 1.0 if (int(m["id"]) % 2) == 0 else -1.0, apollo_col, 1.35, 16)
			if arc_drawn == 0:
				var tgt_d: Dictionary = m.get("target", {}) as Dictionary
				var full_r: float = ap_w.distance_to(Vector2(tgt_d.get("pos", m_w))) if not tgt_d.is_empty() else m_dist
				var ap_bonus_txt: String = "APOLLO FTL (-3 MQL)" if full_r >= 140.0 else ("APOLLO FTL (-2 MQL)" if full_r >= 60.0 else "APOLLO FTL (-1 MQL)")
				var ap_mid: Vector2 = (ap_s + m_s) * 0.5 + Vector2(6.0, -8.0)
				if view.has_point(ap_mid):
					g.draw_string(font, ap_mid, ap_bonus_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, apollo_lbl_col)
			arc_drawn += 1
			if arc_drawn >= 4:
				break
		if ap_sel:
			for al_item in friendlies_arr:
				var al: Dictionary = al_item
				var al_id: String = str(al.get("id", ""))
				if al_id == ap_id or not bool(al.get("alive", false)):
					continue
				var al_w: Vector2 = Vector2(al["pos"])
				if ap_w.distance_to(al_w) <= FireControlLinksType.APOLLO_SHARE_RANGE_HEX:
					var al_s: Vector2 = mid_screen + (al_w - mid_world) * px
					if view.intersects(Rect2(ap_s, Vector2.ZERO).expand(al_s)):
						_draw_curved_dashed_arc(ap_s, al_s, 0.65, Color(0.98, 0.84, 0.36, 0.26), 1.0, 12)


func _draw_initial_bearing_cone(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	if bool(g.replay_mode) or not bool(g.show_intel_overlay):
		return
	var intel_v: Variant = g.get("initial_bearing_intel")
	if not (intel_v is Dictionary):
		return
	var intel: Dictionary = intel_v as Dictionary
	if bool(intel.get("cleared", true)):
		return
	var f_sum := Vector2.ZERO
	var f_n := 0
	for s_item in (g.friendlies as Array):
		var s: Dictionary = s_item
		if bool(s.get("alive", false)):
			f_sum += Vector2(s["pos"])
			f_n += 1
	if f_n == 0:
		return
	var origin_w: Vector2 = f_sum / float(f_n)
	var origin_s: Vector2 = mid_screen + (origin_w - mid_world) * px
	var bearing: float = float(intel.get("bearing", 0.0))
	var half_a: float = float(intel.get("half_angle", 0.22))
	var est_r: float = float(intel.get("est_range", 180.0))
	var cone_r_px: float = clampf(est_r * px, 90.0, 560.0)
	var poly := PackedVector2Array()
	poly.append(origin_s)
	var steps: int = 20
	for i in range(steps + 1):
		var a: float = bearing - half_a + (2.0 * half_a * float(i) / float(steps))
		poly.append(origin_s + Vector2.from_angle(a) * cone_r_px)
	var mode_s: String = str(intel.get("mode", "standard"))
	var fill_c := Color(0.28, 0.78, 0.92, 0.065)
	var ray_c := Color(0.45, 0.88, 1.0, 0.36)
	var arc_c := Color(1.0, 0.78, 0.34, 0.42)
	var lbl_c := Color(0.82, 0.94, 1.0, 0.82)
	var lbl_txt: String = "INTEL EST. BEARING · ~%d hx (▶ To Contact / Probes)" % roundi(est_r)
	if mode_s == "ambush":
		fill_c = Color(0.28, 0.96, 0.62, 0.075)
		ray_c = Color(0.42, 1.0, 0.68, 0.44)
		arc_c = Color(0.48, 1.0, 0.74, 0.50)
		lbl_c = Color(0.68, 1.0, 0.80, 0.90)
		lbl_txt = "AMBUSH PLOT · ~%d hx (Enemy At Ease)" % roundi(est_r)
	elif mode_s == "ambushed":
		fill_c = Color(1.0, 0.46, 0.28, 0.07)
		ray_c = Color(1.0, 0.58, 0.34, 0.38)
		arc_c = Color(1.0, 0.48, 0.30, 0.46)
		lbl_c = Color(1.0, 0.74, 0.58, 0.88)
		lbl_txt = "BLIND CONTACT · ~%d hx (Ambushed — Probes / ▶)" % roundi(est_r)
	g.draw_colored_polygon(poly, fill_c)
	var left_tip: Vector2 = origin_s + Vector2.from_angle(bearing - half_a) * cone_r_px
	var right_tip: Vector2 = origin_s + Vector2.from_angle(bearing + half_a) * cone_r_px
	g.draw_dashed_line(origin_s, left_tip, ray_c, 1.2, 6.0)
	g.draw_dashed_line(origin_s, right_tip, ray_c, 1.2, 6.0)
	g.draw_arc(origin_s, cone_r_px, bearing - half_a, bearing + half_a, 24, arc_c, 1.4, true)
	var lbl_pos: Vector2 = origin_s + Vector2.from_angle(bearing) * (cone_r_px * 0.62)
	var ib_sz: Vector2 = font.get_string_size(lbl_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	var ib_w: float = ib_sz.x + 10.0
	(g._frame_ship_labels as Array).append({
		"id": "sys:intel_bearing",
		"kind": "intel",
		"anchor": lbl_pos,
		"ring": 6.0,
		"pos": lbl_pos + Vector2(-ib_w * 0.5, -6.0),
		"alt_x": lbl_pos.x + 12.0,
		"text": lbl_txt,
		"w": ib_w,
		"h": 16.0,
		"font_size": 11,
		"color": lbl_c,
		"priority": 35,
		"droppable": false,
	})


func _draw_move_orders(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	if bool(g.replay_mode):
		return
	var blind_col: Color = g.BLIND_AIM_COL
	for s_item in (g.friendlies as Array):
		var s: Dictionary = s_item
		if bool(s.get("probe_queued", false)) and bool(s["alive"]):
			var from_s: Vector2 = mid_screen + (Vector2(s["pos"]) - mid_world) * px
			g.draw_dashed_line(from_s, from_s + Vector2.from_angle(float(s.get("probe_aim", 0.0))) * 60.0, Color(0.4, 0.95, 1.0, 0.8), 1.5, 5.0)
		if bool(s.get("fire_queued", false)) and bool(s["alive"]):
			var aim_at: Dictionary = g._manual_fire_target(s)
			if not aim_at.is_empty():
				var from_f: Vector2 = mid_screen + (Vector2(s["pos"]) - mid_world) * px
				var to_f: Vector2 = mid_screen + (Vector2(aim_at["pos"]) - mid_world) * px
				g.draw_dashed_line(from_f, to_f, Color(1.0, 0.35, 0.3, 0.75), 1.5, 6.0)
				if bool(g._is_blind_point(aim_at)):
					g._draw_aim_cross(to_f, Color(blind_col, 0.75))
	for q_item in (g.queue as Array):
		var q: Dictionary = q_item
		if q.get("kind") != "salvo" or not q.has("blind_point"):
			continue
		var blind_ship: Dictionary = g._ship(str(q.get("shooter", "")))
		if blind_ship.is_empty() or not bool(blind_ship["alive"]):
			continue
		var blind_from: Vector2 = mid_screen + (Vector2(blind_ship["pos"]) - mid_world) * px
		var blind_to: Vector2 = mid_screen + (Vector2(q["blind_point"]) - mid_world) * px
		g.draw_dashed_line(blind_from, blind_to, Color(blind_col, 0.6), 1.5, 6.0)
		g._draw_aim_cross(blind_to, Color(blind_col, 0.7))
	var f_aiming: bool = bool(g.fire_aiming)
	var b_aiming: bool = bool(g.blind_aiming)
	var m_pending: bool = bool(g.move_pending)
	if (f_aiming or b_aiming) and str(g.state) == "plan":
		var aim_screen: Vector2 = Vector2(g.move_end_screen) if m_pending else Vector2(g.map_hover)
		var aim_col: Color = blind_col if b_aiming else Color(1.0, 0.35, 0.3)
		var aimers: Array = []
		if b_aiming:
			for entry_i in (g._launch_group_ships() as Array):
				var entry_d: Dictionary = entry_i
				aimers.append(entry_d["ship"])
		else:
			aimers = g._posture_ships()
		for aimer_i in aimers:
			var aimer: Dictionary = aimer_i
			if aimer.is_empty() or not bool(aimer["alive"]):
				continue
			var aim_from: Vector2 = mid_screen + (Vector2(aimer["pos"]) - mid_world) * px
			g.draw_dashed_line(aim_from, aim_screen, Color(aim_col, 0.9), 1.5, 6.0)
		g._draw_aim_cross(aim_screen, aim_col)
		var aim_world: Vector2 = Vector2(g._screen_to_world(aim_screen))
		var aim_lead: Dictionary = aimers[0] if not aimers.is_empty() else {}
		if not aim_lead.is_empty():
			var aim_range: float = Vector2(aim_lead["pos"]).distance_to(aim_world)
			g.draw_string(font, aim_screen + Vector2(10, -8), "%s%d hexes" % ["BLIND  " if b_aiming or not bool(g._held_any(aim_lead)) else "", int(round(aim_range))], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, aim_col)
		if m_pending:
			return
	if bool(g.probe_aiming) and m_pending:
		var act_p: Dictionary = g._active_friendly()
		if not act_p.is_empty() and act_p.has("pos"):
			var ship_s: Vector2 = mid_screen + (Vector2(act_p["pos"]) - mid_world) * px
			g.draw_dashed_line(ship_s, Vector2(g.move_end_screen), Color(0.4, 0.95, 1.0, 0.9), 1.5, 5.0)
		return
	var col := Color(0.46, 0.92, 0.96) if CicThemeType.active_palette() == "frontier" else Color(0.55, 1.0, 0.62)
	var forms: Dictionary = g.formations
	# Build 261: Formation Cohesion tactical tags near active friendly formations.
	for fid_key in forms.keys():
		var fid_int: int = int(fid_key)
		var f_dict: Dictionary = forms[fid_key]
		var lead_s: Dictionary = g._ship(str(f_dict.get("lead_id", "")))
		if lead_s.is_empty() or bool(g._is_hostile(lead_s)):
			continue
		var coh: Dictionary = g._formation_cohesion(fid_int)
		if int(coh.get("total", 0)) < 2:
			continue
		var anchor_d: Dictionary = f_dict.get("anchor", {})
		if anchor_d.is_empty():
			continue
		var anc_sc: Vector2 = mid_screen + (Vector2(anchor_d["pos"]) - mid_world) * px
		var coh_col: Color = Color(0.52, 0.96, 0.78, 0.82) if bool(coh.get("formed", false)) else Color(1.0, 0.82, 0.36, 0.88)
		var coh_lbl: String = str(coh.get("label", ""))
		if coh_lbl != "" and str(g.map_overlay.preset) != "minimal":
			var coh_sz: Vector2 = font.get_string_size(coh_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
			var coh_w: float = coh_sz.x + 10.0
			(g._frame_ship_labels as Array).append({
				"id": "form:coh:%d" % fid_int,
				"kind": "tactical",
				"anchor": anc_sc,
				"ring": 14.0,
				"pos": anc_sc + Vector2(12.0, 22.0),
				"alt_x": anc_sc.x - coh_w - 12.0,
				"text": coh_lbl,
				"w": coh_w,
				"h": 15.0,
				"font_size": 10,
				"color": coh_col,
				"priority": 38,
				"droppable": true,
				"max_disp": 56.0,
			})
	for entry_m in (g._friendly_move_orders() as Array):
		var m_arr: Array = entry_m
		var h: Dictionary = m_arr[0]
		var fid: int = int(m_arr[1])
		var wps: Array = h.get("waypoints", [])
		var route_pts: Array[Vector2] = [Vector2(h["pos"]), Vector2(h["dest"])]
		for wp_i in wps:
			route_pts.append(Vector2((wp_i as Dictionary)["pos"]))
		var total_dist: float = 0.0
		var leg_count: int = route_pts.size() - 1
		for leg_idx in range(leg_count):
			var p_a_w: Vector2 = route_pts[leg_idx]
			var p_b_w: Vector2 = route_pts[leg_idx + 1]
			total_dist += p_a_w.distance_to(p_b_w)
			var from_sc: Vector2 = mid_screen + (p_a_w - mid_world) * px
			var to_sc: Vector2 = mid_screen + (p_b_w - mid_world) * px
			var seg: Vector2 = to_sc - from_sc
			var seg_len: float = seg.length()
			var leg_alpha: float = 0.85 if leg_idx == 0 else 0.68
			if seg_len > 10.0:
				var vdir: Vector2 = seg / seg_len
				var vperp := Vector2(-vdir.y, vdir.x)
				g.draw_line(from_sc, to_sc, Color(col.r, col.g, col.b, 0.22), 4.0, true)
				g.draw_line(from_sc, to_sc, Color(col.r, col.g, col.b, leg_alpha), 1.7, true)
				var chev: float = clampf(seg_len * 0.14, 7.0, 12.0)
				g.draw_line(to_sc, to_sc - vdir * chev + vperp * (chev * 0.62), Color(col, 0.92), 1.7, true)
				g.draw_line(to_sc, to_sc - vdir * chev - vperp * (chev * 0.62), Color(col, 0.92), 1.7, true)
				if leg_idx == 0:
					var brk_p: Vector2 = from_sc + vdir * minf(16.0, seg_len * 0.22)
					g.draw_line(brk_p + vperp * 7.0, brk_p - vperp * 7.0, Color(col, 0.55), 1.4, true)
			else:
				g.draw_dashed_line(from_sc, to_sc, Color(col, 0.6), 1.5, 8.0)
			if leg_idx < leg_count - 1:
				# Intermediate waypoint node diamond & label (Build 407: draggable + arrival trigger badge)
				var wp_hov: bool = to_sc.distance_to(Vector2(g.map_hover)) <= 14.0
				var r_wp: float = 6.5 if wp_hov else 5.0
				var wp_col: Color = Color(1.0, 0.92, 0.45, 0.98) if wp_hov else Color(col, 0.92)
				g.draw_polyline(PackedVector2Array([to_sc + Vector2(r_wp, 0), to_sc + Vector2(0, r_wp), to_sc + Vector2(-r_wp, 0), to_sc + Vector2(0, -r_wp), to_sc + Vector2(r_wp, 0)]), wp_col, 2.0 if wp_hov else 1.6)
				var wp_act_s: String = str(h.get("dest_action", "")) if leg_idx == 0 else str((wps[leg_idx - 1] as Dictionary).get("action", ""))
				var wp_badge: String = str(g.formation_ops.waypoint_action_badge(wp_act_s)) if g.formation_ops != null and wp_act_s != "" else ""
				var wp_lbl: String = "WP%d [%s]" % [leg_idx + 1, wp_badge] if wp_badge != "" else "WP%d" % (leg_idx + 1)
				g.draw_string(font, to_sc + Vector2(8, -6), wp_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.86, 0.36, 0.94) if wp_badge != "" else Color(col, 0.85))
		var final_dest: Vector2 = route_pts[route_pts.size() - 1]
		var prev_to_final: Vector2 = route_pts[route_pts.size() - 2]
		var final_to_sc: Vector2 = mid_screen + (final_dest - mid_world) * px
		var final_has_facing: bool = bool(h.get("dest_has_facing", false))
		var final_heading: float = float(h.get("dest_facing", 0.0))
		var final_act_s: String = str(h.get("dest_action", ""))
		if not wps.is_empty():
			var last_wp: Dictionary = wps[wps.size() - 1]
			final_has_facing = bool(last_wp.get("has_facing", false))
			final_heading = float(last_wp.get("facing", 0.0))
			final_act_s = str(last_wp.get("action", ""))
		if not final_has_facing:
			final_heading = (final_dest - prev_to_final).angle()
		var final_hov: bool = final_to_sc.distance_to(Vector2(g.map_hover)) <= 14.0
		g._draw_move_marker(final_to_sc, final_heading, final_has_facing, Color(1.0, 0.92, 0.45) if final_hov else col)
		if fid != 0:
			for offset_i in ((forms[fid] as Dictionary).get("offsets", []) as Array):
				var station: Vector2 = mid_screen + (final_dest + (offset_i as Vector2).rotated(final_heading) - mid_world) * px
				g.draw_arc(station, 5.0, 0.0, TAU, 16, Color(col, 0.55), 1.5)
		var final_badge: String = str(g.formation_ops.waypoint_action_badge(final_act_s)) if g.formation_ops != null and final_act_s != "" else ""
		var move_lbl: String = "MOVE %d hx (%d legs)" % [roundi(total_dist), leg_count] if leg_count > 1 else "MOVE %d hx" % roundi(total_dist)
		if final_badge != "":
			move_lbl += " [%s]" % final_badge
		g.draw_string(font, final_to_sc + Vector2(10, -8), move_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.88, 0.40, 0.95) if final_badge != "" else Color(col, 0.88))
	if m_pending:
		var m_start: Vector2 = Vector2(g.move_start_screen)
		var m_end: Vector2 = Vector2(g.move_end_screen)
		var drag: Vector2 = m_end - m_start
		var dragged: bool = drag.length() >= float(g.MOVE_DRAG_MIN)
		var shift_held: bool = Input.is_key_pressed(KEY_SHIFT)
		var prev_col: Color = Color(0.55, 0.95, 1.0) if shift_held else Color(1.0, 1.0, 0.6)
		# Build 407 (Packet 10): Curved Newtonian turn-radius + braking distance + live ETA preview.
		var m_start_w: Vector2 = Vector2(g._screen_to_world(m_start))
		var helms_p: Array = g._move_helms()
		if not helms_p.is_empty():
			var lead_h: Dictionary = helms_p[0] as Dictionary
			var start_w: Vector2 = Vector2(lead_h.get("pos", Vector2.ZERO))
			var start_hdg: float = float(lead_h.get("facing", 0.0))
			if shift_held and lead_h.has("dest") and g.formation_ops != null:
				start_w = g.formation_ops._helm_route_tail(lead_h)
				var prev_tail: Vector2 = Vector2(lead_h.get("pos", start_w))
				var wps_l: Array = lead_h.get("waypoints", [])
				if wps_l.size() >= 2:
					prev_tail = Vector2((wps_l[wps_l.size() - 2] as Dictionary)["pos"])
				elif wps_l.size() == 1:
					prev_tail = Vector2(lead_h["dest"])
				if start_w.distance_to(prev_tail) > 0.1:
					start_hdg = (start_w - prev_tail).angle()
			var to_tgt: Vector2 = m_start_w - start_w
			var dist_w: float = to_tgt.length()
			if dist_w > 0.5:
				var tgt_hdg: float = to_tgt.angle()
				var off_ang: float = absf(wrapf(tgt_hdg - start_hdg, -PI, PI))
				var turn_rate_rad: float = maxf(0.08, deg_to_rad(float(lead_h.get("turn_rate", 18.0))))
				var turn_s: float = off_ang / turn_rate_rad
				var drv_f: float = maxf(0.1, float(g._drive_factor(lead_h)))
				var imp_f: float = maxf(0.1, float(g._remaining_impeller_fraction(lead_h)))
				var max_spd: float = maxf(0.5, float(lead_h.get("max_speed", 6.0)) * drv_f)
				var accel_v: float = maxf(0.08, float(lead_h.get("max_accel", 0.6)) * imp_f * drv_f)
				var cur_spd: float = Vector2(lead_h.get("vel", Vector2.ZERO)).length()
				var turn_lead: float = minf(dist_w * 0.42, maxf(2.5, maxf(cur_spd, max_spd * 0.35) * turn_s * 0.55))
				var ctrl_w: Vector2 = start_w + Vector2.from_angle(start_hdg) * turn_lead
				var curve_pts := PackedVector2Array()
				var steps_c: int = 18
				for ci in range(steps_c + 1):
					var t_c: float = float(ci) / float(steps_c)
					var inv_t: float = 1.0 - t_c
					var pt_w: Vector2 = (inv_t * inv_t) * start_w + (2.0 * inv_t * t_c) * ctrl_w + (t_c * t_c) * m_start_w
					curve_pts.append(mid_screen + (pt_w - mid_world) * px)
				g.draw_polyline(curve_pts, Color(prev_col.r, prev_col.g, prev_col.b, 0.78), 1.8, true)
				# Braking distance marker & live ETA
				var v_peak: float = minf(max_spd, sqrt(accel_v * dist_w))
				var d_brake: float = minf(dist_w * 0.80, (v_peak * v_peak) / (2.0 * accel_v))
				var eta_s: float = turn_s + (2.0 * v_peak / accel_v) + maxf(0.0, dist_w - (v_peak * v_peak) / accel_v) / maxf(0.1, max_spd)
				if dist_w > 4.0 and d_brake > 1.0:
					var brk_t: float = clampf(1.0 - d_brake / dist_w, 0.15, 0.92)
					var inv_b: float = 1.0 - brk_t
					var brk_w: Vector2 = (inv_b * inv_b) * start_w + (2.0 * inv_b * brk_t) * ctrl_w + (brk_t * brk_t) * m_start_w
					var brk_sc: Vector2 = mid_screen + (brk_w - mid_world) * px
					var tan_w: Vector2 = (2.0 * inv_b * (ctrl_w - start_w) + 2.0 * brk_t * (m_start_w - ctrl_w)).normalized()
					var perp_sc := Vector2(-tan_w.y, tan_w.x)
					g.draw_line(brk_sc - perp_sc * 7.0, brk_sc + perp_sc * 7.0, Color(1.0, 0.72, 0.28, 0.92), 2.0, true)
					g.draw_string(font, brk_sc + Vector2(8.0, 4.0), "BRK %dhx" % roundi(d_brake), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.76, 0.34, 0.92))
				var hdg_tag: String = " · HDG %d°" % int(round(rad_to_deg(wrapf(drag.angle(), 0.0, TAU)))) if dragged else ""
				var eta_lbl: String = ("WP + %d hx · ETA +%.0fs%s" % [roundi(dist_w), eta_s, hdg_tag]) if shift_held else ("%d hx · ETA %.0fs · BRK %dhx%s" % [roundi(dist_w), eta_s, roundi(d_brake), hdg_tag])
				g.draw_string(font, m_start + Vector2(12, -10), eta_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, prev_col)
		g._draw_move_marker(m_start, drag.angle(), dragged, prev_col)
		if dragged:
			g.draw_dashed_line(m_start, m_end, Color(prev_col, 0.65), 1.0, 5.0)
	# Build 263: Broadside Fire-Control Readiness & ToT Penetration Callout on active tracked target.
	var cur_st_m: String = str(g.state)
	if cur_st_m == "plan" and not f_aiming and not b_aiming and not bool(g.probe_aiming):
		var act_f: Dictionary = g._active_friendly()
		if not act_f.is_empty() and bool(act_f.get("alive", false)):
			var fc_tgt: Dictionary = g._target_of(act_f)
			if not fc_tgt.is_empty() and bool(fc_tgt.get("alive", false)) and bool(g._ship_holds(act_f, fc_tgt)):
				var fc: Dictionary = g._broadside_fc_summary(fc_tgt)
				var p_msl: int = int(fc.get("planned_msl", 0))
				if p_msl > 0:
					var tgt_sc: Vector2 = mid_screen + (Vector2(fc_tgt["pos"]) - mid_world) * px
					var est_h: int = int(fc.get("est_hits", 0))
					var b_t: int = int(fc.get("bearing_tubes", 0))
					var tot_t: int = int(fc.get("total_tubes", 0))
					var s_tag: String = str(fc.get("sync_tag", "SYNC"))
					var eta_v: float = float(fc.get("eta_s", 0.0))
					var is_sync: bool = bool(fc.get("synchronized", false))
					var fc_col: Color = Color(0.45, 1.0, 0.78, 0.92) if est_h >= 4 else (Color(1.0, 0.84, 0.36, 0.92) if est_h >= 1 else Color(1.0, 0.52, 0.45, 0.88))
					if is_sync:
						g.draw_arc(tgt_sc, 22.0, 0.0, TAU, 28, Color(0.48, 0.94, 1.0, 0.55), 1.5, true)
					var hit_txt: String = "~%d leakers" % est_h if est_h > 0 else "PD HEAVY (~0 leakers)"
					var fc_txt: String = "FC [%s T+%.0fs] · %d/%d tubes · %d msl -> %s" % [s_tag, eta_v, b_t, tot_t, p_msl, hit_txt]
					g.draw_string(font, tgt_sc + Vector2(14, 24), fc_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, fc_col)
	# Build 407 (Packet 10): On-map Firing Solution Ghost when hovering a detected enemy while paused.
	if (cur_st_m == "plan" or cur_st_m == "pause") and not m_pending and not f_aiming and not b_aiming and not bool(g.probe_aiming):
		_draw_paused_firing_solution_ghost(mid_world, mid_screen, px, font)


func _draw_paused_firing_solution_ghost(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	var act_f: Dictionary = g._active_friendly()
	if act_f.is_empty() or not bool(act_f.get("alive", false)):
		return
	var hover_pt: Vector2 = Vector2(g.map_hover)
	if hover_pt == Vector2.ZERO:
		return
	var hit_rad: float = maxf(20.0, 2.4 * px)
	var hov_e: Dictionary = {}
	var best_d: float = hit_rad
	for eh_i in (g.hostiles as Array):
		var eh: Dictionary = eh_i as Dictionary
		if not bool(eh.get("alive", false)) or not bool(g._detected_ship(eh)):
			continue
		var e_sc: Vector2 = mid_screen + (Vector2(eh["pos"]) - mid_world) * px
		var d_sc: float = e_sc.distance_to(hover_pt)
		if d_sc < best_d:
			best_d = d_sc
			hov_e = eh
	if hov_e.is_empty():
		return
	var f_pos: Vector2 = Vector2(act_f["pos"])
	var e_pos: Vector2 = Vector2(hov_e["pos"])
	var f_sc: Vector2 = mid_screen + (f_pos - mid_world) * px
	var tgt_sc: Vector2 = mid_screen + (e_pos - mid_world) * px
	var tb: Dictionary = g._tubes_bearing(act_f, hov_e, float(act_f.get("facing", 0.0)))
	var bear_n: int = int(tb.get("count", 0))
	var tot_n: int = int(tb.get("total", 0))
	var est: Dictionary = g._estimate(act_f, hov_e, maxi(1, bear_n))
	var rng_hx: int = int(est.get("range", roundi(f_pos.distance_to(e_pos))))
	var mql_v: int = int(est.get("mql", 0))
	var hits_v: int = int(est.get("hits", 0))
	var side_s: String = str(est.get("side", "sidewall")).to_upper()
	var on_wedge: bool = bool(est.get("wedge", false))
	var los_blk: bool = is_los_blocked(f_pos, e_pos)
	var msl_spd: float = maxf(0.1, float(g.MISSILE_SPEED))
	var tot_s: float = float(rng_hx) / msl_spd
	var sync_lbl: String = "ToT" if (g.sync_mode_option != null and int(g.sync_mode_option.selected) == 1) else "SYNC"
	# Faint firing-solution ghost sightline
	var line_col: Color = Color(1.0, 0.45, 0.35, 0.55) if (on_wedge or los_blk or bear_n <= 0) else Color(0.42, 0.96, 0.88, 0.55)
	g.draw_dashed_line(f_sc, tgt_sc, line_col, 1.4, 6.0)
	g.draw_arc(tgt_sc, 18.0, 0.0, TAU, 24, Color(line_col.r, line_col.g, line_col.b, 0.65), 1.3, true)
	# Compact Firing Solution Ghost telemetry card
	var e_name: String = str(g._shown_name(hov_e))
	var l0: String = "FIRING SOLUTION · %s (%d hx)" % [e_name, rng_hx]
	var l1: String = "Tubes: %d/%d bearing · ToT %.0fs (%s)" % [bear_n, tot_n, tot_s, sync_lbl]
	var l2: String = "⚠ WEDGE ASPECT — IMPENETRABLE" if on_wedge else ("Aspect: %s · ~%d leakers" % [side_s, hits_v])
	var l3: String = "⚠ LOS / TERRAIN OBSTRUCTED · MQL %d" % mql_v if los_blk else ("LOS: CLEAR · MQL %d" % mql_v)
	var lines: Array[String] = [l0, l1, l2, l3]
	var max_w: float = 190.0
	for ln in lines:
		var sz: Vector2 = font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
		max_w = maxf(max_w, sz.x + 18.0)
	var card_h: float = 64.0
	var g_sz: Vector2 = g.size
	var cx: float = tgt_sc.x + 22.0
	if cx + max_w > g_sz.x - 12.0:
		cx = maxf(12.0, tgt_sc.x - max_w - 22.0)
	var cy: float = clampf(tgt_sc.y - card_h * 0.5, 42.0, maxf(42.0, g_sz.y - card_h - 110.0))
	var card_r := Rect2(cx, cy, max_w, card_h)
	g.draw_rect(card_r, Color(0.04, 0.06, 0.10, 0.90), true)
	g.draw_rect(card_r, Color(line_col.r, line_col.g, line_col.b, 0.85), false, 1.4)
	g.draw_string(font, Vector2(cx + 8.0, cy + 14.0), l0, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.94, 0.97, 1.0))
	g.draw_string(font, Vector2(cx + 8.0, cy + 28.0), l1, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.72, 0.92, 1.0))
	var c2: Color = Color(1.0, 0.44, 0.36) if on_wedge else (Color(0.46, 0.98, 0.72) if hits_v > 0 else Color(1.0, 0.82, 0.38))
	g.draw_string(font, Vector2(cx + 8.0, cy + 42.0), l2, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, c2)
	var c3: Color = Color(1.0, 0.74, 0.32) if los_blk else Color(0.68, 0.82, 0.92)
	g.draw_string(font, Vector2(cx + 8.0, cy + 56.0), l3, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, c3)


func _draw_ping(p: Dictionary, mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	var friendly: bool = str(p["side"]) == "friendly"
	if not friendly and not bool(p["heard"]):
		return
	var age: float = float(g.game_time) - float(p["t0"])
	var reach: float = LightSpeedType.PING_RADIUS_HEXES
	var front: float = LightSpeedType.front_radius(age)
	var centre: Vector2 = mid_screen + (Vector2(p["origin"]) - mid_world) * px
	var base: Color = Color(0.4, 0.95, 1.0) if friendly else Color(1.0, 0.55, 0.3)
	var fade: float = clampf(1.0 - age / (LightSpeedType.echo_seconds(reach) + 3.0), 0.0, 1.0)
	var g_size: Vector2 = g.size
	var v_margin: float = float(g.VIEW_MARGIN)
	var ping_clip: Rect2 = Rect2(-v_margin, -v_margin, g_size.x + 2.0 * v_margin, g_size.y + 2.0 * v_margin)
	var reach_px: float = reach * px
	if VectorVfxType.circle_perimeter_intersects_rect(centre, reach_px, ping_clip):
		g.draw_arc(centre, reach_px, 0.0, TAU, 128, Color(base, 0.15 * fade), 1.0)
	if front < reach:
		var front_px: float = maxf(1.0, front * px)
		if VectorVfxType.circle_perimeter_intersects_rect(centre, front_px, ping_clip):
			g.draw_arc(centre, front_px, 0.0, TAU, 128, Color(base, 0.9 - 0.5 * front / reach), 2.5)
	var label: String = ("PING  " + str(p["emitter_name"])) if friendly else "ENEMY PING"
	if ping_clip.has_point(centre):
		g.draw_string(font, centre + Vector2(8, 14), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(base, 0.9 * fade))


func _replay_ship_screen(snapshot: Dictionary, ship_id: String, center: Vector2, pixels: float, mid_screen: Vector2) -> Vector2:
	for ship_item in (snapshot.get("ships", []) as Array):
		var ship: Dictionary = ship_item
		if str(ship.get("id", "")) == ship_id:
			return mid_screen + (Vector2(ship.get("pos", Vector2.ZERO)) - center) * pixels
	return Vector2(-10000, -10000)


func _replay_ship_entry(snapshot: Dictionary, ship_id: String) -> Dictionary:
	for ship_item in (snapshot.get("ships", []) as Array):
		var ship: Dictionary = ship_item
		if str(ship.get("id", "")) == ship_id:
			return ship
	return {}


func _draw_replay_shimmer(snapshot: Dictionary, ship_id: String, side: String, hits: int, age: float, at: Vector2, replay_px: float) -> void:
	var shim_s: float = float(g.SHIMMER_S)
	if age >= shim_s or hits <= 0 or not (side in ["port", "starboard", "wedge"]):
		return
	var entry: Dictionary = _replay_ship_entry(snapshot, ship_id)
	var live: Dictionary = g._ship(ship_id)
	if entry.is_empty() or live.is_empty() or not bool(entry.get("alive", true)):
		return
	var tons: int = int(g._ship_tons(live))
	var half_len: float = float(g._ship_half_length(tons, float(g._ship_scale(replay_px))))
	g._draw_shimmer(side, tons, at, float(entry.get("facing", 0.0)), half_len, age / shim_s, clampf(float(hits) / 6.0, 0.35, 1.0))


func _replay_missile_screen(snapshot: Dictionary, salvo_id: int, center: Vector2, pixels: float, mid_screen: Vector2) -> Vector2:
	for m_item in (snapshot.get("missiles", []) as Array):
		var missile: Dictionary = m_item
		if int(missile.get("id", -1)) == salvo_id:
			return mid_screen + (Vector2(missile.get("pos", Vector2.ZERO)) - center) * pixels
	return Vector2(-10000, -10000)


func _draw_marquee_box(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	var b_start: Vector2 = Vector2(g.box_start)
	var b_end: Vector2 = Vector2(g.box_end)
	var rect: Rect2 = Rect2(b_start, b_end - b_start).abs()
	var is_rem: bool = Input.is_key_pressed(KEY_ALT) or bool(g.box_press_remove)
	var is_add: bool = (not is_rem) and (Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META) or Input.is_key_pressed(KEY_SHIFT) or bool(g.box_press_toggle))
	var border_col: Color = Color(1.0, 0.62, 0.28, 0.94) if is_rem else (Color(0.38, 1.0, 0.66, 0.94) if is_add else Color(0.35, 0.92, 1.0, 0.94))
	var fill_col := Color(border_col.r, border_col.g, border_col.b, 0.14)
	g.draw_rect(rect, fill_col, true)
	g.draw_rect(rect, border_col, false, 1.75)
	var inside_cnt: int = 0
	for s_item in (g.friendlies as Array):
		var s: Dictionary = s_item
		if not bool(s.get("alive", false)):
			continue
		var sc: Vector2 = mid_screen + (Vector2(s["pos"]) - mid_world) * px
		if rect.has_point(sc):
			inside_cnt += 1
			g.draw_arc(sc, 20.0, 0.0, TAU, 32, border_col, 2.0)
	var tag: String = ("-%d remove" % inside_cnt) if is_rem else (("+%d add" % inside_cnt) if is_add else ("%d ship%s" % [inside_cnt, "" if inside_cnt == 1 else "s"]))
	var badge_pos: Vector2 = rect.end + Vector2(6.0, -4.0)
	g.draw_string(font, badge_pos, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, border_col)


func _draw_bridge_callouts(mid_world: Vector2, mid_screen: Vector2, px: float, view: Rect2, font: Font) -> void:
	var placed_rects: Array = []
	var font_sz: int = 11
	for item in (g.bridge_chatter.active_callouts as Array):
		var c: Dictionary = item
		var sid: String = str(c.get("ship_id", ""))
		var sh: Dictionary = g._ship(sid)
		var wp: Vector2 = Vector2(sh["pos"]) if (not sh.is_empty() and bool(sh.get("alive", false))) else Vector2(c.get("world_pos", Vector2.ZERO))
		var sc: Vector2 = mid_screen + (wp - mid_world) * px
		if not view.grow(80.0).has_point(sc):
			continue
		var age: float = float(c.get("age", 0.0))
		var dur: float = maxf(0.5, float(c.get("duration", 2.6)))
		var fade_in: float = clampf(age / 0.16, 0.0, 1.0)
		var fade_out: float = clampf((dur - age) / 0.55, 0.0, 1.0)
		var alpha: float = minf(fade_in, fade_out)
		if alpha <= 0.02:
			continue
		var drift_y: float = -10.0 * clampf((age - (dur - 0.55)) / 0.55, 0.0, 1.0)
		var txt: String = str(c.get("short_text", ""))
		var sev: String = str(c.get("severity", "order"))
		var accent_col: Color = Color(1.0, 0.36, 0.32) if sev == "critical" else (Color(1.0, 0.78, 0.28) if sev == "warning" else (Color(0.42, 0.92, 1.0) if sev == "combat" else Color(0.54, 0.94, 0.68)))
		var text_sz: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz)
		var pill_w: float = clampf(text_sz.x + 18.0, 74.0, 240.0)
		var pill_h: float = 20.0
		var pill_pos := Vector2(sc.x - pill_w * 0.5, sc.y - 36.0 - pill_h + drift_y)
		var pill_rect := Rect2(pill_pos, Vector2(pill_w, pill_h))
		for _step in range(5):
			var hit_prev: bool = false
			for pr in placed_rects:
				if (pr as Rect2).grow(2.0).intersects(pill_rect):
					pill_rect.position.y = (pr as Rect2).position.y - pill_h - 4.0
					hit_prev = true
					break
			if not hit_prev:
				break
		placed_rects.append(pill_rect)
		var bg_col := Color(0.03, 0.06, 0.10, 0.88 * alpha)
		var brd_col := Color(accent_col.r, accent_col.g, accent_col.b, 0.85 * alpha)
		g.draw_rect(pill_rect, bg_col, true)
		g.draw_rect(Rect2(pill_rect.position, Vector2(3.0, pill_h)), brd_col, true)
		g.draw_rect(pill_rect, Color(brd_col.r, brd_col.g, brd_col.b, 0.55 * alpha), false, 1.0)
		var stem_x: float = clampf(sc.x, pill_rect.position.x + 8.0, pill_rect.end.x - 8.0)
		g.draw_line(Vector2(stem_x, pill_rect.end.y), Vector2(sc.x, minf(sc.y - 16.0, pill_rect.end.y + 8.0)), Color(brd_col.r, brd_col.g, brd_col.b, 0.65 * alpha), 1.0)
		g.draw_string(font, pill_rect.position + Vector2(8.0, 14.0), txt, HORIZONTAL_ALIGNMENT_LEFT, pill_w - 12.0, font_sz, Color(accent_col.r, accent_col.g, accent_col.b, alpha))


func _draw_replay_snapshot(map_h: float, mid_screen: Vector2, _base_px: float, font: Font) -> void:
	var snapshot: Dictionary = g._replay_snapshot()
	var r_time: float = float(g.replay_time)
	if snapshot.is_empty():
		g.draw_string(font, Vector2(30, 40), "Replay snapshot unavailable at T+%.2f" % r_time, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.4, 0.4))
		return
	var replay_mid_screen: Vector2 = mid_screen + Vector2(g.replay_pan)
	var replay_ships: Array = snapshot.get("ships", [])
	var replay_missiles: Array = snapshot.get("missiles", [])
	var frame_points: Array[Vector2] = []
	for fs_item in [g.replay_log.start_snapshot, g.replay_log.end_snapshot]:
		var frame_snapshot: Dictionary = fs_item
		for sh_i in (frame_snapshot.get("ships", []) as Array):
			frame_points.append(Vector2((sh_i as Dictionary).get("pos", Vector2.ZERO)))
		for ms_i in (frame_snapshot.get("missiles", []) as Array):
			frame_points.append(Vector2((ms_i as Dictionary).get("pos", Vector2.ZERO)))
	var replay_center := Vector2.ZERO
	for point in frame_points:
		replay_center += point
	if not frame_points.is_empty():
		replay_center /= float(frame_points.size())
	var max_span: float = 60.0
	for point in frame_points:
		max_span = maxf(max_span, replay_center.distance_to(point) * 2.4)
	var g_size: Vector2 = g.size
	var replay_px: float = minf(g_size.x, map_h) * 0.8 / max_span * float(g.zoom)
	for sh_item in replay_ships:
		var ship: Dictionary = sh_item
		var ship_id: String = str(ship.get("id", ""))
		var live_ship: Dictionary = g._ship(ship_id)
		var color: Color = Color(g._ship_color(live_ship)) if not live_ship.is_empty() else Color(0.7, 0.7, 0.7)
		var screen_pos: Vector2 = replay_mid_screen + (Vector2(ship.get("pos", Vector2.ZERO)) - replay_center) * replay_px
		_draw_replay_ship(ship, screen_pos, color, font, replay_px)
	for cr_item in (snapshot.get("craft", []) as Array):
		var craft: Dictionary = cr_item
		var craft_at: Vector2 = replay_mid_screen + (Vector2(craft.get("pos", Vector2.ZERO)) - replay_center) * replay_px
		var craft_vel: Vector2 = Vector2(craft.get("vel", Vector2.RIGHT))
		var craft_dir: Vector2 = craft_vel.normalized() if craft_vel.length() > 0.001 else Vector2.RIGHT
		var craft_perp: Vector2 = craft_dir.orthogonal()
		var craft_col := Color(0.45, 1.0, 0.6) if str(craft.get("side", "")) == "friendly" else Color(1.0, 0.55, 0.3)
		g.draw_colored_polygon(PackedVector2Array([craft_at + craft_dir * 6.0, craft_at - craft_dir * 4.0 + craft_perp * 4.0, craft_at - craft_dir * 4.0 - craft_perp * 4.0]), craft_col)
	var m_speed: float = float(g.MISSILE_SPEED)
	var host_mid_c: Color = g.HOSTILE_MSL_MID_COL
	var host_coast_c: Color = g.HOSTILE_MSL_COAST_COL
	var frnd_msl_c: Color = g.FRIENDLY_MSL_COL
	var frnd_coast_c: Color = g.FRIENDLY_MSL_COAST_COL
	var host_trail_c: Color = g.HOSTILE_MSL_TRAIL_COL
	var frnd_trail_c: Color = g.FRIENDLY_MSL_TRAIL_COL
	for m_item in replay_missiles:
		var missile: Dictionary = m_item
		var screen_pos: Vector2 = replay_mid_screen + (Vector2(missile.get("pos", Vector2.ZERO)) - replay_center) * replay_px
		var velocity: Vector2 = Vector2(missile.get("vel", Vector2.RIGHT))
		var direction: Vector2 = velocity.normalized() if velocity.length() > 0.001 else Vector2.RIGHT
		var r_perp: Vector2 = direction.rotated(PI / 2.0)
		var r_hostile: bool = str(missile.get("side", "friendly")) == "hostile"
		var r_powered: bool = bool(missile.get("powered", true))
		var color: Color = (host_mid_c if r_powered else host_coast_c) if r_hostile else (frnd_msl_c if r_powered else frnd_coast_c)
		var r_trail: Color = host_trail_c if r_hostile else frnd_trail_c
		var length: float = clampf(5.0 + replay_px * 0.13, 5.0, 19.0)
		var width: float = clampf(2.4 + replay_px * 0.045, 2.4, 7.5)
		if r_powered and not bool(missile.get("drive_exhausted", false)):
			var streak_end: Vector2 = screen_pos - direction * clampf(m_speed * replay_px, 10.0, 70.0)
			g.draw_polyline_colors(PackedVector2Array([streak_end, screen_pos]), PackedColorArray([Color(r_trail, 0.0), Color(r_trail, 0.55)]), clampf(1.2 + replay_px * 0.02, 1.2, 3.0), true)
		var w_eff: float = width * (1.25 if r_hostile else 1.0)
		var poly := PackedVector2Array([screen_pos + direction * length, screen_pos - direction * length * 0.6 + r_perp * w_eff, screen_pos - direction * length * 0.3, screen_pos - direction * length * 0.6 - r_perp * w_eff])
		g.draw_colored_polygon(poly, color)
		var replay_missile_note: String = " PWR %.1fs" % float(missile.get("powered_seconds_remaining", 0.0))
		if bool(missile.get("drive_exhausted", false)):
			replay_missile_note = " EXHAUSTED"
		elif not bool(missile.get("powered", true)):
			replay_missile_note = " A@%.1f" % float(missile.get("activation_time", 0.0))
		g.draw_string(font, screen_pos + Vector2(7, -7), "#%d x%d%s" % [int(missile.get("id", -1)), int(missile.get("n", 0)), replay_missile_note], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)
	for ev_item in (g.replay_log.events as Array):
		var event: Dictionary = ev_item
		var event_time: float = float(event["time"])
		var age: float = r_time - event_time
		if age < 0.0 or age > 1.0:
			continue
		var event_type: String = str(event["type"])
		var payload: Dictionary = event["payload"]
		var fade: float = clampf(1.0 - age, 0.0, 1.0)
		if event_type == "beam_fire":
			var from_pos: Vector2 = _replay_ship_screen(snapshot, str(payload.get("ship_id", "")), replay_center, replay_px, replay_mid_screen)
			var to_pos: Vector2 = _replay_ship_screen(snapshot, str(payload.get("target_id", "")), replay_center, replay_px, replay_mid_screen)
			if from_pos.x > -9000 and to_pos.x > -9000:
				var shooter_entry: Dictionary = _replay_ship_entry(snapshot, str(payload.get("ship_id", "")))
				var shooter_live: Dictionary = g._ship(str(payload.get("ship_id", "")))
				var muzzle: Vector2 = from_pos
				var shooter_half: float = 0.0
				if not shooter_live.is_empty():
					var shooter_tons: int = int(g._ship_tons(shooter_live))
					shooter_half = float(g._ship_half_length(shooter_tons, float(g._ship_scale(replay_px))))
					var shooter_facing: float = float(shooter_entry.get("facing", 0.0))
					var local: Vector2 = (to_pos - from_pos).rotated(-shooter_facing)
					if local.length() > 0.001:
						muzzle = ShipSilhouetteType.place_points(PackedVector2Array([ShipSilhouetteType.muzzle_point(shooter_tons, local.normalized())]), from_pos, shooter_facing, shooter_half)[0]
				for beam_index in range(mini(5, int(payload.get("beams", 1)))):
					var offset := Vector2(0, float(beam_index - 2) * 2.0)
					g.draw_line(muzzle + offset, to_pos + offset, Color(0.3, 0.85, 1.0, fade), 2.0)
				g._draw_muzzle_flash(muzzle, age, shooter_half)
				_draw_replay_shimmer(snapshot, str(payload.get("target_id", "")), str(payload.get("side", "")), int(payload.get("beams", 1)), age, to_pos, replay_px)
		elif event_type == "blast_damage":
			var hit_pos: Vector2 = _replay_ship_screen(snapshot, str(payload.get("ship_id", "")), replay_center, replay_px, replay_mid_screen)
			if hit_pos.x > -9000:
				_draw_replay_shimmer(snapshot, str(payload.get("ship_id", "")), str(payload.get("side", "")), int(payload.get("hits", 1)), age, hit_pos, replay_px)
		elif event_type == "ecm_fire":
			var center_pos: Vector2 = _replay_ship_screen(snapshot, str(payload.get("ship_id", "")), replay_center, replay_px, replay_mid_screen)
			if center_pos.x > -9000:
				for ring_index in range(3):
					g.draw_arc(center_pos, 16.0 + age * 28.0 + ring_index * 9.0, 0.0, TAU, 48, Color(0.75, 0.3, 1.0, fade * 0.7), 2.0)
		elif event_type == "point_defense_fire":
			var center_pos2: Vector2 = _replay_ship_screen(snapshot, str(payload.get("ship_id", "")), replay_center, replay_px, replay_mid_screen)
			if center_pos2.x > -9000:
				var shots: int = mini(12, int(payload.get("boxes", 1)))
				for shot_index in range(shots):
					var angle: float = TAU * float(shot_index) / float(maxi(1, shots)) + age * 5.0
					g.draw_line(center_pos2, center_pos2 + Vector2.from_angle(angle) * 45.0, Color(1.0, 0.75, 0.2, fade), 1.5)
		elif event_type == "missile_activation":
			var missile_pos: Vector2 = _replay_missile_screen(snapshot, int(payload.get("salvo_id", -1)), replay_center, replay_px, replay_mid_screen)
			if missile_pos.x > -9000:
				g.draw_arc(missile_pos, 8.0 + age * 24.0, 0.0, TAU, 32, Color(0.2, 1.0, 0.8, fade), 2.0)
		elif event_type == "countermissile_launch":
			var from_pos2: Vector2 = _replay_ship_screen(snapshot, str(payload.get("ship_id", "")), replay_center, replay_px, replay_mid_screen)
			var to_pos2: Vector2 = _replay_missile_screen(snapshot, int(payload.get("salvo_id", -1)), replay_center, replay_px, replay_mid_screen)
			if from_pos2.x > -9000 and to_pos2.x > -9000:
				g.draw_line(from_pos2, from_pos2.lerp(to_pos2, minf(1.0, age * 2.0)), Color(0.4, 1.0, 1.0, fade), 2.0)
		elif event_type == "missile_impact":
			var target_pos: Vector2 = _replay_ship_screen(snapshot, str(payload.get("target_id", "")), replay_center, replay_px, replay_mid_screen)
			if target_pos.x > -9000:
				g.draw_circle(target_pos, 8.0 + age * 24.0, Color(1.0, 0.35, 0.1, fade * 0.55))
				g.draw_string(font, target_pos + Vector2(12, -14), "-%d HULL" % int(payload.get("hull_damage", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.7, 0.3, fade))
				if int(payload.get("hits", 0)) > 0:
					_draw_replay_shimmer(snapshot, str(payload.get("target_id", "")), str(payload.get("side", "")), int(payload.get("hits", 0)), age, target_pos, replay_px)
		elif event_type == "ship_exploded":
			var blast_pos: Vector2 = _replay_ship_screen(snapshot, str(payload.get("ship_id", "")), replay_center, replay_px, replay_mid_screen)
			if blast_pos.x > -9000:
				var reach: float = float(payload.get("radius", 28.0)) * replay_px
				g.draw_circle(blast_pos, maxf(4.0, reach * 0.35 * minf(1.0, age * 2.0)), Color(1.0, 0.55, 0.15, fade * 0.5))
				g.draw_arc(blast_pos, maxf(6.0, reach * minf(1.0, age * 1.5)), 0.0, TAU, 96, Color(1.0, 0.45, 0.2, fade * 0.85), 2.5)
		elif event_type == "ship_destroyed":
			var target_pos2: Vector2 = _replay_ship_screen(snapshot, str(payload.get("ship_id", "")), replay_center, replay_px, replay_mid_screen)
			if target_pos2.x > -9000:
				g.draw_arc(target_pos2, 12.0 + age * 45.0, 0.0, TAU, 48, Color(1.0, 0.15, 0.05, fade), 4.0)
				g.draw_line(target_pos2 + Vector2(-14, -14), target_pos2 + Vector2(14, 14), Color(1.0, 0.3, 0.1, fade), 3.0)
				g.draw_line(target_pos2 + Vector2(-14, 14), target_pos2 + Vector2(14, -14), Color(1.0, 0.3, 0.1, fade), 3.0)

	var visible_events: Array[Dictionary] = g.replay_log.events_at_or_before(r_time)
	var latest_text: String = "No events yet"
	if not visible_events.is_empty():
		var latest: Dictionary = visible_events[-1]
		latest_text = "T+%.2f  %s" % [float(latest["time"]), str(latest["type"]).replace("_", " ")]
	g.draw_rect(Rect2(10, 10, 460, 58), Color(0.05, 0.02, 0.08, 0.9), true)
	g.draw_string(font, Vector2(22, 34), "REPLAY MODE - SEALED CYCLE %d - NO COMMANDS" % int(g.replay_log.cycle_number), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.8, 0.2))
	g.draw_string(font, Vector2(22, 56), latest_text + "   Drag map to pan; wheel or pinch to zoom", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.9, 0.9, 1.0))


func _draw_replay_ship(ship: Dictionary, screen_pos: Vector2, color: Color, font: Font, replay_px: float) -> void:
	if not bool(ship.get("alive", true)):
		g.draw_circle(screen_pos, 8.0, Color(0.3, 0.3, 0.3))
		g.draw_string(font, screen_pos + Vector2(12, 4), "%s (destroyed)" % str(ship.get("name", "Ship")), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.6, 0.6, 0.6))
		return
	var ship_scale: float = float(g._ship_scale(replay_px))
	var live: Dictionary = g._ship(str(ship.get("id", "")))
	var tons: int = int(g._ship_tons(live)) if not live.is_empty() else 0
	var half_len: float = float(g._ship_half_length(tons, ship_scale))
	_draw_silhouette(tons, screen_pos, float(ship.get("facing", 0.0)), half_len, color)
	g.draw_string(font, screen_pos + Vector2(maxf(12.0, half_len * 0.6 + 6.0), 4), "%s H:%d M:%d" % [str(ship.get("name", "Ship")), int(ship.get("hull", 0)), int(ship.get("magazine", 0))], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, color)


func _draw_dotted_link(a: Vector2, b: Vector2, col: Color) -> void:
	if a.distance_squared_to(b) <= 0.01:
		return
	var g_size: Vector2 = g.size
	var v_margin: float = float(g.VIEW_MARGIN)
	var clip_rect: Rect2 = Rect2(-v_margin, -v_margin, g_size.x + 2.0 * v_margin, g_size.y + 2.0 * v_margin)
	var seg: PackedVector2Array = VectorVfxType.clip_segment_to_rect(a, b, clip_rect)
	if seg.size() < 2:
		return
	g.draw_dashed_line(Vector2(seg[0]), Vector2(seg[1]), col, 2.0, 5.0, false)


func get_light_dir() -> Vector2:
	if _backdrop != null:
		return _backdrop.get_light_dir()
	return Vector2(0.75, -0.55).normalized()


func _draw_background(map_h: float, mid_world: Vector2, px: float) -> void:
	var g_size: Vector2 = g.size
	if _backdrop == null:
		_backdrop = BattlespaceBackdropType.new()
	_backdrop.draw_background(g, g_size, map_h, mid_world, px)


func _paint_star_textures() -> void:
	var st_sz: Vector2i = g.STAR_TEXTURE_SIZE
	var w: int = st_sz.x
	var h: int = st_sz.y
	var img_far := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var img_near := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img_far.fill(Color(0, 0, 0, 0))
	img_near.fill(Color(0, 0, 0, 0))
	for st_item in (g.stars as Array):
		var st: Dictionary = st_item
		var depth: float = float(st["d"])
		var img: Image = img_near if depth >= 0.6 else img_far
		var cx: int = clampi(int(float(st["x"]) * float(w)), 0, w - 1)
		var cy: int = clampi(int(float(st["y"]) * float(h)), 0, h - 1)
		var a: float = clampf(0.3 + 0.6 * depth, 0.25, 0.95)
		var col := Color(1.0, 1.0, 1.0, a)
		var span: int = 1 if float(st["r"]) >= 1.05 else 0
		for dy in range(span + 1):
			for dx in range(span + 1):
				var px_i: int = (cx + dx) % w
				var py_i: int = (cy + dy) % h
				img.set_pixel(px_i, py_i, col)
	g.star_tex_far = ImageTexture.create_from_image(img_far)
	g.star_tex_near = ImageTexture.create_from_image(img_near)


func _draw_scrolling_star_layer(tex: ImageTexture, map_h: float, scroll: Vector2) -> void:
	var g_size: Vector2 = g.size
	if tex == null or g_size.x <= 1.0 or map_h <= 1.0:
		return
	var ox: float = fposmod(-scroll.x, g_size.x)
	var oy: float = fposmod(-scroll.y, map_h)
	g.draw_texture_rect(tex, Rect2(ox - g_size.x, oy - map_h, g_size.x, map_h), false)
	g.draw_texture_rect(tex, Rect2(ox, oy - map_h, g_size.x, map_h), false)
	g.draw_texture_rect(tex, Rect2(ox - g_size.x, oy, g_size.x, map_h), false)
	g.draw_texture_rect(tex, Rect2(ox, oy, g_size.x, map_h), false)


func _paint_nebula() -> ImageTexture:
	var neb_sz: Vector2i = g.NEBULA_TEXTURE_SIZE
	var w: int = neb_sz.x
	var h: int = neb_sz.y
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var aspect: float = 16.0 / 9.0
	for n_item in (g.nebulae as Array):
		var n: Dictionary = n_item
		var col: Color = n["c"]
		var cx: float = float(n["x"]) * float(w)
		var cy: float = float(n["y"]) * float(h)
		var rad: float = float(n["r"]) * float(w)
		var x0: int = maxi(0, int(cx - rad))
		var x1: int = mini(w - 1, int(cx + rad))
		var y0: int = maxi(0, int(cy - rad / aspect))
		var y1: int = mini(h - 1, int(cy + rad / aspect))
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				var dist: float = Vector2(float(x) - cx, (float(y) - cy) * aspect).length() / maxf(1.0, rad)
				var layers: int = 0
				for layer in range(6):
					if dist <= 1.0 - float(layer) * 0.14:
						layers += 1
				if layers == 0:
					continue
				var add: float = 1.0 - pow(1.0 - 0.035, float(layers))
				var under: Color = img.get_pixel(x, y)
				var a: float = under.a + add * (1.0 - under.a)
				var mix_f: float = add / maxf(0.0001, a)
				img.set_pixel(x, y, Color(lerpf(under.r, col.r, mix_f), lerpf(under.g, col.g, mix_f), lerpf(under.b, col.b, mix_f), a))
	return ImageTexture.create_from_image(img)


func _append_trail_batch(who: String, mid_world: Vector2, mid_screen: Vector2, px: float, col: Color, view: Rect2, out_pts: PackedVector2Array, out_cols: PackedColorArray) -> void:
	var tr_dict: Dictionary = g.trails
	if not tr_dict.has(who):
		return
	var t: Array = tr_dict[who]
	var n: int = t.size()
	if n < 2:
		return
	var now_t: float = float(g.game_time)
	var trail_life: float = maxf(1.0, float(g.TRAIL_MAX) * float(g.TRAIL_STEP))
	var vis_life: float = maxf(1.0, trail_life * 0.62)
	var inv_nm1: float = 1.0 / float(n - 1)
	var prev_w: Vector2 = Vector2.INF
	var first_raw: Variant = t[0]
	if first_raw is Vector2:
		prev_w = first_raw as Vector2
	elif first_raw is Dictionary:
		var fv: Variant = (first_raw as Dictionary).get("pos", Vector2.INF)
		prev_w = fv as Vector2 if fv is Vector2 else Vector2.INF
	var prev_s: Vector2 = (mid_screen + (prev_w - mid_world) * px) if prev_w.is_finite() else Vector2.INF
	for i in range(1, n):
		var cur_w: Vector2 = Vector2.INF
		var age_f: float = 1.0
		var cur_raw: Variant = t[i]
		if cur_raw is Vector2:
			cur_w = cur_raw as Vector2
		elif cur_raw is Dictionary:
			var cd: Dictionary = cur_raw as Dictionary
			var cv: Variant = cd.get("pos", Vector2.INF)
			cur_w = cv as Vector2 if cv is Vector2 else Vector2.INF
			if cd.has("t"):
				age_f = clampf(1.0 - (now_t - float(cd["t"])) / vis_life, 0.0, 1.0)
		if not cur_w.is_finite() or not prev_w.is_finite():
			prev_w = cur_w
			prev_s = (mid_screen + (cur_w - mid_world) * px) if cur_w.is_finite() else Vector2.INF
			continue
		var cur_s: Vector2 = mid_screen + (cur_w - mid_world) * px
		var f_tail: float = minf(float(i) * inv_nm1, age_f)
		if f_tail > 0.03 and (view.has_point(prev_s) or view.has_point(cur_s)):
			out_pts.append(prev_s)
			out_pts.append(cur_s)
			out_cols.append(Color(col.r, col.g, col.b, pow(f_tail, 2.5) * 0.55))
		prev_w = cur_w
		prev_s = cur_s


func _append_quad_tri(v0: Vector2, v1: Vector2, v2: Vector2, v3: Vector2, col: Color) -> void:
	var tri_pts: PackedVector2Array = g._batch_tri_pts
	var tri_cols: PackedColorArray = g._batch_tri_cols
	var tri_idx: PackedInt32Array = g._batch_tri_idx
	var base: int = tri_pts.size()
	tri_pts.append(v0)
	tri_pts.append(v1)
	tri_pts.append(v2)
	tri_pts.append(v3)
	tri_cols.append(col)
	tri_cols.append(col)
	tri_cols.append(col)
	tri_cols.append(col)
	tri_idx.append(base)
	tri_idx.append(base + 1)
	tri_idx.append(base + 2)
	tri_idx.append(base)
	tri_idx.append(base + 2)
	tri_idx.append(base + 3)


func _draw_arcs(sh: Dictionary, sc: Vector2, px: float, col: Color) -> void:
	var rad: float = clampf(maxf(28.0 * px, 118.0), 96.0, 260.0)
	var f: float = float(sh["facing"])
	var font: Font = CicThemeType.mono_font()
	var is_frontier: bool = CicThemeType.active_palette() == "frontier"
	var s_data: Dictionary = sh.get("data", {}) if typeof(sh.get("data", null)) == TYPE_DICTIONARY else {}
	var arcs: Dictionary = {}
	for mname in FiringArcsType.MOUNT_SECTORS.keys():
		var spec: Array = FiringArcsType.mount_sector(str(mname), s_data)
		if spec.size() >= 2:
			arcs[mname] = [f + float(spec[0]), float(spec[1])]
	var label_map := {"forward_hammerhead": "BOW", "aft_hammerhead": "STERN", "port_broadside": "PORT", "starboard_broadside": "STBD"}
	var mounts_dict: Dictionary = s_data.get("mounts", {})
	for mname in arcs.keys():
		if not mounts_dict.has(mname):
			continue
		var m: Dictionary = mounts_dict[mname]
		if not (m.has("laser_damage") or m.has("graser_damage") or m.has("missile_tubes") or m.has("missile_launchers")):
			continue
		var arc_entry: Array = arcs[mname]
		var half_deg: float = float(arc_entry[1])
		var ms: String = str(mname)
		var is_broad: bool = (ms == "port_broadside" or ms == "starboard_broadside")
		var arc_col: Color = (Color(0.88, 0.34, 0.27) if is_broad else Color(0.42, 0.88, 0.82)) if is_frontier else (col if is_broad else Color(1.0, 0.80, 0.34))
		if half_deg >= 180.0:
			g.draw_circle(sc, rad * 0.65, Color(arc_col.r, arc_col.g, arc_col.b, 0.08))
			g.draw_arc(sc, rad * 0.65, 0.0, TAU, 56, Color(arc_col.r, arc_col.g, arc_col.b, 0.58), 1.2, true)
			continue
		var arc_r: float = rad if is_broad else rad * 0.72
		var centre: float = float(arc_entry[0])
		var half: float = deg_to_rad(half_deg)
		var pts := PackedVector2Array([sc])
		for i in range(25):
			var a: float = centre - half + (2.0 * half) * float(i) / 24.0
			pts.append(sc + Vector2.from_angle(a) * arc_r)
		g.draw_colored_polygon(pts, Color(arc_col.r, arc_col.g, arc_col.b, 0.14 if is_broad else 0.09))
		var loop := pts.duplicate()
		loop.append(sc)
		g.draw_polyline(loop, Color(arc_col.r, arc_col.g, arc_col.b, 0.72), 1.15, true)
		# Inner 55% & 78% range bands + dense radar-graded degree ticks along both rims
		g.draw_arc(sc, arc_r * 0.55, centre - half, centre + half, 24, Color(arc_col.r, arc_col.g, arc_col.b, 0.34), 1.1, true)
		g.draw_arc(sc, arc_r * 0.78, centre - half, centre + half, 28, Color(arc_col.r, arc_col.g, arc_col.b, 0.22), 1.0, true)
		var tick_steps: int = 16 if is_broad else 10
		for ti in range(1, tick_steps):
			var ta: float = centre - half + (2.0 * half) * float(ti) / float(tick_steps)
			var dir_t := Vector2.from_angle(ta)
			var is_major: bool = (ti % 4 == 0) or (ti == tick_steps / 2)
			var t_len: float = 9.0 if is_major else 4.5
			var t_alpha: float = 0.68 if is_major else 0.38
			g.draw_line(sc + dir_t * (arc_r - t_len), sc + dir_t * arc_r, Color(arc_col.r, arc_col.g, arc_col.b, t_alpha), 1.1 if is_major else 0.9, true)
			if is_broad and (ti % 2 == 0):
				var in_len: float = 6.0 if is_major else 3.5
				g.draw_line(sc + dir_t * (arc_r * 0.55 - in_len), sc + dir_t * (arc_r * 0.55), Color(arc_col.r, arc_col.g, arc_col.b, 0.42), 0.9, true)
		var lbl: String = str(label_map.get(str(mname), str(mname).to_upper()))
		var lp: Vector2 = sc + Vector2.from_angle(centre) * (arc_r - 18.0)
		g.draw_string(font, lp + Vector2(-18.0, 4.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 36.0, 10, Color(arc_col.r, arc_col.g, arc_col.b, 0.94))


func _draw_wedge(sh: Dictionary, sc: Vector2) -> void:
	if not bool(sh.get("alive", false)):
		return
	var is_host_w: bool = bool(g._is_hostile(sh))
	var px_w: float = float(g.last_px)
	var arc_r: float = maxf(20.0, float(g._ship_screen_half_length(sh, px_w)) * 0.94 + 6.0)
	var facing_w: float = float(sh.get("facing", 0.0))
	var is_powered: bool = not bool(sh.get("coast", false)) and not StealthType.is_dark(sh)
	# Build 326 (Pass D): Soft directional flank impeller glow arcs (skipped on live 3D hulls that render real 3D wedges)
	var has_3d_wedge: bool = (g.vector_vfx != null and g.vector_vfx.is_3d_ships_active() and (float(g._ship_screen_half_length(sh, px_w)) * 2.20 >= MODEL3D_MIN_DRAW_LEN_PX))
	if is_powered and not has_3d_wedge and px_w >= 1.2:
		var flk_col: Color = Color(0.95, 0.38, 0.32) if is_host_w else Color(0.32, 0.92, 0.90)
		var flk_half: float = deg_to_rad(46.0)
		for side_sign in [-1.0, 1.0]:
			var fc_a: float = facing_w + side_sign * PI * 0.5
			g.draw_arc(sc, arc_r, fc_a - flk_half, fc_a + flk_half, 18, Color(flk_col.r, flk_col.g, flk_col.b, 0.14), 5.2, true)
			g.draw_arc(sc, arc_r, fc_a - flk_half * 0.88, fc_a + flk_half * 0.88, 16, Color(flk_col.r, flk_col.g, flk_col.b, 0.48), 1.6, true)
	# Build 326 (Pass D): Bow-Wall / Stern-Wall directional crescent shimmer tie-in
	if is_powered and bool(sh.get("bow_wall", false)):
		var bw_h: float = deg_to_rad(32.0)
		g.draw_arc(sc, arc_r + 2.0, facing_w - bw_h, facing_w + bw_h, 14, Color(0.56, 0.96, 1.0, 0.62), 2.4, true)
	if is_powered and bool(sh.get("stern_wall", false)):
		var sw_h: float = deg_to_rad(32.0)
		g.draw_arc(sc, arc_r + 2.0, facing_w + PI - sw_h, facing_w + PI + sw_h, 14, Color(0.56, 0.96, 1.0, 0.56), 2.2, true)
	# Active rolled / rolling impeller wedge barrier highlight
	var covered: String = str(sh.get("wedge_side", ""))
	var rolling: bool = float(sh.get("wedge_roll_left", 0.0)) > 0.0
	var side: String = str(sh.get("wedge_target", "")) if rolling else covered
	if side != "":
		var centre: float = float(g._broadside_angle(sh, side))
		var half: float = deg_to_rad(58.0)
		if rolling:
			for i in range(6):
				var a0: float = centre - half + (2.0 * half) * float(i) / 6.0
				g.draw_arc(sc, arc_r + 2.5, a0, a0 + half / 6.0, 4, Color(1.0, 0.88, 0.42, 0.52), 2.2, true)
		else:
			g.draw_arc(sc, arc_r + 2.5, centre - half, centre + half, 24, Color(1.0, 0.86, 0.36, 0.24), 6.8, true)
			g.draw_arc(sc, arc_r + 2.5, centre - half, centre + half, 24, Color(1.0, 0.95, 0.62, 0.92), 3.0, true)
		# Forward tie-in + Build 412 (Packet 13): Wedge Interposition double deflection arc + crisp cyan +/-35 deg Wedge Shadow Cone.
		if bool(sh.get("wedge_interpose", false)) or str(sh.get("interpose_target_id", "")) != "":
			g.draw_arc(sc, arc_r + 8.0, centre - half * 0.82, centre + half * 0.82, 20, Color(0.55, 0.96, 1.0, 0.72), 1.8, true)
			var shadow_dir: float = wrapf(centre + PI, -PI, PI)
			var cone_h: float = deg_to_rad(35.0)
			var cone_len: float = maxf(arc_r + 18.0, 6.0 * float(g.last_px))
			var c_pts := PackedVector2Array([sc])
			for ci in range(9):
				var ca: float = shadow_dir - cone_h + (2.0 * cone_h) * float(ci) / 8.0
				c_pts.append(sc + Vector2.from_angle(ca) * cone_len)
			g.draw_colored_polygon(c_pts, Color(0.28, 0.92, 1.0, 0.11))
			g.draw_line(sc, c_pts[1], Color(0.45, 0.96, 1.0, 0.55), 1.2, true)
			g.draw_line(sc, c_pts[c_pts.size() - 1], Color(0.45, 0.96, 1.0, 0.55), 1.2, true)
			g.draw_arc(sc, cone_len, shadow_dir - cone_h, shadow_dir + cone_h, 14, Color(0.45, 0.96, 1.0, 0.42), 1.2, true)
	# Build 331: Broken magenta-violet static interference ring on EW-fouled ships
	if float(sh.get("sensors_fouled_until", -1.0)) > float(g.game_time):
		var ew_t: float = float(g.game_time)
		var ew_r: float = arc_r + 12.0 + 1.5 * sin(ew_t * 14.0)
		var ew_col := Color(0.92, 0.44, 1.0, 0.68 + 0.22 * sin(ew_t * 11.0))
		for ei in range(6):
			var ea0: float = float(ei) * (TAU / 6.0) + sin(ew_t * 7.0 + float(ei) * 1.9) * 0.14
			g.draw_arc(sc, ew_r, ea0, ea0 + (TAU / 14.0), 4, ew_col, 1.5, true)


func _draw_range_ring(_s: Dictionary, radius: float, col: Color, label: String, c: Vector2, _mid_world: Vector2, _mid_screen: Vector2, px: float, font: Font) -> void:
	var r_px: float = radius * px
	var g_size: Vector2 = g.size
	var v_margin: float = float(g.VIEW_MARGIN)
	var clip_rect: Rect2 = Rect2(-v_margin, -v_margin, g_size.x + 2.0 * v_margin, g_size.y + 2.0 * v_margin)
	if not VectorVfxType.circle_perimeter_intersects_rect(c, r_px, clip_rect):
		return
	var ring_c: Color = Color(col.r, col.g, col.b, 0.24)
	g.draw_arc(c, r_px, 0.0, TAU, 72, ring_c, 1.0, true)
	for qi in range(4):
		var qa := Vector2.from_angle(float(qi) * PI * 0.5)
		g.draw_line(c + qa * (r_px - 4.0), c + qa * (r_px + 4.0), Color(col.r, col.g, col.b, 0.38), 1.0, true)
	if label != "":
		var lbl_pos: Vector2 = c + Vector2(6.0, -r_px - 4.0)
		if clip_rect.has_point(lbl_pos):
			g.draw_string(font, lbl_pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(col.r, col.g, col.b, 0.68))


func _draw_ghosts(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	var t: float = float(g.time_slider.value)
	var plans := PackedStringArray()
	var fleet_arr: Array = g.fleet
	for s_item in fleet_arr:
		var s: Dictionary = s_item
		plans.append("%d%.3f%.2f%s%s%s" % [int(s["alive"]), float(s["plan_facing"]), float(s["plan_thrust"]), str(s.get("coast", false)), str(s.get("dest", "")) + str(s.get("dest_facing", "")), str(s.get("waypoints", ""))])
	var forms: Dictionary = g.formations
	for fid in forms.keys():
		var f_d: Dictionary = forms[fid]
		var fa: Dictionary = f_d["anchor"]
		plans.append("F%d:%.3f%.2f%s%.1f%s%s" % [int(fid), float(fa["plan_facing"]), float(fa["plan_thrust"]), str(fa.get("coast", false)), float(f_d["spacing"]), str(fa.get("dest", "")) + str(fa.get("dest_facing", "")), str(fa.get("waypoints", ""))])
	var key: String = "%.2f|%d|%d|%d|%d|%s" % [t, (g.missiles as Array).size(), (g.queue as Array).size(), int(g.next_order_id), int(g.next_formation_id) * 100 + forms.size(), "".join(plans)]
	if key != str(g.predict_key):
		var now_us: int = Time.get_ticks_usec()
		var dragging_now: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not (g.predict_val as Dictionary).is_empty()
		if not dragging_now or (now_us - int(g._predict_last_us)) >= 85000:
			g.predict_key = key
			g._predict_last_us = now_us
			var predict_start: int = now_us
			g.predict_val = g._predict(t)
			g.perf_predict_ms = float(Time.get_ticks_usec() - predict_start) / 1000.0
	var pred: Dictionary = g.predict_val
	var pred_pos: Dictionary = pred["pos"]
	var pred_paths: Dictionary = pred["paths"]
	var active_id: String = str((g._active_friendly() as Dictionary).get("id", ""))
	for s_item2 in fleet_arr:
		var s2: Dictionary = s_item2
		var sid: String = str(s2["id"])
		if not pred_pos.has(sid) or not bool(g._detected_ship(s2)):
			continue
		var hostile: bool = bool(g._is_hostile(s2))
		var col: Color = Color(g._ship_color(s2))
		var line := PackedVector2Array()
		for point in (pred_paths[sid] as Array):
			line.append(mid_screen + (Vector2(point) - mid_world) * px)
		if line.size() > 1:
			g.draw_polyline(line, Color(col.r, col.g, col.b, 0.45 if hostile else 0.6), 1.5 if hostile else 2.0)
		var ghost: Vector2 = mid_screen + (Vector2(pred_pos[sid]) - mid_world) * px
		g.draw_circle(ghost, 8.0, Color(col.r, col.g, col.b, 0.35))
		if sid == active_id:
			g.draw_string(font, ghost + Vector2(12, -10), "T+%.1fs" % t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.65))
	for sp in (pred["missiles"] as Array):
		g.draw_circle(mid_screen + (Vector2(sp) - mid_world) * px, 2.5, Color(1, 0.9, 0.2, 0.35))


func _draw_wheel(sc: Vector2, font: Font) -> void:
	var hship: Dictionary = g._helm_ship()
	var wheel_r: float = float(g.WHEEL_R)
	var full_w: bool = bool(g.map_overlay.layer_enabled("wheel_full")) or Vector2(g.map_hover).distance_to(sc) <= wheel_r + 28.0
	var ring_col := Color(0.42, 0.50, 0.58, 0.85 if full_w else 0.28)
	g.draw_arc(sc, wheel_r, 0.0, TAU, 64, ring_col, 1.0)
	var cur_ang: float = float(hship["facing"])
	var plan_ang: float = float(hship["plan_facing"])
	if full_w:
		for deg in range(0, 360, 10):
			var a: float = deg_to_rad(float(deg))
			var is_major: bool = deg % 30 == 0
			var inner: Vector2 = sc + Vector2.from_angle(a) * (wheel_r - (6.0 if is_major else 3.0))
			g.draw_line(inner, sc + Vector2.from_angle(a) * wheel_r, Color(0.6, 0.65, 0.7, 0.85), 1.0)
			if is_major:
				var lbl: Vector2 = sc + Vector2.from_angle(a) * (wheel_r + 14.0)
				g.draw_string(font, lbl + Vector2(-10, 4), "%d" % deg, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.8, 0.84, 0.88, 0.88))
		var plan_deg: int = int(round(fposmod(rad_to_deg(plan_ang), 360.0))) % 360
		g.draw_string(font, sc + Vector2(-30, wheel_r + 30), "planned %d°" % plan_deg, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.9, 0.2))
	else:
		for deg_c in [0, 90, 180, 270]:
			var ac: float = deg_to_rad(float(deg_c))
			g.draw_line(sc + Vector2.from_angle(ac) * (wheel_r - 4.0), sc + Vector2.from_angle(ac) * wheel_r, Color(0.55, 0.68, 0.78, 0.45), 1.0)
	var plan_pt: Vector2 = sc + Vector2.from_angle(plan_ang) * wheel_r
	g.draw_circle(plan_pt, 4.5, Color(1, 0.9, 0.2, 0.92))
	g.draw_line(sc, sc + Vector2.from_angle(cur_ang) * (wheel_r if full_w else wheel_r * 0.78), Color(0.3, 0.8, 1.0, 0.85 if full_w else 0.55), 1.8)
	if full_w or absf(angle_difference(cur_ang, plan_ang)) > 0.03:
		g.draw_line(sc, sc + Vector2.from_angle(plan_ang) * (wheel_r - 8.0), Color(1, 0.9, 0.2, 0.88), 1.8)


func _draw_ship(s: Dictionary, sc: Vector2, col: Color, font: Font, is_host: bool = false, lag_s: float = 0.0, facing_override: float = NAN) -> void:
	if bool(s.get("withdrawn", false)):
		return
	var ship_key: String = str(s["id"])
	var use_facing: float = float(s["facing"]) if is_nan(facing_override) else facing_override
	var store = g.sim_store
	var si_df: int = int(s.get("_soa_i", -1)) if store != null else -1
	if is_nan(facing_override) and _f_state == "exec" and float(g._sim_interp_alpha) < 0.999 and si_df >= 0 and si_df < store.ship_count:
		use_facing = store.interp_ship_facing(si_df, float(g._sim_interp_alpha))
	var lag_note: String = " (-%ds)" % roundi(lag_s) if lag_s >= 1.0 else ""
	var is_alive_s: bool = bool(s.get("alive", false))
	var is_det_s: bool = (not is_host) or bool(g.frame_detected_cache.get(ship_key, false))
	# Build 412 (Packet 13): High-contrast THROAT OPEN badge when selected friendly sits inside enemy's unshielded +/-30 deg bow/stern cone.
	if is_alive_s and is_host and is_det_s and (not TacticalLodClusterType.should_draw_individual_icon(_lod_tier) or _f_sel_ship == ship_key):
		var sel_f: Dictionary = _f_active_fr
		if not sel_f.is_empty() and bool(sel_f.get("alive", false)):
			var to_sel: Vector2 = Vector2(sel_f["pos"]) - Vector2(s["pos"])
			if to_sel.length_squared() > 1.0:
				var rel_a: float = absf(wrapf(to_sel.angle() - use_facing, -PI, PI))
				var bow_open: bool = rel_a <= deg_to_rad(30.0) and not bool(s.get("bow_wall", false))
				var stern_open: bool = rel_a >= deg_to_rad(150.0) and not bool(s.get("stern_wall", false))
				if bow_open or stern_open:
					var t_lbl: String = "THROAT OPEN (BOW)" if bow_open else "THROAT OPEN (STERN)"
					var t_w: float = _cached_str_width(font, t_lbl, 10)
					var t_pos: Vector2 = sc + Vector2(-t_w * 0.5, -24.0)
					g.draw_rect(Rect2(t_pos.x - 4.0, t_pos.y - 10.0, t_w + 8.0, 14.0), Color(0.28, 0.04, 0.02, 0.90), true)
					g.draw_rect(Rect2(t_pos.x - 4.0, t_pos.y - 10.0, t_w + 8.0, 14.0), Color(1.0, 0.78, 0.24, 0.96), false, 1.2)
					g.draw_string(font, t_pos, t_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.90, 0.36, 0.98))
	var use_cad: bool = _f_use_cad
	var use_sprite: bool = _f_use_sprite
	var hit_until_t: float = float(s.get("cad_hit_until_t", -1.0))
	var hit_dur_t: float = maxf(0.05, float(s.get("cad_hit_dur_t", 0.36)))
	var cad_flash: float = clampf((hit_until_t - _f_game_time) / hit_dur_t, 0.0, 1.0)
	var tons_cached: int = int(store.ship_tons[si_df]) if (si_df >= 0 and si_df < store.ship_count) else int(g._ship_tons(s))
	var s_info: Dictionary = _get_ship_static_info(s, ship_key, tons_cached)
	var si_len_c: int = int(s_info["si_len"])
	var cad_hull_frac: float = clampf(float(s["hull"]) / maxf(1.0, float(s["hull_max"])), 0.0, 1.0)
	if si_len_c > 0:
		cad_hull_frac = minf(cad_hull_frac, clampf(float(si_len_c - int(s.get("si_hits", 0))) / float(si_len_c), 0.0, 1.0))
	var hl_unit_c: float = float(s_info["hl_unit"])
	var l_px: float = float(g.last_px)
	if _ship_shudder.has(ship_key):
		var sh_d: Dictionary = _ship_shudder[ship_key] as Dictionary
		var sh_t: float = clampf(float(sh_d["age"]) / maxf(0.01, float(sh_d["dur"])), 0.0, 1.0)
		var sh_amp: float = (1.0 - sh_t) * (1.0 - sh_t) * 2.8 * sin(sh_t * PI * 6.0)
		sc += (sh_d["dir"] as Vector2) * sh_amp
	var sel_ship: String = _f_sel_ship
	if bool(g._is_hulk(s)) or bool(s.get("going_critical", false)):
		var is_crit: bool = bool(s.get("going_critical", false))
		var hulk_tons: int = tons_cached
		var hulk_len: float = hl_unit_c * _f_ship_scale
		var dim := Color(1.0, 0.72, 0.35, 0.96) if is_crit else Color(col.r * 0.55 + 0.15, col.g * 0.55 + 0.15, col.b * 0.55 + 0.15, 0.75)
		if is_host and int(g._id_stage(s)) == int(g.ID_NONE):
			g.draw_colored_polygon(ShipSilhouetteType.diamond(sc, maxf(6.0, hulk_len * 0.7)), Color(dim, 0.4))
		else:
			var fac_hulk: String = _f_fac_h if is_host else _f_fac_f
			if use_sprite:
				if not _submit_sprite_hull(s, hulk_tons, sc, use_facing, hulk_len, dim, fac_hulk, QShipOpsType.is_disguised(s), 0.0, 1.0 if is_crit else cad_flash, 0.15):
					ShipCadRendererType.draw_ship(g, s, hulk_tons, sc, use_facing, hulk_len, dim, fac_hulk, QShipOpsType.is_disguised(s), 0.0, 1.0 if is_crit else cad_flash, 0.15)
			elif use_cad:
				ShipCadRendererType.draw_ship(g, s, hulk_tons, sc, use_facing, hulk_len, dim, fac_hulk, QShipOpsType.is_disguised(s), 0.0, 1.0 if is_crit else cad_flash, 0.15)
			else:
				_draw_silhouette(hulk_tons, sc, use_facing, hulk_len, dim)
			if g.vector_vfx != null:
				g.vector_vfx.draw_hull_breaches(g, s, sc, use_facing, hulk_len)
		var hulk_ring: float = maxf(14.0, hulk_len + 4.0)
		if sel_ship == ship_key:
			g.draw_arc(sc, hulk_ring, 0.0, TAU, 40, Color(1, 1, 1), 1.5)
		var hulk_hov: bool = _f_hover_pt.distance_to(sc) <= maxf(24.0, hulk_ring + 8.0)
		if is_crit or bool(g.map_overlay.show_ship_label(sel_ship == ship_key, hulk_hov)):
			var tag: String = "CRITICAL!" if is_crit else ("captured" if bool(s.get("captured", false)) else ("hulk" if bool(s.get("hulked", false)) else "struck"))
			var h_txt: String = "%s (%s)%s" % [g._shown_name(s), tag, lag_note]
			var h_w: float = _cached_str_width(font, h_txt, 12) + 12.0
			(g._frame_ship_labels as Array).append({
				"id": "hulk:" + ship_key,
				"kind": "ship",
				"is_hulk": true,
				"is_hostile": is_host,
				"selected": sel_ship == ship_key,
				"anchor": sc,
				"ring": hulk_ring,
				"pos": sc + Vector2(hulk_ring + 6.0, 4.0),
				"alt_x": sc.x - hulk_ring - 6.0 - h_w,
				"text": h_txt,
				"w": h_w,
				"h": 18.0,
				"font_size": 12,
				"color": Color(dim, 0.9),
				"priority": 95 if sel_ship == ship_key else (85 if hulk_hov else 50),
			})
		return
	if not is_alive_s:
		if g.vector_vfx != null and bool(g.vector_vfx.has_wreck(ship_key)):
			return
		g.draw_circle(sc, 8.0, Color(0.3, 0.3, 0.3))
		var dead_hov: bool = _f_hover_pt.distance_to(sc) <= 24.0
		if bool(g.map_overlay.show_ship_label(sel_ship == ship_key, dead_hov)):
			var d_txt: String = "%s (destroyed)" % g._shown_name(s)
			var d_w: float = _cached_str_width(font, d_txt, 12) + 12.0
			(g._frame_ship_labels as Array).append({
				"id": "dead:" + ship_key,
				"kind": "ship",
				"is_hulk": true,
				"is_hostile": is_host,
				"selected": sel_ship == ship_key,
				"anchor": sc,
				"ring": 10.0,
				"pos": sc + Vector2(12.0, 4.0),
				"alt_x": sc.x - 12.0 - d_w,
				"text": d_txt,
				"w": d_w,
				"h": 18.0,
				"font_size": 12,
				"color": Color(0.6, 0.6, 0.6),
				"priority": 45,
				"droppable": not dead_hov,
			})
		return
	var ship_scale: float = _f_ship_scale
	var in_lg: bool = _f_lg_set.has(ship_key)
	var id_st_s: int = int(g._id_stage(s)) if is_host else int(g.ID_NAMED)
	if is_host and id_st_s == int(g.ID_NONE):
		var r: float = ship_scale * 0.7
		var mark: PackedVector2Array = ShipSilhouetteType.diamond(sc, r)
		g.draw_colored_polygon(mark, Color(col.r, col.g, col.b, 0.35))
		var mark_closed := mark.duplicate()
		mark_closed.append(mark[0])
		g.draw_polyline(mark_closed, Color(col, 0.95), 1.5, true)
		var mark_ring: float = maxf(14.0, r + 4.0)
		if lag_s >= 1.0:
			g.draw_arc(sc, mark_ring + 2.0, 0.0, TAU, 24, Color(CONTACT_PULSE_COL_FRIENDLY, 0.55), 1.0)
		if sel_ship == ship_key:
			g.draw_arc(sc, mark_ring, 0.0, TAU, 40, Color(1, 1, 1), 1.5)
		if in_lg:
			g.draw_arc(sc, mark_ring + 4.0, 0.0, TAU, 40, Color(1.0, 0.8, 0.2), 2.0)
		var mark_hov: bool = _f_hover_pt.distance_to(sc) <= maxf(24.0, mark_ring + 8.0)
		if bool(g.map_overlay.show_ship_label(sel_ship == ship_key or in_lg, mark_hov)):
			var m_txt: String = str(g._shown_name(s)) + lag_note
			var m_fsize: int = 12 if _f_is_frontier else 14
			var m_w: float = _cached_str_width(font, m_txt, m_fsize) + 12.0
			var m_dx: float = maxf(14.0, mark_ring + 8.0)
			(g._frame_ship_labels as Array).append({
				"id": ship_key,
				"kind": "ship",
				"is_hostile": is_host,
				"selected": sel_ship == ship_key,
				"anchor": sc,
				"ring": mark_ring,
				"pos": sc + Vector2(m_dx, 4.0),
				"alt_x": sc.x - m_dx - m_w,
				"text": m_txt,
				"w": m_w,
				"h": float(m_fsize) + 6.0,
				"font_size": m_fsize,
				"color": col,
				"priority": 100 if sel_ship == ship_key else (90 if mark_hov else (80 if in_lg else 65)),
			})
		return
	var tons: int = tons_cached
	var half_len: float = hl_unit_c * ship_scale
	var is_q_disg: bool = QShipOpsType.is_disguised(s)
	var fac_str: String = _f_fac_h if is_host else _f_fac_f
	var use_zoom_lod: bool = TacticalLodClusterType.should_draw_individual_icon(_lod_tier) or (use_sprite and not is_q_disg and half_len * 2.20 < SPRITE2D_MIN_DRAW_LEN_PX)
	var is_3d_active: bool = (_f_is_3d_active and (half_len * 2.20 >= MODEL3D_MIN_DRAW_LEN_PX))
	var spr_wedge: float = 0.0
	if not bool(s.get("coast", false)) and str(s.get("silent", "loud")) == "loud" and str(s.get("stealth", "off")) == "off":
		var pt_w: float = clampf(float(s.get("plan_thrust", 0.0)), 0.0, 1.0)
		if pt_w > 0.0:
			spr_wedge = lerpf(0.35, 1.0, pt_w)
	if use_zoom_lod:
		var cc_lod: String = str(s_info["class_code"])
		if _f_titanic_vis:
			g.titanic_vfx_layer.add_tactical_icon(sc, use_facing, col, _icon_shape_idx(cc_lod), cad_hull_frac, cc_lod != "STN", 28.0)
		else:
			_draw_tactical_lod_icon(s, tons, sc, use_facing, col, cad_hull_frac)
	elif use_sprite:
		if is_q_disg:
			var merch_spr_tint := Color(0.95, 0.78, 0.38, 0.96) if not is_host else Color(0.92, 0.62, 0.34, 0.96)
			if not _submit_sprite_hull(s, tons, sc, use_facing, half_len, merch_spr_tint, fac_str, true, spr_wedge, cad_flash, cad_hull_frac):
				ShipCadRendererType.draw_ship(g, s, tons, sc, use_facing, half_len, merch_spr_tint, fac_str, true, spr_wedge, cad_flash, cad_hull_frac)
		elif bool(s.get("is_lac_squadron", false)):
			var lac_spr_hl: float = clampf(half_len * 0.72, 5.5, 16.0)
			if not _submit_sprite_hull(s, tons, sc, use_facing, lac_spr_hl, col, fac_str, false, 0.85, cad_flash, cad_hull_frac):
				ShipCadRendererType.draw_ship(g, s, tons, sc, use_facing, lac_spr_hl, col, fac_str, false, 0.85, cad_flash, cad_hull_frac)
		else:
			if not is_3d_active:
				_draw_wedge_glow(s, tons, sc, half_len)
			if _submit_sprite_hull(s, tons, sc, use_facing, half_len, col, fac_str, false, spr_wedge, cad_flash, cad_hull_frac):
				if half_len >= 16.0:
					_draw_sprite_weapon_flashes(s, sc, use_facing, half_len, is_host, l_px)
			else:
				ShipCadRendererType.draw_ship(g, s, tons, sc, use_facing, half_len, col, fac_str, false, spr_wedge, cad_flash, cad_hull_frac)
				if half_len >= 16.0:
					_draw_ship_turrets(s, sc, use_facing, half_len, is_host, l_px)
			# Build 326 (Pass D): Deterministic venting sparks & smoke puffs on crippled ships (<55% hull)
			if cad_hull_frac < 0.55 and l_px >= 2.2:
				var dmg_t: float = _f_game_time
				var s_hash: float = float(absi(hash(ship_key)) % 97) * 0.37
				var fwd_d := Vector2.from_angle(use_facing)
				var rgt_d := Vector2(-fwd_d.y, fwd_d.x)
				var spark_cnt: int = 5 if cad_hull_frac < 0.32 else 3
				for sp_i in range(spark_cnt):
					var ph: float = fmod(dmg_t * (1.35 + float(sp_i) * 0.22) + s_hash + float(sp_i) * 0.41, 1.0)
					var station_off: Vector2 = fwd_d * (half_len * (0.45 - float(sp_i) * 0.24)) + rgt_d * (half_len * (0.14 if sp_i % 2 == 0 else -0.14))
					var drift_p: Vector2 = sc + station_off - fwd_d * (ph * 18.0) + rgt_d * (sin(ph * 6.0 + s_hash) * 4.5)
					var p_a: float = (1.0 - ph) * 0.72
					g.draw_circle(drift_p, 1.5 + ph * 3.8, Color(0.55, 0.52, 0.50, p_a * 0.34))
					if ph < 0.42:
						var sc_col := Color(1.0, 0.72, 0.28, (1.0 - ph / 0.42) * 0.92) if sp_i % 2 == 0 else Color(0.66, 0.94, 1.0, (1.0 - ph / 0.42) * 0.88)
						g.draw_circle(drift_p, 1.6, sc_col)
	elif use_cad:
		var cad_wedge: float = float(g._wedge_strength(s))
		if is_q_disg:
			var merch_tint := Color(0.95, 0.78, 0.38, 0.96) if not is_host else Color(0.92, 0.62, 0.34, 0.96)
			ShipCadRendererType.draw_ship(g, s, tons, sc, use_facing, half_len, merch_tint, fac_str, true, cad_wedge, cad_flash, cad_hull_frac)
		elif bool(s.get("is_lac_squadron", false)):
			var lac_hl: float = clampf(half_len * 0.72, 5.5, 16.0)
			ShipCadRendererType.draw_ship(g, s, tons, sc, use_facing, lac_hl, col, fac_str, false, 0.85, cad_flash, cad_hull_frac)
		else:
			_draw_wedge_glow(s, tons, sc, half_len)
			ShipCadRendererType.draw_ship(g, s, tons, sc, use_facing, half_len, col, fac_str, false, cad_wedge, cad_flash, cad_hull_frac)
			if half_len >= 16.0:
				_draw_ship_turrets(s, sc, use_facing, half_len, is_host, l_px)
	elif is_q_disg:
		var merch_pts: PackedVector2Array = ShipSilhouetteType.place_points(QShipOpsType.merchant_outline(), sc, use_facing, half_len)
		var merch_fill := Color(0.86, 0.70, 0.34, 0.90) if not is_host else Color(0.84, 0.56, 0.30, 0.90)
		g.draw_colored_polygon(merch_pts, merch_fill)
		var merch_closed := merch_pts.duplicate()
		merch_closed.append(merch_pts[0])
		g.draw_polyline(merch_closed, Color(col.r, col.g, col.b, 0.95), 1.4, true)
		var fwd_m := Vector2.from_angle(use_facing)
		g.draw_line(sc + fwd_m * half_len * 0.96, sc + fwd_m * (half_len * 0.96 + maxf(3.0, half_len * 0.2)), Color(1.0, 0.92, 0.62, 0.8), 1.4, true)
	elif bool(s.get("is_lac_squadron", false)):
		var lac_hl2: float = clampf(half_len * 0.72, 5.5, 16.0)
		var lac_pts: PackedVector2Array = ShipSilhouetteType.place_points(ShipSilhouetteType.lac_outline(), sc, use_facing, lac_hl2)
		g.draw_colored_polygon(lac_pts, col)
		var lac_cl := lac_pts.duplicate()
		lac_cl.append(lac_pts[0])
		g.draw_polyline(lac_cl, Color(1.0, 1.0, 1.0, 0.75), 1.1, true)
	elif bool(s.get("clac_carrier", false)):
		_draw_wedge_glow(s, tons, sc, half_len)
		var clac_pts: PackedVector2Array = ShipSilhouetteType.place_points(ShipSilhouetteType.clac_outline(), sc, use_facing, half_len)
		g.draw_colored_polygon(clac_pts, col)
		var clac_cl := clac_pts.duplicate()
		clac_cl.append(clac_pts[0])
		g.draw_polyline(clac_cl, Color(0.55, 0.96, 0.80, 0.85), 1.3, true)
		if half_len >= float(g.IMPELLER_MARK_MIN_PX):
			var bay_pts: PackedVector2Array = ShipSilhouetteType.place_points(ShipSilhouetteType.clac_bay_marks(), sc, use_facing, half_len)
			for bi in range(0, bay_pts.size() - 1, 2):
				g.draw_line(bay_pts[bi], bay_pts[bi + 1], Color(0.10, 0.24, 0.20, 0.85), 1.6, true)
	else:
		_draw_wedge_glow(s, tons, sc, half_len)
		_draw_silhouette(tons, sc, use_facing, half_len, col)
	var show_ship_ovl_s: bool = _f_show_ovl
	if show_ship_ovl_s and not is_3d_active and not use_zoom_lod and g.titanic_vfx_layer != null and bool(g.titanic_vfx_layer.visible) and half_len >= 9.0 and not is_q_disg and not bool(s.get("is_lac_squadron", false)) and not StealthType.is_dark(s):
		var wedge_val: float = float(g._wedge_strength(s))
		if wedge_val > 0.05:
			var is_ot: bool = bool(s.get("overthrust", false))
			var is_roll: bool = float(s.get("wedge_roll_left", 0.0)) > 0.0
			var spd_frac: float = clampf(Vector2(s.get("vel", Vector2.ZERO)).length() / 6.0, 0.0, 1.0)
			var thrust_i: float = (1.02 if is_ot else clampf(0.35 + wedge_val * 0.45 + spd_frac * 0.25, 0.25, 1.0))
			var w_col := Color(1.0, 0.76, 0.36, 0.34) if is_ot else (Color(1.0, 0.50, 0.26, 0.36) if is_host else Color(0.38, 0.88, 1.0, 0.38))
			var w_phase: float = float(g.game_time) + float(ship_key.hash() & 63) * 0.21
			var w_hdr: float = 1.55 if (g.vector_vfx != null and bool(g.vector_vfx.bloom_enabled)) else 1.05
			g.titanic_vfx_layer.add_impeller_wedge(sc, use_facing, half_len, w_col, thrust_i, w_phase, 1.0 if is_roll else 0.0, w_hdr)
	if not use_zoom_lod and g.vector_vfx != null:
		g.vector_vfx.draw_hull_breaches(g, s, sc, use_facing, half_len)
	if cad_hull_frac < 0.84 and half_len >= 12.0:
		_draw_hull_damage_plumes(s, sc, use_facing, half_len, cad_hull_frac)
	# Build 343/386/424: Batched dashed Newtonian drift-vector indicator (hidden below zoom 55)
	if show_ship_ovl_s and lag_s < 1.0 and is_alive_s and not StealthType.is_dark(s):
		var sv: Vector2 = Vector2(s.get("vel", Vector2.ZERO))
		var spd: float = sv.length()
		if spd > 0.35 and absf(wrapf(sv.angle() - use_facing, -PI, PI)) > deg_to_rad(10.0):
			var vdir: Vector2 = sv / spd
			var v_start: float = maxf(6.0, half_len * 0.45)
			var v_end: float = clampf(half_len + 10.0 + spd * 4.5, 18.0, 52.0)
			if v_end > v_start + 6.0:
				var vcol := Color(1.0, 0.54, 0.36, 0.36) if is_host else Color(0.42, 0.90, 1.0, 0.50)
				var segs: int = 3 if (v_end - v_start) < 24.0 else 4
				var step_len: float = (v_end - v_start) / float(segs)
				for di in range(segs):
					_drift_pts.append(sc + vdir * (v_start + float(di) * step_len))
					_drift_pts.append(sc + vdir * (v_start + float(di) * step_len + step_len * 0.60))
					_drift_cols.append(vcol)
				var tip: Vector2 = sc + vdir * v_end
				var v_perp := Vector2(-vdir.y, vdir.x)
				_drift_pts.append(tip)
				_drift_pts.append(tip - vdir * 5.0 + v_perp * 3.0)
				_drift_cols.append(vcol)
				_drift_pts.append(tip)
				_drift_pts.append(tip - vdir * 5.0 - v_perp * 3.0)
				_drift_cols.append(vcol)
	var ring: float = maxf(14.0, half_len + 4.0)
	if show_ship_ovl_s and int(s.get("q_alpha_cycles", 0)) > 0:
		g.draw_arc(sc, ring + 2.5, 0.0, TAU, 36, Color(1.0, 0.86, 0.25, 0.90), 2.0)
	if show_ship_ovl_s and lag_s >= 1.0:
		g.draw_arc(sc, ring + 2.0, 0.0, TAU, 24, Color(CONTACT_PULSE_COL_FRIENDLY, 0.55), 1.0)
	var close_zoom_brackets: bool = (half_len >= 42.0)
	if show_ship_ovl_s and in_lg and not close_zoom_brackets:
		g.draw_arc(sc, ring + (0.0 if use_cad else 4.0), 0.0, TAU, 40, Color(1.0, 0.8, 0.2), 2.0)
	if show_ship_ovl_s and (sel_ship == ship_key or (in_lg and close_zoom_brackets)):
		var is_primary: bool = (sel_ship == ship_key)
		var ret_col := Color(0.56, 0.96, 0.96, 0.96) if is_primary else Color(1.0, 0.80, 0.25, 0.85)
		var ret_glow := Color(ret_col.r, ret_col.g, ret_col.b, 0.24)
		if close_zoom_brackets:
			var fwd_b := Vector2.from_angle(use_facing)
			var right_b := Vector2(-fwd_b.y, fwd_b.x)
			var bx: float = half_len * 0.96 + (8.0 if is_primary else 4.0)
			var by: float = maxf(20.0, half_len * 0.34) + (6.0 if is_primary else 2.0)
			var arm_x: float = clampf(bx * 0.24, 10.0, 26.0)
			var arm_y: float = clampf(by * 0.42, 8.0, 20.0)
			for sx in [-1.0, 1.0]:
				for sy in [-1.0, 1.0]:
					var crn: Vector2 = sc + fwd_b * (sx * bx) + right_b * (sy * by)
					var h_pt: Vector2 = crn - fwd_b * (sx * arm_x)
					var v_pt: Vector2 = crn - right_b * (sy * arm_y)
					g.draw_line(crn, h_pt, ret_glow, 4.5, true)
					g.draw_line(crn, v_pt, ret_glow, 4.5, true)
					g.draw_line(crn, h_pt, ret_col, 1.9, true)
					g.draw_line(crn, v_pt, ret_col, 1.9, true)
			# Build 299: Mockup-style close-zoom sidewall callout bar on selected living friendly warship
			if is_primary and not is_host and bool(s.get("alive", false)) and not is_q_disg and not bool(s.get("is_lac_squadron", false)):
				var sw_down_c: bool = DamageResolverType.sidewalls_down(s)
				var sw_lost_c: Dictionary = s.get("sidewall_lost", {}) as Dictionary
				var pt_c: Array = DamageResolverType.sidewall_track(s, "port")
				var st_c: Array = DamageResolverType.sidewall_track(s, "starboard")
				var p_steps_c: int = maxi(1, pt_c.size() - 1)
				var s_steps_c: int = maxi(1, st_c.size() - 1)
				var p_frac_c: float = 0.0 if sw_down_c else clampf(1.0 - float(mini(int(sw_lost_c.get("port", 0)), p_steps_c)) / float(p_steps_c), 0.0, 1.0)
				var s_frac_c: float = 0.0 if sw_down_c else clampf(1.0 - float(mini(int(sw_lost_c.get("starboard", 0)), s_steps_c)) / float(s_steps_c), 0.0, 1.0)
				var sw_frac_c: float = (p_frac_c + s_frac_c) * 0.5
				var sw_pct_c: int = roundi(sw_frac_c * 100.0)
				var sw_col_c := Color(0.36, 0.92, 0.88, 0.95) if sw_pct_c >= 60 else (Color(0.98, 0.76, 0.28, 0.95) if sw_pct_c >= 30 else Color(0.96, 0.30, 0.28, 0.95))
				var sw_anchor: Vector2 = sc + right_b * (half_len * 0.32) - fwd_b * (half_len * 0.14)
				var sw_elbow: Vector2 = sw_anchor + Vector2(18.0, 22.0)
				var sw_box_p: Vector2 = sw_elbow + Vector2(8.0, -11.0)
				var sw_rect := Rect2(sw_box_p, Vector2(96.0, 22.0))
				g.draw_circle(sw_anchor, 2.6, sw_col_c)
				g.draw_line(sw_anchor, sw_elbow, Color(sw_col_c.r, sw_col_c.g, sw_col_c.b, 0.70), 1.1, true)
				g.draw_line(sw_elbow, Vector2(sw_rect.position.x, sw_elbow.y), Color(sw_col_c.r, sw_col_c.g, sw_col_c.b, 0.70), 1.1, true)
				g.draw_rect(sw_rect, Color(0.03, 0.07, 0.10, 0.86))
				g.draw_rect(sw_rect, Color(sw_col_c.r, sw_col_c.g, sw_col_c.b, 0.65), false, 1.0)
				g.draw_string(font, sw_rect.position + Vector2(6.0, 10.0), "SIDEWALL %d%%" % sw_pct_c, HORIZONTAL_ALIGNMENT_LEFT, 86.0, 9, Color(0.84, 0.96, 0.96, 0.95))
				var sw_bar_bg := Rect2(sw_rect.position + Vector2(6.0, 14.0), Vector2(84.0, 4.0))
				g.draw_rect(sw_bar_bg, Color(0.10, 0.18, 0.22, 0.92))
				g.draw_rect(Rect2(sw_bar_bg.position, Vector2(sw_bar_bg.size.x * sw_frac_c, sw_bar_bg.size.y)), sw_col_c)
		else:
			var ret_r: float = ring + (5.0 if in_lg else 3.0)
			var ret_arm: float = clampf(ret_r * 0.42, 7.0, 16.0)
			for sx in [-1.0, 1.0]:
				for sy in [-1.0, 1.0]:
					var crn := sc + Vector2(sx * ret_r, sy * ret_r)
					var h_pt := crn - Vector2(sx * ret_arm, 0.0)
					var v_pt := crn - Vector2(0.0, sy * ret_arm)
					g.draw_line(crn, h_pt, ret_glow, 4.5, true)
					g.draw_line(crn, v_pt, ret_glow, 4.5, true)
					g.draw_line(crn, h_pt, ret_col, 1.85, true)
					g.draw_line(crn, v_pt, ret_col, 1.85, true)
	var is_sel_s: bool = (sel_ship == ship_key) or in_lg
	var is_hov_s: bool = _f_hover_pt.distance_to(sc) <= maxf(24.0, ring + 8.0)
	var titanic_lod_hide: bool = (_f_fleet_cnt >= 20 and not is_sel_s and not is_hov_s and int(s.get("slot", 1)) != 0 and (l_px < 4.5 or (_f_state == "exec" and _f_fleet_cnt >= 32 and l_px < 12.0 and tons < 1500000)))
	if not titanic_lod_hide and bool(g.map_overlay.show_ship_label(is_sel_s, is_hov_s)):
		var label_dx: float = maxf(16.0, ring + 12.0)
		var q_tag: String = " [MERCH]" if is_q_disg else (" [ALPHA!]" if int(s.get("q_alpha_cycles", 0)) > 0 else "")
		var g_badge: String = ""
		if not is_host:
			var gnum: int = ControlGroupsType.group_of(g.control_groups, ship_key)
			if gnum > 0:
				var is_gl: bool = str((g.group_leads as Dictionary).get(gnum, "")) == ship_key
				g_badge = "[%d%s] " % [gnum, "*" if is_gl else ""]
		var label_col: Color = Color(1.0, 0.82, 0.36) if is_q_disg else (Color(1.0, 0.90, 0.35) if int(s.get("q_alpha_cycles", 0)) > 0 else col)
		var cls_raw: String = str(g._class_label(s)) if (not is_host or id_st_s >= 1) else ""
		var cls_parts: PackedStringArray = cls_raw.split(" ", false)
		var cls_tag: String = cls_parts[cls_parts.size() - 1] if not cls_parts.is_empty() else cls_raw
		var cls_sfx: String = (" · " + cls_tag) if (cls_tag != "" and cls_tag != "?") else ""
		var full_lbl: String = (g_badge + str(g._shown_name(s)) + cls_sfx + q_tag + lag_note).to_upper() if _f_is_frontier else (g_badge + str(g._shown_name(s)) + q_tag + lag_note)
		var f_sz: int = 12 if _f_is_frontier else 14
		var lsz_w: float = _cached_str_width(font, full_lbl, f_sz)
		var pill_w: float = lsz_w + 12.0
		var pill_h: float = float(f_sz) + 6.0
		(g._frame_ship_labels as Array).append({
			"id": ship_key,
			"kind": "ship",
			"anchor": sc,
			"ring": ring,
			"is_hostile": is_host,
			"selected": sel_ship == ship_key,
			"hull_pct": roundi(cad_hull_frac * 100.0),
			"pos": sc + Vector2(label_dx, -maxf(12.0, ring * 0.62) if _f_is_frontier else 4.0),
			"alt_x": sc.x - label_dx - pill_w,
			"text": full_lbl,
			"w": pill_w,
			"h": pill_h,
			"font_size": f_sz,
			"color": label_col,
			"priority": 100 if sel_ship == ship_key else (90 if is_hov_s else (80 if is_sel_s else 60)),
		})
	var stam_v: float = float(s.get("stamina", 100.0))
	if stam_v < 99.9 and bool(g.map_overlay.show_stamina_bar(stam_v, sel_ship == ship_key)):
		g._draw_stamina(s, sc)
	if not is_host and (str(s.get("stealth", "off")) != "off" or str(s.get("silent", "loud")) != "loud"):
		_draw_silence(s, sc, font)
	if use_zoom_lod and not is_sel_s and not is_hov_s:
		return
	var fouled_s: bool = float(s.get("sensors_fouled_until", -1.0)) > _f_game_time
	if fouled_s and (not use_zoom_lod or is_sel_s or is_hov_s):
		var jam_left: int = int(ceil(float(s["sensors_fouled_until"]) - _f_game_time))
		var jam_r: float = ring + 5.5
		var jam_rot: float = _f_game_time * 2.5
		var jam_col := Color(0.84, 0.45, 1.0, 0.85)
		for ji in range(6):
			var ja0: float = jam_rot + float(ji) * (TAU / 6.0)
			g.draw_arc(sc, jam_r, ja0, ja0 + 0.55, 8, jam_col, 1.8)
		var jam_y: float = 46.0 if (not is_host and (StealthType.active(s) or SilentRunningType.mode(s) != "loud")) else 32.0
		if is_sel_s or is_hov_s or l_px >= 8.5:
			g.draw_string(font, sc + Vector2(12, jam_y), "EW JAM %ds" % maxi(1, jam_left), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.88, 0.56, 1.0, 0.95))
	var ewm_raw: String = str(s.get("ew_mode", "passive"))
	var ewm: String = DefenseResolverType.ew_mode(s) if ewm_raw != "passive" else "passive"
	if ewm != "passive" and (not use_zoom_lod or is_sel_s or is_hov_s) and (not is_host or id_st_s >= 2):
		var ew_r: float = ring + 8.5
		var ew_rot: float = _f_game_time * (-1.9 if ewm == "jamming" else 1.7)
		if ewm == "jamming":
			var ej_col := Color(1.0, 0.72, 0.24, 0.76)
			for eji in range(4):
				var ea0: float = ew_rot + float(eji) * (TAU / 4.0)
				g.draw_arc(sc, ew_r, ea0, ea0 + 0.75, 10, ej_col, 1.6)
			if not fouled_s and (is_sel_s or is_hov_s or l_px >= 8.5):
				g.draw_string(font, sc + Vector2(12, 32.0), "JAM +2", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.78, 0.34, 0.92))
			if not is_host and (sel_ship == ship_key or is_hov_s):
				var umb_px: float = DefenseResolverType.EW_UMBRELLA_RANGE * l_px
				if umb_px >= 18.0 and umb_px <= 2600.0:
					var umb_col := Color(1.0, 0.74, 0.26, 0.38)
					var umb_segs: int = 28
					for ui in range(umb_segs):
						var ua0: float = float(ui) * (TAU / float(umb_segs))
						g.draw_arc(sc, umb_px, ua0, ua0 + (TAU / float(umb_segs)) * 0.52, 4, umb_col, 1.35)
					var u_txt: String = "JAM UMBRELLA +1 ECM (%d)" % int(DefenseResolverType.EW_UMBRELLA_RANGE)
					var u_w: float = _cached_str_width(font, u_txt, 10) + 10.0
					var u_pt: Vector2 = sc + Vector2(-umb_px * 0.68, -umb_px * 0.68)
					(g._frame_ship_labels as Array).append({
						"id": "aura:jam:" + ship_key,
						"kind": "aura",
						"anchor": u_pt,
						"ring": 4.0,
						"pos": u_pt,
						"alt_x": sc.x + umb_px * 0.68,
						"text": u_txt,
						"w": u_w,
						"h": 15.0,
						"font_size": 10,
						"color": Color(1.0, 0.80, 0.38, 0.88),
						"priority": 32,
						"droppable": true,
						"max_disp": 72.0,
					})
		elif ewm == "burn_through":
			var eb_col := Color(0.32, 0.90, 1.0, 0.76)
			for ebi in range(2):
				var eb0: float = ew_rot + float(ebi) * PI
				g.draw_arc(sc, ew_r + 1.0, eb0, eb0 + 1.05, 12, eb_col, 1.6)
			if not fouled_s and (is_sel_s or is_hov_s or l_px >= 8.5):
				g.draw_string(font, sc + Vector2(12, 32.0), "BURN", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.45, 0.94, 1.0, 0.92))
	# Build 413 (Packet 14): Active Station Overclock badge on friendlies & Enemy Morale/Resolve badge once classed
	if not is_host:
		if is_sel_s or is_hov_s or l_px >= 12.0:
			var oc_tag: String = g.EngineeringOpsType.active_overclock_tag(s, _f_game_time)
			if not oc_tag.is_empty():
				g.draw_string(font, sc + Vector2(12, -16.0), oc_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.86, 0.42, 0.96))
	elif (is_sel_s or is_hov_s or l_px >= 14.0) and is_alive_s and id_st_s >= int(g.ID_CLASSED) and g.strike_ops != null:
		var m_st: Dictionary = g.strike_ops.enemy_morale_state(s)
		var m_lbl: String = str(m_st.get("label", "FIRM"))
		if is_sel_s or is_hov_s or m_lbl != "FIRM":
			var m_col: Color = m_st.get("color", Color(0.68, 0.80, 0.90)) as Color
			g.draw_string(font, sc + Vector2(12, 44.0), "RES:%s" % m_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(m_col.r, m_col.g, m_col.b, 0.92))
	if not is_host:
		var dmode_raw: String = str(s.get("decoy_mode", "auto"))
		if dmode_raw != "auto" and (is_sel_s or is_hov_s or l_px >= 8.5):
			var dmode_map: String = DefenseResolverType.decoy_mode(s)
			var dec_tag: String = "DEC:HVY" if dmode_map == "heavy" else "DEC:HOLD"
			var dec_col := Color(0.54, 0.88, 1.0, 0.88) if dmode_map == "heavy" else Color(1.0, 0.72, 0.32, 0.90)
			var dec_y: float = 44.0 if (ewm != "passive" or fouled_s) else 32.0
			g.draw_string(font, sc + Vector2(12, dec_y), dec_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, dec_col)
		var dc_tm_map: String = str(s.get("dc_triage_mode", "standard"))
		var soon_rig: int = 999
		if s.has("jury_rigs"):
			var rigs_arr: Array = s["jury_rigs"] as Array
			if not rigs_arr.is_empty():
				var cur_turn_i: int = int(g.turn)
				for rig_m in rigs_arr:
					var rem_t: int = int((rig_m as Dictionary).get("fails_on", 999)) - cur_turn_i
					if rem_t < soon_rig:
						soon_rig = rem_t
		if dc_tm_map != "standard" or soon_rig <= 2:
			var dc_parts: PackedStringArray = PackedStringArray()
			if dc_tm_map == "surge":
				dc_parts.append("DC:SURGE")
			elif dc_tm_map == "stabilize":
				dc_parts.append("DC:STAB")
			if soon_rig <= 2 and soon_rig >= 0:
				dc_parts.append("RIG!%dt" % soon_rig)
			var dc_map_col := Color(1.0, 0.72, 0.28, 0.92) if (dc_tm_map == "surge" or soon_rig <= 2) else Color(0.50, 0.90, 1.0, 0.90)
			g.draw_string(font, sc + Vector2(-12, 32.0), " ".join(dc_parts), HORIZONTAL_ALIGNMENT_RIGHT, -1, 9, dc_map_col)
	# Build 257: Contextual Flagship Command Aura ring (when flagship selected/hovered) & active Command Moment badge.
	if not is_host:
		if show_ship_ovl_s and (sel_ship == ship_key or is_hov_s):
			var faura_d: Dictionary = g._flagship_aura_for(s)
			if bool(faura_d.get("active", false)) and bool(faura_d.get("is_flagship", false)):
				var aura_px: float = OfficerPersonalityType.FLAGSHIP_AURA_RANGE * l_px
				if aura_px >= 18.0 and aura_px <= 2600.0:
					var aura_col := Color(0.98, 0.84, 0.36, 0.34)
					var segs: int = 36
					for ai in range(segs):
						var aa0: float = float(ai) * (TAU / float(segs))
						g.draw_arc(sc, aura_px, aa0, aa0 + (TAU / float(segs)) * 0.52, 4, aura_col, 1.35)
					var albl: String = "FLAG AURA · %s (%d)" % [str(faura_d.get("name", "")).to_upper(), int(OfficerPersonalityType.FLAGSHIP_AURA_RANGE)]
					var a_w: float = _cached_str_width(font, albl, 10) + 10.0
					var a_pt: Vector2 = sc + Vector2(aura_px * 0.68, -aura_px * 0.68)
					(g._frame_ship_labels as Array).append({
						"id": "aura:flag:" + ship_key,
						"kind": "aura",
						"anchor": a_pt,
						"ring": 4.0,
						"pos": a_pt,
						"alt_x": sc.x - aura_px * 0.68 - a_w,
						"text": albl,
						"w": a_w,
						"h": 15.0,
						"font_size": 10,
						"color": Color(1.0, 0.88, 0.44, 0.86),
						"priority": 32,
						"droppable": true,
						"max_disp": 72.0,
					})
		if s.has("cmd_moment"):
			var cm_d: Dictionary = g._active_command_moment(s)
			if not cm_d.is_empty():
				var cm_tag: String = str(cm_d.get("tag", ""))
				if cm_tag != "":
					var cm_y: float = 46.0 if (ewm != "passive" or fouled_s) else 32.0
					g.draw_string(font, sc + Vector2(12, cm_y), cm_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.88, 0.42, 0.95))


func _draw_silhouette(tons: int, centre: Vector2, facing: float, half_len: float, col: Color) -> void:
	var hull: PackedVector2Array = ShipSilhouetteType.placed(tons, centre, facing, half_len)
	g.draw_colored_polygon(hull, Color(col.r, col.g, col.b, 0.9))
	var closed := hull.duplicate()
	closed.append(hull[0])
	g.draw_polyline(closed, Color(1, 1, 1, 0.65), 1.0, true)
	if half_len >= float(g.IMPELLER_MARK_MIN_PX):
		var bars: PackedVector2Array = ShipSilhouetteType.place_points(ShipSilhouetteType.impeller_bars(tons), centre, facing, half_len)
		var bar_col: Color = col.darkened(0.5)
		for i in range(0, bars.size() - 1, 2):
			g.draw_line(bars[i], bars[i + 1], Color(bar_col, 0.9), maxf(1.0, half_len * 0.07), true)
	var fwd := Vector2.from_angle(facing)
	g.draw_line(centre + fwd * half_len, centre + fwd * (half_len + maxf(3.0, half_len * 0.25)), Color(1, 1, 1, 0.75), 1.5, true)


func _draw_wedge_glow(_s: Dictionary, _tons: int, _centre: Vector2, _half_len: float) -> void:
	# Build 269: Removed ship inner glow halo in Battle View for crisp hull readability.
	return


func _draw_silence(s: Dictionary, sc: Vector2, font: Font) -> void:
	if bool(g._is_hostile(s)):
		return
	var g_size: Vector2 = g.size
	var v_margin: float = float(g.VIEW_MARGIN)
	var s_clip := Rect2(-v_margin, -v_margin, g_size.x + 2.0 * v_margin, g_size.y + 2.0 * v_margin)
	var p_range: float = float(g.PASSIVE_SHIP_RANGE)
	var l_px: float = float(g.last_px)
	var sid_sh: String = str(s.get("id", ""))
	if _ship_shudder.has(sid_sh):
		var sh_d: Dictionary = _ship_shudder[sid_sh] as Dictionary
		var sh_t: float = clampf(float(sh_d["age"]) / maxf(0.01, float(sh_d["dur"])), 0.0, 1.0)
		var sh_amp: float = (1.0 - sh_t) * (1.0 - sh_t) * 2.8 * sin(sh_t * PI * 6.0)
		sc += (sh_d["dir"] as Vector2) * sh_amp
	var gt: float = float(g.game_time)
	if StealthType.active(s):
		var steel := Color(0.62, 0.74, 0.86)
		var dark_r: float = float(g._detect_range(p_range, s)) * l_px
		if VectorVfxType.circle_perimeter_intersects_rect(sc, dark_r, s_clip):
			g.draw_arc(sc, dark_r, 0.0, TAU, 96, Color(steel, 0.28), 1.0)
		if StealthType.is_dark(s):
			g.draw_string(font, sc + Vector2(12, 32), "DARK", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(steel, 0.95))
		else:
			var wake_step: Dictionary = StealthType.next_step(s, gt)
			g.draw_string(font, sc + Vector2(12, 32), "WAKING: %s in %d s" % [str(wake_step.get("what", "")), int(ceil(float(wake_step.get("left", 0.0))))], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.72, 0.2, 0.9))
		return
	if SilentRunningType.mode(s) == "loud":
		return
	var violet := Color(0.72, 0.62, 1.0)
	if SilentRunningType.is_silent(s):
		var sil_r: float = SilentRunningType.detect_range(p_range, s) * l_px
		if VectorVfxType.circle_perimeter_intersects_rect(sc, sil_r, s_clip):
			g.draw_arc(sc, sil_r, 0.0, TAU, 96, Color(violet, 0.18), 1.0)
		g.draw_string(font, sc + Vector2(12, 32), "SILENT", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(violet, 0.9))
	else:
		g.draw_string(font, sc + Vector2(12, 32), "GOING LOUD %d s" % int(ceil(SilentRunningType.wake_left(s, gt))), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.72, 0.2, 0.9))


# ---------- Mockup Close-Up VFX: Broadside Missile Eruption & Tracking Turrets ----------

func _draw_missile_launch_eruption(m: Dictionary, ms: Vector2, missile_dir: Vector2, mid_world: Vector2, mid_screen: Vector2, px: float, launch_age: float, col: Color) -> void:
	if _frame_launch_eruptions >= MAX_LAUNCH_ERUPTIONS:
		return
	_frame_launch_eruptions += 1
	var is_pod_w: bool = bool(m.get("pod_wave", false))
	var shooter_v: Variant = m.get("shooter", {})
	var shooter: Dictionary = shooter_v as Dictionary if shooter_v is Dictionary else {}
	if is_pod_w and not m.has("launch_origin"):
		return
	if not is_pod_w and shooter.is_empty():
		return
	var origin_w: Vector2 = Vector2(m["launch_origin"]) if m.has("launch_origin") else Vector2(shooter.get("pos", Vector2.ZERO))
	var origin_s: Vector2 = mid_screen + (origin_w - mid_world) * px
	var out_dir: Vector2 = Vector2(m.get("launch_out_dir", missile_dir))
	if out_dir.length_squared() < 0.0001:
		out_dir = missile_dir
	else:
		out_dir = out_dir.normalized()
	var fwd := Vector2(-out_dir.y, out_dir.x) if is_pod_w else Vector2(cos(float(shooter.get("facing", 0.0))), sin(float(shooter.get("facing", 0.0))))
	var half_len: float = clampf(px * 2.4, 6.0, 20.0) if is_pod_w else float(g._ship_screen_half_length(shooter, px))
	var fade: float = clampf(1.0 - launch_age / 2.6, 0.0, 1.0)
	var pod_orig_arr: Array = m.get("pod_origins", []) as Array if is_pod_w else []
	var has_pod_origins: bool = is_pod_w and not pod_orig_arr.is_empty()
	var sub_count: int = mini(pod_orig_arr.size(), 12) if has_pod_origins else clampi(int(m.get("n", 4)), 2, 6)
	var spread_len: float = clampf(px * 2.2, 4.0, 22.0) if is_pod_w else clampf(half_len * 0.62, 6.0, 48.0)
	var kick_dist: float = clampf(px * 1.8 + 10.0, 10.0, 36.0) if is_pod_w else clampf(half_len * 0.95 + 14.0, 14.0, 72.0)
	var port_out_off: float = clampf(px * 0.4, 1.5, 6.0) if is_pod_w else clampf(half_len * 0.24, 3.0, 22.0)
	var use_gpu_smoke: bool = g.titanic_vfx_layer != null and bool(g.titanic_vfx_layer.visible)
	var smoke_outer_hw: float = clampf(1.2 + px * 0.0275, 1.2, 3.2)
	var smoke_core_hw: float = clampf(0.6 + px * 0.015, 0.6, 1.6)
	var smoke_outer_c := Color(0.76, 0.82, 0.88, 0.16 * fade)
	var smoke_core_c := Color(0.90, 0.93, 0.96, 0.30 * fade)
	for si in range(sub_count):
		var u: float = (float(si) / float(maxi(1, sub_count - 1))) - 0.5
		var port_s: Vector2
		if has_pod_origins:
			var p_idx: int = int(floor(float(si) * float(pod_orig_arr.size()) / float(maxi(1, sub_count))))
			p_idx = clampi(p_idx, 0, pod_orig_arr.size() - 1)
			port_s = mid_screen + (Vector2(pod_orig_arr[p_idx]) - mid_world) * px
		else:
			port_s = origin_s + fwd * (u * spread_len) + out_dir * port_out_off
		var fan_angle: float = u * (0.24 if has_pod_origins else 0.45)
		var port_out: Vector2 = out_dir.rotated(fan_angle)
		var eff_kick: float = minf(kick_dist, maxf(4.0, port_s.distance_to(ms) * 0.42)) if has_pod_origins else kick_dist
		var p1: Vector2 = port_s + port_out * eff_kick
		var p2: Vector2 = ms - missile_dir * clampf(eff_kick * 0.65, 4.0, 42.0) + port_out * (eff_kick * 0.25)
		var pts := PackedVector2Array()
		var steps: int = 12
		pts.resize(steps + 1)
		for k in range(steps + 1):
			var t: float = float(k) / float(steps)
			var it: float = 1.0 - t
			var bp: Vector2 = it * it * it * port_s + 3.0 * it * it * t * p1 + 3.0 * it * t * t * p2 + t * t * t * ms
			pts[k] = bp
			if k > 0:
				_append_ribbon_seg(pts[k - 1], bp, smoke_outer_hw, smoke_outer_c)
				_append_ribbon_seg(pts[k - 1], bp, smoke_core_hw, smoke_core_c)
		# Turbulent GPU vapor puffs along the curved turn-in wake
		var puff_k_step: int = 2 if (sub_count > 3 or _frame_launch_puffs > 120) else 1
		for k in range(1, steps, puff_k_step):
			if use_gpu_smoke and _frame_launch_puffs >= 260:
				break
			var puff_t: float = float(k) / float(steps)
			var pr: float = clampf((1.0 - puff_t * 0.35) * (3.6 + launch_age * 3.8), 2.8, 18.0)
			if use_gpu_smoke:
				var puff_seed: float = float(int(m.get("id", 0)) * 7 + si * 13 + k) * 0.71
				var ember_k: float = clampf((1.0 - launch_age / 0.95) * (1.0 - puff_t * 0.62), 0.0, 0.85)
				var smoke_col := Color(0.88, 0.90, 0.93, 0.48 * fade * (1.0 - puff_t * 0.32)).lerp(Color(0.68, 0.74, 0.82, 0.38 * fade), puff_t * 0.5)
				g.titanic_vfx_layer.add_smoke_puff(pts[k], pr * 1.55, puff_seed, smoke_col, clampf(0.16 + launch_age * 0.30, 0.0, 0.94), puff_seed, ember_k)
				_frame_launch_puffs += 1
			else:
				g.draw_circle(pts[k], pr, Color(0.84, 0.88, 0.92, 0.18 * fade * (1.0 - puff_t * 0.35)))
		# Tube-launch directional starburst flare at the broadside port during first 0.75s
		if launch_age < 0.75:
			var fl_a: float = clampf(1.0 - launch_age / 0.75, 0.0, 1.0)
			var fl_r: float = clampf(half_len * 0.18, 3.2, 12.5) * fl_a
			if use_gpu_smoke:
				g.titanic_vfx_layer.add_fireball(port_s, fl_r * 2.4, float(si) * 0.9, Color(1.0, 0.86, 0.56, 0.96 * fl_a), 1.0 - fl_a, float(si) * 3.7, 2.3, 2.0)
			else:
				g.draw_circle(port_s, fl_r * 2.0, Color(1.0, 0.55, 0.18, 0.40 * fl_a))
				g.draw_circle(port_s, fl_r, Color(1.0, 0.96, 0.84, 0.94 * fl_a))
			var sp_side := Vector2(-port_out.y, port_out.x)
			g.draw_line(port_s - port_out * (fl_r * 0.5), port_s + port_out * (fl_r * 2.8), Color(1.0, 0.94, 0.76, 0.88 * fl_a), maxf(1.2, fl_r * 0.24), true)
			g.draw_line(port_s - sp_side * (fl_r * 1.15), port_s + sp_side * (fl_r * 1.15), Color(1.0, 0.86, 0.56, 0.72 * fl_a), maxf(1.0, fl_r * 0.18), true)
		# Individual streaking micro-missile dart near the front of the curve
		if launch_age < 1.35:
			var tip_p: Vector2 = pts[steps - 1]
			var tip_delta: Vector2 = pts[steps] - pts[steps - 2]
			var tip_d: Vector2 = tip_delta.normalized() if tip_delta.length_squared() > 0.0001 else missile_dir
			g.draw_line(tip_p - tip_d * 5.0, tip_p + tip_d * 4.0, Color(col, 0.92 * fade), 1.8, true)


# Lightweight directional muzzle flashes & PD intercept tracers for painted ship sprites
# (avoids stamping flat vector turret circles over already-detailed painted hull artwork).
func _draw_sprite_weapon_flashes(s: Dictionary, sc: Vector2, facing: float, half_len: float, is_host: bool, px: float) -> void:
	var sid: String = str(s.get("id", ""))
	var fwd := Vector2(cos(facing), sin(facing))
	var right := Vector2(-fwd.y, fwd.x)
	var ship_w: Vector2 = Vector2(s.get("pos", Vector2.ZERO))
	var mid_world: Vector2 = Vector2(g.last_mid_world)
	var mid_screen: Vector2 = Vector2(g.last_mid_screen)
	var use_gpu_fx: bool = g.titanic_vfx_layer != null and bool(g.titanic_vfx_layer.visible)
	var base_r: float = clampf(half_len * 0.14, 3.2, 12.0)

	# 1. Active multi-barrel broadside muzzle starbursts along the firing flank (pre-indexed O(1))
	var beam_drawn: int = 0
	var ship_beams: Array = _frame_beams_by_ship.get(sid, [])
	for fx_v in ship_beams:
		if beam_drawn >= 3:
			break
		var fx: Dictionary = fx_v
		var t_sh: Dictionary = fx.get("to", {}) as Dictionary
		if t_sh.is_empty():
			continue
		var flash_a: float = clampf(1.0 - float(fx.get("age", 0.0)) / maxf(0.05, float(fx.get("duration", 0.4))), 0.0, 1.0)
		if flash_a <= 0.04:
			continue
		var to_t: Vector2 = (Vector2(t_sh.get("pos", Vector2.ZERO)) - ship_w).normalized()
		if to_t.length_squared() < 0.0001:
			to_t = fwd
		var side_sign: float = 1.0 if to_t.dot(right) >= 0.0 else -1.0
		var is_graser: bool = bool(fx.get("graser", false))
		var is_et: bool = bool(fx.get("energy_torpedo", false))
		var fcol := Color(0.95, 0.45, 1.0, 0.95 * flash_a) if is_et else (Color(1.0, 0.88, 0.42, 0.95 * flash_a) if is_graser else Color(0.55, 0.94, 1.0, 0.95 * flash_a))
		var core_col := Color(1.0, 0.99, 0.94, 0.96 * flash_a)
		var turret_n: int = clampi(int(fx.get("count", 2)), 2, 4) if half_len >= 18.0 else 2
		var perp_t := Vector2(-to_t.y, to_t.x)
		var in_chase: bool = absf(to_t.dot(fwd)) > 0.78
		for ti in range(turret_n):
			var u: float = (float(ti) / float(maxi(1, turret_n - 1))) - 0.5
			var muz_s: Vector2
			if in_chase:
				var end_sign: float = 1.0 if to_t.dot(fwd) >= 0.0 else -1.0
				muz_s = sc + fwd * (end_sign * half_len * 0.78) + right * (u * half_len * 0.28)
			else:
				muz_s = sc + right * (side_sign * half_len * 0.19) + fwd * (u * half_len * 0.54)
			var tr_r: float = base_r * (0.85 + 0.20 * float((ti + beam_drawn) % 2)) * flash_a
			if use_gpu_fx:
				g.titanic_vfx_layer.add_fireball(muz_s, tr_r * 2.15, to_t.angle(), fcol, 1.0 - flash_a, float((sid.hash() + ti * 17) & 63), 2.25, 2.0)
			else:
				g.draw_circle(muz_s, tr_r * 1.35, Color(fcol.r, fcol.g, fcol.b, 0.42 * flash_a))
			g.draw_circle(muz_s, tr_r * 0.52, core_col)
			# Crisp directional muzzle-cone flare & star-spike cross
			g.draw_line(muz_s - to_t * (tr_r * 0.45), muz_s + to_t * (tr_r * 3.1), fcol, maxf(1.2, tr_r * 0.28), true)
			g.draw_line(muz_s - perp_t * (tr_r * 1.25), muz_s + perp_t * (tr_r * 1.25), Color(core_col.r, core_col.g, core_col.b, 0.78 * flash_a), maxf(1.0, tr_r * 0.16), true)
		beam_drawn += 1

	# 2. Build 331: Rapid laser-cluster PD strobe web — tiny laser beams lancing out at missiles (pre-indexed O(1))
	var pd_drawn: int = 0
	var ship_pds: Array = _frame_pds_by_ship.get(sid, [])
	var pd_glow_pts := PackedVector2Array()
	var pd_glow_cols := PackedColorArray()
	var pd_core_pts := PackedVector2Array()
	var pd_core_cols := PackedColorArray()
	var pd_diam_pts := PackedVector2Array()
	var pd_diam_cols := PackedColorArray()
	for pfx_v in ship_pds:
		if pd_drawn >= 6:
			break
		var pfx: Dictionary = pfx_v
		var pfx_age: float = float(pfx.get("age", 0.0))
		var pfx_dur: float = maxf(0.10, float(pfx.get("duration", 0.75)))
		if pfx_age > pfx_dur:
			continue
		var pd_aim_w: Vector2 = Vector2(pfx["target_pos"]) if pfx.has("target_pos") else Vector2.INF
		var aim_d: Vector2 = fwd if pd_aim_w == Vector2.INF else (pd_aim_w - ship_w).normalized()
		if aim_d.length_squared() < 0.0001:
			aim_d = fwd
		var side_pd: float = 1.0 if aim_d.dot(right) >= 0.0 else -1.0
		var perp_pd := Vector2(-aim_d.y, aim_d.x)
		var cluster_n: int = clampi(3 if half_len >= 18.0 else 2, 2, 5)
		var beam_cnt: int = clampi(maxi(5, int(pfx.get("shots", 2)) * 2), 5, 14)
		var pd_kills: int = int(pfx.get("kills", 0))
		var max_pd_px: float = maxf(65.0, half_len * 5.2)
		var base_tgt_s: Vector2 = sc + aim_d * clampf(half_len * 3.6, 36.0, 140.0)
		if pd_aim_w != Vector2.INF and px > 0.001:
			var raw_tgt_s: Vector2 = mid_screen + (pd_aim_w - mid_world) * px
			var raw_d: float = sc.distance_to(raw_tgt_s)
			if raw_d >= 16.0 and raw_d <= max_pd_px:
				base_tgt_s = raw_tgt_s
			elif raw_d > max_pd_px:
				base_tgt_s = sc + aim_d * max_pd_px
		var pd_rng := RandomNumberGenerator.new()
		pd_rng.seed = absi(int(pfx.get("seed", 1337)))
		var glow_base := Color(0.45, 0.96, 1.0) if not is_host else Color(1.0, 0.72, 0.32)
		for bi in range(beam_cnt):
			var lat_off: float = pd_rng.randf_range(-24.0, 24.0)
			var dep_off: float = pd_rng.randf_range(-18.0, 18.0)
			var p_start: float = float(bi % 5) * 0.11
			var p_len: float = 0.24
			if pfx_age < p_start or pfx_age > p_start + p_len:
				continue
			var lt_p: float = clampf((pfx_age - p_start) / p_len, 0.0, 1.0)
			var ba: float = sin(lt_p * PI)
			if ba <= 0.06:
				continue
			var cu_idx: int = bi % cluster_n
			var cu: float = (float(cu_idx) / float(maxi(1, cluster_n - 1))) - 0.5
			var mount_s: Vector2 = sc + fwd * (0.20 * half_len + cu * half_len * 0.50) + right * (side_pd * half_len * 0.16)
			var muz_p: Vector2 = mount_s + aim_d * clampf(half_len * 0.07, 2.0, 7.0)
			var tip_s: Vector2 = base_tgt_s + perp_pd * lat_off + aim_d * dep_off
			pd_glow_pts.append(muz_p)
			pd_glow_pts.append(tip_s)
			pd_glow_cols.append(Color(glow_base.r, glow_base.g, glow_base.b, 0.52 * ba))
			pd_core_pts.append(muz_p)
			pd_core_pts.append(tip_s)
			pd_core_cols.append(Color(1.0, 1.0, 0.96, 0.96 * ba))
			# Tiny hull laser-cluster turret pinhole flash
			g.draw_circle(muz_p, maxf(1.5, base_r * 0.34) * ba, Color(1.0, 0.98, 0.92, 0.92 * ba))
			# Crisp 4-point diamond intercept burst where PD kills a missile
			if bi < pd_kills:
				var dr_p: float = clampf(5.5 * ba + 2.0, 2.5, 8.0)
				var dcol_p := Color(1.0, 0.98, 0.90, 0.96 * ba)
				var dcol_g := Color(glow_base.r, glow_base.g, glow_base.b, 0.85 * ba)
				pd_diam_pts.append(tip_s + Vector2(-dr_p, 0.0))
				pd_diam_pts.append(tip_s + Vector2(dr_p, 0.0))
				pd_diam_cols.append(dcol_g)
				pd_diam_pts.append(tip_s + Vector2(0.0, -dr_p))
				pd_diam_pts.append(tip_s + Vector2(0.0, dr_p))
				pd_diam_cols.append(dcol_g)
				var cr_p: float = dr_p * 0.45
				pd_diam_pts.append(tip_s + Vector2(0.0, -cr_p))
				pd_diam_pts.append(tip_s + Vector2(cr_p, 0.0))
				pd_diam_cols.append(dcol_p)
				pd_diam_pts.append(tip_s + Vector2(cr_p, 0.0))
				pd_diam_pts.append(tip_s + Vector2(0.0, cr_p))
				pd_diam_cols.append(dcol_p)
				pd_diam_pts.append(tip_s + Vector2(0.0, cr_p))
				pd_diam_pts.append(tip_s + Vector2(-cr_p, 0.0))
				pd_diam_cols.append(dcol_p)
				pd_diam_pts.append(tip_s + Vector2(-cr_p, 0.0))
				pd_diam_pts.append(tip_s + Vector2(0.0, -cr_p))
				pd_diam_cols.append(dcol_p)
				g.draw_circle(tip_s, maxf(1.8, 3.6 * ba), Color(1.0, 0.88, 0.50, 0.90 * ba))
		pd_drawn += 1
	if not pd_glow_pts.is_empty():
		g.draw_multiline_colors(pd_glow_pts, pd_glow_cols, 2.8)
		g.draw_multiline_colors(pd_core_pts, pd_core_cols, 1.1)
	if not pd_diam_pts.is_empty():
		g.draw_multiline_colors(pd_diam_pts, pd_diam_cols, 1.4)


func _draw_ship_turrets(s: Dictionary, sc: Vector2, facing: float, half_len: float, is_host: bool, px: float) -> void:
	var sid: String = str(s.get("id", ""))
	var fwd := Vector2(cos(facing), sin(facing))
	var right := Vector2(-fwd.y, fwd.x)
	var ship_w: Vector2 = Vector2(s.get("pos", Vector2.ZERO))
	var mid_world: Vector2 = Vector2(g.last_mid_world)
	var mid_screen: Vector2 = Vector2(g.last_mid_screen)
	# Resolve active beam target or nearest detected opposing warship (pre-indexed + SpatialGrid)
	var beam_aim_w := Vector2.INF
	var beam_firing: bool = false
	var beam_flash_a: float = 0.0
	var t_beams: Array = _frame_beams_by_ship.get(sid, [])
	for fx_v in t_beams:
		var fx: Dictionary = fx_v
		var t_sh: Dictionary = fx.get("to", {}) as Dictionary
		if not t_sh.is_empty():
			beam_aim_w = Vector2(t_sh.get("pos", Vector2.ZERO))
			beam_firing = true
			beam_flash_a = clampf(1.0 - float(fx.get("age", 0.0)) / maxf(0.05, float(fx.get("duration", 0.4))), 0.0, 1.0)
			break
	if beam_aim_w == Vector2.INF:
		var tgt_idle: Dictionary = g._target_of(s)
		if not tgt_idle.is_empty() and bool(tgt_idle.get("alive", false)) and (is_host or bool(g._detected_ship(tgt_idle))):
			beam_aim_w = Vector2(tgt_idle.get("pos", Vector2.ZERO))
		elif g.spatial_grid_friendly != null and g.spatial_grid_hostile != null:
			var opp_grid: SpatialGrid = g.spatial_grid_friendly if is_host else g.spatial_grid_hostile
			var near_o: Dictionary = opp_grid.nearest(ship_w, 160.0)
			if not near_o.is_empty() and (is_host or bool(g._detected_ship(near_o))):
				beam_aim_w = Vector2(near_o.get("pos", Vector2.ZERO))
	# Resolve active PD target (pre-indexed; avoids O(Ships * Missiles) idle scan inside _draw)
	var pd_aim_w := Vector2.INF
	var pd_firing: bool = false
	var pd_flash_a: float = 0.0
	var t_pds: Array = _frame_pds_by_ship.get(sid, [])
	for pfx_v in t_pds:
		var pfx: Dictionary = pfx_v
		pd_firing = true
		pd_flash_a = clampf(1.0 - float(pfx.get("age", 0.0)) / maxf(0.05, float(pfx.get("duration", 0.55))), 0.0, 1.0)
		if pfx.has("target_pos"):
			pd_aim_w = Vector2(pfx["target_pos"])
		break
	var base_r: float = clampf(half_len * 0.095, 2.2, 8.5)
	var barrel_len: float = clampf(half_len * 0.20, 4.5, 18.0)
	var hull_fill := Color(0.22, 0.30, 0.36, 0.96) if not is_host else Color(0.36, 0.22, 0.20, 0.96)
	var rim_col := Color(0.56, 0.88, 0.96, 0.92) if not is_host else Color(1.0, 0.56, 0.44, 0.92)
	var barrel_col := Color(0.78, 0.92, 0.98, 0.95) if not is_host else Color(1.0, 0.78, 0.70, 0.95)
	# Per-class turret mounts tucked squarely inside the hull beam & spine (DD: 2, CL/CA: 4, BC/BB/SD: 6)
	var tons_t: int = int(g._ship_tons(s))
	var mounts: Array = []
	if tons_t < 120000:
		mounts = [
			{"off": fwd * (half_len * 0.34), "kind": "pd", "side": 0.0},
			{"off": -fwd * (half_len * 0.18), "kind": "beam", "side": 1.0},
		]
	elif tons_t < 450000:
		mounts = [
			{"off": fwd * (half_len * 0.14) - right * (half_len * 0.085), "kind": "beam", "side": -1.0},
			{"off": fwd * (half_len * 0.14) + right * (half_len * 0.085), "kind": "beam", "side": 1.0},
			{"off": fwd * (half_len * 0.38), "kind": "pd", "side": 0.0},
			{"off": -fwd * (half_len * 0.30), "kind": "pd", "side": 0.0},
		]
	else:
		mounts = [
			{"off": fwd * (half_len * 0.16) - right * (half_len * 0.082), "kind": "beam", "side": -1.0},
			{"off": fwd * (half_len * 0.16) + right * (half_len * 0.082), "kind": "beam", "side": 1.0},
			{"off": -fwd * (half_len * 0.12) - right * (half_len * 0.082), "kind": "beam", "side": -1.0},
			{"off": -fwd * (half_len * 0.12) + right * (half_len * 0.082), "kind": "beam", "side": 1.0},
			{"off": fwd * (half_len * 0.38), "kind": "pd", "side": 0.0},
			{"off": -fwd * (half_len * 0.32), "kind": "pd", "side": 0.0},
		]
	for mt_v in mounts:
		var mt: Dictionary = mt_v
		var pos_s: Vector2 = sc + Vector2(mt["off"])
		var kind: String = str(mt["kind"])
		var aim_dir: Vector2 = fwd if kind == "pd" else (right * float(mt["side"]))
		var is_firing_this: bool = false
		var flash_a: float = 0.0
		if kind == "beam" and beam_aim_w != Vector2.INF:
			var beam_delta: Vector2 = beam_aim_w - ship_w
			var to_t: Vector2 = beam_delta.normalized() if beam_delta.length_squared() > 0.0001 else aim_dir
			if to_t.dot(right * float(mt["side"])) >= -0.15:
				aim_dir = to_t
				if beam_firing:
					is_firing_this = true
					flash_a = beam_flash_a
		elif kind == "pd" and pd_aim_w != Vector2.INF:
			var pd_delta: Vector2 = pd_aim_w - ship_w
			aim_dir = pd_delta.normalized() if pd_delta.length_squared() > 0.0001 else fwd
			if pd_firing:
				is_firing_this = true
				flash_a = pd_flash_a
		var perp := Vector2(-aim_dir.y, aim_dir.x)
		var tr_r: float = base_r if kind == "beam" else base_r * 0.78
		var b_len: float = barrel_len if kind == "beam" else barrel_len * 0.76
		var b_sep: float = tr_r * 0.45
		g.draw_circle(pos_s, tr_r, hull_fill)
		g.draw_arc(pos_s, tr_r, 0.0, TAU, 16, rim_col, 1.2)
		var b1_a: Vector2 = pos_s + perp * b_sep
		var b2_a: Vector2 = pos_s - perp * b_sep
		var b1_b: Vector2 = b1_a + aim_dir * b_len
		var b2_b: Vector2 = b2_a + aim_dir * b_len
		g.draw_line(b1_a, b1_b, barrel_col, maxf(1.2, tr_r * 0.32), true)
		g.draw_line(b2_a, b2_b, barrel_col, maxf(1.2, tr_r * 0.32), true)
		if is_firing_this and flash_a > 0.02:
			var muz: Vector2 = pos_s + aim_dir * (b_len + 2.0)
			var f_col := Color(1.0, 0.88, 0.42, 0.90 * flash_a) if kind == "beam" else Color(0.55, 0.96, 1.0, 0.92 * flash_a)
			g.draw_circle(muz, tr_r * 1.45 * flash_a, Color(f_col.r, f_col.g, f_col.b, 0.38 * flash_a))
			g.draw_circle(muz, tr_r * 0.72 * flash_a, Color(1.0, 0.98, 0.90, 0.95 * flash_a))
			if kind == "pd" and pd_aim_w != Vector2.INF and px > 0.001:
				var tgt_s: Vector2 = mid_screen + (pd_aim_w - mid_world) * px
				g.draw_line(muz, tgt_s, Color(0.65, 0.96, 1.0, 0.72 * flash_a), 1.6, true)
				g.draw_circle(tgt_s, 3.2 * flash_a, Color(1.0, 0.85, 0.45, 0.85 * flash_a))


func _draw_hull_damage_plumes(s: Dictionary, sc: Vector2, facing: float, half_len: float, hull_frac: float) -> void:
	var dmg: float = clampf((0.78 - hull_frac) / 0.78, 0.0, 1.0)
	var fwd := Vector2(cos(facing), sin(facing))
	var right := Vector2(-fwd.y, fwd.x)
	var gt: float = float(g.game_time)
	var seed_v: float = float(str(s.get("id", "")).hash() & 255) * 0.17
	var plume_count: int = 1 if hull_frac > 0.52 else (2 if hull_frac > 0.28 else 3)
	var anchors: Array = [
		fwd * (half_len * 0.18) + right * (half_len * 0.05),
		-fwd * (half_len * 0.14) - right * (half_len * 0.06),
		fwd * (half_len * 0.02) - right * (half_len * 0.04),
	]
	var drift_dir: Vector2 = (-fwd * 0.7 + right * 0.45).normalized()
	var use_gpu_plume: bool = g.titanic_vfx_layer != null and bool(g.titanic_vfx_layer.visible)
	for pi in range(plume_count):
		var base_pt: Vector2 = sc + Vector2(anchors[pi])
		var flick: float = 0.78 + 0.22 * sin(gt * 9.5 + seed_v + float(pi) * 2.1)
		# Trailing turbulent smoke puffs
		for si in range(4):
			var phase: float = fposmod(gt * 0.55 + float(si) * 0.25 + float(pi) * 0.31, 1.0)
			var sp: Vector2 = base_pt + drift_dir * (phase * clampf(half_len * 0.58, 12.0, 62.0))
			var sr: float = clampf((2.6 + phase * 8.5) * (0.68 + dmg * 0.65), 2.5, 18.0)
			if use_gpu_plume:
				var pseed: float = seed_v + float(pi) * 4.3 + float(si) * 1.7
				var emb: float = clampf((1.0 - phase * 1.6) * (0.45 + 0.55 * dmg), 0.0, 0.88)
				g.titanic_vfx_layer.add_smoke_puff(sp, sr * 1.35, pseed + gt * 0.3, Color(0.28, 0.30, 0.34, 0.56 * (0.6 + 0.4 * dmg)), phase, pseed, emb)
			else:
				g.draw_circle(sp, sr, Color(0.24, 0.26, 0.30, 0.34 * (1.0 - phase) * (0.6 + 0.4 * dmg)))
		# Glowing orange-amber hull fire core
		var fr: float = clampf(half_len * 0.085, 2.6, 9.0) * (0.7 + 0.5 * dmg) * flick
		if use_gpu_plume:
			g.titanic_vfx_layer.add_fireball(base_pt, fr * 2.6, seed_v + gt * 0.8, Color(1.0, 0.72, 0.28, 0.92 * flick), 0.25 + 0.15 * sin(gt * 7.0 + float(pi)), seed_v + float(pi) * 3.1, 2.0, 2.0)
		else:
			g.draw_circle(base_pt, fr * 2.1, Color(1.0, 0.42, 0.12, 0.32 * flick))
			g.draw_circle(base_pt, fr * 1.15, Color(1.0, 0.72, 0.24, 0.82 * flick))
			g.draw_circle(base_pt, fr * 0.55, Color(1.0, 0.96, 0.80, 0.95))


# Close-zoom beam/graser impact scorch bloom, plasma splash core, and radiating sparks.
func _draw_beam_impact_scorch(impact_pt: Vector2, origin_pt: Vector2, age: float, duration: float, is_graser: bool, is_et: bool, is_gl: bool, count: int, px: float) -> void:
	if duration <= 0.001 or age >= duration:
		return
	var t: float = clampf(age / duration, 0.0, 1.0)
	var fade: float = pow(1.0 - t, 1.25)
	var zoom_scale: float = clampf(px * 0.065, 0.65, 2.6)
	var power_mult: float = (1.35 if is_graser else (1.25 if is_et else 1.0)) * clampf(0.85 + float(mini(count, 6)) * 0.10, 0.85, 1.45)
	var base_r: float = 4.2 * zoom_scale * power_mult * (0.72 + 0.55 * sin(minf(1.0, t * 2.4) * PI * 0.5))
	var outer_col: Color = Color(0.95, 0.32, 1.0, 0.30 * fade) if is_et else (Color(0.55, 0.96, 1.0, 0.32 * fade) if is_gl else (Color(1.0, 0.58, 0.16, 0.34 * fade) if is_graser else Color(0.28, 0.84, 1.0, 0.30 * fade)))
	var mid_col: Color = Color(1.0, 0.68, 1.0, 0.62 * fade) if is_et else (Color(0.78, 1.0, 1.0, 0.66 * fade) if is_gl else (Color(1.0, 0.86, 0.38, 0.68 * fade) if is_graser else Color(0.62, 0.94, 1.0, 0.62 * fade)))
	g.draw_circle(impact_pt, base_r * 2.35, outer_col)
	g.draw_circle(impact_pt, base_r * 1.15, mid_col)
	g.draw_circle(impact_pt, base_r * 0.52, Color(1.0, 0.99, 0.94, 0.95 * fade))
	var back_dir: Vector2 = (origin_pt - impact_pt).normalized() if origin_pt.distance_squared_to(impact_pt) > 0.1 else Vector2.RIGHT
	var base_ang: float = back_dir.angle()
	var use_gpu_imp: bool = g.titanic_vfx_layer != null and bool(g.titanic_vfx_layer.visible)
	if use_gpu_imp:
		g.titanic_vfx_layer.add_fireball(impact_pt, base_r * 3.8 * (0.75 + 0.55 * t), base_ang, Color(mid_col.r, mid_col.g, mid_col.b, 0.92 * fade), t, base_ang * 3.7, 2.35, 2.0)
		var puff_drift: Vector2 = back_dir * (base_r * (0.8 + t * 2.6))
		g.titanic_vfx_layer.add_smoke_puff(impact_pt + puff_drift, base_r * (1.8 + t * 3.2), base_ang * 2.1, Color(0.54, 0.58, 0.64, 0.50 * fade), t, base_ang * 5.3, clampf(0.75 - t * 0.9, 0.0, 0.8))
	if px >= 22.0:
		g.draw_arc(impact_pt, base_r * (1.45 + t * 1.35), base_ang - 1.05, base_ang + 1.05, 14, Color(mid_col.r, mid_col.g, mid_col.b, 0.52 * fade), maxf(1.2, zoom_scale * 0.85), true)
	var spark_n: int = 10 if (is_graser or is_et or px >= 40.0) else 7
	for si in range(spark_n):
		var spread: float = (float(si) / float(maxi(1, spark_n - 1)) - 0.5) * 2.15
		var s_ang: float = base_ang + spread + sin(float(si) * 2.7 + age * 12.0) * 0.08
		var s_dir: Vector2 = Vector2.from_angle(s_ang)
		var travel: float = base_r * (1.25 + t * (3.7 + float(si % 3) * 0.85))
		var tail_len: float = base_r * (0.85 + (1.0 - t) * 1.05)
		var p_tip: Vector2 = impact_pt + s_dir * travel
		var p_tail: Vector2 = impact_pt + s_dir * maxf(0.0, travel - tail_len)
		var scol: Color = Color(1.0, 0.96, 0.84, 0.92 * fade) if (si % 2 == 0) else Color(1.0, 0.68, 0.24, 0.88 * fade)
		g.draw_line(p_tail, p_tip, scol, maxf(1.1, zoom_scale * 0.78), true)


# Build 331: Honorverse standoff bomb-pumped X-ray laser warhead detonations.
# Each warhead triggers a blinding standoff pinch flash outside the target and fires a sheaf
# of razor-sharp X-ray laser lances into the sidewall/hull.
func _draw_laser_head_detonations(mid_world: Vector2, mid_screen: Vector2, px: float, view: Rect2) -> void:
	# Build 399 (Packet 06): HDR pinch flashes, X-ray lances & impact flares now render inside
	# VectorVfx.NeonCanvas with 1.8x HDR multipliers; keep only GPU MultiMesh fireball submission here.
	var fx_list: Array = g.laser_head_effects
	if fx_list.is_empty():
		return
	var use_gpu_lh: bool = g.titanic_vfx_layer != null and bool(g.titanic_vfx_layer.visible)
	if not use_gpu_lh:
		return
	for lh_raw in fx_list:
		var lh: Dictionary = lh_raw as Dictionary
		var tgt: Dictionary = lh.get("target", {}) as Dictionary
		if tgt.is_empty():
			continue
		if bool(g._is_hostile(tgt)) and not bool(g._detected_ship(tgt)):
			continue
		var tc: Vector2 = mid_screen + (Vector2(tgt.get("pos", Vector2.ZERO)) - mid_world) * px
		if not view.grow(140.0).has_point(tc):
			continue
		var ship_hl: float = maxf(12.0, float(g._ship_screen_half_length(tgt, px)))
		var from_dir: Vector2 = Vector2(lh.get("from_dir", Vector2.RIGHT))
		if from_dir.length_squared() < 0.0001:
			from_dir = Vector2.RIGHT
		var is_host_lh: bool = bool(lh.get("hostile", false))
		var beam_tint: Color = Color(1.0, 0.78, 0.34) if is_host_lh else Color(0.42, 0.96, 1.0)
		var age_lh: float = float(lh.get("age", 0.0))
		var det_n: int = clampi(int(lh.get("hits", 1)), 1, 10)
		var lh_rng := RandomNumberGenerator.new()
		lh_rng.seed = absi(int(lh.get("seed", 17)) * 41)
		for hi in range(det_n):
			var stagger: float = float(hi) * 0.032
			var lt: float = clampf((age_lh - stagger) / 0.62, 0.0, 1.0)
			if age_lh < stagger or lt >= 0.38:
				continue
			var ang_off: float = lh_rng.randf_range(-0.62, 0.62)
			var stand_r: float = ship_hl * lh_rng.randf_range(1.45, 2.65)
			var pinch_s: Vector2 = tc + from_dir.rotated(ang_off) * stand_r
			var pf: float = 1.0 - lt / 0.38
			var star_r: float = lerpf(6.0, 22.0, 1.0 - pf) * clampf(px / 10.0, 0.85, 1.65)
			g.titanic_vfx_layer.add_fireball(pinch_s, maxf(10.0, star_r * 1.15), ang_off, Color(beam_tint.r, beam_tint.g, beam_tint.b, 0.90 * pf), lt, float(hi) * 2.7, 2.5, 2.0)
