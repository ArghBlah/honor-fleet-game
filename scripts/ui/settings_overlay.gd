# Build 110 / Build 141: Global Settings Modal Overlay (Display & Audio + Remappable Hotkeys).
# Accessible from Main Menu, Strategic Star Map, and Tactical HUD (ESC / Menu -> Settings).
class_name SettingsOverlay
extends Control

const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const HotkeyConfigType = preload("res://scripts/ui/hotkey_config.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const MilspecPanelType = preload("res://scripts/ui/milspec_panel.gd")
const TacticalAudioType = preload("res://scripts/audio/tactical_audio.gd")
const CicPagedListType = preload("res://scripts/ui/cic_paged_list.gd")

signal scale_changed(new_scale: float)
signal sfx_volume_changed(new_vol: float)
signal map_preset_changed(new_preset: String)
signal backdrop_intensity_changed(new_mode: String)
signal ship_cad_changed(enabled: bool)
signal palette_changed(new_palette: String)
signal hotkeys_changed()
signal closed()

static var _open_count := 0
static var _capturing_count := 0

var updating_ui := false
var _dragging_slider := false
var _dragging_sfx_slider := false
var _dirty_save := false
var _counted_open := false
var _active_tab := "display"
var _capturing_action := ""
var _counted_capturing := false

var _tab_display_btn: Button
var _tab_hotkeys_btn: Button
var _display_page: VBoxContainer
var _hotkeys_page: VBoxContainer
var _hk_pager: CicPagedListType
var _hotkey_hint_lbl: Label
var _hotkey_btns: Dictionary = {}
var _hotkey_cat_lbls: Array[Label] = []
var _hotkey_cards: Array[PanelContainer] = []
var _hotkey_card_by_aid: Dictionary = {}
var _hotkey_desc_lbls: Array[Label] = []

var scale_slider: HSlider
var pct_lbl: Label
var preset_btns: Dictionary = {}
var preview_box: RichTextLabel
var sfx_slider: HSlider
var sfx_pct_lbl: Label
var chatter_callouts_check: CheckBox
var chatter_sfx_check: CheckBox
var ship_cad_check: CheckBox = null
var ship_mode_btns: Dictionary = {}
var map_preset_btns: Dictionary = {}
var backdrop_intensity_btns: Dictionary = {}
var palette_btns: Dictionary = {}
var palette_desc_lbl: Label
var _hdr_strip: PanelContainer = null
var _title_lbl: Label
var _palette_hdr_lbl: Label
var _scale_hdr_lbl: Label = null
var _audio_hdr_lbl: Label
var _done_btn: Button
var _main_card: MilspecPanelType
var _prev_card: MilspecPanelType
var audition_btns: Dictionary = {}
var _audition_player: AudioStreamPlayer
var _audition_streams: Dictionary = {}


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_build_ui()
	refresh()


static func is_open() -> bool:
	return _open_count > 0


static func is_capturing_hotkey() -> bool:
	return _capturing_count > 0


func _set_capturing_action(aid: String) -> void:
	_capturing_action = aid
	var now_cap := _capturing_action != ""
	if now_cap and not _counted_capturing:
		_counted_capturing = true
		_capturing_count += 1
	elif not now_cap and _counted_capturing:
		_counted_capturing = false
		_capturing_count = maxi(0, _capturing_count - 1)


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
			_set_capturing_action("")
			_dragging_slider = false
			_dragging_sfx_slider = false
			if _audition_player != null and _audition_player.playing:
				_audition_player.stop()
			if _dirty_save:
				GameSettingsType.save_settings()
				_dirty_save = false
	elif what == NOTIFICATION_PREDELETE or what == NOTIFICATION_EXIT_TREE:
		_set_capturing_action("")
		if _counted_open:
			_counted_open = false
			_open_count = maxi(0, _open_count - 1)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.03, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_main_card = MilspecPanelType.new(false, true, 18.0, 16.0)
	_main_card.custom_minimum_size = Vector2(760.0, 0.0)
	center.add_child(_main_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_main_card.add_child(vb)

	_hdr_strip = CicWidgetsType.make_header_strip(CicThemeType.token("accent_primary"), 10.0, 6.0)
	vb.add_child(_hdr_strip)
	var hdr := HBoxContainer.new()
	_hdr_strip.add_child(hdr)
	_title_lbl = Label.new()
	_title_lbl.text = "CIC INTERFACE, DISPLAY, AUDIO & HOTKEYS"
	_title_lbl.add_theme_font_size_override("font_size", 17)
	_title_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CicThemeType.apply_bold(_title_lbl)
	hdr.add_child(_title_lbl)
	var close_top := Button.new()
	close_top.text = "Close (Esc)"
	close_top.pressed.connect(close_modal)
	hdr.add_child(close_top)

	# Build 141: Top settings tab bar (Display & Audio | Hotkeys).
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	vb.add_child(tab_row)
	_tab_display_btn = Button.new()
	_tab_display_btn.text = "Display & Audio"
	_tab_display_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_display_btn.custom_minimum_size = Vector2(0.0, 32.0)
	_tab_display_btn.focus_mode = Control.FOCUS_NONE
	_tab_display_btn.pressed.connect(func() -> void: set_active_tab("display"))
	tab_row.add_child(_tab_display_btn)

	_tab_hotkeys_btn = Button.new()
	_tab_hotkeys_btn.text = "Hotkeys & Keybindings"
	_tab_hotkeys_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_hotkeys_btn.custom_minimum_size = Vector2(0.0, 32.0)
	_tab_hotkeys_btn.focus_mode = Control.FOCUS_NONE
	_tab_hotkeys_btn.pressed.connect(func() -> void: set_active_tab("hotkeys"))
	tab_row.add_child(_tab_hotkeys_btn)

	vb.add_child(HSeparator.new())

	# --- Page 1: Display & Audio ---
	_display_page = VBoxContainer.new()
	_display_page.add_theme_constant_override("separation", 10)
	vb.add_child(_display_page)

	_palette_hdr_lbl = Label.new()
	_palette_hdr_lbl.text = "CIC COLOR PALETTE (Milspec Brackets [ ] · Applies Across All Screens)"
	_palette_hdr_lbl.add_theme_font_size_override("font_size", 13)
	_palette_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	CicThemeType.apply_bold(_palette_hdr_lbl)
	_display_page.add_child(_palette_hdr_lbl)

	var pal_row := HBoxContainer.new()
	pal_row.add_theme_constant_override("separation", 6)
	_display_page.add_child(pal_row)
	for pal_id in CicThemeType.PALETTE_ORDER:
		var cap_pal := str(pal_id)
		var pbtn := Button.new()
		pbtn.text = "%s · %s" % [CicThemeType.palette_short(cap_pal), CicThemeType.palette_label(cap_pal)]
		pbtn.tooltip_text = CicThemeType.palette_subtitle(cap_pal)
		pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pbtn.custom_minimum_size = Vector2(0.0, 32.0)
		pbtn.pressed.connect(func() -> void: _apply_palette(cap_pal))
		pal_row.add_child(pbtn)
		palette_btns[cap_pal] = pbtn

	palette_desc_lbl = Label.new()
	palette_desc_lbl.add_theme_font_size_override("font_size", 12)
	palette_desc_lbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	_display_page.add_child(palette_desc_lbl)

	_display_page.add_child(HSeparator.new())

	_scale_hdr_lbl = Label.new()
	_scale_hdr_lbl.text = "UI TEXT SCALE & LIVE PREVIEW"
	_scale_hdr_lbl.add_theme_font_size_override("font_size", 13)
	_scale_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	CicThemeType.apply_bold(_scale_hdr_lbl)
	_display_page.add_child(_scale_hdr_lbl)

	var sub := Label.new()
	sub.text = "Scales menus, Star Map, Bureaus, tooltips, and Tactical readouts."
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(0.78, 0.86, 0.94))
	_display_page.add_child(sub)

	var p_row := HBoxContainer.new()
	p_row.add_theme_constant_override("separation", 6)
	_display_page.add_child(p_row)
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
	_display_page.add_child(s_row)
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
	CicThemeType.apply_bold(pct_lbl)
	s_row.add_child(pct_lbl)

	_prev_card = MilspecPanelType.new(true, false, 12.0, 10.0)
	_prev_card.bracket_length = 6.0
	_display_page.add_child(_prev_card)
	preview_box = RichTextLabel.new()
	preview_box.bbcode_enabled = true
	preview_box.fit_content = true
	preview_box.scroll_active = false
	preview_box.add_theme_font_size_override("normal_font_size", 12)
	_prev_card.add_child(preview_box)

	_display_page.add_child(HSeparator.new())

	_audio_hdr_lbl = Label.new()
	_audio_hdr_lbl.text = "COMBAT AUDIO (44.1 kHz War DSP)"
	_audio_hdr_lbl.add_theme_font_size_override("font_size", 14)
	_audio_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	CicThemeType.apply_bold(_audio_hdr_lbl)
	_display_page.add_child(_audio_hdr_lbl)

	var a_row := HBoxContainer.new()
	a_row.add_theme_constant_override("separation", 10)
	_display_page.add_child(a_row)
	var a_lbl := Label.new()
	a_lbl.text = "Combat Audio Volume:"
	a_row.add_child(a_lbl)
	sfx_slider = HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 100.0
	sfx_slider.step = 5.0
	sfx_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sfx_slider.drag_started.connect(func() -> void:
		_dragging_sfx_slider = true
	)
	sfx_slider.value_changed.connect(func(v: float) -> void:
		if updating_ui:
			return
		_apply_sfx_volume(v / 100.0, not _dragging_sfx_slider)
	)
	sfx_slider.drag_ended.connect(func(val_changed: bool) -> void:
		_dragging_sfx_slider = false
		if _dirty_save or val_changed:
			GameSettingsType.save_settings()
			_dirty_save = false
	)
	a_row.add_child(sfx_slider)
	sfx_pct_lbl = Label.new()
	sfx_pct_lbl.custom_minimum_size = Vector2(58.0, 0.0)
	sfx_pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sfx_pct_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	CicThemeType.apply_bold(sfx_pct_lbl)
	a_row.add_child(sfx_pct_lbl)

	var aud_row := HBoxContainer.new()
	aud_row.add_theme_constant_override("separation", 6)
	_display_page.add_child(aud_row)
	var aud_lbl := Label.new()
	aud_lbl.text = "Audition:"
	aud_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.92))
	aud_row.add_child(aud_lbl)
	var audition_specs: Array = [
		{"kind": "beam_graser", "label": "Graser"},
		{"kind": "missile_launch", "label": "Missile"},
		{"kind": "pd_chatter", "label": "PD Gatling"},
		{"kind": "ew_burst", "label": "EW Burst"},
		{"kind": "comms_warning", "label": "Radio Alert"},
		{"kind": "ship_explode", "label": "Core Blast"},
	]
	for spec_item in audition_specs:
		var spec_d: Dictionary = spec_item
		var akind := str(spec_d["kind"])
		var abtn := Button.new()
		abtn.text = str(spec_d["label"])
		abtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		abtn.pressed.connect(func() -> void: audition_sound(akind))
		aud_row.add_child(abtn)
		audition_btns[akind] = abtn

	var chat_row := HBoxContainer.new()
	chat_row.add_theme_constant_override("separation", 16)
	_display_page.add_child(chat_row)
	chatter_callouts_check = CheckBox.new()
	chatter_callouts_check.text = "Floating Ship Callouts"
	chatter_callouts_check.tooltip_text = "Show brief radio speech pills above speaking ships during battle."
	chatter_callouts_check.toggled.connect(func(on: bool) -> void:
		if updating_ui:
			return
		GameSettingsType.set_chatter_callouts_enabled(on, true)
	)
	chat_row.add_child(chatter_callouts_check)
	chatter_sfx_check = CheckBox.new()
	chatter_sfx_check.text = "Bridge Radio Cues / Voice"
	chatter_sfx_check.tooltip_text = "Play severity & station-distinct CIC radio cues and alerts (or voice clips when installed in res://audio/voices/)."
	chatter_sfx_check.toggled.connect(func(on: bool) -> void:
		if updating_ui:
			return
		GameSettingsType.set_chatter_sfx_enabled(on, true)
	)
	chat_row.add_child(chatter_sfx_check)
	var ship_mode_row := HBoxContainer.new()
	ship_mode_row.add_theme_constant_override("separation", 6)
	_display_page.add_child(ship_mode_row)
	var sm_lbl := Label.new()
	sm_lbl.text = "Ship Graphics:"
	sm_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.92))
	ship_mode_row.add_child(sm_lbl)
	for sm_spec in [
		{"id": "cad", "label": "Vector (CAD)", "tip": "Faction-distinct multi-layer holographic CAD vector hulls."},
		{"id": "sprite", "label": "Hull Sprites", "tip": "Top-down painted orthographic hull sprites for all classes and factions."},
		{"id": "legacy", "label": "Legacy", "tip": "Classic flat dumbbell tactical silhouettes."},
	]:
		var smd: Dictionary = sm_spec
		var smid: String = str(smd["id"])
		var sbtn := Button.new()
		sbtn.text = str(smd["label"])
		sbtn.tooltip_text = str(smd["tip"])
		sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbtn.pressed.connect(func() -> void:
			if updating_ui:
				return
			var next_mode: String = GameSettingsType.set_ship_render_mode(smid, true)
			ship_cad_changed.emit(next_mode != "legacy")
			refresh()
		)
		ship_mode_row.add_child(sbtn)
		ship_mode_btns[smid] = sbtn

	var map_row := HBoxContainer.new()
	map_row.add_theme_constant_override("separation", 6)
	_display_page.add_child(map_row)
	var mp_lbl := Label.new()
	mp_lbl.text = "Battle Map Clutter:"
	mp_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.92))
	map_row.add_child(mp_lbl)
	for mp_spec in [
		{"id": "clean", "label": "Clean (Recommended)"},
		{"id": "minimal", "label": "Minimal"},
		{"id": "full", "label": "Full"},
	]:
		var mpd: Dictionary = mp_spec
		var mpid := str(mpd["id"])
		var mbtn := Button.new()
		mbtn.text = str(mpd["label"])
		mbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mbtn.pressed.connect(func() -> void:
			var next_p := GameSettingsType.set_map_preset(mpid, true)
			refresh()
			map_preset_changed.emit(next_p)
		)
		map_row.add_child(mbtn)
		map_preset_btns[mpid] = mbtn

	var backdrop_row := HBoxContainer.new()
	backdrop_row.add_theme_constant_override("separation", 8)
	_display_page.add_child(backdrop_row)
	var bi_lbl := Label.new()
	bi_lbl.text = "Backdrop Intensity:"
	bi_lbl.custom_minimum_size = Vector2(148.0, 0.0)
	backdrop_row.add_child(bi_lbl)
	for bi_spec in [
		{"id": "subtle", "label": "Subtle (CIC)"},
		{"id": "standard", "label": "Standard"},
		{"id": "vivid", "label": "Vivid"},
	]:
		var bid_d: Dictionary = bi_spec
		var bi_id := str(bid_d["id"])
		var bbtn := Button.new()
		bbtn.text = str(bid_d["label"])
		bbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bbtn.pressed.connect(func() -> void:
			var next_bi := GameSettingsType.set_backdrop_intensity(bi_id, true)
			refresh()
			backdrop_intensity_changed.emit(next_bi)
		)
		backdrop_row.add_child(bbtn)
		backdrop_intensity_btns[bi_id] = bbtn

	# --- Page 2: Hotkeys & Keybindings ---
	_hotkeys_page = VBoxContainer.new()
	_hotkeys_page.add_theme_constant_override("separation", 8)
	_hotkeys_page.visible = false
	vb.add_child(_hotkeys_page)

	var hk_hdr_row := HBoxContainer.new()
	hk_hdr_row.add_theme_constant_override("separation", 8)
	_hotkeys_page.add_child(hk_hdr_row)

	_hotkey_hint_lbl = Label.new()
	_hotkey_hint_lbl.text = "Click any binding to remap. Supports all keyboard keys including NUMPAD (0-9, +, -, *, /, Enter). Esc cancels."
	_hotkey_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hotkey_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hotkey_hint_lbl.add_theme_font_size_override("font_size", 12)
	_hotkey_hint_lbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	hk_hdr_row.add_child(_hotkey_hint_lbl)

	_hk_pager = CicPagedListType.new(10, 2, 8)
	_hotkeys_page.add_child(_hk_pager)
	_hk_pager.attach_pager_to(hk_hdr_row)
	var hk_grid: Container = _hk_pager.content_box

	for act in HotkeyConfigType.ACTIONS:
		var aid := str(act["id"])
		var cat := str(act["category"])
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", CicThemeType.make_panel_style(true, false, 8.0, 6.0))
		card.tooltip_text = str(act["desc"])
		hk_grid.add_child(card)
		_hotkey_cards.append(card)
		_hotkey_card_by_aid[aid] = card

		var card_v := VBoxContainer.new()
		card_v.add_theme_constant_override("separation", 3)
		card.add_child(card_v)

		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 6)
		card_v.add_child(top_row)

		var title_v := VBoxContainer.new()
		title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_v.add_theme_constant_override("separation", 1)
		top_row.add_child(title_v)

		var cat_lbl := Label.new()
		cat_lbl.text = cat.to_upper()
		cat_lbl.add_theme_font_size_override("font_size", 10)
		cat_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
		CicThemeType.apply_bold(cat_lbl)
		title_v.add_child(cat_lbl)
		_hotkey_cat_lbls.append(cat_lbl)

		var name_lbl := Label.new()
		name_lbl.text = str(act["label"])
		name_lbl.add_theme_font_size_override("font_size", 12)
		name_lbl.clip_text = true
		CicThemeType.apply_bold(name_lbl)
		title_v.add_child(name_lbl)

		var bind_btn := Button.new()
		bind_btn.custom_minimum_size = Vector2(124.0, 28.0)
		bind_btn.focus_mode = Control.FOCUS_NONE
		bind_btn.tooltip_text = "Click, then press any key (including Numpad) to remap."
		bind_btn.pressed.connect(func() -> void: _begin_hotkey_capture(aid))
		top_row.add_child(bind_btn)
		_hotkey_btns[aid] = bind_btn

		var desc_lbl := Label.new()
		desc_lbl.text = str(act["desc"])
		desc_lbl.add_theme_font_size_override("font_size", 10)
		desc_lbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
		desc_lbl.clip_text = true
		desc_lbl.tooltip_text = str(act["desc"])
		card_v.add_child(desc_lbl)
		_hotkey_desc_lbls.append(desc_lbl)

	_hk_pager.sync_pages()

	# Control groups note (non-remapped chord reference)
	var cg_note := Label.new()
	cg_note.text = "Fleet Control Groups: 1-9 recall group · Ctrl/Cmd + 1-9 assign group · Alt + 1-9 clear group · Esc opens Game Menu."
	cg_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cg_note.add_theme_font_size_override("font_size", 11)
	cg_note.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	_hotkeys_page.add_child(cg_note)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", 10)
	vb.add_child(foot)
	var reset_hk_btn := Button.new()
	reset_hk_btn.text = "Reset Hotkeys"
	reset_hk_btn.focus_mode = Control.FOCUS_NONE
	reset_hk_btn.pressed.connect(func() -> void:
		_set_capturing_action("")
		GameSettingsType.reset_hotkeys(true)
		refresh()
		hotkeys_changed.emit()
	)
	foot.add_child(reset_hk_btn)
	var reset_btn := Button.new()
	reset_btn.text = "Reset All Defaults"
	reset_btn.focus_mode = Control.FOCUS_NONE
	reset_btn.pressed.connect(func() -> void:
		_set_capturing_action("")
		_apply_scale(GameSettingsType.DEFAULT_TEXT_SCALE, false)
		GameSettingsType.set_chatter_callouts_enabled(GameSettingsType.DEFAULT_CHATTER_CALLOUTS, false)
		GameSettingsType.set_chatter_sfx_enabled(GameSettingsType.DEFAULT_CHATTER_SFX, false)
		var def_mode: String = GameSettingsType.set_ship_render_mode(GameSettingsType.DEFAULT_SHIP_RENDER_MODE, false)
		var def_cad: bool = (def_mode != "legacy")
		var def_mp := GameSettingsType.set_map_preset(GameSettingsType.DEFAULT_MAP_PRESET, false)
		var def_bi := GameSettingsType.set_backdrop_intensity(GameSettingsType.DEFAULT_BACKDROP_INTENSITY, false)
		var def_pal := GameSettingsType.set_ui_palette(GameSettingsType.DEFAULT_UI_PALETTE, false)
		GameSettingsType.reset_hotkeys(false)
		_apply_sfx_volume(GameSettingsType.DEFAULT_SFX_VOLUME, true)
		ship_cad_changed.emit(def_cad)
		map_preset_changed.emit(def_mp)
		backdrop_intensity_changed.emit(def_bi)
		palette_changed.emit(def_pal)
		hotkeys_changed.emit()
	)
	foot.add_child(reset_btn)
	_done_btn = Button.new()
	_done_btn.text = "Done"
	_done_btn.custom_minimum_size = Vector2(120.0, 36.0)
	_done_btn.add_theme_color_override("font_color", CicThemeType.token("good"))
	_done_btn.pressed.connect(close_modal)
	foot.add_child(_done_btn)


func set_active_tab(tab_id: String) -> void:
	_set_capturing_action("")
	_active_tab = "hotkeys" if tab_id == "hotkeys" else "display"
	if _display_page != null:
		_display_page.visible = _active_tab == "display"
	if _hotkeys_page != null:
		_hotkeys_page.visible = _active_tab == "hotkeys"
	if _active_tab == "hotkeys" and _hk_pager != null:
		_hk_pager.reset_page()
	refresh()


func _begin_hotkey_capture(action_id: String) -> void:
	if _capturing_action == action_id:
		_set_capturing_action("")
	else:
		_set_capturing_action(action_id)
	refresh()


func _apply_palette(pal_id: String, persist: bool = true) -> void:
	var clean_pal := GameSettingsType.set_ui_palette(pal_id, persist)
	_dirty_save = not persist
	refresh()
	palette_changed.emit(clean_pal)


func refresh_cic_theme() -> void:
	var prim: Color = CicThemeType.token("accent_primary")
	var sec: Color = CicThemeType.token("accent_secondary")
	var good_c: Color = CicThemeType.token("good")
	var muted: Color = CicThemeType.token("text_muted")
	var txt_main: Color = CicThemeType.token("text_main")
	if _hdr_strip != null:
		var hsb := StyleBoxFlat.new()
		hsb.bg_color = Color(prim.r * 0.30, prim.g * 0.30, prim.b * 0.30, 0.38)
		hsb.border_color = Color(prim.r, prim.g, prim.b, 0.42)
		hsb.border_width_bottom = 1
		hsb.corner_radius_top_left = 3
		hsb.corner_radius_top_right = 3
		hsb.content_margin_left = 10.0
		hsb.content_margin_right = 10.0
		hsb.content_margin_top = 6.0
		hsb.content_margin_bottom = 6.0
		_hdr_strip.add_theme_stylebox_override("panel", hsb)
	if _title_lbl != null:
		_title_lbl.add_theme_color_override("font_color", prim)
	if _palette_hdr_lbl != null:
		_palette_hdr_lbl.add_theme_color_override("font_color", prim)
	if _scale_hdr_lbl != null:
		_scale_hdr_lbl.add_theme_color_override("font_color", prim)
	if _audio_hdr_lbl != null:
		_audio_hdr_lbl.add_theme_color_override("font_color", prim)
	for cl in _hotkey_cat_lbls:
		if cl != null:
			cl.add_theme_color_override("font_color", prim)
	for dl in _hotkey_desc_lbls:
		if dl != null:
			dl.add_theme_color_override("font_color", muted)
	var card_sb := StyleBoxFlat.new()
	card_sb.bg_color = CicThemeType.token("bg_elevated")
	card_sb.border_color = CicThemeType.token("border_main")
	card_sb.border_width_left = 2
	card_sb.border_width_top = 1
	card_sb.border_width_right = 1
	card_sb.border_width_bottom = 1
	card_sb.set_corner_radius_all(3)
	card_sb.content_margin_left = 10.0
	card_sb.content_margin_right = 10.0
	card_sb.content_margin_top = 7.0
	card_sb.content_margin_bottom = 7.0
	for hc in _hotkey_cards:
		if hc != null:
			hc.add_theme_stylebox_override("panel", card_sb)
	if _capturing_action != "" and _hotkey_card_by_aid.has(_capturing_action):
		var cap_card: PanelContainer = _hotkey_card_by_aid[_capturing_action]
		if cap_card != null:
			var cap_sb := StyleBoxFlat.new()
			cap_sb.bg_color = CicThemeType.token("bg_elevated")
			cap_sb.border_color = sec
			cap_sb.border_width_left = 3
			cap_sb.border_width_top = 1
			cap_sb.border_width_right = 1
			cap_sb.border_width_bottom = 1
			cap_sb.set_corner_radius_all(3)
			cap_sb.content_margin_left = 10.0
			cap_sb.content_margin_right = 10.0
			cap_sb.content_margin_top = 7.0
			cap_sb.content_margin_bottom = 7.0
			cap_sb.shadow_color = Color(sec.r, sec.g, sec.b, 0.28)
			cap_sb.shadow_size = 5
			cap_sb.shadow_offset = Vector2.ZERO
			cap_card.add_theme_stylebox_override("panel", cap_sb)
	if _tab_display_btn != null:
		var d_act := _active_tab == "display"
		_tab_display_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", d_act))
		_tab_display_btn.add_theme_color_override("font_color", prim if d_act else txt_main)
	if _tab_hotkeys_btn != null:
		var h_act := _active_tab == "hotkeys"
		_tab_hotkeys_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", h_act))
		_tab_hotkeys_btn.add_theme_color_override("font_color", prim if h_act else txt_main)
	if pct_lbl != null:
		pct_lbl.add_theme_color_override("font_color", sec)
	if sfx_pct_lbl != null:
		sfx_pct_lbl.add_theme_color_override("font_color", sec)
	if palette_desc_lbl != null:
		palette_desc_lbl.add_theme_color_override("font_color", muted)
	if _done_btn != null:
		_done_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
		_done_btn.add_theme_color_override("font_color", good_c)
	if _main_card != null:
		_main_card.refresh_cic_theme()
	if _prev_card != null:
		_prev_card.refresh_cic_theme()
	if preview_box != null:
		var h_prim := CicThemeType.hex_token("accent_primary")
		var h_sec := CicThemeType.hex_token("accent_secondary")
		preview_box.text = "[color=%s][b]LIVE CIC PREVIEW — HMS Fearless (Star Knight CA) · %s[/b][/color]\nBuShips Drydock: 100%% hull integrity · Missiles 2400 · Spares 360\n[color=%s]Tip: Palette and text scale apply immediately across every screen and save automatically.[/color]" % [
			h_prim, CicThemeType.palette_label(), h_sec]


func _apply_scale(sc: float, persist: bool = true) -> void:
	var clamped := GameSettingsType.set_text_scale(sc, persist)
	_dirty_save = not persist
	refresh()
	scale_changed.emit(clamped)


func _apply_sfx_volume(vol: float, persist: bool = true) -> void:
	var clamped := GameSettingsType.set_sfx_volume(vol, persist)
	_dirty_save = not persist
	refresh()
	sfx_volume_changed.emit(clamped)


func audition_sound(kind: String) -> AudioStreamWAV:
	var clip: AudioStreamWAV
	if _audition_streams.has(kind):
		clip = _audition_streams[kind] as AudioStreamWAV
	else:
		clip = TacticalAudioType.synth_clip(kind)
		_audition_streams[kind] = clip
	if clip == null:
		return null
	if _audition_player == null:
		_audition_player = AudioStreamPlayer.new()
		add_child(_audition_player)
	var vol := GameSettingsType.sfx_volume()
	if is_inside_tree() and vol > 0.005:
		var base_g := float(TacticalAudioType.BASE_GAINS.get(kind, 0.65))
		var gain := clampf(base_g * vol, 0.01, 0.96)
		_audition_player.stop()
		_audition_player.stream = clip
		_audition_player.volume_db = linear_to_db(gain)
		_audition_player.pitch_scale = 1.0
		_audition_player.play()
	return clip


func open_modal(initial_tab: String = "") -> void:
	_set_capturing_action("")
	if initial_tab != "":
		_active_tab = "hotkeys" if initial_tab == "hotkeys" else "display"
	if _display_page != null:
		_display_page.visible = _active_tab == "display"
	if _hotkeys_page != null:
		_hotkeys_page.visible = _active_tab == "hotkeys"
	if _active_tab == "hotkeys" and _hk_pager != null:
		_hk_pager.reset_page()
	visible = true
	_sync_open_count()
	refresh()


func close_modal() -> void:
	_set_capturing_action("")
	_dragging_slider = false
	_dragging_sfx_slider = false
	if _audition_player != null and _audition_player.playing:
		_audition_player.stop()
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
	if sfx_slider != null and sfx_pct_lbl != null:
		var svol := GameSettingsType.sfx_volume()
		var spct := roundi(svol * 100.0)
		sfx_slider.value = float(spct)
		sfx_pct_lbl.text = "%d%%" % spct
	if chatter_callouts_check != null:
		chatter_callouts_check.set_pressed_no_signal(GameSettingsType.chatter_callouts_enabled())
	if chatter_sfx_check != null:
		chatter_sfx_check.set_pressed_no_signal(GameSettingsType.chatter_sfx_enabled())
	var cur_sm: String = GameSettingsType.ship_render_mode()
	for smid in ship_mode_btns.keys():
		var sb: Button = ship_mode_btns[smid]
		var is_sm_sel: bool = str(smid) == cur_sm
		sb.modulate = CicThemeType.token("good") if is_sm_sel else Color(0.84, 0.88, 0.92)
	var cur_mp := GameSettingsType.map_preset()
	for mpid in map_preset_btns.keys():
		var mb: Button = map_preset_btns[mpid]
		mb.modulate = CicThemeType.token("good") if str(mpid) == cur_mp else Color(0.84, 0.88, 0.92)
	var cur_bi := GameSettingsType.backdrop_intensity()
	for bi_id in backdrop_intensity_btns.keys():
		var bb: Button = backdrop_intensity_btns[bi_id]
		bb.modulate = CicThemeType.token("good") if str(bi_id) == cur_bi else Color(0.84, 0.88, 0.92)
	var cur_pal := GameSettingsType.ui_palette()
	for pal_id in palette_btns.keys():
		var pb: Button = palette_btns[pal_id]
		var is_sel := str(pal_id) == cur_pal
		pb.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", is_sel, str(pal_id)))
		pb.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", is_sel, str(pal_id)))
		pb.add_theme_color_override("font_color", CicThemeType.token("accent_primary", str(pal_id)) if is_sel else CicThemeType.token("text_main", str(pal_id)))
	if palette_desc_lbl != null:
		palette_desc_lbl.text = "Active Palette: %s — %s" % [CicThemeType.palette_label(cur_pal), CicThemeType.palette_subtitle(cur_pal)]

	# Refresh hotkey binding buttons
	var prim: Color = CicThemeType.token("accent_primary")
	var sec: Color = CicThemeType.token("accent_secondary")
	var txt_main: Color = CicThemeType.token("text_main")
	for aid in _hotkey_btns.keys():
		var hbtn: Button = _hotkey_btns[aid]
		if _capturing_action == str(aid):
			hbtn.text = "Press key..."
			hbtn.add_theme_color_override("font_color", sec)
			hbtn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", true))
		else:
			hbtn.text = "[ %s ]" % GameSettingsType.hotkey_label(str(aid))
			hbtn.add_theme_color_override("font_color", txt_main)
			hbtn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", false))
	if _hotkey_hint_lbl != null:
		if _capturing_action != "":
			var adef := HotkeyConfigType.action_def(_capturing_action)
			_hotkey_hint_lbl.text = "Listening for '%s' — press ANY key (including Numpad 0-9, +, -, *, /, Enter) or Esc to cancel." % str(adef.get("label", _capturing_action))
			_hotkey_hint_lbl.add_theme_color_override("font_color", sec)
		else:
			_hotkey_hint_lbl.text = "Click any binding to remap. Supports all keyboard keys including NUMPAD (0-9, +, -, *, /, Enter). Same-scope conflicts swap automatically."
			_hotkey_hint_lbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))

	refresh_cic_theme()
	updating_ui = false


func _input(event: InputEvent) -> void:
	if not visible or _capturing_action == "":
		return
	if event is InputEventKey:
		var kev: InputEventKey = event
		if kev.pressed and not kev.echo:
			var code: int = kev.keycode if kev.keycode != KEY_NONE else kev.physical_keycode
			if code == KEY_ESCAPE:
				_set_capturing_action("")
				refresh()
			elif HotkeyConfigType.is_key_remappable(code):
				GameSettingsType.set_hotkey(_capturing_action, code, true)
				_set_capturing_action("")
				refresh()
				hotkeys_changed.emit()
			else:
				if _hotkey_hint_lbl != null:
					_hotkey_hint_lbl.text = "Modifier-only keys cannot be bound alone. Press another key (Numpad OK) or Esc to cancel."
					_hotkey_hint_lbl.add_theme_color_override("font_color", CicThemeType.token("alert"))
		get_viewport().set_input_as_handled()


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
			if _capturing_action != "":
				_set_capturing_action("")
				refresh()
			else:
				close_modal()
		get_viewport().set_input_as_handled()
