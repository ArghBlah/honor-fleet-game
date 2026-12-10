# Build 109 (Slice 2): Admiralty Bureau Command Drawer — Tabbed Overlay for BuPers, BuShips, BuLog, BuRes & Budget.
class_name BureauDrawer
extends PanelContainer

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const BuPersPanelType = preload("res://scripts/strategic/ui/bupers_panel.gd")
const BuShipsPanelType = preload("res://scripts/strategic/ui/buships_panel.gd")
const BuLogPanelType = preload("res://scripts/strategic/ui/bulog_panel.gd")
const BuResPanelType = preload("res://scripts/strategic/ui/bures_panel.gd")
const BudgetPanelType = preload("res://scripts/strategic/ui/budget_panel.gd")
const DiplomacyPanelType = preload("res://scripts/strategic/ui/diplomacy_panel.gd")
const OniPanelType = preload("res://scripts/strategic/ui/oni_panel.gd")

signal state_changed(msg: String)
signal inspect_ship_requested(ship_uid: String)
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

var state: StrategicStateType
var active_tab := "bupers"
var tab_btns: Dictionary = {}
var panels: Dictionary = {}
var header_bar: HBoxContainer
var feedback_lbl: Label
var _last_header_scale := -1.0


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	anchor_left = 0.03
	anchor_right = 0.97
	anchor_top = 0.0
	anchor_bottom = 0.97
	offset_top = 60.0
	offset_bottom = 0.0


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.025, 0.04, 0.075, 0.97)
	sb.border_color = Color(0.32, 0.66, 0.90, 0.88)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	add_theme_stylebox_override("panel", sb)
	_build_ui()


func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	root.add_child(bar)
	header_bar = bar

	for tid in TAB_ORDER:
		var tb := Button.new()
		tb.text = str(TAB_LABELS[tid])
		tb.custom_minimum_size = Vector2(96.0, 32.0)
		var cap_t := str(tid)
		tb.pressed.connect(func() -> void: open_tab(cap_t))
		bar.add_child(tb)
		tab_btns[tid] = tb

	feedback_lbl = Label.new()
	feedback_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feedback_lbl.custom_minimum_size = Vector2(40.0, 0.0)
	feedback_lbl.clip_text = true
	feedback_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feedback_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
	feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	bar.add_child(feedback_lbl)

	var close_btn := Button.new()
	close_btn.text = "Close (Esc)"
	close_btn.custom_minimum_size = Vector2(108.0, 32.0)
	close_btn.add_theme_color_override("font_color", Color(1.0, 0.65, 0.55))
	close_btn.pressed.connect(close_drawer)
	bar.add_child(close_btn)

	root.add_child(HSeparator.new())

	var content := Control.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(content)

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


func reset_for_state(st: StrategicStateType) -> void:
	state = st
	visible = false
	if feedback_lbl != null:
		feedback_lbl.text = ""
		feedback_lbl.tooltip_text = ""
	for tid in TAB_ORDER:
		if panels.has(tid):
			var pn: Control = panels[tid]
			if pn != null and pn.has_method("reset_for_state"):
				pn.call("reset_for_state", st)


func open_tab(tab_id: String, st: StrategicStateType = null) -> void:
	if st != null:
		state = st
	if TAB_LABELS.has(tab_id):
		active_tab = tab_id
	visible = true
	feedback_lbl.text = ""
	feedback_lbl.tooltip_text = ""
	refresh_active()


func open_bupers_ship(ship_uid: String, st: StrategicStateType = null) -> void:
	if panels.has("bupers"):
		(panels["bupers"] as BuPersPanelType).selected_ship_uid = ship_uid
	open_tab("bupers", st)


func open_oni_dossiers(st: StrategicStateType = null) -> void:
	if panels.has("oni"):
		(panels["oni"] as OniPanelType).active_mode = "dossiers"
	open_tab("oni", st)


func close_drawer() -> void:
	visible = false
	closed.emit()


func refresh(st: StrategicStateType = null) -> void:
	if not visible:
		if st != null:
			state = st
		return
	refresh_active(st)


func refresh_active(st: StrategicStateType = null) -> void:
	if st != null:
		state = st
	if state == null or not visible:
		return
	for tid in TAB_ORDER:
		var is_cur: bool = (str(tid) == active_tab)
		(panels[tid] as Control).visible = is_cur
		(tab_btns[tid] as Button).modulate = Color(0.45, 1.0, 0.72) if is_cur else Color(0.78, 0.84, 0.92)
	var cur_panel: Control = panels.get(active_tab, null)
	if cur_panel != null and cur_panel.has_method("refresh"):
		cur_panel.call("refresh", state)
		GameSettingsType.apply_scale_to_tree(cur_panel)
	var sc := GameSettingsType.text_scale()
	if header_bar != null and not is_equal_approx(sc, _last_header_scale):
		_last_header_scale = sc
		GameSettingsType.apply_scale_to_tree(header_bar)


func _on_panel_changed(msg: String) -> void:
	if msg != "":
		feedback_lbl.text = msg
		feedback_lbl.tooltip_text = msg
	refresh_active()
	state_changed.emit(msg)
