# Build 126: Stellaris-Style Dispatch Notification Bubble Bar & Popover Card.
# Replaces the permanent Admiralty Dispatches panel on the 4X Star Map so the galaxy
# stays full-bleed. Left-click opens the dispatch card; right-click dismisses immediately.
class_name DispatchBubbleBar
extends Control

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const MilspecPanelType = preload("res://scripts/ui/milspec_panel.gd")
const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

signal focus_system_requested(sys_id: String)
signal open_bureau_requested(tab_id: String)

const MAX_ACTIVE_BUBBLES := 10
const MAX_HISTORY_LINES := 20

var state: StrategicStateType
var active_bubbles: Array = []       # Array of Dictionaries
var dismissed_sigs: Dictionary = {}  # sig -> true
var seen_sigs: Dictionary = {}       # sig -> true
var open_card_sig := ""

var bubble_strip: HBoxContainer
var _hint_lbl: Label
var _clear_all_btn: Button
var _history_btn: Button
var dispatch_card: MilspecPanelType
var _card_hdr_lbl: Label
var _card_body_lbl: RichTextLabel
var _card_action_btn: Button
var history_card: MilspecPanelType
var _history_body_lbl: RichTextLabel
var _history_open := false
var _bubble_btns: Dictionary = {}    # sig -> Button


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false


func _ready() -> void:
	_build_ui()
	refresh_cic_theme()


func _build_ui() -> void:
	var root_v := VBoxContainer.new()
	root_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_v.add_theme_constant_override("separation", 6)
	add_child(root_v)

	bubble_strip = HBoxContainer.new()
	bubble_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble_strip.add_theme_constant_override("separation", 6)
	root_v.add_child(bubble_strip)

	_hint_lbl = Label.new()
	_hint_lbl.text = "DISPATCHES:"
	_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_lbl.add_theme_font_size_override("font_size", 10)
	bubble_strip.add_child(_hint_lbl)

	_history_btn = Button.new()
	_history_btn.text = "Log (0)"
	_history_btn.tooltip_text = "Toggle compact Admiralty Dispatch history log."
	_history_btn.custom_minimum_size = Vector2(64.0, 26.0)
	_history_btn.pressed.connect(_toggle_history)
	bubble_strip.add_child(_history_btn)

	_clear_all_btn = Button.new()
	_clear_all_btn.text = "Clear"
	_clear_all_btn.tooltip_text = "Dismiss all active notification bubbles."
	_clear_all_btn.custom_minimum_size = Vector2(52.0, 26.0)
	_clear_all_btn.visible = false
	_clear_all_btn.pressed.connect(dismiss_all)
	bubble_strip.add_child(_clear_all_btn)

	# Inspect popover card (appears beneath bubble strip when left-clicking a bubble)
	dispatch_card = MilspecPanelType.new(true, true, 12.0, 10.0)
	dispatch_card.bracket_length = 7.0
	dispatch_card.custom_minimum_size = Vector2(390.0, 0.0)
	dispatch_card.visible = false
	root_v.add_child(dispatch_card)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	dispatch_card.add_child(cv)

	var ch := HBoxContainer.new()
	cv.add_child(ch)
	_card_hdr_lbl = Label.new()
	_card_hdr_lbl.text = "[SIGNAL DISPATCH]"
	_card_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_hdr_lbl.add_theme_font_size_override("font_size", 12)
	ch.add_child(_card_hdr_lbl)
	var c_close := Button.new()
	c_close.text = "✕"
	c_close.tooltip_text = "Hide card (keep bubble)"
	c_close.pressed.connect(func() -> void:
		open_card_sig = ""
		dispatch_card.visible = false
	)
	ch.add_child(c_close)

	_card_body_lbl = RichTextLabel.new()
	_card_body_lbl.bbcode_enabled = true
	_card_body_lbl.fit_content = true
	_card_body_lbl.scroll_active = false
	_card_body_lbl.custom_minimum_size = Vector2(360.0, 0.0)
	_card_body_lbl.add_theme_font_size_override("normal_font_size", 12)
	cv.add_child(_card_body_lbl)

	var c_foot := HBoxContainer.new()
	c_foot.add_theme_constant_override("separation", 8)
	cv.add_child(c_foot)
	_card_action_btn = Button.new()
	_card_action_btn.text = "Focus"
	_card_action_btn.visible = false
	_card_action_btn.pressed.connect(_on_card_action_pressed)
	c_foot.add_child(_card_action_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_foot.add_child(spacer)

	var c_dis := Button.new()
	c_dis.text = "Dismiss Bubble"
	c_dis.pressed.connect(func() -> void:
		if open_card_sig != "":
			dismiss_bubble(open_card_sig)
	)
	c_foot.add_child(c_dis)

	# Compact history popover (toggled via Log button)
	history_card = MilspecPanelType.new(true, true, 12.0, 10.0)
	history_card.bracket_length = 7.0
	history_card.custom_minimum_size = Vector2(470.0, 220.0)
	history_card.visible = false
	root_v.add_child(history_card)

	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 6)
	history_card.add_child(hv)
	var hh := HBoxContainer.new()
	hv.add_child(hh)
	var hl := Label.new()
	hl.text = "ADMIRALTY DISPATCH HISTORY (RECENT 20)"
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hl.add_theme_font_size_override("font_size", 11)
	hh.add_child(hl)
	var h_close := Button.new()
	h_close.text = "✕"
	h_close.pressed.connect(func() -> void:
		_history_open = false
		history_card.visible = false
	)
	hh.add_child(h_close)

	var h_scroll := ScrollContainer.new()
	h_scroll.custom_minimum_size = Vector2(445.0, 180.0)
	h_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hv.add_child(h_scroll)
	_history_body_lbl = RichTextLabel.new()
	_history_body_lbl.bbcode_enabled = true
	_history_body_lbl.fit_content = true
	_history_body_lbl.scroll_active = false
	_history_body_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_body_lbl.add_theme_font_size_override("normal_font_size", 11)
	h_scroll.add_child(_history_body_lbl)


static func _ev_sig(ev: Dictionary) -> String:
	return "%s|%s|%s" % [str(ev.get("day", 0)), str(ev.get("date", "")), str(ev.get("text", ""))]


static func _classify_event(ev: Dictionary, st: StrategicStateType) -> Dictionary:
	var raw_text := str(ev.get("text", ""))
	var kind_s := str(ev.get("kind", "info"))
	var up := raw_text.to_upper()

	var cat := "intel"
	if kind_s == "battle" or kind_s == "alert" or up.contains("PIRATE") or up.contains("SIEGE") or up.contains("BLOCKADE") or up.contains("MISSING PROSPECTOR") or up.contains("AMBUSH") or up.contains("RAID") or up.contains("WAR"):
		cat = "threat"
	elif kind_s == "econ" or up.contains("CONVOY") or up.contains("BULOG") or up.contains("DEPOT") or up.contains("SUPPLY"):
		cat = "logistics"
	elif up.contains("SHIPYARD") or up.contains("REFIT") or up.contains("COMMISSION") or up.contains("CLAIM") or up.contains("BUSHIPS") or up.contains("DRY"):
		cat = "yard"

	var b_tab := ""
	if up.contains("ONI") or up.contains("DOSSIER"):
		b_tab = "oni"
	elif up.contains("BURES") or up.contains("RESEARCH") or up.contains("BREAKTHROUGH"):
		b_tab = "bures"
	elif up.contains("DIPLO") or up.contains("TREATY") or up.contains("ENVOY") or up.contains("POLITY"):
		b_tab = "diplomacy"
	elif up.contains("BUPERS") or up.contains("ADMIRAL") or up.contains("OFFICER") or up.contains("PAX"):
		b_tab = "bupers"
	elif up.contains("BUDGET") or up.contains("DEBT") or up.contains("TREASURY"):
		b_tab = "budget"
	elif cat == "logistics":
		b_tab = "bulog"
	elif cat == "yard":
		b_tab = "buships"

	var match_sid := ""
	if st != null:
		for sid in st.systems.keys():
			var sname := str((st.systems[sid] as Dictionary).get("name", ""))
			if sname != "" and raw_text.contains(sname):
				match_sid = str(sid)
				break

	return {
		"sig": _ev_sig(ev),
		"day": int(ev.get("day", 0)),
		"date": str(ev.get("date", "")),
		"text": raw_text,
		"kind": kind_s,
		"category": cat,
		"sys_id": match_sid,
		"bureau_tab": b_tab,
	}


func reset_for_state(st: StrategicStateType) -> void:
	state = st
	active_bubbles.clear()
	dismissed_sigs.clear()
	seen_sigs.clear()
	open_card_sig = ""
	_history_open = false
	if dispatch_card != null:
		dispatch_card.visible = false
	if history_card != null:
		history_card.visible = false
	if st == null:
		_rebuild_strip()
		return
	var logs: Array = st.events_log
	var seed_limit := mini(4, logs.size())
	for i in range(logs.size()):
		if typeof(logs[i]) != TYPE_DICTIONARY:
			continue
		var ev: Dictionary = logs[i]
		var sig := _ev_sig(ev)
		seen_sigs[sig] = true
		if i < seed_limit:
			active_bubbles.append(_classify_event(ev, st))
	_rebuild_strip()
	_refresh_history()


func sync_from_state(st: StrategicStateType) -> void:
	if st != null:
		state = st
	if state == null:
		return
	var logs: Array = state.events_log
	var added := false
	var scan := mini(18, logs.size())
	var fresh_items: Array = []
	for i in range(scan):
		if typeof(logs[i]) != TYPE_DICTIONARY:
			continue
		var ev: Dictionary = logs[i]
		var sig := _ev_sig(ev)
		if seen_sigs.has(sig) or dismissed_sigs.has(sig):
			continue
		seen_sigs[sig] = true
		fresh_items.append(_classify_event(ev, state))
	if not fresh_items.is_empty():
		added = true
		for j in range(fresh_items.size() - 1, -1, -1):
			active_bubbles.push_front(fresh_items[j])
		if active_bubbles.size() > MAX_ACTIVE_BUBBLES:
			active_bubbles.resize(MAX_ACTIVE_BUBBLES)
	if added:
		_rebuild_strip()
	_refresh_history()
	if _history_btn != null:
		_history_btn.text = "Log (%d)" % logs.size()


func dismiss_bubble(sig: String) -> void:
	dismissed_sigs[sig] = true
	var kept: Array = []
	for b in active_bubbles:
		var bd: Dictionary = b
		if str(bd["sig"]) != sig:
			kept.append(bd)
	active_bubbles = kept
	if open_card_sig == sig:
		open_card_sig = ""
		if dispatch_card != null:
			dispatch_card.visible = false
	_rebuild_strip()


func dismiss_all() -> void:
	for b in active_bubbles:
		dismissed_sigs[str((b as Dictionary)["sig"])] = true
	active_bubbles.clear()
	open_card_sig = ""
	if dispatch_card != null:
		dispatch_card.visible = false
	_rebuild_strip()


func close_popovers() -> void:
	open_card_sig = ""
	_history_open = false
	if dispatch_card != null:
		dispatch_card.visible = false
	if history_card != null:
		history_card.visible = false


func has_open_popover() -> bool:
	return (dispatch_card != null and dispatch_card.visible) or (history_card != null and history_card.visible)


func open_bubble_card(sig: String) -> void:
	if open_card_sig == sig and dispatch_card != null and dispatch_card.visible:
		dispatch_card.visible = false
		open_card_sig = ""
		return
	var target_b: Dictionary = {}
	for b in active_bubbles:
		var bd: Dictionary = b
		if str(bd["sig"]) == sig:
			target_b = bd
			break
	if target_b.is_empty():
		return
	_history_open = false
	if history_card != null:
		history_card.visible = false
	open_card_sig = sig
	var cat := str(target_b["category"])
	var hdr_col := _category_color(cat)
	var cat_name := _category_title(cat)
	if _card_hdr_lbl != null:
		_card_hdr_lbl.text = "[%s]  ·  %s" % [cat_name, str(target_b["date"])]
		_card_hdr_lbl.add_theme_color_override("font_color", hdr_col)
	if _card_body_lbl != null:
		_card_body_lbl.text = str(target_b["text"])
	if _card_action_btn != null:
		var sid := str(target_b.get("sys_id", ""))
		var btab := str(target_b.get("bureau_tab", ""))
		if sid != "" and state != null and state.systems.has(sid):
			var sname := str((state.systems[sid] as Dictionary)["name"])
			_card_action_btn.text = "Focus %s" % sname
			_card_action_btn.visible = true
		elif btab != "":
			_card_action_btn.text = "Open %s" % btab.to_upper()
			_card_action_btn.visible = true
		else:
			_card_action_btn.visible = false
	if dispatch_card != null:
		dispatch_card.visible = true
		dispatch_card.refresh_cic_theme()
		GameSettingsType.apply_scale_to_tree(dispatch_card)


func _on_card_action_pressed() -> void:
	for b in active_bubbles:
		var bd: Dictionary = b
		if str(bd["sig"]) == open_card_sig:
			var sid := str(bd.get("sys_id", ""))
			var btab := str(bd.get("bureau_tab", ""))
			if sid != "":
				focus_system_requested.emit(sid)
				close_popovers()
				return
			elif btab != "":
				open_bureau_requested.emit(btab)
				close_popovers()
				return


func _toggle_history() -> void:
	_history_open = not _history_open
	if _history_open:
		open_card_sig = ""
		if dispatch_card != null:
			dispatch_card.visible = false
		_refresh_history()
	if history_card != null:
		history_card.visible = _history_open
		if _history_open:
			history_card.refresh_cic_theme()
			GameSettingsType.apply_scale_to_tree(history_card)


func _refresh_history() -> void:
	if _history_body_lbl == null or state == null:
		return
	var out := PackedStringArray()
	var cnt := mini(MAX_HISTORY_LINES, state.events_log.size())
	for i in range(cnt):
		var ev: Dictionary = state.events_log[i]
		var info := _classify_event(ev, state)
		var col_hex := "#" + _category_color(str(info["category"])).to_html(false)
		out.append("[color=%s][%s][/color] %s" % [col_hex, str(ev.get("date", "")), str(ev.get("text", ""))])
	_history_body_lbl.text = "\n".join(out) if not out.is_empty() else "[i]No admiralty dispatches recorded yet.[/i]"


func _category_color(cat: String) -> Color:
	match cat:
		"threat":
			return CicThemeType.token("alert")
		"logistics":
			return CicThemeType.token("accent_secondary")
		"yard":
			return CicThemeType.token("good")
		_:
			return CicThemeType.token("accent_primary")


func _category_tag(cat: String) -> String:
	match cat:
		"threat":
			return "!"
		"logistics":
			return "TR"
		"yard":
			return "YD"
		_:
			return "IN"


func _category_title(cat: String) -> String:
	match cat:
		"threat":
			return "THREAT ALERT"
		"logistics":
			return "BULOG DISPATCH"
		"yard":
			return "BUSHIPS / FRONTIER"
		_:
			return "ADMIRALTY SIGNAL"


func _rebuild_strip() -> void:
	if bubble_strip == null:
		return
	for sig_k in _bubble_btns.keys():
		var ob: Button = _bubble_btns[sig_k]
		if ob != null and is_instance_valid(ob):
			ob.queue_free()
	_bubble_btns.clear()

	var insert_at := 1
	for b in active_bubbles:
		var bd: Dictionary = b
		var sig := str(bd["sig"])
		var cat := str(bd["category"])
		var col := _category_color(cat)
		var btn := Button.new()
		btn.text = _category_tag(cat)
		btn.custom_minimum_size = Vector2(30.0, 28.0)
		btn.tooltip_text = "[%s] %s\nLeft-click: Inspect  |  Right-click: Dismiss" % [_category_title(cat), str(bd["text"])]
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(col.r * 0.22, col.g * 0.22, col.b * 0.22, 0.94)
		sb.border_color = col
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(14)
		sb.content_margin_left = 6.0
		sb.content_margin_right = 6.0
		sb.content_margin_top = 2.0
		sb.content_margin_bottom = 2.0
		btn.add_theme_stylebox_override("normal", sb)
		var sb_hov := sb.duplicate() as StyleBoxFlat
		sb_hov.bg_color = Color(col.r * 0.36, col.g * 0.36, col.b * 0.36, 0.98)
		btn.add_theme_stylebox_override("hover", sb_hov)
		btn.add_theme_color_override("font_color", col)
		btn.add_theme_font_size_override("font_size", 11)
		var cap_sig := sig
		btn.pressed.connect(func() -> void: open_bubble_card(cap_sig))
		btn.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton:
				var mb: InputEventMouseButton = ev
				if mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
					dismiss_bubble(cap_sig)
					accept_event()
		)
		bubble_strip.add_child(btn)
		bubble_strip.move_child(btn, insert_at)
		insert_at += 1
		_bubble_btns[sig] = btn

	if _clear_all_btn != null:
		_clear_all_btn.visible = active_bubbles.size() >= 2
	if _history_btn != null and state != null:
		_history_btn.text = "Log (%d)" % state.events_log.size()
	GameSettingsType.apply_scale_to_tree(bubble_strip)


func refresh_cic_theme() -> void:
	if _hint_lbl != null:
		_hint_lbl.add_theme_color_override("font_color", CicThemeType.token("text_dim"))
	if dispatch_card != null:
		dispatch_card.refresh_cic_theme()
	if history_card != null:
		history_card.refresh_cic_theme()
	_rebuild_strip()
