# Build 341: Automated "Watch & Learn" Guided Showcase Commentary Overlay.
# Zero-scrollbar MIL-SPEC tactical commentary card that pauses at key beats so players
# can read what is happening and how to pull it off, then collapses to a slim live ticker
# while the automated battle plays out between beats.
class_name ShowcaseOverlay
extends Control

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")

signal continue_pressed()
signal take_command_pressed()
signal pause_toggle_pressed()
signal speed_toggle_pressed()
signal exit_pressed()

var _card: PanelContainer
var _badge_lbl: Label
var _title_lbl: Label
var _progress_lbl: Label
var _what_lbl: RichTextLabel
var _how_lbl: RichTextLabel
var _continue_btn: Button
var _take_cmd_btn: Button
var _speed_btn: Button
var _exit_btn: Button

var _ticker: PanelContainer
var _ticker_lbl: Label
var _ticker_pause_btn: Button
var _ticker_cmd_btn: Button
var _ticker_speed_btn: Button
var _ticker_exit_btn: Button


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build_ui()


func _build_ui() -> void:
	# 1. Paused Commentary Card (docked cleanly at bottom-center, zero scrollbars)
	_card = PanelContainer.new()
	_card.anchor_left = 0.18
	_card.anchor_right = 0.82
	_card.anchor_top = 0.68
	_card.anchor_bottom = 0.965
	_card.offset_left = 0.0
	_card.offset_right = 0.0
	_card.offset_top = 0.0
	_card.offset_bottom = 0.0
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.32, 0.82, 1.0, 0.92), 0.22, 3, 14.0, 10.0))
	add_child(_card)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 7)
	_card.add_child(cv)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	cv.add_child(hdr)

	_badge_lbl = Label.new()
	_badge_lbl.text = "SYSTEM LESSON"
	_badge_lbl.add_theme_font_size_override("font_size", 11)
	_badge_lbl.add_theme_color_override("font_color", Color(0.35, 0.92, 1.0))
	CicThemeType.apply_bold(_badge_lbl)
	hdr.add_child(_badge_lbl)

	_title_lbl = Label.new()
	_title_lbl.text = "Watch & Learn"
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 15)
	_title_lbl.add_theme_color_override("font_color", CicThemeType.token("text_main"))
	CicThemeType.apply_bold(_title_lbl)
	hdr.add_child(_title_lbl)

	_progress_lbl = Label.new()
	_progress_lbl.text = "BEAT 1 / 5"
	_progress_lbl.add_theme_font_size_override("font_size", 12)
	_progress_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.38))
	CicThemeType.apply_bold(_progress_lbl)
	hdr.add_child(_progress_lbl)

	_what_lbl = RichTextLabel.new()
	_what_lbl.bbcode_enabled = true
	_what_lbl.fit_content = true
	_what_lbl.scroll_active = false
	_what_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_what_lbl.add_theme_font_size_override("normal_font_size", 13)
	_what_lbl.add_theme_color_override("default_color", Color(0.90, 0.95, 1.0))
	cv.add_child(_what_lbl)

	_how_lbl = RichTextLabel.new()
	_how_lbl.bbcode_enabled = true
	_how_lbl.fit_content = true
	_how_lbl.scroll_active = false
	_how_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_how_lbl.add_theme_font_size_override("normal_font_size", 12)
	_how_lbl.add_theme_color_override("default_color", Color(0.76, 0.92, 0.84))
	cv.add_child(_how_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	cv.add_child(btn_row)

	_continue_btn = Button.new()
	_continue_btn.text = "Continue Lesson ▶  [Space]"
	_continue_btn.custom_minimum_size = Vector2(215.0, 32.0)
	_continue_btn.add_theme_font_size_override("font_size", 13)
	_continue_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.50))
	_continue_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
	CicThemeType.apply_bold(_continue_btn)
	_continue_btn.pressed.connect(func() -> void: continue_pressed.emit())
	btn_row.add_child(_continue_btn)

	_take_cmd_btn = Button.new()
	_take_cmd_btn.text = "Take Command"
	_take_cmd_btn.custom_minimum_size = Vector2(128.0, 32.0)
	_take_cmd_btn.add_theme_font_size_override("font_size", 12)
	_take_cmd_btn.add_theme_color_override("font_color", Color(0.55, 0.94, 1.0))
	_take_cmd_btn.tooltip_text = "Assume full manual SITS command of the friendly fleet right now."
	_take_cmd_btn.pressed.connect(func() -> void: take_command_pressed.emit())
	btn_row.add_child(_take_cmd_btn)

	_speed_btn = Button.new()
	_speed_btn.text = "Speed: 1×"
	_speed_btn.custom_minimum_size = Vector2(96.0, 32.0)
	_speed_btn.add_theme_font_size_override("font_size", 12)
	_speed_btn.pressed.connect(func() -> void: speed_toggle_pressed.emit())
	btn_row.add_child(_speed_btn)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_child(sp)

	_exit_btn = Button.new()
	_exit_btn.text = "Exit Showcase"
	_exit_btn.custom_minimum_size = Vector2(112.0, 32.0)
	_exit_btn.add_theme_font_size_override("font_size", 12)
	_exit_btn.add_theme_color_override("font_color", Color(1.0, 0.62, 0.56))
	_exit_btn.pressed.connect(func() -> void: exit_pressed.emit())
	btn_row.add_child(_exit_btn)

	# 2. Slim Live Ticker Bar (shown while automated battle plays out between beats)
	_ticker = PanelContainer.new()
	_ticker.anchor_left = 0.20
	_ticker.anchor_right = 0.80
	_ticker.anchor_top = 0.915
	_ticker.anchor_bottom = 0.972
	_ticker.offset_left = 0.0
	_ticker.offset_right = 0.0
	_ticker.offset_top = 0.0
	_ticker.offset_bottom = 0.0
	_ticker.mouse_filter = Control.MOUSE_FILTER_STOP
	_ticker.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.32, 0.82, 1.0, 0.80), 0.14, 2, 10.0, 5.0))
	add_child(_ticker)

	var thb := HBoxContainer.new()
	thb.add_theme_constant_override("separation", 8)
	_ticker.add_child(thb)

	_ticker_lbl = Label.new()
	_ticker_lbl.text = "▶ WATCH & LEARN"
	_ticker_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ticker_lbl.add_theme_font_size_override("font_size", 12)
	_ticker_lbl.add_theme_color_override("font_color", Color(0.88, 0.96, 1.0))
	CicThemeType.apply_bold(_ticker_lbl)
	thb.add_child(_ticker_lbl)

	_ticker_pause_btn = Button.new()
	_ticker_pause_btn.text = "Pause & Read"
	_ticker_pause_btn.custom_minimum_size = Vector2(106.0, 26.0)
	_ticker_pause_btn.add_theme_font_size_override("font_size", 11)
	_ticker_pause_btn.pressed.connect(func() -> void: pause_toggle_pressed.emit())
	thb.add_child(_ticker_pause_btn)

	_ticker_cmd_btn = Button.new()
	_ticker_cmd_btn.text = "Take Command"
	_ticker_cmd_btn.custom_minimum_size = Vector2(106.0, 26.0)
	_ticker_cmd_btn.add_theme_font_size_override("font_size", 11)
	_ticker_cmd_btn.add_theme_color_override("font_color", Color(0.55, 0.94, 1.0))
	_ticker_cmd_btn.pressed.connect(func() -> void: take_command_pressed.emit())
	thb.add_child(_ticker_cmd_btn)

	_ticker_speed_btn = Button.new()
	_ticker_speed_btn.text = "1×"
	_ticker_speed_btn.custom_minimum_size = Vector2(44.0, 26.0)
	_ticker_speed_btn.add_theme_font_size_override("font_size", 11)
	_ticker_speed_btn.pressed.connect(func() -> void: speed_toggle_pressed.emit())
	thb.add_child(_ticker_speed_btn)

	_ticker_exit_btn = Button.new()
	_ticker_exit_btn.text = "Exit"
	_ticker_exit_btn.custom_minimum_size = Vector2(56.0, 26.0)
	_ticker_exit_btn.add_theme_font_size_override("font_size", 11)
	_ticker_exit_btn.add_theme_color_override("font_color", Color(1.0, 0.62, 0.56))
	_ticker_exit_btn.pressed.connect(func() -> void: exit_pressed.emit())
	thb.add_child(_ticker_exit_btn)


func sync(st: Dictionary, sim_speed: float = 1.0) -> void:
	var is_act: bool = bool(st.get("active", false))
	visible = is_act
	if not is_act:
		return
	var is_paused: bool = bool(st.get("paused_on_beat", false))
	var is_book: bool = (str(st.get("kind", "lesson")) == "book")
	var accent: Color = Color(1.0, 0.78, 0.32) if is_book else Color(0.32, 0.86, 1.0)
	var b_num: int = int(st.get("beat_num", 1))
	var b_tot: int = maxi(1, int(st.get("beat_total", 1)))
	var b_title: String = str(st.get("beat_title", ""))
	var sp_tag: String = "%.0f×" % sim_speed

	_card.visible = is_paused
	_ticker.visible = not is_paused

	if is_paused:
		_card.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(accent.r, accent.g, accent.b, 0.92), 0.22, 3, 14.0, 10.0))
		_badge_lbl.text = "BOOK BATTLE SPECTACLE" if is_book else "SYSTEM LESSON"
		_badge_lbl.add_theme_color_override("font_color", accent)
		_title_lbl.text = b_title
		_progress_lbl.text = "BEAT %d / %d" % [b_num, b_tot]
		_what_lbl.text = "[b][color=#9ad8ff]What's Happening:[/color][/b] %s" % str(st.get("what", ""))
		_how_lbl.text = "[b][color=#76f2b4]How to Pull It Off:[/color][/b] %s" % str(st.get("how", ""))
		var is_fin: bool = bool(st.get("is_final", false))
		_continue_btn.text = ("Watch Finale ▶  [Space]" if is_fin else "Continue Lesson ▶  [Space]")
		_speed_btn.text = "Speed: %s" % sp_tag
	else:
		_ticker.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(accent.r, accent.g, accent.b, 0.80), 0.14, 2, 10.0, 5.0))
		var act_s: String = str(st.get("action_summary", ""))
		var act_part: String = (" · %s" % act_s) if act_s != "" else ""
		_ticker_lbl.text = "▶ WATCH & LEARN  [Beat %d/%d]  %s%s" % [b_num, b_tot, b_title, act_part]
		_ticker_speed_btn.text = sp_tag
