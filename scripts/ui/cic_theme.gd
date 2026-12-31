# Build 126 (Phase 1): Unified CIC Color Palette & Milspec Theme Engine.
# Pure RefCounted module with zero SceneTree dependencies (100% headlessly testable).
# Provides 4 selectable naval CIC palettes (Manticoran Navy default, Grayson Protectorate,
# Havenite Republic, Tactical Phosphor) and shared StyleBox / Theme builders for all screens.
class_name CicTheme
extends RefCounted

const DEFAULT_PALETTE := "frontier"
const PALETTE_ORDER: Array[String] = ["frontier", "manticore", "grayson", "haven", "phosphor"]

const REQUIRED_TOKENS: Array[String] = [
	"bg_space",
	"bg_panel",
	"bg_elevated",
	"border_main",
	"border_accent",
	"accent_primary",
	"accent_secondary",
	"alert",
	"good",
	"text_main",
	"text_muted",
	"text_dim",
	"bracket",
	"grid_line",
]

const PALETTES := {
	"frontier": {
		"id": "frontier",
		"label": "Frontier CIC Slate",
		"short": "CIC",
		"subtitle": "Default · Deep Petrol Slate, Seafoam Mint & Kinetic Amber",
		"bg_space": Color(0.024, 0.055, 0.082, 1.0),       # #060e15
		"bg_panel": Color(0.043, 0.086, 0.110, 0.84),      # #0b161c @ 84% glassmorphic
		"bg_elevated": Color(0.067, 0.129, 0.161, 0.90),   # #112129 @ 90%
		"border_main": Color(0.369, 0.788, 0.749, 0.34),   # #5ec9bf @ 34%
		"border_accent": Color(0.455, 0.898, 0.835, 0.88), # #74e5d5 @ 88%
		"accent_primary": Color(0.455, 0.898, 0.835, 1.0), # #74e5d5
		"accent_secondary": Color(0.961, 0.643, 0.165, 1.0), # #f5a42a
		"alert": Color(0.878, 0.353, 0.322, 1.0),          # #e05a52
		"good": Color(0.329, 0.855, 0.647, 1.0),           # #54daa5
		"text_main": Color(0.918, 0.957, 0.957, 1.0),      # #eaf4f4
		"text_muted": Color(0.545, 0.659, 0.682, 1.0),     # #8ba8ae
		"text_dim": Color(0.349, 0.459, 0.486, 1.0),       # #59757c
		"bracket": Color(0.455, 0.898, 0.835, 0.85),       # #74e5d5
		"grid_line": Color(0.369, 0.788, 0.749, 0.042),
	},
	"manticore": {
		"id": "manticore",
		"label": "Manticoran Navy",
		"short": "RMN",
		"subtitle": "Classic · Void Navy, Vector Cyan & Crown Gold",
		"bg_space": Color(0.020, 0.031, 0.059, 1.0),       # #05080f
		"bg_panel": Color(0.035, 0.063, 0.110, 0.94),      # #09101c
		"bg_elevated": Color(0.059, 0.102, 0.173, 0.96),   # #0f1a2c
		"border_main": Color(0.220, 0.741, 0.973, 0.30),   # #38bdf8 @ 30%
		"border_accent": Color(0.220, 0.741, 0.973, 0.85), # #38bdf8 @ 85%
		"accent_primary": Color(0.220, 0.741, 0.973, 1.0), # #38bdf8
		"accent_secondary": Color(0.961, 0.620, 0.043, 1.0), # #f59e0b
		"alert": Color(0.957, 0.247, 0.369, 1.0),          # #f43f5e
		"good": Color(0.204, 0.827, 0.600, 1.0),           # #34d399
		"text_main": Color(0.945, 0.961, 0.976, 1.0),      # #f1f5f9
		"text_muted": Color(0.580, 0.639, 0.722, 1.0),     # #94a3b8
		"text_dim": Color(0.392, 0.455, 0.545, 1.0),       # #64748b
		"bracket": Color(0.220, 0.741, 0.973, 0.95),       # #38bdf8
		"grid_line": Color(0.220, 0.741, 0.973, 0.06),
	},
	"grayson": {
		"id": "grayson",
		"label": "Grayson Protectorate",
		"short": "GSN",
		"subtitle": "Stealth Charcoal, Protector Jade & Dark Bronze",
		"bg_space": Color(0.031, 0.043, 0.051, 1.0),       # #080b0d
		"bg_panel": Color(0.063, 0.078, 0.094, 0.95),      # #101418
		"bg_elevated": Color(0.098, 0.122, 0.141, 0.97),   # #191f24
		"border_main": Color(0.851, 0.467, 0.024, 0.36),   # #d97706 @ 36%
		"border_accent": Color(0.851, 0.467, 0.024, 0.88), # #d97706 @ 88%
		"accent_primary": Color(0.176, 0.831, 0.749, 1.0), # #2dd4bf
		"accent_secondary": Color(0.961, 0.620, 0.043, 1.0), # #f59e0b
		"alert": Color(0.863, 0.149, 0.149, 1.0),          # #dc2626
		"good": Color(0.063, 0.725, 0.506, 1.0),           # #10b981
		"text_main": Color(0.945, 0.961, 0.976, 1.0),      # #f1f5f9
		"text_muted": Color(0.612, 0.639, 0.686, 1.0),     # #9ca3af
		"text_dim": Color(0.420, 0.447, 0.502, 1.0),       # #6b7280
		"bracket": Color(0.961, 0.620, 0.043, 0.95),       # #f59e0b
		"grid_line": Color(0.851, 0.467, 0.024, 0.06),
	},
	"haven": {
		"id": "haven",
		"label": "Havenite Republic",
		"short": "PRN",
		"subtitle": "Obsidian Ash, Cool Steel & State Crimson",
		"bg_space": Color(0.039, 0.035, 0.047, 1.0),       # #0a090c
		"bg_panel": Color(0.082, 0.059, 0.075, 0.95),      # #150f13
		"bg_elevated": Color(0.125, 0.090, 0.114, 0.97),   # #20171d
		"border_main": Color(0.937, 0.267, 0.267, 0.34),   # #ef4444 @ 34%
		"border_accent": Color(0.973, 0.443, 0.443, 0.88), # #f87171 @ 88%
		"accent_primary": Color(0.576, 0.773, 0.992, 1.0), # #93c5fd
		"accent_secondary": Color(0.984, 0.749, 0.141, 1.0), # #fbbf24
		"alert": Color(0.937, 0.267, 0.267, 1.0),          # #ef4444
		"good": Color(0.290, 0.871, 0.502, 1.0),           # #4ade80
		"text_main": Color(0.973, 0.980, 0.988, 1.0),      # #f8fafc
		"text_muted": Color(0.631, 0.631, 0.667, 1.0),     # #a1a1aa
		"text_dim": Color(0.443, 0.443, 0.478, 1.0),       # #71717a
		"bracket": Color(0.937, 0.267, 0.267, 0.95),       # #ef4444
		"grid_line": Color(0.937, 0.267, 0.267, 0.055),
	},
	"phosphor": {
		"id": "phosphor",
		"label": "Tactical Phosphor",
		"short": "CRT",
		"subtitle": "Cathode Void, Monochrome Emerald & Amber Strobe",
		"bg_space": Color(0.012, 0.027, 0.016, 1.0),       # #030704
		"bg_panel": Color(0.020, 0.063, 0.039, 0.95),      # #05100a
		"bg_elevated": Color(0.035, 0.102, 0.063, 0.97),   # #091a10
		"border_main": Color(0.204, 0.827, 0.600, 0.36),   # #34d399 @ 36%
		"border_accent": Color(0.063, 0.725, 0.506, 0.90), # #10b981 @ 90%
		"accent_primary": Color(0.431, 0.906, 0.718, 1.0), # #6ee7b7
		"accent_secondary": Color(0.988, 0.827, 0.302, 1.0), # #fcd34d
		"alert": Color(0.973, 0.443, 0.443, 1.0),          # #f87171
		"good": Color(0.204, 0.827, 0.600, 1.0),           # #34d399
		"text_main": Color(0.925, 0.992, 0.961, 1.0),      # #ecfdf5
		"text_muted": Color(0.525, 0.937, 0.675, 1.0),     # #86efac
		"text_dim": Color(0.294, 0.478, 0.384, 1.0),       # #4b7a62
		"bracket": Color(0.063, 0.725, 0.506, 0.95),       # #10b981
		"grid_line": Color(0.204, 0.827, 0.600, 0.06),
	},
}

static var _active_palette := DEFAULT_PALETTE
const DEFAULT_COLORBLIND_MODE := "off"
const VALID_COLORBLIND_MODES: Array[String] = ["off", "deuteranopia", "protanopia", "tritanopia"]
static var _colorblind_mode := DEFAULT_COLORBLIND_MODE

const COLORBLIND_TOKEN_OVERRIDES := {
	"deuteranopia": {
		"good": Color(0.32, 0.78, 1.00, 1.0),
		"alert": Color(1.00, 0.56, 0.14, 1.0),
		"accent_primary": Color(0.34, 0.76, 1.00, 1.0),
		"accent_secondary": Color(0.98, 0.78, 0.24, 1.0),
	},
	"protanopia": {
		"good": Color(0.30, 0.76, 1.00, 1.0),
		"alert": Color(1.00, 0.62, 0.12, 1.0),
		"accent_primary": Color(0.32, 0.75, 1.00, 1.0),
		"accent_secondary": Color(1.00, 0.80, 0.26, 1.0),
	},
	"tritanopia": {
		"good": Color(0.24, 0.90, 0.82, 1.0),
		"alert": Color(1.00, 0.28, 0.52, 1.0),
		"accent_primary": Color(0.26, 0.88, 0.84, 1.0),
		"accent_secondary": Color(1.00, 0.44, 0.58, 1.0),
	},
}

const COLORBLIND_FRIENDLY_PALETTES := {
	"deuteranopia": [
		Color(0.28, 0.74, 1.00), Color(0.46, 0.84, 1.00), Color(0.22, 0.60, 0.98), Color(0.56, 0.88, 1.00),
		Color(0.34, 0.68, 0.98), Color(0.40, 0.80, 0.98), Color(0.26, 0.64, 0.95), Color(0.52, 0.82, 1.00),
	],
	"protanopia": [
		Color(0.26, 0.72, 1.00), Color(0.44, 0.82, 1.00), Color(0.20, 0.58, 0.98), Color(0.54, 0.86, 1.00),
		Color(0.32, 0.66, 0.98), Color(0.38, 0.78, 0.98), Color(0.24, 0.62, 0.95), Color(0.50, 0.80, 1.00),
	],
	"tritanopia": [
		Color(0.20, 0.88, 0.82), Color(0.36, 0.94, 0.88), Color(0.16, 0.78, 0.76), Color(0.48, 0.96, 0.90),
		Color(0.24, 0.84, 0.80), Color(0.32, 0.90, 0.86), Color(0.18, 0.80, 0.78), Color(0.42, 0.92, 0.88),
	],
}

const COLORBLIND_HOSTILE_PALETTES := {
	"deuteranopia": [
		Color(1.00, 0.56, 0.14), Color(1.00, 0.70, 0.22), Color(0.96, 0.46, 0.10), Color(1.00, 0.78, 0.28),
		Color(0.98, 0.52, 0.16), Color(1.00, 0.64, 0.18), Color(0.94, 0.42, 0.12), Color(1.00, 0.74, 0.26),
	],
	"protanopia": [
		Color(1.00, 0.60, 0.12), Color(1.00, 0.74, 0.22), Color(0.96, 0.50, 0.10), Color(1.00, 0.82, 0.30),
		Color(0.98, 0.56, 0.14), Color(1.00, 0.68, 0.18), Color(0.94, 0.46, 0.12), Color(1.00, 0.78, 0.26),
	],
	"tritanopia": [
		Color(1.00, 0.28, 0.52), Color(1.00, 0.44, 0.64), Color(0.92, 0.20, 0.44), Color(1.00, 0.52, 0.70),
		Color(0.96, 0.26, 0.48), Color(1.00, 0.36, 0.58), Color(0.88, 0.18, 0.40), Color(1.00, 0.46, 0.66),
	],
}


static func sanitize_colorblind_mode(mode: String) -> String:
	var clean_m := mode.strip_edges().to_lower()
	return clean_m if clean_m in VALID_COLORBLIND_MODES else DEFAULT_COLORBLIND_MODE


static func colorblind_mode() -> String:
	return _colorblind_mode


static func set_colorblind_mode(mode: String) -> String:
	_colorblind_mode = sanitize_colorblind_mode(mode)
	return _colorblind_mode


static func tactical_ship_palette(hostile: bool) -> Array:
	if _colorblind_mode == "off":
		return []
	var src: Dictionary = COLORBLIND_HOSTILE_PALETTES if hostile else COLORBLIND_FRIENDLY_PALETTES
	if src.has(_colorblind_mode):
		return src[_colorblind_mode] as Array
	return []


static func is_valid_palette(pid: String) -> bool:
	var clean_id := pid.strip_edges().to_lower()
	return PALETTES.has(clean_id)


static func sanitize_palette(pid: String) -> String:
	var clean_id := pid.strip_edges().to_lower()
	return clean_id if PALETTES.has(clean_id) else DEFAULT_PALETTE


static func active_palette() -> String:
	return _active_palette


static func set_active_palette(pid: String) -> String:
	_active_palette = sanitize_palette(pid)
	return _active_palette


static var _cb_palette_cache: Dictionary = {}


static func palette_def(pid: String = "") -> Dictionary:
	var use_id := _active_palette if pid == "" else sanitize_palette(pid)
	var base: Dictionary = PALETTES[use_id] as Dictionary
	if _colorblind_mode == "off" or not COLORBLIND_TOKEN_OVERRIDES.has(_colorblind_mode):
		return base
	var ckey: String = use_id + "|" + _colorblind_mode
	if _cb_palette_cache.has(ckey):
		return _cb_palette_cache[ckey] as Dictionary
	var merged: Dictionary = base.duplicate()
	var ov: Dictionary = COLORBLIND_TOKEN_OVERRIDES[_colorblind_mode] as Dictionary
	for k in ov.keys():
		merged[k] = ov[k]
	_cb_palette_cache[ckey] = merged
	return merged


static func palette_label(pid: String = "") -> String:
	var pd: Dictionary = palette_def(pid)
	return str(pd.get("label", "Manticoran Navy"))


static func palette_subtitle(pid: String = "") -> String:
	var pd: Dictionary = palette_def(pid)
	return str(pd.get("subtitle", ""))


static func palette_short(pid: String = "") -> String:
	var pd: Dictionary = palette_def(pid)
	return str(pd.get("short", "RMN"))


static func token(key: String, pid: String = "") -> Color:
	if _colorblind_mode != "off" and COLORBLIND_TOKEN_OVERRIDES.has(_colorblind_mode):
		var cb_map: Dictionary = COLORBLIND_TOKEN_OVERRIDES[_colorblind_mode] as Dictionary
		if cb_map.has(key):
			var cb_val = cb_map[key]
			if cb_val is Color:
				return cb_val as Color
	var pd: Dictionary = palette_def(pid)
	var val = pd.get(key, Color.WHITE)
	return val as Color if val is Color else Color.WHITE


static func hex_token(key: String, pid: String = "") -> String:
	return "#" + token(key, pid).to_html(false)


static func make_panel_style(elevated: bool = false, accent_border: bool = false, pad_h: float = 12.0, pad_v: float = 10.0, pid: String = "") -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = token("bg_elevated" if elevated else "bg_panel", pid)
	sb.border_color = token("border_accent" if accent_border else "border_main", pid)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(1)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func make_header_bar_style(pad_h: float = 10.0, pad_v: float = 4.0, pid: String = "") -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	var accent_c: Color = token("accent_primary", pid)
	var bg_base: Color = token("bg_elevated", pid)
	sb.bg_color = bg_base.lerp(accent_c, 0.22)
	sb.bg_color.a = 0.95
	sb.border_color = Color(accent_c.r, accent_c.g, accent_c.b, 0.55)
	sb.border_width_bottom = 1
	sb.set_corner_radius_all(0)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func make_button_style(state_kind: String = "normal", highlighted: bool = false, pid: String = "") -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	var bg_base: Color = token("bg_elevated", pid)
	var accent_c: Color = token("accent_primary", pid)
	var border_c: Color = token("border_accent" if highlighted else "border_main", pid)
	match state_kind:
		"hover":
			sb.bg_color = bg_base.lerp(accent_c, 0.18)
			sb.bg_color.a = 0.96
			sb.border_color = token("border_accent", pid)
		"pressed":
			sb.bg_color = bg_base.lerp(accent_c, 0.30)
			sb.bg_color.a = 0.98
			sb.border_color = accent_c
		"disabled":
			sb.bg_color = Color(bg_base.r, bg_base.g, bg_base.b, 0.45)
			sb.border_color = Color(border_c.r, border_c.g, border_c.b, 0.18)
		_:
			sb.bg_color = bg_base.lerp(accent_c, 0.12) if highlighted else bg_base
			sb.bg_color.a = 0.92
			sb.border_color = border_c
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(1)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	return sb


static func make_separator_style(pid: String = "") -> StyleBoxLine:
	var sl := StyleBoxLine.new()
	sl.color = token("border_main", pid)
	sl.thickness = 1
	return sl


static func apply_cic_theme_styles(th: Theme, pid: String = "") -> void:
	if th == null:
		return
	th.default_font = regular_font()
	var use_id := _active_palette if pid == "" else sanitize_palette(pid)
	var text_main: Color = token("text_main", use_id)
	var text_dim: Color = token("text_dim", use_id)
	var accent_c: Color = token("accent_primary", use_id)

	var btn_norm := make_button_style("normal", false, use_id)
	var btn_hov := make_button_style("hover", false, use_id)
	var btn_prs := make_button_style("pressed", true, use_id)
	var btn_dis := make_button_style("disabled", false, use_id)

	for cls_name in ["Button", "OptionButton", "CheckBox"]:
		th.set_stylebox("normal", cls_name, btn_norm)
		th.set_stylebox("hover", cls_name, btn_hov)
		th.set_stylebox("pressed", cls_name, btn_prs)
		th.set_stylebox("focus", cls_name, btn_hov)
		th.set_stylebox("disabled", cls_name, btn_dis)
		th.set_color("font_color", cls_name, text_main)
		th.set_color("font_hover_color", cls_name, Color.WHITE)
		th.set_color("font_pressed_color", cls_name, accent_c)
		th.set_color("font_disabled_color", cls_name, text_dim)
		th.set_font("font", cls_name, bold_font())

	var panel_sb := make_panel_style(false, false, 10.0, 8.0, use_id)
	th.set_stylebox("panel", "PanelContainer", panel_sb)
	th.set_stylebox("panel", "PopupMenu", make_panel_style(true, true, 8.0, 6.0, use_id))
	th.set_stylebox("hover", "PopupMenu", btn_hov)
	th.set_color("font_color", "PopupMenu", text_main)
	th.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	th.set_color("font_separator_color", "PopupMenu", accent_c)

	var tip_sb := make_panel_style(true, true, 8.0, 6.0, use_id)
	th.set_stylebox("panel", "TooltipPanel", tip_sb)
	th.set_color("font_color", "TooltipLabel", text_main)

	var edit_sb := make_panel_style(true, false, 8.0, 4.0, use_id)
	th.set_stylebox("normal", "LineEdit", edit_sb)
	th.set_stylebox("focus", "LineEdit", make_panel_style(true, true, 8.0, 4.0, use_id))
	th.set_color("font_color", "LineEdit", text_main)

	var sep_sb := make_separator_style(use_id)
	th.set_stylebox("separator", "HSeparator", sep_sb)
	var vsep_sb := StyleBoxLine.new()
	vsep_sb.color = token("border_main", use_id)
	vsep_sb.thickness = 1
	vsep_sb.vertical = true
	th.set_stylebox("separator", "VSeparator", vsep_sb)

	th.set_color("font_color", "Label", text_main)
	th.set_font("normal_font", "RichTextLabel", regular_font())
	th.set_font("bold_font", "RichTextLabel", bold_font())
	th.set_font("font", "TabBar", bold_font())


static func refresh_milspec_tree(root: Node) -> void:
	if root == null:
		return
	if root.has_method("refresh_cic_theme"):
		root.call("refresh_cic_theme")
	for child in root.get_children():
		refresh_milspec_tree(child)


const FONT_SANS_BOLD_PATH := "res://assets/fonts/Rajdhani-Bold.ttf"
const FONT_SANS_REG_PATH := "res://assets/fonts/Rajdhani-SemiBold.ttf"
const FONT_MONO_REG_PATH := "res://assets/fonts/JetBrainsMono-Regular.ttf"
const FONT_MONO_BOLD_PATH := "res://assets/fonts/JetBrainsMono-Bold.ttf"

static var _bold_font: Font = null
static var _regular_font: Font = null
static var _mono_font: Font = null
static var _mono_bold_font: Font = null


static func clear_static_caches() -> void:
	_bold_font = null
	_regular_font = null
	_mono_font = null
	_mono_bold_font = null
	_cb_palette_cache.clear()


static func _load_bundled_font(res_path: String) -> Font:
	if ResourceLoader.exists(res_path):
		var loaded: Variant = load(res_path)
		if loaded is Font:
			return loaded as Font
	var ff := FontFile.new()
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path) and ff.load_dynamic_font(abs_path) == OK:
		ff.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		ff.generate_mipmaps = true
		ff.hinting = TextServer.HINTING_LIGHT
		ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
		return ff
	return null


static func bold_font() -> Font:
	if _bold_font == null:
		_bold_font = _load_bundled_font(FONT_SANS_BOLD_PATH)
		if _bold_font == null:
			var sf := SystemFont.new()
			sf.font_names = PackedStringArray(["Inter", "SF Pro Display", "Segoe UI", "Helvetica Neue", "Arial", "sans-serif"])
			sf.font_weight = 700
			sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
			sf.generate_mipmaps = true
			sf.hinting = TextServer.HINTING_LIGHT
			sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
			_bold_font = sf
	return _bold_font


static func regular_font() -> Font:
	if _regular_font == null:
		_regular_font = _load_bundled_font(FONT_SANS_REG_PATH)
		if _regular_font == null:
			var sf := SystemFont.new()
			sf.font_names = PackedStringArray(["Inter", "SF Pro Text", "Segoe UI", "Helvetica Neue", "Arial", "sans-serif"])
			sf.font_weight = 400
			sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
			sf.generate_mipmaps = true
			sf.hinting = TextServer.HINTING_LIGHT
			sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
			_regular_font = sf
	return _regular_font


static func mono_font() -> Font:
	if _mono_font == null:
		_mono_font = _load_bundled_font(FONT_MONO_REG_PATH)
		if _mono_font == null:
			var sf := SystemFont.new()
			sf.font_names = PackedStringArray(["JetBrains Mono", "SF Mono", "Menlo", "Consolas", "monospace"])
			sf.font_weight = 400
			sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
			sf.generate_mipmaps = true
			sf.hinting = TextServer.HINTING_LIGHT
			_mono_font = sf
	return _mono_font


static func mono_bold_font() -> Font:
	if _mono_bold_font == null:
		_mono_bold_font = _load_bundled_font(FONT_MONO_BOLD_PATH)
		if _mono_bold_font == null:
			_mono_bold_font = mono_font()
	return _mono_bold_font


static func apply_mono(ctrl: Control, bold: bool = false) -> void:
	if ctrl == null:
		return
	var f: Font = mono_bold_font() if bold else mono_font()
	if ctrl is RichTextLabel:
		ctrl.add_theme_font_override("normal_font", f)
		ctrl.add_theme_font_override("bold_font", mono_bold_font())
	else:
		ctrl.add_theme_font_override("font", f)


static func apply_bold(ctrl: Control) -> void:
	if ctrl == null:
		return
	if ctrl is RichTextLabel:
		ctrl.add_theme_font_override("normal_font", bold_font())
		ctrl.add_theme_font_override("bold_font", bold_font())
	else:
		ctrl.add_theme_font_override("font", bold_font())


# Build 372 (AAA Polish #11): Crisp, non-blocking cubic modal entrance tween (safe in headless mode).
static func tween_modal_open(card: Control, dim: Control = null, duration: float = 0.16) -> void:
	if card == null or not card.is_inside_tree():
		return
	if DisplayServer.get_name() == "headless":
		card.modulate.a = 1.0
		card.scale = Vector2.ONE
		if dim != null:
			dim.modulate.a = 1.0
		return
	card.pivot_offset = card.size * 0.5
	card.modulate.a = 0.0
	card.scale = Vector2(0.965, 0.965)
	var tw: Tween = card.create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, duration)
	tw.tween_property(card, "scale", Vector2.ONE, duration)
	if dim != null and dim.is_inside_tree():
		dim.modulate.a = 0.0
		tw.tween_property(dim, "modulate:a", 1.0, duration * 0.85)

