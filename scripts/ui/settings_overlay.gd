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
const MusicManagerType = preload("res://scripts/audio/music_manager.gd")
const CicPagedListType = preload("res://scripts/ui/cic_paged_list.gd")

signal scale_changed(new_scale: float)
signal sfx_volume_changed(new_vol: float)
signal audio_volumes_changed()
signal map_preset_changed(new_preset: String)
signal backdrop_intensity_changed(new_mode: String)
signal ship_cad_changed(enabled: bool)
signal palette_changed(new_palette: String)
signal colorblind_changed(new_mode: String)
signal radio_subtitles_changed(enabled: bool)
signal hotkeys_changed()
signal auto_pause_changed()
signal tactical_flow_changed(new_mode: String)
signal video_settings_changed()
signal export_debug_replay_requested()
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
var _tab_video_btn: Button
var _tab_audio_btn: Button
var _tab_autopause_btn: Button
var _tab_hotkeys_btn: Button
var _display_page: VBoxContainer
var _video_page: VBoxContainer
var _audio_page: VBoxContainer
var _autopause_page: VBoxContainer
var _hotkeys_page: VBoxContainer
var _video_hdr_lbl: Label
var _cam_hdr_lbl: Label
var _window_mode_btns: Dictionary = {}
var _vsync_check: CheckBox
var _max_fps_btns: Dictionary = {}
var _msaa_btns: Dictionary = {}
var _hdr_bloom_check: CheckBox
var _edge_scroll_check: CheckBox
var _invert_wheel_check: CheckBox
var _pan_speed_slider: HSlider
var _pan_speed_lbl: Label
var _zoom_speed_slider: HSlider
var _zoom_speed_lbl: Label
var _screen_shake_check: CheckBox
var _reduce_flashes_check: CheckBox
var _ap_hdr_lbl: Label
var _ap_checks: Dictionary = {}
var _flow_mode_btns: Dictionary = {}
var _ap_cards: Array[PanelContainer] = []
var _ap_desc_lbls: Array[Label] = []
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
var master_slider: HSlider
var master_pct_lbl: Label
var music_slider: HSlider
var music_pct_lbl: Label
var sfx_slider: HSlider
var sfx_pct_lbl: Label
var chatter_slider: HSlider
var chatter_pct_lbl: Label
var chatter_callouts_check: CheckBox
var chatter_sfx_check: CheckBox
var chatter_subtitles_check: CheckBox
var music_stingers_check: CheckBox
var zoom_meter_check: CheckBox
var _music_mgr: MusicManagerType = null
var _music_hdr_lbl: Label
var _np_card: MilspecPanelType
var _np_title_lbl: Label
var _np_ctx_lbl: Label
var _np_time_lbl: Label
var _np_progress: ProgressBar
var _np_prev_btn: Button
var _np_play_btn: Button
var _np_next_btn: Button
var _np_ctx_mode_btn: Button
var _np_loop_btn: Button
var _playlist_pager: CicPagedListType
var _playlist_cards: Dictionary = {}
var _playlist_built_count: int = -1
var _np_time_accum: float = 0.0
var ship_cad_check: CheckBox = null
var ship_mode_btns: Dictionary = {}
var map_preset_btns: Dictionary = {}
var backdrop_intensity_btns: Dictionary = {}
var colorblind_btns: Dictionary = {}
var palette_btns: Dictionary = {}
var palette_desc_lbl: Label
var _hdr_strip: PanelContainer = null
var _title_lbl: Label
var _palette_hdr_lbl: Label
var _scale_hdr_lbl: Label = null
var _audio_hdr_lbl: Label
var _done_btn: Button
var _export_replay_btn: Button
var _export_replay_status_lbl: Label
var _main_card: MilspecPanelType
var _prev_card: MilspecPanelType
var audition_btns: Dictionary = {}
var stinger_audition_btns: Dictionary = {}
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

	_main_card = MilspecPanelType.new(false, true, 18.0, 14.0)
	_main_card.custom_minimum_size = Vector2(860.0, 0.0)
	center.add_child(_main_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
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

	# Build 141 / Build 337: Top 3-tab settings bar (Display | Audio & Music | Hotkeys).
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	vb.add_child(tab_row)
	_tab_display_btn = Button.new()
	_tab_display_btn.text = "Display"
	_tab_display_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_display_btn.custom_minimum_size = Vector2(0.0, 30.0)
	_tab_display_btn.focus_mode = Control.FOCUS_NONE
	_tab_display_btn.pressed.connect(func() -> void: set_active_tab("display"))
	tab_row.add_child(_tab_display_btn)

	_tab_video_btn = Button.new()
	_tab_video_btn.text = "Video & Camera"
	_tab_video_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_video_btn.custom_minimum_size = Vector2(0.0, 30.0)
	_tab_video_btn.focus_mode = Control.FOCUS_NONE
	_tab_video_btn.pressed.connect(func() -> void: set_active_tab("video"))
	tab_row.add_child(_tab_video_btn)

	_tab_audio_btn = Button.new()
	_tab_audio_btn.text = "Audio & Music"
	_tab_audio_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_audio_btn.custom_minimum_size = Vector2(0.0, 30.0)
	_tab_audio_btn.focus_mode = Control.FOCUS_NONE
	_tab_audio_btn.pressed.connect(func() -> void: set_active_tab("audio"))
	tab_row.add_child(_tab_audio_btn)

	_tab_autopause_btn = Button.new()
	_tab_autopause_btn.text = "Auto-Pause"
	_tab_autopause_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_autopause_btn.custom_minimum_size = Vector2(0.0, 30.0)
	_tab_autopause_btn.focus_mode = Control.FOCUS_NONE
	_tab_autopause_btn.pressed.connect(func() -> void: set_active_tab("autopause"))
	tab_row.add_child(_tab_autopause_btn)

	_tab_hotkeys_btn = Button.new()
	_tab_hotkeys_btn.text = "Hotkeys & Keybindings"
	_tab_hotkeys_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_hotkeys_btn.custom_minimum_size = Vector2(0.0, 30.0)
	_tab_hotkeys_btn.focus_mode = Control.FOCUS_NONE
	_tab_hotkeys_btn.pressed.connect(func() -> void: set_active_tab("hotkeys"))
	tab_row.add_child(_tab_hotkeys_btn)

	vb.add_child(HSeparator.new())

	# --- Page 1: Display ---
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

	var ship_mode_row := HBoxContainer.new()
	ship_mode_row.add_theme_constant_override("separation", 6)
	_display_page.add_child(ship_mode_row)
	var sm_lbl := Label.new()
	sm_lbl.text = "Tactical Graphics:"
	sm_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.92))
	ship_mode_row.add_child(sm_lbl)
	for sm_spec in [
		{"id": "cad", "label": "Vector (CAD)", "tip": "Faction-distinct multi-layer holographic CAD vector hulls, vector ordnance, and tactical terrain contours."},
		{"id": "sprite", "label": "Sprites", "tip": "Top-down painted 1024px sprites for hulls, missiles, pods, and terrain."},
		{"id": "roll3d", "label": "3D Warships", "tip": "Real-time 3D warships that physically roll with wedges and turns, with 3D battle damage, stern plumes, and impeller wedges (default)."},
		{"id": "legacy", "label": "Legacy", "tip": "Classic flat dumbbell silhouettes, vector ordnance, and tactical terrain contours."},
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

	var zm_row := HBoxContainer.new()
	zm_row.add_theme_constant_override("separation", 8)
	_display_page.add_child(zm_row)
	zoom_meter_check = CheckBox.new()
	zoom_meter_check.text = "Show Tactical Zoom Meter (0–100 scale with Icons/Groups threshold marks)"
	zoom_meter_check.tooltip_text = "Displays a compact vertical 0–100 zoom gauge on the left side of the tactical map showing camera zoom and LOD icon/group transition points."
	zoom_meter_check.toggled.connect(func(pressed: bool) -> void:
		if updating_ui:
			return
		GameSettingsType.set_show_zoom_meter(pressed, true)
		map_preset_changed.emit(GameSettingsType.map_preset())
	)
	zm_row.add_child(zoom_meter_check)

	var cb_row := HBoxContainer.new()
	cb_row.add_theme_constant_override("separation", 6)
	_display_page.add_child(cb_row)
	var cb_lbl := Label.new()
	cb_lbl.text = "Colorblind Mode:"
	cb_lbl.custom_minimum_size = Vector2(148.0, 0.0)
	cb_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.92))
	cb_row.add_child(cb_lbl)
	for cb_spec in [
		{"id": "off", "label": "Off", "tip": "Standard tactical and CIC palette colors."},
		{"id": "deuteranopia", "label": "Deuteranopia", "tip": "Red-green (green-weak) safe: vivid sky-blue friendlies vs. bright amber-orange hostiles."},
		{"id": "protanopia", "label": "Protanopia", "tip": "Red-green (red-weak) safe: high-contrast azure friendlies vs. vivid gold-orange hostiles."},
		{"id": "tritanopia", "label": "Tritanopia", "tip": "Blue-yellow safe: crisp turquoise-teal friendlies vs. vivid crimson-magenta hostiles."},
	]:
		var cbd: Dictionary = cb_spec
		var cbid: String = str(cbd["id"])
		var cbbtn := Button.new()
		cbbtn.text = str(cbd["label"])
		cbbtn.tooltip_text = str(cbd["tip"])
		cbbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbbtn.pressed.connect(func() -> void:
			if updating_ui:
				return
			var next_cb: String = GameSettingsType.set_colorblind_mode(cbid, true)
			refresh_cic_theme()
			refresh()
			colorblind_changed.emit(next_cb)
		)
		cb_row.add_child(cbbtn)
		colorblind_btns[cbid] = cbbtn

	# --- Page 1B: Video & Camera (Packet 02 / Build 395) ---
	_video_page = VBoxContainer.new()
	_video_page.add_theme_constant_override("separation", 10)
	_video_page.visible = false
	vb.add_child(_video_page)

	_video_hdr_lbl = Label.new()
	_video_hdr_lbl.text = "VIDEO & PERFORMANCE"
	_video_hdr_lbl.add_theme_font_size_override("font_size", 13)
	_video_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	CicThemeType.apply_bold(_video_hdr_lbl)
	_video_page.add_child(_video_hdr_lbl)

	var wm_row := HBoxContainer.new()
	wm_row.add_theme_constant_override("separation", 6)
	_video_page.add_child(wm_row)
	var wm_lbl := Label.new()
	wm_lbl.text = "Window Mode:"
	wm_lbl.custom_minimum_size = Vector2(148.0, 0.0)
	wm_row.add_child(wm_lbl)
	for wm_spec in [
		{"id": "windowed", "label": "Windowed"},
		{"id": "borderless", "label": "Borderless Fullscreen"},
		{"id": "fullscreen", "label": "Fullscreen"},
	]:
		var wmd: Dictionary = wm_spec
		var wmid: String = str(wmd["id"])
		var wbtn := Button.new()
		wbtn.text = str(wmd["label"])
		wbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wbtn.pressed.connect(func() -> void:
			if updating_ui:
				return
			GameSettingsType.set_window_mode(wmid, true)
			video_settings_changed.emit()
			refresh()
		)
		wm_row.add_child(wbtn)
		_window_mode_btns[wmid] = wbtn

	var vs_row := HBoxContainer.new()
	vs_row.add_theme_constant_override("separation", 10)
	_video_page.add_child(vs_row)
	_vsync_check = CheckBox.new()
	_vsync_check.text = "Vertical Sync (VSync)"
	_vsync_check.custom_minimum_size = Vector2(210.0, 0.0)
	_vsync_check.toggled.connect(func(pressed: bool) -> void:
		if updating_ui:
			return
		GameSettingsType.set_vsync_enabled(pressed, true)
		video_settings_changed.emit()
		refresh()
	)
	vs_row.add_child(_vsync_check)
	var fps_lbl := Label.new()
	fps_lbl.text = "Max FPS:"
	vs_row.add_child(fps_lbl)
	for fps_spec in [
		{"id": 0, "label": "Unlimited"},
		{"id": 30, "label": "30"},
		{"id": 60, "label": "60"},
		{"id": 120, "label": "120"},
	]:
		var fd: Dictionary = fps_spec
		var fval: int = int(fd["id"])
		var fbtn := Button.new()
		fbtn.text = str(fd["label"])
		fbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fbtn.pressed.connect(func() -> void:
			if updating_ui:
				return
			GameSettingsType.set_max_fps(fval, true)
			video_settings_changed.emit()
			refresh()
		)
		vs_row.add_child(fbtn)
		_max_fps_btns[fval] = fbtn

	var msaa_row := HBoxContainer.new()
	msaa_row.add_theme_constant_override("separation", 6)
	_video_page.add_child(msaa_row)
	var msaa_lbl := Label.new()
	msaa_lbl.text = "3D Ship MSAA:"
	msaa_lbl.custom_minimum_size = Vector2(148.0, 0.0)
	msaa_row.add_child(msaa_lbl)
	for ms_spec in [
		{"id": 0, "label": "Off (Fastest)"},
		{"id": 2, "label": "2× Balanced"},
		{"id": 4, "label": "4× Sharp (Default)"},
	]:
		var msd: Dictionary = ms_spec
		var mval: int = int(msd["id"])
		var mbtn := Button.new()
		mbtn.text = str(msd["label"])
		mbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mbtn.pressed.connect(func() -> void:
			if updating_ui:
				return
			GameSettingsType.set_msaa_3d(mval, true)
			video_settings_changed.emit()
			refresh()
		)
		msaa_row.add_child(mbtn)
		_msaa_btns[mval] = mbtn

	_hdr_bloom_check = CheckBox.new()
	_hdr_bloom_check.text = "HDR 2D / Neon Glow (Off = Faster 1080p SDR)"
	_hdr_bloom_check.tooltip_text = "Optional HDR 2D bloom & neon glow pass. Leaving this OFF (default) keeps 1080p SDR crisp and saves ~6 ms GPU and ~500 MB RAM on Apple Silicon M3."
	_hdr_bloom_check.toggled.connect(func(pressed: bool) -> void:
		if updating_ui:
			return
		GameSettingsType.set_hdr_bloom_enabled(pressed, true)
		video_settings_changed.emit()
		refresh()
	)
	_video_page.add_child(_hdr_bloom_check)

	_video_page.add_child(HSeparator.new())

	_cam_hdr_lbl = Label.new()
	_cam_hdr_lbl.text = "CAMERA & ACCESSIBILITY COMFORT"
	_cam_hdr_lbl.add_theme_font_size_override("font_size", 13)
	_cam_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	CicThemeType.apply_bold(_cam_hdr_lbl)
	_video_page.add_child(_cam_hdr_lbl)

	var cam_chk_row := HBoxContainer.new()
	cam_chk_row.add_theme_constant_override("separation", 18)
	_video_page.add_child(cam_chk_row)
	_edge_scroll_check = CheckBox.new()
	_edge_scroll_check.text = "Edge Scrolling (pan near viewport borders)"
	_edge_scroll_check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edge_scroll_check.toggled.connect(func(pressed: bool) -> void:
		if updating_ui:
			return
		GameSettingsType.set_edge_scroll_enabled(pressed, true)
		refresh()
	)
	cam_chk_row.add_child(_edge_scroll_check)
	_invert_wheel_check = CheckBox.new()
	_invert_wheel_check.text = "Invert Zoom Wheel Direction"
	_invert_wheel_check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_invert_wheel_check.toggled.connect(func(pressed: bool) -> void:
		if updating_ui:
			return
		GameSettingsType.set_invert_zoom_wheel(pressed, true)
		refresh()
	)
	cam_chk_row.add_child(_invert_wheel_check)

	var pan_row := HBoxContainer.new()
	pan_row.add_theme_constant_override("separation", 10)
	_video_page.add_child(pan_row)
	var pan_lbl := Label.new()
	pan_lbl.text = "Camera Pan Speed:"
	pan_lbl.custom_minimum_size = Vector2(158.0, 0.0)
	pan_row.add_child(pan_lbl)
	_pan_speed_slider = HSlider.new()
	_pan_speed_slider.min_value = 50.0
	_pan_speed_slider.max_value = 200.0
	_pan_speed_slider.step = 10.0
	_pan_speed_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pan_speed_slider.value_changed.connect(func(v: float) -> void:
		if updating_ui:
			return
		GameSettingsType.set_camera_pan_speed(v / 100.0, true)
		if _pan_speed_lbl != null:
			_pan_speed_lbl.text = "%d%%" % roundi(v)
	)
	pan_row.add_child(_pan_speed_slider)
	_pan_speed_lbl = Label.new()
	_pan_speed_lbl.custom_minimum_size = Vector2(54.0, 0.0)
	_pan_speed_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	CicThemeType.apply_bold(_pan_speed_lbl)
	pan_row.add_child(_pan_speed_lbl)

	var zoom_row := HBoxContainer.new()
	zoom_row.add_theme_constant_override("separation", 10)
	_video_page.add_child(zoom_row)
	var zoom_lbl := Label.new()
	zoom_lbl.text = "Camera Zoom Speed:"
	zoom_lbl.custom_minimum_size = Vector2(158.0, 0.0)
	zoom_row.add_child(zoom_lbl)
	_zoom_speed_slider = HSlider.new()
	_zoom_speed_slider.min_value = 50.0
	_zoom_speed_slider.max_value = 200.0
	_zoom_speed_slider.step = 10.0
	_zoom_speed_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zoom_speed_slider.value_changed.connect(func(v: float) -> void:
		if updating_ui:
			return
		GameSettingsType.set_camera_zoom_speed(v / 100.0, true)
		if _zoom_speed_lbl != null:
			_zoom_speed_lbl.text = "%d%%" % roundi(v)
	)
	zoom_row.add_child(_zoom_speed_slider)
	_zoom_speed_lbl = Label.new()
	_zoom_speed_lbl.custom_minimum_size = Vector2(54.0, 0.0)
	_zoom_speed_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	CicThemeType.apply_bold(_zoom_speed_lbl)
	zoom_row.add_child(_zoom_speed_lbl)

	var comf_row := HBoxContainer.new()
	comf_row.add_theme_constant_override("separation", 18)
	_video_page.add_child(comf_row)
	_screen_shake_check = CheckBox.new()
	_screen_shake_check.text = "Camera Screen Shake"
	_screen_shake_check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_screen_shake_check.toggled.connect(func(pressed: bool) -> void:
		if updating_ui:
			return
		GameSettingsType.set_screen_shake_enabled(pressed, true)
		refresh()
	)
	comf_row.add_child(_screen_shake_check)
	_reduce_flashes_check = CheckBox.new()
	_reduce_flashes_check.text = "Reduce Bright Flashes & Strobes"
	_reduce_flashes_check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reduce_flashes_check.toggled.connect(func(pressed: bool) -> void:
		if updating_ui:
			return
		GameSettingsType.set_reduce_flashes(pressed, true)
		refresh()
	)
	comf_row.add_child(_reduce_flashes_check)

	# --- Page 2: Audio & Music Manager (Build 337) ---
	_audio_page = VBoxContainer.new()
	_audio_page.add_theme_constant_override("separation", 8)
	_audio_page.visible = false
	vb.add_child(_audio_page)

	_audio_hdr_lbl = Label.new()
	_audio_hdr_lbl.text = "AUDIO MIXER (MASTER · MUSIC · SFX · RADIO CHATTER)"
	_audio_hdr_lbl.add_theme_font_size_override("font_size", 13)
	_audio_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	CicThemeType.apply_bold(_audio_hdr_lbl)
	_audio_page.add_child(_audio_hdr_lbl)

	var mixer_grid := GridContainer.new()
	mixer_grid.columns = 2
	mixer_grid.add_theme_constant_override("h_separation", 20)
	mixer_grid.add_theme_constant_override("v_separation", 6)
	_audio_page.add_child(mixer_grid)

	var m_pair: Dictionary = _make_volume_row("Master Volume:", "master")
	mixer_grid.add_child(m_pair["row"] as Control)
	master_slider = m_pair["slider"] as HSlider
	master_pct_lbl = m_pair["pct"] as Label

	var mu_pair: Dictionary = _make_volume_row("Music Volume:", "music")
	mixer_grid.add_child(mu_pair["row"] as Control)
	music_slider = mu_pair["slider"] as HSlider
	music_pct_lbl = mu_pair["pct"] as Label

	var s_pair: Dictionary = _make_volume_row("SFX Volume:", "sfx")
	mixer_grid.add_child(s_pair["row"] as Control)
	sfx_slider = s_pair["slider"] as HSlider
	sfx_pct_lbl = s_pair["pct"] as Label

	var c_pair: Dictionary = _make_volume_row("Radio Chatter:", "chatter")
	mixer_grid.add_child(c_pair["row"] as Control)
	chatter_slider = c_pair["slider"] as HSlider
	chatter_pct_lbl = c_pair["pct"] as Label

	var aud_chat_row := HBoxContainer.new()
	aud_chat_row.add_theme_constant_override("separation", 8)
	_audio_page.add_child(aud_chat_row)
	chatter_callouts_check = CheckBox.new()
	chatter_callouts_check.text = "Floating Callouts"
	chatter_callouts_check.add_theme_font_size_override("font_size", 11)
	chatter_callouts_check.tooltip_text = "Show brief radio speech pills above speaking ships during battle."
	chatter_callouts_check.toggled.connect(func(on: bool) -> void:
		if updating_ui:
			return
		GameSettingsType.set_chatter_callouts_enabled(on, true)
	)
	aud_chat_row.add_child(chatter_callouts_check)
	chatter_sfx_check = CheckBox.new()
	chatter_sfx_check.text = "Radio Voice/Cues"
	chatter_sfx_check.add_theme_font_size_override("font_size", 11)
	chatter_sfx_check.tooltip_text = "Play CIC VHF radio chatter clips, severity cues, and bridge alerts."
	chatter_sfx_check.toggled.connect(func(on: bool) -> void:
		if updating_ui:
			return
		GameSettingsType.set_chatter_sfx_enabled(on, true)
		audio_volumes_changed.emit()
	)
	aud_chat_row.add_child(chatter_sfx_check)
	chatter_subtitles_check = CheckBox.new()
	chatter_subtitles_check.text = "Radio Subtitles"
	chatter_subtitles_check.add_theme_font_size_override("font_size", 11)
	chatter_subtitles_check.tooltip_text = "Show a high-contrast live radio subtitle bar at the bottom of the tactical view."
	chatter_subtitles_check.toggled.connect(func(on: bool) -> void:
		if updating_ui:
			return
		GameSettingsType.set_radio_subtitles_enabled(on, true)
		radio_subtitles_changed.emit(on)
	)
	aud_chat_row.add_child(chatter_subtitles_check)
	var sp_aud := Control.new()
	sp_aud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aud_chat_row.add_child(sp_aud)
	var aud_lbl := Label.new()
	aud_lbl.text = "Audition:"
	aud_lbl.add_theme_font_size_override("font_size", 11)
	aud_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.92))
	aud_chat_row.add_child(aud_lbl)
	for spec_item in [
		{"kind": "beam_graser", "label": "Graser"},
		{"kind": "missile_launch", "label": "Missile"},
		{"kind": "pd_chatter", "label": "PD"},
		{"kind": "comms_warning", "label": "Radio"},
		{"kind": "ship_explode", "label": "Blast"},
	]:
		var spec_d: Dictionary = spec_item
		var akind := str(spec_d["kind"])
		var abtn := Button.new()
		abtn.text = str(spec_d["label"])
		abtn.custom_minimum_size = Vector2(0.0, 24.0)
		abtn.add_theme_font_size_override("font_size", 11)
		abtn.pressed.connect(func() -> void: audition_sound(akind))
		aud_chat_row.add_child(abtn)
		audition_btns[akind] = abtn

	# Build 389: Musical stingers toggle + individual audition buttons for review/critique
	var stinger_row := HBoxContainer.new()
	stinger_row.add_theme_constant_override("separation", 6)
	_audio_page.add_child(stinger_row)
	music_stingers_check = CheckBox.new()
	music_stingers_check.text = "Battle Stingers"
	music_stingers_check.add_theme_font_size_override("font_size", 11)
	music_stingers_check.tooltip_text = "Play symphonic orchestral stingers on major battle events (Friendly Cap Loss alternates between 2 variants)."
	music_stingers_check.toggled.connect(func(on: bool) -> void:
		if updating_ui:
			return
		GameSettingsType.set_music_stingers_enabled(on, true)
	)
	stinger_row.add_child(music_stingers_check)
	var sp_stg := Control.new()
	sp_stg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stinger_row.add_child(sp_stg)
	var stg_lbl := Label.new()
	stg_lbl.text = "Stingers:"
	stg_lbl.add_theme_font_size_override("font_size", 11)
	stg_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.92))
	stinger_row.add_child(stg_lbl)
	for stg_spec in [
		{"kind": "first_salvo", "label": "First Salvo"},
		{"kind": "capital_loss_friendly", "label": "Cap Lost"},
		{"kind": "capital_loss_hostile", "label": "Cap Kill"},
		{"kind": "enemy_surrender", "label": "Surrender"},
		{"kind": "battle_victory", "label": "Victory"},
		{"kind": "battle_defeat", "label": "Defeat"},
	]:
		var sd: Dictionary = stg_spec
		var skind: String = str(sd["kind"])
		var sbtn := Button.new()
		sbtn.text = str(sd["label"])
		sbtn.custom_minimum_size = Vector2(0.0, 24.0)
		sbtn.add_theme_font_size_override("font_size", 11)
		sbtn.tooltip_text = "Audition the '%s' musical stinger" % str(sd["label"])
		sbtn.pressed.connect(func() -> void:
			if _music_mgr != null:
				_music_mgr.play_stinger(skind, 1.0, true)
		)
		stinger_row.add_child(sbtn)
		stinger_audition_btns[skind] = sbtn

	var stinger_4x_row := HBoxContainer.new()
	stinger_4x_row.add_theme_constant_override("separation", 6)
	_audio_page.add_child(stinger_4x_row)
	var stg4_lbl := Label.new()
	stg4_lbl.text = "4X Stingers:"
	stg4_lbl.add_theme_font_size_override("font_size", 11)
	stg4_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.92))
	stinger_4x_row.add_child(stg4_lbl)
	for stg4_spec in [
		{"kind": "war_declared", "label": "War"},
		{"kind": "peace_treaty", "label": "Peace"},
		{"kind": "tech_breakthrough", "label": "Tech"},
		{"kind": "capital_commissioned", "label": "Keel"},
		{"kind": "system_captured_lost", "label": "System"},
	]:
		var sd4: Dictionary = stg4_spec
		var skind4: String = str(sd4["kind"])
		var sbtn4 := Button.new()
		sbtn4.text = str(sd4["label"])
		sbtn4.custom_minimum_size = Vector2(0.0, 24.0)
		sbtn4.add_theme_font_size_override("font_size", 11)
		sbtn4.tooltip_text = "Audition the '%s' 4X orchestral stinger" % str(sd4["label"])
		sbtn4.pressed.connect(func() -> void:
			if _music_mgr != null:
				_music_mgr.play_stinger(skind4, 1.0, true)
		)
		stinger_4x_row.add_child(sbtn4)
		stinger_audition_btns[skind4] = sbtn4

	_audio_page.add_child(HSeparator.new())

	var mu_hdr_row := HBoxContainer.new()
	mu_hdr_row.add_theme_constant_override("separation", 8)
	_audio_page.add_child(mu_hdr_row)
	_music_hdr_lbl = Label.new()
	_music_hdr_lbl.text = "ADMIRALTY SOUNDTRACK — MUSIC MANAGER"
	_music_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_music_hdr_lbl.add_theme_font_size_override("font_size", 13)
	_music_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	CicThemeType.apply_bold(_music_hdr_lbl)
	mu_hdr_row.add_child(_music_hdr_lbl)

	# Now Playing console (Stellaris-style)
	_np_card = MilspecPanelType.new(true, false, 12.0, 8.0)
	_np_card.bracket_length = 6.0
	_audio_page.add_child(_np_card)
	var np_vb := VBoxContainer.new()
	np_vb.add_theme_constant_override("separation", 5)
	_np_card.add_child(np_vb)
	var np_top := HBoxContainer.new()
	np_top.add_theme_constant_override("separation", 8)
	np_vb.add_child(np_top)
	var np_tag := Label.new()
	np_tag.text = "NOW PLAYING:"
	np_tag.add_theme_font_size_override("font_size", 11)
	np_tag.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	CicThemeType.apply_bold(np_tag)
	np_top.add_child(np_tag)
	_np_title_lbl = Label.new()
	_np_title_lbl.text = "No Track Loaded"
	_np_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_np_title_lbl.clip_text = true
	_np_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_np_title_lbl.add_theme_font_size_override("font_size", 14)
	CicThemeType.apply_bold(_np_title_lbl)
	np_top.add_child(_np_title_lbl)
	_np_ctx_lbl = Label.new()
	_np_ctx_lbl.text = "INTRO"
	_np_ctx_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_bold(_np_ctx_lbl)
	np_top.add_child(_np_ctx_lbl)
	_np_time_lbl = Label.new()
	_np_time_lbl.text = "0:00 / 0:00"
	_np_time_lbl.custom_minimum_size = Vector2(82.0, 0.0)
	_np_time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_np_time_lbl.add_theme_font_size_override("font_size", 11)
	_np_time_lbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	np_top.add_child(_np_time_lbl)

	_np_progress = ProgressBar.new()
	_np_progress.min_value = 0.0
	_np_progress.max_value = 100.0
	_np_progress.value = 0.0
	_np_progress.show_percentage = false
	_np_progress.custom_minimum_size = Vector2(0.0, 7.0)
	np_vb.add_child(_np_progress)

	var np_ctrl := HBoxContainer.new()
	np_ctrl.add_theme_constant_override("separation", 6)
	np_vb.add_child(np_ctrl)
	_np_prev_btn = Button.new()
	_np_prev_btn.text = "⏮ Prev"
	_np_prev_btn.custom_minimum_size = Vector2(82.0, 28.0)
	_np_prev_btn.focus_mode = Control.FOCUS_NONE
	_np_prev_btn.tooltip_text = "Previous track (or restart if >4s in)."
	_np_prev_btn.pressed.connect(func() -> void:
		if _music_mgr != null:
			_music_mgr.prev_track()
	)
	np_ctrl.add_child(_np_prev_btn)
	_np_play_btn = Button.new()
	_np_play_btn.text = "⏸ Pause"
	_np_play_btn.custom_minimum_size = Vector2(96.0, 28.0)
	_np_play_btn.focus_mode = Control.FOCUS_NONE
	_np_play_btn.tooltip_text = "Play or pause soundtrack playback."
	_np_play_btn.pressed.connect(func() -> void:
		if _music_mgr != null:
			_music_mgr.toggle_play_pause()
	)
	np_ctrl.add_child(_np_play_btn)
	_np_next_btn = Button.new()
	_np_next_btn.text = "⏭ Next"
	_np_next_btn.custom_minimum_size = Vector2(82.0, 28.0)
	_np_next_btn.focus_mode = Control.FOCUS_NONE
	_np_next_btn.tooltip_text = "Crossfade to the next enabled track."
	_np_next_btn.pressed.connect(func() -> void:
		if _music_mgr != null:
			_music_mgr.next_track()
	)
	np_ctrl.add_child(_np_next_btn)
	var np_sp := Control.new()
	np_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	np_ctrl.add_child(np_sp)
	_np_ctx_mode_btn = Button.new()
	_np_ctx_mode_btn.text = "Context: Auto"
	_np_ctx_mode_btn.custom_minimum_size = Vector2(126.0, 28.0)
	_np_ctx_mode_btn.focus_mode = Control.FOCUS_NONE
	_np_ctx_mode_btn.tooltip_text = "Auto: switch smoothly between Intro, 4X Galaxy, and Battle tracks.\nAll: cycle continuously across every enabled track regardless of screen."
	_np_ctx_mode_btn.pressed.connect(func() -> void:
		var next_m: String = "all" if GameSettingsType.music_context_mode() == "auto" else "auto"
		if _music_mgr != null:
			_music_mgr.set_context_mode(next_m)
		else:
			GameSettingsType.set_music_context_mode(next_m, true)
		_refresh_music_ui()
	)
	np_ctrl.add_child(_np_ctx_mode_btn)
	_np_loop_btn = Button.new()
	_np_loop_btn.text = "Loop: Playlist"
	_np_loop_btn.custom_minimum_size = Vector2(120.0, 28.0)
	_np_loop_btn.focus_mode = Control.FOCUS_NONE
	_np_loop_btn.tooltip_text = "Toggle between looping the active playlist or gracefully looping the current track."
	_np_loop_btn.pressed.connect(func() -> void:
		var next_r: bool = not GameSettingsType.music_repeat_one()
		if _music_mgr != null:
			_music_mgr.set_repeat_one(next_r)
		else:
			GameSettingsType.set_music_repeat_one(next_r, true)
		_refresh_music_ui()
	)
	np_ctrl.add_child(_np_loop_btn)

	_playlist_pager = CicPagedListType.new(10, 2, 5)
	_playlist_pager.attach_pager_to(mu_hdr_row)
	_audio_page.add_child(_playlist_pager)

	# --- Page 3: Auto-Pause Triggers & Tactical Flow Mode (Build 367 / Build 373) ---
	_autopause_page = VBoxContainer.new()
	_autopause_page.add_theme_constant_override("separation", 7)
	_autopause_page.visible = false
	vb.add_child(_autopause_page)

	var flow_row := HBoxContainer.new()
	flow_row.add_theme_constant_override("separation", 8)
	_autopause_page.add_child(flow_row)
	var flow_lbl := Label.new()
	flow_lbl.text = "TACTICAL BATTLE FLOW:"
	flow_lbl.add_theme_font_size_override("font_size", 12)
	flow_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	CicThemeType.apply_bold(flow_lbl)
	flow_row.add_child(flow_lbl)
	for fm_spec in [
		{"id": "wego", "label": "10s WeGo (Classic)", "tip": "Classic SITS 10-second simultaneous execution cycles. Battle pauses automatically at the end of every 10s turn for orders."},
		{"id": "continuous", "label": "Continuous (Pause & Order)", "tip": "Thin auto-continue layer over the 10s engine. Battle runs continuously across cycles; press Space, click Pause, or hit an Auto-Pause trigger anytime to issue orders immediately."},
	]:
		var fmd: Dictionary = fm_spec
		var fmid: String = str(fmd["id"])
		var fm_btn := Button.new()
		fm_btn.text = str(fmd["label"])
		fm_btn.tooltip_text = str(fmd["tip"])
		fm_btn.custom_minimum_size = Vector2(0.0, 28.0)
		fm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fm_btn.focus_mode = Control.FOCUS_NONE
		fm_btn.pressed.connect(func() -> void:
			var next_fm: String = GameSettingsType.set_tactical_flow_mode(fmid, true)
			refresh()
			tactical_flow_changed.emit(next_fm)
		)
		flow_row.add_child(fm_btn)
		_flow_mode_btns[fmid] = fm_btn

	var ap_hdr_row := HBoxContainer.new()
	ap_hdr_row.add_theme_constant_override("separation", 8)
	_autopause_page.add_child(ap_hdr_row)
	_ap_hdr_lbl = Label.new()
	_ap_hdr_lbl.text = "TACTICAL AUTO-PAUSE TRIGGERS"
	_ap_hdr_lbl.add_theme_font_size_override("font_size", 13)
	_ap_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	_ap_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CicThemeType.apply_bold(_ap_hdr_lbl)
	ap_hdr_row.add_child(_ap_hdr_lbl)
	var ap_pre_lbl := Label.new()
	ap_pre_lbl.text = "Preset:"
	ap_pre_lbl.add_theme_font_size_override("font_size", 11)
	ap_pre_lbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	ap_hdr_row.add_child(ap_pre_lbl)
	for ap_preset in [
		{"label": "Default", "map": GameSettingsType.DEFAULT_AUTO_PAUSE},
		{"label": "Cautious (All On)", "map": {"new_contact": true, "incoming_salvo": true, "friendly_hull_hit": true, "ship_destroyed": true, "friendly_ammo_low": true, "surrender_demand": true, "auto_slow_1x": true}},
		{"label": "Minimal", "map": {"new_contact": false, "incoming_salvo": false, "friendly_hull_hit": false, "ship_destroyed": false, "friendly_ammo_low": false, "surrender_demand": true, "auto_slow_1x": true}},
		{"label": "All Off", "map": {"new_contact": false, "incoming_salvo": false, "friendly_hull_hit": false, "ship_destroyed": false, "friendly_ammo_low": false, "surrender_demand": false, "auto_slow_1x": false}},
	]:
		var pd: Dictionary = ap_preset
		var p_map: Dictionary = pd["map"]
		var pbtn := Button.new()
		pbtn.text = str(pd["label"])
		pbtn.custom_minimum_size = Vector2(0.0, 26.0)
		pbtn.focus_mode = Control.FOCUS_NONE
		pbtn.pressed.connect(func() -> void:
			GameSettingsType.set_auto_pause_settings(p_map, true)
			refresh()
			auto_pause_changed.emit()
		)
		ap_hdr_row.add_child(pbtn)

	var ap_grid := GridContainer.new()
	ap_grid.columns = 2
	ap_grid.add_theme_constant_override("h_separation", 10)
	ap_grid.add_theme_constant_override("v_separation", 8)
	ap_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_autopause_page.add_child(ap_grid)

	for ap_item in [
		{"key": "new_contact", "title": "New Enemy Contact", "desc": "Pause mid-cycle when a previously unseen hostile warship is detected."},
		{"key": "incoming_salvo", "title": "Incoming Missile Salvo", "desc": "Pause mid-cycle when a hostile salvo closes within danger range (40 hexes)."},
		{"key": "friendly_hull_hit", "title": "Friendly Hull Damage", "desc": "Pause mid-cycle when enemy missiles or beams penetrate a friendly hull."},
		{"key": "ship_destroyed", "title": "Ship Destroyed / Hulked", "desc": "Pause mid-cycle when a friendly ship or detected hostile warship is knocked out."},
		{"key": "friendly_ammo_low", "title": "Friendly Magazine Low", "desc": "Pause mid-cycle when a friendly missile magazine drops to 10% or empty."},
		{"key": "surrender_demand", "title": "Surrender Demand / Strike", "desc": "Pause execution when an enemy commander demands your surrender."},
		{"key": "auto_slow_1x", "title": "Auto-Drop Speed to 1x", "desc": "Automatically step execution speed down to 1x on new contacts or close salvos."},
	]:
		var ad: Dictionary = ap_item
		var akey := str(ad["key"])
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ap_grid.add_child(card)
		_ap_cards.append(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 3)
		card.add_child(cv)
		var chk := CheckBox.new()
		chk.text = str(ad["title"])
		chk.add_theme_font_size_override("font_size", 12)
		chk.focus_mode = Control.FOCUS_NONE
		CicThemeType.apply_bold(chk)
		chk.toggled.connect(func(on: bool) -> void:
			if updating_ui:
				return
			GameSettingsType.set_auto_pause_enabled(akey, on, true)
			auto_pause_changed.emit()
		)
		cv.add_child(chk)
		_ap_checks[akey] = chk
		var dlbl := Label.new()
		dlbl.text = str(ad["desc"])
		dlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dlbl.add_theme_font_size_override("font_size", 10)
		dlbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
		cv.add_child(dlbl)
		_ap_desc_lbls.append(dlbl)

	var ap_note := Label.new()
	ap_note.text = "Auto-Pause triggers during live tactical execution (10s WeGo and Continuous mode) and never interrupts replays or guided showcases. Press Space to resume."
	ap_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ap_note.add_theme_font_size_override("font_size", 11)
	ap_note.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	_autopause_page.add_child(ap_note)
	_ap_desc_lbls.append(ap_note)

	# --- Page 4: Hotkeys & Keybindings ---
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

	_export_replay_status_lbl = Label.new()
	_export_replay_status_lbl.visible = false
	_export_replay_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_export_replay_status_lbl.add_theme_font_size_override("font_size", 11)
	_export_replay_status_lbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	vb.add_child(_export_replay_status_lbl)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", 10)
	vb.add_child(foot)
	_export_replay_btn = Button.new()
	_export_replay_btn.text = "Export Debug Replay"
	_export_replay_btn.tooltip_text = "Write honor_fleet_battle_replay.json & honor_fleet_last_replay.json now (works mid-battle)."
	_export_replay_btn.focus_mode = Control.FOCUS_NONE
	_export_replay_btn.pressed.connect(func() -> void: export_debug_replay_requested.emit())
	foot.add_child(_export_replay_btn)
	var foot_spacer := Control.new()
	foot_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(foot_spacer)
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
		var def_subs: bool = GameSettingsType.set_radio_subtitles_enabled(GameSettingsType.DEFAULT_RADIO_SUBTITLES, false)
		GameSettingsType.set_master_volume(GameSettingsType.DEFAULT_MASTER_VOLUME, false)
		GameSettingsType.set_music_volume(GameSettingsType.DEFAULT_MUSIC_VOLUME, false)
		GameSettingsType.set_chatter_volume(GameSettingsType.DEFAULT_CHATTER_VOLUME, false)
		GameSettingsType.reset_music_settings(false)
		var def_mode: String = GameSettingsType.set_ship_render_mode(GameSettingsType.DEFAULT_SHIP_RENDER_MODE, false)
		var def_cad: bool = (def_mode != "legacy")
		var def_mp := GameSettingsType.set_map_preset(GameSettingsType.DEFAULT_MAP_PRESET, false)
		var def_bi := GameSettingsType.set_backdrop_intensity(GameSettingsType.DEFAULT_BACKDROP_INTENSITY, false)
		var def_pal := GameSettingsType.set_ui_palette(GameSettingsType.DEFAULT_UI_PALETTE, false)
		var def_cb: String = GameSettingsType.set_colorblind_mode(GameSettingsType.DEFAULT_COLORBLIND_MODE, false)
		GameSettingsType.reset_hotkeys(false)
		GameSettingsType.reset_auto_pause(false)
		GameSettingsType.set_show_zoom_meter(GameSettingsType.DEFAULT_SHOW_ZOOM_METER, false)
		GameSettingsType.set_window_mode(GameSettingsType.DEFAULT_WINDOW_MODE, false)
		GameSettingsType.set_vsync_enabled(GameSettingsType.DEFAULT_VSYNC_ENABLED, false)
		GameSettingsType.set_max_fps(GameSettingsType.DEFAULT_MAX_FPS, false)
		GameSettingsType.set_msaa_3d(GameSettingsType.DEFAULT_MSAA_3D, false)
		GameSettingsType.set_edge_scroll_enabled(GameSettingsType.DEFAULT_EDGE_SCROLL_ENABLED, false)
		GameSettingsType.set_camera_pan_speed(GameSettingsType.DEFAULT_CAMERA_PAN_SPEED, false)
		GameSettingsType.set_camera_zoom_speed(GameSettingsType.DEFAULT_CAMERA_ZOOM_SPEED, false)
		GameSettingsType.set_invert_zoom_wheel(GameSettingsType.DEFAULT_INVERT_ZOOM_WHEEL, false)
		GameSettingsType.set_screen_shake_enabled(GameSettingsType.DEFAULT_SCREEN_SHAKE_ENABLED, false)
		GameSettingsType.set_reduce_flashes(GameSettingsType.DEFAULT_REDUCE_FLASHES, false)
		GameSettingsType.set_hdr_bloom_enabled(GameSettingsType.DEFAULT_HDR_BLOOM_ENABLED, false)
		var def_tfm: String = GameSettingsType.set_tactical_flow_mode(GameSettingsType.DEFAULT_TACTICAL_FLOW_MODE, false)
		_apply_sfx_volume(GameSettingsType.DEFAULT_SFX_VOLUME, true)
		video_settings_changed.emit()
		audio_volumes_changed.emit()
		radio_subtitles_changed.emit(def_subs)
		ship_cad_changed.emit(def_cad)
		map_preset_changed.emit(def_mp)
		backdrop_intensity_changed.emit(def_bi)
		palette_changed.emit(def_pal)
		colorblind_changed.emit(def_cb)
		hotkeys_changed.emit()
		auto_pause_changed.emit()
		tactical_flow_changed.emit(def_tfm)
	)
	foot.add_child(reset_btn)
	_done_btn = Button.new()
	_done_btn.text = "Done"
	_done_btn.custom_minimum_size = Vector2(120.0, 36.0)
	_done_btn.add_theme_color_override("font_color", CicThemeType.token("good"))
	_done_btn.pressed.connect(close_modal)
	foot.add_child(_done_btn)


func _make_volume_row(label_txt: String, channel: String) -> Dictionary:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	var lbl := Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(118.0, 0.0)
	lbl.add_theme_font_size_override("font_size", 12)
	row.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 100.0
	sl.step = 5.0
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.drag_started.connect(func() -> void: _dragging_sfx_slider = true)
	sl.value_changed.connect(func(v: float) -> void:
		if updating_ui:
			return
		_apply_channel_volume(channel, v / 100.0, not _dragging_sfx_slider)
	)
	sl.drag_ended.connect(func(val_changed: bool) -> void:
		_dragging_sfx_slider = false
		if _dirty_save or val_changed:
			GameSettingsType.save_settings()
			_dirty_save = false
	)
	row.add_child(sl)
	var pct := Label.new()
	pct.custom_minimum_size = Vector2(46.0, 0.0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct.add_theme_font_size_override("font_size", 12)
	pct.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	CicThemeType.apply_bold(pct)
	row.add_child(pct)
	return {"row": row, "slider": sl, "pct": pct}


func _apply_channel_volume(channel: String, vol: float, persist: bool = true) -> void:
	match channel:
		"master":
			GameSettingsType.set_master_volume(vol, persist)
		"music":
			GameSettingsType.set_music_volume(vol, persist)
		"chatter":
			GameSettingsType.set_chatter_volume(vol, persist)
		_:
			var clamped_sfx: float = GameSettingsType.set_sfx_volume(vol, persist)
			sfx_volume_changed.emit(clamped_sfx)
	_dirty_save = not persist
	refresh()
	audio_volumes_changed.emit()


func bind_music_manager(mm: MusicManagerType) -> void:
	_music_mgr = mm
	if _music_mgr != null:
		if not _music_mgr.track_changed.is_connected(_on_music_changed):
			_music_mgr.track_changed.connect(_on_music_changed)
		if not _music_mgr.playback_state_changed.is_connected(_on_music_state_changed):
			_music_mgr.playback_state_changed.connect(_on_music_state_changed)
	_playlist_built_count = -1
	_refresh_music_ui()


func _on_music_changed(_info: Dictionary) -> void:
	_refresh_music_ui()


func _on_music_state_changed(_is_playing: bool) -> void:
	_refresh_music_ui()


static func _ctx_color(ctx: String) -> Color:
	match ctx:
		"intro":
			return Color(1.0, 0.78, 0.34)
		"battle":
			return Color(1.0, 0.44, 0.38)
		_:
			return Color(0.42, 0.88, 1.0)


func _rebuild_playlist() -> void:
	if _playlist_pager == null:
		return
	var cbox: Container = _playlist_pager.content_box
	CicWidgetsType.clear_children(cbox)
	_playlist_cards.clear()
	var tracks: Array = _music_mgr.get_tracks() if _music_mgr != null else []
	_playlist_built_count = tracks.size()
	if tracks.is_empty():
		var empty_l := Label.new()
		empty_l.text = "No soundtrack files found in assets/music/."
		empty_l.add_theme_font_size_override("font_size", 12)
		empty_l.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
		cbox.add_child(empty_l)
		_playlist_pager.sync_pages()
		return
	for tr_raw in tracks:
		var tr_d: Dictionary = tr_raw as Dictionary
		var tid: String = str(tr_d.get("id", ""))
		var title: String = str(tr_d.get("title", tid))
		var ctx: String = str(tr_d.get("context", "4x"))
		var dur_s: float = float(tr_d.get("duration", 0.0))
		var c_col: Color = _ctx_color(ctx)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 5)
		card.add_child(hb)

		var en_cb := CheckBox.new()
		en_cb.button_pressed = bool(tr_d.get("enabled", true))
		en_cb.focus_mode = Control.FOCUS_NONE
		en_cb.tooltip_text = "Include '%s' in automatic playlist rotation." % title
		var cap_tid: String = tid
		en_cb.toggled.connect(func(on: bool) -> void:
			if updating_ui:
				return
			if _music_mgr != null:
				_music_mgr.set_track_enabled(cap_tid, on)
			else:
				GameSettingsType.set_music_track_enabled(cap_tid, on, true)
			_refresh_music_ui()
		)
		hb.add_child(en_cb)

		var tag_l := Label.new()
		tag_l.text = "INTRO" if ctx == "intro" else ("BATTLE" if ctx == "battle" else "4X")
		tag_l.custom_minimum_size = Vector2(46.0, 0.0)
		tag_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag_l.add_theme_font_size_override("font_size", 10)
		tag_l.add_theme_color_override("font_color", c_col)
		CicThemeType.apply_bold(tag_l)
		hb.add_child(tag_l)

		var play_b := Button.new()
		play_b.flat = true
		play_b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		play_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		play_b.clip_text = true
		play_b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		play_b.custom_minimum_size = Vector2(0.0, 24.0)
		play_b.focus_mode = Control.FOCUS_NONE
		play_b.add_theme_font_size_override("font_size", 12)
		play_b.text = title
		play_b.tooltip_text = "Play '%s' (%s)" % [title, MusicManagerType.context_label(ctx)]
		play_b.pressed.connect(func() -> void:
			if _music_mgr != null:
				_music_mgr.play_track_by_id(cap_tid)
		)
		hb.add_child(play_b)

		var dur_l := Label.new()
		dur_l.text = MusicManagerType.format_time(dur_s) if dur_s > 0.1 else "--:--"
		dur_l.custom_minimum_size = Vector2(36.0, 0.0)
		dur_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		dur_l.add_theme_font_size_override("font_size", 11)
		dur_l.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
		hb.add_child(dur_l)

		cbox.add_child(card)
		_playlist_cards[tid] = {
			"card": card,
			"cb": en_cb,
			"btn": play_b,
			"dur": dur_l,
			"title": title,
			"ctx": ctx,
		}
	_playlist_pager.sync_pages()


func _refresh_music_ui() -> void:
	if _np_title_lbl == null:
		return
	var tracks: Array = _music_mgr.get_tracks() if _music_mgr != null else []
	if tracks.size() != _playlist_built_count:
		_rebuild_playlist()
	var prim: Color = CicThemeType.token("accent_primary")
	var txt_main: Color = CicThemeType.token("text_main")
	var muted: Color = CicThemeType.token("text_muted")
	var cur: Dictionary = _music_mgr.current_track_info() if _music_mgr != null else {}
	var cur_id: String = str(cur.get("id", ""))
	var is_playing: bool = (_music_mgr != null and _music_mgr.is_playing())
	if cur.is_empty():
		_np_title_lbl.text = "No Track Active"
		_np_ctx_lbl.text = "—"
		_np_ctx_lbl.add_theme_color_override("font_color", muted)
	else:
		var c_ctx: String = str(cur.get("context", "4x"))
		var c_sub: String = str(cur.get("active_substate", cur.get("substate", "")))
		_np_title_lbl.text = str(cur.get("title", "Unknown"))
		_np_title_lbl.add_theme_color_override("font_color", prim if is_playing else txt_main)
		_np_ctx_lbl.text = MusicManagerType.context_and_substate_label(c_ctx, c_sub)
		_np_ctx_lbl.add_theme_color_override("font_color", _ctx_color(c_ctx))
	if _np_play_btn != null:
		_np_play_btn.text = "⏸ Pause" if is_playing else "▶ Play"
	if _np_ctx_mode_btn != null:
		var is_auto: bool = (GameSettingsType.music_context_mode() == "auto")
		_np_ctx_mode_btn.text = "Context: Auto" if is_auto else "Context: All"
		_np_ctx_mode_btn.add_theme_color_override("font_color", prim if is_auto else Color(1.0, 0.84, 0.36))
	if _np_loop_btn != null:
		var r1: bool = GameSettingsType.music_repeat_one()
		_np_loop_btn.text = "Loop: Track" if r1 else "Loop: Playlist"
		_np_loop_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.72) if r1 else txt_main)
	if _music_hdr_lbl != null:
		var en_cnt: int = 0
		for t_raw in tracks:
			if bool((t_raw as Dictionary).get("enabled", true)):
				en_cnt += 1
		_music_hdr_lbl.text = "ADMIRALTY SOUNDTRACK — %d / %d TRACKS ENABLED" % [en_cnt, tracks.size()]
	var prev_upd: bool = updating_ui
	updating_ui = true
	for t_raw in tracks:
		var td: Dictionary = t_raw as Dictionary
		var tid: String = str(td.get("id", ""))
		if not _playlist_cards.has(tid):
			continue
		var entry: Dictionary = _playlist_cards[tid] as Dictionary
		var card: PanelContainer = entry["card"] as PanelContainer
		var cb: CheckBox = entry["cb"] as CheckBox
		var pb: Button = entry["btn"] as Button
		var dl: Label = entry["dur"] as Label
		var is_cur: bool = (tid == cur_id)
		var is_en: bool = bool(td.get("enabled", true))
		cb.set_pressed_no_signal(is_en)
		var d_s: float = float(td.get("duration", 0.0))
		dl.text = MusicManagerType.format_time(d_s) if d_s > 0.1 else "--:--"
		var sb := StyleBoxFlat.new()
		sb.bg_color = CicThemeType.token("bg_elevated")
		sb.border_color = prim if is_cur else CicThemeType.token("border_main")
		sb.border_width_left = 3 if is_cur else 1
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.set_corner_radius_all(3)
		sb.content_margin_left = 6.0
		sb.content_margin_right = 8.0
		sb.content_margin_top = 3.0
		sb.content_margin_bottom = 3.0
		card.add_theme_stylebox_override("panel", sb)
		var prefix: String = ("▶ " if is_playing else "⏸ ") if is_cur else ""
		pb.text = prefix + str(entry["title"])
		pb.add_theme_color_override("font_color", prim if is_cur else (txt_main if is_en else muted))
	updating_ui = prev_upd
	_update_now_playing_time()


func _update_now_playing_time() -> void:
	if _np_time_lbl == null or _np_progress == null:
		return
	var pos: float = _music_mgr.playback_position_sec() if _music_mgr != null else 0.0
	var dur: float = _music_mgr.current_duration_sec() if _music_mgr != null else 0.0
	_np_time_lbl.text = "%s / %s" % [MusicManagerType.format_time(pos), MusicManagerType.format_time(dur)]
	_np_progress.value = clampf((pos / dur) * 100.0, 0.0, 100.0) if dur > 0.1 else 0.0


func _process(delta: float) -> void:
	if not visible or _active_tab != "audio" or _music_mgr == null:
		return
	_np_time_accum += delta
	if _np_time_accum >= 0.25:
		_np_time_accum = 0.0
		_update_now_playing_time()


func set_active_tab(tab_id: String) -> void:
	_set_capturing_action("")
	if tab_id == "hotkeys" or tab_id == "audio" or tab_id == "autopause" or tab_id == "video":
		_active_tab = tab_id
	else:
		_active_tab = "display"
	if _display_page != null:
		_display_page.visible = _active_tab == "display"
	if _video_page != null:
		_video_page.visible = _active_tab == "video"
	if _audio_page != null:
		_audio_page.visible = _active_tab == "audio"
	if _autopause_page != null:
		_autopause_page.visible = _active_tab == "autopause"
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
	for ac in _ap_cards:
		if ac != null:
			ac.add_theme_stylebox_override("panel", card_sb)
	if _ap_hdr_lbl != null:
		_ap_hdr_lbl.add_theme_color_override("font_color", prim)
	for adl in _ap_desc_lbls:
		if adl != null:
			adl.add_theme_color_override("font_color", muted)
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
	if _tab_video_btn != null:
		var v_act: bool = (_active_tab == "video")
		_tab_video_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", v_act))
		_tab_video_btn.add_theme_color_override("font_color", prim if v_act else txt_main)
	if _video_hdr_lbl != null:
		_video_hdr_lbl.add_theme_color_override("font_color", prim)
	if _cam_hdr_lbl != null:
		_cam_hdr_lbl.add_theme_color_override("font_color", prim)
	if _tab_audio_btn != null:
		var a_act := _active_tab == "audio"
		_tab_audio_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", a_act))
		_tab_audio_btn.add_theme_color_override("font_color", prim if a_act else txt_main)
	if _tab_autopause_btn != null:
		var ap_act := _active_tab == "autopause"
		_tab_autopause_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", ap_act))
		_tab_autopause_btn.add_theme_color_override("font_color", prim if ap_act else txt_main)
	if _tab_hotkeys_btn != null:
		var h_act := _active_tab == "hotkeys"
		_tab_hotkeys_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", h_act))
		_tab_hotkeys_btn.add_theme_color_override("font_color", prim if h_act else txt_main)
	if _music_hdr_lbl != null:
		_music_hdr_lbl.add_theme_color_override("font_color", prim)
	if _np_card != null:
		_np_card.refresh_cic_theme()
	if _np_progress != null:
		_np_progress.modulate = Color(1.0, 1.0, 1.0, 1.0)
		var np_bg := StyleBoxFlat.new()
		np_bg.bg_color = Color(0.06, 0.10, 0.15, 0.95)
		np_bg.border_color = CicThemeType.token("border_main")
		np_bg.set_border_width_all(1)
		np_bg.set_corner_radius_all(2)
		var np_fg := StyleBoxFlat.new()
		np_fg.bg_color = prim
		np_fg.set_corner_radius_all(2)
		_np_progress.add_theme_stylebox_override("background", np_bg)
		_np_progress.add_theme_stylebox_override("fill", np_fg)
	if pct_lbl != null:
		pct_lbl.add_theme_color_override("font_color", sec)
	if master_pct_lbl != null:
		master_pct_lbl.add_theme_color_override("font_color", sec)
	if music_pct_lbl != null:
		music_pct_lbl.add_theme_color_override("font_color", sec)
	if sfx_pct_lbl != null:
		sfx_pct_lbl.add_theme_color_override("font_color", sec)
	if chatter_pct_lbl != null:
		chatter_pct_lbl.add_theme_color_override("font_color", sec)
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
		clip = TacticalAudioType.load_audition_clip(kind)
		_audition_streams[kind] = clip
	if clip == null:
		return null
	if _audition_player == null:
		_audition_player = AudioStreamPlayer.new()
		add_child(_audition_player)
	var vol: float = GameSettingsType.effective_chatter_volume() if kind.begins_with("comms_") else GameSettingsType.effective_sfx_volume()
	if is_inside_tree() and vol > 0.005:
		var base_g := float(TacticalAudioType.BASE_GAINS.get(kind, 0.65))
		var gain := clampf(base_g * vol, 0.01, 0.96)
		_audition_player.stop()
		_audition_player.stream = clip
		_audition_player.volume_db = linear_to_db(gain)
		_audition_player.pitch_scale = 1.0
		_audition_player.play()
	return clip


func set_export_replay_status(msg: String, is_ok: bool) -> void:
	if _export_replay_status_lbl == null:
		return
	_export_replay_status_lbl.text = msg
	_export_replay_status_lbl.visible = not msg.is_empty()
	_export_replay_status_lbl.add_theme_color_override("font_color", CicThemeType.token("good") if is_ok else CicThemeType.token("warn"))


func open_modal(initial_tab: String = "") -> void:
	_set_capturing_action("")
	if _export_replay_status_lbl != null:
		_export_replay_status_lbl.visible = false
		_export_replay_status_lbl.text = ""
	if initial_tab == "hotkeys" or initial_tab == "audio" or initial_tab == "autopause" or initial_tab == "display" or initial_tab == "video":
		_active_tab = initial_tab
	if _display_page != null:
		_display_page.visible = _active_tab == "display"
	if _video_page != null:
		_video_page.visible = _active_tab == "video"
	if _audio_page != null:
		_audio_page.visible = _active_tab == "audio"
	if _autopause_page != null:
		_autopause_page.visible = _active_tab == "autopause"
	if _hotkeys_page != null:
		_hotkeys_page.visible = _active_tab == "hotkeys"
	if _active_tab == "hotkeys" and _hk_pager != null:
		_hk_pager.reset_page()
	visible = true
	_sync_open_count()
	refresh()
	CicThemeType.tween_modal_open(_main_card)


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
	if master_slider != null and master_pct_lbl != null:
		var mvol: float = GameSettingsType.master_volume()
		var mpct: int = roundi(mvol * 100.0)
		master_slider.value = float(mpct)
		master_pct_lbl.text = "%d%%" % mpct
	if music_slider != null and music_pct_lbl != null:
		var muvol: float = GameSettingsType.music_volume()
		var mupct: int = roundi(muvol * 100.0)
		music_slider.value = float(mupct)
		music_pct_lbl.text = "%d%%" % mupct
	if sfx_slider != null and sfx_pct_lbl != null:
		var svol := GameSettingsType.sfx_volume()
		var spct := roundi(svol * 100.0)
		sfx_slider.value = float(spct)
		sfx_pct_lbl.text = "%d%%" % spct
	if chatter_slider != null and chatter_pct_lbl != null:
		var cvol: float = GameSettingsType.chatter_volume()
		var cpct: int = roundi(cvol * 100.0)
		chatter_slider.value = float(cpct)
		chatter_pct_lbl.text = "%d%%" % cpct
	_refresh_music_ui()
	if chatter_callouts_check != null:
		chatter_callouts_check.set_pressed_no_signal(GameSettingsType.chatter_callouts_enabled())
	if chatter_sfx_check != null:
		chatter_sfx_check.set_pressed_no_signal(GameSettingsType.chatter_sfx_enabled())
	if chatter_subtitles_check != null:
		chatter_subtitles_check.set_pressed_no_signal(GameSettingsType.radio_subtitles_enabled())
	if music_stingers_check != null:
		music_stingers_check.set_pressed_no_signal(GameSettingsType.music_stingers_enabled())
	if zoom_meter_check != null:
		zoom_meter_check.set_pressed_no_signal(GameSettingsType.show_zoom_meter())
	var cur_wm: String = GameSettingsType.window_mode()
	for wmid in _window_mode_btns.keys():
		var wb: Button = _window_mode_btns[wmid]
		wb.modulate = CicThemeType.token("good") if str(wmid) == cur_wm else Color(0.84, 0.88, 0.92)
	if _vsync_check != null:
		_vsync_check.set_pressed_no_signal(GameSettingsType.vsync_enabled())
	var cur_fps: int = GameSettingsType.max_fps()
	for fval in _max_fps_btns.keys():
		var fb: Button = _max_fps_btns[fval]
		fb.modulate = CicThemeType.token("good") if int(fval) == cur_fps else Color(0.84, 0.88, 0.92)
	var cur_msaa: int = GameSettingsType.msaa_3d()
	for mval in _msaa_btns.keys():
		var msb: Button = _msaa_btns[mval]
		msb.modulate = CicThemeType.token("good") if int(mval) == cur_msaa else Color(0.84, 0.88, 0.92)
	if _edge_scroll_check != null:
		_edge_scroll_check.set_pressed_no_signal(GameSettingsType.edge_scroll_enabled())
	if _invert_wheel_check != null:
		_invert_wheel_check.set_pressed_no_signal(GameSettingsType.invert_zoom_wheel())
	if _pan_speed_slider != null and _pan_speed_lbl != null:
		var pan_pct: int = roundi(GameSettingsType.camera_pan_speed() * 100.0)
		_pan_speed_slider.value = float(pan_pct)
		_pan_speed_lbl.text = "%d%%" % pan_pct
	if _zoom_speed_slider != null and _zoom_speed_lbl != null:
		var z_pct: int = roundi(GameSettingsType.camera_zoom_speed() * 100.0)
		_zoom_speed_slider.value = float(z_pct)
		_zoom_speed_lbl.text = "%d%%" % z_pct
	if _screen_shake_check != null:
		_screen_shake_check.set_pressed_no_signal(GameSettingsType.screen_shake_enabled())
	if _reduce_flashes_check != null:
		_reduce_flashes_check.set_pressed_no_signal(GameSettingsType.reduce_flashes())
	if _hdr_bloom_check != null:
		_hdr_bloom_check.set_pressed_no_signal(GameSettingsType.hdr_bloom_enabled())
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
	var cur_cb: String = GameSettingsType.colorblind_mode()
	for cbid in colorblind_btns.keys():
		var cbb: Button = colorblind_btns[cbid]
		cbb.modulate = CicThemeType.token("good") if str(cbid) == cur_cb else Color(0.84, 0.88, 0.92)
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

	var cur_tfm: String = GameSettingsType.tactical_flow_mode()
	for fmid in _flow_mode_btns.keys():
		var fmb: Button = _flow_mode_btns[fmid]
		if fmb != null:
			fmb.modulate = Color(0.45, 1.0, 0.72) if str(fmid) == cur_tfm else Color(0.80, 0.86, 0.92)
	for akey in _ap_checks.keys():
		var chk: CheckBox = _ap_checks[akey]
		if chk != null:
			chk.set_pressed_no_signal(GameSettingsType.is_auto_pause_enabled(str(akey)))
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
