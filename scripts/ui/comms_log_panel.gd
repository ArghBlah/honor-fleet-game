# Build 124 / Build 133: Compact 3-Line Fade Bridge Comms Ticker + Expandable Full Radio Log.
# Starts as a sleek 3-line fade-out ticker at bottom-left; clicking Expand (or the ticker) opens
# the full All / Alerts scrollable history with CicTheme styling and clickable ship names.
class_name CommsLogPanel
extends VBoxContainer

const BridgeChatterType = preload("res://scripts/combat/bridge_chatter.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const PortraitFrameType = preload("res://scripts/ui/portrait_frame.gd")

signal ship_clicked(ship_id: String)
signal compact_toggled(is_compact: bool)

const TICKER_MAX_LINES := 2
const TICKER_ALPHAS := [0.72, 1.0]

var alerts_only := false
var compact_mode := true
var _bar: HBoxContainer
var _all_btn: Button
var _alerts_btn: Button
var _clear_btn: Button
var _mode_btn: Button
var _count_lbl: Label
var _body_hb: HBoxContainer
var _speaker_box: VBoxContainer
var _speaker_pf: PortraitFrameType
var _speaker_lbl: Label
var _last_speaker_ship_id := ""
var _feed: RichTextLabel
var _cached_entries: Array = []


func _init() -> void:
	custom_minimum_size = Vector2(300.0, 58.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 2)


func _ready() -> void:
	_build_ui()
	refresh_cic_theme()


func _build_ui() -> void:
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 4)
	add_child(_bar)

	_all_btn = Button.new()
	_all_btn.text = "All"
	_all_btn.toggle_mode = true
	_all_btn.button_pressed = true
	_all_btn.focus_mode = Control.FOCUS_NONE
	_all_btn.add_theme_font_size_override("font_size", 10)
	CicThemeType.apply_bold(_all_btn)
	_all_btn.tooltip_text = "Show all bridge chatter (orders, contacts, salvos, and alerts)."
	_all_btn.pressed.connect(func() -> void:
		alerts_only = false
		_sync_filter_buttons()
		rebuild(_cached_entries)
	)
	_bar.add_child(_all_btn)

	_alerts_btn = Button.new()
	_alerts_btn.text = "Alerts"
	_alerts_btn.toggle_mode = true
	_alerts_btn.button_pressed = false
	_alerts_btn.focus_mode = Control.FOCUS_NONE
	_alerts_btn.add_theme_font_size_override("font_size", 10)
	CicThemeType.apply_bold(_alerts_btn)
	_alerts_btn.tooltip_text = "Show only warnings and critical alerts (incoming salvos, damage, abandon ship)."
	_alerts_btn.pressed.connect(func() -> void:
		alerts_only = true
		_sync_filter_buttons()
		rebuild(_cached_entries)
	)
	_bar.add_child(_alerts_btn)

	_count_lbl = Label.new()
	_count_lbl.text = "0 msgs"
	_count_lbl.add_theme_font_size_override("font_size", 10)
	_count_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	CicThemeType.apply_bold(_count_lbl)
	_bar.add_child(_count_lbl)

	_clear_btn = Button.new()
	_clear_btn.text = "Clear"
	_clear_btn.focus_mode = Control.FOCUS_NONE
	_clear_btn.add_theme_font_size_override("font_size", 10)
	CicThemeType.apply_bold(_clear_btn)
	_clear_btn.tooltip_text = "Clear visible comms display."
	_clear_btn.pressed.connect(func() -> void:
		_cached_entries = []
		rebuild([])
	)
	_bar.add_child(_clear_btn)

	_mode_btn = Button.new()
	_mode_btn.text = "▲ Log"
	_mode_btn.focus_mode = Control.FOCUS_NONE
	_mode_btn.add_theme_font_size_override("font_size", 10)
	CicThemeType.apply_bold(_mode_btn)
	_mode_btn.tooltip_text = "Expand full Bridge Comms history or collapse to compact scrollable ticker."
	_mode_btn.pressed.connect(func() -> void:
		set_compact_mode(not compact_mode)
	)
	_bar.add_child(_mode_btn)

	_body_hb = HBoxContainer.new()
	_body_hb.add_theme_constant_override("separation", 6)
	_body_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_body_hb)

	_speaker_box = VBoxContainer.new()
	_speaker_box.add_theme_constant_override("separation", 2)
	_speaker_box.custom_minimum_size = Vector2(56.0, 0.0)
	_speaker_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_speaker_box.visible = false
	_body_hb.add_child(_speaker_box)

	_speaker_pf = PortraitFrameType.new()
	_speaker_pf.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _last_speaker_ship_id != "":
				ship_clicked.emit(_last_speaker_ship_id)
	)
	_speaker_box.add_child(_speaker_pf)

	_speaker_lbl = Label.new()
	_speaker_lbl.text = ""
	_speaker_lbl.custom_minimum_size = Vector2(56.0, 0.0)
	_speaker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speaker_lbl.clip_text = true
	_speaker_lbl.add_theme_font_size_override("font_size", 9)
	CicThemeType.apply_bold(_speaker_lbl)
	_speaker_box.add_child(_speaker_lbl)

	_feed = RichTextLabel.new()
	_feed.bbcode_enabled = false
	_feed.scroll_active = true
	_feed.scroll_following = true
	_feed.fit_content = false
	_feed.selection_enabled = false
	_feed.mouse_filter = Control.MOUSE_FILTER_STOP
	_feed.custom_minimum_size = Vector2(240.0, 96.0 if compact_mode else 200.0)
	_feed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_feed.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_feed.add_theme_font_size_override("normal_font_size", 11)
	_feed.add_theme_font_size_override("bold_font_size", 11)
	_feed.meta_underlined = true
	_feed.meta_clicked.connect(_on_meta_clicked)
	_feed.gui_input.connect(_on_feed_gui_input)
	_body_hb.add_child(_feed)

	_sync_filter_buttons()
	_apply_mode_ui()
	_render_empty_hint()


func _on_feed_gui_input(event: InputEvent) -> void:
	if _feed == null:
		return
	var sb := _feed.get_v_scroll_bar()
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if mb.pressed and sb != null:
				var step := maxf(24.0, sb.page * 0.25)
				if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
					sb.value = maxf(sb.min_value, sb.value - step)
				else:
					sb.value = minf(sb.max_value, sb.value + step)
			accept_event()
	elif event is InputEventPanGesture:
		var pg: InputEventPanGesture = event
		if sb != null:
			sb.value = clampf(sb.value + pg.delta.y * 18.0, sb.min_value, sb.max_value)
		accept_event()


func set_compact_mode(on: bool) -> void:
	compact_mode = on
	_apply_mode_ui()
	rebuild(_cached_entries)
	compact_toggled.emit(compact_mode)


func _apply_mode_ui() -> void:
	if _mode_btn != null:
		_mode_btn.text = "▲ Log" if compact_mode else "▼ Compact"
	if _all_btn != null:
		_all_btn.visible = not compact_mode
	if _alerts_btn != null:
		_alerts_btn.visible = not compact_mode
	if _clear_btn != null:
		_clear_btn.visible = not compact_mode
	custom_minimum_size = Vector2(300.0, 58.0 if compact_mode else 232.0)
	if _speaker_box != null and compact_mode:
		_speaker_box.visible = false
	if _feed != null:
		_feed.scroll_active = true
		_feed.custom_minimum_size = Vector2(260.0, 34.0 if compact_mode else 200.0)


func refresh_cic_theme() -> void:
	var pal: Dictionary = CicThemeType.palette_def()
	var btn_sb: StyleBoxFlat = CicThemeType.make_button_style("normal")
	var btn_hov: StyleBoxFlat = CicThemeType.make_button_style("hover")
	var btn_prs: StyleBoxFlat = CicThemeType.make_button_style("pressed")
	var c_text: Color = pal.get("text_main", Color(0.92, 0.96, 1.0))
	var c_muted: Color = pal.get("text_muted", Color(0.58, 0.72, 0.84))
	for b in [_all_btn, _alerts_btn, _clear_btn, _mode_btn]:
		if b == null:
			continue
		b.add_theme_stylebox_override("normal", btn_sb)
		b.add_theme_stylebox_override("hover", btn_hov)
		b.add_theme_stylebox_override("pressed", btn_prs)
		b.add_theme_color_override("font_color", c_text)
	if _count_lbl != null:
		_count_lbl.add_theme_color_override("font_color", c_muted)
	rebuild(_cached_entries)


func _sync_filter_buttons() -> void:
	if _all_btn != null:
		_all_btn.set_pressed_no_signal(not alerts_only)
	if _alerts_btn != null:
		_alerts_btn.set_pressed_no_signal(alerts_only)


func _on_meta_clicked(meta: Variant) -> void:
	var sid := str(meta)
	if sid != "":
		ship_clicked.emit(sid)


static func _severity_color(sev: String, pal: Dictionary) -> Color:
	match sev:
		"critical":
			return pal.get("alert", Color(1.0, 0.38, 0.34))
		"warning":
			return pal.get("accent_secondary", Color(1.0, 0.78, 0.28))
		"combat":
			return pal.get("accent_primary", Color(0.72, 0.94, 1.0))
		_:
			return pal.get("good", Color(0.64, 0.92, 0.72))


static func _fmt_time(t_s: float) -> String:
	var total := maxi(0, int(floor(t_s)))
	var mins := total / 60
	var secs := total % 60
	return "%02d:%02d" % [mins, secs]


func _render_empty_hint() -> void:
	if _feed == null:
		return
	var pal: Dictionary = CicThemeType.palette_def()
	var c_muted: Color = pal.get("text_muted", Color(0.54, 0.64, 0.74))
	_feed.clear()
	_feed.push_color(c_muted)
	if compact_mode:
		_feed.add_text("CIC tactical net open — waiting for bridge reports...")
	else:
		_feed.add_text("CIC tactical net open. Ships will report contacts, salvos, damage, and orders here. Click any ship name to focus.")
	_feed.pop()


func _with_alpha(col: Color, alpha: float) -> Color:
	return Color(col.r, col.g, col.b, col.a * alpha)


func _append_entry_to_feed(e: Dictionary, alpha: float = 1.0) -> void:
	if _feed == null:
		return
	var pal: Dictionary = CicThemeType.palette_def()
	var c_time: Color = _with_alpha(pal.get("text_muted", Color(0.54, 0.64, 0.74)), alpha)
	var c_station: Color = _with_alpha(pal.get("text_dim", Color(0.68, 0.78, 0.88)), alpha)
	var c_ship: Color = _with_alpha(pal.get("accent_primary", Color(0.45, 0.90, 1.0)), alpha)
	var c_crit: Color = _with_alpha(pal.get("alert", Color(1.0, 0.38, 0.34)), alpha)
	var sev := str(e.get("severity", "order"))
	var sev_col := _with_alpha(_severity_color(sev, pal), alpha)
	var sid := str(e.get("ship_id", ""))
	var sname := BridgeChatterType.sanitize_text(str(e.get("ship_name", "Ship")))
	var station := BridgeChatterType.sanitize_text(str(e.get("station", "CO")))
	var msg := BridgeChatterType.sanitize_text(str(e.get("full_text", "")))
	var t_str := _fmt_time(float(e.get("time", 0.0)))

	_feed.push_color(c_time)
	_feed.add_text("[%s] " % t_str)
	_feed.pop()

	if sid != "":
		_feed.push_meta(sid)
		_feed.push_bold()
		_feed.push_color(c_crit if sev == "critical" else c_ship)
		_feed.add_text(sname)
		_feed.pop()
		_feed.pop()
		_feed.pop()
	else:
		_feed.push_bold()
		_feed.push_color(c_ship)
		_feed.add_text(sname)
		_feed.pop()
		_feed.pop()

	_feed.push_color(c_station)
	_feed.add_text(" (%s): " % station)
	_feed.pop()

	_feed.push_color(sev_col)
	_feed.add_text("\"%s\"\n" % msg)
	_feed.pop()


func append_entry(e: Dictionary) -> void:
	if e.is_empty():
		return
	_cached_entries.append(e)
	var trimmed_oldest := false
	if _cached_entries.size() > BridgeChatterType.MAX_LOG_ENTRIES:
		_cached_entries.remove_at(0)
		trimmed_oldest = true
	if _feed == null:
		return
	if alerts_only and not compact_mode:
		var sev := str(e.get("severity", "order"))
		if sev != "warning" and sev != "critical":
			_update_count_label()
			return
	if _cached_entries.size() == 1:
		_feed.clear()
	elif _feed.get_parsed_text().begins_with("CIC tactical net open"):
		_feed.clear()
	if trimmed_oldest:
		while _feed.get_paragraph_count() > BridgeChatterType.MAX_LOG_ENTRIES:
			_feed.remove_paragraph(0)
	_append_entry_to_feed(e, 1.0)
	_update_speaker_portrait(e)
	_update_count_label()


func _update_speaker_portrait(e: Dictionary) -> void:
	if _speaker_box == null or _speaker_pf == null:
		return
	var sp: Dictionary = e.get("speaker_portrait", {}) if typeof(e.get("speaker_portrait", {})) == TYPE_DICTIONARY else {}
	if sp.is_empty():
		return
	_last_speaker_ship_id = str(e.get("ship_id", ""))
	var pal: Dictionary = CicThemeType.palette_def()
	var sev := str(e.get("severity", "order"))
	var bcol: Color = _severity_color(sev, pal)
	var pid := str(sp.get("portrait_id", ""))
	var fac := str(sp.get("faction", "manticore"))
	var dname := str(sp.get("name", "Bridge Officer"))
	var scarred := bool(sp.get("scarred", false))
	var spotlight := bool(sp.get("is_spotlight", false))
	var is_wia := str(sp.get("casualty", "")) == "wia"
	_speaker_pf.configure(pid, fac, dname, bcol, Vector2(52.0, 65.0), scarred, spotlight, is_wia, dname)
	var stn := str(e.get("station", "CO"))
	_speaker_pf.set_ribbon(stn, bcol)
	var doss: Dictionary = sp.get("dossier", {}) if typeof(sp.get("dossier", {})) == TYPE_DICTIONARY else {}
	_speaker_pf.set_dossier(doss)
	if _speaker_lbl != null:
		_speaker_lbl.text = stn
		_speaker_lbl.add_theme_color_override("font_color", bcol)
	_speaker_box.visible = not compact_mode


func rebuild(entries: Array) -> void:
	_cached_entries = entries.duplicate()
	if _feed == null:
		return
	_feed.clear()
	var filtered: Array = []
	for item in _cached_entries:
		var e: Dictionary = item
		if alerts_only and not compact_mode:
			var sev := str(e.get("severity", "order"))
			if sev != "warning" and sev != "critical":
				continue
		filtered.append(e)

	if filtered.is_empty():
		_render_empty_hint()
		if _speaker_box != null:
			_speaker_box.visible = false
		_last_speaker_ship_id = ""
		_update_count_label()
		return

	var latest_sp: Dictionary = {}
	for e_item in filtered:
		var ed: Dictionary = e_item
		_append_entry_to_feed(ed, 1.0)
		var sp_v: Variant = ed.get("speaker_portrait", null)
		if typeof(sp_v) == TYPE_DICTIONARY and not (sp_v as Dictionary).is_empty():
			latest_sp = ed
	if not latest_sp.is_empty():
		_update_speaker_portrait(latest_sp)
	elif _speaker_box != null:
		_speaker_box.visible = false
	_update_count_label()


func _update_count_label() -> void:
	if _count_lbl == null:
		return
	var total := _cached_entries.size()
	if alerts_only and not compact_mode:
		var alert_cnt := 0
		for item in _cached_entries:
			var sev := str((item as Dictionary).get("severity", "order"))
			if sev == "warning" or sev == "critical":
				alert_cnt += 1
		_count_lbl.text = "%d alert%s" % [alert_cnt, "" if alert_cnt == 1 else "s"]
	else:
		_count_lbl.text = "%d msg%s" % [total, "" if total == 1 else "s"]
