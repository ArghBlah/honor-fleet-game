# Build 110: Global User Settings Manager (UI Text Size Scale & Display Preferences).
# Pure data persistence to hardcoded user://honor_fleet_settings.json with strict clamping
# and recursive Godot Control font-size scaling (zero per-frame cost).
class_name GameSettings
extends RefCounted

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const HotkeyConfigType = preload("res://scripts/ui/hotkey_config.gd")

const SETTINGS_PATH := "user://honor_fleet_settings.json"
const MIN_TEXT_SCALE := 0.85
const MAX_TEXT_SCALE := 1.60
const DEFAULT_TEXT_SCALE := 1.15   # Comfortable default for 1920x1080 monitors
const DEFAULT_MASTER_VOLUME := 0.85
const DEFAULT_MUSIC_VOLUME := 0.65
const DEFAULT_SFX_VOLUME := 0.85
const DEFAULT_CHATTER_VOLUME := 0.80
const DEFAULT_CHATTER_CALLOUTS := true
const DEFAULT_CHATTER_SFX := true
const DEFAULT_RADIO_SUBTITLES := true
const DEFAULT_MUSIC_CONTEXT_MODE := "auto"
const VALID_MUSIC_CONTEXT_MODES := ["auto", "all"]
const DEFAULT_MUSIC_REPEAT_ONE := false
const DEFAULT_MAP_PRESET := "clean"
const VALID_MAP_PRESETS := ["clean", "minimal", "full"]
const DEFAULT_UI_PALETTE := "frontier"
const DEFAULT_COLORBLIND_MODE := "off"
const VALID_COLORBLIND_MODES := ["off", "deuteranopia", "protanopia", "tritanopia"]
const DEFAULT_TACTICAL_FLOW_MODE := "wego"
const VALID_TACTICAL_FLOW_MODES := ["wego", "continuous"]
const DEFAULT_SHIP_CAD := true
const DEFAULT_SHIP_RENDER_MODE := "roll3d"
const VALID_SHIP_RENDER_MODES := ["cad", "sprite", "roll3d", "legacy"]
const DEFAULT_BACKDROP_INTENSITY := "standard"
const VALID_BACKDROP_INTENSITIES := ["subtle", "standard", "vivid"]
const DEFAULT_HDR_BLOOM_ENABLED := false
const BASE_THEME_FONT_SIZE := 14

const DEFAULT_DISPATCH_FILTERS := {
	"threat": true,
	"politics": true,
	"intel": true,
	"yard": true,
	"logistics": true,
	"trade_routine": false,
	"fleet_moves": false,
	"detachments": false,
}

const DEFAULT_AUTO_PAUSE := {
	"new_contact": false,
	"incoming_salvo": false,
	"friendly_hull_hit": false,
	"ship_destroyed": true,
	"friendly_ammo_low": false,
	"surrender_demand": true,
	"auto_slow_1x": true,
}

const PRESETS := [
	{"id": "small", "label": "Small (95%)", "scale": 0.95},
	{"id": "standard", "label": "Standard (100%)", "scale": 1.00},
	{"id": "comfortable", "label": "Comfortable (115%)", "scale": 1.15},
	{"id": "large", "label": "Large (130%)", "scale": 1.30},
	{"id": "xl", "label": "Extra Large (145%)", "scale": 1.45},
]

const DEFAULT_FORMATION_PRESETS := [
	{"name": "Wall of Battle", "type": "wall", "spacing": 8.0, "builtin": true},
	{"name": "Escort Diamond", "type": "diamond", "spacing": 6.0, "builtin": true},
	{"name": "Tight Escort Screen", "type": "screen", "spacing": 3.0, "builtin": true},
	{"name": "Assault Wedge", "type": "wedge", "spacing": 12.0, "builtin": true},
	{"name": "Breakthrough Column", "type": "ahead", "spacing": 8.0, "builtin": true},
]
const VALID_FORMATION_TYPES := ["abreast", "ahead", "wedge", "echelon", "screen", "wall", "diamond"]

static var _loaded := false
static var _text_scale := DEFAULT_TEXT_SCALE
static var _master_volume := DEFAULT_MASTER_VOLUME
static var _music_volume := DEFAULT_MUSIC_VOLUME
static var _sfx_volume := DEFAULT_SFX_VOLUME
static var _chatter_volume := DEFAULT_CHATTER_VOLUME
static var _chatter_callouts := DEFAULT_CHATTER_CALLOUTS
static var _chatter_sfx := DEFAULT_CHATTER_SFX
static var _radio_subtitles := DEFAULT_RADIO_SUBTITLES
static var _music_context_mode := DEFAULT_MUSIC_CONTEXT_MODE
static var _music_repeat_one := DEFAULT_MUSIC_REPEAT_ONE
static var _music_disabled_tracks: Array = []
static var _music_last_tracks: Dictionary = {}
static var _map_preset := DEFAULT_MAP_PRESET
static var _ui_palette := DEFAULT_UI_PALETTE
static var _colorblind_mode := DEFAULT_COLORBLIND_MODE
static var _hotkeys: Dictionary = {}
static var _custom_formation_presets: Array = []
static var _dispatch_filters: Dictionary = {}
static var _auto_pause: Dictionary = {}
static var _tactical_flow_mode := DEFAULT_TACTICAL_FLOW_MODE
const DEFAULT_COMPACT_HUD := false
static var _compact_hud := DEFAULT_COMPACT_HUD
const DEFAULT_SHOW_ZOOM_METER := true
const DEFAULT_MUSIC_STINGERS_ENABLED := true
const DEFAULT_WINDOW_MODE := "windowed"
const VALID_WINDOW_MODES := ["windowed", "borderless", "fullscreen"]
const DEFAULT_VSYNC_ENABLED := true
const DEFAULT_MAX_FPS := 0
const VALID_MAX_FPS := [0, 30, 60, 120]
const DEFAULT_MSAA_3D := 4
const VALID_MSAA_3D := [0, 2, 4]
const DEFAULT_EDGE_SCROLL_ENABLED := false
const DEFAULT_CAMERA_PAN_SPEED := 1.0
const DEFAULT_CAMERA_ZOOM_SPEED := 1.0
const DEFAULT_INVERT_ZOOM_WHEEL := false
const DEFAULT_SCREEN_SHAKE_ENABLED := true
const DEFAULT_REDUCE_FLASHES := false
static var _oni_dossier_banner_enabled := true
static var _ship_cad_enabled := DEFAULT_SHIP_CAD
static var _ship_render_mode := DEFAULT_SHIP_RENDER_MODE
static var _backdrop_intensity := DEFAULT_BACKDROP_INTENSITY
static var _show_zoom_meter := DEFAULT_SHOW_ZOOM_METER
static var _music_stingers_enabled := DEFAULT_MUSIC_STINGERS_ENABLED
static var _window_mode := DEFAULT_WINDOW_MODE
static var _vsync_enabled := DEFAULT_VSYNC_ENABLED
static var _max_fps := DEFAULT_MAX_FPS
static var _msaa_3d := DEFAULT_MSAA_3D
static var _edge_scroll_enabled := DEFAULT_EDGE_SCROLL_ENABLED
static var _camera_pan_speed := DEFAULT_CAMERA_PAN_SPEED
static var _camera_zoom_speed := DEFAULT_CAMERA_ZOOM_SPEED
static var _invert_zoom_wheel := DEFAULT_INVERT_ZOOM_WHEEL
static var _screen_shake_enabled := DEFAULT_SCREEN_SHAKE_ENABLED
static var _reduce_flashes := DEFAULT_REDUCE_FLASHES
static var _hdr_bloom_enabled := DEFAULT_HDR_BLOOM_ENABLED


static func load_settings() -> void:
	_loaded = true
	_text_scale = DEFAULT_TEXT_SCALE
	_master_volume = DEFAULT_MASTER_VOLUME
	_music_volume = DEFAULT_MUSIC_VOLUME
	_sfx_volume = DEFAULT_SFX_VOLUME
	_chatter_volume = DEFAULT_CHATTER_VOLUME
	_chatter_callouts = DEFAULT_CHATTER_CALLOUTS
	_chatter_sfx = DEFAULT_CHATTER_SFX
	_radio_subtitles = DEFAULT_RADIO_SUBTITLES
	_music_context_mode = DEFAULT_MUSIC_CONTEXT_MODE
	_music_repeat_one = DEFAULT_MUSIC_REPEAT_ONE
	_music_disabled_tracks = []
	_music_last_tracks = {}
	_map_preset = DEFAULT_MAP_PRESET
	_ui_palette = DEFAULT_UI_PALETTE
	_colorblind_mode = DEFAULT_COLORBLIND_MODE
	_hotkeys = HotkeyConfigType.default_bindings()
	_custom_formation_presets = []
	_dispatch_filters = DEFAULT_DISPATCH_FILTERS.duplicate()
	_auto_pause = DEFAULT_AUTO_PAUSE.duplicate()
	_tactical_flow_mode = DEFAULT_TACTICAL_FLOW_MODE
	_compact_hud = DEFAULT_COMPACT_HUD
	_oni_dossier_banner_enabled = true
	_ship_cad_enabled = DEFAULT_SHIP_CAD
	_ship_render_mode = DEFAULT_SHIP_RENDER_MODE
	_backdrop_intensity = DEFAULT_BACKDROP_INTENSITY
	_show_zoom_meter = DEFAULT_SHOW_ZOOM_METER
	_music_stingers_enabled = DEFAULT_MUSIC_STINGERS_ENABLED
	_window_mode = DEFAULT_WINDOW_MODE
	_vsync_enabled = DEFAULT_VSYNC_ENABLED
	_max_fps = DEFAULT_MAX_FPS
	_msaa_3d = DEFAULT_MSAA_3D
	_edge_scroll_enabled = DEFAULT_EDGE_SCROLL_ENABLED
	_camera_pan_speed = DEFAULT_CAMERA_PAN_SPEED
	_camera_zoom_speed = DEFAULT_CAMERA_ZOOM_SPEED
	_invert_zoom_wheel = DEFAULT_INVERT_ZOOM_WHEEL
	_screen_shake_enabled = DEFAULT_SCREEN_SHAKE_ENABLED
	_reduce_flashes = DEFAULT_REDUCE_FLASHES
	_hdr_bloom_enabled = DEFAULT_HDR_BLOOM_ENABLED
	CicThemeType.set_active_palette(_ui_palette)
	CicThemeType.set_colorblind_mode(_colorblind_mode)
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	var raw_scale: float = float(d.get("text_scale", DEFAULT_TEXT_SCALE))
	if is_finite(raw_scale):
		_text_scale = clampf(raw_scale, MIN_TEXT_SCALE, MAX_TEXT_SCALE)
	else:
		_text_scale = DEFAULT_TEXT_SCALE
	var raw_master: float = float(d.get("master_volume", DEFAULT_MASTER_VOLUME))
	_master_volume = clampf(raw_master, 0.0, 1.0) if is_finite(raw_master) else DEFAULT_MASTER_VOLUME
	var raw_music: float = float(d.get("music_volume", DEFAULT_MUSIC_VOLUME))
	_music_volume = clampf(raw_music, 0.0, 1.0) if is_finite(raw_music) else DEFAULT_MUSIC_VOLUME
	var raw_vol: float = float(d.get("sfx_volume", DEFAULT_SFX_VOLUME))
	if is_finite(raw_vol):
		_sfx_volume = clampf(raw_vol, 0.0, 1.0)
	else:
		_sfx_volume = DEFAULT_SFX_VOLUME
	var raw_chat_vol: float = float(d.get("chatter_volume", DEFAULT_CHATTER_VOLUME))
	_chatter_volume = clampf(raw_chat_vol, 0.0, 1.0) if is_finite(raw_chat_vol) else DEFAULT_CHATTER_VOLUME
	var raw_callouts = d.get("chatter_callouts", DEFAULT_CHATTER_CALLOUTS)
	_chatter_callouts = bool(raw_callouts) if typeof(raw_callouts) == TYPE_BOOL else DEFAULT_CHATTER_CALLOUTS
	var raw_csfx = d.get("chatter_sfx", DEFAULT_CHATTER_SFX)
	_chatter_sfx = bool(raw_csfx) if typeof(raw_csfx) == TYPE_BOOL else DEFAULT_CHATTER_SFX
	var raw_subs = d.get("radio_subtitles", DEFAULT_RADIO_SUBTITLES)
	_radio_subtitles = bool(raw_subs) if typeof(raw_subs) == TYPE_BOOL else DEFAULT_RADIO_SUBTITLES
	var raw_mcm: String = str(d.get("music_context_mode", DEFAULT_MUSIC_CONTEXT_MODE)).strip_edges().to_lower()
	_music_context_mode = raw_mcm if raw_mcm in VALID_MUSIC_CONTEXT_MODES else DEFAULT_MUSIC_CONTEXT_MODE
	var raw_mr1 = d.get("music_repeat_one", DEFAULT_MUSIC_REPEAT_ONE)
	_music_repeat_one = bool(raw_mr1) if typeof(raw_mr1) == TYPE_BOOL else DEFAULT_MUSIC_REPEAT_ONE
	_music_disabled_tracks = _sanitize_track_id_list(d.get("music_disabled_tracks", []))
	_music_last_tracks = _sanitize_last_tracks(d.get("music_last_tracks", {}))
	var raw_mp := str(d.get("map_preset", DEFAULT_MAP_PRESET)).strip_edges().to_lower()
	_map_preset = raw_mp if raw_mp in VALID_MAP_PRESETS else DEFAULT_MAP_PRESET
	var saved_ver: int = int(d.get("version", 0))
	_ui_palette = CicThemeType.sanitize_palette(str(d.get("ui_palette", DEFAULT_UI_PALETTE)))
	_colorblind_mode = CicThemeType.sanitize_colorblind_mode(str(d.get("colorblind_mode", DEFAULT_COLORBLIND_MODE)))
	_hotkeys = HotkeyConfigType.sanitize_bindings(d.get("hotkeys", {}))
	_custom_formation_presets = _sanitize_formation_presets(d.get("formation_presets", []))
	_dispatch_filters = _sanitize_dispatch_filters(d.get("dispatch_filters", {}))
	_auto_pause = _sanitize_auto_pause(d.get("auto_pause", {}))
	var raw_tfm: String = str(d.get("tactical_flow_mode", DEFAULT_TACTICAL_FLOW_MODE)).strip_edges().to_lower()
	_tactical_flow_mode = raw_tfm if raw_tfm in VALID_TACTICAL_FLOW_MODES else DEFAULT_TACTICAL_FLOW_MODE
	var raw_ch = d.get("compact_hud", DEFAULT_COMPACT_HUD)
	_compact_hud = bool(raw_ch) if typeof(raw_ch) == TYPE_BOOL else DEFAULT_COMPACT_HUD
	var raw_oni_b = d.get("oni_dossier_banner_enabled", true)
	_oni_dossier_banner_enabled = bool(raw_oni_b) if typeof(raw_oni_b) == TYPE_BOOL else true
	var raw_cad = d.get("ship_cad_enabled", DEFAULT_SHIP_CAD)
	_ship_cad_enabled = bool(raw_cad) if typeof(raw_cad) == TYPE_BOOL else DEFAULT_SHIP_CAD
	var raw_srm: String = str(d.get("ship_render_mode", "")).strip_edges().to_lower()
	if raw_srm in VALID_SHIP_RENDER_MODES:
		_ship_render_mode = raw_srm
	else:
		_ship_render_mode = DEFAULT_SHIP_RENDER_MODE if _ship_cad_enabled else "legacy"
	var raw_bi := str(d.get("backdrop_intensity", DEFAULT_BACKDROP_INTENSITY)).strip_edges().to_lower()
	_backdrop_intensity = raw_bi if raw_bi in VALID_BACKDROP_INTENSITIES else DEFAULT_BACKDROP_INTENSITY
	var raw_zm = d.get("show_zoom_meter", DEFAULT_SHOW_ZOOM_METER)
	_show_zoom_meter = bool(raw_zm) if typeof(raw_zm) == TYPE_BOOL else DEFAULT_SHOW_ZOOM_METER
	var raw_ms = d.get("music_stingers_enabled", DEFAULT_MUSIC_STINGERS_ENABLED)
	_music_stingers_enabled = bool(raw_ms) if typeof(raw_ms) == TYPE_BOOL else DEFAULT_MUSIC_STINGERS_ENABLED
	var raw_wm: String = str(d.get("window_mode", DEFAULT_WINDOW_MODE)).strip_edges().to_lower()
	_window_mode = raw_wm if raw_wm in VALID_WINDOW_MODES else DEFAULT_WINDOW_MODE
	var raw_vs = d.get("vsync_enabled", DEFAULT_VSYNC_ENABLED)
	_vsync_enabled = bool(raw_vs) if typeof(raw_vs) == TYPE_BOOL else DEFAULT_VSYNC_ENABLED
	var raw_fps: int = int(d.get("max_fps", DEFAULT_MAX_FPS))
	_max_fps = raw_fps if raw_fps in VALID_MAX_FPS else DEFAULT_MAX_FPS
	var raw_msaa: int = int(d.get("msaa_3d", DEFAULT_MSAA_3D))
	_msaa_3d = raw_msaa if raw_msaa in VALID_MSAA_3D else DEFAULT_MSAA_3D
	var raw_es = d.get("edge_scroll_enabled", DEFAULT_EDGE_SCROLL_ENABLED)
	_edge_scroll_enabled = bool(raw_es) if typeof(raw_es) == TYPE_BOOL else DEFAULT_EDGE_SCROLL_ENABLED
	var raw_pan: float = float(d.get("camera_pan_speed", DEFAULT_CAMERA_PAN_SPEED))
	_camera_pan_speed = clampf(raw_pan, 0.5, 2.0) if is_finite(raw_pan) else DEFAULT_CAMERA_PAN_SPEED
	var raw_zs: float = float(d.get("camera_zoom_speed", DEFAULT_CAMERA_ZOOM_SPEED))
	_camera_zoom_speed = clampf(raw_zs, 0.5, 2.0) if is_finite(raw_zs) else DEFAULT_CAMERA_ZOOM_SPEED
	var raw_iz = d.get("invert_zoom_wheel", DEFAULT_INVERT_ZOOM_WHEEL)
	_invert_zoom_wheel = bool(raw_iz) if typeof(raw_iz) == TYPE_BOOL else DEFAULT_INVERT_ZOOM_WHEEL
	var raw_ss = d.get("screen_shake_enabled", DEFAULT_SCREEN_SHAKE_ENABLED)
	_screen_shake_enabled = bool(raw_ss) if typeof(raw_ss) == TYPE_BOOL else DEFAULT_SCREEN_SHAKE_ENABLED
	var raw_rf = d.get("reduce_flashes", DEFAULT_REDUCE_FLASHES)
	_reduce_flashes = bool(raw_rf) if typeof(raw_rf) == TYPE_BOOL else DEFAULT_REDUCE_FLASHES
	var raw_hdr = d.get("hdr_bloom_enabled", DEFAULT_HDR_BLOOM_ENABLED)
	_hdr_bloom_enabled = bool(raw_hdr) if typeof(raw_hdr) == TYPE_BOOL else DEFAULT_HDR_BLOOM_ENABLED
	# One-time migration to v13 Frontier CIC Slate palette & starkly lit top-down ship sprites
	if saved_ver < 13:
		_ui_palette = DEFAULT_UI_PALETTE
		_ship_render_mode = DEFAULT_SHIP_RENDER_MODE
		CicThemeType.set_active_palette(_ui_palette)
		CicThemeType.set_colorblind_mode(_colorblind_mode)
		save_settings()
		return
	CicThemeType.set_active_palette(_ui_palette)
	CicThemeType.set_colorblind_mode(_colorblind_mode)


static func save_settings() -> bool:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return false
	if _hotkeys.is_empty():
		_hotkeys = HotkeyConfigType.default_bindings()
	if _dispatch_filters.is_empty():
		_dispatch_filters = DEFAULT_DISPATCH_FILTERS.duplicate()
	if _auto_pause.is_empty():
		_auto_pause = DEFAULT_AUTO_PAUSE.duplicate()
	f.store_string(JSON.stringify({
		"version": 13,
		"text_scale": _text_scale,
		"master_volume": _master_volume,
		"music_volume": _music_volume,
		"sfx_volume": _sfx_volume,
		"chatter_volume": _chatter_volume,
		"chatter_callouts": _chatter_callouts,
		"chatter_sfx": _chatter_sfx,
		"radio_subtitles": _radio_subtitles,
		"music_context_mode": _music_context_mode,
		"music_repeat_one": _music_repeat_one,
		"music_disabled_tracks": _music_disabled_tracks,
		"music_last_tracks": _music_last_tracks,
		"map_preset": _map_preset,
		"ui_palette": _ui_palette,
		"colorblind_mode": _colorblind_mode,
		"hotkeys": _hotkeys,
		"formation_presets": _custom_formation_presets,
		"dispatch_filters": _dispatch_filters,
		"auto_pause": _auto_pause,
		"tactical_flow_mode": _tactical_flow_mode,
		"compact_hud": _compact_hud,
		"oni_dossier_banner_enabled": _oni_dossier_banner_enabled,
		"ship_cad_enabled": _ship_cad_enabled,
		"ship_render_mode": _ship_render_mode,
		"backdrop_intensity": _backdrop_intensity,
		"show_zoom_meter": _show_zoom_meter,
		"music_stingers_enabled": _music_stingers_enabled,
		"window_mode": _window_mode,
		"vsync_enabled": _vsync_enabled,
		"max_fps": _max_fps,
		"msaa_3d": _msaa_3d,
		"edge_scroll_enabled": _edge_scroll_enabled,
		"camera_pan_speed": _camera_pan_speed,
		"camera_zoom_speed": _camera_zoom_speed,
		"invert_zoom_wheel": _invert_zoom_wheel,
		"screen_shake_enabled": _screen_shake_enabled,
		"reduce_flashes": _reduce_flashes,
		"hdr_bloom_enabled": _hdr_bloom_enabled,
	}))
	f.close()
	return true


static func _sanitize_dispatch_filters(raw) -> Dictionary:
	var out: Dictionary = DEFAULT_DISPATCH_FILTERS.duplicate()
	if typeof(raw) == TYPE_DICTIONARY:
		var rd: Dictionary = raw
		for k in DEFAULT_DISPATCH_FILTERS.keys():
			if rd.has(k) and typeof(rd[k]) == TYPE_BOOL:
				out[k] = bool(rd[k])
	return out


static func dispatch_filters() -> Dictionary:
	if not _loaded:
		load_settings()
	if _dispatch_filters.is_empty():
		_dispatch_filters = DEFAULT_DISPATCH_FILTERS.duplicate()
	return _dispatch_filters.duplicate()


static func is_dispatch_category_enabled(cat: String) -> bool:
	var f := dispatch_filters()
	return bool(f.get(cat, true))


static func set_dispatch_category_enabled(cat: String, enabled: bool, persist: bool = true) -> Dictionary:
	if not _loaded:
		load_settings()
	if _dispatch_filters.is_empty():
		_dispatch_filters = DEFAULT_DISPATCH_FILTERS.duplicate()
	if DEFAULT_DISPATCH_FILTERS.has(cat):
		_dispatch_filters[cat] = bool(enabled)
		if persist:
			save_settings()
	return _dispatch_filters.duplicate()


static func set_dispatch_filters(new_map: Dictionary, persist: bool = true) -> Dictionary:
	if not _loaded:
		load_settings()
	_dispatch_filters = _sanitize_dispatch_filters(new_map)
	if persist:
		save_settings()
	return _dispatch_filters.duplicate()


static func _sanitize_auto_pause(raw) -> Dictionary:
	var out: Dictionary = DEFAULT_AUTO_PAUSE.duplicate()
	if typeof(raw) == TYPE_DICTIONARY:
		var rd: Dictionary = raw
		for k in DEFAULT_AUTO_PAUSE.keys():
			if rd.has(k) and typeof(rd[k]) == TYPE_BOOL:
				out[k] = bool(rd[k])
	return out


static func auto_pause_settings() -> Dictionary:
	if not _loaded:
		load_settings()
	if _auto_pause.is_empty():
		_auto_pause = DEFAULT_AUTO_PAUSE.duplicate()
	return _auto_pause.duplicate()


static func is_auto_pause_enabled(key: String) -> bool:
	var m: Dictionary = auto_pause_settings()
	return bool(m.get(key, DEFAULT_AUTO_PAUSE.get(key, false)))


static func set_auto_pause_enabled(key: String, enabled: bool, persist: bool = true) -> Dictionary:
	if not _loaded:
		load_settings()
	if _auto_pause.is_empty():
		_auto_pause = DEFAULT_AUTO_PAUSE.duplicate()
	if DEFAULT_AUTO_PAUSE.has(key):
		_auto_pause[key] = bool(enabled)
		if persist:
			save_settings()
	return _auto_pause.duplicate()


static func set_auto_pause_settings(new_map: Dictionary, persist: bool = true) -> Dictionary:
	if not _loaded:
		load_settings()
	_auto_pause = _sanitize_auto_pause(new_map)
	if persist:
		save_settings()
	return _auto_pause.duplicate()


static func reset_auto_pause(persist: bool = true) -> Dictionary:
	if not _loaded:
		load_settings()
	_auto_pause = DEFAULT_AUTO_PAUSE.duplicate()
	if persist:
		save_settings()
	return _auto_pause.duplicate()


static func is_oni_dossier_banner_enabled() -> bool:
	if not _loaded:
		load_settings()
	return _oni_dossier_banner_enabled


static func set_oni_dossier_banner_enabled(on: bool, persist: bool = true) -> bool:
	if not _loaded:
		load_settings()
	_oni_dossier_banner_enabled = bool(on)
	if persist:
		save_settings()
	return _oni_dossier_banner_enabled


static func text_scale() -> float:
	if not _loaded:
		load_settings()
	return _text_scale


static func set_text_scale(val: float, persist: bool = true) -> float:
	_loaded = true
	var clean_v: float = val if is_finite(val) else DEFAULT_TEXT_SCALE
	_text_scale = clampf(clean_v, MIN_TEXT_SCALE, MAX_TEXT_SCALE)
	if persist:
		save_settings()
	return _text_scale


static func _sanitize_track_id_list(raw) -> Array:
	var out: Array = []
	if typeof(raw) != TYPE_ARRAY:
		return out
	for item in (raw as Array):
		var tid: String = str(item).strip_edges().to_lower().substr(0, 80)
		if tid != "" and not out.has(tid):
			out.append(tid)
		if out.size() >= 128:
			break
	return out


static func master_volume() -> float:
	if not _loaded:
		load_settings()
	return _master_volume


static func set_master_volume(v: float, persist: bool = true) -> float:
	_loaded = true
	var clean_v: float = v if is_finite(v) else DEFAULT_MASTER_VOLUME
	_master_volume = clampf(clean_v, 0.0, 1.0)
	if persist:
		save_settings()
	return _master_volume


static func music_volume() -> float:
	if not _loaded:
		load_settings()
	return _music_volume


static func set_music_volume(v: float, persist: bool = true) -> float:
	_loaded = true
	var clean_v: float = v if is_finite(v) else DEFAULT_MUSIC_VOLUME
	_music_volume = clampf(clean_v, 0.0, 1.0)
	if persist:
		save_settings()
	return _music_volume


static func sfx_volume() -> float:
	if not _loaded:
		load_settings()
	return _sfx_volume


static func set_sfx_volume(v: float, persist: bool = true) -> float:
	_loaded = true
	var clean_v: float = v if is_finite(v) else DEFAULT_SFX_VOLUME
	_sfx_volume = clampf(clean_v, 0.0, 1.0)
	if persist:
		save_settings()
	return _sfx_volume


static func chatter_volume() -> float:
	if not _loaded:
		load_settings()
	return _chatter_volume


static func set_chatter_volume(v: float, persist: bool = true) -> float:
	_loaded = true
	var clean_v: float = v if is_finite(v) else DEFAULT_CHATTER_VOLUME
	_chatter_volume = clampf(clean_v, 0.0, 1.0)
	if persist:
		save_settings()
	return _chatter_volume


static func effective_sfx_volume() -> float:
	return clampf(master_volume() * sfx_volume(), 0.0, 1.0)


static func effective_chatter_volume() -> float:
	return clampf(master_volume() * chatter_volume(), 0.0, 1.0)


static func effective_music_volume() -> float:
	return clampf(master_volume() * music_volume(), 0.0, 1.0)


static func music_context_mode() -> String:
	if not _loaded:
		load_settings()
	return _music_context_mode


static func set_music_context_mode(mode: String, persist: bool = true) -> String:
	_loaded = true
	var clean_m: String = mode.strip_edges().to_lower()
	_music_context_mode = clean_m if clean_m in VALID_MUSIC_CONTEXT_MODES else DEFAULT_MUSIC_CONTEXT_MODE
	if persist:
		save_settings()
	return _music_context_mode


static func music_repeat_one() -> bool:
	if not _loaded:
		load_settings()
	return _music_repeat_one


static func set_music_repeat_one(on: bool, persist: bool = true) -> bool:
	_loaded = true
	_music_repeat_one = bool(on)
	if persist:
		save_settings()
	return _music_repeat_one


static func music_disabled_tracks() -> Array:
	if not _loaded:
		load_settings()
	return _music_disabled_tracks.duplicate()


static func is_music_track_enabled(track_id: String) -> bool:
	if not _loaded:
		load_settings()
	return not _music_disabled_tracks.has(track_id.strip_edges().to_lower())


static func set_music_track_enabled(track_id: String, enabled: bool, persist: bool = true) -> Array:
	_loaded = true
	var tid: String = track_id.strip_edges().to_lower().substr(0, 80)
	if tid != "":
		if enabled:
			_music_disabled_tracks.erase(tid)
		elif not _music_disabled_tracks.has(tid) and _music_disabled_tracks.size() < 128:
			_music_disabled_tracks.append(tid)
		if persist:
			save_settings()
	return _music_disabled_tracks.duplicate()


static func _sanitize_last_tracks(raw) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var rd: Dictionary = raw as Dictionary
	for k in rd.keys():
		var pk: String = str(k).strip_edges().to_lower().substr(0, 64)
		var tid: String = str(rd[k]).strip_edges().to_lower().substr(0, 80)
		if pk != "" and tid != "":
			out[pk] = tid
		if out.size() >= 32:
			break
	return out


static func music_last_track(pool_key: String) -> String:
	if not _loaded:
		load_settings()
	return str(_music_last_tracks.get(pool_key.strip_edges().to_lower(), ""))


static func set_music_last_track(pool_key: String, track_id: String, persist: bool = true) -> void:
	if not _loaded:
		load_settings()
	var pk: String = pool_key.strip_edges().to_lower().substr(0, 64)
	var tid: String = track_id.strip_edges().to_lower().substr(0, 80)
	if pk == "" or tid == "":
		return
	if str(_music_last_tracks.get(pk, "")) == tid:
		return
	_music_last_tracks[pk] = tid
	if persist:
		save_settings()


static func reset_music_settings(persist: bool = true) -> void:
	_loaded = true
	_music_context_mode = DEFAULT_MUSIC_CONTEXT_MODE
	_music_repeat_one = DEFAULT_MUSIC_REPEAT_ONE
	_music_disabled_tracks = []
	_music_last_tracks = {}
	if persist:
		save_settings()


static func chatter_callouts_enabled() -> bool:
	if not _loaded:
		load_settings()
	return _chatter_callouts


static func set_chatter_callouts_enabled(on: bool, persist: bool = true) -> bool:
	_loaded = true
	_chatter_callouts = bool(on)
	if persist:
		save_settings()
	return _chatter_callouts


static func chatter_sfx_enabled() -> bool:
	if not _loaded:
		load_settings()
	return _chatter_sfx


static func set_chatter_sfx_enabled(on: bool, persist: bool = true) -> bool:
	_loaded = true
	_chatter_sfx = bool(on)
	if persist:
		save_settings()
	return _chatter_sfx


static func ship_cad_enabled() -> bool:
	if not _loaded:
		load_settings()
	return _ship_cad_enabled


static func set_ship_cad_enabled(on: bool, persist: bool = true) -> bool:
	_loaded = true
	_ship_cad_enabled = bool(on)
	_ship_render_mode = "cad" if _ship_cad_enabled else "legacy"
	if persist:
		save_settings()
	return _ship_cad_enabled


static func ship_render_mode() -> String:
	if not _loaded:
		load_settings()
	return _ship_render_mode


static func uses_sprite_assets() -> bool:
	var m: String = ship_render_mode()
	return m == "sprite" or m == "roll3d"


static func set_ship_render_mode(mode: String, persist: bool = true) -> String:
	_loaded = true
	var clean_m: String = mode.strip_edges().to_lower()
	_ship_render_mode = clean_m if clean_m in VALID_SHIP_RENDER_MODES else DEFAULT_SHIP_RENDER_MODE
	_ship_cad_enabled = (_ship_render_mode != "legacy")
	if persist:
		save_settings()
	return _ship_render_mode


static func map_preset() -> String:
	if not _loaded:
		load_settings()
	return _map_preset


static func set_map_preset(p: String, persist: bool = true) -> String:
	_loaded = true
	var clean_p := p.strip_edges().to_lower()
	_map_preset = clean_p if clean_p in VALID_MAP_PRESETS else DEFAULT_MAP_PRESET
	if persist:
		save_settings()
	return _map_preset


static func backdrop_intensity() -> String:
	if not _loaded:
		load_settings()
	return _backdrop_intensity


static func set_backdrop_intensity(mode: String, persist: bool = true) -> String:
	_loaded = true
	var clean_m := mode.strip_edges().to_lower()
	_backdrop_intensity = clean_m if clean_m in VALID_BACKDROP_INTENSITIES else DEFAULT_BACKDROP_INTENSITY
	if persist:
		save_settings()
	return _backdrop_intensity


static func backdrop_intensity_mult() -> float:
	match backdrop_intensity():
		"subtle":
			return 0.55
		"vivid":
			return 1.38
		_:
			return 1.0


static func ui_palette() -> String:
	if not _loaded:
		load_settings()
	return _ui_palette


static func set_ui_palette(pid: String, persist: bool = true) -> String:
	_loaded = true
	_ui_palette = CicThemeType.set_active_palette(pid)
	if persist:
		save_settings()
	return _ui_palette


static func colorblind_mode() -> String:
	if not _loaded:
		load_settings()
	return _colorblind_mode


static func set_colorblind_mode(mode: String, persist: bool = true) -> String:
	_loaded = true
	_colorblind_mode = CicThemeType.set_colorblind_mode(mode)
	if persist:
		save_settings()
	return _colorblind_mode


static func tactical_flow_mode() -> String:
	if not _loaded:
		load_settings()
	return _tactical_flow_mode


static func is_continuous_mode() -> bool:
	return tactical_flow_mode() == "continuous"


static func set_tactical_flow_mode(mode: String, persist: bool = true) -> String:
	if not _loaded:
		load_settings()
	var m: String = mode.strip_edges().to_lower()
	_tactical_flow_mode = m if m in VALID_TACTICAL_FLOW_MODES else DEFAULT_TACTICAL_FLOW_MODE
	if persist:
		save_settings()
	return _tactical_flow_mode


static func is_compact_hud() -> bool:
	if not _loaded:
		load_settings()
	return _compact_hud


static func set_compact_hud(enabled: bool, persist: bool = true) -> bool:
	if not _loaded:
		load_settings()
	_compact_hud = enabled
	if persist:
		save_settings()
	return _compact_hud


static func show_zoom_meter() -> bool:
	if not _loaded:
		load_settings()
	return _show_zoom_meter


static func set_show_zoom_meter(enabled: bool, persist: bool = true) -> bool:
	if not _loaded:
		load_settings()
	_show_zoom_meter = enabled
	if persist:
		save_settings()
	return _show_zoom_meter


static func music_stingers_enabled() -> bool:
	if not _loaded:
		load_settings()
	return _music_stingers_enabled


static func set_music_stingers_enabled(enabled: bool, persist: bool = true) -> bool:
	if not _loaded:
		load_settings()
	_music_stingers_enabled = enabled
	if persist:
		save_settings()
	return _music_stingers_enabled


static func window_mode() -> String:
	if not _loaded:
		load_settings()
	return _window_mode


static func set_window_mode(mode: String, persist: bool = true) -> String:
	if not _loaded:
		load_settings()
	var clean_m: String = mode.strip_edges().to_lower()
	_window_mode = clean_m if clean_m in VALID_WINDOW_MODES else DEFAULT_WINDOW_MODE
	if persist:
		save_settings()
	return _window_mode


static func vsync_enabled() -> bool:
	if not _loaded:
		load_settings()
	return _vsync_enabled


static func set_vsync_enabled(enabled: bool, persist: bool = true) -> bool:
	if not _loaded:
		load_settings()
	_vsync_enabled = enabled
	if persist:
		save_settings()
	return _vsync_enabled


static func max_fps() -> int:
	if not _loaded:
		load_settings()
	return _max_fps


static func set_max_fps(fps: int, persist: bool = true) -> int:
	if not _loaded:
		load_settings()
	_max_fps = fps if fps in VALID_MAX_FPS else DEFAULT_MAX_FPS
	if persist:
		save_settings()
	return _max_fps


static func msaa_3d() -> int:
	if not _loaded:
		load_settings()
	return _msaa_3d


static func set_msaa_3d(samples: int, persist: bool = true) -> int:
	if not _loaded:
		load_settings()
	_msaa_3d = samples if samples in VALID_MSAA_3D else DEFAULT_MSAA_3D
	if persist:
		save_settings()
	return _msaa_3d


static func edge_scroll_enabled() -> bool:
	if not _loaded:
		load_settings()
	return _edge_scroll_enabled


static func set_edge_scroll_enabled(enabled: bool, persist: bool = true) -> bool:
	if not _loaded:
		load_settings()
	_edge_scroll_enabled = enabled
	if persist:
		save_settings()
	return _edge_scroll_enabled


static func camera_pan_speed() -> float:
	if not _loaded:
		load_settings()
	return _camera_pan_speed


static func set_camera_pan_speed(val: float, persist: bool = true) -> float:
	if not _loaded:
		load_settings()
	_camera_pan_speed = clampf(val if is_finite(val) else DEFAULT_CAMERA_PAN_SPEED, 0.5, 2.0)
	if persist:
		save_settings()
	return _camera_pan_speed


static func camera_zoom_speed() -> float:
	if not _loaded:
		load_settings()
	return _camera_zoom_speed


static func set_camera_zoom_speed(val: float, persist: bool = true) -> float:
	if not _loaded:
		load_settings()
	_camera_zoom_speed = clampf(val if is_finite(val) else DEFAULT_CAMERA_ZOOM_SPEED, 0.5, 2.0)
	if persist:
		save_settings()
	return _camera_zoom_speed


static func invert_zoom_wheel() -> bool:
	if not _loaded:
		load_settings()
	return _invert_zoom_wheel


static func set_invert_zoom_wheel(enabled: bool, persist: bool = true) -> bool:
	if not _loaded:
		load_settings()
	_invert_zoom_wheel = enabled
	if persist:
		save_settings()
	return _invert_zoom_wheel


static func screen_shake_enabled() -> bool:
	if not _loaded:
		load_settings()
	return _screen_shake_enabled


static func set_screen_shake_enabled(enabled: bool, persist: bool = true) -> bool:
	if not _loaded:
		load_settings()
	_screen_shake_enabled = enabled
	if persist:
		save_settings()
	return _screen_shake_enabled


static func reduce_flashes() -> bool:
	if not _loaded:
		load_settings()
	return _reduce_flashes


static func set_reduce_flashes(enabled: bool, persist: bool = true) -> bool:
	if not _loaded:
		load_settings()
	_reduce_flashes = enabled
	if persist:
		save_settings()
	return _reduce_flashes


static func hdr_bloom_enabled() -> bool:
	if not _loaded:
		load_settings()
	return _hdr_bloom_enabled


static func set_hdr_bloom_enabled(enabled: bool, persist: bool = true) -> bool:
	if not _loaded:
		load_settings()
	_hdr_bloom_enabled = enabled
	if persist:
		save_settings()
	return _hdr_bloom_enabled


static func apply_video_settings() -> void:
	if not _loaded:
		load_settings()
	Engine.max_fps = _max_fps
	if DisplayServer.get_name() == "headless":
		return
	var target_vsync: int = DisplayServer.VSYNC_ENABLED if _vsync_enabled else DisplayServer.VSYNC_DISABLED
	if DisplayServer.window_get_vsync_mode() != target_vsync:
		DisplayServer.window_set_vsync_mode(target_vsync)
	var target_wm: int = DisplayServer.WINDOW_MODE_WINDOWED
	if _window_mode == "fullscreen":
		target_wm = DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	elif _window_mode == "borderless":
		target_wm = DisplayServer.WINDOW_MODE_FULLSCREEN
	if DisplayServer.window_get_mode() != target_wm:
		DisplayServer.window_set_mode(target_wm)


static func radio_subtitles_enabled() -> bool:
	if not _loaded:
		load_settings()
	return _radio_subtitles


static func set_radio_subtitles_enabled(enabled: bool, persist: bool = true) -> bool:
	_loaded = true
	_radio_subtitles = bool(enabled)
	if persist:
		save_settings()
	return _radio_subtitles


static func hotkeys() -> Dictionary:
	if not _loaded:
		load_settings()
	if _hotkeys.is_empty():
		_hotkeys = HotkeyConfigType.default_bindings()
	return _hotkeys


static func hotkey_code(action_id: String) -> int:
	return HotkeyConfigType.keycode_for(hotkeys(), action_id)


static func hotkey_label(action_id: String) -> String:
	return HotkeyConfigType.short_badge(hotkeys(), action_id)


static func hotkey_matches(event: InputEvent, action_id: String) -> bool:
	return HotkeyConfigType.event_matches(event, hotkeys(), action_id)


static func hotkey_held(action_id: String) -> bool:
	return HotkeyConfigType.is_held(hotkeys(), action_id)


static func set_hotkey(action_id: String, keycode: int, persist: bool = true) -> Dictionary:
	_loaded = true
	_hotkeys = HotkeyConfigType.rebind(hotkeys(), action_id, keycode)
	if persist:
		save_settings()
	return _hotkeys


static func reset_hotkeys(persist: bool = true) -> Dictionary:
	_loaded = true
	_hotkeys = HotkeyConfigType.default_bindings()
	if persist:
		save_settings()
	return _hotkeys


static func _sanitize_formation_presets(raw) -> Array:
	var out: Array = []
	if typeof(raw) != TYPE_ARRAY:
		return out
	for item in (raw as Array):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = item
		var nm := str(d.get("name", "")).strip_edges().substr(0, 32)
		var ft := str(d.get("type", "abreast")).strip_edges().to_lower()
		if nm == "" or ft not in VALID_FORMATION_TYPES:
			continue
		var sp := float(d.get("spacing", 10.0))
		if not is_finite(sp):
			sp = 10.0
		sp = clampf(roundf(sp), 2.0, 40.0)
		out.append({"name": nm, "type": ft, "spacing": sp, "builtin": false})
		if out.size() >= 12:
			break
	return out


static func formation_presets() -> Array:
	if not _loaded:
		load_settings()
	var out: Array = []
	for p in DEFAULT_FORMATION_PRESETS:
		out.append((p as Dictionary).duplicate())
	for p in _custom_formation_presets:
		out.append((p as Dictionary).duplicate())
	return out


static func add_formation_preset(preset_name: String, form_type: String, spacing: float, persist: bool = true) -> Array:
	if not _loaded:
		load_settings()
	var nm := preset_name.strip_edges().substr(0, 32)
	var ft := form_type.strip_edges().to_lower()
	if nm == "" or ft not in VALID_FORMATION_TYPES:
		return formation_presets()
	var sp := clampf(roundf(spacing if is_finite(spacing) else 10.0), 2.0, 40.0)
	var replaced := false
	for i in range(_custom_formation_presets.size()):
		if str((_custom_formation_presets[i] as Dictionary).get("name", "")).to_lower() == nm.to_lower():
			_custom_formation_presets[i] = {"name": nm, "type": ft, "spacing": sp, "builtin": false}
			replaced = true
			break
	if not replaced:
		if _custom_formation_presets.size() >= 12:
			_custom_formation_presets.pop_front()
		_custom_formation_presets.append({"name": nm, "type": ft, "spacing": sp, "builtin": false})
	if persist:
		save_settings()
	return formation_presets()


static func scaled_px(base_px: int) -> int:
	return maxi(9, roundi(float(base_px) * text_scale()))


static func build_root_theme() -> Theme:
	var th := Theme.new()
	var s := text_scale()
	var base_sz := maxi(10, roundi(float(BASE_THEME_FONT_SIZE) * s))
	th.default_font_size = base_sz
	th.set_font_size("font_size", "Label", base_sz)
	th.set_font_size("font_size", "Button", base_sz)
	th.set_font_size("font_size", "OptionButton", base_sz)
	th.set_font_size("font_size", "CheckBox", base_sz)
	th.set_font_size("font_size", "LineEdit", base_sz)
	th.set_font_size("font_size", "PopupMenu", base_sz)
	th.set_font_size("font_separator_size", "PopupMenu", maxi(10, roundi(12.0 * s)))
	th.set_font_size("font_size", "SpinBox", base_sz)
	th.set_font_size("font_size", "TextEdit", base_sz)
	th.set_font_size("normal_font_size", "RichTextLabel", maxi(10, roundi(13.0 * s)))
	th.set_font_size("bold_font_size", "RichTextLabel", maxi(10, roundi(13.0 * s)))
	th.set_font_size("italics_font_size", "RichTextLabel", maxi(10, roundi(13.0 * s)))
	th.set_font_size("font_size", "TooltipLabel", maxi(11, roundi(13.0 * s)))
	CicThemeType.apply_cic_theme_styles(th, ui_palette())
	return th


# Apply current text_scale and active CIC theme cleanly across a Control root and all descendants.
# Preserves each control's original baseline override in metadata so repeated adjustments never drift.
static func apply_scale_to_tree(root: Node, apply_root_theme: bool = false) -> void:
	if root == null:
		return
	var s := text_scale()
	if apply_root_theme and root is Control:
		(root as Control).theme = build_root_theme()
	_scale_node_recursive(root, s)
	CicThemeType.refresh_milspec_tree(root)


static func _scale_node_recursive(node: Node, s: float) -> void:
	if node is Control:
		var ctrl: Control = node
		_scale_override(ctrl, "font_size", "_hf_base_fs", s)
		if ctrl is RichTextLabel:
			_scale_override(ctrl, "normal_font_size", "_hf_base_nfs", s)
			_scale_override(ctrl, "bold_font_size", "_hf_base_bfs", s)
			_scale_override(ctrl, "italics_font_size", "_hf_base_ifs", s)
	for child in node.get_children():
		_scale_node_recursive(child, s)


static func _scale_override(ctrl: Control, prop: String, meta_key: String, s: float) -> void:
	if ctrl.has_meta(meta_key):
		var base_v := int(ctrl.get_meta(meta_key))
		ctrl.add_theme_font_size_override(prop, maxi(9, roundi(float(base_v) * s)))
	elif ctrl.has_theme_font_size_override(prop):
		var orig := ctrl.get_theme_font_size(prop)
		ctrl.set_meta(meta_key, orig)
		ctrl.add_theme_font_size_override(prop, maxi(9, roundi(float(orig) * s)))
