extends SceneTree

# Phase 0 (Build 420): Deterministic Live Metal 48v48 Performance Profiling Harness.
# Run WINDOWED (NOT --headless!) so real Apple Silicon Metal GPU times and draw calls are measured:
#   /Applications/Godot.app/Contents/MacOS/Godot --path . --windowed --resolution 1920x1080 \
#     --script res://tools/perf_harness_48v48.gd -- --tag build420_baseline
# Outputs JSON summary + per-frame CSV into tools/ui_audit_out/ (gitignored).

const OUT_DIR := "res://tools/ui_audit_out"
const PLAYTEST_SCENE := "res://scenes/playtest.tscn"
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const ShipSpriteLibraryType = preload("res://scripts/ui/ship_sprite_library.gd")

var _tag: String = "build420_baseline"
var _target_size := Vector2i(1920, 1080)
var _soak_seconds: int = 0
var _csv_rows: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	_parse_args()
	_run_benchmark.call_deferred()


func _parse_args() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for i in range(args.size()):
		if args[i] == "--tag" and i + 1 < args.size():
			_tag = args[i + 1].strip_edges()
		elif args[i] == "--soak" and i + 1 < args.size():
			_soak_seconds = maxi(0, int(args[i + 1]))
		elif args[i] == "--res" and i + 1 < args.size():
			var parts: PackedStringArray = args[i + 1].split("x")
			if parts.size() == 2:
				_target_size = Vector2i(maxi(800, int(parts[0])), maxi(600, int(parts[1])))


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _build_48v48_scenario() -> Dictionary:
	var rm_fleet: Array = [
		"medusa_sdp", "medusa_sdp", "medusa_sdp", "medusa_sdp", "medusa_sdp", "medusa_sdp", "medusa_sdp", "medusa_sdp",
		"reliant", "reliant", "reliant", "reliant", "reliant", "reliant", "reliant", "reliant",
		"minotaur_clac", "minotaur_clac",
		"star_knight", "star_knight", "star_knight", "star_knight", "star_knight", "star_knight", "star_knight", "star_knight",
		"crusader", "crusader", "crusader", "crusader", "crusader", "crusader", "crusader", "crusader", "crusader", "crusader",
		"courageous", "courageous", "courageous", "courageous", "courageous", "courageous", "courageous", "courageous",
		"falcon", "falcon", "falcon", "falcon",
	]
	var pn_fleet: Array = [
		"astra", "astra", "astra", "astra", "astra", "astra", "astra", "astra",
		"mars_b", "mars_b", "mars_b", "mars_b", "mars_b", "mars_b", "mars_b", "mars_b",
		"sword", "sword", "sword", "sword", "sword", "sword", "sword", "sword",
		"conqueror", "conqueror", "conqueror", "conqueror", "conqueror", "conqueror",
		"conqueror", "conqueror", "conqueror", "conqueror", "conqueror", "conqueror",
		"brilliance", "brilliance", "brilliance", "brilliance", "brilliance", "brilliance", "brilliance", "brilliance",
		"bastogne", "bastogne", "bastogne", "bastogne",
	]
	return {
		"id": "perf_harness_48v48",
		"name": "Perf Harness 48v48 (Deterministic Stress)",
		"description": "Standardized 48v48 Metal profiling scenario.",
		"builtin": true,
		"stakes": "ordinary",
		"hidden_enemies": false,
		"friendly_fleet": rm_fleet,
		"hostile_fleet": pn_fleet,
		"ship_overrides": {"friendly": [], "hostile": []},
		"zones": [
			{"id": "fz1", "side": "friendly", "name": "RMN Main Wall", "facing_deg": 0.0, "rect": {"x": -78.0, "y": -110.0, "w": 44.0, "h": 220.0}},
			{"id": "hz1", "side": "hostile", "name": "Havenite Main Wall", "facing_deg": 180.0, "rect": {"x": 34.0, "y": -110.0, "w": 44.0, "h": 220.0}},
		],
		"reinforcements": [],
		"terrain": [],
		"traders": [],
		"crippled_ships": [],
		"primary_objective": {
			"kind": "defeat_enemies", "target_id": "", "turns_needed": 1, "commander_id": "",
			"label": "Break the Havenite Wall of Battle",
		},
		"optional_objectives": [],
	}


func _prepare_friendly_fleet(playtest: Control, launch_lacs: bool) -> void:
	var friendlies: Array = playtest.get("friendlies") as Array
	var hostiles: Array = playtest.get("hostiles") as Array
	var lac_ops: Variant = playtest.get("lac_ops")
	var living_h: Array = []
	for h_raw in hostiles:
		var hd: Dictionary = h_raw as Dictionary
		if bool(hd.get("alive", false)):
			living_h.append(hd)
	for f_raw in friendlies:
		var fd: Dictionary = f_raw as Dictionary
		if not bool(fd.get("alive", false)):
			continue
		fd["cm_posture"] = "standard"
		fd["auto_wedge"] = "broadside"
		fd["pod_auto_roll"] = true
		if launch_lacs and bool(fd.get("clac_carrier", false)) and lac_ops != null:
			lac_ops.call("launch_squadrons", fd, 4)


func _fire_friendly_salvo_wave(playtest: Control) -> void:
	var friendlies: Array = playtest.get("friendlies") as Array
	var hostiles: Array = playtest.get("hostiles") as Array
	var salvo_ops: Variant = playtest.get("salvo_ops")
	var pod_ops: Variant = playtest.get("pod_ops")
	if salvo_ops == null:
		return
	var living_h: Array = []
	for h_raw in hostiles:
		var hd: Dictionary = h_raw as Dictionary
		if bool(hd.get("alive", false)):
			living_h.append(hd)
	if living_h.is_empty():
		return
	var h_idx: int = 0
	for f_raw in friendlies:
		var fd: Dictionary = f_raw as Dictionary
		if not bool(fd.get("alive", false)):
			continue
		if int(fd.get("magazine", 0)) <= 0:
			continue
		var tgt: Dictionary = living_h[h_idx % living_h.size()] as Dictionary
		h_idx += 1
		var tubes: Array = salvo_ops.call("_effective_launcher_boxes", fd) as Array
		if tubes.size() > 0:
			var wave_tubes: Array = []
			var take_n: int = mini(tubes.size(), 12)
			for ti in range(take_n):
				wave_tubes.append(tubes[ti])
			salvo_ops.call("_spawn_salvo", fd, tgt, wave_tubes, false, false, 0.0, 2, false, 0, "standard")
		if pod_ops != null and bool(fd.get("pod_layer", false)) and int(fd.get("pods_left", 0)) > 0:
			pod_ops.call("roll_pods_now", fd, tgt, 2, "standard", 1.5, 0, false)


func _keep_battle_running(playtest: Control) -> void:
	var st: String = str(playtest.get("state"))
	if st == "plan":
		_fire_friendly_salvo_wave(playtest)
		if playtest.has_method("_on_commit"):
			playtest.call("_on_commit", true)
	elif st == "pause":
		playtest.set("state", "exec")


func _mean(arr: PackedFloat64Array) -> float:
	if arr.is_empty():
		return 0.0
	var s: float = 0.0
	for v in arr:
		s += v
	return s / float(arr.size())


func _percentile(arr: PackedFloat64Array, pct: float) -> float:
	if arr.is_empty():
		return 0.0
	var sorted: Array[float] = []
	sorted.resize(arr.size())
	for i in range(arr.size()):
		sorted[i] = arr[i]
	sorted.sort()
	var idx: int = clampi(int(ceil((pct / 100.0) * float(sorted.size()))) - 1, 0, sorted.size() - 1)
	return sorted[idx]


func _count_living(arr: Array) -> int:
	var c: int = 0
	for item in arr:
		if bool((item as Dictionary).get("alive", false)):
			c += 1
	return c


func _count_live_salvos(arr: Array) -> int:
	var c: int = 0
	for item in arr:
		if not bool((item as Dictionary).get("dead", false)):
			c += 1
	return c


func _dict_avg_ms(sums: Dictionary, frames: int) -> Dictionary:
	var out: Dictionary = {}
	var denom: float = maxf(1.0, float(frames)) * 1000.0
	var keys: Array = sums.keys()
	keys.sort()
	for k in keys:
		var ks: String = str(k)
		if ks == "sim_steps_count":
			out[ks] = int(sums[k])
		else:
			out[ks] = snappedf(float(sums[k]) / denom, 0.001)
	return out


func _run_stage(
	playtest: Control,
	stage_name: String,
	zoom_val: float,
	speed_val: float,
	bloom_on: bool,
	flow_mode: String,
	frame_count: int,
	main_vp_rid: RID,
	ship3d_vp_rid: RID,
	ship3d_vp: Viewport,
	ship3d_layer: Variant,
	cam_pos_val: Vector2 = Vector2.ZERO
) -> Dictionary:
	GameSettingsType.set_tactical_flow_mode(flow_mode, false)
	var vvfx: Variant = playtest.get("vector_vfx")
	if vvfx != null:
		vvfx.call("set_bloom_enabled", bloom_on)
	playtest.set("cam_follow", false)
	playtest.set("cam_pos", cam_pos_val)
	playtest.set("zoom", zoom_val)
	playtest.set("_zoom_target", -1.0)
	playtest.set("sim_speed", speed_val)
	playtest.call("queue_redraw")

	# Brief settle after camera/HDR/mode switch
	for _w in range(8):
		_keep_battle_running(playtest)
		await process_frame

	var frame_ms_arr := PackedFloat64Array()
	var cpu_sim_arr := PackedFloat64Array()
	var cpu_draw_arr := PackedFloat64Array()
	var gpu_main_arr := PackedFloat64Array()
	var gpu_3d_arr := PackedFloat64Array()
	var gpu_tot_arr := PackedFloat64Array()
	var rs_cpu_arr := PackedFloat64Array()
	var dc_arr := PackedFloat64Array()
	var prim_arr := PackedFloat64Array()
	var s3d_arr := PackedFloat64Array()
	var salvos_arr := PackedFloat64Array()
	var cms_arr := PackedFloat64Array()
	var pods_arr := PackedFloat64Array()
	var ram_arr := PackedFloat64Array()
	var vram_arr := PackedFloat64Array()

	var sim_sums: Dictionary = {}
	var draw_sums: Dictionary = {}
	var total_sim_steps: int = 0
	var sampled_frames: int = 0

	var p_sim_dict: Dictionary = playtest.get("perf_profile_sim") as Dictionary
	var p_draw_dict: Dictionary = playtest.get("perf_profile_draw") as Dictionary
	p_sim_dict.clear()
	p_draw_dict.clear()

	var prev_us: int = Time.get_ticks_usec()
	for fi in range(frame_count):
		if str(playtest.get("state")) == "over":
			break
		_keep_battle_running(playtest)
		p_sim_dict.clear()
		p_draw_dict.clear()
		await process_frame
		var now_us: int = Time.get_ticks_usec()
		var f_ms: float = float(now_us - prev_us) / 1000.0
		prev_us = now_us

		var s_us: int = int(p_sim_dict.get("sim_total_us", 0))
		var s_steps: int = int(p_sim_dict.get("sim_steps_count", 0))
		var d_us: int = int(p_draw_dict.get("draw_total_us", 0)) + int(p_draw_dict.get("neon_total_us", 0))
		for sk in p_sim_dict.keys():
			sim_sums[sk] = int(sim_sums.get(sk, 0)) + int(p_sim_dict[sk])
		for dk in p_draw_dict.keys():
			draw_sums[dk] = int(draw_sums.get(dk, 0)) + int(p_draw_dict[dk])
		total_sim_steps += s_steps

		var g_main: float = RenderingServer.viewport_get_measured_render_time_gpu(main_vp_rid)
		var g_3d_active: bool = ship3d_vp_rid.is_valid() and ship3d_vp != null and ship3d_vp.render_target_update_mode != SubViewport.UPDATE_DISABLED
		var g_3d: float = RenderingServer.viewport_get_measured_render_time_gpu(ship3d_vp_rid) if g_3d_active else 0.0
		var rs_cpu: float = RenderingServer.viewport_get_measured_render_time_cpu(main_vp_rid)
		var dcs: float = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var prims: float = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		var ram_mb: float = Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
		var vram_mb: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)
		var s3d_cnt: int = int(ship3d_layer.get("_frame_total")) if ship3d_layer != null else 0
		var sal_cnt: int = _count_live_salvos(playtest.get("missiles") as Array)
		var cm_cnt: int = (playtest.get("cms") as Array).size()
		var pod_ops_v: Variant = playtest.get("pod_ops")
		var pod_cnt: int = (pod_ops_v.get("active_pods") as Array).size() if pod_ops_v != null else 0

		var c_sim_ms: float = float(s_us) / 1000.0
		var c_draw_ms: float = float(d_us) / 1000.0
		var g_tot: float = g_main + g_3d

		frame_ms_arr.append(f_ms)
		cpu_sim_arr.append(c_sim_ms)
		cpu_draw_arr.append(c_draw_ms)
		gpu_main_arr.append(g_main)
		gpu_3d_arr.append(g_3d)
		gpu_tot_arr.append(g_tot)
		rs_cpu_arr.append(rs_cpu)
		dc_arr.append(dcs)
		prim_arr.append(prims)
		s3d_arr.append(float(s3d_cnt))
		salvos_arr.append(float(sal_cnt))
		cms_arr.append(float(cm_cnt))
		pods_arr.append(float(pod_cnt))
		ram_arr.append(ram_mb)
		vram_arr.append(vram_mb)
		sampled_frames += 1

		_csv_rows.append("%s,%d,%.3f,%.3f,%d,%.3f,%.3f,%.3f,%.3f,%.3f,%.0f,%.0f,%d,%d,%d,%d,%.1f,%.1f" % [
			stage_name, fi, f_ms, c_sim_ms, s_steps, c_draw_ms, g_main, g_3d, g_tot, rs_cpu,
			dcs, prims, s3d_cnt, sal_cnt, cm_cnt, pod_cnt, ram_mb, vram_mb,
		])

	var sim_per_step_ms: float = (float(sim_sums.get("sim_total_us", 0)) / 1000.0) / maxf(1.0, float(total_sim_steps))
	var summary: Dictionary = {
		"stage": stage_name,
		"frames": sampled_frames,
		"zoom": zoom_val,
		"sim_speed": speed_val,
		"bloom_hdr": bloom_on,
		"flow_mode": flow_mode,
		"living_friendlies": _count_living(playtest.get("friendlies") as Array),
		"living_hostiles": _count_living(playtest.get("hostiles") as Array),
		"frame_total_ms": {"avg": snappedf(_mean(frame_ms_arr), 0.01), "p95": snappedf(_percentile(frame_ms_arr, 95.0), 0.01), "p99": snappedf(_percentile(frame_ms_arr, 99.0), 0.01)},
		"cpu_sim_ms": {"avg": snappedf(_mean(cpu_sim_arr), 0.01), "p95": snappedf(_percentile(cpu_sim_arr, 95.0), 0.01), "p99": snappedf(_percentile(cpu_sim_arr, 99.0), 0.01)},
		"sim_per_step_ms": snappedf(sim_per_step_ms, 0.01),
		"sim_steps_total": total_sim_steps,
		"cpu_draw_ms": {"avg": snappedf(_mean(cpu_draw_arr), 0.01), "p95": snappedf(_percentile(cpu_draw_arr, 95.0), 0.01), "p99": snappedf(_percentile(cpu_draw_arr, 99.0), 0.01)},
		"gpu_main_ms": {"avg": snappedf(_mean(gpu_main_arr), 0.01), "p95": snappedf(_percentile(gpu_main_arr, 95.0), 0.01)},
		"gpu_ship3d_ms": {"avg": snappedf(_mean(gpu_3d_arr), 0.01), "p95": snappedf(_percentile(gpu_3d_arr, 95.0), 0.01)},
		"gpu_total_ms": {"avg": snappedf(_mean(gpu_tot_arr), 0.01), "p95": snappedf(_percentile(gpu_tot_arr, 95.0), 0.01)},
		"rs_cpu_ms_avg": snappedf(_mean(rs_cpu_arr), 0.01),
		"draw_calls_avg": roundi(_mean(dc_arr)),
		"primitives_avg": roundi(_mean(prim_arr)),
		"ships_3d_avg": snappedf(_mean(s3d_arr), 0.1),
		"salvos_avg": snappedf(_mean(salvos_arr), 0.1),
		"cms_avg": snappedf(_mean(cms_arr), 0.1),
		"pods_avg": snappedf(_mean(pods_arr), 0.1),
		"ram_static_mb_avg": snappedf(_mean(ram_arr), 0.1),
		"vram_mb_avg": snappedf(_mean(vram_arr), 0.1),
		"sim_breakdown_ms_per_frame": _dict_avg_ms(sim_sums, sampled_frames),
		"draw_breakdown_ms_per_frame": _dict_avg_ms(draw_sums, sampled_frames),
	}
	print("[PERF] %-22s | frame %5.2f (p95 %5.2f p99 %5.2f) | sim %5.2f (step %5.2f) | draw %5.2f | gpu_m %5.2f + 3d %5.2f = %5.2f | dc %4d | s3d %4.1f sal %5.1f cm %4.1f pod %4.1f | ram %.0f vram %.0f" % [
		stage_name,
		float((summary["frame_total_ms"] as Dictionary)["avg"]),
		float((summary["frame_total_ms"] as Dictionary)["p95"]),
		float((summary["frame_total_ms"] as Dictionary)["p99"]),
		float((summary["cpu_sim_ms"] as Dictionary)["avg"]),
		sim_per_step_ms,
		float((summary["cpu_draw_ms"] as Dictionary)["avg"]),
		float((summary["gpu_main_ms"] as Dictionary)["avg"]),
		float((summary["gpu_ship3d_ms"] as Dictionary)["avg"]),
		float((summary["gpu_total_ms"] as Dictionary)["avg"]),
		int(summary["draw_calls_avg"]),
		float(summary["ships_3d_avg"]),
		float(summary["salvos_avg"]),
		float(summary["cms_avg"]),
		float(summary["pods_avg"]),
		float(summary["ram_static_mb_avg"]),
		float(summary["vram_mb_avg"]),
	])
	return summary


func _run_benchmark() -> void:
	var abs_dir: String = ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)

	var prev_vsync: bool = GameSettingsType.vsync_enabled()
	var prev_flow: String = GameSettingsType.tactical_flow_mode()
	var prev_fps: int = GameSettingsType.max_fps()
	GameSettingsType.set_vsync_enabled(false, false)
	GameSettingsType.set_max_fps(0, false)
	GameSettingsType.set_tactical_flow_mode("wego", false)
	for ap_key in ["new_contact", "incoming_salvo", "friendly_hull_hit", "ship_destroyed", "friendly_ammo_low", "surrender_demand", "auto_slow_1x"]:
		GameSettingsType.set_auto_pause_enabled(ap_key, false, false)

	var win: Window = root
	win.mode = Window.MODE_WINDOWED
	win.size = _target_size
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await _wait_frames(4)

	var packed: PackedScene = load(PLAYTEST_SCENE) as PackedScene
	if packed == null:
		push_error("perf_harness: failed to load %s" % PLAYTEST_SCENE)
		quit(1)
		return
	var playtest: Control = packed.instantiate() as Control
	root.add_child(playtest)
	await _wait_frames(8)
	win.mode = Window.MODE_WINDOWED
	win.size = _target_size
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await _wait_frames(4)

	var mm: Variant = playtest.get("main_menu_ui")
	if mm != null and mm is CanvasItem:
		(mm as CanvasItem).visible = false
	var sbridge: Variant = playtest.get("strategic_bridge_ops")
	var sc: Dictionary = _build_48v48_scenario()
	sbridge.call("_start_scenario_battle", sc)
	await _wait_frames(6)

	var vvfx: Variant = playtest.get("vector_vfx")
	var ship3d_layer: Variant = vvfx.get("ship_3d_layer") if vvfx != null else null
	var ship3d_vp: Viewport = ship3d_layer.get("_sub_vp") as Viewport if ship3d_layer != null else null
	var main_vp_rid: RID = root.get_viewport_rid()
	var ship3d_vp_rid: RID = ship3d_vp.get_viewport_rid() if ship3d_vp != null else RID()
	RenderingServer.viewport_set_measure_render_time(main_vp_rid, true)
	if ship3d_vp_rid.is_valid():
		RenderingServer.viewport_set_measure_render_time(ship3d_vp_rid, true)

	playtest.set("perf_profile_enabled", true)
	if playtest.has_method("_on_start_battle_pressed"):
		playtest.call("_on_start_battle_pressed")
	else:
		playtest.set("state", "plan")
	await _wait_frames(4)
	_prepare_friendly_fleet(playtest, true)
	_fire_friendly_salvo_wave(playtest)
	if playtest.has_method("_on_commit"):
		playtest.call("_on_commit", true)

	print("[PERF] Starting 48v48 Live Metal Benchmark | tag=%s | res=%dx%d | vsync_mode=%d | bloom_default=%s | adapter=%s | soak=%ds" % [
		_tag, _target_size.x, _target_size.y,
		int(DisplayServer.window_get_vsync_mode()),
		str(vvfx.get("bloom_enabled")) if vvfx != null else "n/a",
		RenderingServer.get_video_adapter_name(),
		_soak_seconds,
	])

	if _soak_seconds > 0:
		await _run_soak(playtest, main_vp_rid, ship3d_vp_rid, ship3d_vp, ship3d_layer, prev_vsync, prev_fps, prev_flow)
		return

	# Warm-up 60 frames (~2-3s of heavy combat so salvos, CMs, pods, LACs & contrails saturate)
	playtest.set("cam_follow", false)
	playtest.set("cam_pos", Vector2.ZERO)
	playtest.set("zoom", 3.2)
	for _wu in range(60):
		_keep_battle_running(playtest)
		await process_frame

	_csv_rows.append("stage,frame,frame_ms,cpu_sim_ms,sim_steps,cpu_draw_ms,gpu_main_ms,gpu_ship3d_ms,gpu_total_ms,rs_cpu_ms,draw_calls,primitives,ships_3d,salvos,cms,pods,ram_mb,vram_mb")

	var stages: Array = []
	stages.append(await _run_stage(playtest, "CAM_CLOSE_WEGO_1X", 11.0, 1.0, false, "wego", 150, main_vp_rid, ship3d_vp_rid, ship3d_vp, ship3d_layer, Vector2(-52.0, 0.0)))
	stages.append(await _run_stage(playtest, "CAM_MID_WEGO_1X", 3.2, 1.0, false, "wego", 150, main_vp_rid, ship3d_vp_rid, ship3d_vp, ship3d_layer))
	stages.append(await _run_stage(playtest, "CAM_OVERVIEW_WEGO_1X", 1.15, 1.0, false, "wego", 150, main_vp_rid, ship3d_vp_rid, ship3d_vp, ship3d_layer))
	stages.append(await _run_stage(playtest, "CAM_MID_WEGO_4X", 3.2, 4.0, false, "wego", 120, main_vp_rid, ship3d_vp_rid, ship3d_vp, ship3d_layer))
	stages.append(await _run_stage(playtest, "CAM_MID_HDR_ON_AB", 3.2, 1.0, true, "wego", 120, main_vp_rid, ship3d_vp_rid, ship3d_vp, ship3d_layer))
	stages.append(await _run_stage(playtest, "CAM_MID_CONT_1X", 3.2, 1.0, false, "continuous", 120, main_vp_rid, ship3d_vp_rid, ship3d_vp, ship3d_layer))

	# Restore non-persisted defaults cleanly
	if vvfx != null:
		vvfx.call("set_bloom_enabled", false)
	playtest.set("perf_profile_enabled", false)
	GameSettingsType.set_vsync_enabled(prev_vsync, false)
	GameSettingsType.set_max_fps(prev_fps, false)
	GameSettingsType.set_tactical_flow_mode(prev_flow, false)

	var report: Dictionary = {
		"tag": _tag,
		"timestamp": Time.get_datetime_string_from_system(false, true),
		"resolution": "%dx%d" % [_target_size.x, _target_size.y],
		"video_adapter": RenderingServer.get_video_adapter_name(),
		"godot_version": Engine.get_version_info().get("string", ""),
		"build_label": str(playtest.get("BUILD_LABEL")),
		"stages": stages,
	}
	var json_path: String = "%s/perf_48v48_%s.json" % [OUT_DIR, _tag]
	var csv_path: String = "%s/perf_48v48_%s.csv" % [OUT_DIR, _tag]
	var jf: FileAccess = FileAccess.open(json_path, FileAccess.WRITE)
	if jf != null:
		jf.store_string(JSON.stringify(report, "\t"))
		jf.close()
	var cf: FileAccess = FileAccess.open(csv_path, FileAccess.WRITE)
	if cf != null:
		cf.store_string("\n".join(_csv_rows) + "\n")
		cf.close()
	print("[PERF] Saved JSON: %s" % ProjectSettings.globalize_path(json_path))
	print("[PERF] Saved CSV : %s" % ProjectSettings.globalize_path(csv_path))

	playtest.queue_free()
	await _wait_frames(3)
	quit(0)


func _restart_48v48_battle(playtest: Control, trim_caches: bool) -> void:
	if trim_caches:
		var vvfx_r: Variant = playtest.get("vector_vfx")
		if vvfx_r != null:
			vvfx_r.call("trim_battle_pools", 4)
		ShipSpriteLibraryType.trim_roll3d_cache()
	var sbridge_r: Variant = playtest.get("strategic_bridge_ops")
	sbridge_r.call("_start_scenario_battle", _build_48v48_scenario())
	await _wait_frames(4)
	if playtest.has_method("_on_start_battle_pressed"):
		playtest.call("_on_start_battle_pressed")
	else:
		playtest.set("state", "plan")
	await _wait_frames(2)
	_prepare_friendly_fleet(playtest, true)
	_fire_friendly_salvo_wave(playtest)
	if playtest.has_method("_on_commit"):
		playtest.call("_on_commit", true)
	playtest.set("cam_follow", false)
	playtest.set("sim_speed", 1.0)


class SoakBucket:
	var frame_ms := PackedFloat64Array()
	var sim_ms := PackedFloat64Array()
	var draw_ms := PackedFloat64Array()
	var gpu_ms := PackedFloat64Array()
	var dc := PackedFloat64Array()
	var ram_mb := PackedFloat64Array()
	var vram_mb := PackedFloat64Array()
	var orphan_end: int = 0


func _make_soak_bucket_summary(label: String, b: SoakBucket) -> Dictionary:
	var avg_ms: float = _mean(b.frame_ms)
	var p95_ms: float = _percentile(b.frame_ms, 95.0)
	var p99_ms: float = _percentile(b.frame_ms, 99.0)
	var out: Dictionary = {
		"bucket": label,
		"frames": b.frame_ms.size(),
		"avg_ms": snappedf(avg_ms, 0.01),
		"p95_ms": snappedf(p95_ms, 0.01),
		"p99_ms": snappedf(p99_ms, 0.01),
		"fps_avg": snappedf(1000.0 / maxf(0.1, avg_ms), 0.1),
		"fps_1pct_low": snappedf(1000.0 / maxf(0.1, p99_ms), 0.1),
		"cpu_sim_ms_avg": snappedf(_mean(b.sim_ms), 0.01),
		"cpu_draw_ms_avg": snappedf(_mean(b.draw_ms), 0.01),
		"gpu_total_ms_avg": snappedf(_mean(b.gpu_ms), 0.01),
		"draw_calls_avg": roundi(_mean(b.dc)),
		"ram_mb_avg": snappedf(_mean(b.ram_mb), 0.1),
		"vram_mb_avg": snappedf(_mean(b.vram_mb), 0.1),
		"orphan_nodes_end": b.orphan_end,
	}
	print("[SOAK] %-10s | frames %5d | avg %5.2f ms (%5.1f fps) | p95 %5.2f | p99 %5.2f (1%%low %4.1f) | sim %4.2f | draw %5.2f | gpu %5.2f | dc %4d | ram %.0f vram %.0f | orphans %d" % [
		label,
		int(out["frames"]),
		float(out["avg_ms"]),
		float(out["fps_avg"]),
		float(out["p95_ms"]),
		float(out["p99_ms"]),
		float(out["fps_1pct_low"]),
		float(out["cpu_sim_ms_avg"]),
		float(out["cpu_draw_ms_avg"]),
		float(out["gpu_total_ms_avg"]),
		int(out["draw_calls_avg"]),
		float(out["ram_mb_avg"]),
		float(out["vram_mb_avg"]),
		int(out["orphan_nodes_end"]),
	])
	return out


func _run_soak(
	playtest: Control,
	main_vp_rid: RID,
	ship3d_vp_rid: RID,
	ship3d_vp: Viewport,
	_ship3d_layer: Variant,
	prev_vsync: bool,
	prev_fps: int,
	prev_flow: String
) -> void:
	var vvfx: Variant = playtest.get("vector_vfx")
	if vvfx != null:
		vvfx.call("set_bloom_enabled", false)
	playtest.set("cam_follow", false)
	playtest.set("sim_speed", 1.0)
	playtest.set("cam_pos", Vector2(-52.0, 0.0))
	playtest.set("zoom", 11.0)
	playtest.set("_zoom_target", -1.0)
	for _wu in range(20):
		_keep_battle_running(playtest)
		await process_frame

	# 1. Paused Idle Verification (must keep gpu_ship3d_ms ~ 0.00 ms)
	playtest.set("state", "pause")
	await _wait_frames(6)
	var paused_3d_gpu := PackedFloat64Array()
	var paused_frame := PackedFloat64Array()
	for _pf in range(30):
		var t0_p: int = Time.get_ticks_usec()
		await process_frame
		paused_frame.append(float(Time.get_ticks_usec() - t0_p) / 1000.0)
		var g3d_act: bool = ship3d_vp_rid.is_valid() and ship3d_vp != null and ship3d_vp.render_target_update_mode != SubViewport.UPDATE_DISABLED
		paused_3d_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(ship3d_vp_rid) if g3d_act else 0.0)
	var paused_summary: Dictionary = {
		"frame_ms_avg": snappedf(_mean(paused_frame), 0.01),
		"gpu_ship3d_ms_avg": snappedf(_mean(paused_3d_gpu), 0.001),
		"ram_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0), 0.1),
		"vram_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0), 0.1),
	}
	print("[SOAK] PAUSED_IDLE | frame %.2f ms | gpu_3d %.3f ms | ram %.0f vram %.0f" % [
		float(paused_summary["frame_ms_avg"]),
		float(paused_summary["gpu_ship3d_ms_avg"]),
		float(paused_summary["ram_mb"]),
		float(paused_summary["vram_mb"]),
	])

	# 2. Continuous Thermal Soak partitioned into 60s buckets (SoakBucket avoids Godot 4 PackedArray CoW)
	playtest.set("state", "exec")
	var num_buckets: int = maxi(1, int(ceil(float(_soak_seconds) / 60.0)))
	var buckets: Array[SoakBucket] = []
	for _bi in range(num_buckets):
		buckets.append(SoakBucket.new())
	var p_sim_dict: Dictionary = playtest.get("perf_profile_sim") as Dictionary
	var p_draw_dict: Dictionary = playtest.get("perf_profile_draw") as Dictionary
	var start_ms: int = Time.get_ticks_msec()
	var last_phase_idx: int = -1
	var resets_done: int = 0
	var prev_us: int = Time.get_ticks_usec()
	while true:
		var elapsed_s: float = float(Time.get_ticks_msec() - start_ms) / 1000.0
		if elapsed_s >= float(_soak_seconds):
			break
		var phase_idx: int = int(floor(elapsed_s / 15.0)) % 4
		if phase_idx != last_phase_idx:
			last_phase_idx = phase_idx
			if phase_idx == 0:
				GameSettingsType.set_tactical_flow_mode("wego", false)
				playtest.set("cam_pos", Vector2.ZERO)
				playtest.set("zoom", 3.2)
			elif phase_idx == 1:
				GameSettingsType.set_tactical_flow_mode("wego", false)
				playtest.set("cam_pos", Vector2(-52.0, 0.0))
				playtest.set("zoom", 11.0)
			elif phase_idx == 2:
				GameSettingsType.set_tactical_flow_mode("wego", false)
				playtest.set("cam_pos", Vector2.ZERO)
				playtest.set("zoom", 1.15)
			else:
				GameSettingsType.set_tactical_flow_mode("continuous", false)
				playtest.set("cam_pos", Vector2.ZERO)
				playtest.set("zoom", 3.2)
			playtest.set("_zoom_target", -1.0)
		var target_resets: int = int(floor(elapsed_s / 60.0))
		if str(playtest.get("state")) == "over" or target_resets > resets_done:
			resets_done = maxi(resets_done + 1, target_resets)
			await _restart_48v48_battle(playtest, true)
			prev_us = Time.get_ticks_usec()
			continue
		_keep_battle_running(playtest)
		p_sim_dict.clear()
		p_draw_dict.clear()
		await process_frame
		var now_us: int = Time.get_ticks_usec()
		var f_ms: float = float(now_us - prev_us) / 1000.0
		prev_us = now_us
		var b_idx: int = clampi(int(floor(elapsed_s / 60.0)), 0, num_buckets - 1)
		var bd: SoakBucket = buckets[b_idx]
		var s_ms: float = float(int(p_sim_dict.get("sim_total_us", 0))) / 1000.0
		var d_ms: float = float(int(p_draw_dict.get("draw_total_us", 0)) + int(p_draw_dict.get("neon_total_us", 0))) / 1000.0
		var g_main: float = RenderingServer.viewport_get_measured_render_time_gpu(main_vp_rid)
		var g_3d_act: bool = ship3d_vp_rid.is_valid() and ship3d_vp != null and ship3d_vp.render_target_update_mode != SubViewport.UPDATE_DISABLED
		var g_3d: float = RenderingServer.viewport_get_measured_render_time_gpu(ship3d_vp_rid) if g_3d_act else 0.0
		bd.frame_ms.append(f_ms)
		bd.sim_ms.append(s_ms)
		bd.draw_ms.append(d_ms)
		bd.gpu_ms.append(g_main + g_3d)
		bd.dc.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		bd.ram_mb.append(Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0))
		bd.vram_mb.append(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0))
		bd.orphan_end = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var bucket_summaries: Array = []
	for bi in range(num_buckets):
		bucket_summaries.append(_make_soak_bucket_summary("MIN_%d" % (bi + 1), buckets[bi]))

	# 3. 2x Battle Reset Leak Check
	var leak_before_orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var leak_before_ram: float = Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	var leak_before_vram: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)
	for _lk in range(2):
		await _restart_48v48_battle(playtest, true)
		await _wait_frames(10)
	if vvfx != null:
		vvfx.call("trim_battle_pools", 4)
	ShipSpriteLibraryType.trim_roll3d_cache()
	await _wait_frames(4)
	var leak_after_orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var leak_after_ram: float = Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	var leak_after_vram: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)
	var leak_summary: Dictionary = {
		"orphans_before": leak_before_orphans,
		"orphans_after": leak_after_orphans,
		"orphan_delta": leak_after_orphans - leak_before_orphans,
		"ram_before_mb": snappedf(leak_before_ram, 0.1),
		"ram_after_mb": snappedf(leak_after_ram, 0.1),
		"ram_delta_mb": snappedf(leak_after_ram - leak_before_ram, 0.1),
		"vram_before_mb": snappedf(leak_before_vram, 0.1),
		"vram_after_mb": snappedf(leak_after_vram, 0.1),
		"vram_delta_mb": snappedf(leak_after_vram - leak_before_vram, 0.1),
	}
	print("[SOAK] LEAK_CHECK | orphans %d -> %d (delta %+d) | ram %.1f -> %.1f (%.1f MB) | vram %.1f -> %.1f (%.1f MB)" % [
		leak_before_orphans, leak_after_orphans, leak_after_orphans - leak_before_orphans,
		leak_before_ram, leak_after_ram, leak_after_ram - leak_before_ram,
		leak_before_vram, leak_after_vram, leak_after_vram - leak_before_vram,
	])

	playtest.set("perf_profile_enabled", false)
	GameSettingsType.set_vsync_enabled(prev_vsync, false)
	GameSettingsType.set_max_fps(prev_fps, false)
	GameSettingsType.set_tactical_flow_mode(prev_flow, false)

	var report: Dictionary = {
		"tag": _tag,
		"timestamp": Time.get_datetime_string_from_system(false, true),
		"soak_seconds": _soak_seconds,
		"resolution": "%dx%d" % [_target_size.x, _target_size.y],
		"video_adapter": RenderingServer.get_video_adapter_name(),
		"godot_version": Engine.get_version_info().get("string", ""),
		"build_label": str(playtest.get("BUILD_LABEL")),
		"paused_idle": paused_summary,
		"minute_buckets": bucket_summaries,
		"leak_check": leak_summary,
	}
	var json_path: String = "%s/perf_48v48_soak_%s.json" % [OUT_DIR, _tag]
	var jf: FileAccess = FileAccess.open(json_path, FileAccess.WRITE)
	if jf != null:
		jf.store_string(JSON.stringify(report, "\t"))
		jf.close()
	print("[SOAK] Saved JSON: %s" % ProjectSettings.globalize_path(json_path))
	playtest.queue_free()
	await _wait_frames(3)
	quit(0)
