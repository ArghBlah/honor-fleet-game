# Build 158 / 159: Reusable 4:5 CIC Oil-on-Linen Character Portrait Frame Widget.
# Displays raster portraits from PortraitLibrary with a sleek CIC silhouette fallback,
# live Godot procedural scar/WIA visual overlays, subtle per-officer rim-light variation,
# and a rich 160x200 Hover-Popout Character Dossier Card via _make_custom_tooltip().
class_name PortraitFrame
extends PanelContainer

const PortraitLibraryType = preload("res://scripts/ui/portrait_library.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")

var _host: Control
var _tex_rect: TextureRect
var _fallback: _FallbackBust
var _overlay: _PortraitOverlay
var _badge_lbl: Label

var _portrait_id: String = ""
var _faction_id: String = ""
var _display_name: String = ""
var _border_col: Color = Color(0.35, 0.80, 0.96)
var _is_scarred: bool = false
var _is_spotlight: bool = false
var _is_wia: bool = false
var _variant_seed: String = ""
var _dossier: Dictionary = {}
var _fill_height_aspect: bool = false
var _fill_min_w: float = 96.0
var _fill_max_w: float = 190.0


class _FallbackBust extends Control:
	var accent: Color = Color(0.35, 0.80, 0.96)
	var initials: String = "CO"

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 10.0 or h < 10.0:
			return
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.04, 0.07, 0.12, 0.96), true)
		var y := 2.0
		while y < h:
			draw_line(Vector2(0.0, y), Vector2(w, y), Color(accent.r, accent.g, accent.b, 0.07), 1.0)
			y += 4.0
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
			var fsize := clampi(int(roundf(w * 0.26)), 8, 16)
			draw_string(font, Vector2(0.0, h - 5.0), initials, HORIZONTAL_ALIGNMENT_CENTER, w, fsize, Color(accent.r, accent.g, accent.b, 0.92))


class _PortraitOverlay extends Control:
	var show_scar: bool = false
	var is_wia: bool = false
	var variant_hash: int = 0
	var has_texture: bool = false
	var ribbon_text: String = ""
	var ribbon_col: Color = Color(0.82, 0.94, 1.0)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 12.0 or h < 12.0:
			return

		# Subtle per-officer rim-light tint along the portrait border so shared base portraits feel distinct
		if has_texture and variant_hash != 0:
			var tint_mode := variant_hash % 5
			var rim_col := Color(0.0, 0.0, 0.0, 0.0)
			if tint_mode == 1:
				rim_col = Color(0.96, 0.72, 0.34, 0.14)
			elif tint_mode == 2:
				rim_col = Color(0.32, 0.80, 0.98, 0.14)
			elif tint_mode == 3:
				rim_col = Color(0.86, 0.38, 0.36, 0.12)
			elif tint_mode == 4:
				rim_col = Color(0.45, 0.90, 0.68, 0.12)
			if rim_col.a > 0.0:
				var strip_w := maxf(2.0, w * 0.07)
				if (variant_hash / 5) % 2 == 0:
					draw_rect(Rect2(0.0, 0.0, strip_w, h), rim_col, true)
				else:
					draw_rect(Rect2(w - strip_w, 0.0, strip_w, h), rim_col, true)

		# Live procedural scar / field bandage / ocular-implant overlay when scarred or WIA
		if show_scar:
			var style := variant_hash % 3
			var sw := maxf(1.2, w * 0.018)
			if style == 0:
				# Diagonal weathered facial scar across cheek/brow
				var p1 := Vector2(w * 0.56, h * 0.25)
				var p2 := Vector2(w * 0.44, h * 0.43)
				var mid := Vector2(w * 0.51, h * 0.34)
				draw_line(p1 + Vector2(1.0, 1.0), mid + Vector2(1.0, 1.0), Color(0.12, 0.03, 0.03, 0.78), sw * 1.45, true)
				draw_line(mid + Vector2(1.0, 1.0), p2 + Vector2(1.0, 1.0), Color(0.12, 0.03, 0.03, 0.78), sw * 1.35, true)
				var scar_col := Color(0.92, 0.34, 0.30, 0.92) if is_wia else Color(0.86, 0.56, 0.50, 0.88)
				draw_line(p1, mid, scar_col, sw, true)
				draw_line(mid, p2, scar_col, sw * 0.85, true)
				# Subtle suture / scar cross-ticks on larger portraits
				if w >= 90.0:
					for t in [0.28, 0.52, 0.74]:
						var pt := p1.lerp(p2, t)
						draw_line(pt + Vector2(-2.2, -1.2), pt + Vector2(2.2, 1.2), Color(0.22, 0.08, 0.08, 0.65), 1.0, true)
			elif style == 1:
				# Angled tactical dermal patch / brow bandage
				var bw := w * 0.24
				var bh := h * 0.075
				var bx := w * 0.46
				var by := h * 0.24
				var patch := PackedVector2Array([
					Vector2(bx, by),
					Vector2(bx + bw, by + bh * 0.35),
					Vector2(bx + bw * 0.92, by + bh * 1.25),
					Vector2(bx - bw * 0.08, by + bh * 0.90),
				])
				draw_colored_polygon(patch, Color(0.86, 0.84, 0.78, 0.88) if is_wia else Color(0.68, 0.66, 0.62, 0.78))
				draw_polyline(PackedVector2Array([patch[0], patch[1], patch[2], patch[3], patch[0]]), Color(0.18, 0.16, 0.14, 0.85), maxf(1.0, sw * 0.7), true)
				if is_wia and w >= 70.0:
					var cx := bx + bw * 0.45
					var cy := by + bh * 0.62
					var cr := maxf(2.0, bw * 0.14)
					draw_line(Vector2(cx - cr, cy), Vector2(cx + cr, cy), Color(0.85, 0.18, 0.16, 0.90), 1.4, true)
					draw_line(Vector2(cx, cy - cr), Vector2(cx, cy + cr), Color(0.85, 0.18, 0.16, 0.90), 1.4, true)
			else:
				# Temple scar + subtle Honorverse ocular/nerve-link trace
				var p1 := Vector2(w * 0.61, h * 0.27)
				var p2 := Vector2(w * 0.68, h * 0.40)
				draw_line(p1 + Vector2(1.0, 1.0), p2 + Vector2(1.0, 1.0), Color(0.08, 0.03, 0.04, 0.75), sw * 1.3, true)
				draw_line(p1, p2, Color(0.84, 0.48, 0.44, 0.86), sw * 0.95, true)
				var eye_c := Vector2(w * 0.56, h * 0.32)
				var eye_r := maxf(2.0, w * 0.045)
				draw_arc(eye_c, eye_r, 0.0, TAU, 16, Color(0.35, 0.88, 0.98, 0.78), maxf(1.0, sw * 0.65), true)

		# Active WIA crimson diagnostic framing + bottom tag
		if is_wia:
			draw_rect(Rect2(0.0, 0.0, w, h), Color(0.85, 0.16, 0.14, 0.16), true)
			var blen := minf(w, h) * 0.18
			var wcol := Color(1.0, 0.38, 0.32, 0.92)
			draw_line(Vector2(1.0, 1.0), Vector2(1.0 + blen, 1.0), wcol, 1.5)
			draw_line(Vector2(1.0, 1.0), Vector2(1.0, 1.0 + blen), wcol, 1.5)
			draw_line(Vector2(w - 1.0, h - 1.0), Vector2(w - 1.0 - blen, h - 1.0), wcol, 1.5)
			draw_line(Vector2(w - 1.0, h - 1.0), Vector2(w - 1.0, h - 1.0 - blen), wcol, 1.5)
			if w >= 60.0:
				var bar_h := 16.0
				draw_rect(Rect2(0.0, h - bar_h, w, bar_h), Color(0.45, 0.08, 0.08, 0.82), true)
				var font := ThemeDB.fallback_font
				if font != null:
					draw_string(font, Vector2(0.0, h - 4.0), "WIA · RECOVERING", HORIZONTAL_ALIGNMENT_CENTER, w, 10, Color(1.0, 0.84, 0.80, 0.96))
		elif ribbon_text != "" and w >= 72.0:
			var r_h := 20.0
			draw_rect(Rect2(0.0, h - r_h, w, r_h), Color(0.03, 0.06, 0.12, 0.88), true)
			draw_line(Vector2(0.0, h - r_h), Vector2(w, h - r_h), Color(ribbon_col.r, ribbon_col.g, ribbon_col.b, 0.65), 1.0)
			var rfont: Font = CicThemeType.bold_font()
			if rfont != null:
				draw_string(rfont, Vector2(0.0, h - 5.5), ribbon_text, HORIZONTAL_ALIGNMENT_CENTER, w, 11, ribbon_col)


func _init() -> void:
	clip_contents = true
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_PASS


func _ensure_nodes() -> void:
	if _tex_rect != null:
		return
	_host = Control.new()
	_host.clip_contents = true
	_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_host)

	_fallback = _FallbackBust.new()
	_fallback.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_host.add_child(_fallback)

	_tex_rect = TextureRect.new()
	_tex_rect.clip_contents = true
	_tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_host.add_child(_tex_rect)

	_overlay = _PortraitOverlay.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_host.add_child(_overlay)

	_badge_lbl = Label.new()
	_badge_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_badge_lbl.offset_left = -16.0
	_badge_lbl.offset_bottom = 14.0
	_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_badge_lbl.add_theme_font_size_override("font_size", 9)
	_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_host.add_child(_badge_lbl)


static func _initials_for(display_name: String) -> String:
	var parts := display_name.strip_edges().split(" ", false)
	if parts.is_empty():
		return "CO"
	if parts.size() == 1:
		return parts[0].left(2).to_upper()
	var first_ch := parts[0].left(1)
	var last_ch := parts[parts.size() - 1].left(1)
	return (first_ch + last_ch).to_upper()


func configure(portrait_id: String, faction_id: String, display_name: String, border_col: Color, frame_size: Vector2 = Vector2(40.0, 50.0), is_scarred: bool = false, is_spotlight: bool = false, is_wia: bool = false, variant_seed: String = "") -> void:
	_ensure_nodes()
	_portrait_id = portrait_id
	_faction_id = faction_id
	_display_name = display_name
	_border_col = border_col
	_is_scarred = is_scarred
	_is_spotlight = is_spotlight
	_is_wia = is_wia
	_variant_seed = variant_seed if variant_seed != "" else display_name

	custom_minimum_size = frame_size
	var sb := StyleBoxFlat.new()
	var is_frontier: bool = CicThemeType.active_palette() == "frontier"
	sb.bg_color = Color(0.035, 0.055, 0.072, 0.96) if is_frontier else Color(0.03, 0.05, 0.09, 0.96)
	sb.border_color = Color(0.76, 0.62, 0.34, 0.88) if (is_frontier and border_col.b > border_col.r) else border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(1)
	sb.content_margin_left = 2
	sb.content_margin_right = 2
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	add_theme_stylebox_override("panel", sb)

	var tex := PortraitLibraryType.load_portrait_texture(portrait_id, faction_id, is_scarred or is_wia)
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

	var has_explicit_scar := PortraitLibraryType.has_explicit_scarred_texture(portrait_id)
	_overlay.has_texture = (tex != null)
	_overlay.variant_hash = absi(_variant_seed.hash())
	_overlay.show_scar = (is_scarred or is_wia) and (not has_explicit_scar)
	_overlay.is_wia = is_wia
	_overlay.queue_redraw()

	if is_wia or is_scarred:
		_badge_lbl.text = "!"
		_badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
		_badge_lbl.visible = true
	elif is_spotlight:
		_badge_lbl.text = "★"
		_badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38))
		_badge_lbl.visible = true
	else:
		_badge_lbl.visible = false


func set_ribbon(txt: String, col: Color = Color(0.82, 0.94, 1.0)) -> void:
	_ensure_nodes()
	_overlay.ribbon_text = txt
	_overlay.ribbon_col = col
	_overlay.queue_redraw()


func set_fill_height_aspect(enabled: bool, min_w: float = 96.0, max_w: float = 190.0) -> void:
	_fill_height_aspect = enabled
	_fill_min_w = min_w
	_fill_max_w = max_w
	if enabled:
		size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var start_w: float = clampf(custom_minimum_size.x, _fill_min_w, _fill_max_w)
		custom_minimum_size = Vector2(start_w, roundf(start_w * 1.25))
		_reset_full_rect_layers()
	else:
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_reset_full_rect_layers()


func _reset_full_rect_layers() -> void:
	var layers: Array[Control] = [_fallback, _tex_rect, _overlay]
	for lay in layers:
		if lay != null:
			lay.anchor_left = 0.0
			lay.anchor_top = 0.0
			lay.anchor_right = 1.0
			lay.anchor_bottom = 1.0
			lay.offset_left = 0.0
			lay.offset_top = 0.0
			lay.offset_right = 0.0
			lay.offset_bottom = 0.0
	if _overlay != null:
		_overlay.queue_redraw()
	if _fallback != null:
		_fallback.queue_redraw()


func _layout_aspect_fill() -> void:
	if not _fill_height_aspect:
		return
	var parent_ctrl: Control = get_parent() as Control
	var avail_h: float = parent_ctrl.size.y if (parent_ctrl != null and parent_ctrl.size.y > 20.0) else custom_minimum_size.y
	var max_h: float = _fill_max_w * 1.25
	var eff_h: float = clampf(avail_h, _fill_min_w * 1.25, max_h)
	var target_w: float = clampf(roundf(eff_h * 0.8), _fill_min_w, _fill_max_w)
	var target_h: float = roundf(target_w * 1.25)
	if absf(custom_minimum_size.x - target_w) >= 2.0 or absf(custom_minimum_size.y - target_h) >= 2.0:
		custom_minimum_size = Vector2(target_w, target_h)
	_reset_full_rect_layers()


func _notification(what: int) -> void:
	if (what == NOTIFICATION_RESIZED or what == NOTIFICATION_SORT_CHILDREN) and _fill_height_aspect:
		_layout_aspect_fill()


func set_dossier(data: Dictionary) -> void:
	_dossier = data.duplicate(true)
	if not _dossier.is_empty():
		tooltip_text = " "
	else:
		tooltip_text = ""


func _make_custom_tooltip(_for_text: String) -> Object:
	if _dossier.is_empty():
		return null

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.055, 0.095, 0.98)
	sb.border_color = Color(_border_col.r, _border_col.g, _border_col.b, 0.92)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)

	var root_hb := HBoxContainer.new()
	root_hb.add_theme_constant_override("separation", 14)
	panel.add_child(root_hb)

	# Left column: 160x200 expanded portrait + status strip
	var left_vb := VBoxContainer.new()
	left_vb.add_theme_constant_override("separation", 6)
	root_hb.add_child(left_vb)

	var big_pf: Control = get_script().new() as Control
	big_pf.call("configure", _portrait_id, _faction_id, _display_name, _border_col, Vector2(160.0, 200.0), _is_scarred, _is_spotlight, _is_wia, _variant_seed)
	left_vb.add_child(big_pf)

	var cap_txt := str(_dossier.get("portrait_caption", ""))
	if cap_txt != "":
		var cap_lbl := Label.new()
		cap_lbl.text = cap_txt
		cap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap_lbl.custom_minimum_size = Vector2(160.0, 0.0)
		cap_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cap_lbl.add_theme_font_size_override("font_size", GameSettingsType.scaled_px(12))
		cap_lbl.add_theme_color_override("font_color", Color(0.86, 0.92, 0.98))
		left_vb.add_child(cap_lbl)

	# Right column: Dossier breakdown (scaled cleanly with UI Text Size setting)
	var sc := GameSettingsType.text_scale()
	var right_vb := VBoxContainer.new()
	right_vb.custom_minimum_size = Vector2(roundf(370.0 * clampf(sc, 0.95, 1.35)), 0.0)
	right_vb.add_theme_constant_override("separation", 6)
	root_hb.add_child(right_vb)

	var title_lbl := Label.new()
	title_lbl.text = str(_dossier.get("title", _display_name))
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_size_override("font_size", GameSettingsType.scaled_px(17))
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48) if _is_spotlight else Color(0.94, 0.97, 1.0))
	right_vb.add_child(title_lbl)

	var sub_txt := str(_dossier.get("subtitle", ""))
	if sub_txt != "":
		var sub_lbl := Label.new()
		sub_lbl.text = sub_txt
		sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub_lbl.add_theme_font_size_override("font_size", GameSettingsType.scaled_px(14))
		sub_lbl.add_theme_color_override("font_color", Color(0.56, 0.86, 1.0))
		right_vb.add_child(sub_lbl)

	var meta_txt := str(_dossier.get("meta", ""))
	if meta_txt != "":
		var meta_lbl := Label.new()
		meta_lbl.text = meta_txt
		meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		meta_lbl.add_theme_font_size_override("font_size", GameSettingsType.scaled_px(13))
		meta_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.92))
		right_vb.add_child(meta_lbl)

	# Stats / doctrine / perk / drawback lines
	var stats_arr: Array = _dossier.get("stats", []) if typeof(_dossier.get("stats", [])) == TYPE_ARRAY else []
	if not stats_arr.is_empty():
		var sh := _section_hdr("PROFILE & EFFECTS", Color(0.52, 0.86, 1.0))
		right_vb.add_child(sh)
		for st_item in stats_arr:
			var st_line := ""
			var st_col := Color(0.84, 0.92, 0.98)
			if typeof(st_item) == TYPE_DICTIONARY:
				var sd: Dictionary = st_item
				st_line = str(sd.get("text", ""))
				if sd.has("color") and sd["color"] is Color:
					st_col = sd["color"] as Color
			else:
				st_line = str(st_item)
			if st_line != "":
				right_vb.add_child(_body_lbl(st_line, st_col))

	# Traits list
	var traits_arr: Array = _dossier.get("traits", []) if typeof(_dossier.get("traits", [])) == TYPE_ARRAY else []
	if not traits_arr.is_empty():
		right_vb.add_child(_section_hdr("TRAITS", Color(0.45, 0.96, 0.72)))
		for tr_item in traits_arr:
			var tr_txt := str(tr_item)
			if tr_txt != "":
				right_vb.add_child(_body_lbl("• %s" % tr_txt, Color(0.80, 0.96, 0.88)))

	# Per-officer Battle Record
	var has_battle_section := bool(_dossier.get("show_battle_record", false))
	var brec: Array = _dossier.get("battle_record", []) if typeof(_dossier.get("battle_record", [])) == TYPE_ARRAY else []
	if has_battle_section or not brec.is_empty():
		var b_total := int(_dossier.get("battles_total", brec.size()))
		right_vb.add_child(_section_hdr("BATTLE RECORD (%d ENGAGEMENTS)" % b_total, Color(0.98, 0.82, 0.42)))
		if brec.is_empty():
			right_vb.add_child(_body_lbl("No combat engagements logged yet.", Color(0.60, 0.68, 0.76)))
		else:
			var shown := 0
			for idx in range(brec.size() - 1, -1, -1):
				if shown >= 5:
					break
				var e_raw = brec[idx]
				if typeof(e_raw) != TYPE_DICTIONARY:
					continue
				var e: Dictionary = e_raw
				var out_s := str(e.get("outcome", "ACTION"))
				var opp_s := str(e.get("opponent", ""))
				var opp_part := " vs %s" % opp_s if opp_s != "" else ""
				var line := "• %s · %s (%s) — %s%s" % [
					str(e.get("date", "")),
					str(e.get("system", "Space")),
					str(e.get("ship", "")),
					out_s,
					opp_part,
				]
				var out_col := Color(0.52, 0.96, 0.72) if out_s == "VICTORY" else Color(1.0, 0.56, 0.50)
				right_vb.add_child(_body_lbl(line, out_col))
				shown += 1

	# Spotlight Ties, Nemeses & Chronicle Highlights
	var ties_arr: Array = _dossier.get("ties", []) if typeof(_dossier.get("ties", [])) == TYPE_ARRAY else []
	var nems_arr: Array = _dossier.get("nemeses", []) if typeof(_dossier.get("nemeses", [])) == TYPE_ARRAY else []
	var tl_arr: Array = _dossier.get("timeline", []) if typeof(_dossier.get("timeline", [])) == TYPE_ARRAY else []
	if not ties_arr.is_empty() or not nems_arr.is_empty() or not tl_arr.is_empty():
		right_vb.add_child(_section_hdr("SPOTLIGHT TIES & NEMESES", Color(1.0, 0.86, 0.36)))
		for t_item in ties_arr:
			var t_lbl := str((t_item as Dictionary).get("label", "")) if typeof(t_item) == TYPE_DICTIONARY else str(t_item)
			if t_lbl != "":
				right_vb.add_child(_body_lbl("• %s" % t_lbl, Color(0.98, 0.90, 0.64)))
		for n_item in nems_arr:
			var n_txt := str(n_item)
			if n_txt != "":
				right_vb.add_child(_body_lbl("⚔ %s" % n_txt, Color(1.0, 0.54, 0.46)))
		if not tl_arr.is_empty():
			var shown_tl := 0
			for idx in range(tl_arr.size() - 1, -1, -1):
				if shown_tl >= 2:
					break
				var tl_e = tl_arr[idx]
				if typeof(tl_e) == TYPE_DICTIONARY:
					var td: Dictionary = tl_e
					right_vb.add_child(_body_lbl("› %s: %s" % [str(td.get("date", "")), str(td.get("text", ""))], Color(0.76, 0.84, 0.94)))
					shown_tl += 1

	return panel


static func _section_hdr(title: String, col: Color) -> Label:
	var lbl := Label.new()
	lbl.text = title
	lbl.add_theme_font_size_override("font_size", GameSettingsType.scaled_px(13))
	lbl.add_theme_color_override("font_color", col)
	return lbl


static func _body_lbl(txt: String, col: Color) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", GameSettingsType.scaled_px(14))
	lbl.add_theme_color_override("font_color", col)
	return lbl
