# Build 109 / Build 126: Full-Screen Admiralty Bureau CIC Terminal Overlay (BuPers, BuShips, BuLog, BuRes, Budget, Diplomacy, ONI).
class_name BureauDrawer
extends PanelContainer

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const MilspecPanelType = preload("res://scripts/ui/milspec_panel.gd")
const BuPersPanelType = preload("res://scripts/strategic/ui/bupers_panel.gd")
const BuShipsPanelType = preload("res://scripts/strategic/ui/buships_panel.gd")
const BuLogPanelType = preload("res://scripts/strategic/ui/bulog_panel.gd")
const BuResPanelType = preload("res://scripts/strategic/ui/bures_panel.gd")
const BudgetPanelType = preload("res://scripts/strategic/ui/budget_panel.gd")
const DiplomacyPanelType = preload("res://scripts/strategic/ui/diplomacy_panel.gd")
const OniPanelType = preload("res://scripts/strategic/ui/oni_panel.gd")
const UiAudioType = preload("res://scripts/audio/ui_audio.gd")

signal state_changed(msg: String)
signal inspect_ship_requested(ship_uid: String)
signal tab_changed(tab_id: String)
signal closed()

const TAB_ORDER := ["bupers", "buships", "bulog", "bures", "budget", "diplomacy", "oni"]
const TAB_LABELS := {
	"bupers": "BuPers",
	"buships": "BuShips",
	"bulog": "BuLog",
	"bures": "BuRes",
	"budget": "Budget",
	"diplomacy": "Diplo · Politics",
	"oni": "ONI · Intel",
}

const TAB_TITLES := {
	"bupers": "BUREAU OF PERSONNEL · OFFICER & CREW COMMAND",
	"buships": "BUREAU OF SHIPS · SHIPYARDS & DRYDOCK SLIPWAYS",
	"bulog": "BUREAU OF LOGISTICS · DEPOTS & SUPPLY CONVOYS",
	"bures": "BUREAU OF RESEARCH · R&D TELEMETRY ALLOCATION",
	"budget": "ADMIRALTY BUDGET LEDGER · SOLARIANS & CREDIT",
	"diplomacy": "FOREIGN OFFICE · DIPLOMACY & DOMESTIC POLITICS",
	"oni": "OFFICE OF NAVAL INTELLIGENCE · DOSSIERS & COVERT OPS",
}

var state: StrategicStateType
var active_tab := "bupers"
var tab_btns: Dictionary = {}
var panels: Dictionary = {}
var header_bar: HBoxContainer
var _header_card: MilspecPanelType
var terminal_title_lbl: Label
var _content_card: MilspecPanelType
var _close_btn: Button
var feedback_lbl: Label
var _last_header_scale := -1.0
var _base_offset_top: float = 48.0
var _base_offset_bottom: float = -28.0
var _anim_tween: Tween


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	anchor_left = 0.0
	anchor_right = 1.0
	anchor_top = 0.0
	anchor_bottom = 1.0
	offset_left = 10.0
	offset_right = -10.0
	offset_top = 48.0
	offset_bottom = -28.0


func _ready() -> void:
	_build_ui()
	refresh_cic_theme()


func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	_header_card = MilspecPanelType.new(true, true, 12.0, 8.0)
	_header_card.bracket_length = 7.0
	root.add_child(_header_card)

	var top_line := HBoxContainer.new()
	top_line.add_theme_constant_override("separation", 12)
	_header_card.add_child(top_line)
	header_bar = top_line

	terminal_title_lbl = Label.new()
	terminal_title_lbl.text = "ADMIRALTY BUREAU TERMINAL"
	terminal_title_lbl.add_theme_font_size_override("font_size", 16)
	CicThemeType.apply_bold(terminal_title_lbl)
	top_line.add_child(terminal_title_lbl)

	feedback_lbl = Label.new()
	feedback_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feedback_lbl.custom_minimum_size = Vector2(40.0, 0.0)
	feedback_lbl.clip_text = true
	feedback_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	feedback_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
	feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	CicThemeType.apply_bold(feedback_lbl)
	top_line.add_child(feedback_lbl)

	_close_btn = Button.new()
	_close_btn.text = "✕ Return to Tactical Map (ESC)"
	_close_btn.custom_minimum_size = Vector2(220.0, 30.0)
	CicThemeType.apply_bold(_close_btn)
	_close_btn.pressed.connect(close_drawer)
	top_line.add_child(_close_btn)

	_content_card = MilspecPanelType.new(false, false, 10.0, 10.0)
	_content_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_content_card)

	var content := Control.new()
	content.clip_contents = true
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_card.add_child(content)

	var p_pers := BuPersPanelType.new()
	var p_ships := BuShipsPanelType.new()
	p_ships.inspect_ship_requested.connect(func(uid: String) -> void: inspect_ship_requested.emit(uid))
	var p_log := BuLogPanelType.new()
	var p_res := BuResPanelType.new()
	var p_bud := BudgetPanelType.new()
	var p_dip := DiplomacyPanelType.new()
	var p_oni := OniPanelType.new()
	panels = {
		"bupers": p_pers,
		"buships": p_ships,
		"bulog": p_log,
		"bures": p_res,
		"budget": p_bud,
		"diplomacy": p_dip,
		"oni": p_oni,
	}
	for tid in TAB_ORDER:
		var pn: Control = panels[tid]
		pn.set_anchors_preset(Control.PRESET_FULL_RECT)
		pn.visible = false
		pn.changed.connect(_on_panel_changed)
		content.add_child(pn)


func set_vertical_bounds(top_px: float, bottom_px: float = -10.0) -> void:
	_base_offset_top = top_px
	_base_offset_bottom = bottom_px
	if _anim_tween == null or not _anim_tween.is_valid():
		offset_top = _base_offset_top
		offset_bottom = _base_offset_bottom


func _kill_anim_tween() -> void:
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()
	_anim_tween = null


func reset_for_state(st: StrategicStateType) -> void:
	_kill_anim_tween()
	state = st
	visible = false
	modulate.a = 1.0
	offset_top = _base_offset_top
	offset_bottom = _base_offset_bottom
	if feedback_lbl != null:
		feedback_lbl.text = ""
		feedback_lbl.tooltip_text = ""
	for tid in TAB_ORDER:
		if panels.has(tid):
			var pn: Control = panels[tid]
			if pn != null and pn.has_method("reset_for_state"):
				pn.call("reset_for_state", st)


func open_tab(tab_id: String, st: StrategicStateType = null, instant: bool = false) -> void:
	if st != null:
		state = st
	if TAB_LABELS.has(tab_id):
		active_tab = tab_id
	var was_open: bool = visible
	feedback_lbl.text = ""
	feedback_lbl.tooltip_text = ""
	_kill_anim_tween()
	visible = true
	refresh_active()
	if instant or not is_inside_tree():
		modulate.a = 1.0
		offset_top = _base_offset_top
		offset_bottom = _base_offset_bottom
		if _content_card != null:
			_content_card.modulate.a = 1.0
	elif was_open:
		UiAudioType.play_cue("tab_switch")
		modulate.a = 1.0
		offset_top = _base_offset_top
		offset_bottom = _base_offset_bottom
		if _content_card != null:
			_content_card.modulate.a = 0.35
			_anim_tween = create_tween()
			_anim_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_anim_tween.tween_property(_content_card, "modulate:a", 1.0, 0.09)
	else:
		UiAudioType.play_cue("drawer_open")
		modulate.a = 0.0
		offset_top = _base_offset_top + 18.0
		offset_bottom = _base_offset_bottom + 18.0
		if _content_card != null:
			_content_card.modulate.a = 1.0
		_anim_tween = create_tween()
		_anim_tween.set_parallel(true)
		_anim_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_anim_tween.tween_property(self, "modulate:a", 1.0, 0.14)
		_anim_tween.tween_property(self, "offset_top", _base_offset_top, 0.14)
		_anim_tween.tween_property(self, "offset_bottom", _base_offset_bottom, 0.14)
	tab_changed.emit(active_tab)


func open_bupers_ship(ship_uid: String, st: StrategicStateType = null) -> void:
	if panels.has("bupers"):
		(panels["bupers"] as BuPersPanelType).select_ship(ship_uid)
	open_tab("bupers", st)


func open_oni_dossiers(st: StrategicStateType = null) -> void:
	if panels.has("oni"):
		(panels["oni"] as OniPanelType).active_mode = "dossiers"
	open_tab("oni", st)


func close_drawer(instant: bool = false) -> void:
	_kill_anim_tween()
	if instant or not visible or not is_inside_tree():
		visible = false
		modulate.a = 1.0
		offset_top = _base_offset_top
		offset_bottom = _base_offset_bottom
		closed.emit()
		return
	UiAudioType.play_cue("drawer_close")
	_anim_tween = create_tween()
	_anim_tween.set_parallel(true)
	_anim_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_anim_tween.tween_property(self, "modulate:a", 0.0, 0.11)
	_anim_tween.tween_property(self, "offset_top", _base_offset_top + 14.0, 0.11)
	_anim_tween.tween_property(self, "offset_bottom", _base_offset_bottom + 14.0, 0.11)
	_anim_tween.finished.connect(func() -> void:
		visible = false
		modulate.a = 1.0
		offset_top = _base_offset_top
		offset_bottom = _base_offset_bottom
		closed.emit()
	)


func refresh(st: StrategicStateType = null) -> void:
	if not visible:
		if st != null:
			state = st
		return
	refresh_active(st)


func refresh_cic_theme() -> void:
	# Build 325 (Pass C): Translucent Frontier CIC glassmorphic Bureau backdrop
	var outer_sb: StyleBoxFlat = CicThemeType.make_panel_style(false, false, 14.0, 12.0)
	var pan_c: Color = CicThemeType.token("bg_panel")
	outer_sb.bg_color = Color(pan_c.r, pan_c.g, pan_c.b, 0.90)
	outer_sb.border_color = CicThemeType.token("border_main")
	outer_sb.set_border_width_all(1)
	outer_sb.border_width_top = 2
	add_theme_stylebox_override("panel", outer_sb)
	if _header_card != null:
		_header_card.refresh_cic_theme()
	if _content_card != null:
		_content_card.refresh_cic_theme()
	if terminal_title_lbl != null:
		terminal_title_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	if _close_btn != null:
		var alt_c := CicThemeType.token("alert")
		_close_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", false))
		_close_btn.add_theme_color_override("font_color", alt_c)
	if feedback_lbl != null:
		feedback_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
	for tid in TAB_ORDER:
		if tab_btns.has(tid):
			var is_cur: bool = (str(tid) == active_tab)
			var b: Button = tab_btns[tid]
			b.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", is_cur))
			b.add_theme_color_override("font_color", CicThemeType.token("accent_primary") if is_cur else CicThemeType.token("text_muted"))


func refresh_active(st: StrategicStateType = null) -> void:
	if st != null:
		state = st
	if state == null or not visible:
		return
	if terminal_title_lbl != null:
		terminal_title_lbl.text = str(TAB_TITLES.get(active_tab, "ADMIRALTY BUREAU TERMINAL"))
	for tid in TAB_ORDER:
		var is_cur: bool = (str(tid) == active_tab)
		(panels[tid] as Control).visible = is_cur
		if tab_btns.has(tid):
			var tb: Button = tab_btns[tid]
			tb.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", is_cur))
			tb.add_theme_color_override("font_color", CicThemeType.token("accent_primary") if is_cur else CicThemeType.token("text_muted"))
	var cur_panel: Control = panels.get(active_tab, null)
	if cur_panel != null and cur_panel.has_method("refresh"):
		cur_panel.call("refresh", state)
		GameSettingsType.apply_scale_to_tree(cur_panel)
	var sc := GameSettingsType.text_scale()
	if _header_card != null and not is_equal_approx(sc, _last_header_scale):
		_last_header_scale = sc
		GameSettingsType.apply_scale_to_tree(_header_card)


func _on_panel_changed(msg: String) -> void:
	if msg != "":
		feedback_lbl.text = msg
		feedback_lbl.tooltip_text = msg
	refresh_active()
	state_changed.emit(msg)
