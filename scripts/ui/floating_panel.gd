extends Control
# Build 79: a frame for a HUD panel (fleet roster, ship/salvo cards, weapons options) that the player
# can move, resize, minimise and lock. Layout is saved to user://honor_fleet_layout.cfg.
#
# - Drag the title bar to move it (bringing it to the front).
# - Drag the corner grip (bottom right) to resize it; the content scrolls if it doesn't fit.
# - "▾" collapses it to its title bar ("▸" expands, restoring its saved height). "Lock" locks position and size.
# - Double-click the title bar to put the panel back where it started (this unlocks it too).
# - Until you resize it, the frame follows its content's size (up to max_auto_h).
# - follow: the frame shows only while one of these controls is visible (empty = always shown).

const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")

const TITLE_H := 24.0
const GRIP := 16.0
const MIN_SIZE := Vector2(180.0, 70.0)
const LAYOUT_PATH := "user://honor_fleet_layout.cfg"
const BG := Color(0.03, 0.05, 0.08, 0.9)
const TITLE_BG := Color(0.07, 0.11, 0.16, 0.96)

var panel_id := ""
var accent := Color(0.6, 0.85, 1.0)
var body: Control
var follow: Array = []
var default_pos := Vector2.ZERO
var default_w := 300.0
var default_h := 0.0
var expanded_h := 0.0
var max_auto_h := 600.0
var locked := false
var minimized := false
var user_sized := false

var _scroll: ScrollContainer
var _header: HBoxContainer
var _title: Label
var _min_btn: Button
var _lock_btn: Button
var _grip: Control
var _drag := ""
var _drag_from := Vector2.ZERO
var _pos_from := Vector2.ZERO
var _size_from := Vector2.ZERO
var _last_title_h := 0.0
var _last_layout_size := Vector2(-1.0, -1.0)
var _last_layout_min := false
var _last_layout_lock := false
var _last_layout_th := -1.0
var _fit_poll_accum: int = 0


func _title_h() -> float:
	return maxf(TITLE_H, roundf(TITLE_H * GameSettingsType.text_scale()))


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not visible:
		_drag = ""


func setup(id: String, title_text: String, color: Color, content: Control, pos: Vector2, width: float, follow_controls: Array = [], init_h: float = 0.0) -> void:
	panel_id = id
	accent = color
	body = content
	follow = follow_controls
	default_pos = pos
	default_w = width
	default_h = init_h
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_TOP_LEFT)

	_header = HBoxContainer.new()
	_header.position = Vector2.ZERO
	_header.mouse_filter = Control.MOUSE_FILTER_STOP
	_header.mouse_default_cursor_shape = Control.CURSOR_MOVE
	_header.add_theme_constant_override("separation", 2)
	_header.gui_input.connect(_on_header_input)
	add_child(_header)
	_title = Label.new()
	_title.text = "  " + title_text
	_title.add_theme_color_override("font_color", accent)
	_title.add_theme_font_size_override("font_size", 12)
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_child(_title)
	_min_btn = _header_button("▾", "Collapse window")
	_style_min_button()
	_min_btn.pressed.connect(func() -> void:
		set_minimized(not minimized)
		_save()
	)
	_lock_btn = _header_button("Lock", "Lock this panel in place (no moving or resizing).")
	_lock_btn.pressed.connect(func() -> void:
		locked = not locked
		_apply()
		_save()
	)

	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(0.0, _title_h())
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_child(_scroll)
	if body.get_parent() != null:
		body.get_parent().remove_child(body)
	body.set_anchors_preset(Control.PRESET_TOP_LEFT)
	body.position = Vector2.ZERO
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_scroll.add_child(body)

	_grip = Control.new()
	_grip.custom_minimum_size = Vector2(GRIP, GRIP)
	_grip.size = Vector2(GRIP, GRIP)
	_grip.mouse_filter = Control.MOUSE_FILTER_STOP
	_grip.mouse_default_cursor_shape = Control.CURSOR_FDIAGSIZE
	_grip.tooltip_text = "Drag to resize."
	_grip.gui_input.connect(_on_grip_input)
	# Resize grip, drawn on top of the content: three short diagonal strokes.
	_grip.draw.connect(func() -> void:
		var c := Vector2(GRIP - 2.0, GRIP - 2.0)
		for k in range(3):
			var d := 4.0 + 4.0 * float(k)
			_grip.draw_line(c - Vector2(d, 0.0), c - Vector2(0.0, d), Color(accent, 0.8), 1.0, true)
	)
	add_child(_grip)

	position = default_pos
	size = Vector2(default_w, default_h if default_h > 0.0 else 200.0)
	expanded_h = default_h if default_h > 0.0 else 0.0
	if default_h > 0.0:
		user_sized = true
	_load()
	if minimized:
		size.y = _title_h()
	_apply()


func refresh_cic_theme() -> void:
	_style_min_button()
	if _title != null:
		var is_frontier: bool = CicThemeType.active_palette() == "frontier"
		var title_col: Color = Color(0.92, 0.96, 0.94, 1.0) if is_frontier else CicThemeType.token("accent_primary").lerp(accent, 0.45)
		_title.add_theme_color_override("font_color", title_col)
	queue_redraw()


func _style_min_button() -> void:
	if _min_btn == null:
		return
	_min_btn.flat = false
	var elev: Color = CicThemeType.token("bg_elevated")
	var acc: Color = CicThemeType.token("accent_primary").lerp(accent, 0.45)
	var sb_norm := StyleBoxFlat.new()
	sb_norm.bg_color = Color(elev.r, elev.g, elev.b, 0.92)
	sb_norm.border_color = Color(acc, 0.65)
	sb_norm.set_border_width_all(1)
	sb_norm.set_corner_radius_all(2)
	sb_norm.content_margin_left = 4.0
	sb_norm.content_margin_right = 4.0
	sb_norm.content_margin_top = 0.0
	sb_norm.content_margin_bottom = 0.0
	var sb_hover := sb_norm.duplicate() as StyleBoxFlat
	sb_hover.bg_color = elev.lerp(acc, 0.22)
	sb_hover.bg_color.a = 0.96
	sb_hover.border_color = Color(acc, 0.95)
	var sb_press := sb_norm.duplicate() as StyleBoxFlat
	sb_press.bg_color = elev.lerp(acc, 0.34)
	sb_press.bg_color.a = 0.98
	sb_press.border_color = Color(acc, 1.0)
	_min_btn.add_theme_stylebox_override("normal", sb_norm)
	_min_btn.add_theme_stylebox_override("hover", sb_hover)
	_min_btn.add_theme_stylebox_override("pressed", sb_press)
	_min_btn.add_theme_color_override("font_color", acc.lightened(0.2))
	_min_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	_min_btn.add_theme_color_override("font_pressed_color", Color.WHITE)


func set_minimized(state_min: bool) -> void:
	var th := _title_h()
	if state_min and not minimized:
		expanded_h = maxf(size.y, default_h if default_h > 0.0 else 200.0)
		minimized = true
		size.y = th
	elif not state_min and minimized:
		minimized = false
		if user_sized or expanded_h > th + 24.0:
			var target_h := expanded_h if expanded_h > th + 24.0 else (default_h if default_h > 0.0 else 200.0)
			size.y = maxf(target_h, maxf(MIN_SIZE.y, th + 24.0))
	else:
		minimized = state_min
	_apply()


func _header_button(text: String, tip: String) -> Button:
	var th := _title_h()
	var b := Button.new()
	b.text = text
	b.flat = true
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(th, th)
	b.add_theme_font_size_override("font_size", 12)
	b.focus_mode = Control.FOCUS_NONE
	_header.add_child(b)
	return b


func _content_size() -> Vector2:
	return body.get_combined_minimum_size()


func _process(_delta: float) -> void:
	if body == null:
		return
	if not follow.is_empty():
		var any_shown := false
		for c in follow:
			if is_instance_valid(c) and (c as Control).visible:
				any_shown = true
				break
		if visible != any_shown:
			visible = any_shown
	if not visible or not is_visible_in_tree():
		return
	if _drag != "" and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_drag = ""
		_save()
	var th := _title_h()
	var need_fit := _drag != ""
	if not is_equal_approx(th, _last_title_h):
		_last_title_h = th
		if _min_btn != null:
			_min_btn.custom_minimum_size = Vector2(th, th)
		if _lock_btn != null:
			_lock_btn.custom_minimum_size = Vector2(th, th)
		queue_redraw()
		need_fit = true
	var want := size
	if minimized:
		want.y = th
	elif not user_sized:
		if not need_fit:
			_fit_poll_accum = (_fit_poll_accum + 1) % 6
			if _fit_poll_accum != 0:
				return
		var c := _content_size()
		want.x = maxf(default_w, c.x + 4.0)
		want.y = minf(th + c.y + 4.0, max_auto_h)
	if need_fit or not want.is_equal_approx(size):
		_fit(want)


# Applies a size and keeps the frame on screen (its title bar at least).
func _fit(want: Vector2) -> void:
	var th := _title_h()
	var view: Vector2 = get_viewport_rect().size if is_inside_tree() else Vector2(1920.0, 1080.0)
	want.x = minf(maxf(want.x, MIN_SIZE.x), view.x)
	if not minimized:
		want.y = minf(maxf(want.y, maxf(MIN_SIZE.y, th + 24.0)), view.y)
	if want != size:
		size = want
		queue_redraw()
	if not minimized and size.y > th + 2.0:
		expanded_h = size.y
	var p := position
	p.x = clampf(p.x, 0.0, maxf(0.0, view.x - size.x))
	p.y = clampf(p.y, 0.0, maxf(0.0, view.y - th))
	if p != position:
		position = p
	if size != _last_layout_size or minimized != _last_layout_min or locked != _last_layout_lock or not is_equal_approx(th, _last_layout_th):
		_layout_children()


func _layout_children() -> void:
	var th := _title_h()
	_last_layout_size = size
	_last_layout_min = minimized
	_last_layout_lock = locked
	_last_layout_th = th
	_header.size = Vector2(size.x, th)
	_scroll.visible = not minimized
	_scroll.position = Vector2(0.0, th)
	_scroll.size = Vector2(size.x, maxf(0.0, size.y - th))
	_grip.visible = not minimized and not locked
	_grip.position = size - Vector2(GRIP, GRIP)


func _apply() -> void:
	_min_btn.text = "▸" if minimized else "▾"
	_min_btn.tooltip_text = "Expand window" if minimized else "Collapse window"
	_lock_btn.text = "Locked" if locked else "Lock"
	_lock_btn.tooltip_text = "Locked: press to allow moving and resizing again." if locked else "Lock this panel in place (no moving or resizing)."
	_header.mouse_default_cursor_shape = Control.CURSOR_ARROW if locked else Control.CURSOR_MOVE
	_layout_children()
	queue_redraw()


func _draw() -> void:
	var th := _title_h()
	var is_frontier: bool = CicThemeType.active_palette() == "frontier"
	var bg_p: Color = CicThemeType.token("bg_panel")
	var bg_e: Color = Color(0.28, 0.41, 0.40, 0.96) if is_frontier else CicThemeType.token("bg_elevated")
	var border_c: Color = CicThemeType.token("border_main")
	var brk_c: Color = CicThemeType.token("bracket")
	var acc: Color = Color(0.56, 0.84, 0.78, 1.0) if is_frontier else CicThemeType.token("accent_primary").lerp(accent, 0.45)
	var box_sz := size if not minimized else Vector2(size.x, th)
	if not minimized:
		draw_rect(Rect2(Vector2.ZERO, size), bg_p)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, th)), bg_e)
	draw_rect(Rect2(Vector2.ZERO, Vector2(3.0, th)), acc)
	draw_line(Vector2(0.0, th), Vector2(size.x, th), border_c, 1.0)
	draw_rect(Rect2(Vector2.ZERO, box_sz), border_c, false, 1.0)
	if not is_frontier:
		# Legacy Milspec CIC corner brackets.
		var bl := 7.0
		draw_line(Vector2(0.0, 0.0), Vector2(bl, 0.0), brk_c, 1.5)
		draw_line(Vector2(0.0, 0.0), Vector2(0.0, bl), brk_c, 1.5)
		draw_line(Vector2(box_sz.x - bl, 0.0), Vector2(box_sz.x, 0.0), brk_c, 1.5)
		draw_line(Vector2(box_sz.x, 0.0), Vector2(box_sz.x, bl), brk_c, 1.5)
		draw_line(Vector2(0.0, box_sz.y), Vector2(bl, box_sz.y), brk_c, 1.5)
		draw_line(Vector2(0.0, box_sz.y - bl), Vector2(0.0, box_sz.y), brk_c, 1.5)
		draw_line(Vector2(box_sz.x - bl, box_sz.y), Vector2(box_sz.x, box_sz.y), brk_c, 1.5)
		draw_line(Vector2(box_sz.x, box_sz.y - bl), Vector2(box_sz.x, box_sz.y), brk_c, 1.5)


func _on_header_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			move_to_front()
			if event.double_click:
				reset_layout()
				return
			if not locked:
				_drag = "move"
				_drag_from = get_global_mouse_position()
				_pos_from = position
		elif _drag == "move":
			_drag = ""
			_save()
	elif event is InputEventMouseMotion and _drag == "move":
		position = _pos_from + get_global_mouse_position() - _drag_from
		_fit(size)


func _on_grip_input(event: InputEvent) -> void:
	if locked:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			move_to_front()
			_drag = "size"
			_drag_from = get_global_mouse_position()
			_size_from = size
		elif _drag == "size":
			_drag = ""
			_save()
	elif event is InputEventMouseMotion and _drag == "size":
		user_sized = true
		_fit(_size_from + get_global_mouse_position() - _drag_from)


func reset_layout() -> void:
	position = default_pos
	user_sized = default_h > 0.0
	minimized = false
	locked = false
	expanded_h = default_h
	var reset_y := default_h if default_h > 0.0 else (size.y if size.y >= MIN_SIZE.y else 200.0)
	size = Vector2(default_w, reset_y)
	_apply()
	_save()


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(LAYOUT_PATH)
	var th := _title_h()
	var save_eh := expanded_h
	if not minimized and size.y > th + 2.0:
		save_eh = size.y
	elif save_eh <= th + 2.0 and default_h > 0.0:
		save_eh = default_h
	cfg.set_value(panel_id, "pos", position)
	cfg.set_value(panel_id, "size", size)
	cfg.set_value(panel_id, "expanded_h", save_eh)
	cfg.set_value(panel_id, "user_sized", user_sized)
	cfg.set_value(panel_id, "minimized", minimized)
	cfg.set_value(panel_id, "locked", locked)
	cfg.save(LAYOUT_PATH)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(LAYOUT_PATH) != OK or not cfg.has_section(panel_id):
		return
	var raw_pos: Variant = cfg.get_value(panel_id, "pos", default_pos)
	if raw_pos is Vector2:
		var vp: Vector2 = raw_pos
		if is_finite(vp.x) and is_finite(vp.y):
			position = vp
	var raw_size: Variant = cfg.get_value(panel_id, "size", size)
	if raw_size is Vector2:
		var vs: Vector2 = raw_size
		if is_finite(vs.x) and is_finite(vs.y) and vs.x >= MIN_SIZE.x:
			size.x = vs.x
			if vs.y >= MIN_SIZE.y:
				size.y = vs.y
	var raw_eh: Variant = cfg.get_value(panel_id, "expanded_h", 0.0)
	if raw_eh is float or raw_eh is int:
		var eh := float(raw_eh)
		if is_finite(eh) and eh >= MIN_SIZE.y:
			expanded_h = clampf(eh, MIN_SIZE.y, 4096.0)
	var raw_us: Variant = cfg.get_value(panel_id, "user_sized", false)
	if raw_us is bool:
		user_sized = raw_us
	var raw_min: Variant = cfg.get_value(panel_id, "minimized", false)
	if raw_min is bool:
		minimized = raw_min
	var raw_lck: Variant = cfg.get_value(panel_id, "locked", false)
	if raw_lck is bool:
		locked = raw_lck
	if expanded_h <= _title_h() + 2.0:
		if not minimized and size.y > _title_h() + 2.0:
			expanded_h = size.y
		elif default_h > 0.0:
			expanded_h = default_h
		elif size.y > _title_h() + 2.0:
			expanded_h = size.y
