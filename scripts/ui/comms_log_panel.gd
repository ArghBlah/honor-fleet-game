# Build 124: Compact Scrolling Tactical Bridge Comms Log Panel.
# Displays live ship radio chatter inside a collapsible FloatingPanel with All / Alerts filters,
# severity color-coding, BBCode-safe procedural rendering, and clickable ship names that focus the camera.
class_name CommsLogPanel
extends VBoxContainer

const BridgeChatterType = preload("res://scripts/combat/bridge_chatter.gd")

signal ship_clicked(ship_id: String)

const COL_TIME := Color(0.54, 0.64, 0.74)
const COL_STATION := Color(0.68, 0.78, 0.88)
const COL_SHIP := Color(0.45, 0.90, 1.0)
const COL_CRITICAL := Color(1.0, 0.38, 0.34)
const COL_WARNING := Color(1.0, 0.78, 0.28)
const COL_COMBAT := Color(0.72, 0.94, 1.0)
const COL_ORDER := Color(0.64, 0.92, 0.72)

var alerts_only := false
var _all_btn: Button
var _alerts_btn: Button
var _clear_btn: Button
var _count_lbl: Label
var _feed: RichTextLabel
var _cached_entries: Array = []


func _init() -> void:
	custom_minimum_size = Vector2(300.0, 156.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 4)


func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 4)
	add_child(bar)

	_all_btn = Button.new()
	_all_btn.text = "All"
	_all_btn.toggle_mode = true
	_all_btn.button_pressed = true
	_all_btn.add_theme_font_size_override("font_size", 11)
	_all_btn.tooltip_text = "Show all bridge chatter (orders, contacts, salvos, and alerts)."
	_all_btn.pressed.connect(func() -> void:
		alerts_only = false
		_sync_filter_buttons()
		rebuild(_cached_entries)
	)
	bar.add_child(_all_btn)

	_alerts_btn = Button.new()
	_alerts_btn.text = "Alerts"
	_alerts_btn.toggle_mode = true
	_alerts_btn.button_pressed = false
	_alerts_btn.add_theme_font_size_override("font_size", 11)
	_alerts_btn.tooltip_text = "Show only warnings and critical alerts (incoming salvos, damage, abandon ship)."
	_alerts_btn.pressed.connect(func() -> void:
		alerts_only = true
		_sync_filter_buttons()
		rebuild(_cached_entries)
	)
	bar.add_child(_alerts_btn)

	_count_lbl = Label.new()
	_count_lbl.text = "0 msgs"
	_count_lbl.add_theme_font_size_override("font_size", 11)
	_count_lbl.add_theme_color_override("font_color", COL_TIME)
	_count_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar.add_child(_count_lbl)

	_clear_btn = Button.new()
	_clear_btn.text = "Clear"
	_clear_btn.add_theme_font_size_override("font_size", 11)
	_clear_btn.tooltip_text = "Clear visible comms display."
	_clear_btn.pressed.connect(func() -> void:
		_cached_entries = []
		rebuild([])
	)
	bar.add_child(_clear_btn)

	_feed = RichTextLabel.new()
	_feed.bbcode_enabled = false
	_feed.scroll_active = true
	_feed.scroll_following = true
	_feed.fit_content = false
	_feed.selection_enabled = false
	_feed.custom_minimum_size = Vector2(280.0, 124.0)
	_feed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_feed.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_feed.add_theme_font_size_override("normal_font_size", 11)
	_feed.add_theme_font_size_override("bold_font_size", 11)
	_feed.meta_underlined = true
	_feed.meta_clicked.connect(_on_meta_clicked)
	add_child(_feed)

	_sync_filter_buttons()
	_render_empty_hint()


func _sync_filter_buttons() -> void:
	if _all_btn != null:
		_all_btn.set_pressed_no_signal(not alerts_only)
	if _alerts_btn != null:
		_alerts_btn.set_pressed_no_signal(alerts_only)


func _on_meta_clicked(meta: Variant) -> void:
	var sid := str(meta)
	if sid != "":
		ship_clicked.emit(sid)


static func _severity_color(sev: String) -> Color:
	match sev:
		"critical":
			return COL_CRITICAL
		"warning":
			return COL_WARNING
		"combat":
			return COL_COMBAT
		_:
			return COL_ORDER


static func _fmt_time(t_s: float) -> String:
	var total := maxi(0, int(floor(t_s)))
	var mins := total / 60
	var secs := total % 60
	return "%02d:%02d" % [mins, secs]


func _render_empty_hint() -> void:
	if _feed == null:
		return
	_feed.clear()
	_feed.push_color(COL_TIME)
	_feed.add_text("CIC tactical net open. Ships will report contacts, salvos, damage, and orders here. Click any ship name to focus.")
	_feed.pop()


func _append_entry_to_feed(e: Dictionary) -> void:
	if _feed == null:
		return
	var sev := str(e.get("severity", "order"))
	var sev_col := _severity_color(sev)
	var sid := str(e.get("ship_id", ""))
	var sname := BridgeChatterType.sanitize_text(str(e.get("ship_name", "Ship")))
	var station := BridgeChatterType.sanitize_text(str(e.get("station", "CO")))
	var msg := BridgeChatterType.sanitize_text(str(e.get("full_text", "")))
	var t_str := _fmt_time(float(e.get("time", 0.0)))

	_feed.push_color(COL_TIME)
	_feed.add_text("[%s] " % t_str)
	_feed.pop()

	if sid != "":
		_feed.push_meta(sid)
		_feed.push_bold()
		_feed.push_color(COL_CRITICAL if sev == "critical" else COL_SHIP)
		_feed.add_text(sname)
		_feed.pop()
		_feed.pop()
		_feed.pop()
	else:
		_feed.push_bold()
		_feed.push_color(COL_SHIP)
		_feed.add_text(sname)
		_feed.pop()
		_feed.pop()

	_feed.push_color(COL_STATION)
	_feed.add_text(" (%s): " % station)
	_feed.pop()

	_feed.push_color(sev_col)
	_feed.add_text("\"%s\"\n" % msg)
	_feed.pop()


func append_entry(e: Dictionary) -> void:
	if e.is_empty():
		return
	_cached_entries.append(e)
	if _cached_entries.size() > BridgeChatterType.MAX_LOG_ENTRIES:
		_cached_entries.remove_at(0)
	if _feed == null:
		return
	if alerts_only:
		var sev := str(e.get("severity", "order"))
		if sev != "warning" and sev != "critical":
			_update_count_label()
			return
	if _cached_entries.size() == 1:
		_feed.clear()
	elif _feed.get_parsed_text().begins_with("CIC tactical net open."):
		_feed.clear()
	_append_entry_to_feed(e)
	_update_count_label()


func rebuild(entries: Array) -> void:
	_cached_entries = entries.duplicate()
	if _feed == null:
		return
	_feed.clear()
	var shown := 0
	for item in _cached_entries:
		var e: Dictionary = item
		if alerts_only:
			var sev := str(e.get("severity", "order"))
			if sev != "warning" and sev != "critical":
				continue
		_append_entry_to_feed(e)
		shown += 1
	if shown == 0:
		_render_empty_hint()
	_update_count_label()


func _update_count_label() -> void:
	if _count_lbl == null:
		return
	var total := _cached_entries.size()
	if alerts_only:
		var alert_cnt := 0
		for item in _cached_entries:
			var sev := str((item as Dictionary).get("severity", "order"))
			if sev == "warning" or sev == "critical":
				alert_cnt += 1
		_count_lbl.text = "%d alert%s" % [alert_cnt, "" if alert_cnt == 1 else "s"]
	else:
		_count_lbl.text = "%d msg%s" % [total, "" if total == 1 else "s"]
