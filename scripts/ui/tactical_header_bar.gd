# Build 133: Unified 30px Tactical Battle Map Top CIC Header Bar ("Flag Bridge Plot Tank").
# Matches the 4X Strategic Top Ribbon: live phase badge, MET clock, RMN vs PRN force tally,
# incoming salvo & armed cold pod badges, and clickable [V] View, [R] Arcs, [H] Clear, and Menu toggles.
class_name TacticalHeaderBar
extends PanelContainer

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

signal cycle_view_pressed()
signal toggle_names_pressed()
signal toggle_arcs_pressed()
signal toggle_clear_view_pressed()
signal toggle_compact_hud_pressed()
signal menu_pressed()

var _sys_lbl: Label
var _phase_lbl: Label
var _met_lbl: Label
var _tally_lbl: Label
var _incoming_lbl: Label
var _pods_lbl: Label
var _brand_lbl: Label
var _center_pill: PanelContainer
var _view_btn: Button
var _names_btn: Button
var _arcs_btn: Button
var _compact_btn: Button
var _clear_btn: Button
var _menu_btn: Button
var _last_snapshot: Dictionary = {}


func _init() -> void:
	custom_minimum_size = Vector2(0.0, 32.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	refresh_cic_theme()


func _build_ui() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)

	# Left group: Date | System + Force Tally (matches Falling Frontier top-left strip)
	_sys_lbl = Label.new()
	_sys_lbl.text = "1905 PD  |  TACTICAL PLOT"
	_sys_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_sys_lbl)
	row.add_child(_sys_lbl)

	_tally_lbl = Label.new()
	_tally_lbl.text = "|  RMN 0/0 vs PRN 0/0"
	_tally_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_tally_lbl)
	row.add_child(_tally_lbl)

	var spacer_l := Control.new()
	spacer_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer_l)

	# Center telemetry pill: Phase · Cycle | MET | Incoming / Pods Alerts
	_center_pill = PanelContainer.new()
	_center_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_center_pill)

	var center_row := HBoxContainer.new()
	center_row.add_theme_constant_override("separation", 10)
	center_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_center_pill.add_child(center_row)

	_phase_lbl = Label.new()
	_phase_lbl.text = "[● PLANNING · CYCLE 01]"
	_phase_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_phase_lbl)
	center_row.add_child(_phase_lbl)

	_met_lbl = Label.new()
	_met_lbl.text = "MET 00:00.0"
	_met_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_met_lbl)
	center_row.add_child(_met_lbl)

	_incoming_lbl = Label.new()
	_incoming_lbl.text = ""
	_incoming_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_incoming_lbl)
	_incoming_lbl.visible = false
	center_row.add_child(_incoming_lbl)

	_pods_lbl = Label.new()
	_pods_lbl.text = ""
	_pods_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_pods_lbl)
	_pods_lbl.visible = false
	center_row.add_child(_pods_lbl)

	var spacer_r := Control.new()
	spacer_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer_r)

	# Right group: Naval emblem + compact view/menu controls
	_brand_lbl = Label.new()
	_brand_lbl.text = "✦ HONOR OF THE FLEET"
	_brand_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_brand_lbl)
	row.add_child(_brand_lbl)

	_view_btn = _make_toggle_btn("[V] CLEAN", "Cycle tactical map overlay preset: Clean / Minimal / Full (hotkey V).")
	_view_btn.pressed.connect(func() -> void: cycle_view_pressed.emit())
	row.add_child(_view_btn)

	_names_btn = _make_toggle_btn("NAMES: ALL", "Toggle ship name labels: All visible (default) vs Hover-Only to reduce fleet clutter.")
	_names_btn.toggle_mode = true
	_names_btn.pressed.connect(func() -> void: toggle_names_pressed.emit())
	row.add_child(_names_btn)

	_arcs_btn = _make_toggle_btn("[R] ARCS", "Toggle firing arcs & range rings overlay (or hold R to peek).")
	_arcs_btn.toggle_mode = true
	_arcs_btn.pressed.connect(func() -> void: toggle_arcs_pressed.emit())
	row.add_child(_arcs_btn)

	_compact_btn = _make_toggle_btn("HUD: FULL", "Toggle Compact / Full HUD footprint (Compact shrinks panels so the battlespace fills ~80% of the screen).")
	_compact_btn.toggle_mode = true
	_compact_btn.pressed.connect(func() -> void: toggle_compact_hud_pressed.emit())
	row.add_child(_compact_btn)

	_clear_btn = _make_toggle_btn("[H] CLEAR", "Collapse or restore floating HUD panels for an unobstructed plot tank (hotkey H).")
	_clear_btn.toggle_mode = true
	_clear_btn.pressed.connect(func() -> void: toggle_clear_view_pressed.emit())
	row.add_child(_clear_btn)

	_menu_btn = _make_toggle_btn("☰ MENU", "Open Game Menu (ESC).")
	_menu_btn.pressed.connect(func() -> void: menu_pressed.emit())
	row.add_child(_menu_btn)


func _make_toggle_btn(txt: String, tip: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0.0, 22.0)
	b.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(b)
	return b


static func format_met(seconds: float) -> String:
	var s := maxf(0.0, seconds)
	var mins := int(floor(s / 60.0))
	var rem := s - float(mins * 60)
	return "MET %02d:%04.1f" % [mins, rem]


func update_state(snap: Dictionary) -> void:
	_last_snapshot = snap
	var pal: Dictionary = CicThemeType.palette_def()
	var c_prim: Color = pal.get("accent_primary", Color(0.28, 0.85, 0.96))
	var c_sec: Color = pal.get("accent_secondary", Color(1.0, 0.72, 0.2))
	var c_alert: Color = pal.get("alert", Color(1.0, 0.34, 0.30))
	var c_good: Color = pal.get("good", Color(0.32, 0.92, 0.56))
	var c_text: Color = pal.get("text_main", Color(0.92, 0.96, 1.0))
	var c_muted: Color = pal.get("text_muted", Color(0.58, 0.72, 0.84))

	var phase: String = str(snap.get("state", "plan"))
	var cycle_num: int = maxi(1, int(snap.get("cycle", 1)))
	var met_s: float = float(snap.get("met", 0.0))
	var f_alive: int = int(snap.get("f_alive", 0))
	var f_total: int = int(snap.get("f_total", 0))
	var e_alive: int = int(snap.get("e_alive", 0))
	var e_total: int = int(snap.get("e_total", 0))
	var f_tag: String = str(snap.get("f_tag", "RMN"))
	var e_tag: String = str(snap.get("e_tag", "PRN"))
	var incoming: int = int(snap.get("incoming", 0))
	var pods: int = int(snap.get("pods", 0))
	var preset: String = str(snap.get("preset", "clean")).to_upper()
	var names_hover: bool = bool(snap.get("names_hover_only", false))
	var arcs_on: bool = bool(snap.get("arcs_on", false))
	var compact_on: bool = bool(snap.get("compact_hud", GameSettingsType.is_compact_hud()))
	var clear_on: bool = bool(snap.get("clear_on", false))
	var date_str: String = str(snap.get("date_str", "1905 PD")).strip_edges()
	if date_str == "":
		date_str = "1905 PD"
	var sys_title: String = str(snap.get("system_title", "TACTICAL PLOT")).strip_edges().to_upper()
	if sys_title == "":
		sys_title = "TACTICAL PLOT"
	if sys_title.length() > 26:
		sys_title = sys_title.substr(0, 25) + "…"

	if _sys_lbl != null:
		_sys_lbl.text = "%s  |  %s" % [date_str, sys_title]
		_sys_lbl.add_theme_color_override("font_color", c_text)

	if _phase_lbl != null:
		match phase:
			"exec":
				_phase_lbl.text = "[▶ LIVE · CYCLE %02d]" % cycle_num
				_phase_lbl.add_theme_color_override("font_color", c_good)
			"pause":
				_phase_lbl.text = "[❚❚ PAUSED · CYCLE %02d]" % cycle_num
				_phase_lbl.add_theme_color_override("font_color", c_sec)
			"done":
				_phase_lbl.text = "[✓ ACTION CONCLUDED]"
				_phase_lbl.add_theme_color_override("font_color", c_good)
			_:
				_phase_lbl.text = "[❚❚ PLANNING · CYCLE %02d]" % cycle_num
				_phase_lbl.add_theme_color_override("font_color", c_sec)
	if _center_pill != null:
		var bg_p: Color = pal.get("bg_panel", Color(0.04, 0.07, 0.12, 0.94))
		var b_acc_p: Color = pal.get("border_accent", Color(0.28, 0.85, 0.96, 0.85))
		var psb := StyleBoxFlat.new()
		psb.bg_color = Color(bg_p.r * 0.72, bg_p.g * 0.78, bg_p.b * 0.85, 0.92)
		if phase == "plan" or phase == "pause":
			psb.border_color = Color(c_sec.r, c_sec.g, c_sec.b, 0.75)
		elif phase == "exec":
			psb.border_color = Color(c_good.r, c_good.g, c_good.b, 0.65)
		else:
			psb.border_color = Color(b_acc_p.r, b_acc_p.g, b_acc_p.b, 0.42)
		psb.set_border_width_all(1)
		psb.set_corner_radius_all(2)
		psb.content_margin_left = 10.0
		psb.content_margin_right = 10.0
		psb.content_margin_top = 2.0
		psb.content_margin_bottom = 2.0
		_center_pill.add_theme_stylebox_override("panel", psb)

	if _met_lbl != null:
		_met_lbl.text = format_met(met_s)
		_met_lbl.add_theme_color_override("font_color", c_text)

	if _tally_lbl != null:
		_tally_lbl.text = "|  %s %d/%d vs %s %d/%d" % [f_tag, f_alive, f_total, e_tag, e_alive, e_total]
		_tally_lbl.add_theme_color_override("font_color", c_muted)

	if _incoming_lbl != null:
		_incoming_lbl.visible = incoming > 0
		if incoming > 0:
			_incoming_lbl.text = "|  ▲ %d INCOMING" % incoming
			_incoming_lbl.add_theme_color_override("font_color", c_alert)

	if _pods_lbl != null:
		_pods_lbl.visible = pods > 0
		if pods > 0:
			_pods_lbl.text = "|  ◆ %d PODS" % pods
			_pods_lbl.add_theme_color_override("font_color", c_sec)

	if _brand_lbl != null:
		_brand_lbl.add_theme_color_override("font_color", Color(c_muted.r, c_muted.g, c_muted.b, 0.88))

	var v_key := GameSettingsType.hotkey_label("cycle_map_view")
	var r_key := GameSettingsType.hotkey_label("peek_arcs")
	var h_key := GameSettingsType.hotkey_label("toggle_clear_view")
	if _view_btn != null:
		_view_btn.text = "[%s] %s" % [v_key, preset]
		_view_btn.tooltip_text = "Cycle tactical map overlay preset: Clean / Minimal / Full (hotkey %s)." % v_key
	if _names_btn != null:
		_names_btn.text = "NAMES: HOVER" if names_hover else "NAMES: ALL"
		_names_btn.tooltip_text = "Ship names: Hover-Only (click to show all ship names)." if names_hover else "Ship names: All visible (click to hide all except hovered ship)."
		_names_btn.set_pressed_no_signal(names_hover)
		_names_btn.add_theme_color_override("font_color", c_sec if names_hover else c_text)
	if _arcs_btn != null:
		_arcs_btn.text = "[%s] ARCS" % r_key
		_arcs_btn.tooltip_text = "Toggle firing arcs & range rings overlay (or hold %s to peek)." % r_key
		_arcs_btn.set_pressed_no_signal(arcs_on)
		_arcs_btn.add_theme_color_override("font_color", c_sec if arcs_on else c_text)
	if _compact_btn != null:
		_compact_btn.text = "HUD: COMPACT" if compact_on else "HUD: FULL"
		_compact_btn.tooltip_text = "Compact HUD active (battlespace ~80%%). Click to restore Full HUD." if compact_on else "Full HUD active. Click for Compact HUD (~80%% battlespace view)."
		_compact_btn.set_pressed_no_signal(compact_on)
		_compact_btn.add_theme_color_override("font_color", c_prim if compact_on else c_text)
	if _clear_btn != null:
		_clear_btn.text = "[%s] CLEAR" % h_key
		_clear_btn.tooltip_text = "Collapse or restore floating HUD panels for an unobstructed plot tank (hotkey %s)." % h_key
		_clear_btn.set_pressed_no_signal(clear_on)
		_clear_btn.add_theme_color_override("font_color", c_prim if clear_on else c_text)


func refresh_cic_theme() -> void:
	var pal: Dictionary = CicThemeType.palette_def()
	var sb := StyleBoxFlat.new()
	var bg: Color = pal.get("bg_panel", Color(0.04, 0.07, 0.12, 0.94))
	var b_acc: Color = pal.get("border_accent", Color(0.28, 0.85, 0.96, 0.85))
	sb.bg_color = Color(bg.r, bg.g, bg.b, 0.95)
	sb.border_color = Color(b_acc.r, b_acc.g, b_acc.b, 0.55)
	sb.border_width_bottom = 1
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	add_theme_stylebox_override("panel", sb)

	if _center_pill != null:
		var psb := StyleBoxFlat.new()
		psb.bg_color = Color(bg.r * 0.72, bg.g * 0.78, bg.b * 0.85, 0.92)
		psb.border_color = Color(b_acc.r, b_acc.g, b_acc.b, 0.42)
		psb.set_border_width_all(1)
		psb.set_corner_radius_all(2)
		psb.content_margin_left = 10.0
		psb.content_margin_right = 10.0
		psb.content_margin_top = 2.0
		psb.content_margin_bottom = 2.0
		_center_pill.add_theme_stylebox_override("panel", psb)

	var btn_sb: StyleBoxFlat = CicThemeType.make_button_style("normal")
	var btn_hov: StyleBoxFlat = CicThemeType.make_button_style("hover")
	var btn_prs: StyleBoxFlat = CicThemeType.make_button_style("pressed")
	var c_text: Color = pal.get("text_main", Color(0.92, 0.96, 1.0))
	for b in [_view_btn, _names_btn, _arcs_btn, _compact_btn, _clear_btn, _menu_btn]:
		if b == null:
			continue
		b.add_theme_stylebox_override("normal", btn_sb)
		b.add_theme_stylebox_override("hover", btn_hov)
		b.add_theme_stylebox_override("pressed", btn_prs)
		b.add_theme_color_override("font_color", c_text)

	if not _last_snapshot.is_empty():
		update_state(_last_snapshot)
