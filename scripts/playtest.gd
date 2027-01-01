extends Control

const HitLocationGridType = preload("res://scripts/hit_location_grid.gd")
const DamageResolverType = preload("res://scripts/damage_resolver.gd")
const CycleEventLogType = preload("res://scripts/replay/cycle_event_log.gd")
const MissileControllerType = preload("res://scripts/combat/missile_controller.gd")
const TubeStatusType = preload("res://scripts/ui/tube_status.gd")
const ShipMotionType = preload("res://scripts/combat/ship_motion.gd")
const ControlGroupsType = preload("res://scripts/combat/control_groups.gd")
const FiringArcsType = preload("res://scripts/combat/firing_arcs.gd")
const DeploymentZoneType = preload("res://scripts/combat/deployment_zone.gd")
const TimelineStripType = preload("res://scripts/ui/timeline_strip.gd")
const ReadoutStripType = preload("res://scripts/ui/readout_strip.gd")
const FleetRosterType = preload("res://scripts/ui/fleet_roster.gd")
const TacticalRadarType = preload("res://scripts/ui/tactical_radar.gd")
const CampaignStateType = preload("res://scripts/campaign_state.gd")
const ShipCardType = preload("res://scripts/ui/ship_card.gd")
const SalvoCardType = preload("res://scripts/ui/salvo_card.gd")
const FloatingPanelType = preload("res://scripts/ui/floating_panel.gd")   # Build 79: movable, resizable HUD panels
const ContactManagerType = preload("res://scripts/sensors/contact_manager.gd")
const FleetCommanderType = preload("res://scripts/combat/fleet_commander.gd")
const FlagshipSignalsType = preload("res://scripts/combat/flagship_signals.gd")
const FormationPlannerType = preload("res://scripts/combat/formation_planner.gd")
const DefenseResolverType = preload("res://scripts/combat/defense_resolver.gd")
const LightSpeedType = preload("res://scripts/combat/light_speed.gd")
const OfficerPersonalityType = preload("res://scripts/combat/officer_personality.gd")
const OfficerTraitsType = preload("res://scripts/combat/officer_traits.gd")   # Build 97
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")   # Build 99
const EscapePodsType = preload("res://scripts/combat/escape_pods.gd")       # Build 99
const ESCAPE_POD_MODEL_PATH := "res://assets/ship_models/misc/escape_pod.glb"  # Build 376
const ScenarioDataType = preload("res://scripts/scenarios/scenario_data.gd") # Build 100
const ScenarioRuntimeType = preload("res://scripts/scenarios/scenario_runtime.gd") # Build 100
const ScenarioEditorOpsType = preload("res://scripts/scenarios/scenario_editor_ops.gd") # Build 100
const ShowcaseDirectorType = preload("res://scripts/scenarios/showcase_director.gd") # Build 341
const ShowcaseOverlayType = preload("res://scripts/ui/showcase_overlay.gd") # Build 341
const VectorVfxType = preload("res://scripts/ui/vector_vfx.gd")            # Build 104
const TacticalAudioType = preload("res://scripts/audio/tactical_audio.gd") # Build 107
const UiAudioType = preload("res://scripts/audio/ui_audio.gd")           # Build 405
const TacticalLodClusterType = preload("res://scripts/ui/tactical_lod_cluster.gd") # Build 384/405
const DiplomacySystemType = preload("res://scripts/strategic/diplomacy_system.gd")
const MusicManagerType = preload("res://scripts/audio/music_manager.gd")   # Build 337/387
const BeamOpsType = preload("res://scripts/combat/beam_ops.gd")            # Build 107
const PodOpsType = preload("res://scripts/combat/pod_ops.gd")              # Build 120
const LacOpsType = preload("res://scripts/combat/lac_ops.gd")              # Build 145
const QShipOpsType = preload("res://scripts/combat/qship_ops.gd")          # Build 121
const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")   # Build 108/109
const StrategicMapUIType = preload("res://scripts/strategic/strategic_map_ui.gd")  # Build 108/109
const BuResType = preload("res://scripts/strategic/bures_system.gd")
const FireControlLinksType = preload("res://scripts/combat/fire_control_links.gd")
const MinorPolitiesType = preload("res://scripts/strategic/minor_polities.gd")               # Build 109
const FleetSyncType = preload("res://scripts/strategic/fleet_sync.gd")             # Build 111
const ShipDesignerType = preload("res://scripts/strategic/ship_designer.gd")       # Build 111
const MainMenuOverlayType = preload("res://scripts/ui/main_menu_overlay.gd")       # Build 108
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")              # Build 110
const SettingsOverlayType = preload("res://scripts/ui/settings_overlay.gd")        # Build 110
const PauseMenuOverlayType = preload("res://scripts/ui/pause_menu_overlay.gd")     # Build 123
const TacticalTransitionOverlayType = preload("res://scripts/ui/tactical_transition_overlay.gd") # Build 366
const RadioSubtitleBannerType = preload("res://scripts/ui/radio_subtitle_banner.gd") # Build 370
const GlossaryOverlayType = preload("res://scripts/ui/glossary_overlay.gd")        # Build 370
const SaveBrowserOverlayType = preload("res://scripts/ui/save_browser_overlay.gd") # Build 372
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")                      # Build 132
const TacticalHeaderBarType = preload("res://scripts/ui/tactical_header_bar.gd")   # Build 133
const StrategicIconsType = preload("res://scripts/strategic/ui/strategic_icons.gd") # Build 123
const BridgeChatterType = preload("res://scripts/combat/bridge_chatter.gd")         # Build 124
const CommsLogPanelType = preload("res://scripts/ui/comms_log_panel.gd")            # Build 124
const PortraitLibraryType = preload("res://scripts/ui/portrait_library.gd")         # Build 161
const MapOverlayConfigType = preload("res://scripts/ui/map_overlay_config.gd")      # Build 125
const CommandChainType = preload("res://scripts/combat/command_chain.gd")
const ShipMassType = preload("res://scripts/combat/ship_mass.gd")
const CommandIconsType = preload("res://scripts/ui/command_icons.gd")
const FireDistributionType = preload("res://scripts/combat/fire_distribution.gd")
const ShipSilhouetteType = preload("res://scripts/ui/ship_silhouette.gd")
const CmPlannerType = preload("res://scripts/combat/cm_planner.gd")
const ShipExplosionType = preload("res://scripts/combat/ship_explosion.gd")
const BoardingType = preload("res://scripts/combat/boarding.gd")   # Build 76: Marine boarding craft
const SHIP_HALF_LENGTH := 1.15   # Build 69: nose-to-centre length per unit of the zoom-driven ship scale (mass scale x1)
const IMPELLER_MARK_MIN_PX := 9.0   # Build 73: hulls shorter than this (half-length, px) skip the impeller ring marks
const WEDGE_GLOW_COL := Color(0.55, 0.8, 1.0)  # Build 73: impeller wedge glow
const WEDGE_GLOW_ALPHA := 0.22
const ID_NONE := 0      # Build 74: identification stages, see _id_stage
const ID_CLASSED := 1
const ID_NAMED := 2
const AI_UNKNOWN_THREAT := 6.0   # Build 75: tubes the enemy assumes for one of your ships it hasn't classified yet
const SHIMMER_S := 0.7           # Build 75: how long a sidewall (or wedge) shimmer lasts after a hit
const SHIMMER_COL := Color(0.82, 0.78, 1.0)
const MUZZLE_FLASH_S := 0.25     # Build 75: beam muzzle flash on the firing ship's hull
const MISSILE_TRAIL_STEP := 0.2  # Build 75: game seconds between missile drive trail points
const MISSILE_TRAIL_MAX := 24    # Build 301: 4.8 s of wake; older segments fade out gradually instead of disappearing abruptly
const MISSILE_TRAIL_COL := Color(1.0, 0.92, 0.7)
const FRIENDLY_MSL_COL := Color(0.28, 0.92, 1.0)         # Build 95: cyan swept darts for friendly missiles
const FRIENDLY_MSL_COAST_COL := Color(0.45, 0.72, 0.88)
const FRIENDLY_MSL_TRAIL_COL := Color(0.32, 0.86, 1.0)
const HOSTILE_MSL_CLOSE_COL := Color(1.0, 0.22, 0.22)    # Build 95: crimson spearheads for enemy missiles
const HOSTILE_MSL_MID_COL := Color(1.0, 0.44, 0.22)
const HOSTILE_MSL_FAR_COL := Color(0.95, 0.34, 0.28)
const HOSTILE_MSL_COAST_COL := Color(0.82, 0.45, 0.38)
const HOSTILE_MSL_TRAIL_COL := Color(1.0, 0.46, 0.22)
const FRIENDLY_CM_COL := Color(0.65, 1.0, 0.5)           # Build 95: mint-emerald diamond interceptors (distinct from cyan missiles)
const HOSTILE_CM_COL := Color(0.95, 0.5, 1.0)            # Build 95: violet-magenta diamond interceptors
const EngineeringOpsType = preload("res://scripts/combat/engineering_ops.gd")
const BoardingOpsType = preload("res://scripts/combat/boarding_ops.gd")
const MutinyOpsType = preload("res://scripts/combat/mutiny_ops.gd")
const StrikeOpsType = preload("res://scripts/combat/strike_ops.gd")
const ShipMenuOpsType = preload("res://scripts/combat/ship_menu_ops.gd")
const WithdrawOpsType = preload("res://scripts/combat/withdraw_ops.gd")
const EnemyFireOpsType = preload("res://scripts/combat/enemy_fire_ops.gd")
const SensorAssetsOpsType = preload("res://scripts/combat/sensor_assets_ops.gd")
const DamageControlOpsType = preload("res://scripts/combat/damage_control_ops.gd")
const DeploymentOpsType = preload("res://scripts/ui/deployment_ops.gd")
const StrategicBridgeOpsType = preload("res://scripts/strategic/strategic_bridge_ops.gd")
const WardroomCampaignOpsType = preload("res://scripts/ui/wardroom_campaign_ops.gd")
const LightShowOpsType = preload("res://scripts/ui/light_show_ops.gd")
const TacticalHudOpsType = preload("res://scripts/ui/tactical_hud_ops.gd")
const ShipCardOpsType = preload("res://scripts/ui/ship_card_ops.gd")
const CountermissileOpsType = preload("res://scripts/combat/countermissile_ops.gd")
const SilentRunningType = preload("res://scripts/combat/silent_running.gd")
const StealthType = preload("res://scripts/combat/stealth.gd")   # Build 89: running dark
const SpatialGridType = preload("res://scripts/combat/spatial_grid.gd")   # Build 140: Titanic 2D spatial hash grid
const TitanicMultiMeshLayerType = preload("res://scripts/ui/titanic_multimesh_layer.gd")   # Build 140: GPU MultiMesh glow pass
const ShipCadRendererType = preload("res://scripts/ui/ship_cad_renderer.gd")   # Build 180: Cached procedural CAD ship meshes
const ShipSpriteLibraryType = preload("res://scripts/ui/ship_sprite_library.gd")
const SensorContactOpsType = preload("res://scripts/combat/sensor_contact_ops.gd")   # Build 190
const TacticalMapDrawOpsType = preload("res://scripts/ui/tactical_map_draw_ops.gd")   # Build 190
const TacticalTerrainOpsType = preload("res://scripts/ui/tactical_terrain_ops.gd")
const ShipArtLibraryType = preload("res://scripts/ui/ship_art_library.gd")
const OrdnanceSpriteLibraryType = preload("res://scripts/ui/ordnance_sprite_library.gd")
const ReplayOpsType = preload("res://scripts/replay/replay_ops.gd")   # Build 197
const TacticalInputOpsType = preload("res://scripts/ui/tactical_input_ops.gd")   # Build 197
const SalvoOpsType = preload("res://scripts/combat/salvo_ops.gd")   # Build 198
const BattleStateType = preload("res://scripts/combat/battle_state.gd")   # Build 235
const FormationOpsType = preload("res://scripts/combat/formation_ops.gd")   # Build 239
const BattleAarType = preload("res://scripts/combat/battle_aar.gd")   # Build 286

var damage_rng := RandomNumberGenerator.new()
var engineering_ops: EngineeringOpsType
var boarding_ops: BoardingOpsType
var mutiny_ops: MutinyOpsType
var spatial_grid_friendly: SpatialGridType = SpatialGridType.new(24.0)
var spatial_grid_hostile: SpatialGridType = SpatialGridType.new(24.0)
var titanic_vfx_layer: TitanicMultiMeshLayerType = null
var strike_ops: StrikeOpsType
var withdraw_ops: WithdrawOpsType
var withdraw_orders: Array = []   # Build 85: withdrawal (and cancel) orders in flight at light speed
var ship_menu_ops: ShipMenuOpsType
var enemy_fire_ops: EnemyFireOpsType
var sensor_assets_ops: SensorAssetsOpsType
var damage_control_ops: DamageControlOpsType
var deployment_ops: DeploymentOpsType
var strategic_bridge_ops: StrategicBridgeOpsType
var wardroom_campaign_ops: WardroomCampaignOpsType
var light_show_ops: LightShowOpsType
var tactical_hud_ops: TacticalHudOpsType
var ship_card_ops: ShipCardOpsType
var countermissile_ops: CountermissileOpsType
var scenario_rt: ScenarioRuntimeType
var scenario_editor: ScenarioEditorOpsType
var showcase_director: ShowcaseDirectorType
var showcase_overlay: ShowcaseOverlayType
var vector_vfx: VectorVfxType
var tactical_audio: TacticalAudioType
var music_manager: MusicManagerType
var beam_ops: BeamOpsType
var pod_ops: PodOpsType
var lac_ops: LacOpsType
var sensor_contact_ops: SensorContactOpsType
var tactical_map_draw_ops: TacticalMapDrawOpsType
var terrain_ops: TacticalTerrainOpsType = null
var replay_ops: ReplayOpsType
var tactical_input_ops: TacticalInputOpsType
var salvo_ops: SalvoOpsType
var formation_ops: FormationOpsType
var bloom_check: CheckBox
var warp_grid_check: CheckBox
var audio_check: CheckBox
var audio_vol_slider: HSlider
var strategic_state: StrategicStateType
var strategic_ui: StrategicMapUIType
var main_menu_ui: MainMenuOverlayType
var settings_ui: SettingsOverlayType
var pause_menu_ui: PauseMenuOverlayType
var transition_overlay: TacticalTransitionOverlayType
var radio_subtitle_banner: RadioSubtitleBannerType
var glossary_ui: GlossaryOverlayType
var save_browser_ui: SaveBrowserOverlayType
var active_strategic_encounter: Dictionary = {}
var active_friendly_admiral: Dictionary = {}
var active_hostile_admiral: Dictionary = {}
var strategic_return_btn: Button
var strategic_result_panel: PanelContainer
var strategic_result_title: Label
var strategic_result_portraits: HBoxContainer
var strategic_result_body: RichTextLabel
var strategic_result_apply_btn: Button
var strategic_result_review_btn: Button
var battle_telemetry: Dictionary = {}
var selected_scenario: Dictionary = {}
var deploy_scenario_option: OptionButton
var deploy_scenario_desc: Label
var deploy_scenario_del_btn: Button
var deploy_override_fleets_check: CheckBox
var deploy_side_tools: Dictionary = {}

# PLAYTEST BUILD 23: continuous flight, heading wheel, long-range salvos.
# HOUSE RULES (not in the book) are marked HOUSE.

const FALCON_PATH := "res://data/rmn/falcon_pilot.json"
const APOLLO_PATH := "res://data/rmn/apollo_pilot.json"
const CHANSON_PATH := "res://data/rmn/chanson_pilot.json"
const MEDUSA_SDP_PATH := "res://data/rmn/medusa_sdp_pilot.json"
const ROLAND_DDP_PATH := "res://data/rmn/roland_ddp_pilot.json"
const WAYFARER_Q_PATH := "res://data/rmn/wayfarer_q_pilot.json"
const PATHFINDER_PATH := "res://data/rmn/pathfinder_scout_pilot.json"
const ECM_CSV := "res://data/rules/ecm_kill_table.csv"
const ACTIVE_CSV := "res://data/rules/active_defense_table.csv"

const PANEL_H := 330.0
const CYCLE_SECONDS := 10.0      # game seconds per planning cycle
const SIM_STEP := 0.025          # fixed physics step in game seconds (40 Hz; exact 400 steps/cycle)
const TIME_SCALE := 1.0          # game seconds per real second (tune this)
const WHEEL_R := 70.0            # heading wheel radius in pixels
const HEADING_COUNT := 12        # 30 degree steps on the wheel
const BASE_TURN_DEG := 8.0       # legacy reference; Build 343 uses ShipMotion.pivot_rate_rad()
const SPEED_KNEE := 2.0          # legacy reference; retired in Build 343 (vacuum pivot independent of speed)
const MISSILE_SPEED := 6.0
const BALLISTIC_LAUNCH_SPEED := 3.0 # Ejection/coast speed relative to launching ship       # HOUSE: hexes per second (about 4x the fastest ship)
const DEFAULT_START_RANGE := 200.0   # hexes between the two sides at the start, unless the deployment screen sets another
const ZOOM_MAX := 240.0         # Build 240: deep tactical close-up zoom for hull turrets & missile launches
const ZOOM_MIN := 0.03   # Build 86: the map edge is 24 starting distances across; zoom out far enough to see it all
const AI_SALVO_TIMES := [0.0, 4.0, 8.0] # HOUSE: Chanson firing opportunities per cycle
const FIRE_SPREAD_SHARE := 0.3          # HOUSE (Build 68): a group volley aims to destroy at least 30% of the enemy group
const FIRE_SEED_DAMAGE_PER_SIZE := 1.0  # HOUSE: hull boxes per penetrating hit per missile size, until real hits are seen
const AI_FIRE_RANGE := 90.0             # the enemy fires missiles only inside this range (see _ai_plan)
const AI_BALLISTIC_MIN_RANGE := 35.0
const AI_COMMON_ACTIVATION_DELAY := 12.0 # All AI salvos in the cycle activate together
const AI_SURRENDER_DISABLED := 6  # HOUSE: AI strikes on d10 <= this when disabled
const ESCORT_PD_RANGE := 3.0      # HOUSE: escorts share PD within this many hexes (book: adjacent, C5.143)
const AI_SURRENDER_CRIPPLED := 3  # HOUSE: AI strikes on d10 <= this when its structure or missiles are nearly gone
const NEAR_RANGE := 28           # top of the book's missile range bands
const PAN_PX_PER_S := 500.0      # arrow-key panning speed, screen pixels per second
const ARROW_KEYS := [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]
const TRAIL_STEP := 0.25         # Build 399: game seconds between tapered HDR stern contrail samples
const TRAIL_MAX := 80            # Build 399: 20 s of stern contrail ribbon; fades smoothly toward tail
const NEBULA_TEXTURE_SIZE := Vector2i(256, 144)
const STAR_TEXTURE_SIZE := Vector2i(512, 288)   # Build 103: baked parallax starfield textures
const VIEW_MARGIN := 60.0        # pixels past the edge of the map still drawn (labels, glows)
const MISSILE_LABEL_LIMIT := 12  # more salvos on screen than this: only label the ones that matter
const BEAM_INTERVAL := 2.5       # HOUSE: game seconds between beam volleys while in range           # trail length in dots (about 70 game seconds)
const SENSOR_RANGE := 120.0
const PASSIVE_SHIP_RANGE := 140.0
const PASSIVE_BALLISTIC_MISSILE_RANGE := 40.0      # HOUSE: friendly passive sensors pick up coasting (drive-off) salvos inside this range
const CM_SPEED := 10.0           # HOUSE: countermissile speed, hexes per second
const CM_INTERCEPT := 0.8        # HOUSE: distance at which a countermissile engages its salvo
const CM_PER_ARRAY := 20         # HOUSE: countermissiles used by a full (100%) array per salvo
const AI_CM_SHARE := 50           # HOUSE: the AI answers each salvo with half its array
const AI_CM_POSTURE := "standard" # Build 70: enemy ships size their arrays like a friendly ship on standard
const INTEL_CAP := 2
const PD_COOLDOWN := 2.0       # HOUSE: seconds before a PD box can fire again
const ECM_COOLDOWN := 1.0      # HOUSE: terminal ECM processing window
const LAUNCHER_COOLDOWN := 4.0
const CM_COOLDOWN := 2.0
const SHIP_CLICK_RADIUS := 26.0   # map pixels; the nearest ship inside this radius is selected
const BUILD_LABEL := "418"
const SPEED_CHOICES := [0.25, 0.5, 1.0, 2.0, 4.0, 8.0]  # Build 132/407: 0.25x & 0.5x slow-mo + 1x/2x/4x/8x CIC speed toggles

static func speed_label(sp: float) -> String:
	if absf(sp - roundf(sp)) > 0.01:
		if absf(sp * 10.0 - roundf(sp * 10.0)) > 0.01:
			return "%.2fx" % sp
		return "%.1fx" % sp
	return "%dx" % int(roundf(sp))
const LINK_MAX_COORD_S := 8.0                # Build 93: light-speed comms limit (80 hexes) to join a linked salvo
const LINK_RV_LEAD := 12.0                   # Build 93: rendezvous point distance ahead of frontmost ship
const LINK_RV_RADIUS := 2.5                  # Build 93: arrival radius at rendezvous point
const LINK_RV_TIMEOUT := 14.0                # Build 93: max wait at RV before merging with whoever arrived
const SCREEN_PD_RANGE := 5.0          # Build 91: unthreatened allies fire PD at passing salvos within this range
const SCREEN_SELF_THREAT_RANGE := 25.0 # Build 91: an enemy salvo aimed at this ship inside this range reserves its PD for self-defense
# Build 81: each ship's own sensor picture, and blind fire (HOUSE; owner 2026-12-06).
const SIGHT_KEEP_S := 120.0       # Build 95: seconds of sighting & position history kept (light crosses 1,200 hexes)
const TARGET_HIST_STEP := 0.5     # Build 95: interval between saved ship position samples for light-lagged plots
const INTEL_PULSE_INTERVAL_S := 8.0   # Build 95: continuous light-speed intel stream cadence between distant fleets
const INTEL_RELAY_MIN_DIST := 40.0    # Build 95: min hexes between spotting ship and distant fleet to stream intel pulses
const SIGHT_JOIN_S := 0.5         # gaps shorter than this between sightings count as one unbroken track
const BLIND_SEEKER_RANGE := 30.0  # hexes: a blind salvo's own seekers find an enemy ship this close (ships see 140, probes 80)
const BLIND_LOITER_S := 30.0      # seconds a blind salvo waits at its aim point, seekers on, before it is lost
const BLIND_ARRIVE := 3.0         # hexes: a blind salvo this close to its aim point has arrived
const BLIND_ACQUIRE_MQL := 2      # a blind salvo that finds a ship on its own is worse at it (like a retarget)
const BLIND_AIM_COL := Color(1.0, 0.62, 0.3)
const QUEUE_EPSILON := 0.001 # Floating-point tolerance for scheduled orders
const WEDGE_ROLL_BASE := 12.0    # HOUSE: seconds to roll = this / roll rating (Chanson's 6 rolls in 2 s)
const HELM_ROLL_TIME := {"POOR": 1.3, "AVG": 1.0, "VETERAN": 0.8, "ELITE": 0.65}  # HOUSE: wedge roll time by helm grade
const AI_WEDGE_RANGE := 30.0     # HOUSE: the AI considers rolling for salvos inside this range
const AI_WEDGE_MIN_SALVO := 6    # HOUSE: ...that have at least this many missiles
const AI_HOLD_RANGE := 50.0      # HOUSE: inside this range an enemy ship eases off and lets the salvos work
const AI_HOLD_THRUST := 0.25
const AI_FORMATION_MIN := 2       # Build 92: enemy forms up with 2+ ships in a randomized starting formation
const AI_WEDGE_MAX := 5           # kept for reference
const AI_FORMATION_SPACING := 10.0 # Build 92: slightly tighter (was 12) so screening ships cover each other better
const AI_ACTION_RANGE := 120.0   # HOUSE: enemy goes to action stations with a friendly ship this close
const AI_REST_BELOW := 60.0      # HOUSE: with nothing on sensors, a tired enemy crew (stamina under this) stands down
const AI_PING_AFTER_BLIND := 3   # HOUSE: the enemy pings after this many cycles with nothing on its sensors
const PING_HOLD_S := 20.0        # HOUSE: a ping echo (or hearing a ping) holds that contact for two cycles
const PING_COOLDOWN_S := 60.0    # HOUSE: a ship can ping once a minute (six cycles)
const DEMAND_COOLDOWN_S := 30.0  # HOUSE: one demand to surrender every three cycles
const PROBES_PER_SHIP := 2        # HOUSE: recon probes per ship (B5.142 recon drones; per-class counts to verify)
const PROBE_LAUNCH_SPEED := 2.5   # HOUSE: hex/s added along the aim (a scout's top speed)
const PROBE_SENSOR_RANGE := 80.0  # HOUSE: a probe's passive sensor (section 6a decision)
const PROBE_DETECT_RANGE := 10.0  # HOUSE: a coasting probe is only noticed this close (B5.145 wedge-down 1/10)
const PROBE_LIFE_S := 600.0       # HOUSE: ten minutes of power, then the probe goes dead
const PROBE_SAMPLE_S := 0.5       # how often a probe sends a sensor report down its laser link
const PROBE_REPORT_HOLD := 1.5    # each report holds the contacts this long after it arrives
const AI_PROBE_AFTER_BLIND := 2   # HOUSE: the enemy launches a probe after two blind cycles in a row...
const AI_PROBE_PULSE_AFTER_S := 60.0  # ...and pulses it a minute later if still blind
const PROBE_KILL_RANGE := 60.0    # HOUSE: a ship fires a countermissile at a probe it has detected within this range
const PROBE_KILL_CHANCE := 85     # HOUSE: % chance the countermissile destroys the probe (it can fire again on a miss)
const AI_PROBE_SEEK_PULSE := 60.0 # HOUSE: an enemy probe sent toward a heard ping pulses within this many hexes of it...
const AI_PROBE_SEEK_MAX_S := 120.0 # ...or after two minutes out, whichever comes first
const AI_PING_ANSWER_DELAY := 4.0 # HOUSE: seconds an enemy crew takes to answer a ping it has heard
const SATS_PER_SHIP := 1          # HOUSE: deployable recon satellites per ship
const SAT_DETECT_RANGE := 3.0     # HOUSE: a satellite is built to hide: only noticed this close
const SAT_PULSE_COOLDOWN_S := 60.0 # HOUSE: a satellite recharges for a minute between pulses
const MINES_PER_SHIP := 1         # HOUSE: minefields each ship can lay
const MINE_PODS := 4              # HOUSE: missile pods in a field...
const MINE_POD_MISSILES := 6      # ...each firing this many normal missiles in one volley
const MINE_SENSOR_RANGE := 90.0   # HOUSE (owner): a field identifies and fires at enemies within the red ring
const MINE_DETECT_RANGE := 100.0  # HOUSE (owner: partly stealthed): found only this close (a ship: 140)
const MINE_VOLLEY_GAP := 10.0     # seconds between pods firing
const MINE_ARM_S := 10.0          # seconds after laying before the field can fire
const MINE_BASE_MQL := 5          # MQL when the laying ship's range table is unavailable
const MINE_STRIKE_MISSILES := 6   # HOUSE: missiles an enemy ship fires at a known minefield...
const MINE_POD_KILL_CHANCE := 35  # ...each wrecks a pod on this % roll
const AI_MINE_LOOKAHEAD_S := 60.0 # the enemy looks this far ahead on its course...
const AI_MINE_MARGIN := 10.0      # ...and fires on a field it expects to pass within its range plus this
const AI_DEAD_RECKON_S := 60.0    # HOUSE: the enemy projects a lost contact along its last course for at most this long
const CLASS_MASS_PATH := "res://data/class_mass.tsv"
const AI_START_EASE_CHANCE := 50 # HOUSE: % chance each enemy ship starts at ease when the sides begin out of sensor range
const AI_ESCORT_STATION := 2.0   # HOUSE: an enemy escort holds this many hexes off its ward (PD needs 3)
const AI_ESCORT_GAIN := 0.5      # how hard an escort steers back to its station
const DECOY_MIN_SALVO := 4       # HOUSE: decoys are spent automatically on salvos at least this big
const OFF_BORE_MQL_PENALTY := 2  # HOUSE: powered missiles from tubes that do not bear must turn after launch

var ecm_rows: Array = []
var active_rows: Array = []
# Every ship in the battle lives in one list; friendlies and hostiles are views of it, and
# ship_index finds any ship by id without a search. Code should loop these lists rather than
# name ships, so a battle can grow from 2v1 to dozens a side.
var fleet: Array = []
var friendlies: Array = []
var hostiles: Array = []
var ship_index: Dictionary = {}
var player_target_id := ""      # the enemy ship friendly orders aim at (click an enemy to change it)
var commander_plan := {}        # last enemy fleet commander decision (FleetCommander.plan)
var spread_spin: SpinBox        # Build 68: share of the enemy group a group volley aims to destroy
var fire_priority_option: OptionButton   # Build 263: Target Priority Doctrine selector
var fire_priority_mode: String = "balanced"
var hit_damage_sum := 0.0       # Build 68: hull damage done by penetrating missile hits so far...
var hit_damage_count := 0       # ...and how many hits, so the fire planner learns what a hit is worth
var ai_spread_note := ""        # last enemy fire spread logged (logged again only when it changes)
var perf_sim_ms := 0.0          # smoothed cost of one simulation step (performance readout)
var perf_draw_ms := 0.0         # Build 103: smoothed cost of one _draw() frame
var perf_predict_ms := 0.0      # cost of the last movement preview
var nebula_texture: ImageTexture
var star_tex_far: ImageTexture  # Build 103: baked far parallax starfield
var star_tex_near: ImageTexture # Build 103: baked near parallax starfield
var pending_log_lines := PackedStringArray()   # Build 103: frame-batched combat log buffer
var fx_spark_cursor := 0        # Build 103: O(1) ring-buffer overwrite index for fx_sparks
var fx_ring_cursor := 0         # Build 103: O(1) ring-buffer overwrite index for fx_rings
const FRAME_SIM_BUDGET_US := 10000      # Build 234: cap sim CPU at 10 ms/frame to hold 60 FPS on Apple Silicon
const CM_DECISION_INTERVAL := 0.20      # Build 105: run auto CM & auto wedge scans at 5 Hz instead of 20 Hz
const CONTACT_UPDATE_INTERVAL := 0.20   # Build 141: run full sensor/contact scans at 5 Hz instead of 20 Hz
const SIGHTING_PRUNE_INTERVAL := 5.0    # Build 141: prune expired sighting spans every 5 s
const SIGHTING_MAX_AGE_S := 60.0        # Build 141: light-speed horizon cap (600 hexes)
const REPLAY_SAMPLE_STEP := 0.25        # Build 105: sample snapshots at 4 Hz (exported at 0.5 s via EVERY=2)
var cm_decision_accum := 0.20           # triggers immediately at T+0 of every cycle
var contact_update_accum := 0.20        # triggers immediately at T+0 of every cycle
var sighting_prune_accum := 0.0
var tick_cm_kills_by_salvo: Dictionary = {}
var tick_queued_leakers: Dictionary = {}
var tick_threat_auto_cm: Dictionary = {}
var tick_threat_screen_pd: Dictionary = {}
var tick_salvos_by_target: Dictionary = {}
var tick_enemy_salvos_for_friendly: Array = []
var tick_enemy_salvos_for_hostile: Array = []
var tick_caches_valid := false
var replay_cycle_json_cache: PackedStringArray = PackedStringArray()   # Build 105: incremental full-battle export
const INTEL_PULSE_SCAN_INTERVAL := 0.20 # Build 106: throttle continuous intel relay scan to 5 Hz
var intel_pulse_accum := 0.20
var salvo_index: Dictionary = {}        # Build 106: O(1) salvo_id -> salvo lookup for _find_salvo()
var frame_detected_cache: Dictionary = {} # Build 106: per-frame enemy_id -> bool cache for _detected_ship()
var frame_detected_frame := -1
var frame_detected_sel := ""
var frame_detected_lg_size := -1
var last_roster_rows: Array = []
var last_roster_footer := ""
var last_ship_card_sig := ""
var last_salvo_card_sig := ""
# Build 117: reusable triangle-array batch buffers for CMs and missiles (zero per-entity Packed*Array allocs).
var _batch_tri_pts := PackedVector2Array()
var _batch_tri_cols := PackedColorArray()
var _batch_tri_idx := PackedInt32Array()
var formations := {}            # formation id -> {"type", "spacing", "members": [ship ids, guide first]}
var next_formation_id := 1
var formation_option: OptionButton
var formation_spacing_spin: SpinBox
var formation_preset_btn: MenuButton
var missiles: Array = []
var turn := 1
var state := "plan"              # "plan", "exec", "pause", or "over"
var pause_reason: String = ""
var cycle_t := 0.0
var game_time := 0.0
var _sim_accum := 0.0
var battle_seed := 0
var ai_cooldown := 0.0
var banner := ""
var _plain_regex: RegEx = null
var last_player_screen := Vector2.ZERO
var zoom := 1.0
var _zoom_target := -1.0
var _cam_pan_vel := Vector2.ZERO
var _cam_target_pos := Vector2.ZERO
var _cam_fly_active: bool = false
var _hitstop_left: float = 0.0
var _zoom_pulse: float = 0.0
var _roster_tween: Tween = null
var _zoom_anchor_screen := Vector2.ZERO
var estimate_strip: Control
var cms: Array = []
var next_id := 1
var next_order_id := 1
var launch_group: Array[String] = []      # the working selection: throttle, synchronized launch, and map links follow it
var start_range := DEFAULT_START_RANGE
var deploy := {"friendly": [FALCON_PATH, APOLLO_PATH], "hostile": [CHANSON_PATH], "range": DEFAULT_START_RANGE, "stakes": "ordinary"}
var battle_stakes := "ordinary"   # Build 93: "ordinary" or "must_hold"
var ship_catalog: Array = []      # every *_pilot.json under res://data, read once
var deploy_popup: Control
var deploy_options := {}          # "friendly"|"hostile" -> Array of OptionButton (one per slot)
var deploy_range_spin: SpinBox
var deploy_formation_option: OptionButton
var deploy_formation_spacing: SpinBox
var deploy_stakes_option: OptionButton
var deploy_info: RichTextLabel
var deploy_go_button: Button
var sim_speed := 1.0              # Build 132: execution speed multiplier (0.5x/1x/2x/4x/8x)
var auto_slow_enabled := true     # Build 93: drop back to 1x on new enemy ship or close incoming salvo
var _last_auto_pause_gt := -1.0   # Build 367: debounce simultaneous auto-pause triggers
var speed_option: OptionButton
var speed_btns: Dictionary = {}   # Build 132: float speed -> Button
var roster_drawer_collapsed := false
var roster_toggle_btn: Button
var auto_slow_check: CheckBox
var known_enemy_ships := {}       # Build 93: enemy ship ids already spotted this battle (for Auto 1x)
var next_link_id := 1             # Build 93: linked salvo rendezvous group id
var link_groups := {}             # Build 93: link_id -> {rv, target_id, expected, arrived_at, merged, ballistic, activation_delay}
var map_hover := Vector2(-9999, -9999)   # mouse position over the map, for hover labels
var options_missile_row: Container
var options_defense_row: Container
var campaign_panel: PanelContainer
var campaign_row: Container
var options_btn: Button
var options_tab_pages: Array = []
var options_tab_btns: Array = []
var options_tab_hint: Label
var options_active_tab: int = 0
var control_groups: Dictionary = {}       # group number -> ship keys, kept for the whole battle (Build 124: exclusive tactical fleets)
var group_names: Dictionary = {}          # Build 124: group number -> display fleet name
var group_formations: Dictionary = {}     # Build 124: group number -> formation_id (1-to-1 sync)
var group_formation_layouts: Dictionary = {}  # Build 200: group number -> {"type", "spacing"}
var group_chips: Array[Button] = []
var bridge_chatter = BridgeChatterType.new()  # Build 124: vocal ships / bridge chatter engine
var chatter_ammo_warned: Dictionary = {}      # ship_id -> bool (prevents repeated low-ammo chatter)
var chatter_hull_stage: Dictionary = {}       # ship_id -> int (0 healthy, 1 <67%, 2 <35%)
var map_overlay = MapOverlayConfigType.new(GameSettingsType.map_preset())  # Build 125: Battle map declutter config
var clear_view_active := false                # Build 125: Hotkey H toggles floating HUD panels collapsed
var clear_view_saved_min: Dictionary = {}
var map_preset_btn: Button
var ship_cad_btn: Button
var clear_view_btn: Button
var map_layer_checks: Dictionary = {}
var _frame_ship_labels: Array = []
var tactical_header: Control
var timeline_holder: PanelContainer
var timeline_strip: Control
var helm_bar_panel: PanelContainer
var arcs_pinned := false
var new_game_btn: Button
var place_panel: PanelContainer
var place_formation_option: OptionButton
var place_spacing_spin: SpinBox
var place_preset_btn: MenuButton
var place_anchor := Vector2.ZERO        # centre of the friendly deployment zone (set when placement begins)
var place_enemy_anchor := Vector2.ZERO
var drag_key := ""                      # ship being dragged during placement
var drag_last := Vector2.ZERO
var group_leads: Dictionary = {}        # control group number -> lead ship id
var new_game_armed_until := 0   # ticks (ms) until a second press confirms New game; 0 means not armed
var strike_btn: Button
var withdraw_btn: Button
var campaign = null              # CampaignState: officers, XP, drydock list, requisition points
var drydock_btn: Button
var reset_campaign_btn: Button
var wardroom_btn: Button
var wardroom_popup: PopupPanel
var wardroom_box: VBoxContainer
var wardroom_changed := false
var reset_campaign_armed_until := 0
var battle_saved := false
var strike_armed_until := 0
var strike_armed_ship := ""
var last_recall_number := 0              # for double-tap to focus a group
var last_recall_msec := 0
var box_pending := false                  # left button is down (click or marquee drag)
var box_active := false                   # the press has moved far enough to be a marquee box
var box_start := Vector2.ZERO
var box_end := Vector2.ZERO
var box_press_toggle := false             # Build 124: Cmd/Ctrl/Shift held on left-down
var box_press_remove := false             # Build 124: Alt held on left-down
var box_press_double := false             # Build 124: double-click on left-down
var last_click_ship_id := ""              # Build 124: double-click whole-group selection tracking
var last_click_ship_ms := 0
var sync_launch_enabled := true
var status_refresh_accum := 0.0
var _audio_threat_accum: float = 0.0
var _cached_live_msl_n: int = 0
# Build 387: Adaptive music sub-state & stinger tracking.
var _music_battle_shots_fired: bool = false
var _music_battle_capital_lost: bool = false
var _music_battle_capital_lost_sec: float = 0.0
var _music_last_game_time: float = -1.0
var _music_recent_4x_defeat: bool = false
var _music_recent_4x_defeat_sec: float = 0.0
var _cached_threat_close: bool = false
var _boot_initializing: bool = false
var battle_end_pending := false
var stand_down_resolve_until := -1.0
var contact_manager = ContactManagerType.new()
var beam_effects: Array = []
var laser_head_effects: Array = []   # Build 331: standoff bomb-pumped X-ray laser warhead detonations
var explosion_effects: Array = []
var ew_burst_effects: Array = []     # Build 99 (Option B): expanding violet EM interference bubbles
var escape_pods: Array = []          # Build 99 (Option A): drifting escape pod clusters from destroyed ships
var debris_pieces: Array = []        # Build 99 (Option A): tumbling wreckage debris fragments
var spotted_ship_ids := {"friendly": {}, "hostile": {}}   # Build 99 (Option C): first-contact surprise tracking   # Build 70: ship explosions being drawn
var pending_blasts: Array = []      # Build 70: blasts to resolve after this step's destruction loop
var identified_contacts: Dictionary = {}  # Build 74: enemy ship id -> best ID_* stage your sensors reached (never goes down)
var contact_numbers: Dictionary = {}      # Build 74: enemy ship id -> "Contact N" number, in order first seen
var enemy_identified: Dictionary = {}     # Build 75: your ship id -> best ID_* stage the enemy's sensors reached
var shimmer_effects: Array = []           # Build 75: sidewall / wedge shimmers after hits
var missile_trail_timer := 0.0
var fading_missile_trails: Array = []  # Build 301: lingering wakes of impacted/disarmed/intercepted salvos
var ecm_effects: Array = []
var pd_effects: Array = []
var fx_sparks: Array = []                # Build 89: light-show sparks (ECM, decoys, PD, CM kills)
var fx_rings: Array = []                 # Build 89: light-show spinning neon rings
var selected_id := -1
# Which selection the info panel follows: the most recent click, "ship" or "salvo".
# selected_id still drives countermissile targeting, so ship clicks do not clear it.
var selection_focus := "ship"
var last_px := 1.0
var last_mid_world := Vector2.ZERO
var last_mid_screen := Vector2.ZERO
var probe_check: CheckBox
var missile_type_option: OptionButton   # Build 99 (Option B): Standard / Extended / Stealth / EW / Probe
var pod_box: HBoxContainer              # Build 120 / 125: compact PODS controls (Roll Hold/Timed + Ignite Staged)
var pod_spin: SpinBox
var pod_hold_check: CheckBox
var pod_auto_check: CheckBox
var pod_roll_btn: Button
var pod_ignite_btn: Button
var _pod_ui_ship_id: String = ""
var lac_box: HFlowContainer             # Build 145 / Build 285: CLAC carrier Wing Doctrine, Launch, Recall & Recover controls
var lac_doctrine_option: OptionButton
var lac_launch_btn: Button
var lac_recall_btn: Button
var lac_recover_btn: Button
var unmask_qship_btn: Button            # Build 121: bold amber UNMASK Q-SHIP! button (visible only on disguised Q-Ships)
var overthrust_check: CheckBox          # Build 99 (Option C): Engineer Emergency Overthrust
var drive_prio_check: CheckBox          # Build 99 (Option C): Engineer Priority Impeller Repair
var dc_priority_option: OptionButton    # Build 252: 5-way Damage Control Priority selector
var dc_triage_option: OptionButton      # Build 267: 3-way Battle-Damage Triage selector
var carryover_check: CheckBox           # Build 99 (Option C): Queue maneuver for next cycle (+10s)
var ballistic_check: CheckBox
var off_bore_check: CheckBox
var wait_arc_check: CheckBox
var broadside_btn: Button
var coast_btn: Button
var maneuver_option: OptionButton
var maneuver_btn: Button
var order_list: OptionButton
var remove_order_btn: Button
var cm_posture_option: OptionButton
var cm_rules_btn: Button
var cm_reserve_spin: SpinBox
var cm_cover_check: CheckBox
var escort_check: CheckBox
var escort_pd_reserve_spin: SpinBox   # Build 96 (C5.143): % of PD held back for escort's own defense
var escort_pd_cap_spin: SpinBox       # Build 96 (C5.143): max PD kills donated per salvo (0 = all)
var auto_wedge_option: OptionButton   # Build 96: auto-defense wedge posture (Manual/Aggressive/Balanced/Cautious)
var standing_order_option: OptionButton   # Build 96: standing order (Manual/Engage/Screen/Stand off)
var standing_posture_option: OptionButton # Build 96: standing order posture (Aggressive/Balanced/Cautious)

# Maneuvers that can be queued on the time bar: [kind, menu text, short timeline tag].
const MANEUVERS := [
	["broadside", "Broadside (turn + cut drive)", "BRD"],
	["turn", "Turn to planned heading", "TRN"],
	["turn_back", "Turn back to start heading", "BACK"],
	["coast", "Cut drive (coast)", "CST"],
	["thrust", "Resume thrust", "THR"],
	["wedge_port", "Wedge: port", "W-P"],
	["wedge_starboard", "Wedge: stbd", "W-S"],
	["wedge_level", "Wedge: level", "W-0"],
]
var activation_spin: SpinBox
var sync_mode_option: OptionButton
var wedge_option: OptionButton
var impact_delay_spin: SpinBox
var tot_auto_btn: Button
var early_btn: Button
var middle_btn: Button
var late_btn: Button
var cm_spin: SpinBox
var cm_btn: Button
var selected_label: Label
var ship_card: Control
var salvo_card: Control
var time_slider: HSlider
var time_label: Label
var queue: Array = []
var preview_on := true
var cycle_event_log = CycleEventLogType.new()
var replay_history: Array = []
var event_sample_accum := 0.0
var replay_mode := false
var replay_playing := false
var replay_time := 0.0
var replay_speed := 1.0
var replay_log = null
var replay_slider: HSlider
var replay_label: Label
var replay_review_btn: Button
var replay_play_btn: Button
var replay_prev_btn: Button
var replay_next_btn: Button
var replay_start_btn: Button
var replay_end_btn: Button
var replay_exit_btn: Button
var replay_speed_option: OptionButton
var replay_cycle_option: OptionButton
var replay_event_detail: RichTextLabel
var replay_pan := Vector2.ZERO
var replay_dragging := false
var replay_reset_camera_btn: Button

var fleet_roster: FleetRosterType
var tactical_radar: TacticalRadarType
var orders_drawer_panel: PanelContainer
var show_intel_overlay: bool = true
var intel_btn: Button
var intel_overlay_check: CheckBox
var intel_briefing_panel: PanelContainer
var intel_briefing_body: RichTextLabel
var last_log_label: Label
var replay_section_panel: PanelContainer
var cm_section_panel: PanelContainer
var alert_option: OptionButton
var ping_btn: Button
var pings: Array = []           # ping wavefronts in flight (see _step_pings)
var ping_holds := {"friendly": {}, "hostile": {}}   # side -> {ship id: game time a ping track ends}
var sensor_holds := {"friendly": {}, "hostile": {}} # Build 95: side -> {ship id: [{origin, t0, t1}]} for light-speed relay
var target_history := {}                            # Build 95: ship id -> [{t, pos, facing}] for light-lagged enemy plots
var target_hist_accum := 0.0
var intel_relay_until := {}                         # Build 95: receiver key -> game time before next continuous INTEL pulse
var ai_blind_cycles := 0        # enemy cycles in a row with nothing on its sensors
# Build 81: sightings[side][target id][observer id] = [[start, end], ...] game times the observer saw it.
var sightings := {"friendly": {}, "hostile": {}}
var sighting_events: Array = []     # Build 88: [side, target id, observer id] for each sighting that began this tick
var contact_pulse_until := {}       # Build 88: "side|target|receiver" -> game time before which no new pulse is sent
var blind_aiming := false       # the next right-click sets the aim point of a blind time-bar salvo
var solo_pick := ""             # Build 82: a formation ship Option-clicked on its own (leaves at its next helm order)
var cmd_panel: VBoxContainer    # Build 82: the bottom command panel (its visible rows block map clicks)
var next_aim_point_id := 1
var demand_btn: Button
var demand_queued := false      # a demand to surrender goes out at the next commit
var pending_demand := {}        # a demand on its way (see _step_demand)
var last_demand_t := -1000.0
var enemy_refusals := 0         # demands the enemy has refused this battle
var flagship_calls_used: Dictionary = {} # Build 413 (Packet 14): 1/battle player flagship signals
var hostile_morale_shock: float = 0.0    # Build 413 (Packet 14): enemy morale-shock accumulator
var class_masses := {}          # class id -> tons (data/class_mass.tsv), loaded on first use
var probe_btn: Button
var pulse_btn: Button
var pulse_menu: PopupMenu      # Build 67: lists every probe and satellite that can pulse
var hack_btn: Button           # Build 202: satellite hacking menu (Takeover or Spoof)
var hack_menu: PopupMenu
var gravitic_pulse_check: CheckBox
var gravitic_pulse_override: bool = false
const PULSE_ALL_ID := 100000   # menu id for "all ready"; probes and satellites use their list index
var probes: Array = []          # recon probes in flight, both sides (see _step_probes)
var probe_reports: Array = []   # Build 90: in-flight laser packets from probes/satellites (survive source destruction)
var probe_known := {}           # Build 90: probe_id -> {target_id: true} so arriving packets know what is new
var next_probe_id := 1
var probe_aiming := false       # the next right-click aims a probe from the selected ship
var fire_btn: Button
var board_btn: Button           # Build 76: send Marine boarding craft
var board_aiming := false       # the next right-click picks the ship to board
var boarding_craft: Array = []  # Build 76: boarding craft in flight, both sides
var next_craft_id := 1
var craft_fire_acc := 0.0       # defensive fire at craft is rolled once a game second
var fire_aiming := false        # the next right-click picks the target for a manual salvo (Build 66)
var probe_killers: Array = []   # countermissiles in flight at probes (see _step_probe_killers)
var light_signals: Array = []   # your laser messages in flight, drawn moving at light speed (see _draw_light_signals)
var strike_notices: Array = []  # Build 77: "she has struck" messages on their way to the other side's flagship
var ai_ping_answers: Array = [] # [due time, enemy ship id, where the heard ping came from]
var sat_btn: Button
var silent_btn: Button
var ew_mode_option: OptionButton
var decoy_mode_option: OptionButton
var ai_last_seen := {}          # friendly ship id -> [position, velocity, game time] when the enemy last held it
var ai_search_point = null      # where the enemy expects your fleet before it has ever seen it (Vector2 or null)
var initial_bearing_intel: Dictionary = {}   # Build 232: intel bearing cone shown when starting out of sensor contact
var mine_btn: Button
var sweep_mine_btn: Button
var minefields: Array = []      # minefields on the map, both sides (see _step_minefields)
var mine_strikes: Array = []    # missiles in flight at minefields
var next_mine_id := 1
var thrust_slider: HSlider
var throttle_label: Label
var launch_spin: SpinBox
var launch_spin_auto_full := true   # Build 94: keep salvo spinner at full ready capacity unless player picks a lower count
var launch_spin_user_val := 0       # Build 94: last player-chosen salvo count (survives temporary 0-capacity after queuing)
var launch_btn: Button
var advanced_row: Container
var advanced_panel: PanelContainer
var flow_mode_btn: Button
var commit_btn: Button
var _continuous_periodic_accum: float = 0.0
var _last_escort_check_gt: float = -1000.0
const APPROACH_MAX_CYCLES := 48
const APPROACH_SPEED := 8.0
var to_contact_btn: Button
var approach_active := false
var approach_cycles := 0
var approach_prev_speed := 1.0
var log_box: RichTextLabel


func _ship_snapshot(ship: Dictionary) -> Dictionary:
	return {
		"id": str(ship.get("id", "unknown")),
		"name": str(ship.get("name", "Unknown")),
		"side": "hostile" if _is_hostile(ship) else "friendly",
		"pos": Vector2(ship.get("pos", Vector2.ZERO)),
		"vel": Vector2(ship.get("vel", Vector2.ZERO)),
		"facing": float(ship.get("facing", 0.0)),
		"hull": int(ship.get("hull", 0)),
		"magazine": int(ship.get("magazine", 0)),
		"cm_magazine": int(ship.get("cm_magazine", 0)),
		"alive": bool(ship.get("alive", false)),
	}


func _battle_snapshot() -> Dictionary:
	var missile_states: Array[Dictionary] = []
	for missile in missiles:
		if not bool(missile.get("dead", false)):
			missile_states.append({
				"id": int(missile.get("id", -1)),
				"pos": Vector2(missile.get("pos", Vector2.ZERO)),
				"vel": Vector2(missile.get("vel", Vector2.ZERO)),
				"n": int(missile.get("n", 0)),
				"powered": bool(missile.get("powered", true)),
				"owner": str(missile.get("owner", "")),
				"side": str(missile.get("side", "friendly")),
				"ballistic": bool(missile.get("ballistic", false)),
				"launch_time": float(missile.get("launch_time", 0.0)),
				"activation_time": float(missile.get("activation_time", 0.0)),
				"drift_velocity": Vector2(missile.get("drift_velocity", Vector2.ZERO)),
				"powered_seconds_max": float(missile.get("powered_seconds_max", 0.0)),
				"powered_seconds_remaining": float(missile.get("powered_seconds_remaining", 0.0)),
				"drive_exhausted": bool(missile.get("drive_exhausted", false)),
				"target_id": str(missile.get("target", {}).get("id", "")),
				"mql": int(missile.get("mql", 0)),
				"probe": bool(missile.get("probe", false)),
			})
	var ship_states: Array[Dictionary] = []
	ship_states.resize(fleet.size())
	for si in range(fleet.size()):
		ship_states[si] = _ship_snapshot(fleet[si])
	var craft_states: Array[Dictionary] = []
	craft_states.resize(boarding_craft.size())
	for ci in range(boarding_craft.size()):
		var c: Dictionary = boarding_craft[ci]
		craft_states[ci] = {"id": str(c["id"]), "pos": Vector2(c["pos"]), "vel": Vector2(c["vel"]), "side": str(c["side"]), "marines": int(c["marines"])}
	return {
		"game_time": game_time,
		"cycle_time": cycle_t,
		"ships": ship_states,
		"missiles": missile_states,
		"craft": craft_states,
		"friendly_contacts": contact_manager.side_snapshot("friendly", false),
		"hostile_contacts": contact_manager.side_snapshot("hostile", false),
	}


func _reset_battle_telemetry() -> void:
	battle_telemetry = BattleAarType.reset_telemetry()
	_clear_tactical_alerts()


func _side_for_ship_id(sid: String) -> String:
	for s in friendlies:
		if str(s.get("id", "")) == sid:
			return "friendly"
	for e in hostiles:
		if str(e.get("id", "")) == sid:
			return "hostile"
	return ""


func _accumulate_battle_telemetry(event_type: String, payload: Dictionary) -> void:
	if battle_telemetry.is_empty():
		_reset_battle_telemetry()
	BattleAarType.accumulate_event(self, event_type, payload)


func build_tactical_aar_bbcode(won_override: Variant = null) -> String:
	return BattleAarType.build_tactical_aar_bbcode(self, won_override)


func _show_skirmish_after_action_modal(ours: float, theirs: float) -> void:
	if strategic_result_panel == null:
		return
	if strategic_result_apply_btn != null:
		strategic_result_apply_btn.visible = false
	if strategic_result_review_btn != null:
		strategic_result_review_btn.text = "Dismiss & Review Replay"
	if strategic_result_portraits != null:
		strategic_result_portraits.visible = false
	var sc_won := (scenario_rt != null and scenario_rt.is_active() and scenario_rt.primary_status == "won")
	var sc_lost := (scenario_rt != null and scenario_rt.is_active() and scenario_rt.primary_status == "lost")
	var all_withdrew := (not _any_alive(friendlies)) and friendlies.all(func(s) -> bool: return bool(s.get("withdrawn", false)))
	# Build 412 (Packet 13): Raid & Extract Victory — destroying raid/convoy/fort objectives and extracting cleanly counts as victory.
	var raid_extract_won := _is_raid_extract_victory(all_withdrew, ours, theirs)
	var won := sc_won or raid_extract_won or ((not sc_lost) and (not _any_alive(hostiles)))
	if raid_extract_won and not sc_won:
		strategic_result_title.text = "RAID & EXTRACT VICTORY — VP %.1f vs %.1f" % [ours, theirs]
		strategic_result_title.add_theme_color_override("font_color", Color(0.45, 1.0, 0.68))
	elif won:
		strategic_result_title.text = "TACTICAL VICTORY — VP %.1f vs %.1f" % [ours, theirs]
		strategic_result_title.add_theme_color_override("font_color", Color(0.45, 1.0, 0.68))
	elif all_withdrew:
		strategic_result_title.text = "FLEET WITHDRAWN — VP %.1f vs %.1f" % [ours, theirs]
		strategic_result_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.42))
	else:
		strategic_result_title.text = "TACTICAL DEFEAT — VP %.1f vs %.1f" % [ours, theirs]
		strategic_result_title.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36))
	strategic_result_body.text = build_tactical_aar_bbcode(won)
	strategic_result_panel.visible = true
	move_child(strategic_result_panel, get_child_count() - 1)


func _record_event(event_type: String, payload: Dictionary = {}) -> void:
	_accumulate_battle_telemetry(event_type, payload)
	if cycle_event_log != null and not cycle_event_log.sealed:
		cycle_event_log.record(cycle_t, event_type, payload)


func _json_safe(value: Variant) -> Variant:
	# Build 71: numbers are rounded to 2 decimals so replay files stay small.
	if value is float:
		return snappedf(value, 0.01)
	if value is Vector2:
		return {"x": snappedf(value.x, 0.01), "y": snappedf(value.y, 0.01)}
	if value is Dictionary:
		var result := {}
		for key in value.keys():
			result[str(key)] = _json_safe(value[key])
		return result
	if value is Array:
		var result: Array = []
		for item in value:
			result.append(_json_safe(item))
		return result
	return value


# Build 71: the exported replay keeps one sample in REPLAY_EXPORT_EVERY (every 0.5 s instead of every
# 0.1 s), is written without indentation, and only the latest cycle is kept on disk. The in-game
# replay still uses every sample. A busy cycle was about 15 MB (Build 70 playtest); expect roughly 1-2 MB.
const REPLAY_EXPORT_EVERY := 2   # Build 105: with REPLAY_SAMPLE_STEP=0.25 s, every 2nd sample = 0.5 s
var replay_cleanup_done := false

# Build 98 / Build 105: pack one recorded cycle into a compact JSON-ready dictionary (0.5 s samples).
func _pack_replay_cycle(replay_record) -> Dictionary:
	return replay_ops._pack_replay_cycle(replay_record)


func _export_replay_debug(replay_record) -> void:
	replay_ops._export_replay_debug(replay_record)


func _on_export_debug_replay_requested() -> void:
	if replay_ops == null:
		if settings_ui != null:
			settings_ui.set_export_replay_status("Replay system not initialized.", false)
		return
	var res: Dictionary = replay_ops.manual_export_replay_debug()
	if settings_ui != null:
		settings_ui.set_export_replay_status(str(res.get("message", "")), bool(res.get("ok", false)))


func _ready() -> void:
	var root_vp: Viewport = get_viewport()
	if root_vp != null:
		root_vp.gui_embed_subwindows = true
	engineering_ops = EngineeringOpsType.new(self)
	boarding_ops = BoardingOpsType.new(self)
	mutiny_ops = MutinyOpsType.new(self)
	strike_ops = StrikeOpsType.new(self)
	withdraw_ops = WithdrawOpsType.new(self)
	ship_menu_ops = ShipMenuOpsType.new(self)
	enemy_fire_ops = EnemyFireOpsType.new(self)
	sensor_assets_ops = SensorAssetsOpsType.new(self)
	damage_control_ops = DamageControlOpsType.new(self)
	deployment_ops = DeploymentOpsType.new(self)
	strategic_bridge_ops = StrategicBridgeOpsType.new(self)
	wardroom_campaign_ops = WardroomCampaignOpsType.new(self)
	light_show_ops = LightShowOpsType.new(self)
	tactical_hud_ops = TacticalHudOpsType.new(self)
	ship_card_ops = ShipCardOpsType.new(self)
	countermissile_ops = CountermissileOpsType.new(self)
	scenario_rt = ScenarioRuntimeType.new(self)
	scenario_editor = ScenarioEditorOpsType.new(self)
	vector_vfx = VectorVfxType.new(self)
	titanic_vfx_layer = TitanicMultiMeshLayerType.new()
	add_child(titanic_vfx_layer)
	tactical_audio = TacticalAudioType.new(self)
	music_manager = MusicManagerType.new(self)
	beam_ops = BeamOpsType.new(self)
	pod_ops = PodOpsType.new(self)
	lac_ops = LacOpsType.new(self)
	sensor_contact_ops = SensorContactOpsType.new(self)
	terrain_ops = TacticalTerrainOpsType.new()
	tactical_map_draw_ops = TacticalMapDrawOpsType.new(self)
	replay_ops = ReplayOpsType.new(self)
	tactical_input_ops = TacticalInputOpsType.new(self)
	salvo_ops = SalvoOpsType.new(self)
	formation_ops = FormationOpsType.new(self)
	seed_battle_rng(19050001)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	ecm_rows = _load_ecm()
	active_rows = _load_active()
	_make_background()
	_build_ui()
	vector_vfx.setup_gpu_bloom()
	tactical_audio.setup()
	UiAudioType.bind_host(self)
	music_manager.setup()
	_style_checkboxes(self)
	campaign = CampaignStateType.new()
	campaign.load_from_disk()
	# Build 302: load persisted settings and initialize strategic_state before _new_game() / map_overlay sync.
	GameSettingsType.load_settings()
	GameSettingsType.apply_video_settings()
	if map_overlay != null:
		map_overlay.set_preset(GameSettingsType.map_preset())
	strategic_state = StrategicStateType.new()
	_sync_audio_volume_from_settings()
	_sync_auto_pause_from_settings()
	deployment_ops._restore_deploy()
	_boot_initializing = true
	_new_game()
	_boot_initializing = false
	# Build 91: fit/maximize inside the usable desktop rect (checked immediately and after OS decorations settle).
	call_deferred("_fit_window_to_screen")
	get_tree().create_timer(0.2).timeout.connect(_fit_window_to_screen)
	# Build 341: Automated Watch & Learn Guided Showcase Director + Overlay.
	showcase_director = ShowcaseDirectorType.new()
	showcase_overlay = ShowcaseOverlayType.new()
	showcase_overlay.continue_pressed.connect(_on_showcase_continue)
	showcase_overlay.take_command_pressed.connect(_on_showcase_take_command)
	showcase_overlay.pause_toggle_pressed.connect(_on_showcase_pause_toggle)
	showcase_overlay.speed_toggle_pressed.connect(_on_showcase_speed_toggle)
	showcase_overlay.exit_pressed.connect(_on_showcase_exit)
	add_child(showcase_overlay)
	# Build 108/110/121: boot into the Main Menu Launcher.
	strategic_ui = StrategicMapUIType.new()
	strategic_ui.set_build_label(BUILD_LABEL)
	if tactical_audio != null:
		strategic_ui.set_audio_engine(tactical_audio)
	if music_manager != null:
		strategic_ui.set_music_manager(music_manager)
	strategic_ui.command_battle_requested.connect(strategic_bridge_ops._start_strategic_battle)
	strategic_ui.main_menu_requested.connect(strategic_bridge_ops._open_main_menu)
	strategic_ui.settings_requested.connect(strategic_bridge_ops._open_settings)
	strategic_ui.pause_menu_requested.connect(func() -> void: strategic_bridge_ops._open_pause_menu("strategic"))
	strategic_ui.quick_tactical_requested.connect(strategic_bridge_ops._on_pause_menu_quick_skirmish)
	add_child(strategic_ui)
	main_menu_ui = MainMenuOverlayType.new(BUILD_LABEL)
	main_menu_ui.new_campaign_requested.connect(strategic_bridge_ops._on_menu_new_strategic_campaign)
	main_menu_ui.continue_campaign_requested.connect(strategic_bridge_ops._on_menu_continue_strategic_campaign)
	main_menu_ui.settings_requested.connect(strategic_bridge_ops._open_settings)
	main_menu_ui.exit_requested.connect(strategic_bridge_ops._on_pause_menu_exit)
	main_menu_ui.palette_changed.connect(_on_ui_palette_changed)
	main_menu_ui.quick_tactical_requested.connect(func() -> void:
		main_menu_ui.visible = false
		active_strategic_encounter.clear()
		if strategic_return_btn != null:
			strategic_return_btn.visible = false
		selected_scenario = {}
		deployment_ops._on_deploy_pressed()
	)
	main_menu_ui.scenario_launch_requested.connect(func(sc: Dictionary) -> void:
		main_menu_ui.visible = false
		active_strategic_encounter.clear()
		if strategic_return_btn != null:
			strategic_return_btn.visible = false
		strategic_bridge_ops._start_scenario_battle(sc)
	)
	main_menu_ui.scenario_customize_requested.connect(func(sc: Dictionary) -> void:
		main_menu_ui.visible = false
		active_strategic_encounter.clear()
		if strategic_return_btn != null:
			strategic_return_btn.visible = false
		selected_scenario = sc.duplicate(true)
		deployment_ops._on_deploy_pressed()
		if deploy_override_fleets_check != null:
			deploy_override_fleets_check.button_pressed = true
	)
	main_menu_ui.scenario_editor_requested.connect(func() -> void:
		main_menu_ui.visible = false
		active_strategic_encounter.clear()
		if scenario_editor != null:
			scenario_editor.open({})
	)
	add_child(main_menu_ui)
	pause_menu_ui = PauseMenuOverlayType.new()
	pause_menu_ui.save_requested.connect(strategic_bridge_ops._on_pause_menu_save)
	pause_menu_ui.load_requested.connect(strategic_bridge_ops._on_pause_menu_load)
	pause_menu_ui.load_prebattle_requested.connect(strategic_bridge_ops._on_pause_menu_load_prebattle)
	pause_menu_ui.save_battle_requested.connect(strategic_bridge_ops._on_pause_menu_save_battle)
	pause_menu_ui.load_battle_requested.connect(strategic_bridge_ops._on_pause_menu_load_battle)
	pause_menu_ui.save_browser_requested.connect(strategic_bridge_ops._open_save_browser)
	pause_menu_ui.settings_requested.connect(strategic_bridge_ops._open_settings)
	pause_menu_ui.glossary_requested.connect(func() -> void: open_glossary())
	pause_menu_ui.quick_skirmish_requested.connect(strategic_bridge_ops._on_pause_menu_quick_skirmish)
	pause_menu_ui.main_menu_requested.connect(strategic_bridge_ops._on_pause_menu_main_menu)
	pause_menu_ui.exit_requested.connect(strategic_bridge_ops._on_pause_menu_exit)
	add_child(pause_menu_ui)
	settings_ui = SettingsOverlayType.new()
	settings_ui.scale_changed.connect(func(_s: float) -> void: strategic_bridge_ops._apply_ui_text_scale())
	settings_ui.sfx_volume_changed.connect(func(_v: float) -> void: _sync_audio_volume_from_settings())
	settings_ui.audio_volumes_changed.connect(_sync_audio_volume_from_settings)
	if music_manager != null:
		settings_ui.bind_music_manager(music_manager)
	settings_ui.map_preset_changed.connect(_on_map_preset_changed)
	settings_ui.backdrop_intensity_changed.connect(func(_m: String) -> void: queue_redraw())
	settings_ui.ship_cad_changed.connect(func(_enabled: bool) -> void:
		_sync_map_overlay_ui()
		queue_redraw()
	)
	settings_ui.palette_changed.connect(_on_ui_palette_changed)
	settings_ui.colorblind_changed.connect(func(_m: String) -> void: _on_ui_palette_changed(GameSettingsType.ui_palette()))
	settings_ui.radio_subtitles_changed.connect(func(on: bool) -> void:
		if not on and radio_subtitle_banner != null:
			radio_subtitle_banner.clear_subtitle()
	)
	settings_ui.hotkeys_changed.connect(func() -> void:
		_update_status()
		queue_redraw()
	)
	settings_ui.auto_pause_changed.connect(_sync_auto_pause_from_settings)
	settings_ui.tactical_flow_changed.connect(_on_tactical_flow_changed)
	settings_ui.video_settings_changed.connect(func() -> void:
		GameSettingsType.apply_video_settings()
		if vector_vfx != null and vector_vfx.ship_3d_layer != null:
			vector_vfx.ship_3d_layer.set_msaa_level(GameSettingsType.msaa_3d())
		queue_redraw()
	)
	settings_ui.export_debug_replay_requested.connect(_on_export_debug_replay_requested)
	settings_ui.closed.connect(_sync_audio_volume_from_settings)
	add_child(settings_ui)
	radio_subtitle_banner = RadioSubtitleBannerType.new()
	add_child(radio_subtitle_banner)
	glossary_ui = GlossaryOverlayType.new()
	add_child(glossary_ui)
	save_browser_ui = SaveBrowserOverlayType.new()
	save_browser_ui.save_slot_requested.connect(strategic_bridge_ops._on_save_browser_save_slot)
	save_browser_ui.load_slot_requested.connect(strategic_bridge_ops._on_save_browser_load_slot)
	add_child(save_browser_ui)
	transition_overlay = TacticalTransitionOverlayType.new()
	add_child(transition_overlay)
	call_deferred("_apply_ui_text_scale")
	call_deferred("_open_main_menu")


# Build 91: ensure the entire 1080p viewport sits inside the OS usable desktop rect so Turn 1 movement
# controls (Thrust, Maneuvers, Remove), Replay, and Messages are never clipped off the bottom edge.
func _fit_window_to_screen() -> void:
	var win := get_window()
	if win == null or win.mode != Window.MODE_WINDOWED:
		return
	var usable := DisplayServer.screen_get_usable_rect(win.current_screen)
	if usable.size.x <= 0 or usable.size.y <= 0:
		return
	var deco := win.get_size_with_decorations() - win.size
	var pad_x := maxi(0, deco.x)
	var pad_y := maxi(64, deco.y)
	var cur_sz := win.size
	if cur_sz.y + pad_y > usable.size.y or cur_sz.x + pad_x > usable.size.x:
		win.mode = Window.MODE_MAXIMIZED
		return
	var fit_sz := win.size
	var cur_pos := win.position
	var min_x := usable.position.x
	var min_y := usable.position.y + maxi(0, deco.y)
	var max_pos_x := maxi(min_x, usable.end.x - fit_sz.x)
	var max_pos_y := maxi(min_y, usable.end.y - fit_sz.y)
	var clamped := Vector2i(clampi(cur_pos.x, min_x, max_pos_x), clampi(cur_pos.y, min_y, max_pos_y))
	if clamped != cur_pos:
		win.position = clamped


# Build 82: every checkbox gets a white outlined box (the default dark one was hard to see).
func _checkbox_icon(checked: bool, alpha: float) -> ImageTexture:
	var n := 18
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var edge := Color(1, 1, 1, alpha)
	var fill := Color(0.45, 0.85, 1.0, alpha)
	for i in range(n):
		for w in range(2):
			img.set_pixel(i, w, edge)
			img.set_pixel(i, n - 1 - w, edge)
			img.set_pixel(w, i, edge)
			img.set_pixel(n - 1 - w, i, edge)
	if checked:
		for x in range(5, n - 5):
			for y in range(5, n - 5):
				img.set_pixel(x, y, fill)
	return ImageTexture.create_from_image(img)


func _style_checkboxes(node: Node) -> void:
	var icons := {
		"unchecked": _checkbox_icon(false, 0.95), "checked": _checkbox_icon(true, 1.0),
		"unchecked_disabled": _checkbox_icon(false, 0.35), "checked_disabled": _checkbox_icon(true, 0.4)}
	var stack: Array = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CheckBox:
			for key in icons.keys():
				(n as CheckBox).add_theme_icon_override(key, icons[key])
		stack.append_array(n.get_children())


func _make_background() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in range(420):
		stars.append({"x": rng.randf(), "y": rng.randf(), "d": rng.randf_range(0.2, 1.0), "r": rng.randf_range(0.4, 1.5)})
	var tints := [Color(0.5, 0.2, 0.7), Color(0.2, 0.4, 0.8), Color(0.7, 0.3, 0.3), Color(0.2, 0.6, 0.6)]
	for i in range(6):
		nebulae.append({"x": rng.randf(), "y": rng.randf(), "r": rng.randf_range(0.18, 0.4), "c": tints[i % tints.size()]})


func seed_battle_rng(seed_val: int) -> void:
	var s: int = absi(seed_val)
	if s == 0:
		s = 19050001
	battle_seed = s
	damage_rng.seed = s
	if vector_vfx != null:
		vector_vfx.set_battle_seed(s)


func _derive_battle_seed(explicit_seed: int = 0) -> int:
	if explicit_seed != 0:
		return absi(explicit_seed)
	if not active_strategic_encounter.is_empty():
		var st_day: int = int(floor(float(strategic_state.day_float))) if strategic_state != null else 0
		var st_rng_state: int = int(strategic_state.rng.state) if (strategic_state != null and strategic_state.rng != null) else 0
		var key: String = "%s|%s|%s|%d|%d" % [
			str(active_strategic_encounter.get("system_id", "")),
			str(active_strategic_encounter.get("player_fleet_id", "")),
			str(active_strategic_encounter.get("hostile_fleet_id", "")),
			st_day,
			st_rng_state,
		]
		return absi(key.hash())
	if not selected_scenario.is_empty():
		var sc_key: String = "sc|%s|%d" % [str(selected_scenario.get("id", "")), int(Time.get_unix_time_from_system())]
		return absi(sc_key.hash())
	return absi(int(Time.get_ticks_usec()) ^ int(Time.get_unix_time_from_system()))


func _new_game(explicit_seed: int = 0) -> void:
	pause_reason = ""
	flagship_calls_used = {}
	hostile_morale_shock = 0.0
	_continuous_periodic_accum = 0.0
	_last_escort_check_gt = -1000.0
	if showcase_director != null:
		showcase_director.reset()
		if showcase_overlay != null:
			showcase_overlay.sync(showcase_director.status(), sim_speed)
	BattleStateType.reset_host(self)
	seed_battle_rng(_derive_battle_seed(explicit_seed))
	if log_box != null:
		log_box.clear()
	start_range = float(deploy.get("range", DEFAULT_START_RANGE))
	battle_stakes = str(deploy.get("stakes", "ordinary"))
	_build_fleet()
	_prewarm_fleet_3d_models(fleet)
	active_friendly_admiral = {}
	active_hostile_admiral = {}
	if campaign == null:
		campaign = CampaignStateType.new()
		campaign.load_from_disk()
	var sc_grade_presets: Dictionary = selected_scenario.get("side_grade_presets", {}) as Dictionary
	for s in fleet:
		var side_k_g: String = "hostile" if _is_hostile(s) else "friendly"
		var grade_pre: Dictionary = sc_grade_presets.get(side_k_g, {}) as Dictionary
		if grade_pre.is_empty():
			grade_pre = wardroom_campaign_ops._campaign_preset(s)
		_roll_grades(s, grade_pre)
		s["alert"] = "high"
		# HOUSE: an enemy that starts out of sensor range may not know you are coming.
		if _is_hostile(s) and start_range > PASSIVE_SHIP_RANGE and damage_rng.randi_range(1, 100) <= AI_START_EASE_CHANCE:
			s["alert"] = "ease"
		s["stamina"] = 100.0
		s["ping_queued"] = false
		s["last_ping_t"] = -1000.0
		var s_ship_data: Dictionary = s.get("data", {}) as Dictionary
		var s_is_scout: bool = bool(s_ship_data.get("is_manned_scout", false)) or str(s_ship_data.get("type", "")) == "SC"
		s["probes_left"] = PROBES_PER_SHIP + 2 if s_is_scout else PROBES_PER_SHIP
		s["probe_queued"] = false
		s["fire_queued"] = false
		s["fire_target_id"] = ""
		s["sats_left"] = SATS_PER_SHIP
		s["sat_queued"] = false
		s["mines_left"] = MINES_PER_SHIP
		s["mine_queued"] = false
		# Build 76: Marines and boarding craft (from the crew data; small ships carry none).
		s["marines_aboard"] = int(s["data"].get("crew", {}).get("marines", 0))
		s["craft_left"] = BoardingType.craft_for(int(s["marines_aboard"]))
		s["defenders_left"] = -1.0
		s["board_queued"] = false
		s["board_target_id"] = ""
		s.erase("boarding")
		s["captured"] = false
		SilentRunningType.reset(s)
		StealthType.reset(s)
		s["sidewalls_down"] = false
	engineering_ops._assign_engineering_stores()
	# Build 76: say which of your ships carry boarding craft.
	var craft_parts := PackedStringArray()
	for s in friendlies:
		craft_parts.append("%s %d (%d Marines)" % [s["name"], int(s["craft_left"]), int(s["marines_aboard"])])
	if not craft_parts.is_empty():
		_log("[color=gray]Boarding craft (one per %d Marines): %s.[/color]" % [BoardingType.MARINES_PER_CRAFT, ", ".join(craft_parts)])
	# Build 71: a class with no missile range bands fires at MQL 99 (can't hit). Say so up front.
	var no_bands := PackedStringArray()
	for s in fleet:
		if (s["data"].get("range_bands", []) as Array).is_empty() and int(s.get("magazine", 0)) > 0:
			var cname := str(s["data"].get("class_id", s["name"]))
			if not no_bands.has(cname):
				no_bands.append(cname)
	if not no_bands.is_empty():
		call_deferred("_log", "[color=orange]Data warning: %s ha%s no missile range bands (range_bands) in the ship data, so their missiles launch at MQL 99 and can't hit.[/color]" % [", ".join(no_bands), "s" if no_bands.size() == 1 else "ve"])
	BattleStateType.init_fleet_subsystems(self)
	if replay_cycle_option != null:
		replay_cycle_option.clear()
		replay_cycle_option.add_item("No cycles")
		replay_cycle_option.disabled = true
	selected_ship = str(_flagship().get("id", ""))
	player_target_id = str((hostiles[0] as Dictionary).get("id", "")) if not hostiles.is_empty() else ""
	deployment_ops._deploy_start_formation()
	_init_default_control_group()
	_ai_form_up(true)
	launch_spin_auto_full = true
	launch_spin_user_val = 0
	_sync_launch_spin(_current_launch_capacity(), true)
	thrust_slider.value = 0
	time_slider.value = 0.0
	probe_check.button_pressed = false
	ballistic_check.button_pressed = false
	if off_bore_check != null:
		strike_armed_until = 0
		strike_btn.text = "Strike colors..."
		off_bore_check.button_pressed = false
		wait_arc_check.button_pressed = true
	if options_btn != null:
		options_btn.set_pressed_no_signal(false)
	if tactical_hud_ops != null:
		tactical_hud_ops.close_orders_drawer()
	if options_frame != null:
		options_frame.visible = false
	activation_spin.value = 10.0
	if sync_mode_option != null:
		sync_mode_option.select(0)
	if impact_delay_spin != null:
		impact_delay_spin.value = 20.0
	wardroom_campaign_ops._campaign_load_ships()
	_assign_captains()
	if scenario_rt != null:
		scenario_rt.load_scenario(selected_scenario)
		scenario_rt.apply_after_fleet_build()
	sensor_assets_ops._load_map_satellites()
	_log("[b]Planning.[/b] Range %d. Choose heading (click the wheel), thrust, and salvo, then commit 10 seconds." % _range())
	for s in friendlies:
		_log("\n[b]%s wardroom[/b]  [color=gray](adjusted cost %.0f points)[/color]\n%s\n    Traits: %s" % [s["name"], _adjusted_cost(s), wardroom_campaign_ops._roster_text(s), _traits_text(s.get("traits", []))])
	_log("Campaign: battle %d, %d requisition points." % [int(campaign.data.get("battles", 0)) + 1, int(campaign.data.get("requisition", 0))])
	# Enemy grades stay hidden until the battle ends.
	_log("Enemy: %d ship%s. Crew quality unknown." % [hostiles.size(), "" if hostiles.size() == 1 else "s"])
	BattleStateType.rebuild_spatial_grids(self)
	BattleStateType.init_terrain_for_battle(self)
	_update_contacts(0.01)
	_init_initial_bearing_intel()
	_update_status()
	queue_redraw()


func _init_initial_bearing_intel(dir_plan: Dictionary = {}, enc: Dictionary = {}) -> void:
	initial_bearing_intel = {"cleared": true}
	var any_detected := false
	var h_sum := Vector2.ZERO
	var h_n := 0
	for hs_item in hostiles:
		var hs: Dictionary = hs_item
		if not bool(hs.get("alive", false)):
			continue
		if bool(_detected_ship(hs)):
			any_detected = true
			break
		h_sum += Vector2(hs["pos"])
		h_n += 1
	if any_detected or h_n == 0:
		return
	var f_sum := Vector2.ZERO
	var f_n := 0
	for fs_item in friendlies:
		var fs: Dictionary = fs_item
		if bool(fs.get("alive", false)):
			f_sum += Vector2(fs["pos"])
			f_n += 1
	if f_n == 0:
		return
	var f_c: Vector2 = f_sum / float(f_n)
	var h_c: Vector2 = h_sum / float(h_n)
	var delta: Vector2 = h_c - f_c
	var true_dist: float = delta.length()
	if true_dist < 8.0:
		return
	var rng_i := RandomNumberGenerator.new()
	rng_i.seed = hash("%d:%d:%d" % [roundi(f_c.x), roundi(h_c.x), h_n])
	var scale_tier: String = str(dir_plan.get("scale_tier", "deep_space" if true_dist >= 210.0 else ("mid_system" if true_dist >= 145.0 else "close_orbit")))
	var half_deg: float = 16.0 if scale_tier == "deep_space" else (13.0 if scale_tier == "mid_system" else 10.0)
	var intel_mode := "standard"
	if bool(enc.get("caught_off_guard", false)):
		half_deg = 26.0
		intel_mode = "ambushed"
	elif str(enc.get("surprise_tier", "prepared")) == "unaware":
		half_deg = 7.0
		intel_mode = "ambush"
	elif str(enc.get("surprise_tier", "prepared")) == "alerted":
		half_deg = 10.0
	var jitter_rad: float = deg_to_rad(rng_i.randf_range(-half_deg * 0.45, half_deg * 0.45))
	var est_range: float = roundf((true_dist * rng_i.randf_range(0.92, 1.08)) / 10.0) * 10.0
	initial_bearing_intel = {
		"cleared": false,
		"bearing": delta.angle() + jitter_rad,
		"half_angle": deg_to_rad(half_deg),
		"est_range": maxf(40.0, est_range),
		"scale_tier": scale_tier,
		"mode": intel_mode,
	}


# ---------- setup (delegated to scripts/ui/tactical_hud_ops.gd, Build 162) ----------

const CMD_ICON_PX := 20
const CMD_QUEUED_COL := Color(1.0, 0.76, 0.28)
const CMD_SILENT_COL := Color(0.72, 0.62, 1.0)
const ALERT_LAMP := {"action": Color(1.0, 0.38, 0.3), "high": Color(1.0, 0.76, 0.28), "ease": Color(0.5, 1.0, 0.6)}


func _icon(icon_name: String) -> ImageTexture:
	return tactical_hud_ops._icon(icon_name)


func _tint_button(btn: Button, tint: Color) -> void:
	tactical_hud_ops._tint_button(btn, tint)


func _build_ui() -> void:
	tactical_hud_ops._build_ui()


func _is_safe_data_path(path: String, expected_suffix: String = "") -> bool:
	var p := path.strip_edges()
	if p == "" or p.contains("..") or p.contains("\\"):
		return false
	if not p.begins_with("res://data/"):
		return false
	if expected_suffix != "":
		return p.ends_with(expected_suffix)
	return p.ends_with("_pilot.json") or p.ends_with(".csv")


func _load_json(path: String) -> Dictionary:
	if path.begins_with("custom:") and strategic_state != null:
		var did := path.trim_prefix("custom:")
		if strategic_state.custom_designs.has(did):
			var cd: Dictionary = strategic_state.custom_designs[did]
			var emp: Dictionary = strategic_state.empires.get(str(cd.get("faction", strategic_state.player_faction)), {})
			return ShipDesignerType.build_tactical_data(cd, emp)
		_log("[color=orange]Custom design '%s' missing; falling back to Apollo-class CL hull.[/color]" % did)
		path = APOLLO_PATH
	var real := _resolve(path, "_pilot.json")
	var f: FileAccess = null
	if real != "" and _is_safe_data_path(real, "_pilot.json"):
		f = FileAccess.open(real, FileAccess.READ)
	if f == null:
		_log("[color=red]Could not find %s in the project.[/color]" % path.get_file())
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		_log("[color=red]Bad JSON in %s[/color]" % real)
		return {}
	return parsed


func _find_file(fname: String, dir: String = "res://data") -> String:
	if fname == "" or fname.contains("..") or fname.contains("/") or fname.contains("\\"):
		return ""
	var da := DirAccess.open(dir)
	if da == null:
		return ""
	da.list_dir_begin()
	var entry := da.get_next()
	while entry != "":
		if not entry.begins_with("."):
			var full := dir.path_join(entry)
			if da.current_is_dir():
				var found := _find_file(fname, full)
				if found != "":
					da.list_dir_end()
					return found
			elif entry == fname:
				da.list_dir_end()
				return full
		entry = da.get_next()
	da.list_dir_end()
	return ""


func _resolve(path: String, expected_suffix: String = "") -> String:
	var p := path.strip_edges()
	if p == "" or p.contains("..") or p.contains("\\"):
		return ""
	if p.begins_with("res://data/"):
		if not _is_safe_data_path(p, expected_suffix):
			return ""
		if FileAccess.file_exists(p):
			return p
		var found_moved := _find_file(p.get_file(), "res://data")
		return found_moved if _is_safe_data_path(found_moved, expected_suffix) else ""
	# Bare filenames (e.g. hit_location.file = "pegasus_hit_location.csv") are searched strictly inside res://data/.
	if p.contains("/") or p.contains(":"):
		return ""
	var found := _find_file(p, "res://data")
	return found if _is_safe_data_path(found, expected_suffix) else ""


func _load_csv_rows(path: String) -> Array:
	var rows: Array = []
	var real := _resolve(path, ".csv")
	var f: FileAccess = null
	if real != "" and _is_safe_data_path(real, ".csv"):
		f = FileAccess.open(real, FileAccess.READ)
	if f == null:
		push_error("Missing table: " + path)
		return rows
	var first := true
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line == "":
			continue
		if first:
			first = false
			continue
		rows.append(line.split(","))
	return rows


func _load_ecm() -> Array:
	return DefenseResolverType.parse_ecm_rows(_load_csv_rows(ECM_CSV))


func _load_active() -> Array:
	return DefenseResolverType.parse_active_rows(_load_csv_rows(ACTIVE_CSV))


func _make_ship(path: String, pos: Vector2, facing: float) -> Dictionary:
	var data := _load_json(path)
	var ammo := {}
	var total_launchers := 0
	var magazine := 0
	var shot_size := 4
	var first := true
	for mname in data.get("mounts", {}).keys():
		var m: Dictionary = data["mounts"][mname]
		var launchers := int(m.get("missile_launchers", m.get("missile_box_launchers", 0)))
		var dots := 12
		if m.has("magazine") and m["magazine"].has("dots"):
			dots = int(m["magazine"]["dots"])
		if m.has("magazine") and m["magazine"].has("missile_size") and first:
			shot_size = int(m["magazine"]["missile_size"])
		first = false
		ammo[mname] = dots
		total_launchers += launchers
		magazine += launchers * dots
	var top_thrust := 1
	var speed_factor := _tonnage_speed_factor(_ship_tons({"data": data}))
	var track = data.get("movement", {}).get("max_thrust_track", [1])
	if track.size() > 0:
		top_thrust = int(track[0])
	var pd_boxes: Array = []
	for mount_name in data.get("mounts", {}).keys():
		var mount: Dictionary = data["mounts"][mount_name]
		for pd_value in mount.get("pd_track", []):
			pd_boxes.append({"id": "pd-%02d" % (pd_boxes.size() + 1), "mount": str(mount_name), "power": DefenseResolverType.parse_fraction_any(pd_value), "ready_at": 0.0})
	pd_boxes.sort_custom(func(a, b) -> bool: return float(a["power"]) > float(b["power"]))
	var launcher_boxes: Array = []
	for launcher_index in range(total_launchers):
		launcher_boxes.append({"id": "tube-%02d" % (launcher_index + 1), "ready_at": 0.0})
	var cm_count := 100
	var totals: Dictionary = data.get("magazines_total", {})
	# Each mount keeps its own magazine (launchers x salvo dots), so one side can run dry first.
	var mount_mags := {}
	for mname in data.get("mounts", {}).keys():
		var mount_launchers := int(data["mounts"][mname].get("missile_launchers", data["mounts"][mname].get("missile_box_launchers", 0)))
		if mount_launchers > 0:
			mount_mags[mname] = mount_launchers * int(ammo[mname])
	if totals.has("anti_ship_missiles"):
		# An explicit ship total wins; spread it over the mounts in proportion to their size.
		var explicit_total := int(totals["anti_ship_missiles"])
		var derived := maxi(1, magazine)
		var assigned := 0
		var keys := mount_mags.keys()
		for i in range(keys.size()):
			var share := explicit_total - assigned if i == keys.size() - 1 else int(round(float(mount_mags[keys[i]]) * explicit_total / derived))
			mount_mags[keys[i]] = maxi(0, share)
			assigned += maxi(0, share)
		magazine = explicit_total
	if totals.has("countermissiles"):
		cm_count = int(totals["countermissiles"])
	var ship_id := path.get_file().trim_suffix("_pilot.json")
	var ship := {
		"id": ship_id,
		"intel": 0,
		"cm_magazine": cm_count,
		"cm_magazine_max": cm_count,
		"name": data.get("name", path.get_file()),
		"data": data,
		"hull": int(data.get("hull_boxes", 100)),
		"hull_max": int(data.get("hull_boxes", 100)),
		"max_accel": top_thrust * 0.05 * speed_factor,        # HOUSE: hexes per second squared
		"max_speed": top_thrust * 1.15 * speed_factor,        # Build 226: lifted 2.3x for Honorverse fast-pass runs
		"pos": pos,
		"vel": Vector2.ZERO,
		"facing": facing,
		"plan_facing": facing,
		"plan_thrust": 0.0,
		"coast": false,
		"cm_posture": "standard",
		"cm_reserve": 0,
		"cm_cover": false,
		"cm_table": CmPlannerType.default_custom_table(),
		"overthrust_streak": 0,
		"escort_partner": false,
		"escort_ok": false,
		"escort_pd_reserve": 0,
		"escort_pd_cap": 0,
		"auto_wedge": "manual",
		"standing_order": "none",
		"standing_posture": "balanced",
		"standing_fired_cycle": -1,
		"magazine": magazine,
		"magazine_max": magazine,
		"total_launchers": total_launchers,
		"missile_size": shot_size,
		"alive": true,
		"hit_grid": _load_hit_grid_object(data),
		"damage_state": null,
		"launchers_lost": 0,
		"pd_boxes": pd_boxes,
		"pd_lost": {},
		"pd_mount_ready": {},
		"ecm_ready_at": 0.0,
		"ecm_recent": [],
		"ew_mode": "passive",
		"dc_priority": "balanced",
		"cm_ready_at": 0.0,
		"beam_ready_at": 0.0,
		"launcher_boxes": launcher_boxes,
		"mount_mags": mount_mags,
		"destroyed": false,
		"si_hits": 0,
		"sidewall_lost": {},
		"wedge_side": "",        # broadside the wedge currently covers: "", "port" or "starboard"
		"wedge_target": "",      # where the helm is rolling the wedge to
		"wedge_roll_left": 0.0,  # game seconds until the roll completes
		"aim_mode": "",          # Build 329: "", "drive" (AIM: DRV), or "weapons" (AIM: WPN)
		"bow_wall_capable": int(data.get("era", 1)) >= 2 or int(data.get("pod_roll_rate", 0)) > 0 or int(data.get("lac_launch_rate", 0)) > 0 or str(data.get("faction", "")).to_lower() == "grayson",
		"bow_wall": int(data.get("era", 1)) >= 2 or int(data.get("pod_roll_rate", 0)) > 0 or int(data.get("lac_launch_rate", 0)) > 0 or str(data.get("faction", "")).to_lower() == "grayson",
		"stern_wall": false,
		"wedge_interpose": false,
		"interpose_target_id": "",
	}
	if pod_ops != null:
		pod_ops.init_ship_pods(ship, data)
	if lac_ops != null:
		lac_ops.init_ship_lacs(ship, data)
	QShipOpsType.init_ship_qship(ship, data, true)
	return ship


func _load_hit_grid_object(data: Dictionary):
	var hl: Dictionary = data.get("hit_location", {})
	# Build 82: a table written straight into the pilot JSON ("rows": [{"roll": "2-3", "cells": [...]}])
	# needs no separate CSV file.
	if hl.has("rows"):
		return _hit_grid_from_rows(hl["rows"], str(data.get("class_id", "?")))
	var configured := str(hl.get("file", ""))
	if configured.is_empty():
		return null
	var path := _resolve(configured, ".csv")
	if path == "" or not _is_safe_data_path(path, ".csv"):
		push_warning("Hit-location table %s not found or invalid for %s; it uses simple damage." % [configured, str(data.get("name", "?"))])
		return null
	var grid = HitLocationGridType.load_from_csv(path)
	for warning in grid.warnings:
		push_warning(warning)
	if not grid.is_valid():
		push_warning("Hit-location table is incomplete: %s" % path)
	return grid


# Build 82/117: validated hit-location grid from inline pilot JSON rows (bounds clamped to 2..20).
func _hit_grid_from_rows(rows: Array, class_id: String):
	var grid = HitLocationGridType.from_rows(rows, class_id)
	for warning in grid.warnings:
		push_warning(warning)
	if not grid.is_valid():
		push_warning("Hit-location rows are incomplete for %s" % class_id)
	return grid


func _load_hit_grid(data: Dictionary) -> Array:
	var hl: Dictionary = data.get("hit_location", {})
	if hl.has("rows"):
		var inline_rows: Array = []
		for row in hl["rows"]:
			var cells: Array = []
			for cell in (row as Dictionary).get("cells", []):
				if str(cell).strip_edges() != "":
					cells.append(str(cell).strip_edges())
			inline_rows.append({"label": str((row as Dictionary).get("roll", "")), "cells": cells})
		return inline_rows
	var fname: String = str(hl.get("file", ""))
	if fname == "":
		return []
	var rows: Array = []
	for cells in _load_csv_rows(fname.get_file() if fname.contains("/") else "res://data/" + fname):
		var label: String = cells[0]
		var entries: Array = []
		for i in range(1, cells.size()):
			if cells[i].strip_edges() != "":
				entries.append(cells[i].strip_edges())
		rows.append({"label": label, "cells": entries})
	return rows


func _roll_location(ship: Dictionary) -> String:
	var grid = ship.get("hit_grid")
	if grid == null:
		return "hull"
	return str(grid.roll_location(damage_rng)["code"])


# ---------- the fleet: every ship, both sides ----------

const MAX_SHIPS_PER_SIDE := 48       # Build 140: Titanic Fleet Fights (up to 48v48 Walls of Battle)
const DEPLOY_LIST_HEIGHT := 300.0    # pixels of slot list per side before it scrolls
const FORMATION_SPACING := 12.0      # hexes between ships in a starting line abreast
const WALL_RANK_SIZE := 10           # Build 140: max ships per rank before stacking into multi-rank Wall of Battle
const WALL_RANK_DEPTH := 16.0        # Build 140: hex depth between echeloned Wall of Battle ranks


# Builds both sides from the deployment choice. Up to 10 ships deploy in a single line abreast;
# larger Titanic fleets (>10 ships) deploy in a staggered multi-rank Honorverse Wall of Battle.
func _build_fleet() -> void:
	fleet = []
	friendlies = []
	hostiles = []
	ship_index = {}
	for side in ["friendly", "hostile"]:
		var paths: Array = deploy.get(side, [])
		var n_total := paths.size()
		var per_rank := WALL_RANK_SIZE if n_total > WALL_RANK_SIZE else maxi(1, n_total)
		for i in range(n_total):
			var rank_idx := i / per_rank
			var col_idx := i % per_rank
			var rank_count := mini(per_rank, n_total - rank_idx * per_rank)
			var stagger := (FORMATION_SPACING * 0.45) if (rank_idx % 2 == 1) else 0.0
			var y_off := (float(col_idx) - float(rank_count - 1) / 2.0) * FORMATION_SPACING + stagger
			var x_pos := -float(rank_idx) * WALL_RANK_DEPTH if side == "friendly" else (start_range + float(rank_idx) * WALL_RANK_DEPTH)
			var pos := Vector2(x_pos, y_off)
			var s := _make_ship(str(paths[i]), pos, 0.0 if side == "friendly" else PI)
			s["side"] = side
			s["slot"] = i
			fleet.append(s)
			if side == "friendly":
				friendlies.append(s)
			else:
				hostiles.append(s)
	deployment_ops._make_names_unique()
	for s in fleet:
		ship_index[str(s["id"])] = s


func _ship(id: String) -> Dictionary:
	return ship_index.get(id, {})


func _is_hostile(s: Dictionary) -> bool:
	return str(s.get("side", "")) == "hostile"


# Build 74: how much you know about a ship. Your own ships are always ID_NAMED.
#   ID_NONE    a contact: plain diamond, "Contact N"
#   ID_CLASSED classified: silhouette and class, "Courageous-class contact 3"
#   ID_NAMED   identified: the ship's own name
func _id_stage(s: Dictionary) -> int:
	if not _is_hostile(s):
		return ID_NAMED
	return int(identified_contacts.get(str(s.get("id", "")), ID_NONE))


func _contact_number(ship_id: String) -> int:
	if not contact_numbers.has(ship_id):
		contact_numbers[ship_id] = contact_numbers.size() + 1
	return int(contact_numbers[ship_id])


func _note_identification(ship_id: String) -> void:
	_contact_number(ship_id)
	var q: int = int(contact_manager.quality("friendly", ship_id))
	if q == ContactManagerType.Quality.LOST:
		return
	var stage := ID_NONE
	if q >= ContactManagerType.Quality.IDENTIFIED:
		stage = ID_NAMED
	elif q >= ContactManagerType.Quality.CLASSIFIED:
		stage = ID_CLASSED
	var old := int(identified_contacts.get(ship_id, ID_NONE))
	if stage <= old:
		return
	identified_contacts[ship_id] = stage
	var s := _ship(ship_id)
	if s.is_empty():
		return
	if stage == ID_NAMED:
		_log("[color=#9cd0ff]Contact %d identified: %s, %s.[/color]" % [_contact_number(ship_id), s["name"], _class_label(s)])
		var rep_id := _nearest_living_friendly(Vector2(s["pos"]))
		if not rep_id.is_empty():
			_chatter_emit("contact_identified", rep_id, {"target_name": str(s["name"]), "detail": _class_label(s)})
	elif stage == ID_CLASSED:
		_log("[color=#9cd0ff]Contact %d classified: %s.[/color]" % [_contact_number(ship_id), _class_label(s)])


# "Courageous-class CL" style label from the ship data (class name and type code).
func _class_label(s: Dictionary) -> String:
	var d: Dictionary = s.get("data", {})
	var cls := str(d.get("name", ""))
	var kind := str(d.get("type", ""))
	if cls == "":
		return kind if kind != "" else "unknown class"
	return ("%s-class %s" % [cls, kind]).strip_edges()


# The name the player sees for a ship anywhere in the interface: map, log, roster, card.
func _shown_name(s: Dictionary) -> String:
	if s.is_empty():
		return "Unknown"
	if _is_blind_point(s):
		return "the aim point"
	match _id_stage(s):
		ID_NAMED:
			return str(s.get("name", "Unknown"))
		ID_CLASSED:
			return "%s-class contact %d" % [str(s.get("data", {}).get("name", "unknown")), _contact_number(str(s.get("id", "")))]
	return "Contact %d" % _contact_number(str(s.get("id", "")))


# Build 75: the enemy identifies your ships through the same stages (3 s of track: classified,
# 5 s: identified), kept once reached. Nothing is logged: what the enemy knows stays hidden.
func _note_enemy_identification(ship_id: String) -> void:
	var q: int = int(contact_manager.quality("hostile", ship_id))
	if q == ContactManagerType.Quality.LOST:
		return
	var stage := ID_NONE
	if q >= ContactManagerType.Quality.IDENTIFIED:
		stage = ID_NAMED
	elif q >= ContactManagerType.Quality.CLASSIFIED:
		stage = ID_CLASSED
	if stage > int(enemy_identified.get(ship_id, ID_NONE)):
		enemy_identified[ship_id] = stage


# Build 75: how far the OTHER side has identified this ship. An enemy ship: what your sensors
# reached. One of yours: what the enemy's sensors reached.
func _seen_stage(s: Dictionary) -> int:
	if _is_hostile(s):
		return _id_stage(s)
	return int(enemy_identified.get(str(s.get("id", "")), ID_NONE))


# Build 75: health as the other side judges it. Damage can only be assessed once the ship is
# identified; before that it is taken to be undamaged.
func _apparent_health(s: Dictionary) -> float:
	if _seen_stage(s) >= ID_NAMED:
		return _health_fraction(s)
	return 1.0


# Build 75: launch tubes as the other side judges them. Unclassified: a flat guess. Classified: the
# class's full tube count (lost tubes don't show). Identified: the tubes still working.
func _apparent_threat(s: Dictionary) -> float:
	match _seen_stage(s):
		ID_NAMED:
			return float(_effective_launcher_boxes(s).size())
		ID_CLASSED:
			return float((s.get("launcher_boxes", []) as Array).size())
	return AI_UNKNOWN_THREAT


func _is_hostile_salvo(m: Dictionary) -> bool:
	return str(m.get("side", "")) == "hostile"


func _allies_of(s: Dictionary) -> Array:
	return hostiles if _is_hostile(s) else friendlies


func _enemies_of(s: Dictionary) -> Array:
	# Build 84: a ship with your own boarders aboard is off every target list.
	# Build 393: enemy forces temporarily stop targeting a friendly ship broadcasting the spy takeover redirect signal.
	var side := "hostile" if _is_hostile(s) else "friendly"
	var all: Array = friendlies if _is_hostile(s) else hostiles
	var out: Array = []
	for e in all:
		var ed: Dictionary = e as Dictionary
		if side == "hostile" and bool(ed.get("spy_missile_redirect", false)):
			continue
		if not _boarders_aboard(ed, side):
			out.append(e)
	return out


# Build 84 (owner 2026-12-06): true when this side's Marines are aboard the ship (fighting for her,
# or holding her as a prize). Nobody fires on a ship their own Marines are aboard.
func _boarders_aboard(t: Dictionary, side: String) -> bool:
	if t.is_empty():
		return false
	if t.has("boarding") and str((t["boarding"] as Dictionary).get("side", "")) == side:
		return true
	return bool(t.get("captured", false)) and str(t.get("captured_by", "")) == side


func _living(list: Array) -> Array:
	var out: Array = []
	for s in list:
		if bool((s as Dictionary)["alive"]):
			out.append(s)
	return out


func _any_alive(list: Array) -> bool:
	for s in list:
		if bool(s["alive"]):
			return true
	return false


func _ship_names(list: Array) -> String:
	var names := PackedStringArray()
	for s in list:
		names.append(str(s["name"]))
	return ", ".join(names)


# The first friendly still fighting (or the first friendly at all, so callers always get a ship).
func _flagship() -> Dictionary:
	for s in friendlies:
		if bool(s["alive"]):
			return s
	return friendlies[0] if not friendlies.is_empty() else {}


# Build 257: Living flagship for either side, plus Flagship Command Aura & Mid-Battle Command Moments.
func _side_flagship(is_hostile_side: bool) -> Dictionary:
	var side_list: Array = hostiles if is_hostile_side else friendlies
	for s in side_list:
		if bool((s as Dictionary).get("alive", false)):
			return s
	return {}


func _flagship_aura_for(s: Dictionary) -> Dictionary:
	if s.is_empty() or not bool(s.get("alive", false)):
		return {"active": false}
	var flag: Dictionary = _side_flagship(_is_hostile(s))
	if flag.is_empty() or not bool(flag.get("alive", false)):
		return {"active": false}
	var f_bridge: Dictionary = _bridge_state(flag)
	if bool(f_bridge.get("gone", false)):
		return {"active": false}
	var dist: float = Vector2(s.get("pos", Vector2.ZERO)).distance_to(Vector2(flag.get("pos", Vector2.ZERO)))
	if dist > OfficerPersonalityType.FLAGSHIP_AURA_RANGE:
		return {"active": false}
	var f_cap: Dictionary = flag.get("captain", {}) if typeof(flag.get("captain", {})) == TYPE_DICTIONARY else {}
	var pers: String = str(f_cap.get("personality", "steady"))
	var prof: Dictionary = OfficerPersonalityType.flagship_aura_profile(pers)
	prof["active"] = true
	prof["is_flagship"] = (str(s.get("id", "")) == str(flag.get("id", "")))
	prof["flagship_id"] = str(flag.get("id", ""))
	prof["flagship_name"] = _shown_name(flag)
	prof["personality"] = pers
	return prof


func _active_command_moment(s: Dictionary) -> Dictionary:
	if s.is_empty() or not bool(s.get("alive", false)):
		return {}
	var raw_cm = s.get("cmd_moment", {})
	if typeof(raw_cm) != TYPE_DICTIONARY:
		return {}
	var cm: Dictionary = raw_cm
	if cm.is_empty():
		return {}
	if int(cm.get("until_turn", -1)) < turn:
		s.erase("cmd_moment")
		return {}
	return cm


func _trigger_command_moment(s: Dictionary, moment_id: String, ctx: Dictionary = {}) -> bool:
	if s.is_empty() or not bool(s.get("alive", false)):
		return false
	var used: Dictionary = s.get("cmd_moments_used", {}) if typeof(s.get("cmd_moments_used", {})) == TYPE_DICTIONARY else {}
	if moment_id != "command_flagship_lost" and bool(used.get(moment_id, false)):
		return false
	var cap: Dictionary = s.get("captain", {}) if typeof(s.get("captain", {})) == TYPE_DICTIONARY else {}
	if moment_id != "command_flagship_lost" and not OfficerPersonalityType.can_trigger_command_moment(cap):
		return false
	var pers: String = str(cap.get("personality", "steady"))
	var prof: Dictionary = OfficerPersonalityType.command_moment_profile(moment_id, pers)
	if prof.is_empty():
		return false
	used[moment_id] = true
	s["cmd_moments_used"] = used
	var s_delta: float = float(prof.get("stamina_delta", 0.0))
	if absf(s_delta) > 0.01:
		s["stamina"] = clampf(_stamina(s) + s_delta, 0.0, 100.0)
	var dur_c: int = int(prof.get("duration_cycles", 0))
	if dur_c > 0:
		s["cmd_moment"] = {
			"id": moment_id,
			"label": str(prof.get("label", "")),
			"tag": str(prof.get("tag", "")),
			"until_turn": turn + dur_c,
			"dc_mod": int(prof.get("dc_mod", 0)),
			"mql_mod": int(prof.get("mql_mod", 0)),
			"pd_mod": float(prof.get("pd_mod", 0.0)),
		}
	if not _is_hostile(s):
		var co_n: String = str(cap.get("name", "CO"))
		var stam_note: String = " (%+d%% stamina)" % roundi(s_delta) if absf(s_delta) > 0.01 else ""
		_log("[color=#ffd666]COMMAND MOMENT · %s (%s): %s%s.[/color]" % [_shown_name(s), co_n, str(prof.get("label", moment_id)), stam_note])
		_chatter_emit(moment_id, s, ctx)
	return true


func _on_flagship_lost(lost_ship: Dictionary) -> void:
	var is_h: bool = _is_hostile(lost_ship)
	if is_h:
		hostile_morale_shock += 22.0
	var new_flag: Dictionary = _side_flagship(is_h)
	if new_flag.is_empty():
		return
	var side_list: Array = hostiles if is_h else friendlies
	for s_i in side_list:
		var sh: Dictionary = s_i
		if not bool(sh.get("alive", false)):
			continue
		var sh_cap: Dictionary = sh.get("captain", {}) if typeof(sh.get("captain", {})) == TYPE_DICTIONARY else {}
		var prof: Dictionary = OfficerPersonalityType.command_moment_profile("command_flagship_lost", str(sh_cap.get("personality", "steady")))
		var shock: float = float(prof.get("stamina_delta", -8.0))
		sh["stamina"] = clampf(_stamina(sh) + shock, 0.0, 100.0)
	if not is_h:
		var nf_cap: Dictionary = new_flag.get("captain", {}) if typeof(new_flag.get("captain", {})) == TYPE_DICTIONARY else {}
		var nf_aura: Dictionary = OfficerPersonalityType.flagship_aura_profile(str(nf_cap.get("personality", "steady")))
		_log("[color=#ff9e44]FLAGSHIP LOST · %s assumes command! New Flagship Aura: %s (%s). Surviving crews shaken.[/color]" % [_shown_name(new_flag), str(nf_aura.get("name", "")), str(nf_aura.get("short", ""))])
		_chatter_emit("command_flagship_lost", new_flag, {"target_name": _shown_name(lost_ship), "force": true})
	elif _detected_ship(lost_ship):
		_log("[color=#9fd8ff]Enemy flagship %s is out of action — hostile command cohesion shaken (+22 morale shock)![/color]" % _shown_name(lost_ship))


# Build 413 (Packet 14): Player-triggered 1/battle Flagship Command Calls.
func trigger_manual_flagship_call(call_id: String) -> bool:
	if replay_mode:
		return false
	var key: String = call_id.to_lower()
	if bool(flagship_calls_used.get(key, false)):
		return false
	var flag: Dictionary = _side_flagship(false)
	if flag.is_empty() or not bool(flag.get("alive", false)):
		_log("[color=gray]No living flagship available to broadcast fleet signal.[/color]")
		return false
	flagship_calls_used[key] = true
	var flag_n: String = _shown_name(flag)
	var affected: int = 0
	for s_raw in friendlies:
		var sh: Dictionary = s_raw as Dictionary
		if not bool(sh.get("alive", false)) or bool(sh.get("struck", false)):
			continue
		affected += 1
		match key:
			"rally":
				sh["stamina"] = clampf(_stamina(sh) + 18.0, 0.0, 100.0)
				sh["cmd_moment"] = {"id": "flag_rally", "label": "Rally to the Flag", "tag": "RALLY", "until_turn": turn + 2, "dc_mod": 1, "mql_mod": 0, "pd_mod": 0.25}
			"press_advantage":
				sh["cmd_moment"] = {"id": "flag_press", "label": "Press the Advantage", "tag": "PRESS", "until_turn": turn + 2, "dc_mod": 0, "mql_mod": -1, "pd_mod": 0.20}
			"second_wind":
				sh["stamina"] = clampf(_stamina(sh) + 28.0, 0.0, 100.0)
				var cd_u: float = float(sh.get("overclock_cd_until", 0.0))
				if cd_u > game_time:
					sh["overclock_cd_until"] = game_time + (cd_u - game_time) * 0.5
			_:
				flagship_calls_used.erase(key)
				return false
	var call_msg: String = ""
	match key:
		"rally":
			call_msg = "[color=#ffd666][b]FLAGSHIP SIGNAL · RALLY[/b] (%s -> %d ships): +18%% stamina, +1 DC, +0.25 PD for 2 cycles![/color]" % [flag_n, affected]
		"press_advantage":
			call_msg = "[color=#7ee8ff][b]FLAGSHIP SIGNAL · PRESS ADVANTAGE[/b] (%s -> %d ships): -1 MQL, +0.20 PD for 2 cycles![/color]" % [flag_n, affected]
		"second_wind":
			call_msg = "[color=#9ef0b8][b]FLAGSHIP SIGNAL · SECOND WIND[/b] (%s -> %d ships): +28%% stamina & overclock cooldowns halved![/color]" % [flag_n, affected]
	_log(call_msg)
	_record_event("flagship_call", {"ship_id": str(flag.get("id", "")), "call_id": key, "affected": affected})
	_chatter_emit("command_rally", flag, {"force": true})
	if tactical_audio != null:
		tactical_audio.play("ui_click")
	_update_status()
	queue_redraw()
	return true


# Nearest living enemy of a ship. With only_known, friendlies only consider enemies their sensors hold.
# With skip_boarded, ships that have the shooter's own boarding party aboard are excluded.
func _nearest_enemy(s: Dictionary, only_known: bool = false, skip_boarded: bool = false) -> Dictionary:
	var s_pos := Vector2(s["pos"])
	var shooter_side: String = "hostile" if _is_hostile(s) else "friendly"
	if not only_known:
		var grid: SpatialGrid = spatial_grid_friendly if _is_hostile(s) else spatial_grid_hostile
		if grid != null and grid.size() > 0:
			var near := grid.nearest(s_pos, 240.0)
			if not near.is_empty() and (not skip_boarded or not _boarders_aboard(near, shooter_side)):
				return near
	var best := {}
	var best_d2 := INF
	for e in _enemies_of(s):
		if not bool(e["alive"]):
			continue
		if skip_boarded and _boarders_aboard(e, shooter_side):
			continue
		if only_known and not _is_hostile(s) and not contact_manager.is_currently_detected("friendly", str(e["id"])):
			continue
		var d2: float = s_pos.distance_squared_to(Vector2(e["pos"]))
		if d2 < best_d2:
			best_d2 = d2
			best = e
	return best


# The enemy a friendly ship's orders aim at: the fleet target while it lives, otherwise the nearest
# enemy. Build 81: a friendly ship only aims at enemies it holds a track on itself (own sensors, or a
# report that has reached it at light speed); with none it returns {} and must fire blind.
func _target_of(s: Dictionary) -> Dictionary:
	if _is_hostile(s):
		var picked := _ship(str(s.get("ai_target_id", "")))
		if not picked.is_empty() and bool(picked["alive"]) and not _boarders_aboard(picked, "hostile"):
			return picked
		return _nearest_enemy(s, false, true)
	var own := _ship(str(s.get("order_target_id", "")))
	if not own.is_empty() and bool(own["alive"]) and _ship_holds(s, own) and not _boarders_aboard(own, "friendly"):
		return own
	var fleet_target := _ship(player_target_id)
	if not fleet_target.is_empty() and bool(fleet_target["alive"]) and _ship_holds(s, fleet_target) and not _boarders_aboard(fleet_target, "friendly"):
		return fleet_target
	return _nearest_held(s)


# The enemy a queued order aims at: the one chosen when it was queued while that ship lives,
# otherwise whatever its ship would target now. Build 81: a blind order aims at its point.
func _order_target(q: Dictionary) -> Dictionary:
	if q.has("blind_point"):
		if not q.has("_blind_target"):
			q["_blind_target"] = _blind_point(Vector2(q["blind_point"]))
		return q["_blind_target"]
	var chosen := _ship(str(q.get("target_id", "")))
	if not chosen.is_empty() and bool(chosen["alive"]) and not _boarders_aboard(chosen, "friendly"):
		return chosen
	var shooter := _ship(str(q.get("shooter", "")))
	return {} if shooter.is_empty() else _target_of(shooter)


func _set_player_target(e: Dictionary) -> void:
	if e.is_empty() or not _is_hostile(e) or str(e["id"]) == player_target_id:
		return
	if _boarders_aboard(e, "friendly"):
		_log("[color=#80ff99]Your Marines are aboard %s. She cannot be made a fleet target.[/color]" % _shown_name(e))
		return
	player_target_id = str(e["id"])
	_log("Fleet target: %s." % _shown_name(e))


# Colour for a ship on the map and in the replay: friendlies cycle cool colours, hostiles warm ones.
const FRIENDLY_COLORS := [Color(0.3, 0.8, 1.0), Color(0.4, 1.0, 0.7), Color(0.55, 0.65, 1.0), Color(0.75, 0.95, 0.45), Color(0.3, 0.95, 0.95), Color(0.65, 0.85, 1.0), Color(0.45, 0.75, 0.6), Color(0.8, 0.8, 1.0)]
const HOSTILE_COLORS := [Color(1.0, 0.5, 0.3), Color(1.0, 0.35, 0.45), Color(1.0, 0.7, 0.25), Color(0.95, 0.4, 0.75), Color(1.0, 0.6, 0.55), Color(0.9, 0.55, 0.2), Color(1.0, 0.45, 0.6), Color(0.85, 0.35, 0.3)]


func _ship_color(s: Dictionary) -> Color:
	var mut_col: Color = MutinyOpsType.color_override_for(s)
	if mut_col.a > 0.0:
		return mut_col
	var hostile_flag: bool = _is_hostile(s)
	var cb_pal: Array = CicThemeType.tactical_ship_palette(hostile_flag)
	var palette: Array = cb_pal if not cb_pal.is_empty() else (HOSTILE_COLORS if hostile_flag else FRIENDLY_COLORS)
	return palette[int(s.get("slot", 0)) % palette.size()] as Color


func open_glossary(initial_cat: String = "") -> void:
	if glossary_ui == null:
		return
	var cat: String = initial_cat
	if cat == "":
		cat = "strategic" if (strategic_ui != null and strategic_ui.visible) else "combat"
	glossary_ui.open_modal(cat)
	move_child(glossary_ui, get_child_count() - 1)


func toggle_glossary(initial_cat: String = "") -> void:
	if glossary_ui == null:
		return
	var cat: String = initial_cat
	if cat == "":
		cat = "strategic" if (strategic_ui != null and strategic_ui.visible) else "combat"
	glossary_ui.toggle_modal(cat)
	if glossary_ui.visible:
		move_child(glossary_ui, get_child_count() - 1)


func _active_friendly() -> Dictionary:
	var s := _ship(selected_ship)
	if not s.is_empty() and not _is_hostile(s) and bool(s["alive"]) and not MutinyOpsType.is_player_locked(s):
		return s
	return _flagship()


func _friendly_ships() -> Array:
	return friendlies


# ---------- formations and group orders ----------

# HOUSE: formations (Build 51). A formation is steered as one body: an invisible formation centre
# (the "anchor") takes the helm and throttle orders, and every member, the flagship included,
# keeps station on it at a fixed offset in its frame (x ahead, y to starboard). When ships form up,
# change formation or lose a member, FormationPlanner picks where the formation sits and which
# ship takes which station so the total movement is as small as possible.
const HELM_MANEUVERS := ["turn", "turn_back", "broadside", "coast", "thrust"]   # orders a formation carries out as one
const FORMATION_TYPES := [["none", "No formation"], ["abreast", "Line abreast"], ["ahead", "Line ahead"], ["wedge", "Wedge"], ["echelon", "Echelon"], ["screen", "Screen"], ["wall", "Wall of Battle"], ["diamond", "Escort Diamond"]]
const FORMATION_DEFAULT_SPACING := 12.0   # same as the starting line, so forming line abreast at the start moves nobody
const FORMATION_ARRIVE := 1.5        # hexes: inside this (and matching the formation's speed) a ship is on station
const FORMATION_DRIFT := 3.0         # ...and it only starts correcting again once it drifts past this
const FORMATION_MATCH := 0.4         # hex/s: how closely it must match the formation's velocity to count as on station
const FORMATION_NUDGE := 0.15        # on station, speed added per hex of gap along the course
const FORMATION_BRAKE_MARGIN := 0.6  # approach at this share of the speed it could just stop from
const FORMATION_TURN_FIRST := 45.0   # degrees: further off course than this, turn before thrusting
const FORMATION_SPEED_MARGIN := 0.85 # the formation is held to this share of the slowest ship's speed, so the others can keep up
const FORMATION_ACCEL_MARGIN := 0.8  # ...and to this share of the weakest ship's acceleration
const FORMATION_SETTLE := 0.15       # below this desired speed (formation stopped, ship nearly there) it just faces the formation's way
const FORMATION_MOVING := 0.5        # hex/s: above this the formation counts as under way when planning
const MOVE_ARRIVE := 2.0             # HOUSE: hexes: inside this a move order counts as there, and the helm stops
const MOVE_STOPPED := 0.3            # hex/s: ...and once this slow the order is complete
const MOVE_DRAG_MIN := 14.0          # pixels of right-drag that set an arrival heading
const WAYPOINT_PASS_RADIUS := 4.5    # Build 261: hexes: pass-through radius for intermediate waypoints (keeps squadron momentum)
const MAX_WAYPOINTS := 6             # Build 261: max queued follow-on waypoints beyond active dest
var move_pending := false            # a right-click move order is being dragged out
var move_start_screen := Vector2.ZERO
var move_end_screen := Vector2.ZERO


func _formation_name(type: String) -> String:
	for entry in FORMATION_TYPES:
		if str(entry[0]) == type:
			return str(entry[1])
	return type


func _formation_of(s: Dictionary) -> Dictionary:
	return formations.get(int(s.get("formation_id", 0)), {})


# Living members in station order (member k holds station k). lookup maps id -> ship (live ships
# or light prediction copies).
func _formation_members(form: Dictionary, lookup: Dictionary) -> Array:
	var out: Array = []
	for id in form.get("members", []):
		var s: Dictionary = lookup.get(str(id), {})
		if not s.is_empty() and bool(s.get("alive", true)):
			out.append(s)
	return out


# The formation's lead ship: the flagship if it is a member, otherwise the first living member.
# Its bridge has to be working for helm orders, and the formation is named after it.
func _formation_guide(s: Dictionary) -> Dictionary:
	var form := _formation_of(s)
	if form.is_empty():
		return {}
	var lead := _ship(str(form.get("lead_id", "")))
	if not lead.is_empty() and bool(lead["alive"]) and int(lead.get("formation_id", 0)) == int(s.get("formation_id", 0)):
		return lead
	var members := _formation_members(form, ship_index)
	return members[0] if not members.is_empty() else {}


# Where a member should be right now (world position), or null if it has no station.
func _formation_station(s: Dictionary):
	var form := _formation_of(s)
	if form.is_empty():
		return null
	var members := _formation_members(form, ship_index)
	var offsets: Array = form.get("offsets", [])
	for k in range(mini(members.size(), offsets.size())):
		if str(members[k]["id"]) == str(s["id"]):
			var anchor: Dictionary = form["anchor"]
			return Vector2(anchor["pos"]) + (offsets[k] as Vector2).rotated(float(anchor["facing"]))
	return null


# Steers every member of every formation toward its station. anchors maps formation id -> anchor
# (the live ones, or copies for the prediction ghosts). Disabled live ships drift.
# Three rules keep ships from orbiting: approach no faster than the ship can stop in the distance
# left; turn toward the station before thrusting when far off course; and once on station, hold the
# formation's heading and speed instead of chasing the exact point.
# Extracted formation steering & move-order helpers to scripts/combat/formation_ops.gd (Build 239).
func _steer_formations(lookup: Dictionary, live: bool, anchors: Dictionary) -> void:
	formation_ops._steer_formations(lookup, live, anchors)


func _live_anchors() -> Dictionary:
	return formation_ops._live_anchors()


func _formation_keys(s: Dictionary) -> Array[String]:
	return formation_ops._formation_keys(s)


func _set_launch_group(ids: Array) -> void:
	formation_ops._set_launch_group(ids)


func _selected_friendly_keys() -> Array[String]:
	return formation_ops._selected_friendly_keys()


func _sync_group_formation(group_num: int, keep_course: bool = true) -> void:
	formation_ops._sync_group_formation(group_num, keep_course)


func _init_default_control_group() -> void:
	formation_ops._init_default_control_group()


func _detach_partial_group_selection() -> void:
	formation_ops._detach_partial_group_selection()


func _move_helms() -> Array:
	return formation_ops._move_helms()


func _move_click(event: InputEventMouseButton) -> void:
	tactical_input_ops._move_click(event)


func _issue_move_order(dest: Vector2, has_facing: bool, facing: float, append_waypoint: bool = false) -> void:
	formation_ops._issue_move_order(dest, has_facing, facing, append_waypoint)


func _cancel_move_orders() -> void:
	formation_ops._cancel_move_orders()


func _undo_last_waypoint() -> void:
	formation_ops._undo_last_waypoint()


func _formation_cohesion(fid: int) -> Dictionary:
	return formation_ops._formation_cohesion(fid)


# ---------- ship menu (Build 77, owner's idea: fewer controls in the bottom bar) ----------
# Right-click one of your ships. If it is part of the current linked selection the menu acts on the
# whole selection (as the bar did); otherwise it selects that ship first. The old bar controls still
# exist, hidden, and hold the current choices; the menu drives them through their own handlers.

var ship_menu: PopupMenu
const SPACING_CHOICES := [3, 5, 8, 12, 20, 30]
const MENU_CANCEL_MOVE := 1
const MENU_BROADSIDE := 2
const MENU_UNDO_WAYPOINT := 3
const MENU_SWAP_BROADSIDE := 4
var swap_broadside_ordered := false
const MENU_FORMATION := 100      # + index into FORMATION_TYPES
const MENU_SPACING := 200        # + index into SPACING_CHOICES
const MENU_WEDGE := 300          # + 0 level, 1 port, 2 starboard
const MENU_CM := 400             # + 0 manual .. 3 heavy
const MENU_ALERT := 500          # + index into ALERT_LEVELS
const MENU_SILENT := 600
const MENU_STEALTH := 700        # Build 89: go dark / wake up
const MENU_AUTO_WEDGE := 800     # Build 96: + 0 manual, 1 aggressive, 2 balanced, 3 cautious
const MENU_STANDING_ORDER := 900 # Build 96: + 0 none, 1 engage, 2 screen, 3 standoff
const MENU_ENG_OVERTHRUST := 950 # Build 99: Engineer Emergency Overthrust
const MENU_ENG_DRIVE_PRIO := 951 # Build 99: Engineer Priority Impeller Repair
const MENU_SCREEN_CONSORT := 1000 # Build 277: Assign friendly escort to screen a specific consort
const MENU_FLAGSHIP_SIGNAL := 1100 # Build 280: Coordinated SITS Flagship Signals
const MENU_AIM_MODE := 1200      # Build 329: + 0 standard, 1 drive (AIM: DRV), 2 weapons (AIM: WPN)
const MENU_BOW_WALL := 1210      # Build 329: Toggle Bow Wall aspect hardening
const MENU_STERN_WALL := 1211    # Build 329: Toggle Stern Wall aspect hardening
const MENU_WEDGE_INTERPOSE := 1212 # Build 329: Toggle Wedge Interposition for screened consort


func _steer_destinations(lookup: Dictionary, live: bool, anchors: Dictionary) -> void:
	formation_ops._steer_destinations(lookup, live, anchors)


func _steer_to_destination(h: Dictionary, live: bool) -> void:
	formation_ops._steer_to_destination(h, live)


func _friendly_move_orders() -> Array:
	return formation_ops._friendly_move_orders()


func _draw_move_marker(at: Vector2, heading: float, show_heading: bool, col: Color) -> void:
	var r := 7.0
	draw_polyline(PackedVector2Array([at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0), at + Vector2(0, -r), at + Vector2(r, 0)]), col, 2.0)
	if show_heading:
		var tip := at + Vector2.from_angle(heading) * 26.0
		draw_line(at, tip, col, 2.0)
		draw_line(tip, tip + Vector2.from_angle(heading + 2.6) * 8.0, col, 2.0)
		draw_line(tip, tip + Vector2.from_angle(heading - 2.6) * 8.0, col, 2.0)


# Build 81: a small crosshair marking an aim point on the map.
func _draw_aim_cross(at: Vector2, col: Color) -> void:
	draw_arc(at, 7.0, 0.0, TAU, 20, col, 1.5)
	draw_line(at + Vector2(-11, 0), at + Vector2(-4, 0), col, 1.5)
	draw_line(at + Vector2(4, 0), at + Vector2(11, 0), col, 1.5)
	draw_line(at + Vector2(0, -11), at + Vector2(0, -4), col, 1.5)
	draw_line(at + Vector2(0, 4), at + Vector2(0, 11), col, 1.5)


# Extracted _draw_move_orders to scripts/ui/tactical_map_draw_ops.gd (Build 190).


func _formation_gap(s: Dictionary) -> float:
	return formation_ops._formation_gap(s)


func _log_formation_status() -> void:
	formation_ops._log_formation_status()


func _leave_formation(s: Dictionary) -> void:
	formation_ops._leave_formation(s)


func _plan_formation(fid: int, ships: Array, keep_course: bool) -> void:
	formation_ops._plan_formation(fid, ships, keep_course)


func _form_up(ships: Array, type: String, spacing: float, quiet: bool = false) -> void:
	formation_ops._form_up(ships, type, spacing, quiet)


func _formation_speed_cap(members: Array) -> float:
	return formation_ops._formation_speed_cap(members)


func _is_partial_group_selection() -> bool:
	return formation_ops._is_partial_group_selection()


func _helm_ship() -> Dictionary:
	return formation_ops._helm_ship()


func _is_solo() -> bool:
	return formation_ops._is_solo()


func _detach_solo() -> void:
	formation_ops._detach_solo()


func _order_group() -> Array:
	return formation_ops._order_group()


func _assign_target(e: Dictionary, whole_fleet: bool) -> void:
	formation_ops._assign_target(e, whole_fleet)


func _on_formation_selected(index: int) -> void:
	formation_ops._on_formation_selected(index)


func _on_formation_spacing_changed(v: float) -> void:
	formation_ops._on_formation_spacing_changed(v)


func _formation_type_label(ft: String) -> String:
	return formation_ops._formation_type_label(ft)


func _refresh_formation_presets_menu(btn: MenuButton, is_place: bool) -> void:
	formation_ops._refresh_formation_presets_menu(btn, is_place)


func _on_formation_preset_picked(id: int, is_place: bool) -> void:
	formation_ops._on_formation_preset_picked(id, is_place)


func _apply_formation_preset(form_type: String, spacing: float, label: String, is_place: bool) -> void:
	formation_ops._apply_formation_preset(form_type, spacing, label, is_place)


func _enter_replay() -> void:
	replay_ops._enter_replay()


func _reset_replay_camera() -> void:
	replay_ops._reset_replay_camera()


func _exit_replay() -> void:
	replay_ops._exit_replay()


func _set_replay_time(value: float) -> void:
	replay_ops._set_replay_time(value)


func _on_replay_slider_changed(value: float) -> void:
	replay_ops._on_replay_slider_changed(value)


func _toggle_replay_play() -> void:
	replay_ops._toggle_replay_play()


func _on_replay_speed_selected(index: int) -> void:
	replay_ops._on_replay_speed_selected(index)


func _replay_previous_event() -> void:
	replay_ops._replay_previous_event()


func _replay_next_event() -> void:
	replay_ops._replay_next_event()


func _replay_snapshot() -> Dictionary:
	return replay_ops._replay_snapshot()


func _replay_ship(snapshot: Dictionary, ship_id: String) -> Dictionary:
	return replay_ops._replay_ship(snapshot, ship_id)


# ---------- player input ----------

func _on_thrust_changed(v: float) -> void:
	if state != "plan":
		return
	_detach_solo()
	var cap := _group_slowest()
	for ship in _move_group():
		# Everyone in the group gets the same target speed. It never exceeds the slowest ship's maximum.
		var new_t: float = (v / 100.0) * cap / maxf(0.001, float(ship["max_speed"]))
		ship["plan_thrust"] = new_t
		if new_t > 0.01:
			ship["pre_coast_thrust"] = new_t
		# Touching the throttle ends a coast started by Broadside.
		ship["coast"] = false
		var sid := str(ship.get("id", ""))
		if sid.begins_with("formation-"):
			var form: Dictionary = formations.get(int(sid.trim_prefix("formation-")), {})
			for fm in _formation_members(form, ship_index):
				if bool(fm.get("alive", false)) and _disabled_reason(fm) == "":
					fm["coast"] = false
	_update_status()
	queue_redraw()


func _on_toggle_coast() -> void:
	if state != "plan" or replay_mode:
		return
	_detach_solo()
	var ships: Array = _move_group()
	if ships.is_empty():
		var af: Dictionary = _active_friendly()
		if af.is_empty() or not bool(af.get("alive", false)):
			return
		ships = [af]
	var all_coasting := true
	for ship in ships:
		if not bool(ship.get("coast", false)):
			all_coasting = false
			break
	var target_coast := not all_coasting
	var affected := 0
	for ship in ships:
		if not bool(ship.get("alive", true)):
			continue
		affected += 1
		if target_coast:
			if float(ship.get("plan_thrust", 0.0)) > 0.01:
				ship["pre_coast_thrust"] = float(ship["plan_thrust"])
			ship["coast"] = true
			ship.erase("dest")
			ship.erase("waypoints")
		else:
			ship["coast"] = false
			if ship.has("pre_coast_thrust"):
				ship["plan_thrust"] = float(ship["pre_coast_thrust"])
		var sid := str(ship.get("id", ""))
		if sid.begins_with("formation-"):
			var form: Dictionary = formations.get(int(sid.trim_prefix("formation-")), {})
			for fm in _formation_members(form, ship_index):
				if bool(fm.get("alive", false)) and _disabled_reason(fm) == "":
					if target_coast:
						if float(fm.get("plan_thrust", 0.0)) > 0.01:
							fm["pre_coast_thrust"] = float(fm["plan_thrust"])
						fm["coast"] = true
						fm.erase("dest")
						fm.erase("waypoints")
					else:
						fm["coast"] = false
						if fm.has("pre_coast_thrust"):
							fm["plan_thrust"] = float(fm["pre_coast_thrust"])
	if affected > 0:
		if target_coast:
			_log("Hold Vector engaged: coasting ballistically. Click any heading on the wheel to pivot in place without changing formation position (wedges stay active).")
		else:
			_log("Hold Vector disengaged: forward thrust restored.")
	_update_status()
	queue_redraw()


# Ships that share the throttle/heading wheel: each complete Control Group's anchor, or each selected ship.
func _move_group() -> Array:
	var ships: Array = []
	if _is_solo() or _is_partial_group_selection():
		for key in _selected_friendly_keys():
			var s := _ship(key)
			if not s.is_empty():
				ships.append(s)
		if ships.is_empty():
			ships.append(_active_friendly())
		return ships
	if not _formation_of(_active_friendly()).is_empty() and launch_group.size() == _formation_members(_formation_of(_active_friendly()), ship_index).size():
		ships.append(_helm_ship())
	elif selected_ship in launch_group and launch_group.size() > 1:
		var seen_fids: Dictionary = {}
		for key in launch_group:
			var s := _ship(str(key))
			if s.is_empty():
				continue
			var fid := int(s.get("formation_id", 0))
			if fid > 0 and formations.has(fid):
				if not seen_fids.has(fid):
					seen_fids[fid] = true
					ships.append(formations[fid]["anchor"])
			else:
				ships.append(s)
	else:
		ships.append(_active_friendly())
	return ships


func _group_slowest() -> float:
	# Top speeds without the silent-running limit: the throttle keeps its scale, and the drive
	# applies the limit (_step_ship), so a ship that goes loud picks its old speed back up.
	var form := _formation_of(_active_friendly())
	if not form.is_empty():
		return _formation_speed_cap(_formation_members(form, ship_index))
	var slowest := INF
	for ship in _move_group():
		slowest = minf(slowest, float(ship["max_speed"]))
	return slowest


func _throttle_readout() -> String:
	var active := _helm_ship()
	var speed := minf(float(active["plan_thrust"]), _drive_factor(active)) * float(active["max_speed"])
	var group_note := "  (group %.1f)" % _group_slowest() if _move_group().size() > 1 else ""
	var quiet_note := "  SILENT DRIVE" if _drive_factor(active) < 1.0 else ""
	if StealthType.is_dark(active):
		quiet_note = "  DARK: NO DRIVE"
	elif not StealthType.drive_on(active, game_time):
		quiet_note = "  WAKING: DRIVE IN %d s" % int(ceil(float(StealthType.next_step(active, game_time).get("left", 0.0))))
	if bool(active.get("coast", false)):
		var dis := "" if str(active.get("id", "")).begins_with("formation-") else _disabled_reason(active)
		if dis != "":
			return "COAST (%s)  %.1f hex/s" % [dis, Vector2(active["vel"]).length()]
		return "COAST  %.1f hex/s%s" % [Vector2(active["vel"]).length(), quiet_note]
	return "%d%%  %.1f hex/s%s%s" % [int(round(thrust_slider.value)), speed, group_note, quiet_note]


func _launch_group_ships() -> Array:
	var ships: Array = []
	if sync_launch_enabled and not launch_group.is_empty():
		for key in launch_group:
			var ship: Dictionary = _ship(str(key))
			if ship["alive"]:
				ships.append({"key": key, "ship": ship})
	else:
		var active := _active_friendly()
		ships.append({"key": selected_ship, "ship": active})
	return ships


func _ship_launch_capacity_at(ship: Dictionary, launch_time: float, missile_type: String = "") -> int:
	if ship.is_empty():
		return 0
	var mtype := missile_type if missile_type != "" else _selected_missile_type()
	var m_cost := maxi(1, MissileTypesType.mag_cost(mtype))
	var tube_count := _reserve_launchers(ship, 999, launch_time).size()
	var sid: String = str(ship.get("id", ""))
	var mag_avail := maxi(0, int(ship["magazine"]) - _reserved_missiles(sid))
	var stock_avail := maxi(0, MissileTypesType.stock_of(ship, mtype) - _reserved_missiles_of_type(sid, mtype))
	var ammo_tubes := mini(int(mag_avail / m_cost), int(stock_avail / m_cost))
	return mini(tube_count, ammo_tubes)


func _group_launch_capacity_at(launch_time: float) -> int:
	var total := 0
	for entry in _launch_group_ships():
		total += _ship_launch_capacity_at(entry["ship"], launch_time)
	return total


# Build 94: ready launch capacity for the current launch group and sync mode.
func _current_launch_capacity() -> int:
	if time_slider == null:
		return 0
	if sync_mode_option != null and sync_mode_option.selected == 1 and not _target_of(_active_friendly()).is_empty():
		var total := 0
		for entry in _launch_group_ships():
			var plan := _impact_plan_for_ship(entry["ship"])
			if bool(plan["feasible"]) and bool(plan["within_cycle"]) and bool(plan["within_endurance"]):
				total += _ship_launch_capacity_at(entry["ship"], float(plan["launch_delay"]))
		return total
	return _group_launch_capacity_at(float(time_slider.value))


# Build 94/141: update launch_spin without fighting keyboard input or clobbering the user's count to 1
# when a just-queued full volley temporarily leaves 0 unreserved tubes at the current timestamp.
func _sync_launch_spin(capacity: int, force_full: bool = false) -> void:
	if launch_spin == null:
		return
	var le := launch_spin.get_line_edit()
	if not force_full and le != null and le.has_focus():
		return
	var cap_max := maxi(1, capacity)
	# Block signals while adjusting max_value so Godot's Range clamping never emits value_changed
	# and corrupts launch_spin_user_val / launch_spin_auto_full when capacity hits 0.
	launch_spin.set_block_signals(true)
	launch_spin.max_value = cap_max
	if capacity <= 0:
		launch_spin.value = 1.0
		launch_spin.set_block_signals(false)
		return
	if force_full or launch_spin_auto_full or launch_spin_user_val <= 0:
		launch_spin_auto_full = true
		launch_spin_user_val = capacity
		launch_spin.value = float(capacity)
	else:
		launch_spin.value = float(clampi(launch_spin_user_val, 1, capacity))
	launch_spin.set_block_signals(false)


func _impact_plan_for_ship(ship: Dictionary, aim_override: Dictionary = {}) -> Dictionary:
	var desired := float(impact_delay_spin.value)
	var aim: Dictionary = aim_override if not aim_override.is_empty() else _target_of(ship)
	if aim.is_empty():
		return {"feasible": false, "within_cycle": false, "within_endurance": false, "launch_delay": 0.0, "powered_time": 0.0, "endurance": 0.0, "use_ballistic": false, "use_activation": 0.0, "stagger_mode": "none"}
	var missile_endurance := MissileControllerType.powered_endurance_for_size(int(ship["missile_size"]))
	return MissileControllerType.tot_launch_plan(
		Vector2(ship["pos"]), Vector2(ship["vel"]), Vector2(aim["pos"]), Vector2(aim["vel"]),
		desired, ballistic_check.button_pressed, float(activation_spin.value),
		MISSILE_SPEED, BALLISTIC_LAUNCH_SPEED, CYCLE_SECONDS + QUEUE_EPSILON, missile_endurance)


func _auto_compute_tot(log_note: bool = false) -> void:
	if impact_delay_spin == null:
		return
	var entries_for_tot: Array = []
	var ship_names_arr := PackedStringArray()
	var aim_fallback: Dictionary = _target_of(_active_friendly())
	for entry in _launch_group_ships():
		var sh: Dictionary = entry["ship"]
		if sh.is_empty() or not bool(sh.get("alive", false)):
			continue
		var tgt: Dictionary = _target_of(sh)
		if tgt.is_empty():
			tgt = aim_fallback
		if tgt.is_empty():
			continue
		entries_for_tot.append({
			"pos": Vector2(sh["pos"]),
			"vel": Vector2(sh["vel"]),
			"target_pos": Vector2(tgt["pos"]),
			"target_vel": Vector2(tgt["vel"]),
			"endurance": MissileControllerType.powered_endurance_for_size(int(sh["missile_size"])),
		})
		ship_names_arr.append(str(sh["name"]))
	if entries_for_tot.is_empty():
		if log_note:
			_log("[color=orange]Auto ToT requires at least one tracked enemy target.[/color]")
		return
	var base_t: float = float(time_slider.value) if time_slider != null else 0.0
	var is_bal: bool = ballistic_check != null and ballistic_check.button_pressed
	var act_v: float = float(activation_spin.value) if activation_spin != null else 0.0
	var best_t := MissileControllerType.auto_tot_impact_delay(entries_for_tot, base_t, is_bal, act_v, MISSILE_SPEED, BALLISTIC_LAUNCH_SPEED)
	impact_delay_spin.set_value_no_signal(best_t)
	if log_note:
		_log("[color=#80f0ff]Auto ToT synced: simultaneous impact at T+%.1f s (%s).[/color]" % [best_t, ", ".join(ship_names_arr)])
	_update_status()
	queue_redraw()


func _impact_plan_summary() -> String:
	var parts := PackedStringArray()
	for entry in _launch_group_ships():
		var ship: Dictionary = entry["ship"]
		var plan := _impact_plan_for_ship(ship)
		var ok: bool = bool(plan["feasible"]) and bool(plan["within_cycle"]) and bool(plan["within_endurance"])
		var status: String = "OK" if ok else str(plan.get("reason", "UNAVAILABLE"))
		if ok and str(plan.get("stagger_mode", "")) == "coast":
			status = "coast %.1fs" % float(plan.get("use_activation", 0.0))
		parts.append("%s T+%.1f (%s)" % [ship["name"], float(plan["launch_delay"]), status])
	return "IMP T+%.1fs | %s" % [float(impact_delay_spin.value), ", ".join(parts)]


func _on_launch(blind_at = null, focus_target_id: String = "") -> void:
	if state != "plan" or not _active_friendly()["alive"]:
		return
	# Build 94: commit any typed numbers in SpinBoxes immediately so Fire works on the first click.
	if launch_spin != null:
		launch_spin.apply()
	if activation_spin != null:
		activation_spin.apply()
	if impact_delay_spin != null:
		impact_delay_spin.apply()
	var entries := _launch_group_ships()
	if entries.is_empty():
		return
	# Build 81: with no ship of the group holding a contact, the salvo must be aimed by hand at a
	# point on the map (blind fire). Pressing Fire starts aiming; the next right-click fires.
	var blind: bool = typeof(blind_at) == TYPE_VECTOR2
	if not blind:
		var any_contact := false
		for entry in entries:
			if _held_any(entry["ship"]):
				any_contact = true
				break
		if not any_contact:
			blind_aiming = not blind_aiming
			if blind_aiming:
				probe_aiming = false
				fire_aiming = false
				board_aiming = false
				_log("[color=#ffb070]No contact on your sensors: right-click a point on the map to fire blind there. Count, launch time, ballistic and activation settings apply (press Fire again to cancel).[/color]")
			else:
				_log("Blind fire cancelled.")
			_update_status()
			queue_redraw()
			return
	var requested_total := int(launch_spin.value)
	var group_id := next_order_id if entries.size() > 1 else 0
	var chosen_mtype := _selected_missile_type()
	var link_requested := sync_mode_option.selected == 2 and not blind and chosen_mtype in ["standard", "extended"] and entries.size() > 1
	var launch_times: Dictionary = {}
	var launch_plans: Dictionary = {}
	if blind and sync_mode_option.selected in [1, 2]:
		_log("%s needs a target; the blind salvo launches together at T+%.1f instead." % ["Linked salvo" if sync_mode_option.selected == 2 else "Sync impact", float(time_slider.value)])
	var link_lead := _active_friendly()
	var focus_target: Dictionary = _ship(focus_target_id) if focus_target_id != "" else {}
	var link_target := focus_target if (not focus_target.is_empty() and bool(focus_target.get("alive", false))) else _target_of(link_lead)
	if link_requested and link_target.is_empty():
		link_requested = false
	var max_coord_s := FireControlLinksType.APOLLO_COORD_LAG_S if FireControlLinksType.fleet_has_apollo(friendlies) else LINK_MAX_COORD_S
	for entry in entries:
		var key := str(entry["key"])
		if link_requested:
			var coord_lag := LightSpeedType.lag_seconds(Vector2(entry["ship"]["pos"]).distance_to(Vector2(link_lead["pos"])))
			if coord_lag > max_coord_s:
				_log("[color=orange]%s is too far from %s for salvo linking (%.1f s lag > %.0f s limit) and is left out.[/color]" % [entry["ship"]["name"], link_lead["name"], coord_lag, max_coord_s])
				continue
			if not _ship_holds(entry["ship"], link_target):
				_log("%s does not hold a track on %s yet (light lag), so it cannot join the linked salvo." % [entry["ship"]["name"], _shown_name(link_target)])
				continue
			launch_times[key] = float(time_slider.value)
		elif sync_mode_option.selected == 1 and not blind:
			var plan := _impact_plan_for_ship(entry["ship"], focus_target)
			if not bool(plan["feasible"]) or not bool(plan["within_cycle"]) or not bool(plan["within_endurance"]):
				_log("%s cannot meet synchronized impact (%s): launch T+%.1f, powered need %.1fs / %.1fs available." % [entry["ship"]["name"], str(plan.get("reason", "cannot sync")), float(plan["launch_delay"]), float(plan["powered_time"]), float(plan["endurance"])])
				continue
			launch_times[key] = snappedf(float(plan["launch_delay"]), 0.05)
			launch_plans[key] = plan
		else:
			launch_times[key] = float(time_slider.value)
	var remaining := requested_total
	var allocation: Dictionary = {}
	while remaining > 0:
		var assigned_this_pass := false
		for entry in entries:
			var key := str(entry["key"])
			if not launch_times.has(key):
				continue
			var capacity := _ship_launch_capacity_at(entry["ship"], float(launch_times[key]), chosen_mtype)
			var already := int(allocation.get(key, 0))
			if already < capacity and remaining > 0:
				allocation[key] = already + 1
				remaining -= 1
				assigned_this_pass = true
		if not assigned_this_pass:
			break
	# Build 93: compute shared rendezvous point ahead of participating ships for a linked salvo.
	var active_link_id := 0
	var link_rv := Vector2.ZERO
	var link_ships_n := 0
	if link_requested:
		var centroid := Vector2.ZERO
		var link_ships: Array = []
		for entry in entries:
			var lk := str(entry["key"])
			if int(allocation.get(lk, 0)) > 0 and launch_times.has(lk):
				link_ships.append(entry["ship"])
				centroid += Vector2(entry["ship"]["pos"])
		link_ships_n = link_ships.size()
		if link_ships_n >= 2 and not link_target.is_empty():
			centroid /= float(link_ships_n)
			var to_tgt := Vector2(link_target["pos"]) - centroid
			var tgt_dist := to_tgt.length()
			var to_dir := to_tgt.normalized() if tgt_dist > 0.01 else Vector2.RIGHT
			var max_proj := 0.0
			for lship in link_ships:
				max_proj = maxf(max_proj, (Vector2(lship["pos"]) - centroid).dot(to_dir))
			var rv_dist := minf(max_proj + LINK_RV_LEAD, maxf(4.0, tgt_dist * 0.45))
			link_rv = centroid + to_dir * rv_dist
			active_link_id = next_link_id
			next_link_id += 1
			link_groups[active_link_id] = {
				"rv": link_rv,
				"target_id": str(link_target.get("id", "")),
				"expected": link_ships_n,
				"arrived_at": -1.0,
				"merged": false,
				"ballistic": ballistic_check.button_pressed,
				"activation_delay": float(activation_spin.value),
			}
	var queued_total := 0
	var parts := PackedStringArray()
	# Build 68: a group volley spreads over the enemy (fire distribution); linked salvos and explicit
	# enemy-menu focus orders concentrate all selected ships on the chosen target.
	var spread := {}
	if entries.size() > 1 and not blind and active_link_id == 0 and focus_target_id == "":
		var volley: Array = []
		for entry in entries:
			var vkey := str(entry["key"])
			if int(allocation.get(vkey, 0)) > 0 and launch_times.has(vkey):
				volley.append({"ship": entry["ship"], "missiles": int(allocation[vkey])})
		spread = _spread_player_fire(volley, _target_of(_active_friendly()))
	var queued_link_orders := 0
	for entry in entries:
		var key := str(entry["key"])
		var count := int(allocation.get(key, 0))
		if count <= 0 or not launch_times.has(key):
			continue
		var launch_time := float(launch_times[key])
		var before := queue.size()
		var mode_str := "linked" if active_link_id > 0 else ("impact" if sync_mode_option.selected == 1 and not blind else "launch")
		var plan_d: Dictionary = launch_plans.get(key, {})
		var ord_bal: bool = bool(plan_d.get("use_ballistic", ballistic_check.button_pressed))
		var ord_act: float = float(plan_d.get("use_activation", float(activation_spin.value)))
		var order := {"t": launch_time, "kind": "salvo", "shooter": key, "n": count, "probe": chosen_mtype == "probe", "missile_type": chosen_mtype, "ballistic": ord_bal, "off_bore": off_bore_check.button_pressed, "wait_for_arc": wait_arc_check.button_pressed, "activation_delay": ord_act, "sync_group": group_id, "sync_mode": mode_str, "desired_impact_delay": float(impact_delay_spin.value), "link_id": active_link_id}
		var spread_target := ""
		if blind:
			order["blind_point"] = Vector2(blind_at)
			order["target_id"] = ""
			order["wait_for_arc"] = false
		elif active_link_id > 0:
			spread_target = str(link_target.get("id", ""))
			order["target_id"] = spread_target
		elif focus_target_id != "":
			if not focus_target.is_empty() and bool(focus_target.get("alive", false)) and _ship_holds(entry["ship"], focus_target):
				spread_target = focus_target_id
			else:
				_log("%s does not hold a track on %s yet (light lag), so it is left out of this focus salvo." % [entry["ship"]["name"], _shown_name(focus_target)])
				continue
			order["target_id"] = spread_target
		else:
			# Build 81: each ship fires only on a contact it holds itself.
			spread_target = str(spread.get(key, ""))
			if spread_target == "" or not _ship_holds(entry["ship"], _ship(spread_target)):
				spread_target = str(_target_of(entry["ship"]).get("id", ""))
			if spread_target == "":
				_log("%s holds no contact of its own yet (reports travel at light speed), so it is left out of this salvo." % entry["ship"]["name"])
				continue
			order["target_id"] = spread_target
		_queue_add(order, true)
		if queue.size() > before:
			queued_total += count
			if active_link_id > 0:
				queued_link_orders += 1
			parts.append("%s %d at T+%.1f%s" % [entry["ship"]["name"], count, launch_time, " on %s" % _shown_name(_ship(spread_target)) if not spread.is_empty() and spread_target != "" else ""])
	if active_link_id > 0 and link_groups.has(active_link_id):
		link_groups[active_link_id]["expected"] = queued_link_orders
	var mode := "linked salvo" if active_link_id > 0 else ("impact" if sync_mode_option.selected == 1 and not blind else "launch")
	if active_link_id > 0:
		_log("[color=#80f0ff]Linked salvo #%d queued (%d missiles from %d ships on %s; rendezvous %.0f hexes ahead): %s.[/color]" % [active_link_id, queued_total, queued_link_orders, _shown_name(link_target), link_rv.distance_to(Vector2(link_lead["pos"])), ", ".join(parts)])
	else:
		_log("Synchronized %s plan queues %d/%d missiles%s: %s." % [mode, queued_total, requested_total, " (blind)" if blind else "", ", ".join(parts)])
	_update_status()
	queue_redraw()


func _on_time_changed(_v: float) -> void:
	_update_status()
	queue_redraw()


# Build 82/119: height of the visible bottom command panel + messages footer strip.
func _cmd_panel_h() -> float:
	if cmd_panel == null:
		return PANEL_H
	return clampf(cmd_panel.get_combined_minimum_size().y + absf(cmd_panel.offset_bottom), 46.0, size.y * 0.6)


# Build 82/119: true when a map point is over one of the command panel's visible controls or footer buttons.
func _over_cmd_panel(p: Vector2) -> bool:
	if cmd_panel == null:
		return p.y > size.y - PANEL_H
	var global_p: Vector2 = get_global_transform() * p
	if msg_btn != null and msg_btn.is_visible_in_tree() and msg_btn.get_global_rect().has_point(global_p):
		return true
	if copy_btn != null and copy_btn.is_visible_in_tree() and copy_btn.get_global_rect().has_point(global_p):
		return true
	if tactical_radar != null and tactical_radar.is_visible_in_tree() and tactical_radar.get_global_rect().has_point(global_p):
		return true
	if intel_briefing_panel != null and intel_briefing_panel.is_visible_in_tree() and intel_briefing_panel.get_global_rect().has_point(global_p):
		return true
	if orders_drawer_panel != null and orders_drawer_panel.is_visible_in_tree() and orders_drawer_panel.get_global_rect().has_point(global_p):
		return true
	for child in cmd_panel.get_children():
		if not (child is Control) or not (child as Control).is_visible_in_tree():
			continue
		var ctrl: Control = child
		if ctrl is HFlowContainer or ctrl is HBoxContainer:
			for sub in ctrl.get_children():
				if sub is Control and (sub as Control).is_visible_in_tree() and (sub as Control).get_global_rect().has_point(global_p):
					return true
		elif ctrl.get_global_rect().has_point(global_p):
			return true
	return false


func _zoom_to_cluster(world_pos: Vector2) -> void:
	_fly_camera_to(world_pos)
	var target_px: float = 5.2
	var mult: float = maxf(2.2, target_px / maxf(0.1, last_px))
	_zoom_target = clampf(zoom * mult, ZOOM_MIN, ZOOM_MAX)
	_zoom_anchor_screen = last_mid_screen


func _fly_camera_to(world_pos: Vector2) -> void:
	cam_follow = false
	_cam_pan_vel = Vector2.ZERO
	if DisplayServer.get_name() == "headless":
		cam_pos = world_pos
		_cam_fly_active = false
		return
	_cam_target_pos = world_pos
	_cam_fly_active = true
	queue_redraw()


func _try_select_ship(mouse: Vector2, toggle_group: bool = false, remove_from_group: bool = false, double_click: bool = false) -> bool:
	if _over_cmd_panel(mouse):
		return false
	# Build 384: Interactive Tier-3 / Close-Formation Cluster Badges — click selects group / targets lead, double-click zooms in.
	if tactical_map_draw_ops != null:
		var cl: Dictionary = tactical_map_draw_ops.cluster_at_point(mouse)
		if not cl.is_empty():
			var cl_id: String = str(cl.get("id", ""))
			var now_ms_c: int = Time.get_ticks_msec()
			var is_dbl_c: bool = double_click or (not toggle_group and not remove_from_group and cl_id == last_click_ship_id and (now_ms_c - last_click_ship_ms) <= 380)
			last_click_ship_id = cl_id
			last_click_ship_ms = now_ms_c
			var is_host_cl: bool = bool(cl.get("is_hostile", false))
			var lead_id_c: String = str(cl.get("lead_id", ""))
			if is_host_cl:
				var lead_sh: Dictionary = _ship(lead_id_c)
				if not lead_sh.is_empty():
					selected_ship = lead_id_c
					selection_focus = "ship"
					_assign_target(lead_sh, toggle_group)
				if is_dbl_c:
					_zoom_to_cluster(Vector2(cl.get("world_pos", Vector2.ZERO)))
				_update_status()
				queue_redraw()
				return true
			# Friendly cluster: select all living members (control group or spatial task group)
			var alive_c: Dictionary = _alive_map()
			var mems: Array[String] = ControlGroupsType.living_members(cl.get("member_ids", []) as Array, alive_c)
			if not mems.is_empty():
				var focus_id: String = lead_id_c if mems.has(lead_id_c) else mems[0]
				if toggle_group:
					var merged: Array = launch_group.duplicate()
					for mk in mems:
						if not merged.has(mk):
							merged.append(mk)
					_set_launch_group(merged)
				else:
					_set_launch_group(mems)
				selected_ship = focus_id
				selection_focus = "ship"
				solo_pick = ""
				var gn_c: int = int(cl.get("group_num", 0))
				if gn_c > 0:
					_log("[color=#9fd8ff]Selected %s (Group %d, %d ships).[/color]" % [str(cl.get("group_name", "Fleet %d" % gn_c)), gn_c, mems.size()])
				else:
					_log("[color=#9fd8ff]Selected Task Group (%d ships).[/color]" % mems.size())
				var hship_c: Dictionary = _helm_ship()
				if not hship_c.is_empty():
					thrust_slider.set_value_no_signal(clampf(float(hship_c["plan_thrust"]) * float(hship_c["max_speed"]) / maxf(0.001, float(_group_slowest())) * 100.0, 0.0, 100.0))
					_sync_launch_spin(int(_current_launch_capacity()), true)
			if is_dbl_c:
				_zoom_to_cluster(Vector2(cl.get("world_pos", Vector2.ZERO)))
			_update_status()
			queue_redraw()
			return true
	# Nearest ship (or struck/captured hulk, Build 94) inside the click radius wins.
	# Living ships get a slight 4 px tie-breaker when overlapping a hulk. Enemies count while sensors hold them.
	var ship := {}
	var best := SHIP_CLICK_RADIUS
	for candidate in fleet:
		var alive_cand := bool(candidate["alive"])
		if not alive_cand and not _is_hulk(candidate):
			continue
		if _is_hostile(candidate) and not _detected_ship(candidate):
			continue
		var d: float = mouse.distance_to(last_mid_screen + (_displayed_ship_pos(candidate) - last_mid_world) * last_px)
		var score := d + (0.0 if alive_cand else 4.0)
		if d < SHIP_CLICK_RADIUS and score < best:
			best = score
			ship = candidate
	if ship.is_empty():
		return false
	var key := str(ship["id"])
	var friendly := not _is_hostile(ship)
	# Build 94: clicking a struck or captured hulk inspects its status & boarding fight on the ship card
	# without assigning it as a missile target or altering your active launch group.
	if not bool(ship["alive"]):
		selected_ship = key
		selection_focus = "ship"
		_update_status()
		queue_redraw()
		return true
	if not friendly:
		selected_ship = key
		selection_focus = "ship"
		# Clicking an enemy targets it with the selected ship/group; Cmd/Ctrl-click: whole fleet.
		_assign_target(ship, toggle_group)
		_update_status()
		queue_redraw()
		return true

	# Build 124: Unified Battle Map Selection Controls:
	# - Plain Left-Click: select that single ship (double-click selects its whole Control Group / Fleet)
	# - Cmd/Ctrl (or Shift) + Left-Click: add / toggle individual ship in selection
	# - Alt + Left-Click: remove individual ship from selection
	var now_ms := Time.get_ticks_msec()
	var is_dbl := double_click or (not toggle_group and not remove_from_group and key == last_click_ship_id and (now_ms - last_click_ship_ms) <= 360)
	last_click_ship_id = key
	last_click_ship_ms = now_ms
	_apply_friendly_click_selection(key, toggle_group, remove_from_group, is_dbl)
	return true


func _apply_friendly_click_selection(key: String, toggle_group: bool, remove_from_group: bool, select_whole_group: bool) -> void:
	tactical_input_ops._apply_friendly_click_selection(key, toggle_group, remove_from_group, select_whole_group)


func _select_next() -> void:
	var incoming: Array = []
	for m in missiles:
		if not m["dead"] and not bool(m.get("lost", false)) and _is_hostile_salvo(m) and _detected(m):
			incoming.append(m)
	if incoming.is_empty():
		_log("No detected incoming salvos.")
		return
	incoming.sort_custom(func(a, b) -> bool: return a["pos"].distance_to(a["target"]["pos"]) < b["pos"].distance_to(b["target"]["pos"]))
	var idx := 0
	for i in range(incoming.size()):
		if int((incoming[i] as Dictionary).get("id", -1)) == selected_id:
			idx = (i + 1) % incoming.size()
	selected_id = int((incoming[idx] as Dictionary).get("id", -1))
	selection_focus = "salvo"
	_log("Selected detected incoming salvo #%d." % selected_id)
	_update_status()
	queue_redraw()


func _on_clear_queue() -> void:
	queue = []
	_log("Queue cleared.")
	_update_status()
	queue_redraw()


# True if a still-queued salvo order for this ship has reserved the tube.
func _launcher_held_by_queue(ship_id: String, launcher_id: String) -> bool:
	for order in queue:
		if order.get("kind") == "salvo" and str(order.get("ship_id", "")) == ship_id and launcher_id in order.get("launcher_ids", []):
			return true
	return false


func _launcher_reserved_near(ship_id: String, launcher_id: String, launch_time: float) -> bool:
	for order in queue:
		if order.get("kind") != "salvo" or str(order.get("ship_id", "")) != ship_id:
			continue
		if launcher_id in order.get("launcher_ids", []) and absf(float(order["t"]) - launch_time) < LAUNCHER_COOLDOWN:
			return true
	return false


func _reserve_launchers(ship: Dictionary, requested: int, launch_time: float, aim_override: Dictionary = {}) -> Array[String]:
	# Reserve tubes that will bear on the enemy at the planned heading first, then the rest.
	var bearing: Array[String] = []
	var others: Array[String] = []
	var absolute_launch_time := game_time + launch_time
	var facing := float(ship.get("plan_facing", ship["facing"]))
	var aim := aim_override if not aim_override.is_empty() else _target_of(ship)
	for launcher in _effective_launcher_boxes(ship):
		var launcher_id := str(launcher["id"])
		if not _launcher_reserved_near(str(ship["id"]), launcher_id, launch_time) and float(launcher["ready_at"]) <= absolute_launch_time + QUEUE_EPSILON:
			if not aim.is_empty() and _mount_bears_at(ship, _mount_for_tube(ship, launcher_id), aim, facing):
				bearing.append(launcher_id)
			else:
				others.append(launcher_id)
	var chosen: Array[String] = []
	for launcher_id in bearing + others:
		if chosen.size() >= requested:
			break
		chosen.append(launcher_id)
	return chosen


func _reserved_missiles(ship_id: String) -> int:
	var total := 0
	for order in queue:
		if order.get("kind") == "salvo" and str(order.get("ship_id", "")) == ship_id:
			var omtype := str(order.get("missile_type", "probe" if bool(order.get("probe", false)) else "standard"))
			total += int(order.get("n", 0)) * maxi(1, MissileTypesType.mag_cost(omtype))
	return total


func _reserved_missiles_of_type(ship_id: String, missile_type: String) -> int:
	var total := 0
	for order in queue:
		if order.get("kind") == "salvo" and str(order.get("ship_id", "")) == ship_id:
			var omtype := str(order.get("missile_type", "probe" if bool(order.get("probe", false)) else "standard"))
			if omtype == missile_type:
				total += int(order.get("n", 0)) * maxi(1, MissileTypesType.mag_cost(omtype))
	return total


func _cm_cost(share_pct: int) -> int:
	return DefenseResolverType.cm_cost(share_pct, CM_PER_ARRAY)


func _reserved_countermissiles(ship_id: String) -> int:
	var total := 0
	for order in queue:
		if order.get("kind") == "cm" and str(order.get("ship_id", "")) == ship_id:
			total += int(order.get("cm_cost", 0))
	return total


func _cm_order_conflicts(ship_id: String, order_time: float) -> bool:
	for order in queue:
		if order.get("kind") == "cm" and str(order.get("ship_id", "")) == ship_id and absf(float(order["t"]) - order_time) < CM_COOLDOWN:
			return true
	return false


func _queue_add(item: Dictionary, defer_ui: bool = false) -> void:
	item["order_id"] = next_order_id
	next_order_id += 1
	if item["kind"] == "salvo":
		var queued_ship: Dictionary = _ship(str(item.get("shooter", "")))
		if queued_ship.is_empty():
			return
		item["ship_id"] = str(queued_ship.get("id", ""))
		var q_mtype := str(item.get("missile_type", "probe" if bool(item.get("probe", false)) else "standard"))
		var q_cost := maxi(1, MissileTypesType.mag_cost(q_mtype))
		item["launcher_ids"] = _reserve_launchers(queued_ship, int(item["n"]), float(item["t"]), _order_target(item) if item.has("blind_point") else {})
		var sid_q: String = str(queued_ship.get("id", ""))
		var mag_available := maxi(0, int(queued_ship["magazine"]) - _reserved_missiles(sid_q))
		var type_available := maxi(0, MissileTypesType.stock_of(queued_ship, q_mtype) - _reserved_missiles_of_type(sid_q, q_mtype))
		var max_tubes_ammo := mini(int(mag_available / q_cost), int(type_available / q_cost))
		item["n"] = mini(int(item["n"]), mini(item["launcher_ids"].size(), max_tubes_ammo))
		if item["launcher_ids"].size() > int(item["n"]):
			item["launcher_ids"] = item["launcher_ids"].slice(0, int(item["n"]))
		if int(item["n"]) <= 0:
			if type_available < q_cost:
				_log("%s: no unreserved %s missiles remain for another queued order." % [queued_ship["name"], MissileTypesType.display_name(q_mtype)])
			elif mag_available < q_cost:
				_log("%s: no unreserved missiles remain for another queued order." % queued_ship["name"])
			else:
				_log("%s: no unreserved launchers will be ready at T+%.1f s." % [queued_ship["name"], float(item["t"])])
			return
	if item["kind"] == "cm":
		var cm_ship: Dictionary = _ship(str(item.get("shooter", "")))
		if cm_ship.is_empty():
			return
		item["ship_id"] = str(cm_ship.get("id", ""))
		item["cm_cost"] = _cm_cost(int(item["n"]))
		if _cm_order_conflicts(str(cm_ship.get("id", "")), float(item["t"])):
			_log("%s: countermissile launchers are already reserved within %.1f s of T+%.1f." % [cm_ship["name"], CM_COOLDOWN, float(item["t"])])
			return
		var cm_available := int(cm_ship["cm_magazine"]) - _reserved_countermissiles(str(cm_ship.get("id", "")))
		if cm_available < int(item["cm_cost"]):
			_log("%s: queued CM orders leave only %d CMs; this order needs %d." % [cm_ship["name"], cm_available, int(item["cm_cost"])])
			return
	queue.append(item)
	var what := "salvo of %d" % int(item["n"]) if item["kind"] == "salvo" else "%d%% CM array (%d CMs)" % [int(item["n"]), int(item.get("cm_cost", 0))]
	var owner_note := ""
	var reservation_note := ""
	if item["kind"] == "salvo":
		var queued_ship := _ship(str(item.get("shooter", "")))
		owner_note = " for %s" % queued_ship["name"]
		if item.has("blind_point"):
			owner_note += " (blind, at the aim point)"
		reservation_note = " [%d tubes reserved]" % item.get("launcher_ids", []).size()
	_log("Order #%d: queued %s%s at %.1f s (%s)%s." % [int(item["order_id"]), what, owner_note, float(item["t"]), MissileControllerType.timing_band(float(item["t"]), CYCLE_SECONDS), reservation_note])
	if item["kind"] == "salvo":
		var arc_ship: Dictionary = _ship(str(item.get("shooter", "")))
		var arc_target := _order_target(item)
		if arc_target.is_empty():
			if not defer_ui:
				_update_status()
				queue_redraw()
			return
		var bear := _tubes_bearing(arc_ship, arc_target, float(arc_ship.get("plan_facing", arc_ship["facing"])))
		if int(bear["count"]) < int(item["n"]) and not bool(item.get("off_bore", false)):
			var where := "no mount" if (bear["mounts"] as PackedStringArray).is_empty() else ", ".join(bear["mounts"])
			_log("  Warning: at %s's planned heading only %d of %d tubes bear on %s (%s). Turn (try Broadside), allow off-bore tubes, or the salvo will be smaller." % [
				_shown_name(arc_ship), int(bear["count"]), int(bear["total"]), _shown_name(arc_target), where])
	if not defer_ui:
		_update_status()
		queue_redraw()


func _detected(salvo: Dictionary) -> bool:
	if salvo.is_empty() or not salvo.has("id"):
		return false
	if not _is_hostile_salvo(salvo):
		return false
	if salvo.has("_det_f"):
		return bool(salvo["_det_f"])
	var contact_id: String = "salvo-%d" % int(salvo.get("id", -1))
	if contact_manager.is_currently_detected("friendly", contact_id):
		return true
	if game_time <= float(salvo.get("ping_reveal_until_friendly", -1.0)):
		return true
	# Immediate geometry fallback before the next simulation contact update (respects Stealth detect_mult).
	var base_range := SENSOR_RANGE if bool(salvo.get("powered", true)) else PASSIVE_BALLISTIC_MISSILE_RANGE
	var detection_range := base_range * MissileTypesType.detect_mult(str(salvo.get("missile_type", "standard")))
	var det_r_sq := detection_range * detection_range
	var s_pos := Vector2(salvo["pos"])
	for observer in _friendly_ships():
		if observer["alive"] and s_pos.distance_squared_to(Vector2(observer["pos"])) <= det_r_sq:
			return true
	return false


func _on_launch_cm() -> void:
	var af: Dictionary = _active_friendly()
	if af.is_empty() or not bool(af.get("alive", false)):
		return
	var salvo: Dictionary = _find_salvo(selected_id)
	if salvo.is_empty():
		_log("Select an incoming salvo first (click its dot, or use Select next).")
		return
	if not _detected(salvo):
		var base_det_r := SENSOR_RANGE if bool(salvo.get("powered", true)) else PASSIVE_BALLISTIC_MISSILE_RANGE
		var detect_range := base_det_r * MissileTypesType.detect_mult(str(salvo.get("missile_type", "standard")))
		_log("Salvo #%d is not detected yet (detection range %d)." % [int(salvo.get("id", -1)), int(detect_range)])
		return
	if state == "exec" or state == "pause":
		# Reactive: the countermissiles go out now, while the turn is running or paused.
		_launch_cm(af, salvo, int(cm_spin.value))
		return
	_queue_add({"t": time_slider.value, "kind": "cm", "salvo_id": selected_id, "n": int(cm_spin.value), "shooter": str(af.get("id", ""))})


func _on_messages_toggled(on: bool) -> void:
	log_box.visible = on
	copy_btn.visible = on
	_layout_tactical_hud()


# Mouse wheel and two-finger trackpad scrolling over the log scroll the log, never the map zoom.
func _on_log_input(event: InputEvent) -> void:
	tactical_input_ops._on_log_input(event)


func _on_copy_messages() -> void:
	# Copies the whole log, plain text, to the clipboard.
	_flush_log()
	DisplayServer.clipboard_set(log_box.get_parsed_text())
	_log("Messages copied to the clipboard.")


func _on_resume() -> void:
	if state == "pause":
		state = "exec"
		pause_reason = ""
		_log("Turn resumed.")
		_update_status()


static func should_interrupt_for_ping(p: Dictionary) -> bool:
	return str(p.get("side", "")) == "hostile" and bool(p.get("heard", false)) and not bool(p.get("done", false))


func _approach_interrupt_reason() -> String:
	for e in hostiles:
		if bool(e.get("alive", false)) and contact_manager.is_currently_detected("friendly", str(e["id"])):
			return "enemy contact"
	for m in missiles:
		if not bool(m.get("dead", false)) and not bool(m.get("lost", false)) and not bool(m.get("probe", false)) and _is_hostile_salvo(m) and _detected(m):
			return "incoming ordnance"
	for p in pings:
		if should_interrupt_for_ping(p):
			return "enemy active ping"
	return ""


func _on_to_contact() -> void:
	if approach_active:
		_stop_approach("manual stop", state == "exec")
		return
	if state != "plan" or replay_mode:
		return
	var reason := _approach_interrupt_reason()
	if reason != "":
		_log("[color=#ffd657]Already have %s — stay in 10s tactical mode.[/color]" % reason)
		_update_status()
		return
	approach_active = true
	approach_cycles = 0
	approach_prev_speed = sim_speed
	_set_sim_speed(APPROACH_SPEED, "Approach to Contact")
	_log("[color=#9fd8ff]Approach to Contact engaged (8x, max %d cycles). Press Space to pause.[/color]" % APPROACH_MAX_CYCLES)
	_on_commit()


func _stop_approach(reason: String, pause_now: bool) -> void:
	if not approach_active:
		return
	approach_active = false
	_set_sim_speed(approach_prev_speed)
	_log("[color=#ffd657]Approach to Contact halted: %s.[/color]" % reason)
	if pause_now and state == "exec":
		if GameSettingsType.is_continuous_mode():
			_enter_continuous_plan_pause(reason)
			return
		state = "pause"
		pause_reason = reason
	_update_status()


func _toggle_tactical_flow_mode() -> void:
	if replay_mode:
		return
	var next_mode: String = "wego" if GameSettingsType.is_continuous_mode() else "continuous"
	GameSettingsType.set_tactical_flow_mode(next_mode, true)
	_on_tactical_flow_changed(next_mode)


func _on_tactical_flow_changed(new_mode: String) -> void:
	if new_mode == "continuous":
		_log("[color=#80f5d8]Tactical flow: Continuous (Pause & Order) — press %s or click Pause anytime to issue orders.[/color]" % GameSettingsType.hotkey_label("commit_turn"))
		if state == "pause" and not replay_mode:
			var pr_hold: String = pause_reason if pause_reason != "" else "Paused"
			_enter_continuous_plan_pause(pr_hold)
			return
	else:
		_log("[color=#9fd8ff]Tactical flow: 10s WeGo (Classic) — battle pauses automatically at every 10s cycle.[/color]")
	_update_status()
	queue_redraw()


func _on_commit_or_pause() -> void:
	if replay_mode:
		return
	if GameSettingsType.is_continuous_mode():
		if state == "exec":
			_enter_continuous_plan_pause("Manual pause")
			return
		if state == "pause":
			_on_resume()
			return
	else:
		# Build 407 (Packet 10): Unlock Space / button inspect-pause during 10s WeGo execution.
		if state == "exec":
			state = "pause"
			pause_reason = "Inspect pause"
			if tactical_audio != null:
				tactical_audio.play("ui_click")
			_log("[color=#ffd657]❚❚ INSPECT PAUSE: Battle held mid-cycle. Adjust Wedge/EW/CM/Pods, click Plan Now, or press %s to resume.[/color]" % GameSettingsType.hotkey_label("commit_turn"))
			_update_status()
			queue_redraw()
			return
		if state == "pause":
			_on_resume()
			return
	_on_commit()


func _on_drop_to_planning_now() -> void:
	if replay_mode or state != "pause":
		return
	var reason_txt: String = pause_reason if pause_reason != "" else "Dropped to planning"
	_enter_continuous_plan_pause(reason_txt)
	_log("[color=#80f5d8]Dropped to Planning Now (Cycle %d) — full fleet orders unlocked.[/color]" % turn)


func _run_cycle_end_periodic(elapsed: float) -> void:
	_continuous_periodic_accum += maxf(0.0, elapsed)
	while _continuous_periodic_accum >= CYCLE_SECONDS - 0.001:
		_continuous_periodic_accum = maxf(0.0, _continuous_periodic_accum - CYCLE_SECONDS)
		for s in fleet:
			engineering_ops._resolve_overthrust_burnout(s)
			damage_control_ops._damage_control(s)
			_update_stamina(s)
		if pod_ops != null:
			pod_ops.on_cycle_end(CYCLE_SECONDS)
		QShipOpsType.tick_cycle_end(fleet)
		if mutiny_ops != null:
			mutiny_ops.tick_cycle_end()
		for s in hostiles:
			strike_ops._ai_consider_surrender(s)
		strike_ops._ai_consider_fleet_surrender()
		if GameSettingsType.is_continuous_mode():
			_escort_checks()
			_last_escort_check_gt = game_time
		if scenario_rt != null:
			scenario_rt.on_cycle_end()


func _enter_continuous_plan_pause(reason: String = "Manual pause") -> void:
	if replay_mode or (state != "exec" and state != "pause"):
		return
	var elapsed: float = clampf(cycle_t, 0.0, CYCLE_SECONDS)
	if cycle_event_log != null and not cycle_event_log.sealed:
		cycle_event_log.duration = maxf(0.1, elapsed)
		cycle_event_log.finish(_battle_snapshot())
		if elapsed >= 0.25:
			replay_history.append(cycle_event_log)
			if replay_ops != null:
				replay_ops.cache_sealed_cycle(cycle_event_log)
			if replay_history.size() > 40:
				replay_history.remove_at(0)
				if replay_cycle_option != null and replay_cycle_option.item_count > 0:
					replay_cycle_option.remove_item(0)
			if replay_cycle_option != null:
				if replay_cycle_option.item_count == 0:
					replay_cycle_option.clear()
				replay_cycle_option.add_item("Cycle %d (%.1fs)" % [int(cycle_event_log.cycle_number), elapsed])
				replay_cycle_option.select(replay_cycle_option.item_count - 1)
				replay_cycle_option.disabled = false
	var carry: Array = []
	for q in queue:
		var qt: float = float(q.get("t", 0.0))
		if qt > elapsed - QUEUE_EPSILON:
			q["t"] = maxf(0.0, qt - elapsed)
			carry.append(q)
	queue = carry
	_run_cycle_end_periodic(elapsed)
	if battle_end_pending:
		_end_game()
		return
	_sim_accum = 0.0
	state = "plan"
	pause_reason = reason
	turn += 1
	cycle_t = 0.0
	if time_slider != null:
		time_slider.value = 0.0
	_sync_launch_spin(_current_launch_capacity(), launch_spin_auto_full)
	if tactical_audio != null:
		tactical_audio.play("ui_click")
	_update_status()
	queue_redraw()


func _on_commit(silent_auto: bool = false) -> void:
	if state != "plan":
		return
	state = "exec"
	pause_reason = ""
	# Build 82: every aiming mode ends at the commit (the aiming line used to stay on screen).
	blind_aiming = false
	fire_aiming = false
	probe_aiming = false
	board_aiming = false
	move_pending = false
	if tactical_hud_ops != null:
		tactical_hud_ops.close_orders_drawer()
	cycle_t = 0.0
	event_sample_accum = 0.0
	cm_decision_accum = CM_DECISION_INTERVAL
	contact_update_accum = CONTACT_UPDATE_INTERVAL
	intel_pulse_accum = INTEL_PULSE_SCAN_INTERVAL
	if not silent_auto and tactical_audio != null:
		tactical_audio.play("ui_commit")
	cycle_event_log = CycleEventLogType.new()
	cycle_event_log.begin(turn, game_time, _battle_snapshot(), CYCLE_SECONDS)
	_record_event("orders_committed", {"queued_orders": queue.size()})
	withdraw_ops._check_player_changes()
	withdraw_ops._ai_consider_withdraw()
	enemy_fire_ops._ai_plan_all()
	_ai_qship_bait_override()
	if pod_ops != null:
		pod_ops.ai_plan_hostile_pods()
		_auto_roll_friendly_pods()
	if lac_ops != null:
		lac_ops.ai_step()
	_fire_queued_pings()
	strike_ops._send_queued_demand()
	strike_ops._ai_consider_demand()
	sensor_assets_ops._ai_consider_sat_hack()
	sensor_assets_ops._ai_consider_satellite()
	sensor_assets_ops._ai_consider_minefield()
	sensor_assets_ops._ai_consider_tactical_pulses()
	_fire_queued_probes()
	_fire_manual_salvos()
	boarding_ops._launch_queued_boarding()
	boarding_ops._ai_consider_boarding()
	_command_checks()
	if not GameSettingsType.is_continuous_mode() or _last_escort_check_gt < 0.0 or (game_time - _last_escort_check_gt) >= CYCLE_SECONDS - 0.001:
		_escort_checks()
		_last_escort_check_gt = game_time
	_update_status()


func _gui_input(event: InputEvent) -> void:
	if tactical_input_ops != null:
		tactical_input_ops._gui_input(event)


# ---------- pre-battle placement ----------

func _screen_to_world(p: Vector2) -> Vector2:
	return tactical_input_ops._screen_to_world(p)


# The friendly ship under the cursor (id), or "" if none.
func _friendly_at(p: Vector2) -> String:
	return tactical_input_ops._friendly_at(p)


func _centroid(ships: Array) -> Vector2:
	return tactical_input_ops._centroid(ships)


# Opens the placement step: the clock stops, friendly ships are pulled into their zone, the panel opens.
func _begin_placement() -> void:
	tactical_input_ops._begin_placement()


# Moves the selected group (or just the dragged ship) with the cursor. A group moves as a unit: if any
# member would leave the zone, the step is halved until everyone fits, so the formation keeps its shape.
func _drag_placed_ships(world: Vector2) -> void:
	tactical_input_ops._drag_placed_ships(world)


# Lays a formation out around origin. The shape is kept: the origin is moved inside the zone, then the
# spacing is shrunk until every ship fits. Ships are never squashed onto the zone edge, so they cannot overlap.
func _fit_formation(offsets: Array, origin: Vector2, facing: float) -> Array:
	return tactical_input_ops._fit_formation(offsets, origin, facing)


# Places the selected ships in the chosen formation around the first selected ship (the guide).
func _on_place_form_pressed() -> void:
	tactical_input_ops._on_place_form_pressed()


# Ends placement: the flagship is the ship at #1 in the deployment list (the first living friendly).
func _on_start_battle_pressed() -> void:
	tactical_input_ops._on_start_battle_pressed()


# Build 78 fix: formations made before or during placement kept their anchor (the point their
# stations hang from) where they were formed, while placement moved the ships: clamped into the
# zone, or dragged. At the start every member then steered back to its old station, and a new move
# order started from there too. Now each of your formations is planned again around the ships as
# placed, facing the way its lead faces, with no leftover course or move order.
# Build 79 (owner): control groups made during placement are separate fleets. A formation whose
# ships belong to different control groups (or partly to none) is split: each group with two or more
# ships becomes its own formation of the same type and spacing; single ships and ungrouped ships
# sail alone (ungrouped ships keep a formation together if two or more were in it). A ship in two
# groups goes with the lower group number. _reanchor_formations then sets each one up where it is.
# Build 124: With Tactical Fleets unified 1-to-1 with Control Groups, starting battle simply
# reconciles each active Control Group's formation cleanly around where its ships were placed.
func _split_formations_by_groups() -> void:
	var nums: Array = control_groups.keys()
	nums.sort()
	for raw_n in nums:
		_sync_group_formation(int(raw_n), false)


func _reanchor_formations() -> void:
	var redo: Array = []
	for fid in formations.keys():
		var form: Dictionary = formations[fid]
		var members := _formation_members(form, ship_index)
		if members.size() < 2 or _is_hostile(members[0]):
			continue
		redo.append({"members": members, "type": str(form["type"]), "spacing": float(form["spacing"])})
		form["anchor"] = {}
	for r in redo:
		var members: Array = r["members"]
		for s in members:
			s["vel"] = Vector2.ZERO
			s["plan_thrust"] = 0.0
		_form_up(members, str(r["type"]), float(r["spacing"]), true)
		for s in members:
			s["formation_settled"] = true
	if not redo.is_empty():
		_log("[color=#9fd8ff]%d formation%s set up where you placed %s.[/color]" % [redo.size(), "" if redo.size() == 1 else "s", "it" if redo.size() == 1 else "them"])


# The lead button beside a group: the selected ship, if it is in that group, becomes its lead.
func _set_group_lead(number: int) -> void:
	if not control_groups.has(number):
		_log("Control group %d is empty." % number)
		return
	var key := selected_ship
	var members: Array = control_groups[number]
	if not members.has(key):
		_log("Select a ship that belongs to control group %d to make it the lead." % number)
		return
	group_leads[number] = key
	var gfid := int(group_formations.get(number, 0))
	if gfid > 0 and formations.has(gfid):
		(formations[gfid] as Dictionary)["lead_id"] = key
	_log("%s leads %s (Group %d)." % [_ship(key)["name"], ControlGroupsType.fleet_label(group_names, number), number])
	_update_status()


# Corners of the friendly deployment zone in world coordinates (empty before placement).
func _zone_corners() -> Array:
	if place_anchor.distance_to(place_enemy_anchor) < 0.001:
		return []
	var toward := (place_enemy_anchor - place_anchor).normalized()
	var rear := -toward
	var side := Vector2(-rear.y, rear.x)
	var half := DeploymentZoneType.WIDTH / 2.0
	var depth := DeploymentZoneType.DEPTH
	return [
		place_anchor + side * half,
		place_anchor - side * half,
		place_anchor - side * half + rear * depth,
		place_anchor + side * half + rear * depth,
	]


# Friendly deployment zone(s), drawn as glowing yellow outlines. Supports multi-zone scenarios.
func _draw_friendly_zones() -> void:
	var custom_zones: Array = scenario_rt.friendly_zones() if scenario_rt != null else []
	if not custom_zones.is_empty():
		var zfont := ThemeDB.fallback_font
		for z in custom_zones:
			var zr := ScenarioDataType.zone_rect(z)
			var tl := last_mid_screen + (zr.position - last_mid_world) * last_px
			var br := last_mid_screen + (zr.end - last_mid_world) * last_px
			var sr := Rect2(tl, br - tl)
			draw_rect(sr, Color(1.0, 0.85, 0.2, 0.05))
			draw_rect(sr, Color(1.0, 0.85, 0.2, 0.22), false, 4.0)
			draw_rect(sr, Color(1.0, 0.85, 0.2, 0.9), false, 1.5)
			draw_string(zfont, tl + Vector2(6, 15), str(z.get("name", "Deploy Zone")), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.88, 0.35))
		return
	var world_corners := _zone_corners()
	if world_corners.is_empty():
		return
	var corners := PackedVector2Array()
	for p in world_corners:
		corners.append(last_mid_screen + (p - last_mid_world) * last_px)
	var fill := PackedVector2Array(corners)
	draw_colored_polygon(fill, Color(1.0, 0.85, 0.2, 0.04))
	corners.append(corners[0])
	draw_polyline(corners, Color(1.0, 0.85, 0.2, 0.10), 10.0)
	draw_polyline(corners, Color(1.0, 0.85, 0.2, 0.22), 5.0)
	draw_polyline(corners, Color(1.0, 0.85, 0.2, 0.9), 1.5)


func _try_select_missile(mouse: Vector2) -> bool:
	return tactical_input_ops._try_select_missile(mouse)


func _wheel_click(mouse: Vector2) -> bool:
	return tactical_input_ops._wheel_click(mouse)


# The whole-degree heading that brings the most tubes to bear on the target. Ties prefer the
# broadside with more surviving sidewall boxes, then the heading closest to the current plan.
func _best_broadside_heading(ship: Dictionary, target: Dictionary) -> Dictionary:
	# Build 318/321: precompute surviving mount arc specs once and run pure-float sector tests
	# (coarse 5-deg pass + 1-deg refinement around best candidates -> exact 1-deg optimal heading).
	var arc_info: Dictionary = _mount_arc_specs(ship)
	var specs: Array = arc_info["specs"]
	var total: int = int(arc_info["total"])
	var current := float(ship.get("plan_facing", ship["facing"]))
	if specs.is_empty():
		return {"heading": current, "count": 0, "total": total}
	var to_ang: float = (Vector2(target["pos"]) - Vector2(ship["pos"])).angle()
	var port_sw: int = DamageResolverType.sidewall_boxes_left(ship, "port")
	var stbd_sw: int = DamageResolverType.sidewall_boxes_left(ship, "starboard")
	var best_count := -1
	var best_sw := -1
	var best_turn := INF
	var best := current
	var coarse_best_steps: Array[int] = []
	for step in range(0, 360, 5):
		var heading := deg_to_rad(float(step))
		var rel := wrapf(to_ang - heading, -PI, PI)
		var count := 0
		for sp in specs:
			var hw: float = float(sp["half_rad"])
			if hw >= PI - 0.001 or absf(wrapf(rel - float(sp["center"]), -PI, PI)) <= hw:
				count += int(sp["count"])
		var sw_left: int = port_sw if rel < 0.0 else stbd_sw
		var turn_amount := absf(wrapf(heading - current, -PI, PI))
		if count > best_count or (count == best_count and sw_left > best_sw):
			best_count = count
			best_sw = sw_left
			coarse_best_steps.clear()
			coarse_best_steps.append(step)
			best_turn = turn_amount
			best = heading
		elif count == best_count and sw_left == best_sw:
			coarse_best_steps.append(step)
			if turn_amount < best_turn:
				best_turn = turn_amount
				best = heading
	for base_deg in coarse_best_steps:
		for d_off in range(-4, 5):
			if d_off == 0:
				continue
			var step_i := posmod(base_deg + d_off, 360)
			var heading := deg_to_rad(float(step_i))
			var rel := wrapf(to_ang - heading, -PI, PI)
			var count := 0
			for sp in specs:
				var hw: float = float(sp["half_rad"])
				if hw >= PI - 0.001 or absf(wrapf(rel - float(sp["center"]), -PI, PI)) <= hw:
					count += int(sp["count"])
			var sw_left: int = port_sw if rel < 0.0 else stbd_sw
			var turn_amount := absf(wrapf(heading - current, -PI, PI))
			if count > best_count or (count == best_count and (sw_left > best_sw or (sw_left == best_sw and turn_amount < best_turn))):
				best_count = count
				best_sw = sw_left
				best_turn = turn_amount
				best = heading
	return {"heading": best, "count": best_count, "total": total}


func _on_broadside() -> void:
	if state != "plan" or not _any_alive(hostiles):
		return
	_detach_solo()
	# Every ship in the firing group or the formation turns, and all of them cut their drives.
	var ships: Array = []
	for entry in _launch_group_ships():
		if not ships.has(entry["ship"]):
			ships.append(entry["ship"])
	for ship in _move_group():
		if not ships.has(ship):
			ships.append(ship)
	if ships.is_empty():
		ships = [_active_friendly()]
	var turned := 0
	for ship in ships:
		if not bool(ship["alive"]):
			continue
		# A formation turns as one: its anchor takes the lead ship's best broadside heading.
		var bs_ship: Dictionary = ship
		if str(ship.get("id", "")).begins_with("formation-"):
			bs_ship = _formation_guide(_active_friendly())
		var bs_aim := _target_of(bs_ship)
		if bs_aim.is_empty():
			continue
		turned += 1
		var pick := _best_broadside_heading(bs_ship, bs_aim)
		ship["plan_facing"] = float(pick["heading"])
		# Cut the drive and coast: the ship keeps its current velocity while it turns, so ships
		# flying together stay together. Moving the throttle again ends the coast.
		if float(ship.get("plan_thrust", 0.0)) > 0.01:
			ship["pre_coast_thrust"] = float(ship["plan_thrust"])
		ship["coast"] = true
		_log("%s heading planned: %d deg, bringing %d of %d tubes to bear on %s. Drive off: coasting at %.1f hexes/s." % [
			ship["name"], int(round(rad_to_deg(wrapf(float(pick["heading"]), -PI, PI)))), int(pick["count"]), int(pick["total"]), _shown_name(bs_aim),
			Vector2(ship["vel"]).length()])
	if turned == 0:
		_log("Broadside needs a contact: none of the selected ships holds an enemy on its sensors yet.")
		return
	thrust_slider.set_value_no_signal(0.0)
	_update_status()
	queue_redraw()


# Build 321: Rotate selected ship(s) 180 deg onto the opposite broadside while coasting cleanly.
func _on_swap_broadside() -> void:
	if state != "plan":
		return
	_detach_solo()
	var ships: Array = []
	for entry in _launch_group_ships():
		if not ships.has(entry["ship"]):
			ships.append(entry["ship"])
	for ship in _move_group():
		if not ships.has(ship):
			ships.append(ship)
	if ships.is_empty():
		var act_f: Dictionary = _active_friendly()
		if not act_f.is_empty():
			ships = [act_f]
	var swapped := 0
	for ship in ships:
		if not bool(ship.get("alive", false)):
			continue
		swapped += 1
		var cur_hdg: float = float(ship.get("plan_facing", ship["facing"]))
		var new_hdg: float = wrapf(cur_hdg + PI, -PI, PI)
		ship["plan_facing"] = new_hdg
		if float(ship.get("plan_thrust", 0.0)) > 0.01:
			ship["pre_coast_thrust"] = float(ship["plan_thrust"])
		ship["coast"] = true
		var sw_ship: Dictionary = _formation_guide(_active_friendly()) if str(ship.get("id", "")).begins_with("formation-") else ship
		var p_left: int = DamageResolverType.sidewall_boxes_left(sw_ship, "port")
		var p_max: int = DamageResolverType.sidewall_track(sw_ship, "port").size()
		var s_left: int = DamageResolverType.sidewall_boxes_left(sw_ship, "starboard")
		var s_max: int = DamageResolverType.sidewall_track(sw_ship, "starboard").size()
		_log("%s swapping broadside (180° -> %d deg): Port SW %d/%d, Starboard SW %d/%d. Drive off: coasting at %.1f hexes/s." % [
			str(ship["name"]), int(round(rad_to_deg(new_hdg))), p_left, p_max, s_left, s_max, Vector2(ship["vel"]).length()])
	if swapped == 0:
		return
	swap_broadside_ordered = true
	thrust_slider.set_value_no_signal(0.0)
	_update_status()
	queue_redraw()


# ---------- maneuver orders on the time bar ----------

func _maneuver_tag(kind: String) -> String:
	for entry in MANEUVERS:
		if str(entry[0]) == kind:
			return str(entry[2])
	return "MAN"


func _maneuver_name(kind: String) -> String:
	for entry in MANEUVERS:
		if str(entry[0]) == kind:
			return str(entry[1])
	return kind


# Seconds a ship needs to turn from one heading to another using its vacuum pivot rate.
func _turn_seconds(ship: Dictionary, from_heading: float, to_heading: float) -> float:
	return ShipMotionType.turn_seconds(from_heading, to_heading, _pivot_rate_rad(ship, true))


# The heading a ship will be steering for at time t, from its current plan plus queued turns.
func _planned_heading_at(ship: Dictionary, key: String, t: float) -> float:
	var heading := float(ship.get("plan_facing", ship["facing"]))
	var best_t := -1.0
	for q in queue:
		if str(q.get("kind", "")) != "maneuver" or str(q.get("shooter", "")) != key:
			continue
		if float(q["t"]) <= t + QUEUE_EPSILON and float(q["t"]) >= best_t and q.has("heading"):
			best_t = float(q["t"])
			heading = float(q["heading"])
	return heading


func _on_queue_maneuver() -> void:
	if state != "plan" or replay_mode:
		return
	_detach_solo()
	var kind := str(MANEUVERS[maneuver_option.selected][0])
	var t := float(time_slider.value) + (CYCLE_SECONDS if (carryover_check != null and carryover_check.button_pressed) else 0.0)
	var keys: Array = []
	if selected_ship in launch_group and launch_group.size() > 1:
		for key in launch_group:
			keys.append(str(key))
	else:
		var af_m: Dictionary = _active_friendly()
		if af_m.is_empty():
			return
		keys.append(str(af_m.get("id", "")))
	var formations_done := {}
	for key in keys:
		var ship: Dictionary = _ship(str(key))
		if ship.is_empty() or not bool(ship.get("alive", false)):
			continue
		# In a formation a helm order is one order for the whole formation, given to its anchor.
		var helm := ship
		var fid := int(ship.get("formation_id", 0))
		if kind in HELM_MANEUVERS and formations.has(fid):
			if formations_done.has(fid):
				continue
			formations_done[fid] = true
			helm = formations[fid]["anchor"]
		var item := {"kind": "maneuver", "maneuver": kind, "t": t, "shooter": key, "ship_id": str(ship.get("id", ""))}
		var before := _planned_heading_at(helm, key, t)
		match kind:
			"turn":
				item["heading"] = float(helm["plan_facing"])
				if t > QUEUE_EPSILON:
					# The wheel set this heading; hold the current one until the order comes due.
					helm["plan_facing"] = float(helm["facing"])
					before = float(helm["facing"])
			"turn_back":
				item["heading"] = float(helm["facing"])
			"thrust":
				# Stored in hex/s, so it means the same whether a ship or a formation carries it out.
				var resume_t := float(helm["plan_thrust"])
				if resume_t <= 0.01:
					resume_t = maxf(float(helm.get("pre_coast_thrust", 0.0)), 0.75)
				item["speed"] = resume_t * float(helm["max_speed"])
				item["thrust"] = resume_t
		item["order_id"] = next_order_id
		next_order_id += 1
		queue.append(item)
		var note := ""
		var target_heading := before
		if item.has("heading"):
			target_heading = float(item["heading"])
		elif kind == "broadside" and not _target_of(ship).is_empty():
			target_heading = float(_best_broadside_heading(ship, _target_of(ship))["heading"])
		if kind in ["turn", "turn_back", "broadside"]:
			var secs := _turn_seconds(ship, before, target_heading)
			var done := t + secs
			note = " Turn of %d deg takes about %.1f s, done by T+%.1f." % [
				int(round(rad_to_deg(absf(wrapf(target_heading - before, -PI, PI))))), secs, done]
			if done > CYCLE_SECONDS + QUEUE_EPSILON:
				note += " [color=orange]That runs past the end of this cycle; the turn finishes next cycle.[/color]"
		if kind == "thrust":
			note = " Throttle %.1f hex/s." % float(item["speed"])
		_log("Order #%d: %s for %s at T+%.1f.%s" % [int(item["order_id"]), _maneuver_name(kind), helm["name"], t, note])
	predict_key = ""
	_update_status()
	queue_redraw()


# Carries out a maneuver order. live is false when the path preview runs it on a copy.
func _apply_maneuver(ship: Dictionary, q: Dictionary, live: bool) -> void:
	if ship.is_empty():
		return
	var kind := str(q.get("maneuver", ""))
	# In a formation, helm orders for any member go to the formation's anchor and every ship keeps
	# station on it. The lead ship's bridge and crew carry the order out. (Prediction copies get
	# their anchor copy in q["_preview_anchor"].)
	var bridge_ship := ship
	var helm := ship
	var to_anchor := false
	if kind in HELM_MANEUVERS:
		var fid := int(ship.get("formation_id", 0))
		if live and formations.has(fid):
			helm = formations[fid]["anchor"]
			to_anchor = true
			var lead := _formation_guide(ship)
			if not lead.is_empty():
				bridge_ship = lead
		elif not live and q.has("_preview_anchor"):
			helm = q["_preview_anchor"]
			to_anchor = true
		# A helm order takes over from a move order when it runs.
		if helm.has("dest"):
			helm.erase("dest")
			helm.erase("waypoints")
			if live:
				_log("%s: move order replaced by order #%d." % [helm.get("name", "ship"), int(q.get("order_id", 0))])
	# Turning and thrust need a working bridge (C6.441). Cutting the drive and the wedge do not.
	if live and kind in ["turn", "turn_back", "broadside", "thrust"]:
		var reason := _disabled_reason(bridge_ship)
		if reason != "":
			_log("%s cannot carry out order #%d: %s." % [bridge_ship["name"], int(q.get("order_id", 0)), reason])
			return
		if not _command_ok(bridge_ship, "apply thrust" if kind == "thrust" else "turn"):
			return
	if to_anchor:
		match kind:
			"turn", "turn_back":
				helm["plan_facing"] = float(q["heading"])
			"broadside":
				var bs_target: Dictionary = q["_preview_target"] if not live and q.has("_preview_target") else _target_of(bridge_ship)
				if not bs_target.is_empty():
					helm["plan_facing"] = float(_best_broadside_heading(bridge_ship, bs_target)["heading"])
				if float(helm.get("plan_thrust", 0.0)) > 0.01:
					helm["pre_coast_thrust"] = float(helm["plan_thrust"])
				helm["coast"] = true
			"coast":
				if float(helm.get("plan_thrust", 0.0)) > 0.01:
					helm["pre_coast_thrust"] = float(helm["plan_thrust"])
				helm["coast"] = true
			"thrust":
				helm["coast"] = false
				var t_anchor := clampf(float(q.get("speed", float(q.get("thrust", 0.0)) * float(ship["max_speed"]))) / maxf(0.001, float(helm["max_speed"])), 0.0, 1.0)
				if t_anchor <= 0.01:
					t_anchor = maxf(float(helm.get("pre_coast_thrust", 0.0)), 0.75)
				helm["plan_thrust"] = t_anchor
				helm["pre_coast_thrust"] = t_anchor
				if live:
					var h_fid := int(ship.get("formation_id", 0))
					if formations.has(h_fid):
						for fm in _formation_members(formations[h_fid], ship_index):
							if bool(fm.get("alive", false)) and _disabled_reason(fm) == "":
								fm["coast"] = false
		if live:
			var form_what := _maneuver_name(kind)
			if kind in ["turn", "turn_back", "broadside"]:
				form_what += ", heading %d deg" % int(round(rad_to_deg(wrapf(float(helm["plan_facing"]), -PI, PI))))
			_record_event("maneuver", {"ship_id": str(bridge_ship.get("id", "")), "maneuver": kind, "heading_deg": rad_to_deg(float(helm["plan_facing"]))})
			_log("%s: %s (order #%d)." % [helm["name"], form_what, int(q.get("order_id", 0))])
		return
	match kind:
		"turn", "turn_back":
			ship["plan_facing"] = float(q["heading"])
		"broadside":
			if not _target_of(ship).is_empty():
				var bs_target: Dictionary = _target_of(ship)
				if not live and q.has("_preview_target"):
					bs_target = q["_preview_target"]
				ship["plan_facing"] = float(_best_broadside_heading(ship, bs_target)["heading"])
			if float(ship.get("plan_thrust", 0.0)) > 0.01:
				ship["pre_coast_thrust"] = float(ship["plan_thrust"])
			ship["coast"] = true
		"coast":
			if float(ship.get("plan_thrust", 0.0)) > 0.01:
				ship["pre_coast_thrust"] = float(ship["plan_thrust"])
			ship["coast"] = true
		"thrust":
			ship["coast"] = false
			var t_single := 0.0
			if q.has("speed"):
				t_single = clampf(float(q["speed"]) / maxf(0.001, float(ship["max_speed"])), 0.0, 1.0)
			else:
				t_single = float(q.get("thrust", ship["plan_thrust"]))
			if t_single <= 0.01:
				t_single = maxf(float(ship.get("pre_coast_thrust", 0.0)), 0.75)
			ship["plan_thrust"] = t_single
			ship["pre_coast_thrust"] = t_single
		"wedge_port", "wedge_starboard", "wedge_level":
			if live:
				var wedge_side := ""
				if kind == "wedge_port":
					wedge_side = "port"
				elif kind == "wedge_starboard":
					wedge_side = "starboard"
				_order_wedge(ship, wedge_side)
	if live:
		_record_event("maneuver", {"ship_id": str(ship.get("id", "")), "maneuver": kind, "heading_deg": rad_to_deg(float(ship["plan_facing"]))})
		var what := _maneuver_name(kind)
		if kind in ["turn", "turn_back", "broadside"]:
			what += ", heading %d deg" % int(round(rad_to_deg(wrapf(float(ship["plan_facing"]), -PI, PI))))
		_log("%s: %s (order #%d)." % [ship["name"], what, int(q.get("order_id", 0))])


# ---------- simulation ----------

# New game sits behind the Options drawer and needs a second press within 3 seconds, so it cannot be hit by accident.
func _on_new_game_pressed() -> void:
	var now := Time.get_ticks_msec()
	if now < new_game_armed_until:
		new_game_armed_until = 0
		_new_game()
		return
	new_game_armed_until = now + 3000
	_log("Press New game again within 3 s to end this battle.")
	_refresh_new_game_button()


func _refresh_new_game_button() -> void:
	if new_game_btn == null:
		return
	if new_game_armed_until > 0 and Time.get_ticks_msec() >= new_game_armed_until:
		new_game_armed_until = 0
	new_game_btn.text = "Confirm new game" if new_game_armed_until > 0 else "New game..."


# Phase, cycle, and replay tiles. They lead the estimate row, so the bar needs only one row for state.
func _phase_tiles() -> Array:
	var tiles: Array = [{"label": "PHASE", "value": state.to_upper(), "color": Color(0.35, 0.9, 1.0)}]
	if replay_mode and replay_log != null:
		tiles.append({"label": "REPLAY", "value": "cycle %d, locked" % int(replay_log.cycle_number), "warn": true})
		tiles.append({"label": "TIME", "value": "%.2f / %.2f s" % [replay_time, float(replay_log.duration)]})
	elif state == "exec":
		tiles.append({"label": "CYCLE", "value": "%.1f / %.0f s" % [cycle_t, CYCLE_SECONDS]})
	elif state == "pause":
		tiles.append({"label": "PAUSED", "value": pause_reason if pause_reason != "" else "paused", "warn": true})
	return tiles


func _refresh_roster() -> void:
	if fleet_roster == null:
		return
	var rows: Array = []
	for ship in friendlies:
		var key := str(ship["id"])
		var gnum := ControlGroupsType.group_of(control_groups, key)
		var glead := gnum > 0 and str(group_leads.get(gnum, "")) == key
		rows.append({"key": key, "name": ship["name"], "type": str((ship.get("data", {}) as Dictionary).get("type", "")), "hull": int(ship["hull"]), "hull_max": int(ship["hull_max"]),
			"mag": int(ship["magazine"]), "mag_max": int(ship["magazine_max"]), "alive": bool(ship["alive"]),
			"known": true, "hostile": false, "selected": selected_ship == key,
			"in_group": key in launch_group, "group_num": gnum, "is_group_lead": glead,
			"condition": _ship_condition(ship), "stamina": _stamina(ship),
			"alert_ticks": int({"action": 2, "high": 1}.get(_alert(ship), 0))})
	var aim := _target_of(_active_friendly())
	var aim_id := str(aim.get("id", ""))
	for enemy in hostiles:
		var enemy_key := str(enemy["id"])
		var enemy_known := _detected_ship(enemy)
		var enemy_type := str((enemy.get("data", {}) as Dictionary).get("type", "")) if (_id_stage(enemy) >= ID_CLASSED or not bool(enemy["alive"])) else ""
		rows.append({"key": enemy_key, "name": _shown_name(enemy), "type": enemy_type, "hull": int(enemy["hull"]), "hull_max": int(enemy["hull_max"]),
			"mag": -1, "mag_max": -1, "alive": bool(enemy["alive"]), "known": enemy_known, "hostile": true, "selected": selected_ship == enemy_key,
			"targeted": enemy_key == aim_id,
			# Build 75: damage can't be read until the ship is identified (the enemy works the same way).
			"hull_known": _id_stage(enemy) >= ID_NAMED or not bool(enemy["alive"]),
			"condition": _ship_condition(enemy), "stamina": -1.0})
	var footer_text := "RANGE %d   CONTACT %s" % [_range(), contact_manager.quality_name("friendly", str(aim["id"])) if not aim.is_empty() else "-"]
	_size_roster(rows.size())
	if rows != last_roster_rows or footer_text != last_roster_footer:
		last_roster_rows = rows
		last_roster_footer = footer_text
		fleet_roster.set_data(rows, footer_text)
	_refresh_tactical_radar()


func _refresh_tactical_radar() -> void:
	if tactical_radar == null:
		return
	var f_pts: Array = []
	var sum_pos := Vector2.ZERO
	var count_f := 0
	for s in friendlies:
		if not bool(s.get("alive", false)):
			continue
		var p: Vector2 = Vector2(s.get("pos", Vector2.ZERO))
		sum_pos += p
		count_f += 1
		f_pts.append({"pos": p, "selected": str(s.get("id", "")) == selected_ship})
	var center_w: Vector2 = (sum_pos / float(count_f)) if count_f > 0 else last_mid_world
	var max_r: float = 120.0
	for s_f in f_pts:
		max_r = maxf(max_r, (Vector2((s_f as Dictionary)["pos"]) - center_w).length() * 1.25)
	var h_pts: Array = []
	for h in hostiles:
		if not bool(h.get("alive", false)):
			continue
		if not _detected_ship(h):
			continue
		var hp: Vector2 = Vector2(h.get("pos", Vector2.ZERO))
		max_r = maxf(max_r, (hp - center_w).length() * 1.15)
		h_pts.append({"pos": hp})
	var t_pts: Array = []
	if terrain_ops != null:
		var hazards: Array = terrain_ops.get_occluders()
		for hz in hazards:
			if hz is Dictionary:
				t_pts.append({"pos": Vector2((hz as Dictionary).get("pos", Vector2.ZERO)), "radius": float((hz as Dictionary).get("radius", 6.0))})
	var view_rect_w := Rect2()
	if last_px > 0.001:
		var w_size: Vector2 = size / last_px
		view_rect_w = Rect2(last_mid_world - w_size * 0.5, w_size)
	tactical_radar.update_radar(f_pts, h_pts, t_pts, center_w, clampf(max_r, 120.0, 520.0), view_rect_w)


func _pan_camera_to_world(world_pos: Vector2) -> void:
	_fly_camera_to(world_pos)
	_refresh_tactical_radar()
	queue_redraw()


# The roster grows with the fleet; past COMPACT_AFTER ships it switches to compact one-line rows.
func _size_roster(count: int) -> void:
	var compact := count > FleetRosterType.COMPACT_AFTER
	var row_h: float = FleetRosterType.COMPACT_ROW_H if compact else FleetRosterType.ROW_H
	fleet_roster.compact = compact
	fleet_roster.custom_minimum_size = Vector2(ROSTER_W, FleetRosterType.HEADER_H + row_h * float(count) + FleetRosterType.SIDE_GAP + FleetRosterType.FOOTER_H)


# ---------- movable HUD panels (delegated to scripts/ui/tactical_hud_ops.gd, Build 162) ----------

const ROSTER_W := 300.0
var roster_frame: Control
var card_frame: Control
var options_frame: Control
var comms_panel: Control
var comms_frame: Control


func _build_panel_frames() -> void:
	tactical_hud_ops._build_panel_frames()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_tactical_hud()


# Build 119: keep top bar, bottom command dock, footer, and floating frames strictly inside the viewport
# with zero horizontal overflow across 100%-145% UI text scale.
func _layout_tactical_hud() -> void:
	if tactical_hud_ops != null:
		tactical_hud_ops._layout_tactical_hud()


# Clicking a roster row selects that ship with the same Cmd/Ctrl (toggle), Alt (remove), and
# double-click (whole Control Group) modifiers as the tactical map.
func _on_roster_picked(key: String) -> void:
	_on_roster_picked_ex(key, false, false, false)


func _on_roster_picked_ex(key: String, toggle_mod: bool, remove_mod: bool, double_click: bool) -> void:
	var ship: Dictionary = _ship(key)
	if ship.is_empty():
		return
	if not bool(ship["alive"]):
		selected_ship = key
		selection_focus = "ship"
		# Build 94: inspect struck/captured/destroyed ship without reassigning targets or launch_group.
		_update_status()
		queue_redraw()
		return
	if _is_hostile(ship):
		selected_ship = key
		selection_focus = "ship"
		_assign_target(ship, toggle_mod)
		_update_status()
		queue_redraw()
		return
	_apply_friendly_click_selection(key, toggle_mod, remove_mod, double_click)


func _focus_on_ship_id(ship_id: String) -> void:
	var sh := _ship(ship_id)
	if sh.is_empty():
		return
	selected_ship = ship_id
	selection_focus = "ship"
	if not _is_hostile(sh) and bool(sh["alive"]):
		_set_launch_group([ship_id])
		solo_pick = ship_id if not _formation_of(sh).is_empty() else ""
	cam_follow = false
	cam_pos = Vector2(sh["pos"])
	_update_status()
	queue_redraw()


# Replay gets the same amber used for warnings and paused states, so review is never mistaken for planning.
func _style_replay_section(on: bool) -> void:
	replay_ops._style_replay_section(on)


func _on_timeline_scrubbed(t: float) -> void:
	if state == "plan":
		time_slider.value = t


# Planned time and queued orders for the timing strip. Shown only while planning.
func _refresh_timeline() -> void:
	if timeline_strip == null:
		return
	var show_tl: bool = (state == "plan" or state == "exec" or state == "pause")
	timeline_strip.visible = show_tl
	if timeline_holder != null:
		timeline_holder.visible = show_tl
	var markers: Array = []
	var many := _living(friendlies).size() > 1
	var mine_id := str(_active_friendly().get("id", ""))
	for item in queue:
		var giver := _ship(str(item.get("shooter", "")))
		var label := "#%d" % int(item.get("order_id", 0))
		if str(item.get("kind", "")) == "maneuver":
			label = "#%d %s" % [int(item.get("order_id", 0)), _maneuver_tag(str(item.get("maneuver", "")))]
		var marker := {"t": float(item["t"]), "kind": str(item.get("kind", "")), "label": label,
			"mine": not many or str(giver.get("id", "")) == mine_id or str(giver.get("id", "")) in launch_group}
		if many and not giver.is_empty():
			marker["ship_color"] = _ship_color(giver)
		markers.append(marker)
	if pod_ops != null:
		var pod_marks: Array = pod_ops.timeline_markers(mine_id if many else "", launch_group)
		for pm_item in pod_marks:
			var pm: Dictionary = pm_item
			markers.append(pm)
	var head_t: float = cycle_t if (state == "exec" or state == "pause") else float(time_slider.value)
	timeline_strip.set_state(head_t, markers)
	_refresh_order_list()
	_refresh_tactical_header()


# One line describing a queued order, for the order list.
func _order_text(item: Dictionary) -> String:
	var who: String = str(_ship(str(item.get("shooter", ""))).get("name", "?"))
	var what := ""
	match str(item.get("kind", "")):
		"salvo":
			var mt_tag := MissileTypesType.short_tag(str(item.get("missile_type", "standard")))
			what = "%ssalvo of %d" % [mt_tag + " " if mt_tag != "" else "", int(item.get("n", 0))]
			if bool(item.get("off_bore", false)):
				what += " off-bore"
			if bool(item.get("ballistic", false)):
				what += " ballistic"
		"cm":
			what = "CM %d%% at #%d" % [int(item.get("n", 0)), int(item.get("salvo_id", 0))]
		"maneuver":
			what = _maneuver_name(str(item.get("maneuver", "")))
		_:
			what = str(item.get("kind", "order"))
	return "#%d  T+%.1f  %s: %s" % [int(item.get("order_id", 0)), float(item["t"]), who, what]


var _last_order_list_sig: String = ""


func _refresh_order_list() -> void:
	if order_list == null:
		return
	var keep_id := -1
	if order_list.selected >= 0 and order_list.selected < order_list.item_count:
		keep_id = order_list.get_item_id(order_list.selected)
	var sorted: Array = queue.duplicate()
	sorted.sort_custom(func(a, b) -> bool: return float(a["t"]) < float(b["t"]) or (float(a["t"]) == float(b["t"]) and int(a.get("order_id", 0)) < int(b.get("order_id", 0))))
	var pod_rolls: Array = []
	var pod_ignites: Array = []
	if pod_ops != null:
		for pr_item in pod_ops.queued_pod_rolls:
			var pr: Dictionary = pr_item
			if not bool(pr.get("fired", false)):
				pod_rolls.append(pr)
		for pi_item in pod_ops.queued_pod_ignitions:
			var pi: Dictionary = pi_item
			if not bool(pi.get("fired", false)):
				pod_ignites.append(pi)
	var sig_parts := PackedStringArray()
	for item in sorted:
		var it_d: Dictionary = item
		sig_parts.append("Q%d:%.1f:%s" % [int(it_d.get("order_id", 0)), float(it_d["t"]), _order_text(it_d)])
	for pr_item in pod_rolls:
		var pr_s: Dictionary = pr_item
		sig_parts.append("P%d:%.1f:%d:%d" % [int(pr_s.get("order_id", 0)), float(pr_s.get("roll_delay", 0.0)), int(pr_s.get("count", 0)), 1 if bool(pr_s.get("hold_fire", false)) else 0])
	for pi_item in pod_ignites:
		var pi_s: Dictionary = pi_item
		sig_parts.append("I%d:%.1f:%d:%d:%s" % [int(pi_s.get("order_id", 0)), float(pi_s.get("ignite_delay", 0.0)), int(pi_s.get("pods", 0)), int(pi_s.get("missiles", 0)), str(pi_s.get("target_id", ""))])
	var list_sig: String = "%s|%s|%s" % [str(replay_mode), str(state), ";".join(sig_parts)]
	if list_sig == _last_order_list_sig:
		return
	_last_order_list_sig = list_sig
	order_list.clear()
	if sorted.is_empty() and pod_rolls.is_empty() and pod_ignites.is_empty():
		order_list.add_item("No orders queued", 0)
		order_list.disabled = true
		remove_order_btn.disabled = true
		return
	for item in sorted:
		order_list.add_item(_order_text(item), int(item.get("order_id", 0)))
	for pr_item in pod_rolls:
		var pr: Dictionary = pr_item
		var p_who: String = str(_ship(str(pr.get("ship_id", ""))).get("name", "?"))
		var p_mt: String = MissileTypesType.short_tag(str(pr.get("missile_type", "standard")))
		var p_tail: String = "(HOLD)" if bool(pr.get("hold_fire", false)) else ("(ignite +%.1fs)" % float(pr.get("ignite_delay", 0.0)))
		var p_lbl: String = "P#%d  T+%.1f  %s: roll %d %spods %s" % [
			int(pr.get("order_id", 0)), float(pr.get("roll_delay", 0.0)), p_who,
			int(pr.get("count", 0)), (p_mt + " ") if p_mt != "" else "", p_tail
		]
		order_list.add_item(p_lbl, -100000 - int(pr.get("order_id", 0)))
	for pi_item in pod_ignites:
		var pi: Dictionary = pi_item
		var tid_i := str(pi.get("target_id", ""))
		var t_lbl := str(_shown_name(_ship(tid_i))) if tid_i != "" and not _ship(tid_i).is_empty() else "target"
		var scope_lbl := "ALL FLEET" if bool(pi.get("all_fleet", false)) else "selected"
		var i_lbl: String = "I#%d  T+%.1f  IGNITE %d pods (%d msl, %s) -> %s" % [
			int(pi.get("order_id", 0)), float(pi.get("ignite_delay", 0.0)),
			int(pi.get("pods", 0)), int(pi.get("missiles", 0)), scope_lbl, t_lbl
		]
		order_list.add_item(i_lbl, -200000 - int(pi.get("order_id", 0)))
	var pick := order_list.get_item_index(keep_id)
	order_list.select(pick if pick >= 0 else order_list.item_count - 1)
	order_list.disabled = replay_mode or state != "plan"
	remove_order_btn.disabled = replay_mode or state != "plan"


func _on_remove_order() -> void:
	if state != "plan" or order_list == null or order_list.selected < 0:
		return
	var order_id := order_list.get_item_id(order_list.selected)
	if order_id <= -200000 and pod_ops != null:
		var removed_ig: Dictionary = pod_ops.cancel_pod_ignition(-200000 - order_id)
		if not removed_ig.is_empty():
			_log("Removed queued pod ignition I#%d (%d pods)." % [int(removed_ig.get("order_id", 0)), int(removed_ig.get("pods", 0))])
		_update_status()
		queue_redraw()
		return
	if order_id <= -100000 and pod_ops != null:
		var removed_pod: Dictionary = pod_ops.cancel_pod_roll(-100000 - order_id)
		if not removed_pod.is_empty():
			_log("Removed queued pod roll P#%d (%d pods)." % [int(removed_pod.get("order_id", 0)), int(removed_pod.get("count", 0))])
		_update_status()
		queue_redraw()
		return
	if queue.is_empty():
		return
	for i in range(queue.size()):
		var item: Dictionary = queue[i]
		if int(item.get("order_id", 0)) == order_id:
			queue.remove_at(i)
			_log("Removed %s." % _order_text(item))
			break
	predict_key = ""
	_update_status()
	queue_redraw()


func _alive_map() -> Dictionary:
	var alive := {}
	for s in friendlies:
		alive[str(s["id"])] = bool(s["alive"])
	return alive


func _group_names(keys: Array) -> String:
	var names := PackedStringArray()
	for key in keys:
		var ship: Dictionary = _ship(str(key))
		names.append(str(ship["name"]))
	return ", ".join(names)


# Group numbers this ship belongs to, shown as a badge on its card.
func _group_badge(sh: Dictionary) -> String:
	if sh.is_empty():
		return ""
	var key: String = str(sh.get("id", ""))
	var numbers: Array = control_groups.keys()
	numbers.sort()
	var member_of := PackedStringArray()
	for number in numbers:
		if (control_groups[number] as Array).has(key):
			member_of.append(str(number))
	return " ".join(member_of)


# Moves the camera onto a group's ships. Used by double-tapping its number.
func _focus_on_group(keys: Array[String]) -> void:
	var centre := Vector2.ZERO
	var count := 0
	for key in keys:
		var ship: Dictionary = _ship(str(key))
		if ship.is_empty():
			continue
		centre += Vector2(ship["pos"])
		count += 1
	if count == 0:
		return
	cam_follow = false
	cam_pos = centre / float(count)
	queue_redraw()


func _assign_group(number: int, custom_name: String = "") -> void:
	if state != "plan" and state != "place":
		return
	var alive := _alive_map()
	var keys: Array[String] = _selected_friendly_keys()
	if keys.is_empty():
		_log("Tactical Fleet %d not set: select friendly ships first." % number)
		return
	# Build 200: Capture active formation layout from selected ships so assigning preserves shape & spacing.
	for k_id in keys:
		var k_ship: Dictionary = _ship(k_id)
		var k_form: Dictionary = _formation_of(k_ship)
		if not k_form.is_empty():
			group_formation_layouts[number] = {
				"type": str(k_form.get("type", "line_abreast")),
				"spacing": float(k_form.get("spacing", FORMATION_DEFAULT_SPACING)),
			}
			break
	var pref_lead := selected_ship if keys.has(selected_ship) else keys[0]
	var rep := ControlGroupsType.assign_exclusive(control_groups, group_leads, group_names, number, keys, alive, pref_lead, custom_name)
	if not bool(rep.get("ok", false)):
		return
	# Detach any ships that used to be in Group `number` and are no longer in it.
	for raw_old in (rep.get("removed_from_target", []) as Array):
		var old_s := _ship(str(raw_old))
		if not old_s.is_empty():
			_leave_formation(old_s)
	# Reconcile every old group that lost ships so they stay on course without fighting over anchors.
	for raw_aff in (rep.get("affected_groups", []) as Array):
		_sync_group_formation(int(raw_aff), true)
	# Reconcile the new/updated group's dedicated formation cleanly!
	_sync_group_formation(number, state != "place")
	solo_pick = ""
	var fname := ControlGroupsType.fleet_label(group_names, number)
	_log("[color=#9fd8ff]%s (Group %d) assigned: %s.[/color]" % [fname, number, _group_names(keys)])
	var lead_s := _ship(str(rep.get("lead", keys[0])))
	if not lead_s.is_empty() and bool(lead_s.get("alive", false)):
		_chatter_emit("order_ack", lead_s, {"detail": "forming %s (Group %d)" % [fname, number]})
	_update_status()
	queue_redraw()


func _recall_group(number: int) -> void:
	if state != "plan" and state != "place":
		return
	if not control_groups.has(number):
		_log("Control group %d is empty." % number)
		return
	var keys: Array[String] = ControlGroupsType.living_members(control_groups[number], _alive_map())
	if keys.is_empty():
		_log("Control group %d has no surviving ships." % number)
		return
	var now := Time.get_ticks_msec()
	if number == last_recall_number and now - last_recall_msec < 400:
		_focus_on_group(keys)
	last_recall_number = number
	last_recall_msec = now
	var lead := str(group_leads.get(number, ""))
	# Build 200: Restore saved formation layout if the group has 2+ ships and no active formation.
	var cur_gfid: int = int(group_formations.get(number, 0))
	if keys.size() >= 2 and group_formation_layouts.has(number) and (cur_gfid <= 0 or not formations.has(cur_gfid)):
		_sync_group_formation(number, true)
	_set_launch_group(keys)
	selected_ship = lead if keys.has(lead) else keys[0]
	solo_pick = ""
	selection_focus = "ship"
	thrust_slider.set_value_no_signal(clampf(float(_helm_ship()["plan_thrust"]) * float(_helm_ship()["max_speed"]) / maxf(0.001, _group_slowest()) * 100.0, 0.0, 100.0))
	_on_thrust_changed(thrust_slider.value)
	_sync_launch_spin(_current_launch_capacity(), true)
	var fname := ControlGroupsType.fleet_label(group_names, number)
	_log("%s (Group %d) selected: %s." % [fname, number, _group_names(keys)])
	_update_status()
	queue_redraw()


func _clear_group(number: int) -> void:
	var former := ControlGroupsType.clear_group(control_groups, group_leads, group_names, number)
	group_formation_layouts.erase(number)
	if not former.is_empty():
		_sync_group_formation(number, true)
		for sid in former:
			var sh := _ship(sid)
			if not sh.is_empty():
				_leave_formation(sh)
		_log("Tactical Fleet %d disbanded (ships now sail independently)." % number)
	_update_status()
	queue_redraw()


func _on_chip_input(event: InputEvent, number: int) -> void:
	tactical_input_ops._on_chip_input(event, number)


func _refresh_group_chips() -> void:
	var alive := _alive_map()
	var sel_keys := _selected_friendly_keys()
	var max_used := 1
	for k in control_groups.keys():
		max_used = maxi(max_used, int(k))
	var show_limit: int = mini(9, maxi(3, max_used + 1))
	for i in range(group_chips.size()):
		var number := i + 1
		var chip: Button = group_chips[i]
		var pair: Control = chip.get_parent() as Control
		var lead_btn: Control = pair.get_child(1) as Control if (pair != null and pair.get_child_count() > 1) else null
		if control_groups.has(number):
			if pair != null:
				pair.visible = true
			var total := (control_groups[number] as Array).size()
			var living_ids := ControlGroupsType.living_members(control_groups[number], alive)
			var living := living_ids.size()
			if lead_btn != null:
				lead_btn.visible = living >= 2
			var fname := ControlGroupsType.fleet_label(group_names, number)
			var lead_id := str(group_leads.get(number, living_ids[0] if not living_ids.is_empty() else ""))
			var lead_name := str(_ship(lead_id).get("name", "")) if lead_id != "" else ""
			var all_sel := not living_ids.is_empty() and sel_keys.size() >= living_ids.size()
			if all_sel:
				for sid in living_ids:
					if not sel_keys.has(sid):
						all_sel = false
						break
			chip.text = "%d (%d)" % [number, living] if living == total else "%d (%d/%d)" % [number, living, total]
			chip.modulate = Color(1.0, 0.90, 0.42) if all_sel else Color(0.86, 0.96, 1.0)
			var form_tip: String = ""
			if group_formation_layouts.has(number):
				var lay: Dictionary = group_formation_layouts[number]
				form_tip = "\nSaved formation: %s (%d hx)" % [_formation_type_label(str(lay.get("type", "line_abreast"))), roundi(float(lay.get("spacing", FORMATION_DEFAULT_SPACING)))]
			chip.tooltip_text = "%s (Group %d) — %s\nLead: %s%s\nClick or press %d to select (double-tap to focus). Cmd/Ctrl+%d reassigns; right-click or Alt+%d disbands." % [
				fname, number, _group_names(living_ids), lead_name if lead_name != "" else "-", form_tip, number, number, number]
		else:
			if pair != null:
				pair.visible = number <= show_limit
			if lead_btn != null:
				lead_btn.visible = false
			chip.text = str(number)
			chip.modulate = Color(0.55, 0.6, 0.66)
			chip.tooltip_text = "Tactical Fleet / Control Group %d (empty).\nSelect ships and press Cmd/Ctrl+%d to assign." % [number, number]


# Build 124: Box select — selects ONLY friendly ships inside the marquee rectangle (no surprise
# auto-expansion into unselected ships). Supports replace (plain), add (Cmd/Ctrl/Shift), remove (Alt).
func _box_select(mode: String = "replace") -> void:
	tactical_input_ops._box_select(mode)


func _input(event: InputEvent) -> void:
	if showcase_director != null and showcase_director.is_active() and showcase_director.paused_on_beat:
		if event is InputEventKey:
			var ke := event as InputEventKey
			if ke.pressed and not ke.echo and (ke.keycode == KEY_SPACE or ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER):
				var blocked := (main_menu_ui != null and main_menu_ui.visible) or (strategic_ui != null and strategic_ui.visible)
				if not blocked and not _typing_in_field():
					_on_showcase_continue()
					get_viewport().set_input_as_handled()
					return
	if tactical_input_ops != null:
		tactical_input_ops._input(event)


# True while the keyboard focus is in a box you type into (a SpinBox's text field or a LineEdit).
func _typing_in_field() -> bool:
	return tactical_input_ops._typing_in_field()


func _step_timed_effects(arr: Array, dt: float, max_age: float = -1.0) -> bool:
	if arr.is_empty():
		return false
	var write := 0
	for i in range(arr.size()):
		var e: Dictionary = arr[i]
		var age := float(e["age"]) + dt
		e["age"] = age
		var limit := max_age if max_age > 0.0 else float(e["duration"])
		if age < limit:
			if write != i:
				arr[write] = e
			write += 1
	if write < arr.size():
		arr.resize(write)
	return true


func _exit_tree() -> void:
	if tactical_map_draw_ops != null:
		tactical_map_draw_ops.shutdown()
	if vector_vfx != null:
		vector_vfx.shutdown()
	if music_manager != null:
		music_manager.shutdown()
	UiAudioType.shutdown()
	if tactical_audio != null:
		tactical_audio.shutdown()
	nebula_texture = null
	star_tex_far = null
	star_tex_near = null
	CicThemeType.clear_static_caches()
	StrategicIconsType.clear_cache()
	var cic_widgets_script: Script = load("res://scripts/ui/cic_widgets.gd") as Script
	if cic_widgets_script != null:
		cic_widgets_script.call("clear_static_caches")
	PortraitLibraryType.clear_cache()
	ShipArtLibraryType.clear_cache()
	ShipSpriteLibraryType.clear_cache()
	TacticalTerrainOpsType.clear_cache()
	OrdnanceSpriteLibraryType.clear_cache()
	ShipCadRendererType.clear_cache()


func _prewarm_fleet_3d_models(ships: Array) -> void:
	if vector_vfx == null or vector_vfx.ship_3d_layer == null:
		return
	if GameSettingsType.ship_render_mode() != "roll3d":
		return
	var paths: Array = []
	var seen: Dictionary = {}
	for s_raw in ships:
		var s: Dictionary = s_raw as Dictionary
		if s.is_empty():
			continue
		var fac: String = ShipSpriteLibraryType.resolve_faction(s, _side_faction(_is_hostile(s)))
		var data_d: Dictionary = s.get("data", {}) as Dictionary
		var cid: String = str(data_d.get("id", s.get("class_id", "")))
		var tier: String = ShipSpriteLibraryType.resolve_tier(s, _ship_tons(s), QShipOpsType.is_disguised(s))
		var mp: String = ShipSpriteLibraryType.resolve_model_path(fac, tier, cid)
		if mp != "" and not seen.has(mp):
			seen[mp] = true
			paths.append(mp)
	if not seen.has(ESCAPE_POD_MODEL_PATH):
		seen[ESCAPE_POD_MODEL_PATH] = true
		paths.append(ESCAPE_POD_MODEL_PATH)
	if not paths.is_empty():
		vector_vfx.ship_3d_layer.prewarm_models(paths)


func _process(delta: float) -> void:
	var overlay_blocks_tac: bool = (main_menu_ui != null and main_menu_ui.visible) or (strategic_ui != null and strategic_ui.visible)
	if tactical_audio != null:
		var in_tac_audio: bool = (not overlay_blocks_tac) and (not replay_mode) and state != "edit_scenario" and not PauseMenuOverlayType.is_open() and not SettingsOverlayType.is_open()
		_audio_threat_accum += delta
		if not in_tac_audio:
			_cached_live_msl_n = 0
			_cached_threat_close = false
		elif _audio_threat_accum >= 0.20:
			_audio_threat_accum = 0.0
			var live_msl_n_scan: int = 0
			var threat_close_scan: bool = false
			const THREAT_R2: float = 35.0 * 35.0
			for m_a in missiles:
				var ma: Dictionary = m_a as Dictionary
				if bool(ma["dead"]):
					continue
				live_msl_n_scan += 1
				if not threat_close_scan and _is_hostile_salvo(ma):
					var mt: Dictionary = ma.get("target", {}) as Dictionary
					if not mt.is_empty() and not _is_hostile(mt) and Vector2(ma["pos"]).distance_squared_to(Vector2(mt.get("pos", Vector2.ZERO))) <= THREAT_R2:
						threat_close_scan = true
			_cached_live_msl_n = live_msl_n_scan
			_cached_threat_close = threat_close_scan
		var live_msl_n: int = _cached_live_msl_n
		var threat_close: bool = _cached_threat_close
		var combat_heat: float = 0.0
		if in_tac_audio and state == "exec":
			combat_heat = 0.25
			if live_msl_n > 0:
				combat_heat += 0.35
			if threat_close:
				combat_heat += 0.35
			for f_ot in friendlies:
				if bool((f_ot as Dictionary).get("alive", false)) and bool((f_ot as Dictionary).get("overthrust", false)):
					combat_heat += 0.25
					break
			combat_heat = clampf(combat_heat, 0.0, 1.0)
		var in_strat_audio: bool = (strategic_ui != null and strategic_ui.visible) and not (main_menu_ui != null and main_menu_ui.visible) and not PauseMenuOverlayType.is_open() and not SettingsOverlayType.is_open()
		var zoom_meter_a: float = TacticalLodClusterType.zoom_to_meter(zoom, ZOOM_MIN, ZOOM_MAX) if in_tac_audio else 50.0
		var bd_spec_a: Dictionary = tactical_map_draw_ops.get_backdrop_spec() if tactical_map_draw_ops != null else {}
		var amb_biome_a: String = TacticalAudioType.resolve_ambient_biome(in_tac_audio, in_strat_audio, strategic_ui != null and bool(strategic_ui.system_view_active), bd_spec_a)
		tactical_audio.sync_ambient(in_tac_audio, combat_heat, delta, in_strat_audio, amb_biome_a, zoom_meter_a)
		tactical_audio.step_cic_chatter(delta, in_tac_audio, state == "exec", live_msl_n)
		var in_battle_mix: bool = (not overlay_blocks_tac) and (not replay_mode) and state != "edit_scenario"
		var tac_paused_mix: bool = ((state != "exec" and state != "over") or PauseMenuOverlayType.is_open()) and not SettingsOverlayType.is_open()
		tactical_audio.step_mix(delta, tac_paused_mix, in_battle_mix, zoom_meter_a)
	if music_manager != null:
		var music_ctx: String = "intro"
		var music_sub: String = "intro_main"
		if main_menu_ui != null and main_menu_ui.visible:
			music_ctx = "intro"
			music_sub = "intro_main"
		elif strategic_ui != null and strategic_ui.visible:
			music_ctx = "4x"
			if _music_recent_4x_defeat_sec > 0.0:
				_music_recent_4x_defeat_sec = maxf(0.0, _music_recent_4x_defeat_sec - delta)
			_music_recent_4x_defeat = _music_recent_4x_defeat_sec > 0.0
			var at_war_m: bool = false
			var crisis_m: bool = false
			if strategic_state != null:
				var pf_m: String = str(strategic_state.player_faction)
				at_war_m = DiplomacySystemType.is_at_war_with_any_major(strategic_state, pf_m)
				crisis_m = DiplomacySystemType.get_war_exhaustion(strategic_state, pf_m) >= 45.0
			music_sub = MusicManagerType.resolve_4x_substate(at_war_m, crisis_m, _music_recent_4x_defeat)
		else:
			music_ctx = "battle"
			if game_time < _music_last_game_time or state == "place":
				_music_battle_shots_fired = false
				_music_battle_capital_lost = false
				_music_battle_capital_lost_sec = 0.0
			elif state == "exec" and _music_battle_capital_lost_sec > 0.0:
				_music_battle_capital_lost_sec = maxf(0.0, _music_battle_capital_lost_sec - delta)
				_music_battle_capital_lost = _music_battle_capital_lost_sec > 0.0
			_music_last_game_time = game_time
			if not _music_battle_shots_fired and (not missiles.is_empty() or not beam_effects.is_empty()):
				_music_battle_shots_fired = true
				music_manager.play_stinger("first_salvo")
			var has_contact_m: bool = (not hostiles.is_empty() and _any_alive(hostiles))
			var close_energy_m: bool = (not beam_effects.is_empty()) or _cached_threat_close
			var heat_m: float = clampf((0.25 if state == "exec" else 0.12) + (0.35 if _cached_live_msl_n > 0 else 0.0) + (0.35 if _cached_threat_close else 0.0), 0.0, 1.0)
			music_sub = MusicManagerType.resolve_battle_substate(has_contact_m, _music_battle_shots_fired, heat_m, _music_battle_capital_lost, close_energy_m)
		var music_fac: String = str(strategic_state.player_faction) if strategic_state != null else _side_faction(false)
		music_manager.step(delta, music_ctx, music_sub, music_fac)
	if tactical_header != null:
		tactical_header.visible = not overlay_blocks_tac
	if overlay_blocks_tac and estimate_strip != null:
		estimate_strip.visible = false
	if radio_subtitle_banner != null:
		var subs_ok: bool = (not overlay_blocks_tac) and not PauseMenuOverlayType.is_open() and not SettingsOverlayType.is_open() and not GlossaryOverlayType.is_open() and not SaveBrowserOverlayType.is_open()
		radio_subtitle_banner.step(delta, subs_ok)
	if overlay_blocks_tac or PauseMenuOverlayType.is_open() or SettingsOverlayType.is_open() or GlossaryOverlayType.is_open() or SaveBrowserOverlayType.is_open():
		return
	if tactical_map_draw_ops != null:
		tactical_map_draw_ops.poll_backdrop_bake()
	if state == "exec":
		status_refresh_accum += delta
		if status_refresh_accum >= 0.25:
			status_refresh_accum = 0.0
			_update_status()
	var need_fx_redraw := false
	if bridge_chatter != null and bridge_chatter.step_callouts(delta):
		need_fx_redraw = true
	if need_fx_redraw:
		queue_redraw()
	# Build 401 (Packet 08): Decay capital micro-zoom pulse smoothly
	if _zoom_pulse > 0.0001:
		_zoom_pulse = maxf(0.0, _zoom_pulse - minf(delta, 0.1) * 0.16)
		queue_redraw()
	# Build 401 (Packet 08): Critically damped fly-to camera easing
	if _cam_fly_active:
		var dt_fly: float = minf(delta, 0.1)
		cam_pos = cam_pos.lerp(_cam_target_pos, 1.0 - exp(-12.0 * dt_fly))
		if cam_pos.distance_squared_to(_cam_target_pos) <= 0.0025:
			cam_pos = _cam_target_pos
			_cam_fly_active = false
		_refresh_tactical_radar()
		queue_redraw()
	# Build 325 (Pass C): Critically damped smooth tactical wheel zoom easing
	if _zoom_target > 0.0 and absf(_zoom_target - zoom) > 0.001:
		var old_z_e: float = zoom
		zoom = lerpf(zoom, _zoom_target, 1.0 - exp(-16.0 * minf(delta, 0.1)))
		if absf(_zoom_target - zoom) <= 0.001:
			zoom = _zoom_target
		var w_under_e: Vector2 = last_mid_world + (_zoom_anchor_screen - last_mid_screen) / maxf(0.0001, last_px)
		var new_px_e: float = last_px * zoom / maxf(0.0001, old_z_e)
		cam_pos = w_under_e - (_zoom_anchor_screen - last_mid_screen) / maxf(0.0001, new_px_e)
		last_px = new_px_e
		queue_redraw()
	elif _zoom_target > 0.0:
		_zoom_target = -1.0
	var pan := Vector2.ZERO
	# While a box is being typed in, the arrow keys move its cursor, not the camera.
	if not _typing_in_field() and not (wardroom_popup != null and wardroom_popup.visible):
		if GameSettingsType.hotkey_held("cam_left"):
			pan.x -= 1.0
		if GameSettingsType.hotkey_held("cam_right"):
			pan.x += 1.0
		if GameSettingsType.hotkey_held("cam_up"):
			pan.y -= 1.0
		if GameSettingsType.hotkey_held("cam_down"):
			pan.y += 1.0
		if GameSettingsType.edge_scroll_enabled() and not PauseMenuOverlayType.is_open() and not SettingsOverlayType.is_open() and not GlossaryOverlayType.is_open() and not SaveBrowserOverlayType.is_open():
			var mp_e: Vector2 = get_local_mouse_position()
			if mp_e.x >= 0.0 and mp_e.y >= 0.0 and mp_e.x <= size.x and mp_e.y <= size.y:
				const EDGE_PX: float = 14.0
				if mp_e.x <= EDGE_PX:
					pan.x -= 1.0
				elif mp_e.x >= size.x - EDGE_PX:
					pan.x += 1.0
				if mp_e.y <= EDGE_PX:
					pan.y -= 1.0
				elif mp_e.y >= size.y - EDGE_PX:
					pan.y += 1.0
	# Build 401 (Packet 08): Damped exponential pan inertia matching 4X Galaxy Map
	var dt_pan: float = minf(delta, 0.1)
	if last_px > 0.0:
		if pan != Vector2.ZERO:
			cam_follow = false
			_cam_fly_active = false
			var target_v: Vector2 = pan.normalized() * ((PAN_PX_PER_S * GameSettingsType.camera_pan_speed()) / last_px)
			_cam_pan_vel = _cam_pan_vel.lerp(target_v, 1.0 - exp(-14.0 * dt_pan))
		elif _cam_pan_vel.length_squared() > 0.0004:
			_cam_pan_vel *= exp(-12.0 * dt_pan)
			if _cam_pan_vel.length() * last_px < 2.0:
				_cam_pan_vel = Vector2.ZERO
		if _cam_pan_vel != Vector2.ZERO:
			cam_pos += _cam_pan_vel * dt_pan
			_refresh_tactical_radar()
			queue_redraw()
	_flush_log()
	if replay_mode:
		if vector_vfx != null:
			vector_vfx.step(delta, 0.0, false)
		if replay_playing:
			_set_replay_time(replay_time + delta * replay_speed)
			queue_redraw()
		return
	if state != "exec":
		if vector_vfx != null:
			vector_vfx.step(delta, 0.0, false)
		return
	# Build 401 (Packet 08): Dramatic real-time micro-hitstop on onscreen capital detonations
	if _hitstop_left > 0.0:
		_hitstop_left = maxf(0.0, _hitstop_left - minf(delta, 0.05))
		if vector_vfx != null:
			vector_vfx.step(delta, 0.0, false)
		queue_redraw()
		return
	var exec_dt: float = minf(delta, 0.1) * TIME_SCALE * sim_speed
	_sim_accum = minf(_sim_accum + exec_dt, SIM_STEP * 32.0)
	var frame_sim_start: int = Time.get_ticks_usec()
	var steps_run: int = 0
	const MAX_STEPS_PER_FRAME: int = 24
	while _sim_accum >= SIM_STEP and state == "exec" and steps_run < MAX_STEPS_PER_FRAME:
		if steps_run > 0 and Time.get_ticks_usec() - frame_sim_start >= FRAME_SIM_BUDGET_US:
			break
		var step_start: int = Time.get_ticks_usec()
		_step(SIM_STEP)
		perf_sim_ms = lerpf(perf_sim_ms, float(Time.get_ticks_usec() - step_start) / 1000.0, 0.1)
		_sim_accum -= SIM_STEP
		steps_run += 1
	var actual_exec_dt: float = float(steps_run) * SIM_STEP
	var vfx_dt: float = actual_exec_dt / maxf(0.001, TIME_SCALE)
	if vector_vfx != null:
		vector_vfx.step(delta, vfx_dt, state == "exec")
	if actual_exec_dt > 0.0:
		_step_timed_effects(flash, actual_exec_dt, 2.5)
		_step_timed_effects(ew_burst_effects, vfx_dt)
		_step_timed_effects(shimmer_effects, vfx_dt)
		_step_timed_effects(explosion_effects, vfx_dt)
		_step_timed_effects(beam_effects, vfx_dt)
		_step_timed_effects(laser_head_effects, vfx_dt)
		_step_timed_effects(ecm_effects, vfx_dt)
		_step_timed_effects(pd_effects, vfx_dt)
		light_show_ops._fx_step(vfx_dt)
		if showcase_director != null and showcase_director.is_active():
			var sc_tick: String = showcase_director.tick_guidance(self, vfx_dt)
			if sc_tick == "pause_beat":
				state = "pause"
				if showcase_overlay != null:
					showcase_overlay.sync(showcase_director.status(), sim_speed)
				_update_status()
	_flush_log()
	queue_redraw()


func _sync_speed_buttons() -> void:
	for sp_raw in speed_btns.keys():
		var sp := float(sp_raw)
		var b: Button = speed_btns[sp_raw]
		if b == null:
			continue
		var active := is_equal_approx(sim_speed, sp)
		b.add_theme_stylebox_override("normal", CicThemeType.make_button_style("pressed" if active else "normal", active))
		b.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", active))
		b.add_theme_stylebox_override("pressed", CicThemeType.make_button_style("pressed", true))
		b.add_theme_color_override("font_color", CicThemeType.token("accent_primary") if active else CicThemeType.token("text_muted"))


func _toggle_roster_drawer() -> void:
	roster_drawer_collapsed = not roster_drawer_collapsed
	if roster_frame != null:
		if _roster_tween != null and _roster_tween.is_valid():
			_roster_tween.kill()
		if DisplayServer.get_name() == "headless":
			roster_frame.visible = not roster_drawer_collapsed
			roster_frame.modulate.a = 1.0
		elif not roster_drawer_collapsed:
			roster_frame.visible = true
			roster_frame.modulate.a = 0.0
			_roster_tween = create_tween()
			_roster_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_roster_tween.tween_property(roster_frame, "modulate:a", 1.0, 0.12)
		else:
			_roster_tween = create_tween()
			_roster_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			_roster_tween.tween_property(roster_frame, "modulate:a", 0.0, 0.10)
			_roster_tween.tween_callback(func() -> void:
				if roster_frame != null and roster_drawer_collapsed:
					roster_frame.visible = false
					roster_frame.modulate.a = 1.0
			)
	_sync_roster_toggle_btn()


func _sync_roster_toggle_btn() -> void:
	if roster_toggle_btn == null:
		return
	roster_toggle_btn.text = "▶" if roster_drawer_collapsed else "◀"
	roster_toggle_btn.tooltip_text = "Expand Fleet Roster drawer." if roster_drawer_collapsed else "Collapse Fleet Roster drawer."
	roster_toggle_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", roster_drawer_collapsed))
	roster_toggle_btn.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", true))
	roster_toggle_btn.add_theme_stylebox_override("pressed", CicThemeType.make_button_style("pressed", true))
	roster_toggle_btn.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))


func _set_sim_speed(new_speed: float, reason: String = "") -> void:
	sim_speed = new_speed
	if speed_option != null:
		var idx := SPEED_CHOICES.find(new_speed)
		if idx >= 0:
			speed_option.select(idx)
	_sync_speed_buttons()
	if reason != "":
		_log("[color=#9fd8ff]Game speed: %s (%s).[/color]" % [speed_label(sim_speed), reason])


func _is_auto_pause_enabled(key: String) -> bool:
	return GameSettingsType.is_auto_pause_enabled(key)


func _sync_auto_pause_from_settings() -> void:
	auto_slow_enabled = GameSettingsType.is_auto_pause_enabled("auto_slow_1x")
	if auto_slow_check != null:
		auto_slow_check.set_pressed_no_signal(auto_slow_enabled)


func _trigger_auto_pause(trigger_key: String, reason: String) -> void:
	if state != "exec" or replay_mode:
		return
	if showcase_director != null and showcase_director.is_active():
		return
	if not _is_auto_pause_enabled(trigger_key):
		return
	if _last_auto_pause_gt >= 0.0 and game_time >= _last_auto_pause_gt and (game_time - _last_auto_pause_gt) < 0.05:
		return
	_last_auto_pause_gt = game_time
	if approach_active:
		_stop_approach(reason, true)
	elif GameSettingsType.is_continuous_mode():
		_enter_continuous_plan_pause(reason)
		_log("[color=#ffd657]❚❚ AUTO-PAUSE (%s): %s. Issue orders or press %s to resume.[/color]" % [trigger_key.replace("_", " ").to_upper(), reason, GameSettingsType.hotkey_label("commit_turn")])
		return
	else:
		state = "pause"
		pause_reason = reason
	if tactical_audio != null:
		tactical_audio.play("ui_click")
	_log("[color=#ffd657]❚❚ AUTO-PAUSE (%s): %s. Press %s to resume.[/color]" % [trigger_key.replace("_", " ").to_upper(), reason, GameSettingsType.hotkey_label("commit_turn")])
	_update_status()
	queue_redraw()


func _trigger_auto_slow(reason: String) -> void:
	if not auto_slow_enabled or sim_speed <= 1.0 or state != "exec":
		return
	_set_sim_speed(1.0, "Auto 1x: %s" % reason)


# ---------- commanding officers and the demand to surrender (HOUSE; PROJECT_NOTES 6a, requests 1 and 6) ----------
# Every ship has a commanding officer with a personality (OfficerPersonality). Yours are kept in the
# campaign save with the rest of the wardroom; the enemy's are rolled each battle and stay hidden
# until they answer a demand or the battle ends.

# Tons for a ship's class, from data/class_mass.tsv (0 when the class or the file is missing).
# Build 86 (owner): the book gives nearly every warship the same thrust, so they all moved alike.
# HOUSE: lighter ships are faster and heavier ones slower, by (reference tons / tons) ^ exponent,
# held between a floor and a ceiling. A ship with no known mass keeps the book speed.
const SPEED_REF_TONS := 250000.0
const SPEED_EXPONENT := 0.25
const SPEED_FACTOR_MIN := 0.7
const SPEED_FACTOR_MAX := 1.5


func _tonnage_speed_factor(tons: int) -> float:
	if tons <= 0:
		return 1.0
	return clampf(pow(SPEED_REF_TONS / float(tons), SPEED_EXPONENT), SPEED_FACTOR_MIN, SPEED_FACTOR_MAX)


func _ship_tons(s: Dictionary) -> int:
	var d_ref: Dictionary = s.get("data", {})
	if d_ref.has("mass_tons"):
		return int(d_ref["mass_tons"])
	if class_masses.is_empty() and FileAccess.file_exists(CLASS_MASS_PATH):
		var f := FileAccess.open(CLASS_MASS_PATH, FileAccess.READ)
		if f != null:
			class_masses = ShipMassType.parse(f.get_as_text())
	if class_masses.is_empty():
		class_masses = {"": 0}   # remember that there is no table, so the file isn't read again
	return int(class_masses.get(str(s["data"].get("class_id", "")), 0))


# Command order for one side: the ship listed first (the flagship) then heaviest to lightest.
func _command_order(side_ships: Array) -> Array[String]:
	var rows: Array = []
	for s in side_ships:
		rows.append({"id": str(s["id"]), "tons": _ship_tons(s)})
	var flag := str(side_ships[0]["id"]) if not side_ships.is_empty() else ""
	return CommandChainType.order(rows, flag)


# The ship whose commanding officer speaks for the side: the first ship still in the fight in command order.
func _side_decider(side_ships: Array) -> Dictionary:
	var alive := {}
	for s in side_ships:
		alive[str(s["id"])] = bool(s["alive"])
	return _ship(CommandChainType.decider_ship(_command_order(side_ships), alive))


# HOUSE rank by command: the flagship of three or more ships flies a commodore's pennant; otherwise
# ships of 150,000 tons and up have a captain, smaller ones a commander (captain when the tonnage is unknown).
func _captain_rank(s: Dictionary, side_ships: Array) -> String:
	if side_ships.size() >= 3 and not side_ships.is_empty() and str(side_ships[0]["id"]) == str(s["id"]):
		return "Commodore"
	var tons := _ship_tons(s)
	if tons > 0 and tons < 150000:
		return "Commander"
	return "Captain"


func _side_faction(is_hostile_side: bool) -> String:
	if not is_hostile_side:
		return str(strategic_state.player_faction) if strategic_state != null else "manticore"
	if not active_strategic_encounter.is_empty():
		return str(active_strategic_encounter.get("hostile_faction", active_strategic_encounter.get("enemy_faction", "haven")))
	return "haven"


func _assign_captains() -> void:
	var f_fac := _side_faction(false)
	var h_fac := _side_faction(true)
	var captains_dirty := false
	for s in friendlies:
		var record: Dictionary = campaign.ship(wardroom_campaign_ops._campaign_key(s))
		var cap: Dictionary = record.get("captain", {})
		if cap.is_empty():
			cap = {"name": CampaignStateType.random_name(f_fac), "personality": OfficerPersonalityType.pick(damage_rng.randi_range(1, OfficerPersonalityType.total_weight())), "battles": 0}
			record["captain"] = cap
			captains_dirty = true
			_log("%s: %s %s takes command (%s)." % [s["name"], _captain_rank(s, friendlies), cap["name"], OfficerPersonalityType.display_name(str(cap["personality"]))])
		cap["casualty"] = ""
		s["captain"] = cap
	if captains_dirty and not _boot_initializing:
		campaign.save()
	var enemy_flag := _side_decider(hostiles)
	var enemy_flag_id := str(enemy_flag.get("id", ""))
	for s in hostiles:
		var cap_h: Dictionary = {"name": CampaignStateType.random_name(h_fac), "personality": OfficerPersonalityType.pick(damage_rng.randi_range(1, OfficerPersonalityType.total_weight())), "known": false, "casualty": ""}
		# Build 97 enemy parity: 35% chance the enemy flagship is led by a named rare commander.
		if str(s["id"]) == enemy_flag_id and damage_rng.randi_range(1, 100) <= 35:
			var pick_cid: String = str(OfficerTraitsType.RARE_ORDER[damage_rng.randi_range(0, OfficerTraitsType.RARE_ORDER.size() - 1)])
			var rchar: Dictionary = OfficerTraitsType.character_info(pick_cid)
			cap_h["name"] = str(rchar["name"])
			cap_h["personality"] = str(rchar["personality"])
			cap_h["character_id"] = pick_cid
		s["captain"] = cap_h


# Fighting strength: cost x remaining health; a crippled ship counts for a quarter.
func _side_strength(side_ships: Array) -> float:
	var total := 0.0
	for s in side_ships:
		if not bool(s["alive"]):
			continue
		var worth := _adjusted_cost(s) * _health_fraction(s)
		if _disabled_reason(s) != "":
			worth *= 0.25
		total += worth
	return total


func _enemy_on_sensors() -> bool:
	for e in hostiles:
		if bool(e["alive"]) and contact_manager.is_currently_detected("friendly", str(e["id"])):
			return true
	return false


# Extracted to scripts/combat/sensor_assets_ops.gd (Build 146).
func _add_light_signal(origin: Vector2, dest_ship_id: String, dest_probe_id: String, lag: float, col: Color, label: String) -> void:
	sensor_assets_ops._add_light_signal(origin, dest_ship_id, dest_probe_id, lag, col, label)

# ---------- manual fire (Build 66, section 6e item 4) ----------
# Works like a probe launch: press Fire, right-click a target, and the salvo goes out at the commit.
# Applies to the selected ship, or every ship in the linked group (_posture_ships).

func _on_fire_pressed() -> void:
	var s := _active_friendly()
	if s.is_empty() or state != "plan" or replay_mode or not bool(s["alive"]):
		return
	if bool(s.get("fire_queued", false)):
		var cancelled: Array = []
		for ship in _posture_ships():
			if not ship.is_empty() and bool(ship.get("fire_queued", false)):
				ship["fire_queued"] = false
				cancelled.append(ship)
		fire_aiming = false
		_log("Manual salvo cancelled for %s." % _ship_names(cancelled))
	elif fire_aiming:
		fire_aiming = false
		_log("Fire targeting cancelled.")
	else:
		probe_aiming = false
		board_aiming = false
		blind_aiming = false
		fire_aiming = true
		if _held_any(s):
			_log("[color=#ff8a80]Right-click an enemy ship to fire on it at the commit; right-click elsewhere and each ship fires at its own target (press Fire again to cancel).[/color]")
		else:
			_log("[color=#ffb070]No contact on your sensors: right-click a point to fire blind there at the commit (press Manual Fire again to cancel).[/color]")
	_update_status()


# The detected enemy ship under the cursor, or {}.
func _enemy_at(p: Vector2) -> Dictionary:
	var best := SHIP_CLICK_RADIUS
	var found := {}
	for e in hostiles:
		if not bool(e["alive"]) or not _detected_ship(e):
			continue
		var d := p.distance_to(last_mid_screen + (_displayed_ship_pos(e) - last_mid_world) * last_px)
		if d < best:
			best = d
			found = e
	return found


# Build 115: Enemy under cursor for right-click Target Command Menu (includes struck/boardable hulks).
func _enemy_at_for_menu(p: Vector2) -> Dictionary:
	var live := _enemy_at(p)
	if not live.is_empty():
		return live
	var best := SHIP_CLICK_RADIUS
	var found := {}
	for e in hostiles:
		if not bool(e.get("struck", false)) or bool(e.get("captured", false)):
			continue
		var d := p.distance_to(last_mid_screen + (_displayed_ship_pos(e) - last_mid_world) * last_px)
		if d < best:
			best = d
			found = e
	return found


func _aim_fire(screen_pos: Vector2) -> void:
	var picked := _enemy_at(screen_pos)
	if launch_spin != null:
		launch_spin.apply()
	var is_full: bool = launch_spin == null or launch_spin_auto_full or int(launch_spin.value) >= int(launch_spin.max_value)
	var total_budget: int = -1 if is_full else maxi(1, int(launch_spin.value))
	var queued: Array = []
	for ship in _posture_ships():
		if ship.is_empty() or not bool(ship["alive"]):
			continue
		if int(ship.get("magazine", 0)) <= 0:
			_log("%s has no missiles left and won't fire." % ship["name"])
			continue
		ship["fire_queued"] = true
		ship["fire_target_id"] = str(picked.get("id", ""))
		ship["fire_point"] = _screen_to_world(screen_pos)   # Build 81: where a ship with no contact fires blind
		ship["fire_off_bore"] = off_bore_check != null and off_bore_check.button_pressed
		ship["fire_count"] = -1
		queued.append(ship)
	if queued.is_empty():
		return
	if total_budget > 0:
		if queued.size() == 1:
			(queued[0] as Dictionary)["fire_count"] = total_budget
		else:
			var caps: Array[int] = []
			var cap_sum: int = 0
			for qs in queued:
				var c_val: int = maxi(1, mini(int((qs as Dictionary)["magazine"]), _effective_launcher_boxes(qs).size()))
				caps.append(c_val)
				cap_sum += c_val
			var left_budget: int = total_budget
			var allocs: Array[int] = []
			for i in range(queued.size()):
				var share_n: int = mini(caps[i], int(floor(float(total_budget) * float(caps[i]) / float(maxi(1, cap_sum)))))
				allocs.append(share_n)
				left_budget -= share_n
			for i in range(queued.size()):
				if left_budget <= 0:
					break
				var room: int = caps[i] - allocs[i]
				if room > 0:
					var add_n: int = mini(room, left_budget)
					allocs[i] += add_n
					left_budget -= add_n
			for i in range(queued.size()):
				(queued[i] as Dictionary)["fire_count"] = allocs[i]
	var salvo_desc: String = ("a %d-missile salvo" % total_budget) if total_budget > 0 else "a full salvo"
	if picked.is_empty():
		_log("[color=#ff8a80]%s will fire %s at their own targets at the commit; a ship with no contact of its own fires blind at the point you clicked.[/color]" % [_ship_names(queued), salvo_desc])
	else:
		_log("[color=#ff8a80]%s will fire %s at %s at the commit.[/color]" % [_ship_names(queued), salvo_desc, _shown_name(picked)])


# The ship a queued manual salvo aims at: the one picked while it lives, otherwise the ship's own target.
# Build 81: only ships the firing ship holds a track on; with none, a blind point where you clicked.
func _manual_fire_target(s: Dictionary) -> Dictionary:
	var picked := _ship(str(s.get("fire_target_id", "")))
	if not picked.is_empty() and bool(picked["alive"]) and _ship_holds(s, picked) and not _boarders_aboard(picked, "friendly"):
		return picked
	var own := _target_of(s)
	if not own.is_empty():
		return own
	if s.has("fire_point"):
		if not s.has("_fire_blind_target") or Vector2((s["_fire_blind_target"] as Dictionary)["pos"]) != Vector2(s["fire_point"]):
			s["_fire_blind_target"] = _blind_point(Vector2(s["fire_point"]))
		return s["_fire_blind_target"]
	return {}


# At commit: every queued manual salvo goes out from all ready, loaded tubes that bear and are not
# held for a queued time-bar salvo.
func _fire_manual_salvos() -> void:
	# Build 68: ships given the same Manual Fire order together spread their fire over the enemy.
	var by_order := {}
	for s in friendlies:
		if bool(s.get("fire_queued", false)) and bool(s["alive"]):
			var okey := str(s.get("fire_target_id", ""))
			if not by_order.has(okey):
				by_order[okey] = []
			by_order[okey].append(s)
	var spread := {}
	for okey in by_order.keys():
		var members: Array = by_order[okey]
		if members.size() < 2:
			continue
		var volley: Array = []
		for s in members:
			var cap_m: int = mini(int(s["magazine"]), _effective_launcher_boxes(s).size())
			var c_n: int = int(s.get("fire_count", -1))
			if c_n >= 0:
				cap_m = mini(cap_m, c_n)
			if cap_m > 0:
				volley.append({"ship": s, "missiles": cap_m})
		var chosen := _ship(str(okey))
		var spread_on: Dictionary = chosen if not chosen.is_empty() and bool(chosen["alive"]) else _target_of(members[0])
		if spread_on.is_empty():
			continue   # Build 81: no contact to spread over; each ship fires on its own (or blind)
		spread.merge(_spread_player_fire(volley, spread_on))
	for s in friendlies:
		if not bool(s.get("fire_queued", false)):
			continue
		s["fire_queued"] = false
		if not bool(s["alive"]):
			continue
		var target := _manual_fire_target(s)
		var sid_m: String = str(s.get("id", ""))
		if spread.has(sid_m) and _ship_holds(s, _ship(str(spread[sid_m]))):
			target = _ship(str(spread[sid_m]))
		if target.is_empty():
			_log("%s has no target to fire on." % s["name"])
			continue
		var free_tubes: Array = []
		for launcher in _effective_launcher_boxes(s):
			var lid: String = str((launcher as Dictionary).get("id", ""))
			if float(launcher["ready_at"]) <= game_time + QUEUE_EPSILON and not _launcher_held_by_queue(sid_m, lid):
				free_tubes.append(lid)
		if free_tubes.is_empty():
			_log("%s: no free tube is ready for the manual salvo (all cycling or held for queued salvos)." % s["name"])
			continue
		var off_bore := bool(s.get("fire_off_bore", false))
		var wanted := free_tubes.size()
		if not off_bore:
			# Ask only for the tubes that bear, so the log doesn't warn about the broadside facing away.
			wanted = 0
			for lid in free_tubes:
				if _mount_bears(s, _mount_for_tube(s, str(lid)), target):
					wanted += 1
			if wanted == 0:
				_log("%s: no free tube bears on %s at this heading; the manual salvo is not fired." % [s["name"], _shown_name(target)])
				continue
		var custom_n: int = int(s.get("fire_count", -1))
		if custom_n == 0:
			continue
		if custom_n > 0:
			wanted = mini(wanted, custom_n)
		_record_event("manual_fire", {"ship_id": sid_m, "target_id": str(target.get("id", "")), "tubes": wanted})
		var man_mtype := _selected_missile_type()
		_launch(s, target, wanted, man_mtype == "probe", free_tubes, false, 0.0, off_bore, 0, man_mtype)


# At commit: launch queued probes and send queued pulse orders (both sides).
func _fire_queued_probes() -> void:
	for s in fleet:
		if bool(s.get("mine_queued", false)):
			s["mine_queued"] = false
			if bool(s["alive"]) and int(s.get("mines_left", 0)) > 0:
				sensor_assets_ops._lay_minefield(s)
		if bool(s.get("sat_queued", false)):
			s["sat_queued"] = false
			if bool(s["alive"]) and int(s.get("sats_left", 0)) > 0:
				_deploy_satellite(s)
		if not bool(s.get("probe_queued", false)):
			continue
		s["probe_queued"] = false
		if bool(s["alive"]) and int(s.get("probes_left", 0)) > 0:
			if not StealthType.weapons_on(s):
				_log("[color=#9fb4c8]%s is not fully awake from stealth; its probe stays aboard.[/color]" % s["name"])
				continue
			_launch_probe(s, float(s.get("probe_aim", s["facing"])))
	for pr in probes:
		if not bool(pr["pulse_queued"]):
			continue
		pr["pulse_queued"] = false
		_send_pulse_order(pr)
	sensor_assets_ops._fire_queued_sat_hacks()


# Launches one probe from a ship along an aim (radians). Returns the probe.
func _launch_probe(s: Dictionary, aim: float) -> Dictionary:
	s["probes_left"] = int(s["probes_left"]) - 1
	var side := "hostile" if _is_hostile(s) else "friendly"
	var launched := {"id": "P%d" % next_probe_id, "side": side, "parent_id": str(s["id"]), "parent_name": str(s["name"]),
		"pos": Vector2(s["pos"]), "vel": Vector2(s["vel"]) + Vector2.from_angle(aim) * PROBE_LAUNCH_SPEED,
		"t0": game_time, "sample_acc": 0.0, "reports": [], "known": {}, "pulse_used": false, "pulse_queued": false,
		"pulse_at": -1.0, "revealed_until": -1.0, "spotted": false}
	next_probe_id += 1
	probes.append(launched)
	_record_event("probe_launch", {"ship_id": str(s["id"]), "probe_id": launched["id"]})
	if side == "friendly":
		_log("[color=cyan]%s launches probe %s (%d left).[/color]" % [s["name"], launched["id"], int(s["probes_left"])])
	return launched


# "Probe" or "Satellite", for log lines.
func _probe_word(pr: Dictionary) -> String:
	return "Satellite" if str(pr.get("kind", "probe")) == "sat" else "Probe"


# HOUSE (owner request): a recon satellite dropped at the ship's position. It holds station there
# (no drift), runs for the whole battle, is only noticed within SAT_DETECT_RANGE, watches
# PROBE_SENSOR_RANGE around it and reports by laser like a probe. It can pulse every
# SAT_PULSE_COOLDOWN_S, and each pulse gives its position away (and so draws countermissiles).
func _deploy_satellite(s: Dictionary) -> Dictionary:
	s["sats_left"] = int(s["sats_left"]) - 1
	var side := "hostile" if _is_hostile(s) else "friendly"
	var is_gp_sat: bool = _has_gravitic_pulse(side)
	var sat := {"id": "S%d" % next_probe_id, "kind": "sat", "side": side, "parent_id": str(s["id"]), "parent_name": str(s["name"]),
		"pos": Vector2(s["pos"]), "vel": Vector2.ZERO,
		"t0": game_time, "sample_acc": 0.0, "reports": [], "known": {}, "pulse_used": false, "pulse_queued": false,
		"pulse_at": -1.0, "revealed_until": -1.0, "spotted": false, "next_pulse_t": -1.0, "gravitic_pulse": is_gp_sat}
	next_probe_id += 1
	probes.append(sat)
	_record_event("satellite_deploy", {"ship_id": str(s["id"]), "probe_id": sat["id"]})
	if side == "friendly":
		if is_gp_sat:
			_log("[color=cyan]%s deploys Gravitic Pulse satellite %s — zero light-speed lag, watches %d hexes.[/color]" % [s["name"], sat["id"], int(PROBE_SENSOR_RANGE)])
		else:
			_log("[color=cyan]%s deploys satellite %s here. It holds station, watches %d hexes and is very hard to find.[/color]" % [s["name"], sat["id"], int(PROBE_SENSOR_RANGE)])
	return sat


func _on_sat_pressed() -> void:
	var s := _active_friendly()
	if s.is_empty() or state != "plan" or replay_mode or not bool(s["alive"]):
		return
	if bool(s.get("sat_queued", false)):
		s["sat_queued"] = false
		_log("%s's satellite deployment is cancelled." % s["name"])
	elif int(s.get("sats_left", 0)) <= 0:
		_log("%s has no satellites left." % s["name"])
	else:
		s["sat_queued"] = true
		_log("[color=cyan]%s will drop a satellite at the commit, where it is then.[/color]" % s["name"])
	_update_status()


func _has_gravitic_pulse(side: String) -> bool:
	if side == "friendly" and gravitic_pulse_override:
		return true
	var ships: Array = friendlies if side == "friendly" else hostiles
	for item in ships:
		var sh: Dictionary = item
		if not bool(sh.get("alive", false)):
			continue
		var td: Dictionary = sh.get("strategic_tech", {}) if typeof(sh.get("strategic_tech", null)) == TYPE_DICTIONARY else {}
		if bool(td.get("gravitic_pulse", false)):
			return true
	return false


# Sends the pulse order from the probe's ship; it arrives after the light lag (or instantly with Gravitic Pulse).
func _send_pulse_order(pr: Dictionary) -> void:
	var receiver := sensor_assets_ops._probe_receiver(pr)
	if receiver.is_empty():
		return
	var gp_on: bool = bool(pr.get("gravitic_pulse", false)) or _has_gravitic_pulse(str(pr["side"]))
	var lag: float = 0.0 if gp_on else LightSpeedType.lag_seconds(Vector2(receiver["pos"]).distance_to(Vector2(pr["pos"])))
	pr["pulse_at"] = game_time + lag
	if str(pr["side"]) == "friendly":
		if lag > 0.05:
			sensor_assets_ops._add_light_signal(Vector2(receiver["pos"]), "", str(pr["id"]), lag, Color(0.4, 0.95, 1.0), "PULSE")
			_log("[color=cyan]Pulse order sent to %s %s; it gets there in %.1f s.[/color]" % [_probe_word(pr).to_lower(), pr["id"], lag])
		else:
			_log("[color=cyan]Gravitic Pulse order reached %s %s instantly.[/color]" % [_probe_word(pr).to_lower(), pr["id"]])


# HOUSE (owner request): an enemy ship that hears one of your pings has been found, so going loud
# costs it nothing. It pings back at once (any of its ships that can). If that ping comes back empty,
# it sends a probe toward where your ping came from (_ai_probe_toward), which pulses once it gets close.
func _ai_answer_ping(listener: Dictionary, heard_from: Vector2) -> void:
	# Build 79 (owner): a ping tells the enemy commander you are out there. The fleet goes to action
	# stations, forms up again if it has scattered, and readies its salvos (_ai_fire_decision).
	if not ai_fleet_alerted:
		ai_fleet_alerted = true
		for s in hostiles:
			if bool(s["alive"]):
				_set_alert(s, "action", " (your ping was heard)")
		var in_formation := false
		for s in hostiles:
			if bool(s["alive"]) and not _formation_of(s).is_empty():
				in_formation = true
				break
		if not in_formation:
			_ai_form_up()
	for q in pings:
		if str(q["side"]) == "hostile" and not bool(q["done"]):
			return   # already pinging
	var pinger := {}
	if _can_ping(listener):
		pinger = listener
	else:
		for s in hostiles:
			if _can_ping(s):
				pinger = s
				break
	if pinger.is_empty():
		_ai_probe_toward(heard_from)
		return
	_emit_ping(pinger)
	pings[pings.size() - 1]["reply_to"] = heard_from


func _ai_probe_toward(spot: Vector2) -> void:
	for pr in probes:
		if str(pr["side"]) == "hostile" and pr.has("seek") and not bool(pr["pulse_used"]):
			return   # one is already on its way
	var best := {}
	var best_d := INF
	for s in hostiles:
		if not bool(s["alive"]) or int(s.get("probes_left", 0)) <= 0 or _disabled_reason(s) != "":
			continue
		var d := Vector2(s["pos"]).distance_to(spot)
		if d < best_d:
			best_d = d
			best = s
	if best.is_empty():
		return
	var launched := _launch_probe(best, (spot - Vector2(best["pos"])).angle())
	launched["seek"] = spot


# Build 90: receiver for an in-flight probe/satellite packet (falls back to the surviving flagship if the original ship is lost).
func _report_receiver(rep: Dictionary) -> Dictionary:
	var own := _ship(str(rep.get("dest_id", "")))
	if not own.is_empty() and bool(own["alive"]):
		return own
	var parent_ship := _ship(str(rep.get("parent_id", "")))
	if not parent_ship.is_empty() and bool(parent_ship["alive"]):
		return parent_ship
	return _side_decider(hostiles if str(rep.get("side", "")) == "hostile" else friendlies)


# Build 90: deliver in-flight probe/satellite laser packets independently of whether the sender still exists.
func _step_probe_reports() -> void:
	if probe_reports.is_empty():
		return
	var pending: Array = []
	for rep in probe_reports:
		if game_time < float(rep["arrive_t"]):
			pending.append(rep)
			continue
		var side := str(rep["side"])
		var pid := str(rep["probe_id"])
		if not probe_known.has(pid):
			probe_known[pid] = {}
		var known_map: Dictionary = probe_known[pid]
		var fresh := 0
		var rep_rx := _report_receiver(rep)
		var rep_origin := Vector2(rep_rx["pos"]) if not rep_rx.is_empty() else Vector2(rep["origin"])
		for tid in rep["seen_ids"]:
			_record_sensor_hold(side, str(tid), rep_origin, game_time + PROBE_REPORT_HOLD)
			if not known_map.has(tid):
				known_map[tid] = true
				fresh += 1
		if fresh > 0 and side == "friendly":
			var receiver := _report_receiver(rep)
			var lost_note := " (final transmission)" if sensor_assets_ops._probe_by_id(pid).is_empty() else ""
			_log("[color=cyan]%s %s reports %d new enemy ship%s%s (the data took %.1f s to reach %s).[/color]" % [str(rep["probe_word"]), pid, fresh, "" if fresh == 1 else "s", lost_note, float(rep["lag"]), receiver.get("name", "your fleet")])
	probe_reports = pending


func _step_probes(dt: float) -> void:
	_step_probe_reports()
	if probes.is_empty():
		return
	for pr in probes:
		if bool(pr.get("fouled", false)):
			continue
		var next_p: Vector2 = Vector2(pr["pos"]) + Vector2(pr["vel"]) * dt
		if next_p.is_finite():
			pr["pos"] = next_p
		var side := str(pr["side"])
		var watched: Array = hostiles if side == "friendly" else friendlies
		var receiver := sensor_assets_ops._probe_receiver(pr)
		# The other side notices a probe that drifts close to one of its ships.
		if not bool(pr["spotted"]):
			for w in watched:
				if bool(w["alive"]) and Vector2(w["pos"]).distance_to(Vector2(pr["pos"])) <= (SAT_DETECT_RANGE if str(pr.get("kind", "probe")) == "sat" else PROBE_DETECT_RANGE):
					pr["spotted"] = true
					if side == "friendly":
						_set_alert(w, "action")
					else:
						_log("[color=orange]%s has spotted an enemy probe drifting close by.[/color]" % w["name"])
					break
		# An enemy probe sent toward a heard ping pulses once it is close (or has been out a while).
		if pr.has("seek") and not bool(pr["pulse_used"]) and float(pr["pulse_at"]) < 0.0:
			if Vector2(pr["pos"]).distance_to(Vector2(pr["seek"])) <= AI_PROBE_SEEK_PULSE or game_time - float(pr["t0"]) >= AI_PROBE_SEEK_MAX_S:
				_send_pulse_order(pr)
		# Pulse when the order arrives.
		if float(pr["pulse_at"]) >= 0.0 and game_time >= float(pr["pulse_at"]):
			pr["pulse_at"] = -1.0
			if str(pr.get("kind", "probe")) == "sat":
				pr["next_pulse_t"] = game_time + SAT_PULSE_COOLDOWN_S
			else:
				pr["pulse_used"] = true
			var gp_side: bool = bool(pr.get("gravitic_pulse", false)) or _has_gravitic_pulse(side)
			var relay: float = 0.0 if (receiver.is_empty() or gp_side) else LightSpeedType.lag_seconds(Vector2(receiver["pos"]).distance_to(Vector2(pr["pos"])))
			pings.append({"origin": Vector2(pr["pos"]), "t0": game_time, "side": side, "emitter_id": "", "probe_id": str(pr["id"]),
				"emitter_name": "%s %s" % [_probe_word(pr), pr["id"]] if side == "friendly" else "an enemy probe", "relay_delay": relay,
				"reached": {}, "returned": {}, "heard": false, "done": false})
			_record_event("probe_pulse", {"probe_id": str(pr["id"])})
			if side == "friendly":
				if gp_side:
					_log("[color=cyan]%s %s pulses. Echoes relayed instantly to %s (Gravitic Pulse).[/color]" % [_probe_word(pr), pr["id"], receiver.get("name", "your fleet")])
				else:
					_log("[color=cyan]%s %s pulses. Echoes are relayed to %s with a %.1f s delay.[/color]" % [_probe_word(pr), pr["id"], receiver.get("name", "your fleet"), relay])
		# Sensor report down the laser link (suppressed while spoofed).
		pr["sample_acc"] = float(pr["sample_acc"]) + dt
		if float(pr["sample_acc"]) < PROBE_SAMPLE_S or receiver.is_empty():
			continue
		pr["sample_acc"] = 0.0
		if float(pr.get("spoofed_until", -1.0)) > game_time:
			pr["spotted_cnt"] = 0
			continue
		var seen_ids: Array = []
		var spotted_n: int = 0
		var pr_pos_w: Vector2 = Vector2(pr["pos"])
		var pr_sensor_r: float = float(pr.get("sensor_range", PROBE_SENSOR_RANGE))
		for t in watched:
			if bool(t["alive"]) and Vector2(t["pos"]).distance_to(pr_pos_w) <= _detect_range(pr_sensor_r, t):
				seen_ids.append(str(t["id"]))
				if side == "friendly" and not sensor_contact_ops._los_blocked(pr_pos_w, Vector2(t["pos"])):
					spotted_n += 1
		pr["spotted_cnt"] = spotted_n
		if not seen_ids.is_empty():
			var gp_rep: bool = bool(pr.get("gravitic_pulse", false)) or _has_gravitic_pulse(side)
			var lag: float = 0.0 if gp_rep else LightSpeedType.lag_seconds(Vector2(receiver["pos"]).distance_to(Vector2(pr["pos"])))
			probe_reports.append({
				"arrive_t": game_time + lag,
				"seen_ids": seen_ids,
				"lag": lag,
				"origin": Vector2(pr["pos"]),
				"side": side,
				"probe_id": str(pr.get("id", "")),
				"probe_word": _probe_word(pr),
				"parent_id": str(pr.get("parent_id", "")),
				"dest_id": str(receiver.get("id", "")),
			})
	# Out of power.
	var keep_probes: Array = []
	for q_item in probes:
		var pr: Dictionary = q_item
		if str(pr.get("kind", "probe")) != "sat" and game_time - float(pr["t0"]) >= PROBE_LIFE_S:
			if str(pr["side"]) == "friendly":
				_log("Probe %s has run out of power." % pr["id"])
		else:
			keep_probes.append(pr)
	probes = keep_probes


# Ships shoot down probes they have detected (HOUSE, owner request): a probe that has been spotted
# drifting close, or that gave itself away with a pulse, draws a countermissile from the nearest
# ship in range that has countermissiles left. One countermissile in flight per probe; on a miss
# the next one goes out. Both sides do this automatically.
func _probe_known_to_enemy(pr: Dictionary) -> bool:
	return bool(pr["spotted"]) or float(pr["revealed_until"]) > game_time


func _step_probe_killers(dt: float) -> void:
	# Launch at any detected probe that has nothing on its way to it yet.
	for pr in probes:
		if bool(pr.get("fouled", false)) or bool(pr.get("killer_out", false)) or not _probe_known_to_enemy(pr):
			continue
		var shooters: Array = hostiles if str(pr["side"]) == "friendly" else friendlies
		var best := {}
		var best_d := PROBE_KILL_RANGE
		for s in shooters:
			if not bool(s["alive"]) or int(s.get("cm_magazine", 0)) <= 0 or _disabled_reason(s) != "":
				continue
			var d := Vector2(s["pos"]).distance_to(Vector2(pr["pos"]))
			if d <= best_d:
				best_d = d
				best = s
		if best.is_empty():
			continue
		best["cm_magazine"] = int(best["cm_magazine"]) - 1
		pr["killer_out"] = true
		probe_killers.append({
			"pos": Vector2(best["pos"]),
			"probe_id": str(pr["id"]),
			"shooter_name": _shown_name(best),
			"side": "hostile" if _is_hostile(best) else "friendly",
			"trail": [Vector2(best["pos"])],
			"trail_times": [float(game_time)],
			"last_trail_t": float(game_time),
		})
		if str(pr["side"]) == "friendly":
			_log("[color=orange]%s fires a countermissile at your probe %s (%d hexes).[/color]" % [_shown_name(best), pr["id"], roundi(best_d)])
		else:
			_log("[color=cyan]%s fires a countermissile at the enemy probe (%d hexes).[/color]" % [_shown_name(best), roundi(best_d)])
	if probe_killers.is_empty():
		return
	var keep: Array = []
	var destroyed: Array = []
	for k in probe_killers:
		var pr := sensor_assets_ops._probe_by_id(str(k["probe_id"]))
		if pr.is_empty():
			continue   # the probe ran out of power or was already destroyed
		var to_probe: Vector2 = Vector2(pr["pos"]) - Vector2(k["pos"])
		var step := CM_SPEED * dt
		if to_probe.length() > CM_INTERCEPT + step:
			k["pos"] = Vector2(k["pos"]) + to_probe.normalized() * step
			var lt: float = float(k.get("last_trail_t", -1.0))
			if float(game_time) - lt >= 0.18:
				var tr: Array = k.get("trail", []) as Array
				var ts: Array = k.get("trail_times", []) as Array
				tr.append(Vector2(k["pos"]))
				ts.append(float(game_time))
				if tr.size() > 10:
					tr.pop_front()
					ts.pop_front()
				k["trail"] = tr
				k["trail_times"] = ts
				k["last_trail_t"] = float(game_time)
			keep.append(k)
			continue
		pr["killer_out"] = false
		var mine := str(pr["side"]) == "friendly"
		if damage_rng.randi_range(1, 100) <= PROBE_KILL_CHANCE:
			destroyed.append(str(pr["id"]))
			flash.append({"pos": Vector2(pr["pos"]), "text": "probe destroyed", "age": 0.0})
			if mine:
				_log("[color=orange]Probe %s destroyed by %s's countermissile.[/color]" % [pr["id"], k["shooter_name"]])
			else:
				_log("[color=cyan]%s's countermissile destroys the enemy probe.[/color]" % k["shooter_name"])
			_record_event("probe_destroyed", {"probe_id": str(pr["id"])})
		elif mine:
			_log("%s's countermissile misses probe %s." % [k["shooter_name"], pr["id"]])
		else:
			_log("%s's countermissile misses the enemy probe." % k["shooter_name"])
	probe_killers = keep
	if not destroyed.is_empty():
		# Build 82: a satellite left from an earlier battle that is shot down leaves the map record at
		# once, so restarting the battle doesn't bring it back.
		for pid in destroyed:
			var gone := sensor_assets_ops._probe_by_id(str(pid))
			if not gone.is_empty() and bool(gone.get("system_sat", false)) and not active_strategic_encounter.is_empty():
				active_strategic_encounter["carryover_sat_lost"] = int(active_strategic_encounter.get("carryover_sat_lost", 0)) + 1
				if str(gone.get("side", "")) == "friendly":
					_log("[color=orange]System Recon Buoy %s destroyed — replace via the Star System Orrery.[/color]" % str(gone["id"]))
				else:
					_log("[color=cyan]Enemy System Recon Buoy %s destroyed![/color]" % str(gone["id"]))
			if not gone.is_empty() and bool(gone.get("inherited", false)):
				var saved: Array = sensor_assets_ops._map_record().get("satellites", [])
				for i in range(saved.size() - 1, -1, -1):
					var entry: Dictionary = saved[i]
					if Vector2(float(entry.get("x", 0.0)), float(entry.get("y", 0.0))).distance_to(Vector2(gone["pos"])) < 0.5:
						saved.remove_at(i)
						break
				campaign.save()
		var surviving_probes: Array = []
		for q_item in probes:
			if not destroyed.has(str((q_item as Dictionary).get("id", ""))):
				surviving_probes.append(q_item)
		probes = surviving_probes


func _draw_probe_killers(mid_world: Vector2, mid_screen: Vector2, px: float) -> void:
	for k in probe_killers:
		var pr := sensor_assets_ops._probe_by_id(str(k["probe_id"]))
		if pr.is_empty():
			continue
		# Your own countermissiles always show; the enemy's show once they're within your passive range.
		if str(k["side"]) == "hostile":
			var visible_to_you := false
			for f in friendlies:
				if bool(f["alive"]) and Vector2(f["pos"]).distance_to(Vector2(k["pos"])) <= PASSIVE_SHIP_RANGE:
					visible_to_you = true
					break
			if not visible_to_you:
				continue
		var at: Vector2 = mid_screen + (Vector2(k["pos"]) - mid_world) * px
		var pk_delta: Vector2 = Vector2(pr["pos"]) - Vector2(k["pos"])
		var heading: Vector2 = pk_delta.normalized() if pk_delta.length_squared() > 0.0001 else Vector2.RIGHT
		var col := Color(0.4, 0.95, 1.0) if str(k["side"]) == "friendly" else Color(1.0, 0.55, 0.3)
		draw_line(at - heading * 8.0, at, col, 2.0)
		draw_circle(at, 2.0, col)


# ---------- Marine boarding craft (Build 76, HOUSE; rules in combat/boarding.gd) ----------
# Board (weapons bar) sends every craft of the selected ship at an enemy ship at the commit. Craft
# fly at CRAFT_SPEED on top of the target's own velocity; ships near a craft shoot at it with point
# defence each second (decoy countermissiles and ECM help). Docked Marines fight the crew in rounds
# on the target (s["boarding"]); holding half the ship takes its bridge (disabled), holding all of it
# captures the ship: out of the battle, a prize in the campaign, and its tactical plot shows the
# capturing side the other fleet for INTEL_HOLD_S. Holdouts can rise for HOLDOUT_S afterwards.
# The enemy sends craft at your struck or disabled ships within range.

const AI_BOARD_CHANCE := 50   # HOUSE: % per cycle an enemy ship with craft boards a struck or disabled ship in range
var battle_intel: Array = []  # intelligence from ships you captured this battle (filed in the campaign)


func _side_of(s: Dictionary) -> String:
	return "hostile" if _is_hostile(s) else "friendly"


# ---------- engineering ships (Build 77, owner's request 2026-12-05) ----------
# Minefields and recon satellites are carried by engineering ships, not by the ships of the battle
# line. A class is an engineering ship when its data has "engineering": true; it may set its own
# "mines" and "satellites" counts (defaults ENG_MINES / ENG_SATS). Every other ship carries none.
# Until a fleet has an engineering ship (the class file is still to be added), that fleet keeps the
# old allowance of MINES_PER_SHIP / SATS_PER_SHIP on every ship, and the log says so.

const ENG_MINES := 3
const ENG_SATS := 4


func play_mode_transition(title: String, subtitle: String, accent: Color = Color(0.32, 0.88, 1.0)) -> void:
	if transition_overlay != null:
		transition_overlay.play_reveal(title, subtitle, accent)
	if tactical_audio != null:
		tactical_audio.play("ui_commit")


# A struck, captured, or non-explosively hulked ship: out of the fight, but its intact hull drifts on.
func _is_hulk(s: Dictionary) -> bool:
	return not bool(s.get("alive", false)) and (bool(s.get("struck", false)) or bool(s.get("captured", false)) or bool(s.get("hulked", false))) and not bool(s.get("exploded", false)) and not bool(s.get("going_critical", false))


# Build 76 / Build 366: hulks and ships going critical keep drifting on their last velocity.
func _drift_hulks(dt: float) -> void:
	for s in fleet:
		if _is_hulk(s) or bool(s.get("going_critical", false)):
			s["pos"] = Vector2(s["pos"]) + Vector2(s["vel"]) * dt


func _refresh_probe_buttons() -> void:
	if probe_btn == null:
		return
	var s := _active_friendly()
	var alive := bool(s.get("alive", false))
	var left := int(s.get("probes_left", 0))
	var probe_set := bool(s.get("probe_queued", false))
	probe_btn.text = "Aim..." if probe_aiming else "Probe %d" % left
	_tint_button(probe_btn, CMD_QUEUED_COL if probe_set or probe_aiming else Color(0, 0, 0, 0))
	probe_btn.disabled = replay_mode or state != "plan" or not alive or (left <= 0 and not probe_set)
	if fire_btn != null:
		var fire_set := bool(s.get("fire_queued", false))
		fire_btn.text = ("Pick target..." if _held_any(s) else "Aim blind...") if fire_aiming else "Manual Fire"
		_tint_button(fire_btn, CMD_QUEUED_COL if fire_set or fire_aiming else Color(0, 0, 0, 0))
		fire_btn.disabled = replay_mode or state != "plan" or not alive or (int(s.get("magazine", 0)) <= 0 and not fire_set)
	if board_btn != null:
		var board_set := bool(s.get("board_queued", false))
		var sc_board_set := str(s.get("scenario_interact_target_id", "")) != ""
		var sc_board_avail := scenario_rt != null and scenario_rt.has_boardable_scenario_targets()
		var craft_n := int(s.get("craft_left", 0))
		board_btn.text = "Pick target..." if board_aiming else ("Board (Sc)" if (craft_n <= 0 and (sc_board_avail or sc_board_set)) else "Board %d" % craft_n)
		_tint_button(board_btn, CMD_QUEUED_COL if board_set or sc_board_set or board_aiming else Color(0, 0, 0, 0))
		board_btn.disabled = replay_mode or state != "plan" or not alive or (craft_n <= 0 and not board_set and not sc_board_avail and not sc_board_set)
	# Pulse: how many of your probes and satellites could pulse now; amber while any are set.
	var ready_n := 0
	var set_n := 0
	for pr in sensor_assets_ops._pulsable_devices():
		if sensor_assets_ops._pulse_ready(pr):
			ready_n += 1
		if bool(pr["pulse_queued"]):
			set_n += 1
	pulse_btn.text = "Pulse %d" % ready_n
	_tint_button(pulse_btn, CMD_QUEUED_COL if set_n > 0 else Color(0, 0, 0, 0))
	pulse_btn.disabled = replay_mode or state != "plan" or (ready_n == 0 and set_n == 0)
	if hack_btn != null:
		var hack_targets: Array = sensor_assets_ops._hackable_satellites()
		var hack_n: int = hack_targets.size()
		var hack_set: int = 0
		for h_pr in hack_targets:
			if str((h_pr as Dictionary).get("hack_queued_mode", "")) != "":
				hack_set += 1
		hack_btn.text = "Hack %d" % hack_n
		_tint_button(hack_btn, CMD_QUEUED_COL if hack_set > 0 else Color(0, 0, 0, 0))
		hack_btn.disabled = replay_mode or state != "plan" or (hack_n == 0 and hack_set == 0)
	var sats := int(s.get("sats_left", 0))
	var sat_set := bool(s.get("sat_queued", false))
	sat_btn.text = ("GP Sat %d" if _has_gravitic_pulse("friendly") else "Sat %d") % sats
	_tint_button(sat_btn, CMD_QUEUED_COL if sat_set else Color(0, 0, 0, 0))
	sat_btn.disabled = replay_mode or state != "plan" or not alive or (sats <= 0 and not sat_set)
	var mines := int(s.get("mines_left", 0))
	var mine_set := bool(s.get("mine_queued", false))
	mine_btn.text = "Mines %d" % mines
	_tint_button(mine_btn, CMD_QUEUED_COL if mine_set else Color(0, 0, 0, 0))
	mine_btn.disabled = replay_mode or state != "plan" or not alive or (mines <= 0 and not mine_set)


func _draw_probe(pr: Dictionary, mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	var friendly := str(pr["side"]) == "friendly"
	if not friendly and not bool(pr["spotted"]) and float(pr["revealed_until"]) <= game_time and state != "over":
		return
	var pr_pos_w_chk: Vector2 = Vector2(pr.get("pos", Vector2.ZERO))
	if not pr_pos_w_chk.is_finite() or not is_finite(px) or px <= 0.0:
		return
	var at: Vector2 = mid_screen + (pr_pos_w_chk - mid_world) * px
	if not at.is_finite():
		return
	var is_sat: bool = str(pr.get("kind", "probe")) == "sat"
	var is_sys_sat: bool = bool(pr.get("system_sat", false))
	var is_fouled: bool = bool(pr.get("fouled", false))
	var pr_sensor_r: float = float(pr.get("sensor_range", PROBE_SENSOR_RANGE))
	var col := Color(0.84, 0.42, 0.86, 0.85) if is_fouled else (Color(0.4, 0.95, 1.0) if friendly else Color(1.0, 0.55, 0.3))
	var spotted_cnt: int = 0
	if friendly:
		var p_clip := Rect2(-VIEW_MARGIN, -VIEW_MARGIN, size.x + 2.0 * VIEW_MARGIN, size.y + 2.0 * VIEW_MARGIN)
		if VectorVfxType.circle_perimeter_intersects_rect(at, pr_sensor_r * px, p_clip):
			draw_arc(at, pr_sensor_r * px, 0.0, TAU, 64, Color(col, 0.08 if is_fouled else 0.12), 1.0)
		var pr_hovered: bool = map_hover.distance_to(at) <= 22.0
		if pr_hovered or arcs_pinned:
			var det_r_px: float = (SAT_DETECT_RANGE if is_sat else PROBE_DETECT_RANGE) * px
			if det_r_px >= 6.0 and VectorVfxType.circle_perimeter_intersects_rect(at, det_r_px, p_clip):
				draw_arc(at, det_r_px, 0.0, TAU, 36, Color(1.0, 0.80, 0.42, 0.32), 1.0)
		if not is_fouled:
			spotted_cnt = int(pr.get("spotted_cnt", 0))
			var receiver := sensor_assets_ops._probe_receiver(pr)
			if not receiver.is_empty():
				var rs: Vector2 = mid_screen + (Vector2(receiver["pos"]) - mid_world) * px
				var p_seg := VectorVfxType.clip_segment_to_rect(at, rs, p_clip)
				if p_seg.size() >= 2:
					draw_dashed_line(Vector2(p_seg[0]), Vector2(p_seg[1]), Color(col, 0.25), 1.0, 6.0, false)
	var marker_clip := Rect2(-240.0, -240.0, size.x + 480.0, size.y + 480.0)
	if not marker_clip.has_point(at):
		return
	var r := 5.0
	# Probes are diamonds, satellites small squares.
	var shape := PackedVector2Array([at + Vector2(-r, -r) * 0.8, at + Vector2(r, -r) * 0.8, at + Vector2(r, r) * 0.8, at + Vector2(-r, r) * 0.8]) if is_sat else PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)])
	draw_colored_polygon(shape, Color(col, 0.35))
	shape.append(shape[0])
	draw_polyline(shape, col, 1.5)
	if is_sys_sat:
		var tick := r * 1.35
		draw_line(at + Vector2(-tick, 0.0), at + Vector2(-r * 0.8, 0.0), col, 1.2)
		draw_line(at + Vector2(r * 0.8, 0.0), at + Vector2(tick, 0.0), col, 1.2)
		draw_line(at + Vector2(0.0, -tick), at + Vector2(0.0, -r * 0.8), col, 1.2)
		draw_line(at + Vector2(0.0, r * 0.8), at + Vector2(0.0, tick), col, 1.2)
	var tag := str(pr["id"])
	if bool(pr.get("gravitic_pulse", false)):
		tag += " [GP]"
	if is_fouled:
		tag += " [FOULED]"
	elif float(pr.get("spoofed_until", -1.0)) > game_time:
		tag += " [SPOOFED %ds]" % maxi(1, int(ceil(float(pr["spoofed_until"]) - game_time)))
	elif str(pr.get("hacked_by", "")) != "":
		tag += " [HIJACKED]"
	elif friendly and bool(pr.get("pulse_queued", false)):
		tag += "  PULSE SET"
	elif is_sat and bool(pr.get("inherited", false)):
		tag += " · BUOY"
	elif is_sat and game_time < float(pr.get("next_pulse_t", -1.0)):
		tag += " (recharging %d s)" % int(ceil(float(pr["next_pulse_t"]) - game_time))
	elif bool(pr["pulse_used"]):
		tag += " (pulsed)"
	elif is_sys_sat and str(pr.get("role", "")) != "":
		tag += " · %s" % str(pr.get("role", "System Buoy"))
	if friendly and not is_fouled and spotted_cnt > 0:
		tag += " [%d spotted]" % spotted_cnt
	if friendly and not is_sat:
		var rem_s: int = maxi(0, int(ceil(PROBE_LIFE_S - (game_time - float(pr.get("t0", game_time))))))
		if rem_s >= 60:
			tag += " (%dm%02ds)" % [rem_s / 60, rem_s % 60]
		else:
			tag += " (%ds)" % rem_s
	draw_string(font, at + Vector2(7, -6), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(col, 0.9))


# ---------- active pings, silent running, stealth, contacts & blind seekers (delegated to scripts/combat/sensor_contact_ops.gd, Build 190) ----------
func _can_ping(s: Dictionary) -> bool:
	return sensor_contact_ops._can_ping(s)
func _on_silent_pressed() -> void:
	sensor_contact_ops._on_silent_pressed()
func _break_silence(s: Dictionary, why: String) -> void:
	sensor_contact_ops._break_silence(s, why)
func _step_silence() -> void:
	sensor_contact_ops._step_silence()
func _on_stealth_pressed() -> void:
	sensor_contact_ops._on_stealth_pressed()
func _step_stealth() -> void:
	sensor_contact_ops._step_stealth()
func _stealth_defenses_on(s: Dictionary) -> bool:
	return sensor_contact_ops._stealth_defenses_on(s)
func _stealth_weapons_on(s: Dictionary) -> bool:
	return sensor_contact_ops._stealth_weapons_on(s)
func _stealth_ready_left(s: Dictionary) -> float:
	return sensor_contact_ops._stealth_ready_left(s)
func _detect_range(base: float, t: Dictionary) -> float:
	return sensor_contact_ops._detect_range(base, t)
func _drive_factor(s: Dictionary) -> float:
	return sensor_contact_ops._drive_factor(s)
func _ai_believed_pos(target: Dictionary) -> Vector2:
	return sensor_contact_ops._ai_believed_pos(target)
func _ping_wait(s: Dictionary) -> int:
	return sensor_contact_ops._ping_wait(s)
func _on_ping_pressed() -> void:
	sensor_contact_ops._on_ping_pressed()
func _fire_queued_pings() -> void:
	sensor_contact_ops._fire_queued_pings()
func _emit_ping(s: Dictionary) -> void:
	sensor_contact_ops._emit_ping(s)
func _step_pings() -> void:
	sensor_contact_ops._step_pings()
func _ai_consider_ping() -> void:
	sensor_contact_ops._ai_consider_ping()
func _update_contacts(dt: float) -> void:
	sensor_contact_ops._update_contacts(dt)
func _sample_target_history(dt: float) -> void:
	sensor_contact_ops._sample_target_history(dt)
func _record_sensor_hold(side: String, target_id: String, origin_pos: Vector2, expire_t: float) -> void:
	sensor_contact_ops._record_sensor_hold(side, target_id, origin_pos, expire_t)
func _ship_holds(ship: Dictionary, target: Dictionary) -> bool:
	return sensor_contact_ops._ship_holds(ship, target)
func _displayed_ship_pos(s: Dictionary) -> Vector2:
	return sensor_contact_ops._displayed_ship_pos(s)
func _viewer_sighting_info(e: Dictionary) -> Dictionary:
	return sensor_contact_ops._viewer_sighting_info(e)
func _viewer_holds(e: Dictionary) -> bool:
	return sensor_contact_ops._viewer_holds(e)
func _nearest_held(s: Dictionary) -> Dictionary:
	return sensor_contact_ops._nearest_held(s)
func _held_any(s: Dictionary) -> bool:
	return sensor_contact_ops._held_any(s)
func _blind_point(pos: Vector2) -> Dictionary:
	return sensor_contact_ops._blind_point(pos)
func _is_blind_point(t: Dictionary) -> bool:
	return sensor_contact_ops._is_blind_point(t)
func _blind_seek(m: Dictionary) -> Dictionary:
	return sensor_contact_ops._blind_seek(m)
func _blind_loiter(m: Dictionary) -> void:
	sensor_contact_ops._blind_loiter(m)
func _blind_lost(m: Dictionary) -> void:
	sensor_contact_ops._blind_lost(m)


func _step(dt: float) -> void:
	cycle_t += dt
	game_time += dt
	# Build 141: Refresh 2D spatial hash grids once at the start of each tick so contacts, beams, AI, and missiles all share them.
	spatial_grid_friendly.rebuild_from_ships(friendlies)
	spatial_grid_hostile.rebuild_from_ships(hostiles)
	_step_probes(dt)
	sensor_assets_ops._step_sat_hacks()
	_step_probe_killers(dt)
	_drift_hulks(dt)
	boarding_ops._step_boarding_craft(dt)
	boarding_ops._step_boarding_fights()
	sensor_assets_ops._step_minefields(dt)
	_step_pings()
	strike_ops._step_demand()
	strike_ops._step_enemy_demand()
	strike_ops._step_strike_notices()
	strike_ops._step_fleet_strike_orders()
	withdraw_ops._step_orders()
	_sample_target_history(dt)
	contact_update_accum += dt
	if contact_update_accum >= CONTACT_UPDATE_INTERVAL:
		var contact_dt := contact_update_accum
		contact_update_accum = 0.0
		_update_contacts(contact_dt)
		if not bool(initial_bearing_intel.get("cleared", true)):
			for hs_c in hostiles:
				if bool((hs_c as Dictionary).get("alive", false)) and bool(_detected_ship(hs_c as Dictionary)):
					initial_bearing_intel["cleared"] = true
					break
	_step_silence()
	_step_stealth()
	_step_qship_scans()
	event_sample_accum += dt
	if event_sample_accum >= REPLAY_SAMPLE_STEP:
		event_sample_accum = 0.0
		cycle_event_log.sample(cycle_t, _battle_snapshot())
	# Beams: every living ship fires at the nearest enemy within its beam reach.
	for shooter in fleet:
		if not bool(shooter["alive"]):
			continue
		var beam_target := _nearest_enemy(shooter, false, true)
		if not beam_target.is_empty() and Vector2(shooter["pos"]).distance_to(Vector2(beam_target["pos"])) <= float(_beam_reach(shooter)) + 0.5:
			_try_fire_beams(shooter, beam_target)
	trail_timer += dt
	if trail_timer >= TRAIL_STEP:
		trail_timer = 0.0
		var ship_trail_life: float = float(TRAIL_MAX) * TRAIL_STEP
		for s in fleet:
			var sd_tr: Dictionary = s as Dictionary
			var sid_tr: String = str(sd_tr["id"])
			if bool(sd_tr["alive"]) and not bool(sd_tr.get("withdrawn", false)):
				if StealthType.is_dark(sd_tr):
					_add_trail_sample(sid_tr, Vector2.INF, 0.0, "dark")
				else:
					var tons_tr: float = float(_ship_tons(sd_tr))
					var world_hl_tr: float = clampf(pow(maxf(1.0, tons_tr) / 100000.0, 0.28) * 0.42, 0.28, 1.35)
					var stern_p: Vector2 = Vector2(sd_tr["pos"]) - Vector2.from_angle(float(sd_tr["facing"])) * world_hl_tr
					var is_ot_tr: bool = bool(sd_tr.get("overthrust", false))
					var is_coast_tr: bool = bool(sd_tr.get("coast", false)) or float(sd_tr.get("plan_thrust", 0.0)) <= 0.04
					var p_st: String = "overthrust" if is_ot_tr else ("coast" if is_coast_tr else "drive")
					var w_mult: float = clampf(pow(maxf(1.0, tons_tr) / 100000.0, 0.22), 0.72, 1.85) * (1.45 if is_ot_tr else (0.58 if is_coast_tr else 1.0))
					_add_trail_sample(sid_tr, stern_p, w_mult, p_st)
			elif trails.has(sid_tr):
				var dead_t: Array = trails[sid_tr] as Array
				if not dead_t.is_empty():
					var drop_tr: int = 0
					var dt_sz: int = dead_t.size()
					while drop_tr < dt_sz:
						var item_tr: Variant = dead_t[drop_tr]
						if item_tr is Dictionary and (item_tr as Dictionary).has("t"):
							if (game_time - float((item_tr as Dictionary)["t"])) >= ship_trail_life:
								drop_tr += 1
							else:
								break
						else:
							drop_tr += 1
					if drop_tr >= dt_sz:
						trails[sid_tr] = []
					elif drop_tr > 0:
						trails[sid_tr] = dead_t.slice(drop_tr)
	_sample_missile_trails(dt)
	_run_queue()
	for s in hostiles:
		enemy_fire_ops._run_ai_fire_plan(s)
		_ai_steer(s)
	_step_standing_orders()
	_steer_destinations(ship_index, true, _live_anchors())
	_steer_formations(ship_index, true, _live_anchors())
	for s in fleet:
		if s["alive"]:
			_step_ship(s, dt)
	for fid in formations:
		_step_ship(formations[fid]["anchor"], dt)
	withdraw_ops._check_edges()
	if scenario_rt != null:
		scenario_rt.step(dt)
	_refresh_tick_defense_caches()
	cm_decision_accum += dt
	if cm_decision_accum >= CM_DECISION_INTERVAL:
		cm_decision_accum = 0.0
		for s in hostiles:
			_ai_respond(s)
		_auto_cm_respond()
		for s in hostiles:
			_ai_wedge(s)
		for s in friendlies:
			if str(s.get("auto_wedge", "manual")) != "manual":
				_auto_wedge_ship(s, str(s["auto_wedge"]))
	_step_cms(dt)
	_step_missiles(dt)
	if pod_ops != null:
		pod_ops.step(dt, game_time)
	if lac_ops != null:
		lac_ops.step(dt)
	tick_caches_valid = false
	if approach_active:
		if battle_end_pending:
			_stop_approach("battle ending", false)
		else:
			var a_reason := _approach_interrupt_reason()
			if a_reason != "":
				_stop_approach(a_reason, true)
	for cl in escape_pods:
		for pod in cl["pods"]:
			pod["pos"] = Vector2(pod["pos"]) + Vector2(pod["vel"]) * dt
	if not debris_pieces.is_empty():
		var write_deb := 0
		for i in range(debris_pieces.size()):
			var dp: Dictionary = debris_pieces[i]
			var next_age := float(dp["age"]) + dt
			dp["age"] = next_age
			if next_age < float(dp["duration"]):
				dp["pos"] = Vector2(dp["pos"]) + Vector2(dp["vel"]) * dt
				dp["angle"] = float(dp["angle"]) + float(dp["spin"]) * dt
				debris_pieces[write_deb] = dp
				write_deb += 1
		debris_pieces.resize(write_deb)
	_step_critical_ships(dt)
	_process_destroyed_ships()
	if not pending_blasts.is_empty():
		var blasts := pending_blasts
		pending_blasts = []
		for b in blasts:
			_resolve_blast(b)
		_process_destroyed_ships()
	if stand_down_resolve_until > 0.0:
		if not _has_pending_missile_stand_downs() or game_time >= stand_down_resolve_until:
			stand_down_resolve_until = -1.0
			_end_game()
		return
	if cycle_t >= CYCLE_SECONDS - 0.0001:
		cycle_t = CYCLE_SECONDS
		_run_queue()
		for s in hostiles:
			enemy_fire_ops._run_ai_fire_plan(s)
		_finish_cycle()


# True while a due salvo order should keep waiting: the option is on, it isn't an off-bore order,
# and fewer ready tubes bear on the target than the order asks for (though some still could).
func _order_should_wait(q: Dictionary) -> bool:
	if not bool(q.get("wait_for_arc", false)) or bool(q.get("off_bore", false)):
		return false
	var shooter: Dictionary = _ship(str(q.get("shooter", "")))
	var wait_target := _order_target(q)
	if shooter.is_empty() or not bool(shooter.get("alive", false)) or wait_target.is_empty():
		return false
	var reserved: Array = q.get("launcher_ids", [])
	var ready_bearing := 0
	for launcher in _effective_launcher_boxes(shooter):
		var lid := str(launcher["id"])
		if float(launcher["ready_at"]) > game_time + QUEUE_EPSILON:
			continue
		if not (lid in reserved) and _launcher_held_by_queue(str(shooter["id"]), lid):
			continue
		if _mount_bears(shooter, _mount_for_tube(shooter, lid), wait_target):
			ready_bearing += 1
	return ready_bearing < int(q["n"])


func _add_trail(who: String, pos: Vector2) -> void:
	_add_trail_sample(who, pos, 1.0, "drive")


func _add_trail_sample(who: String, pos: Vector2, width_mult: float, power_state: String) -> void:
	if not trails.has(who):
		trails[who] = []
	var t: Array = trails[who]
	if power_state == "dark" or not pos.is_finite():
		if not t.is_empty():
			var last_v: Variant = t[t.size() - 1]
			if last_v is Dictionary and str((last_v as Dictionary).get("p", "")) == "dark":
				return
			t.append({"pos": Vector2.INF, "w": 0.0, "p": "dark", "t": game_time})
		return
	t.append({"pos": pos, "w": width_mult, "p": power_state, "t": game_time})
	if t.size() > TRAIL_MAX + 16:
		trails[who] = t.slice(t.size() - TRAIL_MAX)


# Build 75: missile drive trails. A powered salvo keeps its last MISSILE_TRAIL_MAX positions; once
# its drive is off (ballistic, spent or lost) the trail loses a point each sample until it is gone.
func _sample_missile_trails(dt: float) -> void:
	salvo_ops._sample_missile_trails(dt)


func _run_queue() -> void:
	var due: Array = []
	var rest: Array = []
	for q in queue:
		if float(q["t"]) <= cycle_t + QUEUE_EPSILON:
			due.append(q)
		else:
			rest.append(q)
	# Fire when ready: a salvo order whose tubes don't bear yet waits, up to the end of the cycle.
	# Linked orders wait together so the group still launches as one.
	var end_of_cycle := cycle_t >= CYCLE_SECONDS - QUEUE_EPSILON
	var waiting_groups := {}
	for q in due:
		if q["kind"] == "salvo" and not end_of_cycle and _order_should_wait(q):
			waiting_groups[int(q.get("sync_group", 0)) if int(q.get("sync_group", 0)) != 0 else -int(q.get("order_id", 0)) - 1] = true
	var firing: Array = []
	for q in due:
		var group_key: int = int(q.get("sync_group", 0)) if int(q.get("sync_group", 0)) != 0 else -int(q.get("order_id", 0)) - 1
		if q["kind"] == "salvo" and waiting_groups.has(group_key):
			if not bool(q.get("holding", false)):
				q["holding"] = true
				var hold_ship: Dictionary = _ship(str(q.get("shooter", "")))
				if not hold_ship.is_empty():
					_log("%s holds order #%d until its tubes bear on %s (fires by T+%.0f regardless)." % [str(hold_ship.get("name", "Ship")), int(q.get("order_id", 0)), _shown_name(_order_target(q)), CYCLE_SECONDS])
			rest.append(q)
		else:
			firing.append(q)
	queue = rest
	due = firing
	# Maneuvers due at the same moment as a salvo happen first, so a turn and a launch at T+4
	# launch from the new heading's tubes where possible.
	var maneuvers_first: Array = []
	for q in due:
		if q["kind"] == "maneuver":
			maneuvers_first.append(q)
	for q in due:
		if q["kind"] != "maneuver":
			maneuvers_first.append(q)
	due = maneuvers_first
	# Crew mistakes: each friendly order gets one check when it comes due. A delayed order goes back
	# in the queue; a failed one is dropped.
	var checked: Array = []
	for q in due:
		if bool(q.get("fumble_checked", false)):
			checked.append(q)
			continue
		q["fumble_checked"] = true
		var fship: Dictionary = _ship(str(q.get("shooter", "")))
		var role := _order_role(q)
		var outcome := _crew_fumble(fship, role, _order_text(q))
		if outcome == "":
			checked.append(q)
		elif outcome.begins_with("delay:"):
			var delay := float(outcome.trim_prefix("delay:"))
			if q["kind"] == "maneuver":
				# Build 99 (Option C): delayed maneuvers carry over cleanly into next cycle instead of dropping.
				q["t"] = cycle_t + delay
				queue.append(q)
				if cycle_t + delay >= CYCLE_SECONDS - QUEUE_EPSILON:
					_log("  ...carried over into next cycle at T+%.1f." % (cycle_t + delay - CYCLE_SECONDS))
			elif cycle_t + delay >= CYCLE_SECONDS - QUEUE_EPSILON:
				_log("  ...and it is too late to carry out this cycle; the order is lost.")
			else:
				q["t"] = cycle_t + delay
				queue.append(q)
	due = checked
	for q in due:
		if q["kind"] == "maneuver":
			var mship: Dictionary = _ship(str(q.get("shooter", "")))
			if bool(mship["alive"]):
				_apply_maneuver(mship, q, true)
			continue
		if q["kind"] == "salvo":
			var shooter: Dictionary = _ship(str(q.get("shooter", "")))
			var salvo_target := _order_target(q)
			if salvo_target.is_empty() or not bool(shooter["alive"]):
				continue
			_launch(shooter, salvo_target, int(q["n"]), bool(q["probe"]), q.get("launcher_ids", []), bool(q.get("ballistic", false)), float(q.get("activation_delay", 0.0)), bool(q.get("off_bore", false)), int(q.get("link_id", 0)), str(q.get("missile_type", "probe" if bool(q["probe"]) else "standard")))
		else:
			var salvo: Dictionary = _find_salvo(int(q["salvo_id"]))
			if salvo.is_empty():
				_log("Countermissile launch missed: that salvo has already landed or been destroyed.")
			else:
				var cm_shooter: Dictionary = _ship(str(q.get("shooter", "")))
				if cm_shooter.is_empty() or not bool(cm_shooter.get("alive", false)):
					continue
				_launch_cm(cm_shooter, salvo, int(q["n"]))


func _remaining_impeller_fraction(s: Dictionary) -> float:
	var movement: Dictionary = s["data"].get("movement", {})
	var fwd_boxes := maxi(1, int(movement.get("forward_impeller", {}).get("boxes", 1)))
	var aft_boxes := maxi(1, int(movement.get("aft_impeller", {}).get("boxes", 1)))
	var damage_state = DamageResolverType.ensure_state(s)
	var fwd_left := maxi(0, fwd_boxes - int(damage_state.forward_impeller_hits()))
	var aft_left := maxi(0, aft_boxes - int(damage_state.aft_impeller_hits()))
	return minf(float(fwd_left) / float(fwd_boxes), float(aft_left) / float(aft_boxes))


# Extracted to scripts/combat/damage_control_ops.gd (Build 146).

# ---------- crew mistakes ----------

# Chance (%) that an officer fumbles an order, by grade. HOUSE.
const FUMBLE_CHANCE := {"POOR": 15, "AVG": 5, "VETERAN": 2, "ELITE": 1}
const FUMBLE_DELAY_SHARE := 70   # HOUSE: % of fumbles that only delay the order; the rest fail outright


# Which officer carries out an order.
func _order_role(q: Dictionary) -> String:
	match str(q.get("kind", "")):
		"salvo":
			return "TAC"
		"cm":
			return "ATO"
		"maneuver":
			return "ENG" if str(q.get("maneuver", "")) in ["thrust", "coast"] else "HELM"
	return "CREW"


# Rolls for a mistake. Returns "" (no mistake), "delay:<seconds>" or "fail", and logs what went wrong.
# Each officer's mistakes are counted for the battle; repeat offenders are flagged for demotion.
func _crew_fumble(s: Dictionary, role: String, what: String) -> String:
	var tired_pen := 2 if _is_tired(s) else 0
	var chance := maxi(0, int(FUMBLE_CHANCE.get(_grade(s, role), 5)) - ALERT_FUMBLE_STEP * _alert_mod(s) + _trait_mistake_mod(s) + OfficerTraitsType.mistake_mod(s, role) + tired_pen)
	var bridge := _bridge_state(s)
	if bool(bridge["impaired"]) and not bool(bridge["gone"]):
		chance += 5 * absi(int(bridge["penalty"]))
	if damage_rng.randi_range(1, 100) > chance:
		return ""
	var counts: Dictionary = s.get("fumbles", {})
	counts[role] = int(counts.get(role, 0)) + 1
	s["fumbles"] = counts
	var who := "%s's %s (%s)" % [s["name"], ROLE_TITLES.get(role, role), GRADE_NAMES.get(_grade(s, role), "Average")]
	if _is_hostile(s):
		# You only see the effect, and only while your sensors hold the ship; never its officers or grades.
		var slipped := "delay:%.0f" % float(damage_rng.randi_range(1, 3)) if damage_rng.randi_range(1, 100) <= FUMBLE_DELAY_SHARE else "fail"
		if contact_manager.is_currently_detected("friendly", str(s["id"])):
			_log("[color=#80ff99]%s fumbles %s%s.[/color]" % [_shown_name(s), ENEMY_FUMBLE_TEXT.get(role, "an order"), "" if slipped == "fail" else ", late"])
		_record_event("crew_fumble", {"ship_id": str(s["id"]), "role": role, "outcome": slipped, "count": int(counts[role])})
		return slipped
	var outcome := "fail"
	var text := ""
	if damage_rng.randi_range(1, 100) <= FUMBLE_DELAY_SHARE:
		var delay := float(damage_rng.randi_range(1, 3))
		outcome = "delay:%.0f" % delay
		text = "%s is slow with %s; it goes %.0f s late." % [who, what, delay]
	else:
		text = "%s botches %s; it does not happen." % [who, what]
	if int(counts[role]) > 1:
		text += " That is %d mistakes this battle; a candidate for demotion." % int(counts[role])
	_log("[color=orange]%s[/color]" % text)
	_record_event("crew_fumble", {"ship_id": str(s["id"]), "role": role, "outcome": outcome, "count": int(counts[role])})
	return outcome


const ROLE_TITLES := {"TAC": "tactical officer", "EWO": "EW officer", "ATO": "assistant tactical officer", "HELM": "helmsman", "ENG": "engineer", "CREW": "crew"}
const ENEMY_FUMBLE_TEXT := {"TAC": "a missile launch", "ATO": "a countermissile launch", "HELM": "a turn", "ENG": "a thrust change", "CREW": "an order"}


# Extracted to scripts/ui/deployment_ops.gd (Build 146).
func _load_ship_catalog() -> void:
	deployment_ops._load_ship_catalog()
func _catalog_index(path_or_id: String) -> int:
	return deployment_ops._catalog_index(path_or_id)
func _refresh_scenario_picker() -> void:
	deployment_ops._refresh_scenario_picker()

# Extracted to scripts/strategic/strategic_bridge_ops.gd (Build 146).
func _start_scenario_battle(sc: Dictionary) -> void:
	strategic_bridge_ops._start_scenario_battle(sc)
func _spawn_scenario_reinforcement(wave: Dictionary) -> void:
	strategic_bridge_ops._spawn_scenario_reinforcement(wave)
func _apply_ui_text_scale() -> void:
	strategic_bridge_ops._apply_ui_text_scale()
func _open_main_menu() -> void:
	strategic_bridge_ops._open_main_menu()

# Extracted to scripts/ui/wardroom_campaign_ops.gd (Build 146).
func _xp(s: Dictionary, role: String, amount: int) -> void:
	wardroom_campaign_ops._xp(s, role, amount)
func _refresh_wardroom() -> void:
	wardroom_campaign_ops._refresh_wardroom()
func _campaign_after_battle() -> void:
	wardroom_campaign_ops._campaign_after_battle()

# ---------- crew alert levels and stamina (house rules, requested 2026-12-03) ----------

# Stamina runs 0-100. Per 10 s cycle: action stations drains to empty in 5 game minutes (30 cycles),
# high alert in 10 minutes (60 cycles); at ease recovers from empty in 2.5 minutes (15 cycles).
const ALERT_LEVELS := ["action", "high", "ease"]
const ALERT_NAMES := {"action": "Action stations", "high": "High alert", "ease": "At ease"}
const ALERT_TAGS := {"action": "ACTION", "high": "ALERT", "ease": "EASE"}
const STAMINA_PER_CYCLE := {"action": -100.0 / 30.0, "high": -100.0 / 60.0, "ease": 100.0 / 15.0}
const STAMINA_PER_HIT := 1.5        # each missile or beam hit that does damage tires the crew a little more
const STAMINA_HIT_CAP := 12.0       # most a single impact can take
const STAMINA_TIRED := 25.0         # below this the meter turns amber (a warning; no effect yet)
const SURPRISE_RANGE := 100.0       # hexes: a salvo first seen this close to a ship at ease is a surprise
const ALERT_FUMBLE_STEP := 3        # mistake chance moves 3 points per alert modifier step


func _alert(s: Dictionary) -> String:
	return str(s.get("alert", "high"))


func _stamina(s: Dictionary) -> float:
	return float(s.get("stamina", 100.0))


# +1 at action stations while the crew has stamina left; -1 once action stations or high alert has
# worn them out; 0 otherwise. Applies to crew checks, mistakes, CM lock time, ECM and PD columns.
func _alert_mod(s: Dictionary) -> int:
	# A ship going loud after silent running is only half ready: never better than -1 (Build 65).
	return SilentRunningType.alert_mod(_alert_level_mod(s), s)


func _is_tired(s: Dictionary) -> bool:
	var st := _stamina(s)
	return st > 0.0 and st < 25.0 and _alert(s) != "ease"


func _alert_level_mod(s: Dictionary) -> int:
	var level := _alert(s)
	if level == "ease":
		return 0
	var st := _stamina(s)
	if st <= 0.0:
		return -1
	# Build 99 (Option C): Tired (<25% amber stamina) loses the Action Stations +1 edge before hitting Worn Out.
	if st < 25.0:
		return 0
	return 1 if level == "action" else 0


func _set_alert(s: Dictionary, level: String, why: String = "") -> void:
	if _alert(s) == level:
		return
	s["alert"] = level
	if why != "" and not _is_hostile(s):
		_log("%s: %s%s." % [s["name"], ALERT_NAMES.get(level, level), why])
	_record_event("alert_level", {"ship_id": str(s["id"]), "level": level})


# End of each cycle: drain or recover the meter, and say so when the crew wears out or is rested.
func _update_stamina(s: Dictionary) -> void:
	if not bool(s["alive"]):
		return
	var before := _stamina(s)
	var change := float(STAMINA_PER_CYCLE.get(_alert(s), 0.0))
	if change < 0.0:
		if _has_trait(s, "shaken"):
			change *= 1.25
		change *= OfficerTraitsType.stamina_drain_mult(s)
		var aura_st: Dictionary = _flagship_aura_for(s)
		if bool(aura_st.get("active", false)):
			change *= float(aura_st.get("stamina_drain_mult", 1.0))
	var after := clampf(before + change, 0.0, 100.0)
	s["stamina"] = after
	if after > 0.0 and after <= 20.0 and _alert(s) != "ease":
		if _trigger_command_moment(s, "command_second_wind"):
			after = _stamina(s)
	if _is_hostile(s):
		return
	if before > 0.0 and after <= 0.0:
		_log("[color=orange]%s's crew is worn out after too long at %s: -1 to crew actions until they stand down.[/color]" % [s["name"], str(ALERT_NAMES.get(_alert(s), "")).to_lower()])
	elif before < 100.0 and after >= 100.0 and _alert(s) == "ease":
		_log("%s's crew is fully rested." % s["name"])


func _stamina_hit(s: Dictionary, hits: int) -> void:
	if hits <= 0 or not bool(s["alive"]):
		return
	s["hits_taken"] = int(s.get("hits_taken", 0)) + hits
	var drain := minf(STAMINA_HIT_CAP, STAMINA_PER_HIT * float(hits))
	if _has_trait(s, "iron_crew"):
		drain *= 0.5
	drain *= OfficerTraitsType.stamina_hit_mult(s)
	s["stamina"] = maxf(0.0, _stamina(s) - drain)


# Called once, when the target's side first tracks a salvo. A ship at ease that sees it inside
# SURPRISE_RANGE is caught by surprise: no ECM, point defense or countermissiles of its own against
# that salvo. Either way the crew is called to action stations. Works for both sides.
func _check_surprise(salvo: Dictionary) -> void:
	var target: Dictionary = salvo["target"]
	if _is_blind_point(target):
		return   # Build 81: a blind salvo has no ship to surprise yet
	if not bool(target["alive"]) or _alert(target) != "ease":
		return
	var distance := Vector2(salvo["pos"]).distance_to(Vector2(target["pos"]))
	if distance <= SURPRISE_RANGE:
		salvo["surprise"] = true
		target["surprised"] = true
		if _is_hostile(target):
			_log("[color=#80ff99]Surprise! %s was standing down when your salvo #%d appeared %d hexes out. It can't answer that salvo with its own ECM, point defense or countermissiles.[/color]" % [_shown_name(target), int(salvo["id"]), int(round(distance))])
		else:
			_log("[color=red]Surprise attack! %s was at ease when salvo #%d appeared %d hexes out. Its own ECM, point defense and countermissiles can't answer this salvo.[/color]" % [_shown_name(target), int(salvo["id"]), int(round(distance))])
		_set_alert(target, "action", ": general quarters")
		_auto_wedge_on_surprise(target, Vector2(salvo["pos"]))
	else:
		_set_alert(target, "action", ": salvo #%d detected %d hexes out, crew called to stations" % [int(salvo["id"]), int(round(distance))])


# Build 99 (Option C): roll wedge reflexively toward a surprise threat if the drive is on.
func _auto_wedge_on_surprise(ship: Dictionary, threat_pos: Vector2) -> void:
	if not bool(ship.get("alive", false)) or not StealthType.drive_on(ship, game_time):
		return
	var side := str(DamageResolverType.SIDE_FOR_MOUNT.get(DamageResolverType.facing_mount(ship, threat_pos), ""))
	if side in ["port", "starboard"] and str(ship.get("wedge_target", "")) != side:
		_order_wedge(ship, side)


func _trigger_ship_surprise(victim: Dictionary, spotter: Dictionary, dist: float) -> void:
	victim["surprised"] = true
	victim["surprise_until"] = maxf(float(victim.get("surprise_until", -1.0)), game_time + 10.0)
	if _is_hostile(victim):
		_log("[color=#80ff99]Surprise contact! %s was at ease when %s appeared %d hexes out — caught off-guard for 10 s and rolling wedge![/color]" % [_shown_name(victim), _shown_name(spotter), roundi(dist)])
	else:
		_log("[color=red]Surprise contact! %s was at ease when %s appeared %d hexes out — caught off-guard for 10 s and rolling wedge![/color]" % [victim["name"], _shown_name(spotter), roundi(dist)])
	_set_alert(victim, "action", ": surprise contact — general quarters")
	_auto_wedge_on_surprise(victim, Vector2(spotter["pos"]))


func _caught_by_surprise(ship: Dictionary, salvo: Dictionary) -> bool:
	if float(ship.get("surprise_until", -1.0)) > game_time:
		return true
	return bool(salvo.get("surprise", false)) and salvo.get("target") == ship


func _on_alert_selected(index: int) -> void:
	var level: String = ALERT_LEVELS[index]
	for ship in _posture_ships():
		_set_alert(ship, level, " (stamina %d%%)" % int(round(_stamina(ship))))
	_update_status()
	queue_redraw()


# A thin meter under a friendly ship on the map: cyan rested, amber tired, red worn out.
func _draw_stamina(s: Dictionary, sc: Vector2) -> void:
	if _is_hostile(s) or not bool(s["alive"]):
		return
	var width := 28.0
	# Below the hull, however big it is drawn (Build 69).
	var below := maxf(16.0, _ship_half_length(_ship_tons(s), _ship_scale(last_px)) * 0.5 + 8.0)
	var top_left := sc + Vector2(-width / 2.0, below)
	var fraction := _stamina(s) / 100.0
	draw_rect(Rect2(top_left, Vector2(width, 3.0)), Color(0, 0, 0, 0.55))
	var fill := Color(0.35, 0.9, 1.0) if _stamina(s) >= STAMINA_TIRED else (Color(1.0, 0.7, 0.2) if _stamina(s) > 0.0 else Color(1.0, 0.3, 0.25))
	draw_rect(Rect2(top_left, Vector2(maxf(1.0, width * fraction), 3.0)), fill)
	# A small mark for the level: two ticks for action stations, one for high alert, none at ease.
	var ticks: int = int({"action": 2, "high": 1}.get(_alert(s), 0))
	for i in range(ticks):
		draw_rect(Rect2(top_left + Vector2(width + 3.0 + 4.0 * i, -1.0), Vector2(2.0, 5.0)), fill)


# ---------- ship traits (house rules, requested 2026-12-03) ----------

# Ships earn traits from their running record and lose the bad ones by doing better. A ship
# that is lost or captured is replaced by a new one with a clean record.
const SHIP_TRAITS := {
	"deadeye": {"name": "Deadeye", "scope": "crew", "good": true, "effect": "-1 MQL on its salvos", "how": "%d missile hits scored over its career"},
	"hawkeye": {"name": "Hawkeye", "scope": "crew", "good": true, "effect": "automatic CMs lock on 0.5 s sooner", "how": "%d missiles killed by its ECM, CMs and point defense over its career"},
	"tight_ship": {"name": "Tight ship", "scope": "crew", "good": true, "effect": "-2 to the crew mistake chance", "how": "a battle with no crew mistakes, after at least 2 battles"},
	"iron_crew": {"name": "Iron crew", "scope": "crew", "good": true, "effect": "hits drain half as much stamina", "how": "came through a battle after taking %d or more hits"},
	"handy_engineers": {"name": "Handy engineers", "scope": "crew", "good": true, "effect": "+1 to damage control rolls", "how": "%d repairs over its career"},
	"sloppy": {"name": "Sloppy", "scope": "crew", "good": false, "effect": "+3 to the crew mistake chance", "how": "%d or more crew mistakes in one battle; cleared by a battle with none"},
	"shaken": {"name": "Shaken", "scope": "crew", "good": false, "effect": "stamina drains 25% faster on alert", "how": "caught at ease by a surprise attack; cleared by a win without being surprised"},
	"jinxed": {"name": "Jinxed", "scope": "ship", "good": false, "effect": "-1 to damage control rolls", "how": "ended a battle with systems needing a drydock (not earned while repairs are free); cleared by a battle with none"},
	"nimble_hull": {"name": "Nimble hull", "scope": "ship", "good": true, "effect": "-10% wedge roll time", "how": "well-balanced impeller nodes (earned after 3 battles survived)"},
	"hard_luck_mag": {"name": "Hard-luck mag", "scope": "ship", "good": false, "effect": "+1 extra missile lost on magazine hits", "how": "fragile feed chutes (cleared after a battle with zero magazine hits)"},
}
const TRAIT_DEADEYE_HITS := 40
const TRAIT_HAWKEYE_KILLS := 60
const TRAIT_IRON_HITS := 25
const TRAIT_HANDY_REPAIRS := 6
const TRAIT_SLOPPY_MISTAKES := 3


func _has_trait(s: Dictionary, trait_id: String) -> bool:
	return Array(s.get("traits", [])).has(trait_id)


func _trait_name(trait_id: String) -> String:
	return str(SHIP_TRAITS.get(trait_id, {}).get("name", trait_id))


func _trait_how(trait_id: String) -> String:
	var how := str(SHIP_TRAITS[trait_id]["how"])
	match trait_id:
		"deadeye":
			return how % TRAIT_DEADEYE_HITS
		"hawkeye":
			return how % TRAIT_HAWKEYE_KILLS
		"iron_crew":
			return how % TRAIT_IRON_HITS
		"handy_engineers":
			return how % TRAIT_HANDY_REPAIRS
		"sloppy":
			return how % TRAIT_SLOPPY_MISTAKES
	return how


func _trait_mistake_mod(s: Dictionary) -> int:
	return (3 if _has_trait(s, "sloppy") else 0) - (2 if _has_trait(s, "tight_ship") else 0)


func _trait_repair_mod(s: Dictionary) -> int:
	return (1 if _has_trait(s, "handy_engineers") else 0) - (1 if _has_trait(s, "jinxed") else 0)


# Coloured trait list for the log and wardroom: green good, orange bad.
func _traits_text(traits: Array) -> String:
	if traits.is_empty():
		return "[color=gray]no traits yet[/color]"
	var parts := PackedStringArray()
	for trait_id in traits:
		if not SHIP_TRAITS.has(str(trait_id)):
			continue
		var t: Dictionary = SHIP_TRAITS[str(trait_id)]
		parts.append("[color=%s]%s[/color] [color=gray](%s)[/color]" % ["#80ff99" if bool(t["good"]) else "#ffaa55", str(t["name"]), str(t["effect"])])
	return ",  ".join(parts)


# After a battle: add this battle to the ship's career record, then gain and lose traits.
# Returns log lines describing the changes.
func _update_ship_traits(s: Dictionary, record: Dictionary) -> PackedStringArray:
	var earned: Dictionary = s.get("battle_xp", {})
	var stats: Dictionary = record.get("stats", {})
	stats["hits"] = int(stats.get("hits", 0)) + int(earned.get("TAC", 0))
	stats["kills"] = int(stats.get("kills", 0)) + int(earned.get("ATO", 0)) + int(earned.get("EWO", 0))
	stats["repairs"] = int(stats.get("repairs", 0)) + floori(float(earned.get("ENG", 0)) / 2.0)
	record["stats"] = stats
	var mistakes := 0
	for role in s.get("fumbles", {}):
		mistakes += int(s["fumbles"][role])
	var hits_taken := int(s.get("hits_taken", 0))
	var surprised := bool(s.get("surprised", false))
	var won := not _any_alive(hostiles)
	var needs_drydock := not Dictionary(record.get("drydock", {})).is_empty()
	var traits: Array = record.get("traits", [])
	var gained := PackedStringArray()
	var lost := PackedStringArray()
	var wants := {
		"deadeye": int(stats["hits"]) >= TRAIT_DEADEYE_HITS,
		"hawkeye": int(stats["kills"]) >= TRAIT_HAWKEYE_KILLS,
		"handy_engineers": int(stats["repairs"]) >= TRAIT_HANDY_REPAIRS,
		"iron_crew": hits_taken >= TRAIT_IRON_HITS,
		"tight_ship": mistakes == 0 and int(record.get("battles", 0)) >= 2 and not traits.has("sloppy"),
		"sloppy": mistakes >= TRAIT_SLOPPY_MISTAKES,
		"shaken": surprised,
		"jinxed": needs_drydock,
		"nimble_hull": int(record.get("battles", 0)) >= 3 and not traits.has("jinxed"),
	}
	for trait_id in wants:
		if bool(wants[trait_id]) and not traits.has(trait_id):
			traits.append(trait_id)
			gained.append(trait_id)
	# Bad traits clear with a better showing; a sloppy battle also costs Tight ship.
	if traits.has("sloppy") and mistakes == 0 and not gained.has("sloppy"):
		traits.erase("sloppy")
		lost.append("sloppy")
	elif traits.has("tight_ship") and mistakes >= TRAIT_SLOPPY_MISTAKES:
		traits.erase("tight_ship")
		lost.append("tight_ship")
	if traits.has("shaken") and won and not surprised and not gained.has("shaken"):
		traits.erase("shaken")
		lost.append("shaken")
	if traits.has("jinxed") and not needs_drydock:
		traits.erase("jinxed")
		lost.append("jinxed")
	record["traits"] = traits
	var lines := PackedStringArray()
	for trait_id in gained:
		var good := bool(SHIP_TRAITS[trait_id]["good"])
		lines.append("[color=%s]%s earns a reputation: %s[/color] (%s; %s)." % ["#80ff99" if good else "#ffaa55", s["name"], _trait_name(trait_id), str(SHIP_TRAITS[trait_id]["effect"]), _trait_how(trait_id)])
	for trait_id in lost:
		lines.append("%s is no longer %s." % [s["name"], _trait_name(trait_id).to_lower()])
	return lines


# ---------- officer and crew grades (D1.1) ----------

const GRADE_ROLES := ["TAC", "EWO", "ATO", "HELM", "ENG", "CREW"]
const GRADE_NAMES := {"POOR": "Poor", "AVG": "Average", "VETERAN": "Veteran", "ELITE": "Elite"}


func _grade(s: Dictionary, role: String) -> String:
	return str(s.get("grades", {}).get(role, "AVG"))


# D1.12: roll 2d10- once per role. 0 on odd dice = Poor, 8 = Veteran, 9 = Elite, else Average.
func _roll_one_grade() -> String:
	var a := damage_rng.randi_range(0, 9)
	var b := damage_rng.randi_range(0, 9)
	var r := absi(a - b)
	if r == 0 and a % 2 == 1:
		return "POOR"
	if r == 8:
		return "VETERAN"
	if r == 9:
		return "ELITE"
	return "AVG"


func _roll_grades(s: Dictionary, preset: Dictionary = {}) -> void:
	var grades := {}
	for role in GRADE_ROLES:
		grades[role] = str(preset[role]) if preset.has(role) else _roll_one_grade()
	s["grades"] = grades
	s["crew_grade"] = str(grades["CREW"])
	# Engineering officer (D1.145). HOUSE 2D stand-ins for the displacement rounding: Poor -10%
	# acceleration, Veteran +5%. Elite: +1 thrust rating, as in the book.
	match str(grades["ENG"]):
		"POOR":
			s["max_accel"] = float(s["max_accel"]) * 0.9
		"VETERAN":
			s["max_accel"] = float(s["max_accel"]) * 1.05
		"ELITE":
			s["max_accel"] = float(s["max_accel"]) + 0.05
			s["max_speed"] = float(s["max_speed"]) + 0.5


func _grade_summary(s: Dictionary, only_notable: bool) -> String:
	var parts := PackedStringArray()
	for role in GRADE_ROLES:
		var g := _grade(s, role)
		if only_notable and g == "AVG":
			continue
		parts.append("%s %s" % [role, GRADE_NAMES.get(g, g)])
	if parts.is_empty():
		return "all Average"
	return ", ".join(parts)


# Point cost adjusted for grades (D1.112), from the ship data's cost_by_grade table.
func _adjusted_cost(s: Dictionary) -> float:
	var cost := float(s["data"].get("point_value", 0))
	var table: Dictionary = s["data"].get("officers_and_crew", {}).get("cost_by_grade_P_A_V_E", {})
	for role in GRADE_ROLES:
		var row: Array = table.get(role, [])
		var index: int = ["POOR", "AVG", "VETERAN", "ELITE"].find(_grade(s, role))
		if index >= 0 and index < row.size():
			cost += float(row[index])
	return cost


# ---------- command damage, disabled ships and surrender ----------

# Bridge track (C6.441). Plain boxes are 0; circled boxes hold their crew-check penalty (C6.4411).
# Returns gone (no bridge left), impaired (only circles left) and the current penalty.
func _bridge_state(s: Dictionary) -> Dictionary:
	var internals_data: Dictionary = s["data"].get("internals", {})
	var track: Array = internals_data.get("bridge", s["data"].get("command", {}).get("bridge", [0]))
	var hits := int(DamageResolverType.ensure_state(s).hit_count("brg"))
	if track.is_empty() or hits >= track.size():
		return {"gone": true, "impaired": true, "penalty": 0, "hits": hits, "boxes": track.size()}
	var value := int(track[hits])
	return {"gone": false, "impaired": value != 0, "penalty": value, "hits": hits, "boxes": track.size()}


# The crew quality number (D1.1). Crews are Average until grades are in the data: AVG passes on <=5.
func _crew_number(s: Dictionary) -> int:
	var grade := str(s.get("crew_grade", "AVG"))
	var text := str(s["data"].get("officers_and_crew", {}).get("game_effect", {}).get("CREW_check", {}).get(grade, "<=5"))
	var digits := text.replace("<=", "").strip_edges()
	return int(digits) if digits.is_valid_int() else 5


# A crew quality check: roll d10, pass on crew number + penalty or less. Logged with the result.
func _crew_check(s: Dictionary, penalty: int, what: String) -> bool:
	var need := _crew_number(s) + penalty + _alert_mod(s)
	var roll := damage_rng.randi_range(1, 10)
	var passed := roll <= need
	if passed:
		wardroom_campaign_ops._xp(s, "CREW", 1)
	_record_event("crew_check", {"ship_id": str(s["id"]), "what": what, "roll": roll, "need": need, "passed": passed})
	_log("%s bridge is down to its circled boxes: crew check to %s, rolled %d (needs %d or less), %s." % [
		s["name"], what, roll, need, "passed" if passed else "[color=orange]failed, the order doesn't happen[/color]"])
	return passed


# Whether a ship can carry out a helm, thrust or missile order right now (C6.441).
# Defensive systems (ECM, decoys, CMs, PD) never need this check.
func _command_ok(s: Dictionary, what: String) -> bool:
	var bridge := _bridge_state(s)
	if bool(bridge["gone"]):
		_log("%s has no bridge left; it cannot %s." % [_shown_name(s), what])
		return false
	if bool(bridge["impaired"]):
		return _crew_check(s, int(bridge["penalty"]), what)
	return true


# HOUSE: a ship is disabled when its bridge is gone or either impeller track is destroyed.
# It drifts, cannot launch missiles, and keeps its defenses and beams.
func _disabled_reason(s: Dictionary) -> String:
	if bool(_bridge_state(s)["gone"]):
		return "bridge destroyed"
	if _remaining_impeller_fraction(s) <= 0.0:
		return "impeller drive destroyed"
	# Build 76: boarders who hold half the ship have taken the bridge.
	if s.has("boarding") and float(s["boarding"].get("control", 0.0)) >= 50.0:
		return "boarders hold the bridge"
	return ""


# Start of each cycle: impaired ships check before turning or thrusting; disabled ships drift.
func _command_checks() -> void:
	for s in fleet:
		if not bool(s["alive"]):
			continue
		var disabled := _disabled_reason(s)
		if disabled != "":
			s["plan_facing"] = float(s["facing"])
			s["coast"] = true
			_log("[color=orange]%s is disabled (%s) and drifts this cycle.[/color]" % [_shown_name(s), disabled])
			continue
		if not bool(_bridge_state(s)["impaired"]):
			continue
		if absf(wrapf(float(s["plan_facing"]) - float(s["facing"]), -PI, PI)) > deg_to_rad(1.0):
			if not _command_ok(s, "turn"):
				s["plan_facing"] = float(s["facing"])
		if not bool(s.get("coast", false)) and float(s["plan_thrust"]) > 0.0:
			if not _command_ok(s, "apply thrust"):
				if float(s.get("plan_thrust", 0.0)) > 0.01:
					s["pre_coast_thrust"] = float(s["plan_thrust"])
				s["coast"] = true
				_log("[color=orange]%s failed bridge crew check to apply thrust — coasting this cycle (move throttle next cycle to resume).[/color]" % _shown_name(s))


# Victory points for one ship (D2.223-224): full cost if destroyed; if it struck its colors, the
# cost less 0.2 per officer and 0.01 per enlisted rating or Marine. Damage fractions not yet counted.
func _ship_victory_points(s: Dictionary) -> float:
	var cost := _adjusted_cost(s)
	if bool(s.get("withdrawn", false)):
		# Build 86 (owner): a ship that withdrew scores the other side a quarter of its points, half if it left disabled.
		return cost * (0.5 if bool(s.get("withdrawn_disabled", false)) else 0.25)
	if bool(s.get("struck", false)):
		var crew: Dictionary = s["data"].get("crew", {})
		var officers := float(crew.get("officers", 0))
		var others := float(crew.get("enlisted", 0)) + float(crew.get("marines", 0))
		return maxf(0.0, cost - officers / 5.0 - others / 100.0)
	if not bool(s["alive"]):
		return cost
	return 0.0


# ---------- the flagship strikes (Build 79, owner 2026-12-05: both sides) ----------
# When a side's flagship strikes, it orders the rest of its fleet to strike too. The order goes out
# at light speed (an orange "STRIKE" pulse to each ship). On arrival each ship obeys, unless its
# captain is rash: a Hard-liner or a Glory-seeker fights on. Everyone else (Honourable too) obeys.

var fleet_strike_orders: Array = []
var ai_fleet_alerted := false
var ai_start_formation := ""        # Build 92: randomized enemy starting formation for this battle   # Build 79: the enemy commander has heard one of your pings


func _pivot_fraction(s: Dictionary) -> float:
	var track: Array = s["data"].get("movement", {}).get("pivot", {}).get("track", [1])
	if track.is_empty():
		return 1.0
	var damage_state = DamageResolverType.ensure_state(s)
	var index := mini(int(damage_state.pivot_hits()), track.size() - 1)
	var base := clampf(float(track[index]) / float(maxi(1, int(track[0]))), 0.1, 1.0)
	# HOUSE (2D stand-in for D1.144 pivot windows): a Poor helm turns 15% slower, an Elite one 15% faster.
	return base * float({"POOR": 0.85, "ELITE": 1.15}.get(_grade(s, "HELM"), 1.0))


func _pivot_rating(s: Dictionary) -> int:
	var d: Dictionary = s.get("data", {}) as Dictionary
	var track: Array = d.get("movement", {}).get("pivot", {}).get("track", [])
	if track.is_empty():
		return 4
	var damage_state = DamageResolverType.ensure_state(s)
	var index := mini(int(damage_state.pivot_hits()), track.size() - 1)
	return maxi(1, int(track[index]))


func _pivot_rate_rad(s: Dictionary, include_overthrust: bool = true) -> float:
	var d: Dictionary = s.get("data", {}) as Dictionary
	var cls: String = str(d.get("class", d.get("hull_class", "")))
	var hboxes: int = int(s.get("hull_max", d.get("hull_boxes", 180)))
	var helm_g: String = str(_grade(s, "HELM"))
	var tired: bool = _is_tired(s) if s.has("stamina") else false
	var ot_turn: float = 1.0
	if include_overthrust and _drive_factor(s) >= 0.99:
		ot_turn = EngineeringOpsType.overthrust_turn_factor(s, str(_grade(s, "ENG")))
	var grav_turn: float = 1.0
	if terrain_ops != null and s.has("pos"):
		var gw_t: Dictionary = terrain_ops.gravity_well_at(Vector2(s["pos"]))
		if bool(gw_t.get("active", false)):
			grav_turn = 1.0 + float(terrain_ops.GRAV_WELL_SHIP_BOOST)
	var helm_oc_turn: float = EngineeringOpsType.helm_overclock_turn_mult(s, game_time)
	return ShipMotionType.pivot_rate_rad(_pivot_rating(s), cls, hboxes, helm_g, tired, ot_turn * grav_turn * helm_oc_turn)


func _step_ship(s: Dictionary, dt: float) -> void:
	# Build 411 (Packet 12): Clear hyper-arrival Translation Shock after 10 s.
	var shock_until: float = float(s.get("translation_shock_until", -1.0))
	if shock_until > 0.0 and game_time >= shock_until:
		s["translation_shock_until"] = -1.0
		s["sidewalls_down"] = false
		_log("[color=#80f0ff]%s Translation Shock cleared — sidewalls and sensors nominal.[/color]" % _shown_name(s))
	# Build 343: Hull yaw/pivot is vacuum rotational inertia (independent of linear speed),
	# while linear velocity still carries Newtonian momentum via ShipMotion.next_velocity().
	var quiet_factor := _drive_factor(s)
	var eng_g := _grade(s, "ENG")
	var ot_factor := EngineeringOpsType.overthrust_factor(s, eng_g) if quiet_factor >= 0.99 else 1.0
	var gw: Dictionary = terrain_ops.gravity_well_at(Vector2(s["pos"])) if terrain_ops != null else {"active": false}
	var in_grav_well: bool = bool(gw.get("active", false))
	var turn_rate: float = _pivot_rate_rad(s, true)
	var diff: float = wrapf(s["plan_facing"] - s["facing"], -PI, PI)
	var step_turn: float = turn_rate * dt
	# Build 89 + Build 411: Dark ships hold heading unless riding a moon gravity-assist slingshot.
	if not StealthType.drive_on(s, game_time):
		step_turn = (turn_rate * 0.65 * dt) if in_grav_well else 0.0
	s["facing"] = wrapf(s["facing"] + clampf(diff, -step_turn, step_turn), -PI, PI)
	# Build 413 (Packet 14): Sync ENG Power Shunt sidewall shift & drive accel multiplier.
	s["eng_shunt_sw_shift"] = EngineeringOpsType.eng_shunt_sidewall_shift(s, game_time)
	var shunt_accel: float = EngineeringOpsType.eng_shunt_accel_mult(s, game_time)
	# Throttle sets a target speed (plan_thrust x max_speed) along the facing. Acceleration limits how fast it is reached.
	# Silent running (and going loud) holds the drive to a share of top speed and acceleration.
	var drive_fraction := _remaining_impeller_fraction(s) * quiet_factor * ot_factor * shunt_accel
	var target_speed: float = minf(float(s["plan_thrust"]), quiet_factor) * float(s["max_speed"]) * ot_factor * shunt_accel
	if not bool(s.get("coast", false)) and quiet_factor > 0.0:
		s["vel"] = ShipMotionType.next_velocity(s["vel"], float(s["facing"]), target_speed, float(s["max_accel"]) * drive_fraction * dt)
	# Build 411 (Packet 12): Moon Gravity-Assist Slingshot (+35% free Δv & turn with zero impeller spike, works Silent/Dark).
	if in_grav_well:
		var gv: Vector2 = Vector2(s["vel"])
		var boost_dir: Vector2 = Vector2.RIGHT.rotated(float(s["facing"]))
		if gv.length() > 0.15:
			var tang: Vector2 = Vector2(gw.get("tangent_cw", boost_dir))
			if tang.dot(gv) < 0.0:
				tang = -tang
			boost_dir = (boost_dir * 0.55 + tang * 0.45).normalized()
		var free_dv: float = maxf(0.18, float(s["max_accel"]) * float(terrain_ops.GRAV_WELL_SHIP_BOOST)) * dt
		gv += boost_dir * free_dv
		var max_sling: float = float(s["max_speed"]) * (1.0 + float(terrain_ops.GRAV_WELL_SHIP_BOOST))
		if gv.length() > max_sling:
			gv = gv.normalized() * max_sling
		s["vel"] = gv
		if game_time - float(s.get("last_grav_assist_log", -99.0)) >= 14.0:
			s["last_grav_assist_log"] = game_time
			_log("[color=#80f0ff]GRAVITY ASSIST: %s slingshots around %s (+35%% free Δv & turn, zero impeller spike).[/color]" % [_shown_name(s), str(gw.get("name", "moon"))])
	s["pos"] += s["vel"] * dt
	# Build 411 (Packet 12): Hard-cover safety push so zero ships ever clip through solid moons/rocks.
	if terrain_ops != null and not terrain_ops.get_occluders().is_empty():
		var cur_p: Vector2 = Vector2(s["pos"])
		for occ in terrain_ops.get_occluders():
			var oc: Vector2 = Vector2(occ["pos"])
			var min_r: float = float(occ["radius"]) + 0.65
			var delta_o: Vector2 = cur_p - oc
			var dist_o: float = delta_o.length()
			if dist_o < min_r:
				var nrm: Vector2 = delta_o / dist_o if dist_o > 0.001 else Vector2.RIGHT
				cur_p = oc + nrm * min_r
				s["pos"] = cur_p
				var sv: Vector2 = Vector2(s["vel"])
				var vn: float = sv.dot(nrm)
				if vn < 0.0:
					s["vel"] = sv - nrm * vn
	# Build 411 (Packet 12): Terrain Ambush (-2 MQL for 10s when unmasking from behind a solid LOS occluder).
	if terrain_ops != null and not terrain_ops.get_occluders().is_empty():
		var foe_a: Dictionary = _nearest_enemy(s)
		if not foe_a.is_empty():
			var occ_now: bool = bool(terrain_ops.is_los_blocked(Vector2(s["pos"]), Vector2(foe_a["pos"]))) or (scenario_rt != null and bool(scenario_rt.is_terrain_los_blocked(Vector2(s["pos"]), Vector2(foe_a["pos"]))))
			if bool(s.get("was_terrain_occluded", false)) and not occ_now:
				s["terrain_ambush_until"] = game_time + 10.0
				if game_time - float(s.get("last_ambush_log", -99.0)) >= 12.0:
					s["last_ambush_log"] = game_time
					_log("[color=#ffd27a]TERRAIN AMBUSH: %s unmasks from hard cover (-2 MQL on next salvo for 10 s)![/color]" % _shown_name(s))
			s["was_terrain_occluded"] = occ_now
	_step_wedge(s, dt)


# HOUSE (2D adaptation of the rolling wedge, C5.122/C5.141/C6.111): a ship can roll so its wedge
# covers one broadside. The roll takes WEDGE_ROLL_BASE / roll rating seconds and leaves the ship
# uncovered while it turns over. While covered, that broadside cannot fire.
func _roll_rating(s: Dictionary) -> int:
	var track: Array = s["data"].get("movement", {}).get("roll", {}).get("track", [])
	var lost := int(DamageResolverType.ensure_state(s).roll_hits())
	if track.is_empty() or lost >= track.size():
		return 0
	# Helm (D1.144): Poor -1 (never below 1 while the track lasts), Veteran and Elite +1.
	var rating := int(track[lost])
	match _grade(s, "HELM"):
		"POOR":
			rating = maxi(1, rating - 1)
		"VETERAN", "ELITE":
			rating += 1
	return rating


func _order_wedge(s: Dictionary, side: String) -> void:
	if str(s.get("wedge_target", "")) == side:
		return
	if not StealthType.drive_on(s, game_time):
		_log("[color=#9fb4c8]%s has its wedge down (stealth); it can't roll until its drive is lit.[/color]" % _shown_name(s))
		return
	var rating := _roll_rating(s)
	if rating <= 0:
		_log("%s cannot roll: the roll track is destroyed." % _shown_name(s))
		return
	s["wedge_target"] = side
	s["wedge_side"] = ""
	s["wedge_roll_left"] = WEDGE_ROLL_BASE / float(rating) * float(HELM_ROLL_TIME.get(_grade(s, "HELM"), 1.0)) * OfficerTraitsType.helm_roll_mult(s) * EngineeringOpsType.helm_overclock_roll_mult(s, game_time) * (1.15 if _is_tired(s) else 1.0)
	wardroom_campaign_ops._xp(s, "HELM", 1)
	var where := "level (both sidewalls up)" if side == "" else "over its %s broadside" % side
	var helm := _grade(s, "HELM")
	var helm_note := "" if helm == "AVG" else " (%s helm)" % GRADE_NAMES.get(helm, helm)
	_log("%s rolls to put its wedge %s; %.1f s%s." % [_shown_name(s), where, float(s["wedge_roll_left"]), helm_note])
	if tactical_audio != null:
		tactical_audio.play("wedge_roll", Vector2(s["pos"]), 0.90, 0.0, float(_ship_tons(s)))
	_record_event("wedge_order", {"ship_id": str(s["id"]), "side": side})


func _step_wedge(s: Dictionary, dt: float) -> void:
	if float(s.get("wedge_roll_left", 0.0)) <= 0.0:
		return
	s["wedge_roll_left"] = float(s["wedge_roll_left"]) - dt
	if float(s["wedge_roll_left"]) <= 0.0:
		s["wedge_roll_left"] = 0.0
		s["wedge_side"] = str(s.get("wedge_target", ""))
		if s["wedge_side"] != "":
			_log("%s has its wedge over the %s broadside." % [_shown_name(s), s["wedge_side"]])


# Build 96: set auto-defense wedge posture on the selected ship or group.
func _set_auto_wedge(posture: String) -> void:
	var ships := _posture_ships()
	for ship in ships:
		ship["auto_wedge"] = posture
	_log("[color=#9fd8ff]%s auto-wedge set to %s.[/color]" % [_ship_names(ships), posture.capitalize()])
	_update_status()


# Build 96: set standing order ("none", "engage", "screen", "standoff") on the selected ship or group.
func _selected_missile_type() -> String:
	if missile_type_option != null and missile_type_option.selected >= 0 and missile_type_option.selected < MissileTypesType.ORDER.size():
		return str(MissileTypesType.ORDER[missile_type_option.selected])
	return "probe" if (probe_check != null and probe_check.button_pressed) else "standard"


func _toggle_overthrust() -> void:
	var ships := _posture_ships()
	if ships.is_empty():
		return
	var on := not bool(ships[0].get("overthrust", false))
	for ship in ships:
		ship["overthrust"] = on
	var lead_eng: String = str(_grade(ships[0], "ENG"))
	var lead_streak: int = maxi(0, int(ships[0].get("overthrust_streak", 0)))
	_log("[color=#ffd27a]%s: Emergency Overthrust %s (+%d%% drive, +%d%% turn, %d%% burnout risk at cycle end).[/color]" % [
		_ship_names(ships), "ENGAGED" if on else "cancelled",
		roundi((EngineeringOpsType.overthrust_factor(ships[0], lead_eng) - 1.0) * 100.0) if on else 0,
		roundi((EngineeringOpsType.overthrust_turn_factor(ships[0], lead_eng) - 1.0) * 100.0) if on else 0,
		EngineeringOpsType.overthrust_burnout_chance(lead_eng, lead_streak)])
	_update_status()
	queue_redraw()


func _toggle_drive_priority() -> void:
	var ships := _posture_ships()
	if ships.is_empty():
		return
	var on := not bool(ships[0].get("eng_priority_drive", false))
	for ship in ships:
		ship["eng_priority_drive"] = on
		ship["dc_priority"] = "drive" if on else "balanced"
	_log("[color=#9fd8ff]%s: Priority Impeller Repair %s (+2 drive DC rolls, -1 other systems).[/color]" % [_ship_names(ships), "ON" if on else "OFF"])
	_update_status()
	queue_redraw()


func _set_standing_order(order_kind: String) -> void:
	var ships := _posture_ships()
	for ship in ships:
		ship["standing_order"] = order_kind
		if order_kind == "screen":
			ship["escort_partner"] = true
			ship["cm_cover"] = true
			if str(ship.get("auto_wedge", "manual")) == "manual":
				ship["auto_wedge"] = "balanced"
		else:
			ship.erase("consort_id")
			ship["wedge_interpose"] = false
			ship["interpose_target_id"] = ""
			if order_kind != "none" and str(ship.get("auto_wedge", "manual")) == "manual":
				ship["auto_wedge"] = str(ship.get("standing_posture", "balanced"))
	var label := str({"none": "Manual", "engage": "Engage target", "screen": "Screen flagship", "standoff": "Stand off"}.get(order_kind, order_kind))
	_log("[color=#9fd8ff]%s standing order: %s.[/color]" % [_ship_names(ships), label])
	_update_status()


# Build 412 (Packet 13): Raid & Extract Victory helper for convoy/station/raider encounters.
func _is_raid_extract_victory(all_withdrew: bool, ours_vp: float, theirs_vp: float) -> bool:
	if not all_withdrew:
		return false
	var enc_k: String = str((active_strategic_encounter as Dictionary).get("encounter_kind", "")) if not (active_strategic_encounter as Dictionary).is_empty() else ""
	var fort_hit := false
	if scenario_rt != null and not scenario_rt.fort_battle_outcomes().is_empty():
		fort_hit = true
	var raid_kind: bool = (enc_k in ["convoy_ambush", "pirate_base", "skirmish"]) or fort_hit
	if not raid_kind:
		return false
	return ours_vp > theirs_vp and ours_vp >= 1.0


# Build 329 + Build 412 (Packet 13): Targeted Subsystem Aim ("", "drive", "weapons", or "sensors")
func _set_aim_mode(mode: String) -> void:
	var norm: String = mode if mode in ["drive", "weapons", "sensors"] else ""
	var ships: Array = _posture_ships()
	if ships.is_empty():
		return
	for ship_item in ships:
		(ship_item as Dictionary)["aim_mode"] = norm
	var desc_m: String = "Standard center-mass"
	if norm == "drive":
		desc_m = "Drives / Impellers (AIM: DRV — +1 MQL / -1 beam depth)"
	elif norm == "weapons":
		desc_m = "Weapons / Broadside (AIM: WPN — +1 MQL / -1 beam depth)"
	elif norm == "sensors":
		desc_m = "Bridge / Sensors / FC (AIM: SEN — +1 MQL / -1 beam depth)"
	_log("[color=#ffd27a]%s fire-control aim: %s.[/color]" % [_ship_names(ships), desc_m])
	_update_status()
	queue_redraw()


# Build 329: Bow Wall aspect hardening (-2 fwd pen, blocks forward chase mount)
func _toggle_bow_wall() -> void:
	var ships: Array = _posture_ships()
	if ships.is_empty():
		return
	var target_on: bool = not bool((ships[0] as Dictionary).get("bow_wall", false))
	var changed: Array = []
	for ship_item in ships:
		var sd: Dictionary = ship_item
		if not bool(sd.get("bow_wall_capable", false)):
			continue
		sd["bow_wall"] = target_on
		changed.append(sd)
	if changed.is_empty():
		_log("[color=#f59e0b]Bow Wall requires Defenses Lv 1 or an Era II+ hull.[/color]")
		return
	_log("[color=#74e5d5]%s: Bow Wall %s (-2 forward pen, forward chase %s).[/color]" % [
		_ship_names(changed), "RAISED" if target_on else "LOWERED", "BLOCKED" if target_on else "OPEN"])
	_update_status()
	queue_redraw()


# Build 329: Stern Wall aspect hardening (-2 aft pen, blocks aft chase mount)
func _toggle_stern_wall() -> void:
	var ships: Array = _posture_ships()
	if ships.is_empty():
		return
	var target_on: bool = not bool((ships[0] as Dictionary).get("stern_wall", false))
	var changed: Array = []
	for ship_item in ships:
		var sd: Dictionary = ship_item
		if not bool(sd.get("bow_wall_capable", false)):
			continue
		sd["stern_wall"] = target_on
		changed.append(sd)
	if changed.is_empty():
		_log("[color=#f59e0b]Stern Wall requires Defenses Lv 1 or an Era II+ hull.[/color]")
		return
	_log("[color=#74e5d5]%s: Stern Wall %s (-2 aft pen, aft chase %s).[/color]" % [
		_ship_names(changed), "RAISED" if target_on else "LOWERED", "BLOCKED" if target_on else "OPEN"])
	_update_status()
	queue_redraw()


# Build 329: Wedge Interposition — screening escort rolls wedge to shield consort
func _toggle_wedge_interpose() -> void:
	var ships: Array = _posture_ships()
	if ships.is_empty():
		return
	var target_on: bool = not bool((ships[0] as Dictionary).get("wedge_interpose", false))
	for ship_item in ships:
		var sd: Dictionary = ship_item
		if target_on:
			if str(sd.get("standing_order", "none")) != "screen":
				sd["standing_order"] = "screen"
				sd["escort_partner"] = true
				sd["cm_cover"] = true
			var ward: Dictionary = _escort_partner(sd)
			sd["wedge_interpose"] = true
			sd["interpose_target_id"] = str(ward.get("id", ""))
		else:
			sd["wedge_interpose"] = false
			sd["interpose_target_id"] = ""
	_log("[color=#66f2ff]%s: Wedge Interposition %s.[/color]" % [_ship_names(ships), "ENABLED (shields screened consort)" if target_on else "OFF"])
	_update_status()
	queue_redraw()


# Build 329 / Build 394: Find an alive powered ally actively interposing its rolled wedge within 6 hx
# and geometrically inside a +/-35 deg cone between target and incoming threat bearing.
func _find_wedge_interposer(target: Dictionary, from_point: Vector2) -> Dictionary:
	if target.is_empty():
		return {}
	var tid: String = str(target.get("id", ""))
	var t_pos: Vector2 = Vector2(target.get("pos", Vector2.ZERO))
	var has_threat_dir: bool = from_point.is_finite() and (from_point - t_pos).length_squared() > 0.01
	var to_threat: Vector2 = (from_point - t_pos) if has_threat_dir else Vector2.ZERO
	var max_cone: float = deg_to_rad(35.0)
	var allies: Array = hostiles if _is_hostile(target) else friendlies
	for ally_raw in allies:
		var ally: Dictionary = ally_raw
		if str(ally.get("id", "")) == tid:
			continue
		if not bool(ally.get("alive", false)) or bool(ally.get("struck", false)) or StealthType.active(ally):
			continue
		if not bool(ally.get("wedge_interpose", false)):
			continue
		if str(ally.get("wedge_side", "")) == "" or float(ally.get("wedge_roll_left", 0.0)) > 0.0:
			continue
		var a_pos: Vector2 = Vector2(ally.get("pos", Vector2.ZERO))
		if a_pos.distance_to(t_pos) > 6.0:
			continue
		if has_threat_dir:
			var to_ally: Vector2 = a_pos - t_pos
			if to_ally.length_squared() <= 0.01 or absf(to_threat.angle_to(to_ally)) > max_cone:
				continue
		var ip_id: String = str(ally.get("interpose_target_id", ""))
		if ip_id == tid or str(_escort_partner(ally).get("id", "")) == tid:
			return ally
	return {}


# Build 277: Assign selected friendly escort(s) to screen a specific consort (or auto-flagship when consort_id == "").
func _assign_consort_screen(consort_id: String) -> void:
	var ships := _posture_ships()
	var assigned: Array = []
	for ship_item in ships:
		var ship: Dictionary = ship_item
		if consort_id != "" and str(ship.get("id", "")) == consort_id:
			continue
		ship["standing_order"] = "screen"
		ship["escort_partner"] = true
		ship["cm_cover"] = true
		if consort_id != "":
			ship["consort_id"] = consort_id
		else:
			ship.erase("consort_id")
		if str(ship.get("auto_wedge", "manual")) == "manual":
			ship["auto_wedge"] = "balanced"
		assigned.append(ship)
	if assigned.is_empty():
		return
	var consort_d: Dictionary = _ship(consort_id) if consort_id != "" else {}
	var consort_name: String = str(consort_d.get("name", "Flagship")) if not consort_d.is_empty() else "Flagship"
	_log("[color=#74f0d0]%s assigned to screen %s (2.4 hx threat-aspect station, PD overlap & auto 6 hx EW Jamming Umbrella).[/color]" % [_ship_names(assigned), consort_name])
	_update_status()
	queue_redraw()


# Build 280: Dispatch a coordinated SITS Flagship Signal across the selected group or entire friendly fleet.
func _issue_flagship_signal(signal_id: String) -> void:
	if FlagshipSignalsType.execute_signal(self, signal_id):
		if tactical_audio != null:
			tactical_audio.play("flag_signal", null, 1.0)
		_update_status()
		queue_redraw()


# Build 96: unified auto-defense wedge roll logic shared by AI ships and player ships with an auto-wedge posture.
func _auto_wedge_ship(ship: Dictionary, posture: String) -> void:
	if ship.is_empty() or not bool(ship.get("alive", false)) or float(ship.get("wedge_roll_left", 0.0)) > 0.0 or StealthType.active(ship):
		return
	var spec := DefenseResolverType.wedge_thresholds(posture)
	if not bool(spec.get("enabled", false)):
		return
	var max_r := float(spec["range"])
	var min_n := int(spec["min_salvo"])
	var ship_hostile := _is_hostile(ship)
	var sid: String = str(ship.get("id", ""))
	var ship_pos: Vector2 = Vector2(ship["pos"])
	var use_cache := tick_caches_valid
	var inbound: Array = (tick_salvos_by_target.get(sid, []) as Array) if use_cache else missiles
	var threat_side := ""
	var nearest := max_r
	var any_in_range := false
	for m in inbound:
		if not use_cache:
			if m["dead"] or bool(m.get("lost", false)) or (_is_hostile_salvo(m) == ship_hostile):
				continue
			if not ship_hostile and not _detected(m):
				continue
			if str((m["target"] as Dictionary).get("id", "")) != sid:
				continue
		var m_pos: Vector2 = Vector2(m["pos"])
		var d: float = m_pos.distance_to(ship_pos)
		if d <= max_r:
			any_in_range = true
		if int(m["n"]) < min_n or d > nearest:
			continue
		var side := str(DamageResolverType.SIDE_FOR_MOUNT.get(DamageResolverType.facing_mount(ship, m_pos), ""))
		if side == "port" or side == "starboard":
			nearest = d
			threat_side = side
	if threat_side == "" and str(ship.get("wedge_side", "")) != "" and any_in_range:
		# Keep the wedge up while any threat salvo is still inbound inside range.
		return
	if threat_side != str(ship.get("wedge_target", "")):
		_order_wedge(ship, threat_side)


# HOUSE: the AI rolls its wedge using the same posture model, shaped by captain personality.
func _ai_wedge(ai: Dictionary) -> void:
	var pers := str(ai.get("captain", {}).get("personality", "steady"))
	var ai_posture := "balanced"
	if pers == "cautious" or pers == "compassionate":
		ai_posture = "cautious"
	elif pers == "hardline" or pers == "glory":
		ai_posture = "aggressive"
	_auto_wedge_ship(ai, ai_posture)


# Build 96: standing orders ("engage", "screen", "standoff") for friendly ships.
# Manual destinations and queued salvos always take priority.
func _step_standing_orders() -> void:
	# Pre-bucket screening escorts by ward ID and detected hostile salvos by target ID in O(F + M).
	var escorts_by_ward: Dictionary = {}
	var any_screen := false
	for f_esc in friendlies:
		var fe: Dictionary = f_esc
		if not bool(fe.get("alive", false)) or str(fe.get("standing_order", "none")) != "screen":
			continue
		var fe_ward: Dictionary = _escort_partner(fe)
		var fw_id: String = str(fe_ward.get("id", ""))
		if fw_id != "":
			if not escorts_by_ward.has(fw_id):
				escorts_by_ward[fw_id] = []
			(escorts_by_ward[fw_id] as Array).append(str(fe.get("id", "")))
			any_screen = true
	var salvos_by_ward: Dictionary = {}
	if any_screen:
		for m_item in missiles:
			var ms_d: Dictionary = m_item
			if bool(ms_d.get("dead", false)) or bool(ms_d.get("lost", false)) or not _is_hostile_salvo(ms_d) or not _detected(ms_d):
				continue
			var mt_id: String = str((ms_d.get("target", {}) as Dictionary).get("id", ""))
			if escorts_by_ward.has(mt_id):
				if not salvos_by_ward.has(mt_id):
					salvos_by_ward[mt_id] = []
				(salvos_by_ward[mt_id] as Array).append(ms_d)
	for s in friendlies:
		if not bool(s["alive"]) or bool(s.get("withdrawing", false)) or StealthType.active(s):
			continue
		var order_kind := str(s.get("standing_order", "none"))
		if order_kind == "none":
			continue
		var target := _target_of(s)
		var posture := str(s.get("standing_posture", "balanced"))
		var in_form := not _formation_of(s).is_empty()
		var is_guide := in_form and str(_formation_guide(s).get("id", "")) == str(s.get("id", ""))
		var free_helm: bool = not s.has("dest") and (not in_form or is_guide)
		if order_kind == "screen":
			var ward := _escort_partner(s)
			if not ward.is_empty() and bool(ward.get("alive", false)):
				if bool(s.get("wedge_interpose", false)):
					s["interpose_target_id"] = str(ward.get("id", ""))
					var ip_threat: Dictionary = _nearest_held(ward)
					if not ip_threat.is_empty():
						var ip_side: String = str(DamageResolverType.SIDE_FOR_MOUNT.get(DamageResolverType.facing_mount(s, Vector2(ip_threat["pos"])), ""))
						if (ip_side == "port" or ip_side == "starboard") and ip_side != str(s.get("wedge_target", "")):
							_order_wedge(s, ip_side)
				# Build 277: Maintain automatic +1 EW Jamming Umbrella within 6 hexes of the screened consort.
				var ward_pos: Vector2 = Vector2(ward["pos"])
				if not SilentRunningType.is_silent(s) and Vector2(s["pos"]).distance_squared_to(ward_pos) <= DefenseResolverType.EW_UMBRELLA_RANGE * DefenseResolverType.EW_UMBRELLA_RANGE:
					if DefenseResolverType.ew_mode(s) == "passive":
						s["ew_mode"] = "jamming"
				if not s.has("dest"):
					if in_form:
						_leave_formation(s)
					var ward_id: String = str(ward.get("id", ""))
					var toward: Vector2 = Vector2.ZERO
					var best_salvo_d2: float = INF
					for m_item in (salvos_by_ward.get(ward_id, []) as Array):
						var ms_d: Dictionary = m_item
						var m_vec: Vector2 = Vector2(ms_d["pos"]) - ward_pos
						var m_d2: float = m_vec.length_squared()
						if m_d2 > 0.0025 and m_d2 < best_salvo_d2:
							best_salvo_d2 = m_d2
							toward = m_vec / sqrt(m_d2)
					if toward == Vector2.ZERO:
						var threat := _nearest_held(ward)
						toward = (Vector2(threat["pos"]) - ward_pos).normalized() if not threat.is_empty() else Vector2.RIGHT.rotated(float(ward["facing"]))
					# Fan out multiple escorts screening the same consort across a +/-26 deg arc.
					var ward_escs: Array = escorts_by_ward.get(ward_id, []) as Array
					var esc_count: int = ward_escs.size()
					var esc_idx: int = maxi(0, ward_escs.find(str(s.get("id", ""))))
					var fan_angle: float = (float(esc_idx) - float(maxi(1, esc_count) - 1) * 0.5) * deg_to_rad(26.0)
					var station: Vector2 = ward_pos + toward.rotated(fan_angle) * 2.4
					var desired: Vector2 = Vector2(ward["vel"]) + (station - Vector2(s["pos"])) * AI_ESCORT_GAIN
					var top := float(s["max_speed"])
					if desired.length() > top:
						desired = desired.normalized() * top
					if desired.length() > 0.05:
						s["plan_facing"] = desired.angle()
					s["plan_thrust"] = clampf(desired.length() / maxf(0.001, top), 0.0, 1.0)
					s["coast"] = false
		elif free_helm and not target.is_empty() and _ship_holds(s, target):
			var to_e := Vector2(target["pos"]) - Vector2(s["pos"])
			var dist := to_e.length()
			var pref_r := 65.0
			if order_kind == "standoff":
				pref_r = 95.0 if posture == "aggressive" else (110.0 if posture == "balanced" else 130.0)
			else:
				pref_r = 35.0 if posture == "aggressive" else (65.0 if posture == "balanced" else 95.0)
			var helm_target: Dictionary = _formation_of(s)["anchor"] if (in_form and is_guide) else s
			if dist > pref_r + 12.0:
				helm_target["plan_facing"] = to_e.angle()
				helm_target["plan_thrust"] = 0.85
				helm_target["coast"] = false
			elif dist < pref_r - 12.0:
				helm_target["plan_facing"] = (-to_e).angle()
				helm_target["plan_thrust"] = 0.85
				helm_target["coast"] = false
			else:
				var bs := _best_broadside_heading(s, target)
				helm_target["plan_facing"] = float(bs["heading"])
				helm_target["plan_thrust"] = 0.35
				helm_target["coast"] = false
		# Automatic fire (once per cycle when tubes bear and no manual salvo is queued for this ship).
		if cycle_t < 1.0 or int(s.get("standing_fired_cycle", -1)) == turn:
			continue
		if target.is_empty() or not _ship_holds(s, target) or _boarders_aboard(target, "friendly"):
			continue
		var sid := str(s["id"])
		var has_manual_q := false
		for q in queue:
			if str(q.get("kind", "")) == "salvo" and str(q.get("ship_id", "")) == sid:
				has_manual_q = true
				break
		if has_manual_q or int(s["magazine"]) <= 0:
			continue
		if pod_ops != null and bool(s.get("pod_layer", false)):
			if pod_ops.ai_roll_standing_pods(s, target):
				s["standing_fired_cycle"] = turn
				continue
		var chosen_so_mt := ""
		for cand_mt in ["standard", "extended", "stealth", "ew"]:
			if MissileTypesType.stock_of(s, cand_mt) >= MissileTypesType.mag_cost(cand_mt):
				chosen_so_mt = cand_mt
				break
		if chosen_so_mt == "":
			continue
		var dist_f := Vector2(s["pos"]).distance_to(Vector2(target["pos"]))
		var max_pwr := MissileControllerType.powered_range(MissileControllerType.powered_endurance_for_size(int(s["missile_size"])) * MissileTypesType.endurance_mult(chosen_so_mt), MISSILE_SPEED)
		if dist_f > max_pwr + 45.0:
			continue
		var bear := _tubes_bearing(s, target, float(s["facing"]))
		var n_fire := int(bear["count"])
		if n_fire <= 0:
			continue
		var use_ball := dist_f > max_pwr * 0.85
		var act_d := 10.0 if use_ball else 0.0
		s["standing_fired_cycle"] = turn
		_launch(s, target, n_fire, false, [], use_ball, act_d, false, 0, chosen_so_mt)


# Build 93: shortest distance from point p to segment [a, b]. Prevents fast ballistic salvos tunneling past ships.
func _point_seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq <= 0.000001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
	return p.distance_to(a + ab * t)


# Build 93: an exhausted/ballistic-drifting salvo hits any ship (living or hulk) it crosses on its course.
func _ballistic_hit_ship(m: Dictionary, prev_pos: Vector2, new_pos: Vector2) -> Dictionary:
	var shooter_id := str((m.get("shooter", {}) as Dictionary).get("id", ""))
	var fresh_launch := game_time - float(m.get("launch_time", 0.0)) < 3.0
	var hit_rad := maxf(MissileControllerType.IMPACT_DISTANCE, 0.9)
	for s in fleet:
		if not bool(s["alive"]) and not _is_hulk(s):
			continue
		if fresh_launch and str(s["id"]) == shooter_id:
			continue
		if _point_seg_dist(Vector2(s["pos"]), prev_pos, new_pos) <= hit_rad:
			return s
	return {}


# Build 93: step linked sub-salvos toward their shared rendezvous point; once all surviving siblings
# arrive (or LINK_RV_TIMEOUT elapses after the first arrival), merge them into ONE combined salvo (C3.17).
func _step_linked_rendezvous(dt: float) -> void:
	salvo_ops._step_linked_rendezvous(dt)


func _step_missiles(dt: float) -> void:
	salvo_ops._step_missiles(dt)


# ---------- strike notices (Build 77, HOUSE, owner's idea 2026-12-05) ----------
# When a ship strikes, she signals it. The message reaches the other side's flagship at light speed;
# the flagship then orders every salvo of its side still flying at her to find another target, and
# that order also travels at light speed, to each salvo. Until its order arrives a salvo keeps
# homing on the hulk, and can still hit it (a struck ship doesn't defend). On the order it turns on
# the nearest enemy its drive can reach (+2 MQL), or cuts its drive and drifts (_retarget_salvo).

const STRIKE_NOTICE_COL := Color(1.0, 0.95, 0.55)


func _salvos_at(target_id: String, side: String) -> Array:
	return salvo_ops._salvos_at(target_id, side)


# ---------- missile retargeting (Build 66, section 6e item 3) ----------

const RETARGET_MQL_PENALTY := 2   # HOUSE: a salvo that loses its target and finds another is worse at it (like off-bore)
const RETARGET_MQL_PER_HEXES := 10.0  # Build 79 (owner): plus 1 MQL for every this many hexes to the new target
const LOST_SALVO_DROP_S := 120.0  # HOUSE: a salvo drifting with no target is dropped after this long


# Build 79: the MQL penalty for turning on a new target this far away.
func _retarget_penalty(distance: float) -> int:
	return salvo_ops._retarget_penalty(distance)


# A salvo's target has died or struck. It turns on the nearest enemy of its launching side that its
# remaining drive can reach. A salvo whose drive is spent, or that finds nothing in reach, cuts its
# drive and drifts on along its course ("lost"). Returns the new target, or {} when lost.
func _retarget_salvo(m: Dictionary) -> Dictionary:
	return salvo_ops._retarget_salvo(m)


# Build 93: a lost or exhausted ballistic salvo coasts along its course until it hits a ship or leaves the map.
func _drift_lost_salvo(m: Dictionary, dt: float) -> bool:
	return salvo_ops._drift_lost_salvo(m, dt)


func _has_pending_missile_stand_downs() -> bool:
	for m in missiles:
		if not bool(m.get("dead", false)) and m.has("stand_down_t") and game_time < float(m["stand_down_t"]) + 0.15:
			return true
	if pod_ops != null and pod_ops.has_pending_stand_downs(game_time):
		return true
	return false


func _finish_cycle() -> void:
	_log_formation_status()
	cycle_event_log.finish(_battle_snapshot())
	replay_history.append(cycle_event_log)
	if replay_ops != null:
		replay_ops.cache_sealed_cycle(cycle_event_log)
	if replay_history.size() > 40:
		replay_history.remove_at(0)
		if replay_cycle_option != null and replay_cycle_option.item_count > 0:
			replay_cycle_option.remove_item(0)
	if replay_cycle_option != null:
		if replay_cycle_option.item_count == 0:
			replay_cycle_option.clear()
		replay_cycle_option.add_item("Cycle %d" % int(cycle_event_log.cycle_number))
		replay_cycle_option.select(replay_cycle_option.item_count - 1)
		replay_cycle_option.disabled = false
	if not GameSettingsType.is_continuous_mode():
		_log("[color=gray]Recorded %s.[/color]" % cycle_event_log.summary())
	# Build 99 (Option C): shift any remaining carryover orders (t > CYCLE_SECONDS) onto next turn's timeline.
	var carry: Array = []
	for q in queue:
		var qt := float(q.get("t", 0.0))
		if qt > CYCLE_SECONDS - QUEUE_EPSILON:
			q["t"] = maxf(0.0, qt - CYCLE_SECONDS)
			carry.append(q)
	queue = carry
	if not carry.is_empty():
		_log("[color=#9fd8ff]%d maneuver order%s carried over into Turn %d.[/color]" % [carry.size(), "" if carry.size() == 1 else "s", turn + 1])
	_run_cycle_end_periodic(CYCLE_SECONDS)
	if battle_end_pending:
		for s_rem_v in fleet:
			var s_rem: Dictionary = s_rem_v as Dictionary
			if bool(s_rem.get("going_critical", false)):
				_complete_critical_detonation(s_rem)
		if not pending_blasts.is_empty():
			var rem_blasts: Array = pending_blasts
			pending_blasts = []
			for rb in rem_blasts:
				_resolve_blast(rb)
		if stand_down_resolve_until < 0.0 and _any_alive(friendlies) and not _any_alive(hostiles) and _has_pending_missile_stand_downs():
			stand_down_resolve_until = game_time + 18.0
			cycle_t = 0.0
			_log("[color=#80f5d8]Enemy fleet has surrendered — awaiting light-speed missile stand-down signals...[/color]")
			return
		if approach_active:
			_stop_approach("battle ending", false)
		_sim_accum = 0.0
		_end_game()
	else:
		_sim_accum = 0.0
		state = "plan"
		turn += 1
		time_slider.value = 0.0
		_sync_launch_spin(_current_launch_capacity(), launch_spin_auto_full)
		if showcase_director != null and showcase_director.is_active():
			var sc_step: String = showcase_director.on_cycle_finished(self)
			if sc_step == "continue":
				showcase_director.issue_friendly_orders(self)
				if showcase_overlay != null:
					showcase_overlay.sync(showcase_director.status(), sim_speed)
				_on_commit()
				return
			if showcase_overlay != null:
				showcase_overlay.sync(showcase_director.status(), sim_speed)
			_update_status()
			return
		if approach_active:
			approach_cycles += 1
			var c_reason := _approach_interrupt_reason()
			if c_reason != "":
				_stop_approach(c_reason, false)
			elif approach_cycles >= APPROACH_MAX_CYCLES:
				_stop_approach("max approach window (%d cycles / 8 min)" % APPROACH_MAX_CYCLES, false)
			else:
				_on_commit()
				return
		# Build 373: Thin Auto-Continue layer for Continuous Pause-and-Order mode.
		if GameSettingsType.is_continuous_mode() and not replay_mode:
			_on_commit(true)
			return
		_log("[b]Turn %d: planning.[/b] Range %d." % [turn, _range()])
		# Refresh the controls for the new planning phase (the Pulse button stayed greyed out without this).
		_update_status()


func _start_showcase_if_applicable(sc: Dictionary) -> void:
	if showcase_director == null or showcase_overlay == null:
		return
	if not ScenarioDataType.is_showcase_scenario(sc):
		showcase_director.reset()
		showcase_overlay.sync(showcase_director.status(), sim_speed)
		return
	if not showcase_director.start_from_scenario(sc):
		return
	_on_start_battle_pressed()
	showcase_director.prepare_battle(self)
	cam_follow = true
	_cam_pan_vel = Vector2.ZERO
	_cam_fly_active = false
	_hitstop_left = 0.0
	_zoom_pulse = 0.0
	showcase_overlay.sync(showcase_director.status(), sim_speed)
	_update_status()
	queue_redraw()


func _on_showcase_continue() -> void:
	if showcase_director == null or not showcase_director.is_active():
		return
	if state == "pause":
		showcase_director.paused_on_beat = false
		showcase_director.on_beat_resumed(self)
		showcase_director.issue_friendly_orders(self)
		state = "exec"
		if showcase_overlay != null:
			showcase_overlay.sync(showcase_director.status(), sim_speed)
		_update_status()
		return
	showcase_director.resume_from_beat()
	showcase_director.on_beat_resumed(self)
	showcase_director.issue_friendly_orders(self)
	if showcase_overlay != null:
		showcase_overlay.sync(showcase_director.status(), sim_speed)
	_on_commit()


func _on_showcase_pause_toggle() -> void:
	if showcase_director == null or not showcase_director.is_active():
		return
	if state == "exec":
		state = "pause"
		showcase_director.paused_on_beat = true
		if showcase_overlay != null:
			showcase_overlay.sync(showcase_director.status(), sim_speed)
		_update_status()
	elif state == "pause":
		showcase_director.paused_on_beat = false
		state = "exec"
		if showcase_overlay != null:
			showcase_overlay.sync(showcase_director.status(), sim_speed)
		_update_status()


func _on_showcase_take_command() -> void:
	if showcase_director == null or not showcase_director.is_active():
		return
	showcase_director.take_command()
	if showcase_overlay != null:
		showcase_overlay.sync(showcase_director.status(), sim_speed)
	if state == "pause":
		state = "exec"
	_log("[color=#ffd878]COMMAND TRANSFERRED:[/color] You now have full tactical control of the fleet.")
	_update_status()


func _on_showcase_speed_toggle() -> void:
	var next_spd: float = 2.0 if sim_speed < 1.5 else 1.0
	_set_sim_speed(next_spd, "showcase speed")
	if showcase_director != null and showcase_overlay != null:
		showcase_overlay.sync(showcase_director.status(), sim_speed)


func _on_showcase_exit() -> void:
	if showcase_director != null:
		showcase_director.reset()
		if showcase_overlay != null:
			showcase_overlay.sync(showcase_director.status(), sim_speed)
	_open_main_menu()


func _end_game() -> void:
	if showcase_director != null and showcase_director.is_active():
		showcase_director.reset()
		if showcase_overlay != null:
			showcase_overlay.sync(showcase_director.status(), sim_speed)
	if not bool(battle_saved):
		battle_saved = true
		call_deferred("_campaign_after_battle")
	state = "over"
	commit_btn.disabled = true
	launch_btn.disabled = true
	boarding_ops._secure_boardings()
	var _won_music: bool = (scenario_rt != null and scenario_rt.is_active() and scenario_rt.primary_status == "won") or (not (scenario_rt != null and scenario_rt.is_active() and scenario_rt.primary_status == "lost") and not _any_alive(hostiles))
	_music_recent_4x_defeat_sec = 0.0 if _won_music else 240.0
	_music_recent_4x_defeat = not _won_music
	if music_manager != null:
		music_manager.play_stinger("battle_victory" if _won_music else "battle_defeat")
	if scenario_rt != null and scenario_rt.is_active() and scenario_rt.primary_status == "won":
		_log("[color=green]Scenario Victory! %s[/color]" % scenario_rt.scenario_end_reason)
	elif scenario_rt != null and scenario_rt.is_active() and scenario_rt.primary_status == "lost":
		_log("[color=red]Scenario Defeat. %s[/color]" % scenario_rt.scenario_end_reason)
	elif not _any_alive(hostiles):
		var prizes: Array = hostiles.filter(func(e) -> bool: return bool(e.get("struck", false)))
		if not prizes.is_empty():
			_log("[color=green]Victory. %s struck colors; %s hold the field.[/color]" % [_ship_names(prizes), _ship_names(_living(friendlies))])
		else:
			var fled: Array = hostiles.filter(func(e) -> bool: return bool(e.get("withdrawn", false)))
			var fled_note := "" if fled.is_empty() else " %d enemy ship%s withdrew and score a quarter of their points (half if they left disabled)." % [fled.size(), "" if fled.size() == 1 else "s"]
			_log("[color=green]Victory. %s hold the field.%s[/color]" % [_ship_names(_living(friendlies)), fled_note])
	else:
		var any_lost := false
		for f in friendlies:
			if not bool(f.get("withdrawn", false)):
				any_lost = true
		if any_lost:
			_log("[color=red]Defeat. Every friendly ship is out of the fight.[/color]")
		else:
			_log("[color=yellow]Withdrawn. Your whole fleet has left the field. The enemy holds it, and takes any hulks and satellites.[/color]")
	var ours := 0.0
	for e in hostiles:
		ours += _ship_victory_points(e)
	var theirs := 0.0
	for s in friendlies:
		theirs += _ship_victory_points(s)
	_log("Victory points (D2.223-224, damage to surviving ships not counted yet): you %.1f, enemy %.1f." % [ours, theirs])
	for e in hostiles:
		_log("%s's officers and crew were: %s." % [_shown_name(e), _grade_summary(e, false)])
		var ecap: Dictionary = e.get("captain", {})
		if not ecap.is_empty():
			_log("    Commanded by %s, %s." % [str(ecap.get("name", "")), OfficerPersonalityType.display_name(str(ecap.get("personality", "steady")))])
	for s in friendlies:
		var counts: Dictionary = s.get("fumbles", {})
		if counts.is_empty():
			_log("%s: no crew mistakes this battle." % s["name"])
			continue
		var parts := PackedStringArray()
		for role in counts.keys():
			parts.append("%s %d%s" % [ROLE_TITLES.get(role, role), int(counts[role]), " (demotion candidate)" if int(counts[role]) > 1 else ""])
		_log("%s crew mistakes this battle: %s." % [s["name"], ", ".join(parts)])
	if not active_strategic_encounter.is_empty():
		if strategic_return_btn != null:
			strategic_return_btn.text = "Conclude & Return to Star Map ->"
			strategic_return_btn.visible = true
			move_child(strategic_return_btn, get_child_count() - 1)
			_layout_tactical_hud()
		strategic_bridge_ops._show_strategic_after_action_modal()
		_log("[color=#66ff99][b]Strategic engagement complete! Use the After-Action Report or top-center Return button to apply outcomes on the Star Map.[/b][/color]")
	else:
		_show_skirmish_after_action_modal(ours, theirs)
	_log("[color=yellow]Battle complete. Select any recorded cycle and choose Review battle cycle.[/color]")
	if not replay_history.is_empty():
		_export_replay_debug(replay_history[replay_history.size() - 1])
	_update_status()
	queue_redraw()


# ---------- countermissiles & automatic countermissiles (delegated to scripts/combat/countermissile_ops.gd, Build 162) ----------

const AUTO_CM_RANGE := DefenseResolverType.AUTO_CM_RANGE


func _find_salvo(id: int) -> Dictionary:
	return countermissile_ops._find_salvo(id)


func _auto_cm_respond() -> void:
	countermissile_ops._auto_cm_respond()


func _refresh_tick_defense_caches() -> void:
	countermissile_ops._refresh_tick_defense_caches()


func _ship_under_threat(ship: Dictionary, max_range: float) -> bool:
	return countermissile_ops._ship_under_threat(ship, max_range)


func _sensors_fouled(ship: Dictionary) -> bool:
	return countermissile_ops._sensors_fouled(ship)


func _needs_manual_prompt(salvo: Dictionary) -> bool:
	return countermissile_ops._needs_manual_prompt(salvo)


func _on_cm_posture_selected(index: int) -> void:
	countermissile_ops._on_cm_posture_selected(index)


func _open_cm_table_popup() -> void:
	countermissile_ops._open_cm_table_popup()


func _posture_ships() -> Array:
	return countermissile_ops._posture_ships()


func _prompt_incoming(salvo: Dictionary, how: String) -> void:
	countermissile_ops._prompt_incoming(salvo, how)


func _launch_cm(shooter: Dictionary, salvo: Dictionary, share_pct: int) -> bool:
	return countermissile_ops._launch_cm(shooter, salvo, share_pct)


func _cm_probable(ship: Dictionary, share_pct: float) -> float:
	return countermissile_ops._cm_probable(ship, share_pct)


func _step_cms(dt: float) -> void:
	countermissile_ops._step_cms(dt)


func _ai_respond(ai: Dictionary) -> void:
	countermissile_ops._ai_respond(ai)


# ---------- AI ----------

func _ship_by_id(ship_id: String) -> Dictionary:
	return _ship(ship_id)


# How much fight a ship has left, 0..1: the lower of hull and (book damage) structural integrity.
func _health_fraction(s: Dictionary) -> float:
	var frac := clampf(float(s["hull"]) / maxf(1.0, float(s["hull_max"])), 0.0, 1.0)
	var si_track: Array = s["data"].get("internals", {}).get("structural_integrity", [])
	if not si_track.is_empty() and DamageResolverType.uses_book_model(s):
		frac = minf(frac, clampf(float(si_track.size() - int(s.get("si_hits", 0))) / float(si_track.size()), 0.0, 1.0))
	return frac


# HOUSE: enemy alert levels. Each enemy ship picks its own at the start of each cycle from what its
# sensors show: action stations with a friendly salvo inbound or a friendly ship inside 120 hexes;
# at ease while nothing at all is on its sensors and it is already at ease or tired (stamina under
# 60); high alert otherwise. A crew at ease can be caught by surprise.
func _ai_choose_alert(s: Dictionary) -> void:
	if not bool(s["alive"]):
		return
	var nearest := INF
	for fr in friendlies:
		if bool(fr["alive"]) and contact_manager.is_currently_detected("hostile", str(fr["id"])):
			nearest = minf(nearest, Vector2(s["pos"]).distance_to(Vector2(fr["pos"])))
	var inbound := false
	for m in missiles:
		if not m["dead"] and not bool(m.get("lost", false)) and not _is_hostile_salvo(m) and not bool(m.get("probe", false)) and contact_manager.is_currently_detected("hostile", "salvo-%d" % int(m["id"])):
			inbound = true
			break
	var level := "high"
	if inbound or nearest <= AI_ACTION_RANGE or ai_fleet_alerted:
		level = "action"
	elif nearest == INF and (_alert(s) == "ease" or _stamina(s) < AI_REST_BELOW):
		level = "ease"
	_set_alert(s, level)


# HOUSE: enemy formations. With three or more ships the enemy starts in formation (a wedge up to
# five ships, a line abreast beyond that) and steers it as one body: the formation heads for the
# lead ship's target, closing at full speed and easing off inside AI_HOLD_RANGE, exactly like a
# single enemy ship. Ships the commander sends to escort or pull back leave the formation for good.
# Build 92 (owner): enemy commander randomly picks one of the fleet formations at battle start
# (line abreast, line ahead, wedge, echelon, or screen) and starts with its ships already on station.
func _ai_form_up(place_on_stations: bool = false) -> void:
	var living := _living(hostiles)
	if living.size() < AI_FORMATION_MIN:
		return
	if ai_start_formation == "":
		var choices: Array = []
		for i in range(1, FORMATION_TYPES.size()):
			choices.append(str(FORMATION_TYPES[i][0]))
		ai_start_formation = str(choices[damage_rng.randi() % choices.size()])
	var form_type := ai_start_formation
	var spacing := 8.0 if form_type == "screen" else AI_FORMATION_SPACING
	if place_on_stations:
		var lead := _side_decider(living)
		if lead.is_empty():
			lead = living[0]
		var others: Array = living.filter(func(s) -> bool: return str(s["id"]) != str(lead["id"]))
		var ordered: Array = [lead] + others
		var offsets := FormationPlannerType.slot_offsets(form_type, ordered.size(), spacing)
		var origin := Vector2(start_range, 0.0)
		var face := float(lead["facing"])
		for k in range(ordered.size()):
			ordered[k]["pos"] = origin + (offsets[k] as Vector2).rotated(face)
		_form_up(ordered, form_type, spacing, true)
		for s in ordered:
			s["formation_settled"] = true
	else:
		_form_up(living, form_type, spacing, true)
	# Build 79: ships in formation cover each other with countermissiles (like "Cover escorts").
	for s in living:
		s["cm_cover"] = true


func _ai_steer_formations() -> void:
	for fid in formations.keys():
		var form: Dictionary = formations[fid]
		var members := _formation_members(form, ship_index)
		if members.is_empty() or not _is_hostile(members[0]):
			continue
		var anchor: Dictionary = form["anchor"]
		var lead := _formation_guide(members[0])
		if bool(lead.get("withdrawing", false)):
			continue   # Build 85: a withdrawing formation keeps its course for the edge
		var target := _target_of(lead)
		if target.is_empty():
			continue
		var range_now: float = Vector2(anchor["pos"]).distance_to(_ai_believed_pos(target))
		var target_disg := QShipOpsType.is_disguised(target)
		var hold_r := QShipOpsType.RAIDER_BOARD_CLOSE_RANGE if target_disg else AI_HOLD_RANGE
		anchor["plan_facing"] = (_ai_believed_pos(target) - Vector2(anchor["pos"])).angle()
		anchor["plan_thrust"] = 1.0 if range_now > hold_r else AI_HOLD_THRUST
		anchor["coast"] = false
		if not target_disg or range_now <= hold_r:
			# Build 83: in firing range the lead ship's best broadside heading is the whole formation's.
			var setup: Dictionary = enemy_fire_ops._ai_broadside_setup(lead, target, range_now)
			if bool(setup["active"]):
				anchor["plan_facing"] = float(setup["heading"])
				anchor["coast"] = true
				enemy_fire_ops._note_broadside(lead, target, setup)


# ---------- fleet fire distribution (Build 68, section 6e item 2) ----------
# The planning rule is in combat/fire_distribution.gd. Here: what each ship can deliver, what each
# target needs, and who goes first.

# Hull boxes a missile that gets past the active defences (ECM, countermissiles, point defense) is
# expected to do, sidewalls and armour included. Learned from the hits seen this battle (both sides);
# until a few have landed, FIRE_SEED_DAMAGE_PER_SIZE per point of missile size.
func _damage_per_hit(missile_size: int) -> float:
	if hit_damage_count >= 3:
		return maxf(0.5, hit_damage_sum / float(hit_damage_count))
	return maxf(0.5, FIRE_SEED_DAMAGE_PER_SIZE * float(maxi(1, missile_size)))


# Hits expected to destroy a ship: what is left of it over what a hit does.
func _hits_to_destroy(target: Dictionary, missile_size: int) -> float:
	var left := _apparent_health(target) * float(target["hull_max"])
	return maxf(1.0, left / _damage_per_hit(missile_size))


# Share of this shooter's missiles expected to get past the target's active defences now, or 0 if
# the target is out of its missiles' reach (enemy: out of its firing range).
func _through_fraction(shooter: Dictionary, target: Dictionary, salvo_size: int) -> float:
	var d := Vector2(shooter["pos"]).distance_to(Vector2(target["pos"]))
	if _is_hostile(shooter):
		if d > AI_FIRE_RANGE:
			return 0.0
	elif not MissileControllerType.can_reach(d, MissileControllerType.powered_endurance_for_size(int(shooter["missile_size"])), MISSILE_SPEED):
		return 0.0
	var n := maxi(1, salvo_size)
	var e := _estimate(shooter, target, n)
	return clampf(float(e["hits"]) / float(n), 0.0, 1.0)


# Build 263: Broadside Fire-Control readiness & penetration telemetry for the active tracked target.
func _broadside_fc_summary(target: Dictionary) -> Dictionary:
	var out: Dictionary = {"bearing_tubes": 0, "total_tubes": 0, "ships_bearing": 0, "ships_total": 0, "planned_msl": 0, "est_hits": 0, "sync_tag": "SYNC", "eta_s": 0.0, "synchronized": false}
	if target.is_empty() or not bool(target.get("alive", false)):
		return out
	var entries: Array = _launch_group_ships()
	if entries.is_empty():
		return out
	var sync_idx: int = sync_mode_option.selected if sync_mode_option != null else 0
	var sync_tag: String = "ToT" if sync_idx == 1 else ("LINK" if sync_idx == 2 else "SYNC")
	var bearing_tot: int = 0
	var tubes_tot: int = 0
	var ships_bear: int = 0
	var planned_cap: int = 0
	var launch_t: float = float(time_slider.value) if time_slider != null else 0.0
	var per_ship_cap: Array = []
	for e_raw in entries:
		var ed: Dictionary = e_raw as Dictionary
		var sh: Dictionary = ed["ship"] as Dictionary
		var tb: Dictionary = _tubes_bearing(sh, target, float(sh.get("facing", 0.0)))
		var bc: int = int(tb.get("count", 0))
		var tc: int = int(tb.get("total", 0))
		bearing_tot += bc
		tubes_tot += tc
		if bc > 0:
			ships_bear += 1
		var cap_s: int = _ship_launch_capacity_at(sh, launch_t)
		planned_cap += cap_s
		per_ship_cap.append({"ship": sh, "cap": cap_s})
	var req_n: int = int(launch_spin.value) if launch_spin != null else planned_cap
	var total_msl: int = mini(req_n, planned_cap)
	var est_hits_sum: int = 0
	var rem: int = total_msl
	var max_eta: float = 0.0
	for item_raw in per_ship_cap:
		var item: Dictionary = item_raw as Dictionary
		var sh2: Dictionary = item["ship"] as Dictionary
		var c2: int = int(item["cap"])
		if rem <= 0 or c2 <= 0:
			continue
		var share_n: int = mini(rem, c2)
		rem -= share_n
		var est: Dictionary = _estimate(sh2, target, share_n)
		est_hits_sum += int(est.get("hits", 0))
		var dist_h: float = Vector2(sh2["pos"]).distance_to(Vector2(target["pos"]))
		max_eta = maxf(max_eta, launch_t + dist_h / MISSILE_SPEED)
	if sync_idx == 1 and impact_delay_spin != null:
		max_eta = float(impact_delay_spin.value)
	out["bearing_tubes"] = bearing_tot
	out["total_tubes"] = tubes_tot
	out["ships_bearing"] = ships_bear
	out["ships_total"] = entries.size()
	out["planned_msl"] = total_msl
	out["est_hits"] = est_hits_sum
	out["sync_tag"] = sync_tag
	out["eta_s"] = max_eta
	out["synchronized"] = (sync_idx in [1, 2]) and entries.size() >= 2
	return out


# Who is engaged first: the chosen target, then doctrine-weighted threat / damage / range.
func _fire_priority(target: Dictionary, chosen_id: String, centre: Vector2, most_tubes: int, mode: String = "balanced") -> float:
	if str(target.get("id", "")) == chosen_id:
		return 1000.0
	var hurt := 1.0 - _apparent_health(target)
	var threat := _apparent_threat(target) / float(maxi(1, most_tubes))
	var dist_pen := Vector2(target["pos"]).distance_to(centre) / 200.0
	if mode == "capitals":
		return threat * 3.6 + hurt * 1.0 - dist_pen
	elif mode == "cripple":
		return hurt * 5.0 + threat * 0.8 - dist_pen
	elif mode == "screen":
		return (1.0 - threat) * 3.2 + hurt * 1.4 - dist_pen * 1.4
	return hurt * 3.0 + threat * 1.5 - dist_pen


# Spread a volley. volley: [{"ship": Dictionary, "missiles": int}]; candidates: enemy ships that may
# be fired on. Returns {ship_id: target_id}; {} when there is nothing to spread.
func _spread_fire(volley: Array, candidates: Array, chosen: Dictionary, share: float, mode: String = "balanced") -> Dictionary:
	if volley.size() < 2 or candidates.is_empty():
		return {}
	var chosen_id := str(chosen.get("id", ""))
	var listed := false
	for t in candidates:
		if str((t as Dictionary).get("id", "")) == chosen_id:
			listed = true
	if not chosen.is_empty() and not listed:
		candidates = candidates + [chosen]
	var centre := Vector2.ZERO
	var size_sum := 0
	for v in volley:
		centre += Vector2(v["ship"]["pos"])
		size_sum += int(v["ship"]["missile_size"])
	centre /= float(volley.size())
	var size_avg := roundi(float(size_sum) / float(volley.size()))
	var most_tubes := 1
	for t in candidates:
		most_tubes = maxi(most_tubes, roundi(_apparent_threat(t)))
	var shooters: Array = []
	var through := {}
	for v in volley:
		var sh: Dictionary = v["ship"]
		shooters.append({"id": str(sh.get("id", "")), "missiles": int(v["missiles"])})
		for t in candidates:
			through["%s|%s" % [str(sh.get("id", "")), str((t as Dictionary).get("id", ""))]] = _through_fraction(sh, t, int(v["missiles"]))
	var targets: Array = []
	for t in candidates:
		targets.append({"id": str((t as Dictionary).get("id", "")), "need": _hits_to_destroy(t, size_avg), "priority": _fire_priority(t, chosen_id, centre, most_tubes, mode)})
	return FireDistributionType.plan(shooters, targets, through, share)


# Player side: spreads over enemies your sensors hold, at the Spread fire share, and logs the split.
func _spread_player_fire(volley: Array, chosen: Dictionary) -> Dictionary:
	var share := float(spread_spin.value) / 100.0 if spread_spin != null else FIRE_SPREAD_SHARE
	if share <= 0.0:
		return {}
	var known: Array = []
	for e in hostiles:
		if bool(e["alive"]) and contact_manager.is_currently_detected("friendly", str(e["id"])) and not _boarders_aboard(e, "friendly"):
			known.append(e)
	var plan := _spread_fire(volley, known, chosen, share, fire_priority_mode)
	if FireDistributionType.targets_engaged(plan) > 1:
		var by_target := {}
		for sid in plan.keys():
			var tname := _shown_name(_ship(str(plan[sid])))
			if not by_target.has(tname):
				by_target[tname] = PackedStringArray()
			by_target[tname].append(str(_ship(str(sid)).get("name", "?")))
		var parts := PackedStringArray()
		for tname in by_target.keys():
			parts.append("%s on %s" % [", ".join(by_target[tname]), tname])
		_log("[color=#ff8a80]Fire spread over %d of %d known enemy ships (aiming to destroy at least %d%%): %s.[/color]" % [
			FireDistributionType.targets_engaged(plan), known.size(), int(round(share * 100.0)), "; ".join(parts)])
	return plan


# Commander orders go in the log only when they change, so a long battle does not fill it up.
func _log_commander(before: Dictionary, after: Dictionary) -> void:
	var doctrine := str(after.get("doctrine", "none"))
	var old_assign: Dictionary = before.get("assign", {})
	var new_assign: Dictionary = after.get("assign", {})
	if _living(hostiles).size() >= 2 and (doctrine != str(before.get("doctrine", "")) or str(after.get("focus_id", "")) != str(before.get("focus_id", "")) or (doctrine == "split" and old_assign != new_assign)):
		if doctrine == "focus":
			var focus := _ship(str(after["focus_id"]))
			if not focus.is_empty():
				_log("[color=#ff9070]Enemy commander: all ships concentrate fire on %s (%d%% left).[/color]" % [focus["name"], roundi(_health_fraction(focus) * 100.0)])
		elif doctrine == "split":
			var pairs := PackedStringArray()
			for hid in new_assign.keys():
				pairs.append("%s on %s" % [_shown_name(_ship(str(hid))), _ship(str(new_assign[hid])).get("name", "?")])
			_log("[color=#ff9070]Enemy commander: splitting fire (%s).[/color]" % ", ".join(pairs))
	var old_escort: Dictionary = before.get("escort", {})
	var new_escort: Dictionary = after.get("escort", {})
	for eid in new_escort.keys():
		if str(old_escort.get(eid, "")) != str(new_escort[eid]):
			_log("[color=#ff9070]%s closes up to cover the damaged %s.[/color]" % [_shown_name(_ship(str(eid))), _shown_name(_ship(str(new_escort[eid])))])
	var old_withdraw: Dictionary = before.get("withdraw", {})
	for wid in (after.get("withdraw", {}) as Dictionary).keys():
		if not old_withdraw.has(wid):
			_log("[color=#ff9070]%s is badly hurt and turns away to open the range.[/color]" % _shown_name(_ship(str(wid))))


# Per-tick steering for enemy escorts: hold station a couple of hexes off the ward, on the side
# facing the nearest friendly, matching its velocity. Cheap enough to run for every ship every tick.
func _ai_steer(s: Dictionary) -> void:
	if not bool(s["alive"]) or str(s.get("ai_escort_of", "")) == "" or bool(s.get("withdrawing", false)):
		return
	var ward := _ship(str(s["ai_escort_of"]))
	if ward.is_empty() or not bool(ward["alive"]):
		s["ai_escort_of"] = ""
		s["escort_partner"] = false
		return
	var threat := _nearest_enemy(ward)
	var toward := (Vector2(threat["pos"]) - Vector2(ward["pos"])).normalized() if not threat.is_empty() else Vector2.RIGHT.rotated(float(ward["facing"]))
	var station: Vector2 = Vector2(ward["pos"]) + toward * AI_ESCORT_STATION
	var desired: Vector2 = Vector2(ward["vel"]) + (station - Vector2(s["pos"])) * AI_ESCORT_GAIN
	var top := float(s["max_speed"])
	if desired.length() > top:
		desired = desired.normalized() * top
	if desired.length() > 0.05:
		var esc_hdg: float = desired.angle()
		if terrain_ops != null:
			var av_esc: Dictionary = terrain_ops.avoid_occluders_heading(Vector2(s["pos"]), Vector2(s.get("vel", Vector2.ZERO)), esc_hdg, 20.0)
			esc_hdg = float(av_esc.get("heading", esc_hdg))
		s["plan_facing"] = esc_hdg
	s["plan_thrust"] = clampf(desired.length() / maxf(0.001, top), 0.0, 1.0)
	s["coast"] = false


# Build 79 (owner: the enemy commander should use judgement about firing). Returns {"fire",
# "ballistic", "delay" (seconds the salvos drift before their drives light), "why"}.
# - Inside AI_FIRE_RANGE: fire, as before (ballistic beyond AI_BALLISTIC_MIN_RANGE, 12 s drift).
# - Beyond it, a long ballistic shot: the salvos drift on the ship's own velocity and light their
#   drives once the target is back inside AI_FIRE_RANGE. Only if the ship is closing fast enough
#   that the drift is under AI_LONG_DRIFT_MAX, and its magazine is at least AI_LONG_SHOT_MAG full
#   (a captain short of missiles waits for a surer shot). Otherwise it holds fire and keeps closing.
const AI_LONG_DRIFT_MAX := 85.0     # Build 92: was 60 s; lets enemy answer long-range ballistic attacks
const AI_LONG_MIN_CLOSING := 0.5    # Build 92: was 1.0 hex/s; slow capital ships (Astra ~0.7 hex/s) can now fire back
const AI_LONG_SHOT_MAG := 0.4       # share of a full magazine needed before taking long shots


# ---------- combat ----------

# Range from the ship you are commanding to the enemy it is aiming at (0 when no enemy is left).
func _range() -> int:
	var me := _active_friendly()
	var aim := _target_of(me) if not me.is_empty() else {}
	if aim.is_empty():
		return 0
	return int(round(Vector2(me["pos"]).distance_to(Vector2(aim["pos"]))))


func _band_for(ship: Dictionary, r: int) -> Dictionary:
	for band in ship["data"].get("range_bands", []):
		if r >= int(band["min"]) and r <= int(band["max"]):
			return band
	return {}


# Top of a ship's own missile range bands. Size-4 missiles stop at 28 in the book, size-3 at 26
# (Courageous), so this must come from the ship data, not NEAR_RANGE. Build 72: capping every ship
# at 28 left Courageous with no band from 27 hexes out, so its missiles launched at MQL 99.
func _band_top(ship: Dictionary) -> int:
	var top := -1
	for band in ship.get("data", {}).get("range_bands", []):
		top = maxi(top, int(band["max"]))
	return top if top >= 0 else NEAR_RANGE


func _launch_mql(shooter: Dictionary, r: int) -> int:
	return salvo_ops._launch_mql(shooter, r)


func _effective_launcher_boxes(ship: Dictionary) -> Array:
	return salvo_ops._effective_launcher_boxes(ship)


func _launcher_status(ship: Dictionary) -> Dictionary:
	return salvo_ops._launcher_status(ship)


# Launcher tubes are numbered in mount order, so the mount is found from cumulative launcher counts.
func _mount_for_tube(ship: Dictionary, tube_id: String) -> String:
	var index := int(tube_id.trim_prefix("tube-")) - 1
	var cumulative := 0
	for mname in ship["data"].get("mounts", {}).keys():
		cumulative += int(ship["data"]["mounts"][mname].get("missile_launchers", ship["data"]["mounts"][mname].get("missile_box_launchers", 0)))
		if index < cumulative:
			return str(mname)
	return ""


# Whether the shooter's mount bears on the target right now. Unknown mounts are not gated.
# A broadside under the ship's own rolled wedge cannot fire.
func _mount_bears(shooter: Dictionary, mount: String, target: Dictionary) -> bool:
	return _mount_bears_at(shooter, mount, target, float(shooter["facing"]))


# Same check for any heading, so planning can ask whether a mount will bear after the planned turn.
func _mount_bears_at(shooter: Dictionary, mount: String, target: Dictionary, facing: float) -> bool:
	if mount == "":
		return true
	var covered := str(shooter.get("wedge_side", ""))
	if covered != "" and mount == str(DamageResolverType.MOUNT_FOR_SIDE.get(covered, "")):
		return false
	# Build 329: Raised Bow/Stern Walls block the corresponding hammerhead chase mount.
	if bool(shooter.get("bow_wall", false)) and mount == "forward_hammerhead":
		return false
	if bool(shooter.get("stern_wall", false)) and mount == "aft_hammerhead":
		return false
	var s_data: Dictionary = shooter.get("data", {}) if typeof(shooter.get("data", null)) == TYPE_DICTIONARY else {}
	return FiringArcsType.mount_bears(facing, Vector2(shooter["pos"]), Vector2(target["pos"]), mount, s_data)


# Build 318: precompute surviving, non-wedge-covered mount arc specs once for fast heading searches.
func _mount_arc_specs(ship: Dictionary) -> Dictionary:
	var boxes: Array = _effective_launcher_boxes(ship)
	var per_mount := {}
	for launcher in boxes:
		var mount := _mount_for_tube(ship, str(launcher["id"]))
		per_mount[mount] = int(per_mount.get(mount, 0)) + 1
	var covered := str(ship.get("wedge_side", ""))
	var blocked_mount := str(DamageResolverType.MOUNT_FOR_SIDE.get(covered, "")) if covered != "" else ""
	var bw_blk: bool = bool(ship.get("bow_wall", false))
	var sw_blk: bool = bool(ship.get("stern_wall", false))
	var s_data: Dictionary = ship.get("data", {}) if typeof(ship.get("data", null)) == TYPE_DICTIONARY else {}
	var specs: Array = []
	for m_raw in per_mount.keys():
		var m_name := str(m_raw)
		if blocked_mount != "" and m_name == blocked_mount:
			continue
		if bw_blk and m_name == "forward_hammerhead":
			continue
		if sw_blk and m_name == "aft_hammerhead":
			continue
		if m_name == "":
			specs.append({"mount": m_name, "count": int(per_mount[m_raw]), "center": 0.0, "half_rad": PI})
			continue
		var sec: Array = FiringArcsType.mount_sector(m_name, s_data)
		if sec.size() >= 2:
			specs.append({"mount": m_name, "count": int(per_mount[m_raw]), "center": float(sec[0]), "half_rad": deg_to_rad(float(sec[1]))})
	return {"specs": specs, "total": boxes.size()}


# How many surviving tubes bear on the target at a heading, and which mounts they are on.
func _tubes_bearing(shooter: Dictionary, target: Dictionary, facing: float) -> Dictionary:
	var boxes: Array = _effective_launcher_boxes(shooter)
	var per_mount := {}
	for launcher in boxes:
		var mount := _mount_for_tube(shooter, str(launcher["id"]))
		per_mount[mount] = int(per_mount.get(mount, 0)) + 1
	var count := 0
	var mounts := PackedStringArray()
	for m_raw in per_mount.keys():
		var mount := str(m_raw)
		if _mount_bears_at(shooter, mount, target, facing):
			count += int(per_mount[m_raw])
			if mount != "":
				mounts.append(mount.replace("_", " "))
	return {"count": count, "total": boxes.size(), "mounts": mounts}


func _launch(shooter: Dictionary, target: Dictionary, n_req: int, probe: bool = false, reserved_ids: Array = [], ballistic: bool = false, activation_delay: float = 0.0, off_bore: bool = false, link_id: int = 0, missile_type: String = "standard") -> void:
	salvo_ops._launch(shooter, target, n_req, probe, reserved_ids, ballistic, activation_delay, off_bore, link_id, missile_type)


# The tubes in a list that still have enough ammo in their mount's magazine for m_cost rounds per tube.
# ammo_left is shared between calls so two lists drawing on the same mount do not over-count.
func _loaded_tubes(shooter: Dictionary, tubes: Array, ammo_left: Dictionary, m_cost: int = 1) -> Array:
	return salvo_ops._loaded_tubes(shooter, tubes, ammo_left, m_cost)


# Unit vector pointing out of a mount: ahead, astern, out of a broadside, or omnidirectional station mount.
func _mount_direction(sh: Dictionary, mount: String) -> Vector2:
	return salvo_ops._mount_direction(sh, mount)


func _spawn_salvo(shooter: Dictionary, target: Dictionary, tubes: Array, probe: bool, ballistic: bool, activation_delay: float, mql: int, off_bore: bool, link_id: int = 0, missile_type: String = "standard") -> void:
	salvo_ops._spawn_salvo(shooter, target, tubes, probe, ballistic, activation_delay, mql, off_bore, link_id, missile_type)


# Build 120: Spawn a unified powered wave salvo from igniting missile pods at `spawn_pos`.
func _spawn_pod_wave_salvo(shooter: Dictionary, target: Dictionary, count: int, missile_type: String, spawn_pos: Vector2, link_id: int = 0, pod_origins: Array = [], drift_vel: Vector2 = Vector2.INF) -> Dictionary:
	return salvo_ops._spawn_pod_wave_salvo(shooter, target, count, missile_type, spawn_pos, link_id, pod_origins, drift_vel)


# Build 121 / Build 337: 4-Channel Audio Volume Sync & Q-Ship Unmask / Ambush AI Helpers.
func _sync_audio_volume_from_settings() -> void:
	var vol := GameSettingsType.sfx_volume()
	if tactical_audio != null:
		tactical_audio.sync_volumes_from_settings()
	if music_manager != null:
		music_manager.sync_volume_from_settings()
	if audio_vol_slider != null:
		audio_vol_slider.set_value_no_signal(roundf(vol * 100.0))


func _refresh_qship_controls() -> void:
	if unmask_qship_btn == null:
		return
	var act: Dictionary = _active_friendly()
	var show_q := not act.is_empty() and bool(act.get("alive", false)) and QShipOpsType.is_disguised(act)
	unmask_qship_btn.visible = show_q
	if show_q:
		unmask_qship_btn.disabled = replay_mode or state == "over"


func _on_unmask_qship_pressed() -> void:
	var act: Dictionary = _active_friendly()
	if act.is_empty() or not bool(act.get("alive", false)):
		return
	if QShipOpsType.is_disguised(act):
		_trigger_qship_unmask(act, "manual")


func _trigger_qship_unmask(ship: Dictionary, reason: String = "manual", spotter_name: String = "") -> void:
	var res := QShipOpsType.unmask_ship(ship, reason)
	if not bool(res.get("ok", false)):
		return
	var pos := Vector2(ship.get("pos", Vector2.ZERO))
	var hdg := float(ship.get("facing", 0.0))
	if tactical_audio != null:
		tactical_audio.play("qship_unmask", pos, 1.15)
	if not _is_hostile(ship):
		_chatter_emit("qship_unmasked", ship, {"force": true})
	if vector_vfx != null:
		vector_vfx.spawn_qship_unmask_flash(pos, hdg)
	var real_n := str(res.get("name", "HMS Wayfarer"))
	var disg_n := str(res.get("disguise_name", "MV Wayfarer"))
	if bool(res.get("surprise", false)):
		if not _is_hostile(ship):
			hostile_morale_shock += 14.0
		var enemies_arr := hostiles if not _is_hostile(ship) else friendlies
		var shocked_names := PackedStringArray()
		for e_item in enemies_arr:
			var e: Dictionary = e_item
			if not bool(e.get("alive", false)) or bool(e.get("withdrawn", false)):
				continue
			if pos.distance_to(Vector2(e.get("pos", Vector2.ZERO))) <= QShipOpsType.SHOCK_RANGE:
				e["stamina"] = maxf(0.0, _stamina(e) - 18.0)
				_flash(e, "SHOCK!")
				shocked_names.append(_shown_name(e))
		var shock_note := (" Crew shock on %s!" % ", ".join(shocked_names)) if not shocked_names.is_empty() else ""
		_log("[color=#ffcf40][b]Q-SHIP UNMASKED![/b] %s jettisons false hull panels — revealing warship [b]%s[/b]! SURPRISE ALPHA-STRIKE active (-2 MQL, +25%% damage this cycle)!%s[/color]" % [disg_n, real_n, shock_note])
		_flash(ship, "UNMASKED!")
	else:
		var who_s := spotter_name if spotter_name != "" else "An enemy ship"
		_log("[color=orange]COVER BLOWN! %s closed within 8 hexes and penetrated %s's disguise — %s unmasks without surprise bonus![/color]" % [who_s, disg_n, real_n])
		_flash(ship, "COVER BLOWN!")
	last_ship_card_sig = ""
	_refresh_lac_controls()
	_update_status()
	queue_redraw()


func _step_qship_scans() -> void:
	for s_item in fleet:
		var s: Dictionary = s_item
		if not bool(s.get("alive", false)) or not QShipOpsType.is_disguised(s):
			continue
		var enemies_arr := hostiles if not _is_hostile(s) else friendlies
		var spotter := QShipOpsType.check_close_scan_reveal(s, enemies_arr)
		if not spotter.is_empty():
			_trigger_qship_unmask(s, "scanned", _shown_name(spotter))


func _ai_qship_bait_override() -> void:
	# Enemy raiders mistaking a disguised Q-Ship for a helpless freighter charge aggressively
	# straight into close boarding range (<= 14 hexes) instead of hanging back at long range.
	for ai_item in hostiles:
		var ai: Dictionary = ai_item
		if not bool(ai.get("alive", false)) or bool(ai.get("withdrawing", false)) or bool(ai.get("ai_withdraw", false)):
			continue
		var target := _target_of(ai)
		if target.is_empty() or not QShipOpsType.is_disguised(target):
			continue
		var believed := _ai_believed_pos(target)
		var dist := Vector2(ai.get("pos", Vector2.ZERO)).distance_to(believed)
		if dist > QShipOpsType.RAIDER_BOARD_CLOSE_RANGE:
			ai["plan_facing"] = (believed - Vector2(ai["pos"])).angle()
			ai["plan_thrust"] = 1.0
			ai["coast"] = false
			if dist > 28.0:
				ai["ai_fire_plan"] = []


func _spawn_lac_squadron(carrier: Dictionary, wing: Dictionary, seq: int, slot_idx: int, batch_n: int) -> Dictionary:
	var cid := str(wing.get("class_id", "basic_lac"))
	var path := deployment_ops._resolve_ship_path(cid)
	var cpos := Vector2(carrier.get("pos", Vector2.ZERO))
	var cface := float(carrier.get("facing", 0.0))
	var spread := (float(slot_idx) - float(batch_n - 1) * 0.5) * 2.2
	var spawn_pos := cpos + Vector2(2.6, spread).rotated(cface)
	var sq := _make_ship(path, spawn_pos, cface)
	var side_s := str(carrier.get("side", "friendly"))
	sq["side"] = side_s
	sq["slot"] = fleet.size()
	sq["id"] = "%s_lac_%d" % [str(carrier.get("id", "clac")), seq]
	sq["class_id"] = cid
	sq["is_lac_squadron"] = true
	sq["lac_parent_id"] = str(carrier.get("id", ""))
	sq["vel"] = Vector2(carrier.get("vel", Vector2.ZERO)) + Vector2.from_angle(cface) * 0.9
	var cmax := maxi(1, int(sq.get("craft_max", 6)))
	var ca := clampi(int(wing.get("craft_alive", cmax)), 1, cmax)
	sq["craft_alive"] = ca
	if ca < cmax:
		sq["hull"] = maxi(1, roundi(float(sq["hull_max"]) * float(ca) / float(cmax)))
	var mpct := clampf(float(wing.get("mag_pct", 100.0)), 0.0, 100.0)
	if mpct < 99.9 and int(sq["magazine_max"]) > 0:
		var mscale := mpct / 100.0
		sq["magazine"] = maxi(0, roundi(float(sq["magazine_max"]) * mscale))
		for mk in (sq.get("mount_mags", {}) as Dictionary).keys():
			sq["mount_mags"][mk] = maxi(0, roundi(float(sq["mount_mags"][mk]) * mscale))
	_roll_grades(sq, {})
	sq["alert"] = "action"
	sq["stamina"] = 100.0
	sq["ping_queued"] = false
	sq["last_ping_t"] = -1000.0
	sq["probes_left"] = 0
	sq["probe_queued"] = false
	sq["fire_queued"] = false
	sq["fire_target_id"] = ""
	sq["sats_left"] = 0
	sq["sat_queued"] = false
	sq["mines_left"] = 0
	sq["mine_queued"] = false
	sq["marines_aboard"] = 0
	sq["craft_left"] = 0
	sq["defenders_left"] = -1.0
	sq["board_queued"] = false
	sq["board_target_id"] = ""
	sq["captured"] = false
	SilentRunningType.reset(sq)
	StealthType.reset(sq)
	sq["sidewalls_down"] = false
	var sq_fac := _side_faction(side_s == "hostile")
	sq["captain"] = {"name": CampaignStateType.random_name(sq_fac), "personality": OfficerPersonalityType.pick(damage_rng.randi_range(1, OfficerPersonalityType.total_weight())), "known": side_s == "friendly", "casualty": ""}
	var offs := {}
	for role in GRADE_ROLES:
		var rg := _grade(sq, role)
		var ro := CampaignStateType.new_officer(rg, sq_fac)
		ro["casualty"] = ""
		if role != "CREW":
			ro["traits"] = OfficerTraitsType.roll_starting_traits(role, rg, damage_rng)
		offs[role] = ro
	sq["officers"] = offs
	sq["traits"] = []
	sq["name"] = "%s-%d" % [str(sq.get("name", "LAC Sqn")), seq]
	fleet.append(sq)
	if side_s == "friendly":
		friendlies.append(sq)
	else:
		hostiles.append(sq)
	ship_index[str(sq["id"])] = sq
	trails[str(sq["id"])] = []
	return sq


func _refresh_lac_controls() -> void:
	if lac_box == null or lac_launch_btn == null or lac_recover_btn == null:
		return
	var act: Dictionary = _active_friendly()
	var is_clac: bool = not act.is_empty() and bool(act.get("alive", false)) and bool(act.get("clac_carrier", false))
	lac_box.visible = is_clac
	if not is_clac:
		return
	var emb_n: int = (act.get("lac_embarked", []) as Array).size()
	var dep_n: int = lac_ops.deployed_count(act) if lac_ops != null else 0
	var rtb_n: int = lac_ops.recalled_count(act) if lac_ops != null else 0
	var bmax: int = int(act.get("lac_bays_max", 6))
	var rate: int = lac_ops.effective_launch_rate(act) if lac_ops != null else 0
	var q_sealed: bool = QShipOpsType.is_disguised(act)
	var can_act: bool = (state == "plan") and rate > 0 and not q_sealed
	if lac_doctrine_option != null:
		var doc_idx: int = LacOpsType.WING_DOCTRINES.find(LacOpsType.wing_doctrine(act))
		if doc_idx >= 0 and lac_doctrine_option.selected != doc_idx:
			lac_doctrine_option.select(doc_idx)
		lac_doctrine_option.disabled = (state != "plan")
	if q_sealed:
		lac_launch_btn.text = "LAC Bays Sealed (%d)" % emb_n
		lac_launch_btn.disabled = true
		lac_launch_btn.tooltip_text = "Concealed LAC bays are sealed behind false merchant hull panels while disguised. Click Unmask Q-Ship first."
	else:
		lac_launch_btn.text = "Launch LACs (%d/%d)" % [mini(emb_n, rate), emb_n]
		lac_launch_btn.disabled = not can_act or emb_n <= 0
		lac_launch_btn.tooltip_text = "Launch up to this carrier's launch rate of embarked 6-craft LAC squadrons under the active Wing Doctrine."
	if lac_recall_btn != null:
		var is_recalling: bool = bool(act.get("lac_rtb", false)) or (dep_n > 0 and rtb_n >= dep_n)
		lac_recall_btn.text = "Cancel RTB (%d)" % rtb_n if is_recalling else ("Recall Wing (%d)" % dep_n if dep_n > 0 else "Recall Wing")
		lac_recall_btn.disabled = (state != "plan") or dep_n <= 0
	var cpos := Vector2(act.get("pos", Vector2.ZERO))
	var rec_r2 := LacOpsType.RECOVERY_RANGE_HEX * LacOpsType.RECOVERY_RANGE_HEX
	var near_n := 0
	for f_item in friendlies:
		var f: Dictionary = f_item
		if bool(f.get("alive", false)) and bool(f.get("is_lac_squadron", false)):
			if cpos.distance_squared_to(Vector2(f.get("pos", Vector2.ZERO))) <= rec_r2:
				near_n += 1
	lac_recover_btn.text = "Recover (%d)" % near_n if near_n > 0 else "Recover LACs"
	lac_recover_btn.disabled = not can_act or near_n <= 0 or emb_n >= bmax


func _on_lac_doctrine_selected(idx: int) -> void:
	if state != "plan" or lac_ops == null:
		return
	var act: Dictionary = _active_friendly()
	if act.is_empty() or not bool(act.get("clac_carrier", false)):
		return
	var doc: String = str(LacOpsType.WING_DOCTRINES[clampi(idx, 0, LacOpsType.WING_DOCTRINES.size() - 1)])
	lac_ops.set_wing_doctrine(act, doc)
	_update_status()
	queue_redraw()


func _on_launch_lacs_pressed() -> void:
	if state != "plan" or lac_ops == null:
		return
	var act: Dictionary = _active_friendly()
	if act.is_empty() or not bool(act.get("clac_carrier", false)):
		return
	var n_launched: int = lac_ops.launch_squadrons(act)
	if n_launched > 0:
		_update_status()
		queue_redraw()


func _on_recall_lacs_pressed() -> void:
	if state != "plan" or lac_ops == null:
		return
	var act: Dictionary = _active_friendly()
	if act.is_empty() or not bool(act.get("clac_carrier", false)):
		return
	lac_ops.toggle_wing_recall(act)
	_update_status()
	queue_redraw()


func _on_recover_lacs_pressed() -> void:
	if state != "plan" or lac_ops == null:
		return
	var act: Dictionary = _active_friendly()
	if act.is_empty() or not bool(act.get("clac_carrier", false)):
		return
	var n_rec: int = lac_ops.recover_squadrons(act)
	if n_rec > 0:
		_update_status()
		queue_redraw()


func _refresh_pod_controls() -> void:
	if pod_box == null or pod_spin == null or pod_roll_btn == null:
		return
	var act: Dictionary = _active_friendly()
	var is_pod_ship: bool = not act.is_empty() and bool(act.get("pod_layer", false))
	var sel_ids: Array = _selected_friendly_keys()
	var staged: Dictionary = pod_ops.staged_pod_summary("friendly", sel_ids) if pod_ops != null else {"pods": 0, "missiles": 0, "fleet_pods": 0, "fleet_missiles": 0, "stationary_pods": 0}
	var sel_staged: int = int(staged.get("pods", 0))
	var fleet_staged: int = int(staged.get("fleet_pods", 0))
	var show_box: bool = is_pod_ship or fleet_staged > 0
	pod_box.visible = show_box
	if not show_box:
		return
	pod_spin.visible = is_pod_ship
	if pod_hold_check != null:
		pod_hold_check.visible = is_pod_ship
	if pod_auto_check != null:
		pod_auto_check.visible = is_pod_ship
	pod_roll_btn.visible = is_pod_ship
	if is_pod_ship:
		var chosen_mt: String = _selected_missile_type()
		var avail: int = pod_ops.available_pods_to_queue(act, chosen_mt) if pod_ops != null else 0
		var max_v: int = maxi(1, avail)
		pod_spin.max_value = float(max_v)
		var act_id: String = str(act.get("id", ""))
		if act_id != _pod_ui_ship_id:
			_pod_ui_ship_id = act_id
			pod_spin.set_value_no_signal(float(max_v))
		elif int(pod_spin.value) > max_v:
			pod_spin.set_value_no_signal(float(max_v))
		elif int(pod_spin.value) < 1:
			pod_spin.set_value_no_signal(1.0)
		var grp_pod_ships: int = 0
		var grp_pod_total: int = 0
		var n_sel: int = mini(int(pod_spin.value), avail)
		for ge_item in _launch_group_ships():
			var gsh: Dictionary = (ge_item as Dictionary)["ship"]
			if bool(gsh.get("pod_layer", false)) and bool(gsh.get("alive", false)):
				grp_pod_ships += 1
				var ga: int = pod_ops.available_pods_to_queue(gsh, chosen_mt) if pod_ops != null else 0
				grp_pod_total += mini(int(pod_spin.value), ga)
		pod_spin.suffix = " /ship" if grp_pod_ships > 1 else " pods"
		var mpp: int = maxi(1, int(act.get("missiles_per_pod", 10)))
		var hold_on: bool = pod_hold_check != null and pod_hold_check.button_pressed
		var auto_on: bool = bool(act.get("auto_roll_pods", false))
		if pod_auto_check != null:
			pod_auto_check.set_pressed_no_signal(auto_on)
			pod_auto_check.disabled = replay_mode or not bool(act.get("alive", false))
			if auto_on:
				pod_auto_check.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0))
			else:
				pod_auto_check.remove_theme_color_override("font_color")
		pod_roll_btn.text = "Roll Hold" if hold_on else "Roll Pods"
		pod_roll_btn.disabled = replay_mode or state != "plan" or not bool(act.get("alive", false)) or (grp_pod_total <= 0 and avail <= 0)
		pod_spin.editable = not pod_roll_btn.disabled
		var group_note: String = ("Group total: %d pods (%d missiles) across %d pod-layers.\n" % [grp_pod_total, grp_pod_total * mpp, grp_pod_ships]) if grp_pod_ships > 1 else ""
		if hold_on:
			var spd_now: float = Vector2(act.get("vel", Vector2.ZERO)).length()
			var drift_hint: String = "Ship is STOPPED -> pods will form a stationary stealth minefield!" if spd_now < PodOpsType.MINEFIELD_STOP_SPEED else ("Ship speed %.1f hx/s -> pods will coast along your current momentum & heading." % spd_now)
			pod_roll_btn.tooltip_text = "Roll %d pod%s/ship (%d missiles) COLD at T+%.1f s — stays silent until you click Ignite Pods.\n%s%s\nThis ship's roll rate: %d / %d per turn (%d pods left)." % [
				n_sel, "" if n_sel == 1 else "s", n_sel * mpp, float(time_slider.value), group_note, drift_hint,
				avail, int(act.get("pod_roll_rate", 0)), int(act.get("pods_left", 0))
			]
		else:
			pod_roll_btn.tooltip_text = "Roll %d pod%s/ship (%d missiles) at T+%.1f s (timed auto-ignite +%.1f s).\n%sThis ship's roll rate: %d / %d per turn (%d pods left)." % [
				n_sel, "" if n_sel == 1 else "s", n_sel * mpp, float(time_slider.value), float(activation_spin.value), group_note,
				avail, int(act.get("pod_roll_rate", 0)), int(act.get("pods_left", 0))
			]
	if pod_ignite_btn != null:
		pod_ignite_btn.visible = fleet_staged > 0
		if fleet_staged > 0:
			var use_all: bool = sel_staged <= 0
			var show_p: int = fleet_staged if use_all else sel_staged
			var show_m: int = int(staged.get("fleet_missiles", 0)) if use_all else int(staged.get("missiles", 0))
			pod_ignite_btn.text = ("Ignite All (%d / %d)" % [show_p, show_m]) if use_all else ("Ignite (%d / %d)" % [show_p, show_m])
			pod_ignite_btn.disabled = replay_mode or (state != "plan" and state != "exec" and state != "pause")
			var scope_tip := "ALL %d fleet staged pods (%d missiles)" % [fleet_staged, int(staged.get("fleet_missiles", 0))] if use_all else "%d staged pods (%d missiles) from selected ship(s) — hold Shift/Cmd/Ctrl to ignite ALL %d fleet pods" % [sel_staged, int(staged.get("missiles", 0)), fleet_staged]
			pod_ignite_btn.tooltip_text = "Ignite %s onto your current target!\nIn Plan mode: queues ignition at T+%.1f s. In Exec/Pause mode: ignites immediately!" % [scope_tip, float(time_slider.value)]


func _on_roll_pods_pressed() -> void:
	if pod_ops == null or state != "plan" or not bool(_active_friendly().get("alive", false)):
		return
	if pod_spin != null:
		pod_spin.apply()
	if activation_spin != null:
		activation_spin.apply()
	if impact_delay_spin != null:
		impact_delay_spin.apply()
	var entries: Array = _launch_group_ships()
	if entries.is_empty():
		return
	var hold_on: bool = pod_hold_check != null and pod_hold_check.button_pressed
	var chosen_mt: String = _selected_missile_type()
	var roll_t: float = float(time_slider.value)
	var req_pods: int = maxi(1, int(pod_spin.value))
	var queued_ships: int = 0
	var total_pods: int = 0
	for entry_item in entries:
		var entry: Dictionary = entry_item
		var sh: Dictionary = entry["ship"]
		if not bool(sh.get("pod_layer", false)) or not bool(sh.get("alive", false)):
			continue
		var tgt: Dictionary = _target_of(sh)
		if tgt.is_empty():
			tgt = _nearest_enemy(sh, false, true)
		if not hold_on and tgt.is_empty():
			continue
		var ig_delay: float = float(activation_spin.value)
		if not hold_on and sync_mode_option != null and sync_mode_option.selected == 1 and not tgt.is_empty():
			var dist_p: float = Vector2(sh["pos"]).distance_to(Vector2(tgt["pos"]))
			var flight_s: float = dist_p / MISSILE_SPEED
			ig_delay = maxf(0.5, float(impact_delay_spin.value) - roll_t - flight_s)
		var avail_s: int = pod_ops.available_pods_to_queue(sh, chosen_mt)
		var want_s: int = mini(req_pods, avail_s)
		if want_s <= 0:
			continue
		var ord: Dictionary = pod_ops.queue_pod_roll(sh, tgt, want_s, chosen_mt, roll_t, ig_delay, 0, hold_on)
		if not ord.is_empty():
			queued_ships += 1
			total_pods += int(ord["count"])
	if queued_ships > 0:
		var mpp_a: int = maxi(1, int(_active_friendly().get("missiles_per_pod", 10)))
		if hold_on:
			_log("[color=#70e8ff]Queued COLD pod roll (HOLD): %d pod%s (%d %s missiles) across %d ship%s at T+%.1f s — will wait silently until Ignite Pods is ordered.[/color]" % [
				total_pods, "" if total_pods == 1 else "s", total_pods * mpp_a,
				MissileTypesType.display_name(chosen_mt), queued_ships, "" if queued_ships == 1 else "s", roll_t
			])
		else:
			_log("[color=#70e8ff]Queued pod roll: %d pod%s (%d %s missiles) across %d ship%s at T+%.1f s (activate +%.1f s).[/color]" % [
				total_pods, "" if total_pods == 1 else "s", total_pods * mpp_a,
				MissileTypesType.display_name(chosen_mt), queued_ships, "" if queued_ships == 1 else "s",
				roll_t, float(activation_spin.value)
			])
	else:
		_log("[color=orange]Cannot queue pod roll: no available pods, roll rate, or %s missile stock remaining this cycle.[/color]" % MissileTypesType.display_name(chosen_mt))
	_update_status()
	queue_redraw()


func _on_auto_roll_pods_toggled(on: bool) -> void:
	var hold_on: bool = pod_hold_check != null and pod_hold_check.button_pressed
	var chosen_mt: String = _selected_missile_type()
	var targets: Array = _posture_ships()
	var affected: int = 0
	for sh_item in targets:
		var sh: Dictionary = sh_item
		if not bool(sh.get("pod_layer", false)) or not bool(sh.get("alive", false)):
			continue
		sh["auto_roll_pods"] = on
		sh["auto_roll_hold"] = hold_on
		sh["auto_roll_mt"] = chosen_mt
		affected += 1
	if affected > 0:
		if on:
			var mode_lbl: String = "COLD (Hold)" if hold_on else "timed auto-ignite"
			_log("[color=#70e8ff]Auto-Roll Pods ON (%s, %s) for %d ship%s — will roll max pods every turn.[/color]" % [mode_lbl, MissileTypesType.display_name(chosen_mt), affected, "" if affected == 1 else "s"])
		else:
			_log("[color=#9aa8b8]Auto-Roll Pods OFF for %d ship%s.[/color]" % [affected, "" if affected == 1 else "s"])
	_refresh_pod_controls()
	_update_status()


func _auto_roll_friendly_pods() -> void:
	if pod_ops == null:
		return
	var queued_ships: int = 0
	var total_pods: int = 0
	var total_msl: int = 0
	var hold_cnt: int = 0
	for s_item in friendlies:
		var sh: Dictionary = s_item
		if not bool(sh.get("alive", false)) or not bool(sh.get("pod_layer", false)) or not bool(sh.get("auto_roll_pods", false)):
			continue
		var hold_on: bool = bool(sh.get("auto_roll_hold", true))
		var chosen_mt: String = str(sh.get("auto_roll_mt", "standard"))
		var avail_s: int = pod_ops.available_pods_to_queue(sh, chosen_mt)
		if avail_s <= 0:
			continue
		var tgt: Dictionary = _target_of(sh)
		if tgt.is_empty():
			tgt = _nearest_enemy(sh, false, true)
		if not hold_on and tgt.is_empty():
			continue
		var ig_delay: float = float(activation_spin.value) if activation_spin != null else 10.0
		var ord: Dictionary = pod_ops.queue_pod_roll(sh, tgt, avail_s, chosen_mt, 0.0, ig_delay, 0, hold_on)
		if not ord.is_empty():
			queued_ships += 1
			var cnt: int = int(ord.get("count", 0))
			total_pods += cnt
			total_msl += cnt * maxi(1, int(sh.get("missiles_per_pod", 10)))
			if hold_on:
				hold_cnt += 1
	if queued_ships > 0:
		var tag: String = "COLD (Hold)" if hold_cnt == queued_ships else ("timed" if hold_cnt == 0 else "mixed Hold/timed")
		_log("[color=#70e8ff]Auto-Roll Pods: rolling %d pod%s (%d missiles, %s) across %d ship%s.[/color]" % [
			total_pods, "" if total_pods == 1 else "s", total_msl, tag, queued_ships, "" if queued_ships == 1 else "s"
		])


func _on_ignite_pods_pressed() -> void:
	if pod_ops == null or (state != "plan" and state != "exec" and state != "pause"):
		return
	var sel_ids: Array = _selected_friendly_keys()
	var staged: Dictionary = pod_ops.staged_pod_summary("friendly", sel_ids)
	var fleet_staged: int = int(staged.get("fleet_pods", 0))
	if fleet_staged <= 0:
		_log("No staged cold pods waiting in space.")
		return
	var force_all: bool = Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META) or int(staged.get("pods", 0)) <= 0
	var act: Dictionary = _active_friendly()
	var tgt: Dictionary = _target_of(act) if not act.is_empty() else {}
	if tgt.is_empty() and not act.is_empty():
		tgt = _nearest_enemy(act, false, true)
	if tgt.is_empty():
		for eh in hostiles:
			if bool((eh as Dictionary).get("alive", false)):
				tgt = eh
				break
	if tgt.is_empty():
		_log("[color=orange]Cannot ignite staged pods: no living enemy target.[/color]")
		return
	if state == "exec" or state == "pause":
		var fired_n: int = pod_ops.ignite_staged_pods_now("friendly", sel_ids, tgt, force_all)
		if fired_n > 0:
			_log("[color=#ffe070]COMMAND IGNITION! %d staged pod%s firing on %s![/color]" % [fired_n, "" if fired_n == 1 else "s", _shown_name(tgt)])
	else:
		var ig_t: float = float(time_slider.value)
		var ord: Dictionary = pod_ops.queue_pod_ignition("friendly", sel_ids, tgt, ig_t, force_all)
		if not ord.is_empty():
			var sc_txt := "all fleet" if force_all else "selected"
			_log("[color=#ffe070]Queued pod ignition at T+%.1f s: %d pod%s (%d missiles, %s) -> %s.[/color]" % [
				ig_t, int(ord["pods"]), "" if int(ord["pods"]) == 1 else "s", int(ord["missiles"]), sc_txt, _shown_name(tgt)])
	_update_status()
	queue_redraw()


func _estimate(shooter: Dictionary, target: Dictionary, n: int) -> Dictionary:
	# Planning aid: the expected result using the typical 2d10- roll (3).
	var r := int(round(shooter["pos"].distance_to(target["pos"])))
	var mql := maxi(1, _launch_mql(shooter, r) - int(shooter["intel"]))
	var from_point := Vector2(shooter["pos"])
	var on_wedge := DamageResolverType.is_wedge_hit(target, from_point)
	var left := n
	var tgt_fouled := _sensors_fouled(target)
	var ecm_str := DefenseResolverType.ecm_strength(target, _grade(target, "EWO"), _alert_mod(target))
	ecm_str = maxi(0, ecm_str + DefenseResolverType.ew_ecm_mod(target))
	if tgt_fouled:
		ecm_str = maxi(0, ecm_str + MissileTypesType.EW_FOUL_ECM_PENALTY)
	left -= DefenseResolverType.ecm_kills(ecm_rows, left, mql + 3 + (12 if on_wedge else ecm_str))
	if not on_wedge:
		left -= DefenseResolverType.active_kills(active_rows, left, _cm_probable(target, float(AI_CM_SHARE)), mql + 3)
	var est_pd_mount := DefenseResolverType.pd_mount_for(target, from_point, on_wedge)
	var est_pd_power := DefenseResolverType.mount_pd_power(target, est_pd_mount, _grade(target, "ATO"))
	if est_pd_power > 0.0:
		est_pd_power += maxf(0.0, float(strategic_bridge_ops._active_admiral_for(target).get("pd_bonus", 0.0)))
		if tgt_fouled:
			est_pd_power = maxf(0.1, est_pd_power * MissileTypesType.EW_FOUL_PD_MULT)
	var pd_kills := DefenseResolverType.active_kills(active_rows, left, est_pd_power, mql + 3 + _alert_mod(target))
	left -= floori(float(pd_kills) / 2.0) if on_wedge else pd_kills
	left = maxi(0, left)
	# Of the missiles that hit, how many are likely to get through the sidewall or end armor.
	var pen := DamageResolverType.expected_penetration(target, int(shooter["missile_size"]), from_point)
	var through := int(round(float(left) * float(pen["chance"])))
	return {"range": r, "mql": mql, "hits": left, "through": through, "side": str(pen["side"]),
		"chance": float(pen["chance"]), "wedge": on_wedge}


# Build 99 (Option B): EW / Jammer salvo bursts at 14 hexes, fouling enemy sensors for 15 s
# (+25% CM lock loss via CmPlanner) and immediately disrupting enemy CM arrays inside the bubble.
func _detonate_ew_salvo(m: Dictionary) -> void:
	salvo_ops._detonate_ew_salvo(m)


func _resolve_salvo(m: Dictionary) -> void:
	salvo_ops._resolve_salvo(m)


# Build 107: beam combat logic extracted to scripts/combat/beam_ops.gd.
func _beam_values(text: String) -> Array:
	return BeamOpsType.beam_values(text)


func _beam_reach(sh: Dictionary) -> int:
	return BeamOpsType.beam_reach(sh)


func _flash(target: Dictionary, text: String) -> void:
	flash.append({"pos": target["pos"], "text": text, "age": 0.0})


func _try_fire_beams(shooter: Dictionary, target: Dictionary) -> void:
	if beam_ops == null:
		return
	var reach := BeamOpsType.beam_reach(shooter)
	if reach > 0 and StealthType.weapons_on(shooter) and float(shooter.get("beam_ready_at", 0.0)) <= game_time and Vector2(shooter["pos"]).distance_to(Vector2(target["pos"])) <= float(reach) + 0.5:
		if QShipOpsType.is_disguised(shooter):
			_trigger_qship_unmask(shooter, "beam_fire")
	var alpha_m := QShipOpsType.alpha_damage_mult(shooter)
	if alpha_m > 1.001:
		var had_tech := shooter.has("strategic_tech")
		var prev_tech: Dictionary = (shooter["strategic_tech"] as Dictionary).duplicate(true) if had_tech and typeof(shooter["strategic_tech"]) == TYPE_DICTIONARY else {}
		var tmp_tech: Dictionary = prev_tech.duplicate(true)
		var base_bonus := int(tmp_tech.get("beam_bonus", 0))
		tmp_tech["beam_bonus"] = base_bonus + maxi(2, roundi(8.0 * (alpha_m - 1.0)))
		shooter["strategic_tech"] = tmp_tech
		beam_ops.try_fire_beams(shooter, target)
		if had_tech:
			shooter["strategic_tech"] = prev_tech
		else:
			shooter.erase("strategic_tech")
	else:
		beam_ops.try_fire_beams(shooter, target)


func _fire_beams(shooter: Dictionary, target: Dictionary) -> void:
	if beam_ops == null:
		return
	if QShipOpsType.is_disguised(shooter):
		_trigger_qship_unmask(shooter, "beam_fire")
	var alpha_m := QShipOpsType.alpha_damage_mult(shooter)
	if alpha_m > 1.001:
		var had_tech := shooter.has("strategic_tech")
		var prev_tech: Dictionary = (shooter["strategic_tech"] as Dictionary).duplicate(true) if had_tech and typeof(shooter["strategic_tech"]) == TYPE_DICTIONARY else {}
		var tmp_tech: Dictionary = prev_tech.duplicate(true)
		var base_bonus := int(tmp_tech.get("beam_bonus", 0))
		tmp_tech["beam_bonus"] = base_bonus + maxi(2, roundi(8.0 * (alpha_m - 1.0)))
		shooter["strategic_tech"] = tmp_tech
		beam_ops.fire_beams(shooter, target)
		if had_tech:
			shooter["strategic_tech"] = prev_tech
		else:
			shooter.erase("strategic_tech")
	else:
		beam_ops.fire_beams(shooter, target)


# One readable summary of a damage result from DamageResolver.
func _log_damage(target: Dictionary, result: Dictionary, location_text: String) -> void:
	if str(result["side"]) == "wedge":
		_log("  The wedge stops every beam.")
		return
	if str(result.get("model", "")) == "book":
		var leak_n := int(result.get("leaked", 0))
		var leak_note := " (%d leaked around sidewall!)" % leak_n if leak_n > 0 else ""
		_log("  %d penetrated, %d deflected by the %s sidewall/armor%s. %d hull boxes, %d SI hits. Hit: %s." % [
			int(result["penetrated"]), int(result["deflected"]), str(result["side"]), leak_note,
			int(result["hull_damage"]), int(result["si_hits"]), location_text])
		var cascades := int(result.get("core_cascades", 0))
		if cascades > 0:
			var c_locs: PackedStringArray = result.get("cascade_locations", PackedStringArray())
			var c_txt := ", ".join(c_locs) if not c_locs.is_empty() else "no core systems in rolled column"
			_log("[color=#ffaa55]  SI Core Cascade (C6.4212, x%d): %s.[/color]" % [cascades, c_txt])
	else:
		_log("  %d core, %d weapon, %d magazine hits. %d hull boxes. Hit: %s." % [
			int(result["core_hits"]), int(result["weapon_hits"]), int(result["magazine_hits"]),
			int(result["hull_damage"]), location_text])
	var lost_tubes: PackedStringArray = result["tubes_destroyed"]
	var lost_beams: PackedStringArray = result["beams_destroyed"]
	if not lost_tubes.is_empty() or not lost_beams.is_empty() or int(result["magazine_lost"]) > 0 or int(result["sidewall_lost"]) > 0:
		var mount := str(result["facing_mount"]) if str(result["facing_mount"]) != "" else "unknown mount"
		_log("  %s: tubes lost %s; beams lost %s; magazine lost %d; sidewall boxes lost %d." % [
			mount, ", ".join(lost_tubes) if not lost_tubes.is_empty() else "none",
			", ".join(lost_beams) if not lost_beams.is_empty() else "none",
			int(result["magazine_lost"]), int(result["sidewall_lost"])])
	var pod_hits: int = int(result.get("pod_bays_hit", 0))
	if pod_hits > 0:
		_log("[color=#ffaa55]  Pod bay damaged (-%d roll rate; now %d/cyc).[/color]" % [pod_hits, int(target.get("pod_roll_rate", 0))])
	if bool(result["exploded"]):
		# The book's SI "explodes" result destroys the ship; whether the wreck blows up is the
		# separate explosion roll (Build 71), so the card and log only say EXPLODED for a real blast.
		target["exploded"] = false
		_log("[color=red]  %s fails a structural integrity check and breaks up![/color]" % _shown_name(target))
	elif bool(result["destroyed"]):
		_log("[color=red]  %s's structure fails completely.[/color]" % _shown_name(target))
	elif bool(target.get("alive", false)) and ShipExplosionType.reactor_breach(_health_fraction(target), int(result["core_hits"]), damage_rng):
		# Build 70: a badly hurt ship hit in its core can lose its fusion plant.
		target["destroyed"] = true
		target["reactor_breach"] = true
		_record_event("reactor_breach", {"ship_id": str(target["id"])})
		_log("[color=red]  %s's fusion plant breaches![/color]" % _shown_name(target))
	# Build 97: Bridge & Flag Bridge hits can wound or kill commanding and station officers (both sides).
	if bool(target.get("alive", false)) and not bool(result.get("destroyed", false)):
		if not _is_hostile(target):
			var sw_lost := int(result.get("sidewall_lost", 0))
			if sw_lost > 0:
				var sw_side := str(result.get("side", "Port")).capitalize()
				_chatter_emit("sidewall_down", target, {"side": sw_side})
			var dmg_hull := int(result.get("hull_damage", 0))
			if dmg_hull > 0:
				var hp_pct := roundi(100.0 * float(target.get("hull", 0)) / maxf(1.0, float(target.get("hull_max", 1))))
				var t_sid := str(target.get("id", ""))
				var prev_stage := int(chatter_hull_stage.get(t_sid, 0))
				var cur_stage := 2 if hp_pct <= 35 else (1 if hp_pct <= 66 else 0)
				if cur_stage > prev_stage or dmg_hull >= maxi(3, int(target.get("hull_max", 10)) / 5):
					chatter_hull_stage[t_sid] = maxi(prev_stage, cur_stage)
					_chatter_emit("damage_heavy", target, {"hull_pct": hp_pct})
				if hp_pct <= 55 or (sw_lost > 0 and hp_pct <= 75):
					_trigger_command_moment(target, "command_rally", {"hull_pct": hp_pct})
			var locs_c: PackedStringArray = result.get("locations", PackedStringArray())
			if locs_c.has("imp") or locs_c.has("brg") or locs_c.has("flg"):
				var sys_lbl := "Bridge" if (locs_c.has("brg") or locs_c.has("flg")) else "Impeller drive"
				_chatter_emit("system_crippled", target, {"system": sys_lbl})
		var brg_n := 0
		var flg_n := 0
		for loc_code in result.get("locations", PackedStringArray()):
			if str(loc_code) == "brg":
				brg_n += 1
			elif str(loc_code) == "flg":
				flg_n += 1
		if brg_n > 0 or flg_n > 0:
			_check_bridge_casualties(target, brg_n, flg_n)


# Build 97: resolve bridge-hit officer casualties and live command-chain succession.
func _check_bridge_casualties(ship: Dictionary, brg_hits: int, flg_hits: int) -> void:
	if not _is_hostile(ship) and (brg_hits + flg_hits) > 0:
		_push_tactical_alert("bridge_hit", "BRIDGE HIT: %s" % _shown_name(ship), Vector2(ship.get("pos", Vector2.ZERO)), str(ship.get("id", "")))
	var hits := OfficerTraitsType.roll_bridge_casualties(brg_hits, flg_hits, damage_rng)
	if hits.is_empty():
		return
	var hostile_s := _is_hostile(ship)
	var side_ships: Array = hostiles if hostile_s else friendlies
	for hit in hits:
		var role: String = str(hit["role"])
		var status: String = str(hit["status"])
		var verb := "killed on the bridge" if status == "kia" else "wounded on the bridge"
		if role == "CO":
			var cap: Dictionary = ship.get("captain", {})
			if cap.is_empty() or str(cap.get("casualty", "")) == "kia":
				continue
			var old_name := str(cap.get("name", "the commanding officer"))
			var old_rank := _captain_rank(ship, side_ships)
			var was_flag := str(_side_decider(side_ships).get("id", "")) == str(ship["id"])
			_record_event("officer_casualty", {"ship_id": str(ship["id"]), "role": "CO", "name": old_name, "status": status})
			if status == "kia":
				var xo_name := CampaignStateType.random_name(_side_faction(hostile_s))
				var xo_pers := OfficerPersonalityType.pick(damage_rng.randi_range(1, OfficerPersonalityType.total_weight()))
				ship["captain"] = {"name": xo_name, "personality": xo_pers, "casualty": "acting", "known": bool(cap.get("known", false))}
				if not hostile_s:
					var flag_note := " Flag command shifts to the acting commander." if was_flag else ""
					_log("[color=red]BRIDGE CASUALTY: %s %s aboard %s is %s! Acting CO %s (%s) takes the conn.%s[/color]" % [
						old_rank, old_name, ship["name"], verb, xo_name, OfficerPersonalityType.display_name(xo_pers), flag_note])
				elif contact_manager.is_currently_detected("friendly", str(ship["id"])):
					_log("[color=#80ff99]Bridge hit on %s: enemy command traffic briefly disrupts![/color]" % _shown_name(ship))
			else:
				cap["casualty"] = "wia"
				if not hostile_s:
					_log("[color=orange]BRIDGE CASUALTY: %s %s aboard %s is %s (command perk offline for this battle).[/color]" % [old_rank, old_name, ship["name"], verb])
		else:
			var off: Dictionary = wardroom_campaign_ops._officer(ship, role)
			if off.is_empty() or str(off.get("casualty", "")) != "":
				continue
			off["casualty"] = status
			var old_g := _grade(ship, role)
			var new_g := OfficerTraitsType.demote_one_step(old_g)
			(ship["grades"] as Dictionary)[role] = new_g
			_record_event("officer_casualty", {"ship_id": str(ship["id"]), "role": role, "name": str(off.get("name", role)), "status": status})
			if not hostile_s:
				_log("[color=%s]BRIDGE CASUALTY: %s's %s (%s) is %s! Deputy assumes post (effective grade: %s).[/color]" % [
					"red" if status == "kia" else "orange", ship["name"], OfficerTraitsType.role_title(role), str(off.get("name", "")), verb, GRADE_NAMES.get(new_g, new_g)])


# ---------- catastrophic explosions (Build 70, retuned Build 71, section 6e item 5) ----------
# Rules in combat/ship_explosion.gd. The blast is resolved after the destruction loop. Ships it
# destroys don't explode in turn.

# Build 99 / Build 366: launch drifting escape pods from a hulked, struck, or critical ship (at most once per ship).
func _launch_escape_pods(s: Dictionary, exploded: bool, reason_tag: String = "") -> void:
	if s.is_empty() or bool(s.get("pods_launched", false)):
		return
	s["pods_launched"] = true
	var tons := _ship_tons(s)
	var side_s := "hostile" if _is_hostile(s) else "friendly"
	var cluster := EscapePodsType.make_pod_cluster(str(s["id"]), str(s["name"]), side_s, Vector2(s["pos"]), Vector2(s["vel"]), tons, exploded, damage_rng)
	escape_pods.append(cluster)
	var pod_n: int = (cluster["pods"] as Array).size()
	_record_event("escape_pods", {"ship_id": str(s["id"]), "count": pod_n, "exploded": exploded})
	if not _is_hostile(s) or _detected_ship(s):
		var tail := (" " + reason_tag) if reason_tag != "" else (" before the wreck blows" if exploded else "")
		_log("[color=#ffd27a]%s launches %d escape pod%s into the void%s.[/color]" % [
			_shown_name(s), pod_n, "" if pod_n == 1 else "s", tail])


# Build 99 / Build 366: launch escape pods, debris fragments, and (when do_breakup is true) shatter the hull.
func _spawn_escape_pods_and_debris(s: Dictionary, exploded: bool, do_breakup: bool = true) -> void:
	var tons := _ship_tons(s)
	_launch_escape_pods(s, exploded)
	if do_breakup:
		if vector_vfx != null:
			vector_vfx.spawn_ship_breakup(s, _ship_color(s), exploded)
		if tactical_audio != null and not exploded and (not _is_hostile(s) or _detected_ship(s)):
			tactical_audio.play("ship_breakup", Vector2(s["pos"]), 1.1, 0.0, float(tons))
	var new_debris := EscapePodsType.make_debris(Vector2(s["pos"]), Vector2(s["vel"]), ShipSilhouetteType.heft(tons), exploded, damage_rng)
	debris_pieces.append_array(new_debris)
	if debris_pieces.size() > EscapePodsType.DEBRIS_CAP:
		debris_pieces = debris_pieces.slice(debris_pieces.size() - EscapePodsType.DEBRIS_CAP)


func _ship_explodes(s: Dictionary) -> void:
	s["exploded"] = true
	var tons := _ship_tons(s)
	var heft := ShipSilhouetteType.heft(tons)
	var why := "its fusion plant breaches" if bool(s.get("reactor_breach", false)) else "the wreck"
	_record_event("ship_exploded", {"ship_id": str(s["id"]), "name": str(s["name"]), "radius": ShipExplosionType.BLAST_RADIUS})
	_log("[color=#ff5a3c]%s explodes (%s)! Everything within %d hexes is hit by the blast.[/color]" % [_shown_name(s), why, int(ShipExplosionType.BLAST_RADIUS)])
	pending_blasts.append({"pos": Vector2(s["pos"]), "heft": heft, "source": s})
	explosion_effects.append({"pos": Vector2(s["pos"]), "age": 0.0, "duration": 1.8, "heft": heft})
	if vector_vfx != null:
		vector_vfx.trigger_ship_explosion(s, heft, bool(s.get("reactor_breach", false)), ShipExplosionType.BLAST_RADIUS)
	if tactical_audio != null:
		tactical_audio.play("ship_explode", Vector2(s["pos"]), clampf(0.95 + heft * 0.45, 0.95, 1.4), 0.0, float(tons))
	if tons >= 450000:
		if scenario_rt != null:
			scenario_rt.spawn_wreck_cloud(Vector2(s["pos"]), _shown_name(s))
		_music_battle_capital_lost_sec = 75.0
		_music_battle_capital_lost = true
		if music_manager != null:
			music_manager.play_stinger("capital_loss_hostile" if _is_hostile(s) else "capital_loss_friendly")
		if GameSettingsType.screen_shake_enabled() and not replay_mode and DisplayServer.get_name() != "headless" and last_px > 0.001:
			var exp_sp: Vector2 = last_mid_screen + (Vector2(s["pos"]) - last_mid_world) * last_px
			if Rect2(Vector2.ZERO, size).has_point(exp_sp):
				_hitstop_left = 0.07
				_zoom_pulse = 0.04


# Build 366: Beat 2 of catastrophic 3-beat ship death — detonation, UV hull shatter & blast wave.
func _complete_critical_detonation(s: Dictionary) -> void:
	s["going_critical"] = false
	_ship_explodes(s)
	_spawn_escape_pods_and_debris(s, true, true)


# Build 366: Advance Beat 1 critical reactor-breach countdowns so crews have time to eject escape pods.
func _step_critical_ships(dt: float) -> void:
	for s_v in fleet:
		var s: Dictionary = s_v as Dictionary
		if not bool(s.get("going_critical", false)):
			continue
		var next_t: float = float(s.get("critical_t", 0.0)) + dt
		s["critical_t"] = next_t
		var dur: float = maxf(0.2, float(s.get("critical_dur", 2.8)))
		if vector_vfx != null and next_t < dur:
			var prog: float = clampf(next_t / dur, 0.0, 1.0)
			vector_vfx.add_camera_trauma(dt * (0.08 + 0.18 * prog), Vector2(s["pos"]), 0.10)
		if next_t >= dur:
			_complete_critical_detonation(s)


func _process_destroyed_ships() -> void:
	for s in fleet:
		# Book damage kills through Structural Integrity (C6.421); the simple model still uses hull.
		var lost: bool = bool(s.get("destroyed", false)) or (int(s["hull"]) <= 0 and not bool(s.get("book_damage", false)))
		if s["alive"] and lost:
			var was_side_flag: bool = (str(s.get("id", "")) == str(_side_flagship(_is_hostile(s)).get("id", "")))
			s["alive"] = false
			s["overthrust"] = false
			s["destroyed_turn"] = turn
			battle_end_pending = not _any_alive(friendlies) or (not _any_alive(hostiles) and (scenario_rt == null or not scenario_rt.should_suppress_default_battle_end()))
			_record_event("ship_destroyed", {"ship_id": str(s["id"]), "name": str(s["name"]), "battle_end_pending": battle_end_pending})
			_log("[color=red]%s is destroyed at T+%.2f. The committed cycle will continue to T+10.00.[/color]" % [_shown_name(s), cycle_t])
			if not _is_hostile(s):
				_chatter_emit("abandon_ship", s, {"force": true, "world_pos": Vector2(s["pos"])})
				var pruned_groups := ControlGroupsType.prune_dead(control_groups, group_leads, _alive_map())
				for raw_pg in pruned_groups:
					_sync_group_formation(int(raw_pg), true)
			else:
				var killer_rep := _nearest_living_friendly(Vector2(s["pos"]))
				if not killer_rep.is_empty():
					_chatter_emit("enemy_destroyed", killer_rep, {"target_name": _shown_name(s)})
					_trigger_command_moment(killer_rep, "command_press_advantage", {"target_name": _shown_name(s)})
			if was_side_flag:
				_on_flagship_lost(s)
			# Build 70/71/366: explosive deaths trigger a 3-beat catastrophic reactor breach (2.4-3.2s escape-pod
			# launch window -> detonation + UV breakup -> afterglow). Most non-explosive kills remain intact
			# floating burning hulks launching escape pods.
			var did_explode := ShipExplosionType.explodes_on_death(bool(s.get("blast_victim", false)), damage_rng) or bool(s.get("reactor_breach", false))
			if did_explode:
				var heft_c: float = ShipSilhouetteType.heft(_ship_tons(s))
				var crit_dur: float = lerpf(2.4, 3.2, heft_c)
				s["going_critical"] = true
				s["critical_t"] = 0.0
				s["critical_dur"] = crit_dur
				_launch_escape_pods(s, false, "as fusion containment fails")
				if vector_vfx != null:
					vector_vfx.add_camera_trauma(0.16, Vector2(s["pos"]), 0.12)
				if tactical_audio != null and (not _is_hostile(s) or _detected_ship(s)):
					tactical_audio.play("cookoff", Vector2(s["pos"]), 1.05, 0.0, float(_ship_tons(s)))
				if not _is_hostile(s) or _detected_ship(s):
					_log("[color=#ff9844]CRITICAL REACTOR BREACH on %s — containment failing! Detonation in %.1f s; crew evacuating![/color]" % [_shown_name(s), crit_dur])
			else:
				var breaks_apart: bool = bool(s.get("blast_victim", false)) or damage_rng.randi_range(1, 100) <= 30
				if breaks_apart:
					_spawn_escape_pods_and_debris(s, false, true)
				else:
					s["hulked"] = true
					_spawn_escape_pods_and_debris(s, false, false)
					if not _is_hostile(s) or _detected_ship(s):
						_log("[color=orange]%s is reduced to an intact burning hulk and drifts out of action.[/color]" % _shown_name(s))
			if not _is_hostile(s) or _detected_ship(s):
				_trigger_auto_pause("ship_destroyed", "%s knocked out" % _shown_name(s))
		elif _is_hulk(s) and not bool(s.get("hulked", false)) and lost:
			# Build 77: missiles still in flight when she struck have finished the hulk off.
			s["struck"] = false
			s["captured"] = false
			s["destroyed_turn"] = turn
			s.erase("boarding")
			_record_event("ship_destroyed", {"ship_id": str(s["id"]), "name": str(s["name"]), "battle_end_pending": battle_end_pending, "hulk": true})
			_log("[color=red]The struck hulk of %s breaks up under fire that was already on its way.[/color]" % _shown_name(s))
			_spawn_escape_pods_and_debris(s, false, true)


func _resolve_blast(b: Dictionary) -> void:
	var centre := Vector2(b["pos"])
	var heft := float(b["heft"])
	var dmg := ShipExplosionType.damage_per_hit(heft)
	for t in fleet:
		if not bool(t["alive"]) or t == b["source"]:
			continue
		var d := Vector2(t["pos"]).distance_to(centre)
		var n := ShipExplosionType.hits_at(heft, d)
		if n <= 0:
			continue
		var hits: Array = []
		for _i in range(n):
			hits.append({"damage": dmg, "span": 1})
		_log("  The blast reaches %s, %d hexes away: %d hits of %d." % [_shown_name(t), int(round(d)), n, dmg])
		var result := DamageResolverType.apply_beam_hits(t, hits, damage_rng, centre)
		_add_shimmer(t, str(result["side"]), n)
		_record_event("blast_damage", {"ship_id": str(t["id"]), "hits": n, "damage": dmg, "hull_damage": int(result["hull_damage"]), "side": str(result["side"])})
		if int(result["hull_damage"]) > 0:
			_flash(t, "-%d" % int(result["hull_damage"]))
			_stamina_hit(t, n)
			if vector_vfx != null:
				vector_vfx.record_hull_breach(t, str(result["side"]), int(result["hull_damage"]), n)
		var locations: PackedStringArray = result["locations"]
		_log_damage(t, result, ", ".join(locations) if not locations.is_empty() else "none")
		# Destroyed by the blast: it won't explode in turn (Build 71, no chains).
		if bool(t.get("destroyed", false)) or (int(t["hull"]) <= 0 and not bool(t.get("book_damage", false))):
			t["blast_victim"] = true
			t["reactor_breach"] = false
	# The blast also wrecks missiles and countermissiles caught close in.
	var missile_reach := ShipExplosionType.BLAST_RADIUS * ShipExplosionType.MISSILE_KILL_SHARE
	for m in missiles:
		if not m["dead"] and Vector2(m["pos"]).distance_to(centre) <= missile_reach:
			m["dead"] = true
			_record_event("salvo_destroyed", {"salvo_id": int(m["id"]), "stage": "blast"})
			_log("  Salvo #%d is caught in the blast and destroyed." % int(m["id"]))
	for cm in cms:
		if bool(cm["alive"]) and Vector2(cm["pos"]).distance_to(centre) <= missile_reach:
			cm["alive"] = false
	queue_redraw()


# Contained tactile explosion: GPU fireball/smoke/shockwave shaders handle volumetric blasts when
# vector_vfx is active; this overlay keeps the crisp tactical blast-radius ring & kinetic armor sparks.
func _draw_explosions(mid_world: Vector2, mid_screen: Vector2, px: float) -> void:
	var max_fill_r := minf(size.x, size.y) * 0.42
	var gpu_blasts: bool = vector_vfx != null and titanic_vfx_layer != null and bool(titanic_vfx_layer.visible)
	for fx in explosion_effects:
		var c: Vector2 = mid_screen + (Vector2(fx["pos"]) - mid_world) * px
		var t := clampf(float(fx["age"]) / float(fx["duration"]), 0.0, 1.0)
		var edge := ShipExplosionType.BLAST_RADIUS * px
		var grow := 1.0 - pow(1.0 - t, 3.0)
		var heft_f := 1.0 + float(fx["heft"])
		var core := clampf(edge * 0.26 * grow, 4.5, max_fill_r * 0.55)
		if not gpu_blasts:
			# 1. Legacy fallback dust & vapor cloud puff
			var puff_r := clampf(lerpf(8.0, minf(max_fill_r * 0.65, edge * 0.48), grow) * (0.75 + 0.25 * heft_f), 6.0, max_fill_r)
			var puff_a := 0.24 * sin(t * PI) * (1.0 - t * 0.35)
			if puff_a > 0.01:
				draw_circle(c, puff_r, Color(0.68, 0.74, 0.78, puff_a))
				draw_circle(c + Vector2(puff_r * 0.22, -puff_r * 0.16), puff_r * 0.62, Color(0.58, 0.64, 0.70, puff_a * 0.78))
			# 2. Legacy incandescent white-gold initial flash
			if t < 0.18:
				var flash_k := 1.0 - t / 0.18
				draw_circle(c, minf(max_fill_r, lerpf(6.0, 28.0, t / 0.18) * heft_f), Color(1.0, 0.98, 0.90, 0.96 * flash_k))
			# 3. Legacy amber-orange core fireball
			var core_fade := pow(1.0 - t, 1.40)
			draw_circle(c, core * 1.45, Color(1.0, 0.44, 0.10, 0.24 * core_fade))
			draw_circle(c, core, Color(1.0, 0.56, 0.16, 0.62 * core_fade))
			draw_circle(c, core * 0.52, Color(1.0, 0.94, 0.64, 0.86 * core_fade))
		# 4. Radial kinetic armor sparks & crisp tactical blast-radius indicator
		var spark_fade := pow(1.0 - t, 1.25)
		if spark_fade > 0.04:
			var fx_wpos: Vector2 = Vector2(fx["pos"])
			var s_seed: float = fx_wpos.x * 0.37 + fx_wpos.y * 0.73
			for si in range(16):
				var sa := s_seed + float(si) * (TAU / 16.0) + sin(float(si) * 2.3) * 0.18
				var sdir := Vector2.from_angle(sa)
				var s_dist := lerpf(core * 0.4, maxf(16.0, edge * 0.84), grow) * (0.64 + 0.36 * fposmod(float(si) * 0.618, 1.0))
				var s_len := clampf(7.0 + s_dist * 0.17, 5.0, 18.0) * spark_fade
				draw_line(c + sdir * maxf(0.0, s_dist - s_len), c + sdir * s_dist, Color(1.0, 0.80, 0.38, 0.90 * spark_fade), 1.5, true)
		draw_arc(c, maxf(6.0, edge * grow), 0.0, TAU, 64, Color(1.0, 0.58, 0.26, 0.62 * (1.0 - t)), 1.6, true)
		draw_arc(c, edge, 0.0, TAU, 64, Color(0.95, 0.48, 0.24, 0.22 * (1.0 - t)), 1.0, true)


# ---------- sidewall shimmer and beam muzzle flash (Build 75, section 6e item 10) ----------

# A hit on a broadside lights that sidewall; a hit on the wedge lights the wedge. Hits on the
# hammerheads (no sidewall there) show nothing extra. More hits, a brighter shimmer.
# Build 99 (Options A & B): draw expanding violet EW interference bursts, tumbling hull debris,
# and blinking escape pod lifeboats on the battle map.
func _draw_ew_bursts_pods_and_debris(mid_world: Vector2, mid_screen: Vector2, px: float, view: Rect2, font: Font) -> void:
	# Build 331: Multi-layered crackling EW / Jammer burst (core flash, wave rings, static arcs, chaff motes)
	var max_ew_r := minf(size.x, size.y) * 0.45
	var static_pts := PackedVector2Array()
	var static_cols := PackedColorArray()
	var arc_tick: int = floori(game_time * 16.0)
	for ewf in ew_burst_effects:
		var c: Vector2 = mid_screen + (Vector2(ewf["pos"]) - mid_world) * px
		if not view.grow(max_ew_r).has_point(c):
			continue
		var t: float = clampf(float(ewf["age"]) / maxf(0.05, float(ewf["duration"])), 0.0, 1.0)
		var fade: float = 1.0 - t
		var r_full: float = clampf(float(ewf["radius"]) * px, 10.0, max_ew_r)
		var grow: float = 1.0 - pow(1.0 - t, 2.5)
		var r_cur: float = maxf(8.0, r_full * grow)
		var col_mag := Color(0.84, 0.36, 1.0)
		var col_cyan := Color(0.46, 0.88, 1.0)
		# Translucent ionization wash + dual expanding shock rings
		draw_circle(c, r_cur, Color(col_mag.r, col_mag.g, col_mag.b, 0.11 * fade))
		draw_arc(c, r_cur, 0.0, TAU, 56, Color(col_mag.r, col_mag.g, col_mag.b, 0.88 * fade), 2.2, true)
		var r_inner: float = maxf(4.0, r_full * clampf((t - 0.08) * 1.15, 0.0, 1.0))
		if t > 0.08:
			draw_arc(c, r_inner, 0.0, TAU, 44, Color(col_cyan.r, col_cyan.g, col_cyan.b, 0.52 * fade), 1.4, true)
		# Outer dashed ECM interference perimeter ring
		for di in range(18):
			var da0: float = float(di) * (TAU / 18.0) + game_time * 0.25
			draw_arc(c, r_full, da0, da0 + (TAU / 36.0), 4, Color(col_mag.r, col_mag.g, col_mag.b, 0.32 * fade), 1.2, true)
		# Core white-magenta EMP ignition flash
		if t < 0.30:
			var ft: float = 1.0 - t / 0.30
			draw_circle(c, maxf(6.0, r_full * 0.26 * (1.0 - ft * 0.35)), Color(1.0, 0.92, 1.0, 0.82 * ft))
			if titanic_vfx_layer != null:
				titanic_vfx_layer.add_fireball(c, maxf(18.0, r_full * 0.55 * (1.0 - ft * 0.3)), float(arc_tick) * 0.4, Color(0.90, 0.42, 1.0, 0.85 * ft), 1.0 - ft, float(int(ewf.get("radius", 20))) + 1.3, 2.3, 2.0)
		# 8 radial crackling static lightning forks (frozen when paused via game_time)
		var e_rng := RandomNumberGenerator.new()
		e_rng.seed = absi(int(round(Vector2(ewf["pos"]).x * 13.0 + Vector2(ewf["pos"]).y * 7.0)) + arc_tick * 97)
		for fi in range(8):
			var base_a: float = float(fi) * (TAU / 8.0) + e_rng.randf_range(-0.22, 0.22)
			var cur_p: Vector2 = c + Vector2.from_angle(base_a) * (r_cur * 0.14)
			var seg_len: float = (r_cur * 0.78) / 4.0
			for si in range(4):
				var next_a: float = base_a + e_rng.randf_range(-0.38, 0.38)
				var nxt_p: Vector2 = cur_p + Vector2.from_angle(next_a) * (seg_len * e_rng.randf_range(0.75, 1.28))
				static_pts.append(cur_p)
				static_pts.append(nxt_p)
				static_cols.append(Color(0.96, 0.86, 1.0, 0.82 * fade) if (si % 2 == 0) else Color(col_cyan.r, col_cyan.g, col_cyan.b, 0.72 * fade))
				cur_p = nxt_p
		# 20 swirling ionized chaff flecks
		var c_rng := RandomNumberGenerator.new()
		c_rng.seed = absi(int(round(Vector2(ewf["pos"]).x * 29.0 + Vector2(ewf["pos"]).y * 17.0)))
		for mi in range(20):
			var ma: float = c_rng.randf_range(0.0, TAU) + game_time * c_rng.randf_range(-0.45, 0.45)
			var mr: float = r_cur * c_rng.randf_range(0.18, 0.96)
			var mp: Vector2 = c + Vector2.from_angle(ma) * mr
			var glint: float = 0.45 + 0.55 * sin(game_time * 9.0 + float(mi) * 1.7)
			var mc: Color = Color(1.0, 0.94, 1.0, 0.80 * fade * glint) if (mi % 3 == 0) else (Color(col_cyan.r, col_cyan.g, col_cyan.b, 0.65 * fade * glint) if (mi % 3 == 1) else Color(col_mag.r, col_mag.g, col_mag.b, 0.62 * fade * glint))
			draw_circle(mp, c_rng.randf_range(1.1, 2.2), mc)
	if not static_pts.is_empty():
		draw_multiline_colors(static_pts, static_cols, 1.35)
	if not debris_pieces.is_empty():
		var deb_pts := PackedVector2Array()
		var deb_cols := PackedColorArray()
		for dp in debris_pieces:
			var ds: Vector2 = mid_screen + (Vector2(dp["pos"]) - mid_world) * px
			if not view.has_point(ds):
				continue
			var fade := clampf(1.0 - float(dp["age"]) / float(dp["duration"]), 0.0, 1.0)
			var sz := float(dp["size"])
			var dir := Vector2.from_angle(float(dp["angle"])) * sz
			var dcol := Color(1.0, 0.65, 0.35, 0.75 * fade) if (bool(dp["hot"]) and float(dp["age"]) < 6.0) else Color(0.62, 0.68, 0.76, 0.55 * fade)
			deb_pts.append(ds - dir)
			deb_pts.append(ds + dir)
			deb_cols.append(dcol)
		if not deb_pts.is_empty():
			draw_multiline_colors(deb_pts, deb_cols, 1.5)
	if not escape_pods.is_empty():
		var pulse := 0.55 + 0.45 * sin(game_time * 6.0)
		var use_3d_pods: bool = (vector_vfx != null and vector_vfx.is_3d_ships_active() and vector_vfx.ship_3d_layer != null)
		var pod_len_px: float = clampf(px * 0.42, 4.5, 11.5)
		var pod_core_pts := PackedVector2Array()
		var pod_core_cols := PackedColorArray()
		var pod_halo_pts := PackedVector2Array()
		var pod_halo_cols := PackedColorArray()
		for cl in escape_pods:
			var is_h := str(cl["side"]) == "hostile"
			var pcol := Color(1.0, 0.62, 0.45) if is_h else Color(0.55, 1.0, 0.78)
			var c_core := Color(pcol, 0.92)
			var c_halo := Color(pcol, 0.45 * pulse)
			var first_s := Vector2.INF
			for pod in cl["pods"]:
				var ps: Vector2 = mid_screen + (Vector2(pod["pos"]) - mid_world) * px
				if not view.has_point(ps):
					continue
				if not first_s.is_finite():
					first_s = ps
				var pod_phase: float = float(pod.get("phase", 0.0))
				var pvel: Vector2 = Vector2(pod.get("vel", Vector2.RIGHT))
				var pyaw: float = pvel.angle() if pvel.length_squared() > 0.0001 else pod_phase
				if use_3d_pods:
					var proll: float = sin(game_time * 0.75 + pod_phase) * 55.0
					var ppitch: float = cos(game_time * 0.52 + pod_phase * 1.3) * 24.0
					if vector_vfx.ship_3d_layer.add_escape_pod(ESCAPE_POD_MODEL_PATH, ps, pyaw, proll, ppitch, pod_len_px):
						var b_pulse: float = 0.35 + 0.65 * pow(maxf(0.0, sin(game_time * 4.5 + pod_phase * 2.1)), 3.0)
						draw_circle(ps, 1.15, Color(pcol.r, pcol.g, pcol.b, 0.42 * b_pulse))
						continue
				pod_core_pts.append(ps + Vector2(-2.2, 0.0))
				pod_core_pts.append(ps + Vector2(2.2, 0.0))
				pod_core_cols.append(c_core)
				pod_halo_pts.append(ps + Vector2(-4.5, 0.0))
				pod_halo_pts.append(ps + Vector2(4.5, 0.0))
				pod_halo_cols.append(c_halo)
				pod_halo_pts.append(ps + Vector2(0.0, -4.5))
				pod_halo_pts.append(ps + Vector2(0.0, 4.5))
				pod_halo_cols.append(c_halo)
			if first_s.is_finite() and not is_h:
				draw_string(font, first_s + Vector2(6, -5), "PODS (%s)" % str(cl["ship_name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(pcol, 0.75))
		if not pod_halo_pts.is_empty():
			draw_multiline_colors(pod_halo_pts, pod_halo_cols, 1.2)
		if not pod_core_pts.is_empty():
			draw_multiline_colors(pod_core_pts, pod_core_cols, 4.0)


func _add_shimmer(target: Dictionary, side: String, hits: int) -> void:
	if target.is_empty():
		return
	if hits > 0:
		var flash_s: float = 0.14 if GameSettingsType.reduce_flashes() else 0.36
		target["cad_hit_until_t"] = game_time + flash_s
		target["cad_hit_dur_t"] = flash_s
	if hits <= 0 or not (side in ["port", "starboard", "wedge"]):
		return
	# Keep the list short in big fights: one shimmer per ship and side, refreshed by new hits.
	var target_id: String = str(target.get("id", ""))
	for fx in shimmer_effects:
		if str(fx["ship_id"]) == target_id and str(fx["side"]) == side:
			fx["age"] = 0.0
			fx["strength"] = clampf(float(fx["strength"]) + float(hits) / 8.0, 0.35, 1.0)
			return
	shimmer_effects.append({"ship": target, "ship_id": target_id, "side": side, "age": 0.0, "duration": SHIMMER_S,
		"strength": clampf(float(hits) / 6.0, 0.35, 1.0)})


# Screen half-length of a ship's hull at the current zoom (the same sizing as _draw_ship).
func _ship_screen_half_length(s: Dictionary, pixels: float) -> float:
	return _ship_half_length(_ship_tons(s), _ship_scale(pixels))


# One shimmer drawn on a hull: layered electric sidewall flare arcs standing off the struck flank
# that ripple outward as they fade, or a full-wedge plasma flash. t runs 0..1 over the effect's life.
func _draw_shimmer(side: String, tons: int, centre: Vector2, facing: float, half_len: float, t: float, strength: float) -> void:
	var fade := pow(maxf(0.0, 1.0 - t), 1.15) * strength
	var flicker := 0.68 + 0.32 * sin(t * 42.0)
	if side == "wedge":
		var band := ShipSilhouetteType.place_points(ShipSilhouetteType.wedge(tons), centre, facing, half_len * (1.14 + 0.12 * t))
		draw_colored_polygon(band, Color(SHIMMER_COL, 0.28 * fade * flicker))
		draw_polyline(band, Color(0.86, 0.97, 1.0, 0.72 * fade * flicker), maxf(1.6, half_len * 0.06), true)
		return
	var flank := 1.0 if side == "starboard" else -1.0
	var line := ShipSilhouetteType.place_points(ShipSilhouetteType.sidewall_band(tons, flank, 0.14 * t), centre, facing, half_len)
	# Wide ionized bloom + mid electric plasma halo + bright crackling inner filament
	draw_polyline(line, Color(0.32, 0.82, 1.0, 0.16 * fade), maxf(7.0, half_len * 0.42), true)
	draw_polyline(line, Color(SHIMMER_COL, 0.34 * fade * flicker), maxf(3.2, half_len * 0.18), true)
	draw_polyline(line, Color(0.92, 0.98, 1.0, 0.92 * fade * flicker), maxf(1.5, half_len * 0.065), true)
	# Secondary expanding energy ripple wave
	var ripple_line := ShipSilhouetteType.place_points(ShipSilhouetteType.sidewall_band(tons, flank, 0.06 + 0.28 * t), centre, facing, half_len)
	draw_polyline(ripple_line, Color(0.58, 0.92, 1.0, 0.42 * fade * (1.0 - t)), maxf(1.2, half_len * 0.045), true)
	# Close-zoom tangential sidewall discharge nodes
	if half_len >= 22.0 and line.size() >= 3:
		var mid_idx: int = line.size() / 2
		var mid_pt: Vector2 = line[mid_idx]
		var glow_r: float = clampf(half_len * 0.11, 2.5, 9.0) * (0.7 + 0.3 * flicker)
		draw_circle(mid_pt, glow_r * 1.9, Color(0.45, 0.88, 1.0, 0.24 * fade))
		draw_circle(mid_pt, glow_r * 0.75, Color(0.95, 0.99, 1.0, 0.82 * fade * flicker))


# Where a beam volley leaves the shooter's hull on screen. A contact still drawn as a diamond fires
# from its centre (it has no facing to show).
func _muzzle_screen(shooter: Dictionary, target_pos: Vector2, centre: Vector2, facing: float, half_len: float, tons: int) -> Vector2:
	if _id_stage(shooter) == ID_NONE:
		return centre
	var local := (target_pos - Vector2(shooter["pos"])).rotated(-facing)
	if local.length() < 0.001:
		return centre
	var p := ShipSilhouetteType.muzzle_point(tons, local.normalized())
	return ShipSilhouetteType.place_points(PackedVector2Array([p]), centre, facing, half_len)[0]


# Crisp kinetic turret muzzle light-splash: soft bloom halo, tight white core,
# directional cross-flare spikes, and brief local hull illumination ring.
func _draw_muzzle_flash(at: Vector2, age: float, half_len: float) -> void:
	if age >= MUZZLE_FLASH_S:
		return
	var k := 1.0 - age / MUZZLE_FLASH_S
	var r := maxf(3.8, half_len * 0.36) * (0.55 + 0.45 * k)
	draw_circle(at, r * 3.1, Color(1.0, 0.72, 0.32, 0.20 * k))
	draw_circle(at, r * 1.7, Color(1.0, 0.90, 0.62, 0.48 * k))
	draw_circle(at, r * 0.78, Color(1.0, 1.0, 0.96, 0.98 * k))
	for i in range(8):
		var dir := Vector2.from_angle(float(i) * (PI * 0.25))
		var spike_len := r * (3.6 if (i % 2 == 0) else 2.1)
		var spike_col := Color(1.0, 0.96, 0.84, 0.86 * k) if (i % 2 == 0) else Color(1.0, 0.74, 0.38, 0.66 * k)
		draw_line(at, at + dir * spike_len, spike_col, 1.5 if (i % 2 == 0) else 1.05, true)


func _fire_ecm(ship: Dictionary, missiles_n: int, mql: int, from_point = null) -> Dictionary:
	return salvo_ops._fire_ecm(ship, missiles_n, mql, from_point)


func _fire_point_defense(ship: Dictionary, missiles_n: int, mql: int, on_wedge: bool = false, from_point = null, silent_if_busy: bool = false, power_fraction: float = 1.0) -> Dictionary:
	return salvo_ops._fire_point_defense(ship, missiles_n, mql, on_wedge, from_point, silent_if_busy, power_fraction)


# Build 91 (owner): allied ships that are not the target of a salvo and not under immediate threat
# themselves fire point defense at enemy salvos passing within SCREEN_PD_RANGE hexes.
func _screen_passing_salvo(m: Dictionary) -> void:
	salvo_ops._screen_passing_salvo(m)


# ---------- escorts (C5.143) ----------

# Start of each cycle: a ship set to escort its partner makes a crew check. On a pass it escorts
# for the whole cycle (C5.143). A bridge down to its circles adds its penalty.
# Who a ship escorts: the flagship, or (for the flagship itself) the nearest other living friendly.
func _escort_partner(s: Dictionary) -> Dictionary:
	if _is_hostile(s):
		return _ship(str(s.get("ai_escort_of", "")))
	var cid := str(s.get("consort_id", ""))
	if cid != "" and cid != str(s.get("id", "")):
		var consort := _ship(cid)
		if not consort.is_empty() and bool(consort.get("alive", false)):
			return consort
	var flag := _flagship()
	var s_id_ep: String = str(s.get("id", ""))
	if not flag.is_empty() and str(flag.get("id", "")) != s_id_ep:
		return flag
	var best := {}
	var best_d := INF
	for other in friendlies:
		if str((other as Dictionary).get("id", "")) == s_id_ep or not bool(other.get("alive", false)):
			continue
		var d: float = Vector2(s["pos"]).distance_to(Vector2(other["pos"]))
		if d < best_d:
			best_d = d
			best = other
	return best


func _escort_checks() -> void:
	for s in fleet:
		s["escort_ok"] = false
		if not bool(s["alive"]) or not bool(s.get("escort_partner", false)):
			continue
		var partner := _escort_partner(s)
		if partner.is_empty() or not bool(partner["alive"]):
			continue
		var bridge := _bridge_state(s)
		var penalty := 0 if bool(bridge["gone"]) else int(bridge["penalty"])
		var need := _crew_number(s) + penalty
		var roll := damage_rng.randi_range(1, 10)
		s["escort_ok"] = roll <= need and not bool(bridge["gone"])
		if bool(s["escort_ok"]):
			wardroom_campaign_ops._xp(s, "CREW", 1)
		_record_event("escort_check", {"ship_id": str(s["id"]), "roll": roll, "need": need, "passed": bool(s["escort_ok"])})
		_log("%s escort check for %s: rolled %d (needs %d or less), %s." % [_shown_name(s), _shown_name(partner), roll, need,
			"escorting this cycle" if bool(s["escort_ok"]) else "[color=orange]failed, not escorting this cycle[/color]"])


# Point defense an escort adds against a salvo hitting its partner. HOUSE (2D adaptation of
# "adjacent to the Impact Window"): the escort must be within ESCORT_PD_RANGE of the target, on the
# side the salvo comes from, and not have its own wedge in the way. It rolls its own kills.
func _escort_point_defense(target: Dictionary, missiles_n: int, mql: int, from_point) -> int:
	if from_point == null:
		return 0
	if not bool(target.get("alive", true)) or bool(target.get("destroyed", false)) or bool(target.get("hulked", false)) or bool(target.get("struck", false)) or bool(target.get("going_critical", false)):
		return 0
	var total := 0
	var left := missiles_n
	for escort in _allies_of(target):
		if left <= 0:
			break
		if not bool(escort.get("alive", true)) or bool(escort.get("destroyed", false)) or bool(escort.get("hulked", false)) or bool(escort.get("struck", false)) or bool(escort.get("going_critical", false)):
			continue
		if not StealthType.defenses_on(escort, game_time):
			continue   # Build 89: a dark escort's point defense is off
		var check := DefenseResolverType.escort_eligible(escort, target, from_point, ESCORT_PD_RANGE)
		if not bool(check["ok"]):
			if str(check["reason"]) == "far_side":
				_log("%s cannot add point defense: it is on the far side of %s from the salvo." % [_shown_name(escort), _shown_name(target)])
			continue
		# Build 96 (SITS C5.143): escort holds back its self-defense PD reserve and honors any kill donation cap.
		var self_threat := _ship_under_threat(escort, SCREEN_SELF_THREAT_RANGE)
		var hold_pct := int(escort.get("escort_pd_reserve", 25 if (_is_hostile(escort) and self_threat) else 0))
		var donate_frac := DefenseResolverType.escort_pd_donation_fraction(hold_pct, self_threat)
		if donate_frac <= 0.0:
			continue
		var cap := int(escort.get("escort_pd_cap", 0))
		var ask_n := mini(left, cap) if cap > 0 else left
		var r := _fire_point_defense(escort, ask_n, mql, false, from_point, false, donate_frac)
		var kills := mini(ask_n, int(r["kills"]))
		if int(r["boxes"]) > 0:
			var held_note := " (held %d%% for self)" % roundi((1.0 - float(r.get("fraction", 1.0))) * 100.0) if float(r.get("fraction", 1.0)) < 0.99 else ""
			_log("%s escorts %s: its point defense donates %d kill%s%s." % [_shown_name(escort), _shown_name(target), kills, "" if kills == 1 else "s", held_note])
		total += kills
		left -= kills
	return total


# ---------- display (delegated to scripts/ui/ship_card_ops.gd, Build 162) ----------

func _ship_condition(sh: Dictionary) -> String:
	return ship_card_ops._ship_condition(sh)


func _update_info() -> void:
	ship_card_ops._update_info()


func _update_status() -> void:
	ship_card_ops._update_status()


func _log(msg: String) -> void:
	# Build 103: buffer lines and flush once per frame so big salvo impacts don't stall RichTextLabel.
	pending_log_lines.append(msg)


func _flush_log() -> void:
	if pending_log_lines.is_empty() or log_box == null:
		return
	var batch := "\n".join(pending_log_lines) + "\n"
	var last_raw: String = str(pending_log_lines[pending_log_lines.size() - 1])
	pending_log_lines.clear()
	var bar := log_box.get_v_scroll_bar()
	log_box.scroll_following = bar == null or bar.value + bar.page >= bar.max_value - 4.0
	log_box.append_text(batch)
	while log_box.get_paragraph_count() > 400:
		log_box.remove_paragraph(0)
	if _plain_regex == null:
		_plain_regex = RegEx.new()
		_plain_regex.compile("\\[[^\\]]*\\]")
	banner += _plain_regex.sub(batch, "", true)
	if banner.length() > 36000:
		banner = banner.right(32000)
	if last_log_label != null:
		var plain_last := _plain_regex.sub(last_raw, "", true).strip_edges().split("\n")
		last_log_label.text = plain_last[0] if plain_last.size() == 1 else "%s ..." % plain_last[0]


# Extracted tactical map rendering to scripts/ui/tactical_map_draw_ops.gd (Build 190).
func _draw() -> void:
	if tactical_map_draw_ops != null:
		tactical_map_draw_ops.draw_map()


# True while friendly sensors hold this enemy ship (friendly ships are always "detected").
func _detected_ship(s: Dictionary) -> bool:
	if not _is_hostile(s):
		return true
	var sid_d := str(s.get("id", ""))
	if frame_detected_frame == Engine.get_process_frames() and selected_ship == frame_detected_sel and launch_group.size() == frame_detected_lg_size and frame_detected_cache.has(sid_d):
		return bool(frame_detected_cache[sid_d])
	# Build 94: an enemy ship or hulk with your Marines aboard (or captured by you) stays visible so you can inspect it.
	if (s.has("boarding") and str((s["boarding"] as Dictionary).get("side", "")) == "friendly") or (bool(s.get("captured", false)) and str(s.get("captured_by", "")) == "friendly"):
		return true
	# Build 81: what the selected ship (or linked group, else the flagship) knows, after light lag.
	return _viewer_holds(s)


func _event_description(event: Dictionary) -> String:
	var event_type := str(event.get("type", "event"))
	var payload: Dictionary = event.get("payload", {})
	match event_type:
		"missile_launch": return "%s launched salvo #%d: %d missiles%s" % [str(payload.get("ship_id", "ship")), int(payload.get("salvo_id", -1)), int(payload.get("count", 0)), " ballistically" if bool(payload.get("ballistic", false)) else ""]
		"missile_activation": return "Salvo #%d activated and acquired %s" % [int(payload.get("salvo_id", -1)), str(payload.get("target_id", "target"))]
		"missile_drive_exhausted": return "Salvo #%d exhausted its drive %.1f units from %s" % [int(payload.get("salvo_id", -1)), float(payload.get("distance", 0.0)), str(payload.get("target_id", "target"))]
		"salvo_linked": return "Linked salvo #%d formed (%d missiles from %d ships) on %s" % [int(payload.get("salvo_id", -1)), int(payload.get("count", 0)), int(payload.get("ships", 1)), str(payload.get("target_id", "target"))]
		"officer_casualty": return "Bridge casualty on %s: %s (%s) %s" % [str(payload.get("ship_id", "ship")), str(payload.get("role", "CO")), str(payload.get("name", "")), str(payload.get("status", "wia")).to_upper()]
		"ew_burst": return "EW jammer #%d bursts (%d ships fouled, %d CMs disrupted)" % [int(payload.get("salvo_id", -1)), int(payload.get("ships_fouled", 0)), int(payload.get("cms_disrupted", 0))]
		"escape_pods": return "%s launches %d escape pods" % [str(payload.get("ship_id", "ship")), int(payload.get("count", 0))]
		"overthrust_burnout": return "%s %s impeller node burns out under Overthrust" % [str(payload.get("ship_id", "ship")), str(payload.get("node", "fwd"))]
		"scenario_crew_rescued": return "%s evacuates %d survivors from crippled ship" % [str(payload.get("ship_id", "ship")), int(payload.get("crew", 0))]
		"scenario_inspect": return "Inspection of %s (%s): Captain chose %s" % [str(payload.get("trader_id", "ship")), str(payload.get("truth", "")), str(payload.get("decision", ""))]
		"reinforcement_arrival": return "Hyper translation: %s (%d %s ships arrive)" % [str(payload.get("wave", "Reinforcements")), int(payload.get("count", 0)), str(payload.get("side", ""))]
		"countermissile_launch": return "%s launched %d CMs against salvo #%d" % [str(payload.get("ship_id", "ship")), int(payload.get("cm_count", 0)), int(payload.get("salvo_id", -1))]
		"ecm_fire": return "%s ECM defeated %d missiles" % [str(payload.get("ship_id", "ship")), int(payload.get("kills", 0))]
		"point_defense_fire": return "%s PD fired %d boxes and defeated %d missiles" % [str(payload.get("ship_id", "ship")), int(payload.get("boxes", 0)), int(payload.get("kills", 0))]
		"beam_fire": return "%s fired %d beams at %s for %d damage" % [str(payload.get("ship_id", "ship")), int(payload.get("beams", 0)), str(payload.get("target_id", "target")), int(payload.get("damage", 0))]
		"missile_impact": return "Salvo #%d impacted %s: %d hits, %d hull damage, locations %s" % [int(payload.get("salvo_id", -1)), str(payload.get("target_id", "target")), int(payload.get("hits", 0)), int(payload.get("hull_damage", 0)), str(payload.get("locations", []))]
		"ship_destroyed": return "%s was destroyed; committed cycle continues to T+10" % str(payload.get("name", payload.get("ship_id", "ship")))
		"ship_exploded": return "%s exploded; the blast reaches %d hexes" % [str(payload.get("name", payload.get("ship_id", "ship"))), int(payload.get("radius", 28))]
		"reactor_breach": return "%s's fusion plant breached" % str(payload.get("ship_id", "ship"))
		"blast_damage": return "Blast hit %s: %d hits, %d hull damage" % [str(payload.get("ship_id", "ship")), int(payload.get("hits", 0)), int(payload.get("hull_damage", 0))]
		"cycle_start": return "Cycle started"
		"orders_committed": return "%d orders committed" % int(payload.get("queued_orders", 0))
		"cycle_end": return "Cycle ended"
	return event_type.replace("_", " ")


func _update_replay_event_detail() -> void:
	replay_ops._update_replay_event_detail()


# Build 124: Central Bridge Chatter helper (updates HUD Comms Log, floating map callouts, and voice-ready audio).
func _tactical_ship_faction(sh: Dictionary) -> String:
	var f := str(sh.get("faction", "")).to_lower()
	if f != "":
		return f
	var navy := str((sh.get("data", {}) as Dictionary).get("navy", "")).to_upper()
	if navy.contains("RMN") or navy.contains("MANTICORE"):
		return "manticore"
	if navy.contains("PN") or navy.contains("RHN") or navy.contains("HAVEN"):
		return "haven"
	if navy.contains("IAN") or navy.contains("ANDERMANI"):
		return "andermani"
	if navy.contains("SILESIA"):
		return "silesia"
	if navy.contains("PIRATE"):
		return "pirates"
	return "manticore" if not _is_hostile(sh) else "haven"


func _build_speaker_portrait(ship: Dictionary, station: String) -> Dictionary:
	var fac := _tactical_ship_faction(ship)
	var stn := station.to_upper()
	var offs: Dictionary = ship.get("officers", {})
	if stn in ["TAC", "EWO", "ATO", "HELM", "ENG"] and offs.has(stn) and typeof(offs[stn]) == TYPE_DICTIONARY:
		var od: Dictionary = offs[stn]
		var oname := str(od.get("name", stn))
		var opid := str(od.get("portrait_id", ""))
		if opid == "":
			opid = PortraitLibraryType.assign_officer_portrait_id(fac, stn, "", oname)
		return {
			"portrait_id": opid,
			"faction": fac,
			"name": oname,
			"scarred": bool(od.get("scarred", false)),
			"is_spotlight": bool(od.get("is_spotlight", false)),
			"casualty": str(od.get("casualty", "")),
			"dossier": {
				"title": oname,
				"subtitle": "%s (%s) · %s" % [OfficerTraitsType.role_title(stn), stn, _shown_name(ship)],
				"portrait_caption": "Grade: %s" % str(od.get("grade", "AVG")),
				"traits": Array(od.get("traits", [])),
				"show_battle_record": true,
				"battles_total": int(od.get("battles", (od.get("battle_record", []) as Array).size())),
				"battle_record": Array(od.get("battle_record", [])),
			},
		}
	var cap: Dictionary = ship.get("captain", {})
	var cname := str(cap.get("name", "Commanding Officer"))
	var cpid := str(cap.get("portrait_id", ""))
	if cpid == "":
		cpid = PortraitLibraryType.assign_officer_portrait_id(fac, "CO", str(cap.get("character_id", "")), cname)
	return {
		"portrait_id": cpid,
		"faction": fac,
		"name": cname,
		"scarred": bool(cap.get("scarred", false)),
		"is_spotlight": bool(cap.get("is_spotlight", false)),
		"casualty": str(cap.get("casualty", "")),
		"dossier": {
			"title": "Capt. %s" % cname,
			"subtitle": "CO · %s" % _shown_name(ship),
			"portrait_caption": OfficerPersonalityType.display_name(str(cap.get("personality", "steady"))),
			"show_battle_record": true,
			"battles_total": int(cap.get("battles", (cap.get("battle_record", []) as Array).size())),
			"battle_record": Array(cap.get("battle_record", [])),
		},
	}


func _chatter_emit(event_id: String, ship: Dictionary, ctx: Dictionary = {}) -> void:
	if bridge_chatter == null or ship.is_empty() or _is_hostile(ship):
		return
	var entry := bridge_chatter.emit_event(event_id, ship, game_time, ctx)
	if entry.is_empty():
		return
	entry["speaker_portrait"] = _build_speaker_portrait(ship, str(entry.get("station", "CO")))
	if comms_panel != null:
		comms_panel.append_entry(entry)
	if radio_subtitle_banner != null:
		radio_subtitle_banner.push_entry(entry)
	if tactical_audio != null:
		tactical_audio.play_chatter(entry)
	queue_redraw()


func _nearest_living_friendly(world_pos: Vector2) -> Dictionary:
	if spatial_grid_friendly.size() > 0:
		var g_best := spatial_grid_friendly.nearest(world_pos, 400.0)
		if not g_best.is_empty():
			return g_best
	var best: Dictionary = {}
	var best_d2 := INF
	for s in friendlies:
		if not bool(s.get("alive", false)):
			continue
		var d2 := world_pos.distance_squared_to(Vector2(s.get("pos", Vector2.ZERO)))
		if d2 < best_d2:
			best_d2 = d2
			best = s
	return best


# Screen angle pointing out of one broadside, found by asking the damage code which mount
# faces a test point, so it always agrees with how hits are resolved.
func _broadside_angle(sh: Dictionary, side: String) -> float:
	var f: float = float(sh["facing"])
	for a in [f + PI / 2.0, f - PI / 2.0]:
		var probe: Vector2 = Vector2(sh["pos"]) + Vector2.from_angle(float(a)) * 10.0
		if str(DamageResolverType.SIDE_FOR_MOUNT.get(DamageResolverType.facing_mount(sh, probe), "")) == side:
			return float(a)
	return f + PI / 2.0


func _zoom_at(mouse: Vector2, factor: float) -> void:
	# Keep the world point under the mouse fixed while smoothly easing toward the target zoom.
	var base_z: float = _zoom_target if _zoom_target > 0.0 else zoom
	_zoom_target = clampf(base_z * factor, ZOOM_MIN, ZOOM_MAX)
	_zoom_anchor_screen = mouse
	cam_follow = false
	queue_redraw()


func _light(sh: Dictionary) -> Dictionary:
	# Only the fields the movement step reads. Copying the whole ship (with its grid) was the slowdown.
	var copy := {
		"pos": sh["pos"], "vel": sh["vel"], "facing": sh["facing"],
		"plan_facing": sh["plan_facing"], "plan_thrust": sh["plan_thrust"], "coast": sh.get("coast", false),
		"id": sh.get("id", ""), "launcher_boxes": sh.get("launcher_boxes", []), "wedge_side": sh.get("wedge_side", ""),
		"max_accel": sh["max_accel"], "max_speed": sh["max_speed"], "grades": sh.get("grades", {}),
		"data": sh["data"], "damage_state": sh.get("damage_state"),
		"formation_id": sh.get("formation_id", 0), "formation_settled": sh.get("formation_settled", false),
	}
	if sh.has("dest"):
		copy["dest"] = sh["dest"]
		copy["dest_has_facing"] = sh.get("dest_has_facing", false)
		copy["dest_facing"] = sh.get("dest_facing", 0.0)
	if sh.has("waypoints"):
		var wp_copies: Array = []
		for wp_i in (sh["waypoints"] as Array):
			wp_copies.append((wp_i as Dictionary).duplicate())
		copy["waypoints"] = wp_copies
	return copy


# Runs a light copy of every living ship forward t seconds. Returns {"pos": {id: Vector2},
# "paths": {id: PackedVector2Array}, "missiles": [Vector2]}. Cached by _draw_ghosts, so it only
# reruns when a plan or the time slider changes.
func _predict(t: float) -> Dictionary:
	var copies := {}
	var paths := {}
	for s in fleet:
		if bool(s.get("alive", false)):
			var sid: String = str(s.get("id", ""))
			copies[sid] = _light(s)
			paths[sid] = PackedVector2Array([copies[sid]["pos"]])
	# Build 303: adaptive substep (0.2s in large 24+ ship battles) keeps _predict() smooth on M3.
	var pred_hz: float = 5.0 if copies.size() > 24 else 10.0
	var n := maxi(1, int(t * pred_hz))
	var dt := t / float(n)
	# Queued maneuvers change the friendly ships' plans part-way through, so the preview runs them too.
	var pending: Array = []
	for q in queue:
		if str(q.get("kind", "")) == "maneuver" and copies.has(str(q.get("shooter", ""))):
			pending.append(q)
	pending.sort_custom(func(a, b) -> bool: return float(a["t"]) < float(b["t"]))
	# Each formation's anchor is copied too, so the preview shows ships keeping station.
	var anchor_copies := {}
	for fid in formations:
		var ac: Dictionary = (formations[fid]["anchor"] as Dictionary).duplicate()
		if ac.has("waypoints"):
			var awps: Array = []
			for awp_i in (ac["waypoints"] as Array):
				awps.append((awp_i as Dictionary).duplicate())
			ac["waypoints"] = awps
		anchor_copies[fid] = ac
	var sample_step: int = maxi(1, floori(float(n) / 20.0))
	for i in range(n):
		var elapsed := float(i) * dt
		while not pending.is_empty() and float(pending[0]["t"]) <= elapsed + QUEUE_EPSILON:
			var q: Dictionary = pending.pop_front()
			var copy: Dictionary = copies[str(q.get("shooter", ""))]
			var preview_q := q.duplicate()
			var aim := _order_target(q)
			var aim_id_p: String = str(aim.get("id", ""))
			if not aim.is_empty() and aim_id_p != "" and copies.has(aim_id_p):
				preview_q["_preview_target"] = copies[aim_id_p]
			var mover_fid := int(copy.get("formation_id", 0))
			if anchor_copies.has(mover_fid):
				preview_q["_preview_anchor"] = anchor_copies[mover_fid]
			_apply_maneuver(copy, preview_q, false)
		_steer_destinations(copies, false, anchor_copies)
		_steer_formations(copies, false, anchor_copies)
		for sid in copies:
			_step_ship(copies[sid], dt)
		for fid in anchor_copies:
			_step_ship(anchor_copies[fid], dt)
		if i % sample_step == 0 or i == n - 1:
			for sid in copies:
				(paths[sid] as PackedVector2Array).append(copies[sid]["pos"])
	var shots: Array = []
	for m in missiles:
		if not m["dead"]:
			shots.append(m["pos"] + m["vel"] * t)
	var positions := {}
	for sid in copies:
		positions[sid] = copies[sid]["pos"]
	return {"pos": positions, "paths": paths, "missiles": shots}


var cam_pos := Vector2.ZERO
var _both_cam_pan := false
var selected_ship := ""
var flash: Array = []           # floating damage numbers
var resume_btn: Button
var drop_to_plan_btn: Button
var alert_stack_box: VBoxContainer
var _tactical_alerts: Array = []
var msg_btn: Button
var copy_btn: Button
var pause_text := ""
var cam_follow := true
var trails: Dictionary = {}
var trail_timer := 0.0
var stars: Array = []
var nebulae: Array = []
var predict_key := ""
var predict_val: Dictionary = {}
var _predict_last_us: int = 0


# Build 125: Battle Map De-Clutter preset cycling, Settings sync, and Clear View (H) panel toggle.
func _sync_map_overlay_ui() -> void:
	if map_preset_btn != null:
		map_preset_btn.text = "Map: %s (V)" % MapOverlayConfigType.label_for(map_overlay.preset)
	if ship_cad_btn != null:
		ship_cad_btn.text = "Ships: CAD" if GameSettingsType.ship_cad_enabled() else "Ships: Legacy"
	for lk in map_layer_checks.keys():
		var cb: CheckBox = map_layer_checks[lk]
		if cb != null:
			cb.set_pressed_no_signal(map_overlay.layer_enabled(str(lk)))


func _toggle_ship_cad_mode() -> void:
	var next_on := GameSettingsType.set_ship_cad_enabled(not GameSettingsType.ship_cad_enabled(), true)
	_sync_map_overlay_ui()
	if settings_ui != null:
		settings_ui.refresh()
	_log("[color=#9fd8ff]Ship Graphics Mode: %s.[/color]" % ("High-Detail Faction CAD" if next_on else "Legacy Dumbbell"))
	queue_redraw()


func _on_map_preset_changed(new_preset: String) -> void:
	map_overlay.set_preset(new_preset)
	_sync_map_overlay_ui()
	queue_redraw()


func _refresh_tactical_header() -> void:
	if tactical_header == null:
		return
	var hide_tac: bool = (main_menu_ui != null and main_menu_ui.visible) or (strategic_ui != null and strategic_ui.visible)
	tactical_header.visible = not hide_tac
	if alert_stack_box != null:
		alert_stack_box.visible = (not hide_tac) and (not _tactical_alerts.is_empty())
	if hide_tac:
		if estimate_strip != null:
			estimate_strip.visible = false
		return
	if estimate_strip != null:
		estimate_strip.visible = not GameSettingsType.is_compact_hud()
	var incoming_n := 0
	for m in missiles:
		if not m["dead"] and not bool(m.get("lost", false)) and _is_hostile_salvo(m) and _detected(m):
			incoming_n += 1
	var pods_n := 0
	if pod_ops != null:
		var staged: Dictionary = pod_ops.staged_pod_summary("friendly", [])
		pods_n = int(staged.get("fleet_pods", 0))
	var f_tag := "RMN"
	var e_tag := "PRN"
	if strategic_state != null:
		var pf: String = str(strategic_state.player_faction)
		if pf == "haven":
			f_tag = "PN"
		elif pf == "andermani":
			f_tag = "IAN"
		elif pf == "silesia":
			f_tag = "SCN"
	if not active_strategic_encounter.is_empty():
		var ef: String = str(active_strategic_encounter.get("hostile_faction", active_strategic_encounter.get("enemy_faction", "")))
		if ef == "pirate" or ef == "pirates":
			e_tag = "PIR"
		elif ef == "manticore":
			e_tag = "RMN"
		elif ef == "andermani":
			e_tag = "IAN"
		elif ef == "silesia":
			e_tag = "SCN"
	var cycle_num: int = maxi(1, int(floor(game_time / maxf(1.0, CYCLE_SECONDS))) + 1)
	var sys_title_s: String = ""
	var date_str_s: String = "1905 PD"
	if not active_strategic_encounter.is_empty():
		sys_title_s = str(active_strategic_encounter.get("system_name", active_strategic_encounter.get("system_id", "")))
		if sys_title_s != "" and not sys_title_s.to_upper().ends_with("SYSTEM"):
			sys_title_s += " SYSTEM"
		if strategic_state != null and strategic_state.has_method("date_string"):
			date_str_s = str(strategic_state.date_string())
	elif not selected_scenario.is_empty():
		sys_title_s = str(selected_scenario.get("system", selected_scenario.get("name", "TACTICAL PLOT")))
	else:
		sys_title_s = "TACTICAL PLOT"
	tactical_header.call("update_state", {
		"state": state,
		"cycle": cycle_num,
		"met": game_time,
		"f_alive": _living(friendlies).size(),
		"f_total": friendlies.size(),
		"e_alive": _living(hostiles).size(),
		"e_total": hostiles.size(),
		"f_tag": f_tag,
		"e_tag": e_tag,
		"incoming": incoming_n,
		"pods": pods_n,
		"preset": map_overlay.preset if map_overlay != null else "clean",
		"names_hover_only": map_overlay != null and bool(map_overlay.names_hover_only),
		"arcs_on": arcs_pinned or (map_overlay != null and map_overlay.layer_enabled("firing_arcs")),
		"compact_hud": GameSettingsType.is_compact_hud(),
		"clear_on": clear_view_active,
		"system_title": sys_title_s,
		"date_str": date_str_s,
	})


func _on_ui_palette_changed(_new_palette: String) -> void:
	strategic_bridge_ops._apply_ui_text_scale()
	if settings_ui != null:
		settings_ui.refresh()
	if main_menu_ui != null:
		main_menu_ui.refresh_cic_theme()
	if pause_menu_ui != null:
		pause_menu_ui.refresh_cic_theme()
	if strategic_ui != null:
		strategic_ui.refresh_cic_theme()
	CicThemeType.refresh_milspec_tree(self)
	_sync_speed_buttons()
	_sync_roster_toggle_btn()
	for ctrl in [tactical_header, timeline_strip, estimate_strip, comms_panel, salvo_card, ship_card, fleet_roster, roster_frame, card_frame, options_frame, comms_frame]:
		if ctrl != null and ctrl.has_method("refresh_cic_theme"):
			ctrl.call("refresh_cic_theme")
	queue_redraw()


func _cycle_map_preset() -> void:
	var next_p := map_overlay.cycle_preset()
	GameSettingsType.set_map_preset(next_p, true)
	_sync_map_overlay_ui()
	_refresh_tactical_header()
	_log("[color=#9fd8ff]Battle Map View: %s (press V to cycle Clean / Minimal / Full; hold R to peek range rings & arcs; press H for Clear View).[/color]" % MapOverlayConfigType.label_for(next_p))
	queue_redraw()


func _toggle_ship_names_mode() -> void:
	if map_overlay == null:
		return
	map_overlay.names_hover_only = not bool(map_overlay.names_hover_only)
	_refresh_tactical_header()
	queue_redraw()


func _toggle_clear_view() -> void:
	var frames: Array = [roster_frame, card_frame, comms_frame, options_frame]
	if not clear_view_active:
		clear_view_saved_min.clear()
		for f_raw in frames:
			if f_raw == null:
				continue
			var fp: Control = f_raw
			var pid := str(fp.panel_id)
			clear_view_saved_min[pid] = bool(fp.minimized)
			if fp.visible and not bool(fp.minimized):
				fp.set_minimized(true)
		clear_view_active = true
		if clear_view_btn != null:
			clear_view_btn.text = "Restore HUD (H)"
		_log("[color=#9fd8ff]Clear View active — floating panels collapsed (press H to restore).[/color]")
	else:
		for f_raw in frames:
			if f_raw == null:
				continue
			var fp: Control = f_raw
			var pid := str(fp.panel_id)
			if clear_view_saved_min.has(pid):
				fp.set_minimized(bool(clear_view_saved_min[pid]))
		clear_view_active = false
		clear_view_saved_min.clear()
		if clear_view_btn != null:
			clear_view_btn.text = "Clear View (H)"
		_log("[color=#9fd8ff]HUD panels restored.[/color]")
	_refresh_tactical_header()
	queue_redraw()


# Build 407 (Packet 10): Persistent Compact / Full HUD toggle (~80% battlespace view).
func _toggle_compact_hud() -> void:
	var next_compact: bool = not GameSettingsType.is_compact_hud()
	GameSettingsType.set_compact_hud(next_compact, true)
	if tactical_hud_ops != null:
		tactical_hud_ops.apply_compact_hud()
	_log("[color=#80f5d8]HUD layout: %s.[/color]" % ("Compact (~80% battlespace)" if next_compact else "Full CIC"))
	_refresh_tactical_header()
	queue_redraw()


# Build 407 (Packet 10): Push an event to the clickable top-right Tactical Alert Jump Stack.
func _push_tactical_alert(kind: String, title: String, world_pos: Vector2, ship_id: String = "") -> void:
	if replay_mode:
		return
	if showcase_director != null and showcase_director.is_active():
		return
	var now_gt: float = float(game_time)
	for existing_i in _tactical_alerts:
		var ex: Dictionary = existing_i as Dictionary
		if str(ex.get("kind", "")) == kind and str(ex.get("ship_id", "")) == ship_id and absf(now_gt - float(ex.get("t", -99.0))) < 2.0:
			return
	_tactical_alerts.push_front({
		"kind": kind,
		"title": title,
		"pos": world_pos,
		"ship_id": ship_id,
		"t": now_gt,
	})
	while _tactical_alerts.size() > 5:
		_tactical_alerts.pop_back()
	if tactical_hud_ops != null:
		tactical_hud_ops.refresh_alert_stack()


func _clear_tactical_alerts() -> void:
	_tactical_alerts.clear()
	if tactical_hud_ops != null:
		tactical_hud_ops.refresh_alert_stack()


func _cycle_friendly_ship(delta: int) -> void:
	var alive_f: Array = _living(friendlies)
	if alive_f.is_empty():
		return
	var cur_idx: int = -1
	for i in range(alive_f.size()):
		if str((alive_f[i] as Dictionary).get("id", "")) == selected_ship:
			cur_idx = i
			break
	var next_idx: int = posmod(cur_idx + delta, alive_f.size()) if cur_idx >= 0 else 0
	var next_s: Dictionary = alive_f[next_idx] as Dictionary
	var next_id: String = str(next_s.get("id", ""))
	if next_id == "":
		return
	selected_ship = next_id
	launch_group = [next_id]
	_fly_camera_to(Vector2(next_s.get("pos", Vector2.ZERO)))
	_update_status()
	queue_redraw()


# Map pixels from a ship's centre to its nose: the zoom-driven base size times the mass scale.
func _ship_half_length(tons: int, ship_scale: float) -> float:
	return ship_scale * SHIP_HALF_LENGTH * ShipSilhouetteType.size_factor(tons)


# Build 79: ship drawing scale for a zoom (pixels per hex). It grows as you zoom in; the cap was
# 24 px, now SHIP_SCALE_MAX, so close zoom shows the hulls in detail.
const SHIP_SCALE_MAX := 380.0


func _ship_scale(pixels: float) -> float:
	# Small zooms as before; from about 25 px per hex the hull grows in step with the map.
	return clampf(maxf(8.0 + pixels * 0.1, pixels * 0.45), 8.0, SHIP_SCALE_MAX)


# Build 73: how bright a ship's impeller wedge glow is. 0 when coasting, silent or going loud;
# otherwise it follows the throttle, with a floor so a wedge at low thrust still shows.
func _wedge_strength(s: Dictionary) -> float:
	if not bool(s.get("alive", false)) or bool(s.get("coast", false)):
		return 0.0
	if SilentRunningType.mode(s) != "loud":
		return 0.0
	if not StealthType.drive_on(s, game_time):
		return 0.0
	var thrust := clampf(float(s.get("plan_thrust", 0.0)), 0.0, 1.0)
	if thrust <= 0.0:
		return 0.0
	return lerpf(0.35, 1.0, thrust)


# Extracted to scripts/ui/light_show_ops.gd (Build 146).
func _fx_burst(ship: Dictionary, anchor: Vector2, off: Vector2, count: int, speed_lo: float, speed_hi: float, cols: Array, life: float, width: float, dir: Vector2 = Vector2.ZERO, spread: float = PI, delay: float = 0.0) -> void:
	light_show_ops._fx_burst(ship, anchor, off, count, speed_lo, speed_hi, cols, life, width, dir, spread, delay)
func _fx_ring(ship: Dictionary, anchor: Vector2, off: Vector2, col: Color, sides: int, r0: float, r1: float, life: float, spin: float, delay: float, width: float) -> void:
	light_show_ops._fx_ring(ship, anchor, off, col, sides, r0, r1, life, spin, delay, width)
func _fx_centre(item: Dictionary, mid_world: Vector2, mid_screen: Vector2, px: float) -> Vector2:
	return light_show_ops._fx_centre(item, mid_world, mid_screen, px)
