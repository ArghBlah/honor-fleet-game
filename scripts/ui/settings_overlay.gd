# Build 110: Global Settings Modal Overlay (UI Text Size / Scale with Live Preview).
# Accessible from Main Menu, Strategic Star Map, and Tactical HUD.
class_name SettingsOverlay
extends Control

const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const MilspecPanelType = preload("res://scripts/ui/milspec_panel.gd")
const TacticalAudioType = preload("res://scripts/audio/tactical_audio.gd")

signal scale_changed(new_scale: float)
signal sfx_volume_changed(new_vol: float)
signal map_preset_changed(new_preset: String)
signal palette_changed(new_palette: String)
signal closed()

static var _open_count := 0

var updating_ui := false
var _dragging_slider := false
var _dragging_sfx_slider := false
var _dirty_save := false
var _counted_open := false
var scale_slider: HSlider
var pct_lbl: Label
var preset_btns: Dictionary = {}
var preview_box: RichTextLabel
var sfx_slider: HSlider
var sfx_pct_lbl: Label
var chatter_callouts_check: CheckBox
var chatter_sfx_check: CheckBox
var map_preset_btns: Dictionary = {}
var palette_btns: Dictionary = {}
var palette_desc_lbl: Label
var _title_lbl: Label
var _palette_hdr_lbl: Label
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
			_dragging_sfx_slider = false
			if _audition_player != null and _audition_player.playing:
				_audition_player.stop()
			if _dirty_save:
				GameSettingsType.save_settings()
				_dirty_save = false
	elif what == NOTIFICATION_PREDELETE or what == NOTIFICATION_EXIT_TREE:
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
	_main_card.custom_minimum_size = Vector2(660.0, 0.0)
	center.add_child(_main_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_main_card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	_title_lbl = Label.new()
	_title_lbl.text = "CIC INTERFACE, DISPLAY & AUDIO SETTINGS"
	_title_lbl.add_theme_font_size_override("font_size", 17)
	_title_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(_title_lbl)
	var close_top := Button.new()
	close_top.text = "Close (Esc)"
	close_top.pressed.connect(close_modal)
	hdr.add_child(close_top)

	vb.add_child(HSeparator.new())

	_palette_hdr_lbl = Label.new()
	_palette_hdr_lbl.text = "CIC COLOR PALETTE (Milspec Brackets [ ] · Applies Across All Screens)"
	_palette_hdr_lbl.add_theme_font_size_override("font_size", 13)
	_palette_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	vb.add_child(_palette_hdr_lbl)

	var pal_row := HBoxContainer.new()
	pal_row.add_theme_constant_override("separation", 6)
	vb.add_child(pal_row)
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
	vb.add_child(palette_desc_lbl)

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

	_prev_card = MilspecPanelType.new(true, false, 12.0, 10.0)
	_prev_card.bracket_length = 6.0
	vb.add_child(_prev_card)
	preview_box = RichTextLabel.new()
	preview_box.bbcode_enabled = true
	preview_box.fit_content = true
	preview_box.scroll_active = false
	preview_box.add_theme_font_size_override("normal_font_size", 12)
	_prev_card.add_child(preview_box)

	vb.add_child(HSeparator.new())

	_audio_hdr_lbl = Label.new()
	_audio_hdr_lbl.text = "COMBAT AUDIO (44.1 kHz War DSP)"
	_audio_hdr_lbl.add_theme_font_size_override("font_size", 14)
	_audio_hdr_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
	vb.add_child(_audio_hdr_lbl)

	var a_row := HBoxContainer.new()
	a_row.add_theme_constant_override("separation", 10)
	vb.add_child(a_row)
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
	a_row.add_child(sfx_pct_lbl)

	var aud_row := HBoxContainer.new()
	aud_row.add_theme_constant_override("separation", 6)
	vb.add_child(aud_row)
	var aud_lbl := Label.new()
	aud_lbl.text = "Audition:"
	aud_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.92))
	aud_row.add_child(aud_lbl)
	var audition_specs: Array = [
		{"kind": "beam_graser", "label": "Graser Beam"},
		{"kind": "missile_launch", "label": "Missile Whoosh"},
		{"kind": "pd_chatter", "label": "PD Gatling"},
		{"kind": "ship_explode", "label": "Core Explosion"},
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
	vb.add_child(chat_row)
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
	chatter_sfx_check.text = "Bridge Radio Chirp / Voice"
	chatter_sfx_check.tooltip_text = "Play a subtle tactical radio squelch (or voice clips when installed) for bridge chatter."
	chatter_sfx_check.toggled.connect(func(on: bool) -> void:
		if updating_ui:
			return
		GameSettingsType.set_chatter_sfx_enabled(on, true)
	)
	chat_row.add_child(chatter_sfx_check)

	var map_row := HBoxContainer.new()
	map_row.add_theme_constant_override("separation", 6)
	vb.add_child(map_row)
	var mp_lbl := Label.new()
	mp_lbl.text = "Battle Map Clutter (V):"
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

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", 10)
	vb.add_child(foot)
	var reset_btn := Button.new()
	reset_btn.text = "Reset Defaults"
	reset_btn.pressed.connect(func() -> void:
		_apply_scale(GameSettingsType.DEFAULT_TEXT_SCALE, false)
		GameSettingsType.set_chatter_callouts_enabled(GameSettingsType.DEFAULT_CHATTER_CALLOUTS, false)
		GameSettingsType.set_chatter_sfx_enabled(GameSettingsType.DEFAULT_CHATTER_SFX, false)
		var def_mp := GameSettingsType.set_map_preset(GameSettingsType.DEFAULT_MAP_PRESET, false)
		var def_pal := GameSettingsType.set_ui_palette(GameSettingsType.DEFAULT_UI_PALETTE, false)
		_apply_sfx_volume(GameSettingsType.DEFAULT_SFX_VOLUME, true)
		map_preset_changed.emit(def_mp)
		palette_changed.emit(def_pal)
	)
	foot.add_child(reset_btn)
	_done_btn = Button.new()
	_done_btn.text = "Done"
	_done_btn.custom_minimum_size = Vector2(120.0, 36.0)
	_done_btn.add_theme_color_override("font_color", CicThemeType.token("good"))
	_done_btn.pressed.connect(close_modal)
	foot.add_child(_done_btn)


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
	if _title_lbl != null:
		_title_lbl.add_theme_color_override("font_color", prim)
	if _palette_hdr_lbl != null:
		_palette_hdr_lbl.add_theme_color_override("font_color", prim)
	if _audio_hdr_lbl != null:
		_audio_hdr_lbl.add_theme_color_override("font_color", prim)
	if pct_lbl != null:
		pct_lbl.add_theme_color_override("font_color", sec)
	if sfx_pct_lbl != null:
		sfx_pct_lbl.add_theme_color_override("font_color", sec)
	if palette_desc_lbl != null:
		palette_desc_lbl.add_theme_color_override("font_color", muted)
	if _done_btn != null:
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


func open_modal() -> void:
	visible = true
	_sync_open_count()
	refresh()


func close_modal() -> void:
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
	var cur_mp := GameSettingsType.map_preset()
	for mpid in map_preset_btns.keys():
		var mb: Button = map_preset_btns[mpid]
		mb.modulate = CicThemeType.token("good") if str(mpid) == cur_mp else Color(0.84, 0.88, 0.92)
	var cur_pal := GameSettingsType.ui_palette()
	for pal_id in palette_btns.keys():
		var pb: Button = palette_btns[pal_id]
		var is_sel := str(pal_id) == cur_pal
		pb.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", is_sel, str(pal_id)))
		pb.add_theme_stylebox_override("hover", CicThemeType.make_button_style("hover", is_sel, str(pal_id)))
		pb.add_theme_color_override("font_color", CicThemeType.token("accent_primary", str(pal_id)) if is_sel else CicThemeType.token("text_main", str(pal_id)))
	if palette_desc_lbl != null:
		palette_desc_lbl.text = "Active Palette: %s — %s" % [CicThemeType.palette_label(cur_pal), CicThemeType.palette_subtitle(cur_pal)]
	refresh_cic_theme()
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
