# Build 341: Automated "Watch & Learn" Guided Showcase Director.
# Pure RefCounted module — defines 6 curated automated showcase scenarios (3 Game System Lessons +
# 3 Famous Honorverse Book Battles), manages pause-and-read commentary beats, and pilots the
# friendly fleet automatically between beats while the player sits back and watches.
class_name ShowcaseDirector
extends RefCounted

const BeamOpsType = preload("res://scripts/combat/beam_ops.gd")
const DamageResolverType = preload("res://scripts/damage_resolver.gd")
const QShipOpsType = preload("res://scripts/combat/qship_ops.gd")
const SilentRunningType = preload("res://scripts/combat/silent_running.gd")

const BEAT_DEFAULT_CYCLES := 2

var active: bool = false
var player_took_command: bool = false
var paused_on_beat: bool = false
var scenario_id: String = ""
var showcase_title: String = ""
var showcase_kind: String = "lesson" # "lesson" | "book"
var beats: Array = []
var beat_index: int = 0
var cycles_in_beat: int = 0
var beat_target_cycles: int = BEAT_DEFAULT_CYCLES
var _last_action_summary: String = ""


static func is_showcase_id(sc_id: String) -> bool:
	return sc_id.begins_with("showcase_")


static func builtin_showcase_scenarios() -> Array:
	return [
		# =========================================================================
		# 1. SYSTEM LESSON: Impeller Wedges, Broadsides & Rolling Ship
		# =========================================================================
		{
			"id": "showcase_sys_broadside",
			"name": "Watch & Learn: Broadsides, Wedges & Rolling Ship",
			"category": "showcase",
			"showcase_kind": "lesson",
			"description": "AUTOMATED SYSTEM LESSON — Sit back and watch two RMN heavy cruisers demonstrate the core of Honorverse naval combat: protecting vulnerable sidewalls behind impeller wedges, turning to present full missile broadsides, absorbing incoming salvos with layered CM/PD, rolling ship to a fresh broadside, and closing to lethal energy range.",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": ["prince_consort", "crusader"],
			"hostile_fleet": ["conqueror", "bastogne"],
			"side_grade_presets": {
				"friendly": {"TAC": "VETERAN", "EWO": "VETERAN", "ATO": "VETERAN", "HELM": "VETERAN", "ENG": "VETERAN", "CREW": "VETERAN"},
				"hostile": {"TAC": "AVG", "EWO": "AVG", "ATO": "AVG", "HELM": "AVG", "ENG": "AVG", "CREW": "AVG"},
			},
			"ship_overrides": {
				"friendly": [
					{"name": "HMS Fearless", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "honor_harrington"},
					{"name": "HMS Troubadour", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "alistair_mckeon"},
				],
				"hostile": [
					{"name": "PNS Conqueror", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Bastogne", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "RMN Cruiser Division", "facing_deg": 0.0, "rect": {"x": -75.0, "y": -20.0, "w": 32.0, "h": 40.0}},
				{"id": "hz1", "side": "hostile", "name": "PN Cruiser Squadron", "facing_deg": 180.0, "rect": {"x": 43.0, "y": -20.0, "w": 32.0, "h": 40.0}},
			],
			"reinforcements": [],
			"terrain": [],
			"traders": [],
			"primary": {"kind": "defeat_enemies", "target_name": "", "turns": 0},
			"optional": {"kind": "", "target_name": "", "turns": 0},
			"showcase_beats": [
				{
					"title": "The Impeller Wedge & Opening Approach",
					"cycles": 2,
					"trigger": {"kind": "range_lte", "value": 98.0, "timing": "cycle_end", "min_s": 8.0, "max_cycles": 2},
					"heading_mode": "close",
					"alert": "action",
					"fire": false,
					"what": "HMS Fearless and HMS Troubadour are closing at Action Stations. In the Honorverse, every warship rides between two impenetrable gravity planes (roof & belly), leaving only its port and starboard sidewalls open to fire — and its narrow bow/stern 'throats' completely unshielded.",
					"how": "Select a ship, drag its heading arrow to angle 20–30° off the enemy's nose while closing, and set Alert to Action Stations (+1 to crew & defense rolls) once engagement is imminent.",
				},
				{
					"title": "Presenting the Broadside",
					"cycles": 2,
					"trigger": {"kind": "incoming_salvo_near", "value": 45.0, "timing": "instant", "min_s": 6.0, "max_cycles": 3},
					"heading_mode": "broadside",
					"alert": "action",
					"fire": true,
					"what": "Both RMN cruisers now haul around ~70° off the enemy bearing to unmask their full port/starboard missile broadsides. Watch the coordinated salvo lift off — every bearing tube fires together to saturate Havenite defenses.",
					"how": "Turn your ship 55–85° off the target bearing so your broadside arc covers the enemy, then press Launch Salvo (or queue Manual Fire) to synchronize a full broadside volley.",
				},
				{
					"title": "Layered Defense: ECM, Countermissiles & PD",
					"cycles": 2,
					"trigger": {"kind": "sidewall_or_hull_hit", "value": 2.0, "timing": "cycle_end", "min_s": 8.0, "max_cycles": 3},
					"heading_mode": "broadside",
					"alert": "action",
					"fire": true,
					"what": "Incoming Havenite salvos are crossing the gap! Watch the three-layer defense screen work automatically: Electronic Warfare (ECM) degrades enemy lock, Countermissiles (CM) intercept far out, and Point Defense laser clusters engage leakers right before impact.",
					"how": "Keep ships in tight mutual-support formations so escorts share CM/PD coverage, and watch your crew Stamina bar — drop to High Alert during lulls so crews don't exhaust before the decisive volley.",
				},
				{
					"title": "Rolling Ship & Pressing the Advantage",
					"cycles": 2,
					"trigger": {"kind": "hostile_hull_lte", "value": 0.72, "timing": "cycle_end", "min_s": 8.0, "max_cycles": 3},
					"heading_mode": "close",
					"alert": "action",
					"overthrust": true,
					"fire": true,
					"what": "With enemy sidewalls battered and their countermissile magazines thinning, Fearless and Troubadour kick into Overthrust and angle inward to close the range toward lethal energy distance.",
					"how": "If one sidewall takes heavy hits, turn to present your fresh opposite broadside ('rolling ship'). Use Overthrust sparingly to close for the kill or escape — watch for engineering stress!",
				},
				{
					"title": "Energy Range & Decisive Finish",
					"cycles": 3,
					"heading_mode": "broadside",
					"alert": "action",
					"fire": true,
					"what": "Inside energy range, shipboard grasers and lasers carve directly through weakened sidewalls with zero flight time. You can click Continue to watch the cruisers finish the engagement, or click Take Command to fight the climax yourself!",
					"how": "Combine long-range missile softening with a decisive close-in energy pass whenever you hold a speed or sidewall advantage.",
				},
			],
		},
		# =========================================================================
		# 2. SYSTEM LESSON: Nebulae, Silent Running & Sensor Ambush
		# =========================================================================
		{
			"id": "showcase_sys_stealth_ambush",
			"name": "Watch & Learn: Nebulae, Silent Running & Ambush",
			"category": "showcase",
			"showcase_kind": "lesson",
			"description": "AUTOMATED SYSTEM LESSON — Watch a lighter RMN picket force use asteroid/nebula cover, Silent Running, recon probes, and an active sensor ping to spring a devastating crossfire ambush on a heavier Havenite battlecruiser squadron.",
			"builtin": true,
			"stakes": "ordinary",
			"hidden_enemies": false,
			"friendly_fleet": ["courageous", "falcon", "falcon"],
			"hostile_fleet": ["sword", "bastogne"],
			"side_grade_presets": {
				"friendly": {"TAC": "VETERAN", "EWO": "ELITE", "ATO": "VETERAN", "HELM": "VETERAN", "ENG": "VETERAN", "CREW": "VETERAN"},
				"hostile": {"TAC": "AVG", "EWO": "AVG", "ATO": "AVG", "HELM": "AVG", "ENG": "AVG", "CREW": "AVG"},
			},
			"ship_overrides": {
				"friendly": [
					{"name": "HMS Fearless", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Hawkwing", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Kestrel", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
				"hostile": [
					{"name": "PNS Sword of Retribution", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Bastogne", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "Nebula Ambush Cover", "facing_deg": 15.0, "rect": {"x": -75.0, "y": -42.0, "w": 35.0, "h": 38.0}},
				{"id": "hz1", "side": "hostile", "name": "Havenite Patrol Approach", "facing_deg": 180.0, "rect": {"x": 45.0, "y": -12.0, "w": 35.0, "h": 38.0}},
			],
			"reinforcements": [],
			"terrain": [
				{"id": "neb_amb", "kind": "nebula", "name": "Ion Veil", "shape": "ellipse", "density": "dense", "pos": {"x": -35.0, "y": -25.0}, "radius": 62.0, "radius_x": 78.0, "radius_y": 42.0, "rotation_deg": -15.0},
				{"id": "ast_amb", "kind": "asteroid", "name": "Shatter Shoals", "shape": "ellipse", "density": "standard", "pos": {"x": 20.0, "y": 55.0}, "radius": 52.0, "radius_x": 68.0, "radius_y": 30.0, "rotation_deg": 20.0},
			],
			"traders": [],
			"primary": {"kind": "defeat_enemies", "target_name": "", "turns": 0},
			"optional": {"kind": "", "target_name": "", "turns": 0},
			"showcase_beats": [
				{
					"title": "Terrain Cover & Signature Masking",
					"cycles": 2,
					"trigger": {"kind": "range_lte", "value": 95.0, "timing": "cycle_end", "min_s": 8.0, "max_cycles": 2},
					"heading_mode": "flank",
					"alert": "high",
					"silent": true,
					"fire": false,
					"what": "Outgunned by a Havenite battlecruiser, our light cruiser and two destroyers enter Silent Running inside the Ion Veil nebula. Cutting the impeller wedge and hugging dense nebulae slashes gravitic signature so heavier enemies pass by blind.",
					"how": "Toggle Silent Running in the ship's Engineering/Sensor orders before entering enemy sensor range, and position inside dense nebulae or behind asteroid belts to break line of sight.",
				},
				{
					"title": "Active Ping & Target Illumination",
					"cycles": 2,
					"trigger": {"kind": "contact_locked", "value": 1.0, "timing": "cycle_end", "min_s": 5.0, "max_cycles": 2},
					"heading_mode": "flank",
					"alert": "action",
					"silent": false,
					"ping": true,
					"fire": false,
					"what": "Now that the Havenite battlecruiser is committed to its vector, our ships bring their wedges back online at Action Stations and snap an Active Sensor Ping to lock precise fire-control solutions.",
					"how": "Use Active Ping (or launch a Recon Probe toward a suspect bearing) right when you're ready to strike — remember an active ping reveals your own position too!",
				},
				{
					"title": "Springing the Flanking Crossfire",
					"cycles": 2,
					"trigger": {"kind": "salvo_launched", "value": 1.0, "timing": "cycle_end", "min_s": 8.0, "max_cycles": 2},
					"heading_mode": "broadside",
					"alert": "action",
					"fire": true,
					"what": "With lock established, all three RMN ships unleash coordinated missile salvos from the enemy's flank! Because the battlecruiser must defend both its escort and its exposed broadside simultaneously, its PD is split.",
					"how": "Always try to attack from an oblique flank or split your squadron into two converging vectors so the enemy can't angle one clean sidewall against all incoming fire.",
				},
				{
					"title": "High-Speed Evasion & Re-Engagement",
					"cycles": 2,
					"heading_mode": "kite",
					"alert": "action",
					"overthrust": true,
					"fire": true,
					"what": "Light ships never trade slugs stationary with a battlecruiser. Watch our destroyers use their superior acceleration to open range while firing follow-up salvos as the heavier ship struggles to turn.",
					"how": "When out-tonned, kite at the edge of your missile envelope and let superior acceleration dictate range — or click Take Command to fly the ambush yourself!",
				},
			],
		},
		# =========================================================================
		# 3. SYSTEM LESSON: Podnoughts, Saturation Salvos & CLACs
		# =========================================================================
		{
			"id": "showcase_sys_pods_lacs",
			"name": "Watch & Learn: Podnoughts, Pods & CLAC Strike Wings",
			"category": "showcase",
			"showcase_kind": "lesson",
			"description": "AUTOMATED SYSTEM LESSON — Witness the late-war Honorverse tactical revolution: an RMN Medusa-class Podnought (SD(P)) and Minotaur-class CLAC unleashing rolled missile-pod saturation salvos and Shrike/Ferret LAC wings against a traditional Havenite Wall of Battle.",
			"builtin": true,
			"stakes": "must_hold",
			"hidden_enemies": false,
			"friendly_fleet": ["medusa_sdp", "minotaur_clac", "roland_ddp"],
			"hostile_fleet": ["mars_b", "sword", "conqueror"],
			"side_grade_presets": {
				"friendly": {"TAC": "ELITE", "EWO": "VETERAN", "ATO": "VETERAN", "HELM": "VETERAN", "ENG": "VETERAN", "CREW": "VETERAN"},
				"hostile": {"TAC": "AVG", "EWO": "AVG", "ATO": "AVG", "HELM": "AVG", "ENG": "AVG", "CREW": "AVG"},
			},
			"ship_overrides": {
				"friendly": [
					{"name": "HMS Medusa (SD-451)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "honor_harrington"},
					{"name": "HMS Minotaur (CLAC-01)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Roland (DDP-14)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
				"hostile": [
					{"name": "PNS Mars", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Sword", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Conqueror", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "Eighth Fleet Task Group", "facing_deg": 0.0, "rect": {"x": -90.0, "y": -25.0, "w": 35.0, "h": 50.0}},
				{"id": "hz1", "side": "hostile", "name": "Havenite Wall Squadron", "facing_deg": 180.0, "rect": {"x": 55.0, "y": -25.0, "w": 35.0, "h": 50.0}},
			],
			"reinforcements": [],
			"terrain": [],
			"traders": [],
			"primary": {"kind": "defeat_enemies", "target_name": "", "turns": 0},
			"optional": {"kind": "", "target_name": "", "turns": 0},
			"showcase_beats": [
				{
					"title": "The Podnought & CLAC Revolution",
					"cycles": 2,
					"trigger": {"kind": "pods_deployed", "value": 1.0, "timing": "cycle_end", "min_s": 5.0, "max_cycles": 2},
					"heading_mode": "broadside",
					"alert": "action",
					"roll_pods": true,
					"fire": false,
					"what": "HMS Medusa (SD(P)) and HMS Roland (DD(P)) carry expendable missile pods in internal bays. Instead of being capped by hull launcher tubes, they roll pods directly into open space behind the wedge so dozens of missiles can ignite in one crushing wave.",
					"how": "Select a Podnought (SD(P) or DD(P)) and enable Auto-Roll Pods (or open the Pods drawer) to deploy patterns ahead of your decisive salvo.",
				},
				{
					"title": "Saturation Volley Ignition",
					"cycles": 2,
					"trigger": {"kind": "salvo_launched", "value": 1.0, "timing": "cycle_end", "min_s": 8.0, "max_cycles": 2},
					"heading_mode": "broadside",
					"alert": "action",
					"roll_pods": true,
					"fire": true,
					"what": "Watch the rolled pods light off alongside shipboard broadsides! Even a Havenite battleship's heavy CM/PD screen can only shoot down so many birds per cycle — everything above that saturation threshold slams straight into enemy sidewalls.",
					"how": "Time pod ignition delays so your pod missiles and hull salvos arrive on target in the same second, overwhelming point defense in one spike.",
				},
				{
					"title": "Holding Standoff & Sustained Pod Fire",
					"cycles": 2,
					"trigger": {"kind": "hostile_hull_lte", "value": 0.80, "timing": "cycle_end", "min_s": 8.0, "max_cycles": 3},
					"heading_mode": "kite",
					"alert": "action",
					"roll_pods": true,
					"fire": true,
					"what": "Podnoughts and CLACs win at long standoff range. Notice how our task group maintains broadside bearing and distance — keeping the fragile Minotaur CLAC far outside enemy graser range while pods and LACs do the heavy lifting.",
					"how": "Keep CLACs behind your Wall of Battle, screen them with escorts, and never let conventional battleships close into energy range against your carriers.",
				},
				{
					"title": "Overwhelming the Wall",
					"cycles": 3,
					"heading_mode": "broadside",
					"alert": "action",
					"roll_pods": true,
					"fire": true,
					"what": "With enemy defenses saturated and multiple hulls crippled, the Eighth Fleet doctrine has dismantled a traditional Wall of Battle without risking a close-range slugfest. Continue watching or click Take Command!",
					"how": "In 4X campaigns, prioritize Propulsion + Logistics + Missiles in BuRes to unlock SD(P)s, CLACs, and Multi-Drive Missiles early.",
				},
			],
		},
		# =========================================================================
		# 4. BOOK BATTLE SPECTACLE: Battle of Basilisk (On Basilisk Station)
		# =========================================================================
		{
			"id": "showcase_book_basilisk",
			"name": "Book Spectacle: Battle of Basilisk (On Basilisk Station)",
			"category": "showcase",
			"showcase_kind": "book",
			"description": "AUTOMATED BOOK SPECTACLE — Sit back and watch Captain Honor Harrington's iconic duel from On Basilisk Station: the light cruiser HMS Fearless (CL-56) charging headlong through missile fire to kill the disguised Havenite Q-ship PNS Sirius at point-blank energy range.",
			"builtin": true,
			"stakes": "must_hold",
			"hidden_enemies": false,
			"friendly_fleet": ["prince_consort"],
			"hostile_fleet": ["wayfarer_q"],
			"side_grade_presets": {
				"friendly": {"TAC": "ELITE", "EWO": "VETERAN", "ATO": "ELITE", "HELM": "ELITE", "ENG": "VETERAN", "CREW": "ELITE"},
				"hostile": {"TAC": "VETERAN", "EWO": "AVG", "ATO": "AVG", "HELM": "AVG", "ENG": "AVG", "CREW": "AVG"},
			},
			"ship_overrides": {
				"friendly": [
					{"name": "HMS Fearless (CL-56)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "honor_harrington"},
				],
				"hostile": [
					{"name": "PNS Sirius (Q-Ship)", "hull_pct": 68, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
			},
			"unmask_hostiles": true,
			"disable_hostile_lacs": true,
			"initial_closing_speed": 1.3,
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "HMS Fearless Intercept", "facing_deg": 0.0, "rect": {"x": -38.0, "y": -8.0, "w": 14.0, "h": 16.0}},
				{"id": "hz1", "side": "hostile", "name": "PNS Sirius Raider Vector", "facing_deg": 180.0, "rect": {"x": 24.0, "y": -8.0, "w": 14.0, "h": 16.0}},
			],
			"reinforcements": [],
			"terrain": [
				{"id": "st_bas_s", "kind": "station", "name": "Basilisk Terminus", "pos": {"x": -10.0, "y": 55.0}, "radius": 14.0},
				{"id": "ast_bas_s", "kind": "asteroid", "name": "Outer Shoals", "shape": "ellipse", "density": "standard", "pos": {"x": 20.0, "y": -55.0}, "radius": 55.0, "radius_x": 70.0, "radius_y": 24.0, "rotation_deg": -12.0},
			],
			"traders": [],
			"primary": {"kind": "defeat_enemies", "target_name": "", "turns": 0},
			"optional": {"kind": "", "target_name": "", "turns": 0},
			"showcase_beats": [
				{
					"title": "On Basilisk Station — The Ambush Unmasked",
					"cycles": 1,
					"trigger": {"kind": "range_lte", "value": 42.0, "timing": "cycle_end", "min_s": 6.0, "max_cycles": 2},
					"heading_mode": "beam_charge",
					"alert": "action",
					"overthrust": true,
					"fire": true,
					"what": "PNS Sirius has dropped her merchant disguise, revealing a heavily armed Havenite Q-ship with far heavier missile broadsides than Honor Harrington's stripped-down light cruiser HMS Fearless. At long range, Fearless cannot win a missile duel.",
					"how": "When facing a heavier missile-armed opponent with weaker close-in armor or speed, commit to a direct high-G intercept vector immediately instead of lingering in their missile kill zone.",
				},
				{
					"title": "Charging Through the Storm",
					"cycles": 1,
					"trigger": {"kind": "range_lte", "value": 7.5, "timing": "instant", "min_s": 4.0, "max_cycles": 4},
					"heading_mode": "beam_charge",
					"alert": "action",
					"overthrust": true,
					"fire": true,
					"what": "Honor pushes Fearless straight into Overthrust directly down Sirius's throat, letting her Elite crew fight off incoming missile salvos with countermissiles and point defense while closing rapidly toward point-blank beam range.",
					"how": "Use Action Stations + Overthrust during the high-risk approach window so you spend as few cycles as possible inside enemy missile range before reaching energy weapons distance.",
				},
				{
					"title": "Crossing Into Energy Range",
					"cycles": 2,
					"trigger": {"kind": "beam_contact", "value": 1.0, "timing": "instant", "min_s": 3.5, "max_cycles": 3},
					"heading_mode": "beam_slash",
					"alert": "action",
					"overthrust": true,
					"fire": true,
					"what": "Fearless slams inside energy range (<= 5 hexes) and swings her broadside across PNS Sirius! Up close, a fast warship's grasers and lasers shred a converted merchant hull far faster than long-range missiles ever could.",
					"how": "Keep your bow driving straight at the target until you cross inside ~5 hexes (energy reach), then snap ~75° broadside to unleash your full laser and graser battery at point-blank range.",
				},
				{
					"title": "The Killing Pass — How to Pull It Off",
					"cycles": 3,
					"heading_mode": "beam_slash",
					"alert": "action",
					"fire": true,
					"what": "HMS Fearless hammers Sirius at point-blank quarters just as Honor did in the novel. You can sit back and watch the finish, or hit Take Command right now to fly the final pass yourself!",
					"how": "To replicate Honor's Basilisk tactic in your own games: pick high-accel cruisers, go Action Stations + Overthrust straight at the target to close fast, then snap into a broadside slash inside ~5 hexes.",
				},
			],
		},
		# =========================================================================
		# 5. BOOK BATTLE SPECTACLE: First Battle of Yeltsin (The Honor of the Queen)
		# =========================================================================
		{
			"id": "showcase_book_yeltsin",
			"name": "Book Spectacle: First Battle of Yeltsin (Honor of the Queen)",
			"category": "showcase",
			"showcase_kind": "book",
			"description": "AUTOMATED BOOK SPECTACLE — Watch Captain Honor Harrington's HMS Fearless (CA-286) lead RMN and Grayson cruisers in front of Blackbird Yard to stop the Masadan/Havenite battlecruiser MNS Thunder of God and her escorts.",
			"builtin": true,
			"stakes": "must_hold",
			"hidden_enemies": false,
			"friendly_fleet": ["prince_consort", "crusader", "apollo", "courageous", "courageous"],
			"hostile_fleet": ["sword", "conqueror", "brilliance", "bastogne"],
			"side_grade_presets": {
				"friendly": {"TAC": "VETERAN", "EWO": "VETERAN", "ATO": "VETERAN", "HELM": "VETERAN", "ENG": "VETERAN", "CREW": "VETERAN"},
				"hostile": {"TAC": "AVG", "EWO": "AVG", "ATO": "AVG", "HELM": "AVG", "ENG": "AVG", "CREW": "AVG"},
			},
			"ship_overrides": {
				"friendly": [
					{"name": "HMS Fearless (CA-286)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "honor_harrington"},
					{"name": "HMS Troubadour", "hull_pct": 95, "impeller_damage": 0, "mag_pct": 95, "start_mode": "normal", "commander_id": "alistair_mckeon"},
					{"name": "HMS Apollo", "hull_pct": 95, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "GNS Covington", "hull_pct": 90, "impeller_damage": 0, "mag_pct": 90, "start_mode": "normal", "commander_id": ""},
					{"name": "GNS Madrigal", "hull_pct": 90, "impeller_damage": 0, "mag_pct": 90, "start_mode": "normal", "commander_id": ""},
				],
				"hostile": [
					{"name": "MNS Thunder of God", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "MNS Principality", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "MNS Cherubim", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "MNS Seraphim", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "Blackbird Yard Defense Line", "facing_deg": 0.0, "rect": {"x": -78.0, "y": -35.0, "w": 34.0, "h": 70.0}},
				{"id": "hz1", "side": "hostile", "name": "Masadan Strike Force", "facing_deg": 180.0, "rect": {"x": 44.0, "y": -35.0, "w": 34.0, "h": 70.0}},
			],
			"reinforcements": [],
			"terrain": [
				{"id": "st_bb_s", "kind": "station", "name": "Blackbird Yard", "pos": {"x": -145.0, "y": 0.0}, "radius": 18.0},
			],
			"traders": [],
			"primary": {"kind": "defeat_enemies", "target_name": "", "turns": 0},
			"optional": {"kind": "", "target_name": "", "turns": 0},
			"showcase_beats": [
				{
					"title": "The Honor of the Queen — Holding Blackbird Yard",
					"cycles": 2,
					"trigger": {"kind": "salvo_launched", "value": 1.0, "timing": "cycle_end", "min_s": 8.0, "max_cycles": 2},
					"heading_mode": "broadside",
					"alert": "action",
					"fire": true,
					"what": "MNS Thunder of God — a full Havenite-built battlecruiser — bears down on Grayson's orbital yards. Honor's allied RMN and Grayson cruisers form a unified battle line in front of Blackbird Yard to intercept before the enemy can bombard Grayson.",
					"how": "When defending a fixed objective or station, form a cohesive line ahead of it so all ships share CM/PD coverage and present synchronized broadsides.",
				},
				{
					"title": "Concentrated Salvos Against the Escorts",
					"cycles": 2,
					"trigger": {"kind": "sidewall_or_hull_hit", "value": 2.0, "timing": "cycle_end", "min_s": 8.0, "max_cycles": 3},
					"heading_mode": "broadside",
					"alert": "action",
					"fire": true,
					"what": "Watch the allied cruisers focus their missile broadsides together. Stripping away the enemy's cruiser screen first denies Thunder of God overlapping point defense and leaves the battlecruiser isolated.",
					"how": "Select multiple friendly ships and issue a shared Manual Fire order on one priority target to punch through enemy point defense instead of spreading fire thinly.",
				},
				{
					"title": "Absorbing Capital-Ship Fire",
					"cycles": 2,
					"trigger": {"kind": "hostile_hull_lte", "value": 0.70, "timing": "cycle_end", "min_s": 8.0, "max_cycles": 3},
					"heading_mode": "close",
					"alert": "action",
					"fire": true,
					"what": "A battlecruiser's broadside can cripple a light cruiser in a single volley. By keeping the heavier RMN cruisers (Fearless, Troubadour) forward while lighter Grayson ships support on the flanks, the line survives the hammer blows.",
					"how": "Put your heaviest sidewalls at the point of contact and rotate battered ships back or roll them to a fresh broadside before their hull integrity fails.",
				},
				{
					"title": "Breaking the Masadan Assault",
					"cycles": 3,
					"heading_mode": "broadside",
					"alert": "action",
					"fire": true,
					"what": "With superior Manticoran fire control and Grayson grit, the allied squadron batters the Masadan force back from Blackbird Yard. Watch the climax unfold or click Take Command to lead Fearless yourself!",
					"how": "Even when out-gunned by a single heavier flagship, disciplined focus fire and overlapping mutual defense let a cruiser squadron defeat a battlecruiser.",
				},
			],
		},
		# =========================================================================
		# 6. BOOK BATTLE SPECTACLE: Battle of Hancock Station (Classic RMN BC Doctrine)
		# =========================================================================
		{
			"id": "showcase_book_hancock",
			"name": "Book Spectacle: Battle of Hancock (RMN Battlecruiser Doctrine)",
			"category": "showcase",
			"showcase_kind": "book",
			"description": "AUTOMATED BOOK SPECTACLE — Watch an elite Manticoran Battlecruiser Squadron (HMS Nike, HMS Reliant, HMS Star Knight) demonstrate classic RMN high-velocity standoff kiting and Crossing-the-T broadside discipline against a heavier Havenite raiding force.",
			"builtin": true,
			"stakes": "must_hold",
			"hidden_enemies": false,
			"friendly_fleet": ["star_knight", "reliant", "reliant"],
			"hostile_fleet": ["mars_b", "sword", "conqueror", "brilliance"],
			"side_grade_presets": {
				"friendly": {"TAC": "ELITE", "EWO": "ELITE", "ATO": "VETERAN", "HELM": "ELITE", "ENG": "VETERAN", "CREW": "ELITE"},
				"hostile": {"TAC": "AVG", "EWO": "AVG", "ATO": "AVG", "HELM": "AVG", "ENG": "AVG", "CREW": "AVG"},
			},
			"ship_overrides": {
				"friendly": [
					{"name": "HMS Nike (BC-413)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": "honor_harrington"},
					{"name": "HMS Reliant (BC-408)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "HMS Star Knight (BC-410)", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
				"hostile": [
					{"name": "PNS Mars", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Sword", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Conqueror", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
					{"name": "PNS Brilliance", "hull_pct": 100, "impeller_damage": 0, "mag_pct": 100, "start_mode": "normal", "commander_id": ""},
				],
			},
			"zones": [
				{"id": "fz1", "side": "friendly", "name": "RMN Battlecruiser Squadron", "facing_deg": -20.0, "rect": {"x": -82.0, "y": 20.0, "w": 36.0, "h": 45.0}},
				{"id": "hz1", "side": "hostile", "name": "Havenite Raiding Force", "facing_deg": 180.0, "rect": {"x": 48.0, "y": -20.0, "w": 36.0, "h": 55.0}},
			],
			"reinforcements": [],
			"terrain": [],
			"traders": [],
			"primary": {"kind": "defeat_enemies", "target_name": "", "turns": 0},
			"optional": {"kind": "", "target_name": "", "turns": 0},
			"showcase_beats": [
				{
					"title": "Battle of Hancock — Outnumbered, Not Outclassed",
					"cycles": 2,
					"trigger": {"kind": "salvo_launched", "value": 1.0, "timing": "cycle_end", "min_s": 8.0, "max_cycles": 2},
					"heading_mode": "flank",
					"alert": "action",
					"fire": true,
					"what": "Three Manticoran battlecruisers face a heavier Havenite force anchored by a battleship. Rather than charging head-on into battleship armor, HMS Nike leads her division on an oblique high-speed arc across the Havenite front.",
					"how": "Use battlecruisers' superior acceleration to control engagement geometry — fight on the diagonal where your faster ships dictate range and firing arcs.",
				},
				{
					"title": "Standoff Kiting & Range Control",
					"cycles": 2,
					"trigger": {"kind": "sidewall_or_hull_hit", "value": 2.0, "timing": "cycle_end", "min_s": 8.0, "max_cycles": 3},
					"heading_mode": "kite",
					"alert": "action",
					"fire": true,
					"what": "Watch Nike's division hold optimal missile standoff while hammering the leading Havenite hulls. Superior Manticoran missile range and fire-control accuracy bleed the heavier enemy before they can close to energy distance.",
					"how": "Turn ~100° off the enemy bearing to kite while keeping your broadside bearing — the enemy must chase into your missiles while their own salvos burn extra drive time.",
				},
				{
					"title": "Crossing the T & Exploiting Broken Sidewalls",
					"cycles": 2,
					"trigger": {"kind": "hostile_hull_lte", "value": 0.72, "timing": "cycle_end", "min_s": 8.0, "max_cycles": 3},
					"heading_mode": "broadside",
					"alert": "action",
					"fire": true,
					"what": "With Havenite escorts damaged and their formation stretched out, the RMN battlecruisers tighten their turn to pour synchronized broadsides into the exposed flanks.",
					"how": "Watch enemy status bars — once a capital ship's sidewalls drop or its escorts fall, pivot back onto a broadside course to finish it before it can disengage.",
				},
				{
					"title": "Command the Finishing Pass",
					"cycles": 3,
					"heading_mode": "close",
					"alert": "action",
					"fire": true,
					"what": "Nike, Reliant, and Star Knight press in to wrap up the engagement. Click Continue to watch the finale, or click Take Command to test RMN battlecruiser doctrine yourself!",
					"how": "Remember the core battlecruiser rule: speed is armor. Never let slower wallers trap you at point-blank range until you have already broken their screen.",
				},
			],
		},
	]


var _unmask_hostiles: bool = false
var _disable_hostile_lacs: bool = false
var _initial_closing_speed: float = 0.0
var _hostile_override_names: Array = []
var _guidance_accum: float = 0.0
var _trigger_accum: float = 0.0
var _beat_start_time: float = 0.0
var _beat_start_friendly_mag: int = 0
var _beat_start_sw_lost: int = 0
var _beat_start_hostiles_alive: int = 0
var _pending_cycle_advance: bool = false


func start_from_scenario(sc: Dictionary) -> bool:
	reset()
	var raw_beats: Array = sc.get("showcase_beats", []) as Array
	if raw_beats.is_empty():
		return false
	active = true
	player_took_command = false
	paused_on_beat = true
	scenario_id = str(sc.get("id", ""))
	showcase_title = str(sc.get("name", "Watch & Learn Showcase"))
	showcase_kind = str(sc.get("showcase_kind", "lesson"))
	_unmask_hostiles = bool(sc.get("unmask_hostiles", false))
	_disable_hostile_lacs = bool(sc.get("disable_hostile_lacs", false))
	_initial_closing_speed = float(sc.get("initial_closing_speed", 0.0))
	_hostile_override_names = []
	var ov_h: Array = (sc.get("ship_overrides", {}) as Dictionary).get("hostile", []) as Array
	for ov_raw in ov_h:
		_hostile_override_names.append(str((ov_raw as Dictionary).get("name", "")))
	beats = raw_beats.duplicate(true)
	beat_index = 0
	cycles_in_beat = 0
	beat_target_cycles = maxi(1, int((beats[0] as Dictionary).get("cycles", BEAT_DEFAULT_CYCLES)))
	_last_action_summary = ""
	_guidance_accum = 0.0
	_trigger_accum = 0.0
	_beat_start_time = 0.0
	_beat_start_friendly_mag = 0
	_beat_start_sw_lost = 0
	_beat_start_hostiles_alive = 0
	_pending_cycle_advance = false
	return true


func prepare_battle(g) -> void:
	if not is_active() or g == null:
		return
	if _unmask_hostiles or _disable_hostile_lacs:
		for i in range((g.hostiles as Array).size()):
			var h: Dictionary = g.hostiles[i]
			if _unmask_hostiles:
				if QShipOpsType.is_disguised(h):
					QShipOpsType.unmask_ship(h, "scan")
				h["q_alpha_ready"] = false
				if i < _hostile_override_names.size() and str(_hostile_override_names[i]) != "":
					h["name"] = str(_hostile_override_names[i])
			if _disable_hostile_lacs:
				h["clac_carrier"] = false
				h["lac_embarked"] = []
				h["lac_bays_max"] = 0
	if _initial_closing_speed > 0.01:
		var f_mid: Vector2 = g._centroid(g.friendlies)
		var h_mid: Vector2 = g._centroid(g.hostiles)
		var f_dir: Vector2 = (h_mid - f_mid).normalized() if f_mid.distance_to(h_mid) > 0.1 else Vector2.RIGHT
		for f_raw in (g.friendlies as Array):
			var fd: Dictionary = f_raw
			var fcap: float = float(fd.get("max_speed", _initial_closing_speed))
			fd["facing"] = f_dir.angle()
			fd["plan_facing"] = f_dir.angle()
			fd["vel"] = f_dir * minf(_initial_closing_speed, fcap * 0.85)
		for h_raw in (g.hostiles as Array):
			var hd: Dictionary = h_raw
			var hcap: float = float(hd.get("max_speed", _initial_closing_speed))
			hd["facing"] = (-f_dir).angle()
			hd["plan_facing"] = (-f_dir).angle()
			hd["vel"] = (-f_dir) * minf(_initial_closing_speed * 0.55, hcap * 0.55)
	on_beat_started(g)


func on_beat_started(g) -> void:
	if g == null:
		return
	_beat_start_time = float(g.game_time)
	_beat_start_friendly_mag = _total_friendly_mag(g)
	_beat_start_sw_lost = _total_sw_lost(g)
	_beat_start_hostiles_alive = _living_count(g.hostiles)
	_trigger_accum = 0.0
	_guidance_accum = 0.0
	_pending_cycle_advance = false


func on_beat_resumed(g) -> void:
	on_beat_started(g)


func _total_friendly_mag(g) -> int:
	var tot: int = 0
	for f_raw in (g.friendlies as Array):
		var fd: Dictionary = f_raw
		tot += int(fd.get("magazine", 0))
	return tot


func _total_sw_lost(g) -> int:
	var tot: int = 0
	for list_raw in [g.friendlies, g.hostiles]:
		for s_raw in (list_raw as Array):
			var sd: Dictionary = s_raw
			var sw_d: Dictionary = sd.get("sidewall_lost", {}) as Dictionary
			tot += int(sw_d.get("port", 0)) + int(sw_d.get("starboard", 0))
	return tot


func _living_count(ships: Array) -> int:
	var cnt: int = 0
	for s_raw in ships:
		if bool((s_raw as Dictionary).get("alive", false)):
			cnt += 1
	return cnt


func _min_living_range(g) -> float:
	var best: float = INF
	for f_raw in (g.friendlies as Array):
		var fd: Dictionary = f_raw
		if not bool(fd.get("alive", false)):
			continue
		var fpos: Vector2 = Vector2(fd["pos"])
		for h_raw in (g.hostiles as Array):
			var hd: Dictionary = h_raw
			if not bool(hd.get("alive", false)):
				continue
			best = minf(best, fpos.distance_to(Vector2(hd["pos"])))
	return best


func _check_trigger(g, trig: Dictionary) -> bool:
	if g == null or trig.is_empty():
		return false
	var kind: String = str(trig.get("kind", "cycles"))
	var val: float = float(trig.get("value", 0.0))
	match kind:
		"range_lte":
			return _min_living_range(g) <= val
		"range_gte":
			var mr: float = _min_living_range(g)
			return mr < INF and mr >= val
		"beam_contact":
			for list_raw in [g.friendlies, g.hostiles]:
				for s_raw in (list_raw as Array):
					var sd: Dictionary = s_raw
					if bool(sd.get("alive", false)) and float(sd.get("beam_ready_at", 0.0)) > _beat_start_time + 0.05:
						return true
			return false
		"incoming_salvo_near":
			for m_raw in (g.missiles as Array):
				var m: Dictionary = m_raw
				if bool(m.get("dead", false)) or bool(m.get("lost", false)) or bool(m.get("probe", false)):
					continue
				if not bool(g._is_hostile_salvo(m)):
					continue
				var mpos: Vector2 = Vector2(m["pos"])
				for f_raw in (g.friendlies as Array):
					var fd: Dictionary = f_raw
					if bool(fd.get("alive", false)) and mpos.distance_to(Vector2(fd["pos"])) <= val:
						return true
			return false
		"salvo_launched":
			if _total_friendly_mag(g) < _beat_start_friendly_mag:
				return true
			for m_raw2 in (g.missiles as Array):
				var m2: Dictionary = m_raw2
				if bool(m2.get("dead", false)) or bool(m2.get("probe", false)):
					continue
				if not bool(g._is_hostile_salvo(m2)):
					return true
			return false
		"pods_deployed":
			if g.pod_ops != null:
				var pst: Dictionary = g.pod_ops.staged_pod_summary("friendly", [])
				return int(pst.get("fleet_pods", pst.get("pods", 0))) > 0
			return false
		"contact_locked":
			for h_raw in (g.hostiles as Array):
				var hd: Dictionary = h_raw
				if bool(hd.get("alive", false)) and bool(g.contact_manager.can_target("friendly", str(hd["id"]))):
					return true
			return false
		"sidewall_or_hull_hit":
			if _total_sw_lost(g) - _beat_start_sw_lost >= int(round(val)):
				return true
			for list_raw2 in [g.friendlies, g.hostiles]:
				for s_raw2 in (list_raw2 as Array):
					var sd2: Dictionary = s_raw2
					if bool(sd2.get("alive", false)) and float(g._health_fraction(sd2)) < 0.90:
						return true
			return false
		"hostile_hull_lte":
			if _living_count(g.hostiles) < _beat_start_hostiles_alive:
				return true
			var min_hp: float = 1.0
			for h_raw2 in (g.hostiles as Array):
				var hd2: Dictionary = h_raw2
				if bool(hd2.get("alive", false)):
					min_hp = minf(min_hp, float(g._health_fraction(hd2)))
			return min_hp <= val
	return false


func _beat_max_cycles(b: Dictionary) -> int:
	var trig: Dictionary = b.get("trigger", {}) as Dictionary
	var fallback: int = maxi(1, int(b.get("cycles", BEAT_DEFAULT_CYCLES)))
	return maxi(1, int(trig.get("max_cycles", fallback)))


func reset() -> void:
	active = false
	player_took_command = false
	paused_on_beat = false
	scenario_id = ""
	showcase_title = ""
	showcase_kind = "lesson"
	beats = []
	beat_index = 0
	cycles_in_beat = 0
	beat_target_cycles = BEAT_DEFAULT_CYCLES
	_last_action_summary = ""
	_guidance_accum = 0.0
	_trigger_accum = 0.0
	_beat_start_time = 0.0
	_beat_start_friendly_mag = 0
	_beat_start_sw_lost = 0
	_beat_start_hostiles_alive = 0
	_pending_cycle_advance = false


func is_active() -> bool:
	return active and not player_took_command


func take_command() -> void:
	player_took_command = true
	paused_on_beat = false


func current_beat() -> Dictionary:
	if beats.is_empty():
		return {}
	return beats[clampi(beat_index, 0, beats.size() - 1)] as Dictionary


func is_final_beat() -> bool:
	return beats.is_empty() or beat_index >= beats.size() - 1


func resume_from_beat() -> void:
	if not is_active():
		return
	paused_on_beat = false
	cycles_in_beat = 0
	_pending_cycle_advance = false
	var b := current_beat()
	beat_target_cycles = _beat_max_cycles(b)


func on_cycle_finished(g = null) -> String:
	# Returns "continue" (auto-commit next cycle) or "pause_beat" (show next beat).
	if not is_active():
		return ""
	cycles_in_beat += 1
	if is_final_beat():
		return "continue"
	var b := current_beat()
	var trig: Dictionary = b.get("trigger", {}) as Dictionary
	var max_c: int = _beat_max_cycles(b)
	var min_s: float = float(trig.get("min_s", 0.0))
	var elapsed: float = (float(g.game_time) - _beat_start_time) if g != null else 999.0
	var trigger_hit: bool = _pending_cycle_advance or cycles_in_beat >= max_c
	if not trigger_hit and g != null and not trig.is_empty() and elapsed >= min_s:
		trigger_hit = _check_trigger(g, trig)
	if not trigger_hit:
		return "continue"
	beat_index += 1
	cycles_in_beat = 0
	_pending_cycle_advance = false
	beat_target_cycles = _beat_max_cycles(current_beat())
	paused_on_beat = true
	return "pause_beat"


func status() -> Dictionary:
	var b := current_beat()
	return {
		"active": is_active(),
		"paused_on_beat": paused_on_beat,
		"player_took_command": player_took_command,
		"title": showcase_title,
		"kind": showcase_kind,
		"beat_num": beat_index + 1,
		"beat_total": beats.size(),
		"is_final": is_final_beat(),
		"beat_title": str(b.get("title", "")),
		"what": str(b.get("what", "")),
		"how": str(b.get("how", "")),
		"cycles_in_beat": cycles_in_beat,
		"beat_target_cycles": beat_target_cycles,
		"action_summary": _last_action_summary,
	}


# Automated Friendly Tactical Pilot — executes current beat's doctrine & maneuvers cleanly
# using native Playtest ship order fields (plan_facing, plan_thrust, fire_queued, auto_roll_pods, etc.).
func issue_friendly_orders(g) -> void:
	if not is_active() or g == null:
		return
	var b := current_beat()
	var h_mode: String = str(b.get("heading_mode", "broadside"))
	var want_alert: String = str(b.get("alert", "action"))
	var want_overthrust: bool = bool(b.get("overthrust", false))
	var want_silent: bool = bool(b.get("silent", false))
	var want_fire: bool = bool(b.get("fire", true))
	var want_pods: bool = bool(b.get("roll_pods", false))
	var want_ping: bool = bool(b.get("ping", false)) and cycles_in_beat == 0

	var alive_hostiles: Array = []
	for h_raw in (g.hostiles as Array):
		var hd: Dictionary = h_raw
		if bool(hd.get("alive", false)):
			alive_hostiles.append(hd)
	if alive_hostiles.is_empty():
		return

	# Pick a shared focus-fire primary target (closest hostile to friendly centroid)
	var f_mid: Vector2 = g._centroid(g.friendlies)
	var primary_tgt: Dictionary = alive_hostiles[0] as Dictionary
	var best_d: float = 1e9
	for h_raw2 in alive_hostiles:
		var hd2: Dictionary = h_raw2
		var d2: float = f_mid.distance_to(Vector2(hd2["pos"]))
		if d2 < best_d:
			best_d = d2
			primary_tgt = hd2

	var pinged_once: bool = false
	var fired_n: int = 0
	for i in range((g.friendlies as Array).size()):
		var s: Dictionary = g.friendlies[i]
		if not bool(s.get("alive", false)):
			continue
		s["alert"] = want_alert
		s["overthrust"] = want_overthrust and not want_silent
		if want_silent:
			s["silent_wanted"] = true
			SilentRunningType.go_silent(s)
		else:
			s["silent_wanted"] = false
			SilentRunningType.go_loud(s, float(g.game_time))
		if want_pods and bool(s.get("pod_layer", false)):
			s["auto_roll_pods"] = true
			s["auto_roll_hold"] = false
			s["auto_roll_mt"] = "standard"
		if want_ping and not pinged_once:
			s["ping_queued"] = true
			pinged_once = true

		var spos: Vector2 = Vector2(s["pos"])
		var tpos: Vector2 = Vector2(primary_tgt["pos"])
		var tvel: Vector2 = Vector2(primary_tgt.get("vel", Vector2.ZERO))
		var to_tgt: Vector2 = tpos - spos
		var dist: float = to_tgt.length()
		var lead_pos: Vector2 = tpos + tvel * clampf(dist / 22.0, 0.5, 4.0)
		var lead_ang: float = (lead_pos - spos).angle() if spos.distance_to(lead_pos) > 0.01 else float(s.get("facing", 0.0))
		var base_ang: float = to_tgt.angle() if dist > 0.01 else float(s.get("facing", 0.0))
		var side_sign: float = 1.0 if (i % 2 == 0) else -1.0
		var beam_r: float = maxf(2.0, float(BeamOpsType.beam_reach(s)))
		var desired_ang: float = base_ang
		var desired_thrust: float = 0.85
		match h_mode:
			"beam_charge", "beam_slash":
				var pv: Dictionary = _compute_beam_intercept(s, primary_tgt, beam_r, side_sign)
				desired_ang = float(pv["ang"])
				desired_thrust = float(pv["thrust"])
			"close":
				desired_ang = lead_ang + deg_to_rad(12.0 * side_sign)
				desired_thrust = 1.0
			"broadside":
				desired_ang = base_ang + deg_to_rad(68.0 * side_sign)
				desired_thrust = 0.75
			"kite":
				desired_ang = base_ang + deg_to_rad(105.0 * side_sign)
				desired_thrust = 0.90
			"flank":
				desired_ang = base_ang + deg_to_rad(42.0)
				desired_thrust = 0.85
			_:
				desired_ang = base_ang + deg_to_rad(65.0 * side_sign)
		var final_thrust: float = 0.25 if want_silent else desired_thrust
		s["plan_facing"] = desired_ang
		s["plan_thrust"] = final_thrust
		s["coast"] = want_silent
		# Sync formation anchor if this ship is in a formation so formation_ops doesn't overwrite our orders
		var form: Dictionary = g._formation_of(s)
		if not form.is_empty():
			var anc: Dictionary = form.get("anchor", {}) as Dictionary
			if not anc.is_empty():
				anc["plan_facing"] = desired_ang
				anc["plan_thrust"] = final_thrust
				anc["coast"] = want_silent
				anc["dest"] = null

		# Queue coordinated broadside fire when enabled and within missile envelope
		if want_fire and not want_silent and dist <= 165.0 and int(s.get("magazine", 0)) > 0:
			s["fire_queued"] = true
			s["fire_target_id"] = str(primary_tgt["id"])
			s["fire_count"] = -1
			fired_n += 1
		else:
			s["fire_queued"] = false

	# Keep camera smoothly framing the engagement
	g.cam_follow = true
	_last_action_summary = "%s · %d ship%s firing" % [h_mode.capitalize(), fired_n, "" if fired_n == 1 else "s"] if fired_n > 0 else "%s maneuver" % h_mode.capitalize()


func _compute_beam_intercept(s: Dictionary, tgt: Dictionary, beam_r: float, side_sign: float) -> Dictionary:
	var spos: Vector2 = Vector2(s["pos"])
	var tpos: Vector2 = Vector2(tgt["pos"])
	var tvel: Vector2 = Vector2(tgt.get("vel", Vector2.ZERO))
	var top_spd: float = maxf(1.0, float(s.get("max_speed", 3.4)))
	var to_tgt: Vector2 = tpos - spos
	var dist: float = to_tgt.length()
	var base_ang: float = to_tgt.angle() if dist > 0.01 else float(s.get("facing", 0.0))
	if dist <= beam_r + 1.5:
		# Inside point-blank energy range: hold broadside on the fresher sidewall so sidewalls block enemy beams while our grasers/lasers fire
		var p_left: int = DamageResolverType.sidewall_boxes_left(s, "port")
		var s_left: int = DamageResolverType.sidewall_boxes_left(s, "starboard")
		var use_sign: float = side_sign
		if s_left - p_left >= 2:
			use_sign = 1.0
		elif p_left - s_left >= 2:
			use_sign = -1.0
		else:
			var cur_rel: float = wrapf(base_ang - float(s.get("facing", 0.0)), -PI, PI)
			if absf(cur_rel) > 0.35:
				var cur_sign: float = 1.0 if cur_rel > 0.0 else -1.0
				var cur_left: int = s_left if cur_sign > 0.0 else p_left
				var opp_left: int = p_left if cur_sign > 0.0 else s_left
				var cur_track: Array = DamageResolverType.sidewall_track(s, "starboard" if cur_sign > 0.0 else "port")
				var cur_frac: float = float(cur_left) / float(maxi(1, cur_track.size()))
				if cur_frac < 0.35 and opp_left > cur_left:
					use_sign = -cur_sign
				else:
					use_sign = cur_sign
		var hold_ang: float = base_ang + deg_to_rad(78.0 * use_sign)
		var hold_th: float = clampf(tvel.length() / top_spd, 0.25, 0.65)
		return {"ang": hold_ang, "thrust": hold_th}
	# Proportional velocity-matching intercept aimed at a 2.0-hex flank offset, angled to protect the forward hammerhead
	var dir: Vector2 = to_tgt / maxf(0.01, dist)
	var perp: Vector2 = Vector2(-dir.y, dir.x) * side_sign
	var aim_pt: Vector2 = tpos + perp * minf(2.0, beam_r * 0.85)
	var to_aim: Vector2 = aim_pt - spos
	var aim_d: float = to_aim.length()
	var close_spd: float = clampf(aim_d * 0.22, 0.4, top_spd)
	var desired_vel: Vector2 = (to_aim / maxf(0.01, aim_d)) * close_spd + tvel
	var desired_spd: float = desired_vel.length()
	var ang: float = desired_vel.angle() if desired_spd > 0.05 else base_ang
	# Never present an unshielded forward hammerhead inside 12 hexes: keep >= 35 deg sidewall angle
	if dist <= 12.0:
		var rel_a: float = wrapf(ang - base_ang, -PI, PI)
		if absf(rel_a) < deg_to_rad(35.0):
			ang = base_ang + deg_to_rad(35.0 * side_sign)
	var th: float = clampf(desired_spd / top_spd, 0.25, 1.0)
	return {"ang": ang, "thrust": th}


func tick_guidance(g, dt: float) -> String:
	if not is_active() or paused_on_beat or g == null:
		return ""
	var b := current_beat()
	# Build 343: Evaluate event-based beat triggers continuously for all showcase modes.
	if not is_final_beat():
		_trigger_accum += dt
		if _trigger_accum >= 0.25:
			_trigger_accum = 0.0
			var trig: Dictionary = b.get("trigger", {}) as Dictionary
			if not trig.is_empty():
				var min_s: float = float(trig.get("min_s", 0.0))
				if float(g.game_time) - _beat_start_time >= min_s and _check_trigger(g, trig):
					var timing: String = str(trig.get("timing", "cycle_end"))
					if timing == "instant":
						beat_index += 1
						cycles_in_beat = 0
						_pending_cycle_advance = false
						beat_target_cycles = _beat_max_cycles(current_beat())
						paused_on_beat = true
						return "pause_beat"
					_pending_cycle_advance = true
	var h_mode: String = str(b.get("heading_mode", "broadside"))
	if h_mode != "beam_charge" and h_mode != "beam_slash":
		return ""
	_guidance_accum += dt
	if _guidance_accum < 0.4:
		return ""
	_guidance_accum = 0.0
	var alive_hostiles: Array = []
	for h_raw in (g.hostiles as Array):
		var hd: Dictionary = h_raw
		if bool(hd.get("alive", false)):
			alive_hostiles.append(hd)
	if alive_hostiles.is_empty():
		return ""
	var primary_tgt: Dictionary = alive_hostiles[0] as Dictionary
	for i in range((g.friendlies as Array).size()):
		var s: Dictionary = g.friendlies[i]
		if not bool(s.get("alive", false)):
			continue
		var side_sign: float = 1.0 if (i % 2 == 0) else -1.0
		var beam_r: float = maxf(2.0, float(BeamOpsType.beam_reach(s)))
		var pv: Dictionary = _compute_beam_intercept(s, primary_tgt, beam_r, side_sign)
		s["plan_facing"] = float(pv["ang"])
		s["plan_thrust"] = float(pv["thrust"])
		s["coast"] = false
	return ""
