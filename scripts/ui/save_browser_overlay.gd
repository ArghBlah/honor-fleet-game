# Build 372 (AAA Polish #11): Zero-Scrollbar Campaign Save & Load Browser Modal.
# Displays Manual Slots 1-3, Quick Save, Pre-Battle Checkpoint, and 3-Slot Rotating Autosaves
# with campaign date, faction, fleet/system/treasury summary, real-world timestamp, and Save/Load/Delete.
class_name SaveBrowserOverlay
extends Control

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const MilspecPanelType = preload("res://scripts/ui/milspec_panel.gd")
const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")

signal save_slot_requested(slot_id: String)
signal load_slot_requested(slot_id: String)
signal closed()

static var _open_count := 0

var _counted_open := false
var _can_save := false
var _confirm_delete_slot: String = ""
var _confirm_overwrite_slot: String = ""
var _dim: ColorRect
var _card: Control
var _title_lbl: Label
var _sub_lbl: Label
var _status_lbl: Label
var _grid: GridContainer
var _close_btn: Button


static func is_open() -> bool:
	return _open_count > 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	z_index = 206

	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0.01, 0.02, 0.04, 0.78)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = MilspecPanelType.new()
	_card.elevated = true
	_card.accent_border = true
	_card.pad_h = 20.0
	_card.pad_v = 16.0
	_card.custom_minimum_size = Vector2(860.0, 540.0)
	center.add_child(_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_card.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	vb.add_child(hdr)

	var tbox := VBoxContainer.new()
	tbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tbox.add_theme_constant_override("separation", 2)
	hdr.add_child(tbox)

	_title_lbl = Label.new()
	_title_lbl.text = "ADMIRALTY CAMPAIGN SAVE & LOAD BROWSER"
	_title_lbl.add_theme_font_size_override("font_size", 19)
	CicThemeType.apply_bold(_title_lbl)
	tbox.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.text = "Manual Slots 1–3 · Quick Save · Pre-Battle Checkpoint · 3-Slot Monthly Rotating Autosaves   [ESC to Close]"
	_sub_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_mono(_sub_lbl, false)
	tbox.add_child(_sub_lbl)

	_close_btn = Button.new()
	_close_btn.text = "Close [ESC]"
	_close_btn.custom_minimum_size = Vector2(110.0, 32.0)
	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.pressed.connect(close_modal)
	hdr.add_child(_close_btn)

	vb.add_child(HSeparator.new())

	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(_grid)

	_status_lbl = Label.new()
	_status_lbl.text = ""
	_status_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_mono(_status_lbl, false)
	vb.add_child(_status_lbl)

	refresh_cic_theme()


func set_status(msg: String, col: Color = Color(0.55, 0.95, 0.78)) -> void:
	if _status_lbl != null:
		_status_lbl.text = msg
		_status_lbl.add_theme_color_override("font_color", col)


func refresh_slots() -> void:
	if _grid == null:
		return
	for ch in _grid.get_children():
		ch.queue_free()

	var slots: Array = StrategicStateType.list_save_slots()
	var prim: Color = CicThemeType.token("accent_primary")
	var sec: Color = CicThemeType.token("accent_secondary")
	var good_c: Color = CicThemeType.token("good")
	var alert_c: Color = CicThemeType.token("alert")
	var txt_main: Color = CicThemeType.token("text_main")
	var txt_muted: Color = CicThemeType.token("text_muted")

	for s_raw in slots:
		var sd: Dictionary = s_raw as Dictionary
		var sid: String = str(sd.get("id", ""))
		var kind: String = str(sd.get("kind", "manual"))
		var exists: bool = bool(sd.get("exists", false))
		var is_corrupt: bool = bool(sd.get("corrupt", false))
		var writable: bool = bool(sd.get("writable", false))
		var slot_lbl_s: String = str(sd.get("label", sid))

		var accent_c: Color = prim if kind == "manual" else (good_c if kind == "quick" else (sec if kind == "checkpoint" else Color(0.68, 0.78, 0.94)))
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_theme_stylebox_override("panel", CicThemeType.make_panel_style(exists, false, 10.0, 8.0))
		_grid.add_child(box)

		var ivb := VBoxContainer.new()
		ivb.add_theme_constant_override("separation", 4)
		box.add_child(ivb)

		var top_r := HBoxContainer.new()
		top_r.add_theme_constant_override("separation", 6)
		ivb.add_child(top_r)

		var lbl := Label.new()
		lbl.text = str(sd.get("label", sid)).to_upper()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", accent_c)
		CicThemeType.apply_bold(lbl)
		top_r.add_child(lbl)

		var ts_txt: String = str(sd.get("timestamp", ""))
		if ts_txt != "":
			var ts_lbl := Label.new()
			ts_lbl.text = ts_txt
			ts_lbl.add_theme_font_size_override("font_size", 10)
			ts_lbl.add_theme_color_override("font_color", txt_muted)
			CicThemeType.apply_mono(ts_lbl, false)
			top_r.add_child(ts_lbl)

		var date_lbl := Label.new()
		date_lbl.text = str(sd.get("date_str", "Empty Slot"))
		date_lbl.add_theme_font_size_override("font_size", 13)
		date_lbl.add_theme_color_override("font_color", txt_main if exists else txt_muted)
		CicThemeType.apply_bold(date_lbl)
		ivb.add_child(date_lbl)

		var sum_lbl := Label.new()
		sum_lbl.text = str(sd.get("summary", ""))
		sum_lbl.clip_text = true
		sum_lbl.add_theme_font_size_override("font_size", 11)
		sum_lbl.add_theme_color_override("font_color", alert_c if is_corrupt else txt_muted)
		CicThemeType.apply_mono(sum_lbl, false)
		ivb.add_child(sum_lbl)

		var btn_r := HBoxContainer.new()
		btn_r.add_theme_constant_override("separation", 6)
		ivb.add_child(btn_r)

		if writable:
			var save_b := Button.new()
			var ow_arm: bool = (exists and _confirm_overwrite_slot == sid)
			save_b.text = "Confirm Overwrite?" if ow_arm else ("Overwrite" if exists else "Save Here")
			save_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			save_b.disabled = not _can_save
			save_b.focus_mode = Control.FOCUS_NONE
			save_b.add_theme_color_override("font_color", sec if ow_arm else good_c)
			var cap_s: String = sid
			var cap_ex: bool = exists
			var cap_lbl_s: String = slot_lbl_s
			save_b.pressed.connect(func() -> void:
				if cap_ex and _confirm_overwrite_slot != cap_s:
					_confirm_overwrite_slot = cap_s
					_confirm_delete_slot = ""
					set_status("Click 'Confirm Overwrite?' again to replace %s." % cap_lbl_s, sec)
					refresh_slots()
					return
				_confirm_overwrite_slot = ""
				_confirm_delete_slot = ""
				save_slot_requested.emit(cap_s)
				refresh_slots()
			)
			btn_r.add_child(save_b)

		var load_b := Button.new()
		load_b.text = "Load"
		load_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		load_b.disabled = (not exists) or is_corrupt
		load_b.focus_mode = Control.FOCUS_NONE
		load_b.add_theme_color_override("font_color", prim)
		var cap_l: String = sid
		load_b.pressed.connect(func() -> void:
			_confirm_overwrite_slot = ""
			_confirm_delete_slot = ""
			load_slot_requested.emit(cap_l)
		)
		btn_r.add_child(load_b)

		if exists:
			var del_b := Button.new()
			var del_arm: bool = (_confirm_delete_slot == sid)
			del_b.text = "Confirm Delete?" if del_arm else "Delete"
			del_b.focus_mode = Control.FOCUS_NONE
			del_b.add_theme_color_override("font_color", alert_c)
			var cap_d: String = sid
			var cap_lbl_d: String = slot_lbl_s
			del_b.pressed.connect(func() -> void:
				if _confirm_delete_slot != cap_d:
					_confirm_delete_slot = cap_d
					_confirm_overwrite_slot = ""
					set_status("Click 'Confirm Delete?' again to permanently erase %s." % cap_lbl_d, alert_c)
					refresh_slots()
					return
				_confirm_delete_slot = ""
				_confirm_overwrite_slot = ""
				if StrategicStateType.delete_slot(cap_d):
					set_status("Deleted %s." % cap_lbl_d, sec)
					refresh_slots()
			)
			btn_r.add_child(del_b)


func refresh_cic_theme() -> void:
	if _title_lbl != null:
		_title_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	if _sub_lbl != null:
		_sub_lbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	if _close_btn != null:
		_close_btn.add_theme_color_override("font_color", CicThemeType.token("good"))
	refresh_slots()


func open_modal(can_save: bool = false) -> void:
	_can_save = can_save
	_confirm_delete_slot = ""
	_confirm_overwrite_slot = ""
	if not _counted_open:
		_open_count += 1
		_counted_open = true
	visible = true
	set_status("")
	refresh_cic_theme()
	GameSettingsType.apply_scale_to_tree(self)
	CicThemeType.tween_modal_open(_card, _dim)


func close_modal() -> void:
	if _counted_open:
		_open_count = maxi(0, _open_count - 1)
		_counted_open = false
	visible = false
	closed.emit()


func _exit_tree() -> void:
	if _counted_open:
		_open_count = maxi(0, _open_count - 1)
		_counted_open = false
