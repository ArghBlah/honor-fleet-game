# Build 209/211: Living Admiralty CIC Intro Screen ("Honor of the Fleet")
# Asymmetric Left Command Rail + Full-Bleed Ship Hero-Plate Backdrop + Framed Flag Officer Portraits
# + Interactive Star Nation Showcase, 4-Empire Commission Dossier & Full SITS 2.0 Scenario Browser.
class_name MainMenuOverlay
extends Control

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const CicPagedListType = preload("res://scripts/ui/cic_paged_list.gd")
const MilspecPanelType = preload("res://scripts/ui/milspec_panel.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const ShipArtLibraryType = preload("res://scripts/ui/ship_art_library.gd")
const PortraitLibraryType = preload("res://scripts/ui/portrait_library.gd")
const ScenarioDataType = preload("res://scripts/scenarios/scenario_data.gd")
const CampaignBookmarksType = preload("res://scripts/strategic/campaign_bookmarks.gd")
const EmpireIdentityType = preload("res://scripts/strategic/empire_identity.gd")

signal new_campaign_requested(faction_id: String, galaxy_opts: Dictionary)
signal continue_campaign_requested()
signal quick_tactical_requested()
signal scenario_launch_requested(sc: Dictionary)
signal scenario_customize_requested(sc: Dictionary)
signal scenario_editor_requested()
signal settings_requested()
signal exit_requested()
signal palette_changed(new_palette: String)

const SHOWCASE_DATA := {
	"manticore": {
		"short": "RMN",
		"label": "Manticore",
		"ship_name": "HMS MEDUSA",
		"hull_class": "MEDUSA-CLASS SD(P) · PODNOUGHT",
		"tagline": "Roll-capable pod-laying superdreadnought anchored by the Royal Manticoran Navy's Ghost Rider ECM suite.",
		"ship_tier": "podnought",
		"portrait_id": "manticore/flag_01",
		"officer_name": "RADM Helena Vance-Kerr",
		"fleet": "HOME FLEET COMMAND",
		"quote": "\"Keep the wedge rolled to the threat bearing and let the pod layers speak at twenty million klicks.\"",
		"broadsides": "Pod-Heavy · 140+",
		"doctrine": "Precision Volley",
	},
	"haven": {
		"short": "PN",
		"label": "Haven",
		"ship_name": "PNS SOVEREIGN OF SPACE",
		"hull_class": "DUQUESNE-CLASS SD(P) · WALLER",
		"tagline": "Mass-produced fleet waller built to absorb punishment and overwhelm enemy point defense by sheer salvo volume.",
		"ship_tier": "podnought",
		"portrait_id": "haven/flag_01",
		"officer_name": "ADM Sabine Deschamps",
		"fleet": "FRONTIER ASSAULT FLEET",
		"quote": "\"Numbers have a quality all their own—and our yards never stop pouring hull metal.\"",
		"broadsides": "Saturation · 160+",
		"doctrine": "Massed Wall",
	},
	"andermani": {
		"short": "IAN",
		"label": "Andermani",
		"ship_name": "SMS DERFFLINGER",
		"hull_class": "KAISER-CLASS SD(P) · IMPERIAL WALL",
		"tagline": "Disciplined Prussian-doctrine superdreadnought pairing heavy armor belting with devastating energy-range fire.",
		"ship_tier": "podnought",
		"portrait_id": "andermani/flag_01",
		"officer_name": "KADM Lukas von Kreutz",
		"fleet": "IMPERIAL BATTLE SQUADRON",
		"quote": "\"Close the range under disciplined fire; when the grasers bear, the engagement is already decided.\"",
		"broadsides": "Balanced · 130+",
		"doctrine": "Armored Decisive",
	},
	"silesia": {
		"short": "SCN",
		"label": "Silesia",
		"ship_name": "SCS STAR SOVEREIGN",
		"hull_class": "CONFEDERACY SD(P) · RAIDER FLAG",
		"tagline": "Opportunistic frontier capital ship backed by nimble commerce raiders, privateer networks, and ambush tactics.",
		"ship_tier": "podnought",
		"portrait_id": "silesia/flag_01",
		"officer_name": "CDRE Alistair 'Red' Vane",
		"fleet": "CONFEDERACY RAIDER WING",
		"quote": "\"Never fight a fair wall-of-battle when you can bleed their convoys dry in the dark.\"",
		"broadsides": "Asymmetric · 110+",
		"doctrine": "Commerce Raid",
	},
}

const SHIP_CLASS_LABELS := {
	"courageous": "Courageous CL",
	"apollo": "Apollo CL (Legacy)",
	"falcon": "Falcon DD",
	"star_knight": "Star Knight BC",
	"prince_consort": "Prince Consort CA",
	"reliant": "Reliant BC",
	"crusader": "Crusader CA",
	"majestic": "Majestic DN",
	"gryphon": "Gryphon SD",
	"medusa_sdp": "Medusa SD(P)",
	"roland_ddp": "Roland DD(P)",
	"minotaur_clac": "Minotaur CLAC",
	"wayfarer_q": "Wayfarer Q-Ship",
	"pathfinder": "Pathfinder SC",
	"daedalus": "Daedalus Tender (Aux)",
	"vauban_minelayer": "Vauban Minelayer (Aux)",
	"vulcan_tender": "Vulcan Tender (Aux)",
	"korsarz_minelayer": "Korsarz Minelayer (Aux)",
	"conqueror": "Conqueror CA",
	"bastogne": "Bastogne DD",
	"chanson": "Chanson CL",
	"brilliance": "Brilliance CL",
	"sword": "Sword BC",
	"sultan": "Sultan BC",
	"mars": "Mars CA",
	"mars_b": "Mars-B BC",
	"astra": "Astra SD",
	"duquesne": "Duquesne SD(P)",
	"valkyrie": "Valkyrie DD",
	"kaiser": "Kaiser SD(P)",
	"derfflinger": "Derfflinger BC",
	"raider": "Commerce Raider",
}

var build_tag := "209"
var active_stage := "idle"
var selected_faction := "manticore"
var galaxy_mode := "canonical"
var galaxy_target_systems := 50
var campaign_scale: String = "standard"
var campaign_difficulty: String = "commodore"
var randomize_wormholes: bool = false
var anim_t := 0.0
var _starfield: Array = []

# Showcase state
var _auto_cycle := true
var _intro_plate_cache: Dictionary = {}
var _cycle_accum := 0.0
var _backdrop_faction := "manticore"
var _backdrop_tier := "podnought"
var _backdrop_tex: Texture2D = null
var _prev_backdrop_tex: Texture2D = null
var _backdrop_fade := 1.0
var _selected_skirmish_idx := 0
var _saved_faction_id := "manticore"
var _has_save := false

# Left Command Rail references
var _left_rail: PanelContainer
var continue_btn: Button
var continue_sub_lbl: Label
var _continue_card: MilspecPanelType
var _continue_portrait_rect: TextureRect
var _continue_portrait_tag: Label
var _continue_kicker_lbl: Label
var _continue_badge_lbl: Label
var _continue_title_lbl: Label
var _continue_has_box: HBoxContainer
var _continue_empty_box: HBoxContainer
var nav_btns: Dictionary = {}
var _pal_btns: Dictionary = {}
var faction_btns: Dictionary = {}
var _idle_nation_btns: Dictionary = {}
var _auto_cycle_btn: Button

var _status_lbl: Label
var _build_badge_lbl: Label
var _overline_lbl: Label
var _wordmark_prefix_lbl: Label
var _wordmark_fleet_lbl: Label
var _subtitle_lbl: Label
var _pal_lbl: Label
var _rail_stage_lbl: Label
var _rail_keys_lbl: Label

# Idle Showcase references
var idle_box: VBoxContainer
var _idle_hdr_lbl: Label
var _idle_hull_pill: PanelContainer
var _idle_ship_name_lbl: Label
var _idle_tagline_lbl: Label
var _idle_dossier_card: MilspecPanelType
var _idle_portrait_rect: TextureRect
var _idle_portrait_tag: Label
var _idle_nation_lbl: Label
var _idle_fleet_lbl: Label
var _idle_officer_lbl: Label
var _idle_quote_lbl: Label
var _idle_broadsides_lbl: Label
var _idle_doctrine_lbl: Label
var _idle_play_btn: Button

# Campaign Setup references (preserving all headless test hooks)
var campaign_card: MilspecPanelType
var _campaign_hdr_strip: PanelContainer
var _campaign_k_lbl: Label
var _campaign_h_lbl: Label
var _sub_dossier_card: MilspecPanelType
var _crest_box: MilspecPanelType
var _camp_portrait_rect: TextureRect
var _camp_portrait_tag: Label
var _stat_cards: Array = []
var emp_crest_lbl: Label
var emp_name_lbl: Label
var emp_prefix_lbl: Label
var bar_trade_lbl: Label
var bar_trade_fill: ColorRect
var bar_yard_lbl: Label
var bar_yard_fill: ColorRect
var bar_crew_lbl: Label
var bar_crew_fill: ColorRect
var _pros_hdr_lbl: Label
var _cons_hdr_lbl: Label
var emp_pros_lbl: Label
var emp_cons_lbl: Label
var stat_budget_lbl: Label
var stat_missiles_lbl: Label
var stat_approval_lbl: Label
var _gal_lbl: Label
var _gal_canon_btn: Button
var _gal_rand_btn: Button
var _gal_opts_row: HBoxContainer
var _gal_preset_btns: Dictionary = {}
var _gal_count_lbl: Label
var _gal_seed_edit: LineEdit
var campaign_bookmark: String = "1905_haven_war"
var _bookmark_lbl: Label
var _bookmark_btns: Dictionary = {}
var _scale_lbl: Label
var _scale_btns: Dictionary = {}
var _diff_lbl: Label
var _diff_btns: Dictionary = {}
var _rand_wh_btn: Button
var _foot_hint_lbl: Label
var _launch_campaign_btn: Button

# Skirmish Stage references (Build 211: Full 2-Column Scenario Browser + Custom Quick Battle)
var skirmish_card: MilspecPanelType
var _skirmish_hdr_strip: PanelContainer
var _skirmish_k_lbl: Label
var _skirmish_h_lbl: Label
var _skirmish_scenarios: Array = []
var _skirmish_list_card: MilspecPanelType
var _skirmish_list_hdr_lbl: Label
var _skirmish_category: String = "scenarios"
var _skirmish_cat_scenarios_btn: Button
var _skirmish_cat_tutorials_btn: Button
var _skirmish_cat_showcase_btn: Button
var _skirmish_visible_indices: Array[int] = []
var _skirmish_custom_btn: Button
var _skirmish_paged_list: CicPagedListType
var _skirmish_row_btns: Array = []
var _skirmish_brief_card: MilspecPanelType
var _skirmish_friendly_card: MilspecPanelType
var _skirmish_hostile_card: MilspecPanelType
var _skirmish_map_card: MilspecPanelType
var _skirmish_portrait_rect: TextureRect
var _skirmish_portrait_tag: Label
var _skirmish_brief_meta: Label
var _skirmish_brief_title: Label
var _skirmish_obj_lbl: Label
var _skirmish_desc_hdr: Label
var _skirmish_brief_desc: Label
var _skirmish_friendly_hdr: Label
var _skirmish_friendly_lbl: Label
var _skirmish_hostile_hdr: Label
var _skirmish_hostile_lbl: Label
var _skirmish_map_hdr: Label
var _skirmish_map_lbl: Label
var _skirmish_customize_btn: Button
var _deploy_skirmish_btn: Button


func _init(p_build: String = "209") -> void:
	build_tag = p_build
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var sr := RandomNumberGenerator.new()
	sr.seed = 1905209
	for _i in range(72):
		_starfield.append({
			"nx": sr.randf_range(0.02, 0.98),
			"ny": sr.randf_range(0.03, 0.97),
			"r": sr.randf_range(0.8, 1.8),
			"a": sr.randf_range(0.14, 0.42),
		})


func _ready() -> void:
	_build_menu()
	_select_faction(selected_faction)
	_select_skirmish(0)
	open_stage(active_stage)
	refresh_continue_state()
	refresh_cic_theme()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if _gal_seed_edit != null and _gal_seed_edit.has_focus():
			return
		var k := (event as InputEventKey).keycode
		if k == KEY_ESCAPE and active_stage != "idle":
			open_stage("idle")
			get_viewport().set_input_as_handled()
		elif k == KEY_1:
			_cycle_accum = 0.0
			_select_faction("manticore")
		elif k == KEY_2:
			_cycle_accum = 0.0
			_select_faction("haven")
		elif k == KEY_3:
			_cycle_accum = 0.0
			_select_faction("andermani")
		elif k == KEY_4:
			_cycle_accum = 0.0
			_select_faction("silesia")


func _process(delta: float) -> void:
	if not visible:
		return
	anim_t += delta
	if _backdrop_fade < 1.0:
		_backdrop_fade = minf(1.0, _backdrop_fade + delta * 3.2)
	if active_stage == "idle" and _auto_cycle:
		_cycle_accum += delta
		if _cycle_accum >= 7.0:
			_cycle_accum = 0.0
			var order: Array = StrategicStateType.PLAYABLE_FACTIONS
			var idx := order.find(selected_faction)
			var next_fid := str(order[(idx + 1) % order.size()])
			_select_faction(next_fid)
	queue_redraw()


func _set_auto_cycle(enabled: bool) -> void:
	_auto_cycle = enabled
	_cycle_accum = 0.0
	if _auto_cycle_btn != null:
		_auto_cycle_btn.text = "AUTO-CYCLE: ON" if _auto_cycle else "AUTO-CYCLE: OFF"


func _load_intro_plate(fid: String, tier: String = "podnought") -> Texture2D:
	if _intro_plate_cache.has(fid):
		var cached = _intro_plate_cache[fid]
		if cached is Texture2D:
			return cached as Texture2D
	var res_path := "res://assets/intro/%s.webp" % fid
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		var loaded = ResourceLoader.load(res_path)
		if loaded is Texture2D:
			tex = loaded as Texture2D
	if tex == null:
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	if tex == null:
		tex = ShipArtLibraryType.load_ship_plate(fid, tier)
	if tex != null:
		_intro_plate_cache[fid] = tex
	return tex


func _set_backdrop(fid: String, tier: String = "podnought") -> void:
	var clean_f := fid if SHOWCASE_DATA.has(fid) else "manticore"
	var clean_t := tier if tier != "" else "podnought"
	if clean_f == _backdrop_faction and clean_t == _backdrop_tier and _backdrop_tex != null:
		return
	_prev_backdrop_tex = _backdrop_tex
	_backdrop_faction = clean_f
	_backdrop_tier = clean_t
	_backdrop_tex = _load_intro_plate(clean_f, clean_t)
	_backdrop_fade = 0.0 if _prev_backdrop_tex != null else 1.0
	queue_redraw()


func _draw_cover_texture(tex: Texture2D, rect: Rect2, alpha: float, drift_phase: float) -> void:
	if tex == null or alpha <= 0.001 or rect.size.x <= 4.0 or rect.size.y <= 4.0:
		return
	var tw: float = float(tex.get_width())
	var th: float = float(tex.get_height())
	if tw <= 1.0 or th <= 1.0:
		return
	var zoom: float = 1.05 + 0.03 * sin(drift_phase * 0.24)
	var scale_f: float = maxf(rect.size.x / tw, rect.size.y / th) * zoom
	var draw_w: float = tw * scale_f
	var draw_h: float = th * scale_f
	var drift_x: float = sin(drift_phase * 0.17) * minf(18.0, (draw_w - rect.size.x) * 0.35)
	var drift_y: float = cos(drift_phase * 0.13) * minf(12.0, (draw_h - rect.size.y) * 0.35)
	var dst := Rect2(
		rect.position.x + (rect.size.x - draw_w) * 0.5 + drift_x,
		rect.position.y + (rect.size.y - draw_h) * 0.5 + drift_y,
		draw_w,
		draw_h
	)
	var src_x: float = maxf(0.0, (rect.position.x - dst.position.x) / scale_f)
	var src_y: float = maxf(0.0, (rect.position.y - dst.position.y) / scale_f)
	var src_w: float = minf(tw - src_x, rect.size.x / scale_f)
	var src_h: float = minf(th - src_y, rect.size.y / scale_f)
	draw_texture_rect_region(tex, rect, Rect2(src_x, src_y, src_w, src_h), Color(1.0, 1.0, 1.0, alpha))


func _draw() -> void:
	if not visible:
		return
	var w: float = maxf(640.0, size.x)
	var h: float = maxf(400.0, size.y)
	var bg_col: Color = CicThemeType.token("bg_space")
	var grid_col: Color = CicThemeType.token("grid_line")
	var prim: Color = CicThemeType.token("accent_primary")
	var sec: Color = CicThemeType.token("accent_secondary")

	# 1. Deep-space base
	draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), bg_col)

	# 2. Right-stage full-bleed Keith Parkinson ship hero plate
	var rail_w: float = _left_rail.size.x if (_left_rail != null and _left_rail.size.x > 100.0) else 390.0
	var stage_rect := Rect2(Vector2(rail_w, 0.0), Vector2(maxf(200.0, w - rail_w), h))

	if _prev_backdrop_tex != null and _backdrop_fade < 1.0:
		_draw_cover_texture(_prev_backdrop_tex, stage_rect, 1.0 - _backdrop_fade, anim_t)
	if _backdrop_tex != null:
		_draw_cover_texture(_backdrop_tex, stage_rect, _backdrop_fade, anim_t)
	else:
		# Clean fallback starfield + grid when running headless or without textures
		var step: float = 48.0
		var gx: float = rail_w
		while gx <= w:
			draw_line(Vector2(gx, 0.0), Vector2(gx, h), grid_col, 1.0)
			gx += step
		var gy: float = 0.0
		while gy <= h:
			draw_line(Vector2(rail_w, gy), Vector2(w, gy), grid_col, 1.0)
			gy += step
		for st in _starfield:
			var sd: Dictionary = st
			var p := Vector2(rail_w + float(sd["nx"]) * stage_rect.size.x, float(sd["ny"]) * h)
			draw_circle(p, float(sd["r"]), Color(0.82, 0.90, 1.0, float(sd["a"])))

	# 3. Cinematic dark gradient scrim over the ship plate (keeps art rich & text razor-sharp)
	var scrim_a: float = 0.50 if active_stage == "idle" else 0.72
	draw_rect(stage_rect, Color(bg_col.r, bg_col.g, bg_col.b, scrim_a))

	# Horizontal left-to-right readability vignette along the left edge of the right stage
	var grad_l := PackedColorArray([
		Color(bg_col.r, bg_col.g, bg_col.b, 0.92),
		Color(bg_col.r, bg_col.g, bg_col.b, 0.10),
		Color(bg_col.r, bg_col.g, bg_col.b, 0.10),
		Color(bg_col.r, bg_col.g, bg_col.b, 0.92),
	])
	var left_fade_w: float = minf(stage_rect.size.x * 0.55, 420.0)
	draw_polygon(PackedVector2Array([
		Vector2(rail_w, 0.0),
		Vector2(rail_w + left_fade_w, 0.0),
		Vector2(rail_w + left_fade_w, h),
		Vector2(rail_w, h),
	]), grad_l)

	# Bottom readability vignette behind the Flagship & Command Dossier Strip
	var bot_h: float = minf(h * 0.44, 300.0)
	var grad_b := PackedColorArray([
		Color(bg_col.r, bg_col.g, bg_col.b, 0.0),
		Color(bg_col.r, bg_col.g, bg_col.b, 0.0),
		Color(bg_col.r, bg_col.g, bg_col.b, 0.95),
		Color(bg_col.r, bg_col.g, bg_col.b, 0.95),
	])
	draw_polygon(PackedVector2Array([
		Vector2(rail_w, h - bot_h),
		Vector2(w, h - bot_h),
		Vector2(w, h),
		Vector2(rail_w, h),
	]), grad_b)

	# Top subtle vignette behind Star Nation pills
	var top_h: float = 110.0
	var grad_t := PackedColorArray([
		Color(bg_col.r, bg_col.g, bg_col.b, 0.80),
		Color(bg_col.r, bg_col.g, bg_col.b, 0.80),
		Color(bg_col.r, bg_col.g, bg_col.b, 0.0),
		Color(bg_col.r, bg_col.g, bg_col.b, 0.0),
	])
	draw_polygon(PackedVector2Array([
		Vector2(rail_w, 0.0),
		Vector2(w, 0.0),
		Vector2(w, top_h),
		Vector2(rail_w, top_h),
	]), grad_t)

	# 4. Subtle rotating tactical gravitic sensor rings over the right stage
	var j_center := Vector2(rail_w + stage_rect.size.x * 0.56, h * 0.46)
	var sc: float = clampf(h / 820.0, 0.65, 1.35)
	var rot_out: float = anim_t * 0.055
	var rot_in: float = -anim_t * 0.085
	_draw_dashed_ring(j_center, 275.0 * sc, rot_out, 30, 0.48, Color(prim.r, prim.g, prim.b, 0.16), 1.0)
	_draw_dashed_ring(j_center, 185.0 * sc, rot_in, 22, 0.54, Color(sec.r, sec.g, sec.b, 0.15), 1.0)
	draw_arc(j_center, 345.0 * sc, 0.0, TAU, 64, Color(prim.r, prim.g, prim.b, 0.08), 1.0)
	draw_line(j_center + Vector2(-360.0 * sc, 0.0), j_center + Vector2(360.0 * sc, 0.0), Color(prim.r, prim.g, prim.b, 0.07), 1.0)
	draw_line(j_center + Vector2(0.0, -320.0 * sc), j_center + Vector2(0.0, 320.0 * sc), Color(prim.r, prim.g, prim.b, 0.07), 1.0)


func _draw_dashed_ring(center_p: Vector2, rad: float, start_ang: float, segs: int, duty: float, col: Color, width: float) -> void:
	var step_a: float = TAU / float(maxi(4, segs))
	for i in range(segs):
		var a0: float = start_ang + float(i) * step_a
		var a1: float = a0 + step_a * duty
		draw_arc(center_p, rad, a0, a1, 4, col, width)


func _build_menu() -> void:
	var split := HBoxContainer.new()
	split.set_anchors_preset(Control.PRESET_FULL_RECT)
	split.add_theme_constant_override("separation", 0)
	add_child(split)

	# ==================== LEFT ADMIRALTY COMMAND RAIL ====================
	_left_rail = PanelContainer.new()
	_left_rail.custom_minimum_size = Vector2(390.0, 0.0)
	_left_rail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(_left_rail)

	var rail_v := VBoxContainer.new()
	rail_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rail_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rail_v.add_theme_constant_override("separation", 12)
	_left_rail.add_child(rail_v)

	# Top Status Row: ● ADMIRALTY CIC · 1905 PD   [BLD 209]
	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 8)
	rail_v.add_child(status_row)

	_status_lbl = Label.new()
	_status_lbl.text = "● ADMIRALTY CIC · 1905 PD"
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.add_theme_font_size_override("font_size", 10)
	CicThemeType.apply_bold(_status_lbl)
	status_row.add_child(_status_lbl)

	_build_badge_lbl = Label.new()
	_build_badge_lbl.text = "BLD %s" % build_tag
	_build_badge_lbl.add_theme_font_size_override("font_size", 10)
	CicThemeType.apply_bold(_build_badge_lbl)
	status_row.add_child(_build_badge_lbl)

	rail_v.add_child(HSeparator.new())

	# Live CIC Palette Pill Switcher
	var pal_row := HBoxContainer.new()
	pal_row.add_theme_constant_override("separation", 5)
	rail_v.add_child(pal_row)

	_pal_lbl = Label.new()
	_pal_lbl.text = "CIC"
	_pal_lbl.add_theme_font_size_override("font_size", 10)
	CicThemeType.apply_bold(_pal_lbl)
	pal_row.add_child(_pal_lbl)

	_pal_btns.clear()
	for raw_pid in CicThemeType.PALETTE_ORDER:
		var pal_id := str(raw_pid)
		var pb := Button.new()
		pb.text = CicThemeType.palette_short(pal_id)
		pb.custom_minimum_size = Vector2(44.0, 24.0)
		pb.add_theme_font_size_override("font_size", 10)
		pb.tooltip_text = "Switch CIC Palette: %s" % CicThemeType.palette_label(pal_id)
		pb.pressed.connect(func() -> void: _on_palette_btn_pressed(pal_id))
		pal_row.add_child(pb)
		_pal_btns[pal_id] = pb

	# Wordmark Block
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 3)
	rail_v.add_child(title_box)

	_overline_lbl = Label.new()
	_overline_lbl.text = "— POST-DIASPORA NAVAL COMMAND"
	_overline_lbl.add_theme_font_size_override("font_size", 10)
	CicThemeType.apply_bold(_overline_lbl)
	title_box.add_child(_overline_lbl)

	var wm_row := HBoxContainer.new()
	wm_row.add_theme_constant_override("separation", 8)
	title_box.add_child(wm_row)

	_wordmark_prefix_lbl = Label.new()
	_wordmark_prefix_lbl.text = "HONOR OF THE"
	_wordmark_prefix_lbl.add_theme_font_size_override("font_size", 26)
	CicThemeType.apply_bold(_wordmark_prefix_lbl)
	wm_row.add_child(_wordmark_prefix_lbl)

	_wordmark_fleet_lbl = Label.new()
	_wordmark_fleet_lbl.text = "FLEET"
	_wordmark_fleet_lbl.add_theme_font_size_override("font_size", 26)
	CicThemeType.apply_bold(_wordmark_fleet_lbl)
	wm_row.add_child(_wordmark_fleet_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.text = "4X GALACTIC STRATEGY · SITS 2.0 TACTICAL"
	_subtitle_lbl.add_theme_font_size_override("font_size", 10)
	CicThemeType.apply_bold(_subtitle_lbl)
	title_box.add_child(_subtitle_lbl)

	# Primary Command Navigation Stack
	var nav_v := VBoxContainer.new()
	nav_v.add_theme_constant_override("separation", 10)
	rail_v.add_child(nav_v)

	# 1. CONTINUE CAMPAIGN HERO CARD (with Framed Admiral Portrait)
	_continue_card = MilspecPanelType.new(true, true, 10.0, 10.0)
	_continue_card.bracket_length = 8.0
	_continue_card.custom_minimum_size = Vector2(0.0, 82.0)
	nav_v.add_child(_continue_card)

	var cont_stack := Control.new()
	cont_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cont_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cont_stack.custom_minimum_size = Vector2(0.0, 62.0)
	_continue_card.add_child(cont_stack)

	_continue_has_box = HBoxContainer.new()
	_continue_has_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_continue_has_box.add_theme_constant_override("separation", 12)
	_continue_has_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cont_stack.add_child(_continue_has_box)

	var save_p_frame := _make_portrait_frame(50.0, 60.0)
	_continue_portrait_rect = save_p_frame["rect"] as TextureRect
	_continue_portrait_tag = save_p_frame["tag"] as Label
	_continue_has_box.add_child(save_p_frame["panel"] as Control)

	var save_info_v := VBoxContainer.new()
	save_info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_info_v.alignment = BoxContainer.ALIGNMENT_CENTER
	save_info_v.add_theme_constant_override("separation", 2)
	save_info_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_continue_has_box.add_child(save_info_v)

	var save_top := HBoxContainer.new()
	save_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	save_info_v.add_child(save_top)

	_continue_kicker_lbl = Label.new()
	_continue_kicker_lbl.text = "RESUME COMMAND"
	_continue_kicker_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_continue_kicker_lbl.add_theme_font_size_override("font_size", 10)
	CicThemeType.apply_bold(_continue_kicker_lbl)
	save_top.add_child(_continue_kicker_lbl)

	_continue_badge_lbl = Label.new()
	_continue_badge_lbl.text = "ACTIVE SAVE"
	_continue_badge_lbl.add_theme_font_size_override("font_size", 9)
	CicThemeType.apply_bold(_continue_badge_lbl)
	save_top.add_child(_continue_badge_lbl)

	_continue_title_lbl = Label.new()
	_continue_title_lbl.text = "Continue Campaign"
	_continue_title_lbl.add_theme_font_size_override("font_size", 15)
	CicThemeType.apply_bold(_continue_title_lbl)
	save_info_v.add_child(_continue_title_lbl)

	continue_sub_lbl = Label.new()
	continue_sub_lbl.text = "No saved strategic campaign found"
	continue_sub_lbl.add_theme_font_size_override("font_size", 10)
	continue_sub_lbl.clip_text = true
	save_info_v.add_child(continue_sub_lbl)

	_continue_empty_box = HBoxContainer.new()
	_continue_empty_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_continue_empty_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_continue_empty_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_continue_empty_box.visible = false
	cont_stack.add_child(_continue_empty_box)

	var empty_v := VBoxContainer.new()
	empty_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	empty_v.alignment = BoxContainer.ALIGNMENT_CENTER
	_continue_empty_box.add_child(empty_v)
	var empty_k := Label.new()
	empty_k.text = "NO ACTIVE SAVE"
	empty_k.add_theme_font_size_override("font_size", 10)
	empty_k.add_theme_color_override("font_color", Color(0.55, 0.62, 0.72, 0.8))
	CicThemeType.apply_bold(empty_k)
	empty_v.add_child(empty_k)
	var empty_t := Label.new()
	empty_t.text = "Continue Campaign"
	empty_t.add_theme_font_size_override("font_size", 14)
	empty_t.add_theme_color_override("font_color", Color(0.55, 0.62, 0.72, 0.75))
	CicThemeType.apply_bold(empty_t)
	empty_v.add_child(empty_t)

	continue_btn = Button.new()
	continue_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	continue_btn.flat = true
	continue_btn.text = ""
	continue_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	continue_btn.pressed.connect(func() -> void: continue_campaign_requested.emit())
	continue_btn.mouse_entered.connect(func() -> void:
		if _has_save and active_stage == "idle" and selected_faction != _saved_faction_id:
			_cycle_accum = 0.0
			_select_faction(_saved_faction_id)
	)
	cont_stack.add_child(continue_btn)

	# 2. NEW 4X CAMPAIGN
	nav_btns["campaign"] = _make_primary_nav_button(
		"New 4X Campaign",
		"Select Star Nation, Admiralty & galaxy scale",
		"01 →",
		func() -> void: open_stage("campaign")
	)
	nav_v.add_child(nav_btns["campaign"])

	# 3. QUICK TACTICAL BATTLE
	nav_btns["skirmish"] = _make_primary_nav_button(
		"Quick Tactical Battle",
		"Instant SITS 2.0 fleet engagement scenarios",
		"02 →",
		func() -> void: open_stage("skirmish")
	)
	nav_v.add_child(nav_btns["skirmish"])

	# 4. SECONDARY UTILITY ROW (Editor / Settings / Exit)
	var util_row := HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 8)
	nav_v.add_child(util_row)

	var ed_btn := Button.new()
	ed_btn.text = "EDITOR"
	ed_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ed_btn.custom_minimum_size = Vector2(0.0, 36.0)
	ed_btn.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(ed_btn)
	ed_btn.pressed.connect(func() -> void: scenario_editor_requested.emit())
	util_row.add_child(ed_btn)
	nav_btns["editor"] = ed_btn

	var set_btn := Button.new()
	set_btn.text = "SETTINGS"
	set_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_btn.custom_minimum_size = Vector2(0.0, 36.0)
	set_btn.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(set_btn)
	set_btn.pressed.connect(func() -> void: settings_requested.emit())
	util_row.add_child(set_btn)
	nav_btns["settings"] = set_btn

	var exit_btn := Button.new()
	exit_btn.text = "EXIT"
	exit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exit_btn.custom_minimum_size = Vector2(0.0, 36.0)
	exit_btn.add_theme_font_size_override("font_size", 11)
	exit_btn.add_theme_color_override("font_color", Color(0.98, 0.52, 0.56))
	CicThemeType.apply_bold(exit_btn)
	exit_btn.pressed.connect(func() -> void: exit_requested.emit())
	util_row.add_child(exit_btn)

	# Bottom spacer + rail footer
	var rail_spacer := Control.new()
	rail_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rail_v.add_child(rail_spacer)

	rail_v.add_child(HSeparator.new())
	var rail_foot := HBoxContainer.new()
	rail_v.add_child(rail_foot)
	_rail_stage_lbl = Label.new()
	_rail_stage_lbl.text = "STAGE: FLEET SHOWCASE"
	_rail_stage_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rail_stage_lbl.add_theme_font_size_override("font_size", 10)
	rail_foot.add_child(_rail_stage_lbl)

	_rail_keys_lbl = Label.new()
	_rail_keys_lbl.text = "[1-4] NATION · [ESC] HOME"
	_rail_keys_lbl.add_theme_font_size_override("font_size", 10)
	rail_foot.add_child(_rail_keys_lbl)

	# ==================== RIGHT LIVING HERO STAGE ====================
	var right_margin := MarginContainer.new()
	right_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_margin.add_theme_constant_override("margin_left", 28)
	right_margin.add_theme_constant_override("margin_right", 28)
	right_margin.add_theme_constant_override("margin_top", 22)
	right_margin.add_theme_constant_override("margin_bottom", 22)
	split.add_child(right_margin)

	var stage_stack := Control.new()
	stage_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_margin.add_child(stage_stack)

	_build_idle_stage(stage_stack)
	_build_campaign_stage(stage_stack)
	_build_skirmish_stage(stage_stack)


func _make_primary_nav_button(title_txt: String, sub_txt: String, code_txt: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0.0, 58.0)
	btn.text = ""
	btn.pressed.connect(cb)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(margin)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)

	var t_lbl := Label.new()
	t_lbl.text = title_txt
	t_lbl.add_theme_font_size_override("font_size", 14)
	t_lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	CicThemeType.apply_bold(t_lbl)
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(t_lbl)

	var s_lbl := Label.new()
	s_lbl.text = sub_txt
	s_lbl.add_theme_font_size_override("font_size", 11)
	s_lbl.add_theme_color_override("font_color", Color(0.62, 0.70, 0.80))
	s_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(s_lbl)

	var c_lbl := Label.new()
	c_lbl.text = code_txt
	c_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c_lbl.add_theme_font_size_override("font_size", 12)
	c_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	CicThemeType.apply_bold(c_lbl)
	c_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(c_lbl)
	return btn


func _make_portrait_frame(w: float, h: float) -> Dictionary:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(w, h)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.14, 1.0)
	sb.border_color = CicThemeType.token("border_accent")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	frame.add_theme_stylebox_override("panel", sb)

	var holder := Control.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(holder)

	var tex_rect := TextureRect.new()
	tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(tex_rect)

	var tag_bg := ColorRect.new()
	tag_bg.anchor_left = 0.0
	tag_bg.anchor_right = 1.0
	tag_bg.anchor_top = 1.0
	tag_bg.anchor_bottom = 1.0
	tag_bg.offset_top = -15.0
	tag_bg.color = Color(0.02, 0.04, 0.08, 0.84)
	tag_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(tag_bg)

	var tag := Label.new()
	tag.set_anchors_preset(Control.PRESET_FULL_RECT)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.text = "RMN"
	tag.add_theme_font_size_override("font_size", 9)
	tag.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
	CicThemeType.apply_bold(tag)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_bg.add_child(tag)

	return {"panel": frame, "rect": tex_rect, "tag": tag}


# ==================== STAGE 1: LIVING FLEET SHOWCASE (IDLE) ====================
func _build_idle_stage(parent: Control) -> void:
	idle_box = VBoxContainer.new()
	idle_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	idle_box.add_theme_constant_override("separation", 12)
	parent.add_child(idle_box)

	# Top Bar: Star Nation Pills + Auto-Cycle Toggle
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	idle_box.add_child(top_row)

	_idle_nation_btns.clear()
	for raw_fid in StrategicStateType.PLAYABLE_FACTIONS:
		var fid := str(raw_fid)
		var sc: Dictionary = SHOWCASE_DATA[fid]
		var nb := Button.new()
		nb.text = "%s · %s" % [str(sc["short"]), str(sc["label"])]
		nb.custom_minimum_size = Vector2(118.0, 30.0)
		nb.add_theme_font_size_override("font_size", 11)
		CicThemeType.apply_bold(nb)
		nb.pressed.connect(func() -> void:
			_set_auto_cycle(false)
			_select_faction(fid)
		)
		top_row.add_child(nb)
		_idle_nation_btns[fid] = nb

	var top_sp := Control.new()
	top_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(top_sp)

	_auto_cycle_btn = Button.new()
	_auto_cycle_btn.text = "AUTO-CYCLE: ON"
	_auto_cycle_btn.custom_minimum_size = Vector2(126.0, 30.0)
	_auto_cycle_btn.add_theme_font_size_override("font_size", 10)
	CicThemeType.apply_bold(_auto_cycle_btn)
	_auto_cycle_btn.pressed.connect(func() -> void:
		_set_auto_cycle(not _auto_cycle)
	)
	top_row.add_child(_auto_cycle_btn)

	# Middle Floating Ship Callout (generous breathing room so the ship art shines!)
	var mid_sp_top := Control.new()
	mid_sp_top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	idle_box.add_child(mid_sp_top)

	var callout_v := VBoxContainer.new()
	callout_v.add_theme_constant_override("separation", 6)
	idle_box.add_child(callout_v)

	_idle_hull_pill = PanelContainer.new()
	_idle_hull_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	callout_v.add_child(_idle_hull_pill)

	_idle_hdr_lbl = Label.new()
	_idle_hdr_lbl.text = "● MEDUSA-CLASS SD(P) · PODNOUGHT"
	_idle_hdr_lbl.add_theme_font_size_override("font_size", 10)
	CicThemeType.apply_bold(_idle_hdr_lbl)
	_idle_hull_pill.add_child(_idle_hdr_lbl)

	_idle_ship_name_lbl = Label.new()
	_idle_ship_name_lbl.text = "HMS MEDUSA"
	_idle_ship_name_lbl.add_theme_font_size_override("font_size", 36)
	_idle_ship_name_lbl.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
	CicThemeType.apply_bold(_idle_ship_name_lbl)
	callout_v.add_child(_idle_ship_name_lbl)

	_idle_tagline_lbl = Label.new()
	_idle_tagline_lbl.text = ""
	_idle_tagline_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_idle_tagline_lbl.custom_minimum_size = Vector2(420.0, 0.0)
	_idle_tagline_lbl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_idle_tagline_lbl.add_theme_font_size_override("font_size", 13)
	_idle_tagline_lbl.add_theme_color_override("font_color", Color(0.86, 0.91, 0.97, 0.92))
	callout_v.add_child(_idle_tagline_lbl)

	var mid_sp_bot := Control.new()
	mid_sp_bot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	idle_box.add_child(mid_sp_bot)

	# Bottom Flagship & Command Dossier Strip (Portrait + Quote + Telemetry + Quick Play)
	_idle_dossier_card = MilspecPanelType.new(false, true, 14.0, 12.0)
	_idle_dossier_card.bracket_length = 9.0
	idle_box.add_child(_idle_dossier_card)

	var dos_row := HBoxContainer.new()
	dos_row.add_theme_constant_override("separation", 16)
	_idle_dossier_card.add_child(dos_row)

	var p_frame := _make_portrait_frame(74.0, 92.0)
	_idle_portrait_rect = p_frame["rect"] as TextureRect
	_idle_portrait_tag = p_frame["tag"] as Label
	dos_row.add_child(p_frame["panel"] as Control)

	var bio_v := VBoxContainer.new()
	bio_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bio_v.alignment = BoxContainer.ALIGNMENT_CENTER
	bio_v.add_theme_constant_override("separation", 3)
	dos_row.add_child(bio_v)

	var bio_k_row := HBoxContainer.new()
	bio_k_row.add_theme_constant_override("separation", 8)
	bio_v.add_child(bio_k_row)

	_idle_nation_lbl = Label.new()
	_idle_nation_lbl.text = "STAR KINGDOM OF MANTICORE"
	_idle_nation_lbl.add_theme_font_size_override("font_size", 10)
	CicThemeType.apply_bold(_idle_nation_lbl)
	bio_k_row.add_child(_idle_nation_lbl)

	_idle_fleet_lbl = Label.new()
	_idle_fleet_lbl.text = "· HOME FLEET COMMAND"
	_idle_fleet_lbl.add_theme_font_size_override("font_size", 10)
	_idle_fleet_lbl.add_theme_color_override("font_color", Color(0.68, 0.76, 0.86))
	bio_k_row.add_child(_idle_fleet_lbl)

	_idle_officer_lbl = Label.new()
	_idle_officer_lbl.text = "RADM Helena Vance-Kerr"
	_idle_officer_lbl.add_theme_font_size_override("font_size", 17)
	_idle_officer_lbl.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0))
	CicThemeType.apply_bold(_idle_officer_lbl)
	bio_v.add_child(_idle_officer_lbl)

	_idle_quote_lbl = Label.new()
	_idle_quote_lbl.text = ""
	_idle_quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_idle_quote_lbl.add_theme_font_size_override("font_size", 11)
	_idle_quote_lbl.add_theme_color_override("font_color", Color(0.76, 0.83, 0.92))
	bio_v.add_child(_idle_quote_lbl)

	# Right-side telemetry + direct Play button
	var tel_col := VBoxContainer.new()
	tel_col.alignment = BoxContainer.ALIGNMENT_CENTER
	tel_col.add_theme_constant_override("separation", 4)
	dos_row.add_child(tel_col)

	var tel_grid := HBoxContainer.new()
	tel_grid.add_theme_constant_override("separation", 14)
	tel_col.add_child(tel_grid)

	var b_v := VBoxContainer.new()
	var b_k := Label.new()
	b_k.text = "BROADSIDES"
	b_k.add_theme_font_size_override("font_size", 9)
	b_k.add_theme_color_override("font_color", Color(0.58, 0.66, 0.76))
	b_v.add_child(b_k)
	_idle_broadsides_lbl = Label.new()
	_idle_broadsides_lbl.text = "Pod-Heavy · 140+"
	_idle_broadsides_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_idle_broadsides_lbl)
	b_v.add_child(_idle_broadsides_lbl)
	tel_grid.add_child(b_v)

	var d_v := VBoxContainer.new()
	var d_k := Label.new()
	d_k.text = "DOCTRINE"
	d_k.add_theme_font_size_override("font_size", 9)
	d_k.add_theme_color_override("font_color", Color(0.58, 0.66, 0.76))
	d_v.add_child(d_k)
	_idle_doctrine_lbl = Label.new()
	_idle_doctrine_lbl.text = "Precision Volley"
	_idle_doctrine_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_idle_doctrine_lbl)
	d_v.add_child(_idle_doctrine_lbl)
	tel_grid.add_child(d_v)

	_idle_play_btn = Button.new()
	_idle_play_btn.text = "PLAY MANTICORE →"
	_idle_play_btn.custom_minimum_size = Vector2(168.0, 38.0)
	_idle_play_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_idle_play_btn.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_idle_play_btn)
	_idle_play_btn.pressed.connect(func() -> void: open_stage("campaign"))
	dos_row.add_child(_idle_play_btn)


# ==================== STAGE 2: NEW 4X CAMPAIGN SETUP ====================
func _build_campaign_stage(parent: Control) -> void:
	campaign_card = MilspecPanelType.new(false, true, 16.0, 14.0)
	campaign_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	campaign_card.visible = false
	parent.add_child(campaign_card)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	campaign_card.add_child(vb)

	_campaign_hdr_strip = CicWidgetsType.make_header_strip(CicThemeType.token("accent_primary"), 10.0, 6.0)
	vb.add_child(_campaign_hdr_strip)
	var hdr := HBoxContainer.new()
	_campaign_hdr_strip.add_child(hdr)
	var hdr_t := VBoxContainer.new()
	hdr_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(hdr_t)
	_campaign_k_lbl = Label.new()
	_campaign_k_lbl.text = "ADMIRALTY COMMISSION · 1905 PD"
	_campaign_k_lbl.add_theme_font_size_override("font_size", 10)
	CicThemeType.apply_bold(_campaign_k_lbl)
	hdr_t.add_child(_campaign_k_lbl)
	_campaign_h_lbl = Label.new()
	_campaign_h_lbl.text = "NEW 4X CAMPAIGN — SELECT STAR NATION"
	_campaign_h_lbl.add_theme_font_size_override("font_size", 16)
	CicThemeType.apply_bold(_campaign_h_lbl)
	hdr_t.add_child(_campaign_h_lbl)
	var close_b := Button.new()
	close_b.text = "← Showcase"
	close_b.pressed.connect(func() -> void: open_stage("idle"))
	hdr.add_child(close_b)

	# 4 Playable Star Nations Selector Strip
	var f_row := HBoxContainer.new()
	f_row.add_theme_constant_override("separation", 8)
	vb.add_child(f_row)
	faction_btns.clear()
	for fid in StrategicStateType.PLAYABLE_FACTIONS:
		var cap_f := str(fid)
		var fd: Dictionary = StrategicStateType.FACTION_DEFS[cap_f]
		var fb := Button.new()
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.custom_minimum_size = Vector2(0.0, 38.0)
		fb.text = "%s · %s" % [str(fd["short"]), cap_f.capitalize()]
		fb.pressed.connect(func() -> void: _select_faction(cap_f))
		f_row.add_child(fb)
		faction_btns[cap_f] = fb

	# Two-column Dossier Body (Portrait + Crest + Bars | Strengths + Weaknesses + Stat Tiles)
	var body_hb := HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 14)
	vb.add_child(body_hb)

	_sub_dossier_card = MilspecPanelType.new(true, false, 12.0, 12.0)
	_sub_dossier_card.bracket_length = 6.0
	_sub_dossier_card.custom_minimum_size = Vector2(270.0, 0.0)
	body_hb.add_child(_sub_dossier_card)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	_sub_dossier_card.add_child(lv)

	var crest_row := HBoxContainer.new()
	crest_row.add_theme_constant_override("separation", 10)
	lv.add_child(crest_row)

	# Framed Flag Officer Portrait in Campaign Dossier
	var camp_p := _make_portrait_frame(62.0, 76.0)
	_camp_portrait_rect = camp_p["rect"] as TextureRect
	_camp_portrait_tag = camp_p["tag"] as Label
	crest_row.add_child(camp_p["panel"] as Control)

	var name_col := VBoxContainer.new()
	name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_col.alignment = BoxContainer.ALIGNMENT_CENTER
	name_col.add_theme_constant_override("separation", 4)
	crest_row.add_child(name_col)

	var crest_line := HBoxContainer.new()
	crest_line.add_theme_constant_override("separation", 6)
	name_col.add_child(crest_line)

	_crest_box = MilspecPanelType.new(false, true, 6.0, 2.0)
	_crest_box.bracket_length = 4.0
	crest_line.add_child(_crest_box)
	emp_crest_lbl = Label.new()
	emp_crest_lbl.text = "RMN"
	emp_crest_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(emp_crest_lbl)
	_crest_box.add_child(emp_crest_lbl)

	emp_prefix_lbl = Label.new()
	emp_prefix_lbl.add_theme_font_size_override("font_size", 10)
	crest_line.add_child(emp_prefix_lbl)

	emp_name_lbl = Label.new()
	emp_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	emp_name_lbl.add_theme_font_size_override("font_size", 14)
	CicThemeType.apply_bold(emp_name_lbl)
	name_col.add_child(emp_name_lbl)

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
	CicThemeType.apply_bold(_pros_hdr_lbl)
	rv.add_child(_pros_hdr_lbl)

	emp_pros_lbl = Label.new()
	emp_pros_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	emp_pros_lbl.add_theme_font_size_override("font_size", 12)
	rv.add_child(emp_pros_lbl)

	_cons_hdr_lbl = Label.new()
	_cons_hdr_lbl.text = "− VULNERABILITIES"
	_cons_hdr_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_cons_hdr_lbl)
	rv.add_child(_cons_hdr_lbl)

	emp_cons_lbl = Label.new()
	emp_cons_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	emp_cons_lbl.add_theme_font_size_override("font_size", 12)
	rv.add_child(emp_cons_lbl)

	var rv_spacer := Control.new()
	rv_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(rv_spacer)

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

	# Galaxy Generation & Frontier Setup
	var gal_bar := HBoxContainer.new()
	gal_bar.add_theme_constant_override("separation", 6)
	vb.add_child(gal_bar)
	_gal_lbl = Label.new()
	_gal_lbl.text = "GALAXY:"
	_gal_lbl.add_theme_font_size_override("font_size", 11)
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

	# Build 281 (Phase C6): Historical 4X Campaign Start Bookmarks row
	var bm_bar := HBoxContainer.new()
	bm_bar.add_theme_constant_override("separation", 5)
	vb.add_child(bm_bar)

	_bookmark_lbl = Label.new()
	_bookmark_lbl.text = "ERA:"
	_bookmark_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_bookmark_lbl)
	bm_bar.add_child(_bookmark_lbl)

	_bookmark_btns.clear()
	for raw_bid in CampaignBookmarksType.BOOKMARK_ORDER:
		var bid: String = str(raw_bid)
		var bdef: Dictionary = CampaignBookmarksType.bookmark_def(bid)
		var bb := Button.new()
		bb.text = str(bdef["short"])
		bb.custom_minimum_size = Vector2(116.0, 24.0)
		bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.add_theme_font_size_override("font_size", 10)
		bb.tooltip_text = "%s\n%s" % [str(bdef["title"]), str(bdef["desc"])]
		bb.pressed.connect(func() -> void: _set_campaign_bookmark(bid))
		bm_bar.add_child(bb)
		_bookmark_btns[bid] = bb

	var match_bar := HBoxContainer.new()
	match_bar.add_theme_constant_override("separation", 5)
	vb.add_child(match_bar)

	_scale_lbl = Label.new()
	_scale_lbl.text = "SCALE:"
	_scale_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_scale_lbl)
	match_bar.add_child(_scale_lbl)

	_scale_btns.clear()
	for sc_pair in [["quick", "Quick"], ["standard", "Standard"], ["grand", "Grand"]]:
		var sc_id: String = str((sc_pair as Array)[0])
		var sc_txt: String = str((sc_pair as Array)[1])
		var sb_btn := Button.new()
		sb_btn.text = sc_txt
		sb_btn.custom_minimum_size = Vector2(58.0, 24.0)
		sb_btn.add_theme_font_size_override("font_size", 10)
		sb_btn.pressed.connect(func() -> void: _set_campaign_scale(sc_id))
		match_bar.add_child(sb_btn)
		_scale_btns[sc_id] = sb_btn

	var mid_gap := Control.new()
	mid_gap.custom_minimum_size = Vector2(6.0, 0.0)
	match_bar.add_child(mid_gap)

	_diff_lbl = Label.new()
	_diff_lbl.text = "DIFFICULTY:"
	_diff_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_diff_lbl)
	match_bar.add_child(_diff_lbl)

	_diff_btns.clear()
	for df_pair in [["ensign", "Ensign"], ["commodore", "Commodore"], ["admiral", "Admiral"]]:
		var df_id: String = str((df_pair as Array)[0])
		var df_txt: String = str((df_pair as Array)[1])
		var db_btn := Button.new()
		db_btn.text = df_txt
		db_btn.custom_minimum_size = Vector2(68.0, 24.0)
		db_btn.add_theme_font_size_override("font_size", 10)
		db_btn.pressed.connect(func() -> void: _set_campaign_difficulty(df_id))
		match_bar.add_child(db_btn)
		_diff_btns[df_id] = db_btn

	var match_sp := Control.new()
	match_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match_bar.add_child(match_sp)

	_rand_wh_btn = Button.new()
	_rand_wh_btn.text = "Rand. Wormholes: OFF"
	_rand_wh_btn.custom_minimum_size = Vector2(138.0, 24.0)
	_rand_wh_btn.add_theme_font_size_override("font_size", 10)
	_rand_wh_btn.tooltip_text = "Randomize which star system hosts the primary Wormhole Junction and termini"
	_rand_wh_btn.pressed.connect(func() -> void:
		randomize_wormholes = not randomize_wormholes
		_refresh_galaxy_setup_ui()
	)
	match_bar.add_child(_rand_wh_btn)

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
	CicThemeType.apply_bold(_launch_campaign_btn)
	_launch_campaign_btn.pressed.connect(func() -> void: new_campaign_requested.emit(selected_faction, _build_galaxy_opts()))
	foot_hb.add_child(_launch_campaign_btn)
	_refresh_galaxy_setup_ui()


func _set_galaxy_mode(mode: String) -> void:
	galaxy_mode = "random" if mode == "random" else "canonical"
	_refresh_galaxy_setup_ui()


func _set_galaxy_systems(cnt: int) -> void:
	galaxy_target_systems = clampi(cnt, StrategicStateType.GALAXY_SYSTEMS_MIN, StrategicStateType.GALAXY_SYSTEMS_MAX)
	_refresh_galaxy_setup_ui()


func _set_campaign_bookmark(bid: String) -> void:
	campaign_bookmark = CampaignBookmarksType.sanitize_id(bid)
	_refresh_galaxy_setup_ui()


func _set_campaign_scale(sc_id: String) -> void:
	var clean: String = sc_id.to_lower()
	if StrategicStateType.CAMPAIGN_SCALE_ORDER.has(clean):
		campaign_scale = clean
	_refresh_galaxy_setup_ui()


func _set_campaign_difficulty(diff_id: String) -> void:
	var clean: String = diff_id.to_lower()
	if StrategicStateType.DIFFICULTY_ORDER.has(clean):
		campaign_difficulty = clean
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
		"campaign_scale": campaign_scale,
		"difficulty": campaign_difficulty,
		"randomize_wormholes": randomize_wormholes,
		"bookmark": campaign_bookmark,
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
	for bk in _bookmark_btns.keys():
		var bb_btn: Button = _bookmark_btns[bk] as Button
		bb_btn.modulate = Color(0.58, 0.94, 1.0) if str(bk) == campaign_bookmark else Color(0.74, 0.80, 0.88)
	for sk in _scale_btns.keys():
		var sb: Button = _scale_btns[sk] as Button
		sb.modulate = Color(0.55, 1.0, 0.78) if str(sk) == campaign_scale else Color(0.74, 0.80, 0.88)
	for dk in _diff_btns.keys():
		var db: Button = _diff_btns[dk] as Button
		db.modulate = Color(1.0, 0.88, 0.45) if str(dk) == campaign_difficulty else Color(0.74, 0.80, 0.88)
	if _rand_wh_btn != null:
		_rand_wh_btn.text = "Rand. Wormholes: ON" if randomize_wormholes else "Rand. Wormholes: OFF"
		_rand_wh_btn.modulate = Color(0.55, 1.0, 0.78) if randomize_wormholes else Color(0.74, 0.80, 0.88)
	if _foot_hint_lbl != null:
		var sd := _parse_seed_val()
		var sd_txt := ("Seed #%d" % sd) if sd > 0 else "Random Seed"
		var wh_txt: String = " · Rand. WH" if randomize_wormholes else ""
		var bm_short: String = str(CampaignBookmarksType.bookmark_def(campaign_bookmark).get("short", "1905 · 1st War"))
		var cfg_txt: String = "%s · %s · %s%s" % [bm_short, campaign_scale.capitalize(), campaign_difficulty.capitalize(), wh_txt]
		if is_rand:
			_foot_hint_lbl.text = "%d Stars (Randomized · %s) · %s" % [galaxy_target_systems, sd_txt, cfg_txt]
		else:
			_foot_hint_lbl.text = "30 Stars (Canonical · %s) · %s" % [sd_txt, cfg_txt]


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


# ==================== STAGE 3: QUICK TACTICAL BATTLE (Build 211) ====================
func _build_skirmish_stage(parent: Control) -> void:
	skirmish_card = MilspecPanelType.new(false, true, 16.0, 14.0)
	skirmish_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	skirmish_card.visible = false
	parent.add_child(skirmish_card)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	skirmish_card.add_child(vb)

	_skirmish_hdr_strip = CicWidgetsType.make_header_strip(CicThemeType.token("accent_secondary"), 10.0, 6.0)
	vb.add_child(_skirmish_hdr_strip)
	var hdr := HBoxContainer.new()
	_skirmish_hdr_strip.add_child(hdr)
	var hdr_t := VBoxContainer.new()
	hdr_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(hdr_t)
	_skirmish_k_lbl = Label.new()
	_skirmish_k_lbl.text = "SITS 2.0 TACTICAL SIMULATOR"
	_skirmish_k_lbl.add_theme_font_size_override("font_size", 12)
	CicThemeType.apply_bold(_skirmish_k_lbl)
	hdr_t.add_child(_skirmish_k_lbl)
	_skirmish_h_lbl = Label.new()
	_skirmish_h_lbl.text = "QUICK TACTICAL BATTLE & SCENARIOS"
	_skirmish_h_lbl.add_theme_font_size_override("font_size", 20)
	CicThemeType.apply_bold(_skirmish_h_lbl)
	hdr_t.add_child(_skirmish_h_lbl)
	var close_b := Button.new()
	close_b.text = "← Showcase"
	close_b.custom_minimum_size = Vector2(126.0, 36.0)
	close_b.add_theme_font_size_override("font_size", 13)
	close_b.pressed.connect(func() -> void: open_stage("idle"))
	hdr.add_child(close_b)

	# Two-column body: Left = Custom Quick Battle + All Scenarios (paged) | Right = Scenario Dossier
	var body_hb := HBoxContainer.new()
	body_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 12)
	vb.add_child(body_hb)

	# ---------- LEFT COLUMN: SCENARIO SELECTOR ----------
	_skirmish_list_card = MilspecPanelType.new(true, false, 10.0, 10.0)
	_skirmish_list_card.bracket_length = 6.0
	_skirmish_list_card.custom_minimum_size = Vector2(280.0, 0.0)
	_skirmish_list_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skirmish_list_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_skirmish_list_card.size_flags_stretch_ratio = 0.40
	body_hb.add_child(_skirmish_list_card)

	var list_v := VBoxContainer.new()
	list_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_v.add_theme_constant_override("separation", 7)
	_skirmish_list_card.add_child(list_v)

	# Pinned Custom Quick Battle option (always visible regardless of scenario page)
	_skirmish_custom_btn = Button.new()
	_skirmish_custom_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_skirmish_custom_btn.custom_minimum_size = Vector2(0.0, 56.0)
	_skirmish_custom_btn.text = "★  CUSTOM QUICK BATTLE\n     Choose ships on both sides & deploy"
	_skirmish_custom_btn.add_theme_font_size_override("font_size", 14)
	CicThemeType.apply_bold(_skirmish_custom_btn)
	_skirmish_custom_btn.pressed.connect(func() -> void: _select_skirmish(-1))
	list_v.add_child(_skirmish_custom_btn)

	list_v.add_child(HSeparator.new())

	# Build 330/341: Separate Scenarios vs Tutorials vs Watch & Learn category switcher
	var cat_row := HBoxContainer.new()
	cat_row.add_theme_constant_override("separation", 5)
	list_v.add_child(cat_row)

	_skirmish_cat_scenarios_btn = Button.new()
	_skirmish_cat_scenarios_btn.text = "SCENARIOS"
	_skirmish_cat_scenarios_btn.clip_text = true
	_skirmish_cat_scenarios_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skirmish_cat_scenarios_btn.custom_minimum_size = Vector2(0.0, 30.0)
	_skirmish_cat_scenarios_btn.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_skirmish_cat_scenarios_btn)
	_skirmish_cat_scenarios_btn.pressed.connect(func() -> void: _set_skirmish_category("scenarios"))
	cat_row.add_child(_skirmish_cat_scenarios_btn)

	_skirmish_cat_tutorials_btn = Button.new()
	_skirmish_cat_tutorials_btn.text = "TUTORIALS"
	_skirmish_cat_tutorials_btn.clip_text = true
	_skirmish_cat_tutorials_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skirmish_cat_tutorials_btn.custom_minimum_size = Vector2(0.0, 30.0)
	_skirmish_cat_tutorials_btn.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_skirmish_cat_tutorials_btn)
	_skirmish_cat_tutorials_btn.pressed.connect(func() -> void: _set_skirmish_category("tutorials"))
	cat_row.add_child(_skirmish_cat_tutorials_btn)

	_skirmish_cat_showcase_btn = Button.new()
	_skirmish_cat_showcase_btn.text = "WATCH & LEARN"
	_skirmish_cat_showcase_btn.clip_text = true
	_skirmish_cat_showcase_btn.tooltip_text = "Automated Watch & Learn System Lessons and Famous Book Battles"
	_skirmish_cat_showcase_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skirmish_cat_showcase_btn.custom_minimum_size = Vector2(0.0, 30.0)
	_skirmish_cat_showcase_btn.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_skirmish_cat_showcase_btn)
	_skirmish_cat_showcase_btn.pressed.connect(func() -> void: _set_skirmish_category("showcase"))
	cat_row.add_child(_skirmish_cat_showcase_btn)

	var list_hdr := HBoxContainer.new()
	list_hdr.add_theme_constant_override("separation", 6)
	list_v.add_child(list_hdr)

	_skirmish_list_hdr_lbl = Label.new()
	_skirmish_list_hdr_lbl.text = "SCENARIOS"
	_skirmish_list_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skirmish_list_hdr_lbl.add_theme_font_size_override("font_size", 13)
	CicThemeType.apply_bold(_skirmish_list_hdr_lbl)
	list_hdr.add_child(_skirmish_list_hdr_lbl)

	_skirmish_paged_list = CicPagedListType.new(13, 1, 5)
	_skirmish_paged_list.set_pager_font_size(13)
	_skirmish_paged_list.attach_pager_to(list_hdr)
	list_v.add_child(_skirmish_paged_list)

	# ---------- RIGHT COLUMN: SCENARIO / BATTLE DOSSIER ----------
	_skirmish_brief_card = MilspecPanelType.new(true, true, 14.0, 12.0)
	_skirmish_brief_card.bracket_length = 7.0
	_skirmish_brief_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skirmish_brief_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_skirmish_brief_card.size_flags_stretch_ratio = 0.60
	body_hb.add_child(_skirmish_brief_card)

	var dos_v := VBoxContainer.new()
	dos_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dos_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dos_v.add_theme_constant_override("separation", 12)
	_skirmish_brief_card.add_child(dos_v)

	# Top Dossier Header: Flag Officer Portrait + Meta Badges + Title + Objective
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 14)
	dos_v.add_child(top_row)

	var sp_frame := _make_portrait_frame(82.0, 100.0)
	_skirmish_portrait_rect = sp_frame["rect"] as TextureRect
	_skirmish_portrait_tag = sp_frame["tag"] as Label
	top_row.add_child(sp_frame["panel"] as Control)

	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.alignment = BoxContainer.ALIGNMENT_CENTER
	title_v.add_theme_constant_override("separation", 4)
	top_row.add_child(title_v)

	_skirmish_brief_meta = Label.new()
	_skirmish_brief_meta.add_theme_font_size_override("font_size", 12)
	CicThemeType.apply_bold(_skirmish_brief_meta)
	title_v.add_child(_skirmish_brief_meta)

	_skirmish_brief_title = Label.new()
	_skirmish_brief_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skirmish_brief_title.add_theme_font_size_override("font_size", 24)
	_skirmish_brief_title.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0))
	CicThemeType.apply_bold(_skirmish_brief_title)
	title_v.add_child(_skirmish_brief_title)

	_skirmish_obj_lbl = Label.new()
	_skirmish_obj_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skirmish_obj_lbl.add_theme_font_size_override("font_size", 14)
	CicThemeType.apply_bold(_skirmish_obj_lbl)
	title_v.add_child(_skirmish_obj_lbl)

	dos_v.add_child(HSeparator.new())

	# Situation Briefing (Description)
	var desc_v := VBoxContainer.new()
	desc_v.add_theme_constant_override("separation", 4)
	dos_v.add_child(desc_v)

	_skirmish_desc_hdr = Label.new()
	_skirmish_desc_hdr.text = "SITUATION BRIEFING"
	_skirmish_desc_hdr.add_theme_font_size_override("font_size", 12)
	CicThemeType.apply_bold(_skirmish_desc_hdr)
	desc_v.add_child(_skirmish_desc_hdr)

	_skirmish_brief_desc = Label.new()
	_skirmish_brief_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skirmish_brief_desc.add_theme_font_size_override("font_size", 16)
	_skirmish_brief_desc.add_theme_color_override("font_color", Color(0.84, 0.90, 0.96))
	desc_v.add_child(_skirmish_brief_desc)

	# Deployed Forces (Friendly vs Hostile side-by-side)
	var forces_row := HBoxContainer.new()
	forces_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	forces_row.add_theme_constant_override("separation", 10)
	dos_v.add_child(forces_row)

	_skirmish_friendly_card = MilspecPanelType.new(true, false, 12.0, 10.0)
	_skirmish_friendly_card.bracket_length = 4.0
	_skirmish_friendly_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	forces_row.add_child(_skirmish_friendly_card)
	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 5)
	_skirmish_friendly_card.add_child(fv)
	_skirmish_friendly_hdr = Label.new()
	_skirmish_friendly_hdr.text = "FRIENDLY TASK FORCE"
	_skirmish_friendly_hdr.add_theme_font_size_override("font_size", 12)
	CicThemeType.apply_bold(_skirmish_friendly_hdr)
	fv.add_child(_skirmish_friendly_hdr)
	_skirmish_friendly_lbl = Label.new()
	_skirmish_friendly_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skirmish_friendly_lbl.add_theme_font_size_override("font_size", 14)
	_skirmish_friendly_lbl.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	fv.add_child(_skirmish_friendly_lbl)

	_skirmish_hostile_card = MilspecPanelType.new(true, false, 12.0, 10.0)
	_skirmish_hostile_card.bracket_length = 4.0
	_skirmish_hostile_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	forces_row.add_child(_skirmish_hostile_card)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 5)
	_skirmish_hostile_card.add_child(hv)
	_skirmish_hostile_hdr = Label.new()
	_skirmish_hostile_hdr.text = "HOSTILE CONTACTS"
	_skirmish_hostile_hdr.add_theme_font_size_override("font_size", 12)
	CicThemeType.apply_bold(_skirmish_hostile_hdr)
	hv.add_child(_skirmish_hostile_hdr)
	_skirmish_hostile_lbl = Label.new()
	_skirmish_hostile_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skirmish_hostile_lbl.add_theme_font_size_override("font_size", 14)
	_skirmish_hostile_lbl.add_theme_color_override("font_color", Color(0.95, 0.86, 0.86))
	hv.add_child(_skirmish_hostile_lbl)

	# Battlespace & Map Features
	_skirmish_map_card = MilspecPanelType.new(true, false, 12.0, 10.0)
	_skirmish_map_card.bracket_length = 4.0
	_skirmish_map_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dos_v.add_child(_skirmish_map_card)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 5)
	_skirmish_map_card.add_child(mv)
	_skirmish_map_hdr = Label.new()
	_skirmish_map_hdr.text = "BATTLESPACE & MAP FEATURES"
	_skirmish_map_hdr.add_theme_font_size_override("font_size", 12)
	CicThemeType.apply_bold(_skirmish_map_hdr)
	mv.add_child(_skirmish_map_hdr)
	_skirmish_map_lbl = Label.new()
	_skirmish_map_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skirmish_map_lbl.add_theme_font_size_override("font_size", 14)
	_skirmish_map_lbl.add_theme_color_override("font_color", Color(0.80, 0.88, 0.96))
	mv.add_child(_skirmish_map_lbl)

	var dos_sp := Control.new()
	dos_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dos_v.add_child(dos_sp)

	# Action Footer: Customize Ships + Deploy Scenario / Choose Ships & Deploy
	var act_row := HBoxContainer.new()
	act_row.alignment = BoxContainer.ALIGNMENT_END
	act_row.add_theme_constant_override("separation", 10)
	dos_v.add_child(act_row)

	_skirmish_customize_btn = Button.new()
	_skirmish_customize_btn.text = "Customize Ships…"
	_skirmish_customize_btn.custom_minimum_size = Vector2(185.0, 44.0)
	_skirmish_customize_btn.add_theme_font_size_override("font_size", 14)
	CicThemeType.apply_bold(_skirmish_customize_btn)
	_skirmish_customize_btn.pressed.connect(_on_skirmish_customize_pressed)
	act_row.add_child(_skirmish_customize_btn)

	_deploy_skirmish_btn = Button.new()
	_deploy_skirmish_btn.text = "Deploy Scenario →"
	_deploy_skirmish_btn.custom_minimum_size = Vector2(235.0, 44.0)
	_deploy_skirmish_btn.add_theme_font_size_override("font_size", 15)
	CicThemeType.apply_bold(_deploy_skirmish_btn)
	_deploy_skirmish_btn.pressed.connect(_on_skirmish_deploy_pressed)
	act_row.add_child(_deploy_skirmish_btn)

	_reload_skirmish_scenarios()


func _set_skirmish_category(cat: String) -> void:
	if cat == "tutorials":
		_skirmish_category = "tutorials"
	elif cat == "showcase":
		_skirmish_category = "showcase"
	else:
		_skirmish_category = "scenarios"
	_rebuild_skirmish_list()
	if not _skirmish_visible_indices.is_empty():
		if not _skirmish_visible_indices.has(_selected_skirmish_idx):
			_select_skirmish(_skirmish_visible_indices[0])
		else:
			_select_skirmish(_selected_skirmish_idx)


func _reload_skirmish_scenarios() -> void:
	_skirmish_scenarios = ScenarioDataType.load_all_scenarios()
	_rebuild_skirmish_list()


func _rebuild_skirmish_list() -> void:
	var scen_count: int = 0
	var tut_count: int = 0
	var show_count: int = 0
	for sc_c_raw in _skirmish_scenarios:
		var sc_c: Dictionary = sc_c_raw as Dictionary
		if ScenarioDataType.is_showcase_scenario(sc_c):
			show_count += 1
		elif ScenarioDataType.is_tutorial_scenario(sc_c):
			tut_count += 1
		else:
			scen_count += 1
	var is_scen_cat: bool = (_skirmish_category == "scenarios")
	var is_tut_cat: bool = (_skirmish_category == "tutorials")
	var is_show_cat: bool = (_skirmish_category == "showcase")
	var prim: Color = CicThemeType.token("accent_primary")
	var sec: Color = CicThemeType.token("accent_secondary")
	var show_col: Color = Color("#ffd878")
	var muted: Color = CicThemeType.token("text_muted")
	if _skirmish_cat_scenarios_btn != null:
		_skirmish_cat_scenarios_btn.text = "SCENARIOS (%d)" % scen_count
		_skirmish_cat_scenarios_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", is_scen_cat))
		_skirmish_cat_scenarios_btn.add_theme_color_override("font_color", prim if is_scen_cat else muted)
	if _skirmish_cat_tutorials_btn != null:
		_skirmish_cat_tutorials_btn.text = "TUTORIALS (%d)" % tut_count
		_skirmish_cat_tutorials_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", is_tut_cat))
		_skirmish_cat_tutorials_btn.add_theme_color_override("font_color", sec if is_tut_cat else muted)
	if _skirmish_cat_showcase_btn != null:
		_skirmish_cat_showcase_btn.text = "WATCH (%d)" % show_count
		_skirmish_cat_showcase_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", is_show_cat))
		_skirmish_cat_showcase_btn.add_theme_color_override("font_color", show_col if is_show_cat else muted)
	if _skirmish_list_hdr_lbl != null:
		if is_show_cat:
			_skirmish_list_hdr_lbl.text = "WATCH & LEARN SHOWCASES (%d)" % show_count
		elif is_tut_cat:
			_skirmish_list_hdr_lbl.text = "TUTORIALS (%d)" % tut_count
		else:
			_skirmish_list_hdr_lbl.text = "SCENARIOS (%d)" % scen_count
	_skirmish_row_btns.clear()
	_skirmish_visible_indices.clear()
	if _skirmish_paged_list == null or _skirmish_paged_list.content_box == null:
		return
	CicWidgetsType.clear_children(_skirmish_paged_list.content_box)
	var shown_n: int = 0
	var drill_n: int = 0
	for i in range(_skirmish_scenarios.size()):
		var sc: Dictionary = _skirmish_scenarios[i]
		var is_show: bool = ScenarioDataType.is_showcase_scenario(sc)
		var is_tut: bool = ScenarioDataType.is_tutorial_scenario(sc)
		if is_show_cat:
			if not is_show:
				continue
		elif is_tut_cat:
			if not is_tut:
				continue
		else:
			if is_tut or is_show:
				continue
		shown_n += 1
		var is_builtin: bool = bool(sc.get("builtin", true))
		var f_arr: Array = sc.get("friendly_fleet", [])
		var h_arr: Array = sc.get("hostile_fleet", [])
		var prefix_tag: String = "%02d" % shown_n if is_builtin else "★"
		if is_show:
			prefix_tag = "BK" if str(sc.get("showcase_kind", "")) == "book" else "LS"
		elif is_tut:
			if str(sc.get("id", "")).begins_with("drill_"):
				drill_n += 1
				prefix_tag = "D%d" % drill_n
			else:
				prefix_tag = "TR"
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.custom_minimum_size = Vector2(0.0, 44.0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 14)
		var s_name: String = str(sc.get("name", "Scenario"))
		if is_show:
			var beats_n: int = (sc.get("showcase_beats", []) as Array).size()
			btn.text = "%s · %s\n      %d beats · %d vs %d ships" % [prefix_tag, s_name, beats_n, f_arr.size(), h_arr.size()]
		else:
			btn.text = "%s · %s\n      %d vs %d ships" % [prefix_tag, s_name, f_arr.size(), h_arr.size()]
		btn.tooltip_text = s_name
		var cap_i: int = i
		btn.pressed.connect(func() -> void: _select_skirmish(cap_i))
		_skirmish_paged_list.content_box.add_child(btn)
		_skirmish_row_btns.append(btn)
		_skirmish_visible_indices.append(i)
	_sync_skirmish_page_density()
	_skirmish_paged_list.sync_pages(true)


func _sync_skirmish_page_density() -> void:
	if _skirmish_paged_list == null:
		return
	var vh: float = get_viewport_rect().size.y if is_inside_tree() else size.y
	if vh <= 0.0:
		vh = size.y
	var want_per: int = 8 if (vh > 0.0 and vh <= 780.0) else (10 if (vh > 0.0 and vh <= 920.0) else 14)
	if _skirmish_paged_list.items_per_page != want_per:
		_skirmish_paged_list.items_per_page = want_per
		_skirmish_paged_list.sync_pages(false)


func _format_ship_key(raw_key: String) -> String:
	var k := raw_key.strip_edges().to_lower()
	if SHIP_CLASS_LABELS.has(k):
		return str(SHIP_CLASS_LABELS[k])
	return k.replace("_", " ").capitalize()


func _format_fleet_summary(fleet_arr: Array, is_hostile_side: bool, sc: Dictionary) -> String:
	if fleet_arr.is_empty():
		return "No ships deployed"
	var counts: Dictionary = {}
	var order: Array = []
	for raw_s in fleet_arr:
		var k := str(raw_s)
		if not counts.has(k):
			counts[k] = 0
			order.append(k)
		counts[k] = int(counts[k]) + 1
	var parts: PackedStringArray = PackedStringArray()
	for k_item in order:
		var k_str := str(k_item)
		parts.append("%d× %s" % [int(counts[k_str]), _format_ship_key(k_str)])
	var out := "%d ship%s: %s" % [fleet_arr.size(), "" if fleet_arr.size() == 1 else "s", ", ".join(parts)]
	if is_hostile_side and bool(sc.get("hidden_enemies", false)):
		out += "\n• Sensors: Hidden at battle start"
	if is_hostile_side:
		var reinf_arr: Array = sc.get("reinforcements", [])
		var h_waves := 0
		for w_item in reinf_arr:
			var wd: Dictionary = w_item
			if str(wd.get("side", "hostile")) == "hostile":
				h_waves += 1
		if h_waves > 0:
			out += "\n• +%d hostile reinforcement wave%s" % [h_waves, "" if h_waves == 1 else "s"]
	else:
		var reinf_f: Array = sc.get("reinforcements", [])
		var f_waves := 0
		for wf_item in reinf_f:
			var wfd: Dictionary = wf_item
			if str(wfd.get("side", "hostile")) == "friendly":
				f_waves += 1
		if f_waves > 0:
			out += "\n• +%d friendly reinforcement wave%s" % [f_waves, "" if f_waves == 1 else "s"]
	return out


func _format_map_summary(sc: Dictionary) -> String:
	var items: PackedStringArray = PackedStringArray()
	var terrain_arr: Array = sc.get("terrain", [])
	var stations: PackedStringArray = PackedStringArray()
	var jumps: PackedStringArray = PackedStringArray()
	var nebulae: PackedStringArray = PackedStringArray()
	var asteroids: PackedStringArray = PackedStringArray()
	var mines_n := 0
	for t_item in terrain_arr:
		var td: Dictionary = t_item
		var kind := str(td.get("kind", ""))
		var tname := str(td.get("name", kind.capitalize()))
		var dens := str(td.get("density", ""))
		var d_tag := (" (%s)" % dens) if (dens != "" and dens != "standard") else ""
		match kind:
			"station": stations.append(tname)
			"jump_point": jumps.append(tname)
			"nebula": nebulae.append(tname + d_tag)
			"asteroid": asteroids.append(tname + d_tag)
			"minefield": mines_n += 1
	if not stations.is_empty():
		items.append("Stations: %s" % ", ".join(stations))
	if not jumps.is_empty():
		items.append("Jump Points: %s" % ", ".join(jumps))
	if not nebulae.is_empty():
		items.append("Nebulae: %s" % ", ".join(nebulae))
	if not asteroids.is_empty():
		items.append("Asteroids: %s" % ", ".join(asteroids))
	if mines_n > 0:
		items.append("Pre-laid Minefields: %d" % mines_n)

	var sats_arr: Array = sc.get("starting_satellites", [])
	if not sats_arr.is_empty():
		var f_sats := 0
		var h_sats := 0
		var gp_sats := 0
		for sat_item in sats_arr:
			var sd: Dictionary = sat_item
			if str(sd.get("side", "friendly")) == "friendly":
				f_sats += 1
			else:
				h_sats += 1
			if bool(sd.get("gravitic_pulse", false)):
				gp_sats += 1
		var sat_parts: PackedStringArray = PackedStringArray()
		if f_sats > 0:
			sat_parts.append("%d friendly%s" % [f_sats, " [GP]" if gp_sats > 0 else ""])
		if h_sats > 0:
			sat_parts.append("%d hostile" % h_sats)
		items.append("Orbital Sensor Buoys: %s" % ", ".join(sat_parts))

	var traders_arr: Array = sc.get("traders", [])
	if not traders_arr.is_empty():
		var vips := 0
		var susp := 0
		var neut := 0
		for tr_item in traders_arr:
			var trd: Dictionary = tr_item
			var role := str(trd.get("role", "neutral"))
			if role == "vip":
				vips += 1
			elif role == "suspicious":
				susp += 1
			else:
				neut += 1
		var tr_parts: PackedStringArray = PackedStringArray()
		if vips > 0:
			tr_parts.append("%d VIP" % vips)
		if susp > 0:
			tr_parts.append("%d suspicious" % susp)
		if neut > 0:
			tr_parts.append("%d neutral" % neut)
		items.append("Merchant Traffic: %s" % ", ".join(tr_parts))

	var crip_arr: Array = sc.get("crippled_ships", [])
	if not crip_arr.is_empty():
		var total_crew := 0
		for cr_item in crip_arr:
			var crd: Dictionary = cr_item
			total_crew += int(crd.get("crew_count", 0))
		var crew_s := (" (%d crew)" % total_crew) if total_crew > 0 else ""
		items.append("Crippled Vessels: %d%s" % [crip_arr.size(), crew_s])

	var zones_arr: Array = sc.get("zones", [])
	if zones_arr.size() > 2:
		items.append("Multi-Zone Deployment (%d zones)" % zones_arr.size())

	if bool(sc.get("gravitic_pulse", false)):
		items.append("FTL Gravitic Pulse Net Active (zero light-lag)")

	var ov_d: Dictionary = sc.get("ship_overrides", {})
	var has_stealth_start := false
	for side_k in ["friendly", "hostile"]:
		var ov_list: Array = ov_d.get(side_k, [])
		for o_item in ov_list:
			var od: Dictionary = o_item
			if str(od.get("start_mode", "normal")) in ["silent", "dark"]:
				has_stealth_start = true
	if has_stealth_start:
		items.append("Special Readiness: Silent / Dark Start")

	if items.is_empty():
		return "Open deep space — clear firing lanes and unobstructed sensor geometry."
	return "• " + "\n• ".join(items)


func _scenario_visual_hint(sc: Dictionary) -> Dictionary:
	var sid := str(sc.get("id", "")).to_lower()
	if sid.contains("canon_hancock"):
		return {"faction": "manticore", "tier": "podnought"}
	if sid.contains("canon_first_basilisk") or sid.contains("canon_first_yeltsin"):
		return {"faction": "manticore", "tier": "cruiser"}
	if sid.contains("podnought") or sid.contains("titanic") or sid.contains("minotaur"):
		return {"faction": "manticore", "tier": "podnought"}
	if sid.contains("wayfarer") or sid.contains("silesia") or sid.contains("double_blind"):
		return {"faction": "silesia", "tier": "cruiser"}
	if sid.contains("iron_duke") or sid.contains("admirals_trap") or sid.contains("wormhole"):
		return {"faction": "haven", "tier": "waller"}
	if sid.contains("gravitic") or sid.contains("broken_spear"):
		return {"faction": "manticore", "tier": "cruiser"}
	return {"faction": "manticore", "tier": "cruiser"}


func _select_skirmish(idx: int) -> void:
	if _skirmish_scenarios.is_empty():
		_selected_skirmish_idx = -1
	else:
		_selected_skirmish_idx = clampi(idx, -1, _skirmish_scenarios.size() - 1)

	var prim: Color = CicThemeType.token("accent_primary")
	var sec: Color = CicThemeType.token("accent_secondary")
	var main_c: Color = CicThemeType.token("text_main")
	var muted: Color = CicThemeType.token("text_muted")

	if _skirmish_custom_btn != null:
		var is_cust := (_selected_skirmish_idx == -1)
		_skirmish_custom_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", is_cust))
		_skirmish_custom_btn.add_theme_color_override("font_color", sec if is_cust else main_c)

	for i in range(_skirmish_row_btns.size()):
		var rb: Button = _skirmish_row_btns[i]
		var real_idx: int = _skirmish_visible_indices[i] if i < _skirmish_visible_indices.size() else i
		var is_sel := (real_idx == _selected_skirmish_idx)
		rb.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", is_sel))
		rb.add_theme_color_override("font_color", prim if is_sel else muted)

	if _selected_skirmish_idx == -1:
		var fid := selected_faction if SHOWCASE_DATA.has(selected_faction) else "manticore"
		if active_stage == "skirmish":
			_set_backdrop(fid, "podnought")
		if _skirmish_portrait_rect != null:
			_skirmish_portrait_rect.texture = PortraitLibraryType.load_portrait_texture("%s/flag_01" % fid, fid, false)
		if _skirmish_portrait_tag != null:
			_skirmish_portrait_tag.text = str(SHOWCASE_DATA.get(fid, SHOWCASE_DATA["manticore"])["short"])
		if _skirmish_brief_meta != null:
			_skirmish_brief_meta.text = "FREE SKIRMISH · CUSTOM OOB & RANGE"
		if _skirmish_brief_title != null:
			_skirmish_brief_title.text = "Custom Quick Battle"
		if _skirmish_obj_lbl != null:
			_skirmish_obj_lbl.text = "OBJECTIVE: Defeat Enemy Fleet (Custom Engagement)"
		if _skirmish_brief_desc != null:
			_skirmish_brief_desc.text = "Build a straight-up SITS 2.0 tactical engagement from scratch. Pick any combination of warships for both sides (from single-ship duels up to 48v48 Walls of Battle), choose starting range, formation, stakes, and optional Gravitic Pulse tech."
		if _skirmish_friendly_lbl != null:
			_skirmish_friendly_lbl.text = "Player's choice — pick any ship classes, squadrons, or podnoughts in the deployment screen."
		if _skirmish_hostile_lbl != null:
			_skirmish_hostile_lbl.text = "Player's choice — configure the opposing fleet's classes, numbers, and starting range."
		if _skirmish_map_lbl != null:
			_skirmish_map_lbl.text = "• Open deep space (adjustable starting range & formation)\n• Full SITS 2.0 manual deployment & fleet placement"
		if _skirmish_customize_btn != null:
			_skirmish_customize_btn.visible = false
		if _deploy_skirmish_btn != null:
			_deploy_skirmish_btn.text = "Choose Ships & Deploy →"
		return

	var sc: Dictionary = _skirmish_scenarios[_selected_skirmish_idx]
	var hint := _scenario_visual_hint(sc)
	var fid := str(hint["faction"])
	var tier := str(hint["tier"])
	if active_stage == "skirmish":
		_set_backdrop(fid, tier)
	if _skirmish_portrait_rect != null:
		_skirmish_portrait_rect.texture = PortraitLibraryType.load_portrait_texture("%s/flag_01" % fid, fid, false)
	if _skirmish_portrait_tag != null:
		_skirmish_portrait_tag.text = str(SHOWCASE_DATA.get(fid, SHOWCASE_DATA["manticore"])["short"])

	var is_show_sc: bool = ScenarioDataType.is_showcase_scenario(sc)
	var tags: PackedStringArray = PackedStringArray()
	if is_show_sc:
		tags.append("WATCH & LEARN · BOOK BATTLE SPECTACLE" if str(sc.get("showcase_kind", "")) == "book" else "WATCH & LEARN · SYSTEM LESSON")
		tags.append("AUTOMATED · TAKE COMMAND ANYTIME")
	elif ScenarioDataType.is_tutorial_scenario(sc):
		tags.append("TUTORIAL · GUIDED DRILL" if not (sc.get("guided_steps", []) as Array).is_empty() else "TUTORIAL · TACTICAL PROVING GROUND")
	elif bool(sc.get("canon", false)):
		tags.append("CANON BATTLE · HONORVERSE")
	else:
		tags.append("SET-PIECE SCENARIO" if bool(sc.get("builtin", true)) else "CUSTOM SCENARIO")
	if str(sc.get("stakes", "ordinary")) == "must_hold":
		tags.append("MUST HOLD")
	if bool(sc.get("gravitic_pulse", false)):
		tags.append("GRAVITIC PULSE")
	if bool(sc.get("hidden_enemies", false)):
		tags.append("HIDDEN ENEMIES")
	if _skirmish_brief_meta != null:
		_skirmish_brief_meta.text = " · ".join(tags)
	if _skirmish_brief_title != null:
		_skirmish_brief_title.text = str(sc.get("name", "Scenario"))

	var prim_obj: Dictionary = sc.get("primary_objective", {})
	var obj_txt := str(prim_obj.get("label", ScenarioDataType.objective_label(str(prim_obj.get("kind", "defeat_enemies")))))
	var opt_arr: Array = sc.get("optional_objectives", [])
	if not opt_arr.is_empty():
		obj_txt += "  (+%d optional)" % opt_arr.size()
	if _skirmish_obj_lbl != null:
		_skirmish_obj_lbl.text = "OBJECTIVE: %s" % obj_txt
	if _skirmish_brief_desc != null:
		_skirmish_brief_desc.text = str(sc.get("description", ""))
	if _skirmish_friendly_lbl != null:
		_skirmish_friendly_lbl.text = _format_fleet_summary(sc.get("friendly_fleet", []), false, sc)
	if _skirmish_hostile_lbl != null:
		_skirmish_hostile_lbl.text = _format_fleet_summary(sc.get("hostile_fleet", []), true, sc)
	if _skirmish_map_lbl != null:
		_skirmish_map_lbl.text = _format_map_summary(sc)
	if _skirmish_customize_btn != null:
		_skirmish_customize_btn.visible = not is_show_sc
	if _deploy_skirmish_btn != null:
		_deploy_skirmish_btn.text = "▶ Watch Showcase" if is_show_sc else "Deploy Scenario →"


func _on_skirmish_deploy_pressed() -> void:
	if _selected_skirmish_idx < 0 or _selected_skirmish_idx >= _skirmish_scenarios.size():
		quick_tactical_requested.emit()
	else:
		var sc: Dictionary = _skirmish_scenarios[_selected_skirmish_idx]
		scenario_launch_requested.emit(sc.duplicate(true))


func _on_skirmish_customize_pressed() -> void:
	if _selected_skirmish_idx < 0 or _selected_skirmish_idx >= _skirmish_scenarios.size():
		quick_tactical_requested.emit()
	else:
		var sc: Dictionary = _skirmish_scenarios[_selected_skirmish_idx]
		scenario_customize_requested.emit(sc.duplicate(true))


func _on_palette_btn_pressed(pal_id: String) -> void:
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
		if clean_s == "skirmish":
			_sync_skirmish_page_density()
	if idle_box != null:
		idle_box.visible = (clean_s == "idle")
	if _rail_stage_lbl != null:
		match clean_s:
			"campaign": _rail_stage_lbl.text = "STAGE: NEW 4X CAMPAIGN"
			"skirmish": _rail_stage_lbl.text = "STAGE: QUICK TACTICAL"
			_: _rail_stage_lbl.text = "STAGE: FLEET SHOWCASE"
	if clean_s == "skirmish":
		_reload_skirmish_scenarios()
		_select_skirmish(_selected_skirmish_idx)
	else:
		if clean_s == "idle":
			_set_auto_cycle(true)
		_set_backdrop(selected_faction, "podnought")
	refresh_cic_theme()


func _select_faction(fid: String) -> void:
	if not StrategicStateType.FACTION_DEFS.has(fid):
		return
	selected_faction = fid
	var fd: Dictionary = StrategicStateType.FACTION_DEFS[fid]
	var fcol: Color = StrategicStateType.faction_color(fid)
	var sc: Dictionary = SHOWCASE_DATA.get(fid, SHOWCASE_DATA["manticore"])

	if active_stage != "skirmish":
		_set_backdrop(fid, str(sc["ship_tier"]))

	var officer_tex := PortraitLibraryType.load_portrait_texture(str(sc["portrait_id"]), fid, false)

	# Update Idle Showcase
	if _idle_hdr_lbl != null:
		_idle_hdr_lbl.text = "● %s" % str(sc["hull_class"])
	if _idle_ship_name_lbl != null:
		_idle_ship_name_lbl.text = str(sc["ship_name"])
	if _idle_tagline_lbl != null:
		_idle_tagline_lbl.text = str(sc["tagline"])
	if _idle_portrait_rect != null:
		_idle_portrait_rect.texture = officer_tex
	if _idle_portrait_tag != null:
		_idle_portrait_tag.text = str(sc["short"])
	if _idle_nation_lbl != null:
		_idle_nation_lbl.text = str(fd["name"]).to_upper()
	if _idle_fleet_lbl != null:
		_idle_fleet_lbl.text = "· %s" % str(sc["fleet"])
	if _idle_officer_lbl != null:
		_idle_officer_lbl.text = str(sc["officer_name"])
	if _idle_quote_lbl != null:
		_idle_quote_lbl.text = str(sc["quote"])
	if _idle_broadsides_lbl != null:
		_idle_broadsides_lbl.text = str(sc["broadsides"])
	if _idle_doctrine_lbl != null:
		_idle_doctrine_lbl.text = str(sc["doctrine"])
	if _idle_play_btn != null:
		_idle_play_btn.text = "PLAY %s →" % str(sc["label"]).to_upper()

	for k in _idle_nation_btns.keys():
		var fk := str(k)
		var b: Button = _idle_nation_btns[fk]
		var is_sel := (fk == fid)
		b.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", is_sel))
		b.add_theme_color_override("font_color", CicThemeType.token("text_main") if is_sel else CicThemeType.token("text_muted"))

	# Update Campaign Dossier (preserving all existing headless test expectations)
	for k in faction_btns.keys():
		var fk := str(k)
		var b: Button = faction_btns[fk]
		var is_sel: bool = (fk == fid)
		b.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", is_sel))
		b.add_theme_color_override("font_color", fcol if is_sel else CicThemeType.token("text_muted"))

	if _camp_portrait_rect != null:
		_camp_portrait_rect.texture = officer_tex
	if _camp_portrait_tag != null:
		_camp_portrait_tag.text = str(fd.get("prefix", "HMS"))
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
		var id_title: String = EmpireIdentityType.get_title(fid)
		emp_prefix_lbl.text = "%s  ·  Hull Prefix: %s" % [id_title, str(fd.get("prefix", "HMS"))]
		emp_prefix_lbl.tooltip_text = EmpireIdentityType.build_tooltip(fid)
		emp_prefix_lbl.add_theme_color_override("font_color", fcol.lerp(CicThemeType.token("text_main"), 0.35))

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
	_has_save = not info.is_empty()
	continue_btn.disabled = not _has_save
	if _continue_has_box != null:
		_continue_has_box.visible = _has_save
	if _continue_empty_box != null:
		_continue_empty_box.visible = not _has_save

	if not _has_save:
		if continue_sub_lbl != null:
			continue_sub_lbl.text = "No saved strategic campaign found"
	else:
		_saved_faction_id = str(info.get("faction_id", "manticore"))
		var sc: Dictionary = SHOWCASE_DATA.get(_saved_faction_id, SHOWCASE_DATA["manticore"])
		if _continue_portrait_rect != null:
			_continue_portrait_rect.texture = PortraitLibraryType.load_portrait_texture(str(sc["portrait_id"]), _saved_faction_id, false)
		if _continue_portrait_tag != null:
			_continue_portrait_tag.text = str(sc["short"])
		if continue_sub_lbl != null:
			continue_sub_lbl.text = "%s · %s · %d Fleets" % [
				str(sc["label"]), str(info["date"]), int(info["fleets"])]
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
	var dim_c: Color = CicThemeType.token("text_dim")
	var main_c: Color = CicThemeType.token("text_main")
	var panel_bg: Color = CicThemeType.token("bg_panel")

	# Left Rail Panel style
	if _left_rail != null:
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = Color(panel_bg.r, panel_bg.g, panel_bg.b, 0.95)
		rsb.border_color = Color(prim.r, prim.g, prim.b, 0.34)
		rsb.border_width_right = 1
		rsb.content_margin_left = 20.0
		rsb.content_margin_right = 20.0
		rsb.content_margin_top = 18.0
		rsb.content_margin_bottom = 14.0
		_left_rail.add_theme_stylebox_override("panel", rsb)

	# Palette pill buttons
	var cur_p := GameSettingsType.ui_palette()
	for pk in _pal_btns.keys():
		var pid := str(pk)
		var pb: Button = _pal_btns[pid]
		var is_cur := (pid == cur_p)
		pb.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", is_cur))
		pb.add_theme_color_override("font_color", main_c if is_cur else muted)

	if _status_lbl != null:
		_status_lbl.add_theme_color_override("font_color", prim)
	if _build_badge_lbl != null:
		_build_badge_lbl.add_theme_color_override("font_color", muted)
	if _pal_lbl != null:
		_pal_lbl.add_theme_color_override("font_color", dim_c)
	if _overline_lbl != null:
		_overline_lbl.add_theme_color_override("font_color", prim)
	if _wordmark_prefix_lbl != null:
		_wordmark_prefix_lbl.add_theme_color_override("font_color", main_c)
	if _wordmark_fleet_lbl != null:
		_wordmark_fleet_lbl.add_theme_color_override("font_color", prim)
	if _subtitle_lbl != null:
		_subtitle_lbl.add_theme_color_override("font_color", muted)
	if _rail_stage_lbl != null:
		_rail_stage_lbl.add_theme_color_override("font_color", dim_c)
	if _rail_keys_lbl != null:
		_rail_keys_lbl.add_theme_color_override("font_color", dim_c)

	# Continue Card gold brackets when active save exists
	if _continue_card != null:
		_continue_card.custom_bracket_color = sec if _has_save else Color(0.0, 0.0, 0.0, 0.0)
		_continue_card.accent_border = _has_save
		_continue_card.refresh_cic_theme()
	if _continue_kicker_lbl != null:
		_continue_kicker_lbl.add_theme_color_override("font_color", sec)
	if _continue_badge_lbl != null:
		_continue_badge_lbl.add_theme_color_override("font_color", sec)
	if _continue_title_lbl != null:
		_continue_title_lbl.add_theme_color_override("font_color", main_c)
	if continue_sub_lbl != null:
		continue_sub_lbl.add_theme_color_override("font_color", muted)

	# Idle showcase styling
	if _idle_hull_pill != null:
		var psb := StyleBoxFlat.new()
		psb.bg_color = Color(0.02, 0.04, 0.08, 0.72)
		psb.border_color = Color(prim.r, prim.g, prim.b, 0.45)
		psb.set_border_width_all(1)
		psb.set_corner_radius_all(2)
		psb.content_margin_left = 10.0
		psb.content_margin_right = 10.0
		psb.content_margin_top = 4.0
		psb.content_margin_bottom = 4.0
		_idle_hull_pill.add_theme_stylebox_override("panel", psb)
	if _idle_hdr_lbl != null:
		_idle_hdr_lbl.add_theme_color_override("font_color", prim)
	if _idle_nation_lbl != null:
		_idle_nation_lbl.add_theme_color_override("font_color", sec)
	if _idle_doctrine_lbl != null:
		_idle_doctrine_lbl.add_theme_color_override("font_color", prim)
	if _idle_play_btn != null:
		_idle_play_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
		_idle_play_btn.add_theme_color_override("font_color", prim)
	if _auto_cycle_btn != null:
		_auto_cycle_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", false))
		_auto_cycle_btn.add_theme_color_override("font_color", muted)

	# Campaign & Skirmish strips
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
	if _skirmish_brief_meta != null:
		_skirmish_brief_meta.add_theme_color_override("font_color", prim)
	if _skirmish_obj_lbl != null:
		_skirmish_obj_lbl.add_theme_color_override("font_color", sec)
	if _skirmish_list_hdr_lbl != null:
		_skirmish_list_hdr_lbl.add_theme_color_override("font_color", prim)
	if _skirmish_desc_hdr != null:
		_skirmish_desc_hdr.add_theme_color_override("font_color", prim)
	if _skirmish_friendly_hdr != null:
		_skirmish_friendly_hdr.add_theme_color_override("font_color", good_c)
	if _skirmish_hostile_hdr != null:
		_skirmish_hostile_hdr.add_theme_color_override("font_color", alert_c)
	if _skirmish_map_hdr != null:
		_skirmish_map_hdr.add_theme_color_override("font_color", sec)
	if _pros_hdr_lbl != null:
		_pros_hdr_lbl.add_theme_color_override("font_color", good_c)
	if _cons_hdr_lbl != null:
		_cons_hdr_lbl.add_theme_color_override("font_color", alert_c)
	if _gal_lbl != null:
		_gal_lbl.add_theme_color_override("font_color", prim)
	if _scale_lbl != null:
		_scale_lbl.add_theme_color_override("font_color", prim)
	if _diff_lbl != null:
		_diff_lbl.add_theme_color_override("font_color", prim)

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
	if _skirmish_customize_btn != null:
		_skirmish_customize_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", false))
		_skirmish_customize_btn.add_theme_color_override("font_color", main_c)
	if _deploy_skirmish_btn != null:
		_deploy_skirmish_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
		_deploy_skirmish_btn.add_theme_color_override("font_color", sec)

	for mp in [campaign_card, _sub_dossier_card, _crest_box, skirmish_card, _idle_dossier_card, _skirmish_list_card, _skirmish_brief_card, _skirmish_friendly_card, _skirmish_hostile_card, _skirmish_map_card]:
		if mp != null:
			(mp as MilspecPanelType).refresh_cic_theme()
	for scard in _stat_cards:
		(scard as MilspecPanelType).refresh_cic_theme()

	_select_faction(selected_faction)
	var is_tut_cat_th: bool = (_skirmish_category == "tutorials")
	if _skirmish_cat_scenarios_btn != null:
		_skirmish_cat_scenarios_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", not is_tut_cat_th))
		_skirmish_cat_scenarios_btn.add_theme_color_override("font_color", prim if not is_tut_cat_th else CicThemeType.token("text_muted"))
	if _skirmish_cat_tutorials_btn != null:
		_skirmish_cat_tutorials_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", is_tut_cat_th))
		_skirmish_cat_tutorials_btn.add_theme_color_override("font_color", sec if is_tut_cat_th else CicThemeType.token("text_muted"))
	if skirmish_card != null and skirmish_card.visible:
		_select_skirmish(_selected_skirmish_idx)
	queue_redraw()
