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
const DEFAULT_SFX_VOLUME := 0.85
const DEFAULT_CHATTER_CALLOUTS := true
const DEFAULT_CHATTER_SFX := true
const DEFAULT_MAP_PRESET := "clean"
const VALID_MAP_PRESETS := ["clean", "minimal", "full"]
const DEFAULT_UI_PALETTE := "frontier"
const DEFAULT_SHIP_CAD := true
const DEFAULT_SHIP_RENDER_MODE := "sprite"
const VALID_SHIP_RENDER_MODES := ["cad", "sprite", "legacy"]
const DEFAULT_BACKDROP_INTENSITY := "standard"
const VALID_BACKDROP_INTENSITIES := ["subtle", "standard", "vivid"]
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
static var _sfx_volume := DEFAULT_SFX_VOLUME
static var _chatter_callouts := DEFAULT_CHATTER_CALLOUTS
static var _chatter_sfx := DEFAULT_CHATTER_SFX
static var _map_preset := DEFAULT_MAP_PRESET
static var _ui_palette := DEFAULT_UI_PALETTE
static var _hotkeys: Dictionary = {}
static var _custom_formation_presets: Array = []
static var _dispatch_filters: Dictionary = {}
static var _oni_dossier_banner_enabled := true
static var _ship_cad_enabled := DEFAULT_SHIP_CAD
static var _ship_render_mode := DEFAULT_SHIP_RENDER_MODE
static var _backdrop_intensity := DEFAULT_BACKDROP_INTENSITY


static func load_settings() -> void:
	_loaded = true
	_text_scale = DEFAULT_TEXT_SCALE
	_sfx_volume = DEFAULT_SFX_VOLUME
	_chatter_callouts = DEFAULT_CHATTER_CALLOUTS
	_chatter_sfx = DEFAULT_CHATTER_SFX
	_map_preset = DEFAULT_MAP_PRESET
	_ui_palette = DEFAULT_UI_PALETTE
	_hotkeys = HotkeyConfigType.default_bindings()
	_custom_formation_presets = []
	_dispatch_filters = DEFAULT_DISPATCH_FILTERS.duplicate()
	_oni_dossier_banner_enabled = true
	_ship_cad_enabled = DEFAULT_SHIP_CAD
	_ship_render_mode = DEFAULT_SHIP_RENDER_MODE
	_backdrop_intensity = DEFAULT_BACKDROP_INTENSITY
	CicThemeType.set_active_palette(_ui_palette)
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
	var raw_vol: float = float(d.get("sfx_volume", DEFAULT_SFX_VOLUME))
	if is_finite(raw_vol):
		_sfx_volume = clampf(raw_vol, 0.0, 1.0)
	else:
		_sfx_volume = DEFAULT_SFX_VOLUME
	var raw_callouts = d.get("chatter_callouts", DEFAULT_CHATTER_CALLOUTS)
	_chatter_callouts = bool(raw_callouts) if typeof(raw_callouts) == TYPE_BOOL else DEFAULT_CHATTER_CALLOUTS
	var raw_csfx = d.get("chatter_sfx", DEFAULT_CHATTER_SFX)
	_chatter_sfx = bool(raw_csfx) if typeof(raw_csfx) == TYPE_BOOL else DEFAULT_CHATTER_SFX
	var raw_mp := str(d.get("map_preset", DEFAULT_MAP_PRESET)).strip_edges().to_lower()
	_map_preset = raw_mp if raw_mp in VALID_MAP_PRESETS else DEFAULT_MAP_PRESET
	var saved_ver: int = int(d.get("version", 0))
	_ui_palette = CicThemeType.sanitize_palette(str(d.get("ui_palette", DEFAULT_UI_PALETTE)))
	_hotkeys = HotkeyConfigType.sanitize_bindings(d.get("hotkeys", {}))
	_custom_formation_presets = _sanitize_formation_presets(d.get("formation_presets", []))
	_dispatch_filters = _sanitize_dispatch_filters(d.get("dispatch_filters", {}))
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
	# One-time migration to v13 Frontier CIC Slate palette & starkly lit top-down ship sprites
	if saved_ver < 13:
		_ui_palette = DEFAULT_UI_PALETTE
		_ship_render_mode = DEFAULT_SHIP_RENDER_MODE
		CicThemeType.set_active_palette(_ui_palette)
		save_settings()
		return
	CicThemeType.set_active_palette(_ui_palette)


static func save_settings() -> bool:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return false
	if _hotkeys.is_empty():
		_hotkeys = HotkeyConfigType.default_bindings()
	if _dispatch_filters.is_empty():
		_dispatch_filters = DEFAULT_DISPATCH_FILTERS.duplicate()
	f.store_string(JSON.stringify({
		"version": 13,
		"text_scale": _text_scale,
		"sfx_volume": _sfx_volume,
		"chatter_callouts": _chatter_callouts,
		"chatter_sfx": _chatter_sfx,
		"map_preset": _map_preset,
		"ui_palette": _ui_palette,
		"hotkeys": _hotkeys,
		"formation_presets": _custom_formation_presets,
		"dispatch_filters": _dispatch_filters,
		"oni_dossier_banner_enabled": _oni_dossier_banner_enabled,
		"ship_cad_enabled": _ship_cad_enabled,
		"ship_render_mode": _ship_render_mode,
		"backdrop_intensity": _backdrop_intensity,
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
