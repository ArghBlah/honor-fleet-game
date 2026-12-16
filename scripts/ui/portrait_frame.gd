# Build 158: Reusable 4:5 CIC Oil-on-Linen Character Portrait Frame Widget.
# Displays raster portraits from PortraitLibrary with a sleek CIC silhouette fallback when ungenerated.
class_name PortraitFrame
extends PanelContainer

const PortraitLibraryType = preload("res://scripts/ui/portrait_library.gd")

var _tex_rect: TextureRect
var _fallback: _FallbackBust
var _badge_lbl: Label


class _FallbackBust extends Control:
	var accent: Color = Color(0.35, 0.80, 0.96)
	var initials: String = "CO"

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 10.0 or h < 10.0:
			return
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.04, 0.07, 0.12, 0.96), true)
		# Subtle horizontal CIC scanlines
		var y := 2.0
		while y < h:
			draw_line(Vector2(0.0, y), Vector2(w, y), Color(accent.r, accent.g, accent.b, 0.07), 1.0)
			y += 4.0
		# Stylized head + shoulders bust silhouette
		var cx := w * 0.5
		var head_r := minf(w * 0.23, h * 0.18)
		var head_y := h * 0.36
		var sil_col := Color(accent.r * 0.42, accent.g * 0.42, accent.b * 0.42, 0.82)
		var rim_col := Color(accent.r, accent.g, accent.b, 0.62)
		draw_circle(Vector2(cx, head_y), head_r, sil_col)
		draw_arc(Vector2(cx, head_y), head_r, 0.0, TAU, 20, rim_col, 1.0)
		var sh_top := head_y + head_r + 2.0
		var sh_pts := PackedVector2Array([
			Vector2(w * 0.12, h),
			Vector2(w * 0.18, sh_top + h * 0.12),
			Vector2(cx - head_r * 0.55, sh_top),
			Vector2(cx + head_r * 0.55, sh_top),
			Vector2(w * 0.82, sh_top + h * 0.12),
			Vector2(w * 0.88, h),
		])
		draw_colored_polygon(sh_pts, sil_col)
		draw_polyline(sh_pts, rim_col, 1.0)
		var font := ThemeDB.fallback_font
		if font != null and initials != "":
			var fsize := clampi(int(roundf(w * 0.26)), 8, 13)
			draw_string(font, Vector2(0.0, h - 4.0), initials, HORIZONTAL_ALIGNMENT_CENTER, w, fsize, Color(accent.r, accent.g, accent.b, 0.92))


func _init() -> void:
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_PASS


func _ensure_nodes() -> void:
	if _tex_rect != null:
		return
	var host := Control.new()
	host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(host)

	_fallback = _FallbackBust.new()
	_fallback.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(_fallback)

	_tex_rect = TextureRect.new()
	_tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(_tex_rect)

	_badge_lbl = Label.new()
	_badge_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_badge_lbl.offset_left = -16.0
	_badge_lbl.offset_bottom = 14.0
	_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_badge_lbl.add_theme_font_size_override("font_size", 9)
	_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(_badge_lbl)


static func _initials_for(display_name: String) -> String:
	var parts := display_name.strip_edges().split(" ", false)
	if parts.is_empty():
		return "CO"
	if parts.size() == 1:
		return parts[0].left(2).to_upper()
	var first_ch := parts[0].left(1)
	var last_ch := parts[parts.size() - 1].left(1)
	return (first_ch + last_ch).to_upper()


func configure(portrait_id: String, faction_id: String, display_name: String, border_col: Color, frame_size: Vector2 = Vector2(40.0, 50.0), is_scarred: bool = false, is_spotlight: bool = false) -> void:
	_ensure_nodes()
	custom_minimum_size = frame_size
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.09, 0.96)
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 2
	sb.content_margin_right = 2
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	add_theme_stylebox_override("panel", sb)

	var tex := PortraitLibraryType.load_portrait_texture(portrait_id, faction_id, is_scarred)
	if tex != null:
		_tex_rect.texture = tex
		_tex_rect.visible = true
		_fallback.visible = false
	else:
		_tex_rect.texture = null
		_tex_rect.visible = false
		_fallback.accent = border_col
		_fallback.initials = _initials_for(display_name)
		_fallback.visible = true
		_fallback.queue_redraw()

	if is_scarred:
		_badge_lbl.text = "!"
		_badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
		_badge_lbl.visible = true
	elif is_spotlight:
		_badge_lbl.text = "★"
		_badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38))
		_badge_lbl.visible = true
	else:
		_badge_lbl.visible = false
