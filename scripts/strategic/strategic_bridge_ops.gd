extends RefCounted

const SpotlightChronicleType = preload("res://scripts/strategic/spotlight_chronicle.gd")
const BattleCarryoverType = preload("res://scripts/strategic/battle_carryover.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const BattleDossierType = preload("res://scripts/strategic/battle_dossier.gd")
const PortraitLibraryType = preload("res://scripts/ui/portrait_library.gd")
const PortraitFrameType = preload("res://scripts/ui/portrait_frame.gd")
const ShipSpriteLibraryType = preload("res://scripts/ui/ship_sprite_library.gd")
const BattleAarType = preload("res://scripts/combat/battle_aar.gd")
const PirateOpsType = preload("res://scripts/strategic/pirate_ops.gd")
const OfficerMoraleType = preload("res://scripts/strategic/officer_morale.gd")
# Main menu, pause/settings overlays, and 4X strategic <-> tactical battle bridge (extracted from playtest.gd, Build 146).

var g: Control
func _init(host: Control) -> void:
	g = host

# ---------- Build 108: Main Menu & 4X Strategic Campaign Battle Bridge ----------

func _open_main_menu() -> void:
	if g.pause_menu_ui != null and g.pause_menu_ui.visible:
		g.pause_menu_ui.close_menu(false)
	if g.deploy_popup != null and g.deploy_popup.visible:
		g.deploy_popup.hide()
	if g.strategic_result_panel != null:
		g.strategic_result_panel.visible = false
	if g.strategic_return_btn != null:
		g.strategic_return_btn.visible = false
	if g.strategic_ui != null:
		g.strategic_ui.sim_paused = true
		g.strategic_ui.visible = false
	if g.vector_vfx != null:
		g.vector_vfx.trim_battle_pools(4)
	ShipSpriteLibraryType.trim_roll3d_cache()
	if g.main_menu_ui != null:
		g.main_menu_ui.refresh_continue_state()
		g.main_menu_ui.visible = true
		g.move_child(g.main_menu_ui, g.get_child_count() - 1)


func _on_menu_new_strategic_campaign(faction_id: String, galaxy_opts: Dictionary = {}) -> void:
	if g.audio_orchestrator != null:
		g.audio_orchestrator.clear_recent_4x_defeat()
	g.strategic_state.new_campaign(faction_id, int(galaxy_opts.get("seed", 0)), galaxy_opts)
	g.strategic_state.save_to_disk()
	g.main_menu_ui.visible = false
	g.strategic_ui.bind_state(g.strategic_state)
	g.strategic_ui.visible = true
	g.strategic_ui.show_new_campaign_onboarding()
	g.move_child(g.strategic_ui, g.get_child_count() - 1)


func _on_menu_continue_strategic_campaign() -> void:
	if g.audio_orchestrator != null:
		g.audio_orchestrator.clear_recent_4x_defeat()
	if not g.strategic_state.load_from_disk():
		var err_s: String = str(g.strategic_state.last_load_error)
		if err_s == "":
			err_s = "Save file missing or corrupted"
		if g.save_browser_ui != null:
			g.save_browser_ui.open_modal(false)
			g.move_child(g.save_browser_ui, g.get_child_count() - 1)
			g.save_browser_ui.set_status("Could not load primary save (%s). Choose an autosave or manual slot below, or start a New Campaign." % err_s, Color(1.0, 0.48, 0.44))
		return
	g.main_menu_ui.visible = false
	g.strategic_ui.bind_state(g.strategic_state)
	g.strategic_ui.visible = true
	if bool(g.strategic_state.last_load_used_backup):
		g.strategic_ui._show_toast("Primary save was damaged — recovered campaign from backup (.bak).")
	g.move_child(g.strategic_ui, g.get_child_count() - 1)


func _open_settings() -> void:
	if g.settings_ui == null:
		return
	g.settings_ui.open_modal()
	g.move_child(g.settings_ui, g.get_child_count() - 1)


func _open_pause_menu(mode: String = "strategic") -> void:
	if g.pause_menu_ui == null:
		return
	if g.strategic_ui != null and g.strategic_ui.visible:
		g.strategic_ui.sim_paused = true
	var has_campaign = (g.strategic_state != null and not g.strategic_state.systems.is_empty() and ((g.strategic_ui != null and g.strategic_ui.visible) or not g.active_strategic_encounter.is_empty()))
	var can_save_battle: bool = (mode == "tactical") and (not bool(g.replay_mode)) and str(g.state) != "over" and str(g.state) != "place" and str(g.state) != "edit_scenario" and not (g.fleet as Array).is_empty()
	g.pause_menu_ui.open_menu(mode, has_campaign, can_save_battle)
	g.move_child(g.pause_menu_ui, g.get_child_count() - 1)
	if g.settings_ui != null and g.settings_ui.visible:
		g.move_child(g.settings_ui, g.get_child_count() - 1)


func _on_pause_menu_save() -> void:
	if g.strategic_state == null or g.strategic_state.systems.is_empty():
		if g.pause_menu_ui != null:
			g.pause_menu_ui.set_status("No active 4X campaign to save.", Color(1.0, 0.72, 0.42))
		return
	if g.strategic_state.save_to_disk():
		if g.pause_menu_ui != null:
			g.pause_menu_ui.refresh_state()
			g.pause_menu_ui.set_status("4X Strategic Campaign saved (%s)." % g.strategic_state.date_string(), Color(0.45, 1.0, 0.72))
		if g.strategic_ui != null and g.strategic_ui.visible:
			g.strategic_ui._show_toast("Strategic campaign saved.")
	elif g.pause_menu_ui != null:
		g.pause_menu_ui.set_status("Failed to write save file.", Color(1.0, 0.48, 0.45))


func _on_pause_menu_load() -> void:
	if g.strategic_state == null or not g.strategic_state.load_from_disk():
		if g.pause_menu_ui != null:
			g.pause_menu_ui.set_status("No saved 4X campaign found.", Color(1.0, 0.62, 0.45))
		return
	if g.pause_menu_ui != null and g.pause_menu_ui.visible:
		g.pause_menu_ui.close_menu(false)
	if g.deploy_popup != null and g.deploy_popup.visible:
		g.deploy_popup.hide()
	if g.wardroom_popup != null and g.wardroom_popup.visible:
		g.wardroom_popup.hide()
	if g.strategic_result_panel != null:
		g.strategic_result_panel.visible = false
	if g.strategic_return_btn != null:
		g.strategic_return_btn.visible = false
	g.active_strategic_encounter.clear()
	if g.vector_vfx != null:
		g.vector_vfx.trim_battle_pools(4)
	ShipSpriteLibraryType.trim_roll3d_cache()
	if g.main_menu_ui != null:
		g.main_menu_ui.visible = false
	g.strategic_ui.bind_state(g.strategic_state)
	g.strategic_ui.visible = true
	g.strategic_ui.sim_paused = true
	g.strategic_ui._show_toast("Loaded saved 4X campaign (%s)." % g.strategic_state.date_string())
	g.move_child(g.strategic_ui, g.get_child_count() - 1)


func _on_pause_menu_load_prebattle() -> void:
	if g.strategic_state == null or not g.strategic_state.load_prebattle_checkpoint():
		if g.pause_menu_ui != null:
			g.pause_menu_ui.set_status("No pre-battle checkpoint found.", Color(1.0, 0.62, 0.45))
		return
	if g.pause_menu_ui != null and g.pause_menu_ui.visible:
		g.pause_menu_ui.close_menu(false)
	if g.deploy_popup != null and g.deploy_popup.visible:
		g.deploy_popup.hide()
	if g.wardroom_popup != null and g.wardroom_popup.visible:
		g.wardroom_popup.hide()
	if g.strategic_result_panel != null:
		g.strategic_result_panel.visible = false
	if g.strategic_return_btn != null:
		g.strategic_return_btn.visible = false
	g.active_strategic_encounter.clear()
	if g.vector_vfx != null:
		g.vector_vfx.trim_battle_pools(4)
	ShipSpriteLibraryType.trim_roll3d_cache()
	if g.main_menu_ui != null:
		g.main_menu_ui.visible = false
	g.strategic_ui.bind_state(g.strategic_state)
	g.strategic_ui.visible = true
	g.strategic_ui.sim_paused = true
	g.strategic_ui._show_toast("Restored Pre-Battle Checkpoint (%s)." % g.strategic_state.date_string())
	g.move_child(g.strategic_ui, g.get_child_count() - 1)


func _on_pause_menu_save_battle() -> void:
	var res: Dictionary = g.BattleStateType.save_to_disk(g)
	if g.pause_menu_ui != null:
		g.pause_menu_ui.refresh_state()
		if bool(res.get("ok", false)):
			g.pause_menu_ui.set_status("Mid-battle save written (%s)." % str(res.get("summary", "")), Color(0.45, 1.0, 0.72))
		else:
			g.pause_menu_ui.set_status("Battle save failed: %s" % str(res.get("error", "Unknown error")), Color(1.0, 0.48, 0.45))


func _on_pause_menu_load_battle() -> void:
	var res: Dictionary = g.BattleStateType.load_from_disk(g)
	if not bool(res.get("ok", false)):
		if g.pause_menu_ui != null:
			g.pause_menu_ui.set_status("Battle load failed: %s" % str(res.get("error", "No save found")), Color(1.0, 0.56, 0.45))
		return
	if g.pause_menu_ui != null and g.pause_menu_ui.visible:
		g.pause_menu_ui.close_menu(false)
	if g.deploy_popup != null and g.deploy_popup.visible:
		g.deploy_popup.hide()
	if g.wardroom_popup != null and g.wardroom_popup.visible:
		g.wardroom_popup.hide()
	if g.strategic_result_panel != null:
		g.strategic_result_panel.visible = false
	if g.strategic_return_btn != null:
		g.strategic_return_btn.visible = false
	if g.main_menu_ui != null:
		g.main_menu_ui.visible = false
	if g.strategic_ui != null:
		g.strategic_ui.sim_paused = true
		g.strategic_ui.visible = false
	if not (g.active_strategic_encounter as Dictionary).is_empty() and g.strategic_state != null and g.strategic_state.systems.is_empty():
		if not g.strategic_state.load_prebattle_checkpoint():
			g.strategic_state.load_from_disk()
	var bak_note: String = " (recovered from .bak)" if bool(res.get("used_backup", false)) else ""
	g._log("[color=#66ffe6]Loaded mid-battle save: %s%s.[/color]" % [str(res.get("summary", "")), bak_note])
	g.queue_redraw()


func _open_save_browser() -> void:
	if g.save_browser_ui == null:
		return
	var can_save: bool = (g.strategic_state != null and not g.strategic_state.systems.is_empty() and ((g.strategic_ui != null and g.strategic_ui.visible) or not g.active_strategic_encounter.is_empty()))
	g.save_browser_ui.open_modal(can_save)
	g.move_child(g.save_browser_ui, g.get_child_count() - 1)


func _on_save_browser_save_slot(slot_id: String) -> void:
	if g.strategic_state == null or g.strategic_state.systems.is_empty():
		if g.save_browser_ui != null:
			g.save_browser_ui.set_status("No active 4X campaign to save.", Color(1.0, 0.72, 0.42))
		return
	if g.strategic_state.save_slot(slot_id):
		if g.save_browser_ui != null:
			g.save_browser_ui.set_status("Saved campaign (%s) to %s." % [g.strategic_state.date_string(), slot_id.to_upper()], Color(0.45, 1.0, 0.72))
		if g.strategic_ui != null and g.strategic_ui.visible:
			g.strategic_ui._show_toast("Campaign saved (%s)." % slot_id.to_upper())
	elif g.save_browser_ui != null:
		g.save_browser_ui.set_status("Failed to write save slot.", Color(1.0, 0.48, 0.45))


func _on_save_browser_load_slot(slot_id: String) -> void:
	if g.strategic_state == null or not g.strategic_state.load_slot(slot_id):
		if g.save_browser_ui != null:
			g.save_browser_ui.set_status("Could not load save slot %s." % slot_id.to_upper(), Color(1.0, 0.62, 0.45))
		return
	if g.save_browser_ui != null and g.save_browser_ui.visible:
		g.save_browser_ui.close_modal()
	if g.pause_menu_ui != null and g.pause_menu_ui.visible:
		g.pause_menu_ui.close_menu(false)
	if g.deploy_popup != null and g.deploy_popup.visible:
		g.deploy_popup.hide()
	if g.wardroom_popup != null and g.wardroom_popup.visible:
		g.wardroom_popup.hide()
	if g.strategic_result_panel != null:
		g.strategic_result_panel.visible = false
	if g.strategic_return_btn != null:
		g.strategic_return_btn.visible = false
	g.active_strategic_encounter.clear()
	if g.main_menu_ui != null:
		g.main_menu_ui.visible = false
	g.strategic_ui.bind_state(g.strategic_state)
	g.strategic_ui.visible = true
	g.strategic_ui.sim_paused = true
	g.strategic_ui._show_toast("Primary save was damaged — recovered %s from backup (.bak)." % slot_id.to_upper() if bool(g.strategic_state.last_load_used_backup) else "Loaded campaign from %s (%s)." % [slot_id.to_upper(), g.strategic_state.date_string()])
	g.move_child(g.strategic_ui, g.get_child_count() - 1)


func _on_pause_menu_quick_skirmish() -> void:
	if g.strategic_ui != null:
		g.strategic_ui.sim_paused = true
		g.strategic_ui.visible = false
	if g.vector_vfx != null:
		g.vector_vfx.trim_battle_pools(4)
	ShipSpriteLibraryType.trim_roll3d_cache()
	if g.main_menu_ui != null:
		g.main_menu_ui.visible = false
	if g.strategic_result_panel != null:
		g.strategic_result_panel.visible = false
	g.active_strategic_encounter.clear()
	if g.strategic_return_btn != null:
		g.strategic_return_btn.visible = false
	g.deployment_ops._on_deploy_pressed()


func _on_pause_menu_main_menu() -> void:
	if g.strategic_state != null and not g.strategic_state.systems.is_empty() and ((g.strategic_ui != null and g.strategic_ui.visible) or not g.active_strategic_encounter.is_empty()):
		g.strategic_state.save_to_disk()
	_open_main_menu()


func _on_pause_menu_exit() -> void:
	if g.strategic_state != null and not g.strategic_state.systems.is_empty() and ((g.strategic_ui != null and g.strategic_ui.visible) or not g.active_strategic_encounter.is_empty()):
		g.strategic_state.save_to_disk()
	g.get_tree().quit()


func _apply_ui_text_scale() -> void:
	g.GameSettingsType.apply_scale_to_tree(g, true)
	g._layout_tactical_hud()
	g.call_deferred("_layout_tactical_hud")
	if g.strategic_ui != null:
		g.strategic_ui.queue_redraw()
	g.queue_redraw()


func _fallback_class_for_ship(ss: Dictionary) -> String:
	var cid := str(ss.get("class_id", ""))
	if cid.begins_with("custom:"):
		var did := cid.trim_prefix("custom:")
		if g.strategic_state != null and g.strategic_state.custom_designs.has(did):
			return cid
	elif g.strategic_state != null and g.strategic_state.custom_designs.has(cid):
		return "custom:" + cid
	else:
		var resolved = g.deployment_ops._resolve_ship_path(cid)
		if resolved != "" and g._is_safe_data_path(resolved, "_pilot.json") and FileAccess.file_exists(resolved):
			return cid
	# Missing custom:<id> or unrecognized class: pick a valid standard hull matching class/mass without dropping the ship.
	var htype := str(ss.get("hull_class", ss.get("type", ""))).strip_edges().to_lower()
	var tons := int(ss.get("tonnage", ss.get("mass", 0)))
	var fb := "apollo"
	if htype in ["dd", "ff", "lac"] or (tons > 0 and tons < 120000):
		fb = "chanson"
	elif htype == "ca" or (tons >= 250000 and tons < 500000):
		fb = "star_knight"
	elif htype in ["bc", "dn", "bb", "sd"] or tons >= 500000:
		fb = "reliant"
	g._log("[color=orange]Design '%s' for %s not found; falling back to %s hull.[/color]" % [cid, str(ss.get("name", "Ship")), fb])
	return fb


func _admiral_rank_score(adm: Dictionary) -> int:
	if adm.is_empty():
		return -1
	var rank_w := int({"CDRE": 1, "RADM": 2, "VADM": 3, "ADM": 4, "FADM": 5}.get(str(adm.get("rank", "RADM")).to_upper(), 2))
	var grade_w := int({"POOR": 0, "AVG": 1, "VETERAN": 2, "ELITE": 3}.get(str(adm.get("grade", "VETERAN")).to_upper(), 2))
	return rank_w * 10 + grade_w


func _active_admiral_for(ship: Dictionary) -> Dictionary:
	return g.active_hostile_admiral if g._is_hostile(ship) else g.active_friendly_admiral


func _start_strategic_battle(enc: Dictionary) -> void:
	# Build 141 QoL: Auto-save a dedicated Pre-Battle Checkpoint before launching any 4X tactical battle.
	if g.strategic_state != null and not g.strategic_state.systems.is_empty():
		g.strategic_state.save_prebattle_checkpoint()
	g.active_strategic_encounter = enc.duplicate(true)
	var pf_ids = g.strategic_state._encounter_fleet_ids(enc, "player_fleet_ids", "player_fleet_id")
	var hf_ids = g.strategic_state._encounter_fleet_ids(enc, "hostile_fleet_ids", "hostile_fleet_id")
	var p_ships_all: Array = []
	var p_ship_fleet_idx: Array = []
	var p_ship_q_disguised: Array = []
	var p_names := PackedStringArray()
	var p_faction = g.strategic_state.player_faction
	var h_ships_all: Array = []
	var h_ship_fleet_idx: Array = []
	var h_ship_q_disguised: Array = []
	var h_names := PackedStringArray()
	var h_faction := str(enc.get("hostile_faction", "pirates"))
	var best_p_adm: Dictionary = {}
	var best_h_adm: Dictionary = {}
	# Build 112/117/140: Insert objective Convoy Freighters or Pirate Base BEFORE filling up to MAX_SHIPS_PER_SIDE (48)
	# with escort/garrison ships so mission-critical units are never silently dropped.
	var enc_kind := str(enc.get("encounter_kind", "fleet"))
	if enc_kind == "convoy_ambush":
		var c_ships: Array = enc.get("convoy_ships", [])
		if str(enc.get("convoy_side", "hostile")) == "friendly":
			p_names.append(str(enc.get("convoy_name", "Supply Convoy")))
			for csh in c_ships:
				if p_ships_all.size() < g.MAX_SHIPS_PER_SIDE:
					p_ships_all.append(csh)
					p_ship_fleet_idx.append(0)
					p_ship_q_disguised.append(bool((csh as Dictionary).get("qship_disguised", (csh as Dictionary).get("q_disguised", true))))
		else:
			h_names.append(str(enc.get("convoy_name", "Supply Convoy")))
			for csh in c_ships:
				if h_ships_all.size() < g.MAX_SHIPS_PER_SIDE:
					h_ships_all.append(csh)
					h_ship_fleet_idx.append(0)
					h_ship_q_disguised.append(bool((csh as Dictionary).get("qship_disguised", (csh as Dictionary).get("q_disguised", true))))
	elif enc_kind == "pirate_base":
		h_names.append("%s Pirate Base" % str(enc.get("system_name", "Frontier")))
		for bsh in (enc.get("base_ships", []) as Array):
			if h_ships_all.size() < g.MAX_SHIPS_PER_SIDE:
				h_ships_all.append(bsh)
				h_ship_fleet_idx.append(0)
				h_ship_q_disguised.append(bool((bsh as Dictionary).get("qship_disguised", (bsh as Dictionary).get("q_disguised", true))))
	elif enc_kind == "flashpoint":
		p_names.append(str(enc.get("flashpoint_friendly_label", "Detached Squadron")))
		for fsh in (enc.get("flashpoint_friendly_ships", []) as Array):
			if p_ships_all.size() < g.MAX_SHIPS_PER_SIDE:
				p_ships_all.append(fsh)
				p_ship_fleet_idx.append(0)
				p_ship_q_disguised.append(bool((fsh as Dictionary).get("qship_disguised", (fsh as Dictionary).get("q_disguised", true))))
		h_names.append(str(enc.get("flashpoint_hostile_label", "Hostile Detachment")))
		for hsh in (enc.get("flashpoint_hostile_ships", []) as Array):
			if h_ships_all.size() < g.MAX_SHIPS_PER_SIDE:
				h_ships_all.append(hsh)
				h_ship_fleet_idx.append(0)
				h_ship_q_disguised.append(bool((hsh as Dictionary).get("qship_disguised", (hsh as Dictionary).get("q_disguised", true))))
	for f_idx in range(pf_ids.size()):
		var pf: Dictionary = g.strategic_state.fleets.get(str(pf_ids[f_idx]), {})
		if pf.is_empty():
			continue
		p_faction = str(pf["faction"])
		p_names.append(str(pf["name"]))
		var p_adm_v = pf.get("admiral", {})
		if typeof(p_adm_v) == TYPE_DICTIONARY and not (p_adm_v as Dictionary).is_empty():
			var p_adm: Dictionary = p_adm_v
			if _admiral_rank_score(p_adm) > _admiral_rank_score(best_p_adm):
				best_p_adm = p_adm
		var pf_q_disg: bool = bool(pf.get("qship_disguised", true))
		for sh in (pf["ships"] as Array):
			if p_ships_all.size() < g.MAX_SHIPS_PER_SIDE:
				p_ships_all.append(sh)
				p_ship_fleet_idx.append(f_idx)
				p_ship_q_disguised.append(pf_q_disg if pf.has("qship_disguised") else bool((sh as Dictionary).get("qship_disguised", (sh as Dictionary).get("q_disguised", true))))
	for hf_idx in range(hf_ids.size()):
		var fid: String = str(hf_ids[hf_idx])
		var hf: Dictionary = g.strategic_state.fleets.get(fid, {})
		if hf.is_empty():
			continue
		h_faction = str(hf["faction"])
		h_names.append(str(hf["name"]))
		var h_adm_v = hf.get("admiral", {})
		if typeof(h_adm_v) == TYPE_DICTIONARY and not (h_adm_v as Dictionary).is_empty():
			var h_adm: Dictionary = h_adm_v
			if _admiral_rank_score(h_adm) > _admiral_rank_score(best_h_adm):
				best_h_adm = h_adm
		var hf_q_disg: bool = bool(hf.get("qship_disguised", true))
		for sh in (hf["ships"] as Array):
			if h_ships_all.size() < g.MAX_SHIPS_PER_SIDE:
				h_ships_all.append(sh)
				h_ship_fleet_idx.append(hf_idx)
				h_ship_q_disguised.append(hf_q_disg if hf.has("qship_disguised") else bool((sh as Dictionary).get("qship_disguised", (sh as Dictionary).get("q_disguised", true))))
	if p_ships_all.is_empty() or h_ships_all.is_empty():
		g.active_strategic_encounter.clear()
		return
	var sys_d: Dictionary = g.strategic_state.systems.get(str(enc["system_id"]), {})
	var p_classes: Array = []
	for sh in p_ships_all:
		p_classes.append(_fallback_class_for_ship(sh as Dictionary))
	var h_classes: Array = []
	for sh in h_ships_all:
		h_classes.append(_fallback_class_for_ship(sh as Dictionary))
	var p_label := ", ".join(p_names)
	var h_label := ", ".join(h_names)
	# Build a tailored tactical system scenario using ScenarioData's canonical zones & terrain schema,
	# plus Build 174 Orrery Sensor Satellite & Orbital Infrastructure carryover.
	var dir_plan: Dictionary = g.FleetSyncType.compute_directional_zones(g.strategic_state, str(enc["system_id"]), pf_ids, hf_ids, enc)
	var carryover: Dictionary = BattleCarryoverType.build_battle_carryover(g.strategic_state, enc, dir_plan)
	var sc_terrain: Array = carryover.get("terrain", []) as Array
	var carry_sats: Array = carryover.get("satellites", []) as Array
	g.active_strategic_encounter["carryover_sat_spawned"] = carry_sats.size()
	g.active_strategic_encounter["carryover_sat_lost"] = 0
	g.active_strategic_encounter["carryover_owner_side"] = str(carryover.get("owner_side", ""))
	var sc_name := "Flashpoint: %s" % str(enc.get("flashpoint_title", enc["system_name"])) if enc_kind == "flashpoint" else "Battle of %s" % str(enc["system_name"])
	var sc_desc := str(enc.get("flashpoint_brief", "Detached Flashpoint engagement in %s." % str(enc["system_name"]))) if enc_kind == "flashpoint" else "Strategic engagement between %s and %s in %s." % [p_label, h_label, str(enc["system_name"])]
	var sc := {
		"id": "strat_%s" % str(enc["system_id"]),
		"name": sc_name,
		"description": sc_desc,
		"stakes": "must_hold" if bool(sys_d.get("shipyard", false)) else "ordinary",
		"hidden_enemies": false,
		"friendly_fleet": p_classes,
		"hostile_fleet": h_classes,
		"ship_overrides": {"friendly": [], "hostile": []},
		"zones": dir_plan["zones"],
		"reinforcements": [],
		"terrain": sc_terrain,
		"traders": [],
		"crippled_ships": [],
		"primary_objective": {"kind": "defeat_enemies", "target_id": "", "label": "Defeat %s" % h_label},
		"optional_objectives": [],
	}
	g.strategic_ui.visible = false
	if g.strategic_result_panel != null:
		g.strategic_result_panel.visible = false
	_start_scenario_battle(sc)
	if g.has_method("play_mode_transition"):
		g.play_mode_transition("TACTICAL ENGAGEMENT", sc_name, Color(1.0, 0.54, 0.30))
	# Build 175: Place multi-fleet / off-axis friendly and hostile task forces in their directional approach zones
	# while preserving saved relative formation offsets around each arrival vector anchor.
	if bool(dir_plan.get("multi_vector", false)):
		_place_fleet_groups_in_zones(g.friendlies, p_ship_fleet_idx, dir_plan.get("fleet_zones", []) as Array, false)
		_place_fleet_groups_in_zones(g.hostiles, h_ship_fleet_idx, dir_plan.get("hostile_zones", []) as Array, true)
		for d_note in (dir_plan.get("summary_notes", PackedStringArray()) as PackedStringArray):
			g._log(str(d_note))
	# Stamp exact strategic UIDs, ship names, persistent hull/ammo, BuPers officers & BuRes tech onto spawned ships
	g.active_friendly_admiral = best_p_adm.duplicate(true)
	g.active_hostile_admiral = best_h_adm.duplicate(true)
	_apply_strategic_fleet_state(g.friendlies, p_ships_all, p_faction, p_ship_q_disguised)
	_apply_strategic_fleet_state(g.hostiles, h_ships_all, h_faction, h_ship_q_disguised)
	if not carry_sats.is_empty():
		g.sensor_assets_ops.spawn_system_satellites(carry_sats)
	# Build 204: Carry persistent 4X system minefields into the tactical battle
	var enc_sys_id: String = str(g.active_strategic_encounter.get("system_id", ""))
	if g.strategic_state != null and g.strategic_state.systems.has(enc_sys_id):
		var sys_m_d: Dictionary = g.strategic_state.systems[enc_sys_id]
		var pers_mfs: Array = sys_m_d.get("minefields", []) as Array
		if not pers_mfs.is_empty():
			g.sensor_assets_ops.spawn_persistent_minefields(pers_mfs, str(g.strategic_state.player_faction))
	for note_line in (carryover.get("summary_notes", PackedStringArray()) as PackedStringArray):
		g._log(str(note_line))
	if h_faction == "pirates" and enc_kind != "pirate_base" and g.strategic_state != null and PirateOpsType.has_undiscovered_den(g.strategic_state):
		g._log("[color=#7cf0ff]ONI CAPTURE ORDER: Board & capture at least one pirate ship intact to decrypt their nav-logs and triangulate their hidden base![/color]")
	# Build 233 / Build 241: Symmetric 3-Tier Surprise Posture, Crossing-the-T Flanking & Enemy Ambush Handoff
	var surprise_tier: String = str(enc.get("surprise_tier", "prepared"))
	var is_caught: bool = bool(enc.get("caught_off_guard", false))
	var ambush_geom: String = str(enc.get("ambush_geometry", "head_on"))
	var s_rng := RandomNumberGenerator.new()
	s_rng.seed = hash("surprise:%s:%d:%d" % [str(enc.get("system_id", "")), g.friendlies.size(), g.hostiles.size()])
	var f_cent := Vector2.ZERO
	var f_cnt := 0
	for fs_i in g.friendlies:
		if bool((fs_i as Dictionary).get("alive", false)):
			f_cent += Vector2((fs_i as Dictionary)["pos"])
			f_cnt += 1
	if f_cnt > 0:
		f_cent /= float(f_cnt)
	var h_cent := Vector2.ZERO
	var h_cnt := 0
	for hs_c in g.hostiles:
		if bool((hs_c as Dictionary).get("alive", false)):
			h_cent += Vector2((hs_c as Dictionary)["pos"])
			h_cnt += 1
	if h_cnt > 0:
		h_cent /= float(h_cnt)
	if is_caught:
		# Enemy ambushed the player: friendly task force caught off-axis in cruise posture scrambling to action stations
		var f_idx_c := 0
		for fs_c in g.friendlies:
			var fcd: Dictionary = fs_c as Dictionary
			if not bool(fcd.get("alive", false)):
				continue
			var to_enemy_ang: float = (h_cent - Vector2(fcd["pos"])).angle()
			var off_sign_c: float = 1.0 if (f_idx_c % 2 == 0) else -1.0
			var f_ang_c: float = wrapf(to_enemy_ang + off_sign_c * deg_to_rad(s_rng.randf_range(45.0, 85.0)), -PI, PI)
			fcd["facing"] = f_ang_c
			fcd["plan_facing"] = f_ang_c
			fcd["vel"] = Vector2(fcd.get("vel", Vector2.ZERO)) * 0.55
			fcd["alert"] = "high"
			f_idx_c += 1
		# Hostile ambushers start pre-aligned broadside-on along the ambush vector
		var amb_broadside: float = wrapf((f_cent - h_cent).angle() + PI * 0.5, -PI, PI)
		for hs_a in g.hostiles:
			var had: Dictionary = hs_a as Dictionary
			if not bool(had.get("alive", false)):
				continue
			had["facing"] = amb_broadside
			had["plan_facing"] = amb_broadside
		g._log("[color=#ff6666]AMBUSHED — CAUGHT OFF GUARD:[/color] Enemy task force closed on a flanking vector (%s)." % str(enc.get("caught_off_guard_reason", "unexpected contact")))
	elif surprise_tier == "unaware" or surprise_tier == "alerted":
		# Check for a hostile/neutral station anchor to orbit when At Ease
		var station_anchor := Vector2.ZERO
		var has_station_anchor := false
		if g.scenario_rt != null:
			for t_it in (g.scenario_rt.terrain as Array):
				var td: Dictionary = t_it as Dictionary
				if str(td.get("kind", "")) == "station" and str(td.get("owner_side", "")) != "friendly":
					station_anchor = Vector2(td.get("pos", Vector2.ZERO))
					has_station_anchor = true
					break
		var h_idx_s := 0
		for hs_i in g.hostiles:
			var hs_d: Dictionary = hs_i as Dictionary
			if not bool(hs_d.get("alive", false)):
				continue
			var to_player_ang: float = (f_cent - Vector2(hs_d["pos"])).angle()
			if surprise_tier == "unaware":
				var h_ang_s: float = 0.0
				if has_station_anchor:
					var orb_ang: float = (TAU * float(h_idx_s) / float(maxi(1, g.hostiles.size()))) + s_rng.randf_range(-0.25, 0.25)
					var orb_r: float = s_rng.randf_range(16.0, 32.0)
					hs_d["pos"] = station_anchor + Vector2.from_angle(orb_ang) * orb_r
					h_ang_s = wrapf(orb_ang + PI * 0.5, -PI, PI)
				else:
					var off_sign: float = 1.0 if (h_idx_s % 2 == 0) else -1.0
					h_ang_s = wrapf(to_player_ang + off_sign * deg_to_rad(s_rng.randf_range(105.0, 165.0)), -PI, PI)
				hs_d["facing"] = h_ang_s
				hs_d["plan_facing"] = h_ang_s
				var spd_v: Vector2 = Vector2(hs_d.get("vel", Vector2.ZERO))
				hs_d["vel"] = Vector2.from_angle(h_ang_s) * minf(spd_v.length() * 0.35, 1.8)
				hs_d["alert"] = "ease"
			else:
				var off_sign2: float = 1.0 if (h_idx_s % 2 == 0) else -1.0
				var h_ang_a: float = wrapf(to_player_ang + off_sign2 * deg_to_rad(s_rng.randf_range(40.0, 75.0)), -PI, PI)
				hs_d["facing"] = h_ang_a
				hs_d["plan_facing"] = h_ang_a
				hs_d["vel"] = Vector2(hs_d.get("vel", Vector2.ZERO)) * 0.60
			h_idx_s += 1
		# Translate 4X crossing-the-T / flanking approach into pre-aligned broadside posture & tighter opening range
		if ambush_geom == "crossing_t":
			var p_to_h: Vector2 = h_cent - f_cent
			var broad_ang: float = wrapf(p_to_h.angle() + PI * 0.5, -PI, PI)
			var close_shift: Vector2 = p_to_h * (0.12 if surprise_tier == "unaware" else 0.05)
			for fs_t in g.friendlies:
				var ftd: Dictionary = fs_t as Dictionary
				if not bool(ftd.get("alive", false)):
					continue
				ftd["pos"] = Vector2(ftd["pos"]) + close_shift
				ftd["facing"] = broad_ang
				ftd["plan_facing"] = broad_ang
		if surprise_tier == "unaware":
			g.ai_search_point = Vector2(s_rng.randf_range(-160.0, 160.0), s_rng.randf_range(-140.0, 140.0))
			var loc_txt := "in relaxed station orbit" if has_station_anchor else "in relaxed cruise formation"
			var geom_txt := " — task force crossing the T in broadside posture" if ambush_geom == "crossing_t" else ""
			g._log("[color=#66ff99]SURPRISE — ENEMY AT EASE:[/color] Hostile task force caught %s%s (%s)." % [loc_txt, geom_txt, str(enc.get("surprise_reason", "stealth approach"))])
		else:
			var geom_txt2 := " (flanking broadside alignment)" if ambush_geom == "crossing_t" else ""
			g._log("[color=#ffd657]PARTIAL SURPRISE:[/color] Enemy squadron scrambling to action stations%s (%s)." % [geom_txt2, str(enc.get("surprise_reason", "flank approach"))])
	if bool(enc.get("micro_drop_penalty", false)):
		var md_rng := RandomNumberGenerator.new()
		md_rng.seed = hash("micro_drop:%s:%d" % [str(enc.get("system_id", "")), g.friendlies.size()])
		for fs_md in g.friendlies:
			var fmd: Dictionary = fs_md as Dictionary
			if not bool(fmd.get("alive", false)):
				continue
			fmd["pos"] = Vector2(fmd["pos"]) + Vector2(md_rng.randf_range(-6.0, 6.0), md_rng.randf_range(-6.0, 6.0))
			var md_ang: float = wrapf(float(fmd.get("facing", 0.0)) + deg_to_rad(md_rng.randf_range(-14.0, 14.0)), -PI, PI)
			fmd["facing"] = md_ang
			fmd["plan_facing"] = md_ang
			fmd["vel"] = Vector2(fmd.get("vel", Vector2.ZERO)) * 0.55
		g._log("[color=#ffaa55]HYPER-DROP EXIT:[/color] Astrogation scatter & wedge spin-up active on Turn 1.")
	g.BattleStateType.rebuild_spatial_grids(g)
	g.BattleStateType.init_terrain_for_battle(g)
	g._update_contacts(0.01)
	g._init_initial_bearing_intel(dir_plan, enc)
	# Build 253: Apply ONI Pre-Battle Intel & Covert Ops Modifiers to SITS battle start.
	var oni_mods: Dictionary = enc.get("oni_tactical_mods", {}) as Dictionary
	if oni_mods.is_empty() and g.strategic_state != null:
		var fresh_dossier: Dictionary = BattleDossierType.build_dossier(g.strategic_state, enc)
		oni_mods = fresh_dossier.get("tactical_mods", {}) as Dictionary
		enc["oni_tactical_mods"] = oni_mods
	if not oni_mods.is_empty():
		var pre_id: int = int(oni_mods.get("start_id_stage", 0))
		var has_icpt: bool = bool(oni_mods.get("has_intercept", false))
		var f_intel_b: int = int(oni_mods.get("friendly_intel_bonus", 0))
		var h_foul_s: float = float(oni_mods.get("hostile_foul_s", 0.0))
		var h_ammo_m: float = float(oni_mods.get("hostile_ammo_mult", 1.0))
		if f_intel_b > 0:
			for fs_item in (g.friendlies as Array):
				var fs: Dictionary = fs_item
				fs["intel"] = int(fs.get("intel", 0)) + f_intel_b
		for hs_item in (g.hostiles as Array):
			var hs: Dictionary = hs_item
			var hsid: String = str(hs.get("id", ""))
			if pre_id > 0 and (has_icpt or not g.QShipOpsType.is_disguised(hs)):
				g._contact_number(hsid)
				var cur_id: int = int(g.identified_contacts.get(hsid, 0))
				if pre_id > cur_id:
					g.identified_contacts[hsid] = pre_id
			if h_foul_s > 0.0:
				hs["sensors_fouled_until"] = maxf(float(hs.get("sensors_fouled_until", 0.0)), float(g.game_time) + h_foul_s)
			if h_ammo_m < 0.99 and int(hs.get("magazine", 0)) > 0:
				hs["magazine"] = maxi(1, int(round(float(hs["magazine"]) * h_ammo_m)))
	# Build 124: Auto-assign each arriving strategic fleet to its own Unified Tactical Fleet / Control Group (1..9).
	g.control_groups = {}
	g.group_leads = {}
	g.group_names = {}
	g.group_formations = {}
	var strat_alive = g._alive_map()
	var fleet_buckets: Dictionary = {}
	for i in range(mini(g.friendlies.size(), p_ship_fleet_idx.size())):
		var f_idx := int(p_ship_fleet_idx[i])
		if not fleet_buckets.has(f_idx):
			fleet_buckets[f_idx] = []
		(fleet_buckets[f_idx] as Array).append(str((g.friendlies[i] as Dictionary)["id"]))
	var b_keys: Array = fleet_buckets.keys()
	b_keys.sort()
	var g_slot := 1
	for b_idx_raw in b_keys:
		if g_slot > g.ControlGroupsType.MAX_GROUP:
			break
		var b_idx := int(b_idx_raw)
		var g_ids: Array = fleet_buckets[b_idx_raw]
		var g_name := str(p_names[b_idx]) if b_idx >= 0 and b_idx < p_names.size() else ("Fleet %d" % g_slot)
		g.ControlGroupsType.assign_exclusive(g.control_groups, g.group_leads, g.group_names, g_slot, g_ids, strat_alive, str(g_ids[0]), g_name)
		g._sync_group_formation(g_slot, false)
		g_slot += 1
	if g.control_groups.has(1):
		g._set_launch_group(g.ControlGroupsType.living_members(g.control_groups[1], strat_alive))
		g.selected_ship = str(g.group_leads.get(1, g.launch_group[0] if not g.launch_group.is_empty() else g.selected_ship))
	var is_fw := bool(enc.get("fighting_withdrawal", false))
	if g.strategic_return_btn != null:
		g.strategic_return_btn.text = "Retreat to Star Map"
		g.strategic_return_btn.visible = not is_fw
		if g.strategic_return_btn.visible:
			g.move_child(g.strategic_return_btn, g.get_child_count() - 1)
		g._layout_tactical_hud()
	g._log("[color=#66e0ff][b]Strategic Battle: %s vs %s in %s.[/b][/color]" % [p_label, h_label, str(enc["system_name"])])
	var oni_log: String = str(enc.get("oni_dossier_log", ""))
	if oni_log != "":
		g._log(oni_log)
	var oni_mods_log: Dictionary = enc.get("oni_tactical_mods", {}) as Dictionary
	var oni_tags: PackedStringArray = oni_mods_log.get("summary_tags", PackedStringArray()) as PackedStringArray
	if not oni_tags.is_empty():
		g._log("[color=#88e8ff][b]ONI TACTICAL MODIFIERS:[/b][/color] %s." % ", ".join(oni_tags))
	if is_fw:
		g._log("[color=#ff8844][b]FIGHTING WITHDRAWAL: Caught off guard! Burn for the map edge to disengage and return to the Star Map.[/b][/color]")
	if not g.active_friendly_admiral.is_empty():
		g._log("[color=#ffe066][b]Fleet Command: %s %s (%s)[/b][/color]" % [
			str(g.active_friendly_admiral.get("rank", "RADM")),
			str(g.active_friendly_admiral.get("name", "Admiral")),
			str(g.active_friendly_admiral.get("doctrine_label", g.active_friendly_admiral.get("doctrine", "Fleet Command")))])
	# Build 266: Apply Fleet Standing Order opening EW / Decoy posture and log Admiral Doctrine Alignment
	if g.strategic_state != null and not pf_ids.is_empty():
		var applied_orders: Array = []
		var bucket_seen: Dictionary = {}
		for si in range(g.friendlies.size()):
			var f_sh: Dictionary = g.friendlies[si]
			var b_i: int = int(p_ship_fleet_idx[si]) if si < p_ship_fleet_idx.size() else 0
			if b_i < 0 or b_i >= pf_ids.size():
				continue
			var pf_d: Dictionary = g.strategic_state.fleets.get(str(pf_ids[b_i]), {})
			if pf_d.is_empty():
				continue
			var so_id: String = BuPersType.get_fleet_standing_order(pf_d)
			var so_def: Dictionary = BuPersType.standing_order_def(so_id)
			var dec_pref: String = str(so_def.get("sits_decoy", "auto"))
			if dec_pref != "auto":
				f_sh["decoy_mode"] = dec_pref
			var seen_n: int = int(bucket_seen.get(b_i, 0))
			bucket_seen[b_i] = seen_n + 1
			if so_id == "wall_defense" and seen_n == 1:
				f_sh["ew_mode"] = "jamming"
			elif so_id == "hunter_killer" and seen_n == 0:
				f_sh["ew_mode"] = "burn_through"
			if seen_n == 0:
				var al_d: Dictionary = BuPersType.doctrine_alignment(pf_d)
				var al_tag: String = " · ★ ALIGNED: %s" % str(al_d.get("synergy_label", "")) if bool(al_d.get("aligned", false)) else ""
				if so_id != "standard" or bool(al_d.get("aligned", false)):
					applied_orders.append("%s [%s%s]" % [str(pf_d.get("name", "Fleet")), str(so_def.get("label", so_id)), al_tag])
		if not applied_orders.is_empty():
			g._log("[color=#88e8ff][b]STANDING ORDERS:[/b][/color] %s." % "; ".join(PackedStringArray(applied_orders)))
	# Build 149 (Slice B): Ambient Spotlight Cast / Nemesis BRIDGE COMMS flavor
	if g.strategic_state != null:
		var lead_cap_id := ""
		if not g.friendlies.is_empty():
			var f0: Dictionary = g.friendlies[0]
			var c0: Dictionary = f0.get("captain", {})
			lead_cap_id = str(c0.get("id", ""))
		var comm_line := SpotlightChronicleType.ambient_bridge_comm_line(g.strategic_state, lead_cap_id, str(enc.get("hostile_faction", "")))
		if comm_line != "":
			g._log("[color=#ffd966][b]BRIDGE COMMS:[/b][/color] %s" % comm_line)
	g._update_status()
	g.queue_redraw()


func _place_fleet_groups_in_zones(ships: Array, ship_fleet_idx: Array, side_zones: Array, is_hostile: bool) -> void:
	if ships.is_empty() or side_zones.is_empty():
		return
	var saved_form_type: String = "wall" if is_hostile else str(g.deploy.get("formation", "none"))
	var saved_spacing: float = float(g.deploy.get("formation_spacing", g.FORMATION_DEFAULT_SPACING))
	for s_clr in ships:
		g._leave_formation(s_clr)
	var zone_groups: Dictionary = {}
	for i in range(ships.size()):
		var f_idx: int = int(ship_fleet_idx[i]) if i < ship_fleet_idx.size() else 0
		var zi: int = clampi(f_idx, 0, side_zones.size() - 1)
		if not zone_groups.has(zi):
			zone_groups[zi] = []
		(zone_groups[zi] as Array).append(ships[i])
	for zi_key in zone_groups.keys():
		var zi: int = int(zi_key)
		var z: Dictionary = side_zones[zi]
		var zr: Rect2 = g.ScenarioDataType.zone_rect(z)
		var z_center: Vector2 = zr.get_center()
		var f_rad: float = deg_to_rad(float(z.get("facing_deg", 0.0)))
		var z_list: Array = zone_groups[zi_key]
		if saved_form_type != "none" and z_list.size() >= 2:
			var offsets: Array = g.FormationPlannerType.slot_offsets(saved_form_type, z_list.size(), saved_spacing)
			for k in range(mini(z_list.size(), offsets.size())):
				var s_ref: Dictionary = z_list[k]
				var raw_p: Vector2 = z_center + (offsets[k] as Vector2).rotated(f_rad)
				s_ref["pos"] = g.ScenarioDataType.clamp_to_nearest_zone(raw_p, [z])
				s_ref["facing"] = f_rad
				s_ref["plan_facing"] = f_rad
			g._form_up(z_list, saved_form_type, saved_spacing, true)
			for s_ref2 in z_list:
				var sd2: Dictionary = s_ref2
				sd2["formation_settled"] = true
				if is_hostile:
					sd2["cm_cover"] = true
		else:
			var perp: Vector2 = Vector2.from_angle(f_rad + PI * 0.5)
			for k in range(z_list.size()):
				var s_ref: Dictionary = z_list[k]
				var off: float = (float(k) - float(z_list.size() - 1) * 0.5) * 9.0
				var raw_p: Vector2 = z_center + perp * off
				s_ref["pos"] = g.ScenarioDataType.clamp_to_nearest_zone(raw_p, [z])
				s_ref["facing"] = f_rad
				s_ref["plan_facing"] = f_rad


func _apply_strategic_fleet_state(tac_ships: Array, strat_ships: Array, faction_id: String = "", q_disg_flags: Array = []) -> void:
	var emp: Dictionary = g.strategic_state.empires.get(faction_id, {}) if g.strategic_state != null else {}
	var mp_boons: Dictionary = g.MinorPolitiesType.boons_for(g.strategic_state, faction_id) if g.strategic_state != null and faction_id != "" else {}
	var sw_boon_mult := float(mp_boons.get("tactical_sidewall_mult", 1.0))
	var accel_boon_mult := float(mp_boons.get("tactical_accel_mult", 1.0))
	var brd_boon_mult := float(mp_boons.get("tactical_boarding_mult", 1.0))
	var emp_pol: Dictionary = emp.get("politics", {}) as Dictionary
	var statesec_active := (faction_id == "haven" and int(emp_pol.get("statesec_commissar_months", 0)) > 0)
	var strat_by_uid: Dictionary = {}
	var q_disg_by_uid: Dictionary = {}
	for si in range(strat_ships.size()):
		var ss_d: Dictionary = strat_ships[si]
		var suid := str(ss_d.get("uid", ""))
		if suid != "":
			strat_by_uid[suid] = ss_d
			if si < q_disg_flags.size():
				q_disg_by_uid[suid] = bool(q_disg_flags[si])
	for i in range(tac_ships.size()):
		var ts: Dictionary = tac_ships[i]
		var ss: Dictionary = {}
		var resolved_idx: int = i
		var existing_uid := str(ts.get("strategic_uid", ""))
		if existing_uid != "" and strat_by_uid.has(existing_uid):
			ss = strat_by_uid[existing_uid]
		else:
			var slot_i := int(ts.get("slot", i))
			if slot_i >= 0 and slot_i < strat_ships.size():
				ss = strat_ships[slot_i]
				resolved_idx = slot_i
			elif i < strat_ships.size():
				ss = strat_ships[i]
				resolved_idx = i
		if ss.is_empty():
			continue
		ts["strategic_uid"] = str(ss["uid"])
		ts["name"] = str(ss["name"])
		if ss.has("lac_wings") and typeof(ss["lac_wings"]) == TYPE_ARRAY:
			ts["strategic_lac_wings"] = (ss["lac_wings"] as Array).duplicate(true)
			if g.lac_ops != null:
				g.lac_ops.init_ship_lacs(ts, ts.get("data", {}))
		if sw_boon_mult > 1.001:
			# Grayson Ally Boon: +15% hull structural integrity & sidewall resilience
			ts["hull_max"] = maxi(1, roundi(float(ts["hull_max"]) * sw_boon_mult))
			if ts.has("sidewall_port"):
				ts["sidewall_port"] = roundi(float(ts["sidewall_port"]) * sw_boon_mult)
			if ts.has("sidewall_stbd"):
				ts["sidewall_stbd"] = roundi(float(ts["sidewall_stbd"]) * sw_boon_mult)
		# Build 244: SLEP Modernization bonuses carried into SITS tactical combat
		var slep_mk: int = clampi(int(ss.get("slep_mark", 1)), 1, 5)
		ts["slep_mark"] = slep_mk
		if slep_mk > 1:
			var slep_steps: int = slep_mk - 1
			var slep_hull_mult: float = 1.0 + 0.05 * float(slep_steps)
			ts["hull_max"] = maxi(1, roundi(float(ts["hull_max"]) * slep_hull_mult))
			var sw_add: int = int(ceilf(float(slep_steps) * 0.5))
			if ts.has("sidewall_port"):
				ts["sidewall_port"] = int(ts["sidewall_port"]) + sw_add
			if ts.has("sidewall_stbd"):
				ts["sidewall_stbd"] = int(ts["sidewall_stbd"]) + sw_add
			ts["slep_pd_bonus"] = 0.04 * float(slep_steps)
			ts["slep_ecm_bonus"] = 0.04 * float(slep_steps)
		if brd_boon_mult > 1.001 and ts.has("boarding_craft"):
			# Torch Ally Boon: +20% marine boarding strength / extra assault shuttles
			ts["boarding_craft"] = maxi(int(ts["boarding_craft"]), roundi(float(ts["boarding_craft"]) * brd_boon_mult))
		var hp_pct := clampf(float(ss.get("hull_pct", 100.0)), 10.0, 100.0) / 100.0
		ts["hull"] = maxi(1, roundi(float(ts["hull_max"]) * hp_pct))
		var m_pct := clampf(float(ss.get("mag_pct", 100.0)), 0.0, 100.0) / 100.0
		ts["magazine"] = roundi(float(ts["magazine_max"]) * m_pct)
		if bool(ts.get("pod_layer", false)):
			var pmax_s: int = maxi(0, int(ts.get("pods_max", 0)))
			if ss.has("pods_left"):
				ts["pods_left"] = clampi(int(ss["pods_left"]), 0, pmax_s)
			else:
				ts["pods_left"] = clampi(roundi(float(pmax_s) * m_pct), 0, pmax_s)
		if g.QShipOpsType.is_qship(ts) or bool(ss.get("q_ship", false)):
			ts["q_ship"] = true
			ts["q_real_name"] = str(ss["name"])
			var ss_uid_q: String = str(ss.get("uid", ""))
			var start_disg: bool = bool(q_disg_by_uid[ss_uid_q]) if (ss_uid_q != "" and q_disg_by_uid.has(ss_uid_q)) else (bool(q_disg_flags[resolved_idx]) if resolved_idx < q_disg_flags.size() else bool(ss.get("qship_disguised", ss.get("q_disguised", true))))
			g.QShipOpsType.init_ship_qship(ts, ts.get("data", {}), start_disg)
		if ss.has("ordnance") and typeof(ss["ordnance"]) == TYPE_DICTIONARY and not (ss["ordnance"] as Dictionary).is_empty():
			var s_ord: Dictionary = ss["ordnance"]
			var s_tot = g.MissileTypesType.total_stocks(s_ord)
			var t_mag := int(ts["magazine"])
			if s_tot > 0 and t_mag > 0:
				var scaled = g.MissileTypesType.empty_stocks()
				var ratio = float(t_mag) / float(s_tot)
				for mt in g.MissileTypesType.ORDER:
					scaled[mt] = roundi(float(s_ord.get(mt, 0)) * ratio)
				ts["missile_stocks"] = g.MissileTypesType.sanitize_stocks(scaled, t_mag)
			else:
				ts["missile_stocks"] = g.MissileTypesType.default_ship_stocks(t_mag)
		else:
			ts["missile_stocks"] = g.MissileTypesType.default_ship_stocks(int(ts["magazine"]))
		# Build 117: Scale per-mount magazines proportionally so sum(mount_mags) matches ts["magazine"]
		# and DamageResolver.take_ammo() never refills a partially loaded ship back to ~100% on first salvo!
		var mm: Dictionary = ts.get("mount_mags", {})
		if not mm.is_empty():
			var orig_mm_tot := 0
			var mm_keys: Array = mm.keys()
			for mk in mm_keys:
				orig_mm_tot += maxi(0, int(mm[mk]))
			var target_mag := maxi(0, int(ts["magazine"]))
			if target_mag <= 0 or orig_mm_tot <= 0:
				for mk in mm_keys:
					mm[mk] = 0
				ts["magazine"] = 0
			else:
				var assigned_mm := 0
				for mi in range(mm_keys.size()):
					var mk = mm_keys[mi]
					var share_mm := target_mag - assigned_mm if mi == mm_keys.size() - 1 else int(round(float(int(mm[mk])) * float(target_mag) / float(orig_mm_tot)))
					share_mm = clampi(share_mm, 0, target_mag - assigned_mm)
					mm[mk] = share_mm
					assigned_mm += share_mm
				ts["magazine"] = assigned_mm
		var c_pct := clampf(float(ss.get("cm_pct", 100.0)), 0.0, 100.0) / 100.0
		ts["cm_magazine"] = roundi(float(ts["cm_magazine_max"]) * c_pct)
		var ship_tmods: Dictionary = g.BuResType.tactical_mods_for_ship(ss, emp)
		ts["strategic_tech"] = ship_tmods.duplicate()
		# Build 329: Enable Bow/Stern Wall aspect hardening for Defenses Lv 1+ or Grayson hulls.
		var bw_cap: bool = bool(ship_tmods.get("bow_wall", false)) or faction_id == "grayson"
		ts["bow_wall_capable"] = bw_cap
		ts["bow_wall"] = bw_cap
		ts["stern_wall"] = false
		ts["max_accel"] = float(ts.get("max_accel", 1.0)) * float(ship_tmods.get("accel_mult", 1.0)) * accel_boon_mult
		ts["statesec_commissar"] = statesec_active
		# Build 206: Mild combat teething penalties for unseasoned [SHAKEDOWN] ships
		var is_shakedown: bool = not bool(ss.get("shakedown_done", true))
		ts["shakedown"] = is_shakedown
		if is_shakedown:
			ts["stamina"] = minf(float(ts.get("stamina", 100.0)), 88.0)
			ts["max_accel"] = float(ts.get("max_accel", 1.0)) * 0.94
		# Build 207: Extended-deployment Crew Fatigue lowers starting battle stamina
		var fat_pct: float = clampf(float(ss.get("fatigue_pct", 0.0)), 0.0, 100.0)
		ts["fatigue_pct"] = fat_pct
		if fat_pct > 5.0:
			ts["stamina"] = maxf(55.0, float(ts.get("stamina", 100.0)) - fat_pct * 0.35)
		# Sync BuPers CO, station officers, portrait IDs & battle records onto the tactical ship
		ts["faction"] = faction_id
		var scap: Dictionary = ss.get("captain", {})
		if not scap.is_empty():
			var cname := str(scap.get("name", "Captain"))
			var cpid := str(scap.get("portrait_id", ""))
			if cpid == "":
				cpid = PortraitLibraryType.assign_officer_portrait_id(faction_id, "CO", str(scap.get("character_id", "")), cname)
			ts["captain"] = {
				"id": str(scap.get("id", "")),
				"name": cname,
				"grade": str(scap.get("grade", "AVG")),
				"xp": int(scap.get("xp", 0)),
				"rarity": str(scap.get("rarity", "Standard")),
				"personality": str(scap.get("personality", "steady")),
				"character_id": str(scap.get("character_id", "")),
				"traits": Array(scap.get("traits", [])).duplicate(),
				"casualty": str(scap.get("casualty", "")),
				"portrait_id": cpid,
				"scarred": bool(scap.get("scarred", false)),
				"is_spotlight": bool(scap.get("is_spotlight", false)),
				"battles": int(scap.get("battles", 0)),
				"battle_record": Array(scap.get("battle_record", [])).duplicate(true),
				"medals": Array(scap.get("medals", [])).duplicate(true),
				"known": (faction_id == g.strategic_state.player_faction),
			}
		var soffs: Dictionary = ss.get("officers", {})
		var toffs: Dictionary = ts.get("officers", {})
		for r in ["TAC", "EWO", "ATO", "HELM", "ENG"]:
			if soffs.has(r) and typeof(soffs[r]) == TYPE_DICTIONARY:
				var so: Dictionary = soffs[r]
				var oname := str(so.get("name", r))
				var opid := str(so.get("portrait_id", ""))
				if opid == "":
					opid = PortraitLibraryType.assign_officer_portrait_id(faction_id, r, "", oname)
				toffs[r] = {
					"id": str(so.get("id", "")),
					"name": oname,
					"grade": str(so.get("grade", "AVG")),
					"xp": int(so.get("xp", 0)),
					"rarity": str(so.get("rarity", "Standard")),
					"traits": Array(so.get("traits", [])).duplicate(),
					"casualty": str(so.get("casualty", "")),
					"portrait_id": opid,
					"scarred": bool(so.get("scarred", false)),
					"is_spotlight": bool(so.get("is_spotlight", false)),
					"battles": int(so.get("battles", 0)),
					"battle_record": Array(so.get("battle_record", [])).duplicate(true),
					"medals": Array(so.get("medals", [])).duplicate(true),
				}
		var c_grade := str(ss.get("crew_grade", "AVG"))
		if toffs.has("CREW") and typeof(toffs["CREW"]) == TYPE_DICTIONARY:
			(toffs["CREW"] as Dictionary)["grade"] = c_grade
		else:
			toffs["CREW"] = {"name": "Ship's Company", "grade": c_grade, "xp": 0, "traits": [], "casualty": ""}
		ts["officers"] = toffs
		# Build 393: Carry officer morale & covert conspirator metadata into tactical battle for mutiny simulation.
		ts["orig_side"] = str(ts.get("side", "friendly"))
		ts["mutiny_state"] = ""
		if g.strategic_state != null:
			var sm_d: Dictionary = OfficerMoraleType.ship_morale_summary(g.strategic_state, ss, {})
			ts["ship_morale"] = float(sm_d.get("morale", 75.0))
			ts["mutiny_risk_pct"] = int(sm_d.get("mutiny_risk_pct", 0))
			ts["conspirator_count"] = int(sm_d.get("conspirator_count", 0))
			ts["unhappy_bloc_count"] = int(sm_d.get("unhappy_bloc_count", 0))
			ts["bridge_fight_eligible"] = bool(sm_d.get("bridge_fight_eligible", false))


func _is_diplomatic_extraction_win() -> bool:
	if g.active_strategic_encounter.is_empty():
		return false
	if str(g.active_strategic_encounter.get("encounter_kind", "")) != "flashpoint":
		return false
	if str(g.active_strategic_encounter.get("flashpoint_kind", "")) != "diplomatic_gauntlet":
		return false
	if g.friendlies.is_empty():
		return false
	var flagship: Dictionary = g.friendlies[0]
	return bool(flagship.get("withdrawn", false))


func _is_battle_victory() -> bool:
	if (not g._any_alive(g.hostiles)) and g._any_alive(g.friendlies):
		return true
	if g.scenario_rt != null and g.scenario_rt.is_active() and g.scenario_rt.primary_status == "won":
		return true
	var all_withdrew: bool = (not g._any_alive(g.friendlies)) and g.friendlies.all(func(s) -> bool: return bool(s.get("withdrawn", false)))
	if all_withdrew and g.has_method("_is_raid_extract_victory"):
		var vp_d: Dictionary = g._vp_totals()
		if bool(g._is_raid_extract_victory(true, float(vp_d.get("friendly", 0.0)), float(vp_d.get("hostile", 0.0)))):
			return true
	return _is_diplomatic_extraction_win()


func _show_strategic_after_action_modal() -> void:
	if g.strategic_result_panel == null or g.active_strategic_encounter.is_empty():
		return
	if g.strategic_result_apply_btn != null:
		g.strategic_result_apply_btn.visible = true
	if g.strategic_result_review_btn != null:
		g.strategic_result_review_btn.text = "Stay & Review Replay"
	var extracted_admiral: bool = _is_diplomatic_extraction_win()
	var won: bool = _is_battle_victory()
	var all_withdrew = (not g._any_alive(g.friendlies)) and g.friendlies.all(func(s) -> bool: return bool(s.get("withdrawn", false)))
	var is_fp := str(g.active_strategic_encounter.get("encounter_kind", "")) == "flashpoint"
	var title_loc := str(g.active_strategic_encounter.get("flashpoint_title", "FLASHPOINT")).to_upper() if is_fp else str(g.active_strategic_encounter.get("system_name", "")).to_upper()
	if won:
		if extracted_admiral:
			g.strategic_result_title.text = "FLASHPOINT VICTORY (ADMIRAL EXTRACTED) — %s" % title_loc
		else:
			g.strategic_result_title.text = ("FLASHPOINT VICTORY — %s" if is_fp else "STRATEGIC VICTORY — %s") % title_loc
		g.strategic_result_title.add_theme_color_override("font_color", Color(0.45, 1.0, 0.68))
	elif all_withdrew:
		g.strategic_result_title.text = ("FLASHPOINT WITHDRAWN — %s" if is_fp else "FLEET WITHDRAWN — %s") % title_loc
		g.strategic_result_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.42))
	else:
		g.strategic_result_title.text = ("FLASHPOINT DEFEAT — %s" if is_fp else "STRATEGIC DEFEAT — %s") % title_loc
		g.strategic_result_title.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36))
	var f_lines := PackedStringArray()
	var officer_notes := PackedStringArray()
	for s in g.friendlies:
		var kills_s := int(s.get("kills", 0))
		var kill_tag := " [color=#ffd657](%d kill%s)[/color]" % [kills_s, "" if kills_s == 1 else "s"] if kills_s > 0 else ""
		var st_txt := "SURVIVED (%d%% hull)" % roundi(100.0 * float(s["hull"]) / maxf(1.0, float(s["hull_max"]))) if bool(s["alive"]) else ("WITHDRAWN (%d%% hull)" % roundi(100.0 * float(s["hull"]) / maxf(1.0, float(s["hull_max"]))) if bool(s.get("withdrawn", false)) else "[color=#ff6b5e]LOST[/color]")
		f_lines.append("  • %s — %s%s" % [str(s["name"]), st_txt, kill_tag])
		var cap_d: Dictionary = s.get("captain", {})
		if not cap_d.is_empty():
			var c_cas := str(cap_d.get("casualty", ""))
			if c_cas != "":
				officer_notes.append("  • %s (CO, %s): [color=#ff8a75]%s on the bridge[/color]" % [str(cap_d.get("name", "CO")), str(s["name"]), "Wounded (WIA)" if c_cas == "wia" else c_cas.to_upper()])
			elif kills_s > 0:
				officer_notes.append("  • %s (CO, %s): [color=#ffd657]Cited for %d confirmed kill%s[/color]" % [str(cap_d.get("name", "CO")), str(s["name"]), kills_s, "" if kills_s == 1 else "s"])
		var offs_d: Dictionary = s.get("officers", {})
		for r in ["TAC", "EWO", "ATO", "HELM", "ENG"]:
			if offs_d.has(r) and typeof(offs_d[r]) == TYPE_DICTIONARY:
				var od: Dictionary = offs_d[r]
				var ocas := str(od.get("casualty", ""))
				if ocas != "":
					officer_notes.append("  • %s (%s, %s): [color=#ff8a75]%s[/color]" % [str(od.get("name", r)), r, str(s["name"]), "KIA" if ocas == "kia" else "WIA"])
	var h_surv := 0
	var h_lines := PackedStringArray()
	for e in g.hostiles:
		var is_prize := bool(e.get("captured", false)) and str(e.get("captured_by", "")) == "friendly"
		var kept := (bool(e["alive"]) or bool(e.get("withdrawn", false))) and not is_prize
		if kept:
			h_surv += 1
		var st_e := "[color=#80ff99]CAPTURED PRIZE! (Joins your fleet)[/color]" if is_prize else ("WITHDRAWN" if bool(e.get("withdrawn", false)) else ("SURVIVED" if bool(e["alive"]) else ("STRUCK COLORS" if bool(e.get("struck", false)) else "DESTROYED")))
		h_lines.append("  • %s — %s" % [str(e["name"]), st_e])
	var h_fate := "[color=#66ff99]ENEMY FLEET WIPED OUT (Removed from Star Map)[/color]" if h_surv == 0 else ("Enemy survivors retreating from system." if won else "Enemy holds the system.")
	if not g.active_hostile_admiral.is_empty():
		var ha_name := "%s %s" % [str(g.active_hostile_admiral.get("rank", "Adm.")), str(g.active_hostile_admiral.get("name", "Commander"))]
		officer_notes.append("  • Enemy Commander %s: %s" % [ha_name, "[color=#80ff99]Defeated / Flagship Lost[/color]" if h_surv == 0 else ("[color=#ffd657]Retreating[/color]" if won else "[color=#ff6b5e]Holds the field[/color]")])
	var sat_lost_cnt := int(g.active_strategic_encounter.get("carryover_sat_lost", 0))
	if sat_lost_cnt > 0:
		officer_notes.append("  • Orbital Sensor Net: [color=#ff9e66]%d system recon buoy%s destroyed[/color] (replace via Star System Orrery)" % [sat_lost_cnt, "" if sat_lost_cnt == 1 else "s"])
	_populate_debrief_portraits(won, all_withdrew, h_surv)
	var sections := PackedStringArray([
		"[color=#66e0ff][b]YOUR TASK FORCE[/b][/color]",
		"\n".join(f_lines),
		"",
		"[color=#ff8a75][b]ENEMY FORCES[/b][/color]",
		"\n".join(h_lines),
		"",
		h_fate,
	])
	var aar_bb := str(g.build_tactical_aar_bbcode(won))
	if aar_bb != "":
		sections.append("")
		sections.append(aar_bb)
	if not officer_notes.is_empty():
		sections.append("")
		sections.append("[color=#ffd657][b]COMMAND & OFFICER HONORS / CASUALTIES[/b][/color]")
		sections.append("\n".join(officer_notes))
	g.strategic_result_body.text = "\n".join(sections)
	g.strategic_result_panel.visible = true


func _add_debrief_portrait_card(strip: HBoxContainer, pid: String, fac: String, title_name: String, badge_txt: String, badge_col: Color, border_col: Color, scarred: bool, spotlight: bool, is_wia: bool, dossier: Dictionary) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.custom_minimum_size = Vector2(96.0, 0.0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_child(box)
	var pf := PortraitFrameType.new()
	pf.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pf.configure(pid, fac, title_name, border_col, Vector2(52.0, 65.0), scarred, spotlight, is_wia, title_name)
	pf.set_dossier(dossier)
	box.add_child(pf)
	var n_lbl := Label.new()
	n_lbl.text = title_name
	n_lbl.custom_minimum_size = Vector2(94.0, 0.0)
	n_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n_lbl.clip_text = true
	n_lbl.add_theme_font_size_override("font_size", 10)
	n_lbl.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	box.add_child(n_lbl)
	var b_lbl := Label.new()
	b_lbl.text = badge_txt
	b_lbl.custom_minimum_size = Vector2(94.0, 0.0)
	b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_lbl.clip_text = true
	b_lbl.add_theme_font_size_override("font_size", 9)
	b_lbl.add_theme_color_override("font_color", badge_col)
	box.add_child(b_lbl)


func _populate_debrief_portraits(won: bool, all_withdrew: bool, h_surv: int) -> void:
	if g.strategic_result_portraits == null:
		return
	for ch in g.strategic_result_portraits.get_children():
		g.strategic_result_portraits.remove_child(ch)
		ch.queue_free()
	var cards_added := 0
	var p_fac := str(g.strategic_state.player_faction) if g.strategic_state != null else "manticore"
	# 1. Friendly Task Force Commander (Admiral)
	if not g.active_friendly_admiral.is_empty():
		var fa: Dictionary = g.active_friendly_admiral
		var fa_name := str(fa.get("name", "Admiral"))
		var fa_rank := str(fa.get("rank", "Adm."))
		var fa_pid := str(fa.get("portrait_id", ""))
		if fa_pid == "":
			fa_pid = PortraitLibraryType.assign_officer_portrait_id(p_fac, "ADMIRAL", "", fa_name)
		var fa_badge := "★ VICTORY" if won else ("WITHDRAWN" if all_withdrew else "DEFEAT")
		var fa_bcol := Color(0.45, 1.0, 0.68) if won else (Color(1.0, 0.85, 0.42) if all_withdrew else Color(1.0, 0.45, 0.38))
		var fa_doss := {
			"title": "%s %s" % [fa_rank, fa_name],
			"subtitle": "Task Force Commander",
			"portrait_caption": fa_badge,
			"stats": ["Doctrine / Trait: %s" % str(fa.get("trait_name", fa.get("trait", "Steady")))],
			"show_battle_record": true,
			"battles_total": int(fa.get("battles", (fa.get("battle_record", []) as Array).size())) + 1,
			"battle_record": Array(fa.get("battle_record", [])),
		}
		_add_debrief_portrait_card(g.strategic_result_portraits, fa_pid, p_fac, fa_name, fa_badge, fa_bcol, Color(1.0, 0.86, 0.36), bool(fa.get("scarred", false)), true, false, fa_doss)
		cards_added += 1
	# 2. Standout friendly ship Captains (prioritize kills, WIA/KIA, flagship)
	var cap_cands: Array = []
	for idx in range(g.friendlies.size()):
		var s: Dictionary = g.friendlies[idx]
		var cap: Dictionary = s.get("captain", {})
		if cap.is_empty():
			continue
		var kills_n := int(s.get("kills", 0))
		var cas := str(cap.get("casualty", ""))
		var ship_lost := (not bool(s.get("alive", false))) and (not bool(s.get("withdrawn", false)))
		var score := kills_n * 30 + (25 if cas != "" else 0) + (20 if ship_lost else 0) + (15 if idx == 0 else 0)
		cap_cands.append({"ship": s, "cap": cap, "score": score, "kills": kills_n, "cas": cas, "lost": ship_lost, "flagship": idx == 0})
	cap_cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["score"]) > int(b["score"]))
	var max_caps := 4 if g.active_hostile_admiral.is_empty() else 3
	for ci in range(mini(max_caps, cap_cands.size())):
		if cards_added >= 5:
			break
		var item: Dictionary = cap_cands[ci]
		var s: Dictionary = item["ship"]
		var cap: Dictionary = item["cap"]
		var cname := str(cap.get("name", "Captain"))
		var cfac := str(s.get("faction", p_fac))
		var cpid := str(cap.get("portrait_id", ""))
		if cpid == "":
			cpid = PortraitLibraryType.assign_officer_portrait_id(cfac, "CO", str(cap.get("character_id", "")), cname)
		var kills_n := int(item["kills"])
		var cas := str(item["cas"])
		var lost := bool(item["lost"])
		var b_txt := "KIA · LOST" if lost else ("WIA · SCARRED" if cas == "wia" else ("★ %d KILL%s" % [kills_n, "" if kills_n == 1 else "S"] if kills_n > 0 else ("FLAGSHIP CO" if bool(item["flagship"]) else str(s.get("name", "")))))
		var b_col := Color(1.0, 0.42, 0.36) if (lost or cas != "") else (Color(1.0, 0.86, 0.36) if kills_n > 0 else Color(0.56, 0.88, 1.0))
		var c_doss := {
			"title": "Capt. %s" % cname,
			"subtitle": "CO · %s" % str(s.get("name", "Warship")),
			"portrait_caption": b_txt,
			"stats": ["Personality: %s" % g.OfficerPersonalityType.display_name(str(cap.get("personality", "steady")))],
			"show_battle_record": true,
			"battles_total": int(cap.get("battles", (cap.get("battle_record", []) as Array).size())) + 1,
			"battle_record": Array(cap.get("battle_record", [])),
		}
		_add_debrief_portrait_card(g.strategic_result_portraits, cpid, cfac, cname, b_txt, b_col, b_col, bool(cap.get("scarred", false)) or cas == "wia", bool(cap.get("is_spotlight", false)) or kills_n > 0, cas == "wia" or lost, c_doss)
		cards_added += 1
	# 3. Enemy Commander / Pirate Nemesis
	if not g.active_hostile_admiral.is_empty():
		var ha: Dictionary = g.active_hostile_admiral
		var h_fac := str(g.active_strategic_encounter.get("hostile_faction", "haven"))
		var ha_name := str(ha.get("name", "Enemy Commander"))
		var ha_rank := str(ha.get("rank", "Adm."))
		var ha_pid := str(ha.get("portrait_id", ""))
		if ha_pid == "":
			ha_pid = PortraitLibraryType.assign_officer_portrait_id(h_fac, "ADMIRAL", "", ha_name)
		var h_badge := "DEFEATED" if h_surv == 0 else ("RETREATED" if won else "ENEMY CMD")
		var h_bcol := Color(0.50, 1.0, 0.72) if h_surv == 0 else Color(1.0, 0.45, 0.38)
		var ha_doss := {
			"title": "%s %s" % [ha_rank, ha_name],
			"subtitle": "Opposing Commander (%s)" % h_fac.capitalize(),
			"portrait_caption": h_badge,
			"stats": ["Doctrine: %s" % str(ha.get("trait_name", ha.get("trait", "Command")))],
			"show_battle_record": true,
			"battles_total": int(ha.get("battles", (ha.get("battle_record", []) as Array).size())) + 1,
			"battle_record": Array(ha.get("battle_record", [])),
		}
		_add_debrief_portrait_card(g.strategic_result_portraits, ha_pid, h_fac, ha_name, h_badge, h_bcol, Color(1.0, 0.42, 0.36), bool(ha.get("scarred", false)) or h_surv == 0, true, h_surv == 0, ha_doss)
		cards_added += 1
	g.strategic_result_portraits.visible = cards_added > 0
	g.move_child(g.strategic_result_panel, g.get_child_count() - 1)


func _pack_tactical_ship_status(s: Dictionary) -> Dictionary:
	var hp_pct := 100.0 * float(s["hull"]) / maxf(1.0, float(s["hull_max"]))
	var cap: Dictionary = s.get("captain", {})
	var offs: Dictionary = s.get("officers", {})
	var cas_map := {}
	for r in ["TAC", "EWO", "ATO", "HELM", "ENG"]:
		if offs.has(r) and typeof(offs[r]) == TYPE_DICTIONARY:
			var cs := str((offs[r] as Dictionary).get("casualty", ""))
			if cs != "":
				cas_map[r] = cs
	var crew_g := str((offs.get("CREW", {}) as Dictionary).get("grade", "AVG"))
	var packed := {
		"alive": bool(s["alive"]),
		"withdrawn": bool(s.get("withdrawn", false)),
		"struck": bool(s.get("struck", false)),
		"captured": bool(s.get("captured", false)),
		"captured_by": str(s.get("captured_by", "")),
		"mutiny_state": str(s.get("mutiny_state", "")),
		"mutiny_escaped": bool(s.get("mutiny_escaped", false)),
		"mutiny_retaken": bool(s.get("mutiny_retaken", false)),
		"orig_side": str(s.get("orig_side", str(s.get("side", "friendly")))),
		"hull_pct": hp_pct,
		"mag_pct": 100.0 * float(s["magazine"]) / maxf(1.0, float(s["magazine_max"])),
		"cm_pct": 100.0 * float(s["cm_magazine"]) / maxf(1.0, float(s["cm_magazine_max"])),
		"pods_left": int(s.get("pods_left", 0)),
		"pods_max": int(s.get("pods_max", 0)),
		"missile_stocks": g.MissileTypesType.ensure_ship_stocks(s).duplicate(true),
		"crew_pct": clampf(40.0 + hp_pct * 0.6, 20.0, 100.0),
		"crew_grade": crew_g,
		"captain_casualty": str(cap.get("casualty", "")),
		"officer_casualties": cas_map,
	}
	if g.lac_ops != null and bool(s.get("clac_carrier", false)):
		packed["lac_wings"] = g.lac_ops.build_post_battle_wings(s)
	return packed


func _finish_strategic_battle() -> void:
	if g.active_strategic_encounter.is_empty():
		return
	if g.tactical_audio != null:
		g.tactical_audio.stop_all()
	if g.boarding_ops != null:
		g.boarding_ops._secure_boardings()
	var f_stat := {}
	for s in g.friendlies:
		var uid := str(s.get("strategic_uid", ""))
		if uid != "":
			f_stat[uid] = _pack_tactical_ship_status(s)
	var h_stat := {}
	for e in g.hostiles:
		var uid := str(e.get("strategic_uid", ""))
		if uid != "":
			if str(e.get("orig_side", "")) == "friendly":
				f_stat[uid] = _pack_tactical_ship_status(e)
			else:
				h_stat[uid] = _pack_tactical_ship_status(e)
	var won: bool = _is_battle_victory()
	var rem_mfs_out: Array = []
	var pf_id_mf: String = str(g.strategic_state.player_faction)
	var hf_id_mf: String = str(g.active_strategic_encounter.get("hostile_faction", "pirates"))
	for mf_i in (g.minefields as Array):
		var mfd: Dictionary = mf_i as Dictionary
		if int(mfd.get("pods", 0)) <= 0:
			continue
		var mf_pos: Vector2 = Vector2(mfd.get("pos", Vector2.ZERO))
		rem_mfs_out.append({
			"id": str(mfd.get("id", "M1")),
			"faction": pf_id_mf if str(mfd.get("side", "")) == "friendly" else hf_id_mf,
			"pos_x": mf_pos.x,
			"pos_y": mf_pos.y,
			"pods": int(mfd.get("pods", 1)),
			"layer_name": str(mfd.get("layer_name", "Minefield")),
		})
	var summary = g.strategic_state.apply_tactical_result(g.active_strategic_encounter, {
		"outcome": "won" if won else "lost",
		"friendly_status": f_stat,
		"hostile_status": h_stat,
		"system_sats_lost": int(g.active_strategic_encounter.get("carryover_sat_lost", 0)),
		"remaining_minefields": rem_mfs_out,
		"fort_outcomes": g.scenario_rt.fort_battle_outcomes() if g.scenario_rt != null else [],
		"aar_summary": BattleAarType.build_chronicle_payload(g, won),
	})
	g.active_strategic_encounter.clear()
	if g.vector_vfx != null:
		g.vector_vfx.trim_battle_pools(4)
	ShipSpriteLibraryType.trim_roll3d_cache()
	if g.strategic_result_panel != null:
		g.strategic_result_panel.visible = false
	if g.strategic_return_btn != null:
		g.strategic_return_btn.visible = false
	g.strategic_ui.visible = true
	g.strategic_ui.sim_paused = true
	g.strategic_ui._show_toast(summary)
	g.strategic_ui._refresh_all()
	g.strategic_ui.queue_redraw()
	g.move_child(g.strategic_ui, g.get_child_count() - 1)
	if g.has_method("play_mode_transition"):
		g.play_mode_transition("STRATEGIC COMMAND", "GALACTIC STAR CHART", Color(0.32, 0.88, 1.0))


func _start_scenario_battle(sc: Dictionary) -> void:
	g.selected_scenario = sc.duplicate(true)
	g.deploy["stakes"] = str(g.selected_scenario.get("stakes", "ordinary"))
	var sf = g.deployment_ops._resolve_fleet_list(g.selected_scenario.get("friendly_fleet", []))
	var sh = g.deployment_ops._resolve_fleet_list(g.selected_scenario.get("hostile_fleet", []))
	if not sf.is_empty():
		g.deploy["friendly"] = sf
	if not sh.is_empty():
		g.deploy["hostile"] = sh
	g.gravitic_pulse_override = bool(g.selected_scenario.get("gravitic_pulse", false))
	if g.gravitic_pulse_check != null:
		g.gravitic_pulse_check.button_pressed = g.gravitic_pulse_override
	g._new_game()
	var sc_sats: Array = g.selected_scenario.get("starting_satellites", []) as Array
	if not sc_sats.is_empty():
		var spawned_sats: int = g.sensor_assets_ops.spawn_system_satellites(sc_sats)
		if spawned_sats > 0 and g.gravitic_pulse_override:
			g._log("[color=#66ffe6]GRAVITIC PULSE NETWORK ONLINE: %d pre-deployed sensor buoys active (0.0 s FTL pulse & telemetry lag).[/color]" % spawned_sats)
	g._begin_placement()
	g._start_showcase_if_applicable(sc)


# Build 101: hyper-translate a scenario reinforcement wave onto the map mid-battle!
func _spawn_scenario_reinforcement(wave: Dictionary) -> void:
	var side_s := str(wave.get("side", "hostile"))
	var origin := Vector2(wave.get("pos", Vector2(180.0, -80.0)))
	var paths: Array = Array(wave.get("ships", [])).duplicate()
	if paths.is_empty():
		# Default reinforcement wing: 2 ships matching this side's existing fleet classes.
		var src_list: Array = g.deploy.get(side_s, [])
		if not src_list.is_empty():
			paths.append(str(src_list[mini(1, src_list.size() - 1)]))
			paths.append(str(src_list[src_list.size() - 1]))
		elif not g.ship_catalog.is_empty():
			paths.append(str(g.ship_catalog[0]["path"]))
	if paths.is_empty():
		return
	var enemies_c = g._centroid(g.friendlies if side_s == "hostile" else g.hostiles)
	var face = (enemies_c - origin).angle()
	var spawned_names := PackedStringArray()
	var spawned_ships: Array = []
	for i in range(paths.size()):
		var off := (float(i) - float(paths.size() - 1) / 2.0) * 10.0
		var pos = origin + Vector2(0.0, off).rotated(face)
		var s = g._make_ship(g.deployment_ops._resolve_ship_path(str(paths[i])), pos, face)
		s["side"] = side_s
		s["slot"] = g.fleet.size()
		g._roll_grades(s, {})
		s["alert"] = "action"
		s["stamina"] = 100.0
		s["ping_queued"] = false
		s["last_ping_t"] = -1000.0
		s["probes_left"] = g.PROBES_PER_SHIP
		s["probe_queued"] = false
		s["fire_queued"] = false
		s["fire_target_id"] = ""
		s["sats_left"] = 0
		s["sat_queued"] = false
		s["mines_left"] = 0
		s["mine_queued"] = false
		s["marines_aboard"] = int(s["data"].get("crew", {}).get("marines", 0))
		s["craft_left"] = g.BoardingType.craft_for(int(s["marines_aboard"]))
		s["defenders_left"] = -1.0
		s["board_queued"] = false
		s["board_target_id"] = ""
		s["captured"] = false
		g.SilentRunningType.reset(s)
		g.StealthType.reset(s)
		# Build 411 (Packet 12): Hyper-arriving reinforcements suffer 10 s Translation Shock (sidewalls down, degraded sensors).
		s["sidewalls_down"] = true
		s["translation_shock_until"] = float(g.game_time) + 10.0
		var wave_fac: String = "haven"
		if side_s == "friendly":
			wave_fac = str(g.strategic_state.player_faction) if g.strategic_state != null else "manticore"
		elif not (g.active_strategic_encounter as Dictionary).is_empty():
			wave_fac = str((g.active_strategic_encounter as Dictionary).get("hostile_faction", (g.active_strategic_encounter as Dictionary).get("enemy_faction", "haven")))
		s["captain"] = {"name": g.CampaignStateType.random_name(wave_fac), "personality": g.OfficerPersonalityType.pick(g.damage_rng.randi_range(1, g.OfficerPersonalityType.total_weight())), "known": side_s == "friendly", "casualty": ""}
		var r_offs := {}
		for role in g.GRADE_ROLES:
			var rg = g._grade(s, role)
			var ro = g.CampaignStateType.new_officer(rg, wave_fac)
			ro["casualty"] = ""
			if role != "CREW":
				ro["traits"] = g.OfficerTraitsType.roll_starting_traits(role, rg, g.damage_rng)
			r_offs[role] = ro
		s["officers"] = r_offs
		s["traits"] = []
		g.fleet.append(s)
		if side_s == "friendly":
			g.friendlies.append(s)
		else:
			g.hostiles.append(s)
		g.deployment_ops._make_names_unique()
		g.ship_index[str(s["id"])] = s
		g.trails[str(s["id"])] = []
		spawned_ships.append(s)
		spawned_names.append(str(s["name"]))
	g._prewarm_fleet_3d_models(spawned_ships)
	if g.sim_store != null:
		g.sim_store.sync_ship_registry(g.fleet, Callable(g, "_ship_tons"))
	g._record_event("reinforcement_arrival", {"wave": str(wave.get("name", "")), "side": side_s, "count": spawned_names.size()})
	var col_tag := "#80f0ff" if side_s == "friendly" else "#ff8060"
	g._log("[color=%s]HYPER TRANSLATION! %s (%s) arrives: %s — Translation Shock (10s: sidewalls down, degraded sensors).[/color]" % [col_tag, str(wave.get("name", "Reinforcements")), side_s.to_upper(), ", ".join(spawned_names)])
	g._update_status()
	g.queue_redraw()


func _on_deploy_confirmed() -> void:
	var ours = g.deployment_ops._deploy_choice("friendly")
	var theirs = g.deployment_ops._deploy_choice("hostile")
	if ours.is_empty() or theirs.is_empty():
		return
	g.deploy["friendly"] = ours
	g.deploy["hostile"] = theirs
	g.deploy["range"] = float(g.deploy_range_spin.value)
	g.deploy["formation"] = str(g.FORMATION_TYPES[maxi(0, g.deploy_formation_option.selected)][0])
	g.deploy["formation_spacing"] = float(g.deploy_formation_spacing.value)
	g.deploy["stakes"] = "must_hold" if (g.deploy_stakes_option != null and g.deploy_stakes_option.selected == 1) else "ordinary"
	if g.selected_scenario.is_empty():
		g.deployment_ops._remember_deploy()
	g.deploy_popup.hide()
	g.gravitic_pulse_override = bool(g.selected_scenario.get("gravitic_pulse", false))
	if g.gravitic_pulse_check != null:
		g.gravitic_pulse_check.button_pressed = g.gravitic_pulse_override
	g._new_game()
	var sc_sats: Array = g.selected_scenario.get("starting_satellites", []) as Array
	if not sc_sats.is_empty():
		var spawned_sats: int = g.sensor_assets_ops.spawn_system_satellites(sc_sats)
		if spawned_sats > 0 and g.gravitic_pulse_override:
			g._log("[color=#66ffe6]GRAVITIC PULSE NETWORK ONLINE: %d pre-deployed sensor buoys active (0.0 s FTL pulse & telemetry lag).[/color]" % spawned_sats)
	g._begin_placement()
	g._start_showcase_if_applicable(g.selected_scenario)
	g._log("[color=green]Deployed %s against %d enemy ship%s at %d hexes.[/color]" % [g._ship_names(g.friendlies), g.hostiles.size(), "" if g.hostiles.size() == 1 else "s", int(g.start_range)])


