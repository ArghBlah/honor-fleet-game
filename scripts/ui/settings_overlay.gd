# Build 110: Global Settings Modal Overlay (UI Text Size / Scale with Live Preview).
# Accessible from Main Menu, Strategic Star Map, and Tactical HUD.
class_name SettingsOverlay
extends Control

const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

signal scale_changed(new_scale: float)
signal closed()

static var _open_count := 0

var updating_ui := false
var _dragging_slider := false
var _dirty_save := false
var _counted_open := false
var scale_slider: HSlider
var pct_lbl: Label
var preset_btns: Dictionary = {}
var preview_box: RichTextLabel


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_build_ui()
	refresh()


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
			_dragging_slider = false
			if _dirty_save:
				GameSettingsType.save_settings()
				_dirty_save = false
	elif what == NOTIFICATION_PREDELETE or what == NOTIFICATION_EXIT_TREE:
		if _counted_open:
			_counted_open = false
			_open_count = maxi(0, _open_count - 1)


func _style_box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 16.0
	sb.content_margin_bottom = 16.0
	return sb


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.03, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(620.0, 0.0)
	card.add_theme_stylebox_override("panel", _style_box(Color(0.03, 0.05, 0.095, 0.98), Color(0.35, 0.74, 0.96, 0.90)))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var title_l := Label.new()
	title_l.text = "DISPLAY & UI SETTINGS"
	title_l.add_theme_font_size_override("font_size", 18)
	title_l.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title_l)
	var close_top := Button.new()
	close_top.text = "Close (Esc)"
	close_top.pressed.connect(close_modal)
	hdr.add_child(close_top)

	vb.add_child(HSeparator.new())

	var sub := Label.new()
	sub.text = "UI Text Size — scales menus, Star Map panels, Bureau screens, tooltips, and Tactical readouts."
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_color_override("font_color", Color(0.78, 0.86, 0.94))
	vb.add_child(sub)

	var p_row := HBoxContainer.new()
	p_row.add_theme_constant_override("separation", 6)
	vb.add_child(p_row)
	for p in GameSettingsType.PRESETS:
		var pd: Dictionary = p
		var pid := str(pd["id"])
		var psc := float(pd["scale"])
		var btn := Button.new()
		btn.text = str(pd["label"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void: _apply_scale(psc))
		p_row.add_child(btn)
		preset_btns[pid] = {"btn": btn, "scale": psc}

	var s_row := HBoxContainer.new()
	s_row.add_theme_constant_override("separation", 10)
	vb.add_child(s_row)
	var sl_lbl := Label.new()
	sl_lbl.text = "Fine-tune:"
	s_row.add_child(sl_lbl)
	scale_slider = HSlider.new()
	scale_slider.min_value = 85.0
	scale_slider.max_value = 160.0
	scale_slider.step = 5.0
	scale_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scale_slider.drag_started.connect(func() -> void:
		_dragging_slider = true
	)
	scale_slider.value_changed.connect(func(v: float) -> void:
		if updating_ui:
			return
		_apply_scale(v / 100.0, not _dragging_slider)
	)
	scale_slider.drag_ended.connect(func(val_changed: bool) -> void:
		_dragging_slider = false
		if _dirty_save or val_changed:
			GameSettingsType.save_settings()
			_dirty_save = false
	)
	s_row.add_child(scale_slider)
	pct_lbl = Label.new()
	pct_lbl.custom_minimum_size = Vector2(58.0, 0.0)
	pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	s_row.add_child(pct_lbl)

	var prev_card := PanelContainer.new()
	prev_card.add_theme_stylebox_override("panel", _style_box(Color(0.02, 0.035, 0.065, 0.95), Color(0.24, 0.48, 0.68, 0.72)))
	vb.add_child(prev_card)
	preview_box = RichTextLabel.new()
	preview_box.bbcode_enabled = true
	preview_box.fit_content = true
	preview_box.scroll_active = false
	preview_box.add_theme_font_size_override("normal_font_size", 12)
	preview_box.text = "[color=#66e0ff][b]LIVE TEXT PREVIEW — HMS Fearless (Star Knight CA)[/b][/color]\nBuShips Drydock: 100% hull integrity · Missiles 2400 · Spares 360\n[color=#ffd266]Tip: Changes take effect immediately across every screen and save automatically.[/color]"
	prev_card.add_child(preview_box)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", 10)
	vb.add_child(foot)
	var reset_btn := Button.new()
	reset_btn.text = "Reset Default (115%)"
	reset_btn.pressed.connect(func() -> void: _apply_scale(GameSettingsType.DEFAULT_TEXT_SCALE))
	foot.add_child(reset_btn)
	var done_btn := Button.new()
	done_btn.text = "Done"
	done_btn.custom_minimum_size = Vector2(120.0, 36.0)
	done_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.68))
	done_btn.pressed.connect(close_modal)
	foot.add_child(done_btn)


func _apply_scale(sc: float, persist: bool = true) -> void:
	var clamped := GameSettingsType.set_text_scale(sc, persist)
	_dirty_save = not persist
	refresh()
	scale_changed.emit(clamped)


func open_modal() -> void:
	visible = true
	_sync_open_count()
	refresh()


func close_modal() -> void:
	_dragging_slider = false
	if _dirty_save:
		GameSettingsType.save_settings()
		_dirty_save = false
	visible = false
	_sync_open_count()
	closed.emit()


func refresh() -> void:
	if scale_slider == null:
		return
	updating_ui = true
	var sc := GameSettingsType.text_scale()
	var pct := roundi(sc * 100.0)
	scale_slider.value = float(pct)
	pct_lbl.text = "%d%%" % pct
	for pid in preset_btns.keys():
		var item: Dictionary = preset_btns[pid]
		var b: Button = item["btn"]
		var match_p := is_equal_approx(float(item["scale"]), sc)
		b.modulate = Color(0.45, 1.0, 0.72) if match_p else Color(0.80, 0.86, 0.92)
	updating_ui = false


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventKey:
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var kev: InputEventKey = event
		if kev.pressed and not kev.echo and kev.keycode == KEY_ESCAPE:
			close_modal()
		get_viewport().set_input_as_handled()
