# Build 410 (Packet 11): Collapsible Right-Edge 4X Admiralty Outliner.
# Zero-scrollbar live rail: Fleets, Shipyards, Research, Convoys & ONI.
class_name AdmiraltyOutliner
extends PanelContainer

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const CicPagedListType = preload("res://scripts/ui/cic_paged_list.gd")
const BuResType = preload("res://scripts/strategic/bures_system.gd")
const OniSystemType = preload("res://scripts/strategic/oni_system.gd")
const RichTooltipPanelType = preload("res://scripts/ui/rich_tooltip_panel.gd")

signal fleet_clicked(fleet_id: String)
signal system_clicked(sys_id: String)
signal bureau_requested(tab_id: String)
signal collapsed_changed(is_collapsed: bool)

const EXPANDED_WIDTH: float = 248.0
const COLLAPSED_WIDTH: float = 34.0

var is_collapsed: bool = false
var _host_layer: Control
var _root_vb: VBoxContainer
var _hdr_lbl: Label
var _toggle_btn: Button
var _body_vb: VBoxContainer

var _fleets_hdr_row: HBoxContainer
var _fleets_paged: CicPagedListType
var _fleets_count_lbl: Label
var _yards_box: VBoxContainer
var _research_box: VBoxContainer
var _ops_box: VBoxContainer
var _yards_hdr_btn: Button
var _research_hdr_btn: Button
var _ops_hdr_btn: Button


func _init(p_host_layer: Control = null) -> void:
	_host_layer = p_host_layer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", CicThemeType.make_panel_style(true, false, 8.0, 7.0))

	_root_vb = VBoxContainer.new()
	_root_vb.add_theme_constant_override("separation", 6)
	add_child(_root_vb)

	# Header bar
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 4)
	_root_vb.add_child(hdr)

	_toggle_btn = Button.new()
	_toggle_btn.text = "▶"
	_toggle_btn.custom_minimum_size = Vector2(22.0, 22.0)
	_toggle_btn.focus_mode = Control.FOCUS_NONE
	_toggle_btn.tooltip_text = "Collapse or expand the Admiralty Outliner"
	_toggle_btn.add_theme_font_size_override("font_size", 11)
	_toggle_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", false))
	_toggle_btn.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", false))
	_toggle_btn.pressed.connect(func() -> void:
		set_collapsed(not is_collapsed)
	)
	hdr.add_child(_toggle_btn)

	_hdr_lbl = Label.new()
	_hdr_lbl.text = "ADMIRALTY OUTLINER"
	_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hdr_lbl.add_theme_font_size_override("font_size", 11)
	_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	CicThemeType.apply_bold(_hdr_lbl)
	hdr.add_child(_hdr_lbl)

	_body_vb = VBoxContainer.new()
	_body_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_vb.add_theme_constant_override("separation", 6)
	_root_vb.add_child(_body_vb)

	# Section 1: FLEETS (paged, 4 per page -> zero scrollbars)
	_fleets_hdr_row = HBoxContainer.new()
	_fleets_hdr_row.add_theme_constant_override("separation", 4)
	_body_vb.add_child(_fleets_hdr_row)

	_fleets_count_lbl = Label.new()
	_fleets_count_lbl.text = "FLEETS"
	_fleets_count_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fleets_count_lbl.add_theme_font_size_override("font_size", 10)
	_fleets_count_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
	CicThemeType.apply_bold(_fleets_count_lbl)
	_fleets_hdr_row.add_child(_fleets_count_lbl)

	_fleets_paged = CicPagedListType.new(4, 1, 3)
	_fleets_paged.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_fleets_paged.attach_pager_to(_fleets_hdr_row)
	_body_vb.add_child(_fleets_paged)

	_body_vb.add_child(HSeparator.new())

	# Section 2: SHIPYARDS
	_yards_hdr_btn = _make_section_header("SHIPYARDS (BuShips)", "buships")
	_body_vb.add_child(_yards_hdr_btn)
	_yards_box = VBoxContainer.new()
	_yards_box.add_theme_constant_override("separation", 3)
	_body_vb.add_child(_yards_box)

	_body_vb.add_child(HSeparator.new())

	# Section 3: RESEARCH
	_research_hdr_btn = _make_section_header("RESEARCH (BuRes)", "bures")
	_body_vb.add_child(_research_hdr_btn)
	_research_box = VBoxContainer.new()
	_research_box.add_theme_constant_override("separation", 3)
	_body_vb.add_child(_research_box)

	_body_vb.add_child(HSeparator.new())

	# Section 4: CONVOYS & ONI
	_ops_hdr_btn = _make_section_header("CONVOYS & ONI", "oni")
	_body_vb.add_child(_ops_hdr_btn)
	_ops_box = VBoxContainer.new()
	_ops_box.add_theme_constant_override("separation", 3)
	_body_vb.add_child(_ops_box)

	if _host_layer != null:
		RichTooltipPanelType.attach_to(_yards_hdr_btn, _host_layer, "BuShips Slipways", "CONSTRUCTION", "Tracks active warship construction across your star systems. Click to open [term:buships].")
		RichTooltipPanelType.attach_to(_research_hdr_btn, _host_layer, "BuRes Research", "R&D", "Live [term:bures] funding and breakthrough progress across propulsion, missiles, defenses, and sensors.")
		RichTooltipPanelType.attach_to(_ops_hdr_btn, _host_layer, "Convoys & ONI", "LOGISTICS / INTEL", "Active [term:bulog] trade convoys and [term:oni] intelligence operations.")


func _make_section_header(text: String, tab_id: String) -> Button:
	var b := Button.new()
	b.text = text + " ↗"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0.0, 20.0)
	b.add_theme_font_size_override("font_size", 10)
	b.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
	CicThemeType.apply_bold(b)
	b.pressed.connect(func() -> void: bureau_requested.emit(tab_id))
	return b


func set_collapsed(v: bool) -> void:
	is_collapsed = v
	if _body_vb != null:
		_body_vb.visible = not is_collapsed
	if _hdr_lbl != null:
		_hdr_lbl.visible = not is_collapsed
	if _toggle_btn != null:
		_toggle_btn.text = "◀" if is_collapsed else "▶"
	collapsed_changed.emit(is_collapsed)


func get_desired_width() -> float:
	return COLLAPSED_WIDTH if is_collapsed else EXPANDED_WIDTH


func refresh_from_state(state: RefCounted, selected_fleet_id: String = "") -> void:
	if state == null or _fleets_paged == null:
		return
	var p_fac: String = str(state.player_faction)

	# 1. Fleets
	var prev_page: int = _fleets_paged.page_idx
	for ch in _fleets_paged.content_box.get_children():
		_fleets_paged.content_box.remove_child(ch)
		ch.queue_free()

	var player_fleets: Array = []
	for fid_raw in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid_raw] as Dictionary
		if str(flt.get("faction", "")) == p_fac:
			player_fleets.append(flt)
	player_fleets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("name", "")) < str(b.get("name", ""))
	)
	_fleets_count_lbl.text = "FLEETS (%d)" % player_fleets.size()

	if player_fleets.is_empty():
		_fleets_paged.content_box.add_child(_make_muted_lbl("No active fleets"))
	else:
		for flt_raw in player_fleets:
			var flt: Dictionary = flt_raw as Dictionary
			var fid: String = str(flt.get("id", ""))
			var fname: String = str(flt.get("name", fid))
			var ships_n: int = (flt.get("ships", []) as Array).size()
			var t_to: String = str(flt.get("transit_to", ""))
			var loc_txt: String = ""
			if t_to != "":
				var t_days: float = maxf(0.1, float(flt.get("transit_days", 1.0)))
				var t_prog: float = clampf(float(flt.get("transit_progress", 0.0)), 0.0, 1.0)
				var eta_d: int = maxi(1, ceili(t_days * (1.0 - t_prog)))
				var dst_name: String = str((state.systems.get(t_to, {}) as Dictionary).get("name", t_to))
				loc_txt = "→ %s (%dd)" % [dst_name, eta_d]
			else:
				var sid: String = str(flt.get("system_id", ""))
				loc_txt = str((state.systems.get(sid, {}) as Dictionary).get("name", sid))
			var is_sel: bool = (fid == selected_fleet_id)
			var btn := _make_row_btn("%s (%d) · %s" % [fname, ships_n, loc_txt], is_sel, CicThemeType.token("accent_primary") if is_sel else CicThemeType.token("text_main"))
			btn.tooltip_text = "Click to select & focus %s (%d ships, %s)" % [fname, ships_n, loc_txt]
			btn.pressed.connect(func() -> void: fleet_clicked.emit(fid))
			_fleets_paged.content_box.add_child(btn)
	_fleets_paged.page_idx = prev_page
	_fleets_paged.sync_pages()

	# 2. Shipyards (top 3 active keels)
	for ch in _yards_box.get_children():
		_yards_box.remove_child(ch)
		ch.queue_free()
	var active_builds: Array = []
	var yard_count: int = 0
	for sid_raw in state.systems.keys():
		var sd: Dictionary = state.systems[sid_raw] as Dictionary
		if str(sd.get("owner", "")) != p_fac or not bool(sd.get("shipyard", false)):
			continue
		yard_count += 1
		var bq: Array = sd.get("build_queue", []) as Array
		if not bq.is_empty():
			var job: Dictionary = bq[0] as Dictionary
			var d_done: float = float(job.get("days_done", 0.0))
			var d_tot: float = maxf(1.0, float(job.get("days_total", 30.0)))
			var pct: int = clampi(int(round(100.0 * d_done / d_tot)), 0, 100)
			var cls_lbl: String = str(state.class_label_for(str(job.get("class_id", ""))))
			active_builds.append({
				"sid": str(sid_raw),
				"sys_name": str(sd.get("name", sid_raw)),
				"cls": cls_lbl,
				"pct": pct,
				"rem": maxi(1, ceili(d_tot - d_done)),
			})
	if active_builds.is_empty():
		var idle_btn := _make_row_btn("%d shipyard%s idle — Queue Keel" % [yard_count, "" if yard_count == 1 else "s"], false, CicThemeType.token("warn"))
		idle_btn.pressed.connect(func() -> void: bureau_requested.emit("buships"))
		_yards_box.add_child(idle_btn)
	else:
		for i in range(mini(3, active_builds.size())):
			var b: Dictionary = active_builds[i] as Dictionary
			var sid_b: String = str(b["sid"])
			var row_b := _make_row_btn("%s · %s (%d%% · %dd)" % [str(b["cls"]), str(b["sys_name"]), int(b["pct"]), int(b["rem"])], false, CicThemeType.token("good"))
			row_b.pressed.connect(func() -> void: system_clicked.emit(sid_b))
			_yards_box.add_child(row_b)
		if active_builds.size() > 3:
			_yards_box.add_child(_make_muted_lbl("+%d more slipways active" % (active_builds.size() - 3)))

	# 3. Research (BuRes)
	for ch in _research_box.get_children():
		_research_box.remove_child(ch)
		ch.queue_free()
	var emp: Dictionary = state.empires.get(p_fac, {}) as Dictionary
	var bures: Dictionary = emp.get("bures", {}) as Dictionary
	var rd_pct: int = int(round(float(bures.get("rd_budget_pct", 0.0))))
	var stalled: bool = bool(bures.get("stalled", false))
	var status_c: Color = CicThemeType.token("alert") if stalled else CicThemeType.token("accent_primary")
	var rd_btn := _make_row_btn("R&D Budget: %d%%%s" % [rd_pct, " · STALLED" if stalled else ""], false, status_c)
	rd_btn.pressed.connect(func() -> void: bureau_requested.emit("bures"))
	_research_box.add_child(rd_btn)

	var alloc: Dictionary = bures.get("alloc", {}) as Dictionary
	var levels: Dictionary = bures.get("levels", {}) as Dictionary
	var invested: Dictionary = bures.get("invested", {}) as Dictionary
	var field_rows: Array = []
	for f_id in BuResType.FIELD_ORDER:
		var a_val: float = float(alloc.get(f_id, 0.0))
		field_rows.append({"id": f_id, "alloc": a_val, "lv": int(levels.get(f_id, 0)), "inv": float(invested.get(f_id, 0.0))})
	field_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["alloc"]) > float(b["alloc"]))
	for fi in range(mini(2, field_rows.size())):
		var fr: Dictionary = field_rows[fi] as Dictionary
		var fid_r: String = str(fr["id"])
		var fdef: Dictionary = BuResType.FIELD_DEFS.get(fid_r, {}) as Dictionary
		var short_n: String = str(fdef.get("short", fid_r.capitalize()))
		var band: String = str(BuResType.progress_band(float(fr["inv"]), int(fr["lv"]), float(fr["alloc"]), 1.0))
		_research_box.add_child(_make_muted_lbl("  %s Lv.%d (%d%% · %s)" % [short_n, int(fr["lv"]), int(round(float(fr["alloc"]))), band]))

	# 4. Convoys & ONI
	for ch in _ops_box.get_children():
		_ops_box.remove_child(ch)
		ch.queue_free()
	var convoy_cnt: int = 0
	for cid_raw in state.convoys.keys():
		var cd: Dictionary = state.convoys[cid_raw] as Dictionary
		if str(cd.get("faction", "")) == p_fac:
			convoy_cnt += 1
	var conv_btn := _make_row_btn("Convoys: %d active in transit" % convoy_cnt, false, CicThemeType.token("text_main"))
	conv_btn.pressed.connect(func() -> void: bureau_requested.emit("bulog"))
	_ops_box.add_child(conv_btn)

	var oni: Dictionary = OniSystemType.ensure_oni(state)
	var staged_n: int = (oni.get("staged_ops", []) as Array).size()
	var unread: bool = bool(oni.get("dossier_unread", false))
	var oni_txt: String = "ONI: %d staged op%s%s" % [staged_n, "" if staged_n == 1 else "s", " · NEW DOSSIER" if unread else ""]
	var oni_btn := _make_row_btn(oni_txt, unread, CicThemeType.token("accent_secondary") if unread else CicThemeType.token("text_muted"))
	oni_btn.pressed.connect(func() -> void: bureau_requested.emit("oni"))
	_ops_box.add_child(oni_btn)


func _make_row_btn(text: String, highlighted: bool, col: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0.0, 22.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 11)
	b.add_theme_color_override("font_color", col)
	b.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", highlighted))
	b.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", highlighted))
	return b


func _make_muted_lbl(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.clip_text = true
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	return l


func refresh_cic_theme() -> void:
	add_theme_stylebox_override("panel", CicThemeType.make_panel_style(true, false, 8.0, 7.0))
	if _hdr_lbl != null:
		_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	if _fleets_count_lbl != null:
		_fleets_count_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
	for b in [_yards_hdr_btn, _research_hdr_btn, _ops_hdr_btn]:
		if b != null:
			(b as Button).add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
