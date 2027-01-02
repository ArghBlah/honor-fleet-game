class_name GalaxyCanvasRenderer
extends RefCounted

# Build 419 (Packet 20): Extracted from scripts/strategic/strategic_map_ui.gd.
# Owns the 2D vector galaxy canvas rendering pipeline: GPU barred-spiral backdrop sync,
# parallax starfield, territory polygons, wormhole/hyperlane webs, system icons,
# task force markers, route previews, telemetry leader brackets, and transit chevrons.

const AutonomousDetachmentsType = preload("res://scripts/strategic/autonomous_detachments.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const FlashpointOpsType = preload("res://scripts/strategic/flashpoint_ops.gd")
const FogOfWarType = preload("res://scripts/strategic/fog_of_war.gd")
const GalaxyMapGeometryType = preload("res://scripts/strategic/galaxy_map_geometry.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const MinorPolitiesType = preload("res://scripts/strategic/minor_polities.gd")
const MonopoleSystemType = preload("res://scripts/strategic/monopole_system.gd")
const OniSystemType = preload("res://scripts/strategic/oni_system.gd")
const PatrolOpsType = preload("res://scripts/strategic/patrol_ops.gd")
const PirateOpsType = preload("res://scripts/strategic/pirate_ops.gd")
const StarSystemViewType = preload("res://scripts/strategic/ui/star_system_view.gd")
const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const SystemOrreryDataType = preload("res://scripts/strategic/system_orrery_data.gd")
const TradeLanesType = preload("res://scripts/strategic/trade_lanes.gd")

const ORRERY_PREVIEW_START := 1.45
const ORRERY_HANDOFF_ZOOM := 3.55

var host: Control


func _init(map_ui: Control) -> void:
	host = map_ui


func _draw_galaxy_parallax_stars(dive_fade: float) -> void:
	if dive_fade <= 0.02 or host.size.x < 100.0 or host.size.y < 100.0:
		return
	host._ensure_galaxy_parallax_stars()
	var z_scale: float = clampf(host.map_zoom, 0.55, 1.45)
	var t_twinkle: float = host.ui_anim_t * 1.4
	for st_raw in host._galaxy_parallax_stars:
		var st: Dictionary = st_raw
		var depth: float = float(st["depth"])
		var sx: float = fposmod(float(st["u"]) * host.size.x - host.cam_world.x * depth * z_scale, host.size.x)
		var sy: float = fposmod(float(st["v"]) * host.size.y - host.cam_world.y * depth * z_scale, host.size.y)
		var tw: float = 0.78 + 0.22 * sin(t_twinkle + float(st["phase"]))
		var c: Color = st["col"]
		var a: float = float(st["a"]) * tw * dive_fade
		var rad: float = float(st["r"])
		var sp = Vector2(sx, sy)
		host.draw_circle(sp, rad, Color(c.r, c.g, c.b, a))
		if bool(st["spike"]):
			var spk: float = rad * 3.4
			var sc_c = Color(c.r, c.g, c.b, a * 0.42)
			host.draw_line(sp - Vector2(spk, 0.0), sp + Vector2(spk, 0.0), sc_c, 1.0, true)
			host.draw_line(sp - Vector2(0.0, spk), sp + Vector2(0.0, spk), sc_c, 1.0, true)


func draw() -> void:
	if host == null:
		return
	host._quest_charm_rects.clear()
	host._flashpoint_charm_rect = Rect2()
	if not host.visible or host.state == null or (host.system_view_active and not host._dive_active):
		if host._galaxy_bg_tex_rect != null:
			host._galaxy_bg_tex_rect.visible = false
		if host._galaxy_bg_vp != null:
			host._galaxy_bg_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if host._pending_initial_fit and host.size.x > 120.0 and host.size.y > 120.0:
		host._pending_initial_fit = false
		host._fit_galaxy_view(true)
	var font: Font = CicThemeType.mono_font()
	var font_bold: Font = CicThemeType.mono_bold_font()
	var is_frontier: bool = CicThemeType.active_palette() == "frontier"
	var dive_fade: float = clampf(host._galaxy_dive_fade, 0.0, 1.0)
	# Build 404: Cached half-res dirty SubViewport for the GPU barred-spiral galaxy backdrop
	var bg_col_g: Color = CicThemeType.token("bg_space")
	if host._galaxy_bg_vp != null and host._galaxy_bg_tex_rect != null and host._galaxy_bg_rect != null and host._galaxy_bg_mat != null and host.size.y > 1.0:
		var target_gvp = Vector2i(clampi(roundi(host.size.x * 0.5), 480, 960), clampi(roundi(host.size.y * 0.5), 270, 540))
		host._galaxy_bg_tex_rect.visible = true
		var g_anim_q: float = snappedf(host.anim_t, 0.05)
		var g_sig: String = "%dx%d|%.1f,%.1f|%.3f|%.2f|%.2f|%d|%s" % [
			target_gvp.x,
			target_gvp.y,
			host.cam_world.x,
			host.cam_world.y,
			host.map_zoom,
			g_anim_q,
			dive_fade,
			1 if is_frontier else 0,
			bg_col_g.to_html(false),
		]
		if g_sig != host._last_galaxy_bg_sig or target_gvp != host._last_galaxy_vp_size:
			host._last_galaxy_bg_sig = g_sig
			if target_gvp != host._last_galaxy_vp_size:
				host._last_galaxy_vp_size = target_gvp
				host._galaxy_bg_vp.size = target_gvp
				host._galaxy_bg_rect.size = Vector2(target_gvp)
			host._galaxy_bg_mat.set_shader_parameter("u_vp_size", Vector2(target_gvp))
			host._galaxy_bg_mat.set_shader_parameter("u_cam_offset", host.cam_world)
			host._galaxy_bg_mat.set_shader_parameter("u_zoom", host.map_zoom)
			host._galaxy_bg_mat.set_shader_parameter("u_aspect", host.size.x / host.size.y)
			host._galaxy_bg_mat.set_shader_parameter("u_anim_t", g_anim_q)
			host._galaxy_bg_mat.set_shader_parameter("u_dive_fade", dive_fade)
			host._galaxy_bg_mat.set_shader_parameter("u_frontier_mix", 1.0 if is_frontier else 0.0)
			host._galaxy_bg_mat.set_shader_parameter("u_bg_col", bg_col_g)
			host._galaxy_bg_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		else:
			host._galaxy_bg_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	else:
		host.draw_rect(Rect2(Vector2.ZERO, host.size), bg_col_g)
	_draw_galaxy_parallax_stars(dive_fade)
	# Whisper-faint (3-5% opacity max) polar sector coordinate grid beneath territory washes
	if host.show_cic_grid:
		var step: float = 64.0
		var gx: float = fmod(-host.cam_world.x * host.map_zoom + host.size.x * 0.5, step)
		var cart_col = Color(0.46, 0.78, 0.82, 0.028 * dive_fade)
		while gx <= host.size.x:
			if gx >= 0.0:
				host.draw_line(Vector2(gx, 0.0), Vector2(gx, host.size.y), cart_col, 1.0)
			gx += step
		var gy: float = fmod(-host.cam_world.y * host.map_zoom + host.size.y * 0.5, step)
		while gy <= host.size.y:
			if gy >= 0.0:
				host.draw_line(Vector2(0.0, gy), Vector2(host.size.x, gy), cart_col, 1.0)
			gy += step
		var hub_sp: Vector2 = host.size * 0.5
		for h_sid in host.state.systems.keys():
			var hs: Dictionary = host.state.systems[h_sid] as Dictionary
			if bool(hs.get("wormhole_hub", false)):
				hub_sp = host._world_to_screen(Vector2(hs["pos"]))
				break
		var polar_col = Color(0.46, 0.84, 0.86, 0.042 * dive_fade)
		var spoke_col_g = Color(0.46, 0.84, 0.86, 0.032 * dive_fade)
		var card_col_g = Color(0.46, 0.84, 0.86, 0.046 * dive_fade)
		var ring_scale: float = clampf(host.map_zoom, 0.55, 1.65)
		var radii: Array[float] = [160.0, 320.0, 480.0, 660.0]
		for rr in radii:
			host.draw_arc(hub_sp, rr * ring_scale, 0.0, TAU, 96, polar_col, 1.0, true)
		var main_r: float = 320.0 * ring_scale
		var outer_r: float = 680.0 * ring_scale
		for ti in range(12):
			var ta: float = float(ti) * (TAU / 12.0) - PI * 0.5
			var tdir = Vector2.from_angle(ta)
			var is_card: bool = (ti % 3 == 0)
			host.draw_line(hub_sp + tdir * (22.0 * ring_scale), hub_sp + tdir * outer_r, card_col_g if is_card else spoke_col_g, 1.0, true)
			if is_card:
				var deg_lbl: String = "%02d°" % (ti * 30)
				var lbl_p: Vector2 = hub_sp + tdir * (main_r + 14.0)
				host.draw_string(font, lbl_p + Vector2(-12.0, 4.0), deg_lbl, HORIZONTAL_ALIGNMENT_CENTER, 24.0, 9, Color(0.55, 0.84, 0.86, 0.22 * dive_fade))
	# Build 322: Soft translucent Voronoi faction territory washes & outer borders
	if dive_fade > 0.05:
		var sig_parts = PackedStringArray()
		for tsid in host.state.systems.keys():
			sig_parts.append("%s:%s" % [str(tsid), str((host.state.systems[tsid] as Dictionary).get("owner", ""))])
		var cur_sig: String = "|".join(sig_parts)
		if cur_sig != host._territory_cache_sig or host._territory_cache.is_empty():
			host._territory_cache_sig = cur_sig
			host._territory_cache = GalaxyMapGeometryType.build_faction_territories(host.state.systems)
		var terr_cells: Array = host._territory_cache.get("cells", []) as Array
		for tc_raw in terr_cells:
			var tc: Dictionary = tc_raw as Dictionary
			var towner: String = str(tc.get("owner", ""))
			var wcol: Color = GalaxyMapGeometryType.faction_wash_color(towner)
			var poly_w: PackedVector2Array = tc.get("poly", PackedVector2Array()) as PackedVector2Array
			if poly_w.size() >= 3:
				var poly_s = PackedVector2Array()
				for wp in poly_w:
					poly_s.append(host._world_to_screen(wp))
				var fill_a: float = (0.048 if towner == "neutral" else 0.088) * dive_fade
				host.draw_colored_polygon(poly_s, Color(wcol.r, wcol.g, wcol.b, fill_a))
			var bsegs: Array = tc.get("border_segs", []) as Array
			var bd_a: float = (0.26 if towner == "neutral" else 0.58) * dive_fade
			var bd_w: float = 1.25 if towner == "neutral" else 1.85
			var bd_col = Color(wcol.r, wcol.g, wcol.b, bd_a)
			var glow_col = Color(wcol.r, wcol.g, wcol.b, (0.06 if towner == "neutral" else 0.15) * dive_fade)
			for seg_raw in bsegs:
				var seg_a: Array = seg_raw as Array
				if seg_a.size() >= 2:
					var sp0: Vector2 = host._world_to_screen(Vector2(seg_a[0]))
					var sp1: Vector2 = host._world_to_screen(Vector2(seg_a[1]))
					host.draw_line(sp0, sp1, glow_col, 5.0 if towner != "neutral" else 3.2, true)
					host.draw_line(sp0, sp1, bd_col, bd_w, true)
	# Subtle background stars
	var cull_r = Rect2(Vector2(-120.0, -120.0), host.size + Vector2(240.0, 240.0))
	for st in host.star_dots:
		var sp = host._world_to_screen(Vector2(st["pos"]))
		if sp.x >= -4.0 and sp.x <= host.size.x + 4.0 and sp.y >= -4.0 and sp.y <= host.size.y + 4.0:
			host.draw_circle(sp, float(st["r"]), Color(0.72, 0.84, 1.0, float(st["a"])))
	# Restrained Naval-Chart Starbloom Halos (zero heavy territory blobs in frontier palette)
	for sid in host.state.systems.keys():
		var s: Dictionary = host.state.systems[sid]
		var sp = host._world_to_screen(Vector2(s["pos"]))
		if not cull_r.has_point(sp):
			continue
		var owner_id = str(s["owner"])
		if owner_id != "":
			var fcol = StrategicStateType.faction_color(owner_id)
			var is_yard = bool(s["shipyard"])
			var is_contested = (str(s.get("blockaded_by", "")) != "") or (not (s.get("siege", {}) as Dictionary).is_empty())
			if is_frontier:
				var bloom_col = Color(0.95, 0.68, 0.24, 1.0) if is_contested else Color(fcol.r, fcol.g, fcol.b, 1.0)
				var bloom_r = (34.0 if (is_yard or is_contested) else 22.0) * clampf(host.map_zoom, 0.65, 1.45)
				var bkey: String = "%s|%d" % [bloom_col.to_html(false), 1 if is_contested else 0]
				var b_tex: GradientTexture2D = host._bloom_tex_cache.get(bkey, null) as GradientTexture2D
				if b_tex == null:
					b_tex = CicWidgetsType.make_radial_glow_texture(Color(bloom_col.r, bloom_col.g, bloom_col.b, 0.34 if is_contested else 0.22), Color(bloom_col.r, bloom_col.g, bloom_col.b, 0.10), Color(0.0, 0.0, 0.0, 0.0), 64)
					host._bloom_tex_cache[bkey] = b_tex
				host.draw_texture_rect(b_tex, Rect2(sp - Vector2(bloom_r, bloom_r), Vector2(bloom_r * 2.0, bloom_r * 2.0)), false)
				if owner_id != "neutral":
					var orbit_r: float = (22.0 if is_yard else 16.0) * clampf(host.map_zoom, 0.72, 1.35)
					host.draw_arc(sp, orbit_r, 0.0, TAU, 36, Color(fcol.r, fcol.g, fcol.b, 0.36), 1.0, true)
					if is_yard or bool(s.get("wormhole_hub", false)):
						var tick_rot: float = host.ui_anim_t * 0.16
						var tick_col = Color(fcol.r, fcol.g, fcol.b, 0.48 * dive_fade)
						for ci in range(4):
							var ca: float = tick_rot + float(ci) * (PI * 0.5)
							var cdir = Vector2.from_angle(ca)
							host.draw_line(sp + cdir * (orbit_r + 2.0), sp + cdir * (orbit_r + 6.5), tick_col, 1.2, true)
			else:
				var rad_out = (74.0 if is_yard else 54.0) * host.map_zoom
				var rad_in = (46.0 if is_yard else 34.0) * host.map_zoom
				var a_out: float = 0.022 if owner_id != "neutral" else 0.014
				var a_in: float = 0.036 if owner_id != "neutral" else 0.022
				host.draw_circle(sp, rad_out, Color(fcol.r, fcol.g, fcol.b, a_out))
				host.draw_circle(sp, rad_in, Color(fcol.r, fcol.g, fcol.b, a_in))
				var ring_a: float = 0.24 if owner_id != "neutral" else 0.15
				var ring_col = Color(fcol.r, fcol.g, fcol.b, ring_a)
				for seg_i in range(16):
					var a0: float = (float(seg_i) / 16.0) * TAU
					var a1: float = (float(seg_i) + 0.62) / 16.0 * TAU
					host.draw_arc(sp, rad_out, a0, a1, 4, ring_col, 1.0, true)
		if str(s.get("terrain", "open")) == "nebula":
			host.draw_circle(sp + Vector2(-10.0, -6.0) * host.map_zoom, 26.0 * host.map_zoom, Color(0.48, 0.22, 0.74, 0.14))
			host.draw_circle(sp + Vector2(11.0, 5.0) * host.map_zoom, 22.0 * host.map_zoom, Color(0.68, 0.24, 0.62, 0.12))
			host.draw_circle(sp + Vector2(-2.0, 10.0) * host.map_zoom, 19.0 * host.map_zoom, Color(0.32, 0.28, 0.80, 0.13))
		if bool(s.get("wormhole_hub", false)):
			var wh_glow = 0.85 + 0.15 * sin(host.anim_t * 2.4)
			host.draw_circle(sp, 30.0 * host.map_zoom, Color(0.38, 0.92, 1.0, 0.10 * wh_glow))
			host.draw_circle(sp, 19.0 * host.map_zoom, Color(1.0, 0.86, 0.42, 0.16 * wh_glow))
	# Build 135: Staged Living Trade Lanes & Wormhole Junction links (batched with strict visual cap) + animated pulses
	var stage_pts: Array = [
		PackedVector2Array(), PackedVector2Array(), PackedVector2Array(),
		PackedVector2Array(), PackedVector2Array(),
	]
	var wh_pts = PackedVector2Array()
	var wh_rich_pts = PackedVector2Array()
	var pulse_pts = PackedVector2Array()
	var pulse_cols = PackedColorArray()
	var lane_idx = 0
	for lane in host.state.hyper_lanes:
		var la = str(lane["a"])
		var lb = str(lane["b"])
		var pa = host._world_to_screen(Vector2((host.state.systems[la] as Dictionary)["pos"]))
		var pb = host._world_to_screen(Vector2((host.state.systems[lb] as Dictionary)["pos"]))
		var is_wh = bool(lane["wormhole"])
		var linfo = TradeLanesType.lane_stage_readonly(host.state, la, lb)
		var stg = clampi(int(linfo["stage"]), 0, 4)
		var sdef = linfo["sdef"] as Dictionary
		if is_wh:
			wh_pts.append(pa)
			wh_pts.append(pb)
			if stg >= 2:
				wh_rich_pts.append(pa)
				wh_rich_pts.append(pb)
		else:
			var s_arr: PackedVector2Array = stage_pts[stg]
			s_arr.append(pa)
			s_arr.append(pb)
			stage_pts[stg] = s_arr
		var seg_len = pa.distance_to(pb)
		if seg_len >= 12.0:
			var phase_off = fmod(float(lane_idx) * 0.37, 1.0)
			if is_wh:
				var dash_frac_wh = minf(0.18, 18.0 / seg_len)
				var t1 = fmod(host.anim_t * 0.42 + phase_off, 1.0)
				var t1_end = minf(1.0, t1 + dash_frac_wh)
				pulse_pts.append(pa.lerp(pb, t1))
				pulse_pts.append(pa.lerp(pb, t1_end))
				pulse_cols.append(Color(1.0, 0.94, 0.58, 0.85))
				var t2 = fmod(host.anim_t * 0.42 + phase_off + 0.5, 1.0)
				var t2_end = minf(1.0, t2 + dash_frac_wh)
				pulse_pts.append(pb.lerp(pa, t2))
				pulse_pts.append(pb.lerp(pa, t2_end))
				pulse_cols.append(Color(0.45, 0.96, 1.0, 0.80))
			else:
				var dash_frac = minf(0.14, 12.0 / seg_len)
				var p_spd = float(sdef.get("pulse_speed", 0.12))
				var p_col: Color = sdef.get("pulse_color", Color(0.48, 0.82, 0.98, 0.44))
				var ts = fmod(host.anim_t * p_spd + phase_off, 1.0)
				var ts_end = minf(1.0, ts + dash_frac)
				var p_a = pa if (lane_idx % 2) == 0 else pb
				var p_b = pb if (lane_idx % 2) == 0 else pa
				pulse_pts.append(p_a.lerp(p_b, ts))
				pulse_pts.append(p_a.lerp(p_b, ts_end))
				pulse_cols.append(p_col)
		lane_idx += 1
	for s_idx in range(5):
		var pts_s: PackedVector2Array = stage_pts[s_idx]
		if pts_s.is_empty():
			continue
		var sdef = TradeLanesType.stage_def(s_idx)
		if is_frontier:
			var lane_a: float = 0.28 + float(s_idx) * 0.07
			var lane_c = Color(0.56, 0.74, 0.78, lane_a)
			var i_pt: int = 0
			while i_pt + 1 < pts_s.size():
				host.draw_dashed_line(pts_s[i_pt], pts_s[i_pt + 1], lane_c, 1.0, 4.0, false)
				i_pt += 2
		else:
			var base_col: Color = sdef["color"]
			var glow_w = float(sdef["glow_width"])
			var glow_a = float(sdef["glow_alpha"])
			if glow_w > 0.0 and glow_a > 0.0:
				host.draw_multiline(pts_s, Color(base_col.r, base_col.g, base_col.b, glow_a), glow_w)
			host.draw_multiline(pts_s, base_col, float(sdef["line_width"]))
	if not wh_rich_pts.is_empty() and not is_frontier:
		host.draw_multiline(wh_rich_pts, Color(0.28, 0.92, 0.56, 0.14), 3.6)
	if not wh_pts.is_empty():
		if is_frontier:
			# Double-parallel wormhole conduit rails + directional chevrons + sleek conduit tag
			var wh_col = Color(0.76, 0.92, 0.94, 0.74)
			var wh_sub = Color(0.46, 0.76, 0.80, 0.44)
			var wi: int = 0
			var labeled_wh = false
			while wi + 1 < wh_pts.size():
				var wa: Vector2 = wh_pts[wi]
				var wb: Vector2 = wh_pts[wi + 1]
				var wdir: Vector2 = (wb - wa).normalized() if wa.distance_to(wb) > 1.0 else Vector2.RIGHT
				var wperp: Vector2 = wdir.orthogonal() * 2.1
				host.draw_line(wa + wperp, wb + wperp, wh_col, 1.0, true)
				host.draw_line(wa - wperp, wb - wperp, wh_sub, 1.0, true)
				if wa.distance_to(wb) > 64.0:
					var mid_w: Vector2 = wa.lerp(wb, 0.46)
					for ci_w in range(3):
						var cp_w: Vector2 = mid_w + wdir * (float(ci_w - 1) * 5.0)
						var chev = PackedVector2Array([cp_w - wdir * 3.5 + wperp * 1.9, cp_w + wdir * 2.0, cp_w - wdir * 3.5 - wperp * 1.9])
						host.draw_polyline(chev, wh_col, 1.1, true)
					if not labeled_wh and host.map_zoom >= 1.15 and wa.distance_to(wb) > 250.0:
						var mid_wh_chk: Vector2 = wa.lerp(wb, 0.56)
						var clear_wh: bool = true
						for c_sid_w in host.state.systems.keys():
							if host._world_to_screen(Vector2((host.state.systems[c_sid_w] as Dictionary)["pos"])).distance_to(mid_wh_chk) < 58.0:
								clear_wh = false
								break
						if clear_wh:
							labeled_wh = true
							var tag_p: Vector2 = mid_wh_chk + wperp * 5.5
							var tag_r = Rect2(tag_p.x - 54.0, tag_p.y - 8.0, 108.0, 15.0)
							host.draw_rect(tag_r, Color(0.020, 0.052, 0.074, 0.86 * dive_fade), true)
							host.draw_rect(tag_r, Color(0.46, 0.76, 0.80, 0.55 * dive_fade), false, 1.0)
							host.draw_string(font, Vector2(tag_r.position.x, tag_r.position.y + 11.0), "WORMHOLE CONDUIT", HORIZONTAL_ALIGNMENT_CENTER, tag_r.size.x, 9, Color(0.76, 0.90, 0.92, 0.92 * dive_fade))
				wi += 2
		else:
			var wh_pulse = 0.55 + 0.35 * sin(host.anim_t * 3.0)
			host.draw_multiline(wh_pts, Color(0.38, 0.92, 0.88, 0.20 * wh_pulse), 3.4)
			host.draw_multiline(wh_pts, Color(1.0, 0.88, 0.42, 0.88), 1.5)
	if not pulse_pts.is_empty():
		host.draw_multiline_colors(pulse_pts, pulse_cols, 2.0)
	# Build 322: Animated glowing convoy pips gliding smoothly along active Trade Lanes & Wormhole conduits
	var convoy_flow_t: float = host.anim_t * 0.078
	var cp_lane_idx: int = 0
	for lane_p in host.state.hyper_lanes:
		var la_p: String = str(lane_p["a"])
		var lb_p: String = str(lane_p["b"])
		var pa_p: Vector2 = host._world_to_screen(Vector2((host.state.systems[la_p] as Dictionary)["pos"]))
		var pb_p: Vector2 = host._world_to_screen(Vector2((host.state.systems[lb_p] as Dictionary)["pos"]))
		var seg_l_p: float = pa_p.distance_to(pb_p)
		if seg_l_p < 42.0:
			cp_lane_idx += 1
			continue
		var is_wh_p: bool = bool(lane_p["wormhole"])
		var linfo_p: Dictionary = TradeLanesType.lane_stage_readonly(host.state, la_p, lb_p)
		var stg_p: int = int(linfo_p.get("stage", 0))
		var val_p: float = float(linfo_p.get("value", 0.0))
		if is_wh_p or stg_p >= 1 or val_p >= 12.0:
			var pip_cnt: int = 2 if (is_wh_p or stg_p >= 2) else 1
			if stg_p >= 3:
				pip_cnt = 3
			var p_dir_vec: Vector2 = (pb_p - pa_p) / maxf(1.0, seg_l_p)
			var pip_col: Color = Color(0.45, 0.96, 1.0, 0.92 * dive_fade) if is_wh_p else Color(0.98, 0.80, 0.34, (0.62 + 0.10 * float(stg_p)) * dive_fade)
			for p_k in range(pip_cnt):
				var frac_p: float = fmod(convoy_flow_t * (2.1 if is_wh_p else 1.0) + float(cp_lane_idx) * 0.29 + float(p_k) / float(pip_cnt), 1.0)
				if (cp_lane_idx + p_k) % 2 == 1:
					frac_p = 1.0 - frac_p
				var p_pos: Vector2 = pa_p.lerp(pb_p, frac_p)
				var move_sign: float = -1.0 if ((cp_lane_idx + p_k) % 2 == 1) else 1.0
				host.draw_line(p_pos - p_dir_vec * (9.0 * move_sign), p_pos, Color(pip_col.r, pip_col.g, pip_col.b, pip_col.a * 0.36), 1.8, true)
				host.draw_circle(p_pos, 4.0, Color(pip_col.r, pip_col.g, pip_col.b, pip_col.a * 0.24))
				host.draw_circle(p_pos, 1.8, Color(0.98, 0.99, 1.0, pip_col.a))
		cp_lane_idx += 1
	# Active synchronized fleet holding routes + multi-fleet hover preview
	for fid_s in host.state.fleets.keys():
		var flt_s: Dictionary = host.state.fleets[fid_s]
		if str(flt_s.get("sync_op_id", "")) == "" or str(flt_s["faction"]) != host.state.player_faction:
			continue
		var s_route: Array = flt_s.get("sync_route", []) if float(flt_s.get("sync_hold_days", 0.0)) > 0.01 else flt_s.get("route", [])
		if not s_route.is_empty():
			var prev_p = host._world_to_screen(Vector2(flt_s["world_pos"]))
			if str(flt_s["transit_to"]) != "":
				var mid_p = host._world_to_screen(Vector2((host.state.systems[str(flt_s["transit_to"])] as Dictionary)["pos"]))
				host.draw_dashed_line(prev_p, mid_p, Color(1.0, 0.88, 0.38, 0.65), 2.0, 5.0, false)
				prev_p = mid_p
			for hop_s in s_route:
				var hp_s = host._world_to_screen(Vector2((host.state.systems[str(hop_s)] as Dictionary)["pos"]))
				host.draw_dashed_line(prev_p, hp_s, Color(1.0, 0.88, 0.38, 0.65), 2.0, 5.0, false)
				prev_p = hp_s
	if host.sync_selected_ids.size() >= 2 and host.hover_sys_id != "":
		var sprev = host._get_cached_sync_hover_preview(host.hover_sys_id)
		if bool(sprev.get("ok", false)):
			for item_e in (sprev["entries"] as Array):
				var e: Dictionary = item_e
				var eflt: Dictionary = host.state.fleets[str(e["fleet_id"])]
				var p_cur = host._world_to_screen(Vector2(eflt["world_pos"]))
				for hop_e in (e["path"] as Array):
					var p_nxt = host._world_to_screen(Vector2((host.state.systems[str(hop_e)] as Dictionary)["pos"]))
					host.draw_dashed_line(p_cur, p_nxt, Color(0.45, 1.0, 0.82, 0.85), 2.4, 6.0, false)
					p_cur = p_nxt
			var tgt_sc = host._world_to_screen(Vector2((host.state.systems[host.hover_sys_id] as Dictionary)["pos"]))
			var sync_txt = "SYNC ARRIVAL (%d fleets): %.1fd" % [(sprev["entries"] as Array).size(), float(sprev["max_days"])]
			host.draw_string(font, tgt_sc + Vector2(-95.0, -22.0), sync_txt, HORIZONTAL_ALIGNMENT_CENTER, 190.0, GameSettingsType.scaled_px(11), Color(1.0, 0.92, 0.45, 0.98))
	# Active player fleet transit lines with directional >>> chevrons (Falling Frontier mockup style)
	for fid_tr in host.state.fleets.keys():
		var flt_tr: Dictionary = host.state.fleets[fid_tr]
		if str(flt_tr.get("faction", "")) != host.state.player_faction or str(flt_tr.get("transit_to", "")) == "":
			continue
		var dst_id_tr: String = str(flt_tr["transit_to"])
		if not host.state.systems.has(dst_id_tr):
			continue
		var tr_a: Vector2 = host._world_to_screen(Vector2(flt_tr["world_pos"]))
		var tr_b: Vector2 = host._world_to_screen(Vector2((host.state.systems[dst_id_tr] as Dictionary)["pos"]))
		var tr_col = Color(0.56, 0.94, 0.96, 0.72) if str(fid_tr) == host.selected_fleet_id else Color(0.46, 0.84, 0.88, 0.45)
		host.draw_dashed_line(tr_a, tr_b, tr_col, 1.4, 5.0, false)
		_draw_transit_chevrons(tr_a, tr_b, Color(tr_col.r, tr_col.g, tr_col.b, 0.88))
		if tr_a.distance_to(tr_b) >= 54.0:
			var rem_eta: float = maxf(0.1, float(flt_tr.get("transit_days", 1.0)) - float(flt_tr.get("transit_progress", 0.0)))
			var eta_txt: String = ("WH %.1fd" % rem_eta) if bool(flt_tr.get("transit_wormhole", false)) else ("%.1fd" % rem_eta)
			var mid_tr: Vector2 = tr_a.lerp(tr_b, 0.5)
			var eta_sz: int = GameSettingsType.scaled_px(9)
			var eta_w: float = font.get_string_size(eta_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, eta_sz).x
			var eta_rect = Rect2(mid_tr.x - eta_w * 0.5 - 4.0, mid_tr.y - float(eta_sz) * 0.5 - 3.0, eta_w + 8.0, float(eta_sz) + 4.0)
			host.draw_rect(eta_rect, Color(0.02, 0.06, 0.10, 0.84), true)
			host.draw_rect(eta_rect, Color(tr_col.r, tr_col.g, tr_col.b, 0.55), false, 1.0)
			host.draw_string(font, Vector2(eta_rect.position.x + 4.0, eta_rect.end.y - 3.0), eta_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, eta_sz, Color(0.82, 0.96, 0.98, 0.95))
	# Selected fleet's queued route + hover preview route
	if host.selected_fleet_id != "" and host.state.fleets.has(host.selected_fleet_id):
		var sflt: Dictionary = host.state.fleets[host.selected_fleet_id]
		var r_pts = PackedVector2Array([host._world_to_screen(Vector2(sflt["world_pos"]))])
		if str(sflt["transit_to"]) != "":
			r_pts.append(host._world_to_screen(Vector2((host.state.systems[str(sflt["transit_to"])] as Dictionary)["pos"])))
		for hop in (sflt["route"] as Array):
			r_pts.append(host._world_to_screen(Vector2((host.state.systems[str(hop)] as Dictionary)["pos"])))
		if r_pts.size() >= 2:
			host.draw_polyline(r_pts, Color(0.42, 1.0, 0.72, 0.85), 2.2, true)
			for ri in range(r_pts.size() - 1):
				_draw_transit_chevrons(r_pts[ri], r_pts[ri + 1], Color(0.55, 1.0, 0.82, 0.92))
		if host.sync_selected_ids.size() < 2 and host.hover_sys_id != "" and str(sflt["faction"]) == host.state.player_faction:
			var from_h = str(sflt["transit_to"]) if str(sflt["transit_to"]) != "" else str(sflt["system_id"])
			var p_path = host._get_cached_single_hover_path(from_h, host.hover_sys_id)
			if not p_path.is_empty():
				var prev_s = host._world_to_screen(Vector2((host.state.systems[from_h] as Dictionary)["pos"]))
				for ph in p_path:
					var cur_s = host._world_to_screen(Vector2((host.state.systems[str(ph)] as Dictionary)["pos"]))
					host.draw_dashed_line(prev_s, cur_s, Color(1.0, 0.90, 0.45, 0.75), 2.0, 6.0, false)
					prev_s = cur_s
	# Build 184: Automated Fleet Patrol Schedules (dashed teal loop + P1..Pn badges for selected fleet)
	for fid_pat in host.state.fleets.keys():
		var flt_pat: Dictionary = host.state.fleets[fid_pat]
		if str(flt_pat.get("faction", "")) != host.state.player_faction or not PatrolOpsType.has_patrol(flt_pat):
			continue
		var pat_d: Dictionary = flt_pat["patrol"] as Dictionary
		var pat_wps: Array = pat_d.get("waypoints", []) as Array
		if pat_wps.size() < 2:
			continue
		var is_sel_pat: bool = (str(fid_pat) == host.selected_fleet_id)
		var is_paused_pat: bool = bool(pat_d.get("paused", false))
		var pat_alpha: float = (0.78 if is_sel_pat else 0.28) * (0.55 if is_paused_pat else 1.0)
		var pat_col = Color(0.32, 0.94, 0.88, pat_alpha) if not is_paused_pat else Color(0.95, 0.74, 0.34, pat_alpha)
		var is_loop_pat: bool = str(pat_d.get("mode", "loop")) == "loop"
		var pat_lim: int = pat_wps.size() if is_loop_pat else pat_wps.size() - 1
		for wi in range(pat_lim):
			var sid_a: String = str(pat_wps[wi])
			var sid_b: String = str(pat_wps[(wi + 1) % pat_wps.size()])
			if host.state.systems.has(sid_a) and host.state.systems.has(sid_b):
				var pa_pat = host._world_to_screen(Vector2((host.state.systems[sid_a] as Dictionary)["pos"]))
				var pb_pat = host._world_to_screen(Vector2((host.state.systems[sid_b] as Dictionary)["pos"]))
				host.draw_dashed_line(pa_pat, pb_pat, pat_col, 2.1 if is_sel_pat else 1.3, 7.0, false)
		if is_sel_pat:
			for wi_b in range(pat_wps.size()):
				var sid_w: String = str(pat_wps[wi_b])
				if host.state.systems.has(sid_w):
					var wp_scr = host._world_to_screen(Vector2((host.state.systems[sid_w] as Dictionary)["pos"]))
					host.draw_string(font_bold, wp_scr + Vector2(-24.0, -14.0), "P%d" % (wi_b + 1), HORIZONTAL_ALIGNMENT_CENTER, 48.0, GameSettingsType.scaled_px(9), pat_col)
	# Star system nodes (precompute visibility once & collect screen-space label de-clutter items)
	var vis_by_sys: Dictionary = {}
	for sid_v in host.state.systems.keys():
		var sv_k = str(sid_v)
		vis_by_sys[sv_k] = FogOfWarType.system_visibility(host.state, host.state.player_faction, sv_k)
	var fp_d = FlashpointOpsType.active_flashpoint(host.state)
	var declutter_items: Array = []
	var star_obstacles: Array = []
	var pending_labels: Dictionary = {}
	for sid in host.state.systems.keys():
		var s: Dictionary = host.state.systems[sid]
		var sp = host._world_to_screen(Vector2(s["pos"]))
		if not cull_r.has_point(sp):
			continue
		var owner_id = str(s["owner"])
		var col = Color(0.48, 0.56, 0.66) if owner_id == "" else StrategicStateType.faction_color(owner_id)
		var base_r = 8.5 if bool(s["shipyard"]) else (6.5 if owner_id != "" else 5.0)
		var obs_idx: int = star_obstacles.size()
		var obs_r: float = base_r + (14.0 if bool(s["wormhole_hub"]) else 5.0)
		var extra_right: float = 0.0
		var extra_top: float = 0.0
		for flt_obs in host.state.fleets_in_system(str(sid)):
			if FogOfWarType.is_fleet_visible_galaxy(host.state, host.state.player_faction, flt_obs as Dictionary):
				extra_right = 28.0
				extra_top = 18.0
				break
		star_obstacles.append(Rect2(sp.x - obs_r, sp.y - obs_r - extra_top, obs_r * 2.0 + extra_right, obs_r * 2.0 + extra_top))
		var vis_g: Dictionary = vis_by_sys.get(str(sid), {}) as Dictionary
		var sys_vis = bool(vis_g.get("visible", false))
		var vis_reason = str(vis_g.get("reason", "dark"))
		var is_dive_focus: bool = (host._dive_active and str(sid) == host._dive_sys_id)
		var node_fade: float = 1.0 if is_dive_focus else dive_fade
		var vis_alpha = (0.92 if sys_vis else 0.44) * node_fade
		# Crisp outer orbital telemetry ring around each star system node
		host.draw_arc(sp, base_r + 3.2, 0.0, TAU, 28, Color(col.r, col.g, col.b, vis_alpha * 0.48), 1.0, true)
		if str(sid) == host.selected_sys_id:
			var br: float = base_r + 8.5
			var bc: Color = CicThemeType.token("border_accent")
			for qi in range(4):
				var qa: float = float(qi) * (PI * 0.5)
				host.draw_arc(sp, br, qa + 0.22, qa + PI * 0.5 - 0.22, 10, bc, 1.6, true)
				var qd = Vector2.from_angle(qa)
				host.draw_line(sp + qd * (br - 3.0), sp + qd * (br + 3.5), bc, 1.3, true)
		elif str(sid) == host.hover_sys_id:
			host.draw_arc(sp, base_r + 6.5, 0.0, TAU, 28, Color(0.95, 0.78, 0.34, 0.88), 1.3, true)
		host.draw_circle(sp, base_r, Color(col.r, col.g, col.b, vis_alpha))
		host.draw_circle(sp, base_r * 0.48, Color(0.95, 0.99, 1.0, (0.96 if sys_vis else 0.52) * node_fade))
		if vis_reason == "oni_intercept":
			host.draw_string(font, sp + Vector2(-30.0, -base_r - 12.0), "[ONI]", HORIZONTAL_ALIGNMENT_CENTER, 60.0, GameSettingsType.scaled_px(8), Color(0.95, 0.52, 1.0, 0.92 * node_fade))
		elif vis_reason == "sensor_pact":
			host.draw_string(font, sp + Vector2(-30.0, -base_r - 12.0), "[PACT]", HORIZONTAL_ALIGNMENT_CENTER, 60.0, GameSettingsType.scaled_px(8), Color(0.45, 0.92, 1.0, 0.88 * node_fade))
		if bool(s["shipyard"]):
			# Crisp outer shipyard diamond ring + Build 401 circular progress arc for active keels
			var dr = base_r + 4.5
			var d_poly = PackedVector2Array([sp + Vector2(0, -dr), sp + Vector2(dr, 0), sp + Vector2(0, dr), sp + Vector2(-dr, 0), sp + Vector2(0, -dr)])
			host.draw_polyline(d_poly, Color(0.55, 1.0, 0.72, 0.95 * node_fade), 1.6)
			if owner_id == host.state.player_faction:
				var bq_s: Array = s.get("build_queue", []) as Array
				if not bq_s.is_empty() and (bq_s[0] is Dictionary):
					var job0: Dictionary = bq_s[0] as Dictionary
					var frac_b: float = clampf(float(job0.get("days_done", 0.0)) / maxf(1.0, float(job0.get("days_total", 1.0))), 0.02, 1.0)
					var arc_r: float = dr + 4.2
					host.draw_arc(sp, arc_r, 0.0, TAU, 28, Color(0.32, 0.60, 0.54, 0.26 * node_fade), 2.0, true)
					host.draw_arc(sp, arc_r, -PI * 0.5, -PI * 0.5 + TAU * frac_b, 28, Color(1.0, 0.86, 0.34, 0.94 * node_fade), 2.2, true)
		# Build 401 (Packet 08): Expanding pulses & floating callouts for fort upgrades, keels & commissions
		if not host._strategic_map_pulses.is_empty():
			for pl_v in host._strategic_map_pulses:
				var pl: Dictionary = pl_v as Dictionary
				if str(pl["sys_id"]) != str(sid):
					continue
				var pt_n: float = clampf(float(pl["age"]) / maxf(0.1, float(pl["dur"])), 0.0, 1.0)
				var pc: Color = pl["col"] as Color
				var pa_n: float = (1.0 - pt_n) * node_fade
				host.draw_arc(sp, base_r + 6.0 + pt_n * 38.0, 0.0, TAU, 32, Color(pc.r, pc.g, pc.b, pa_n * 0.86), 2.2 * (1.0 - pt_n * 0.45), true)
				var p_txt: String = str(pl["text"])
				var py_off: float = -base_r - 16.0 - pt_n * 28.0
				host.draw_string(font_bold, sp + Vector2(-56.0, py_off), p_txt, HORIZONTAL_ALIGNMENT_CENTER, 112.0, GameSettingsType.scaled_px(10), Color(pc.r, pc.g, pc.b, pa_n))
		# Build 326 (Pass D): Covert hidden yard marker (e.g. Bolthole) — dashed amber-violet inner diamond bracket
		if (str(sid) == "bolthole" or bool(s.get("covert_yard", false))) and (sys_vis or owner_id == host.state.player_faction):
			var cdr: float = base_r + 9.0
			var cv_col = Color(0.86, 0.46, 0.96, 0.82 * node_fade)
			var cv_pts: Array[Vector2] = [sp + Vector2(0, -cdr), sp + Vector2(cdr, 0), sp + Vector2(0, cdr), sp + Vector2(-cdr, 0)]
			for cvi in range(4):
				host.draw_dashed_line(cv_pts[cvi], cv_pts[(cvi + 1) % 4], cv_col, 1.35, 4.0, false)
		if bool(s["wormhole_hub"]):
			# Build 322/324: Luminous concentric gravitic lensing rings (paused-frozen via anim_t)
			var l_rot: float = host.anim_t * 0.55
			host.draw_circle(sp, base_r + 22.0, Color(0.32, 0.90, 1.0, 0.08 * node_fade))
			host.draw_circle(sp, base_r + 14.0, Color(0.98, 0.86, 0.40, 0.10 * node_fade))
			host.draw_arc(sp, base_r + 9.0, 0.0, TAU, 28, Color(0.46, 0.96, 1.0, 0.88 * node_fade), 1.6, true)
			host.draw_arc(sp, base_r + 13.5, l_rot, l_rot + TAU * 0.72, 24, Color(1.0, 0.88, 0.42, 0.82 * node_fade), 1.3, true)
			host.draw_arc(sp, base_r + 17.5, -l_rot * 0.7, -l_rot * 0.7 + TAU * 0.58, 22, Color(0.42, 0.94, 1.0, 0.48 * node_fade), 1.0, true)
		# Build 326/329: Wormhole Lockout barrier ring on any locked hub or terminus
		if host.state.is_wormhole_locked(str(sid)) and host.state.has_wormhole_link(str(sid)):
			var lock_col = Color(1.0, 0.34, 0.28, 0.92 * node_fade)
			for li in range(6):
				var la0: float = float(li) * (TAU / 6.0) + 0.12
				host.draw_arc(sp, base_r + 22.5, la0, la0 + (TAU / 6.0) - 0.24, 6, lock_col, 2.2, true)
			host.draw_string(font_bold, sp + Vector2(-34.0, base_r + 33.0), "WH LOCKED", HORIZONTAL_ALIGNMENT_CENTER, 68.0, GameSettingsType.scaled_px(8), lock_col)
		# Build 322: Visible 0.5d wormhole transit pulse rings on active departure/arrival stars
		for wp_raw_g in host.state.recent_wormhole_pulses:
			if typeof(wp_raw_g) == TYPE_DICTIONARY:
				var wpd_g: Dictionary = wp_raw_g
				if str(wpd_g.get("sys_id", "")) == str(sid):
					var age_wg: float = float(host.state.day_float) - float(wpd_g.get("born_day", 0.0))
					if age_wg >= 0.0 and age_wg <= 1.6:
						var wfg: float = age_wg / 1.6
						host.draw_arc(sp, base_r + 8.0 + wfg * 34.0, 0.0, TAU, 28, Color(0.46, 0.98, 1.0, (1.0 - wfg) * 0.76 * node_fade), 2.0 * (1.0 - wfg * 0.45), true)
		if str(s.get("terrain", "open")) == "asteroid":
			var belt_r = (base_r + 11.5) * clampf(host.map_zoom, 0.75, 1.45)
			var rot_base = host.anim_t * 0.28 + float(str(sid).hash() % 360) * 0.01745
			for k in range(14):
				var ang_a = rot_base + float(k) * (TAU / 14.0)
				var rr = belt_r + (1.6 if (k % 2) == 0 else -1.4)
				var ap = sp + Vector2(cos(ang_a), sin(ang_a)) * rr
				host.draw_circle(ap, 1.6 if (k % 3) == 0 else 1.1, Color(0.78, 0.72, 0.60, 0.68 * node_fade))
		if owner_id == "neutral" and MinorPolitiesType.is_minor_polity(str(sid)):
			var mp_draw = MinorPolitiesType.get_polity(host.state, str(sid))
			var pat_f = str(mp_draw.get("patron_faction", ""))
			if pat_f != "":
				var p_col = StrategicStateType.faction_color(pat_f)
				host.draw_arc(sp, base_r + 8.5, 0.0, TAU, 24, Color(p_col.r, p_col.g, p_col.b, 0.90 * node_fade), 2.0)
				var pat_tag = "ALLY" if pat_f == host.state.player_faction else str((StrategicStateType.FACTION_DEFS.get(pat_f, {}) as Dictionary).get("short", pat_f))
				host.draw_string(font, sp + Vector2(-36.0, -base_r - 12.0), pat_tag, HORIZONTAL_ALIGNMENT_CENTER, 72.0, GameSettingsType.scaled_px(8), Color(p_col.r, p_col.g, p_col.b, node_fade))
			var qinfo = host._minor_polity_delivery_quest_info(str(sid))
			if not qinfo.is_empty():
				var q_rdy = bool(qinfo.get("can_afford", false))
				var q_hov = (host._hover_quest_charm_sid == str(sid)) or (host.hover_sys_id == str(sid)) or (host.selected_sys_id == str(sid))
				var q_pulse = 0.78 + 0.22 * sin(host.anim_t * 3.8)
				var q_bg = Color(0.06, 0.22, 0.16, (0.94 if q_hov else 0.88) * node_fade) if q_rdy else Color(0.18, 0.14, 0.06, (0.92 if q_hov else 0.84) * node_fade)
				var q_bd = Color(0.38, 1.0, 0.72, (1.0 if q_hov else q_pulse) * node_fade) if q_rdy else Color(0.95, 0.72, 0.30, (0.95 if q_hov else 0.78) * node_fade)
				var q_fg = Color(0.75, 1.0, 0.86, node_fade) if q_rdy else Color(1.0, 0.86, 0.55, node_fade)
				if q_hov:
					var q_txt = "★ %d %s (+%d)" % [int(qinfo.get("need", 0)), str(qinfo.get("res_short", "Spr")), int(qinfo.get("reward_inf", 35))]
					var q_fsize = GameSettingsType.scaled_px(9)
					var q_tw = font.get_string_size(q_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, q_fsize).x
					var q_w = maxf(76.0, q_tw + 14.0)
					var q_h = maxf(18.0, float(q_fsize) + 8.0)
					var q_rect = Rect2(sp.x - q_w * 0.5, sp.y - base_r - 28.0 - q_h * 0.5, q_w, q_h)
					host._quest_charm_rects[str(sid)] = q_rect
					host.draw_rect(q_rect, q_bg, true)
					host.draw_rect(q_rect, q_bd, false, 1.6)
					host.draw_string(font, Vector2(q_rect.position.x, q_rect.position.y + q_h * 0.5 + float(q_fsize) * 0.36), q_txt, HORIZONTAL_ALIGNMENT_CENTER, q_w, q_fsize, q_fg)
				else:
					# Compact tucked star badge so floating pills never cover neighboring stars
					var qb_sz: float = 15.0
					var qb_r = Rect2(sp.x - base_r - qb_sz - 1.0, sp.y - base_r - qb_sz * 0.65, qb_sz, qb_sz)
					host._quest_charm_rects[str(sid)] = qb_r
					host.draw_rect(qb_r, q_bg, true)
					host.draw_rect(qb_r, q_bd, false, 1.1)
					host.draw_string(font_bold, Vector2(qb_r.position.x, qb_r.end.y - 3.0), "★", HORIZONTAL_ALIGNMENT_CENTER, qb_sz, 9, q_fg)
		if not fp_d.is_empty() and str(fp_d.get("system_id", "")) == str(sid):
			var fp_txt = "⚡ %s (%dd)" % [str(fp_d.get("short_title", "Flashpoint")), ceili(float(fp_d.get("days_left", 0.0)))]
			var fp_fsize = GameSettingsType.scaled_px(9)
			var fp_tw = font.get_string_size(fp_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fp_fsize).x
			var fp_w = maxf(96.0, fp_tw + 16.0)
			var fp_h = maxf(19.0, float(fp_fsize) + 8.0)
			var fp_y_off = (-base_r - 58.0) if host._quest_charm_rects.has(str(sid)) else (-base_r - 28.0)
			var fp_rect = Rect2(sp.x - fp_w * 0.5, sp.y + fp_y_off - fp_h * 0.5, fp_w, fp_h)
			host._flashpoint_charm_rect = fp_rect
			var fp_pulse = 0.72 + 0.28 * sin(host.anim_t * 5.0)
			var fp_bg = Color(0.05, 0.19, 0.26, 0.96 if host._hover_flashpoint_charm else 0.90)
			var fp_bd = Color(0.45, 0.96, 1.0, 1.0 if host._hover_flashpoint_charm else fp_pulse)
			var fp_fg = Color(0.92, 0.98, 1.0)
			host.draw_rect(fp_rect, fp_bg, true)
			host.draw_rect(fp_rect, fp_bd, false, 2.0 if host._hover_flashpoint_charm else 1.4)
			host.draw_string(font, Vector2(fp_rect.position.x, fp_rect.position.y + fp_h * 0.5 + float(fp_fsize) * 0.36), fp_txt, HORIZONTAL_ALIGNMENT_CENTER, fp_w, fp_fsize, fp_fg)
		var f_rem_g = float(s.get("sensor_fouled_days", 0.0))
		if f_rem_g > 0.01:
			var f_pulse = 0.55 + 0.35 * sin(host.anim_t * 5.0)
			var f_col = Color(0.98, 0.45, 0.90, f_pulse)
			host.draw_arc(sp, base_r + 14.0, 0.0, TAU, 24, f_col, 2.0)
			host.draw_string(font, sp + Vector2(-42.0, -base_r - 20.0), "SPOOF %.0fd" % ceilf(f_rem_g), HORIZONTAL_ALIGNMENT_CENTER, 84.0, GameSettingsType.scaled_px(9), Color(1.0, 0.54, 0.94, 0.98))
		var own_s_g: String = str(s.get("owner", ""))
		var h_by_g: String = str(s.get("sensor_hacked_by", ""))
		if h_by_g == host.state.player_faction and float(s.get("sensor_hack_days_left", 0.0)) > 0.01:
			var h_col = Color(0.38, 0.95, 1.0, 0.65 + 0.25 * sin(host.anim_t * 4.0))
			host.draw_arc(sp, base_r + 16.0, 0.0, TAU, 24, h_col, 2.0)
			host.draw_string(font, sp + Vector2(-46.0, -base_r - 32.0), "NET HACKED", HORIZONTAL_ALIGNMENT_CENTER, 92.0, GameSettingsType.scaled_px(9), Color(0.45, 0.98, 1.0, 0.96))
		elif own_s_g == host.state.player_faction and h_by_g != "" and bool(s.get("sensor_hack_detected", false)):
			var b_col = Color(1.0, 0.30, 0.34, 0.55 + 0.40 * sin(host.anim_t * 6.0))
			host.draw_arc(sp, base_r + 16.0, 0.0, TAU, 24, b_col, 2.4)
			host.draw_string(font, sp + Vector2(-46.0, -base_r - 32.0), "NET BREACH!", HORIZONTAL_ALIGNMENT_CENTER, 92.0, GameSettingsType.scaled_px(9), Color(1.0, 0.42, 0.42, 0.98))
		if own_s_g == host.state.player_faction and bool(s.get("sensor_gravitic_pulse", false)):
			host.draw_arc(sp, base_r + 10.0, 0.0, TAU, 20, Color(0.36, 0.96, 0.80, 0.55), 1.4)
		if OniSystemType.has_recon_beacon(host.state, host.state.player_faction, str(sid)):
			var rb_pulse: float = 0.50 + 0.35 * sin(host.anim_t * 3.8)
			host.draw_arc(sp, base_r + 12.5, 0.0, TAU, 22, Color(0.45, 0.92, 1.0, rb_pulse), 1.6)
			host.draw_string(font, sp + Vector2(-28.0, base_r + 22.0), "RECON", HORIZONTAL_ALIGNMENT_CENTER, 56.0, GameSettingsType.scaled_px(8), Color(0.55, 0.96, 1.0, 0.90))
		var blk_s = str(s.get("blockaded_by", ""))
		var sg_d: Dictionary = s.get("siege", {})
		if not sg_d.is_empty():
			var sg_frac = clampf(float(sg_d.get("days_done", 0.0)) / maxf(1.0, float(sg_d.get("days_total", 45.0))), 0.02, 1.0)
			var sg_col = Color(1.0, 0.68, 0.25, 0.88) if bool(sg_d.get("paused", false)) else Color(1.0, 0.34, 0.28, 0.96)
			host.draw_arc(sp, base_r + 12.0, -PI * 0.5, -PI * 0.5 + TAU * sg_frac, 26, sg_col, 2.8)
			host.draw_string(font, sp + Vector2(-42.0, -base_r - 14.0), "SIEGE %d%%" % roundi(sg_frac * 100.0), HORIZONTAL_ALIGNMENT_CENTER, 84.0, GameSettingsType.scaled_px(9), sg_col)
		elif blk_s != "":
			var b_pulse = 0.60 + 0.40 * sin(host.anim_t * 5.0)
			var b_col = Color(1.0, 0.42, 0.28, 0.92 * b_pulse)
			host.draw_arc(sp, base_r + 11.0, 0.0, TAU, 22, b_col, 2.0)
			host.draw_string(font, sp + Vector2(-44.0, -base_r - 13.0), "BLOCKADED", HORIZONTAL_ALIGNMENT_CENTER, 88.0, GameSettingsType.scaled_px(9), b_col)
		if host.state.claim_projects.has(str(sid)):
			var cp: Dictionary = host.state.claim_projects[str(sid)]
			var c_frac = clampf(float(cp["days_done"]) / maxf(1.0, float(cp["days_total"])), 0.02, 1.0)
			var c_col = Color(1.0, 0.65, 0.25, 0.92) if bool(cp.get("paused", false)) else Color(0.40, 1.0, 0.82, 0.95)
			host.draw_arc(sp, base_r + 10.5, -PI * 0.5, -PI * 0.5 + TAU * c_frac, 24, c_col, 2.4)
			host.draw_string(font, sp + Vector2(-36.0, -base_r - 12.0), "CLAIM %d%%" % roundi(c_frac * 100.0), HORIZONTAL_ALIGNMENT_CENTER, 72.0, GameSettingsType.scaled_px(9), c_col)
		if MonopoleSystemType.has_active_deposit(host.state, str(sid)):
			var m_dep_map: Dictionary = MonopoleSystemType.get_deposit(host.state, str(sid))
			var m_prog_m: float = float(m_dep_map.get("progress_days", 0.0))
			var m_req_m: float = maxf(1.0, float(m_dep_map.get("required_days", MonopoleSystemType.HARVEST_DAYS)))
			var m_pulse: float = 0.72 + 0.28 * sin(host.anim_t * 3.4)
			var m_col = Color(0.45, 0.96, 1.0, 0.95) if m_prog_m > 0.01 else Color(1.0, 0.88, 0.35, 0.90 * m_pulse)
			var d_pt = sp + Vector2(base_r + 7.5, -base_r - 2.0)
			var d_r: float = 4.2
			var diamond = PackedVector2Array([d_pt + Vector2(0, -d_r), d_pt + Vector2(d_r, 0), d_pt + Vector2(0, d_r), d_pt + Vector2(-d_r, 0)])
			host.draw_colored_polygon(diamond, m_col)
			if m_prog_m > 0.01:
				var m_frac: float = clampf(m_prog_m / m_req_m, 0.02, 1.0)
				host.draw_arc(sp, base_r + 12.5, -PI * 0.5, -PI * 0.5 + TAU * m_frac, 24, m_col, 2.2)
				host.draw_string(font, sp + Vector2(-40.0, -base_r - 22.0), "MONO %d%%" % roundi(m_frac * 100.0), HORIZONTAL_ALIGNMENT_CENTER, 80.0, GameSettingsType.scaled_px(8), m_col)
			else:
				host.draw_string(font, sp + Vector2(-40.0, -base_r - 22.0), "MONOPOLE", HORIZONTAL_ALIGNMENT_CENTER, 80.0, GameSettingsType.scaled_px(8), m_col)
		if bool(s.get("pirate_base_alive", false)) and bool(s.get("den_discovered", false)):
			var p_pulse = 0.65 + 0.35 * sin(host.anim_t * 4.5)
			var pr = base_r + 7.5 + 2.0 * sin(host.anim_t * 4.5)
			var pcol = Color(1.0, 0.32, 0.86, 0.95 * p_pulse)
			host.draw_arc(sp, pr, 0.0, TAU, 20, pcol, 2.0)
			host.draw_line(sp + Vector2(-pr - 3.0, 0.0), sp + Vector2(-pr + 3.0, 0.0), pcol, 1.5)
			host.draw_line(sp + Vector2(pr - 3.0, 0.0), sp + Vector2(pr + 3.0, 0.0), pcol, 1.5)
			host.draw_string(font, sp + Vector2(-42.0, -base_r - 12.0), "PIRATE BASE", HORIZONTAL_ALIGNMENT_CENTER, 84.0, GameSettingsType.scaled_px(9), Color(1.0, 0.48, 0.92, 0.95))
		elif PirateOpsType.is_hunt_candidate(host.state, str(sid)):
			var h_pulse: float = 0.60 + 0.40 * sin(host.anim_t * 3.8)
			var hr: float = base_r + 9.0 + 1.8 * sin(host.anim_t * 3.8)
			var hcol = Color(1.0, 0.72, 0.24, 0.90 * h_pulse)
			for seg_h in range(8):
				var ha0: float = float(seg_h) * (TAU / 8.0) + host.anim_t * 0.45
				host.draw_arc(sp, hr, ha0, ha0 + (TAU / 16.0), 4, hcol, 1.8)
			host.draw_string(font, sp + Vector2(-46.0, -base_r - 13.0), "DEN SUSPECT ?", HORIZONTAL_ALIGNMENT_CENTER, 92.0, GameSettingsType.scaled_px(9), Color(1.0, 0.80, 0.36, 0.95))
		var lbl_raw = str(s["name"])
		if is_frontier:
			var lbl_u = lbl_raw.to_upper()
			var lbl_sz: int = GameSettingsType.scaled_px(11)
			var sub_sz: int = GameSettingsType.scaled_px(8)
			var sub_tag = ""
			if not (s.get("siege", {}) as Dictionary).is_empty() or str(s.get("blockaded_by", "")) != "":
				sub_tag = "// CONTESTED"
			elif bool(s.get("wormhole_hub", false)):
				sub_tag = "// TERMINUS"
			elif bool(s.get("shipyard", false)):
				sub_tag = "// SHIPYARD"
			elif owner_id == "neutral":
				sub_tag = "// NEUTRAL"
			elif owner_id != "":
				sub_tag = "// %s" % str((StrategicStateType.FACTION_DEFS.get(owner_id, {}) as Dictionary).get("short", owner_id.to_upper()))
			var tw_u: float = font_bold.get_string_size(lbl_u, HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz).x
			var tw_s: float = font.get_string_size(sub_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_sz).x if (sub_tag != "" and host.map_zoom >= 0.65) else 0.0
			var box_w: float = maxf(tw_u, tw_s) + 4.0
			var box_h: float = float(lbl_sz) + (float(sub_sz) + 4.0 if tw_s > 0.0 else 3.0)
			# Build 324: Hover/selection-independent priority so neighboring star labels never jump on hover
			var prio: int = 8 if bool(s.get("wormhole_hub", false)) else (6 if bool(s.get("shipyard", false)) else (4 if owner_id != "" else 2))
			declutter_items.append({
				"id": str(sid),
				"anchor": sp,
				"r": base_r,
				"w": box_w,
				"h": box_h,
				"priority": prio,
				"obs_idx": obs_idx,
			})
			pending_labels[str(sid)] = {
				"sp": sp,
				"r": base_r,
				"col": col,
				"lbl_u": lbl_u,
				"lbl_sz": lbl_sz,
				"sub_tag": sub_tag if (sub_tag != "" and host.map_zoom >= 0.65) else "",
				"sub_sz": sub_sz,
				"sys_vis": sys_vis,
				"fade": node_fade,
			}
		else:
			var lbl_sz_o: int = GameSettingsType.scaled_px(11)
			var tw_o: float = font.get_string_size(lbl_raw, HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz_o).x
			var plate_w: float = tw_o + 10.0
			var plate_h: float = float(lbl_sz_o) + 5.0
			var plate_r = Rect2(sp.x - plate_w * 0.5, sp.y + base_r + 3.0, plate_w, plate_h)
			host.draw_rect(plate_r, Color(0.018, 0.045, 0.068, 0.78), true)
			host.draw_line(plate_r.position, Vector2(plate_r.end.x, plate_r.position.y), Color(col.r, col.g, col.b, 0.42 if sys_vis else 0.20), 1.0)
			host.draw_string(font, Vector2(plate_r.position.x, plate_r.position.y + float(lbl_sz_o) + 1.0), lbl_raw, HORIZONTAL_ALIGNMENT_CENTER, plate_w, lbl_sz_o, Color(0.92, 0.96, 1.0, 0.94 if sys_vis else 0.58))
	# Draw de-cluttered Frontier star labels with subtle leader lines when displaced
	if is_frontier and not declutter_items.is_empty():
		var placed_lbls: Dictionary = GalaxyMapGeometryType.declutter_screen_labels(declutter_items, star_obstacles, host.size, 5.0)
		for pl_sid in placed_lbls.keys():
			var pl_d: Dictionary = placed_lbls[pl_sid] as Dictionary
			var p_info: Dictionary = pending_labels[pl_sid] as Dictionary
			var rect_l: Rect2 = pl_d["rect"] as Rect2
			var sp_l: Vector2 = p_info["sp"] as Vector2
			var l_fade: float = float(p_info["fade"])
			var l_vis: bool = bool(p_info["sys_vis"])
			var l_col: Color = p_info["col"] as Color
			var r_val_l: float = float(p_info["r"])
			if str(pl_sid) == "manticore" and rect_l.position.x >= sp_l.x - 4.0 and absf(rect_l.position.y - sp_l.y) < r_val_l + 24.0:
				rect_l.position.y = sp_l.y + r_val_l + 22.0
				rect_l.position.x = sp_l.x - rect_l.size.x * 0.5
			if bool(pl_d.get("displaced", false)):
				var edge_p = Vector2(clampf(sp_l.x, rect_l.position.x, rect_l.end.x), clampf(sp_l.y, rect_l.position.y, rect_l.end.y))
				host.draw_line(sp_l, edge_p, Color(l_col.r, l_col.g, l_col.b, 0.34 * l_fade), 1.0, true)
			var l_sz_d: int = int(p_info["lbl_sz"])
			host.draw_string(font_bold, Vector2(rect_l.position.x + 1.0, rect_l.position.y + float(l_sz_d)), str(p_info["lbl_u"]), HORIZONTAL_ALIGNMENT_LEFT, -1, l_sz_d, Color(0.90, 0.96, 0.98, (0.96 if l_vis else 0.60) * l_fade))
			var st_d: String = str(p_info["sub_tag"])
			if st_d != "":
				var s_sz_d: int = int(p_info["sub_sz"])
				host.draw_string(font, Vector2(rect_l.position.x + 1.0, rect_l.position.y + float(l_sz_d) + float(s_sz_d) + 2.0), st_d, HORIZONTAL_ALIGNMENT_LEFT, -1, s_sz_d, Color(0.58, 0.72, 0.76, (0.78 if l_vis else 0.44) * l_fade))
	# Build 112/129: Autonomous Civilian Traders & Frontier Prospectors (FoW-filtered)
	for civ_item in host.state.civilian_ships:
		if typeof(civ_item) != TYPE_DICTIONARY:
			continue
		var cd: Dictionary = civ_item
		if not FogOfWarType.is_civilian_visible_galaxy(host.state, host.state.player_faction, cd):
			continue
		var cp_sc = host._world_to_screen(Vector2(cd.get("world_pos", Vector2.ZERO)))
		var civ_k = str(cd.get("kind", "trader"))
		var is_prosp = (civ_k == "prospector")
		var is_col = (civ_k == "colony")
		var c_col = Color(0.38, 0.95, 0.88, 0.88) if is_prosp else (Color(0.55, 1.0, 0.45, 0.94) if is_col else Color(1.0, 0.78, 0.34, 0.82))
		var cr = 4.3 if is_col else (3.6 if is_prosp else 3.1)
		var c_poly = PackedVector2Array([cp_sc + Vector2(0, -cr), cp_sc + Vector2(cr, 0), cp_sc + Vector2(0, cr), cp_sc + Vector2(-cr, 0)])
		host.draw_colored_polygon(c_poly, c_col)
		if is_col:
			host.draw_arc(cp_sc, cr + 2.4, 0.0, TAU, 14, Color(0.55, 1.0, 0.45, 0.52), 1.1)
		if is_prosp and float(cd.get("survey_days", 0.0)) > 0.0:
			var sr_r = 6.0 + 4.5 * fmod(host.anim_t * 0.9, 1.0)
			host.draw_arc(cp_sc, sr_r, 0.0, TAU, 14, Color(0.38, 0.95, 0.88, 0.55), 1.2)
	# Build 112/129: Physical Military Logistics Convoys (FoW-filtered)
	for cid in host.state.convoys.keys():
		var cnv: Dictionary = host.state.convoys[cid]
		var cp_s = host._world_to_screen(Vector2(cnv.get("world_pos", Vector2.ZERO)))
		if not cull_r.has_point(cp_s):
			continue
		if not FogOfWarType.is_convoy_visible_galaxy(host.state, host.state.player_faction, cnv):
			continue
		var c_fac = str(cnv.get("faction", ""))
		var c_col = StrategicStateType.faction_color(c_fac)
		if str(cnv.get("transit_to", "")) == "":
			cp_s += Vector2(0.0, 14.0)
		if c_fac == host.state.player_faction and str(cnv.get("target_sys_id", "")) != "" and host.state.systems.has(str(cnv["target_sys_id"])):
			var dst_p = host._world_to_screen(Vector2((host.state.systems[str(cnv["target_sys_id"])] as Dictionary)["pos"]))
			host.draw_dashed_line(cp_s, dst_p, Color(c_col.r, c_col.g, c_col.b, 0.38), 1.4, 5.0, false)
		var is_load_c = str(cnv.get("status", "transit")) == "loading"
		var is_pax_c = bool(cnv.get("is_pax", false))
		var is_cour_c = bool(cnv.get("is_courier", false))
		var pax_col = Color(0.35, 0.96, 1.0)
		var cour_col = Color(0.42, 1.0, 0.70)
		var badge_col = cour_col if is_cour_c else (Color(1.0, 0.85, 0.36) if is_load_c else (pax_col if is_pax_c else c_col))
		var tag_txt = "COUR" if is_cour_c else (("PAX·L" if is_pax_c else "LOAD") if is_load_c else ("PAX" if is_pax_c else "CNV"))
		if is_cour_c:
			var c_dart = PackedVector2Array([cp_s + Vector2(0.0, -6.0), cp_s + Vector2(5.2, 4.8), cp_s + Vector2(0.0, 1.8), cp_s + Vector2(-5.2, 4.8)])
			host.draw_colored_polygon(c_dart, Color(0.05, 0.16, 0.12, 0.95))
			var c_ring = PackedVector2Array([cp_s + Vector2(0.0, -6.0), cp_s + Vector2(5.2, 4.8), cp_s + Vector2(0.0, 1.8), cp_s + Vector2(-5.2, 4.8), cp_s + Vector2(0.0, -6.0)])
			host.draw_polyline(c_ring, badge_col, 1.8)
		elif is_pax_c:
			var p_tri = PackedVector2Array([cp_s + Vector2(0.0, -5.5), cp_s + Vector2(5.5, 0.0), cp_s + Vector2(0.0, 5.5), cp_s + Vector2(-5.5, 0.0)])
			host.draw_colored_polygon(p_tri, Color(0.05, 0.14, 0.20, 0.95))
			var p_ring = PackedVector2Array([cp_s + Vector2(0.0, -5.5), cp_s + Vector2(5.5, 0.0), cp_s + Vector2(0.0, 5.5), cp_s + Vector2(-5.5, 0.0), cp_s + Vector2(0.0, -5.5)])
			host.draw_polyline(p_ring, badge_col, 1.8)
		else:
			var box_r = Rect2(cp_s - Vector2(4.5, 4.5), Vector2(9.0, 9.0))
			host.draw_rect(box_r, Color(0.05, 0.08, 0.14, 0.92), true)
			host.draw_rect(box_r, badge_col, false, 1.8)
		host.draw_string(font, cp_s + Vector2(7.0, 3.0), tag_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, GameSettingsType.scaled_px(8), badge_col)
	# Build 113: Active ONI Naval Prep Quest target reticles on the Star Map
	var oni_d = OniSystemType.ensure_oni(host.state)
	for op_i in (oni_d["staged_ops"] as Array):
		var op_d: Dictionary = op_i
		if str(op_d.get("status", "staged")) == "executing" or bool(op_d.get("quest_completed", false)) or bool(op_d.get("quest_expired", false)):
			continue
		var q_sid = str(op_d.get("quest_sys_id", ""))
		if q_sid != "" and host.state.systems.has(q_sid):
			var qsp = host._world_to_screen(Vector2((host.state.systems[q_sid] as Dictionary)["pos"]))
			var qr = 15.0 + 3.0 * sin(host.anim_t * 5.0)
			var qcol = Color(0.78, 0.52, 1.0, 0.92)
			host.draw_arc(qsp, qr, 0.0, TAU, 24, qcol, 1.8)
			host.draw_string(font, qsp + Vector2(-42.0, -qr - 5.0), "ONI QUEST", HORIZONTAL_ALIGNMENT_CENTER, 84.0, GameSettingsType.scaled_px(9), qcol)
	# Build 184: Active "Investigate System" gravitic sweep rings on target stars
	for fid_swp in host.state.fleets.keys():
		var flt_swp: Dictionary = host.state.fleets[fid_swp]
		if str(flt_swp.get("faction", "")) != host.state.player_faction or not PatrolOpsType.is_investigating(flt_swp):
			continue
		var inv_swp: Dictionary = flt_swp["investigate"] as Dictionary
		var t_sid_swp: String = str(inv_swp.get("target_sys_id", ""))
		if t_sid_swp != "" and host.state.systems.has(t_sid_swp):
			var swp_sp = host._world_to_screen(Vector2((host.state.systems[t_sid_swp] as Dictionary)["pos"]))
			if str(inv_swp.get("phase", "")) == "sweeping":
				var swp_frac: float = clampf(float(inv_swp.get("days_done", 0.0)) / maxf(1.0, float(inv_swp.get("days_total", 8.0))), 0.0, 1.0)
				var ping_r: float = 14.0 + 11.0 * fmod(host.anim_t * 0.85, 1.0)
				var swp_col = Color(0.35, 0.98, 1.0, 0.92)
				host.draw_arc(swp_sp, 17.5, -PI * 0.5, -PI * 0.5 + TAU * swp_frac, 26, Color(1.0, 0.88, 0.36, 0.95), 2.2)
				host.draw_arc(swp_sp, ping_r, 0.0, TAU, 24, Color(swp_col.r, swp_col.g, swp_col.b, 0.55 * (1.0 - fmod(host.anim_t * 0.85, 1.0))), 1.5)
				host.draw_string(font_bold, swp_sp + Vector2(-46.0, -25.0), "SWEEP %d%%" % roundi(swp_frac * 100.0), HORIZONTAL_ALIGNMENT_CENTER, 92.0, GameSettingsType.scaled_px(9), swp_col)
			else:
				var tgt_r: float = 15.0 + 2.5 * sin(host.anim_t * 4.0)
				host.draw_arc(swp_sp, tgt_r, 0.0, TAU, 22, Color(1.0, 0.86, 0.38, 0.78), 1.5)
				host.draw_string(font, swp_sp + Vector2(-46.0, -24.0), "SWEEP TGT", HORIZONTAL_ALIGNMENT_CENTER, 92.0, GameSettingsType.scaled_px(8), Color(1.0, 0.86, 0.38, 0.88))
	# Build 216: Pending incoming radio/courier order lookup for destination fleet badges
	var pending_comms_by_fleet: Dictionary = {}
	var p_rad_list: Array = oni_d.get("pending_radio_orders", []) as Array
	for ro_item in p_rad_list:
		if typeof(ro_item) != TYPE_DICTIONARY:
			continue
		var rod: Dictionary = ro_item
		if str(rod.get("faction", "")) == host.state.player_faction:
			var rfid: String = str(rod.get("fleet_id", ""))
			if rfid != "":
				pending_comms_by_fleet[rfid] = {"kind": "radio", "days": float(rod.get("days_left", 0.1)), "pursuing": bool(rod.get("pursuing", false))}
	var p_cour_list: Array = oni_d.get("pending_couriers", []) as Array
	for cr_item in p_cour_list:
		if typeof(cr_item) != TYPE_DICTIONARY:
			continue
		var crd: Dictionary = cr_item
		if str(crd.get("faction", "")) == host.state.player_faction:
			var cfid: String = str(crd.get("fleet_id", ""))
			if cfid != "" and not pending_comms_by_fleet.has(cfid):
				pending_comms_by_fleet[cfid] = {"kind": "courier", "days": float(crd.get("days_left", 0.1)), "pursuing": false}
	# Fleets (orbiting & in transit)
	for fid in host.state.fleets.keys():
		var flt: Dictionary = host.state.fleets[fid]
		if (flt["ships"] as Array).is_empty():
			continue
		if not FogOfWarType.is_fleet_visible_galaxy(host.state, host.state.player_faction, flt):
			continue
		var fcol = StrategicStateType.faction_color(str(flt["faction"]))
		var fp = host._fleet_screen_pos(flt)
		var ang = -PI / 2.0
		if str(flt["transit_to"]) != "":
			var dst_s = host._world_to_screen(Vector2((host.state.systems[str(flt["transit_to"])] as Dictionary)["pos"]))
			ang = (dst_s - fp).angle()
		var fwd = Vector2.from_angle(ang)
		var perp = fwd.rotated(PI / 2.0)
		var tri = PackedVector2Array([fp + fwd * 8.0, fp - fwd * 5.5 + perp * 5.0, fp - fwd * 2.5, fp - fwd * 5.5 - perp * 5.0])
		host.draw_colored_polygon(tri, fcol)
		# Build 416 (Packet 17): Crimson Nemesis diamond badge on hostile fleets commanded by an active Nemesis
		var flt_adm_raw = flt.get("admiral", {})
		var flt_adm: Dictionary = flt_adm_raw as Dictionary if typeof(flt_adm_raw) == TYPE_DICTIONARY else {}
		if bool(flt_adm.get("is_nemesis", false)) and str(flt.get("faction", "")) != host.state.player_faction:
			var nem_col = Color(1.0, 0.24, 0.26, 0.96)
			var nr_d = 10.5
			var n_dia = PackedVector2Array([
				fp + Vector2(0.0, -nr_d),
				fp + Vector2(nr_d, 0.0),
				fp + Vector2(0.0, nr_d),
				fp + Vector2(-nr_d, 0.0),
				fp + Vector2(0.0, -nr_d),
			])
			host.draw_polyline(n_dia, nem_col, 2.0)
			host.draw_string(ThemeDB.fallback_font, fp + Vector2(-11.0, -13.0), "NEM", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, nem_col)
		var is_q_disg = bool(flt.get("qship_disguised", false)) and StrategicStateType.is_qship_fleet(flt)
		if is_q_disg:
			var q_col = Color(1.0, 0.80, 0.30, 0.96)
			var qr_d = 9.5
			var q_dia = PackedVector2Array([
				fp + Vector2(0.0, -qr_d),
				fp + Vector2(qr_d, 0.0),
				fp + Vector2(0.0, qr_d),
				fp + Vector2(-qr_d, 0.0),
				fp + Vector2(0.0, -qr_d),
			])
			host.draw_polyline(q_dia, q_col, 1.9)
		if str(fid) == host.selected_fleet_id:
			host.draw_arc(fp, 11.5, 0.0, TAU, 20, Color(1.0, 1.0, 1.0, 0.95), 1.6)
			if AutonomousDetachmentsType.is_detachment(flt):
				var par_fid: String = str((flt["detachment"] as Dictionary).get("parent_fleet_id", ""))
				if par_fid != "" and host.state.fleets.has(par_fid):
					var par_sp: Vector2 = host._fleet_screen_pos(host.state.fleets[par_fid] as Dictionary)
					host.draw_dashed_line(fp, par_sp, Color(0.42, 0.96, 0.88, 0.65), 1.4, 5.0)
		elif str(fid) == host.hover_fleet_id:
			host.draw_arc(fp, 12.5, 0.0, TAU, 20, Color(0.55, 0.96, 1.0, 0.94), 1.5)
			var h_tag = "%s (%d)" % [str(flt.get("name", "Fleet")), (flt["ships"] as Array).size()]
			var h_y = -28.0 if pending_comms_by_fleet.has(str(fid)) else -16.0
			host.draw_string(font_bold, fp + Vector2(-40.0, h_y), h_tag, HORIZONTAL_ALIGNMENT_CENTER, 120.0, GameSettingsType.scaled_px(10), Color(0.88, 0.98, 1.0, 0.98))
		elif str(flt.get("sync_op_id", "")) != "" or host.sync_selected_ids.has(str(fid)):
			host.draw_arc(fp, 12.0, 0.0, TAU, 20, Color(1.0, 0.88, 0.38, 0.90), 1.5)
		if pending_comms_by_fleet.has(str(fid)):
			var pc: Dictionary = pending_comms_by_fleet[str(fid)]
			var is_rad: bool = (str(pc.get("kind", "radio")) == "radio")
			var pc_col: Color = Color(0.32, 0.94, 1.0, 0.95) if is_rad else Color(0.98, 0.86, 0.42, 0.95)
			var pc_pulse: float = 0.5 + 0.5 * sin(host.anim_t * 6.5)
			host.draw_arc(fp, 14.0 + pc_pulse * 4.5, 0.0, TAU, 24, Color(pc_col.r, pc_col.g, pc_col.b, 0.35 + 0.55 * (1.0 - pc_pulse)), 1.6)
			var inb_fmt: String = "⇣ ORDERS INBOUND (%.1fd)" if is_rad else "⇣ COURIER INBOUND (%.1fd)"
			var inb_lbl: String = inb_fmt % maxf(0.1, float(pc.get("days", 0.1)))
			host.draw_string(font_bold, fp + Vector2(-72.0, -16.0), inb_lbl, HORIZONTAL_ALIGNMENT_CENTER, 144.0, GameSettingsType.scaled_px(9), pc_col)
		if is_q_disg:
			host.draw_string(font, fp + Vector2(11.0, 4.0), "%d Q-MERCH" % (flt["ships"] as Array).size(), HORIZONTAL_ALIGNMENT_LEFT, -1, GameSettingsType.scaled_px(9), Color(1.0, 0.82, 0.34, 0.98))
		else:
			var m_tag = ""
			if str(flt.get("faction", "")) == host.state.player_faction:
				if AutonomousDetachmentsType.is_detachment(flt):
					m_tag = " DET"
				elif PatrolOpsType.is_investigating(flt):
					m_tag = " SWP"
				elif PatrolOpsType.is_patrolling(flt):
					m_tag = " PAT"
			var f_pill_txt = "%d%s" % [(flt["ships"] as Array).size(), m_tag]
			if is_frontier:
				var pill_sz: int = GameSettingsType.scaled_px(9)
				var pw: float = font_bold.get_string_size(f_pill_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, pill_sz).x + 10.0
				var pr_f = Rect2(fp.x + 10.0, fp.y - 7.0, pw, 14.0)
				host.draw_rect(pr_f, Color(0.022, 0.056, 0.078, 0.90), true)
				host.draw_rect(pr_f, Color(fcol.r, fcol.g, fcol.b, 0.68), false, 1.0)
				host.draw_string(font_bold, Vector2(pr_f.position.x, pr_f.position.y + 10.5), f_pill_txt, HORIZONTAL_ALIGNMENT_CENTER, pw, pill_sz, Color(0.90, 0.96, 0.98, 0.96))
			else:
				host.draw_string(font, fp + Vector2(9.0, 4.0), f_pill_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, GameSettingsType.scaled_px(10), fcol)
		# Build 270: Tier 1 Galaxy Map undercrewed badge pill for player fleets
		if str(flt.get("faction", "")) == host.state.player_faction:
			var fcs_m: Dictionary = BuPersType.fleet_crew_status(flt)
			if bool(fcs_m.get("undercrewed", false)):
				var cb_txt: String = str(fcs_m.get("badge", "CREW"))
				var cb_col: Color = fcs_m.get("color", Color(1.0, 0.78, 0.30)) as Color
				var cb_sz: int = GameSettingsType.scaled_px(8)
				var cb_w: float = font_bold.get_string_size(cb_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, cb_sz).x + 8.0
				var cb_r = Rect2(fp.x + 10.0, fp.y + 9.0, cb_w, 12.5)
				var cb_alpha: float = (0.78 + 0.22 * sin(host.anim_t * 5.2)) if str(fcs_m.get("severity", "")) == "crit" else 0.94
				host.draw_rect(cb_r, Color(0.08, 0.03, 0.03, 0.92), true)
				host.draw_rect(cb_r, Color(cb_col.r, cb_col.g, cb_col.b, cb_alpha), false, 1.1)
				host.draw_string(font_bold, Vector2(cb_r.position.x, cb_r.position.y + 9.5), cb_txt, HORIZONTAL_ALIGNMENT_CENTER, cb_w, cb_sz, Color(cb_col.r, cb_col.g, cb_col.b, cb_alpha))
	# Build 265 tweak: Clean, uncluttered Last-Known Fleet Sighting (LKS) diamond badge per system (full details in System panel on click)
	var lks_dict: Dictionary = oni_d.get("fleet_sightings", {}) as Dictionary
	var lks_max_age: float = OniSystemType.sighting_max_age_days(host.state)
	var lks_best_by_sys: Dictionary = {}
	for lfid_raw in lks_dict.keys():
		var lfid: String = str(lfid_raw)
		if not host.state.fleets.has(lfid):
			continue
		var lflt: Dictionary = host.state.fleets[lfid]
		if FogOfWarType.is_fleet_visible_galaxy(host.state, host.state.player_faction, lflt):
			continue
		var lrec: Dictionary = lks_dict[lfid] as Dictionary
		var lsid: String = str(lrec.get("sys_id", ""))
		if lsid == "" or not host.state.systems.has(lsid):
			continue
		var age_f: float = maxf(0.0, float(host.state.day_float) - float(lrec.get("last_seen_day", 0.0)))
		if age_f > lks_max_age:
			continue
		if not lks_best_by_sys.has(lsid) or age_f < float((lks_best_by_sys[lsid] as Dictionary)["age"]):
			lks_best_by_sys[lsid] = {"faction": str(lrec.get("faction", "")), "age": age_f}
	for lsid_k in lks_best_by_sys.keys():
		var lsid_s: String = str(lsid_k)
		var linfo: Dictionary = lks_best_by_sys[lsid_s] as Dictionary
		var age_b: float = float(linfo["age"])
		var alpha_b: float = clampf(1.0 - (age_b / maxf(1.0, lks_max_age)) * 0.50, 0.45, 0.95)
		var sp_g: Vector2 = host._world_to_screen(Vector2((host.state.systems[lsid_s] as Dictionary)["pos"])) + Vector2(-20.0, -10.0)
		var lcol: Color = StrategicStateType.faction_color(str(linfo["faction"])).lightened(0.20)
		lcol.a = alpha_b
		var dia_fill = PackedVector2Array([sp_g + Vector2(0.0, -6.5), sp_g + Vector2(6.5, 0.0), sp_g + Vector2(0.0, 6.5), sp_g + Vector2(-6.5, 0.0)])
		var dia_out = PackedVector2Array([sp_g + Vector2(0.0, -6.5), sp_g + Vector2(6.5, 0.0), sp_g + Vector2(0.0, 6.5), sp_g + Vector2(-6.5, 0.0), sp_g + Vector2(0.0, -6.5)])
		host.draw_colored_polygon(dia_fill, Color(0.03, 0.05, 0.09, 0.92 * alpha_b))
		host.draw_polyline(dia_out, lcol, 1.8)
		host.draw_string(font_bold, sp_g + Vector2(-3.0, 3.5), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, GameSettingsType.scaled_px(9), lcol)
	# Build 203: Physical Messenger Boats moving on the 4X Galaxy Map
	var pending_couriers: Array = oni_d.get("pending_couriers", []) as Array
	for cr_v in pending_couriers:
		var cr: Dictionary = cr_v as Dictionary
		var cr_fac: String = str(cr.get("faction", ""))
		var cur_s: String = str(cr.get("cur_sys_id", ""))
		var nxt_s: String = str(cr.get("next_sys_id", ""))
		var cr_vis: bool = (cr_fac == host.state.player_faction)
		if not cr_vis:
			var v_cur: Dictionary = vis_by_sys.get(cur_s, {}) as Dictionary
			var v_nxt: Dictionary = vis_by_sys.get(nxt_s, {}) as Dictionary
			cr_vis = bool(v_cur.get("visible", false)) or bool(v_nxt.get("visible", false))
		if not cr_vis:
			continue
		var cr_wp: Vector2 = Vector2(cr.get("world_pos", Vector2.ZERO))
		var cr_sp: Vector2 = host._world_to_screen(cr_wp)
		var cr_col: Color = Color(0.98, 0.86, 0.42, 0.96) if cr_fac == host.state.player_faction else Color(1.0, 0.48, 0.36, 0.96)
		var tgt_s: String = str(cr.get("target_sys_id", ""))
		if host.state.systems.has(tgt_s):
			var tgt_sp: Vector2 = host._world_to_screen(Vector2((host.state.systems[tgt_s] as Dictionary)["pos"]))
			host.draw_dashed_line(cr_sp, tgt_sp, Color(cr_col.r, cr_col.g, cr_col.b, 0.40), 1.2, 5.0)
		var dir_v: Vector2 = Vector2.RIGHT
		if host.state.systems.has(nxt_s):
			var nxt_sp: Vector2 = host._world_to_screen(Vector2((host.state.systems[nxt_s] as Dictionary)["pos"]))
			if nxt_sp.distance_to(cr_sp) > 1.0:
				dir_v = (nxt_sp - cr_sp).normalized()
		var perp_v: Vector2 = Vector2(-dir_v.y, dir_v.x)
		var dart_pts = PackedVector2Array([
			cr_sp + dir_v * 7.5,
			cr_sp - dir_v * 4.5 + perp_v * 4.2,
			cr_sp - dir_v * 2.0,
			cr_sp - dir_v * 4.5 - perp_v * 4.2
		])
		host.draw_colored_polygon(dart_pts, cr_col)
		host.draw_string(font, cr_sp + Vector2(8.0, 3.0), "COURIER", HORIZONTAL_ALIGNMENT_LEFT, -1, GameSettingsType.scaled_px(9), cr_col)
	# Build 216: Hop-by-hop Radio Relay Signals moving along star-system sensor relays
	var sig_pulse: float = 0.5 + 0.5 * sin(host.anim_t * 8.0)
	for ro_v in p_rad_list:
		if typeof(ro_v) != TYPE_DICTIONARY:
			continue
		var ro: Dictionary = ro_v
		if str(ro.get("faction", "")) != host.state.player_faction:
			continue
		var r_cur_s: String = str(ro.get("cur_sys_id", ""))
		var r_nxt_s: String = str(ro.get("next_sys_id", ""))
		var r_rem_p: Array = ro.get("remaining_path", []) as Array
		var sig_wp: Vector2 = Vector2(ro.get("world_pos", Vector2.ZERO))
		var sig_sp: Vector2 = host._world_to_screen(sig_wp)
		var sig_col = Color(0.32, 0.95, 1.0, 0.96)
		var relay_col = Color(0.28, 0.92, 1.0, 0.48)
		# Relay path preview from signal packet through remaining star hops
		var prev_pt: Vector2 = sig_sp
		if r_nxt_s != "" and r_nxt_s != r_cur_s and host.state.systems.has(r_nxt_s):
			var nxt_sp_r: Vector2 = host._world_to_screen(Vector2((host.state.systems[r_nxt_s] as Dictionary)["pos"]))
			host.draw_dashed_line(prev_pt, nxt_sp_r, relay_col, 1.6, 6.0)
			prev_pt = nxt_sp_r
		for hop_raw in r_rem_p:
			var h_sid: String = str(hop_raw)
			if host.state.systems.has(h_sid):
				var h_sp: Vector2 = host._world_to_screen(Vector2((host.state.systems[h_sid] as Dictionary)["pos"]))
				host.draw_dashed_line(prev_pt, h_sp, relay_col, 1.6, 6.0)
				prev_pt = h_sp
		# Sensor relay node rings on current & next relay stars
		for relay_sid in [r_cur_s, r_nxt_s]:
			if relay_sid != "" and host.state.systems.has(relay_sid):
				var rel_sp: Vector2 = host._world_to_screen(Vector2((host.state.systems[relay_sid] as Dictionary)["pos"]))
				host.draw_arc(rel_sp, 14.0 + sig_pulse * 3.5, 0.0, TAU, 22, Color(0.32, 0.95, 1.0, 0.42 + 0.35 * sig_pulse), 1.4)
		# Signal wavefront packet + directional tail + arcs
		var sdir: Vector2 = Vector2.RIGHT
		if r_nxt_s != "" and host.state.systems.has(r_nxt_s):
			var s_nxt_sp: Vector2 = host._world_to_screen(Vector2((host.state.systems[r_nxt_s] as Dictionary)["pos"]))
			if s_nxt_sp.distance_to(sig_sp) > 1.0:
				sdir = (s_nxt_sp - sig_sp).normalized()
		var s_ang: float = sdir.angle()
		host.draw_line(sig_sp - sdir * 18.0, sig_sp, Color(0.32, 0.95, 1.0, 0.55), 2.2)
		host.draw_circle(sig_sp, 4.2, Color(0.86, 0.99, 1.0, 0.98))
		host.draw_arc(sig_sp, 7.5, s_ang - 0.85, s_ang + 0.85, 14, sig_col, 1.7)
		host.draw_arc(sig_sp, 11.5, s_ang - 0.70, s_ang + 0.70, 14, Color(0.32, 0.95, 1.0, 0.65), 1.4)
		var sig_lbl: String = ("SIGNAL (PURSUING) %.1fd" if bool(ro.get("pursuing", false)) else "SIGNAL %.1fd") % maxf(0.1, float(ro.get("days_left", 0.1)))
		host.draw_string(font_bold, sig_sp + Vector2(12.0, 3.0), sig_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, GameSettingsType.scaled_px(9), sig_col)
	# Build 176: Seamless miniature Star System Orrery preview as the player zooms in on a star
	if host.map_zoom > ORRERY_PREVIEW_START:
		var focus_sid: String = host._focus_preview_system_id()
		if focus_sid != "" and host.state.systems.has(focus_sid):
			var preview_t: float = clampf((host.map_zoom - ORRERY_PREVIEW_START) / (ORRERY_HANDOFF_ZOOM - ORRERY_PREVIEW_START), 0.0, 1.0)
			if focus_sid != host._preview_sys_id or host._preview_orrery.is_empty() or host._preview_refresh_accum >= 0.40:
				host._preview_sys_id = focus_sid
				host._preview_orrery = SystemOrreryDataType.build_system_orrery(host.state, focus_sid)
				host._preview_refresh_accum = 0.0
			var live_prev: Dictionary = SystemOrreryDataType.collect_live_entities(host.state, focus_sid, host._preview_orrery, host.anim_t)
			var hl_r: float = float(host._preview_orrery.get("hyper_limit_radius", SystemOrreryDataType.HYPER_LIMIT_RADIUS))
			var avail: float = minf(host.size.x * 0.44, (host.size.y - 120.0) * 0.44)
			var fit_z: float = clampf(avail / maxf(240.0, hl_r + 54.0), 0.72, 1.35)
			var px_scale: float = lerpf(0.065, fit_z, pow(preview_t, 1.55))
			var sp_focus: Vector2 = host._world_to_screen(Vector2((host.state.systems[focus_sid] as Dictionary)["pos"]))
			StarSystemViewType.draw_orrery_preview(host, host._preview_orrery, live_prev, sp_focus, px_scale, smoothstep(0.0, 1.0, preview_t), host.anim_t)
	# Build 322: Falling Frontier-style thin angled leader-line hover/selection telemetry bracket
	var focus_br_sid: String = host.hover_sys_id if (host.hover_sys_id != "" and host.state.systems.has(host.hover_sys_id)) else (host.selected_sys_id if (host.selected_sys_id != "" and host.state.systems.has(host.selected_sys_id)) else "")
	if focus_br_sid != "" and not host._dive_active and dive_fade > 0.65:
		_draw_telemetry_leader_bracket(focus_br_sid, font, font_bold)
	# Build 270: Left-click-drag marquee multi-fleet selection box
	if host._box_selecting and host._box_start.distance_to(host._box_end) >= 6.0:
		var mrect: Rect2 = Rect2(host._box_start, host._box_end - host._box_start).abs()
		var mcol: Color = Color(1.0, 0.86, 0.36, 0.92) if host._box_additive else Color(0.38, 0.94, 0.88, 0.92)
		host.draw_rect(mrect, Color(mcol.r, mcol.g, mcol.b, 0.13), true)
		host.draw_rect(mrect, mcol, false, 1.5)
		var hit_cnt: int = 0
		var hit_rect: Rect2 = mrect.grow(8.0)
		for fid_m in host.state.fleets.keys():
			var flt_m: Dictionary = host.state.fleets[fid_m]
			if str(flt_m.get("faction", "")) != host.state.player_faction:
				continue
			var fsp_m: Vector2 = host._fleet_screen_pos(flt_m)
			if hit_rect.has_point(fsp_m):
				hit_cnt += 1
				host.draw_arc(fsp_m, 14.5, 0.0, TAU, 20, mcol, 1.8)
		var m_txt: String = ("ADD %d FLEET%s" if host._box_additive else "%d FLEET%s") % [hit_cnt, "" if hit_cnt == 1 else "S"]
		var m_sz: int = GameSettingsType.scaled_px(10)
		var m_w: float = font_bold.get_string_size(m_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, m_sz).x + 12.0
		var m_pill = Rect2(mrect.end.x - m_w, mrect.end.y + 4.0, m_w, 16.0)
		host.draw_rect(m_pill, Color(0.02, 0.05, 0.08, 0.92), true)
		host.draw_rect(m_pill, mcol, false, 1.1)
		host.draw_string(font_bold, Vector2(m_pill.position.x, m_pill.position.y + 12.0), m_txt, HORIZONTAL_ALIGNMENT_CENTER, m_w, m_sz, mcol)

func _format_callout_sys_title(raw_name: String) -> String:
	var up: String = raw_name.strip_edges().to_upper()
	for sfx in [" SYSTEM", " BELT", " TERMINUS", " STATION", " REACH", " DRIFT", " FRINGE", " GATE", " NINE"]:
		if up.ends_with(sfx):
			return up
	return up + " SYSTEM"


func _callout_yard_name(sys_id: String, s: Dictionary) -> String:
	var explicit_y: String = str(s.get("shipyard_name", ""))
	if explicit_y != "":
		return explicit_y.to_upper()
	match sys_id:
		"manticore":
			return "HMSS HEPHAESTUS"
		"haven":
			return "NOUVEAU PARIS YARDS"
		"bolthole":
			return "BOLTHOLE YARDS"
		"new_berlin":
			return "POTSDAM ORBITAL YARDS"
		"silesia":
			return "SIDMORE DOCKS"
		"grayson":
			return "BLACKBIRD YARD"
		"trevors_star":
			return "SAN MARTIN DOCKS"
		_:
			return "ORBITAL SHIPYARD"


func _draw_telemetry_leader_bracket(sys_id: String, font: Font, font_bold: Font) -> void:
	if host.state == null or not host.state.systems.has(sys_id):
		return
	var s: Dictionary = host.state.systems[sys_id] as Dictionary
	var sp: Vector2 = host._world_to_screen(Vector2(s["pos"]))
	var owner_id: String = str(s.get("owner", ""))
	var is_sel_br: bool = (sys_id == host.selected_sys_id and host.hover_sys_id != sys_id)
	var accent: Color = Color(0.455, 0.898, 0.835, 0.92)
	var top_bar: Color = accent if is_sel_br else Color(0.56, 0.96, 0.90, 0.96)
	var line1: String = _format_callout_sys_title(str(s.get("name", sys_id)))
	var ow_short: String = "UNCLAIMED" if owner_id == "" else str((StrategicStateType.FACTION_DEFS.get(owner_id, {}) as Dictionary).get("short", owner_id.to_upper()))
	var is_capital: bool = (sys_id == "manticore" or sys_id == "haven" or sys_id == "new_berlin" or sys_id == "silesia" or bool(s.get("capital", false)))
	var has_yard: bool = bool(s.get("shipyard", false))
	var line2: String = ""
	if owner_id == "neutral":
		var polity_lbl: String = str(s.get("name", sys_id)).to_upper()
		if MinorPolitiesType.is_minor_polity(sys_id):
			var mp_c: Dictionary = MinorPolitiesType.get_polity(host.state, sys_id)
			polity_lbl = str(mp_c.get("name", polity_lbl)).to_upper()
		line2 = "INDEPENDENT · %s" % polity_lbl
	elif owner_id == "":
		line2 = "UNCLAIMED FRONTIER · ECON %d" % int(s.get("econ", 0))
	elif is_capital and has_yard:
		line2 = "%s CAPITAL · %s" % [ow_short, _callout_yard_name(sys_id, s)]
	elif is_capital:
		line2 = "%s CAPITAL · ECON %d" % [ow_short, int(s.get("econ", 0))]
	elif has_yard:
		line2 = "%s SHIPYARD · %s" % [ow_short, _callout_yard_name(sys_id, s)]
	else:
		line2 = "%s SYSTEM · ECON %d · MSL %d" % [ow_short, int(s.get("econ", 0)), int(s.get("msl_prod", 0))]
	var caps = PackedStringArray()
	if bool(s.get("wormhole_hub", false)):
		caps.append("WORMHOLE HUB")
	var flt_cnt_br: int = 0
	for flt_v in host.state.fleets_in_system(sys_id):
		var fd_v: Dictionary = flt_v as Dictionary
		if FogOfWarType.is_fleet_visible_galaxy(host.state, host.state.player_faction, fd_v):
			flt_cnt_br += 1
	if flt_cnt_br > 0:
		caps.append("%d FLEET%s" % [flt_cnt_br, "" if flt_cnt_br == 1 else "S"])
	var sn_t: int = int(s.get("sensor_net_tier", 0))
	if sn_t > 0:
		caps.append("T%d SENSOR NET" % sn_t)
	var ft_t: int = int(host.state.get_system_fort_tier(s))
	if ft_t > 0:
		caps.append("FORT T%d" % ft_t)
	if str(s.get("blockaded_by", "")) != "":
		caps.append("BLOCKADED")
	if not (s.get("siege", {}) as Dictionary).is_empty():
		caps.append("UNDER SIEGE")
	if caps.size() < 2:
		caps.append("ECON %d · MSL %d · SPR %d" % [int(s.get("econ", 0)), int(s.get("msl_prod", 0)), int(s.get("spares_prod", 0))])
	var line3: String = " · ".join(caps)
	var sz1: int = GameSettingsType.scaled_px(14)
	var sz2: int = GameSettingsType.scaled_px(11)
	var sz3: int = GameSettingsType.scaled_px(11)
	var w1: float = font_bold.get_string_size(line1, HORIZONTAL_ALIGNMENT_LEFT, -1, sz1).x
	var w2: float = font.get_string_size(line2, HORIZONTAL_ALIGNMENT_LEFT, -1, sz2).x
	var w3: float = font.get_string_size(line3, HORIZONTAL_ALIGNMENT_LEFT, -1, sz3).x
	var pad_x: float = 13.0
	var box_w: float = maxf(290.0, maxf(w1, maxf(w2, w3)) + pad_x * 2.0)
	var box_h: float = 76.0
	var lead_gap: float = 20.0
	var elbow_off: float = 28.0
	var flip_left: bool = (sp.x + elbow_off + lead_gap + box_w > host.size.x - 16.0)
	var prefer_left: bool = (sp.x - elbow_off - lead_gap - box_w >= 16.0) and (sp.x > host.size.x * 0.20 and sp.x < host.size.x * 0.56)
	if prefer_left:
		flip_left = true
	var flip_up: bool = (sp.y - 84.0 - box_h < 92.0)
	var elbow_x: float = sp.x + (-elbow_off if flip_left else elbow_off)
	var box_x: float = (elbow_x - box_w - lead_gap) if flip_left else (elbow_x + lead_gap)
	var box_y: float = (sp.y + 34.0) if flip_up else (sp.y - box_h * 0.5 - 12.0)
	box_x = clampf(box_x, 16.0, maxf(16.0, host.size.x - box_w - 16.0))
	box_y = clampf(box_y, 92.0, maxf(92.0, host.size.y - box_h - 32.0))
	var b_rect = Rect2(box_x, box_y, box_w, box_h)
	# Crisp corner lock ticks around the star
	var br_r: float = 16.0
	host.draw_line(sp + Vector2(-br_r, -br_r), sp + Vector2(-br_r + 5.5, -br_r), accent, 1.35, true)
	host.draw_line(sp + Vector2(-br_r, -br_r), sp + Vector2(-br_r, -br_r + 5.5), accent, 1.35, true)
	host.draw_line(sp + Vector2(br_r, -br_r), sp + Vector2(br_r - 5.5, -br_r), accent, 1.35, true)
	host.draw_line(sp + Vector2(br_r, -br_r), sp + Vector2(br_r, -br_r + 5.5), accent, 1.35, true)
	host.draw_line(sp + Vector2(-br_r, br_r), sp + Vector2(-br_r + 5.5, br_r), accent, 1.35, true)
	host.draw_line(sp + Vector2(-br_r, br_r), sp + Vector2(-br_r, br_r - 5.5), accent, 1.35, true)
	host.draw_line(sp + Vector2(br_r, br_r), sp + Vector2(br_r - 5.5, br_r), accent, 1.35, true)
	host.draw_line(sp + Vector2(br_r, br_r), sp + Vector2(br_r, br_r - 5.5), accent, 1.35, true)
	# Thin angled leader line from star ring to box side midpoint (Mockup 3 style)
	var attach_pt = Vector2(b_rect.end.x if flip_left else b_rect.position.x, b_rect.position.y + box_h * 0.42)
	var knee_x: float = (b_rect.end.x + 22.0) if flip_left else (b_rect.position.x - 22.0)
	var knee_pt = Vector2(knee_x, attach_pt.y)
	var lead_v: Vector2 = knee_pt - sp
	var lead_dir: Vector2 = lead_v.normalized() if lead_v.length_squared() > 1e-6 else (Vector2(-1.0, 0.0) if flip_left else Vector2(1.0, 0.0))
	var anchor_start: Vector2 = sp + lead_dir * br_r
	var l_col = Color(accent.r, accent.g, accent.b, 0.80)
	host.draw_line(anchor_start, knee_pt, l_col, 1.2, true)
	host.draw_line(knee_pt, attach_pt, l_col, 1.2, true)
	host.draw_circle(anchor_start, 2.2, accent)
	# Large, crisp Mockup 3 translucent 3-line callout box
	host.draw_rect(b_rect, Color(0.039, 0.082, 0.110, 0.93), true)
	host.draw_rect(b_rect, Color(accent.r, accent.g, accent.b, 0.72), false, 1.3)
	host.draw_line(b_rect.position, Vector2(b_rect.end.x, b_rect.position.y), top_bar, 2.0)
	host.draw_string(font_bold, Vector2(b_rect.position.x + pad_x, b_rect.position.y + 24.0), line1, HORIZONTAL_ALIGNMENT_LEFT, box_w - pad_x * 2.0, sz1, Color(0.93, 0.97, 0.98, 0.99))
	host.draw_string(font, Vector2(b_rect.position.x + pad_x, b_rect.position.y + 45.0), line2, HORIZONTAL_ALIGNMENT_LEFT, box_w - pad_x * 2.0, sz2, Color(0.72, 0.86, 0.88, 0.95))
	host.draw_string(font, Vector2(b_rect.position.x + pad_x, b_rect.position.y + 64.0), line3, HORIZONTAL_ALIGNMENT_LEFT, box_w - pad_x * 2.0, sz3, Color(0.52, 0.78, 0.81, 0.94))


func _draw_transit_chevrons(a: Vector2, b: Vector2, col: Color) -> void:
	var seg: Vector2 = b - a
	var slen: float = seg.length()
	if slen < 34.0:
		return
	var dir: Vector2 = seg / slen
	var perp = Vector2(-dir.y, dir.x)
	var clusters: int = clampi(int(slen / 95.0), 1, 3)
	for ci in range(clusters):
		var base_frac: float = float(ci) / float(clusters)
		var frac: float = fposmod(base_frac + host.anim_t * 0.32, 1.0)
		var edge_fade: float = clampf(minf(frac, 1.0 - frac) / 0.14, 0.0, 1.0)
		if edge_fade <= 0.02:
			continue
		var c_col = Color(col.r, col.g, col.b, col.a * edge_fade)
		var base_p: Vector2 = a.lerp(b, frac)
		for k in range(-1, 2):
			var cp: Vector2 = base_p + dir * (float(k) * 5.2)
			var pts = PackedVector2Array([
				cp - dir * 3.8 + perp * 3.2,
				cp + dir * 2.2,
				cp - dir * 3.8 - perp * 3.2,
			])
			host.draw_polyline(pts, c_col, 1.35, true)
