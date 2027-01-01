# Build 118: Campaign Objectives Tracker & Victory / Defeat Proclamation Modal.
class_name VictoryModal
extends Control

signal closed
signal return_to_menu_requested

const ConquestSystemType = preload("res://scripts/strategic/conquest_system.gd")
const SpotlightChronicleType = preload("res://scripts/strategic/spotlight_chronicle.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const CicPagedListType = preload("res://scripts/ui/cic_paged_list.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const SettingsOverlayType = preload("res://scripts/ui/settings_overlay.gd")
const PauseMenuOverlayType = preload("res://scripts/ui/pause_menu_overlay.gd")

var state = null
var is_proclamation_mode := false
var _active_tab := "objectives"  # Build 141: "objectives" | "history"

var backdrop: ColorRect
var card_panel: PanelContainer
var title_lbl: Label
var subtitle_lbl: Label
var summary_lbl: RichTextLabel
var stats_lbl: RichTextLabel
var tab_objectives_btn: Button
var tab_history_btn: Button
var tracks_pager: CicPagedListType
var tracks_box: VBoxContainer
var continue_btn: Button
var menu_btn: Button


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop = ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.01, 0.02, 0.05, 0.78)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	card_panel = PanelContainer.new()
	card_panel.custom_minimum_size = Vector2(740, 520)
	card_panel.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.35, 0.85, 1.0, 0.92), 0.28, 3, 16.0, 14.0))
	center.add_child(card_panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	card_panel.add_child(root_v)

	var hdr_strip := CicWidgetsType.make_header_strip(Color(1.0, 0.88, 0.42), 12.0, 8.0)
	root_v.add_child(hdr_strip)
	var hdr_v := VBoxContainer.new()
	hdr_v.add_theme_constant_override("separation", 2)
	hdr_strip.add_child(hdr_v)

	title_lbl = Label.new()
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 22)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	CicThemeType.apply_bold(title_lbl)
	hdr_v.add_child(title_lbl)

	subtitle_lbl = Label.new()
	subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_lbl.add_theme_font_size_override("font_size", 13)
	subtitle_lbl.add_theme_color_override("font_color", Color(0.72, 0.86, 0.98))
	hdr_v.add_child(subtitle_lbl)

	summary_lbl = RichTextLabel.new()
	summary_lbl.bbcode_enabled = true
	summary_lbl.fit_content = true
	summary_lbl.scroll_active = false
	summary_lbl.add_theme_font_size_override("normal_font_size", 13)
	root_v.add_child(summary_lbl)

	var tab_row := HBoxContainer.new()
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_row.add_theme_constant_override("separation", 10)
	root_v.add_child(tab_row)

	tab_objectives_btn = Button.new()
	tab_objectives_btn.text = "Victory Objectives"
	tab_objectives_btn.custom_minimum_size = Vector2(190, 30)
	tab_objectives_btn.pressed.connect(func() -> void:
		_active_tab = "objectives"
		if tracks_pager != null:
			tracks_pager.page_idx = 0
		refresh()
	)
	tab_row.add_child(tab_objectives_btn)

	tab_history_btn = Button.new()
	tab_history_btn.text = "Naval History Ledger"
	tab_history_btn.custom_minimum_size = Vector2(190, 30)
	tab_history_btn.pressed.connect(func() -> void:
		_active_tab = "history"
		if tracks_pager != null:
			tracks_pager.page_idx = 0
		refresh()
	)
	tab_row.add_child(tab_history_btn)

	tracks_pager = CicPagedListType.new(4, 1, 8)
	root_v.add_child(tracks_pager)
	tracks_pager.attach_pager_to(tab_row)
	tracks_box = tracks_pager.content_box as VBoxContainer

	stats_lbl = RichTextLabel.new()
	stats_lbl.bbcode_enabled = true
	stats_lbl.fit_content = true
	stats_lbl.scroll_active = false
	stats_lbl.add_theme_font_size_override("normal_font_size", 12)
	root_v.add_child(stats_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	root_v.add_child(btn_row)

	continue_btn = Button.new()
	continue_btn.custom_minimum_size = Vector2(220, 36)
	continue_btn.text = "Close (Esc)"
	continue_btn.pressed.connect(_on_continue_pressed)
	btn_row.add_child(continue_btn)

	menu_btn = Button.new()
	menu_btn.custom_minimum_size = Vector2(200, 36)
	menu_btn.text = "Return to Main Menu"
	menu_btn.modulate = Color(1.0, 0.72, 0.55)
	menu_btn.pressed.connect(_on_menu_pressed)
	btn_row.add_child(menu_btn)


func open_objectives(st, start_tab: String = "objectives") -> void:
	state = st
	is_proclamation_mode = false
	_active_tab = start_tab if start_tab in ["objectives", "history"] else "objectives"
	if tracks_pager != null:
		tracks_pager.page_idx = 0
	refresh()
	visible = true
	move_to_front()
	GameSettingsType.apply_scale_to_tree(self)


func open_proclamation(st) -> void:
	state = st
	is_proclamation_mode = true
	_active_tab = "objectives"
	if tracks_pager != null:
		tracks_pager.page_idx = 0
	refresh()
	visible = true
	move_to_front()
	GameSettingsType.apply_scale_to_tree(self)


func close_modal() -> void:
	if state != null and is_proclamation_mode:
		var vs := ConquestSystemType.ensure_victory_state(state)
		vs["acknowledged"] = true
	visible = false
	closed.emit()


func refresh() -> void:
	if state == null or title_lbl == null:
		return
	var vs := ConquestSystemType.ensure_victory_state(state)
	var obj := ConquestSystemType.evaluate_objectives(state, str(state.player_faction))
	var st_val := str(vs.get("status", "active"))
	var sb: StyleBoxFlat = card_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if st_val == "victory":
		title_lbl.text = str(vs.get("title", "CAMPAIGN VICTORY!"))
		title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.38))
		subtitle_lbl.text = "Achieved on %s  ·  Any Victory Path completes the Grand Campaign" % str(state.date_string())
		summary_lbl.text = "[center][color=#c8ffdf]%s[/color][/center]" % str(vs.get("summary", ""))
		if sb != null:
			sb.border_color = Color(1.0, 0.86, 0.35, 0.95)
		continue_btn.text = "Continue Sandbox Campaign" if is_proclamation_mode else "Close (Esc)"
		continue_btn.visible = true
		menu_btn.visible = is_proclamation_mode
	elif st_val == "defeat":
		title_lbl.text = str(vs.get("title", "IMPERIAL COLLAPSE — DEFEAT"))
		title_lbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.42))
		subtitle_lbl.text = "Campaign Ended on %s" % str(state.date_string())
		summary_lbl.text = "[center][color=#ffb0b0]%s[/color][/center]" % str(vs.get("summary", ""))
		if sb != null:
			sb.border_color = Color(1.0, 0.36, 0.36, 0.95)
		continue_btn.text = "Observe Galaxy"
		continue_btn.visible = true
		menu_btn.visible = true
	else:
		title_lbl.text = "CAMPAIGN VICTORY OBJECTIVES"
		title_lbl.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
		subtitle_lbl.text = "Achieve any one of the three Grand Strategy paths below to claim Galactic Victory"
		summary_lbl.text = "[center][color=#9bc4de]Hold uncontested orbit over enemy worlds to Blockade (-75%% output) and launch Orbital Sieges to conquer star systems.[/color][/center]"
		if sb != null:
			sb.border_color = Color(0.35, 0.85, 1.0, 0.90)
		continue_btn.text = "Close (Esc)"
		continue_btn.visible = true
		menu_btn.visible = false

	if tab_objectives_btn != null:
		tab_objectives_btn.modulate = Color(0.55, 0.95, 1.0) if _active_tab == "objectives" else Color(0.70, 0.78, 0.86)
	if tab_history_btn != null:
		var h_count: int = state.naval_history.size()
		tab_history_btn.text = "Naval History Ledger (%d)" % h_count if h_count > 0 else "Naval History Ledger"
		tab_history_btn.modulate = Color(1.0, 0.88, 0.45) if _active_tab == "history" else Color(0.70, 0.78, 0.86)

	CicWidgetsType.clear_children(tracks_box)

	var owned_sys := int(obj["owned_systems"])
	var surv_r := int(obj["surviving_rivals"])
	var allied_r := int(obj["allied_rivals"])
	var owned_y := int(obj["owned_shipyards"])
	var ann_g := float(obj["est_annual_gross"])
	var appr := float(obj["approval"])
	var pb_left := int(obj["pirate_bases_left"])

	if _active_tab == "history":
		_render_naval_history()
	else:
		if st_val == "victory" or st_val == "defeat":
			_render_epilogue_card(st_val, vs, obj)
		_add_track_card(
			"1. GALACTIC DOMINION (Military Conquest)",
			float(obj["dominion_pct"]),
			bool(obj["dominion_met"]),
			Color(1.0, 0.48, 0.42),
			"Control %d / %d Star Systems  OR  eliminate all rival major empires (%d surviving)." % [
				owned_sys, int(obj.get("dominion_target", ConquestSystemType.dominion_systems_target(state))), surv_r]
		)
		_add_track_card(
			"2. COMMERCIAL & NAVAL HEGEMONY (Economic Supremacy)",
			float(obj["hegemony_pct"]),
			bool(obj["hegemony_met"]),
			Color(1.0, 0.86, 0.38),
			"Systems: %d/%d  ·  Annual Revenue: %.0f/%.0f Cr  ·  Approval: %.0f%%/%.0f%%  ·  Shipyards: %d/%d" % [
				owned_sys, int(obj.get("hegemony_target", ConquestSystemType.hegemony_systems_target(state))),
				ann_g, float(obj.get("hegemony_budget_target", ConquestSystemType.hegemony_budget_target(state))),
				appr, ConquestSystemType.VICTORY_HEGEMONY_APPROVAL,
				owned_y, ConquestSystemType.VICTORY_HEGEMONY_SHIPYARDS]
		)
		_add_track_card(
			"3. GRAND COALITION (Diplomatic Triumph)",
			float(obj["diplomatic_pct"]),
			bool(obj["diplomatic_met"]),
			Color(0.42, 0.96, 0.72),
			"Systems: %d/%d  ·  Approval: %.0f%%/%.0f%%  ·  Trade/NAP Pacts: %d/%d rivals  ·  Pirate Bases Left: %d" % [
				owned_sys, int(obj.get("diplomatic_target", ConquestSystemType.diplomatic_systems_target(state))),
				appr, ConquestSystemType.VICTORY_DIPLO_APPROVAL,
				allied_r, surv_r, pb_left]
		)

	stats_lbl.text = "[color=#88b4d2][b]IMPERIAL LEDGER:[/b]  Systems Held: %d/%d  ·  Conquered: %d  ·  Enemy Capitals Captured: %d  ·  Empires Defeated: %d  ·  Active Fleets: %d (%d Warships)  ·  Active Sieges: %d  ·  Our Systems Blockaded: %d[/color]" % [
		owned_sys, int(obj["total_systems"]), int(obj["systems_conquered"]), int(obj["capitals_captured"]),
		int(obj["empires_eliminated"]), int(obj["fleet_count"]), int(obj["ship_count"]),
		int(obj["active_sieges_ours"]), int(obj["blockaded_ours"])]

	if tracks_pager != null:
		tracks_pager.items_per_page = 4 if _active_tab == "objectives" else 8
		tracks_pager.sync_pages()


func _render_naval_history() -> void:
	var nh: Dictionary = state.naval_history_summary()
	var sum_pc := PanelContainer.new()
	var sum_sb := StyleBoxFlat.new()
	sum_sb.bg_color = Color(0.07, 0.11, 0.19, 0.94)
	sum_sb.border_color = Color(0.95, 0.82, 0.38, 0.55)
	sum_sb.set_border_width_all(1)
	sum_sb.set_corner_radius_all(5)
	sum_sb.set_content_margin_all(10)
	sum_pc.add_theme_stylebox_override("panel", sum_sb)
	tracks_box.add_child(sum_pc)
	var sum_rt := RichTextLabel.new()
	sum_rt.bbcode_enabled = true
	sum_rt.fit_content = true
	sum_rt.scroll_active = false
	sum_rt.add_theme_font_size_override("normal_font_size", 12)
	sum_rt.text = "[color=#ffd966][b]WAR RECORD[/b][/color]  ·  Battles: [color=#70ffaa]%d W[/color] / [color=#ff7a70]%d L[/color]  ·  Enemy Destroyed: [color=#ffbb66]%d[/color]  ·  Ships Lost: [color=#ff8a80]%d[/color]  ·  Prizes Taken: [color=#6ee7ff]%d[/color]  ·  Systems Conquered: [color=#c8ff8c]%d[/color]" % [
		int(nh.get("wins", 0)), int(nh.get("losses", 0)),
		int(nh.get("enemy_destroyed", 0)), int(nh.get("ships_lost", 0)),
		int(nh.get("prizes", 0)), int(nh.get("conquests", 0))]
	sum_pc.add_child(sum_rt)

	# Build 149 (Slice B): Spotlight Cast Service Chronicle & Nemesis Dossier + Copy Button
	var ch_v := SpotlightChronicleType.ensure_chronicle(state)
	var cast_v: Dictionary = ch_v.get("cast", {})
	var nems_v: Array = ch_v.get("nemeses", [])
	var wl_v: Dictionary = ch_v.get("war_ledger", {})
	var wl_fought_v: int = int(wl_v.get("battles_fought", 0))
	if not cast_v.is_empty() or not nems_v.is_empty() or wl_fought_v > 0:
		var ch_pc := PanelContainer.new()
		var ch_sb := StyleBoxFlat.new()
		ch_sb.bg_color = Color(0.06, 0.10, 0.17, 0.94)
		ch_sb.border_color = Color(0.95, 0.80, 0.36, 0.62)
		ch_sb.set_border_width_all(1)
		ch_sb.set_corner_radius_all(5)
		ch_sb.set_content_margin_all(10)
		ch_pc.add_theme_stylebox_override("panel", ch_sb)
		tracks_box.add_child(ch_pc)
		var ch_vb := VBoxContainer.new()
		ch_vb.add_theme_constant_override("separation", 6)
		ch_pc.add_child(ch_vb)
		var ch_hdr := HBoxContainer.new()
		ch_vb.add_child(ch_hdr)
		var ch_title := Label.new()
		ch_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var rec_sfx: String = (" · %dW-%dL" % [int(wl_v.get("victories", 0)), int(wl_v.get("defeats", 0))]) if wl_fought_v > 0 else ""
		ch_title.text = "ADMIRALTY SERVICE CHRONICLE (%d SPOTLIGHT OFFICERS · %d NEMESES%s)" % [cast_v.size(), nems_v.size(), rec_sfx]
		ch_title.add_theme_font_size_override("font_size", 12)
		ch_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
		ch_hdr.add_child(ch_title)
		var copy_btn := Button.new()
		copy_btn.text = "Copy Chronicle"
		copy_btn.tooltip_text = "Copy the formatted Service Chronicle, War Ledger & Nemesis Dossier to clipboard."
		copy_btn.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
		copy_btn.pressed.connect(func() -> void:
			DisplayServer.clipboard_set(SpotlightChronicleType.build_shareable_chronicle_text(state))
			copy_btn.text = "Copied!"
		)
		ch_hdr.add_child(copy_btn)
		var clines := PackedStringArray()
		var wl_v_bb: String = SpotlightChronicleType.format_war_ledger_bbcode(state, 8)
		if wl_v_bb != "":
			clines.append(wl_v_bb)
			clines.append("")
		for oid_v in cast_v.keys():
			var rv: Dictionary = cast_v[oid_v]
			var tlv: Array = rv.get("timeline", [])
			var latest_s := ""
			if not tlv.is_empty():
				var lev: Dictionary = tlv[tlv.size() - 1]
				latest_s = " — [%s] %s" % [str(lev.get("date", "")), str(lev.get("text", ""))]
			clines.append("• [color=#ffe680][b]%s %s[/b][/color] (%s)%s" % [
				str(rv.get("rank_title", "CO")), str(rv.get("name", "?")), str(rv.get("ship_name", "?")), latest_s])
		for nv_i in nems_v:
			var nv: Dictionary = nv_i
			clines.append("• [color=#ff9e8e][b]Nemesis: %s %s[/b][/color] [%s] — Clashes: %d (W:%d / L:%d)" % [
				str(nv.get("title", "")), str(nv.get("name", "?")), str(nv.get("faction", "")).to_upper(),
				int(nv.get("encounters", 0)), int(nv.get("wins_against_player", 0)), int(nv.get("losses_to_player", 0))])
		var ch_rt := RichTextLabel.new()
		ch_rt.bbcode_enabled = true
		ch_rt.fit_content = true
		ch_rt.scroll_active = false
		ch_rt.add_theme_font_size_override("normal_font_size", 11)
		ch_rt.text = "\n".join(clines)
		ch_vb.add_child(ch_rt)

	var aces: Array = nh.get("aces", [])
	if not aces.is_empty():
		var ace_pc := PanelContainer.new()
		var ace_sb := StyleBoxFlat.new()
		ace_sb.bg_color = Color(0.06, 0.10, 0.17, 0.92)
		ace_sb.border_color = Color(0.45, 0.85, 1.0, 0.45)
		ace_sb.set_border_width_all(1)
		ace_sb.set_corner_radius_all(5)
		ace_sb.set_content_margin_all(10)
		ace_pc.add_theme_stylebox_override("panel", ace_sb)
		tracks_box.add_child(ace_pc)
		var lines := PackedStringArray(["[color=#80e5ff][b]DISTINGUISHED OFFICERS & ADMIRALS[/b][/color]"])
		for a_item in aces:
			var a: Dictionary = a_item
			lines.append("• [b]%s[/b] (%s · %s · %d XP) — %s" % [
				str(a.get("name", "Officer")), str(a.get("role", "CO")),
				str(a.get("grade", "AVG")), int(a.get("xp", 0)), str(a.get("assignment", ""))])
		var ace_rt := RichTextLabel.new()
		ace_rt.bbcode_enabled = true
		ace_rt.fit_content = true
		ace_rt.scroll_active = false
		ace_rt.add_theme_font_size_override("normal_font_size", 12)
		ace_rt.text = "\n".join(lines)
		ace_pc.add_child(ace_rt)

	var events: Array = state.naval_history
	if events.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "No fleet actions or conquests recorded yet. Fight tactical battles or conquer systems to build your Naval History Ledger."
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_size_override("font_size", 12)
		empty_lbl.add_theme_color_override("font_color", Color(0.68, 0.78, 0.88))
		tracks_box.add_child(empty_lbl)
		return

	var hdr := Label.new()
	hdr.text = "CHRONOLOGICAL WAR LOG (NEWEST FIRST)"
	hdr.add_theme_font_size_override("font_size", 12)
	hdr.add_theme_color_override("font_color", Color(0.75, 0.88, 0.98))
	tracks_box.add_child(hdr)
	for i in range(events.size() - 1, -1, -1):
		var ev: Dictionary = events[i]
		var k := str(ev.get("kind", ""))
		var accent := Color(0.42, 0.96, 0.72)
		if k == "battle_loss" or k == "system_lost":
			accent = Color(1.0, 0.48, 0.45)
		elif k == "conquest":
			accent = Color(1.0, 0.86, 0.38)
		var row_pc := PanelContainer.new()
		var row_sb := StyleBoxFlat.new()
		row_sb.bg_color = Color(0.06, 0.09, 0.16, 0.90)
		row_sb.border_color = Color(accent.r, accent.g, accent.b, 0.40)
		row_sb.set_border_width_all(1)
		row_sb.set_corner_radius_all(4)
		row_sb.set_content_margin_all(8)
		row_pc.add_theme_stylebox_override("panel", row_sb)
		tracks_box.add_child(row_pc)
		var row_rt := RichTextLabel.new()
		row_rt.bbcode_enabled = true
		row_rt.fit_content = true
		row_rt.scroll_active = false
		row_rt.add_theme_font_size_override("normal_font_size", 12)
		row_rt.text = "[color=#8bb4cf][%s][/color]  [color=#%s][b]%s[/b][/color]\n[color=#d2e2f0]%s[/color]" % [
			str(ev.get("date", "")), accent.to_html(false),
			str(ev.get("title", "Fleet Action")), str(ev.get("detail", ""))]
		row_pc.add_child(row_rt)


func _add_track_card(heading: String, frac: float, met: bool, accent: Color, detail: String) -> void:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.12, 0.20, 0.92)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.85 if met else 0.42)
	sb.set_border_width_all(2 if met else 1)
	sb.set_corner_radius_all(5)
	sb.set_content_margin_all(10)
	pc.add_theme_stylebox_override("panel", sb)
	tracks_box.add_child(pc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	pc.add_child(vb)

	var hdr_row := HBoxContainer.new()
	vb.add_child(hdr_row)
	var h_lbl := Label.new()
	h_lbl.text = heading
	h_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_lbl.add_theme_font_size_override("font_size", 13)
	h_lbl.add_theme_color_override("font_color", accent)
	hdr_row.add_child(h_lbl)
	var p_lbl := Label.new()
	p_lbl.text = "ACHIEVED!" if met else "%d%%" % roundi(clampf(frac, 0.0, 1.0) * 100.0)
	p_lbl.add_theme_font_size_override("font_size", 13)
	p_lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.65) if met else Color(0.88, 0.94, 1.0))
	hdr_row.add_child(p_lbl)

	var pb := ProgressBar.new()
	pb.min_value = 0.0
	pb.max_value = 100.0
	pb.value = 100.0 if met else clampf(frac, 0.0, 1.0) * 100.0
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 10)
	pb.modulate = accent
	vb.add_child(pb)

	var d_lbl := Label.new()
	d_lbl.text = detail
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_lbl.add_theme_font_size_override("font_size", 11)
	d_lbl.add_theme_color_override("font_color", Color(0.80, 0.88, 0.96))
	vb.add_child(d_lbl)


func _on_continue_pressed() -> void:
	close_modal()


func _on_menu_pressed() -> void:
	close_modal()
	return_to_menu_requested.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if SettingsOverlayType.is_open() or PauseMenuOverlayType.is_open():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev: InputEventKey = event
		if kev.keycode == KEY_ESCAPE:
			close_modal()
			get_viewport().set_input_as_handled()
		elif kev.keycode == KEY_SPACE or kev.keycode == KEY_W or kev.keycode == KEY_A or kev.keycode == KEY_S or kev.keycode == KEY_D or kev.keycode == KEY_C:
			get_viewport().set_input_as_handled()


func _render_epilogue_card(st_val: String, vs: Dictionary, obj: Dictionary) -> void:
	# Build 416 (Packet 17): Multi-paragraph Campaign Epilogue synthesizing nation, war record, decorated ships, Spotlight heroes & Nemeses.
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.11, 0.19, 0.96) if st_val == "victory" else Color(0.16, 0.06, 0.08, 0.96)
	sb.border_color = Color(1.0, 0.84, 0.36, 0.85) if st_val == "victory" else Color(1.0, 0.42, 0.42, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(12)
	pc.add_theme_stylebox_override("panel", sb)
	tracks_box.add_child(pc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	pc.add_child(vb)

	var hdr := Label.new()
	hdr.text = "CAMPAIGN EPILOGUE — CHRONICLE OF THE FLEET"
	hdr.add_theme_font_size_override("font_size", 14)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45) if st_val == "victory" else Color(1.0, 0.52, 0.52))
	vb.add_child(hdr)

	var pf: String = str(state.player_faction)
	var f_def: Dictionary = state.FACTION_DEFS.get(pf, {}) as Dictionary
	var nation_name: String = str(f_def.get("name", pf.capitalize()))
	var v_title: String = str(vs.get("title", "Campaign Concluded"))
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var wl: Dictionary = ch.get("war_ledger", {}) as Dictionary
	var fought: int = int(wl.get("battles_fought", 0))
	var wins: int = int(wl.get("victories", 0))
	var losses: int = int(wl.get("defeats", 0))
	var h_dest: int = int(wl.get("hostile_ships_destroyed", 0))
	var p_lost_tot: int = int(wl.get("friendly_ships_lost", 0))
	var prizes_tot: int = int(wl.get("prizes_captured", 0))

	var paras := PackedStringArray()
	if st_val == "victory":
		paras.append("Under the banner of the [b]%s[/b], the campaign concluded in [color=#70f0a8][b]%s[/b][/color]. Across %d star systems and %d fleet engagements (%d victories, %d defeats), the Admiralty shattered %d hostile warships and captured %d prizes at a cost of %d friendly hulls." % [
			nation_name, v_title, int(obj.get("owned_systems", 0)), fought, wins, losses, h_dest, prizes_tot, p_lost_tot])
	else:
		paras.append("The [b]%s[/b] entered history in [color=#ff8888][b]%s[/b][/color] after %d fleet engagements (%d victories, %d defeats). Despite destroying %d hostile warships and taking %d prizes, the loss of %d hulls and strategic exhaustion brought the admiralty's chapter to a close." % [
			nation_name, v_title, fought, wins, losses, h_dest, prizes_tot, p_lost_tot])

	# Decorated warships with Battle Honors
	var hon_ships := PackedStringArray()
	for fid in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid]
		if str(flt.get("faction", "")) != pf:
			continue
		for s_item in (flt.get("ships", []) as Array):
			var sh: Dictionary = s_item
			var hs: Array = sh.get("battle_honors", []) if typeof(sh.get("battle_honors", null)) == TYPE_ARRAY else []
			if not hs.is_empty():
				var hl := PackedStringArray()
				for h_e in hs:
					hl.append(str(h_e))
				hon_ships.append("[b]%s[/b] (%s)" % [str(sh.get("name", "Warship")), ", ".join(hl)])
				if hon_ships.size() >= 5:
					break
		if hon_ships.size() >= 5:
			break
	if not hon_ships.is_empty():
		paras.append("[color=#ffd966][b]Decorated Ships of the Line:[/b][/color] %s." % "; ".join(hon_ships))

	# Living & Fallen Spotlight Officers
	var cast_d: Dictionary = ch.get("cast", {}) as Dictionary
	var mem_arr: Array = ch.get("memorial_cast", []) if typeof(ch.get("memorial_cast", null)) == TYPE_ARRAY else []
	var living_names := PackedStringArray()
	for oid in cast_d.keys():
		var rc: Dictionary = cast_d[oid]
		living_names.append("%s %s" % [str(rc.get("rank_title", "CO")), str(rc.get("name", "?"))])
		if living_names.size() >= 4:
			break
	var fallen_names := PackedStringArray()
	for m_item in mem_arr:
		if typeof(m_item) != TYPE_DICTIONARY:
			continue
		var md: Dictionary = m_item
		if str(md.get("role", "")) == "NEMESIS":
			continue
		fallen_names.append("%s %s (%s)" % [str(md.get("rank_title", "CO")), str(md.get("name", "?")), str(md.get("status", "retired")).to_upper()])
		if fallen_names.size() >= 4:
			break
	if not living_names.is_empty() or not fallen_names.is_empty():
		var hero_line := ""
		if not living_names.is_empty():
			hero_line += "[color=#78e8ff][b]Commanders of Note:[/b][/color] %s." % ", ".join(living_names)
		if not fallen_names.is_empty():
			if hero_line != "":
				hero_line += "  "
			hero_line += "[color=#d8a8a8][b]In Memoriam / Retired:[/b][/color] %s." % ", ".join(fallen_names)
		paras.append(hero_line)

	# Nemesis fates
	var nem_notes := PackedStringArray()
	for n_item in (ch.get("nemeses", []) as Array):
		if typeof(n_item) != TYPE_DICTIONARY:
			continue
		var nd: Dictionary = n_item
		var nst: String = str(nd.get("status", "active"))
		if nst == "kia" or nst == "captured":
			nem_notes.append("%s %s (%s)" % [str(nd.get("title", "")), str(nd.get("name", "?")), "Captured POW" if nst == "captured" else "KIA"])
		elif int(nd.get("encounters", 0)) > 0:
			nem_notes.append("%s %s (At Large, %d clashes)" % [str(nd.get("title", "")), str(nd.get("name", "?")), int(nd.get("encounters", 0))])
	if not nem_notes.is_empty():
		paras.append("[color=#ff9e8e][b]Rival Commanders:[/b][/color] %s." % "; ".join(nem_notes))

	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.add_theme_font_size_override("normal_font_size", 12)
	rt.text = "\n\n".join(paras)
	vb.add_child(rt)
