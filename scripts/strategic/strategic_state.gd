# Build 108/109 (Slices 1-2): Pure 4X Strategic Campaign Simulation & Galaxy State.
# No scene dependencies — fully testable headlessly and cleanly persisted to JSON.
class_name StrategicState
extends RefCounted

const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const BuShipsType = preload("res://scripts/strategic/buships_system.gd")
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const BuResType = preload("res://scripts/strategic/bures_system.gd")
const BudgetLedgerType = preload("res://scripts/strategic/budget_ledger.gd")
const FleetSyncType = preload("res://scripts/strategic/fleet_sync.gd")
const ShipDesignerType = preload("res://scripts/strategic/ship_designer.gd")
const CivilianTrafficType = preload("res://scripts/strategic/civilian_traffic.gd")
const LogisticsConvoysType = preload("res://scripts/strategic/logistics_convoys.gd")
const FrontierOpsType = preload("res://scripts/strategic/frontier_ops.gd")
const DiplomacySystemType = preload("res://scripts/strategic/diplomacy_system.gd")
const PoliticsSystemType = preload("res://scripts/strategic/politics_system.gd")
const OniSystemType = preload("res://scripts/strategic/oni_system.gd")
const ConquestSystemType = preload("res://scripts/strategic/conquest_system.gd")
const MinorPolitiesType = preload("res://scripts/strategic/minor_polities.gd")
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")
const SensorNetSystemType = preload("res://scripts/strategic/sensor_net_system.gd")
const FogOfWarType = preload("res://scripts/strategic/fog_of_war.gd")
const InSystemMovementType = preload("res://scripts/strategic/in_system_movement.gd")
const EmpireIdentityType = preload("res://scripts/strategic/empire_identity.gd")
const TradeLanesType = preload("res://scripts/strategic/trade_lanes.gd")
const ConvoyWarfareType = preload("res://scripts/strategic/convoy_warfare.gd")
const PirateOpsType = preload("res://scripts/strategic/pirate_ops.gd")
const HighCommandType = preload("res://scripts/strategic/high_command.gd")
const DomesticFactionsType = preload("res://scripts/strategic/domestic_factions.gd")
const SolarianCrisisType = preload("res://scripts/strategic/solarian_crisis.gd")
const SpotlightChronicleType = preload("res://scripts/strategic/spotlight_chronicle.gd")
const FlashpointOpsType = preload("res://scripts/strategic/flashpoint_ops.gd")
const GalacticEventsType = preload("res://scripts/strategic/galactic_events.gd")
const BattleCarryoverType = preload("res://scripts/strategic/battle_carryover.gd")
const PatrolOpsType = preload("res://scripts/strategic/patrol_ops.gd")
const SystemOrreryDataType = preload("res://scripts/strategic/system_orrery_data.gd")
const EmpireAiType = preload("res://scripts/strategic/empire_ai.gd")
const CommandCycleType = preload("res://scripts/strategic/command_cycle.gd")
const CampaignBookmarksType = preload("res://scripts/strategic/campaign_bookmarks.gd")
const AutonomousDetachmentsType = preload("res://scripts/strategic/autonomous_detachments.gd")
const MonopoleSystemType = preload("res://scripts/strategic/monopole_system.gd")
const GunboatDiplomacyType = preload("res://scripts/strategic/gunboat_diplomacy.gd")
const OfficerMoraleType = preload("res://scripts/strategic/officer_morale.gd")

const SAVE_PATH := "user://strategic_campaign.json"
const PREBATTLE_SAVE_PATH := "user://strategic_campaign_prebattle.json"
const AUTOSAVE_PATHS: Array[String] = [
	"user://strategic_autosave_1.json",
	"user://strategic_autosave_2.json",
	"user://strategic_autosave_3.json",
]
const MANUAL_SLOT_PATHS: Array[String] = [
	"user://strategic_slot_1.json",
	"user://strategic_slot_2.json",
	"user://strategic_slot_3.json",
]
const START_YEAR := 1905
const DAYS_PER_MONTH := 30
const DAYS_PER_YEAR := 360
const WORMHOLE_TRANSIT_DAYS := 0.50
const HYPER_UNITS_PER_DAY := 24.0

const PLAYABLE_FACTIONS := ["manticore", "haven", "andermani", "silesia"]

const FACTION_DEFS := {
	"manticore": {
		"name": "Star Kingdom of Manticore",
		"short": "RMN",
		"prefix": "HMS",
		"color": Color(0.28, 0.86, 1.0),
		"pros": "Coalition Diplomat (-25% envoy time/polity cost, +16% trade pacts, +10 Cabinet)  ·  Junction Trade (+35%)  ·  Elite Academy",
		"cons": "Small starting fleet  ·  +8% hull cost  ·  +35% Parliamentary casualty scrutiny",
		"annual_budget": 1800,
		"start_treasury": 900,
		"start_missiles": 2400,
		"start_spares": 420,
		"start_approval": 72.0,
		"trade_mult": 1.35,
		"yard_mult": 1.0,
		"upkeep_mult": 1.05,
		"crew_bonus": 1.15,
		"ship_pool": ["medusa_sdp", "minotaur_clac", "roland_ddp", "reliant", "star_knight", "prince_consort", "crusader", "apollo", "courageous", "falcon", "pathfinder", "daedalus", "wayfarer_q", "shrike_lac", "ferret_lac", "katana_lac", "basic_lac"],
	},
	"haven": {
		"name": "People's Republic of Haven",
		"short": "PN",
		"prefix": "PNS",
		"color": Color(1.0, 0.34, 0.30),
		"pros": "Industrial Mass (+35% yard speed, -12% hull cost)  ·  StatSec ONI (-22% cost, +8% odds)  ·  Conquest Spoils & Debt Relief",
		"cons": "Strained economy (-15% trade)  ·  High fleet upkeep  ·  Restless domestic politics",
		"annual_budget": 3850,
		"start_treasury": 750,
		"start_missiles": 3200,
		"start_spares": 520,
		"start_approval": 58.0,
		"trade_mult": 0.85,
		"yard_mult": 1.35,
		"upkeep_mult": 1.15,
		"crew_bonus": 0.95,
		"ship_pool": ["medusa_sdp", "minotaur_clac", "roland_ddp", "astra", "mars_b", "sword", "conqueror", "brilliance", "bastogne", "pathfinder", "vauban_minelayer", "wayfarer_q", "shrike_lac", "ferret_lac", "katana_lac", "basic_lac"],
	},
	"andermani": {
		"name": "Andermani Empire",
		"short": "IAN",
		"prefix": "SMS",
		"color": Color(0.96, 0.74, 0.26),
		"pros": "Staff Logistics (-25% depot cost/upkeep, +1 supply reach, -35% wear)  ·  Realpolitik Ultimatums  ·  Officer Growth (+1 XP)",
		"cons": "No native Wormhole Junction  ·  +15% minor-polity wooing cost  ·  Moderate capital tonnage",
		"annual_budget": 2350,
		"start_treasury": 850,
		"start_missiles": 2200,
		"start_spares": 440,
		"start_approval": 68.0,
		"trade_mult": 1.05,
		"yard_mult": 1.10,
		"upkeep_mult": 0.95,
		"crew_bonus": 1.05,
		"ship_pool": ["medusa_sdp", "minotaur_clac", "roland_ddp", "mendelssohn", "emden", "nachtschatten", "dolch", "pathfinder", "vulcan_tender", "wayfarer_q", "shrike_lac", "ferret_lac", "katana_lac", "basic_lac"],
	},
	"silesia": {
		"name": "Silesian Confederacy",
		"short": "SCN",
		"prefix": "SCS",
		"color": Color(0.38, 0.88, 0.54),
		"pros": "Free-Port Transit (+15% border econ)  ·  -30% Charters & Privateer Squadrons  ·  Foreign Tech Licensing (+45 RP)",
		"cons": "Heavy pirate infestation  ·  Decentralized government  ·  Lighter ship classes",
		"annual_budget": 1600,
		"start_treasury": 820,
		"start_missiles": 1900,
		"start_spares": 380,
		"start_approval": 54.0,
		"trade_mult": 1.20,
		"yard_mult": 0.95,
		"upkeep_mult": 0.85,
		"crew_bonus": 0.92,
		"ship_pool": ["medusa_sdp", "minotaur_clac", "roland_ddp", "silesia", "jarmon", "telmach", "wroclaw", "cheslav", "gryf", "pathfinder", "korsarz_minelayer", "wayfarer_q", "shrike_lac", "ferret_lac", "katana_lac", "basic_lac"],
	},
	"neutral": {
		"name": "Independent Star Polities",
		"short": "IND",
		"prefix": "INS",
		"color": Color(0.72, 0.76, 0.84),
		"pros": "Local system defense forces",
		"cons": "Single-system reach",
		"annual_budget": 400,
		"start_treasury": 300,
		"start_missiles": 600,
		"start_spares": 150,
		"start_approval": 70.0,
		"trade_mult": 1.0,
		"yard_mult": 0.8,
		"upkeep_mult": 1.0,
		"crew_bonus": 1.0,
		"ship_pool": ["courageous", "falcon", "liberator"],
	},
	"pirates": {
		"name": "Silesian Corsairs",
		"short": "PIR",
		"prefix": "CRS",
		"color": Color(0.95, 0.42, 0.85),
		"pros": "Hidden frontier bases & hit-and-run raiders",
		"cons": "No formal shipyards",
		"annual_budget": 0,
		"start_treasury": 0,
		"start_missiles": 1200,
		"start_spares": 200,
		"start_approval": 50.0,
		"trade_mult": 1.0,
		"yard_mult": 0.5,
		"upkeep_mult": 0.5,
		"crew_bonus": 0.88,
		"ship_pool": ["liberator", "gryf", "cheslav", "bastogne"],
	},
	"solarian": {
		"name": "Solarian League Navy",
		"short": "SLN",
		"prefix": "SLNS",
		"color": Color(1.0, 0.72, 0.24),
		"pros": "Vast Battle Fleet wallers & OFS Frontier Fleet task forces",
		"cons": "Rigid Old Chicago bureaucracy & outdated pre-pod doctrine",
		"annual_budget": 0,
		"start_treasury": 0,
		"start_missiles": 3000,
		"start_spares": 500,
		"start_approval": 60.0,
		"trade_mult": 1.0,
		"yard_mult": 1.0,
		"upkeep_mult": 0.5,
		"crew_bonus": 0.96,
		"ship_pool": ["medusa_sdp", "conqueror", "prince_consort", "apollo", "courageous", "falcon"],
	},
}

const CLASS_POWER := {
	"basic_lac": 14.0, "shrike_lac": 24.0, "ferret_lac": 25.0, "katana_lac": 22.0,
	"falcon": 18.0, "bastogne": 19.0, "dolch": 19.0, "gryf": 17.0, "liberator": 20.0,
	"courageous": 28.0, "brilliance": 28.0, "nachtschatten": 29.0, "cheslav": 26.0, "wroclaw": 28.0,
	"apollo": 36.0, "crusader": 42.0, "prince_consort": 44.0, "conqueror": 40.0, "telmach": 38.0, "emden": 42.0,
	"star_knight": 62.0, "sword": 58.0, "jarmon": 55.0,
	"reliant": 88.0, "mars_b": 84.0, "mendelssohn": 86.0, "silesia": 80.0,
	"astra": 130.0, "minotaur_clac": 142.0, "medusa_sdp": 165.0, "roland_ddp": 46.0,
	"wayfarer_q": 28.0, "pathfinder": 15.0,
	"starhauler": 4.0, "pegasus": 4.0, "daedalus": 16.0, "vauban_minelayer": 16.0, "vulcan_tender": 16.0, "korsarz_minelayer": 15.0, "schronienie": 92.0,
}

const ROLE_FULL_LABELS := {
	"LAC": "Light Attack Craft (LAC)",
	"SC": "Manned Scout (SC)",
	"FG": "Frigate (FG)",
	"DD": "Destroyer (DD)",
	"DD(P)": "Pod Destroyer (DD(P))",
	"CL": "Light Cruiser (CL)",
	"CA": "Heavy Cruiser (CA)",
	"BC": "Battlecruiser (BC)",
	"BB": "Battleship (BB)",
	"DN": "Dreadnought (DN)",
	"SD": "Superdreadnought (SD)",
	"SD(P)": "Pod Superdreadnought (SD(P))",
	"CLAC": "LAC Carrier (CLAC)",
	"Q-Ship": "Armed Merchant Cruiser (Q-Ship)",
	"AR": "Fleet Tender (AR)",
	"ML": "Fleet Minelayer (ML)",
}

const CLASS_LABELS := {
	"basic_lac": "Patrol Light Attack Craft Sqn (LAC)", "shrike_lac": "Shrike Light Attack Craft Sqn (LAC)", "ferret_lac": "Ferret Recon LAC Sqn (LAC)", "katana_lac": "Katana Space Superiority LAC Sqn (LAC)",
	"pathfinder": "Pathfinder Manned Scout (SC)",
	"falcon": "Falcon Destroyer (DD)", "bastogne": "Bastogne Destroyer (DD)", "dolch": "Dolch Destroyer (DD)", "gryf": "Gryf Frigate (FG)", "liberator": "Liberator Armed Merchant Cruiser (Q-Ship)", "roland_ddp": "Roland Pod Destroyer (DD(P))",
	"courageous": "Courageous Light Cruiser (CL)", "brilliance": "Brilliance Light Cruiser (CL)", "nachtschatten": "Nachtschatten Light Cruiser (CL)", "cheslav": "Cheslav Destroyer (DD)", "wroclaw": "Wroclaw Light Cruiser (CL)",
	"apollo": "Apollo Legacy Light Cruiser (CL)", "crusader": "Crusader Heavy Cruiser (CA)", "prince_consort": "Prince Consort Heavy Cruiser (CA)", "conqueror": "Conqueror Heavy Light Cruiser (CL)", "telmach": "Telmach Heavy Cruiser (CA)", "emden": "Emden Heavy Cruiser (CA)",
	"star_knight": "Star Knight Battlecruiser (BC)", "sword": "Sword Battlecruiser (BC)", "jarmon": "Jarmon Battlecruiser (BC)",
	"reliant": "Reliant Battleship (BB)", "mars_b": "Mars-B Battleship (BB)", "mendelssohn": "Mendelssohn Battleship (BB)", "silesia": "Silesia Battleship (BB)",
	"astra": "Astra Superdreadnought (SD)", "minotaur_clac": "Minotaur LAC Carrier (CLAC)", "medusa_sdp": "Medusa Pod Superdreadnought (SD(P))",
	"wayfarer_q": "Wayfarer Armed Merchant Cruiser (Q-Ship)",
	"starhauler": "Starhauler Freighter", "pegasus": "Pegasus Transport", "daedalus": "Daedalus Fleet Tender (AR)", "vauban_minelayer": "Vauban Fleet Minelayer (ML)", "vulcan_tender": "Vulcan Fleet Tender (AR)", "korsarz_minelayer": "Korsarz Fleet Minelayer (ML)", "schronienie": "Schronienie Pirate Base",
}

const SHIP_NAMES := {
	"manticore": [
		"Fearless", "Nike", "Hexapuma", "Imperator", "Warlock", "Rigel", "Prince Adrian", "Wayfarer",
		"Artemis", "Quentin Saint-James", "Reprise", "Queen Adrienne", "Hercules", "War Maiden",
		"Manticore", "Troubadour", "Defiant", "Minotaur", "Ambuscade", "Madrigal", "Werewolf",
		"Unconquered", "Intransigent", "Broadsword", "Hawkwing", "Apollo", "Crusader", "Valkyrie",
		"Gryphon", "Reliant", "Intrepid", "Havoc", "Vigilant", "Pegasus", "Scheherazade",
		"Agamemnon", "King William", "Edward Saganami", "Sphinx", "Star Knight", "Majestic",
		"Medusa", "Invictus", "Gauntlet", "Trident", "Courageous", "Daedalus"
	],
	"haven": [
		"Saladin", "Tepes", "Vauban", "Schaumberg", "Napoleon", "Barnett", "Conquistador", "Achmed",
		"Count Tilly", "Katana", "Nuada", "Farnese", "Sword", "Alexander", "Sultan", "Theban Warrior",
		"Saracen", "Vindicator", "Breslau", "Guerriere", "Sovereign", "Racer", "Skylark", "Conquete",
		"Canonnade", "Hecate", "Majestic", "Hero", "Cyrus", "Count Maresuke Nogi", "Douglas MacArthur",
		"Victorieux", "Lancelot", "Peregrine", "Terror", "DuQuesne", "Robespierre", "Conqueror",
		"Mars", "Thunderer", "Bastogne", "Brilliance", "Danton", "Marat", "Vengeance", "Lorraine", "Austerlitz"
	],
	"andermani": [
		"Derfflinger", "Prinz Adalbert", "Scharnhorst", "Gneisenau", "Blucher", "Emden", "Mendelssohn",
		"Potsdam", "Valkyr", "Breslau", "Nachtschatten", "Dolch", "Bismarck", "Lutzow", "Kaiser Gustav",
		"Seydlitz", "Moltke", "Von der Tann", "Tirpitz", "Graf Spee", "Hindenburg", "Rabenstrange",
		"Konigsberg", "Nurnberg", "Dresden", "Leipzig", "Brandenburg", "Kormoran", "Vulcan"
	],
	"silesia": [
		"Silesia", "Jarmon", "Telmach", "Wroclaw", "Cheslav", "Gryf", "Sidemore", "Breslau", "Saks",
		"Krakow", "Vistula", "Gdansk", "Pomerania", "Korsarz", "Poznan", "Lublin", "Torun", "Opole",
		"Schronienie", "Glogow", "Legnica", "Bytom", "Kalisz", "Radom", "Bielsko"
	],
	"pirates": [
		"Black Star", "Reaver", "Red Jack", "Viper", "Corsair", "Shadowblade", "Iron Fang", "Banshee",
		"Scythe", "Riptide", "Warnecke's Bane", "Bloodhound", "Silesian Ghost", "Nightjar", "Cutlass",
		"Jackal", "Carrion Crow", "Freebooter", "Maelstrom", "Kestrel's Claw"
	],
	"neutral": [
		"Jason Alvarez", "Covington", "Terrible", "Benjamin", "Honor Harrington", "Raoul Courvosier",
		"Isaiah MacKenzie", "Ararat", "Glory", "Glorious", "Austin Grayson", "Edward Esterhaus",
		"Intrepid", "Erastus", "Saul", "Joseph", "Vengeance", "Krashnark", "Bacchante", "Huan-Ti",
		"Kutuzov", "Thunder of God", "Cyclone", "Joseph Buckley", "Belle Poule", "Jean Bart"
	],
	"solarian": [
		"Jean Bart", "Aegis", "Sovereign", "Indomitable", "Bellerophon", "Triumph", "Centurion", "Imperator",
		"Augustus", "Old Chicago", "Beowulf", "Maya", "Valkyrie", "Vigilant", "Invincible", "Colossus",
		"Leviathan", "Praetorian", "Dominion", "Valiant"
	],
}

const COMMAND_SPAN_BASE := 7
const COMMAND_SPAN_BURES_PCT_PER_EXCESS := 0.08
const COMMAND_SPAN_ADMIN_CR_BASE := 45.0
const COMMAND_SPAN_ADMIN_CR_HIGH := 65.0
const GALAXY_SYSTEMS_MIN := 24
const GALAXY_SYSTEMS_MAX := 80
const GALAXY_SYSTEMS_DEFAULT_RANDOM := 50
const SHAKEDOWN_TARGET_DAYS := 90.0
const ROE_ORDER := ["weapons_free", "defensive", "shadow", "inspect"]
const CAMPAIGN_SCALE_ORDER := ["quick", "standard", "grand"]
const DIFFICULTY_ORDER := ["ensign", "commodore", "admiral"]
const MAX_FORT_TIER := 3
const FORT_TIERS := {
	1: {"cr": 140.0, "spares": 35, "upkeep_cr": 20.0, "label": "Orbital Fort T1"},
	2: {"cr": 240.0, "spares": 60, "upkeep_cr": 45.0, "label": "Orbital Fort T2"},
	3: {"cr": 380.0, "spares": 95, "upkeep_cr": 80.0, "label": "Orbital Fort T3"},
}
const MINE_POSTURE_ORDER := ["none", "guarded", "mined"]
const MINE_POSTURES := {
	"none": {"label": "None", "fields": 0, "pods": 0, "upkeep_cr": 0.0, "setup_cr": 0.0, "setup_spares": 0},
	"guarded": {"label": "Guarded", "fields": 1, "pods": 6, "upkeep_cr": 25.0, "setup_cr": 50.0, "setup_spares": 15},
	"mined": {"label": "Mined", "fields": 2, "pods": 8, "upkeep_cr": 55.0, "setup_cr": 110.0, "setup_spares": 35},
}

const RANDOM_FRONTIER_NAMES := [
	"Beowulf", "Lynx", "Matapan", "Hennesy", "Cerberus", "Adler", "Gaston", "Hera",
	"Fordyce", "Chantilly", "Augusta", "Meyers", "Solon", "Tequila", "Zoraster", "Melchor",
	"Maslow", "Ranier", "Dolist", "Walther", "Agueda", "Schiller", "Corrigan", "Danak",
	"Brennan", "Horus", "Suarez", "Darius", "Seabring", "Blackbird", "Hyacinth", "Carson",
	"Nightingale", "MacGregor", "Spindle", "Monica", "Montana", "Rembrandt", "Nuncio", "Kornatia",
	"Tiberian", "Vermeer", "Meyerdahl", "New Tuscany", "Split", "Congo", "Mesa", "Pegasus",
	"Kennesaw", "Asgerd", "Tasmania", "Bessarabia", "Grendelsbane", "Altona", "Caledonia", "Hancock",
	"Silesia", "Sol", "Marsh", "Yeltsin Drift"
]

var galaxy_seed := 1905
var galaxy_mode := "canonical"
var galaxy_target_systems := 30
var campaign_scale: String = "standard"
var difficulty: String = "commodore"
var randomize_wormholes: bool = false
var start_bookmark: String = "1905_haven_war"
var start_year: int = START_YEAR
var player_faction := "manticore"
var day_float := 0.0
var captured_intel_reveal_until: Dictionary = {} # Build 412 (Packet 13): faction -> day_float until 60d fleet route reveal expires
var last_month_tick := 0
var last_year_tick := 0
var next_fleet_id := 1
var next_ship_uid := 1
var next_sync_op_id := 1
var next_design_id := 1
var next_convoy_id := 1
var next_civ_id := 1
var systems: Dictionary = {}       # sys_id -> Dictionary
var hyper_lanes: Array = []        # [{"a": sys_id, "b": sys_id, "wormhole": bool, "dist": float}]
var trade_lanes: Dictionary = {}   # Build 135: "a|b" -> staged trade lane metrics
var convoy_warfare: Dictionary = {}   # Build 287: Convoy warfare ledger, raider pressure & Q-Ship ambush stats
var pirate_ops: Dictionary = {}    # Build 136: ransoms, Black Market lots & pirate escalation
var high_command: Dictionary = {}  # Build 138: government-appointed First Space Lord per empire
var domestic_factions: Dictionary = {}  # Build 147: 4 domestic blocs, Admiralty Mandates & AI home-front cracks
var solarian_crisis: Dictionary = {}  # Build 307: Solarian League OFS escalation, Talbott Cluster & Grand Alliance
var empires: Dictionary = {}       # faction_id -> Dictionary
var fleets: Dictionary = {}        # fleet_id -> Dictionary
var diplomacy: Dictionary = {}     # "f1|f2" -> "peace" | "war" | "truce"
var relations: Dictionary = {}     # Build 113: "f1|f2" -> int (-100..+100)
var treaties: Dictionary = {}      # Build 113: "f1|f2" -> "peace"|"trade"|"nap"|"truce"|"war"
var truce_until_day: Dictionary = {} # Build 113: "f1|f2" -> float day
var threat_cooldowns: Dictionary = {} # Build 117: "proposer|target" -> float day
var grievances: Dictionary = {}    # Build 334: "f1|f2" -> {"score": float, "reasons": Array[Dictionary]}
var escalation_levels: Dictionary = {} # Build 334: "f1|f2" -> int (0..4)
var tariff_squeezes: Dictionary = {}   # Build 334: "f1|f2" -> bool
var bloc_motion_cooldowns: Dictionary = {} # Build 334: "faction|rival" -> float day
var next_inbox_id := 1
var diplomatic_inbox: Array = []   # Build 113: incoming AI diplomatic offers/demands
var pending_diplomacy: Array = []  # Build 114: outbound diplomatic envoys currently negotiating
var sensor_pacts: Dictionary = {}  # Build 129: "f1|f2" -> bool (mutual traffic/sensor sharing pact)
var intel_intercepts: Array = []   # Build 129: timed ONI Naval Traffic & Comms Intercepts
var oni: Dictionary = {}           # Build 113: ONI dossiers, staged ops & timed naval quests
var claimed_characters: Dictionary = {} # character_id -> faction_id (galaxy-wide unique Rare COs)
var custom_designs: Dictionary = {}     # design_id -> Dictionary (player-designed warship classes)
var civilian_ships: Array = []          # Build 112: Autonomous civilian traders & frontier prospectors
var convoys: Dictionary = {}            # Build 112: convoy_id -> Dictionary (physical military logistics convoys)
var claim_projects: Dictionary = {}     # Build 112: sys_id -> Dictionary (Claim Space Stations under construction)
var minor_polities: Dictionary = {}     # Build 119: sys_id -> Dictionary (Neutral Minor Polities / City-States)
var monopoles: Dictionary = {}          # Build 380: Gravitic Monopole frontier deposits & empire tallies
var gunboat_state: Dictionary = {}      # Build 380: Peacetime Gunboat Diplomacy skirmish state
var victory_state: Dictionary = {}      # Build 118: Campaign victory/defeat state & conquest tallies
var naval_history: Array = []           # Build 141: Chronological Campaign Naval History Ledger
var chronicle: Dictionary = {}          # Build 149: Admiralty Chronicle Slice B (Spotlight Cast, Nemeses, Inquiries)
var events_log: Array = []         # [{"day": int, "text": String, "kind": String}]
var pending_encounter: Dictionary = {}
var pending_system_alert: Dictionary = {} # Build 129: auto-pause alert on detected hostile arrival
var pending_border_alert: Dictionary = {} # Build 322: smart auto-slow callout on sensor contact / border crossing
var recent_wormhole_pulses: Array = []    # Build 322: transient 0.5d wormhole transit pulse rings
var pending_neutral_supply_prompt: Dictionary = {} # Build 137: player prompt for neutral-port markup supplies
var pending_breakthrough_pause: bool = false # Build 153: auto-pause on player BuRes breakthrough
var pending_stingers: Array[String] = [] # Build 405 (Packet 09): transient 4X orchestral stinger queue
var command_cycle: Dictionary = {} # Build 212: Phase 1 WEGO Command-Cycle state & batched briefing


func queue_stinger(kind: String) -> void:
	if kind == "":
		return
	if not pending_stingers.is_empty() and pending_stingers[pending_stingers.size() - 1] == kind:
		return
	if pending_stingers.size() >= 4:
		pending_stingers.pop_front()
	pending_stingers.append(kind)
var rng := RandomNumberGenerator.new()
var _adj_cache: Dictionary = {}
var _custom_power_cache: Dictionary = {}
var _sys_fleets_cache: Dictionary = {}
var _sys_fleets_frame: int = -1
var pow_roster: Array = []
var next_pow_id: int = 1


func invalidate_fleet_cache() -> void:
	_sys_fleets_frame = -1


static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


static func has_prebattle_checkpoint() -> bool:
	return FileAccess.file_exists(PREBATTLE_SAVE_PATH)


static func _summary_for_path(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = parsed
	var pf := str(d.get("player_faction", "manticore"))
	var fdef: Dictionary = FACTION_DEFS.get(pf, FACTION_DEFS["manticore"])
	var day_i := int(floor(float(d.get("day_float", 0.0))))
	var sy := int(d.get("start_year", START_YEAR))
	return {
		"faction_id": pf,
		"faction_name": str(fdef["name"]),
		"date": format_day(day_i, sy),
		"systems": (d.get("systems", {}) as Dictionary).size(),
		"fleets": (d.get("fleets", {}) as Dictionary).size(),
	}


static func save_summary() -> Dictionary:
	return _summary_for_path(SAVE_PATH)


static func prebattle_checkpoint_summary() -> Dictionary:
	return _summary_for_path(PREBATTLE_SAVE_PATH)


static func format_day(day_int: int, base_year: int = START_YEAR) -> String:
	var yr := base_year + int(day_int / DAYS_PER_YEAR)
	var rem := day_int % DAYS_PER_YEAR
	var mo := 1 + int(rem / DAYS_PER_MONTH)
	var da := 1 + (rem % DAYS_PER_MONTH)
	return "%d PD · M%02d D%02d" % [yr, mo, da]


static func diplo_key(f1: String, f2: String) -> String:
	return "%s|%s" % ([f1, f2] if f1 < f2 else [f2, f1])


static func faction_color(fid: String) -> Color:
	var fdef: Dictionary = FACTION_DEFS.get(fid, FACTION_DEFS["neutral"])
	return Color(fdef["color"])


static func role_full_label(role_code: String) -> String:
	return str(ROLE_FULL_LABELS.get(role_code, role_code))


static func class_label(cid: String) -> String:
	return str(CLASS_LABELS.get(cid, cid.capitalize()))


func class_label_for(cid: String) -> String:
	if custom_designs.has(cid):
		var cd: Dictionary = custom_designs[cid]
		var fdef: Dictionary = ShipDesignerType.HULL_FRAMES.get(str(cd.get("hull_frame", "cl")), {})
		return "%s %s" % [str(cd.get("name", cid)), role_full_label(str(fdef.get("role", "CL")))]
	return class_label(cid)


func rename_ship(faction_id: String, ship_uid: String, raw_name: String) -> Dictionary:
	var clean_name: String = raw_name.strip_edges()
	if clean_name.is_empty():
		return {"ok": false, "msg": "Ship name cannot be empty."}
	if clean_name.length() > 42:
		clean_name = clean_name.substr(0, 42).strip_edges()
	for fid in fleets.keys():
		var flt: Dictionary = fleets[fid]
		if str(flt.get("faction", "")) != faction_id:
			continue
		for sh in (flt.get("ships", []) as Array):
			var sd: Dictionary = sh
			if str(sd.get("uid", "")) == ship_uid:
				var old_name: String = str(sd.get("name", "Warship"))
				if old_name == clean_name:
					return {"ok": true, "msg": "Ship name unchanged."}
				sd["name"] = clean_name
				if faction_id == player_faction:
					add_log("BuShips REGISTRY: %s officially recommissioned as %s." % [old_name, clean_name], "info")
				return {"ok": true, "msg": "Renamed %s -> %s." % [old_name, clean_name]}
	return {"ok": false, "msg": "Warship not found in active fleets."}


func _is_design_in_use(design_id: String) -> bool:
	for fid in fleets.keys():
		var flt: Dictionary = fleets[fid]
		for sh in (flt.get("ships", []) as Array):
			if str((sh as Dictionary).get("class_id", "")) == design_id:
				return true
	for sid in systems.keys():
		var s: Dictionary = systems[sid]
		for bq in (s.get("build_queue", []) as Array):
			if str((bq as Dictionary).get("class_id", "")) == design_id:
				return true
		for rq in (s.get("refit_queue", []) as Array):
			var rjd: Dictionary = rq
			if str(rjd.get("target_class", "")) == design_id or str(rjd.get("from_class", "")) == design_id:
				return true
	return false


func register_custom_design(raw_design: Dictionary) -> Dictionary:
	var fid := str(raw_design.get("faction", player_faction))
	var emp: Dictionary = empires.get(fid, {})
	var ev := ShipDesignerType.evaluate_design(raw_design, emp)
	if not bool(ev["valid"]):
		return {"ok": false, "msg": str(ev["error"])}
	var clean: Dictionary = (ev["design"] as Dictionary).duplicate(true)
	var did := str(clean.get("id", ""))
	if did == "" or not did.begins_with("custom_") or (custom_designs.has(did) and _is_design_in_use(did)):
		did = "custom_%d" % next_design_id
		next_design_id += 1
		clean["id"] = did
	custom_designs[did] = clean
	_custom_power_cache.clear()
	if fid == player_faction:
		add_log("BuShips DESIGN APPROVED: %s (%s, %d kt, %d Cr, %dd build) added to shipyard catalog." % [
			class_label_for(did), str(ev["frame_label"]), roundi(float(ev["tons"]) / 1000.0), int(ev["cost_cr"]), roundi(float(ev["build_days"]))], "info")
	return {"ok": true, "design": clean, "id": did, "msg": "Saved %s to BuShips catalog!" % class_label_for(did)}


func date_string() -> String:
	return format_day(int(floor(day_float)), start_year)


func is_hostile(f1: String, f2: String) -> bool:
	if f1 == f2 or f1 == "" or f2 == "":
		return false
	if f1 == "pirates" or f2 == "pirates":
		return true
	if f1 == "solarian":
		return SolarianCrisisType.is_hostile_to_solarian(self, f2)
	if f2 == "solarian":
		return SolarianCrisisType.is_hostile_to_solarian(self, f1)
	return str(diplomacy.get(diplo_key(f1, f2), "peace")) == "war"


func is_hostile_in_system(f1: String, f2: String, sys_id: String) -> bool:
	if is_hostile(f1, f2):
		return true
	if f1 == "neutral" and PLAYABLE_FACTIONS.has(f2):
		return MinorPolitiesType.is_subjugation_hostile(self, f2, sys_id)
	if f2 == "neutral" and PLAYABLE_FACTIONS.has(f1):
		return MinorPolitiesType.is_subjugation_hostile(self, f1, sys_id)
	return false


func is_system_friendly_port(faction_id: String, sys_id: String) -> bool:
	if not systems.has(sys_id):
		return false
	var ow := str((systems[sys_id] as Dictionary).get("owner", ""))
	if ow == faction_id:
		return true
	if ow == "neutral" and MinorPolitiesType.is_allied(self, faction_id, sys_id):
		return true
	return false


# Build 414 (Packet 15): Current core economic base (sum of owned system econ) for dynamic annual budget scaling.
func current_core_gdp(faction_id: String) -> float:
	var gdp := 0.0
	for sid in systems.keys():
		var s: Dictionary = systems[sid] as Dictionary
		if str(s.get("owner", "")) == faction_id:
			gdp += float(s.get("econ", 0))
	return gdp


# Build 414 (Packet 15): Galaxy-scaled Command Span, expandable via BuRes Logistics (+1/lv) & Naval Depots T2/T3,
# plus real % upkeep drag (+4%/excess system) to curb late-game snowballing.
func command_span_info(faction_id: String) -> Dictionary:
	var owned := 0
	var depot_span_bonus := 0
	for sid in systems.keys():
		var s: Dictionary = systems[sid] as Dictionary
		if str(s.get("owner", "")) == faction_id:
			owned += 1
			var dlv: int = int(s.get("depot_level", 0))
			if dlv >= 2:
				depot_span_bonus += dlv - 1
	var log_span_bonus := 0
	if empires.has(faction_id):
		log_span_bonus = BuResType.field_level(empires[faction_id] as Dictionary, "logistics")
	var base_span := maxi(COMMAND_SPAN_BASE, roundi(float(systems.size()) * 0.24))
	var span := base_span + log_span_bonus + depot_span_bonus
	var excess := maxi(0, owned - span)
	var bures_mult := 1.0 + COMMAND_SPAN_BURES_PCT_PER_EXCESS * float(excess)
	var upkeep_drag_mult := 1.0 + 0.04 * float(excess)
	var admin_cr := 0.0
	if excess > 0:
		admin_cr = float(mini(excess, 8)) * COMMAND_SPAN_ADMIN_CR_BASE + float(maxi(0, excess - 8)) * COMMAND_SPAN_ADMIN_CR_HIGH
	return {
		"owned": owned,
		"span": span,
		"base_span": base_span,
		"logistics_bonus": log_span_bonus,
		"depot_bonus": depot_span_bonus,
		"excess": excess,
		"bures_cost_mult": bures_mult,
		"upkeep_drag_mult": upkeep_drag_mult,
		"admin_cr": admin_cr,
	}


func check_command_span_dispatch() -> void:
	if not empires.has(player_faction):
		return
	var emp: Dictionary = empires[player_faction]
	var info: Dictionary = command_span_info(player_faction)
	var excess := int(info.get("excess", 0))
	if excess > 0:
		if not bool(emp.get("command_span_alerted", false)):
			emp["command_span_alerted"] = true
			var r_pct := roundi((float(info.get("bures_cost_mult", 1.0)) - 1.0) * 100.0)
			add_log("ADMIRALTY COMMAND SPAN EXCEEDED: Your empire now governs %d/%d star systems (+%d over Command Span). Imperial Administration overhead (+%d Cr/yr) and BuRes R&D complexity (+%d%% breakthrough thresholds) are now active." % [
				int(info.get("owned", 0)), int(info.get("span", COMMAND_SPAN_BASE)), excess, roundi(float(info.get("admin_cr", 0.0))), r_pct
			], "alert")
	else:
		emp["command_span_alerted"] = false


func new_campaign(chosen_faction: String = "manticore", seed_val: int = 0, galaxy_opts: Dictionary = {}) -> void:
	player_faction = chosen_faction if FACTION_DEFS.has(chosen_faction) else "manticore"
	var raw_mode := str(galaxy_opts.get("mode", "canonical")).to_lower()
	galaxy_mode = "random" if raw_mode == "random" else "canonical"
	if galaxy_mode == "random":
		galaxy_target_systems = clampi(int(galaxy_opts.get("target_systems", GALAXY_SYSTEMS_DEFAULT_RANDOM)), GALAXY_SYSTEMS_MIN, GALAXY_SYSTEMS_MAX)
	else:
		galaxy_target_systems = 30
	var raw_scale: String = str(galaxy_opts.get("campaign_scale", "standard")).to_lower()
	campaign_scale = raw_scale if CAMPAIGN_SCALE_ORDER.has(raw_scale) else "standard"
	var raw_diff: String = str(galaxy_opts.get("difficulty", "commodore")).to_lower()
	difficulty = raw_diff if DIFFICULTY_ORDER.has(raw_diff) else "commodore"
	randomize_wormholes = bool(galaxy_opts.get("randomize_wormholes", false))
	start_bookmark = CampaignBookmarksType.sanitize_id(str(galaxy_opts.get("bookmark", CampaignBookmarksType.DEFAULT_BOOKMARK)))
	start_year = CampaignBookmarksType.start_year_for(start_bookmark)
	var opt_seed := int(galaxy_opts.get("seed", 0))
	var eff_seed := seed_val if seed_val > 0 else opt_seed
	galaxy_seed = eff_seed if eff_seed > 0 else int(Time.get_unix_time_from_system()) % 999999
	rng.seed = galaxy_seed
	day_float = 0.0
	last_month_tick = 0
	last_year_tick = 0
	next_fleet_id = 1
	next_ship_uid = 1
	next_sync_op_id = 1
	next_design_id = 1
	next_convoy_id = 1
	next_civ_id = 1
	next_inbox_id = 1
	next_pow_id = 1
	pow_roster.clear()
	systems.clear()
	hyper_lanes.clear()
	trade_lanes.clear()
	convoy_warfare.clear()
	pirate_ops.clear()
	high_command.clear()
	domestic_factions.clear()
	solarian_crisis.clear()
	_adj_cache.clear()
	_custom_power_cache.clear()
	empires.clear()
	fleets.clear()
	diplomacy.clear()
	relations.clear()
	treaties.clear()
	truce_until_day.clear()
	threat_cooldowns.clear()
	grievances.clear()
	escalation_levels.clear()
	tariff_squeezes.clear()
	bloc_motion_cooldowns.clear()
	diplomatic_inbox.clear()
	pending_diplomacy.clear()
	sensor_pacts.clear()
	intel_intercepts.clear()
	oni.clear()
	claimed_characters.clear()
	custom_designs.clear()
	civilian_ships.clear()
	convoys.clear()
	claim_projects.clear()
	minor_polities.clear()
	monopoles.clear()
	gunboat_state.clear()
	victory_state.clear()
	naval_history.clear()
	chronicle.clear()
	events_log.clear()
	pending_encounter.clear()
	pending_system_alert.clear()
	pending_border_alert.clear()
	recent_wormhole_pulses.clear()
	pending_neutral_supply_prompt.clear()
	pending_breakthrough_pause = false
	pending_stingers.clear()
	command_cycle = CommandCycleType.make_default()
	invalidate_fleet_cache()
	_init_empires()
	_generate_galaxy()
	_init_diplomacy()
	_spawn_starting_fleets()
	CampaignBookmarksType.apply_pre_slice2(self, start_bookmark)
	_init_slice2_systems()
	CampaignBookmarksType.apply_post_slice2(self, start_bookmark)
	var pf_name := str((FACTION_DEFS[player_faction] as Dictionary)["name"])
	var bm_title := str(CampaignBookmarksType.bookmark_def(start_bookmark).get("title", "1905 PD"))
	if galaxy_mode == "random":
		add_log("Command assumed over the %s [%s · %d-star Randomized Galaxy, Seed #%d]. Protect trade lanes, guard your shipyards, and chart the expanded frontier." % [pf_name, bm_title, systems.size(), galaxy_seed], "info")
	else:
		add_log("Command assumed over the %s [%s]. Protect trade lanes, guard your shipyards, and expand into the frontier." % [pf_name, bm_title], "info")


func _init_slice2_systems() -> void:
	BuLogType.init_systems(self)
	BuShipsType.init_shipyards(self)
	for fid in empires.keys():
		var f_str := str(fid)
		var emp: Dictionary = empires[f_str]
		emp["treasury"] = maxf(0.0, float(emp.get("treasury", 0.0)))
		emp["annual_budget"] = maxf(0.0, float(emp.get("annual_budget", 0.0)))
		emp["missiles"] = maxi(0, int(emp.get("missiles", 0)))
		BuLogType.ensure_missile_stocks(emp)
		emp["spares"] = maxi(0, int(emp.get("spares", 0)))
		emp["approval"] = clampf(float(emp.get("approval", 60.0)), 5.0, 100.0)
		if float(emp.get("starting_core_gdp", 0.0)) <= 0.0:
			emp["starting_core_gdp"] = maxf(1.0, current_core_gdp(f_str))
		BuResType.ensure_empire_bures(emp, f_str)
		BudgetLedgerType.ensure_empire_ledger(emp)
		if not emp.has("lac_pool") or typeof(emp["lac_pool"]) != TYPE_ARRAY:
			emp["lac_pool"] = []
	BuPersType.init_all_empires(self)
	for flt_id in fleets.keys():
		var flt: Dictionary = fleets[flt_id]
		var flt_fac := str(flt.get("faction", ""))
		for sh_i in (flt.get("ships", []) as Array):
			var sh_d: Dictionary = sh_i
			if bool(sh_d.get("mothballed", false)):
				sh_d["crew_pct"] = 0.0
			BuResType.ensure_ship_tech_levels(sh_d, empires.get(flt_fac, {}) as Dictionary)
			BuLogType.ensure_ship_ordnance(self, sh_d, flt_fac)
			BuShipsType.ensure_clac_wings(self, sh_d, flt_fac)
	BuShipsType.cleanup_orphaned_jobs(self)
	FrontierOpsType.init_frontier(self)
	TradeLanesType.init_lanes(self)
	ConvoyWarfareType.init_warfare(self)
	PirateOpsType.init_pirate_ops(self)
	HighCommandType.init_high_command(self)
	if civilian_ships.is_empty():
		CivilianTrafficType.init_traffic(self)
	DiplomacySystemType.init_diplomacy(self)
	PoliticsSystemType.init_all(self)
	DomesticFactionsType.init_all(self)
	SolarianCrisisType.init_crisis(self)
	SpotlightChronicleType.init_chronicle(self)
	OniSystemType.init_oni(self)
	MinorPolitiesType.init_polities(self)
	ConquestSystemType.init_conquest(self)
	SensorNetSystemType.init_system_nets(self)
	MonopoleSystemType.init_monopoles(self)
	FogOfWarType.sanitize_state(self)
	var init_orr_cache: Dictionary = {}
	for init_fid in fleets.keys():
		var init_flt: Dictionary = fleets[init_fid]
		if str(init_flt.get("transit_to", "")) == "":
			InSystemMovementType.ensure_fleet_pos(self, init_flt, init_orr_cache)


func _init_empires() -> void:
	for fid in FACTION_DEFS.keys():
		var fd: Dictionary = FACTION_DEFS[fid]
		empires[fid] = {
			"id": fid,
			"name": str(fd["name"]),
			"short": str(fd["short"]),
			"treasury": float(fd["start_treasury"]),
			"annual_budget": float(fd["annual_budget"]),
			"missiles": int(fd["start_missiles"]),
			"spares": int(fd["start_spares"]),
			"approval": float(fd["start_approval"]),
			"debt_cr": 0.0,
			"debt_months": 0,
			"name_cursor": 0,
		}


func _init_diplomacy() -> void:
	# Build 157: All major empires start at peace (Manticore & Haven begin in a tense cold war;
	# Haven decides organically whether to declare war). Pirates remain hostile to all.
	for i in range(PLAYABLE_FACTIONS.size()):
		for j in range(i + 1, PLAYABLE_FACTIONS.size()):
			diplomacy[diplo_key(PLAYABLE_FACTIONS[i], PLAYABLE_FACTIONS[j])] = "peace"


func _generate_galaxy() -> void:
	if galaxy_mode == "random":
		_generate_random_galaxy(galaxy_target_systems)
		return
	# 30 curated Honorverse + generated neutral/frontier star systems with slight procedural jitter.
	var blueprint := [
		# Manticore (4 systems, NW cluster, 1 primary shipyard + Wormhole Junction)
		{"id": "manticore", "name": "Manticore", "owner": "manticore", "pos": Vector2(-320, -145), "shipyard": true, "yard_name": "HMSS Hephaestus", "wormhole_hub": true, "econ": 140, "msl_prod": 220, "spares_prod": 48, "terrain": "station"},
		{"id": "sphinx", "name": "Sphinx-Gryphon", "owner": "manticore", "pos": Vector2(-435, -210), "shipyard": false, "econ": 75, "msl_prod": 110, "spares_prod": 28, "terrain": "open"},
		{"id": "basilisk", "name": "Basilisk", "owner": "manticore", "pos": Vector2(-175, -235), "shipyard": false, "econ": 55, "msl_prod": 60, "spares_prod": 18, "terrain": "station"},
		{"id": "san_martin", "name": "Trevor's Gate", "owner": "manticore", "pos": Vector2(-215, -55), "shipyard": false, "econ": 65, "msl_prod": 75, "spares_prod": 20, "terrain": "open"},
		# Haven (5 systems, SW cluster, 2 major shipyards)
		{"id": "haven", "name": "Haven", "owner": "haven", "pos": Vector2(-345, 190), "shipyard": true, "yard_name": "Nouveau Paris Yards", "econ": 130, "msl_prod": 280, "spares_prod": 62, "terrain": "station"},
		{"id": "bolthole", "name": "Bolthole", "owner": "haven", "pos": Vector2(-470, 240), "shipyard": true, "yard_name": "Bolthole Deep Yards", "econ": 60, "msl_prod": 240, "spares_prod": 55, "terrain": "nebula"},
		{"id": "barnett", "name": "Barnett", "owner": "haven", "pos": Vector2(-220, 235), "shipyard": false, "econ": 70, "msl_prod": 110, "spares_prod": 26, "terrain": "open"},
		{"id": "lovat", "name": "Lovat", "owner": "haven", "pos": Vector2(-240, 110), "shipyard": false, "econ": 65, "msl_prod": 95, "spares_prod": 22, "terrain": "asteroid"},
		{"id": "seaford", "name": "Seaford Nine", "owner": "haven", "pos": Vector2(-415, 70), "shipyard": false, "econ": 58, "msl_prod": 85, "spares_prod": 20, "terrain": "open"},
		# Andermani Empire (4 systems, NE cluster, 2 shipyards)
		{"id": "new_berlin", "name": "New Berlin", "owner": "andermani", "pos": Vector2(315, -185), "shipyard": true, "yard_name": "Kaiserswerft Yards", "econ": 125, "msl_prod": 230, "spares_prod": 52, "terrain": "station"},
		{"id": "potsdam", "name": "Potsdam", "owner": "andermani", "pos": Vector2(445, -225), "shipyard": true, "yard_name": "Potsdam Fleet Works", "econ": 80, "msl_prod": 160, "spares_prod": 38, "terrain": "open"},
		{"id": "gregor", "name": "Gregor", "owner": "andermani", "pos": Vector2(180, -225), "shipyard": false, "econ": 68, "msl_prod": 90, "spares_prod": 24, "terrain": "station"},
		{"id": "dresden", "name": "Dresden", "owner": "andermani", "pos": Vector2(365, -70), "shipyard": false, "econ": 72, "msl_prod": 105, "spares_prod": 26, "terrain": "asteroid"},
		# Silesian Confederacy (5 systems, SE cluster, 1 primary shipyard)
		{"id": "silesia", "name": "Silesia", "owner": "silesia", "pos": Vector2(325, 165), "shipyard": true, "yard_name": "Confederacy Orbital", "econ": 115, "msl_prod": 195, "spares_prod": 44, "terrain": "station"},
		{"id": "sidmore", "name": "Sidmore", "owner": "silesia", "pos": Vector2(185, 125), "shipyard": false, "econ": 64, "msl_prod": 85, "spares_prod": 22, "terrain": "station"},
		{"id": "breslau", "name": "Breslau", "owner": "silesia", "pos": Vector2(455, 110), "shipyard": false, "econ": 58, "msl_prod": 75, "spares_prod": 18, "terrain": "nebula"},
		{"id": "saks", "name": "Saks", "owner": "silesia", "pos": Vector2(215, 240), "shipyard": false, "econ": 52, "msl_prod": 65, "spares_prod": 18, "terrain": "asteroid"},
		{"id": "schronienie", "name": "Schronienie", "owner": "silesia", "pos": Vector2(440, 245), "shipyard": false, "econ": 62, "msl_prod": 80, "spares_prod": 22, "terrain": "station"},
		# 6 Independent Minor Polities (city-state equivalents)
		{"id": "grayson", "name": "Grayson", "owner": "neutral", "polity": "Protectorate of Grayson", "pos": Vector2(-85, -140), "shipyard": false, "econ": 85, "msl_prod": 120, "spares_prod": 30, "terrain": "station"},
		{"id": "erewhon", "name": "Erewhon", "owner": "neutral", "polity": "Republic of Erewhon", "pos": Vector2(-55, 185), "shipyard": false, "econ": 95, "msl_prod": 110, "spares_prod": 26, "terrain": "station"},
		{"id": "zanzibar", "name": "Zanzibar", "owner": "neutral", "polity": "Zanzibar League", "pos": Vector2(40, -195), "shipyard": false, "econ": 78, "msl_prod": 80, "spares_prod": 20, "terrain": "open"},
		{"id": "alizon", "name": "Alizon", "owner": "neutral", "polity": "Alizon System Union", "pos": Vector2(85, -70), "shipyard": false, "econ": 70, "msl_prod": 75, "spares_prod": 20, "terrain": "open"},
		{"id": "trevors_star", "name": "Trevor's Star", "owner": "neutral", "polity": "Free Havenite Remnant", "pos": Vector2(-75, 45), "shipyard": false, "econ": 92, "msl_prod": 100, "spares_prod": 25, "terrain": "station"},
		{"id": "torch", "name": "Torch", "owner": "neutral", "polity": "Kingdom of Torch", "pos": Vector2(105, 210), "shipyard": false, "econ": 66, "msl_prod": 70, "spares_prod": 18, "terrain": "nebula"},
		# 6 Unclaimed Frontier Systems (open for survey & claim stations; some harbor pirates!)
		{"id": "hancock", "name": "Hancock Station", "owner": "", "pos": Vector2(-115, -35), "shipyard": false, "econ": 42, "msl_prod": 40, "spares_prod": 15, "terrain": "asteroid", "pirate_den": false},
		{"id": "marsh", "name": "Marsh Drift", "owner": "", "pos": Vector2(-335, -20), "shipyard": false, "econ": 38, "msl_prod": 35, "spares_prod": 14, "terrain": "nebula", "pirate_den": true},
		{"id": "endicott", "name": "Endicott Belt", "owner": "", "pos": Vector2(20, 45), "shipyard": false, "econ": 48, "msl_prod": 45, "spares_prod": 18, "terrain": "asteroid", "pirate_den": false},
		{"id": "lynx", "name": "Lynx Terminus", "owner": "", "pos": Vector2(225, -45), "shipyard": false, "econ": 55, "msl_prod": 50, "spares_prod": 20, "terrain": "open", "pirate_den": false},
		{"id": "talbott", "name": "Talbott Fringe", "owner": "", "pos": Vector2(315, 35), "shipyard": false, "econ": 46, "msl_prod": 40, "spares_prod": 16, "terrain": "nebula", "pirate_den": true},
		{"id": "sigma_draconis", "name": "Sigma Reach", "owner": "", "pos": Vector2(55, 130), "shipyard": false, "econ": 40, "msl_prod": 35, "spares_prod": 14, "terrain": "asteroid", "pirate_den": false},
	]
	for bp in blueprint:
		var base_p: Vector2 = bp["pos"]
		var jx := rng.randf_range(-14.0, 14.0)
		var jy := rng.randf_range(-10.0, 10.0)
		var sid := str(bp["id"])
		systems[sid] = {
			"id": sid,
			"name": str(bp["name"]),
			"owner": str(bp["owner"]),
			"polity": str(bp.get("polity", "")),
			"pos": Vector2(roundf(base_p.x + jx), roundf(base_p.y + jy)),
			"shipyard": bool(bp.get("shipyard", false)),
			"yard_name": str(bp.get("yard_name", "")),
			"wormhole_hub": bool(bp.get("wormhole_hub", false)),
			"econ": int(bp["econ"]),
			"msl_prod": int(bp["msl_prod"]),
			"spares_prod": int(bp["spares_prod"]),
			"terrain": str(bp.get("terrain", "open")),
			"pirate_den": bool(bp.get("pirate_den", false)),
			"den_discovered": false,
			"station": bool(bp.get("shipyard", false)) or str(bp.get("terrain", "")) == "station",
		}
	# Connect natural hyper-lane graph
	var lane_pairs := [
		# Manticore core & borders
		["manticore", "sphinx"], ["manticore", "basilisk"], ["manticore", "san_martin"], ["manticore", "marsh"],
		["basilisk", "grayson"], ["san_martin", "hancock"], ["san_martin", "grayson"],
		# Haven core & borders
		["haven", "bolthole"], ["haven", "barnett"], ["haven", "lovat"], ["haven", "seaford"],
		["seaford", "marsh"], ["lovat", "trevors_star"], ["lovat", "hancock"], ["barnett", "erewhon"],
		# Center / neutral corridor
		["grayson", "zanzibar"], ["grayson", "hancock"], ["hancock", "trevors_star"], ["hancock", "endicott"],
		["trevors_star", "erewhon"], ["trevors_star", "endicott"], ["erewhon", "torch"], ["erewhon", "sigma_draconis"],
		["zanzibar", "alizon"], ["zanzibar", "gregor"], ["alizon", "endicott"], ["alizon", "lynx"],
		["endicott", "sigma_draconis"], ["endicott", "sidmore"], ["sigma_draconis", "torch"], ["sigma_draconis", "sidmore"],
		# Andermani core & borders
		["new_berlin", "potsdam"], ["new_berlin", "gregor"], ["new_berlin", "dresden"], ["gregor", "lynx"],
		["dresden", "lynx"], ["dresden", "talbott"],
		# Silesia core & borders
		["silesia", "sidmore"], ["silesia", "breslau"], ["silesia", "saks"], ["silesia", "schronienie"],
		["sidmore", "talbott"], ["sidmore", "saks"], ["breslau", "talbott"], ["breslau", "schronienie"],
		["saks", "torch"],
	]
	for pair in lane_pairs:
		_add_lane(str(pair[0]), str(pair[1]), false)
	# Manticore Wormhole Junction & secondary termini (or randomized hub when enabled)
	if randomize_wormholes:
		_generate_wormholes(30)
	else:
		var wh_pairs := [
			["manticore", "basilisk"],
			["manticore", "trevors_star"],
			["manticore", "lynx"],
			["silesia", "gregor"],
		]
		for wp in wh_pairs:
			_add_lane(str(wp[0]), str(wp[1]), true)
	_rebuild_adj_cache()


func _make_system_dict(bp: Dictionary, pos_v: Vector2) -> Dictionary:
	return {
		"id": str(bp["id"]),
		"name": str(bp["name"]),
		"owner": str(bp["owner"]),
		"polity": str(bp.get("polity", "")),
		"pos": Vector2(roundf(pos_v.x), roundf(pos_v.y)),
		"shipyard": bool(bp.get("shipyard", false)),
		"yard_name": str(bp.get("yard_name", "")),
		"wormhole_hub": bool(bp.get("wormhole_hub", false)),
		"econ": int(bp["econ"]),
		"msl_prod": int(bp["msl_prod"]),
		"spares_prod": int(bp["spares_prod"]),
		"terrain": str(bp.get("terrain", "open")),
		"pirate_den": bool(bp.get("pirate_den", false)),
		"den_discovered": false,
		"station": bool(bp.get("shipyard", false)) or str(bp.get("terrain", "")) == "station",
	}


func _pick_spaced_pos(placed: Array, half_x: float, half_y: float, min_dist: float, inner_bias: float = 1.0) -> Vector2:
	var best_p := Vector2.ZERO
	var best_min_d := -1.0
	var rx := half_x * inner_bias
	var ry := half_y * inner_bias
	for attempt in range(48):
		var cand := Vector2(rng.randf_range(-rx, rx), rng.randf_range(-ry, ry))
		var nearest := 99999.0
		for ep in placed:
			var d := cand.distance_to(Vector2(ep))
			if d < nearest:
				nearest = d
		if nearest >= min_dist:
			return cand
		if nearest > best_min_d:
			best_min_d = nearest
			best_p = cand
	return best_p


func _generate_random_galaxy(target_count: int) -> void:
	var n_target := clampi(target_count, GALAXY_SYSTEMS_MIN, GALAXY_SYSTEMS_MAX)
	var scale := sqrt(float(n_target) / 30.0)
	var half_x := roundf(475.0 * maxf(0.95, scale))
	var half_y := roundf(265.0 * maxf(0.95, scale))
	var compact := n_target < 30

	var quad_centers: Array = [
		Vector2(-half_x * 0.66, -half_y * 0.62),
		Vector2(-half_x * 0.66, half_y * 0.62),
		Vector2(half_x * 0.66, -half_y * 0.62),
		Vector2(half_x * 0.66, half_y * 0.62),
	]
	var empire_order: Array = ["manticore", "haven", "andermani", "silesia"]
	for i in range(empire_order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = empire_order[i]
		empire_order[i] = empire_order[j]
		empire_order[j] = tmp

	var empire_clusters := {
		"manticore": [
			{"id": "manticore", "name": "Manticore", "owner": "manticore", "off": Vector2(0, 0), "shipyard": true, "yard_name": "HMSS Hephaestus", "wormhole_hub": true, "econ": 140, "msl_prod": 220, "spares_prod": 48, "terrain": "station"},
			{"id": "sphinx", "name": "Sphinx-Gryphon", "owner": "manticore", "off": Vector2(-95, -55), "shipyard": false, "econ": 75, "msl_prod": 110, "spares_prod": 28, "terrain": "open"},
			{"id": "basilisk", "name": "Basilisk", "owner": "manticore", "off": Vector2(105, -62), "shipyard": false, "econ": 55, "msl_prod": 60, "spares_prod": 18, "terrain": "station"},
			{"id": "san_martin", "name": "Trevor's Gate", "owner": "manticore", "off": Vector2(88, 68), "shipyard": false, "econ": 65, "msl_prod": 75, "spares_prod": 20, "terrain": "open"},
		],
		"haven": [
			{"id": "haven", "name": "Haven", "owner": "haven", "off": Vector2(0, 0), "shipyard": true, "yard_name": "Nouveau Paris Yards", "econ": 130, "msl_prod": 280, "spares_prod": 62, "terrain": "station"},
			{"id": "bolthole", "name": "Bolthole", "owner": "haven", "off": Vector2(-102, 52), "shipyard": true, "yard_name": "Bolthole Deep Yards", "econ": 60, "msl_prod": 240, "spares_prod": 55, "terrain": "nebula"},
			{"id": "lovat", "name": "Lovat", "owner": "haven", "off": Vector2(96, -58), "shipyard": false, "econ": 65, "msl_prod": 95, "spares_prod": 22, "terrain": "asteroid"},
			{"id": "barnett", "name": "Barnett", "owner": "haven", "off": Vector2(104, 48), "shipyard": false, "econ": 70, "msl_prod": 110, "spares_prod": 26, "terrain": "open"},
			{"id": "seaford", "name": "Seaford Nine", "owner": "haven", "off": Vector2(-78, -76), "shipyard": false, "econ": 58, "msl_prod": 85, "spares_prod": 20, "terrain": "open"},
		],
		"andermani": [
			{"id": "new_berlin", "name": "New Berlin", "owner": "andermani", "off": Vector2(0, 0), "shipyard": true, "yard_name": "Kaiserswerft Yards", "econ": 125, "msl_prod": 230, "spares_prod": 52, "terrain": "station"},
			{"id": "potsdam", "name": "Potsdam", "owner": "andermani", "off": Vector2(104, -42), "shipyard": true, "yard_name": "Potsdam Fleet Works", "econ": 80, "msl_prod": 160, "spares_prod": 38, "terrain": "open"},
			{"id": "gregor", "name": "Gregor", "owner": "andermani", "off": Vector2(-102, -38), "shipyard": false, "econ": 68, "msl_prod": 90, "spares_prod": 24, "terrain": "station"},
			{"id": "dresden", "name": "Dresden", "owner": "andermani", "off": Vector2(56, 86), "shipyard": false, "econ": 72, "msl_prod": 105, "spares_prod": 26, "terrain": "asteroid"},
		],
		"silesia": [
			{"id": "silesia", "name": "Silesia", "owner": "silesia", "off": Vector2(0, 0), "shipyard": true, "yard_name": "Confederacy Orbital", "econ": 115, "msl_prod": 195, "spares_prod": 44, "terrain": "station"},
			{"id": "sidmore", "name": "Sidmore", "owner": "silesia", "off": Vector2(-106, -34), "shipyard": false, "econ": 64, "msl_prod": 85, "spares_prod": 22, "terrain": "station"},
			{"id": "saks", "name": "Saks", "owner": "silesia", "off": Vector2(-86, 68), "shipyard": false, "econ": 52, "msl_prod": 65, "spares_prod": 18, "terrain": "asteroid"},
			{"id": "breslau", "name": "Breslau", "owner": "silesia", "off": Vector2(104, -46), "shipyard": false, "econ": 58, "msl_prod": 75, "spares_prod": 18, "terrain": "nebula"},
			{"id": "schronienie", "name": "Schronienie", "owner": "silesia", "off": Vector2(96, 64), "shipyard": false, "econ": 62, "msl_prod": 80, "spares_prod": 22, "terrain": "station"},
		],
	}

	var placed_positions: Array = []
	var capital_positions: Array = []
	for qi in range(empire_order.size()):
		var fid := str(empire_order[qi])
		var center := Vector2(quad_centers[qi]) + Vector2(rng.randf_range(-28.0, 28.0), rng.randf_range(-20.0, 20.0))
		var stars: Array = empire_clusters[fid]
		var keep_n := 3 if compact else stars.size()
		var rot := rng.randf_range(0.0, TAU)
		for si in range(mini(keep_n, stars.size())):
			var bp: Dictionary = stars[si]
			var off: Vector2 = Vector2(bp["off"]).rotated(rot)
			var pos := center + off + Vector2(rng.randf_range(-14.0, 14.0), rng.randf_range(-12.0, 12.0))
			pos.x = clampf(pos.x, -half_x + 24.0, half_x - 24.0)
			pos.y = clampf(pos.y, -half_y + 24.0, half_y - 24.0)
			var sid := str(bp["id"])
			systems[sid] = _make_system_dict(bp, pos)
			placed_positions.append(pos)
			if si == 0:
				capital_positions.append(pos)

	# 6 Independent Minor Polities in mid-galaxy neutral pockets
	var polities := [
		{"id": "grayson", "name": "Grayson", "owner": "neutral", "polity": "Protectorate of Grayson", "shipyard": false, "econ": 85, "msl_prod": 120, "spares_prod": 30, "terrain": "station"},
		{"id": "erewhon", "name": "Erewhon", "owner": "neutral", "polity": "Republic of Erewhon", "shipyard": false, "econ": 95, "msl_prod": 110, "spares_prod": 26, "terrain": "station"},
		{"id": "zanzibar", "name": "Zanzibar", "owner": "neutral", "polity": "Zanzibar League", "shipyard": false, "econ": 78, "msl_prod": 80, "spares_prod": 20, "terrain": "open"},
		{"id": "alizon", "name": "Alizon", "owner": "neutral", "polity": "Alizon System Union", "shipyard": false, "econ": 70, "msl_prod": 75, "spares_prod": 20, "terrain": "open"},
		{"id": "trevors_star", "name": "Trevor's Star", "owner": "neutral", "polity": "Free Havenite Remnant", "shipyard": false, "econ": 92, "msl_prod": 100, "spares_prod": 25, "terrain": "station"},
		{"id": "torch", "name": "Torch", "owner": "neutral", "polity": "Kingdom of Torch", "shipyard": false, "econ": 66, "msl_prod": 70, "spares_prod": 18, "terrain": "nebula"},
	]
	var min_space := clampf(96.0 - float(n_target - 30) * 0.28, 72.0, 96.0)
	for pbp in polities:
		var ppos := _pick_spaced_pos(placed_positions, half_x, half_y, min_space, 0.72)
		systems[str(pbp["id"])] = _make_system_dict(pbp, ppos)
		placed_positions.append(ppos)

	# Expanded Frontier systems up to target_count
	var frontier_seed := [
		{"id": "hancock", "name": "Hancock Station", "terrain": "asteroid"},
		{"id": "marsh", "name": "Marsh Drift", "terrain": "nebula"},
		{"id": "endicott", "name": "Endicott Belt", "terrain": "asteroid"},
		{"id": "lynx", "name": "Lynx Terminus", "terrain": "open"},
		{"id": "talbott", "name": "Talbott Fringe", "terrain": "nebula"},
		{"id": "sigma_draconis", "name": "Sigma Reach", "terrain": "asteroid"},
	]
	var name_pool: Array = []
	for nm in RANDOM_FRONTIER_NAMES:
		name_pool.append(str(nm))
	for i in range(name_pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp_n = name_pool[i]
		name_pool[i] = name_pool[j]
		name_pool[j] = tmp_n

	var terrains := ["open", "asteroid", "nebula", "open", "asteroid", "station"]
	var frontier_ids: Array = []
	var needed := maxi(0, n_target - systems.size())
	var pool_idx := 0
	for fi in range(needed):
		var f_id := ""
		var f_name := ""
		var f_terr := str(terrains[rng.randi_range(0, terrains.size() - 1)])
		if fi < frontier_seed.size():
			var fs: Dictionary = frontier_seed[fi]
			f_id = str(fs["id"])
			f_name = str(fs["name"])
			f_terr = str(fs["terrain"])
		else:
			var base_n := str(name_pool[pool_idx % name_pool.size()])
			pool_idx += 1
			f_name = base_n
			f_id = "fr_%s" % base_n.to_lower().replace(" ", "_").replace("'", "")
			var dedup := 2
			while systems.has(f_id):
				f_id = "fr_%s_%d" % [base_n.to_lower().replace(" ", "_"), dedup]
				f_name = "%s %d" % [base_n, dedup]
				dedup += 1
		var fpos := _pick_spaced_pos(placed_positions, half_x, half_y, min_space * 0.90, 0.96)
		var fbp := {
			"id": f_id,
			"name": f_name,
			"owner": "",
			"shipyard": false,
			"econ": rng.randi_range(22, 46),
			"msl_prod": rng.randi_range(16, 36),
			"spares_prod": rng.randi_range(8, 18),
			"terrain": f_terr,
			"pirate_den": false,
		}
		systems[f_id] = _make_system_dict(fbp, fpos)
		placed_positions.append(fpos)
		frontier_ids.append(f_id)

	# Assign pirate dens across ~20% of frontier stars (prefer nebula/asteroid away from capitals)
	var target_dens := clampi(roundi(float(frontier_ids.size()) * 0.22), 2, 8)
	var den_cands: Array = []
	for fsid in frontier_ids:
		var fs_d: Dictionary = systems[fsid]
		var fp := Vector2(fs_d["pos"])
		var min_cap_d := 99999.0
		for cp in capital_positions:
			min_cap_d = minf(min_cap_d, fp.distance_to(Vector2(cp)))
		var terr_bonus := 40.0 if (str(fs_d["terrain"]) == "nebula" or str(fs_d["terrain"]) == "asteroid") else 0.0
		den_cands.append({"id": fsid, "score": min_cap_d + terr_bonus + rng.randf_range(-25.0, 25.0)})
	den_cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))
	for di in range(mini(target_dens, den_cands.size())):
		var dsid := str((den_cands[di] as Dictionary)["id"])
		(systems[dsid] as Dictionary)["pirate_den"] = true

	# Build guaranteed-connected hyper-lane graph: Prim's MST + short local cross-links
	var all_ids: Array = []
	for k in systems.keys():
		all_ids.append(str(k))
	var edge_set: Dictionary = {}
	var deg: Dictionary = {}
	for sid in all_ids:
		deg[sid] = 0
	if all_ids.size() >= 2:
		var in_tree: Dictionary = {all_ids[0]: true}
		var mst_sum := 0.0
		var mst_cnt := 0
		while in_tree.size() < all_ids.size():
			var best_a := ""
			var best_b := ""
			var best_d := 999999.0
			for a in in_tree.keys():
				var pa := Vector2((systems[a] as Dictionary)["pos"])
				for b in all_ids:
					if in_tree.has(b):
						continue
					var d := pa.distance_to(Vector2((systems[b] as Dictionary)["pos"]))
					if d < best_d:
						best_d = d
						best_a = str(a)
						best_b = str(b)
			if best_b == "":
				break
			in_tree[best_b] = true
			var ek := "%s|%s" % [best_a, best_b] if best_a < best_b else "%s|%s" % [best_b, best_a]
			edge_set[ek] = true
			deg[best_a] = int(deg[best_a]) + 1
			deg[best_b] = int(deg[best_b]) + 1
			_add_lane(best_a, best_b, false)
			mst_sum += best_d
			mst_cnt += 1
		var max_cross_d := (mst_sum / maxf(1.0, float(mst_cnt))) * 1.55
		for a in all_ids:
			if int(deg[a]) >= 4:
				continue
			var pa := Vector2((systems[a] as Dictionary)["pos"])
			var nbrs: Array = []
			for b in all_ids:
				if b == a:
					continue
				var ek := "%s|%s" % [a, b] if a < b else "%s|%s" % [b, a]
				if edge_set.has(ek):
					continue
				var d := pa.distance_to(Vector2((systems[b] as Dictionary)["pos"]))
				if d <= max_cross_d:
					nbrs.append({"id": b, "d": d})
			nbrs.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["d"]) < float(y["d"]))
			var added := 0
			for nb in nbrs:
				if added >= 2 or int(deg[a]) >= 4:
					break
				var b_id := str((nb as Dictionary)["id"])
				if int(deg[b_id]) >= 5:
					continue
				var ek := "%s|%s" % [a, b_id] if a < b_id else "%s|%s" % [b_id, a]
				edge_set[ek] = true
				deg[a] = int(deg[a]) + 1
				deg[b_id] = int(deg[b_id]) + 1
				_add_lane(a, b_id, false)
				added += 1

	_generate_wormholes(n_target)
	_rebuild_adj_cache()


func _generate_wormholes(n_target: int) -> void:
	var all_ids: Array = []
	for k in systems.keys():
		all_ids.append(str(k))
	all_ids.sort()
	if all_ids.size() < 2:
		return
	var existing_edges: Dictionary = {}
	for lane_v in hyper_lanes:
		if typeof(lane_v) != TYPE_DICTIONARY:
			continue
		var ld: Dictionary = lane_v as Dictionary
		var la: String = str(ld.get("a", ""))
		var lb: String = str(ld.get("b", ""))
		var lek: String = "%s|%s" % [la, lb] if la < lb else "%s|%s" % [lb, la]
		existing_edges[lek] = true
	var hub_id: String = "manticore"
	if randomize_wormholes:
		var hub_cands: Array = []
		for sid_v in all_ids:
			var sid: String = str(sid_v)
			var sd: Dictionary = systems[sid] as Dictionary
			sd["wormhole_hub"] = false
			if not bool(sd.get("pirate_den", false)):
				hub_cands.append(sid)
		if hub_cands.is_empty():
			hub_cands = all_ids.duplicate()
		hub_id = str(hub_cands[rng.randi_range(0, hub_cands.size() - 1)])
		(systems[hub_id] as Dictionary)["wormhole_hub"] = true
	var wh_used: Dictionary = {}
	if hub_id != "" and systems.has(hub_id):
		var hub_pos: Vector2 = Vector2((systems[hub_id] as Dictionary)["pos"])
		var wh_target: int = 3 if n_target < 40 else (4 if n_target < 64 else 5)
		var wh_cands: Array = []
		for sid_v2 in all_ids:
			var sid2: String = str(sid_v2)
			if sid2 == hub_id:
				continue
			var s_d: Dictionary = systems[sid2] as Dictionary
			var owner_s: String = str(s_d.get("owner", ""))
			if not randomize_wormholes and (owner_s == "haven" or owner_s == "andermani" or owner_s == "silesia"):
				continue
			var d: float = hub_pos.distance_to(Vector2(s_d["pos"]))
			if d < 180.0:
				continue
			var bonus: float = 65.0 if owner_s == "neutral" else (45.0 if owner_s == "" else 0.0)
			var ek_h: String = "%s|%s" % [hub_id, sid2] if hub_id < sid2 else "%s|%s" % [sid2, hub_id]
			if existing_edges.has(ek_h):
				bonus -= 120.0
			wh_cands.append({"id": sid2, "score": d + bonus + rng.randf_range(-40.0, 40.0)})
		wh_cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))
		var picked_wh: Array = []
		for wc in wh_cands:
			if picked_wh.size() >= wh_target:
				break
			var cid: String = str((wc as Dictionary)["id"])
			var cp: Vector2 = Vector2((systems[cid] as Dictionary)["pos"])
			var too_close: bool = false
			for prev_id in picked_wh:
				if cp.distance_to(Vector2((systems[str(prev_id)] as Dictionary)["pos"])) < 185.0:
					too_close = true
					break
			if too_close:
				continue
			picked_wh.append(cid)
			wh_used[cid] = true
			_add_lane(hub_id, cid, true)
			var ek_p: String = "%s|%s" % [hub_id, cid] if hub_id < cid else "%s|%s" % [cid, hub_id]
			existing_edges[ek_p] = true
	var sec_bridges: int = 1 if n_target < 50 else 2
	for _bi in range(sec_bridges):
		var best_pair: Array = []
		var best_bd: float = 0.0
		for _try in range(28):
			var a_id: String = str(all_ids[rng.randi_range(0, all_ids.size() - 1)])
			var b_id: String = str(all_ids[rng.randi_range(0, all_ids.size() - 1)])
			if a_id == b_id or a_id == hub_id or b_id == hub_id or wh_used.has(a_id) or wh_used.has(b_id):
				continue
			var ek_s: String = "%s|%s" % [a_id, b_id] if a_id < b_id else "%s|%s" % [b_id, a_id]
			if existing_edges.has(ek_s):
				continue
			var d2: float = Vector2((systems[a_id] as Dictionary)["pos"]).distance_to(Vector2((systems[b_id] as Dictionary)["pos"]))
			if d2 > best_bd and d2 >= 260.0:
				best_bd = d2
				best_pair = [a_id, b_id]
		if best_pair.size() == 2:
			var pa_id: String = str(best_pair[0])
			var pb_id: String = str(best_pair[1])
			wh_used[pa_id] = true
			wh_used[pb_id] = true
			_add_lane(pa_id, pb_id, true)
			var ek_s2: String = "%s|%s" % [pa_id, pb_id] if pa_id < pb_id else "%s|%s" % [pb_id, pa_id]
			existing_edges[ek_s2] = true


func _add_lane(a: String, b: String, is_wormhole: bool) -> void:
	if not systems.has(a) or not systems.has(b):
		return
	var pa := Vector2((systems[a] as Dictionary)["pos"])
	var pb := Vector2((systems[b] as Dictionary)["pos"])
	var dist := pa.distance_to(pb)
	hyper_lanes.append({"a": a, "b": b, "wormhole": is_wormhole, "dist": dist})
	_adj_cache.clear()


func _rebuild_adj_cache() -> void:
	_adj_cache.clear()
	for sid in systems.keys():
		_adj_cache[str(sid)] = []
	for lane in hyper_lanes:
		if typeof(lane) != TYPE_DICTIONARY:
			continue
		var ld: Dictionary = lane
		var a := str(ld.get("a", ""))
		var b := str(ld.get("b", ""))
		if not systems.has(a) or not systems.has(b):
			continue
		var wh := bool(ld.get("wormhole", false))
		var dist := float(ld.get("dist", 0.0))
		(_adj_cache[a] as Array).append({"to": b, "wormhole": wh, "dist": dist})
		(_adj_cache[b] as Array).append({"to": a, "wormhole": wh, "dist": dist})


func _resolve_spawn_sys(preferred: String, fallback_faction: String) -> String:
	if systems.has(preferred):
		return preferred
	for sid in systems.keys():
		if str((systems[sid] as Dictionary).get("owner", "")) == fallback_faction:
			return str(sid)
	return str(systems.keys()[0]) if not systems.is_empty() else ""


func _spawn_starting_fleets() -> void:
	# Every major empire begins with Home/Shipyard Guard + Border & Trade Patrol squadrons
	_create_fleet("manticore", "Home Fleet", _resolve_spawn_sys("manticore", "manticore"), "guard", ["reliant", "star_knight", "apollo", "falcon"])
	_create_fleet("manticore", "Basilisk Picket", _resolve_spawn_sys("basilisk", "manticore"), "patrol", ["courageous", "falcon", "falcon"])
	_create_fleet("manticore", "Trevor's Gate Patrol", _resolve_spawn_sys("san_martin", "manticore"), "patrol", ["prince_consort", "crusader", "apollo"])

	_create_fleet("haven", "Capital Defense Fleet", _resolve_spawn_sys("haven", "haven"), "guard", ["astra", "mars_b", "conqueror", "bastogne"])
	_create_fleet("haven", "Bolthole Yard Guard", _resolve_spawn_sys("bolthole", "haven"), "guard", ["mars_b", "sword", "brilliance", "bastogne"])
	_create_fleet("haven", "Lovat Strike Wing", _resolve_spawn_sys("lovat", "haven"), "patrol", ["sword", "conqueror", "brilliance", "bastogne"])
	_create_fleet("haven", "Seaford Frontier Patrol", _resolve_spawn_sys("seaford", "haven"), "patrol", ["conqueror", "brilliance", "bastogne"])

	_create_fleet("andermani", "Imperial Home Squadron", _resolve_spawn_sys("new_berlin", "andermani"), "guard", ["mendelssohn", "emden", "nachtschatten", "dolch"])
	_create_fleet("andermani", "Potsdam Yard Guard", _resolve_spawn_sys("potsdam", "andermani"), "guard", ["emden", "nachtschatten", "dolch"])
	_create_fleet("andermani", "Gregor Border Patrol", _resolve_spawn_sys("gregor", "andermani"), "patrol", ["emden", "nachtschatten", "dolch", "dolch"])

	_create_fleet("silesia", "Confederacy Guard", _resolve_spawn_sys("silesia", "silesia"), "guard", ["silesia", "jarmon", "telmach", "gryf"])
	_create_fleet("silesia", "Sidmore Trade Patrol", _resolve_spawn_sys("sidmore", "silesia"), "patrol", ["telmach", "wroclaw", "cheslav", "gryf"])
	_create_fleet("silesia", "Saks Anti-Piracy Wing", _resolve_spawn_sys("saks", "silesia"), "patrol", ["wroclaw", "cheslav", "gryf"])

	# Scarce Day-1 Pirate Raiders (Build 333): grow organically as galactic trade lanes mature!
	if galaxy_mode != "random":
		var p_alpha: Dictionary = _create_fleet("pirates", "Corsair Pack Alpha", "marsh", "raider", ["gryf", "cheslav"])
		p_alpha["ai_wait"] = 18.0
	else:
		var den_sids: Array = []
		var free_sids: Array = []
		for sid in systems.keys():
			var sd: Dictionary = systems[sid]
			if bool(sd.get("pirate_den", false)):
				den_sids.append(str(sid))
			elif str(sd.get("owner", "")) == "":
				free_sids.append(str(sid))
		var pool: Array = den_sids if not den_sids.is_empty() else free_sids
		if not pool.is_empty():
			var pack_defs := [
				["Corsair Pack Alpha", ["gryf", "cheslav"]],
				["Silesian Raiders", ["gryf", "cheslav"]],
			]
			var n_packs: int = 1 if systems.size() <= 48 else 2
			for pi in range(mini(n_packs, pack_defs.size())):
				var psid := str(pool[pi % pool.size()])
				var p_flt: Dictionary = _create_fleet("pirates", str(pack_defs[pi][0]), psid, "raider", pack_defs[pi][1] as Array)
				p_flt["ai_wait"] = 18.0


func _make_ship_record(faction_id: String, cid: String) -> Dictionary:
	var emp: Dictionary = empires.get(faction_id, {})
	var fdef: Dictionary = FACTION_DEFS.get(faction_id, FACTION_DEFS["neutral"])
	var names_arr: Array = SHIP_NAMES.get(faction_id, SHIP_NAMES["neutral"])
	var idx := int(emp.get("name_cursor", 0))
	var base_n := str(names_arr[idx % names_arr.size()])
	var suffix := "" if idx < names_arr.size() else " %d" % (1 + int(idx / names_arr.size()))
	emp["name_cursor"] = idx + 1
	var uid := "ship_%d" % next_ship_uid
	next_ship_uid += 1
	var rec := {
		"uid": uid,
		"name": "%s %s%s" % [str(fdef["prefix"]), base_n, suffix],
		"class_id": cid,
		"hull_pct": 100.0,
		"mag_pct": 100.0,
		"cm_pct": 100.0,
		"impeller_damage": 0,
		"kills": 0,
		"tech_levels": BuResType.empire_ship_tech_snapshot(emp),
	}
	if BuShipsType.is_clac_class(self, cid, faction_id):
		rec["lac_wings"] = []
	return rec


func _create_fleet(faction_id: String, fleet_name: String, sys_id: String, role: String, class_ids: Array) -> Dictionary:
	var fid := "flt_%d" % next_fleet_id
	next_fleet_id += 1
	var ships_arr: Array = []
	var has_init := empires.has(faction_id) and (empires[faction_id] as Dictionary).has("bupers")
	for cid in class_ids:
		var srec := _make_ship_record(faction_id, str(cid))
		if has_init:
			BuPersType.ensure_ship_staffing(self, srec, faction_id)
			BuLogType.ensure_ship_ordnance(self, srec, faction_id)
		ships_arr.append(srec)
	var sys_pos := Vector2((systems[sys_id] as Dictionary)["pos"])
	var flt := {
		"id": fid,
		"name": fleet_name,
		"faction": faction_id,
		"system_id": sys_id,
		"role": role,
		"ships": ships_arr,
		"route": [],
		"transit_from": "",
		"transit_to": "",
		"transit_wormhole": false,
		"transit_progress": 0.0,
		"transit_days": 0.0,
		"world_pos": sys_pos,
		"ai_wait": rng.randf_range(6.0, 18.0),
		"sync_op_id": "",
		"sync_target": "",
		"sync_arrival_day": 0.0,
		"sync_hold_days": 0.0,
		"sync_route": [],
		"qship_disguised": false,
		"admiral": {},
		"raider_mode": "",
		"raider_target_sys": "",
		"raider_exposed": false,
		"raider_detected_by_player": true,
	}
	PatrolOpsType.sanitize_fleet(self, flt)
	fleets[fid] = flt
	return flt


func spawn_crisis_fleet(faction_id: String, fleet_name: String, sys_id: String, role: String, class_ids: Array) -> Dictionary:
	return _create_fleet(faction_id, fleet_name, sys_id, role, class_ids)


static func is_qship_class(class_id: String) -> bool:
	return class_id == "wayfarer_q"


static func is_qship_fleet(flt: Dictionary) -> bool:
	var ships: Array = flt.get("ships", [])
	if ships.is_empty():
		return false
	for sh in ships:
		if typeof(sh) != TYPE_DICTIONARY:
			return false
		if not is_qship_class(str((sh as Dictionary).get("class_id", ""))):
			return false
	return true


func toggle_fleet_qship_disguise(fleet_id: String) -> Dictionary:
	if not fleets.has(fleet_id):
		return {"ok": false, "msg": "Fleet not found."}
	var flt: Dictionary = fleets[fleet_id]
	if str(flt.get("faction", "")) != player_faction:
		return {"ok": false, "msg": "Not your fleet."}
	if not is_qship_fleet(flt):
		flt["qship_disguised"] = false
		return {"ok": false, "msg": "Merchant transponder disguise requires a pure Wayfarer Q-Ship squadron."}
	var new_val := not bool(flt.get("qship_disguised", false))
	flt["qship_disguised"] = new_val
	var msg := "%s: Merchant Transponder Disguise %s!" % [
		str(flt["name"]),
		"ACTIVE (spoofing Starhauler freighter IFF to lure pirates)" if new_val else "OFF (warship IFF restored)"]
	add_log(msg, "info")
	return {"ok": true, "disguised": new_val, "msg": msg}


func perceived_fleet_power(flt: Dictionary) -> float:
	if bool(flt.get("qship_disguised", false)) and is_qship_fleet(flt):
		return 5.0 * float((flt.get("ships", []) as Array).size())
	return fleet_power(flt)


func fleet_power(flt: Dictionary) -> float:
	var fid := str(flt.get("faction", "neutral"))
	var fdef: Dictionary = FACTION_DEFS.get(fid, FACTION_DEFS["neutral"])
	var emp: Dictionary = empires.get(fid, {})
	var crew_m := float(fdef.get("crew_bonus", 1.0))
	var total := 0.0
	for sh in (flt.get("ships", []) as Array):
		var sh_d: Dictionary = sh
		if bool(sh_d.get("mothballed", false)):
			continue
		var cid := str(sh_d["class_id"])
		var base_p := float(CLASS_POWER.get(cid, 25.0))
		if custom_designs.has(cid):
			var ckey: String = "%s|%s" % [cid, fid]
			if _custom_power_cache.has(ckey):
				base_p = float(_custom_power_cache[ckey])
			else:
				var ev := ShipDesignerType.evaluate_design(custom_designs[cid] as Dictionary, emp)
				base_p = float(ev["combat_power"])
				_custom_power_cache[ckey] = base_p
		var hp_m := clampf(float(sh_d.get("hull_pct", 100.0)) / 100.0, 0.15, 1.0)
		var ammo_m := 0.45 + 0.55 * clampf(float(sh_d.get("mag_pct", 100.0)) / 100.0, 0.0, 1.0)
		var staff_m := BuPersType.ship_crew_power_mult(sh_d, self, fid)
		var tech_m := BuResType.ship_combat_mult(sh_d, emp)
		var shake_m: float = 0.90 if not bool(sh_d.get("shakedown_done", true)) else 1.0
		var fat_p: float = clampf(float(sh_d.get("fatigue_pct", 0.0)), 0.0, 100.0)
		var fat_m: float = 1.0 - maxf(0.0, (fat_p - 40.0) / 60.0) * 0.12
		total += base_p * hp_m * ammo_m * crew_m * staff_m * tech_m * shake_m * fat_m
	var adm_b := BuPersType.admiral_bonuses_for_fleet(flt)
	var fsl_p: float = float(HighCommandType.fsl_bonuses(self, fid).get("power_mult", 1.0))
	var mono_p: float = float(MonopoleSystemType.tier_bonuses(self, fid).get("combat_mult", 1.0))
	var relic_p: float = 1.0
	if fid == player_faction:
		var ch_r: Dictionary = SpotlightChronicleType.ensure_chronicle(self)
		var relics_v: Variant = ch_r.get("empire_relics", [])
		if relics_v is Array:
			for rel_raw in (relics_v as Array):
				if rel_raw is Dictionary:
					relic_p *= clampf(float((rel_raw as Dictionary).get("combat_mult", 1.0)), 0.80, 1.50)
		relic_p = clampf(relic_p, 0.80, 1.60)
	return total * float(adm_b.get("combat_mult", 1.0)) * fsl_p * mono_p * relic_p


func neighbors_of(sys_id: String) -> Array:
	if _adj_cache.is_empty() and not hyper_lanes.is_empty():
		_rebuild_adj_cache()
	if _adj_cache.has(sys_id):
		return _adj_cache[sys_id] as Array
	return []


const WORMHOLE_LOCKOUT_COST_CR := 80
const WORMHOLE_LOCKOUT_DAYS := 30.0


func has_wormhole_link(sys_id: String) -> bool:
	if not systems.has(sys_id):
		return false
	var sys: Dictionary = systems[sys_id]
	if bool(sys.get("wormhole_hub", false)):
		return true
	for nb in neighbors_of(sys_id):
		if bool((nb as Dictionary).get("wormhole", false)):
			return true
	return false


func is_wormhole_locked(sys_id: String) -> bool:
	if not systems.has(sys_id):
		return false
	var s: Dictionary = systems[sys_id]
	return bool(s.get("wormhole_locked", false)) or float(s.get("wormhole_lockout_days", 0.0)) > 0.01


func is_wormhole_blocked_for(from_id: String, to_id: String, faction_id: String) -> bool:
	if faction_id == "":
		return false
	for sid_chk in [from_id, to_id]:
		if not systems.has(sid_chk):
			continue
		var sd: Dictionary = systems[sid_chk]
		if not (bool(sd.get("wormhole_locked", false)) or float(sd.get("wormhole_lockout_days", 0.0)) > 0.01):
			continue
		var lf: String = str(sd.get("wormhole_lockout_faction", ""))
		var is_ally: bool = DiplomacySystemType.get_treaty(self, faction_id, lf) == "alliance" or (SolarianCrisisType.is_in_grand_alliance(self, faction_id) and SolarianCrisisType.is_in_grand_alliance(self, lf))
		if lf != "" and faction_id != lf and not is_ally:
			return true
	return false


func enforce_wormhole_lockout(fleet_id: String, sys_id: String) -> Dictionary:
	if not fleets.has(fleet_id) or not systems.has(sys_id):
		return {"ok": false, "msg": "Invalid fleet or system."}
	var flt: Dictionary = fleets[fleet_id]
	if str(flt.get("transit_to", "")) != "" or str(flt.get("system_id", "")) != sys_id:
		return {"ok": false, "msg": "Fleet must be stationed in the system to enforce a Wormhole Lockout."}
	if not has_wormhole_link(sys_id):
		return {"ok": false, "msg": "This system has no Wormhole terminus to interdict."}
	var fac: String = str(flt.get("faction", ""))
	if not empires.has(fac):
		return {"ok": false, "msg": "Invalid empire."}
	var emp: Dictionary = empires[fac]
	if float(emp.get("treasury", 0.0)) < float(WORMHOLE_LOCKOUT_COST_CR):
		return {"ok": false, "msg": "Insufficient funds (%d Cr required for Wormhole Lockout)." % WORMHOLE_LOCKOUT_COST_CR}
	emp["treasury"] = float(emp.get("treasury", 0.0)) - float(WORMHOLE_LOCKOUT_COST_CR)
	var sd: Dictionary = systems[sys_id]
	sd["wormhole_locked"] = true
	sd["wormhole_lockout_days"] = WORMHOLE_LOCKOUT_DAYS
	sd["wormhole_lockout_faction"] = fac
	var msg: String = "Wormhole Lockout enforced at %s for %.0f days (%d Cr)." % [str(sd.get("name", sys_id)), WORMHOLE_LOCKOUT_DAYS, WORMHOLE_LOCKOUT_COST_CR]
	add_log(msg, "intel")
	return {"ok": true, "msg": msg}


func lift_wormhole_lockout(faction_id: String, sys_id: String) -> Dictionary:
	if not systems.has(sys_id):
		return {"ok": false, "msg": "Invalid system."}
	var sd: Dictionary = systems[sys_id]
	var lf: String = str(sd.get("wormhole_lockout_faction", ""))
	if lf != "" and faction_id != lf:
		return {"ok": false, "msg": "Only the enforcing faction can lift this Wormhole Lockout."}
	sd["wormhole_locked"] = false
	sd["wormhole_lockout_days"] = 0.0
	sd["wormhole_lockout_faction"] = ""
	var msg: String = "Wormhole Lockout lifted at %s — terminus reopened." % str(sd.get("name", sys_id))
	add_log(msg, "move")
	return {"ok": true, "msg": msg}


func leg_travel_days(from_id: String, to_id: String, faction_id: String = "") -> Dictionary:
	var best_days := INF
	var best_wh := false
	var speed_mult := 1.15 if faction_id == "andermani" else 1.0
	if faction_id != "" and empires.has(faction_id):
		speed_mult *= BuResType.transit_speed_mult(empires[faction_id] as Dictionary)
	for nb in neighbors_of(from_id):
		if str(nb["to"]) == to_id:
			var is_wh: bool = bool(nb["wormhole"])
			if is_wh and is_wormhole_blocked_for(from_id, to_id, faction_id):
				continue
			var d := WORMHOLE_TRANSIT_DAYS if is_wh else maxf(1.8, float(nb["dist"]) / (HYPER_UNITS_PER_DAY * speed_mult))
			if d < best_days:
				best_days = d
				best_wh = is_wh
	return {"days": best_days, "wormhole": best_wh}


# Single-source Dijkstra shortest-time tree across both hyper-lanes and wormhole termini.
func shortest_paths_from(from_id: String, faction_id: String = "", stop_at_id: String = "") -> Dictionary:
	var dist_map: Dictionary = {}
	var prev_map: Dictionary = {}
	if not systems.has(from_id):
		return {"dist": dist_map, "prev": prev_map}
	dist_map[from_id] = 0.0
	var speed_mult: float = 1.15 if faction_id == "andermani" else 1.0
	if faction_id != "" and empires.has(faction_id):
		speed_mult *= BuResType.transit_speed_mult(empires[faction_id] as Dictionary)
	var hyper_spd: float = HYPER_UNITS_PER_DAY * speed_mult
	var unvisited: Array = systems.keys()
	while not unvisited.is_empty():
		var cur: String = ""
		var cur_d: float = INF
		for u in unvisited:
			var d: float = float(dist_map.get(u, INF))
			if d < cur_d:
				cur_d = d
				cur = str(u)
		if cur == "" or (stop_at_id != "" and cur == stop_at_id) or cur_d == INF:
			break
		unvisited.erase(cur)
		for nb in neighbors_of(cur):
			var nxt: String = str(nb["to"])
			var is_wh_e: bool = bool(nb["wormhole"])
			if is_wh_e and is_wormhole_blocked_for(cur, nxt, faction_id):
				continue
			var edge_d: float = WORMHOLE_TRANSIT_DAYS if is_wh_e else maxf(1.8, float(nb["dist"]) / hyper_spd)
			var alt: float = cur_d + edge_d
			if alt < float(dist_map.get(nxt, INF)):
				dist_map[nxt] = alt
				prev_map[nxt] = cur
	return {"dist": dist_map, "prev": prev_map}


func reconstruct_path(from_id: String, to_id: String, prev_map: Dictionary) -> Array:
	if from_id == to_id or not prev_map.has(to_id):
		return []
	var path: Array = []
	var step_id: String = to_id
	while step_id != from_id:
		path.push_front(step_id)
		step_id = str(prev_map[step_id])
	return path


# Dijkstra shortest-time path across both hyper-lanes and wormhole termini.
func shortest_path(from_id: String, to_id: String, faction_id: String = "") -> Array:
	if from_id == to_id or not systems.has(from_id) or not systems.has(to_id):
		return []
	var sp: Dictionary = shortest_paths_from(from_id, faction_id, to_id)
	return reconstruct_path(from_id, to_id, sp["prev"] as Dictionary)


func order_fleet_move(fleet_id: String, target_sys_id: String, keep_mission: bool = false) -> bool:
	if not fleets.has(fleet_id) or not systems.has(target_sys_id):
		return false
	var flt: Dictionary = fleets[fleet_id]
	for sh in (flt.get("ships", []) as Array):
		var sh_d: Dictionary = sh
		if bool(sh_d.get("refitting", false)):
			if str(flt.get("faction", "")) == player_faction:
				add_log("%s cannot depart while %s is undergoing drydock refit." % [str(flt["name"]), str(sh_d["name"])], "alert")
			return false
		if bool(sh_d.get("mothballed", false)):
			if str(flt.get("faction", "")) == player_faction:
				add_log("%s cannot depart while %s is mothballed in reserve." % [str(flt["name"]), str(sh_d["name"])], "alert")
			return false
		if bool(sh_d.get("reactivating", false)):
			if str(flt.get("faction", "")) == player_faction:
				add_log("%s cannot depart while %s is reactivating from reserve (%.0fd left)." % [str(flt["name"]), str(sh_d["name"]), ceilf(float(sh_d.get("reactivate_days", 0.0)))], "alert")
			return false
	FleetSyncType.cancel_fleet_sync(flt)
	flt["shakedown_active"] = false
	if not keep_mission and str(flt.get("faction", "")) == player_faction:
		AutonomousDetachmentsType.clear_detachment_tag(flt)
		PatrolOpsType.cancel_investigate(flt)
		if PatrolOpsType.is_patrolling(flt):
			PatrolOpsType.set_patrol_paused(self, fleet_id, true, "manual")
			add_log("%s patrol paused for manual transit." % str(flt["name"]), "move")
	var start_sys := str(flt["transit_to"]) if str(flt["transit_to"]) != "" else str(flt["system_id"])
	if start_sys == target_sys_id:
		flt["route"] = []
		return true
	var path := shortest_path(start_sys, target_sys_id, str(flt["faction"]))
	if path.is_empty():
		return false
	var comms_res: Dictionary = OniSystemType.dispatch_fleet_order(self, flt, path)
	if not bool(comms_res.get("delayed", false)):
		flt["route"] = path
		if str(flt["transit_to"]) == "":
			_begin_next_leg(flt)
	invalidate_fleet_cache()
	return true


func order_fleet_path(fleet_id: String, custom_path: Array, keep_mission: bool = false) -> bool:
	if not fleets.has(fleet_id) or custom_path.is_empty():
		return false
	var flt: Dictionary = fleets[fleet_id]
	for sh in (flt.get("ships", []) as Array):
		var sh_d: Dictionary = sh
		if bool(sh_d.get("refitting", false)) or bool(sh_d.get("mothballed", false)) or bool(sh_d.get("reactivating", false)):
			return false
	FleetSyncType.cancel_fleet_sync(flt)
	flt["shakedown_active"] = false
	if not keep_mission and str(flt.get("faction", "")) == player_faction:
		AutonomousDetachmentsType.clear_detachment_tag(flt)
		PatrolOpsType.cancel_investigate(flt)
		if PatrolOpsType.is_patrolling(flt):
			PatrolOpsType.set_patrol_paused(self, fleet_id, true, "manual")
	var clean_p: Array = []
	for hop in custom_path:
		var hs: String = str(hop)
		if systems.has(hs):
			clean_p.append(hs)
	if clean_p.is_empty():
		return false
	var comms_res: Dictionary = OniSystemType.dispatch_fleet_order(self, flt, clean_p)
	if not bool(comms_res.get("delayed", false)):
		flt["route"] = clean_p
		if str(flt["transit_to"]) == "":
			_begin_next_leg(flt)
	return true


func cancel_fleet_route(fleet_id: String) -> void:
	if fleets.has(fleet_id):
		var flt: Dictionary = fleets[fleet_id]
		flt["route"] = []
		OniSystemType.cancel_pending_courier(self, fleet_id)
		OniSystemType.cancel_pending_radio_order(self, fleet_id)
		flt["shakedown_active"] = false
		FleetSyncType.cancel_fleet_sync(flt)
		PatrolOpsType.cancel_investigate(flt)
		if PatrolOpsType.is_patrolling(flt):
			PatrolOpsType.set_patrol_paused(self, fleet_id, true, "manual")


func _begin_next_leg(flt: Dictionary) -> void:
	var route: Array = flt["route"]
	if route.is_empty():
		return
	var from_s := str(flt["system_id"])
	var next_s := str(route.pop_front())
	var leg := leg_travel_days(from_s, next_s, str(flt["faction"]))
	if float(leg["days"]) == INF:
		var final_dest: String = str(route[route.size() - 1]) if not route.is_empty() else next_s
		var reroute: Array = shortest_path(from_s, final_dest, str(flt["faction"]))
		if not reroute.is_empty():
			flt["route"] = reroute
			if str(flt.get("faction", "")) == player_faction:
				add_log("%s blocked by Wormhole Lockout — rerouting via hyper-space." % str(flt.get("name", "Fleet")), "alert")
			next_s = str((flt["route"] as Array).pop_front())
			leg = leg_travel_days(from_s, next_s, str(flt["faction"]))
		if float(leg["days"]) == INF:
			flt["route"] = []
			if str(flt.get("faction", "")) == player_faction:
				add_log("%s halted — no open route due to Wormhole Lockout." % str(flt.get("name", "Fleet")), "alert")
			return
	var dep_pos: Vector2 = InSystemMovementType.ensure_fleet_pos(self, flt)
	flt["depart_sys_pos"] = dep_pos
	flt["hyper_spool_days"] = 0.0
	flt["hold_station"] = false
	flt.erase("_last_intercept_id")
	flt.erase("_return_dock")
	var leg_days := float(leg["days"])
	var is_wh_leg := bool(leg["wormhole"])
	if not is_wh_leg:
		var adm_b := BuPersType.admiral_bonuses_for_fleet(flt)
		var fsl_t: float = float(HighCommandType.fsl_bonuses(self, str(flt["faction"])).get("transit_mult", 1.0))
		var cls_spd: float = InSystemMovementType.fleet_class_speed_mult(flt)
		var leg_emp: Dictionary = empires.get(str(flt["faction"]), {}) as Dictionary
		var emp_spd: float = maxf(0.01, BuResType.transit_speed_mult(leg_emp))
		var flt_spd: float = BuResType.fleet_transit_speed_mult(flt, leg_emp)
		var t_mult := maxf(0.45, float(adm_b.get("transit_mult", 1.0)) * fsl_t * cls_spd * (flt_spd / emp_spd))
		if absf(t_mult - 1.0) > 0.001:
			leg_days = maxf(1.8, leg_days / t_mult)
		if route.is_empty():
			var ev_def: Dictionary = InSystemMovementType.entry_vector_def(str(flt.get("entry_vector", "direct")))
			var ev_mult: float = float(ev_def.get("transit_mult", 1.0))
			if ev_mult > 1.001:
				leg_days *= ev_mult
	else:
		_push_wormhole_pulse(from_s, next_s, str(flt["faction"]), "depart")
	var leg_fac: String = str(flt["faction"])
	if leg_fac != player_faction and is_hostile(player_faction, leg_fac) and systems.has(next_s) and systems.has(from_s):
		var dst_owner: String = str((systems[next_s] as Dictionary).get("owner", ""))
		if dst_owner == player_faction and pending_border_alert.is_empty():
			var src_vis: Dictionary = FogOfWarType.system_visibility(self, player_faction, from_s)
			if bool(src_vis.get("visible", false)):
				pending_border_alert = {
					"kind": "border_crossing",
					"system_id": next_s,
					"system_name": str((systems[next_s] as Dictionary).get("name", next_s)),
					"from_name": str((systems[from_s] as Dictionary).get("name", from_s)),
					"fleet_id": str(flt.get("id", "")),
					"fleet_name": str(flt.get("name", "Hostile Fleet")),
					"faction": leg_fac,
					"entry": "Wormhole" if is_wh_leg else "Hyperlane",
				}
	flt["transit_from"] = from_s
	flt["transit_to"] = next_s
	flt["transit_wormhole"] = is_wh_leg
	flt["transit_progress"] = 0.0
	flt["transit_days"] = leg_days
	invalidate_fleet_cache()


func _push_wormhole_pulse(sys_id: String, peer_id: String, faction_id: String, kind: String) -> void:
	if sys_id == "":
		return
	recent_wormhole_pulses.append({
		"sys_id": sys_id,
		"peer_id": peer_id,
		"faction": faction_id,
		"born_day": day_float,
		"kind": kind,
	})
	while recent_wormhole_pulses.size() > 16:
		recent_wormhole_pulses.pop_front()


func _is_adjacent_to_faction(sys_id: String, faction_id: String) -> bool:
	for nb in neighbors_of(sys_id):
		var to_id: String = str(nb.get("to", ""))
		if systems.has(to_id) and str((systems[to_id] as Dictionary).get("owner", "")) == faction_id:
			return true
	return false


func step_days(dt_days: float) -> Dictionary:
	if dt_days <= 0.0 or not pending_encounter.is_empty():
		return pending_encounter
	day_float += dt_days
	# Build 329: Tick down Wormhole Lockout timers
	for sid_wh in systems.keys():
		var sd_wh: Dictionary = systems[sid_wh]
		var wh_d: float = float(sd_wh.get("wormhole_lockout_days", 0.0))
		if wh_d > 0.0:
			wh_d = maxf(0.0, wh_d - dt_days)
			sd_wh["wormhole_lockout_days"] = wh_d
			if wh_d <= 0.0:
				sd_wh["wormhole_locked"] = false
				sd_wh["wormhole_lockout_faction"] = ""
				add_log("Wormhole Lockout expired at %s — terminus reopened." % str(sd_wh.get("name", sid_wh)), "move")
	# Prune expired wormhole transit pulse rings (> 1.6 days old)
	if not recent_wormhole_pulses.is_empty():
		var keep_pulses: Array = []
		for p_raw in recent_wormhole_pulses:
			if typeof(p_raw) == TYPE_DICTIONARY:
				var pd_w: Dictionary = p_raw
				if day_float - float(pd_w.get("born_day", 0.0)) <= 1.6:
					keep_pulses.append(pd_w)
		recent_wormhole_pulses = keep_pulses
	# 0. Tick coordinated fleet launch holds & messenger boat courier dispatches
	var sync_launched: Array = FleetSyncType.step_holds(self, dt_days)
	OniSystemType.step_courier_dispatches(self, dt_days)
	# 1. Advance all fleets in transit (keep transit_to == "" on arrival until encounters are checked!)
	var arrived_systems: Array = []
	var arrived_fleets: Array = []
	for fid in fleets.keys():
		var flt: Dictionary = fleets[fid]
		if str(flt["transit_to"]) != "":
			var add_dt := 0.0 if sync_launched.has(str(fid)) else dt_days
			flt["transit_progress"] = float(flt["transit_progress"]) + add_dt
			var frac := clampf(float(flt["transit_progress"]) / maxf(0.01, float(flt["transit_days"])), 0.0, 1.0)
			var p0 := Vector2((systems[str(flt["transit_from"])] as Dictionary)["pos"])
			var p1 := Vector2((systems[str(flt["transit_to"])] as Dictionary)["pos"])
			flt["world_pos"] = p0.lerp(p1, frac)
			if frac >= 1.0:
				var arrived_id := str(flt["transit_to"])
				var prev_from := str(flt["transit_from"])
				var was_wh := bool(flt.get("transit_wormhole", false))
				flt["last_from_sys"] = prev_from
				flt["system_id"] = arrived_id
				flt["transit_from"] = ""
				flt["transit_to"] = ""
				flt["transit_wormhole"] = false
				flt["transit_progress"] = 0.0
				flt["transit_days"] = 0.0
				flt["world_pos"] = p1
				# Build 129: Physically spawn arriving fleet at Hyper-Limit or Wormhole Terminus
				if was_wh:
					_push_wormhole_pulse(arrived_id, prev_from, str(flt["faction"]), "arrive")
				var arr_pos: Vector2 = InSystemMovementType.place_on_arrival(self, flt, arrived_id, prev_from, was_wh)
				invalidate_fleet_cache()
				var arr_sys: Dictionary = systems[arrived_id]
				var s_name := str(arr_sys["name"])
				var flt_fac := str(flt["faction"])
				if flt_fac == "pirates" and str(arr_sys.get("owner", "")) == "":
					flt["raider_fading"] = false
				if flt_fac == player_faction:
					add_log("%s arrived in %s (%s)." % [str(flt["name"]), s_name, "Wormhole Terminus" if was_wh else "Hyper-Limit"], "move")
					GalacticEventsType.on_system_entered(self, flt, arrived_id)
					if bool(arr_sys.get("pirate_den", false)) and bool(arr_sys.get("pirate_base_alive", false)) and not bool(arr_sys.get("den_discovered", false)):
						if PirateOpsType.can_unmask_den(self, arrived_id):
							add_log("ONI TRACE MATCH: %s matches captured pirate nav-logs — use 'Investigate System' to sweep and pinpoint the hidden base!" % s_name, "intel")
						else:
							add_log("SENSORS: Faint anomalous drive echoes in %s — capture a pirate ship to decrypt their nav-logs before sweeping for hidden dens." % s_name, "intel")
				elif is_hostile_in_system(player_faction, flt_fac, arrived_id):
					var player_interest := (str(arr_sys.get("owner", "")) == player_faction) or _has_faction_fleet_in_system(player_faction, arrived_id)
					var arr_orr: Dictionary = SystemOrreryDataType.build_system_orrery(self, arrived_id) if player_interest else {}
					var arr_stealth: float = PatrolOpsType.RAIDER_STEALTH_SIGNATURE if (str(flt.get("raider_mode", "")) == "skirt" and not bool(flt.get("raider_exposed", false))) else 1.0
					if player_interest and FogOfWarType.is_entity_detected_in_system(self, player_faction, arrived_id, arr_pos, flt_fac, arr_orr, day_float, arr_stealth):
						flt["spotted_until_day"] = day_float + 2.0
						var entry_lbl := "Wormhole Terminus" if was_wh else "Hyper-Limit"
						add_log("SENSOR CONTACT: Hostile %s entered %s via %s!" % [str(flt["name"]), s_name, entry_lbl], "alert")
						if pending_system_alert.is_empty():
							pending_system_alert = {
								"system_id": arrived_id,
								"system_name": s_name,
								"fleet_id": str(flt["id"]),
								"fleet_name": str(flt["name"]),
								"faction": flt_fac,
								"entry": entry_lbl,
							}
					elif pending_border_alert.is_empty():
						var adj_vis: Dictionary = FogOfWarType.system_visibility(self, player_faction, arrived_id)
						if bool(adj_vis.get("visible", false)) and _is_adjacent_to_faction(arrived_id, player_faction):
							pending_border_alert = {
								"kind": "sensor_contact",
								"system_id": arrived_id,
								"system_name": s_name,
								"fleet_id": str(flt["id"]),
								"fleet_name": str(flt["name"]),
								"faction": flt_fac,
								"entry": "Wormhole Terminus" if was_wh else "Hyper-Limit",
							}
				if not arrived_systems.has(arrived_id):
					arrived_systems.append(arrived_id)
				arrived_fleets.append(flt)
		else:
			if not (flt.get("route", []) as Array).is_empty() and float(flt.get("sync_hold_days", 0.0)) <= 0.0:
				var cur_sid := str(flt["system_id"])
				if not arrived_systems.has(cur_sid):
					arrived_systems.append(cur_sid)
				arrived_fleets.append(flt)
			elif str(flt["faction"]) != player_faction:
				# Simple strategic AI patrol / raid movement (respect hyper-drive recharge cooldown & Hyper-Limit physics)
				if float(flt.get("hyper_cooldown_days", 0.0)) <= 0.01:
					flt["ai_wait"] = maxf(0.0, float(flt.get("ai_wait", 10.0)) - dt_days)
					if float(flt["ai_wait"]) <= 0.0:
						if PatrolOpsType.try_ai_depart_from_hyper_limit(self, flt, dt_days):
							_ai_pick_next_move(flt)
	# 1a. Advance physical military supply convoys BEFORE fleet encounters so escorts & convoys arrive together!
	var c_enc := LogisticsConvoysType.step_days(self, dt_days)
	if not c_enc.is_empty():
		return c_enc
	# 1b. Check encounters on all systems that received arrivals this tick BEFORE launching any next multi-hop leg!
	for arr_sid in arrived_systems:
		var enc := _check_system_encounter(str(arr_sid))
		if not enc.is_empty():
			return enc
	# 1c. Start the next hyper-lane leg ONLY for arrived fleets in systems without hostiles!
	for arr_flt in arrived_fleets:
		var afd: Dictionary = arr_flt
		var afid := str(afd.get("id", ""))
		if fleets.has(afid) and str(afd.get("transit_to", "")) == "" and not (afd.get("route", []) as Array).is_empty():
			var af_sid := str(afd.get("system_id", ""))
			var af_fac := str(afd.get("faction", ""))
			if _has_hostile_fleet_in_system(af_fac, af_sid):
				afd["route"] = []
			else:
				_begin_next_leg(afd)
	# 1d. Daily shipyard construction slipways, fleet deliveries & drydock hull repairs (BuShips)
	BuShipsType.step_days(self, dt_days)
	BuShipsType.process_fleet_deliveries(self)
	BuLogType.step_days(self, dt_days)
	# 1e. Build 112-129: Living Galaxy, Diplomacy, Sensor Nets, In-System Movement & Fog of War
	CivilianTrafficType.step_days(self, dt_days)
	FrontierOpsType.step_days(self, dt_days)
	DiplomacySystemType.step_days(self, dt_days)
	PoliticsSystemType.step_days(self, dt_days)
	DomesticFactionsType.step_days(self, dt_days)
	SpotlightChronicleType.step_days(self, dt_days)
	FlashpointOpsType.step_days(self, dt_days)
	GalacticEventsType.step_days(self, dt_days)
	OniSystemType.step_days(self, dt_days)
	PirateOpsType.step_days(self, dt_days)
	MinorPolitiesType.step_days(self, dt_days)
	MonopoleSystemType.step_days(self, dt_days)
	GunboatDiplomacyType.step_days(self, dt_days)
	ConquestSystemType.step_days(self, dt_days)
	SensorNetSystemType.step_days(self, dt_days)
	_step_false_flag_fleets(dt_days)
	_step_shakedown_cruises(dt_days)
	_step_crew_fatigue(dt_days)
	_step_daily_rearming(dt_days)
	PatrolOpsType.step_days(self, dt_days)
	AutonomousDetachmentsType.step_days(self, dt_days)
	InSystemMovementType.step_days(self, dt_days)
	if not pending_encounter.is_empty():
		return pending_encounter
	FogOfWarType.step_days(self, dt_days)
	# 2. Monthly economy, production, BuPers, BuRes, and field rearming ticks
	var cur_month := int(floor(day_float / float(DAYS_PER_MONTH)))
	var month_advanced: bool = false
	while last_month_tick < cur_month:
		last_month_tick += 1
		_run_monthly_tick()
		month_advanced = true
	if month_advanced and not systems.is_empty():
		rotate_autosave()
	# 3. Annual Government Budget cycle
	var cur_year := int(floor(day_float / float(DAYS_PER_YEAR)))
	while last_year_tick < cur_year:
		last_year_tick += 1
		_run_annual_budget_tick()
	# 4. Also check if any stationary fleets now share a system with hostiles (single O(N_fleets) pass!)
	var sys_fleets: Dictionary = _build_system_fleets_map()
	for sid in sys_fleets.keys():
		var here_list: Array = sys_fleets[sid]
		if here_list.size() >= 2:
			var enc2 := _check_system_encounter(str(sid), here_list)
			if not enc2.is_empty():
				return enc2
	return {}


func _ai_pick_next_move(flt: Dictionary) -> void:
	var role := str(flt.get("role", "patrol"))
	var fid := str(flt["faction"])
	if role == "guard":
		if fid != "pirates" and fid != "solarian" and fid != player_faction:
			EmpireAiType.maybe_sortie_guard_fleet(self, flt)
		flt["ai_wait"] = 25.0
		return
	if PatrolOpsType.is_raider_fleet(self, flt):
		if PatrolOpsType.pick_raider_move(self, flt):
			return
	if fid == "solarian":
		var sln_pick: String = SolarianCrisisType.pick_sln_invasion_target(self, flt)
		if sln_pick != "":
			order_fleet_move(str(flt["id"]), sln_pick)
			flt["ai_wait"] = rng.randf_range(8.0, 14.0)
			return
	if fid != "pirates" and fid != "solarian" and EmpireAiType.pick_major_fleet_move(self, flt):
		return
	var cur_s := str(flt["system_id"])
	var nbs := neighbors_of(cur_s)
	if nbs.is_empty():
		flt["ai_wait"] = 15.0
		return
	var candidates: Array = []
	if fid == "pirates":
		var lure_targets: Array = []
		for nb_l in nbs:
			var l_tid := str((nb_l as Dictionary)["to"])
			for oflt in fleets_in_system(l_tid):
				var ofd: Dictionary = oflt
				if str(ofd.get("faction", "")) != "pirates" and bool(ofd.get("qship_disguised", false)) and is_qship_fleet(ofd):
					if not lure_targets.has(l_tid):
						lure_targets.append(l_tid)
					break
		if not lure_targets.is_empty():
			var lure_pick := str(lure_targets[rng.randi_range(0, lure_targets.size() - 1)])
			order_fleet_move(str(flt["id"]), lure_pick)
			flt["ai_wait"] = rng.randf_range(10.0, 18.0)
			return
		var smart_pick: String = PirateOpsType.pick_pirate_target(self, flt, nbs)
		if smart_pick != "":
			order_fleet_move(str(flt["id"]), smart_pick)
			flt["ai_wait"] = rng.randf_range(10.0, 18.0)
			return
	for nb in nbs:
		var tid := str(nb["to"])
		var ts: Dictionary = systems[tid]
		var towner := str(ts["owner"])
		if fid == "pirates":
			if not bool(ts["shipyard"]):
				candidates.append(tid)
		else:
			if towner == fid or towner == "" or is_hostile(fid, towner):
				candidates.append(tid)
	if candidates.is_empty():
		for nb in nbs:
			candidates.append(str(nb["to"]))
	var pick := str(candidates[rng.randi_range(0, candidates.size() - 1)])
	order_fleet_move(str(flt["id"]), pick)
	flt["ai_wait"] = rng.randf_range(12.0, 24.0)


func _run_monthly_tick() -> void:
	_custom_power_cache.clear()
	for fid in PLAYABLE_FACTIONS:
		var emp: Dictionary = empires[fid]
		var proj := BuLogType.projected_monthly_output(self, fid)
		var m_econ := float(proj["econ_cr"])
		var m_msl := int(proj["missiles"])
		var m_bd: Dictionary = proj.get("missile_breakdown", {})
		var m_spr := int(proj["spares"])
		var caps: Dictionary = BuLogType.storage_caps(self, fid)
		var m_cap: int = int(caps["missiles_cap"])
		var s_cap: int = int(caps["spares_cap"])
		emp["treasury"] = float(emp["treasury"]) + m_econ
		var m_headroom: int = maxi(0, m_cap - int(emp.get("missiles", 0)))
		var actual_msl := 0
		for mt in MissileTypesType.ORDER:
			var add_q := mini(m_headroom, int(m_bd.get(mt, 0)))
			if add_q > 0:
				BuLogType.add_empire_missiles(emp, mt, add_q)
				m_headroom -= add_q
				actual_msl += add_q
		var cur_spr: int = int(emp.get("spares", 0))
		var actual_spr: int = mini(maxi(0, s_cap - cur_spr), m_spr)
		emp["spares"] = cur_spr + actual_spr
		if fid == player_faction:
			var cap_note := ""
			if actual_msl < m_msl or actual_spr < m_spr:
				cap_note = " [Depot vaults at cap: %d/%d msl, %d/%d spr — upgrade depots]" % [
					int(emp.get("missiles", 0)), m_cap, int(emp.get("spares", 0)), s_cap]
			add_log("Monthly BuLog report: +%d Cr trade, +%d missiles (Std %d / EXT %d / STL %d / EW %d / PRB %d), +%d spares.%s" % [
				roundi(m_econ), actual_msl, int(m_bd.get("standard", 0)), int(m_bd.get("extended", 0)),
				int(m_bd.get("stealth", 0)), int(m_bd.get("ew", 0)), int(m_bd.get("probe", 0)), actual_spr, cap_note], "econ")
	# Monthly fiscal crisis tick (before BuRes & AI builds so Stage 2 austerity halts them immediately)
	BudgetLedgerType.monthly_fiscal_tick(self)
	# Monthly BuPers crew intake/WIA recovery, BuRes undirected R&D, and AI yard builds
	BuPersType.monthly_tick(self)
	BuResType.monthly_tick(self)
	BuShipsType.monthly_ai_production(self)
	FrontierOpsType.monthly_tick(self)
	PirateOpsType.monthly_tick(self)
	check_command_span_dispatch()
	CivilianTrafficType.monthly_replenish(self)
	TradeLanesType.monthly_tick(self)
	ConvoyWarfareType.monthly_tick(self)
	LogisticsConvoysType.monthly_ai_convoys(self)
	DiplomacySystemType.monthly_tick(self)
	PoliticsSystemType.monthly_tick(self)
	HighCommandType.monthly_tick(self)
	DomesticFactionsType.monthly_tick(self)
	SolarianCrisisType.monthly_tick(self)
	OniSystemType.monthly_tick(self)
	MinorPolitiesType.monthly_tick(self)
	ConquestSystemType.monthly_tick(self)
	EmpireAiType.monthly_infrastructure_tick(self)
	replenish_posture_minefields_monthly()
	if last_month_tick > 0 and (last_month_tick % 12) == 6:
		BuPersType.semi_annual_accelerated_tick(self, start_year + int(last_month_tick / 12))
	# Build 137 / 153: Field repairs & monthly automatic rearming require orbiting a station or depot.
	# Neutral ports allow self-repair only (no free supplies); player gets commercial markup prompt.
	# Build 153: Active ships deployed away from a friendly port (or when the empire is out of Spares)
	# very gradually suffer operational component wear (floored at 55% hull) until returning to port.
	for flt_id in fleets.keys():
		var flt: Dictionary = fleets[flt_id]
		var flt_fac := str(flt["faction"])
		var emp: Dictionary = empires.get(flt_fac, {})
		if emp.is_empty():
			continue
		var in_transit := str(flt["transit_to"]) != ""
		var flt_sid := str(flt["system_id"])
		var sys: Dictionary = systems.get(flt_sid, {})
		var is_friendly_p: bool = (not in_transit) and (not sys.is_empty()) and is_system_friendly_port(flt_fac, flt_sid)
		var sup_i: Dictionary = BuLogType.evaluate_fleet_supply_line(self, flt)
		var sup_status := str(sup_i.get("status", "depot"))
		var sup_wear_m := float(sup_i.get("wear_mult", 1.0))
		var out_of_spares: bool = int(emp.get("spares", 0)) <= 0
		if not is_friendly_p or out_of_spares or sup_status == "cut_off":
			var doc_w: Dictionary = DomesticFactionsType.empire_doctrine_modifiers(self, flt_fac)
			var base_wear := 3.0 if out_of_spares else 1.5
			var wear_rate: float = base_wear * maxf(0.35, sup_wear_m) * float(doc_w.get("wear_mult", 1.0)) * EmpireIdentityType.get_float(flt_fac, "wear_mult", 1.0)
			var worn_any := false
			var hull_sum := 0.0
			var active_cnt := 0
			for sh_w in (flt["ships"] as Array):
				var sh_wd: Dictionary = sh_w
				if bool(sh_wd.get("mothballed", false)) or bool(sh_wd.get("refitting", false)):
					continue
				active_cnt += 1
				var cur_h: float = float(sh_wd.get("hull_pct", 100.0))
				if cur_h > 55.0:
					var new_h: float = maxf(55.0, cur_h - wear_rate)
					sh_wd["hull_pct"] = new_h
					if new_h < cur_h:
						worn_any = true
				hull_sum += float(sh_wd.get("hull_pct", 100.0))
			if worn_any and active_cnt > 0 and flt_fac == player_faction:
				var avg_h: float = hull_sum / float(active_cnt)
				if avg_h < 85.0:
					var why_s := "zero empire Spares" if out_of_spares else ("severed supply line (%s)" % str(sup_i.get("label", "CUT OFF")) if sup_status == "cut_off" else "extended deployment (%s)" % str(sup_i.get("label", "away from depot")))
					add_log("BuLog WEAR: %s components degrading (avg %d%% hull due to %s) — return to friendly port or dispatch Spares." % [
						str(flt.get("name", "Fleet")), roundi(avg_h), why_s], "logistics")
		if in_transit or sys.is_empty():
			continue
		var dock_i: Dictionary = is_fleet_docked_at_station(flt)
		if not bool(dock_i.get("docked", false)):
			continue
		var sys_ow: String = str(sys.get("owner", ""))
		if not is_friendly_p:
			if sys_ow != "" and not is_hostile(flt_fac, sys_ow):
				# Neutral system: self-repair only (no free naval supplies)
				for sh_n in (flt["ships"] as Array):
					var sh_nd: Dictionary = sh_n
					if not bool(sh_nd.get("refitting", false)) and not bool(sh_nd.get("mothballed", false)) and float(sh_nd["hull_pct"]) < 100.0:
						if int(emp["spares"]) >= 5:
							sh_nd["hull_pct"] = minf(100.0, float(sh_nd["hull_pct"]) + 5.0)
							emp["spares"] = maxi(0, int(emp["spares"]) - 5)
						else:
							sh_nd["hull_pct"] = minf(100.0, float(sh_nd["hull_pct"]) + 3.0)
				if flt_fac == player_faction and InSystemMovementType.fleet_needs_supplies(flt) and str(flt.get("_neutral_supply_prompted_sys", "")) != flt_sid and pending_neutral_supply_prompt.is_empty():
					flt["_neutral_supply_prompted_sys"] = flt_sid
					pending_neutral_supply_prompt = {
						"fleet_id": str(flt["id"]),
						"fleet_name": str(flt["name"]),
						"sys_id": flt_sid,
						"sys_name": str(sys.get("name", flt_sid)),
						"station_name": str(dock_i.get("name", "Neutral Station")),
					}
			continue
		var is_yard: bool = bool(sys.get("shipyard", false))
		var sup_rep_m: float = float(sup_i.get("repair_mult", 1.0))
		var sup_rearm_m: float = float(sup_i.get("rearm_mult", 1.0))
		var rush_on: bool = bool(flt.get("emergency_turnaround", false))
		var rearm_rate: float = (60.0 if is_yard else 35.0) * sup_rearm_m * (1.60 if rush_on else 1.0)
		var patch_spares: int = 8 if rush_on else 5
		for sh in (flt["ships"] as Array):
			var sh_d: Dictionary = sh
			# Shipyards perform continuous daily drydock repairs in BuShipsType.step_days();
			# non-shipyard friendly stations perform supply-line-scaled field patches.
			if not is_yard and not bool(sh_d.get("refitting", false)) and not bool(sh_d.get("mothballed", false)) and float(sh_d["hull_pct"]) < 100.0 and int(emp["spares"]) >= patch_spares:
				sh_d["hull_pct"] = minf(100.0, float(sh_d["hull_pct"]) + 8.0 * sup_rep_m * (1.50 if rush_on else 1.0))
				emp["spares"] = maxi(0, int(emp["spares"]) - patch_spares)
			var ord := BuLogType.ensure_ship_ordnance(self, sh_d, flt_fac)
			var cap_s := BuLogType.ship_magazine_capacity(self, sh_d)
			var cur_m := MissileTypesType.total_stocks(ord)
			var missing_m := maxi(0, cap_s - cur_m)
			if missing_m > 0 and cap_s > 0:
				var max_rearm := maxi(1, roundi(float(cap_s) * rearm_rate / 100.0))
				var want_m := mini(missing_m, max_rearm)
				var loaded_m := 0
				for mt_r in MissileTypesType.ORDER:
					if loaded_m >= want_m:
						break
					var tk_m := BuLogType.take_empire_missiles(emp, mt_r, want_m - loaded_m)
					if tk_m > 0:
						ord[mt_r] = int(ord.get(mt_r, 0)) + tk_m
						loaded_m += tk_m
				if loaded_m > 0:
					sh_d["ordnance"] = ord
					sh_d["mag_pct"] = clampf(100.0 * float(MissileTypesType.total_stocks(ord)) / float(maxi(1, cap_s)), 0.0, 100.0)
			# Allow monthly countermissile rearming even when offensive magazines are at 100%
			var cm_def := maxf(0.0, 100.0 - float(sh_d.get("cm_pct", 100.0)))
			if cm_def > 0.5:
				var cm_step := minf(cm_def, rearm_rate)
				var cm_cost := maxi(2, roundi(cm_step * 0.35))
				var cm_paid := BuLogType.take_empire_missiles(emp, "standard", cm_cost)
				if cm_paid < cm_cost and int(emp.get("spares", 0)) > 0:
					var sp_need := maxi(1, ceili(float(cm_cost - cm_paid) / 4.0))
					var sp_take := mini(sp_need, int(emp["spares"]))
					emp["spares"] = int(emp["spares"]) - sp_take
					cm_paid = mini(cm_cost, cm_paid + sp_take * 4)
				if cm_paid > 0:
					sh_d["cm_pct"] = minf(100.0, float(sh_d.get("cm_pct", 100.0)) + cm_step * (float(cm_paid) / float(cm_cost)))


func _run_annual_budget_tick() -> void:
	var yr := start_year + last_year_tick
	BudgetLedgerType.run_annual_tick(self, yr)
	BuPersType.annual_graduation_tick(self, yr)
	MinorPolitiesType.annual_tick(self, yr)


func _build_system_fleets_map() -> Dictionary:
	var out: Dictionary = {}
	for fid in fleets.keys():
		var flt: Dictionary = fleets[fid]
		if str(flt["transit_to"]) == "" and not (flt["ships"] as Array).is_empty():
			var sid := str(flt["system_id"])
			if not out.has(sid):
				out[sid] = []
			(out[sid] as Array).append(flt)
	return out


func fleets_in_system(sys_id: String) -> Array:
	var cur_f: int = Engine.get_process_frames()
	if _sys_fleets_frame != cur_f or cur_f <= 0:
		_sys_fleets_cache = _build_system_fleets_map()
		_sys_fleets_frame = cur_f
	return (_sys_fleets_cache.get(sys_id, []) as Array).duplicate()


func _has_faction_fleet_in_system(fac: String, sys_id: String) -> bool:
	for fid in fleets.keys():
		var flt: Dictionary = fleets[fid]
		if str(flt.get("transit_to", "")) == "" and str(flt.get("system_id", "")) == sys_id and str(flt.get("faction", "")) == fac:
			return true
	return false


func _has_hostile_fleet_in_system(fac: String, sys_id: String) -> bool:
	for fid in fleets.keys():
		var flt: Dictionary = fleets[fid]
		if str(flt.get("transit_to", "")) == "" and str(flt.get("system_id", "")) == sys_id:
			if is_hostile_in_system(fac, str(flt.get("faction", "")), sys_id):
				return true
	return false


func _check_system_encounter(sys_id: String, prebuilt_here = null) -> Dictionary:
	var here: Array = prebuilt_here if typeof(prebuilt_here) == TYPE_ARRAY else fleets_in_system(sys_id)
	if here.size() < 2:
		return {}
	var player_flts: Array = []
	var hostile_flts: Array = []
	for flt in here:
		var ff := str(flt["faction"])
		if ff == player_faction:
			player_flts.append(flt)
		elif is_hostile_in_system(player_faction, ff, sys_id):
			hostile_flts.append(flt)
	if not player_flts.is_empty() and not hostile_flts.is_empty():
		# Build 129: Require physical in-system contact within CONTACT_RADIUS before launching tactical battle
		var any_contact := false
		for pf_chk in player_flts:
			for hf_chk in hostile_flts:
				if InSystemMovementType.has_hostile_in_contact(self, sys_id, pf_chk as Dictionary, hf_chk as Dictionary):
					any_contact = true
					break
			if any_contact:
				break
		if not any_contact:
			return {}
		# If this is a synchronized multi-fleet strike and a sibling is right on final approach, wait briefly
		if FleetSyncType.should_wait_for_sync_siblings(self, sys_id, player_flts):
			return {}
		# Keep one coherent hostile faction per battle (prioritize rival major empire over pirates)
		var chosen_h_fac := ""
		for hf_c in hostile_flts:
			var hff := str((hf_c as Dictionary)["faction"])
			if PLAYABLE_FACTIONS.has(hff):
				chosen_h_fac = hff
				break
		if chosen_h_fac == "":
			chosen_h_fac = str((hostile_flts[0] as Dictionary)["faction"])
		var filtered_hostiles: Array = []
		for hf_c2 in hostile_flts:
			if str((hf_c2 as Dictionary)["faction"]) == chosen_h_fac:
				filtered_hostiles.append(hf_c2)
		hostile_flts = filtered_hostiles
		var pf_ids: Array = []
		var total_pp := 0.0
		for pf_item in player_flts:
			var pfd: Dictionary = pf_item
			pfd["route"] = []
			pf_ids.append(str(pfd["id"]))
			total_pp += fleet_power(pfd)
		var hf_ids: Array = []
		var total_hp := 0.0
		for hf_item in hostile_flts:
			var hfd: Dictionary = hf_item
			hfd["route"] = []
			hf_ids.append(str(hfd["id"]))
			total_hp += fleet_power(hfd)
		var pf: Dictionary = player_flts[0]
		var hf: Dictionary = hostile_flts[0]
		var enc_sys: Dictionary = systems[sys_id]
		# Build 130: Determine whether the player task force was caught off guard (blocks instant strategic retreat)
		var caught_off_guard := false
		var caught_reason := ""
		if SensorNetSystemType.is_system_fouled_for(enc_sys, chosen_h_fac):
			caught_off_guard = true
			caught_reason = "Hostile ONI sensor fouling blinded our system net — ambushed!"
		else:
			var has_friendly_net := str(enc_sys.get("owner", "")) == player_faction and SensorNetSystemType.effective_sat_count(enc_sys) > 0
			var player_initiating := false
			for pf_o in player_flts:
				var pf_d: Dictionary = pf_o as Dictionary
				if PatrolOpsType.is_actively_sweeping_system(pf_d, sys_id) or PatrolOpsType.is_patrolling(pf_d):
					player_initiating = true
					break
				var raw_o = pf_d.get("sys_order", {})
				if typeof(raw_o) == TYPE_DICTIONARY:
					var okind := str((raw_o as Dictionary).get("kind", ""))
					if okind == "attack" or okind == "attack_fleet":
						player_initiating = true
						break
			if not has_friendly_net and not player_initiating:
				caught_off_guard = true
				caught_reason = "Blind contact outside friendly sensor net — enemy closed inside disengagement range."
			if not caught_off_guard and not player_initiating:
				var all_shadow: bool = not player_flts.is_empty()
				for pf_s in player_flts:
					if get_fleet_roe(pf_s as Dictionary) != "shadow":
						all_shadow = false
						break
				if all_shadow:
					for hf_s in hostile_flts:
						var hf_d: Dictionary = hf_s as Dictionary
						hf_d["spotted_until_day"] = day_float + 5.0
					return {}
		var qship_ambush := false
		var is_raider_opp := (chosen_h_fac == "pirates")
		if not is_raider_opp:
			for hf_q in hostile_flts:
				if PatrolOpsType.is_raider_fleet(self, hf_q as Dictionary):
					is_raider_opp = true
					break
		if is_raider_opp:
			for pf_q in player_flts:
				var pqd: Dictionary = pf_q as Dictionary
				if bool(pqd.get("qship_disguised", false)) and is_qship_fleet(pqd):
					qship_ambush = true
					caught_off_guard = false
					caught_reason = ""
					break
		# Build 233: 3-Tier Surprise Dossier (Unaware / Alerted / Prepared) + Hyper-Limit Micro-Drop catch
		var enemy_net_intact: bool = (str(enc_sys.get("owner", "")) == chosen_h_fac) and (SensorNetSystemType.effective_sat_count(enc_sys) > 0) and (not SensorNetSystemType.is_system_fouled_for(enc_sys, player_faction))
		var any_silent := false
		var any_flank := false
		var any_micro_drop := false
		for pf_s2 in player_flts:
			var pfd2: Dictionary = pf_s2 as Dictionary
			if bool(pfd2.get("silent_approach", false)):
				any_silent = true
			var ev_s: String = str(pfd2.get("entry_vector", "direct"))
			if ev_s == "micro_drop":
				any_micro_drop = true
			elif ev_s != "direct":
				any_flank = true
		var orr_enc: Dictionary = SystemOrreryDataType.build_system_orrery(self, sys_id)
		var p_pos_e: Vector2 = InSystemMovementType.ensure_fleet_pos(self, pf)
		var h_pos_e: Vector2 = InSystemMovementType.ensure_fleet_pos(self, hf)
		var tm_res: Dictionary = InSystemMovementType.is_terrain_masked(orr_enc, p_pos_e, h_pos_e, day_float)
		var terrain_masked: bool = bool(tm_res.get("masked", false))
		var tm_reason: String = str(tm_res.get("reason", ""))
		var surprise_tier := "prepared"
		var surprise_reason := "Standard sensor contact — both task forces at action stations."
		var micro_drop_flash := false
		var micro_drop_penalty := any_micro_drop
		if caught_off_guard:
			surprise_tier = "prepared"
			surprise_reason = caught_reason
		elif SensorNetSystemType.is_system_fouled_for(enc_sys, player_faction) or qship_ambush:
			surprise_tier = "unaware"
			surprise_reason = "Q-ship decoy ambush — enemy closed expecting a merchantman!" if qship_ambush else "Hostile sensor net fouled — enemy caught At Ease!"
		elif any_micro_drop:
			if enemy_net_intact:
				surprise_tier = "prepared"
				micro_drop_flash = true
				surprise_reason = "Hyper-drop translation flash spotted by intact enemy sensor net! (Turn-1 wedge spin-up)"
			else:
				surprise_tier = "unaware"
				surprise_reason = "Hyper-limit micro-drop beat fleet-only sensors — enemy At Ease! (Turn-1 wedge spin-up)"
		elif any_silent and (terrain_masked or not enemy_net_intact):
			surprise_tier = "unaware"
			surprise_reason = "Silent Approach%s defeated enemy pickets — enemy At Ease!" % ((" + " + tm_reason) if terrain_masked else "")
		elif terrain_masked and not enemy_net_intact:
			surprise_tier = "unaware"
			surprise_reason = "%s masked approach — enemy caught At Ease!" % tm_reason
		elif any_silent or any_flank or terrain_masked:
			surprise_tier = "alerted"
			var parts_sr := PackedStringArray()
			if any_silent:
				parts_sr.append("Silent Approach")
			if any_flank:
				parts_sr.append("Off-Axis Flank")
			if terrain_masked:
				parts_sr.append(tm_reason)
			surprise_reason = "%s yielded partial surprise — enemy scrambling to stations." % " + ".join(parts_sr)
		var approach_ang: float = (h_pos_e - p_pos_e).angle() if p_pos_e.distance_squared_to(h_pos_e) > 0.01 else 0.0
		var lead_ev: String = str(pf.get("entry_vector", "direct"))
		var ambush_geom: String = "flanked" if caught_off_guard else ("crossing_t" if (surprise_tier == "unaware" or any_flank) else "head_on")
		pending_encounter = {
			"system_id": sys_id,
			"qship_ambush": qship_ambush,
			"system_name": str(enc_sys["name"]),
			"player_fleet_id": str(pf["id"]),
			"player_fleet_ids": pf_ids,
			"hostile_fleet_id": str(hf["id"]),
			"hostile_fleet_ids": hf_ids,
			"hostile_faction": chosen_h_fac,
			"player_power": total_pp,
			"sensor_fouled_surprise": SensorNetSystemType.is_system_fouled_for(enc_sys, player_faction),
			"system_satellites": SensorNetSystemType.effective_sat_count(enc_sys),
			"hostile_power": total_hp,
			"caught_off_guard": caught_off_guard,
			"caught_off_guard_reason": caught_reason,
			"surprise_tier": surprise_tier,
			"surprise_reason": surprise_reason,
			"micro_drop_flash": micro_drop_flash,
			"micro_drop_penalty": micro_drop_penalty,
			"terrain_masked": terrain_masked,
			"approach_angle": approach_ang,
			"entry_vector": lead_ev,
			"ambush_geometry": ambush_geom,
		}
		return pending_encounter
	# AI vs AI / AI vs Pirate instant auto-resolve once fleets close within contact range
	for i in range(here.size()):
		for j in range(i + 1, here.size()):
			var a: Dictionary = here[i]
			var b: Dictionary = here[j]
			if is_hostile_in_system(str(a["faction"]), str(b["faction"]), sys_id) and InSystemMovementType.has_hostile_in_contact(self, sys_id, a, b):
				_resolve_ai_skirmish(a, b, sys_id)
				return {}
	return {}


func _resolve_ai_skirmish(a: Dictionary, b: Dictionary, sys_id: String) -> void:
	var pa := fleet_power(a)
	var pb := fleet_power(b)
	var ratio := pa / maxf(1.0, pb)
	var a_won := (ratio * rng.randf_range(0.85, 1.15) >= 1.0)
	var winner: Dictionary = a if a_won else b
	var loser: Dictionary = b if a_won else a
	_damage_fleet_auto(winner, clampf(0.22 / maxf(0.5, ratio if a_won else 1.0 / maxf(0.1, ratio)), 0.06, 0.38), false)
	_damage_fleet_auto(loser, 0.65, true)
	if (loser["ships"] as Array).is_empty():
		_handle_fleet_wiped_admiral(loser)
		fleets.erase(str(loser["id"]))
	else:
		_retreat_fleet(loser, sys_id)
	invalidate_fleet_cache()
	BuShipsType.cleanup_orphaned_jobs(self)


func _damage_fleet_auto(flt: Dictionary, severity: float, allow_losses: bool) -> Dictionary:
	var kept: Array = []
	var lost_names: Array = []
	var lost_classes: Array = []
	var lost_templates: Array = []
	for sh in (flt["ships"] as Array):
		if severity <= 0.005:
			# Build 414 (Packet 15): Overwhelming victory — zero hull damage floor, minimal ordnance expenditure.
			sh["mag_pct"] = maxf(10.0, float(sh["mag_pct"]) - rng.randf_range(5.0, 12.0))
			sh["cm_pct"] = maxf(10.0, float(sh["cm_pct"]) - rng.randf_range(3.0, 8.0))
			kept.append(sh)
			continue
		var dmg := rng.randf_range(severity * 45.0, severity * 105.0)
		var new_hp := float(sh["hull_pct"]) - dmg
		sh["mag_pct"] = maxf(10.0, float(sh["mag_pct"]) - rng.randf_range(15.0, 40.0))
		sh["cm_pct"] = maxf(10.0, float(sh["cm_pct"]) - rng.randf_range(15.0, 45.0))
		if new_hp <= 0.0 and allow_losses:
			lost_names.append(str(sh["name"]))
			var lcid_a: String = str(sh.get("class_id", ""))
			lost_classes.append(lcid_a)
			if str(flt.get("faction", "")) == player_faction and lcid_a != "":
				var lh_a: Array = flt.get("lost_hulls", []) as Array
				lh_a.append(lcid_a)
				if lh_a.size() > 24:
					lh_a = lh_a.slice(lh_a.size() - 24, lh_a.size())
				flt["lost_hulls"] = lh_a
			lost_templates.append((sh as Dictionary).duplicate(true))
			HighCommandType.handle_flagship_destroyed(self, flt, str(sh.get("uid", "")), str(sh["name"]))
		else:
			sh["hull_pct"] = maxf(12.0, new_hp)
			kept.append(sh)
	flt["ships"] = kept
	return {"lost": lost_names, "lost_classes": lost_classes, "lost_templates": lost_templates, "survivors": kept.size()}


func _retreat_fleet(flt: Dictionary, from_sys: String) -> void:
	# Build 233: Emergency local withdrawal — captain breaks contact immediately into hyperspace
	# WITHOUT waiting for Admiralty courier comms delay (prevents infinite battle re-trigger loops),
	# and routes all the way back to the nearest reachable friendly-owned system.
	for sh in (flt.get("ships", []) as Array):
		var sh_d: Dictionary = sh
		if bool(sh_d.get("refitting", false)):
			BuShipsType.abort_ship_refit_for_retreat(self, str(sh_d.get("uid", "")))
	var fid := str(flt.get("id", ""))
	var fac := str(flt.get("faction", ""))
	FleetSyncType.cancel_fleet_sync(flt)
	flt["shakedown_active"] = false
	flt["silent_approach"] = false
	flt["sys_order"] = {}
	flt["hold_station"] = false
	if fac == player_faction:
		PatrolOpsType.cancel_investigate(flt)
		if PatrolOpsType.is_patrolling(flt):
			PatrolOpsType.set_patrol_paused(self, fid, true, "retreat")
	# Cancel any pending courier/radio dispatches for this fleet so delayed orders cannot overwrite retreat
	OniSystemType.cancel_pending_courier(self, fid)
	OniSystemType.cancel_pending_radio_order(self, fid)
	# 1. Prefer shortest path to the nearest reachable friendly-owned system (excluding from_sys)
	var retreat_path: Array = []
	var sp_retreat: Dictionary = shortest_paths_from(from_sys, fac)
	var ret_dist: Dictionary = sp_retreat["dist"] as Dictionary
	var ret_prev: Dictionary = sp_retreat["prev"] as Dictionary
	var best_friendly_sid: String = ""
	var best_friendly_days: float = INF
	for sid_k in systems.keys():
		var sid: String = str(sid_k)
		if sid == from_sys or not ret_prev.has(sid):
			continue
		var ts_f: Dictionary = systems[sid] as Dictionary
		if str(ts_f.get("owner", "")) != fac:
			continue
		var cand_days: float = float(ret_dist.get(sid, INF))
		if cand_days < best_friendly_days:
			best_friendly_days = cand_days
			best_friendly_sid = sid
	if best_friendly_sid != "":
		retreat_path = reconstruct_path(from_sys, best_friendly_sid, ret_prev)
	# 2. Fallback to best immediate neighbor if no friendly-owned system is reachable
	if retreat_path.is_empty():
		var nbs := neighbors_of(from_sys)
		if nbs.is_empty():
			return
		var best_sys := ""
		var best_rank := 99
		for nb in nbs:
			var tid := str(nb["to"])
			var ts: Dictionary = systems.get(tid, {})
			var towner := str(ts.get("owner", ""))
			var rank := 4
			if towner == fac:
				rank = 0
			elif towner == "" or towner == "neutral":
				rank = 1
			elif not is_hostile(fac, towner):
				rank = 2
			elif not bool(ts.get("shipyard", false)):
				rank = 3
			if rank < best_rank:
				best_rank = rank
				best_sys = tid
		if best_sys == "":
			best_sys = str((nbs[0] as Dictionary)["to"])
		retreat_path = [best_sys]
	# Immediately execute emergency hyper-jump out of from_sys (bypassing courier comms delay)
	flt["system_id"] = from_sys
	flt["transit_from"] = ""
	flt["transit_to"] = ""
	flt["route"] = retreat_path.duplicate()
	_begin_next_leg(flt)
	if fac == player_faction and not retreat_path.is_empty():
		var final_dest_id := str(retreat_path[retreat_path.size() - 1])
		var final_name := str((systems.get(final_dest_id, {}) as Dictionary).get("name", final_dest_id))
		var from_name := str((systems.get(from_sys, {}) as Dictionary).get("name", from_sys))
		add_log("EMERGENCY RETREAT: %s broke contact in %s and jumped for %s." % [str(flt.get("name", "Task Force")), from_name, final_name], "move")


func retreat_pending_encounter() -> Dictionary:
	if pending_encounter.is_empty():
		return {"ok": false, "msg": "No active encounter."}
	var is_ambushed := bool(pending_encounter.get("caught_off_guard", false)) or (bool(pending_encounter.get("convoy_ambush", false)) and str(pending_encounter.get("convoy_side", "")) == "friendly")
	if is_ambushed:
		return {"ok": false, "forced_battle": true, "msg": "Caught off guard — must execute a fighting withdrawal in tactical battle!"}
	var enc := pending_encounter.duplicate(true)
	var sys_id := str(enc.get("system_id", ""))
	var sname := str(enc.get("system_name", sys_id))
	var p_ids := _encounter_fleet_ids(enc, "player_fleet_ids", "player_fleet_id")
	for fid in p_ids:
		if fleets.has(fid):
			_retreat_fleet(fleets[fid] as Dictionary, sys_id)
	pending_encounter = {}
	var msg := "DISENGAGED: Friendly task force withdrew from %s before battle." % sname
	add_log(msg)
	return {"ok": true, "msg": msg, "system_id": sys_id}


func _encounter_fleet_ids(enc: Dictionary, list_key: String, single_key: String) -> Array:
	var ids: Array = []
	if enc.has(list_key) and typeof(enc[list_key]) == TYPE_ARRAY and not (enc[list_key] as Array).is_empty():
		for item in (enc[list_key] as Array):
			var s := str(item)
			if s != "" and not ids.has(s):
				ids.append(s)
	else:
		var single := str(enc.get(single_key, ""))
		if single != "":
			ids.append(single)
	return ids


func _estimate_auto_losses(flt_list: Array, severity: float) -> float:
	var exp_lost: float = 0.0
	var dmg_lo: float = severity * 45.0
	var dmg_hi: float = severity * 105.0
	var dmg_span: float = maxf(1.0, dmg_hi - dmg_lo)
	for flt_item in flt_list:
		var flt: Dictionary = flt_item
		for sh_item in (flt.get("ships", []) as Array):
			var sh: Dictionary = sh_item
			var hp: float = float(sh.get("hull_pct", 100.0))
			var p_die: float = clampf((dmg_hi - hp) / dmg_span, 0.0, 1.0)
			exp_lost += p_die
	return exp_lost


# Build 414 (Packet 15): Shared tactically faithful Auto-Resolve evaluator (Orbital Forts, Terrain,
# ONI Sensor Fouling, Admiral traits, Magazine state, and Morale/Mutiny) used by both preview and execution.
func _auto_resolve_context(enc: Dictionary) -> Dictionary:
	var enc_kind: String = str(enc.get("encounter_kind", "fleet"))
	var pf_ids: Array = _encounter_fleet_ids(enc, "player_fleet_ids", "player_fleet_id")
	var hf_ids: Array = _encounter_fleet_ids(enc, "hostile_fleet_ids", "hostile_fleet_id")
	var p_flts: Array = []
	var h_flts: Array = []
	var pp: float = 0.0
	var hp: float = 0.0
	var p_ships: int = 0
	var h_ships: int = 0
	var p_mag_sum: float = 0.0
	var h_mag_sum: float = 0.0
	var p_morale_sum: float = 0.0
	var p_max_mutiny: int = 0
	var h_morale_sum: float = 0.0
	var h_max_mutiny: int = 0
	var p_adm_bonus: float = 1.0
	var h_adm_bonus: float = 1.0
	for fid in pf_ids:
		if fleets.has(fid):
			var pf: Dictionary = fleets[fid]
			p_flts.append(pf)
			pp += fleet_power(pf)
			var sh_a: Array = pf.get("ships", []) as Array
			p_ships += sh_a.size()
			for sh_v in sh_a:
				p_mag_sum += float((sh_v as Dictionary).get("mag_pct", 100.0))
			var ms: Dictionary = OfficerMoraleType.fleet_morale_summary(self, pf)
			p_morale_sum += float(ms.get("morale", 70.0))
			p_max_mutiny = maxi(p_max_mutiny, int(ms.get("max_mutiny_risk", 0)))
			var ab: Dictionary = BuPersType.admiral_bonuses_for_fleet(pf)
			p_adm_bonus = maxf(p_adm_bonus, float(ab.get("combat_mult", 1.0)))
	for fid in hf_ids:
		if fleets.has(fid):
			var hf: Dictionary = fleets[fid]
			h_flts.append(hf)
			hp += fleet_power(hf)
			var sh_h: Array = hf.get("ships", []) as Array
			h_ships += sh_h.size()
			for sh_v in sh_h:
				h_mag_sum += float((sh_v as Dictionary).get("mag_pct", 100.0))
			var ms_h: Dictionary = OfficerMoraleType.fleet_morale_summary(self, hf)
			h_morale_sum += float(ms_h.get("morale", 70.0))
			h_max_mutiny = maxi(h_max_mutiny, int(ms_h.get("max_mutiny_risk", 0)))
			var ab_h: Dictionary = BuPersType.admiral_bonuses_for_fleet(hf)
			h_adm_bonus = maxf(h_adm_bonus, float(ab_h.get("combat_mult", 1.0)))

	var mod_notes: PackedStringArray = PackedStringArray()
	if p_adm_bonus > 1.01:
		mod_notes.append("Friendly Admiral (+%d%%)" % roundi((p_adm_bonus - 1.0) * 100.0))
	if h_adm_bonus > 1.01:
		mod_notes.append("Hostile Admiral (+%d%%)" % roundi((h_adm_bonus - 1.0) * 100.0))

	# 1. Orbital Defense Forts in system
	var sys_id: String = str(enc.get("system_id", ""))
	var sys_d: Dictionary = systems.get(sys_id, {}) as Dictionary
	var sys_owner: String = str(sys_d.get("owner", ""))
	var hf_fac: String = str(enc.get("hostile_faction", ""))
	var fort_tier: int = get_system_fort_tier(sys_d) if not sys_d.is_empty() else 0
	if fort_tier >= 1:
		var fort_pwr: float = 35.0 if fort_tier == 1 else (75.0 if fort_tier == 2 else 125.0)
		if sys_owner == player_faction:
			pp += fort_pwr
			mod_notes.append("Friendly Orbital Forts T%d (+%d pwr)" % [fort_tier, roundi(fort_pwr)])
		elif sys_owner != "" and sys_owner == hf_fac:
			hp += fort_pwr
			mod_notes.append("Hostile Orbital Forts T%d (+%d pwr)" % [fort_tier, roundi(fort_pwr)])

	# 2. System Terrain (Nebula / Asteroid cover favors system owner or ambusher)
	var terr: String = str(sys_d.get("terrain", "open"))
	if terr == "nebula" or terr == "asteroid":
		if sys_owner == player_faction:
			pp *= 1.08
			mod_notes.append("%s Defense (+8%% Friendly)" % terr.capitalize())
		elif sys_owner != "" and sys_owner == hf_fac:
			hp *= 1.08
			mod_notes.append("%s Defense (+8%% Hostile)" % terr.capitalize())

	# 3. ONI Sensor Fouling & Ambush / Caught Off Guard
	if bool(enc.get("sensor_fouled_surprise", false)):
		pp *= 1.12
		mod_notes.append("ONI Sensor Fouling (+12%% Friendly)")
	if bool(enc.get("caught_off_guard", false)):
		pp *= 0.90
		mod_notes.append("Caught Off Guard (-10%% Friendly)")

	# 4. Magazine / Ammo Depletion
	if p_ships > 0 and (p_mag_sum / float(p_ships)) < 20.0:
		pp *= 0.85
		mod_notes.append("Low Friendly Magazines (-15%%)")
	if h_ships > 0 and (h_mag_sum / float(h_ships)) < 20.0:
		hp *= 0.85
		mod_notes.append("Low Hostile Magazines (-15%%)")

	# 5. Crew Morale & Mutiny Risk
	if not p_flts.is_empty():
		var p_avg_m: float = p_morale_sum / float(p_flts.size())
		if p_max_mutiny >= 25:
			pp *= 0.85
			mod_notes.append("Friendly Mutiny Risk (-15%%)")
		elif p_avg_m < 35.0:
			pp *= 0.90
			mod_notes.append("Low Friendly Morale (-10%%)")
		elif p_avg_m >= 85.0:
			pp *= 1.05
			mod_notes.append("High Friendly Morale (+5%%)")
	if not h_flts.is_empty():
		var h_avg_m: float = h_morale_sum / float(h_flts.size())
		if h_max_mutiny >= 25:
			hp *= 0.85
			mod_notes.append("Hostile Mutiny Risk (-15%%)")
		elif h_avg_m < 35.0:
			hp *= 0.90
			mod_notes.append("Low Hostile Morale (-10%%)")
		elif h_avg_m >= 85.0:
			hp *= 1.05
			mod_notes.append("High Hostile Morale (+5%%)")

	# 6. Encounter-specific modifiers
	if enc_kind == "convoy_ambush":
		if str(enc.get("convoy_side", "hostile")) == "friendly":
			pp += 8.0
			mod_notes.append("Friendly Convoy Escort (+8 pwr)")
		else:
			hp += 8.0
			mod_notes.append("Hostile Convoy Defense (+8 pwr)")
	elif enc_kind == "pirate_base":
		hp += 92.0
		if h_flts.is_empty():
			hp += 20.0
		mod_notes.append("Pirate Base Fortifications (+92 pwr)")
	var is_q_ambush: bool = bool(enc.get("qship_ambush", false))
	if is_q_ambush:
		pp *= 1.40
		mod_notes.append("Q-Ship Ambush Surprise (1.40x Friendly Power)")

	return {
		"enc_kind": enc_kind,
		"pf_ids": pf_ids,
		"hf_ids": hf_ids,
		"p_flts": p_flts,
		"h_flts": h_flts,
		"pp": pp,
		"hp": hp,
		"p_ships": p_ships,
		"h_ships": h_ships,
		"is_q_ambush": is_q_ambush,
		"mod_notes": mod_notes,
	}


static func _auto_resolve_player_severity(roll: float) -> float:
	if roll < 1.0:
		return clampf(0.55 + 0.25 / maxf(0.2, roll), 0.55, 0.95)
	if roll >= 2.2:
		return 0.0
	var min_sev: float = clampf((2.2 - roll) / 1.2 * 0.08, 0.0, 0.08)
	return clampf(0.32 / maxf(0.4, roll), min_sev, 0.55)


# Build 371 (AAA Polish #10) + Build 414 (Packet 15): Analytical pre-battle Auto-Resolve forecast matching auto_resolve_pending().
func preview_auto_resolve(enc: Dictionary) -> Dictionary:
	if enc.is_empty():
		return {}
	var ctx: Dictionary = _auto_resolve_context(enc)
	var p_flts: Array = ctx["p_flts"] as Array
	var h_flts: Array = ctx["h_flts"] as Array
	var pp: float = float(ctx["pp"])
	var hp: float = float(ctx["hp"])
	var p_ships: int = int(ctx["p_ships"])
	var h_ships: int = int(ctx["h_ships"])
	var mod_notes: PackedStringArray = ctx["mod_notes"] as PackedStringArray

	var ratio: float = pp / maxf(1.0, hp)
	# roll = ratio * U(0.85, 1.15) >= 1.0  =>  U >= 1.0 / ratio
	var win_prob: float = clampf((1.15 - (1.0 / maxf(0.01, ratio))) / 0.30, 0.0, 1.0)
	var win_pct: int = clampi(roundi(win_prob * 100.0), 2, 98) if (pp > 0.0 and hp > 0.0) else (98 if pp > 0.0 else 2)

	# Expected losses across favorable (roll_hi) vs unfavorable (roll_lo) bounds
	var roll_hi: float = ratio * 1.12
	var roll_lo: float = ratio * 0.88
	var p_sev_best: float = _auto_resolve_player_severity(roll_hi)
	var p_sev_worst: float = _auto_resolve_player_severity(roll_lo)
	var h_sev_best: float = clampf(0.60 + 0.25 * minf(2.0, roll_hi), 0.55, 1.15) if roll_hi >= 1.0 else clampf(0.28 * roll_hi, 0.0, 0.48)
	var h_sev_worst: float = clampf(0.60 + 0.25 * minf(2.0, roll_lo), 0.55, 1.15) if roll_lo >= 1.0 else clampf(0.28 * roll_lo, 0.0, 0.48)

	var p_loss_lo: int = clampi(floori(_estimate_auto_losses(p_flts, minf(p_sev_best, p_sev_worst))), 0, p_ships)
	var p_loss_hi: int = clampi(ceili(_estimate_auto_losses(p_flts, maxf(p_sev_best, p_sev_worst))), p_loss_lo, p_ships)
	var h_loss_lo: int = clampi(floori(_estimate_auto_losses(h_flts, minf(h_sev_best, h_sev_worst))), 0, h_ships)
	var h_loss_hi: int = clampi(ceili(_estimate_auto_losses(h_flts, maxf(h_sev_best, h_sev_worst))), h_loss_lo, h_ships)

	var p_dmg_pct: int = clampi(roundi(((p_sev_best + p_sev_worst) * 0.5) * 75.0), 0, 95)
	var h_dmg_pct: int = clampi(roundi(((h_sev_best + h_sev_worst) * 0.5) * 75.0), 0, 95)

	var verdict: String = "CONTESTED"
	var tone: String = "accent_secondary"
	if win_pct >= 80:
		verdict = "DECISIVE VICTORY"
		tone = "good"
	elif win_pct >= 62:
		verdict = "LIKELY VICTORY"
		tone = "accent_primary"
	elif win_pct >= 42:
		verdict = "CONTESTED"
		tone = "accent_secondary"
	elif win_pct >= 24:
		verdict = "RISKY ENGAGEMENT"
		tone = "alert"
	else:
		verdict = "UNFAVORABLE ODDS"
		tone = "alert"

	var p_loss_txt: String = "%d" % p_loss_lo if p_loss_lo == p_loss_hi else "%d–%d" % [p_loss_lo, p_loss_hi]
	var h_loss_txt: String = "%d" % h_loss_lo if h_loss_lo == h_loss_hi else "%d–%d" % [h_loss_lo, h_loss_hi]
	return {
		"win_prob_pct": win_pct,
		"verdict": verdict,
		"verdict_tone": tone,
		"friendly_power": pp,
		"hostile_power": hp,
		"power_ratio": ratio,
		"friendly_ships": p_ships,
		"hostile_ships": h_ships,
		"friendly_loss_min": p_loss_lo,
		"friendly_loss_max": p_loss_hi,
		"hostile_loss_min": h_loss_lo,
		"hostile_loss_max": h_loss_hi,
		"friendly_loss_text": p_loss_txt,
		"hostile_loss_text": h_loss_txt,
		"friendly_dmg_pct": p_dmg_pct,
		"hostile_dmg_pct": h_dmg_pct,
		"modifiers_note": " · ".join(mod_notes),
	}


func auto_resolve_pending() -> Dictionary:
	if pending_encounter.is_empty():
		return {}
	var enc := pending_encounter.duplicate(true)
	pending_encounter.clear()
	var ctx: Dictionary = _auto_resolve_context(enc)
	var enc_kind: String = str(ctx["enc_kind"])
	var pf_ids: Array = ctx["pf_ids"] as Array
	var hf_ids: Array = ctx["hf_ids"] as Array
	var p_flts: Array = ctx["p_flts"] as Array
	var h_flts: Array = ctx["h_flts"] as Array
	var pp: float = float(ctx["pp"])
	var hp: float = float(ctx["hp"])
	var is_q_ambush: bool = bool(ctx["is_q_ambush"])
	if (p_flts.is_empty() and enc_kind != "convoy_ambush") or (h_flts.is_empty() and enc_kind == "fleet"):
		return {"outcome": "aborted", "summary": "Contact lost before engagement."}
	var roll := (pp / maxf(1.0, hp)) * rng.randf_range(0.85, 1.15)
	var won := roll >= 1.0
	var p_sev := _auto_resolve_player_severity(roll)
	var h_sev := clampf(0.60 + 0.25 * minf(2.0, roll), 0.55, 1.15) if won else clampf(0.28 * roll, 0.0, 0.48)
	if enc_kind == "skirmish":
		p_sev *= 0.32
		h_sev *= 0.32
	var p_lost: Array = []
	var h_lost: Array = []
	var p_lost_classes: Array = []
	var h_lost_classes: Array = []
	var h_lost_templates: Array = []
	var p_surv := 0
	var h_surv := 0
	var enc_sys_name := str(enc.get("system_name", "Deep Space"))
	var enc_hf_fac := str(enc.get("hostile_faction", ""))
	var opp_short_p := str((FACTION_DEFS.get(enc_hf_fac, {}) as Dictionary).get("short", enc_hf_fac.capitalize())) if enc_hf_fac != "" else "Hostiles"
	var opp_short_h := str((FACTION_DEFS.get(player_faction, {}) as Dictionary).get("short", player_faction.capitalize()))
	for pf_item in p_flts:
		var pf: Dictionary = pf_item
		FleetSyncType.cancel_fleet_sync(pf)
		var p_res := _damage_fleet_auto(pf, p_sev, true)
		p_lost.append_array(p_res["lost"] as Array)
		p_lost_classes.append_array(p_res.get("lost_classes", []) as Array)
		if (pf["ships"] as Array).is_empty():
			_handle_fleet_wiped_admiral(pf)
			fleets.erase(str(pf["id"]))
		else:
			p_surv += (pf["ships"] as Array).size()
			BuPersType.record_fleet_admiral_battle(self, pf, won, enc_sys_name, opp_short_p)
			for surv_p in (pf["ships"] as Array):
				BuPersType.award_post_battle_officer_growth(self, surv_p as Dictionary, won, true, enc_sys_name, opp_short_p, str(pf.get("faction", player_faction)))
	var auto_nem_id := ""
	var auto_nem_wiped := false
	for hf_item in h_flts:
		var hf: Dictionary = hf_item
		var hf_adm_raw = hf.get("admiral", {})
		var hf_adm_d: Dictionary = hf_adm_raw as Dictionary if typeof(hf_adm_raw) == TYPE_DICTIONARY else {}
		var hf_is_nem := bool(hf_adm_d.get("is_nemesis", false))
		if hf_is_nem and auto_nem_id == "":
			auto_nem_id = str(hf_adm_d.get("nemesis_id", hf_adm_d.get("id", "")))
		var h_res := _damage_fleet_auto(hf, h_sev, true)
		h_lost.append_array(h_res["lost"] as Array)
		h_lost_classes.append_array(h_res.get("lost_classes", []) as Array)
		h_lost_templates.append_array(h_res.get("lost_templates", []) as Array)
		if (hf["ships"] as Array).is_empty():
			if hf_is_nem:
				auto_nem_wiped = true
			_handle_fleet_wiped_admiral(hf)
			fleets.erase(str(hf["id"]))
		else:
			h_surv += (hf["ships"] as Array).size()
			BuPersType.record_fleet_admiral_battle(self, hf, not won, enc_sys_name, opp_short_h)
			for surv_h in (hf["ships"] as Array):
				BuPersType.award_post_battle_officer_growth(self, surv_h as Dictionary, not won, false, enc_sys_name, opp_short_h, str(hf.get("faction", "")))
	invalidate_fleet_cache()
	BuShipsType.cleanup_orphaned_jobs(self)
	if not p_flts.is_empty() and p_surv == 0:
		won = false
	elif (enc_kind == "fleet" or enc_kind == "skirmish") and h_surv == 0:
		won = true
	if enc_kind != "skirmish":
		if won:
			for fid in hf_ids:
				if fleets.has(fid):
					_retreat_fleet(fleets[fid], str(enc["system_id"]))
		else:
			for fid in pf_ids:
				if fleets.has(fid):
					_retreat_fleet(fleets[fid], str(enc["system_id"]))
	var extra_note := ""
	if enc_kind == "skirmish":
		extra_note = GunboatDiplomacyType.apply_skirmish_aftermath(self, enc, won, p_lost_classes, h_lost_classes, p_flts, h_flts)
	elif enc_kind == "convoy_ambush":
		var c_surv := won if str(enc.get("convoy_side", "hostile")) == "friendly" else (not won)
		extra_note = LogisticsConvoysType.resolve_convoy_after_battle(self, enc, c_surv)
	elif enc_kind == "pirate_base" and won:
		extra_note = FrontierOpsType.resolve_pirate_base_destroyed(self, str(enc["system_id"]), player_faction)
	elif won:
		var sys_ow := str((systems.get(str(enc["system_id"]), {}) as Dictionary).get("owner", ""))
		if sys_ow == str(enc.get("hostile_faction", "")):
			OniSystemType.notify_trojan_capture(self, sys_ow)
	if won and (str(enc.get("hostile_faction", "")) == "pirates" or enc_kind == "pirate_base"):
		MinorPolitiesType.notify_event(self, player_faction, "clear_pirates")
	if won and str(enc.get("hostile_faction", "")) == "solarian":
		SolarianCrisisType.on_sln_fleet_defeated(self)
	if is_q_ambush:
		var bounty_cr := mini(260, maxi(65, h_lost.size() * 65)) if won else 0
		if won and bounty_cr > 0:
			var p_emp_q: Dictionary = empires[player_faction]
			p_emp_q["treasury"] = float(p_emp_q.get("treasury", 0.0)) + float(bounty_cr)
			extra_note += " Q-Ship ambush sprung! +%d Cr raider prize bounty." % bounty_cr
			add_log("Q-SHIP AMBUSH: Disguised Q-Ship sprang ambush in %s — +%d Cr prize bounty awarded." % [enc_sys_name, bounty_cr], "econ")
		var q_nm := str((p_flts[0] as Dictionary).get("name", "Q-Ship")) if not p_flts.is_empty() else "Q-Ship"
		var r_nm := str((h_flts[0] as Dictionary).get("name", "Raider")) if not h_flts.is_empty() else "Raider"
		ConvoyWarfareType.record_qship_ambush(self, str(enc["system_id"]), q_nm, r_nm, enc_hf_fac, won, float(bounty_cr))
	# Build 414 (Packet 15): Small surrender/prize-capture chance on decisive fleet auto-resolve wins (manual play remains more rewarding).
	var prizes_captured: int = 0
	if won and roll >= 1.55 and enc_kind == "fleet" and not h_lost_templates.is_empty() and p_surv > 0 and rng.randf() < 0.15:
		var recv_flt: Dictionary = {}
		for pf_cand in p_flts:
			var pf_c: Dictionary = pf_cand as Dictionary
			if fleets.has(str(pf_c.get("id", ""))) and not (pf_c.get("ships", []) as Array).is_empty():
				recv_flt = pf_c
				break
		if not recv_flt.is_empty():
			var prize: Dictionary = (h_lost_templates[rng.randi_range(0, h_lost_templates.size() - 1)] as Dictionary).duplicate(true)
			var base_nm: String = str(prize.get("name", "Captured Vessel"))
			if not base_nm.ends_with(" [Prize]"):
				prize["name"] = "%s [Prize]" % base_nm
			prize["uid"] = "prize_%d_%d" % [int(floor(day_float)), rng.randi_range(1000, 9999)]
			prize["hull_pct"] = rng.randf_range(22.0, 38.0)
			prize["crew_pct"] = 50.0
			prize["mag_pct"] = minf(float(prize.get("mag_pct", 30.0)), 30.0)
			prize["cm_pct"] = minf(float(prize.get("cm_pct", 30.0)), 30.0)
			prize["prize"] = true
			prize["mothballed"] = false
			(recv_flt["ships"] as Array).append(prize)
			prizes_captured = 1
			extra_note += " Captured enemy prize %s!" % str(prize["name"])
			add_log("PRIZE CAPTURED: Surviving crew of %s struck their colors in %s and were secured by %s." % [
				str(prize["name"]), enc_sys_name, str(recv_flt.get("name", "Friendly Fleet"))], "battle")

	var emp: Dictionary = empires[player_faction]
	var prev_appr := float(emp.get("approval", 60.0))
	var hf_fac := str(enc.get("hostile_faction", ""))
	DomesticFactionsType.on_battle_outcome(self, player_faction, won, p_lost.size(), hf_fac, prizes_captured)
	if PLAYABLE_FACTIONS.has(hf_fac):
		DomesticFactionsType.on_battle_outcome(self, hf_fac, not won, h_lost.size(), player_faction, 0)
	var auto_surv_ships: Array = []
	var auto_hero_ships: Array = []
	for pf_s in p_flts:
		for sh_s in ((pf_s as Dictionary).get("ships", []) as Array):
			var sd_s: Dictionary = sh_s
			auto_surv_ships.append(sd_s)
			if float(sd_s.get("hull_pct", 100.0)) < 30.0:
				auto_hero_ships.append(sd_s)
	var auto_flag_name: String = str((auto_surv_ships[0] as Dictionary).get("name", "")) if not auto_surv_ships.is_empty() else ""
	SpotlightChronicleType.on_battle_resolved(self, str(enc["system_name"]), hf_fac, won, auto_surv_ships, auto_hero_ships, {
		"mode": "Auto",
		"p_lost": p_lost.size(),
		"h_lost": h_lost.size(),
		"prizes": prizes_captured,
		"flagship": auto_flag_name,
		"hostile_nemesis_id": auto_nem_id,
		"nemesis_fleet_wiped": auto_nem_wiped,
		"nemesis_captured": (prizes_captured > 0 and auto_nem_wiped),
	})
	GalacticEventsType.on_battle_resolved(self, str(enc.get("system_id", "")), hf_fac, won, {
		"mode": "Auto",
		"encounter_kind": enc_kind,
		"p_lost": p_lost.size(),
		"h_lost": h_lost.size(),
		"hostile_power": hp,
		"prizes": prizes_captured,
	})
	var appr_delta := float(emp.get("approval", 60.0)) - prev_appr
	var outcome_txt := "VICTORY" if won else "DEFEAT"
	var summary := "Battle of %s (Auto-Resolve): %s! Friendly lost %d, Enemy lost %d.%s (Gov Approval %+.0f%%)." % [
		str(enc["system_name"]), outcome_txt, p_lost.size(), h_lost.size(), extra_note, appr_delta]
	add_log(summary, "battle")
	record_naval_history("battle_win" if won else "battle_loss", "Battle of %s — %s" % [str(enc["system_name"]), outcome_txt], "Auto-resolved: lost %d friendly, destroyed %d hostile.%s" % [p_lost.size(), h_lost.size(), extra_note], {"won": won, "p_lost": p_lost.size(), "h_lost": h_lost.size(), "prizes": prizes_captured, "system": str(enc["system_name"])})
	_dispatch_post_battle_couriers(pf_ids, hf_ids)
	save_to_disk()
	return {"outcome": "won" if won else "lost", "summary": summary, "p_lost": p_lost, "h_lost": h_lost}


# Apply real tactical battle outcome back into the living strategic fleets (supports multi-fleet battles)!
func apply_tactical_result(enc: Dictionary, result: Dictionary) -> String:
	var enc_d := enc.duplicate(true)
	pending_encounter.clear()
	if str(enc_d.get("encounter_kind", "fleet")) == "flashpoint":
		return FlashpointOpsType.resolve_tactical_outcome(self, enc_d, str(result.get("outcome", "lost")) == "won", result)
	var pf_ids := _encounter_fleet_ids(enc_d, "player_fleet_ids", "player_fleet_id")
	var hf_ids := _encounter_fleet_ids(enc_d, "hostile_fleet_ids", "hostile_fleet_id")
	var p_status: Dictionary = result.get("friendly_status", {})
	var h_status: Dictionary = result.get("hostile_status", {})
	var p_lost := 0
	var h_lost := 0
	var p_lost_classes: Array = []
	var h_lost_classes: Array = []
	for pf_id in pf_ids:
		var pf: Dictionary = fleets.get(pf_id, {})
		if pf.is_empty():
			continue
		FleetSyncType.cancel_fleet_sync(pf)
		var pf_adm_b := BuPersType.admiral_bonuses_for_fleet(pf)
		var pf_cas_mult := float(pf_adm_b.get("casualty_mult", 1.0))
		var updated_p: Array = []
		var p_won_chk: bool = str(result.get("outcome", "lost")) == "won"
		for sh in (pf["ships"] as Array):
			var uid := str(sh["uid"])
			if p_status.has(uid):
				var st: Dictionary = p_status[uid]
				var m_state: String = str(st.get("mutiny_state", ""))
				var m_escaped: bool = bool(st.get("mutiny_escaped", false))
				var m_retaken: bool = bool(st.get("mutiny_retaken", false))
				var mutiny_recovered: bool = m_retaken or (m_state != "" and p_won_chk and (bool(st.get("alive", false)) or bool(st.get("struck", false))))
				if m_escaped:
					p_lost += 1
					var lcid_m: String = str(sh.get("class_id", ""))
					p_lost_classes.append(lcid_m)
					if lcid_m != "":
						var lh_m: Array = pf.get("lost_hulls", []) as Array
						lh_m.append(lcid_m)
						if lh_m.size() > 24:
							lh_m = lh_m.slice(lh_m.size() - 24, lh_m.size())
						pf["lost_hulls"] = lh_m
					HighCommandType.handle_flagship_destroyed(self, pf, uid, str(sh["name"]))
					sh["hull_pct"] = clampf(float(st.get("hull_pct", 65.0)), 15.0, 100.0)
					OfficerMoraleType.handle_escaped_mutineer(self, sh, str(enc_d.get("system_id", "")))
				elif bool(st.get("alive", false)) or bool(st.get("withdrawn", false)) or mutiny_recovered:
					sh["hull_pct"] = clampf(float(st.get("hull_pct", 100.0)), 5.0, 100.0)
					sh["mag_pct"] = clampf(float(st.get("mag_pct", 100.0)), 0.0, 100.0)
					sh["cm_pct"] = clampf(float(st.get("cm_pct", 100.0)), 0.0, 100.0)
					if st.has("missile_stocks") and typeof(st["missile_stocks"]) == TYPE_DICTIONARY:
						var cap_f := BuLogType.ship_magazine_capacity(self, sh)
						sh["ordnance"] = MissileTypesType.sanitize_stocks(st["missile_stocks"] as Dictionary, cap_f)
					if st.has("lac_wings") and typeof(st["lac_wings"]) == TYPE_ARRAY:
						sh["lac_wings"] = (st["lac_wings"] as Array).duplicate(true)
					_sync_post_battle_staff(sh, st, true, pf_cas_mult)
					if not bool(sh.get("shakedown_done", true)):
						sh["shakedown_done"] = true
						sh["shakedown_days"] = SHAKEDOWN_TARGET_DAYS
						add_log("BAPTISM OF FIRE: %s completed combat shakedown and is now fully battle-seasoned!" % str(sh["name"]), "info")
					if m_state != "" or m_retaken:
						OfficerMoraleType.record_mutiny_case(self, player_faction, pf_id, sh, m_state)
					updated_p.append(sh)
				else:
					p_lost += 1
					var lcid_p: String = str(sh.get("class_id", ""))
					p_lost_classes.append(lcid_p)
					if lcid_p != "":
						var lh_p: Array = pf.get("lost_hulls", []) as Array
						lh_p.append(lcid_p)
						if lh_p.size() > 24:
							lh_p = lh_p.slice(lh_p.size() - 24, lh_p.size())
						pf["lost_hulls"] = lh_p
					HighCommandType.handle_flagship_destroyed(self, pf, uid, str(sh["name"]))
					var hf_captor: String = str(enc_d.get("hostile_faction", ""))
					if not p_won_chk and PLAYABLE_FACTIONS.has(hf_captor) and rng.randf() < 0.45:
						var cap_p_v = sh.get("captain", {})
						if typeof(cap_p_v) == TYPE_DICTIONARY and not (cap_p_v as Dictionary).is_empty() and str((cap_p_v as Dictionary).get("casualty", "")) != "kia":
							_record_pow_capture(cap_p_v as Dictionary, "CO", player_faction, hf_captor, str(sh["name"]))
			else:
				updated_p.append(sh)
		pf["ships"] = updated_p
		if updated_p.is_empty():
			_handle_fleet_wiped_admiral(pf)
			fleets.erase(pf_id)
	var won := str(result.get("outcome", "lost")) == "won"
	var tac_sys_name := str(enc_d.get("system_name", "Deep Space"))
	var tac_hf_fac := str(enc_d.get("hostile_faction", ""))
	var tac_opp_p := str((FACTION_DEFS.get(tac_hf_fac, {}) as Dictionary).get("short", tac_hf_fac.capitalize())) if tac_hf_fac != "" else "Hostiles"
	var tac_opp_h := str((FACTION_DEFS.get(player_faction, {}) as Dictionary).get("short", player_faction.capitalize()))
	var player_promo_events: Array = []
	for pf_id_xp in pf_ids:
		if fleets.has(pf_id_xp):
			var pf_xp: Dictionary = fleets[pf_id_xp]
			BuPersType.record_fleet_admiral_battle(self, pf_xp, won, tac_sys_name, tac_opp_p)
			for sh_xp in (pf_xp.get("ships", []) as Array):
				var ev_arr: Array = BuPersType.award_post_battle_officer_growth(self, sh_xp as Dictionary, won, true, tac_sys_name, tac_opp_p, str(pf_xp.get("faction", player_faction)))
				for ev_s in ev_arr:
					player_promo_events.append(str(ev_s))
	var dest_pf: Dictionary = {}
	for pf_id2 in pf_ids:
		if fleets.has(pf_id2):
			dest_pf = fleets[pf_id2]
			break
	var can_claim_prizes := won and (not dest_pf.is_empty())
	var enemy_fleets_left := 0
	var wiped_names := PackedStringArray()
	var captured_prizes: Array = []
	var tac_nem_id := ""
	var tac_nem_wiped := false
	for hf_id in hf_ids:
		var hf: Dictionary = fleets.get(hf_id, {})
		if hf.is_empty():
			continue
		var hf_name := str(hf.get("name", "Hostile Fleet"))
		var hf_adm_b := BuPersType.admiral_bonuses_for_fleet(hf)
		var hf_cas_mult := float(hf_adm_b.get("casualty_mult", 1.0))
		var updated_h: Array = []
		for sh in (hf["ships"] as Array):
			var uid := str(sh["uid"])
			if h_status.has(uid):
				var st: Dictionary = h_status[uid]
				if bool(st.get("captured", false)) and str(st.get("captured_by", "")) == "friendly":
					if can_claim_prizes:
						# Build 115/117: Captured Prize Ship transfers into the player's victorious surviving fleet!
						var p_pref := str((FACTION_DEFS.get(player_faction, FACTION_DEFS["manticore"]) as Dictionary)["prefix"])
						var clean_n := str(sh["name"]).replace("PNS ", "").replace("SMS ", "").replace("SCS ", "").replace("CRS ", "").replace("HMS ", "").replace("INS ", "").replace(" [Prize]", "").strip_edges()
						var prize_rec := {
							"uid": "ship_%d" % next_ship_uid,
							"name": "%s %s [Prize]" % [p_pref, clean_n],
							"class_id": str(sh["class_id"]),
							"hull_pct": clampf(float(st.get("hull_pct", 30.0)), 10.0, 100.0),
							"mag_pct": clampf(float(st.get("mag_pct", 25.0)), 0.0, 100.0),
							"cm_pct": clampf(float(st.get("cm_pct", 25.0)), 0.0, 100.0),
							"crew_pct": 55.0,
							"impeller_damage": 0,
							"kills": 0,
							"prize": true,
							"orig_faction": str(enc_d.get("hostile_faction", "haven")),
						}
						next_ship_uid += 1
						if sh.has("tech_levels") and typeof(sh["tech_levels"]) == TYPE_DICTIONARY:
							prize_rec["tech_levels"] = (sh["tech_levels"] as Dictionary).duplicate(true)
						if st.has("missile_stocks") and typeof(st["missile_stocks"]) == TYPE_DICTIONARY:
							var cap_pr := BuLogType.ship_magazine_capacity(self, prize_rec)
							prize_rec["ordnance"] = MissileTypesType.sanitize_stocks(st["missile_stocks"] as Dictionary, cap_pr)
						else:
							BuLogType.ensure_ship_ordnance(self, prize_rec, player_faction)
						BuPersType.ensure_ship_staffing(self, prize_rec, player_faction)
						captured_prizes.append(prize_rec)
						var e_cap_v = sh.get("captain", {})
						var e_orig_f: String = str(enc_d.get("hostile_faction", "haven"))
						if PLAYABLE_FACTIONS.has(e_orig_f) and typeof(e_cap_v) == TYPE_DICTIONARY and not (e_cap_v as Dictionary).is_empty():
							_record_pow_capture(e_cap_v as Dictionary, "CO", e_orig_f, player_faction, str(sh["name"]))
						h_lost += 1
					else:
						# Player did not hold the field (defeat/retreat/wipeout) — enemy reclaims stricken hull
						sh["hull_pct"] = clampf(float(st.get("hull_pct", 30.0)), 5.0, 100.0)
						sh["mag_pct"] = clampf(float(st.get("mag_pct", 25.0)), 0.0, 100.0)
						sh["cm_pct"] = clampf(float(st.get("cm_pct", 25.0)), 0.0, 100.0)
						if st.has("missile_stocks") and typeof(st["missile_stocks"]) == TYPE_DICTIONARY:
							var cap_rec := BuLogType.ship_magazine_capacity(self, sh)
							sh["ordnance"] = MissileTypesType.sanitize_stocks(st["missile_stocks"] as Dictionary, cap_rec)
						_sync_post_battle_staff(sh, st, false, hf_cas_mult)
						updated_h.append(sh)
				elif bool(st.get("alive", false)) or bool(st.get("withdrawn", false)):
					sh["hull_pct"] = clampf(float(st.get("hull_pct", 100.0)), 5.0, 100.0)
					sh["mag_pct"] = clampf(float(st.get("mag_pct", 100.0)), 0.0, 100.0)
					sh["cm_pct"] = clampf(float(st.get("cm_pct", 100.0)), 0.0, 100.0)
					if st.has("missile_stocks") and typeof(st["missile_stocks"]) == TYPE_DICTIONARY:
						var cap_h := BuLogType.ship_magazine_capacity(self, sh)
						sh["ordnance"] = MissileTypesType.sanitize_stocks(st["missile_stocks"] as Dictionary, cap_h)
					if st.has("lac_wings") and typeof(st["lac_wings"]) == TYPE_ARRAY:
						sh["lac_wings"] = (st["lac_wings"] as Array).duplicate(true)
					_sync_post_battle_staff(sh, st, false, hf_cas_mult)
					if not bool(sh.get("shakedown_done", true)):
						sh["shakedown_done"] = true
						sh["shakedown_days"] = SHAKEDOWN_TARGET_DAYS
					updated_h.append(sh)
				else:
					h_lost += 1
					h_lost_classes.append(str(sh.get("class_id", "")))
			else:
				updated_h.append(sh)
		var thf_adm_raw = hf.get("admiral", {})
		var thf_adm_d: Dictionary = thf_adm_raw as Dictionary if typeof(thf_adm_raw) == TYPE_DICTIONARY else {}
		var thf_is_nem := bool(thf_adm_d.get("is_nemesis", false))
		if thf_is_nem and tac_nem_id == "":
			tac_nem_id = str(thf_adm_d.get("nemesis_id", thf_adm_d.get("id", "")))
		hf["ships"] = updated_h
		if updated_h.is_empty():
			if thf_is_nem:
				tac_nem_wiped = true
			_handle_fleet_wiped_admiral(hf)
			fleets.erase(hf_id)
			wiped_names.append(hf_name)
		else:
			enemy_fleets_left += 1
			BuPersType.record_fleet_admiral_battle(self, hf, not won, tac_sys_name, tac_opp_h)
			for sh_hxp in updated_h:
				BuPersType.award_post_battle_officer_growth(self, sh_hxp as Dictionary, not won, false, tac_sys_name, tac_opp_h, str(hf.get("faction", "")))
	BuShipsType.cleanup_orphaned_jobs(self)
	var prize_note := ""
	if not captured_prizes.is_empty() and not dest_pf.is_empty():
		var p_arr: Array = dest_pf["ships"]
		var p_n_list := PackedStringArray()
		for pr in captured_prizes:
			p_arr.append(pr)
			p_n_list.append(str((pr as Dictionary)["name"]))
		dest_pf["ships"] = p_arr
		prize_note = " CAPTURED PRIZE(S): %s joined %s!" % [", ".join(p_n_list), str(dest_pf["name"])]
		add_log("PRIZE CAPTURED: Marines seized %s — escorted into %s (+%.1f%% Gov Approval)!" % [
			", ".join(p_n_list), str(dest_pf["name"]), float(captured_prizes.size()) * 3.5], "econ")
		# Build 412 (Packet 13): Capture-for-Intel on war-fleet flagships/couriers grants 60d enemy fleet route reveal in 4X.
		var hf_fac_ci: String = str(enc_d.get("hostile_faction", ""))
		if hf_fac_ci != "" and hf_fac_ci != "pirates":
			var cur_until: float = float(captured_intel_reveal_until.get(hf_fac_ci, 0.0))
			captured_intel_reveal_until[hf_fac_ci] = maxf(cur_until, float(day_float) + 60.0)
			prize_note += " CAPTURE-FOR-INTEL: Decrypted astrogation & fleet routes for %s revealed for 60 days!" % hf_fac_ci.capitalize()
			add_log("CAPTURE-FOR-INTEL: Boarding parties recovered encrypted dispatch logs from %s — %s fleet routes revealed for 60 days!" % [", ".join(p_n_list), hf_fac_ci.capitalize()], "intel")
		if str(enc_d.get("hostile_faction", "")) == "pirates":
			for pr_i in captured_prizes:
				var pr_d: Dictionary = pr_i as Dictionary
				prize_note += PirateOpsType.on_pirate_ship_captured(self, str(pr_d.get("name", "Pirate Raider")), str(enc_d.get("system_id", "")))
	var enc_sid: String = str(enc_d.get("system_id", ""))
	var enc_kind := str(enc_d.get("encounter_kind", "fleet"))
	if enc_kind != "skirmish":
		if won:
			for hf_id in hf_ids:
				if fleets.has(hf_id) and enc_sid != "":
					_retreat_fleet(fleets[hf_id], enc_sid)
		else:
			for pf_id in pf_ids:
				if fleets.has(pf_id) and enc_sid != "":
					_retreat_fleet(fleets[pf_id], enc_sid)
	var special_note := ""
	var pirate_cleared := false
	if enc_kind == "skirmish":
		var p_flts_sk: Array = []
		for pf_id_sk in pf_ids:
			if fleets.has(pf_id_sk):
				p_flts_sk.append(fleets[pf_id_sk])
		var h_flts_sk: Array = []
		for hf_id_sk in hf_ids:
			if fleets.has(hf_id_sk):
				h_flts_sk.append(fleets[hf_id_sk])
		special_note = GunboatDiplomacyType.apply_skirmish_aftermath(self, enc_d, won, p_lost_classes, h_lost_classes, p_flts_sk, h_flts_sk)
	elif enc_kind == "convoy_ambush":
		var c_side := str(enc_d.get("convoy_side", "hostile"))
		var status_map: Dictionary = p_status if c_side == "friendly" else h_status
		var c_surv := false
		for csh in (enc_d.get("convoy_ships", []) as Array):
			var cuid := str((csh as Dictionary).get("uid", ""))
			if status_map.has(cuid):
				var cst: Dictionary = status_map[cuid]
				if bool(cst.get("alive", false)) or bool(cst.get("withdrawn", false)):
					c_surv = true
		special_note = LogisticsConvoysType.resolve_convoy_after_battle(self, enc_d, c_surv)
	elif enc_kind == "pirate_base":
		var st_uid := str(enc_d.get("station_uid", ""))
		var base_killed := won
		if st_uid != "" and h_status.has(st_uid):
			var bst: Dictionary = h_status[st_uid]
			base_killed = bool(bst.get("captured", false)) or ((not bool(bst.get("alive", false))) and (not bool(bst.get("withdrawn", false))))
		if base_killed and enc_sid != "":
			special_note = FrontierOpsType.resolve_pirate_base_destroyed(self, enc_sid, player_faction)
			pirate_cleared = true
	elif won:
		var sys_ow2 := str((systems.get(enc_sid, {}) as Dictionary).get("owner", ""))
		if sys_ow2 == str(enc_d.get("hostile_faction", "")):
			OniSystemType.notify_trojan_capture(self, sys_ow2)
	if pirate_cleared or (won and str(enc_d.get("hostile_faction", "")) == "pirates"):
		MinorPolitiesType.notify_event(self, player_faction, "clear_pirates")
	if won and str(enc_d.get("hostile_faction", "")) == "solarian":
		SolarianCrisisType.on_sln_fleet_defeated(self)
	if bool(enc_d.get("qship_ambush", false)):
		var q_bounty_t := mini(260, maxi(65, h_lost * 65)) if won else 0
		if won and q_bounty_t > 0:
			var p_emp_qt: Dictionary = empires[player_faction]
			p_emp_qt["treasury"] = float(p_emp_qt.get("treasury", 0.0)) + float(q_bounty_t)
			special_note += " Q-Ship ambush sprung! +%d Cr raider prize bounty." % q_bounty_t
			add_log("Q-SHIP AMBUSH: Disguised Q-Ship sprang ambush in %s — +%d Cr prize bounty awarded." % [tac_sys_name, q_bounty_t], "econ")
		var q_fname_t := str(dest_pf.get("name", "Q-Ship")) if not dest_pf.is_empty() else "Q-Ship"
		var r_fname_t := str((fleets.get(str(enc_d.get("hostile_fleet_id", "")), {}) as Dictionary).get("name", "Raider"))
		ConvoyWarfareType.record_qship_ambush(self, str(enc_d.get("system_id", "")), q_fname_t, r_fname_t, tac_hf_fac, won, float(q_bounty_t))
	var sat_losses: int = int(result.get("system_sats_lost", 0))
	if sat_losses > 0:
		special_note += BattleCarryoverType.apply_post_battle_satellite_losses(self, str(enc_d.get("system_id", "")), sat_losses)
	# Build 204: Persist surviving/newly laid tactical minefields onto the star system
	var sid_mf: String = str(enc_d.get("system_id", ""))
	if systems.has(sid_mf) and result.has("remaining_minefields"):
		var sys_mf: Dictionary = systems[sid_mf]
		var rem_mfs: Array = result.get("remaining_minefields", []) as Array
		sys_mf["minefields"] = rem_mfs.duplicate(true)
		if not rem_mfs.is_empty():
			special_note += " %d active minefield%s remain in %s." % [rem_mfs.size(), "" if rem_mfs.size() == 1 else "s", str(sys_mf["name"])]
	# Build 411 (Packet 12): Persist suppressed/destroyed or captured Orbital Forts to 4X system defense tier.
	if systems.has(sid_mf) and result.has("fort_outcomes"):
		var sys_ft: Dictionary = systems[sid_mf]
		var fort_outs: Array = result.get("fort_outcomes", []) as Array
		var cur_ftier: int = int(sys_ft.get("fort_tier", 0))
		for fo_raw in fort_outs:
			if typeof(fo_raw) != TYPE_DICTIONARY:
				continue
			var fo: Dictionary = fo_raw as Dictionary
			var fname_o: String = str(fo.get("name", "Orbital Fort"))
			if bool(fo.get("captured", false)):
				if cur_ftier > 0:
					cur_ftier = maxi(0, cur_ftier - 1)
					sys_ft["fort_tier"] = cur_ftier
				special_note += " %s boarded & captured in %s!" % [fname_o, str(sys_ft["name"])]
				add_log("ORBITAL FORT CAPTURED: Marines seized %s in %s!" % [fname_o, str(sys_ft["name"])], "combat")
			elif bool(fo.get("suppressed", false)):
				if cur_ftier > 0:
					cur_ftier = maxi(0, cur_ftier - 1)
					sys_ft["fort_tier"] = cur_ftier
				special_note += " %s suppressed in %s (Fort Tier -> T%d)." % [fname_o, str(sys_ft["name"]), cur_ftier]
				add_log("ORBITAL FORT SUPPRESSED: %s knocked offline in %s (Fort Tier -> T%d)." % [fname_o, str(sys_ft["name"]), cur_ftier], "combat")
	var emp: Dictionary = empires[player_faction]
	var prev_appr := float(emp.get("approval", 60.0))
	var hf_fac2 := str(enc_d.get("hostile_faction", ""))
	DomesticFactionsType.on_battle_outcome(self, player_faction, won, p_lost, hf_fac2, captured_prizes.size())
	if PLAYABLE_FACTIONS.has(hf_fac2):
		DomesticFactionsType.on_battle_outcome(self, hf_fac2, not won, h_lost, player_faction, 0)
	var tac_surv_ships: Array = []
	var tac_hero_ships: Array = []
	for pf_id_c in pf_ids:
		if fleets.has(pf_id_c):
			for sh_c in ((fleets[pf_id_c] as Dictionary).get("ships", []) as Array):
				var sd_c: Dictionary = sh_c
				tac_surv_ships.append(sd_c)
				if float(sd_c.get("hull_pct", 100.0)) < 30.0:
					tac_hero_ships.append(sd_c)
	var aar_summary: Dictionary = result.get("aar_summary", {}) as Dictionary
	var aar_medals: Array = aar_summary.get("medals", []) as Array
	if not aar_medals.is_empty():
		var award_date: String = date_string()
		for m_item in aar_medals:
			if typeof(m_item) != TYPE_DICTIONARY:
				continue
			var m: Dictionary = m_item
			var m_uid: String = str(m.get("ship_uid", ""))
			var m_role: String = str(m.get("role", "CO"))
			var m_entry: Dictionary = {
				"id": str(m.get("id", "")),
				"name": str(m.get("name", "Citation")),
				"short": str(m.get("short", "CIT")),
				"reason": str(m.get("reason", "")),
				"date": award_date,
				"system": tac_sys_name,
			}
			for s_item in tac_surv_ships:
				if typeof(s_item) != TYPE_DICTIONARY:
					continue
				var sh: Dictionary = s_item
				if str(sh.get("uid", "")) != m_uid:
					continue
				var target_off: Dictionary = {}
				if m_role == "CO":
					target_off = sh.get("captain", {}) as Dictionary
				else:
					var sh_offs: Dictionary = sh.get("officers", {}) as Dictionary
					if sh_offs.has(m_role) and typeof(sh_offs[m_role]) == TYPE_DICTIONARY:
						target_off = sh_offs[m_role] as Dictionary
				if not target_off.is_empty():
					if not target_off.has("medals") or typeof(target_off["medals"]) != TYPE_ARRAY:
						target_off["medals"] = []
					var m_list: Array = target_off["medals"]
					var dup := false
					for ex in m_list:
						if typeof(ex) == TYPE_DICTIONARY and str((ex as Dictionary).get("id", "")) == str(m_entry["id"]) and str((ex as Dictionary).get("date", "")) == award_date:
							dup = true
							break
					if not dup:
						m_list.append(m_entry)
				break
	var tac_flag_name: String = str((tac_surv_ships[0] as Dictionary).get("name", "")) if not tac_surv_ships.is_empty() else ""
	SpotlightChronicleType.on_battle_resolved(self, tac_sys_name, hf_fac2, won, tac_surv_ships, tac_hero_ships, {
		"mode": "Tactical",
		"p_lost": p_lost,
		"h_lost": h_lost,
		"prizes": captured_prizes.size(),
		"flagship": tac_flag_name,
		"aar_summary": aar_summary,
		"hostile_nemesis_id": tac_nem_id,
		"nemesis_fleet_wiped": tac_nem_wiped,
		"nemesis_captured": (not captured_prizes.is_empty() and tac_nem_wiped),
	})
	GalacticEventsType.on_battle_resolved(self, str(enc_d.get("system_id", "")), hf_fac2, won, {
		"mode": "Tactical",
		"encounter_kind": str(enc_d.get("encounter_kind", "fleet")),
		"p_lost": p_lost,
		"h_lost": h_lost,
		"hostile_power": float(enc_d.get("hostile_power", 0.0)),
		"prizes": captured_prizes.size(),
	})
	var appr_delta := float(emp.get("approval", 60.0)) - prev_appr
	var wipe_note := ""
	if not wiped_names.is_empty():
		wipe_note = " %s wiped out!" % ", ".join(wiped_names)
	# Build 242: Campaign post-battle debrief (salvage spares, veteran promotions, estimated drydock repair)
	var salvage_note := ""
	if won and h_lost > 0:
		var salv_spares: int = h_lost * 14
		emp["spares"] = int(emp.get("spares", 0)) + salv_spares
		salvage_note = " Salvage: +%d spares." % salv_spares
	var promo_note := ""
	if not player_promo_events.is_empty():
		promo_note = " %d crew/officer promotion%s!" % [player_promo_events.size(), "" if player_promo_events.size() == 1 else "s"]
	var medal_note := ""
	if not aar_medals.is_empty():
		medal_note = " %d medal%s awarded." % [aar_medals.size(), "" if aar_medals.size() == 1 else "s"]
	var damaged_hulls := 0
	var est_rep_spares := 0
	for surv_s in tac_surv_ships:
		var s_hp: float = float((surv_s as Dictionary).get("hull_pct", 100.0))
		if s_hp < 98.0:
			damaged_hulls += 1
			est_rep_spares += maxi(2, roundi((100.0 - s_hp) * 0.45))
	var repair_note := ""
	if damaged_hulls > 0:
		repair_note = " Repairs: %d hull%s (~%d spares)." % [damaged_hulls, "" if damaged_hulls == 1 else "s", est_rep_spares]
	var msg := "Battle of %s (Commanded): %s! Friendly lost %d, Enemy lost %d.%s%s%s%s%s%s%s (Gov Approval %+.0f%%)" % [
		tac_sys_name, "VICTORY" if won else "DEFEAT", p_lost, h_lost, wipe_note, prize_note, salvage_note, promo_note, medal_note, repair_note, special_note, appr_delta]
	add_log(msg, "battle")
	record_naval_history("battle_win" if won else "battle_loss", "Battle of %s — %s" % [tac_sys_name, "VICTORY" if won else "DEFEAT"], "Commanded: lost %d friendly, destroyed %d hostile.%s%s%s%s%s%s%s" % [p_lost, h_lost, wipe_note, prize_note, salvage_note, promo_note, medal_note, repair_note, special_note], {"won": won, "p_lost": p_lost, "h_lost": h_lost, "prizes": captured_prizes.size(), "promotions": player_promo_events.size(), "medals_awarded": aar_medals.size(), "system": tac_sys_name})
	_dispatch_post_battle_couriers(pf_ids, hf_ids)
	invalidate_fleet_cache()
	save_to_disk()
	return msg


# Build 131: Spawn physical interceptable resupply dispatch boats for surviving fleets needing replenishment.
func _dispatch_post_battle_couriers(pf_ids: Array, hf_ids: Array) -> void:
	var all_ids: Array = []
	for pid in pf_ids:
		all_ids.append(str(pid))
	for hid in hf_ids:
		all_ids.append(str(hid))
	for flt_id_i in all_ids:
		var flt_id: String = str(flt_id_i)
		if not fleets.has(flt_id):
			continue
		var flt: Dictionary = fleets[flt_id]
		var fid: String = str(flt.get("faction", ""))
		if empires.has(fid):
			LogisticsConvoysType.dispatch_post_battle_courier(self, fid, flt_id)


func _handle_fleet_wiped_admiral(flt: Dictionary) -> void:
	var raw_adm = flt.get("admiral", {})
	if typeof(raw_adm) != TYPE_DICTIONARY or (raw_adm as Dictionary).is_empty():
		flt["admiral"] = {}
		return
	var adm: Dictionary = (raw_adm as Dictionary).duplicate(true)
	var fid := str(flt.get("faction", ""))
	if empires.has(fid):
		var cap_sys := BuPersType.capital_of(self, fid)
		BuPersType.build_admiral_doctrine(adm)
		adm["casualty"] = "wia"
		adm["wia_months"] = 4
		adm["location_sys_id"] = cap_sys
		var bp := BuPersType.ensure_empire_bupers(self, fid)
		(bp["officer_pool"] as Array).append(adm)
		if fid == player_faction:
			var cap_n := str((systems.get(cap_sys, {}) as Dictionary).get("name", cap_sys))
			add_log("ADMIRALTY ALERT: %s was wiped out — RADM %s evacuated via escape pod WIA (4 mo recovery at %s)!" % [
				str(flt.get("name", "Fleet")), str(adm.get("name", "Admiral")), cap_n], "alert")
	flt["admiral"] = {}


func _sync_post_battle_staff(strat_ship: Dictionary, tac_st: Dictionary, is_player_ship: bool, casualty_mult: float = 1.0) -> void:
	var c_mult := clampf(casualty_mult, 0.25, 1.0)
	if tac_st.has("crew_pct"):
		var prev_crew := clampf(float(strat_ship.get("crew_pct", 100.0)), 15.0, 100.0)
		var raw_crew := clampf(float(tac_st["crew_pct"]), 15.0, 100.0)
		if c_mult < 0.999 and raw_crew < prev_crew:
			raw_crew = clampf(prev_crew - (prev_crew - raw_crew) * c_mult, 15.0, 100.0)
		strat_ship["crew_pct"] = raw_crew
	if tac_st.has("crew_grade") and BuPersType.GRADE_ORDER.has(str(tac_st["crew_grade"])):
		strat_ship["crew_grade"] = str(tac_st["crew_grade"])
	if tac_st.has("captain_casualty") and strat_ship.has("captain"):
		var cap: Dictionary = strat_ship["captain"]
		var cstat := str(tac_st["captain_casualty"])
		if c_mult < 0.999 and cstat != "":
			if cstat == "kia" and float(rng.randf()) > c_mult:
				cstat = "wia"
			elif cstat == "wia" and float(rng.randf()) > c_mult:
				cstat = ""
		if cstat == "wia" and str(cap.get("casualty", "")) == "":
			cap["casualty"] = "wia"
			cap["wia_months"] = 2
			if is_player_ship:
				add_log("BuPers Casualty: %s (CO of %s) was wounded in action (2 mo recovery)." % [str(cap.get("name", "CO")), str(strat_ship["name"])], "alert")
		elif cstat == "kia":
			cap["casualty"] = "kia"
			if is_player_ship:
				add_log("BuPers Casualty: %s (CO of %s) was killed in action!" % [str(cap.get("name", "CO")), str(strat_ship["name"])], "alert")
	if tac_st.has("officer_casualties") and typeof(tac_st["officer_casualties"]) == TYPE_DICTIONARY and strat_ship.has("officers"):
		var cas_map: Dictionary = tac_st["officer_casualties"]
		var offs: Dictionary = strat_ship["officers"]
		for r in cas_map.keys():
			if offs.has(r):
				var od: Dictionary = offs[r]
				var st_s := str(cas_map[r])
				if c_mult < 0.999 and st_s != "":
					if st_s == "kia" and float(rng.randf()) > c_mult:
						st_s = "wia"
					elif st_s == "wia" and float(rng.randf()) > c_mult:
						st_s = ""
				if st_s == "wia" and str(od.get("casualty", "")) == "":
					od["casualty"] = "wia"
					od["wia_months"] = 2
				elif st_s == "kia":
					od["casualty"] = "kia"


func add_log(text: String, kind: String = "info") -> void:
	events_log.push_front({"day": int(floor(day_float)), "date": date_string(), "text": text, "kind": kind})
	if events_log.size() > 80:
		events_log.resize(80)


func to_dict() -> Dictionary:
	var sys_out := {}
	for sid in systems.keys():
		var s: Dictionary = (systems[sid] as Dictionary).duplicate(true)
		var sp: Vector2 = s["pos"]
		s["pos"] = {"x": sp.x, "y": sp.y}
		sys_out[sid] = s
	var flt_out := {}
	for fid in fleets.keys():
		var flt: Dictionary = (fleets[fid] as Dictionary).duplicate(true)
		var wp: Vector2 = flt["world_pos"]
		flt["world_pos"] = {"x": wp.x, "y": wp.y}
		InSystemMovementType.serialize_fleet_in_system(flt)
		flt_out[fid] = flt
	var civ_out: Array = []
	for c_item in civilian_ships:
		if typeof(c_item) != TYPE_DICTIONARY:
			continue
		var cd: Dictionary = (c_item as Dictionary).duplicate(true)
		var cwp: Vector2 = Vector2(cd.get("world_pos", Vector2.ZERO))
		cd["world_pos"] = {"x": cwp.x, "y": cwp.y}
		civ_out.append(cd)
	var cnv_out := {}
	for cid in convoys.keys():
		var cnv: Dictionary = (convoys[cid] as Dictionary).duplicate(true)
		var nwp: Vector2 = Vector2(cnv.get("world_pos", Vector2.ZERO))
		cnv["world_pos"] = {"x": nwp.x, "y": nwp.y}
		for vk in ["sys_pos", "approach_target_pos"]:
			if cnv.has(vk) and typeof(cnv[vk]) == TYPE_VECTOR2:
				var vv := Vector2(cnv[vk])
				cnv[vk] = {"x": vv.x, "y": vv.y}
		cnv_out[cid] = cnv
	return {
		"version": SAVE_FORMAT_VERSION,
		"galaxy_seed": galaxy_seed,
		"galaxy_mode": galaxy_mode,
		"galaxy_target_systems": galaxy_target_systems,
		"campaign_scale": campaign_scale,
		"difficulty": difficulty,
		"randomize_wormholes": randomize_wormholes,
		"start_bookmark": start_bookmark,
		"start_year": start_year,
		"rng_state_lo": int(rng.state & 0xFFFFFFFF),
		"rng_state_hi": int((rng.state >> 32) & 0xFFFFFFFF),
		"player_faction": player_faction,
		"day_float": day_float,
		"last_month_tick": last_month_tick,
		"last_year_tick": last_year_tick,
		"next_fleet_id": next_fleet_id,
		"next_ship_uid": next_ship_uid,
		"next_sync_op_id": next_sync_op_id,
		"next_design_id": next_design_id,
		"next_convoy_id": next_convoy_id,
		"next_civ_id": next_civ_id,
		"next_inbox_id": next_inbox_id,
		"systems": sys_out,
		"hyper_lanes": hyper_lanes,
		"trade_lanes": trade_lanes.duplicate(true),
		"convoy_warfare": convoy_warfare.duplicate(true),
		"pirate_ops": pirate_ops.duplicate(true),
		"high_command": high_command.duplicate(true),
		"domestic_factions": domestic_factions.duplicate(true),
		"solarian_crisis": solarian_crisis.duplicate(true),
		"empires": empires,
		"fleets": flt_out,
		"diplomacy": diplomacy,
		"relations": relations,
		"treaties": treaties,
		"truce_until_day": truce_until_day,
		"threat_cooldowns": threat_cooldowns,
		"grievances": grievances.duplicate(true),
		"escalation_levels": escalation_levels.duplicate(true),
		"tariff_squeezes": tariff_squeezes.duplicate(true),
		"bloc_motion_cooldowns": bloc_motion_cooldowns.duplicate(true),
		"diplomatic_inbox": diplomatic_inbox,
		"pending_diplomacy": pending_diplomacy,
		"sensor_pacts": sensor_pacts.duplicate(true),
		"intel_intercepts": intel_intercepts.duplicate(true),
		"oni": OniSystemType.serialize_oni(oni),
		"claimed_characters": claimed_characters,
		"custom_designs": custom_designs,
		"civilian_ships": civ_out,
		"convoys": cnv_out,
		"claim_projects": claim_projects.duplicate(true),
		"minor_polities": minor_polities.duplicate(true),
		"monopoles": monopoles.duplicate(true),
		"gunboat_state": gunboat_state.duplicate(true),
		"victory_state": victory_state.duplicate(true),
		"naval_history": naval_history.duplicate(true),
		"chronicle": chronicle.duplicate(true),
		"pow_roster": pow_roster.duplicate(true),
		"next_pow_id": next_pow_id,
		"command_cycle": CommandCycleType.serialize_dict(command_cycle),
		"events_log": events_log,
	}


const SAVE_FORMAT_VERSION := 7

var last_load_error: String = ""
var last_load_used_backup: bool = false


func from_dict(d: Dictionary) -> bool:
	if d.is_empty() or not d.has("systems") or not d.has("fleets"):
		last_load_error = "Save data is missing required campaign sections."
		return false
	if typeof(d["systems"]) != TYPE_DICTIONARY or typeof(d["fleets"]) != TYPE_DICTIONARY:
		last_load_error = "Save data format is invalid."
		return false
	var ver: int = int(d.get("version", 0))
	if ver > SAVE_FORMAT_VERSION:
		last_load_error = "Incompatible newer save format v%d (max supported: v%d)." % [ver, SAVE_FORMAT_VERSION]
		return false
	galaxy_seed = maxi(1, int(d.get("galaxy_seed", 1905)))
	galaxy_mode = "random" if str(d.get("galaxy_mode", "canonical")) == "random" else "canonical"
	galaxy_target_systems = clampi(int(d.get("galaxy_target_systems", (d["systems"] as Dictionary).size())), GALAXY_SYSTEMS_MIN, GALAXY_SYSTEMS_MAX)
	var raw_scale: String = str(d.get("campaign_scale", "standard")).to_lower()
	campaign_scale = raw_scale if CAMPAIGN_SCALE_ORDER.has(raw_scale) else "standard"
	var raw_diff: String = str(d.get("difficulty", "commodore")).to_lower()
	difficulty = raw_diff if DIFFICULTY_ORDER.has(raw_diff) else "commodore"
	randomize_wormholes = bool(d.get("randomize_wormholes", false))
	start_bookmark = CampaignBookmarksType.sanitize_id(str(d.get("start_bookmark", CampaignBookmarksType.DEFAULT_BOOKMARK)))
	start_year = int(d.get("start_year", CampaignBookmarksType.start_year_for(start_bookmark)))
	rng.seed = galaxy_seed
	if d.has("rng_state_lo") and d.has("rng_state_hi"):
		var lo := int(d["rng_state_lo"]) & 0xFFFFFFFF
		var hi := int(d["rng_state_hi"]) & 0xFFFFFFFF
		rng.state = (hi << 32) | lo
	var pf_raw := str(d.get("player_faction", "manticore"))
	player_faction = pf_raw if FACTION_DEFS.has(pf_raw) else "manticore"
	day_float = maxf(0.0, float(d.get("day_float", 0.0)))
	last_month_tick = maxi(0, int(d.get("last_month_tick", 0)))
	last_year_tick = maxi(0, int(d.get("last_year_tick", 0)))
	next_fleet_id = maxi(1, int(d.get("next_fleet_id", 1)))
	next_ship_uid = maxi(1, int(d.get("next_ship_uid", 1)))
	next_sync_op_id = maxi(1, int(d.get("next_sync_op_id", 1)))
	next_design_id = maxi(1, int(d.get("next_design_id", 1)))
	next_convoy_id = maxi(1, int(d.get("next_convoy_id", 1)))
	next_civ_id = maxi(1, int(d.get("next_civ_id", 1)))
	next_inbox_id = maxi(1, int(d.get("next_inbox_id", 1)))
	systems.clear()
	var raw_sys: Dictionary = d["systems"]
	for sid in raw_sys.keys():
		if typeof(raw_sys[sid]) != TYPE_DICTIONARY:
			continue
		var s: Dictionary = (raw_sys[sid] as Dictionary).duplicate(true)
		var sp_raw = s.get("pos", {"x": 0.0, "y": 0.0})
		if typeof(sp_raw) == TYPE_DICTIONARY:
			var sp: Dictionary = sp_raw
			s["pos"] = Vector2(float(sp.get("x", 0.0)), float(sp.get("y", 0.0)))
		elif typeof(sp_raw) != TYPE_VECTOR2:
			s["pos"] = Vector2.ZERO
		# Build 329: Clamp Wormhole Lockout fields on load
		var wh_ld: float = clampf(float(s.get("wormhole_lockout_days", 0.0)), 0.0, 365.0)
		s["wormhole_lockout_days"] = wh_ld
		s["wormhole_locked"] = bool(s.get("wormhole_locked", false)) or wh_ld > 0.01
		systems[str(sid)] = s
	if systems.is_empty():
		return false
	var fallback_sys := str(systems.keys()[0])
	var raw_lanes = d.get("hyper_lanes", [])
	hyper_lanes = (raw_lanes as Array).duplicate(true) if typeof(raw_lanes) == TYPE_ARRAY else []
	_rebuild_adj_cache()
	_custom_power_cache.clear()
	var raw_tl = d.get("trade_lanes", {})
	trade_lanes = TradeLanesType.sanitize_dict(self, raw_tl as Dictionary) if typeof(raw_tl) == TYPE_DICTIONARY else {}
	var raw_cw = d.get("convoy_warfare", {})
	convoy_warfare = ConvoyWarfareType.sanitize_dict(self, raw_cw as Dictionary) if typeof(raw_cw) == TYPE_DICTIONARY else {}
	var raw_po = d.get("pirate_ops", {})
	pirate_ops = PirateOpsType.sanitize_dict(self, raw_po as Dictionary) if typeof(raw_po) == TYPE_DICTIONARY else {}
	var raw_hc = d.get("high_command", {})
	high_command = HighCommandType.sanitize_dict(self, raw_hc as Dictionary) if typeof(raw_hc) == TYPE_DICTIONARY else HighCommandType.sanitize_dict(self, {})
	var raw_emp = d.get("empires", {})
	empires = (raw_emp as Dictionary).duplicate(true) if typeof(raw_emp) == TYPE_DICTIONARY else {}
	for fid_def in FACTION_DEFS.keys():
		var f_s := str(fid_def)
		if not empires.has(f_s) or typeof(empires[f_s]) != TYPE_DICTIONARY:
			var fdef: Dictionary = FACTION_DEFS[f_s]
			empires[f_s] = {
				"id": f_s,
				"name": str(fdef["name"]),
				"short": str(fdef["short"]),
				"treasury": float(fdef["start_treasury"]),
				"annual_budget": float(fdef["annual_budget"]),
				"missiles": int(fdef["start_missiles"]),
				"spares": int(fdef["start_spares"]),
				"approval": float(fdef["start_approval"]),
				"name_cursor": 0,
			}
		var ed: Dictionary = empires[f_s]
		ed["treasury"] = maxf(0.0, float(ed.get("treasury", 0.0)))
		ed["annual_budget"] = maxf(0.0, float(ed.get("annual_budget", 0.0)))
		ed["missiles"] = maxi(0, int(ed.get("missiles", 0)))
		ed["spares"] = maxi(0, int(ed.get("spares", 0)))
		ed["approval"] = clampf(float(ed.get("approval", 60.0)), 5.0, 100.0)
		var ed_debt := maxf(0.0, float(ed.get("debt_cr", 0.0)))
		var ed_dm := maxi(0, int(ed.get("debt_months", 0)))
		if ed_debt <= 0.01:
			ed_debt = 0.0
			ed_dm = 0
		ed["debt_cr"] = ed_debt
		ed["debt_months"] = ed_dm
		BuResType.ensure_empire_bures(ed, f_s)
	fleets.clear()
	var raw_flt: Dictionary = d["fleets"]
	for fid in raw_flt.keys():
		if typeof(raw_flt[fid]) != TYPE_DICTIONARY:
			continue
		var flt: Dictionary = (raw_flt[fid] as Dictionary).duplicate(true)
		var fsid := str(flt.get("system_id", ""))
		if not systems.has(fsid):
			fsid = fallback_sys
			flt["system_id"] = fsid
		var wp_raw = flt.get("world_pos", null)
		if typeof(wp_raw) == TYPE_DICTIONARY:
			var wp: Dictionary = wp_raw
			flt["world_pos"] = Vector2(float(wp.get("x", 0.0)), float(wp.get("y", 0.0)))
		elif typeof(wp_raw) != TYPE_VECTOR2:
			flt["world_pos"] = Vector2((systems[fsid] as Dictionary)["pos"])
		var t_from := str(flt.get("transit_from", ""))
		var t_to := str(flt.get("transit_to", ""))
		if t_to != "" and (not systems.has(t_to) or not systems.has(t_from)):
			flt["transit_from"] = ""
			flt["transit_to"] = ""
			flt["transit_progress"] = 0.0
			flt["transit_days"] = 0.0
			flt["world_pos"] = Vector2((systems[fsid] as Dictionary)["pos"])
		else:
			flt["transit_progress"] = maxf(0.0, float(flt.get("transit_progress", 0.0)))
			flt["transit_days"] = maxf(0.0, float(flt.get("transit_days", 0.0)))
		flt["sync_hold_days"] = maxf(0.0, float(flt.get("sync_hold_days", 0.0)))
		var clean_route: Array = []
		if flt.has("route") and typeof(flt["route"]) == TYPE_ARRAY:
			for hop in (flt["route"] as Array):
				var hs := str(hop)
				if systems.has(hs):
					clean_route.append(hs)
		flt["route"] = clean_route
		var clean_sroute: Array = []
		if flt.has("sync_route") and typeof(flt["sync_route"]) == TYPE_ARRAY:
			for shop in (flt["sync_route"] as Array):
				var shs := str(shop)
				if systems.has(shs):
					clean_sroute.append(shs)
		flt["sync_route"] = clean_sroute
		flt["qship_disguised"] = bool(flt.get("qship_disguised", false))
		var raw_roe: String = str(flt.get("roe", "weapons_free"))
		flt["roe"] = raw_roe if ROE_ORDER.has(raw_roe) else "weapons_free"
		flt["standing_order"] = BuPersType.get_fleet_standing_order(flt)
		flt["shakedown_active"] = bool(flt.get("shakedown_active", false))
		var raw_adm = flt.get("admiral", {})
		if typeof(raw_adm) == TYPE_DICTIONARY and not (raw_adm as Dictionary).is_empty():
			var adm_d: Dictionary = (raw_adm as Dictionary).duplicate(true)
			BuPersType.build_admiral_doctrine(adm_d)
			adm_d["location_sys_id"] = fsid
			flt["admiral"] = adm_d
		else:
			flt["admiral"] = {}
		var clean_ships: Array = []
		if flt.has("ships") and typeof(flt["ships"]) == TYPE_ARRAY:
			for sh in (flt["ships"] as Array):
				if typeof(sh) == TYPE_DICTIONARY:
					var sd: Dictionary = sh
					sd["hull_pct"] = clampf(float(sd.get("hull_pct", 100.0)), 5.0, 100.0)
					sd["mag_pct"] = clampf(float(sd.get("mag_pct", 100.0)), 0.0, 100.0)
					sd["cm_pct"] = clampf(float(sd.get("cm_pct", 100.0)), 0.0, 100.0)
					sd["mothballed"] = bool(sd.get("mothballed", false))
					sd["reactivating"] = bool(sd.get("reactivating", false))
					sd["reactivate_days"] = maxf(0.0, float(sd.get("reactivate_days", 0.0)))
					sd["shakedown_done"] = bool(sd.get("shakedown_done", true))
					var def_sd: float = SHAKEDOWN_TARGET_DAYS if bool(sd["shakedown_done"]) else 0.0
					sd["shakedown_days"] = clampf(float(sd.get("shakedown_days", def_sd)), 0.0, SHAKEDOWN_TARGET_DAYS)
					sd["fatigue_pct"] = clampf(float(sd.get("fatigue_pct", 0.0)), 0.0, 100.0)
					if bool(sd["mothballed"]):
						sd["reactivating"] = false
						sd["reactivate_days"] = 0.0
						sd["crew_pct"] = 0.0
					clean_ships.append(sd)
		flt["ships"] = clean_ships
		InSystemMovementType.deserialize_fleet_in_system(flt)
		PatrolOpsType.sanitize_fleet(self, flt)
		fleets[str(fid)] = flt
	pow_roster = []
	var raw_pows = d.get("pow_roster", [])
	if typeof(raw_pows) == TYPE_ARRAY:
		for p_it in (raw_pows as Array):
			if typeof(p_it) == TYPE_DICTIONARY:
				pow_roster.append((p_it as Dictionary).duplicate(true))
	next_pow_id = maxi(1, int(d.get("next_pow_id", pow_roster.size() + 1)))
	var raw_dip = d.get("diplomacy", {})
	diplomacy = (raw_dip as Dictionary).duplicate(true) if typeof(raw_dip) == TYPE_DICTIONARY else {}
	var raw_cc = d.get("claimed_characters", {})
	claimed_characters = (raw_cc as Dictionary).duplicate(true) if typeof(raw_cc) == TYPE_DICTIONARY else {}
	custom_designs.clear()
	var raw_cd = d.get("custom_designs", {})
	if typeof(raw_cd) == TYPE_DICTIONARY:
		for did in (raw_cd as Dictionary).keys():
			if typeof((raw_cd as Dictionary)[did]) == TYPE_DICTIONARY:
				var raw_des: Dictionary = (raw_cd as Dictionary)[did]
				var owner_fid := str(raw_des.get("faction", player_faction))
				var owner_emp: Dictionary = empires.get(owner_fid, {})
				custom_designs[str(did)] = ShipDesignerType.sanitize_design(raw_des, owner_emp)
	var raw_log = d.get("events_log", [])
	events_log = (raw_log as Array).duplicate(true) if typeof(raw_log) == TYPE_ARRAY else []
	var raw_civ = d.get("civilian_ships", [])
	civilian_ships = CivilianTrafficType.sanitize_list(self, raw_civ as Array) if typeof(raw_civ) == TYPE_ARRAY else []
	var raw_cnv = d.get("convoys", {})
	convoys = LogisticsConvoysType.sanitize_dict(self, raw_cnv as Dictionary) if typeof(raw_cnv) == TYPE_DICTIONARY else {}
	var raw_clm = d.get("claim_projects", {})
	claim_projects = FrontierOpsType.sanitize_claims(self, raw_clm as Dictionary) if typeof(raw_clm) == TYPE_DICTIONARY else {}
	minor_polities = MinorPolitiesType.sanitize_dict(self, d.get("minor_polities", {}))
	var raw_mono = d.get("monopoles", {})
	monopoles = (raw_mono as Dictionary).duplicate(true) if typeof(raw_mono) == TYPE_DICTIONARY else {}
	var raw_gb = d.get("gunboat_state", {})
	gunboat_state = (raw_gb as Dictionary).duplicate(true) if typeof(raw_gb) == TYPE_DICTIONARY else {}
	var raw_vs = d.get("victory_state", {})
	victory_state = (raw_vs as Dictionary).duplicate(true) if typeof(raw_vs) == TYPE_DICTIONARY else {}
	var raw_ic = d.get("intel_intercepts", [])
	intel_intercepts = (raw_ic as Array).duplicate(true) if typeof(raw_ic) == TYPE_ARRAY else []
	var raw_nh = d.get("naval_history", [])
	naval_history = (raw_nh as Array).duplicate(true) if typeof(raw_nh) == TYPE_ARRAY else []
	var raw_ch = d.get("chronicle", {})
	chronicle = (raw_ch as Dictionary).duplicate(true) if typeof(raw_ch) == TYPE_DICTIONARY else {}
	SpotlightChronicleType.ensure_chronicle(self)
	DiplomacySystemType.sanitize_state(self, d)
	DomesticFactionsType.sanitize_state(self, d)
	SolarianCrisisType.sanitize_state(self, d)
	OniSystemType.sanitize_state(self, d)
	PoliticsSystemType.sanitize_loaded(self)
	SensorNetSystemType.sanitize_state(self)
	FogOfWarType.sanitize_state(self)
	pending_encounter.clear()
	pending_system_alert.clear()
	pending_border_alert.clear()
	recent_wormhole_pulses.clear()
	pending_neutral_supply_prompt.clear()
	pending_breakthrough_pause = false
	pending_stingers.clear()
	var raw_cmd_cycle = d.get("command_cycle", {})
	command_cycle = CommandCycleType.deserialize_dict(raw_cmd_cycle as Dictionary if typeof(raw_cmd_cycle) == TYPE_DICTIONARY else {})
	invalidate_fleet_cache()
	# Idempotently initialize / migrate Build 108–128 (v1–v6) saves to Build 129 (v7) schemas
	_init_slice2_systems()
	return true


func is_fleet_docked_at_station(flt: Dictionary) -> Dictionary:
	return InSystemMovementType.fleet_docked_station(self, flt)


func fsl_yard_mult(faction_id: String) -> float:
	return float(HighCommandType.fsl_bonuses(self, faction_id).get("yard_mult", 1.0))


func record_naval_history(kind: String, title: String, detail: String, meta: Dictionary = {}) -> void:
	naval_history.append({
		"day": int(floorf(day_float)),
		"date": date_string(),
		"kind": kind,
		"title": title,
		"detail": detail,
		"meta": meta.duplicate(true),
	})
	if naval_history.size() > 250:
		naval_history = naval_history.slice(naval_history.size() - 250)


func naval_history_summary(faction_id: String = "") -> Dictionary:
	var fid := faction_id if faction_id != "" else player_faction
	var wins := 0
	var losses := 0
	var ships_lost := 0
	var enemy_destroyed := 0
	var prizes := 0
	var conquests := 0
	for item in naval_history:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var ev: Dictionary = item
		var k := str(ev.get("kind", ""))
		var m: Dictionary = ev.get("meta", {}) if typeof(ev.get("meta", {})) == TYPE_DICTIONARY else {}
		if k == "battle_win":
			wins += 1
			ships_lost += int(m.get("p_lost", 0))
			enemy_destroyed += int(m.get("h_lost", 0))
			prizes += int(m.get("prizes", 0))
		elif k == "battle_loss":
			losses += 1
			ships_lost += int(m.get("p_lost", 0))
			enemy_destroyed += int(m.get("h_lost", 0))
			prizes += int(m.get("prizes", 0))
		elif k == "conquest":
			conquests += 1
	var grade_rank := {"POOR": 0, "AVG": 1, "VETERAN": 2, "ELITE": 3}
	var aces: Array = []
	for flt_item in fleets.values():
		var flt: Dictionary = flt_item
		if str(flt.get("faction", "")) != fid:
			continue
		var flt_name := str(flt.get("name", "Fleet"))
		var adm = flt.get("admiral", {})
		if typeof(adm) == TYPE_DICTIONARY and not (adm as Dictionary).is_empty():
			var ad: Dictionary = adm
			var g_str := str(ad.get("grade", "VETERAN"))
			var xp_v := int(ad.get("xp", 0))
			aces.append({
				"name": str(ad.get("name", "Admiral")),
				"role": "RADM",
				"grade": g_str,
				"xp": xp_v,
				"assignment": flt_name,
				"score": int(grade_rank.get(g_str, 1)) * 1000 + xp_v + 250,
			})
		for sh_item in (flt.get("ships", []) as Array):
			var sh: Dictionary = sh_item
			var sh_name := str(sh.get("name", "Ship"))
			var cap_v: Variant = sh.get("captain", {})
			if typeof(cap_v) == TYPE_DICTIONARY and not (cap_v as Dictionary).is_empty():
				var cd: Dictionary = cap_v
				if not bool(cd.get("acting", false)):
					var cg: String = str(cd.get("grade", "AVG"))
					var cxp: int = int(cd.get("xp", 0))
					if cg == "ELITE" or cg == "VETERAN" or cxp >= 40:
						aces.append({
							"name": str(cd.get("name", "CO")),
							"role": "CO",
							"grade": cg,
							"xp": cxp,
							"assignment": sh_name,
							"score": int(grade_rank.get(cg, 1)) * 1000 + cxp,
						})
			var offs_map: Dictionary = sh.get("officers", {}) if typeof(sh.get("officers", {})) == TYPE_DICTIONARY else {}
			for role_k in ["TAC", "EWO", "ATO", "HELM", "ENG"]:
				var off_v: Variant = offs_map.get(role_k, {})
				if typeof(off_v) != TYPE_DICTIONARY or (off_v as Dictionary).is_empty():
					continue
				var od: Dictionary = off_v
				if bool(od.get("acting", false)):
					continue
				var og := str(od.get("grade", "AVG"))
				var oxp := int(od.get("xp", 0))
				if og == "ELITE" or og == "VETERAN" or oxp >= 40:
					aces.append({
						"name": str(od.get("name", role_k)),
						"role": role_k,
						"grade": og,
						"xp": oxp,
						"assignment": sh_name,
						"score": int(grade_rank.get(og, 1)) * 1000 + oxp,
					})
	aces.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["score"]) > int(b["score"]))
	if aces.size() > 6:
		aces = aces.slice(0, 6)
	return {
		"wins": wins,
		"losses": losses,
		"ships_lost": ships_lost,
		"enemy_destroyed": enemy_destroyed,
		"prizes": prizes,
		"conquests": conquests,
		"aces": aces,
	}


func _save_to_path(path: String) -> bool:
	var payload: String = JSON.stringify(to_dict())
	if payload.is_empty():
		return false
	var tmp_path: String = path + ".tmp"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(payload)
	var write_err: Error = f.get_error()
	f.close()
	if write_err != OK:
		return false
	var abs_tmp: String = ProjectSettings.globalize_path(tmp_path)
	var abs_dst: String = ProjectSettings.globalize_path(path)
	var abs_bak: String = ProjectSettings.globalize_path(path + ".bak")
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(abs_dst, abs_bak)
	var rename_err: Error = DirAccess.rename_absolute(abs_tmp, abs_dst)
	if rename_err != OK:
		# Fallback: copy directly if cross-filesystem rename fails, then clean up tmp.
		if DirAccess.copy_absolute(abs_tmp, abs_dst) != OK:
			return false
		DirAccess.remove_absolute(abs_tmp)
	return true


func _load_json_dict(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed if typeof(parsed) == TYPE_DICTIONARY else null


func _load_from_path(path: String) -> bool:
	last_load_error = ""
	last_load_used_backup = false
	var parsed: Variant = _load_json_dict(path)
	if parsed != null and from_dict(parsed as Dictionary):
		return true
	var primary_err: String = last_load_error
	last_load_error = ""
	var bak_parsed: Variant = _load_json_dict(path + ".bak")
	if bak_parsed != null and from_dict(bak_parsed as Dictionary):
		last_load_used_backup = true
		return true
	if last_load_error == "":
		last_load_error = primary_err if primary_err != "" else "Save file is missing or corrupted."
	return false


func save_to_disk() -> bool:
	return _save_to_path(SAVE_PATH)


func load_from_disk() -> bool:
	return _load_from_path(SAVE_PATH)


func save_prebattle_checkpoint() -> bool:
	return _save_to_path(PREBATTLE_SAVE_PATH)


func load_prebattle_checkpoint() -> bool:
	return _load_from_path(PREBATTLE_SAVE_PATH)


# Build 372 (AAA Polish #11): 3-Slot Rotating Autosave & Multi-Slot Save Browser API.
static func slot_path(slot_id: String) -> String:
	match slot_id:
		"quick":
			return SAVE_PATH
		"prebattle":
			return PREBATTLE_SAVE_PATH
		"auto_1":
			return AUTOSAVE_PATHS[0]
		"auto_2":
			return AUTOSAVE_PATHS[1]
		"auto_3":
			return AUTOSAVE_PATHS[2]
		"slot_1":
			return MANUAL_SLOT_PATHS[0]
		"slot_2":
			return MANUAL_SLOT_PATHS[1]
		"slot_3":
			return MANUAL_SLOT_PATHS[2]
		_:
			return ""


func rotate_autosave() -> bool:
	if systems.is_empty():
		return false
	for idx in range(AUTOSAVE_PATHS.size() - 1, 0, -1):
		var src_p: String = AUTOSAVE_PATHS[idx - 1]
		var dst_p: String = AUTOSAVE_PATHS[idx]
		if FileAccess.file_exists(src_p):
			DirAccess.copy_absolute(ProjectSettings.globalize_path(src_p), ProjectSettings.globalize_path(dst_p))
	return _save_to_path(AUTOSAVE_PATHS[0])


func save_slot(slot_id: String) -> bool:
	var p: String = slot_path(slot_id)
	if p == "":
		return false
	return _save_to_path(p)


func load_slot(slot_id: String) -> bool:
	var p: String = slot_path(slot_id)
	if p == "":
		return false
	return _load_from_path(p)


static func delete_slot(slot_id: String) -> bool:
	var p: String = slot_path(slot_id)
	if p == "" or not FileAccess.file_exists(p):
		return false
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(p)) == OK


static func _inspect_save_file(slot_id: String, label: String, kind: String, writable: bool) -> Dictionary:
	var p: String = slot_path(slot_id)
	var exists: bool = p != "" and FileAccess.file_exists(p)
	var info: Dictionary = {
		"id": slot_id,
		"label": label,
		"kind": kind,
		"writable": writable,
		"exists": exists,
		"corrupt": false,
		"date_str": "Empty Slot",
		"faction": "",
		"summary": "No campaign recorded in this slot.",
		"timestamp": "",
	}
	if not exists:
		return info
	var mtime: int = int(FileAccess.get_modified_time(p))
	if mtime > 0:
		var dt: Dictionary = Time.get_datetime_dict_from_unix_time(mtime)
		info["timestamp"] = "%04d-%02d-%02d %02d:%02d" % [int(dt.get("year", 0)), int(dt.get("month", 0)), int(dt.get("day", 0)), int(dt.get("hour", 0)), int(dt.get("minute", 0))]
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		info["corrupt"] = true
		info["summary"] = "Cannot open save file"
		return info
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		info["corrupt"] = true
		info["summary"] = "Corrupted save file"
		return info
	var pd_chk: Dictionary = parsed as Dictionary
	if not pd_chk.has("systems") or not pd_chk.has("fleets") or typeof(pd_chk["systems"]) != TYPE_DICTIONARY or typeof(pd_chk["fleets"]) != TYPE_DICTIONARY:
		info["corrupt"] = true
		info["summary"] = "Corrupted save structure"
		return info
	var s_ver: int = int(pd_chk.get("version", 0))
	if s_ver > SAVE_FORMAT_VERSION:
		info["corrupt"] = true
		info["summary"] = "Incompatible newer save v%d (max v%d)" % [s_ver, SAVE_FORMAT_VERSION]
		return info
	var d: Dictionary = parsed as Dictionary
	var df: float = float(d.get("day_float", 0.0))
	var yr: int = START_YEAR + int(floor(df / float(DAYS_PER_YEAR)))
	var rem: int = int(floor(df)) % DAYS_PER_YEAR
	var mo: int = 1 + int(rem / DAYS_PER_MONTH)
	var da: int = 1 + (rem % DAYS_PER_MONTH)
	var pfac: String = str(d.get("player_faction", "manticore"))
	var fdef: Dictionary = FACTION_DEFS.get(pfac, {}) as Dictionary
	var fshort: String = str(fdef.get("short", pfac.to_upper()))
	var flts: Dictionary = d.get("fleets", {}) as Dictionary if typeof(d.get("fleets", {})) == TYPE_DICTIONARY else {}
	var syss: Dictionary = d.get("systems", {}) as Dictionary if typeof(d.get("systems", {})) == TYPE_DICTIONARY else {}
	var emps: Dictionary = d.get("empires", {}) as Dictionary if typeof(d.get("empires", {})) == TYPE_DICTIONARY else {}
	var p_flts: int = 0
	for fl_v in flts.values():
		if typeof(fl_v) == TYPE_DICTIONARY and str((fl_v as Dictionary).get("faction", "")) == pfac:
			p_flts += 1
	var p_sys: int = 0
	for sy_v in syss.values():
		if typeof(sy_v) == TYPE_DICTIONARY and str((sy_v as Dictionary).get("owner", "")) == pfac:
			p_sys += 1
	var treas: float = float((emps.get(pfac, {}) as Dictionary).get("treasury", 0.0)) if typeof(emps.get(pfac, {})) == TYPE_DICTIONARY else 0.0
	info["date_str"] = "%d P.D. · M%02d D%02d" % [yr, mo, da]
	info["faction"] = fshort
	info["summary"] = "%s  ·  %d Fleets · %d Systems · %.0f Cr" % [fshort, p_flts, p_sys, treas]
	return info


static func list_save_slots() -> Array:
	return [
		_inspect_save_file("slot_1", "Manual Slot 1", "manual", true),
		_inspect_save_file("slot_2", "Manual Slot 2", "manual", true),
		_inspect_save_file("slot_3", "Manual Slot 3", "manual", true),
		_inspect_save_file("quick", "Quick Save", "quick", true),
		_inspect_save_file("prebattle", "Pre-Battle Checkpoint", "checkpoint", false),
		_inspect_save_file("auto_1", "Autosave #1 (Newest)", "autosave", false),
		_inspect_save_file("auto_2", "Autosave #2 (Previous)", "autosave", false),
		_inspect_save_file("auto_3", "Autosave #3 (Oldest)", "autosave", false),
	]


# Build 204: False-Flag Captured Ships — a fleet composed solely of captured prize hulls from the same
# former faction may fly its old colors to scout covertly, risking a diplomatic penalty if discovered.
func fleet_false_flag_candidate(flt: Dictionary) -> String:
	var ships_arr: Array = flt.get("ships", []) as Array
	if ships_arr.is_empty():
		return ""
	var orig: String = ""
	for sh_v in ships_arr:
		var sh: Dictionary = sh_v as Dictionary
		if not bool(sh.get("prize", false)):
			return ""
		var ofac: String = str(sh.get("orig_faction", ""))
		if ofac == "" or ofac == str(flt.get("faction", "")):
			return ""
		if orig == "":
			orig = ofac
		elif orig != ofac:
			return ""
	return orig


func toggle_fleet_false_flag(fleet_id: String) -> Dictionary:
	if not fleets.has(fleet_id):
		return {"ok": false, "msg": "Fleet not found."}
	var flt: Dictionary = fleets[fleet_id]
	var cur_ff: String = str(flt.get("false_flag_faction", ""))
	if cur_ff != "":
		flt["false_flag_faction"] = ""
		var msg_off: String = "%s struck its false flag and resumed %s transponders." % [str(flt["name"]), str(flt["faction"]).capitalize()]
		add_log(msg_off, "intel")
		return {"ok": true, "active": false, "msg": msg_off}
	var cand: String = fleet_false_flag_candidate(flt)
	if cand == "":
		return {"ok": false, "msg": "False-flag ops require a fleet made solely of captured prize hull(s) from the same former navy."}
	flt["false_flag_faction"] = cand
	var msg_on: String = "%s hoisted a FALSE FLAG (%s colors) — covert scouting active (diplomatic penalty if discovered)." % [str(flt["name"]), cand.capitalize()]
	add_log(msg_on, "intel")
	return {"ok": true, "active": true, "msg": msg_on}


func _step_false_flag_fleets(dt_days: float) -> void:
	for fid in fleets.keys():
		var flt: Dictionary = fleets[fid]
		var ff_fac: String = str(flt.get("false_flag_faction", ""))
		if ff_fac == "":
			continue
		if fleet_false_flag_candidate(flt) != ff_fac:
			flt["false_flag_faction"] = ""
			continue
		if str(flt.get("transit_to", "")) != "":
			continue
		var sid: String = str(flt.get("system_id", ""))
		if not systems.has(sid):
			continue
		var sys: Dictionary = systems[sid]
		var s_own: String = str(sys.get("owner", ""))
		var f_fac: String = str(flt.get("faction", ""))
		if s_own == "" or s_own == f_fac:
			continue
		# Scrutiny increases near hostile fleets or inner-system planetary/station traffic control
		var risk_mult: float = 0.0
		var f_pos: Vector2 = Vector2(flt.get("sys_pos", Vector2.ZERO))
		if f_pos.length() <= 145.0:
			risk_mult += 1.0
		for oflt in fleets_in_system(sid):
			var od: Dictionary = oflt as Dictionary
			if str(od.get("faction", "")) == s_own or str(od.get("faction", "")) == ff_fac:
				if Vector2(od.get("sys_pos", Vector2.ZERO)).distance_to(f_pos) <= 130.0:
					risk_mult += 1.2
		if risk_mult <= 0.0:
			continue
		var dc_lvl: int = 0
		if f_fac == player_faction and typeof(oni) == TYPE_DICTIONARY:
			var caps_ff: Dictionary = (oni as Dictionary).get("capabilities", {}) as Dictionary
			dc_lvl = int(caps_ff.get("deep_cover", 0))
		var det_p: float = clampf(0.035 * risk_mult * maxf(0.45, 1.0 - 0.15 * float(dc_lvl)) * dt_days, 0.0, 0.35)
		if rng.randf() < det_p:
			flt["false_flag_faction"] = ""
			if empires.has(ff_fac) and ff_fac != f_fac:
				DiplomacySystemType.adjust_relation(self, f_fac, ff_fac, -18)
				if PLAYABLE_FACTIONS.has(f_fac) and PLAYABLE_FACTIONS.has(ff_fac):
					DiplomacySystemType.add_grievance(self, f_fac, ff_fac, "border_incident", "Armed Frontier Skirmish", 18.0)
			if empires.has(s_own) and s_own != f_fac and s_own != ff_fac:
				DiplomacySystemType.adjust_relation(self, f_fac, s_own, -8)
				if PLAYABLE_FACTIONS.has(f_fac) and PLAYABLE_FACTIONS.has(s_own):
					DiplomacySystemType.add_grievance(self, f_fac, s_own, "border_intrusion", "Unauthorized System Raid", 10.0)
			if f_fac == player_faction:
				add_log("FALSE FLAG BLOWN! %s was unmasked flying %s colors in %s (diplomatic penalty -18 with %s)!" % [str(flt["name"]), ff_fac.capitalize(), str(sys["name"]), ff_fac.capitalize()], "alert")


# Build 204: Active 4X Minefield Sweeping — clears persistent enemy minefields in a star system
func sweep_system_minefields(fleet_id: String, sys_id: String) -> Dictionary:
	if not fleets.has(fleet_id) or not systems.has(sys_id):
		return {"ok": false, "msg": "Invalid fleet or system."}
	var flt: Dictionary = fleets[fleet_id]
	var sys: Dictionary = systems[sys_id]
	var f_fac: String = str(flt.get("faction", ""))
	if str(flt.get("system_id", "")) != sys_id or str(flt.get("transit_to", "")) != "":
		return {"ok": false, "msg": "%s must be in %s to sweep minefields." % [str(flt["name"]), str(sys["name"])]}
	var mfs: Array = sys.get("minefields", []) as Array
	var keep: Array = []
	var cleared: int = 0
	for mf_v in mfs:
		var mf: Dictionary = mf_v as Dictionary
		if str(mf.get("faction", "")) != f_fac:
			cleared += 1
		else:
			keep.append(mf)
	if cleared <= 0:
		return {"ok": false, "msg": "No hostile minefields found in %s." % str(sys["name"])}
	sys["minefields"] = keep
	var msg: String = "%s swept and cleared %d hostile minefield%s in %s!" % [str(flt["name"]), cleared, "" if cleared == 1 else "s", str(sys["name"])]
	if f_fac == player_faction:
		add_log(msg, "combat")
	return {"ok": true, "cleared": cleared, "msg": msg}


# Build 275: 4X System Fortification — Upgradeable Orbital Forts (T0-T3) & Persistent Minefield Posture
func get_system(sys_id: String) -> Dictionary:
	return systems.get(sys_id, {}) as Dictionary


func get_system_fort_tier(sys: Dictionary) -> int:
	if sys.is_empty():
		return 0
	if sys.has("fort_tier"):
		return clampi(int(sys.get("fort_tier", 0)), 0, MAX_FORT_TIER)
	if bool(sys.get("station", false)) or str(sys.get("terrain", "")) == "station":
		return 1
	return 0


func fort_upgrade_info(sys: Dictionary) -> Dictionary:
	var cur_tier: int = get_system_fort_tier(sys)
	if cur_tier >= MAX_FORT_TIER:
		return {}
	var next_tier: int = cur_tier + 1
	var spec: Dictionary = FORT_TIERS.get(next_tier, {}) as Dictionary
	if spec.is_empty():
		return {}
	return {
		"cur_tier": cur_tier,
		"next_tier": next_tier,
		"cr": float(spec.get("cr", 140.0)),
		"spares": int(spec.get("spares", 35)),
		"upkeep_cr": float(spec.get("upkeep_cr", 20.0)),
		"label": str(spec.get("label", "Orbital Fort T%d" % next_tier)),
	}


func upgrade_system_fort(faction_id: String, sys_id: String) -> Dictionary:
	var sys: Dictionary = get_system(sys_id)
	if sys.is_empty():
		return {"ok": false, "msg": "System not found."}
	if str(sys.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "You must control %s to fortify it." % str(sys.get("name", sys_id))}
	var upg: Dictionary = fort_upgrade_info(sys)
	if upg.is_empty():
		return {"ok": false, "msg": "%s Orbital Fort is already at maximum Tier %d." % [str(sys.get("name", sys_id)), MAX_FORT_TIER]}
	var emp: Dictionary = empires.get(faction_id, {}) as Dictionary
	if emp.is_empty():
		return {"ok": false, "msg": "Faction record not found."}
	var cost_cr: float = float(upg["cr"])
	var cost_sp: int = int(upg["spares"])
	if float(emp.get("treasury", 0.0)) < cost_cr:
		return {"ok": false, "msg": "Insufficient treasury: need %.0f Cr (have %.0f Cr)." % [cost_cr, float(emp.get("treasury", 0.0))]}
	if int(emp.get("spares", 0)) < cost_sp:
		return {"ok": false, "msg": "Insufficient Spares: need %d Sp (have %d Sp)." % [cost_sp, int(emp.get("spares", 0))]}
	emp["treasury"] = float(emp.get("treasury", 0.0)) - cost_cr
	emp["spares"] = int(emp.get("spares", 0)) - cost_sp
	var next_tier: int = int(upg["next_tier"])
	sys["fort_tier"] = next_tier
	sys["station"] = true
	var msg: String = "%s fortified to Orbital Defense Fort Tier %d (-%.0f Cr, -%d Spares)." % [str(sys.get("name", sys_id)), next_tier, cost_cr, cost_sp]
	if faction_id == player_faction:
		add_log(msg, "build")
	return {"ok": true, "tier": next_tier, "msg": msg}


func get_system_mine_posture(sys: Dictionary) -> String:
	var raw: String = str(sys.get("mine_posture", "none")).strip_edges().to_lower()
	return raw if MINE_POSTURE_ORDER.has(raw) else "none"


func set_system_mine_posture(faction_id: String, sys_id: String, posture: String) -> Dictionary:
	var sys: Dictionary = get_system(sys_id)
	if sys.is_empty():
		return {"ok": false, "msg": "System not found."}
	if str(sys.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "You must control %s to set minefield posture." % str(sys.get("name", sys_id))}
	var target_p: String = posture.strip_edges().to_lower()
	if not MINE_POSTURE_ORDER.has(target_p):
		return {"ok": false, "msg": "Invalid minefield posture."}
	var cur_p: String = get_system_mine_posture(sys)
	if cur_p == target_p:
		return {"ok": true, "posture": target_p, "msg": "%s minefield posture already %s." % [str(sys.get("name", sys_id)), str((MINE_POSTURES[target_p] as Dictionary)["label"])]}
	var cur_idx: int = MINE_POSTURE_ORDER.find(cur_p)
	var tgt_idx: int = MINE_POSTURE_ORDER.find(target_p)
	var emp: Dictionary = empires.get(faction_id, {}) as Dictionary
	var cost_cr: float = 0.0
	var cost_sp: int = 0
	if tgt_idx > cur_idx and not emp.is_empty():
		var cur_spec: Dictionary = MINE_POSTURES[cur_p] as Dictionary
		var tgt_spec: Dictionary = MINE_POSTURES[target_p] as Dictionary
		cost_cr = maxf(0.0, float(tgt_spec.get("setup_cr", 0.0)) - float(cur_spec.get("setup_cr", 0.0)))
		cost_sp = maxi(0, int(tgt_spec.get("setup_spares", 0)) - int(cur_spec.get("setup_spares", 0)))
		if float(emp.get("treasury", 0.0)) < cost_cr:
			return {"ok": false, "msg": "Insufficient treasury: need %.0f Cr to deploy minefields." % cost_cr}
		if int(emp.get("spares", 0)) < cost_sp:
			return {"ok": false, "msg": "Insufficient Spares: need %d Sp to deploy minefields." % cost_sp}
		emp["treasury"] = float(emp.get("treasury", 0.0)) - cost_cr
		emp["spares"] = int(emp.get("spares", 0)) - cost_sp
	sys["mine_posture"] = target_p
	sync_system_posture_minefields(sys_id)
	var p_lbl: String = str((MINE_POSTURES[target_p] as Dictionary)["label"])
	var cost_note: String = " (-%.0f Cr, -%d Sp)" % [cost_cr, cost_sp] if (cost_cr > 0.0 or cost_sp > 0) else ""
	var msg: String = "%s minefield posture set to %s%s." % [str(sys.get("name", sys_id)), p_lbl, cost_note]
	if faction_id == player_faction:
		add_log(msg, "build")
	return {"ok": true, "posture": target_p, "msg": msg}


func sync_system_posture_minefields(sys_id: String) -> void:
	var sys: Dictionary = get_system(sys_id)
	if sys.is_empty():
		return
	var owner_id: String = str(sys.get("owner", ""))
	var posture: String = get_system_mine_posture(sys)
	var spec: Dictionary = MINE_POSTURES.get(posture, MINE_POSTURES["none"]) as Dictionary
	var want_fields: int = int(spec.get("fields", 0)) if owner_id != "" else 0
	var pods_per: int = int(spec.get("pods", 0))
	var existing: Array = sys.get("minefields", []) as Array
	var kept: Array = []
	for mf_v in existing:
		var mf: Dictionary = mf_v
		if not bool(mf.get("from_posture", false)):
			kept.append(mf)
	var coords: Array = [Vector2(0.0, 42.0), Vector2(0.0, -42.0)]
	for idx in range(want_fields):
		var cpos: Vector2 = coords[idx % coords.size()]
		kept.append({
			"id": "%s_posture_mf_%d" % [sys_id, idx + 1],
			"faction": owner_id,
			"pos_x": cpos.x,
			"pos_y": cpos.y,
			"pods": pods_per,
			"layer_name": "%s Defense Minefield %d" % [str(sys.get("name", sys_id)), idx + 1],
			"from_posture": true,
		})
	sys["minefields"] = kept


func annual_fortification_upkeep(faction_id: String) -> float:
	var total: float = 0.0
	for sys_v in systems.values():
		var sys: Dictionary = sys_v as Dictionary
		if str(sys.get("owner", "")) != faction_id:
			continue
		var ft: int = get_system_fort_tier(sys)
		if ft >= 1 and FORT_TIERS.has(ft):
			total += float((FORT_TIERS[ft] as Dictionary).get("upkeep_cr", 0.0))
		var mp: String = get_system_mine_posture(sys)
		if MINE_POSTURES.has(mp):
			total += float((MINE_POSTURES[mp] as Dictionary).get("upkeep_cr", 0.0))
	return total


func replenish_posture_minefields_monthly() -> void:
	for sys_v in systems.values():
		var sys: Dictionary = sys_v as Dictionary
		var owner_id: String = str(sys.get("owner", ""))
		if owner_id == "":
			continue
		var posture: String = get_system_mine_posture(sys)
		if posture == "none":
			continue
		sync_system_posture_minefields(str(sys.get("id", "")))


# Build 206: 90-Day Shakedown Cruises & Standing Rules of Engagement (ROE)
func fleet_needs_shakedown(flt: Dictionary) -> bool:
	for sh_v in (flt.get("ships", []) as Array):
		var sh: Dictionary = sh_v as Dictionary
		if bool(sh.get("mothballed", false)):
			continue
		if not bool(sh.get("shakedown_done", true)):
			return true
	return false


func fleet_shakedown_summary(flt: Dictionary) -> Dictionary:
	var green_cnt: int = 0
	var seasoned_cnt: int = 0
	var min_days: float = SHAKEDOWN_TARGET_DAYS
	for sh_v in (flt.get("ships", []) as Array):
		var sh: Dictionary = sh_v as Dictionary
		if bool(sh.get("mothballed", false)):
			continue
		if not bool(sh.get("shakedown_done", true)):
			green_cnt += 1
			min_days = minf(min_days, float(sh.get("shakedown_days", 0.0)))
		else:
			seasoned_cnt += 1
	return {"count": green_cnt, "min_days": min_days if green_cnt > 0 else SHAKEDOWN_TARGET_DAYS, "seasoned_count": seasoned_cnt}


func start_shakedown_cruise(fleet_id: String, sys_id: String) -> Dictionary:
	if not fleets.has(fleet_id) or not systems.has(sys_id):
		return {"ok": false, "msg": "Invalid fleet or system."}
	var flt: Dictionary = fleets[fleet_id]
	var sys: Dictionary = systems[sys_id]
	var f_fac: String = str(flt.get("faction", ""))
	if str(flt.get("system_id", "")) != sys_id or str(flt.get("transit_to", "")) != "":
		return {"ok": false, "msg": "%s must be stationed in %s to conduct a shakedown cruise." % [str(flt["name"]), str(sys["name"])]}
	if not is_system_friendly_port(f_fac, sys_id):
		return {"ok": false, "msg": "Shakedown cruises must be conducted in a friendly star system."}
	if not fleet_needs_shakedown(flt):
		return {"ok": false, "msg": "All ships in %s are already battle-seasoned." % str(flt["name"])}
	flt["route"] = []
	OniSystemType.cancel_pending_courier(self, fleet_id)
	OniSystemType.cancel_pending_radio_order(self, fleet_id, "move")
	FleetSyncType.cancel_fleet_sync(flt)
	PatrolOpsType.cancel_investigate(flt)
	if PatrolOpsType.is_patrolling(flt):
		PatrolOpsType.set_patrol_paused(self, fleet_id, true, "manual")
	flt["shakedown_active"] = true
	var summ: Dictionary = fleet_shakedown_summary(flt)
	var green_c: int = int(summ.get("count", 1))
	var seas_c: int = int(summ.get("seasoned_count", 0))
	var mentor_note: String = " (+18% mentoring from seasoned escorts)" if seas_c > 0 else ""
	var msg: String = "%s commenced 90-day shakedown cruise in %s (%d unseasoned hull%s)%s." % [
		str(flt["name"]), str(sys["name"]), green_c, "" if green_c == 1 else "s", mentor_note]
	if f_fac == player_faction:
		add_log(msg, "info")
	return {"ok": true, "msg": msg}


func _step_shakedown_cruises(dt_days: float) -> void:
	for fid in fleets.keys():
		var flt: Dictionary = fleets[fid]
		if not bool(flt.get("shakedown_active", false)):
			continue
		var f_fac: String = str(flt.get("faction", ""))
		var sid: String = str(flt.get("system_id", ""))
		if str(flt.get("transit_to", "")) != "" or not is_system_friendly_port(f_fac, sid):
			flt["shakedown_active"] = false
			continue
		var seasoned_cnt: int = 0
		var green_ships: Array = []
		for sh_v in (flt.get("ships", []) as Array):
			var sh: Dictionary = sh_v as Dictionary
			if bool(sh.get("mothballed", false)):
				continue
			if bool(sh.get("shakedown_done", true)):
				seasoned_cnt += 1
			else:
				green_ships.append(sh)
		if green_ships.is_empty():
			flt["shakedown_active"] = false
			continue
		var mentor_mult: float = 1.18 if seasoned_cnt > 0 else 1.0
		var emp: Dictionary = empires.get(f_fac, {})
		var sp_acc: float = float(flt.get("shakedown_spare_acc", 0.0)) + dt_days * float(green_ships.size())
		var sp_burn: int = int(floor(sp_acc / 15.0))
		if sp_burn > 0:
			sp_acc -= float(sp_burn) * 15.0
			if not emp.is_empty():
				emp["spares"] = maxi(0, int(emp.get("spares", 0)) - sp_burn)
		flt["shakedown_spare_acc"] = sp_acc
		var still_green: int = 0
		for gs_v in green_ships:
			var gs: Dictionary = gs_v as Dictionary
			var cur_d: float = float(gs.get("shakedown_days", 0.0)) + dt_days * mentor_mult
			if cur_d >= SHAKEDOWN_TARGET_DAYS:
				gs["shakedown_days"] = SHAKEDOWN_TARGET_DAYS
				gs["shakedown_done"] = true
				if f_fac == player_faction:
					add_log("SHAKEDOWN COMPLETE: %s (%s) passed fleet trials and is combat-ready!" % [str(gs["name"]), str(flt["name"])], "info")
			else:
				gs["shakedown_days"] = cur_d
				still_green += 1
		if still_green == 0:
			flt["shakedown_active"] = false


func get_fleet_roe(flt: Dictionary) -> String:
	var r: String = str(flt.get("roe", "weapons_free"))
	return r if ROE_ORDER.has(r) else "weapons_free"


func roe_label(roe: String) -> String:
	match roe:
		"weapons_free":
			return "Weapons Free"
		"defensive":
			return "Defensive Only"
		"shadow":
			return "Shadow & Report"
		"inspect":
			return "Inspect / Boarding"
	return "Weapons Free"


func set_fleet_roe(fleet_id: String, new_roe: String) -> Dictionary:
	if not fleets.has(fleet_id) or not ROE_ORDER.has(new_roe):
		return {"ok": false, "msg": "Invalid fleet or ROE."}
	var flt: Dictionary = fleets[fleet_id]
	return OniSystemType.dispatch_roe_order(self, flt, new_roe)


func set_fleet_standing_order(fleet_id: String, order_id: String) -> Dictionary:
	if not fleets.has(fleet_id):
		return {"ok": false, "msg": "Fleet not found."}
	var norm: String = order_id.strip_edges().to_lower()
	if not BuPersType.STANDING_ORDER_ORDER.has(norm):
		return {"ok": false, "msg": "Invalid standing order."}
	var flt: Dictionary = fleets[fleet_id]
	flt["standing_order"] = norm
	invalidate_fleet_cache()
	var odef: Dictionary = BuPersType.standing_order_def(norm)
	var align: Dictionary = BuPersType.doctrine_alignment(flt)
	var msg: String = "%s standing order set to %s." % [str(flt.get("name", "Fleet")), str(odef.get("label", norm))]
	if bool(align.get("aligned", false)):
		msg += " ★ Aligned with %s (%s: %s)" % [str(align.get("admiral_name", "Admiral")), str(align.get("synergy_label", "")), str(align.get("synergy_summary", ""))]
	return {"ok": true, "msg": msg, "aligned": bool(align.get("aligned", false)), "synergy_label": str(align.get("synergy_label", ""))}


func order_fleet_in_system(fleet_id: String, kind: String, target_id: String = "", target_pos: Vector2 = Vector2.ZERO, label: String = "") -> Dictionary:
	if not fleets.has(fleet_id):
		return {"ok": false, "msg": "Fleet not found."}
	var flt: Dictionary = fleets[fleet_id]
	var gate: Dictionary = OniSystemType.dispatch_in_system_order(self, flt, kind, target_id, target_pos, label)
	if not bool(gate.get("ok", true)):
		return gate
	if not bool(gate.get("immediate", true)):
		return gate
	var res: Dictionary = InSystemMovementType.order_fleet_in_system(self, fleet_id, kind, target_id, target_pos, label)
	var tag: String = str(gate.get("tag", ""))
	if bool(res.get("ok", false)) and tag != "":
		res["msg"] = "%s%s" % [str(res.get("msg", "")), tag]
	return res


func apply_delayed_in_system_order(fleet_id: String, payload: Dictionary) -> Dictionary:
	if not fleets.has(fleet_id) or payload.is_empty():
		return {"ok": false}
	var flt: Dictionary = fleets[fleet_id]
	if str(flt.get("transit_to", "")) != "":
		return {"ok": false}
	var tpos := Vector2.ZERO
	var raw_tp = payload.get("target_pos", null)
	if typeof(raw_tp) == TYPE_DICTIONARY:
		var tpd: Dictionary = raw_tp
		tpos = Vector2(float(tpd.get("x", 0.0)), float(tpd.get("y", 0.0)))
	elif typeof(raw_tp) == TYPE_VECTOR2:
		tpos = Vector2(raw_tp)
	return InSystemMovementType.order_fleet_in_system(self, fleet_id, str(payload.get("kind", "move")), str(payload.get("target_id", "")), tpos, str(payload.get("label", "")))


# Build 207: Crew Fatigue & Automatic Shore Leave at Friendly Ports / Depots
func _step_crew_fatigue(dt_days: float) -> void:
	if dt_days <= 0.0:
		return
	for fid in fleets.keys():
		var flt: Dictionary = fleets[fid]
		var f_fac: String = str(flt.get("faction", ""))
		var in_transit: bool = str(flt.get("transit_to", "")) != ""
		var sid: String = str(flt.get("system_id", ""))
		var at_port: bool = (not in_transit) and is_system_friendly_port(f_fac, sid)
		var delta_f: float = (-1.25 * dt_days) if at_port else (0.30 * dt_days)
		for sh_v in (flt.get("ships", []) as Array):
			var sh: Dictionary = sh_v as Dictionary
			if bool(sh.get("mothballed", false)) or bool(sh.get("refitting", false)):
				sh["fatigue_pct"] = 0.0
				continue
			var cur_f: float = clampf(float(sh.get("fatigue_pct", 0.0)), 0.0, 100.0)
			sh["fatigue_pct"] = clampf(cur_f + delta_f, 0.0, 100.0)



# Build 210: Daily Docked Missile & Countermissile Replenishment at Friendly Shipyards / Depots
func _step_daily_rearming(dt_days: float) -> void:
	if dt_days <= 0.0:
		return
	for fid in fleets.keys():
		var flt: Dictionary = fleets[fid]
		if str(flt.get("transit_to", "")) != "":
			continue
		var flt_fac: String = str(flt.get("faction", ""))
		var emp: Dictionary = empires.get(flt_fac, {}) as Dictionary
		if emp.is_empty():
			continue
		var flt_sid: String = str(flt.get("system_id", ""))
		var sys: Dictionary = systems.get(flt_sid, {}) as Dictionary
		if sys.is_empty() or not is_system_friendly_port(flt_fac, flt_sid):
			continue
		var dock_i: Dictionary = is_fleet_docked_at_station(flt)
		if not bool(dock_i.get("docked", false)):
			continue
		var is_yard: bool = bool(sys.get("shipyard", false))
		var daily_pct: float = 5.0 if is_yard else 3.0
		for sh_v in (flt.get("ships", []) as Array):
			var sh_d: Dictionary = sh_v as Dictionary
			if bool(sh_d.get("mothballed", false)):
				continue
			var ord: Dictionary = BuLogType.ensure_ship_ordnance(self, sh_d, flt_fac)
			var cap_s: int = BuLogType.ship_magazine_capacity(self, sh_d)
			var cur_m: int = MissileTypesType.total_stocks(ord)
			var missing_m: int = maxi(0, cap_s - cur_m)
			if missing_m > 0 and cap_s > 0:
				var acc_m: float = float(sh_d.get("_rearm_acc", 0.0)) + (float(cap_s) * daily_pct / 100.0) * dt_days
				var want_m: int = mini(missing_m, int(floorf(acc_m)))
				if want_m > 0:
					var loaded_m: int = 0
					for mt_r in MissileTypesType.ORDER:
						if loaded_m >= want_m:
							break
						var tk_m: int = BuLogType.take_empire_missiles(emp, str(mt_r), want_m - loaded_m)
						if tk_m > 0:
							ord[mt_r] = int(ord.get(mt_r, 0)) + tk_m
							loaded_m += tk_m
					if loaded_m > 0:
						sh_d["ordnance"] = ord
						sh_d["mag_pct"] = clampf(100.0 * float(MissileTypesType.total_stocks(ord)) / float(maxi(1, cap_s)), 0.0, 100.0)
						acc_m = maxf(0.0, acc_m - float(loaded_m))
				sh_d["_rearm_acc"] = acc_m
			else:
				sh_d["_rearm_acc"] = 0.0
			var cm_def: float = maxf(0.0, 100.0 - float(sh_d.get("cm_pct", 100.0)))
			if cm_def > 0.25:
				var cm_step: float = minf(cm_def, daily_pct * dt_days)
				var cm_acc: float = float(sh_d.get("_cm_rearm_acc", 0.0)) + cm_step * 0.35
				var cm_cost: int = int(floorf(cm_acc))
				var can_apply: bool = true
				if cm_cost > 0:
					var cm_paid: int = BuLogType.take_empire_missiles(emp, "standard", cm_cost)
					if cm_paid < cm_cost and int(emp.get("spares", 0)) > 0:
						var sp_need: int = maxi(1, ceili(float(cm_cost - cm_paid) / 4.0))
						var sp_take: int = mini(sp_need, int(emp["spares"]))
						emp["spares"] = int(emp["spares"]) - sp_take
						cm_paid = mini(cm_cost, cm_paid + sp_take * 4)
					if cm_paid <= 0:
						can_apply = false
					else:
						cm_acc = maxf(0.0, cm_acc - float(cm_paid))
				if can_apply:
					sh_d["cm_pct"] = minf(100.0, float(sh_d.get("cm_pct", 100.0)) + cm_step)
					sh_d["_cm_rearm_acc"] = cm_acc
			else:
				sh_d["_cm_rearm_acc"] = 0.0


func _record_pow_capture(officer: Dictionary, role: String, home_fac: String, held_by: String, ship_name: String) -> void:
	if officer.is_empty() or home_fac == "" or held_by == "" or home_fac == held_by:
		return
	var oname: String = str(officer.get("name", "Officer"))
	var rec: Dictionary = {
		"id": "pow_%d" % next_pow_id,
		"name": oname,
		"role": role,
		"grade": str(officer.get("grade", "AVG")),
		"faction": home_fac,
		"held_by": held_by,
		"ship_name": ship_name,
		"captured_day": day_float,
		"officer_data": officer.duplicate(true),
	}
	next_pow_id += 1
	pow_roster.append(rec)
	if held_by == player_faction:
		add_log("POW CAPTURED: %s %s (%s) taken prisoner from %s." % [role, oname, home_fac.capitalize(), ship_name], "info")
	elif home_fac == player_faction:
		add_log("POW ALERT: %s %s of %s was captured by %s! Negotiate a POW Exchange in Diplo." % [role, oname, ship_name, held_by.capitalize()], "alert")
