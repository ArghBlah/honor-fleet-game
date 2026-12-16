# Build 126: Asymmetric Milspec CIC Main Menu ("Honor of the Fleet") with Live Vector
# Deep-Space Wormhole Junction & Superdreadnought Backdrop + 4-Empire Commission Dossier.
class_name MainMenuOverlay
extends Control

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const MilspecPanelType = preload("res://scripts/ui/milspec_panel.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

signal new_campaign_requested(faction_id: String, galaxy_opts: Dictionary)
signal continue_campaign_requested()
signal quick_tactical_requested()
signal scenario_editor_requested()
signal settings_requested()
signal exit_requested()
signal palette_changed(new_palette: String)

var build_tag := "126"
var active_stage := "idle"
var selected_faction := "manticore"
var galaxy_mode := "canonical"
var galaxy_target_systems := 50
var anim_t := 0.0
var _starfield: Array = []

var continue_btn: Button
var continue_sub_lbl: Label
var nav_btns: Dictionary = {}
var faction_btns: Dictionary = {}
var palette_select: OptionButton

var _status_lbl: Label
var _overline_lbl: Label
var _wordmark_prefix_lbl: Label
var _wordmark_fleet_lbl: Label
var _subtitle_lbl: Label
var _footer_left_lbl: Label
var _footer_palette_lbl: Label
var _pal_lbl: Label
var _campaign_hdr_strip: PanelContainer
var _campaign_k_lbl: Label
var _campaign_h_lbl: Label
var _skirmish_hdr_strip: PanelContainer
var _skirmish_k_lbl: Label
var _skirmish_h_lbl: Label
var _pros_hdr_lbl: Label
var _cons_hdr_lbl: Label
var _gal_lbl: Label
var _idle_hdr_lbl: Label
var _skirmish_title_lbls: Array = []

var campaign_card: MilspecPanelType
var _sub_dossier_card: MilspecPanelType
var _crest_box: MilspecPanelType
var _stat_cards: Array = []
var skirmish_card: MilspecPanelType
var _skirmish_cards: Array = []
var idle_box: VBoxContainer

var emp_crest_lbl: Label
var emp_name_lbl: Label
var emp_prefix_lbl: Label
var bar_trade_lbl: Label
var bar_trade_fill: ColorRect
var bar_yard_lbl: Label
var bar_yard_fill: ColorRect
var bar_crew_lbl: Label
var bar_crew_fill: ColorRect
var emp_pros_lbl: Label
var emp_cons_lbl: Label
var stat_budget_lbl: Label
var stat_missiles_lbl: Label
var stat_approval_lbl: Label
var _gal_canon_btn: Button
var _gal_rand_btn: Button
var _gal_opts_row: HBoxContainer
var _gal_preset_btns: Dictionary = {}
var _gal_count_lbl: Label
var _gal_seed_edit: LineEdit
var _foot_hint_lbl: Label
var _launch_campaign_btn: Button
var _deploy_skirmish_btn: Button


func _init(p_build: String = "126") -> void:
	build_tag = p_build
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var sr := RandomNumberGenerator.new()
	sr.seed = 1905126
	for _i in range(68):
		_starfield.append({
			"nx": sr.randf_range(0.02, 0.98),
			"ny": sr.randf_range(0.03, 0.97),
			"r": sr.randf_range(0.8, 1.8),
			"a": sr.randf_range(0.14, 0.42),
		})


func _ready() -> void:
	_build_menu()
	_select_faction(selected_faction)
	open_stage(active_stage)
	refresh_continue_state()
	refresh_cic_theme()


func _process(delta: float) -> void:
	if not visible:
		return
	anim_t += delta
	queue_redraw()


func _draw() -> void:
	if not visible:
		return
	var w: float = maxf(640.0, size.x)
	var h: float = maxf(400.0, size.y)
	var font: Font = CicThemeType.bold_font()

	# 1. Void backdrop & subtle tactical azimuth grid
	var bg_col: Color = CicThemeType.token("bg_space")
	var grid_col: Color = CicThemeType.token("grid_line")
	var prim: Color = CicThemeType.token("accent_primary")
	var sec: Color = CicThemeType.token("accent_secondary")
	var txt_dim: Color = CicThemeType.token("text_dim")

	draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), bg_col)

	var step: float = 48.0
	var gx: float = 0.0
	while gx <= w:
		draw_line(Vector2(gx, 0.0), Vector2(gx, h), grid_col, 1.0)
		gx += step
	var gy: float = 0.0
	while gy <= h:
		draw_line(Vector2(0.0, gy), Vector2(w, gy), grid_col, 1.0)
		gy += step

	# 2. Deterministic starfield
	for st in _starfield:
		var sd: Dictionary = st
		var p := Vector2(float(sd["nx"]) * w, float(sd["ny"]) * h)
		draw_circle(p, float(sd["r"]), Color(0.82, 0.90, 1.0, float(sd["a"])))

	# 3. Right-stage Manticore Wormhole Junction Schematic & Superdreadnought Silhouette
	var j_center := Vector2(w * 0.69, h * 0.50)
	var sc: float = clampf(h / 820.0, 0.68, 1.38)

	# Radial atmospheric wash
	draw_circle(j_center, 330.0 * sc, Color(prim.r, prim.g, prim.b, 0.032))
	draw_circle(j_center, 225.0 * sc, Color(prim.r, prim.g, prim.b, 0.055))
	draw_circle(j_center, 118.0 * sc, Color(prim.r, prim.g, prim.b, 0.085))

	# Outer rotating azimuth rings & wormhole terminus radial legs
	var rot_out: float = anim_t * 0.065
	_draw_dashed_ring(j_center, 290.0 * sc, rot_out, 28, 0.52, Color(prim.r, prim.g, prim.b, 0.28), 1.1)
	_draw_dashed_ring(j_center, 230.0 * sc, rot_out * 0.85, 36, 0.25, Color(prim.r, prim.g, prim.b, 0.22), 1.0)
	for leg_i in range(6):
		var a_leg: float = rot_out + float(leg_i) * (TAU / 6.0) - PI * 0.5
		var dir_v := Vector2(cos(a_leg), sin(a_leg))
		var leg_col: Color = Color(sec.r, sec.g, sec.b, 0.28) if leg_i == 2 else Color(prim.r, prim.g, prim.b, 0.24)
		draw_line(j_center + dir_v * (110.0 * sc), j_center + dir_v * (290.0 * sc), leg_col, 1.0)

	# Inner counter-rotating grav rings
	var rot_in: float = -anim_t * 0.105
	_draw_dashed_ring(j_center, 145.0 * sc, rot_in, 18, 0.56, Color(sec.r, sec.g, sec.b, 0.34), 1.2)
	_draw_dashed_ring(j_center, 78.0 * sc, rot_in * 1.3, 20, 0.62, Color(prim.r, prim.g, prim.b, 0.44), 1.4)

	# Classic Honorverse Hammerhead / Spindle Superdreadnought Impeller Schematic (-24 deg)
	var ship_ang: float = deg_to_rad(-24.0)
	var hull_raw := PackedVector2Array([
		Vector2(105.0, 0.0), Vector2(82.0, -13.0), Vector2(62.0, -8.0),
		Vector2(-68.0, -8.0), Vector2(-92.0, -16.0), Vector2(-105.0, -10.0),
		Vector2(-105.0, 10.0), Vector2(-92.0, 16.0), Vector2(-68.0, 8.0),
		Vector2(62.0, 8.0), Vector2(82.0, 13.0),
	])
	var hull_pts := PackedVector2Array()
	for pt in hull_raw:
		hull_pts.append(j_center + pt.rotated(ship_ang) * sc)
	draw_colored_polygon(hull_pts, Color(prim.r, prim.g, prim.b, 0.12))
	var hull_outline := PackedVector2Array(hull_pts)
	hull_outline.append(hull_pts[0])
	draw_polyline(hull_outline, Color(prim.r, prim.g, prim.b, 0.52), 1.5)

	# Upper and lower impeller wedge bands
	_draw_ship_wedge_arc(j_center, ship_ang, sc, -1.0, Color(prim.r, prim.g, prim.b, 0.45))
	_draw_ship_wedge_arc(j_center, ship_ang, sc, 1.0, Color(prim.r, prim.g, prim.b, 0.45))

	# Centerline broadside spine & bridge pip
	var spine_a := j_center + Vector2(-56.0, 0.0).rotated(ship_ang) * sc
	var spine_b := j_center + Vector2(56.0, 0.0).rotated(ship_ang) * sc
	draw_dashed_line(spine_a, spine_b, Color(prim.r, prim.g, prim.b, 0.40), 1.0, 5.0 * sc, false)
	var bridge_p := j_center + Vector2(78.0, 0.0).rotated(ship_ang) * sc
	draw_circle(bridge_p, 3.2 * sc, Color(sec.r, sec.g, sec.b, 0.65))

	# Faint telemetry annotations
	if font != null:
		draw_string(font, j_center + Vector2(142.0, -126.0) * sc, "NEXUS TERMINUS 01 · MANTICORE", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(prim.r, prim.g, prim.b, 0.40))
		draw_string(font, j_center + Vector2(-210.0, 185.0) * sc, "GRAV-WAVE MONITOR · ACTIVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(sec.r, sec.g, sec.b, 0.42))
		draw_line(Vector2(0.0, h - 34.0), Vector2(w, h - 34.0), Color(txt_dim.r, txt_dim.g, txt_dim.b, 0.25), 1.0)


func _draw_dashed_ring(center_p: Vector2, rad: float, start_ang: float, segs: int, duty: float, col: Color, width: float) -> void:
	var step_a: float = TAU / float(maxi(4, segs))
	for i in range(segs):
		var a0: float = start_ang + float(i) * step_a
		var a1: float = a0 + step_a * duty
		draw_arc(center_p, rad, a0, a1, 4, col, width)


func _draw_ship_wedge_arc(center_p: Vector2, ship_ang: float, sc: float, y_sign: float, col: Color) -> void:
	var prev_set := false
	var prev_p := Vector2.ZERO
	var steps := 10
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var lx: float = lerpf(-94.0, 94.0, t)
		var arch: float = 1.0 - pow(2.0 * t - 1.0, 2.0)
		var ly: float = y_sign * (42.0 + 16.0 * arch)
		var wp := center_p + Vector2(lx, ly).rotated(ship_ang) * sc
		if prev_set and (i % 2) == 1:
			draw_line(prev_p, wp, col, 1.8)
		prev_p = wp
		prev_set = true


func _build_menu() -> void:
	var outer := MarginContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("margin_left", 28)
	outer.add_theme_constant_override("margin_right", 28)
	outer.add_theme_constant_override("margin_top", 16)
	outer.add_theme_constant_override("margin_bottom", 12)
	add_child(outer)

	var root_v := VBoxContainer.new()
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 12)
	outer.add_child(root_v)

	# TOP MICRO STATUS STRIP
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 12)
	root_v.add_child(top_bar)

	_status_lbl = Label.new()
	_status_lbl.text = "● ADMIRALTY CIC TERMINAL · ONLINE   |   POST-DIASPORA ERA · 1905 PD"
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_status_lbl)
	top_bar.add_child(_status_lbl)

	_pal_lbl = Label.new()
	_pal_lbl.text = "CIC PALETTE:"
	_pal_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_pal_lbl)
	top_bar.add_child(_pal_lbl)

	palette_select = OptionButton.new()
	palette_select.custom_minimum_size = Vector2(205.0, 28.0)
	palette_select.tooltip_text = "Switch live CIC color palette across all screens."
	for pal_id in CicThemeType.PALETTE_ORDER:
		palette_select.add_item("%s · %s" % [CicThemeType.palette_short(str(pal_id)), CicThemeType.palette_label(str(pal_id))])
		palette_select.set_item_metadata(palette_select.get_item_count() - 1, str(pal_id))
	palette_select.item_selected.connect(_on_palette_selected)
	top_bar.add_child(palette_select)

	# CENTER TWO-ZONE LAUNCH STAGE
	var center_stage := HBoxContainer.new()
	center_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_stage.add_theme_constant_override("separation", 36)
	root_v.add_child(center_stage)

	# LEFT ADMIRALTY COMMAND COLUMN (~35% width)
	var left_wrap := VBoxContainer.new()
	left_wrap.custom_minimum_size = Vector2(390.0, 0.0)
	left_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left_wrap.add_theme_constant_override("separation", 14)
	center_stage.add_child(left_wrap)

	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 4)
	left_wrap.add_child(title_box)

	_overline_lbl = Label.new()
	_overline_lbl.text = "— FLEET COMMAND & TACTICAL PLOT"
	_overline_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_overline_lbl)
	title_box.add_child(_overline_lbl)

	var wm_row := HBoxContainer.new()
	wm_row.add_theme_constant_override("separation", 10)
	title_box.add_child(wm_row)

	_wordmark_prefix_lbl = Label.new()
	_wordmark_prefix_lbl.text = "HONOR OF THE"
	_wordmark_prefix_lbl.add_theme_font_size_override("font_size", 32)
	CicThemeType.apply_bold(_wordmark_prefix_lbl)
	wm_row.add_child(_wordmark_prefix_lbl)

	_wordmark_fleet_lbl = Label.new()
	_wordmark_fleet_lbl.text = "FLEET"
	_wordmark_fleet_lbl.add_theme_font_size_override("font_size", 32)
	CicThemeType.apply_bold(_wordmark_fleet_lbl)
	wm_row.add_child(_wordmark_fleet_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.text = "4X GALACTIC STRATEGY & SITS NAVAL WARFARE"
	_subtitle_lbl.add_theme_font_size_override("font_size", 12)
	CicThemeType.apply_bold(_subtitle_lbl)
	title_box.add_child(_subtitle_lbl)

	left_wrap.add_child(HSeparator.new())

	# Navigation stack
	var nav_v := VBoxContainer.new()
	nav_v.add_theme_constant_override("separation", 8)
	left_wrap.add_child(nav_v)

	continue_btn = Button.new()
	continue_btn.custom_minimum_size = Vector2(0.0, 50.0)
	continue_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	continue_btn.text = "CONTINUE CAMPAIGN"
	continue_btn.pressed.connect(func() -> void: continue_campaign_requested.emit())
	nav_v.add_child(continue_btn)

	continue_sub_lbl = Label.new()
	continue_sub_lbl.text = "No saved strategic campaign found"
	continue_sub_lbl.add_theme_font_size_override("font_size", 11)
	nav_v.add_child(continue_sub_lbl)

	nav_btns["campaign"] = _make_nav_button("NEW 4X CAMPAIGN", "4 EMPIRES ›", func() -> void: open_stage("campaign"))
	nav_v.add_child(nav_btns["campaign"])

	nav_btns["skirmish"] = _make_nav_button("QUICK TACTICAL BATTLE", "SCENARIOS ›", func() -> void: open_stage("skirmish"))
	nav_v.add_child(nav_btns["skirmish"])

	nav_btns["editor"] = _make_nav_button("SCENARIO EDITOR", "CUSTOM", func() -> void: scenario_editor_requested.emit())
	nav_v.add_child(nav_btns["editor"])

	nav_btns["settings"] = _make_nav_button("SETTINGS", "PALETTE · SCALE", func() -> void: settings_requested.emit())
	nav_v.add_child(nav_btns["settings"])

	var exit_btn := Button.new()
	exit_btn.text = "⏻  EXIT TO DESKTOP"
	exit_btn.custom_minimum_size = Vector2(0.0, 34.0)
	exit_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	exit_btn.add_theme_color_override("font_color", Color(0.95, 0.45, 0.45))
	exit_btn.pressed.connect(func() -> void: exit_requested.emit())
	nav_v.add_child(exit_btn)

	# RIGHT DYNAMIC ADMIRALTY BRIEFING STAGE
	var right_stage := CenterContainer.new()
	right_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_stage.add_child(right_stage)

	var stage_holder := VBoxContainer.new()
	stage_holder.custom_minimum_size = Vector2(670.0, 0.0)
	stage_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right_stage.add_child(stage_holder)

	_build_campaign_stage(stage_holder)
	_build_skirmish_stage(stage_holder)
	_build_idle_stage(stage_holder)

	# BOTTOM MICRO TELEMETRY FOOTER
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	root_v.add_child(foot)

	_footer_left_lbl = Label.new()
	_footer_left_lbl.text = "BUILD %s · GODOT 4.8 2D VECTOR ENGINE · MILSPEC CIC INTERFACE" % build_tag
	_footer_left_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer_left_lbl.add_theme_font_size_override("font_size", 11)
	foot.add_child(_footer_left_lbl)

	_footer_palette_lbl = Label.new()
	_footer_palette_lbl.text = "BORDER STYLE: MILSPEC BRACKETS [ ] · PALETTE: MANTICORAN NAVY"
	_footer_palette_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_footer_palette_lbl)
	foot.add_child(_footer_palette_lbl)


func _make_nav_button(label_txt: String, badge_txt: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.text = "%s    [%s]" % [label_txt, badge_txt]
	btn.custom_minimum_size = Vector2(0.0, 42.0)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.pressed.connect(cb)
	return btn


func _build_campaign_stage(parent: Control) -> void:
	campaign_card = MilspecPanelType.new(false, true, 18.0, 16.0)
	campaign_card.custom_minimum_size = Vector2(670.0, 0.0)
	parent.add_child(campaign_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	campaign_card.add_child(vb)

	_campaign_hdr_strip = CicWidgetsType.make_header_strip(CicThemeType.token("accent_primary"), 10.0, 6.0)
	vb.add_child(_campaign_hdr_strip)
	var hdr := HBoxContainer.new()
	_campaign_hdr_strip.add_child(hdr)
	var hdr_t := VBoxContainer.new()
	hdr_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(hdr_t)
	_campaign_k_lbl = Label.new()
	_campaign_k_lbl.text = "STRATEGIC COMMISSION · 1905 PD"
	_campaign_k_lbl.add_theme_font_size_override("font_size", 11)
	_campaign_k_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	CicThemeType.apply_bold(_campaign_k_lbl)
	hdr_t.add_child(_campaign_k_lbl)
	_campaign_h_lbl = Label.new()
	_campaign_h_lbl.text = "SELECT STAR NATION"
	_campaign_h_lbl.add_theme_font_size_override("font_size", 17)
	CicThemeType.apply_bold(_campaign_h_lbl)
	hdr_t.add_child(_campaign_h_lbl)
	var close_b := Button.new()
	close_b.text = "✕ Close"
	close_b.pressed.connect(func() -> void: open_stage("idle"))
	hdr.add_child(close_b)

	vb.add_child(HSeparator.new())

	# 4 Playable Star Nations Selector Strip
	var f_row := HBoxContainer.new()
	f_row.add_theme_constant_override("separation", 8)
	vb.add_child(f_row)
	for fid in StrategicStateType.PLAYABLE_FACTIONS:
		var cap_f := str(fid)
		var fd: Dictionary = StrategicStateType.FACTION_DEFS[cap_f]
		var fb := Button.new()
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.custom_minimum_size = Vector2(0.0, 44.0)
		fb.text = "%s · %s" % [str(fd["short"]), cap_f.capitalize()]
		fb.pressed.connect(func() -> void: _select_faction(cap_f))
		f_row.add_child(fb)
		faction_btns[cap_f] = fb

	# Two-column Dossier Body
	var body_hb := HBoxContainer.new()
	body_hb.add_theme_constant_override("separation", 14)
	vb.add_child(body_hb)

	# Left column: Crest + 3 capability meters
	_sub_dossier_card = MilspecPanelType.new(true, false, 12.0, 12.0)
	_sub_dossier_card.bracket_length = 6.0
	_sub_dossier_card.custom_minimum_size = Vector2(246.0, 0.0)
	body_hb.add_child(_sub_dossier_card)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	_sub_dossier_card.add_child(lv)

	var crest_row := HBoxContainer.new()
	crest_row.add_theme_constant_override("separation", 10)
	lv.add_child(crest_row)

	_crest_box = MilspecPanelType.new(false, true, 8.0, 6.0)
	_crest_box.bracket_length = 5.0
	_crest_box.custom_minimum_size = Vector2(52.0, 46.0)
	crest_row.add_child(_crest_box)
	emp_crest_lbl = Label.new()
	emp_crest_lbl.text = "RMN"
	emp_crest_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	emp_crest_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	emp_crest_lbl.add_theme_font_size_override("font_size", 15)
	CicThemeType.apply_bold(emp_crest_lbl)
	_crest_box.add_child(emp_crest_lbl)

	var name_col := VBoxContainer.new()
	name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crest_row.add_child(name_col)
	emp_name_lbl = Label.new()
	emp_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	emp_name_lbl.add_theme_font_size_override("font_size", 13)
	CicThemeType.apply_bold(emp_name_lbl)
	name_col.add_child(emp_name_lbl)
	emp_prefix_lbl = Label.new()
	emp_prefix_lbl.add_theme_font_size_override("font_size", 11)
	name_col.add_child(emp_prefix_lbl)

	# 3 Visual Capability Bars
	var m_trade := _make_capability_bar("TRADE INCOME")
	lv.add_child(m_trade["box"] as Control)
	bar_trade_lbl = m_trade["val_lbl"] as Label
	bar_trade_fill = m_trade["fill"] as ColorRect

	var m_yard := _make_capability_bar("YARD OUTPUT")
	lv.add_child(m_yard["box"] as Control)
	bar_yard_lbl = m_yard["val_lbl"] as Label
	bar_yard_fill = m_yard["fill"] as ColorRect

	var m_crew := _make_capability_bar("CREW QUALITY")
	lv.add_child(m_crew["box"] as Control)
	bar_crew_lbl = m_crew["val_lbl"] as Label
	bar_crew_fill = m_crew["fill"] as ColorRect

	# Right column: Strengths, Vulnerabilities, Starting Reserves
	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 8)
	body_hb.add_child(rv)

	_pros_hdr_lbl = Label.new()
	_pros_hdr_lbl.text = "+ STRATEGIC STRENGTHS"
	_pros_hdr_lbl.add_theme_font_size_override("font_size", 11)
	_pros_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("good"))
	CicThemeType.apply_bold(_pros_hdr_lbl)
	rv.add_child(_pros_hdr_lbl)

	emp_pros_lbl = Label.new()
	emp_pros_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	emp_pros_lbl.add_theme_font_size_override("font_size", 12)
	rv.add_child(emp_pros_lbl)

	_cons_hdr_lbl = Label.new()
	_cons_hdr_lbl.text = "− VULNERABILITIES"
	_cons_hdr_lbl.add_theme_font_size_override("font_size", 11)
	_cons_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("alert"))
	CicThemeType.apply_bold(_cons_hdr_lbl)
	rv.add_child(_cons_hdr_lbl)

	emp_cons_lbl = Label.new()
	emp_cons_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	emp_cons_lbl.add_theme_font_size_override("font_size", 12)
	rv.add_child(emp_cons_lbl)

	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 8)
	rv.add_child(stats_row)

	var s1 := _make_stat_tile("BUDGET/YR")
	stats_row.add_child(s1["card"] as Control)
	stat_budget_lbl = s1["val"] as Label

	var s2 := _make_stat_tile("MISSILES")
	stats_row.add_child(s2["card"] as Control)
	stat_missiles_lbl = s2["val"] as Label

	var s3 := _make_stat_tile("APPROVAL")
	stats_row.add_child(s3["card"] as Control)
	stat_approval_lbl = s3["val"] as Label

	vb.add_child(HSeparator.new())

	# Galaxy Generation & Frontier Setup (Build 160)
	var gal_bar := HBoxContainer.new()
	gal_bar.add_theme_constant_override("separation", 6)
	vb.add_child(gal_bar)
	_gal_lbl = Label.new()
	_gal_lbl.text = "GALAXY:"
	_gal_lbl.add_theme_font_size_override("font_size", 11)
	_gal_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	CicThemeType.apply_bold(_gal_lbl)
	gal_bar.add_child(_gal_lbl)

	_gal_canon_btn = Button.new()
	_gal_canon_btn.text = "Canonical (30)"
	_gal_canon_btn.custom_minimum_size = Vector2(118.0, 26.0)
	_gal_canon_btn.add_theme_font_size_override("font_size", 11)
	_gal_canon_btn.pressed.connect(func() -> void: _set_galaxy_mode("canonical"))
	gal_bar.add_child(_gal_canon_btn)

	_gal_rand_btn = Button.new()
	_gal_rand_btn.text = "Randomized + Frontier"
	_gal_rand_btn.custom_minimum_size = Vector2(158.0, 26.0)
	_gal_rand_btn.add_theme_font_size_override("font_size", 11)
	_gal_rand_btn.pressed.connect(func() -> void: _set_galaxy_mode("random"))
	gal_bar.add_child(_gal_rand_btn)

	var gal_spacer := Control.new()
	gal_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gal_bar.add_child(gal_spacer)

	var seed_lbl := Label.new()
	seed_lbl.text = "Seed:"
	seed_lbl.add_theme_font_size_override("font_size", 11)
	gal_bar.add_child(seed_lbl)
	_gal_seed_edit = LineEdit.new()
	_gal_seed_edit.placeholder_text = "Random"
	_gal_seed_edit.custom_minimum_size = Vector2(92.0, 26.0)
	_gal_seed_edit.add_theme_font_size_override("font_size", 11)
	_gal_seed_edit.text_changed.connect(func(_t: String) -> void: _refresh_galaxy_setup_ui())
	gal_bar.add_child(_gal_seed_edit)

	_gal_opts_row = HBoxContainer.new()
	_gal_opts_row.add_theme_constant_override("separation", 5)
	vb.add_child(_gal_opts_row)
	var sys_lbl := Label.new()
	sys_lbl.text = "STAR SYSTEMS:"
	sys_lbl.add_theme_font_size_override("font_size", 11)
	_gal_opts_row.add_child(sys_lbl)

	var minus_btn := Button.new()
	minus_btn.text = "−"
	minus_btn.custom_minimum_size = Vector2(26.0, 24.0)
	minus_btn.pressed.connect(func() -> void: _set_galaxy_systems(galaxy_target_systems - 2))
	_gal_opts_row.add_child(minus_btn)

	_gal_count_lbl = Label.new()
	_gal_count_lbl.text = "50"
	_gal_count_lbl.custom_minimum_size = Vector2(28.0, 0.0)
	_gal_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gal_count_lbl.add_theme_font_size_override("font_size", 12)
	CicThemeType.apply_bold(_gal_count_lbl)
	_gal_opts_row.add_child(_gal_count_lbl)

	var plus_btn := Button.new()
	plus_btn.text = "+"
	plus_btn.custom_minimum_size = Vector2(26.0, 24.0)
	plus_btn.pressed.connect(func() -> void: _set_galaxy_systems(galaxy_target_systems + 2))
	_gal_opts_row.add_child(plus_btn)

	_gal_preset_btns.clear()
	for preset_n in [24, 36, 50, 64, 80]:
		var p_n: int = int(preset_n)
		var pb := Button.new()
		pb.text = "%d" % p_n
		pb.custom_minimum_size = Vector2(36.0, 24.0)
		pb.add_theme_font_size_override("font_size", 11)
		pb.pressed.connect(func() -> void: _set_galaxy_systems(p_n))
		_gal_opts_row.add_child(pb)
		_gal_preset_btns[p_n] = pb

	var span_hint := Label.new()
	span_hint.text = "· Span: 7 sys (+8% R&D & +45 Cr/yr per extra)"
	span_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	span_hint.add_theme_font_size_override("font_size", 10)
	span_hint.add_theme_color_override("font_color", Color(0.76, 0.84, 0.94, 0.85))
	_gal_opts_row.add_child(span_hint)

	# Launch Footer
	var foot_hb := HBoxContainer.new()
	foot_hb.add_theme_constant_override("separation", 10)
	vb.add_child(foot_hb)
	_foot_hint_lbl = Label.new()
	_foot_hint_lbl.text = "30 Star Systems · Pausable Real-Time 4X + SITS Tactical Combat"
	_foot_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_foot_hint_lbl.add_theme_font_size_override("font_size", 11)
	foot_hb.add_child(_foot_hint_lbl)

	_launch_campaign_btn = Button.new()
	_launch_campaign_btn.text = "Commission Command →"
	_launch_campaign_btn.custom_minimum_size = Vector2(215.0, 38.0)
	_launch_campaign_btn.pressed.connect(func() -> void: new_campaign_requested.emit(selected_faction, _build_galaxy_opts()))
	foot_hb.add_child(_launch_campaign_btn)
	_refresh_galaxy_setup_ui()


func _set_galaxy_mode(mode: String) -> void:
	galaxy_mode = "random" if mode == "random" else "canonical"
	_refresh_galaxy_setup_ui()


func _set_galaxy_systems(cnt: int) -> void:
	galaxy_target_systems = clampi(cnt, StrategicStateType.GALAXY_SYSTEMS_MIN, StrategicStateType.GALAXY_SYSTEMS_MAX)
	_refresh_galaxy_setup_ui()


func _parse_seed_val() -> int:
	if _gal_seed_edit == null:
		return 0
	var s := _gal_seed_edit.text.strip_edges()
	if s.is_valid_int():
		return maxi(0, int(s))
	return 0


func _build_galaxy_opts() -> Dictionary:
	return {
		"mode": galaxy_mode,
		"target_systems": galaxy_target_systems if galaxy_mode == "random" else 30,
		"seed": _parse_seed_val(),
	}


func _refresh_galaxy_setup_ui() -> void:
	var is_rand := galaxy_mode == "random"
	if _gal_canon_btn != null:
		_gal_canon_btn.modulate = Color(0.55, 1.0, 0.78) if not is_rand else Color(0.72, 0.78, 0.86)
	if _gal_rand_btn != null:
		_gal_rand_btn.modulate = Color(0.55, 1.0, 0.78) if is_rand else Color(0.72, 0.78, 0.86)
	if _gal_opts_row != null:
		_gal_opts_row.visible = is_rand
	if _gal_count_lbl != null:
		_gal_count_lbl.text = "%d" % galaxy_target_systems
	for k in _gal_preset_btns.keys():
		var pb: Button = _gal_preset_btns[k]
		pb.modulate = Color(1.0, 0.88, 0.45) if int(k) == galaxy_target_systems else Color(0.76, 0.82, 0.90)
	if _foot_hint_lbl != null:
		var sd := _parse_seed_val()
		var sd_txt := ("Seed #%d" % sd) if sd > 0 else "Random Seed"
		if is_rand:
			_foot_hint_lbl.text = "%d Star Systems (Randomized + Expanded Frontier · %s) · Real-Time 4X + SITS" % [galaxy_target_systems, sd_txt]
		else:
			_foot_hint_lbl.text = "30 Star Systems (Canonical Honorverse · %s) · Real-Time 4X + SITS" % sd_txt


func _make_capability_bar(cap_title: String) -> Dictionary:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	var row := HBoxContainer.new()
	box.add_child(row)
	var t_lbl := Label.new()
	t_lbl.text = cap_title
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.add_theme_font_size_override("font_size", 10)
	CicThemeType.apply_bold(t_lbl)
	row.add_child(t_lbl)
	var val_lbl := Label.new()
	val_lbl.text = "100%"
	val_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(val_lbl)
	row.add_child(val_lbl)

	var track := ColorRect.new()
	track.custom_minimum_size = Vector2(0.0, 7.0)
	track.color = Color(0.10, 0.14, 0.22, 0.90)
	box.add_child(track)

	var fill := ColorRect.new()
	fill.anchor_left = 0.0
	fill.anchor_top = 0.0
	fill.anchor_bottom = 1.0
	fill.anchor_right = 0.68
	fill.color = CicThemeType.token("accent_primary")
	track.add_child(fill)
	return {"box": box, "val_lbl": val_lbl, "fill": fill}


func _make_stat_tile(tile_title: String) -> Dictionary:
	var card := MilspecPanelType.new(true, false, 8.0, 6.0)
	card.bracket_length = 4.0
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stat_cards.append(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	card.add_child(v)
	var k := Label.new()
	k.text = tile_title
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	k.add_theme_font_size_override("font_size", 10)
	CicThemeType.apply_bold(k)
	v.add_child(k)
	var val := Label.new()
	val.text = "0"
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.add_theme_font_size_override("font_size", 13)
	CicThemeType.apply_bold(val)
	v.add_child(val)
	return {"card": card, "val": val}


func _build_skirmish_stage(parent: Control) -> void:
	skirmish_card = MilspecPanelType.new(false, true, 18.0, 16.0)
	skirmish_card.custom_minimum_size = Vector2(670.0, 0.0)
	skirmish_card.visible = false
	parent.add_child(skirmish_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	skirmish_card.add_child(vb)

	_skirmish_hdr_strip = CicWidgetsType.make_header_strip(CicThemeType.token("accent_secondary"), 10.0, 6.0)
	vb.add_child(_skirmish_hdr_strip)
	var hdr := HBoxContainer.new()
	_skirmish_hdr_strip.add_child(hdr)
	var hdr_t := VBoxContainer.new()
	hdr_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(hdr_t)
	_skirmish_k_lbl = Label.new()
	_skirmish_k_lbl.text = "DIRECT COMBAT SIMULATION"
	_skirmish_k_lbl.add_theme_font_size_override("font_size", 11)
	_skirmish_k_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
	CicThemeType.apply_bold(_skirmish_k_lbl)
	hdr_t.add_child(_skirmish_k_lbl)
	_skirmish_h_lbl = Label.new()
	_skirmish_h_lbl.text = "QUICK TACTICAL BATTLE & SCENARIOS"
	_skirmish_h_lbl.add_theme_font_size_override("font_size", 17)
	CicThemeType.apply_bold(_skirmish_h_lbl)
	hdr_t.add_child(_skirmish_h_lbl)
	var close_b := Button.new()
	close_b.text = "✕ Close"
	close_b.pressed.connect(func() -> void: open_stage("idle"))
	hdr.add_child(close_b)

	vb.add_child(HSeparator.new())

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid)

	_skirmish_title_lbls.clear()
	for spec in [
		["01 · BASILISK STATION", "Light Cruiser Duel · HMS Fearless vs PRN Q-Ship Raider"],
		["02 · YELTSIN'S STAR", "Wall of Battle Intercept · Superdreadnought Pod Exchange"],
		["03 · SILENT RUNNING AMBUSH", "Stealth Destroyer Picket & Cold Pod Minefield Trap"],
		["04 · CUSTOM FLEET SKIRMISH", "Pick ship classes, officer grades, and tactical start range"],
	]:
		var scard := MilspecPanelType.new(true, false, 12.0, 10.0)
		scard.bracket_length = 5.0
		scard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_skirmish_cards.append(scard)
		grid.add_child(scard)
		var sv := VBoxContainer.new()
		sv.add_theme_constant_override("separation", 4)
		scard.add_child(sv)
		var st := Label.new()
		st.text = str(spec[0])
		st.add_theme_font_size_override("font_size", 12)
		CicThemeType.apply_bold(st)
		sv.add_child(st)
		_skirmish_title_lbls.append(st)
		var sd := Label.new()
		sd.text = str(spec[1])
		sd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sd.add_theme_font_size_override("font_size", 11)
		sv.add_child(sd)

	vb.add_child(HSeparator.new())

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	vb.add_child(foot)
	_deploy_skirmish_btn = Button.new()
	_deploy_skirmish_btn.text = "Deploy to Battlespace →"
	_deploy_skirmish_btn.custom_minimum_size = Vector2(220.0, 38.0)
	_deploy_skirmish_btn.pressed.connect(func() -> void: quick_tactical_requested.emit())
	foot.add_child(_deploy_skirmish_btn)


func _build_idle_stage(parent: Control) -> void:
	idle_box = VBoxContainer.new()
	idle_box.visible = false
	idle_box.alignment = BoxContainer.ALIGNMENT_CENTER
	idle_box.add_theme_constant_override("separation", 4)
	parent.add_child(idle_box)

	_idle_hdr_lbl = Label.new()
	_idle_hdr_lbl.text = "FLAGSHIP TELEMETRY READY"
	_idle_hdr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_idle_hdr_lbl.add_theme_font_size_override("font_size", 12)
	CicThemeType.apply_bold(_idle_hdr_lbl)
	idle_box.add_child(_idle_hdr_lbl)

	var d := Label.new()
	d.text = "Select an Admiralty operation from the left console"
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	d.add_theme_font_size_override("font_size", 12)
	idle_box.add_child(d)


func _on_palette_selected(idx: int) -> void:
	if palette_select == null:
		return
	var pal_id := str(palette_select.get_item_metadata(idx))
	var clean_pal := GameSettingsType.set_ui_palette(pal_id, true)
	refresh_cic_theme()
	palette_changed.emit(clean_pal)


func open_stage(stage_id: String) -> void:
	var clean_s := stage_id if stage_id in ["campaign", "skirmish", "idle"] else "idle"
	active_stage = clean_s
	if campaign_card != null:
		campaign_card.visible = (clean_s == "campaign")
	if skirmish_card != null:
		skirmish_card.visible = (clean_s == "skirmish")
	if idle_box != null:
		idle_box.visible = (clean_s == "idle")
	refresh_cic_theme()


func _select_faction(fid: String) -> void:
	if not StrategicStateType.FACTION_DEFS.has(fid):
		return
	selected_faction = fid
	var fd: Dictionary = StrategicStateType.FACTION_DEFS[fid]
	var fcol: Color = StrategicStateType.faction_color(fid)

	for k in faction_btns.keys():
		var fk := str(k)
		var b: Button = faction_btns[fk]
		var is_sel: bool = (fk == fid)
		b.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", is_sel))
		b.add_theme_color_override("font_color", fcol if is_sel else CicThemeType.token("text_muted"))

	if emp_crest_lbl != null:
		emp_crest_lbl.text = str(fd["short"])
		emp_crest_lbl.add_theme_color_override("font_color", fcol)
	if _crest_box != null:
		_crest_box.custom_bracket_color = fcol
		_crest_box.queue_redraw()
	if emp_name_lbl != null:
		emp_name_lbl.text = str(fd["name"])
		emp_name_lbl.add_theme_color_override("font_color", CicThemeType.token("text_main"))
	if emp_prefix_lbl != null:
		emp_prefix_lbl.text = "Hull Prefix: %s" % str(fd.get("prefix", "HMS"))
		emp_prefix_lbl.add_theme_color_override("font_color", CicThemeType.token("text_dim"))

	var trade_pct := roundi(float(fd.get("trade_mult", 1.0)) * 100.0)
	var yard_pct := roundi(float(fd.get("yard_mult", 1.0)) * 100.0)
	var crew_pct := roundi(float(fd.get("crew_bonus", 1.0)) * 100.0)
	if bar_trade_lbl != null and bar_trade_fill != null:
		bar_trade_lbl.text = "%d%%" % trade_pct
		bar_trade_fill.anchor_right = clampf(float(trade_pct) / 145.0, 0.15, 1.0)
	if bar_yard_lbl != null and bar_yard_fill != null:
		bar_yard_lbl.text = "%d%%" % yard_pct
		bar_yard_fill.anchor_right = clampf(float(yard_pct) / 145.0, 0.15, 1.0)
	if bar_crew_lbl != null and bar_crew_fill != null:
		bar_crew_lbl.text = "%d%%" % crew_pct
		bar_crew_fill.anchor_right = clampf(float(crew_pct) / 130.0, 0.15, 1.0)

	if emp_pros_lbl != null:
		emp_pros_lbl.text = str(fd["pros"])
	if emp_cons_lbl != null:
		emp_cons_lbl.text = str(fd["cons"])
	if stat_budget_lbl != null:
		stat_budget_lbl.text = "%d Cr" % int(fd["annual_budget"])
	if stat_missiles_lbl != null:
		stat_missiles_lbl.text = "%d" % int(fd["start_missiles"])
	if stat_approval_lbl != null:
		stat_approval_lbl.text = "%d%%" % roundi(float(fd["start_approval"]))


func refresh_continue_state() -> void:
	if continue_btn == null:
		return
	var info := StrategicStateType.save_summary()
	if info.is_empty():
		continue_btn.text = "CONTINUE CAMPAIGN  [NO SAVE]"
		continue_btn.disabled = true
		if continue_sub_lbl != null:
			continue_sub_lbl.text = "No saved strategic campaign found"
	else:
		continue_btn.text = "CONTINUE CAMPAIGN  [RESUME]"
		continue_btn.disabled = false
		if continue_sub_lbl != null:
			continue_sub_lbl.text = "%s · %s · %d Fleets" % [
				str(info["faction_name"]), str(info["date"]), int(info["fleets"])]
	refresh_cic_theme()


func _make_strip_style(accent: Color, pad_x: float = 10.0, pad_y: float = 6.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(accent.r * 0.30, accent.g * 0.30, accent.b * 0.30, 0.38)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.42)
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = 3
	sb.corner_radius_top_right = 3
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func refresh_cic_theme() -> void:
	var prim: Color = CicThemeType.token("accent_primary")
	var sec: Color = CicThemeType.token("accent_secondary")
	var good_c: Color = CicThemeType.token("good")
	var alert_c: Color = CicThemeType.token("alert")
	var muted: Color = CicThemeType.token("text_muted")
	var main_c: Color = CicThemeType.token("text_main")

	if palette_select != null:
		var cur_p := GameSettingsType.ui_palette()
		for i in range(palette_select.get_item_count()):
			if str(palette_select.get_item_metadata(i)) == cur_p:
				palette_select.select(i)
				break

	if _status_lbl != null:
		_status_lbl.add_theme_color_override("font_color", prim)
	if _pal_lbl != null:
		_pal_lbl.add_theme_color_override("font_color", muted)
	if _overline_lbl != null:
		_overline_lbl.add_theme_color_override("font_color", sec)
	if _wordmark_prefix_lbl != null:
		_wordmark_prefix_lbl.add_theme_color_override("font_color", main_c)
	if _wordmark_fleet_lbl != null:
		_wordmark_fleet_lbl.add_theme_color_override("font_color", prim)
	if _subtitle_lbl != null:
		_subtitle_lbl.add_theme_color_override("font_color", muted)
	if _campaign_hdr_strip != null:
		_campaign_hdr_strip.add_theme_stylebox_override("panel", _make_strip_style(prim, 10.0, 6.0))
	if _campaign_k_lbl != null:
		_campaign_k_lbl.add_theme_color_override("font_color", prim)
	if _campaign_h_lbl != null:
		_campaign_h_lbl.add_theme_color_override("font_color", main_c)
	if _skirmish_hdr_strip != null:
		_skirmish_hdr_strip.add_theme_stylebox_override("panel", _make_strip_style(sec, 10.0, 6.0))
	if _skirmish_k_lbl != null:
		_skirmish_k_lbl.add_theme_color_override("font_color", sec)
	if _skirmish_h_lbl != null:
		_skirmish_h_lbl.add_theme_color_override("font_color", main_c)
	if _pros_hdr_lbl != null:
		_pros_hdr_lbl.add_theme_color_override("font_color", good_c)
	if _cons_hdr_lbl != null:
		_cons_hdr_lbl.add_theme_color_override("font_color", alert_c)
	if _gal_lbl != null:
		_gal_lbl.add_theme_color_override("font_color", prim)
	if _idle_hdr_lbl != null:
		_idle_hdr_lbl.add_theme_color_override("font_color", prim)
	for stl in _skirmish_title_lbls:
		var lbl_s: Label = stl
		if lbl_s != null:
			lbl_s.add_theme_color_override("font_color", prim)
	if _footer_left_lbl != null:
		_footer_left_lbl.add_theme_color_override("font_color", CicThemeType.token("text_dim"))
	if _footer_palette_lbl != null:
		_footer_palette_lbl.text = "BORDER STYLE: MILSPEC BRACKETS [ ]  ·  PALETTE: %s" % CicThemeType.palette_label().to_upper()
		_footer_palette_lbl.add_theme_color_override("font_color", prim)

	if continue_btn != null:
		var has_s := not continue_btn.disabled
		continue_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal" if has_s else "disabled", has_s))
		continue_btn.add_theme_color_override("font_color", sec if has_s else CicThemeType.token("text_dim"))
	if continue_sub_lbl != null:
		continue_sub_lbl.add_theme_color_override("font_color", muted)

	for nk in nav_btns.keys():
		var nb: Button = nav_btns[nk]
		var is_act := str(nk) == active_stage
		nb.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", is_act))
		nb.add_theme_color_override("font_color", prim if is_act else main_c)

	if bar_trade_lbl != null:
		bar_trade_lbl.add_theme_color_override("font_color", prim)
	if bar_trade_fill != null:
		bar_trade_fill.color = prim
	if bar_yard_lbl != null:
		bar_yard_lbl.add_theme_color_override("font_color", sec)
	if bar_yard_fill != null:
		bar_yard_fill.color = sec
	if bar_crew_lbl != null:
		bar_crew_lbl.add_theme_color_override("font_color", good_c)
	if bar_crew_fill != null:
		bar_crew_fill.color = good_c
	if stat_budget_lbl != null:
		stat_budget_lbl.add_theme_color_override("font_color", sec)
	if stat_missiles_lbl != null:
		stat_missiles_lbl.add_theme_color_override("font_color", prim)
	if stat_approval_lbl != null:
		stat_approval_lbl.add_theme_color_override("font_color", good_c)
	if _launch_campaign_btn != null:
		_launch_campaign_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
		_launch_campaign_btn.add_theme_color_override("font_color", prim)
	if _deploy_skirmish_btn != null:
		_deploy_skirmish_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
		_deploy_skirmish_btn.add_theme_color_override("font_color", sec)

	for mp in [campaign_card, _sub_dossier_card, _crest_box, skirmish_card]:
		if mp != null:
			(mp as MilspecPanelType).refresh_cic_theme()
	for scard in _stat_cards:
		(scard as MilspecPanelType).refresh_cic_theme()
	for skc in _skirmish_cards:
		(skc as MilspecPanelType).refresh_cic_theme()

	_select_faction(selected_faction)
	queue_redraw()
