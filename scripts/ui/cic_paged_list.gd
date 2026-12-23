# Build 163: Reusable No-Scroll CIC Paged List & Grid Widget.
# Replaces ScrollContainers across strategic Bureaus, docks, and modals with clean ◀ 1 / N ▶ pagination.
class_name CicPagedList
extends VBoxContainer

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")

var items_per_page: int = 6
var grid_columns: int = 1
var page_idx: int = 0
var content_box: Container
var pager_bar: HBoxContainer
var _prev_btn: Button
var _next_btn: Button
var _page_lbl: Label
var _external_pager: bool = false
var _total_pages: int = 1
var _spacers: Array[Control] = []


func _init(p_items_per_page: int = 6, p_columns: int = 1, p_separation: int = 5) -> void:
	items_per_page = maxi(1, p_items_per_page)
	grid_columns = maxi(1, p_columns)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 4)

	if grid_columns > 1:
		var gc := GridContainer.new()
		gc.columns = grid_columns
		gc.add_theme_constant_override("h_separation", p_separation)
		gc.add_theme_constant_override("v_separation", p_separation)
		content_box = gc
	else:
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", p_separation)
		content_box = vb
	content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(content_box)

	pager_bar = HBoxContainer.new()
	pager_bar.alignment = BoxContainer.ALIGNMENT_END
	pager_bar.add_theme_constant_override("separation", 4)
	pager_bar.visible = false
	add_child(pager_bar)

	_prev_btn = Button.new()
	_prev_btn.text = "◀"
	_prev_btn.custom_minimum_size = Vector2(24.0, 22.0)
	_prev_btn.add_theme_font_size_override("font_size", 11)
	_prev_btn.tooltip_text = "Previous page (Mouse Wheel Up)"
	_prev_btn.pressed.connect(func() -> void:
		if page_idx > 0:
			page_idx -= 1
			sync_pages()
	)
	pager_bar.add_child(_prev_btn)

	_page_lbl = Label.new()
	_page_lbl.text = "1 / 1"
	_page_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_lbl.custom_minimum_size = Vector2(36.0, 0.0)
	_page_lbl.add_theme_font_size_override("font_size", 11)
	_page_lbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	pager_bar.add_child(_page_lbl)

	_next_btn = Button.new()
	_next_btn.text = "▶"
	_next_btn.custom_minimum_size = Vector2(24.0, 22.0)
	_next_btn.add_theme_font_size_override("font_size", 11)
	_next_btn.tooltip_text = "Next page (Mouse Wheel Down)"
	_next_btn.pressed.connect(func() -> void:
		if page_idx < _total_pages - 1:
			page_idx += 1
			sync_pages()
	)
	pager_bar.add_child(_next_btn)


func attach_pager_to(header_hb: HBoxContainer) -> void:
	if header_hb == null or pager_bar == null:
		return
	var prev_p: Node = pager_bar.get_parent()
	if prev_p != null:
		prev_p.remove_child(pager_bar)
	header_hb.add_child(pager_bar)
	_external_pager = true


func set_pager_font_size(sz: int) -> void:
	var btn_sz := Vector2(30.0, 28.0) if sz >= 13 else Vector2(24.0, 22.0)
	if _prev_btn != null:
		_prev_btn.add_theme_font_size_override("font_size", sz)
		_prev_btn.custom_minimum_size = btn_sz
	if _next_btn != null:
		_next_btn.add_theme_font_size_override("font_size", sz)
		_next_btn.custom_minimum_size = btn_sz
	if _page_lbl != null:
		_page_lbl.add_theme_font_size_override("font_size", sz)
		_page_lbl.custom_minimum_size = Vector2(46.0 if sz >= 13 else 36.0, 0.0)


func reset_page() -> void:
	page_idx = 0
	sync_pages()


func sync_pages(reset_if_oob: bool = true) -> void:
	if content_box == null:
		return
	for sp_old in _spacers:
		if is_instance_valid(sp_old):
			if sp_old.get_parent() == content_box:
				content_box.remove_child(sp_old)
			sp_old.queue_free()
	_spacers.clear()
	var live: Array[Control] = []
	for ch in content_box.get_children():
		if ch is Control and not ch.is_queued_for_deletion():
			live.append(ch as Control)
	var total_items := live.size()
	var per_page := maxi(1, items_per_page)
	_total_pages = maxi(1, ceili(float(total_items) / float(per_page)))
	if reset_if_oob:
		page_idx = clampi(page_idx, 0, _total_pages - 1)
	else:
		page_idx = maxi(0, mini(page_idx, _total_pages - 1))
	var start_i := page_idx * per_page
	var end_i := start_i + per_page
	var vis_count := 0
	var any_v_expand := false
	for i in range(total_items):
		var c: Control = live[i]
		var is_vis: bool = (i >= start_i and i < end_i)
		c.visible = is_vis
		if is_vis:
			vis_count += 1
			if (c.size_flags_vertical & Control.SIZE_EXPAND) != 0:
				any_v_expand = true
	# Preserve uniform card height on sparse trailing pages (e.g. 1 item left on page 2/2)
	if any_v_expand and vis_count > 0 and vis_count < per_page:
		var need_pads: int = per_page - vis_count
		for _p in range(need_pads):
			var pad := Control.new()
			pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
			content_box.add_child(pad)
			_spacers.append(pad)
	if pager_bar != null:
		pager_bar.visible = (_total_pages > 1)
	if _page_lbl != null:
		_page_lbl.text = "%d / %d" % [page_idx + 1, _total_pages]
	if _prev_btn != null:
		_prev_btn.disabled = (page_idx <= 0)
	if _next_btn != null:
		_next_btn.disabled = (page_idx >= _total_pages - 1)


func _gui_input(event: InputEvent) -> void:
	if _total_pages <= 1:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if not mb.pressed:
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and page_idx > 0:
			page_idx -= 1
			sync_pages()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and page_idx < _total_pages - 1:
			page_idx += 1
			sync_pages()
			accept_event()
