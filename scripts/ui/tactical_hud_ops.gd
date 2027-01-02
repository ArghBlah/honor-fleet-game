extends RefCounted
# Tactical HUD Construction & Layout subsystem (extracted from playtest.gd).

const CommandIconsType = preload("res://scripts/ui/command_icons.gd")
const TacticalHeaderBarType = preload("res://scripts/ui/tactical_header_bar.gd")
const ReadoutStripType = preload("res://scripts/ui/readout_strip.gd")
const DefenseResolverType = preload("res://scripts/combat/defense_resolver.gd")
const EngineeringOpsType = preload("res://scripts/combat/engineering_ops.gd")
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const MapOverlayConfigType = preload("res://scripts/ui/map_overlay_config.gd")
const LightSpeedType = preload("res://scripts/combat/light_speed.gd")
const SilentRunningType = preload("res://scripts/combat/silent_running.gd")
const BoardingType = preload("res://scripts/combat/boarding.gd")
const StrategicIconsType = preload("res://scripts/strategic/ui/strategic_icons.gd")
const FleetRosterType = preload("res://scripts/ui/fleet_roster.gd")
const TimelineStripType = preload("res://scripts/ui/timeline_strip.gd")
const ShipCardType = preload("res://scripts/ui/ship_card.gd")
const SalvoCardType = preload("res://scripts/ui/salvo_card.gd")
const FloatingPanelType = preload("res://scripts/ui/floating_panel.gd")
const CommsLogPanelType = preload("res://scripts/ui/comms_log_panel.gd")
const TacticalRadarType = preload("res://scripts/ui/tactical_radar.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")

const CMD_ICON_PX := 20
const CMD_WEAPONS_COL := Color(1.0, 0.5, 0.42)
const CMD_SENSORS_COL := Color(0.4, 0.95, 1.0)
const CMD_TURN_COL := Color(0.55, 1.0, 0.62)
const CMD_GROUPS_COL := Color(0.62, 0.86, 0.8)
const CMD_SHIP_COL := Color(1.0, 0.78, 0.4)
const CMD_FORM_COL := Color(0.8, 0.72, 1.0)
const CMD_QUEUED_COL := Color(1.0, 0.76, 0.28)
const CMD_SILENT_COL := Color(0.72, 0.62, 1.0)
const CMD_DEFENSE_COL := Color(1.0, 0.75, 0.35)   # Build 78: defense compartments of the options drawer
const ALERT_LAMP := {"action": Color(1.0, 0.38, 0.3), "high": Color(1.0, 0.76, 0.28), "ease": Color(0.5, 1.0, 0.6)}
const ROSTER_W := 300.0

var g: Control
# Icons are drawn once in white and tinted per button, so a state change only swaps colours.
var cmd_icon_cache: Dictionary = {}
var _orders_section: VBoxContainer
var _orders_btns: Dictionary = {}
var _orders_btn_active_state: Dictionary = {}
var _drawer_title_lbl: Label
var _drawer_pages: Dictionary = {}
var _active_drawer: String = ""
var _pause_auto_opened: bool = false
var _drawer_tween: Tween = null
var _last_drawer_layout_sig: String = ""
var _slim_util_panel: PanelContainer = null
var _compact_saved_min: Dictionary = {}
var _oc_btns: Dictionary = {}
var _flag_call_btns: Dictionary = {}
var _bow_wall_btn: Button = null
var _stern_wall_btn: Button = null
var _aim_mode_btns: Dictionary = {}


func _init(host: Control) -> void:
	g = host


# ---------- setup ----------

# Dark track with a visible extent, and a lit fill up to the grabber.
func _style_slider(slider: HSlider, fill_color: Color = Color(0.35, 0.9, 1.0, 0.5)) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.1, 0.15, 0.21)
	track.border_color = Color(0.3, 0.42, 0.52)
	track.set_border_width_all(1)
	track.set_corner_radius_all(2)
	track.content_margin_top = 5.0
	track.content_margin_bottom = 5.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(2)
	fill.content_margin_top = 5.0
	fill.content_margin_bottom = 5.0
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)


func _icon(icon_name: String) -> ImageTexture:
	if not cmd_icon_cache.has(icon_name):
		cmd_icon_cache[icon_name] = CommandIconsType.texture(icon_name, Color(1, 1, 1))
	return cmd_icon_cache[icon_name]


# One labelled compartment of the command bar: a small coloured caption, then its controls.
func _flat_icon(icon_name: String) -> ImageTexture:
	var key := "flat_" + icon_name
	if not cmd_icon_cache.has(key):
		cmd_icon_cache[key] = CommandIconsType.texture(icon_name, Color(0.76, 0.89, 0.91, 0.96), true)
	return cmd_icon_cache[key]


func _compartment(parent: Container, caption: String, color: Color) -> HBoxContainer:
	var inner := HBoxContainer.new()
	inner.add_theme_constant_override("separation", 4)
	var cap := Label.new()
	cap.text = caption
	cap.add_theme_color_override("font_color", Color(color, 0.85))
	cap.add_theme_font_size_override("font_size", 11)
	cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inner.add_child(cap)
	var box := _section_panel(inner, Color(0, 0, 0, 0))
	var style := box.get_theme_stylebox("panel") as StyleBoxFlat
	if style != null:
		style.border_color = Color(color, 0.4)
		style.border_width_left = 3
		style.content_margin_left = 6.0
		style.content_margin_right = 6.0
		style.content_margin_top = 3.0
		style.content_margin_bottom = 3.0
	parent.add_child(box)
	return inner


# Build 119: full-width wrapping compartment for the compact tabbed WEAPONS OPTIONS drawer.
func _compartment_flow(parent: Container, caption: String, color: Color) -> HFlowContainer:
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 4)
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cap := Label.new()
	cap.text = caption
	cap.add_theme_color_override("font_color", Color(color, 0.88))
	cap.add_theme_font_size_override("font_size", 11)
	wrap.add_child(cap)
	var inner := HFlowContainer.new()
	inner.add_theme_constant_override("h_separation", 8)
	inner.add_theme_constant_override("v_separation", 4)
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.add_child(inner)
	var box := _section_panel(wrap, Color(0, 0, 0, 0))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := box.get_theme_stylebox("panel") as StyleBoxFlat
	if style != null:
		style.border_color = Color(color, 0.4)
		style.border_width_left = 3
		style.content_margin_left = 8.0
		style.content_margin_right = 8.0
		style.content_margin_top = 4.0
		style.content_margin_bottom = 4.0
	parent.add_child(box)
	return inner


func _style_options_tab_btn(btn: Button, active: bool, accent: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(accent.r * 0.22, accent.g * 0.22, accent.b * 0.22, 0.92) if active else Color(0.06, 0.09, 0.14, 0.85)
	sb.border_color = Color(accent, 0.95) if active else Color(0.24, 0.34, 0.44, 0.65)
	sb.set_border_width_all(1)
	sb.border_width_bottom = 2 if active else 1
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	for state_key in ["normal", "hover", "pressed", "focus"]:
		btn.add_theme_stylebox_override(state_key, sb)
	btn.add_theme_color_override("font_color", accent if active else Color(0.74, 0.82, 0.9))
	btn.add_theme_color_override("font_hover_color", accent if active else Color(0.92, 0.96, 1.0))


func _select_options_tab(idx: int) -> void:
	if g.options_tab_pages.is_empty():
		return
	g.options_active_tab = clampi(idx, 0, g.options_tab_pages.size() - 1)
	var accents: Array[Color] = [CMD_WEAPONS_COL, CMD_DEFENSE_COL, Color(0.55, 0.88, 1.0)]
	var hints: Array[String] = [
		"Missile settings apply to the next salvo you queue.",
		"Countermissile and escort point-defense settings apply to the selected ship or formation.",
		"Display, map overlays, and audio settings.",
	]
	for i in range(g.options_tab_pages.size()):
		var page: Control = g.options_tab_pages[i]
		page.visible = (i == g.options_active_tab)
		if i < g.options_tab_btns.size():
			var tb: Button = g.options_tab_btns[i]
			_style_options_tab_btn(tb, i == g.options_active_tab, accents[mini(i, accents.size() - 1)])
	if g.options_tab_hint != null and g.options_active_tab < hints.size():
		g.options_tab_hint.text = hints[g.options_active_tab]


func _style_cmd(btn: Button, icon_name: String, color: Color) -> void:
	btn.icon = _icon(icon_name)
	btn.add_theme_constant_override("icon_max_width", CMD_ICON_PX)
	btn.add_theme_constant_override("h_separation", 5)
	btn.set_meta("cmd_color", color)
	_tint_button(btn, Color(0, 0, 0, 0))


func _style_option(opt: OptionButton, color: Color) -> void:
	opt.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	opt.focus_mode = Control.FOCUS_NONE
	opt.add_theme_constant_override("icon_max_width", CMD_ICON_PX)
	opt.add_theme_constant_override("h_separation", 5)
	opt.get_popup().add_theme_constant_override("icon_max_width", CMD_ICON_PX)
	for key in ["icon_normal_color", "icon_hover_color", "icon_focus_color", "icon_pressed_color"]:
		opt.add_theme_color_override(key, color)


# Show a button's state by colour: pass a tint (amber = queued, violet = silent), or alpha 0 for its
# normal look (icon in its compartment colour, standard text).
func _tint_button(btn: Button, tint: Color) -> void:
	var base: Color = btn.get_meta("cmd_color", Color(1, 1, 1))
	for key in ["icon_normal_color", "icon_hover_color", "icon_focus_color", "icon_pressed_color"]:
		btn.add_theme_color_override(key, tint if tint.a > 0.0 else base)
	for key in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		if tint.a > 0.0:
			btn.add_theme_color_override(key, tint)
		else:
			btn.remove_theme_color_override(key)


# A small coloured caption at the start of an options row.
func _group_heading(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(84, 0)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 12)
	return label


# Build 78: an options checkbox with a tinted icon beside its text, like the command bar buttons.
func _style_check(cb: CheckBox, icon_name: String, color: Color) -> void:
	cb.icon = _icon(icon_name)
	cb.add_theme_constant_override("icon_max_width", CMD_ICON_PX)
	cb.add_theme_constant_override("h_separation", 5)
	for key in ["icon_normal_color", "icon_hover_color", "icon_focus_color", "icon_pressed_color", "icon_hover_pressed_color"]:
		cb.add_theme_color_override(key, color)


# Build 78: a small icon and caption in front of a number box in the options drawer.
func _option_caption(parent: Container, icon_name: String, text: String, color: Color, tip: String) -> void:
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 4)
	pair.tooltip_text = tip
	pair.mouse_filter = Control.MOUSE_FILTER_PASS
	var pic := TextureRect.new()
	pic.texture = _icon(icon_name)
	pic.modulate = color
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(CMD_ICON_PX, CMD_ICON_PX)
	pic.mouse_filter = Control.MOUSE_FILTER_PASS
	pair.add_child(pic)
	var label := Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	pair.add_child(label)
	parent.add_child(pair)


# Build 119: keep an option's icon+caption glued to its control when wrapping inside an HFlowContainer.
func _option_item(parent: Container, icon_name: String, text: String, color: Color, ctrl: Control) -> HBoxContainer:
	var group := HBoxContainer.new()
	group.add_theme_constant_override("separation", 5)
	_option_caption(group, icon_name, text, color, ctrl.tooltip_text)
	group.add_child(ctrl)
	parent.add_child(group)
	return group


func _section_panel(content: Control, tint: Color, filled: bool = false) -> PanelContainer:
	var box := PanelContainer.new()
	var style := StyleBoxFlat.new()
	# Controls sit on a dark backing sized to their own rows, so they stay legible over the stars.
	style.bg_color = tint if filled else Color(0.03, 0.05, 0.08, 0.85)
	style.border_color = Color(0.2, 0.34, 0.45, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	box.add_theme_stylebox_override("panel", style)
	box.add_child(content)
	return box


func _build_ui() -> void:
	var panel := VBoxContainer.new()
	# Build 119: clamp strictly across viewport width so command rows wrap inside 1920x1080 at 100%-145% scale.
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 8.0
	panel.offset_right = -8.0
	panel.offset_top = -float(g.PANEL_H) - 46.0
	panel.offset_bottom = -46.0
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Rows sit on the bottom edge, so rows that hide (incoming, replay) leave no gap.
	panel.alignment = BoxContainer.ALIGNMENT_END
	# Build 82: the panel's own box (PANEL_H tall) no longer catches clicks; only its visible rows do.
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.cmd_panel = panel
	g.add_child(panel)

	# Build 133: Unified 30px Top Tactical Header Bar (Flag Bridge Plot Tank).
	g.tactical_header = TacticalHeaderBarType.new()
	g.tactical_header.anchor_left = 0.0
	g.tactical_header.anchor_right = 1.0
	g.tactical_header.anchor_top = 0.0
	g.tactical_header.anchor_bottom = 0.0
	g.tactical_header.offset_left = 0.0
	g.tactical_header.offset_right = 0.0
	g.tactical_header.offset_top = 0.0
	g.tactical_header.offset_bottom = 30.0
	g.tactical_header.cycle_view_pressed.connect(g._cycle_map_preset)
	g.tactical_header.toggle_names_pressed.connect(g._toggle_ship_names_mode)
	g.tactical_header.toggle_arcs_pressed.connect(func() -> void:
		var currently_on: bool = bool(g.arcs_pinned) or (g.map_overlay != null and bool(g.map_overlay.layer_enabled("firing_arcs")))
		var next_on: bool = not currently_on
		g.arcs_pinned = next_on
		if g.map_overlay != null:
			g.map_overlay.set_layer("firing_arcs", next_on)
			g.map_overlay.set_layer("range_rings", next_on)
			g._sync_map_overlay_ui()
		g._refresh_tactical_header()
		g.queue_redraw()
	)
	g.tactical_header.toggle_compact_hud_pressed.connect(g._toggle_compact_hud)
	g.tactical_header.toggle_clear_view_pressed.connect(g._toggle_clear_view)
	g.tactical_header.menu_pressed.connect(func() -> void: g.strategic_bridge_ops._open_pause_menu("tactical"))
	g.add_child(g.tactical_header)

	# Build 407 (Packet 10): Clickable top-right Tactical Alert Jump Stack.
	g.alert_stack_box = VBoxContainer.new()
	g.alert_stack_box.name = "TacticalAlertJumpStack"
	g.alert_stack_box.add_theme_constant_override("separation", 4)
	g.alert_stack_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.alert_stack_box.visible = false
	g.add_child(g.alert_stack_box)

	# Build 133: Floating Top-Center Target Telemetry Pill beneath the 30px header.
	g.estimate_strip = ReadoutStripType.new()
	g.estimate_strip.anchor_left = 0.0
	g.estimate_strip.anchor_right = 1.0
	g.estimate_strip.anchor_top = 0.0
	g.estimate_strip.anchor_bottom = 0.0
	g.estimate_strip.offset_left = 220.0
	g.estimate_strip.offset_right = -220.0
	g.estimate_strip.offset_top = 34.0
	g.estimate_strip.offset_bottom = 70.0
	g.estimate_strip.clip_contents = true
	g.add_child(g.estimate_strip)

	# Build 134: Centered, balanced 3-tier CIC Flag Bridge Bottom Console (zero dead space).
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 4)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	var weapons := _compartment(row, "WEAPONS", CMD_WEAPONS_COL)
	var sensors := _compartment(row, "SENSORS", CMD_SENSORS_COL)
	# turn_left & turn_right flank TimelineStrip on the unified bottom-center WEGO Execution Deck.
	var turn_left := HBoxContainer.new()
	turn_left.add_theme_constant_override("separation", 6)
	var turn_right := HBoxContainer.new()
	turn_right.add_theme_constant_override("separation", 6)
	var line2 := HFlowContainer.new()
	line2.visible = false
	var groups_box := HBoxContainer.new()
	groups_box.add_theme_constant_override("separation", 2)
	var ship_box := _compartment(line2, "SHIP", CMD_SHIP_COL)
	var form_box := _compartment(line2, "FORMATION", CMD_FORM_COL)
	# Build 119: compact 3-tab WEAPONS OPTIONS drawer (max ~700px wide, zero horizontal overflow).
	var options_box := VBoxContainer.new()
	options_box.add_theme_constant_override("separation", 6)
	options_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var opt_header := HBoxContainer.new()
	opt_header.add_theme_constant_override("separation", 6)
	opt_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.options_tab_btns = []
	g.options_tab_pages = []
	var tab_titles: Array[String] = ["Missile Fire", "Defenses & Escort", "Orders & Visuals"]
	for ti in range(tab_titles.size()):
		var tab_btn := Button.new()
		tab_btn.text = tab_titles[ti]
		tab_btn.focus_mode = Control.FOCUS_NONE
		tab_btn.add_theme_font_size_override("font_size", 12)
		tab_btn.pressed.connect(_select_options_tab.bind(ti))
		opt_header.add_child(tab_btn)
		g.options_tab_btns.append(tab_btn)
	var opt_spacer := Control.new()
	opt_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt_header.add_child(opt_spacer)
	var opt_close := Button.new()
	opt_close.text = "×"
	opt_close.flat = true
	opt_close.tooltip_text = "Close the options (the Options button does the same)."
	opt_header.add_child(opt_close)
	options_box.add_child(opt_header)
	g.options_tab_hint = Label.new()
	g.options_tab_hint.text = "Missile settings apply to the next salvo you queue."
	g.options_tab_hint.add_theme_color_override("font_color", Color(0.62, 0.7, 0.78))
	g.options_tab_hint.add_theme_font_size_override("font_size", 11)
	g.options_tab_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g.options_tab_hint.custom_minimum_size = Vector2(200.0, 0.0)
	g.options_tab_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_box.add_child(g.options_tab_hint)
	# Tab 1: Missile Fire (LAUNCH + TIMING & FLEET FIRE in 2 compact rows).
	var opt_tab_missile := VBoxContainer.new()
	opt_tab_missile.add_theme_constant_override("separation", 6)
	opt_tab_missile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_box.add_child(opt_tab_missile)
	var opt_launch := _compartment_flow(opt_tab_missile, "LAUNCH", CMD_WEAPONS_COL)
	var opt_timing := _compartment_flow(opt_tab_missile, "TIMING & FLEET FIRE", CMD_WEAPONS_COL)
	var opt_fleet := opt_timing
	g.options_missile_row = opt_timing
	# Tab 2: Defenses & Escort (COUNTERMISSILES + ESCORT in 2 compact rows).
	var opt_tab_defense := VBoxContainer.new()
	opt_tab_defense.add_theme_constant_override("separation", 6)
	opt_tab_defense.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_box.add_child(opt_tab_defense)
	var opt_cms := _compartment_flow(opt_tab_defense, "COUNTERMISSILES", CMD_DEFENSE_COL)
	var opt_escort := _compartment_flow(opt_tab_defense, "ESCORT", CMD_DEFENSE_COL)
	g.options_defense_row = opt_cms
	# Tab 3: Orders & Visuals (AUTOMATION on row 1, SHIP & VISUALS on row 2).
	var opt_tab_orders := VBoxContainer.new()
	opt_tab_orders.add_theme_constant_override("separation", 6)
	opt_tab_orders.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_box.add_child(opt_tab_orders)
	var opt_auto := _compartment_flow(opt_tab_orders, "AUTOMATION", CMD_DEFENSE_COL)
	var opt_ship_vis := _compartment_flow(opt_tab_orders, "DISPLAY & VISUALS", CMD_DEFENSE_COL)
	g.options_tab_pages = [opt_tab_missile, opt_tab_defense, opt_tab_orders]
	_select_options_tab(0)
	g.advanced_row = opt_launch
	g.advanced_panel = _section_panel(options_box, Color(0.04, 0.07, 0.11, 0.95), true)
	g.advanced_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var drawer_style: StyleBoxFlat = g.advanced_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if drawer_style != null:
		drawer_style.border_color = Color(CMD_WEAPONS_COL, 0.55)
		drawer_style.border_width_top = 2
		drawer_style.content_margin_left = 10.0
		drawer_style.content_margin_right = 10.0
		drawer_style.content_margin_top = 6.0
		drawer_style.content_margin_bottom = 6.0
	g.advanced_panel.visible = false
	# Build 79: the drawer lives in a movable frame (see _build_panel_frames), not anchored here.
	g.add_child(g.advanced_panel)

	var t_label := Label.new()
	t_label.text = "Thrust"

	g.thrust_slider = HSlider.new()
	g.thrust_slider.min_value = 0
	g.thrust_slider.max_value = 100
	g.thrust_slider.step = 1
	g.thrust_slider.custom_minimum_size = Vector2(150, 0)
	_style_slider(g.thrust_slider)
	g.thrust_slider.value_changed.connect(g._on_thrust_changed)
	g.thrust_slider.tooltip_text = "Planned thrust. When the ship is coasting (after a broadside), moving this restarts the drive."

	var salvo_icon := TextureRect.new()
	salvo_icon.texture = _icon("salvo")
	salvo_icon.modulate = CMD_WEAPONS_COL
	salvo_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	salvo_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	salvo_icon.custom_minimum_size = Vector2(CMD_ICON_PX, CMD_ICON_PX)
	salvo_icon.tooltip_text = "Missiles in the salvo, queued on the time bar with Fire."
	weapons.add_child(salvo_icon)

	g.launch_spin = SpinBox.new()
	g.launch_spin.min_value = 1
	g.launch_spin.max_value = 1
	g.launch_spin.value = 1
	g.launch_spin.value_changed.connect(func(v: float) -> void:
		g.launch_spin_user_val = int(v)
		g.launch_spin_auto_full = int(v) >= int(g.launch_spin.max_value)
		g._update_status()
	)
	g.launch_spin.tooltip_text = "Missiles in the salvo (applies to both Fire and Manual Fire). Automatically capped to what the selected ship or group can fire."
	weapons.add_child(g.launch_spin)

	# Build 99 (Option B): Special missile type selector on the launch bar.
	g.missile_type_option = OptionButton.new()
	for mt_id in MissileTypesType.ORDER:
		g.missile_type_option.add_item(MissileTypesType.display_name(mt_id))
	_style_option(g.missile_type_option, CMD_WEAPONS_COL)
	g.missile_type_option.tooltip_text = "Missile loadout for queued & manual salvos:\nStandard: balanced.\nExtended-Range: +60%% endurance (2 mag/tube, +1 MQL, +25%% reload).\nStealth: detected at 30%% range (-35%% endurance).\nEW / Jammer: EM burst at 14 hx fouls enemy sensors 15 s & disrupts CMs.\nIntel Probe: +1 intel on hit (inside sensor range)."
	g.missile_type_option.item_selected.connect(func(idx: int) -> void:
		var sel_t: String = str(MissileTypesType.ORDER[clampi(idx, 0, MissileTypesType.ORDER.size() - 1)])
		if g.probe_check != null:
			g.probe_check.set_pressed_no_signal(sel_t == "probe")
		if g.launch_spin != null:
			var le: LineEdit = g.launch_spin.get_line_edit()
			if le != null and le.has_focus():
				le.release_focus()
		g._sync_launch_spin(g._current_launch_capacity(), true)
		g._update_status()
	)
	weapons.add_child(g.missile_type_option)

	g.probe_check = CheckBox.new()
	g.probe_check.text = "Probe salvo"
	g.probe_check.tooltip_text = "Fire this salvo as intelligence probes at the target (one landed probe = +1 intel)."
	# Hidden for now (owner request, Build 60): special missile types will come back as their own feature.
	g.probe_check.visible = false
	g.advanced_row.add_child(g.probe_check)

	g.ballistic_check = CheckBox.new()
	g.ballistic_check.text = "Ballistic coast"
	g.ballistic_check.tooltip_text = "Launch inert. The salvo inherits the ship's velocity and activates later."
	_style_check(g.ballistic_check, "ballistic", CMD_WEAPONS_COL)
	g.advanced_row.add_child(g.ballistic_check)

	g.off_bore_check = CheckBox.new()
	g.off_bore_check.text = "Off-bore tubes"
	g.off_bore_check.tooltip_text = "House rule: tubes that don't bear on the enemy fire too, as a separate salvo. Powered: +%d MQL while the missiles turn. With Ballistic coast: they drift out along their tubes and lie in wait, then set up their attack when they activate." % int(g.OFF_BORE_MQL_PENALTY)
	_style_check(g.off_bore_check, "off_bore", CMD_WEAPONS_COL)
	g.advanced_row.add_child(g.off_bore_check)

	g.wait_arc_check = CheckBox.new()
	g.wait_arc_check.text = "Wait until tubes bear"
	g.wait_arc_check.button_pressed = true
	g.wait_arc_check.tooltip_text = "A queued salvo holds until enough tubes bear on the enemy, then fires. It fires with whatever bears by the end of the cycle. Linked salvos wait for each other."
	_style_check(g.wait_arc_check, "wait_bear", CMD_WEAPONS_COL)
	g.advanced_row.add_child(g.wait_arc_check)

	g.spread_spin = SpinBox.new()
	g.spread_spin.min_value = 0
	g.spread_spin.max_value = 100
	g.spread_spin.step = 10
	g.spread_spin.value = round(float(g.FIRE_SPREAD_SHARE) * 100.0)
	g.spread_spin.suffix = "%"
	g.spread_spin.tooltip_text = "When a linked group fires together (Fire or Manual Fire), it spreads its missiles so each target gets about enough to destroy it, aiming to destroy at least this share of the enemy ships it can see.\nYour chosen target is always engaged first. A target too tough for one ship takes as many ships as it needs; one the whole group can't destroy takes everyone.\n0% = everyone fires on the chosen target."
	_option_item(opt_fleet, "spread", "Spread fire", CMD_WEAPONS_COL, g.spread_spin)

	# Build 263: Target Priority Doctrine selector for squadron fire distribution.
	g.fire_priority_option = OptionButton.new()
	g.fire_priority_option.add_item("Balanced")
	g.fire_priority_option.add_item("Capital Killers")
	g.fire_priority_option.add_item("Finish Wounded")
	g.fire_priority_option.add_item("Screen Clear")
	_style_option(g.fire_priority_option, CMD_WEAPONS_COL)
	g.fire_priority_option.tooltip_text = "Target Priority Doctrine when spreading squadron fire:\nBalanced: wounded + high-threat mix.\nCapital Killers: prioritize heaviest enemy tube counts.\nFinish Wounded: concentrate on already-damaged hulls.\nScreen Clear: sweep lighter escorts and flankers first."
	g.fire_priority_option.item_selected.connect(func(idx: int) -> void:
		var modes := ["balanced", "capitals", "cripple", "screen"]
		g.fire_priority_mode = modes[clampi(idx, 0, modes.size() - 1)]
		g._log("[color=#80f0ff]Fire-Control Doctrine set: %s.[/color]" % g.fire_priority_option.get_item_text(idx))
		g._update_status()
	)
	_option_item(opt_fleet, "salvo", "Priority", CMD_WEAPONS_COL, g.fire_priority_option)

	g.cm_reserve_spin = SpinBox.new()
	g.cm_reserve_spin.min_value = 0
	g.cm_reserve_spin.max_value = 200
	g.cm_reserve_spin.step = 1
	g.cm_reserve_spin.tooltip_text = "Countermissiles the selected ship or formation keeps back. Automatic launches never dip into the reserve; manual ones can."
	g.cm_reserve_spin.value_changed.connect(func(v: float) -> void:
		for ship in g._posture_ships():
			ship["cm_reserve"] = int(v)
	)
	_option_item(opt_cms, "reserve", "Reserve", CMD_DEFENSE_COL, g.cm_reserve_spin)
	g.cm_cover_check = CheckBox.new()
	g.cm_cover_check.text = "Cover escorts"
	g.cm_cover_check.tooltip_text = "Automatic countermissiles also engage salvos aimed at the other friendly ship, not just this one."
	g.cm_cover_check.toggled.connect(func(on: bool) -> void:
		for ship in g._posture_ships():
			ship["cm_cover"] = on
	)
	_style_check(g.cm_cover_check, "cm_2", CMD_DEFENSE_COL)
	opt_cms.add_child(g.cm_cover_check)
	g.escort_check = CheckBox.new()
	g.escort_check.text = "Escort partner"
	g.escort_check.tooltip_text = "Each cycle this ship makes a crew check to escort the other friendly ship (C5.143). While escorting and within %d hexes, on the side a salvo comes from, its point defense also fires at salvos hitting its partner." % int(g.ESCORT_PD_RANGE)
	g.escort_check.toggled.connect(func(on: bool) -> void:
		for ship in g._posture_ships():
			ship["escort_partner"] = on
	)
	_style_check(g.escort_check, "escort", CMD_DEFENSE_COL)
	opt_escort.add_child(g.escort_check)
	g.escort_pd_reserve_spin = SpinBox.new()
	g.escort_pd_reserve_spin.min_value = 0
	g.escort_pd_reserve_spin.max_value = 75
	g.escort_pd_reserve_spin.step = 25
	g.escort_pd_reserve_spin.suffix = "%"
	g.escort_pd_reserve_spin.tooltip_text = "C5.143: share of this escort's facing point defense held back for its own defense (never donated to the ward)."
	g.escort_pd_reserve_spin.value_changed.connect(func(v: float) -> void:
		for ship in g._posture_ships():
			ship["escort_pd_reserve"] = int(v)
		g._update_info()
	)
	_option_item(opt_escort, "reserve", "Hold PD", CMD_DEFENSE_COL, g.escort_pd_reserve_spin)
	g.escort_pd_cap_spin = SpinBox.new()
	g.escort_pd_cap_spin.min_value = 0
	g.escort_pd_cap_spin.max_value = 20
	g.escort_pd_cap_spin.step = 1
	g.escort_pd_cap_spin.tooltip_text = "C5.143: maximum PD kills this escort will donate to one salvo (0 = donate all kills rolled)."
	g.escort_pd_cap_spin.value_changed.connect(func(v: float) -> void:
		for ship in g._posture_ships():
			ship["escort_pd_cap"] = int(v)
	)
	_option_item(opt_escort, "escort", "Max donate", CMD_DEFENSE_COL, g.escort_pd_cap_spin)
	g.auto_wedge_option = OptionButton.new()
	for aw_lbl in ["Manual", "Aggressive", "Balanced", "Cautious"]:
		g.auto_wedge_option.add_item(aw_lbl)
	_style_option(g.auto_wedge_option, CMD_DEFENSE_COL)
	g.auto_wedge_option.tooltip_text = "Auto-defense wedge roll posture for the selected ship or group.\nAggressive: rolls only on 10+ missiles inside 24 hx.\nBalanced: 6+ missiles inside 30 hx.\nCautious: 3+ missiles inside 40 hx."
	g.auto_wedge_option.item_selected.connect(func(idx: int) -> void:
		g._set_auto_wedge(str(["manual", "aggressive", "balanced", "cautious"][clampi(idx, 0, 3)]))
	)
	_option_item(opt_auto, "wedge_level", "Auto-wedge", CMD_DEFENSE_COL, g.auto_wedge_option)
	g.standing_order_option = OptionButton.new()
	for so_lbl in ["Manual", "Engage", "Screen flag", "Stand off"]:
		g.standing_order_option.add_item(so_lbl)
	_style_option(g.standing_order_option, CMD_DEFENSE_COL)
	g.standing_order_option.tooltip_text = "Standing orders for the selected ship or group (manual move/fire orders always take priority):\nEngage: hold combat range, turn broadside and fire automatically.\nScreen flag: escort flagship within 3 hx with PD + CMs.\nStand off: kite at long range and fire."
	g.standing_order_option.item_selected.connect(func(idx: int) -> void:
		g._set_standing_order(str(["none", "engage", "screen", "standoff"][clampi(idx, 0, 3)]))
	)
	_option_item(opt_auto, "broadside", "Order", CMD_DEFENSE_COL, g.standing_order_option)
	g.standing_posture_option = OptionButton.new()
	for sp_lbl in ["Aggressive", "Balanced", "Cautious"]:
		g.standing_posture_option.add_item(sp_lbl)
	g.standing_posture_option.select(1)
	_style_option(g.standing_posture_option, CMD_DEFENSE_COL)
	g.standing_posture_option.tooltip_text = "Posture for Engage / Stand off orders (sets preferred range: Aggressive 35 hx, Balanced 65 hx, Cautious 95 hx)."
	g.standing_posture_option.item_selected.connect(func(idx: int) -> void:
		var p: String = str(["aggressive", "balanced", "cautious"][clampi(idx, 0, 2)])
		for ship in g._posture_ships():
			ship["standing_posture"] = p
		g._update_info()
	)
	_option_item(opt_auto, "reserve", "Posture", CMD_DEFENSE_COL, g.standing_posture_option)
	g.overthrust_check = CheckBox.new()
	g.overthrust_check.text = "Overthrust"
	g.overthrust_check.tooltip_text = "Engineer ability: +25%%..+50%% top speed & accel for this cycle (by ENG grade), with a 5%%..30%% impeller burnout check at cycle end."
	g.overthrust_check.toggled.connect(func(on: bool) -> void:
		for ship in g._posture_ships():
			ship["overthrust"] = on
		g._update_status()
	)
	_style_check(g.overthrust_check, "broadside", CMD_DEFENSE_COL)
	opt_ship_vis.add_child(g.overthrust_check)
	g.drive_prio_check = CheckBox.new()
	g.drive_prio_check.text = "Drive DC"
	g.drive_prio_check.tooltip_text = "Engineer ability: prioritize impeller nodes in damage control (+2 to drive repair rolls, -1 to other repairs)."
	g.drive_prio_check.toggled.connect(func(on: bool) -> void:
		for ship in g._posture_ships():
			ship["eng_priority_drive"] = on
		g._update_status()
	)
	_style_check(g.drive_prio_check, "reserve", CMD_DEFENSE_COL)
	g.drive_prio_check.visible = false
	opt_ship_vis.add_child(g.drive_prio_check)
	g.dc_priority_option = OptionButton.new()
	g.dc_priority_option.add_item("DC: Balanced", 0)
	g.dc_priority_option.add_item("DC: Drive & Impeller", 1)
	g.dc_priority_option.add_item("DC: Sidewalls", 2)
	g.dc_priority_option.add_item("DC: Weapons & FC", 3)
	g.dc_priority_option.add_item("DC: Sensors & EW", 4)
	g.dc_priority_option.tooltip_text = "Damage Control Priority (Build 252):\n• Balanced: standard repair queue.\n• Drive / Sidewalls / Weapons / Sensors: assigns DC parties to that subsystem first (+2 repair roll, -1 to other systems).\n• Sensors & EW also scrubs 5s off EW sensor fouling each cycle."
	g.dc_priority_option.item_selected.connect(func(idx: int) -> void:
		var prio: String = str(EngineeringOpsType.DC_PRIORITIES[clampi(idx, 0, EngineeringOpsType.DC_PRIORITIES.size() - 1)])
		for ship_item in (g._posture_ships() as Array):
			var ship: Dictionary = ship_item
			ship["dc_priority"] = prio
			ship["eng_priority_drive"] = (prio == "drive")
		g._update_status()
	)
	_style_option(g.dc_priority_option, CMD_DEFENSE_COL)
	opt_ship_vis.add_child(g.dc_priority_option)
	g.dc_triage_option = OptionButton.new()
	g.dc_triage_option.add_item("Triage: Standard", 0)
	g.dc_triage_option.add_item("Triage: Stabilize & Reinforce", 1)
	g.dc_triage_option.add_item("Triage: All-Hands Surge (+DC)", 2)
	g.dc_triage_option.tooltip_text = "Battle-Damage Triage Posture (Build 267):\n• Standard: normal DC parties and 10-cycle jury rigs.\n• Stabilize & Reinforce: extends active jury rigs (+3 cycles, max +6), +1 repair on survival systems (impellers/sidewalls/bridge/PD/ECM), -1 on weapons.\n• All-Hands Surge: +1 DC party (+2 w/ Veteran/Elite ENG) & +1 all repair rolls, but -12% stamina/cycle (min 25%) and +1 outgoing MQL."
	g.dc_triage_option.item_selected.connect(func(idx: int) -> void:
		var tm: String = str(EngineeringOpsType.DC_TRIAGE_MODES[clampi(idx, 0, EngineeringOpsType.DC_TRIAGE_MODES.size() - 1)])
		var changed: Array = []
		for ship_item in (g._posture_ships() as Array):
			var ship: Dictionary = ship_item
			if EngineeringOpsType.dc_triage_mode(ship) == tm:
				continue
			ship["dc_triage_mode"] = tm
			changed.append(ship)
		if not changed.is_empty():
			g._log("[color=#74d8ff]DC TRIAGE (%s): %s set to %s.[/color]" % [EngineeringOpsType.dc_triage_label(tm), g._ship_names(changed), EngineeringOpsType.dc_triage_label(tm)])
		g._update_status()
		g.queue_redraw()
	)
	_style_option(g.dc_triage_option, CMD_DEFENSE_COL)
	opt_ship_vis.add_child(g.dc_triage_option)
	g.gravitic_pulse_check = CheckBox.new()
	g.gravitic_pulse_check.text = "Gravitic Pulse"
	g.gravitic_pulse_check.button_pressed = g.gravitic_pulse_override
	g.gravitic_pulse_check.tooltip_text = "FTL Graviton Pulse Filtering (BuRes Sensors Lv 2): eliminates light-speed lag on friendly probe/satellite pulse orders, echoes, and sensor reports."
	g.gravitic_pulse_check.toggled.connect(func(on: bool) -> void:
		g.gravitic_pulse_override = on
		g._update_status()
	)
	_style_check(g.gravitic_pulse_check, "pulse", CMD_SENSORS_COL)
	opt_ship_vis.add_child(g.gravitic_pulse_check)
	g.ew_mode_option = OptionButton.new()
	g.ew_mode_option.add_item("EW: Passive", 0)
	g.ew_mode_option.add_item("EW: Active Jamming (+2 ECM)", 1)
	g.ew_mode_option.add_item("EW: Burn-Through (+30% Sen)", 2)
	g.ew_mode_option.tooltip_text = "Active Electronic Warfare suite mode (Build 250/265):\n• Passive: baseline ECM, MQL, sensors, and emission signature.\n• Active Jamming: +2 ECM + 6-hex Jamming Umbrella (+1 ECM to nearby allies), but +1 outgoing MQL, -15% sensor range, +45% signature (breaks Silent Running).\n• Sensor Burn-Through: +30% sensor range, -1 outgoing MQL, -0.4s Auto-CM lock, and -1 ECM punch vs enemy active jamming/umbrella, but -1 own ECM and +55% signature."
	g.ew_mode_option.item_selected.connect(func(idx: int) -> void:
		var mode_str: String = str(DefenseResolverType.EW_MODES[clampi(idx, 0, DefenseResolverType.EW_MODES.size() - 1)])
		g.sensor_contact_ops._set_ew_mode(mode_str)
	)
	_style_option(g.ew_mode_option, CMD_SENSORS_COL)
	opt_ship_vis.add_child(g.ew_mode_option)
	g.decoy_mode_option = OptionButton.new()
	g.decoy_mode_option.add_item("Decoy: Auto (4+)", 0)
	g.decoy_mode_option.add_item("Decoy: Heavy Only (10+)", 1)
	g.decoy_mode_option.add_item("Decoy: Hold Fire", 2)
	g.decoy_mode_option.tooltip_text = "ECM Decoy deployment doctrine (Build 265):\n• Auto (4+): spend decoys automatically on incoming salvos of 4+ missiles.\n• Heavy Only (10+): conserve decoys for heavy salvos of 10+ missiles.\n• Hold Fire: hold all decoys in reserve."
	g.decoy_mode_option.item_selected.connect(func(idx: int) -> void:
		var dmode_str: String = str(DefenseResolverType.DECOY_MODES[clampi(idx, 0, DefenseResolverType.DECOY_MODES.size() - 1)])
		g.sensor_contact_ops._set_decoy_mode(dmode_str)
	)
	_style_option(g.decoy_mode_option, CMD_SENSORS_COL)
	opt_ship_vis.add_child(g.decoy_mode_option)
	g.bloom_check = CheckBox.new()
	g.bloom_check.text = "Neon Glow"
	g.bloom_check.button_pressed = GameSettingsType.hdr_bloom_enabled()
	g.bloom_check.tooltip_text = "Enable optional GPU HDR 2D Bloom & additive neon vector lighting (off by default for 1080p SDR performance)."
	g.bloom_check.toggled.connect(func(on: bool) -> void:
		GameSettingsType.set_hdr_bloom_enabled(on, true)
		if g.vector_vfx != null:
			g.vector_vfx.set_bloom_enabled(on)
	)
	_style_check(g.bloom_check, "broadside", CMD_DEFENSE_COL)
	opt_ship_vis.add_child(g.bloom_check)
	g.warp_grid_check = CheckBox.new()
	g.warp_grid_check.text = "Warp Grid"
	g.warp_grid_check.button_pressed = true
	g.warp_grid_check.tooltip_text = "Show the reactive space-time grid that ripples on impacts and ship explosions."
	g.warp_grid_check.toggled.connect(func(on: bool) -> void:
		if g.vector_vfx != null:
			g.vector_vfx.set_warp_grid_enabled(on)
	)
	_style_check(g.warp_grid_check, "reserve", CMD_DEFENSE_COL)
	opt_ship_vis.add_child(g.warp_grid_check)
	var sfx_pair := HBoxContainer.new()
	sfx_pair.add_theme_constant_override("separation", 5)
	g.audio_check = CheckBox.new()
	g.audio_check.text = "SFX"
	g.audio_check.button_pressed = true
	g.audio_check.tooltip_text = "Enable procedural tactical sound effects (hotkey: M to mute/unmute)."
	g.audio_check.toggled.connect(func(on: bool) -> void:
		if g.tactical_audio != null:
			g.tactical_audio.set_enabled(on)
	)
	_style_check(g.audio_check, "broadside", CMD_DEFENSE_COL)
	sfx_pair.add_child(g.audio_check)
	g.audio_vol_slider = HSlider.new()
	g.audio_vol_slider.min_value = 0.0
	g.audio_vol_slider.max_value = 100.0
	g.audio_vol_slider.step = 5.0
	g.audio_vol_slider.value = roundf(GameSettingsType.sfx_volume() * 100.0)
	g.audio_vol_slider.custom_minimum_size = Vector2(72.0, 0.0)
	g.audio_vol_slider.tooltip_text = "Master SFX volume (0-100%)."
	_style_slider(g.audio_vol_slider)
	g.audio_vol_slider.value_changed.connect(func(v: float) -> void:
		GameSettingsType.set_sfx_volume(v / 100.0, true)
		g._sync_audio_volume_from_settings()
	)
	sfx_pair.add_child(g.audio_vol_slider)
	opt_ship_vis.add_child(sfx_pair)
	var chatter_cb := CheckBox.new()
	chatter_cb.text = "CIC Chatter"
	chatter_cb.button_pressed = GameSettingsType.chatter_sfx_enabled()
	chatter_cb.tooltip_text = "Enable muted military radio intercom chatter while the simulation is running."
	chatter_cb.toggled.connect(func(on: bool) -> void:
		GameSettingsType.set_chatter_sfx_enabled(on, true)
		if not on and g.tactical_audio != null and g.tactical_audio.chatter_bg_player != null:
			g.tactical_audio.chatter_bg_player.stop()
	)
	_style_check(chatter_cb, "reserve", CMD_DEFENSE_COL)
	opt_ship_vis.add_child(chatter_cb)
	# Build 125: Battle Map De-Clutter preset button, Clear View (H), and per-layer toggles.
	g.map_preset_btn = Button.new()
	g.map_preset_btn.text = "Map: %s (V)" % MapOverlayConfigType.label_for(g.map_overlay.preset)
	g.map_preset_btn.tooltip_text = "Cycle Battle Map Clutter preset: Clean (Recommended) -> Minimal -> Full.\nHotkey: V. Hold R anytime to peek Range Rings & Firing Arcs."
	g.map_preset_btn.pressed.connect(g._cycle_map_preset)
	opt_ship_vis.add_child(g.map_preset_btn)
	g.ship_cad_btn = Button.new()
	g.ship_cad_btn.text = "Ships: CAD" if GameSettingsType.ship_cad_enabled() else "Ships: Legacy"
	g.ship_cad_btn.tooltip_text = "Toggle Battle Map ship graphics between High-Detail Faction CAD schematics and Legacy Dumbbell silhouettes for side-by-side comparison."
	g.ship_cad_btn.pressed.connect(g._toggle_ship_cad_mode)
	opt_ship_vis.add_child(g.ship_cad_btn)
	g.clear_view_btn = Button.new()
	g.clear_view_btn.text = "Clear View (H)"
	g.clear_view_btn.tooltip_text = "Collapse or restore all floating HUD panels (Fleet Roster, Ship Card, Bridge Comms, Options) for an unobstructed map. Hotkey: H."
	g.clear_view_btn.pressed.connect(g._toggle_clear_view)
	opt_ship_vis.add_child(g.clear_view_btn)
	for ml_spec in [
		{"k": "range_rings", "lbl": "Rings", "tip": "Always show missile & beam range rings (also shown automatically while aiming or holding R)."},
		{"k": "firing_arcs", "lbl": "Arcs", "tip": "Always show weapon firing arc wedges (also shown while aiming or holding R)."},
		{"k": "ghost_paths", "lbl": "Ghosts", "tip": "Always show predicted movement ghost trails (in Clean mode, hover the timeline strip to peek)."},
		{"k": "formation_guides", "lbl": "Form Guides", "tip": "Always show formation anchor crosses & settled station rings."},
		{"k": "ship_labels", "lbl": "Labels", "tip": "Show name labels on all ships (selected & hovered ships always show labels)."},
		{"k": "perf_readout", "lbl": "FPS", "tip": "Show bottom-right build & performance readout."},
		{"k": "salvo_telemetry", "lbl": "Telemetry", "tip": "Show projected salvo flight paths, TTI intercept reticles, drive burn-out ticks, and Apollo/Ghost Rider FTL relay arcs."},
	]:
		var mld: Dictionary = ml_spec
		var lk: String = str(mld["k"])
		var cb := CheckBox.new()
		cb.text = str(mld["lbl"])
		cb.button_pressed = bool(g.map_overlay.layer_enabled(lk))
		cb.tooltip_text = str(mld["tip"])
		cb.toggled.connect(func(on: bool) -> void:
			g.map_overlay.set_layer(lk, on)
			g.queue_redraw()
		)
		opt_ship_vis.add_child(cb)
		g.map_layer_checks[lk] = cb

	g.activation_spin = SpinBox.new()
	g.activation_spin.min_value = 0.5
	g.activation_spin.max_value = 60.0
	g.activation_spin.step = 0.5
	g.activation_spin.value = 10.0
	g.activation_spin.suffix = " s"
	g.activation_spin.tooltip_text = "Ballistic coast: how long the salvo drifts inert before its drive lights."
	_option_item(opt_timing, "timer", "Activate after", CMD_WEAPONS_COL, g.activation_spin)

	g.sync_mode_option = OptionButton.new()
	g.sync_mode_option.add_icon_item(_icon("sync"), "Sync launch")
	g.sync_mode_option.add_icon_item(_icon("salvo"), "Sync impact (ToT)")
	g.sync_mode_option.add_icon_item(_icon("sync"), "Linked salvo")
	_style_option(g.sync_mode_option, CMD_WEAPONS_COL)
	g.sync_mode_option.tooltip_text = "Sync launch: fire together.\nSync impact (ToT): auto-staggers launch delays (or uses ballistic coast) so salvos arrive on target together.\nLinked salvo (C3.17): ships in light-speed comms range rendezvous and merge into ONE combined salvo."
	g.sync_mode_option.item_selected.connect(func(index: int) -> void:
		if index == 1:
			g._auto_compute_tot(false)
		else:
			g._update_status()
	)
	weapons.add_child(g.sync_mode_option)
	var tot_row := HBoxContainer.new()
	tot_row.add_theme_constant_override("separation", 4)
	tot_row.tooltip_text = "Sync impact (ToT): salvos automatically time their launches (or ballistic coast) to arrive together at this delay."
	g.impact_delay_spin = SpinBox.new()
	g.impact_delay_spin.min_value = 5.0
	g.impact_delay_spin.max_value = 120.0
	g.impact_delay_spin.step = 0.5
	g.impact_delay_spin.value = 20.0
	g.impact_delay_spin.suffix = " s"
	g.impact_delay_spin.tooltip_text = tot_row.tooltip_text
	g.impact_delay_spin.value_changed.connect(func(_value: float) -> void: g._update_status())
	tot_row.add_child(g.impact_delay_spin)
	g.tot_auto_btn = Button.new()
	g.tot_auto_btn.text = "Auto ToT"
	_style_cmd(g.tot_auto_btn, "salvo", CMD_WEAPONS_COL)
	g.tot_auto_btn.tooltip_text = "Compute earliest simultaneous Time-on-Target impact time for the selected ships."
	g.tot_auto_btn.pressed.connect(func() -> void: g._auto_compute_tot(true))
	tot_row.add_child(g.tot_auto_btn)
	_option_item(opt_timing, "sync", "Impact after", CMD_WEAPONS_COL, tot_row)

	g.launch_btn = Button.new()
	g.launch_btn.text = "Fire"
	_style_cmd(g.launch_btn, "salvo", CMD_WEAPONS_COL)
	g.launch_btn.tooltip_text = "Queue this salvo on the time bar at the marked time."
	g.launch_btn.pressed.connect(g._on_launch)
	weapons.add_child(g.launch_btn)

	g.pod_box = HBoxContainer.new()
	g.pod_box.add_theme_constant_override("separation", 4)
	g.pod_box.visible = false
	g.pod_spin = SpinBox.new()
	g.pod_spin.min_value = 1
	g.pod_spin.max_value = 10
	g.pod_spin.value = 10
	g.pod_spin.suffix = " pods"
	g.pod_spin.tooltip_text = "Number of missile pods to roll (10 missiles/pod)."
	g.pod_spin.value_changed.connect(func(_v: float) -> void: g._refresh_pod_controls())
	g.pod_box.add_child(g.pod_spin)
	g.pod_hold_check = CheckBox.new()
	g.pod_hold_check.text = "Hold"
	g.pod_hold_check.button_pressed = true
	g.pod_hold_check.tooltip_text = "Hold (Cold Stack): deployed pods wait silently in space until you click Ignite Pods.\nPods inherit your ship's exact momentum & heading — come to a complete stop to lay a stationary stealth minefield!\nUncheck to use timed auto-ignition (+Activate after)."
	g.pod_hold_check.toggled.connect(func(on: bool) -> void:
		for sh_item in g._posture_ships():
			var sh: Dictionary = sh_item
			if bool(sh.get("auto_roll_pods", false)):
				sh["auto_roll_hold"] = on
		g._refresh_pod_controls()
	)
	g.pod_box.add_child(g.pod_hold_check)
	# Build 412 (Packet 13): Proximity Ambush Trigger toggle on HOLD cold pods (auto-ignite at 45 hx).
	var pod_prox_cb := CheckBox.new()
	pod_prox_cb.text = "Prox 45hx"
	pod_prox_cb.button_pressed = false
	pod_prox_cb.tooltip_text = "Proximity Ambush Trigger: HOLD cold pods automatically ignite when any hostile warship enters 45 hexes."
	pod_prox_cb.toggled.connect(func(on: bool) -> void:
		var sids: Array = []
		for sh_p in g._posture_ships():
			(sh_p as Dictionary)["pod_proximity_ambush"] = on
			sids.append(str((sh_p as Dictionary)["id"]))
		if g.pod_ops != null:
			for p_raw in g.pod_ops.active_pods:
				var pd: Dictionary = p_raw as Dictionary
				if not bool(pd.get("dead", false)) and str(pd.get("side", "")) == "friendly" and bool(pd.get("hold_fire", false)) and (sids.is_empty() or str(pd.get("ship_id", "")) in sids):
					pd["proximity_ambush"] = on
		g._log("[color=#ffd24c]Cold-pod Proximity Ambush (45 hx): %s.[/color]" % ("ARMED" if on else "DISARMED"))
		g.queue_redraw()
	)
	g.pod_box.add_child(pod_prox_cb)
	g.pod_auto_check = CheckBox.new()
	g.pod_auto_check.text = "Auto"
	g.pod_auto_check.button_pressed = false
	g.pod_auto_check.tooltip_text = "Auto-Roll Pods: automatically roll as many pods as each selected ship can deploy every single turn (uses current Hold & missile-type settings)."
	g.pod_auto_check.toggled.connect(g._on_auto_roll_pods_toggled)
	g.pod_box.add_child(g.pod_auto_check)
	g.pod_roll_btn = Button.new()
	g.pod_roll_btn.text = "Roll Pods"
	_style_cmd(g.pod_roll_btn, "salvo", CMD_WEAPONS_COL)
	g.pod_roll_btn.tooltip_text = "Roll missile pods (10 missiles/pod). Applies per ship across your selected group. With Hold checked, stack pods across cycles and ignite on command!"
	g.pod_roll_btn.pressed.connect(g._on_roll_pods_pressed)
	g.pod_box.add_child(g.pod_roll_btn)
	g.pod_ignite_btn = Button.new()
	g.pod_ignite_btn.text = "Ignite Pods"
	g.pod_ignite_btn.visible = false
	_style_cmd(g.pod_ignite_btn, "salvo", Color(1.0, 0.80, 0.25))
	g.pod_ignite_btn.tooltip_text = "Ignite staged cold pods onto your current target! (Hold Shift/Cmd/Ctrl to ignite ALL fleet staged pods.)"
	g.pod_ignite_btn.pressed.connect(g._on_ignite_pods_pressed)
	g.pod_box.add_child(g.pod_ignite_btn)
	weapons.add_child(g.pod_box)

	g.lac_box = HFlowContainer.new()
	g.lac_box.add_theme_constant_override("h_separation", 5)
	g.lac_box.add_theme_constant_override("v_separation", 4)
	g.lac_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.lac_box.visible = false
	g.lac_doctrine_option = OptionButton.new()
	g.lac_doctrine_option.add_item("Wing: CAP Screen", 0)
	g.lac_doctrine_option.add_item("Wing: Alpha Strike", 1)
	g.lac_doctrine_option.add_item("Wing: Standoff Recon", 2)
	_style_option(g.lac_doctrine_option, Color(0.32, 0.94, 0.68))
	g.lac_doctrine_option.tooltip_text = "CLAC Wing Command Doctrine (Build 285):\n• CAP Screen: 4.4-hx protective orbit around carrier with escort PD, CM cover & EW jamming umbrella.\n• Alpha Strike: V-chevron attack run onto target (-1 MQL coherent wing strike bonus when 2+ squadrons fly together).\n• Standoff Recon: 18-hx forward sensor picket arc (+35% passive sensor reach, -25% signature, holds >=32 hx standoff)."
	g.lac_doctrine_option.item_selected.connect(g._on_lac_doctrine_selected)
	g.lac_box.add_child(g.lac_doctrine_option)
	g.lac_launch_btn = Button.new()
	g.lac_launch_btn.text = "Launch LACs"
	_style_cmd(g.lac_launch_btn, "salvo", Color(0.32, 0.94, 0.68))
	g.lac_launch_btn.tooltip_text = "Launch up to this CLAC carrier's launch rate of embarked 6-craft LAC squadrons under the active Wing Doctrine."
	g.lac_launch_btn.pressed.connect(g._on_launch_lacs_pressed)
	g.lac_box.add_child(g.lac_launch_btn)
	g.lac_recall_btn = Button.new()
	g.lac_recall_btn.text = "Recall Wing"
	_style_cmd(g.lac_recall_btn, "maneuver", Color(1.0, 0.80, 0.28))
	g.lac_recall_btn.tooltip_text = "Order all deployed LAC squadrons of this CLAC to Return to Base (RTB) and automatically recover & rearm within 6 hexes."
	g.lac_recall_btn.pressed.connect(g._on_recall_lacs_pressed)
	g.lac_box.add_child(g.lac_recall_btn)
	g.lac_recover_btn = Button.new()
	g.lac_recover_btn.text = "Recover LACs"
	_style_cmd(g.lac_recover_btn, "escort", Color(0.32, 0.94, 0.68))
	g.lac_recover_btn.tooltip_text = "Immediately recover & rearm friendly LAC squadrons within 6 hexes into open hangar bays."
	g.lac_recover_btn.pressed.connect(g._on_recover_lacs_pressed)
	g.lac_box.add_child(g.lac_recover_btn)
	weapons.add_child(g.lac_box)

	g.unmask_qship_btn = Button.new()
	g.unmask_qship_btn.text = "UNMASK Q-SHIP!"
	g.unmask_qship_btn.visible = false
	_style_cmd(g.unmask_qship_btn, "manual_fire", Color(1.0, 0.74, 0.16))
	g.unmask_qship_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	g.unmask_qship_btn.tooltip_text = "Jettison false merchant hull panels to reveal concealed warship batteries!\nGrants 1 cycle of SURPRISE ALPHA-STRIKE (-2 MQL & +25% close-range damage) and shocks enemies within 40 hexes."
	g.unmask_qship_btn.pressed.connect(g._on_unmask_qship_pressed)
	weapons.add_child(g.unmask_qship_btn)

	g.options_btn = Button.new()
	g.options_btn.text = "Options"
	g.options_btn.toggle_mode = true
	_style_cmd(g.options_btn, "options", CMD_WEAPONS_COL)
	g.options_btn.tooltip_text = "Toggle Weapons, Defense & Ship AI Options Drawer"
	g.options_btn.toggled.connect(func(on: bool) -> void:
		if on:
			open_orders_drawer("options")
		elif _active_drawer == "options":
			close_orders_drawer()
	)
	opt_close.pressed.connect(func() -> void: close_orders_drawer())

	# Campaign menu: a small popover (above the command bar, on the right) for the battle and
	# campaign buttons, so they don't crowd the Options drawer.
	var camp_flow := HFlowContainer.new()
	camp_flow.add_theme_constant_override("h_separation", 6)
	camp_flow.add_theme_constant_override("v_separation", 4)
	camp_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.campaign_row = camp_flow
	g.campaign_row.add_child(_group_heading("CAMPAIGN", Color(0.85, 0.75, 1.0)))
	g.campaign_panel = _section_panel(g.campaign_row, Color(0.12, 0.1, 0.2, 0.95), true)
	g.campaign_panel.visible = false
	g.campaign_panel.anchor_left = 1.0
	g.campaign_panel.anchor_right = 1.0
	g.campaign_panel.anchor_top = 1.0
	g.campaign_panel.anchor_bottom = 1.0
	g.campaign_panel.offset_right = -10.0
	g.campaign_panel.offset_left = -970.0
	g.campaign_panel.offset_top = -float(g.PANEL_H) - 6.0
	g.campaign_panel.offset_bottom = -float(g.PANEL_H) - 6.0
	g.campaign_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	g.campaign_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	g.add_child(g.campaign_panel)
	var campaign_btn := Button.new()
	campaign_btn.toggle_mode = true
	_style_cmd(campaign_btn, "campaign", CMD_TURN_COL)
	campaign_btn.tooltip_text = "Campaign: deploy, new game, strike colors, demand surrender, drydock, wardroom and campaign reset."
	campaign_btn.toggled.connect(func(on: bool) -> void:
		g.campaign_panel.visible = on
		if on:
			_layout_tactical_hud()
	)

	g.wedge_option = OptionButton.new()
	g.wedge_option.add_icon_item(_icon("wedge_level"), "Level", 0)
	g.wedge_option.add_icon_item(_icon("wedge_port"), "Port", 1)
	g.wedge_option.add_icon_item(_icon("wedge_starboard"), "Stbd", 2)
	_style_option(g.wedge_option, CMD_SHIP_COL)
	g.wedge_option.tooltip_text = "Wedge: roll the selected ship so its impeller wedge covers one broadside. Missiles hitting the wedge face a much harder ECM roll, but that broadside cannot fire or launch countermissiles."
	g.wedge_option.item_selected.connect(func(index: int) -> void:
		var side: String = ["", "port", "starboard"][index]
		g._order_wedge(g._active_friendly(), side)
		g.queue_redraw()
	)
	ship_box.add_child(g.wedge_option)

	g.cm_posture_option = OptionButton.new()
	g.cm_posture_option.add_icon_item(_icon("cm_0"), "CM manual", 0)
	g.cm_posture_option.add_icon_item(_icon("cm_1"), "CM light", 1)
	g.cm_posture_option.add_icon_item(_icon("cm_2"), "CM standard", 2)
	g.cm_posture_option.add_icon_item(_icon("cm_3"), "CM heavy", 3)
	g.cm_posture_option.add_icon_item(_icon("cm_3"), "CM custom", 4)
	_style_option(g.cm_posture_option, CMD_SHIP_COL)
	g.cm_posture_option.select(2)
	g.cm_posture_option.tooltip_text = "Countermissile posture for the selected ship or formation. Manual: pause and launch yourself. Light / standard / heavy: preset automatic defense. Custom: edit per-salvo thresholds and CM reserve %."
	g.cm_posture_option.item_selected.connect(g._on_cm_posture_selected)
	ship_box.add_child(g.cm_posture_option)

	g.cm_rules_btn = Button.new()
	g.cm_rules_btn.text = "CM Rules"
	_style_cmd(g.cm_rules_btn, "cm_2", CMD_SHIP_COL)
	g.cm_rules_btn.tooltip_text = "Edit per-ship Auto-CM salvo thresholds, protected CM reserve %, and escort coverage."
	g.cm_rules_btn.pressed.connect(g._open_cm_table_popup)
	ship_box.add_child(g.cm_rules_btn)

	g.alert_option = OptionButton.new()
	for level in g.ALERT_LEVELS:
		# The lamp's colour carries the level; the popup keeps the full names.
		g.alert_option.add_icon_item(CommandIconsType.texture("alert", ALERT_LAMP.get(level, Color.WHITE)), str(g.ALERT_NAMES[level]))
	g.alert_option.get_popup().add_theme_constant_override("icon_max_width", CMD_ICON_PX)
	g.alert_option.add_theme_constant_override("icon_max_width", CMD_ICON_PX)
	g.alert_option.select(1)
	g.alert_option.tooltip_text = "Crew alert level for the selected ship or formation. The bar under the ship is crew stamina.\nAction stations: +1 to crew actions, tires out in 5 minutes (then -1).\nHigh alert: no bonus, tires out in 10 minutes (then -1).\nAt ease: rests fully in 2.5 minutes, but a salvo that appears within %d hexes is a surprise: no ECM, PD or CMs against it." % int(g.SURPRISE_RANGE)
	g.alert_option.item_selected.connect(g._on_alert_selected)
	ship_box.add_child(g.alert_option)

	g.ping_btn = Button.new()
	g.ping_btn.text = "Ping"
	_style_cmd(g.ping_btn, "ping", CMD_SENSORS_COL)
	g.ping_btn.tooltip_text = "Full active ping from the selected ship at the start of the next cycle (press again to cancel).\nThe pulse spreads at light speed (%d hexes/s) out to %d hexes. Each enemy ship it touches shows up once its echo gets back, and stays tracked for %d s.\nEvery enemy ship the pulse reaches learns where your pinging ship is and goes to action stations. One ping per ship every %d s." % [int(LightSpeedType.LIGHT_HEXES_PER_S), int(LightSpeedType.PING_RADIUS_HEXES), int(g.PING_HOLD_S), int(g.PING_COOLDOWN_S)]
	g.ping_btn.pressed.connect(g._on_ping_pressed)
	sensors.add_child(g.ping_btn)

	g.silent_btn = Button.new()
	g.silent_btn.text = "Run silent"
	_style_cmd(g.silent_btn, "silent", CMD_SENSORS_COL)
	g.silent_btn.tooltip_text = "Run silent: the selected ship or formation cuts its emissions. Enemy passive sensors find it only within %d hexes instead of %d.\nThe drive is held to %d%% of top thrust while silent.\nPress again to go loud: it takes %d s, and until then the drive stays low and the crew is at -1.\nFiring a missile salvo, firing beams or pinging ends silent running at once. A silent ship holds its beams until the enemy has found it.\nCountermissiles, point defense, probes, satellites and minefields stay quiet." % [int(SilentRunningType.detect_range(float(g.PASSIVE_SHIP_RANGE), {"silent": "silent"})), int(g.PASSIVE_SHIP_RANGE), int(round(SilentRunningType.DRIVE_FACTOR * 100.0)), int(SilentRunningType.WAKE_S)]
	g.silent_btn.pressed.connect(g._on_silent_pressed)
	sensors.add_child(g.silent_btn)

	g.fire_btn = Button.new()
	g.fire_btn.text = "Manual Fire"
	_style_cmd(g.fire_btn, "manual_fire", CMD_WEAPONS_COL)
	g.fire_btn.tooltip_text = "Manual Fire: fires at the commit from the selected ship, or from every ship in the linked group.\nPress, then right-click an enemy ship to choose the target. Right-click anywhere else and each ship fires at its own target.\nUses the salvo-size box on the left (at max = all ready bearing tubes; dial it down for a smaller salvo). Tubes held for queued time-bar salvos are left alone.\nAmber means a salvo is set for the commit; press again to cancel."
	g.fire_btn.pressed.connect(g._on_fire_pressed)
	weapons.add_child(g.fire_btn)
	# Build 76: Marine boarding craft.
	g.board_btn = Button.new()
	g.board_btn.text = "Board"
	_style_cmd(g.board_btn, "board", CMD_WEAPONS_COL)
	g.board_btn.tooltip_text = "Board: send every boarding craft of the selected ship at an enemy ship at the commit.\nPress, then right-click an enemy ship (one that has struck its colours counts). It must be within %d hexes.\nEach craft carries %d Marines, %d decoy countermissiles and ECM. Ships within %d hexes of a craft shoot at it with their point defence; a ship at ease or one that has struck does not.\nBoarders get a slight bonus against a ship that has struck, is disabled, or was at ease when they launched.\nAboard, Marines and crew fight in rounds every %d s. Holding half the ship takes its bridge; holding all of it takes the ship. The crew fights back, and holdouts can rise even after a capture.\nA captured ship is out of the battle, joins your prizes, and its tactical plot shows you the enemy fleet for %d s.\nAmber means craft are set to launch; press again to cancel." % [int(BoardingType.LAUNCH_RANGE), BoardingType.MARINES_PER_CRAFT, BoardingType.CRAFT_CMS, int(BoardingType.DEFENSE_RANGE), int(BoardingType.ROUND_S), int(BoardingType.INTEL_HOLD_S)]
	g.board_btn.pressed.connect(g.boarding_ops._on_board_pressed)
	weapons.add_child(g.board_btn)
	weapons.add_child(g.options_btn)

	g.probe_btn = Button.new()
	g.probe_btn.text = "Probe"
	_style_cmd(g.probe_btn, "probe", CMD_SENSORS_COL)
	g.probe_btn.tooltip_text = "Launch a recon probe from the selected ship. Press, then right-click the map to aim it; it launches at the next commit.\nThe probe coasts with no drive (the enemy only notices it within %d hexes) and watches %d hexes around it. Its reports reach your ship by laser at light speed, so distant probe data arrives late.\n%d probes per ship; a probe runs for %d minutes." % [int(g.PROBE_DETECT_RANGE), int(g.PROBE_SENSOR_RANGE), int(g.PROBES_PER_SHIP), int(float(g.PROBE_LIFE_S) / 60.0)]
	g.probe_btn.pressed.connect(g.sensor_assets_ops._on_probe_pressed)
	sensors.add_child(g.probe_btn)

	# Pulse is a menu (Build 67): every one of your probes and satellites that can pulse is listed,
	# not only the selected ship's newest.
	var pulse_menu_btn := MenuButton.new()
	g.pulse_btn = pulse_menu_btn
	g.pulse_btn.text = "Pulse"
	_style_cmd(g.pulse_btn, "pulse", CMD_SENSORS_COL)
	g.pulse_btn.tooltip_text = "Choose which of your probes or satellites sends an active pulse at the next commit (choose it again to cancel).\nThe order reaches it at light speed. The pulse works like a ping from its position, and the echoes are relayed back to your ships.\nThe enemy learns where the probe is, not where your ship is. A probe can pulse once; a satellite once a minute.\nAmber means pulses are set for the commit."
	g.pulse_menu = pulse_menu_btn.get_popup()
	g.pulse_menu.add_theme_constant_override("icon_max_width", CMD_ICON_PX)
	g.pulse_menu.about_to_popup.connect(g.sensor_assets_ops._fill_pulse_menu)
	g.pulse_menu.id_pressed.connect(g.sensor_assets_ops._on_pulse_menu_chosen)
	g.pulse_menu.hide_on_checkable_item_selection = false
	sensors.add_child(g.pulse_btn)

	var hack_menu_btn := MenuButton.new()
	g.hack_btn = hack_menu_btn
	g.hack_btn.text = "Hack"
	_style_cmd(g.hack_btn, "satellite", CMD_SENSORS_COL)
	g.hack_btn.tooltip_text = "Hack a spotted enemy satellite within 65 hexes (Takeover flips it to your side; Spoof feeds 45s of false telemetry).\nUses your best in-range ship's EWO grade and BuRes Sensors bonus. Failed attempts trigger a 30s encryption lockout."
	g.hack_menu = hack_menu_btn.get_popup()
	g.hack_menu.add_theme_constant_override("icon_max_width", CMD_ICON_PX)
	g.hack_menu.about_to_popup.connect(g.sensor_assets_ops._fill_hack_menu)
	g.hack_menu.id_pressed.connect(g.sensor_assets_ops._on_hack_menu_chosen)
	g.hack_menu.hide_on_checkable_item_selection = false
	sensors.add_child(g.hack_btn)

	g.sat_btn = Button.new()
	g.sat_btn.text = "Satellite"
	_style_cmd(g.sat_btn, "satellite", CMD_SENSORS_COL)
	g.sat_btn.tooltip_text = "Drop a recon satellite where the selected ship is at the next commit (press again to cancel).\nIt holds station, runs for the whole battle and is only noticed within %d hexes. It watches %d hexes and reports by laser at light speed.\nUse Pulse to make it ping (once a minute); each pulse gives its position away. %d per ship." % [int(g.SAT_DETECT_RANGE), int(g.PROBE_SENSOR_RANGE), int(g.SATS_PER_SHIP)]
	g.sat_btn.pressed.connect(g._on_sat_pressed)
	sensors.add_child(g.sat_btn)

	g.mine_btn = Button.new()
	g.mine_btn.text = "Minefield"
	_style_cmd(g.mine_btn, "mine", CMD_SENSORS_COL)
	g.mine_btn.tooltip_text = "Lay a minefield where the selected ship is at the next commit (press again to cancel).\n%d pods of %d missiles. It identifies enemy ships within %d hexes (the red ring) and fires one pod at the nearest every %d s.\nPartly stealthy: the enemy only finds it within %d hexes, or once it fires. An enemy commander who knows of it may shoot at it before passing through. %d per ship." % [int(g.MINE_PODS), int(g.MINE_POD_MISSILES), int(g.MINE_SENSOR_RANGE), int(g.MINE_VOLLEY_GAP), int(g.MINE_DETECT_RANGE), int(g.MINES_PER_SHIP)]
	g.mine_btn.pressed.connect(g.sensor_assets_ops._on_mine_pressed)
	sensors.add_child(g.mine_btn)
	g.sweep_mine_btn = Button.new()
	g.sweep_mine_btn.text = "Sweep"
	_style_cmd(g.sweep_mine_btn, "mine", CMD_SENSORS_COL)
	g.sweep_mine_btn.tooltip_text = "Fire a mine-sweeping missile volley from the selected ship at the nearest spotted enemy minefield to clear its pods."
	g.sweep_mine_btn.pressed.connect(g.sensor_assets_ops._on_sweep_mines_pressed)
	sensors.add_child(g.sweep_mine_btn)

	g.formation_option = OptionButton.new()
	for entry in g.FORMATION_TYPES:
		g.formation_option.add_icon_item(_icon("formation"), str(entry[1]))
	_style_option(g.formation_option, CMD_FORM_COL)
	g.formation_option.tooltip_text = "Formation for the selected group (Cmd-click or box-select ships first), or the whole fleet if one ship is selected.\nThe flagship guides: the wheel and throttle steer the guide and the others keep station on it.\nTo take one ship out: Option-click it, then give it a move, heading or throttle order.\nScreen at 3 hexes or less lets escorts share point defense."
	g.formation_option.item_selected.connect(g._on_formation_selected)
	form_box.add_child(g.formation_option)
	g.formation_spacing_spin = SpinBox.new()
	g.formation_spacing_spin.min_value = 2.0
	g.formation_spacing_spin.max_value = 40.0
	g.formation_spacing_spin.step = 1.0
	g.formation_spacing_spin.value = float(g.FORMATION_DEFAULT_SPACING)
	g.formation_spacing_spin.suffix = " hx"
	g.formation_spacing_spin.tooltip_text = "Hexes between ships in the formation."
	g.formation_spacing_spin.value_changed.connect(g._on_formation_spacing_changed)
	form_box.add_child(g.formation_spacing_spin)
	g.formation_preset_btn = MenuButton.new()
	g.formation_preset_btn.text = "Presets ▾"
	g.formation_preset_btn.tooltip_text = "1-click tactical formation presets (Wall of Battle, Tight Escort Screen, Assault Wedge, Breakthrough Column) or save your current formation."
	g.formation_preset_btn.about_to_popup.connect(func() -> void: g._refresh_formation_presets_menu(g.formation_preset_btn, false))
	g.formation_preset_btn.get_popup().id_pressed.connect(func(id: int) -> void: g._on_formation_preset_picked(id, false))
	form_box.add_child(g.formation_preset_btn)

	g.broadside_btn = Button.new()
	g.broadside_btn.text = "Broadside"
	_style_cmd(g.broadside_btn, "broadside", CMD_FORM_COL)
	g.broadside_btn.tooltip_text = "Plan the heading that brings the most tubes to bear on the enemy, choosing the turn closest to your current plan. In a linked group, every ship in the group turns."
	g.broadside_btn.pressed.connect(g._on_broadside)
	form_box.add_child(g.broadside_btn)

	g.coast_btn = Button.new()
	g.coast_btn.text = "Hold Vector"
	_style_cmd(g.coast_btn, "broadside", CMD_FORM_COL)
	g.coast_btn.tooltip_text = "Drift & Pivot in Place (Hold Vector): cuts forward thrust so selected ships or your formation coast ballistically along their current velocity vector without changing relative position.\nWhile active, click any heading on the wheel to pivot all ships in place to an arbitrary facing — impeller wedges and sidewalls stay active so you can roll wedges while drifting.\nShortcut: Option/Alt-click any heading on the wheel to engage Hold Vector and pivot in one click. Touching the throttle or clicking Hold Vector again resumes thrust."
	g.coast_btn.pressed.connect(g._on_toggle_coast)
	form_box.add_child(g.coast_btn)

	# Build 373: 1-click Tactical Flow Mode toggle (10s WeGo vs Continuous Pause-and-Order).
	g.flow_mode_btn = Button.new()
	g.flow_mode_btn.text = "MODE: WEGO"
	g.flow_mode_btn.custom_minimum_size = Vector2(96.0, 34.0)
	g.flow_mode_btn.focus_mode = Control.FOCUS_NONE
	_style_cmd(g.flow_mode_btn, "commit", CMD_TURN_COL)
	g.flow_mode_btn.tooltip_text = "Switch between 10s WeGo (classic turn-by-turn cycles) and Continuous Pause-and-Order (auto-continue across cycles; press Space anytime to pause and issue orders)."
	g.flow_mode_btn.pressed.connect(g._toggle_tactical_flow_mode)
	turn_left.add_child(g.flow_mode_btn)

	g.resume_btn = Button.new()
	g.resume_btn.text = "Resume"
	g.resume_btn.custom_minimum_size = Vector2(76.0, 34.0)
	_style_cmd(g.resume_btn, "resume", CMD_TURN_COL)
	g.resume_btn.tooltip_text = "Carry on with the cycle after a pause for an incoming salvo or inspect-pause."
	g.resume_btn.disabled = true
	g.resume_btn.pressed.connect(g._on_resume)
	turn_left.add_child(g.resume_btn)

	# Build 407 (Packet 10): 1-click Drop to Planning Now during WeGo mid-cycle pause.
	g.drop_to_plan_btn = Button.new()
	g.drop_to_plan_btn.text = "Plan Now"
	g.drop_to_plan_btn.custom_minimum_size = Vector2(88.0, 34.0)
	_style_cmd(g.drop_to_plan_btn, "commit", Color(0.35, 0.94, 0.80))
	g.drop_to_plan_btn.tooltip_text = "Drop to Planning Now: end this mid-cycle WeGo pause and immediately open full fleet Planning orders."
	g.drop_to_plan_btn.visible = false
	g.drop_to_plan_btn.pressed.connect(g._on_drop_to_planning_now)
	turn_left.add_child(g.drop_to_plan_btn)

	g.commit_btn = Button.new()
	g.commit_btn.text = "Commit 10 s"
	g.commit_btn.custom_minimum_size = Vector2(118.0, 34.0)
	_style_cmd(g.commit_btn, "commit", CMD_TURN_COL)
	g.commit_btn.tooltip_text = "Run the next 10 s with the orders you have set. Amber buttons are what happens at the commit."
	g.commit_btn.pressed.connect(g._on_commit_or_pause)
	turn_left.add_child(g.commit_btn)

	g.to_contact_btn = Button.new()
	g.to_contact_btn.text = "▶ To Contact"
	g.to_contact_btn.custom_minimum_size = Vector2(114.0, 34.0)
	_style_cmd(g.to_contact_btn, "to_contact", CMD_TURN_COL)
	g.to_contact_btn.tooltip_text = "Smoothly fast-forward cycles at 8x until first enemy contact, incoming ordnance, active enemy ping, or manual Space pause."
	g.to_contact_btn.pressed.connect(g._on_to_contact)
	turn_left.add_child(g.to_contact_btn)
	# Build 132/134/407: Instant 1-click CIC speed toggle buttons (0.25x / 0.5x / 1x / 2x / 4x / 8x) flanking right of TimelineStrip.
	var speed_row := HBoxContainer.new()
	speed_row.add_theme_constant_override("separation", 2)
	g.speed_btns.clear()
	for sp_raw in g.SPEED_CHOICES:
		var sp: float = float(sp_raw)
		var sb_btn := Button.new()
		sb_btn.text = str(g.speed_label(sp))
		sb_btn.focus_mode = Control.FOCUS_NONE
		sb_btn.custom_minimum_size = Vector2(38.0, 28.0)
		sb_btn.add_theme_font_size_override("font_size", 11)
		sb_btn.tooltip_text = "Set execution speed to %s (hotkeys: [ and ])." % str(g.speed_label(sp))
		sb_btn.pressed.connect(func() -> void:
			g._set_sim_speed(sp, "CIC toggle")
		)
		speed_row.add_child(sb_btn)
		g.speed_btns[sp] = sb_btn
	turn_right.add_child(speed_row)
	g._sync_speed_buttons()
	g.auto_slow_check = CheckBox.new()
	g.auto_slow_check.text = "Auto 1x"
	g.auto_slow_check.button_pressed = bool(g.auto_slow_enabled)
	g.auto_slow_check.tooltip_text = "Drop back to 1x automatically when a new enemy ship is spotted or an incoming salvo is detected within 40 hexes."
	g.auto_slow_check.toggled.connect(func(on: bool) -> void:
		g.auto_slow_enabled = on
		GameSettingsType.set_auto_pause_enabled("auto_slow_1x", on, true)
	)
	_style_check(g.auto_slow_check, "commit", CMD_TURN_COL)
	turn_right.add_child(g.auto_slow_check)
	turn_right.add_child(campaign_btn)

	g.new_game_btn = Button.new()
	g.new_game_btn.text = "New game..."
	g.new_game_btn.tooltip_text = "Ends this battle and starts a new one. Press again within 3 seconds to confirm."
	g.new_game_btn.pressed.connect(g._on_new_game_pressed)
	var deploy_btn := Button.new()
	deploy_btn.text = "Deploy..."
	deploy_btn.tooltip_text = "Choose the ships for each side and the starting distance, then start a new battle."
	deploy_btn.pressed.connect(g.deployment_ops._on_deploy_pressed)
	g.campaign_row.add_child(deploy_btn)
	g.campaign_row.add_child(g.new_game_btn)

	g.strike_btn = Button.new()
	g.strike_btn.text = "Strike colors..."
	g.strike_btn.tooltip_text = "Surrender the selected ship. It leaves the battle, and the enemy scores fewer points than for destroying it (D2.224). Press again within 3 seconds to confirm."
	g.strike_btn.pressed.connect(g.strike_ops._on_strike_pressed)
	g.campaign_row.add_child(g.strike_btn)

	g.demand_btn = Button.new()
	g.demand_btn.text = "Demand surrender"
	g.demand_btn.tooltip_text = "Hail the enemy at the next commit and demand that their whole fleet strike.\nThe message goes from your flagship to the enemy's senior officer at light speed, and the answer comes back the same way.\nThey weigh the state of both fleets, and their commander's personality shifts the odds. Nobody surrenders at even odds.\nNeeds at least one enemy ship on your sensors. One demand every %d s; each refusal makes the next one harder." % int(g.DEMAND_COOLDOWN_S)
	g.demand_btn.pressed.connect(g.strike_ops._on_demand_pressed)
	g.campaign_row.add_child(g.demand_btn)

	g.withdraw_btn = Button.new()
	g.withdraw_btn.text = "Withdraw fleet"
	g.withdraw_btn.tooltip_text = "Your flagship orders every ship to withdraw. The order reaches each ship at light speed; it then makes at full burn for the closest map edge that is not toward the enemy (ships of a formation go together). A ship that touches the white edge leaves the battle: safe, and worth a quarter of its points to the enemy (half if it left disabled).\nPress again (it reads Cancel withdrawal) to call it off; ships then coast until you give new orders. Giving a ship new helm orders also ends its withdrawal."
	g.withdraw_btn.pressed.connect(g.withdraw_ops._on_withdraw_pressed)
	g.campaign_row.add_child(g.withdraw_btn)

	g.drydock_btn = Button.new()
	g.drydock_btn.text = "Drydock"
	g.drydock_btn.tooltip_text = "Repair systems destroyed in earlier battles, then restart this battle. Only before the first cycle. (Build 83: repairs are free between battles, so there is normally nothing to do here.)"
	g.drydock_btn.pressed.connect(g.wardroom_campaign_ops._on_drydock_pressed)
	g.campaign_row.add_child(g.drydock_btn)
	g.wardroom_btn = Button.new()
	g.wardroom_btn.text = "Wardroom"
	g.wardroom_btn.tooltip_text = "Officer roster: transfer officers to BuPers or spend requisition points on better ones. Changes allowed before the first cycle or after the battle."
	g.wardroom_btn.pressed.connect(g.wardroom_campaign_ops._on_wardroom_pressed)
	g.campaign_row.add_child(g.wardroom_btn)
	g.reset_campaign_btn = Button.new()
	g.reset_campaign_btn.text = "Reset campaign..."
	g.reset_campaign_btn.tooltip_text = "Erase the saved campaign: officers, XP, drydock list and requisition points. Press again within 3 seconds to confirm."
	g.reset_campaign_btn.pressed.connect(g.wardroom_campaign_ops._on_reset_campaign_pressed)
	g.campaign_row.add_child(g.reset_campaign_btn)
	var tac_menu_btn := Button.new()
	tac_menu_btn.text = "Menu"
	tac_menu_btn.icon = StrategicIconsType.get_icon("menu", Color(0.84, 0.90, 0.96))
	tac_menu_btn.tooltip_text = "Game Menu (ESC) — Save, Load, Settings, Quick Skirmish, Main Menu, Exit."
	tac_menu_btn.pressed.connect(func() -> void: g.strategic_bridge_ops._open_pause_menu("tactical"))
	g.campaign_row.add_child(tac_menu_btn)

	g.strategic_return_btn = Button.new()
	g.strategic_return_btn.text = "Return to Strategic Map ->"
	g.strategic_return_btn.anchor_left = 0.5
	g.strategic_return_btn.anchor_right = 0.5
	g.strategic_return_btn.anchor_top = 0.0
	g.strategic_return_btn.anchor_bottom = 0.0
	g.strategic_return_btn.offset_left = 276.0
	g.strategic_return_btn.offset_right = 466.0
	g.strategic_return_btn.offset_top = 14.0
	g.strategic_return_btn.offset_bottom = 48.0
	g.strategic_return_btn.clip_text = true
	g.strategic_return_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	g.strategic_return_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.68))
	g.strategic_return_btn.visible = false
	g.strategic_return_btn.pressed.connect(g.strategic_bridge_ops._finish_strategic_battle)
	g.add_child(g.strategic_return_btn)

	# Build 109: Centered After-Action Battle Report popup when a Strategic Campaign battle ends
	g.strategic_result_panel = PanelContainer.new()
	g.strategic_result_panel.anchor_left = 0.5
	g.strategic_result_panel.anchor_right = 0.5
	g.strategic_result_panel.anchor_top = 0.5
	g.strategic_result_panel.anchor_bottom = 0.5
	g.strategic_result_panel.offset_left = -350.0
	g.strategic_result_panel.offset_right = 350.0
	g.strategic_result_panel.offset_top = -255.0
	g.strategic_result_panel.offset_bottom = 255.0
	var r_sb := StyleBoxFlat.new()
	r_sb.bg_color = Color(0.03, 0.05, 0.10, 0.97)
	r_sb.border_color = Color(0.42, 0.90, 1.0, 0.92)
	r_sb.set_border_width_all(2)
	r_sb.set_corner_radius_all(6)
	r_sb.content_margin_left = 16.0
	r_sb.content_margin_right = 16.0
	r_sb.content_margin_top = 14.0
	r_sb.content_margin_bottom = 14.0
	g.strategic_result_panel.add_theme_stylebox_override("panel", r_sb)
	g.strategic_result_panel.visible = false
	g.add_child(g.strategic_result_panel)
	var sr_v := VBoxContainer.new()
	sr_v.add_theme_constant_override("separation", 8)
	g.strategic_result_panel.add_child(sr_v)
	g.strategic_result_title = Label.new()
	g.strategic_result_title.text = "STRATEGIC BATTLE COMPLETE"
	g.strategic_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g.strategic_result_title.add_theme_font_size_override("font_size", 18)
	sr_v.add_child(g.strategic_result_title)
	g.strategic_result_portraits = HBoxContainer.new()
	g.strategic_result_portraits.alignment = BoxContainer.ALIGNMENT_CENTER
	g.strategic_result_portraits.add_theme_constant_override("separation", 10)
	g.strategic_result_portraits.visible = false
	sr_v.add_child(g.strategic_result_portraits)
	g.strategic_result_body = RichTextLabel.new()
	g.strategic_result_body.bbcode_enabled = true
	g.strategic_result_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g.strategic_result_body.add_theme_font_size_override("normal_font_size", 12)
	sr_v.add_child(g.strategic_result_body)
	var sr_btns := HBoxContainer.new()
	sr_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	sr_btns.add_theme_constant_override("separation", 14)
	sr_v.add_child(sr_btns)
	var sr_apply := Button.new()
	sr_apply.text = "Apply Results & Return to Strategic Map"
	sr_apply.custom_minimum_size = Vector2(275.0, 40.0)
	sr_apply.add_theme_color_override("font_color", Color(0.45, 1.0, 0.68))
	sr_apply.pressed.connect(g.strategic_bridge_ops._finish_strategic_battle)
	sr_btns.add_child(sr_apply)
	g.strategic_result_apply_btn = sr_apply
	var sr_review := Button.new()
	sr_review.text = "Stay & Review Replay"
	sr_review.custom_minimum_size = Vector2(165.0, 40.0)
	sr_review.pressed.connect(func() -> void:
		g.strategic_result_panel.visible = false
		if g.strategic_return_btn != null and not g.active_strategic_encounter.is_empty():
			g.strategic_return_btn.visible = true
			g.move_child(g.strategic_return_btn, g.get_child_count() - 1)
			_layout_tactical_hud()
	)
	sr_btns.add_child(sr_review)
	g.strategic_result_review_btn = sr_review

	var row3 := HFlowContainer.new()
	row3.alignment = FlowContainer.ALIGNMENT_CENTER
	row3.add_theme_constant_override("h_separation", 10)
	row3.add_theme_constant_override("v_separation", 4)
	row3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var grp_lbl := Label.new()
	grp_lbl.text = "GRP"
	grp_lbl.add_theme_font_size_override("font_size", 10)
	grp_lbl.add_theme_color_override("font_color", Color(CMD_GROUPS_COL, 0.85))
	groups_box.add_child(grp_lbl)
	var groups_row := groups_box
	for n in range(1, 10):
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 0)
		var chip := Button.new()
		chip.text = str(n)
		chip.focus_mode = Control.FOCUS_NONE
		chip.custom_minimum_size = Vector2(24, 0)
		chip.add_theme_font_size_override("font_size", 11)
		chip.tooltip_text = "Tactical Fleet / Control Group %d. Cmd/Ctrl+%d assigns selection, %d recalls fleet (double-tap focuses), Alt+%d or right-click disbands." % [n, n, n, n]
		chip.pressed.connect(g._recall_group.bind(n))
		chip.gui_input.connect(g._on_chip_input.bind(n))
		pair.add_child(chip)
		g.group_chips.append(chip)
		var lead_btn := Button.new()
		lead_btn.text = "L"
		lead_btn.focus_mode = Control.FOCUS_NONE
		lead_btn.custom_minimum_size = Vector2(18, 0)
		lead_btn.add_theme_font_size_override("font_size", 10)
		lead_btn.tooltip_text = "Make the selected ship the lead of control group %d. Recalling the group selects its lead." % n
		lead_btn.pressed.connect(g._set_group_lead.bind(n))
		pair.add_child(lead_btn)
		groups_row.add_child(pair)
	panel.add_child(line2)
	var row3_panel := _section_panel(row3, Color(0.05, 0.08, 0.12, 0.92))
	row3_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.helm_bar_panel = row3_panel
	panel.add_child(row3_panel)
	# Build 77: wedge, CM posture, alert, formation, spacing, broadside and silent running moved to
	# the ship menu (right-click one of your ships). The controls stay, hidden, holding the choices.
	ship_box.get_parent().visible = false
	form_box.get_parent().visible = false
	g.silent_btn.visible = false
	g.ship_menu_ops._build_ship_menu()

	var thrust_grp := HBoxContainer.new()
	thrust_grp.add_theme_constant_override("separation", 5)
	thrust_grp.add_child(t_label)
	thrust_grp.add_child(g.thrust_slider)
	g.throttle_label = Label.new()
	thrust_grp.add_child(g.throttle_label)
	row3.add_child(thrust_grp)

	g.time_slider = HSlider.new()
	g.time_slider.min_value = 0.0
	g.time_slider.max_value = float(g.CYCLE_SECONDS)
	g.time_slider.step = 0.5
	g.time_slider.value = 5.0
	g.time_slider.custom_minimum_size = Vector2(260, 0)
	_style_slider(g.time_slider)
	g.time_slider.value_changed.connect(g._on_time_changed)
	g.time_slider.visible = false   # planned time is set on the timeline strip; the slider only holds the value
	row3.add_child(g.time_slider)
	g.early_btn = Button.new()
	g.early_btn.text = "Early"
	g.early_btn.pressed.connect(func() -> void: g.time_slider.value = 0.0)
	row3.add_child(g.early_btn)
	g.middle_btn = Button.new()
	g.middle_btn.text = "Middle"
	g.middle_btn.pressed.connect(func() -> void: g.time_slider.value = 5.0)
	row3.add_child(g.middle_btn)
	g.late_btn = Button.new()
	g.late_btn.text = "Late"
	g.late_btn.pressed.connect(func() -> void: g.time_slider.value = 10.0)
	row3.add_child(g.late_btn)
	# The time bar at the top sets the time now; these stay as hidden holders.
	for timing_btn in [g.early_btn, g.middle_btn, g.late_btn]:
		timing_btn.visible = false

	g.time_label = Label.new()
	row3.add_child(g.time_label)

	var maneuver_grp := HBoxContainer.new()
	maneuver_grp.add_theme_constant_override("separation", 5)
	g.maneuver_option = OptionButton.new()
	for entry in g.MANEUVERS:
		g.maneuver_option.add_item(str(entry[1]))
	g.maneuver_option.tooltip_text = "A maneuver to queue on the time bar, at the time the slider shows. It applies to the selected ship, or to every ship in its formation."
	maneuver_grp.add_child(g.maneuver_option)
	g.maneuver_btn = Button.new()
	g.maneuver_btn.text = "+ Maneuver"
	g.maneuver_btn.tooltip_text = "Add the chosen maneuver to the time bar at the slider time. Example: T+0 Broadside, T+4 salvo, T+6 Turn back, T+6 Resume thrust."
	g.maneuver_btn.pressed.connect(g._on_queue_maneuver)
	maneuver_grp.add_child(g.maneuver_btn)
	g.carryover_check = CheckBox.new()
	g.carryover_check.text = "+10s Next"
	g.carryover_check.tooltip_text = "Carryover: schedule this maneuver for the next cycle (T+10..T+20 s); it automatically shifts into next turn's timeline."
	maneuver_grp.add_child(g.carryover_check)
	row3.add_child(maneuver_grp)

	var order_grp := HBoxContainer.new()
	order_grp.add_theme_constant_override("separation", 5)
	var clear_btn := Button.new()
	clear_btn.text = "Clear"
	clear_btn.tooltip_text = "Remove every queued order for this cycle."
	clear_btn.pressed.connect(g._on_clear_queue)
	order_grp.add_child(clear_btn)

	g.order_list = OptionButton.new()
	g.order_list.custom_minimum_size = Vector2(160, 0)
	g.order_list.tooltip_text = "Queued orders, in time order. Pick one and press Remove to take it off the time bar."
	order_grp.add_child(g.order_list)
	g.remove_order_btn = Button.new()
	g.remove_order_btn.text = "Remove"
	g.remove_order_btn.tooltip_text = "Remove the order picked in the list. Its tubes or countermissiles are freed for other orders."
	g.remove_order_btn.pressed.connect(g._on_remove_order)
	order_grp.add_child(g.remove_order_btn)
	row3.add_child(order_grp)

	g.fleet_roster = FleetRosterType.new()
	g.fleet_roster.custom_minimum_size = Vector2(ROSTER_W, 26.0 + 44.0 * 3.0 + 6.0 + 26.0)
	g.fleet_roster.picked_with_mods.connect(g._on_roster_picked_ex)
	g.add_child(g.fleet_roster)
	g.place_panel = PanelContainer.new()
	g.place_panel.anchor_left = 0.5
	g.place_panel.anchor_right = 0.5
	g.place_panel.offset_left = -300.0
	g.place_panel.offset_right = 300.0
	g.place_panel.offset_top = 90.0
	g.place_panel.offset_bottom = 140.0
	g.place_panel.visible = false
	var place_row := HBoxContainer.new()
	g.place_panel.add_child(place_row)
	g.place_formation_option = OptionButton.new()
	for i in range(1, g.FORMATION_TYPES.size()):
		g.place_formation_option.add_item(str(g.FORMATION_TYPES[i][1]), i)
	g.place_formation_option.tooltip_text = "Choose a formation to apply to the selected ships, active group, or whole fleet."
	g.place_formation_option.item_selected.connect(func(_idx: int) -> void: g._on_place_form_pressed())
	place_row.add_child(g.place_formation_option)
	g.place_spacing_spin = SpinBox.new()
	g.place_spacing_spin.min_value = 4.0
	g.place_spacing_spin.max_value = 60.0
	g.place_spacing_spin.step = 1.0
	g.place_spacing_spin.value = float(g.FORMATION_DEFAULT_SPACING)
	g.place_spacing_spin.suffix = " hx"
	g.place_spacing_spin.tooltip_text = "Spacing in hexes; updates the selected ships, active group, or whole fleet immediately."
	g.place_spacing_spin.value_changed.connect(func(_val: float) -> void: g._on_place_form_pressed())
	place_row.add_child(g.place_spacing_spin)
	g.place_preset_btn = MenuButton.new()
	g.place_preset_btn.text = "Presets ▾"
	g.place_preset_btn.tooltip_text = "Apply a 1-click formation preset during pre-battle placement."
	g.place_preset_btn.about_to_popup.connect(func() -> void: g._refresh_formation_presets_menu(g.place_preset_btn, true))
	g.place_preset_btn.get_popup().id_pressed.connect(func(id: int) -> void: g._on_formation_preset_picked(id, true))
	place_row.add_child(g.place_preset_btn)
	var form_btn := Button.new()
	form_btn.text = "Form up"
	form_btn.tooltip_text = "Apply the chosen formation and spacing to the selected ships, active group, or whole fleet."
	form_btn.pressed.connect(g._on_place_form_pressed)
	place_row.add_child(form_btn)
	var start_btn := Button.new()
	start_btn.text = "Start battle"
	start_btn.pressed.connect(g._on_start_battle_pressed)
	place_row.add_child(start_btn)
	g.add_child(g.place_panel)
	# Build 133: TimelineStrip is docked bottom-center below the Command Rail inside cmd_panel.
	g.timeline_strip = TimelineStripType.new()
	g.timeline_strip.custom_minimum_size = Vector2(540.0, 62.0)
	g.timeline_strip.scrubbed.connect(g._on_timeline_scrubbed)
	g.ship_card = ShipCardType.new()
	g.ship_card.custom_minimum_size = Vector2(340.0, 560.0)
	g.ship_card.visible = false
	g.add_child(g.ship_card)
	g.salvo_card = SalvoCardType.new()
	g.salvo_card.custom_minimum_size = Vector2(340.0, 420.0)
	g.salvo_card.visible = false
	g.add_child(g.salvo_card)
	_build_panel_frames()

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	row2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.cm_section_panel = _section_panel(row2, Color(0.12, 0.09, 0.05, 0.92))
	g.cm_section_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(g.cm_section_panel)
	var cm_header := Label.new()
	cm_header.text = "INCOMING"
	cm_header.add_theme_color_override("font_color", Color(1.0, 0.75, 0.35))
	row2.add_child(cm_header)
	g.selected_label = Label.new()
	g.selected_label.text = "Select an incoming salvo."
	g.selected_label.custom_minimum_size = Vector2(120, 0)
	g.selected_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.selected_label.clip_text = true
	g.selected_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row2.add_child(g.selected_label)
	var next_btn := Button.new()
	next_btn.text = "Next"
	next_btn.tooltip_text = "Select the next incoming enemy salvo."
	next_btn.pressed.connect(g._select_next)
	row2.add_child(next_btn)
	var cm_launch_grp := HBoxContainer.new()
	cm_launch_grp.add_theme_constant_override("separation", 5)
	var cm_label := Label.new()
	cm_label.text = "CM"
	cm_launch_grp.add_child(cm_label)
	g.cm_spin = SpinBox.new()
	g.cm_spin.min_value = 10
	g.cm_spin.max_value = 100
	g.cm_spin.step = 10
	g.cm_spin.value = 50
	g.cm_spin.suffix = "%"
	g.cm_spin.tooltip_text = "Percentage of the selected ship's surviving CM array committed to this incoming salvo."
	cm_launch_grp.add_child(g.cm_spin)
	g.cm_btn = Button.new()
	g.cm_btn.text = "Queue CM"
	g.cm_btn.pressed.connect(g._on_launch_cm)
	cm_launch_grp.add_child(g.cm_btn)
	row2.add_child(cm_launch_grp)

	# Build 134: Compact Groups + Replay trigger live cleanly on Tier 2 (row3); full Replay transport only opens in replay_mode.
	row3.add_child(groups_box)
	var replay_compact := HBoxContainer.new()
	replay_compact.add_theme_constant_override("separation", 4)
	g.replay_review_btn = Button.new()
	g.replay_review_btn.text = "Replay"
	g.replay_review_btn.focus_mode = Control.FOCUS_NONE
	g.replay_review_btn.tooltip_text = "Watch a finished cycle again. Pick which one in the list."
	g.replay_review_btn.disabled = true
	g.replay_review_btn.pressed.connect(g._enter_replay)
	replay_compact.add_child(g.replay_review_btn)
	g.replay_cycle_option = OptionButton.new()
	g.replay_cycle_option.focus_mode = Control.FOCUS_NONE
	g.replay_cycle_option.tooltip_text = "Select any completed cycle from this battle"
	g.replay_cycle_option.add_item("No cycles")
	g.replay_cycle_option.disabled = true
	replay_compact.add_child(g.replay_cycle_option)
	row3.add_child(replay_compact)

	var replay_row := HFlowContainer.new()
	replay_row.alignment = FlowContainer.ALIGNMENT_CENTER
	replay_row.add_theme_constant_override("h_separation", 6)
	replay_row.add_theme_constant_override("v_separation", 4)
	replay_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.replay_section_panel = _section_panel(replay_row, Color(0.05, 0.07, 0.06, 0.92))
	g.replay_section_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.replay_section_panel.visible = false
	panel.add_child(g.replay_section_panel)
	var replay_transport := HBoxContainer.new()
	replay_transport.add_theme_constant_override("separation", 4)
	g.replay_start_btn = Button.new()
	g.replay_start_btn.text = "|<"
	g.replay_start_btn.pressed.connect(func() -> void: g._set_replay_time(0.0))
	replay_transport.add_child(g.replay_start_btn)
	g.replay_prev_btn = Button.new()
	g.replay_prev_btn.text = "< Event"
	g.replay_prev_btn.pressed.connect(g._replay_previous_event)
	replay_transport.add_child(g.replay_prev_btn)
	g.replay_play_btn = Button.new()
	g.replay_play_btn.text = "Play"
	g.replay_play_btn.pressed.connect(g._toggle_replay_play)
	replay_transport.add_child(g.replay_play_btn)
	g.replay_next_btn = Button.new()
	g.replay_next_btn.text = "Event >"
	g.replay_next_btn.pressed.connect(g._replay_next_event)
	replay_transport.add_child(g.replay_next_btn)
	g.replay_end_btn = Button.new()
	g.replay_end_btn.text = ">|"
	g.replay_end_btn.pressed.connect(func() -> void: g._set_replay_time(float(g.CYCLE_SECONDS)))
	replay_transport.add_child(g.replay_end_btn)
	replay_row.add_child(replay_transport)
	g.replay_slider = HSlider.new()
	g.replay_slider.min_value = 0.0
	g.replay_slider.max_value = float(g.CYCLE_SECONDS)
	g.replay_slider.step = 0.05
	g.replay_slider.custom_minimum_size = Vector2(200, 0)
	_style_slider(g.replay_slider, Color(1.0, 0.72, 0.2, 0.55))
	g.replay_slider.value_changed.connect(g._on_replay_slider_changed)
	replay_row.add_child(g.replay_slider)
	g.replay_label = Label.new()
	g.replay_label.text = "Replay unavailable"
	replay_row.add_child(g.replay_label)
	g.replay_speed_option = OptionButton.new()
	for speed_text in ["0.25x", "0.5x", "1x", "2x", "4x"]:
		g.replay_speed_option.add_item(speed_text)
	g.replay_speed_option.select(2)
	g.replay_speed_option.item_selected.connect(g._on_replay_speed_selected)
	replay_row.add_child(g.replay_speed_option)
	g.replay_reset_camera_btn = Button.new()
	g.replay_reset_camera_btn.text = "Reset camera"
	g.replay_reset_camera_btn.disabled = true
	g.replay_reset_camera_btn.pressed.connect(g._reset_replay_camera)
	replay_row.add_child(g.replay_reset_camera_btn)
	g.replay_exit_btn = Button.new()
	g.replay_exit_btn.text = "Exit replay"
	g.replay_exit_btn.disabled = true
	g.replay_exit_btn.pressed.connect(g._exit_replay)
	replay_row.add_child(g.replay_exit_btn)
	# Amber replay controls. This must run after the buttons above exist.
	for amber_button in [g.replay_review_btn, g.replay_start_btn, g.replay_prev_btn, g.replay_play_btn, g.replay_next_btn, g.replay_end_btn, g.replay_reset_camera_btn, g.replay_exit_btn]:
		amber_button.add_theme_color_override("font_color", Color(1.0, 0.8, 0.45))
	g.replay_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.45))
	g.replay_event_detail = RichTextLabel.new()
	g.replay_event_detail.bbcode_enabled = true
	g.replay_event_detail.fit_content = false
	g.replay_event_detail.custom_minimum_size = Vector2(0, 62)
	g.replay_event_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(g.replay_event_detail)
	# Build 134: Unified Bottom-Center WEGO Execution Deck — Commit/Resume | TimelineStrip | Speed/Auto/Campaign.
	var wego_row := HBoxContainer.new()
	wego_row.alignment = BoxContainer.ALIGNMENT_CENTER
	wego_row.add_theme_constant_override("separation", 12)
	wego_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wego_row.add_child(turn_left)
	wego_row.add_child(g.timeline_strip)
	wego_row.add_child(turn_right)
	g.timeline_holder = _section_panel(wego_row, Color(0.04, 0.07, 0.11, 0.94))
	g.timeline_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(g.timeline_holder)
	_wire_command_drawers_and_slim_bar(panel, row, row3_panel, thrust_grp, maneuver_grp, order_grp, groups_box, replay_compact)

	g.log_box = RichTextLabel.new()
	g.log_box.bbcode_enabled = true
	g.log_box.selection_enabled = true
	g.log_box.focus_mode = Control.FOCUS_ALL
	g.log_box.mouse_filter = Control.MOUSE_FILTER_STOP
	g.log_box.scroll_following = true
	# A dark backing so the log reads over the map, and a visible scroll bar for going back through it.
	var log_style := StyleBoxFlat.new()
	log_style.bg_color = Color(0.03, 0.05, 0.08, 0.93)
	log_style.border_color = Color(0.2, 0.34, 0.45, 0.8)
	log_style.set_border_width_all(1)
	log_style.set_corner_radius_all(4)
	log_style.content_margin_left = 10
	log_style.content_margin_right = 6
	log_style.content_margin_top = 8
	log_style.content_margin_bottom = 8
	g.log_box.add_theme_stylebox_override("normal", log_style)
	g.log_box.add_theme_stylebox_override("focus", log_style)
	g.log_box.add_theme_constant_override("line_separation", 3)
	g.log_box.gui_input.connect(g._on_log_input)
	# Log opens upward from the Messages button, on the right, clear of the fleet roster and the ship card.
	g.log_box.anchor_left = 1.0
	g.log_box.anchor_right = 1.0
	g.log_box.anchor_top = 1.0
	g.log_box.anchor_bottom = 1.0
	g.log_box.offset_left = -630.0
	g.log_box.offset_top = -372.0
	g.log_box.offset_right = -10.0
	g.log_box.offset_bottom = -52.0
	g.log_box.visible = false
	g.add_child(g.log_box)

	g.msg_btn = Button.new()
	g.msg_btn.text = "Messages"
	g.msg_btn.toggle_mode = true
	g.msg_btn.anchor_left = 1.0
	g.msg_btn.anchor_right = 1.0
	g.msg_btn.anchor_top = 1.0
	g.msg_btn.anchor_bottom = 1.0
	g.msg_btn.offset_left = -130.0
	g.msg_btn.offset_top = -42.0
	g.msg_btn.offset_right = -10.0
	g.msg_btn.offset_bottom = -10.0
	g.msg_btn.toggled.connect(g._on_messages_toggled)
	g.last_log_label = Label.new()
	g.last_log_label.anchor_left = 1.0
	g.last_log_label.anchor_right = 1.0
	g.last_log_label.anchor_top = 1.0
	g.last_log_label.anchor_bottom = 1.0
	g.last_log_label.offset_left = -760.0
	g.last_log_label.offset_right = -140.0
	g.last_log_label.offset_top = -42.0
	g.last_log_label.offset_bottom = -10.0
	g.last_log_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	g.last_log_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	g.last_log_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	g.last_log_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.last_log_label.add_theme_color_override("font_color", Color(0.62, 0.72, 0.8))
	g.add_child(g.last_log_label)
	g.add_child(g.msg_btn)

	g.copy_btn = Button.new()
	g.copy_btn.text = "Copy all"
	g.copy_btn.anchor_left = 1.0
	g.copy_btn.anchor_right = 1.0
	g.copy_btn.anchor_top = 1.0
	g.copy_btn.anchor_bottom = 1.0
	g.copy_btn.offset_left = -250.0
	g.copy_btn.offset_top = -42.0
	g.copy_btn.offset_right = -138.0
	g.copy_btn.offset_bottom = -10.0
	g.copy_btn.pressed.connect(g._on_copy_messages)
	g.copy_btn.visible = false
	g.add_child(g.copy_btn)
	_layout_tactical_hud()
	_layout_tactical_hud.call_deferred()


# ---------- movable HUD panels (Build 79, owner request; ui/floating_panel.gd) ----------
# The fleet roster, the selected ship/salvo card and the weapons options drawer each sit in a frame
# with a title bar: drag to move, corner grip to resize, "-" to minimise, Lock to fix it in place,
# double-click the title to reset it. Layouts are remembered between sessions.

func _build_panel_frames() -> void:
	var view: Vector2 = g.get_viewport_rect().size
	var free_h: float = maxf(200.0, view.y - float(g.PANEL_H) - 78.0)
	g.roster_frame = FloatingPanelType.new()
	g.add_child(g.roster_frame)
	g.roster_frame.setup("roster", "FLEET", Color(0.62, 0.86, 0.8), g.fleet_roster, Vector2(30.0, 38.0), ROSTER_W)
	g.roster_frame.max_auto_h = free_h * 0.6
	g.roster_frame.resized.connect(func() -> void:
		if g != null:
			g.queue_redraw()
	)
	# Build 132: Collapsible left-edge Fleet Roster drawer toggle.
	g.roster_toggle_btn = Button.new()
	g.roster_toggle_btn.text = "◀"
	g.roster_toggle_btn.focus_mode = Control.FOCUS_NONE
	g.roster_toggle_btn.position = Vector2(2.0, 38.0)
	g.roster_toggle_btn.custom_minimum_size = Vector2(24.0, 46.0)
	g.roster_toggle_btn.add_theme_font_size_override("font_size", 12)
	g.roster_toggle_btn.tooltip_text = "Collapse or expand the left Fleet Roster drawer."
	g.roster_toggle_btn.pressed.connect(g._toggle_roster_drawer)
	g.add_child(g.roster_toggle_btn)
	g._sync_roster_toggle_btn()
	var cards := VBoxContainer.new()
	cards.add_theme_constant_override("separation", 0)
	g.add_child(cards)
	g.remove_child(g.ship_card)
	g.remove_child(g.salvo_card)
	cards.add_child(g.ship_card)
	cards.add_child(g.salvo_card)
	_orders_section = _build_orders_grid()
	cards.add_child(_orders_section)
	g.card_frame = FloatingPanelType.new()
	g.add_child(g.card_frame)
	g.card_frame.setup("cards", "SELECTED", Color(1.0, 0.78, 0.4), cards, Vector2(maxf(10.0, view.x - 354.0), 38.0), 344.0, [g.ship_card, g.salvo_card, _orders_section])
	g.card_frame.max_auto_h = free_h
	g.tactical_radar = TacticalRadarType.new()
	g.tactical_radar.pan_requested.connect(g._pan_camera_to_world)
	g.add_child(g.tactical_radar)
	_build_orders_drawer()
	_build_intel_briefing_panel()
	var opt_max_w: float = minf(700.0, maxf(320.0, view.x - 24.0))
	g.options_frame = FloatingPanelType.new()
	g.add_child(g.options_frame)
	g.options_frame.setup("weapons_options", "DISPLAY & AUDIO", Color(0.55, 0.88, 1.0), g.advanced_panel, Vector2(10.0, maxf(38.0, view.y - float(g.PANEL_H) - 220.0)), opt_max_w, [g.advanced_panel])
	g.options_frame.max_auto_h = minf(free_h, 420.0)
	if g.options_frame.size.x > opt_max_w + 40.0 or not g.options_frame.user_sized:
		g.options_frame.size.x = opt_max_w
		g.options_frame.user_sized = false
	g.options_frame.visible = false
	# Build 124 / Build 133 / Build 324: Compact 2-line bottom-left Bridge Comms ticker (click ▲ Log to expand).
	g.comms_panel = CommsLogPanelType.new()
	g.comms_panel.ship_clicked.connect(g._focus_on_ship_id)
	g.comms_frame = FloatingPanelType.new()
	g.add_child(g.comms_frame)
	var comms_w: float = clampf(view.x * 0.24, 300.0, 380.0)
	var comms_h: float = 88.0
	var comms_y: float = maxf(60.0, view.y - float(g.PANEL_H) - comms_h - 10.0)
	g.comms_frame.setup("comms", "BRIDGE COMMS", Color(0.42, 0.88, 1.0), g.comms_panel, Vector2(12.0, comms_y), comms_w, [], comms_h)
	g.comms_frame.max_auto_h = minf(free_h * 0.55, 320.0)
	if bool(g.comms_panel.compact_mode):
		g.comms_frame.size = Vector2(comms_w, 88.0)
	g.comms_panel.compact_toggled.connect(func(is_compact: bool) -> void:
		if g.comms_frame == null:
			return
		var target_h: float = 88.0 if is_compact else 260.0
		var bottom_y: float = g.comms_frame.position.y + g.comms_frame.size.y
		g.comms_frame.size.y = target_h
		g.comms_frame.position.y = maxf(38.0, bottom_y - target_h)
		_layout_tactical_hud()
	)


# Build 119: keep top bar, bottom command dock, footer, and floating frames strictly inside the viewport
# with zero horizontal overflow across 100%-145% UI text scale.
func _layout_tactical_hud() -> void:
	var view: Vector2 = g.size
	if view.x <= 0.0 or view.y <= 0.0:
		view = g.get_viewport_rect().size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var is_compact_hud: bool = GameSettingsType.is_compact_hud()
	var hide_tac: bool = (g.main_menu_ui != null and bool(g.main_menu_ui.visible)) or (g.strategic_ui != null and bool(g.strategic_ui.visible))
	var footer_h: float = 26.0 if is_compact_hud else 32.0
	var msg_w: float = 120.0
	var copy_w: float = 104.0
	if g.msg_btn != null:
		var m_min: Vector2 = g.msg_btn.get_combined_minimum_size()
		msg_w = clampf(maxf(120.0, m_min.x + 14.0), 120.0, minf(220.0, view.x * 0.25))
		footer_h = clampf(maxf(26.0 if is_compact_hud else 32.0, m_min.y + 2.0), 26.0, 44.0 if is_compact_hud else 48.0)
		g.msg_btn.anchor_left = 1.0
		g.msg_btn.anchor_right = 1.0
		g.msg_btn.anchor_top = 1.0
		g.msg_btn.anchor_bottom = 1.0
		g.msg_btn.offset_right = -10.0
		g.msg_btn.offset_left = -10.0 - msg_w
		g.msg_btn.offset_bottom = -6.0 if is_compact_hud else -8.0
		g.msg_btn.offset_top = (-6.0 if is_compact_hud else -8.0) - footer_h
	if g.copy_btn != null:
		var c_min: Vector2 = g.copy_btn.get_combined_minimum_size()
		copy_w = clampf(maxf(104.0, c_min.x + 14.0), 104.0, minf(190.0, view.x * 0.25))
		g.copy_btn.anchor_left = 1.0
		g.copy_btn.anchor_right = 1.0
		g.copy_btn.anchor_top = 1.0
		g.copy_btn.anchor_bottom = 1.0
		g.copy_btn.offset_right = -10.0 - msg_w - 8.0
		g.copy_btn.offset_left = g.copy_btn.offset_right - copy_w
		g.copy_btn.offset_bottom = -6.0 if is_compact_hud else -8.0
		g.copy_btn.offset_top = (-6.0 if is_compact_hud else -8.0) - footer_h
	if g.last_log_label != null:
		g.last_log_label.visible = (not is_compact_hud) and (not hide_tac)
		var right_reserve: float = 10.0 + msg_w + (copy_w + 16.0 if (g.copy_btn != null and g.copy_btn.visible) else 12.0)
		g.last_log_label.anchor_left = 0.0
		g.last_log_label.anchor_right = 1.0
		g.last_log_label.anchor_top = 1.0
		g.last_log_label.anchor_bottom = 1.0
		g.last_log_label.offset_left = 10.0
		g.last_log_label.offset_right = -right_reserve
		g.last_log_label.offset_bottom = -6.0 if is_compact_hud else -8.0
		g.last_log_label.offset_top = (-6.0 if is_compact_hud else -8.0) - footer_h
	if g.log_box != null:
		var log_w: float = minf(630.0, maxf(280.0, view.x - 20.0))
		var log_h: float = minf(340.0, maxf(180.0, view.y - footer_h - 120.0))
		g.log_box.anchor_left = 1.0
		g.log_box.anchor_right = 1.0
		g.log_box.anchor_top = 1.0
		g.log_box.anchor_bottom = 1.0
		g.log_box.offset_right = -10.0
		g.log_box.offset_left = -10.0 - log_w
		g.log_box.offset_bottom = -(footer_h + 16.0)
		g.log_box.offset_top = -(footer_h + 16.0 + log_h)
	var cmd_bottom_pad: float = 4.0 if is_compact_hud else (footer_h + 14.0)
	if _slim_util_panel != null:
		_slim_util_panel.visible = not is_compact_hud
	if g.cmd_panel != null:
		g.cmd_panel.anchor_left = 0.0
		g.cmd_panel.anchor_right = 1.0
		g.cmd_panel.anchor_top = 1.0
		g.cmd_panel.anchor_bottom = 1.0
		g.cmd_panel.offset_left = 8.0
		g.cmd_panel.offset_right = -(msg_w + 18.0) if is_compact_hud else -8.0
		g.cmd_panel.offset_bottom = -cmd_bottom_pad
		g.cmd_panel.offset_top = -(cmd_bottom_pad + maxf(float(g.PANEL_H), view.y * (0.36 if is_compact_hud else 0.45)))
	var cmd_h: float = float(g._cmd_panel_h())
	if g.campaign_panel != null:
		var camp_w: float = minf(980.0, maxf(320.0, view.x - 20.0))
		var camp_y: float = -cmd_h - 6.0
		g.campaign_panel.anchor_left = 1.0
		g.campaign_panel.anchor_right = 1.0
		g.campaign_panel.anchor_top = 1.0
		g.campaign_panel.anchor_bottom = 1.0
		g.campaign_panel.offset_right = -10.0
		g.campaign_panel.offset_left = -10.0 - camp_w
		g.campaign_panel.offset_top = camp_y
		g.campaign_panel.offset_bottom = camp_y
	if g.tactical_header != null:
		g.tactical_header.anchor_left = 0.0
		g.tactical_header.anchor_right = 1.0
		g.tactical_header.anchor_top = 0.0
		g.tactical_header.anchor_bottom = 0.0
		g.tactical_header.offset_left = 0.0
		g.tactical_header.offset_right = 0.0
		g.tactical_header.offset_top = 0.0
		g.tactical_header.offset_bottom = 30.0
	if g.estimate_strip != null:
		g.estimate_strip.visible = (not is_compact_hud) and (not hide_tac)
		var side_pad: float = (420.0 if is_compact_hud else 360.0) if view.x >= 1280.0 else 140.0
		g.estimate_strip.anchor_left = 0.0
		g.estimate_strip.anchor_right = 1.0
		g.estimate_strip.anchor_top = 0.0
		g.estimate_strip.anchor_bottom = 0.0
		g.estimate_strip.offset_left = side_pad
		g.estimate_strip.offset_right = -side_pad
		g.estimate_strip.offset_top = 32.0 if is_compact_hud else 34.0
		g.estimate_strip.offset_bottom = 60.0 if is_compact_hud else 70.0
	# Build 133/407: TimelineStrip is docked bottom-center inside cmd_panel.
	if g.timeline_strip != null:
		var tl_w: float = clampf(view.x * (0.40 if is_compact_hud else 0.46), 340.0 if is_compact_hud else 400.0, 540.0 if is_compact_hud else 620.0)
		g.timeline_strip.custom_minimum_size = Vector2(tl_w, 42.0 if is_compact_hud else 62.0)
	if g.strategic_return_btn != null:
		var s_min: Vector2 = g.strategic_return_btn.get_combined_minimum_size()
		var btn_w: float = clampf(maxf(190.0, s_min.x + 16.0), 190.0, 310.0)
		var btn_h: float = clampf(maxf(32.0, s_min.y + 4.0), 32.0, 44.0)
		g.strategic_return_btn.anchor_left = 0.5
		g.strategic_return_btn.anchor_right = 0.5
		g.strategic_return_btn.anchor_top = 0.0
		g.strategic_return_btn.anchor_bottom = 0.0
		g.strategic_return_btn.offset_left = -btn_w * 0.5
		g.strategic_return_btn.offset_right = btn_w * 0.5
		g.strategic_return_btn.offset_top = 76.0
		g.strategic_return_btn.offset_bottom = 76.0 + btn_h
	var free_h: float = maxf(200.0, view.y - cmd_h - 68.0)
	var roster_w_def: float = 204.0 if is_compact_hud else 264.0
	var card_w_def: float = 344.0
	if g.roster_frame != null:
		g.roster_frame.default_w = roster_w_def
		g.roster_frame.max_auto_h = free_h * (0.40 if is_compact_hud else 0.65)
		g.roster_frame.default_pos = Vector2(24.0 if is_compact_hud else 30.0, 36.0 if is_compact_hud else 38.0)
		if not g.roster_frame.user_sized:
			g.roster_frame.size.x = roster_w_def
		if g.roster_frame.position.x + g.roster_frame.size.x > view.x:
			g.roster_frame.position.x = maxf(0.0, view.x - g.roster_frame.size.x)
		if g.roster_frame.position.y < 34.0 or g.roster_frame.position.y > maxf(38.0, view.y - 40.0):
			g.roster_frame.position.y = 38.0
	if g.roster_toggle_btn != null:
		g.roster_toggle_btn.position = Vector2(2.0, 38.0)
	if g.card_frame != null:
		g.card_frame.default_w = card_w_def
		g.card_frame.max_auto_h = free_h
		g.card_frame.default_pos = Vector2(maxf(10.0, view.x - card_w_def - 10.0), 36.0 if is_compact_hud else 38.0)
		if not g.card_frame.user_sized:
			g.card_frame.size.x = card_w_def
			g.card_frame.position.x = maxf(10.0, view.x - card_w_def - 10.0)
		if g.card_frame.position.x + g.card_frame.size.x > view.x:
			g.card_frame.position.x = maxf(0.0, view.x - g.card_frame.size.x)
		if g.card_frame.position.y < 34.0 or g.card_frame.position.y > maxf(38.0, view.y - 40.0):
			g.card_frame.position.y = 38.0
	if g.options_frame != null:
		var opt_max_w: float = minf(700.0, maxf(320.0, view.x - 24.0))
		g.options_frame.default_w = opt_max_w
		g.options_frame.max_auto_h = minf(free_h, 420.0)
		g.options_frame.default_pos = Vector2(10.0, maxf(10.0, view.y - cmd_h - 240.0))
		if g.options_frame.size.x > opt_max_w + 40.0:
			g.options_frame.size.x = opt_max_w
			g.options_frame.user_sized = false
		elif not g.options_frame.user_sized:
			g.options_frame.size.x = opt_max_w
		if g.options_frame.position.x + g.options_frame.size.x > view.x:
			g.options_frame.position.x = maxf(8.0, view.x - g.options_frame.size.x - 8.0)
		if g.options_frame.position.y + 40.0 > view.y - cmd_h:
			g.options_frame.position.y = maxf(10.0, view.y - cmd_h - minf(g.options_frame.size.y, 260.0) - 8.0)
	var bottom_bar_h: float = _effective_bottom_bar_h(view, cmd_h)
	var is_compact_comms: bool = is_compact_hud or (g.comms_panel != null and bool(g.comms_panel.compact_mode))
	var comms_w: float = clampf(view.x * (0.19 if is_compact_hud else 0.24), 240.0 if is_compact_hud else 300.0, minf(310.0 if is_compact_hud else 380.0, view.x - 24.0))
	var comms_h: float = (72.0 if is_compact_hud else 88.0) if is_compact_comms else 256.0
	var comms_top_y: float = maxf(54.0, view.y - bottom_bar_h - comms_h - 10.0)
	if g.comms_frame != null:
		g.comms_frame.default_w = comms_w
		g.comms_frame.default_pos = Vector2(12.0, comms_top_y)
		g.comms_frame.max_auto_h = minf(free_h * (0.34 if is_compact_hud else 0.48), 220.0 if is_compact_hud else 280.0)
		if not g.comms_frame.locked:
			if not g.comms_frame.user_sized:
				g.comms_frame.size.x = comms_w
			if is_compact_comms and not g.comms_frame.minimized and g.comms_frame.size.y > (92.0 if is_compact_hud else 108.0):
				g.comms_frame.size.y = comms_h
			if not g.comms_frame.minimized:
				g.comms_frame.position = Vector2(12.0, maxf(54.0, view.y - bottom_bar_h - g.comms_frame.size.y - 10.0))
			comms_top_y = g.comms_frame.position.y
		else:
			if g.comms_frame.position.x + g.comms_frame.size.x > view.x:
				g.comms_frame.position.x = maxf(8.0, view.x - g.comms_frame.size.x - 8.0)
			if g.comms_frame.position.y + g.comms_frame.size.y > view.y - bottom_bar_h - 6.0:
				g.comms_frame.position.y = maxf(54.0, view.y - bottom_bar_h - g.comms_frame.size.y - 8.0)
			comms_top_y = g.comms_frame.position.y
	# Build 324/352/407: Place radar neatly BESIDE Bridge Comms
	var aux_x: float = (g.comms_frame.position.x + g.comms_frame.size.x + 10.0) if (g.comms_frame != null and g.comms_frame.visible) else 12.0
	if g.tactical_radar != null:
		g.tactical_radar.visible = (not is_compact_hud) and (not hide_tac)
		g.tactical_radar.custom_minimum_size = Vector2(96.0, 74.0) if is_compact_hud else Vector2(124.0, 96.0)
		var radar_h: float = maxf(74.0, g.tactical_radar.custom_minimum_size.y)
		var radar_top: float = maxf(60.0, view.y - bottom_bar_h - radar_h - 10.0)
		g.tactical_radar.position = Vector2(aux_x, radar_top)
	# Cap FLEET height so SCENARIO objectives card always has clean breathing room above BRIDGE COMMS
	if g.roster_frame != null:
		var avail_left_h: float = maxf(140.0, comms_top_y - 38.0 - 10.0)
		var scenario_reserve: float = 176.0 if (g.scenario_rt != null and bool(g.scenario_rt.is_active())) else 0.0
		g.roster_frame.max_auto_h = clampf(avail_left_h - scenario_reserve, 110.0, free_h * (0.40 if is_compact_hud else 0.56))
		g.roster_frame.default_pos = Vector2(24.0, 38.0)
		if not g.roster_frame.locked and g.roster_frame.position.x < 40.0:
			g.roster_frame.position.x = 24.0
		if g.roster_frame.position.x + g.roster_frame.size.x > view.x:
			g.roster_frame.position.x = maxf(0.0, view.x - g.roster_frame.size.x)
		if g.roster_frame.position.y < 34.0 or g.roster_frame.position.y > maxf(38.0, view.y - 40.0):
			g.roster_frame.position.y = 38.0
	if g.orders_drawer_panel != null and g.orders_drawer_panel.visible:
		_last_drawer_layout_sig = ""
		_position_orders_drawer(true)
	if g.intel_briefing_panel != null and g.intel_briefing_panel.visible:
		_position_intel_briefing()
	_position_alert_stack()


# ---------- Falling Frontier Right-Rail ORDERS Grid & Contextual Drawers ----------

func _effective_bottom_bar_h(view: Vector2, cmd_h: float) -> float:
	var bottom_bar_h: float = cmd_h
	if g.cmd_panel != null and g.cmd_panel.visible:
		for c_v in g.cmd_panel.get_children():
			if c_v is Control and (c_v as Control).visible:
				var cc: Control = c_v as Control
				var top_from_bottom: float = view.y - cc.global_position.y
				if is_finite(top_from_bottom) and top_from_bottom > bottom_bar_h and top_from_bottom < view.y * 0.55:
					bottom_bar_h = top_from_bottom
	return bottom_bar_h


func _reparent_to(ctrl: Control, target: Node) -> void:
	if ctrl == null or target == null:
		return
	var old_parent: Node = ctrl.get_parent()
	if old_parent != null:
		old_parent.remove_child(ctrl)
	target.add_child(ctrl)


func _build_orders_grid() -> VBoxContainer:
	var sec := VBoxContainer.new()
	sec.add_theme_constant_override("separation", 4)
	sec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sep := HSeparator.new()
	sec.add_child(sep)
	var hdr := Label.new()
	hdr.text = "ORDERS"
	hdr.add_theme_font_size_override("font_size", 10)
	hdr.add_theme_color_override("font_color", Color(0.56, 0.72, 0.75, 0.95))
	sec.add_child(hdr)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var specs: Array = [
		["move", "MOVE", "maneuver", CMD_TURN_COL, "Thrust, maneuvers, queued orders, formations & alert level."],
		["broadside", "BROADSIDE", "broadside", CMD_SHIP_COL, "Queue an immediate broadside turn toward the current target."],
		["missiles", "MISSILES", "salvo", CMD_WEAPONS_COL, "Salvo size, missile type, sync mode, Manual Fire, pods, LACs & Q-ship unmask."],
		["point_def", "POINT DEF", "cm_2", CMD_DEFENSE_COL, "Incoming salvos, manual countermissile launch, Auto-CM posture & CM Rules."],
		["sensors", "SENSORS", "ping", CMD_SENSORS_COL, "Active ping, probes, pulses, EW hack, satellites, mines & silent running."],
		["roll", "ROLL: LVL", "wedge_level", CMD_SHIP_COL, "Cycle impeller wedge roll (Level -> Port -> Starboard -> Level)."],
		["board", "BOARD", "board", CMD_WEAPONS_COL, "Launch boarding craft at an enemy or struck ship in range."],
		["options", "OPTIONS", "options", CMD_FORM_COL, "Toggle full Weapons, Defense & Ship AI Options window."],
	]
	_orders_btns.clear()
	_orders_btn_active_state.clear()
	for sp_v in specs:
		var sp: Array = sp_v
		var btn := _make_order_tile(str(sp[0]), str(sp[1]), str(sp[2]), sp[3] as Color, str(sp[4]))
		grid.add_child(btn)
		_orders_btns[str(sp[0])] = btn
	sec.add_child(grid)
	return sec


func _make_order_tile(key: String, label_txt: String, icon_name: String, accent: Color, tip: String) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.icon = _flat_icon(icon_name)
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(76.0, 50.0)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size", 9)
	btn.tooltip_text = tip
	btn.set_meta("order_accent", accent)
	_style_order_tile(btn, false, accent)
	btn.pressed.connect(_on_order_tile_pressed.bind(key))
	return btn


func _style_order_tile(btn: Button, active: bool, accent: Color) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(accent.r * 0.24, accent.g * 0.24, accent.b * 0.24, 0.94) if active else Color(0.05, 0.09, 0.12, 0.92)
	st.border_color = Color(accent.r, accent.g, accent.b, 0.95) if active else Color(0.24, 0.38, 0.42, 0.72)
	st.set_border_width_all(1)
	st.set_corner_radius_all(3)
	st.content_margin_left = 3
	st.content_margin_right = 3
	st.content_margin_top = 4
	st.content_margin_bottom = 3
	var hov := st.duplicate() as StyleBoxFlat
	hov.bg_color = Color(accent.r * 0.18, accent.g * 0.18, accent.b * 0.18, 0.95)
	hov.border_color = Color(accent.r, accent.g, accent.b, 0.88)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_color_override("font_color", Color(0.95, 0.98, 0.99) if active else Color(0.80, 0.90, 0.92))


func _build_orders_drawer() -> void:
	g.orders_drawer_panel = PanelContainer.new()
	g.orders_drawer_panel.visible = false
	g.orders_drawer_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.07, 0.10, 0.96)
	st.border_color = Color(0.32, 0.62, 0.68, 0.88)
	st.set_border_width_all(1)
	st.set_corner_radius_all(4)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	g.orders_drawer_panel.add_theme_stylebox_override("panel", st)
	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 6)
	g.orders_drawer_panel.add_child(root_v)
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	_drawer_title_lbl = Label.new()
	_drawer_title_lbl.text = "ORDERS"
	_drawer_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drawer_title_lbl.add_theme_font_size_override("font_size", 11)
	_drawer_title_lbl.add_theme_color_override("font_color", Color(0.55, 0.92, 0.96))
	hdr.add_child(_drawer_title_lbl)
	var close_btn := Button.new()
	close_btn.text = "×"
	close_btn.flat = true
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.tooltip_text = "Close order drawer"
	close_btn.pressed.connect(close_orders_drawer)
	hdr.add_child(close_btn)
	root_v.add_child(hdr)
	_drawer_pages.clear()
	for key in ["move", "missiles", "point_def", "sensors", "options"]:
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 6)
		page.visible = false
		root_v.add_child(page)
		_drawer_pages[key] = page
	g.add_child(g.orders_drawer_panel)


func _wire_command_drawers_and_slim_bar(panel: VBoxContainer, old_row: Control, old_helm_panel: Control, thrust_grp: Control, maneuver_grp: Control, order_grp: Control, groups_box: Control, replay_compact: Control) -> void:
	if _drawer_pages.is_empty():
		return
	# 1. MOVE drawer: thrust, alert, maneuvers, queued orders, formations, automation, Overthrust & Drive DC
	var move_page: VBoxContainer = _drawer_pages["move"]
	var m_row1 := HBoxContainer.new()
	m_row1.add_theme_constant_override("separation", 8)
	_reparent_to(thrust_grp, m_row1)
	_reparent_to(g.alert_option, m_row1)
	move_page.add_child(m_row1)
	_reparent_to(maneuver_grp, move_page)
	_reparent_to(order_grp, move_page)
	var m_row4 := HBoxContainer.new()
	m_row4.add_theme_constant_override("separation", 6)
	_reparent_to(g.formation_option, m_row4)
	_reparent_to(g.formation_spacing_spin, m_row4)
	_reparent_to(g.formation_preset_btn, m_row4)
	move_page.add_child(m_row4)
	if g.options_tab_pages.size() >= 3:
		var tab_orders: Control = g.options_tab_pages[2]
		if tab_orders.get_child_count() >= 1:
			_reparent_to(tab_orders.get_child(0) as Control, move_page)
	var eng_row := HBoxContainer.new()
	eng_row.add_theme_constant_override("separation", 10)
	_reparent_to(g.overthrust_check, eng_row)
	_reparent_to(g.dc_priority_option, eng_row)
	if g.dc_triage_option != null:
		_reparent_to(g.dc_triage_option, eng_row)
	move_page.add_child(eng_row)
	# Build 413 (Packet 14): Promoted Bow/Stern Wall, HELM/ENG Overclocks, and 1/battle Flagship Calls
	var wall_row := HBoxContainer.new()
	wall_row.add_theme_constant_override("separation", 6)
	_bow_wall_btn = _make_drawer_chip_btn("Bow Wall: OFF", "Toggle Bow Wall (-2 forward penetration, blocks bow chase mounts).", CMD_SHIP_COL, func() -> void:
		_toggle_end_wall("bow_wall", "Bow Wall")
	)
	_stern_wall_btn = _make_drawer_chip_btn("Stern Wall: OFF", "Toggle Stern Wall (-2 aft penetration, blocks stern chase mounts).", CMD_SHIP_COL, func() -> void:
		_toggle_end_wall("stern_wall", "Stern Wall")
	)
	wall_row.add_child(_bow_wall_btn)
	wall_row.add_child(_stern_wall_btn)
	move_page.add_child(wall_row)
	var oc_move_flow := HFlowContainer.new()
	oc_move_flow.add_theme_constant_override("h_separation", 6)
	oc_move_flow.add_theme_constant_override("v_separation", 4)
	_oc_btns["helm"] = _make_drawer_chip_btn("HELM: Snap-Roll", "Overclock HELM (60s CD, 12% stamina): halves wedge roll time & 2x drift-pivot for 8s (10% impeller stress).", Color(0.58, 0.94, 0.72), func() -> void:
		_trigger_overclock_ui("helm")
	)
	_oc_btns["eng_sidewalls"] = _make_drawer_chip_btn("ENG: Shunt Wall", "ENG Power Shunt (15s, 60s CD): Sidewalls +1 strength / Beams -1, Drive -15%.", Color(1.0, 0.80, 0.36), func() -> void:
		_trigger_overclock_ui("eng", "sidewalls")
	)
	_oc_btns["eng_beams"] = _make_drawer_chip_btn("ENG: Shunt Beam", "ENG Power Shunt (15s, 60s CD): Beams +2 dmg / Sidewalls -1, Drive -15%.", Color(1.0, 0.56, 0.42), func() -> void:
		_trigger_overclock_ui("eng", "beams")
	)
	_oc_btns["eng_drive"] = _make_drawer_chip_btn("ENG: Shunt Drive", "ENG Power Shunt (15s, 60s CD): Drive +35% accel / Sidewalls -1, Beams -1.", Color(0.45, 0.88, 1.0), func() -> void:
		_trigger_overclock_ui("eng", "drive")
	)
	for ok_k in ["helm", "eng_sidewalls", "eng_beams", "eng_drive"]:
		oc_move_flow.add_child(_oc_btns[ok_k])
	move_page.add_child(oc_move_flow)
	var fc_row := HFlowContainer.new()
	fc_row.add_theme_constant_override("h_separation", 6)
	fc_row.add_theme_constant_override("v_separation", 4)
	_flag_call_btns["rally"] = _make_drawer_chip_btn("Flag: Rally (1x)", "1/battle Flagship Signal: +18% stamina, +1 DC, +0.25 PD across fleet for 2 cycles.", Color(1.0, 0.84, 0.40), func() -> void:
		g.trigger_manual_flagship_call("rally")
	)
	_flag_call_btns["press_advantage"] = _make_drawer_chip_btn("Flag: Press Adv (1x)", "1/battle Flagship Signal: -1 MQL & +0.20 PD across fleet for 2 cycles.", Color(0.48, 0.92, 1.0), func() -> void:
		g.trigger_manual_flagship_call("press_advantage")
	)
	_flag_call_btns["second_wind"] = _make_drawer_chip_btn("Flag: 2nd Wind (1x)", "1/battle Flagship Signal: +28% stamina & halves station overclock cooldowns across fleet.", Color(0.56, 0.94, 0.72), func() -> void:
		g.trigger_manual_flagship_call("second_wind")
	)
	for fc_k in ["rally", "press_advantage", "second_wind"]:
		fc_row.add_child(_flag_call_btns[fc_k])
	move_page.add_child(fc_row)

	# 2. MISSILES drawer: salvo size, missile type, sync mode, Fire, Manual Fire, pods, LACs, Q-ship + Launch & Timing
	var msl_page: VBoxContainer = _drawer_pages["missiles"]
	var w_row1 := HBoxContainer.new()
	w_row1.add_theme_constant_override("separation", 6)
	_reparent_to(g.launch_spin, w_row1)
	_reparent_to(g.missile_type_option, w_row1)
	_reparent_to(g.sync_mode_option, w_row1)
	msl_page.add_child(w_row1)
	var w_row2 := HBoxContainer.new()
	w_row2.add_theme_constant_override("separation", 6)
	_reparent_to(g.launch_btn, w_row2)
	_reparent_to(g.fire_btn, w_row2)
	_reparent_to(g.unmask_qship_btn, w_row2)
	msl_page.add_child(w_row2)
	# Build 413 (Packet 14): Promoted Subsystem Aim selector + TAC Rapid Cycle Overclock
	var aim_row := HFlowContainer.new()
	aim_row.add_theme_constant_override("h_separation", 5)
	aim_row.add_theme_constant_override("v_separation", 4)
	for aim_spec in [["", "Aim: STD"], ["drive", "Aim: DRV"], ["weapons", "Aim: WPN"], ["sensors", "Aim: SEN"]]:
		var ak: String = str(aim_spec[0])
		var albl: String = str(aim_spec[1])
		var abtn: Button = _make_drawer_chip_btn(albl, "Target subsystem focus for selected ship/group (%s)." % albl, CMD_WEAPONS_COL, func() -> void:
			_set_aim_mode_ui(ak)
		)
		_aim_mode_btns[ak] = abtn
		aim_row.add_child(abtn)
	_oc_btns["tac"] = _make_drawer_chip_btn("TAC: Rapid Cycle", "Overclock TAC (60s CD, 12% stamina): -40% launcher reload for 10s (+1 MQL while active).", Color(1.0, 0.80, 0.40), func() -> void:
		_trigger_overclock_ui("tac")
	)
	aim_row.add_child(_oc_btns["tac"])
	msl_page.add_child(aim_row)
	_reparent_to(g.pod_box, msl_page)
	_reparent_to(g.lac_box, msl_page)
	if g.options_tab_pages.size() >= 1:
		var tab_msl: Control = g.options_tab_pages[0]
		while tab_msl.get_child_count() > 0:
			_reparent_to(tab_msl.get_child(0) as Control, msl_page)

	# 3. POINT DEF drawer: incoming salvos + manual CM + Auto-CM posture & inline CM Rules + Countermissiles & Escort
	var pd_page: VBoxContainer = _drawer_pages["point_def"]
	_reparent_to(g.cm_section_panel, pd_page)
	var pd_row2 := HBoxContainer.new()
	pd_row2.add_theme_constant_override("separation", 6)
	_reparent_to(g.cm_posture_option, pd_row2)
	_reparent_to(g.cm_rules_btn, pd_row2)
	_oc_btns["ato"] = _make_drawer_chip_btn("ATO: PD Overcharge", "Overclock ATO (60s CD, 12% stamina): 1.8x facing PD power on next intercept, then 2x mount cooldown.", Color(0.48, 0.92, 1.0), func() -> void:
		_trigger_overclock_ui("ato")
	)
	pd_row2.add_child(_oc_btns["ato"])
	pd_page.add_child(pd_row2)
	if g.options_tab_pages.size() >= 2:
		var tab_def: Control = g.options_tab_pages[1]
		while tab_def.get_child_count() > 0:
			_reparent_to(tab_def.get_child(0) as Control, pd_page)
	if g.countermissile_ops != null:
		g.countermissile_ops.build_inline_cm_table(pd_page)

	# 4. SENSORS drawer: active ping, probes, pulse, hack, sat, mines, sweep, silent running + Gravitic Pulse
	var sens_page: VBoxContainer = _drawer_pages["sensors"]
	var s_flow := HFlowContainer.new()
	s_flow.add_theme_constant_override("h_separation", 6)
	s_flow.add_theme_constant_override("v_separation", 6)
	s_flow.custom_minimum_size = Vector2(360.0, 0.0)
	for s_btn in [g.ping_btn, g.probe_btn, g.pulse_btn, g.hack_btn, g.sat_btn, g.mine_btn, g.sweep_mine_btn, g.silent_btn]:
		_reparent_to(s_btn, s_flow)
	if g.silent_btn != null:
		g.silent_btn.visible = true
	sens_page.add_child(s_flow)
	if g.ew_mode_option != null:
		_reparent_to(g.ew_mode_option, sens_page)
	if g.decoy_mode_option != null:
		_reparent_to(g.decoy_mode_option, sens_page)
	_oc_btns["ewo"] = _make_drawer_chip_btn("EWO: Barrage Whiteout", "Overclock EWO (60s CD, 12% stamina): +3 ECM blanket in 25 hx for 8s (breaks stealth, 20% ECM burnout risk).", Color(0.45, 0.92, 1.0), func() -> void:
		_trigger_overclock_ui("ewo")
	)
	sens_page.add_child(_oc_btns["ewo"])
	if g.gravitic_pulse_check != null:
		_reparent_to(g.gravitic_pulse_check, sens_page)

	# 5. OPTIONS drawer: reparent Display & Visuals + Audio controls directly (no nested tab bar / double border)
	if _drawer_pages.has("options") and g.options_tab_pages.size() >= 3:
		var opt_page: VBoxContainer = _drawer_pages["options"]
		var tab_vis: Control = g.options_tab_pages[2]
		while tab_vis.get_child_count() > 0:
			var ch: Control = tab_vis.get_child(0) as Control
			_reparent_to(ch, opt_page)
			if ch != null:
				ch.visible = true
				ch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				ch.custom_minimum_size.x = maxf(ch.custom_minimum_size.x, 460.0)
	if g.advanced_panel != null:
		g.advanced_panel.visible = false
	if g.options_frame != null:
		g.options_frame.visible = false

	# Build 292 (Critic Fix #4): Keep ORDERS drawers open while chaining multi-ship/multi-step orders.
	# Drawers close cleanly on Esc, clicking the tab/close button, or pressing Commit / To Contact.

	# Slim permanent bottom utility row (GRP + Replay + Intelligence + Intel Arc + T+time) right above the WEGO Timeline Deck
	var util_row := HBoxContainer.new()
	util_row.alignment = BoxContainer.ALIGNMENT_CENTER
	util_row.add_theme_constant_override("separation", 12)
	_reparent_to(groups_box, util_row)
	_reparent_to(replay_compact, util_row)
	var intel_grp := HBoxContainer.new()
	intel_grp.add_theme_constant_override("separation", 6)
	g.intel_btn = Button.new()
	g.intel_btn.text = "Intelligence"
	g.intel_btn.focus_mode = Control.FOCUS_NONE
	g.intel_btn.add_theme_font_size_override("font_size", 11)
	g.intel_btn.tooltip_text = "Open the Battle Intelligence & Briefing dossier (battlespace, objectives, enemy officers & force composition)."
	g.intel_btn.pressed.connect(toggle_intel_briefing)
	var ib_st := StyleBoxFlat.new()
	ib_st.bg_color = Color(0.06, 0.13, 0.18, 0.96)
	ib_st.border_color = Color(0.32, 0.72, 0.84, 0.85)
	ib_st.set_border_width_all(1)
	ib_st.set_corner_radius_all(3)
	ib_st.content_margin_left = 10.0
	ib_st.content_margin_right = 10.0
	ib_st.content_margin_top = 3.0
	ib_st.content_margin_bottom = 3.0
	g.intel_btn.add_theme_stylebox_override("normal", ib_st)
	g.intel_btn.add_theme_color_override("font_color", Color(0.72, 0.94, 1.0))
	intel_grp.add_child(g.intel_btn)
	g.intel_overlay_check = CheckBox.new()
	g.intel_overlay_check.text = "Intel Arc"
	g.intel_overlay_check.button_pressed = bool(g.show_intel_overlay)
	g.intel_overlay_check.focus_mode = Control.FOCUS_NONE
	g.intel_overlay_check.add_theme_font_size_override("font_size", 11)
	g.intel_overlay_check.tooltip_text = "Show or hide the Intel Est. Bearing cone and distance-to-contact overlay on the map."
	g.intel_overlay_check.toggled.connect(func(on: bool) -> void:
		g.show_intel_overlay = on
		g.queue_redraw()
	)
	intel_grp.add_child(g.intel_overlay_check)
	util_row.add_child(intel_grp)
	_reparent_to(g.time_label, util_row)
	var util_panel := _section_panel(util_row, Color(0.04, 0.07, 0.10, 0.90))
	util_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slim_util_panel = util_panel
	_slim_util_panel.visible = not GameSettingsType.is_compact_hud()
	panel.add_child(util_panel)
	panel.move_child(util_panel, g.timeline_holder.get_index())

	# Hide legacy redundant bottom rows now housed inside the right-rail ORDERS drawers
	if old_row != null:
		old_row.visible = false
	if old_helm_panel != null:
		old_helm_panel.visible = false
	call_deferred("_layout_tactical_hud")
	if GameSettingsType.is_compact_hud():
		call_deferred("apply_compact_hud")


func _on_order_tile_pressed(key: String) -> void:
	if g.tactical_audio != null:
		g.tactical_audio.play("ui_click")
	if key in ["move", "missiles", "point_def", "sensors"]:
		toggle_orders_drawer(key)
		return
	if key == "broadside":
		close_orders_drawer()
		g._on_broadside()
		return
	if key == "roll":
		var af: Dictionary = g._active_friendly()
		if not af.is_empty() and bool(af.get("alive", false)):
			var cur: String = str(af.get("wedge_target", ""))
			var next_side: String = "port" if cur == "" else ("starboard" if cur == "port" else "")
			g._order_wedge(af, next_side)
			g.queue_redraw()
			g._update_status()
		return
	if key == "board":
		close_orders_drawer()
		g.boarding_ops._on_board_pressed()
		return
	if key == "options":
		toggle_orders_drawer("options")
		return


func toggle_orders_drawer(key: String) -> void:
	if _active_drawer == key and g.orders_drawer_panel != null and g.orders_drawer_panel.visible:
		close_orders_drawer()
	else:
		open_orders_drawer(key)


func open_orders_drawer(key: String) -> void:
	if g.orders_drawer_panel == null or not _drawer_pages.has(key):
		return
	_active_drawer = key
	var titles := {
		"move": "MOVE & FORMATION ORDERS",
		"missiles": "MISSILES, PODS & LAC ORDERS",
		"point_def": "POINT DEFENSE & COUNTERMISSILES",
		"sensors": "SENSORS, EW & MINES",
		"options": "DISPLAY & AUDIO OPTIONS",
	}
	if _drawer_title_lbl != null:
		_drawer_title_lbl.text = str(titles.get(key, "ORDERS"))
	for k in _drawer_pages.keys():
		var pg: Control = _drawer_pages[k]
		pg.visible = (k == key)
		if k == key:
			for ch_v in pg.get_children():
				if ch_v is Control:
					# Build 374: Preserve contextual visibility for pod_box and lac_box (never force LAC/pod rows on non-carrier/non-pod fleets).
					if ch_v == g.pod_box or ch_v == g.lac_box:
						continue
					(ch_v as Control).visible = true
	if key == "missiles":
		g._refresh_pod_controls()
		g._refresh_lac_controls()
	if g.options_btn != null:
		g.options_btn.set_pressed_no_signal(key == "options")
	if g.options_frame != null:
		g.options_frame.visible = false
	g.orders_drawer_panel.visible = true
	g.move_child(g.orders_drawer_panel, g.get_child_count() - 1)
	_last_drawer_layout_sig = ""
	_position_orders_drawer(true)
	if DisplayServer.get_name() != "headless":
		if _drawer_tween != null and _drawer_tween.is_valid():
			_drawer_tween.kill()
		g.orders_drawer_panel.modulate.a = 0.0
		var target_pos_d: Vector2 = g.orders_drawer_panel.position
		g.orders_drawer_panel.position = target_pos_d + Vector2(10.0, 0.0)
		_drawer_tween = g.create_tween()
		_drawer_tween.set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_drawer_tween.tween_property(g.orders_drawer_panel, "modulate:a", 1.0, 0.07)
		_drawer_tween.tween_property(g.orders_drawer_panel, "position", target_pos_d, 0.07)
	_sync_order_tile_styles()


func close_orders_drawer() -> void:
	_active_drawer = ""
	_last_drawer_layout_sig = ""
	if _drawer_tween != null and _drawer_tween.is_valid():
		_drawer_tween.kill()
	if g.options_btn != null:
		g.options_btn.set_pressed_no_signal(false)
	if g.orders_drawer_panel != null:
		g.orders_drawer_panel.visible = false
		g.orders_drawer_panel.modulate.a = 1.0
	_sync_order_tile_styles()


func _position_orders_drawer(force: bool = false) -> void:
	if g.orders_drawer_panel == null or not g.orders_drawer_panel.visible:
		return
	var view: Vector2 = g.size
	if view.x <= 0.0 or view.y <= 0.0:
		view = g.get_viewport_rect().size
	var card_x: float = g.card_frame.position.x if g.card_frame != null else (view.x - 354.0)
	var card_bottom: float = (g.card_frame.position.y + g.card_frame.size.y) if g.card_frame != null else (view.y - _effective_bottom_bar_h(view, float(g._cmd_panel_h())) - 12.0)
	var cm_inline_vis: bool = false
	if g.countermissile_ops != null:
		var cm_box: Variant = g.countermissile_ops.get("_cm_inline_box")
		if cm_box is Control:
			cm_inline_vis = (cm_box as Control).visible
	var layout_sig: String = "%s|%dx%d|%d,%d|%d" % [_active_drawer, roundi(view.x), roundi(view.y), roundi(card_x), roundi(card_bottom), 1 if cm_inline_vis else 0]
	if not force and layout_sig == _last_drawer_layout_sig:
		return
	_last_drawer_layout_sig = layout_sig
	g.orders_drawer_panel.reset_size()
	var min_sz: Vector2 = g.orders_drawer_panel.get_combined_minimum_size()
	var max_w: float = maxf(380.0, minf(680.0, view.x - 376.0))
	var dsz := Vector2(clampf(maxf(380.0, min_sz.x), 380.0, max_w), maxf(120.0, min_sz.y))
	g.orders_drawer_panel.size = dsz
	var actual_min: Vector2 = g.orders_drawer_panel.get_combined_minimum_size()
	var actual_w: float = maxf(dsz.x, actual_min.x)
	var actual_h: float = maxf(dsz.y, actual_min.y)
	var cmd_h: float = _effective_bottom_bar_h(view, float(g._cmd_panel_h()))
	var px: float = maxf(10.0, card_x - actual_w - 14.0)
	var py: float = clampf(card_bottom - actual_h, 44.0, maxf(44.0, view.y - cmd_h - actual_h - 12.0))
	g.orders_drawer_panel.position = Vector2(px, py)


func _sync_order_tile_styles() -> void:
	for k in _orders_btns.keys():
		var btn: Button = _orders_btns[k]
		var is_on: bool = (_active_drawer == k)
		if k == "options" and g.options_btn != null:
			is_on = bool(g.options_btn.button_pressed)
		if _orders_btn_active_state.has(k) and bool(_orders_btn_active_state[k]) == is_on:
			continue
		_orders_btn_active_state[k] = is_on
		var accent: Color = btn.get_meta("order_accent", CMD_SENSORS_COL) as Color
		_style_order_tile(btn, is_on, accent)


func refresh_orders_grid(incoming_count: int, is_cm_pause: bool) -> void:
	if _orders_btns.is_empty():
		return
	var af: Dictionary = g._active_friendly()
	var alive_f: bool = not af.is_empty() and bool(af.get("alive", false))
	var rep_mode: bool = bool(g.replay_mode)
	if _orders_btns.has("point_def"):
		var pd_btn: Button = _orders_btns["point_def"]
		pd_btn.text = "POINT DEF (%d)" % incoming_count if incoming_count > 0 else "POINT DEF"
	if is_cm_pause and incoming_count > 0 and not _pause_auto_opened:
		_pause_auto_opened = true
		open_orders_drawer("point_def")
	elif not is_cm_pause or incoming_count <= 0:
		_pause_auto_opened = false
	if _orders_btns.has("roll"):
		var roll_btn: Button = _orders_btns["roll"]
		var wt: String = str(af.get("wedge_target", "")) if alive_f else ""
		roll_btn.text = "ROLL: PORT" if wt == "port" else ("ROLL: STBD" if wt == "starboard" else "ROLL: LVL")
		roll_btn.disabled = rep_mode or not alive_f
	if _orders_btns.has("broadside"):
		var bs_btn: Button = _orders_btns["broadside"]
		bs_btn.disabled = rep_mode or not alive_f
	if _orders_btns.has("board") and g.board_btn != null:
		var b_tile: Button = _orders_btns["board"]
		b_tile.text = g.board_btn.text.to_upper()
		b_tile.disabled = g.board_btn.disabled
	_refresh_promoted_drawer_controls(af, alive_f, rep_mode)
	_sync_order_tile_styles()
	if g.orders_drawer_panel != null and g.orders_drawer_panel.visible:
		_position_orders_drawer(false)


func _make_drawer_chip_btn(txt: String, tip: String, accent: Color, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 11)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.10, 0.14, 0.94)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.72)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 7.0
	sb.content_margin_right = 7.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	var hov := sb.duplicate() as StyleBoxFlat
	hov.bg_color = Color(accent.r * 0.22, accent.g * 0.22, accent.b * 0.22, 0.96)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", hov)
	b.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	b.pressed.connect(on_press)
	return b


func _toggle_end_wall(field_key: String, label_s: String) -> void:
	var ships: Array = g._posture_ships()
	if ships.is_empty():
		return
	var new_val: bool = not bool((ships[0] as Dictionary).get(field_key, false))
	for s_raw in ships:
		(s_raw as Dictionary)[field_key] = new_val
	g._log("[color=#ffd27a]%s %s %s.[/color]" % [g._ship_names(ships), label_s, "RAISED (-2 end pen)" if new_val else "LOWERED"])
	g._update_status()
	g.queue_redraw()


func _set_aim_mode_ui(mode_k: String) -> void:
	var ships: Array = g._posture_ships()
	if ships.is_empty():
		return
	for s_raw in ships:
		(s_raw as Dictionary)["aim_mode"] = mode_k
	var lbl: String = "Standard" if mode_k.is_empty() else mode_k.capitalize()
	g._log("[color=#ffd27a]%s subsystem aim set to %s.[/color]" % [g._ship_names(ships), lbl])
	g._update_status()
	g.queue_redraw()


func _trigger_overclock_ui(kind: String, shunt_target: String = "") -> void:
	if bool(g.replay_mode) or g.engineering_ops == null:
		return
	var af: Dictionary = g._active_friendly()
	if af.is_empty() or not bool(af.get("alive", false)):
		return
	var res: Dictionary = g.engineering_ops.trigger_station_overclock(af, kind, shunt_target)
	if not bool(res.get("ok", false)):
		var rsn: String = str(res.get("reason", ""))
		if rsn == "cooldown":
			g._log("[color=gray]%s station overclock cooling down (%.0fs left).[/color]" % [str(af.get("name", "Ship")), float(res.get("cd_left", 0.0))])
		elif rsn == "low_stamina":
			g._log("[color=gray]%s crew stamina too low (%.0f%%; need >=18%%) to push station.[/color]" % [str(af.get("name", "Ship")), float(res.get("stamina", 0.0))])
	g._update_status()
	g.queue_redraw()


func _refresh_promoted_drawer_controls(af: Dictionary, alive_f: bool, rep_mode: bool) -> void:
	var now_t: float = float(g.game_time)
	if _bow_wall_btn != null:
		var bw_on: bool = alive_f and bool(af.get("bow_wall", false))
		_bow_wall_btn.text = "Bow Wall: ON" if bw_on else "Bow Wall: OFF"
		_bow_wall_btn.disabled = rep_mode or not alive_f
	if _stern_wall_btn != null:
		var sw_on: bool = alive_f and bool(af.get("stern_wall", false))
		_stern_wall_btn.text = "Stern Wall: ON" if sw_on else "Stern Wall: OFF"
		_stern_wall_btn.disabled = rep_mode or not alive_f
	var cur_aim: String = str(af.get("aim_mode", "")).to_lower() if alive_f else ""
	for ak in _aim_mode_btns.keys():
		var ab: Button = _aim_mode_btns[ak] as Button
		var base_lbl: String = "STD" if str(ak).is_empty() else str(ak).substr(0, 3).to_upper()
		ab.text = "[Aim: %s]" % base_lbl if cur_aim == str(ak) else "Aim: %s" % base_lbl
		ab.disabled = rep_mode or not alive_f
	var cd_left: float = EngineeringOpsType.overclock_cd_left(af, now_t) if alive_f else 0.0
	var stam_ok: bool = alive_f and float(af.get("stamina", 100.0)) >= EngineeringOpsType.OVERCLOCK_MIN_STAMINA
	var oc_labels := {"tac": "TAC: Rapid Cycle", "ewo": "EWO: Barrage Whiteout", "helm": "HELM: Snap-Roll", "ato": "ATO: PD Overcharge", "eng_sidewalls": "ENG: Shunt Wall", "eng_beams": "ENG: Shunt Beam", "eng_drive": "ENG: Shunt Drive"}
	for ok_k in _oc_btns.keys():
		var ob: Button = _oc_btns[ok_k] as Button
		var lbl_s: String = str(oc_labels.get(ok_k, str(ok_k)))
		ob.text = "%s (%.0fs)" % [lbl_s, ceilf(cd_left)] if cd_left > 0.05 else lbl_s
		ob.disabled = rep_mode or not alive_f or cd_left > 0.05 or not stam_ok
	var flag_ok: bool = not g._side_flagship(false).is_empty()
	var fc_labels := {"rally": "Flag: Rally (1x)", "press_advantage": "Flag: Press Adv (1x)", "second_wind": "Flag: 2nd Wind (1x)"}
	for fc_k in _flag_call_btns.keys():
		var fb: Button = _flag_call_btns[fc_k] as Button
		var used_b: bool = bool(g.flagship_calls_used.get(fc_k, false))
		fb.text = "%s USED" % str(fc_labels.get(fc_k, fc_k)).replace(" (1x)", "") if used_b else str(fc_labels.get(fc_k, fc_k))
		fb.disabled = rep_mode or used_b or not flag_ok


# ---------- Post-Start Battle Intelligence & Briefing Dossier ----------

func _build_intel_briefing_panel() -> void:
	if g.intel_briefing_panel != null:
		return
	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	var title_lbl := Label.new()
	title_lbl.text = "BATTLE INTELLIGENCE & BRIEFING"
	title_lbl.add_theme_font_size_override("font_size", 13)
	title_lbl.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title_lbl)
	var close_b := Button.new()
	close_b.text = "×"
	close_b.flat = true
	close_b.focus_mode = Control.FOCUS_NONE
	close_b.pressed.connect(func() -> void:
		if g.intel_briefing_panel != null:
			g.intel_briefing_panel.visible = false
	)
	hdr.add_child(close_b)
	root_vb.add_child(hdr)
	root_vb.add_child(HSeparator.new())
	g.intel_briefing_body = RichTextLabel.new()
	g.intel_briefing_body.bbcode_enabled = true
	g.intel_briefing_body.fit_content = false
	g.intel_briefing_body.scroll_active = true
	g.intel_briefing_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.intel_briefing_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g.intel_briefing_body.add_theme_font_size_override("normal_font_size", 12)
	g.intel_briefing_body.add_theme_font_size_override("bold_font_size", 12)
	root_vb.add_child(g.intel_briefing_body)
	var pnl := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.06, 0.09, 0.97)
	sb.border_color = Color(0.32, 0.72, 0.84, 0.90)
	sb.set_border_width_all(1)
	sb.border_width_top = 2
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 12.0
	pnl.add_theme_stylebox_override("panel", sb)
	pnl.add_child(root_vb)
	pnl.visible = false
	pnl.z_index = 60
	g.intel_briefing_panel = pnl
	g.add_child(g.intel_briefing_panel)


func toggle_intel_briefing() -> void:
	if g.intel_briefing_panel == null:
		_build_intel_briefing_panel()
	var show_now: bool = not g.intel_briefing_panel.visible
	if show_now:
		refresh_intel_briefing()
		g.intel_briefing_panel.visible = true
		g.move_child(g.intel_briefing_panel, g.get_child_count() - 1)
		_position_intel_briefing()
	else:
		g.intel_briefing_panel.visible = false


func _position_intel_briefing() -> void:
	if g.intel_briefing_panel == null:
		return
	var view: Vector2 = g.size
	if view.x <= 0.0 or view.y <= 0.0:
		view = g.get_viewport_rect().size
	var w: float = clampf(view.x * 0.48, 460.0, 680.0)
	var h: float = clampf(view.y * 0.58, 340.0, 520.0)
	g.intel_briefing_panel.size = Vector2(w, h)
	g.intel_briefing_panel.position = Vector2((view.x - w) * 0.5, maxf(46.0, (view.y - h) * 0.45))


func refresh_intel_briefing() -> void:
	if g.intel_briefing_body == null:
		return
	var lines: Array[String] = []
	var scen: Dictionary = g.selected_scenario if g.selected_scenario is Dictionary else {}
	var enc: Dictionary = g.active_strategic_encounter if g.active_strategic_encounter is Dictionary else {}
	var battle_title: String = str(enc.get("title", scen.get("name", "Tactical Engagement")))
	var sys_name: String = str(enc.get("system_name", scen.get("system", "Contested Battlespace")))
	lines.append("[b][color=#7ce8ff]BATTLESPACE & ENVIRONMENT[/color][/b]")
	lines.append("• [b]Engagement:[/b] %s (%s)" % [battle_title, sys_name])
	var occ_count: int = 0
	if g.terrain_ops != null:
		occ_count = g.terrain_ops.get_occluders().size()
	lines.append("• [b]Tactical Terrain:[/b] %d sensor-occluding bodies (asteroids / station / planetary limb)" % occ_count)
	var ibi: Dictionary = g.initial_bearing_intel if g.initial_bearing_intel is Dictionary else {}
	if not ibi.is_empty():
		var est_r: int = roundi(float(ibi.get("range_hx", 0.0)))
		var brg_deg: int = posmod(roundi(rad_to_deg(float(ibi.get("bearing_rad", 0.0)))), 360)
		lines.append("• [b]ONI Initial Bearing Estimate:[/b] %03d° · ~%d hx (use Intel Arc checkbox to toggle map cone)" % [brg_deg, est_r])
	lines.append("")
	lines.append("[b][color=#7ce8ff]MISSION OBJECTIVES[/color][/b]")
	var obj_text: String = ""
	if g.scenario_rt != null and g.scenario_rt.has_method("get_hud_summary"):
		obj_text = str(g.scenario_rt.get_hud_summary()).strip_edges()
	if obj_text != "":
		lines.append(obj_text)
	else:
		lines.append("• Engage and neutralize or drive off hostile naval units.")
	lines.append("")
	lines.append("[b][color=#ffb36b]ENEMY COMMAND & OFFICERS[/color][/b]")
	var hadm: Dictionary = g.active_hostile_admiral if g.active_hostile_admiral is Dictionary else {}
	if not hadm.is_empty():
		var adm_name: String = str(hadm.get("name", "Unknown Flag Officer"))
		var adm_rank: String = str(hadm.get("rank", "Admiral"))
		var adm_trait: String = str(hadm.get("doctrine", hadm.get("trait", "")))
		var trait_str: String = " · %s" % adm_trait if adm_trait != "" else ""
		lines.append("• [b]Task Force Commander:[/b] %s %s%s" % [adm_rank, adm_name, trait_str])
	else:
		lines.append("• [b]Task Force Commander:[/b] Unidentified / No ONI flag dossier on file")
	var spotted_cos: int = 0
	for h in g.hostiles:
		if not (h is Dictionary):
			continue
		var hd: Dictionary = h as Dictionary
		if g._detected_ship(hd):
			var co_name: String = str(hd.get("captain_name", hd.get("co_name", "")))
			if co_name != "":
				lines.append("• %s: CO %s" % [str(hd.get("name", "Hostile")), co_name])
				spotted_cos += 1
	if spotted_cos == 0:
		lines.append("• Individual ship COs will populate as contacts are classified on sensors.")
	lines.append("")
	lines.append("[b][color=#ff7b7b]ENEMY FORCE COMPOSITION (%d units)[/color][/b]" % g.hostiles.size())
	var idx := 0
	for h in g.hostiles:
		idx += 1
		if not (h is Dictionary):
			continue
		var hd: Dictionary = h as Dictionary
		var alive_h: bool = bool(hd.get("alive", true))
		var struck_h: bool = bool(hd.get("struck", false))
		var fled_h: bool = bool(hd.get("withdrawn", false))
		var det: bool = g._detected_ship(hd) or not alive_h or struck_h
		if det:
			var d: Dictionary = hd.get("data", {}) as Dictionary
			var cls_s: String = str(d.get("class_name", d.get("type", "Warship")))
			var h_pct: int = roundi(100.0 * float(g._health_fraction(hd)))
			var st_tag: String = "[color=#ff6666]DESTROYED[/color]" if not alive_h else ("[color=#ffd24c]STRUCK[/color]" if struck_h else ("[color=#ffd24c]WITHDRAWN[/color]" if fled_h else "Hull %d%%" % h_pct))
			lines.append("• [b]%s[/b] (%s) — %s" % [str(hd.get("name", "Contact %d" % idx)), cls_s, st_tag])
		else:
			lines.append("• [color=#9aa8b8]Contact %d — UNDETECTED (no active sensor track)[/color]" % idx)
	g.intel_briefing_body.text = "\n".join(lines)


# ---------- Build 407 (Packet 10): Compact HUD & Tactical Alert Jump Stack ----------

func apply_compact_hud() -> void:
	var compact_on: bool = GameSettingsType.is_compact_hud()
	var hide_tac: bool = (g.main_menu_ui != null and bool(g.main_menu_ui.visible)) or (g.strategic_ui != null and bool(g.strategic_ui.visible))
	if g.comms_panel != null:
		g.comms_panel.compact_mode = compact_on
		if g.comms_panel.has_method("set_compact_mode"):
			g.comms_panel.call("set_compact_mode", compact_on)
	if compact_on:
		if not _compact_saved_min.has("roster") and g.roster_frame != null:
			_compact_saved_min["roster"] = bool(g.roster_frame.minimized)
		if not _compact_saved_min.has("comms") and g.comms_frame != null:
			_compact_saved_min["comms"] = bool(g.comms_frame.minimized)
		if g.roster_frame != null:
			g.roster_frame.set_minimized(true)
		if g.comms_frame != null:
			g.comms_frame.set_minimized(true)
	else:
		if g.roster_frame != null and _compact_saved_min.has("roster"):
			g.roster_frame.set_minimized(bool(_compact_saved_min.get("roster", false)))
		if g.comms_frame != null and _compact_saved_min.has("comms"):
			g.comms_frame.set_minimized(bool(_compact_saved_min.get("comms", false)))
		_compact_saved_min.clear()
	if _slim_util_panel != null:
		_slim_util_panel.visible = not compact_on
	if g.last_log_label != null:
		g.last_log_label.visible = (not compact_on) and (not hide_tac)
	if g.estimate_strip != null:
		g.estimate_strip.visible = (not compact_on) and (not hide_tac)
	if g.tactical_radar != null:
		g.tactical_radar.visible = (not compact_on) and (not hide_tac)
	_layout_tactical_hud()
	_position_alert_stack()


func _position_alert_stack() -> void:
	if g.alert_stack_box == null:
		return
	var view: Vector2 = g.size
	if view.x <= 0.0 or view.y <= 0.0:
		view = g.get_viewport_rect().size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var stack_w: float = 236.0
	var right_x: float = view.x - 10.0
	if g.card_frame != null and bool(g.card_frame.visible) and not bool(g.card_frame.minimized):
		if float(g.card_frame.position.x) > stack_w + 24.0:
			right_x = float(g.card_frame.position.x) - 10.0
	var top_y: float = 76.0 if (g.estimate_strip != null and bool(g.estimate_strip.visible)) else 38.0
	g.alert_stack_box.position = Vector2(maxf(12.0, right_x - stack_w), top_y)
	g.alert_stack_box.custom_minimum_size = Vector2(stack_w, 0.0)


func refresh_alert_stack() -> void:
	if g.alert_stack_box == null:
		return
	for ch in g.alert_stack_box.get_children():
		ch.queue_free()
	var alerts: Array = g._tactical_alerts
	var hide_tac: bool = (g.main_menu_ui != null and bool(g.main_menu_ui.visible)) or (g.strategic_ui != null and bool(g.strategic_ui.visible))
	g.alert_stack_box.visible = (not hide_tac) and (not alerts.is_empty())
	if not g.alert_stack_box.visible:
		return
	for i in range(alerts.size()):
		var al: Dictionary = alerts[i] as Dictionary
		var kind: String = str(al.get("kind", "info"))
		var title: String = str(al.get("title", "ALERT"))
		var wpos: Vector2 = Vector2(al.get("pos", Vector2.ZERO))
		var sid: String = str(al.get("ship_id", ""))
		var accent: Color = Color(0.35, 0.88, 0.98)
		var icon_txt: String = "◆"
		match kind:
			"hull_hit":
				accent = Color(1.0, 0.42, 0.34)
				icon_txt = "▲"
			"ammo_low":
				accent = Color(1.0, 0.78, 0.28)
				icon_txt = "!"
			"mutiny":
				accent = Color(1.0, 0.26, 0.38)
				icon_txt = "☠"
			"bridge_hit":
				accent = Color(1.0, 0.36, 0.78)
				icon_txt = "✦"
			"new_contact":
				accent = Color(0.40, 0.92, 1.0)
				icon_txt = "◎"
		var btn := Button.new()
		btn.text = "%s  %s" % [icon_txt, title]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(236.0, 24.0)
		btn.add_theme_font_size_override("font_size", 11)
		btn.tooltip_text = "Click to snap camera to %s (right-click or dismiss automatically as newer alerts arrive)." % title
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.07, 0.11, 0.88)
		sb.border_color = Color(accent.r, accent.g, accent.b, 0.85)
		sb.border_width_left = 3
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.set_corner_radius_all(2)
		sb.content_margin_left = 8.0
		sb.content_margin_right = 6.0
		sb.content_margin_top = 2.0
		sb.content_margin_bottom = 2.0
		var sb_hov := sb.duplicate() as StyleBoxFlat
		sb_hov.bg_color = Color(0.10, 0.14, 0.20, 0.94)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb_hov)
		btn.add_theme_stylebox_override("pressed", sb_hov)
		btn.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
		btn.pressed.connect(func() -> void:
			g._fly_camera_to(wpos)
			if sid != "":
				var sh: Dictionary = g._ship(sid)
				if not sh.is_empty() and bool(sh.get("alive", false)) and not bool(g._is_hostile(sh)):
					g.selected_ship = sid
					g.launch_group = [sid]
					g._update_status()
			if g.tactical_audio != null:
				g.tactical_audio.play("ui_click")
			g.queue_redraw()
		)
		g.alert_stack_box.add_child(btn)
	_position_alert_stack()

