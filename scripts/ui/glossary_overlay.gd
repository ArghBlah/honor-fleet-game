# Build 370 (AAA Polish #9): In-Game Naval CIC Glossary & Field Manual (F1).
# Zero-scrollbar tabbed Milspec modal accessible from both Tactical Battle and 4X Strategic Map.
class_name GlossaryOverlay
extends Control

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const MilspecPanelType = preload("res://scripts/ui/milspec_panel.gd")

signal closed()

static var _open_count := 0

const CATEGORIES := [
	{
		"id": "combat",
		"label": "Honorverse Combat",
		"entries": [
			{
				"term": "Impeller Wedge",
				"tag": "PROPULSION / DEFENSE",
				"body": "Gravity bands above and below a warship that provide reactionless thrust and impenetrable dorsal/ventral armor against enemy fire.",
			},
			{
				"term": "Sidewalls",
				"tag": "DEFENSE",
				"body": "Lateral gravity shields protecting port and starboard broadsides. They attenuate beam and laser-head hits until overloaded or pierced.",
			},
			{
				"term": "Throat & Stern",
				"tag": "VULNERABILITY",
				"body": "The open forward bow (throat) and aft stern of the impeller wedge lack sidewall cover. Crossing a ship's T exposes its fragile vitals.",
			},
			{
				"term": "Roll Maneuver",
				"tag": "TACTICAL",
				"body": "Rolling 90° presents the impenetrable wedge roof toward incoming fire (blocking enemy shots) while unmasking or masking broadsides.",
			},
			{
				"term": "Grasers & Lasers",
				"tag": "ENERGY ARMS",
				"body": "Short-range energy broadsides devastating inside 150k km. Grasers hit harder per mount; lasers fire faster and shred light hulls.",
			},
			{
				"term": "Counter-Missiles (CM)",
				"tag": "MISSILE DEFENSE",
				"body": "Long-range defensive interceptors launched to thin incoming enemy missile salvos before they reach final point-defense range.",
			},
			{
				"term": "Point Defense (PD)",
				"tag": "CLOSE-IN DEFENSE",
				"body": "Rapid-fire laser clusters that engage surviving enemy missiles in the terminal band just before bomb-pumped warhead detonation.",
			},
			{
				"term": "Catastrophic / Hulk",
				"tag": "DAMAGE STATE",
				"body": "Destroyed warships break into drifting non-combatant hulks with escape pods. Hulks cease all PD/weapons fire and break missile locks.",
			},
		],
	},
	{
		"id": "classes",
		"label": "Warship Classes",
		"entries": [
			{
				"term": "SD(P) Pod Superdreadnought",
				"tag": "CAPITAL · WALL",
				"body": "Apex missile capital ship towing dozens of external missile pods. Delivers overwhelming alpha salvos far beyond standard tube broadsides.",
			},
			{
				"term": "SD / DN Superdreadnought",
				"tag": "CAPITAL · WALL",
				"body": "Heavy Wall-of-Battle anchor with dense sidewalls, massive graser broadsides, and heavy PD suites built to absorb sustained punishment.",
			},
			{
				"term": "BC Battlecruiser",
				"tag": "FAST CAPITAL",
				"body": "High-acceleration hunter-killer combining cruiser speed with capital punch. Ideal for flanking, raiding, and exploiting open throats.",
			},
			{
				"term": "CA / CL Cruisers",
				"tag": "ESCORT / SCOUT",
				"body": "Versatile mid-weight combatants bridging fleet scouting, flank screening, and independent commerce-raiding or patrol duties.",
			},
			{
				"term": "DD Destroyer",
				"tag": "SCREEN",
				"body": "Nimble, fast-accelerating screen vessel suited for picket reconnaissance, counter-missile augmentation, and chasing light craft.",
			},
			{
				"term": "CLAC & LAC Wings",
				"tag": "CARRIER",
				"body": "Light Attack Craft Carriers deploy agile hyper-capable strike squadrons that overwhelm enemy PD and flank heavy capital formations.",
			},
			{
				"term": "Apollo & Ghost Rider",
				"tag": "RMN DOCTRINE",
				"body": "Advanced FTL telemetry and recon-drone networks that allow Manticoran salvos to track targets far beyond standard fire-control range.",
			},
			{
				"term": "Striking Colors & Boarding",
				"tag": "SURRENDER",
				"body": "Crippled ships may strike colors to spare their crew. Intact surrenders or marine boarding actions can capture enemy vessels as prizes.",
			},
		],
	},
	{
		"id": "sensors",
		"label": "Sensors & EW",
		"entries": [
			{
				"term": "Gravitic & Thermal Sensors",
				"tag": "DETECTION",
				"body": "Impeller wedges broadcast huge gravitic spikes; drives and reactors emit thermal plumes. Passive detection reveals contacts silently.",
			},
			{
				"term": "ECM & Jamming",
				"tag": "ELECTRONIC WARFARE",
				"body": "Active EW degrades enemy fire-control lock quality, reducing missile hit probability and forcing closer engagement ranges.",
			},
			{
				"term": "Track Quality & Fire Control",
				"tag": "TARGETING",
				"body": "Higher telemetry quality sharpens salvo accuracy and PD coordination. Flanking recon units share track data across the fleet link.",
			},
			{
				"term": "Synchronized Salvos",
				"tag": "MISSILE TACTICS",
				"body": "Coordinating launches so missiles arrive together saturates enemy counter-missiles and PD far better than piecemeal trickles.",
			},
			{
				"term": "Overthrust",
				"tag": "PROPULSION",
				"body": "Pushing compensators past rated acceleration boosts speed for urgent maneuvers at the cost of higher signature and compensator stress.",
			},
			{
				"term": "WeGo 10s Cycle",
				"tag": "COMMAND CADENCE",
				"body": "Orders are plotted while paused, then both fleets execute simultaneously for 10 seconds with full replay and timeline scrub support.",
			},
			{
				"term": "Auto-Pause Triggers",
				"tag": "SETTINGS · TAB 3",
				"body": "Configure automatic pauses on New Contact, Incoming Salvo, Hull Hit, Ship Destroyed, Low Ammo, or Surrender Demand in Settings.",
			},
			{
				"term": "Colorblind & Radio Subtitles",
				"tag": "ACCESSIBILITY",
				"body": "Switch Deuteranopia, Protanopia, or Tritanopia palettes in Display Settings and toggle live bottom-center Radio Subtitles in Audio.",
			},
		],
	},
	{
		"id": "strategic",
		"label": "4X Command & Economy",
		"entries": [
			{
				"term": "Wormhole Junctions",
				"tag": "TRANSIT HUBS",
				"body": "Instantaneous hyper-bridges connecting distant star clusters. Controlling Junction termini dominates both trade revenue and fleet projection.",
			},
			{
				"term": "BuShips & Slipways",
				"tag": "CONSTRUCTION",
				"body": "Bureau of Ships designs hulls, allocates shipyard slipways, manages refits, and commissions new squadrons into active service.",
			},
			{
				"term": "BuPers & Admirals",
				"tag": "PERSONNEL",
				"body": "Bureau of Personnel assigns fleet flag officers and captains. Officer traits directly influence tactics, morale, and battle efficiency.",
			},
			{
				"term": "BuRes & Tech Eras",
				"tag": "RESEARCH",
				"body": "Bureau of Research unlocks multi-drive missiles, pod-laying doctrine, compensator upgrades, and Ghost Rider/Apollo fire control.",
			},
			{
				"term": "BuLog & Convoys",
				"tag": "LOGISTICS",
				"body": "Bureau of Logistics routes merchant convoys and forward munitions. Raided trade lanes starve credits and industrial output.",
			},
			{
				"term": "ONI Intelligence",
				"tag": "ESPIONAGE",
				"body": "Office of Naval Intelligence compiles quarterly dossiers on hostile fleet strength, shipyard builds, and looming flashpoints.",
			},
			{
				"term": "Diplomatic Standing",
				"tag": "FOREIGN AFFAIRS",
				"body": "Manage treaties, alliances, neutrality pacts, and war declarations with Haven, Grayson, Silesia, and the Andermani Empire.",
			},
			{
				"term": "Pause Framing & Alerts",
				"tag": "4X FLOW",
				"body": "An amber CIC perimeter frame signals PAUSED state in both 4X and Battle views. Press Space to toggle time flow or ESC for Game Menu.",
			},
		],
	},
	{
		"id": "lore",
		"label": "Star Nations & Lore",
		"entries": [
			{
				"term": "Star Kingdom of Manticore & Junction",
				"tag": "RMN · 1905 PD",
				"body": "Wealthy constitutional monarchy anchored on the six-terminus Manticore Wormhole Junction. Small hull count offset by superior tech, training, and rapid force projection.",
			},
			{
				"term": "People's Republic of Haven & the Dole",
				"tag": "PRH · EXPANSIONIST",
				"body": "Massive industrial superpower trapped by a bankrupting welfare Dole. Its Legislaturalist elite must conquer rich neighbors like Manticore to stave off economic collapse.",
			},
			{
				"term": "Andermani Empire",
				"tag": "IAN · PRUSSIAN-SINO",
				"body": "Disciplined imperial power bordering the Silesian Confederacy. Pragmatic, well-drilled battlecruiser and superdreadnought fleets that respect strength and clear treaties.",
			},
			{
				"term": "Silesian Confederacy & Corsairs",
				"tag": "TRADE · FRONTIER",
				"body": "Fractious, corruption-plagued merchant federation swarming with Q-ship corsairs and rival governors. Vital trade corridor contested by Manticore and the Andermani.",
			},
			{
				"term": "Protectorate of Grayson",
				"tag": "GSN · KEY ALLY",
				"body": "Hard-forged heavy-metal world near the Yeltsin terminus. Once insular, Grayson's fusion industry and fierce naval discipline make it Manticore's staunchest strategic ally.",
			},
			{
				"term": "Solarian League & OFS",
				"tag": "SLN · SUPERPOWER",
				"body": "Humanity's colossal core federation — thousands of systems strong, yet bloated by bureaucratic inertia and Office of Frontier Security (OFS) corporate exploitation.",
			},
			{
				"term": "Mesan Alignment & Torch",
				"tag": "SHADOWS · GENETICS",
				"body": "Genetic-slaver cartel on Mesa opposed by the liberated Kingdom of Torch and Ballroom resistance. Operates covertly behind regional wars and mercenary fronts.",
			},
			{
				"term": "Treecats & 1900–1921 PD Era",
				"tag": "TIMELINE · CANON",
				"body": "Empathic six-limbed Sphinx treecats bond for life with select humans. The 1900–1921 PD era spans the First Havenite War, Pod-Laying revolution, and Apollo fire-control leap.",
			},
		],
	},
]

const TERM_ALIASES := {
	"wedge": "Impeller Wedge",
	"impeller": "Impeller Wedge",
	"sidewall": "Sidewalls",
	"sidewalls": "Sidewalls",
	"throat": "Throat & Stern",
	"stern": "Throat & Stern",
	"roll": "Roll Maneuver",
	"graser": "Grasers & Lasers",
	"laser": "Grasers & Lasers",
	"cm": "Counter-Missiles (CM)",
	"pd": "Point Defense (PD)",
	"sdp": "SD(P) Pod Superdreadnought",
	"sd": "SD / DN Superdreadnought",
	"bc": "BC Battlecruiser",
	"clac": "CLAC & LAC Wings",
	"lac": "CLAC & LAC Wings",
	"apollo": "Apollo & Ghost Rider",
	"ghost_rider": "Apollo & Ghost Rider",
	"ew": "ECM & Jamming",
	"ecm": "ECM & Jamming",
	"junction": "Wormhole Junctions",
	"wormhole": "Wormhole Junctions",
	"buships": "BuShips & Slipways",
	"bupers": "BuPers & Admirals",
	"bures": "BuRes & Tech Eras",
	"bulog": "BuLog & Convoys",
	"oni": "ONI Intelligence",
	"diplomacy": "Diplomatic Standing",
	"manticore": "Star Kingdom of Manticore & Junction",
	"rmn": "Star Kingdom of Manticore & Junction",
	"haven": "People's Republic of Haven & the Dole",
	"prh": "People's Republic of Haven & the Dole",
	"dole": "People's Republic of Haven & the Dole",
	"andermani": "Andermani Empire",
	"silesia": "Silesian Confederacy & Corsairs",
	"grayson": "Protectorate of Grayson",
	"solarian": "Solarian League & OFS",
	"mesa": "Mesan Alignment & Torch",
	"torch": "Mesan Alignment & Torch",
	"treecat": "Treecats & 1900–1921 PD Era",
	"timeline": "Treecats & 1900–1921 PD Era",
}


static func lookup_term(key: String) -> Dictionary:
	var norm: String = key.strip_edges().to_lower().replace(" ", "_")
	if norm == "":
		return {}
	var target_term: String = str(TERM_ALIASES.get(norm, "")).to_lower()
	for cat_raw in CATEGORIES:
		var cat: Dictionary = cat_raw as Dictionary
		var cat_id: String = str(cat.get("id", ""))
		var cat_lbl: String = str(cat.get("label", ""))
		for item_raw in (cat.get("entries", []) as Array):
			var item: Dictionary = item_raw as Dictionary
			var t_low: String = str(item.get("term", "")).to_lower()
			if (target_term != "" and t_low == target_term) or t_low == norm or t_low.find(norm.replace("_", " ")) >= 0:
				return {
					"term": str(item.get("term", "")),
					"tag": str(item.get("tag", "")),
					"body": str(item.get("body", "")),
					"category_id": cat_id,
					"category_label": cat_lbl,
				}
	return {}

var _counted_open := false
var _active_cat := "combat"
var _dim: ColorRect
var _card: Control
var _title_lbl: Label
var _sub_lbl: Label
var _tab_btns: Dictionary = {}
var _grid: GridContainer
var _close_btn: Button


static func is_open() -> bool:
	return _open_count > 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	z_index = 205

	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0.01, 0.02, 0.04, 0.78)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = MilspecPanelType.new()
	_card.elevated = true
	_card.accent_border = true
	_card.pad_h = 20.0
	_card.pad_v = 16.0
	_card.custom_minimum_size = Vector2(880.0, 560.0)
	center.add_child(_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_card.add_child(vb)

	# Header bar
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	vb.add_child(hdr)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	hdr.add_child(title_box)

	_title_lbl = Label.new()
	_title_lbl.text = "NAVAL CIC GLOSSARY & FIELD MANUAL"
	_title_lbl.add_theme_font_size_override("font_size", 20)
	CicThemeType.apply_bold(_title_lbl)
	title_box.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.text = "Honorverse Tactical Doctrine · Warship Designations · Sensors & 4X Admiralty Bureaus   [F1 / ESC to Close]"
	_sub_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_mono(_sub_lbl, false)
	title_box.add_child(_sub_lbl)

	_close_btn = Button.new()
	_close_btn.text = "Close [F1]"
	_close_btn.custom_minimum_size = Vector2(108.0, 32.0)
	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.pressed.connect(close_modal)
	hdr.add_child(_close_btn)

	# Category tab strip
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	vb.add_child(tab_row)
	for cat_raw in CATEGORIES:
		var cat: Dictionary = cat_raw as Dictionary
		var cid: String = str(cat["id"])
		var btn := Button.new()
		btn.text = str(cat["label"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 30.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func() -> void: _select_category(cid))
		tab_row.add_child(btn)
		_tab_btns[cid] = btn

	var sep := HSeparator.new()
	vb.add_child(sep)

	# 2-column entry grid (8 cards per tab -> zero scrollbars)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(_grid)

	_select_category("combat")
	refresh_cic_theme()


func _select_category(cid: String) -> void:
	_active_cat = cid
	_rebuild_grid()
	_refresh_tab_styles()


func _rebuild_grid() -> void:
	if _grid == null:
		return
	for ch in _grid.get_children():
		ch.queue_free()

	var entries: Array = []
	for cat_raw in CATEGORIES:
		var cat: Dictionary = cat_raw as Dictionary
		if str(cat["id"]) == _active_cat:
			entries = cat["entries"] as Array
			break

	var prim: Color = CicThemeType.token("accent_primary")
	var sec: Color = CicThemeType.token("accent_secondary")
	var txt_main: Color = CicThemeType.token("text_main")
	var txt_muted: Color = CicThemeType.token("text_muted")

	for item_raw in entries:
		var item: Dictionary = item_raw as Dictionary
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_theme_stylebox_override("panel", CicThemeType.make_panel_style(false, false, 10.0, 8.0))
		_grid.add_child(box)

		var ivb := VBoxContainer.new()
		ivb.add_theme_constant_override("separation", 4)
		box.add_child(ivb)

		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 6)
		ivb.add_child(top_row)

		var term_lbl := Label.new()
		term_lbl.text = str(item["term"])
		term_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		term_lbl.add_theme_font_size_override("font_size", 14)
		term_lbl.add_theme_color_override("font_color", prim)
		CicThemeType.apply_bold(term_lbl)
		top_row.add_child(term_lbl)

		var tag_lbl := Label.new()
		tag_lbl.text = str(item["tag"])
		tag_lbl.add_theme_font_size_override("font_size", 10)
		tag_lbl.add_theme_color_override("font_color", sec)
		CicThemeType.apply_mono(tag_lbl, true)
		top_row.add_child(tag_lbl)

		var body_lbl := Label.new()
		body_lbl.text = str(item["body"])
		body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body_lbl.add_theme_font_size_override("font_size", 12)
		body_lbl.add_theme_color_override("font_color", txt_main.lerp(txt_muted, 0.12))
		ivb.add_child(body_lbl)


func _refresh_tab_styles() -> void:
	var prim: Color = CicThemeType.token("accent_primary")
	var txt_main: Color = CicThemeType.token("text_main")
	for cid in _tab_btns.keys():
		var b: Button = _tab_btns[cid] as Button
		var is_sel: bool = str(cid) == _active_cat
		b.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", is_sel))
		b.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", is_sel))
		b.add_theme_color_override("font_color", prim if is_sel else txt_main)


func refresh_cic_theme() -> void:
	if _title_lbl != null:
		_title_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	if _sub_lbl != null:
		_sub_lbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	if _close_btn != null:
		_close_btn.add_theme_color_override("font_color", CicThemeType.token("good"))
	_refresh_tab_styles()
	_rebuild_grid()


func open_modal(initial_cat: String = "") -> void:
	if initial_cat != "":
		_active_cat = initial_cat
	if not _counted_open:
		_open_count += 1
		_counted_open = true
	visible = true
	refresh_cic_theme()
	GameSettingsType.apply_scale_to_tree(self)
	CicThemeType.tween_modal_open(_card, _dim)


func close_modal() -> void:
	if _counted_open:
		_open_count = maxi(0, _open_count - 1)
		_counted_open = false
	visible = false
	closed.emit()


func toggle_modal(initial_cat: String = "") -> void:
	if visible:
		close_modal()
	else:
		open_modal(initial_cat)


func _exit_tree() -> void:
	if _counted_open:
		_open_count = maxi(0, _open_count - 1)
		_counted_open = false
