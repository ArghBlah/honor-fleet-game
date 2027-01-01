# Build 410 (Packet 11): Dismissible 4-Step First Command Advisor Checklist Card.
# Guides new commanders through Day 1: Inspect Home Fleet & Orrery, Queue a keel, Adjust BuRes, Advance 10d Cycle.
class_name FirstCommandAdvisor
extends PanelContainer

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")

signal step_action_requested(step_id: String)
signal dismissed()

const STEPS := [
	{"id": "inspect", "label": "Inspect Home Fleet & Orrery", "btn": "Focus"},
	{"id": "buships", "label": "Queue a keel in BuShips", "btn": "BuShips"},
	{"id": "bures", "label": "Adjust BuRes R&D", "btn": "BuRes"},
	{"id": "cycle", "label": "Advance first 10d Command Cycle", "btn": "10d Cycle"},
]

var is_dismissed: bool = false
var _hdr_lbl: Label
var _prog_lbl: Label
var _close_btn: Button
var _step_lbls: Dictionary = {}
var _step_btns: Dictionary = {}
var _done_banner: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", CicThemeType.make_panel_style(true, true, 10.0, 8.0))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	vb.add_child(hdr)

	_hdr_lbl = Label.new()
	_hdr_lbl.text = "FIRST COMMAND ADVISOR"
	_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hdr_lbl.add_theme_font_size_override("font_size", 11)
	_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
	CicThemeType.apply_bold(_hdr_lbl)
	hdr.add_child(_hdr_lbl)

	_prog_lbl = Label.new()
	_prog_lbl.text = "0 / 4"
	_prog_lbl.add_theme_font_size_override("font_size", 10)
	_prog_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	CicThemeType.apply_mono(_prog_lbl, true)
	hdr.add_child(_prog_lbl)

	_close_btn = Button.new()
	_close_btn.text = "✕"
	_close_btn.custom_minimum_size = Vector2(20.0, 20.0)
	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.tooltip_text = "Dismiss First Command Advisor"
	_close_btn.add_theme_font_size_override("font_size", 10)
	_close_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", false))
	_close_btn.pressed.connect(dismiss)
	hdr.add_child(_close_btn)

	vb.add_child(HSeparator.new())

	for step_raw in STEPS:
		var st: Dictionary = step_raw as Dictionary
		var sid: String = str(st["id"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		vb.add_child(row)

		var lbl := Label.new()
		lbl.text = "[ ] " + str(st["label"])
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.clip_text = true
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", CicThemeType.token("text_main"))
		row.add_child(lbl)
		_step_lbls[sid] = lbl

		var btn := Button.new()
		btn.text = str(st["btn"])
		btn.custom_minimum_size = Vector2(68.0, 20.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 10)
		btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", false))
		btn.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", false))
		btn.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
		btn.pressed.connect(func() -> void: step_action_requested.emit(sid))
		row.add_child(btn)
		_step_btns[sid] = btn

	_done_banner = Button.new()
	_done_banner.text = "All Day-1 Orders Complete — Dismiss"
	_done_banner.visible = false
	_done_banner.focus_mode = Control.FOCUS_NONE
	_done_banner.custom_minimum_size = Vector2(0.0, 24.0)
	_done_banner.add_theme_font_size_override("font_size", 11)
	_done_banner.add_theme_color_override("font_color", CicThemeType.token("good"))
	_done_banner.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
	_done_banner.pressed.connect(dismiss)
	vb.add_child(_done_banner)


func reset_advisor() -> void:
	is_dismissed = false
	update_progress(false, false, false, false)


func dismiss() -> void:
	is_dismissed = true
	visible = false
	dismissed.emit()


func update_progress(done_inspect: bool, done_buships: bool, done_bures: bool, done_cycle: bool) -> void:
	var flags := {
		"inspect": done_inspect,
		"buships": done_buships,
		"bures": done_bures,
		"cycle": done_cycle,
	}
	var done_cnt: int = 0
	var good_c: Color = CicThemeType.token("good")
	var main_c: Color = CicThemeType.token("text_main")
	for step_raw in STEPS:
		var st: Dictionary = step_raw as Dictionary
		var sid: String = str(st["id"])
		var is_done: bool = bool(flags.get(sid, false))
		if is_done:
			done_cnt += 1
		if _step_lbls.has(sid):
			var l: Label = _step_lbls[sid] as Label
			l.text = ("[✓] " if is_done else "[ ] ") + str(st["label"])
			l.add_theme_color_override("font_color", good_c if is_done else main_c)
		if _step_btns.has(sid):
			var b: Button = _step_btns[sid] as Button
			b.visible = not is_done
	if _prog_lbl != null:
		_prog_lbl.text = "%d / 4" % done_cnt
	if _done_banner != null:
		_done_banner.visible = (done_cnt >= 4)


func refresh_cic_theme() -> void:
	add_theme_stylebox_override("panel", CicThemeType.make_panel_style(true, true, 10.0, 8.0))
	if _hdr_lbl != null:
		_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
	if _prog_lbl != null:
		_prog_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
