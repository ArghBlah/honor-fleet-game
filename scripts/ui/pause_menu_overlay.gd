# Build 123: Unified ESC / Hamburger (☰) Pause & Game Menu Overlay for 4X Strategic & Tactical modes.
class_name PauseMenuOverlay
extends Control

const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const MilspecPanelType = preload("res://scripts/ui/milspec_panel.gd")
const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const BattleStateType = preload("res://scripts/combat/battle_state.gd")

signal resumed()
signal save_requested()
signal load_requested()
signal load_prebattle_requested()
signal save_battle_requested()
signal load_battle_requested()
signal save_browser_requested()
signal settings_requested()
signal glossary_requested()
signal quick_skirmish_requested()
signal main_menu_requested()
signal exit_requested()

static var _open_count := 0

var _counted_open := false
var _exit_armed := false
var _current_mode := "strategic"
var _can_save := false
var _can_save_battle := false

var _card: MilspecPanelType
var _hdr_strip: PanelContainer = null
var _title_lbl: Label
var subtitle_lbl: Label
var status_lbl: Label
var resume_btn: Button
var battle_save_row: HBoxContainer = null
var save_battle_btn: Button = null
var load_battle_btn: Button = null
var save_btn: Button
var load_prebattle_btn: Button
var load_btn: Button
var settings_btn: Button
var skirmish_btn: Button
var main_menu_btn: Button
var exit_btn: Button


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_build_ui()


static func is_open() -> bool:
	return _open_count > 0


func _sync_open_count() -> void:
	if visible and not _counted_open:
		_counted_open = true
		_open_count += 1
	elif not visible and _counted_open:
		_counted_open = false
		_open_count = maxi(0, _open_count - 1)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_sync_open_count()
		if not visible:
			_exit_armed = false
	elif what == NOTIFICATION_PREDELETE or what == NOTIFICATION_EXIT_TREE:
		if _counted_open:
			_counted_open = false
			_open_count = maxi(0, _open_count - 1)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.03, 0.76)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = MilspecPanelType.new(false, true, 22.0, 18.0)
	_card.custom_minimum_size = Vector2(440.0, 0.0)
	center.add_child(_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_card.add_child(vb)

	_hdr_strip = CicWidgetsType.make_header_strip(CicThemeType.token("accent_primary"), 12.0, 8.0)
	vb.add_child(_hdr_strip)
	var hdr_v := VBoxContainer.new()
	hdr_v.add_theme_constant_override("separation", 2)
	_hdr_strip.add_child(hdr_v)

	_title_lbl = Label.new()
	_title_lbl.text = "GAME MENU"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	CicThemeType.apply_bold(_title_lbl)
	hdr_v.add_child(_title_lbl)

	subtitle_lbl = Label.new()
	subtitle_lbl.text = "4X STRATEGIC CAMPAIGN  ·  PAUSED"
	subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_lbl.add_theme_font_size_override("font_size", 12)
	subtitle_lbl.add_theme_color_override("font_color", Color(0.70, 0.82, 0.94))
	hdr_v.add_child(subtitle_lbl)

	status_lbl = Label.new()
	status_lbl.text = ""
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_lbl.add_theme_font_size_override("font_size", 12)
	status_lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.72))
	status_lbl.visible = false
	CicThemeType.apply_bold(status_lbl)
	vb.add_child(status_lbl)

	vb.add_child(HSeparator.new())

	resume_btn = _make_menu_button("Resume  (ESC)", Color(0.48, 1.0, 0.74), "Close this menu and return to the game.")
	resume_btn.pressed.connect(func() -> void: close_menu())
	vb.add_child(resume_btn)

	battle_save_row = HBoxContainer.new()
	battle_save_row.add_theme_constant_override("separation", 8)
	save_battle_btn = _make_menu_button("Save Battle", Color(0.48, 0.96, 0.88), "Save the active tactical battle mid-fight (ships, salvos, damage, orders & RNG).")
	save_battle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_battle_btn.pressed.connect(func() -> void:
		_disarm_exit()
		save_battle_requested.emit()
	)
	load_battle_btn = _make_menu_button("Load Battle", Color(0.56, 0.88, 1.0), "Resume your last mid-battle tactical save.")
	load_battle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	load_battle_btn.pressed.connect(func() -> void:
		_disarm_exit()
		load_battle_requested.emit()
	)
	battle_save_row.add_child(save_battle_btn)
	battle_save_row.add_child(load_battle_btn)
	vb.add_child(battle_save_row)

	save_btn = _make_menu_button("Save Campaign", Color(0.55, 0.95, 0.78), "Save your active 4X strategic campaign to disk.")
	save_btn.pressed.connect(func() -> void:
		_disarm_exit()
		save_requested.emit()
	)
	vb.add_child(save_btn)

	load_btn = _make_menu_button("Load Campaign", Color(0.62, 0.90, 1.0), "Load your last saved 4X strategic campaign.")
	load_btn.pressed.connect(func() -> void:
		_disarm_exit()
		load_requested.emit()
	)
	vb.add_child(load_btn)

	load_prebattle_btn = _make_menu_button("Load Pre-Battle Checkpoint", Color(0.98, 0.84, 0.45), "Restore the automatic 4X checkpoint saved just before your last tactical battle.")
	load_prebattle_btn.pressed.connect(func() -> void:
		_disarm_exit()
		load_prebattle_requested.emit()
	)
	vb.add_child(load_prebattle_btn)

	var browser_btn := _make_menu_button("Save / Load Browser  (Slots & Autosaves)", Color(0.54, 0.92, 1.0), "Browse manual slots 1–3, Quick Save, Pre-Battle Checkpoint, and 3-slot rotating monthly autosaves.")
	browser_btn.pressed.connect(func() -> void:
		_disarm_exit()
		close_menu(false)
		save_browser_requested.emit()
	)
	vb.add_child(browser_btn)

	settings_btn = _make_menu_button("Settings  (Display, Audio & Accessibility)", Color(0.72, 0.90, 1.0), "Adjust UI text scale, colorblind mode, radio subtitles, SFX volume, and auto-pause triggers.")
	settings_btn.pressed.connect(func() -> void:
		_disarm_exit()
		settings_requested.emit()
	)
	vb.add_child(settings_btn)

	var glossary_btn := _make_menu_button("Naval Glossary & Field Manual  (F1)", Color(0.64, 0.95, 0.88), "Open the Honorverse tactical & 4X Admiralty reference glossary (hotkey F1).")
	glossary_btn.pressed.connect(func() -> void:
		_disarm_exit()
		close_menu(false)
		glossary_requested.emit()
	)
	vb.add_child(glossary_btn)

	skirmish_btn = _make_menu_button("Quick Skirmish / Scenario Picker", Color(1.0, 0.88, 0.44), "Jump to standalone tactical battles and set-piece scenarios.")
	skirmish_btn.pressed.connect(func() -> void:
		_disarm_exit()
		close_menu(false)
		quick_skirmish_requested.emit()
	)
	vb.add_child(skirmish_btn)

	vb.add_child(HSeparator.new())

	main_menu_btn = _make_menu_button("Main Menu", Color(0.86, 0.90, 0.96), "Return to the startup launcher (active 4X campaigns auto-save).")
	main_menu_btn.pressed.connect(func() -> void:
		_disarm_exit()
		close_menu(false)
		main_menu_requested.emit()
	)
	vb.add_child(main_menu_btn)

	exit_btn = _make_menu_button("Exit to Desktop", Color(1.0, 0.56, 0.52), "Quit Honor of the Fleet (requires a second click to confirm).")
	exit_btn.pressed.connect(_on_exit_pressed)
	vb.add_child(exit_btn)


func _make_menu_button(label_text: String, tint: Color, tip: String) -> Button:
	var b := Button.new()
	b.text = label_text
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(0.0, 38.0)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", tint)
	return b


func _disarm_exit() -> void:
	_exit_armed = false
	if exit_btn != null:
		exit_btn.text = "Exit to Desktop"
		exit_btn.add_theme_color_override("font_color", Color(1.0, 0.56, 0.52))


func _on_exit_pressed() -> void:
	if not _exit_armed:
		_exit_armed = true
		exit_btn.text = "Click Again to Confirm Exit"
		exit_btn.add_theme_color_override("font_color", Color(1.0, 0.34, 0.34))
		set_status("Active 4X campaigns auto-save before exiting. Click again to quit.", Color(1.0, 0.84, 0.44))
		return
	_disarm_exit()
	exit_requested.emit()


func set_status(msg: String, col: Color = Color(0.45, 1.0, 0.72)) -> void:
	if status_lbl == null:
		return
	status_lbl.text = msg
	status_lbl.add_theme_color_override("font_color", col)
	status_lbl.visible = (msg != "")


func refresh_state() -> void:
	if subtitle_lbl == null:
		return
	if _current_mode == "tactical":
		subtitle_lbl.text = "TACTICAL BATTLE  ·  PAUSED"
	else:
		subtitle_lbl.text = "4X STRATEGIC CAMPAIGN  ·  PAUSED"
	save_btn.disabled = not _can_save
	if _can_save:
		save_btn.tooltip_text = "Save your active 4X strategic campaign to disk."
	else:
		save_btn.tooltip_text = "No active 4X strategic campaign to save in standalone skirmish mode."
	var info: Dictionary = StrategicStateType.save_summary()
	if info.is_empty():
		load_btn.disabled = true
		load_btn.text = "Load Campaign  (No Save)"
		load_btn.tooltip_text = "No saved 4X strategic campaign found on disk."
	else:
		load_btn.disabled = false
		load_btn.text = "Load Campaign  (%s)" % str(info.get("date", "Saved"))
		load_btn.tooltip_text = "Reload saved %s campaign (%s · %d Fleets)." % [
			str(info.get("faction_name", "Campaign")), str(info.get("date", "")), int(info.get("fleets", 0))]
	if load_prebattle_btn != null:
		var pb: Dictionary = StrategicStateType.prebattle_checkpoint_summary()
		if pb.is_empty():
			load_prebattle_btn.disabled = true
			load_prebattle_btn.text = "Load Pre-Battle Checkpoint  (None)"
			load_prebattle_btn.tooltip_text = "Auto-saved automatically whenever you launch a 4X tactical battle."
		else:
			load_prebattle_btn.disabled = false
			load_prebattle_btn.text = "Load Pre-Battle Checkpoint  (%s)" % str(pb.get("date", "Saved"))
			load_prebattle_btn.tooltip_text = "Restore pre-battle auto-save for %s (%s · %d Fleets)." % [
				str(pb.get("faction_name", "Campaign")), str(pb.get("date", "")), int(pb.get("fleets", 0))]
	if battle_save_row != null:
		var binfo: Dictionary = BattleStateType.save_summary()
		battle_save_row.visible = (_current_mode == "tactical") or (not binfo.is_empty())
		if save_battle_btn != null:
			save_battle_btn.visible = (_current_mode == "tactical")
			save_battle_btn.disabled = not _can_save_battle
		if load_battle_btn != null:
			if binfo.is_empty():
				load_battle_btn.disabled = true
				load_battle_btn.text = "Load Battle (None)"
				load_battle_btn.tooltip_text = "No mid-battle tactical save found on disk."
			else:
				load_battle_btn.disabled = false
				load_battle_btn.text = "Load Battle (T%d · %.0fs)" % [int(binfo.get("turn", 1)), float(binfo.get("game_time", 0.0))]
				load_battle_btn.tooltip_text = "%s\nTurn %d · %.1fs · Ships %d/%d vs %d/%d\nSaved %s" % [
					str(binfo.get("title", "Tactical Battle")),
					int(binfo.get("turn", 1)),
					float(binfo.get("game_time", 0.0)),
					int(binfo.get("friendly_alive", 0)),
					int(binfo.get("friendly_total", 0)),
					int(binfo.get("hostile_alive", 0)),
					int(binfo.get("hostile_total", 0)),
					str(binfo.get("saved_at_text", "")),
				]


func open_menu(mode: String = "strategic", can_save: bool = true, can_save_battle: bool = false) -> void:
	_current_mode = mode
	_can_save = can_save
	_can_save_battle = can_save_battle
	_disarm_exit()
	set_status("")
	refresh_cic_theme()
	refresh_state()
	visible = true
	_sync_open_count()
	GameSettingsType.apply_scale_to_tree(self)
	CicThemeType.tween_modal_open(_card)


func refresh_cic_theme() -> void:
	var prim: Color = CicThemeType.token("accent_primary")
	if _card != null:
		_card.refresh_cic_theme()
	if _hdr_strip != null:
		var hsb := StyleBoxFlat.new()
		hsb.bg_color = Color(prim.r * 0.30, prim.g * 0.30, prim.b * 0.30, 0.38)
		hsb.border_color = Color(prim.r, prim.g, prim.b, 0.42)
		hsb.border_width_bottom = 1
		hsb.corner_radius_top_left = 3
		hsb.corner_radius_top_right = 3
		hsb.content_margin_left = 12.0
		hsb.content_margin_right = 12.0
		hsb.content_margin_top = 8.0
		hsb.content_margin_bottom = 8.0
		_hdr_strip.add_theme_stylebox_override("panel", hsb)
	if _title_lbl != null:
		_title_lbl.add_theme_color_override("font_color", prim)
	if subtitle_lbl != null:
		subtitle_lbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	if resume_btn != null:
		resume_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
		resume_btn.add_theme_color_override("font_color", CicThemeType.token("good"))
	queue_redraw()


func close_menu(emit_resume: bool = true) -> void:
	_disarm_exit()
	visible = false
	_sync_open_count()
	if emit_resume:
		resumed.emit()


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventKey:
		accept_event()
