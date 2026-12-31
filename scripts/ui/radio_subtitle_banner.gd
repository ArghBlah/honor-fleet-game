# Build 370 (AAA Polish #9): High-Contrast Live Tactical Radio Subtitle Banner.
# Displays active bridge/CIC radio transmissions at the bottom-center of the tactical screen
# above the command bar with severity accent bar, speaker callsign, and smooth auto-fade.
class_name RadioSubtitleBanner
extends Control

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

const FADE_IN_SEC := 0.18
const FADE_OUT_SEC := 0.45
const BASE_HOLD_SEC := 4.4
const ALERT_HOLD_SEC := 5.8
const BOTTOM_CLEARANCE_PX := 148.0

var _panel: PanelContainer
var _accent_bar: ColorRect
var _tag_lbl: Label
var _text_lbl: Label
var _active := false
var _elapsed := 0.0
var _duration := BASE_HOLD_SEC
var _severity := "info"


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 48
	visible = false

	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -360.0
	_panel.offset_right = 360.0
	_panel.offset_top = -(BOTTOM_CLEARANCE_PX + 54.0)
	_panel.offset_bottom = -BOTTOM_CLEARANCE_PX
	add_child(_panel)

	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 10)
	_panel.add_child(hb)

	_accent_bar = ColorRect.new()
	_accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_accent_bar.custom_minimum_size = Vector2(4.0, 34.0)
	hb.add_child(_accent_bar)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	hb.add_child(vb)

	_tag_lbl = Label.new()
	_tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag_lbl.add_theme_font_size_override("font_size", 11)
	CicThemeType.apply_mono(_tag_lbl, true)
	vb.add_child(_tag_lbl)

	_text_lbl = Label.new()
	_text_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_lbl.add_theme_font_size_override("font_size", 14)
	CicThemeType.apply_bold(_text_lbl)
	vb.add_child(_text_lbl)

	refresh_cic_theme()


func _severity_color(sev: String) -> Color:
	match sev:
		"critical", "warning":
			return CicThemeType.token("alert")
		"tactical", "order":
			return CicThemeType.token("accent_secondary")
		"good", "success":
			return CicThemeType.token("good")
		_:
			return CicThemeType.token("accent_primary")


func refresh_cic_theme() -> void:
	if _panel == null:
		return
	var sev_c: Color = _severity_color(_severity)
	var sb := StyleBoxFlat.new()
	var bg_base: Color = CicThemeType.token("bg_space")
	sb.bg_color = Color(bg_base.r, bg_base.g, bg_base.b, 0.90)
	sb.border_color = Color(sev_c.r, sev_c.g, sev_c.b, 0.72)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	_panel.add_theme_stylebox_override("panel", sb)
	if _accent_bar != null:
		_accent_bar.color = sev_c
	if _tag_lbl != null:
		_tag_lbl.add_theme_color_override("font_color", sev_c)
	if _text_lbl != null:
		_text_lbl.add_theme_color_override("font_color", CicThemeType.token("text_main"))
	call_deferred("_sync_panel_height")


func _sync_panel_height() -> void:
	if _panel == null:
		return
	var min_h: float = _panel.get_combined_minimum_size().y
	var h: float = clampf(maxf(54.0, min_h + 4.0), 54.0, 136.0)
	_panel.offset_top = -(BOTTOM_CLEARANCE_PX + h)
	_panel.offset_bottom = -BOTTOM_CLEARANCE_PX


func push_entry(entry: Dictionary) -> void:
	if not GameSettingsType.radio_subtitles_enabled():
		clear_subtitle()
		return
	if entry.is_empty():
		return
	var line_txt: String = str(entry.get("full_text", entry.get("short_text", ""))).strip_edges()
	if line_txt == "":
		return
	var station: String = str(entry.get("station", "CIC")).to_upper()
	var ship_name: String = str(entry.get("ship_name", "")).strip_edges()
	var speaker: String = str(entry.get("speaker", "")).strip_edges()
	_severity = str(entry.get("severity", "info")).to_lower()

	var tag_parts: Array[String] = [station]
	if ship_name != "":
		tag_parts.append(ship_name.to_upper())
	if speaker != "":
		tag_parts.append(speaker)
	if _tag_lbl != null:
		_tag_lbl.text = " · ".join(tag_parts)
	if _text_lbl != null:
		_text_lbl.text = "\"%s\"" % line_txt

	_elapsed = 0.0
	_duration = ALERT_HOLD_SEC if (_severity == "critical" or _severity == "warning") else BASE_HOLD_SEC
	_active = true
	visible = true
	modulate = Color(1.0, 1.0, 1.0, 0.0)
	GameSettingsType.apply_scale_to_tree(self)
	refresh_cic_theme()


func clear_subtitle() -> void:
	_active = false
	_elapsed = 0.0
	visible = false


func step(delta: float, allowed: bool) -> void:
	if not allowed or not GameSettingsType.radio_subtitles_enabled():
		if visible:
			clear_subtitle()
		return
	if not _active:
		return
	_elapsed += maxf(0.0, delta)
	var total_t: float = _duration + FADE_OUT_SEC
	if _elapsed >= total_t:
		clear_subtitle()
		return
	var alpha: float = 1.0
	if _elapsed < FADE_IN_SEC:
		alpha = clampf(_elapsed / FADE_IN_SEC, 0.0, 1.0)
	elif _elapsed > _duration:
		alpha = clampf(1.0 - ((_elapsed - _duration) / FADE_OUT_SEC), 0.0, 1.0)
	modulate = Color(1.0, 1.0, 1.0, alpha)
