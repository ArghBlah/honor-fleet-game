extends Control
# Build 79: a frame for a HUD panel (fleet roster, ship/salvo cards, weapons options) that the player
# can move, resize, minimise and lock. Layout is saved to user://honor_fleet_layout.cfg.
#
# - Drag the title bar to move it (bringing it to the front).
# - Drag the corner grip (bottom right) to resize it; the content scrolls if it doesn't fit.
# - "-" minimises it to its title bar ("+" restores). "Lock" locks position and size.
# - Double-click the title bar to put the panel back where it started (this unlocks it too).
# - Until you resize it, the frame follows its content's size (up to max_auto_h).
# - follow: the frame shows only while one of these controls is visible (empty = always shown).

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
	_min_btn = _header_button("-", "Minimise to the title bar (press again to restore).")
	_min_btn.pressed.connect(func() -> void:
		minimized = not minimized
		_apply()
		_save()
	)
	_lock_btn = _header_button("Lock", "Lock this panel in place (no moving or resizing).")
	_lock_btn.pressed.connect(func() -> void:
		locked = not locked
		_apply()
		_save()
	)

	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(0.0, TITLE_H)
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
	if default_h > 0.0:
		user_sized = true
	_load()
	_apply()


func _header_button(text: String, tip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(TITLE_H, TITLE_H)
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
	if not visible:
		return
	var want := size
	if minimized:
		want.y = TITLE_H
	elif not user_sized:
		var c := _content_size()
		want.x = maxf(default_w, c.x + 4.0)
		want.y = minf(TITLE_H + c.y + 4.0, max_auto_h)
	_fit(want)


# Applies a size and keeps the frame on screen (its title bar at least).
func _fit(want: Vector2) -> void:
	var view := get_viewport_rect().size
	want.x = minf(maxf(want.x, MIN_SIZE.x), view.x)
	if not minimized:
		want.y = minf(maxf(want.y, MIN_SIZE.y), view.y)
	if want != size:
		size = want
		queue_redraw()
	var p := position
	p.x = clampf(p.x, 0.0, maxf(0.0, view.x - size.x))
	p.y = clampf(p.y, 0.0, maxf(0.0, view.y - TITLE_H))
	if p != position:
		position = p
	_layout_children()


func _layout_children() -> void:
	_header.size = Vector2(size.x, TITLE_H)
	_scroll.visible = not minimized
	_scroll.size = Vector2(size.x, maxf(0.0, size.y - TITLE_H))
	_grip.visible = not minimized and not locked
	_grip.position = size - Vector2(GRIP, GRIP)


func _apply() -> void:
	_min_btn.text = "+" if minimized else "-"
	_min_btn.tooltip_text = "Restore the panel." if minimized else "Minimise to the title bar (press again to restore)."
	_lock_btn.text = "Locked" if locked else "Lock"
	_lock_btn.tooltip_text = "Locked: press to allow moving and resizing again." if locked else "Lock this panel in place (no moving or resizing)."
	_header.mouse_default_cursor_shape = Control.CURSOR_ARROW if locked else Control.CURSOR_MOVE
	_layout_children()
	queue_redraw()


func _draw() -> void:
	if not minimized:
		draw_rect(Rect2(Vector2.ZERO, size), BG)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, TITLE_H)), TITLE_BG)
	draw_rect(Rect2(Vector2.ZERO, Vector2(3.0, TITLE_H)), accent)
	draw_rect(Rect2(Vector2.ZERO, size if not minimized else Vector2(size.x, TITLE_H)), Color(accent, 0.35), false, 1.0)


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
	size = Vector2(default_w, default_h if default_h > 0.0 else size.y)
	_apply()
	_save()


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(LAYOUT_PATH)
	cfg.set_value(panel_id, "pos", position)
	cfg.set_value(panel_id, "size", size)
	cfg.set_value(panel_id, "user_sized", user_sized)
	cfg.set_value(panel_id, "minimized", minimized)
	cfg.set_value(panel_id, "locked", locked)
	cfg.save(LAYOUT_PATH)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(LAYOUT_PATH) != OK or not cfg.has_section(panel_id):
		return
	position = cfg.get_value(panel_id, "pos", default_pos)
	size = cfg.get_value(panel_id, "size", size)
	user_sized = bool(cfg.get_value(panel_id, "user_sized", false))
	minimized = bool(cfg.get_value(panel_id, "minimized", false))
	locked = bool(cfg.get_value(panel_id, "locked", false))
