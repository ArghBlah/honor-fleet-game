# Context card for a selected ship. Presentation only: it draws a data snapshot and changes no game state.
# Build 132 (Phase 4 CIC Re-Do): Milspec tabbed CIC card (STATUS / WEAPONS / CREW) with a live
# top-down Wedge & Sidewall hull schematic, CicTheme palette sync, and full hover tooltips.
class_name ShipCard
extends Control

const ShipMeterType = preload("res://scripts/ui/meter.gd")
const TubeGridType = preload("res://scripts/ui/tube_grid.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const PortraitFrameType = preload("res://scripts/ui/portrait_frame.gd")
const ShipArtLibraryType = preload("res://scripts/ui/ship_art_library.gd")
const ShipCadRendererType = preload("res://scripts/ui/ship_cad_renderer.gd")

const TAB_ORDER: Array[String] = ["status", "weapons", "crew"]
const TAB_LABELS := {"status": "STATUS", "weapons": "WEAPONS", "crew": "CREW"}

const HEADER_SIZE := 19
const SMALL_SIZE := 12
const CHIP_SIZE := 11
const CHIP_H := 18.0
const TAB_BAR_Y := 98.0
const TAB_BAR_H := 24.0
const CONTENT_Y := 128.0
const SCHEMATIC_H := 102.0
const HERO_ART_H := 176.0
const BOARDING_H := 92.0
const BAR_TRACK := Color(0.08, 0.12, 0.18, 0.95)

# Chip kinds -> colours. "info" for neutral state, "good", "warn", "gold" and "bad" for status cues.
const CHIP_COLORS := {"info": Color(0.35, 0.9, 1.0), "good": Color(0.5, 1.0, 0.6), "warn": Color(1.0, 0.72, 0.2), "gold": Color(1.0, 0.88, 0.30), "bad": Color(1.0, 0.35, 0.3)}
const GRADE_COLORS := {"POOR": Color(1.0, 0.45, 0.38), "AVG": Color(0.62, 0.68, 0.76), "VETERAN": Color(0.5, 1.0, 0.6), "ELITE": Color(1.0, 0.84, 0.35)}

var data: Dictionary = {}
var active_tab: String = "status"
var hull_meter: Control
var magazine_meter: Control
var cm_meter: Control
var tube_grid: Control
var pd_grid: Control
var co_portrait: PortraitFrameType
var adm_portrait: PortraitFrameType
var _pd_extra_h: float = 0.0
var _pod_extra_h: float = 0.0
var _status_co_h: float = 0.0
var _tooltips: Array = []          # Build 97: [{"rect": Rect2, "text": String}] hit regions for hover tooltips
var _tab_rects: Dictionary = {}    # Build 132: tab_id -> Rect2
var show_hero_art: bool = false    # Build 188: click viewer to toggle CAD Status vs full-clarity Oil-on-Linen Art
var _viewer_rect: Rect2 = Rect2()
var _last_co_port_sig: String = ""
var _last_adm_port_sig: String = ""


func _init() -> void:
	# Build 97: PASS lets Godot deliver native hover tooltips for CO, station pips, and trait chips.
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true
	custom_minimum_size = Vector2(340.0, 420.0)


func _scaled_fs(base_sz: int) -> int:
	return clampi(roundi(float(base_sz) * clampf(GameSettingsType.text_scale(), 0.90, 1.25)), 9, 24)


func refresh_cic_theme() -> void:
	if not data.is_empty():
		set_data(data)
	else:
		_sync_tab_layout()
	queue_redraw()


func set_tab(tab_id: String) -> void:
	var clean := tab_id.strip_edges().to_lower()
	if not (clean in TAB_ORDER):
		return
	if active_tab == clean and hull_meter != null:
		_sync_tab_layout()
		return
	active_tab = clean
	_sync_tab_layout()
	queue_redraw()


func _get_tooltip(at_position: Vector2) -> String:
	for item in _tooltips:
		if (item["rect"] as Rect2).has_point(at_position):
			return str(item["text"])
	return ""


func _has_hero_plate() -> bool:
	if data.is_empty() or str(data.get("intel", "full")) == "none":
		return false
	var ship_fac := str(data.get("ship_faction", "manticore"))
	var ship_tier := str(data.get("ship_tier", "cruiser"))
	var ship_cid := str(data.get("class_id", ""))
	return ShipArtLibraryType.load_ship_plate(ship_fac, ship_tier, ship_cid) != null


func _viewer_h() -> float:
	return HERO_ART_H if (show_hero_art and _has_hero_plate()) else SCHEMATIC_H


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			for tid in TAB_ORDER:
				if _tab_rects.has(tid):
					var tr_rect: Rect2 = _tab_rects[tid]
					if tr_rect.has_point(mb.position):
						set_tab(tid)
						accept_event()
						return
			if active_tab == "status" and _viewer_rect.has_point(mb.position) and _has_hero_plate():
				show_hero_art = not show_hero_art
				_sync_tab_layout()
				queue_redraw()
				accept_event()
				return


func _ready() -> void:
	hull_meter = _meter(Vector2(12.0, CONTENT_Y + _viewer_h() + 8.0), Vector2(316.0, 40.0))
	magazine_meter = _meter(Vector2(12.0, CONTENT_Y + _viewer_h() + 54.0), Vector2(316.0, 40.0))
	cm_meter = _meter(Vector2(12.0, CONTENT_Y + _viewer_h() + 100.0), Vector2(316.0, 40.0))
	tube_grid = TubeGridType.new()
	tube_grid.position = Vector2(12.0, CONTENT_Y + 24.0)
	tube_grid.size = Vector2(316.0, 96.0)
	tube_grid.clip_contents = true
	add_child(tube_grid)
	pd_grid = TubeGridType.new()
	pd_grid.position = Vector2(12.0, CONTENT_Y + 148.0)
	pd_grid.size = Vector2(316.0, 36.0)
	pd_grid.max_cell_height = 36.0
	pd_grid.clip_contents = true
	add_child(pd_grid)
	co_portrait = PortraitFrameType.new()
	co_portrait.position = Vector2(14.0, CONTENT_Y + 26.0)
	co_portrait.visible = false
	add_child(co_portrait)
	adm_portrait = PortraitFrameType.new()
	adm_portrait.position = Vector2(64.0, CONTENT_Y + 34.0)
	adm_portrait.visible = false
	add_child(adm_portrait)
	set_data(data)


func _meter(pos: Vector2, meter_size: Vector2) -> Control:
	var m := ShipMeterType.new()
	m.position = pos
	m.size = meter_size
	add_child(m)
	return m


func _sync_tab_layout() -> void:
	var is_status := active_tab == "status"
	var is_weapons := active_tab == "weapons"
	var is_crew := active_tab == "crew"
	var crew_d: Dictionary = data.get("crew", {})
	var co_info: Dictionary = crew_d.get("co", {}) if typeof(crew_d.get("co", {})) == TYPE_DICTIONARY else {}
	var has_co_port: bool = not co_info.is_empty() and bool(co_info.get("known", false)) and str(co_info.get("portrait_id", "")) != ""
	var show_status_co: bool = is_status and has_co_port and CicThemeType.active_palette() == "frontier"
	_status_co_h = 72.0 if show_status_co else 0.0
	var subsys_arr: Array = data.get("subsystems", [])
	var is_fr_s: bool = CicThemeType.active_palette() == "frontier"
	var use_subsys_matrix: bool = is_status and is_fr_s and not subsys_arr.is_empty()
	var vh := _viewer_h()
	var status_y := CONTENT_Y + _status_co_h
	if hull_meter != null:
		hull_meter.visible = is_status and not use_subsys_matrix
		hull_meter.position = Vector2(12.0, status_y + vh + 8.0)
	if magazine_meter != null:
		magazine_meter.visible = is_status and not use_subsys_matrix
		magazine_meter.position = Vector2(12.0, status_y + vh + 54.0)
	if cm_meter != null:
		cm_meter.visible = is_status and not use_subsys_matrix
		cm_meter.position = Vector2(12.0, status_y + vh + 100.0)
	if tube_grid != null:
		tube_grid.visible = is_weapons
		tube_grid.position = Vector2(12.0, CONTENT_Y + 24.0 + _pod_extra_h)
	if pd_grid != null:
		pd_grid.visible = is_weapons
		pd_grid.position = Vector2(12.0, CONTENT_Y + 148.0 + _pod_extra_h)

	var binfo: Dictionary = data.get("boarding", {})
	var has_b := not binfo.is_empty()
	var want_h := 412.0
	if is_status:
		var meters_block_h: float = (22.0 + float(subsys_arr.size()) * 17.0) if use_subsys_matrix else 148.0
		want_h = status_y + vh + meters_block_h + 30.0 + _pod_extra_h + (BOARDING_H if has_b else 0.0)
	elif is_weapons:
		want_h = CONTENT_Y + 224.0 + _pod_extra_h + _pd_extra_h
	else:
		var crew_known := bool(crew_d.get("known", true))
		var co_known := not co_info.is_empty() and bool(co_info.get("known", false))
		var base_crew_h := (186.0 if has_co_port else 142.0) if crew_known else (96.0 if has_co_port else (62.0 if co_known else 44.0))
		want_h = CONTENT_Y + base_crew_h + (BOARDING_H if has_b else 0.0) + 14.0
	var show_co_p := (is_crew or show_status_co) and has_co_port
	if co_portrait != null:
		co_portrait.visible = show_co_p
		co_portrait.position = Vector2(14.0, CONTENT_Y + 2.0) if show_status_co else Vector2(14.0, CONTENT_Y + 26.0)
		if show_co_p:
			var co_pid := str(co_info.get("portrait_id", ""))
			var co_fac := str(co_info.get("faction", "manticore"))
			var co_lbl := str(co_info.get("label", "CO"))
			var co_scar := bool(co_info.get("scarred", false))
			var co_spot := bool(co_info.get("is_spotlight", false)) or bool(co_info.get("rare", false))
			var co_cas := str(co_info.get("casualty", ""))
			var co_side := str(data.get("side", "friendly"))
			var co_sig := "%s|%s|%s|%s|%s|%s|%s|%s|%s" % [co_pid, co_fac, co_lbl, co_scar, co_spot, co_cas, co_side, str(bool(co_info.get("rare", false))), CicThemeType.active_palette()]
			if co_sig != _last_co_port_sig:
				_last_co_port_sig = co_sig
				var bcol: Color = Color(0.86, 0.72, 0.40) if show_status_co else (Color(1.0, 0.84, 0.35) if bool(co_info.get("rare", false)) else (CicThemeType.token("alert") if co_side == "hostile" else CicThemeType.token("accent_primary")))
				var p_sz: Vector2 = Vector2(52.0, 64.0) if show_status_co else Vector2(44.0, 55.0)
				co_portrait.configure(co_pid, co_fac, co_lbl, bcol, p_sz, co_scar, co_spot, co_cas == "wia", co_lbl)
				co_portrait.set_dossier(co_info.get("dossier", {}) if typeof(co_info.get("dossier", {})) == TYPE_DICTIONARY else {})
		else:
			_last_co_port_sig = ""
	var adm_info: Dictionary = co_info.get("admiral", {}) if typeof(co_info.get("admiral", {})) == TYPE_DICTIONARY else {}
	var show_adm_p := is_crew and show_co_p and not adm_info.is_empty() and str(adm_info.get("portrait_id", "")) != ""
	if adm_portrait != null:
		adm_portrait.visible = show_adm_p
		if show_adm_p:
			var adm_pid := str(adm_info.get("portrait_id", ""))
			var adm_fac := str(adm_info.get("faction", "manticore"))
			var adm_name := str(adm_info.get("name", "Admiral"))
			var adm_scar := bool(adm_info.get("scarred", false))
			var adm_spot := bool(adm_info.get("is_spotlight", false))
			var adm_cas := str(adm_info.get("casualty", ""))
			var adm_side := str(data.get("side", "friendly"))
			var adm_sig := "%s|%s|%s|%s|%s|%s|%s|%s" % [adm_pid, adm_fac, adm_name, adm_scar, adm_spot, adm_cas, adm_side, CicThemeType.active_palette()]
			if adm_sig != _last_adm_port_sig:
				_last_adm_port_sig = adm_sig
				var acol := Color(1.0, 0.86, 0.36) if adm_side != "hostile" else Color(1.0, 0.45, 0.38)
				adm_portrait.configure(adm_pid, adm_fac, adm_name, acol, Vector2(36.0, 45.0), adm_scar, adm_spot, adm_cas == "wia", adm_name)
				adm_portrait.set_dossier(adm_info.get("dossier", {}) if typeof(adm_info.get("dossier", {})) == TYPE_DICTIONARY else {})
		else:
			_last_adm_port_sig = ""
	custom_minimum_size = Vector2(340.0, want_h)


func set_data(snapshot: Dictionary) -> void:
	data = snapshot
	if hull_meter == null or data.is_empty():
		_sync_tab_layout()
		return
	var is_fr_m: bool = CicThemeType.active_palette() == "frontier"
	hull_meter.label_text = "HULL"
	hull_meter.segments = 20 if is_fr_m else 0
	hull_meter.fill_color = Color(0.32, 0.80, 0.72, 1.0) if is_fr_m else ShipMeterType.FILL_COLOR
	hull_meter.value = float(data.get("hull", 0))
	hull_meter.max_value = maxf(1.0, float(data.get("hull_max", 1)))
	hull_meter.value_text = "%d / %d   %d%%" % [int(data.get("hull", 0)), int(data.get("hull_max", 0)), _percent(data.get("hull", 0), data.get("hull_max", 1))]
	magazine_meter.label_text = "MISSILES"
	magazine_meter.segments = 24
	magazine_meter.fill_color = Color(0.88, 0.62, 0.24, 1.0) if is_fr_m else ShipMeterType.FILL_COLOR
	magazine_meter.value = float(data.get("magazine", 0))
	magazine_meter.max_value = maxf(1.0, float(data.get("magazine_max", 1)))
	magazine_meter.value_text = "%d / %d" % [int(data.get("magazine", 0)), int(data.get("magazine_max", 0))]
	cm_meter.label_text = "COUNTERMISSILES"
	cm_meter.segments = 16
	cm_meter.fill_color = Color(0.45, 0.84, 0.88, 1.0) if is_fr_m else ShipMeterType.FILL_COLOR
	cm_meter.value = float(data.get("cm", 0))
	cm_meter.max_value = maxf(1.0, float(data.get("cm_max", 1)))
	cm_meter.value_text = "%d / %d" % [int(data.get("cm", 0)), int(data.get("cm_max", 0))]
	var pods_max_n: int = int(data.get("pods_max", 0))
	var lac_bays_n: int = int(data.get("lac_bays_max", 0))
	_pod_extra_h = 34.0 if (pods_max_n > 0 or lac_bays_n > 0) else 0.0
	tube_grid.cells = data.get("tubes", [])
	tube_grid.columns = 7
	var pd_arr: Array = data.get("pd", [])
	pd_grid.cells = pd_arr
	var pd_cols: int = mini(16, maxi(1, pd_arr.size()))
	pd_grid.columns = pd_cols
	var pd_rows: int = maxi(1, ceili(float(pd_arr.size()) / float(pd_cols))) if not pd_arr.is_empty() else 1
	var pd_h: float = 36.0 if pd_rows <= 1 else (52.0 if pd_rows == 2 else float(pd_rows) * 24.0)
	_pd_extra_h = maxf(0.0, pd_h - 36.0)
	pd_grid.size = Vector2(316.0, pd_h)
	pd_grid.max_cell_height = 36.0 if pd_rows <= 1 else (26.0 if pd_rows == 2 else 24.0)
	# Build 76: an enemy ship not yet identified shows only what its class tells you.
	var intel := str(data.get("intel", "full"))
	if intel != "full":
		hull_meter.value = hull_meter.max_value if intel == "class" else 0.0
		hull_meter.value_text = "? / %d   damage unknown" % int(data.get("hull_max", 0)) if intel == "class" else "unknown"
		magazine_meter.value = 0.0
		magazine_meter.value_text = "unknown"
		cm_meter.value = 0.0
		cm_meter.value_text = "unknown"
	_sync_tab_layout()
	# Children only redraw when asked. Guard with CanvasItem because Godot 4 attaches tooltip PopupPanels (Window) as children.
	for child in get_children():
		if child is CanvasItem:
			(child as CanvasItem).queue_redraw()
	queue_redraw()


func _percent(current, maximum) -> int:
	return roundi(100.0 * float(current) / maxf(1.0, float(maximum)))


func _draw() -> void:
	_tooltips = []
	_tab_rects = {}
	_viewer_rect = Rect2()
	var font: Font = CicThemeType.regular_font()
	var bold_f: Font = CicThemeType.bold_font()
	var c_bg: Color = CicThemeType.token("bg_panel")
	var c_elev: Color = CicThemeType.token("bg_elevated")
	var c_edge: Color = CicThemeType.token("border_main")
	var c_title: Color = CicThemeType.token("text_main")
	var c_label: Color = CicThemeType.token("text_muted")
	var c_dim: Color = CicThemeType.token("text_dim")
	var c_friendly: Color = CicThemeType.token("accent_primary")
	var c_hostile: Color = CicThemeType.token("alert")
	var c_warn: Color = CicThemeType.token("accent_secondary")
	var c_good: Color = CicThemeType.token("good")

	draw_rect(Rect2(Vector2.ZERO, size), c_bg)
	draw_rect(Rect2(Vector2.ZERO, size), c_edge, false, 1.0)
	if data.is_empty():
		draw_rect(Rect2(0.0, 0.0, size.x, 52.0), Color(c_elev.r, c_elev.g, c_elev.b, 0.55))
		return
	var side_color := c_friendly if str(data.get("side", "friendly")) == "friendly" else c_hostile
	draw_rect(Rect2(0.0, 0.0, size.x, 52.0), Color(side_color.r * 0.26, side_color.g * 0.26, side_color.b * 0.26, 0.42))
	draw_line(Vector2(0.0, 52.0), Vector2(size.x, 52.0), Color(side_color.r, side_color.g, side_color.b, 0.48), 1.0)
	draw_rect(Rect2(0.0, 0.0, 4.0, size.y), side_color)
	draw_string(bold_f, Vector2(14.0, 24.0), str(data.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, size.x - 146.0, _scaled_fs(HEADER_SIZE), c_title)
	_condition(bold_f, str(data.get("condition", "OPERATIONAL")), side_color, c_warn, c_good, c_hostile)
	draw_string(font, Vector2(14.0, 42.0), str(data.get("navy_type", "")), HORIZONTAL_ALIGNMENT_LEFT, size.x - 146.0, _scaled_fs(SMALL_SIZE), c_label)
	var groups_text: String = str(data.get("groups", ""))
	if groups_text != "":
		_right(bold_f, size.x - 12.0, 42.0, "GROUP " + groups_text, 130.0, _scaled_fs(SMALL_SIZE), c_friendly)

	var base_chips: Array = data.get("chips", [])
	var draw_chips: Array = []
	var has_q_chip := false
	for ch_item in base_chips:
		if typeof(ch_item) == TYPE_DICTIONARY:
			var ctxt := str((ch_item as Dictionary).get("text", ""))
			if ctxt.begins_with("Q-SHIP") or ctxt.begins_with("UNMASKED"):
				has_q_chip = true
	if not has_q_chip and bool(data.get("alive", true)):
		if bool(data.get("q_disguised", false)):
			draw_chips.append({"text": "Q-SHIP DISGUISED", "kind": "warn", "tooltip": "Operating under merchant transponder. Unmask or open fire to unleash Surprise Alpha-Strike (-2 MQL, +25% damage)!"})
		elif int(data.get("q_alpha_cycles", 0)) > 0:
			draw_chips.append({"text": "UNMASKED — ALPHA STRIKE!", "kind": "gold", "tooltip": "Surprise Alpha-Strike active this cycle: -2 MQL accuracy bonus & +25% close-range beam/missile damage!"})
	if bool(data.get("alive", true)) and str(data.get("intel", "full")) == "full" and int(data.get("links_own", 0)) > 0:
		var l_own := int(data.get("links_own", 0))
		var l_used := int(data.get("links_pool_used", 0))
		var l_cap := maxi(l_own, int(data.get("links_pool_cap", l_own)))
		var l_cnt := maxi(1, int(data.get("links_contributors", 1)))
		var is_apollo := bool(data.get("apollo_active", false))
		if is_apollo:
			draw_chips.append({
				"text": "APOLLO FTL",
				"kind": "gold",
				"tooltip": "Apollo FTL Grav-Relay Fire-Control active: +75% missile control-link capacity, -1/-2/-3 MQL at short/medium/extreme range, 140 hx escort link-sharing radius, and 24 s linked-salvo coordination window.",
			})
		var l_kind := "bad" if l_used > l_cap else ("warn" if l_used > int(float(l_cap) * 0.85) else "info")
		draw_chips.append({
			"text": "LINKS %d (%d/%d)" % [l_own, l_used, l_cap],
			"kind": l_kind,
			"tooltip": "Ship Control Links: %d\nFleet Pooled Bandwidth (%d ship%s in link range): %d active / %d cap (%d free)\nExceeding pooled link cap adds +1..+3 MQL guidance penalty to overflow missiles." % [
				l_own, l_cnt, "" if l_cnt == 1 else "s", l_used, l_cap, maxi(0, l_cap - l_used)],
		})
	if bool(data.get("alive", true)) and bool(data.get("clac_carrier", false)) and str(data.get("side", "friendly")) == "friendly":
		var c_doc := str(data.get("lac_doctrine", "cap_screen"))
		var c_rtb := bool(data.get("lac_rtb", false))
		var doc_tag := "WING: CAP" if c_doc == "cap_screen" else ("WING: STRIKE" if c_doc == "alpha_strike" else "WING: RECON")
		if c_rtb:
			doc_tag = "WING: RTB"
		draw_chips.append({
			"text": doc_tag,
			"kind": "warn" if c_rtb else ("good" if c_doc == "cap_screen" else ("gold" if c_doc == "alpha_strike" else "info")),
			"tooltip": "Active CLAC Wing Command Doctrine. Change doctrine or recall squadrons in the MISSILES & LAC drawer.",
		})
	if bool(data.get("alive", true)) and bool(data.get("is_lac_squadron", false)):
		var ca := int(data.get("craft_alive", 6))
		var cm := maxi(1, int(data.get("craft_max", 6)))
		var sq_doc := str(data.get("lac_doctrine", "cap_screen"))
		var sq_rtb := bool(data.get("lac_rtb", false))
		var sq_coh := bool(data.get("lac_alpha_coherent", false))
		draw_chips.append({
			"text": "LAC SQN %d/%d" % [ca, cm],
			"kind": "good" if ca >= cm else ("warn" if ca >= 3 else "bad"),
			"tooltip": "Multi-Crew LAC Squadron: %d of %d craft operational. Return within 6 hx of a friendly CLAC carrier to recover & rearm." % [ca, cm],
		})
		if str(data.get("side", "friendly")) == "friendly":
			var sq_tag := "RTB" if sq_rtb else ("CAP SCREEN" if sq_doc == "cap_screen" else ("ALPHA STRIKE (-1 MQL)" if (sq_doc == "alpha_strike" and sq_coh) else ("ALPHA STRIKE" if sq_doc == "alpha_strike" else "RECON (+35% SEN)")))
			draw_chips.append({
				"text": sq_tag,
				"kind": "warn" if sq_rtb else ("good" if sq_doc == "cap_screen" else ("gold" if sq_doc == "alpha_strike" else "info")),
				"tooltip": "Current LAC Wing Doctrine assignment from parent CLAC carrier.",
			})
	draw_chips.append_array(base_chips)
	_chips(font, draw_chips, Vector2(14.0, 54.0), size.x - 24.0)

	# Build 132: Clickable CIC Tab Bar (STATUS / WEAPONS / CREW).
	_draw_tab_bar(bold_f, c_elev, c_edge, c_friendly, c_title, c_label)

	var intel := str(data.get("intel", "full"))
	var binfo: Dictionary = data.get("boarding", {})
	if active_tab == "status":
		var status_y_d := CONTENT_Y + _status_co_h
		if _status_co_h > 0.0:
			var co_box := Rect2(12.0, CONTENT_Y, size.x - 24.0, 68.0)
			draw_rect(co_box, Color(c_elev.r, c_elev.g, c_elev.b, 0.72))
			draw_rect(co_box, c_edge, false, 1.0)
			var crew_s: Dictionary = data.get("crew", {})
			var co_s: Dictionary = crew_s.get("co", {}) if typeof(crew_s.get("co", {})) == TYPE_DICTIONARY else {}
			var co_name_s: String = str(co_s.get("label", "CO")).to_upper()
			var co_trait_s: String = str(co_s.get("trait_line", co_s.get("grade", "")))
			draw_string(font, Vector2(74.0, CONTENT_Y + 18.0), "COMMANDING OFFICER", HORIZONTAL_ALIGNMENT_LEFT, size.x - 92.0, 10, c_label)
			draw_string(bold_f, Vector2(74.0, CONTENT_Y + 38.0), co_name_s, HORIZONTAL_ALIGNMENT_LEFT, size.x - 92.0, 14, c_title)
			if co_trait_s != "":
				draw_string(font, Vector2(74.0, CONTENT_Y + 55.0), co_trait_s, HORIZONTAL_ALIGNMENT_LEFT, size.x - 92.0, 10, c_friendly)
		var vh_draw := _viewer_h()
		_draw_wedge_schematic(font, bold_f, intel, status_y_d, vh_draw, c_elev, c_edge, c_friendly, c_warn, c_hostile, c_good, c_title, c_label, c_dim)
		var subsys_d: Array = data.get("subsystems", [])
		var meters_h_d: float = 148.0
		if CicThemeType.active_palette() == "frontier" and not subsys_d.is_empty():
			meters_h_d = _draw_subsystems_matrix(font, bold_f, subsys_d, status_y_d + vh_draw + 8.0, c_edge, c_label, c_title, c_good, c_warn, c_hostile, c_dim)
		if int(data.get("pods_max", 0)) > 0:
			_draw_pod_bar(font, intel, status_y_d + vh_draw + meters_h_d + 4.0, c_friendly, c_warn, c_hostile, c_dim)
		elif int(data.get("lac_bays_max", 0)) > 0:
			_draw_lac_bar(font, intel, status_y_d + vh_draw + meters_h_d + 4.0, c_good, c_warn, c_hostile, c_dim)
		var lamp_div_y := status_y_d + vh_draw + meters_h_d + 6.0 + _pod_extra_h
		var lamp_y := lamp_div_y + 20.0
		draw_line(Vector2(12.0, lamp_div_y), Vector2(size.x - 12.0, lamp_div_y), c_edge, 1.0)
		if intel == "full":
			_lamp(font, Vector2(16.0, lamp_y), "ECM", bool(data.get("ecm_ready", true)), float(data.get("ecm_remaining", 0.0)), c_friendly, c_warn, c_title)
			_lamp(font, Vector2(170.0, lamp_y), "CM LAUNCHERS", float(data.get("cm_remaining", 0.0)) <= 0.0, float(data.get("cm_remaining", 0.0)), c_friendly, c_warn, c_title)
		else:
			draw_string(font, Vector2(16.0, lamp_y), "ECM and CM launchers unknown", HORIZONTAL_ALIGNMENT_LEFT, -1.0, _scaled_fs(SMALL_SIZE), c_dim)
		if not binfo.is_empty():
			_boarding(font, binfo, lamp_y + 12.0, c_edge, c_label, c_title, c_good, c_hostile)
	elif active_tab == "weapons":
		if int(data.get("pods_max", 0)) > 0:
			_draw_pod_bar(font, intel, CONTENT_Y, c_friendly, c_warn, c_hostile, c_dim)
		elif int(data.get("lac_bays_max", 0)) > 0:
			_draw_lac_bar(font, intel, CONTENT_Y, c_good, c_warn, c_hostile, c_dim)
		var launch_div := CONTENT_Y + _pod_extra_h
		var pd_div := CONTENT_Y + 126.0 + _pod_extra_h
		var w_lamp_div := CONTENT_Y + 190.0 + _pod_extra_h + _pd_extra_h
		var w_lamp_y := w_lamp_div + 20.0
		if intel == "full":
			_section(font, launch_div, launch_div + 16.0, "LAUNCHERS", "ready %d / %d" % [int(data.get("ready_launchers", 0)), int(data.get("total_launchers", 0))], c_edge, c_label, c_title)
			_section(font, pd_div, pd_div + 16.0, "POINT DEFENSE", "ready %d / %d" % [int(data.get("ready_pd", 0)), int(data.get("total_pd", 0))], c_edge, c_label, c_title)
			draw_line(Vector2(12.0, w_lamp_div), Vector2(size.x - 12.0, w_lamp_div), c_edge, 1.0)
			_lamp(font, Vector2(16.0, w_lamp_y), "ECM", bool(data.get("ecm_ready", true)), float(data.get("ecm_remaining", 0.0)), c_friendly, c_warn, c_title)
			_lamp(font, Vector2(170.0, w_lamp_y), "CM LAUNCHERS", float(data.get("cm_remaining", 0.0)) <= 0.0, float(data.get("cm_remaining", 0.0)), c_friendly, c_warn, c_title)
		else:
			var tubes_text: String = "class: %d tubes" % int(data.get("class_tubes", 0)) if intel == "class" else "unknown"
			var pd_text: String = "class: %d stations" % int(data.get("class_pd", 0)) if intel == "class" else "unknown"
			_section(font, launch_div, launch_div + 16.0, "LAUNCHERS", tubes_text, c_edge, c_label, c_title)
			draw_string(font, Vector2(14.0, launch_div + 42.0), "Readiness unknown until identified", HORIZONTAL_ALIGNMENT_LEFT, -1.0, _scaled_fs(CHIP_SIZE), c_dim)
			_section(font, pd_div, pd_div + 16.0, "POINT DEFENSE", pd_text, c_edge, c_label, c_title)
			draw_line(Vector2(12.0, w_lamp_div), Vector2(size.x - 12.0, w_lamp_div), c_edge, 1.0)
			draw_string(font, Vector2(16.0, w_lamp_y), "ECM and CM launchers unknown", HORIZONTAL_ALIGNMENT_LEFT, -1.0, _scaled_fs(SMALL_SIZE), c_dim)
	else:
		var crew_dict: Dictionary = data.get("crew", {})
		_crew(font, crew_dict, CONTENT_Y, c_edge, c_label, c_title, c_dim, c_friendly, c_warn, c_hostile)
		if not binfo.is_empty():
			var crew_known := bool(crew_dict.get("known", true))
			var co_d: Dictionary = crew_dict.get("co", {})
			var co_known := not co_d.is_empty() and bool(co_d.get("known", false))
			var has_port := co_known and str(co_d.get("portrait_id", "")) != ""
			var b_top := CONTENT_Y + ((180.0 if has_port else 136.0) if crew_known else (92.0 if has_port else (56.0 if co_known else 38.0)))
			_boarding(font, binfo, b_top, c_edge, c_label, c_title, c_good, c_hostile)


func _draw_tab_bar(font: Font, c_elev: Color, c_edge: Color, c_acc: Color, c_title: Color, c_label: Color) -> void:
	var bar_w := size.x - 24.0
	var tab_w := bar_w / float(TAB_ORDER.size())
	draw_line(Vector2(12.0, TAB_BAR_Y + TAB_BAR_H), Vector2(size.x - 12.0, TAB_BAR_Y + TAB_BAR_H), c_edge, 1.0)
	for i in range(TAB_ORDER.size()):
		var tid := TAB_ORDER[i]
		var r := Rect2(12.0 + float(i) * tab_w, TAB_BAR_Y, tab_w - 2.0, TAB_BAR_H)
		_tab_rects[tid] = r
		var is_act := active_tab == tid
		var fill := c_elev.lerp(c_acc, 0.16) if is_act else Color(c_elev.r, c_elev.g, c_elev.b, 0.45)
		draw_rect(r, fill)
		draw_rect(r, c_acc if is_act else c_edge, false, 1.0)
		if is_act:
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 2.0), c_acc)
		var lbl := str(TAB_LABELS.get(tid, tid.to_upper()))
		var tw := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11).x
		draw_string(font, Vector2(r.position.x + (r.size.x - tw) * 0.5, r.position.y + 16.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, c_title if is_act else c_label)


static func _format_tons_short(tons: int) -> String:
	if tons >= 1000000:
		return "%.1fM t" % (float(tons) / 1000000.0)
	if tons >= 1000:
		return "%dK t" % roundi(float(tons) / 1000.0)
	return "%d t" % tons


# Build 132/188: Click-to-toggle Top-Down CAD Wedge/Sidewall Status vs. Full-Clarity Oil-on-Linen Hero Art.
func _draw_wedge_schematic(font: Font, bold_f: Font, intel: String, top: float, viewer_h: float, c_elev: Color, c_edge: Color, c_acc: Color, c_warn: Color, c_alert: Color, c_good: Color, c_title: Color, c_label: Color, c_dim: Color) -> void:
	var box := Rect2(12.0, top, size.x - 24.0, viewer_h)
	_viewer_rect = box
	var ship_fac := str(data.get("ship_faction", "manticore"))
	var ship_tier := str(data.get("ship_tier", "cruiser"))
	var ship_cid := str(data.get("class_id", ""))
	var hero_plate: Texture2D = ShipArtLibraryType.load_ship_plate(ship_fac, ship_tier, ship_cid) if intel != "none" else null
	var alive := bool(data.get("alive", true))

	if show_hero_art and hero_plate != null:
		draw_rect(box, Color(0.02, 0.03, 0.06, 0.98))
		ShipArtLibraryType.draw_contained_texture(self, hero_plate, box.grow(-1.0), Color.WHITE)
		draw_rect(box, c_edge, false, 1.0)
		var bar_r := Rect2(box.position.x + 1.0, box.end.y - 23.0, box.size.x - 2.0, 22.0)
		draw_rect(bar_r, Color(0.02, 0.04, 0.08, 0.82))
		var tier_txt := ShipArtLibraryType.tier_label(ship_tier)
		var tons_n := int(data.get("ship_tons", 0))
		var cap_left := "%s · %s" % [tier_txt, _format_tons_short(tons_n)] if tons_n > 0 else tier_txt
		draw_string(bold_f, Vector2(box.position.x + 8.0, box.end.y - 7.0), cap_left, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 108.0, 10, c_title)
		var pill_r := Rect2(box.end.x - 94.0, box.end.y - 19.0, 86.0, 15.0)
		draw_rect(pill_r, Color(c_acc.r * 0.18, c_acc.g * 0.18, c_acc.b * 0.18, 0.92))
		draw_rect(pill_r, Color(c_acc, 0.82), false, 1.0)
		draw_string(bold_f, Vector2(pill_r.position.x, pill_r.position.y + 11.0), "CAD STATUS", HORIZONTAL_ALIGNMENT_CENTER, pill_r.size.x, 9, c_acc)
		if intel == "full":
			var sw_h: Dictionary = data.get("sidewalls", {})
			var tip_art := "Port Sidewall: %+d (%d%%) · Starboard Sidewall: %+d (%d%%)\nBow Armor: %+d · Stern Armor: %+d\nClick image to switch to CAD Wedge/Sidewall Status." % [
				int(sw_h.get("port", 0)), roundi(clampf(float(sw_h.get("port_frac", 1.0)), 0.0, 1.0) * 100.0),
				int(sw_h.get("starboard", 0)), roundi(clampf(float(sw_h.get("stbd_frac", 1.0)), 0.0, 1.0) * 100.0),
				int(sw_h.get("forward", 0)), int(sw_h.get("aft", 0))
			]
			_tooltips.append({"rect": box, "text": tip_art})
		else:
			_tooltips.append({"rect": box, "text": "Click image to switch to CAD Wedge/Sidewall Status."})
		return

	draw_rect(box, Color(c_elev.r * 0.82, c_elev.g * 0.82, c_elev.b * 0.86, 0.78))
	var grid_c := Color(c_acc.r, c_acc.g, c_acc.b, 0.06)
	var gx := box.position.x + 18.0
	while gx < box.end.x:
		draw_line(Vector2(gx, box.position.y + 2.0), Vector2(gx, box.end.y - 2.0), grid_c, 1.0)
		gx += 18.0
	var gy := box.position.y + 18.0
	while gy < box.end.y:
		draw_line(Vector2(box.position.x + 2.0, gy), Vector2(box.end.x - 2.0, gy), grid_c, 1.0)
		gy += 18.0

	var is_fr_cad: bool = CicThemeType.active_palette() == "frontier"
	var cx := box.position.x + box.size.x * 0.5
	var cy := box.position.y + box.size.y * 0.50
	if intel != "none":
		var hull_frac := clampf(float(data.get("hull", 100)) / maxf(1.0, float(data.get("hull_max", 100))), 0.0, 1.0) if intel == "full" else 1.0
		var mock_ship := {
			"id": "card_%s_%s" % [ship_fac, ship_tier],
			"alive": alive,
			"pod_layer": ship_tier == "podnought",
			"pods_max": int(data.get("pods_max", 0)),
			"pods_left": int(data.get("pods_left", 0)),
			"clac_carrier": ship_tier == "clac",
			"is_lac_squadron": ship_tier == "lac",
			"data": {"navy": ship_fac, "type": ship_tier.to_upper()},
		}
		var bg_tons := maxi(20000, int(data.get("ship_tons", 350000)))
		var cad_col := Color(c_acc.r, c_acc.g, c_acc.b, 0.88) if alive else Color(c_dim.r, c_dim.g, c_dim.b, 0.55)
		var cad_angle: float = PI if is_fr_cad else (-PI * 0.5)
		var cad_hl: float = clampf(box.size.x * 0.25, 64.0, 82.0) if is_fr_cad else 29.0
		ShipCadRendererType.draw_ship(self, mock_ship, bg_tons, Vector2(cx, cy), cad_angle, cad_hl, cad_col, ship_fac, ship_tier == "merchant", 0.70, 0.0, hull_frac)
	else:
		var unk_pts := PackedVector2Array([Vector2(cx, cy - 16.0), Vector2(cx + 14.0, cy), Vector2(cx, cy + 16.0), Vector2(cx - 14.0, cy)])
		draw_colored_polygon(unk_pts, Color(c_dim.r, c_dim.g, c_dim.b, 0.22))
		draw_polyline(unk_pts + PackedVector2Array([unk_pts[0]]), c_dim, 1.3, true)

	draw_rect(box, c_edge, false, 1.0)
	draw_string(font, Vector2(box.position.x + 8.0, box.position.y + 14.0), "UNIT STATUS" if is_fr_cad else "WEDGE / SIDEWALLS", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, c_label)

	if intel != "full":
		var msg := "CLASS TELEMETRY ONLY" if intel == "class" else "TELEMETRY UNKNOWN"
		_right(font, box.end.x - 8.0, box.position.y + 14.0, msg, 160.0, 10, c_dim)
		if hero_plate != null:
			var art_p_unk := Rect2(box.position.x + box.size.x * 0.5 - 38.0, box.end.y - 18.0, 76.0, 15.0)
			draw_rect(art_p_unk, Color(c_acc.r * 0.16, c_acc.g * 0.16, c_acc.b * 0.16, 0.90))
			draw_rect(art_p_unk, Color(c_acc, 0.78), false, 1.0)
			draw_string(bold_f, Vector2(art_p_unk.position.x, art_p_unk.position.y + 11.0), "ART VIEW", HORIZONTAL_ALIGNMENT_CENTER, art_p_unk.size.x, 9, c_acc)
			_tooltips.append({"rect": box, "text": "Identify contact for sidewall & wedge telemetry.\nClick to view Oil-on-Linen Ship Art."})
		else:
			draw_string(font, Vector2(box.position.x + 8.0, box.end.y - 8.0), "Identify contact for sidewall & wedge telemetry", HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 16.0, 10, c_dim)
		return

	var sw: Dictionary = data.get("sidewalls", {})
	var port_val := int(sw.get("port", 0))
	var stbd_val := int(sw.get("starboard", 0))
	var fore_val := int(sw.get("forward", 0))
	var aft_val := int(sw.get("aft", 0))
	var port_frac := clampf(float(sw.get("port_frac", 1.0)), 0.0, 1.0)
	var stbd_frac := clampf(float(sw.get("stbd_frac", 1.0)), 0.0, 1.0)
	var sw_down := bool(sw.get("down", false)) or not alive
	var sw_bubble := bool(sw.get("bubble", false))
	var wedge_side := str(data.get("wedge_side", ""))
	var wedge_rolling := bool(data.get("wedge_rolling", false))
	var wedge_target := str(data.get("wedge_target", ""))

	var port_col := c_dim if sw_down else (_sw_color(port_frac, c_good, c_warn, c_alert))
	var stbd_col := c_dim if sw_down else (_sw_color(stbd_frac, c_good, c_warn, c_alert))

	var w_badge := "WEDGE LEVEL"
	var w_badge_col := c_label
	if wedge_rolling:
		w_badge = "ROLLING -> %s" % ("PORT" if wedge_target == "port" else ("STBD" if wedge_target == "starboard" else "LEVEL"))
		w_badge_col = c_warn
	elif wedge_side == "port":
		w_badge = "WEDGE PORT"
		w_badge_col = c_acc
	elif wedge_side == "starboard":
		w_badge = "WEDGE STBD"
		w_badge_col = c_acc

	var p_lbl := "PORT %+d" % port_val if not sw_down else "PORT OFF"
	var s_lbl := "STBD %+d" % stbd_val if not sw_down else "STBD OFF"
	if is_fr_cad:
		# Sideways CAD orientation (bow left, stern right): Starboard along top, Port along bottom.
		var stbd_y := cy - 30.0
		var port_y := cy + 30.0
		var sw_w: float = 2.6 if not sw_down else 1.4
		draw_line(Vector2(cx - 48.0, stbd_y), Vector2(cx + 48.0, stbd_y), stbd_col, sw_w, true)
		draw_line(Vector2(cx - 48.0, port_y), Vector2(cx + 48.0, port_y), port_col, sw_w, true)
		if sw_bubble and not sw_down:
			draw_line(Vector2(cx - 64.0, cy - 14.0), Vector2(cx - 64.0, cy + 14.0), c_acc, 2.0, true)
			draw_line(Vector2(cx + 64.0, cy - 14.0), Vector2(cx + 64.0, cy + 14.0), c_acc, 2.0, true)
		if wedge_rolling:
			if wedge_target == "starboard":
				draw_line(Vector2(cx - 60.0, stbd_y - 5.0), Vector2(cx + 60.0, stbd_y - 5.0), Color(c_warn.r, c_warn.g, c_warn.b, 0.78), 2.5, true)
			elif wedge_target == "port":
				draw_line(Vector2(cx - 60.0, port_y + 5.0), Vector2(cx + 60.0, port_y + 5.0), Color(c_warn.r, c_warn.g, c_warn.b, 0.78), 2.5, true)
		elif wedge_side == "starboard":
			draw_line(Vector2(cx - 60.0, stbd_y - 5.0), Vector2(cx + 60.0, stbd_y - 5.0), c_acc, 3.5, true)
			draw_line(Vector2(cx - 52.0, stbd_y - 8.5), Vector2(cx + 52.0, stbd_y - 8.5), Color(c_acc.r, c_acc.g, c_acc.b, 0.45), 1.4, true)
		elif wedge_side == "port":
			draw_line(Vector2(cx - 60.0, port_y + 5.0), Vector2(cx + 60.0, port_y + 5.0), c_acc, 3.5, true)
			draw_line(Vector2(cx - 52.0, port_y + 8.5), Vector2(cx + 52.0, port_y + 8.5), Color(c_acc.r, c_acc.g, c_acc.b, 0.45), 1.4, true)
		_right(font, box.end.x - 8.0, box.position.y + 14.0, w_badge, 140.0, 10, w_badge_col)
		draw_string(font, Vector2(box.position.x + 8.0, box.position.y + 28.0), s_lbl, HORIZONTAL_ALIGNMENT_LEFT, 90.0, 10, stbd_col)
		_right(font, box.end.x - 8.0, box.position.y + 28.0, p_lbl, 90.0, 10, port_col)
		draw_string(font, Vector2(box.position.x + 8.0, box.end.y - 7.0), "BOW %+d" % fore_val, HORIZONTAL_ALIGNMENT_LEFT, 90.0, 10, c_label)
		_right(font, box.end.x - 8.0, box.end.y - 7.0, "STERN %+d" % aft_val, 90.0, 10, c_label)
	else:
		# Port sidewall arc (left) & Starboard sidewall arc (right)
		draw_arc(Vector2(cx, cy), 34.0, deg_to_rad(132.0), deg_to_rad(228.0), 18, port_col, 3.0 if not sw_down else 1.5, true)
		draw_arc(Vector2(cx, cy), 34.0, deg_to_rad(-48.0), deg_to_rad(48.0), 18, stbd_col, 3.0 if not sw_down else 1.5, true)
		if sw_bubble and not sw_down:
			draw_arc(Vector2(cx, cy), 34.0, deg_to_rad(236.0), deg_to_rad(304.0), 12, c_acc, 2.0, true)
			draw_arc(Vector2(cx, cy), 34.0, deg_to_rad(56.0), deg_to_rad(124.0), 12, c_acc, 2.0, true)
		if wedge_rolling:
			if wedge_target == "port":
				draw_arc(Vector2(cx, cy), 42.0, deg_to_rad(126.0), deg_to_rad(234.0), 18, Color(c_warn.r, c_warn.g, c_warn.b, 0.75), 2.5, true)
			elif wedge_target == "starboard":
				draw_arc(Vector2(cx, cy), 42.0, deg_to_rad(-54.0), deg_to_rad(54.0), 18, Color(c_warn.r, c_warn.g, c_warn.b, 0.75), 2.5, true)
		elif wedge_side == "port":
			draw_arc(Vector2(cx, cy), 42.0, deg_to_rad(124.0), deg_to_rad(236.0), 20, c_acc, 3.5, true)
			draw_arc(Vector2(cx, cy), 46.0, deg_to_rad(132.0), deg_to_rad(228.0), 16, Color(c_acc.r, c_acc.g, c_acc.b, 0.45), 1.5, true)
		elif wedge_side == "starboard":
			draw_arc(Vector2(cx, cy), 42.0, deg_to_rad(-56.0), deg_to_rad(56.0), 20, c_acc, 3.5, true)
			draw_arc(Vector2(cx, cy), 46.0, deg_to_rad(-48.0), deg_to_rad(48.0), 16, Color(c_acc.r, c_acc.g, c_acc.b, 0.45), 1.5, true)
		_right(font, box.end.x - 8.0, box.position.y + 14.0, w_badge, 140.0, 10, w_badge_col)
		draw_string(font, Vector2(box.position.x + 8.0, cy + 4.0), p_lbl, HORIZONTAL_ALIGNMENT_LEFT, 96.0, 11, port_col)
		_right(font, box.end.x - 8.0, cy + 4.0, s_lbl, 96.0, 11, stbd_col)
		draw_string(font, Vector2(box.position.x + 8.0, box.end.y - 7.0), "BOW %+d" % fore_val, HORIZONTAL_ALIGNMENT_LEFT, 96.0, 10, c_label)
		_right(font, box.end.x - 8.0, box.end.y - 7.0, "STERN %+d" % aft_val, 96.0, 10, c_label)
	if hero_plate != null:
		var art_pill := Rect2(box.position.x + box.size.x * 0.5 - 38.0, box.end.y - 18.0, 76.0, 15.0)
		draw_rect(art_pill, Color(c_acc.r * 0.16, c_acc.g * 0.16, c_acc.b * 0.16, 0.90))
		draw_rect(art_pill, Color(c_acc, 0.78), false, 1.0)
		draw_string(bold_f, Vector2(art_pill.position.x, art_pill.position.y + 11.0), "ART VIEW", HORIZONTAL_ALIGNMENT_CENTER, art_pill.size.x, 9, c_acc)

	var sw_tip := "Port Sidewall: %+d (%d%%) · Starboard Sidewall: %+d (%d%%)\nBow Armor: %+d · Stern Armor: %+d\nWedge: %s" % [
		port_val, roundi(port_frac * 100.0), stbd_val, roundi(stbd_frac * 100.0), fore_val, aft_val, w_badge
	]
	if hero_plate != null:
		sw_tip += "\nClick viewer to show full Oil-on-Linen Ship Art."
	_tooltips.append({"rect": box, "text": sw_tip})


func _draw_subsystems_matrix(font: Font, bold_f: Font, subsystems: Array, top_y: float, c_edge: Color, c_label: Color, c_title: Color, c_good: Color, c_warn: Color, c_alert: Color, c_dim: Color) -> float:
	draw_string(bold_f, Vector2(14.0, top_y + 11.0), "SUBSYSTEM STATUS", HORIZONTAL_ALIGNMENT_LEFT, size.x - 28.0, 10, c_label)
	draw_line(Vector2(12.0, top_y + 16.0), Vector2(size.x - 12.0, top_y + 16.0), c_edge, 1.0)
	var row_y: float = top_y + 22.0
	var pip_count: int = 10
	var pip_w: float = 8.0
	var pip_h: float = 7.0
	var pip_gap: float = 2.0
	var pips_x: float = 126.0
	for raw_item in subsystems:
		var item: Dictionary = raw_item as Dictionary
		var lbl: String = str(item.get("name", item.get("label", "")))
		var val_txt: String = str(item.get("val", item.get("text", "")))
		var tip_txt: String = str(item.get("tip", item.get("tooltip", lbl)))
		var known: bool = bool(item.get("known", true))
		var frac: float = clampf(float(item.get("frac", 0.0)), 0.0, 1.0)
		var fill_col: Color = c_dim if not known else _sw_color(frac, c_good, c_warn, c_alert)
		var lit_pips: int = 0 if not known else int(round(frac * float(pip_count)))
		if known and frac > 0.0 and lit_pips == 0:
			lit_pips = 1
		draw_string(font, Vector2(14.0, row_y + 8.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, 108.0, 11, c_title if known else c_dim)
		for pi in range(pip_count):
			var px: float = pips_x + float(pi) * (pip_w + pip_gap)
			var pr := Rect2(px, row_y + 1.0, pip_w, pip_h)
			if pi < lit_pips:
				draw_rect(pr, fill_col)
			else:
				draw_rect(pr, BAR_TRACK)
				draw_rect(pr, Color(c_edge.r, c_edge.g, c_edge.b, 0.45), false, 1.0)
		_right(font, size.x - 14.0, row_y + 8.0, val_txt, 92.0, 10, fill_col if known else c_dim)
		_tooltips.append({"rect": Rect2(12.0, row_y - 2.0, size.x - 24.0, 16.0), "text": tip_txt})
		row_y += 17.0
	return 22.0 + float(subsystems.size()) * 17.0


func _sw_color(frac: float, c_good: Color, c_warn: Color, c_alert: Color) -> Color:
	if frac <= 0.34:
		return c_alert
	if frac <= 0.67:
		return c_warn
	return c_good


# Top-right: a coloured dot and one word. Green-blue when fighting fit, amber when disabled, red when gone.
func _condition(font: Font, condition: String, side_color: Color, c_warn: Color, c_good: Color, c_hostile: Color) -> void:
	var color := side_color
	if condition in ["DISABLED", "STRUCK COLORS"]:
		color = c_warn
	elif condition == "CAPTURED":
		var cap_by := str((data.get("boarding", {}) as Dictionary).get("captured_by", ""))
		color = c_good if cap_by == "friendly" else c_hostile
	elif condition in ["DESTROYED", "EXPLODED"]:
		color = c_hostile
	var width := font.get_string_size(condition, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _scaled_fs(SMALL_SIZE)).x
	var x := size.x - 12.0 - width
	draw_circle(Vector2(x - 9.0, 20.0), 4.0, color)
	draw_string(font, Vector2(x, 24.0), condition, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _scaled_fs(SMALL_SIZE), color)


# A wrapping row of rounded chips. Each chip: {"text", "kind", optional "tooltip"}.
func _chips(font: Font, chips: Array, origin: Vector2, max_width: float) -> void:
	var x := origin.x
	var y := origin.y
	for chip in chips:
		var text := str(chip.get("text", ""))
		var color: Color = CHIP_COLORS.get(str(chip.get("kind", "info")), CicThemeType.token("accent_primary"))
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _scaled_fs(CHIP_SIZE)).x + 12.0
		if x + w > origin.x + max_width and x > origin.x:
			x = origin.x
			y += CHIP_H + 3.0
			if y > origin.y + CHIP_H + 3.0:
				return  # two rows at most; the rest would run into the next section
		var rect := Rect2(x, y, w, CHIP_H)
		draw_rect(rect, Color(color.r, color.g, color.b, 0.16))
		draw_rect(rect, Color(color.r, color.g, color.b, 0.7), false, 1.0)
		draw_string(font, Vector2(x + 6.0, y + 13.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _scaled_fs(CHIP_SIZE), color)
		var tip := str(chip.get("tooltip", ""))
		if tip == "":
			tip = "%s — active ship status indicator." % text
		_tooltips.append({"rect": rect, "text": tip})
		x += w + 4.0


# Build 97 CREW section: alert & stamina, Commanding Officer (Character) line with tooltip,
# 6 station pips (with Officer trait dot & casualty badges + hover tooltips), and Crew/Ship trait chips.
func _crew(font: Font, crew: Dictionary, top: float, c_edge: Color, c_label: Color, c_title: Color, c_dim: Color, c_friendly: Color, c_warn: Color, c_hostile: Color) -> void:
	var c_elite := Color(1.0, 0.84, 0.35)
	draw_line(Vector2(12.0, top), Vector2(size.x - 12.0, top), c_edge, 1.0)
	draw_string(font, Vector2(12.0, top + 18.0), "CREW", HORIZONTAL_ALIGNMENT_LEFT, -1.0, _scaled_fs(SMALL_SIZE), c_label)
	if crew.is_empty() or not bool(crew.get("known", true)):
		var co_unknown: Dictionary = crew.get("co", {})
		if not co_unknown.is_empty() and bool(co_unknown.get("known", false)):
			_right(font, size.x - 12.0, top + 18.0, "CO known · stations unknown", 210.0, _scaled_fs(CHIP_SIZE), c_elite)
			var u_x := 108.0 if (adm_portrait != null and adm_portrait.visible) else (64.0 if (co_portrait != null and co_portrait.visible) else 14.0)
			var co_u_line := "CO: %s" % str(co_unknown.get("label", ""))
			draw_string(font, Vector2(u_x, top + 40.0), co_u_line, HORIZONTAL_ALIGNMENT_LEFT, size.x - u_x - 12.0, _scaled_fs(CHIP_SIZE), c_elite)
			draw_string(font, Vector2(u_x, top + 56.0), str(co_unknown.get("personality", "")), HORIZONTAL_ALIGNMENT_LEFT, size.x - u_x - 12.0, _scaled_fs(CHIP_SIZE), c_label)
			var co_u_tip := str(co_unknown.get("tooltip", ""))
			if co_u_tip != "":
				_tooltips.append({"rect": Rect2(u_x, top + 24.0, size.x - u_x - 12.0, 38.0), "text": co_u_tip})
		else:
			_right(font, size.x - 12.0, top + 18.0, "unknown", 160.0, _scaled_fs(SMALL_SIZE), c_dim)
		return
	# Alert and stamina.
	var stamina := clampf(float(crew.get("stamina", 100.0)), 0.0, 100.0)
	var bar_color := c_friendly
	if stamina <= 0.0:
		bar_color = c_hostile
	elif stamina < 25.0:
		bar_color = c_warn
	var alert_text := "%s  %d%%" % [str(crew.get("alert", "")), roundi(stamina)]
	if bool(crew.get("worn", false)):
		alert_text += "  WORN OUT"
	_right(font, size.x - 12.0, top + 18.0, alert_text, 200.0, _scaled_fs(SMALL_SIZE), bar_color)
	var bar := Rect2(60.0, top + 10.0, 90.0, 7.0)
	draw_rect(bar, BAR_TRACK)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * stamina / 100.0, bar.size.y)), bar_color)
	# Character / Commanding Officer row (gold accent; hover portrait for full 160x200 Dossier Card).
	var co: Dictionary = crew.get("co", {})
	var has_port := (co_portrait != null and co_portrait.visible)
	var has_adm_p := (adm_portrait != null and adm_portrait.visible)
	var text_x := 108.0 if has_adm_p else (64.0 if has_port else 14.0)
	var co_y := top + (40.0 if has_port else 36.0)
	if not co.is_empty():
		var is_rare := bool(co.get("rare", false))
		var co_cas := str(co.get("casualty", ""))
		var prefix := "* " if is_rare else ""
		var co_col := c_hostile if co_cas != "" else (c_elite if is_rare else c_title)
		var co_text := "%s%s" % [prefix, str(co.get("label", ""))] if has_port else "%sCO: %s · %s" % [prefix, str(co.get("label", "")), str(co.get("personality", ""))]
		if co_cas != "":
			co_text += " (%s)" % co_cas.to_upper()
		draw_string(font, Vector2(text_x, co_y), co_text, HORIZONTAL_ALIGNMENT_LEFT, size.x - text_x - 12.0, _scaled_fs(CHIP_SIZE), co_col)
		if has_port:
			draw_string(font, Vector2(text_x, co_y + 15.0), "%s · hover portrait for dossier" % str(co.get("personality", "")), HORIZONTAL_ALIGNMENT_LEFT, size.x - text_x - 12.0, 10, c_label)
			var adm_d: Dictionary = co.get("admiral", {}) if typeof(co.get("admiral", {})) == TYPE_DICTIONARY else {}
			if not adm_d.is_empty():
				draw_string(font, Vector2(text_x, co_y + 29.0), "Flag: %s" % str(adm_d.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, size.x - text_x - 12.0, 10, c_elite)
		var co_tip := str(co.get("tooltip", ""))
		if co_tip != "":
			_tooltips.append({"rect": Rect2(text_x, top + 24.0, size.x - text_x - 12.0, 48.0 if has_port else 20.0), "text": co_tip})
	# Officer station pips (with Officer trait dot badge + casualty marker + hover tooltip).
	var officers: Array = crew.get("officers", [])
	var pip_x := 14.0
	var pip_step := (size.x - 28.0) / maxf(1.0, float(officers.size()))
	var pip_top := top + (90.0 if has_port else 46.0)
	for officer in officers:
		var grade := str(officer.get("grade", "AVG"))
		var color: Color = GRADE_COLORS.get(grade, GRADE_COLORS["AVG"])
		var centre := pip_x + pip_step / 2.0
		var pip := Rect2(centre - 14.0, pip_top, 28.0, 10.0)
		draw_rect(pip, Color(color.r, color.g, color.b, 0.85))
		var cas := str(officer.get("casualty", ""))
		if cas != "":
			draw_line(pip.position, pip.end, c_hostile, 2.0)
			draw_rect(pip, c_hostile, false, 1.0)
		var has_good_t := bool(officer.get("has_good_trait", false))
		var has_bad_t := bool(officer.get("has_bad_trait", false))
		if has_good_t:
			draw_circle(Vector2(pip.end.x + 2.0, pip.position.y + 1.0), 3.0, c_elite)
		elif has_bad_t:
			draw_circle(Vector2(pip.end.x + 2.0, pip.position.y + 1.0), 3.0, c_hostile)
		var mark := str({"POOR": "-", "VETERAN": "+", "ELITE": "++"}.get(grade, ""))
		var role_text := str(officer.get("role", "")) + mark
		var tw := font.get_string_size(role_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _scaled_fs(CHIP_SIZE)).x
		draw_string(font, Vector2(centre - tw / 2.0, pip_top + 23.0), role_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _scaled_fs(CHIP_SIZE), c_hostile if cas != "" else color)
		var otip := str(officer.get("tooltip", ""))
		if otip != "":
			_tooltips.append({"rect": Rect2(pip_x, pip_top - 4.0, pip_step, 34.0), "text": otip})
		pip_x += pip_step
	# Crew (C·) and Ship Hull (H·) traits as distinct tagged chips with full hover tooltips.
	var trait_chips: Array = []
	for t in crew.get("traits", []):
		var scope := str(t.get("scope", "crew"))
		var good := bool(t.get("good", true))
		var tag_prefix := "H· " if scope == "ship" else "C· "
		var chip_kind := ("info" if good else "warn") if scope == "ship" else ("good" if good else "warn")
		trait_chips.append({"text": tag_prefix + str(t.get("name", "")), "kind": chip_kind, "tooltip": str(t.get("tooltip", ""))})
	var traits_y := pip_top + 36.0
	if trait_chips.is_empty():
		draw_string(font, Vector2(14.0, traits_y + 14.0), "no crew or hull traits yet  (hover stations for details)", HORIZONTAL_ALIGNMENT_LEFT, -1.0, _scaled_fs(CHIP_SIZE), c_dim)
	else:
		_chips(font, trait_chips, Vector2(14.0, traits_y), size.x - 26.0)


# Draws text ending at right_edge. Right alignment needs an explicit width; with -1 it just starts at the anchor.
func _right(font: Font, right_edge: float, y: float, text: String, width: float, font_size: int, color: Color) -> void:
	draw_string(font, Vector2(right_edge - width, y), text, HORIZONTAL_ALIGNMENT_RIGHT, width, font_size, color)


func _section(font: Font, divider_y: float, title_y: float, title: String, detail: String, c_edge: Color, c_label: Color, c_title: Color) -> void:
	draw_line(Vector2(12.0, divider_y), Vector2(size.x - 12.0, divider_y), c_edge, 1.0)
	draw_string(font, Vector2(12.0, title_y), title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _scaled_fs(SMALL_SIZE), c_label)
	_right(font, size.x - 12.0, title_y, detail, 160.0, _scaled_fs(SMALL_SIZE), c_title)


func _draw_pod_bar(font: Font, intel: String, top: float, c_friendly: Color, c_warn: Color, c_hostile: Color, c_dim: Color) -> void:
	var pmax: int = maxi(1, int(data.get("pods_max", 0)))
	var pleft: int = clampi(int(data.get("pods_left", 0)), 0, pmax)
	var rrate: int = maxi(0, int(data.get("pod_roll_rate", 0)))
	var rmax: int = maxi(rrate, int(data.get("pod_roll_rate_max", rrate)))
	var pill := Rect2(12.0, top, size.x - 24.0, 26.0)
	var frac: float = clampf(float(pleft) / float(pmax), 0.0, 1.0) if intel == "full" else 0.0
	var bar_col: Color = c_friendly if (rrate > 0 and frac > 0.2) else (c_warn if pleft > 0 else c_hostile)
	draw_rect(pill, Color(0.05, 0.14, 0.20, 0.88))
	if frac > 0.0:
		draw_rect(Rect2(pill.position.x + 1.0, pill.position.y + 1.0, (pill.size.x - 2.0) * frac, pill.size.y - 2.0), Color(bar_col.r, bar_col.g, bar_col.b, 0.22))
	draw_rect(pill, Color(bar_col.r, bar_col.g, bar_col.b, 0.78), false, 1.2)
	var dmg_n: int = int(data.get("pod_bays_damaged", 0))
	var text_str: String
	if intel == "full":
		var rate_str := "%d/%d/cyc" % [rrate, rmax] if dmg_n > 0 else "%d/cyc" % rrate
		text_str = "PODS: %d / %d  (roll %s · 10 msl/pod)" % [pleft, pmax, rate_str]
	elif intel == "class":
		text_str = "PODS: class %d  (roll %d/cyc · 10 msl/pod)" % [pmax, rmax]
	else:
		text_str = "PODS: unknown"
	draw_string(font, Vector2(pill.position.x + 8.0, pill.position.y + 18.0), text_str, HORIZONTAL_ALIGNMENT_LEFT, pill.size.x - 16.0, _scaled_fs(SMALL_SIZE), bar_col if intel == "full" else c_dim)
	var tip: String = "Missile Pods: %d / %d remaining (%d missiles total at 10 msl/pod).\nDeploy rate: %d / %d pods per cycle (%d msl/cyc)%s." % [
		pleft, pmax, pleft * 10, rrate, rmax, rrate * 10, (" (%d pod bay%s damaged)" % [dmg_n, "" if dmg_n == 1 else "s"]) if dmg_n > 0 else ""
	]
	_tooltips.append({"rect": pill, "text": tip})


func _draw_lac_bar(font: Font, intel: String, top: float, c_good: Color, c_warn: Color, c_hostile: Color, c_dim: Color) -> void:
	var bmax: int = maxi(1, int(data.get("lac_bays_max", 6)))
	var bemb: int = clampi(int(data.get("lac_embarked_cnt", 0)), 0, bmax)
	var bdep: int = maxi(0, int(data.get("lac_deployed_cnt", 0)))
	var lrate: int = maxi(0, int(data.get("lac_launch_rate", 0)))
	var lmax: int = maxi(lrate, int(data.get("lac_launch_rate_max", lrate)))
	var dmg_n: int = int(data.get("lac_bays_damaged", 0))
	var pill := Rect2(12.0, top, size.x - 24.0, 26.0)
	var frac: float = clampf(float(bemb) / float(bmax), 0.0, 1.0) if intel == "full" else 0.0
	var bar_col: Color = c_good if (lrate > 0 and (bemb > 0 or bdep > 0)) else (c_warn if bemb > 0 else c_hostile)
	draw_rect(pill, Color(0.04, 0.14, 0.12, 0.88))
	if frac > 0.0:
		draw_rect(Rect2(pill.position.x + 1.0, pill.position.y + 1.0, (pill.size.x - 2.0) * frac, pill.size.y - 2.0), Color(bar_col.r, bar_col.g, bar_col.b, 0.22))
	draw_rect(pill, Color(bar_col.r, bar_col.g, bar_col.b, 0.78), false, 1.2)
	var text_str: String
	if intel == "full":
		var doc_short := "RTB" if bool(data.get("lac_rtb", false)) else ("CAP" if str(data.get("lac_doctrine", "cap_screen")) == "cap_screen" else ("STK" if str(data.get("lac_doctrine", "")) == "alpha_strike" else "RCN"))
		text_str = "LAC BAYS: %d/%d emb · %d out [%s] (%d/cyc)" % [bemb, bmax, bdep, doc_short, lrate]
	elif intel == "class":
		text_str = "LAC BAYS: class %d sqns  (launch %d/cyc)" % [bmax, lmax]
	else:
		text_str = "LAC BAYS: unknown"
	draw_string(font, Vector2(pill.position.x + 8.0, pill.position.y + 18.0), text_str, HORIZONTAL_ALIGNMENT_LEFT, pill.size.x - 16.0, _scaled_fs(SMALL_SIZE), bar_col if intel == "full" else c_dim)
	var tip: String = "CLAC Hangar Bays: %d / %d squadrons embarked, %d deployed in space.\nLaunch/Recovery Rate: %d / %d sqns/cycle%s.\nRecover friendly LAC squadrons within 6 hx to rearm ordnance." % [
		bemb, bmax, bdep, lrate, lmax, (" (%d bay hit%s)" % [dmg_n, "" if dmg_n == 1 else "s"]) if dmg_n > 0 else ""
	]
	_tooltips.append({"rect": pill, "text": tip})


func _lamp(font: Font, pos: Vector2, label: String, is_ready: bool, remaining: float, c_friendly: Color, c_warn: Color, c_title: Color) -> void:
	var color := c_friendly if is_ready else c_warn
	draw_circle(pos + Vector2(4.0, -4.0), 4.0, color)
	var text := "%s  ready" % label if is_ready else "%s  %.1f s" % [label, remaining]
	draw_string(font, pos + Vector2(13.0, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, 150.0, _scaled_fs(SMALL_SIZE), c_title)
	var lamp_tip: String
	if label == "ECM":
		lamp_tip = "ECM Jamming Suite: %s\nProvides active electronic countermeasures against incoming missile seekers." % ("Ready to engage" if is_ready else "Cycling — %.1f s remaining" % remaining)
	else:
		lamp_tip = "Countermissile (CM) Launchers: %s\nIntercepts incoming enemy missiles before they reach point-defense laser range." % ("Ready to fire" if is_ready else "Reloading — %.1f s remaining" % remaining)
	_tooltips.append({"rect": Rect2(pos.x - 2.0, pos.y - 14.0, 148.0, 18.0), "text": lamp_tip})


# Build 94: BOARDING section — shows active boarding progress (control bar, Marines vs defenders,
# bridge status, bonus, next round timer), inbound craft, or prize crew vs holdouts on captured ships.
func _boarding(font: Font, binfo: Dictionary, top: float, c_edge: Color, c_label: Color, c_title: Color, c_good: Color, c_hostile: Color) -> void:
	draw_line(Vector2(12.0, top), Vector2(size.x - 12.0, top), c_edge, 1.0)
	draw_string(font, Vector2(12.0, top + 18.0), "BOARDING", HORIZONTAL_ALIGNMENT_LEFT, -1.0, _scaled_fs(SMALL_SIZE), c_label)
	var mode := str(binfo.get("mode", ""))
	var bside := str(binfo.get("side", "friendly"))
	var bar_col := c_good if bside == "friendly" else c_hostile
	if mode == "active":
		var pct := clampf(float(binfo.get("control", 0.0)), 0.0, 100.0)
		var who := "YOUR MARINES" if bside == "friendly" else "ENEMY BOARDERS"
		var bridge_tag := "  BRIDGE" if pct >= 50.0 else ""
		_right(font, size.x - 12.0, top + 18.0, "%s  %d%%%s" % [who, roundi(pct), bridge_tag], 220.0, _scaled_fs(SMALL_SIZE), bar_col)
		var track := Rect2(14.0, top + 27.0, size.x - 28.0, 9.0)
		draw_rect(track, BAR_TRACK)
		draw_rect(Rect2(track.position, Vector2(track.size.x * pct / 100.0, track.size.y)), bar_col)
		# 50% bridge-control tick
		var mid_x := track.position.x + track.size.x * 0.5
		draw_line(Vector2(mid_x, track.position.y - 2.0), Vector2(mid_x, track.position.y + track.size.y + 2.0), c_title, 1.0)
		var inbound_n := int(binfo.get("inbound_craft", 0))
		var inbound_txt := "   (+%d craft en route)" % inbound_n if inbound_n > 0 else ""
		var counts_txt := "Marines: %d   Defenders: ~%d%s" % [int(binfo.get("marines", 0)), int(binfo.get("defenders", 0)), inbound_txt]
		draw_string(font, Vector2(14.0, top + 52.0), counts_txt, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28.0, _scaled_fs(SMALL_SIZE), c_title)
		var bonus_txt := str(binfo.get("bonus", ""))
		var next_s := int(ceil(maxf(0.0, float(binfo.get("next_s", 0.0)))))
		var sub_parts := PackedStringArray()
		if bonus_txt != "":
			sub_parts.append("Bonus: %s" % bonus_txt)
		sub_parts.append("Next round in %ds" % next_s)
		if pct >= 50.0:
			sub_parts.append("Bridge held")
		draw_string(font, Vector2(14.0, top + 72.0), "   ·   ".join(sub_parts), HORIZONTAL_ALIGNMENT_LEFT, size.x - 28.0, _scaled_fs(CHIP_SIZE), c_label)
	elif mode == "captured":
		var cap_by := str(binfo.get("captured_by", "friendly"))
		var cap_col := c_good if cap_by == "friendly" else c_hostile
		_right(font, size.x - 12.0, top + 18.0, "YOUR PRIZE" if cap_by == "friendly" else "ENEMY PRIZE", 200.0, _scaled_fs(SMALL_SIZE), cap_col)
		var track := Rect2(14.0, top + 27.0, size.x - 28.0, 9.0)
		draw_rect(track, cap_col)
		var holdouts := int(binfo.get("holdouts", 0))
		var hold_txt := "Holdouts: ~%d" % holdouts if holdouts > 0 else "No holdouts"
		var counts_txt := "Prize crew: %d Marines   %s" % [int(binfo.get("prize_crew", 0)), hold_txt]
		draw_string(font, Vector2(14.0, top + 52.0), counts_txt, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28.0, _scaled_fs(SMALL_SIZE), c_title)
		var watch_s := int(ceil(maxf(0.0, float(binfo.get("holdout_left", 0.0)))))
		var sub_txt := "Holdout watch: %ds remaining" % watch_s if (watch_s > 0 and holdouts > 0) else "Ship secured"
		draw_string(font, Vector2(14.0, top + 72.0), sub_txt, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28.0, _scaled_fs(CHIP_SIZE), c_label)
	elif mode == "inbound":
		var inbound_n := int(binfo.get("inbound_craft", 0))
		var inbound_m := int(binfo.get("inbound_marines", 0))
		var eta_s := int(ceil(maxf(0.0, float(binfo.get("inbound_eta", 0.0)))))
		var who_in := "FRIENDLY CRAFT" if bside == "friendly" else "ENEMY CRAFT"
		_right(font, size.x - 12.0, top + 18.0, "%s  %d EN ROUTE" % [who_in, inbound_n], 220.0, _scaled_fs(SMALL_SIZE), bar_col)
		draw_string(font, Vector2(14.0, top + 46.0), "%d boarding craft (%d Marines) approaching" % [inbound_n, inbound_m], HORIZONTAL_ALIGNMENT_LEFT, size.x - 28.0, _scaled_fs(SMALL_SIZE), c_title)
		draw_string(font, Vector2(14.0, top + 66.0), "Closest craft arrives in ~%ds" % eta_s, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28.0, _scaled_fs(CHIP_SIZE), c_label)
