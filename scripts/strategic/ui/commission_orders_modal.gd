# Build 410 (Packet 11): 1-Screen Commission Orders Onboarding Modal (New Campaign Only).
# Crisp faction briefing, 1905 PD stakes, inline clickable [term:...] glossary blurbs, and 3 quick-start actions.
class_name CommissionOrdersModal
extends Control

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const MilspecPanelType = preload("res://scripts/ui/milspec_panel.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const GlossaryOverlayType = preload("res://scripts/ui/glossary_overlay.gd")
const RichTooltipPanelType = preload("res://scripts/ui/rich_tooltip_panel.gd")

signal inspect_home_fleet_requested()
signal open_buships_requested()
signal dismissed()

const FACTION_BRIEFS := {
	"manticore": {
		"title": "STAR KINGDOM OF MANTICORE — ADMIRALTY COMMISSION",
		"subtitle": "1905 PD · Royal Manticoran Navy (RMN) · First Space Lord Briefing",
		"situation": "The [term:manticore|Star Kingdom] commands the six-terminus [term:junction|Manticore Wormhole Junction], the richest trade chokepoint in human space. Across the frontier, the [term:haven|People's Republic of Haven] is bankrupting itself on the [term:dole|Basic Living Stipend] and eyeing Basilisk and Grayson as its next conquests.",
		"position": "Superior missile tech, veteran officers, and instant Junction transit — offset by a smaller hull count than Haven's Wall of Battle.",
		"stakes": "Hold Basilisk Terminus, court [term:grayson|Grayson] as an ally, and modernize the fleet via [term:bures|BuRes] before Haven strikes.",
		"priorities": "1) Inspect Home Fleet & Orrery\n2) Lay down a keel in [term:buships|BuShips]\n3) Fund [term:bures|BuRes] R&D & run a 10d Cycle",
	},
	"haven": {
		"title": "PEOPLE'S REPUBLIC OF HAVEN — FLEET COMMAND DIRECTIVE",
		"subtitle": "1905 PD · People's Navy (PN) · Committee of Public Safety",
		"situation": "The [term:haven|People's Republic] boasts the largest dreadnought fleet in the sector, yet the [term:dole|Dole] drains the treasury every month. Conquest of rich star nations — above all the [term:manticore|Manticoran] [term:junction|Junction] — is the regime's chosen lifeline.",
		"position": "Massive industrial slipways and heavy Wall-of-Battle tonnage — burdened by high upkeep, political friction, and older fire control.",
		"stakes": "Project power into the Silesian rim and Basilisk before Manticoran [term:bures|R&D] outpaces your shipyards.",
		"priorities": "1) Inspect Capital Task Force\n2) Queue hulls in [term:buships|BuShips]\n3) Tune [term:bures|BuRes] & advance 10d",
	},
	"andermani": {
		"title": "ANDERMANI EMPIRE — IMPERIAL ADMIRALTY ORDERS",
		"subtitle": "1905 PD · Imperial Andermani Navy (IAN) · Potsdam Command",
		"situation": "The [term:andermani|Andermani Empire] stands poised on the rim of the [term:silesia|Silesian Confederacy]. With Manticore and Haven drifting toward war, Potsdam can expand trade, crush corsairs, and dictate terms across the sector.",
		"position": "Disciplined battlecruiser squadrons, sturdy superdreadnoughts, and balanced treasury with clean frontier borders.",
		"stakes": "Secure Silesian trade lanes against pirates while watching Manticoran and Havenite fleets exhaust each other.",
		"priorities": "1) Review Imperial Home Fleet\n2) Expand cruisers in [term:buships|BuShips]\n3) Direct [term:bures|BuRes] & advance 10d",
	},
	"silesia": {
		"title": "SILESIAN CONFEDERACY — ADMIRALTY CHARTER",
		"subtitle": "1905 PD · Silesian Navy · Frontier Trade Coalition",
		"situation": "The [term:silesia|Silesian Confederacy] sits astride lucrative interstellar trade routes besieged by corsairs and coveted by both the [term:manticore|RMN] and [term:andermani|Andermani Empire].",
		"position": "Broad merchant network and strategic crossroads — hampered by light hulls and rampant piracy.",
		"stakes": "Protect [term:bulog|convoys], root out pirate dens via [term:oni|ONI], and build a credible cruiser deterrent.",
		"priorities": "1) Inspect Patrol Fleet\n2) Lay down escorts in [term:buships|BuShips]\n3) Invest in [term:bures|BuRes] & advance 10d",
	},
	"grayson": {
		"title": "PROTECTORATE OF GRAYSON — SPACE NAVY COMMISSION",
		"subtitle": "1905 PD · Grayson Space Navy (GSN) · Yeltsin's Star",
		"situation": "Forged on a heavy-metal world, the [term:grayson|Protectorate of Grayson] faces Masadan zealots and Havenite ambitions. Strategic partnership with [term:manticore|Manticore] can vault Grayson into a premier naval power.",
		"position": "Resilient heavy-metal hulls, fierce naval discipline, and compact defensible home system.",
		"stakes": "Defend Yeltsin's Star, modernize orbital yards, and secure a durable alliance before regional war erupts.",
		"priorities": "1) Inspect Grayson Home Fleet\n2) Queue hulls in [term:buships|BuShips]\n3) Push [term:bures|BuRes] & advance 10d",
	},
}

var _dim: ColorRect
var _card: Control
var _title_lbl: Label
var _sub_lbl: Label
var _situation_rtl: RichTextLabel
var _col_pos_rtl: RichTextLabel
var _col_stakes_rtl: RichTextLabel
var _col_prio_rtl: RichTextLabel
var _glossary_box: PanelContainer
var _glossary_title: Label
var _glossary_body: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	z_index = 210

	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0.01, 0.02, 0.04, 0.80)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = MilspecPanelType.new()
	_card.elevated = true
	_card.accent_border = true
	_card.pad_h = 22.0
	_card.pad_v = 18.0
	_card.custom_minimum_size = Vector2(780.0, 0.0)
	center.add_child(_card)

	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(736.0, 0.0)
	vb.add_theme_constant_override("separation", 10)
	_card.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
	CicThemeType.apply_bold(_title_lbl)
	vb.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.add_theme_font_size_override("font_size", 11)
	_sub_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	CicThemeType.apply_mono(_sub_lbl, false)
	vb.add_child(_sub_lbl)

	vb.add_child(HSeparator.new())

	_situation_rtl = _make_rtl(13)
	vb.add_child(_situation_rtl)

	# 3-column briefing cards
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 10)
	vb.add_child(cols)

	_col_pos_rtl = _add_brief_col(cols, "STRATEGIC POSITION", CicThemeType.token("accent_primary"))
	_col_stakes_rtl = _add_brief_col(cols, "1905 PD STAKES", CicThemeType.token("warn"))
	_col_prio_rtl = _add_brief_col(cols, "DAY-1 ORDERS", CicThemeType.token("good"))

	# Inline glossary drawer (shows when clicking any underlined [term:...] link)
	_glossary_box = PanelContainer.new()
	_glossary_box.visible = false
	var gsb: StyleBoxFlat = CicThemeType.make_panel_style(false, false, 10.0, 7.0)
	gsb.border_color = CicThemeType.token("accent_secondary")
	gsb.border_width_left = 3
	_glossary_box.add_theme_stylebox_override("panel", gsb)
	vb.add_child(_glossary_box)

	var gvb := VBoxContainer.new()
	gvb.add_theme_constant_override("separation", 3)
	_glossary_box.add_child(gvb)

	_glossary_title = Label.new()
	_glossary_title.add_theme_font_size_override("font_size", 12)
	_glossary_title.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
	CicThemeType.apply_bold(_glossary_title)
	gvb.add_child(_glossary_title)

	_glossary_body = Label.new()
	_glossary_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_glossary_body.add_theme_font_size_override("font_size", 12)
	_glossary_body.add_theme_color_override("font_color", CicThemeType.token("text_main"))
	gvb.add_child(_glossary_body)

	var tip_lbl := Label.new()
	tip_lbl.text = "Tip: Click any highlighted cyan term above for an instant inline glossary definition, or press F1 anytime."
	tip_lbl.add_theme_font_size_override("font_size", 10)
	tip_lbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	CicThemeType.apply_mono(tip_lbl, false)
	vb.add_child(tip_lbl)

	vb.add_child(HSeparator.new())

	# 3 quick-start action buttons
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	vb.add_child(btn_row)

	var btn_fleet := _make_action_btn("1. Inspect Home Fleet & Orrery", false, CicThemeType.token("accent_primary"))
	btn_fleet.pressed.connect(func() -> void:
		close_modal(false)
		inspect_home_fleet_requested.emit()
	)
	btn_row.add_child(btn_fleet)

	var btn_yards := _make_action_btn("2. Open BuShips Shipyards", false, CicThemeType.token("accent_secondary"))
	btn_yards.pressed.connect(func() -> void:
		close_modal(false)
		open_buships_requested.emit()
	)
	btn_row.add_child(btn_yards)

	var btn_go := _make_action_btn("3. Assume Command", true, CicThemeType.token("good"))
	btn_go.pressed.connect(func() -> void:
		close_modal(true)
	)
	btn_row.add_child(btn_go)


func _make_rtl(font_sz: int) -> RichTextLabel:
	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rtl.add_theme_font_size_override("normal_font_size", font_sz)
	rtl.add_theme_font_size_override("bold_font_size", font_sz)
	rtl.add_theme_color_override("default_color", CicThemeType.token("text_main"))
	rtl.meta_clicked.connect(_on_term_clicked)
	return rtl


func _add_brief_col(parent: HBoxContainer, heading: String, accent: Color) -> RichTextLabel:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", CicThemeType.make_panel_style(false, false, 10.0, 8.0))
	parent.add_child(pc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	pc.add_child(vb)

	var h := Label.new()
	h.text = heading
	h.add_theme_font_size_override("font_size", 11)
	h.add_theme_color_override("font_color", accent)
	CicThemeType.apply_bold(h)
	vb.add_child(h)

	var rtl := _make_rtl(12)
	vb.add_child(rtl)
	return rtl


func _make_action_btn(text: String, primary: bool, col: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0.0, 34.0)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", col)
	b.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", primary))
	b.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", primary))
	CicThemeType.apply_bold(b)
	return b


func _on_term_clicked(meta: Variant) -> void:
	var s: String = str(meta)
	if not s.begins_with("term:"):
		return
	var info: Dictionary = GlossaryOverlayType.lookup_term(s.trim_prefix("term:"))
	if info.is_empty():
		return
	_glossary_title.text = "%s  [%s]" % [str(info["term"]), str(info["tag"])]
	_glossary_body.text = str(info["body"])
	_glossary_box.visible = true


func open_for_faction(faction_id: String, faction_display_name: String = "") -> void:
	var key: String = faction_id.strip_edges().to_lower()
	var brief: Dictionary = FACTION_BRIEFS.get(key, {}) as Dictionary
	if brief.is_empty():
		var disp: String = faction_display_name if faction_display_name != "" else key.capitalize()
		brief = {
			"title": "%s — ADMIRALTY COMMISSION" % disp.to_upper(),
			"subtitle": "1905 PD · Strategic Command Briefing",
			"situation": "You assume command of the %s navy at the dawn of 1905 PD. Secure your [term:junction|wormhole] corridors, modernize your fleet via [term:bures|BuRes], and protect your [term:bulog|convoys]." % disp,
			"position": "Active home squadron on station with orbital slipways ready for new construction.",
			"stakes": "Balance diplomacy, shipyard expansion, and intelligence before neighboring powers mobilize.",
			"priorities": "1) Inspect Home Fleet & Orrery\n2) Queue a keel in [term:buships|BuShips]\n3) Fund [term:bures|BuRes] & advance 10d",
		}
	_title_lbl.text = str(brief["title"])
	_sub_lbl.text = str(brief["subtitle"])
	_situation_rtl.text = RichTooltipPanelType.format_bbcode(str(brief["situation"]), true)
	_col_pos_rtl.text = RichTooltipPanelType.format_bbcode(str(brief["position"]), true)
	_col_stakes_rtl.text = RichTooltipPanelType.format_bbcode(str(brief["stakes"]), true)
	_col_prio_rtl.text = RichTooltipPanelType.format_bbcode(str(brief["priorities"]), true)
	_glossary_box.visible = false
	visible = true
	GameSettingsType.apply_scale_to_tree(self)
	CicThemeType.tween_modal_open(_card, _dim)


func close_modal(emit_dismiss: bool = true) -> void:
	visible = false
	if emit_dismiss:
		dismissed.emit()
