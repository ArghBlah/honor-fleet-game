extends SceneTree

# Reusable UI/UX screenshot & layout bounds audit tool for Honor of the Fleet.
# Run via: bash tools/run_ui_audit.sh
# Outputs PNG screenshots + JSON bounds/ScrollContainer/whitespace reports to tools/ui_audit_out/ (gitignored).

const OUT_DIR := "res://tools/ui_audit_out"
const PLAYTEST_SCENE := "res://scenes/playtest.tscn"
const ScenarioDataType = preload("res://scripts/scenarios/scenario_data.gd")
const CicPagedListType = preload("res://scripts/ui/cic_paged_list.gd")

var _res_tag := "1280x720"
var _target_size := Vector2i(1280, 720)
var _shot_filter: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	_parse_args()
	_run_audit.call_deferred()


func _want_shot(shot_id: String) -> bool:
	if _shot_filter.is_empty():
		return true
	return _shot_filter.has(shot_id.strip_edges().to_lower())


func _parse_args() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for i in range(args.size()):
		if args[i] == "--res" and i + 1 < args.size():
			var parts: PackedStringArray = args[i + 1].split("x")
			if parts.size() == 2:
				var w: int = maxi(800, int(parts[0]))
				var h: int = maxi(600, int(parts[1]))
				_target_size = Vector2i(w, h)
				_res_tag = "%dx%d" % [w, h]
		elif args[i] == "--shots" and i + 1 < args.size():
			_shot_filter = PackedStringArray()
			var raw_list: PackedStringArray = args[i + 1].split(",")
			for item in raw_list:
				var tok: String = item.strip_edges().to_lower()
				if tok == "review_pack":
					for rp in ["closeup_3d_warships", "mid_battle_paused", "large_battle_lod", "victory_aar"]:
						if not _shot_filter.has(rp):
							_shot_filter.append(rp)
				elif tok != "":
					_shot_filter.append(tok)


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _ensure_out_dir() -> void:
	var abs_dir: String = ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)


func _run_audit() -> void:
	_ensure_out_dir()
	var win: Window = root
	win.mode = Window.MODE_WINDOWED
	win.size = _target_size
	await _wait_frames(4)

	var packed: PackedScene = load(PLAYTEST_SCENE) as PackedScene
	if packed == null:
		push_error("ui_audit: failed to load %s" % PLAYTEST_SCENE)
		quit(1)
		return
	var playtest: Control = packed.instantiate() as Control
	root.add_child(playtest)
	# Override _fit_window_to_screen maximizing in case monitor is smaller than 1920x1080
	await _wait_frames(8)
	win.mode = Window.MODE_WINDOWED
	win.size = _target_size
	await _wait_frames(6)

	var screens: Array = []
	var mm: Variant = playtest.get("main_menu_ui")
	var sbridge: Variant = playtest.get("strategic_bridge_ops")

	# 1. Intro Main Menu
	if _want_shot("intro_menu"):
		screens.append(await _capture_screen("01_intro_menu", playtest, false))

	# 2. Intro Quick Battle Scenario Browser
	if _want_shot("intro_quick_battle"):
		if mm != null and mm.has_method("open_stage"):
			mm.call("open_stage", "skirmish")
			await _wait_frames(6)
			screens.append(await _capture_screen("02_intro_quick_battle", playtest, false))

	# 3. Quick Battle Deployment Overlay (opaque setup screen)
	if _want_shot("deploy_overlay"):
		if mm != null and mm is CanvasItem:
			(mm as CanvasItem).visible = false
		var dep_ops: Variant = playtest.get("deployment_ops")
		if dep_ops != null and dep_ops.has_method("_on_deploy_pressed"):
			playtest.set("selected_scenario", {})
			dep_ops.call("_on_deploy_pressed")
			await _wait_frames(6)
			screens.append(await _capture_screen("03_deploy_overlay", playtest, false))
			var dep_pop: Variant = playtest.get("deploy_popup")
			if dep_pop != null and dep_pop is CanvasItem:
				(dep_pop as CanvasItem).visible = false

	# 4. Tactical Battle: The Basilisk Station Sweep (orbital planet backdrop + Auto-Roll HUD)
	if _want_shot("tactical_basilisk"):
		if mm != null and mm is CanvasItem:
			(mm as CanvasItem).visible = false
		var all_sc: Array = ScenarioDataType.load_all_scenarios()
		var basilisk_sc: Dictionary = {}
		for sc_raw in all_sc:
			var sc: Dictionary = sc_raw
			if str(sc.get("id", "")) == "basilisk_station_sweep":
				basilisk_sc = sc
				break
		if not basilisk_sc.is_empty() and sbridge != null and sbridge.has_method("_start_scenario_battle"):
			sbridge.call("_start_scenario_battle", basilisk_sc)
			await _wait_frames(8)
			screens.append(await _capture_screen("04_tactical_basilisk", playtest, true))

	# 4b. Mid-Action SITS Tactical Combat VFX Capture (post-placement, active execution)
	if _want_shot("tactical_combat_vfx"):
		if mm != null and mm is CanvasItem:
			(mm as CanvasItem).visible = false
		var all_sc_c: Array = ScenarioDataType.load_all_scenarios()
		var basilisk_c: Dictionary = {}
		for sc_raw in all_sc_c:
			var sc_c: Dictionary = sc_raw
			if str(sc_c.get("id", "")) == "basilisk_station_sweep":
				basilisk_c = sc_c
				break
		if not basilisk_c.is_empty() and sbridge != null and sbridge.has_method("_start_scenario_battle"):
			sbridge.call("_start_scenario_battle", basilisk_c)
			await _wait_frames(4)
			if playtest.has_method("_on_start_battle_pressed"):
				playtest.call("_on_start_battle_pressed")
			else:
				playtest.set("state", "plan")
			await _wait_frames(4)
			# Fire an opening salvo if any hostile is in range or set battle active and step a few frames
			if playtest.has_method("_on_commit_pressed"):
				playtest.call("_on_commit_pressed")
			# Seed live Pass D visual effects (rolled wedge, venting sparks on damaged hull, diamond PD burst)
			var fr_arr: Array = playtest.get("friendlies") as Array
			if not fr_arr.is_empty():
				var f0: Dictionary = fr_arr[0] as Dictionary
				f0["wedge_side"] = "starboard"
				f0["bow_wall"] = true
				f0["hull_hits"] = int(round(float(f0.get("hull_max", 100)) * 0.62))
			var ls_ops: Variant = playtest.get("light_show_ops")
			if ls_ops != null and not fr_arr.is_empty():
				var f_pos: Vector2 = Vector2((fr_arr[0] as Dictionary).get("pos", Vector2.ZERO))
				ls_ops.call("_fx_cm_burst", {"id": 99999, "pos": f_pos + Vector2(18.0, -10.0), "side": "friendly", "shooter": fr_arr[0]}, 6, 1.0)
				ls_ops.call("_fx_pd_show", fr_arr[0], 10, 4, f_pos + Vector2(22.0, -8.0))
			await _wait_frames(6)
			screens.append(await _capture_screen("04b_tactical_combat_vfx", playtest, true))

	# 4d. Close-Up Tactical Station & Shipyard Zoom Verification Capture
	if _want_shot("tactical_station_zoom"):
		if mm != null and mm is CanvasItem:
			(mm as CanvasItem).visible = false
		var all_sc_st: Array = ScenarioDataType.load_all_scenarios()
		var mant_sc: Dictionary = {}
		for sc_raw in all_sc_st:
			var sc_st: Dictionary = sc_raw
			if str(sc_st.get("id", "")) == "canon_first_battle_of_manticore":
				mant_sc = sc_st
				break
		if not mant_sc.is_empty() and sbridge != null and sbridge.has_method("_start_scenario_battle"):
			sbridge.call("_start_scenario_battle", mant_sc)
			await _wait_frames(4)
			if playtest.has_method("_on_start_battle_pressed"):
				playtest.call("_on_start_battle_pressed")
			else:
				playtest.set("state", "plan")
			await _wait_frames(4)
			var fr_st: Array = playtest.get("friendlies") as Array
			if not fr_st.is_empty():
				var small_idx: int = 0
				var big_idx: int = 0
				var min_tons: int = 2147483647
				var max_tons: int = -1
				for i_sh in range(fr_st.size()):
					var sh_d: Dictionary = fr_st[i_sh] as Dictionary
					var t_sh: int = int(playtest.call("_ship_tons", sh_d))
					if t_sh > 0 and t_sh < min_tons:
						min_tons = t_sh
						small_idx = i_sh
					if t_sh > max_tons:
						max_tons = t_sh
						big_idx = i_sh
				var sh_big: Dictionary = fr_st[big_idx] as Dictionary
				sh_big["pos"] = Vector2(-143.0, 44.0)
				sh_big["facing"] = -0.15
				if small_idx != big_idx:
					var sh_sm: Dictionary = fr_st[small_idx] as Dictionary
					sh_sm["pos"] = Vector2(-144.0, 56.0)
					sh_sm["facing"] = -0.25
			playtest.set("cam_follow", false)
			playtest.set("cam_pos", Vector2(-156.0, 47.0))
			playtest.set("zoom", 16.0)
			playtest.set("_zoom_target", -1.0)
			if playtest.has_method("queue_redraw"):
				playtest.call("queue_redraw")
			await _wait_frames(6)
			screens.append(await _capture_screen("04d_tactical_station_zoom", playtest, true))

	# 4c. Scenario Editor Overlay Capture
	if _want_shot("scenario_editor"):
		if mm != null and mm is CanvasItem:
			(mm as CanvasItem).visible = false
		var se_obj: Variant = playtest.get("scenario_editor")
		if se_obj != null and se_obj.has_method("open"):
			se_obj.call("open", {})
			await _wait_frames(6)
			screens.append(await _capture_screen("04c_scenario_editor", playtest, true))
			if se_obj.has_method("close"):
				se_obj.call("close")

	# 5-7. 4X Strategic Campaign Captures (Galaxy Map + Hover Callout + Manticore Orrery + Bureaus)
	var bureau_tabs: Array[String] = ["buships", "bulog", "bupers", "diplomacy", "oni"]
	var need_any_bureau: bool = false
	for bt in bureau_tabs:
		if _want_shot("bureau_" + bt):
			need_any_bureau = true
	var need_strat: bool = _want_shot("strategic_4x") or _want_shot("strategic_4x_hover") or _want_shot("orrery_overview") or _want_shot("orrery_fleet_selected") or need_any_bureau
	if need_strat and sbridge != null and sbridge.has_method("_on_menu_new_strategic_campaign"):
		sbridge.call("_on_menu_new_strategic_campaign", "manticore", {})
		await _wait_frames(10)
		var sui: Variant = playtest.get("strategic_ui")
		if _want_shot("strategic_4x"):
			screens.append(await _capture_screen("05_strategic_4x", playtest, false))
		if sui != null and _want_shot("strategic_4x_hover"):
			sui.set("hover_sys_id", "manticore")
			sui.call("queue_redraw")
			await _wait_frames(4)
			screens.append(await _capture_screen("05b_strategic_4x_hover", playtest, false))
			sui.set("hover_sys_id", "")
		if sui != null and need_any_bureau:
			var bdraw: Variant = sui.get("bureau_drawer")
			var st_b: Variant = sui.get("state")
			if bdraw != null and bdraw.has_method("open_tab"):
				var b_idx: int = 1
				for bt in bureau_tabs:
					if _want_shot("bureau_" + bt):
						bdraw.call("open_tab", bt, st_b, true)
						await _wait_frames(6)
						screens.append(await _capture_screen("08_%d_bureau_%s" % [b_idx, bt], playtest, false))
						# Build 326: BuPers 3-page recruitment desk clip regression check
						if bt == "bupers":
							var bp_panel: Control = (bdraw.get("panels") as Dictionary).get("bupers", null) as Control
							if bp_panel != null:
								var cand_p: Variant = bp_panel.get("cand_pager")
								var total_p: int = int(cand_p.get("_total_pages")) if cand_p != null else 1
								for pi in range(maxi(1, total_p)):
									if cand_p != null:
										cand_p.set("page_idx", pi)
										cand_p.call("sync_pages", false)
									await _wait_frames(3)
									var bp_rect: Rect2 = bp_panel.get_global_rect()
									var clipped_btns: int = 0
									var stack_nodes: Array[Node] = [bp_panel]
									while not stack_nodes.is_empty():
										var cur_n: Node = stack_nodes.pop_back()
										if cur_n is CanvasItem and not (cur_n as CanvasItem).is_visible_in_tree():
											continue
										if cur_n is Button:
											var br: Rect2 = (cur_n as Control).get_global_rect()
											if br.end.y > bp_rect.end.y + 2.0:
												clipped_btns += 1
										for ch_n in cur_n.get_children():
											stack_nodes.append(ch_n)
									print("BUPERS_LAYOUT_CHECK page=%d/%d panel_bottom=%.1f clipped_buttons=%d" % [pi + 1, maxi(1, total_p), bp_rect.end.y, clipped_btns])
									if pi == 1:
										screens.append(await _capture_screen("08_3b_bureau_bupers_p2", playtest, false))
									elif pi == 2:
										screens.append(await _capture_screen("08_3c_bureau_bupers_p3", playtest, false))
								if cand_p != null:
									cand_p.set("page_idx", 0)
									cand_p.call("sync_pages", false)
						# Build 336: Diplomacy 3-subtab vertical clip regression check
						if bt == "diplomacy":
							var dip_panel: Control = (bdraw.get("panels") as Dictionary).get("diplomacy", null) as Control
							if dip_panel != null:
								var dip_tabs: Array[String] = ["major", "polities", "solarian"]
								for st_tab in dip_tabs:
									dip_panel.set("active_subtab", st_tab)
									dip_panel.call("_update_subtab_vis")
									dip_panel.call("refresh", st_b)
									await _wait_frames(3)
									var dip_rect: Rect2 = dip_panel.get_global_rect()
									var d_clipped_btns: int = 0
									var d_stack: Array[Node] = [dip_panel]
									while not d_stack.is_empty():
										var dn: Node = d_stack.pop_back()
										if dn is CanvasItem and not (dn as CanvasItem).is_visible_in_tree():
											continue
										if dn is Button:
											var dbr: Rect2 = (dn as Control).get_global_rect()
											if dbr.end.y > dip_rect.end.y + 2.0:
												d_clipped_btns += 1
										for dch in dn.get_children():
											d_stack.append(dch)
									print("DIPLOMACY_LAYOUT_CHECK subtab=%s panel_bottom=%.1f clipped_buttons=%d" % [st_tab, dip_rect.end.y, d_clipped_btns])
								dip_panel.set("active_subtab", "major")
								dip_panel.call("_update_subtab_vis")
								dip_panel.call("refresh", st_b)
					b_idx += 1
				if bdraw.has_method("close_drawer"):
					bdraw.call("close_drawer", true)
				await _wait_frames(2)
		if sui != null and _want_shot("orrery_overview"):
			# Build 323 regression check: run 3 full zoom-dive enter/exit cycles before capturing
			for _cyc in range(3):
				if sui.has_method("_start_dive_in"):
					sui.call("_start_dive_in", "manticore", false)
					for _step_i in range(10):
						sui.call("_step_dive", 0.05)
					await _wait_frames(2)
					sui.call("_start_dive_out", false)
					for _step_o in range(10):
						sui.call("_step_dive", 0.05)
					await _wait_frames(2)
			if sui.has_method("open_system_view"):
				sui.call("open_system_view", "manticore", false, true)
			sui.set("selected_fleet_id", "")
			sui.set("fleet_drawer_open", false)
			sui.set("selected_sys_id", "")
			var ssv_ov: Variant = sui.get("star_system_view")
			if ssv_ov != null:
				ssv_ov.set("selected_fleet_id", "")
				if ssv_ov.has_method("refresh_from_state"):
					ssv_ov.call("refresh_from_state")
				if ssv_ov.has_method("queue_redraw"):
					ssv_ov.call("queue_redraw")
				var bp_ctrl: Control = ssv_ov.get("breadcrumb_panel") as Control
				var tp_ctrl: Control = ssv_ov.get("toggles_panel") as Control
				if bp_ctrl != null and tp_ctrl != null:
					print("ORRERY_BAR_HEIGHTS_AFTER_3_DIVES breadcrumb_h=%.1f toggles_h=%.1f" % [bp_ctrl.size.y, tp_ctrl.size.y])
			if sui.has_method("_sync_panel_visibility"):
				sui.call("_sync_panel_visibility")
			if sui.has_method("_refresh_inspector"):
				sui.call("_refresh_inspector")
			if sui.has_method("queue_redraw"):
				sui.call("queue_redraw")
			await _wait_frames(8)
			screens.append(await _capture_screen("06_orrery_overview", playtest, false))

		if sui != null and _want_shot("orrery_fleet_selected"):
			if sui.has_method("open_system_view"):
				sui.call("open_system_view", "manticore", false, true)
			var st_obj: Variant = sui.get("state")
			var pick_fid: String = ""
			if st_obj != null and st_obj.has_method("fleets_in_system"):
				var flts_raw: Variant = st_obj.call("fleets_in_system", "manticore")
				if typeof(flts_raw) == TYPE_ARRAY:
					for flt_item in (flts_raw as Array):
						if typeof(flt_item) == TYPE_DICTIONARY:
							var fd: Dictionary = flt_item
							if str(fd.get("faction", "")) == "manticore":
								pick_fid = str(fd.get("id", ""))
								break
			sui.set("selected_fleet_id", pick_fid)
			sui.set("fleet_drawer_open", false)
			sui.set("selected_sys_id", "")
			var ssv_sel: Variant = sui.get("star_system_view")
			if ssv_sel != null:
				ssv_sel.set("selected_fleet_id", pick_fid)
				if ssv_sel.has_method("refresh_from_state"):
					ssv_sel.call("refresh_from_state")
				if ssv_sel.has_method("queue_redraw"):
					ssv_sel.call("queue_redraw")
			if sui.has_method("_sync_panel_visibility"):
				sui.call("_sync_panel_visibility")
			if sui.has_method("_refresh_inspector"):
				sui.call("_refresh_inspector")
			if sui.has_method("queue_redraw"):
				sui.call("queue_redraw")
			await _wait_frames(8)
			screens.append(await _capture_screen("07_orrery_fleet_selected", playtest, false))

	# 7b. Build 397 (Packet 04): Expanded Phase 2/3 Before-After Visual Audit Suite (`--shots review_pack`)
	if _want_shot("closeup_3d_warships"):
		if mm != null and mm is CanvasItem:
			(mm as CanvasItem).visible = false
		var all_sc_rp1: Array = ScenarioDataType.load_all_scenarios()
		var mant_rp1: Dictionary = {}
		for sc_raw in all_sc_rp1:
			var sc_d1: Dictionary = sc_raw
			if str(sc_d1.get("id", "")) == "canon_first_battle_of_manticore":
				mant_rp1 = sc_d1
				break
		if not mant_rp1.is_empty() and sbridge != null and sbridge.has_method("_start_scenario_battle"):
			sbridge.call("_start_scenario_battle", mant_rp1)
			await _wait_frames(4)
			if playtest.has_method("_on_start_battle_pressed"):
				playtest.call("_on_start_battle_pressed")
			else:
				playtest.set("state", "plan")
			await _wait_frames(4)
			var fr_rp1: Array = playtest.get("friendlies") as Array
			if not fr_rp1.is_empty():
				var flag_rp1: Dictionary = fr_rp1[0] as Dictionary
				flag_rp1["pos"] = Vector2(-143.0, 44.0)
				flag_rp1["facing"] = -0.18
				flag_rp1["wedge_side"] = "starboard"
				flag_rp1["bow_wall"] = true
				flag_rp1["hull"] = int(round(float(flag_rp1.get("hull_max", 100)) * 0.55))
				flag_rp1["cad_hit_until_t"] = float(playtest.get("game_time")) + 0.30
				flag_rp1["cad_hit_dur_t"] = 0.36
				if fr_rp1.size() > 1:
					var esc_rp1: Dictionary = fr_rp1[1] as Dictionary
					esc_rp1["pos"] = Vector2(-145.0, 56.0)
					esc_rp1["facing"] = -0.24
					esc_rp1["wedge_side"] = "port"
				var ls_rp1: Variant = playtest.get("light_show_ops")
				var hs_rp1: Array = playtest.get("hostiles") as Array
				if ls_rp1 != null:
					var fp1: Vector2 = Vector2(flag_rp1["pos"])
					ls_rp1.call("_fx_cm_burst", {"id": 99911, "pos": fp1 + Vector2(6.0, -3.0), "side": "friendly", "shooter": flag_rp1}, 8, 1.0)
					ls_rp1.call("_fx_pd_show", flag_rp1, 10, 4, fp1 + Vector2(9.0, -2.0))
					if not hs_rp1.is_empty():
						var be_rp1: Array = playtest.get("beam_effects") as Array
						be_rp1.append({"from": flag_rp1, "to": hs_rp1[0], "age": 0.08, "duration": 0.45, "count": 4, "graser": true, "energy_torpedo": false, "grav_lance": false})
			playtest.set("cam_follow", false)
			playtest.set("cam_pos", Vector2(-150.0, 48.0))
			playtest.set("zoom", 16.0)
			playtest.set("_zoom_target", -1.0)
			if playtest.has_method("queue_redraw"):
				playtest.call("queue_redraw")
			await _wait_frames(8)
			screens.append(await _capture_screen("10_closeup_3d_warships", playtest, true))

	if _want_shot("mid_battle_paused"):
		if mm != null and mm is CanvasItem:
			(mm as CanvasItem).visible = false
		var all_sc_rp2: Array = ScenarioDataType.load_all_scenarios()
		var bas_rp2: Dictionary = {}
		for sc_raw in all_sc_rp2:
			var sc_d2: Dictionary = sc_raw
			if str(sc_d2.get("id", "")) == "basilisk_station_sweep":
				bas_rp2 = sc_d2
				break
		if not bas_rp2.is_empty() and sbridge != null and sbridge.has_method("_start_scenario_battle"):
			sbridge.call("_start_scenario_battle", bas_rp2)
			await _wait_frames(4)
			if playtest.has_method("_on_start_battle_pressed"):
				playtest.call("_on_start_battle_pressed")
			await _wait_frames(4)
			var fr_rp2: Array = playtest.get("friendlies") as Array
			var hs_rp2: Array = playtest.get("hostiles") as Array
			var trails_rp2: Dictionary = playtest.get("trails") as Dictionary
			for idx_f in range(fr_rp2.size()):
				var fd2: Dictionary = fr_rp2[idx_f] as Dictionary
				var fp2: Vector2 = Vector2(fd2["pos"])
				var tpts: Array = []
				for ti in range(12):
					tpts.append(fp2 - Vector2(float(12 - ti) * 2.2, float(idx_f - 1) * 0.6))
				trails_rp2[str(fd2.get("id", ""))] = tpts
			if not fr_rp2.is_empty() and not hs_rp2.is_empty():
				var f0_2: Dictionary = fr_rp2[0] as Dictionary
				var h0_2: Dictionary = hs_rp2[0] as Dictionary
				var f0p: Vector2 = Vector2(f0_2["pos"])
				var h0p: Vector2 = Vector2(h0_2["pos"])
				var hdir: Vector2 = (h0p - f0p).normalized()
				var msl_arr: Array = playtest.get("missiles") as Array
				msl_arr.append({
					"id": 9101, "pos": f0p + hdir * 24.0, "vel": hdir * 6.0, "side": "friendly",
					"n": 18, "n_initial": 18, "missile_type": "standard", "powered": true, "dead": false,
					"target": h0_2, "shooter": f0_2, "trail": [f0p, f0p + hdir * 12.0, f0p + hdir * 24.0],
				})
				msl_arr.append({
					"id": 9102, "pos": h0p - hdir * 28.0, "vel": -hdir * 6.0, "side": "hostile",
					"n": 12, "n_initial": 12, "missile_type": "standard", "powered": true, "dead": false,
					"target": f0_2, "shooter": h0_2, "trail": [h0p, h0p - hdir * 14.0, h0p - hdir * 28.0],
				})
				var be_rp2: Array = playtest.get("beam_effects") as Array
				be_rp2.append({"from": f0_2, "to": h0_2, "age": 0.12, "duration": 0.45, "count": 6, "graser": true, "energy_torpedo": false, "grav_lance": false})
				var sh_rp2: Array = playtest.get("shimmer_effects") as Array
				sh_rp2.append({"ship": f0_2, "ship_id": str(f0_2.get("id", "")), "side": "starboard", "age": 0.18, "duration": 0.70, "strength": 0.85})
				playtest.set("cam_pos", f0p.lerp(h0p, 0.28))
			playtest.set("state", "pause")
			playtest.set("pause_reason", "MID-BATTLE PAUSE CHECK")
			playtest.set("cam_follow", false)
			playtest.set("zoom", 1.8)
			playtest.set("_zoom_target", -1.0)
			if playtest.has_method("_update_status"):
				playtest.call("_update_status")
			if playtest.has_method("queue_redraw"):
				playtest.call("queue_redraw")
			await _wait_frames(8)
			screens.append(await _capture_screen("11_mid_battle_paused", playtest, true))

	if _want_shot("large_battle_lod"):
		if mm != null and mm is CanvasItem:
			(mm as CanvasItem).visible = false
		var all_sc_rp3: Array = ScenarioDataType.load_all_scenarios()
		var mant_rp3: Dictionary = {}
		for sc_raw in all_sc_rp3:
			var sc_d3: Dictionary = sc_raw
			if str(sc_d3.get("id", "")) == "canon_first_battle_of_manticore":
				mant_rp3 = sc_d3
				break
		if not mant_rp3.is_empty() and sbridge != null and sbridge.has_method("_start_scenario_battle"):
			sbridge.call("_start_scenario_battle", mant_rp3)
			await _wait_frames(4)
			if playtest.has_method("_on_start_battle_pressed"):
				playtest.call("_on_start_battle_pressed")
			await _wait_frames(4)
			var cm_rp3: Variant = playtest.get("contact_manager")
			var hs_rp3: Array = playtest.get("hostiles") as Array
			if cm_rp3 != null:
				for h_item in hs_rp3:
					var hd3: Dictionary = h_item as Dictionary
					cm_rp3.call("update_contact", "friendly", str(hd3.get("id", "")), true, Vector2(hd3["pos"]), Vector2(hd3["vel"]), float(playtest.get("game_time")), 10.0, true, 1.0)
			playtest.set("cam_follow", false)
			playtest.set("cam_pos", Vector2.ZERO)
			playtest.set("zoom", 0.65)
			playtest.set("_zoom_target", -1.0)
			if playtest.has_method("queue_redraw"):
				playtest.call("queue_redraw")
			await _wait_frames(8)
			screens.append(await _capture_screen("12_large_battle_lod", playtest, true))

	if _want_shot("victory_aar"):
		if mm != null and mm is CanvasItem:
			(mm as CanvasItem).visible = false
		var fl_chk: Array = playtest.get("fleet") as Array
		if fl_chk.is_empty():
			var all_sc_rp4: Array = ScenarioDataType.load_all_scenarios()
			var bas_rp4: Dictionary = {}
			for sc_raw in all_sc_rp4:
				var sc_d4: Dictionary = sc_raw
				if str(sc_d4.get("id", "")) == "basilisk_station_sweep":
					bas_rp4 = sc_d4
					break
			if not bas_rp4.is_empty() and sbridge != null and sbridge.has_method("_start_scenario_battle"):
				sbridge.call("_start_scenario_battle", bas_rp4)
				await _wait_frames(4)
		var hs_rp4: Array = playtest.get("hostiles") as Array
		for h_raw4 in hs_rp4:
			var hd4: Dictionary = h_raw4 as Dictionary
			hd4["alive"] = false
			hd4["struck"] = true
		var sc_rt4: Variant = playtest.get("scenario_rt")
		if sc_rt4 != null:
			sc_rt4.set("primary_status", "won")
		playtest.set("turn", 9)
		playtest.set("game_time", 84.5)
		if playtest.has_method("_show_skirmish_after_action_modal"):
			playtest.call("_show_skirmish_after_action_modal", 128.5, 34.0)
		await _wait_frames(6)
		screens.append(await _capture_screen("13_victory_aar", playtest, true))
		var res_pnl: CanvasItem = playtest.get("strategic_result_panel") as CanvasItem
		if res_pnl != null:
			res_pnl.visible = false

	# 8. Build 337: Settings Audio & Music Manager capture + all-track loader check
	if _want_shot("settings_audio"):
		var st_ui: Variant = playtest.get("settings_ui")
		var mm_obj: Variant = playtest.get("music_manager")
		if mm_obj != null and mm_obj.has_method("get_tracks"):
			var tr_list: Array = mm_obj.call("get_tracks") as Array
			var ok_cnt: int = 0
			for tr_raw in tr_list:
				var tr_d: Dictionary = tr_raw as Dictionary
				var strm: AudioStream = mm_obj.call("load_track_stream", str(tr_d.get("id", ""))) as AudioStream
				if strm != null and strm.get_length() > 60.0:
					ok_cnt += 1
				else:
					print("MUSIC_LOAD_FAIL id=%s path=%s len=%s" % [str(tr_d.get("id", "")), str(tr_d.get("path", "")), str(strm.get_length() if strm != null else -1.0)])
			print("MUSIC_TRACKS_CHECK total=%d loaded_ok=%d" % [tr_list.size(), ok_cnt])
		if st_ui != null and st_ui.has_method("open_modal"):
			st_ui.call("open_modal", "audio")
			playtest.move_child(st_ui as Node, playtest.get_child_count() - 1)
			await _wait_frames(6)
			var card_n: Control = st_ui.get("_main_card") as Control
			var vp_h: float = root.get_visible_rect().size.y
			if card_n != null:
				print("SETTINGS_AUDIO_CHECK card_h=%.1f card_bottom=%.1f vp_h=%.1f" % [card_n.size.y, card_n.get_global_rect().end.y, vp_h])
			screens.append(await _capture_screen("09_settings_audio", playtest, false))
			if st_ui.has_method("close_modal"):
				st_ui.call("close_modal")

	var report: Dictionary = {
		"resolution": _res_tag,
		"viewport_size": {"x": int(win.size.x), "y": int(win.size.y)},
		"build_label": str(playtest.get("BUILD_LABEL")),
		"screens": screens,
	}
	var report_path: String = ProjectSettings.globalize_path(OUT_DIR.path_join("report_%s.json" % _res_tag))
	var f: FileAccess = FileAccess.open(report_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(report, "\t"))
		f.close()
	print("UI_AUDIT_DONE %s -> %s" % [_res_tag, report_path])
	for scr_raw in screens:
		var scr: Dictionary = scr_raw
		print("  [%s] overflows=%d scroll_violations=%d sparse_pagers=%d -> %s" % [
			str(scr.get("name", "")),
			(scr.get("overflows", []) as Array).size(),
			(scr.get("scroll_violations", []) as Array).size(),
			(scr.get("sparse_pagers", []) as Array).size(),
			str(scr.get("screenshot", "")),
		])
	quit(0)


func _capture_screen(screen_name: String, root_ctrl: Control, is_battle_mode: bool) -> Dictionary:
	await _wait_frames(3)
	var vp: Viewport = root
	var vp_rect: Rect2 = Rect2(Vector2.ZERO, vp.get_visible_rect().size)
	var png_rel: String = "%s_%s.png" % [_res_tag, screen_name]
	var png_abs: String = ProjectSettings.globalize_path(OUT_DIR.path_join(png_rel))
	var tex: ViewportTexture = vp.get_texture()
	if tex != null:
		var img: Image = tex.get_image()
		if img != null:
			img.save_png(png_abs)

	var overflows: Array = []
	var scroll_violations: Array = []
	var sparse_pagers: Array = []
	_walk_controls(root_ctrl, vp_rect, is_battle_mode, false, overflows, scroll_violations, sparse_pagers)

	return {
		"name": screen_name,
		"screenshot": png_rel,
		"viewport": {"w": int(vp_rect.size.x), "h": int(vp_rect.size.y)},
		"overflows": overflows,
		"scroll_violations": scroll_violations,
		"sparse_pagers": sparse_pagers,
	}


func _walk_controls(
	node: Node,
	vp_rect: Rect2,
	is_battle_mode: bool,
	inside_clipped: bool,
	overflows: Array,
	scroll_violations: Array,
	sparse_pagers: Array
) -> void:
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return
	var next_clipped: bool = inside_clipped
	if node is Control:
		var ctrl: Control = node as Control
		var r: Rect2 = ctrl.get_global_rect()
		if ctrl is ScrollContainer:
			if not is_battle_mode:
				scroll_violations.append({
					"path": str(ctrl.get_path()),
					"size": [int(r.size.x), int(r.size.y)],
				})
		if ctrl is CicPagedListType:
			var pager: CicPagedListType = ctrl as CicPagedListType
			var total_pages: int = int(pager.get("_total_pages"))
			var avail_h: float = r.size.y
			var used_h: float = 0.0
			var cbox: Container = pager.content_box
			if cbox != null:
				for ch in cbox.get_children():
					if ch is Control and (ch as Control).is_visible_in_tree():
						used_h += (ch as Control).get_combined_minimum_size().y
			var fill_pct: float = (used_h / maxf(1.0, avail_h)) * 100.0
			if total_pages > 1 and avail_h > 120.0 and fill_pct < 72.0:
				sparse_pagers.append({
					"path": str(ctrl.get_path()),
					"pages": total_pages,
					"avail_h": int(avail_h),
					"used_h": int(used_h),
					"fill_pct": snappedf(fill_pct, 0.1),
				})
		var interesting: bool = (ctrl is Button) or (ctrl is Label) or (ctrl is RichTextLabel) \
			or (ctrl is SpinBox) or (ctrl is OptionButton) or (ctrl is LineEdit)
		if interesting and not inside_clipped and r.size.x > 2.0 and r.size.y > 2.0:
			var dx_right: float = r.end.x - vp_rect.end.x
			var dy_bottom: float = r.end.y - vp_rect.end.y
			var dx_left: float = vp_rect.position.x - r.position.x
			var dy_top: float = vp_rect.position.y - r.position.y
			if dx_right > 3.0 or dy_bottom > 3.0 or dx_left > 3.0 or dy_top > 3.0:
				if overflows.size() < 40:
					var text_snip: String = ""
					if ctrl is Button:
						text_snip = (ctrl as Button).text.substr(0, 40)
					elif ctrl is Label:
						text_snip = (ctrl as Label).text.substr(0, 40)
					overflows.append({
						"class": ctrl.get_class(),
						"text": text_snip,
						"rect": [int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y)],
						"over_px": {
							"left": int(maxf(0.0, dx_left)),
							"top": int(maxf(0.0, dy_top)),
							"right": int(maxf(0.0, dx_right)),
							"bottom": int(maxf(0.0, dy_bottom)),
						},
					})
		if ctrl.clip_contents:
			next_clipped = true
	for child in node.get_children():
		_walk_controls(child, vp_rect, is_battle_mode, next_clipped, overflows, scroll_violations, sparse_pagers)
