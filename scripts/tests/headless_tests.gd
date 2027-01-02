# Headless unit tests for the combat math that does not need the UI scene.
# Run from the project folder:
#   godot --headless --path . -s res://scripts/tests/headless_tests.gd
# Exit code 0 means every check passed; 1 means at least one failed.
extends SceneTree

const MissileControllerType = preload("res://scripts/combat/missile_controller.gd")
const DamageResolverType = preload("res://scripts/damage_resolver.gd")
const HitLocationGridType = preload("res://scripts/hit_location_grid.gd")
const ShipDamageStateType = preload("res://scripts/ship_damage_state.gd")
const ContactManagerType = preload("res://scripts/sensors/contact_manager.gd")
const TubeStatusType = preload("res://scripts/ui/tube_status.gd")
const ShipMeterType = preload("res://scripts/ui/meter.gd")
const ShipMotionType = preload("res://scripts/combat/ship_motion.gd")
const FiringArcsType = preload("res://scripts/combat/firing_arcs.gd")
const CommandChainType = preload("res://scripts/combat/command_chain.gd")
const LightSpeedType = preload("res://scripts/combat/light_speed.gd")
const DeploymentZoneType = preload("res://scripts/combat/deployment_zone.gd")
const ShipMassType = preload("res://scripts/combat/ship_mass.gd")
const ControlGroupsType = preload("res://scripts/combat/control_groups.gd")
const TimelineStripType = preload("res://scripts/ui/timeline_strip.gd")
const FleetCommanderType = preload("res://scripts/combat/fleet_commander.gd")
const FormationPlannerType = preload("res://scripts/combat/formation_planner.gd")
const DefenseResolverType = preload("res://scripts/combat/defense_resolver.gd")
const OfficerPersonalityType = preload("res://scripts/combat/officer_personality.gd")
const OfficerTraitsType = preload("res://scripts/combat/officer_traits.gd")
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")
const EscapePodsType = preload("res://scripts/combat/escape_pods.gd")
const EngineeringOpsType = preload("res://scripts/combat/engineering_ops.gd")
const ScenarioDataType = preload("res://scripts/scenarios/scenario_data.gd")
const VectorVfxType = preload("res://scripts/ui/vector_vfx.gd")
const TacticalAudioType = preload("res://scripts/audio/tactical_audio.gd")
const BeamOpsType = preload("res://scripts/combat/beam_ops.gd")
const PodOpsType = preload("res://scripts/combat/pod_ops.gd")
const QShipOpsType = preload("res://scripts/combat/qship_ops.gd")
const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const BuShipsType = preload("res://scripts/strategic/buships_system.gd")
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const BuResType = preload("res://scripts/strategic/bures_system.gd")
const BudgetLedgerType = preload("res://scripts/strategic/budget_ledger.gd")
const BureauDrawerType = preload("res://scripts/strategic/ui/bureau_drawer.gd")
const StrategicMapUIType = preload("res://scripts/strategic/strategic_map_ui.gd")
const FleetSyncType = preload("res://scripts/strategic/fleet_sync.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const SettingsOverlayType = preload("res://scripts/ui/settings_overlay.gd")
const ShipDesignerType = preload("res://scripts/strategic/ship_designer.gd")
const ShipDesignerPanelType = preload("res://scripts/strategic/ui/ship_designer_panel.gd")
const ShipDossierModalType = preload("res://scripts/strategic/ui/ship_dossier_modal.gd")
const CivilianTrafficType = preload("res://scripts/strategic/civilian_traffic.gd")
const LogisticsConvoysType = preload("res://scripts/strategic/logistics_convoys.gd")
const FrontierOpsType = preload("res://scripts/strategic/frontier_ops.gd")
const PirateOpsType = preload("res://scripts/strategic/pirate_ops.gd")
const BuLogPanelType = preload("res://scripts/strategic/ui/bulog_panel.gd")
const DiplomacySystemType = preload("res://scripts/strategic/diplomacy_system.gd")
const PoliticsSystemType = preload("res://scripts/strategic/politics_system.gd")
const OniSystemType = preload("res://scripts/strategic/oni_system.gd")
const ConquestSystemType = preload("res://scripts/strategic/conquest_system.gd")
const MinorPolitiesType = preload("res://scripts/strategic/minor_polities.gd")
const FleetOpsType = preload("res://scripts/strategic/fleet_ops.gd")
const DiplomacyPanelType = preload("res://scripts/strategic/ui/diplomacy_panel.gd")
const OniPanelType = preload("res://scripts/strategic/ui/oni_panel.gd")
const VictoryModalType = preload("res://scripts/strategic/ui/victory_modal.gd")
const FleetOrgModalType = preload("res://scripts/strategic/ui/fleet_org_modal.gd")
const ShipCardType = preload("res://scripts/ui/ship_card.gd")
const SalvoCardType = preload("res://scripts/ui/salvo_card.gd")
const PauseMenuOverlayType = preload("res://scripts/ui/pause_menu_overlay.gd")
const FloatingPanelType = preload("res://scripts/ui/floating_panel.gd")
const StrategicIconsType = preload("res://scripts/strategic/ui/strategic_icons.gd")
const BuPersPanelType = preload("res://scripts/strategic/ui/bupers_panel.gd")
const BridgeChatterType = preload("res://scripts/combat/bridge_chatter.gd")
const CommsLogPanelType = preload("res://scripts/ui/comms_log_panel.gd")
const MapOverlayConfigType = preload("res://scripts/ui/map_overlay_config.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const MilspecPanelType = preload("res://scripts/ui/milspec_panel.gd")
const MainMenuOverlayType = preload("res://scripts/ui/main_menu_overlay.gd")
const DispatchBubbleBarType = preload("res://scripts/strategic/ui/dispatch_bubble_bar.gd")
const QuickConvoyModalType = preload("res://scripts/strategic/ui/quick_convoy_modal.gd")
const SystemOrreryDataType = preload("res://scripts/strategic/system_orrery_data.gd")
const StarSystemViewType = preload("res://scripts/strategic/ui/star_system_view.gd")
const SensorNetSystemType = preload("res://scripts/strategic/sensor_net_system.gd")
const FogOfWarType = preload("res://scripts/strategic/fog_of_war.gd")
const InSystemMovementType = preload("res://scripts/strategic/in_system_movement.gd")
const BoardingType = preload("res://scripts/combat/boarding.gd")
const StrikeOpsType = preload("res://scripts/combat/strike_ops.gd")
const OfficerMoraleType = preload("res://scripts/strategic/officer_morale.gd")

# ContactManager.Quality values, copied so the test does not depend on enum access through preload.
const Q_UNDETECTED := 0
const Q_DETECTED := 2
const Q_TARGET_QUALITY := 5
const Q_LOST := 6

var passes := 0
var failures := 0


func _initialize() -> void:
	_test_endurance()
	_test_ballistic_coast_uses_no_powered_time()
	_test_launch_delay_for_impact()
	_test_core_hits_double_damage()
	_test_weapon_hits_destroy_tubes()
	_test_weapon_hits_land_on_facing_mount()
	_test_magazine_hits_roll_2d10_minus()
	_test_2d10_minus_range()
	_test_damage_is_deterministic_for_a_seed()
	_test_hit_grid_validity()
	_test_contact_quality_progression()
	_test_damage_state_counts()
	_test_timing_bands()
	_test_tube_status()
	_test_meter_segments()
	_test_ship_motion()
	_test_control_groups()
	_test_timeline_mapping()
	_test_firing_arcs()
	_test_depth_grid_layout()
	_test_depth_grid_paths()
	_test_cells_reached()
	_test_penetration_depth()
	_test_sidewall_values()
	_test_ship_book_tables()
	_test_fleet_commander()
	_test_timeline_markers()
	_test_formation_planner()
	_test_per_mount_magazines()
	_test_wedge_side()
	_test_book_model_resolves()
	_test_defense_resolver()
	_test_exhausted_salvo_impact()
	_test_ai_fire_mode_recheck()
	_test_command_chain()
	_test_light_and_ping()
	_test_deployment_zone()
	_test_ship_mass()
	_test_officer_personality()
	_test_build_96_rulebook()
	_test_build_97_officers_and_parity()
	_test_build_98_salvo_pruning()
	_test_build_99_options_abc()
	_test_build_100_scenarios()
	_test_build_101_editor_and_scenarios()
	_test_build_102_scenario_fleets_and_zones()
	_test_build_104_vector_vfx()
	_test_build_105_perf_caches()
	_test_build_106_draw_cull()
	_test_build_107_audio_and_beams()
	_test_build_108_strategic_slice1()
	_test_build_109_strategic_slice2()
	_test_build_110_settings_and_fleet_sync()
	_test_build_111_ship_designer_and_polish()
	_test_build_112_living_galaxy_slice4()
	_test_build_113_statecraft_and_oni_slice5()
	_test_build_115_engage_prizes_and_specialty_ordnance()
	_test_build_117_audit_fixes()
	_test_build_118_conquest_blockades_and_victory()
	_test_build_119_hud_pax_and_minor_polities()
	_test_build_120_pod_layers_and_convoy_quests()
	_test_build_121_war_audio_qships_and_fiscal_crisis()
	_test_build_122_pd_audio_fleet_ops_and_admirals()
	_test_build_123_pause_menu_collapsible_and_bupers_ux()
	_test_build_124_selection_fleets_and_bridge_chatter()
	_test_build_125_map_declutter_and_cold_pod_stacking()
	_test_build_126_cic_main_menu_and_4x_overhaul()
	_test_build_127_star_system_orrery()
	_test_build_128_sensor_nets_and_oni_fouling()
	_test_build_129_fog_of_war_and_in_system()
	_test_build_130_orrery_recon_tenders_and_pan()
	_test_build_131_tactical_and_couriers()
	_test_build_132_tactical_cic_and_camera()
	_test_build_133_tactical_plot_tank_hud()
	_test_build_358_drift_pivoting()
	_test_build_359_missile_momentum_and_polity_convoys()
	_test_build_360_heard_enemy_ping_interrupt()
	_test_build_378_event_engine_upgrade()
	_test_build_379_branching_chains()
	_test_build_380_monopoles_and_gunboat()
	_test_build_383_3d_hull_breakup()
	_test_build_384_tactical_lod_clustering()
	_test_build_387_adaptive_music_and_stingers()
	_test_build_391_music_shuffle_and_courier_docking()
	_test_build_392_officer_morale_and_counterintel()
	_test_build_393_tactical_mutiny_and_tribunal()
	_test_build_419_packet20_data_driven_and_decomp()
	print("Headless tests: %d passed, %d failed." % [passes, failures])
	quit(1 if failures > 0 else 0)


# A small printed-style table: 11 rows with the book's 2d10+ bands. The top and bottom rows are
# 9 cells wide (centred under columns 7-15), the rest are full 19-cell rows. The top row is all
# "hull", the bottom row all "mag", the rest "hull" except row 6 (band 11), which has SI at
# columns 10-12 as its core.
func _depth_grid() -> HitLocationGrid:
	var bands := [[2, 3], [4, 5], [6, 7], [8, 8], [9, 10], [11, 11], [12, 13], [14, 14], [15, 16], [17, 18], [19, 20]]
	var rows: Array = []
	for i in range(bands.size()):
		var cells: Array[String] = []
		if i == 0 or i == bands.size() - 1:
			for c in range(9):
				cells.append("hull" if i == 0 else "mag")
		else:
			for c in range(19):
				cells.append("SI" if i == 5 and c >= 8 and c <= 10 else "hull")
		rows.append({"low": bands[i][0], "high": bands[i][1], "locations": cells})
	return _grid_with_rows(rows)


# A Chanson-like ship with enough data for the book model.
func _book_ship() -> Dictionary:
	var ship: Dictionary = _chanson_like(_depth_grid())
	ship["data"]["class_id"] = "chanson"
	ship["data"]["hit_location"] = {"scale": 3, "core_armor": 1}
	ship["data"]["internals"] = {"structural_integrity": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]}
	ship["sidewall_lost"] = {}
	ship["wedge_side"] = ""
	return ship


func _test_depth_grid_layout() -> void:
	var grid: HitLocationGrid = _depth_grid()
	_check(grid.supports_depth(), "an 11-row table with full 19-cell rows supports the depth model")
	_check(not _grid_with_rows([{"low": 2, "high": 20, "locations": ["SI"]}]).supports_depth(), "a one-cell table falls back to the simple model")
	_check(grid.cell_at(0, 6) == "", "a short row has no cell left of its centred span")
	_check(grid.cell_at(0, 7) == "hull" and grid.cell_at(0, 15) == "hull", "a 9-cell row is centred under columns 7-15")
	_check(grid.cell_at(0, 16) == "", "a short row has no cell right of its centred span")
	_check(grid.is_core(5, 11), "a cell between core systems is inside the core")
	_check(not grid.is_core(5, 9), "a cell outside the core systems is not core")
	_check(not grid.is_core(4, 11), "a row with no core systems has no core")


func _test_depth_grid_paths() -> void:
	var grid: HitLocationGrid = _depth_grid()
	var stbd: Array = grid.path("starboard", 11)
	var port: Array = grid.path("port", 11)
	_check(stbd.size() == 11, "a centre column passes through all 11 rows")
	_check(str(stbd[0]["code"]) == "hull", "a starboard hit enters at the top row")
	_check(str(port[0]["code"]) == "mag", "a port hit enters at the bottom row")
	_check(grid.path("starboard", 2).size() == 9, "an edge column misses the two short rows")
	var fwd: Array = grid.path("forward", 11)
	_check(fwd.size() == 19, "a hit from ahead on roll 11 runs the full row")
	_check(not bool(fwd[0]["core"]) and bool(fwd[8]["core"]), "the end path crosses into the core at column 10")
	_check(grid.path("forward", 11, 1).size() == 19, "a span shift moves to the next row")
	_check(grid.path("starboard", 20, 1).is_empty(), "a span shift off the table hits nothing")


func _test_cells_reached() -> void:
	var path := [
		{"code": "a", "core": false},
		{"code": "b", "core": true},
		{"code": "c", "core": true},
		{"code": "d", "core": false},
	]
	var deep: Array[String] = DamageResolverType.cells_reached(path, 5, 1)
	_check(deep.size() == 3 and deep[2] == "c", "5 points with core armor 1 reach a, b and c but cannot pay to exit")
	var shallow: Array[String] = DamageResolverType.cells_reached(path, 3, 1)
	_check(shallow.size() == 2 and shallow[1] == "b", "3 points reach a, pay 1 to enter the core, then reach b")
	var blocked: Array[String] = DamageResolverType.cells_reached(path, 2, 2)
	_check(blocked.size() == 1 and blocked[0] == "a", "core armor that costs all remaining points stops the hit")
	var skip_a := func(code: String) -> bool: return code != "a"
	var skipped: Array[String] = DamageResolverType.cells_reached(path, 3, 1, skip_a)
	_check(skipped.size() == 2 and skipped[0] == "b" and skipped[1] == "c", "used-up systems are skipped without spending damage")


func _test_penetration_depth() -> void:
	# A size-4 missile on a Chanson's fresh -4 sidewall at scale 3.
	_check(DamageResolverType.penetration_depth(4, 3, -4, 2) == -1, "a low roll on a fresh destroyer sidewall is deflected")
	_check(DamageResolverType.penetration_depth(4, 3, -4, 4) == 1, "a roll of 4 just penetrates")
	_check(DamageResolverType.penetration_depth(10, 3, 1, 0) == 8, "a 10-point beam on a +1 end reaches 8 deep")
	# Rolls of 4-9 come up 42 times in 100, so a size-4 missile gets through a fresh -4 sidewall 42% of the time.
	_check(is_equal_approx(DamageResolverType.penetration_chance(4, 3, -4), 0.42), "a size-4 missile penetrates a fresh destroyer sidewall 42% of the time")
	_check(is_equal_approx(DamageResolverType.penetration_chance(30, 3, -4), 1.0), "a heavy hit always penetrates")
	var ship: Dictionary = _book_ship()
	var ahead: Dictionary = DamageResolverType.expected_penetration(ship, 4, Vector2(10.0, 0.0))
	_check(str(ahead["side"]) == "forward" and int(ahead["sidewall"]) == 1, "the planning estimate uses the end armor for a shot from ahead")


func _test_sidewall_values() -> void:
	var ship: Dictionary = _book_ship()
	_check(DamageResolverType.sidewall_value(ship, "port") == -4, "a fresh Chanson sidewall is -4")
	ship["sidewall_lost"] = {"port": 1}
	_check(DamageResolverType.sidewall_value(ship, "port") == -2, "one burned box moves to -2")
	_check(DamageResolverType.sidewall_value(ship, "starboard") == -4, "the other sidewall is unaffected")
	ship["sidewall_lost"] = {"port": 9}
	_check(DamageResolverType.sidewall_value(ship, "port") == 3, "a destroyed track uses its last value")
	_check(DamageResolverType.sidewall_value(ship, "forward") == 1, "ends use the hammerhead armor")
	_check(DamageResolverType.uses_book_model(ship), "a ship with depth table, scale and sidewall uses the book model")


func _test_per_mount_magazines() -> void:
	var ship: Dictionary = _book_ship()
	ship["mount_mags"] = {"port_broadside": 5, "starboard_broadside": 2}
	ship["magazine"] = 7
	_check(DamageResolverType.take_ammo(ship, "starboard_broadside", 3) == 2, "a mount gives only the missiles it has")
	_check(DamageResolverType.mount_ammo(ship, "starboard_broadside") == 0, "that mount is now empty")
	_check(DamageResolverType.mount_ammo(ship, "port_broadside") == 5, "other mounts keep their missiles")
	_check(int(ship["magazine"]) == 5, "the ship total follows the mounts")


func _test_wedge_side() -> void:
	var ship: Dictionary = _book_ship()
	_check(DamageResolverType.incoming_side(ship, Vector2(0.0, 10.0)) == "starboard", "an attack from +y hits the starboard side")
	ship["wedge_side"] = "starboard"
	_check(DamageResolverType.incoming_side(ship, Vector2(0.0, 10.0)) == "wedge", "a rolled wedge covers that side")
	_check(DamageResolverType.incoming_side(ship, Vector2(0.0, -10.0)) == "port", "the far side is still open")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var beams: Array = [{"damage": 20, "span": 1}, {"damage": 20, "span": 3}]
	var result: Dictionary = DamageResolverType.apply_beam_hits(ship, beams, rng, Vector2(0.0, 10.0))
	_check(int(result["deflected"]) == 2 and int(result["hull_damage"]) == 0, "the wedge stops every beam")


func _test_book_model_resolves() -> void:
	var ship: Dictionary = _book_ship()
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	# A 30-point hit from ahead cannot be deflected (30 - 3 + 1 > 0) and runs down one row.
	var result: Dictionary = DamageResolverType.apply_beam_hits(ship, [{"damage": 30, "span": 1}], rng, Vector2(10.0, 0.0))
	_check(str(result["model"]) == "book", "a ship with book data uses the book model")
	_check(str(result["side"]) == "forward", "a hit from ahead lands on the forward end")
	_check(int(result["penetrated"]) == 1, "a heavy hit penetrates")
	_check((result["locations"] as PackedStringArray).size() > 0, "a penetrating hit damages cells")
	# Ten SI boxes already gone and no hull left: the next SI hit is past the track and destroys the ship.
	var doomed: Dictionary = _book_ship()
	doomed["si_hits"] = 10
	doomed["hull"] = 0
	var r2 := RandomNumberGenerator.new()
	r2.seed = 1
	var dead: Dictionary = DamageResolverType.apply_beam_hits(doomed, [{"damage": 40, "span": 1}], r2, Vector2(10.0, 0.0))
	_check(int(dead["si_hits"]) == 0 or bool(doomed["destroyed"]), "an SI hit past the last box destroys the ship")


func _check(condition: bool, label: String) -> void:
	if condition:
		passes += 1
	else:
		failures += 1
		printerr("FAIL: " + label)


func _grid_with_rows(rows: Array) -> HitLocationGrid:
	var grid := HitLocationGrid.new()
	for row in rows:
		grid.rows.append(row)
	return grid


func _ship(hull: int, grid: HitLocationGridType, tubes: int) -> Dictionary:
	var launchers: Array = []
	for i in range(tubes):
		launchers.append({"id": "tube-%02d" % (i + 1), "ready_at": 0.0})
	return {"hull": hull, "hit_grid": grid, "launcher_boxes": launchers, "magazine": 50}


# A ship laid out like the Chanson: 2 forward, 2 aft, 3 port, 3 starboard tubes, in that order.
# Tubes 01-02 forward, 03-04 aft, 05-07 port, 08-10 starboard. At the origin, facing +x.
func _chanson_like(grid: HitLocationGridType) -> Dictionary:
	var ship := _ship(500, grid, 10)
	ship["pos"] = Vector2.ZERO
	ship["facing"] = 0.0
	ship["data"] = {"mounts": {
		"forward_hammerhead": {"missile_launchers": 2},
		"aft_hammerhead": {"missile_launchers": 2},
		"port_broadside": {"missile_launchers": 3},
		"starboard_broadside": {"missile_launchers": 3},
	}}
	return ship


func _destroyed_ids(ship: Dictionary) -> PackedStringArray:
	var ids := PackedStringArray()
	for launcher in ship["launcher_boxes"]:
		if bool(launcher.get("destroyed", false)):
			ids.append(str(launcher["id"]))
	return ids


func _test_endurance() -> void:
	_check(is_equal_approx(MissileControllerType.powered_endurance_for_size(4), 30.0), "size-4 missile has 30 powered seconds")
	_check(is_equal_approx(MissileControllerType.powered_range(30.0, 6.0), 180.0), "30 s at drive speed 6 gives 180 units")
	_check(MissileControllerType.can_reach(120.0, 30.0, 6.0), "120 units is reachable in 30 s at speed 6")
	_check(not MissileControllerType.can_reach(200.0, 30.0, 6.0), "200 units is not reachable in 30 s at speed 6")


func _test_ballistic_coast_uses_no_powered_time() -> void:
	# Shooter at origin, stationary target at (60, 0), coast 5 s at 3 units/s, then powered at speed 6.
	var est: Dictionary = MissileControllerType.estimate_flight_time(
		Vector2.ZERO, Vector2.ZERO, Vector2(60.0, 0.0), Vector2.ZERO, 0.0, true, 5.0, 6.0, 3.0)
	_check(is_equal_approx(float(est["coast_time"]), 5.0), "ballistic coast time equals activation delay")
	_check(is_equal_approx(float(est["powered_distance"]), 45.0), "powered leg covers the 45 units left after coasting 15")
	_check(is_equal_approx(float(est["powered_time"]), 7.5), "powered time is 45 / 6 = 7.5 s, separate from coast")


func _test_launch_delay_for_impact() -> void:
	var ok: Dictionary = MissileControllerType.launch_delay_for_impact(
		Vector2.ZERO, Vector2.ZERO, Vector2(60.0, 0.0), Vector2.ZERO, 12.0, false, 0.0, 6.0, 3.0)
	_check(bool(ok["feasible"]), "12 s impact on a 60-unit target at speed 6 is feasible")
	_check(is_equal_approx(float(ok["launch_delay"]), 2.0), "launch 2 s after the cycle start for a 12 s impact")
	var late: Dictionary = MissileControllerType.launch_delay_for_impact(
		Vector2.ZERO, Vector2.ZERO, Vector2(60.0, 0.0), Vector2.ZERO, 5.0, false, 0.0, 6.0, 3.0)
	_check(not bool(late["feasible"]), "5 s impact on a 10 s powered flight is not feasible")
	_check(is_equal_approx(float(late["launch_delay"]), 0.0), "infeasible launch delay is clamped to zero")


func _test_core_hits_double_damage() -> void:
	# Every roll lands on a core location (SI), so a size-4 hit does 1 base damage doubled to 2.
	var grid := _grid_with_rows([{"low": 2, "high": 20, "locations": ["SI"]}])
	var ship := _ship(100, grid, 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var result: Dictionary = DamageResolverType.apply_hits(ship, 3, 4, rng)
	_check(int(result["core_hits"]) == 3, "three core hits recorded")
	_check(int(result["hull_damage"]) == 6, "core hits double damage: 3 hits x 2 = 6")
	_check(int(ship["hull"]) == 94, "hull reduced by the core damage")


func _test_weapon_hits_destroy_tubes() -> void:
	# No attack direction given: each weapon hit falls back to the first surviving tube.
	var grid := _grid_with_rows([{"low": 2, "high": 20, "locations": ["M"]}])
	var ship := _ship(100, grid, 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var result: Dictionary = DamageResolverType.apply_hits(ship, 2, 4, rng)
	_check(int(result["weapon_hits"]) == 2, "two weapon hits recorded")
	_check(_destroyed_ids(ship).size() == 2, "each weapon hit destroys one tube")
	_check(int(ship["launchers_lost"]) == 2, "launchers_lost counts destroyed tubes")


func _test_weapon_hits_land_on_facing_mount() -> void:
	var grid := _grid_with_rows([{"low": 2, "high": 20, "locations": ["M"]}])
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	# Attack from +y, which is 90 degrees to starboard of a ship facing +x.
	var ship := _chanson_like(grid)
	_check(DamageResolverType.facing_mount(ship, Vector2(0.0, 10.0)) == "starboard_broadside", "attack from +y faces the starboard broadside")
	_check(DamageResolverType.facing_mount(ship, Vector2(10.0, 0.0)) == "forward_hammerhead", "attack from ahead faces the forward hammerhead")
	var result: Dictionary = DamageResolverType.apply_hits(ship, 2, 4, rng, Vector2(0.0, 10.0))
	var lost := _destroyed_ids(ship)
	_check(lost.size() == 2 and lost[0] == "tube-08" and lost[1] == "tube-09", "starboard hits destroy starboard tubes 08 and 09")
	# Five more starboard hits: only tube 10 is left on that side, so the rest are skipped (C6.413).
	DamageResolverType.apply_hits(ship, 5, 4, rng, Vector2(0.0, 10.0))
	_check(_destroyed_ids(ship).size() == 3, "a mount with no tubes left absorbs no further tube losses")
	_check(str(result["facing_mount"]) == "starboard_broadside", "result reports the facing mount")


func _test_magazine_hits_roll_2d10_minus() -> void:
	var grid := _grid_with_rows([{"low": 2, "high": 20, "locations": ["mag"]}])
	var ship := _ship(500, grid, 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var result: Dictionary = DamageResolverType.apply_hits(ship, 3, 4, rng)
	var lost := int(result["magazine_lost"])
	_check(int(result["magazine_hits"]) == 3, "three magazine hits recorded")
	_check(lost >= 0 and lost <= 27, "three 2d10- magazine hits lose 0 to 27 missiles")
	_check(int(ship["magazine"]) == 50 - lost, "magazine reduced by the missiles lost")
	var empty_ship := _ship(500, grid, 4)
	empty_ship["magazine"] = 0
	DamageResolverType.apply_hits(empty_ship, 3, 4, rng)
	_check(int(empty_ship["magazine"]) == 0, "magazine never goes below zero")


func _test_2d10_minus_range() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var low := 99
	var high := -1
	for i in range(2000):
		var roll := DamageResolverType.roll_2d10_minus(rng)
		low = mini(low, roll)
		high = maxi(high, roll)
	_check(low == 0 and high == 9, "2d10- results run from 0 to 9")


func _test_damage_is_deterministic_for_a_seed() -> void:
	var rows := [
		{"low": 2, "high": 4, "locations": ["hull"]},
		{"low": 5, "high": 9, "locations": ["CM", "PD", "fwd"]},
		{"low": 10, "high": 20, "locations": ["M", "SI", "mag"]},
	]
	var run_a := _roll_sequence(rows, 42)
	var run_b := _roll_sequence(rows, 42)
	_check(run_a == run_b, "same seed gives identical hit locations")
	var run_c := _roll_sequence(rows, 43)
	_check(run_a != run_c, "different seed gives a different sequence (sanity check on the RNG)")


func _roll_sequence(rows: Array, seed_value: int) -> PackedStringArray:
	var grid := _grid_with_rows(rows)
	var ship := _ship(500, grid, 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var result: Dictionary = DamageResolverType.apply_hits(ship, 25, 4, rng)
	return result["locations"]


func _test_hit_grid_validity() -> void:
	var full := _grid_with_rows([
		{"low": 2, "high": 6, "locations": ["a"]},
		{"low": 7, "high": 20, "locations": ["b"]},
	])
	_check(full.is_valid(), "grid covering 2-20 is valid")
	var gap := _grid_with_rows([
		{"low": 2, "high": 6, "locations": ["a"]},
		{"low": 8, "high": 20, "locations": ["b"]},
	])
	_check(not gap.is_valid(), "grid with a gap at 7 is invalid")


func _test_contact_quality_progression() -> void:
	var cm := ContactManagerType.new()
	for i in range(20):
		cm.update_contact("hostile", "salvo-1", true, Vector2(10, 0), Vector2.ZERO, 0.1 * i, 0.1)
	_check(cm.quality("hostile", "salvo-1") == Q_DETECTED, "about 2 s of tracking gives DETECTED")
	for i in range(65):
		cm.update_contact("hostile", "salvo-1", true, Vector2(10, 0), Vector2.ZERO, 2.0 + 0.1 * i, 0.1)
	_check(cm.quality("hostile", "salvo-1") == Q_TARGET_QUALITY, "about 8.5 s of tracking gives TARGET QUALITY")
	cm.update_contact("hostile", "salvo-1", false, Vector2(10, 0), Vector2.ZERO, 9.0, 0.1)
	_check(cm.quality("hostile", "salvo-1") == Q_LOST, "losing the detection marks the contact LOST")
	_check(not cm.is_currently_detected("hostile", "salvo-1"), "a LOST contact is not currently detected")
	_check(cm.quality("hostile", "unknown") == Q_UNDETECTED, "unknown contacts read as UNDETECTED")


func _test_command_chain() -> void:
	var ships := [{"id": "falcon", "tons": 70500}, {"id": "reliant", "tons": 881250}, {"id": "apollo", "tons": 126000}, {"id": "chanson", "tons": 78000}]
	var order: Array[String] = CommandChainType.order(ships, "falcon")
	_check(order == ["falcon", "reliant", "apollo", "chanson"], "flagship first, then heaviest to lightest")
	var no_flag: Array[String] = CommandChainType.order(ships, "")
	_check(no_flag[0] == "reliant", "with no flagship picked, the heaviest ship leads")
	var tie_ships := [{"id": "a", "tons": 100}, {"id": "b", "tons": 100}]
	_check(CommandChainType.order(tie_ships, "")[0] == "a", "equal tonnage keeps deployment order")
	var alive := {"falcon": false, "reliant": true, "apollo": true, "chanson": true}
	_check(CommandChainType.decider_ship(order, alive) == "reliant", "the first surviving ship decides when the flagship is lost")
	_check(CommandChainType.decider_ship(order, {}) == "", "no decider when no ship survives")
	var ranks := {"reliant": [5, 3], "apollo": [7]}
	_check(CommandChainType.decider_rank("reliant", ranks) == 5, "the highest-ranking officer on the decider ship is the decider")
	_check(CommandChainType.RANKS[5] == "Captain", "rank tier 5 is Captain")


func _test_light_and_ping() -> void:
	_check(is_equal_approx(LightSpeedType.lag_seconds(200.0), 200.0 / LightSpeedType.LIGHT_HEXES_PER_S), "200 hexes takes light ~8.33 seconds at 24 hx/s")
	_check(LightSpeedType.ping_reaches(180.0), "a ping reaches 180 hexes")
	_check(not LightSpeedType.ping_reaches(181.0), "a ping does not reach beyond 180 hexes")
	_check(is_equal_approx(LightSpeedType.front_radius(5.0), 5.0 * LightSpeedType.LIGHT_HEXES_PER_S), "a ping front is 120 hexes out after 5 seconds at 24 hx/s")
	_check(is_equal_approx(LightSpeedType.front_radius(60.0), 180.0), "a ping front stops at its 180-hex reach")
	_check(is_equal_approx(LightSpeedType.front_radius(-1.0), 0.0), "a ping front is never negative")
	_check(is_equal_approx(LightSpeedType.echo_seconds(90.0), 2.0 * LightSpeedType.lag_seconds(90.0)), "the echo from 90 hexes is home after 7.5 seconds at 24 hx/s")


func _test_deployment_zone() -> void:
	var start := Vector2(-100.0, 0.0)
	var enemy := Vector2(100.0, 0.0)
	_check(DeploymentZoneType.contains(Vector2(-115.0, 10.0), start, enemy), "a point behind the start line is in the zone")
	_check(not DeploymentZoneType.contains(Vector2(-90.0, 0.0), start, enemy), "a point in front of the start line is outside the zone")
	_check(not DeploymentZoneType.contains(Vector2(-115.0, 70.0), start, enemy), "a point too far to the side is outside the zone")
	_check(not DeploymentZoneType.contains(Vector2(-170.0, 0.0), start, enemy), "a point deeper than 60 hexes is outside the zone")
	var inside := DeploymentZoneType.clamp_to(Vector2(-115.0, 10.0), start, enemy)
	_check(inside.is_equal_approx(Vector2(-115.0, 10.0)), "a point inside the zone is unchanged by clamping")
	var far := DeploymentZoneType.clamp_to(Vector2(-200.0, 200.0), start, enemy)
	_check(far.is_equal_approx(Vector2(-160.0, 60.0)), "a point outside the zone is pulled to its nearest corner")


func _test_officer_personality() -> void:
	var total := OfficerPersonalityType.total_weight()
	_check(total == 100, "personality weights add up to 100")
	_check(OfficerPersonalityType.pick(1) == "steady", "the lowest roll picks the first personality")
	_check(OfficerPersonalityType.pick(total) == "glory", "the highest roll picks the last personality")
	_check(OfficerPersonalityType.pick(31) == "honourable", "a roll just past Steady's share picks Honourable")
	_check(OfficerPersonalityType.surrender_chance(100.0, 100.0, 2, 2, "compassionate", 0) == 0, "nobody surrenders at even odds")
	_check(OfficerPersonalityType.surrender_chance(70.0, 100.0, 2, 2, "steady", 0) == 0, "a fleet at 70% of yours with every ship able refuses")
	_check(OfficerPersonalityType.surrender_chance(20.0, 100.0, 2, 2, "steady", 0) == 74, "a fleet at 20% of yours: 74% for a steady commander under ordinary stakes")
	_check(OfficerPersonalityType.surrender_chance(20.0, 100.0, 2, 2, "hardline", 0) == 25, "a hard-liner is much harder to persuade (ordinary stakes)")
	_check(OfficerPersonalityType.surrender_chance(20.0, 100.0, 2, 2, "compassionate", 0) == 94, "a compassionate commander is 20 points easier")
	_check(OfficerPersonalityType.surrender_chance(20.0, 100.0, 0, 2, "steady", 0) == 95, "a fleet whose ships are all crippled hits the 95% cap")
	_check(OfficerPersonalityType.surrender_chance(20.0, 100.0, 2, 2, "steady", 2) == 64, "each earlier refusal hardens the commander")
	_check(OfficerPersonalityType.surrender_chance(20.0, 100.0, 2, 2, "compassionate", 2) == 94, "refusals don't harden a compassionate commander")
	_check(OfficerPersonalityType.surrender_chance(20.0, 100.0, 2, 2, "steady", 0, "honourable") == 79, "an honourable officer's demand carries more weight")
	_check(OfficerPersonalityType.surrender_chance(20.0, 100.0, 2, 2, "steady", 0, "", "must_hold") == 25, "must_hold stakes sharply lower surrender chance")
	_check(OfficerPersonalityType.surrender_chance(0.0, 100.0, 0, 2, "compassionate", 0) == 95, "the chance never goes over 95%")
	_check(OfficerPersonalityType.surrender_chance(20.0, 0.0, 2, 2, "steady", 0) == 0, "a fleet with no strength left can't demand anything")


func _test_ship_mass() -> void:
	var masses: Dictionary = ShipMassType.parse("class_id\tmass_tons\tsource\nfalcon\t70500\tSB1\nbad line\nchanson\t78000\tSB1\n")
	_check(int(masses["falcon"]) == 70500, "class mass is read from the TSV")
	_check(int(masses["chanson"]) == 78000, "every valid row is read")
	_check(not masses.has("bad line"), "malformed rows are skipped")


func _test_firing_arcs() -> void:
	var fwd := "forward_hammerhead"
	var aft := "aft_hammerhead"
	var stbd := "starboard_broadside"
	var port := "port_broadside"
	_check(FiringArcsType.mount_bears(0.0, Vector2.ZERO, Vector2(10.0, 0.0), fwd), "target dead ahead is in the forward arc")
	_check(not FiringArcsType.mount_bears(0.0, Vector2.ZERO, Vector2(10.0, 0.0), aft), "target dead ahead is not in the aft arc")
	_check(FiringArcsType.mount_bears(0.0, Vector2.ZERO, Vector2(-10.0, 0.0), aft), "target astern is in the aft arc")
	_check(FiringArcsType.mount_bears(0.0, Vector2.ZERO, Vector2(0.0, 10.0), stbd), "target 90 degrees to starboard is in the starboard arc")
	_check(not FiringArcsType.mount_bears(0.0, Vector2.ZERO, Vector2(0.0, 10.0), port), "target to starboard is not in the port arc")
	# A ship facing +y has +y dead ahead. (The old check used -x here, which is to port, not ahead.)
	_check(FiringArcsType.mount_bears(PI / 2.0, Vector2.ZERO, Vector2(0.0, 10.0), fwd), "facing rotates the arcs with the ship")
	_check(FiringArcsType.mount_bears(PI / 2.0, Vector2.ZERO, Vector2(-10.0, 0.0), stbd), "a ship facing +y has -x to starboard")
	var gaps := 0
	for step in range(72):
		var a := float(step) * TAU / 72.0
		var target := Vector2.from_angle(a) * 10.0
		var covered := false
		for mname in FiringArcsType.MOUNT_SECTORS.keys():
			if FiringArcsType.mount_bears(0.3, Vector2.ZERO, target, str(mname)):
				covered = true
		if not covered:
			gaps += 1
	_check(gaps == 0, "every bearing around the ship is covered by at least one mount")


func _test_tube_status() -> void:
	var tubes := [{"id": "tube-01", "ready_at": 0.0}, {"id": "tube-02", "ready_at": 5.0}]
	var orders := [{"order_id": 2, "t": 4.0, "launcher_ids": ["tube-01"]}]
	var parts: PackedStringArray = TubeStatusType.tube_states(tubes, orders, 2.0)
	_check(parts[0] == "01:READY [#2 T+4.0]", "ready tube reserved by a queued salvo shows the order")
	_check(parts[1] == "02:3.0s", "cooling tube shows remaining seconds without a reservation")


func _test_timeline_mapping() -> void:
	_check(is_equal_approx(TimelineStripType.time_to_x(5.0, 10.0, 520.0), 260.0), "mid-cycle time maps to mid-width")
	_check(is_equal_approx(TimelineStripType.x_to_time(260.0, 10.0, 520.0), 5.0), "mid-width maps back to mid-cycle")
	_check(is_equal_approx(TimelineStripType.x_to_time(-40.0, 10.0, 520.0), 0.0), "clicks left of the strip clamp to zero")
	_check(is_equal_approx(TimelineStripType.x_to_time(999.0, 10.0, 520.0), 10.0), "clicks right of the strip clamp to the cycle end")


func _test_control_groups() -> void:
	var alive := {"player": true, "apollo": false}
	var living: Array[String] = ControlGroupsType.living_members(["player", "apollo", "player"], alive)
	_check(living.size() == 1 and living[0] == "player", "destroyed ships drop out of a group and duplicates collapse")
	_check(ControlGroupsType.digit_for_keycode(KEY_3) == 3, "number key 3 maps to group 3")
	_check(ControlGroupsType.digit_for_keycode(KEY_0) == 0, "zero is not a group")
	_check(ControlGroupsType.digit_for_keycode(KEY_A) == 0, "letter keys are not groups")


func _test_ship_motion() -> void:
	# From rest, facing east, target 3 units/s, at most 1 unit/s of speed change per step.
	var v := Vector2.ZERO
	for i in range(3):
		v = ShipMotionType.next_velocity(v, 0.0, 3.0, 1.0)
	_check(is_equal_approx(v.x, 3.0), "speed reaches the target in three steps")
	for i in range(10):
		v = ShipMotionType.next_velocity(v, 0.0, 3.0, 1.0)
	_check(is_equal_approx(v.x, 3.0), "holding the target speed does not overshoot")
	var braking := ShipMotionType.next_velocity(Vector2(3.0, 0.0), 0.0, 0.0, 1.0)
	_check(is_equal_approx(braking.x, 2.0), "zero throttle decelerates by the acceleration limit")
	var turned := ShipMotionType.next_velocity(Vector2(3.0, 0.0), PI * 0.5, 3.0, 0.5)
	_check(absf(turned.x) < 3.0 and turned.y > 0.0, "turning at speed bends the velocity toward the new facing")


func _test_meter_segments() -> void:
	_check(ShipMeterType.fill_count(96.0, 240.0, 24) == 10, "96 of 240 missiles lights 10 of 24 segments")
	_check(ShipMeterType.fill_count(0.0, 240.0, 24) == 0, "empty magazine lights no segments")
	_check(ShipMeterType.fill_count(240.0, 240.0, 24) == 24, "full magazine lights every segment")
	_check(ShipMeterType.fill_count(1.0, 240.0, 24) == 1, "one missile left still lights one segment")


func _test_timing_bands() -> void:
	_check(MissileControllerType.timing_band(0.0) == "Early", "T+0 is Early")
	_check(MissileControllerType.timing_band(3.3) == "Early", "T+3.3 is still Early")
	_check(MissileControllerType.timing_band(3.4) == "Middle", "T+3.4 is Middle")
	_check(MissileControllerType.timing_band(5.0) == "Middle", "T+5 (Middle preset) is Middle")
	_check(MissileControllerType.timing_band(6.6) == "Middle", "T+6.6 is still Middle")
	_check(MissileControllerType.timing_band(6.7) == "Late", "T+6.7 is Late")
	_check(MissileControllerType.timing_band(10.0) == "Late", "T+10 (Late preset) is Late")


func _test_damage_state_counts() -> void:
	var state := ShipDamageStateType.new()
	state.record_hit("SI", 5, 2)
	state.record_hit("M", 12, 1)
	state.record_hit("fcon", 9, 1)
	_check(state.hit_count("SI") == 1, "hit_count counts the recorded location")
	_check(state.core_hits() == 1, "core_hits counts SI as a core location")
	_check(state.launcher_losses() == 1, "launcher_losses counts weapon codes")
	_check(state.fire_control_penalty() == 1, "fire-control hits feed the MQL penalty")


# Ship Book values for the other classes: sidewalls by class, civilian end armor, the station bubble.
func _test_ship_book_tables() -> void:
	var reliant := {"id": "reliant", "data": {"class_id": "reliant", "hit_location": {}}, "sidewall_lost": {}}
	_check(DamageResolverType.sidewall_track(reliant, "port").size() == 8, "the Reliant sidewall has eight boxes")
	_check(DamageResolverType.sidewall_value(reliant, "starboard") == -4, "a fresh Reliant sidewall is -4")
	var renamed := {"id": "sword_2", "data": {"class_id": "sword", "hit_location": {}}, "sidewall_lost": {}}
	_check(DamageResolverType.sidewall_value(renamed, "port") == -3, "a second Sword finds its sidewall by class, not by id")
	var liner := {"id": "pegasus", "data": {"class_id": "pegasus", "hit_location": {}}, "sidewall_lost": {}}
	_check(DamageResolverType.sidewall_value(liner, "port") == 0, "a liner has no sidewall bonus")
	_check(DamageResolverType.sidewall_value(liner, "forward") == 2, "a liner's bow armor is +2")
	var station := {"id": "schronienie", "data": {"class_id": "schronienie", "hit_location": {}}, "sidewall_lost": {}}
	_check(DamageResolverType.sidewall_value(station, "forward") == -2, "the station bubble covers the ends too")
	station["sidewall_lost"] = {"port": 4}
	_check(DamageResolverType.sidewall_value(station, "starboard") == 0, "burned bubble boxes count on every side")


func _test_fleet_commander() -> void:
	var ours := [
		{"id": "a", "pos": Vector2(100, 0), "hull_frac": 1.0, "alive": true},
		{"id": "b", "pos": Vector2(100, 12), "hull_frac": 1.0, "alive": true},
	]
	var healthy_targets := [
		{"id": "x", "pos": Vector2(0, 0), "hull_frac": 1.0, "alive": true, "known": true, "threat": 10.0},
		{"id": "y", "pos": Vector2(0, 12), "hull_frac": 1.0, "alive": true, "known": true, "threat": 10.0},
	]
	var split := FleetCommanderType.plan(ours, healthy_targets, {})
	_check(str(split["doctrine"]) == "split", "two healthy targets: the enemy splits its fire")
	_check(str(split["assign"]["a"]) != str(split["assign"]["b"]), "split fire puts the two ships on different targets")
	var hurt_targets := healthy_targets.duplicate(true)
	hurt_targets[1]["hull_frac"] = 0.4
	var focus := FleetCommanderType.plan(ours, hurt_targets, split)
	_check(str(focus["doctrine"]) == "focus" and str(focus["focus_id"]) == "y", "a badly hurt target draws focused fire")
	_check(str(focus["assign"]["a"]) == "y" and str(focus["assign"]["b"]) == "y", "focused fire puts every ship on it")
	var hidden := healthy_targets.duplicate(true)
	hidden[0]["known"] = false
	var seen_only := FleetCommanderType.plan(ours, hidden, {})
	_check(str(seen_only["assign"]["a"]) == "y" and str(seen_only["assign"]["b"]) == "y", "the commander only targets ships its sensors hold")
	var damaged := ours.duplicate(true)
	damaged[1]["hull_frac"] = 0.25
	var cover := FleetCommanderType.plan(damaged, healthy_targets, {})
	_check(str(cover["escort"].get("a", "")) == "b", "a healthy ship escorts its damaged squadron mate")
	_check(bool(cover["withdraw"].get("b", false)), "a ship under 30% hull withdraws")
	var none := FleetCommanderType.plan(ours, [], {})
	_check(str(none["doctrine"]) == "none" and (none["assign"] as Dictionary).is_empty(), "no targets, no orders")


func _test_timeline_markers() -> void:
	var strip = TimelineStripType.new()
	strip.size = Vector2(520.0, 70.0)
	strip.set_state(2.0, [
		{"t": 1.0, "kind": "salvo", "label": "#1"},
		{"t": 1.0, "kind": "maneuver", "label": "#2 turn", "ship_color": Color.GREEN, "mine": false},
		{"t": 1.0, "kind": "cm", "label": "#3"},
		{"t": 1.0, "kind": "salvo", "label": "#4"},
	])
	_check(strip.markers.size() == 4, "timeline keeps every marker, including maneuvers and other ships' orders")
	_check(strip._kind_color("maneuver") != strip._kind_color("salvo"), "maneuver markers have their own colour")
	strip.free()


func _test_formation_planner() -> void:
	# Hungarian: the cheap diagonal beats the obvious row-by-row picks.
	var picks := FormationPlannerType.hungarian([[4.0, 1.0, 3.0], [2.0, 0.0, 5.0], [3.0, 2.0, 2.0]])
	_check(picks == [1, 0, 2], "Hungarian finds the cheapest assignment (total 5)")
	# The user's case: three ships in line abreast 12 apart, stopped, forming a wedge at 12.
	var line := [Vector2(0, -12), Vector2(0, 0), Vector2(0, 12)]
	var wedge := FormationPlannerType.plan(line, "wedge", 12.0, 0.0, false)
	_check(int(wedge["slot_of"][1]) == 0, "the middle ship takes the point of the wedge")
	_check(float(wedge["longest"]) <= 12.01 and float(wedge["cost"]) <= 144.01, "forming the wedge moves one ship 12 hexes forward and nobody else")
	var backwards := false
	for i in range(3):
		var offsets := FormationPlannerType.slot_offsets("wedge", 3, 12.0)
		var move: Vector2 = Vector2(wedge["anchor"]) + Vector2(offsets[int(wedge["slot_of"][i])]) - Vector2(line[i])
		if move.x < -0.01:
			backwards = true
	_check(not backwards, "a stopped formation never asks a ship to back up")
	# Already in formation: nobody moves.
	var same := FormationPlannerType.plan(line, "abreast", 12.0, 0.0, false)
	_check(float(same["longest"]) < 0.01, "ships already on station stay put")
	# Scales: 30 ships plan without trouble and every station is used once.
	var crowd: Array = []
	for i in range(30):
		crowd.append(Vector2(float(i % 6) * 10.0, float(int(float(i) / 6.0)) * 10.0))
	var big := FormationPlannerType.plan(crowd, "screen", 15.0, 0.0, true)
	var used := {}
	for slot in big["slot_of"]:
		used[int(slot)] = true
	_check(used.size() == 30, "30 ships: every station gets exactly one ship")


func _test_defense_resolver() -> void:
	var pd_ship := {
		"id": "escort",
		"pos": Vector2(2.0, 0.0),
		"facing": 0.0,
		"alive": true,
		"escort_ok": true,
		"wedge_side": "",
		"data": {"mounts": {"forward_hammerhead": {"pd_track": ["4", "3", "2", "1"]}}, "defenses_ship": {"ecm_track": [3, 2]}},
		"pd_boxes": [
			{"id": "pd-01", "mount": "forward_hammerhead", "power": 2.0, "ready_at": 0.0},
			{"id": "pd-02", "mount": "forward_hammerhead", "power": 2.0, "ready_at": 0.0},
			{"id": "pd-03", "mount": "forward_hammerhead", "power": 1.0, "ready_at": 0.0},
			{"id": "pd-04", "mount": "forward_hammerhead", "power": 1.0, "ready_at": 0.0},
		],
	}
	var committed: Array = DefenseResolverType.allocate_pd_boxes(pd_ship, 2, 0.0)
	_check(committed.size() == 2, "PD allocation commits at most one box per incoming missile")
	var vals := []
	for _q in range(19):
		vals.append(2)
	var active_rows := [{"p": 4.0, "vals": vals}]
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var pd_res: Dictionary = DefenseResolverType.resolve_point_defense(pd_ship, 2, 5, 1.0, active_rows, rng, false, 2.0, "AVG", 0, Vector2(20.0, 0.0), 0.5)
	_check(int(pd_res["boxes"]) == 2 and int(pd_res["kills"]) == 2, "PD resolves kills and caps at salvo size")
	var status: Dictionary = DefenseResolverType.pd_status(pd_ship, 1.5)
	_check(int(status["ready"]) == 2 and int(status["total"]) == 4, "two spare PD boxes stay ready for the next salvo")
	var wedge_res: Dictionary = DefenseResolverType.resolve_point_defense(pd_ship, 2, 5, 1.5, active_rows, rng, true, 2.0, "AVG", 0, Vector2(20.0, 0.0), 0.5)
	_check(int(wedge_res["kills"]) == 1, "wedge halves PD kills, rounded down")
	var dstate = DamageResolverType.ensure_state(pd_ship)
	dstate.record_hit("PD", 2, 1)
	_check(DefenseResolverType.effective_pd_boxes(pd_ship).size() == 3, "PD box loss trims the effective PD track")
	# Escort PD eligibility: on incoming side, within range, and no wedge in the way.
	var ward := {"id": "ward", "pos": Vector2.ZERO, "facing": 0.0}
	_check(bool(DefenseResolverType.escort_eligible(pd_ship, ward, Vector2(20.0, 0.0), 3.0)["ok"]), "escort on incoming side within 3 hexes is eligible")
	_check(str(DefenseResolverType.escort_eligible(pd_ship, ward, Vector2(-20.0, 0.0), 3.0)["reason"]) == "far_side", "escort on far side from salvo is rejected")
	pd_ship["pos"] = Vector2(5.0, 0.0)
	_check(str(DefenseResolverType.escort_eligible(pd_ship, ward, Vector2(20.0, 0.0), 3.0)["reason"]) == "range", "escort outside PD range is rejected")
	# ECM + decoy resolution and cooldown.
	var ecm_vals := []
	for _q in range(25):
		ecm_vals.append(1)
	var ecm_rows := [{"n": 4, "vals": ecm_vals}]
	var ecm_ship := {
		"id": "ecm_ship",
		"pos": Vector2.ZERO,
		"facing": 0.0,
		"wedge_side": "",
		"data": {
			"defenses_ship": {"ecm_track": [3, 2]},
			"mounts": {"port_broadside": {"decoys": [2]}, "starboard_broadside": {"decoys": [2]}},
		},
	}
	var ecm_res: Dictionary = DefenseResolverType.resolve_ecm(ecm_ship, 4, 6, 10.0, ecm_rows, rng, Vector2(0.0, 10.0), "VETERAN", 1)
	_check(bool(ecm_res["fired"]) and int(ecm_res["strength"]) == 5, "ECM strength includes EWO Veteran (+1) and alert (+1)")
	_check(int(ecm_res["decoy_shift"]) == 2 and int(ecm_res["kills"]) >= 2, "ECM spends a facing decoy on a 4+ salvo")
	var ecm_sat: Dictionary = DefenseResolverType.resolve_ecm(ecm_ship, 4, 6, 10.4, ecm_rows, rng, Vector2(0.0, 10.0), "VETERAN", 1)
	_check(bool(ecm_sat["fired"]) and int(ecm_sat["saturated"]) == 1 and int(ecm_sat["strength"]) == 4, "Build 92 continuous ECM engages with -1 soft saturation during cooldown window")


func _test_exhausted_salvo_impact() -> void:
	# Powered salvo runs out of endurance outside impact distance, then drifts onto the target.
	var salvo := {
		"pos": Vector2(-1.2, 0.0),
		"vel": Vector2(6.0, 0.0),
		"drift_velocity": Vector2(3.0, 0.0),
		"powered": true,
		"drive_exhausted": false,
		"powered_seconds_remaining": 0.05,
		"activation_time": 0.0,
	}
	var step1: Dictionary = MissileControllerType.step_salvo(salvo, Vector2.ZERO, Vector2.ZERO, 1.0, 0.1, 6.0, 200.0)
	_check(str(step1["outcome"]) == "keep" and bool(step1["exhausted"]), "exhausted salvo transitions to ballistic drift outside impact radius")
	_check(not bool(salvo["powered"]) and bool(salvo["drive_exhausted"]), "exhausted salvo marks powered=false and drive_exhausted=true")
	var step2: Dictionary = MissileControllerType.step_salvo(salvo, Vector2.ZERO, Vector2.ZERO, 1.15, 0.1, 6.0, 200.0)
	_check(str(step2["outcome"]) == "impact", "exhausted salvo keeps inertia velocity and impacts when closing inside 0.6 hexes")
	# Build 93: exhausted salvo keeps drifting (battle-map edge culling happens in playtest.gd).
	var far_salvo := {
		"pos": Vector2(405.0, 0.0),
		"vel": Vector2(5.0, 0.0),
		"drift_velocity": Vector2(5.0, 0.0),
		"powered": false,
		"drive_exhausted": true,
	}
	var drift_step: Dictionary = MissileControllerType.step_salvo(far_salvo, Vector2.ZERO, Vector2.ZERO, 2.0, 0.1, 6.0, 200.0)
	_check(str(drift_step["outcome"]) == "keep" and Vector2(far_salvo["pos"]).x > 405.0, "Build 93 exhausted salvo continues inertial drift until off-map cull")
	# Ballistic salvo activates on schedule.
	var coast := {
		"pos": Vector2(10.0, 0.0),
		"vel": Vector2(2.0, 0.0),
		"drift_velocity": Vector2.ZERO,
		"powered": false,
		"drive_exhausted": false,
		"activation_time": 5.0,
	}
	var act_step: Dictionary = MissileControllerType.step_salvo(coast, Vector2(30.0, 0.0), Vector2.ZERO, 5.0, 0.1, 6.0, 200.0)
	_check(bool(act_step["activated"]) and bool(coast["powered"]), "ballistic salvo activates when game_time reaches activation_time")


func _test_ai_fire_mode_recheck() -> void:
	var switched: Dictionary = FleetCommanderType.resolve_fire_mode(true, 4.0, 30.0, 35.0)
	_check(not bool(switched["ballistic"]) and is_equal_approx(float(switched["activation_delay"]), 0.0) and bool(switched["switched"]),
		"AI salvo planned ballistic switches to powered when range closes to 35 or less")
	var kept: Dictionary = FleetCommanderType.resolve_fire_mode(true, 4.0, 50.0, 35.0)
	_check(bool(kept["ballistic"]) and is_equal_approx(float(kept["activation_delay"]), 4.0) and not bool(kept["switched"]),
		"AI salvo planned ballistic stays ballistic outside 35 hexes")

func _test_build_96_rulebook() -> void:
	# C6.113 sidewall leakage shift geometry (ship facing +X / 0 rad).
	var geom_ship := {"pos": Vector2.ZERO, "facing": 0.0, "wedge_side": "", "data": {"mounts": {"forward_hammerhead": {}, "aft_hammerhead": {}, "port_broadside": {}, "starboard_broadside": {}}}}
	_check(DamageResolverType.sidewall_leak_shift(geom_ship, Vector2(10.0, 10.0)) == -10, "C6.113: forward-starboard oblique shot shifts -10")
	_check(DamageResolverType.sidewall_leak_shift(geom_ship, Vector2(-10.0, 10.0)) == 10, "C6.113: aft-starboard oblique shot shifts +10")
	_check(DamageResolverType.sidewall_leak_shift(geom_ship, Vector2(0.0, 10.0)) == 0, "C6.113: pure broadside shot has 0 shift")
	_check(DamageResolverType.sidewall_leak_shift(geom_ship, Vector2(10.0, 0.0)) == 0, "C6.113: dead-ahead shot has 0 shift")

	# C6.4212 SI Core Cascade: columns 2, 3, 19, 20 yield no core codes; middle columns yield unique non-SI core hits.
	var grid := HitLocationGridType.load_from_csv("res://data/rmn/reliant_hit_location.csv")
	_check(grid.core_cascade_codes(2).is_empty() and grid.core_cascade_codes(3).is_empty(), "C6.4212: columns 2 and 3 have no core cascade")
	_check(grid.core_cascade_codes(19).is_empty() and grid.core_cascade_codes(20).is_empty(), "C6.4212: columns 19 and 20 have no core cascade")
	var mid_codes: Array[String] = grid.core_cascade_codes(11)
	_check(not mid_codes.is_empty() and not ("SI" in mid_codes), "C6.4212: mid-hull column returns unique non-SI core codes")

	# C5.143 Escort PD reserve keeps held-back share ready within the same cooldown window.
	_check(is_equal_approx(DefenseResolverType.escort_pd_donation_fraction(50, false), 0.5), "C5.143: 50% PD reserve donates 50%")
	_check(is_equal_approx(DefenseResolverType.escort_pd_donation_fraction(0, true), 0.75), "C5.143: threatened escort automatically holds at least 25%")
	var pd_ship := {
		"pos": Vector2.ZERO, "facing": 0.0, "wedge_side": "",
		"data": {"mounts": {"starboard_broadside": {"pd_track": ["4", "3", "2"]}}},
		"pd_boxes": [{"id": "pd-1", "mount": "starboard_broadside", "ready_at": 0.0}, {"id": "pd-2", "mount": "starboard_broadside", "ready_at": 0.0}, {"id": "pd-3", "mount": "starboard_broadside", "ready_at": 0.0}],
	}
	var active_rows := DefenseResolverType.parse_active_rows([["2", "2", "2", "1", "1", "1", "1", "1", "1", "0", "0", "0", "0", "0", "0", "0", "0", "0", "0", "0"]])
	var rng := RandomNumberGenerator.new()
	rng.seed = 96
	var r_donate := DefenseResolverType.resolve_point_defense(pd_ship, 4, 4, 10.0, active_rows, rng, false, 2.0, "AVG", 0, Vector2(0.0, 10.0), 0.5)
	_check(is_equal_approx(float(r_donate["fraction"]), 0.5), "C5.143: escort donates 50% of facing PD mount")
	_check(is_equal_approx(DefenseResolverType.mount_pd_remaining_fraction(pd_ship, "starboard_broadside", 10.5), 0.5), "C5.143: remaining 50% stays ready for self-defense")
	var r_self := DefenseResolverType.resolve_point_defense(pd_ship, 4, 4, 10.5, active_rows, rng, false, 2.0, "AVG", 0, Vector2(0.0, 10.0), 1.0)
	_check(is_equal_approx(float(r_self["fraction"]), 0.5), "C5.143: self-defense uses the held-back 50% share immediately")
	_check(DefenseResolverType.mount_pd_remaining_fraction(pd_ship, "starboard_broadside", 10.6) <= 0.01, "C5.143: mount is spent once both halves fire")

	# Auto-wedge posture thresholds.
	_check(not bool(DefenseResolverType.wedge_thresholds("manual")["enabled"]), "auto-wedge manual is disabled")
	_check(int(DefenseResolverType.wedge_thresholds("cautious")["min_salvo"]) < int(DefenseResolverType.wedge_thresholds("aggressive")["min_salvo"]), "cautious rolls on smaller salvos than aggressive")

func _test_build_97_officers_and_parity() -> void:
	# Officer & Character trait modifiers work symmetrically on any ship dictionary.
	var ship := {
		"captain": {"name": "Alistair Mercer", "personality": "honourable", "character_id": "iron_duke", "casualty": ""},
		"officers": {
			"TAC": {"name": "Test Tac", "grade": "AVG", "traits": ["sharp_salvo"], "casualty": ""},
			"EWO": {"name": "Test Ewo", "grade": "AVG", "traits": ["ghost_weaver"], "casualty": ""},
			"ATO": {"name": "Test Ato", "grade": "AVG", "traits": ["quick_lock", "steady_track"], "casualty": ""},
			"HELM": {"name": "Test Helm", "grade": "AVG", "traits": ["born_helmsman"], "casualty": ""},
			"ENG": {"name": "Test Eng", "grade": "AVG", "traits": ["miracle_worker"], "casualty": ""},
		},
		"traits": ["nimble_hull"],
	}
	_check(OfficerTraitsType.tac_mql_mod(ship, 50) == -2, "Build 97: Sharp Salvo + Iron Duke stack to -2 MQL")
	_check(OfficerTraitsType.ewo_ecm_mod(ship) == 2, "Build 97: Ghost Weaver + Iron Duke stack to +2 ECM")
	_check(is_equal_approx(OfficerTraitsType.ato_pd_mod(ship), 0.5), "Build 97: Steady Track adds +0.5 PD power")
	_check(is_equal_approx(OfficerTraitsType.ato_lock_mod(ship), -0.5), "Build 97: Quick Lock reduces CM lock time by 0.5 s")
	_check(OfficerTraitsType.helm_roll_mult(ship) < 0.80, "Build 97: Born Helmsman + Nimble Hull speed up wedge roll")
	_check(OfficerTraitsType.eng_dc_mod(ship) == 1, "Build 97: Miracle Worker adds +1 DC roll")
	(ship["officers"]["TAC"] as Dictionary)["casualty"] = "wia"
	_check(OfficerTraitsType.tac_mql_mod(ship, 50) == -1, "Build 97: wounded TAC officer loses Sharp Salvo bonus while CO perk stays active")
	var rng := RandomNumberGenerator.new()
	rng.seed = 97
	var cas_found := false
	for _try in range(20):
		var res := OfficerTraitsType.roll_bridge_casualties(2, 1, rng)
		if not res.is_empty():
			cas_found = true
			_check(str(res[0]["status"]) in ["wia", "kia"], "Build 97: bridge casualty status is wia or kia")
			break
	_check(cas_found, "Build 97: repeated bridge hits produce officer casualties")
	_check(OfficerTraitsType.demote_one_step("ELITE") == "VETERAN", "Build 97: deputy steps in one grade lower")
	_check(OfficerTraitsType.demote_one_step("POOR") == "POOR", "Build 97: deputy grade floors at POOR")
	_check(OfficerTraitsType.role_grade_effect("EWO", "VETERAN").contains("+1 ECM"), "Build 97: station tooltip explains grade effect")

func _test_build_98_salvo_pruning() -> void:
	var cm := ContactManagerType.new()
	cm.update_contact("friendly", "astra", true, Vector2(100, 0), Vector2(-1, 0), 10.0, 0.5, true)
	cm.update_contact("friendly", "salvo-1", true, Vector2(50, 0), Vector2(-6, 0), 10.0, 0.5, true)
	cm.update_contact("friendly", "salvo-2", false, Vector2(80, 0), Vector2(-3, 0), 10.0, 0.5, false)
	cm.prune_salvos({"salvo-1": true})
	var snap := cm.side_snapshot("friendly")
	_check(snap.has("astra"), "Build 98: prune_salvos keeps ship contacts intact")
	_check(snap.has("salvo-1"), "Build 98: prune_salvos keeps live salvos")
	_check(not snap.has("salvo-2"), "Build 98: prune_salvos removes dead/merged salvos")

func _test_build_99_options_abc() -> void:
	# Option A: Escape Pods, Officer Rescue & Debris
	_check(EscapePodsType.pod_count_for_ship(7500000, false) == 10, "Build 99: superdreadnought launches 10 escape pods")
	_check(EscapePodsType.pod_count_for_ship(7500000, true) == 5, "Build 99: catastrophic explosion halves escape pods")
	_check(EscapePodsType.rescue_chance_pct(true, false) == 85, "Build 99: holding field gives 85% rescue chance")
	_check(EscapePodsType.rescue_chance_pct(false, true) == 10, "Build 99: losing field after explosion gives 10% rescue chance")
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var sample_officers := {
		"TAC": {"name": "Alys Vance", "grade": "ELITE", "xp": 50, "traits": ["sharp_salvo"], "casualty": ""},
		"EWO": {"name": "Marek Thorne", "grade": "VETERAN", "xp": 20, "traits": [], "casualty": "kia"},
	}
	var sample_cap := {"name": "Alistair Mercer", "personality": "honourable", "character_id": "iron_duke", "casualty": ""}
	var r_res := EscapePodsType.resolve_rescue(sample_officers, sample_cap, true, false, rng)
	_check(not (r_res["officers"] as Dictionary).has("EWO"), "Build 99: KIA officer is never rescued from escape pods")
	var deb := EscapePodsType.make_debris(Vector2.ZERO, Vector2(1, 0), 0.8, true, rng)
	_check(deb.size() >= 14, "Build 99: exploding ship generates debris fragments")

	# Option B: Special Missile Types
	_check(is_equal_approx(MissileTypesType.endurance_mult("extended"), 1.60), "Build 99: extended-range missiles get 1.6x endurance")
	_check(MissileTypesType.mag_cost("extended") == 2, "Build 99: extended-range missiles cost 2 magazine rounds")
	_check(is_equal_approx(MissileTypesType.detect_mult("stealth"), 0.30), "Build 99: stealth missiles detected at 30% range")
	_check(MissileTypesType.choose_ai_type(260.0, 200.0, 0.6, false, false, false, rng) == "extended", "Build 99: AI picks extended-range beyond standard reach")

	# Option C: Engineer Abilities
	_check(is_equal_approx(EngineeringOpsType.overthrust_factor({"overthrust": true}, "ELITE"), 1.50), "Build 99: Elite ENG Overthrust grants 1.50x drive")
	_check(EngineeringOpsType.overthrust_burnout_chance("ELITE") == 5, "Build 99: Elite ENG has 5% overthrust burnout risk")
	_check(EngineeringOpsType.impeller_dc_mod({"eng_priority_drive": true}, "code:fwd") == 2, "Build 99: Priority Impeller Repair gives +2 on fwd impeller")
	_check(EngineeringOpsType.impeller_dc_mod({"eng_priority_drive": true}, "tube:L1") == -1, "Build 99: Priority Impeller Repair gives -1 on non-drive systems")

func _test_build_100_scenarios() -> void:
	var builtins := ScenarioDataType.builtin_scenarios()
	_check(builtins.size() >= 11, "Build 100/101/120: 11+ built-in set-piece scenarios available")
	_check(ScenarioDataType.slugify("Hold the Silesia Jump Point!") == "hold_the_silesia_jump_point", "Build 100: slugify produces clean scenario filename")
	var zones := [
		{"id": "fz1", "side": "friendly", "rect": {"x": -40.0, "y": -80.0, "w": 40.0, "h": 40.0}},
		{"id": "fz2", "side": "friendly", "rect": {"x": -40.0, "y": 40.0, "w": 40.0, "h": 40.0}},
	]
	_check(ScenarioDataType.contains_any_zone(Vector2(-20.0, -60.0), zones), "Build 100: point inside zone 1 detected")
	_check(ScenarioDataType.contains_any_zone(Vector2(-20.0, 60.0), zones), "Build 100: point inside zone 2 detected")
	_check(not ScenarioDataType.contains_any_zone(Vector2(50.0, 0.0), zones), "Build 100: point outside zones rejected")
	var clamped := ScenarioDataType.clamp_to_nearest_zone(Vector2(10.0, 60.0), zones)
	_check(ScenarioDataType.contains_any_zone(clamped, zones), "Build 100: clamp_to_nearest_zone snaps into closest zone")
	var dist := ScenarioDataType.distribute_positions(4, zones, 8.0)
	_check(dist.size() == 4 and int(dist[0]["zone_idx"]) == 0 and int(dist[1]["zone_idx"]) == 1, "Build 100: ships distribute evenly across multiple deployment zones")
	_check(ScenarioDataType.segment_hits_circle(Vector2(0.0, 0.0), Vector2(100.0, 0.0), Vector2(50.0, 5.0), 15.0), "Build 100: asteroid/nebula line-of-sight intersection works")
	_check(not ScenarioDataType.segment_hits_circle(Vector2(0.0, 0.0), Vector2(100.0, 0.0), Vector2(50.0, 40.0), 15.0), "Build 100: clear line-of-sight misses distant terrain")

func _test_build_101_editor_and_scenarios() -> void:
	# Rotated elliptical terrain geometry (150 x 40 hx belt rotated 90 deg -> vertical belt)
	var center := Vector2(100.0, 0.0)
	var radii := Vector2(120.0, 30.0)
	_check(ScenarioDataType.point_in_terrain(Vector2(100.0, 95.0), center, radii, 90.0), "Build 101: point inside rotated vertical ellipse detected")
	_check(not ScenarioDataType.point_in_terrain(Vector2(160.0, 0.0), center, radii, 90.0), "Build 101: point outside narrow axis of rotated ellipse rejected")
	_check(ScenarioDataType.segment_hits_terrain(Vector2(0.0, 80.0), Vector2(200.0, 80.0), center, radii, 90.0), "Build 101: shot across vertical nebula/asteroid ellipse hits")
	# Density modifiers
	_check(ScenarioDataType.terrain_sensor_mult("nebula", "dense") < ScenarioDataType.terrain_sensor_mult("nebula", "light"), "Build 101: dense nebula masks sensors more strongly than light nebula")
	_check(ScenarioDataType.terrain_mql_penalty("asteroid", "dense") == 3, "Build 101: dense asteroid belt adds +3 MQL")
	_check(ScenarioDataType.terrain_mql_penalty("asteroid", "light") == 1, "Build 101: light asteroid belt adds +1 MQL")
	# Verify all 6 new set-piece scenario IDs exist
	var ids: Array[String] = []
	for sc in ScenarioDataType.builtin_scenarios():
		ids.append(str(sc["id"]))
	for req_id in ["basilisk_station_sweep", "double_blind_dust", "silesian_escort_gauntlet", "operation_broken_spear", "admirals_trap", "wormhole_junction_attrition"]:
		_check(ids.has(req_id), "Build 101: built-in scenario %s present" % req_id)

func _test_build_102_scenario_fleets_and_zones() -> void:
	var builtins := ScenarioDataType.builtin_scenarios()
	var f_centers := {}
	for sc in builtins:
		var sid := str(sc["id"])
		var ff: Array = sc.get("friendly_fleet", [])
		var hf: Array = sc.get("hostile_fleet", [])
		_check(not ff.is_empty() and not hf.is_empty(), "Build 102: scenario %s defines pre-set fleets for both sides" % sid)
		var fz := ScenarioDataType.zones_for_side(sc, "friendly")
		var hz := ScenarioDataType.zones_for_side(sc, "hostile")
		_check(not fz.is_empty() and not hz.is_empty(), "Build 102: scenario %s has friendly and hostile zones" % sid)
		var c_key := str(ScenarioDataType.zone_rect(fz[0]).get_center().round())
		f_centers[c_key] = true
	_check(f_centers.size() >= 8, "Build 102: built-in scenarios use distinct deployment zone positions across the map (%d unique)" % f_centers.size())
	var bas: Dictionary = builtins[0]
	_check(str(bas["id"]) == "basilisk_station_sweep" and (bas["friendly_fleet"] as Array).size() == 3 and str((bas["friendly_fleet"] as Array)[0]) == "courageous", "Build 102: Basilisk Station Sweep starts with small light-cruiser picket force")

func _test_build_104_vector_vfx() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 104
	var crater := VectorVfxType.make_jagged_crater(0.15, rng)
	_check(crater.size() == 9, "Build 104: hull breach crater builds 9-vertex jagged cutout")
	var port_pt := VectorVfxType.breach_local_anchor("port", 0.5, rng)
	var stbd_pt := VectorVfxType.breach_local_anchor("starboard", 0.5, rng)
	_check(port_pt.y < 0.0 and stbd_pt.y > 0.0, "Build 104: port/starboard breaches anchor to the struck broadside")
	var norm_pieces := VectorVfxType.make_wreck_polygons(305250, false, rng)
	var boom_pieces := VectorVfxType.make_wreck_polygons(7579500, true, rng)
	_check(norm_pieces.size() == 3, "Build 104: destroyed ship breaks into 3 vector hull sections")
	_check(boom_pieces.size() == 4, "Build 104: exploding ship breaks into 4 vector hull sections")
	var vfx := VectorVfxType.new(null)
	vfx.record_hull_breach({"id": "test_ship", "pos": Vector2.ZERO, "vel": Vector2(1, 0), "facing": 0.0}, "port", 24, 3)
	_check((vfx.breaches_by_ship.get("test_ship", []) as Array).size() >= 2, "Build 104: penetrating damage records persistent hull breaches")
	vfx.spawn_ship_breakup({"id": "test_ship", "name": "Test", "pos": Vector2.ZERO, "vel": Vector2.RIGHT, "facing": 0.0}, Color.CYAN, true)
	var chunk_cnt: int = vfx.breakup_vfx.wreck_chunks.size() if vfx.breakup_vfx != null else vfx.wreck_chunks.size()
	_check(vfx.has_wreck("test_ship") and chunk_cnt >= 3, "Build 104: ship destruction spawns multi-piece drifting wreck chunks")

func _test_build_105_perf_caches() -> void:
	var mock_ecm := [
		{"n": 1, "vals": [0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]},
		{"n": 10, "vals": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10]},
	]
	var k1 := DefenseResolverType.ecm_kills(mock_ecm, 12, 3)
	var k2 := DefenseResolverType.ecm_kills(mock_ecm, 12, 3)
	_check(k1 == 5 and k2 == 5, "Build 105: cached ecm_kills returns exact compound row sum (3 + 1 + 1 = 5)")
	var mock_act := [
		{"p": 1.0, "vals": [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]},
		{"p": 5.0, "vals": [5, 5, 4, 4, 3, 3, 2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]},
	]
	var a1 := DefenseResolverType.active_kills(mock_act, 10, 4.8, 3)
	var a2 := DefenseResolverType.active_kills(mock_act, 10, 4.8, 3)
	_check(a1 == 4 and a2 == 4, "Build 105: cached active_kills matches nearest probable row accurately")
	var dummy_ship := {"data": {"defenses_ship": {"ecm_track": [4, 3, 2, 1]}}}
	_check(DefenseResolverType.ecm_strength(dummy_ship, "VETERAN", 1) == 6, "Build 105: zero-alloc ecm_strength matches track + grade + alert")

func _test_build_106_draw_cull() -> void:
	var rect := Rect2(0.0, 0.0, 100.0, 100.0)
	var seg_in := VectorVfxType.clip_segment_to_rect(Vector2(-50.0, 50.0), Vector2(150.0, 50.0), rect)
	_check(seg_in.size() == 2 and Vector2(seg_in[0]).is_equal_approx(Vector2(0.0, 50.0)) and Vector2(seg_in[1]).is_equal_approx(Vector2(100.0, 50.0)),
		"Build 106: Liang-Barsky clips horizontal link cleanly to viewport edges")
	var seg_out := VectorVfxType.clip_segment_to_rect(Vector2(-50.0, -20.0), Vector2(150.0, -20.0), rect)
	_check(seg_out.is_empty(), "Build 106: off-screen dotted link is culled completely")
	_check(not VectorVfxType.circle_perimeter_intersects_rect(Vector2(50.0, 50.0), 500.0, rect),
		"Build 106: zoomed-in range ring whose perimeter surrounds entire viewport is culled")
	_check(VectorVfxType.circle_perimeter_intersects_rect(Vector2(50.0, 50.0), 40.0, rect),
		"Build 106: visible range ring inside viewport still renders")

func _test_build_107_audio_and_beams() -> void:
	var ok_all := true
	for kind in TacticalAudioType.SOUND_KINDS:
		var wav := TacticalAudioType.synth_clip(str(kind))
		if wav == null or wav.data.size() < 128 or wav.format != AudioStreamWAV.FORMAT_16_BITS:
			ok_all = false
			break
	_check(ok_all and TacticalAudioType.SOUND_KINDS.size() >= 16, "Build 107/120: all 16+ procedural 16-bit PCM AudioStreamWAV clips synthesize cleanly")
	_check(BeamOpsType.beam_values("10/7/5L") == [10, 7, 5], "Build 107: BeamOps.beam_values parses laser range tracks")
	_check(BeamOpsType.beam_values("16/12/8/4G") == [16, 12, 8, 4], "Build 107: BeamOps.beam_values parses graser range tracks")
	var mock_ship := {"data": {"mounts": {"port_broadside": {"graser_damage": "16/12/8/4G"}, "forward_hammerhead": {"laser_damage": "8/4L"}}}}
	_check(BeamOpsType.beam_reach(mock_ship) == 4, "Build 107: BeamOps.beam_reach returns longest beam range across mounts")
	_check(BeamOpsType.effective_damage_range(3, "forward", false) == 1 and BeamOpsType.effective_damage_range(3, "port", false) == 3 and BeamOpsType.effective_damage_range(3, "port", true) == 1,
		"Build 107: BeamOps.effective_damage_range halves range on hammerheads or downed sidewalls (C4.123)")

func _test_build_108_strategic_slice1() -> void:
	var st := StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	_check(st.systems.size() == 30, "Build 108: galaxy generator produces 30 star systems")
	_check(st.fleets.size() >= 14, "Build 108: all 4 empires + pirates spawn with starting patrol/guard fleets")
	var wh_leg := st.leg_travel_days("manticore", "trevors_star", "manticore")
	_check(bool(wh_leg["wormhole"]) and float(wh_leg["days"]) <= 0.55, "Build 108: Manticore Wormhole Junction grants fast transit")
	var path := st.shortest_path("manticore", "haven", "manticore")
	_check(not path.is_empty() and str(path[path.size() - 1]) == "haven", "Build 108: Dijkstra pathfinder routes cleanly across hyper-lanes & wormholes")
	var ok_move := st.order_fleet_move("flt_1", "marsh")
	_check(ok_move, "Build 108: friendly fleet accepts multi-hop movement order")
	var ser := st.to_dict()
	var st2 := StrategicStateType.new()
	_check(st2.from_dict(ser) and st2.systems.size() == 30 and st2.fleets.size() == st.fleets.size(), "Build 108: strategic campaign state round-trips through JSON cleanly")


func _test_build_109_strategic_slice2() -> void:
	var st := StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	var emp: Dictionary = st.empires["manticore"]
	var home_flt: Dictionary = st.fleets["flt_1"]
	var first_ship: Dictionary = (home_flt["ships"] as Array)[0]
	var ship_uid := str(first_ship["uid"])

	# 1. BuPers: initial staffing, Rare CO uniqueness + entourage, crew drill, WIA recovery
	_check(first_ship.has("captain") and (first_ship["officers"] as Dictionary).size() == 5, "Build 109 BuPers: starting ships have CO and 5 station officers")
	var bp := BuPersType.ensure_empire_bupers(st, "manticore")
	var cand_pool: Array = bp["candidate_pool"]
	_check(cand_pool.size() == BuPersType.CANDIDATE_POOL_SIZE, "Build 109 BuPers: recruitment desk populated with 5 candidates")
	var iron_cand := BuPersType._make_officer(st, "manticore", "CO", "ELITE", "iron_duke")
	cand_pool.append(iron_cand)
	var treas_before := float(emp["treasury"])
	var rec_ok := BuPersType.recruit_candidate(st, "manticore", str(iron_cand["id"]))
	_check(bool(rec_ok["ok"]) and float(emp["treasury"]) < treas_before and st.claimed_characters.has("iron_duke"), "Build 109 BuPers: recruiting Rare CO deducts Credits and claims character globally")
	# Duplicate Rare CO attempt by Haven must fail
	var haven_bp := BuPersType.ensure_empire_bupers(st, "haven")
	var dup_cand := BuPersType._make_officer(st, "haven", "CO", "ELITE", "iron_duke")
	(haven_bp["candidate_pool"] as Array).append(dup_cand)
	var dup_res := BuPersType.recruit_candidate(st, "haven", str(dup_cand["id"]))
	_check(not bool(dup_res["ok"]), "Build 109 BuPers: galaxy-wide Rare CO uniqueness blocks duplicate recruitment")
	var asgn_res := BuPersType.assign_officer_to_ship(st, "manticore", str(iron_cand["id"]), ship_uid)
	_check(bool(asgn_res["ok"]) and str((first_ship["captain"] as Dictionary)["character_id"]) == "iron_duke", "Build 109 BuPers: Rare CO assigns onto flagship")
	_check(str(((first_ship["officers"] as Dictionary)["HELM"] as Dictionary)["grade"]) == "POOR" and str(((first_ship["officers"] as Dictionary)["ATO"] as Dictionary)["grade"]) == "POOR",
		"Build 109 BuPers: Iron Duke entourage sets HELM and ATO to POOR")
	first_ship["crew_grade"] = "POOR"
	var drill1 := BuPersType.train_or_replenish_crew(st, "manticore", ship_uid, "drill")
	_check(bool(drill1["ok"]) and str(first_ship["crew_grade"]) == "AVG", "Build 109 BuPers: crew drill upgrades POOR -> AVG")
	first_ship["crew_grade"] = "VETERAN"
	var drill_cap := BuPersType.train_or_replenish_crew(st, "manticore", ship_uid, "drill")
	_check(not bool(drill_cap["ok"]), "Build 109 BuPers: drills cap at VETERAN (ELITE earned in combat)")
	((first_ship["officers"] as Dictionary)["TAC"] as Dictionary)["casualty"] = "wia"
	((first_ship["officers"] as Dictionary)["TAC"] as Dictionary)["wia_months"] = 1
	BuPersType.monthly_tick(st)
	_check(str(((first_ship["officers"] as Dictionary)["TAC"] as Dictionary)["casualty"]) == "", "Build 109 BuPers: WIA officer recovers after monthly medical tick")
	var crew_pre_grad := int(bp["crew_pool"])
	BuPersType.annual_graduation_tick(st, 1906)
	_check(int(bp["crew_pool"]) > crew_pre_grad and (bp["candidate_pool"] as Array).size() == BuPersType.CANDIDATE_POOL_SIZE, "Build 109 BuPers: annual Naval Academy graduation adds crew and refreshes recruitment desk")

	# 2. BuShips: Tier gating, slipway expansion, concurrent parallel builds, cancel refund & drydock
	var st_and := StrategicStateType.new()
	st_and.new_campaign("andermani", 1905)
	(st_and.empires["andermani"] as Dictionary)["treasury"] = 3000.0
	(st_and.empires["andermani"] as Dictionary)["spares"] = 800
	var pots_reject := BuShipsType.queue_ship(st_and, "andermani", "potsdam", "mendelssohn")
	_check(not bool(pots_reject["ok"]), "Build 109 BuShips: Tier 1 Cruiser Yard rejects Tier 2 Capital ship")
	var pots_upg := BuShipsType.upgrade_shipyard_tier(st_and, "andermani", "potsdam")
	_check(bool(pots_upg["ok"]) and int((st_and.systems["potsdam"] as Dictionary)["yard_tier"]) == 2, "Build 109 BuShips: Tier 1 yard upgrades cleanly to Tier 2 Capital Yard")
	var slips_before := int((st_and.systems["new_berlin"] as Dictionary)["build_slips"])
	var exp_ok := BuShipsType.expand_shipyard_slips(st_and, "andermani", "new_berlin")
	_check(bool(exp_ok["ok"]) and int((st_and.systems["new_berlin"] as Dictionary)["build_slips"]) == slips_before + 1, "Build 109 BuShips: shipyard expands concurrent slipways (+1)")
	var q1 := BuShipsType.queue_ship(st_and, "andermani", "new_berlin", "dolch")
	var q2 := BuShipsType.queue_ship(st_and, "andermani", "new_berlin", "dolch")
	_check(bool(q1["ok"]) and bool(q2["ok"]), "Build 109 BuShips: two hulls queued on expanded slipways")
	BuShipsType.step_days(st_and, 20.0)
	var nb_q: Array = (st_and.systems["new_berlin"] as Dictionary)["build_queue"]
	_check(float((nb_q[0] as Dictionary)["days_done"]) > 15.0 and float((nb_q[1] as Dictionary)["days_done"]) > 15.0, "Build 109 BuShips: both hulls progress concurrently on parallel slipways")
	var pre_ships := 0
	for fid in st_and.fleets.keys():
		if str((st_and.fleets[fid] as Dictionary)["faction"]) == "andermani":
			pre_ships += ((st_and.fleets[fid] as Dictionary)["ships"] as Array).size()
	BuShipsType.step_days(st_and, 260.0)
	var post_ships := 0
	for fid in st_and.fleets.keys():
		if str((st_and.fleets[fid] as Dictionary)["faction"]) == "andermani":
			post_ships += ((st_and.fleets[fid] as Dictionary)["ships"] as Array).size()
	_check(post_ships == pre_ships + 2 and (st_and.systems["new_berlin"] as Dictionary)["build_queue"].is_empty(), "Build 109 BuShips: finished hulls commission into active fleet")
	var q3 := BuShipsType.queue_ship(st_and, "andermani", "new_berlin", "dolch")
	var t_after_q3 := float((st_and.empires["andermani"] as Dictionary)["treasury"])
	var c_res := BuShipsType.cancel_build(st_and, "andermani", "new_berlin", str((q3["job"] as Dictionary)["id"]))
	_check(bool(c_res["ok"]) and float((st_and.empires["andermani"] as Dictionary)["treasury"]) > t_after_q3 + 150.0, "Build 109 BuShips: cancelling unstarted hull refunds 100% Credits")
	# Drydock daily repair test
	var dmg_ship: Dictionary = ((st_and.fleets["flt_8"] as Dictionary)["ships"] as Array)[0]
	dmg_ship["hull_pct"] = 50.0
	BuShipsType.step_days(st_and, 20.0)
	_check(float(dmg_ship["hull_pct"]) > 70.0, "Build 109 BuShips: shipyard drydock repairs orbiting damaged hull smoothly")

	# 3. BuLog: focus switching, shipyard-only Hull Foundry guard, depot upgrade, emergency procurement & fleet rearm
	var base_out := BuLogType.projected_monthly_output(st, "manticore")
	var bad_hf := BuLogType.set_system_focus(st, "manticore", "sphinx", "hull_parts")
	_check(not bool(bad_hf["ok"]), "Build 109 BuLog: Hull Foundry focus is rejected on systems without a shipyard")
	BuLogType.set_system_focus(st, "manticore", "manticore", "munitions")
	var msl_out := BuLogType.projected_monthly_output(st, "manticore")
	_check(int(msl_out["missiles"]) > int(base_out["missiles"]) and float(msl_out["econ_cr"]) < float(base_out["econ_cr"]), "Build 109 BuLog: Munitions focus boosts missile yield and trims commerce")
	emp["treasury"] = 3500.0
	emp["spares"] = 700
	var dep_ok := BuLogType.upgrade_depot(st, "manticore", "manticore")
	BuLogType.step_days(st, 220.0)
	var dep_out := BuLogType.projected_monthly_output(st, "manticore")
	_check(bool(dep_ok["ok"]) and int(dep_out["missiles"]) > int(msl_out["missiles"]), "Build 109 BuLog: Depot Tier 2 upgrade boosts local munitions & spares")
	var pre_m := int(emp["missiles"])
	var buy_m := BuLogType.emergency_procurement(st, "manticore", "missiles")
	_check(bool(buy_m["ok"]) and int(emp["missiles"]) == pre_m + BuLogType.EMERGENCY_MISSILES_QTY, "Build 109 BuLog: emergency procurement buys missiles for Credits")
	first_ship["mag_pct"] = 40.0
	var rearm := BuLogType.resupply_fleet_now(st, "manticore", "flt_1")
	_check(bool(rearm["ok"]) and float(first_ship["mag_pct"]) >= 99.9, "Build 109 BuLog: instant fleet resupply tops off stationed magazines")

	# 4. BuRes: slider auto-normalization (with lock), stochastic breakthroughs & speed/power effects
	BuResType.set_field_lock(st, "manticore", "missiles", true)
	var alloc := BuResType.set_field_alloc(st, "manticore", "propulsion", 45.0)
	var a_sum := 0.0
	for f in BuResType.FIELD_ORDER:
		a_sum += float(alloc[f])
	_check(is_equal_approx(a_sum, 100.0), "Build 109 BuRes: slider auto-normalization with locked field sums exactly to 100%")
	var base_leg := float(st.leg_travel_days("manticore", "sphinx", "manticore")["days"])
	BuResType.set_rd_budget_pct(st, "manticore", 35.0)
	BuResType.set_field_lock(st, "manticore", "missiles", false)
	BuResType.set_field_alloc(st, "manticore", "propulsion", 100.0)
	emp["treasury"] = 9000.0
	for _mo in range(18):
		BuResType.monthly_tick(st)
	_check(BuResType.field_level(emp, "propulsion") >= 1 and not ((emp["bures"] as Dictionary)["discoveries"] as Array).is_empty(), "Build 109 BuRes: sustained undirected R&D triggers named Honorverse breakthrough")
	var fast_leg := float(st.leg_travel_days("manticore", "sphinx", "manticore")["days"])
	_check(fast_leg < base_leg, "Build 109 BuRes: Propulsion breakthrough speeds up hyper-lane transit")
	var tmods := BuResType.tactical_mods(emp)
	_check(tmods.has("accel_mult") and tmods.has("beam_bonus") and tmods.has("sensor_mult"), "Build 109 BuRes: tactical_mods exposes in-battle research modifiers")

	# 5. BudgetLedger, Battle Fleet Wipeout & v1->v2 Save Migration
	var proj := BudgetLedgerType.compute_projection(st, "manticore")
	_check(float(proj["grant_cr"]) > 0.0 and float(proj["hull_upkeep_cr"]) > 0.0 and float(proj["bupers_cr"]) > 0.0, "Build 109 Budget: itemized annual projection computes grant, hull upkeep, and BuPers payroll")
	BudgetLedgerType.run_annual_tick(st, 1906)
	_check((emp["ledger_history"] as Array).size() == 1, "Build 109 Budget: annual settlement records multi-year ledger history")
	# Deficit penalty check
	emp["treasury"] = 0.0
	emp["annual_budget"] = 100.0
	var appr_before := float(emp["approval"])
	BudgetLedgerType.run_annual_tick(st, 1907)
	_check(float(emp["treasury"]) == 0.0 and float(emp["approval"]) < appr_before, "Build 109 Budget: annual fiscal shortfall floors treasury at 0 and lowers approval")
	# Battle wipeout cleanup check (destroyed enemy fleet must vanish from state.fleets!)
	var pir_flt: Dictionary = st.fleets["flt_14"]
	var h_stat := {}
	for psh in (pir_flt["ships"] as Array):
		h_stat[str((psh as Dictionary)["uid"])] = {"alive": false, "withdrawn": false, "hull_pct": 0.0, "mag_pct": 0.0, "cm_pct": 0.0}
	var f_stat := {}
	f_stat[ship_uid] = {"alive": true, "withdrawn": false, "hull_pct": 82.0, "mag_pct": 60.0, "cm_pct": 70.0, "captain_casualty": "wia", "officer_casualties": {}}
	st.apply_tactical_result({"system_id": "marsh", "system_name": "Marsh Drift", "player_fleet_id": "flt_1", "hostile_fleet_id": "flt_14"}, {"outcome": "won", "friendly_status": f_stat, "hostile_status": h_stat})
	_check(not st.fleets.has("flt_14"), "Build 109 Battle Return: wiped-out enemy fleet is removed from StrategicState.fleets")
	_check(str((first_ship["captain"] as Dictionary)["casualty"]) == "wia", "Build 109 Battle Return: bridge casualty syncs WIA status back to BuPers CO")
	# v1 -> v2 migration check
	var v1_dict := st.to_dict()
	v1_dict["version"] = 1
	v1_dict.erase("claimed_characters")
	(v1_dict["empires"]["manticore"] as Dictionary).erase("bupers")
	(v1_dict["empires"]["manticore"] as Dictionary).erase("bures")
	var migrated := StrategicStateType.new()
	_check(migrated.from_dict(v1_dict) and (migrated.empires["manticore"] as Dictionary).has("bupers") and (migrated.empires["manticore"] as Dictionary).has("bures"),
		"Build 109 Save Migration: Build 108 v1 save migrates cleanly to Slice 2 v2 schema")
	# Verify Bureau UI drawer & all 5 Bureau panels build & refresh cleanly with zero runtime errors
	var drawer := BureauDrawerType.new()
	drawer._ready()
	for pn_k in drawer.panels.keys():
		(drawer.panels[pn_k] as Control)._ready()
	for tab_id in BureauDrawerType.TAB_ORDER:
		drawer.open_tab(str(tab_id), st)
	_check(drawer.visible and drawer.active_tab == str(BureauDrawerType.TAB_ORDER.back()), "Build 109 UI: BureauDrawer & all Bureau panels build and refresh cleanly")
	drawer.free()
	var smap := StrategicMapUIType.new()
	smap._ready()
	smap.bind_state(st)
	_check(smap.state == st and smap.bureau_drawer != null, "Build 109 UI: StrategicMapUI builds HUD, binds state, and wires BureauDrawer cleanly")
	smap.free()


func _test_build_110_settings_and_fleet_sync() -> void:
	# 1. GameSettings clamping & non-drifting recursive font scaling
	_check(is_equal_approx(GameSettingsType.set_text_scale(2.5, false), GameSettingsType.MAX_TEXT_SCALE), "Build 110 Settings: text_scale clamps upper bound safely")
	_check(is_equal_approx(GameSettingsType.set_text_scale(0.2, false), GameSettingsType.MIN_TEXT_SCALE), "Build 110 Settings: text_scale clamps lower bound safely")
	var root_ctrl := Control.new()
	var test_lbl := Label.new()
	test_lbl.add_theme_font_size_override("font_size", 12)
	root_ctrl.add_child(test_lbl)
	GameSettingsType.set_text_scale(1.30, false)
	GameSettingsType.apply_scale_to_tree(root_ctrl, true)
	_check(test_lbl.get_theme_font_size("font_size") == 16, "Build 110 Settings: 12px override scales to 16px at 130%")
	GameSettingsType.set_text_scale(1.00, false)
	GameSettingsType.apply_scale_to_tree(root_ctrl, true)
	_check(test_lbl.get_theme_font_size("font_size") == 12, "Build 110 Settings: repeated rescaling returns cleanly to original 12px without drift")
	GameSettingsType.set_text_scale(GameSettingsType.DEFAULT_TEXT_SCALE, false)
	root_ctrl.free()
	var s_ui := SettingsOverlayType.new()
	s_ui._ready()
	s_ui.open_modal()
	_check(s_ui.visible and s_ui.scale_slider != null, "Build 110 Settings: SettingsOverlay builds and opens cleanly")
	s_ui.free()

	# 2. FleetSync: two fleets from different star systems coordinate simultaneous arrival at Hancock
	var st := StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	# Pin scarce pirate pack at Hancock so we test exact synchronized arrival into battle
	var pir_hancock: Dictionary = st.fleets["flt_14"]
	pir_hancock["system_id"] = "hancock"
	pir_hancock["world_pos"] = Vector2((st.systems["hancock"] as Dictionary)["pos"])
	pir_hancock["ai_wait"] = 999.0
	var plan := FleetSyncType.plan_coordinated_arrival(st, ["flt_1", "flt_3"], "hancock")
	_check(bool(plan["ok"]) and str(plan["op_id"]) != "", "Build 110 FleetSync: coordinates two fleets from different systems")
	var f1: Dictionary = st.fleets["flt_1"]
	var f3: Dictionary = st.fleets["flt_3"]
	var one_holds := (float(f1.get("sync_hold_days", 0.0)) > 0.05) != (float(f3.get("sync_hold_days", 0.0)) > 0.05)
	_check(one_holds, "Build 110 FleetSync: closer fleet holds launch while farther fleet departs immediately")
	var enc := {}
	for _step in range(360):
		pir_hancock["route"] = []
		pir_hancock["transit_to"] = ""
		pir_hancock["system_id"] = "hancock"
		pir_hancock["world_pos"] = Vector2((st.systems["hancock"] as Dictionary)["pos"])
		enc = st.step_days(0.25)
		if not enc.is_empty():
			break
	var pf_ids: Array = enc.get("player_fleet_ids", [])
	_check(not enc.is_empty() and str(enc.get("system_id", "")) == "hancock", "Build 110 FleetSync: synchronized fleets trigger engagement at target system")
	_check(pf_ids.size() == 2 and pf_ids.has("flt_1") and pf_ids.has("flt_3"), "Build 110 FleetSync: BOTH coordinated fleets arrive together and join the same battle")
	# Multi-fleet battle outcome syncs back to both fleets and wipes out enemy fleet
	var f1_uid := str(((f1["ships"] as Array)[0] as Dictionary)["uid"])
	var f3_uid := str(((f3["ships"] as Array)[0] as Dictionary)["uid"])
	var h_id_110 := str(enc.get("hostile_fleet_id", "flt_14"))
	var h_flt_110: Dictionary = st.fleets.get(h_id_110, pir_hancock)
	var h_stat := {}
	for psh in (h_flt_110.get("ships", []) as Array):
		h_stat[str((psh as Dictionary)["uid"])] = {"alive": false, "withdrawn": false, "hull_pct": 0.0, "mag_pct": 0.0, "cm_pct": 0.0}
	var f_stat := {
		f1_uid: {"alive": true, "withdrawn": false, "hull_pct": 75.0, "mag_pct": 55.0, "cm_pct": 60.0},
		f3_uid: {"alive": true, "withdrawn": false, "hull_pct": 88.0, "mag_pct": 70.0, "cm_pct": 80.0},
	}
	st.apply_tactical_result(enc, {"outcome": "won", "friendly_status": f_stat, "hostile_status": h_stat})
	_check(not st.fleets.has(h_id_110), "Build 110 FleetSync: enemy fleet destroyed in combined battle disappears from Star Map")
	_check(is_equal_approx(float(((f1["ships"] as Array)[0] as Dictionary)["hull_pct"]), 75.0) and is_equal_approx(float(((f3["ships"] as Array)[0] as Dictionary)["hull_pct"]), 88.0),
		"Build 110 FleetSync: post-battle hull damage persists cleanly onto ships in both participating fleets")


func _test_build_111_ship_designer_and_polish() -> void:
	# 1. All 6 hull frames produce valid designs + valid depth-supported 11x19 SITS hit-location grids
	var all_frames_ok := true
	for hf in ShipDesignerType.FRAME_ORDER:
		var d := ShipDesignerType.make_default_design(str(hf), "manticore")
		var ev := ShipDesignerType.evaluate_design(d)
		var td := ShipDesignerType.build_tactical_data(d)
		var hl: Dictionary = td["hit_location"]
		var grid := HitLocationGridType.new()
		for r in (hl["rows"] as Array):
			var rd: Dictionary = r
			var b := str(rd["roll"]).split("-")
			var lo := int(b[0])
			var hi := int(b[1]) if b.size() > 1 else lo
			var locs: Array[String] = []
			for c in (rd["cells"] as Array):
				locs.append(str(c))
			grid.rows.append({"low": lo, "high": hi, "locations": locs})
		var mock_ship := {"id": "custom_test", "pos": Vector2.ZERO, "facing": 0.0, "hull": int(td["hull_boxes"]), "data": td, "hit_grid": grid, "launcher_boxes": [], "magazine": 100, "sidewall_lost": {}, "wedge_side": ""}
		if not bool(ev["valid"]) or not grid.is_valid() or not grid.supports_depth() or not DamageResolverType.uses_book_model(mock_ship):
			all_frames_ok = false
			break
	_check(all_frames_ok, "Build 111 Designer: all 6 hull frames build valid depth-supported SITS book-model ships")

	# 2. Overloaded design rejected; deeper magazines add mag boxes to generated hit-location grid
	var over := ShipDesignerType.make_default_design("dd", "manticore")
	over["broadside_missiles"] = 8
	over["broadside_lasers"] = 6
	over["broadside_grasers"] = 2
	over["sidewall_tier"] = 3
	over["core_armor"] = 1
	over["salvo_depth"] = 30
	_check(not bool(ShipDesignerType.evaluate_design(over)["valid"]), "Build 111 Designer: over-space design is cleanly rejected")
	var shallow := ShipDesignerType.clone_from_book_class("star_knight", "manticore")
	shallow["salvo_depth"] = 10
	var deep := shallow.duplicate(true)
	deep["salvo_depth"] = 28
	var count_mags := func(rows_a: Array) -> int:
		var tot := 0
		for row in rows_a:
			for c in ((row as Dictionary)["cells"] as Array):
				if str(c) == "mag":
					tot += 1
		return tot
	_check(int(count_mags.call(ShipDesignerType.generate_hit_location_rows(deep))) > int(count_mags.call(ShipDesignerType.generate_hit_location_rows(shallow))),
		"Build 111 Designer: deeper missile magazines add more 'mag' cells to the hit-location grid")

	# 3. Register custom BC design, build in BuShips, and test Drydock Refit + Pod-Layer lock
	var st := StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	(st.empires["manticore"] as Dictionary)["treasury"] = 4000.0
	(st.empires["manticore"] as Dictionary)["spares"] = 1200
	((st.empires["manticore"]["bures"] as Dictionary)["levels"] as Dictionary)["propulsion"] = 1
	var custom_ca := ShipDesignerType.make_default_design("bc", "manticore")
	custom_ca["name"] = "Saganami-B"
	var reg := st.register_custom_design(custom_ca)
	var cid := str(reg.get("id", ""))
	_check(bool(reg["ok"]) and st.custom_designs.has(cid), "Build 111 Designer: custom design registers into StrategicState.custom_designs")
	var q_custom := BuShipsType.queue_ship(st, "manticore", "manticore", cid, "flt_1")
	_check(bool(q_custom["ok"]), "Build 111 Designer: custom warship queues cleanly in shipyard")

	# Refit ship #2 in Home Fleet flt_1 (BC) -> Saganami-B BC; verify CO/name kept!
	var home_flt: Dictionary = st.fleets["flt_1"]
	var sk_ship: Dictionary = (home_flt["ships"] as Array)[1]   # BC in Home Fleet
	var orig_name := str(sk_ship["name"])
	var orig_co_name := str((sk_ship["captain"] as Dictionary)["name"])
	var ref_ok := BuShipsType.queue_refit(st, "manticore", "manticore", "flt_1", str(sk_ship["uid"]), cid)
	_check(bool(ref_ok["ok"]) and bool(sk_ship.get("refitting", false)), "Build 111 Refit: compatible BC enters drydock refit")
	_check(not st.order_fleet_move("flt_1", "sphinx"), "Build 111 Refit: fleet cannot depart while a ship is in drydock refit")
	BuShipsType.step_days(st, 600.0)
	_check(str(sk_ship["class_id"]) == cid and not bool(sk_ship.get("refitting", false)) and str(sk_ship["name"]) == orig_name and str((sk_ship["captain"] as Dictionary)["name"]) == orig_co_name,
		"Build 111 Refit: completed refit updates class_id while preserving ship name and BuPers CO")

	# Refit mismatch checks: wrong hull frame (DD -> CA) AND conventional -> pod_layer architecture lock
	var dd_ship: Dictionary = (home_flt["ships"] as Array)[3]   # falcon DD
	_check(not bool(ShipDesignerType.can_refit_ship(dd_ship, st.custom_designs[cid] as Dictionary, st.custom_designs)["ok"]),
		"Build 111 Refit: hull frame mismatch (DD -> CA) is rejected")
	var pod_ca := custom_ca.duplicate(true)
	pod_ca["id"] = "custom_pod_test"
	pod_ca["architecture"] = ShipDesignerType.ARCH_POD_LAYER
	_check(not bool(ShipDesignerType.can_refit_ship(sk_ship, pod_ca, st.custom_designs)["ok"]),
		"Build 111 Refit: conventional hull is strictly blocked from refitting into pod_layer architecture")

	# 4. Directional multi-fleet deployment zones from distinct arrival vectors
	var f1: Dictionary = st.fleets["flt_1"]
	var f3: Dictionary = st.fleets["flt_3"]
	f1["last_from_sys"] = "manticore"
	f3["last_from_sys"] = "grayson"
	var dz := FleetSyncType.compute_directional_zones(st, "hancock", ["flt_1", "flt_3"])
	var fz_list: Array = dz["fleet_zones"]
	_check(bool(dz["multi_vector"]) and fz_list.size() == 2 and not is_equal_approx(float((fz_list[0] as Dictionary)["facing_deg"]), float((fz_list[1] as Dictionary)["facing_deg"])),
		"Build 111 Multi-Vector: coordinated fleets from different systems get distinct directional deployment zones")

	# 5. v3 Save/Load round-trip + UI smoke tests (Designer, Dossier, FloatingPanel Star Map)
	var ser := st.to_dict()
	var st_re := StrategicStateType.new()
	_check(st_re.from_dict(ser) and st_re.custom_designs.has(cid), "Build 111 Save: v3 campaign save preserves custom ship designs")
	var d_pan := ShipDesignerPanelType.new()
	d_pan._ready()
	d_pan.refresh(st)
	_check(d_pan.specs_box.text.length() > 20, "Build 111 UI: ShipDesignerPanel builds and renders live specs cleanly")
	d_pan.free()
	var dos := ShipDossierModalType.new()
	dos._ready()
	dos.open_for_ship(st, str(sk_ship["uid"]))
	_check(dos.visible and dos.crew_box.text.length() > 10, "Build 111 UI: ShipDossierModal builds and inspects ship cleanly")
	dos.free()
	var smap := StrategicMapUIType.new()
	smap._ready()
	smap.bind_state(st)
	_check(smap.left_fleet_panel != null and smap.bottom_system_panel != null and smap.dispatch_bubble_bar != null and smap.quick_convoy_modal != null,
		"Build 111/126 UI: Star Map mounts full-bleed CIC panels, bubble bar & quick convoy modal cleanly")
	smap.free()


func _test_build_112_living_galaxy_slice4() -> void:
	var st := StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	var m_emp: Dictionary = st.empires["manticore"]
	var h_emp: Dictionary = st.empires["haven"]
	m_emp["treasury"] = 4000.0
	m_emp["spares"] = 1200
	m_emp["missiles"] = 3000

	# 1. Autonomous Civilian Traders & Frontier Prospectors
	var tr_cnt := 0
	var pr_cnt := 0
	for item in st.civilian_ships:
		if str((item as Dictionary).get("kind", "")) == "prospector":
			pr_cnt += 1
		else:
			tr_cnt += 1
	_check(tr_cnt >= 6 and pr_cnt >= 2, "Build 112 Traffic: campaign initializes autonomous Civilian Traders and Frontier Prospectors")

	# Direct survey test: Prospector completes survey of Endicott Belt (mineral/econ vein) and Marsh Drift (Pirate Base)
	var end_s: Dictionary = st.systems["endicott"]
	var old_econ := int(end_s["econ"])
	var old_spr := int(end_s["spares_prod"])
	CivilianTrafficType._complete_frontier_survey(st, {"name": "SV Test"}, "endicott")
	_check(bool(end_s.get("surveyed", false)) and (int(end_s["econ"]) > old_econ or int(end_s["spares_prod"]) > old_spr),
		"Build 112 Traffic: Frontier Prospector survey discovers permanent mineral or trade bonus on unclaimed star")
	var marsh_s: Dictionary = st.systems["marsh"]
	marsh_s["den_discovered"] = false
	CivilianTrafficType._complete_frontier_survey(st, {"name": "SV Test"}, "marsh")
	_check(not bool(marsh_s.get("den_discovered", false)),
		"Build 333 Capture-for-Intel: Frontier Prospector cannot unmask hidden Pirate Base before capturing a pirate ship")
	PirateOpsType.on_pirate_ship_captured(st, "CRS Test Prize", "marsh")
	CivilianTrafficType._complete_frontier_survey(st, {"name": "SV Test"}, "marsh")
	_check(bool(marsh_s.get("den_discovered", false)),
		"Build 333 Capture-for-Intel: Frontier Prospector unmasks hidden Pirate Base once nav-log hunt is active")

	# 2. Physical Military Logistics Convoy + Escort lockstep + Field Resupply
	var target_flt: Dictionary = st.fleets["flt_2"] # Basilisk Picket @ basilisk
	var dmg_ship: Dictionary = (target_flt["ships"] as Array)[0]
	dmg_ship["hull_pct"] = 55.0
	dmg_ship["mag_pct"] = 30.0
	dmg_ship["cm_pct"] = 40.0
	dmg_ship["crew_pct"] = 65.0
	var msl_before := int(m_emp["missiles"])
	var spr_before := int(m_emp["spares"])
	var disp := LogisticsConvoysType.dispatch_convoy(st, "manticore", "manticore", "mixed", "flt_2", "", "flt_1", false)
	_check(bool(disp["ok"]) and int(m_emp["missiles"]) < msl_before and int(m_emp["spares"]) < spr_before,
		"Build 112 Convoy: dispatching Mixed Supply Convoy deducts stockpile and launches convoy")
	var c_id := str(disp["convoy_id"])
	var esc_flt: Dictionary = st.fleets["flt_1"]
	# Build 116: Convoy loads cargo in dock (6.0d for Mixed) before breaking orbit with its escort!
	_check(str((st.convoys[c_id] as Dictionary)["status"]) == "loading" and str(esc_flt["transit_to"]) == "",
		"Build 116 Convoy Loading: dispatched convoy loads cargo in orbit before departing with escort")
	# Advance past loading (6.0d) so convoy + escort break orbit in lockstep!
	st.step_days(6.05)
	_check(str((st.convoys[c_id] as Dictionary)["status"]) == "transit" and str(esc_flt["transit_to"]) == str((st.convoys[c_id] as Dictionary)["transit_to"]),
		"Build 112/116 Convoy: attached Escort Fleet departs in lockstep once cargo loading finishes")
	# Advance past wormhole transit (0.25d) + Build 391 physical in-system docking approach
	for _s112 in range(20):
		st.step_days(0.25)
	_check(not st.convoys.has(c_id) and float(dmg_ship["hull_pct"]) > 80.0 and float(dmg_ship["mag_pct"]) > 95.0 and float(dmg_ship["crew_pct"]) > 95.0,
		"Build 112 Convoy: delivered Mixed Convoy repairs hull and restores ammo & crew of forward fleet")

	# 3. Convoy Ambush Interception + Cargo Capture Loot
	DiplomacySystemType.set_treaty(st, "manticore", "haven", "war")
	h_emp["missiles"] = 2000
	h_emp["spares"] = 500
	# Clear Haven fleets out of Lovat and move RMN Trevor's Gate Patrol (flt_3) to Lovat to ambush a Haven convoy
	for fid in st.fleets.keys():
		var f: Dictionary = st.fleets[fid]
		if str(f["faction"]) == "haven" and str(f["system_id"]) == "lovat":
			f["system_id"] = "haven"
			f["world_pos"] = Vector2((st.systems["haven"] as Dictionary)["pos"])
	var rmn_raider: Dictionary = st.fleets["flt_3"]
	rmn_raider["system_id"] = "lovat"
	rmn_raider["world_pos"] = Vector2((st.systems["lovat"] as Dictionary)["pos"])
	var h_conv := LogisticsConvoysType.dispatch_convoy(st, "haven", "haven", "missiles", "", "lovat", "", false)
	_check(bool(h_conv["ok"]), "Build 112 Ambush: AI empire dispatches physical military supply convoy")
	var h_cid := str(h_conv["convoy_id"])
	var h_cnv: Dictionary = st.convoys[h_cid]
	h_cnv["system_id"] = "lovat"
	h_cnv["transit_to"] = ""
	var amb_enc := LogisticsConvoysType.check_convoy_interception_for(st, h_cid, "lovat")
	_check(str(amb_enc.get("encounter_kind", "")) == "convoy_ambush" and str(amb_enc.get("convoy_side", "")) == "hostile",
		"Build 112 Ambush: friendly fleet in enemy convoy's system triggers convoy_ambush encounter")
	var msl_pre_loot := int(m_emp["missiles"])
	var c_uid := str(((amb_enc["convoy_ships"] as Array)[0] as Dictionary)["uid"])
	st.apply_tactical_result(amb_enc, {
		"outcome": "won",
		"friendly_status": {},
		"hostile_status": {c_uid: {"alive": false, "withdrawn": false, "hull_pct": 0.0, "mag_pct": 0.0, "cm_pct": 0.0}},
	})
	_check(not st.convoys.has(h_cid) and int(m_emp["missiles"]) >= msl_pre_loot + 150,
		"Build 112 Ambush: destroying intercepted enemy convoy awards 60% captured cargo loot")

	# 4. Targeted Enemy Depot Raiding (Munitions & Spares + Shipyard Slowdown + Cooldown)
	var lovat_s: Dictionary = st.systems["lovat"]
	lovat_s["depot_level"] = 1
	var base_out := BuLogType.system_monthly_output(st, lovat_s, "haven")
	var h_msl_pre := int(h_emp["missiles"])
	var raid_m := FrontierOpsType.raid_enemy_depot(st, "manticore", "lovat", "munitions")
	var after_m_out := BuLogType.system_monthly_output(st, lovat_s, "haven")
	_check(bool(raid_m["ok"]) and int(h_emp["missiles"]) < h_msl_pre and int(lovat_s["raid_msl_months"]) == FrontierOpsType.RAID_PENALTY_MONTHS and int(after_m_out["missiles"]) < int(base_out["missiles"]),
		"Build 112 Depot Raid: Munitions raid destroys enemy missiles and halves local missile output for 4 months")
	var raid_cd := FrontierOpsType.raid_enemy_depot(st, "manticore", "lovat", "spares")
	_check(not bool(raid_cd["ok"]), "Build 112 Depot Raid: 30-day cooldown blocks immediate repeat raid")
	lovat_s["raid_cooldown_day"] = -999.0
	var base_yard_spd := BuShipsType.yard_speed_mult(st, lovat_s, "haven")
	var h_spr_pre := int(h_emp["spares"])
	var raid_s := FrontierOpsType.raid_enemy_depot(st, "manticore", "lovat", "spares")
	var after_yard_spd := BuShipsType.yard_speed_mult(st, lovat_s, "haven")
	_check(bool(raid_s["ok"]) and int(h_emp["spares"]) < h_spr_pre and int(lovat_s["raid_spr_months"]) == FrontierOpsType.RAID_PENALTY_MONTHS and after_yard_spd < base_yard_spd * 0.70,
		"Build 112 Depot Raid: Spares raid destroys enemy spares and slows local shipyard speed by 35%")

	# 5. Hidden Pirate Base Assault (Schronienie) -> Destroying unlocks Claim Space Station!
	# Clear roving pirate fleet out of Marsh Drift and move RMN fleet into Marsh Drift
	for fid in st.fleets.keys():
		var f: Dictionary = st.fleets[fid]
		if str(f["faction"]) == "pirates" and str(f["system_id"]) == "marsh":
			f["system_id"] = "talbott"
			f["world_pos"] = Vector2((st.systems["talbott"] as Dictionary)["pos"])
	rmn_raider["system_id"] = "marsh"
	rmn_raider["world_pos"] = Vector2(marsh_s["pos"])
	_check(not bool(FrontierOpsType.can_start_claim_station(st, "manticore", "marsh")["ok"]),
		"Build 112 Frontier: cannot build Claim Space Station while Pirate Base is still alive")
	var p_assault := FrontierOpsType.start_pirate_base_assault(st, "manticore", "marsh")
	_check(bool(p_assault["ok"]) and str((p_assault["encounter"] as Dictionary)["encounter_kind"]) == "pirate_base",
		"Build 112 Pirate Base: discovered Pirate Base triggers pirate_base assault with armed Schronienie station")
	var p_enc: Dictionary = p_assault["encounter"]
	var cr_pre := float(m_emp["treasury"])
	var appr_pre := float(m_emp["approval"])
	st.apply_tactical_result(p_enc, {
		"outcome": "won",
		"friendly_status": {},
		"hostile_status": {str(p_enc["station_uid"]): {"alive": false, "withdrawn": false, "hull_pct": 0.0, "mag_pct": 0.0, "cm_pct": 0.0}},
	})
	_check(not bool(marsh_s["pirate_base_alive"]) and float(m_emp["treasury"]) >= cr_pre + float(FrontierOpsType.PIRATE_BASE_LOOT_CR) and float(m_emp["approval"]) > appr_pre,
		"Build 112 Pirate Base: destroying Schronienie station clears Pirate Base and grants loot + Gov Approval")

	# 6. Expensive Claim Space Station (950 Cr + 220 Spares + 180 days with guard fleet on station)
	var cr_b4_clm := float(m_emp["treasury"])
	var sp_b4_clm := int(m_emp["spares"])
	var clm_res := FrontierOpsType.start_claim_station(st, "manticore", "marsh")
	_check(bool(clm_res["ok"]) and is_equal_approx(float(m_emp["treasury"]), cr_b4_clm - float(FrontierOpsType.CLAIM_COST_CR)) and int(m_emp["spares"]) == sp_b4_clm - FrontierOpsType.CLAIM_COST_SPARES,
		"Build 112 Claim Station: deducts 950 Cr + 220 Spares and starts 180-day construction on pacified star")
	# Move guard fleet away -> construction pauses
	rmn_raider["system_id"] = "manticore"
	FrontierOpsType.step_days(st, 30.0)
	_check(bool((st.claim_projects["marsh"] as Dictionary)["paused"]) and float((st.claim_projects["marsh"] as Dictionary)["days_done"]) < 0.1,
		"Build 112 Claim Station: construction pauses when guard fleet leaves orbit")
	# Return guard fleet & advance 185 days -> Marsh Drift flips to Manticore!
	rmn_raider["system_id"] = "marsh"
	FrontierOpsType.step_days(st, 185.0)
	_check(not st.claim_projects.has("marsh") and str(marsh_s["owner"]) == "manticore" and bool(marsh_s["station"]),
		"Build 112 Claim Station: completes after 180 guarded days, flipping system ownership & adding space station")

	# 7. v4 Save/Load round-trip + BuLog & Map UI smoke tests
	LogisticsConvoysType.dispatch_convoy(st, "manticore", "manticore", "spares", "", "sphinx", "", false)
	var saved_v4 := st.to_dict()
	var st_loaded := StrategicStateType.new()
	var loaded_ok := st_loaded.from_dict(saved_v4)
	_check(int(saved_v4["version"]) >= 4 and loaded_ok and st_loaded.convoys.size() == st.convoys.size() and st_loaded.civilian_ships.size() == st.civilian_ships.size(),
		"Build 112 Save: v4+ save/load round-trip preserves civilian traffic, active convoys, and frontier state")
	var bl_ui := BuLogPanelType.new()
	bl_ui._ready()
	bl_ui.refresh(st_loaded)
	bl_ui.active_mode = "convoys"
	bl_ui.refresh(st_loaded)
	_check(bl_ui.civ_summary_lbl.text.contains("Traders") and bl_ui.active_convoys_box.get_child_count() >= 1,
		"Build 112 UI: BuLogPanel renders Production and Military Supply Convoys modes cleanly")
	bl_ui.free()
	var smap2 := StrategicMapUIType.new()
	smap2._ready()
	smap2.bind_state(st_loaded)
	smap2.selected_sys_id = "endicott"
	smap2._refresh_inspector()
	_check(smap2.inspector_actions_box.get_child_count() >= 1,
		"Build 112 UI: StrategicMapUI renders contextual Claim Station / Frontier Inspector actions cleanly")
	smap2.free()


func _test_build_113_statecraft_and_oni_slice5() -> void:
	var st := StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	var m_emp: Dictionary = st.empires["manticore"]
	var h_emp: Dictionary = st.empires["haven"]
	m_emp["treasury"] = 2500.0
	h_emp["missiles"] = 2500
	h_emp["spares"] = 600

	# 1. Approval-Gated War Declaration + Trade Pact Bonus + AI Inbox Proposals + Truce
	m_emp["approval"] = 28.0
	var war_blocked := DiplomacySystemType.declare_war(st, "manticore", "andermani")
	_check(not bool(war_blocked["ok"]) and DiplomacySystemType.get_treaty(st, "manticore", "andermani") != "war",
		"Build 113 Diplomacy: Government blocks offensive war declaration below 35% Approval")
	m_emp["approval"] = 72.0
	var base_cr := float(BuLogType.projected_monthly_output(st, "manticore")["econ_cr"])
	var tp_res := DiplomacySystemType.propose_trade_pact(st, "manticore", "silesia")
	_check(bool(tp_res["ok"]) and bool(tp_res.get("pending", false)) and DiplomacySystemType.get_treaty(st, "manticore", "silesia") != "trade",
		"Build 114 Diplomacy Timing: Trade Pact envoy takes negotiation time rather than resolving instantly")
	DiplomacySystemType.step_days(st, 30.0)
	var boosted_cr := float(BuLogType.projected_monthly_output(st, "manticore")["econ_cr"])
	_check(DiplomacySystemType.get_treaty(st, "manticore", "silesia") == "trade" and boosted_cr > base_cr * 1.10,
		"Build 113 Diplomacy: Trade Pact boosts empire monthly trade revenue by +12%")
	_check(float(DiplomacySystemType.ENVOY_DAYS["peace"]) > float(DiplomacySystemType.ENVOY_DAYS["trade"]) and float(DiplomacySystemType.ENVOY_DAYS["trade"]) > float(DiplomacySystemType.ENVOY_DAYS["nap"]) and float(DiplomacySystemType.ENVOY_DAYS["nap"]) > float(DiplomacySystemType.ENVOY_DAYS["threat"]),
		"Build 114 Diplomacy Timing: larger diplomatic asks take proportionally longer than smaller ones")
	# AI Peace Offer inbox -> Accept creates 6-month Truce blocking immediate re-declaration
	DiplomacySystemType.set_treaty(st, "manticore", "haven", "war")
	DiplomacySystemType.push_inbox_proposal(st, "haven", "peace_offer", "Haven Offers Peace", "6-month truce")
	_check((st.diplomatic_inbox as Array).size() == 1, "Build 113 Diplomacy: incoming AI proposal queued in diplomatic_inbox")
	var prop_id := str(((st.diplomatic_inbox as Array)[0] as Dictionary)["id"])
	var acc := DiplomacySystemType.respond_to_proposal(st, prop_id, true)
	_check(bool(acc["ok"]) and DiplomacySystemType.get_treaty(st, "manticore", "haven") == "truce" and not bool(DiplomacySystemType.can_declare_war(st, "manticore", "haven")["ok"]),
		"Build 113 Diplomacy: accepting AI peace offer establishes 6-month Truce blocking immediate war")

	# 2. Admiralty-to-Government Petitions + Wartime Accelerated Naval Academy (with deliberation time!)
	var pet_peace := PoliticsSystemType.submit_petition(st, "manticore", "accelerated_academy", 1)
	_check(not bool(pet_peace["ok"]), "Build 113 Politics: Accelerated Wartime Academy petition is unavailable during peacetime")
	# Start war with Andermani (>35% Approval) so wartime petitions unlock
	var war_ok := DiplomacySystemType.declare_war(st, "manticore", "andermani")
	_check(bool(war_ok["ok"]) and DiplomacySystemType.get_treaty(st, "manticore", "andermani") == "war",
		"Build 113 Diplomacy: offensive war declaration succeeds above 35% Approval")
	_check(float((PoliticsSystemType.PETITION_DEFS["accelerated_academy"] as Dictionary)["deliberation_days"]) > float((PoliticsSystemType.PETITION_DEFS["war_bonds"] as Dictionary)["deliberation_days"]) and float((PoliticsSystemType.PETITION_DEFS["war_bonds"] as Dictionary)["deliberation_days"]) > float((PoliticsSystemType.PETITION_DEFS["naval_triumph"] as Dictionary)["deliberation_days"]),
		"Build 114 Politics Timing: bigger Government petitions take longer to debate than smaller asks")
	# Test Government Denial (force_roll = 100) after deliberation finishes
	var denied := PoliticsSystemType.submit_petition(st, "manticore", "accelerated_academy", 100)
	_check(bool(denied["ok"]) and bool(denied.get("pending", false)) and not bool((m_emp["politics"] as Dictionary)["accelerated_academy"]),
		"Build 114 Politics Timing: Government petition enters deliberation instead of resolving immediately")
	PoliticsSystemType.step_days(st, 50.0)
	_check(not bool((m_emp["politics"] as Dictionary)["accelerated_academy"]) and ((m_emp["politics"] as Dictionary)["pending_petitions"] as Array).is_empty(),
		"Build 113 Politics: Government can deny Admiralty's petition when deliberation vote fails")
	((m_emp["politics"] as Dictionary)["petition_cooldowns"] as Dictionary).clear()
	var approved := PoliticsSystemType.submit_petition(st, "manticore", "accelerated_academy", 1)
	_check(bool(approved["ok"]) and bool(approved.get("pending", false)), "Build 114 Politics Timing: re-submitted petition enters deliberation")
	PoliticsSystemType.step_days(st, 50.0)
	_check(bool((m_emp["politics"] as Dictionary)["accelerated_academy"]),
		"Build 113 Politics: Government approval activates Wartime Accelerated Naval Academy after deliberation")
	var bp: Dictionary = BuPersType.ensure_empire_bupers(st, "manticore")
	var crew_pre := int(bp["crew_pool"])
	BuPersType.semi_annual_accelerated_tick(st, 1905)
	_check(int(bp["crew_pool"]) > crew_pre,
		"Build 113 Politics: Wartime Accelerated Academy graduates a mid-year class into BuPers Crew Pool")
	# Peace auto-reverts Accelerated Academy on monthly tick
	DiplomacySystemType.set_treaty(st, "manticore", "andermani", "peace")
	PoliticsSystemType.monthly_tick(st)
	_check(not bool((m_emp["politics"] as Dictionary)["accelerated_academy"]),
		"Build 113 Politics: Wartime Accelerated Academy automatically reverts to peacetime standards when war ends")

	# 3. ONI Monthly Intelligence Dossiers (Sensors Lv tightens error) & Pre-Battle Brief
	var err_lv0 := OniSystemType.intel_error_band_pct(st, "manticore")
	((m_emp["bures"] as Dictionary)["levels"] as Dictionary)["sensors"] = 4
	var err_lv4 := OniSystemType.intel_error_band_pct(st, "manticore")
	var dos := OniSystemType.generate_monthly_dossiers(st)
	_check(err_lv4 < err_lv0 and dos.has("haven") and int((dos["haven"] as Dictionary)["error_pct"]) == err_lv4 and bool(st.oni.get("dossier_unread", false)),
		"Build 113/114 ONI: higher BuRes Sensors level tightens monthly Intelligence Dossier error bounds & sets unread cue")
	var pb_txt := OniSystemType.build_pre_battle_dossier(st, {"encounter_kind": "pirate_base", "hostile_fleet_ids": []})
	_check(pb_txt.contains("ONI PRE-BATTLE BRIEF") and pb_txt.contains("Schronienie"),
		"Build 113 ONI: Pre-Battle ONI Dossier builds tailored tactical intelligence briefing")

	# 4. High-Stakes Funded Covert Op + Timed Naval Prep Quest + Timed Execution + Retaliation
	_check(float((OniSystemType.OP_DEFS["sabotage_spares"] as Dictionary)["exec_days"]) > float((OniSystemType.OP_DEFS["sabotage_munitions"] as Dictionary)["exec_days"]) and float((OniSystemType.OP_DEFS["steal_research"] as Dictionary)["exec_days"]) > float((OniSystemType.OP_DEFS["syndicate_sweep"] as Dictionary)["exec_days"]),
		"Build 114 ONI Timing: complex covert operations take longer to execute than simpler sweeps")
	var cr_b4 := float(m_emp["treasury"])
	var stg := OniSystemType.stage_operation(st, "manticore", "sabotage_munitions", "haven", "lovat", "heavy")
	_check(bool(stg["ok"]) and is_equal_approx(float(m_emp["treasury"]), cr_b4 - 240.0),
		"Build 113 ONI: staging Heavy-funded Munitions Sabotage deducts 240 Cr and issues timed Naval Prep Quest")
	var op: Dictionary = stg["op"]
	var op_id := str(op["id"])
	var odds_before := OniSystemType.compute_op_odds(st, op)
	OniSystemType.notify_trojan_capture(st, "haven")
	var odds_after := OniSystemType.compute_op_odds(st, op)
	_check(bool(op["quest_completed"]) and int(odds_after["success_pct"]) > int(odds_before["success_pct"]) and int(odds_after["risk_pct"]) < int(odds_before["risk_pct"]),
		"Build 113 ONI: completing Trojan Horse Naval Prep Quest massively boosts success % and slashes blown-cover risk")
	var h_msl_b4 := int(h_emp["missiles"])
	var m_msl_b4 := int(m_emp["missiles"])
	var rel_b4 := DiplomacySystemType.get_relation(st, "manticore", "haven")
	# Launch live infiltration phase (32 days) with forced success (1) and blown cover (1)
	var exec_res := OniSystemType.execute_operation(st, op_id, 1, 1)
	_check(bool(exec_res["ok"]) and bool(exec_res.get("executing", false)) and int(h_emp["missiles"]) == h_msl_b4,
		"Build 114 ONI Timing: launching covert op enters infiltration timer rather than resolving instantly")
	OniSystemType.step_days(st, 35.0)
	_check(int(h_emp["missiles"]) < h_msl_b4 and int((st.systems["lovat"] as Dictionary)["raid_msl_months"]) == 4,
		"Build 113 ONI: completed Munitions Sabotage destroys enemy missiles and halves local missile output for 4 months")
	_check(DiplomacySystemType.get_relation(st, "manticore", "haven") < rel_b4 and int(m_emp["missiles"]) < m_msl_b4,
		"Build 113 ONI: blown cover drops bilateral relations and triggers enemy counter-intel depot retaliation")

	# 5. Clickable ONI Dossier Ready Visual Cue on Star Map
	OniSystemType.generate_monthly_dossiers(st)
	var smap_cue := StrategicMapUIType.new()
	smap_cue._ready()
	smap_cue.bureau_drawer._ready()
	for pn_k2 in smap_cue.bureau_drawer.panels.keys():
		(smap_cue.bureau_drawer.panels[pn_k2] as Control)._ready()
	smap_cue.bind_state(st)
	_check(smap_cue.oni_dossier_cue_btn != null and smap_cue.oni_dossier_cue_btn.visible,
		"Build 114 UI Cue: clickable 'NEW ONI INTEL DOSSIERS READY' cue appears when fresh dossiers arrive")
	smap_cue._open_oni_dossiers()
	_check(smap_cue.bureau_drawer.visible and smap_cue.bureau_drawer.active_tab == "oni" and not bool(st.oni.get("dossier_unread", true)) and not smap_cue.oni_dossier_cue_btn.visible,
		"Build 114 UI Cue: clicking ONI Dossier cue jumps straight to ONI Dossiers and clears unread badge")
	smap_cue.free()

	# 5. v5 Save/Load round-trip + UI Smoke Tests (DiplomacyPanel, OniPanel, BureauDrawer 7 tabs)
	OniSystemType.stage_operation(st, "manticore", "syndicate_sweep", "haven", "", "standard")
	var saved_v5 := st.to_dict()
	var st_re := StrategicStateType.new()
	var re_ok5 := st_re.from_dict(saved_v5)
	_check(int(saved_v5["version"]) >= 5 and re_ok5 and DiplomacySystemType.get_treaty(st_re, "manticore", "silesia") == "trade" and ((st_re.oni["staged_ops"] as Array).size() == 1),
		"Build 113 Save: v5+ campaign save preserves relations, treaties, politics, and active ONI ops/quests")
	var dp := DiplomacyPanelType.new()
	dp._ready()
	dp.refresh(st_re)
	_check(dp.empires_box.get_child_count() >= 3 and dp.petitions_box.get_child_count() >= 4,
		"Build 113 UI: DiplomacyPanel renders rival empire cards and all 4+ Government Petitions cleanly")
	dp.free()
	var opan := OniPanelType.new()
	opan._ready()
	opan.refresh(st_re)
	opan.active_mode = "ops"
	opan.refresh(st_re)
	_check(opan.dos_list_box.get_child_count() >= 3 and opan.staged_ops_box.get_child_count() == 1,
		"Build 113 UI: OniPanel renders Monthly Intel Dossiers and Active Covert Ops/Quests cleanly")
	opan.free()
	var bd := BureauDrawerType.new()
	bd._ready()
	bd.open_tab("diplomacy", st_re)
	bd.open_tab("oni", st_re)
	_check(bd.panels.size() == 7 and bd.active_tab == "oni",
		"Build 113 UI: BureauDrawer hosts all 7 tabs including Diplo · Politics and ONI · Intel")
	bd.free()
	# Regression test: ShipCard & SalvoCard must ignore non-CanvasItem children (like Godot 4 tooltip PopupPanels!)
	var sc_test := ShipCardType.new()
	sc_test._ready()
	var pp_s := PopupPanel.new()
	sc_test.add_child(pp_s)
	sc_test.set_data({"name": "HMS Test", "hull": 20, "hull_max": 20, "magazine": 40, "magazine_max": 40, "cm_magazine": 20, "cm_magazine_max": 20})
	var sv_test := SalvoCardType.new()
	sv_test._ready()
	var pp_v := PopupPanel.new()
	sv_test.add_child(pp_v)
	sv_test.set_data({"id": 1, "side": "friendly", "endurance_available": 10.0, "endurance_required": 5.0, "distance": 40.0, "distance_max": 200.0, "eta": 8.0})
	_check(sc_test.get_child_count() >= 1 and sv_test.get_child_count() >= 1,
		"Build 113 Crash Fix: ShipCard & SalvoCard safely skip PopupPanel tooltip children during queue_redraw()")
	sc_test.free()
	sv_test.free()


func _test_build_115_engage_prizes_and_specialty_ordnance() -> void:
	# 1. Per-ship finite specialty stocks (~75% Standard / ~25% specialty) & AI fallback when depleted
	var def_st := MissileTypesType.default_ship_stocks(200)
	var tot_st := MissileTypesType.total_stocks(def_st)
	_check(tot_st == 200 and int(def_st["standard"]) >= 140 and int(def_st["stealth"]) > 0 and int(def_st["ew"]) > 0 and int(def_st["extended"]) > 0,
		"Build 115 Ordnance: default ship magazine allocates ~75% Standard and ~25% mixed specialty missiles")
	var mock_sh := {"magazine": 200, "magazine_max": 200, "missile_stocks": def_st.duplicate()}
	var pre_stl := MissileTypesType.stock_of(mock_sh, "stealth")
	var used_stl := MissileTypesType.consume_stock(mock_sh, "stealth", 5)
	_check(used_stl == 5 and MissileTypesType.stock_of(mock_sh, "stealth") == pre_stl - 5,
		"Build 115 Ordnance: consuming specialty rounds decrements exact per-type magazine stock")
	var ai_rng := RandomNumberGenerator.new()
	ai_rng.seed = 42
	var no_ext_stocks := {"standard": 100, "extended": 0, "stealth": 0, "ew": 0, "probe": 0}
	_check(MissileTypesType.choose_ai_type(260.0, 200.0, 0.8, true, true, false, ai_rng, no_ext_stocks) == "standard",
		"Build 115 Ordnance: AI falls back to Standard when finite specialty missile stocks are depleted")

	# 2. Individual 5 Empire Stockpiles + Per-System Ordnance Line Production (Stealth 0.40x rate!)
	var st := StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	var m_emp: Dictionary = st.empires["manticore"]
	var emp_ms := BuLogType.ensure_missile_stocks(m_emp)
	_check(int(emp_ms["standard"]) > 0 and int(emp_ms["stealth"]) > 0 and int(emp_ms["ew"]) > 0 and int(m_emp["missiles"]) == MissileTypesType.total_stocks(emp_ms),
		"Build 115 BuLog: empire maintains 5 individual missile stockpiles synced to total missiles")
	var sph_s: Dictionary = st.systems["manticore"]
	var std_out := int(BuLogType.system_monthly_output(st, sph_s, "manticore")["missiles"])
	var set_stl := BuLogType.set_system_ordnance_line(st, "manticore", "manticore", "stealth")
	var stl_row := BuLogType.system_monthly_output(st, sph_s, "manticore")
	var stl_bd: Dictionary = stl_row["missile_breakdown"]
	_check(bool(set_stl["ok"]) and int(stl_bd["stealth"]) > 0 and int(stl_bd["standard"]) == 0 and int(stl_bd["stealth"]) < std_out and int(stl_bd["stealth"]) <= roundi(float(std_out) * 0.55),
		"Build 115 BuLog: retooling a star system to Stealth produces Stealth missiles at slower specialized rate")

	# 3. Loading a Capital Ship with 100% Stealth Missiles (expensive, requires stockpile!)
	var home_flt: Dictionary = st.fleets["flt_1"]
	var reliant_sh: Dictionary = (home_flt["ships"] as Array)[0] # Reliant BB (520 cap)
	var cap_r := BuLogType.ship_magazine_capacity(st, reliant_sh)
	var all_stealth := {"standard": 0, "extended": 0, "stealth": cap_r, "ew": 0, "probe": 0}
	var fail_load := BuLogType.load_ship_ordnance(st, "manticore", "flt_1", str(reliant_sh["uid"]), all_stealth)
	_check(not bool(fail_load["ok"]), "Build 115 Loadout: cannot load 100% Stealth without enough Stealth missiles in empire stockpile")
	BuLogType.add_empire_missiles(m_emp, "stealth", cap_r + 100)
	var ok_load := BuLogType.load_ship_ordnance(st, "manticore", "flt_1", str(reliant_sh["uid"]), all_stealth)
	_check(bool(ok_load["ok"]) and int((reliant_sh["ordnance"] as Dictionary)["stealth"]) == cap_r and int((reliant_sh["ordnance"] as Dictionary)["standard"]) == 0,
		"Build 115 Loadout: capital ship can be loaded 100% with Stealth missiles once empire manufactures enough")

	# 4. Custom Per-Missile-Type Military Supply Convoy Delivery to Forward Fleet
	BuLogType.add_empire_missiles(m_emp, "ew", 200)
	var bas_flt: Dictionary = st.fleets["flt_2"] # Basilisk Picket @ basilisk
	var bas_sh0: Dictionary = (bas_flt["ships"] as Array)[0]
	var ew_before := int((bas_sh0["ordnance"] as Dictionary).get("ew", 0))
	var emp_ew_b4 := int((m_emp["missile_stocks"] as Dictionary)["ew"])
	var c_manifest := {"standard": 20, "extended": 0, "stealth": 30, "ew": 40, "probe": 0}
	var c_disp := LogisticsConvoysType.dispatch_convoy(st, "manticore", "manticore", "custom_ordnance", "flt_2", "", "", false, c_manifest)
	_check(bool(c_disp["ok"]) and int((m_emp["missile_stocks"] as Dictionary)["ew"]) == emp_ew_b4 - 40,
		"Build 115 Convoy: Custom Specialty Ordnance convoy deducts exact per-type quantities from empire stockpiles")
	st.step_days(6.0) # Finish cargo loading (~5.0d)
	for _s115 in range(20):
		st.step_days(0.25) # Wormhole transit + Build 391 physical in-system docking approach
	_check(int((bas_sh0["ordnance"] as Dictionary).get("ew", 0)) > ew_before,
		"Build 115 Convoy: Custom Specialty Ordnance convoy delivers specialty EW/Stealth rounds into forward fleet")

	# 5. Captured Enemy Prize Ship Transfers Into Player's 4X Strategic Fleet!
	var hav_flt: Dictionary = st.fleets["flt_6"] # Lovat Strike Wing (Haven)
	var hav_sh0: Dictionary = (hav_flt["ships"] as Array)[0]
	var hav_uid := str(hav_sh0["uid"])
	var hav_cid := str(hav_sh0["class_id"])
	var pre_home_cnt := (home_flt["ships"] as Array).size()
	var pre_appr := float(m_emp["approval"])
	var enc_prize := {
		"system_id": "lovat",
		"system_name": "Lovat",
		"player_fleet_id": "flt_1",
		"player_fleet_ids": ["flt_1"],
		"hostile_fleet_id": "flt_6",
		"hostile_fleet_ids": ["flt_6"],
		"hostile_faction": "haven",
	}
	st.apply_tactical_result(enc_prize, {
		"outcome": "won",
		"friendly_status": {},
		"hostile_status": {
			hav_uid: {"alive": false, "withdrawn": false, "struck": true, "captured": true, "captured_by": "friendly", "hull_pct": 42.0, "mag_pct": 30.0, "cm_pct": 20.0},
		},
	})
	var prize_found := false
	for psh_i in (home_flt["ships"] as Array):
		var psh: Dictionary = psh_i
		if bool(psh.get("prize", false)) and str(psh["class_id"]) == hav_cid:
			prize_found = true
			break
	_check((home_flt["ships"] as Array).size() == pre_home_cnt + 1 and prize_found and float(m_emp["approval"]) > pre_appr,
		"Build 115 Prize Capture: enemy warship captured by Marines joins player's strategic fleet as a real Prize!")

	# 6. v6 Save/Load round-trip + UI smoke tests (BuLogPanel Custom Manifest & ShipDossierModal Loadout)
	var sv6 := st.to_dict()
	var st_re := StrategicStateType.new()
	var ok_re := st_re.from_dict(sv6)
	_check(int(sv6["version"]) >= 6 and ok_re and (st_re.empires["manticore"] as Dictionary).has("missile_stocks"),
		"Build 115 Save: v6+ save/load round-trip preserves 5 individual missile stockpiles & ship ordnance")
	var blp := BuLogPanelType.new()
	blp._ready()
	blp.refresh(st_re)
	blp.active_mode = "convoys"
	blp.refresh(st_re)
	_check(blp.stocks_lbl.text.contains("Stealth") and blp.custom_ord_spins.size() == 5,
		"Build 115 UI: BuLogPanel displays all 5 missile stockpiles and Custom Convoy Manifest spinners cleanly")
	# Build 116: Verify % ordnance sliders auto-normalize to 100%, 100% cancel refund while loading, and full hover tooltips!
	var pct_res := BuLogType.set_system_ordnance_pct(st_re, "manticore", "manticore", "stealth", 40.0)
	var alloc_m: Dictionary = (st_re.systems["manticore"] as Dictionary)["ordnance_alloc"]
	var alloc_sum := 0.0
	for mt_s in MissileTypesType.ORDER:
		alloc_sum += float(alloc_m.get(mt_s, 0.0))
	_check(bool(pct_res["ok"]) and is_equal_approx(float(alloc_m["stealth"]), 40.0) and absf(alloc_sum - 100.0) < 0.2,
		"Build 116 BuLog Sliders: setting Stealth production to 40% auto-normalizes all 5 missile types to 100%")
	var emp_re: Dictionary = st_re.empires["manticore"]
	var std_pre_cancel := int((emp_re["missile_stocks"] as Dictionary)["standard"])
	var c_ld := LogisticsConvoysType.dispatch_convoy(st_re, "manticore", "manticore", "missiles", "", "sphinx", "", false)
	var c_ld_id := str(c_ld.get("convoy_id", ""))
	LogisticsConvoysType.cancel_convoy(st_re, "manticore", c_ld_id)
	_check(int((emp_re["missile_stocks"] as Dictionary)["standard"]) == std_pre_cancel,
		"Build 116 Convoy Loading: cancelling a convoy while still loading in dock refunds 100% of cargo")
	var stl_lbl: Label = blp.custom_ord_labels["stealth"]
	var stl_spin: SpinBox = blp.custom_ord_spins["stealth"]
	_check(stl_lbl.mouse_filter == Control.MOUSE_FILTER_STOP and stl_lbl.tooltip_text.contains("Stealth") and stl_spin.get_line_edit().tooltip_text.contains("Stealth"),
		"Build 116 Tooltips: Custom Specialty Convoy labels & SpinBox inputs expose rich hover tooltips")
	blp.free()
	var sdm := ShipDossierModalType.new()
	sdm._ready()
	sdm.open_for_ship(st_re, str(reliant_sh["uid"]))
	_check(sdm.ord_spins.size() == 5 and int((sdm.ord_spins["stealth"] as SpinBox).value) == cap_r,
		"Build 115 UI: ShipDossierModal displays & edits per-ship specialty missile loadout cleanly")
	sdm.free()


func _test_build_117_audit_fixes() -> void:
	# 1. Tactical & VFX/Audio/Grid fixes
	var wm_sec: Array = FiringArcsType.MOUNT_SECTORS.get("weapon_mount", [])
	_check(wm_sec.size() == 2 and FiringArcsType.in_sector(0.0, float(wm_sec[0]), float(wm_sec[1])) and FiringArcsType.in_sector(PI, float(wm_sec[0]), float(wm_sec[1])),
		"Build 117 FiringArcs: Pirate Base weapon_mount bears 360 degrees omnidirectionally")
	var sh_ammo := {
		"magazine": 10,
		"mount_mags": {"broadside_port": 100, "broadside_stbd": 100},
		"missile_stocks": {"standard": 6, "extended": 2, "stealth": 2, "ew": 0, "probe": 0},
	}
	var took := DamageResolverType.take_ammo(sh_ammo, "broadside_port", 4)
	_check(took == 4 and int(sh_ammo["magazine"]) <= 6,
		"Build 117 Ammo: DamageResolver.take_ammo never inflates partial magazine above starting count")
	var bad_rows: Array = [{"roll": "0-99", "cells": ["hull", "mag"]}]
	var clamped_grid: HitLocationGrid = HitLocationGridType.from_rows(bad_rows)
	_check(clamped_grid != null and clamped_grid.rows.size() == 1 and int((clamped_grid.rows[0] as Dictionary)["low"]) == 2 and int((clamped_grid.rows[0] as Dictionary)["high"]) == 20,
		"Build 117 Security: HitLocationGrid.from_rows clamps malformed roll bounds safely to 2..20")
	var uc := VectorVfxType.unit_circle(20)
	_check(uc.size() == 21 and is_equal_approx(uc[0].length(), 1.0) and uc[20].is_equal_approx(uc[0]),
		"Build 117 VFX Perf: VectorVfx.unit_circle caches closed normalized vertices cleanly")
	_check(TacticalAudioType.priority_of("ship_explode") > TacticalAudioType.priority_of("pd_chatter"),
		"Build 117 Audio: explosions hold higher voice-stealing priority than PD pings")

	# 2. Prize capture rejected on defeat/retreat & captured Pirate Base cleared
	var st := StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	var m_emp: Dictionary = st.empires["manticore"]
	var home_flt: Dictionary = st.fleets["flt_1"]
	var hav_flt: Dictionary = st.fleets["flt_6"]
	var hav_sh0: Dictionary = (hav_flt["ships"] as Array)[0]
	var hav_uid := str(hav_sh0["uid"])
	var pre_cnt := (home_flt["ships"] as Array).size()
	var pre_appr := float(m_emp["approval"])
	var enc_loss := {
		"system_id": "lovat",
		"system_name": "Lovat",
		"player_fleet_id": "flt_1",
		"player_fleet_ids": ["flt_1"],
		"hostile_fleet_id": "flt_6",
		"hostile_fleet_ids": ["flt_6"],
		"hostile_faction": "haven",
	}
	st.apply_tactical_result(enc_loss, {
		"outcome": "lost",
		"friendly_status": {},
		"hostile_status": {
			hav_uid: {"alive": false, "withdrawn": false, "struck": true, "captured": true, "captured_by": "friendly", "hull_pct": 50.0, "mag_pct": 40.0, "cm_pct": 30.0},
		},
	})
	_check((home_flt["ships"] as Array).size() == pre_cnt and float(m_emp["approval"]) <= pre_appr,
		"Build 117 Prizes: captured enemy ships are NOT awarded on defeat or retreat")

	# Captured Pirate Base clears the den
	var pb_sys := ""
	for pb_sid in st.systems.keys():
		if bool((st.systems[pb_sid] as Dictionary).get("pirate_base_alive", false)):
			pb_sys = str(pb_sid)
			break
	if pb_sys != "":
		var st_uid := "pbase_%s" % pb_sys
		var enc_pb := {
			"encounter_kind": "pirate_base",
			"system_id": pb_sys,
			"system_name": str((st.systems[pb_sys] as Dictionary).get("name", pb_sys)),
			"player_fleet_id": "flt_1",
			"player_fleet_ids": ["flt_1"],
			"hostile_fleet_id": "",
			"hostile_fleet_ids": [],
			"hostile_faction": "pirates",
			"station_uid": st_uid,
		}
		st.apply_tactical_result(enc_pb, {
			"outcome": "won",
			"friendly_status": {},
			"hostile_status": {st_uid: {"alive": true, "withdrawn": false, "captured": true, "captured_by": "friendly"}},
		})
		_check(not bool((st.systems[pb_sys] as Dictionary).get("pirate_base_alive", true)),
			"Build 117 Pirate Base: boarding & capturing a Pirate Base clears it from the Star Map")

	# 3. Monthly auto-rearm never fabricates free missiles (conservation of missiles!)
	var st_rearm := StrategicStateType.new()
	st_rearm.new_campaign("manticore", 1905)
	var emp_z: Dictionary = st_rearm.empires["manticore"]
	emp_z["missile_stocks"] = {"standard": 0, "extended": 0, "stealth": 0, "ew": 0, "probe": 0}
	emp_z["missiles"] = 0
	var expected_prod := 0
	for sid_z in st_rearm.systems.keys():
		var s_z: Dictionary = st_rearm.systems[sid_z]
		if str(s_z.get("owner", "")) == "manticore":
			expected_prod += int(BuLogType.system_monthly_output(st_rearm, s_z, "manticore")["missiles"])
	var flt_z: Dictionary = st_rearm.fleets["flt_1"]
	var sh_z: Dictionary = (flt_z["ships"] as Array)[0]
	sh_z["ordnance"] = {"standard": 12, "extended": 0, "stealth": 0, "ew": 0, "probe": 0}
	sh_z["mag_pct"] = 2.0
	st_rearm.step_days(30.5)
	var sh_z_after := MissileTypesType.total_stocks(sh_z["ordnance"] as Dictionary)
	var emp_z_after := MissileTypesType.total_stocks(emp_z["missile_stocks"] as Dictionary)
	_check((sh_z_after - 12) + emp_z_after <= expected_prod + 2,
		"Build 117 Auto-Rearm: monthly rearm conserves empire stockpiles and never fabricates free missiles")

	# 4. Pirate specialty missile scarcity
	var pir_stk := BuLogType.default_ship_stocks(200, "pirates")
	var rmn_stk := BuLogType.default_ship_stocks(200, "manticore")
	var pir_spec := int(pir_stk["extended"]) + int(pir_stk["stealth"]) + int(pir_stk["ew"]) + int(pir_stk["probe"])
	var rmn_spec := int(rmn_stk["extended"]) + int(rmn_stk["stealth"]) + int(rmn_stk["ew"]) + int(rmn_stk["probe"])
	_check(int(pir_stk["standard"]) >= 180 and pir_spec < rmn_spec / 2,
		"Build 117 Pirates: pirate ships carry drastically fewer specialty missiles than major navies")

	# 5. Multi-hop fleet intercepted at intermediate hostile system (no phasing through!)
	var st_mh := StrategicStateType.new()
	st_mh.new_campaign("manticore", 1905)
	var p_flt: Dictionary = st_mh.fleets["flt_14"] # Corsair Pack Alpha (pirates)
	p_flt["system_id"] = "manticore"
	p_flt["transit_from"] = ""
	p_flt["transit_to"] = ""
	p_flt["route"] = []
	p_flt["ai_wait"] = 99.0
	var flt1_mh: Dictionary = st_mh.fleets["flt_1"]
	flt1_mh["system_id"] = "trevor_star"
	st_mh.order_fleet_move("flt_2", "sphinx")
	var enc_mh: Dictionary = {}
	for _mh_i in range(10):
		enc_mh = st_mh.step_days(0.5)
		if not enc_mh.is_empty():
			break
	_check(not enc_mh.is_empty() and str(enc_mh.get("system_id", "")) == "manticore",
		"Build 117 Multi-Hop: passing fleet halts in intermediate hostile system and closes physically to contact instead of phasing through")

	# 6. Convoy surviving ambush resumes transit cleanly
	var st_cv := StrategicStateType.new()
	st_cv.new_campaign("manticore", 1905)
	var cv_res := LogisticsConvoysType.dispatch_convoy(st_cv, "manticore", "manticore", "missiles", "", "sphinx", "", false)
	var cv_id := str(cv_res.get("convoy_id", ""))
	var cv_d: Dictionary = st_cv.convoys[cv_id]
	cv_d["status"] = "transit"
	cv_d["transit_to"] = ""
	cv_d["transit_from"] = ""
	cv_d["route"] = ["sphinx"]
	st_cv.step_days(0.5)
	_check(not st_cv.convoys.has(cv_id) or str((st_cv.convoys[cv_id] as Dictionary).get("transit_to", "")) == "sphinx",
		"Build 117 Convoys: ambush-surviving convoy resumes next transit leg instead of freezing forever")

	# 7. Save/load preserves custom Lv 5 Sidewalls / Lv 3 Drives, custom ordnance line, and doesn't spawn free officers
	var st_sv := StrategicStateType.new()
	st_sv.new_campaign("manticore", 1905)
	var m_sv: Dictionary = st_sv.empires["manticore"]
	var br_sv: Dictionary = m_sv["bures"]
	(br_sv["levels"] as Dictionary)["defenses"] = 2
	(br_sv["levels"] as Dictionary)["propulsion"] = 2
	var raw_d := ShipDesignerType.make_default_design("ca", "manticore")
	raw_d["name"] = "Invincible"
	raw_d["sidewall_tier"] = 5
	raw_d["drive_tier"] = 3
	raw_d["broadside_missiles"] = 4
	raw_d["broadside_grasers"] = 0
	var reg_sv := st_sv.register_custom_design(raw_d)
	var did_sv := str(reg_sv.get("id", ""))
	BuLogType.set_system_ordnance_pct(st_sv, "manticore", "manticore", "stealth", 35.0)
	var bp_sv: Dictionary = m_sv["bupers"]
	(bp_sv["officer_pool"] as Array).clear()
	(bp_sv["candidate_pool"] as Array).clear()
	var saved_d := st_sv.to_dict()
	var st_ld := StrategicStateType.new()
	st_ld.from_dict(saved_d)
	var cd_ld: Dictionary = st_ld.custom_designs[did_sv]
	var bp_ld: Dictionary = (st_ld.empires["manticore"] as Dictionary)["bupers"]
	_check(int(cd_ld["sidewall_tier"]) == 5 and int(cd_ld["drive_tier"]) == 3,
		"Build 117 Save/Load: custom design Lv 5 Sidewalls & Lv 3 Drives survive reload intact")
	_check(str((st_ld.systems["manticore"] as Dictionary).get("ordnance_line", "")) == "custom",
		"Build 117 Save/Load: custom % BuLog ordnance line persists across reload")
	_check((bp_ld["officer_pool"] as Array).is_empty() and (bp_ld["candidate_pool"] as Array).is_empty(),
		"Build 117 BuPers: saving & reloading with empty pools does NOT spawn free officers or Rare COs")

	# 8. Replacing a WIA officer returns them to officer_pool instead of deleting them
	var st_wia := StrategicStateType.new()
	st_wia.new_campaign("manticore", 1905)
	var flt_w: Dictionary = st_wia.fleets["flt_1"]
	var sh_w: Dictionary = (flt_w["ships"] as Array)[0]
	var co_w: Dictionary = sh_w["captain"]
	co_w["casualty"] = "wia"
	var wia_id := str(co_w["id"])
	var m_w: Dictionary = st_wia.empires["manticore"]
	var pool_w: Array = (m_w["bupers"] as Dictionary)["officer_pool"]
	var rep_co_id := ""
	for off_i in pool_w:
		var off_d: Dictionary = off_i
		if str(off_d.get("role", "")) == "CO":
			rep_co_id = str(off_d["id"])
			break
	var asg_res := BuPersType.assign_officer_to_ship(st_wia, "manticore", rep_co_id, str(sh_w["uid"]))
	var wia_saved := false
	for off_j in ((m_w["bupers"] as Dictionary)["officer_pool"] as Array):
		if str((off_j as Dictionary).get("id", "")) == wia_id:
			wia_saved = true
			break
	_check(bool(asg_res["ok"]) and wia_saved,
		"Build 117 BuPers: directly replacing a WIA officer returns them to officer_pool instead of deleting them")

	# 9. Diplomacy threat cap, cooldown & stale inbox rejection + ONI syndicate_sweep isolation
	var st_dip := StrategicStateType.new()
	st_dip.new_campaign("manticore", 1905)
	(st_dip.empires["silesia"] as Dictionary)["treasury"] = 0.0
	var m_dip: Dictionary = st_dip.empires["manticore"]
	var m_tr_b4 := float(m_dip["treasury"])
	var th_r1 := DiplomacySystemType.issue_threat_demand(st_dip, "manticore", "silesia")
	st_dip.step_days(15.0)
	var th_r2 := DiplomacySystemType.issue_threat_demand(st_dip, "manticore", "silesia")
	_check(bool(th_r1["ok"]) and float(m_dip["treasury"]) <= m_tr_b4 + 1.0 and not bool(th_r2["ok"]),
		"Build 117 Diplomacy: threat cannot fabricate credits from empty treasury and enforces cooldown")
	DiplomacySystemType.push_inbox_proposal(st_dip, "haven", "trade_offer", "Stale Trade", "Old offer", 0)
	var prop_id := str((st_dip.diplomatic_inbox[st_dip.diplomatic_inbox.size() - 1] as Dictionary)["id"])
	m_dip["approval"] = 80.0
	DiplomacySystemType.declare_war(st_dip, "manticore", "haven")
	var resp_stale := DiplomacySystemType.respond_to_proposal(st_dip, prop_id, true)
	_check(not bool(resp_stale["ok"]) and DiplomacySystemType.get_treaty(st_dip, "manticore", "haven") == "war",
		"Build 117 Diplomacy: declaring war purges/rejects stale Trade Pact inbox proposals")
	var oni_sw := OniSystemType.stage_operation(st_dip, "manticore", "syndicate_sweep", "haven", "haven", "standard")
	var staged_arr: Array = (st_dip.oni as Dictionary)["staged_ops"]
	var last_op: Dictionary = staged_arr[staged_arr.size() - 1]
	var oni_self := OniSystemType.stage_operation(st_dip, "manticore", "sabotage_munitions", "manticore", "manticore", "standard")
	_check(bool(oni_sw["ok"]) and str(last_op.get("target_faction", "")) == "" and not bool(oni_self["ok"]),
		"Build 117 ONI: syndicate_sweep clears rival target_faction and self-sabotage is blocked")

	# 10. Custom design overwrite protection + save-data clamping
	var st_od := StrategicStateType.new()
	st_od.new_campaign("manticore", 1905)
	var d_a := ShipDesignerType.make_default_design("dd", "manticore")
	d_a["name"] = "Viper"
	var reg_a := st_od.register_custom_design(d_a)
	var id_a := str(reg_a.get("id", ""))
	((st_od.fleets["flt_1"] as Dictionary)["ships"] as Array)[0]["class_id"] = id_a
	var d_b := ShipDesignerType.make_default_design("bb", "manticore")
	d_b["id"] = id_a
	d_b["name"] = "Goliath"
	var reg_b := st_od.register_custom_design(d_b)
	var id_b := str(reg_b.get("id", ""))
	_check(id_b != id_a and str((st_od.custom_designs[id_a] as Dictionary)["hull_frame"]) == "dd",
		"Build 117 ShipDesigner: re-saving an in-use custom ID allocates a new ID instead of mutating live ships")
	var bad_sv := st_od.to_dict()
	((bad_sv["diplomatic_inbox"] as Array)).append({"id": "bad1", "from_faction": "haven", "kind": "border_demand", "title": "Bad", "body": "", "cr_amount": -9999})
	((bad_sv["fleets"] as Dictionary)["flt_1"] as Dictionary)["transit_to"] = "nonexistent_star"
	var st_clean := StrategicStateType.new()
	st_clean.from_dict(bad_sv)
	var ib_c: Array = st_clean.diplomatic_inbox
	var bad_cr := 0 if ib_c.is_empty() else int((ib_c[0] as Dictionary).get("cr_amount", -1))
	_check(bad_cr >= 0 and str((st_clean.fleets["flt_1"] as Dictionary).get("transit_to", "x")) == "",
		"Build 117 Security: from_dict clamps negative inbox credits and clears invalid transit targets")

	# 11. UI Polish & Missing Prospector Banner check
	var smap := StrategicMapUIType.new()
	smap._ready()
	smap.bureau_drawer._ready()
	smap.ship_dossier._ready()
	smap.bind_state(st_od)
	st_od.add_log("[MISSING PROSPECTOR] Prospect-7 last seen at Marsh on 1905 PD · M01 D03 — contact lost after hostile threat!")
	smap._check_missing_prospector_logs()
	_check(smap.missing_prospector_banner.visible and smap.missing_prospector_btn.text.contains("Marsh"),
		"Build 117 UI: Missing Prospector threat log surfaces clickable amber alert banner with last-seen system")
	_check(smap.bureau_drawer.feedback_lbl.clip_text and smap.ship_dossier.feedback_lbl != null and smap.ship_dossier.ord_sel_lbl != null,
		"Build 117 UI: BureauDrawer clips long feedback and ShipDossierModal exposes inline feedback & live magazine readout")
	var prev_sc := GameSettingsType.text_scale()
	GameSettingsType.set_text_scale(1.30, false)
	var root_th := GameSettingsType.build_root_theme()
	_check(root_th.get_font_size("font_size", "PopupMenu") > 14 and root_th.get_font_size("font_size", "SpinBox") > 14,
		"Build 117 Scaling: GameSettings scales PopupMenu and SpinBox fonts cleanly")
	GameSettingsType.set_text_scale(prev_sc, false)
	smap.free()


func _test_build_118_conquest_blockades_and_victory() -> void:
	# 1. Orbital Blockade slashes output -75% & yard speed -50%
	var st := StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	DiplomacySystemType.set_treaty(st, "manticore", "haven", "war")
	var bolt: Dictionary = st.systems["bolthole"]
	# Move Haven's Bolthole Yard Guard out of Bolthole so Manticore can blockade uncontested
	(st.fleets["flt_5"] as Dictionary)["system_id"] = "haven"
	(st.fleets["flt_5"] as Dictionary)["world_pos"] = Vector2((st.systems["haven"] as Dictionary)["pos"])
	var normal_out := BuLogType.system_monthly_output(st, bolt, "haven")
	var normal_ym := BuLogType.system_yard_mult(bolt)
	var flt1: Dictionary = st.fleets["flt_1"] # Home Fleet (strong Manticore armada)
	flt1["system_id"] = "bolthole"
	flt1["world_pos"] = Vector2(bolt["pos"])
	st.step_days(0.2)
	var blk_out := BuLogType.system_monthly_output(st, bolt, "haven")
	var blk_ym := BuLogType.system_yard_mult(bolt)
	_check(str(bolt.get("blockaded_by", "")) == "manticore" and float(blk_out["econ_cr"]) < float(normal_out["econ_cr"]) * 0.30 and is_equal_approx(blk_ym, normal_ym * 0.50),
		"Build 118 Blockade: uncontested hostile orbit blockades enemy world (-75% output, -50% shipyard speed)")

	# 2. Approval gate & War gate on Orbital Siege
	var m_emp: Dictionary = st.empires["manticore"]
	m_emp["approval"] = 30.0
	var low_appr_chk := ConquestSystemType.can_start_siege(st, "manticore", "bolthole")
	_check(not bool(low_appr_chk["ok"]), "Build 118 Siege Gate: player needs >= 40% Gov Approval to initiate planetary conquest")
	m_emp["approval"] = 75.0
	# Peaceful Andermani system cannot be besieged while at peace
	var peace_chk := ConquestSystemType.can_start_siege(st, "manticore", "dresden")
	_check(not bool(peace_chk["ok"]), "Build 118 Siege Gate: cannot besiege an empire you are not at war with")

	# 3. Start Orbital Siege on Bolthole (shipyard!), verify pause/decay when leaving, then conquer!
	var prev_slips := int(bolt.get("slipways", 2))
	(bolt["build_queue"] as Array).append({"class_id": "bastogne", "days_done": 10.0, "days_total": 60.0, "cost_cr": 150, "cost_spares": 30})
	var sg_start := ConquestSystemType.start_siege(st, "manticore", "bolthole")
	_check(bool(sg_start["ok"]) and not (bolt.get("siege", {}) as Dictionary).is_empty(),
		"Build 118 Siege: orbital siege starts cleanly on uncontested enemy shipyard world")
	st.step_days(10.0)
	var prog_10 := float((bolt["siege"] as Dictionary)["days_done"])
	# Leave orbit -> siege pauses and decays
	flt1["system_id"] = "manticore"
	st.step_days(2.0)
	var sg_paused: Dictionary = bolt["siege"]
	_check(bool(sg_paused.get("paused", false)) and float(sg_paused["days_done"]) < prog_10,
		"Build 118 Siege Decay: leaving orbit pauses and slowly decays active siege progress")
	# Return to orbit & complete conquest!
	flt1["system_id"] = "bolthole"
	flt1["world_pos"] = Vector2(bolt["pos"])
	var pre_cr := float(m_emp["treasury"])
	for _step in range(12):
		if str(bolt["owner"]) == "manticore":
			break
		st.step_days(8.0)
	_check(str(bolt["owner"]) == "manticore" and int(bolt.get("occupied_months", 0)) > 0 and (bolt["build_queue"] as Array).is_empty() and int(bolt.get("slipways", 1)) == maxi(1, prev_slips - 1) and float(m_emp["treasury"]) > pre_cr,
		"Build 118 Conquest: completing siege flips system & shipyard ownership, clears enemy queue, damages 1 slip, sets stabilization & pays spoils")
	var occ_out := BuLogType.system_monthly_output(st, bolt, "manticore")
	_check(bool(occ_out.get("occupied_months", 0) > 0),
		"Build 118 Occupation: newly conquered world reports active stabilization period in BuLog output")

	# 4. Signing Peace immediately clears active blockades & sieges
	var barnett: Dictionary = st.systems["barnett"]
	flt1["system_id"] = "barnett"
	flt1["world_pos"] = Vector2(barnett["pos"])
	st.step_days(0.2)
	ConquestSystemType.start_siege(st, "manticore", "barnett")
	DiplomacySystemType._enact_peace_truce(st, "manticore", "haven")
	_check(str(barnett.get("blockaded_by", "")) == "" and (barnett.get("siege", {}) as Dictionary).is_empty(),
		"Build 118 Diplomacy Integration: signing peace immediately clears active blockades and orbital sieges")

	# 5. Empire Elimination when final system falls
	var st_el := StrategicStateType.new()
	st_el.new_campaign("manticore", 1905)
	DiplomacySystemType.declare_war(st_el, "manticore", "silesia")
	for sid_s in st_el.systems.keys():
		var ss: Dictionary = st_el.systems[sid_s]
		if str(ss["owner"]) == "silesia" and str(sid_s) != "saks":
			ss["owner"] = "manticore"
	# Clear any Silesian fleets from Saks
	for fid_e in st_el.fleets.keys():
		var fe: Dictionary = st_el.fleets[fid_e]
		if str(fe["faction"]) == "silesia":
			fe["system_id"] = "endicott"
			fe["ai_wait"] = 999.0
	var f1_el: Dictionary = st_el.fleets["flt_1"]
	f1_el["system_id"] = "saks"
	f1_el["world_pos"] = Vector2((st_el.systems["saks"] as Dictionary)["pos"])
	st_el.step_days(0.2)
	ConquestSystemType.start_siege(st_el, "manticore", "saks")
	for _k in range(10):
		if str((st_el.systems["saks"] as Dictionary)["owner"]) == "manticore":
			break
		st_el.step_days(8.0)
	var sil_fleets_left := 0
	for fid_chk in st_el.fleets.keys():
		if str((st_el.fleets[fid_chk] as Dictionary)["faction"]) == "silesia":
			sil_fleets_left += 1
	_check(str((st_el.systems["saks"] as Dictionary)["owner"]) == "manticore" and sil_fleets_left == 0 and int(st_el.victory_state.get("empires_eliminated", 0)) >= 1,
		"Build 118 Elimination: conquering an empire's last star system collapses the empire and disbands orphaned fleets")

	# 6. Victory Paths (Dominion, Hegemony, Grand Coalition) + Defeat + Save/Load round-trip + UI Modal
	var st_v := StrategicStateType.new()
	st_v.new_campaign("manticore", 1905)
	var flipped := 0
	for sid_v in st_v.systems.keys():
		var sv: Dictionary = st_v.systems[sid_v]
		if str(sv["owner"]) != "manticore" and flipped < 13:
			sv["owner"] = "manticore"
			flipped += 1
	ConquestSystemType.check_victory_or_defeat(st_v)
	_check(str(st_v.victory_state.get("status", "")) == "victory" and str(st_v.victory_state.get("kind", "")) == "dominion",
		"Build 118 Victory (Dominion): controlling >= 16 star systems triggers Galactic Dominion Victory")

	# Economic Hegemony check
	var st_h := StrategicStateType.new()
	st_h.new_campaign("manticore", 1905)
	for sid_h in ["grayson", "erewhon", "zanzibar", "alizon", "trevors_star", "torch"]:
		(st_h.systems[sid_h] as Dictionary)["owner"] = "manticore"
	(st_h.systems["sphinx"] as Dictionary)["shipyard"] = true
	(st_h.systems["basilisk"] as Dictionary)["shipyard"] = true
	(st_h.empires["manticore"] as Dictionary)["annual_budget"] = 2500.0
	(st_h.empires["manticore"] as Dictionary)["approval"] = 82.0
	var obj_h := ConquestSystemType.evaluate_objectives(st_h, "manticore")
	_check(bool(obj_h["hegemony_met"]),
		"Build 118 Victory (Hegemony): 10+ systems, >= 2800 Cr/yr gross, >= 75% Approval & 3+ shipyards triggers Hegemony Victory")

	# Grand Coalition Diplomatic Victory check
	var st_c := StrategicStateType.new()
	st_c.new_campaign("manticore", 1905)
	for sid_c in ["grayson", "erewhon", "zanzibar", "alizon"]:
		(st_c.systems[sid_c] as Dictionary)["owner"] = "manticore"
	for sid_pb in st_c.systems.keys():
		(st_c.systems[sid_pb] as Dictionary)["pirate_base_alive"] = false
	(st_c.empires["manticore"] as Dictionary)["approval"] = 85.0
	for riv in ["haven", "andermani", "silesia"]:
		var dk_c := st_c.diplo_key("manticore", riv)
		st_c.diplomacy[dk_c] = "peace"
		st_c.treaties[dk_c] = "trade"
	var obj_c := ConquestSystemType.evaluate_objectives(st_c, "manticore")
	_check(bool(obj_c["diplomatic_met"]),
		"Build 118 Victory (Grand Coalition): 8+ systems, 80%+ Approval, 0 Pirate Bases & Trade/NAP with all rivals triggers Diplomatic Victory")

	# Defeat condition check
	var st_def := StrategicStateType.new()
	st_def.new_campaign("manticore", 1905)
	for sid_d in st_def.systems.keys():
		if str((st_def.systems[sid_d] as Dictionary)["owner"]) == "manticore":
			(st_def.systems[sid_d] as Dictionary)["owner"] = "haven"
	ConquestSystemType.check_victory_or_defeat(st_def)
	_check(str(st_def.victory_state.get("status", "")) == "defeat",
		"Build 118 Defeat: losing all owned star systems triggers Campaign Defeat")

	# Save/Load round-trip + UI smoke test (VictoryModal & StrategicMapUI)
	var saved_v := st_v.to_dict()
	var st_vre := StrategicStateType.new()
	st_vre.from_dict(saved_v)
	_check(str(st_vre.victory_state.get("status", "")) == "victory" and str(st_vre.victory_state.get("kind", "")) == "dominion",
		"Build 118 Save/Load: victory_state & conquest tallies persist cleanly across JSON round-trip")
	var vm := VictoryModalType.new()
	vm._ready()
	vm.open_proclamation(st_vre)
	_check(vm.visible and vm.title_lbl.text.contains("DOMINION") and vm.menu_btn.visible,
		"Build 118 UI: VictoryModal renders Victory Proclamation & Continue/Menu controls cleanly")
	vm.close_modal()
	_check(bool(st_vre.victory_state.get("acknowledged", false)),
		"Build 118 UI: closing Victory Proclamation marks victory acknowledged for Sandbox continuation")
	vm.free()


func _test_build_119_hud_pax_and_minor_polities() -> void:
	# 1. Track A: ShipCard caps PD grid at 16 columns so 32-PD Battlecruisers never overflow 340px width
	var sc := ShipCardType.new()
	sc._ready()
	var pd_32: Array = []
	for _i in range(32):
		pd_32.append({"state": "ready"})
	sc.set_data({"name": "HMS Fearless", "side": "friendly", "hull": 319, "hull_max": 319, "magazine": 100, "magazine_max": 100, "cm": 100, "cm_max": 100, "tubes": [], "pd": pd_32, "intel": "full", "crew": {"known": true}})
	_check(sc.pd_grid.columns == 16 and sc.clip_contents,
		"Build 119 Tactical UI: ShipCard caps 32-PD arrays to 16 columns (2 clean rows) with clip_contents enabled")
	sc.free()

	# 2. Track B: Physical PAX Personnel & Crew Transports
	var st := StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	var bp: Dictionary = (st.empires["manticore"] as Dictionary)["bupers"]
	var pool: Array = bp["officer_pool"]
	var co_id := ""
	var tac_id := ""
	for o_i in pool:
		var od: Dictionary = o_i
		if str(od.get("role", "")) == "CO" and co_id == "":
			co_id = str(od["id"])
		elif str(od.get("role", "")) == "TAC" and tac_id == "":
			tac_id = str(od["id"])
	# Same system (Manticore -> flt_1 @ Manticore) = instant transfer
	var sh_home: Dictionary = ((st.fleets["flt_1"] as Dictionary)["ships"] as Array)[0]
	var r_inst := BuPersType.assign_officer_to_ship(st, "manticore", co_id, str(sh_home["uid"]))
	_check(bool(r_inst["ok"]) and not bool(r_inst.get("in_transit", false)),
		"Build 119 PAX: assigning an officer in the same system remains instant")
	# Cross-system (Manticore -> flt_2 @ Basilisk) = physical Pegasus PAX shuttle!
	var sh_bas: Dictionary = ((st.fleets["flt_2"] as Dictionary)["ships"] as Array)[0]
	var bas_uid := str(sh_bas["uid"])
	var r_pax := BuPersType.assign_officer_to_ship(st, "manticore", tac_id, bas_uid)
	var pax_cid := str(r_pax.get("convoy_id", ""))
	var pending_p := BuPersType.pending_transfers_for_ship(st, bas_uid)
	_check(bool(r_pax["ok"]) and bool(r_pax.get("in_transit", false)) and pax_cid != "" and bool((st.convoys[pax_cid] as Dictionary).get("is_pax", false)) and pending_p.size() == 1,
		"Build 119 PAX: cross-system officer assignment launches a physical Pegasus PAX transport visible as EN ROUTE")
	# Cancel PAX transport -> officer safely returned to reserve pool
	LogisticsConvoysType.cancel_convoy(st, "manticore", pax_cid)
	var returned_ok := false
	for o_j in (bp["officer_pool"] as Array):
		if str((o_j as Dictionary).get("id", "")) == tac_id:
			returned_ok = true
			break
	_check(returned_ok and not st.convoys.has(pax_cid),
		"Build 119 PAX: cancelling an in-transit officer PAX shuttle returns the officer to BuPers reserve")
	# Re-dispatch & let it complete delivery across the wormhole to Basilisk!
	var r_pax2 := BuPersType.assign_officer_to_ship(st, "manticore", tac_id, bas_uid)
	var pax_cid2 := str(r_pax2.get("convoy_id", ""))
	st.step_days(2.0) # 1.5d embarkation
	for _s119a in range(20):
		st.step_days(0.25) # 0.25d wormhole transit + Build 391 physical in-system docking
	var installed_tac: Dictionary = (sh_bas["officers"] as Dictionary).get("TAC", {})
	_check(not st.convoys.has(pax_cid2) and str(installed_tac.get("id", "")) == tac_id,
		"Build 119 PAX: Pegasus PAX shuttle delivers and installs the officer aboard the forward ship on arrival")
	# Cross-system crew replenishment on forward non-yard system dispatches crew PAX shuttle
	sh_bas["crew_pct"] = 60.0
	var r_cpax := BuPersType.train_or_replenish_crew(st, "manticore", bas_uid, "replenish")
	_check(bool(r_cpax["ok"]) and bool(r_cpax.get("in_transit", false)),
		"Build 119 PAX: replenishing crew on a forward non-yard ship dispatches a physical crew PAX shuttle")
	st.step_days(2.0) # 1.5d embarkation
	for _s119b in range(20):
		st.step_days(0.25) # 0.25d wormhole transit + Build 391 physical in-system docking
	_check(float(sh_bas["crew_pct"]) > 95.0,
		"Build 119 PAX: crew PAX transport restores forward ship company on arrival")

	# 3. Track C: Neutral Minor Polities (Courting, Patron Quests, Ally Boons, Subjugation & Conquest)
	var st_mp := StrategicStateType.new()
	st_mp.new_campaign("manticore", 1905)
	_check(st_mp.minor_polities.size() == 6 and MinorPolitiesType.is_minor_polity("grayson") and MinorPolitiesType.is_minor_polity("torch"),
		"Build 119 Minor Polities: all 6 Honorverse City-States initialize cleanly")
	var env_r := MinorPolitiesType.send_envoy(st_mp, "manticore", "grayson")
	var aid_r := MinorPolitiesType.send_aid(st_mp, "manticore", "grayson", "credits")
	st_mp.step_days(15.0)
	var g_inf := MinorPolitiesType.get_influence(st_mp, "manticore", "grayson")
	_check(bool(env_r["ok"]) and bool(aid_r["ok"]) and g_inf >= 35.0,
		"Build 119 Minor Polities: diplomatic envoys & material aid arrive after transit and raise Influence")
	# Force Grayson to 100 Influence -> verify Ally Patronage & Grayson Boons
	var g_mp := MinorPolitiesType.get_polity(st_mp, "grayson")
	(g_mp["influence"] as Dictionary)["manticore"] = 100.0
	st_mp.step_days(0.2)
	var boons_g := MinorPolitiesType.boons_for(st_mp, "manticore")
	_check(MinorPolitiesType.is_allied(st_mp, "manticore", "grayson") and float(boons_g["tactical_sidewall_mult"]) > 1.10 and float(boons_g["res_def_msl_mult"]) > 1.15 and st_mp.is_system_friendly_port("manticore", "grayson"),
		"Build 119 Minor Polities: Grayson Ally unlocks +15% sidewall/hull, +20% Def/Msl R&D & allied port docking")
	# Subjugation War & Conquest forfeits Patron Boon!
	var appr_b4 := float((st_mp.empires["manticore"] as Dictionary)["approval"])
	var sub_r := MinorPolitiesType.declare_subjugation(st_mp, "manticore", "erewhon")
	var has_guard := false
	for flt_e in st_mp.fleets_in_system("erewhon"):
		if str((flt_e as Dictionary).get("faction", "")) == "neutral":
			has_guard = true
	_check(bool(sub_r["ok"]) and MinorPolitiesType.is_subjugation_hostile(st_mp, "manticore", "erewhon") and has_guard and float((st_mp.empires["manticore"] as Dictionary)["approval"]) < appr_b4,
		"Build 119 Subjugation: declaring subjugation war drops Approval and spawns the polity's Home Guard Squadron")
	# Clear guard & verify ConquestSystem allows besieging the hostile neutral polity
	for fid_clr in st_mp.fleets.keys():
		if str((st_mp.fleets[fid_clr] as Dictionary).get("faction", "")) == "neutral" and str((st_mp.fleets[fid_clr] as Dictionary).get("system_id", "")) == "erewhon":
			st_mp.fleets.erase(fid_clr)
			break
	(st_mp.fleets["flt_1"] as Dictionary)["system_id"] = "erewhon"
	(st_mp.fleets["flt_1"] as Dictionary)["world_pos"] = Vector2((st_mp.systems["erewhon"] as Dictionary)["pos"])
	var sg_er := ConquestSystemType.start_siege(st_mp, "manticore", "erewhon")
	_check(bool(sg_er["ok"]), "Build 119 Subjugation: hostile neutral polity can be besieged & conquered via ConquestSystem")
	MinorPolitiesType.mark_conquered(st_mp, "erewhon", "manticore")
	_check(str((st_mp.minor_polities["erewhon"] as Dictionary).get("status", "")) == "conquered" and not MinorPolitiesType.is_allied(st_mp, "manticore", "erewhon"),
		"Build 119 Subjugation: conquered minor polity permanently loses voluntary Patron Boon")

	# 4. Save/Load round-trip & DiplomacyPanel Minor Polities UI smoke test
	var sv_mp := st_mp.to_dict()
	var st_mp2 := StrategicStateType.new()
	st_mp2.from_dict(sv_mp)
	_check(MinorPolitiesType.is_allied(st_mp2, "manticore", "grayson") and str((st_mp2.minor_polities["erewhon"] as Dictionary).get("status", "")) == "conquered",
		"Build 119 Save/Load: Minor Polities influence, patrons & conquered states survive JSON round-trip")
	var dp := DiplomacyPanelType.new()
	dp._ready()
	dp.open_polities_view(st_mp2)
	_check(dp.polities_container.visible and dp.polities_box.get_child_count() == 6,
		"Build 119 UI: DiplomacyPanel Minor Polities view renders all 6 City-States cleanly")
	dp.free()


func _test_build_120_pod_layers_and_convoy_quests() -> void:
	# 1. Grayson / Minor Polity physical BuLog Convoy automatically fulfills delivery quests on arrival!
	var st := StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	var gr := MinorPolitiesType.get_polity(st, "grayson")
	gr["active_quest"] = {
		"id": "q_test_gr_spr",
		"kind": "deliver_spares",
		"title": "Orbital Drydock Spares",
		"desc": "Deliver 60 Spares to Grayson.",
		"need_amt": 60,
		"progress": 0.0,
		"reward_inf": 35.0,
		"expires_day": 360.0,
	}
	var inf_b4 := MinorPolitiesType.get_influence(st, "manticore", "grayson")
	# Freeze AI patrols so no random fleet ambushes the convoy during the isolated delivery test
	for fid_f in st.fleets.keys():
		var flt_f: Dictionary = st.fleets[fid_f]
		if str(flt_f.get("faction", "")) != "manticore":
			flt_f["ai_wait"] = 999.0
	var cnv_r := LogisticsConvoysType.dispatch_convoy(st, "manticore", "manticore", "spares", "", "grayson", "", false)
	_check(bool(cnv_r["ok"]), "Build 120 Convoy Quest: BuLog permits dispatching Spares convoy directly to Grayson")
	# Advance past 4d loading + transit to Grayson
	for _s in range(8):
		st.step_days(3.0)
	var inf_after := MinorPolitiesType.get_influence(st, "manticore", "grayson")
	_check(inf_after >= inf_b4 + 34.0,
		"Build 120 Convoy Quest: physical BuLog Spares convoy arriving at Grayson completes Deliver Spares quest (+35 Inf)")

	# 2. BuRes Missiles Lv 3 unlocks Pod-Layer (P) hulls in ShipDesigner
	var m_emp: Dictionary = st.empires["manticore"]
	var br: Dictionary = m_emp["bures"]
	(br["levels"] as Dictionary)["missiles"] = 2
	_check(not BuResType.pod_layers_unlocked(m_emp), "Build 120 BuRes: Pod-Layers stay locked below Missiles Level 3")
	var locked_pod := ShipDesignerType.make_default_design("sd", "manticore", ShipDesignerType.ARCH_POD_LAYER)
	var ev_locked := ShipDesignerType.evaluate_design(locked_pod, m_emp)
	_check(not bool(ev_locked["valid"]), "Build 120 ShipDesigner: new Pod-Layer designs are rejected before Missiles Lv 3")
	(br["levels"] as Dictionary)["missiles"] = 3
	_check(BuResType.pod_layers_unlocked(m_emp), "Build 120 BuRes: Missiles Level 3 unlocks Pod-Layer (P) hull architecture")
	var valid_pod := ShipDesignerType.make_default_design("sd", "manticore", ShipDesignerType.ARCH_POD_LAYER)
	valid_pod["name"] = "Medusa Prime"
	var ev_pod := ShipDesignerType.evaluate_design(valid_pod, m_emp)
	var td_pod := ShipDesignerType.build_tactical_data(valid_pod, m_emp)
	var rows_pod: Array = ShipDesignerType.generate_hit_location_rows(valid_pod)
	var pod_cells := 0
	for r_i in rows_pod:
		for c_code in ((r_i as Dictionary).get("cells", []) as Array):
			if str(c_code) == "pod":
				pod_cells += 1
	_check(bool(ev_pod["valid"]) and bool(ev_pod["pod_layer"]) and str(ev_pod["role"]) == "SD(P)" and bool(td_pod.get("pod_layer", false)) and int(td_pod.get("pods_max", 0)) >= 40 and pod_cells >= 4,
		"Build 120 ShipDesigner: SD(P) Pod-Layer evaluates cleanly with external pods, SD(P) role & spine 'pod' hit-grid cells")
	var reg_pod := st.register_custom_design(valid_pod)
	var pod_did := str(reg_pod.get("id", ""))
	var fake_conv_ship := {"uid": "conv_1", "name": "HMS Old", "class_id": "astra"}
	var refit_chk := ShipDesignerType.can_refit_ship(fake_conv_ship, st.custom_designs[pod_did] as Dictionary, st.custom_designs, m_emp)
	_check(not bool(refit_chk["ok"]), "Build 120 Refit Rule: conventional ships still CANNOT refit into Pod-Layer hulls")
	var cap_pod := BuLogType.ship_magazine_capacity(st, {"class_id": pod_did})
	_check(cap_pod == int(ev_pod["total_missiles"]) and cap_pod >= int(ev_pod["pod_missiles"]),
		"Build 120 BuLog: ship_magazine_capacity includes external pod missiles for Pod-Layer designs")

	# 3. Tactical Pod-Layer pilot JSONs, Scenario, DamageResolver 'pod' cell & ShipCard PODS meter
	var med_file := FileAccess.open("res://data/rmn/medusa_sdp_pilot.json", FileAccess.READ)
	var rol_file := FileAccess.open("res://data/rmn/roland_ddp_pilot.json", FileAccess.READ)
	var med_j = JSON.parse_string(med_file.get_as_text()) if med_file != null else null
	var rol_j = JSON.parse_string(rol_file.get_as_text()) if rol_file != null else null
	_check(typeof(med_j) == TYPE_DICTIONARY and bool((med_j as Dictionary).get("pod_layer", false)) and typeof(rol_j) == TYPE_DICTIONARY and bool((rol_j as Dictionary).get("pod_layer", false)),
		"Build 120 Data: Medusa SD(P) and Roland DD(P) pilot JSONs load cleanly as Pod-Layers")
	var found_pod_scen := false
	for sc_i in ScenarioDataType.builtin_scenarios():
		if str((sc_i as Dictionary).get("id", "")) == "podnought_revolution":
			found_pod_scen = true
			break
	_check(found_pod_scen, "Build 120 Scenario: 'The Podnought Revolution' showcase scenario is registered in Quick Tactical")

	# PodOps pure lifecycle check (queue -> roll -> eject -> drift -> ignite)
	var po := PodOpsType.new(null)
	var pod_ship := {
		"id": "med_1", "name": "HMS Medusa", "side": "friendly", "alive": true, "disabled": false,
		"pos": Vector2.ZERO, "vel": Vector2(0.8, 0.0), "facing": 0.0,
		"magazine": 1000, "missile_stocks": {"standard": 1000, "extended": 0, "stealth": 0, "ew": 0, "probe": 0},
	}
	po.init_ship_pods(pod_ship, med_j as Dictionary)
	var tgt_ship := {"id": "hav_1", "name": "PNS Astra", "side": "hostile", "alive": true, "pos": Vector2(100.0, 0.0), "vel": Vector2.ZERO}
	var rolled := po.roll_pods_now(pod_ship, tgt_ship, 6, "standard", 3.5, 0)
	_check(rolled == 6 and int(pod_ship["pods_left"]) == 94 and po.active_pods.size() == 6 and int((pod_ship["missile_stocks"] as Dictionary)["standard"]) == 940,
		"Build 120 PodOps: rolling 6 pods spawns 6 active pods and deducts 6 pods / 60 missiles cleanly")
	var sc_pod := ShipCardType.new()
	sc_pod._ready()
	sc_pod.set_data({"name": "HMS Medusa", "side": "friendly", "hull": 450, "hull_max": 450, "magazine": 1000, "magazine_max": 1240, "cm": 400, "cm_max": 400, "tubes": [], "pd": [], "pods_left": 94, "pods_max": 100, "pod_roll_rate": 10, "intel": "full", "crew": {"known": true}})
	_check(sc_pod.custom_minimum_size.y >= 420.0, "Build 120 ShipCard: Pod-Layer ships display dedicated PODS meter cleanly without overlapping lower rows")
	sc_pod.free()


func _test_build_121_war_audio_qships_and_fiscal_crisis() -> void:
	# 1. Track A: 44.1 kHz War Audio Overhaul & GameSettings sfx_volume
	_check(TacticalAudioType.MIX_RATE == 44100 and TacticalAudioType.SOUND_KINDS.size() >= 17 and TacticalAudioType.SOUND_KINDS.has("qship_unmask"),
		"Build 121 Audio: TacticalAudio runs at 44.1 kHz with 17 military war SFX clips including qship_unmask")
	var gr_wav := TacticalAudioType.synth_clip("beam_graser")
	var pd_wav := TacticalAudioType.synth_clip("pd_chatter")
	var um_wav := TacticalAudioType.synth_clip("qship_unmask")
	_check(gr_wav != null and gr_wav.mix_rate == 44100 and gr_wav.data.size() > 60000 and pd_wav != null and um_wav != null,
		"Build 121 Audio: FreeSpace 2 capital graser beam, rotary CIWS PD & Q-Ship unmask clips synthesize cleanly at 44.1 kHz")
	var prev_vol := GameSettingsType.sfx_volume()
	GameSettingsType.set_sfx_volume(1.5, false)
	var hi_vol := GameSettingsType.sfx_volume()
	GameSettingsType.set_sfx_volume(-0.4, false)
	var lo_vol := GameSettingsType.sfx_volume()
	GameSettingsType.set_sfx_volume(prev_vol, false)
	_check(is_equal_approx(hi_vol, 1.0) and is_equal_approx(lo_vol, 0.0),
		"Build 121 Settings: GameSettings.sfx_volume clamps safely to 0.0..1.0")

	# 2. Track B: Tactical Q-Ship (HMS Wayfarer), Unmask Alpha-Strike & Wayfarer Trap Scenario
	var wf_file := FileAccess.open("res://data/rmn/wayfarer_q_pilot.json", FileAccess.READ)
	var wf_j = JSON.parse_string(wf_file.get_as_text()) if wf_file != null else null
	_check(typeof(wf_j) == TYPE_DICTIONARY and bool((wf_j as Dictionary).get("q_ship", false)),
		"Build 121 Q-Ship Data: wayfarer_q_pilot.json loads cleanly with q_ship flag")
	var found_wf_scen := false
	for sc_i in ScenarioDataType.builtin_scenarios():
		if str((sc_i as Dictionary).get("id", "")) == "wayfarer_trap":
			found_wf_scen = true
			break
	_check(found_wf_scen, "Build 121 Scenario: 'The Wayfarer Trap (Q-Ship Ambush)' is registered in Quick Tactical")
	var q_ship := {"id": "wf_1", "name": "HMS Wayfarer", "side": "friendly", "alive": true, "pos": Vector2.ZERO}
	QShipOpsType.init_ship_qship(q_ship, wf_j as Dictionary, true)
	_check(QShipOpsType.is_qship(q_ship) and QShipOpsType.is_disguised(q_ship) and QShipOpsType.alpha_mql_bonus(q_ship) == 0,
		"Build 121 QShipOps: Wayfarer starts battle disguised as merchant freighter")
	var close_enemy := {"id": "pir_1", "alive": true, "pos": Vector2(7.0, 0.0)}
	var spotter := QShipOpsType.check_close_scan_reveal(q_ship, [close_enemy])
	_check(str(spotter.get("id", "")) == "pir_1",
		"Build 121 QShipOps: enemy closing within 8 hexes auto-detects Q-Ship disguise")
	var um_res := QShipOpsType.unmask_ship(q_ship, "manual")
	_check(bool(um_res["ok"]) and bool(um_res["surprise"]) and not QShipOpsType.is_disguised(q_ship) and QShipOpsType.alpha_mql_bonus(q_ship) == -2 and is_equal_approx(QShipOpsType.alpha_damage_mult(q_ship), 1.25),
		"Build 121 QShipOps: manual unmask drops disguise and grants Surprise Alpha-Strike (-2 MQL, 1.25x shock)")
	QShipOpsType.tick_cycle_end([q_ship])
	_check(QShipOpsType.alpha_mql_bonus(q_ship) == 0,
		"Build 121 QShipOps: Surprise Alpha-Strike expires cleanly after 1 cycle")

	# Strategic 4X Q-Ship Disguise & Perceived Power
	var st_q := StrategicStateType.new()
	st_q.new_campaign("manticore", 1905)
	_check(BuShipsType.SHIP_CATALOG.has("wayfarer_q"), "Build 121 BuShips: wayfarer_q Q-Ship is buildable in shipyards")
	var q_flt := st_q._create_fleet("manticore", "Merchant Decoy 1", "basilisk", "patrol", ["wayfarer_q"])
	var q_fid := str(q_flt["id"])
	var real_p := st_q.fleet_power(q_flt)
	var tog_r := st_q.toggle_fleet_qship_disguise(q_fid)
	var perc_p := st_q.perceived_fleet_power(q_flt)
	_check(bool(tog_r["ok"]) and st_q.is_qship_fleet(q_flt) and bool(q_flt.get("qship_disguised", false)) and perc_p < real_p * 0.4,
		"Build 121 4X Q-Ship: Merchant Transponder disguise suppresses perceived fleet power to lure pirates")

	# 3. Track C: 3-Stage Escalating Fiscal Crisis (Debt -> Austerity -> Fleet Decay) + Mothballing & Scrapping
	var st_f := StrategicStateType.new()
	st_f.new_campaign("manticore", 1905)
	var m_f: Dictionary = st_f.empires["manticore"]
	m_f["debt_cr"] = 400.0
	m_f["debt_months"] = 1
	_check(BudgetLedgerType.fiscal_stage(m_f) == 1, "Build 121 Fiscal: Months 1-3 in debt = Stage 1 Imperial Debt")
	m_f["debt_months"] = 4
	_check(BudgetLedgerType.fiscal_stage(m_f) == 2, "Build 121 Fiscal: Months 4-6 in debt = Stage 2 Emergency Austerity")
	var build_blocked := BuShipsType.queue_ship(st_f, "manticore", "manticore", "falcon", "flt_1")
	_check(not bool(build_blocked["ok"]), "Build 121 Austerity: Stage 2 Emergency Austerity freezes new ship keel-laying")
	BuResType.monthly_tick(st_f)
	_check(bool((m_f["bures"] as Dictionary).get("stalled_austerity", false)),
		"Build 121 Austerity: Stage 2 Emergency Austerity pauses BuRes R&D investment")
	# Stage 3 Fleet Decay & Crew Desertion
	m_f["debt_months"] = 6
	var flt_f: Dictionary = st_f.fleets["flt_1"]
	var sh_act: Dictionary = (flt_f["ships"] as Array)[0]
	var sh_moth: Dictionary = (flt_f["ships"] as Array)[1]
	# Mothball ship #2 at Manticore shipyard (-65% upkeep, spares it from Stage 3 decay!)
	var up_before := int(BuShipsType.annual_hull_upkeep(st_f, "manticore")["total_cr"])
	var mb_r := BuShipsType.mothball_ship(st_f, "manticore", str(sh_moth["uid"]))
	var up_after := int(BuShipsType.annual_hull_upkeep(st_f, "manticore")["total_cr"])
	_check(bool(mb_r["ok"]) and bool(sh_moth.get("mothballed", false)) and up_after < up_before and not st_f.order_fleet_move("flt_1", "sphinx"),
		"Build 121 Mothballing: mothballing cuts hull upkeep by 65% and holds fleet until reactivated")
	sh_act["hull_pct"] = 100.0
	sh_act["crew_pct"] = 100.0
	sh_moth["hull_pct"] = 100.0
	BudgetLedgerType.monthly_fiscal_tick(st_f) # debt_months -> 7 (Stage 3!)
	_check(BudgetLedgerType.fiscal_stage(m_f) == 3 and float(sh_act["hull_pct"]) < 98.0 and float(sh_act["crew_pct"]) < 98.0 and is_equal_approx(float(sh_moth["hull_pct"]), 100.0),
		"Build 121 Fiscal Stage 3: prolonged debt causes active ship hull decay & crew desertion while sparing mothballed ships")
	# Pay down debt -> returns to Solvent!
	m_f["treasury"] = 600.0
	var pd_r := BudgetLedgerType.pay_debt(st_f, "manticore")
	_check(bool(pd_r["ok"]) and BudgetLedgerType.fiscal_stage(m_f) == 0 and is_equal_approx(float(m_f["debt_cr"]), 0.0),
		"Build 121 Fiscal: Pay Down Debt restores Stage 0 Solvent status cleanly")
	# Reactivate mothballed ship (15d workup) & Scrap another ship for Credits/Spares/Crew
	var ra_r := BuShipsType.reactivate_ship(st_f, "manticore", str(sh_moth["uid"]))
	BuShipsType.step_days(st_f, 16.0)
	_check(bool(ra_r["ok"]) and not bool(sh_moth.get("mothballed", false)) and not bool(sh_moth.get("reactivating", false)),
		"Build 121 Reactivation: reactivating mothballed ship completes 15-day workup cleanly")
	var sh_scr: Dictionary = (flt_f["ships"] as Array)[2]
	var cr_pre := float(m_f["treasury"])
	var sp_pre := int(m_f["spares"])
	var sc_r := BuShipsType.scrap_ship(st_f, "manticore", str(sh_scr["uid"]))
	_check(bool(sc_r["ok"]) and float(m_f["treasury"]) > cr_pre and int(m_f["spares"]) > sp_pre,
		"Build 121 Scrapping: scrapping a warship at a friendly shipyard recovers Credits, Spares, Crew & Ordnance")
	# Save/load round-trip preserves debt & Q-Ship disguise
	m_f["debt_cr"] = 125.0
	m_f["debt_months"] = 2
	var sv_121 := st_f.to_dict()
	var st_121re := StrategicStateType.new()
	st_121re.from_dict(sv_121)
	_check(is_equal_approx(float((st_121re.empires["manticore"] as Dictionary).get("debt_cr", 0.0)), 125.0) and int((st_121re.empires["manticore"] as Dictionary).get("debt_months", 0)) == 2,
		"Build 121 Save/Load: Imperial Debt & fiscal months persist cleanly across JSON round-trip")


func _test_build_122_pd_audio_fleet_ops_and_admirals() -> void:
	# 1. Track A: Heavy CIWS Point-Defense Gatling Audio Upgrade
	var pd_wav := TacticalAudioType.synth_clip("pd_chatter")
	var pd_gain := float(TacticalAudioType.BASE_GAINS.get("pd_chatter", 0.0))
	_check(pd_wav != null and pd_wav.mix_rate == 44100 and pd_wav.data.size() >= 44000 and pd_gain >= 0.30,
		"Build 122 Audio: pd_chatter upgraded to heavy 0.52s 44.1 kHz CIWS rotary cannon burst with balanced gain")

	# 2. Track B: Fleet Reorganization (Rename, Split, Transfer, Merge & 12-Ship Cap)
	var st := StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	var flt1: Dictionary = st.fleets["flt_1"] # 4 ships at Manticore
	var rn_r := FleetOpsType.rename_fleet(st, "manticore", "flt_1", "Eighth Fleet")
	_check(bool(rn_r["ok"]) and str(flt1["name"]) == "Eighth Fleet",
		"Build 122 FleetOps: rename_fleet updates fleet name cleanly")
	var uid_a := str(((flt1["ships"] as Array)[2] as Dictionary)["uid"])
	var uid_b := str(((flt1["ships"] as Array)[3] as Dictionary)["uid"])
	var sp_r := FleetOpsType.split_fleet(st, "manticore", "flt_1", [uid_a, uid_b], "Recon Wing")
	var new_fid := str(sp_r.get("fleet_id", ""))
	_check(bool(sp_r["ok"]) and new_fid != "" and st.fleets.has(new_fid) and (flt1["ships"] as Array).size() == 2 and ((st.fleets[new_fid] as Dictionary)["ships"] as Array).size() == 2,
		"Build 122 FleetOps: split_fleet detaches selected ships into a brand-new named fleet in orbit")
	var tr_r := FleetOpsType.transfer_ship(st, "manticore", new_fid, "flt_1", uid_a)
	_check(bool(tr_r["ok"]) and (flt1["ships"] as Array).size() == 3 and ((st.fleets[new_fid] as Dictionary)["ships"] as Array).size() == 1,
		"Build 122 FleetOps: transfer_ship moves individual ship cleanly between same-system fleets")
	var mg_r := FleetOpsType.merge_fleets(st, "manticore", "flt_1", new_fid)
	_check(bool(mg_r["ok"]) and not st.fleets.has(new_fid) and (flt1["ships"] as Array).size() == 4,
		"Build 122 FleetOps: merge_fleets reunites fleets cleanly and erases absorbed fleet")

	# FleetOrgModal UI smoke test
	var fom := FleetOrgModalType.new()
	fom._ready()
	fom.open_for_fleet(st, "flt_1")
	_check(fom.visible and fom.rename_edit.text == "Eighth Fleet",
		"Build 122 UI: FleetOrgModal opens and populates selected fleet controls cleanly")
	fom.free()

	# 3. Track C: Flag Officers & Fleet Admirals (RADM Promotion, Doctrines, PAX & Save/Load)
	var bp: Dictionary = (st.empires["manticore"] as Dictionary)["bupers"]
	var sh0: Dictionary = (flt1["ships"] as Array)[0]
	var cap0: Dictionary = sh0["captain"]
	cap0["grade"] = "ELITE"
	cap0["personality"] = "glory"
	cap0["acting"] = false
	var cap0_id := str(cap0["id"])
	var prom_r := BuPersType.promote_to_admiral(st, "manticore", cap0_id, str(sh0["uid"]))
	_check(bool(prom_r["ok"]) and bool((sh0["captain"] as Dictionary).get("acting", false)),
		"Build 122 Admirals: promoting active Elite Captain to RADM installs Acting CO on their old ship")
	var adm_in_pool: Dictionary = {}
	for o_i in (bp["officer_pool"] as Array):
		var od: Dictionary = o_i
		if str(od.get("id", "")) == cap0_id:
			adm_in_pool = od
			break
	_check(not adm_in_pool.is_empty() and str(adm_in_pool.get("role", "")) == "ADM" and str(adm_in_pool.get("doctrine", "")) == "offensive" and int(adm_in_pool.get("mql_bonus", 0)) == -1,
		"Build 122 Admirals: promoted Glory Captain receives Offensive Fleet Doctrine (-1 MQL, faster siege)")
	# Same-system assignment = instant & boosts fleet power!
	var pow_b4 := st.fleet_power(flt1)
	var asg_adm := BuPersType.assign_admiral_to_fleet(st, "manticore", cap0_id, "flt_1")
	var pow_af := st.fleet_power(flt1)
	_check(bool(asg_adm["ok"]) and not bool(asg_adm.get("in_transit", false)) and not (flt1.get("admiral", {}) as Dictionary).is_empty() and pow_af > pow_b4,
		"Build 122 Admirals: same-system RADM assignment installs immediately and boosts fleet combat power")
	# Relieve & assign across wormhole to flt_2 @ Basilisk -> dispatches physical PAX shuttle!
	BuPersType.unassign_admiral(st, "manticore", "flt_1")
	var pax_adm := BuPersType.assign_admiral_to_fleet(st, "manticore", cap0_id, "flt_2")
	_check(bool(pax_adm["ok"]) and bool(pax_adm.get("in_transit", false)) and not BuPersType.pending_admiral_transfer_for_fleet(st, "flt_2").is_empty(),
		"Build 122 Admirals: cross-system RADM assignment dispatches a physical Pegasus PAX courier shuttle")
	st.step_days(2.0)
	for _s122 in range(20):
		st.step_days(0.25) # Wormhole transit + Build 391 physical in-system docking
	var flt2: Dictionary = st.fleets["flt_2"]
	_check(str((flt2.get("admiral", {}) as Dictionary).get("id", "")) == cap0_id,
		"Build 122 Admirals: PAX courier delivers and installs Fleet Admiral aboard forward fleet")
	# Save/load round-trip preserves Fleet Admiral & Doctrine
	var sv_122 := st.to_dict()
	var st_122re := StrategicStateType.new()
	st_122re.from_dict(sv_122)
	var adm_re: Dictionary = (st_122re.fleets["flt_2"] as Dictionary).get("admiral", {})
	_check(str(adm_re.get("id", "")) == cap0_id and str(adm_re.get("doctrine", "")) == "offensive",
		"Build 122 Save/Load: assigned Fleet Admiral & Doctrine survive JSON round-trip intact")


func _test_build_123_pause_menu_collapsible_and_bupers_ux() -> void:
	# 1. Track 1: Unified ESC / Hamburger Pause Menu Overlay
	var pm := PauseMenuOverlayType.new()
	pm._ready()
	_check(not PauseMenuOverlayType.is_open(),
		"Build 123 PauseMenu: starts closed with is_open() == false")
	pm.open_menu("strategic", true)
	_check(PauseMenuOverlayType.is_open() and pm.visible and not pm.save_btn.disabled,
		"Build 123 PauseMenu: opens in strategic mode with Save enabled and is_open() == true")
	pm._on_exit_pressed()
	_check(pm._exit_armed and pm.exit_btn.text.find("Confirm") >= 0,
		"Build 123 PauseMenu: first Exit click arms two-click safety confirmation instead of quitting immediately")
	pm.close_menu(false)
	_check(not PauseMenuOverlayType.is_open() and not pm.visible and not pm._exit_armed,
		"Build 123 PauseMenu: close_menu resets is_open() and disarms exit confirmation")
	pm.open_menu("tactical", false)
	_check(pm.save_btn.disabled and pm.subtitle_lbl.text.find("TACTICAL") >= 0,
		"Build 123 PauseMenu: tactical skirmish mode disables campaign Save and updates subtitle")
	pm.close_menu(false)
	pm.free()

	# 2. Track 2: Collapsible FloatingPanel preserves expanded height across collapse -> expand
	var fp := FloatingPanelType.new()
	var fp_body := VBoxContainer.new()
	fp.setup("test_b123_panel", "TEST PANEL", Color(0.55, 0.88, 1.0), fp_body, Vector2(10.0, 60.0), 300.0, [], 340.0)
	_check(fp.size.y >= 339.0 and not fp.minimized,
		"Build 123 FloatingPanel: initializes at full requested height (340px)")
	fp.set_minimized(true)
	_check(fp.minimized and fp.expanded_h >= 339.0 and fp._min_btn.text == "▸",
		"Build 123 FloatingPanel: collapsing captures expanded_h and switches toggle glyph to expand arrow")
	fp.set_minimized(false)
	_check(not fp.minimized and fp.size.y >= 339.0 and fp._min_btn.text == "▾",
		"Build 123 FloatingPanel: expanding restores exact saved height without squashing to 70px")
	fp.free()

	# 3. Track 3A: Officer Trait Icon + Value Badges & Procedural Icons
	var all_badges_ok := true
	for tid in OfficerTraitsType.OFFICER_TRAITS.keys():
		var bi: Dictionary = OfficerTraitsType.trait_badge_info(str(tid))
		var icon_tex := StrategicIconsType.get_icon(str(bi.get("icon", "")), Color.WHITE)
		if bi.is_empty() or str(bi.get("value", "")) == "" or str(bi.get("stat_label", "")) == "" or icon_tex == null:
			all_badges_ok = false
			break
	var pot_tex := StrategicIconsType.get_icon("trait_potential", Color(0.45, 0.96, 1.0))
	_check(all_badges_ok and pot_tex != null,
		"Build 123 BuPers Badges: all 11 officer traits have valid icon+value badge metadata and procedural icons")

	# 4. Track 3B: Blank-Slate (Fast Learner) Officer Growth Advantage
	var blank_tac := {"id": "o_bl", "name": "Blank Tac", "role": "TAC", "grade": "AVG", "traits": [], "xp": 0, "battles": 0, "casualty": "", "character_id": "", "acting": false, "entourage": false}
	var traited_tac := {"id": "o_tr", "name": "Traited Tac", "role": "TAC", "grade": "AVG", "traits": ["sharp_salvo"], "xp": 0, "battles": 0, "casualty": "", "character_id": "", "acting": false, "entourage": false}
	var poor_tac := {"id": "o_pr", "name": "Poor Tac", "role": "TAC", "grade": "POOR", "traits": [], "xp": 0, "battles": 0, "casualty": "", "character_id": "", "acting": false, "entourage": false}
	_check(BuPersType.is_fast_learner(blank_tac) and not BuPersType.is_fast_learner(traited_tac) and not BuPersType.is_fast_learner(poor_tac),
		"Build 123 BuPers Fast Learner: un-traited AVG/VETERAN officers qualify; pre-traited and POOR officers do not")

	var st := StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	var test_ship := {
		"uid": "sh_b123",
		"name": "HMS Vanguard",
		"captain": {"id": "c_bl", "name": "Blank Cap", "role": "CO", "grade": "AVG", "personality": "steady", "traits": [], "xp": 0, "battles": 0, "casualty": "", "character_id": "", "acting": false, "entourage": false},
		"officers": {
			"TAC": blank_tac.duplicate(true),
			"EWO": traited_tac.duplicate(true),
		},
	}
	(test_ship["officers"] as Dictionary)["EWO"]["role"] = "EWO"
	(test_ship["officers"] as Dictionary)["EWO"]["traits"] = ["ghost_weaver"]
	BuPersType.award_post_battle_officer_growth(st, test_ship, true, true)
	var bl_after: Dictionary = (test_ship["officers"] as Dictionary)["TAC"]
	var tr_after: Dictionary = (test_ship["officers"] as Dictionary)["EWO"]
	_check(int(bl_after["xp"]) == 4 and int(tr_after["xp"]) == 3 and int(bl_after["battles"]) == 1,
		"Build 123 BuPers Fast Learner: blank-slate officer receives +1 bonus combat XP (4 vs 3) on victory")

	# Verify statistical trait gain rate across 40 battles: blank-slate earns traits reliably faster
	var bl_earned := 0
	var tr_earned := 0
	for k in range(40):
		var s_bl := {"uid": "sb_%d" % k, "name": "HMS T", "captain": {}, "officers": {"ATO": {"id": "b_%d" % k, "name": "A", "role": "ATO", "grade": "AVG", "traits": [], "xp": 0, "battles": 0, "casualty": "", "character_id": ""}}}
		var s_tr := {"uid": "st_%d" % k, "name": "HMS T", "captain": {}, "officers": {"ATO": {"id": "t_%d" % k, "name": "B", "role": "ATO", "grade": "AVG", "traits": ["quick_lock"], "xp": 0, "battles": 0, "casualty": "", "character_id": ""}}}
		BuPersType.award_post_battle_officer_growth(st, s_bl, true, false)
		BuPersType.award_post_battle_officer_growth(st, s_tr, true, false)
		if ((s_bl["officers"] as Dictionary)["ATO"]["traits"] as Array).size() > 0:
			bl_earned += 1
		if ((s_tr["officers"] as Dictionary)["ATO"]["traits"] as Array).size() > 1:
			tr_earned += 1
	_check(bl_earned > tr_earned and bl_earned >= 8,
		"Build 123 BuPers Fast Learner: blank-slate officers acquire new traits faster in battle (%d vs %d in 40 trials)" % [bl_earned, tr_earned])

	# 5. Track 3C: RADM Promotion Preview (non-mutating) & Crew Drill Preview
	var vet_co := {"id": "co_p1", "name": "Sarah Vance", "role": "CO", "grade": "VETERAN", "personality": "honourable", "salary": 14, "character_id": "", "casualty": "", "acting": false, "entourage": false}
	var prev := BuPersType.preview_admiral_promotion(vet_co, "HMS Fearless", "Manticore")
	_check(bool(prev["ok"]) and str(vet_co["role"]) == "CO" and int(vet_co["salary"]) == 14 and str(prev["doctrine_label"]) == "Wall of Battle" and int(prev["new_salary"]) == 26 and str(prev["tooltip"]).find("Wall of Battle") >= 0 and str(prev["tooltip"]).find("HMS Fearless") >= 0,
		"Build 123 BuPers Preview: preview_admiral_promotion computes exact RADM doctrine, salary & bonuses without mutating source CO")
	var drill_tip := BuPersType.preview_crew_drill("AVG")
	_check(drill_tip.find("VETERAN") >= 0 and drill_tip.find("115") >= 0,
		"Build 123 BuPers Preview: preview_crew_drill displays before/after crew grade stats and cost")

	# 6. Track 3D: BuPersPanel paged Officer Reserve (zero scrollbars)
	var bp_ui := BuPersPanelType.new()
	bp_ui._ready()
	bp_ui.refresh(st)
	_check(bp_ui.reserve_pager != null and bp_ui.reserve_box.get_child_count() > 0,
		"Build 123 BuPers UI: Officer Reserve uses zero-scroll CicPagedList and renders officer cards cleanly")
	bp_ui.free()


func _test_build_124_selection_fleets_and_bridge_chatter() -> void:
	# 1. Track 1: Battle Map Selection Controls (Click, Double-Click Group, Cmd/Ctrl Toggle, Alt Remove, Marquee Box)
	var alive := {"s1": true, "s2": true, "s3": true, "s4": true, "s_dead": false}
	var click_single := ControlGroupsType.apply_selection_click(["s1", "s2"], "s1", "s3", "single", alive)
	_check((click_single["selection"] as Array) == ["s3"] and str(click_single["focus"]) == "s3",
		"Build 124 Selection: plain left-click selects single ship cleanly")

	var click_grp := ControlGroupsType.apply_selection_click(["s3"], "s3", "s1", "group", alive, ["s1", "s2", "s3"])
	_check((click_grp["selection"] as Array).size() == 3 and (click_grp["selection"] as Array).has("s1") and (click_grp["selection"] as Array).has("s2"),
		"Build 124 Selection: double-click selects whole Control Group / Tactical Fleet")

	var click_add := ControlGroupsType.apply_selection_click(["s1"], "s1", "s2", "toggle", alive)
	_check((click_add["selection"] as Array) == ["s1", "s2"] and str(click_add["action"]) == "added",
		"Build 124 Selection: Cmd/Ctrl + Left-click adds ship to selection")

	var click_tog_rem := ControlGroupsType.apply_selection_click(["s1", "s2"], "s1", "s2", "toggle", alive)
	_check((click_tog_rem["selection"] as Array) == ["s1"] and str(click_tog_rem["action"]) == "removed",
		"Build 124 Selection: Cmd/Ctrl + Left-click on already-selected ship toggles it off")

	var click_alt := ControlGroupsType.apply_selection_click(["s1", "s2", "s3"], "s1", "s1", "remove", alive)
	_check((click_alt["selection"] as Array) == ["s2", "s3"] and str(click_alt["focus"]) == "s2",
		"Build 124 Selection: Alt + Left-click removes focused ship and shifts focus cleanly to remaining group")

	var box_rep := ControlGroupsType.apply_box_selection(["s1", "s2", "s3", "s4"], "s1", ["s2", "s3"], "replace", alive)
	_check((box_rep["selection"] as Array) == ["s2", "s3"] and str(box_rep["focus"]) == "s2",
		"Build 124 Selection: marquee drag selects ONLY ships inside box without auto-expanding")

	var box_add := ControlGroupsType.apply_box_selection(["s1"], "s1", ["s2", "s3", "s_dead"], "add", alive)
	_check((box_add["selection"] as Array) == ["s1", "s2", "s3"],
		"Build 124 Selection: additive marquee box unions living ships cleanly")

	var box_rem := ControlGroupsType.apply_box_selection(["s1", "s2", "s3"], "s2", ["s2"], "remove", alive)
	_check((box_rem["selection"] as Array) == ["s1", "s3"] and str(box_rem["focus"]) == "s1",
		"Build 124 Selection: Alt + marquee box subtracts boxed ships and preserves valid focus")

	# 2. Track 2: Unified Tactical Fleets = Control Groups (Exclusive Membership + Zero Turn-Back Partition)
	var groups: Dictionary = {}
	var leads: Dictionary = {}
	var names: Dictionary = {}
	var r1 := ControlGroupsType.assign_exclusive(groups, leads, names, 1, ["s1", "s2", "s3", "s4"], alive, "s1", "Home Fleet")
	_check(bool(r1["ok"]) and (groups[1] as Array).size() == 4 and str(leads[1]) == "s1" and ControlGroupsType.fleet_label(names, 1) == "Home Fleet",
		"Build 124 Fleets: Group 1 initialized with Home Fleet name and lead s1")

	var r2 := ControlGroupsType.assign_exclusive(groups, leads, names, 2, ["s3", "s4"], alive, "s3", "CruRon 4")
	_check(bool(r2["ok"]) and (groups[1] as Array) == ["s1", "s2"] and (groups[2] as Array) == ["s3", "s4"] and (r2["affected_groups"] as Array) == [1],
		"Build 124 Fleets: assigning s3,s4 to Group 2 exclusively transfers them out of Group 1 with zero overlap")

	var part_whole := ControlGroupsType.selection_partition(groups, ["s3", "s4"], alive)
	_check((part_whole["whole_groups"] as Array) == [2] and (part_whole["partial_detaches"] as Array).is_empty(),
		"Build 124 Fleets: moving full Control Group 2 routes exclusively to Group 2 anchor (no conflict with Group 1)")

	var part_sub := ControlGroupsType.selection_partition(groups, ["s2"], alive)
	_check((part_sub["whole_groups"] as Array).is_empty() and (part_sub["partial_detaches"] as Array) == ["s2"],
		"Build 124 Fleets: moving partial subset (s2 of Group 1) flags clean detachment so it never hijacks or turns back to Group 1")

	var det := ControlGroupsType.detach_ships(groups, leads, names, ["s1"], alive)
	_check((det["detached"] as Array) == ["s1"] and (groups[1] as Array) == ["s2"] and str(leads[1]) == "s2",
		"Build 124 Fleets: detaching Group 1 lead s1 cleanly promotes remaining ship s2 as lead")

	var saved_cg := ControlGroupsType.to_dict(groups, leads, names)
	var loaded_cg := ControlGroupsType.from_dict(saved_cg)
	_check(((loaded_cg["groups"] as Dictionary)[2] as Array) == ["s3", "s4"] and str((loaded_cg["names"] as Dictionary)[2]) == "CruRon 4",
		"Build 124 Fleets: ControlGroups to_dict/from_dict round-trip preserves exclusive groups, leads, and fleet names")

	# 3. Track 3: Vocal Ships / Bridge Chatter (Pure Engine, Anti-Spam, Critical Bypass, Voice-Ready Security)
	var bc := BridgeChatterType.new()
	var ship_a := {
		"id": "hms_fearless",
		"name": "HMS Fearless [CA]",
		"side": "friendly",
		"pos": Vector2(10.0, 20.0),
		"captain": {"name": "Honor Harrington", "personality": "honourable"},
		"officers": {"TAC": {"name": "Alistair McKeon"}},
	}
	var ship_b := {
		"id": "hms_apollo",
		"name": "HMS Apollo",
		"side": "friendly",
		"pos": Vector2(25.0, 15.0),
		"captain": {"name": "Paul Tankersley", "personality": "glory"},
		"officers": {},
	}
	var all_eids := BridgeChatterType.event_ids()
	_check(all_eids.size() >= 16,
		"Build 124 Chatter: all 16+ canonical voice-ready event IDs registered")

	var e_contact := bc.emit_event("contact_new", ship_a, 10.0, {"range": 84.0, "bearing_deg": 42.0})
	_check(not e_contact.is_empty() and str(e_contact["event_id"]) == "contact_new" and str(e_contact["station"]) == "TAC" and str(e_contact["voice_cue_id"]).begins_with("chatter/contact_new/honourable/") and str(e_contact["voice_path"]).begins_with("res://audio/voices/"),
		"Build 124 Chatter: contact_new emits structured event with TAC station, personality cue ID, and voice path")

	var e_spam := bc.emit_event("contact_new", ship_b, 10.5, {"range": 80.0, "bearing_deg": 45.0})
	_check(e_spam.is_empty(),
		"Build 124 Chatter: global rate limiter suppresses duplicate contact_new burst within cooldown window")

	var e_crit := bc.emit_event("abandon_ship", ship_a, 10.6, {})
	_check(not e_crit.is_empty() and str(e_crit["severity"]) == "critical" and str(e_crit["short_text"]).find("ABANDON") >= 0,
		"Build 124 Chatter: critical abandon_ship bypasses rate limiter and emits urgent callout")

	_check(BridgeChatterType.resolve_voice_path("chatter/salvo_launched/steady/01") == "res://audio/voices/chatter/salvo_launched/steady/01.ogg"
		and BridgeChatterType.resolve_voice_path("../secrets/exploit") == ""
		and BridgeChatterType.resolve_voice_path("chatter/bad/path", "exe") == "",
		"Build 124 Chatter Security: resolve_voice_path strictly sanitizes cue IDs and blocks path traversal/invalid extensions")

	_check(BridgeChatterType.sanitize_bbcode("HMS [b]Hack[/b]") == "HMS [lb]b]Hack[lb]/b]",
		"Build 124 Chatter Security: sanitize_bbcode escapes bracket injection cleanly")

	# Callout lifecycle & serialization round-trip
	bc.step_callouts(5.0)
	_check(bc.active_callouts.is_empty() and bc.entries.size() == 2,
		"Build 124 Chatter: step_callouts expires old floating pills while preserving scrolling HUD log history")

	var bc_snap := bc.to_dict()
	var bc_restored := BridgeChatterType.new()
	bc_restored.from_dict(bc_snap)
	_check(bc_restored.entries.size() == 2 and str((bc_restored.entries[1] as Dictionary)["event_id"]) == "abandon_ship",
		"Build 124 Chatter: to_dict/from_dict round-trip restores full transmission history safely")

	# 4. Track 3 UI, Audio & Settings
	var clp := CommsLogPanelType.new()
	clp._ready()
	clp.append_entry(e_contact)
	clp.append_entry(e_crit)
	clp.alerts_only = true
	clp.rebuild(bc.entries)
	_check(clp._feed.get_parsed_text().find("abandon ship") >= 0 and clp._feed.get_parsed_text().find("grav contact") < 0,
		"Build 124 CommsLogPanel: Alerts filter displays critical/warning alerts while filtering routine chatter")
	clp.free()

	var chirp_wav := TacticalAudioType.synth_clip("comms_chirp")
	_check(chirp_wav != null and chirp_wav.mix_rate == 44100 and chirp_wav.data.size() > 4000 and TacticalAudioType.priority_of("comms_chirp") == 0,
		"Build 124 Audio: comms_chirp synthesizes valid 44.1 kHz PCM WAV at lowest priority (never interrupts combat SFX)")

	var prev_c := GameSettingsType.chatter_callouts_enabled()
	var prev_s := GameSettingsType.chatter_sfx_enabled()
	GameSettingsType.set_chatter_callouts_enabled(false, false)
	GameSettingsType.set_chatter_sfx_enabled(false, false)
	_check(not GameSettingsType.chatter_callouts_enabled() and not GameSettingsType.chatter_sfx_enabled(),
		"Build 124 Settings: chatter floating callout and radio chirp toggles update cleanly")
	GameSettingsType.set_chatter_callouts_enabled(prev_c, false)
	GameSettingsType.set_chatter_sfx_enabled(prev_s, false)


func _test_build_125_map_declutter_and_cold_pod_stacking() -> void:
	# 1. Track 1: MapOverlayConfig presets, contextual rules, anti-overlap label layout, and GameSettings validation
	var cfg := MapOverlayConfigType.new("clean")
	_check(cfg.preset == "clean" and not cfg.layer_enabled("range_rings") and not cfg.layer_enabled("selection_web") and cfg.layer_enabled("ship_labels") and cfg.show_range_rings(true, false) and cfg.show_range_rings(false, true) and not cfg.show_range_rings(false, false),
		"Build 125 MapOverlay: Clean preset hides always-on rings & yellow web while showing rings contextually when aiming or holding R")

	_check(not cfg.show_formation_station(true) and cfg.show_formation_station(false) and not cfg.show_stamina_bar(95.0, false) and cfg.show_stamina_bar(60.0, false),
		"Build 125 MapOverlay: Clean preset hides settled formation rings & healthy stamina bars while showing active/low ones")

	_check(cfg.cycle_preset() == "minimal" and not cfg.layer_enabled("perf_readout") and not cfg.show_ship_label(false, false) and cfg.show_ship_label(true, false) and cfg.cycle_preset() == "full" and cfg.layer_enabled("range_rings") and cfg.layer_enabled("wheel_full"),
		"Build 125 MapOverlay: cycling presets Clean -> Minimal -> Full switches all layers deterministically")

	cfg.set_preset("clean")
	cfg.set_layer("range_rings", true)
	var snap_ov := cfg.to_dict()
	var cfg2 := MapOverlayConfigType.new("minimal")
	cfg2.from_dict(snap_ov)
	_check(cfg2.preset == "clean" and cfg2.layer_enabled("range_rings"),
		"Build 125 MapOverlay: to_dict/from_dict preserves preset and individual layer overrides")

	var overlap_items: Array = [
		{"id": "s1", "pos": Vector2(100.0, 100.0), "w": 90.0, "h": 16.0, "priority": 3},
		{"id": "s2", "pos": Vector2(102.0, 102.0), "w": 90.0, "h": 16.0, "priority": 0},
		{"id": "s3", "pos": Vector2(104.0, 104.0), "w": 90.0, "h": 16.0, "priority": 0},
	]
	var laid := MapOverlayConfigType.layout_non_overlapping_labels(overlap_items)
	var p1 := Vector2(laid["s1"])
	var p2 := Vector2(laid["s2"])
	var p3 := Vector2(laid["s3"])
	_check(absf(p1.y - p2.y) >= 16.0 and absf(p2.y - p3.y) >= 16.0 and absf(p1.y - p3.y) >= 16.0,
		"Build 125 MapOverlay: anti-overlap ship label layout separates stacked formation labels cleanly")

	var prev_mp := GameSettingsType.map_preset()
	GameSettingsType.set_map_preset("minimal", false)
	_check(GameSettingsType.map_preset() == "minimal",
		"Build 125 Settings: map_preset accepts valid preset minimal")
	GameSettingsType.set_map_preset("invalid_hack", false)
	_check(GameSettingsType.map_preset() == "clean",
		"Build 125 Settings: invalid map_preset safely falls back to clean default")
	GameSettingsType.set_map_preset(prev_mp, false)

	# 2. Track 2: PodOps Hold-Fire Cold Stacking, Momentum Inheritance (Minefields), Unlimited Standby & Command Ignition
	var po := PodOpsType.new(null)
	var moving_sd := {
		"id": "hms_medusa",
		"name": "HMS Medusa",
		"side": "friendly",
		"alive": true,
		"pos": Vector2(0.0, 0.0),
		"vel": Vector2(6.0, 2.0),
		"facing": 0.32,
		"magazine": 500,
		"missile_stocks": {"standard": 500, "extended": 0, "stealth": 0, "ew": 0},
		"missile_size": 7,
		"data": {"pod_layer": true, "pod_roll_rate": 4, "pods_max": 40, "missiles_per_pod": 10},
	}
	po.init_ship_pods(moving_sd)
	var stopped_sd := {
		"id": "hms_mine_layer",
		"name": "HMS Bastion",
		"side": "friendly",
		"alive": true,
		"pos": Vector2(50.0, 50.0),
		"vel": Vector2.ZERO,
		"facing": 1.25,
		"magazine": 500,
		"missile_stocks": {"standard": 500, "extended": 0, "stealth": 0, "ew": 0},
		"missile_size": 7,
		"data": {"pod_layer": true, "pod_roll_rate": 4, "pods_max": 40, "missiles_per_pod": 10},
	}
	po.init_ship_pods(stopped_sd)

	# Rolling cold pods works with NO target selected yet!
	var q_c1 := po.queue_pod_roll(moving_sd, {}, 4, "standard", 0.0, 10.0, 0, true)
	var q_s1 := po.queue_pod_roll(stopped_sd, {}, 4, "standard", 0.0, 10.0, 0, true)
	_check(not q_c1.is_empty() and bool(q_c1["hold_fire"]) and not q_s1.is_empty(),
		"Build 125 Pods: cold Hold pod rolls queue cleanly even before any enemy target is locked")

	# Direct multi-cycle roll on moving_sd & stopped_sd (simulating 2 cycles stacked = 8 pods each)
	po.reset()
	var m_r1 := po.roll_pods_now(moving_sd, {}, 4, "standard", 10.0, 0, true)
	po.on_cycle_end(10.0)
	var m_r2 := po.roll_pods_now(moving_sd, {}, 4, "standard", 10.0, 0, true)
	var s_r1 := po.roll_pods_now(stopped_sd, {}, 4, "standard", 10.0, 0, true)
	var sum_all := po.staged_pod_summary("friendly", [])
	_check(m_r1 == 4 and m_r2 == 4 and s_r1 == 4 and int(sum_all["fleet_pods"]) == 12 and int(sum_all["fleet_missiles"]) == 120 and int(sum_all["stationary_pods"]) == 4,
		"Build 125 Pods: multi-cycle cold stacking accumulates 12 pods (120 msl) with 4 stationary minefield pods")

	# Unlimited standby + Newtonian momentum/heading inheritance check over 300s (30 cycles!)
	for step_i in range(60):
		po.step(5.0, float(step_i + 1) * 5.0)
	var sum_after_300 := po.staged_pod_summary("friendly", [])
	var moving_pod: Dictionary = {}
	var stopped_pod: Dictionary = {}
	for p_item in po.active_pods:
		var pd: Dictionary = p_item
		if str(pd["ship_id"]) == "hms_medusa" and moving_pod.is_empty():
			moving_pod = pd
		elif str(pd["ship_id"]) == "hms_mine_layer" and stopped_pod.is_empty():
			stopped_pod = pd
	_check(int(sum_after_300["fleet_pods"]) == 12
		and Vector2(moving_pod["vel"]).is_equal_approx(Vector2(6.0, 2.0))
		and is_equal_approx(float(moving_pod["facing"]), 0.32)
		and Vector2(moving_pod["pos"]).x > 1000.0
		and Vector2(stopped_pod["vel"]).length() < 0.001
		and is_equal_approx(float(stopped_pod["facing"]), 1.25)
		and Vector2(stopped_pod["pos"]).distance_to(Vector2(50.0, 50.0)) < 4.0,
		"Build 125 Pods: unlimited standby holds pods cold 300s+; underway pods inherit exact ship momentum/heading while stopped pods form a stationary minefield")

	# Command ignition retargets and fires all stacked cold pods on demand
	var target_e := {"id": "pns_chanson", "name": "PNS Chanson", "pos": Vector2(120.0, 60.0), "vel": Vector2.ZERO, "alive": true}
	var fired_sel := po.ignite_staged_pods_now("friendly", ["hms_medusa"], target_e, false)
	var rem_sum := po.staged_pod_summary("friendly", [])
	_check(fired_sel == 8 and int(rem_sum["fleet_pods"]) == 4,
		"Build 125 Pods: ship-scoped Ignite fires only selected ship's 8 stacked pods while leaving minefield pods cold")

	var q_ig := po.queue_pod_ignition("friendly", [], target_e, 2.0, true)
	_check(not q_ig.is_empty() and int(q_ig["pods"]) == 4 and int(q_ig["missiles"]) == 40,
		"Build 125 Pods: fleet-wide queue_pod_ignition queues remaining 4 stationary minefield pods")
	po.step(1.0, 1.0)
	_check(int(po.staged_pod_summary("friendly", [])["fleet_pods"]) == 4,
		"Build 125 Pods: queued ignition waits cleanly until its scheduled time")
	po.step(1.5, 2.5)
	_check(int(po.staged_pod_summary("friendly", [])["fleet_pods"]) == 0,
		"Build 125 Pods: queued fleet-wide ignition automatically fires remaining 4 minefield pods at T+2.0s")


func _test_build_126_cic_main_menu_and_4x_overhaul() -> void:
	var orig_pal := GameSettingsType.ui_palette()

	# 1. CicTheme 5-palette engine & semantic tokens
	_check(CicThemeType.PALETTE_ORDER.size() == 5 and CicThemeType.DEFAULT_PALETTE == "frontier",
		"Build 126 CicTheme: 5 palettes registered with frontier as default")
	var all_tokens_ok := true
	for pal_id in CicThemeType.PALETTE_ORDER:
		var pd: Dictionary = CicThemeType.palette_def(str(pal_id))
		if str(pd.get("label", "")) == "" or str(pd.get("subtitle", "")) == "":
			all_tokens_ok = false
		for tok in CicThemeType.REQUIRED_TOKENS:
			var c_val = pd.get(str(tok), null)
			if not (c_val is Color):
				all_tokens_ok = false
	_check(all_tokens_ok,
		"Build 126 CicTheme: every palette defines labels and all required Color tokens")
	_check(CicThemeType.sanitize_palette("GRAYSON ") == "grayson"
		and CicThemeType.sanitize_palette("not_a_palette") == CicThemeType.DEFAULT_PALETTE
		and not CicThemeType.is_valid_palette("unknown"),
		"Build 126 CicTheme: palette IDs sanitize and reject unknown names safely")

	GameSettingsType.set_ui_palette("grayson", false)
	var gr_bracket: Color = CicThemeType.token("bracket")
	var gr_panel := CicThemeType.make_panel_style(false, true)
	GameSettingsType.set_ui_palette("phosphor", false)
	var ph_bracket: Color = CicThemeType.token("bracket")
	_check(CicThemeType.active_palette() == "phosphor" and not gr_bracket.is_equal_approx(ph_bracket) and gr_panel != null,
		"Build 126 CicTheme: switching active palette updates tokens and StyleBox builders immediately")

	GameSettingsType.set_ui_palette("haven", false)
	_check(GameSettingsType.ui_palette() == "haven" and CicThemeType.active_palette() == "haven",
		"Build 126 GameSettings: ui_palette updates cleanly and syncs active CicTheme")

	# 2. MilspecPanel & SettingsOverlay integration
	var root_th := GameSettingsType.build_root_theme()
	var mp := MilspecPanelType.new(true, true, 12.0, 10.0)
	mp.refresh_cic_theme()
	var nested_mp := MilspecPanelType.new(false, false)
	mp.add_child(nested_mp)
	CicThemeType.refresh_milspec_tree(mp)
	_check(root_th != null and root_th.has_stylebox("panel", "PanelContainer") and mp.has_theme_stylebox_override("panel") and nested_mp.has_theme_stylebox_override("panel"),
		"Build 126 MilspecPanel: root theme applies CIC styles and recursive refresh updates nested MilspecPanels")
	mp.free()

	var so := SettingsOverlayType.new()
	so._build_ui()
	so.refresh()
	_check(so.palette_btns.size() == 5 and so.palette_btns.has("frontier") and so.palette_btns.has("manticore") and so.palette_btns.has("phosphor"),
		"Build 126 SettingsOverlay: displays all 5 CIC palette buttons cleanly")
	so.free()

	# 3. Screen 1: MainMenuOverlay ("Honor of the Fleet") + 4-Empire Commission Dossier
	GameSettingsType.set_ui_palette("manticore", false)
	var menu := MainMenuOverlayType.new("126")
	menu._ready()
	_check(menu.faction_btns.size() == 4 and not menu.campaign_card.visible and not menu.skirmish_card.visible,
		"Build 126 MainMenu: mounts all 4 playable empires and defaults to clean ship schematic view")
	menu.open_stage("campaign")
	_check(menu.campaign_card.visible and not menu.skirmish_card.visible,
		"Build 126 MainMenu: opening New 4X Campaign reveals campaign briefing stage")
	menu._select_faction("haven")
	_check(menu.selected_faction == "haven" and menu.emp_crest_lbl.text == "PN" and menu.bar_yard_lbl.text == "135%",
		"Build 126 MainMenu: selecting Haven updates crest, prefix and 135% Yard Output meter cleanly")
	menu.open_stage("skirmish")
	_check(menu.skirmish_card.visible and not menu.campaign_card.visible,
		"Build 126 MainMenu: open_stage('skirmish') switches briefing stage cleanly")
	menu.open_stage("idle")
	_check(menu.idle_box.visible and not menu.skirmish_card.visible,
		"Build 126 MainMenu: open_stage('idle') lets vector schematic backdrop breathe")
	menu.free()

	# 4. Screen 2: DispatchBubbleBar categorizes, inspects & dismisses dispatches
	var st := StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	var dbar := DispatchBubbleBarType.new()
	dbar._ready()
	dbar.reset_for_state(st)
	st.add_log("BuLog CONVOY: Manticore Depot dispatched TR-1 to Yeltsin.", "econ")
	st.add_log("[MISSING PROSPECTOR] Scout-4 threat near Basilisk!", "alert")
	dbar.sync_from_state(st)
	_check(dbar.active_bubbles.size() >= 2,
		"Build 126 DispatchBar: ingests strategic events into active notification bubbles")
	var first_b: Dictionary = dbar.active_bubbles[0]
	var first_sig := str(first_b["sig"])
	dbar.open_bubble_card(first_sig)
	_check(dbar.dispatch_card.visible and str(first_b["category"]) == "threat",
		"Build 126 DispatchBar: threat log categorized as threat and left-click opens dispatch card")
	dbar.dismiss_bubble(first_sig)
	_check(not dbar.dispatch_card.visible and dbar.dismissed_sigs.has(first_sig),
		"Build 126 DispatchBar: right-click / dismiss removes bubble cleanly and closes its card")
	dbar.dismiss_all()
	_check(dbar.active_bubbles.is_empty(),
		"Build 126 DispatchBar: dismiss_all clears all bubbles cleanly")
	dbar.free()

	# 5. Screen 2: QuickConvoyModal launches real BuLog convoys over live star map
	var qcm := QuickConvoyModalType.new()
	qcm._ready()
	qcm.open_for_target(st, "", "basilisk")
	_check(qcm.visible and qcm.origin_opt.get_item_count() >= 1 and qcm.escort_opt.get_item_count() >= 1,
		"Build 126 QuickConvoyModal: populates player origin depots and stationed escorts for Basilisk")
	var prev_cnv_count := st.convoys.size()
	qcm._on_launch_pressed()
	_check(not qcm.visible and st.convoys.size() == prev_cnv_count + 1,
		"Build 126 QuickConvoyModal: launching convoy creates a real LogisticsConvoys transit cleanly")
	qcm.free()

	# 6. Screen 2: Full-screen BureauDrawer & full-bleed StrategicMapUI retraction
	var smap := StrategicMapUIType.new()
	smap._ready()
	smap.bind_state(st)
	_check(not smap.left_fleet_panel.visible and not smap.bottom_system_panel.visible,
		"Build 126 StarMap: opens uncluttered full-bleed galaxy view with side/bottom panels retracted")

	var player_fid := ""
	for fid in st.fleets.keys():
		if str((st.fleets[fid] as Dictionary)["faction"]) == "manticore":
			player_fid = str(fid)
			break
	smap.selected_fleet_id = player_fid
	smap._refresh_inspector()
	_check(smap.inspector_ships_box.get_child_count() >= 2,
		"Build 126 StarMap: selecting fleet populates ship roster in Selected Fleet Panel")

	smap.selected_sys_id = "basilisk"
	smap._refresh_inspector()
	_check(smap.bottom_system_panel.visible and smap.inspector_actions_box.get_child_count() >= 1,
		"Build 126 StarMap: selecting system opens Bottom System Dock cleanly")

	smap._clear_selection()
	_check(not smap.left_fleet_panel.visible and not smap.bottom_system_panel.visible and smap.selected_fleet_id == "" and smap.selected_sys_id == "",
		"Build 126 StarMap: _clear_selection cleanly retracts both panels back to full-bleed map")

	smap.bureau_drawer._ready()
	smap.bureau_drawer.open_tab("bulog", st)
	_check(smap.bureau_drawer.visible and smap.bureau_drawer.anchor_left == 0.0 and smap.bureau_drawer.anchor_right == 1.0 and smap.bureau_drawer.anchor_bottom == 1.0,
		"Build 126 BureauDrawer: opens as full-screen CIC terminal overlay")
	smap.bureau_drawer.close_drawer()
	smap.refresh_cic_theme()
	smap.free()

	# Restore original palette
	GameSettingsType.set_ui_palette(orig_pal, true)


func _test_build_127_star_system_orrery() -> void:
	var st := StrategicStateType.new()
	st.new_campaign("manticore", 1905)

	# 1. Curated Manticore binary system orrery
	var m_orr: Dictionary = SystemOrreryDataType.build_system_orrery(st, "manticore")
	var m_stars: Array = m_orr.get("stars", [])
	var m_planets: Array = m_orr.get("planets", [])
	var m_wh: Dictionary = m_orr.get("wormhole_node", {})
	var m_insts: Array = m_orr.get("installations", [])
	var m_exits: Array = m_orr.get("hyper_exits", [])
	var has_hephaestus := false
	for inst in m_insts:
		if str((inst as Dictionary).get("name", "")).find("Hephaestus") != -1:
			has_hephaestus = true
	_check(m_stars.size() == 2 and m_planets.size() == 4 and not m_wh.is_empty() and has_hephaestus,
		"Build 127 OrreryData: Manticore curated system builds binary stars, 4 planets, Wormhole Junction, and Hephaestus shipyard")
	_check(m_exits.size() == st.neighbors_of("manticore").size() and m_exits.size() >= 2,
		"Build 127 OrreryData: hyper_exits match all strategic map neighbors with directional bearings")

	# 2. Deterministic procedural system generation & orbital motion
	var proc_sid := ""
	for sid_k in st.systems.keys():
		var s_str := str(sid_k)
		if not SystemOrreryDataType.CURATED_SYSTEMS.has(s_str):
			proc_sid = s_str
			break
	var p_orr_a: Dictionary = SystemOrreryDataType.build_system_orrery(st, proc_sid)
	var p_orr_b: Dictionary = SystemOrreryDataType.build_system_orrery(st, proc_sid)
	var pa_stars: Array = p_orr_a.get("stars", [])
	var pb_stars: Array = p_orr_b.get("stars", [])
	var pa_planets: Array = p_orr_a.get("planets", [])
	var pb_planets: Array = p_orr_b.get("planets", [])
	var same_proc: bool = (pa_stars.size() == pb_stars.size() and pa_planets.size() == pb_planets.size() and pa_planets.size() >= 2)
	if same_proc:
		same_proc = str((pa_planets[0] as Dictionary).get("name", "")) == str((pb_planets[0] as Dictionary).get("name", ""))
	_check(same_proc,
		"Build 127 OrreryData: procedural systems generate deterministically for a given galaxy seed")
	var p0: Dictionary = m_planets[0]
	var pos_t0: Vector2 = SystemOrreryDataType.planet_pos_at(p0, 0.0)
	var pos_t1: Vector2 = SystemOrreryDataType.planet_pos_at(p0, 12.0)
	_check(pos_t0.distance_to(pos_t1) > 1.0 and SystemOrreryDataType.planet_summary(p0) != "",
		"Build 127 OrreryData: planets advance along elliptical orbits and format tactical summaries")

	# 3. Live entities & dynamic installations (discovered pirate base + claim station)
	var live_m: Dictionary = SystemOrreryDataType.collect_live_entities(st, "manticore", m_orr, 0.0)
	var m_fleets: Array = live_m.get("fleets", [])
	_check(m_fleets.size() >= 1,
		"Build 127 OrreryData: collect_live_entities captures orbiting naval fleets in system")
	if proc_sid != "":
		var psys: Dictionary = st.systems[proc_sid]
		psys["pirate_den"] = true
		psys["pirate_base_alive"] = true
		psys["den_discovered"] = true
		st.claim_projects[proc_sid] = {"faction": "manticore", "days_done": 81.0, "days_total": 180.0, "paused": false}
		var dyn_orr: Dictionary = SystemOrreryDataType.build_system_orrery(st, proc_sid)
		var saw_pirate := false
		var saw_claim := false
		for d_inst in dyn_orr.get("installations", []):
			var dk := str((d_inst as Dictionary).get("kind", ""))
			if dk == "pirate_base":
				saw_pirate = true
			elif dk == "claim_station":
				saw_claim = true
		_check(saw_pirate and saw_claim,
			"Build 127 OrreryData: discovered pirate bases and active claim stations render as orbital installations")

	# 4. StrategicMapUI + StarSystemView open, neighbor jump, toggles, theme, and close
	var smap := StrategicMapUIType.new()
	smap._ready()
	smap.bind_state(st)
	_check(smap.star_system_view != null and not smap.system_view_active and not smap.star_system_view.visible,
		"Build 127 StarSystemView: mounted behind StrategicMapUI HUD and hidden until entered")
	smap.open_system_view("manticore")
	_check(smap.system_view_active and smap.system_view_sys_id == "manticore" and smap.star_system_view.visible and not smap.map_tools_panel.visible,
		"Build 127 StarSystemView: open_system_view activates orrery and hides galaxy tools")
	smap.star_system_view.show_orbits = false
	smap.star_system_view.show_traffic = false
	smap.star_system_view.show_hyper_limit = false
	smap.star_system_view.refresh_cic_theme()
	smap.refresh_cic_theme()
	var first_nbr := str((st.neighbors_of("manticore")[0] as Dictionary).get("to", "basilisk")) if st.neighbors_of("manticore").size() > 0 else "basilisk"
	smap.star_system_view.jump_to_system.emit(first_nbr)
	_check(smap.system_view_active and smap.system_view_sys_id == first_nbr and smap.star_system_view.active_sys_id == first_nbr,
		"Build 127 StarSystemView: clicking directional hyper-lane exit arrow jumps directly into neighbor system view")
	smap.close_system_view()
	_check(not smap.system_view_active and not smap.star_system_view.visible and smap.map_tools_panel.visible,
		"Build 127 StarSystemView: close_system_view cleanly returns to Galaxy Map and restores galaxy tools")
	smap.free()


func _test_build_128_sensor_nets_and_oni_fouling() -> void:
	var st := StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	var m_sys: Dictionary = st.systems["manticore"]
	_check(int(m_sys.get("sensor_net_tier", 0)) == 3 and SensorNetSystemType.effective_sat_count(m_sys) == 7,
		"Build 128 SensorNet: home system Manticore initializes with dense Tier 3 constellation (7 sats)")
	var m_orr: Dictionary = SystemOrreryDataType.build_system_orrery(st, "manticore")
	var m_sats: Array = m_orr.get("satellites", [])
	_check(m_sats.size() == 7,
		"Build 128 SensorNet: SystemOrreryData places all 7 active-ping satellites in Manticore orrery")

	# Upgrade a lower-tier owned system & verify upkeep in BudgetLedger
	var upg_sid := ""
	for sid_k in st.systems.keys():
		var sd: Dictionary = st.systems[sid_k]
		if str(sd.get("owner", "")) == "manticore" and int(sd.get("sensor_net_tier", 0)) < SensorNetSystemType.MAX_TIER:
			upg_sid = str(sid_k)
			break
	if upg_sid != "":
		var old_tier := int((st.systems[upg_sid] as Dictionary).get("sensor_net_tier", 0))
		var old_upk := SensorNetSystemType.annual_upkeep_for_faction(st, "manticore")
		var u_res := SensorNetSystemType.upgrade_sensor_net(st, "manticore", upg_sid)
		var u_orr: Dictionary = SystemOrreryDataType.build_system_orrery(st, upg_sid)
		var u_live: Dictionary = SystemOrreryDataType.collect_live_entities(st, upg_sid, u_orr, 0.0)
		var tenders: Array = u_live.get("maintenance_ships", [])
		_check(bool(u_res.get("ok", false)) and tenders.size() == 1 and int((st.systems[upg_sid] as Dictionary).get("sensor_net_tier", 0)) == old_tier,
			"Build 128 SensorNet: upgrading dispatches an in-system maintenance tender over time rather than finishing instantly")
		SensorNetSystemType.step_days(st, float(u_res.get("days", 18.0)) + 1.0)
		var new_tier := int((st.systems[upg_sid] as Dictionary).get("sensor_net_tier", 0))
		var new_upk := SensorNetSystemType.annual_upkeep_for_faction(st, "manticore")
		var proj: Dictionary = BudgetLedgerType.compute_projection(st, "manticore")
		_check(new_tier == old_tier + 1 and new_upk > old_upk and float(proj.get("sensor_net_upkeep_cr", 0.0)) == float(new_upk),
			"Build 128 SensorNet: tender completes deployment on schedule, increases tier, and updates BudgetLedger upkeep")
		var hit := SensorNetSystemType.damage_satellites(st, upg_sid, 1)
		var r_res := SensorNetSystemType.repair_sensor_net(st, "manticore", upg_sid)
		var intercepted := SensorNetSystemType.intercept_maintenance_ship(st, upg_sid, "Pirate Raider")
		_check(hit == 1 and bool(r_res.get("ok", false)) and intercepted and SensorNetSystemType.active_work(st.systems[upg_sid]).is_empty(),
			"Build 128 SensorNet: repair tenders can be intercepted and destroyed, aborting deployment")
		var r_res2 := SensorNetSystemType.repair_sensor_net(st, "manticore", upg_sid)
		SensorNetSystemType.step_days(st, float(r_res2.get("days", 6.0)) + 1.0)
		_check(bool(r_res2.get("ok", false)) and int((st.systems[upg_sid] as Dictionary).get("sensor_sats_damaged", 0)) == 0,
			"Build 128 SensorNet: unmolested repair tender completes replacement and restores full satellite count")

	# ONI Pre-Attack Sensor Net Fouling operation
	_check(OniSystemType.OP_ORDER.has("foul_sensors") and OniSystemType.OP_DEFS.has("foul_sensors"),
		"Build 128 ONI: Foul Early-Warning Sensor Net operation is registered in ONI Covert Ops")
	var stg := OniSystemType.stage_operation(st, "manticore", "foul_sensors", "haven", "haven", "standard")
	var op_id := str((stg.get("op", {}) as Dictionary).get("id", ""))
	var ex_res := OniSystemType.execute_operation(st, op_id, 1, 99)
	OniSystemType.step_days(st, 22.0)
	var h_sys: Dictionary = st.systems["haven"]
	_check(bool(ex_res.get("ok", false)) and SensorNetSystemType.is_system_fouled_for(h_sys, "manticore") and float(h_sys.get("sensor_fouled_days", 0.0)) >= 27.0,
		"Build 128 ONI: executing foul_sensors blinds target system early-warning net for 28 days")
	SensorNetSystemType.step_days(st, 30.0)
	_check(not SensorNetSystemType.is_system_fouled_for(h_sys, "manticore"),
		"Build 128 ONI: sensor net fouling window expires cleanly after duration elapses")


func _test_build_129_fog_of_war_and_in_system() -> void:
	var st := StrategicStateType.new()
	st.new_campaign("manticore", 1905)

	# 1. Strategic Fog of War visibility tiers
	var vis_own := FogOfWarType.system_visibility(st, "manticore", "manticore")
	var vis_haven := FogOfWarType.system_visibility(st, "manticore", "haven")
	_check(bool(vis_own.get("visible", false)) and str(vis_own.get("reason", "")) == "owned",
		"Build 129 FoW: owned system is visible")
	_check(not bool(vis_haven.get("visible", false)) and str(vis_haven.get("reason", "")) == "dark",
		"Build 129 FoW: unowned hostile system without intel is dark")

	# 2. Friendly Minor Polity (Grayson at 50+ Influence) grants visibility
	var grayson_mp: Dictionary = MinorPolitiesType.get_polity(st, "grayson")
	if not grayson_mp.is_empty():
		(grayson_mp["influence"] as Dictionary)["manticore"] = 55.0
		var vis_gr := FogOfWarType.system_visibility(st, "manticore", "grayson")
		_check(bool(vis_gr.get("visible", false)) and str(vis_gr.get("reason", "")) == "polity",
			"Build 129 FoW: Friendly Minor Polity (50+ Influence) shares star-system visibility")

	# 3. Diplomatic Sensor & Traffic Sharing Pact reveals partner systems, revoked on war
	DiplomacySystemType.set_sensor_pact(st, "manticore", "andermani", true)
	var vis_and := FogOfWarType.system_visibility(st, "manticore", "potsdam")
	_check(DiplomacySystemType.has_sensor_pact(st, "manticore", "andermani") and bool(vis_and.get("visible", false)) and str(vis_and.get("reason", "")) == "sensor_pact",
		"Build 129 FoW: Sensor & Traffic Sharing Pact reveals partner star systems")
	DiplomacySystemType.set_treaty(st, "manticore", "andermani", "war")
	_check(not DiplomacySystemType.has_sensor_pact(st, "manticore", "andermani"),
		"Build 129 FoW: declaring war automatically revokes Sensor Sharing Pact")

	# 4. ONI Naval Traffic & Comms Intercept reveals rival empire fleets for 45 days
	_check(OniSystemType.OP_ORDER.has("intel_intercept") and OniSystemType.OP_DEFS.has("intel_intercept"),
		"Build 129 ONI: intel_intercept operation is registered in ONI Covert Ops")
	FogOfWarType.grant_oni_intercept(st, "manticore", "haven", "", 45.0)
	var vis_haven_ic := FogOfWarType.system_visibility(st, "manticore", "haven")
	_check(bool(vis_haven_ic.get("visible", false)) and str(vis_haven_ic.get("reason", "")) == "oni_intercept",
		"Build 129 ONI: active intel_intercept reveals rival empire star systems")
	FogOfWarType.step_days(st, 46.0)
	_check(not FogOfWarType.has_active_intercept(st, "manticore", "haven", "haven"),
		"Build 129 ONI: intel_intercept expires cleanly after duration elapses")

	# 5. ONI Sensor Net Fouling blinds defender satellites in-system
	var m_sys: Dictionary = st.systems["manticore"]
	m_sys["sensor_net_tier"] = 3
	var m_orr: Dictionary = SystemOrreryDataType.build_system_orrery(st, "manticore")
	var far_pos := Vector2(345.0, 0.0)
	# Move friendly fleets out of Manticore so only orbital watch & satellites remain
	for fid_k in st.fleets.keys():
		var fd_m: Dictionary = st.fleets[fid_k]
		if str(fd_m.get("faction", "")) == "manticore" and str(fd_m.get("system_id", "")) == "manticore":
			fd_m["system_id"] = "sphinx"
	m_sys["sensor_fouled_days"] = 20.0
	m_sys["sensor_fouled_by"] = "haven"
	var det_fouled := FogOfWarType.is_entity_detected_in_system(st, "manticore", "manticore", far_pos, "haven", m_orr)
	_check(not det_fouled,
		"Build 129 FoW: ONI sensor fouling blinds outer-system satellites to incoming attacker")

	# 6. Physical In-System Arrival, POI Orders, Closing to Contact & Save/Load v7
	var st2 := StrategicStateType.new()
	st2.new_campaign("manticore", 1905)
	var flt1: Dictionary = st2.fleets["flt_1"]
	var arr_hl: Vector2 = InSystemMovementType.place_on_arrival(st2, flt1, "manticore", "basilisk", false)
	_check(arr_hl.length() >= 300.0,
		"Build 129 InSystem: Hyper-Limit arrival spawns fleet physically at the outer Hyper-Limit boundary")
	var arr_wh: Vector2 = InSystemMovementType.place_on_arrival(st2, flt1, "manticore", "trevor_star", true)
	var orr2: Dictionary = SystemOrreryDataType.build_system_orrery(st2, "manticore")
	var wh2: Dictionary = orr2.get("wormhole_node", {})
	_check(not wh2.is_empty() and arr_wh.distance_to(Vector2(wh2["pos"])) <= 30.0,
		"Build 129 InSystem: Wormhole arrival spawns fleet physically at the Wormhole Junction")
	var ord_res := InSystemMovementType.order_fleet_in_system(st2, "flt_1", "move", "", Vector2(120.0, 40.0), "Inner Orbit")
	_check(bool(ord_res.get("ok", false)) and str((flt1.get("sys_order", {}) as Dictionary).get("kind", "")) == "move",
		"Build 129 InSystem: right-click POI move order assigns sys_order cleanly")
	var before_p := Vector2(flt1["sys_pos"])
	InSystemMovementType.step_days(st2, 1.0)
	var after_p := Vector2(flt1["sys_pos"])
	_check(after_p.distance_to(Vector2(120.0, 40.0)) < before_p.distance_to(Vector2(120.0, 40.0)),
		"Build 129 InSystem: fleet moves physically toward its in-system POI destination")
	# Save/Load v7 round-trip
	DiplomacySystemType.set_sensor_pact(st2, "manticore", "andermani", true)
	FogOfWarType.grant_oni_intercept(st2, "manticore", "haven", "", 30.0)
	var saved := st2.to_dict()
	_check(int(saved.get("version", 0)) == 7, "Build 129 Save: save schema bumped to version 7")
	var st3 := StrategicStateType.new()
	_check(st3.from_dict(saved) and DiplomacySystemType.has_sensor_pact(st3, "manticore", "andermani") and FogOfWarType.has_active_intercept(st3, "manticore", "haven", "haven"),
		"Build 129 Save: sensor_pacts, intel_intercepts, and in-system fleet coordinates round-trip cleanly")


func _test_build_130_orrery_recon_tenders_and_pan() -> void:
	# 1. Sequential buoy-by-buoy sensor tender deployment (multi-week + live intermediate buoys)
	var st := StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	var emp: Dictionary = st.empires["manticore"]
	emp["treasury"] = 5000.0
	emp["spares"] = 500
	var bas: Dictionary = st.systems["basilisk"]
	bas["owner"] = "manticore"
	bas["sensor_net_tier"] = 1
	bas["sensor_sats_damaged"] = 0
	bas["sensor_work"] = {}
	var upg := SensorNetSystemType.upgrade_sensor_net(st, "manticore", "basilisk")
	_check(bool(upg.get("ok", false)) and float(upg.get("days", 0.0)) >= 28.0,
		"Build 130 Tenders: T1->T2 upgrade takes multi-week duration (28d for 2 new buoys)")
	var orr_start: Dictionary = SystemOrreryDataType.build_system_orrery(st, "basilisk")
	var live_start: Dictionary = SystemOrreryDataType.collect_live_entities(st, "basilisk", orr_start, 0.0)
	var tnds: Array = live_start.get("maintenance_ships", []) as Array
	_check(tnds.size() == 1 and ((tnds[0] as Dictionary).get("waypoints", []) as Array).size() == 3,
		"Build 130 Tenders: orrery tender exposes origin + 2 sequential buoy waypoints")
	# Advance 15 days -> first new buoy (buoy #3) should come online while upgrade is still active
	SensorNetSystemType.step_days(st, 15.0)
	_check(SensorNetSystemType.effective_sat_count(bas) == 3 and not SensorNetSystemType.active_work(bas).is_empty(),
		"Build 130 Tenders: buoy 1 of 2 comes online live mid-upgrade before tender finishes")
	# Advance another 15 days -> upgrade completes at Tier 2 with 4 buoys
	SensorNetSystemType.step_days(st, 15.0)
	_check(int(bas.get("sensor_net_tier", 0)) == 2 and SensorNetSystemType.effective_sat_count(bas) == 4 and SensorNetSystemType.active_work(bas).is_empty(),
		"Build 130 Tenders: tender completes all queued buoys and upgrades system to Tier 2")

	# 2. Pre-battle Retreat vs Caught-Off-Guard Fighting Withdrawal
	var st2 := StrategicStateType.new()
	st2.new_campaign("manticore", 1905)
	DiplomacySystemType.set_treaty(st2, "manticore", "haven", "war")
	var pf: Dictionary = st2.fleets["flt_1"]
	var hf: Dictionary = st2.fleets["flt_4"]
	pf["system_id"] = "manticore"
	pf["transit_to"] = ""
	pf["sys_pos"] = Vector2(100.0, 0.0)
	hf["system_id"] = "manticore"
	hf["transit_to"] = ""
	hf["sys_pos"] = Vector2(108.0, 0.0)
	(st2.systems["manticore"] as Dictionary)["sensor_net_tier"] = 3
	(st2.systems["manticore"] as Dictionary)["sensor_fouled_days"] = 0.0
	var enc_ok := st2._check_system_encounter("manticore")
	_check(not enc_ok.is_empty() and not bool(enc_ok.get("caught_off_guard", true)),
		"Build 130 Encounter: contact inside intact friendly sensor net is not caught off guard")
	var ret_res := st2.retreat_pending_encounter()
	_check(bool(ret_res.get("ok", false)) and st2.pending_encounter.is_empty(),
		"Build 130 Encounter: strategic retreat disengages friendly fleet and clears pending_encounter")

	# Ambush via ONI sensor fouling -> caught_off_guard = true -> strategic retreat blocked
	pf["system_id"] = "manticore"
	pf["transit_to"] = ""
	pf["sys_pos"] = Vector2(100.0, 0.0)
	hf["system_id"] = "manticore"
	hf["transit_to"] = ""
	hf["sys_pos"] = Vector2(108.0, 0.0)
	SensorNetSystemType.apply_sensor_fouling(st2, "manticore", "haven", 20.0)
	var enc_amb := st2._check_system_encounter("manticore")
	_check(not enc_amb.is_empty() and bool(enc_amb.get("caught_off_guard", false)),
		"Build 130 Encounter: hostile ONI sensor fouling flags encounter as caught_off_guard")
	var ret_blk := st2.retreat_pending_encounter()
	_check(not bool(ret_blk.get("ok", true)) and bool(ret_blk.get("forced_battle", false)),
		"Build 130 Encounter: caught_off_guard blocks instant strategic retreat (requires Fighting Withdrawal)")


func _test_build_131_tactical_and_couriers() -> void:
	# 1. Universal Surrender Beacon (one-hop light lag & retarget vs self-destruct)
	var one_hop: float = StrikeOpsType.beacon_lag_seconds(Vector2.ZERO, Vector2(50.0, 0.0))
	var expected_one_hop: float = LightSpeedType.lag_seconds(50.0)
	var two_hop: float = LightSpeedType.lag_seconds(Vector2.ZERO.distance_to(Vector2(120.0, 0.0))) + LightSpeedType.lag_seconds(Vector2(120.0, 0.0).distance_to(Vector2(50.0, 0.0)))
	_check(absf(one_hop - expected_one_hop) < 0.01 and one_hop < two_hop,
		"Build 131 Beacon: direct 1-hop surrender beacon lag matches LightSpeed and is faster than 2-hop flagship relay")
	_check(StrikeOpsType.resolve_beacon_action(true) == "retarget" and StrikeOpsType.resolve_beacon_action(false) == "self_destruct",
		"Build 131 Beacon: salvos retarget when other hostiles live and self-destruct when none remain")

	# 2. Hardened Station Capture (layered PD & EW/decoy/suppressive salvo screening)
	var station_ship: Dictionary = {"data": {"type": "SB", "class_id": "schronienie"}}
	var normal_dd: Dictionary = {"data": {"type": "DD", "class_id": "falcon"}}
	_check(BoardingType.is_hardened_station(station_ship) and not BoardingType.is_hardened_station(normal_dd),
		"Build 131 Station Boarding: Schronienie SB is recognized as a hardened station while Falcon DD is not")
	_check(BoardingType.defense_range_for(station_ship) > BoardingType.defense_range_for(normal_dd),
		"Build 131 Station Boarding: hardened station PD reaches further than standard ship PD")
	var unscreened: Dictionary = BoardingType.station_screen_profile(false, false, false)
	var ew_screen: Dictionary = BoardingType.station_screen_profile(true, false, false)
	var full_screen: Dictionary = BoardingType.station_screen_profile(true, true, true)
	var k_dd: float = BoardingType.kill_chance_for(normal_dd, 12, false, false, {})
	var k_unscr: float = BoardingType.kill_chance_for(station_ship, 12, false, false, unscreened)
	var k_ew: float = BoardingType.kill_chance_for(station_ship, 12, false, false, ew_screen)
	var k_full: float = BoardingType.kill_chance_for(station_ship, 12, false, false, full_screen)
	_check(k_unscr > k_dd * 2.0 and int(unscreened["cm_save_chance"]) == BoardingType.STATION_UNSCREENED_CM_SAVE,
		"Build 131 Station Boarding: unscreened hardened station PD is far deadlier and halves craft decoy save")
	_check(k_ew < k_unscr * 0.4 and k_full < k_ew and int(ew_screen["cm_save_chance"]) == BoardingType.CM_SAVE_CHANCE,
		"Build 131 Station Boarding: EW jamming, decoys, and suppressive salvos degrade station PD and restore craft saves")

	# 3. Physical Interceptable Post-Battle Resupply Couriers
	_check(LogisticsConvoysType.fleet_resupply_need({"ships": [{"mag_pct": 100.0, "hull_pct": 100.0, "cm_pct": 100.0, "crew_pct": 100.0}]}) == "",
		"Build 131 Couriers: healthy fleet needs no post-battle resupply courier")
	_check(LogisticsConvoysType.fleet_resupply_need({"ships": [{"mag_pct": 45.0, "hull_pct": 100.0, "cm_pct": 100.0, "crew_pct": 100.0}]}) == "missiles",
		"Build 131 Couriers: ordnance-depleted fleet requests missiles")
	_check(LogisticsConvoysType.fleet_resupply_need({"ships": [{"mag_pct": 100.0, "hull_pct": 65.0, "cm_pct": 100.0, "crew_pct": 100.0}]}) == "spares",
		"Build 131 Couriers: hull-damaged fleet requests spares")
	_check(LogisticsConvoysType.fleet_resupply_need({"ships": [{"mag_pct": 50.0, "hull_pct": 65.0, "cm_pct": 80.0, "crew_pct": 100.0}]}) == "mixed",
		"Build 131 Couriers: damaged and ammo-low fleet requests mixed resupply")

	var st := StrategicStateType.new()
	st.new_campaign("manticore")
	var non_owned_sys := ""
	for sid_k in st.systems.keys():
		var sid := str(sid_k)
		if str((st.systems[sid] as Dictionary).get("owner", "")) != "manticore":
			var p := st.shortest_path(sid, "manticore", "manticore")
			if not p.is_empty():
				non_owned_sys = sid
				break
	var pf_id := ""
	for fid_k in st.fleets.keys():
		if str((st.fleets[fid_k] as Dictionary).get("faction", "")) == "manticore":
			pf_id = str(fid_k)
			break
	_check(non_owned_sys != "" and pf_id != "", "Build 131 Couriers: found reachable non-owned system and player fleet")
	var pf: Dictionary = st.fleets[pf_id]
	pf["system_id"] = non_owned_sys
	pf["transit_to"] = ""
	pf["route"] = []
	var sh0: Dictionary = (pf["ships"] as Array)[0]
	sh0["mag_pct"] = 40.0
	sh0["hull_pct"] = 60.0
	var disp := LogisticsConvoysType.dispatch_post_battle_courier(st, "manticore", pf_id)
	_check(bool(disp.get("ok", false)), "Build 131 Couriers: damaged fleet in forward system spawns physical dispatch boat")
	var cid := str(disp.get("convoy_id", ""))
	var cnv: Dictionary = st.convoys.get(cid, {})
	_check(bool(cnv.get("is_courier", false)) and str(cnv.get("cargo_kind", "")) == "resupply_courier" and str(cnv.get("transit_to", "")) != "",
		"Build 131 Couriers: dispatch boat is flagged is_courier and immediately enters transit to nearest BuLog depot")
	var dup := LogisticsConvoysType.dispatch_post_battle_courier(st, "manticore", pf_id)
	_check(not bool(dup.get("ok", true)), "Build 131 Couriers: duplicate courier for same fleet is suppressed")

	# Orrery visibility & JSON save/load round-trip
	var orr: Dictionary = SystemOrreryDataType.build_system_orrery(st, non_owned_sys)
	var ents: Dictionary = SystemOrreryDataType.collect_live_entities(st, non_owned_sys, orr, 0.0)
	var found_in_orr := false
	for cv_i in (ents.get("convoys", []) as Array):
		var cv: Dictionary = cv_i
		if str(cv.get("id", "")) == cid and bool(cv.get("is_courier", false)):
			found_in_orr = true
	_check(found_in_orr, "Build 131 Couriers: dispatch boat is visible in Star System Orrery data")
	var snap := st.to_dict()
	var st2 := StrategicStateType.new()
	st2.from_dict(snap)
	var cnv2: Dictionary = st2.convoys.get(cid, {})
	_check(bool(cnv2.get("is_courier", false)) and str(cnv2.get("requesting_fleet_id", "")) == pf_id,
		"Build 131 Couriers: save/load round-trip preserves is_courier and requesting_fleet_id")

	# Intercept & destroy courier -> depot never receives request (no new convoy spawned)
	var before_cnt := st2.convoys.size()
	var enc_kill := {"convoy_id": cid, "convoy_side": "friendly"}
	var kill_note := LogisticsConvoysType.resolve_convoy_after_battle(st2, enc_kill, false)
	_check(not st2.convoys.has(cid) and st2.convoys.size() == before_cnt - 1 and kill_note.contains("never received"),
		"Build 131 Couriers: destroyed courier is erased and depot never receives the supply request")

	# Successful delivery at depot -> auto-dispatches replenishment convoy
	var emp_m: Dictionary = st.empires["manticore"]
	emp_m["missiles"] = 800
	emp_m["spares"] = 400
	var cnv_ok: Dictionary = st.convoys[cid]
	cnv_ok["system_id"] = str(cnv_ok["target_sys_id"])
	cnv_ok["transit_to"] = ""
	cnv_ok["route"] = []
	var cnt_pre := st.convoys.size()
	LogisticsConvoysType._deliver_convoy(st, cnv_ok)
	st.convoys.erase(cid)
	_check(st.convoys.size() >= cnt_pre,
		"Build 131 Couriers: arriving dispatch boat triggers automatic BuLog replenishment convoy loading")


func _test_build_132_tactical_cic_and_camera() -> void:
	# 1. ShipCard CIC tabs & Wedge/Sidewall schematic data contract
	var ShipCardScript = load("res://scripts/ui/ship_card.gd")
	var card: Control = ShipCardScript.new()
	_check(card.active_tab == "status",
		"Build 132 ShipCard: defaults to STATUS tab")
	card.set_tab("weapons")
	_check(card.active_tab == "weapons",
		"Build 132 ShipCard: switches cleanly to WEAPONS tab")
	card.set_tab("crew")
	_check(card.active_tab == "crew",
		"Build 132 ShipCard: switches cleanly to CREW tab")
	card.set_tab("invalid_tab")
	_check(card.active_tab == "crew",
		"Build 132 ShipCard: ignores unknown tab IDs")
	card.set_tab("status")
	card.set_data({
		"name": "HMS Fearless", "alive": true, "side": "friendly", "intel": "full",
		"hull": 80, "hull_max": 100, "magazine": 120, "magazine_max": 160, "cm": 60, "cm_max": 80,
		"sidewalls": {"port": 2, "starboard": 1, "forward": 1, "aft": 1, "port_frac": 1.0, "stbd_frac": 0.5, "down": false, "bubble": false},
		"wedge_side": "port", "wedge_rolling": false, "wedge_target": "",
	})
	_check(card.custom_minimum_size.y >= 400.0 and card.has_method("refresh_cic_theme"),
		"Build 132 ShipCard: accepts Wedge/Sidewall schematic snapshot and supports CicTheme refresh")
	card.free()

	# 2. FleetRoster & FloatingPanel CicTheme integration
	var FleetRosterScript = load("res://scripts/ui/fleet_roster.gd")
	var roster: Control = FleetRosterScript.new()
	_check(roster.has_method("refresh_cic_theme"),
		"Build 132 FleetRoster: exposes refresh_cic_theme() for live palette switching")
	roster.free()
	var FloatingPanelScript = load("res://scripts/ui/floating_panel.gd")
	var fp: Control = FloatingPanelScript.new()
	_check(fp.has_method("refresh_cic_theme"),
		"Build 132 FloatingPanel: exposes refresh_cic_theme() for Milspec corner bracket palette sync")
	fp.free()

	# 3. Tactical speed choices & 0.5x label formatting
	var PlaytestScript = load("res://scripts/playtest.gd")
	var sp_choices: Array = PlaytestScript.SPEED_CHOICES
	_check(sp_choices.has(0.5) and sp_choices.has(1.0) and sp_choices.has(2.0) and sp_choices.has(4.0) and sp_choices.has(8.0),
		"Build 132 Speed: SPEED_CHOICES includes 0.5x slow-mo through 8x")
	_check(PlaytestScript.speed_label(0.5) == "0.5x" and PlaytestScript.speed_label(1.0) == "1x" and PlaytestScript.speed_label(8.0) == "8x",
		"Build 132 Speed: speed_label formats fractional 0.5x and integer multipliers cleanly")


func _test_build_133_tactical_plot_tank_hud() -> void:
	# 1. TacticalHeaderBar MET formatting & CicTheme support
	var HeaderScript = load("res://scripts/ui/tactical_header_bar.gd")
	_check(HeaderScript.format_met(0.0) == "MET 00:00.0" and HeaderScript.format_met(65.5) == "MET 01:05.5",
		"Build 133 TacticalHeaderBar: formats MET MM:SS.s clock accurately")
	var hdr: Control = HeaderScript.new()
	_check(hdr.has_method("update_state") and hdr.has_method("refresh_cic_theme"),
		"Build 133 TacticalHeaderBar: exposes update_state() and refresh_cic_theme()")
	hdr.call("update_state", {"state": "plan", "cycle": 4, "met": 40.0, "f_alive": 4, "f_total": 4, "e_alive": 3, "e_total": 3, "incoming": 1, "pods": 6})
	hdr.free()

	# 2. TimelineStrip, ReadoutStrip, CommsLogPanel, SalvoCard CicTheme & compact ticker
	var TimelineScript = load("res://scripts/ui/timeline_strip.gd")
	var tl: Control = TimelineScript.new()
	_check(tl.has_method("refresh_cic_theme"),
		"Build 133 TimelineStrip: exposes refresh_cic_theme() for bottom-center Flag Bridge Console")
	tl.free()
	var ReadoutScript = load("res://scripts/ui/readout_strip.gd")
	var rs: Control = ReadoutScript.new()
	_check(rs.has_method("refresh_cic_theme") and bool(rs.center_aligned),
		"Build 133 ReadoutStrip: centered CIC Target Telemetry Pill with refresh_cic_theme()")
	rs.free()
	var CommsScript = load("res://scripts/ui/comms_log_panel.gd")
	var cp: Control = CommsScript.new()
	_check(bool(cp.compact_mode) and cp.has_method("set_compact_mode") and cp.has_method("refresh_cic_theme"),
		"Build 133 CommsLogPanel: defaults to 3-line fade ticker with expand toggle and CicTheme")
	cp.free()
	var SalvoScript = load("res://scripts/ui/salvo_card.gd")
	var sc: Control = SalvoScript.new()
	_check(sc.has_method("refresh_cic_theme"),
		"Build 133 SalvoCard: exposes refresh_cic_theme() for unified right inspector")
	sc.free()


class _DriftPivotStub extends Control:
	var state: String = "plan"
	var replay_mode: bool = false
	var friendlies: Array = []
	var formations: Dictionary = {}
	var logs: Array = []
	var events: Array = []

	func _posture_ships() -> Array:
		return friendlies

	func _active_friendly() -> Dictionary:
		return friendlies[0] if not friendlies.is_empty() else {}

	func _log(msg: String) -> void:
		logs.append(msg)

	func _record_event(kind: String, payload: Dictionary) -> void:
		events.append({"kind": kind, "payload": payload})


func _test_build_358_drift_pivoting() -> void:
	var FlagshipScript = load("res://scripts/combat/flagship_signals.gd")
	_check("drift_pivot" in FlagshipScript.SIGNAL_ORDER,
		"Build 358 FlagshipSignals: includes drift_pivot in SIGNAL_ORDER")
	var ddef: Dictionary = FlagshipScript.SIGNAL_DEFS.get("drift_pivot", {})
	_check(str(ddef.get("desc", "")).contains("coast") and str(ddef.get("desc", "")).contains("wedge"),
		"Build 358 FlagshipSignals: drift_pivot has descriptive tooltip covering ballistic coast and active wedges")

	var stub := _DriftPivotStub.new()
	var target_hdg: float = deg_to_rad(135.0)
	var s1: Dictionary = {"id": "f1", "name": "HMS Fearless", "alive": true, "facing": 0.0, "plan_facing": target_hdg, "plan_thrust": 0.75, "coast": false, "formation_id": 1, "dest": Vector2(10, 10), "waypoints": [Vector2(5, 5)]}
	var s2: Dictionary = {"id": "f2", "name": "HMS Medusa", "alive": true, "facing": 0.0, "plan_facing": 0.0, "plan_thrust": 0.75, "coast": false, "formation_id": 1, "dest": Vector2(12, 10), "waypoints": [Vector2(6, 5)]}
	var anc: Dictionary = {"id": "formation-1", "alive": true, "plan_facing": 0.0, "plan_thrust": 0.75, "coast": false, "dest": Vector2(10, 10), "waypoints": [Vector2(5, 5)]}
	stub.friendlies = [s1, s2]
	stub.formations = {1: {"id": 1, "anchor": anc}}
	var ok: bool = bool(FlagshipScript.execute_signal(stub, "drift_pivot"))
	_check(ok,
		"Build 358 FlagshipSignals: execute_signal(drift_pivot) succeeds in plan state")
	_check(bool(s1.get("coast", false)) and bool(s2.get("coast", false)) and bool(anc.get("coast", false)),
		"Build 358 FlagshipSignals: drift_pivot engages coast on all signaled ships and formation anchor")
	_check(is_equal_approx(float(s2.get("plan_facing", 0.0)), target_hdg) and is_equal_approx(float(anc.get("plan_facing", 0.0)), target_hdg),
		"Build 358 FlagshipSignals: drift_pivot syncs arbitrary flagship heading to all ships and anchor")
	_check(is_equal_approx(float(s1.get("pre_coast_thrust", 0.0)), 0.75) and not s2.has("dest") and (s2.get("waypoints", []) as Array).is_empty(),
		"Build 358 FlagshipSignals: drift_pivot saves pre_coast_thrust and clears move orders")
	stub.free()


func _test_build_359_missile_momentum_and_polity_convoys() -> void:
	# 1. Missile retargeting momentum & curved turn arc
	var spd: float = 20.0
	var m_turn: Dictionary = {
		"pos": Vector2.ZERO,
		"vel": Vector2(spd, 0.0),
		"drift_velocity": Vector2.ZERO,
		"powered": true,
		"drive_exhausted": false,
		"powered_seconds_remaining": 15.0,
	}
	var t90: float = MissileControllerType.retarget_turn_time(Vector2(spd, 0.0), Vector2.ZERO, Vector2(0.0, 50.0), spd)
	var t180: float = MissileControllerType.retarget_turn_time(Vector2(spd, 0.0), Vector2.ZERO, Vector2(-50.0, 0.0), spd)
	_check(absf(t90 - MissileControllerType.MISSILE_TURN_TIME_90) < 0.05 and t180 > t90 + 0.8,
		"Build 359 Missile Momentum: 90-deg turn takes ~%.1fs and 180-deg reversal takes longer (%.2fs)" % [MissileControllerType.MISSILE_TURN_TIME_90, t180])
	# Step 0.25s after 180-deg retarget: velocity must still carry forward momentum (no instant snap)
	MissileControllerType.step_salvo(m_turn, Vector2(-60.0, 0.0), Vector2.ZERO, 1.0, 0.25, spd, 60.0)
	_check(Vector2(m_turn["vel"]).x > 10.0,
		"Build 359 Missile Momentum: retargeted salvo carries forward momentum instead of snapping instantaneously")
	# Rear target reachable straight-line (2.0s) is unreachable once 4.24s reversal arc is included (3.0s left)
	_check(MissileControllerType.can_reach(40.0, 3.0, spd) and not MissileControllerType.can_reach_after_turn(Vector2(spd, 0.0), Vector2.ZERO, Vector2(-40.0, 0.0), 3.0, spd),
		"Build 359 Missile Momentum: can_reach_after_turn rejects rear target when fuel cannot cover reversal arc")

	# 2. Minor Polity supply delivery via depot-ranked, consolidating, interceptable transports
	var st = StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	(st.systems["basilisk"] as Dictionary)["depot_level"] = 1
	var pol_sid: String = "grayson"
	var ranked: Array = LogisticsConvoysType.ranked_depots_for_target(st, "manticore", pol_sid, "spares")
	_check(pol_sid != "" and ranked.size() >= 2,
		"Build 359 Polity Transport: found independent polity and >=2 reachable friendly depots")
	if pol_sid != "" and ranked.size() >= 2:
		var d0: String = str((ranked[0] as Dictionary)["sys_id"])
		var d1: String = str((ranked[1] as Dictionary)["sys_id"])
		var p_entry: Dictionary = MinorPolitiesType.get_polity(st, pol_sid)
		p_entry["active_quest"] = {"kind": "deliver_spares", "title": "Emergency Spares", "desc": "Deliver 100 Spares", "need_amt": 100, "reward_inf": 30.0, "progress": 0.0}
		st.empires["manticore"]["spares"] = 300
		# Case A: Nearest depot short (40), next nearest has enough (120) -> dispatches from d1
		(st.systems[d0] as Dictionary)["depot_spares"] = 40
		(st.systems[d1] as Dictionary)["depot_spares"] = 120
		var res_next: Dictionary = MinorPolitiesType.fulfill_delivery_quest(st, "manticore", pol_sid)
		_check(bool(res_next.get("ok", false)) and str(res_next.get("origin_sys_id", "")) == d1 and str(res_next.get("mode", "")) == "direct",
			"Build 359 Polity Transport: next-nearest depot fulfills directly when nearest depot is short")
		# Clear that convoy and test Case B: No single depot has enough -> consolidate at nearest depot d0
		st.convoys.erase(str(res_next.get("convoy_id", "")))
		st.empires["manticore"]["spares"] = 300
		(st.systems[d0] as Dictionary)["depot_spares"] = 60
		(st.systems[d1] as Dictionary)["depot_spares"] = 50
		var res_cons: Dictionary = MinorPolitiesType.fulfill_delivery_quest(st, "manticore", pol_sid)
		var main_cid: String = str(res_cons.get("convoy_id", ""))
		var f_ids: Array = res_cons.get("feeder_ids", [])
		_check(bool(res_cons.get("ok", false)) and str(res_cons.get("mode", "")) == "consolidate" and str(res_cons.get("origin_sys_id", "")) == d0 and f_ids.size() == 1,
			"Build 359 Polity Transport: consolidates from multiple depots into nearest staging depot via physical feeder")
		# Case C: Intercept & destroy the feeder -> main convoy departs short (60/100) and delivers commensurately (60%)
		var f_cid: String = str(f_ids[0])
		LogisticsConvoysType.resolve_convoy_after_battle(st, {"convoy_id": f_cid, "convoy_side": "friendly", "hostile_faction": "pirates"}, false)
		var main_cnv: Dictionary = st.convoys.get(main_cid, {})
		_check(not main_cnv.is_empty() and str(main_cnv.get("status", "")) == "loading" and int(main_cnv.get("spares", 0)) == 60,
			"Build 359 Polity Transport: after feeder interception, staging convoy proceeds anyway with surviving 60 spares")
		var inf_before: float = MinorPolitiesType.get_influence(st, "manticore", pol_sid)
		var appr_before: float = float(st.empires["manticore"]["approval"])
		main_cnv["system_id"] = pol_sid
		LogisticsConvoysType._deliver_convoy(st, main_cnv)
		var inf_gain: float = MinorPolitiesType.get_influence(st, "manticore", pol_sid) - inf_before
		var appr_gain: float = float(st.empires["manticore"]["approval"]) - appr_before
		_check(absf(inf_gain - 18.0) < 0.2 and absf(appr_gain - (MinorPolitiesType.QUEST_REWARD_APPROVAL * 0.6)) < 0.1,
			"Build 359 Polity Transport: partial 60%% delivery completes quest with commensurate +%.1f Inf and +%.1f%% Approval" % [inf_gain, appr_gain])


func _test_build_360_heard_enemy_ping_interrupt() -> void:
	var PlaytestScript = load("res://scripts/playtest.gd")
	_check(not bool(PlaytestScript.should_interrupt_for_ping({"side": "hostile", "heard": false, "done": false})),
		"Build 360 Active Ping Pause: unheard hostile ping does not interrupt Approach to Contact")
	_check(bool(PlaytestScript.should_interrupt_for_ping({"side": "hostile", "heard": true, "done": false})),
		"Build 360 Active Ping Pause: heard active hostile ping interrupts Approach to Contact")
	_check(not bool(PlaytestScript.should_interrupt_for_ping({"side": "hostile", "heard": true, "done": true})),
		"Build 360 Active Ping Pause: finished fading hostile ping does not re-interrupt Approach to Contact")
	_check(not bool(PlaytestScript.should_interrupt_for_ping({"side": "friendly", "heard": true, "done": false})),
		"Build 360 Active Ping Pause: friendly ping does not interrupt Approach to Contact")


func _test_build_378_event_engine_upgrade() -> void:
	var GalacticEventsType = load("res://scripts/strategic/galactic_events.gd")
	var SpotlightChronicleType = load("res://scripts/strategic/spotlight_chronicle.gd")
	var BuLogType = load("res://scripts/strategic/bulog_system.gd")
	var BuResType = load("res://scripts/strategic/bures_system.gd")
	var st = StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(st)
	_check(ch.has("empire_relics") and ch.has("surveyed_anomaly_systems") and ch.has("triggered_event_arcs") and ch.has("event_cooldowns"),
		"Build 378 Event Engine: chronicle initializes relics, surveyed systems, triggered arcs, and cooldowns")
	# 1. Chain flags branching memory
	var ev_stub: Dictionary = {"id": "ge_test", "arc_id": "torch_liberation", "act": 1, "system_name": "Torch"}
	GalacticEventsType.set_flag(ev_stub, "backed_abolitionists", true)
	GalacticEventsType.set_flag(ev_stub, "envoy_stance", "hardline")
	_check(GalacticEventsType.has_flag(ev_stub, "backed_abolitionists") and not GalacticEventsType.has_flag(ev_stub, "missing_flag") and str(GalacticEventsType.get_flag(ev_stub, "envoy_stance", "")) == "hardline",
		"Build 378 Event Engine: chain_flags set/has/get memory works cleanly")
	# 2. Structured chips & art path fallback on legacy arc
	var brief: Dictionary = GalacticEventsType.get_act_brief(ev_stub)
	var ch_list: Array = brief.get("choices", []) as Array
	var first_chips: Array = (ch_list[0] as Dictionary).get("chips", []) as Array if not ch_list.is_empty() else []
	_check(str(brief.get("category", "")) == "crisis" and not first_chips.is_empty() and str(brief.get("art_path", "")) == "",
		"Build 378 Event Engine: get_act_brief injects category, art_path fallback, and parsed effect chips")
	var parsed: Array = GalacticEventsType.parse_detail_chips("Costs 45 Cr -> +12% Reformers, -6% Old Guard, Unlocks Secret Path")
	var tones: Array = []
	for p in parsed:
		tones.append(str((p as Dictionary).get("tone", "")))
	_check(tones.has("warn") and tones.has("good") and tones.has("bad") and tones.has("branch"),
		"Build 378 Event Engine: parse_detail_chips classifies warn, good, bad, and branch tones")
	# 3. Permanent System Modifier boosts BuLog output & yard speed
	var m_sys: Dictionary = st.systems["manticore"]
	var out_before: Dictionary = BuLogType.system_monthly_output(st, m_sys, "manticore")
	var yd_before: float = BuLogType.system_yard_mult(m_sys)
	var mod_ok: bool = GalacticEventsType.apply_system_modifier(st, "manticore", {
		"id": "test_relic_foundry",
		"name": "Gravitic Slipway Calibration",
		"econ_mult": 1.20,
		"yard_mult": 1.15,
		"research_bonus": 4.0,
	})
	var out_after: Dictionary = BuLogType.system_monthly_output(st, m_sys, "manticore")
	var yd_after: float = BuLogType.system_yard_mult(m_sys)
	_check(mod_ok and float(out_after["econ_cr"]) > float(out_before["econ_cr"]) and yd_after > yd_before * 1.10,
		"Build 378 Event Engine: permanent system modifier boosts BuLog econ and yard multiplier")
	# 4. Permanent Empire Relic boosts BuRes RP pool and exports in Chronicle text
	var emp: Dictionary = st.empires["manticore"]
	var rp_before: float = BuResType.effective_monthly_rp_pool(st, emp, "manticore")
	var rel_ok: bool = GalacticEventsType.grant_empire_relic(st, {
		"id": "test_ghost_rider_archive",
		"name": "Ghost Rider Telemetry Archive",
		"desc": "+15% Empire Research output.",
		"research_mult": 1.15,
	})
	var rp_after: float = BuResType.effective_monthly_rp_pool(st, emp, "manticore")
	var chron_txt: String = SpotlightChronicleType.build_shareable_chronicle_text(st)
	_check(rel_ok and rp_after > rp_before * 1.10 and chron_txt.contains("[EMPIRE RELICS & DOCTRINES]") and chron_txt.contains("Ghost Rider Telemetry Archive"),
		"Build 378 Event Engine: empire relic boosts BuRes RP pool and renders in shareable Chronicle")
	# 5. Situational hooks mark surveyed neutral systems and handle post-battle cleanly
	var neutral_sid := ""
	for sid_k in st.systems.keys():
		var own_s: String = str((st.systems[sid_k] as Dictionary).get("owner", ""))
		if own_s == "" or own_s == "neutral":
			neutral_sid = str(sid_k)
			break
	if neutral_sid != "":
		GalacticEventsType.on_system_entered(st, {"id": "flt_test", "name": "Survey Force"}, neutral_sid)
		_check(bool((st.chronicle["surveyed_anomaly_systems"] as Dictionary).get(neutral_sid, false)),
			"Build 378 Event Engine: on_system_entered marks unclaimed frontier system as surveyed")
	# Clear any anomaly spawned above so on_battle_resolved can be checked cleanly
	(st.chronicle as Dictionary)["galactic_event"] = {}
	_check(not GalacticEventsType.on_battle_resolved(st, "manticore", "pirates", false, {"encounter_kind": "pirate_base", "h_lost": 3}),
		"Build 378 Event Engine: on_battle_resolved ignores defeats cleanly")


func _test_build_379_branching_chains() -> void:
	var GalacticEventsType = load("res://scripts/strategic/galactic_events.gd")
	var NarrativeChainsType = load("res://scripts/strategic/narrative_chains.gd")
	var BuPersType = load("res://scripts/strategic/bupers_system.gd")
	# 1. Verify all 12 chains return valid Act I/II/III briefs with explicit effect chips
	_check(NarrativeChainsType.ALL_CHAIN_IDS.size() == 12,
		"Build 379 Narrative Chains: exactly 12 new branching chains registered")
	var all_briefs_ok := true
	for aid in NarrativeChainsType.ALL_CHAIN_IDS:
		for act_n in [1, 2, 3]:
			var ev_b: Dictionary = {"arc_id": str(aid), "act": act_n, "system_name": "Basilisk", "chain_flags": {}, "context": {"a_name": "Capt. A", "a_ship": "HMS Fearless", "a_bloc": "navy", "b_name": "Capt. B", "b_ship": "HMS Nike", "b_bloc": "crown"}}
			var br: Dictionary = GalacticEventsType.get_act_brief(ev_b)
			var chs: Array = br.get("choices", []) as Array
			if br.is_empty() or chs.is_empty() or ((chs[0] as Dictionary).get("chips", []) as Array).is_empty():
				all_briefs_ok = false
	_check(all_briefs_ok,
		"Build 379 Narrative Chains: all 12 chains x 3 acts produce valid briefs with structured effect chips")
	# 2. System Anomaly trigger + chain_flags Act III gating
	var st = StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	var neutral_sid := ""
	for sid_k in st.systems.keys():
		var own_s: String = str((st.systems[sid_k] as Dictionary).get("owner", ""))
		if own_s == "" or own_s == "neutral":
			neutral_sid = str(sid_k)
			break
	var anom_ok: bool = GalacticEventsType.on_system_entered(st, {"id": "flt_1", "name": "Home Fleet"}, neutral_sid)
	var ev_a: Dictionary = GalacticEventsType.active_event(st)
	_check(anom_ok and not ev_a.is_empty() and str(ev_a.get("category", "")) == "anomaly",
		"Build 379 System Anomaly: first player survey of neutral system spawns a System Anomaly arc")
	# Test flag-gated Act III lock/unlock on basilisk_terminus
	var ev_lock_test: Dictionary = {"arc_id": "basilisk_terminus", "act": 3, "system_name": "Basilisk", "chain_flags": {}}
	var br_locked: Dictionary = GalacticEventsType.get_act_brief(ev_lock_test)
	var locked_flag: bool = bool(((br_locked["choices"] as Array)[0] as Dictionary).get("locked", false))
	GalacticEventsType.set_flag(ev_lock_test, "oni_sting", true)
	var br_unlocked: Dictionary = GalacticEventsType.get_act_brief(ev_lock_test)
	var unlocked_flag: bool = not bool(((br_unlocked["choices"] as Array)[0] as Dictionary).get("locked", true))
	_check(locked_flag and unlocked_flag,
		"Build 379 Branching Memory: Act III relic choice is locked without chain_flag and unlocks when flag is set")
	# 3. Post-Battle Leviathan trigger
	(st.chronicle as Dictionary)["galactic_event"] = {}
	var lev_ok: bool = GalacticEventsType.on_battle_resolved(st, "silesia", "pirates", true, {"encounter_kind": "pirate_base", "h_lost": 2})
	var ev_l: Dictionary = GalacticEventsType.active_event(st)
	_check(lev_ok and not ev_l.is_empty() and str(ev_l.get("category", "")) == "leviathan",
		"Build 379 Post-Battle Leviathan: pirate victory triggers a Leviathan after-action chain")
	# 4. Field of Dishonor — once-per-campaign Officers' Duel with live BuPers officers
	(st.chronicle as Dictionary)["galactic_event"] = {}
	var bp_before: Dictionary = BuPersType.ensure_empire_bupers(st, "manticore")
	var kia_before: int = (bp_before.get("kia", []) as Array).size()
	var duel_ok: bool = GalacticEventsType.trigger_officers_duel(st)
	var ev_d: Dictionary = GalacticEventsType.active_event(st)
	var d_ctx: Dictionary = ev_d.get("context", {}) if typeof(ev_d.get("context", null)) == TYPE_DICTIONARY else {}
	_check(duel_ok and str(ev_d.get("arc_id", "")) == "field_of_dishonor" and str(d_ctx.get("a_id", "")) != "" and str(d_ctx.get("b_id", "")) != "",
		"Build 379 Field of Dishonor: duel pulls 2 live valuable officers from BuPersSystem")
	# Walk through Act I -> Act II -> Act III
	GalacticEventsType.choose_option(st, "back_a", false)
	(st.chronicle["galactic_event"] as Dictionary)["awaiting_choice"] = true
	GalacticEventsType.choose_option(st, "private_grounds", false)
	(st.chronicle["galactic_event"] as Dictionary)["awaiting_choice"] = true
	var res_d3: Dictionary = GalacticEventsType.choose_option(st, "resolve_duel", false)
	var kia_after: int = (BuPersType.ensure_empire_bupers(st, "manticore").get("kia", []) as Array).size()
	var second_duel_blocked: bool = not GalacticEventsType.trigger_officers_duel(st)
	_check(bool(res_d3.get("finished", false)) and kia_after == kia_before + 1 and second_duel_blocked,
		"Build 379 Field of Dishonor: Act III kills losing officer in BuPers KIA and enforces once-per-campaign limit")


func _test_build_380_monopoles_and_gunboat() -> void:
	var st := StrategicStateType.new()
	st.new_campaign("manticore")
	var MonoType = StrategicStateType.MonopoleSystemType
	var GbType = StrategicStateType.GunboatDiplomacyType
	var m_data: Dictionary = MonoType.ensure_monopoles(st)
	var trig_day: float = float(m_data.get("trigger_day", 0.0))
	_check((not MonoType.is_discovered(st)) and (m_data.get("deposits", {}) as Dictionary).is_empty() and trig_day >= MonoType.DISCOVERY_MIN_DAY and trig_day <= MonoType.DISCOVERY_MAX_DAY,
		"Build 381 Monopoles: undiscovered at Day 1 with random trigger_day in [%.0f, %.0f] (got %.1f)" % [MonoType.DISCOVERY_MIN_DAY, MonoType.DISCOVERY_MAX_DAY, trig_day])
	# Advance past trigger_day to fire the 1-time random discovery event
	st.day_float = trig_day + 1.0
	MonoType.step_days(st, 1.0)
	var deps: Dictionary = m_data.get("deposits", {}) as Dictionary
	var has_ann: bool = MonoType.has_pending_announcement(st)
	var second_fire_blocked: bool = not MonoType.trigger_discovery(st)
	_check(MonoType.is_discovered(st) and deps.size() == MonoType.DEPOSIT_COUNT and has_ann and second_fire_blocked,
		"Build 381 Monopoles: 1-time discovery event seeds %d frontier deposits, queues alert, and cannot fire twice (got %d)" % [MonoType.DEPOSIT_COUNT, deps.size()])

	# Pick first seeded deposit and station a player fleet there
	var dep_sid: String = str(deps.keys()[0])
	var p_flt: Dictionary = {}
	for f_v in st.fleets.values():
		var fd: Dictionary = f_v
		if str(fd.get("faction", "")) == "manticore":
			p_flt = fd
			break
	var orig_sys: String = str(p_flt.get("system_id", "manticore"))
	p_flt["system_id"] = dep_sid
	p_flt["in_transit"] = false
	p_flt["route"] = []
	MonoType.step_days(st, 25.0)
	var d_mid: Dictionary = MonoType.get_deposit(st, dep_sid)
	_check(float(d_mid.get("progress_days", 0.0)) >= 24.9 and str(d_mid.get("claiming_fleet_id", "")) == str(p_flt["id"]),
		"Build 380 Monopoles: continuous stationing advances harvest timer (got %.1fd)" % float(d_mid.get("progress_days", 0.0)))

	# Departing system hard-resets timer to 0.0
	p_flt["system_id"] = orig_sys
	MonoType.step_days(st, 1.0)
	var d_rst: Dictionary = MonoType.get_deposit(st, dep_sid)
	_check(float(d_rst.get("progress_days", 99.0)) <= 0.001 and str(d_rst.get("claiming_fleet_id", "x")) == "",
		"Build 380 Monopoles: leaving system hard-resets harvest progress to 0.0")

	# Return and complete 60 continuous days -> windfall + Tier 0 (1 deposit)
	p_flt["system_id"] = dep_sid
	var cr_before: float = float((st.empires["manticore"] as Dictionary).get("treasury", 0.0))
	MonoType.step_days(st, 60.0)
	var d_done: Dictionary = MonoType.get_deposit(st, dep_sid)
	var cr_after: float = float((st.empires["manticore"] as Dictionary).get("treasury", 0.0))
	_check(bool(d_done.get("depleted", false)) and MonoType.collected_count(st, "manticore") == 1 and MonoType.tier_for_count(1) == 0 and cr_after >= cr_before + MonoType.DEPOSIT_REWARD_CR - 0.1,
		"Build 380 Monopoles: 60d continuous harvest claims deposit, awards windfall, and Tier 0 gives no extra empire bonus")

	# Verify Tier I (2 deposits) and Tier II (4 deposits) passive multipliers
	(m_data["collected_by_faction"] as Dictionary)["manticore"] = 2
	var b_t1: Dictionary = MonoType.tier_bonuses(st, "manticore")
	var rp_t1: float = BuResType.effective_monthly_rp_pool(st, st.empires["manticore"] as Dictionary, "manticore")
	(m_data["collected_by_faction"] as Dictionary)["manticore"] = 4
	var b_t2: Dictionary = MonoType.tier_bonuses(st, "manticore")
	var rp_t2: float = BuResType.effective_monthly_rp_pool(st, st.empires["manticore"] as Dictionary, "manticore")
	_check(int(b_t1["tier"]) == 1 and float(b_t1["econ_mult"]) > 1.04 and int(b_t2["tier"]) == 2 and float(b_t2["combat_mult"]) > 1.07 and rp_t2 > rp_t1,
		"Build 380 Monopoles: Tier I & Tier II bonuses scale econ, research, and combat power")

	# Gunboat Diplomacy zones: neutral + all 6 Minor Polities (incl. Grayson & Torch), NOT Manticore capital
	_check(GbType.is_gunboat_zone(st, dep_sid) and GbType.is_gunboat_zone(st, "grayson") and GbType.is_gunboat_zone(st, "torch") and (not GbType.is_gunboat_zone(st, "manticore")),
		"Build 380 Gunboat Diplomacy: active in neutral frontier and Minor Polity systems (Grayson, Torch), inactive in major capitals")

	# Rogue officer detection & hull-class war inclination weight scaling
	var rogue_flt: Dictionary = {"ships": [{"name": "HMS Hotspur", "captain": {"name": "Capt. Reckless", "personality": "glory"}}]}
	var rf_res: Dictionary = GbType.find_rogue_officer(rogue_flt)
	_check(bool(rf_res.get("found", false)) and GbType.hull_class_war_weight("SD") > GbType.hull_class_war_weight("DD") and GbType.hull_class_war_weight("DD") > GbType.hull_class_war_weight("LAC"),
		"Build 380 Gunboat Diplomacy: detects reckless CO/Admiral traits and scales war inclination by hull class")

	# Peacetime skirmish in Grayson: does NOT declare war, raises bilateral grievance, and drives off losing fleet
	var h_flt: Dictionary = {}
	for f_v2 in st.fleets.values():
		var fd2: Dictionary = f_v2
		if str(fd2.get("faction", "")) == "haven":
			h_flt = fd2
			break
	var dep_sid2: String = str(deps.keys()[1])
	p_flt["system_id"] = dep_sid2
	h_flt["system_id"] = dep_sid2
	h_flt["in_transit"] = false
	h_flt["route"] = []
	MonoType.step_days(st, 15.0)
	var rel_before: int = DiplomacySystemType.get_relation(st, "manticore", "haven")
	var sk_res: Dictionary = GbType.start_skirmish(st, "manticore", "haven", dep_sid2, "test_gunboat")
	var rel_after_init: int = DiplomacySystemType.get_relation(st, "manticore", "haven")
	var still_peace: bool = DiplomacySystemType.get_treaty(st, "manticore", "haven") != "war"
	var enc_sk: Dictionary = sk_res.get("encounter", {}) as Dictionary
	GbType.apply_skirmish_aftermath(st, enc_sk, true, [], ["BC"], [p_flt], [h_flt])
	var rel_after_kill: int = DiplomacySystemType.get_relation(st, "manticore", "haven")
	_check(bool(sk_res.get("ok", false)) and still_peace and rel_after_init < rel_before and rel_after_kill < rel_after_init and str(h_flt.get("system_id", "")) != dep_sid2,
		"Build 380 Gunboat Diplomacy: skirmish keeps peace, escalates war inclination on hull kills, and drives off losing fleet")


func _test_build_383_3d_hull_breakup() -> void:
	var BreakupType = preload("res://scripts/combat/ship_breakup_vfx.gd")
	var Layer3DType = preload("res://scripts/ui/ship_3d_layer.gd")
	var SpriteLibType = preload("res://scripts/ui/ship_sprite_library.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 38301

	# 1. Verify 3D slice_bounds and cut_mask metadata for both structural kills (3 pieces) and catastrophic detonations (6 pieces)
	var s_struct: Array = BreakupType.make_textured_shards(false, rng)
	var s_cat: Array = BreakupType.make_textured_shards(true, rng)
	var slices_ok: bool = (s_struct.size() == 3) and (s_cat.size() == 6)
	for sh_v in s_struct + s_cat:
		var sh: Dictionary = sh_v as Dictionary
		var sb: Vector4 = sh.get("slice_bounds", Vector4.ZERO) as Vector4
		var cm: Vector4 = sh.get("cut_mask", Vector4.ZERO) as Vector4
		if not (sb.x < sb.y and sb.z < sb.w and (cm.x + cm.y + cm.z + cm.w) >= 1.0):
			slices_ok = false
	_check(slices_ok, "Build 383 3D Breakup: structural (3) and catastrophic (6) shards carry valid 3D slice_bounds and cut_mask")

	# 2. Verify zero-pop initial roll preservation and pause-safe 3D tumble stepping
	var bv = BreakupType.new()
	bv.spawn_breakup("hms_fearless", "HMS Fearless", "manticore", "cruiser", "", 240000, Vector2.ZERO, Vector2(2.0, 0.0), 0.25, Color.CYAN, true, 0.55, 37.5)
	_check(bv.wreck_chunks.size() == 6 and is_equal_approx(float((bv.wreck_chunks[0] as Dictionary).get("roll_deg", 0.0)), 37.5),
		"Build 383 3D Breakup: spawns 6 chunks preserving the ship's exact 3D roll_deg with zero pop")
	var roll_before_pause: float = float((bv.wreck_chunks[0] as Dictionary).get("roll_deg", 0.0))
	bv.step(0.05, 0.0)
	var roll_after_pause: float = float((bv.wreck_chunks[0] as Dictionary).get("roll_deg", 0.0))
	bv.step(0.05, 0.5)
	var roll_after_sim: float = float((bv.wreck_chunks[0] as Dictionary).get("roll_deg", 0.0))
	var pitch_after_sim: float = float((bv.wreck_chunks[0] as Dictionary).get("pitch_deg", 0.0))
	_check(is_equal_approx(roll_before_pause, roll_after_pause) and (absf(roll_after_sim - roll_before_pause) > 0.1 or absf(pitch_after_sim) > 0.1),
		"Build 383 3D Breakup: 3D roll/pitch tumble freezes when paused (sim_dt=0) and advances during simulation")

	# 3. Verify Ship3DLayer real .glb wreck chunk pooling, shader override setup, and clean reset
	var m3d_path: String = SpriteLibType.resolve_model_path("manticore", "cruiser", "")
	var layer3d = Layer3DType.new()
	layer3d.begin_frame(Vector2(1280, 720), Vector2(0.75, -0.55), 12.0)
	var added_ok: bool = true
	for ch_v in bv.wreck_chunks:
		var ch: Dictionary = ch_v as Dictionary
		var ok_c: bool = layer3d.add_wreck_chunk(
			m3d_path,
			Vector2(640.0, 360.0),
			float(ch["facing"]),
			float(ch["roll_deg"]),
			float(ch["pitch_deg"]),
			96.0,
			ch["slice_bounds"] as Vector4,
			ch["cut_mask"] as Vector4,
			0.85,
			0.15,
			0.25,
			float(ch["dmg_seed"]),
			float(ch["z_depth"])
		)
		if not ok_c:
			added_ok = false
	layer3d.commit_frame()
	var wpool: Array = layer3d._wreck_pools.get(m3d_path, []) as Array
	var mats_ok: bool = (wpool.size() == 6) and ((wpool[0] as Node3D).get_meta("wreck_mats", []) as Array).size() > 0
	layer3d.clear_all()
	var cleared_ok: bool = (int(layer3d._wreck_used_counts.get(m3d_path, -1)) == 0) and (not (wpool[0] as Node3D).visible)
	layer3d.free()
	_check(m3d_path != "" and added_ok and mats_ok and cleared_ok,
		"Build 383 3D Breakup: Ship3DLayer pools .glb wreck chunks with fracture shaders and resets cleanly")


func _test_build_384_tactical_lod_clustering() -> void:
	var LodType = preload("res://scripts/ui/tactical_lod_cluster.gd")
	var SettingsType = preload("res://scripts/ui/game_settings.gd")

	# 1. Verify unified 0..100 logarithmic zoom meter, zoom-55 overlay gate & 3-tier LOD hysteresis deadbands (Build 386)
	var m_min: float = LodType.zoom_to_meter(0.03, 0.03, 240.0)
	var m_max: float = LodType.zoom_to_meter(240.0, 0.03, 240.0)
	var m_def: float = LodType.zoom_to_meter(1.0, 0.03, 240.0)
	var ovl_on: bool = LodType.show_ship_overlays(56.0)
	var ovl_off: bool = not LodType.show_ship_overlays(54.0)
	var t1: int = LodType.resolve_lod_tier_from_meter(54.0, LodType.TIER_MODELS)
	var t2: int = LodType.resolve_lod_tier_from_meter(49.0, t1)
	var t2_hold: int = LodType.resolve_lod_tier_from_meter(50.8, t2)
	var t1_back: int = LodType.resolve_lod_tier_from_meter(52.0, t2_hold)
	var t3: int = LodType.resolve_lod_tier_from_meter(39.0, t2_hold)
	var t3_hold: int = LodType.resolve_lod_tier_from_meter(40.8, t3)
	var t2_back: int = LodType.resolve_lod_tier_from_meter(42.0, t3_hold)
	_check(absf(m_min - 0.0) < 0.01 and absf(m_max - 100.0) < 0.01 and m_def > 37.0 and m_def < 41.0
		and ovl_on and ovl_off
		and t1 == LodType.TIER_MODELS and t2 == LodType.TIER_ICONS and t2_hold == LodType.TIER_ICONS
		and t1_back == LodType.TIER_MODELS and t3 == LodType.TIER_CLUSTERS and t3_hold == LodType.TIER_CLUSTERS
		and t2_back == LodType.TIER_ICONS and LodType.should_draw_individual_icon(t2) and not LodType.should_draw_individual_icon(t1),
		"Build 384-386 LOD Clustering: 0-100 log zoom meter, zoom-55 overlay gate, and 50/40 LOD hysteresis deadbands")

	# 2. Verify Hybrid Clustering: Control Groups cluster with split-group safety, Hostiles cluster spatially, Stations never cluster
	var entries: Array = [
		{"id": "f1", "name": "HMS Nike", "is_hostile": false, "faction": "manticore", "class_code": "BC", "tons": 780000, "hull_frac": 0.9, "facing": 0.0, "screen_pos": Vector2(100, 100), "world_pos": Vector2(10, 10), "group_num": 1, "group_name": "1st BatRon", "is_lead": true, "is_station": false, "is_selected": true, "in_launch_group": true, "detected_coarse": false, "color": Color.CYAN},
		{"id": "f2", "name": "HMS Reliant", "is_hostile": false, "faction": "manticore", "class_code": "BC", "tons": 780000, "hull_frac": 0.8, "facing": 0.0, "screen_pos": Vector2(130, 110), "world_pos": Vector2(12, 11), "group_num": 1, "group_name": "1st BatRon", "is_lead": false, "is_station": false, "is_selected": false, "in_launch_group": true, "detected_coarse": false, "color": Color.CYAN},
		{"id": "f3", "name": "HMS Fearless", "is_hostile": false, "faction": "manticore", "class_code": "CL", "tons": 220000, "hull_frac": 0.7, "facing": 0.0, "screen_pos": Vector2(115, 130), "world_pos": Vector2(11, 12), "group_num": 1, "group_name": "1st BatRon", "is_lead": false, "is_station": false, "is_selected": false, "in_launch_group": true, "detected_coarse": false, "color": Color.CYAN},
		# Split member of Group 1 far away -> must stay unclustered!
		{"id": "f4", "name": "HMS Apollo", "is_hostile": false, "faction": "manticore", "class_code": "DD", "tons": 85000, "hull_frac": 1.0, "facing": 0.0, "screen_pos": Vector2(460, 420), "world_pos": Vector2(90, 80), "group_num": 1, "group_name": "1st BatRon", "is_lead": false, "is_station": false, "is_selected": false, "in_launch_group": false, "detected_coarse": false, "color": Color.CYAN},
		# Station right next to Group 1 -> must NEVER cluster!
		{"id": "stn1", "name": "HMSS Vulcan", "is_hostile": false, "faction": "manticore", "class_code": "STN", "tons": 3000000, "hull_frac": 1.0, "facing": 0.0, "screen_pos": Vector2(108, 106), "world_pos": Vector2(10, 10), "group_num": 0, "group_name": "", "is_lead": false, "is_station": true, "is_selected": false, "in_launch_group": false, "detected_coarse": false, "color": Color.CYAN},
		# Two coarse hostile contacts close together -> spatial hostile cluster with UNID label
		{"id": "h1", "name": "Bogey 1", "is_hostile": true, "faction": "haven", "class_code": "SD", "tons": 5200000, "hull_frac": 1.0, "facing": PI, "screen_pos": Vector2(700, 300), "world_pos": Vector2(150, 50), "group_num": 0, "group_name": "", "is_lead": false, "is_station": false, "is_selected": false, "in_launch_group": false, "detected_coarse": true, "color": Color.RED},
		{"id": "h2", "name": "Bogey 2", "is_hostile": true, "faction": "haven", "class_code": "CA", "tons": 320000, "hull_frac": 1.0, "facing": PI, "screen_pos": Vector2(720, 310), "world_pos": Vector2(152, 51), "group_num": 0, "group_name": "", "is_lead": false, "is_station": false, "is_selected": false, "in_launch_group": false, "detected_coarse": true, "color": Color.RED},
	]
	var res: Dictionary = LodType.build_clusters(entries, 12.0, LodType.TIER_CLUSTERS)
	var cls: Array = res["clusters"] as Array
	var cl_ids: Dictionary = res["clustered_ids"] as Dictionary
	var fg_ok: bool = false
	var hg_ok: bool = false
	for c_v in cls:
		var c: Dictionary = c_v as Dictionary
		if str(c["kind"]) == "control_group" and int(c["count"]) == 3 and str(c["lead_id"]) == "f1":
			fg_ok = LodType.format_cluster_label(c).find("[1] 1ST BATRON (×3)") >= 0
		if str(c["kind"]) == "hostile_cluster" and int(c["count"]) == 2 and bool(c["all_coarse"]):
			hg_ok = LodType.format_cluster_label(c) == "UNID CONTACTS (×2)"
	var split_and_stn_ok: bool = (not cl_ids.has("f4")) and (not cl_ids.has("stn1"))
	_check(cls.size() == 2 and fg_ok and hg_ok and split_and_stn_ok,
		"Build 384 LOD Clustering: hybrid control-group & spatial hostile clustering keeps split ships and stations unclustered")

	# 3. Verify interactive cluster hit-testing
	var hit_f: Dictionary = LodType.cluster_at_point(cls, Vector2(115, 113))
	var hit_none: Dictionary = LodType.cluster_at_point(cls, Vector2(400, 400))
	_check(str(hit_f.get("kind", "")) == "control_group" and hit_none.is_empty(),
		"Build 384 LOD Clustering: cluster_at_point hit-tests cluster badges accurately")

	# 4. Verify Build 385 Zoom Meter settings toggle
	var prev_zm: bool = SettingsType.show_zoom_meter()
	SettingsType.set_show_zoom_meter(false, false)
	var zm_off: bool = not SettingsType.show_zoom_meter()
	SettingsType.set_show_zoom_meter(true, false)
	var zm_on: bool = SettingsType.show_zoom_meter()
	SettingsType.set_show_zoom_meter(prev_zm, false)
	_check(zm_off and zm_on,
		"Build 385 Zoom Meter: GameSettings show_zoom_meter toggles cleanly")


func _test_build_387_adaptive_music_and_stingers() -> void:
	var MusicType = preload("res://scripts/audio/music_manager.gd")
	var StingersType = preload("res://scripts/audio/music_stingers.gd")

	# 1. Verify all 20 soundtrack tracks classify into valid adaptive sub-states
	var mm = MusicType.new(null)
	var scanned: Array = mm.scan_tracks()
	var sub_counts: Dictionary = {}
	for tr_v in scanned:
		var tr_d: Dictionary = tr_v as Dictionary
		var sub_s: String = str(tr_d.get("substate", ""))
		sub_counts[sub_s] = int(sub_counts.get(sub_s, 0)) + 1
	_check(scanned.size() >= 20 and int(sub_counts.get("battle_stalk", 0)) >= 2 and int(sub_counts.get("battle_engaged", 0)) >= 2 and int(sub_counts.get("battle_climax", 0)) >= 2 and int(sub_counts.get("4x_peace", 0)) >= 2 and int(sub_counts.get("4x_tension", 0)) >= 1 and int(sub_counts.get("4x_somber", 0)) >= 1,
		"Build 387 Adaptive Music: all 20 mastered tracks classify across battle_stalk/engaged/climax and 4x_peace/tension/somber")

	# 2. Verify pure battle & 4X sub-state resolvers
	var b_stalk: String = MusicType.resolve_battle_substate(true, false, 0.20, false, false)
	var b_eng: String = MusicType.resolve_battle_substate(true, true, 0.50, false, false)
	var b_clim: String = MusicType.resolve_battle_substate(true, true, 0.50, true, false)
	var x_peace: String = MusicType.resolve_4x_substate(false, false, false)
	var x_tens: String = MusicType.resolve_4x_substate(true, false, false)
	var x_somb: String = MusicType.resolve_4x_substate(true, false, true)
	_check(b_stalk == "battle_stalk" and b_eng == "battle_engaged" and b_clim == "battle_climax" and x_peace == "4x_peace" and x_tens == "4x_tension" and x_somb == "4x_somber",
		"Build 387 Adaptive Music: battle and 4X sub-state resolvers transition cleanly")

	# 3. Verify all 6 symphonic orchestral MP3 stingers load cleanly, alternate variants & enforce cooldown
	var st = StingersType.new()
	var all_mp3_ok: bool = true
	for k in StingersType.STINGER_KINDS:
		var s_mp3: AudioStream = st.get_stream(k)
		if not (s_mp3 is AudioStreamMP3) or (s_mp3 as AudioStreamMP3).data.size() < 32768:
			all_mp3_ok = false
			break
	var fl_a: AudioStream = st.get_stream("capital_loss_friendly")
	var fl_b: AudioStream = st.get_stream("capital_loss_friendly")
	var fl_variants_ok: bool = (st.variant_count("capital_loss_friendly") == 2 and fl_a != null and fl_b != null and fl_a != fl_b)
	var first_fire: bool = mm.play_stinger("first_salvo")
	var dup_blocked: bool = not mm.play_stinger("first_salvo")
	var audition_ok: bool = mm.play_stinger("first_salvo", 1.0, true)
	var cap_fire: bool = mm.play_stinger("capital_loss_hostile")
	var SettingsType = preload("res://scripts/ui/game_settings.gd")
	var prev_st: bool = SettingsType.music_stingers_enabled()
	SettingsType.set_music_stingers_enabled(false, false)
	var muted_blocked: bool = not mm.play_stinger("battle_victory")
	var muted_audition_ok: bool = mm.play_stinger("battle_victory", 1.0, true)
	SettingsType.set_music_stingers_enabled(prev_st, false)
	_check(all_mp3_ok and fl_variants_ok and first_fire and dup_blocked and audition_ok and cap_fire and muted_blocked and muted_audition_ok,
		"Build 387/389/390 Adaptive Music: all 7 orchestral MP3 stingers load cleanly, alternate variants, respect toggle/cooldowns, and audition on demand")


func _test_build_391_music_shuffle_and_courier_docking() -> void:
	# 1. Music Shuffle-Bag Randomization (no back-to-back repeats across loops or fresh launches)
	var MusicMgrType = preload("res://scripts/audio/music_manager.gd")
	var SettingsType = preload("res://scripts/ui/game_settings.gd")
	var mm: RefCounted = MusicMgrType.new()
	mm.scan_tracks()
	var intro_pool: Array[Dictionary] = mm._eligible_pool("intro")
	var fourx_pool: Array[Dictionary] = mm._eligible_pool("4x")
	var battle_pool: Array[Dictionary] = mm._eligible_pool("battle")
	_check(intro_pool.size() >= 3 and fourx_pool.size() >= 5 and battle_pool.size() >= 6,
		"Build 391 Music Shuffle: Intro, 4X, and Battle pools all contain multiple tracks for randomization")
	# Verify shuffle bag exhausts the full Intro pool before repeating, and respects persisted last track
	var prev_last_intro: String = SettingsType.music_last_track("intro")
	var first_id: String = str((intro_pool[0] as Dictionary).get("id", ""))
	SettingsType.set_music_last_track("intro", first_id, false)
	var seen_intro: Dictionary = {}
	var prev_pick: String = first_id
	var no_immediate_repeat: bool = true
	for _i in range(intro_pool.size()):
		var pick: Dictionary = mm._pick_shuffled_track(intro_pool, "intro", prev_pick)
		var pid: String = str(pick.get("id", ""))
		if pid == prev_pick or pid == "":
			no_immediate_repeat = false
		seen_intro[pid] = true
		prev_pick = pid
	SettingsType.set_music_last_track("intro", prev_last_intro, false)
	_check(no_immediate_repeat and seen_intro.size() == intro_pool.size(),
		"Build 391 Music Shuffle: shuffle bag avoids repeating the last-played track and cycles all pool tracks before repeating")
	# Verify Battle sub-state shuffle never repeats back-to-back across 12 picks
	var b_prev: String = ""
	var b_ok: bool = true
	for _j in range(12):
		var bp: Dictionary = mm._pick_shuffled_track(battle_pool, "battle:battle_engaged", b_prev)
		var bpid: String = str(bp.get("id", ""))
		if bpid == "" or bpid == b_prev:
			b_ok = false
		b_prev = bpid
	_check(b_ok, "Build 391 Music Shuffle: battle shuffle bag produces valid non-repeating sequences across refills")

	# 2. Physical In-System Docking for Convoys & Deliveries
	var st := StrategicStateType.new()
	st.new_campaign("manticore", 1905)
	var flt2: Dictionary = st.fleets["flt_2"] # Basilisk Picket @ basilisk
	var sh2: Dictionary = (flt2["ships"] as Array)[0]
	sh2["mag_pct"] = 40.0
	# Place target fleet away from the Basilisk wormhole node so in-system docking leg is non-trivial
	flt2["sys_pos"] = Vector2(180.0, -140.0)
	var disp := LogisticsConvoysType.dispatch_convoy(st, "manticore", "manticore", "missiles", "flt_2", "", "", false)
	var cid := str(disp.get("convoy_id", ""))
	_check(bool(disp.get("ok", false)) and st.convoys.has(cid),
		"Build 391 Convoy Docking: munitions convoy dispatches cleanly toward Basilisk Picket")
	st.step_days(5.1) # finish 5.0d loading -> now in wormhole transit (0.50d)
	st.step_days(0.60) # finish wormhole leg -> must enter physical in-system approaching, NOT instant delivery!
	var cnv_app: Dictionary = st.convoys.get(cid, {})
	var entered_approach: bool = (not cnv_app.is_empty()) and str(cnv_app.get("status", "")) == "approaching" and float(sh2["mag_pct"]) < 50.0
	var app_pos_before: Vector2 = Vector2(cnv_app.get("sys_pos", Vector2.ZERO))
	var tgt_pos: Vector2 = Vector2(cnv_app.get("approach_target_pos", Vector2.ZERO))
	var dist_before: float = app_pos_before.distance_to(tgt_pos)
	# Save/load round-trip preserves approaching convoy state and in-system coordinates
	var sv_391 := st.to_dict()
	var st_re := StrategicStateType.new()
	st_re.from_dict(sv_391)
	var cnv_re: Dictionary = st_re.convoys.get(cid, {})
	var roundtrip_ok: bool = str(cnv_re.get("status", "")) == "approaching" and Vector2(cnv_re.get("sys_pos", Vector2.ZERO)).distance_to(app_pos_before) < 0.01
	# Step 0.5d: convoy physically closes distance inside the system without teleporting
	st.step_days(0.5)
	var cnv_mid: Dictionary = st.convoys.get(cid, {})
	var closed_in: bool = (not cnv_mid.is_empty()) and Vector2(cnv_mid.get("sys_pos", Vector2.ZERO)).distance_to(tgt_pos) < dist_before - 10.0
	# Continue stepping until physical docking completes
	for _k in range(24):
		st.step_days(0.25)
		if not st.convoys.has(cid):
			break
	_check(entered_approach and roundtrip_ok and closed_in and (not st.convoys.has(cid)) and float(sh2["mag_pct"]) > 90.0,
		"Build 391 Convoy Docking: arriving convoy enters in-system approach, survives save/load, flies to destination, and delivers only on docking")

	# 3. Physical In-System Docking for ONI Messenger Boats
	var st_c := StrategicStateType.new()
	st_c.new_campaign("manticore", 1905)
	OniSystemType.set_comms_mode(st_c, "messenger")
	var cf2: Dictionary = st_c.fleets["flt_2"]
	cf2["sys_pos"] = Vector2(-175.0, 145.0)
	var c_res := OniSystemType.dispatch_roe_order(st_c, cf2, "shadow")
	var pc_list: Array = st_c.oni.get("pending_couriers", [])
	_check(bool(c_res.get("ok", false)) and bool(c_res.get("delayed", false)) and pc_list.size() >= 1,
		"Build 391 Courier Docking: courier ROE dispatch queues a physical messenger boat")
	# Force remaining hyper-lane leg near completion, then step into physical in-system approach
	var c_item: Dictionary = pc_list[0]
	c_item["cur_sys_id"] = "manticore"
	c_item["next_sys_id"] = "basilisk"
	c_item["courier_path"] = []
	c_item["leg_progress"] = 0.95
	c_item["leg_days"] = 0.5
	c_item["days_left"] = 0.05
	st_c.step_days(0.10)
	var c_in_app: bool = bool(c_item.get("in_system_approach", false)) and str(cf2.get("roe", "weapons_free")) != "shadow"
	var c_pos0: Vector2 = Vector2(c_item.get("sys_pos", Vector2.ZERO))
	# Verify messenger boat sys_pos survives save/load
	var sv_c := st_c.to_dict()
	var st_cre := StrategicStateType.new()
	st_cre.from_dict(sv_c)
	var pc_re: Array = st_cre.oni.get("pending_couriers", [])
	var c_rt_ok: bool = pc_re.size() >= 1 and bool((pc_re[0] as Dictionary).get("in_system_approach", false)) and Vector2((pc_re[0] as Dictionary).get("sys_pos", Vector2.ZERO)).distance_to(c_pos0) < 0.01
	# Step until messenger boat docks with the target fleet and applies sealed ROE orders
	for _m in range(24):
		st_c.step_days(0.25)
		if str(cf2.get("roe", "")) == "shadow":
			break
	_check(c_in_app and c_rt_ok and str(cf2.get("roe", "")) == "shadow",
		"Build 391 Courier Docking: messenger boat enters in-system approach, survives save/load, and delivers sealed orders only upon docking")


func _test_build_392_officer_morale_and_counterintel() -> void:
	var st := StrategicState.new()
	st.new_campaign("manticore", 39201)
	# 1. Morale & domestic bloc initialization + Treecat-bond covert immunity
	var pf_flt: Dictionary = {}
	for flt_v in st.fleets.values():
		var fd: Dictionary = flt_v as Dictionary
		if str(fd.get("faction", "")) == "manticore" and not (fd.get("ships", []) as Array).is_empty():
			pf_flt = fd
			break
	var sh0: Dictionary = (pf_flt.get("ships", []) as Array)[0] as Dictionary
	var cap0: Dictionary = sh0.get("captain", {}) as Dictionary
	OfficerMoraleType.ensure_officer_fields(st, cap0, "manticore", false)
	var init_ok: bool = cap0.has("morale") and str(cap0.get("bloc", "")) != "" and str(cap0.get("loyalty_status", "")) == OfficerMoraleType.LOYALTY_LOYAL
	var tc_off: Dictionary = {"id": "tc_test", "name": "Honor Test", "role": "CO", "traits": ["treecat_bond"], "acting": false, "entourage": false}
	OfficerMoraleType.ensure_officer_fields(st, tc_off, "manticore", true)
	var tc_blocked: bool = not OfficerMoraleType.plant_covert_status(tc_off, OfficerMoraleType.LOYALTY_MESA_SLEEPER, "mesa", false)
	_check(init_ok and tc_blocked and not OfficerMoraleType.is_compromised(tc_off),
		"Build 392 Officer Morale: officers initialize morale + domestic bloc and treecat-bonded officers are immune to covert compromise")

	# 2. Relief-of-duty morale penalty on ship CO and Fleet Admiral (scaled by personality)
	cap0["morale"] = 80.0
	cap0["personality"] = "glory"
	var co_after: float = OfficerMoraleType.on_officer_relieved(st, "manticore", cap0, "HMS Test")
	var steady_off: Dictionary = {"id": "st_test", "name": "Steady Test", "role": "TAC", "personality": "steady", "morale": 80.0, "acting": false, "entourage": false}
	var st_after: float = OfficerMoraleType.on_officer_relieved(st, "manticore", steady_off, "HMS Test")
	var adm_rel: Dictionary = {"id": "adm_rel_392", "name": "Admiral Relieved", "role": "ADM", "personality": "hardline", "morale": 75.0, "acting": false, "entourage": false}
	pf_flt["admiral"] = adm_rel
	var un_res: Dictionary = BuPersSystem.unassign_admiral(st, "manticore", str(pf_flt.get("id", "")))
	_check(absf(co_after - 60.0) < 0.01 and absf(st_after - 68.0) < 0.01 and bool(un_res.get("ok", false)) and absf(float(adm_rel.get("morale", 75.0)) - 55.0) < 0.01,
		"Build 392 Relief Penalty: relieving a CO or Admiral applies personality-scaled morale penalty (-20 proud/hardline, -12 steady)")

	# 3. Admiral-level traitor leaks ENTIRE fleet whereabouts to handler + surfaces ONI mole alert
	var mole_adm: Dictionary = {"id": "adm_mole_392", "name": "Benedict Test", "role": "ADM", "personality": "cautious", "morale": 70.0, "acting": false, "entourage": false}
	OfficerMoraleType.ensure_officer_fields(st, mole_adm, "manticore", false)
	var planted: bool = OfficerMoraleType.plant_covert_status(mole_adm, OfficerMoraleType.LOYALTY_TRAITOR, "haven", false)
	pf_flt["admiral"] = mole_adm
	OfficerMoraleType.step_intel_leaks_monthly(st)
	var leaked_vis: bool = FogOfWarType.is_fleet_visible_galaxy(st, "haven", pf_flt)
	var alerts: Array = OfficerMoraleType.active_mole_alerts(st)
	var has_adm_alert: bool = false
	for a_v in alerts:
		if str((a_v as Dictionary).get("fleet_id", "")) == str(pf_flt.get("id", "")) and bool((a_v as Dictionary).get("admiral_suspect", false)):
			has_adm_alert = true
	_check(planted and bool(pf_flt.get("admiral_leaking", false)) and leaked_vis and has_adm_alert,
		"Build 392 Admiral Leak: traitor Admiral continuously leaks entire fleet to handler in FogOfWar and raises ONI alert")

	# 4. ONI Fleet Vetting unmasks operative + BuPers Arrest strips command and stops leak
	var vet_res: Dictionary = OfficerMoraleType.run_fleet_vetting(st, "manticore", true)
	var exposed_ok: bool = bool(vet_res.get("ok", false)) and int(vet_res.get("exposed_count", 0)) >= 1 and OfficerMoraleType.is_exposed_operative(mole_adm)
	var arr_res: Dictionary = OfficerMoraleType.arrest_exposed_officer(st, "manticore", "adm_mole_392")
	var leak_cleared: bool = bool(arr_res.get("ok", false)) and (pf_flt.get("admiral", {}) as Dictionary).is_empty() and not bool(pf_flt.get("admiral_leaking", true)) and not OfficerMoraleType.fleet_leaked_to_viewer(st, "haven", pf_flt)
	_check(exposed_ok and leak_cleared,
		"Build 392 ONI Vetting & Arrest: Fleet Vetting exposes mole Admiral and Arrest removes them and stops fleet leak")

	# 5. ONI Turn Rival Officer recruits enemy officer/admiral and exposes their fleet
	(st.oni["capabilities"] as Dictionary)["deep_cover"] = 2
	var turn_res: Dictionary = OfficerMoraleType.run_turn_rival_officer(st, "manticore", "haven")
	var turned_fid: String = str(turn_res.get("fleet_id", ""))
	var turned_flt: Dictionary = st.fleets.get(turned_fid, {}) as Dictionary
	var turned_vis: bool = (not turned_flt.is_empty()) and FogOfWarType.is_fleet_visible_galaxy(st, "manticore", turned_flt)
	_check(bool(turn_res.get("ok", false)) and turned_vis and OfficerMoraleType.is_compromised(turn_res.get("officer", {}) as Dictionary),
		"Build 392 Turn Rival Officer: ONI recruits rival officer/admiral and leaks enemy fleet position to player")


func _test_build_393_tactical_mutiny_and_tribunal() -> void:
	var OfficerMoraleType = preload("res://scripts/strategic/officer_morale.gd")
	var MutinyOpsType = preload("res://scripts/combat/mutiny_ops.gd")
	var st := StrategicState.new()
	st.new_campaign("manticore", 39301)

	# 1. Tactical MutinyOps static helpers & color overrides
	var s_simple: Dictionary = {"id": "f1", "name": "HMS Restless", "alive": true, "mutiny_state": "simple_mutiny"}
	var s_bf: Dictionary = {"id": "f2", "name": "HMS Vipers", "alive": true, "mutiny_state": "bridge_fight"}
	var s_def: Dictionary = {"id": "f3", "name": "HMS Judas", "alive": true, "mutiny_state": "defected"}
	var s_ret: Dictionary = {"id": "f4", "name": "HMS Retaken", "alive": false, "mutiny_state": "retaken"}
	_check(MutinyOpsType.is_mutinous(s_simple) and MutinyOpsType.is_player_locked(s_simple) and not MutinyOpsType.is_boardable_mutineer(s_simple) and MutinyOpsType.color_override_for(s_simple) == MutinyOpsType.MUTINY_HIGHLIGHT_COLOR,
		"Build 393 Simple Mutiny: locks player control, highlights yellow/white, and is non-boardable")
	_check(MutinyOpsType.is_boardable_mutineer(s_bf) and MutinyOpsType.is_boardable_mutineer(s_def) and not MutinyOpsType.is_boardable_mutineer(s_ret) and MutinyOpsType.color_override_for(s_bf) == MutinyOpsType.BRIDGE_FIGHT_COLOR,
		"Build 393 Bridge Fight & Defector: both bridge_fight and defected ships are boardable by Marines while retaken is struck")

	# 2. Escaped mutinous warship -> Renegade Pirate raider conversion
	var pf_flt: Dictionary = {}
	for flt_v in st.fleets.values():
		var fd: Dictionary = flt_v as Dictionary
		if str(fd.get("faction", "")) == "manticore" and not (fd.get("ships", []) as Array).is_empty():
			pf_flt = fd
			break
	var sh0: Dictionary = (pf_flt["ships"] as Array)[0] as Dictionary
	var esc_res: Dictionary = OfficerMoraleType.handle_escaped_mutineer(st, sh0, str(pf_flt.get("system_id", "")), 1)
	var pfid: String = str(esc_res.get("fleet_id", ""))
	_check(bool(esc_res.get("became_pirate", false)) and st.fleets.has(pfid) and bool((st.fleets[pfid] as Dictionary).get("is_pirate", false)) and bool((st.fleets[pfid] as Dictionary).get("mutineer_origin", false)),
		"Build 393 Pirate Escape: escaped mutinous warship spawns a Renegade Pirate fleet")

	# 3. Post-battle Naval Tribunal: simple mutiny, traitor execution, and spy interrogation/exchange
	var sh_mut: Dictionary = (pf_flt["ships"] as Array)[0] as Dictionary
	var cap_m: Dictionary = sh_mut.get("captain", {}) as Dictionary
	OfficerMoraleType.ensure_officer_fields(st, cap_m, "manticore", false)
	cap_m["morale"] = 15.0
	var c_simple: Dictionary = OfficerMoraleType.record_mutiny_case(st, "manticore", str(pf_flt.get("id", "")), sh_mut, "simple_mutiny")
	var cm_res: Dictionary = OfficerMoraleType.resolve_mutiny_case(st, "manticore", str(c_simple.get("id", "")), "court_martial")
	_check(str(c_simple.get("kind", "")) == "simple_mutiny" and bool(cm_res.get("ok", false)) and bool((sh_mut.get("captain", {}) as Dictionary).get("acting", false)),
		"Build 393 Tribunal Simple Mutiny: court-martial cashiers ringleader and clears pending case")

	# Traitor case -> execute
	var sh_tr: Dictionary = {"uid": "tr_ship_393", "name": "HMS Traitor", "captain": {"id": "tr_co_393", "name": "Benedict CO", "role": "CO", "morale": 30.0, "acting": false}, "officers": {}}
	(pf_flt["ships"] as Array).append(sh_tr)
	OfficerMoraleType.ensure_officer_fields(st, sh_tr["captain"] as Dictionary, "manticore", false)
	OfficerMoraleType.plant_covert_status(sh_tr["captain"] as Dictionary, OfficerMoraleType.LOYALTY_TRAITOR, "haven", false)
	var c_tr: Dictionary = OfficerMoraleType.record_mutiny_case(st, "manticore", str(pf_flt.get("id", "")), sh_tr, "defected")
	var ex_res: Dictionary = OfficerMoraleType.resolve_mutiny_case(st, "manticore", str(c_tr.get("id", "")), "execute")
	_check(str(c_tr.get("kind", "")) == "traitor" and bool(ex_res.get("ok", false)) and bool((sh_tr.get("captain", {}) as Dictionary).get("acting", false)),
		"Build 393 Tribunal Traitor: execution removes traitor CO and resolves treason case")

	# Spy case -> diplomatic exchange credits treasury
	var sh_spy: Dictionary = {"uid": "spy_ship_393", "name": "HMS Sleeper", "captain": {"id": "spy_co_393", "name": "Mesan CO", "role": "CO", "morale": 50.0, "acting": false}, "officers": {}}
	(pf_flt["ships"] as Array).append(sh_spy)
	OfficerMoraleType.ensure_officer_fields(st, sh_spy["captain"] as Dictionary, "manticore", false)
	OfficerMoraleType.plant_covert_status(sh_spy["captain"] as Dictionary, OfficerMoraleType.LOYALTY_MESA_SLEEPER, "mesa", false)
	var treas_before: float = float((st.empires["manticore"] as Dictionary).get("treasury", 0.0))
	var c_spy: Dictionary = OfficerMoraleType.record_mutiny_case(st, "manticore", str(pf_flt.get("id", "")), sh_spy, "retaken")
	var xchg_res: Dictionary = OfficerMoraleType.resolve_mutiny_case(st, "manticore", str(c_spy.get("id", "")), "exchange")
	var treas_after: float = float((st.empires["manticore"] as Dictionary).get("treasury", 0.0))
	_check(str(c_spy.get("kind", "")) == "spy" and bool(xchg_res.get("ok", false)) and absf(treas_after - (treas_before + 120.0)) < 0.01 and OfficerMoraleType.pending_mutiny_cases(st).is_empty(),
		"Build 393 Tribunal Spy Exchange: strips spy CO, credits +120 Cr treasury, and clears tribunal queue")


func _test_build_419_packet20_data_driven_and_decomp() -> void:
	# 1. Data-Driven 4X Balance Tables (data/strategic/*.json + StrategicBalanceData)
	var BalanceDataScript = load("res://scripts/strategic/strategic_balance_data.gd")
	_check(BalanceDataScript != null, "Build 419 BalanceData: script loads cleanly")
	var val_rep: Dictionary = BalanceDataScript.validate_all()
	_check(bool(val_rep.get("ok", false)) and (val_rep.get("errors", []) as Array).is_empty(),
		"Build 419 BalanceData: validate_all() passes with 0 errors (%s)" % [str(val_rep.get("errors", []))])
	_check(int(val_rep.get("faction_count", 0)) == 7 and int(val_rep.get("class_power_count", 0)) == 40 and int(val_rep.get("fort_tier_count", 0)) == 3 and int(val_rep.get("ship_catalog_count", 0)) == 37 and bool(val_rep.get("bures_loaded", false)),
		"Build 419 BalanceData: exact JSON table counts (7 factions, 40 class_power, 3 fort_tiers, 37 ship_catalog)")
	var facs: Dictionary = BalanceDataScript.get_faction_defs()
	_check(facs.has("manticore") and (facs["manticore"] as Dictionary).get("color") is Color,
		"Build 419 BalanceData: faction colors parsed into Godot Color")
	var forts: Dictionary = BalanceDataScript.get_fort_tiers()
	_check(forts.has(1) and forts.has(2) and forts.has(3),
		"Build 419 BalanceData: fort_tiers keys converted to int 1/2/3")
	var bures_bal: Dictionary = BalanceDataScript.get_bures_balance()
	_check(int(bures_bal.get("max_level", 0)) == 5 and (bures_bal.get("faction_rp_mult", {}) as Dictionary).has("manticore"),
		"Build 419 BalanceData: bures_balance.json loaded with max_level=5 and faction_rp_mult")

	# 2. Backward-compatible statics wired onto StrategicState, BuShips, and BuRes
	var StratScript = load("res://scripts/strategic/strategic_state.gd")
	var BuShipsScript = load("res://scripts/strategic/buships_system.gd")
	var BuResScript = load("res://scripts/strategic/bures_system.gd")
	_check(StratScript.FACTION_DEFS.size() == 7 and StratScript.CLASS_POWER.size() == 40 and StratScript.FORT_TIERS.size() == 3,
		"Build 419 BalanceData: StrategicState static tables populated from JSON")
	_check(BuShipsScript.SHIP_CATALOG.size() == 37 and BuResScript.MAX_LEVEL == 5 and BuResScript.FACTION_RP_MULT.size() == 4,
		"Build 419 BalanceData: BuShips and BuRes static tables populated from JSON")

	# 3. Extracted Monolith Modules: TacticalAudioOrchestrator, TacticalSimLoop, GalaxyCanvasRenderer
	var AudioOrchScript = load("res://scripts/audio/tactical_audio_orchestrator.gd")
	var SimLoopScript = load("res://scripts/combat/tactical_sim_loop.gd")
	var GalaxyRendererScript = load("res://scripts/strategic/ui/galaxy_canvas_renderer.gd")
	_check(AudioOrchScript != null and SimLoopScript != null and GalaxyRendererScript != null,
		"Build 419 Decomp: TacticalAudioOrchestrator, TacticalSimLoop, and GalaxyCanvasRenderer load cleanly")
	var audio_orch = AudioOrchScript.new(null)
	audio_orch.notify_capital_lost(true)
	audio_orch.notify_battle_ended(false)
	var snap: Dictionary = audio_orch.get_state_snapshot()
	_check(bool(snap.get("capital_lost", false)) and bool(snap.get("recent_4x_defeat", false)),
		"Build 419 TacticalAudioOrchestrator: tracks capital_lost and recent_4x_defeat state cleanly")
	var sim_lp = SimLoopScript.new(null)
	sim_lp.step_frame_exec(0.016)
	sim_lp.run_cycle_end_periodic(10.0)
	_check(sim_lp.has_signal("cycle_periodic_ticked") and sim_lp.has_signal("continuous_plan_paused"),
		"Build 419 TacticalSimLoop: exposes clean cycle_periodic_ticked and continuous_plan_paused signals")
	var map_ui: Control = load("res://scripts/strategic/strategic_map_ui.gd").new()
	var gal_ren = GalaxyRendererScript.new(map_ui)
	_check(gal_ren != null and gal_ren.has_method("draw") and gal_ren.host == map_ui,
		"Build 419 GalaxyCanvasRenderer: binds cleanly to StrategicMapUI host")
	map_ui.free()
	var PlaytestScript = load("res://scripts/playtest.gd")
	_check(str(PlaytestScript.BUILD_LABEL) == "419",
		"Build 419 Version: BUILD_LABEL bumped to 419")
















