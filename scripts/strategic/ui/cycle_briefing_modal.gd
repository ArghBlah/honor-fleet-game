# Build 212: Zero-Scroll End-of-Cycle Admiralty Briefing Modal (WEGO Phase 1).
# Displays batched cycle dispatches, live Admiralty Desk cues, and next-cycle launch actions.
class_name CycleBriefingModal
extends Control

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const MilspecPanelType = preload("res://scripts/ui/milspec_panel.gd")
const CicPagedListType = preload("res://scripts/ui/cic_paged_list.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const GalacticEventsType = preload("res://scripts/strategic/galactic_events.gd")
const FlashpointOpsType = preload("res://scripts/strategic/flashpoint_ops.gd")
const OniSystemType = preload("res://scripts/strategic/oni_system.gd")
const CommandCycleType = preload("res://scripts/strategic/command_cycle.gd")

signal closed()
signal focus_system_requested(sys_id: String)
signal open_bureau_requested(tab_id: String)
signal open_galactic_event_requested()
signal open_flashpoint_requested()
signal execute_cycle_requested(days: float)

const FILTER_TABS := [
	{"id": "all", "label": "All"},
	{"id": "combat", "label": "Combat & Threats"},
	{"id": "intel", "label": "Intel & Tech"},
	{"id": "politics", "label": "Diplo & Politics"},
	{"id": "logistics", "label": "Yards & Logistics"},
]

var _state: StrategicStateType
var _briefing: Dictionary = {}
var _active_filter: String = "all"
var _expanded_key: String = ""

var _panel: MilspecPanelType
var _title_lbl: Label
var _dates_lbl: Label
var _close_btn: Button
var _desk_strip: HBoxContainer
var _filter_row: HBoxContainer
var _filter_btns: Dictionary = {}
var _pager_host: HBoxContainer
var _paged_list: CicPagedListType
var _empty_lbl: Label
var _review_btn: Button
var _exec_10d_btn: Button
var _exec_30d_btn: Button


func _init() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_build_ui()
	refresh_cic_theme()


func _build_ui() -> void:
	_panel = MilspecPanelType.new(true, true, 16.0, 14.0)
	_panel.bracket_length = 9.0
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -430.0
	_panel.offset_right = 430.0
	_panel.offset_top = -280.0
	_panel.offset_bottom = 280.0
	add_child(_panel)

	var root_v := VBoxContainer.new()
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 8)
	_panel.add_child(root_v)

	# Header Row
	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 10)
	root_v.add_child(hdr_row)

	_title_lbl = Label.new()
	_title_lbl.text = "ADMIRALTY CYCLE BRIEFING"
	_title_lbl.add_theme_font_size_override("font_size", 16)
	hdr_row.add_child(_title_lbl)

	var hdr_sp := Control.new()
	hdr_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(hdr_sp)

	_dates_lbl = Label.new()
	_dates_lbl.text = ""
	_dates_lbl.add_theme_font_size_override("font_size", 12)
	hdr_row.add_child(_dates_lbl)

	_close_btn = Button.new()
	_close_btn.text = "✕"
	_close_btn.custom_minimum_size = Vector2(28.0, 26.0)
	_close_btn.tooltip_text = "Close Briefing & Review Map"
	_close_btn.pressed.connect(close_briefing)
	hdr_row.add_child(_close_btn)

	# Actionable Admiralty Desk Strip (shown when Galactic Event / Flashpoint / ONI Dossier / Diplo Inbox pending)
	_desk_strip = HBoxContainer.new()
	_desk_strip.add_theme_constant_override("separation", 6)
	_desk_strip.visible = false
	root_v.add_child(_desk_strip)

	# Filter Tabs + External Pager Row
	_pager_host = HBoxContainer.new()
	_pager_host.add_theme_constant_override("separation", 6)
	root_v.add_child(_pager_host)

	_filter_row = HBoxContainer.new()
	_filter_row.add_theme_constant_override("separation", 6)
	_filter_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pager_host.add_child(_filter_row)

	for tdef in FILTER_TABS:
		var td: Dictionary = tdef
		var tid: String = str(td["id"])
		var btn := Button.new()
		btn.text = str(td["label"])
		btn.add_theme_font_size_override("font_size", 11)
		btn.pressed.connect(func() -> void:
			_active_filter = tid
			_expanded_key = ""
			_rebuild_list()
		)
		_filter_row.add_child(btn)
		_filter_btns[tid] = btn

	# Paginated Dispatch Body (zero ScrollContainer)
	_paged_list = CicPagedListType.new(7, 1, 5)
	_paged_list.attach_pager_to(_pager_host)
	root_v.add_child(_paged_list)

	_empty_lbl = Label.new()
	_empty_lbl.text = "All sectors quiet — patrols, convoys, and shipyards operated normally."
	_empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_empty_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_empty_lbl.visible = false
	root_v.add_child(_empty_lbl)

	# Footer Row
	var foot_row := HBoxContainer.new()
	foot_row.add_theme_constant_override("separation", 10)
	root_v.add_child(foot_row)

	_review_btn = Button.new()
	_review_btn.text = "Review Map & Bureaus"
	_review_btn.custom_minimum_size = Vector2(180.0, 30.0)
	_review_btn.tooltip_text = "Close briefing and stay paused at your Admiralty Planning Desk."
	_review_btn.pressed.connect(close_briefing)
	foot_row.add_child(_review_btn)

	var foot_sp := Control.new()
	foot_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_row.add_child(foot_sp)

	_exec_10d_btn = Button.new()
	_exec_10d_btn.text = "Execute Next 10d →"
	_exec_10d_btn.custom_minimum_size = Vector2(165.0, 30.0)
	_exec_10d_btn.tooltip_text = "Launch the next 10-Day Admiralty Command Cycle."
	_exec_10d_btn.pressed.connect(func() -> void:
		_mark_briefing_seen()
		visible = false
		execute_cycle_requested.emit(CommandCycleType.CYCLE_SHORT_DAYS)
	)
	foot_row.add_child(_exec_10d_btn)

	_exec_30d_btn = Button.new()
	_exec_30d_btn.text = "Execute 1 Month →"
	_exec_30d_btn.custom_minimum_size = Vector2(165.0, 30.0)
	_exec_30d_btn.tooltip_text = "Launch a 30-Day Cruise Cycle (auto-halts on battles or Red Alerts)."
	_exec_30d_btn.pressed.connect(func() -> void:
		_mark_briefing_seen()
		visible = false
		execute_cycle_requested.emit(CommandCycleType.CYCLE_MONTH_DAYS)
	)
	foot_row.add_child(_exec_30d_btn)


func _mark_briefing_seen() -> void:
	if _state != null:
		var cc: Dictionary = CommandCycleType.ensure_state(_state)
		cc["briefing_pending"] = false


func _resize_to_viewport() -> void:
	if _panel == null or get_viewport() == null:
		return
	var vpsz: Vector2 = get_viewport_rect().size
	if vpsz.x < 100.0 or vpsz.y < 100.0:
		return
	var w: float = minf(880.0, vpsz.x - 48.0)
	var h: float = minf(600.0, vpsz.y - 72.0)
	_panel.offset_left = -w * 0.5
	_panel.offset_right = w * 0.5
	_panel.offset_top = -h * 0.5
	_panel.offset_bottom = h * 0.5


func _row_key(d: Dictionary, idx: int) -> String:
	return "%d|%s|%s|%s" % [idx, str(d.get("category", "")), str(d.get("date", "")), str(d.get("title", ""))]


func _sync_page_capacity(has_expanded: bool = false) -> void:
	if _paged_list == null or _panel == null:
		return
	var sc: float = GameSettingsType.text_scale()
	var panel_h: float = maxf(360.0, _panel.offset_bottom - _panel.offset_top)
	var desk_h: float = (34.0 * sc) if (_desk_strip != null and _desk_strip.visible) else 0.0
	var chrome_h: float = (132.0 * sc) + desk_h + 24.0
	var avail_h: float = maxf(180.0, panel_h - chrome_h)
	var row_h: float = maxf(30.0, roundf(32.0 * sc)) + 5.0
	var fit_rows: int = clampi(int(floor(avail_h / row_h)), 5, 14)
	if has_expanded and fit_rows > 5:
		fit_rows -= 2 if panel_h < 520.0 else 1
	_paged_list.items_per_page = maxi(5, fit_rows)


func open_briefing(st: StrategicStateType, briefing: Dictionary) -> void:
	_state = st
	_briefing = briefing.duplicate(true) if not briefing.is_empty() else {}
	if _briefing.is_empty() and st != null:
		var cc: Dictionary = CommandCycleType.ensure_state(st)
		var last_b = cc.get("last_briefing", {})
		if typeof(last_b) == TYPE_DICTIONARY:
			_briefing = (last_b as Dictionary).duplicate(true)
	_active_filter = "all"
	_expanded_key = ""
	_mark_briefing_seen()
	_resize_to_viewport()
	_populate()
	visible = true


func close_briefing() -> void:
	_mark_briefing_seen()
	if visible:
		visible = false
		closed.emit()


func _populate() -> void:
	if _title_lbl == null:
		return
	var cyc_n: int = int(_briefing.get("cycle_number", 1))
	var s_dt: String = str(_briefing.get("start_date", ""))
	var e_dt: String = str(_briefing.get("end_date", ""))
	var elapsed: float = float(_briefing.get("days_elapsed", 0.0))
	_title_lbl.text = "ADMIRALTY CYCLE BRIEFING — CYCLE #%d" % cyc_n
	if s_dt != "" and e_dt != "":
		_dates_lbl.text = "%s → %s  (%.0fd)" % [s_dt, e_dt, maxf(1.0, roundf(elapsed))]
	elif _state != null:
		_dates_lbl.text = _state.date_string()
	else:
		_dates_lbl.text = ""
	_rebuild_desk_strip()
	_sync_page_capacity()
	_rebuild_list()
	refresh_cic_theme()


func _rebuild_desk_strip() -> void:
	if _desk_strip == null:
		return
	CicWidgetsType.clear_children(_desk_strip)
	if _state == null:
		_desk_strip.visible = false
		return
	var has_any := false
	var warn_c: Color = Color(1.0, 0.82, 0.36)
	var intel_c: Color = Color(0.95, 0.58, 0.88)
	var diplo_c: Color = Color(0.55, 0.94, 0.78)
	var flash_c: Color = Color(1.0, 0.56, 0.32)

	if GalacticEventsType.has_pending_decision(_state):
		has_any = true
		var ge_btn := Button.new()
		ge_btn.text = "✦ Galactic Event Decision"
		ge_btn.add_theme_font_size_override("font_size", 11)
		ge_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
		ge_btn.add_theme_color_override("font_color", warn_c)
		ge_btn.pressed.connect(func() -> void:
			close_briefing()
			open_galactic_event_requested.emit()
		)
		_desk_strip.add_child(ge_btn)

	if FlashpointOpsType.has_active_flashpoint(_state):
		has_any = true
		var fp: Dictionary = FlashpointOpsType.active_flashpoint(_state)
		var fp_btn := Button.new()
		fp_btn.text = "⚡ Flashpoint: %s" % str(fp.get("title", "Action"))
		fp_btn.add_theme_font_size_override("font_size", 11)
		fp_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
		fp_btn.add_theme_color_override("font_color", flash_c)
		fp_btn.pressed.connect(func() -> void:
			close_briefing()
			open_flashpoint_requested.emit()
		)
		_desk_strip.add_child(fp_btn)

	var oni_d: Dictionary = OniSystemType.ensure_oni(_state)
	if bool(oni_d.get("dossier_unread", false)):
		has_any = true
		var oni_btn := Button.new()
		oni_btn.text = "◎ Unread ONI Dossier"
		oni_btn.add_theme_font_size_override("font_size", 11)
		oni_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
		oni_btn.add_theme_color_override("font_color", intel_c)
		oni_btn.pressed.connect(func() -> void:
			close_briefing()
			open_bureau_requested.emit("oni")
		)
		_desk_strip.add_child(oni_btn)

	var diplo_n: int = _state.diplomatic_inbox.size()
	if diplo_n > 0:
		has_any = true
		var dip_btn := Button.new()
		dip_btn.text = "⚖ Diplomatic Offers (%d)" % diplo_n
		dip_btn.add_theme_font_size_override("font_size", 11)
		dip_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
		dip_btn.add_theme_color_override("font_color", diplo_c)
		dip_btn.pressed.connect(func() -> void:
			close_briefing()
			open_bureau_requested.emit("diplomacy")
		)
		_desk_strip.add_child(dip_btn)

	_desk_strip.visible = has_any


func _matches_filter(item_cat: String, filter_id: String) -> bool:
	if filter_id == "all":
		return true
	if filter_id == "combat":
		return item_cat == "combat"
	if filter_id == "intel":
		return item_cat == "intel" or item_cat == "research"
	if filter_id == "politics":
		return item_cat == "diplomacy" or item_cat == "politics"
	if filter_id == "logistics":
		return item_cat == "logistics"
	return true


func _category_color(cat: String, sev: String) -> Color:
	if sev == "alert":
		return CicThemeType.token("danger")
	match cat:
		"combat":
			return Color(1.0, 0.48, 0.42)
		"research":
			return Color(0.68, 0.88, 1.0)
		"intel":
			return Color(0.95, 0.58, 0.88)
		"diplomacy":
			return Color(0.55, 0.94, 0.78)
		"politics":
			return Color(1.0, 0.82, 0.44)
		"logistics":
			return Color(0.58, 0.96, 0.68)
	return CicThemeType.token("accent_primary")


func _category_tag(cat: String) -> String:
	match cat:
		"combat":
			return "OPS"
		"research":
			return "RES"
		"intel":
			return "ONI"
		"diplomacy":
			return "DIP"
		"politics":
			return "POL"
		"logistics":
			return "LOG"
	return "CIC"


func _rebuild_list(preserve_page: bool = false) -> void:
	if _paged_list == null or _paged_list.content_box == null:
		return
	var saved_page: int = _paged_list.page_idx
	_sync_page_capacity(_expanded_key != "")
	var raw_items = _briefing.get("items", [])
	var items: Array = raw_items if typeof(raw_items) == TYPE_ARRAY else []

	# Update filter tab counts & active styling
	for tdef in FILTER_TABS:
		var td: Dictionary = tdef
		var tid: String = str(td["id"])
		var cnt: int = 0
		for it in items:
			if typeof(it) != TYPE_DICTIONARY:
				continue
			var d: Dictionary = it
			if _matches_filter(str(d.get("category", "intel")), tid):
				cnt += 1
		var fbtn: Button = _filter_btns.get(tid, null) as Button
		if fbtn != null:
			fbtn.text = "%s (%d)" % [str(td["label"]), cnt]
			var is_on: bool = (_active_filter == tid)
			fbtn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", is_on))
			fbtn.add_theme_color_override("font_color", CicThemeType.token("accent_primary") if is_on else CicThemeType.token("text_muted"))

	CicWidgetsType.clear_children(_paged_list.content_box)
	var filtered: Array = []
	for it in items:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = it
		if _matches_filter(str(d.get("category", "intel")), _active_filter):
			filtered.append(d)

	if filtered.is_empty():
		_paged_list.visible = false
		_empty_lbl.visible = true
		if items.is_empty():
			_empty_lbl.text = "All sectors quiet — patrols, convoys, and shipyards operated normally."
		else:
			_empty_lbl.text = "No dispatches in this category for Cycle #%d." % int(_briefing.get("cycle_number", 1))
		_paged_list.reset_page()
		return

	_paged_list.visible = true
	_empty_lbl.visible = false
	for i in range(filtered.size()):
		var d: Dictionary = filtered[i]
		_paged_list.content_box.add_child(_make_item_row(d, i))
	if preserve_page:
		_paged_list.page_idx = saved_page
		_paged_list.sync_pages(true)
	else:
		_paged_list.reset_page()
	GameSettingsType.apply_scale_to_tree(_paged_list)


func _make_item_row(d: Dictionary, idx: int) -> Control:
	var cat: String = str(d.get("category", "intel"))
	var sev: String = str(d.get("severity", "info"))
	var col: Color = _category_color(cat, sev)
	var rkey: String = _row_key(d, idx)
	var is_exp: bool = (_expanded_key == rkey)
	var title_s: String = str(d.get("title", ""))
	var det_s: String = str(d.get("detail", ""))

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(col, 0.14 if is_exp else (0.08 if sev == "alert" else 0.02), 3, 10.0, 4.0))
	card.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_expanded_key = "" if is_exp else rkey
				_rebuild_list(true)
				card.accept_event()
	)

	var outer_v := VBoxContainer.new()
	outer_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_v.add_theme_constant_override("separation", 3)
	card.add_child(outer_v)

	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 6)
	outer_v.add_child(hb)

	var caret_lbl := Label.new()
	caret_lbl.text = "▾" if is_exp else "▸"
	caret_lbl.custom_minimum_size = Vector2(14.0, 0.0)
	caret_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caret_lbl.add_theme_font_size_override("font_size", 11)
	caret_lbl.add_theme_color_override("font_color", col)
	hb.add_child(caret_lbl)

	var tag_lbl := Label.new()
	tag_lbl.text = "[%s]" % _category_tag(cat)
	tag_lbl.custom_minimum_size = Vector2(44.0, 0.0)
	tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_lbl.add_theme_font_size_override("font_size", 11)
	tag_lbl.add_theme_color_override("font_color", col)
	hb.add_child(tag_lbl)

	var date_lbl := Label.new()
	date_lbl.text = str(d.get("date", ""))
	date_lbl.custom_minimum_size = Vector2(96.0, 0.0)
	date_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	date_lbl.add_theme_font_size_override("font_size", 10)
	date_lbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	hb.add_child(date_lbl)

	var msg_lbl := Label.new()
	msg_lbl.text = (title_s if title_s != "" else det_s) if is_exp else (det_s if det_s != "" else title_s)
	msg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	msg_lbl.clip_text = true
	msg_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	msg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	msg_lbl.tooltip_text = "Click row to collapse" if is_exp else "Click row to expand full dispatch"
	msg_lbl.add_theme_font_size_override("font_size", 12)
	msg_lbl.add_theme_color_override("font_color", col if is_exp else CicThemeType.token("text_main"))
	hb.add_child(msg_lbl)

	var sid: String = str(d.get("system_id", ""))
	var tab: String = str(d.get("bureau_tab", ""))
	if sid != "":
		var focus_btn := Button.new()
		focus_btn.text = "Focus"
		focus_btn.custom_minimum_size = Vector2(58.0, 22.0)
		focus_btn.add_theme_font_size_override("font_size", 10)
		focus_btn.pressed.connect(func() -> void:
			close_briefing()
			focus_system_requested.emit(sid)
		)
		hb.add_child(focus_btn)
	if tab != "":
		var open_btn := Button.new()
		open_btn.text = tab.to_upper()
		open_btn.custom_minimum_size = Vector2(64.0, 22.0)
		open_btn.add_theme_font_size_override("font_size", 10)
		open_btn.pressed.connect(func() -> void:
			close_briefing()
			open_bureau_requested.emit(tab)
		)
		hb.add_child(open_btn)

	if is_exp:
		var body_pad := MarginContainer.new()
		body_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body_pad.add_theme_constant_override("margin_left", 22)
		body_pad.add_theme_constant_override("margin_right", 6)
		body_pad.add_theme_constant_override("margin_top", 2)
		body_pad.add_theme_constant_override("margin_bottom", 2)
		outer_v.add_child(body_pad)

		var full_lbl := Label.new()
		full_lbl.text = det_s if det_s != "" else title_s
		full_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		full_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		full_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		full_lbl.add_theme_font_size_override("font_size", 12)
		full_lbl.add_theme_color_override("font_color", CicThemeType.token("text_main"))
		body_pad.add_child(full_lbl)
	return card


func refresh_cic_theme() -> void:
	if _panel != null:
		_panel.refresh_cic_theme()
	if _title_lbl != null:
		_title_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	if _dates_lbl != null:
		_dates_lbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	if _empty_lbl != null:
		_empty_lbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	if _exec_10d_btn != null:
		_exec_10d_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
		_exec_10d_btn.add_theme_color_override("font_color", CicThemeType.token("good"))
	if _exec_30d_btn != null:
		_exec_30d_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
		_exec_30d_btn.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	if _review_btn != null:
		_review_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", false))
	for tid_k in _filter_btns.keys():
		var tid: String = str(tid_k)
		var fbtn: Button = _filter_btns[tid] as Button
		if fbtn != null:
			var is_on: bool = (_active_filter == tid)
			fbtn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", is_on))
			fbtn.add_theme_color_override("font_color", CicThemeType.token("accent_primary") if is_on else CicThemeType.token("text_muted"))
