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
const CampaignStateType = preload("res://scripts/campaign_state.gd")
const ShipCardType = preload("res://scripts/ui/ship_card.gd")
const SalvoCardType = preload("res://scripts/ui/salvo_card.gd")
const FloatingPanelType = preload("res://scripts/ui/floating_panel.gd")   # Build 79: movable, resizable HUD panels
const ContactManagerType = preload("res://scripts/sensors/contact_manager.gd")
const FleetCommanderType = preload("res://scripts/combat/fleet_commander.gd")
const FormationPlannerType = preload("res://scripts/combat/formation_planner.gd")
const DefenseResolverType = preload("res://scripts/combat/defense_resolver.gd")
const LightSpeedType = preload("res://scripts/combat/light_speed.gd")
const OfficerPersonalityType = preload("res://scripts/combat/officer_personality.gd")
const OfficerTraitsType = preload("res://scripts/combat/officer_traits.gd")   # Build 97
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")   # Build 99
const EscapePodsType = preload("res://scripts/combat/escape_pods.gd")       # Build 99
const ScenarioDataType = preload("res://scripts/scenarios/scenario_data.gd") # Build 100
const ScenarioRuntimeType = preload("res://scripts/scenarios/scenario_runtime.gd") # Build 100
const ScenarioEditorOpsType = preload("res://scripts/scenarios/scenario_editor_ops.gd") # Build 100
const VectorVfxType = preload("res://scripts/ui/vector_vfx.gd")            # Build 104
const TacticalAudioType = preload("res://scripts/audio/tactical_audio.gd") # Build 107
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
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")                      # Build 132
const TacticalHeaderBarType = preload("res://scripts/ui/tactical_header_bar.gd")   # Build 133
const StrategicIconsType = preload("res://scripts/strategic/ui/strategic_icons.gd") # Build 123
const BridgeChatterType = preload("res://scripts/combat/bridge_chatter.gd")         # Build 124
const CommsLogPanelType = preload("res://scripts/ui/comms_log_panel.gd")            # Build 124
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
const MISSILE_TRAIL_MAX := 10    # 2 s of trail; it shrinks away once the drive is off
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
const StrikeOpsType = preload("res://scripts/combat/strike_ops.gd")
const ShipMenuOpsType = preload("res://scripts/combat/ship_menu_ops.gd")
const WithdrawOpsType = preload("res://scripts/combat/withdraw_ops.gd")
const EnemyFireOpsType = preload("res://scripts/combat/enemy_fire_ops.gd")
const SilentRunningType = preload("res://scripts/combat/silent_running.gd")
const StealthType = preload("res://scripts/combat/stealth.gd")   # Build 89: running dark
const SpatialGridType = preload("res://scripts/combat/spatial_grid.gd")   # Build 140: Titanic 2D spatial hash grid
const TitanicMultiMeshLayerType = preload("res://scripts/ui/titanic_multimesh_layer.gd")   # Build 140: GPU MultiMesh glow pass

var damage_rng := RandomNumberGenerator.new()
var engineering_ops: EngineeringOpsType
var boarding_ops: BoardingOpsType
var spatial_grid_friendly: SpatialGridType = SpatialGridType.new(24.0)
var spatial_grid_hostile: SpatialGridType = SpatialGridType.new(24.0)
var titanic_vfx_layer: TitanicMultiMeshLayerType = null
var strike_ops: StrikeOpsType
var withdraw_ops: WithdrawOpsType
var withdraw_orders: Array = []   # Build 85: withdrawal (and cancel) orders in flight at light speed
var ship_menu_ops: ShipMenuOpsType
var enemy_fire_ops: EnemyFireOpsType
var scenario_rt: ScenarioRuntimeType
var scenario_editor: ScenarioEditorOpsType
var vector_vfx: VectorVfxType
var tactical_audio: TacticalAudioType
var beam_ops: BeamOpsType
var pod_ops: PodOpsType
var lac_ops: LacOpsType
var bloom_check: CheckBox
var warp_grid_check: CheckBox
var audio_check: CheckBox
var audio_vol_slider: HSlider
var strategic_state: StrategicStateType
var strategic_ui: StrategicMapUIType
var main_menu_ui: MainMenuOverlayType
var settings_ui: SettingsOverlayType
var pause_menu_ui: PauseMenuOverlayType
var active_strategic_encounter: Dictionary = {}
var active_friendly_admiral: Dictionary = {}
var active_hostile_admiral: Dictionary = {}
var strategic_return_btn: Button
var strategic_result_panel: PanelContainer
var strategic_result_title: Label
var strategic_result_body: RichTextLabel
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
const ECM_CSV := "res://data/rules/ecm_kill_table.csv"
const ACTIVE_CSV := "res://data/rules/active_defense_table.csv"

const PANEL_H := 330.0
const CYCLE_SECONDS := 10.0      # game seconds per planning cycle
const SIM_STEP := 0.05           # physics step in game seconds
const TIME_SCALE := 1.0          # game seconds per real second (tune this)
const WHEEL_R := 70.0            # heading wheel radius in pixels
const HEADING_COUNT := 12        # 30 degree steps on the wheel
const BASE_TURN_DEG := 8.0       # HOUSE: turn rate at a standstill, degrees per second
const SPEED_KNEE := 2.0          # HOUSE: turn rate halves at this speed (hexes per second)
const MISSILE_SPEED := 6.0
const BALLISTIC_LAUNCH_SPEED := 3.0 # Ejection/coast speed relative to launching ship       # HOUSE: hexes per second (about 4x the fastest ship)
const DEFAULT_START_RANGE := 200.0   # hexes between the two sides at the start, unless the deployment screen sets another
const ZOOM_MAX := 60.0          # Build 79: was 12; zoom in close enough to see the hulls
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
const TRAIL_STEP := 0.5          # game seconds between trail dots
const TRAIL_MAX := 60           # 3 cycles of 10 s at one point every TRAIL_STEP; fades out toward the oldest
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
const BUILD_LABEL := "145"
const SPEED_CHOICES := [0.5, 1.0, 2.0, 4.0, 8.0]  # Build 132: 0.5x slow-mo + 1x/2x/4x/8x CIC speed toggles

static func speed_label(sp: float) -> String:
	if absf(sp - roundf(sp)) > 0.01:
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
const FRAME_SIM_BUDGET_US := 25000      # Build 105: cap sim CPU at 25 ms/frame to prevent 2 FPS death spirals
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
var state := "plan"              # "plan", "exec", or "over"
var cycle_t := 0.0
var game_time := 0.0
var ai_cooldown := 0.0
var banner := ""
var _plain_regex: RegEx = null
var last_player_screen := Vector2.ZERO
var zoom := 1.0
var estimate_strip: Control
var cms: Array = []
var next_id := 1
var next_order_id := 1
var launch_group: Array[String] = []      # the working selection: throttle, synchronized launch, and map links follow it
var start_range := DEFAULT_START_RANGE
var deploy := {"friendly": [FALCON_PATH, APOLLO_PATH], "hostile": [CHANSON_PATH], "range": DEFAULT_START_RANGE, "stakes": "ordinary"}
var battle_stakes := "ordinary"   # Build 93: "ordinary" or "must_hold"
var ship_catalog: Array = []      # every *_pilot.json under res://data, read once
var deploy_popup: PopupPanel
var deploy_options := {}          # "friendly"|"hostile" -> Array of OptionButton (one per slot)
var deploy_range_spin: SpinBox
var deploy_formation_option: OptionButton
var deploy_formation_spacing: SpinBox
var deploy_stakes_option: OptionButton
var deploy_info: RichTextLabel
var deploy_go_button: Button
var sim_speed := 1.0              # Build 132: execution speed multiplier (0.5x/1x/2x/4x/8x)
var auto_slow_enabled := true     # Build 93: drop back to 1x on new enemy ship or close incoming salvo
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
var group_chips: Array[Button] = []
var bridge_chatter = BridgeChatterType.new()  # Build 124: vocal ships / bridge chatter engine
var chatter_ammo_warned: Dictionary = {}      # ship_id -> bool (prevents repeated low-ammo chatter)
var chatter_hull_stage: Dictionary = {}       # ship_id -> int (0 healthy, 1 <67%, 2 <35%)
var map_overlay = MapOverlayConfigType.new(GameSettingsType.map_preset())  # Build 125: Battle map declutter config
var clear_view_active := false                # Build 125: Hotkey H toggles floating HUD panels collapsed
var clear_view_saved_min: Dictionary = {}
var map_preset_btn: Button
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
var battle_end_pending := false
var contact_manager = ContactManagerType.new()
var beam_effects: Array = []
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
var pod_roll_btn: Button
var pod_ignite_btn: Button
var _pod_ui_ship_id: String = ""
var lac_box: HBoxContainer              # Build 145: CLAC carrier Launch / Recover LAC squadron controls
var lac_launch_btn: Button
var lac_recover_btn: Button
var unmask_qship_btn: Button            # Build 121: bold amber UNMASK Q-SHIP! button (visible only on disguised Q-Ships)
var overthrust_check: CheckBox          # Build 99 (Option C): Engineer Emergency Overthrust
var drive_prio_check: CheckBox          # Build 99 (Option C): Engineer Priority Impeller Repair
var carryover_check: CheckBox           # Build 99 (Option C): Queue maneuver for next cycle (+10s)
var ballistic_check: CheckBox
var off_bore_check: CheckBox
var wait_arc_check: CheckBox
var broadside_btn: Button
var maneuver_option: OptionButton
var maneuver_btn: Button
var order_list: OptionButton
var remove_order_btn: Button
var cm_posture_option: OptionButton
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
var class_masses := {}          # class id -> tons (data/class_mass.tsv), loaded on first use
var probe_btn: Button
var pulse_btn: Button
var pulse_menu: PopupMenu      # Build 67: lists every probe and satellite that can pulse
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
var ai_last_seen := {}          # friendly ship id -> [position, velocity, game time] when the enemy last held it
var ai_search_point = null      # where the enemy expects your fleet before it has ever seen it (Vector2 or null)
var mine_btn: Button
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
var commit_btn: Button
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


func _record_event(event_type: String, payload: Dictionary = {}) -> void:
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
	var thinned: Array = []
	var samples: Array = replay_record.samples
	for i in range(samples.size()):
		if i % REPLAY_EXPORT_EVERY == 0 or i == samples.size() - 1:
			thinned.append(samples[i])
	return {
		"build": BUILD_LABEL,
		"cycle_number": replay_record.cycle_number,
		"duration": replay_record.duration,
		"start_game_time": replay_record.start_game_time,
		"start_snapshot": replay_record.start_snapshot,
		"end_snapshot": replay_record.end_snapshot,
		"events": replay_record.events,
		"samples": thinned,
		"sample_every_s": REPLAY_SAMPLE_STEP * REPLAY_EXPORT_EVERY,
	}


func _export_replay_debug(replay_record) -> void:
	if replay_record == null:
		return
	var payload := _pack_replay_cycle(replay_record)
	var json_text := JSON.stringify(_json_safe(payload))
	var path := "user://honor_fleet_last_replay.json"
	var latest := FileAccess.open(path, FileAccess.WRITE)
	if latest == null:
		_log("[color=red]Could not export replay debug file.[/color]")
		return
	latest.store_string(json_text)
	latest.close()
	# Build 105: cache each cycle's serialized JSON once so Turn 25 doesn't re-stringify 11+ MB every turn!
	replay_cycle_json_cache.append(json_text)
	var total_dur := 0.0
	for rec in replay_history:
		if rec != null:
			total_dur += float(rec.duration)
	var battle_path := "user://honor_fleet_battle_replay.json"
	var battle_kb := 0
	if not replay_cycle_json_cache.is_empty():
		var battle_header := '{"format":"full_battle","build":"%s","cycle_count":%d,"total_duration":%.2f,"sample_every_s":%.2f,"cycles":[' % [
			BUILD_LABEL, replay_cycle_json_cache.size(), total_dur, REPLAY_SAMPLE_STEP * REPLAY_EXPORT_EVERY]
		var battle_json := battle_header + ",".join(replay_cycle_json_cache) + "]}"
		var bf := FileAccess.open(battle_path, FileAccess.WRITE)
		if bf != null:
			bf.store_string(battle_json)
			bf.close()
			battle_kb = roundi(battle_json.length() / 1024.0)
	# Older builds also wrote one big file per cycle (honor_fleet_cycle_NNN_replay.json); clear them once.
	if not replay_cleanup_done:
		replay_cleanup_done = true
		var dir := DirAccess.open("user://")
		if dir != null:
			for fname in dir.get_files():
				if fname.begins_with("honor_fleet_cycle_") and fname.ends_with("_replay.json"):
					dir.remove(fname)
	_log("[color=gray]Replay exported: last cycle %d KB; full battle (%d cycles) -> %s (%d KB)[/color]" % [
		roundi(json_text.length() / 1024.0), replay_cycle_json_cache.size(), ProjectSettings.globalize_path(battle_path), battle_kb])


func _ready() -> void:
	engineering_ops = EngineeringOpsType.new(self)
	boarding_ops = BoardingOpsType.new(self)
	strike_ops = StrikeOpsType.new(self)
	withdraw_ops = WithdrawOpsType.new(self)
	ship_menu_ops = ShipMenuOpsType.new(self)
	enemy_fire_ops = EnemyFireOpsType.new(self)
	scenario_rt = ScenarioRuntimeType.new(self)
	scenario_editor = ScenarioEditorOpsType.new(self)
	vector_vfx = VectorVfxType.new(self)
	titanic_vfx_layer = TitanicMultiMeshLayerType.new()
	add_child(titanic_vfx_layer)
	tactical_audio = TacticalAudioType.new(self)
	beam_ops = BeamOpsType.new(self)
	pod_ops = PodOpsType.new(self)
	lac_ops = LacOpsType.new(self)
	damage_rng.randomize()
	randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	ecm_rows = _load_ecm()
	active_rows = _load_active()
	_make_background()
	_build_ui()
	vector_vfx.setup_gpu_bloom()
	tactical_audio.setup()
	_style_checkboxes(self)
	campaign = CampaignStateType.new()
	campaign.load_from_disk()
	_restore_deploy()
	_new_game()
	# Build 91: fit/maximize inside the usable desktop rect (checked immediately and after OS decorations settle).
	call_deferred("_fit_window_to_screen")
	get_tree().create_timer(0.2).timeout.connect(_fit_window_to_screen)
	# Build 108/110/121: boot into the Main Menu Launcher & load persisted UI text-scale + audio volume settings.
	GameSettingsType.load_settings()
	_sync_audio_volume_from_settings()
	strategic_state = StrategicStateType.new()
	strategic_ui = StrategicMapUIType.new()
	strategic_ui.command_battle_requested.connect(_start_strategic_battle)
	strategic_ui.main_menu_requested.connect(_open_main_menu)
	strategic_ui.settings_requested.connect(_open_settings)
	strategic_ui.pause_menu_requested.connect(func() -> void: _open_pause_menu("strategic"))
	strategic_ui.quick_tactical_requested.connect(_on_pause_menu_quick_skirmish)
	add_child(strategic_ui)
	main_menu_ui = MainMenuOverlayType.new(BUILD_LABEL)
	main_menu_ui.new_campaign_requested.connect(_on_menu_new_strategic_campaign)
	main_menu_ui.continue_campaign_requested.connect(_on_menu_continue_strategic_campaign)
	main_menu_ui.settings_requested.connect(_open_settings)
	main_menu_ui.exit_requested.connect(_on_pause_menu_exit)
	main_menu_ui.palette_changed.connect(_on_ui_palette_changed)
	main_menu_ui.quick_tactical_requested.connect(func() -> void:
		main_menu_ui.visible = false
		active_strategic_encounter.clear()
		if strategic_return_btn != null:
			strategic_return_btn.visible = false
		_on_deploy_pressed()
	)
	main_menu_ui.scenario_editor_requested.connect(func() -> void:
		main_menu_ui.visible = false
		active_strategic_encounter.clear()
		if scenario_editor != null:
			scenario_editor.enter_editor({})
	)
	add_child(main_menu_ui)
	pause_menu_ui = PauseMenuOverlayType.new()
	pause_menu_ui.save_requested.connect(_on_pause_menu_save)
	pause_menu_ui.load_requested.connect(_on_pause_menu_load)
	pause_menu_ui.load_prebattle_requested.connect(_on_pause_menu_load_prebattle)
	pause_menu_ui.settings_requested.connect(_open_settings)
	pause_menu_ui.quick_skirmish_requested.connect(_on_pause_menu_quick_skirmish)
	pause_menu_ui.main_menu_requested.connect(_on_pause_menu_main_menu)
	pause_menu_ui.exit_requested.connect(_on_pause_menu_exit)
	add_child(pause_menu_ui)
	settings_ui = SettingsOverlayType.new()
	settings_ui.scale_changed.connect(func(_s: float) -> void: _apply_ui_text_scale())
	settings_ui.sfx_volume_changed.connect(func(_v: float) -> void: _sync_audio_volume_from_settings())
	settings_ui.map_preset_changed.connect(_on_map_preset_changed)
	settings_ui.palette_changed.connect(_on_ui_palette_changed)
	settings_ui.hotkeys_changed.connect(func() -> void:
		_update_status()
		queue_redraw()
	)
	settings_ui.closed.connect(_sync_audio_volume_from_settings)
	add_child(settings_ui)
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
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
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


func _new_game() -> void:
	start_range = float(deploy.get("range", DEFAULT_START_RANGE))
	_build_fleet()
	battle_saved = false
	active_friendly_admiral = {}
	active_hostile_admiral = {}
	if campaign == null:
		campaign = CampaignStateType.new()
		campaign.load_from_disk()
	for s in fleet:
		_roll_grades(s, _campaign_preset(s))
		s["alert"] = "high"
		# HOUSE: an enemy that starts out of sensor range may not know you are coming.
		if _is_hostile(s) and start_range > PASSIVE_SHIP_RANGE and randi_range(1, 100) <= AI_START_EASE_CHANCE:
			s["alert"] = "ease"
		s["stamina"] = 100.0
		s["ping_queued"] = false
		s["last_ping_t"] = -1000.0
		s["probes_left"] = PROBES_PER_SHIP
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
	ai_last_seen = {}
	ai_search_point = null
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
	hit_damage_sum = 0.0
	hit_damage_count = 0
	ai_spread_note = ""
	missiles = []
	salvo_index.clear()
	frame_detected_cache.clear()
	frame_detected_frame = -1
	last_ship_card_sig = ""
	last_salvo_card_sig = ""
	intel_pulse_accum = INTEL_PULSE_SCAN_INTERVAL
	contact_update_accum = CONTACT_UPDATE_INTERVAL
	sighting_prune_accum = 0.0
	cms = []
	queue = []
	beam_effects = []
	explosion_effects = []
	ew_burst_effects = []
	escape_pods = []
	debris_pieces = []
	spotted_ship_ids = {"friendly": {}, "hostile": {}}
	pending_blasts = []
	identified_contacts = {}
	contact_numbers = {}
	enemy_identified = {}
	shimmer_effects = []
	missile_trail_timer = 0.0
	ecm_effects = []
	pd_effects = []
	fx_sparks = []
	fx_rings = []
	fx_spark_cursor = 0
	fx_ring_cursor = 0
	if vector_vfx != null:
		vector_vfx.reset()
	if pod_ops != null:
		pod_ops.reset()
		for s in fleet:
			pod_ops.init_ship_pods(s, s.get("data", {}))
	if lac_ops != null:
		lac_ops.reset()
		for s in fleet:
			lac_ops.init_ship_lacs(s, s.get("data", {}))
	flash = []
	battle_end_pending = false
	contact_manager.reset()
	pings = []
	ping_holds = {"friendly": {}, "hostile": {}}
	sensor_holds = {"friendly": {}, "hostile": {}}
	target_history = {}
	target_hist_accum = 0.0
	intel_relay_until = {}
	ai_blind_cycles = 0
	sightings = {"friendly": {}, "hostile": {}}
	sighting_events = []
	contact_pulse_until = {}
	blind_aiming = false
	solo_pick = ""
	demand_queued = false
	pending_demand = {}
	last_demand_t = -1000.0
	enemy_refusals = 0
	probes = []
	probe_reports = []
	probe_known = {}
	next_probe_id = 1
	probe_aiming = false
	fire_aiming = false
	probe_killers = []
	boarding_craft = []
	battle_intel = []
	next_craft_id = 1
	board_aiming = false
	craft_fire_acc = 0.0
	light_signals = []
	withdraw_orders = []
	withdraw_ops.ai_start_strength = -1.0
	strike_notices = []
	fleet_strike_orders = []
	ai_fleet_alerted = false
	ai_start_formation = ""
	battle_stakes = str(deploy.get("stakes", "ordinary"))
	known_enemy_ships = {}
	next_link_id = 1
	link_groups = {}
	ai_ping_answers = []
	minefields = []
	mine_strikes = []
	next_mine_id = 1
	trails = {}
	for s in fleet:
		trails[str(s["id"])] = []
	trail_timer = 0.0
	cam_follow = true
	selected_id = -1
	next_order_id = 1
	launch_group = []
	control_groups = {}
	group_leads = {}
	group_names = {}
	group_formations = {}
	chatter_ammo_warned = {}
	chatter_hull_stage = {}
	if bridge_chatter != null:
		bridge_chatter.reset()
	if comms_panel != null:
		comms_panel.rebuild([])
	sync_launch_enabled = true
	status_refresh_accum = 0.0
	event_sample_accum = 0.0
	replay_history = []
	replay_cycle_json_cache.clear()
	cm_decision_accum = CM_DECISION_INTERVAL
	contact_update_accum = CONTACT_UPDATE_INTERVAL
	sighting_prune_accum = 0.0
	tick_caches_valid = false
	replay_mode = false
	replay_playing = false
	replay_time = 0.0
	replay_log = null
	replay_pan = Vector2.ZERO
	replay_dragging = false
	if replay_cycle_option != null:
		replay_cycle_option.clear()
		replay_cycle_option.add_item("No cycles")
		replay_cycle_option.disabled = true
	selected_ship = str(_flagship()["id"])
	player_target_id = str(hostiles[0]["id"]) if not hostiles.is_empty() else ""
	commander_plan = {}
	formations = {}
	next_formation_id = 1
	turn = 1
	cycle_t = 0.0
	game_time = 0.0
	ai_cooldown = 0.0
	state = "plan"
	banner = ""
	pending_log_lines.clear()
	log_box.clear()
	_deploy_start_formation()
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
	if advanced_panel != null:
		advanced_panel.visible = false
	if options_frame != null:
		options_frame.visible = false
	activation_spin.value = 10.0
	if sync_mode_option != null:
		sync_mode_option.select(0)
	if impact_delay_spin != null:
		impact_delay_spin.value = 20.0
	_campaign_load_ships()
	_assign_captains()
	if scenario_rt != null:
		scenario_rt.load_scenario(selected_scenario)
		scenario_rt.apply_after_fleet_build()
	_load_map_satellites()
	_log("[b]Planning.[/b] Range %d. Choose heading (click the wheel), thrust, and salvo, then commit 10 seconds." % _range())
	for s in friendlies:
		_log("\n[b]%s wardroom[/b]  [color=gray](adjusted cost %.0f points)[/color]\n%s\n    Traits: %s" % [s["name"], _adjusted_cost(s), _roster_text(s), _traits_text(s.get("traits", []))])
	_log("Campaign: battle %d, %d requisition points." % [int(campaign.data.get("battles", 0)) + 1, int(campaign.data.get("requisition", 0))])
	# Enemy grades stay hidden until the battle ends.
	_log("Enemy: %d ship%s. Crew quality unknown." % [hostiles.size(), "" if hostiles.size() == 1 else "s"])
	_update_contacts(0.01)
	_update_status()
	queue_redraw()


# ---------- setup ----------

# Dark track with a visible extent, and a lit fill up to the grabber.
func _style_slider(slider: HSlider, fill_color: Color = Color(0.35, 0.9, 1.0, 0.5)) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.1, 0.15, 0.21)
	track.border_color = Color(0.3, 0.42, 0.52)
	track.set_border_width_all(1)
	track.set_corner_radius_all(2)
	track.content_margin_top = 5.0
	track.content_margin_bottom = 5.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(2)
	fill.content_margin_top = 5.0
	fill.content_margin_bottom = 5.0
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)


# Wraps one command row in a tinted, bordered panel so each section reads as its own unit.
# Command rows get a dark backing sized to their own contents, with a faint border. Set filled for a custom tint.
# Command bar look (Build 67). Each compartment has its own colour; amber always means "set for the commit".
const CMD_ICON_PX := 20
const CMD_WEAPONS_COL := Color(1.0, 0.5, 0.42)
const CMD_SENSORS_COL := Color(0.4, 0.95, 1.0)
const CMD_TURN_COL := Color(0.55, 1.0, 0.62)
const CMD_GROUPS_COL := Color(0.62, 0.86, 0.8)
const CMD_SHIP_COL := Color(1.0, 0.78, 0.4)
const CMD_FORM_COL := Color(0.8, 0.72, 1.0)
const CMD_QUEUED_COL := Color(1.0, 0.76, 0.28)
const CMD_SILENT_COL := Color(0.72, 0.62, 1.0)
const CMD_DEFENSE_COL := Color(1.0, 0.75, 0.35)   # Build 78: defense compartments of the options drawer
const ALERT_LAMP := {"action": Color(1.0, 0.38, 0.3), "high": Color(1.0, 0.76, 0.28), "ease": Color(0.5, 1.0, 0.6)}


# Icons are drawn once in white and tinted per button, so a state change only swaps colours.
var cmd_icon_cache := {}


func _icon(icon_name: String) -> ImageTexture:
	if not cmd_icon_cache.has(icon_name):
		cmd_icon_cache[icon_name] = CommandIconsType.texture(icon_name, Color(1, 1, 1))
	return cmd_icon_cache[icon_name]


# One labelled compartment of the command bar: a small coloured caption, then its controls.
func _compartment(parent: Container, caption: String, color: Color) -> HBoxContainer:
	var inner := HBoxContainer.new()
	inner.add_theme_constant_override("separation", 4)
	var cap := Label.new()
	cap.text = caption
	cap.add_theme_color_override("font_color", Color(color, 0.85))
	cap.add_theme_font_size_override("font_size", 11)
	cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inner.add_child(cap)
	var box := _section_panel(inner, Color(0, 0, 0, 0))
	var style := box.get_theme_stylebox("panel") as StyleBoxFlat
	if style != null:
		style.border_color = Color(color, 0.4)
		style.border_width_left = 3
		style.content_margin_left = 6.0
		style.content_margin_right = 6.0
		style.content_margin_top = 3.0
		style.content_margin_bottom = 3.0
	parent.add_child(box)
	return inner


# Build 119: full-width wrapping compartment for the compact tabbed WEAPONS OPTIONS drawer.
func _compartment_flow(parent: Container, caption: String, color: Color) -> HFlowContainer:
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 4)
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cap := Label.new()
	cap.text = caption
	cap.add_theme_color_override("font_color", Color(color, 0.88))
	cap.add_theme_font_size_override("font_size", 11)
	wrap.add_child(cap)
	var inner := HFlowContainer.new()
	inner.add_theme_constant_override("h_separation", 8)
	inner.add_theme_constant_override("v_separation", 4)
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.add_child(inner)
	var box := _section_panel(wrap, Color(0, 0, 0, 0))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := box.get_theme_stylebox("panel") as StyleBoxFlat
	if style != null:
		style.border_color = Color(color, 0.4)
		style.border_width_left = 3
		style.content_margin_left = 8.0
		style.content_margin_right = 8.0
		style.content_margin_top = 4.0
		style.content_margin_bottom = 4.0
	parent.add_child(box)
	return inner


func _style_options_tab_btn(btn: Button, active: bool, accent: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(accent.r * 0.22, accent.g * 0.22, accent.b * 0.22, 0.92) if active else Color(0.06, 0.09, 0.14, 0.85)
	sb.border_color = Color(accent, 0.95) if active else Color(0.24, 0.34, 0.44, 0.65)
	sb.set_border_width_all(1)
	sb.border_width_bottom = 2 if active else 1
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	for state_key in ["normal", "hover", "pressed", "focus"]:
		btn.add_theme_stylebox_override(state_key, sb)
	btn.add_theme_color_override("font_color", accent if active else Color(0.74, 0.82, 0.9))
	btn.add_theme_color_override("font_hover_color", accent if active else Color(0.92, 0.96, 1.0))


func _select_options_tab(idx: int) -> void:
	if options_tab_pages.is_empty():
		return
	options_active_tab = clampi(idx, 0, options_tab_pages.size() - 1)
	var accents: Array[Color] = [CMD_WEAPONS_COL, CMD_DEFENSE_COL, Color(0.55, 0.88, 1.0)]
	var hints: Array[String] = [
		"Missile settings apply to the next salvo you queue.",
		"Countermissile and escort point-defense settings apply to the selected ship or formation.",
		"Standing ship orders, engineering abilities, and display/audio toggles.",
	]
	for i in range(options_tab_pages.size()):
		var page: Control = options_tab_pages[i]
		page.visible = (i == options_active_tab)
		if i < options_tab_btns.size():
			var tb: Button = options_tab_btns[i]
			_style_options_tab_btn(tb, i == options_active_tab, accents[mini(i, accents.size() - 1)])
	if options_tab_hint != null and options_active_tab < hints.size():
		options_tab_hint.text = hints[options_active_tab]


func _style_cmd(btn: Button, icon_name: String, color: Color) -> void:
	btn.icon = _icon(icon_name)
	btn.add_theme_constant_override("icon_max_width", CMD_ICON_PX)
	btn.add_theme_constant_override("h_separation", 5)
	btn.set_meta("cmd_color", color)
	_tint_button(btn, Color(0, 0, 0, 0))


func _style_option(opt: OptionButton, color: Color) -> void:
	opt.add_theme_constant_override("icon_max_width", CMD_ICON_PX)
	opt.add_theme_constant_override("h_separation", 5)
	opt.get_popup().add_theme_constant_override("icon_max_width", CMD_ICON_PX)
	for key in ["icon_normal_color", "icon_hover_color", "icon_focus_color", "icon_pressed_color"]:
		opt.add_theme_color_override(key, color)


# Show a button's state by colour: pass a tint (amber = queued, violet = silent), or alpha 0 for its
# normal look (icon in its compartment colour, standard text).
func _tint_button(btn: Button, tint: Color) -> void:
	var base: Color = btn.get_meta("cmd_color", Color(1, 1, 1))
	for key in ["icon_normal_color", "icon_hover_color", "icon_focus_color", "icon_pressed_color"]:
		btn.add_theme_color_override(key, tint if tint.a > 0.0 else base)
	for key in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		if tint.a > 0.0:
			btn.add_theme_color_override(key, tint)
		else:
			btn.remove_theme_color_override(key)


# A small coloured caption at the start of an options row.
func _group_heading(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(84, 0)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 12)
	return label


# Build 78: an options checkbox with a tinted icon beside its text, like the command bar buttons.
func _style_check(cb: CheckBox, icon_name: String, color: Color) -> void:
	cb.icon = _icon(icon_name)
	cb.add_theme_constant_override("icon_max_width", CMD_ICON_PX)
	cb.add_theme_constant_override("h_separation", 5)
	for key in ["icon_normal_color", "icon_hover_color", "icon_focus_color", "icon_pressed_color", "icon_hover_pressed_color"]:
		cb.add_theme_color_override(key, color)


# Build 78: a small icon and caption in front of a number box in the options drawer.
func _option_caption(parent: Container, icon_name: String, text: String, color: Color, tip: String) -> void:
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 4)
	pair.tooltip_text = tip
	pair.mouse_filter = Control.MOUSE_FILTER_PASS
	var pic := TextureRect.new()
	pic.texture = _icon(icon_name)
	pic.modulate = color
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(CMD_ICON_PX, CMD_ICON_PX)
	pic.mouse_filter = Control.MOUSE_FILTER_PASS
	pair.add_child(pic)
	var label := Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	pair.add_child(label)
	parent.add_child(pair)


# Build 119: keep an option's icon+caption glued to its control when wrapping inside an HFlowContainer.
func _option_item(parent: Container, icon_name: String, text: String, color: Color, ctrl: Control) -> HBoxContainer:
	var group := HBoxContainer.new()
	group.add_theme_constant_override("separation", 5)
	_option_caption(group, icon_name, text, color, ctrl.tooltip_text)
	group.add_child(ctrl)
	parent.add_child(group)
	return group


func _section_panel(content: Control, tint: Color, filled: bool = false) -> PanelContainer:
	var box := PanelContainer.new()
	var style := StyleBoxFlat.new()
	# Controls sit on a dark backing sized to their own rows, so they stay legible over the stars.
	style.bg_color = tint if filled else Color(0.03, 0.05, 0.08, 0.85)
	style.border_color = Color(0.2, 0.34, 0.45, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	box.add_theme_stylebox_override("panel", style)
	box.add_child(content)
	return box


func _build_ui() -> void:
	var panel := VBoxContainer.new()
	# Build 119: clamp strictly across viewport width so command rows wrap inside 1920x1080 at 100%-145% scale.
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 8.0
	panel.offset_right = -8.0
	panel.offset_top = -PANEL_H - 46.0
	panel.offset_bottom = -46.0
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Rows sit on the bottom edge, so rows that hide (incoming, replay) leave no gap.
	panel.alignment = BoxContainer.ALIGNMENT_END
	# Build 82: the panel's own box (PANEL_H tall) no longer catches clicks; only its visible rows do.
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cmd_panel = panel
	add_child(panel)


	# Build 133: Unified 30px Top Tactical Header Bar (Flag Bridge Plot Tank).
	tactical_header = TacticalHeaderBarType.new()
	tactical_header.anchor_left = 0.0
	tactical_header.anchor_right = 1.0
	tactical_header.anchor_top = 0.0
	tactical_header.anchor_bottom = 0.0
	tactical_header.offset_left = 0.0
	tactical_header.offset_right = 0.0
	tactical_header.offset_top = 0.0
	tactical_header.offset_bottom = 30.0
	tactical_header.cycle_view_pressed.connect(_cycle_map_preset)
	tactical_header.toggle_arcs_pressed.connect(func() -> void:
		var currently_on: bool = arcs_pinned or (map_overlay != null and map_overlay.layer_enabled("firing_arcs"))
		var next_on: bool = not currently_on
		arcs_pinned = next_on
		if map_overlay != null:
			map_overlay.set_layer("firing_arcs", next_on)
			map_overlay.set_layer("range_rings", next_on)
			_sync_map_overlay_ui()
		_refresh_tactical_header()
		queue_redraw()
	)
	tactical_header.toggle_clear_view_pressed.connect(_toggle_clear_view)
	tactical_header.menu_pressed.connect(func() -> void: _open_pause_menu("tactical"))
	add_child(tactical_header)

	# Build 133: Floating Top-Center Target Telemetry Pill beneath the 30px header.
	estimate_strip = ReadoutStripType.new()
	estimate_strip.anchor_left = 0.0
	estimate_strip.anchor_right = 1.0
	estimate_strip.anchor_top = 0.0
	estimate_strip.anchor_bottom = 0.0
	estimate_strip.offset_left = 220.0
	estimate_strip.offset_right = -220.0
	estimate_strip.offset_top = 34.0
	estimate_strip.offset_bottom = 70.0
	estimate_strip.clip_contents = true
	add_child(estimate_strip)

	# Build 134: Centered, balanced 3-tier CIC Flag Bridge Bottom Console (zero dead space).
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 4)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	var weapons := _compartment(row, "WEAPONS", CMD_WEAPONS_COL)
	var sensors := _compartment(row, "SENSORS", CMD_SENSORS_COL)
	# turn_left & turn_right flank TimelineStrip on the unified bottom-center WEGO Execution Deck.
	var turn_left := HBoxContainer.new()
	turn_left.add_theme_constant_override("separation", 6)
	var turn_right := HBoxContainer.new()
	turn_right.add_theme_constant_override("separation", 6)
	var line2 := HFlowContainer.new()
	line2.visible = false
	var groups_box := HBoxContainer.new()
	groups_box.add_theme_constant_override("separation", 2)
	var ship_box := _compartment(line2, "SHIP", CMD_SHIP_COL)
	var form_box := _compartment(line2, "FORMATION", CMD_FORM_COL)
	# Build 119: compact 3-tab WEAPONS OPTIONS drawer (max ~700px wide, zero horizontal overflow).
	var options_box := VBoxContainer.new()
	options_box.add_theme_constant_override("separation", 6)
	options_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var opt_header := HBoxContainer.new()
	opt_header.add_theme_constant_override("separation", 6)
	opt_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_tab_btns = []
	options_tab_pages = []
	var tab_titles: Array[String] = ["Missile Fire", "Defenses & Escort", "Orders & Visuals"]
	for ti in range(tab_titles.size()):
		var tab_btn := Button.new()
		tab_btn.text = tab_titles[ti]
		tab_btn.focus_mode = Control.FOCUS_NONE
		tab_btn.add_theme_font_size_override("font_size", 12)
		tab_btn.pressed.connect(_select_options_tab.bind(ti))
		opt_header.add_child(tab_btn)
		options_tab_btns.append(tab_btn)
	var opt_spacer := Control.new()
	opt_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt_header.add_child(opt_spacer)
	var opt_close := Button.new()
	opt_close.text = "×"
	opt_close.flat = true
	opt_close.tooltip_text = "Close the options (the Options button does the same)."
	opt_header.add_child(opt_close)
	options_box.add_child(opt_header)
	options_tab_hint = Label.new()
	options_tab_hint.text = "Missile settings apply to the next salvo you queue."
	options_tab_hint.add_theme_color_override("font_color", Color(0.62, 0.7, 0.78))
	options_tab_hint.add_theme_font_size_override("font_size", 11)
	options_tab_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	options_tab_hint.custom_minimum_size = Vector2(200.0, 0.0)
	options_tab_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_box.add_child(options_tab_hint)
	# Tab 1: Missile Fire (LAUNCH + TIMING & FLEET FIRE in 2 compact rows).
	var opt_tab_missile := VBoxContainer.new()
	opt_tab_missile.add_theme_constant_override("separation", 6)
	opt_tab_missile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_box.add_child(opt_tab_missile)
	var opt_launch := _compartment_flow(opt_tab_missile, "LAUNCH", CMD_WEAPONS_COL)
	var opt_timing := _compartment_flow(opt_tab_missile, "TIMING & FLEET FIRE", CMD_WEAPONS_COL)
	var opt_fleet := opt_timing
	options_missile_row = opt_timing
	# Tab 2: Defenses & Escort (COUNTERMISSILES + ESCORT in 2 compact rows).
	var opt_tab_defense := VBoxContainer.new()
	opt_tab_defense.add_theme_constant_override("separation", 6)
	opt_tab_defense.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_box.add_child(opt_tab_defense)
	var opt_cms := _compartment_flow(opt_tab_defense, "COUNTERMISSILES", CMD_DEFENSE_COL)
	var opt_escort := _compartment_flow(opt_tab_defense, "ESCORT", CMD_DEFENSE_COL)
	options_defense_row = opt_cms
	# Tab 3: Orders & Visuals (AUTOMATION on row 1, SHIP & VISUALS on row 2).
	var opt_tab_orders := VBoxContainer.new()
	opt_tab_orders.add_theme_constant_override("separation", 6)
	opt_tab_orders.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_box.add_child(opt_tab_orders)
	var opt_auto := _compartment_flow(opt_tab_orders, "AUTOMATION", CMD_DEFENSE_COL)
	var opt_ship_vis := _compartment_flow(opt_tab_orders, "SHIP & VISUALS", CMD_DEFENSE_COL)
	options_tab_pages = [opt_tab_missile, opt_tab_defense, opt_tab_orders]
	_select_options_tab(0)
	advanced_row = opt_launch
	advanced_panel = _section_panel(options_box, Color(0.04, 0.07, 0.11, 0.95), true)
	advanced_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var drawer_style := advanced_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if drawer_style != null:
		drawer_style.border_color = Color(CMD_WEAPONS_COL, 0.55)
		drawer_style.border_width_top = 2
		drawer_style.content_margin_left = 10.0
		drawer_style.content_margin_right = 10.0
		drawer_style.content_margin_top = 6.0
		drawer_style.content_margin_bottom = 6.0
	advanced_panel.visible = false
	# Build 79: the drawer lives in a movable frame (see _build_panel_frames), not anchored here.
	add_child(advanced_panel)

	var t_label := Label.new()
	t_label.text = "Thrust"

	thrust_slider = HSlider.new()
	thrust_slider.min_value = 0
	thrust_slider.max_value = 100
	thrust_slider.step = 1
	thrust_slider.custom_minimum_size = Vector2(150, 0)
	_style_slider(thrust_slider)
	thrust_slider.value_changed.connect(_on_thrust_changed)
	thrust_slider.tooltip_text = "Planned thrust. When the ship is coasting (after a broadside), moving this restarts the drive."

	var salvo_icon := TextureRect.new()
	salvo_icon.texture = _icon("salvo")
	salvo_icon.modulate = CMD_WEAPONS_COL
	salvo_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	salvo_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	salvo_icon.custom_minimum_size = Vector2(CMD_ICON_PX, CMD_ICON_PX)
	salvo_icon.tooltip_text = "Missiles in the salvo, queued on the time bar with Fire."
	weapons.add_child(salvo_icon)

	launch_spin = SpinBox.new()
	launch_spin.min_value = 1
	launch_spin.max_value = 1
	launch_spin.value = 1
	launch_spin.value_changed.connect(func(v: float) -> void:
		launch_spin_user_val = int(v)
		launch_spin_auto_full = int(v) >= int(launch_spin.max_value)
		_update_status()
	)
	launch_spin.tooltip_text = "Missiles in the salvo. The most the selected ship or linked group can fire at the marked time."
	weapons.add_child(launch_spin)

	# Build 99 (Option B): Special missile type selector on the launch bar.
	missile_type_option = OptionButton.new()
	for mt_id in MissileTypesType.ORDER:
		missile_type_option.add_item(MissileTypesType.display_name(mt_id))
	_style_option(missile_type_option, CMD_WEAPONS_COL)
	missile_type_option.tooltip_text = "Missile loadout for queued & manual salvos:\nStandard: balanced.\nExtended-Range: +60%% endurance (2 mag/tube, +1 MQL, +25%% reload).\nStealth: detected at 30%% range (-35%% endurance).\nEW / Jammer: EM burst at 14 hx fouls enemy sensors 15 s & disrupts CMs.\nIntel Probe: +1 intel on hit (inside sensor range)."
	missile_type_option.item_selected.connect(func(idx: int) -> void:
		var sel_t: String = str(MissileTypesType.ORDER[clampi(idx, 0, MissileTypesType.ORDER.size() - 1)])
		if probe_check != null:
			probe_check.set_pressed_no_signal(sel_t == "probe")
		if launch_spin != null:
			var le := launch_spin.get_line_edit()
			if le != null and le.has_focus():
				le.release_focus()
		_sync_launch_spin(_current_launch_capacity(), true)
		_update_status()
	)
	weapons.add_child(missile_type_option)

	probe_check = CheckBox.new()
	probe_check.text = "Probe salvo"
	probe_check.tooltip_text = "Fire this salvo as intelligence probes at the target (one landed probe = +1 intel)."
	# Hidden for now (owner request, Build 60): special missile types will come back as their own feature.
	probe_check.visible = false
	advanced_row.add_child(probe_check)

	ballistic_check = CheckBox.new()
	ballistic_check.text = "Ballistic coast"
	ballistic_check.tooltip_text = "Launch inert. The salvo inherits the ship's velocity and activates later."
	_style_check(ballistic_check, "ballistic", CMD_WEAPONS_COL)
	advanced_row.add_child(ballistic_check)

	off_bore_check = CheckBox.new()
	off_bore_check.text = "Off-bore tubes"
	off_bore_check.tooltip_text = "House rule: tubes that don't bear on the enemy fire too, as a separate salvo. Powered: +%d MQL while the missiles turn. With Ballistic coast: they drift out along their tubes and lie in wait, then set up their attack when they activate." % OFF_BORE_MQL_PENALTY
	_style_check(off_bore_check, "off_bore", CMD_WEAPONS_COL)
	advanced_row.add_child(off_bore_check)

	wait_arc_check = CheckBox.new()
	wait_arc_check.text = "Wait until tubes bear"
	wait_arc_check.button_pressed = true
	wait_arc_check.tooltip_text = "A queued salvo holds until enough tubes bear on the enemy, then fires. It fires with whatever bears by the end of the cycle. Linked salvos wait for each other."
	_style_check(wait_arc_check, "wait_bear", CMD_WEAPONS_COL)
	advanced_row.add_child(wait_arc_check)

	spread_spin = SpinBox.new()
	spread_spin.min_value = 0
	spread_spin.max_value = 100
	spread_spin.step = 10
	spread_spin.value = round(FIRE_SPREAD_SHARE * 100.0)
	spread_spin.suffix = "%"
	spread_spin.tooltip_text = "When a linked group fires together (Fire or Manual Fire), it spreads its missiles so each target gets about enough to destroy it, aiming to destroy at least this share of the enemy ships it can see.\nYour chosen target is always engaged first. A target too tough for one ship takes as many ships as it needs; one the whole group can't destroy takes everyone.\n0% = everyone fires on the chosen target."
	_option_item(opt_fleet, "spread", "Spread fire", CMD_WEAPONS_COL, spread_spin)

	cm_reserve_spin = SpinBox.new()
	cm_reserve_spin.min_value = 0
	cm_reserve_spin.max_value = 200
	cm_reserve_spin.step = 1
	cm_reserve_spin.tooltip_text = "Countermissiles the selected ship or formation keeps back. Automatic launches never dip into the reserve; manual ones can."
	cm_reserve_spin.value_changed.connect(func(v: float) -> void:
		for ship in _posture_ships():
			ship["cm_reserve"] = int(v)
	)
	_option_item(opt_cms, "reserve", "Reserve", CMD_DEFENSE_COL, cm_reserve_spin)
	cm_cover_check = CheckBox.new()
	cm_cover_check.text = "Cover escorts"
	cm_cover_check.tooltip_text = "Automatic countermissiles also engage salvos aimed at the other friendly ship, not just this one."
	cm_cover_check.toggled.connect(func(on: bool) -> void:
		for ship in _posture_ships():
			ship["cm_cover"] = on
	)
	_style_check(cm_cover_check, "cm_2", CMD_DEFENSE_COL)
	opt_cms.add_child(cm_cover_check)
	escort_check = CheckBox.new()
	escort_check.text = "Escort partner"
	escort_check.tooltip_text = "Each cycle this ship makes a crew check to escort the other friendly ship (C5.143). While escorting and within %d hexes, on the side a salvo comes from, its point defense also fires at salvos hitting its partner." % int(ESCORT_PD_RANGE)
	escort_check.toggled.connect(func(on: bool) -> void:
		for ship in _posture_ships():
			ship["escort_partner"] = on
	)
	_style_check(escort_check, "escort", CMD_DEFENSE_COL)
	opt_escort.add_child(escort_check)
	escort_pd_reserve_spin = SpinBox.new()
	escort_pd_reserve_spin.min_value = 0
	escort_pd_reserve_spin.max_value = 75
	escort_pd_reserve_spin.step = 25
	escort_pd_reserve_spin.suffix = "%"
	escort_pd_reserve_spin.tooltip_text = "C5.143: share of this escort's facing point defense held back for its own defense (never donated to the ward)."
	escort_pd_reserve_spin.value_changed.connect(func(v: float) -> void:
		for ship in _posture_ships():
			ship["escort_pd_reserve"] = int(v)
		_update_info()
	)
	_option_item(opt_escort, "reserve", "Hold PD", CMD_DEFENSE_COL, escort_pd_reserve_spin)
	escort_pd_cap_spin = SpinBox.new()
	escort_pd_cap_spin.min_value = 0
	escort_pd_cap_spin.max_value = 20
	escort_pd_cap_spin.step = 1
	escort_pd_cap_spin.tooltip_text = "C5.143: maximum PD kills this escort will donate to one salvo (0 = donate all kills rolled)."
	escort_pd_cap_spin.value_changed.connect(func(v: float) -> void:
		for ship in _posture_ships():
			ship["escort_pd_cap"] = int(v)
	)
	_option_item(opt_escort, "escort", "Max donate", CMD_DEFENSE_COL, escort_pd_cap_spin)
	auto_wedge_option = OptionButton.new()
	for aw_lbl in ["Manual", "Aggressive", "Balanced", "Cautious"]:
		auto_wedge_option.add_item(aw_lbl)
	_style_option(auto_wedge_option, CMD_DEFENSE_COL)
	auto_wedge_option.tooltip_text = "Auto-defense wedge roll posture for the selected ship or group.\nAggressive: rolls only on 10+ missiles inside 24 hx.\nBalanced: 6+ missiles inside 30 hx.\nCautious: 3+ missiles inside 40 hx."
	auto_wedge_option.item_selected.connect(func(idx: int) -> void:
		_set_auto_wedge(str(["manual", "aggressive", "balanced", "cautious"][clampi(idx, 0, 3)]))
	)
	_option_item(opt_auto, "wedge_level", "Auto-wedge", CMD_DEFENSE_COL, auto_wedge_option)
	standing_order_option = OptionButton.new()
	for so_lbl in ["Manual", "Engage", "Screen flag", "Stand off"]:
		standing_order_option.add_item(so_lbl)
	_style_option(standing_order_option, CMD_DEFENSE_COL)
	standing_order_option.tooltip_text = "Standing orders for the selected ship or group (manual move/fire orders always take priority):\nEngage: hold combat range, turn broadside and fire automatically.\nScreen flag: escort flagship within 3 hx with PD + CMs.\nStand off: kite at long range and fire."
	standing_order_option.item_selected.connect(func(idx: int) -> void:
		_set_standing_order(str(["none", "engage", "screen", "standoff"][clampi(idx, 0, 3)]))
	)
	_option_item(opt_auto, "broadside", "Order", CMD_DEFENSE_COL, standing_order_option)
	standing_posture_option = OptionButton.new()
	for sp_lbl in ["Aggressive", "Balanced", "Cautious"]:
		standing_posture_option.add_item(sp_lbl)
	standing_posture_option.select(1)
	_style_option(standing_posture_option, CMD_DEFENSE_COL)
	standing_posture_option.tooltip_text = "Posture for Engage / Stand off orders (sets preferred range: Aggressive 35 hx, Balanced 65 hx, Cautious 95 hx)."
	standing_posture_option.item_selected.connect(func(idx: int) -> void:
		var p: String = str(["aggressive", "balanced", "cautious"][clampi(idx, 0, 2)])
		for ship in _posture_ships():
			ship["standing_posture"] = p
		_update_info()
	)
	_option_item(opt_auto, "reserve", "Posture", CMD_DEFENSE_COL, standing_posture_option)
	overthrust_check = CheckBox.new()
	overthrust_check.text = "Overthrust"
	overthrust_check.tooltip_text = "Engineer ability: +25%%..+50%% top speed & accel for this cycle (by ENG grade), with a 5%%..30%% impeller burnout check at cycle end."
	overthrust_check.toggled.connect(func(on: bool) -> void:
		for ship in _posture_ships():
			ship["overthrust"] = on
		_update_status()
	)
	_style_check(overthrust_check, "broadside", CMD_DEFENSE_COL)
	opt_ship_vis.add_child(overthrust_check)
	drive_prio_check = CheckBox.new()
	drive_prio_check.text = "Drive DC"
	drive_prio_check.tooltip_text = "Engineer ability: prioritize impeller nodes in damage control (+2 to drive repair rolls, -1 to other repairs)."
	drive_prio_check.toggled.connect(func(on: bool) -> void:
		for ship in _posture_ships():
			ship["eng_priority_drive"] = on
		_update_status()
	)
	_style_check(drive_prio_check, "reserve", CMD_DEFENSE_COL)
	opt_ship_vis.add_child(drive_prio_check)
	bloom_check = CheckBox.new()
	bloom_check.text = "Neon Glow"
	bloom_check.button_pressed = true
	bloom_check.tooltip_text = "Enable GPU HDR 2D Bloom & additive neon vector lighting (Geometry Wars style)."
	bloom_check.toggled.connect(func(on: bool) -> void:
		if vector_vfx != null:
			vector_vfx.set_bloom_enabled(on)
	)
	_style_check(bloom_check, "broadside", CMD_DEFENSE_COL)
	opt_ship_vis.add_child(bloom_check)
	warp_grid_check = CheckBox.new()
	warp_grid_check.text = "Warp Grid"
	warp_grid_check.button_pressed = true
	warp_grid_check.tooltip_text = "Show the reactive space-time grid that ripples on impacts and ship explosions."
	warp_grid_check.toggled.connect(func(on: bool) -> void:
		if vector_vfx != null:
			vector_vfx.set_warp_grid_enabled(on)
	)
	_style_check(warp_grid_check, "reserve", CMD_DEFENSE_COL)
	opt_ship_vis.add_child(warp_grid_check)
	var sfx_pair := HBoxContainer.new()
	sfx_pair.add_theme_constant_override("separation", 5)
	audio_check = CheckBox.new()
	audio_check.text = "SFX"
	audio_check.button_pressed = true
	audio_check.tooltip_text = "Enable procedural tactical sound effects (hotkey: M to mute/unmute)."
	audio_check.toggled.connect(func(on: bool) -> void:
		if tactical_audio != null:
			tactical_audio.set_enabled(on)
	)
	_style_check(audio_check, "broadside", CMD_DEFENSE_COL)
	sfx_pair.add_child(audio_check)
	audio_vol_slider = HSlider.new()
	audio_vol_slider.min_value = 0.0
	audio_vol_slider.max_value = 100.0
	audio_vol_slider.step = 5.0
	audio_vol_slider.value = roundf(GameSettingsType.sfx_volume() * 100.0)
	audio_vol_slider.custom_minimum_size = Vector2(72.0, 0.0)
	audio_vol_slider.tooltip_text = "Master SFX volume (0-100%)."
	_style_slider(audio_vol_slider)
	audio_vol_slider.value_changed.connect(func(v: float) -> void:
		var vol := GameSettingsType.set_sfx_volume(v / 100.0, true)
		if tactical_audio != null:
			tactical_audio.set_master_volume(vol)
	)
	sfx_pair.add_child(audio_vol_slider)
	opt_ship_vis.add_child(sfx_pair)
	# Build 125: Battle Map De-Clutter preset button, Clear View (H), and per-layer toggles.
	map_preset_btn = Button.new()
	map_preset_btn.text = "Map: %s (V)" % MapOverlayConfigType.label_for(map_overlay.preset)
	map_preset_btn.tooltip_text = "Cycle Battle Map Clutter preset: Clean (Recommended) -> Minimal -> Full.\nHotkey: V. Hold R anytime to peek Range Rings & Firing Arcs."
	map_preset_btn.pressed.connect(_cycle_map_preset)
	opt_ship_vis.add_child(map_preset_btn)
	clear_view_btn = Button.new()
	clear_view_btn.text = "Clear View (H)"
	clear_view_btn.tooltip_text = "Collapse or restore all floating HUD panels (Fleet Roster, Ship Card, Bridge Comms, Options) for an unobstructed map. Hotkey: H."
	clear_view_btn.pressed.connect(_toggle_clear_view)
	opt_ship_vis.add_child(clear_view_btn)
	for ml_spec in [
		{"k": "range_rings", "lbl": "Rings", "tip": "Always show missile & beam range rings (also shown automatically while aiming or holding R)."},
		{"k": "firing_arcs", "lbl": "Arcs", "tip": "Always show weapon firing arc wedges (also shown while aiming or holding R)."},
		{"k": "ghost_paths", "lbl": "Ghosts", "tip": "Always show predicted movement ghost trails (in Clean mode, hover the timeline strip to peek)."},
		{"k": "formation_guides", "lbl": "Form Guides", "tip": "Always show formation anchor crosses & settled station rings."},
		{"k": "ship_labels", "lbl": "Labels", "tip": "Show name labels on all ships (selected & hovered ships always show labels)."},
		{"k": "perf_readout", "lbl": "FPS", "tip": "Show bottom-right build & performance readout."},
	]:
		var mld: Dictionary = ml_spec
		var lk := str(mld["k"])
		var cb := CheckBox.new()
		cb.text = str(mld["lbl"])
		cb.button_pressed = map_overlay.layer_enabled(lk)
		cb.tooltip_text = str(mld["tip"])
		cb.toggled.connect(func(on: bool) -> void:
			map_overlay.set_layer(lk, on)
			queue_redraw()
		)
		opt_ship_vis.add_child(cb)
		map_layer_checks[lk] = cb

	activation_spin = SpinBox.new()
	activation_spin.min_value = 0.5
	activation_spin.max_value = 60.0
	activation_spin.step = 0.5
	activation_spin.value = 10.0
	activation_spin.suffix = " s"
	activation_spin.tooltip_text = "Ballistic coast: how long the salvo drifts inert before its drive lights."
	_option_item(opt_timing, "timer", "Activate after", CMD_WEAPONS_COL, activation_spin)

	sync_mode_option = OptionButton.new()
	sync_mode_option.add_icon_item(_icon("sync"), "Sync launch")
	sync_mode_option.add_icon_item(_icon("salvo"), "Sync impact")
	sync_mode_option.add_icon_item(_icon("sync"), "Linked salvo")
	_style_option(sync_mode_option, CMD_WEAPONS_COL)
	sync_mode_option.tooltip_text = "Sync launch: fire together.\nSync impact: stagger launches to arrive together.\nLinked salvo (C3.17): ships in light-speed comms range rendezvous and merge into ONE combined salvo."
	sync_mode_option.item_selected.connect(func(_index: int) -> void: _update_status())
	weapons.add_child(sync_mode_option)
	impact_delay_spin = SpinBox.new()
	impact_delay_spin.min_value = 5.0
	impact_delay_spin.max_value = 90.0
	impact_delay_spin.step = 0.5
	impact_delay_spin.value = 20.0
	impact_delay_spin.suffix = " s"
	impact_delay_spin.tooltip_text = "Sync impact: linked salvos time their launches to arrive together this long after the marked time."
	impact_delay_spin.value_changed.connect(func(_value: float) -> void: _update_status())
	_option_item(opt_timing, "sync", "Impact after", CMD_WEAPONS_COL, impact_delay_spin)

	launch_btn = Button.new()
	launch_btn.text = "Fire"
	_style_cmd(launch_btn, "salvo", CMD_WEAPONS_COL)
	launch_btn.tooltip_text = "Queue this salvo on the time bar at the marked time."
	launch_btn.pressed.connect(_on_launch)
	weapons.add_child(launch_btn)

	pod_box = HBoxContainer.new()
	pod_box.add_theme_constant_override("separation", 4)
	pod_box.visible = false
	pod_spin = SpinBox.new()
	pod_spin.min_value = 1
	pod_spin.max_value = 10
	pod_spin.value = 10
	pod_spin.suffix = " pods"
	pod_spin.tooltip_text = "Number of missile pods to roll (10 missiles/pod)."
	pod_spin.value_changed.connect(func(_v: float) -> void: _refresh_pod_controls())
	pod_box.add_child(pod_spin)
	pod_hold_check = CheckBox.new()
	pod_hold_check.text = "Hold"
	pod_hold_check.button_pressed = true
	pod_hold_check.tooltip_text = "Hold (Cold Stack): deployed pods wait silently in space until you click Ignite Pods.\nPods inherit your ship's exact momentum & heading — come to a complete stop to lay a stationary stealth minefield!\nUncheck to use timed auto-ignition (+Activate after)."
	pod_hold_check.toggled.connect(func(_on: bool) -> void: _refresh_pod_controls())
	pod_box.add_child(pod_hold_check)
	pod_roll_btn = Button.new()
	pod_roll_btn.text = "Roll Pods"
	_style_cmd(pod_roll_btn, "salvo", CMD_WEAPONS_COL)
	pod_roll_btn.tooltip_text = "Roll missile pods (10 missiles/pod). With Hold checked, stack pods across cycles and ignite on command!"
	pod_roll_btn.pressed.connect(_on_roll_pods_pressed)
	pod_box.add_child(pod_roll_btn)
	pod_ignite_btn = Button.new()
	pod_ignite_btn.text = "Ignite Pods"
	pod_ignite_btn.visible = false
	_style_cmd(pod_ignite_btn, "salvo", Color(1.0, 0.80, 0.25))
	pod_ignite_btn.tooltip_text = "Ignite staged cold pods onto your current target! (Hold Shift/Cmd/Ctrl to ignite ALL fleet staged pods.)"
	pod_ignite_btn.pressed.connect(_on_ignite_pods_pressed)
	pod_box.add_child(pod_ignite_btn)
	weapons.add_child(pod_box)

	lac_box = HBoxContainer.new()
	lac_box.add_theme_constant_override("separation", 4)
	lac_box.visible = false
	lac_launch_btn = Button.new()
	lac_launch_btn.text = "Launch LACs"
	_style_cmd(lac_launch_btn, "salvo", Color(0.32, 0.94, 0.68))
	lac_launch_btn.tooltip_text = "Launch up to this CLAC carrier's launch rate of embarked 6-craft LAC squadrons."
	lac_launch_btn.pressed.connect(_on_launch_lacs_pressed)
	lac_box.add_child(lac_launch_btn)
	lac_recover_btn = Button.new()
	lac_recover_btn.text = "Recover LACs"
	_style_cmd(lac_recover_btn, "escort", Color(0.32, 0.94, 0.68))
	lac_recover_btn.tooltip_text = "Recover & rearm friendly LAC squadrons within 6 hexes into open hangar bays."
	lac_recover_btn.pressed.connect(_on_recover_lacs_pressed)
	lac_box.add_child(lac_recover_btn)
	weapons.add_child(lac_box)

	unmask_qship_btn = Button.new()
	unmask_qship_btn.text = "UNMASK Q-SHIP!"
	unmask_qship_btn.visible = false
	_style_cmd(unmask_qship_btn, "manual_fire", Color(1.0, 0.74, 0.16))
	unmask_qship_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	unmask_qship_btn.tooltip_text = "Jettison false merchant hull panels to reveal concealed warship batteries!\nGrants 1 cycle of SURPRISE ALPHA-STRIKE (-2 MQL & +25% close-range damage) and shocks enemies within 40 hexes."
	unmask_qship_btn.pressed.connect(_on_unmask_qship_pressed)
	weapons.add_child(unmask_qship_btn)

	options_btn = Button.new()
	options_btn.text = "Options"
	options_btn.toggle_mode = true
	_style_cmd(options_btn, "options", CMD_WEAPONS_COL)
	options_btn.tooltip_text = "Toggle Weapons, Defense & Ship AI Options Drawer"
	options_btn.toggled.connect(func(on: bool) -> void:
		advanced_panel.visible = on
		if options_frame != null:
			options_frame.visible = on
			if on:
				options_frame.minimized = false
				_layout_tactical_hud()
				options_frame.move_to_front()
	)
	opt_close.pressed.connect(func() -> void: options_btn.button_pressed = false)

	# Campaign menu: a small popover (above the command bar, on the right) for the battle and
	# campaign buttons, so they don't crowd the Options drawer.
	var camp_flow := HFlowContainer.new()
	camp_flow.add_theme_constant_override("h_separation", 6)
	camp_flow.add_theme_constant_override("v_separation", 4)
	camp_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	campaign_row = camp_flow
	campaign_row.add_child(_group_heading("CAMPAIGN", Color(0.85, 0.75, 1.0)))
	campaign_panel = _section_panel(campaign_row, Color(0.12, 0.1, 0.2, 0.95), true)
	campaign_panel.visible = false
	campaign_panel.anchor_left = 1.0
	campaign_panel.anchor_right = 1.0
	campaign_panel.anchor_top = 1.0
	campaign_panel.anchor_bottom = 1.0
	campaign_panel.offset_right = -10.0
	campaign_panel.offset_left = -970.0
	campaign_panel.offset_top = -PANEL_H - 6.0
	campaign_panel.offset_bottom = -PANEL_H - 6.0
	campaign_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	campaign_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(campaign_panel)
	var campaign_btn := Button.new()
	campaign_btn.toggle_mode = true
	_style_cmd(campaign_btn, "campaign", CMD_TURN_COL)
	campaign_btn.tooltip_text = "Campaign: deploy, new game, strike colors, demand surrender, drydock, wardroom and campaign reset."
	campaign_btn.toggled.connect(func(on: bool) -> void:
		campaign_panel.visible = on
		if on:
			_layout_tactical_hud()
	)

	wedge_option = OptionButton.new()
	wedge_option.add_icon_item(_icon("wedge_level"), "Level", 0)
	wedge_option.add_icon_item(_icon("wedge_port"), "Port", 1)
	wedge_option.add_icon_item(_icon("wedge_starboard"), "Stbd", 2)
	_style_option(wedge_option, CMD_SHIP_COL)
	wedge_option.tooltip_text = "Wedge: roll the selected ship so its impeller wedge covers one broadside. Missiles hitting the wedge face a much harder ECM roll, but that broadside cannot fire or launch countermissiles."
	wedge_option.item_selected.connect(func(index: int) -> void:
		var side: String = ["", "port", "starboard"][index]
		_order_wedge(_active_friendly(), side)
		queue_redraw()
	)
	ship_box.add_child(wedge_option)

	cm_posture_option = OptionButton.new()
	cm_posture_option.add_icon_item(_icon("cm_0"), "CM manual", 0)
	cm_posture_option.add_icon_item(_icon("cm_1"), "CM light", 1)
	cm_posture_option.add_icon_item(_icon("cm_2"), "CM standard", 2)
	cm_posture_option.add_icon_item(_icon("cm_3"), "CM heavy", 3)
	_style_option(cm_posture_option, CMD_SHIP_COL)
	cm_posture_option.select(2)
	cm_posture_option.tooltip_text = "Countermissile posture for the selected ship or formation. Manual: the game pauses and you launch. Light / standard / heavy: the ship launches by itself once it has a good track, committing more of its array against bigger salvos."
	cm_posture_option.item_selected.connect(_on_cm_posture_selected)
	ship_box.add_child(cm_posture_option)

	alert_option = OptionButton.new()
	for level in ALERT_LEVELS:
		# The lamp's colour carries the level; the popup keeps the full names.
		alert_option.add_icon_item(CommandIconsType.texture("alert", ALERT_LAMP.get(level, Color.WHITE)), str(ALERT_NAMES[level]))
	alert_option.get_popup().add_theme_constant_override("icon_max_width", CMD_ICON_PX)
	alert_option.add_theme_constant_override("icon_max_width", CMD_ICON_PX)
	alert_option.select(1)
	alert_option.tooltip_text = "Crew alert level for the selected ship or formation. The bar under the ship is crew stamina.\nAction stations: +1 to crew actions, tires out in 5 minutes (then -1).\nHigh alert: no bonus, tires out in 10 minutes (then -1).\nAt ease: rests fully in 2.5 minutes, but a salvo that appears within %d hexes is a surprise: no ECM, PD or CMs against it." % int(SURPRISE_RANGE)
	alert_option.item_selected.connect(_on_alert_selected)
	ship_box.add_child(alert_option)

	ping_btn = Button.new()
	ping_btn.text = "Ping"
	_style_cmd(ping_btn, "ping", CMD_SENSORS_COL)
	ping_btn.tooltip_text = "Full active ping from the selected ship at the start of the next cycle (press again to cancel).\nThe pulse spreads at light speed (%d hexes/s) out to %d hexes. Each enemy ship it touches shows up once its echo gets back, and stays tracked for %d s.\nEvery enemy ship the pulse reaches learns where your pinging ship is and goes to action stations. One ping per ship every %d s." % [int(LightSpeedType.LIGHT_HEXES_PER_S), int(LightSpeedType.PING_RADIUS_HEXES), int(PING_HOLD_S), int(PING_COOLDOWN_S)]
	ping_btn.pressed.connect(_on_ping_pressed)
	sensors.add_child(ping_btn)

	silent_btn = Button.new()
	silent_btn.text = "Run silent"
	_style_cmd(silent_btn, "silent", CMD_SENSORS_COL)
	silent_btn.tooltip_text = "Run silent: the selected ship or formation cuts its emissions. Enemy passive sensors find it only within %d hexes instead of %d.\nThe drive is held to %d%% of top thrust while silent.\nPress again to go loud: it takes %d s, and until then the drive stays low and the crew is at -1.\nFiring a missile salvo, firing beams or pinging ends silent running at once. A silent ship holds its beams until the enemy has found it.\nCountermissiles, point defense, probes, satellites and minefields stay quiet." % [int(SilentRunningType.detect_range(PASSIVE_SHIP_RANGE, {"silent": "silent"})), int(PASSIVE_SHIP_RANGE), int(round(SilentRunningType.DRIVE_FACTOR * 100.0)), int(SilentRunningType.WAKE_S)]
	silent_btn.pressed.connect(_on_silent_pressed)
	sensors.add_child(silent_btn)

	fire_btn = Button.new()
	fire_btn.text = "Manual Fire"
	_style_cmd(fire_btn, "manual_fire", CMD_WEAPONS_COL)
	fire_btn.tooltip_text = "Manual Fire: a full salvo at the commit from the selected ship, or from every ship in the linked group.\nPress, then right-click an enemy ship to choose the target. Right-click anywhere else and each ship fires at its own target.\nEvery ready, loaded tube that bears fires (off-bore too if that option is on). Tubes held for queued time-bar salvos are left alone.\nAmber means a salvo is set for the commit; press again to cancel."
	fire_btn.pressed.connect(_on_fire_pressed)
	weapons.add_child(fire_btn)
	# Build 76: Marine boarding craft.
	board_btn = Button.new()
	board_btn.text = "Board"
	_style_cmd(board_btn, "board", CMD_WEAPONS_COL)
	board_btn.tooltip_text = "Board: send every boarding craft of the selected ship at an enemy ship at the commit.\nPress, then right-click an enemy ship (one that has struck its colours counts). It must be within %d hexes.\nEach craft carries %d Marines, %d decoy countermissiles and ECM. Ships within %d hexes of a craft shoot at it with their point defence; a ship at ease or one that has struck does not.\nBoarders get a slight bonus against a ship that has struck, is disabled, or was at ease when they launched.\nAboard, Marines and crew fight in rounds every %d s. Holding half the ship takes its bridge; holding all of it takes the ship. The crew fights back, and holdouts can rise even after a capture.\nA captured ship is out of the battle, joins your prizes, and its tactical plot shows you the enemy fleet for %d s.\nAmber means craft are set to launch; press again to cancel." % [int(BoardingType.LAUNCH_RANGE), BoardingType.MARINES_PER_CRAFT, BoardingType.CRAFT_CMS, int(BoardingType.DEFENSE_RANGE), int(BoardingType.ROUND_S), int(BoardingType.INTEL_HOLD_S)]
	board_btn.pressed.connect(boarding_ops._on_board_pressed)
	weapons.add_child(board_btn)
	weapons.add_child(options_btn)

	probe_btn = Button.new()
	probe_btn.text = "Probe"
	_style_cmd(probe_btn, "probe", CMD_SENSORS_COL)
	probe_btn.tooltip_text = "Launch a recon probe from the selected ship. Press, then right-click the map to aim it; it launches at the next commit.\nThe probe coasts with no drive (the enemy only notices it within %d hexes) and watches %d hexes around it. Its reports reach your ship by laser at light speed, so distant probe data arrives late.\n%d probes per ship; a probe runs for %d minutes." % [int(PROBE_DETECT_RANGE), int(PROBE_SENSOR_RANGE), PROBES_PER_SHIP, int(PROBE_LIFE_S / 60.0)]
	probe_btn.pressed.connect(_on_probe_pressed)
	sensors.add_child(probe_btn)

	# Pulse is a menu (Build 67): every one of your probes and satellites that can pulse is listed,
	# not only the selected ship's newest.
	var pulse_menu_btn := MenuButton.new()
	pulse_btn = pulse_menu_btn
	pulse_btn.text = "Pulse"
	_style_cmd(pulse_btn, "pulse", CMD_SENSORS_COL)
	pulse_btn.tooltip_text = "Choose which of your probes or satellites sends an active pulse at the next commit (choose it again to cancel).\nThe order reaches it at light speed. The pulse works like a ping from its position, and the echoes are relayed back to your ships.\nThe enemy learns where the probe is, not where your ship is. A probe can pulse once; a satellite once a minute.\nAmber means pulses are set for the commit."
	pulse_menu = pulse_menu_btn.get_popup()
	pulse_menu.add_theme_constant_override("icon_max_width", CMD_ICON_PX)
	pulse_menu.about_to_popup.connect(_fill_pulse_menu)
	pulse_menu.id_pressed.connect(_on_pulse_menu_chosen)
	pulse_menu.hide_on_checkable_item_selection = false
	sensors.add_child(pulse_btn)

	sat_btn = Button.new()
	sat_btn.text = "Satellite"
	_style_cmd(sat_btn, "satellite", CMD_SENSORS_COL)
	sat_btn.tooltip_text = "Drop a recon satellite where the selected ship is at the next commit (press again to cancel).\nIt holds station, runs for the whole battle and is only noticed within %d hexes. It watches %d hexes and reports by laser at light speed.\nUse Pulse to make it ping (once a minute); each pulse gives its position away. %d per ship." % [int(SAT_DETECT_RANGE), int(PROBE_SENSOR_RANGE), SATS_PER_SHIP]
	sat_btn.pressed.connect(_on_sat_pressed)
	sensors.add_child(sat_btn)

	mine_btn = Button.new()
	mine_btn.text = "Minefield"
	_style_cmd(mine_btn, "mine", CMD_SENSORS_COL)
	mine_btn.tooltip_text = "Lay a minefield where the selected ship is at the next commit (press again to cancel).\n%d pods of %d missiles. It identifies enemy ships within %d hexes (the red ring) and fires one pod at the nearest every %d s.\nPartly stealthy: the enemy only finds it within %d hexes, or once it fires. An enemy commander who knows of it may shoot at it before passing through. %d per ship." % [MINE_PODS, MINE_POD_MISSILES, int(MINE_SENSOR_RANGE), int(MINE_VOLLEY_GAP), int(MINE_DETECT_RANGE), MINES_PER_SHIP]
	mine_btn.pressed.connect(_on_mine_pressed)
	sensors.add_child(mine_btn)

	formation_option = OptionButton.new()
	for entry in FORMATION_TYPES:
		formation_option.add_icon_item(_icon("formation"), str(entry[1]))
	_style_option(formation_option, CMD_FORM_COL)
	formation_option.tooltip_text = "Formation for the selected group (Cmd-click or box-select ships first), or the whole fleet if one ship is selected.\nThe flagship guides: the wheel and throttle steer the guide and the others keep station on it.\nTo take one ship out: Option-click it, then give it a move, heading or throttle order.\nScreen at 3 hexes or less lets escorts share point defense."
	formation_option.item_selected.connect(_on_formation_selected)
	form_box.add_child(formation_option)
	formation_spacing_spin = SpinBox.new()
	formation_spacing_spin.min_value = 2.0
	formation_spacing_spin.max_value = 40.0
	formation_spacing_spin.step = 1.0
	formation_spacing_spin.value = FORMATION_DEFAULT_SPACING
	formation_spacing_spin.suffix = " hx"
	formation_spacing_spin.tooltip_text = "Hexes between ships in the formation."
	formation_spacing_spin.value_changed.connect(_on_formation_spacing_changed)
	form_box.add_child(formation_spacing_spin)
	formation_preset_btn = MenuButton.new()
	formation_preset_btn.text = "Presets ▾"
	formation_preset_btn.tooltip_text = "1-click tactical formation presets (Wall of Battle, Tight Escort Screen, Assault Wedge, Breakthrough Column) or save your current formation."
	formation_preset_btn.about_to_popup.connect(func() -> void: _refresh_formation_presets_menu(formation_preset_btn, false))
	formation_preset_btn.get_popup().id_pressed.connect(func(id: int) -> void: _on_formation_preset_picked(id, false))
	form_box.add_child(formation_preset_btn)

	broadside_btn = Button.new()
	broadside_btn.text = "Broadside"
	_style_cmd(broadside_btn, "broadside", CMD_FORM_COL)
	broadside_btn.tooltip_text = "Plan the heading that brings the most tubes to bear on the enemy, choosing the turn closest to your current plan. In a linked group, every ship in the group turns."
	broadside_btn.pressed.connect(_on_broadside)
	form_box.add_child(broadside_btn)

	resume_btn = Button.new()
	resume_btn.text = "Resume"
	resume_btn.custom_minimum_size = Vector2(76.0, 34.0)
	_style_cmd(resume_btn, "resume", CMD_TURN_COL)
	resume_btn.tooltip_text = "Carry on with the cycle after a pause for an incoming salvo."
	resume_btn.disabled = true
	resume_btn.pressed.connect(_on_resume)
	turn_left.add_child(resume_btn)

	commit_btn = Button.new()
	commit_btn.text = "Commit 10 s"
	commit_btn.custom_minimum_size = Vector2(118.0, 34.0)
	_style_cmd(commit_btn, "commit", CMD_TURN_COL)
	commit_btn.tooltip_text = "Run the next 10 s with the orders you have set. Amber buttons are what happens at the commit."
	commit_btn.pressed.connect(_on_commit)
	turn_left.add_child(commit_btn)
	# Build 132/134: Instant 1-click CIC speed toggle buttons (0.5x / 1x / 2x / 4x / 8x) flanking right of TimelineStrip.
	var speed_row := HBoxContainer.new()
	speed_row.add_theme_constant_override("separation", 2)
	speed_btns.clear()
	for sp_raw in SPEED_CHOICES:
		var sp := float(sp_raw)
		var sb_btn := Button.new()
		sb_btn.text = speed_label(sp)
		sb_btn.focus_mode = Control.FOCUS_NONE
		sb_btn.custom_minimum_size = Vector2(34.0, 28.0)
		sb_btn.add_theme_font_size_override("font_size", 11)
		sb_btn.tooltip_text = "Set execution speed to %s (hotkeys: [ and ])." % speed_label(sp)
		sb_btn.pressed.connect(func() -> void:
			_set_sim_speed(sp, "CIC toggle")
		)
		speed_row.add_child(sb_btn)
		speed_btns[sp] = sb_btn
	turn_right.add_child(speed_row)
	_sync_speed_buttons()
	auto_slow_check = CheckBox.new()
	auto_slow_check.text = "Auto 1x"
	auto_slow_check.button_pressed = auto_slow_enabled
	auto_slow_check.tooltip_text = "Drop back to 1x automatically when a new enemy ship is spotted or an incoming salvo is detected within 40 hexes."
	auto_slow_check.toggled.connect(func(on: bool) -> void:
		auto_slow_enabled = on
	)
	_style_check(auto_slow_check, "commit", CMD_TURN_COL)
	turn_right.add_child(auto_slow_check)
	turn_right.add_child(campaign_btn)

	new_game_btn = Button.new()
	new_game_btn.text = "New game..."
	new_game_btn.tooltip_text = "Ends this battle and starts a new one. Press again within 3 seconds to confirm."
	new_game_btn.pressed.connect(_on_new_game_pressed)
	var deploy_btn := Button.new()
	deploy_btn.text = "Deploy..."
	deploy_btn.tooltip_text = "Choose the ships for each side and the starting distance, then start a new battle."
	deploy_btn.pressed.connect(_on_deploy_pressed)
	campaign_row.add_child(deploy_btn)
	campaign_row.add_child(new_game_btn)

	strike_btn = Button.new()
	strike_btn.text = "Strike colors..."
	strike_btn.tooltip_text = "Surrender the selected ship. It leaves the battle, and the enemy scores fewer points than for destroying it (D2.224). Press again within 3 seconds to confirm."
	strike_btn.pressed.connect(strike_ops._on_strike_pressed)
	campaign_row.add_child(strike_btn)

	demand_btn = Button.new()
	demand_btn.text = "Demand surrender"
	demand_btn.tooltip_text = "Hail the enemy at the next commit and demand that their whole fleet strike.\nThe message goes from your flagship to the enemy's senior officer at light speed, and the answer comes back the same way.\nThey weigh the state of both fleets, and their commander's personality shifts the odds. Nobody surrenders at even odds.\nNeeds at least one enemy ship on your sensors. One demand every %d s; each refusal makes the next one harder." % int(DEMAND_COOLDOWN_S)
	demand_btn.pressed.connect(strike_ops._on_demand_pressed)
	campaign_row.add_child(demand_btn)

	withdraw_btn = Button.new()
	withdraw_btn.text = "Withdraw fleet"
	withdraw_btn.tooltip_text = "Your flagship orders every ship to withdraw. The order reaches each ship at light speed; it then makes at full burn for the closest map edge that is not toward the enemy (ships of a formation go together). A ship that touches the white edge leaves the battle: safe, and worth a quarter of its points to the enemy (half if it left disabled).\nPress again (it reads Cancel withdrawal) to call it off; ships then coast until you give new orders. Giving a ship new helm orders also ends its withdrawal."
	withdraw_btn.pressed.connect(withdraw_ops._on_withdraw_pressed)
	campaign_row.add_child(withdraw_btn)

	drydock_btn = Button.new()
	drydock_btn.text = "Drydock"
	drydock_btn.tooltip_text = "Repair systems destroyed in earlier battles, then restart this battle. Only before the first cycle. (Build 83: repairs are free between battles, so there is normally nothing to do here.)"
	drydock_btn.pressed.connect(_on_drydock_pressed)
	campaign_row.add_child(drydock_btn)
	wardroom_btn = Button.new()
	wardroom_btn.text = "Wardroom"
	wardroom_btn.tooltip_text = "Officer roster: transfer officers to BuPers or spend requisition points on better ones. Changes allowed before the first cycle or after the battle."
	wardroom_btn.pressed.connect(_on_wardroom_pressed)
	campaign_row.add_child(wardroom_btn)
	reset_campaign_btn = Button.new()
	reset_campaign_btn.text = "Reset campaign..."
	reset_campaign_btn.tooltip_text = "Erase the saved campaign: officers, XP, drydock list and requisition points. Press again within 3 seconds to confirm."
	reset_campaign_btn.pressed.connect(_on_reset_campaign_pressed)
	campaign_row.add_child(reset_campaign_btn)
	var tac_menu_btn := Button.new()
	tac_menu_btn.text = "Menu"
	tac_menu_btn.icon = StrategicIconsType.get_icon("menu", Color(0.84, 0.90, 0.96))
	tac_menu_btn.tooltip_text = "Game Menu (ESC) — Save, Load, Settings, Quick Skirmish, Main Menu, Exit."
	tac_menu_btn.pressed.connect(func() -> void: _open_pause_menu("tactical"))
	campaign_row.add_child(tac_menu_btn)

	strategic_return_btn = Button.new()
	strategic_return_btn.text = "Return to Strategic Map ->"
	strategic_return_btn.anchor_left = 0.5
	strategic_return_btn.anchor_right = 0.5
	strategic_return_btn.anchor_top = 0.0
	strategic_return_btn.anchor_bottom = 0.0
	strategic_return_btn.offset_left = 276.0
	strategic_return_btn.offset_right = 466.0
	strategic_return_btn.offset_top = 14.0
	strategic_return_btn.offset_bottom = 48.0
	strategic_return_btn.clip_text = true
	strategic_return_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	strategic_return_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.68))
	strategic_return_btn.visible = false
	strategic_return_btn.pressed.connect(_finish_strategic_battle)
	add_child(strategic_return_btn)

	# Build 109: Centered After-Action Battle Report popup when a Strategic Campaign battle ends
	strategic_result_panel = PanelContainer.new()
	strategic_result_panel.anchor_left = 0.5
	strategic_result_panel.anchor_right = 0.5
	strategic_result_panel.anchor_top = 0.5
	strategic_result_panel.anchor_bottom = 0.5
	strategic_result_panel.offset_left = -280.0
	strategic_result_panel.offset_right = 280.0
	strategic_result_panel.offset_top = -195.0
	strategic_result_panel.offset_bottom = 195.0
	var r_sb := StyleBoxFlat.new()
	r_sb.bg_color = Color(0.03, 0.05, 0.10, 0.97)
	r_sb.border_color = Color(0.42, 0.90, 1.0, 0.92)
	r_sb.set_border_width_all(2)
	r_sb.set_corner_radius_all(6)
	r_sb.content_margin_left = 16.0
	r_sb.content_margin_right = 16.0
	r_sb.content_margin_top = 14.0
	r_sb.content_margin_bottom = 14.0
	strategic_result_panel.add_theme_stylebox_override("panel", r_sb)
	strategic_result_panel.visible = false
	add_child(strategic_result_panel)
	var sr_v := VBoxContainer.new()
	sr_v.add_theme_constant_override("separation", 10)
	strategic_result_panel.add_child(sr_v)
	strategic_result_title = Label.new()
	strategic_result_title.text = "STRATEGIC BATTLE COMPLETE"
	strategic_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	strategic_result_title.add_theme_font_size_override("font_size", 18)
	sr_v.add_child(strategic_result_title)
	strategic_result_body = RichTextLabel.new()
	strategic_result_body.bbcode_enabled = true
	strategic_result_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	strategic_result_body.add_theme_font_size_override("normal_font_size", 12)
	sr_v.add_child(strategic_result_body)
	var sr_btns := HBoxContainer.new()
	sr_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	sr_btns.add_theme_constant_override("separation", 14)
	sr_v.add_child(sr_btns)
	var sr_apply := Button.new()
	sr_apply.text = "Apply Results & Return to Strategic Map"
	sr_apply.custom_minimum_size = Vector2(275.0, 40.0)
	sr_apply.add_theme_color_override("font_color", Color(0.45, 1.0, 0.68))
	sr_apply.pressed.connect(_finish_strategic_battle)
	sr_btns.add_child(sr_apply)
	var sr_review := Button.new()
	sr_review.text = "Stay & Review Replay"
	sr_review.custom_minimum_size = Vector2(165.0, 40.0)
	sr_review.pressed.connect(func() -> void:
		strategic_result_panel.visible = false
		if strategic_return_btn != null:
			strategic_return_btn.visible = true
			move_child(strategic_return_btn, get_child_count() - 1)
			_layout_tactical_hud()
	)
	sr_btns.add_child(sr_review)

	var row3 := HFlowContainer.new()
	row3.alignment = FlowContainer.ALIGNMENT_CENTER
	row3.add_theme_constant_override("h_separation", 10)
	row3.add_theme_constant_override("v_separation", 4)
	row3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var grp_lbl := Label.new()
	grp_lbl.text = "GRP"
	grp_lbl.add_theme_font_size_override("font_size", 10)
	grp_lbl.add_theme_color_override("font_color", Color(CMD_GROUPS_COL, 0.85))
	groups_box.add_child(grp_lbl)
	var groups_row := groups_box
	for n in range(1, 10):
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 0)
		var chip := Button.new()
		chip.text = str(n)
		chip.focus_mode = Control.FOCUS_NONE
		chip.custom_minimum_size = Vector2(24, 0)
		chip.add_theme_font_size_override("font_size", 11)
		chip.tooltip_text = "Tactical Fleet / Control Group %d. Cmd/Ctrl+%d assigns selection, %d recalls fleet (double-tap focuses), Alt+%d or right-click disbands." % [n, n, n, n]
		chip.pressed.connect(_recall_group.bind(n))
		chip.gui_input.connect(_on_chip_input.bind(n))
		pair.add_child(chip)
		group_chips.append(chip)
		var lead_btn := Button.new()
		lead_btn.text = "L"
		lead_btn.focus_mode = Control.FOCUS_NONE
		lead_btn.custom_minimum_size = Vector2(18, 0)
		lead_btn.add_theme_font_size_override("font_size", 10)
		lead_btn.tooltip_text = "Make the selected ship the lead of control group %d. Recalling the group selects its lead." % n
		lead_btn.pressed.connect(_set_group_lead.bind(n))
		pair.add_child(lead_btn)
		groups_row.add_child(pair)
	panel.add_child(line2)
	var row3_panel := _section_panel(row3, Color(0.05, 0.08, 0.12, 0.92))
	row3_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	helm_bar_panel = row3_panel
	panel.add_child(row3_panel)
	# Build 77: wedge, CM posture, alert, formation, spacing, broadside and silent running moved to
	# the ship menu (right-click one of your ships). The controls stay, hidden, holding the choices.
	ship_box.get_parent().visible = false
	form_box.get_parent().visible = false
	silent_btn.visible = false
	ship_menu_ops._build_ship_menu()

	var thrust_grp := HBoxContainer.new()
	thrust_grp.add_theme_constant_override("separation", 5)
	thrust_grp.add_child(t_label)
	thrust_grp.add_child(thrust_slider)
	throttle_label = Label.new()
	thrust_grp.add_child(throttle_label)
	row3.add_child(thrust_grp)
	var tl := Label.new()
	tl.text = "Time in turn:"

	time_slider = HSlider.new()
	time_slider.min_value = 0.0
	time_slider.max_value = CYCLE_SECONDS
	time_slider.step = 0.5
	time_slider.value = 5.0
	time_slider.custom_minimum_size = Vector2(260, 0)
	_style_slider(time_slider)
	time_slider.value_changed.connect(_on_time_changed)
	time_slider.visible = false   # planned time is set on the timeline strip; the slider only holds the value
	row3.add_child(time_slider)
	early_btn = Button.new()
	early_btn.text = "Early"
	early_btn.pressed.connect(func() -> void: time_slider.value = 0.0)
	row3.add_child(early_btn)
	middle_btn = Button.new()
	middle_btn.text = "Middle"
	middle_btn.pressed.connect(func() -> void: time_slider.value = 5.0)
	row3.add_child(middle_btn)
	late_btn = Button.new()
	late_btn.text = "Late"
	late_btn.pressed.connect(func() -> void: time_slider.value = 10.0)
	row3.add_child(late_btn)
	# The time bar at the top sets the time now; these stay as hidden holders.
	for timing_btn in [early_btn, middle_btn, late_btn]:
		timing_btn.visible = false

	time_label = Label.new()
	row3.add_child(time_label)

	var maneuver_grp := HBoxContainer.new()
	maneuver_grp.add_theme_constant_override("separation", 5)
	maneuver_option = OptionButton.new()
	for entry in MANEUVERS:
		maneuver_option.add_item(str(entry[1]))
	maneuver_option.tooltip_text = "A maneuver to queue on the time bar, at the time the slider shows. It applies to the selected ship, or to every ship in its formation."
	maneuver_grp.add_child(maneuver_option)
	maneuver_btn = Button.new()
	maneuver_btn.text = "+ Maneuver"
	maneuver_btn.tooltip_text = "Add the chosen maneuver to the time bar at the slider time. Example: T+0 Broadside, T+4 salvo, T+6 Turn back, T+6 Resume thrust."
	maneuver_btn.pressed.connect(_on_queue_maneuver)
	maneuver_grp.add_child(maneuver_btn)
	carryover_check = CheckBox.new()
	carryover_check.text = "+10s Next"
	carryover_check.tooltip_text = "Carryover: schedule this maneuver for the next cycle (T+10..T+20 s); it automatically shifts into next turn's timeline."
	maneuver_grp.add_child(carryover_check)
	row3.add_child(maneuver_grp)

	var order_grp := HBoxContainer.new()
	order_grp.add_theme_constant_override("separation", 5)
	var clear_btn := Button.new()
	clear_btn.text = "Clear"
	clear_btn.tooltip_text = "Remove every queued order for this cycle."
	clear_btn.pressed.connect(_on_clear_queue)
	order_grp.add_child(clear_btn)

	order_list = OptionButton.new()
	order_list.custom_minimum_size = Vector2(160, 0)
	order_list.tooltip_text = "Queued orders, in time order. Pick one and press Remove to take it off the time bar."
	order_grp.add_child(order_list)
	remove_order_btn = Button.new()
	remove_order_btn.text = "Remove"
	remove_order_btn.tooltip_text = "Remove the order picked in the list. Its tubes or countermissiles are freed for other orders."
	remove_order_btn.pressed.connect(_on_remove_order)
	order_grp.add_child(remove_order_btn)
	row3.add_child(order_grp)

	fleet_roster = FleetRosterType.new()
	fleet_roster.custom_minimum_size = Vector2(ROSTER_W, 26.0 + 44.0 * 3.0 + 6.0 + 26.0)
	fleet_roster.picked_with_mods.connect(_on_roster_picked_ex)
	add_child(fleet_roster)
	place_panel = PanelContainer.new()
	place_panel.anchor_left = 0.5
	place_panel.anchor_right = 0.5
	place_panel.offset_left = -300.0
	place_panel.offset_right = 300.0
	place_panel.offset_top = 90.0
	place_panel.offset_bottom = 140.0
	place_panel.visible = false
	var place_row := HBoxContainer.new()
	place_panel.add_child(place_row)
	place_formation_option = OptionButton.new()
	for i in range(1, FORMATION_TYPES.size()):
		place_formation_option.add_item(str(FORMATION_TYPES[i][1]), i)
	place_row.add_child(place_formation_option)
	place_spacing_spin = SpinBox.new()
	place_spacing_spin.min_value = 4.0
	place_spacing_spin.max_value = 60.0
	place_spacing_spin.step = 1.0
	place_spacing_spin.value = FORMATION_DEFAULT_SPACING
	place_row.add_child(place_spacing_spin)
	place_preset_btn = MenuButton.new()
	place_preset_btn.text = "Presets ▾"
	place_preset_btn.tooltip_text = "Apply a 1-click formation preset during pre-battle placement."
	place_preset_btn.about_to_popup.connect(func() -> void: _refresh_formation_presets_menu(place_preset_btn, true))
	place_preset_btn.get_popup().id_pressed.connect(func(id: int) -> void: _on_formation_preset_picked(id, true))
	place_row.add_child(place_preset_btn)
	var form_btn := Button.new()
	form_btn.text = "Form up selected"
	form_btn.tooltip_text = "Ctrl/Cmd-click two or more ships, pick a formation, then press this."
	form_btn.pressed.connect(_on_place_form_pressed)
	place_row.add_child(form_btn)
	var start_btn := Button.new()
	start_btn.text = "Start battle"
	start_btn.pressed.connect(_on_start_battle_pressed)
	place_row.add_child(start_btn)
	add_child(place_panel)
	# Build 133: TimelineStrip is docked bottom-center below the Command Rail inside cmd_panel.
	timeline_strip = TimelineStripType.new()
	timeline_strip.custom_minimum_size = Vector2(540.0, 62.0)
	timeline_strip.scrubbed.connect(_on_timeline_scrubbed)
	ship_card = ShipCardType.new()
	ship_card.custom_minimum_size = Vector2(340.0, 560.0)
	ship_card.visible = false
	add_child(ship_card)
	salvo_card = SalvoCardType.new()
	salvo_card.custom_minimum_size = Vector2(340.0, 420.0)
	salvo_card.visible = false
	add_child(salvo_card)
	_build_panel_frames()


	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	row2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cm_section_panel = _section_panel(row2, Color(0.12, 0.09, 0.05, 0.92))
	cm_section_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(cm_section_panel)
	var cm_header := Label.new()
	cm_header.text = "INCOMING"
	cm_header.add_theme_color_override("font_color", Color(1.0, 0.75, 0.35))
	row2.add_child(cm_header)
	selected_label = Label.new()
	selected_label.text = "Select an incoming salvo."
	selected_label.custom_minimum_size = Vector2(120, 0)
	selected_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selected_label.clip_text = true
	selected_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row2.add_child(selected_label)
	var next_btn := Button.new()
	next_btn.text = "Next"
	next_btn.tooltip_text = "Select the next incoming enemy salvo."
	next_btn.pressed.connect(_select_next)
	row2.add_child(next_btn)
	var cm_launch_grp := HBoxContainer.new()
	cm_launch_grp.add_theme_constant_override("separation", 5)
	var cm_label := Label.new()
	cm_label.text = "CM"
	cm_launch_grp.add_child(cm_label)
	cm_spin = SpinBox.new()
	cm_spin.min_value = 10
	cm_spin.max_value = 100
	cm_spin.step = 10
	cm_spin.value = 50
	cm_spin.suffix = "%"
	cm_spin.tooltip_text = "Percentage of the selected ship's surviving CM array committed to this incoming salvo."
	cm_launch_grp.add_child(cm_spin)
	cm_btn = Button.new()
	cm_btn.text = "Queue CM"
	cm_btn.pressed.connect(_on_launch_cm)
	cm_launch_grp.add_child(cm_btn)
	row2.add_child(cm_launch_grp)

	# Build 134: Compact Groups + Replay trigger live cleanly on Tier 2 (row3); full Replay transport only opens in replay_mode.
	row3.add_child(groups_box)
	var replay_compact := HBoxContainer.new()
	replay_compact.add_theme_constant_override("separation", 4)
	replay_review_btn = Button.new()
	replay_review_btn.text = "Replay"
	replay_review_btn.focus_mode = Control.FOCUS_NONE
	replay_review_btn.tooltip_text = "Watch a finished cycle again. Pick which one in the list."
	replay_review_btn.disabled = true
	replay_review_btn.pressed.connect(_enter_replay)
	replay_compact.add_child(replay_review_btn)
	replay_cycle_option = OptionButton.new()
	replay_cycle_option.focus_mode = Control.FOCUS_NONE
	replay_cycle_option.tooltip_text = "Select any completed cycle from this battle"
	replay_cycle_option.add_item("No cycles")
	replay_cycle_option.disabled = true
	replay_compact.add_child(replay_cycle_option)
	row3.add_child(replay_compact)

	var replay_row := HFlowContainer.new()
	replay_row.alignment = FlowContainer.ALIGNMENT_CENTER
	replay_row.add_theme_constant_override("h_separation", 6)
	replay_row.add_theme_constant_override("v_separation", 4)
	replay_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	replay_section_panel = _section_panel(replay_row, Color(0.05, 0.07, 0.06, 0.92))
	replay_section_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	replay_section_panel.visible = false
	panel.add_child(replay_section_panel)
	var replay_transport := HBoxContainer.new()
	replay_transport.add_theme_constant_override("separation", 4)
	replay_start_btn = Button.new()
	replay_start_btn.text = "|<"
	replay_start_btn.pressed.connect(func() -> void: _set_replay_time(0.0))
	replay_transport.add_child(replay_start_btn)
	replay_prev_btn = Button.new()
	replay_prev_btn.text = "< Event"
	replay_prev_btn.pressed.connect(_replay_previous_event)
	replay_transport.add_child(replay_prev_btn)
	replay_play_btn = Button.new()
	replay_play_btn.text = "Play"
	replay_play_btn.pressed.connect(_toggle_replay_play)
	replay_transport.add_child(replay_play_btn)
	replay_next_btn = Button.new()
	replay_next_btn.text = "Event >"
	replay_next_btn.pressed.connect(_replay_next_event)
	replay_transport.add_child(replay_next_btn)
	replay_end_btn = Button.new()
	replay_end_btn.text = ">|"
	replay_end_btn.pressed.connect(func() -> void: _set_replay_time(CYCLE_SECONDS))
	replay_transport.add_child(replay_end_btn)
	replay_row.add_child(replay_transport)
	replay_slider = HSlider.new()
	replay_slider.min_value = 0.0
	replay_slider.max_value = CYCLE_SECONDS
	replay_slider.step = 0.05
	replay_slider.custom_minimum_size = Vector2(200, 0)
	_style_slider(replay_slider, Color(1.0, 0.72, 0.2, 0.55))
	replay_slider.value_changed.connect(_on_replay_slider_changed)
	replay_row.add_child(replay_slider)
	replay_label = Label.new()
	replay_label.text = "Replay unavailable"
	replay_row.add_child(replay_label)
	replay_speed_option = OptionButton.new()
	for speed_text in ["0.25x", "0.5x", "1x", "2x", "4x"]:
		replay_speed_option.add_item(speed_text)
	replay_speed_option.select(2)
	replay_speed_option.item_selected.connect(_on_replay_speed_selected)
	replay_row.add_child(replay_speed_option)
	replay_reset_camera_btn = Button.new()
	replay_reset_camera_btn.text = "Reset camera"
	replay_reset_camera_btn.disabled = true
	replay_reset_camera_btn.pressed.connect(_reset_replay_camera)
	replay_row.add_child(replay_reset_camera_btn)
	replay_exit_btn = Button.new()
	replay_exit_btn.text = "Exit replay"
	replay_exit_btn.disabled = true
	replay_exit_btn.pressed.connect(_exit_replay)
	replay_row.add_child(replay_exit_btn)
	# Amber replay controls. This must run after the buttons above exist.
	for amber_button in [replay_review_btn, replay_start_btn, replay_prev_btn, replay_play_btn, replay_next_btn, replay_end_btn, replay_reset_camera_btn, replay_exit_btn]:
		amber_button.add_theme_color_override("font_color", Color(1.0, 0.8, 0.45))
	replay_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.45))
	replay_event_detail = RichTextLabel.new()
	replay_event_detail.bbcode_enabled = true
	replay_event_detail.fit_content = false
	replay_event_detail.custom_minimum_size = Vector2(0, 62)
	replay_event_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(replay_event_detail)
	# Build 134: Unified Bottom-Center WEGO Execution Deck — Commit/Resume | TimelineStrip | Speed/Auto/Campaign.
	var wego_row := HBoxContainer.new()
	wego_row.alignment = BoxContainer.ALIGNMENT_CENTER
	wego_row.add_theme_constant_override("separation", 12)
	wego_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wego_row.add_child(turn_left)
	wego_row.add_child(timeline_strip)
	wego_row.add_child(turn_right)
	timeline_holder = _section_panel(wego_row, Color(0.04, 0.07, 0.11, 0.94))
	timeline_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(timeline_holder)

	log_box = RichTextLabel.new()
	log_box.bbcode_enabled = true
	log_box.selection_enabled = true
	log_box.focus_mode = Control.FOCUS_ALL
	log_box.mouse_filter = Control.MOUSE_FILTER_STOP
	log_box.scroll_following = true
	# A dark backing so the log reads over the map, and a visible scroll bar for going back through it.
	var log_style := StyleBoxFlat.new()
	log_style.bg_color = Color(0.03, 0.05, 0.08, 0.93)
	log_style.border_color = Color(0.2, 0.34, 0.45, 0.8)
	log_style.set_border_width_all(1)
	log_style.set_corner_radius_all(4)
	log_style.content_margin_left = 10
	log_style.content_margin_right = 6
	log_style.content_margin_top = 8
	log_style.content_margin_bottom = 8
	log_box.add_theme_stylebox_override("normal", log_style)
	log_box.add_theme_stylebox_override("focus", log_style)
	log_box.add_theme_constant_override("line_separation", 3)
	log_box.gui_input.connect(_on_log_input)
	# Log opens upward from the Messages button, on the right, clear of the fleet roster and the ship card.
	log_box.anchor_left = 1.0
	log_box.anchor_right = 1.0
	log_box.anchor_top = 1.0
	log_box.anchor_bottom = 1.0
	log_box.offset_left = -630.0
	log_box.offset_top = -372.0
	log_box.offset_right = -10.0
	log_box.offset_bottom = -52.0
	log_box.visible = false
	add_child(log_box)

	msg_btn = Button.new()
	msg_btn.text = "Messages"
	msg_btn.toggle_mode = true
	msg_btn.anchor_left = 1.0
	msg_btn.anchor_right = 1.0
	msg_btn.anchor_top = 1.0
	msg_btn.anchor_bottom = 1.0
	msg_btn.offset_left = -130.0
	msg_btn.offset_top = -42.0
	msg_btn.offset_right = -10.0
	msg_btn.offset_bottom = -10.0
	msg_btn.toggled.connect(_on_messages_toggled)
	last_log_label = Label.new()
	last_log_label.anchor_left = 1.0
	last_log_label.anchor_right = 1.0
	last_log_label.anchor_top = 1.0
	last_log_label.anchor_bottom = 1.0
	last_log_label.offset_left = -760.0
	last_log_label.offset_right = -140.0
	last_log_label.offset_top = -42.0
	last_log_label.offset_bottom = -10.0
	last_log_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	last_log_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	last_log_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	last_log_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	last_log_label.add_theme_color_override("font_color", Color(0.62, 0.72, 0.8))
	add_child(last_log_label)
	add_child(msg_btn)

	copy_btn = Button.new()
	copy_btn.text = "Copy all"
	copy_btn.anchor_left = 1.0
	copy_btn.anchor_right = 1.0
	copy_btn.anchor_top = 1.0
	copy_btn.anchor_bottom = 1.0
	copy_btn.offset_left = -250.0
	copy_btn.offset_top = -42.0
	copy_btn.offset_right = -138.0
	copy_btn.offset_bottom = -10.0
	copy_btn.pressed.connect(_on_copy_messages)
	copy_btn.visible = false
	add_child(copy_btn)
	_layout_tactical_hud()
	call_deferred("_layout_tactical_hud")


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
		"max_speed": top_thrust * 0.5 * speed_factor,         # HOUSE: hexes per second
		"pos": pos,
		"vel": Vector2.ZERO,
		"facing": facing,
		"plan_facing": facing,
		"plan_thrust": 0.0,
		"coast": false,
		"cm_posture": "standard",
		"cm_reserve": 0,
		"cm_cover": false,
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
	_make_names_unique()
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
			return "%s-class contact %d" % [str(s.get("data", {}).get("name", "unknown")), _contact_number(str(s["id"]))]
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
	var side := "hostile" if _is_hostile(s) else "friendly"
	var all: Array = friendlies if _is_hostile(s) else hostiles
	var out: Array = []
	for e in all:
		if not _boarders_aboard(e as Dictionary, side):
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


# Nearest living enemy of a ship. With only_known, friendlies only consider enemies their sensors hold.
func _nearest_enemy(s: Dictionary, only_known: bool = false) -> Dictionary:
	var s_pos := Vector2(s["pos"])
	if not only_known:
		var grid: SpatialGrid = spatial_grid_friendly if _is_hostile(s) else spatial_grid_hostile
		if grid != null and grid.size() > 0:
			var near := grid.nearest(s_pos, 240.0)
			if not near.is_empty():
				return near
	var best := {}
	var best_d2 := INF
	for e in _enemies_of(s):
		if not bool(e["alive"]):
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
		return _nearest_enemy(s)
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
	var palette: Array = HOSTILE_COLORS if _is_hostile(s) else FRIENDLY_COLORS
	return palette[int(s.get("slot", 0)) % palette.size()]


func _active_friendly() -> Dictionary:
	var s := _ship(selected_ship)
	if not s.is_empty() and not _is_hostile(s) and bool(s["alive"]):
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
const FORMATION_TYPES := [["none", "No formation"], ["abreast", "Line abreast"], ["ahead", "Line ahead"], ["wedge", "Wedge"], ["echelon", "Echelon"], ["screen", "Screen"]]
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
func _steer_formations(lookup: Dictionary, live: bool, anchors: Dictionary) -> void:
	for fid in formations.keys():
		var form: Dictionary = formations[fid]
		var members := _formation_members(form, lookup)
		if live and members.size() != (form.get("offsets", []) as Array).size():
			# Someone was lost: re-plan the stations for the ships that are left.
			if members.size() < 2:
				for s in members:
					s["formation_id"] = 0
				formations.erase(fid)
				continue
			_plan_formation(fid, members, true)
			members = _formation_members(form, lookup)
			anchors[fid] = form["anchor"]
		var anchor: Dictionary = anchors.get(fid, {})
		if anchor.is_empty():
			continue
		var offsets: Array = form["offsets"]
		var form_vel := Vector2(anchor["vel"])
		var form_heading := float(anchor["plan_facing"])
		for k in range(mini(members.size(), offsets.size())):
			var s: Dictionary = members[k]
			if live and _disabled_reason(s) != "":
				continue
			# The formation cut its drive (Broadside): everyone turns with it and coasts.
			if bool(anchor.get("coast", false)):
				s["plan_facing"] = form_heading
				s["coast"] = true
				continue
			s["coast"] = false
			var station: Vector2 = Vector2(anchor["pos"]) + (offsets[k] as Vector2).rotated(float(anchor["facing"]))
			var to_station: Vector2 = station - Vector2(s["pos"])
			var d := to_station.length()
			var top := maxf(0.001, float(s["max_speed"]))
			var settled := bool(s.get("formation_settled", false))
			if settled and d > FORMATION_DRIFT:
				settled = false
			elif not settled and d < FORMATION_ARRIVE and (Vector2(s["vel"]) - form_vel).length() < FORMATION_MATCH:
				settled = true
			s["formation_settled"] = settled
			if settled:
				var ahead := Vector2.from_angle(form_heading)
				s["plan_facing"] = form_heading
				s["plan_thrust"] = clampf((form_vel.length() + to_station.dot(ahead) * FORMATION_NUDGE) / top, 0.0, 1.0)
				continue
			# Getting there: close at a speed the drive can still stop from in the distance left.
			var accel := maxf(0.001, float(s["max_accel"]) * _remaining_impeller_fraction(s) * _drive_factor(s))
			var closing := minf(top * _drive_factor(s), sqrt(2.0 * accel * d) * FORMATION_BRAKE_MARGIN)
			var desired: Vector2 = form_vel + to_station.normalized() * closing
			if desired.length() > top:
				desired = desired.normalized() * top
			if desired.length() < FORMATION_SETTLE:
				s["plan_facing"] = form_heading
				s["plan_thrust"] = 0.0
				continue
			s["plan_facing"] = desired.angle()
			var off_course := absf(wrapf(desired.angle() - float(s["facing"]), -PI, PI))
			if off_course > deg_to_rad(FORMATION_TURN_FIRST):
				# Far off course: turn first, keeping only the share of the formation's speed that points the right way.
				s["plan_thrust"] = clampf(form_vel.length() * maxf(0.0, cos(off_course)) / top, 0.0, 1.0)
			else:
				s["plan_thrust"] = clampf(desired.length() / top, 0.0, 1.0)


func _live_anchors() -> Dictionary:
	var out := {}
	for fid in formations:
		out[fid] = formations[fid]["anchor"]
	return out


# ---------- move orders (HOUSE; PROJECT_NOTES section 6c) ----------
# Right-click the map to send the selection there; right-drag to also set the heading it faces on
# arrival. The order goes to each helm in the selection: a formation's anchor (the formation moves
# as one and every member keeps station) or a ship that is not in a formation. Each tick the helm
# steers with the same rules that keep formations from orbiting (approach no faster than it can stop
# from, turn first when far off course), stops on arrival and turns to the arrival heading.
# Any helm order (the heading wheel, or a queued Turn, Broadside, Coast or Thrust) replaces it.

# Ids of the ship and every living member of its formation, the ship first.
func _formation_keys(s: Dictionary) -> Array[String]:
	var keys: Array[String] = []
	if s.is_empty():
		return keys
	keys.append(str(s["id"]))
	for mate in _formation_members(_formation_of(s), ship_index):
		if not keys.has(str(mate["id"])):
			keys.append(str(mate["id"]))
	return keys


# Build 124: Safe typed assignment helper for launch_group (prevents Godot 4 Array -> Array[String] runtime errors).
func _set_launch_group(ids: Array) -> void:
	var typed: Array[String] = []
	for raw_k in ids:
		var sid := str(raw_k)
		if sid != "" and not typed.has(sid):
			typed.append(sid)
	launch_group = typed


# Build 124: Returns the selected living friendly ship IDs for helm/move/order operations.
func _selected_friendly_keys() -> Array[String]:
	var alive := _alive_map()
	var keys: Array[String] = ControlGroupsType.living_members(launch_group, alive)
	if not keys.is_empty():
		return keys
	var act := _active_friendly()
	var aid := str(act.get("id", ""))
	if aid != "" and bool(alive.get(aid, false)):
		return [aid]
	return []


# Build 124: Reconciles Control Group `group_num`'s dedicated formation strictly with its current
# living members so a group NEVER shares an anchor with another fleet or pulls detached ships back.
func _sync_group_formation(group_num: int, keep_course: bool = true) -> void:
	var old_fid := int(group_formations.get(group_num, 0))
	var old_type := str(deploy.get("formation", "line_abreast"))
	if old_type == "none":
		old_type = "line_abreast"
	var old_spacing := float(deploy.get("formation_spacing", FORMATION_DEFAULT_SPACING))
	var old_anchor: Dictionary = {}
	if old_fid > 0 and formations.has(old_fid):
		var old_form: Dictionary = formations[old_fid]
		old_type = str(old_form.get("type", old_type))
		old_spacing = float(old_form.get("spacing", old_spacing))
		old_anchor = (old_form.get("anchor", {}) as Dictionary).duplicate()
		for fm in _formation_members(old_form, ship_index):
			(fm as Dictionary)["formation_id"] = 0
		formations.erase(old_fid)
	group_formations.erase(group_num)
	if not control_groups.has(group_num):
		return
	var alive := _alive_map()
	var living_ids: Array[String] = ControlGroupsType.living_members(control_groups[group_num], alive)
	if living_ids.size() < 2:
		if living_ids.size() == 1:
			var solo_s := _ship(living_ids[0])
			if not solo_s.is_empty():
				_leave_formation(solo_s)
				if keep_course and not old_anchor.is_empty() and old_anchor.has("dest") and not solo_s.has("dest"):
					solo_s["dest"] = Vector2(old_anchor["dest"])
					solo_s["dest_has_facing"] = bool(old_anchor.get("dest_has_facing", false))
					solo_s["dest_facing"] = float(old_anchor.get("dest_facing", 0.0))
					solo_s["coast"] = false
		return
	var members: Array = []
	for sid in living_ids:
		var sh := _ship(sid)
		if not sh.is_empty() and bool(sh["alive"]) and not _is_hostile(sh):
			_leave_formation(sh)
			sh.erase("dest")
			members.append(sh)
	if members.size() < 2:
		return
	var lead_id := str(group_leads.get(group_num, living_ids[0]))
	if not living_ids.has(lead_id):
		lead_id = living_ids[0]
		group_leads[group_num] = lead_id
	var fid := next_formation_id
	next_formation_id += 1
	for sh in members:
		(sh as Dictionary)["formation_id"] = fid
	formations[fid] = {
		"type": old_type,
		"spacing": old_spacing,
		"members": [],
		"lead_id": lead_id,
		"group_num": group_num,
		"anchor": old_anchor if keep_course else {},
	}
	group_formations[group_num] = fid
	_plan_formation(fid, members, keep_course and not old_anchor.is_empty())
	if state == "place":
		for sh in members:
			(sh as Dictionary)["formation_settled"] = true


# Build 124: Default starting Tactical Fleet (Control Group 1) for skirmish/scenario battles.
func _init_default_control_group() -> void:
	if friendlies.is_empty():
		return
	var alive := _alive_map()
	var ids: Array[String] = []
	for s in friendlies:
		var sid := str(s["id"])
		if bool(alive.get(sid, false)):
			ids.append(sid)
	if ids.is_empty():
		return
	var flag_id := str(_flagship().get("id", ids[0]))
	ControlGroupsType.assign_exclusive(control_groups, group_leads, group_names, 1, ids, alive, flag_id, "Fleet 1")
	# Link existing starting formation (if any) directly to Group 1 so they share one source of truth.
	var first_fid := int(friendlies[0].get("formation_id", 0))
	if first_fid > 0 and formations.has(first_fid):
		(formations[first_fid] as Dictionary)["group_num"] = 1
		(formations[first_fid] as Dictionary)["lead_id"] = flag_id
		group_formations[1] = first_fid
	elif ids.size() >= 2:
		_sync_group_formation(1, false)
	_set_launch_group(ids)


# Build 124: Detaches any partial subset of a larger Control Group before applying a helm/move order
# so those ships NEVER hijack the parent group's anchor or turn back toward old formation slots.
func _detach_partial_group_selection() -> void:
	var alive := _alive_map()
	var keys := _selected_friendly_keys()
	if keys.is_empty():
		return
	var part := ControlGroupsType.selection_partition(control_groups, keys, alive)
	var det_ids: Array = part.get("partial_detaches", [])
	if det_ids.is_empty():
		return
	var rep := ControlGroupsType.detach_ships(control_groups, group_leads, group_names, det_ids, alive)
	for raw_sid in det_ids:
		var sh := _ship(str(raw_sid))
		if not sh.is_empty():
			_leave_formation(sh)
			sh.erase("dest")
	for raw_gn in (rep.get("affected_groups", []) as Array):
		_sync_group_formation(int(raw_gn), true)
	solo_pick = ""
	var det_names := _group_names(det_ids)
	_log("[color=#9fd8ff]%s detached from parent fleet for independent orders.[/color]" % det_names)


# The helms a move order goes to: one per complete Control Group in the selection, plus each independent ship.
# Ships whose bridge is out (or whose group lead's bridge is out) can't take the order.
func _move_helms() -> Array:
	var alive := _alive_map()
	var keys := _selected_friendly_keys()
	var part := ControlGroupsType.selection_partition(control_groups, keys, alive)
	var out: Array = []
	for raw_gn in (part.get("whole_groups", []) as Array):
		var gn := int(raw_gn)
		var g_living: Array[String] = ControlGroupsType.living_members(control_groups.get(gn, []), alive)
		if g_living.is_empty():
			continue
		var lead_id := str(group_leads.get(gn, g_living[0]))
		var bridge := _ship(lead_id if g_living.has(lead_id) else g_living[0])
		if bridge.is_empty():
			continue
		var reason := _disabled_reason(bridge)
		if reason != "":
			_log("%s cannot take a move order: %s." % [bridge["name"], reason])
			continue
		var fid := int(group_formations.get(gn, int(bridge.get("formation_id", 0))))
		if g_living.size() >= 2 and fid > 0 and formations.has(fid):
			out.append(formations[fid]["anchor"])
		else:
			out.append(bridge)
	var solos: Array = []
	for raw_sid in (part.get("partial_detaches", []) as Array):
		solos.append(str(raw_sid))
	for raw_sid in (part.get("independent", []) as Array):
		solos.append(str(raw_sid))
	for raw_sid in solos:
		var s := _ship(str(raw_sid))
		if s.is_empty() or not bool(s["alive"]) or _is_hostile(s):
			continue
		var reason_s := _disabled_reason(s)
		if reason_s != "":
			_log("%s cannot take a move order: %s." % [s["name"], reason_s])
			continue
		out.append(s)
	return out


func _move_click(event: InputEventMouseButton) -> void:
	if event.pressed:
		if state != "plan" or _over_cmd_panel(event.position) or not bool(_active_friendly().get("alive", false)):
			return
		move_pending = true
		move_start_screen = event.position
		move_end_screen = event.position
		return
	if not move_pending:
		return
	move_pending = false
	move_end_screen = event.position
	var drag := move_end_screen - move_start_screen
	var dragged := drag.length() >= MOVE_DRAG_MIN
	if probe_aiming:
		probe_aiming = false
		_aim_probe(_screen_to_world(move_end_screen if dragged else move_start_screen))
		_update_status()
		queue_redraw()
		return
	if blind_aiming:
		blind_aiming = false
		_on_launch(_screen_to_world(move_end_screen if dragged else move_start_screen))
		_update_status()
		queue_redraw()
		return
	if fire_aiming:
		fire_aiming = false
		_aim_fire(move_end_screen if dragged else move_start_screen)
		_update_status()
		queue_redraw()
		return
	if board_aiming:
		board_aiming = false
		boarding_ops._aim_board(move_end_screen if dragged else move_start_screen)
		_update_status()
		queue_redraw()
		return
	# Build 77/115: a plain right-click on your own ship opens the Ship Menu; a plain right-click on
	# a detected (or struck/boardable) enemy ship opens the Enemy Target Command Menu (Engage, Kite, Fire, Board, Surrender)!
	if not dragged and _friendly_at(move_start_screen) != "":
		ship_menu_ops._open_ship_menu(_friendly_at(move_start_screen), event.global_position)
	elif not dragged and not _enemy_at_for_menu(move_start_screen).is_empty():
		ship_menu_ops._open_enemy_target_menu(_enemy_at_for_menu(move_start_screen), move_start_screen, event.global_position)
	else:
		_issue_move_order(_screen_to_world(move_start_screen), dragged, drag.angle())
	_update_status()
	queue_redraw()


func _issue_move_order(dest: Vector2, has_facing: bool, facing: float) -> void:
	_detach_partial_group_selection()
	_detach_solo()
	var helms := _move_helms()
	if helms.is_empty():
		return
	# Several helms keep their spacing: each goes to the destination plus its offset from the group's centre.
	var centre := Vector2.ZERO
	for h in helms:
		centre += Vector2(h["pos"])
	centre /= float(helms.size())
	var names := PackedStringArray()
	var farthest := 0.0
	for h in helms:
		var spot: Vector2 = dest + (Vector2(h["pos"]) - centre)
		h["dest"] = spot
		h["dest_has_facing"] = has_facing
		h["dest_facing"] = facing
		h["coast"] = false
		h.erase("move_arrived")
		names.append(str(h["name"]))
		farthest = maxf(farthest, Vector2(h["pos"]).distance_to(spot))
	var heading_text := ", then face %d deg" % int(round(rad_to_deg(wrapf(facing, 0.0, TAU)))) if has_facing else ""
	_log("[color=#8fffa0]Move order: %s to the marked point, %d hexes%s. Any helm order replaces it.[/color]" % [", ".join(names), roundi(farthest), heading_text])
	var ack_ship := _active_friendly()
	if not ack_ship.is_empty() and bool(ack_ship.get("alive", false)):
		_chatter_emit("order_ack", ack_ship, {"detail": "coming to new course (%d hexes)" % roundi(farthest)})


func _cancel_move_orders() -> void:
	var cancelled := PackedStringArray()
	for h in _move_helms():
		if h.has("dest"):
			h.erase("dest")
			h["plan_thrust"] = 0.0
			cancelled.append(str(h["name"]))
	if cancelled.is_empty():
		_log("No move order to cancel (right-click empty space to give one).")
	else:
		_log("Move order cancelled: %s (throttle to zero)." % ", ".join(cancelled))


# ---------- ship menu (Build 77, owner's idea: fewer controls in the bottom bar) ----------
# Right-click one of your ships. If it is part of the current linked selection the menu acts on the
# whole selection (as the bar did); otherwise it selects that ship first. The old bar controls still
# exist, hidden, and hold the current choices; the menu drives them through their own handlers.

var ship_menu: PopupMenu
const SPACING_CHOICES := [3, 5, 8, 12, 20, 30]
const MENU_CANCEL_MOVE := 1
const MENU_BROADSIDE := 2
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


# Steers every helm that has a move order (live ships and anchors, or the prediction's copies).
func _steer_destinations(lookup: Dictionary, live: bool, anchors: Dictionary) -> void:
	for fid in anchors:
		var anchor: Dictionary = anchors[fid]
		if anchor.has("dest"):
			_steer_to_destination(anchor, live)
	for sid in lookup:
		var s: Dictionary = lookup[sid]
		if not s.has("dest") or not bool(s.get("alive", true)):
			continue
		if formations.has(int(s.get("formation_id", 0))):
			continue
		if live and _disabled_reason(s) != "":
			continue
		_steer_to_destination(s, live)


func _steer_to_destination(h: Dictionary, live: bool) -> void:
	var to_dest: Vector2 = Vector2(h["dest"]) - Vector2(h["pos"])
	var d := to_dest.length()
	var speed := Vector2(h["vel"]).length()
	var top := maxf(0.001, float(h["max_speed"]))
	h["coast"] = false
	if d < MOVE_ARRIVE:
		# There: cut the throttle, turn to the arrival heading, and finish once stopped.
		h["plan_thrust"] = 0.0
		if bool(h.get("dest_has_facing", false)):
			h["plan_facing"] = float(h["dest_facing"])
		if speed < MOVE_STOPPED:
			h.erase("dest")
			if live:
				_log("[color=#8fffa0]%s has reached its move point.[/color]" % h.get("name", "ship"))
		return
	var accel := maxf(0.001, float(h["max_accel"]) * _remaining_impeller_fraction(h) * _drive_factor(h))
	var closing := minf(top * _drive_factor(h), sqrt(2.0 * accel * d) * FORMATION_BRAKE_MARGIN)
	var heading := to_dest.angle()
	h["plan_facing"] = heading
	var off_course := absf(wrapf(heading - float(h["facing"]), -PI, PI))
	if off_course > deg_to_rad(FORMATION_TURN_FIRST):
		# Far off course: turn first, keeping only the share of the speed that already points the right way.
		h["plan_thrust"] = clampf(speed * maxf(0.0, cos(off_course)) / top, 0.0, 1.0)
	else:
		h["plan_thrust"] = clampf(closing / top, 0.0, 1.0)


# Your helms with a move order, as [helm, formation id or 0].
func _friendly_move_orders() -> Array:
	var out: Array = []
	for fid in formations:
		var anchor: Dictionary = formations[fid]["anchor"]
		var lead := _ship(str(formations[fid].get("lead_id", "")))
		if anchor.has("dest") and not lead.is_empty() and not _is_hostile(lead):
			out.append([anchor, fid])
	for s in friendlies:
		if bool(s["alive"]) and s.has("dest") and not formations.has(int(s.get("formation_id", 0))):
			out.append([s, 0])
	return out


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


func _draw_move_orders(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	if replay_mode:
		return
	# Queued probe launches: a short cyan line along the aim.
	for s in friendlies:
		if bool(s.get("probe_queued", false)) and bool(s["alive"]):
			var from_s: Vector2 = mid_screen + (Vector2(s["pos"]) - mid_world) * px
			draw_dashed_line(from_s, from_s + Vector2.from_angle(float(s.get("probe_aim", 0.0))) * 60.0, Color(0.4, 0.95, 1.0, 0.8), 1.5, 5.0)
		# Queued manual salvos: a dashed red line to the chosen (or the ship's own) target.
		if bool(s.get("fire_queued", false)) and bool(s["alive"]):
			var aim_at := _manual_fire_target(s)
			if not aim_at.is_empty():
				var from_f: Vector2 = mid_screen + (Vector2(s["pos"]) - mid_world) * px
				var to_f: Vector2 = mid_screen + (Vector2(aim_at["pos"]) - mid_world) * px
				draw_dashed_line(from_f, to_f, Color(1.0, 0.35, 0.3, 0.75), 1.5, 6.0)
				if _is_blind_point(aim_at):
					_draw_aim_cross(to_f, Color(BLIND_AIM_COL, 0.75))
	# Build 81: queued blind time-bar salvos, a dashed orange line to their aim point.
	for q in queue:
		if q.get("kind") != "salvo" or not q.has("blind_point"):
			continue
		var blind_ship := _ship(str(q.get("shooter", "")))
		if blind_ship.is_empty() or not bool(blind_ship["alive"]):
			continue
		var blind_from: Vector2 = mid_screen + (Vector2(blind_ship["pos"]) - mid_world) * px
		var blind_to: Vector2 = mid_screen + (Vector2(q["blind_point"]) - mid_world) * px
		draw_dashed_line(blind_from, blind_to, Color(BLIND_AIM_COL, 0.6), 1.5, 6.0)
		_draw_aim_cross(blind_to, Color(BLIND_AIM_COL, 0.7))
	# Build 81: while aiming (Manual Fire, or blind Fire), a line from every firing ship to the cursor.
	if (fire_aiming or blind_aiming) and state == "plan":
		var aim_screen: Vector2 = move_end_screen if move_pending else map_hover
		var aim_col: Color = BLIND_AIM_COL if blind_aiming else Color(1.0, 0.35, 0.3)
		var aimers: Array = []
		if blind_aiming:
			for entry in _launch_group_ships():
				aimers.append(entry["ship"])
		else:
			aimers = _posture_ships()
		for aimer in aimers:
			if aimer.is_empty() or not bool(aimer["alive"]):
				continue
			var aim_from: Vector2 = mid_screen + (Vector2(aimer["pos"]) - mid_world) * px
			draw_dashed_line(aim_from, aim_screen, Color(aim_col, 0.9), 1.5, 6.0)
		_draw_aim_cross(aim_screen, aim_col)
		var aim_world := _screen_to_world(aim_screen)
		var aim_lead: Dictionary = aimers[0] if not aimers.is_empty() else {}
		if not aim_lead.is_empty():
			var aim_range := Vector2(aim_lead["pos"]).distance_to(aim_world)
			draw_string(font, aim_screen + Vector2(10, -8), "%s%d hexes" % ["BLIND  " if blind_aiming or not _held_any(aim_lead) else "", int(round(aim_range))], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, aim_col)
		if move_pending:
			return
	if probe_aiming and move_pending:
		var ship_s: Vector2 = mid_screen + (Vector2(_active_friendly()["pos"]) - mid_world) * px
		draw_dashed_line(ship_s, move_end_screen, Color(0.4, 0.95, 1.0, 0.9), 1.5, 5.0)
		return
	var col := Color(0.55, 1.0, 0.62)
	for entry in _friendly_move_orders():
		var h: Dictionary = entry[0]
		var fid := int(entry[1])
		var dest := Vector2(h["dest"])
		var from: Vector2 = mid_screen + (Vector2(h["pos"]) - mid_world) * px
		var to: Vector2 = mid_screen + (dest - mid_world) * px
		var has_facing := bool(h.get("dest_has_facing", false))
		var heading := float(h["dest_facing"]) if has_facing else (dest - Vector2(h["pos"])).angle()
		draw_dashed_line(from, to, Color(col, 0.6), 1.5, 8.0)
		_draw_move_marker(to, heading, has_facing, col)
		# Where each member will sit when the formation gets there.
		if fid != 0:
			for offset in formations[fid].get("offsets", []):
				var station: Vector2 = mid_screen + (dest + (offset as Vector2).rotated(heading) - mid_world) * px
				draw_arc(station, 5.0, 0.0, TAU, 16, Color(col, 0.55), 1.5)
		draw_string(font, to + Vector2(10, -8), "MOVE %d hx" % roundi(Vector2(h["pos"]).distance_to(dest)), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(col, 0.85))
	# The order being dragged out right now.
	if move_pending:
		var drag := move_end_screen - move_start_screen
		var dragged := drag.length() >= MOVE_DRAG_MIN
		_draw_move_marker(move_start_screen, drag.angle(), dragged, Color(1.0, 1.0, 0.6))
		if dragged:
			draw_dashed_line(move_start_screen, move_end_screen, Color(1.0, 1.0, 0.6, 0.6), 1.0, 5.0)


# How far each member is from its station, for the map ring and the cycle report.
func _formation_gap(s: Dictionary) -> float:
	var station = _formation_station(s)
	if station == null:
		return 0.0
	return Vector2(s["pos"]).distance_to(Vector2(station))


# One log line per formation per cycle while anyone is still forming up, so you can see it working.
func _log_formation_status() -> void:
	for fid in formations:
		var members := _formation_members(formations[fid], ship_index)
		if members.size() < 2 or _is_hostile(members[0]):
			continue
		var parts := PackedStringArray()
		var anyone_out := false
		for s in members:
			if bool(s.get("formation_settled", false)):
				parts.append("%s on station" % s["name"])
			else:
				anyone_out = true
				parts.append("%s %d hexes off" % [s["name"], roundi(_formation_gap(s))])
		if anyone_out:
			var lead := _formation_guide(members[0])
			_log("[color=#9fd8ff]Formation on %s: %s.[/color]" % [lead.get("name", "?"), ", ".join(parts)])


func _leave_formation(s: Dictionary) -> void:
	var fid := int(s.get("formation_id", 0))
	s["formation_id"] = 0
	s["formation_settled"] = false
	if not formations.has(fid):
		return
	var form: Dictionary = formations[fid]
	(form["members"] as Array).erase(str(s["id"]))
	var left := _formation_members(form, ship_index)
	if left.size() < 2:
		for other in left:
			other["formation_id"] = 0
		formations.erase(fid)
	else:
		_plan_formation(fid, left, true)


# Decides where the formation sits and who takes which station (least total movement), then
# (re)builds its anchor. keep_course: carry the old anchor's heading and orders over (in flight).
func _plan_formation(fid: int, ships: Array, keep_course: bool) -> void:
	var form: Dictionary = formations[fid]
	var lead: Dictionary = {}
	for s in ships:
		if str(s["id"]) == str(form.get("lead_id", "")):
			lead = s
	if lead.is_empty():
		lead = ships[0]
		form["lead_id"] = str(lead["id"])
	var old_anchor: Dictionary = form.get("anchor", {})
	if old_anchor.is_empty():
		keep_course = false
	var heading := float(old_anchor.get("facing", 0.0)) if keep_course else float(lead["facing"])
	var positions: Array = []
	var mean_vel := Vector2.ZERO
	for s in ships:
		positions.append(Vector2(s["pos"]))
		mean_vel += Vector2(s["vel"])
	mean_vel /= float(ships.size())
	var moving := mean_vel.length() > FORMATION_MOVING
	var result := FormationPlannerType.plan(positions, str(form["type"]), float(form["spacing"]), heading, moving)
	var slot_of: Array = result["slot_of"]
	var ordered: Array = []
	ordered.resize(ships.size())
	for i in range(ships.size()):
		ordered[int(slot_of[i])] = str(ships[i]["id"])
	form["members"] = ordered
	form["offsets"] = FormationPlannerType.slot_offsets(str(form["type"]), ships.size(), float(form["spacing"]))
	form["longest_move"] = float(result["longest"])
	# The anchor turns like the slowest-turning member and is held below the slowest ship's limits.
	var slow_turner: Dictionary = ships[0]
	var weakest_accel := INF
	for s in ships:
		if _pivot_fraction(s) < _pivot_fraction(slow_turner):
			slow_turner = s
		weakest_accel = minf(weakest_accel, float(s["max_accel"]) * _remaining_impeller_fraction(s))
	var cap := _formation_speed_cap(ships)
	var anchor := {
		"id": "formation-%d" % fid, "name": "%s formation" % lead["name"], "alive": true,
		"pos": Vector2(result["anchor"]), "vel": mean_vel, "facing": heading,
		"plan_facing": float(lead["plan_facing"]), "plan_thrust": clampf(mean_vel.length() / maxf(0.001, cap), 0.0, 1.0),
		"coast": bool(lead.get("coast", false)),
		"max_speed": cap, "max_accel": maxf(0.001, weakest_accel * FORMATION_ACCEL_MARGIN),
		"data": slow_turner["data"], "damage_state": slow_turner.get("damage_state"), "grades": slow_turner.get("grades", {}),
	}
	if keep_course:
		anchor["plan_facing"] = float(old_anchor.get("plan_facing", anchor["plan_facing"]))
		anchor["plan_thrust"] = float(old_anchor.get("plan_thrust", anchor["plan_thrust"]))
		anchor["coast"] = bool(old_anchor.get("coast", false))
		# A move order carries over too (a ship lost or the formation re-planned on the way).
		if old_anchor.has("dest"):
			anchor["dest"] = Vector2(old_anchor["dest"])
			anchor["dest_has_facing"] = bool(old_anchor.get("dest_has_facing", false))
			anchor["dest_facing"] = float(old_anchor.get("dest_facing", 0.0))
	form["anchor"] = anchor
	for s in ships:
		s["formation_settled"] = false


# Forms these ships up. The flagship leads if it is among them, otherwise the first in fleet order.
func _form_up(ships: Array, type: String, spacing: float, quiet: bool = false) -> void:
	var side_of_first := _is_hostile(ships[0]) if not ships.is_empty() else false
	var members: Array = ships.filter(func(s) -> bool: return bool(s["alive"]) and _is_hostile(s) == side_of_first)
	# Re-forming exactly the same formation in flight keeps its course and orders.
	var old_anchor := {}
	if not members.is_empty():
		var shared := _formation_of(members[0])
		var same := not shared.is_empty() and _formation_members(shared, ship_index).size() == members.size()
		for s in members:
			if int(s.get("formation_id", 0)) != int(members[0].get("formation_id", 0)):
				same = false
		if same:
			old_anchor = shared.get("anchor", {})
	for s in members:
		_leave_formation(s)
		# Joining (or leaving) a formation ends a ship's own move order: the formation moves as one.
		s.erase("dest")
	if type == "none" or members.size() < 2:
		return
	members.sort_custom(func(a, b) -> bool: return int(a["slot"]) < int(b["slot"]))
	var flag := _flagship()
	var lead: Dictionary = members[0]
	for s in members:
		if str(s["id"]) == str(flag.get("id", "")):
			lead = s
	var fid := next_formation_id
	next_formation_id += 1
	for s in members:
		s["formation_id"] = fid
	formations[fid] = {"type": type, "spacing": spacing, "members": [], "lead_id": str(lead["id"]), "anchor": old_anchor}
	_plan_formation(fid, members, not old_anchor.is_empty())
	if not quiet:
		_log("[color=#9fd8ff]%s form %s, %d hexes apart, led by %s. Longest move %d hexes.[/color]" % [
			_ship_names(members), _formation_name(type).to_lower(), int(spacing), lead["name"], roundi(float(formations[fid]["longest_move"]))])


func _formation_speed_cap(members: Array) -> float:
	var slowest := INF
	for s in members:
		slowest = minf(slowest, float(s["max_speed"]))
	return slowest * FORMATION_SPEED_MARGIN


# Build 124: Returns true if the active ship is in a multi-ship Control Group AND only a partial
# subset of that group is currently selected (so helm controls address the ship, not the parent fleet).
func _is_partial_group_selection() -> bool:
	var active := _active_friendly()
	var aid := str(active.get("id", ""))
	if aid == "":
		return false
	var gn := ControlGroupsType.group_of(control_groups, aid)
	if gn <= 0:
		return false
	var alive := _alive_map()
	var g_living := ControlGroupsType.living_members(control_groups.get(gn, []), alive)
	if g_living.size() < 2:
		return false
	var sel := _selected_friendly_keys()
	for sid in g_living:
		if not sel.has(sid):
			return true
	return false


# What takes helm and throttle orders for the selected ship: its Control Group's formation anchor
# when the whole group is selected, otherwise the ship itself.
func _helm_ship() -> Dictionary:
	var active := _active_friendly()
	if _is_solo() or _is_partial_group_selection():
		return active
	var form := _formation_of(active)
	if not form.is_empty() and not (form.get("anchor", {}) as Dictionary).is_empty():
		return form["anchor"]
	return active


# Build 82 / 124: true when one formation ship is picked on its own.
func _is_solo() -> bool:
	return solo_pick != "" and solo_pick == selected_ship and launch_group.size() == 1 and str(launch_group[0]) == solo_pick \
		and not _formation_of(_active_friendly()).is_empty()


# Build 82 / 124: detaches a solo or partial-group selection before a manual helm/throttle order.
func _detach_solo() -> void:
	_detach_partial_group_selection()
	if not _is_solo():
		return
	var s := _active_friendly()
	_leave_formation(s)
	s.erase("dest")
	solo_pick = ""
	_log("[color=#9fd8ff]%s leaves its formation to act on its own. To rejoin, select it with the fleet and assign its Control Group.[/color]" % s["name"])


# The ships a group order (target, formation) applies to: the working selection, or the selected
# ship's whole formation when only one ship is selected.
func _order_group() -> Array:
	var ships: Array = []
	for key in launch_group:
		var s := _ship(str(key))
		if not s.is_empty() and bool(s["alive"]) and not _is_hostile(s):
			ships.append(s)
	if ships.is_empty():
		ships = [_active_friendly()]
	if ships.size() == 1 and not _formation_of(ships[0]).is_empty():
		ships = _formation_members(_formation_of(ships[0]), ship_index)
	return ships


# Targets an enemy. whole_fleet (Cmd/Ctrl/Shift-click) sets the fleet target and clears group
# targets; a plain click gives it to the selected ship, group or formation.
func _assign_target(e: Dictionary, whole_fleet: bool) -> void:
	if e.is_empty() or not _is_hostile(e):
		return
	var group := _order_group()
	if whole_fleet or group.size() >= _living(friendlies).size():
		player_target_id = str(e["id"])
		for s in friendlies:
			s.erase("order_target_id")
		_log("Fleet target: %s (every ship)." % _shown_name(e))
		return
	for s in group:
		s["order_target_id"] = str(e["id"])
	_log("%s now target %s. Cmd/Ctrl-click an enemy to give the whole fleet one target." % [_ship_names(group), _shown_name(e)])
	var ack_t := _active_friendly()
	if not ack_t.is_empty() and bool(ack_t.get("alive", false)):
		_chatter_emit("order_ack", ack_t, {"detail": "targeting %s" % _shown_name(e)})


func _on_formation_selected(index: int) -> void:
	if state != "plan" or index < 0 or index >= FORMATION_TYPES.size():
		return
	var type := str(FORMATION_TYPES[index][0])
	var active := _active_friendly()
	var ships: Array = []
	if type == "none":
		ships = _posture_ships()
		for s in ships:
			if not _formation_of(s).is_empty():
				_log("%s leaves its formation." % s["name"])
			_leave_formation(s)
	else:
		if launch_group.size() > 1:
			ships = _posture_ships()
		elif not _formation_of(active).is_empty():
			ships = _formation_members(_formation_of(active), ship_index)
		else:
			ships = _living(friendlies)
		if ships.size() < 2:
			_log("A formation needs at least two ships.")
		else:
			_form_up(ships, type, float(formation_spacing_spin.value))
	_update_status()
	queue_redraw()


func _on_formation_spacing_changed(v: float) -> void:
	var form := _formation_of(_active_friendly())
	if form.is_empty() or state != "plan":
		return
	form["spacing"] = v
	# New spacing, new stations: re-plan so the change costs the least movement.
	var fid := int(_active_friendly()["formation_id"])
	_plan_formation(fid, _formation_members(form, ship_index), true)
	queue_redraw()


func _formation_type_label(ft: String) -> String:
	for entry in FORMATION_TYPES:
		if str(entry[0]) == ft:
			return str(entry[1])
	return ft.capitalize()


func _refresh_formation_presets_menu(btn: MenuButton, is_place: bool) -> void:
	if btn == null:
		return
	var pop := btn.get_popup()
	pop.clear()
	var presets := GameSettingsType.formation_presets()
	for i in range(presets.size()):
		var p: Dictionary = presets[i]
		var tag := "" if bool(p.get("builtin", false)) else "★ "
		pop.add_item("%s%s  (%s · %d hx)" % [
			tag, str(p.get("name", "Preset")), _formation_type_label(str(p.get("type", "abreast"))), roundi(float(p.get("spacing", 10.0)))
		], i)
	if not is_place:
		pop.add_separator()
		pop.add_item("+ Save Current as Preset", 1000)


func _on_formation_preset_picked(id: int, is_place: bool) -> void:
	var presets := GameSettingsType.formation_presets()
	if id == 1000:
		var idx := formation_option.selected
		if idx <= 0 or idx >= FORMATION_TYPES.size():
			_log("Select a formation first before saving it as a preset.")
			return
		var ft := str(FORMATION_TYPES[idx][0])
		var sp := float(formation_spacing_spin.value)
		var nm := "%s %dhx" % [_formation_type_label(ft), roundi(sp)]
		GameSettingsType.add_formation_preset(nm, ft, sp)
		_log("Saved formation preset: %s." % nm)
		return
	if id < 0 or id >= presets.size():
		return
	var p: Dictionary = presets[id]
	_apply_formation_preset(str(p.get("type", "abreast")), float(p.get("spacing", 10.0)), str(p.get("name", "Preset")), is_place)


func _apply_formation_preset(form_type: String, spacing: float, label: String, is_place: bool) -> void:
	var type_idx := -1
	for i in range(1, FORMATION_TYPES.size()):
		if str(FORMATION_TYPES[i][0]) == form_type:
			type_idx = i
			break
	if type_idx < 0:
		return
	if is_place:
		place_formation_option.select(type_idx - 1)
		place_spacing_spin.value = clampf(spacing, place_spacing_spin.min_value, place_spacing_spin.max_value)
		_on_place_form_pressed()
		_log("Applied formation preset: %s." % label)
		return
	if state != "plan":
		return
	formation_spacing_spin.set_value_no_signal(clampf(spacing, formation_spacing_spin.min_value, formation_spacing_spin.max_value))
	formation_option.select(type_idx)
	_on_formation_selected(type_idx)
	_log("Applied formation preset: %s (%s · %d hx)." % [label, _formation_type_label(form_type), roundi(spacing)])


func _enter_replay() -> void:
	if replay_history.is_empty() or state not in ["plan", "over"]:
		return
	var selected_cycle := clampi(replay_cycle_option.selected, 0, replay_history.size() - 1)
	replay_log = replay_history[selected_cycle]
	replay_mode = true
	replay_playing = false
	replay_time = 0.0
	replay_pan = Vector2.ZERO
	replay_dragging = false
	replay_slider.value = 0.0
	replay_play_btn.text = "Play"
	_update_replay_event_detail()
	_log("[color=yellow]REPLAY MODE: viewing sealed Cycle %d. Orders and outcomes are locked.[/color]" % int(replay_log.cycle_number))
	_update_status()
	queue_redraw()


func _reset_replay_camera() -> void:
	replay_pan = Vector2.ZERO
	queue_redraw()


func _exit_replay() -> void:
	replay_mode = false
	replay_playing = false
	replay_time = 0.0
	replay_log = null
	replay_play_btn.text = "Play"
	_update_replay_event_detail()
	_log("Replay closed. Authoritative state remains at the committed cycle end.")
	_update_status()
	queue_redraw()


func _set_replay_time(value: float) -> void:
	if not replay_mode or replay_log == null:
		return
	replay_time = clampf(value, 0.0, float(replay_log.duration))
	if not is_equal_approx(float(replay_slider.value), replay_time):
		replay_slider.set_value_no_signal(replay_time)
	if replay_time >= float(replay_log.duration):
		replay_playing = false
		replay_play_btn.text = "Play"
	_update_replay_event_detail()
	_update_status()
	queue_redraw()


func _on_replay_slider_changed(value: float) -> void:
	if replay_mode:
		_set_replay_time(value)


func _toggle_replay_play() -> void:
	if not replay_mode:
		return
	if replay_time >= float(replay_log.duration):
		_set_replay_time(0.0)
	replay_playing = not replay_playing
	replay_play_btn.text = "Pause" if replay_playing else "Play"


func _on_replay_speed_selected(index: int) -> void:
	var speeds := [0.25, 0.5, 1.0, 2.0, 4.0]
	replay_speed = float(speeds[clampi(index, 0, speeds.size() - 1)])


func _replay_previous_event() -> void:
	if not replay_mode:
		return
	var target := 0.0
	for event in replay_log.events:
		var event_time := float(event["time"])
		if event_time < replay_time - 0.001:
			target = event_time
		else:
			break
	_set_replay_time(target)


func _replay_next_event() -> void:
	if not replay_mode:
		return
	for event in replay_log.events:
		var event_time := float(event["time"])
		if event_time > replay_time + 0.001:
			_set_replay_time(event_time)
			return
	_set_replay_time(float(replay_log.duration))


func _replay_snapshot() -> Dictionary:
	if not replay_mode or replay_log == null:
		return {}
	return replay_log.snapshot_at(replay_time)


func _replay_ship(snapshot: Dictionary, ship_id: String) -> Dictionary:
	for ship in snapshot.get("ships", []):
		if str(ship.get("id", "")) == ship_id:
			return ship
	return {}


# ---------- player input ----------

func _on_thrust_changed(v: float) -> void:
	if state != "plan":
		return
	_detach_solo()
	var cap := _group_slowest()
	for ship in _move_group():
		# Everyone in the group gets the same target speed. It never exceeds the slowest ship's maximum.
		ship["plan_thrust"] = (v / 100.0) * cap / maxf(0.001, float(ship["max_speed"]))
		# Touching the throttle ends a coast started by Broadside.
		ship["coast"] = false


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
	var mtype := missile_type if missile_type != "" else _selected_missile_type()
	var m_cost := maxi(1, MissileTypesType.mag_cost(mtype))
	var tube_count := _reserve_launchers(ship, 999, launch_time).size()
	var sid := str(ship["id"])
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


func _impact_plan_for_ship(ship: Dictionary) -> Dictionary:
	var desired := float(impact_delay_spin.value)
	var aim := _target_of(ship)
	if aim.is_empty():
		return {"feasible": false, "within_cycle": false, "within_endurance": false, "launch_delay": 0.0, "powered_time": 0.0, "endurance": 0.0}
	var plan := MissileControllerType.launch_delay_for_impact(
		Vector2(ship["pos"]), Vector2(ship["vel"]), Vector2(aim["pos"]), Vector2(aim["vel"]),
		desired, ballistic_check.button_pressed, float(activation_spin.value), MISSILE_SPEED, BALLISTIC_LAUNCH_SPEED)
	var missile_endurance := MissileControllerType.powered_endurance_for_size(int(ship["missile_size"]))
	plan["endurance"] = missile_endurance
	plan["within_cycle"] = float(plan["launch_delay"]) <= CYCLE_SECONDS + QUEUE_EPSILON
	plan["within_endurance"] = float(plan["powered_time"]) <= missile_endurance
	return plan


func _impact_plan_summary() -> String:
	var parts := PackedStringArray()
	for entry in _launch_group_ships():
		var ship: Dictionary = entry["ship"]
		var plan := _impact_plan_for_ship(ship)
		var status := "OK" if bool(plan["feasible"]) and bool(plan["within_cycle"]) and bool(plan["within_endurance"]) else "UNAVAILABLE"
		parts.append("%s T+%.1f (%s)" % [ship["name"], float(plan["launch_delay"]), status])
	return ", ".join(parts)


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
			var plan := _impact_plan_for_ship(entry["ship"])
			if not bool(plan["feasible"]) or not bool(plan["within_cycle"]) or not bool(plan["within_endurance"]):
				_log("%s cannot meet synchronized impact: launch T+%.1f, powered need %.1fs / %.1fs available." % [entry["ship"]["name"], float(plan["launch_delay"]), float(plan["powered_time"]), float(plan["endurance"])])
				continue
			launch_times[key] = snappedf(float(plan["launch_delay"]), 0.05)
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
		if link_ships_n >= 2:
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
				"target_id": str(link_target["id"]),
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
		var order := {"t": launch_time, "kind": "salvo", "shooter": key, "n": count, "probe": chosen_mtype == "probe", "missile_type": chosen_mtype, "ballistic": ballistic_check.button_pressed, "off_bore": off_bore_check.button_pressed, "wait_for_arc": wait_arc_check.button_pressed, "activation_delay": float(activation_spin.value), "sync_group": group_id, "sync_mode": mode_str, "desired_impact_delay": float(impact_delay_spin.value), "link_id": active_link_id}
		var spread_target := ""
		if blind:
			order["blind_point"] = Vector2(blind_at)
			order["target_id"] = ""
			order["wait_for_arc"] = false
		elif active_link_id > 0:
			spread_target = str(link_target["id"])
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


func _try_select_ship(mouse: Vector2, toggle_group: bool = false, remove_from_group: bool = false, double_click: bool = false) -> bool:
	if _over_cmd_panel(mouse):
		return false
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
	var ship := _ship(key)
	if ship.is_empty() or not bool(ship["alive"]) or _is_hostile(ship):
		return
	var alive := _alive_map()
	var mode := "single"
	var grp_members: Array = []
	if remove_from_group:
		mode = "remove"
	elif toggle_group:
		mode = "toggle"
	elif select_whole_group:
		mode = "group"
		var gn := ControlGroupsType.group_of(control_groups, key)
		if gn > 0:
			grp_members = control_groups.get(gn, [])
		else:
			grp_members = [key]
	var res := ControlGroupsType.apply_selection_click(launch_group, selected_ship, key, mode, alive, grp_members)
	var new_sel: Array = res["selection"]
	var new_focus := str(res["focus"])
	var action := str(res["action"])
	_set_launch_group(new_sel)
	if new_focus != "":
		selected_ship = new_focus
	selection_focus = "ship"
	solo_pick = key if (mode == "single" and not _formation_of(ship).is_empty()) else ""

	if mode == "remove":
		if action == "removed" or action == "cleared":
			_log("[color=#9fd8ff]%s removed from selection (%d selected).[/color]" % [ship["name"], launch_group.size()])
	elif mode == "toggle":
		if action == "added":
			_log("[color=#9fd8ff]%s added to selection (%d selected).[/color]" % [ship["name"], launch_group.size()])
		elif action == "removed":
			_log("[color=#9fd8ff]%s removed from selection (%d selected).[/color]" % [ship["name"], launch_group.size()])
	elif mode == "group":
		var gn2 := ControlGroupsType.group_of(control_groups, key)
		if gn2 > 0:
			var fname := ControlGroupsType.fleet_label(group_names, gn2)
			_log("[color=#9fd8ff]Selected %s (Group %d, %d ships).[/color]" % [fname, gn2, launch_group.size()])

	if not launch_group.is_empty():
		var hship := _helm_ship()
		thrust_slider.set_value_no_signal(clampf(float(hship["plan_thrust"]) * float(hship["max_speed"]) / maxf(0.001, _group_slowest()) * 100.0, 0.0, 100.0))
		_sync_launch_spin(_current_launch_capacity(), true)
	_update_status()
	queue_redraw()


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
		if incoming[i]["id"] == selected_id:
			idx = (i + 1) % incoming.size()
	selected_id = incoming[idx]["id"]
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
		var queued_ship := _ship(str(item.get("shooter", "")))
		item["ship_id"] = queued_ship["id"]
		var q_mtype := str(item.get("missile_type", "probe" if bool(item.get("probe", false)) else "standard"))
		var q_cost := maxi(1, MissileTypesType.mag_cost(q_mtype))
		item["launcher_ids"] = _reserve_launchers(queued_ship, int(item["n"]), float(item["t"]), _order_target(item) if item.has("blind_point") else {})
		var sid_q := str(queued_ship["id"])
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
		var cm_ship := _ship(str(item.get("shooter", "")))
		item["ship_id"] = cm_ship["id"]
		item["cm_cost"] = _cm_cost(int(item["n"]))
		if _cm_order_conflicts(str(cm_ship["id"]), float(item["t"])):
			_log("%s: countermissile launchers are already reserved within %.1f s of T+%.1f." % [cm_ship["name"], CM_COOLDOWN, float(item["t"])])
			return
		var cm_available := int(cm_ship["cm_magazine"]) - _reserved_countermissiles(str(cm_ship["id"]))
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
	if not _is_hostile_salvo(salvo):
		return false
	var contact_id := "salvo-%d" % int(salvo["id"])
	if contact_manager.is_currently_detected("friendly", contact_id):
		return true
	# Immediate geometry fallback before the next simulation contact update (respects Stealth detect_mult).
	var base_range := SENSOR_RANGE if bool(salvo.get("powered", true)) else PASSIVE_BALLISTIC_MISSILE_RANGE
	var detection_range := base_range * MissileTypesType.detect_mult(str(salvo.get("missile_type", "standard")))
	for observer in _friendly_ships():
		if observer["alive"] and salvo["pos"].distance_to(observer["pos"]) <= detection_range:
			return true
	return false


func _on_launch_cm() -> void:
	if not _active_friendly()["alive"]:
		return
	var salvo: Dictionary = _find_salvo(selected_id)
	if salvo.is_empty():
		_log("Select an incoming salvo first (click its dot, or use Select next).")
		return
	if not _detected(salvo):
		var base_det_r := SENSOR_RANGE if bool(salvo.get("powered", true)) else PASSIVE_BALLISTIC_MISSILE_RANGE
		var detect_range := base_det_r * MissileTypesType.detect_mult(str(salvo.get("missile_type", "standard")))
		_log("Salvo #%d is not detected yet (detection range %d)." % [salvo["id"], int(detect_range)])
		return
	if state == "exec" or state == "pause":
		# Reactive: the countermissiles go out now, while the turn is running or paused.
		_launch_cm(_active_friendly(), salvo, int(cm_spin.value))
		return
	_queue_add({"t": time_slider.value, "kind": "cm", "salvo_id": selected_id, "n": int(cm_spin.value), "shooter": selected_ship})


func _on_messages_toggled(on: bool) -> void:
	log_box.visible = on
	copy_btn.visible = on
	_layout_tactical_hud()


# Mouse wheel and two-finger trackpad scrolling over the log scroll the log, never the map zoom.
func _on_log_input(event: InputEvent) -> void:
	var bar := log_box.get_v_scroll_bar()
	if bar == null:
		return
	var step := 0.0
	if event is InputEventPanGesture:
		step = event.delta.y * 18.0
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			step = -48.0 * maxf(1.0, event.factor)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			step = 48.0 * maxf(1.0, event.factor)
	if step != 0.0:
		bar.value = clampf(bar.value + step, 0.0, bar.max_value)
		log_box.scroll_following = bar.value + bar.page >= bar.max_value - 4.0
		log_box.accept_event()


func _on_copy_messages() -> void:
	# Copies the whole log, plain text, to the clipboard.
	_flush_log()
	DisplayServer.clipboard_set(log_box.get_parsed_text())
	_log("Messages copied to the clipboard.")


func _on_resume() -> void:
	if state == "pause":
		state = "exec"
		_log("Turn resumed.")
		_update_status()


func _on_commit() -> void:
	if state != "plan":
		return
	state = "exec"
	# Build 82: every aiming mode ends at the commit (the aiming line used to stay on screen).
	blind_aiming = false
	fire_aiming = false
	probe_aiming = false
	board_aiming = false
	move_pending = false
	cycle_t = 0.0
	event_sample_accum = 0.0
	cm_decision_accum = CM_DECISION_INTERVAL
	contact_update_accum = CONTACT_UPDATE_INTERVAL
	intel_pulse_accum = INTEL_PULSE_SCAN_INTERVAL
	if tactical_audio != null:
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
	if lac_ops != null:
		lac_ops.ai_step()
	_fire_queued_pings()
	strike_ops._send_queued_demand()
	_ai_consider_satellite()
	_fire_queued_probes()
	_fire_manual_salvos()
	boarding_ops._launch_queued_boarding()
	boarding_ops._ai_consider_boarding()
	_command_checks()
	_escort_checks()
	_update_status()


func _gui_input(event: InputEvent) -> void:
	if scenario_editor != null and scenario_editor.handle_gui_input(event):
		accept_event()
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if scenario_rt != null and scenario_rt.handle_hud_click((event as InputEventMouseButton).position):
			accept_event()
			return
	if event is InputEventMouseMotion:
		var moved_to: Vector2 = event.position
		if moved_to.distance_to(map_hover) > 2.0:
			map_hover = moved_to
			queue_redraw()
	if event is InputEventMouseMotion:
		if drag_key != "" and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_drag_placed_ships(_screen_to_world(event.position))
			accept_event()
			return
		if not replay_mode and (_both_cam_pan or ((event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and (event.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0)):
			_both_cam_pan = true
			box_pending = false
			box_active = false
			move_pending = false
			cam_follow = false
			cam_pos -= event.relative / maxf(0.0001, last_px)
			queue_redraw()
			accept_event()
			return
		if move_pending and (event.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
			move_end_screen = event.position
			queue_redraw()
			accept_event()
			return
		if box_pending and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			box_end = event.position
			if box_start.distance_to(box_end) > 6.0:
				box_active = true
			queue_redraw()
			accept_event()
			return
		if replay_mode and (event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_MIDDLE)) != 0:
			replay_pan += event.relative
			replay_dragging = true
			queue_redraw()
			accept_event()
		return
	# Mac trackpad: pinch to zoom, two-finger scroll up/down to zoom (like the mouse wheel).
	if event is InputEventMagnifyGesture:
		_zoom_at(event.position, clampf(event.factor, 0.5, 2.0))
		accept_event()
		return
	if event is InputEventPanGesture:
		if absf(event.delta.y) > 0.01:
			_zoom_at(event.position, pow(1.15, clampf(-event.delta.y, -3.0, 3.0) * 0.35))
			accept_event()
		return
	if not (event is InputEventMouseButton):
		return
	# Clicking the map takes the keyboard back from any number box, so hotkeys work again.
	if event.pressed and _typing_in_field():
		get_viewport().gui_get_focus_owner().release_focus()
	if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		if event.pressed:
			var factor := 1.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15
			_zoom_at(event.position, factor)
			accept_event()
		return
	if replay_mode:
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE]:
			replay_dragging = event.pressed
			accept_event()
		return
	# Build 132: Hold BOTH Left + Right mouse buttons + drag to pan the tactical camera;
	# holding Right mouse button alone + dragging orders selected ship(s) to move and face that direction.
	if event.pressed and ((event.button_index == MOUSE_BUTTON_RIGHT and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)) or (event.button_index == MOUSE_BUTTON_LEFT and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))):
		_both_cam_pan = true
		box_pending = false
		box_active = false
		move_pending = false
		cam_follow = false
		accept_event()
		return
	if _both_cam_pan and not event.pressed and (event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT):
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			_both_cam_pan = false
		box_pending = false
		box_active = false
		move_pending = false
		accept_event()
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		_move_click(event as InputEventMouseButton)
		accept_event()
		return
	if not event.pressed and event.button_index == MOUSE_BUTTON_LEFT and drag_key != "":
		drag_key = ""
		accept_event()
		return
	if not event.pressed and event.button_index == MOUSE_BUTTON_LEFT and box_pending:
		box_pending = false
		if box_active:
			box_active = false
			var box_mode := "replace"
			if bool(event.alt_pressed) or box_press_remove:
				box_mode = "remove"
			elif bool(event.ctrl_pressed) or bool(event.meta_pressed) or bool(event.shift_pressed) or box_press_toggle:
				box_mode = "add"
			_box_select(box_mode)
			queue_redraw()
			accept_event()
			return
		# Short click (moved <= 6px) in plan mode: resolve ship click, missile click, or heading wheel.
		if state == "plan":
			if _try_select_ship(box_start, box_press_toggle, box_press_remove, box_press_double):
				accept_event()
				return
			if _try_select_missile(box_start):
				accept_event()
				return
			if _active_friendly()["alive"] and _wheel_click(box_start):
				accept_event()
				return
		return
	if not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	# Build 124: Cross-platform modifiers:
	# - Cmd (macOS) / Ctrl (Linux/Win) / Shift: add/toggle individual ship
	# - Alt: remove ship from current selection
	var toggle_mod: bool = bool(event.ctrl_pressed) or bool(event.meta_pressed) or bool(event.shift_pressed)
	var remove_mod: bool = bool(event.alt_pressed)
	if state == "place":
		if not toggle_mod and not remove_mod and launch_group.size() > 1:
			var under := _friendly_at(event.position)
			if under != "" and launch_group.has(under):
				drag_key = under
				drag_last = _screen_to_world(event.position)
				accept_event()
				return
		if _try_select_ship(event.position, toggle_mod, remove_mod, bool(event.double_click)):
			if not remove_mod and not _is_hostile(_ship(selected_ship)):
				drag_key = selected_ship
				drag_last = _screen_to_world(event.position)
			accept_event()
			return
		if not _over_cmd_panel(event.position):
			box_pending = true
			box_active = false
			box_start = event.position
			box_end = event.position
			box_press_toggle = toggle_mod
			box_press_remove = remove_mod
			box_press_double = bool(event.double_click)
		return
	if state == "plan" and not _over_cmd_panel(event.position):
		box_pending = true
		box_active = false
		box_start = event.position
		box_end = event.position
		box_press_toggle = toggle_mod
		box_press_remove = remove_mod
		box_press_double = bool(event.double_click)
		return
	if _try_select_ship(event.position, toggle_mod, remove_mod, bool(event.double_click)):
		accept_event()
		return
	if _try_select_missile(event.position):
		accept_event()
		return


# ---------- pre-battle placement ----------

func _screen_to_world(p: Vector2) -> Vector2:
	return last_mid_world + (p - last_mid_screen) / last_px


# The friendly ship under the cursor (id), or "" if none.
func _friendly_at(p: Vector2) -> String:
	var best := SHIP_CLICK_RADIUS
	var found := ""
	for s in fleet:
		if not bool(s["alive"]) or _is_hostile(s):
			continue
		var d := p.distance_to(last_mid_screen + (Vector2(s["pos"]) - last_mid_world) * last_px)
		if d < best:
			best = d
			found = str(s["id"])
	return found


func _centroid(ships: Array) -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for s in ships:
		if bool(s["alive"]):
			sum += Vector2(s["pos"])
			n += 1
	return sum / float(maxi(1, n))


# Opens the placement step: the clock stops, friendly ships are pulled into their zone, the panel opens.
func _begin_placement() -> void:
	state = "place"
	drag_key = ""
	place_anchor = _centroid(friendlies)
	place_enemy_anchor = _centroid(hostiles)
	cam_follow = true
	var any_clamped := false
	var custom_f_zones: Array = scenario_rt.friendly_zones() if scenario_rt != null else []
	for s in friendlies:
		var before_c := Vector2(s["pos"])
		var after_c := ScenarioDataType.clamp_to_nearest_zone(before_c, custom_f_zones) if not custom_f_zones.is_empty() else DeploymentZoneType.clamp_to(before_c, place_anchor, place_enemy_anchor)
		if before_c.distance_squared_to(after_c) > 0.01:
			any_clamped = true
		s["pos"] = after_c
	if any_clamped:
		_reanchor_formations()
	var corners := _zone_corners()
	_log("[color=#aaaaaa]Zone debug: anchor %s, enemy %s, %d corners, first corner %s.[/color]" % [str(place_anchor.round()), str(place_enemy_anchor.round()), corners.size(), str(corners[0].round()) if not corners.is_empty() else "none"])
	place_panel.visible = true
	_log("[color=#9fd8ff]Placement: drag ships inside the zone. Ctrl/Cmd-click several ships, pick a formation and press Form up. The L button beside a group sets its lead. Start battle when ready.[/color]")
	_update_status()
	queue_redraw()


# Moves the selected group (or just the dragged ship) with the cursor. A group moves as a unit: if any
# member would leave the zone, the step is halved until everyone fits, so the formation keeps its shape.
func _drag_placed_ships(world: Vector2) -> void:
	var delta := world - drag_last
	drag_last = world
	var movers: Array = []
	for key in launch_group:
		var s := _ship(key)
		if not s.is_empty() and not _is_hostile(s):
			movers.append(s)
	if movers.is_empty():
		var single := _ship(drag_key)
		if not single.is_empty() and not _is_hostile(single):
			movers.append(single)
	var applied_step := Vector2.ZERO
	var custom_drag_zones: Array = scenario_rt.friendly_zones() if scenario_rt != null else []
	if movers.size() == 1:
		var only: Dictionary = movers[0]
		var old_p := Vector2(only["pos"])
		var new_p := ScenarioDataType.clamp_to_nearest_zone(old_p + delta, custom_drag_zones) if not custom_drag_zones.is_empty() else DeploymentZoneType.clamp_to(old_p + delta, place_anchor, place_enemy_anchor)
		only["pos"] = new_p
		applied_step = new_p - old_p
	elif movers.size() > 1:
		var step := delta
		var fits := false
		for _i in range(8):
			fits = true
			for s in movers:
				var cand_p := Vector2(s["pos"]) + step
				var inside := ScenarioDataType.contains_any_zone(cand_p, custom_drag_zones) if not custom_drag_zones.is_empty() else DeploymentZoneType.contains(cand_p, place_anchor, place_enemy_anchor)
				if not inside:
					fits = false
					break
			if fits:
				break
			step *= 0.5
		if not fits:
			step = Vector2.ZERO
		for s in movers:
			s["pos"] = Vector2(s["pos"]) + step
		applied_step = step
	# Build 95: keep formation anchors in sync when dragging during placement so ships never show
	# tether lines back to their start positions or try to fly back when battle begins.
	if applied_step.length_squared() > 0.000001:
		var moved_ids := {}
		var touched_fids := {}
		for s in movers:
			moved_ids[str(s["id"])] = true
			var mf := int(s.get("formation_id", 0))
			if mf > 0:
				touched_fids[mf] = true
		for tfid in touched_fids.keys():
			if not formations.has(tfid):
				continue
			var form: Dictionary = formations[tfid]
			var f_members := _formation_members(form, ship_index)
			var all_moved := not f_members.is_empty()
			for fm in f_members:
				if not moved_ids.has(str(fm["id"])):
					all_moved = false
					break
			if all_moved:
				var anc: Dictionary = form.get("anchor", {})
				if not anc.is_empty():
					anc["pos"] = Vector2(anc["pos"]) + applied_step
			else:
				# Dragging a single ship or subset away detaches it from the old starting formation.
				for fm in f_members:
					if moved_ids.has(str(fm["id"])):
						_leave_formation(fm)
	queue_redraw()


# Lays a formation out around origin. The shape is kept: the origin is moved inside the zone, then the
# spacing is shrunk until every ship fits. Ships are never squashed onto the zone edge, so they cannot overlap.
func _fit_formation(offsets: Array, origin: Vector2, facing: float) -> Array:
	var spacing_scale := 1.0
	for _attempt in range(20):
		var pts: Array = []
		var all_in := true
		var custom_fit_zones: Array = scenario_rt.friendly_zones() if scenario_rt != null else []
		for o in offsets:
			var p := origin + (o as Vector2).rotated(facing) * spacing_scale
			pts.append(p)
			var p_in := ScenarioDataType.contains_any_zone(p, custom_fit_zones) if not custom_fit_zones.is_empty() else DeploymentZoneType.contains(p, place_anchor, place_enemy_anchor)
			if not p_in:
				all_in = false
		if all_in:
			return pts
		spacing_scale *= 0.9
	var fallback: Array = []
	var fb_zones: Array = scenario_rt.friendly_zones() if scenario_rt != null else []
	for o in offsets:
		var raw_p := origin + (o as Vector2).rotated(facing) * spacing_scale
		fallback.append(ScenarioDataType.clamp_to_nearest_zone(raw_p, fb_zones) if not fb_zones.is_empty() else DeploymentZoneType.clamp_to(raw_p, place_anchor, place_enemy_anchor))
	return fallback


# Places the selected ships in the chosen formation around the first selected ship (the guide).
func _on_place_form_pressed() -> void:
	if state != "place":
		return
	var members: Array = []
	for key in launch_group:
		var s := _ship(key)
		if not s.is_empty() and bool(s["alive"]) and not _is_hostile(s):
			members.append(s)
	if members.size() < 2:
		_log("Select at least two ships (Ctrl/Cmd-click) before forming up.")
		return
	var type := str(FORMATION_TYPES[place_formation_option.selected + 1][0])
	var spacing := float(place_spacing_spin.value)
	var guide: Dictionary = members[0]
	var offsets := FormationPlannerType.slot_offsets(type, members.size(), spacing)
	var form_zones: Array = scenario_rt.friendly_zones() if scenario_rt != null else []
	var origin := ScenarioDataType.clamp_to_nearest_zone(Vector2(guide["pos"]), form_zones) if not form_zones.is_empty() else DeploymentZoneType.clamp_to(Vector2(guide["pos"]), place_anchor, place_enemy_anchor)
	var placed := _fit_formation(offsets, origin, float(guide["facing"]))
	for k in range(members.size()):
		members[k]["pos"] = placed[k]
	_form_up(members, type, spacing, true)
	for s in members:
		s["formation_settled"] = true
	_log("Placed %d ships in %s, guided by %s." % [members.size(), _formation_name(type).to_lower(), guide["name"]])
	queue_redraw()


# Ends placement: the flagship is the ship at #1 in the deployment list (the first living friendly).
func _on_start_battle_pressed() -> void:
	if state != "place":
		return
	state = "plan"
	drag_key = ""
	place_panel.visible = false
	_split_formations_by_groups()
	_reanchor_formations()
	_log("[color=green]Battle begins. Planning turn 1.[/color]")
	_update_status()
	queue_redraw()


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
	for m in missiles:
		if m["dead"] or (_is_hostile_salvo(m) and not _detected(m)):
			continue
		var ms: Vector2 = last_mid_screen + (m["pos"] - last_mid_world) * last_px
		if ms.distance_to(mouse) < 20.0:
			selected_id = m["id"]
			selection_focus = "salvo"
			var det := " (detected)" if _detected(m) else ""
			_log("Selected salvo #%d: %d missiles%s." % [m["id"], m["n"], det])
			_update_status()
			queue_redraw()
			return true
	return false


func _wheel_click(mouse: Vector2) -> bool:
	var helm := _helm_ship()
	var ship_screen: Vector2 = last_mid_screen + (helm["pos"] - last_mid_world) * last_px
	var d: Vector2 = mouse - ship_screen
	if d.length() <= 10.0 or d.length() >= WHEEL_R + 25.0:
		return false
	_detach_solo()
	helm = _helm_ship()
	var deg := roundi(rad_to_deg(d.angle()))
	# Group order: the heading goes to the formation guide (the others keep station), or to every
	# ship in a linked group, or to the selected ship.
	var ships := _move_group()
	for ship in ships:
		ship["plan_facing"] = deg_to_rad(float(deg))
		# Steering by hand cancels a move order.
		ship.erase("dest")
	if not _formation_of(helm).is_empty():
		_log("Formation heading planned: %d deg (guide %s)." % [deg, helm["name"]])
	elif ships.size() > 1:
		_log("Group heading planned: %d deg for %s." % [deg, _ship_names(ships)])
	else:
		_log("Heading planned: %d deg." % deg)
	queue_redraw()
	return true


# The whole-degree heading that brings the most tubes to bear on the target. Ties go to the
# heading closest to the current plan, so the ship turns as little as possible.
func _best_broadside_heading(ship: Dictionary, target: Dictionary) -> Dictionary:
	var current := float(ship.get("plan_facing", ship["facing"]))
	var best_count := -1
	var best_turn := INF
	var best := current
	for step in range(360):
		var heading := deg_to_rad(float(step))
		var count := int(_tubes_bearing(ship, target, heading)["count"])
		var turn_amount := absf(wrapf(heading - current, -PI, PI))
		if count > best_count or (count == best_count and turn_amount < best_turn):
			best_count = count
			best_turn = turn_amount
			best = heading
	return {"heading": best, "count": best_count, "total": _effective_launcher_boxes(ship).size()}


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


# Seconds a ship needs to turn from one heading to another at its current speed and pivot damage.
func _turn_seconds(ship: Dictionary, from_heading: float, to_heading: float) -> float:
	var speed: float = Vector2(ship["vel"]).length()
	var rate: float = (deg_to_rad(BASE_TURN_DEG) * _pivot_fraction(ship)) / (1.0 + speed / SPEED_KNEE)
	return absf(wrapf(to_heading - from_heading, -PI, PI)) / maxf(0.0001, rate)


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
		keys.append(str(_active_friendly()["id"]))
	var formations_done := {}
	for key in keys:
		var ship: Dictionary = _ship(str(key))
		if not bool(ship["alive"]):
			continue
		# In a formation a helm order is one order for the whole formation, given to its anchor.
		var helm := ship
		var fid := int(ship.get("formation_id", 0))
		if kind in HELM_MANEUVERS and formations.has(fid):
			if formations_done.has(fid):
				continue
			formations_done[fid] = true
			helm = formations[fid]["anchor"]
		var item := {"kind": "maneuver", "maneuver": kind, "t": t, "shooter": key, "ship_id": str(ship["id"])}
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
				item["speed"] = float(helm["plan_thrust"]) * float(helm["max_speed"])
				item["thrust"] = float(helm["plan_thrust"])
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
				helm["coast"] = true
			"coast":
				helm["coast"] = true
			"thrust":
				helm["coast"] = false
				helm["plan_thrust"] = clampf(float(q.get("speed", float(q.get("thrust", 0.0)) * float(ship["max_speed"]))) / maxf(0.001, float(helm["max_speed"])), 0.0, 1.0)
		if live:
			var form_what := _maneuver_name(kind)
			if kind in ["turn", "turn_back", "broadside"]:
				form_what += ", heading %d deg" % int(round(rad_to_deg(wrapf(float(helm["plan_facing"]), -PI, PI))))
			_record_event("maneuver", {"ship_id": str(bridge_ship["id"]), "maneuver": kind, "heading_deg": rad_to_deg(float(helm["plan_facing"]))})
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
			ship["coast"] = true
		"coast":
			ship["coast"] = true
		"thrust":
			ship["coast"] = false
			if q.has("speed"):
				ship["plan_thrust"] = clampf(float(q["speed"]) / maxf(0.001, float(ship["max_speed"])), 0.0, 1.0)
			else:
				ship["plan_thrust"] = float(q.get("thrust", ship["plan_thrust"]))
		"wedge_port", "wedge_starboard", "wedge_level":
			if live:
				var wedge_side := ""
				if kind == "wedge_port":
					wedge_side = "port"
				elif kind == "wedge_starboard":
					wedge_side = "starboard"
				_order_wedge(ship, wedge_side)
	if live:
		_record_event("maneuver", {"ship_id": str(ship["id"]), "maneuver": kind, "heading_deg": rad_to_deg(float(ship["plan_facing"]))})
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
		tiles.append({"label": "PAUSED", "value": "countermissile decision", "warn": true})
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


# The roster grows with the fleet; past COMPACT_AFTER ships it switches to compact one-line rows.
func _size_roster(count: int) -> void:
	var compact := count > FleetRosterType.COMPACT_AFTER
	var row_h: float = FleetRosterType.COMPACT_ROW_H if compact else FleetRosterType.ROW_H
	fleet_roster.compact = compact
	fleet_roster.custom_minimum_size = Vector2(ROSTER_W, FleetRosterType.HEADER_H + row_h * float(count) + FleetRosterType.SIDE_GAP + FleetRosterType.FOOTER_H)


# ---------- movable HUD panels (Build 79, owner request; ui/floating_panel.gd) ----------
# The fleet roster, the selected ship/salvo card and the weapons options drawer each sit in a frame
# with a title bar: drag to move, corner grip to resize, "-" to minimise, Lock to fix it in place,
# double-click the title to reset it. Layouts are remembered between sessions.

const ROSTER_W := 300.0
var roster_frame: Control
var card_frame: Control
var options_frame: Control
var comms_panel: Control
var comms_frame: Control


func _build_panel_frames() -> void:
	var view := get_viewport_rect().size
	var free_h := maxf(200.0, view.y - PANEL_H - 78.0)
	roster_frame = FloatingPanelType.new()
	add_child(roster_frame)
	roster_frame.setup("roster", "FLEET", Color(0.62, 0.86, 0.8), fleet_roster, Vector2(30.0, 38.0), ROSTER_W)
	roster_frame.max_auto_h = free_h * 0.6
	# Build 132: Collapsible left-edge Fleet Roster drawer toggle.
	roster_toggle_btn = Button.new()
	roster_toggle_btn.text = "◀"
	roster_toggle_btn.focus_mode = Control.FOCUS_NONE
	roster_toggle_btn.position = Vector2(2.0, 38.0)
	roster_toggle_btn.custom_minimum_size = Vector2(24.0, 46.0)
	roster_toggle_btn.add_theme_font_size_override("font_size", 12)
	roster_toggle_btn.tooltip_text = "Collapse or expand the left Fleet Roster drawer."
	roster_toggle_btn.pressed.connect(_toggle_roster_drawer)
	add_child(roster_toggle_btn)
	_sync_roster_toggle_btn()
	var cards := VBoxContainer.new()
	cards.add_theme_constant_override("separation", 0)
	add_child(cards)
	remove_child(ship_card)
	remove_child(salvo_card)
	cards.add_child(ship_card)
	cards.add_child(salvo_card)
	card_frame = FloatingPanelType.new()
	add_child(card_frame)
	card_frame.setup("cards", "SELECTED", Color(1.0, 0.78, 0.4), cards, Vector2(maxf(10.0, view.x - 354.0), 38.0), 344.0, [ship_card, salvo_card])
	card_frame.max_auto_h = free_h
	var opt_max_w: float = minf(700.0, maxf(320.0, view.x - 24.0))
	options_frame = FloatingPanelType.new()
	add_child(options_frame)
	options_frame.setup("weapons_options", "WEAPONS OPTIONS", CMD_WEAPONS_COL, advanced_panel, Vector2(10.0, maxf(38.0, view.y - PANEL_H - 220.0)), opt_max_w, [advanced_panel])
	options_frame.max_auto_h = minf(free_h, 420.0)
	if options_frame.size.x > opt_max_w + 40.0 or not options_frame.user_sized:
		options_frame.size.x = opt_max_w
		options_frame.user_sized = false
	options_frame.visible = false
	# Build 124 / Build 133: Compact 3-line fade Bridge Comms ticker in lower-left (click ▲ Log to expand).
	comms_panel = CommsLogPanelType.new()
	comms_panel.ship_clicked.connect(_focus_on_ship_id)
	comms_frame = FloatingPanelType.new()
	add_child(comms_frame)
	var comms_w: float = clampf(view.x * 0.28, 340.0, 460.0)
	var comms_h: float = 156.0
	var comms_y: float = maxf(60.0, view.y - PANEL_H - comms_h - 54.0)
	comms_frame.setup("comms", "BRIDGE COMMS", Color(0.42, 0.88, 1.0), comms_panel, Vector2(10.0, comms_y), comms_w, [], comms_h)
	comms_frame.max_auto_h = minf(free_h * 0.55, 340.0)
	if bool(comms_panel.compact_mode):
		comms_frame.size.y = 156.0
	comms_panel.compact_toggled.connect(func(is_compact: bool) -> void:
		if comms_frame == null:
			return
		var target_h: float = 156.0 if is_compact else 280.0
		var bottom_y: float = comms_frame.position.y + comms_frame.size.y
		comms_frame.size.y = target_h
		comms_frame.position.y = maxf(38.0, bottom_y - target_h)
		_layout_tactical_hud()
	)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_tactical_hud()


# Build 119: keep top bar, bottom command dock, footer, and floating frames strictly inside the viewport
# with zero horizontal overflow across 100%-145% UI text scale.
func _layout_tactical_hud() -> void:
	var view: Vector2 = size
	if view.x <= 0.0 or view.y <= 0.0:
		view = get_viewport_rect().size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var footer_h: float = 32.0
	var msg_w: float = 120.0
	var copy_w: float = 104.0
	if msg_btn != null:
		var m_min: Vector2 = msg_btn.get_combined_minimum_size()
		msg_w = clampf(maxf(120.0, m_min.x + 14.0), 120.0, minf(220.0, view.x * 0.25))
		footer_h = clampf(maxf(32.0, m_min.y + 4.0), 32.0, 48.0)
		msg_btn.anchor_left = 1.0
		msg_btn.anchor_right = 1.0
		msg_btn.anchor_top = 1.0
		msg_btn.anchor_bottom = 1.0
		msg_btn.offset_right = -10.0
		msg_btn.offset_left = -10.0 - msg_w
		msg_btn.offset_bottom = -8.0
		msg_btn.offset_top = -8.0 - footer_h
	if copy_btn != null:
		var c_min: Vector2 = copy_btn.get_combined_minimum_size()
		copy_w = clampf(maxf(104.0, c_min.x + 14.0), 104.0, minf(190.0, view.x * 0.25))
		copy_btn.anchor_left = 1.0
		copy_btn.anchor_right = 1.0
		copy_btn.anchor_top = 1.0
		copy_btn.anchor_bottom = 1.0
		copy_btn.offset_right = -10.0 - msg_w - 8.0
		copy_btn.offset_left = copy_btn.offset_right - copy_w
		copy_btn.offset_bottom = -8.0
		copy_btn.offset_top = -8.0 - footer_h
	if last_log_label != null:
		var right_reserve: float = 10.0 + msg_w + (copy_w + 16.0 if (copy_btn != null and copy_btn.visible) else 12.0)
		last_log_label.anchor_left = 0.0
		last_log_label.anchor_right = 1.0
		last_log_label.anchor_top = 1.0
		last_log_label.anchor_bottom = 1.0
		last_log_label.offset_left = 10.0
		last_log_label.offset_right = -right_reserve
		last_log_label.offset_bottom = -8.0
		last_log_label.offset_top = -8.0 - footer_h
	if log_box != null:
		var log_w: float = minf(630.0, maxf(280.0, view.x - 20.0))
		var log_h: float = minf(340.0, maxf(180.0, view.y - footer_h - 120.0))
		log_box.anchor_left = 1.0
		log_box.anchor_right = 1.0
		log_box.anchor_top = 1.0
		log_box.anchor_bottom = 1.0
		log_box.offset_right = -10.0
		log_box.offset_left = -10.0 - log_w
		log_box.offset_bottom = -(footer_h + 16.0)
		log_box.offset_top = -(footer_h + 16.0 + log_h)
	var cmd_bottom_pad: float = footer_h + 14.0
	if cmd_panel != null:
		cmd_panel.anchor_left = 0.0
		cmd_panel.anchor_right = 1.0
		cmd_panel.anchor_top = 1.0
		cmd_panel.anchor_bottom = 1.0
		cmd_panel.offset_left = 8.0
		cmd_panel.offset_right = -8.0
		cmd_panel.offset_bottom = -cmd_bottom_pad
		cmd_panel.offset_top = -(cmd_bottom_pad + maxf(PANEL_H, view.y * 0.45))
	var cmd_h: float = _cmd_panel_h()
	if campaign_panel != null:
		var camp_w: float = minf(980.0, maxf(320.0, view.x - 20.0))
		var camp_y: float = -cmd_h - 6.0
		campaign_panel.anchor_left = 1.0
		campaign_panel.anchor_right = 1.0
		campaign_panel.anchor_top = 1.0
		campaign_panel.anchor_bottom = 1.0
		campaign_panel.offset_right = -10.0
		campaign_panel.offset_left = -10.0 - camp_w
		campaign_panel.offset_top = camp_y
		campaign_panel.offset_bottom = camp_y
	if tactical_header != null:
		tactical_header.anchor_left = 0.0
		tactical_header.anchor_right = 1.0
		tactical_header.anchor_top = 0.0
		tactical_header.anchor_bottom = 0.0
		tactical_header.offset_left = 0.0
		tactical_header.offset_right = 0.0
		tactical_header.offset_top = 0.0
		tactical_header.offset_bottom = 30.0
	if estimate_strip != null:
		var side_pad: float = 360.0 if view.x >= 1280.0 else 140.0
		estimate_strip.anchor_left = 0.0
		estimate_strip.anchor_right = 1.0
		estimate_strip.anchor_top = 0.0
		estimate_strip.anchor_bottom = 0.0
		estimate_strip.offset_left = side_pad
		estimate_strip.offset_right = -side_pad
		estimate_strip.offset_top = 34.0
		estimate_strip.offset_bottom = 70.0
	# Build 133: TimelineStrip is docked bottom-center inside cmd_panel.
	if timeline_strip != null:
		var tl_w: float = clampf(view.x * 0.46, 400.0, 620.0)
		timeline_strip.custom_minimum_size = Vector2(tl_w, 62.0)
	if strategic_return_btn != null:
		var s_min: Vector2 = strategic_return_btn.get_combined_minimum_size()
		var btn_w: float = clampf(maxf(190.0, s_min.x + 16.0), 190.0, 310.0)
		var btn_h: float = clampf(maxf(32.0, s_min.y + 4.0), 32.0, 44.0)
		strategic_return_btn.anchor_left = 0.5
		strategic_return_btn.anchor_right = 0.5
		strategic_return_btn.anchor_top = 0.0
		strategic_return_btn.anchor_bottom = 0.0
		strategic_return_btn.offset_left = -btn_w * 0.5
		strategic_return_btn.offset_right = btn_w * 0.5
		strategic_return_btn.offset_top = 76.0
		strategic_return_btn.offset_bottom = 76.0 + btn_h
	var free_h: float = maxf(200.0, view.y - cmd_h - 68.0)
	if roster_frame != null:
		roster_frame.max_auto_h = free_h * 0.65
		roster_frame.default_pos = Vector2(30.0, 38.0)
		if roster_frame.position.x + roster_frame.size.x > view.x:
			roster_frame.position.x = maxf(0.0, view.x - roster_frame.size.x)
		if roster_frame.position.y < 34.0 or roster_frame.position.y > maxf(38.0, view.y - 40.0):
			roster_frame.position.y = 38.0
	if roster_toggle_btn != null:
		roster_toggle_btn.position = Vector2(2.0, 38.0)
	if card_frame != null:
		card_frame.max_auto_h = free_h
		card_frame.default_pos = Vector2(maxf(10.0, view.x - 354.0), 38.0)
		if card_frame.position.x + card_frame.size.x > view.x:
			card_frame.position.x = maxf(0.0, view.x - card_frame.size.x)
		if card_frame.position.y < 34.0 or card_frame.position.y > maxf(38.0, view.y - 40.0):
			card_frame.position.y = 38.0
	if options_frame != null:
		var opt_max_w: float = minf(700.0, maxf(320.0, view.x - 24.0))
		options_frame.default_w = opt_max_w
		options_frame.max_auto_h = minf(free_h, 420.0)
		options_frame.default_pos = Vector2(10.0, maxf(10.0, view.y - cmd_h - 240.0))
		if options_frame.size.x > opt_max_w + 40.0:
			options_frame.size.x = opt_max_w
			options_frame.user_sized = false
		elif not options_frame.user_sized:
			options_frame.size.x = opt_max_w
		if options_frame.position.x + options_frame.size.x > view.x:
			options_frame.position.x = maxf(8.0, view.x - options_frame.size.x - 8.0)
		if options_frame.position.y + 40.0 > view.y - cmd_h:
			options_frame.position.y = maxf(10.0, view.y - cmd_h - minf(options_frame.size.y, 260.0) - 8.0)
	if comms_frame != null:
		var cw: float = clampf(view.x * 0.28, 320.0, minf(460.0, view.x - 24.0))
		var ch: float = comms_frame.size.y if not comms_frame.minimized else 190.0
		var cy: float = maxf(54.0, view.y - cmd_h - ch - 12.0)
		comms_frame.default_w = cw
		comms_frame.default_pos = Vector2(10.0, cy)
		comms_frame.max_auto_h = minf(free_h * 0.55, 320.0)
		if comms_frame.position.x + comms_frame.size.x > view.x:
			comms_frame.position.x = maxf(8.0, view.x - comms_frame.size.x - 8.0)
		if comms_frame.position.y + 40.0 > view.y - cmd_h:
			comms_frame.position.y = maxf(54.0, view.y - cmd_h - minf(comms_frame.size.y, 220.0) - 8.0)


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
	if replay_section_panel == null:
		return
	replay_section_panel.visible = on
	var style: StyleBoxFlat = replay_section_panel.get_theme_stylebox("panel")
	style.border_color = Color(1.0, 0.72, 0.2, 0.9) if on else Color(0.2, 0.34, 0.45, 0.6)
	style.set_border_width_all(2 if on else 1)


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
	var key := str(sh["id"])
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
	for key in keys:
		var ship: Dictionary = _ship(str(key))
		centre += Vector2(ship["pos"])
	cam_follow = false
	cam_pos = centre / float(keys.size())
	queue_redraw()


func _assign_group(number: int, custom_name: String = "") -> void:
	if state != "plan" and state != "place":
		return
	var alive := _alive_map()
	var keys: Array[String] = _selected_friendly_keys()
	if keys.is_empty():
		_log("Tactical Fleet %d not set: select friendly ships first." % number)
		return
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
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_clear_group(number)
		accept_event()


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
			chip.tooltip_text = "%s (Group %d) — %s\nLead: %s\nClick or press %d to select (double-tap to focus). Cmd/Ctrl+%d reassigns; right-click or Alt+%d disbands." % [
				fname, number, _group_names(living_ids), lead_name if lead_name != "" else "-", number, number, number]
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
	var rect := Rect2(box_start, box_end - box_start).abs()
	var found: Array[String] = []
	for ship in friendlies:
		var key := str(ship["id"])
		if not bool(ship["alive"]):
			continue
		var sc: Vector2 = last_mid_screen + (Vector2(ship["pos"]) - last_mid_world) * last_px
		if rect.has_point(sc):
			found.append(key)
	var alive := _alive_map()
	var res := ControlGroupsType.apply_box_selection(launch_group, selected_ship, found, mode, alive)
	var next_sel: Array = res["selection"]
	var next_focus := str(res["focus"])
	var action := str(res["action"])
	if found.is_empty() and mode == "replace":
		_set_launch_group([])
		_log("Box selection found no friendly ships.")
		_update_status()
		return
	_set_launch_group(next_sel)
	if next_focus != "":
		selected_ship = next_focus
	solo_pick = ""
	selection_focus = "ship"
	if not launch_group.is_empty():
		var hship := _helm_ship()
		thrust_slider.set_value_no_signal(clampf(float(hship["plan_thrust"]) * float(hship["max_speed"]) / maxf(0.001, _group_slowest()) * 100.0, 0.0, 100.0))
		_on_thrust_changed(thrust_slider.value)
		_sync_launch_spin(_current_launch_capacity(), true)
	if mode == "remove":
		if action == "removed":
			_log("[color=#9fd8ff]Box removed %d ship%s (%d selected).[/color]" % [found.size(), "" if found.size() == 1 else "s", launch_group.size()])
	elif mode == "add":
		if action == "added":
			_log("[color=#9fd8ff]Box added: %s (%d selected).[/color]" % [_group_names(found), launch_group.size()])
	else:
		_log("[color=#9fd8ff]Box selected: %s.[/color]" % _group_names(launch_group))
	_update_status()


func _input(event: InputEvent) -> void:
	# Build 123/141: Global ESC priority for SettingsOverlay & PauseMenuOverlay, and block tactical hotkeys outside tactical mode.
	if SettingsOverlayType.is_open():
		if SettingsOverlayType.is_capturing_hotkey():
			return
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			if settings_ui != null:
				settings_ui.close_modal()
			get_viewport().set_input_as_handled()
		return
	if PauseMenuOverlayType.is_open():
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			if pause_menu_ui != null:
				pause_menu_ui.close_menu()
			get_viewport().set_input_as_handled()
		return
	if (main_menu_ui != null and main_menu_ui.visible) or (strategic_ui != null and strategic_ui.visible):
		return
	# While a number or text box has focus, the keyboard belongs to it: no map hotkeys.
	if event is InputEventKey and _typing_in_field():
		if event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			# Enter (SpinBox applies the value first) or Escape: hand the keyboard back to the map.
			var focused := get_viewport().gui_get_focus_owner()
			if focused != null:
				focused.call_deferred("release_focus")
		return
	# Camera pan keys belong to the camera when no box is being typed in: take them away from UI focus.
	if event is InputEventKey and not (wardroom_popup != null and wardroom_popup.visible):
		if GameSettingsType.hotkey_matches(event, "cam_left") or GameSettingsType.hotkey_matches(event, "cam_right") or GameSettingsType.hotkey_matches(event, "cam_up") or GameSettingsType.hotkey_matches(event, "cam_down"):
			var holder := get_viewport().gui_get_focus_owner()
			if holder != null:
				holder.release_focus()
			get_viewport().set_input_as_handled()
			return
	if state == "edit_scenario" and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Z and (event.ctrl_pressed or event.meta_pressed):
		if scenario_editor != null:
			scenario_editor.undo()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and GameSettingsType.hotkey_matches(event, "commit_turn"):
		if not replay_mode:
			if state == "plan":
				_on_commit()
			elif state == "pause":
				_on_resume()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and GameSettingsType.hotkey_matches(event, "fire_salvo"):
		if not replay_mode and state == "plan":
			_on_launch()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and GameSettingsType.hotkey_matches(event, "next_incoming"):
		_select_next()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and GameSettingsType.hotkey_matches(event, "follow_camera"):
		cam_follow = true
		queue_redraw()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and GameSettingsType.hotkey_matches(event, "cycle_map_view"):
		_cycle_map_preset()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and GameSettingsType.hotkey_matches(event, "toggle_clear_view"):
		_toggle_clear_view()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and not event.echo and GameSettingsType.hotkey_matches(event, "peek_arcs"):
		queue_redraw()
		return
	if event is InputEventKey and event.pressed and not event.echo and GameSettingsType.hotkey_matches(event, "toggle_sfx"):
		if tactical_audio != null:
			var next_sfx := not tactical_audio.enabled
			tactical_audio.set_enabled(next_sfx)
			if audio_check != null:
				audio_check.set_pressed_no_signal(next_sfx)
			_log("[color=#9fd8ff]Tactical SFX %s.[/color]" % ("unmuted" if next_sfx else "muted"))
		get_viewport().set_input_as_handled()
		return
	# Build 93/141: Remappable game execution speed down/up (0.5x / 1x / 2x / 4x).
	if event is InputEventKey and event.pressed and not event.echo and (GameSettingsType.hotkey_matches(event, "speed_down") or GameSettingsType.hotkey_matches(event, "speed_up")):
		var cur_i := SPEED_CHOICES.find(sim_speed)
		if cur_i < 0:
			cur_i = 0
		var delta_i := 1 if GameSettingsType.hotkey_matches(event, "speed_up") else -1
		var next_i := clampi(cur_i + delta_i, 0, SPEED_CHOICES.size() - 1)
		if next_i != cur_i:
			_set_sim_speed(float(SPEED_CHOICES[next_i]), "hotkey")
		get_viewport().set_input_as_handled()
		return
	# Build 82/123: Escape cancels aiming first, closes open tactical popups next, or opens Game Menu.
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if blind_aiming or fire_aiming or probe_aiming or board_aiming:
			blind_aiming = false
			fire_aiming = false
			probe_aiming = false
			board_aiming = false
			move_pending = false
			_log("Aiming cancelled.")
			_update_status()
			queue_redraw()
			get_viewport().set_input_as_handled()
			return
		if deploy_popup != null and deploy_popup.visible:
			deploy_popup.hide()
			get_viewport().set_input_as_handled()
			return
		if wardroom_popup != null and wardroom_popup.visible:
			wardroom_popup.hide()
			get_viewport().set_input_as_handled()
			return
		_open_pause_menu("tactical")
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and ControlGroupsType.digit_for_keycode(event.keycode) > 0:
		var number: int = ControlGroupsType.digit_for_keycode(event.keycode)
		if event.ctrl_pressed or event.meta_pressed:
			_assign_group(number)
		elif event.alt_pressed:
			_clear_group(number)
		else:
			_recall_group(number)
		get_viewport().set_input_as_handled()


# True while the keyboard focus is in a box you type into (a SpinBox's text field or a LineEdit).
func _typing_in_field() -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	return focused is LineEdit or focused is TextEdit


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


func _process(delta: float) -> void:
	var overlay_blocks_tac: bool = (main_menu_ui != null and main_menu_ui.visible) or (strategic_ui != null and strategic_ui.visible)
	if tactical_header != null:
		tactical_header.visible = not overlay_blocks_tac
	if overlay_blocks_tac and estimate_strip != null:
		estimate_strip.visible = false
	if overlay_blocks_tac or PauseMenuOverlayType.is_open() or SettingsOverlayType.is_open():
		return
	status_refresh_accum += delta
	var status_interval := 0.25 if state == "exec" else 0.10
	if status_refresh_accum >= status_interval:
		status_refresh_accum = 0.0
		_update_status()
	var need_fx_redraw := false
	if _step_timed_effects(ew_burst_effects, delta):
		need_fx_redraw = true
	if _step_timed_effects(shimmer_effects, delta):
		need_fx_redraw = true
	if _step_timed_effects(explosion_effects, delta):
		need_fx_redraw = true
	if bridge_chatter != null and bridge_chatter.step_callouts(delta):
		need_fx_redraw = true
	_step_timed_effects(beam_effects, delta)
	_step_timed_effects(ecm_effects, delta)
	_step_timed_effects(pd_effects, delta)
	if need_fx_redraw:
		queue_redraw()
	_fx_step(delta)
	if vector_vfx != null:
		vector_vfx.step(delta, state == "exec")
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
	if pan != Vector2.ZERO and last_px > 0.0:
		cam_follow = false
		cam_pos += pan.normalized() * (PAN_PX_PER_S / last_px) * delta
		queue_redraw()
	_flush_log()
	if replay_mode:
		if replay_playing:
			_set_replay_time(replay_time + delta * replay_speed)
		queue_redraw()
		return
	if state != "exec":
		return
	var exec_dt := minf(delta, 0.1) * TIME_SCALE * sim_speed
	_step_timed_effects(flash, exec_dt, 2.5)
	var remaining := exec_dt
	var frame_sim_start := Time.get_ticks_usec()
	var steps_run := 0
	while remaining > 0.0 and state == "exec":
		if steps_run > 0 and Time.get_ticks_usec() - frame_sim_start >= FRAME_SIM_BUDGET_US:
			break
		var dt := minf(SIM_STEP, remaining)
		var step_start := Time.get_ticks_usec()
		_step(dt)
		perf_sim_ms = lerpf(perf_sim_ms, float(Time.get_ticks_usec() - step_start) / 1000.0, 0.1)
		remaining -= dt
		steps_run += 1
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
		roster_frame.visible = not roster_drawer_collapsed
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


func _assign_captains() -> void:
	for s in friendlies:
		var record: Dictionary = campaign.ship(_campaign_key(s))
		var cap: Dictionary = record.get("captain", {})
		if cap.is_empty():
			cap = {"name": CampaignStateType.random_name(), "personality": OfficerPersonalityType.pick(randi_range(1, OfficerPersonalityType.total_weight())), "battles": 0}
			record["captain"] = cap
			_log("%s: %s %s takes command (%s)." % [s["name"], _captain_rank(s, friendlies), cap["name"], OfficerPersonalityType.display_name(str(cap["personality"]))])
		cap["casualty"] = ""
		s["captain"] = cap
	campaign.save()
	var enemy_flag := _side_decider(hostiles)
	var enemy_flag_id := str(enemy_flag.get("id", ""))
	for s in hostiles:
		var cap_h: Dictionary = {"name": CampaignStateType.random_name(), "personality": OfficerPersonalityType.pick(randi_range(1, OfficerPersonalityType.total_weight())), "known": false, "casualty": ""}
		# Build 97 enemy parity: 35% chance the enemy flagship is led by a named rare commander.
		if str(s["id"]) == enemy_flag_id and randi_range(1, 100) <= 35:
			var pick_cid: String = str(OfficerTraitsType.RARE_ORDER[randi_range(0, OfficerTraitsType.RARE_ORDER.size() - 1)])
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


# ---------- light-speed signals on the map (owner request) ----------
# Your laser messages (pulse orders, the surrender demand and its answer, probe reports) are drawn as
# a bright pulse travelling from sender to receiver at light speed, so the lag can be seen. Each one
# leaves from where the sender was when it went out and heads for where the receiver is now.

# dest_ship_id or dest_probe_id names the receiver (pass "" for the other). lag: seconds in flight.
func _add_light_signal(origin: Vector2, dest_ship_id: String, dest_probe_id: String, lag: float, col: Color, label: String) -> void:
	var sig := {"origin": origin, "ship": dest_ship_id, "probe": dest_probe_id, "dest_pos": origin, "t0": game_time, "t1": game_time + maxf(0.05, lag), "color": col, "label": label}
	sig["dest_pos"] = _signal_dest(sig)
	light_signals.append(sig)


func _signal_dest(sig: Dictionary) -> Vector2:
	var fallback := Vector2(sig.get("dest_pos", sig["origin"]))
	if str(sig.get("salvo", "")) != "":
		var m := _find_salvo(int(sig["salvo"]))
		if not m.is_empty():
			sig["dest_pos"] = Vector2(m["pos"])
			return Vector2(m["pos"])
		return fallback
	if str(sig["probe"]) != "":
		var pr := _probe_by_id(str(sig["probe"]))
		if not pr.is_empty():
			sig["dest_pos"] = Vector2(pr["pos"])
			return Vector2(pr["pos"])
		return fallback
	var s := _ship(str(sig["ship"]))
	if not s.is_empty():
		sig["dest_pos"] = Vector2(s["pos"])
		return Vector2(s["pos"])
	return fallback


func _draw_signal_dot(from_w: Vector2, to_w: Vector2, frac: float, col: Color, label: String, mid_world: Vector2, mid_screen: Vector2, px: float, font: Font, faint: bool = false) -> void:
	var a: Vector2 = mid_screen + (from_w - mid_world) * px
	var b: Vector2 = mid_screen + (to_w - mid_world) * px
	var at := a.lerp(b, clampf(frac, 0.0, 1.0))
	if faint:
		# Build 88: a shared-contact pulse: a thin trail and a small soft dot, no label.
		draw_line(a, at, Color(col, 0.22), 1.0)
		draw_circle(at, 3.5, Color(col, 0.18))
		draw_circle(at, 1.8, Color(col, 0.75))
		return
	# Faint line for the whole path, bright for the part already covered, and the pulse itself.
	draw_line(a, b, Color(col, 0.12), 1.0)
	draw_line(a, at, Color(col, 0.45), 1.5)
	draw_circle(at, 4.0, Color(col, 0.35))
	draw_circle(at, 2.2, Color(1, 1, 1, 0.95))
	if label != "":
		draw_string(font, at + Vector2(6, -6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(col, 0.9))


func _draw_light_signals(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	if replay_mode:
		return
	var live: Array = []
	for sig in light_signals:
		if game_time > float(sig["t1"]):
			continue
		live.append(sig)
		if bool(sig.get("craft_hostile", false)):
			var seen_craft := false
			for fr in friendlies:
				if bool(fr["alive"]) and Vector2(fr["pos"]).distance_to(Vector2(sig["origin"])) <= SENSOR_RANGE:
					seen_craft = true
					break
			if not seen_craft:
				continue
		# A message to an enemy ship you can't see doesn't give away where that ship is.
		var dest_ship := _ship(str(sig["ship"]) if not sig.has("src") else str(sig["src"]))
		if not dest_ship.is_empty() and _is_hostile(dest_ship) and not contact_manager.is_currently_detected("friendly", str(dest_ship["id"])):
			continue
		var frac := (game_time - float(sig["t0"])) / maxf(0.01, float(sig["t1"]) - float(sig["t0"]))
		var label := "%s %.1fs" % [sig["label"], maxf(0.0, float(sig["t1"]) - game_time)]
		_draw_signal_dot(Vector2(sig["origin"]), _signal_dest(sig), frac, sig["color"], label, mid_world, mid_screen, px, font, bool(sig.get("faint", false)))
	light_signals = live
	# Build 90: probe and satellite reports live in probe_reports so packets already sent keep flying even if the source is destroyed.
	for rep in probe_reports:
		if str(rep.get("side", "")) != "friendly":
			continue
		var receiver := _report_receiver(rep)
		if receiver.is_empty():
			continue
		var lag := float(rep["lag"])
		var frac := 1.0 - (float(rep["arrive_t"]) - game_time) / maxf(0.01, lag)
		_draw_signal_dot(Vector2(rep["origin"]), Vector2(receiver["pos"]), frac, Color(0.4, 0.95, 1.0, 0.7), "", mid_world, mid_screen, px, font)


# ---------- satellites that stay on the map (HOUSE, owner request) ----------
# Satellites still in place when a battle ends stay on that battle map and are there, where they
# were left, the next time it is fought over: yours and the enemy's. They are kept in the campaign
# save. There is one battle map for now (MAP_ID); named maps will come with set-piece missions.
# Positions keep: every battle uses the same frame (your side starts at x = 0).
const MAP_ID := "open_space"


func _map_record() -> Dictionary:
	if not campaign.data.has("maps"):
		campaign.data["maps"] = {}
	var maps: Dictionary = campaign.data["maps"]
	if not maps.has(MAP_ID):
		maps[MAP_ID] = {"satellites": []}
	return maps[MAP_ID]


# Called when the battle ends (before the campaign is saved).
func _save_map_satellites() -> void:
	# HOUSE (owner request): the side that wins the battle takes over the loser's satellites on this map.
	var won := not _any_alive(hostiles) and _any_alive(friendlies)
	var lost := not _any_alive(friendlies) and _any_alive(hostiles)
	var taken := 0
	var kept: Array = []
	for pr in probes:
		if str(pr.get("kind", "probe")) == "sat":
			var side := str(pr["side"])
			if won and side == "hostile":
				side = "friendly"
				taken += 1
			elif lost and side == "friendly":
				side = "hostile"
				taken += 1
			kept.append({"side": side, "x": float(Vector2(pr["pos"]).x), "y": float(Vector2(pr["pos"]).y), "laid_by": str(pr.get("parent_name", ""))})
	if taken > 0:
		if won:
			_log("[color=#80ff99]Victory: you take over %d enemy satellite%s left on this map.[/color]" % [taken, "" if taken == 1 else "s"])
		else:
			_log("[color=orange]Defeat: the enemy takes over %d of your satellite%s on this map.[/color]" % [taken, "" if taken == 1 else "s"])
	_map_record()["satellites"] = kept
	var ours := kept.filter(func(k) -> bool: return str(k["side"]) == "friendly").size()
	if ours > 0:
		_log("[color=cyan]%d of your satellite%s stay%s on this map for the next battle here.[/color]" % [ours, "" if ours == 1 else "s", "s" if ours == 1 else ""])


# Called at battle start: puts back the satellites left on this map. Yours report to your flagship;
# the enemy's are hidden like any satellite.
func _load_map_satellites() -> void:
	var saved: Array = _map_record().get("satellites", [])
	var ours := 0
	for k in saved:
		var side := str(k.get("side", "friendly"))
		var owner_ship: Dictionary = _flagship() if side == "friendly" else (_side_decider(hostiles) if not hostiles.is_empty() else {})
		if owner_ship.is_empty():
			continue
		probes.append({"id": "S%d" % next_probe_id, "kind": "sat", "side": side, "parent_id": str(owner_ship["id"]), "parent_name": str(owner_ship["name"]),
			"pos": Vector2(float(k.get("x", 0.0)), float(k.get("y", 0.0))), "vel": Vector2.ZERO,
			"t0": game_time, "sample_acc": 0.0, "reports": [], "known": {}, "pulse_used": false, "pulse_queued": false,
			"pulse_at": -1.0, "revealed_until": -1.0, "spotted": false, "next_pulse_t": -1.0, "inherited": true})
		next_probe_id += 1
		if side == "friendly":
			ours += 1
	if ours > 0:
		_log("[color=cyan]%d satellite%s left on this map in an earlier battle %s still in place and now report%s to %s.[/color]" % [ours, "" if ours == 1 else "s", "is" if ours == 1 else "are", "s" if ours == 1 else "", _flagship()["name"]])


# HOUSE: the enemy flagship drops a satellite at the first commit of a battle, where it starts.
func _ai_consider_satellite() -> void:
	if turn > 1:
		return
	for s in hostiles:
		if bool(s["alive"]) and int(s.get("sats_left", 0)) > 0:
			s["sat_queued"] = true
			return


# ---------- minefields (HOUSE; PROJECT_NOTES section 6d item 8, owner spec 2026-12-04) ----------
# A minefield is a cluster of missile pods laid by a ship. It sits where it was laid (no drift).
# Its sensors (MINE_SENSOR_RANGE, the red 90-hex ring) identify enemy ships, and while it has pods
# left it fires one pod (MINE_POD_MISSILES normal missiles of the laying ship's type) at the nearest
# enemy ship in range, then MINE_VOLLEY_GAP seconds later the next. It is partly stealthy: the other
# side only finds it within MINE_DETECT_RANGE, or once it has fired (the launches give it away).
# What it sees within its sensor range is passed to its side.
# Enemy commanders who know of a field, and expect one of their ships to come within its range in
# the next minute, fire missiles at it (_ai_strike_minefields); each one that arrives may wreck a pod.

func _minefield_by_id(id: String) -> Dictionary:
	for f in minefields:
		if str(f["id"]) == id:
			return f
	return {}


func _on_mine_pressed() -> void:
	var s := _active_friendly()
	if s.is_empty() or state != "plan" or replay_mode or not bool(s["alive"]):
		return
	if bool(s.get("mine_queued", false)):
		s["mine_queued"] = false
		_log("%s's minefield is cancelled." % s["name"])
	elif int(s.get("mines_left", 0)) <= 0:
		_log("%s has no minefield left to lay." % s["name"])
	else:
		s["mine_queued"] = true
		_log("[color=#9cff9c]%s will lay a minefield at the commit, where it is then: %d pods of %d missiles, firing at enemy ships within %d hexes.[/color]" % [s["name"], MINE_PODS, MINE_POD_MISSILES, int(MINE_SENSOR_RANGE)])
	_update_status()


func _lay_minefield(s: Dictionary) -> void:
	s["mines_left"] = int(s.get("mines_left", 0)) - 1
	var side := "hostile" if _is_hostile(s) else "friendly"
	var field := {"id": "M%d" % next_mine_id, "side": side, "pos": Vector2(s["pos"]), "layer_id": str(s["id"]), "layer_name": str(s["name"]),
		"pods": MINE_PODS, "next_volley_t": game_time + MINE_ARM_S, "known": false, "strike_out": false}
	next_mine_id += 1
	minefields.append(field)
	_record_event("minefield_laid", {"ship_id": str(s["id"]), "mine_id": field["id"]})
	if side == "friendly":
		_log("[color=#9cff9c]%s lays minefield %s. It arms in %d s.[/color]" % [s["name"], field["id"], int(MINE_ARM_S)])


# The field's stand-in for a ship when it launches: enough of a ship for the salvo code.
func _mine_shooter(field: Dictionary) -> Dictionary:
	var layer := _ship(str(field["layer_id"]))
	return {"id": "mine-" + str(field["id"]), "name": "Minefield %s" % field["id"], "side": str(field["side"]),
		"pos": Vector2(field["pos"]), "vel": Vector2.ZERO, "facing": 0.0, "intel": 0,
		"missile_size": int(layer.get("missile_size", 1)) if not layer.is_empty() else 1,
		"data": layer.get("data", {}) if not layer.is_empty() else {}}


func _mine_mql(field: Dictionary, r: int) -> int:
	var layer := _ship(str(field["layer_id"]))
	var base := MINE_BASE_MQL
	var top := NEAR_RANGE
	if not layer.is_empty():
		top = _band_top(layer)
		var band := _band_for(layer, mini(r, top))
		if not band.is_empty():
			base = int(band["base_mql"])
	return maxi(1, base + maxi(0, int(float(r - top) / 40.0)))


func _mine_fire(field: Dictionary, target: Dictionary) -> void:
	var shooter := _mine_shooter(field)
	var r := int(round(Vector2(field["pos"]).distance_to(Vector2(target["pos"]))))
	var dir: Vector2 = (Vector2(target["pos"]) - Vector2(field["pos"])).normalized()
	var missile_size := int(shooter["missile_size"])
	var endurance := MissileControllerType.powered_endurance_for_size(missile_size)
	var salvo := {
		"id": next_id, "pos": Vector2(field["pos"]), "vel": dir * MISSILE_SPEED, "drift_velocity": Vector2.ZERO,
		"powered": true, "launch_time": game_time, "activation_time": game_time, "ballistic": false,
		"off_bore": false, "retarget_mql": false, "n": MINE_POD_MISSILES, "n_initial": MINE_POD_MISSILES,
		"mql": _mine_mql(field, r), "size": missile_size, "powered_seconds_max": endurance,
		"powered_seconds_remaining": endurance, "drive_exhausted": false, "target": target,
		"shooter": shooter, "owner": shooter["name"], "side": str(field["side"]), "launch_r": r,
		"probe": false, "dead": false, "from_mine": str(field["id"]),
	}
	next_id += 1
	missiles.append(salvo)
	salvo_index[int(salvo["id"])] = salvo
	field["pods"] = int(field["pods"]) - 1
	field["next_volley_t"] = game_time + MINE_VOLLEY_GAP
	field["known"] = true   # the launches give the field away
	_record_event("minefield_volley", {"mine_id": str(field["id"]), "salvo_id": int(salvo["id"]), "target_id": str(target["id"])})
	if str(field["side"]) == "friendly":
		_log("[color=#9cff9c]Minefield %s fires a pod: %d missiles at %s, range %d, MQL %d. %d pod%s left.[/color]" % [field["id"], MINE_POD_MISSILES, _shown_name(target), r, int(salvo["mql"]), int(field["pods"]), "" if int(field["pods"]) == 1 else "s"])
	else:
		salvo["prompted"] = true
		salvo["detected_at"] = game_time
		_log("[color=yellow]A hidden enemy minefield fires %d missiles (#%d) at %s from %d hexes! Auto countermissiles will answer.[/color]" % [MINE_POD_MISSILES, int(salvo["id"]), _shown_name(target), r])


func _step_minefields(dt: float) -> void:
	if minefields.is_empty() and mine_strikes.is_empty():
		return
	for field in minefields:
		var side := str(field["side"])
		var enemies: Array = hostiles if side == "friendly" else friendlies
		var nearest := {}
		var nearest_d := MINE_SENSOR_RANGE
		for e in enemies:
			if not bool(e["alive"]):
				continue
			var d := Vector2(e["pos"]).distance_to(Vector2(field["pos"]))
			# The field's sensors share what they see with their side.
			if d <= MINE_SENSOR_RANGE:
				_record_sensor_hold(side, str(e["id"]), Vector2(field["pos"]), game_time + 1.0)
				if d < nearest_d and not _boarders_aboard(e, side):
					nearest_d = d
					nearest = e
			# Found when one of the other side's ships comes close enough.
			if not bool(field["known"]) and d <= MINE_DETECT_RANGE:
				field["known"] = true
				if side == "friendly":
					_log("[color=orange]The enemy has found minefield %s (%s came within %d hexes).[/color]" % [field["id"], _shown_name(e), roundi(d)])
				else:
					_log("[color=orange]%s has found an enemy minefield %d hexes away.[/color]" % [_shown_name(e), roundi(d)])
		if not nearest.is_empty() and int(field["pods"]) > 0 and game_time >= float(field["next_volley_t"]):
			_mine_fire(field, nearest)
	_ai_strike_minefields()
	_step_mine_strikes(dt)
	var mf_keep: Array = []
	for mf in minefields:
		if int((mf as Dictionary)["pods"]) > 0:
			mf_keep.append(mf)
	minefields = mf_keep


# Closest a ship comes to a point over the next `horizon` seconds on its current course.
func _closest_approach(s: Dictionary, point: Vector2, horizon: float) -> float:
	var rel: Vector2 = Vector2(s["pos"]) - point
	var v := Vector2(s["vel"])
	var t := 0.0
	if v.length_squared() > 0.0001:
		t = clampf(-rel.dot(v) / v.length_squared(), 0.0, horizon)
	return (rel + v * t).length()


# HOUSE (owner spec): an enemy commander fires on a minefield it knows about when it expects one
# of its ships to come within the field's range in the next minute (or one already is).
func _ai_strike_minefields() -> void:
	for field in minefields:
		if str(field["side"]) != "friendly" or not bool(field["known"]) or bool(field["strike_out"]):
			continue
		var threatened := false
		for s in hostiles:
			if bool(s["alive"]) and _closest_approach(s, Vector2(field["pos"]), AI_MINE_LOOKAHEAD_S) <= MINE_SENSOR_RANGE + AI_MINE_MARGIN:
				threatened = true
				break
		if not threatened:
			continue
		var best := {}
		var best_d := INF
		for s in hostiles:
			if not bool(s["alive"]) or int(s.get("magazine", 0)) <= 0 or _disabled_reason(s) != "":
				continue
			var d := Vector2(s["pos"]).distance_to(Vector2(field["pos"]))
			if d < best_d:
				best_d = d
				best = s
		if best.is_empty():
			continue
		# Draw the missiles from the ship's tubes and magazines like a launch.
		var fired := 0
		for launcher in _effective_launcher_boxes(best):
			if fired >= MINE_STRIKE_MISSILES:
				break
			if float(launcher["ready_at"]) > game_time:
				continue
			var mount := _mount_for_tube(best, str(launcher["id"]))
			if DamageResolverType.mount_ammo(best, mount) <= 0:
				continue
			DamageResolverType.take_ammo(best, mount, 1)
			launcher["ready_at"] = game_time + LAUNCHER_COOLDOWN
			fired += 1
		if fired == 0:
			continue
		field["strike_out"] = true
		mine_strikes.append({"pos": Vector2(best["pos"]), "field_id": str(field["id"]), "n": fired, "shooter_name": _shown_name(best), "side": "hostile"})
		_log("[color=orange]%s fires %d missiles at your minefield %s to clear the way (%d hexes).[/color]" % [_shown_name(best), fired, field["id"], roundi(best_d)])


func _step_mine_strikes(dt: float) -> void:
	if mine_strikes.is_empty():
		return
	var keep: Array = []
	for k in mine_strikes:
		var field := _minefield_by_id(str(k["field_id"]))
		if field.is_empty():
			continue
		var to_field: Vector2 = Vector2(field["pos"]) - Vector2(k["pos"])
		var step := MISSILE_SPEED * dt
		if to_field.length() > step:
			k["pos"] = Vector2(k["pos"]) + to_field.normalized() * step
			keep.append(k)
			continue
		field["strike_out"] = false
		var wrecked := 0
		for i in range(int(k["n"])):
			if int(field["pods"]) - wrecked > 0 and randi_range(1, 100) <= MINE_POD_KILL_CHANCE:
				wrecked += 1
		field["pods"] = int(field["pods"]) - wrecked
		_flash_at(Vector2(field["pos"]), "-%d pods" % wrecked if wrecked > 0 else "miss")
		if str(field["side"]) == "friendly":
			if int(field["pods"]) <= 0:
				_log("[color=orange]%s's missiles destroy minefield %s.[/color]" % [k["shooter_name"], field["id"]])
			else:
				_log("[color=orange]%s's missiles hit minefield %s: %d pod%s wrecked, %d left.[/color]" % [k["shooter_name"], field["id"], wrecked, "" if wrecked == 1 else "s", int(field["pods"])])
		_record_event("minefield_struck", {"mine_id": str(field["id"]), "pods_wrecked": wrecked})
	mine_strikes = keep


func _flash_at(pos: Vector2, text: String) -> void:
	flash.append({"pos": pos, "text": text, "age": 0.0})


func _draw_minefields(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	var m_clip := Rect2(-VIEW_MARGIN, -VIEW_MARGIN, size.x + 2.0 * VIEW_MARGIN, size.y + 2.0 * VIEW_MARGIN)
	for field in minefields:
		var friendly := str(field["side"]) == "friendly"
		if not friendly and not bool(field["known"]) and state != "over":
			continue
		var at: Vector2 = mid_screen + (Vector2(field["pos"]) - mid_world) * px
		var col := Color(0.6, 1.0, 0.6) if friendly else Color(1.0, 0.5, 0.35)
		if friendly:
			var r_sens := MINE_SENSOR_RANGE * px
			if VectorVfxType.circle_perimeter_intersects_rect(at, r_sens, m_clip):
				draw_arc(at, r_sens, 0.0, TAU, 96, Color(1.0, 0.4, 0.3, 0.14), 1.0)
			var r_det := MINE_DETECT_RANGE * px
			if VectorVfxType.circle_perimeter_intersects_rect(at, r_det, m_clip):
				draw_arc(at, r_det, 0.0, TAU, 96, Color(col, 0.08), 1.0)
		# One small hexagon per pod left, around the centre.
		var pods := int(field["pods"])
		for i in range(MINE_PODS):
			var spot := at + Vector2.from_angle(TAU * float(i) / float(MINE_PODS)) * 7.0
			var hexagon := PackedVector2Array()
			for k in range(7):
				hexagon.append(spot + Vector2.from_angle(TAU * float(k) / 6.0) * 3.0)
			if i < pods:
				draw_colored_polygon(hexagon, Color(col, 0.55))
			draw_polyline(hexagon, Color(col, 0.9 if i < pods else 0.3), 1.0)
		var tag := "%s  %d/%d pods" % [field["id"], pods, MINE_PODS]
		if friendly and bool(field["known"]):
			tag += "  (found)"
		draw_string(font, at + Vector2(12, -8), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(col, 0.9))
	for k in mine_strikes:
		var field := _minefield_by_id(str(k["field_id"]))
		if field.is_empty():
			continue
		var at2: Vector2 = mid_screen + (Vector2(k["pos"]) - mid_world) * px
		var heading := (Vector2(field["pos"]) - Vector2(k["pos"])).normalized()
		draw_line(at2 - heading * 10.0, at2, Color(1.0, 0.55, 0.3), 2.5)
		draw_string(font, at2 + Vector2(6, -4), "×%d" % int(k["n"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.55, 0.3))


# ---------- recon probes (HOUSE; PROJECT_NOTES section 6a item D, request 3) ----------
# A probe is launched from a ship at T+0 of a cycle along an aim the player picks with a right-click.
# It coasts with no drive (ballistic), so the other side only notices it within PROBE_DETECT_RANGE.
# Every PROBE_SAMPLE_S it sends what its passive sensor sees (PROBE_SENSOR_RANGE) down a laser link
# to its ship, or to the side's senior surviving ship if its own is gone. The report arrives after
# the light lag for the current distance, so the link follows the ship as it moves. On command (the
# order also travels at light speed) the probe pulses once: a ping from the probe's position whose
# echoes are relayed to the ship. The pulse reveals the probe, not the ship.
# Simplification: a report shows where the enemy ship is when the report arrives, not where it was
# when the probe saw it.

func _probe_by_id(id: String) -> Dictionary:
	if id == "":
		return {}
	for pr in probes:
		if str(pr["id"]) == id:
			return pr
	return {}


# The ship a probe reports to: its own ship, or the side's senior surviving ship.
func _probe_receiver(pr: Dictionary) -> Dictionary:
	var own := _ship(str(pr["parent_id"]))
	if not own.is_empty() and bool(own["alive"]):
		return own
	return _side_decider(hostiles if str(pr["side"]) == "hostile" else friendlies)


# Build 67: your probes and satellites that have not used up their pulse, the selected ship's first,
# oldest first within each ship. (Before, Pulse only reached the selected ship's newest probe.)
func _pulsable_devices() -> Array:
	var own_id := str(_active_friendly().get("id", ""))
	var mine: Array = []
	var others: Array = []
	for pr in probes:
		if str(pr["side"]) != "friendly" or bool(pr["pulse_used"]):
			continue
		if str(pr["parent_id"]) == own_id:
			mine.append(pr)
		else:
			others.append(pr)
	return mine + others


# Can be told to pulse at this commit: no pulse order on its way and not recharging.
func _pulse_ready(pr: Dictionary) -> bool:
	return not bool(pr["pulse_used"]) and float(pr.get("pulse_at", -1.0)) < 0.0 and game_time >= float(pr.get("next_pulse_t", -1.0))


func _fill_pulse_menu() -> void:
	pulse_menu.clear()
	var devices := _pulsable_devices()
	var ready_n := 0
	for pr in devices:
		if _pulse_ready(pr) and not bool(pr["pulse_queued"]):
			ready_n += 1
	pulse_menu.add_icon_item(_icon("pulse"), "Pulse all ready (%d)" % ready_n, PULSE_ALL_ID)
	pulse_menu.set_item_disabled(pulse_menu.get_item_index(PULSE_ALL_ID), ready_n == 0)
	pulse_menu.add_separator()
	for pr in devices:
		var idx := probes.find(pr)
		var is_sat := str(pr.get("kind", "probe")) == "sat"
		var label := "%s  %s from %s" % [pr["id"], "satellite" if is_sat else "probe", pr.get("parent_name", "?")]
		var lag_note := ""
		var receiver := _probe_receiver(pr)
		if not receiver.is_empty():
			lag_note = "  %.1f s away" % LightSpeedType.lag_seconds(Vector2(receiver["pos"]).distance_to(Vector2(pr["pos"])))
		if float(pr.get("pulse_at", -1.0)) >= 0.0:
			label += "  (order on its way)"
		elif game_time < float(pr.get("next_pulse_t", -1.0)):
			label += "  (recharging %d s)" % int(ceil(float(pr["next_pulse_t"]) - game_time))
		else:
			label += lag_note
		pulse_menu.add_icon_check_item(_icon("satellite" if is_sat else "probe"), label, idx)
		var at := pulse_menu.get_item_index(idx)
		pulse_menu.set_item_checked(at, bool(pr["pulse_queued"]))
		pulse_menu.set_item_disabled(at, not _pulse_ready(pr) and not bool(pr["pulse_queued"]))
	if devices.is_empty():
		pulse_menu.add_item("No probes or satellites out that can pulse", -1)
		pulse_menu.set_item_disabled(pulse_menu.get_item_count() - 1, true)


func _on_pulse_menu_chosen(id: int) -> void:
	if state != "plan" or replay_mode:
		return
	if id == PULSE_ALL_ID:
		var named := PackedStringArray()
		for pr in _pulsable_devices():
			if _pulse_ready(pr) and not bool(pr["pulse_queued"]):
				pr["pulse_queued"] = true
				named.append(str(pr["id"]))
		if not named.is_empty():
			_log("[color=cyan]%s will be ordered to pulse at the commit.[/color]" % ", ".join(named))
		pulse_menu.hide()
	elif id >= 0 and id < probes.size():
		var pr: Dictionary = probes[id]
		if not bool(pr["pulse_queued"]) and not _pulse_ready(pr):
			return
		pr["pulse_queued"] = not bool(pr["pulse_queued"])
		if bool(pr["pulse_queued"]):
			_log("[color=cyan]%s %s will be ordered to pulse at the commit.[/color]" % [_probe_word(pr), pr["id"]])
		else:
			_log("%s %s's pulse order is cancelled." % [_probe_word(pr), pr["id"]])
		_fill_pulse_menu()
	_update_status()
	queue_redraw()


func _on_probe_pressed() -> void:
	var s := _active_friendly()
	if s.is_empty() or state != "plan" or replay_mode or not bool(s["alive"]):
		return
	if bool(s.get("probe_queued", false)):
		s["probe_queued"] = false
		probe_aiming = false
		_log("%s's probe launch is cancelled." % s["name"])
	elif probe_aiming:
		probe_aiming = false
		_log("Probe aiming cancelled.")
	elif int(s.get("probes_left", 0)) <= 0:
		_log("%s has no probes left." % s["name"])
	else:
		probe_aiming = true
		fire_aiming = false
		blind_aiming = false
		_log("[color=cyan]Right-click the map to aim %s's probe (press Probe again to cancel).[/color]" % s["name"])
	_update_status()


func _aim_probe(world: Vector2) -> void:
	var s := _active_friendly()
	if s.is_empty() or not bool(s["alive"]):
		return
	var aim := (world - Vector2(s["pos"])).angle()
	s["probe_queued"] = true
	s["probe_aim"] = aim
	_log("[color=cyan]%s will launch a probe at the commit, heading %d deg. It coasts at about %.1f hex/s on top of the ship's own speed.[/color]" % [s["name"], int(round(rad_to_deg(wrapf(aim, 0.0, TAU)))), PROBE_LAUNCH_SPEED])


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
		var d := p.distance_to(last_mid_screen + (Vector2(e["pos"]) - last_mid_world) * last_px)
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
		var d := p.distance_to(last_mid_screen + (Vector2(e["pos"]) - last_mid_world) * last_px)
		if d < best:
			best = d
			found = e
	return found


func _aim_fire(screen_pos: Vector2) -> void:
	var picked := _enemy_at(screen_pos)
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
		queued.append(ship)
	if queued.is_empty():
		return
	if picked.is_empty():
		_log("[color=#ff8a80]%s will each fire a full salvo at their own target at the commit; a ship with no contact of its own fires blind at the point you clicked.[/color]" % _ship_names(queued))
	else:
		_log("[color=#ff8a80]%s will fire a full salvo at %s at the commit.[/color]" % [_ship_names(queued), _shown_name(picked)])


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
			volley.append({"ship": s, "missiles": mini(int(s["magazine"]), _effective_launcher_boxes(s).size())})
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
		if spread.has(str(s["id"])) and _ship_holds(s, _ship(str(spread[str(s["id"])]))):
			target = _ship(str(spread[str(s["id"])]))
		if target.is_empty():
			_log("%s has no target to fire on." % s["name"])
			continue
		var free_tubes: Array = []
		for launcher in _effective_launcher_boxes(s):
			var lid := str(launcher["id"])
			if float(launcher["ready_at"]) <= game_time + QUEUE_EPSILON and not _launcher_held_by_queue(str(s["id"]), lid):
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
		_record_event("manual_fire", {"ship_id": str(s["id"]), "target_id": str(target["id"]), "tubes": wanted})
		var man_mtype := _selected_missile_type()
		_launch(s, target, wanted, man_mtype == "probe", free_tubes, false, 0.0, off_bore, 0, man_mtype)


# At commit: launch queued probes and send queued pulse orders (both sides).
func _fire_queued_probes() -> void:
	for s in fleet:
		if bool(s.get("mine_queued", false)):
			s["mine_queued"] = false
			if bool(s["alive"]) and int(s.get("mines_left", 0)) > 0:
				_lay_minefield(s)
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
	var sat := {"id": "S%d" % next_probe_id, "kind": "sat", "side": side, "parent_id": str(s["id"]), "parent_name": str(s["name"]),
		"pos": Vector2(s["pos"]), "vel": Vector2.ZERO,
		"t0": game_time, "sample_acc": 0.0, "reports": [], "known": {}, "pulse_used": false, "pulse_queued": false,
		"pulse_at": -1.0, "revealed_until": -1.0, "spotted": false, "next_pulse_t": -1.0}
	next_probe_id += 1
	probes.append(sat)
	_record_event("satellite_deploy", {"ship_id": str(s["id"]), "probe_id": sat["id"]})
	if side == "friendly":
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


# Sends the pulse order from the probe's ship; it arrives after the light lag (shown on the map).
func _send_pulse_order(pr: Dictionary) -> void:
	var receiver := _probe_receiver(pr)
	if receiver.is_empty():
		return
	var lag := LightSpeedType.lag_seconds(Vector2(receiver["pos"]).distance_to(Vector2(pr["pos"])))
	pr["pulse_at"] = game_time + lag
	if str(pr["side"]) == "friendly":
		_add_light_signal(Vector2(receiver["pos"]), "", str(pr["id"]), lag, Color(0.4, 0.95, 1.0), "PULSE")
		_log("[color=cyan]Pulse order sent to %s %s; it gets there in %.1f s.[/color]" % [_probe_word(pr).to_lower(), pr["id"], lag])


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
			var lost_note := " (final transmission)" if _probe_by_id(pid).is_empty() else ""
			_log("[color=cyan]%s %s reports %d new enemy ship%s%s (the data took %.1f s to reach %s).[/color]" % [str(rep["probe_word"]), pid, fresh, "" if fresh == 1 else "s", lost_note, float(rep["lag"]), receiver.get("name", "your fleet")])
	probe_reports = pending


func _step_probes(dt: float) -> void:
	_step_probe_reports()
	if probes.is_empty():
		return
	for pr in probes:
		pr["pos"] = Vector2(pr["pos"]) + Vector2(pr["vel"]) * dt
		var side := str(pr["side"])
		var watched: Array = hostiles if side == "friendly" else friendlies
		var receiver := _probe_receiver(pr)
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
			var relay := 0.0 if receiver.is_empty() else LightSpeedType.lag_seconds(Vector2(receiver["pos"]).distance_to(Vector2(pr["pos"])))
			pings.append({"origin": Vector2(pr["pos"]), "t0": game_time, "side": side, "emitter_id": "", "probe_id": str(pr["id"]),
				"emitter_name": "%s %s" % [_probe_word(pr), pr["id"]] if side == "friendly" else "an enemy probe", "relay_delay": relay,
				"reached": {}, "returned": {}, "heard": false, "done": false})
			_record_event("probe_pulse", {"probe_id": str(pr["id"])})
			if side == "friendly":
				_log("[color=cyan]%s %s pulses. Echoes are relayed to %s with a %.1f s delay.[/color]" % [_probe_word(pr), pr["id"], receiver.get("name", "your fleet"), relay])
		# Sensor report down the laser link.
		pr["sample_acc"] = float(pr["sample_acc"]) + dt
		if float(pr["sample_acc"]) < PROBE_SAMPLE_S or receiver.is_empty():
			continue
		pr["sample_acc"] = 0.0
		var seen_ids: Array = []
		for t in watched:
			if bool(t["alive"]) and Vector2(t["pos"]).distance_to(Vector2(pr["pos"])) <= _detect_range(PROBE_SENSOR_RANGE, t):
				seen_ids.append(str(t["id"]))
		if not seen_ids.is_empty():
			var lag := LightSpeedType.lag_seconds(Vector2(receiver["pos"]).distance_to(Vector2(pr["pos"])))
			probe_reports.append({
				"arrive_t": game_time + lag,
				"seen_ids": seen_ids,
				"lag": lag,
				"origin": Vector2(pr["pos"]),
				"side": side,
				"probe_id": str(pr["id"]),
				"probe_word": _probe_word(pr),
				"parent_id": str(pr["parent_id"]),
				"dest_id": str(receiver["id"]),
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
		if bool(pr.get("killer_out", false)) or not _probe_known_to_enemy(pr):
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
		probe_killers.append({"pos": Vector2(best["pos"]), "probe_id": str(pr["id"]), "shooter_name": _shown_name(best), "side": "hostile" if _is_hostile(best) else "friendly"})
		if str(pr["side"]) == "friendly":
			_log("[color=orange]%s fires a countermissile at your probe %s (%d hexes).[/color]" % [_shown_name(best), pr["id"], roundi(best_d)])
		else:
			_log("[color=cyan]%s fires a countermissile at the enemy probe (%d hexes).[/color]" % [_shown_name(best), roundi(best_d)])
	if probe_killers.is_empty():
		return
	var keep: Array = []
	var destroyed: Array = []
	for k in probe_killers:
		var pr := _probe_by_id(str(k["probe_id"]))
		if pr.is_empty():
			continue   # the probe ran out of power or was already destroyed
		var to_probe: Vector2 = Vector2(pr["pos"]) - Vector2(k["pos"])
		var step := CM_SPEED * dt
		if to_probe.length() > CM_INTERCEPT + step:
			k["pos"] = Vector2(k["pos"]) + to_probe.normalized() * step
			keep.append(k)
			continue
		pr["killer_out"] = false
		var mine := str(pr["side"]) == "friendly"
		if randi_range(1, 100) <= PROBE_KILL_CHANCE:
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
			var gone := _probe_by_id(str(pid))
			if not gone.is_empty() and bool(gone.get("inherited", false)):
				var saved: Array = _map_record().get("satellites", [])
				for i in range(saved.size() - 1, -1, -1):
					var entry: Dictionary = saved[i]
					if Vector2(float(entry.get("x", 0.0)), float(entry.get("y", 0.0))).distance_to(Vector2(gone["pos"])) < 0.5:
						saved.remove_at(i)
						break
				campaign.save()
		var surviving_probes: Array = []
		for q_item in probes:
			if not destroyed.has(str((q_item as Dictionary)["id"])):
				surviving_probes.append(q_item)
		probes = surviving_probes


func _draw_probe_killers(mid_world: Vector2, mid_screen: Vector2, px: float) -> void:
	for k in probe_killers:
		var pr := _probe_by_id(str(k["probe_id"]))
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
		var heading := (Vector2(pr["pos"]) - Vector2(k["pos"])).normalized()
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


# A struck or captured ship: out of the fight, but its hull is still there to be seen and boarded.
func _is_hulk(s: Dictionary) -> bool:
	return not bool(s.get("alive", false)) and (bool(s.get("struck", false)) or bool(s.get("captured", false))) and not bool(s.get("exploded", false))


# Build 76: hulks keep drifting on their last velocity instead of stopping dead.
func _drift_hulks(dt: float) -> void:
	for s in fleet:
		if _is_hulk(s):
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
		var craft_n := int(s.get("craft_left", 0))
		board_btn.text = "Pick ship..." if board_aiming else "Board %d" % craft_n
		_tint_button(board_btn, CMD_QUEUED_COL if board_set or board_aiming else Color(0, 0, 0, 0))
		board_btn.disabled = replay_mode or state != "plan" or not alive or (craft_n <= 0 and not board_set)
	# Pulse: how many of your probes and satellites could pulse now; amber while any are set.
	var ready_n := 0
	var set_n := 0
	for pr in _pulsable_devices():
		if _pulse_ready(pr):
			ready_n += 1
		if bool(pr["pulse_queued"]):
			set_n += 1
	pulse_btn.text = "Pulse %d" % ready_n
	_tint_button(pulse_btn, CMD_QUEUED_COL if set_n > 0 else Color(0, 0, 0, 0))
	pulse_btn.disabled = replay_mode or state != "plan" or (ready_n == 0 and set_n == 0)
	var sats := int(s.get("sats_left", 0))
	var sat_set := bool(s.get("sat_queued", false))
	sat_btn.text = "Sat %d" % sats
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
	var at: Vector2 = mid_screen + (Vector2(pr["pos"]) - mid_world) * px
	var col := Color(0.4, 0.95, 1.0) if friendly else Color(1.0, 0.55, 0.3)
	if friendly:
		var p_clip := Rect2(-VIEW_MARGIN, -VIEW_MARGIN, size.x + 2.0 * VIEW_MARGIN, size.y + 2.0 * VIEW_MARGIN)
		if VectorVfxType.circle_perimeter_intersects_rect(at, PROBE_SENSOR_RANGE * px, p_clip):
			draw_arc(at, PROBE_SENSOR_RANGE * px, 0.0, TAU, 64, Color(col, 0.12), 1.0)
		var receiver := _probe_receiver(pr)
		if not receiver.is_empty():
			var rs: Vector2 = mid_screen + (Vector2(receiver["pos"]) - mid_world) * px
			var p_seg := VectorVfxType.clip_segment_to_rect(at, rs, p_clip)
			if p_seg.size() >= 2:
				draw_dashed_line(Vector2(p_seg[0]), Vector2(p_seg[1]), Color(col, 0.25), 1.0, 6.0, false)
	var r := 5.0
	var is_sat := str(pr.get("kind", "probe")) == "sat"
	# Probes are diamonds, satellites small squares.
	var shape := PackedVector2Array([at + Vector2(-r, -r) * 0.8, at + Vector2(r, -r) * 0.8, at + Vector2(r, r) * 0.8, at + Vector2(-r, r) * 0.8]) if is_sat else PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)])
	draw_colored_polygon(shape, Color(col, 0.35))
	shape.append(shape[0])
	draw_polyline(shape, col, 1.5)
	var tag := str(pr["id"])
	if friendly and bool(pr.get("pulse_queued", false)):
		tag += "  PULSE SET"
	elif is_sat and bool(pr.get("inherited", false)):
		tag += "  left from an earlier battle"
	elif is_sat and game_time < float(pr.get("next_pulse_t", -1.0)):
		tag += " (recharging %d s)" % int(ceil(float(pr["next_pulse_t"]) - game_time))
	elif bool(pr["pulse_used"]):
		tag += " (pulsed)"
	draw_string(font, at + Vector2(7, -6), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(col, 0.9))


# ---------- active ping (HOUSE, PROJECT_NOTES section 6a item B) ----------
# A full ping goes out from one ship at light speed (LightSpeed) to PING_RADIUS_HEXES. Each enemy ship
# the wavefront touches is tracked once its echo gets back to where the ping started, and stays tracked
# for PING_HOLD_S. The moment the wavefront touches a ship, that ship's side learns where the pinging
# ship is (held for PING_HOLD_S too), and an enemy ship that hears it goes to action stations.
# Both sides use this one code path; probe pulses will too.

func _can_ping(s: Dictionary) -> bool:
	if not StealthType.weapons_on(s):
		return false   # Build 89: no active sensors until fully awake from stealth
	return bool(s.get("alive", false)) and game_time - float(s.get("last_ping_t", -1000.0)) >= PING_COOLDOWN_S


# ---------- silent running (Build 65, section 6d item 5) ----------
# Rules live in combat/silent_running.gd. Here: the button, the launch flare, the per-tick wake-up,
# and the drive limit for ships and formation centres.

func _on_silent_pressed() -> void:
	var active := _active_friendly()
	if active.is_empty() or state != "plan" or replay_mode or not bool(active["alive"]):
		return
	if StealthType.active(active):
		_log("[color=#9fb4c8]%s is running dark; silent running can't be changed until it is fully awake.[/color]" % active["name"])
		return
	var to_silent := not SilentRunningType.is_silent(active)
	var changed: Array = []
	for ship in _posture_ships():
		if ship.is_empty() or not bool(ship["alive"]):
			continue
		var did: bool = SilentRunningType.go_silent(ship) if to_silent else SilentRunningType.go_loud(ship, game_time)
		if did:
			changed.append(ship)
			_record_event("silent_running", {"ship_id": str(ship["id"]), "mode": SilentRunningType.mode(ship)})
	if not changed.is_empty():
		if to_silent:
			_log("[color=#b8a8ff]%s run%s silent: enemy passive sensors now find %s only within %d hexes. Drive held to %d%%.[/color]" % [
				_ship_names(changed), "s" if changed.size() == 1 else "", "it" if changed.size() == 1 else "them",
				int(SilentRunningType.detect_range(PASSIVE_SHIP_RANGE, changed[0])), int(round(SilentRunningType.DRIVE_FACTOR * 100.0))])
		else:
			_log("[color=#b8a8ff]%s go%s loud. Full drive and a ready crew in %d s; %s can be seen at the full %d hexes from now.[/color]" % [
				_ship_names(changed), "es" if changed.size() == 1 else "", int(SilentRunningType.WAKE_S), "it" if changed.size() == 1 else "they", int(PASSIVE_SHIP_RANGE)])
	_update_status()
	queue_redraw()


# A salvo, a beam volley or a ping lights a silent ship up: it starts going loud at once.
func _break_silence(s: Dictionary, why: String) -> void:
	if not SilentRunningType.go_loud(s, game_time):
		return
	_record_event("silent_running", {"ship_id": str(s["id"]), "mode": "waking", "why": why})
	if not _is_hostile(s):
		_log("[color=orange]%s gives itself away with %s and is no longer running silent. Full drive and a ready crew in %d s.[/color]" % [s["name"], why, int(SilentRunningType.WAKE_S)])


# Each tick: ships that have finished going loud.
func _step_silence() -> void:
	for s in fleet:
		if SilentRunningType.step(s, game_time) and bool(s["alive"]) and not _is_hostile(s):
			_log("%s is fully loud again: full drive, crew ready." % s["name"])


# ---------- stealth (Build 89, item 5 of the owner's 2026-12-06 list) ----------
# Rules live in combat/stealth.gd. A dark ship coasts with its drive, wedge, sidewalls and active
# defences off and is found at a tenth of the usual range. Waking takes 30 s in steps (drive 10 s,
# defences 20 s, weapons 30 s). Ordered from the ship menu during planning. Player only for now.

func _on_stealth_pressed() -> void:
	var active := _active_friendly()
	if active.is_empty() or state != "plan" or replay_mode or not bool(active["alive"]):
		return
	var to_dark := not StealthType.is_dark(active)
	var changed: Array = []
	for ship in _posture_ships():
		if ship.is_empty() or not bool(ship["alive"]):
			continue
		var did: bool = StealthType.go_dark(ship) if to_dark else StealthType.wake(ship, game_time)
		if not did:
			continue
		changed.append(ship)
		if to_dark:
			_apply_dark(ship)
		_record_event("stealth", {"ship_id": str(ship["id"]), "mode": StealthType.mode(ship)})
	if not changed.is_empty():
		var one := changed.size() == 1
		if to_dark:
			_log("[color=#9fb4c8]%s go%s dark: drive, wedge, sidewalls and active defences off, coasting at %.1f hex/s. Enemy sensors find %s only within %d hexes. No firing until fully awake again.[/color]" % [
				_ship_names(changed), "es" if one else "", Vector2(changed[0]["vel"]).length(), "it" if one else "them",
				int(round(PASSIVE_SHIP_RANGE * StealthType.DETECT_FACTOR))])
		else:
			_log("[color=#9fb4c8]%s begin%s waking up: drive and wedge in %d s, defences in %d s, weapons in %d s. Until the drive is lit %s can be found at %d hexes.[/color]" % [
				_ship_names(changed), "s" if one else "", int(StealthType.DRIVE_AT_S), int(StealthType.DEFENSES_AT_S), int(StealthType.READY_AT_S),
				"it" if one else "they", int(round(PASSIVE_SHIP_RANGE * StealthType.WAKE_DETECT_FACTOR))])
	_update_status()
	queue_redraw()


# Everything that switches off at once when a ship goes dark.
func _apply_dark(s: Dictionary) -> void:
	SilentRunningType.reset(s)
	s["coast"] = true
	s["sidewalls_down"] = true
	s["wedge_side"] = ""
	s["wedge_target"] = ""
	s["wedge_roll_left"] = 0.0
	s.erase("dest")
	s.erase("move_arrived")
	s["ping_queued"] = false
	s["probe_queued"] = false
	s["board_queued"] = false


# Each tick: ships waking up from stealth reach their next step.
func _step_stealth() -> void:
	for s in fleet:
		if not StealthType.active(s):
			continue
		s["sidewalls_down"] = not StealthType.defenses_on(s, game_time)
		var reached := StealthType.step(s, game_time)
		if reached == "":
			continue
		if reached == "ready":
			s["sidewalls_down"] = false
		_record_event("stealth", {"ship_id": str(s["id"]), "mode": StealthType.mode(s), "step": reached})
		if _is_hostile(s) or not bool(s["alive"]):
			continue
		match reached:
			"drive":
				_log("[color=#9fb4c8]%s lights its drive and wedge; it can be seen at the full %d hexes again. Helm answers (throttle to resume thrust).[/color]" % [s["name"], int(PASSIVE_SHIP_RANGE)])
			"defenses":
				_log("[color=#9fb4c8]%s has its sidewalls, ECM, point defense and countermissiles back.[/color]" % s["name"])
			"ready":
				_log("[color=#9fb4c8]%s is fully awake: weapons, pings, probes and boarding craft ready.[/color]" % s["name"])


func _stealth_drive_on(s: Dictionary) -> bool:
	return StealthType.drive_on(s, game_time)


func _stealth_defenses_on(s: Dictionary) -> bool:
	return StealthType.defenses_on(s, game_time)


func _stealth_weapons_on(s: Dictionary) -> bool:
	return StealthType.weapons_on(s)


func _stealth_ready_left(s: Dictionary) -> float:
	return StealthType.ready_left(s, game_time)


# Passive range at which the other side finds ship t (silent running or stealth applied).
func _detect_range(base: float, t: Dictionary) -> float:
	if StealthType.active(t):
		return StealthType.detect_range(base, t, game_time)
	return SilentRunningType.detect_range(base, t)


# One ship's drive limit: silent running's share, and nothing at all while dark (Build 89).
func _ship_drive_factor(s: Dictionary) -> float:
	if not StealthType.drive_on(s, game_time):
		return 0.0
	return SilentRunningType.drive_factor(s)


# Share of top speed and acceleration a ship (or a formation centre) may use right now.
# A formation is held back to its slowest member, so one silent ship slows the whole formation.
func _drive_factor(s: Dictionary) -> float:
	var sid := str(s.get("id", ""))
	if not sid.begins_with("formation-"):
		return _ship_drive_factor(s)
	var form: Dictionary = formations.get(int(sid.trim_prefix("formation-")), {})
	if form.is_empty():
		return 1.0
	var members := _formation_members(form, ship_index)
	var raw := _formation_speed_cap(members)
	if members.is_empty() or raw <= 0.0:
		return 1.0
	var limited := INF
	for m in members:
		limited = minf(limited, float(m["max_speed"]) * _ship_drive_factor(m))
	return clampf(limited * FORMATION_SPEED_MARGIN / raw, 0.0, 1.0)


# HOUSE (Build 65): the enemy steers for where it believes a friendly ship is, not where it really
# is. Held on its sensors: the real position. Lost: the last position it saw, carried along the last
# course it saw for up to AI_DEAD_RECKON_S. Never seen: where your fleet was when the battle began.
func _ai_believed_pos(target: Dictionary) -> Vector2:
	var tid := str(target.get("id", ""))
	if contact_manager.is_currently_detected("hostile", tid):
		return Vector2(target["pos"])
	if ai_last_seen.has(tid):
		var rec: Array = ai_last_seen[tid]
		return Vector2(rec[0]) + Vector2(rec[1]) * minf(AI_DEAD_RECKON_S, game_time - float(rec[2]))
	if ai_search_point != null:
		return Vector2(ai_search_point)
	return Vector2(target["pos"])


# Whole seconds until this ship can ping again (0 when it can).
func _ping_wait(s: Dictionary) -> int:
	return int(ceil(maxf(0.0, PING_COOLDOWN_S - (game_time - float(s.get("last_ping_t", -1000.0))))))


func _on_ping_pressed() -> void:
	var s := _active_friendly()
	if s.is_empty() or state != "plan" or replay_mode or not bool(s["alive"]):
		return
	if bool(s.get("ping_queued", false)):
		s["ping_queued"] = false
		_log("%s's ping is cancelled." % s["name"])
	elif not StealthType.weapons_on(s):
		_log("[color=#9fb4c8]%s is running dark; it can ping once it is fully awake.[/color]" % s["name"])
	elif not _can_ping(s):
		_log("%s pinged recently and can ping again in %d s." % [s["name"], _ping_wait(s)])
	else:
		s["ping_queued"] = true
		_log("[color=cyan]%s will ping at the start of the cycle. The pulse reaches %d hexes in %d s, and every enemy ship it touches will know where %s is.[/color]" % [s["name"], int(LightSpeedType.PING_RADIUS_HEXES), int(LightSpeedType.lag_seconds(LightSpeedType.PING_RADIUS_HEXES)), s["name"]])
	_update_status()


# Called at commit, after the enemy has planned: every ship with a ping queued sends it at T+0.
func _fire_queued_pings() -> void:
	for s in fleet:
		if bool(s.get("ping_queued", false)):
			s["ping_queued"] = false
			if _can_ping(s):
				_emit_ping(s)


func _emit_ping(s: Dictionary) -> void:
	_break_silence(s, "its ping")
	s["last_ping_t"] = game_time
	pings.append({"origin": Vector2(s["pos"]), "t0": game_time, "side": "hostile" if _is_hostile(s) else "friendly",
		"emitter_id": str(s["id"]), "emitter_name": str(s["name"]), "reached": {}, "returned": {}, "heard": false, "done": false})
	_record_event("ping", {"ship_id": str(s["id"])})
	if tactical_audio != null and (not _is_hostile(s) or _detected_ship(s)):
		tactical_audio.play("sensor_ping", Vector2(s["pos"]))
	if not _is_hostile(s):
		_log("[color=cyan]%s pings.[/color]" % s["name"])


# Moves every ping's wavefront on. Cost: pings x ships per tick, and there are rarely more than a few pings.
func _step_pings() -> void:
	# Enemy crews answering a heard ping once their reaction time is up.
	if not ai_ping_answers.is_empty():
		var due: Array = []
		var pending_ans: Array = []
		for x_item in ai_ping_answers:
			var x_arr: Array = x_item
			if game_time >= float(x_arr[0]):
				due.append(x_arr)
			else:
				pending_ans.append(x_arr)
		ai_ping_answers = pending_ans
		for x in due:
			var heard_by := _ship(str(x[1]))
			if not heard_by.is_empty() and bool(heard_by["alive"]):
				_ai_answer_ping(heard_by, Vector2(x[2]))
	if pings.is_empty():
		return
	var echo_all := LightSpeedType.echo_seconds(LightSpeedType.PING_RADIUS_HEXES)
	var answers: Array = []   # enemy ships that just heard one of your pings (handled after the loop)
	for p in pings:
		if bool(p["done"]):
			continue
		var age := game_time - float(p["t0"])
		var front := LightSpeedType.front_radius(age)
		var origin: Vector2 = p["origin"]
		var side := str(p["side"])
		var listener_side := "hostile" if side == "friendly" else "friendly"
		var reached: Dictionary = p["reached"]
		var returned: Dictionary = p["returned"]
		for t in (hostiles if side == "friendly" else friendlies):
			var tid := str(t["id"])
			if reached.has(tid) or not bool(t["alive"]):
				continue
			var d := origin.distance_to(Vector2(t["pos"]))
			if d > front:
				continue
			# The echo gets back to the ping's origin after the same trip in reverse.
			reached[tid] = game_time + LightSpeedType.lag_seconds(d)
			_ping_heard(p, t, listener_side)
			if listener_side == "hostile" and not bool(p.get("answered", false)):
				p["answered"] = true
				answers.append([t, Vector2(p["origin"])])
		var ping_rx := _ship(str(p.get("emitter_id", "")))
		var ping_origin := Vector2(ping_rx["pos"]) if not ping_rx.is_empty() else Vector2(p["origin"])
		for tid in reached.keys():
			if not returned.has(tid) and game_time >= float(reached[tid]) + float(p.get("relay_delay", 0.0)):
				returned[tid] = true
				_record_sensor_hold(side, str(tid), ping_origin, game_time + PING_HOLD_S)
		if age >= echo_all + float(p.get("relay_delay", 0.0)) and returned.size() == reached.size():
			p["done"] = true
			if side == "hostile" and returned.is_empty() and p.has("reply_to"):
				_ai_probe_toward(Vector2(p["reply_to"]))
			if side == "friendly":
				if returned.is_empty():
					_log("%s's ping is back: no enemy ships within %d hexes." % [p["emitter_name"], int(LightSpeedType.PING_RADIUS_HEXES)])
				else:
					_log("[color=cyan]%s's ping is back: %d enemy ship%s found, tracked for the next %d s.[/color]" % [p["emitter_name"], returned.size(), "" if returned.size() == 1 else "s", int(PING_HOLD_S)])
	for answer in answers:
		ai_ping_answers.append([game_time + AI_PING_ANSWER_DELAY, str(answer[0]["id"]), answer[1]])
	# A finished ping is kept a few seconds so its ring can fade, then dropped.
	var keep_pings: Array = []
	for q_item in pings:
		var q: Dictionary = q_item
		if not bool(q["done"]) or game_time - float(q["t0"]) < echo_all + float(q.get("relay_delay", 0.0)) + 3.0:
			keep_pings.append(q)
	pings = keep_pings


# The wavefront has just touched this ship: its side learns where the pinging ship (or probe) is.
func _ping_heard(p: Dictionary, listener: Dictionary, listener_side: String) -> void:
	var emitter := _ship(str(p["emitter_id"]))
	if not emitter.is_empty() and bool(emitter["alive"]):
		var eid := str(emitter["id"])
		_record_sensor_hold(listener_side, eid, Vector2(listener["pos"]), game_time + PING_HOLD_S)
	var probe := _probe_by_id(str(p.get("probe_id", "")))
	if not probe.is_empty():
		probe["revealed_until"] = maxf(float(probe.get("revealed_until", -1.0)), game_time + PING_HOLD_S)
	if _is_hostile(listener):
		_set_alert(listener, "action")
	if not bool(p["heard"]):
		p["heard"] = true
		if listener_side == "friendly":
			_log("[color=orange]Enemy ping from %s! It has reached %s, and its echoes will show the enemy where your ships are.[/color]" % [_shown_name(_ship(str(p["emitter_id"]))), listener["name"]])


# HOUSE: an enemy fleet with nothing on its sensors for AI_PING_AFTER_BLIND cycles in a row pings from
# its first ship that can (the flagship when it is able).
func _ai_consider_ping() -> void:
	if not bool(commander_plan.get("blind", false)):
		ai_blind_cycles = 0
		return
	ai_blind_cycles += 1
	# A satellite that is charged pulses first: it is already in place and costs nothing but its cover.
	for pr in probes:
		if str(pr["side"]) == "hostile" and str(pr.get("kind", "probe")) == "sat" and not bool(pr["pulse_queued"]) and float(pr["pulse_at"]) < 0.0 and game_time >= float(pr.get("next_pulse_t", -1.0)) and ai_blind_cycles >= AI_PROBE_AFTER_BLIND:
			pr["pulse_queued"] = true
			ai_blind_cycles = 0
			return
	# A probe out and not yet pulsed: wait for it, and pulse it once it has had time to get clear.
	var out_probe := {}
	for pr in probes:
		if str(pr["side"]) == "hostile" and str(pr.get("kind", "probe")) != "sat" and not bool(pr["pulse_used"]) and not bool(pr["pulse_queued"]) and float(pr["pulse_at"]) < 0.0:
			out_probe = pr
	if not out_probe.is_empty():
		if game_time - float(out_probe["t0"]) >= AI_PROBE_PULSE_AFTER_S:
			out_probe["pulse_queued"] = true
			ai_blind_cycles = 0
		return
	if ai_blind_cycles >= AI_PROBE_AFTER_BLIND:
		for s in hostiles:
			if bool(s["alive"]) and int(s.get("probes_left", 0)) > 0 and not bool(s.get("probe_queued", false)):
				# HOUSE: the enemy aims its probe at your fleet's centre, give or take 15 degrees.
				var centre := Vector2.ZERO
				var count := 0
				for f in friendlies:
					if bool(f["alive"]):
						centre += Vector2(f["pos"])
						count += 1
				if count == 0:
					return
				centre /= float(count)
				s["probe_queued"] = true
				s["probe_aim"] = (centre - Vector2(s["pos"])).angle() + deg_to_rad(randf_range(-15.0, 15.0))
				return
	if ai_blind_cycles < AI_PING_AFTER_BLIND:
		return
	for s in hostiles:
		if _can_ping(s):
			s["ping_queued"] = true
			ai_blind_cycles = 0
			return


func _draw_ping(p: Dictionary, mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	var friendly := str(p["side"]) == "friendly"
	# An enemy ping shows only once it has reached one of your ships.
	if not friendly and not bool(p["heard"]):
		return
	var age := game_time - float(p["t0"])
	var reach := LightSpeedType.PING_RADIUS_HEXES
	var front := LightSpeedType.front_radius(age)
	var centre: Vector2 = mid_screen + (Vector2(p["origin"]) - mid_world) * px
	var base := Color(0.4, 0.95, 1.0) if friendly else Color(1.0, 0.55, 0.3)
	var fade := clampf(1.0 - age / (LightSpeedType.echo_seconds(reach) + 3.0), 0.0, 1.0)
	# The ping's full reach, faint, and the wavefront while it is still spreading (culled to viewport).
	var ping_clip := Rect2(-VIEW_MARGIN, -VIEW_MARGIN, size.x + 2.0 * VIEW_MARGIN, size.y + 2.0 * VIEW_MARGIN)
	var reach_px := reach * px
	if VectorVfxType.circle_perimeter_intersects_rect(centre, reach_px, ping_clip):
		draw_arc(centre, reach_px, 0.0, TAU, 128, Color(base, 0.15 * fade), 1.0)
	if front < reach:
		var front_px := maxf(1.0, front * px)
		if VectorVfxType.circle_perimeter_intersects_rect(centre, front_px, ping_clip):
			draw_arc(centre, front_px, 0.0, TAU, 128, Color(base, 0.9 - 0.5 * front / reach), 2.5)
	var label := ("PING  " + str(p["emitter_name"])) if friendly else "ENEMY PING"
	if ping_clip.has_point(centre):
		draw_string(font, centre + Vector2(8, 14), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(base, 0.9 * fade))


func _prune_old_sightings() -> void:
	var cutoff := game_time - SIGHTING_MAX_AGE_S
	if cutoff <= 0.0:
		return
	for side in ["friendly", "hostile"]:
		var by_target: Dictionary = sightings[side]
		for target_id in by_target.keys():
			var per_target: Dictionary = by_target[target_id]
			for observer_id in per_target.keys():
				var spans: Array = per_target[observer_id]
				var w := 0
				for i in range(spans.size()):
					var sp: Array = spans[i]
					if float(sp[1]) >= cutoff:
						spans[w] = sp
						w += 1
				if w < spans.size():
					spans.resize(w)


func _update_contacts(dt: float) -> void:
	# Build 141: Periodically prune expired sighting spans so _ship_sighting_info stays O(1)-bounded.
	sighting_prune_accum += dt
	if sighting_prune_accum >= SIGHTING_PRUNE_INTERVAL:
		sighting_prune_accum = 0.0
		_prune_old_sightings()
	var has_scenario_rt := scenario_rt != null
	var passive_hulk_r2 := PASSIVE_SHIP_RANGE * PASSIVE_SHIP_RANGE
	# Each side tracks every enemy ship: held while any of its living ships is within passive range.
	for side in ["friendly", "hostile"]:
		var watchers: Array = _living(friendlies if side == "friendly" else hostiles)
		# Hoist per-watcher sensor multipliers & positions outside the target loop (O(N) instead of O(N^2)).
		var w_count := watchers.size()
		var w_pos: PackedVector2Array = PackedVector2Array()
		var w_mult: PackedFloat32Array = PackedFloat32Array()
		var w_id: PackedStringArray = PackedStringArray()
		w_pos.resize(w_count)
		w_mult.resize(w_count)
		w_id.resize(w_count)
		for wi in range(w_count):
			var obs: Dictionary = watchers[wi]
			w_pos[wi] = Vector2(obs["pos"])
			var obs_tech_sen := float((obs.get("strategic_tech", {}) as Dictionary).get("sensor_mult", 1.0))
			var adm_sen := maxf(1.0, float(_active_admiral_for(obs).get("sensor_mult", 1.0)))
			w_mult[wi] = obs_tech_sen * adm_sen
			w_id[wi] = str(obs["id"])
		for target in (hostiles if side == "friendly" else friendlies):
			var seen := false
			var sight_id := str(target["id"])
			var tgt_pos := Vector2(target["pos"])
			if bool(target["alive"]):
				# A silent ship is only found at part of the usual passive range (combat/silent_running.gd).
				var passive_range := _detect_range(PASSIVE_SHIP_RANGE, target)
				for wi in range(w_count):
					var obs_pos := w_pos[wi]
					var eff_passive := passive_range * w_mult[wi] * (scenario_rt.sensor_range_mult(obs_pos, tgt_pos) if has_scenario_rt else 1.0)
					if obs_pos.distance_squared_to(tgt_pos) <= eff_passive * eff_passive:
						seen = true
						_note_sighting(side, sight_id, w_id[wi])
				# A ping echo (or the enemy hearing this ship's ping) holds the track for a while.
				if not seen and float((ping_holds[side] as Dictionary).get(sight_id, -1.0)) > game_time:
					seen = true
			elif _is_hulk(target):
				# Build 76: a ship that has struck (or been captured) stays on sensors as a hulk within
				# passive range, so it can still be boarded. Destroyed ships still drop off.
				for wi in range(w_count):
					if w_pos[wi].distance_squared_to(tgt_pos) <= passive_hulk_r2:
						seen = true
						_note_sighting(side, sight_id, w_id[wi])
			# Build 90: if a delayed light-speed sighting from a distant or destroyed scout is arriving at any living ship now, keep the track live.
			if not seen and (bool(target["alive"]) or _is_hulk(target)):
				for watcher in watchers:
					if _ship_holds(watcher, target):
						seen = true
						break
			contact_manager.update_contact(side, sight_id, seen, tgt_pos, Vector2(target["vel"]), game_time, dt)
			# Build 99 (Option C): spotting an enemy ship for the first time inside SURPRISE_RANGE catches ships at ease.
			if seen and bool(target["alive"]) and not (spotted_ship_ids[side] as Dictionary).has(sight_id):
				(spotted_ship_ids[side] as Dictionary)[sight_id] = true
				for watcher in watchers:
					if _alert(watcher) == "ease":
						var s_dist := Vector2(watcher["pos"]).distance_to(tgt_pos)
						if s_dist <= SURPRISE_RANGE:
							_trigger_ship_surprise(watcher, target, s_dist)
						else:
							_set_alert(watcher, "action", ": enemy contact %s spotted at %d hexes" % [_shown_name(target), roundi(s_dist)])
			# Build 74: what your sensors learn about an enemy ship follows the contact manager's own
			# stages (3 s of track: classified, 5 s: identified). Kept once reached, even if the
			# track is lost later.
			if side == "friendly" and seen:
				_note_identification(sight_id)
				if bool(target["alive"]) and not known_enemy_ships.has(sight_id):
					known_enemy_ships[sight_id] = true
					_trigger_auto_slow("new contact %s" % _shown_name(target))
					var spotter := _nearest_living_friendly(tgt_pos)
					if not spotter.is_empty():
						var dvec := tgt_pos - Vector2(spotter["pos"])
						_chatter_emit("contact_new", spotter, {
							"range": dvec.length(),
							"bearing_deg": rad_to_deg(dvec.angle()),
							"target_name": _shown_name(target),
						})
			if side == "hostile" and seen:
				_note_enemy_identification(sight_id)
			# What the enemy last saw of each of your ships: it steers for that once it loses you.
			if seen and side == "hostile":
				ai_last_seen[sight_id] = [tgt_pos, Vector2(target["vel"]), game_time]
	_spawn_contact_pulses()
	intel_pulse_accum += dt
	if intel_pulse_accum >= INTEL_PULSE_SCAN_INTERVAL:
		intel_pulse_accum = 0.0
		_step_continuous_intel_pulses()
	# Missile contacts use existing powered/coast detection ranges (accelerated via SpatialGrid).
	var friendly_eyes := _living(friendlies)
	var hostile_eyes := _living(hostiles)
	var active_salvo_ids := {}
	for missile in missiles:
		if missile["dead"]:
			continue
		var cid := "salvo-%d" % int(missile["id"])
		active_salvo_ids[cid] = true
		var side := "friendly" if _is_hostile_salvo(missile) else "hostile"
		var base_det := SENSOR_RANGE if bool(missile.get("powered", true)) else PASSIVE_BALLISTIC_MISSILE_RANGE
		var detection_range := base_det * MissileTypesType.detect_mult(str(missile.get("missile_type", "standard")))
		var detected := false
		var m_pos_v := Vector2(missile["pos"])
		var obs_grid: SpatialGrid = spatial_grid_friendly if side == "friendly" else spatial_grid_hostile
		if obs_grid != null and obs_grid.size() > 0:
			detected = not obs_grid.nearest(m_pos_v, detection_range).is_empty()
		else:
			var observers: Array = friendly_eyes if side == "friendly" else hostile_eyes
			var det_r_sq := detection_range * detection_range
			for observer in observers:
				if m_pos_v.distance_squared_to(Vector2(observer["pos"])) <= det_r_sq:
					detected = true
					break
		contact_manager.update_contact(side, cid, detected, m_pos_v, Vector2(missile["vel"]), game_time, dt, bool(missile.get("powered", true)))
		# A friendly salvo first seen by the enemy can catch a ship standing down.
		if side == "hostile" and detected and not missile.has("enemy_saw_at"):
			missile["enemy_saw_at"] = game_time
			_check_surprise(missile)
		# An enemy salvo that launched dark gets its countermissile prompt when sensors first pick it up.
		if side == "friendly" and detected and not missile.has("detected_at"):
			missile["detected_at"] = game_time
			_check_surprise(missile)
			var m_tgt: Dictionary = missile.get("target", {})
			if not m_tgt.is_empty() and m_pos_v.distance_to(Vector2(m_tgt.get("pos", Vector2.ZERO))) <= AUTO_CM_RANGE:
				_trigger_auto_slow("incoming salvo #%d" % int(missile["id"]))
			var warn_ship: Dictionary = m_tgt if (not m_tgt.is_empty() and not _is_hostile(m_tgt) and bool(m_tgt.get("alive", false))) else _nearest_living_friendly(m_pos_v)
			if not warn_ship.is_empty():
				var wvec := m_pos_v - Vector2(warn_ship["pos"])
				_chatter_emit("salvo_incoming", warn_ship, {"count": int(missile.get("n", 0)), "bearing_deg": rad_to_deg(wvec.angle())})
		if side == "friendly" and detected and not bool(missile.get("prompted", false)) and state == "exec":
			missile["prompted"] = true
			if _needs_manual_prompt(missile):
				_prompt_incoming(missile, "detected")
			else:
				var log_tgt: Dictionary = missile.get("target", {})
				if not log_tgt.is_empty():
					_log("[color=yellow]Salvo #%d (%d missiles) picked up, %d hexes from %s. Auto countermissiles will answer.[/color]" % [
						int(missile["id"]), int(missile["n"]), int(round(m_pos_v.distance_to(Vector2(log_tgt.get("pos", Vector2.ZERO))))), str(log_tgt.get("name", "target"))])
				else:
					_log("[color=yellow]Salvo #%d (%d missiles) picked up. Auto countermissiles will answer.[/color]" % [
						int(missile["id"]), int(missile["n"])])
	contact_manager.prune_salvos(active_salvo_ids)


# ---------- each ship's own sensor picture (Build 81, HOUSE; owner 2026-12-06) ----------
# A ship knows an enemy when its own sensors see it, or when the report of a ship that saw it has had
# time to reach it at light speed (LightSpeed, 10 hexes/s). The map shows what the selected ship (or
# the selected linked group) knows; with nothing selected, what the flagship knows. Ping echoes,
# probe and satellite pulses still count for the whole side at once (as before).

# One observer saw one target this tick: extend its current sighting, or start a new one.
func _note_sighting(side: String, target_id: String, observer_id: String) -> void:
	var by_target: Dictionary = sightings[side]
	if not by_target.has(target_id):
		by_target[target_id] = {}
	var per_target: Dictionary = by_target[target_id]
	if not per_target.has(observer_id):
		per_target[observer_id] = []
	var obs := _ship(observer_id)
	var obs_pos := Vector2(obs["pos"]) if not obs.is_empty() else Vector2.ZERO
	var spans: Array = per_target[observer_id]
	if not spans.is_empty():
		var last_span: Array = spans[spans.size() - 1]
		if game_time - float(last_span[1]) <= SIGHT_JOIN_S:
			last_span[1] = game_time
			if last_span.size() >= 3:
				last_span[2] = obs_pos
			return
	spans.append([game_time, game_time, obs_pos])
	sighting_events.append([side, target_id, observer_id])   # Build 88: first seen, or seen again after a gap
	while spans.size() > 1 and float((spans[0] as Array)[1]) < game_time - SIGHT_KEEP_S:
		spans.pop_front()


# Build 88 (owner 2026-12-06): when a ship sees an enemy for the first time, or sees it again after
# losing it, a faint light-speed pulse leaves the detecting ship for each ship of its side that does not
# yet hold the contact. The delay is the same one _ship_holds uses (10 hexes/s), so the pulse shows
# exactly when each ship learns of it. Each receiver gets one pulse per contact (from the nearest
# ship that saw it), and not again for CONTACT_PULSE_GAP_S, so a big fleet doesn't turn into a tangle.
const CONTACT_PULSE_GAP_S := 6.0
const CONTACT_PULSE_COL_FRIENDLY := Color(0.55, 0.85, 1.0)
const CONTACT_PULSE_COL_HOSTILE := Color(1.0, 0.55, 0.4)


func _spawn_contact_pulses() -> void:
	if sighting_events.is_empty():
		return
	var events := sighting_events
	sighting_events = []
	if replay_mode:
		return
	# Group the observers that began a sighting this tick by side and target.
	var groups := {}
	for ev in events:
		var key := "%s|%s" % [ev[0], ev[1]]
		if not groups.has(key):
			groups[key] = {"side": str(ev[0]), "target": str(ev[1]), "observers": []}
		(groups[key]["observers"] as Array).append(str(ev[2]))
	for key in groups.keys():
		var grp: Dictionary = groups[key]
		var side: String = grp["side"]
		var target := _ship(str(grp["target"]))
		if target.is_empty():
			continue
		var observers: Array = grp["observers"]
		for receiver in _living(friendlies if side == "friendly" else hostiles):
			var rid := str(receiver["id"])
			if rid in observers or _ship_holds(receiver, target):
				continue
			var pair := "%s|%s|%s" % [side, str(grp["target"]), rid]
			if game_time < float(contact_pulse_until.get(pair, -1.0)):
				continue
			var nearest := {}
			var nearest_d := INF
			for oid in observers:
				var o := _ship(str(oid))
				if o.is_empty():
					continue
				var d := Vector2(o["pos"]).distance_to(Vector2(receiver["pos"]))
				if d < nearest_d:
					nearest_d = d
					nearest = o
			if nearest.is_empty():
				continue
			var lag := LightSpeedType.lag_seconds(nearest_d)
			contact_pulse_until[pair] = game_time + maxf(lag, CONTACT_PULSE_GAP_S)
			_add_light_signal(Vector2(nearest["pos"]), rid, "", lag, CONTACT_PULSE_COL_FRIENDLY if side == "friendly" else CONTACT_PULSE_COL_HOSTILE, "")
			if not light_signals.is_empty():
				var sig: Dictionary = light_signals[light_signals.size() - 1]
				sig["faint"] = true
				if side == "hostile":
					sig["src"] = str(nearest["id"])   # drawn only while you can see the ship that sent it


# Build 95: record a timestamped ship-position history so distant fleets plot light-lagged enemy positions.
func _sample_target_history(dt: float) -> void:
	target_hist_accum += dt
	var need_init := target_history.is_empty()
	if not need_init and target_hist_accum < TARGET_HIST_STEP:
		return
	target_hist_accum = 0.0
	var cutoff := game_time - (SIGHT_KEEP_S + 10.0)
	for s in fleet:
		var tid := str(s["id"])
		if not target_history.has(tid):
			target_history[tid] = []
		var arr: Array = target_history[tid]
		arr.append({"t": game_time, "pos": Vector2(s["pos"]), "facing": float(s["facing"])})
		while arr.size() > 2 and float((arr[0] as Dictionary)["t"]) < cutoff:
			arr.pop_front()


# Build 95: interpolate where a ship actually was at an earlier mission time `at_t`.
func _enemy_state_at(target: Dictionary, at_t: float) -> Dictionary:
	var tid := str(target.get("id", ""))
	var arr: Array = target_history.get(tid, [])
	if arr.is_empty() or at_t >= game_time - 0.05:
		return {"pos": Vector2(target["pos"]), "facing": float(target["facing"])}
	if at_t <= float((arr[0] as Dictionary)["t"]):
		var first: Dictionary = arr[0]
		return {"pos": Vector2(first["pos"]), "facing": float(first["facing"])}
	for i in range(arr.size() - 1, 0, -1):
		var hi: Dictionary = arr[i]
		var lo: Dictionary = arr[i - 1]
		if at_t >= float(lo["t"]):
			var span_t := maxf(0.001, float(hi["t"]) - float(lo["t"]))
			var w := clampf((at_t - float(lo["t"])) / span_t, 0.0, 1.0)
			return {
				"pos": Vector2(lo["pos"]).lerp(Vector2(hi["pos"]), w),
				"facing": lerp_angle(float(lo["facing"]), float(hi["facing"]), w),
			}
	return {"pos": Vector2(target["pos"]), "facing": float(target["facing"])}


# Build 95: record a sensor hold from a ping, probe, satellite, or minefield with its origin position
# so distant friendly fleets learn about the track at light speed instead of instantaneously.
func _record_sensor_hold(side: String, target_id: String, origin_pos: Vector2, expire_t: float) -> void:
	var p_holds: Dictionary = ping_holds[side]
	p_holds[target_id] = maxf(float(p_holds.get(target_id, -1.0)), expire_t)
	var s_holds: Dictionary = sensor_holds[side]
	if not s_holds.has(target_id):
		s_holds[target_id] = []
	var list: Array = s_holds[target_id]
	# Merge with an existing recent hold from nearby origin to keep the array small.
	if not list.is_empty():
		var last_h: Dictionary = list[list.size() - 1]
		if Vector2(last_h["origin"]).distance_to(origin_pos) <= 10.0 and game_time - float(last_h["t1"]) <= 2.0:
			last_h["t1"] = maxf(float(last_h["t1"]), expire_t)
			last_h["origin"] = origin_pos
			return
	list.append({"origin": origin_pos, "t0": game_time, "t1": expire_t})
	var drop_before := game_time - (SIGHT_KEEP_S + 10.0)
	while list.size() > 1 and float((list[0] as Dictionary)["t1"]) < drop_before:
		list.pop_front()


# Build 95: continuous light-speed intel stream between separated friendly fleets.
# While one fleet directly observes enemy ships, it periodically transmits light-speed INTEL pulses
# across the map to distant friendly formations/ships (> INTEL_RELAY_MIN_DIST away) that cannot see them.
func _step_continuous_intel_pulses() -> void:
	if replay_mode or state != "exec":
		return
	var live_f := _living(friendlies)
	if live_f.size() < 2:
		return
	# Find all enemies currently directly observed by at least one friendly ship (or active sensor hold).
	var spotters_by_enemy := {}
	var by_target: Dictionary = sightings["friendly"]
	for e in hostiles:
		if not bool(e["alive"]) and not _is_hulk(e):
			continue
		var eid := str(e["id"])
		var per_t: Dictionary = by_target.get(eid, {})
		var active_obs: Array = []
		for oid in per_t.keys():
			var spans: Array = per_t[oid]
			if not spans.is_empty() and game_time - float((spans[spans.size() - 1] as Array)[1]) <= SIGHT_JOIN_S:
				var obs_ship := _ship(str(oid))
				if not obs_ship.is_empty() and bool(obs_ship["alive"]):
					active_obs.append(obs_ship)
		if not active_obs.is_empty():
			spotters_by_enemy[eid] = active_obs
	if spotters_by_enemy.is_empty():
		return
	# Group distant friendly receivers by formation guide (plus unformed lone ships) so a 10-ship distant
	# fleet gets one clean continuous intel stream rather than 10 overlapping lines.
	var receivers: Array = []
	var seen_fids := {}
	for fr in live_f:
		var fid := int(fr.get("formation_id", 0))
		if fid > 0 and formations.has(fid):
			if seen_fids.has(fid):
				continue
			seen_fids[fid] = true
			var guide := _formation_guide(fr)
			receivers.append(guide if not guide.is_empty() else fr)
		else:
			receivers.append(fr)
	for rx in receivers:
		var rx_id := str(rx["id"])
		if game_time < float(intel_relay_until.get(rx_id, -1.0)):
			continue
		var best_src := {}
		var best_d := INF
		var any_unseen := false
		var any_new_intel := false
		for eid in spotters_by_enemy.keys():
			var e_ship := _ship(str(eid))
			if e_ship.is_empty():
				continue
			var rx_info := _ship_sighting_info(rx, e_ship)
			if bool(rx_info["direct"]):
				continue   # this distant ship already sees that enemy on its own sensors
			any_unseen = true
			if not bool(rx_info["held"]):
				any_new_intel = true
			for obs_s in (spotters_by_enemy[eid] as Array):
				var d := Vector2(obs_s["pos"]).distance_to(Vector2(rx["pos"]))
				if d < best_d:
					best_d = d
					best_src = obs_s
		if not any_unseen or best_src.is_empty() or best_d < INTEL_RELAY_MIN_DIST:
			continue
		var lag := LightSpeedType.lag_seconds(best_d)
		intel_relay_until[rx_id] = game_time + INTEL_PULSE_INTERVAL_S
		var lbl := "INTEL" if any_new_intel else ""
		_add_light_signal(Vector2(best_src["pos"]), rx_id, "", lag, CONTACT_PULSE_COL_FRIENDLY, lbl)
		if not light_signals.is_empty():
			var sig: Dictionary = light_signals[light_signals.size() - 1]
			sig["faint"] = not any_new_intel


# Build 95: full sighting info for `ship` looking at `target`:
# {"held": bool, "lag": float, "pos": Vector2, "facing": float, "direct": bool}.
func _ship_sighting_info(ship: Dictionary, target: Dictionary) -> Dictionary:
	if ship.is_empty() or target.is_empty() or _is_blind_point(target):
		return {"held": false, "lag": INF, "pos": Vector2.ZERO, "facing": 0.0, "direct": false}
	var side := "hostile" if _is_hostile(ship) else "friendly"
	var target_id := str(target.get("id", ""))
	var here := Vector2(ship["pos"])
	var own_id := str(ship["id"])
	var best_lag := INF
	var is_direct := false
	var per_target: Dictionary = (sightings[side] as Dictionary).get(target_id, {})
	# Build 106: fast-path direct self-sighting (lag == 0.0) to avoid scanning all 12 observers + holds.
	if per_target.has(own_id):
		var own_spans: Array = per_target[own_id]
		for oi in range(own_spans.size() - 1, -1, -1):
			var ospan: Array = own_spans[oi]
			if game_time >= float(ospan[0]) - QUEUE_EPSILON and game_time <= float(ospan[1]) + SIGHT_JOIN_S:
				return {"held": true, "lag": 0.0, "pos": Vector2(target["pos"]), "facing": float(target["facing"]), "direct": true}
	for observer_id in per_target.keys():
		if str(observer_id) == own_id:
			continue
		var fallback_pos := here
		var observer := _ship(str(observer_id))
		if not observer.is_empty():
			fallback_pos = Vector2(observer["pos"])
		for span in per_target[observer_id]:
			var tx_pos := fallback_pos if (span as Array).size() < 3 else Vector2(span[2])
			var lag := LightSpeedType.lag_seconds(here.distance_to(tx_pos))
			if lag >= best_lag:
				continue
			var news_from := game_time - lag
			if news_from >= float(span[0]) - QUEUE_EPSILON and news_from <= float(span[1]) + SIGHT_JOIN_S:
				best_lag = lag
				is_direct = false
	# Light-speed relayed sensor holds (pings, probes, satellites, minefields).
	var s_list: Array = (sensor_holds[side] as Dictionary).get(target_id, [])
	var max_sensor_t1 := -1.0
	for hold in s_list:
		max_sensor_t1 = maxf(max_sensor_t1, float(hold["t1"]))
		var h_lag := LightSpeedType.lag_seconds(here.distance_to(Vector2(hold["origin"])))
		var h_news := game_time - h_lag
		if h_news >= float(hold["t0"]) - QUEUE_EPSILON and h_news <= float(hold["t1"]):
			if h_lag < best_lag:
				best_lag = h_lag
				is_direct = h_lag < 0.5
	# Captured tactical plots (written directly to ping_holds by boarding_ops) bypass sensor_holds.
	var raw_ping_t1 := float((ping_holds[side] as Dictionary).get(target_id, -1.0))
	if raw_ping_t1 > game_time and raw_ping_t1 > max_sensor_t1 + 0.05:
		best_lag = 0.0
		is_direct = true
	if best_lag == INF:
		return {"held": false, "lag": INF, "pos": Vector2(target["pos"]), "facing": float(target["facing"]), "direct": false}
	var reported := _enemy_state_at(target, game_time - best_lag)
	return {"held": true, "lag": best_lag, "pos": reported["pos"], "facing": reported["facing"], "direct": is_direct}


# True when this ship holds a track on the target now: its own sensors, or a sighting report from
# another ship of its side that has had time to arrive at light speed.
func _ship_holds(ship: Dictionary, target: Dictionary) -> bool:
	return bool(_ship_sighting_info(ship, target)["held"])


# Build 95: freshest sighting info held by the currently selected ship/group (or flagship).
func _viewer_sighting_info(e: Dictionary) -> Dictionary:
	if not _is_hostile(e):
		return {"held": true, "lag": 0.0, "pos": Vector2(e["pos"]), "facing": float(e["facing"]), "direct": true}
	if (e.has("boarding") and str((e["boarding"] as Dictionary).get("side", "")) == "friendly") or (bool(e.get("captured", false)) and str(e.get("captured_by", "")) == "friendly"):
		return {"held": true, "lag": 0.0, "pos": Vector2(e["pos"]), "facing": float(e["facing"]), "direct": true}
	var best := {"held": false, "lag": INF, "pos": Vector2(e["pos"]), "facing": float(e["facing"]), "direct": false}
	for viewer in _posture_ships():
		if viewer.is_empty():
			continue
		var info := _ship_sighting_info(viewer, e)
		if bool(info["held"]) and float(info["lag"]) < float(best["lag"]):
			best = info
			if float(best["lag"]) <= 0.0:
				break
	return best


# Build 95: world position where a ship is currently drawn on the player's map (live for friendlies,
# light-lagged reported position for enemies seen only through a distant friendly fleet).
func _displayed_ship_pos(s: Dictionary) -> Vector2:
	if not _is_hostile(s):
		return Vector2(s["pos"])
	var info := _viewer_sighting_info(s)
	if bool(info["held"]) and float(info["lag"]) >= 1.0:
		return Vector2(info["pos"])
	return Vector2(s["pos"])


# Whether the ships you are looking through (the selected ship or linked group, else the flagship) know it.
func _viewer_holds(e: Dictionary) -> bool:
	return bool(_viewer_sighting_info(e)["held"])


# Nearest living enemy this ship holds a track on, or {}.
func _nearest_held(s: Dictionary) -> Dictionary:
	var best := {}
	var best_d := INF
	for e in _enemies_of(s):
		if not bool(e["alive"]) or not _ship_holds(s, e):
			continue
		var d: float = Vector2(s["pos"]).distance_to(Vector2(e["pos"]))
		if d < best_d:
			best_d = d
			best = e
	return best


func _held_any(s: Dictionary) -> bool:
	return not _nearest_held(s).is_empty()


# A blind salvo aims at a point in space, not at a ship. It stands in for the target so the
# launch and flight code can treat it like one; it never takes damage (see _step_missiles).
func _blind_point(pos: Vector2) -> Dictionary:
	var point := {"id": "aim-%d" % next_aim_point_id, "name": "the aim point", "pos": pos, "vel": Vector2.ZERO,
		"alive": true, "blind_point": true, "side": "none", "data": {}}
	next_aim_point_id += 1
	return point


func _is_blind_point(t: Dictionary) -> bool:
	return bool(t.get("blind_point", false))


# A blind salvo in flight: its own seekers (much shorter-ranged than a ship's sensors) look for an
# enemy ship within BLIND_SEEKER_RANGE, passively while it coasts. Returns the ship it locks on to, or {}.
# A coasting salvo that finds one lights its drive at once (if it has any left) and homes.
func _blind_seek(m: Dictionary) -> Dictionary:
	if bool(m.get("lost", false)) or bool(m.get("drive_exhausted", false)):
		return {}
	var shooter: Dictionary = m["shooter"]
	var best := {}
	var best_d := BLIND_SEEKER_RANGE
	for e in _enemies_of(shooter):
		if not bool(e["alive"]):
			continue
		var d := Vector2(m["pos"]).distance_to(Vector2(e["pos"]))
		if d <= best_d:
			best_d = d
			best = e
	if best.is_empty():
		return {}
	m["target"] = best
	m["mql"] = int(m["mql"]) + BLIND_ACQUIRE_MQL
	m["blind_acquired"] = true
	m.erase("blind_loiter_until")
	var lit := ""
	if not bool(m.get("powered", true)):
		m["powered"] = true
		m["activation_time"] = game_time
		lit = " and lights its drive"
	_record_event("missile_blind_acquire", {"salvo_id": int(m["id"]), "target_id": str(best["id"]), "distance": best_d})
	if not _is_hostile_salvo(m):
		_log("[color=#ffb070]Blind salvo #%d (%d missiles): its seekers find %s, %d hexes away%s (MQL %d, +%d for finding it alone).[/color]" % [int(m["id"]), int(m["n"]), _shown_name(best), int(round(best_d)), lit, int(m["mql"]), BLIND_ACQUIRE_MQL])
	return best


# Build 82: a blind salvo at its aim point with nothing found cuts its drive (keeping what is left)
# and waits there, seekers on.
func _blind_loiter(m: Dictionary) -> void:
	m["powered"] = false
	m["vel"] = Vector2(m.get("drift_velocity", Vector2.ZERO))
	m["blind_loiter_until"] = game_time + BLIND_LOITER_S
	m["activation_time"] = game_time + BLIND_LOITER_S + 1.0   # don't relight on its own
	if not _is_hostile_salvo(m):
		_log("[color=gray]Blind salvo #%d reaches its aim point with nothing in sight; it cuts its drive and waits %d s, seekers on.[/color]" % [int(m["id"]), int(BLIND_LOITER_S)])


# A blind salvo that reached its aim point (or ran out of drive) without finding anything.
func _blind_lost(m: Dictionary) -> void:
	m["lost"] = true
	m["lost_at"] = game_time
	if bool(m.get("powered", true)):
		m["powered"] = false
		m["drive_exhausted"] = true
		m["powered_seconds_remaining"] = 0.0
	_record_event("missile_lost", {"salvo_id": int(m["id"]), "old_target_id": ""})
	if not _is_hostile_salvo(m):
		_log("[color=gray]Blind salvo #%d reaches its aim point and its seekers find nothing; it cuts its drive and drifts on.[/color]" % int(m["id"]))


func _step(dt: float) -> void:
	cycle_t += dt
	game_time += dt
	# Build 141: Refresh 2D spatial hash grids once at the start of each tick so contacts, beams, AI, and missiles all share them.
	spatial_grid_friendly.rebuild_from_ships(friendlies)
	spatial_grid_hostile.rebuild_from_ships(hostiles)
	_step_probes(dt)
	_step_probe_killers(dt)
	_drift_hulks(dt)
	boarding_ops._step_boarding_craft(dt)
	boarding_ops._step_boarding_fights()
	_step_minefields(dt)
	_step_pings()
	strike_ops._step_demand()
	strike_ops._step_strike_notices()
	strike_ops._step_fleet_strike_orders()
	withdraw_ops._step_orders()
	_sample_target_history(dt)
	contact_update_accum += dt
	if contact_update_accum >= CONTACT_UPDATE_INTERVAL:
		var contact_dt := contact_update_accum
		contact_update_accum = 0.0
		_update_contacts(contact_dt)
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
		var beam_target := _nearest_enemy(shooter)
		if not beam_target.is_empty() and Vector2(shooter["pos"]).distance_to(Vector2(beam_target["pos"])) <= float(_beam_reach(shooter)) + 0.5:
			_try_fire_beams(shooter, beam_target)
	trail_timer += dt
	if trail_timer >= TRAIL_STEP:
		trail_timer = 0.0
		for s in fleet:
			if bool(s["alive"]):
				_add_trail(str(s["id"]), s["pos"])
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
	for s in fleet:
		# Book damage kills through Structural Integrity (C6.421); the simple model still uses hull.
		var lost: bool = bool(s.get("destroyed", false)) or (int(s["hull"]) <= 0 and not bool(s.get("book_damage", false)))
		if s["alive"] and lost:
			s["alive"] = false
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
			# Build 70/71: the wreck may blow up and damage everything within the green ring. A ship
			# killed by a blast doesn't explode itself (no chain reactions).
			var did_explode := ShipExplosionType.explodes_on_death(bool(s.get("blast_victim", false)), damage_rng) or bool(s.get("reactor_breach", false))
			if did_explode:
				_ship_explodes(s)
			_spawn_escape_pods_and_debris(s, did_explode)
		elif _is_hulk(s) and lost:
			# Build 77: missiles still in flight when she struck have finished the hulk off.
			s["struck"] = false
			s["captured"] = false
			s.erase("boarding")
			_record_event("ship_destroyed", {"ship_id": str(s["id"]), "name": str(s["name"]), "battle_end_pending": battle_end_pending, "hulk": true})
			_log("[color=red]The struck hulk of %s breaks up under fire that was already on its way.[/color]" % _shown_name(s))
	if not pending_blasts.is_empty():
		var blasts := pending_blasts
		pending_blasts = []
		for b in blasts:
			_resolve_blast(b)
	if cycle_t >= CYCLE_SECONDS:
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
	if not bool(shooter["alive"]) or wait_target.is_empty():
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
	if not trails.has(who):
		trails[who] = []
	var t: Array = trails[who]
	t.append(pos)
	if t.size() > TRAIL_MAX:
		t.remove_at(0)


# Build 75: missile drive trails. A powered salvo keeps its last MISSILE_TRAIL_MAX positions; once
# its drive is off (ballistic, spent or lost) the trail loses a point each sample until it is gone.
func _sample_missile_trails(dt: float) -> void:
	missile_trail_timer += dt
	if missile_trail_timer < MISSILE_TRAIL_STEP:
		return
	missile_trail_timer = 0.0
	for m in missiles:
		if m["dead"]:
			continue
		var history: Array = m.get("trail", [])
		var driving := bool(m.get("powered", true)) and not bool(m.get("drive_exhausted", false)) and not bool(m.get("lost", false))
		if driving:
			history.append(Vector2(m["pos"]))
			if history.size() > MISSILE_TRAIL_MAX:
				history.remove_at(0)
		elif not history.is_empty():
			history.remove_at(0)
		m["trail"] = history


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
				_log("%s holds order #%d until its tubes bear on %s (fires by T+%.0f regardless)." % [hold_ship["name"], int(q.get("order_id", 0)), _shown_name(_order_target(q)), CYCLE_SECONDS])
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
				_launch_cm(cm_shooter, salvo, int(q["n"]))


func _remaining_impeller_fraction(s: Dictionary) -> float:
	var movement: Dictionary = s["data"].get("movement", {})
	var fwd_boxes := maxi(1, int(movement.get("forward_impeller", {}).get("boxes", 1)))
	var aft_boxes := maxi(1, int(movement.get("aft_impeller", {}).get("boxes", 1)))
	var damage_state = DamageResolverType.ensure_state(s)
	var fwd_left := maxi(0, fwd_boxes - int(damage_state.forward_impeller_hits()))
	var aft_left := maxi(0, aft_boxes - int(damage_state.aft_impeller_hits()))
	return minf(float(fwd_left) / float(fwd_boxes), float(aft_left) / float(aft_boxes))


# ---------- damage control (C7.1) ----------

const DC_HULL_PER_PARTY := 40     # HOUSE: one damage control party per 40 hull boxes (min 2) until the data has wrench counts
const DC_JURY_RIG_CYCLES := 10    # C7.13: jury-rigged repairs fail 10 turns later
const ENG_REPAIR_BONUS := {"POOR": -1, "AVG": 0, "VETERAN": 1, "ELITE": 2}  # HOUSE: engineer adds to the repair check
# Codes combat damage control cannot fix (C7.15). Their boxes wait for a drydock.
const DC_EXCLUDED := ["hull", "SI", "hyp", "sail", "mag", "dcy"]


func _dc_parties(s: Dictionary) -> int:
	if s["data"].has("damage_control_parties"):
		return int(s["data"]["damage_control_parties"])
	return maxi(2, floori(float(s["data"].get("hull_boxes", 80)) / float(DC_HULL_PER_PARTY)))


func _track_total(s: Dictionary, key: String) -> int:
	var total := 0
	for mname in s["data"].get("mounts", {}).keys():
		total += (s["data"]["mounts"][mname].get(key, []) as Array).size()
	return total


# Boxes a system has in all, or -1 when the data doesn't say (then it is never counted as destroyed).
func _system_capacity(s: Dictionary, code: String) -> int:
	var data: Dictionary = s["data"]
	var movement: Dictionary = data.get("movement", {})
	var internals: Dictionary = data.get("internals", {})
	match code:
		"brg": return (internals.get("bridge", []) as Array).size()
		"fwd": return int(movement.get("forward_impeller", {}).get("boxes", -1))
		"aft": return int(movement.get("aft_impeller", {}).get("boxes", -1))
		"piv": return (movement.get("pivot", {}).get("track", []) as Array).size()
		"rol": return (movement.get("roll", {}).get("track", []) as Array).size()
		"ECM": return (data.get("defenses_ship", {}).get("ecm_track", []) as Array).size()
		"CM": return _track_total(s, "cm_track")
		"PD": return _track_total(s, "pd_track")
		"fcon": return _track_total(s, "fire_control_track")
		"com": return int(internals.get("communications", -1))
		"lif": return int(internals.get("life_support", -1))
	return -1


# Boxes lost for a code, counting double impeller hits ("2fwd") as two.
func _code_hits(s: Dictionary, code: String) -> int:
	var dstate = DamageResolverType.ensure_state(s)
	var hits := int(dstate.hit_count(code))
	if code == "fwd" or code == "aft":
		hits += 2 * int(dstate.hit_count("2" + code))
	return hits


# Every damaged box that damage control could work on, best first. Each entry:
# {key, label, priority, destroyed}. Destroyed = the whole track is gone: drydock only.
func _repair_candidates(s: Dictionary) -> Array:
	var out: Array = []
	var failed: Dictionary = s.get("dc_failed", {})
	var dstate = DamageResolverType.ensure_state(s)
	# Launch tubes, by mount. A mount with every tube gone is destroyed.
	var by_mount := {}
	for launcher in s.get("launcher_boxes", []):
		var mount := _mount_for_tube(s, str(launcher["id"]))
		if not by_mount.has(mount):
			by_mount[mount] = {"lost": [], "total": 0}
		by_mount[mount]["total"] = int(by_mount[mount]["total"]) + 1
		if bool(launcher.get("destroyed", false)):
			(by_mount[mount]["lost"] as Array).append(str(launcher["id"]))
	var threat := _nearest_enemy(s)
	var facing_mount := DamageResolverType.facing_mount(s, Vector2(threat["pos"])) if not threat.is_empty() else ""
	for mount in by_mount.keys():
		var lost: Array = by_mount[mount]["lost"]
		var whole := lost.size() >= int(by_mount[mount]["total"])
		for tube_id in lost:
			out.append({"key": "tube:" + str(tube_id), "label": "launcher %s (%s)" % [tube_id, str(mount).replace("_", " ")],
				"priority": 2 if mount == facing_mount else 3, "destroyed": whole})
	# Beams, by mount and kind.
	var beam_lost: Dictionary = s.get("beam_lost", {})
	for mount in beam_lost.keys():
		for kind in (beam_lost[mount] as Dictionary).keys():
			var n := int(beam_lost[mount][kind])
			var whole := DamageResolverType.beams_left(s, str(mount), str(kind)) <= 0
			for i in range(n):
				out.append({"key": "beam:%s:%s:%d" % [mount, kind, i], "label": "%s (%s)" % [str(kind), str(mount).replace("_", " ")], "priority": 7, "destroyed": whole})
	# Sidewall boxes.
	for side in ["port", "starboard"]:
		var gone := int(s.get("sidewall_lost", {}).get(side, 0))
		var whole := gone >= DamageResolverType.sidewall_track(s, side).size()
		for i in range(gone):
			out.append({"key": "sdwl:%s:%d" % [side, i], "label": "%s sidewall generator" % side, "priority": 8, "destroyed": whole})
	# Everything else that is counted by hit code.
	var priority := {"fwd": 1, "aft": 1, "brg": 1, "ECM": 4, "CM": 4, "PD": 4, "fcon": 5, "CIC": 5, "piv": 6, "rol": 6}
	var names := {"fwd": "forward impeller", "aft": "aft impeller", "brg": "bridge", "ECM": "ECM", "CM": "countermissile", "PD": "point defense",
		"fcon": "fire control", "CIC": "CIC", "piv": "pivot thrusters", "rol": "roll thrusters", "com": "communications", "lif": "life support"}
	for code in dstate.hits_by_code.keys():
		var c := str(code)
		if c in DC_EXCLUDED or c in ["M", "MB", "L", "G", "sdwl", "2fwd", "2aft", "fwd", "aft"] or c in ShipDamageState.WEAPON_CODES:
			continue
		var n := _code_hits(s, c)
		var cap := _system_capacity(s, c)
		for i in range(n):
			out.append({"key": "code:%s:%d" % [c, i], "label": str(names.get(c, c)), "priority": int(priority.get(c, 9)), "destroyed": cap > 0 and n >= cap})
	for c in ["fwd", "aft"]:
		var n := _code_hits(s, c)
		var cap := _system_capacity(s, c)
		for i in range(n):
			out.append({"key": "code:%s:%d" % [c, i], "label": str(names[c]), "priority": 1, "destroyed": cap > 0 and n >= cap})
	# Boxes that already failed a repair this battle can't be tried again (C7.121).
	var kept: Array = []
	var failed_used := {}
	for item in out:
		var group := _repair_group(str(item["key"]))
		var used := int(failed_used.get(group, 0))
		if used < int(failed.get(group, 0)):
			failed_used[group] = used + 1
			continue
		kept.append(item)
	kept.sort_custom(func(a, b) -> bool: return int(a["priority"]) < int(b["priority"]))
	return kept


# Repair keys without their box index, so failures count against the system rather than one box.
func _repair_group(key: String) -> String:
	var parts := key.split(":")
	if parts[0] == "tube":
		return key
	return ":".join(parts.slice(0, parts.size() - 1))


# Undo one box of damage. Returns true if something was repaired.
func _apply_repair(s: Dictionary, key: String) -> bool:
	var parts := key.split(":")
	var dstate = DamageResolverType.ensure_state(s)
	match parts[0]:
		"tube":
			for launcher in s.get("launcher_boxes", []):
				if str(launcher["id"]) == parts[1] and bool(launcher.get("destroyed", false)):
					launcher["destroyed"] = false
					launcher["ready_at"] = game_time
					s["launchers_lost"] = maxi(0, int(s.get("launchers_lost", 0)) - 1)
					return true
		"beam":
			var per_mount: Dictionary = s.get("beam_lost", {}).get(parts[1], {})
			if int(per_mount.get(parts[2], 0)) > 0:
				per_mount[parts[2]] = int(per_mount[parts[2]]) - 1
				return true
		"sdwl":
			var lost: Dictionary = s.get("sidewall_lost", {})
			if int(lost.get(parts[1], 0)) > 0:
				lost[parts[1]] = int(lost[parts[1]]) - 1
				return true
		"code":
			var code := parts[1]
			if (code == "fwd" or code == "aft") and int(dstate.hit_count(code)) <= 0 and int(dstate.hit_count("2" + code)) > 0:
				dstate.hits_by_code["2" + code] = int(dstate.hit_count("2" + code)) - 1
				dstate.hits_by_code[code] = 1
				return true
			if int(dstate.hit_count(code)) > 0:
				dstate.hits_by_code[code] = int(dstate.hit_count(code)) - 1
				if int(dstate.hits_by_code[code]) <= 0:
					dstate.hits_by_code.erase(code)
				if code == "PD" and s.has("pd_lost"):
					var pd_map: Dictionary = s["pd_lost"]
					for pm in pd_map.keys():
						if int(pd_map[pm]) > 0:
							pd_map[pm] = int(pd_map[pm]) - 1
							break
				return true
	return false


# Put a jury rig's damage back when it fails (C7.13).
func _undo_repair(s: Dictionary, key: String) -> void:
	var parts := key.split(":")
	var dstate = DamageResolverType.ensure_state(s)
	match parts[0]:
		"tube":
			for launcher in s.get("launcher_boxes", []):
				if str(launcher["id"]) == parts[1]:
					launcher["destroyed"] = true
					s["launchers_lost"] = int(s.get("launchers_lost", 0)) + 1
		"beam":
			DamageResolverType.destroy_beam(s, parts[1], parts[2])
		"sdwl":
			if not s.has("sidewall_lost"):
				s["sidewall_lost"] = {}
			s["sidewall_lost"][parts[1]] = int(s["sidewall_lost"].get(parts[1], 0)) + 1
		"code":
			dstate.hits_by_code[parts[1]] = int(dstate.hit_count(parts[1])) + 1
			if parts[1] == "PD":
				DamageResolverType._lose_pd(s, "")


# End of each cycle (C7.12): each damage control party gets one box. Spare parties double up on the
# most important boxes (C7.122). Each try is a crew check with the engineer's bonus; a box that fails
# can't be tried again this battle (C7.121). Repairs are jury rigs that fail 10 cycles later (C7.13).
func _damage_control(s: Dictionary) -> void:
	if not bool(s["alive"]):
		return
	# Jury rigs coming due fail first.
	var rigs: Array = s.get("jury_rigs", [])
	var keep_rigs: Array = []
	for rig in rigs:
		if turn >= int(rig["fails_on"]):
			_undo_repair(s, str(rig["key"]))
			_log("%s: the jury-rigged %s fails again." % [_shown_name(s), str(rig["label"])])
		else:
			keep_rigs.append(rig)
	s["jury_rigs"] = keep_rigs
	var candidates := _repair_candidates(s)
	var fixable: Array = []
	var drydock := PackedStringArray()
	for item in candidates:
		if bool(item["destroyed"]):
			if not drydock.has(str(item["label"])):
				drydock.append(str(item["label"]))
		else:
			fixable.append(item)
	if not drydock.is_empty() and not bool(s.get("dc_drydock_logged_%s" % ",".join(drydock), false)):
		s["dc_drydock_logged_%s" % ",".join(drydock)] = true
		_log("%s: destroyed, needs a drydock: %s." % [_shown_name(s), ", ".join(drydock)])
	if fixable.is_empty():
		return
	if bool(s.get("eng_priority_drive", false)):
		var imp_first: Array = []
		var other_items: Array = []
		for item in fixable:
			if EngineeringOpsType.is_impeller_repair(str(item["key"])):
				imp_first.append(item)
			else:
				other_items.append(item)
		fixable = imp_first
		fixable.append_array(other_items)
	var parties := _dc_parties(s)
	var assignments: Array = []
	for item in fixable:
		if assignments.size() >= parties:
			break
		assignments.append({"item": item, "tries": 1})
	var spare := parties - assignments.size()
	for a in assignments:
		if spare <= 0:
			break
		a["tries"] = 2
		spare -= 1
	var adm_dc := 1 if float(_active_admiral_for(s).get("dc_bonus", 1.0)) > 1.05 else 0
	var need := _crew_number(s) + int(ENG_REPAIR_BONUS.get(_grade(s, "ENG"), 0)) + _trait_repair_mod(s) + OfficerTraitsType.eng_dc_mod(s) + adm_dc
	var lines := PackedStringArray()
	for a in assignments:
		var item: Dictionary = a["item"]
		var success := false
		var rolls := PackedStringArray()
		var item_need := need + EngineeringOpsType.impeller_dc_mod(s, str(item["key"]))
		for i in range(int(a["tries"])):
			var roll := randi_range(1, 10)
			rolls.append(str(roll))
			if roll <= item_need:
				success = true
				break
		if success and _apply_repair(s, str(item["key"])):
			var rigs_now: Array = s.get("jury_rigs", [])
			rigs_now.append({"key": str(item["key"]), "label": str(item["label"]), "fails_on": turn + DC_JURY_RIG_CYCLES})
			s["jury_rigs"] = rigs_now
			lines.append("%s repaired (rolled %s)" % [item["label"], ", ".join(rolls)])
			_xp(s, "ENG", 2)
		else:
			var failed: Dictionary = s.get("dc_failed", {})
			var group := _repair_group(str(item["key"]))
			failed[group] = int(failed.get(group, 0)) + 1
			s["dc_failed"] = failed
			lines.append("%s failed (rolled %s), can't be fixed this battle" % [item["label"], ", ".join(rolls)])
		_record_event("damage_control", {"ship_id": str(s["id"]), "system": str(item["label"]), "repaired": success, "need": need})
	_log("%s damage control (%d parties, %s engineer, needs %d or less): %s." % [
		s["name"], parties, GRADE_NAMES.get(_grade(s, "ENG"), "Average"), need, "; ".join(lines)])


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
	if randi_range(1, 100) > chance:
		return ""
	var counts: Dictionary = s.get("fumbles", {})
	counts[role] = int(counts.get(role, 0)) + 1
	s["fumbles"] = counts
	var who := "%s's %s (%s)" % [s["name"], ROLE_TITLES.get(role, role), GRADE_NAMES.get(_grade(s, role), "Average")]
	if _is_hostile(s):
		# You only see the effect, and only while your sensors hold the ship; never its officers or grades.
		var slipped := "delay:%.0f" % float(randi_range(1, 3)) if randi_range(1, 100) <= FUMBLE_DELAY_SHARE else "fail"
		if contact_manager.is_currently_detected("friendly", str(s["id"])):
			_log("[color=#80ff99]%s fumbles %s%s.[/color]" % [_shown_name(s), ENEMY_FUMBLE_TEXT.get(role, "an order"), "" if slipped == "fail" else ", late"])
		_record_event("crew_fumble", {"ship_id": str(s["id"]), "role": role, "outcome": slipped, "count": int(counts[role])})
		return slipped
	var outcome := "fail"
	var text := ""
	if randi_range(1, 100) <= FUMBLE_DELAY_SHARE:
		var delay := float(randi_range(1, 3))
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


# ---------- deployment: choose the ships and the starting distance ----------

const DEPLOY_SIDES := [["friendly", "Friendly"], ["hostile", "Enemy"]]
const DEPLOY_RANGE_MIN := 20.0
const DEPLOY_RANGE_MAX := 400.0


# Every ship file the game can deploy: *_pilot.json anywhere under res://data. Placeholder files
# (incomplete data) are left out. Each entry: {path, name, navy, type, points, launchers}.
func _load_ship_catalog() -> void:
	ship_catalog = []
	var paths: Array = []
	_collect_pilot_files("res://data", paths)
	for path in paths:
		var data := _load_json(str(path))
		if data.is_empty() or not data.has("mounts"):
			continue
		var launchers := 0
		for mname in data["mounts"].keys():
			var m: Dictionary = data["mounts"][mname]
			launchers += int(m.get("missile_launchers", m.get("missile_box_launchers", 0)))
		ship_catalog.append({
			"path": str(path),
			"name": str(data.get("name", str(path).get_file())),
			"navy": str(data.get("navy", str(path).get_base_dir().get_file().to_upper())),
			"type": str(data.get("type", "")),
			"points": int(data.get("point_value", 0)),
			"launchers": launchers,
			"hull": int(data.get("hull_boxes", 0)),
			"pod_layer": bool(data.get("pod_layer", false)),
			"pods_max": int(data.get("pods_max", 0)),
			"pod_roll_rate": int(data.get("pod_roll_rate", 0)),
			"q_ship": bool(data.get("q_ship", false)),
			"detailed": _detailed_damage(data, str(path)),
		})
	ship_catalog.sort_custom(func(a, b) -> bool:
		if str(a["navy"]) != str(b["navy"]):
			return str(a["navy"]) < str(b["navy"])
		return str(a["name"]) < str(b["name"])
	)


# True when a class will use the book damage model (penetration, sidewalls, SI): its hit location
# table has the full-width rows the depth paths need, it has a scale, and it has a sidewall track.
func _detailed_damage(data: Dictionary, path: String) -> bool:
	var probe := {"id": path.get_file().replace("_pilot.json", ""), "data": data}
	probe["hit_grid"] = _load_hit_grid_object(data)
	return DamageResolverType.uses_book_model(probe)


func _collect_pilot_files(dir: String, out: Array) -> void:
	var da := DirAccess.open(dir)
	if da == null:
		return
	da.list_dir_begin()
	var entry := da.get_next()
	while entry != "":
		if not entry.begins_with("."):
			var full := dir.path_join(entry)
			if da.current_is_dir():
				_collect_pilot_files(full, out)
			elif entry.ends_with("_pilot.json"):
				out.append(full)
		entry = da.get_next()
	da.list_dir_end()


# The same class can be deployed several times (or on both sides). Each ship needs its own id and
# name, because orders, contacts and missiles are matched by them.
func _make_names_unique() -> void:
	var used_ids := {}
	var used_names := {}
	for s in fleet:
		var base_id := str(s["id"])
		var base_name := str(s["name"])
		# Damage tables look ships up by class, so keep the class even when the id gets a suffix.
		if not (s["data"] as Dictionary).has("class_id"):
			s["data"]["class_id"] = base_id
		var n := 1
		while used_ids.has(str(s["id"])) or used_names.has(str(s["name"])):
			n += 1
			s["id"] = "%s_%d" % [base_id, n]
			s["name"] = "%s %s" % [base_name, _roman(n)]
		used_ids[str(s["id"])] = true
		used_names[str(s["name"])] = true


func _roman(n: int) -> String:
	var numerals := [[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]
	var out := ""
	var left := n
	for pair in numerals:
		while left >= int(pair[0]):
			out += str(pair[1])
			left -= int(pair[0])
	return out


func _remember_deploy() -> void:
	if campaign == null:
		return
	campaign.data["deploy"] = deploy.duplicate(true)
	campaign.save()


# Reads the saved choice. Saves from before Build 46 used one slot per ship ("player", "apollo",
# "ai"); those become a two-ship friendly side and a one-ship enemy side.
func _restore_deploy() -> void:
	if campaign == null or not campaign.data.has("deploy"):
		return
	var saved: Dictionary = campaign.data["deploy"]
	var sides := {"friendly": [], "hostile": []}
	if saved.has("friendly") or saved.has("hostile"):
		for side in sides.keys():
			for path in saved.get(side, []):
				sides[side].append(str(path))
	else:
		for slot in ["player", "apollo"]:
			if saved.has(slot):
				sides["friendly"].append(str(saved[slot]))
		if saved.has("ai"):
			sides["hostile"].append(str(saved["ai"]))
	for side in sides.keys():
		var kept: Array = []
		for p_item in (sides[side] as Array):
			var ps := str(p_item)
			if _is_safe_data_path(ps, "_pilot.json") and FileAccess.file_exists(ps):
				kept.append(ps)
		if not kept.is_empty():
			deploy[side] = kept.slice(0, MAX_SHIPS_PER_SIDE)
	deploy["range"] = clampf(float(saved.get("range", DEFAULT_START_RANGE)), DEPLOY_RANGE_MIN, DEPLOY_RANGE_MAX)
	deploy["formation"] = str(saved.get("formation", "none"))
	deploy["formation_spacing"] = clampf(float(saved.get("formation_spacing", FORMATION_DEFAULT_SPACING)), 2.0, 40.0)
	var saved_stakes := str(saved.get("stakes", "ordinary"))
	deploy["stakes"] = saved_stakes if saved_stakes in ["ordinary", "must_hold"] else "ordinary"


func _catalog_index(path_or_id: String) -> int:
	if ship_catalog.is_empty():
		_load_ship_catalog()
	var q := path_or_id.strip_edges().to_lower()
	for i in range(ship_catalog.size()):
		var entry: Dictionary = ship_catalog[i]
		var p := str(entry["path"])
		if p == path_or_id or p.to_lower() == q:
			return i
		var stem := p.get_file().trim_suffix("_pilot.json").to_lower()
		if stem == q or str(entry.get("name", "")).to_lower() == q:
			return i
	return -1


func _resolve_ship_path(path_or_id: String) -> String:
	if path_or_id.begins_with("custom:"):
		return path_or_id
	if strategic_state != null and strategic_state.custom_designs.has(path_or_id):
		return "custom:" + path_or_id
	var idx := _catalog_index(path_or_id)
	if idx >= 0 and idx < ship_catalog.size():
		return str(ship_catalog[idx]["path"])
	if ShipDesignerType.BOOK_CLASS_PILOT_PATHS.has(path_or_id):
		return str(ShipDesignerType.BOOK_CLASS_PILOT_PATHS[path_or_id])
	return path_or_id


func _on_deploy_pressed() -> void:
	if deploy_popup == null:
		_build_deploy_popup()
	for side in deploy_options.keys():
		var chosen: Array = deploy.get(side, [])
		var options: Array = deploy_options[side]
		for i in range(options.size()):
			var option: OptionButton = options[i]
			# Item 0 is "none"; catalog entry k is item k + 1.
			option.select(_catalog_index(str(chosen[i])) + 1 if i < chosen.size() else 0)
	deploy_range_spin.set_value_no_signal(float(deploy.get("range", DEFAULT_START_RANGE)))
	var saved_form := str(deploy.get("formation", "none"))
	for i in range(FORMATION_TYPES.size()):
		if str(FORMATION_TYPES[i][0]) == saved_form:
			deploy_formation_option.select(i)
	deploy_formation_spacing.set_value_no_signal(float(deploy.get("formation_spacing", FORMATION_DEFAULT_SPACING)))
	if deploy_stakes_option != null:
		deploy_stakes_option.select(1 if str(deploy.get("stakes", "ordinary")) == "must_hold" else 0)
	_refresh_scenario_picker()
	_refresh_deploy_info()
	deploy_popup.popup_centered()


func _build_deploy_popup() -> void:
	if ship_catalog.is_empty():
		_load_ship_catalog()
	deploy_popup = PopupPanel.new()
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(1040, 0)
	box.add_theme_constant_override("separation", 10)
	deploy_popup.add_child(box)
	var title := Label.new()
	title.text = "DEPLOYMENT"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	box.add_child(title)
	# Build 100: Scenario pick list + Scenario Editor button right at the top of pre-battle deployment.
	var scen_row := HBoxContainer.new()
	scen_row.add_theme_constant_override("separation", 8)
	var scen_lbl := Label.new()
	scen_lbl.text = "Scenario:"
	scen_lbl.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
	scen_row.add_child(scen_lbl)
	deploy_scenario_option = OptionButton.new()
	deploy_scenario_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deploy_scenario_option.item_selected.connect(_on_deploy_scenario_selected)
	scen_row.add_child(deploy_scenario_option)
	var edit_scen_btn := Button.new()
	edit_scen_btn.text = "Scenario Editor..."
	edit_scen_btn.tooltip_text = "Open the visual Scenario Editor to draw custom deployment zones, place terrain/traders/minefields, set objectives, and save new scenarios."
	edit_scen_btn.pressed.connect(func() -> void:
		if scenario_editor != null:
			scenario_editor.open(selected_scenario)
	)
	scen_row.add_child(edit_scen_btn)
	deploy_scenario_del_btn = Button.new()
	deploy_scenario_del_btn.text = "Delete"
	deploy_scenario_del_btn.tooltip_text = "Delete the selected custom scenario (built-in scenarios cannot be deleted)."
	deploy_scenario_del_btn.add_theme_color_override("font_color", Color(1.0, 0.5, 0.45))
	deploy_scenario_del_btn.pressed.connect(func() -> void:
		if selected_scenario.is_empty() or bool(selected_scenario.get("builtin", false)):
			return
		if ScenarioDataType.delete_user_scenario(str(selected_scenario.get("id", ""))):
			_log("[color=orange]Deleted custom scenario: %s.[/color]" % str(selected_scenario.get("name", "")))
			selected_scenario = {}
			_refresh_scenario_picker()
	)
	scen_row.add_child(deploy_scenario_del_btn)
	box.add_child(scen_row)
	deploy_scenario_desc = Label.new()
	deploy_scenario_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	deploy_scenario_desc.add_theme_color_override("font_color", Color(0.74, 0.82, 0.90))
	box.add_child(deploy_scenario_desc)
	deploy_override_fleets_check = CheckBox.new()
	deploy_override_fleets_check.text = "Override scenario fleets (let me customize ships for both sides)"
	deploy_override_fleets_check.tooltip_text = "Unchecked: uses the scenario's pre-defined curated fleets. Check this box to freely swap or add ships on either side."
	deploy_override_fleets_check.toggled.connect(func(_on: bool) -> void: _apply_scenario_fleet_lock())
	box.add_child(deploy_override_fleets_check)
	deploy_side_tools = {}
	_refresh_scenario_picker()
	# One column per side, each a scrolling list of slots, so a dozen ships a side still fits.
	var sides_row := HBoxContainer.new()
	sides_row.add_theme_constant_override("separation", 18)
	box.add_child(sides_row)
	deploy_options = {}
	for side_entry in DEPLOY_SIDES:
		var side := str(side_entry[0])
		var side_color := Color(1.0, 0.5, 0.4) if side == "hostile" else Color(0.45, 0.85, 1.0)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 4)
		sides_row.add_child(column)
		var heading := Label.new()
		heading.text = "%s (up to %d)" % [str(side_entry[1]).to_upper(), MAX_SHIPS_PER_SIDE]
		heading.add_theme_color_override("font_color", side_color)
		column.add_child(heading)
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(500, DEPLOY_LIST_HEIGHT)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		column.add_child(scroll)
		var list := GridContainer.new()
		list.columns = 2
		list.add_theme_constant_override("h_separation", 8)
		list.add_theme_constant_override("v_separation", 4)
		scroll.add_child(list)
		var options: Array = []
		for i in range(MAX_SHIPS_PER_SIDE):
			var label := Label.new()
			label.text = "%d%s" % [i + 1, " flag" if side == "friendly" and i == 0 else ""]
			label.custom_minimum_size = Vector2(34, 0)
			label.add_theme_color_override("font_color", side_color)
			list.add_child(label)
			var option := OptionButton.new()
			option.custom_minimum_size = Vector2(440, 0)
			option.fit_to_longest_item = false
			option.clip_text = true
			option.add_item("— none —")
			for ship_entry in ship_catalog:
				var pod_tag: String = "  %dpod" % int(ship_entry.get("pods_max", 0)) if bool(ship_entry.get("pod_layer", false)) else ""
				option.add_item("%s  %s %s  %dt%s %dh %dp  %s" % [ship_entry["navy"], ship_entry["name"], ship_entry["type"], int(ship_entry["launchers"]), pod_tag, int(ship_entry["hull"]), int(ship_entry["points"]), "detailed" if bool(ship_entry["detailed"]) else "simple"])
			option.tooltip_text = "Navy, class, type, missile tubes (t), hull boxes (h), points (p), damage model."
			option.item_selected.connect(func(_index: int) -> void: _refresh_deploy_info())
			list.add_child(option)
			options.append(option)
		deploy_options[side] = options
		# Quick fill: copy slot 1 into every empty slot, or clear the side.
		var tools := HBoxContainer.new()
		tools.add_theme_constant_override("separation", 6)
		var fill12 := Button.new()
		fill12.text = "Fill 12"
		fill12.tooltip_text = "Copy slot 1 into the first 12 slots on this side."
		fill12.pressed.connect(func() -> void:
			var first: OptionButton = deploy_options[side][0]
			var opts: Array = deploy_options[side]
			for idx in range(mini(12, opts.size())):
				if (opts[idx] as OptionButton).selected == 0:
					(opts[idx] as OptionButton).select(first.selected)
			_refresh_deploy_info()
		)
		tools.add_child(fill12)
		var fill24 := Button.new()
		fill24.text = "Fill 24"
		fill24.tooltip_text = "Build 140: Copy slot 1 into the first 24 slots (Titanic Wall of Battle)."
		fill24.pressed.connect(func() -> void:
			var first: OptionButton = deploy_options[side][0]
			var opts: Array = deploy_options[side]
			for idx in range(mini(24, opts.size())):
				if (opts[idx] as OptionButton).selected == 0:
					(opts[idx] as OptionButton).select(first.selected)
			_refresh_deploy_info()
		)
		tools.add_child(fill24)
		var fill := Button.new()
		fill.text = "Fill All (%d)" % MAX_SHIPS_PER_SIDE
		fill.tooltip_text = "Put the ship in slot 1 into every empty slot on this side."
		fill.pressed.connect(func() -> void:
			var first: OptionButton = deploy_options[side][0]
			for o in deploy_options[side]:
				if (o as OptionButton).selected == 0:
					(o as OptionButton).select(first.selected)
			_refresh_deploy_info()
		)
		tools.add_child(fill)
		var clear := Button.new()
		clear.text = "Clear"
		clear.pressed.connect(func() -> void:
			for o in deploy_options[side]:
				(o as OptionButton).select(0)
			_refresh_deploy_info()
		)
		tools.add_child(clear)
		deploy_side_tools[side] = [fill12, fill24, fill, clear]
		column.add_child(tools)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	var range_label := Label.new()
	range_label.text = "Starting distance"
	grid.add_child(range_label)
	deploy_range_spin = SpinBox.new()
	deploy_range_spin.min_value = DEPLOY_RANGE_MIN
	deploy_range_spin.max_value = DEPLOY_RANGE_MAX
	deploy_range_spin.step = 10.0
	deploy_range_spin.suffix = " hexes"
	deploy_range_spin.tooltip_text = "Hexes between the two sides at the start. 200 is the old default; under 100 a ship at ease risks a surprise attack."
	deploy_range_spin.value_changed.connect(func(_v: float) -> void: _refresh_deploy_info())
	grid.add_child(deploy_range_spin)
	var form_label := Label.new()
	form_label.text = "Starting formation"
	grid.add_child(form_label)
	var form_row := HBoxContainer.new()
	form_row.add_theme_constant_override("separation", 8)
	deploy_formation_option = OptionButton.new()
	for entry in FORMATION_TYPES:
		deploy_formation_option.add_item(str(entry[1]))
	deploy_formation_option.tooltip_text = "Your ships start already in this formation round the flagship (needs 2+ friendly ships)."
	form_row.add_child(deploy_formation_option)
	deploy_formation_spacing = SpinBox.new()
	deploy_formation_spacing.min_value = 2.0
	deploy_formation_spacing.max_value = 40.0
	deploy_formation_spacing.step = 1.0
	deploy_formation_spacing.suffix = " hx apart"
	deploy_formation_spacing.value = FORMATION_DEFAULT_SPACING
	form_row.add_child(deploy_formation_spacing)
	grid.add_child(form_row)
	var stakes_label := Label.new()
	stakes_label.text = "Battle stakes"
	grid.add_child(stakes_label)
	deploy_stakes_option = OptionButton.new()
	deploy_stakes_option.add_item("Ordinary — officers value crew lives")
	deploy_stakes_option.add_item("Must hold — defend at all costs (striking is rare)")
	deploy_stakes_option.tooltip_text = "Ordinary: defeated officers strike to save their people (except Hard-liners & Glory-seekers).\nMust hold: homeworld or vital defense; striking is rare for everyone."
	grid.add_child(deploy_stakes_option)
	deploy_info = RichTextLabel.new()
	deploy_info.bbcode_enabled = true
	deploy_info.fit_content = true
	deploy_info.scroll_active = false
	deploy_info.custom_minimum_size = Vector2(1020, 0)
	box.add_child(deploy_info)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	var cancel := Button.new()
	cancel.text = "Keep current battle"
	cancel.pressed.connect(func() -> void: deploy_popup.hide())
	buttons.add_child(cancel)
	deploy_go_button = Button.new()
	deploy_go_button.text = "Deploy"
	deploy_go_button.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6))
	deploy_go_button.pressed.connect(_on_deploy_confirmed)
	buttons.add_child(deploy_go_button)
	box.add_child(buttons)
	add_child(deploy_popup)


# Catalog paths currently picked for one side, skipping "none" rows.
func _deploy_choice(side: String) -> Array:
	var out: Array = []
	for option in deploy_options.get(side, []):
		var index: int = (option as OptionButton).selected - 1
		if index >= 0 and index < ship_catalog.size():
			out.append(str(ship_catalog[index]["path"]))
	return out


func _deploy_points(paths: Array) -> int:
	var total := 0
	for path in paths:
		var index := _catalog_index(str(path))
		if index >= 0:
			total += int(ship_catalog[index]["points"])
	return total


func _refresh_deploy_info() -> void:
	if deploy_info == null or ship_catalog.is_empty():
		return
	var ours := _deploy_choice("friendly")
	var theirs := _deploy_choice("hostile")
	var friendly_points := _deploy_points(ours)
	var enemy_points := _deploy_points(theirs)
	var ratio := float(friendly_points) / maxf(1.0, float(enemy_points))
	var balance := "even"
	if ratio >= 1.5:
		balance = "[color=#80ff99]you are much stronger[/color]"
	elif ratio >= 1.15:
		balance = "[color=#80ff99]you have the edge[/color]"
	elif ratio <= 0.67:
		balance = "[color=#ff8070]the enemy is much stronger[/color]"
	elif ratio <= 0.87:
		balance = "[color=#ffaa55]the enemy has the edge[/color]"
	var crossing := float(deploy_range_spin.value) / MISSILE_SPEED
	var ready_to_go := not ours.is_empty() and not theirs.is_empty()
	deploy_go_button.disabled = not ready_to_go
	var warning := "" if ready_to_go else "[color=#ff8070]Pick at least one ship for each side.[/color]\n"
	deploy_info.text = "%s%d vs %d ships.   Points: friendly [b]%d[/b] vs enemy [b]%d[/b] (%s).   A missile crosses %d hexes in about %.0f s.\n[color=gray]Each friendly ship keeps its own officers, traits and drydock list in the campaign (a second ship of a class gets its own record). Deploying restarts the battle.[/color]" % [
		warning, ours.size(), theirs.size(), friendly_points, enemy_points, balance, int(deploy_range_spin.value), crossing]


# Starting formation chosen on the deployment screen: the friendly ships start already on station
# around the flagship (which stays at the start point), so nobody has to move to form up.
func _deploy_start_formation() -> void:
	var type := str(deploy.get("formation", "none"))
	var spacing := float(deploy.get("formation_spacing", FORMATION_DEFAULT_SPACING))
	if type == "none" or friendlies.size() < 2:
		return
	var flag := _flagship()
	var others: Array = friendlies.filter(func(s) -> bool: return str(s["id"]) != str(flag["id"]))
	var ordered: Array = [flag] + others
	var offsets := FormationPlannerType.slot_offsets(type, ordered.size(), spacing)
	var origin := Vector2(flag["pos"])
	for k in range(ordered.size()):
		ordered[k]["pos"] = origin + (offsets[k] as Vector2).rotated(float(flag["facing"]))
	_form_up(friendlies, type, spacing, true)
	for s in friendlies:
		s["formation_settled"] = true
	if formation_spacing_spin != null:
		formation_spacing_spin.set_value_no_signal(spacing)
	_log("[color=#9fd8ff]Starting formation: %s, %d hexes apart, led by %s.[/color]" % [_formation_name(type).to_lower(), int(spacing), flag["name"]])


func _refresh_scenario_picker() -> void:
	if deploy_scenario_option == null:
		return
	var keep_id := str(selected_scenario.get("id", ""))
	deploy_scenario_option.clear()
	deploy_scenario_option.add_item("Custom Skirmish (No Scenario — standard battle)")
	var all_sc := ScenarioDataType.load_all_scenarios()
	var pick_idx := 0
	for i in range(all_sc.size()):
		var sc: Dictionary = all_sc[i]
		var tag := "[Set-Piece] " if bool(sc.get("builtin", false)) else "[Custom] "
		deploy_scenario_option.add_item(tag + str(sc.get("name", "Scenario")))
		if str(sc.get("id", "")) == keep_id:
			pick_idx = i + 1
	deploy_scenario_option.select(pick_idx)
	_on_deploy_scenario_selected(pick_idx)


func _on_deploy_scenario_selected(idx: int) -> void:
	if idx <= 0:
		selected_scenario = {}
		if deploy_scenario_del_btn != null:
			deploy_scenario_del_btn.disabled = true
		if deploy_override_fleets_check != null:
			deploy_override_fleets_check.visible = false
		if deploy_scenario_desc != null:
			deploy_scenario_desc.text = "Standard open-space engagement with your chosen fleets and starting range."
		_apply_scenario_fleet_lock()
		return
	var all_sc := ScenarioDataType.load_all_scenarios()
	if idx - 1 < all_sc.size():
		selected_scenario = (all_sc[idx - 1] as Dictionary).duplicate(true)
		if deploy_scenario_del_btn != null:
			deploy_scenario_del_btn.disabled = bool(selected_scenario.get("builtin", false))
		if deploy_stakes_option != null:
			deploy_stakes_option.select(1 if str(selected_scenario.get("stakes", "ordinary")) == "must_hold" else 0)
		if deploy_scenario_desc != null:
			var prim: Dictionary = selected_scenario.get("primary_objective", {})
			deploy_scenario_desc.text = "%s  |  Primary: %s" % [str(selected_scenario.get("description", "")), str(prim.get("label", ScenarioDataType.objective_label(str(prim.get("kind", "defeat_enemies")))))]
		# Build 102: populate scenario's pre-defined fleets into slot pickers and default to locked (player can override).
		var has_preset := not (selected_scenario.get("friendly_fleet", []) as Array).is_empty() or not (selected_scenario.get("hostile_fleet", []) as Array).is_empty()
		if deploy_override_fleets_check != null:
			deploy_override_fleets_check.visible = has_preset
			deploy_override_fleets_check.set_pressed_no_signal(false)
		_populate_scenario_fleets_into_pickers()
		_apply_scenario_fleet_lock()
		_refresh_deploy_info()


func _populate_scenario_fleets_into_pickers() -> void:
	if selected_scenario.is_empty():
		return
	for side_k in ["friendly", "hostile"]:
		var saved_f: Array = selected_scenario.get(side_k + "_fleet", [])
		if not saved_f.is_empty() and deploy_options.has(side_k):
			var opts: Array = deploy_options[side_k]
			for i in range(opts.size()):
				var idx_c := _catalog_index(str(saved_f[i])) if i < saved_f.size() else -1
				(opts[i] as OptionButton).select(idx_c + 1 if idx_c >= 0 else 0)


func _apply_scenario_fleet_lock() -> void:
	var has_preset := not selected_scenario.is_empty() and (not (selected_scenario.get("friendly_fleet", []) as Array).is_empty() or not (selected_scenario.get("hostile_fleet", []) as Array).is_empty())
	var override_on := deploy_override_fleets_check == null or deploy_override_fleets_check.button_pressed
	var locked := has_preset and not override_on
	if locked:
		_populate_scenario_fleets_into_pickers()
	for side_k in deploy_options.keys():
		for opt in deploy_options[side_k]:
			(opt as OptionButton).disabled = locked
		for btn in deploy_side_tools.get(side_k, []):
			(btn as Button).disabled = locked
	_refresh_deploy_info()


func _resolve_fleet_list(raw_list: Array) -> Array:
	var out: Array = []
	for entry in raw_list:
		var p := _resolve_ship_path(str(entry))
		if p.begins_with("custom:") or FileAccess.file_exists(p):
			out.append(p)
	return out


# ---------- Build 108: Main Menu & 4X Strategic Campaign Battle Bridge ----------

func _open_main_menu() -> void:
	if pause_menu_ui != null and pause_menu_ui.visible:
		pause_menu_ui.close_menu(false)
	if deploy_popup != null and deploy_popup.visible:
		deploy_popup.hide()
	if strategic_result_panel != null:
		strategic_result_panel.visible = false
	if strategic_return_btn != null:
		strategic_return_btn.visible = false
	if strategic_ui != null:
		strategic_ui.sim_paused = true
		strategic_ui.visible = false
	if main_menu_ui != null:
		main_menu_ui.refresh_continue_state()
		main_menu_ui.visible = true
		move_child(main_menu_ui, get_child_count() - 1)


func _on_menu_new_strategic_campaign(faction_id: String) -> void:
	strategic_state.new_campaign(faction_id)
	strategic_state.save_to_disk()
	main_menu_ui.visible = false
	strategic_ui.bind_state(strategic_state)
	strategic_ui.visible = true
	move_child(strategic_ui, get_child_count() - 1)


func _on_menu_continue_strategic_campaign() -> void:
	if not strategic_state.load_from_disk():
		strategic_state.new_campaign("manticore")
	main_menu_ui.visible = false
	strategic_ui.bind_state(strategic_state)
	strategic_ui.visible = true
	move_child(strategic_ui, get_child_count() - 1)


func _open_settings() -> void:
	if settings_ui == null:
		return
	settings_ui.open_modal()
	move_child(settings_ui, get_child_count() - 1)


func _open_pause_menu(mode: String = "strategic") -> void:
	if pause_menu_ui == null:
		return
	if strategic_ui != null and strategic_ui.visible:
		strategic_ui.sim_paused = true
	var has_campaign := (strategic_state != null and not strategic_state.systems.is_empty() and ((strategic_ui != null and strategic_ui.visible) or not active_strategic_encounter.is_empty()))
	pause_menu_ui.open_menu(mode, has_campaign)
	move_child(pause_menu_ui, get_child_count() - 1)
	if settings_ui != null and settings_ui.visible:
		move_child(settings_ui, get_child_count() - 1)


func _on_pause_menu_save() -> void:
	if strategic_state == null or strategic_state.systems.is_empty():
		if pause_menu_ui != null:
			pause_menu_ui.set_status("No active 4X campaign to save.", Color(1.0, 0.72, 0.42))
		return
	if strategic_state.save_to_disk():
		if pause_menu_ui != null:
			pause_menu_ui.refresh_state()
			pause_menu_ui.set_status("4X Strategic Campaign saved (%s)." % strategic_state.date_string(), Color(0.45, 1.0, 0.72))
		if strategic_ui != null and strategic_ui.visible:
			strategic_ui._show_toast("Strategic campaign saved.")
	elif pause_menu_ui != null:
		pause_menu_ui.set_status("Failed to write save file.", Color(1.0, 0.48, 0.45))


func _on_pause_menu_load() -> void:
	if strategic_state == null or not strategic_state.load_from_disk():
		if pause_menu_ui != null:
			pause_menu_ui.set_status("No saved 4X campaign found.", Color(1.0, 0.62, 0.45))
		return
	if pause_menu_ui != null and pause_menu_ui.visible:
		pause_menu_ui.close_menu(false)
	if deploy_popup != null and deploy_popup.visible:
		deploy_popup.hide()
	if wardroom_popup != null and wardroom_popup.visible:
		wardroom_popup.hide()
	if strategic_result_panel != null:
		strategic_result_panel.visible = false
	if strategic_return_btn != null:
		strategic_return_btn.visible = false
	active_strategic_encounter.clear()
	if main_menu_ui != null:
		main_menu_ui.visible = false
	strategic_ui.bind_state(strategic_state)
	strategic_ui.visible = true
	strategic_ui.sim_paused = true
	strategic_ui._show_toast("Loaded saved 4X campaign (%s)." % strategic_state.date_string())
	move_child(strategic_ui, get_child_count() - 1)


func _on_pause_menu_load_prebattle() -> void:
	if strategic_state == null or not strategic_state.load_prebattle_checkpoint():
		if pause_menu_ui != null:
			pause_menu_ui.set_status("No pre-battle checkpoint found.", Color(1.0, 0.62, 0.45))
		return
	if pause_menu_ui != null and pause_menu_ui.visible:
		pause_menu_ui.close_menu(false)
	if deploy_popup != null and deploy_popup.visible:
		deploy_popup.hide()
	if wardroom_popup != null and wardroom_popup.visible:
		wardroom_popup.hide()
	if strategic_result_panel != null:
		strategic_result_panel.visible = false
	if strategic_return_btn != null:
		strategic_return_btn.visible = false
	active_strategic_encounter.clear()
	if main_menu_ui != null:
		main_menu_ui.visible = false
	strategic_ui.bind_state(strategic_state)
	strategic_ui.visible = true
	strategic_ui.sim_paused = true
	strategic_ui._show_toast("Restored Pre-Battle Checkpoint (%s)." % strategic_state.date_string())
	move_child(strategic_ui, get_child_count() - 1)


func _on_pause_menu_quick_skirmish() -> void:
	if strategic_ui != null:
		strategic_ui.sim_paused = true
		strategic_ui.visible = false
	if main_menu_ui != null:
		main_menu_ui.visible = false
	if strategic_result_panel != null:
		strategic_result_panel.visible = false
	active_strategic_encounter.clear()
	if strategic_return_btn != null:
		strategic_return_btn.visible = false
	_on_deploy_pressed()


func _on_pause_menu_main_menu() -> void:
	if strategic_state != null and not strategic_state.systems.is_empty() and ((strategic_ui != null and strategic_ui.visible) or not active_strategic_encounter.is_empty()):
		strategic_state.save_to_disk()
	_open_main_menu()


func _on_pause_menu_exit() -> void:
	if strategic_state != null and not strategic_state.systems.is_empty() and ((strategic_ui != null and strategic_ui.visible) or not active_strategic_encounter.is_empty()):
		strategic_state.save_to_disk()
	get_tree().quit()


func _apply_ui_text_scale() -> void:
	GameSettingsType.apply_scale_to_tree(self, true)
	_layout_tactical_hud()
	call_deferred("_layout_tactical_hud")
	if strategic_ui != null:
		strategic_ui.queue_redraw()
	queue_redraw()


func _fallback_class_for_ship(ss: Dictionary) -> String:
	var cid := str(ss.get("class_id", ""))
	if cid.begins_with("custom:"):
		var did := cid.trim_prefix("custom:")
		if strategic_state != null and strategic_state.custom_designs.has(did):
			return cid
	elif strategic_state != null and strategic_state.custom_designs.has(cid):
		return "custom:" + cid
	else:
		var resolved := _resolve_ship_path(cid)
		if resolved != "" and _is_safe_data_path(resolved, "_pilot.json") and FileAccess.file_exists(resolved):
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
	_log("[color=orange]Design '%s' for %s not found; falling back to %s hull.[/color]" % [cid, str(ss.get("name", "Ship")), fb])
	return fb


func _admiral_rank_score(adm: Dictionary) -> int:
	if adm.is_empty():
		return -1
	var rank_w := int({"CDRE": 1, "RADM": 2, "VADM": 3, "ADM": 4, "FADM": 5}.get(str(adm.get("rank", "RADM")).to_upper(), 2))
	var grade_w := int({"POOR": 0, "AVG": 1, "VETERAN": 2, "ELITE": 3}.get(str(adm.get("grade", "VETERAN")).to_upper(), 2))
	return rank_w * 10 + grade_w


func _active_admiral_for(ship: Dictionary) -> Dictionary:
	return active_hostile_admiral if _is_hostile(ship) else active_friendly_admiral


func _start_strategic_battle(enc: Dictionary) -> void:
	# Build 141 QoL: Auto-save a dedicated Pre-Battle Checkpoint before launching any 4X tactical battle.
	if strategic_state != null and not strategic_state.systems.is_empty():
		strategic_state.save_prebattle_checkpoint()
	active_strategic_encounter = enc.duplicate(true)
	var pf_ids := strategic_state._encounter_fleet_ids(enc, "player_fleet_ids", "player_fleet_id")
	var hf_ids := strategic_state._encounter_fleet_ids(enc, "hostile_fleet_ids", "hostile_fleet_id")
	var p_ships_all: Array = []
	var p_ship_fleet_idx: Array = []
	var p_names := PackedStringArray()
	var p_faction := strategic_state.player_faction
	var h_ships_all: Array = []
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
				if p_ships_all.size() < MAX_SHIPS_PER_SIDE:
					p_ships_all.append(csh)
					p_ship_fleet_idx.append(0)
		else:
			h_names.append(str(enc.get("convoy_name", "Supply Convoy")))
			for csh in c_ships:
				if h_ships_all.size() < MAX_SHIPS_PER_SIDE:
					h_ships_all.append(csh)
	elif enc_kind == "pirate_base":
		h_names.append("%s Pirate Base" % str(enc.get("system_name", "Frontier")))
		for bsh in (enc.get("base_ships", []) as Array):
			if h_ships_all.size() < MAX_SHIPS_PER_SIDE:
				h_ships_all.append(bsh)
	for f_idx in range(pf_ids.size()):
		var pf: Dictionary = strategic_state.fleets.get(str(pf_ids[f_idx]), {})
		if pf.is_empty():
			continue
		p_faction = str(pf["faction"])
		p_names.append(str(pf["name"]))
		var p_adm_v = pf.get("admiral", {})
		if typeof(p_adm_v) == TYPE_DICTIONARY and not (p_adm_v as Dictionary).is_empty():
			var p_adm: Dictionary = p_adm_v
			if _admiral_rank_score(p_adm) > _admiral_rank_score(best_p_adm):
				best_p_adm = p_adm
		for sh in (pf["ships"] as Array):
			if p_ships_all.size() < MAX_SHIPS_PER_SIDE:
				p_ships_all.append(sh)
				p_ship_fleet_idx.append(f_idx)
	for fid in hf_ids:
		var hf: Dictionary = strategic_state.fleets.get(str(fid), {})
		if hf.is_empty():
			continue
		h_faction = str(hf["faction"])
		h_names.append(str(hf["name"]))
		var h_adm_v = hf.get("admiral", {})
		if typeof(h_adm_v) == TYPE_DICTIONARY and not (h_adm_v as Dictionary).is_empty():
			var h_adm: Dictionary = h_adm_v
			if _admiral_rank_score(h_adm) > _admiral_rank_score(best_h_adm):
				best_h_adm = h_adm
		for sh in (hf["ships"] as Array):
			if h_ships_all.size() < MAX_SHIPS_PER_SIDE:
				h_ships_all.append(sh)
	if p_ships_all.is_empty() or h_ships_all.is_empty():
		active_strategic_encounter.clear()
		return
	var sys_d: Dictionary = strategic_state.systems.get(str(enc["system_id"]), {})
	var p_classes: Array = []
	for sh in p_ships_all:
		p_classes.append(_fallback_class_for_ship(sh as Dictionary))
	var h_classes: Array = []
	for sh in h_ships_all:
		h_classes.append(_fallback_class_for_ship(sh as Dictionary))
	var p_label := ", ".join(p_names)
	var h_label := ", ".join(h_names)
	# Build a tailored tactical system scenario using ScenarioData's canonical zones & terrain schema
	var sc_terrain: Array = []
	var t_kind := str(sys_d.get("terrain", "open"))
	if t_kind == "asteroid":
		sc_terrain.append({"id": "ast_sys", "kind": "asteroid", "name": "%s Belt" % str(enc["system_name"]), "shape": "ellipse", "density": "standard", "pos": {"x": 0.0, "y": -10.0}, "radius": 32.0, "radius_x": 38.0, "radius_y": 24.0, "rotation_deg": 12.0})
	elif t_kind == "nebula":
		sc_terrain.append({"id": "neb_sys", "kind": "nebula", "name": "%s Veil" % str(enc["system_name"]), "shape": "ellipse", "density": "standard", "pos": {"x": 0.0, "y": 5.0}, "radius": 44.0, "radius_x": 52.0, "radius_y": 36.0, "rotation_deg": -10.0})
	if bool(sys_d.get("station", false)):
		var st_name := str(sys_d.get("yard_name", "")) if str(sys_d.get("yard_name", "")) != "" else "%s Orbital" % str(enc["system_name"])
		sc_terrain.append({"id": "sys_st", "kind": "station", "name": st_name, "pos": {"x": -22.0 if str(sys_d.get("owner", "")) == strategic_state.player_faction else 26.0, "y": 0.0}, "radius": 14.0})
	if bool(sys_d.get("wormhole_hub", false)):
		sc_terrain.append({"id": "wh_jp", "kind": "jump_point", "name": "%s Junction" % str(enc["system_name"]), "pos": {"x": 0.0, "y": -58.0}, "radius": 18.0})
	var dir_plan := FleetSyncType.compute_directional_zones(strategic_state, str(enc["system_id"]), pf_ids)
	var sc := {
		"id": "strat_%s" % str(enc["system_id"]),
		"name": "Battle of %s" % str(enc["system_name"]),
		"description": "Strategic engagement between %s and %s in %s." % [p_label, h_label, str(enc["system_name"])],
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
	strategic_ui.visible = false
	if strategic_result_panel != null:
		strategic_result_panel.visible = false
	_start_scenario_battle(sc)
	# If 2+ coordinated fleets arrived from different systems, place each fleet in its own approach zone
	# while preserving saved relative formation offsets around each arrival vector anchor!
	if bool(dir_plan.get("multi_vector", false)):
		var f_zones: Array = dir_plan["fleet_zones"]
		var saved_form_type := str(deploy.get("formation", "none"))
		var saved_spacing := float(deploy.get("formation_spacing", FORMATION_DEFAULT_SPACING))
		for s_clr in friendlies:
			_leave_formation(s_clr)
		var zone_groups: Dictionary = {}
		for i in range(mini(friendlies.size(), p_ship_fleet_idx.size())):
			var zi := clampi(int(p_ship_fleet_idx[i]), 0, f_zones.size() - 1)
			if not zone_groups.has(zi):
				zone_groups[zi] = []
			(zone_groups[zi] as Array).append(friendlies[i])
		for zi_key in zone_groups.keys():
			var zi := int(zi_key)
			var z: Dictionary = f_zones[zi]
			var zr := ScenarioDataType.zone_rect(z)
			var z_center := zr.get_center()
			var f_rad := deg_to_rad(float(z.get("facing_deg", 0.0)))
			var z_list: Array = zone_groups[zi_key]
			if saved_form_type != "none" and z_list.size() >= 2:
				var offsets := FormationPlannerType.slot_offsets(saved_form_type, z_list.size(), saved_spacing)
				for k in range(z_list.size()):
					var s_ref: Dictionary = z_list[k]
					var raw_p := z_center + (offsets[k] as Vector2).rotated(f_rad)
					s_ref["pos"] = ScenarioDataType.clamp_to_nearest_zone(raw_p, [z])
					s_ref["facing"] = f_rad
					s_ref["plan_facing"] = f_rad
				_form_up(z_list, saved_form_type, saved_spacing, true)
				for s_ref2 in z_list:
					(s_ref2 as Dictionary)["formation_settled"] = true
			else:
				var perp := Vector2.from_angle(f_rad + PI * 0.5)
				for k in range(z_list.size()):
					var s_ref: Dictionary = z_list[k]
					var off := (float(k) - float(z_list.size() - 1) * 0.5) * 9.0
					var raw_p := z_center + perp * off
					s_ref["pos"] = ScenarioDataType.clamp_to_nearest_zone(raw_p, [z])
					s_ref["facing"] = f_rad
					s_ref["plan_facing"] = f_rad
	# Stamp exact strategic UIDs, ship names, persistent hull/ammo, BuPers officers & BuRes tech onto spawned ships
	active_friendly_admiral = best_p_adm.duplicate(true)
	active_hostile_admiral = best_h_adm.duplicate(true)
	_apply_strategic_fleet_state(friendlies, p_ships_all, p_faction)
	_apply_strategic_fleet_state(hostiles, h_ships_all, h_faction)
	# Build 124: Auto-assign each arriving strategic fleet to its own Unified Tactical Fleet / Control Group (1..9).
	control_groups = {}
	group_leads = {}
	group_names = {}
	group_formations = {}
	var strat_alive := _alive_map()
	var fleet_buckets: Dictionary = {}
	for i in range(mini(friendlies.size(), p_ship_fleet_idx.size())):
		var f_idx := int(p_ship_fleet_idx[i])
		if not fleet_buckets.has(f_idx):
			fleet_buckets[f_idx] = []
		(fleet_buckets[f_idx] as Array).append(str((friendlies[i] as Dictionary)["id"]))
	var b_keys: Array = fleet_buckets.keys()
	b_keys.sort()
	var g_slot := 1
	for b_idx_raw in b_keys:
		if g_slot > ControlGroupsType.MAX_GROUP:
			break
		var b_idx := int(b_idx_raw)
		var g_ids: Array = fleet_buckets[b_idx_raw]
		var g_name := str(p_names[b_idx]) if b_idx >= 0 and b_idx < p_names.size() else ("Fleet %d" % g_slot)
		ControlGroupsType.assign_exclusive(control_groups, group_leads, group_names, g_slot, g_ids, strat_alive, str(g_ids[0]), g_name)
		_sync_group_formation(g_slot, false)
		g_slot += 1
	if control_groups.has(1):
		_set_launch_group(ControlGroupsType.living_members(control_groups[1], strat_alive))
		selected_ship = str(group_leads.get(1, launch_group[0] if not launch_group.is_empty() else selected_ship))
	var is_fw := bool(enc.get("fighting_withdrawal", false))
	if strategic_return_btn != null:
		strategic_return_btn.text = "Retreat to Star Map"
		strategic_return_btn.visible = not is_fw
		if strategic_return_btn.visible:
			move_child(strategic_return_btn, get_child_count() - 1)
		_layout_tactical_hud()
	_log("[color=#66e0ff][b]Strategic Battle: %s vs %s in %s.[/b][/color]" % [p_label, h_label, str(enc["system_name"])])
	if is_fw:
		_log("[color=#ff8844][b]FIGHTING WITHDRAWAL: Caught off guard! Burn for the map edge to disengage and return to the Star Map.[/b][/color]")
	if not active_friendly_admiral.is_empty():
		_log("[color=#ffe066][b]Fleet Command: %s %s (%s)[/b][/color]" % [
			str(active_friendly_admiral.get("rank", "RADM")),
			str(active_friendly_admiral.get("name", "Admiral")),
			str(active_friendly_admiral.get("doctrine_label", active_friendly_admiral.get("doctrine", "Fleet Command")))])
	_update_status()
	queue_redraw()


func _apply_strategic_fleet_state(tac_ships: Array, strat_ships: Array, faction_id: String = "") -> void:
	var emp: Dictionary = strategic_state.empires.get(faction_id, {}) if strategic_state != null else {}
	var tmods := BuResType.tactical_mods(emp)
	var mp_boons: Dictionary = MinorPolitiesType.boons_for(strategic_state, faction_id) if strategic_state != null and faction_id != "" else {}
	var sw_boon_mult := float(mp_boons.get("tactical_sidewall_mult", 1.0))
	var brd_boon_mult := float(mp_boons.get("tactical_boarding_mult", 1.0))
	var strat_by_uid: Dictionary = {}
	for ss_item in strat_ships:
		var ss_d: Dictionary = ss_item
		var suid := str(ss_d.get("uid", ""))
		if suid != "":
			strat_by_uid[suid] = ss_d
	for i in range(tac_ships.size()):
		var ts: Dictionary = tac_ships[i]
		var ss: Dictionary = {}
		var existing_uid := str(ts.get("strategic_uid", ""))
		if existing_uid != "" and strat_by_uid.has(existing_uid):
			ss = strat_by_uid[existing_uid]
		else:
			var slot_i := int(ts.get("slot", i))
			if slot_i >= 0 and slot_i < strat_ships.size():
				ss = strat_ships[slot_i]
			elif i < strat_ships.size():
				ss = strat_ships[i]
		if ss.is_empty():
			continue
		ts["strategic_uid"] = str(ss["uid"])
		ts["name"] = str(ss["name"])
		if ss.has("lac_wings") and typeof(ss["lac_wings"]) == TYPE_ARRAY:
			ts["strategic_lac_wings"] = (ss["lac_wings"] as Array).duplicate(true)
			if lac_ops != null:
				lac_ops.init_ship_lacs(ts, ts.get("data", {}))
		if sw_boon_mult > 1.001:
			# Grayson Ally Boon: +15% hull structural integrity & sidewall resilience
			ts["hull_max"] = maxi(1, roundi(float(ts["hull_max"]) * sw_boon_mult))
			if ts.has("sidewall_port"):
				ts["sidewall_port"] = roundi(float(ts["sidewall_port"]) * sw_boon_mult)
			if ts.has("sidewall_stbd"):
				ts["sidewall_stbd"] = roundi(float(ts["sidewall_stbd"]) * sw_boon_mult)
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
		if QShipOpsType.is_qship(ts) or bool(ss.get("q_ship", false)):
			ts["q_ship"] = true
			ts["q_real_name"] = str(ss["name"])
			var start_disg := bool(ss.get("qship_disguised", ss.get("q_disguised", true)))
			QShipOpsType.init_ship_qship(ts, ts.get("data", {}), start_disg)
		if ss.has("ordnance") and typeof(ss["ordnance"]) == TYPE_DICTIONARY and not (ss["ordnance"] as Dictionary).is_empty():
			var s_ord: Dictionary = ss["ordnance"]
			var s_tot := MissileTypesType.total_stocks(s_ord)
			var t_mag := int(ts["magazine"])
			if s_tot > 0 and t_mag > 0:
				var scaled := MissileTypesType.empty_stocks()
				var ratio := float(t_mag) / float(s_tot)
				for mt in MissileTypesType.ORDER:
					scaled[mt] = roundi(float(s_ord.get(mt, 0)) * ratio)
				ts["missile_stocks"] = MissileTypesType.sanitize_stocks(scaled, t_mag)
			else:
				ts["missile_stocks"] = MissileTypesType.default_ship_stocks(t_mag)
		else:
			ts["missile_stocks"] = MissileTypesType.default_ship_stocks(int(ts["magazine"]))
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
		ts["strategic_tech"] = tmods.duplicate()
		ts["max_accel"] = float(ts.get("max_accel", 1.0)) * float(tmods.get("accel_mult", 1.0))
		# Sync BuPers CO, station officers & ship's company grade onto the tactical ship
		var scap: Dictionary = ss.get("captain", {})
		if not scap.is_empty():
			ts["captain"] = {
				"name": str(scap.get("name", "Captain")),
				"personality": str(scap.get("personality", "steady")),
				"character_id": str(scap.get("character_id", "")),
				"casualty": str(scap.get("casualty", "")),
				"known": (faction_id == strategic_state.player_faction),
			}
		var soffs: Dictionary = ss.get("officers", {})
		var toffs: Dictionary = ts.get("officers", {})
		for r in ["TAC", "EWO", "ATO", "HELM", "ENG"]:
			if soffs.has(r) and typeof(soffs[r]) == TYPE_DICTIONARY:
				var so: Dictionary = soffs[r]
				toffs[r] = {
					"name": str(so.get("name", r)),
					"grade": str(so.get("grade", "AVG")),
					"xp": int(so.get("xp", 0)),
					"traits": Array(so.get("traits", [])).duplicate(),
					"casualty": str(so.get("casualty", "")),
				}
		var c_grade := str(ss.get("crew_grade", "AVG"))
		if toffs.has("CREW") and typeof(toffs["CREW"]) == TYPE_DICTIONARY:
			(toffs["CREW"] as Dictionary)["grade"] = c_grade
		else:
			toffs["CREW"] = {"name": "Ship's Company", "grade": c_grade, "xp": 0, "traits": [], "casualty": ""}
		ts["officers"] = toffs


func _show_strategic_after_action_modal() -> void:
	if strategic_result_panel == null or active_strategic_encounter.is_empty():
		return
	var won := (not _any_alive(hostiles) and _any_alive(friendlies)) or (scenario_rt != null and scenario_rt.is_active() and scenario_rt.primary_status == "won")
	var all_withdrew := (not _any_alive(friendlies)) and friendlies.all(func(s) -> bool: return bool(s.get("withdrawn", false)))
	if won:
		strategic_result_title.text = "STRATEGIC VICTORY — %s" % str(active_strategic_encounter.get("system_name", "")).to_upper()
		strategic_result_title.add_theme_color_override("font_color", Color(0.45, 1.0, 0.68))
	elif all_withdrew:
		strategic_result_title.text = "FLEET WITHDRAWN — %s" % str(active_strategic_encounter.get("system_name", "")).to_upper()
		strategic_result_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.42))
	else:
		strategic_result_title.text = "STRATEGIC DEFEAT — %s" % str(active_strategic_encounter.get("system_name", "")).to_upper()
		strategic_result_title.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36))
	var f_lines := PackedStringArray()
	for s in friendlies:
		var st_txt := "SURVIVED (%d%% hull)" % roundi(100.0 * float(s["hull"]) / maxf(1.0, float(s["hull_max"]))) if bool(s["alive"]) else ("WITHDRAWN (%d%% hull)" % roundi(100.0 * float(s["hull"]) / maxf(1.0, float(s["hull_max"]))) if bool(s.get("withdrawn", false)) else "[color=#ff6b5e]LOST[/color]")
		f_lines.append("  • %s — %s" % [str(s["name"]), st_txt])
	var h_surv := 0
	var h_lines := PackedStringArray()
	for e in hostiles:
		var is_prize := bool(e.get("captured", false)) and str(e.get("captured_by", "")) == "friendly"
		var kept := (bool(e["alive"]) or bool(e.get("withdrawn", false))) and not is_prize
		if kept:
			h_surv += 1
		var st_e := "[color=#80ff99]CAPTURED PRIZE! (Joins your fleet)[/color]" if is_prize else ("WITHDRAWN" if bool(e.get("withdrawn", false)) else ("SURVIVED" if bool(e["alive"]) else ("STRUCK COLORS" if bool(e.get("struck", false)) else "DESTROYED")))
		h_lines.append("  • %s — %s" % [str(e["name"]), st_e])
	var h_fate := "[color=#66ff99]ENEMY FLEET WIPED OUT (Removed from Star Map)[/color]" if h_surv == 0 else ("Enemy survivors retreating from system." if won else "Enemy holds the system.")
	strategic_result_body.text = "\n".join(PackedStringArray([
		"[color=#66e0ff][b]YOUR TASK FORCE[/b][/color]",
		"\n".join(f_lines),
		"",
		"[color=#ff8a75][b]ENEMY FORCES[/b][/color]",
		"\n".join(h_lines),
		"",
		h_fate,
	]))
	strategic_result_panel.visible = true
	move_child(strategic_result_panel, get_child_count() - 1)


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
		"hull_pct": hp_pct,
		"mag_pct": 100.0 * float(s["magazine"]) / maxf(1.0, float(s["magazine_max"])),
		"cm_pct": 100.0 * float(s["cm_magazine"]) / maxf(1.0, float(s["cm_magazine_max"])),
		"pods_left": int(s.get("pods_left", 0)),
		"pods_max": int(s.get("pods_max", 0)),
		"missile_stocks": MissileTypesType.ensure_ship_stocks(s).duplicate(true),
		"crew_pct": clampf(40.0 + hp_pct * 0.6, 20.0, 100.0),
		"crew_grade": crew_g,
		"captain_casualty": str(cap.get("casualty", "")),
		"officer_casualties": cas_map,
	}
	if lac_ops != null and bool(s.get("clac_carrier", false)):
		packed["lac_wings"] = lac_ops.build_post_battle_wings(s)
	return packed


func _finish_strategic_battle() -> void:
	if active_strategic_encounter.is_empty():
		return
	if tactical_audio != null:
		tactical_audio.stop_all()
	if boarding_ops != null:
		boarding_ops._secure_boardings()
	var f_stat := {}
	for s in friendlies:
		var uid := str(s.get("strategic_uid", ""))
		if uid != "":
			f_stat[uid] = _pack_tactical_ship_status(s)
	var h_stat := {}
	for e in hostiles:
		var uid := str(e.get("strategic_uid", ""))
		if uid != "":
			h_stat[uid] = _pack_tactical_ship_status(e)
	var won := ((not _any_alive(hostiles)) and _any_alive(friendlies)) or (scenario_rt != null and scenario_rt.is_active() and scenario_rt.primary_status == "won")
	var summary := strategic_state.apply_tactical_result(active_strategic_encounter, {
		"outcome": "won" if won else "lost",
		"friendly_status": f_stat,
		"hostile_status": h_stat,
	})
	active_strategic_encounter.clear()
	if strategic_result_panel != null:
		strategic_result_panel.visible = false
	if strategic_return_btn != null:
		strategic_return_btn.visible = false
	strategic_ui.visible = true
	strategic_ui.sim_paused = true
	strategic_ui._show_toast(summary)
	strategic_ui._refresh_all()
	strategic_ui.queue_redraw()
	move_child(strategic_ui, get_child_count() - 1)


func _start_scenario_battle(sc: Dictionary) -> void:
	selected_scenario = sc.duplicate(true)
	deploy["stakes"] = str(selected_scenario.get("stakes", "ordinary"))
	var sf := _resolve_fleet_list(selected_scenario.get("friendly_fleet", []))
	var sh := _resolve_fleet_list(selected_scenario.get("hostile_fleet", []))
	if not sf.is_empty():
		deploy["friendly"] = sf
	if not sh.is_empty():
		deploy["hostile"] = sh
	_new_game()
	_begin_placement()


# Build 101: hyper-translate a scenario reinforcement wave onto the map mid-battle!
func _spawn_scenario_reinforcement(wave: Dictionary) -> void:
	var side_s := str(wave.get("side", "hostile"))
	var origin := Vector2(wave.get("pos", Vector2(180.0, -80.0)))
	var paths: Array = Array(wave.get("ships", [])).duplicate()
	if paths.is_empty():
		# Default reinforcement wing: 2 ships matching this side's existing fleet classes.
		var src_list: Array = deploy.get(side_s, [])
		if not src_list.is_empty():
			paths.append(str(src_list[mini(1, src_list.size() - 1)]))
			paths.append(str(src_list[src_list.size() - 1]))
		elif not ship_catalog.is_empty():
			paths.append(str(ship_catalog[0]["path"]))
	if paths.is_empty():
		return
	var enemies_c := _centroid(friendlies if side_s == "hostile" else hostiles)
	var face := (enemies_c - origin).angle()
	var spawned_names := PackedStringArray()
	for i in range(paths.size()):
		var off := (float(i) - float(paths.size() - 1) / 2.0) * 10.0
		var pos := origin + Vector2(0.0, off).rotated(face)
		var s := _make_ship(_resolve_ship_path(str(paths[i])), pos, face)
		s["side"] = side_s
		s["slot"] = fleet.size()
		_roll_grades(s, {})
		s["alert"] = "action"
		s["stamina"] = 100.0
		s["ping_queued"] = false
		s["last_ping_t"] = -1000.0
		s["probes_left"] = PROBES_PER_SHIP
		s["probe_queued"] = false
		s["fire_queued"] = false
		s["fire_target_id"] = ""
		s["sats_left"] = 0
		s["sat_queued"] = false
		s["mines_left"] = 0
		s["mine_queued"] = false
		s["marines_aboard"] = int(s["data"].get("crew", {}).get("marines", 0))
		s["craft_left"] = BoardingType.craft_for(int(s["marines_aboard"]))
		s["defenders_left"] = -1.0
		s["board_queued"] = false
		s["board_target_id"] = ""
		s["captured"] = false
		SilentRunningType.reset(s)
		StealthType.reset(s)
		s["sidewalls_down"] = false
		s["captain"] = {"name": CampaignStateType.random_name(), "personality": OfficerPersonalityType.pick(randi_range(1, OfficerPersonalityType.total_weight())), "known": side_s == "friendly", "casualty": ""}
		var r_offs := {}
		for role in GRADE_ROLES:
			var rg := _grade(s, role)
			var ro := CampaignStateType.new_officer(rg)
			ro["casualty"] = ""
			if role != "CREW":
				ro["traits"] = OfficerTraitsType.roll_starting_traits(role, rg, damage_rng)
			r_offs[role] = ro
		s["officers"] = r_offs
		s["traits"] = []
		fleet.append(s)
		if side_s == "friendly":
			friendlies.append(s)
		else:
			hostiles.append(s)
		_make_names_unique()
		ship_index[str(s["id"])] = s
		trails[str(s["id"])] = []
		spawned_names.append(str(s["name"]))
	_record_event("reinforcement_arrival", {"wave": str(wave.get("name", "")), "side": side_s, "count": spawned_names.size()})
	var col_tag := "#80f0ff" if side_s == "friendly" else "#ff8060"
	_log("[color=%s]HYPER TRANSLATION! %s (%s) arrives: %s.[/color]" % [col_tag, str(wave.get("name", "Reinforcements")), side_s.to_upper(), ", ".join(spawned_names)])
	_update_status()
	queue_redraw()


func _on_deploy_confirmed() -> void:
	var ours := _deploy_choice("friendly")
	var theirs := _deploy_choice("hostile")
	if ours.is_empty() or theirs.is_empty():
		return
	deploy["friendly"] = ours
	deploy["hostile"] = theirs
	deploy["range"] = float(deploy_range_spin.value)
	deploy["formation"] = str(FORMATION_TYPES[maxi(0, deploy_formation_option.selected)][0])
	deploy["formation_spacing"] = float(deploy_formation_spacing.value)
	deploy["stakes"] = "must_hold" if (deploy_stakes_option != null and deploy_stakes_option.selected == 1) else "ordinary"
	if selected_scenario.is_empty():
		_remember_deploy()
	deploy_popup.hide()
	_new_game()
	_begin_placement()
	_log("[color=green]Deployed %s against %d enemy ship%s at %d hexes.[/color]" % [_ship_names(friendlies), hostiles.size(), "" if hostiles.size() == 1 else "s", int(start_range)])


# ---------- campaign: named officers, XP, drydock (saved between battles) ----------

# Campaign records are kept per ship (its id, e.g. "falcon", or "falcon_2" for a second Falcon), so
# each friendly ship has its own wardroom, traits and drydock list. Enemy ships have no record.
func _campaign_key(s: Dictionary) -> String:
	if not s.is_empty() and not _is_hostile(s):
		return str(s["id"])
	return ""


# Saved officer grades for a friendly ship, used instead of rolling.
func _campaign_preset(s: Dictionary) -> Dictionary:
	var key := _campaign_key(s)
	if key == "" or campaign == null or not campaign.has_ship(key):
		return {}
	var preset := {}
	var officers: Dictionary = campaign.ship(key).get("officers", {})
	for role in officers.keys():
		preset[role] = str(officers[role].get("grade", "AVG"))
	return preset


# After grades are set: create officers for empty posts, put back systems still waiting for a
# drydock, and log the roster.
func _campaign_load_ships() -> void:
	for s in friendlies:
		var key := _campaign_key(s)
		var record: Dictionary = campaign.ship(key)
		var officers: Dictionary = record.get("officers", {})
		var new_posts := PackedStringArray()
		for role in GRADE_ROLES:
			if not officers.has(role):
				officers[role] = CampaignStateType.new_officer(_grade(s, role))
				new_posts.append(role)
		record["officers"] = officers
		s["battle_xp"] = {}
		s["fumbles"] = {}
		s["traits"] = Array(record.get("traits", [])).duplicate()
		s["hits_taken"] = 0
		s["surprised"] = false
		if CampaignStateType.FREE_REPAIRS and not Dictionary(record.get("drydock", {})).is_empty():
			# A save from before Build 83 still lists broken systems: the dockyard fixes them now.
			_log("[color=#80ff99]%s: the dockyard repairs %s from the last battle. The ship starts whole.[/color]" % [s["name"], _drydock_summary(record["drydock"])])
			record["drydock"] = {}
			if Array(record.get("traits", [])).has("jinxed"):
				var kept_traits: Array = Array(record["traits"]).duplicate()
				kept_traits.erase("jinxed")
				record["traits"] = kept_traits
				s["traits"] = kept_traits.duplicate()
		_apply_drydock_list(s, record.get("drydock", {}))
		for role in GRADE_ROLES:
			var off_r: Dictionary = officers.get(role, {})
			if off_r.is_empty():
				continue
			off_r["casualty"] = ""
			if role != "CREW" and not off_r.has("traits_rolled"):
				if Array(off_r.get("traits", [])).is_empty():
					off_r["traits"] = OfficerTraitsType.roll_starting_traits(role, str(off_r.get("grade", "AVG")), damage_rng)
				off_r["traits_rolled"] = true
		s["officers"] = officers
		s["max_accel"] = float(s["max_accel"]) * OfficerTraitsType.accel_mult(s)
		if not new_posts.is_empty() and new_posts.size() < GRADE_ROLES.size():
			_log("%s: new officers report aboard for %s." % [s["name"], ", ".join(new_posts)])
	# Build 97 enemy parity: roll enemy station officers (with officer traits) and occasional crew/ship traits.
	for e in hostiles:
		var e_offs := {}
		for role in GRADE_ROLES:
			var e_grade := _grade(e, role)
			var eo := CampaignStateType.new_officer(e_grade)
			eo["casualty"] = ""
			if role != "CREW":
				eo["traits"] = OfficerTraitsType.roll_starting_traits(role, e_grade, damage_rng)
			e_offs[role] = eo
		e["officers"] = e_offs
		var e_traits: Array = []
		if damage_rng.randi_range(1, 100) <= 22:
			var pool_et := ["deadeye", "hawkeye", "tight_ship", "iron_crew", "handy_engineers", "nimble_hull"]
			e_traits.append(str(pool_et[damage_rng.randi_range(0, pool_et.size() - 1)]))
		e["traits"] = e_traits
		e["max_accel"] = float(e["max_accel"]) * OfficerTraitsType.accel_mult(e)
	campaign.save()


func _officer(s: Dictionary, role: String) -> Dictionary:
	if s.has("officers") and (s["officers"] as Dictionary).has(role):
		return (s["officers"] as Dictionary)[role]
	var key := _campaign_key(s)
	if key == "" or campaign == null:
		return {}
	return campaign.ship(key).get("officers", {}).get(role, {})


func _roster_text(s: Dictionary) -> String:
	# One officer per line, indented, with the grade coloured: red Poor, green Veteran or Elite.
	var lines := PackedStringArray()
	for role in GRADE_ROLES:
		var o := _officer(s, role)
		if o.is_empty():
			continue
		var grade := str(o["grade"])
		var color := "#ff8070" if grade == "POOR" else ("#80ff99" if grade in ["VETERAN", "ELITE"] else "#d8dde6")
		var who := "ship's company" if role == "CREW" else str(o["name"])
		var post := str(ROLE_TITLES.get(role, role))
		post = post.substr(0, 1).to_upper() + post.substr(1)
		lines.append("    %s  [b]%s[/b]  [color=%s]%s[/color]  [color=gray]%d XP[/color]" % [
			post, who, color, GRADE_NAMES.get(grade, "Average"), int(o.get("xp", 0))])
	return "\n".join(lines)


# XP earned this battle by one officer. Only friendly ships keep XP.
func _xp(s: Dictionary, role: String, amount: int) -> void:
	if amount == 0 or _campaign_key(s) == "":
		return
	var earned: Dictionary = s.get("battle_xp", {})
	earned[role] = int(earned.get(role, 0)) + amount
	s["battle_xp"] = earned


# Systems destroyed in an earlier battle stay broken until the ship visits a drydock.
func _apply_drydock_list(s: Dictionary, list: Dictionary) -> void:
	if list.is_empty():
		return
	var dstate = DamageResolverType.ensure_state(s)
	for tube_id in list.get("tubes", []):
		for launcher in s.get("launcher_boxes", []):
			if str(launcher["id"]) == str(tube_id) and not bool(launcher.get("destroyed", false)):
				launcher["destroyed"] = true
				s["launchers_lost"] = int(s.get("launchers_lost", 0)) + 1
	var beams: Dictionary = list.get("beams", {})
	for mount in beams.keys():
		for kind in (beams[mount] as Dictionary).keys():
			for i in range(int(beams[mount][kind])):
				DamageResolverType.destroy_beam(s, str(mount), str(kind))
	var codes: Dictionary = list.get("codes", {})
	for code in codes.keys():
		dstate.hits_by_code[str(code)] = int(dstate.hit_count(str(code))) + int(codes[code])
	var walls: Dictionary = list.get("sidewalls", {})
	if not walls.is_empty():
		if not s.has("sidewall_lost"):
			s["sidewall_lost"] = {}
		for side in walls.keys():
			s["sidewall_lost"][side] = int(s["sidewall_lost"].get(side, 0)) + int(walls[side])
	_log("[color=orange]%s still has systems awaiting a drydock: %s.[/color]" % [s["name"], _drydock_summary(list)])


func _drydock_summary(list: Dictionary) -> String:
	var parts := PackedStringArray()
	if not (list.get("tubes", []) as Array).is_empty():
		parts.append("%d launch tubes" % (list["tubes"] as Array).size())
	for mount in list.get("beams", {}).keys():
		for kind in (list["beams"][mount] as Dictionary).keys():
			parts.append("%d %s (%s)" % [int(list["beams"][mount][kind]), str(kind), str(mount).replace("_", " ")])
	for code in list.get("codes", {}).keys():
		parts.append("%s x%d" % [str(code), int(list["codes"][code])])
	for side in list.get("sidewalls", {}).keys():
		parts.append("%s sidewall x%d" % [str(side), int(list["sidewalls"][side])])
	return ", ".join(parts) if not parts.is_empty() else "nothing"


# Destroyed systems at the end of a battle (whole track gone). Everything else is repaired
# permanently between battles (C7.16).
func _destroyed_list(s: Dictionary) -> Dictionary:
	var list := {"tubes": [], "beams": {}, "codes": {}, "sidewalls": {}}
	for item in _repair_candidates_all(s):
		if not bool(item["destroyed"]):
			continue
		var parts := str(item["key"]).split(":")
		match parts[0]:
			"tube":
				(list["tubes"] as Array).append(parts[1])
			"beam":
				if not list["beams"].has(parts[1]):
					list["beams"][parts[1]] = {}
				list["beams"][parts[1]][parts[2]] = int(list["beams"][parts[1]].get(parts[2], 0)) + 1
			"sdwl":
				list["sidewalls"][parts[1]] = int(list["sidewalls"].get(parts[1], 0)) + 1
			"code":
				list["codes"][parts[1]] = int(list["codes"].get(parts[1], 0)) + 1
	return list


# Every damaged box, including ones whose repair already failed this battle.
func _repair_candidates_all(s: Dictionary) -> Array:
	var saved: Dictionary = s.get("dc_failed", {})
	s["dc_failed"] = {}
	var all := _repair_candidates(s)
	s["dc_failed"] = saved
	return all


func _campaign_after_battle() -> void:
	if campaign == null:
		return
	_save_map_satellites()
	var won := not _any_alive(hostiles)
	campaign.data["battles"] = int(campaign.data.get("battles", 0)) + 1
	var req := 0
	if won:
		req += CampaignStateType.REQ_VICTORY
		for prize in hostiles:
			if bool(prize.get("struck", false)):
				req += CampaignStateType.REQ_CAPTURE
	campaign.data["requisition"] = int(campaign.data.get("requisition", 0)) + req
	for s in friendlies:
		var key := _campaign_key(s)
		var record: Dictionary = campaign.ship(key)
		if not bool(s["alive"]) and not bool(s.get("withdrawn", false)):
			# Build 99 (Option A): roll escape-pod rescues for officers & CO (including Rare Commanders).
			if bool(s.get("struck", false)):
				_log("[color=orange]%s's officers are captured. A replacement %s and wardroom will report next battle.[/color]" % [s["name"], s["name"]])
				campaign.data["ships"][key] = {"officers": {}, "xp": 0, "battles": 0, "drydock": {}, "traits": []}
			else:
				var rescued := EscapePodsType.resolve_rescue(record.get("officers", {}), s.get("captain", record.get("captain", {})), won, bool(s.get("exploded", false)), damage_rng)
				var new_rec := {"officers": rescued["officers"], "xp": 0, "battles": 0, "drydock": {}, "traits": []}
				if not (rescued["captain"] as Dictionary).is_empty():
					new_rec["captain"] = rescued["captain"]
				campaign.data["ships"][key] = new_rec
				var r_names: PackedStringArray = rescued["rescued_names"]
				if not r_names.is_empty():
					if won:
						campaign.data["requisition"] = int(campaign.data.get("requisition", 0)) + EscapePodsType.REQ_PER_RESCUED_CREW
					_log("[color=#80ff99]ESCAPE POD RESCUE (%s, %d%% chance): recovered %s! They transfer to the replacement %s.[/color]" % [
						s["name"], int(rescued["chance"]), ", ".join(r_names), s["name"]])
				else:
					_log("[color=orange]%s's escape pods could not be recovered (%d%% chance). A fresh wardroom will report next battle.[/color]" % [s["name"], int(rescued["chance"])])
			continue
		var lines := PackedStringArray()
		var ship_xp := 0
		var fumbles: Dictionary = s.get("fumbles", {})
		# Build 97: if a ship's CO was KIA on a bridge hit, save the acting replacement CO.
		var battle_cap: Dictionary = s.get("captain", {})
		if not battle_cap.is_empty():
			var clean_cap := battle_cap.duplicate()
			clean_cap["casualty"] = ""
			record["captain"] = clean_cap
		for role in GRADE_ROLES:
			var o: Dictionary = record["officers"].get(role, {})
			if o.is_empty():
				continue
			if str(o.get("casualty", "")) == "kia" and role != "CREW":
				var repl := CampaignStateType.new_officer(_roll_one_grade())
				repl["traits"] = OfficerTraitsType.roll_starting_traits(role, str(repl["grade"]), damage_rng)
				repl["traits_rolled"] = true
				record["officers"][role] = repl
				lines.append("%s KIA -> %s (%s) reports aboard" % [role, str(repl["name"]), GRADE_NAMES.get(str(repl["grade"]), "")])
				continue
			o["casualty"] = ""
			var gain := CampaignStateType.XP_BATTLE + (CampaignStateType.XP_VICTORY if won else 0)
			gain += int(s.get("battle_xp", {}).get(role, 0))
			var slips := int(fumbles.get(role, 0))
			gain += slips * CampaignStateType.XP_FUMBLE
			if slips > 1:
				gain += (slips - 1) * CampaignStateType.XP_REPEAT_FUMBLE
			o["battles"] = int(o.get("battles", 0)) + 1
			var change := CampaignStateType.add_xp(o, gain)
			ship_xp += maxi(0, gain)
			var note := ""
			if change == "promoted":
				note = " [color=green]promoted to %s[/color]" % GRADE_NAMES.get(str(o["grade"]), "")
			elif change == "demoted":
				note = " [color=orange]demoted to %s[/color]" % GRADE_NAMES.get(str(o["grade"]), "")
			lines.append("%s %s %+d XP%s" % [role, str(o["name"]) if role != "CREW" else "crew", gain, note])
		record["xp"] = int(record.get("xp", 0)) + ship_xp
		record["battles"] = int(record.get("battles", 0)) + 1
		record["transfers_used"] = 0
		var destroyed := _destroyed_list(s)
		# Build 83: repairs are free between battles for now (CampaignState.FREE_REPAIRS).
		record["drydock"] = {} if CampaignStateType.FREE_REPAIRS else destroyed
		for trait_line in _update_ship_traits(s, record):
			_log(trait_line)
		_log("%s after action: %s. Ship XP %d." % [s["name"], "; ".join(lines), int(record["xp"])])
		var dd := _drydock_summary(destroyed)
		if dd != "nothing":
			if CampaignStateType.FREE_REPAIRS:
				_log("[color=#80ff99]%s lost %s this battle. Repairs are free between battles: the ship will start the next one whole.[/color]" % [s["name"], dd])
			else:
				_log("[color=orange]%s needs a drydock for: %s. Everything else has been repaired.[/color]" % [s["name"], dd])
	# Build 76: ships your Marines took join your prizes, and their tactical plots are filed as
	# intelligence for the strategic layer (not built yet). Both are kept in the campaign file.
	var prize_list: Array = campaign.data.get("prizes", [])
	for e in hostiles:
		if bool(e.get("captured", false)) and str(e.get("captured_by", "")) == "friendly":
			prize_list.append({"name": str(e["name"]), "type": str(e["data"].get("type", "")), "navy": str(e["data"].get("navy", "")),
				"battle": int(campaign.data["battles"]), "prize_crew": roundi(float(e.get("prize_crew", 0.0)))})
			_log("[color=#80ff99]%s is taken into your service as a prize (battle %d), with a prize crew of %d Marines.[/color]" % [e["name"], int(campaign.data["battles"]), roundi(float(e.get("prize_crew", 0.0)))])
	campaign.data["prizes"] = prize_list
	if not battle_intel.is_empty():
		var intel: Array = campaign.data.get("intel", [])
		for entry in battle_intel:
			entry["battle"] = int(campaign.data["battles"])
			intel.append(entry)
		campaign.data["intel"] = intel
		_log("[color=cyan]Intelligence from %d captured tactical plot%s is filed for the strategic layer.[/color]" % [battle_intel.size(), "" if battle_intel.size() == 1 else "s"])
	if req > 0:
		_log("Requisition points earned: %d (total %d)." % [req, int(campaign.data["requisition"])])
	if campaign.save():
		_log("[color=gray]Campaign saved (battle %d).[/color]" % int(campaign.data["battles"]))
	else:
		_log("[color=red]Could not save the campaign file.[/color]")


func _on_drydock_pressed() -> void:
	if state != "plan" or turn > 1 or campaign == null:
		_log("Drydock is only available before the first cycle of a battle.")
		return
	var fixed := PackedStringArray()
	for s in friendlies:
		var record: Dictionary = campaign.ship(_campaign_key(s))
		if _drydock_summary(record.get("drydock", {})) != "nothing":
			fixed.append(str(s["name"]))
			record["drydock"] = {}
	if fixed.is_empty():
		_log("Nothing is waiting for a drydock.")
		return
	campaign.save()
	_new_game()
	_log("[color=green]Drydock repairs complete for %s. The battle has restarted with the repaired ships.[/color]" % ", ".join(fixed))


func _on_reset_campaign_pressed() -> void:
	var now := Time.get_ticks_msec()
	if now < reset_campaign_armed_until:
		reset_campaign_armed_until = 0
		reset_campaign_btn.text = "Reset campaign..."
		campaign.reset()
		# Build 82: make sure every saved ship record (drydock list, traits) and every map's
		# satellites are gone too, whatever the campaign file held.
		campaign.data["ships"] = {}
		campaign.data["maps"] = {}
		campaign.data["prizes"] = []
		campaign.save()
		_new_game()
		_log("[color=yellow]Campaign reset: new officers, no XP, no requisition points, no drydock list, no satellites left on maps.[/color]")
		return
	reset_campaign_armed_until = now + 3000
	reset_campaign_btn.text = "Confirm reset"
	_log("Press again within 3 seconds to erase the campaign (officers, XP, drydock list, requisition points).")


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
	var after := clampf(before + change, 0.0, 100.0)
	s["stamina"] = after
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


# ---------- wardroom: officer roster, BuPers transfers, requisitions (house rules) ----------

# HOUSE: requisition prices for a replacement of a guaranteed grade, and free BuPers transfers
# per ship between battles (the replacement's grade is rolled the D1.12 way).
const REQ_COST := {"AVG": 5, "VETERAN": 15, "ELITE": 30}
const FREE_TRANSFERS_PER_BATTLE := 1


func _ship_for_key(key: String) -> Dictionary:
	return _ship(key)


# Roster changes are allowed before the first cycle (the battle restarts with the new wardroom)
# or after the battle ends (they apply next battle).
func _wardroom_can_edit() -> bool:
	return state == "over" or (state == "plan" and turn <= 1)


func _on_wardroom_pressed() -> void:
	if campaign == null:
		return
	if wardroom_popup == null:
		wardroom_popup = PopupPanel.new()
		wardroom_popup.popup_hide.connect(_on_wardroom_closed)
		# A solid, opaque backing so the long roster text reads cleanly over the battle map.
		var backing := StyleBoxFlat.new()
		backing.bg_color = Color(0.07, 0.09, 0.12, 1.0)
		backing.border_color = Color(0.32, 0.42, 0.55)
		backing.set_border_width_all(1)
		backing.set_corner_radius_all(6)
		backing.set_content_margin_all(14.0)
		wardroom_popup.add_theme_stylebox_override("panel", backing)
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(820, 480)
		# No sideways scrolling: the roster is laid out to the popup's width, so wrapped text has room.
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		wardroom_popup.add_child(scroll)
		wardroom_box = VBoxContainer.new()
		wardroom_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wardroom_box.custom_minimum_size = Vector2(800, 0)
		wardroom_box.add_theme_constant_override("separation", 8)
		scroll.add_child(wardroom_box)
		add_child(wardroom_popup)
	wardroom_changed = false
	_refresh_wardroom()
	wardroom_popup.popup_centered()


func _wardroom_label(text: String, color: Color = Color(0.85, 0.88, 0.92)) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


# A roster table cell. Table cells never wrap: inside a grid, a wrapping label lets its column shrink
# to one letter wide, which stacked the headings and names letter by letter down the window.
func _wardroom_cell(text: String, color: Color = Color(0.85, 0.88, 0.92)) -> Label:
	var label := _wardroom_label(text, color)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	return label


func _refresh_wardroom() -> void:
	for child in wardroom_box.get_children():
		wardroom_box.remove_child(child)
		child.queue_free()
	var editable := _wardroom_can_edit()
	var req := int(campaign.data.get("requisition", 0))
	var title := _wardroom_label("WARDROOM  ·  Requisition points: %d  ·  Battles fought: %d" % [req, int(campaign.data.get("battles", 0))], Color(1.0, 0.85, 0.4))
	title.add_theme_font_size_override("font_size", 18)
	wardroom_box.add_child(title)
	wardroom_box.add_child(_wardroom_label("Transfer to BuPers: the officer leaves and BuPers sends a replacement whose grade is rolled the usual way (%d free transfer per ship between battles). Requisition: spend points on a replacement of a guaranteed grade. For the crew, a requisition is a training draft that raises the whole ship's company." % FREE_TRANSFERS_PER_BATTLE, Color(0.65, 0.7, 0.78)))
	if not editable:
		wardroom_box.add_child(_wardroom_label("View only: the roster can change before the first cycle of a battle or after it ends.", Color(1.0, 0.6, 0.3)))
	for s in friendlies:
		var key := _campaign_key(s)
		var record: Dictionary = campaign.ship(key)
		var transfers_left := FREE_TRANSFERS_PER_BATTLE - int(record.get("transfers_used", 0))
		wardroom_box.add_child(HSeparator.new())
		var head := _wardroom_label("%s  ·  ship XP %d  ·  %d battles  ·  transfers left %d" % [s["name"], int(record.get("xp", 0)), int(record.get("battles", 0)), maxi(0, transfers_left)], Color(0.55, 0.85, 1.0))
		head.add_theme_font_size_override("font_size", 16)
		wardroom_box.add_child(head)
		var cap: Dictionary = record.get("captain", {})
		if not cap.is_empty():
			var personality := str(cap.get("personality", "steady"))
			var co_cid := str(cap.get("character_id", ""))
			var co_rc: Dictionary = OfficerTraitsType.character_info(co_cid)
			var co_extra := "" if co_rc.is_empty() else "  |  [%s] Perk: %s · Drawback: %s" % [str(co_rc["rarity"]), str(co_rc["perk"]), str(co_rc["drawback"])]
			wardroom_box.add_child(_wardroom_label("Commanding officer: %s %s  ·  %s: %s%s" % [_captain_rank(s, friendlies), str(cap.get("name", "")), OfficerPersonalityType.display_name(personality), str(OfficerPersonalityType.field(personality, "blurb")), co_extra], Color(1.0, 0.92, 0.7)))
		var trait_label := RichTextLabel.new()
		trait_label.bbcode_enabled = true
		trait_label.fit_content = true
		trait_label.scroll_active = false
		trait_label.custom_minimum_size = Vector2(780, 0)
		trait_label.text = "Traits:  " + _traits_text(record.get("traits", []))
		wardroom_box.add_child(trait_label)
		var grid := GridContainer.new()
		grid.columns = 6
		grid.add_theme_constant_override("h_separation", 14)
		for heading in ["Post", "Name", "Grade", "XP", "Battles", ""]:
			grid.add_child(_wardroom_cell(heading, Color(0.6, 0.65, 0.72)))
		var officers: Dictionary = record.get("officers", {})
		for role in GRADE_ROLES:
			var o: Dictionary = officers.get(role, {})
			if o.is_empty():
				continue
			var grade := str(o.get("grade", "AVG"))
			var grade_index: int = CampaignStateType.GRADE_ORDER.find(grade)
			var post := str(ROLE_TITLES.get(role, role))
			grid.add_child(_wardroom_cell(post.substr(0, 1).to_upper() + post.substr(1)))
			var o_t_names := PackedStringArray()
			for otid in Array(o.get("traits", [])):
				var oti: Dictionary = OfficerTraitsType.trait_info(str(otid))
				if not oti.is_empty():
					o_t_names.append(str(oti["name"]))
			var name_txt := "ship's company" if role == "CREW" else str(o.get("name", ""))
			if not o_t_names.is_empty():
				name_txt += " [%s]" % ", ".join(o_t_names)
			grid.add_child(_wardroom_cell(name_txt))
			var grade_color := Color(1.0, 0.5, 0.4) if grade == "POOR" else (Color(0.5, 1.0, 0.6) if grade_index >= 2 else Color(0.85, 0.88, 0.92))
			grid.add_child(_wardroom_cell(str(GRADE_NAMES.get(grade, grade)), grade_color))
			grid.add_child(_wardroom_cell("%d / %d" % [int(o.get("xp", 0)), CampaignStateType.XP_PER_GRADE]))
			grid.add_child(_wardroom_cell(str(int(o.get("battles", 0)))))
			var actions := HBoxContainer.new()
			var transfer := Button.new()
			transfer.text = "Transfer"
			if role == "CREW":
				transfer.disabled = true
				transfer.tooltip_text = "The ship's company can't be transferred; requisition a training draft instead."
			else:
				transfer.disabled = not editable or transfers_left <= 0
				transfer.tooltip_text = "Send %s to BuPers. The replacement's grade is rolled: usually Average, sometimes Poor, Veteran or Elite. Their XP is lost." % str(o.get("name", ""))
				transfer.pressed.connect(_on_wardroom_transfer.bind(key, role))
			actions.add_child(transfer)
			for target in ["AVG", "VETERAN", "ELITE"]:
				var cost := int(REQ_COST[target])
				var buy := Button.new()
				buy.text = "%s %d" % [GRADE_NAMES[target], cost]
				var better: bool = CampaignStateType.GRADE_ORDER.find(target) > grade_index
				buy.disabled = not editable or not better or req < cost
				if not better:
					buy.tooltip_text = "Already %s or better." % GRADE_NAMES[target]
				elif req < cost:
					buy.tooltip_text = "Needs %d requisition points (you have %d)." % [cost, req]
				else:
					buy.tooltip_text = "Spend %d requisition points for a %s %s." % [cost, GRADE_NAMES[target], "training draft" if role == "CREW" else str(ROLE_TITLES.get(role, role))]
				buy.pressed.connect(_on_wardroom_requisition.bind(key, role, target))
				actions.add_child(buy)
			grid.add_child(actions)
		wardroom_box.add_child(grid)
	# Build 97: Named Rare / Legendary Commanders available for Requisition & appointment.
	wardroom_box.add_child(HSeparator.new())
	var rare_head := _wardroom_label("NAMED COMMANDERS (RARE / LEGENDARY)  ·  Each brings a signature perk and a drawback", Color(1.0, 0.84, 0.35))
	rare_head.add_theme_font_size_override("font_size", 15)
	wardroom_box.add_child(rare_head)
	var appointed_cids := {}
	for s_chk in friendlies:
		var rec_chk: Dictionary = campaign.ship(_campaign_key(s_chk))
		var cap_chk: Dictionary = rec_chk.get("captain", {})
		var cid_chk := str(cap_chk.get("character_id", ""))
		if cid_chk != "":
			appointed_cids[cid_chk] = str(s_chk["name"])
	for cid_opt in OfficerTraitsType.RARE_ORDER:
		var rdef: Dictionary = OfficerTraitsType.character_info(str(cid_opt))
		var row_c := HBoxContainer.new()
		row_c.add_theme_constant_override("separation", 8)
		var desc_lbl := _wardroom_label("[%s] %s (%s) — Perk: %s | Drawback: %s" % [
			str(rdef["rarity"]), str(rdef["name"]), OfficerPersonalityType.display_name(str(rdef["personality"])), str(rdef["perk"]), str(rdef["drawback"])], Color(0.92, 0.88, 0.74))
		desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_c.add_child(desc_lbl)
		var already_on := str(appointed_cids.get(str(cid_opt), ""))
		if already_on != "":
			row_c.add_child(_wardroom_cell("Commands %s" % already_on, Color(0.5, 1.0, 0.6)))
		else:
			var ship_pick := OptionButton.new()
			for fs in friendlies:
				ship_pick.add_item(str(fs["name"]))
			row_c.add_child(ship_pick)
			var rcost := int(rdef["cost"])
			var hire_btn := Button.new()
			hire_btn.text = "Appoint (%d)" % rcost
			hire_btn.disabled = not editable or req < rcost or friendlies.is_empty()
			hire_btn.pressed.connect(func() -> void:
				var s_idx := clampi(ship_pick.selected, 0, friendlies.size() - 1)
				_on_wardroom_appoint_character(_campaign_key(friendlies[s_idx]), str(cid_opt))
			)
			row_c.add_child(hire_btn)
		wardroom_box.add_child(row_c)
	wardroom_box.add_child(HSeparator.new())
	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(func() -> void: wardroom_popup.hide())
	wardroom_box.add_child(close)


func _on_wardroom_transfer(key: String, role: String) -> void:
	if not _wardroom_can_edit():
		return
	var record: Dictionary = campaign.ship(key)
	if int(record.get("transfers_used", 0)) >= FREE_TRANSFERS_PER_BATTLE:
		return
	var old: Dictionary = record["officers"].get(role, {})
	var fresh := CampaignStateType.new_officer(_roll_one_grade())
	fresh["traits"] = OfficerTraitsType.roll_starting_traits(role, str(fresh["grade"]), damage_rng)
	fresh["traits_rolled"] = true
	record["officers"][role] = fresh
	record["transfers_used"] = int(record.get("transfers_used", 0)) + 1
	_log("%s: %s %s transferred to BuPers. Replacement %s: %s (%s)." % [_ship_for_key(key)["name"], str(ROLE_TITLES.get(role, role)), str(old.get("name", "")), str(ROLE_TITLES.get(role, role)), str(fresh["name"]), GRADE_NAMES.get(str(fresh["grade"]), "")])
	campaign.save()
	wardroom_changed = true
	_refresh_wardroom()


func _on_wardroom_requisition(key: String, role: String, grade: String) -> void:
	if not _wardroom_can_edit():
		return
	var cost := int(REQ_COST[grade])
	var req := int(campaign.data.get("requisition", 0))
	if req < cost:
		return
	var record: Dictionary = campaign.ship(key)
	var old: Dictionary = record["officers"].get(role, {})
	campaign.data["requisition"] = req - cost
	var ship_name := str(_ship_for_key(key)["name"])
	if role == "CREW":
		old["grade"] = grade
		old["xp"] = 0
		record["officers"][role] = old
		_log("%s: a training draft brings the crew up to %s (%d requisition points)." % [ship_name, GRADE_NAMES[grade], cost])
	else:
		var fresh := CampaignStateType.new_officer(grade)
		fresh["traits"] = OfficerTraitsType.roll_starting_traits(role, grade, damage_rng)
		fresh["traits_rolled"] = true
		record["officers"][role] = fresh
		_log("%s: %s %s reassigned; %s %s %s reports aboard (%d requisition points)." % [ship_name, str(ROLE_TITLES.get(role, role)), str(old.get("name", "")), GRADE_NAMES[grade], str(ROLE_TITLES.get(role, role)), str(fresh["name"]), cost])
	campaign.save()
	wardroom_changed = true
	_refresh_wardroom()


func _on_wardroom_appoint_character(key: String, char_id: String) -> void:
	if not _wardroom_can_edit():
		return
	var rdef: Dictionary = OfficerTraitsType.character_info(char_id)
	if rdef.is_empty():
		return
	var cost := int(rdef["cost"])
	var req := int(campaign.data.get("requisition", 0))
	if req < cost:
		return
	campaign.data["requisition"] = req - cost
	var record: Dictionary = campaign.ship(key)
	record["captain"] = {
		"name": str(rdef["name"]),
		"personality": str(rdef["personality"]),
		"character_id": char_id,
		"battles": 0,
		"casualty": "",
	}
	var entourage: Dictionary = rdef.get("entourage", {})
	if not entourage.is_empty():
		var officers: Dictionary = record.get("officers", {})
		for e_role in entourage.keys():
			var eg := str(entourage[e_role])
			var staff := CampaignStateType.new_officer(eg)
			staff["traits"] = OfficerTraitsType.roll_starting_traits(str(e_role), eg, damage_rng)
			staff["traits_rolled"] = true
			officers[str(e_role)] = staff
		record["officers"] = officers
	var s_obj := _ship_for_key(key)
	_log("[color=#ffd27a]%s %s appointed to command %s (%d req). Perk: %s.[/color]" % [
		_captain_rank(s_obj, friendlies), str(rdef["name"]), str(s_obj.get("name", key)), cost, str(rdef["perk"])])
	campaign.save()
	wardroom_changed = true
	_refresh_wardroom()


func _on_wardroom_closed() -> void:
	if not wardroom_changed:
		return
	wardroom_changed = false
	if state == "plan" and turn <= 1:
		_new_game()
		_log("[color=green]Wardroom changes take effect: the battle has restarted with the new officers.[/color]")
	else:
		_log("Wardroom changes saved. They take effect next battle.")


# ---------- officer and crew grades (D1.1) ----------

const GRADE_ROLES := ["TAC", "EWO", "ATO", "HELM", "ENG", "CREW"]
const GRADE_NAMES := {"POOR": "Poor", "AVG": "Average", "VETERAN": "Veteran", "ELITE": "Elite"}


func _grade(s: Dictionary, role: String) -> String:
	return str(s.get("grades", {}).get(role, "AVG"))


# D1.12: roll 2d10- once per role. 0 on odd dice = Poor, 8 = Veteran, 9 = Elite, else Average.
func _roll_one_grade() -> String:
	var a := randi_range(0, 9)
	var b := randi_range(0, 9)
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
	var roll := randi_range(1, 10)
	var passed := roll <= need
	if passed:
		_xp(s, "CREW", 1)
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
				s["coast"] = true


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


func _step_ship(s: Dictionary, dt: float) -> void:
	# Turn rate falls as speed rises: changing course at speed takes longer.
	var speed: float = s["vel"].length()
	var turn_rate: float = (deg_to_rad(BASE_TURN_DEG) * _pivot_fraction(s)) / (1.0 + speed / SPEED_KNEE)
	var diff: float = wrapf(s["plan_facing"] - s["facing"], -PI, PI)
	var step_turn: float = turn_rate * dt
	# Build 89: a dark ship has no drive to turn with; it holds its heading until the drive is lit.
	if not StealthType.drive_on(s, game_time):
		step_turn = 0.0
	s["facing"] = wrapf(s["facing"] + clampf(diff, -step_turn, step_turn), -PI, PI)
	# Throttle sets a target speed (plan_thrust x max_speed) along the facing. Acceleration limits how fast it is reached.
	# Silent running (and going loud) holds the drive to a share of top speed and acceleration.
	var quiet_factor := _drive_factor(s)
	var ot_factor := EngineeringOpsType.overthrust_factor(s, _grade(s, "ENG")) if quiet_factor >= 0.99 else 1.0
	var drive_fraction := _remaining_impeller_fraction(s) * quiet_factor * ot_factor
	var target_speed: float = minf(float(s["plan_thrust"]), quiet_factor) * float(s["max_speed"]) * ot_factor
	if not bool(s.get("coast", false)) and quiet_factor > 0.0:
		s["vel"] = ShipMotionType.next_velocity(s["vel"], float(s["facing"]), target_speed, float(s["max_accel"]) * drive_fraction * dt)
	s["pos"] += s["vel"] * dt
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
	s["wedge_roll_left"] = WEDGE_ROLL_BASE / float(rating) * float(HELM_ROLL_TIME.get(_grade(s, "HELM"), 1.0)) * OfficerTraitsType.helm_roll_mult(s) * (1.15 if _is_tired(s) else 1.0)
	_xp(s, "HELM", 1)
	var where := "level (both sidewalls up)" if side == "" else "over its %s broadside" % side
	var helm := _grade(s, "HELM")
	var helm_note := "" if helm == "AVG" else " (%s helm)" % GRADE_NAMES.get(helm, helm)
	_log("%s rolls to put its wedge %s; %.1f s%s." % [_shown_name(s), where, float(s["wedge_roll_left"]), helm_note])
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
	_log("[color=#ffd27a]%s: Emergency Overthrust %s (+%d%% drive, %d%% burnout risk at cycle end).[/color]" % [
		_ship_names(ships), "ENGAGED" if on else "cancelled",
		roundi((EngineeringOpsType.overthrust_factor(ships[0], _grade(ships[0], "ENG")) - 1.0) * 100.0) if on else 0,
		EngineeringOpsType.overthrust_burnout_chance(_grade(ships[0], "ENG"))])
	_update_status()
	queue_redraw()


func _toggle_drive_priority() -> void:
	var ships := _posture_ships()
	if ships.is_empty():
		return
	var on := not bool(ships[0].get("eng_priority_drive", false))
	for ship in ships:
		ship["eng_priority_drive"] = on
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
		elif order_kind != "none" and str(ship.get("auto_wedge", "manual")) == "manual":
			ship["auto_wedge"] = str(ship.get("standing_posture", "balanced"))
	var label := str({"none": "Manual", "engage": "Engage target", "screen": "Screen flagship", "standoff": "Stand off"}.get(order_kind, order_kind))
	_log("[color=#9fd8ff]%s standing order: %s.[/color]" % [_ship_names(ships), label])
	_update_status()


# Build 96: unified auto-defense wedge roll logic shared by AI ships and player ships with an auto-wedge posture.
func _auto_wedge_ship(ship: Dictionary, posture: String) -> void:
	if not bool(ship["alive"]) or float(ship.get("wedge_roll_left", 0.0)) > 0.0 or StealthType.active(ship):
		return
	var spec := DefenseResolverType.wedge_thresholds(posture)
	if not bool(spec.get("enabled", false)):
		return
	var max_r := float(spec["range"])
	var min_n := int(spec["min_salvo"])
	var ship_hostile := _is_hostile(ship)
	var sid := str(ship["id"])
	var threat_side := ""
	var nearest := max_r
	for m in missiles:
		if m["dead"] or bool(m.get("lost", false)) or (_is_hostile_salvo(m) == ship_hostile):
			continue
		if not ship_hostile and not _detected(m):
			continue
		if str((m["target"] as Dictionary).get("id", "")) != sid or int(m["n"]) < min_n:
			continue
		var d: float = Vector2(m["pos"]).distance_to(Vector2(ship["pos"]))
		if d > nearest:
			continue
		var side := str(DamageResolverType.SIDE_FOR_MOUNT.get(DamageResolverType.facing_mount(ship, Vector2(m["pos"])), ""))
		if side == "port" or side == "starboard":
			nearest = d
			threat_side = side
	if threat_side == "" and str(ship.get("wedge_side", "")) != "":
		# Keep the wedge up while any threat salvo is still inbound inside range.
		for m in missiles:
			if m["dead"] or bool(m.get("lost", false)) or (_is_hostile_salvo(m) == ship_hostile):
				continue
			if not ship_hostile and not _detected(m):
				continue
			if str((m["target"] as Dictionary).get("id", "")) == sid and Vector2(m["pos"]).distance_to(Vector2(ship["pos"])) <= max_r:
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
	for s in friendlies:
		if not bool(s["alive"]) or bool(s.get("withdrawing", false)) or StealthType.active(s):
			continue
		var order_kind := str(s.get("standing_order", "none"))
		if order_kind == "none":
			continue
		var target := _target_of(s)
		var posture := str(s.get("standing_posture", "balanced"))
		var in_form := not _formation_of(s).is_empty()
		var is_guide := in_form and str(_formation_guide(s).get("id", "")) == str(s["id"])
		var free_helm: bool = not s.has("dest") and (not in_form or is_guide)
		if order_kind == "screen":
			var ward := _escort_partner(s)
			if not ward.is_empty() and bool(ward["alive"]) and not s.has("dest"):
				if in_form:
					_leave_formation(s)
				var threat := _nearest_held(ward)
				var toward := (Vector2(threat["pos"]) - Vector2(ward["pos"])).normalized() if not threat.is_empty() else Vector2.RIGHT.rotated(float(ward["facing"]))
				var station: Vector2 = Vector2(ward["pos"]) + toward * 2.4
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
	if link_groups.is_empty():
		return
	var by_link := {}
	for m in missiles:
		if bool(m["dead"]):
			continue
		var lid := int(m.get("link_id", 0))
		if lid > 0 and not bool(m.get("link_merged", false)):
			if not by_link.has(lid):
				by_link[lid] = []
			(by_link[lid] as Array).append(m)
	for lid in link_groups.keys():
		var grp: Dictionary = link_groups[lid]
		if bool(grp.get("merged", false)):
			continue
		var members: Array = by_link.get(lid, [])
		if members.is_empty():
			continue
		var rv: Vector2 = grp["rv"]
		var waiting_count := 0
		for m in members:
			if bool(m.get("rv_waiting", false)):
				# Hold near RV on drift velocity without burning powered endurance.
				m["pos"] = Vector2(m["pos"]) + Vector2(m["vel"]) * dt
				waiting_count += 1
				continue
			var to_rv := rv - Vector2(m["pos"])
			var d_rv := to_rv.length()
			if d_rv <= LINK_RV_RADIUS:
				m["rv_waiting"] = true
				m["powered"] = false
				m["vel"] = Vector2(m.get("drift_velocity", Vector2.ZERO))
				if float(grp.get("arrived_at", -1.0)) < 0.0:
					grp["arrived_at"] = game_time
				waiting_count += 1
			else:
				var spd := BALLISTIC_LAUNCH_SPEED if bool(grp.get("ballistic", false)) else MISSILE_SPEED
				var step_vel := Vector2(m.get("drift_velocity", Vector2.ZERO)) + to_rv.normalized() * spd
				m["vel"] = step_vel
				m["pos"] = Vector2(m["pos"]) + step_vel * dt
				if not bool(grp.get("ballistic", false)):
					m["powered_seconds_remaining"] = maxf(0.0, float(m.get("powered_seconds_remaining", 0.0)) - dt)
		var expected := int(grp.get("expected", members.size()))
		var arrived_at := float(grp.get("arrived_at", -1.0))
		var timed_out := arrived_at >= 0.0 and (game_time - arrived_at >= LINK_RV_TIMEOUT)
		var pending_queued := 0
		if str(grp.get("side", "friendly")) == "hostile":
			for h_ship in hostiles:
				if not bool(h_ship["alive"]):
					continue
				for h_ord in h_ship.get("ai_fire_plan", []):
					if not bool(h_ord.get("fired", false)) and int(h_ord.get("link_id", 0)) == int(lid):
						pending_queued += 1
		else:
			for q in queue:
				if int(q.get("link_id", 0)) == int(lid):
					pending_queued += 1
		var ready_to_merge := (waiting_count >= expected and expected > 0) or (waiting_count >= members.size() and pending_queued == 0) or (timed_out and waiting_count > 0)
		if not ready_to_merge:
			continue
		grp["merged"] = true
		# Merge all surviving members into the largest/lead salvo.
		members.sort_custom(func(a, b) -> bool: return int(a["n"]) > int(b["n"]))
		var master: Dictionary = members[0]
		var total_n := 0
		var total_init := 0
		var mql_weighted := 0.0
		var size_weighted := 0.0
		var min_endur := float(master.get("powered_seconds_remaining", 30.0))
		var avg_pos := Vector2.ZERO
		var ship_names := PackedStringArray()
		for idx in range(members.size()):
			var sub: Dictionary = members[idx]
			var sn := int(sub["n"])
			total_n += sn
			total_init += int(sub.get("n_initial", sn))
			mql_weighted += float(int(sub["mql"])) * float(sn)
			size_weighted += float(int(sub["size"])) * float(sn)
			min_endur = minf(min_endur, float(sub.get("powered_seconds_remaining", min_endur)))
			avg_pos += Vector2(sub["pos"]) * float(sn)
			var oname := str(sub.get("owner", ""))
			if oname != "" and not ship_names.has(oname):
				ship_names.append(oname)
			if idx > 0:
				sub["dead"] = true
				sub["link_merged"] = true
		if total_n > 0:
			master["pos"] = avg_pos / float(total_n)
			master["n"] = total_n
			master["n_initial"] = total_init
			master["mql"] = maxi(1, roundi(mql_weighted / float(total_n)))
			master["size"] = maxi(1, roundi(size_weighted / float(total_n)))
			master["powered_seconds_remaining"] = min_endur
		master["link_merged"] = true
		master["rv_waiting"] = false
		master["linked"] = members.size() > 1
		if ship_names.size() > 1:
			master["owner"] = "%s (+%d linked)" % [ship_names[0], ship_names.size() - 1]
		var tgt: Dictionary = master["target"]
		var dir_to_tgt := (Vector2(tgt["pos"]) - Vector2(master["pos"])).normalized()
		if bool(grp.get("ballistic", false)) and game_time < float(master.get("activation_time", 0.0)):
			master["powered"] = false
			master["vel"] = Vector2(master.get("drift_velocity", Vector2.ZERO)) + dir_to_tgt * BALLISTIC_LAUNCH_SPEED
		else:
			master["powered"] = true
			master["vel"] = Vector2(master.get("drift_velocity", Vector2.ZERO)) + dir_to_tgt * MISSILE_SPEED
		var is_hostile_link := _is_hostile_salvo(master)
		_record_event("salvo_linked", {"salvo_id": int(master["id"]), "count": int(master["n"]), "ships": ship_names.size(), "target_id": str(tgt.get("id", "")), "side": "hostile" if is_hostile_link else "friendly"})
		if not is_hostile_link:
			_log("[color=#80f0ff]Linked salvo #%d formed at rendezvous: %d missiles from %d ship%s (%s) heading for %s (MQL %d).[/color]" % [
				int(master["id"]), int(master["n"]), ship_names.size(), "" if ship_names.size() == 1 else "s", ", ".join(ship_names), _shown_name(tgt), int(master["mql"])])
		elif _detected(master):
			_log("[color=#ff9070]Enemy linked salvo #%d merges at rendezvous: %d missiles from %d ships bearing down on %s![/color]" % [
				int(master["id"]), int(master["n"]), ship_names.size(), _shown_name(tgt)])


func _step_missiles(dt: float) -> void:
	_step_linked_rendezvous(dt)
	var keep: Array = []
	for m in missiles:
		if m["dead"]:
			continue
		# Sub-salvos still flying to / waiting at a linked-salvo rendezvous are stepped by _step_linked_rendezvous.
		if int(m.get("link_id", 0)) > 0 and not bool(m.get("link_merged", false)):
			keep.append(m)
			continue
		var prev_pos := Vector2(m["pos"])
		var target: Dictionary = m["target"]
		# Build 81/82: a blind salvo flies to its aim point with its own seekers looking for a ship the
		# whole way (passively while it coasts). At the point it cuts its drive and waits, still looking,
		# for BLIND_LOITER_S; if it finds a ship it lights its drive and homes. Otherwise it is lost.
		if _is_blind_point(target):
			var found := _blind_seek(m)
			if not found.is_empty():
				target = found
			elif not bool(m.get("lost", false)):
				var at_point := Vector2(m["pos"]).distance_to(Vector2(target["pos"])) <= BLIND_ARRIVE
				if bool(m.get("drive_exhausted", false)) or (m.has("blind_loiter_until") and game_time >= float(m["blind_loiter_until"])):
					_blind_lost(m)
				elif at_point and bool(m.get("powered", true)) and not m.has("blind_loiter_until"):
					_blind_loiter(m)
			if bool(m.get("lost", false)):
				if _drift_lost_salvo(m, dt):
					var stray := _ballistic_hit_ship(m, prev_pos, Vector2(m["pos"]))
					if not stray.is_empty():
						m["target"] = stray
						_log("[color=yellow]Ballistic salvo #%d crosses %s's path and impacts![/color]" % [int(m["id"]), _shown_name(stray)])
						_resolve_salvo(m)
						continue
					keep.append(m)
				continue
		# Build 84: the turn-away order from a boarding craft has reached this salvo: it leaves the ship
		# whose Marines are aboard and finds another target (_retarget_salvo skips that ship), or drifts.
		if m.has("turn_away_t") and game_time >= float(m["turn_away_t"]) and not bool(m.get("lost", false)) \
				and _boarders_aboard(target, "hostile" if _is_hostile_salvo(m) else "friendly"):
			m.erase("turn_away_t")
			_record_event("salvo_turned_away", {"salvo_id": int(m["id"]), "ship_id": str(target.get("id", ""))})
			target = _retarget_salvo(m)
			if bool(m.get("lost", false)):
				if _drift_lost_salvo(m, dt):
					var stray2 := _ballistic_hit_ship(m, prev_pos, Vector2(m["pos"]))
					if not stray2.is_empty():
						m["target"] = stray2
						_log("[color=yellow]Ballistic salvo #%d crosses %s's path and impacts![/color]" % [int(m["id"]), _shown_name(stray2)])
						_resolve_salvo(m)
						continue
					keep.append(m)
				continue
		# Build 131: Universal Surrender Beacon — a struck target stays a target until its direct
		# light-speed surrender beacon reaches the salvo; on receipt, retarget or self-destruct.
		var homing_on_hulk: bool = not target.is_empty() and _is_hulk(target) and game_time < float(m.get("recall_t", INF))
		if (target.is_empty() or not bool(target.get("alive", false))) and not homing_on_hulk:
			var from_beacon: bool = bool(m.get("surrender_beacon", false))
			if from_beacon:
				m.erase("surrender_beacon")
				m.erase("recall_t")
			# Build 66 / 131: the target is gone. Find another in reach, self-destruct (beacon), or drift ballistically.
			if not bool(m.get("lost", false)):
				target = _retarget_salvo(m)
			if from_beacon and (target.is_empty() or bool(m.get("lost", false))):
				m["dead"] = true
				flash.append({"pos": Vector2(m["pos"]), "text": "SELF-DESTRUCT", "age": 0.0})
				_record_event("missile_self_destruct", {"salvo_id": int(m["id"]), "reason": "surrender_beacon_no_target"})
				_log("[color=#fff38c]Salvo #%d receives the universal surrender beacon with no remaining hostile targets and self-destructs safely.[/color]" % int(m["id"]))
				continue
			if bool(m.get("lost", false)):
				if _drift_lost_salvo(m, dt):
					var stray3 := _ballistic_hit_ship(m, prev_pos, Vector2(m["pos"]))
					if not stray3.is_empty():
						m["target"] = stray3
						_log("[color=yellow]Ballistic salvo #%d crosses %s's path and impacts![/color]" % [int(m["id"]), _shown_name(stray3)])
						_resolve_salvo(m)
						continue
					keep.append(m)
				continue
		var step_result := MissileControllerType.step_salvo(
			m, Vector2(target["pos"]), Vector2(target["vel"]), game_time, dt, MISSILE_SPEED, start_range)
		if bool(step_result["activated"]):
			if bool(m.get("retarget_mql", false)):
				# An off-bore salvo lying in wait sets up its attack now, at the current range.
				var src: Dictionary = m["shooter"]
				var r_now := int(round(Vector2(m["pos"]).distance_to(target["pos"])))
				m["mql"] = maxi(1, _launch_mql(src, r_now) - int(src["intel"]))
				m["launch_r"] = r_now
			_record_event("missile_activation", {"salvo_id": int(m["id"]), "target_id": str(target["id"]), "scheduled_time": float(m["activation_time"]), "actual_time": game_time})
			_log("Salvo #%d activates at mission %.2f s (scheduled %.2f) and acquires %s." % [int(m["id"]), game_time, float(m["activation_time"]), _shown_name(target)])
		if bool(step_result["exhausted"]):
			var dist := float(step_result["dist"])
			_record_event("missile_drive_exhausted", {"salvo_id": int(m["id"]), "target_id": str(target["id"]), "distance": dist})
			_log("[color=orange]Salvo #%d exhausts powered endurance %.1f units from %s and continues ballistically on its course.[/color]" % [int(m["id"]), dist, _shown_name(target)])
		# Build 99 (Option B): EW / Jammer salvos detonate their EM interference warhead 14 hexes from target.
		if str(m.get("missile_type", "standard")) == "ew" and bool(m.get("powered", true)) and not _is_blind_point(target) and float(step_result["dist"]) <= MissileTypesType.EW_BURST_RANGE:
			_detonate_ew_salvo(m)
			continue
		var outcome := str(step_result["outcome"])
		if outcome == "impact" and _is_blind_point(target):
			# A coasting blind salvo drifted through its aim point: there is nothing there to hit.
			_blind_lost(m)
			keep.append(m)
			continue
		if outcome == "impact":
			_resolve_salvo(m)
			continue
		# Build 93: exhausted ballistic missiles keep flying along their course until they hit any ship or leave the map.
		if bool(m.get("drive_exhausted", false)):
			var hit_any := _ballistic_hit_ship(m, prev_pos, Vector2(m["pos"]))
			if not hit_any.is_empty():
				m["target"] = hit_any
				if str(hit_any["id"]) != str(target.get("id", "")):
					_log("[color=yellow]Exhausted ballistic salvo #%d strikes %s along its course![/color]" % [int(m["id"]), _shown_name(hit_any)])
				_resolve_salvo(m)
				continue
			if withdraw_ops.edge_margin(Vector2(m["pos"])) < 0.0:
				continue
		if outcome == "drop":
			continue
		# Build 91: unthreatened allied ships fire point defense at enemy salvos passing within reach.
		if not bool(m.get("probe", false)) and not bool(m.get("lost", false)) and not _is_blind_point(target):
			_screen_passing_salvo(m)
			if bool(m["dead"]):
				continue
		keep.append(m)
	missiles = keep
	salvo_index.clear()
	for km in keep:
		salvo_index[int(km["id"])] = km


# ---------- strike notices (Build 77, HOUSE, owner's idea 2026-12-05) ----------
# When a ship strikes, she signals it. The message reaches the other side's flagship at light speed;
# the flagship then orders every salvo of its side still flying at her to find another target, and
# that order also travels at light speed, to each salvo. Until its order arrives a salvo keeps
# homing on the hulk, and can still hit it (a struck ship doesn't defend). On the order it turns on
# the nearest enemy its drive can reach (+2 MQL), or cuts its drive and drifts (_retarget_salvo).

const STRIKE_NOTICE_COL := Color(1.0, 0.95, 0.55)


func _salvos_at(target_id: String, side: String) -> Array:
	var out: Array = []
	for m in missiles:
		if m["dead"] or bool(m.get("lost", false)) or bool(m.get("probe", false)):
			continue
		if ("hostile" if _is_hostile_salvo(m) else "friendly") != side:
			continue
		if str((m["target"] as Dictionary).get("id", "")) == target_id and not m.has("recall_t"):
			out.append(m)
	return out


# ---------- missile retargeting (Build 66, section 6e item 3) ----------

const RETARGET_MQL_PENALTY := 2   # HOUSE: a salvo that loses its target and finds another is worse at it (like off-bore)
const RETARGET_MQL_PER_HEXES := 10.0  # Build 79 (owner): plus 1 MQL for every this many hexes to the new target
const LOST_SALVO_DROP_S := 120.0  # HOUSE: a salvo drifting with no target is dropped after this long


# Build 79: the MQL penalty for turning on a new target this far away.
func _retarget_penalty(distance: float) -> int:
	return RETARGET_MQL_PENALTY + int(floor(distance / RETARGET_MQL_PER_HEXES))

# A salvo's target has died or struck. It turns on the nearest enemy of its launching side that its
# remaining drive can reach. A salvo whose drive is spent, or that finds nothing in reach, cuts its
# drive and drifts on along its course ("lost"). Returns the new target, or {} when lost.
func _retarget_salvo(m: Dictionary) -> Dictionary:
	var old: Dictionary = m["target"]
	var shooter: Dictionary = m["shooter"]
	var exhausted := bool(m.get("drive_exhausted", false))
	var available := 0.0
	if not exhausted:
		available = float(m.get("powered_seconds_remaining", 0.0)) if bool(m.get("powered", true)) else float(m.get("powered_seconds_max", 0.0))
	var best := {}
	var best_d := INF
	if available > 0.0:
		for e in _enemies_of(shooter):
			if not bool(e["alive"]):
				continue
			var d := Vector2(m["pos"]).distance_to(Vector2(e["pos"]))
			if d < best_d and MissileControllerType.can_reach(d, available, MISSILE_SPEED):
				best_d = d
				best = e
	if not best.is_empty():
		var penalty := _retarget_penalty(best_d)
		m["target"] = best
		m["mql"] = int(m["mql"]) + penalty
		m["retargeted"] = int(m.get("retargeted", 0)) + 1
		_record_event("missile_retarget", {"salvo_id": int(m["id"]), "old_target_id": str(old.get("id", "")), "target_id": str(best["id"]), "distance": best_d})
		if _is_hostile_salvo(m):
			_log("[color=yellow]Enemy salvo #%d (%d missiles) loses %s and turns on %s, %d hexes away (MQL %d).[/color]" % [int(m["id"]), int(m["n"]), _shown_name(old), _shown_name(best), int(round(best_d)), int(m["mql"])])
		else:
			_log("Salvo #%d (%d missiles) loses %s and turns on %s, %d hexes away (MQL %d, +%d for the new target)." % [int(m["id"]), int(m["n"]), _shown_name(old), _shown_name(best), int(round(best_d)), int(m["mql"]), penalty])
		return best
	m["lost"] = true
	m["lost_at"] = game_time
	if bool(m.get("powered", true)):
		m["powered"] = false
		m["drive_exhausted"] = true
		m["powered_seconds_remaining"] = 0.0
	_record_event("missile_lost", {"salvo_id": int(m["id"]), "old_target_id": str(old.get("id", ""))})
	if not _is_hostile_salvo(m):
		_log("[color=gray]Salvo #%d loses %s with nothing else in reach; it cuts its drive and drifts on ballistically.[/color]" % [int(m["id"]), _shown_name(old)])
	return {}


# Build 93: a lost or exhausted ballistic salvo coasts along its course until it hits a ship or leaves the map.
func _drift_lost_salvo(m: Dictionary, dt: float) -> bool:
	m["pos"] = Vector2(m["pos"]) + Vector2(m["vel"]) * dt
	return withdraw_ops.edge_margin(Vector2(m["pos"])) >= 0.0


func _finish_cycle() -> void:
	_log_formation_status()
	cycle_event_log.finish(_battle_snapshot())
	replay_history.append(cycle_event_log)
	if replay_cycle_option != null:
		if replay_history.size() == 1:
			replay_cycle_option.clear()
		replay_cycle_option.add_item("Cycle %d" % int(cycle_event_log.cycle_number))
		replay_cycle_option.select(replay_history.size() - 1)
		replay_cycle_option.disabled = false
	_export_replay_debug(cycle_event_log)
	_log("[color=gray]Recorded %s.[/color]" % cycle_event_log.summary())
	for s in fleet:
		engineering_ops._resolve_overthrust_burnout(s)
		_damage_control(s)
		_update_stamina(s)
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
	if pod_ops != null:
		pod_ops.on_cycle_end(CYCLE_SECONDS)
	QShipOpsType.tick_cycle_end(fleet)
	for s in hostiles:
		strike_ops._ai_consider_surrender(s)
	strike_ops._ai_consider_fleet_surrender()
	if scenario_rt != null:
		scenario_rt.on_cycle_end()
	if battle_end_pending:
		_end_game()
	else:
		state = "plan"
		turn += 1
		_log("[b]Turn %d: planning.[/b] Range %d." % [turn, _range()])
		time_slider.value = 0.0
		_sync_launch_spin(_current_launch_capacity(), launch_spin_auto_full)
		# Refresh the controls for the new planning phase (the Pulse button stayed greyed out without this).
		_update_status()


func _end_game() -> void:
	if not bool(battle_saved):
		battle_saved = true
		call_deferred("_campaign_after_battle")
	state = "over"
	commit_btn.disabled = true
	launch_btn.disabled = true
	boarding_ops._secure_boardings()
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
		_show_strategic_after_action_modal()
		_log("[color=#66ff99][b]Strategic engagement complete! Use the After-Action Report or top-center Return button to apply outcomes on the Star Map.[/b][/color]")
	_log("[color=yellow]Battle complete. Select any recorded cycle and choose Review battle cycle.[/color]")
	_update_status()
	queue_redraw()


# ---------- countermissiles ----------

func _find_salvo(id: int) -> Dictionary:
	if id < 0:
		return {}
	if salvo_index.has(id):
		var cached: Dictionary = salvo_index[id]
		if cached.is_empty() or bool(cached.get("dead", false)):
			return {}
		return cached
	for m in missiles:
		if int(m["id"]) == id and not bool(m["dead"]):
			salvo_index[id] = m
			return m
	return {}


# Why a ship can't launch countermissiles at a salvo right now, or "" if it can.
func _cm_blocker(ship: Dictionary, salvo: Dictionary) -> String:
	if not bool(ship["alive"]):
		return "destroyed"
	if float(ship.get("cm_ready_at", 0.0)) > game_time:
		return "launchers cycling, %.1f s" % (float(ship["cm_ready_at"]) - game_time)
	if _caught_by_surprise(ship, salvo):
		return "caught at ease by surprise"
	if DamageResolverType.is_wedge_hit(ship, Vector2(salvo["pos"])):
		return "salvo is on its wedge side"
	if int(ship["cm_magazine"]) < _cm_cost(int(cm_spin.value)):
		return "only %d CMs left" % int(ship["cm_magazine"])
	return ""


# ---------- automatic countermissiles ----------

const CM_POSTURES := DefenseResolverType.CM_POSTURES
const AUTO_CM_RANGE := DefenseResolverType.AUTO_CM_RANGE


# Each cycle step (Build 70): every friendly ship on an automatic posture whose launchers are ready
# picks the most threatening salvo it may engage (combat/cm_planner.gd) and sizes its array to it.
# A salvo may be engaged by several ships, and by the same ship again later if missiles still leak.
func _auto_cm_respond() -> void:
	for ship in _friendly_ships():
		var posture := str(ship.get("cm_posture", "manual"))
		if posture == "manual" or not bool(ship["alive"]):
			continue
		if not StealthType.defenses_on(ship, game_time):
			continue   # Build 89: dark or still waking, its countermissiles are off
		if float(ship.get("cm_ready_at", 0.0)) > game_time:
			continue
		var options := _cm_options(ship, bool(ship.get("cm_cover", false)), "")
		if options.is_empty():
			continue
		var cands: Array = []
		for opt in options:
			cands.append({"leakers": opt["leakers"], "eta": opt["eta"], "self": opt["self"]})
		var pick := CmPlannerType.pick(cands)
		if pick < 0:
			continue
		var o: Dictionary = options[pick]
		var m: Dictionary = o["salvo"]
		var sid := str(ship["id"])
		if _manual_cm_queued(ship, int(m["id"])):
			continue
		if not bool(m.get("auto_cm_checked_%s" % sid, false)):
			m["auto_cm_checked_%s" % sid] = true
			var slip := _crew_fumble(ship, "ATO", "the countermissile launch against salvo #%d" % int(m["id"]))
			if slip == "fail":
				m["auto_cm_skip_%s" % sid] = true
				continue
			if slip.begins_with("delay:"):
				ship["cm_ready_at"] = maxf(float(ship.get("cm_ready_at", 0.0)), game_time + float(slip.trim_prefix("delay:")))
				continue
		var share := _cm_share_for(ship, m, posture, float(o["leakers"]))
		if share <= 0:
			if not bool(m.get("auto_cm_short_%s" % sid, false)):
				m["auto_cm_short_%s" % sid] = true
				_log("%s holds its last %d countermissiles in reserve against salvo #%d." % [_shown_name(ship), int(ship["cm_magazine"]), int(m["id"])])
			continue
		var cm_mode := "screen CM" if bool(o.get("screen", false)) else "auto CM"
		_log("%s (%s, %s): engages salvo #%d at %s, about %.0f of %d missiles expected to leak past ECM and PD, %d hexes and %.0f s out." % [
			ship["name"], cm_mode, posture, int(m["id"]), (m["target"] as Dictionary).get("name", "?"), float(o["leakers"]), int(m["n"]),
			int(round(Vector2(m["pos"]).distance_to(Vector2(ship["pos"])))), float(o["eta"])])
		_launch_cm(ship, m, share)


# Build 105: precompute per-tick threat flags & in-flight CM expected kills in O(M + C) once per tick,
# eliminating O(S^2 * M^2) redundant scans during 12v12 brawls with 100+ salvos in flight.
func _refresh_tick_defense_caches() -> void:
	tick_cm_kills_by_salvo.clear()
	tick_queued_leakers.clear()
	tick_threat_auto_cm.clear()
	tick_threat_screen_pd.clear()
	for cm in cms:
		if bool(cm["alive"]):
			var csid := int(cm["salvo_id"])
			tick_cm_kills_by_salvo[csid] = float(tick_cm_kills_by_salvo.get(csid, 0.0)) + float(cm.get("expected", 0.0))
	var auto_r_sq := AUTO_CM_RANGE * AUTO_CM_RANGE
	var scr_r_sq := SCREEN_SELF_THREAT_RANGE * SCREEN_SELF_THREAT_RANGE
	for m in missiles:
		if m["dead"] or bool(m.get("lost", false)) or bool(m.get("probe", false)):
			continue
		var target: Dictionary = m["target"]
		if _is_blind_point(target) or not bool(target.get("alive", false)):
			continue
		var target_hostile := _is_hostile(target)
		if _is_hostile_salvo(m) == target_hostile:
			continue
		if not target_hostile and not m.has("detected_at"):
			continue
		var d_sq := Vector2(m["pos"]).distance_squared_to(Vector2(target["pos"]))
		var tid := str(target["id"])
		if d_sq <= auto_r_sq:
			tick_threat_auto_cm[tid] = true
		if d_sq <= scr_r_sq:
			tick_threat_screen_pd[tid] = true
	tick_caches_valid = true


# Build 91 / Build 105: true when any tracked enemy salvo is aimed directly at `ship` within `max_range` hexes.
func _ship_under_threat(ship: Dictionary, max_range: float) -> bool:
	var sid := str(ship.get("id", ""))
	if tick_caches_valid:
		if is_equal_approx(max_range, AUTO_CM_RANGE):
			return tick_threat_auto_cm.has(sid)
		if is_equal_approx(max_range, SCREEN_SELF_THREAT_RANGE):
			return tick_threat_screen_pd.has(sid)
	var hostile_ship := _is_hostile(ship)
	var r_sq := max_range * max_range
	for m in missiles:
		if m["dead"] or bool(m.get("lost", false)) or bool(m.get("probe", false)):
			continue
		if _is_hostile_salvo(m) == hostile_ship:
			continue
		var target: Dictionary = m["target"]
		if _is_blind_point(target) or str(target.get("id", "")) != sid:
			continue
		if not hostile_ship and not m.has("detected_at"):
			continue
		if Vector2(m["pos"]).distance_squared_to(Vector2(ship["pos"])) <= r_sq:
			return true
	return false


# Incoming salvos a ship may engage now, with the numbers the planner needs.
# Build 91 (owner): a ship not under threat itself also screens nearby allies by engaging enemy
# salvos aimed at allies that pass within AUTO_CM_RANGE, even without "Cover escorts" ticked.
func _cm_options(ship: Dictionary, cover: bool, ward_id: String) -> Array:
	var out: Array = []
	var queue_leakers := {}
	var sid := str(ship["id"])
	var hostile_ship := _is_hostile(ship)
	var self_threatened := _ship_under_threat(ship, AUTO_CM_RANGE)
	for m in missiles:
		if m["dead"] or bool(m.get("lost", false)) or bool(m.get("probe", false)):
			continue
		if _is_hostile_salvo(m) == hostile_ship:
			continue   # our own side's salvo
		if bool(m.get("auto_cm_skip_%s" % sid, false)):
			continue
		var target: Dictionary = m["target"]
		if _is_blind_point(target):
			continue   # Build 81: a blind salvo threatens no ship until its seekers find one
		var tid := str(target.get("id", ""))
		var aimed_self := tid == sid
		var screening := (not aimed_self) and (not cover) and (tid != ward_id) and (not self_threatened)
		if not aimed_self and not cover and tid != ward_id and not screening:
			continue
		if not bool(target.get("alive", false)):
			continue
		if Vector2(m["pos"]).distance_to(Vector2(ship["pos"])) > AUTO_CM_RANGE:
			continue
		if not hostile_ship:
			if not m.has("detected_at"):
				continue
			if game_time - float(m["detected_at"]) < DefenseResolverType.cm_lock_time(ship, bool(m.get("powered", true)), _grade(ship, "ATO"), _alert_mod(ship), _has_trait(ship, "hawkeye"), OfficerTraitsType.ato_lock_mod(ship)):
				continue
			if game_time < float(m.get("auto_cm_wait_%s" % sid, 0.0)):
				continue
		if _caught_by_surprise(ship, m) or DamageResolverType.is_wedge_hit(ship, Vector2(m["pos"])):
			continue
		# Build 87/91: leakers are judged with every salvo aimed at the ship in arrival order, using
		# the facing mount's SITS pd_track value and per-mount PD cooldown.
		var ql_map: Dictionary = tick_queued_leakers if tick_caches_valid else queue_leakers
		if not ql_map.has(tid):
			ql_map[tid] = _queued_leakers(target)
		var leakers := float((ql_map[tid] as Dictionary).get(int(m["id"]), 0.0))
		if leakers <= 0.0:
			continue
		var speed := maxf(1.0, Vector2(m.get("vel", Vector2.ZERO)).length())
		var eta := Vector2(m["pos"]).distance_to(Vector2(target["pos"])) / speed
		out.append({"salvo": m, "leakers": leakers, "eta": eta, "self": aimed_self, "screen": screening})
	return out


# Missiles of a salvo (with `left` still flying) expected to get past the target's ECM and facing
# mount point defense at the typical 2d10- roll (3), as in the planning estimate.
func _terminal_leakers(m: Dictionary, target: Dictionary, left: float) -> float:
	var n := int(round(left))
	if n <= 0:
		return 0.0
	var mql := int(m["mql"])
	var from_point := Vector2(m["pos"])
	var on_wedge := DamageResolverType.is_wedge_hit(target, from_point)
	var ecm_str := DefenseResolverType.ecm_strength(target, _grade(target, "EWO"), _alert_mod(target))
	n -= DefenseResolverType.ecm_kills(ecm_rows, n, mql + 3 + (12 if on_wedge else ecm_str))
	var pd_mount := DefenseResolverType.pd_mount_for(target, from_point, on_wedge)
	var pd_power := DefenseResolverType.mount_pd_power(target, pd_mount, _grade(target, "ATO"))
	if pd_power > 0.0:
		pd_power += maxf(0.0, float(_active_admiral_for(target).get("pd_bonus", 0.0)))
	var pd_kills := DefenseResolverType.active_kills(active_rows, n, pd_power, mql + 3 + _alert_mod(target))
	n -= floori(float(pd_kills) / 2.0) if on_wedge else pd_kills
	return float(maxi(0, n))


# Build 87/91: walks every salvo aimed at `target` in arrival order, spending the ship's ECM window
# and each facing mount's SITS pd_track cooldown as the real resolution does, returning {salvo id: leakers}.
func _queued_leakers(target: Dictionary) -> Dictionary:
	var inbound: Array = []
	for m in missiles:
		if m["dead"] or bool(m.get("lost", false)) or bool(m.get("probe", false)):
			continue
		if _is_hostile_salvo(m) == _is_hostile(target):
			continue
		if str((m["target"] as Dictionary).get("id", "")) != str(target["id"]):
			continue
		var left := int(round(maxf(0.0, float(m["n"]) - _cm_in_flight_kills(int(m["id"])))))
		if left <= 0:
			continue
		var speed := maxf(1.0, Vector2(m.get("vel", Vector2.ZERO)).length())
		inbound.append({"m": m, "left": left, "eta": Vector2(m["pos"]).distance_to(Vector2(target["pos"])) / speed})
	inbound.sort_custom(func(a, b) -> bool: return float(a["eta"]) < float(b["eta"]))
	var ecm_boxes_left: int = (target.get("data", {}).get("defenses_ship", {}).get("ecm_track", []) as Array).size() - int(DamageResolverType.ensure_state(target).defense_box_losses("ecm_track"))
	var ecm_str := DefenseResolverType.ecm_strength(target, _grade(target, "EWO"), _alert_mod(target))
	var ecm_hits_t: Array = []
	for rec_t in target.get("ecm_recent", []):
		var rel_t := float(rec_t) - game_time
		if rel_t > -DefenseResolverType.ECM_COOLDOWN:
			ecm_hits_t.append(rel_t)
	var ato_grade := _grade(target, "ATO")
	var alert_m := _alert_mod(target)
	var mount_free := {}
	for mname in target.get("data", {}).get("mounts", {}).keys():
		mount_free[str(mname)] = maxf(0.0, DefenseResolverType.mount_pd_ready_at(target, str(mname)) - game_time)
	# Build 89: a dark ship has no ECM or point defense of its own, so escorts should expect it all to leak.
	var def_on := StealthType.defenses_on(target, game_time)
	var out := {}
	for item in inbound:
		var m: Dictionary = item["m"]
		var n := int(item["left"])
		var eta := float(item["eta"])
		var mql := int(m["mql"])
		var from_pt := Vector2(m["pos"])
		var on_wedge := DamageResolverType.is_wedge_hit(target, from_pt)
		if def_on and ecm_boxes_left > 0:
			var sat := 0
			for ht in ecm_hits_t:
				if float(ht) > eta - DefenseResolverType.ECM_COOLDOWN:
					sat += 1
			var eff_ecm := maxi(0, ecm_str - sat)
			n -= DefenseResolverType.ecm_kills(ecm_rows, n, mql + 3 + (12 if on_wedge else eff_ecm))
			ecm_hits_t.append(eta)
		if n > 0 and def_on:
			var pd_mount := DefenseResolverType.pd_mount_for(target, from_pt, on_wedge)
			var pd_power := DefenseResolverType.mount_pd_power(target, pd_mount, ato_grade)
			if pd_power > 0.0:
				pd_power += maxf(0.0, float(_active_admiral_for(target).get("pd_bonus", 0.0)))
			if pd_mount != "" and pd_power > 0.0 and float(mount_free.get(pd_mount, 0.0)) <= eta:
				var kills := DefenseResolverType.active_kills(active_rows, n, pd_power, mql + 3 + alert_m)
				n -= floori(float(kills) / 2.0) if on_wedge else kills
				mount_free[pd_mount] = eta + DefenseResolverType.PD_COOLDOWN
		out[int(m["id"])] = float(maxi(0, n))
	return out


# Expected kills of the countermissiles already on their way to a salvo.
func _cm_in_flight_kills(salvo_id: int) -> float:
	if tick_caches_valid:
		return float(tick_cm_kills_by_salvo.get(salvo_id, 0.0))
	var total := 0.0
	for cm in cms:
		if bool(cm["alive"]) and int(cm["salvo_id"]) == salvo_id:
			total += float(cm.get("expected", 0.0))
	return total


func _sensors_fouled(ship: Dictionary) -> bool:
	return float(ship.get("sensors_fouled_until", -1.0)) > game_time


# Expected kills of this ship's array at a share against a salvo with `left` missiles.
func _cm_expected_kills(ship: Dictionary, m: Dictionary, share: int, left: int) -> float:
	var probable := _cm_probable(ship, float(share)) * CmPlannerType.expected_lock(_grade(ship, "ATO"), _sensors_fouled(ship))
	return float(DefenseResolverType.active_kills(active_rows, left, probable, int(m["mql"]) + 3))


# The share of the array to commit against a salvo: enough for the posture's goal, within the
# posture's cap and the countermissiles above the reserve. 0 = hold.
func _cm_share_for(ship: Dictionary, m: Dictionary, posture: String, leakers: float) -> int:
	var left := int(round(maxf(0.0, float(m["n"]) - _cm_in_flight_kills(int(m["id"])))))
	var kills: Array = []
	var costs: Array = []
	for i in range(10):
		var share := (i + 1) * 10
		kills.append(_cm_expected_kills(ship, m, share, left))
		costs.append(_cm_cost(share))
	var spare := int(ship["cm_magazine"]) - int(ship.get("cm_reserve", 0))
	return CmPlannerType.choose_share(posture, leakers, kills, costs, spare)


# Same checks as the manual blocker, without the size of the manual array setting.
func _cm_blocker_auto(ship: Dictionary, salvo: Dictionary) -> String:
	if float(ship.get("cm_ready_at", 0.0)) > game_time:
		return "cycling"
	if DamageResolverType.is_wedge_hit(ship, Vector2(salvo["pos"])):
		return "wedge"
	return ""


func _manual_cm_queued(ship: Dictionary, salvo_id: int) -> bool:
	for q in queue:
		if q.get("kind") == "cm" and str(q.get("ship_id", "")) == str(ship["id"]) and int(q.get("salvo_id", -1)) == salvo_id:
			return true
	return false


# Pause and prompt only when the targeted ship is on manual countermissiles.
func _needs_manual_prompt(salvo: Dictionary) -> bool:
	var target: Dictionary = salvo["target"]
	return str(target.get("cm_posture", "manual")) == "manual"


func _on_cm_posture_selected(index: int) -> void:
	var posture: String = ["manual", "light", "standard", "heavy"][index]
	for ship in _posture_ships():
		ship["cm_posture"] = posture
		_log("%s countermissile posture: %s%s." % [ship["name"], posture,
			"" if posture == "manual" else " (%d / %d / %d%% of the array for salvos of up to 4 / 5-10 / more)" % CM_POSTURES[posture]])
	_update_status()


func _posture_ships() -> Array:
	var ships: Array = []
	if selected_ship in launch_group and launch_group.size() > 1:
		for key in launch_group:
			ships.append(_ship(str(key)))
	else:
		ships.append(_active_friendly())
	return ships


# Pause for an incoming enemy salvo and select a friendly ship that can answer it.
func _prompt_incoming(salvo: Dictionary, how: String) -> void:
	state = "pause"
	selected_id = int(salvo["id"])
	selection_focus = "salvo"
	var target: Dictionary = salvo["target"]
	var order: Array = [target]
	for f in _friendly_ships():
		if not order.has(f):
			order.append(f)
	var chosen: Dictionary = {}
	var notes := PackedStringArray()
	for f in order:
		var why := _cm_blocker(f, salvo)
		if why == "":
			if chosen.is_empty():
				chosen = f
			notes.append("%s ready" % f["name"])
		else:
			notes.append("%s: %s" % [f["name"], why])
	var pick: Dictionary = target if chosen.is_empty() else chosen
	selected_ship = str(pick["id"])
	var r := int(round(Vector2(salvo["pos"]).distance_to(Vector2(target["pos"]))))
	var verb := "launches" if how == "launch" else "salvo picked up:"
	_log("[color=yellow]Enemy %s %d missiles (#%d) at %s, %d hexes out. Turn paused. Countermissiles: %s. %s selected; press Launch CM, then Resume.[/color]" % [
		verb, int(salvo["n"]), int(salvo["id"]), _shown_name(target), r, "; ".join(notes), pick["name"]])
	_update_status()
	queue_redraw()


func _launch_cm(shooter: Dictionary, salvo: Dictionary, share_pct: int) -> bool:
	if not StealthType.defenses_on(shooter, game_time):
		_log("[color=#9fb4c8]%s has its countermissile fire control down (stealth); no launch until its defences are back.[/color]" % _shown_name(shooter))
		return false
	if float(shooter.get("cm_ready_at", 0.0)) > game_time:
		_log("%s countermissile launchers are cycling; ready in %.1f s." % [_shown_name(shooter), float(shooter["cm_ready_at"]) - game_time])
		return false
	var share := clampi(share_pct, 10, 100)
	# C5.141: countermissiles cannot be fired through the ship's own wedge.
	if DamageResolverType.is_wedge_hit(shooter, Vector2(salvo["pos"])):
		_log("%s cannot launch countermissiles at salvo #%d: it is on the wedge side." % [_shown_name(shooter), salvo["id"]])
		return false
	var used := _cm_cost(share)
	if int(shooter["cm_magazine"]) < used:
		_log("%s: not enough countermissiles for a %d%% array (needs %d)." % [_shown_name(shooter), share, used])
		return false
	shooter["cm_magazine"] -= used
	shooter["cm_ready_at"] = game_time + CM_COOLDOWN
	var probable := _cm_probable(shooter, float(share))
	# What this array should kill, so other ships don't double up on a salvo already covered (Build 70).
	var left := int(round(maxf(0.0, float(salvo["n"]) - _cm_in_flight_kills(int(salvo["id"])))))
	var expected := _cm_expected_kills(shooter, salvo, share, left)
	cms.append({"pos": shooter["pos"], "vel": Vector2.ZERO, "n": used, "probable": probable, "expected": expected, "ato": _grade(shooter, "ATO"), "salvo_id": salvo["id"], "owner": shooter["name"], "owner_id": str(shooter["id"]), "side": "hostile" if _is_hostile(shooter) else "friendly", "alive": true})
	if tick_caches_valid:
		var l_sid := int(salvo["id"])
		tick_cm_kills_by_salvo[l_sid] = float(tick_cm_kills_by_salvo.get(l_sid, 0.0)) + expected
		var l_tgt: Dictionary = salvo.get("target", {})
		if not l_tgt.is_empty():
			tick_queued_leakers.erase(str(l_tgt.get("id", "")))
	_record_event("countermissile_launch", {"ship_id": str(shooter["id"]), "salvo_id": int(salvo["id"]), "share": share, "cm_count": used, "probable": probable})
	if tactical_audio != null and (not _is_hostile(shooter) or _detected_ship(shooter)):
		tactical_audio.play("cm_launch", Vector2(shooter["pos"]), clampf(0.75 + float(share) * 0.004, 0.75, 1.15))
	_log("%s commits %d%% of its countermissile array (%d CMs, %.1f probable kills) against salvo #%d." % [_shown_name(shooter), share, used, probable, salvo["id"]])
	return true


func _cm_probable(ship: Dictionary, share_pct: float) -> float:
	return DefenseResolverType.cm_probable(ship, share_pct, _grade(ship, "ATO"))


func _step_cms(dt: float) -> void:
	var write_cm := 0
	for i in range(cms.size()):
		var cm: Dictionary = cms[i]
		if not cm["alive"]:
			continue
		var salvo: Dictionary = _find_salvo(cm["salvo_id"])
		if salvo.is_empty():
			continue
		var dist: float = cm["pos"].distance_to(salvo["pos"])
		if dist <= CM_INTERCEPT:
			# Build 70: the array may lose lock on the way in (poor crew, fouled sensors), and only
			# part of it reaches the salvo.
			var cm_owner := _ship(str(cm.get("owner_id", "")))
			var fouled := not cm_owner.is_empty() and _sensors_fouled(cm_owner)
			var lock := CmPlannerType.roll_lock(str(cm.get("ato", "AVG")), fouled, damage_rng)
			var probable := float(cm["probable"]) * lock
			# The array's probable kills are looked up on the active defense table (C5.13).
			var kills := DefenseResolverType.active_kills(active_rows, int(salvo["n"]), probable, int(salvo["mql"]) + DamageResolverType.roll_2d10_minus(damage_rng))
			salvo["n"] = int(salvo["n"]) - kills
			_fx_cm_burst(salvo, kills, lock)
			_record_event("countermissile_resolve", {"salvo_id": int(salvo["id"]), "owner": str(cm["owner"]), "kills": kills, "remaining": int(salvo["n"]), "lock": lock})
			if not cm_owner.is_empty():
				_xp(cm_owner, "ATO", kills)
			var lock_note := "" if lock >= 1.0 else " (the array lost lock%s; only about %d%% reached the salvo)" % [" through fouled sensors" if fouled else "", int(round(lock * 100.0))]
			_log("Countermissiles (%s) destroy %d missiles of salvo #%d%s; %d remain." % [
				cm["owner"], kills, salvo["id"], lock_note, salvo["n"]])
			if int(salvo["n"]) <= 0:
				salvo["dead"] = true
				_record_event("salvo_destroyed", {"salvo_id": int(salvo["id"]), "stage": "countermissile"})
				_log("Salvo #%d is destroyed before impact." % salvo["id"])
			continue
		cm["vel"] = (salvo["pos"] - cm["pos"]).normalized() * CM_SPEED
		cm["pos"] += cm["vel"] * dt
		cms[write_cm] = cm
		write_cm += 1
	cms.resize(write_cm)


# Each enemy ship runs this for itself. "ai" here is the enemy ship doing the thinking.
func _ai_respond(ai: Dictionary) -> void:
	# Build 70: an enemy ship picks the most threatening salvo aimed at it (or at the ship it escorts)
	# within 40 hexes and sizes its array like a friendly ship on the standard posture.
	if not bool(ai["alive"]):
		return
	if float(ai.get("cm_ready_at", 0.0)) > game_time:
		return
	var my_id := str(ai["id"])
	var options := _cm_options(ai, bool(ai.get("cm_cover", false)), str(ai.get("ai_escort_of", "")))   # Build 79: formation ships cover each other
	if options.is_empty():
		return
	var cands: Array = []
	for o in options:
		cands.append({"leakers": o["leakers"], "eta": o["eta"], "self": o["self"]})
	var pick := CmPlannerType.pick(cands)
	if pick < 0:
		return
	var m: Dictionary = options[pick]["salvo"]
	var answered: Dictionary = m.get("ai_responded_by", {})
	if not answered.has("checked_" + my_id):
		answered["checked_" + my_id] = true
		m["ai_responded_by"] = answered
		var cm_slip := _crew_fumble(ai, "ATO", "countermissiles")
		if cm_slip == "fail":
			m["auto_cm_skip_%s" % my_id] = true
			return
		if cm_slip.begins_with("delay:"):
			ai["cm_ready_at"] = maxf(float(ai.get("cm_ready_at", 0.0)), game_time + float(cm_slip.trim_prefix("delay:")))
			return
	var share := _cm_share_for(ai, m, AI_CM_POSTURE, float(options[pick]["leakers"]))
	if share <= 0:
		var short_logged: Dictionary = m.get("ai_cm_short_logged_by", {})
		if not short_logged.has(my_id):
			short_logged[my_id] = true
			m["ai_cm_short_logged_by"] = short_logged
			_log("%s has too few countermissiles left to answer salvo #%d." % [_shown_name(ai), m["id"]])
		m["auto_cm_skip_%s" % my_id] = true
		return
	_launch_cm(ai, m, share)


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
		ai_start_formation = str(choices[randi() % choices.size()])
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


# Who is engaged first: the chosen target, then (like the enemy commander) hurt ships, then the
# biggest threats, nearer ones breaking ties.
func _fire_priority(target: Dictionary, chosen_id: String, centre: Vector2, most_tubes: int) -> float:
	if str(target["id"]) == chosen_id:
		return 1000.0
	var hurt := 1.0 - _apparent_health(target)
	var threat := _apparent_threat(target) / float(maxi(1, most_tubes))
	return hurt * 3.0 + threat * 1.5 - Vector2(target["pos"]).distance_to(centre) / 200.0


# Spread a volley. volley: [{"ship": Dictionary, "missiles": int}]; candidates: enemy ships that may
# be fired on. Returns {ship_id: target_id}; {} when there is nothing to spread.
func _spread_fire(volley: Array, candidates: Array, chosen: Dictionary, share: float) -> Dictionary:
	if volley.size() < 2 or candidates.is_empty():
		return {}
	var chosen_id := str(chosen.get("id", ""))
	var listed := false
	for t in candidates:
		if str(t["id"]) == chosen_id:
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
		shooters.append({"id": str(sh["id"]), "missiles": int(v["missiles"])})
		for t in candidates:
			through["%s|%s" % [sh["id"], t["id"]]] = _through_fraction(sh, t, int(v["missiles"]))
	var targets: Array = []
	for t in candidates:
		targets.append({"id": str(t["id"]), "need": _hits_to_destroy(t, size_avg), "priority": _fire_priority(t, chosen_id, centre, most_tubes)})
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
	var plan := _spread_fire(volley, known, chosen, share)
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
		s["plan_facing"] = desired.angle()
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
	# The book's bands stop at the ship's top band (26 or 28). HOUSE: beyond that, MQL worsens by
	# 1 per 40 hexes.
	var top := _band_top(shooter)
	var band := _band_for(shooter, mini(r, top))
	if band.is_empty():
		return 99
	var mql := int(band["base_mql"])
	if r > top:
		mql += int(float(r - top) / 40.0)
	var damage_state = DamageResolverType.ensure_state(shooter)
	mql += int(damage_state.fire_control_penalty())
	# Tactical officer (D1.141): Poor +1, Veteran -1, Elite -2 MQL.
	mql += int({"POOR": 1, "VETERAN": -1, "ELITE": -2}.get(_grade(shooter, "TAC"), 0))
	if _has_trait(shooter, "deadeye"):
		mql -= 1
	mql += OfficerTraitsType.tac_mql_mod(shooter, r) + int((shooter.get("strategic_tech", {}) as Dictionary).get("mql_mod", 0))
	var side_ships: Array = friendlies if str(shooter.get("side", "friendly")) == "friendly" else hostiles
	var fc_res := FireControlLinksType.mql_modifier(shooter, side_ships, missiles, r)
	mql += int(fc_res["total_mod"])
	var adm_mql := int(_active_admiral_for(shooter).get("mql_bonus", 0))
	if adm_mql < 0:
		mql += adm_mql
	mql += QShipOpsType.alpha_mql_bonus(shooter)
	return maxi(1, mql)


func _effective_launcher_boxes(ship: Dictionary) -> Array:
	var result: Array = []
	for launcher in ship.get("launcher_boxes", []):
		if not bool(launcher.get("destroyed", false)):
			result.append(launcher)
	return result


func _launcher_status(ship: Dictionary) -> Dictionary:
	var boxes := _effective_launcher_boxes(ship)
	var ready_count := 0
	var next_ready := 0.0
	for box in boxes:
		var remaining := maxf(0.0, float(box["ready_at"]) - game_time)
		if remaining <= 0.0:
			ready_count += 1
		elif next_ready <= 0.0 or remaining < next_ready:
			next_ready = remaining
	return {"ready": ready_count, "total": boxes.size(), "next": next_ready}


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
	return FiringArcsType.mount_bears(facing, Vector2(shooter["pos"]), Vector2(target["pos"]), mount)


# How many surviving tubes bear on the target at a heading, and which mounts they are on.
func _tubes_bearing(shooter: Dictionary, target: Dictionary, facing: float) -> Dictionary:
	var count := 0
	var mounts := PackedStringArray()
	for launcher in _effective_launcher_boxes(shooter):
		var mount := _mount_for_tube(shooter, str(launcher["id"]))
		if _mount_bears_at(shooter, mount, target, facing):
			count += 1
			var label := mount.replace("_", " ")
			if mount != "" and not mounts.has(label):
				mounts.append(label)
	return {"count": count, "total": _effective_launcher_boxes(shooter).size(), "mounts": mounts}


func _launch(shooter: Dictionary, target: Dictionary, n_req: int, probe: bool = false, reserved_ids: Array = [], ballistic: bool = false, activation_delay: float = 0.0, off_bore: bool = false, link_id: int = 0, missile_type: String = "standard") -> void:
	if probe and missile_type == "standard":
		missile_type = "probe"
	elif missile_type == "probe":
		probe = true
	# Build 89 (owner): a ship that is dark or still waking up can't fire. Stealth never ends by firing.
	if not StealthType.weapons_on(shooter):
		if not _is_hostile(shooter):
			_log("[color=#9fb4c8]%s holds fire: it is not fully awake from stealth (weapons in %d s).[/color]" % [_shown_name(shooter), int(ceil(StealthType.ready_left(shooter, game_time)))])
		return
	# Build 84: no salvo is fired at a ship the shooter's own Marines are aboard.
	if not probe and not _is_blind_point(target) and _boarders_aboard(target, _side_of(shooter)):
		if not _is_hostile(shooter):
			_log("[color=#80ff99]%s holds fire: our Marines are aboard %s.[/color]" % [_shown_name(shooter), _shown_name(target)])
		return
	# Build 81: missiles only home on a ship the firing ship holds a track on itself. Without one the
	# enemy holds its fire; your queued salvo flies blind to the last reported position.
	if not probe and not _is_blind_point(target) and not _ship_holds(shooter, target):
		if _is_hostile(shooter):
			return
		var last_report: Dictionary = contact_manager.get_contact("friendly", str(target.get("id", "")))
		if last_report.is_empty():
			_log("%s has no track on %s; the salvo is not fired. With no contact, aim a blind salvo at a point." % [_shown_name(shooter), _shown_name(target)])
			return
		var guess := Vector2(last_report.get("estimated_position", last_report.get("last_position", Vector2(target["pos"]))))
		_log("[color=#ffb070]%s has no track of its own on %s at launch; the salvo flies blind to the last reported position.[/color]" % [_shown_name(shooter), _shown_name(target)])
		target = _blind_point(guess)
	if not _command_ok(shooter, "launch missiles at %s" % _shown_name(target)):
		return
	# Each surviving launcher can fire once per launcher cycle.
	var ready_launchers: Array = []
	for launcher in _effective_launcher_boxes(shooter):
		if float(launcher["ready_at"]) <= game_time + QUEUE_EPSILON and (reserved_ids.is_empty() or str(launcher["id"]) in reserved_ids):
			ready_launchers.append(launcher)
	var in_arc: Array = []
	for launcher in ready_launchers:
		if _mount_bears(shooter, _mount_for_tube(shooter, str(launcher["id"])), target):
			in_arc.append(launcher)
	# The ship may have turned since the order was queued. Swap in ready tubes that bear now and
	# are not held for a later order.
	if not reserved_ids.is_empty() and in_arc.size() < n_req:
		for launcher in _effective_launcher_boxes(shooter):
			if in_arc.size() >= n_req:
				break
			var lid := str(launcher["id"])
			if lid in reserved_ids or float(launcher["ready_at"]) > game_time + QUEUE_EPSILON or _launcher_held_by_queue(str(shooter["id"]), lid):
				continue
			if _mount_bears(shooter, _mount_for_tube(shooter, lid), target):
				in_arc.append(launcher)
	if in_arc.is_empty() and not ready_launchers.is_empty() and not off_bore:
		var bear := _tubes_bearing(shooter, target, float(shooter["facing"]))
		_log("%s: no ready tube bears on %s at the current heading (%d of %d tubes can bear: %s)." % [
			_shown_name(shooter), _shown_name(target), int(bear["count"]), int(bear["total"]),
			"none" if (bear["mounts"] as PackedStringArray).is_empty() else ", ".join(bear["mounts"])])
		return
	# HOUSE RULE (off-bore launch, Build 90 Option 1): with the option on, tubes that do not bear
	# join the same salvo so the ship puts out one larger wave instead of splitting into small packets.
	var off_arc: Array = []
	if off_bore:
		for launcher in ready_launchers:
			if not in_arc.has(launcher):
				off_arc.append(launcher)
		if not reserved_ids.is_empty() and in_arc.size() + off_arc.size() < n_req:
			for launcher in _effective_launcher_boxes(shooter):
				if in_arc.size() + off_arc.size() >= n_req:
					break
				var lid2 := str(launcher["id"])
				if in_arc.has(launcher) or off_arc.has(launcher) or float(launcher["ready_at"]) > game_time + QUEUE_EPSILON or _launcher_held_by_queue(str(shooter["id"]), lid2):
					continue
				off_arc.append(launcher)
	# Each tube draws from its own mount's magazine (accounting for mag_cost, e.g. 2 for Extended-Range).
	var m_cost_chk := maxi(1, MissileTypesType.mag_cost(missile_type))
	var ammo_left := {}
	var loaded_arc := _loaded_tubes(shooter, in_arc, ammo_left, m_cost_chk)
	var loaded_off := _loaded_tubes(shooter, off_arc, ammo_left, m_cost_chk)
	if loaded_arc.is_empty() and loaded_off.is_empty() and not (in_arc.is_empty() and off_arc.is_empty()):
		_log("%s: the tubes that can fire have empty magazines." % _shown_name(shooter))
		return
	# Build 115: Enforce finite per-ship stocks for every missile type (Standard, EXT, Stealth, EW, Probe)!
	var type_avail := MissileTypesType.stock_of(shooter, missile_type)
	var max_tubes_by_type := int(type_avail / m_cost_chk)
	if max_tubes_by_type <= 0:
		if not _is_hostile(shooter):
			_log("[color=#ffb070]%s has no %s missiles remaining aboard! Switch missile type or reload in BuLog.[/color]" % [_shown_name(shooter), MissileTypesType.display_name(missile_type)])
		return
	var n_cap: int = mini(n_req, max_tubes_by_type)
	var n_arc: int = mini(n_cap, loaded_arc.size())
	var n_off: int = mini(n_cap - n_arc, loaded_off.size())
	var n: int = n_arc + n_off
	if n <= 0:
		var status := _launcher_status(shooter)
		if int(shooter["magazine"]) <= 0:
			_log("%s: no missiles remain in the magazine." % _shown_name(shooter))
		else:
			_log("%s: all %d surviving launchers are cycling; next ready in %.1f s." % [
				_shown_name(shooter), int(status["total"]), float(status["next"])])
		return
	if n < n_req:
		var bear_now := _tubes_bearing(shooter, target, float(shooter["facing"]))
		if not off_bore and int(bear_now["count"]) < n_req:
			_log("%s requested %d missiles, but only %d tubes bear on %s at this heading (%s). Turn to bring a broadside to bear, or allow off-bore launch." % [
				_shown_name(shooter), n_req, int(bear_now["count"]), _shown_name(target),
				"none" if (bear_now["mounts"] as PackedStringArray).is_empty() else ", ".join(bear_now["mounts"])])
		else:
			_log("%s requested %d missiles, but only %d tubes are loaded and ready." % [_shown_name(shooter), n_req, n])
	var r := int(round(shooter["pos"].distance_to(target["pos"])))
	if probe and float(r) > SENSOR_RANGE:
		_log("Probe refused: target is outside sensor range (%d hexes)." % int(SENSOR_RANGE))
		return
	var mql := maxi(1, _launch_mql(shooter, r) - int(shooter["intel"]))
	# Build 90 (Option 1): combine bearing and off-bore tubes into one larger salvo instead of splitting them.
	var combined_tubes: Array = []
	if n_arc > 0:
		combined_tubes.append_array(loaded_arc.slice(0, n_arc))
	if n_off > 0:
		combined_tubes.append_array(loaded_off.slice(0, n_off))
	var off_penalty := 0 if (ballistic or n_off <= 0) else roundi(float(OFF_BORE_MQL_PENALTY) * float(n_off) / float(maxi(1, n)))
	var off_only := n_arc == 0 and n_off > 0
	var type_mql := MissileTypesType.mql_mod(missile_type) + (scenario_rt.missile_mql_mod(Vector2(shooter["pos"]), Vector2(target["pos"])) if scenario_rt != null else 0)
	_spawn_salvo(shooter, target, combined_tubes, probe, ballistic, activation_delay, maxi(1, mql + off_penalty + type_mql), off_only, link_id, missile_type)


# The tubes in a list that still have enough ammo in their mount's magazine for m_cost rounds per tube.
# ammo_left is shared between calls so two lists drawing on the same mount do not over-count.
func _loaded_tubes(shooter: Dictionary, tubes: Array, ammo_left: Dictionary, m_cost: int = 1) -> Array:
	var cost := maxi(1, m_cost)
	var loaded: Array = []
	for launcher in tubes:
		var mount := _mount_for_tube(shooter, str(launcher["id"]))
		if not ammo_left.has(mount):
			ammo_left[mount] = DamageResolverType.mount_ammo(shooter, mount)
		if int(ammo_left[mount]) >= cost:
			loaded.append(launcher)
			ammo_left[mount] = int(ammo_left[mount]) - cost
	return loaded


# Unit vector pointing out of a mount: ahead, astern, out of a broadside, or omnidirectional station mount.
func _mount_direction(sh: Dictionary, mount: String) -> Vector2:
	var f := float(sh["facing"])
	match mount:
		"forward_hammerhead":
			return Vector2.from_angle(f)
		"aft_hammerhead":
			return Vector2.from_angle(f + PI)
		"port_broadside":
			return Vector2.from_angle(_broadside_angle(sh, "port"))
		"starboard_broadside":
			return Vector2.from_angle(_broadside_angle(sh, "starboard"))
		"weapon_mount":
			return Vector2.from_angle(f)
	return Vector2.from_angle(f)


func _spawn_salvo(shooter: Dictionary, target: Dictionary, tubes: Array, probe: bool, ballistic: bool, activation_delay: float, mql: int, off_bore: bool, link_id: int = 0, missile_type: String = "standard") -> void:
	# The launch flare ends silent running (Build 65) and unmasks disguised Q-Ships with Surprise Alpha-Strike (Build 121).
	if not tubes.is_empty():
		_break_silence(shooter, "a missile launch")
		if QShipOpsType.is_disguised(shooter):
			_trigger_qship_unmask(shooter, "missile_fire")
			mql = maxi(1, mql + QShipOpsType.alpha_mql_bonus(shooter))
	var n := tubes.size()
	var out_dir := Vector2.ZERO
	var m_cost := MissileTypesType.mag_cost(missile_type)
	var cd_mult := MissileTypesType.cooldown_mult(missile_type)
	MissileTypesType.consume_stock(shooter, missile_type, n * m_cost)
	for launcher in tubes:
		var mount := _mount_for_tube(shooter, str(launcher["id"]))
		DamageResolverType.take_ammo(shooter, mount, m_cost)
		launcher["ready_at"] = game_time + LAUNCHER_COOLDOWN * cd_mult
		out_dir += _mount_direction(shooter, mount)
	var r := int(round(shooter["pos"].distance_to(target["pos"])))
	var dir: Vector2 = (target["pos"] - shooter["pos"]).normalized()
	# Off-bore ballistic missiles leave along their tubes and lie in wait.
	if off_bore and ballistic and out_dir.length() > 0.01:
		dir = out_dir.normalized()
	var missile_size := int(shooter["missile_size"])
	var powered_endurance := MissileControllerType.powered_endurance_for_size(missile_size) * MissileTypesType.endurance_mult(missile_type) * float((shooter.get("strategic_tech", {}) as Dictionary).get("endurance_mult", 1.0))
	var salvo := {
		"id": next_id,
		"pos": shooter["pos"],
		"vel": Vector2(shooter["vel"]) + dir * (BALLISTIC_LAUNCH_SPEED if ballistic else MISSILE_SPEED),
		"drift_velocity": Vector2(shooter["vel"]),
		"powered": not ballistic,
		"launch_time": game_time,
		"activation_time": game_time + maxf(0.0, activation_delay),
		"ballistic": ballistic,
		"off_bore": off_bore,
		"retarget_mql": off_bore and ballistic,
		"n": n,
		"n_initial": n,
		"mql": mql,
		"size": missile_size,
		"alpha_mult": QShipOpsType.alpha_damage_mult(shooter),
		"powered_seconds_max": powered_endurance,
		"powered_seconds_remaining": powered_endurance,
		"drive_exhausted": false,
		"target": target,
		"shooter": shooter,
		"owner": shooter["name"],
		"side": str(shooter.get("side", "friendly")),
		"launch_r": r,
		"probe": probe,
		"missile_type": missile_type,
		"dead": false,
		"link_id": link_id,
		"link_merged": link_id == 0,
		"rv_waiting": false,
		"linked": false,
	}
	next_id += 1
	missiles.append(salvo)
	salvo_index[int(salvo["id"])] = salvo
	if tactical_audio != null and (not _is_hostile(shooter) or _detected(salvo)):
		tactical_audio.play("missile_launch", Vector2(shooter["pos"]), clampf(0.75 + float(n) * 0.03, 0.75, 1.25))
	if not _is_hostile(shooter):
		_chatter_emit("salvo_launched", shooter, {"count": n, "target_name": _shown_name(target)})
		var mag_left := int(shooter.get("magazine", 0))
		var mag_max := maxi(1, int(shooter.get("magazine_max", 1)))
		var sid_ammo := str(shooter.get("id", ""))
		if (mag_left == 0 or float(mag_left) / float(mag_max) <= 0.15) and not bool(chatter_ammo_warned.get(sid_ammo, false)):
			chatter_ammo_warned[sid_ammo] = true
			_chatter_emit("ammo_low", shooter, {"count": mag_left})
	if _is_hostile(shooter) and state == "exec":
		if _detected(salvo):
			salvo["prompted"] = true
			salvo["detected_at"] = game_time
			_check_surprise(salvo)
			var warn_s: Dictionary = target if (not target.is_empty() and not _is_hostile(target) and bool(target.get("alive", false))) else _nearest_living_friendly(Vector2(salvo["pos"]))
			if not warn_s.is_empty():
				var sv := Vector2(salvo["pos"]) - Vector2(warn_s["pos"])
				_chatter_emit("salvo_incoming", warn_s, {"count": n, "bearing_deg": rad_to_deg(sv.angle())})
			if Vector2(salvo["pos"]).distance_to(Vector2(target.get("pos", Vector2.ZERO))) <= AUTO_CM_RANGE:
				_trigger_auto_slow("enemy launched salvo #%d" % int(salvo["id"]))
			if _needs_manual_prompt(salvo):
				_prompt_incoming(salvo, "launch")
			else:
				_log("[color=yellow]Enemy launches %d missiles (#%d) at %s. Auto countermissiles will answer.[/color]" % [n, int(salvo["id"]), _shown_name(target)])
		else:
			_log("Sensors saw %s launch, but salvo #%d is coasting with its drive off and can't be tracked yet. You'll get a prompt when it's picked up (inside %d hexes, or when its drive lights)." % [
				_shown_name(shooter), int(salvo["id"]), int(PASSIVE_BALLISTIC_MISSILE_RANGE)])
	var mtype_lbl := MissileTypesType.display_name(missile_type)
	var tag := " (%s)" % mtype_lbl if missile_type != "standard" else ""
	if _is_blind_point(target):
		tag += " (blind, toward the aim point)"
	if off_bore:
		tag += " (off-bore%s)" % ("" if ballistic else ", +%d MQL" % OFF_BORE_MQL_PENALTY)
	if ballistic:
		tag += " (ballistic; activates in %.1f s)" % activation_delay
	var intel_note := " (intel -%d)" % int(shooter["intel"]) if int(shooter["intel"]) > 0 else ""
	_log("%s launches %d missiles%s at range %d, MQL %d%s. Magazine: %d/%d." % [
		_shown_name(shooter), n, tag, r, mql, intel_note, int(shooter["magazine"]), int(shooter["magazine_max"])])


# Build 120: Spawn a unified powered wave salvo from igniting missile pods at `spawn_pos`.
func _spawn_pod_wave_salvo(shooter: Dictionary, target: Dictionary, count: int, missile_type: String, spawn_pos: Vector2, link_id: int = 0) -> Dictionary:
	if count <= 0 or shooter.is_empty() or target.is_empty():
		return {}
	var tgt_pos: Vector2 = Vector2(target.get("pos", spawn_pos + Vector2.RIGHT * 20.0))
	var r: int = int(round(spawn_pos.distance_to(tgt_pos)))
	var dir: Vector2 = (tgt_pos - spawn_pos).normalized() if spawn_pos.distance_squared_to(tgt_pos) > 0.001 else Vector2.RIGHT
	var missile_size: int = int(shooter.get("missile_size", 7))
	var mql: int = maxi(1, _launch_mql(shooter, r) + MissileTypesType.mql_mod(missile_type) - int(shooter.get("intel", 0)))
	var tech_dict: Dictionary = shooter.get("strategic_tech", {})
	var powered_endurance: float = MissileControllerType.powered_endurance_for_size(missile_size) * MissileTypesType.endurance_mult(missile_type) * float(tech_dict.get("endurance_mult", 1.0))
	var salvo: Dictionary = {
		"id": next_id,
		"pos": spawn_pos,
		"vel": dir * MISSILE_SPEED,
		"drift_velocity": Vector2(shooter.get("vel", Vector2.ZERO)),
		"powered": true,
		"launch_time": game_time,
		"activation_time": game_time,
		"ballistic": false,
		"off_bore": false,
		"retarget_mql": false,
		"n": count,
		"n_initial": count,
		"mql": mql,
		"size": missile_size,
		"alpha_mult": QShipOpsType.alpha_damage_mult(shooter),
		"powered_seconds_max": powered_endurance,
		"powered_seconds_remaining": powered_endurance,
		"drive_exhausted": false,
		"target": target,
		"shooter": shooter,
		"owner": str(shooter.get("name", "Ship")),
		"side": str(shooter.get("side", "friendly")),
		"launch_r": r,
		"probe": missile_type == "probe",
		"missile_type": missile_type,
		"pod_wave": true,
		"dead": false,
		"link_id": link_id,
		"link_merged": link_id == 0,
		"rv_waiting": false,
		"linked": false,
	}
	next_id += 1
	missiles.append(salvo)
	salvo_index[int(salvo["id"])] = salvo
	if _is_hostile(shooter) and state == "exec" and _detected(salvo):
		salvo["prompted"] = true
		salvo["detected_at"] = game_time
		_check_surprise(salvo)
		if Vector2(salvo["pos"]).distance_to(tgt_pos) <= AUTO_CM_RANGE:
			_trigger_auto_slow("enemy pod wave #%d ignited" % int(salvo["id"]))
		if _needs_manual_prompt(salvo):
			_prompt_incoming(salvo, "launch")
		else:
			_log("[color=yellow]Enemy missile pods ignite! Wave #%d (%d missiles) streaking toward %s.[/color]" % [int(salvo["id"]), count, _shown_name(target)])
	else:
		var mt_lbl: String = MissileTypesType.display_name(missile_type)
		var tag_s: String = " (%s)" % mt_lbl if missile_type != "standard" else ""
		_log("[color=#ffe070]%s pod wave #%d ignites: %d missiles%s at range %d, MQL %d![/color]" % [
			_shown_name(shooter), int(salvo["id"]), count, tag_s, r, mql])
	return salvo


# Build 121: Tactical Audio Volume Sync & Q-Ship Unmask / Ambush AI Helpers.
func _sync_audio_volume_from_settings() -> void:
	var vol := GameSettingsType.sfx_volume()
	if tactical_audio != null:
		tactical_audio.set_master_volume(vol)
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
	var path := _resolve_ship_path(cid)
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
	sq["captain"] = {"name": CampaignStateType.random_name(), "personality": OfficerPersonalityType.pick(randi_range(1, OfficerPersonalityType.total_weight())), "known": side_s == "friendly", "casualty": ""}
	var offs := {}
	for role in GRADE_ROLES:
		var rg := _grade(sq, role)
		var ro := CampaignStateType.new_officer(rg)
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
	var bmax: int = int(act.get("lac_bays_max", 6))
	var rate: int = lac_ops.effective_launch_rate(act) if lac_ops != null else 0
	var can_act: bool = (state == "plan") and rate > 0
	lac_launch_btn.text = "Launch LACs (%d/%d)" % [mini(emb_n, rate), emb_n]
	lac_launch_btn.disabled = not can_act or emb_n <= 0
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
		var n_sel: int = mini(int(pod_spin.value), avail)
		var mpp: int = maxi(1, int(act.get("missiles_per_pod", 10)))
		var hold_on: bool = pod_hold_check != null and pod_hold_check.button_pressed
		pod_roll_btn.text = "Roll Hold" if hold_on else "Roll Pods"
		pod_roll_btn.disabled = replay_mode or state != "plan" or not bool(act.get("alive", false)) or avail <= 0
		pod_spin.editable = not pod_roll_btn.disabled
		if hold_on:
			var spd_now: float = Vector2(act.get("vel", Vector2.ZERO)).length()
			var drift_hint: String = "Ship is STOPPED -> pods will form a stationary stealth minefield!" if spd_now < PodOpsType.MINEFIELD_STOP_SPEED else ("Ship speed %.1f hx/s -> pods will coast along your current momentum & heading." % spd_now)
			pod_roll_btn.tooltip_text = "Roll %d pod%s (%d missiles) COLD at T+%.1f s — stays silent until you click Ignite Pods.\n%s\nAvailable this cycle: %d / %d roll rate (%d pods left)." % [
				n_sel, "" if n_sel == 1 else "s", n_sel * mpp, float(time_slider.value), drift_hint,
				avail, int(act.get("pod_roll_rate", 0)), int(act.get("pods_left", 0))
			]
		else:
			pod_roll_btn.tooltip_text = "Roll %d pod%s (%d missiles) at T+%.1f s (timed auto-ignite +%.1f s).\nAvailable this cycle: %d / %d roll rate (%d pods left)." % [
				n_sel, "" if n_sel == 1 else "s", n_sel * mpp, float(time_slider.value), float(activation_spin.value),
				avail, int(act.get("pod_roll_rate", 0)), int(act.get("pods_left", 0))
			]
	if pod_ignite_btn != null:
		pod_ignite_btn.visible = fleet_staged > 0
		if fleet_staged > 0:
			var use_all: bool = sel_staged <= 0
			var show_p: int = fleet_staged if use_all else sel_staged
			var show_m: int = int(staged.get("fleet_missiles", 0)) if use_all else int(staged.get("missiles", 0))
			pod_ignite_btn.text = ("Ignite All (%d / %d)" % [show_p, show_m]) if use_all else ("Ignite (%d / %d)" % [show_p, show_m])
			pod_ignite_btn.disabled = replay_mode or (state != "plan" and state != "exec")
			var scope_tip := "ALL %d fleet staged pods (%d missiles)" % [fleet_staged, int(staged.get("fleet_missiles", 0))] if use_all else "%d staged pods (%d missiles) from selected ship(s) — hold Shift/Cmd/Ctrl to ignite ALL %d fleet pods" % [sel_staged, int(staged.get("missiles", 0)), fleet_staged]
			pod_ignite_btn.tooltip_text = "Ignite %s onto your current target!\nIn Plan mode: queues ignition at T+%.1f s. In Exec mode: ignites immediately!" % [scope_tip, float(time_slider.value)]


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
			tgt = _nearest_enemy(sh)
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


func _on_ignite_pods_pressed() -> void:
	if pod_ops == null or (state != "plan" and state != "exec"):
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
		tgt = _nearest_enemy(act)
	if tgt.is_empty():
		for eh in hostiles:
			if bool((eh as Dictionary).get("alive", false)):
				tgt = eh
				break
	if tgt.is_empty():
		_log("[color=orange]Cannot ignite staged pods: no living enemy target.[/color]")
		return
	if state == "exec":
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
	var ecm_str := DefenseResolverType.ecm_strength(target, _grade(target, "EWO"), _alert_mod(target))
	left -= DefenseResolverType.ecm_kills(ecm_rows, left, mql + 3 + (12 if on_wedge else ecm_str))
	if not on_wedge:
		left -= DefenseResolverType.active_kills(active_rows, left, _cm_probable(target, float(AI_CM_SHARE)), mql + 3)
	var est_pd_mount := DefenseResolverType.pd_mount_for(target, from_point, on_wedge)
	var est_pd_power := DefenseResolverType.mount_pd_power(target, est_pd_mount, _grade(target, "ATO"))
	if est_pd_power > 0.0:
		est_pd_power += maxf(0.0, float(_active_admiral_for(target).get("pd_bonus", 0.0)))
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
	m["dead"] = true
	var burst_pos := Vector2(m["pos"])
	var shooter_hostile := _is_hostile_salvo(m)
	var enemies: Array = friendlies if shooter_hostile else hostiles
	var fouled_names := PackedStringArray()
	for e in enemies:
		if not bool(e["alive"]):
			continue
		if Vector2(e["pos"]).distance_to(burst_pos) <= MissileTypesType.EW_FOUL_RADIUS:
			e["sensors_fouled_until"] = maxf(float(e.get("sensors_fouled_until", -1.0)), game_time + MissileTypesType.EW_FOUL_DURATION)
			fouled_names.append(_shown_name(e))
	var disrupted_cms := 0
	for cm in cms:
		if not bool(cm.get("alive", false)):
			continue
		var cm_hostile := str(cm.get("side", "friendly")) == "hostile"
		if cm_hostile == shooter_hostile:
			continue
		if Vector2(cm.get("pos", Vector2.ZERO)).distance_to(burst_pos) <= MissileTypesType.EW_FOUL_RADIUS:
			if damage_rng.randi_range(1, 100) <= MissileTypesType.EW_CM_DISRUPT_PCT:
				cm["alive"] = false
				disrupted_cms += 1
	ew_burst_effects.append({"pos": burst_pos, "age": 0.0, "duration": 2.4, "radius": MissileTypesType.EW_FOUL_RADIUS, "hostile": shooter_hostile})
	if vector_vfx != null:
		vector_vfx.add_warp_impulse(burst_pos, 22.0, MissileTypesType.EW_FOUL_RADIUS * 1.4, Color(0.8, 0.45, 1.0))
	if tactical_audio != null:
		tactical_audio.play("ew_burst", burst_pos, 1.05)
	_record_event("ew_burst", {"salvo_id": int(m["id"]), "ships_fouled": fouled_names.size(), "cms_disrupted": disrupted_cms, "side": "hostile" if shooter_hostile else "friendly"})
	var cm_note := " (%d CM array%s disrupted!)" % [disrupted_cms, "" if disrupted_cms == 1 else "s"] if disrupted_cms > 0 else ""
	var who_txt := ", ".join(fouled_names) if not fouled_names.is_empty() else "empty space"
	_log("[color=#d488ff]EW Jammer salvo #%d bursts! Sensors fouled for %.0f s on %s%s.[/color]" % [int(m["id"]), MissileTypesType.EW_FOUL_DURATION, who_txt, cm_note])


func _resolve_salvo(m: Dictionary) -> void:
	var target: Dictionary = m["target"]
	var n: int = m["n"]
	var mql: int = m["mql"]
	# The salvo arrives along its velocity, so it comes from a point behind it on that line.
	var incoming_vel := Vector2(m.get("vel", Vector2.ZERO))
	var from_point = Vector2(target["pos"]) - incoming_vel.normalized() * 10.0 if incoming_vel.length() > 0.001 else Vector2(m.get("pos", target["pos"]))
	var on_wedge := DamageResolverType.is_wedge_hit(target, from_point)
	# A ship caught at ease meets a surprise salvo with passive defenses only (its wedge and sidewalls).
	# Build 77: a ship that has struck doesn't defend itself at all.
	var surprised := _caught_by_surprise(target, m) or not bool(target["alive"])
	# Build 89: a dark ship (or one whose defences aren't back yet) has no ECM, decoys or point defense.
	if not StealthType.defenses_on(target, game_time):
		surprised = true
	var ecm_result := {"kills": 0} if surprised else _fire_ecm(target, n, mql, from_point)
	var ecm: int = int(ecm_result["kills"])
	n -= ecm
	# Countermissiles are resolved in flight by _step_cms(). Do not apply the
	# target's CM track again at impact, or the same defense is counted twice.
	var cm := 0
	var pd_result := {"kills": 0} if surprised else _fire_point_defense(target, n, mql, on_wedge, from_point)
	var pd: int = int(pd_result["kills"])
	n -= pd
	var escort_pd := 0
	if n > 0:
		escort_pd = _escort_point_defense(target, n, mql, from_point)
		n -= escort_pd
		pd += escort_pd
	var hits := maxi(0, n)
	# Build 131: Offensive salvos engaging or hitting a defender suppress its layered PD against boarding craft.
	if not bool(m.get("probe", false)) and (pd > 0 or hits > 0):
		target["pd_suppressed_until"] = maxf(float(target.get("pd_suppressed_until", -1.0)), game_time + BoardingType.SALVO_SUPPRESS_S)
	# XP: the shooter's tactical officer for hits; the target's EW officer for ECM kills and ATO for PD kills.
	_xp(m["shooter"], "TAC", hits)
	_xp(target, "EWO", ecm)
	_xp(target, "ATO", pd)
	var eff_msl_size: int = int(m["size"])
	var alpha_m := float(m.get("alpha_mult", 1.0))
	if alpha_m > 1.001:
		eff_msl_size = maxi(eff_msl_size + 1, int(round(float(eff_msl_size) * alpha_m)))
	var result := DamageResolverType.apply_hits(target, hits, eff_msl_size, damage_rng, from_point)
	# Build 68: teach the fire planner what a missile that gets past the active defences is worth
	# (sidewalls and armour included, so hits that do nothing count too).
	if hits > 0:
		hit_damage_sum += float(result["hull_damage"])
		hit_damage_count += hits
	if int(result["hull_damage"]) > 0:
		_stamina_hit(target, hits)
		if vector_vfx != null:
			vector_vfx.record_hull_breach(target, str(result["side"]), int(result["hull_damage"]), hits)
		if tactical_audio != null and (not _is_hostile(target) or _detected_ship(target)):
			tactical_audio.play("hull_impact", Vector2(target["pos"]), clampf(0.8 + float(result["hull_damage"]) * 0.018, 0.8, 1.35))
	elif hits > 0 and tactical_audio != null and (not _is_hostile(target) or _detected_ship(target)):
		tactical_audio.play("sidewall_hit", Vector2(target["pos"]), 0.95)
	if hits > 0:
		_add_shimmer(target, str(result["side"]), hits)
	_record_event("missile_impact", {"salvo_id": int(m["id"]), "target_id": str(target["id"]), "arrived": int(m["n"]), "ecm_kills": ecm, "pd_kills": pd, "hits": hits, "hull_damage": int(result["hull_damage"]), "locations": result["locations"], "side": str(result["side"])})
	_flash(target, "-%d" % int(result["hull_damage"]))
	var locations: PackedStringArray = result["locations"]
	var location_text := ", ".join(locations) if not locations.is_empty() else "none"
	var wedge_note := " Wedge interposed." if on_wedge else ""
	_log("Impact on %s (%s side): %d missiles arrived.%s ECM %d, PD %d. %d hit." % [
		_shown_name(target), str(result["side"]) if str(result["side"]) != "" else "unknown", m["n"], wedge_note, ecm, pd, hits])
	_log_damage(target, result, location_text)
	if m["probe"]:
		var shooter: Dictionary = m["shooter"]
		shooter["intel"] = mini(INTEL_CAP, int(shooter["intel"]) + 1)
		_log("[color=cyan]Probe data: enemy ECM stopped %d, countermissiles %d, point defense %d. Intel level now %d (-1 MQL on future salvos).[/color]" % [
			ecm, cm, pd, shooter["intel"]])
	m["dead"] = true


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
				var xo_name := CampaignStateType.random_name()
				var xo_pers := OfficerPersonalityType.pick(randi_range(1, OfficerPersonalityType.total_weight()))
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
			var off: Dictionary = _officer(ship, role)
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

# Build 99 (Option A): launch drifting escape pods & wreckage debris fragments from a destroyed ship.
func _spawn_escape_pods_and_debris(s: Dictionary, exploded: bool) -> void:
	var tons := _ship_tons(s)
	var side_s := "hostile" if _is_hostile(s) else "friendly"
	var cluster := EscapePodsType.make_pod_cluster(str(s["id"]), str(s["name"]), side_s, Vector2(s["pos"]), Vector2(s["vel"]), tons, exploded, damage_rng)
	escape_pods.append(cluster)
	if vector_vfx != null:
		vector_vfx.spawn_ship_breakup(s, _ship_color(s), exploded)
	if tactical_audio != null and not exploded and (not _is_hostile(s) or _detected_ship(s)):
		tactical_audio.play("ship_breakup", Vector2(s["pos"]), 1.1)
	var new_debris := EscapePodsType.make_debris(Vector2(s["pos"]), Vector2(s["vel"]), ShipSilhouetteType.heft(tons), exploded, damage_rng)
	debris_pieces.append_array(new_debris)
	if debris_pieces.size() > EscapePodsType.DEBRIS_CAP:
		debris_pieces = debris_pieces.slice(debris_pieces.size() - EscapePodsType.DEBRIS_CAP)
	_record_event("escape_pods", {"ship_id": str(s["id"]), "count": (cluster["pods"] as Array).size(), "exploded": exploded})
	if not _is_hostile(s) or _detected_ship(s):
		_log("[color=#ffd27a]%s launches %d escape pod%s into the void%s.[/color]" % [
			_shown_name(s), (cluster["pods"] as Array).size(), "" if (cluster["pods"] as Array).size() == 1 else "s",
			" before the wreck blows" if exploded else ""])


func _ship_explodes(s: Dictionary) -> void:
	s["exploded"] = true
	var tons := _ship_tons(s)
	var heft := ShipSilhouetteType.heft(tons)
	var why := "its fusion plant breaches" if bool(s.get("reactor_breach", false)) else "the wreck"
	_record_event("ship_exploded", {"ship_id": str(s["id"]), "name": str(s["name"]), "radius": ShipExplosionType.BLAST_RADIUS})
	_log("[color=#ff5a3c]%s explodes (%s)! Everything within %d hexes is hit by the blast.[/color]" % [_shown_name(s), why, int(ShipExplosionType.BLAST_RADIUS)])
	pending_blasts.append({"pos": Vector2(s["pos"]), "heft": heft, "source": s})
	explosion_effects.append({"pos": Vector2(s["pos"]), "age": 0.0, "duration": 1.8, "heft": heft})
	if tactical_audio != null:
		tactical_audio.play("ship_explode", Vector2(s["pos"]), clampf(0.95 + heft * 0.45, 0.95, 1.4))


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


# A white flash, then an orange fireball and a shock ring that runs out to the 28-hex blast edge.
func _draw_explosions(mid_world: Vector2, mid_screen: Vector2, px: float) -> void:
	var max_fill_r := minf(size.x, size.y) * 0.45
	for fx in explosion_effects:
		var c: Vector2 = mid_screen + (Vector2(fx["pos"]) - mid_world) * px
		var t := clampf(float(fx["age"]) / float(fx["duration"]), 0.0, 1.0)
		var edge := ShipExplosionType.BLAST_RADIUS * px
		var grow := 1.0 - pow(1.0 - t, 3.0)
		if t < 0.12:
			draw_circle(c, minf(max_fill_r, lerpf(6.0, 26.0, t / 0.12) * (1.0 + float(fx["heft"]))), Color(1.0, 1.0, 0.9, 1.0 - t / 0.12 * 0.4))
		var core := clampf(edge * 0.35 * grow, 4.0, max_fill_r)
		draw_circle(c, core, Color(1.0, 0.55, 0.15, 0.55 * (1.0 - t)))
		draw_circle(c, core * 0.55, Color(1.0, 0.85, 0.4, 0.6 * (1.0 - t)))
		draw_arc(c, maxf(6.0, edge * grow), 0.0, TAU, 64, Color(1.0, 0.45, 0.2, 0.85 * (1.0 - t)), 2.5)
		draw_arc(c, edge, 0.0, TAU, 64, Color(1.0, 0.45, 0.2, 0.25 * (1.0 - t)), 1.0)


# ---------- sidewall shimmer and beam muzzle flash (Build 75, section 6e item 10) ----------

# A hit on a broadside lights that sidewall; a hit on the wedge lights the wedge. Hits on the
# hammerheads (no sidewall there) show nothing extra. More hits, a brighter shimmer.
# Build 99 (Options A & B): draw expanding violet EW interference bursts, tumbling hull debris,
# and blinking escape pod lifeboats on the battle map.
func _draw_ew_bursts_pods_and_debris(mid_world: Vector2, mid_screen: Vector2, px: float, view: Rect2, font: Font) -> void:
	var max_ew_r := minf(size.x, size.y) * 0.45
	for ewf in ew_burst_effects:
		var c: Vector2 = mid_screen + (Vector2(ewf["pos"]) - mid_world) * px
		var t := clampf(float(ewf["age"]) / float(ewf["duration"]), 0.0, 1.0)
		var r_full := float(ewf["radius"]) * px
		var grow := 1.0 - pow(1.0 - t, 2.5)
		var col := Color(0.78, 0.45, 1.0)
		draw_circle(c, clampf(r_full * grow, 6.0, max_ew_r), Color(col, 0.10 * (1.0 - t)))
		draw_arc(c, maxf(6.0, r_full * grow), 0.0, TAU, 56, Color(col, 0.85 * (1.0 - t)), 2.0)
		draw_arc(c, r_full, 0.0, TAU, 56, Color(col, 0.25 * (1.0 - t)), 1.0)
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
		var pulse := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.006)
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
	if hits <= 0 or not (side in ["port", "starboard", "wedge"]):
		return
	# Keep the list short in big fights: one shimmer per ship and side, refreshed by new hits.
	var target_id := str(target["id"])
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


# One shimmer drawn on a hull: a flickering pale band standing off the struck flank that lifts away
# as it fades, or a pale flare over the whole wedge. t runs 0..1 over the effect's life.
func _draw_shimmer(side: String, tons: int, centre: Vector2, facing: float, half_len: float, t: float, strength: float) -> void:
	var fade := (1.0 - t) * strength
	var flicker := 0.65 + 0.35 * sin(t * 38.0)
	if side == "wedge":
		var band := ShipSilhouetteType.place_points(ShipSilhouetteType.wedge(tons), centre, facing, half_len * (1.15 + 0.1 * t))
		draw_colored_polygon(band, Color(SHIMMER_COL, 0.3 * fade * flicker))
		return
	var flank := 1.0 if side == "starboard" else -1.0
	var line := ShipSilhouetteType.place_points(ShipSilhouetteType.sidewall_band(tons, flank, 0.15 * t), centre, facing, half_len)
	draw_polyline(line, Color(SHIMMER_COL, 0.18 * fade), maxf(5.0, half_len * 0.35), true)
	draw_polyline(line, Color(SHIMMER_COL, 0.85 * fade * flicker), maxf(1.5, half_len * 0.08), true)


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


# A short white-blue flash with four spikes at the muzzle, over in MUZZLE_FLASH_S.
func _draw_muzzle_flash(at: Vector2, age: float, half_len: float) -> void:
	if age >= MUZZLE_FLASH_S:
		return
	var k := 1.0 - age / MUZZLE_FLASH_S
	var r := maxf(3.0, half_len * 0.3) * (0.6 + 0.4 * k)
	draw_circle(at, r * 1.8, Color(0.5, 0.85, 1.0, 0.25 * k))
	draw_circle(at, r * 0.7, Color(1.0, 1.0, 1.0, 0.9 * k))
	for i in range(4):
		var dir := Vector2.from_angle(PI / 4.0 + float(i) * PI / 2.0)
		draw_line(at, at + dir * r * 2.2, Color(0.8, 0.95, 1.0, 0.7 * k), 1.0, true)


func _fire_ecm(ship: Dictionary, missiles_n: int, mql: int, from_point = null) -> Dictionary:
	var tech_ecm := int((ship.get("strategic_tech", {}) as Dictionary).get("ecm_mod", 0))
	var result := DefenseResolverType.resolve_ecm(ship, missiles_n, mql, game_time, ecm_rows, damage_rng, from_point, _grade(ship, "EWO"), _alert_mod(ship), ECM_COOLDOWN, DECOY_MIN_SALVO, OfficerTraitsType.ewo_ecm_mod(ship) + tech_ecm)
	if float(result["busy_remaining"]) > 0.0:
		_log("%s ECM is processing another salvo; %.1f s until ready." % [_shown_name(ship), float(result["busy_remaining"])])
		return {"kills": 0, "strength": 0, "fired": false}
	if not bool(result["fired"]):
		return {"kills": 0, "strength": 0, "fired": false}
	var strength := int(result["strength"])
	var kills := int(result["kills"])
	var decoy_note := ""
	var decoy_mount := ""
	if int(result["decoy_shift"]) > 0:
		var dm := str(result["decoy_mount"])
		var shift := int(result["decoy_shift"])
		decoy_note = " A %s decoy (+%d) is spent." % [dm.replace("_", " "), shift]
		decoy_mount = dm
		_record_event("decoy_spent", {"ship_id": str(ship["id"]), "mount": dm, "shift": shift})
	ecm_effects.append({"ship": ship, "age": 0.0, "duration": 0.8, "strength": strength})
	_fx_ecm_show(ship, strength, kills, from_point, str(result["side"]) == "wedge", decoy_mount)
	_record_event("ecm_fire", {"ship_id": str(ship["id"]), "strength": strength, "kills": kills})
	var sat_n := int(result.get("saturated", 0))
	var sat_note := " (-%d sat)" % sat_n if sat_n > 0 else ""
	_log("%s ECM engages at %s; %d missiles defeated.%s" % [
		_shown_name(ship), "the wedge (+12)" if str(result["side"]) == "wedge" else "strength %d%s" % [strength, sat_note], kills, decoy_note])
	return {"kills": kills, "strength": strength, "fired": true}


func _fire_point_defense(ship: Dictionary, missiles_n: int, mql: int, on_wedge: bool = false, from_point = null, silent_if_busy: bool = false, power_fraction: float = 1.0) -> Dictionary:
	if missiles_n <= 0 or power_fraction <= 0.0:
		return {"kills": 0, "boxes": 0, "power": 0.0, "mount": "", "fraction": 0.0}
	var tech_pd := float((ship.get("strategic_tech", {}) as Dictionary).get("pd_mod", 0.0))
	var adm_pd := maxf(0.0, float(_active_admiral_for(ship).get("pd_bonus", 0.0)))
	var result := DefenseResolverType.resolve_point_defense(ship, missiles_n, mql, game_time, active_rows, damage_rng, on_wedge, PD_COOLDOWN, _grade(ship, "ATO"), _alert_mod(ship), from_point, power_fraction, OfficerTraitsType.ato_pd_mod(ship) + tech_pd + adm_pd)
	var boxes := int(result["boxes"])
	var mount := str(result.get("mount", ""))
	if boxes <= 0:
		if not silent_if_busy:
			var mlabel := mount.replace("_", " ") if mount != "" else "facing"
			_log("%s %s point defense cannot engage (cooling down or destroyed)." % [_shown_name(ship), mlabel])
		return {"kills": 0, "boxes": 0, "power": 0.0, "mount": mount, "fraction": 0.0}
	var kills := int(result["kills"])
	var power := float(result["power"])
	var frac := float(result.get("fraction", 1.0))
	pd_effects.append({"ship": ship, "age": 0.0, "duration": 0.55, "shots": boxes})
	_fx_pd_show(ship, boxes, kills, from_point)
	_record_event("point_defense_fire", {"ship_id": str(ship["id"]), "boxes": boxes, "power": power, "kills": kills, "mount": mount, "share": roundi(frac * 100.0)})
	if not silent_if_busy:
		var share_note := " (%d%% array)" % roundi(frac * 100.0) if frac < 0.99 else ""
		_log("%s %s point defense fires%s (power %.2f); %d missiles destroyed. Cooldown %.1f s." % [
			_shown_name(ship), mount.replace("_", " "), share_note, power, kills, PD_COOLDOWN])
	return {"kills": kills, "boxes": boxes, "power": power, "mount": mount, "fraction": frac}


# Build 91 (owner): allied ships that are not the target of a salvo and not under immediate threat
# themselves fire point defense at enemy salvos passing within SCREEN_PD_RANGE hexes.
func _screen_passing_salvo(m: Dictionary) -> void:
	if bool(m["dead"]) or int(m["n"]) <= 0:
		return
	var target: Dictionary = m["target"]
	var tid := str(target.get("id", ""))
	var target_hostile := _is_hostile(target)
	if not target_hostile and not m.has("detected_at"):
		return
	var mpos := Vector2(m["pos"])
	var screened_by: Dictionary = m.get("screen_pd_by", {})
	var sgrid: SpatialGridType = spatial_grid_hostile if target_hostile else spatial_grid_friendly
	var screen_candidates: Array = sgrid.query_radius(mpos, SCREEN_PD_RANGE) if sgrid.size() > 0 else _allies_of(target)
	for ally in screen_candidates:
		if bool(m["dead"]) or int(m["n"]) <= 0:
			break
		var aid := str(ally["id"])
		if aid == tid or not bool(ally["alive"]) or screened_by.has(aid):
			continue
		if not StealthType.defenses_on(ally, game_time) or _alert(ally) == "ease":
			continue
		var dist := mpos.distance_to(Vector2(ally["pos"]))
		if dist > SCREEN_PD_RANGE:
			continue
		if DamageResolverType.is_wedge_hit(ally, mpos):
			continue
		if _ship_under_threat(ally, SCREEN_SELF_THREAT_RANGE):
			continue
		var r := _fire_point_defense(ally, int(m["n"]), int(m["mql"]), false, mpos, true)
		if int(r["boxes"]) <= 0:
			continue
		screened_by[aid] = true
		m["screen_pd_by"] = screened_by
		var kills := int(r["kills"])
		m["n"] = maxi(0, int(m["n"]) - kills)
		_xp(ally, "ATO", kills)
		var mlabel := str(r.get("mount", "")).replace("_", " ")
		_log("[color=#9fd8ff]%s screens %s: %s PD engages passing salvo #%d (%.1f hexes, power %.2f); %d destroyed (%d left).[/color]" % [
			_shown_name(ally), _shown_name(target), mlabel, int(m["id"]), dist, float(r["power"]), kills, int(m["n"])])
		if int(m["n"]) <= 0:
			m["dead"] = true
			_record_event("salvo_destroyed", {"salvo_id": int(m["id"]), "stage": "screen_pd"})
			flash.append({"pos": mpos, "text": "screened!", "age": 0.0})
			_log("[color=#80ff99]Salvo #%d destroyed by %s's screening point defense![/color]" % [int(m["id"]), _shown_name(ally)])


# ---------- escorts (C5.143) ----------

# Start of each cycle: a ship set to escort its partner makes a crew check. On a pass it escorts
# for the whole cycle (C5.143). A bridge down to its circles adds its penalty.
# Who a ship escorts: the flagship, or (for the flagship itself) the nearest other living friendly.
func _escort_partner(s: Dictionary) -> Dictionary:
	if _is_hostile(s):
		return _ship(str(s.get("ai_escort_of", "")))
	var flag := _flagship()
	if not flag.is_empty() and str(flag["id"]) != str(s["id"]):
		return flag
	var best := {}
	var best_d := INF
	for other in friendlies:
		if str(other["id"]) == str(s["id"]) or not bool(other["alive"]):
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
		var roll := randi_range(1, 10)
		s["escort_ok"] = roll <= need and not bool(bridge["gone"])
		if bool(s["escort_ok"]):
			_xp(s, "CREW", 1)
		_record_event("escort_check", {"ship_id": str(s["id"]), "roll": roll, "need": need, "passed": bool(s["escort_ok"])})
		_log("%s escort check for %s: rolled %d (needs %d or less), %s." % [_shown_name(s), _shown_name(partner), roll, need,
			"escorting this cycle" if bool(s["escort_ok"]) else "[color=orange]failed, not escorting this cycle[/color]"])


# Point defense an escort adds against a salvo hitting its partner. HOUSE (2D adaptation of
# "adjacent to the Impact Window"): the escort must be within ESCORT_PD_RANGE of the target, on the
# side the salvo comes from, and not have its own wedge in the way. It rolls its own kills.
func _escort_point_defense(target: Dictionary, missiles_n: int, mql: int, from_point) -> int:
	if from_point == null:
		return 0
	var total := 0
	var left := missiles_n
	for escort in _allies_of(target):
		if left <= 0:
			break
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


# ---------- display ----------

func _ship_card_data(sh: Dictionary) -> Dictionary:
	var d: Dictionary = sh["data"]
	var ship_orders: Array = []
	for order in queue:
		if order.get("kind") == "salvo" and str(order.get("ship_id", "")) == str(sh["id"]):
			ship_orders.append(order)
	var tubes: Array = []
	for launcher in sh.get("launcher_boxes", []):
		var tube_id := str(launcher["id"])
		var cell := {"label": tube_id.trim_prefix("tube-"), "state": "ready", "fraction": 0.0, "detail": ""}
		if bool(launcher.get("destroyed", false)):
			cell["state"] = "destroyed"
		else:
			var remaining := maxf(0.0, float(launcher["ready_at"]) - game_time)
			var reserved := ""
			for order in ship_orders:
				if tube_id in order.get("launcher_ids", []):
					reserved = "#%d" % int(order["order_id"])
					break
			if remaining > 0.0:
				cell["state"] = "cooling"
				cell["fraction"] = remaining / LAUNCHER_COOLDOWN
				cell["detail"] = "%.1fs" % remaining
			elif reserved != "":
				cell["state"] = "reserved"
				cell["detail"] = reserved
		tubes.append(cell)
	var pd: Array = []
	for box in DefenseResolverType.effective_pd_boxes(sh):
		var pd_remaining := maxf(0.0, float(box["ready_at"]) - game_time)
		pd.append({"label": str(box["id"]).trim_prefix("pd-"), "state": "cooling" if pd_remaining > 0.0 else "ready", "fraction": pd_remaining / PD_COOLDOWN, "detail": ""})
	var ecm := DefenseResolverType.ecm_status(sh, game_time)
	var launcher_status := _launcher_status(sh)
	var pd_status := DefenseResolverType.pd_status(sh, game_time)
	var cm_remaining := maxf(0.0, float(sh.get("cm_ready_at", 0.0)) - game_time)
	# Build 76: an enemy's numbers follow identification. None: nothing. Classified: the class's
	# hull, tube and PD counts, but not its damage or stores. Identified (or out of the fight): all.
	var intel := "full"
	if _is_hostile(sh) and bool(sh["alive"]):
		match _id_stage(sh):
			ID_NONE:
				intel = "none"
			ID_CLASSED:
				intel = "class"
	if intel != "full":
		tubes = []
		pd = []
	return {
		"intel": intel,
		"class_tubes": (sh.get("launcher_boxes", []) as Array).size(),
		"class_pd": (sh.get("pd_boxes", []) as Array).size(),
		"name": _shown_name(sh),
		"alive": bool(sh["alive"]),
		"side": str(sh.get("side", "friendly")),
		"status": _ship_status_text(sh),
		"condition": _ship_condition(sh),
		"chips": _ship_chips(sh),
		"crew": _crew_card_data(sh),
		"boarding": _boarding_card_data(sh),
		"groups": _group_badge(sh),
		"navy_type": "%s  %s   %.2f hex/s" % [str(d.get("navy", "")) if _id_stage(sh) != ID_NONE else "", str(d.get("type", "")) if _id_stage(sh) != ID_NONE else "class unknown", float(sh["vel"].length())],
		"hull": int(sh["hull"]), "hull_max": int(sh["hull_max"]),
		"magazine": int(sh["magazine"]), "magazine_max": int(sh["magazine_max"]),
		"cm": int(sh["cm_magazine"]), "cm_max": int(sh.get("cm_magazine_max", sh["cm_magazine"])),
		"tubes": tubes,
		"ready_launchers": int(launcher_status["ready"]), "total_launchers": tubes.size(),
		"pd": pd, "ready_pd": int(pd_status["ready"]), "total_pd": pd.size(),
		"ecm_ready": bool(ecm["ready"]), "ecm_remaining": float(ecm["remaining"]),
		"cm_remaining": cm_remaining,
		"pod_layer": bool(sh.get("pod_layer", false)),
		"pods_left": int(sh.get("pods_left", 0)),
		"pods_max": int(sh.get("pods_max", 0)),
		"pod_roll_rate": int(sh.get("pod_roll_rate", 0)),
		"pod_roll_rate_max": int(sh.get("pod_roll_rate_max", 0)),
		"pod_bays_damaged": int(sh.get("pod_bays_damaged", 0)),
		"clac_carrier": bool(sh.get("clac_carrier", false)),
		"lac_bays_max": int(sh.get("lac_bays_max", 0)),
		"lac_embarked_cnt": (sh.get("lac_embarked", []) as Array).size(),
		"lac_deployed_cnt": lac_ops.deployed_count(sh) if lac_ops != null else 0,
		"lac_launch_rate": int(sh.get("lac_launch_rate", 0)),
		"lac_launch_rate_max": int(sh.get("lac_launch_rate_max", 0)),
		"lac_bays_damaged": int(sh.get("lac_bays_damaged", 0)),
		"is_lac_squadron": bool(sh.get("is_lac_squadron", false)),
		"craft_alive": int(sh.get("craft_alive", 6)),
		"craft_max": int(sh.get("craft_max", 6)),
		"lac_role": str(sh.get("lac_role", "")),
		"links_own": int(FireControlLinksType.pooled_link_budget(sh, friendlies if str(sh.get("side", "friendly")) == "friendly" else hostiles, missiles)["own_cap"]),
		"links_pool_used": int(FireControlLinksType.pooled_link_budget(sh, friendlies if str(sh.get("side", "friendly")) == "friendly" else hostiles, missiles)["used"]),
		"links_pool_cap": int(FireControlLinksType.pooled_link_budget(sh, friendlies if str(sh.get("side", "friendly")) == "friendly" else hostiles, missiles)["pool_cap"]),
		"links_contributors": int(FireControlLinksType.pooled_link_budget(sh, friendlies if str(sh.get("side", "friendly")) == "friendly" else hostiles, missiles)["contributors"]),
		"apollo_active": bool(FireControlLinksType.pooled_link_budget(sh, friendlies if str(sh.get("side", "friendly")) == "friendly" else hostiles, missiles)["apollo"]),
		"q_ship": QShipOpsType.is_qship(sh),
		"q_disguised": QShipOpsType.is_disguised(sh),
		"q_alpha_cycles": int(sh.get("q_alpha_cycles", 0)),
		"sidewalls": _sidewall_card_data(sh),
		"wedge_side": str(sh.get("wedge_side", "")),
		"wedge_rolling": float(sh.get("wedge_roll_left", 0.0)) > 0.0,
		"wedge_target": str(sh.get("wedge_target", "")),
	}


func _sidewall_card_data(sh: Dictionary) -> Dictionary:
	var sw_down := DamageResolverType.sidewalls_down(sh)
	var sw_lost_d: Dictionary = sh.get("sidewall_lost", {})
	var pt := DamageResolverType.sidewall_track(sh, "port")
	var st := DamageResolverType.sidewall_track(sh, "starboard")
	var ft := DamageResolverType.sidewall_track(sh, "forward")
	var p_steps := maxi(1, pt.size() - 1)
	var s_steps := maxi(1, st.size() - 1)
	var p_frac := 0.0 if sw_down else clampf(1.0 - float(mini(int(sw_lost_d.get("port", 0)), p_steps)) / float(p_steps), 0.0, 1.0)
	var s_frac := 0.0 if sw_down else clampf(1.0 - float(mini(int(sw_lost_d.get("starboard", 0)), s_steps)) / float(s_steps), 0.0, 1.0)
	return {
		"port": DamageResolverType.sidewall_value(sh, "port"),
		"starboard": DamageResolverType.sidewall_value(sh, "starboard"),
		"forward": DamageResolverType.sidewall_value(sh, "forward"),
		"aft": DamageResolverType.sidewall_value(sh, "aft"),
		"port_frac": p_frac,
		"stbd_frac": s_frac,
		"down": sw_down,
		"bubble": ft.size() > 1,
	}


# Short status line for the ship card. On the book damage model it also shows structure left,
# the current sidewall values and the wedge, since those decide how much damage gets through.
# One word for the top-right of the ship card.
func _ship_condition(sh: Dictionary) -> String:
	if not bool(sh["alive"]):
		if bool(sh.get("withdrawn", false)):
			return "WITHDRAWN"
		if bool(sh.get("captured", false)):
			return "CAPTURED"
		if bool(sh.get("struck", false)):
			return "STRUCK COLORS"
		return "EXPLODED" if bool(sh.get("exploded", false)) else "DESTROYED"
	return "DISABLED" if _disabled_reason(sh) != "" else "OPERATIONAL"


# Status chips for the ship card: only what is true right now, coloured by how much it matters.
func _ship_chips(sh: Dictionary) -> Array:
	var chips: Array = []
	if not bool(sh["alive"]):
		if not _is_hulk(sh):
			return chips
		# Build 94: show struck/captured status, damage, SI, and boarding progress on hulks.
		if bool(sh.get("captured", false)):
			var cap_by := str(sh.get("captured_by", "friendly"))
			chips.append({"text": "PRIZE CREW %d" % roundi(float(sh.get("prize_crew", 0.0))), "kind": "good" if cap_by == "friendly" else "bad"})
			if float(sh.get("holdouts", 0.0)) >= 1.0 and game_time < float(sh.get("holdout_until", 0.0)):
				chips.append({"text": "HOLDOUTS ~%d" % roundi(float(sh.get("holdouts", 0.0))), "kind": "warn"})
		else:
			chips.append({"text": "STRUCK COLORS", "kind": "warn"})
		if sh.has("boarding"):
			var bf: Dictionary = sh["boarding"]
			var b_pct := roundi(float(bf.get("control", 0.0)))
			var b_kind := "good" if str(bf.get("side", "")) == "friendly" else "bad"
			chips.append({"text": "BOARDERS %d%%" % b_pct, "kind": b_kind})
			if float(bf.get("control", 0.0)) >= 50.0:
				chips.append({"text": "BRIDGE TAKEN", "kind": b_kind})
		var in_craft := 0
		for bc in boarding_craft:
			if str(bc.get("target_id", "")) == str(sh["id"]) and str(bc.get("mode", "")) == "attack":
				in_craft += 1
		if in_craft > 0:
			chips.append({"text": "INBOUND %d CRAFT" % in_craft, "kind": "info"})
		var h_dis := _disabled_reason(sh)
		if h_dis != "":
			chips.append({"text": h_dis.to_upper(), "kind": "bad"})
		if DamageResolverType.uses_book_model(sh):
			var h_si: Array = sh["data"].get("internals", {}).get("structural_integrity", [])
			var h_si_left := maxi(0, h_si.size() - int(sh.get("si_hits", 0)))
			chips.append({"text": "SI %d/%d" % [h_si_left, h_si.size()], "kind": "bad" if h_si_left * 3 <= h_si.size() else "warn"})
		return chips
	var disabled := _disabled_reason(sh)
	if disabled != "":
		chips.append({"text": disabled.to_upper(), "kind": "bad"})
	var rolling: bool = float(sh.get("wedge_roll_left", 0.0)) > 0.0
	if rolling:
		chips.append({"text": "ROLLING", "kind": "warn"})
	elif str(sh.get("wedge_side", "")) != "":
		chips.append({"text": "WEDGE %s" % ("PORT" if str(sh["wedge_side"]) == "port" else "STBD"), "kind": "info"})
	if bool(sh.get("coast", false)):
		chips.append({"text": "COAST", "kind": "info"})
	if sh.has("boarding"):
		var bf_live: Dictionary = sh["boarding"]
		var b_live_kind := "good" if str(bf_live.get("side", "")) == "friendly" else "bad"
		chips.append({"text": "BOARDERS %d%%" % roundi(float(bf_live.get("control", 0.0))), "kind": b_live_kind})
		if float(bf_live.get("control", 0.0)) >= 50.0:
			chips.append({"text": "BRIDGE TAKEN", "kind": b_live_kind})
	if int(sh.get("craft_left", 0)) > 0 and (not _is_hostile(sh) or _id_stage(sh) >= ID_NAMED):
		chips.append({"text": "CRAFT %d" % int(sh["craft_left"]), "kind": "info"})
	if SilentRunningType.is_silent(sh):
		chips.append({"text": "SILENT", "kind": "info"})
	elif SilentRunningType.is_waking(sh):
		chips.append({"text": "GOING LOUD %ds" % int(ceil(SilentRunningType.wake_left(sh, game_time))), "kind": "warn"})
	if StealthType.is_dark(sh) and not _is_hostile(sh):
		chips.append({"text": "DARK", "kind": "info"})
	elif StealthType.is_waking(sh) and not _is_hostile(sh):
		var wake_step := StealthType.next_step(sh, game_time)
		chips.append({"text": "WAKING: %s %ds" % [str(wake_step.get("what", "")).to_upper(), int(ceil(float(wake_step.get("left", 0.0))))], "kind": "warn"})
	if bool(sh.get("escort_ok", false)):
		var e_res := int(sh.get("escort_pd_reserve", 0))
		chips.append({"text": "ESCORT" if e_res <= 0 else "ESCORT (HOLD %d%%)" % e_res, "kind": "good"})
	if bool(sh.get("overthrust", false)):
		chips.append({"text": "OVERTHRUST", "kind": "warn"})
	if bool(sh.get("eng_priority_drive", false)):
		chips.append({"text": "DRIVE DC", "kind": "info"})
	if _sensors_fouled(sh):
		chips.append({"text": "FOULED %ds" % int(ceil(float(sh["sensors_fouled_until"]) - game_time)), "kind": "bad"})
	if _is_tired(sh) and not _is_hostile(sh):
		chips.append({"text": "TIRED", "kind": "warn"})
	var aw_chip := str(sh.get("auto_wedge", "manual"))
	if aw_chip != "manual" and not _is_hostile(sh):
		chips.append({"text": "AUTO-WEDGE %s" % aw_chip.substr(0, 3).to_upper(), "kind": "info"})
	var so_chip := str(sh.get("standing_order", "none"))
	if so_chip != "none" and not _is_hostile(sh):
		chips.append({"text": "ORDER: %s" % so_chip.to_upper(), "kind": "good"})
	if bool(sh.get("ai_withdraw", false)):
		chips.append({"text": "WITHDRAWING", "kind": "warn"})
	var form := _formation_of(sh)
	if not form.is_empty():
		var lead := _formation_guide(sh)
		var is_guide := not lead.is_empty() and str(lead["id"]) == str(sh["id"])
		chips.append({"text": "%s%s" % [_formation_name(str(form["type"])).to_upper(), "  LEAD" if is_guide else ""], "kind": "info"})
	var bridge := _bridge_state(sh)
	if not bool(bridge["gone"]) and bool(bridge["impaired"]):
		chips.append({"text": "BRIDGE %+d" % int(bridge["penalty"]), "kind": "warn"})
	if DamageResolverType.uses_book_model(sh):
		var si_track: Array = sh["data"].get("internals", {}).get("structural_integrity", [])
		var si_left := maxi(0, si_track.size() - int(sh.get("si_hits", 0)))
		var si_kind := "info"
		if si_left * 3 <= si_track.size():
			si_kind = "bad"
		elif si_left * 3 <= si_track.size() * 2:
			si_kind = "warn"
		chips.append({"text": "SI %d/%d" % [si_left, si_track.size()], "kind": si_kind})
		var port := DamageResolverType.sidewall_value(sh, "port")
		var stbd := DamageResolverType.sidewall_value(sh, "starboard")
		chips.append({"text": "SW P%+d  S%+d" % [port, stbd], "kind": "warn" if mini(port, stbd) < 0 else "info"})
	return chips


# Build 97: Crew section of the ship card with full 4-tier tooltips (CO/Character, Officer, Crew, Ship).
func _co_card_data(sh: Dictionary) -> Dictionary:
	var cap: Dictionary = sh.get("captain", {})
	if cap.is_empty():
		return {}
	var hostile_sh := _is_hostile(sh)
	var co_known := (not hostile_sh) or state == "over" or bool(cap.get("known", false))
	if not co_known:
		return {}
	var side_ships: Array = hostiles if hostile_sh else friendlies
	var rank_str := _captain_rank(sh, side_ships)
	var pname_id := str(cap.get("personality", "steady"))
	var pname := OfficerPersonalityType.display_name(pname_id)
	var blurb := str(OfficerPersonalityType.field(pname_id, "blurb"))
	var cid := str(cap.get("character_id", ""))
	var rchar: Dictionary = OfficerTraitsType.character_info(cid)
	var is_rare := not rchar.is_empty()
	var cas := str(cap.get("casualty", ""))
	var tip_lines := PackedStringArray()
	tip_lines.append("[CHARACTER / CO] %s %s" % [rank_str, str(cap.get("name", ""))])
	tip_lines.append("Personality: %s — %s" % [pname, blurb])
	if is_rare:
		tip_lines.append("Rarity: %s" % str(rchar.get("rarity", "Rare")))
		tip_lines.append("Perk: %s" % str(rchar.get("perk", "")))
		tip_lines.append("Drawback: %s" % str(rchar.get("drawback", "")))
	if cas == "wia":
		tip_lines.append("Status: Wounded on the bridge (character perk offline this battle).")
	elif cas == "acting":
		tip_lines.append("Status: Acting CO (assumed command after CO fell on the bridge).")
	return {
		"known": true,
		"label": "%s %s" % [rank_str, str(cap.get("name", ""))],
		"personality": pname,
		"rare": is_rare,
		"casualty": cas,
		"tooltip": "\n".join(tip_lines),
	}


func _crew_card_data(sh: Dictionary) -> Dictionary:
	var co_data := _co_card_data(sh)
	if _is_hostile(sh) and state != "over":
		return {"known": false, "co": co_data}
	var officers: Array = []
	for role in GRADE_ROLES:
		var eff_grade := _grade(sh, role)
		var off: Dictionary = _officer(sh, role)
		var oname := "Ship's Company" if role == "CREW" else str(off.get("name", "Assigned Officer"))
		var cas := str(off.get("casualty", ""))
		var o_traits: Array = Array(off.get("traits", []))
		var has_good := false
		var has_bad := false
		var tip_lines := PackedStringArray()
		tip_lines.append("[%s] %s — %s" % [role, OfficerTraitsType.role_title(role), oname])
		tip_lines.append("Grade: %s (%s)" % [GRADE_NAMES.get(eff_grade, eff_grade), OfficerTraitsType.role_grade_effect(role, eff_grade)])
		if not _is_hostile(sh) and not off.is_empty():
			tip_lines.append("Career: %d / %d XP · %d battles" % [int(off.get("xp", 0)), CampaignStateType.XP_PER_GRADE, int(off.get("battles", 0))])
		if cas != "":
			tip_lines.append("Status: %s on the bridge (deputy at -1 grade; officer traits offline)" % ("KIA" if cas == "kia" else "WIA"))
		for tid in o_traits:
			var tinfo: Dictionary = OfficerTraitsType.trait_info(str(tid))
			if tinfo.is_empty():
				continue
			if bool(tinfo["good"]):
				has_good = true
			else:
				has_bad = true
			tip_lines.append("Officer Trait — %s: %s" % [str(tinfo["name"]), str(tinfo["effect"])])
		officers.append({
			"role": role,
			"grade": eff_grade,
			"casualty": cas,
			"has_good_trait": has_good and cas == "",
			"has_bad_trait": has_bad and cas == "",
			"tooltip": "\n".join(tip_lines),
		})
	var traits: Array = []
	for trait_id in sh.get("traits", []):
		var tid_s := str(trait_id)
		if SHIP_TRAITS.has(tid_s):
			var tdef: Dictionary = SHIP_TRAITS[tid_s]
			var scope_s := str(tdef.get("scope", "crew"))
			var scope_hdr := "SHIP HULL TRAIT" if scope_s == "ship" else "CREW TRAIT"
			var tip_s := "[%s] %s\nEffect: %s\nHow: %s" % [scope_hdr, str(tdef["name"]), str(tdef["effect"]), _trait_how(tid_s)]
			traits.append({
				"name": str(tdef["name"]),
				"scope": scope_s,
				"good": bool(tdef["good"]),
				"tooltip": tip_s,
			})
	return {
		"known": true,
		"co": co_data,
		"alert": str(ALERT_TAGS.get(_alert(sh), "")),
		"stamina": _stamina(sh),
		"worn": _alert_level_mod(sh) < 0,
		"officers": officers,
		"traits": traits,
	}


# Build 94: boarding status snapshot for the ship card (active fight, inbound craft, or prize crew).
func _boarding_card_data(sh: Dictionary) -> Dictionary:
	var in_craft := 0
	var in_marines := 0
	var in_eta := INF
	var in_side := "friendly"
	var sid := str(sh["id"])
	for bc in boarding_craft:
		if str(bc.get("target_id", "")) == sid and str(bc.get("mode", "")) == "attack":
			in_craft += 1
			in_marines += int(bc.get("marines", 0))
			in_side = str(bc.get("side", "friendly"))
			var d := Vector2(bc["pos"]).distance_to(Vector2(sh["pos"]))
			var spd := maxf(0.1, float(BoardingType.CRAFT_SPEED))
			in_eta = minf(in_eta, d / spd)
	if sh.has("boarding"):
		var f: Dictionary = sh["boarding"]
		var crippled := bool(sh["alive"]) and (bool(_bridge_state(sh)["gone"]) or _remaining_impeller_fraction(sh) <= 0.0)
		var bonus_str := BoardingType.bonus_reason(bool(sh.get("struck", false)), crippled, bool(f.get("surprised", false)))
		return {
			"mode": "active",
			"side": str(f.get("side", "friendly")),
			"control": float(f.get("control", 0.0)),
			"marines": roundi(float(f.get("marines", 0.0))),
			"defenders": roundi(float(sh.get("defenders_left", 0.0))),
			"bonus": bonus_str,
			"next_s": maxf(0.0, float(f.get("next_t", game_time)) - game_time),
			"inbound_craft": in_craft,
			"inbound_marines": in_marines,
		}
	if bool(sh.get("captured", false)):
		var holdout_left := maxf(0.0, float(sh.get("holdout_until", 0.0)) - game_time)
		return {
			"mode": "captured",
			"captured_by": str(sh.get("captured_by", "friendly")),
			"side": str(sh.get("captured_by", "friendly")),
			"prize_crew": roundi(float(sh.get("prize_crew", 0.0))),
			"holdouts": roundi(float(sh.get("holdouts", 0.0))) if holdout_left > 0.0 else 0,
			"holdout_left": holdout_left,
			"inbound_craft": in_craft,
		}
	if in_craft > 0:
		return {
			"mode": "inbound",
			"side": in_side,
			"inbound_craft": in_craft,
			"inbound_marines": in_marines,
			"inbound_eta": 0.0 if in_eta == INF else in_eta,
		}
	return {}


func _ship_status_text(sh: Dictionary) -> String:
	if not bool(sh["alive"]):
		if bool(sh.get("captured", false)):
			return "CAPTURED"
		if bool(sh.get("struck", false)):
			return "STRUCK COLORS"
		return "EXPLODED" if bool(sh.get("exploded", false)) else "DESTROYED"
	var disabled := _disabled_reason(sh)
	var parts := PackedStringArray(["DISABLED" if disabled != "" else "OPERATIONAL"])
	if not _is_hostile(sh):
		# Short tags for officers who are not Average, e.g. "EWO+ HELM-" (+ Veteran, ++ Elite, - Poor).
		var tags := PackedStringArray()
		for role in GRADE_ROLES:
			var g := _grade(sh, role)
			if g != "AVG":
				tags.append(role + str({"POOR": "-", "VETERAN": "+", "ELITE": "++"}.get(g, "")))
		if not tags.is_empty():
			parts.append(" ".join(tags))
		parts.append("%s %d%%%s" % [str(ALERT_TAGS.get(_alert(sh), "")), int(round(_stamina(sh))), "  WORN OUT" if _alert_level_mod(sh) < 0 else ""])
	var bridge := _bridge_state(sh)
	if not bool(bridge["gone"]) and bool(bridge["impaired"]):
		parts.append("BRIDGE %+d" % int(bridge["penalty"]))
	if DamageResolverType.uses_book_model(sh):
		var si_track: Array = sh["data"].get("internals", {}).get("structural_integrity", [])
		parts.append("SI %d/%d" % [maxi(0, si_track.size() - int(sh.get("si_hits", 0))), si_track.size()])
		parts.append("SW P%+d S%+d" % [DamageResolverType.sidewall_value(sh, "port"), DamageResolverType.sidewall_value(sh, "starboard")])
	var rolling: bool = float(sh.get("wedge_roll_left", 0.0)) > 0.0
	if bool(sh.get("coast", false)):
		parts.append("COASTING")
	if StealthType.is_dark(sh) and not _is_hostile(sh):
		parts.append("DARK")
	elif StealthType.is_waking(sh) and not _is_hostile(sh):
		parts.append("WAKING %ds" % int(ceil(StealthType.ready_left(sh, game_time))))
	if bool(sh.get("escort_ok", false)):
		parts.append("ESCORTING")
	if rolling:
		parts.append("ROLLING")
	elif str(sh.get("wedge_side", "")) != "":
		parts.append("WEDGE %s" % ("PORT" if str(sh["wedge_side"]) == "port" else "STBD"))
	return "  ".join(parts)


# Snapshot for the salvo card: plain values only.
func _salvo_card_data(m: Dictionary) -> Dictionary:
	var target: Dictionary = m.get("target", {})
	var distance := Vector2(m.get("pos", Vector2.ZERO)).distance_to(Vector2(target.get("pos", Vector2.ZERO)))
	var powered := bool(m.get("powered", true))
	var exhausted := bool(m.get("drive_exhausted", false))
	var remaining := float(m.get("powered_seconds_remaining", 0.0))
	var maximum := float(m.get("powered_seconds_max", 0.0))
	var available := remaining if powered else maximum
	var required := MissileControllerType.estimated_powered_time(distance, MISSILE_SPEED)
	var flight_state := "POWERED" if powered else ("DRIVE EXHAUSTED" if exhausted else "BALLISTIC COAST")
	if int(m.get("link_id", 0)) > 0 and not bool(m.get("link_merged", false)):
		flight_state = "RV WAITING" if bool(m.get("rv_waiting", false)) else "TO RENDEZVOUS"
	elif bool(m.get("linked", false)):
		flight_state = "LINKED, " + flight_state
	if bool(m.get("lost", false)):
		flight_state = "LOST, DRIFTING"
	elif int(m.get("retargeted", 0)) > 0:
		flight_state += ", RETARGETED"
	var contact := "OWN SALVO"
	if _is_hostile_salvo(m):
		contact = contact_manager.quality_name("friendly", "salvo-%d" % int(m["id"]))
	var activation_in := -1.0
	if not powered and not exhausted:
		activation_in = maxf(0.0, float(m.get("activation_time", 0.0)) - game_time)
	return {
		"id": int(m["id"]),
		"owner": str(m.get("owner", "")),
		"target": _shown_name(target),
		"side": str(m.get("side", "friendly")),
		"state": flight_state,
		"count": int(m.get("n", 0)), "count_initial": int(m.get("n_initial", m.get("n", 0))),
		"endurance_remaining": remaining if powered else 0.0, "endurance_max": maximum,
		"available": available, "required": required,
		"reachable": MissileControllerType.can_reach(distance, available, MISSILE_SPEED),
		"distance": distance, "distance_max": start_range,
		"eta": distance / MISSILE_SPEED,
		"activation_in": activation_in,
		"probe": bool(m.get("probe", false)),
		"missile_type": str(m.get("missile_type", "standard")),
		"ballistic": not powered and not exhausted,
		"contact": contact,
	}


func _salvo_card_sig(m: Dictionary) -> String:
	var target: Dictionary = m.get("target", {})
	var dist := Vector2(m.get("pos", Vector2.ZERO)).distance_to(Vector2(target.get("pos", Vector2.ZERO)))
	var powered := bool(m.get("powered", true))
	var exhausted := bool(m.get("drive_exhausted", false))
	var act_in := maxf(0.0, float(m.get("activation_time", 0.0)) - game_time) if (not powered and not exhausted) else -1.0
	var cq := int(contact_manager.quality("friendly", "salvo-%d" % int(m["id"]))) if _is_hostile_salvo(m) else -1
	return "%d|%d|%d|%s|%s|%s|%d|%d|%s|%s|%s|%s|%d|%.1f|%.1f|%.1f|%s" % [
		int(m["id"]), int(m.get("n", 0)), int(m.get("n_initial", 0)),
		"1" if powered else "0", "1" if exhausted else "0", "1" if bool(m.get("lost", false)) else "0",
		int(m.get("retargeted", 0)), int(m.get("link_id", 0)),
		"1" if bool(m.get("link_merged", false)) else "0", "1" if bool(m.get("rv_waiting", false)) else "0",
		"1" if bool(m.get("linked", false)) else "0", str(m.get("missile_type", "standard")),
		cq, snappedf(float(m.get("powered_seconds_remaining", 0.0)), 0.1),
		snappedf(dist, 0.2), snappedf(act_in, 0.1), _shown_name(target),
	]


func _ship_card_sig(sh: Dictionary) -> String:
	var ticking := float(sh.get("cm_ready_at", 0.0)) > game_time or float(sh.get("ecm_ready_at", 0.0)) > game_time or _sensors_fouled(sh) or SilentRunningType.is_waking(sh) or StealthType.is_waking(sh) or float(sh.get("wedge_roll_left", 0.0)) > 0.0 or sh.has("boarding") or (bool(sh.get("captured", false)) and game_time < float(sh.get("holdout_until", 0.0)))
	if not ticking:
		for launcher in sh.get("launcher_boxes", []):
			if float((launcher as Dictionary)["ready_at"]) > game_time:
				ticking = true
				break
	if not ticking:
		for box in sh.get("pd_boxes", []):
			if float((box as Dictionary)["ready_at"]) > game_time:
				ticking = true
				break
	var sw_lost: Dictionary = sh.get("sidewall_lost", {})
	var pd_lost_tot := 0
	for pv in (sh.get("pd_lost", {}) as Dictionary).values():
		pd_lost_tot += int(pv)
	var b_sig := ""
	if sh.has("boarding"):
		var bf: Dictionary = sh["boarding"]
		b_sig = "%s:%.0f:%.0f:%.0f" % [str(bf.get("side", "")), float(bf.get("control", 0.0)), float(bf.get("marines", 0.0)), float(sh.get("defenders_left", 0.0))]
	return "%s|%s|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%.2f|%d|%d|%s|%d|%s|%s|%s|%s|%d|%d|%d|%d|%s|%s|%d|%d|%d|%d|%d|%d|%d|%s|%s|%d" % [
		str(sh["id"]), state, _id_stage(sh),
		1 if bool(sh["alive"]) else 0, 1 if bool(sh.get("struck", false)) else 0,
		1 if bool(sh.get("captured", false)) else 0, 1 if bool(sh.get("withdrawn", false)) else 0,
		1 if bool(sh.get("exploded", false)) else 0,
		int(sh["hull"]), int(sh["magazine"]), int(sh["cm_magazine"]),
		int(sh.get("launchers_lost", 0)), int(sh.get("si_hits", 0)),
		snappedf(Vector2(sh["vel"]).length(), 0.01),
		queue.size(), next_order_id, str(sh.get("alert", "")), roundi(float(sh.get("stamina", 100.0))),
		str(sh.get("wedge_side", "")), str(sh.get("standing_order", "none")),
		str(sh.get("auto_wedge", "manual")), _group_badge(sh),
		1 if bool(sh.get("coast", false)) else 0, 1 if bool(sh.get("overthrust", false)) else 0,
		1 if bool(sh.get("eng_priority_drive", false)) else 0, int(sh.get("formation_id", 0)),
		SilentRunningType.mode(sh), StealthType.mode(sh),
		int(sh.get("craft_left", 0)), boarding_craft.size(),
		int(sw_lost.get("port", 0)), int(sw_lost.get("starboard", 0)), pd_lost_tot,
		int(sh.get("pods_left", 0)), int(sh.get("pod_roll_rate", 0)),
		_disabled_reason(sh), b_sig + ("|qd:%d|qa:%d" % [1 if QShipOpsType.is_disguised(sh) else 0, int(sh.get("q_alpha_cycles", 0))]), int(floor(game_time * 10.0)) if ticking else 0,
	]


func _update_info() -> void:
	var selected_salvo := _find_salvo(selected_id)
	if selection_focus == "salvo" and not selected_salvo.is_empty() and not bool(selected_salvo.get("dead", false)):
		ship_card.visible = false
		salvo_card.visible = true
		var s_sig := _salvo_card_sig(selected_salvo)
		if s_sig != last_salvo_card_sig:
			last_salvo_card_sig = s_sig
			salvo_card.set_data(_salvo_card_data(selected_salvo))
		return
	if selected_ship == "":
		ship_card.visible = false
		salvo_card.visible = false
		return
	var sh: Dictionary = _ship(selected_ship)
	if sh.is_empty():
		ship_card.visible = false
		salvo_card.visible = false
		return
	salvo_card.visible = false
	ship_card.visible = true
	var c_sig := _ship_card_sig(sh)
	if c_sig != last_ship_card_sig:
		last_ship_card_sig = c_sig
		ship_card.set_data(_ship_card_data(sh))


func _update_status() -> void:
	_update_info()
	var sel: Dictionary = _find_salvo(selected_id)
	var incoming_items: Array = []
	for m in missiles:
		if not m["dead"] and not bool(m.get("lost", false)) and _is_hostile_salvo(m) and _detected(m):
			var m_tgt: Dictionary = m.get("target", {})
			if m_tgt.is_empty():
				continue
			var eta: float = Vector2(m["pos"]).distance_to(Vector2(m_tgt.get("pos", Vector2.ZERO))) / MISSILE_SPEED
			incoming_items.append({"id": int(m["id"]), "n": int(m["n"]), "eta": eta, "surprise": bool(m.get("surprise", false))})
	incoming_items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["eta"]) < float(b["eta"]))
	var incoming := PackedStringArray()
	for inc in incoming_items:
		incoming.append("#%d %d msl %.0fs%s" % [int(inc["id"]), int(inc["n"]), float(inc["eta"]), " SURPRISE" if bool(inc["surprise"]) else ""])
	var shown_inc := PackedStringArray()
	var max_inline := mini(incoming.size(), 5)
	for ii in range(max_inline):
		shown_inc.append(incoming[ii])
	var inc_summary := ""
	if incoming.size() > 0:
		var more_str := " (+%d more)" % (incoming.size() - max_inline) if incoming.size() > max_inline else ""
		inc_summary = "%d salvos: %s%s" % [incoming.size(), " · ".join(shown_inc), more_str]
	if not sel.is_empty():
		selected_label.text = "#%d (%d msl)" % [sel["id"], sel["n"]] + (("  |  " + inc_summary) if inc_summary != "" else "")
	else:
		selected_label.text = inc_summary
	selected_label.tooltip_text = "Incoming salvos (sorted by ETA):\n" + "\n".join(incoming) if not incoming.is_empty() else ""
	# The incoming row only shows while there is something incoming (or a salvo is selected).
	if cm_section_panel != null:
		cm_section_panel.visible = not incoming.is_empty() or not sel.is_empty() or state == "pause"
	time_label.text = "T+%.1f" % float(time_slider.value)
	throttle_label.text = _throttle_readout()
	if missile_type_option != null:
		var grp_ships := _launch_group_ships()
		if not grp_ships.is_empty():
			for mi in range(MissileTypesType.ORDER.size()):
				var mt_id := str(MissileTypesType.ORDER[mi])
				var cnt_m := 0
				for g_entry in grp_ships:
					var g_ship: Dictionary = g_entry["ship"]
					var g_sid := str(g_ship["id"])
					cnt_m += maxi(0, MissileTypesType.stock_of(g_ship, mt_id) - _reserved_missiles_of_type(g_sid, mt_id))
				missile_type_option.set_item_text(mi, "%s (%d)" % [MissileTypesType.display_name(mt_id), cnt_m])
	if state != "exec":
		_refresh_group_chips()
		_refresh_new_game_button()
		_style_replay_section(replay_mode)
	_refresh_pod_controls()
	_refresh_lac_controls()
	_refresh_qship_controls()
	_refresh_timeline()
	var estimate_target := _target_of(_active_friendly())
	if state == "plan" and _active_friendly()["alive"] and not estimate_target.is_empty():
		var estimate_shooter := _active_friendly()
		var group_capacity := 0
		if sync_mode_option.selected == 1:
			for entry in _launch_group_ships():
				var plan := _impact_plan_for_ship(entry["ship"])
				if bool(plan["feasible"]) and bool(plan["within_cycle"]) and bool(plan["within_endurance"]):
					group_capacity += _ship_launch_capacity_at(entry["ship"], float(plan["launch_delay"]))
		else:
			group_capacity = _group_launch_capacity_at(float(time_slider.value))
		_sync_launch_spin(group_capacity, false)
		var bear_plan := _tubes_bearing(estimate_shooter, estimate_target, float(estimate_shooter.get("plan_facing", estimate_shooter["facing"])))
		var est_n := int(launch_spin.value) if (off_bore_check.button_pressed or sync_mode_option.selected == 2) else mini(int(launch_spin.value), int(bear_plan["count"]))
		var e := _estimate(estimate_shooter, estimate_target, est_n)
		var cm_cost := _cm_cost(int(cm_spin.value))
		var cm_reserved := _reserved_countermissiles(str(estimate_shooter["id"]))
		var cm_available := maxi(0, int(estimate_shooter["cm_magazine"]) - cm_reserved)
		var cm_ready_at_selected := float(estimate_shooter.get("cm_ready_at", 0.0)) <= game_time + float(time_slider.value) and not _cm_order_conflicts(str(estimate_shooter["id"]), float(time_slider.value))
		var endurance := MissileControllerType.powered_endurance_for_size(int(estimate_shooter["missile_size"]))
		var powered_needed := MissileControllerType.estimated_powered_time(float(_range()), MISSILE_SPEED)
		# Only the numbers that change a firing decision; the time is on the time bar, the CM
		# numbers appear when a salvo is incoming, and warnings turn their tile amber.
		var cm_visible := cm_section_panel != null and cm_section_panel.visible
		var estimate_tiles: Array = [
			{"label": "SALVO", "value": "%d / %d   MQL %d" % [int(launch_spin.value), group_capacity, int(e["mql"])]},
			{"label": "TUBES BEAR", "value": "%d / %d%s" % [int(bear_plan["count"]), int(bear_plan["total"]), " +off" if off_bore_check.button_pressed else ""], "warn": int(bear_plan["count"]) < int(launch_spin.value) and not off_bore_check.button_pressed},
			{"label": "HITS > THROUGH", "value": "~%d > ~%d   %d%%%s" % [int(e["hits"]), int(e["through"]), int(round(float(e["chance"]) * 100.0)), " wedge" if bool(e["wedge"]) else ""], "warn": int(e["through"]) == 0 and int(e["hits"]) > 0},
		]
		if cm_visible:
			estimate_tiles.append({"label": "CM %d%%" % int(cm_spin.value), "value": "%d of %d   ~%.1f kills" % [cm_cost, cm_available, _cm_probable(estimate_shooter, float(cm_spin.value))], "warn": not cm_ready_at_selected})
		if not ballistic_check.button_pressed and powered_needed > endurance:
			estimate_tiles.append({"label": "POWER SHORT", "value": "%.0f / %.0f s" % [endurance, powered_needed], "warn": true})
		if sync_mode_option.selected == 1:
			var impact_summary := _impact_plan_summary()
			estimate_tiles.append({"label": "SYNC IMPACT", "value": impact_summary, "warn": "UNAVAILABLE" in impact_summary})
		elif sync_mode_option.selected == 2:
			var link_ok := 0
			var link_all := _launch_group_ships().size()
			for l_entry in _launch_group_ships():
				if LightSpeedType.lag_seconds(Vector2(l_entry["ship"]["pos"]).distance_to(Vector2(estimate_shooter["pos"]))) <= LINK_MAX_COORD_S:
					link_ok += 1
			estimate_tiles.append({"label": "LINKED SALVO", "value": "%d/%d ships in comms" % [link_ok, link_all], "warn": link_ok < 2})
		estimate_strip.set_tiles(_phase_tiles() + estimate_tiles)
	elif state == "plan" and _active_friendly()["alive"]:
		# Build 82: no contact (blind fire): still show how many tubes are ready and the salvo size.
		var blind_capacity := _group_launch_capacity_at(float(time_slider.value))
		_sync_launch_spin(blind_capacity, false)
		var tubes_ready := 0
		var tubes_total := 0
		var ammo_left := 0
		for entry in _launch_group_ships():
			var tube_ship: Dictionary = entry["ship"]
			tubes_ready += _reserve_launchers(tube_ship, 999, float(time_slider.value)).size()
			tubes_total += maxi(0, int(tube_ship["total_launchers"]) - int(tube_ship["launchers_lost"]))
			ammo_left += maxi(0, int(tube_ship["magazine"]) - _reserved_missiles(str(tube_ship["id"])))
		var blind_tiles: Array = [
			{"label": "SALVO", "value": "%d / %d   no contact" % [int(launch_spin.value), blind_capacity]},
			{"label": "TUBES READY", "value": "%d / %d" % [tubes_ready, tubes_total], "warn": tubes_ready == 0},
			{"label": "MISSILES", "value": "%d left" % ammo_left, "warn": ammo_left == 0},
		]
		estimate_strip.set_tiles(_phase_tiles() + blind_tiles)
	else:
		estimate_strip.set_tiles(_phase_tiles())
	_refresh_roster()
	if replay_mode and replay_log != null:
		replay_label.text = "T+%.2f / %.2f" % [replay_time, float(replay_log.duration)]
	else:
		replay_label.text = "Last cycle ready" if not replay_history.is_empty() else "Replay unavailable"
	replay_review_btn.disabled = replay_history.is_empty() or state not in ["plan", "over"] or replay_mode
	replay_cycle_option.disabled = replay_history.is_empty() or replay_mode
	replay_reset_camera_btn.disabled = not replay_mode
	replay_exit_btn.disabled = not replay_mode
	replay_slider.editable = replay_mode
	replay_play_btn.disabled = not replay_mode
	replay_prev_btn.disabled = not replay_mode
	replay_next_btn.disabled = not replay_mode
	replay_start_btn.disabled = not replay_mode
	replay_end_btn.disabled = not replay_mode
	commit_btn.disabled = state != "plan" or replay_mode
	launch_btn.disabled = state != "plan" or replay_mode
	# Build 81: with no contact held by the firing ship(s), Fire aims a blind salvo at a point.
	var blind_now := true
	for blind_entry in _launch_group_ships():
		if not (blind_entry["ship"] as Dictionary).is_empty() and _held_any(blind_entry["ship"]):
			blind_now = false
			break
	launch_btn.text = "Aim blind..." if blind_aiming else ("Fire blind" if blind_now else "Fire")
	_tint_button(launch_btn, BLIND_AIM_COL if blind_aiming else Color(0, 0, 0, 0))
	cm_btn.text = "Launch CM" if state != "plan" else "Queue CM"
	cm_btn.disabled = replay_mode
	resume_btn.disabled = state != "pause" or replay_mode
	thrust_slider.editable = not replay_mode
	launch_spin.editable = not replay_mode
	time_slider.editable = not replay_mode
	probe_check.disabled = replay_mode
	ballistic_check.disabled = replay_mode
	off_bore_check.disabled = replay_mode
	if broadside_btn != null:
		broadside_btn.disabled = replay_mode or state != "plan" or not bool(_active_friendly()["alive"])
	if strike_btn != null:
		strike_btn.disabled = replay_mode or state != "plan" or not bool(_active_friendly()["alive"])
	if withdraw_btn != null:
		var flag_ship := _side_decider(friendlies)
		withdraw_btn.text = "Cancel withdrawal" if withdraw_ops._any_withdrawing("friendly") else "Withdraw fleet"
		withdraw_btn.disabled = replay_mode or state != "plan" or flag_ship.is_empty() or not bool(flag_ship["alive"])
	if demand_btn != null:
		var demand_wait := strike_ops._demand_wait()
		if demand_queued:
			demand_btn.text = "Demand: queued"
		elif not pending_demand.is_empty():
			demand_btn.text = "Awaiting reply"
		elif demand_wait > 0:
			demand_btn.text = "Demand in %d s" % demand_wait
		else:
			demand_btn.text = "Demand surrender"
		demand_btn.disabled = replay_mode or state != "plan" or not pending_demand.is_empty() or (not demand_queued and (demand_wait > 0 or not _enemy_on_sensors()))
	if maneuver_btn != null:
		maneuver_btn.disabled = replay_mode or state != "plan" or not bool(_active_friendly()["alive"])
		maneuver_option.disabled = replay_mode
	wait_arc_check.disabled = replay_mode
	activation_spin.editable = not replay_mode
	sync_mode_option.disabled = replay_mode
	impact_delay_spin.editable = not replay_mode
	early_btn.disabled = replay_mode
	middle_btn.disabled = replay_mode
	late_btn.disabled = replay_mode
	if cm_posture_option != null:
		var pf := _active_friendly()
		var want: int = ["manual", "light", "standard", "heavy"].find(str(pf.get("cm_posture", "manual")))
		if want >= 0 and cm_posture_option.selected != want:
			cm_posture_option.select(want)
		cm_posture_option.disabled = replay_mode
		cm_reserve_spin.set_value_no_signal(float(pf.get("cm_reserve", 0)))
		cm_cover_check.set_pressed_no_signal(bool(pf.get("cm_cover", false)))
		escort_check.set_pressed_no_signal(bool(pf.get("escort_partner", false)))
		escort_check.disabled = replay_mode
		if escort_pd_reserve_spin != null:
			escort_pd_reserve_spin.set_value_no_signal(float(pf.get("escort_pd_reserve", 0)))
			escort_pd_reserve_spin.editable = not replay_mode
		if escort_pd_cap_spin != null:
			escort_pd_cap_spin.set_value_no_signal(float(pf.get("escort_pd_cap", 0)))
			escort_pd_cap_spin.editable = not replay_mode
		if auto_wedge_option != null:
			var aw_i: int = ["manual", "aggressive", "balanced", "cautious"].find(str(pf.get("auto_wedge", "manual")))
			if aw_i >= 0 and auto_wedge_option.selected != aw_i:
				auto_wedge_option.select(aw_i)
			auto_wedge_option.disabled = replay_mode
		if standing_order_option != null:
			var so_i: int = ["none", "engage", "screen", "standoff"].find(str(pf.get("standing_order", "none")))
			if so_i >= 0 and standing_order_option.selected != so_i:
				standing_order_option.select(so_i)
			standing_order_option.disabled = replay_mode
		if standing_posture_option != null:
			var sp_i: int = ["aggressive", "balanced", "cautious"].find(str(pf.get("standing_posture", "balanced")))
			if sp_i >= 0 and standing_posture_option.selected != sp_i:
				standing_posture_option.select(sp_i)
			standing_posture_option.disabled = replay_mode
		if overthrust_check != null:
			overthrust_check.set_pressed_no_signal(bool(pf.get("overthrust", false)))
			overthrust_check.disabled = replay_mode
		if drive_prio_check != null:
			drive_prio_check.set_pressed_no_signal(bool(pf.get("eng_priority_drive", false)))
			drive_prio_check.disabled = replay_mode
		if missile_type_option != null:
			missile_type_option.disabled = replay_mode
		if carryover_check != null:
			carryover_check.disabled = replay_mode or state != "plan"
		cm_reserve_spin.editable = not replay_mode
		cm_cover_check.disabled = replay_mode
	if alert_option != null:
		var alert_index := ALERT_LEVELS.find(_alert(_active_friendly()))
		if alert_index >= 0 and alert_option.selected != alert_index:
			alert_option.select(alert_index)
		alert_option.disabled = replay_mode or not bool(_active_friendly()["alive"])
	if ping_btn != null:
		_refresh_probe_buttons()
		var pinger := _active_friendly()
		var ping_queued := bool(pinger.get("ping_queued", false))
		var ping_wait := _ping_wait(pinger)
		if ping_wait > 0 and bool(pinger.get("alive", false)) and not ping_queued:
			ping_btn.text = "Ping %ds" % ping_wait
		else:
			ping_btn.text = "Ping"
		_tint_button(ping_btn, CMD_QUEUED_COL if ping_queued else Color(0, 0, 0, 0))
		ping_btn.disabled = replay_mode or state != "plan" or not bool(pinger.get("alive", false)) or (not ping_queued and ping_wait > 0)
	if silent_btn != null:
		var quiet := _active_friendly()
		# Silent: violet "Go loud". Going loud: amber countdown. Loud: "Run silent".
		if SilentRunningType.is_silent(quiet):
			silent_btn.text = "Go loud"
			silent_btn.icon = _icon("ping")
			_tint_button(silent_btn, CMD_SILENT_COL)
		elif SilentRunningType.is_waking(quiet):
			silent_btn.text = "Loud in %ds" % int(ceil(SilentRunningType.wake_left(quiet, game_time)))
			silent_btn.icon = _icon("silent")
			_tint_button(silent_btn, CMD_QUEUED_COL)
		else:
			silent_btn.text = "Run silent"
			silent_btn.icon = _icon("silent")
			_tint_button(silent_btn, Color(0, 0, 0, 0))
		silent_btn.disabled = replay_mode or state != "plan" or not bool(quiet.get("alive", false))
	if formation_option != null:
		var form := _formation_of(_active_friendly())
		var form_index := 0
		for i in range(FORMATION_TYPES.size()):
			if str(FORMATION_TYPES[i][0]) == str(form.get("type", "none")):
				form_index = i
		if formation_option.selected != form_index:
			formation_option.select(form_index)
		if not form.is_empty():
			formation_spacing_spin.set_value_no_signal(float(form["spacing"]))
		formation_option.disabled = replay_mode or state != "plan" or _living(friendlies).size() < 2
	# Replay: the row appears once a cycle has been recorded; the playback controls only while replaying.
	if replay_section_panel != null:
		replay_section_panel.visible = not replay_history.is_empty()
		for replay_control in [replay_start_btn, replay_prev_btn, replay_play_btn, replay_next_btn, replay_end_btn, replay_slider, replay_label, replay_speed_option, replay_reset_camera_btn, replay_exit_btn]:
			replay_control.visible = replay_mode
		replay_review_btn.visible = not replay_mode
		replay_event_detail.visible = replay_mode
	if wedge_option != null:
		var wf := _active_friendly()
		wedge_option.disabled = replay_mode or not bool(wf.get("alive", false))
		var wanted: int = ["", "port", "starboard"].find(str(wf.get("wedge_target", "")))
		if wanted >= 0 and wedge_option.selected != wanted:
			wedge_option.select(wanted)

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
	if _plain_regex == null:
		_plain_regex = RegEx.new()
		_plain_regex.compile("\\[[^\\]]*\\]")
	banner += _plain_regex.sub(batch, "", true)
	if last_log_label != null:
		var plain_last := _plain_regex.sub(last_raw, "", true).strip_edges().split("\n")
		last_log_label.text = plain_last[0] if plain_last.size() == 1 else "%s ..." % plain_last[0]


func _draw() -> void:
	var draw_start_us := Time.get_ticks_usec()
	var map_h: float = size.y - _cmd_panel_h()
	if titanic_vfx_layer != null:
		var show_tmm: bool = (main_menu_ui == null or not main_menu_ui.visible) and (strategic_ui == null or not strategic_ui.visible) and not replay_mode
		titanic_vfx_layer.visible = show_tmm
		titanic_vfx_layer.begin_frame()
	# Frame every ship still fighting (or all of them once the battle is over).
	var framed: Array = _living(fleet)
	if framed.is_empty():
		framed = fleet
	var bounds := Rect2(Vector2(framed[0]["pos"]), Vector2.ZERO) if not framed.is_empty() else Rect2()
	for s in framed:
		bounds = bounds.expand(Vector2(s["pos"]))
	if state == "place":
		if scenario_rt != null and not scenario_rt.friendly_zones().is_empty():
			for zp in scenario_rt.all_zone_and_terrain_points():
				bounds = bounds.expand(zp)
		else:
			for zp in _zone_corners():
				bounds = bounds.expand(zp)
	if cam_follow:
		cam_pos = bounds.get_center()
	var mid_world: Vector2 = cam_pos
	var span: float = maxf(60.0, maxf(bounds.size.x, bounds.size.y) * 1.4)
	var px: float = minf(size.x, map_h) * 0.8 / span * zoom
	var mid_screen := Vector2(size.x * 0.5, map_h * 0.5)
	var font := ThemeDB.fallback_font

	# Space runs under the command bar too, so the bottom of the screen is never unpainted grey.
	_draw_background(size.y, mid_world, px)
	if vector_vfx != null and not replay_mode and state != "edit_scenario":
		vector_vfx.draw_warp_grid(self, mid_world, mid_screen, px, map_h)
	if replay_mode and replay_log != null:
		_draw_replay_snapshot(map_h, mid_screen, px, font)
		return

	last_px = px
	last_mid_world = mid_world
	last_mid_screen = mid_screen
	# Drawn early, straight after the background, so a later error in the draw pass cannot hide it.
	if state == "place":
		_draw_friendly_zones()
	# Screen position of every ship, computed once per frame (Build 95: distant-relayed enemies use light-lagged pos).
	var screen := {}
	var enemy_intel_map := {}
	frame_detected_cache.clear()
	for s in fleet:
		var sid_k := str(s["id"])
		if _is_hostile(s):
			var einfo := _viewer_sighting_info(s)
			enemy_intel_map[sid_k] = einfo
			frame_detected_cache[sid_k] = bool(einfo["held"])
			var e_wpos := Vector2(einfo["pos"]) if (bool(einfo["held"]) and float(einfo["lag"]) >= 1.0) else Vector2(s["pos"])
			screen[sid_k] = mid_screen + (e_wpos - mid_world) * px
		else:
			screen[sid_k] = mid_screen + (Vector2(s["pos"]) - mid_world) * px
	frame_detected_frame = Engine.get_process_frames()
	frame_detected_sel = selected_ship
	frame_detected_lg_size = launch_group.size()
	var active := _active_friendly()
	var active_screen: Vector2 = screen.get(str(active.get("id", "")), mid_screen)
	last_player_screen = active_screen
	# Only what can be seen is drawn: ships, trails, salvos and effects off the map are skipped.
	# Build 82: ships behind the command panel are still drawn (the panel covers them); the old cut-off at
	# PANEL_H skipped their hulls and left only a trail dot.
	var view := Rect2(-VIEW_MARGIN, -VIEW_MARGIN, size.x + 2.0 * VIEW_MARGIN, size.y + 2.0 * VIEW_MARGIN)

	# Ships linked for a synchronized launch: yellow spiderweb only in Full mode (Clean/Minimal use crisp gold selection rings).
	if map_overlay.layer_enabled("selection_web") and launch_group.size() > 1 and screen.has(str(launch_group[0])):
		for i in range(1, launch_group.size()):
			if screen.has(str(launch_group[i])):
				_draw_dotted_link(screen[str(launch_group[0])], screen[str(launch_group[i])], Color(0.9, 0.75, 0.2, 0.9))

	# Range rings around the selected ship: contextual in Clean mode (shown while aiming or holding R).
	var is_aiming_now: bool = fire_aiming or blind_aiming or probe_aiming or board_aiming
	var peek_rings: bool = arcs_pinned or (GameSettingsType.hotkey_held("peek_arcs") and not _typing_in_field())
	var ringed := _ship(selected_ship)
	if map_overlay.show_range_rings(is_aiming_now, peek_rings) and not ringed.is_empty() and (not _is_hostile(ringed) or _detected_ship(ringed)):
		var rc: Vector2 = screen[str(ringed["id"])]
		_draw_range_ring(ringed, 28.0, Color(0.3, 1.0, 0.3), "28: book band limit", rc, mid_world, mid_screen, px, font)
		_draw_range_ring(ringed, 56.0, Color(1.0, 0.9, 0.3), "56", rc, mid_world, mid_screen, px, font)
		_draw_range_ring(ringed, 90.0, Color(1.0, 0.4, 0.3), "90", rc, mid_world, mid_screen, px, font)
		_draw_range_ring(ringed, float(_beam_reach(ringed)), Color(0.6, 0.9, 1.0), "beam reach %d" % _beam_reach(ringed), rc, mid_world, mid_screen, px, font)

	for p in pings:
		_draw_ping(p, mid_world, mid_screen, px, font)
	for pr in probes:
		_draw_probe(pr, mid_world, mid_screen, px, font)
	_draw_probe_killers(mid_world, mid_screen, px)
	withdraw_ops._draw_edge(mid_world, mid_screen, px, font)
	_draw_light_signals(mid_world, mid_screen, px, font)
	if scenario_rt != null:
		scenario_rt.draw_terrain_and_entities(mid_world, mid_screen, px, font)
	_draw_minefields(mid_world, mid_screen, px, font)
	_draw_move_orders(mid_world, mid_screen, px, font)

	# Build 106: batch all ship motion trails into ONE draw_multiline_colors() call.
	var ship_trail_pts := PackedVector2Array()
	var ship_trail_cols := PackedColorArray()
	for s in fleet:
		if not _is_hostile(s) or _detected_ship(s):
			_append_trail_batch(str(s["id"]), mid_world, mid_screen, px, _ship_color(s), view, ship_trail_pts, ship_trail_cols)
	if not ship_trail_pts.is_empty():
		draw_multiline_colors(ship_trail_pts, ship_trail_cols, 1.5)


	# Build 95 / Build 103 / Build 117: Countermissiles with batched trails, crosshairs, and ONE
	# indexed triangle-array call for all CM diamonds (zero per-CM PackedVector2Array allocations).
	if not cms.is_empty():
		var cm_trail_pts := PackedVector2Array()
		var cm_trail_cols := PackedColorArray()
		var cm_cross_pts := PackedVector2Array()
		var cm_cross_cols := PackedColorArray()
		var cm_halo_pts := PackedVector2Array()
		var cm_halo_cols := PackedColorArray()
		_batch_tri_pts.clear()
		_batch_tri_cols.clear()
		_batch_tri_idx.clear()
		var cm_r := 3.5
		var cm_cross_col := Color(1.0, 1.0, 1.0, 0.6)
		for cm in cms:
			var cs: Vector2 = mid_screen + (cm["pos"] - mid_world) * px
			if not view.has_point(cs):
				continue
			var cm_hostile := str(cm.get("side", "friendly")) == "hostile"
			var cm_col := HOSTILE_CM_COL if cm_hostile else FRIENDLY_CM_COL
			var cm_vel: Vector2 = cm["vel"]
			if cm_vel.length_squared() > 0.0001:
				var cm_back := cs - cm_vel.normalized() * 12.0
				cm_trail_pts.append(cs)
				cm_trail_pts.append(cm_back)
				cm_trail_cols.append(Color(cm_col, 0.65))
			cm_halo_pts.append(cs + Vector2(-5.5, 0.0))
			cm_halo_pts.append(cs + Vector2(5.5, 0.0))
			cm_halo_cols.append(Color(cm_col, 0.22))
			_append_quad_tri(cs + Vector2(0.0, -cm_r), cs + Vector2(cm_r, 0.0), cs + Vector2(0.0, cm_r), cs + Vector2(-cm_r, 0.0), cm_col)
			cm_cross_pts.append(cs + Vector2(-5.0, 0.0))
			cm_cross_pts.append(cs + Vector2(5.0, 0.0))
			cm_cross_cols.append(cm_cross_col)
			cm_cross_pts.append(cs + Vector2(0.0, -5.0))
			cm_cross_pts.append(cs + Vector2(0.0, 5.0))
			cm_cross_cols.append(cm_cross_col)
		if not cm_halo_pts.is_empty():
			draw_multiline_colors(cm_halo_pts, cm_halo_cols, 10.0)
		if not cm_trail_pts.is_empty():
			draw_multiline_colors(cm_trail_pts, cm_trail_cols, 1.5)
		if not _batch_tri_idx.is_empty():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _batch_tri_idx, _batch_tri_pts, _batch_tri_cols)
		if not cm_cross_pts.is_empty():
			draw_multiline_colors(cm_cross_pts, cm_cross_cols, 1.0)

	# With a crowd of salvos on screen, only the ones that matter get a count label: the selected
	# salvo, the one under the mouse, and salvos aimed at or fired by the selected ship.
	var salvos_in_view := 0
	for m in missiles:
		if not m["dead"] and view.has_point(mid_screen + (m["pos"] - mid_world) * px):
			salvos_in_view += 1
	var crowded := salvos_in_view > map_overlay.salvo_label_limit()
	# Build 105 / Build 117: batch ALL missile drive trails, missile bodies (indexed triangle array),
	# and enemy barbed outlines into single GPU draw calls instead of per-salvo polygon allocations!
	var msl_trail_pts := PackedVector2Array()
	var msl_trail_cols := PackedColorArray()
	var msl_outline_pts := PackedVector2Array()
	var msl_outline_cols := PackedColorArray()
	_batch_tri_pts.clear()
	_batch_tri_cols.clear()
	_batch_tri_idx.clear()
	var missile_len := clampf(5.0 + px * 0.13, 5.0, 19.0)
	var missile_w := clampf(2.4 + px * 0.045, 2.4, 7.5)
	var msl_labels: Array = []
	for m in missiles:
		if m["dead"] or (_is_hostile_salvo(m) and not _detected(m)):
			continue
		var ms: Vector2 = mid_screen + (m["pos"] - mid_world) * px
		if not view.has_point(ms):
			continue
		if m["id"] == selected_id:
			draw_arc(ms, 9.5, 0.0, TAU, 24, Color(1, 1, 1), 1.5)
		var tgt: Dictionary = m["target"]
		var d: float = m["pos"].distance_to(tgt["pos"])
		var hostile_msl := _is_hostile_salvo(m)
		var m_powered := bool(m.get("powered", true))
		var col := FRIENDLY_MSL_COL
		if hostile_msl:
			if not m_powered:
				col = HOSTILE_MSL_COAST_COL
			elif d <= 28.0:
				col = HOSTILE_MSL_CLOSE_COL
			elif d <= 56.0:
				col = HOSTILE_MSL_MID_COL
			else:
				col = HOSTILE_MSL_FAR_COL
		else:
			col = FRIENDLY_MSL_COL if m_powered else FRIENDLY_MSL_COAST_COL
		var trail_base_col := HOSTILE_MSL_TRAIL_COL if hostile_msl else FRIENDLY_MSL_TRAIL_COL
		var m_vel: Vector2 = m["vel"]
		var missile_dir: Vector2 = m_vel.normalized() if m_vel.length_squared() > 0.000001 else Vector2.RIGHT
		var missile_perp := Vector2(-missile_dir.y, missile_dir.x)
		# Build 75 / Build 95 / Build 105: append trail segments to one batched multiline array.
		var trail: Array = m.get("trail", [])
		if not trail.is_empty():
			var t_count := trail.size()
			var prev_tp := mid_screen + (Vector2(trail[0]) - mid_world) * px
			for i in range(1, t_count):
				var cur_tp := mid_screen + (Vector2(trail[i]) - mid_world) * px
				msl_trail_pts.append(prev_tp)
				msl_trail_pts.append(cur_tp)
				msl_trail_cols.append(Color(trail_base_col, 0.55 * float(i) / float(t_count)))
				prev_tp = cur_tp
			msl_trail_pts.append(prev_tp)
			msl_trail_pts.append(ms)
			msl_trail_cols.append(Color(trail_base_col, 0.55))
		if titanic_vfx_layer != null and titanic_vfx_layer.visible and m_powered:
			titanic_vfx_layer.add_salvo_glow(ms, missile_len * 1.15, Color(col.r, col.g, col.b, 0.34))
		if hostile_msl:
			# Build 95/117: enemy salvos draw as broader crimson barbed spearheads (batched triangles + outline).
			var e_w := missile_w * 1.25
			var v0 := ms + missile_dir * (missile_len * 1.1)
			var v1 := ms - missile_dir * (missile_len * 0.65) + missile_perp * e_w
			var v2 := ms - missile_dir * (missile_len * 0.25)
			var v3 := ms - missile_dir * (missile_len * 0.65) - missile_perp * e_w
			_append_quad_tri(v0, v1, v2, v3, col)
			var ocol := Color(1.0, 0.92, 0.45, 0.95) if d <= 28.0 else Color(1.0, 0.72, 0.55, 0.65)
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
			# Build 95/117: friendly salvos draw as sleek cyan swept darts (batched triangles).
			var f0 := ms + missile_dir * missile_len
			var f1 := ms - missile_dir * (missile_len * 0.55) + missile_perp * missile_w
			var f2 := ms - missile_dir * (missile_len * 0.35)
			var f3 := ms - missile_dir * (missile_len * 0.55) - missile_perp * missile_w
			_append_quad_tri(f0, f1, f2, f3, col)
		var eta: float = d / MISSILE_SPEED
		var mt_t := MissileTypesType.short_tag(str(m.get("missile_type", "standard")))
		var m_pfx := (mt_t + " ") if mt_t != "" else ""
		var ltag := m_pfx + ("LINK " if bool(m.get("linked", false)) else ("RV " if (int(m.get("link_id", 0)) > 0 and not bool(m.get("link_merged", false))) else ""))
		if bool(m.get("linked", false)):
			var link_ring_col := Color(1.0, 0.42, 0.3, 0.9) if hostile_msl else Color(0.5, 0.94, 1.0, 0.85)
			draw_arc(ms, 7.5, 0.0, TAU, 16, link_ring_col, 1.5)
		if m["id"] == selected_id or ms.distance_to(map_hover) <= 14.0:
			msl_labels.append([ms + Vector2(8, -6), "%s#%d  ×%d  %d hexes  %.0f s" % [ltag, m["id"], m["n"], int(round(d)), eta], col])
		elif not crowded or bool(m.get("linked", false)) or str(tgt.get("id", "")) == selected_ship or str((m["shooter"] as Dictionary).get("id", "")) == selected_ship:
			msl_labels.append([ms + Vector2(8, -6), "%s×%d" % [ltag, int(m["n"])], col])

	if not msl_trail_pts.is_empty():
		draw_multiline_colors(msl_trail_pts, msl_trail_cols, clampf(1.2 + px * 0.02, 1.2, 2.6))
	if not _batch_tri_idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _batch_tri_idx, _batch_tri_pts, _batch_tri_cols)
	if not msl_outline_pts.is_empty():
		draw_multiline_colors(msl_outline_pts, msl_outline_cols, 1.2)
	for lbl_item in msl_labels:
		var lbl_arr: Array = lbl_item
		draw_string(font, lbl_arr[0] as Vector2, str(lbl_arr[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, lbl_arr[2] as Color)

	# Build 93: draw active linked-salvo rendezvous markers.
	for lid in link_groups.keys():
		var lgrp: Dictionary = link_groups[lid]
		if bool(lgrp.get("merged", false)) or str(lgrp.get("side", "friendly")) == "hostile":
			continue
		var rv_s: Vector2 = mid_screen + (Vector2(lgrp["rv"]) - mid_world) * px
		if view.has_point(rv_s):
			draw_arc(rv_s, 10.0, 0.0, TAU, 24, Color(0.5, 0.94, 1.0, 0.65), 1.5)
			draw_string(font, rv_s + Vector2(12, 4), "RV #%d" % int(lid), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.5, 0.94, 1.0, 0.85))
	# Build 117: Avoid duplicate mismatched cyan-over-gold beam pass when VectorVfx's HDR NeonCanvas
	# is rendering beams; draw fallback colored beams only when neon_canvas is absent/inactive.
	var neon_beams_active := vector_vfx != null and vector_vfx.neon_canvas != null and vector_vfx.neon_canvas.visible
	for effect in beam_effects:
		var from_ship: Dictionary = effect["from"]
		var to_ship: Dictionary = effect["to"]
		var a: Vector2 = mid_screen + (Vector2(from_ship["pos"]) - mid_world) * px
		var b: Vector2 = mid_screen + (Vector2(to_ship["pos"]) - mid_world) * px
		if not view.intersects(Rect2(a, Vector2.ZERO).expand(b)):
			continue
		var shooter_half := _ship_screen_half_length(from_ship, px)
		a = _muzzle_screen(from_ship, Vector2(to_ship["pos"]), a, float(from_ship["facing"]), shooter_half, _ship_tons(from_ship))
		if not neon_beams_active:
			var alpha := 1.0 - float(effect["age"]) / float(effect["duration"])
			var is_graser := bool(effect.get("graser", false))
			var beam_col := Color(1.0, 0.86, 0.35, alpha) if is_graser else Color(0.3, 0.85, 1.0, alpha)
			for beam_index in range(mini(5, int(effect["count"]))):
				var offset := Vector2(0, float(beam_index - 2) * 2.0)
				draw_line(a + offset, b + offset, beam_col, 2.4 if is_graser else 2.0)
		if not _is_hostile(from_ship) or _detected_ship(from_ship):
			_draw_muzzle_flash(a, float(effect["age"]), shooter_half)
	# Build 89: the ECM and point defense rings and tracers are replaced by the light show, drawn over
	# the hulls further down (_draw_light_show). ecm_effects / pd_effects are still kept for timing.
	_draw_explosions(mid_world, mid_screen, px)
	_draw_ew_bursts_pods_and_debris(mid_world, mid_screen, px, view, font)
	if pod_ops != null:
		pod_ops.draw_pods(self)
	if lac_ops != null:
		lac_ops.draw_lacs(self)
	if vector_vfx != null:
		vector_vfx.draw_wreck_chunks(self, mid_world, mid_screen, px, view, font)

	_frame_ship_labels.clear()
	for s in friendlies:
		if view.has_point(screen[str(s["id"])]):
			_draw_ship(s, screen[str(s["id"])], _ship_color(s), font)
	for e in hostiles:
		var e_id := str(e["id"])
		if _detected_ship(e) and view.has_point(screen[e_id]):
			var einfo: Dictionary = enemy_intel_map.get(e_id, {})
			var e_lag := float(einfo.get("lag", 0.0)) if bool(einfo.get("held", false)) else 0.0
			var e_face := float(einfo.get("facing", float(e["facing"]))) if e_lag >= 1.0 else NAN
			_draw_ship(e, screen[e_id], _ship_color(e), font, e_lag, e_face)
		elif contact_manager.quality("friendly", e_id) == ContactManagerType.Quality.LOST:
			var e_contact := contact_manager.get_contact("friendly", e_id)
			var estimated := Vector2(e_contact.get("estimated_position", e["pos"]))
			var lost_screen := mid_screen + (estimated - mid_world) * px
			var uncertainty := maxf(10.0, float(e_contact.get("uncertainty", 0.0)) * px)
			if VectorVfxType.circle_perimeter_intersects_rect(lost_screen, uncertainty, view):
				draw_arc(lost_screen, uncertainty, 0.0, TAU, 48, Color(1.0, 0.5, 0.3, 0.35), 2.0)
			if view.has_point(lost_screen):
				draw_string(font, lost_screen + Vector2(10, -10), "LOST: %s" % _shown_name(e), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.65, 0.4, 0.7))
	# Build 125: Draw all ship labels in one de-collided pass so tight formations never draw overlapping text.
	if not _frame_ship_labels.is_empty():
		var placed_lbls := MapOverlayConfigType.layout_non_overlapping_labels(_frame_ship_labels)
		for lbl_raw in _frame_ship_labels:
			var litem: Dictionary = lbl_raw
			var lid := str(litem["id"])
			var lpos: Vector2 = Vector2(placed_lbls.get(lid, litem["pos"]))
			draw_string(font, lpos, str(litem["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(litem["font_size"]), litem["color"] as Color)
	# Build 75: sidewall and wedge shimmers, over the hulls. Not on a contact still drawn as a diamond.
	for fx in shimmer_effects:
		var hit_ship: Dictionary = fx["ship"]
		if not bool(hit_ship["alive"]) or (_is_hostile(hit_ship) and (not _detected_ship(hit_ship) or _id_stage(hit_ship) == ID_NONE)):
			continue
		var hit_screen: Vector2 = screen[str(hit_ship["id"])]
		if not view.has_point(hit_screen):
			continue
		_draw_shimmer(str(fx["side"]), _ship_tons(hit_ship), hit_screen, float(hit_ship["facing"]), _ship_screen_half_length(hit_ship, px),
			clampf(float(fx["age"]) / float(fx["duration"]), 0.0, 1.0), float(fx["strength"]))
	if vector_vfx == null or vector_vfx.neon_canvas == null:
		_draw_light_show(mid_world, mid_screen, px)
	boarding_ops._draw_boarding(mid_world, mid_screen, px, font)
	if scenario_editor != null:
		scenario_editor.draw_editor(mid_world, mid_screen, px, font)
	if scenario_rt != null:
		scenario_rt.draw_objectives_hud(font)

	# Formation centre crosses: shown in Full mode (or when Formation Guides toggle is enabled).
	if map_overlay.layer_enabled("formation_guides"):
		for fid in formations:
			if _is_hostile(_ship(str(formations[fid].get("lead_id", "")))):
				continue
			var centre: Vector2 = mid_screen + (Vector2(formations[fid]["anchor"]["pos"]) - mid_world) * px
			draw_line(centre + Vector2(-5, 0), centre + Vector2(5, 0), Color(0.6, 0.85, 1.0, 0.5), 1.0)
			draw_line(centre + Vector2(0, -5), centre + Vector2(0, 5), Color(0.6, 0.85, 1.0, 0.5), 1.0)
	# Formation stations: in Clean mode only shown for ships actively maneuvering onto station.
	for s in friendlies:
		var station = _formation_station(s)
		if station == null or not bool(s["alive"]):
			continue
		var on_station := bool(s.get("formation_settled", false))
		if not map_overlay.show_formation_station(on_station):
			continue
		var station_screen: Vector2 = mid_screen + (Vector2(station) - mid_world) * px
		var ring_color := Color(0.6, 0.85, 1.0, 0.35) if on_station else Color(1.0, 0.72, 0.2, 0.7)
		draw_arc(station_screen, 5.0, 0.0, TAU, 16, ring_color, 1.0 if on_station else 1.5)
		if Vector2(s["pos"]).distance_to(Vector2(station)) > 1.5:
			draw_line(screen[str(s["id"])], station_screen, Color(ring_color.r, ring_color.g, ring_color.b, 0.3), 1.0)

	# An enemy escort you can see is joined to the ship it covers by a faint dotted line.
	for e in hostiles:
		var ward_key := str(e.get("ai_escort_of", ""))
		if ward_key != "" and bool(e["alive"]) and screen.has(ward_key) and _detected_ship(e) and _detected_ship(_ship(ward_key)):
			_draw_dotted_link(screen[str(e["id"])], screen[ward_key], Color(1.0, 0.55, 0.35, 0.55))

	# Fleet target: a dashed red bracket round the enemy your orders aim at.
	var aim := _target_of(active) if not active.is_empty() else {}
	if not aim.is_empty() and _detected_ship(aim) and _is_hostile(aim):
		var tc: Vector2 = screen[str(aim["id"])]
		for k in range(4):
			var a0 := PI / 4.0 + float(k) * PI / 2.0 - 0.35
			draw_arc(tc, 22.0, a0, a0 + 0.7, 8, Color(1.0, 0.3, 0.25, 0.9), 2.0)

	for f in flash:
		var fs: Vector2 = mid_screen + (f["pos"] - mid_world) * px + Vector2(-8, -18 - 14.0 * float(f["age"]))
		draw_string(font, fs, str(f["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.3, 0.3, clampf(1.0 - float(f["age"]) / 2.5, 0.0, 1.0)))

	# Build 124: Floating Bridge Chatter radio callouts near speaking ships + live marquee selection box.
	if GameSettingsType.chatter_callouts_enabled() and bridge_chatter != null and not bridge_chatter.active_callouts.is_empty():
		_draw_bridge_callouts(mid_world, mid_screen, px, view, font)
	if box_active:
		_draw_marquee_box(mid_world, mid_screen, px, font)

	if map_overlay.show_firing_arcs(is_aiming_now, peek_rings) and not ringed.is_empty() and (not _is_hostile(ringed) or _detected_ship(ringed)):
		_draw_arcs(ringed, screen[str(ringed["id"])], px, _ship_color(ringed))
	for s in fleet:
		if not _is_hostile(s) or _detected_ship(s):
			_draw_wedge(s, screen[str(s["id"])])
	if state == "plan" and bool(active.get("alive", false)) and not ringed.is_empty() and not _is_hostile(ringed):
		_draw_wheel(mid_screen + (Vector2(_helm_ship()["pos"]) - mid_world) * px, font)
	var tl_hover := timeline_strip != null and timeline_strip.visible and timeline_strip.get_global_rect().has_point(get_global_mouse_position())
	if state == "plan" and _any_alive(friendlies) and map_overlay.show_ghost_paths(tl_hover):
		_draw_ghosts(mid_world, mid_screen, px, font)
	# Performance readout, bottom right of the map (hidden in Minimal view).
	perf_draw_ms = lerpf(perf_draw_ms, float(Time.get_ticks_usec() - draw_start_us) / 1000.0, 0.15)
	if map_overlay.layer_enabled("perf_readout"):
		var spd_tag := "   %s" % speed_label(sim_speed) if not is_equal_approx(sim_speed, 1.0) else ""
		var view_tag := "   [%s]" % MapOverlayConfigType.label_for(map_overlay.preset)
		var perf_text := "Build %s%s%s   %d fps   sim %.1f ms   draw %.1f ms   preview %.1f ms   %d ships" % [BUILD_LABEL, view_tag, spd_tag, Engine.get_frames_per_second(), perf_sim_ms, perf_draw_ms, perf_predict_ms, _living(fleet).size()]
		var perf_color := Color(0.62, 0.72, 0.8, 0.8) if perf_sim_ms < 10.0 and perf_draw_ms < 12.0 and Engine.get_frames_per_second() >= 30 else Color(1.0, 0.72, 0.2, 0.9)
		draw_string(font, Vector2(size.x - 590.0, map_h - 8.0), perf_text, HORIZONTAL_ALIGNMENT_RIGHT, 580.0, 11, perf_color)
	if titanic_vfx_layer != null:
		titanic_vfx_layer.commit_frame()
	if vector_vfx != null:
		vector_vfx.sync_overlay(mid_world, mid_screen, px, map_h)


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


func _replay_ship_screen(snapshot: Dictionary, ship_id: String, center: Vector2, pixels: float, mid_screen: Vector2) -> Vector2:
	for ship in snapshot.get("ships", []):
		if str(ship.get("id", "")) == ship_id:
			return mid_screen + (Vector2(ship.get("pos", Vector2.ZERO)) - center) * pixels
	return Vector2(-10000, -10000)


# Build 75: one ship's entry in a replay snapshot ({} if it isn't there).
func _replay_ship_entry(snapshot: Dictionary, ship_id: String) -> Dictionary:
	for ship in snapshot.get("ships", []):
		if str(ship.get("id", "")) == ship_id:
			return ship
	return {}


# Build 75: a sidewall or wedge shimmer in the replay, for an event `age` seconds old.
func _draw_replay_shimmer(snapshot: Dictionary, ship_id: String, side: String, hits: int, age: float, at: Vector2, replay_px: float) -> void:
	if age >= SHIMMER_S or hits <= 0 or not (side in ["port", "starboard", "wedge"]):
		return
	var entry := _replay_ship_entry(snapshot, ship_id)
	var live := _ship(ship_id)
	if entry.is_empty() or live.is_empty() or not bool(entry.get("alive", true)):
		return
	var tons := _ship_tons(live)
	var half_len := _ship_half_length(tons, _ship_scale(replay_px))
	_draw_shimmer(side, tons, at, float(entry.get("facing", 0.0)), half_len, age / SHIMMER_S, clampf(float(hits) / 6.0, 0.35, 1.0))


func _replay_missile_screen(snapshot: Dictionary, salvo_id: int, center: Vector2, pixels: float, mid_screen: Vector2) -> Vector2:
	for missile in snapshot.get("missiles", []):
		if int(missile.get("id", -1)) == salvo_id:
			return mid_screen + (Vector2(missile.get("pos", Vector2.ZERO)) - center) * pixels
	return Vector2(-10000, -10000)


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
	if replay_event_detail == null:
		return
	if not replay_mode or replay_log == null:
		replay_event_detail.text = ""
		return
	var lines := PackedStringArray(["[b]Events near T+%.2f[/b]" % replay_time])
	var shown := 0
	for event in replay_log.events:
		var difference := absf(float(event["time"]) - replay_time)
		if difference <= 0.6:
			lines.append("T+%.2f  %s" % [float(event["time"]), _event_description(event)])
			shown += 1
			if shown >= 3:
				break
	if shown == 0:
		lines.append("No event within 0.6 seconds of the cursor.")
	replay_event_detail.text = "\n".join(lines)


# Build 124: Central Bridge Chatter helper (updates HUD Comms Log, floating map callouts, and voice-ready audio).
func _chatter_emit(event_id: String, ship: Dictionary, ctx: Dictionary = {}) -> void:
	if bridge_chatter == null or ship.is_empty() or _is_hostile(ship):
		return
	var entry := bridge_chatter.emit_event(event_id, ship, game_time, ctx)
	if entry.is_empty():
		return
	if comms_panel != null:
		comms_panel.append_entry(entry)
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


# Build 124: Live marquee box with fill, mode-colored border, ship highlight rings, and live count badge.
func _draw_marquee_box(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	var rect := Rect2(box_start, box_end - box_start).abs()
	var is_rem := Input.is_key_pressed(KEY_ALT) or box_press_remove
	var is_add := (not is_rem) and (Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META) or Input.is_key_pressed(KEY_SHIFT) or box_press_toggle)
	var border_col := Color(1.0, 0.62, 0.28, 0.94) if is_rem else (Color(0.38, 1.0, 0.66, 0.94) if is_add else Color(0.35, 0.92, 1.0, 0.94))
	var fill_col := Color(border_col.r, border_col.g, border_col.b, 0.14)
	draw_rect(rect, fill_col, true)
	draw_rect(rect, border_col, false, 1.75)
	var inside_cnt := 0
	for s in friendlies:
		if not bool(s.get("alive", false)):
			continue
		var sc: Vector2 = mid_screen + (Vector2(s["pos"]) - mid_world) * px
		if rect.has_point(sc):
			inside_cnt += 1
			draw_arc(sc, 20.0, 0.0, TAU, 32, border_col, 2.0)
	var tag := ("-%d remove" % inside_cnt) if is_rem else (("+%d add" % inside_cnt) if is_add else ("%d ship%s" % [inside_cnt, "" if inside_cnt == 1 else "s"]))
	var badge_pos := rect.end + Vector2(6.0, -4.0)
	draw_string(font, badge_pos, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, border_col)


# Build 124: Brief floating radio callout pills above speaking ships with vertical anti-overlap stacking.
func _draw_bridge_callouts(mid_world: Vector2, mid_screen: Vector2, px: float, view: Rect2, font: Font) -> void:
	var placed_rects: Array = []
	var font_sz := 11
	for item in bridge_chatter.active_callouts:
		var c: Dictionary = item
		var sid := str(c.get("ship_id", ""))
		var sh := _ship(sid)
		var wp: Vector2 = Vector2(sh["pos"]) if (not sh.is_empty() and bool(sh.get("alive", false))) else Vector2(c.get("world_pos", Vector2.ZERO))
		var sc: Vector2 = mid_screen + (wp - mid_world) * px
		if not view.grow(80.0).has_point(sc):
			continue
		var age := float(c.get("age", 0.0))
		var dur := maxf(0.5, float(c.get("duration", 2.6)))
		var fade_in := clampf(age / 0.16, 0.0, 1.0)
		var fade_out := clampf((dur - age) / 0.55, 0.0, 1.0)
		var alpha := minf(fade_in, fade_out)
		if alpha <= 0.02:
			continue
		var drift_y := -10.0 * clampf((age - (dur - 0.55)) / 0.55, 0.0, 1.0)
		var txt := str(c.get("short_text", ""))
		var sev := str(c.get("severity", "order"))
		var accent_col := Color(1.0, 0.36, 0.32) if sev == "critical" else (Color(1.0, 0.78, 0.28) if sev == "warning" else (Color(0.42, 0.92, 1.0) if sev == "combat" else Color(0.54, 0.94, 0.68)))
		var text_sz := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz)
		var pill_w := clampf(text_sz.x + 18.0, 74.0, 240.0)
		var pill_h := 20.0
		var pill_pos := Vector2(sc.x - pill_w * 0.5, sc.y - 36.0 - pill_h + drift_y)
		var pill_rect := Rect2(pill_pos, Vector2(pill_w, pill_h))
		# Shift upward cleanly if overlapping an already-placed callout pill.
		for _step in range(5):
			var hit_prev := false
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
		draw_rect(pill_rect, bg_col, true)
		draw_rect(Rect2(pill_rect.position, Vector2(3.0, pill_h)), brd_col, true)
		draw_rect(pill_rect, Color(brd_col.r, brd_col.g, brd_col.b, 0.55 * alpha), false, 1.0)
		var stem_x := clampf(sc.x, pill_rect.position.x + 8.0, pill_rect.end.x - 8.0)
		draw_line(Vector2(stem_x, pill_rect.end.y), Vector2(sc.x, minf(sc.y - 16.0, pill_rect.end.y + 8.0)), Color(brd_col.r, brd_col.g, brd_col.b, 0.65 * alpha), 1.0)
		draw_string(font, pill_rect.position + Vector2(8.0, 14.0), txt, HORIZONTAL_ALIGNMENT_LEFT, pill_w - 12.0, font_sz, Color(accent_col.r, accent_col.g, accent_col.b, alpha))


func _draw_replay_snapshot(map_h: float, mid_screen: Vector2, _base_px: float, font: Font) -> void:
	var snapshot := _replay_snapshot()
	if snapshot.is_empty():
		draw_string(font, Vector2(30, 40), "Replay snapshot unavailable at T+%.2f" % replay_time, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.4, 0.4))
		return
	var replay_mid_screen := mid_screen + replay_pan
	var replay_ships: Array = snapshot.get("ships", [])
	var replay_missiles: Array = snapshot.get("missiles", [])
	# Use one fixed frame derived from the sealed cycle's start and end states.
	# Re-centering every replay sample can visually cancel common movement.
	var frame_points: Array[Vector2] = []
	for frame_snapshot in [replay_log.start_snapshot, replay_log.end_snapshot]:
		for ship in frame_snapshot.get("ships", []):
			frame_points.append(Vector2(ship.get("pos", Vector2.ZERO)))
		for missile in frame_snapshot.get("missiles", []):
			frame_points.append(Vector2(missile.get("pos", Vector2.ZERO)))
	var replay_center := Vector2.ZERO
	for point in frame_points:
		replay_center += point
	if not frame_points.is_empty():
		replay_center /= float(frame_points.size())
	var max_span := 60.0
	for point in frame_points:
		max_span = maxf(max_span, replay_center.distance_to(point) * 2.4)
	var replay_px := minf(size.x, map_h) * 0.8 / max_span * zoom
	for ship in replay_ships:
		var ship_id := str(ship.get("id", ""))
		var live_ship := _ship(ship_id)
		var color := _ship_color(live_ship) if not live_ship.is_empty() else Color(0.7, 0.7, 0.7)
		var screen_pos: Vector2 = replay_mid_screen + (Vector2(ship.get("pos", Vector2.ZERO)) - replay_center) * replay_px
		_draw_replay_ship(ship, screen_pos, color, font, replay_px)
	# Build 76: boarding craft in the replay (small chevrons, green yours, orange the enemy's).
	for craft in snapshot.get("craft", []):
		var craft_at: Vector2 = replay_mid_screen + (Vector2(craft.get("pos", Vector2.ZERO)) - replay_center) * replay_px
		var craft_vel := Vector2(craft.get("vel", Vector2.RIGHT))
		var craft_dir := craft_vel.normalized() if craft_vel.length() > 0.001 else Vector2.RIGHT
		var craft_perp := craft_dir.orthogonal()
		var craft_col := Color(0.45, 1.0, 0.6) if str(craft.get("side", "")) == "friendly" else Color(1.0, 0.55, 0.3)
		draw_colored_polygon(PackedVector2Array([craft_at + craft_dir * 6.0, craft_at - craft_dir * 4.0 + craft_perp * 4.0, craft_at - craft_dir * 4.0 - craft_perp * 4.0]), craft_col)
	for missile in replay_missiles:
		var screen_pos: Vector2 = replay_mid_screen + (Vector2(missile.get("pos", Vector2.ZERO)) - replay_center) * replay_px
		var velocity := Vector2(missile.get("vel", Vector2.RIGHT))
		var direction := velocity.normalized() if velocity.length() > 0.001 else Vector2.RIGHT
		var r_perp := direction.rotated(PI / 2.0)
		var r_hostile := str(missile.get("side", "friendly")) == "hostile"
		var r_powered := bool(missile.get("powered", true))
		var color := (HOSTILE_MSL_MID_COL if r_powered else HOSTILE_MSL_COAST_COL) if r_hostile else (FRIENDLY_MSL_COL if r_powered else FRIENDLY_MSL_COAST_COL)
		var r_trail := HOSTILE_MSL_TRAIL_COL if r_hostile else FRIENDLY_MSL_TRAIL_COL
		var length := clampf(5.0 + replay_px * 0.13, 5.0, 19.0)
		var width := clampf(2.4 + replay_px * 0.045, 2.4, 7.5)
		# Build 75 / Build 95: side-colored fading drive streak in replay too.
		if r_powered and not bool(missile.get("drive_exhausted", false)):
			var streak_end := screen_pos - direction * clampf(MISSILE_SPEED * replay_px, 10.0, 70.0)
			draw_polyline_colors(PackedVector2Array([streak_end, screen_pos]), PackedColorArray([Color(r_trail, 0.0), Color(r_trail, 0.55)]), clampf(1.2 + replay_px * 0.02, 1.2, 3.0), true)
		var w_eff := width * (1.25 if r_hostile else 1.0)
		var poly := PackedVector2Array([screen_pos + direction * length, screen_pos - direction * length * 0.6 + r_perp * w_eff, screen_pos - direction * length * 0.3, screen_pos - direction * length * 0.6 - r_perp * w_eff])
		draw_colored_polygon(poly, color)
		var replay_missile_note := " PWR %.1fs" % float(missile.get("powered_seconds_remaining", 0.0))
		if bool(missile.get("drive_exhausted", false)):
			replay_missile_note = " EXHAUSTED"
		elif not bool(missile.get("powered", true)):
			replay_missile_note = " A@%.1f" % float(missile.get("activation_time", 0.0))
		draw_string(font, screen_pos + Vector2(7, -7), "#%d x%d%s" % [int(missile.get("id", -1)), int(missile.get("n", 0)), replay_missile_note], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)
	# Recreate recorded combat presentation from immutable events.
	for event in replay_log.events:
		var event_time := float(event["time"])
		var age := replay_time - event_time
		if age < 0.0 or age > 1.0:
			continue
		var event_type := str(event["type"])
		var payload: Dictionary = event["payload"]
		var fade := clampf(1.0 - age, 0.0, 1.0)
		if event_type == "beam_fire":
			var from_pos := _replay_ship_screen(snapshot, str(payload.get("ship_id", "")), replay_center, replay_px, replay_mid_screen)
			var to_pos := _replay_ship_screen(snapshot, str(payload.get("target_id", "")), replay_center, replay_px, replay_mid_screen)
			if from_pos.x > -9000 and to_pos.x > -9000:
				# Build 75: from the muzzle on the hull, with the flash, and a shimmer where it lands.
				var shooter_entry := _replay_ship_entry(snapshot, str(payload.get("ship_id", "")))
				var shooter_live := _ship(str(payload.get("ship_id", "")))
				var muzzle := from_pos
				var shooter_half := 0.0
				if not shooter_live.is_empty():
					var shooter_tons := _ship_tons(shooter_live)
					shooter_half = _ship_half_length(shooter_tons, _ship_scale(replay_px))
					var shooter_facing := float(shooter_entry.get("facing", 0.0))
					var local := (to_pos - from_pos).rotated(-shooter_facing)
					if local.length() > 0.001:
						muzzle = ShipSilhouetteType.place_points(PackedVector2Array([ShipSilhouetteType.muzzle_point(shooter_tons, local.normalized())]), from_pos, shooter_facing, shooter_half)[0]
				for beam_index in range(mini(5, int(payload.get("beams", 1)))):
					var offset := Vector2(0, float(beam_index - 2) * 2.0)
					draw_line(muzzle + offset, to_pos + offset, Color(0.3, 0.85, 1.0, fade), 2.0)
				_draw_muzzle_flash(muzzle, age, shooter_half)
				_draw_replay_shimmer(snapshot, str(payload.get("target_id", "")), str(payload.get("side", "")), int(payload.get("beams", 1)), age, to_pos, replay_px)
		elif event_type == "blast_damage":
			var hit_pos := _replay_ship_screen(snapshot, str(payload.get("ship_id", "")), replay_center, replay_px, replay_mid_screen)
			if hit_pos.x > -9000:
				_draw_replay_shimmer(snapshot, str(payload.get("ship_id", "")), str(payload.get("side", "")), int(payload.get("hits", 1)), age, hit_pos, replay_px)
		elif event_type == "ecm_fire":
			var center_pos := _replay_ship_screen(snapshot, str(payload.get("ship_id", "")), replay_center, replay_px, replay_mid_screen)
			if center_pos.x > -9000:
				for ring_index in range(3):
					draw_arc(center_pos, 16.0 + age * 28.0 + ring_index * 9.0, 0.0, TAU, 48, Color(0.75, 0.3, 1.0, fade * 0.7), 2.0)
		elif event_type == "point_defense_fire":
			var center_pos := _replay_ship_screen(snapshot, str(payload.get("ship_id", "")), replay_center, replay_px, replay_mid_screen)
			if center_pos.x > -9000:
				var shots := mini(12, int(payload.get("boxes", 1)))
				for shot_index in range(shots):
					var angle := TAU * float(shot_index) / float(maxi(1, shots)) + age * 5.0
					draw_line(center_pos, center_pos + Vector2.from_angle(angle) * 45.0, Color(1.0, 0.75, 0.2, fade), 1.5)
		elif event_type == "missile_activation":
			var missile_pos := _replay_missile_screen(snapshot, int(payload.get("salvo_id", -1)), replay_center, replay_px, replay_mid_screen)
			if missile_pos.x > -9000:
				draw_arc(missile_pos, 8.0 + age * 24.0, 0.0, TAU, 32, Color(0.2, 1.0, 0.8, fade), 2.0)
		elif event_type == "countermissile_launch":
			var from_pos := _replay_ship_screen(snapshot, str(payload.get("ship_id", "")), replay_center, replay_px, replay_mid_screen)
			var to_pos := _replay_missile_screen(snapshot, int(payload.get("salvo_id", -1)), replay_center, replay_px, replay_mid_screen)
			if from_pos.x > -9000 and to_pos.x > -9000:
				draw_line(from_pos, from_pos.lerp(to_pos, minf(1.0, age * 2.0)), Color(0.4, 1.0, 1.0, fade), 2.0)
		elif event_type == "missile_impact":
			var target_pos := _replay_ship_screen(snapshot, str(payload.get("target_id", "")), replay_center, replay_px, replay_mid_screen)
			if target_pos.x > -9000:
				draw_circle(target_pos, 8.0 + age * 24.0, Color(1.0, 0.35, 0.1, fade * 0.55))
				draw_string(font, target_pos + Vector2(12, -14), "-%d HULL" % int(payload.get("hull_damage", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.7, 0.3, fade))
				if int(payload.get("hits", 0)) > 0:
					_draw_replay_shimmer(snapshot, str(payload.get("target_id", "")), str(payload.get("side", "")), int(payload.get("hits", 0)), age, target_pos, replay_px)

		elif event_type == "ship_exploded":
			var blast_pos := _replay_ship_screen(snapshot, str(payload.get("ship_id", "")), replay_center, replay_px, replay_mid_screen)
			if blast_pos.x > -9000:
				var reach := float(payload.get("radius", 28.0)) * replay_px
				draw_circle(blast_pos, maxf(4.0, reach * 0.35 * minf(1.0, age * 2.0)), Color(1.0, 0.55, 0.15, fade * 0.5))
				draw_arc(blast_pos, maxf(6.0, reach * minf(1.0, age * 1.5)), 0.0, TAU, 96, Color(1.0, 0.45, 0.2, fade * 0.85), 2.5)

		elif event_type == "ship_destroyed":
			var target_pos := _replay_ship_screen(snapshot, str(payload.get("ship_id", "")), replay_center, replay_px, replay_mid_screen)
			if target_pos.x > -9000:
				draw_arc(target_pos, 12.0 + age * 45.0, 0.0, TAU, 48, Color(1.0, 0.15, 0.05, fade), 4.0)
				draw_line(target_pos + Vector2(-14, -14), target_pos + Vector2(14, 14), Color(1.0, 0.3, 0.1, fade), 3.0)
				draw_line(target_pos + Vector2(-14, 14), target_pos + Vector2(14, -14), Color(1.0, 0.3, 0.1, fade), 3.0)

	var visible_events: Array[Dictionary] = replay_log.events_at_or_before(replay_time)
	var latest_text := "No events yet"
	if not visible_events.is_empty():
		var latest: Dictionary = visible_events[-1]
		latest_text = "T+%.2f  %s" % [float(latest["time"]), str(latest["type"]).replace("_", " ")]
	draw_rect(Rect2(10, 10, 460, 58), Color(0.05, 0.02, 0.08, 0.9), true)
	draw_string(font, Vector2(22, 34), "REPLAY MODE - SEALED CYCLE %d - NO COMMANDS" % int(replay_log.cycle_number), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.8, 0.2))
	draw_string(font, Vector2(22, 56), latest_text + "   Drag map to pan; wheel or pinch to zoom", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.9, 0.9, 1.0))


func _draw_replay_ship(ship: Dictionary, screen_pos: Vector2, color: Color, font: Font, replay_px: float) -> void:
	if not bool(ship.get("alive", true)):
		draw_circle(screen_pos, 8.0, Color(0.3, 0.3, 0.3))
		draw_string(font, screen_pos + Vector2(12, 4), "%s (destroyed)" % str(ship.get("name", "Ship")), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.6, 0.6, 0.6))
		return
	var ship_scale := _ship_scale(replay_px)
	var live := _ship(str(ship.get("id", "")))
	var tons := _ship_tons(live) if not live.is_empty() else 0
	var half_len := _ship_half_length(tons, ship_scale)
	_draw_silhouette(tons, screen_pos, float(ship.get("facing", 0.0)), half_len, color)
	draw_string(font, screen_pos + Vector2(maxf(12.0, half_len * 0.6 + 6.0), 4), "%s H:%d M:%d" % [str(ship.get("name", "Ship")), int(ship.get("hull", 0)), int(ship.get("magazine", 0))], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, color)


# Build 106: clip link to viewport before issuing a single native draw_dashed_line() call
# (eliminates 2,500-5,000 individual draw_line() calls per frame when zoomed in with 12-ship groups).
func _draw_dotted_link(a: Vector2, b: Vector2, col: Color) -> void:
	if a.distance_squared_to(b) <= 0.01:
		return
	var clip_rect := Rect2(-VIEW_MARGIN, -VIEW_MARGIN, size.x + 2.0 * VIEW_MARGIN, size.y + 2.0 * VIEW_MARGIN)
	var seg := VectorVfxType.clip_segment_to_rect(a, b, clip_rect)
	if seg.size() < 2:
		return
	draw_dashed_line(Vector2(seg[0]), Vector2(seg[1]), col, 2.0, 5.0, false)


func _draw_background(map_h: float, mid_world: Vector2, _px: float) -> void:
	draw_rect(Rect2(0, 0, size.x, map_h), Color(0.012, 0.012, 0.03))
	# Nebula: painted once into a small texture and stretched over the map (it is soft, so the low
	# resolution doesn't show). Was 36 big see-through circles every frame.
	if nebula_texture == null:
		nebula_texture = _paint_nebula()
	draw_texture_rect(nebula_texture, Rect2(0, 0, size.x, map_h), false)
	# Build 103: Stars baked once into 2 parallax GPU textures (far + near) and tiled across the map
	# (replaces 420 GDScript draw_rect() calls every frame with 8 GPU-batched textured quads).
	if star_tex_far == null or star_tex_near == null:
		_paint_star_textures()
	_draw_scrolling_star_layer(star_tex_far, map_h, mid_world * 0.30)
	_draw_scrolling_star_layer(star_tex_near, map_h, mid_world * 0.75)


# Build 103: bake the 420 stars once onto two RGBA8 textures (far & near parallax layers).
func _paint_star_textures() -> void:
	var w := STAR_TEXTURE_SIZE.x
	var h := STAR_TEXTURE_SIZE.y
	var img_far := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var img_near := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img_far.fill(Color(0, 0, 0, 0))
	img_near.fill(Color(0, 0, 0, 0))
	for st in stars:
		var depth := float(st["d"])
		var img := img_near if depth >= 0.6 else img_far
		var cx := clampi(int(float(st["x"]) * float(w)), 0, w - 1)
		var cy := clampi(int(float(st["y"]) * float(h)), 0, h - 1)
		var a := clampf(0.3 + 0.6 * depth, 0.25, 0.95)
		var col := Color(1.0, 1.0, 1.0, a)
		var span := 1 if float(st["r"]) >= 1.05 else 0
		for dy in range(span + 1):
			for dx in range(span + 1):
				var px_i := (cx + dx) % w
				var py_i := (cy + dy) % h
				img.set_pixel(px_i, py_i, col)
	star_tex_far = ImageTexture.create_from_image(img_far)
	star_tex_near = ImageTexture.create_from_image(img_near)


func _draw_scrolling_star_layer(tex: ImageTexture, map_h: float, scroll: Vector2) -> void:
	if tex == null or size.x <= 1.0 or map_h <= 1.0:
		return
	var ox := fposmod(-scroll.x, size.x)
	var oy := fposmod(-scroll.y, map_h)
	draw_texture_rect(tex, Rect2(ox - size.x, oy - map_h, size.x, map_h), false)
	draw_texture_rect(tex, Rect2(ox, oy - map_h, size.x, map_h), false)
	draw_texture_rect(tex, Rect2(ox - size.x, oy, size.x, map_h), false)
	draw_texture_rect(tex, Rect2(ox, oy, size.x, map_h), false)


# The nebula layer, once: each blob is the same six stacked soft discs the old drawing used.
func _paint_nebula() -> ImageTexture:
	var w := NEBULA_TEXTURE_SIZE.x
	var h := NEBULA_TEXTURE_SIZE.y
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var aspect := 16.0 / 9.0
	for n in nebulae:
		var col: Color = n["c"]
		var cx := float(n["x"]) * float(w)
		var cy := float(n["y"]) * float(h)
		var rad := float(n["r"]) * float(w)   # the old radius scaled with the wider side
		var x0 := maxi(0, int(cx - rad))
		var x1 := mini(w - 1, int(cx + rad))
		var y0 := maxi(0, int(cy - rad / aspect))
		var y1 := mini(h - 1, int(cy + rad / aspect))
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				var dist := Vector2(float(x) - cx, (float(y) - cy) * aspect).length() / maxf(1.0, rad)
				var layers := 0
				for layer in range(6):
					if dist <= 1.0 - float(layer) * 0.14:
						layers += 1
				if layers == 0:
					continue
				var add := 1.0 - pow(1.0 - 0.035, float(layers))
				var under := img.get_pixel(x, y)
				var a := under.a + add * (1.0 - under.a)
				var mix := add / maxf(0.0001, a)
				img.set_pixel(x, y, Color(lerpf(under.r, col.r, mix), lerpf(under.g, col.g, mix), lerpf(under.b, col.b, mix), a))
	return ImageTexture.create_from_image(img)


# Build 106: append one ship's visible trail segments into the shared batched arrays.
func _append_trail_batch(who: String, mid_world: Vector2, mid_screen: Vector2, px: float, col: Color, view: Rect2, out_pts: PackedVector2Array, out_cols: PackedColorArray) -> void:
	if not trails.has(who):
		return
	var t: Array = trails[who]
	var n := t.size()
	if n < 2:
		return
	var inv_n := 0.7 / float(n - 1)
	var prev_s := mid_screen + (Vector2(t[0]) - mid_world) * px
	for i in range(1, n):
		var cur_s := mid_screen + (Vector2(t[i]) - mid_world) * px
		if view.has_point(prev_s) or view.has_point(cur_s):
			out_pts.append(prev_s)
			out_pts.append(cur_s)
			out_cols.append(Color(col.r, col.g, col.b, float(i) * inv_n))
		prev_s = cur_s


func _append_quad_tri(v0: Vector2, v1: Vector2, v2: Vector2, v3: Vector2, col: Color) -> void:
	var base := _batch_tri_pts.size()
	_batch_tri_pts.append(v0)
	_batch_tri_pts.append(v1)
	_batch_tri_pts.append(v2)
	_batch_tri_pts.append(v3)
	_batch_tri_cols.append(col)
	_batch_tri_cols.append(col)
	_batch_tri_cols.append(col)
	_batch_tri_cols.append(col)
	_batch_tri_idx.append(base)
	_batch_tri_idx.append(base + 1)
	_batch_tri_idx.append(base + 2)
	_batch_tri_idx.append(base)
	_batch_tri_idx.append(base + 2)
	_batch_tri_idx.append(base + 3)


func _draw_arcs(sh: Dictionary, sc: Vector2, px: float, col: Color) -> void:
	# Build 134: Crisp tactical firing arc envelopes (forward/aft 60 deg chase, 120 deg port/stbd broadside, 360 deg station)
	# scaled out to tactical engagement range so pressing/clicking [R] ARCS is immediately readable.
	var rad: float = clampf(maxf(28.0 * px, 118.0), 96.0, 260.0)
	var f: float = float(sh["facing"])
	var font := ThemeDB.fallback_font
	var arcs := {}
	for mname in FiringArcsType.MOUNT_SECTORS.keys():
		var spec: Array = FiringArcsType.MOUNT_SECTORS[mname]
		arcs[mname] = [f + float(spec[0]), float(spec[1])]
	var label_map := {"forward": "BOW", "aft": "STERN", "port": "PORT", "starboard": "STBD"}
	for mname in arcs.keys():
		if not sh["data"].get("mounts", {}).has(mname):
			continue
		var m: Dictionary = sh["data"]["mounts"][mname]
		if not (m.has("laser_damage") or m.has("graser_damage") or m.has("missile_tubes")):
			continue
		var half_deg: float = float(arcs[mname][1])
		var is_broad: bool = (str(mname) == "port" or str(mname) == "starboard")
		var arc_col: Color = col if is_broad else Color(1.0, 0.80, 0.34)
		if half_deg >= 180.0:
			draw_circle(sc, rad * 0.65, Color(arc_col.r, arc_col.g, arc_col.b, 0.10))
			draw_arc(sc, rad * 0.65, 0.0, TAU, 48, Color(arc_col.r, arc_col.g, arc_col.b, 0.55), 1.4, true)
			continue
		var arc_r: float = rad if is_broad else rad * 0.72
		var centre: float = float(arcs[mname][0])
		var half: float = deg_to_rad(half_deg)
		var pts := PackedVector2Array([sc])
		for i in range(25):
			var a: float = centre - half + (2.0 * half) * float(i) / 24.0
			pts.append(sc + Vector2.from_angle(a) * arc_r)
		draw_colored_polygon(pts, Color(arc_col.r, arc_col.g, arc_col.b, 0.11 if is_broad else 0.09))
		var loop := pts.duplicate()
		loop.append(sc)
		draw_polyline(loop, Color(arc_col.r, arc_col.g, arc_col.b, 0.62), 1.3, true)
		var lbl: String = str(label_map.get(str(mname), str(mname).to_upper()))
		var lp: Vector2 = sc + Vector2.from_angle(centre) * (arc_r - 18.0)
		draw_string(font, lp + Vector2(-18.0, 4.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 36.0, 10, Color(arc_col.r, arc_col.g, arc_col.b, 0.92))


# Screen angle pointing out of one broadside, found by asking the damage code which mount
# faces a test point, so it always agrees with how hits are resolved.
func _broadside_angle(sh: Dictionary, side: String) -> float:
	var f: float = float(sh["facing"])
	for a in [f + PI / 2.0, f - PI / 2.0]:
		var probe: Vector2 = Vector2(sh["pos"]) + Vector2.from_angle(float(a)) * 10.0
		if str(DamageResolverType.SIDE_FOR_MOUNT.get(DamageResolverType.facing_mount(sh, probe), "")) == side:
			return float(a)
	return f + PI / 2.0


# A bright band on the broadside the wedge covers; a faint dashed band while the ship is rolling.
func _draw_wedge(sh: Dictionary, sc: Vector2) -> void:
	if not bool(sh.get("alive", false)):
		return
	var covered := str(sh.get("wedge_side", ""))
	var rolling: bool = float(sh.get("wedge_roll_left", 0.0)) > 0.0
	var side := str(sh.get("wedge_target", "")) if rolling else covered
	if side == "":
		return
	var centre := _broadside_angle(sh, side)
	var half := deg_to_rad(60.0)
	if rolling:
		for i in range(6):
			var a0: float = centre - half + (2.0 * half) * float(i) / 6.0
			draw_arc(sc, 24.0, a0, a0 + half / 6.0, 4, Color(1.0, 0.95, 0.6, 0.45), 2.0)
	else:
		draw_arc(sc, 24.0, centre - half, centre + half, 24, Color(1.0, 0.95, 0.6, 0.9), 4.0)


func _draw_range_ring(_s: Dictionary, radius: float, col: Color, label: String, c: Vector2, _mid_world: Vector2, _mid_screen: Vector2, px: float, font: Font) -> void:
	var r_px := radius * px
	var clip_rect := Rect2(-VIEW_MARGIN, -VIEW_MARGIN, size.x + 2.0 * VIEW_MARGIN, size.y + 2.0 * VIEW_MARGIN)
	if not VectorVfxType.circle_perimeter_intersects_rect(c, r_px, clip_rect):
		return
	draw_arc(c, r_px, 0.0, TAU, 64, Color(col.r, col.g, col.b, 0.5), 1.5)
	if label != "":
		var lbl_pos := c + Vector2(0.0, -r_px - 4.0)
		if clip_rect.has_point(lbl_pos):
			draw_string(font, lbl_pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)


func _zoom_at(mouse: Vector2, factor: float) -> void:
	# Keep the world point under the mouse fixed while zooming.
	var old_zoom := zoom
	zoom = clampf(zoom * factor, ZOOM_MIN, ZOOM_MAX)
	var world_under: Vector2 = last_mid_world + (mouse - last_mid_screen) / last_px
	var new_px := last_px * zoom / old_zoom
	cam_pos = world_under - (mouse - last_mid_screen) / new_px
	cam_follow = false
	last_px = new_px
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
	return copy


# Runs a light copy of every living ship forward t seconds. Returns {"pos": {id: Vector2},
# "paths": {id: PackedVector2Array}, "missiles": [Vector2]}. Cached by _draw_ghosts, so it only
# reruns when a plan or the time slider changes.
func _predict(t: float) -> Dictionary:
	var copies := {}
	var paths := {}
	for s in fleet:
		if bool(s["alive"]):
			var sid := str(s["id"])
			copies[sid] = _light(s)
			paths[sid] = PackedVector2Array([copies[sid]["pos"]])
	var n := maxi(1, int(t * 10.0))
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
		anchor_copies[fid] = (formations[fid]["anchor"] as Dictionary).duplicate()
	var sample_step: int = maxi(1, floori(float(n) / 20.0))
	for i in range(n):
		var elapsed := float(i) * dt
		while not pending.is_empty() and float(pending[0]["t"]) <= elapsed + QUEUE_EPSILON:
			var q: Dictionary = pending.pop_front()
			var copy: Dictionary = copies[str(q.get("shooter", ""))]
			var preview_q := q.duplicate()
			var aim := _order_target(q)
			if not aim.is_empty() and copies.has(str(aim["id"])):
				preview_q["_preview_target"] = copies[str(aim["id"])]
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


func _draw_ghosts(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	var t := time_slider.value
	var plans := PackedStringArray()
	for s in fleet:
		plans.append("%d%.3f%.2f%s%s" % [int(s["alive"]), float(s["plan_facing"]), float(s["plan_thrust"]), str(s.get("coast", false)), str(s.get("dest", "")) + str(s.get("dest_facing", ""))])
	for fid in formations:
		var fa: Dictionary = formations[fid]["anchor"]
		plans.append("F%d:%.3f%.2f%s%.1f%s" % [fid, float(fa["plan_facing"]), float(fa["plan_thrust"]), str(fa.get("coast", false)), float(formations[fid]["spacing"]), str(fa.get("dest", "")) + str(fa.get("dest_facing", ""))])
	var key := "%.2f|%d|%d|%d|%d|%s" % [t, missiles.size(), queue.size(), next_order_id, next_formation_id * 100 + formations.size(), "".join(plans)]
	if key != predict_key:
		predict_key = key
		var predict_start := Time.get_ticks_usec()
		predict_val = _predict(t)
		perf_predict_ms = float(Time.get_ticks_usec() - predict_start) / 1000.0
	var pred := predict_val
	var active_id := str(_active_friendly().get("id", ""))
	for s in fleet:
		var sid := str(s["id"])
		if not pred["pos"].has(sid) or not _detected_ship(s):
			continue
		var hostile := _is_hostile(s)
		var col := _ship_color(s)
		var line := PackedVector2Array()
		for point in pred["paths"][sid]:
			line.append(mid_screen + (point - mid_world) * px)
		if line.size() > 1:
			draw_polyline(line, Color(col.r, col.g, col.b, 0.45 if hostile else 0.6), 1.5 if hostile else 2.0)
		var ghost: Vector2 = mid_screen + (pred["pos"][sid] - mid_world) * px
		draw_circle(ghost, 8.0, Color(col.r, col.g, col.b, 0.35))
		if sid == active_id:
			draw_string(font, ghost + Vector2(12, -10), "T+%.1fs" % t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.65))
	for sp in pred["missiles"]:
		draw_circle(mid_screen + (sp - mid_world) * px, 2.5, Color(1, 0.9, 0.2, 0.35))


func _draw_wheel(sc: Vector2, font: Font) -> void:
	var hship := _helm_ship()
	var full_w: bool = map_overlay.layer_enabled("wheel_full") or map_hover.distance_to(sc) <= WHEEL_R + 28.0
	var ring_col := Color(0.42, 0.50, 0.58, 0.85 if full_w else 0.28)
	draw_arc(sc, WHEEL_R, 0.0, TAU, 64, ring_col, 1.0)
	var cur_ang := float(hship["facing"])
	var plan_ang := float(hship["plan_facing"])
	if full_w:
		for deg in range(0, 360, 10):
			var a: float = deg_to_rad(float(deg))
			var is_major: bool = deg % 30 == 0
			var inner: Vector2 = sc + Vector2.from_angle(a) * (WHEEL_R - (6.0 if is_major else 3.0))
			draw_line(inner, sc + Vector2.from_angle(a) * WHEEL_R, Color(0.6, 0.65, 0.7, 0.85), 1.0)
			if is_major:
				var lbl: Vector2 = sc + Vector2.from_angle(a) * (WHEEL_R + 14.0)
				draw_string(font, lbl + Vector2(-10, 4), "%d" % deg, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.8, 0.84, 0.88, 0.88))
		var plan_deg := int(round(fposmod(rad_to_deg(plan_ang), 360.0))) % 360
		draw_string(font, sc + Vector2(-30, WHEEL_R + 30), "planned %d°" % plan_deg, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.9, 0.2))
	else:
		# Compact Clean mode: 4 subtle cardinal ticks only (hover near wheel for full 360° dial).
		for deg_c in [0, 90, 180, 270]:
			var ac: float = deg_to_rad(float(deg_c))
			draw_line(sc + Vector2.from_angle(ac) * (WHEEL_R - 4.0), sc + Vector2.from_angle(ac) * WHEEL_R, Color(0.55, 0.68, 0.78, 0.45), 1.0)
	var plan_pt: Vector2 = sc + Vector2.from_angle(plan_ang) * WHEEL_R
	draw_circle(plan_pt, 4.5, Color(1, 0.9, 0.2, 0.92))
	draw_line(sc, sc + Vector2.from_angle(cur_ang) * (WHEEL_R if full_w else WHEEL_R * 0.78), Color(0.3, 0.8, 1.0, 0.85 if full_w else 0.55), 1.8)
	if full_w or absf(angle_difference(cur_ang, plan_ang)) > 0.03:
		draw_line(sc, sc + Vector2.from_angle(plan_ang) * (WHEEL_R - 8.0), Color(1, 0.9, 0.2, 0.88), 1.8)


func _draw_ship(s: Dictionary, sc: Vector2, col: Color, font: Font, lag_s: float = 0.0, facing_override: float = NAN) -> void:
	if bool(s.get("withdrawn", false)):
		return   # Build 85: gone from the map
	var use_facing := float(s["facing"]) if is_nan(facing_override) else facing_override
	var lag_note := " (-%ds)" % roundi(lag_s) if lag_s >= 1.0 else ""
	# Build 76: struck and captured ships stay on the map as dimmed hulls (they can be boarded).
	if _is_hulk(s):
		var hulk_tons := _ship_tons(s)
		var hulk_len := _ship_half_length(hulk_tons, _ship_scale(last_px))
		var dim := Color(col.r * 0.55 + 0.15, col.g * 0.55 + 0.15, col.b * 0.55 + 0.15, 0.75)
		if _is_hostile(s) and _id_stage(s) == ID_NONE:
			draw_colored_polygon(ShipSilhouetteType.diamond(sc, maxf(6.0, hulk_len * 0.7)), Color(dim, 0.4))
		else:
			_draw_silhouette(hulk_tons, sc, use_facing, hulk_len, dim)
			if vector_vfx != null:
				vector_vfx.draw_hull_breaches(self, s, sc, use_facing, hulk_len)
		var hulk_ring := maxf(14.0, hulk_len + 4.0)
		if selected_ship == str(s["id"]):
			draw_arc(sc, hulk_ring, 0.0, TAU, 40, Color(1, 1, 1), 1.5)
		var tag := "captured" if bool(s.get("captured", false)) else "struck"
		draw_string(font, sc + Vector2(hulk_ring + 2.0, 4), "%s (%s)%s" % [_shown_name(s), tag, lag_note], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(dim, 0.9))
		return
	if not s["alive"]:
		if vector_vfx != null and vector_vfx.has_wreck(str(s["id"])):
			return
		draw_circle(sc, 8.0, Color(0.3, 0.3, 0.3))
		draw_string(font, sc + Vector2(12, 4), "%s (destroyed)" % _shown_name(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.6, 0.6, 0.6))
		return
	var ship_scale := _ship_scale(last_px)
	var ship_key := str(s["id"])
	# Build 73: an enemy ship you haven't identified yet is a plain diamond with no facing or size.
	if _id_stage(s) == ID_NONE:
		var r := ship_scale * 0.7
		var mark := ShipSilhouetteType.diamond(sc, r)
		draw_colored_polygon(mark, Color(col.r, col.g, col.b, 0.35))
		var mark_closed := mark.duplicate()
		mark_closed.append(mark[0])
		draw_polyline(mark_closed, Color(col, 0.95), 1.5, true)
		var mark_ring := maxf(14.0, r + 4.0)
		if lag_s >= 1.0:
			draw_arc(sc, mark_ring + 2.0, 0.0, TAU, 24, Color(CONTACT_PULSE_COL_FRIENDLY, 0.55), 1.0)
		if selected_ship == ship_key:
			draw_arc(sc, mark_ring, 0.0, TAU, 40, Color(1, 1, 1), 1.5)
		if ship_key in launch_group:
			draw_arc(sc, mark_ring + 4.0, 0.0, TAU, 40, Color(1.0, 0.8, 0.2), 2.0)
		draw_string(font, sc + Vector2(maxf(12.0, r + 6.0), 4), _shown_name(s) + lag_note, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
		return
	# Build 69/121: disguised Q-Ships draw as a boxy merchant freighter with [MERCH] tag until unmasked.
	var tons := _ship_tons(s)
	var half_len := _ship_half_length(tons, ship_scale)
	var is_q_disg := QShipOpsType.is_disguised(s)
	if is_q_disg:
		var merch_pts := ShipSilhouetteType.place_points(QShipOpsType.merchant_outline(), sc, use_facing, half_len)
		var merch_fill := Color(0.86, 0.70, 0.34, 0.90) if not _is_hostile(s) else Color(0.84, 0.56, 0.30, 0.90)
		draw_colored_polygon(merch_pts, merch_fill)
		var merch_closed := merch_pts.duplicate()
		merch_closed.append(merch_pts[0])
		draw_polyline(merch_closed, Color(col.r, col.g, col.b, 0.95), 1.4, true)
		var fwd_m := Vector2.from_angle(use_facing)
		draw_line(sc + fwd_m * half_len * 0.96, sc + fwd_m * (half_len * 0.96 + maxf(3.0, half_len * 0.2)), Color(1.0, 0.92, 0.62, 0.8), 1.4, true)
	elif bool(s.get("is_lac_squadron", false)):
		var lac_hl := clampf(half_len * 0.72, 5.5, 16.0)
		var lac_pts := ShipSilhouetteType.place_points(ShipSilhouetteType.lac_outline(), sc, use_facing, lac_hl)
		draw_colored_polygon(lac_pts, col)
		var lac_cl := lac_pts.duplicate()
		lac_cl.append(lac_pts[0])
		draw_polyline(lac_cl, Color(1.0, 1.0, 1.0, 0.75), 1.1, true)
	elif bool(s.get("clac_carrier", false)):
		_draw_wedge_glow(s, tons, sc, half_len)
		var clac_pts := ShipSilhouetteType.place_points(ShipSilhouetteType.clac_outline(), sc, use_facing, half_len)
		draw_colored_polygon(clac_pts, col)
		var clac_cl := clac_pts.duplicate()
		clac_cl.append(clac_pts[0])
		draw_polyline(clac_cl, Color(0.55, 0.96, 0.80, 0.85), 1.3, true)
		if half_len >= IMPELLER_MARK_MIN_PX:
			var bay_pts := ShipSilhouetteType.place_points(ShipSilhouetteType.clac_bay_marks(), sc, use_facing, half_len)
			for bi in range(0, bay_pts.size() - 1, 2):
				draw_line(bay_pts[bi], bay_pts[bi + 1], Color(0.10, 0.24, 0.20, 0.85), 1.6, true)
	else:
		_draw_wedge_glow(s, tons, sc, half_len)
		_draw_silhouette(tons, sc, use_facing, half_len, col)
	if vector_vfx != null:
		vector_vfx.draw_hull_breaches(self, s, sc, use_facing, half_len)
	var ring := maxf(14.0, half_len + 4.0)
	if int(s.get("q_alpha_cycles", 0)) > 0:
		draw_arc(sc, ring + 2.5, 0.0, TAU, 36, Color(1.0, 0.86, 0.25, 0.90), 2.0)
	if lag_s >= 1.0:
		# Build 95: faint cyan relay halo shows this enemy position is light-delayed intel from another fleet.
		draw_arc(sc, ring + 2.0, 0.0, TAU, 24, Color(CONTACT_PULSE_COL_FRIENDLY, 0.55), 1.0)
	if selected_ship == ship_key:
		draw_arc(sc, ring, 0.0, TAU, 40, Color(1, 1, 1), 1.5)
	if ship_key in launch_group:
		draw_arc(sc, ring + 4.0, 0.0, TAU, 40, Color(1.0, 0.8, 0.2), 2.0)
	var label_dx := maxf(12.0, half_len * 0.6 + 6.0)
	var q_tag := " [MERCH]" if is_q_disg else (" [ALPHA!]" if int(s.get("q_alpha_cycles", 0)) > 0 else "")
	var g_badge := ""
	if not _is_hostile(s):
		var gnum := ControlGroupsType.group_of(control_groups, ship_key)
		if gnum > 0:
			var is_gl := str(group_leads.get(gnum, "")) == ship_key
			g_badge = "[%d%s] " % [gnum, "*" if is_gl else ""]
	var label_col := Color(1.0, 0.82, 0.36) if is_q_disg else (Color(1.0, 0.90, 0.35) if int(s.get("q_alpha_cycles", 0)) > 0 else col)
	var is_sel_s: bool = (selected_ship == ship_key) or (ship_key in launch_group)
	var is_hov_s: bool = map_hover.distance_to(sc) <= maxf(24.0, ring + 8.0)
	# Build 140: Titanic Crowded-Map LOD declutters zoomed-out 20+ ship fleet actions.
	var titanic_lod_hide: bool = (fleet.size() >= 20 and last_px < 4.5 and not is_sel_s and not is_hov_s and int(s.get("slot", 1)) != 0)
	if not titanic_lod_hide and map_overlay.show_ship_label(is_sel_s, is_hov_s):
		var full_lbl := g_badge + _shown_name(s) + q_tag + lag_note
		var lsz := font.get_string_size(full_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		_frame_ship_labels.append({
			"id": ship_key,
			"pos": sc + Vector2(label_dx, 4.0),
			"text": full_lbl,
			"w": lsz.x + 6.0,
			"h": 16.0,
			"font_size": 14,
			"color": label_col,
			"priority": 3 if selected_ship == ship_key else (2 if is_hov_s else (1 if is_sel_s else 0)),
		})
	if map_overlay.show_stamina_bar(_stamina(s), selected_ship == ship_key):
		_draw_stamina(s, sc)
	_draw_silence(s, sc, font)


# Build 125: Battle Map De-Clutter preset cycling, Settings sync, and Clear View (H) panel toggle.
func _sync_map_overlay_ui() -> void:
	if map_preset_btn != null:
		map_preset_btn.text = "Map: %s (V)" % MapOverlayConfigType.label_for(map_overlay.preset)
	for lk in map_layer_checks.keys():
		var cb: CheckBox = map_layer_checks[lk]
		if cb != null:
			cb.set_pressed_no_signal(map_overlay.layer_enabled(str(lk)))


func _on_map_preset_changed(new_preset: String) -> void:
	map_overlay.set_preset(new_preset)
	_sync_map_overlay_ui()
	queue_redraw()


func _refresh_tactical_header() -> void:
	if tactical_header == null:
		return
	var hide_tac: bool = (main_menu_ui != null and main_menu_ui.visible) or (strategic_ui != null and strategic_ui.visible)
	tactical_header.visible = not hide_tac
	if hide_tac:
		if estimate_strip != null:
			estimate_strip.visible = false
		return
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
		var ef: String = str(active_strategic_encounter.get("enemy_faction", ""))
		if ef == "pirate" or ef == "pirates":
			e_tag = "PIR"
		elif ef == "manticore":
			e_tag = "RMN"
		elif ef == "andermani":
			e_tag = "IAN"
		elif ef == "silesia":
			e_tag = "SCN"
	var cycle_num: int = maxi(1, int(floor(game_time / maxf(1.0, CYCLE_SECONDS))) + 1)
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
		"arcs_on": arcs_pinned or (map_overlay != null and map_overlay.layer_enabled("firing_arcs")),
		"clear_on": clear_view_active,
	})


func _on_ui_palette_changed(_new_palette: String) -> void:
	_apply_ui_text_scale()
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


# Map pixels from a ship's centre to its nose: the zoom-driven base size times the mass scale.
func _ship_half_length(tons: int, ship_scale: float) -> float:
	return ship_scale * SHIP_HALF_LENGTH * ShipSilhouetteType.size_factor(tons)


# Build 79: ship drawing scale for a zoom (pixels per hex). It grows as you zoom in; the cap was
# 24 px, now SHIP_SCALE_MAX, so close zoom shows the hulls in detail.
const SHIP_SCALE_MAX := 160.0


func _ship_scale(pixels: float) -> float:
	# Small zooms as before; from about 25 px per hex the hull grows in step with the map.
	return clampf(maxf(8.0 + pixels * 0.1, pixels * 0.45), 8.0, SHIP_SCALE_MAX)


# Filled hull in the ship's colour, a thin light outline, and a short nose tick so the facing reads
# even when the two hammerheads look alike at small sizes.
func _draw_silhouette(tons: int, centre: Vector2, facing: float, half_len: float, col: Color) -> void:
	var hull := ShipSilhouetteType.placed(tons, centre, facing, half_len)
	draw_colored_polygon(hull, Color(col.r, col.g, col.b, 0.9))
	var closed := hull.duplicate()
	closed.append(hull[0])
	draw_polyline(closed, Color(1, 1, 1, 0.65), 1.0, true)
	# Build 73: impeller ring marks across each hammerhead, once the hull is big enough to show them.
	if half_len >= IMPELLER_MARK_MIN_PX:
		var bars := ShipSilhouetteType.place_points(ShipSilhouetteType.impeller_bars(tons), centre, facing, half_len)
		var bar_col := col.darkened(0.5)
		for i in range(0, bars.size() - 1, 2):
			draw_line(bars[i], bars[i + 1], Color(bar_col, 0.9), maxf(1.0, half_len * 0.07), true)
	var fwd := Vector2.from_angle(facing)
	draw_line(centre + fwd * half_len, centre + fwd * (half_len + maxf(3.0, half_len * 0.25)), Color(1, 1, 1, 0.75), 1.5, true)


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


# Build 73: a soft blue band over the hull, flaring at the bow, while the drive is on. It pulses
# slowly so it reads as a live field rather than part of the hull.
func _draw_wedge_glow(s: Dictionary, tons: int, centre: Vector2, half_len: float) -> void:
	var strength := _wedge_strength(s)
	if strength <= 0.0:
		return
	var pulse := 0.85 + 0.15 * sin(float(Time.get_ticks_msec()) / 450.0)
	var facing := float(s["facing"])
	if titanic_vfx_layer != null and titanic_vfx_layer.visible:
		var wcol := Color(WEDGE_GLOW_COL.r, WEDGE_GLOW_COL.g, WEDGE_GLOW_COL.b, WEDGE_GLOW_ALPHA * 1.35 * strength * pulse)
		titanic_vfx_layer.add_wedge_glow(centre, facing, half_len, wcol)
		return
	var outer := ShipSilhouetteType.place_points(ShipSilhouetteType.wedge(tons), centre, facing, half_len * 1.1)
	var inner := ShipSilhouetteType.place_points(ShipSilhouetteType.wedge(tons), centre, facing, half_len * 0.9)
	draw_colored_polygon(outer, Color(WEDGE_GLOW_COL, WEDGE_GLOW_ALPHA * 0.5 * strength * pulse))
	draw_colored_polygon(inner, Color(WEDGE_GLOW_COL, WEDGE_GLOW_ALPHA * strength * pulse))


# Your silent ships: a faint violet ring at the range enemy sensors would find them, and a tag.
# Build 89: dark ships get a pale steel ring at their stealth detection range and a DARK tag;
# waking ships say what comes back next.
func _draw_silence(s: Dictionary, sc: Vector2, font: Font) -> void:
	if _is_hostile(s):
		return
	var s_clip := Rect2(-VIEW_MARGIN, -VIEW_MARGIN, size.x + 2.0 * VIEW_MARGIN, size.y + 2.0 * VIEW_MARGIN)
	if StealthType.active(s):
		var steel := Color(0.62, 0.74, 0.86)
		var dark_r := _detect_range(PASSIVE_SHIP_RANGE, s) * last_px
		if VectorVfxType.circle_perimeter_intersects_rect(sc, dark_r, s_clip):
			draw_arc(sc, dark_r, 0.0, TAU, 96, Color(steel, 0.28), 1.0)
		if StealthType.is_dark(s):
			draw_string(font, sc + Vector2(12, 32), "DARK", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(steel, 0.95))
		else:
			var wake_step := StealthType.next_step(s, game_time)
			draw_string(font, sc + Vector2(12, 32), "WAKING: %s in %d s" % [str(wake_step.get("what", "")), int(ceil(float(wake_step.get("left", 0.0))))], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.72, 0.2, 0.9))
		return
	if SilentRunningType.mode(s) == "loud":
		return
	var violet := Color(0.72, 0.62, 1.0)
	if SilentRunningType.is_silent(s):
		if not _is_hostile(s):
			var sil_r := SilentRunningType.detect_range(PASSIVE_SHIP_RANGE, s) * last_px
			if VectorVfxType.circle_perimeter_intersects_rect(sc, sil_r, s_clip):
				draw_arc(sc, sil_r, 0.0, TAU, 96, Color(violet, 0.18), 1.0)
		draw_string(font, sc + Vector2(12, 32), "SILENT", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(violet, 0.9))
	else:
		draw_string(font, sc + Vector2(12, 32), "GOING LOUD %d s" % int(ceil(SilentRunningType.wake_left(s, game_time))), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.72, 0.2, 0.9))


# ---------- light show (Build 89, owner: "a coloured light show around the ship", Geometry Wars) ----------
# Neon sparks and spinning polygon rings for ECM, decoys, point defense and countermissile kills.
# Sparks live in screen pixels around an anchor (a ship, or a fixed map point), so they read the same
# at every zoom and grow a little when you zoom in. They slow down as they fly (FX_DRAG) and fade.
# Purely visual: they use the global random numbers, never the battle dice. Shown for your ships, and
# for enemy ships and salvos only while you can see them. Not in the replay review.

const FX_SPARK_MAX := 700       # oldest sparks are overwritten in O(1), so a 12 v 12 stays fast
const FX_RING_MAX := 120        # Build 103: cap active light-show rings so close-in brawls never spike
const FX_DRAG := 2.6            # per second: how fast sparks slow down
const FX_FRIENDLY_NEON := [Color(0.25, 0.95, 1.0), Color(1.0, 0.3, 0.9), Color(0.45, 1.0, 0.4), Color(0.55, 0.6, 1.0)]
const FX_HOSTILE_NEON := [Color(1.0, 0.45, 0.15), Color(1.0, 0.25, 0.55), Color(1.0, 0.9, 0.25), Color(1.0, 0.6, 0.85)]
const FX_WEDGE_NEON := [Color(0.7, 0.85, 1.0), Color(0.35, 0.7, 1.0), Color(1.0, 1.0, 1.0)]
const FX_PD_NEON := [Color(1.0, 0.85, 0.3), Color(1.0, 0.6, 0.15), Color(1.0, 1.0, 0.85)]
const FX_CM_NEON := [Color(0.35, 0.9, 1.0), Color(0.8, 0.95, 1.0), Color(0.6, 0.5, 1.0), Color(1.0, 1.0, 1.0)]


func _fx_visible_ship(ship: Dictionary) -> bool:
	return not ship.is_empty() and (not _is_hostile(ship) or _detected_ship(ship))


func _fx_palette(ship: Dictionary) -> Array:
	return FX_HOSTILE_NEON if _is_hostile(ship) else FX_FRIENDLY_NEON


# Direction (map frame) from a ship toward where the threat comes from, or ZERO if unknown.
func _fx_threat_dir(ship: Dictionary, from_point) -> Vector2:
	if from_point == null:
		return Vector2.ZERO
	var d: Vector2 = Vector2(from_point) - Vector2(ship["pos"])
	return d.normalized() if d.length() > 0.001 else Vector2.ZERO


func _fx_pick_angle(dir: Vector2, spread: float) -> float:
	if dir == Vector2.ZERO:
		return randf() * TAU
	return dir.angle() + randf_range(-spread, spread)


func _fx_spark(ship: Dictionary, anchor: Vector2, off: Vector2, vel: Vector2, col: Color, life: float, width: float, delay: float = 0.0) -> void:
	var entry := {"ship": ship, "anchor": anchor, "off": off, "vel": vel, "col": col, "life": life, "width": width, "age": -delay}
	if fx_sparks.size() >= FX_SPARK_MAX:
		fx_sparks[fx_spark_cursor % FX_SPARK_MAX] = entry
		fx_spark_cursor = (fx_spark_cursor + 1) % FX_SPARK_MAX
	else:
		fx_sparks.append(entry)


func _fx_burst(ship: Dictionary, anchor: Vector2, off: Vector2, count: int, speed_lo: float, speed_hi: float, cols: Array, life: float, width: float, dir: Vector2 = Vector2.ZERO, spread: float = PI, delay: float = 0.0) -> void:
	for i in range(count):
		var a := _fx_pick_angle(dir, spread)
		var v := Vector2.from_angle(a) * randf_range(speed_lo, speed_hi)
		_fx_spark(ship, anchor, off, v, cols[randi() % cols.size()], life * randf_range(0.7, 1.15), width, delay)


func _fx_ring(ship: Dictionary, anchor: Vector2, off: Vector2, col: Color, sides: int, r0: float, r1: float, life: float, spin: float, delay: float, width: float) -> void:
	var entry := {"ship": ship, "anchor": anchor, "off": off, "col": col, "sides": sides, "r0": r0, "r1": r1,
		"life": life, "spin": spin, "rot0": randf() * TAU, "width": width, "age": -delay}
	if fx_rings.size() >= FX_RING_MAX:
		fx_rings[fx_ring_cursor % FX_RING_MAX] = entry
		fx_ring_cursor = (fx_ring_cursor + 1) % FX_RING_MAX
	else:
		fx_rings.append(entry)


# ECM: three neon polygons spin out from the hull, sparks spray all round, and each missile the
# jamming defeats pops in a small burst on the side the salvo comes from. Over the wedge: blue-white.
func _fx_ecm_show(ship: Dictionary, strength: int, kills: int, from_point, wedge: bool, decoy_mount: String) -> void:
	if not _fx_visible_ship(ship):
		return
	if tactical_audio != null:
		tactical_audio.play("ecm_hum", Vector2(ship["pos"]), 1.0)
	var cols: Array = FX_WEDGE_NEON if wedge else _fx_palette(ship)
	var spin_dir := 1.0 if randf() < 0.5 else -1.0
	_fx_ring(ship, Vector2.ZERO, Vector2.ZERO, cols[0], 6, 10.0, 46.0, 0.85, 2.2 * spin_dir, 0.0, 2.0)
	_fx_ring(ship, Vector2.ZERO, Vector2.ZERO, cols[1 % cols.size()], 4, 14.0, 56.0, 0.9, -3.2 * spin_dir, 0.08, 1.6)
	_fx_ring(ship, Vector2.ZERO, Vector2.ZERO, cols[2 % cols.size()], 3, 18.0, 66.0, 0.95, 4.4 * spin_dir, 0.16, 1.4)
	_fx_burst(ship, Vector2.ZERO, Vector2.ZERO, clampi(14 + strength * 2, 14, 44), 70.0, 230.0, cols, 0.75, 1.6)
	var dir := _fx_threat_dir(ship, from_point)
	for k in range(mini(kills, 12)):
		var spot := Vector2.from_angle(_fx_pick_angle(dir, 0.6)) * randf_range(34.0, 60.0)
		var c: Color = cols[k % cols.size()]
		_fx_burst(ship, Vector2.ZERO, spot, 7, 40.0, 140.0, [Color.WHITE, c], 0.5, 1.3, Vector2.ZERO, PI, 0.1 + 0.04 * k)
		_fx_ring(ship, Vector2.ZERO, spot, c, 8, 2.0, 12.0, 0.4, 0.0, 0.1 + 0.04 * k, 1.2)
	if decoy_mount != "":
		_fx_decoy(ship, decoy_mount, cols)


# Decoy: a bright comet streaks off from the mount that launched it and flares where it settles.
func _fx_decoy(ship: Dictionary, mount: String, cols: Array) -> void:
	var facing := float(ship.get("facing", 0.0))
	var a := facing
	if mount.begins_with("port"):
		a = facing - PI / 2.0
	elif mount.begins_with("starboard"):
		a = facing + PI / 2.0
	elif mount.begins_with("aft"):
		a = facing + PI
	var dir := Vector2.from_angle(a)
	var start := dir * 10.0
	for i in range(16):
		var speed := lerpf(40.0, 320.0, float(i) / 15.0)
		var jitter := dir.rotated(PI / 2.0) * randf_range(-12.0, 12.0)
		_fx_spark(ship, Vector2.ZERO, start, dir * speed + jitter, Color.WHITE if i > 12 else cols[i % cols.size()], 0.8, 1.8 if i > 12 else 1.2)
	_fx_ring(ship, Vector2.ZERO, dir * 80.0, Color.WHITE, 12, 3.0, 22.0, 0.45, 0.0, 0.38, 1.6)
	_fx_burst(ship, Vector2.ZERO, dir * 80.0, 10, 30.0, 120.0, cols, 0.5, 1.2, Vector2.ZERO, PI, 0.38)


# Point defense: gold tracers stream toward the threat; each kill is a white-gold burst out there.
func _fx_pd_show(ship: Dictionary, boxes: int, kills: int, from_point) -> void:
	if not _fx_visible_ship(ship):
		return
	if tactical_audio != null:
		tactical_audio.play("pd_chatter", Vector2(ship["pos"]), clampf(0.8 + float(boxes) * 0.03, 0.8, 1.2))
	var dir := _fx_threat_dir(ship, from_point)
	for i in range(mini(boxes, 18)):
		var a := _fx_pick_angle(dir, 0.5)
		_fx_spark(ship, Vector2.ZERO, Vector2.from_angle(a) * 12.0, Vector2.from_angle(a) * randf_range(520.0, 700.0),
			FX_PD_NEON[i % FX_PD_NEON.size()], 0.28, 1.4, 0.02 * float(i % 6))
	for k in range(mini(kills, 12)):
		var spot := Vector2.from_angle(_fx_pick_angle(dir, 0.45)) * randf_range(45.0, 85.0)
		_fx_burst(ship, Vector2.ZERO, spot, 9, 50.0, 170.0, FX_PD_NEON, 0.55, 1.5, Vector2.ZERO, PI, 0.1 + 0.03 * k)
		_fx_ring(ship, Vector2.ZERO, spot, FX_PD_NEON[0], 6, 2.0, 14.0, 0.4, 3.0, 0.1 + 0.03 * k, 1.2)


# Countermissiles meeting a salvo: an ice-blue starburst where they meet, bigger with more kills.
# A miss (or an array that lost lock) only fizzles.
func _fx_cm_burst(salvo: Dictionary, kills: int, lock: float) -> void:
	if _is_hostile_salvo(salvo) and not _detected(salvo):
		return
	if tactical_audio != null and kills > 0:
		tactical_audio.play("cm_intercept", Vector2(salvo["pos"]), clampf(0.8 + float(kills) * 0.05, 0.8, 1.25))
	var at := Vector2(salvo["pos"])
	if kills <= 0:
		_fx_burst({}, at, Vector2.ZERO, 6, 20.0, 80.0, [Color(0.6, 0.65, 0.75)], 0.4, 1.0)
		return
	_fx_burst({}, at, Vector2.ZERO, clampi(6 + kills * 4, 6, 40), 60.0, 260.0, FX_CM_NEON, 0.7, 1.6)
	_fx_ring({}, at, Vector2.ZERO, FX_CM_NEON[0], 12, 4.0, minf(30.0 + kills * 3.0, 60.0), 0.6, 1.5, 0.0, 1.6)
	_fx_ring({}, at, Vector2.ZERO, FX_CM_NEON[2], 5, 2.0, minf(18.0 + kills * 2.0, 40.0), 0.5, -4.0, 0.06, 1.2)
	if lock < 1.0:
		_fx_burst({}, at, Vector2.ZERO, 5, 15.0, 60.0, [Color(0.6, 0.65, 0.75)], 0.4, 1.0)


# Real time, like the other effects: the show plays out even while the battle is paused.
func _fx_step(delta: float) -> void:
	if fx_sparks.is_empty() and fx_rings.is_empty():
		return
	var damp := exp(-FX_DRAG * delta)
	var sw := 0
	for i in range(fx_sparks.size()):
		var p: Dictionary = fx_sparks[i]
		var age := float(p["age"]) + delta
		p["age"] = age
		if age >= 0.0:
			var vel := Vector2(p["vel"])
			p["off"] = Vector2(p["off"]) + vel * delta
			p["vel"] = vel * damp
		if age < float(p["life"]):
			if sw != i:
				fx_sparks[sw] = p
			sw += 1
	if sw < fx_sparks.size():
		fx_sparks.resize(sw)
	var rw := 0
	for i in range(fx_rings.size()):
		var r: Dictionary = fx_rings[i]
		var age := float(r["age"]) + delta
		r["age"] = age
		if age < float(r["life"]):
			if rw != i:
				fx_rings[rw] = r
			rw += 1
	if rw < fx_rings.size():
		fx_rings.resize(rw)
	queue_redraw()


func _fx_centre(item: Dictionary, mid_world: Vector2, mid_screen: Vector2, px: float) -> Vector2:
	var ship: Dictionary = item["ship"]
	var world: Vector2 = Vector2(ship["pos"]) if not ship.is_empty() else Vector2(item["anchor"])
	return mid_screen + (world - mid_world) * px


# Build 103: batch ALL light-show rings and sparks into just 4 draw_multiline_colors() calls
# (replaces up to 1,500+ individual draw_line/draw_arc/draw_polyline calls per frame during close-in brawls).
func _draw_light_show(mid_world: Vector2, mid_screen: Vector2, px: float) -> void:
	if fx_sparks.is_empty() and fx_rings.is_empty():
		return
	var grow := clampf(px / 28.0, 1.0, 2.2)
	var max_ring_r := minf(size.x, size.y) * 0.35
	var view := Rect2(Vector2.ZERO, size).grow(120.0)
	if not fx_rings.is_empty():
		var ring_pts := PackedVector2Array()
		var ring_glow_cols := PackedColorArray()
		var ring_core_cols := PackedColorArray()
		for r in fx_rings:
			var age := float(r["age"])
			if age < 0.0:
				continue
			var t := clampf(age / float(r["life"]), 0.0, 1.0)
			var c: Vector2 = _fx_centre(r, mid_world, mid_screen, px) + Vector2(r["off"]) * grow
			if not view.has_point(c):
				continue
			var radius := minf(max_ring_r, lerpf(float(r["r0"]), float(r["r1"]), 1.0 - pow(1.0 - t, 2.0)) * grow)
			var col: Color = r["col"]
			var alpha := 1.0 - t
			var segs := 20 if int(r["sides"]) >= 10 else int(r["sides"])
			var rot := 0.0 if int(r["sides"]) >= 10 else float(r["rot0"]) + float(r["spin"]) * age
			var glow_c := Color(col, 0.22 * alpha)
			var core_c := Color(col.lightened(0.32), 0.92 * alpha)
			var unit_pts := VectorVfxType.unit_circle(segs)
			if absf(rot) < 0.0001:
				var prev := c + unit_pts[0] * radius
				for i in range(1, segs + 1):
					var nxt := c + unit_pts[i] * radius
					ring_pts.append(prev)
					ring_pts.append(nxt)
					ring_glow_cols.append(glow_c)
					ring_core_cols.append(core_c)
					prev = nxt
			else:
				var cr := cos(rot) * radius
				var sr := sin(rot) * radius
				var u0: Vector2 = unit_pts[0]
				var prev := Vector2(c.x + u0.x * cr - u0.y * sr, c.y + u0.x * sr + u0.y * cr)
				for i in range(1, segs + 1):
					var ui: Vector2 = unit_pts[i]
					var nxt := Vector2(c.x + ui.x * cr - ui.y * sr, c.y + ui.x * sr + ui.y * cr)
					ring_pts.append(prev)
					ring_pts.append(nxt)
					ring_glow_cols.append(glow_c)
					ring_core_cols.append(core_c)
					prev = nxt
		if not ring_pts.is_empty():
			draw_multiline_colors(ring_pts, ring_glow_cols, 5.5)
			draw_multiline_colors(ring_pts, ring_core_cols, 1.5)
	if not fx_sparks.is_empty():
		var spark_pts := PackedVector2Array()
		var spark_glow_cols := PackedColorArray()
		var spark_core_cols := PackedColorArray()
		for p in fx_sparks:
			var age := float(p["age"])
			if age < 0.0:
				continue
			var c: Vector2 = _fx_centre(p, mid_world, mid_screen, px) + Vector2(p["off"]) * grow
			if not view.has_point(c):
				continue
			var alpha := 1.0 - clampf(age / float(p["life"]), 0.0, 1.0)
			var vel: Vector2 = Vector2(p["vel"]) * grow
			var vlen_sq := vel.length_squared()
			var tail: Vector2 = c - (vel * 0.035 if vlen_sq > 2025.0 else (vel.normalized() * 1.5 if vlen_sq > 0.001 else Vector2(1.5, 0.0)))
			var col: Color = p["col"]
			spark_pts.append(c)
			spark_pts.append(tail)
			spark_glow_cols.append(Color(col, 0.24 * alpha))
			spark_core_cols.append(Color(col.lightened(0.35), alpha))
		if not spark_pts.is_empty():
			draw_multiline_colors(spark_pts, spark_glow_cols, 4.5)
			draw_multiline_colors(spark_pts, spark_core_cols, 1.4)
