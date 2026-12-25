# Build 126 / Build 148: Stellaris-Style Dispatch Notification Bubble Bar, Popover Card
# & Opt-In Alert Filter System.
# Replaces the permanent Admiralty Dispatches panel on the 4X Star Map so the galaxy
# stays full-bleed. Left-click opens the dispatch card; right-click dismisses immediately.
class_name DispatchBubbleBar
extends Control

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const MilspecPanelType = preload("res://scripts/ui/milspec_panel.gd")
const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const CicPagedListType = preload("res://scripts/ui/cic_paged_list.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")

signal focus_system_requested(sys_id: String)
signal open_bureau_requested(tab_id: String)

const MAX_ACTIVE_BUBBLES := 8
const MAX_HISTORY_LINES := 24

const FILTER_DEFS := [
	{"id": "threat", "tag": "!", "label": "Threats & Combat", "desc": "Battles, pirate raids, sieges, blockades, wars, missing prospectors"},
	{"id": "politics", "tag": "PL", "label": "Politics & Diplomacy", "desc": "Admiralty Mandates, domestic cracks/rallies, treaties, minor polities"},
	{"id": "intel", "tag": "IN", "label": "ONI, Research & Surveys", "desc": "ONI dossiers/ops, BuRes breakthroughs, frontier surveys, general signals"},
	{"id": "yard", "tag": "YD", "label": "BuShips & Claim Stations", "desc": "Ship commissions, refits, shipyard upgrades, frontier claims"},
	{"id": "logistics", "tag": "LG", "label": "Military Convoys & PAX", "desc": "BuLog convoy deliveries, PAX officer transfers, colony convoys"},
	{"id": "detachments", "tag": "DT", "label": "Autonomous Detachments & Rejoins", "desc": "Autonomous ship patrols/interdictions and detachment rejoin updates (also controls Admiralty Cycle Briefing)"},
	{"id": "trade_routine", "tag": "TR", "label": "Merchant Arrivals & Monthly Econ", "desc": "Routine civilian merchant dockings, monthly BuLog ticks, convoy loading"},
	{"id": "fleet_moves", "tag": "MV", "label": "Fleet Arrival Notices", "desc": "Routine task force hyper-limit and wormhole arrival logs"},
]

var state: StrategicStateType
var active_bubbles: Array = []       # Array of Dictionaries
var dismissed_sigs: Dictionary = {}  # sig -> true
var seen_sigs: Dictionary = {}       # sig -> true
var open_card_sig := ""

var bubble_strip: HBoxContainer
var _hint_lbl: Label
var _clear_all_btn: Button
var _history_btn: Button
var _filter_btn: Button
var dispatch_card: MilspecPanelType
var _card_hdr_lbl: Label
var _card_body_lbl: RichTextLabel
var _card_action_btn: Button
var _card_bureau_btn: Button
var history_card: MilspecPanelType
var _history_pager: CicPagedListType
var _history_box: VBoxContainer
var _history_open := false
var filter_card: MilspecPanelType
var _filter_open := false
var _filter_checks: Dictionary = {}  # cat_id -> CheckBox
var _bubble_btns: Dictionary = {}    # sig -> Button
var _blink_sigs: Dictionary = {}     # sig -> true (BuRes breakthroughs)
var _bounce_sigs: Dictionary = {}    # sig -> true (Diplomatic proposals & Admiralty mandates)
var _bounce_base_y: Dictionary = {}  # sig -> float baseline Y inside bubble_strip
var _blink_t: float = 0.0
var _oni_banner_cb: CheckBox
var _hover_tip_card: MilspecPanelType
var _hover_tip_lbl: RichTextLabel
var _last_log_count: int = -1
var _last_log_sig: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false


func _ready() -> void:
	_build_ui()
	refresh_cic_theme()
	resized.connect(func() -> void: _bounce_base_y.clear())


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _blink_sigs.is_empty() and _bounce_sigs.is_empty():
		return
	_blink_t += delta
	if not _blink_sigs.is_empty():
		var pulse: float = 0.5 + 0.5 * sin(_blink_t * 7.5)
		var col := Color(0.55 + 0.45 * pulse, 1.0, 0.72 + 0.28 * pulse, 0.42 + 0.58 * pulse)
		for sig_k in _blink_sigs.keys():
			var btn: Button = _bubble_btns.get(sig_k, null) as Button
			if btn != null and is_instance_valid(btn):
				btn.modulate = col
	if not _bounce_sigs.is_empty():
		var wave: float = absf(sin(_blink_t * 5.2))
		var pulse_scale: float = 1.0 + 0.08 * wave
		var glow: float = 0.86 + 0.14 * wave
		for sig_b in _bounce_sigs.keys():
			var bbtn: Button = _bubble_btns.get(sig_b, null) as Button
			if bbtn != null and is_instance_valid(bbtn):
				bbtn.pivot_offset = bbtn.size * 0.5
				bbtn.scale = Vector2(pulse_scale, pulse_scale)
				if not _blink_sigs.has(sig_b):
					bbtn.modulate = Color(1.0, glow, glow, 1.0)


func _build_ui() -> void:
	var root_v := VBoxContainer.new()
	root_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_v.add_theme_constant_override("separation", 6)
	add_child(root_v)

	# Build 149: Instant 0ms Hover Preview Card for Dispatch Circles
	_hover_tip_card = MilspecPanelType.new(true, false, 10.0, 7.0)
	_hover_tip_card.bracket_length = 6.0
	_hover_tip_card.visible = false
	_hover_tip_card.top_level = true
	_hover_tip_card.z_index = 40
	_hover_tip_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_tip_card.custom_minimum_size = Vector2(290.0, 0.0)
	add_child(_hover_tip_card)
	_hover_tip_lbl = RichTextLabel.new()
	_hover_tip_lbl.bbcode_enabled = true
	_hover_tip_lbl.fit_content = true
	_hover_tip_lbl.scroll_active = false
	_hover_tip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_tip_lbl.custom_minimum_size = Vector2(270.0, 0.0)
	_hover_tip_lbl.add_theme_font_size_override("normal_font_size", 11)
	_hover_tip_card.add_child(_hover_tip_lbl)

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
	_history_btn.tooltip_text = "Toggle compact Admiralty Dispatch history log (all events remain logged here)."
	_history_btn.custom_minimum_size = Vector2(64.0, 26.0)
	_history_btn.pressed.connect(_toggle_history)
	bubble_strip.add_child(_history_btn)

	_filter_btn = Button.new()
	_filter_btn.text = "Alerts"
	_filter_btn.tooltip_text = "Choose which dispatch categories pop up as alert bubbles."
	_filter_btn.custom_minimum_size = Vector2(58.0, 26.0)
	_filter_btn.pressed.connect(_toggle_filter)
	bubble_strip.add_child(_filter_btn)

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
	_card_action_btn.text = "Go to System →"
	_card_action_btn.visible = false
	_card_action_btn.pressed.connect(_on_card_action_pressed)
	c_foot.add_child(_card_action_btn)

	_card_bureau_btn = Button.new()
	_card_bureau_btn.text = "Open Bureau →"
	_card_bureau_btn.visible = false
	_card_bureau_btn.pressed.connect(_on_card_bureau_pressed)
	c_foot.add_child(_card_bureau_btn)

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

	# Compact history popover (toggled via Log button — zero scroll!)
	history_card = MilspecPanelType.new(true, true, 12.0, 10.0)
	history_card.bracket_length = 7.0
	history_card.custom_minimum_size = Vector2(500.0, 0.0)
	history_card.visible = false
	root_v.add_child(history_card)

	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 6)
	history_card.add_child(hv)
	var hh := HBoxContainer.new()
	hh.add_theme_constant_override("separation", 6)
	hv.add_child(hh)
	var hl := Label.new()
	hl.text = "ADMIRALTY DISPATCH HISTORY (RECENT %d)" % MAX_HISTORY_LINES
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hl.add_theme_font_size_override("font_size", 11)
	hh.add_child(hl)
	_history_pager = CicPagedListType.new(10, 1, 3)
	_history_pager.custom_minimum_size = Vector2(470.0, 0.0)
	_history_pager.size_flags_vertical = Control.SIZE_FILL
	_history_pager.content_box.size_flags_vertical = Control.SIZE_FILL
	_history_pager.attach_pager_to(hh)
	var h_close := Button.new()
	h_close.text = "✕"
	h_close.pressed.connect(func() -> void:
		_history_open = false
		history_card.visible = false
	)
	hh.add_child(h_close)

	hv.add_child(_history_pager)
	_history_box = _history_pager.content_box as VBoxContainer

	# Build 148: Opt-In Alert Filter Popover (toggled via Alerts button — zero scroll!)
	filter_card = MilspecPanelType.new(true, true, 12.0, 10.0)
	filter_card.bracket_length = 7.0
	filter_card.custom_minimum_size = Vector2(430.0, 0.0)
	filter_card.visible = false
	root_v.add_child(filter_card)

	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 5)
	filter_card.add_child(fv)

	var fh := HBoxContainer.new()
	fv.add_child(fh)
	var fl := Label.new()
	fl.text = "DISPATCH ALERT FILTERS (OPT-IN BUBBLES)"
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fl.add_theme_font_size_override("font_size", 11)
	fl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	fh.add_child(fl)
	var f_close := Button.new()
	f_close.text = "✕"
	f_close.pressed.connect(func() -> void:
		_filter_open = false
		filter_card.visible = false
	)
	fh.add_child(f_close)

	var f_sub := Label.new()
	f_sub.text = "Unchecked categories stay silently recorded in Log without creating bubbles (Detachments also controls Cycle Briefing)."
	f_sub.add_theme_font_size_override("font_size", 10)
	f_sub.add_theme_color_override("font_color", CicThemeType.token("text_dim"))
	fv.add_child(f_sub)

	_filter_checks.clear()
	for fdef in FILTER_DEFS:
		var fid := str(fdef["id"])
		var fcol := _category_color(fid)
		var cb := CheckBox.new()
		cb.text = "[%s] %s" % [str(fdef["tag"]), str(fdef["label"])]
		cb.tooltip_text = str(fdef["desc"])
		cb.button_pressed = GameSettingsType.is_dispatch_category_enabled(fid)
		cb.add_theme_font_size_override("font_size", 11)
		cb.add_theme_color_override("font_color", fcol)
		var cap_fid := fid
		cb.toggled.connect(func(on: bool) -> void:
			GameSettingsType.set_dispatch_category_enabled(cap_fid, on)
			_reapply_filters()
		)
		fv.add_child(cb)
		_filter_checks[fid] = cb

	_oni_banner_cb = CheckBox.new()
	_oni_banner_cb.text = "Quarterly ONI Dossier Banner"
	_oni_banner_cb.tooltip_text = "Show the top-center banner when quarterly ONI intel dossiers arrive."
	_oni_banner_cb.button_pressed = GameSettingsType.is_oni_dossier_banner_enabled()
	_oni_banner_cb.add_theme_font_size_override("font_size", 11)
	_oni_banner_cb.add_theme_color_override("font_color", Color(0.95, 0.72, 1.0))
	_oni_banner_cb.toggled.connect(func(on: bool) -> void:
		GameSettingsType.set_oni_dossier_banner_enabled(on)
	)
	fv.add_child(_oni_banner_cb)

	var preset_row := HBoxContainer.new()
	preset_row.add_theme_constant_override("separation", 6)
	fv.add_child(preset_row)

	var p_ess := Button.new()
	p_ess.text = "Essential Only"
	p_ess.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_ess.tooltip_text = "Threats, Politics & ONI/Research only."
	p_ess.pressed.connect(func() -> void:
		_apply_filter_preset({"threat": true, "politics": true, "intel": true, "yard": false, "logistics": false, "detachments": false, "trade_routine": false, "fleet_moves": false})
	)
	preset_row.add_child(p_ess)

	var p_bal := Button.new()
	p_bal.text = "Balanced"
	p_bal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_bal.tooltip_text = "Default: hides routine merchant arrivals, monthly econ ticks, autonomous detachments & fleet moves."
	p_bal.pressed.connect(func() -> void:
		_apply_filter_preset(GameSettingsType.DEFAULT_DISPATCH_FILTERS.duplicate())
	)
	preset_row.add_child(p_bal)

	var p_all := Button.new()
	p_all.text = "All Alerts"
	p_all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_all.tooltip_text = "Enable bubbles for every dispatch category."
	p_all.pressed.connect(func() -> void:
		_apply_filter_preset({"threat": true, "politics": true, "intel": true, "yard": true, "logistics": true, "detachments": true, "trade_routine": true, "fleet_moves": true})
	)
	preset_row.add_child(p_all)


static func _ev_sig(ev: Dictionary) -> String:
	return "%s|%s|%s" % [str(ev.get("day", 0)), str(ev.get("date", "")), str(ev.get("text", ""))]


static func _classify_event(ev: Dictionary, st: StrategicStateType) -> Dictionary:
	var raw_text := str(ev.get("text", ""))
	var kind_s := str(ev.get("kind", "info"))
	var up := raw_text.to_upper()

	var cat := "intel"
	if up.contains("DETACHMENT REJOINED") or up.begins_with("AUTONOMOUS "):
		cat = "detachments"
	elif kind_s == "battle" or kind_s == "alert" or up.contains("PIRATE") or up.contains("SIEGE") or up.contains("BLOCKADE") or up.contains("MISSING PROSPECTOR") or up.contains("AMBUSH") or up.contains("RAID") or up.contains("WAR") or up.contains("CASUALTY") or up.contains("SENSOR CONTACT") or up.contains("DELAYED"):
		cat = "threat"
	elif up.begins_with("TRADE ARRIVAL:") or up.begins_with("MONTHLY BULOG REPORT:") or up.begins_with("BULOG CONVOY LOADING:") or up.begins_with("BULOG CONVOY DEPARTED:") or up.begins_with("BULOG REQUEST RECEIVED:") or (up.begins_with("BULOG COURIER:") and not up.contains("FAILED")):
		cat = "trade_routine"
	elif kind_s == "move":
		cat = "fleet_moves"
	elif up.contains("ADMIRALTY MANDATE") or up.contains("COALITION") or up.contains("DOMESTIC") or up.contains("PETITION") or up.contains("DIPLO") or up.contains("TREATY") or up.contains("ENVOY") or up.contains("POLITY") or up.contains("PATRON") or up.contains("HIGH COMMAND") or up.contains("FIRST SPACE LORD"):
		cat = "politics"
	elif up.contains("SHIPYARD") or up.contains("REFIT") or up.contains("COMMISSION") or up.contains("CLAIM") or up.contains("BUSHIPS") or up.contains("DRY") or up.contains("DESIGN APPROVED"):
		cat = "yard"
	elif kind_s == "econ" or up.contains("CONVOY") or up.contains("BULOG") or up.contains("DEPOT") or up.contains("SUPPLY") or up.contains("PAX"):
		cat = "logistics"

	var b_tab := ""
	if up.contains("COMMAND SPAN"):
		b_tab = "budget"
	elif up.contains("ONI") or up.contains("DOSSIER"):
		b_tab = "oni"
	elif up.contains("BURES") or up.contains("RESEARCH") or up.contains("BREAKTHROUGH"):
		b_tab = "bures"
	elif cat == "politics" or up.contains("DIPLO") or up.contains("TREATY") or up.contains("ENVOY") or up.contains("POLITY"):
		b_tab = "diplomacy"
	elif up.contains("BUPERS") or up.contains("ADMIRAL") or up.contains("OFFICER") or up.contains("PAX"):
		b_tab = "bupers"
	elif up.contains("BUDGET") or up.contains("DEBT") or up.contains("TREASURY"):
		b_tab = "budget"
	elif cat == "logistics" or cat == "trade_routine":
		b_tab = "bulog"
	elif cat == "yard":
		b_tab = "buships"
	elif up.contains("PIRATE") or up.contains("CONTACT") or up.contains("INTEL") or up.contains("SCOUT") or up.contains("SURVEY"):
		b_tab = "oni"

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
		"blink": raw_text.contains("BuRes BREAKTHROUGH"),
		"bounce": raw_text.contains("DIPLOMATIC DISPATCH (") or raw_text.contains("NEW ADMIRALTY MANDATE (") or raw_text.contains("ADMIRALTY COMMAND SPAN EXCEEDED"),
	}


func _apply_filter_preset(preset_map: Dictionary) -> void:
	GameSettingsType.set_dispatch_filters(preset_map)
	_sync_filter_checkboxes()
	_reapply_filters()


func _sync_filter_checkboxes() -> void:
	var f := GameSettingsType.dispatch_filters()
	for fid in _filter_checks.keys():
		var cb: CheckBox = _filter_checks[fid] as CheckBox
		if cb != null:
			cb.set_pressed_no_signal(bool(f.get(fid, true)))


func _reapply_filters() -> void:
	var kept: Array = []
	for b in active_bubbles:
		var bd: Dictionary = b
		if GameSettingsType.is_dispatch_category_enabled(str(bd.get("category", "intel"))):
			kept.append(bd)
	active_bubbles = kept
	if open_card_sig != "":
		var still_there := false
		for b2 in active_bubbles:
			if str((b2 as Dictionary)["sig"]) == open_card_sig:
				still_there = true
				break
		if not still_there:
			open_card_sig = ""
			if dispatch_card != null:
				dispatch_card.visible = false
	_rebuild_strip()


func reset_for_state(st: StrategicStateType) -> void:
	state = st
	active_bubbles.clear()
	dismissed_sigs.clear()
	seen_sigs.clear()
	open_card_sig = ""
	_history_open = false
	_filter_open = false
	_last_log_count = -1
	_last_log_sig = ""
	if dispatch_card != null:
		dispatch_card.visible = false
	if history_card != null:
		history_card.visible = false
	if filter_card != null:
		filter_card.visible = false
	if _history_pager != null:
		_history_pager.reset_page()
	_sync_filter_checkboxes()
	if st == null:
		_rebuild_strip()
		return
	var logs: Array = st.events_log
	var seeded := 0
	for i in range(logs.size()):
		if typeof(logs[i]) != TYPE_DICTIONARY:
			continue
		var ev: Dictionary = logs[i]
		var sig := _ev_sig(ev)
		seen_sigs[sig] = true
		if seeded < 4:
			var info := _classify_event(ev, st)
			if GameSettingsType.is_dispatch_category_enabled(str(info["category"])):
				active_bubbles.append(info)
				seeded += 1
	_rebuild_strip()
	_refresh_history()


func sync_from_state(st: StrategicStateType) -> void:
	if st != null:
		state = st
	if state == null:
		return
	var logs: Array = state.events_log
	var log_cnt: int = logs.size()
	var top_sig: String = _ev_sig(logs[0] as Dictionary) if (log_cnt > 0 and typeof(logs[0]) == TYPE_DICTIONARY) else ""
	if log_cnt == _last_log_count and top_sig == _last_log_sig:
		return
	_last_log_count = log_cnt
	_last_log_sig = top_sig
	var added := false
	var scan := mini(18, log_cnt)
	var fresh_items: Array = []
	for i in range(scan):
		if typeof(logs[i]) != TYPE_DICTIONARY:
			continue
		var ev: Dictionary = logs[i]
		var sig := _ev_sig(ev)
		if seen_sigs.has(sig) or dismissed_sigs.has(sig):
			continue
		seen_sigs[sig] = true
		var info := _classify_event(ev, state)
		if GameSettingsType.is_dispatch_category_enabled(str(info["category"])):
			fresh_items.append(info)
	if not fresh_items.is_empty():
		added = true
		for j in range(fresh_items.size() - 1, -1, -1):
			active_bubbles.push_front(fresh_items[j])
		if active_bubbles.size() > MAX_ACTIVE_BUBBLES:
			active_bubbles.resize(MAX_ACTIVE_BUBBLES)
	if added:
		_rebuild_strip()
	if _history_open:
		_refresh_history()
	if _history_btn != null:
		_history_btn.text = "Log (%d)" % log_cnt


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
	_filter_open = false
	if dispatch_card != null:
		dispatch_card.visible = false
	if history_card != null:
		history_card.visible = false
	if filter_card != null:
		filter_card.visible = false


func has_open_popover() -> bool:
	return (dispatch_card != null and dispatch_card.visible) or (history_card != null and history_card.visible) or (filter_card != null and filter_card.visible)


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
	_filter_open = false
	if history_card != null:
		history_card.visible = false
	if filter_card != null:
		filter_card.visible = false
	open_card_sig = sig
	var cat := str(target_b["category"])
	var hdr_col := _category_color(cat)
	var cat_name := _category_title(cat)
	if _card_hdr_lbl != null:
		_card_hdr_lbl.text = "[%s]  ·  %s" % [cat_name, str(target_b["date"])]
		_card_hdr_lbl.add_theme_color_override("font_color", hdr_col)
	if _card_body_lbl != null:
		_card_body_lbl.text = str(target_b["text"])
	var sid := str(target_b.get("sys_id", ""))
	var btab := str(target_b.get("bureau_tab", ""))
	if btab == "" and sid == "":
		btab = "oni"
	var has_sys := sid != "" and state != null and state.systems.has(sid)
	if _card_action_btn != null:
		if has_sys:
			var sname := str((state.systems[sid] as Dictionary)["name"])
			_card_action_btn.text = "Go to %s →" % sname
			_card_action_btn.visible = true
		else:
			_card_action_btn.visible = false
	if _card_bureau_btn != null:
		if btab != "":
			_card_bureau_btn.text = "Open %s →" % _bureau_display_name(btab)
			_card_bureau_btn.visible = true
		else:
			_card_bureau_btn.visible = false
	if dispatch_card != null:
		dispatch_card.visible = true
		dispatch_card.refresh_cic_theme()
		GameSettingsType.apply_scale_to_tree(dispatch_card)


static func _bureau_display_name(btab: String) -> String:
	match btab:
		"diplomacy": return "Diplomacy"
		"bures": return "BuRes"
		"buships": return "BuShips"
		"bulog": return "BuLog"
		"bupers": return "BuPers"
		"budget": return "Budget"
		"oni": return "ONI"
		_: return btab.to_upper()


func _on_card_action_pressed() -> void:
	for b in active_bubbles:
		var bd: Dictionary = b
		if str(bd["sig"]) == open_card_sig:
			var sid := str(bd.get("sys_id", ""))
			if sid != "":
				focus_system_requested.emit(sid)
				close_popovers()
				return


func _on_card_bureau_pressed() -> void:
	for b in active_bubbles:
		var bd: Dictionary = b
		if str(bd["sig"]) == open_card_sig:
			var btab := str(bd.get("bureau_tab", ""))
			if btab == "":
				btab = "oni"
			open_bureau_requested.emit(btab)
			close_popovers()
			return


func _toggle_history() -> void:
	_history_open = not _history_open
	if _history_open:
		open_card_sig = ""
		_filter_open = false
		if dispatch_card != null:
			dispatch_card.visible = false
		if filter_card != null:
			filter_card.visible = false
		_refresh_history()
	if history_card != null:
		history_card.visible = _history_open
		if _history_open:
			history_card.refresh_cic_theme()
			GameSettingsType.apply_scale_to_tree(history_card)


func _toggle_filter() -> void:
	_filter_open = not _filter_open
	if _filter_open:
		open_card_sig = ""
		_history_open = false
		if dispatch_card != null:
			dispatch_card.visible = false
		if history_card != null:
			history_card.visible = false
		_sync_filter_checkboxes()
	if filter_card != null:
		filter_card.visible = _filter_open
		if _filter_open:
			filter_card.refresh_cic_theme()
			GameSettingsType.apply_scale_to_tree(filter_card)


func _refresh_history() -> void:
	if _history_box == null or state == null:
		return
	CicWidgetsType.clear_children(_history_box)
	var cnt: int = mini(MAX_HISTORY_LINES, state.events_log.size())
	if cnt <= 0:
		var empty_l := Label.new()
		empty_l.text = "No admiralty dispatches recorded yet."
		empty_l.add_theme_font_size_override("font_size", 11)
		empty_l.add_theme_color_override("font_color", CicThemeType.token("text_dim"))
		_history_box.add_child(empty_l)
	else:
		for i in range(cnt):
			var ev_raw: Variant = state.events_log[i]
			if typeof(ev_raw) != TYPE_DICTIONARY:
				continue
			var ev: Dictionary = ev_raw
			var info: Dictionary = _classify_event(ev, state)
			var col: Color = _category_color(str(info.get("category", "intel")))
			var lbl := Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.add_theme_font_size_override("font_size", 11)
			lbl.add_theme_color_override("font_color", col)
			lbl.text = "[%s] %s" % [str(ev.get("date", "")), str(ev.get("text", ""))]
			_history_box.add_child(lbl)
	if _history_pager != null:
		_history_pager.sync_pages()


func _category_color(cat: String) -> Color:
	match cat:
		"threat":
			return CicThemeType.token("alert")
		"politics":
			return Color(0.84, 0.66, 1.0)
		"logistics":
			return CicThemeType.token("accent_secondary")
		"detachments":
			return Color(0.45, 0.92, 0.86)
		"trade_routine":
			return Color(0.86, 0.72, 0.42)
		"yard":
			return CicThemeType.token("good")
		"fleet_moves":
			return Color(0.56, 0.80, 0.94)
		_:
			return CicThemeType.token("accent_primary")


func _category_tag(cat: String) -> String:
	match cat:
		"threat":
			return "!"
		"politics":
			return "PL"
		"logistics":
			return "LG"
		"detachments":
			return "DT"
		"trade_routine":
			return "TR"
		"yard":
			return "YD"
		"fleet_moves":
			return "MV"
		_:
			return "IN"


func _category_title(cat: String) -> String:
	match cat:
		"threat":
			return "THREAT ALERT"
		"politics":
			return "POLITICS & DIPLOMACY"
		"logistics":
			return "BULOG / PAX DISPATCH"
		"detachments":
			return "AUTONOMOUS DETACHMENT"
		"trade_routine":
			return "MERCHANT / ECON TICK"
		"yard":
			return "BUSHIPS / FRONTIER"
		"fleet_moves":
			return "FLEET MOVEMENT"
		_:
			return "ADMIRALTY SIGNAL"


func _rebuild_strip() -> void:
	if bubble_strip == null:
		return
	_hide_hover_tip()
	for sig_k in _bubble_btns.keys():
		var ob: Button = _bubble_btns[sig_k]
		if ob != null and is_instance_valid(ob):
			if ob.get_parent() != null:
				ob.get_parent().remove_child(ob)
			ob.queue_free()
	_bubble_btns.clear()
	_blink_sigs.clear()
	_bounce_sigs.clear()
	_bounce_base_y.clear()

	var insert_at := 1
	for b in active_bubbles:
		var bd: Dictionary = b
		var sig := str(bd["sig"])
		var cat := str(bd["category"])
		var col := _category_color(cat)
		var btn := Button.new()
		btn.text = _category_tag(cat)
		btn.custom_minimum_size = Vector2(30.0, 28.0)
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
		var cap_btn := btn
		var cap_cat := cat
		var cap_date := str(bd.get("date", ""))
		var cap_txt := str(bd.get("text", ""))
		btn.mouse_entered.connect(func() -> void: _show_hover_tip(cap_btn, cap_cat, cap_date, cap_txt))
		btn.mouse_exited.connect(func() -> void: _hide_hover_tip())
		btn.pressed.connect(func() -> void:
			_hide_hover_tip()
			open_bubble_card(cap_sig)
		)
		btn.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton:
				var mb: InputEventMouseButton = ev
				if mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
					_hide_hover_tip()
					dismiss_bubble(cap_sig)
					accept_event()
		)
		bubble_strip.add_child(btn)
		bubble_strip.move_child(btn, insert_at)
		insert_at += 1
		_bubble_btns[sig] = btn
		if bool(bd.get("blink", false)):
			_blink_sigs[sig] = true
		if bool(bd.get("bounce", false)):
			_bounce_sigs[sig] = true

	if _clear_all_btn != null:
		_clear_all_btn.visible = active_bubbles.size() >= 2
	if _history_btn != null and state != null:
		_history_btn.text = "Log (%d)" % state.events_log.size()
	if _filter_btn != null:
		var enabled_cnt := 0
		var f := GameSettingsType.dispatch_filters()
		for k in f.keys():
			if bool(f[k]):
				enabled_cnt += 1
		_filter_btn.text = "Alerts (%d/%d)" % [enabled_cnt, FILTER_DEFS.size()]
	GameSettingsType.apply_scale_to_tree(bubble_strip)


func _show_hover_tip(btn: Button, cat: String, date_s: String, body_txt: String) -> void:
	if _hover_tip_card == null or _hover_tip_lbl == null or btn == null or not is_instance_valid(btn):
		return
	var col := _category_color(cat)
	var hdr_hex := col.to_html(false)
	var d_part := "  [color=#8fa4b8]%s[/color]" % date_s if date_s != "" else ""
	_hover_tip_lbl.text = "[color=#%s][b]%s[/b][/color]%s\n%s\n[color=#7f96ac]Left-click: Inspect  ·  Right-click: Dismiss[/color]" % [
		hdr_hex, _category_title(cat), d_part, body_txt]
	_hover_tip_card.size = Vector2(310.0, 0.0)
	var vp_w: float = get_viewport_rect().size.x if is_inside_tree() else 1920.0
	var gpos := btn.global_position
	var tip_x := clampf(gpos.x, 8.0, maxf(8.0, vp_w - 324.0))
	var tip_y := gpos.y + btn.size.y + 6.0
	_hover_tip_card.global_position = Vector2(tip_x, tip_y)
	_hover_tip_card.visible = true


func _hide_hover_tip() -> void:
	if _hover_tip_card != null:
		_hover_tip_card.visible = false


func refresh_cic_theme() -> void:
	if _hint_lbl != null:
		_hint_lbl.add_theme_color_override("font_color", CicThemeType.token("text_dim"))
	if dispatch_card != null:
		dispatch_card.refresh_cic_theme()
	if history_card != null:
		history_card.refresh_cic_theme()
	if filter_card != null:
		filter_card.refresh_cic_theme()
	if _hover_tip_card != null:
		_hover_tip_card.refresh_cic_theme()
	_rebuild_strip()
