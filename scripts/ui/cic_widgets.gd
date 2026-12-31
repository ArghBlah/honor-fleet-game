# Build 164: Shared Mil-Spec CIC Micro-Widgets (Stat Pills, Emblem Badges, Level Pips, Milestone Bars).
# Zero external art required — built cleanly on StrategicIcons + Godot _draw().
class_name CicWidgets
extends RefCounted

const StrategicIconsType = preload("res://scripts/strategic/ui/strategic_icons.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")


static func clear_children(parent: Node) -> void:
	if parent == null:
		return
	for ch in parent.get_children():
		parent.remove_child(ch)
		ch.queue_free()


static func make_stat_pill(icon_kind: String, text: String, tint: Color, tip: String = "", active: bool = true) -> PanelContainer:
	var pill := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(tint.r, tint.g, tint.b, 0.18 if active else 0.06)
	sb.border_color = Color(tint.r, tint.g, tint.b, 0.84 if active else 0.34)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	pill.add_theme_stylebox_override("panel", sb)
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.mouse_filter = Control.MOUSE_FILTER_STOP if tip != "" else Control.MOUSE_FILTER_PASS
	pill.tooltip_text = tip

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 5)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(hb)

	if icon_kind != "":
		var ico := TextureRect.new()
		var i_tint: Color = tint if active else Color(tint.r, tint.g, tint.b, 0.55)
		ico.texture = StrategicIconsType.get_icon(icon_kind, i_tint)
		ico.custom_minimum_size = Vector2(15.0, 15.0)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(ico)

	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.90, 0.96, 1.0) if active else Color(0.56, 0.64, 0.74))
	CicThemeType.apply_bold(lbl)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(lbl)

	return pill


static func make_emblem_badge(icon_kind: String, tint: Color, box_size: float = 38.0) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(tint.r, tint.g, tint.b, 0.20)
	sb.border_color = Color(tint.r, tint.g, tint.b, 0.90)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 4.0
	sb.content_margin_right = 4.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	pc.add_theme_stylebox_override("panel", sb)
	pc.custom_minimum_size = Vector2(box_size, box_size)
	pc.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pc.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var ico := TextureRect.new()
	ico.texture = StrategicIconsType.get_icon(icon_kind, tint)
	ico.custom_minimum_size = Vector2(box_size - 10.0, box_size - 10.0)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(ico)
	return pc


class LevelPips extends Control:
	var level: int = 0
	var max_level: int = 3
	var accent: Color = Color(0.45, 0.90, 1.0)
	var preview_next: bool = false

	func _init(p_level: int = 0, p_max: int = 3, p_accent: Color = Color(0.45, 0.90, 1.0)) -> void:
		level = clampi(p_level, 0, maxi(1, p_max))
		max_level = maxi(1, p_max)
		accent = p_accent
		_sync_min_width()
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _sync_min_width() -> void:
		var lbl_w: float = roundf(50.0 * GameSettingsType.text_scale())
		custom_minimum_size = Vector2(maxf(150.0, roundf(92.0 + lbl_w)), 22.0)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_THEME_CHANGED:
			_sync_min_width()

	func set_preview_next(on: bool) -> void:
		if preview_next != on:
			preview_next = on
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var sc := GameSettingsType.text_scale()
		var lbl_w := roundf(50.0 * sc)
		var bar_w := maxf(40.0, w - lbl_w - 8.0)
		var gap := 5.0
		var seg_w := (bar_w - gap * float(maxi(0, max_level - 1))) / float(max_level)
		var seg_h := 13.0
		var sy := (h - seg_h) * 0.5
		for i in range(max_level):
			var sx := float(i) * (seg_w + gap)
			var r := Rect2(sx, sy, seg_w, seg_h)
			if i < level:
				draw_rect(r, accent, true)
				draw_rect(r, Color(1.0, 1.0, 1.0, 0.45), false, 1.0)
			elif preview_next and i == level:
				draw_rect(r, Color(accent.r, accent.g, accent.b, 0.34), true)
				draw_rect(r, accent, false, 1.5)
			else:
				draw_rect(r, Color(0.11, 0.16, 0.25, 0.95), true)
				draw_rect(r, Color(accent.r, accent.g, accent.b, 0.28), false, 1.0)
		var font: Font = CicThemeType.bold_font()
		if font != null:
			var txt := "Lv %d/%d" % [level, max_level]
			var tcol := accent if level > 0 else Color(0.68, 0.76, 0.86)
			draw_string(font, Vector2(bar_w + 4.0, h * 0.5 + 4.5), txt, HORIZONTAL_ALIGNMENT_RIGHT, lbl_w, GameSettingsType.scaled_px(12), tcol)


class MilestoneBar extends Control:
	var val: float = 0.0
	var max_val: float = 100.0
	var preview_delta: float = 0.0
	var rival_val: float = 0.0
	var rival_tag: String = ""
	var rival_col: Color = Color(1.0, 0.46, 0.36)
	var fill_col: Color = Color(0.36, 0.86, 1.0)
	var ally_col: Color = Color(0.45, 1.0, 0.72)

	func _init(p_val: float = 0.0, p_rival_val: float = 0.0, p_rival_tag: String = "", p_rival_col: Color = Color(1.0, 0.46, 0.36), p_fill_col: Color = Color(0.36, 0.86, 1.0)) -> void:
		val = clampf(p_val, 0.0, 100.0)
		rival_val = clampf(p_rival_val, 0.0, 100.0)
		rival_tag = p_rival_tag
		rival_col = p_rival_col
		fill_col = p_fill_col
		custom_minimum_size = Vector2(160.0, 20.0)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_PASS

	func set_preview_delta(d: float) -> void:
		var clamped := maxf(0.0, d)
		if not is_equal_approx(preview_delta, clamped):
			preview_delta = clamped
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 24.0:
			return
		var bar_h := 12.0
		var y0 := (h - bar_h) * 0.5
		var track := Rect2(0.0, y0, w, bar_h)
		draw_rect(track, Color(0.08, 0.12, 0.20, 0.96), true)
		draw_rect(track, Color(0.28, 0.44, 0.62, 0.65), false, 1.0)

		var frac := clampf(val / maxf(1.0, max_val), 0.0, 1.0)
		var fill_w := w * frac
		var active_col := ally_col if val >= 99.5 else fill_col
		if fill_w > 0.5:
			draw_rect(Rect2(0.0, y0, fill_w, bar_h), active_col, true)

		if preview_delta > 0.1 and val < max_val:
			var next_frac := clampf((val + preview_delta) / maxf(1.0, max_val), 0.0, 1.0)
			var prev_x0 := fill_w
			var prev_w := maxf(0.0, w * next_frac - fill_w)
			if prev_w > 0.5:
				draw_rect(Rect2(prev_x0, y0, prev_w, bar_h), Color(1.0, 0.90, 0.45, 0.55), true)
				draw_rect(Rect2(prev_x0, y0, prev_w, bar_h), Color(1.0, 0.92, 0.55, 0.95), false, 1.0)

		# 50 (Friendly) and 100 (Ally) milestone tick notches
		var x50 := w * 0.50
		var n50_col := Color(0.45, 1.0, 0.72, 0.95) if val >= 50.0 else Color(0.75, 0.88, 1.0, 0.78)
		draw_line(Vector2(x50, y0 - 3.0), Vector2(x50, y0 + bar_h + 3.0), n50_col, 1.5)
		var x100 := w - 1.0
		var n100_col := Color(0.45, 1.0, 0.72, 1.0) if val >= 99.5 else Color(1.0, 0.86, 0.40, 0.82)
		draw_line(Vector2(x100, y0 - 3.0), Vector2(x100, y0 + bar_h + 3.0), n100_col, 2.0)

		# Rival influence pip marker
		if rival_val >= 10.0:
			var rx := clampf(w * (rival_val / maxf(1.0, max_val)), 4.0, w - 4.0)
			var cy := y0 + bar_h * 0.5
			var diamond := PackedVector2Array([
				Vector2(rx, cy - 6.5),
				Vector2(rx + 5.5, cy),
				Vector2(rx, cy + 6.5),
				Vector2(rx - 5.5, cy),
			])
			draw_colored_polygon(diamond, rival_col)
			draw_polyline(PackedVector2Array([diamond[0], diamond[1], diamond[2], diamond[3], diamond[0]]), Color(0.05, 0.08, 0.14, 0.95), 1.0)


class RelationsBar extends Control:
	var rel: int = 0
	var is_war: bool = false

	func _init(p_rel: int = 0, p_war: bool = false) -> void:
		rel = clampi(p_rel, -100, 100)
		is_war = p_war
		custom_minimum_size = Vector2(150.0, 18.0)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 24.0:
			return
		var bar_h := 11.0
		var y0 := (h - bar_h) * 0.5
		var mid_x := w * 0.5
		draw_rect(Rect2(0.0, y0, w, bar_h), Color(0.08, 0.12, 0.20, 0.95), true)
		draw_rect(Rect2(0.0, y0, w, bar_h), Color(0.26, 0.40, 0.56, 0.60), false, 1.0)
		var frac := clampf(float(rel) / 100.0, -1.0, 1.0)
		if absf(frac) > 0.01:
			var fw := absf(frac) * (w * 0.5 - 2.0)
			if frac < 0.0:
				var neg_col := Color(1.0, 0.32, 0.30, 0.95) if is_war else Color(0.96, 0.54, 0.30, 0.92)
				draw_rect(Rect2(mid_x - fw, y0 + 1.0, fw, bar_h - 2.0), neg_col, true)
			else:
				var pos_col := Color(0.45, 1.0, 0.72, 0.95) if rel >= 15 else Color(0.38, 0.86, 1.0, 0.92)
				draw_rect(Rect2(mid_x, y0 + 1.0, fw, bar_h - 2.0), pos_col, true)
		# +10 (Trade) and +15 (Sensor Pact) ticks on positive half
		for th in [0.10, 0.15]:
			var tx := mid_x + float(th) * (w * 0.5 - 2.0)
			draw_line(Vector2(tx, y0 - 1.5), Vector2(tx, y0 + bar_h + 1.5), Color(0.75, 0.92, 1.0, 0.45), 1.0)
		draw_line(Vector2(mid_x, 1.0), Vector2(mid_x, h - 1.0), Color(0.88, 0.94, 1.0, 0.85), 1.5)


class CabinetBar extends Control:
	var segments: Array = []

	func _init(p_segments: Array = []) -> void:
		segments = p_segments
		custom_minimum_size = Vector2(200.0, 18.0)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_PASS

	func set_segments(p_segments: Array) -> void:
		segments = p_segments
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 24.0 or segments.is_empty():
			return
		var total_w := 0.0
		for s_raw in segments:
			if typeof(s_raw) == TYPE_DICTIONARY:
				total_w += maxf(0.01, float((s_raw as Dictionary).get("weight", 0.25)))
		if total_w <= 0.001:
			return
		var bar_h := 12.0
		var y0 := (h - bar_h) * 0.5
		var gap := 2.0
		var usable_w := maxf(10.0, w - gap * float(maxi(0, segments.size() - 1)))
		var cur_x := 0.0
		for i in range(segments.size()):
			var seg: Dictionary = segments[i]
			var wt := maxf(0.01, float(seg.get("weight", 0.25)))
			var seg_w := usable_w * (wt / total_w)
			var col: Color = Color(seg.get("color", Color(0.45, 0.90, 1.0)))
			draw_rect(Rect2(cur_x, y0, seg_w, bar_h), col, true)
			draw_rect(Rect2(cur_x, y0, seg_w, 1.5), Color(1.0, 1.0, 1.0, 0.35), true)
			cur_x += seg_w + gap


static func make_card_style(border: Color, glow_alpha: float = 0.0, left_accent_w: int = 1, pad_x: float = 12.0, pad_y: float = 10.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.024, 0.048, 0.088, 0.96)
	sb.border_color = border
	sb.border_width_left = maxi(1, left_accent_w)
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.set_corner_radius_all(4)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	if glow_alpha > 0.01:
		sb.shadow_color = Color(border.r, border.g, border.b, clampf(glow_alpha, 0.0, 0.55))
		sb.shadow_size = 6
		sb.shadow_offset = Vector2.ZERO
	return sb


static var _radial_glow_cache: Dictionary = {}


static func clear_static_caches() -> void:
	_radial_glow_cache.clear()


static func make_radial_glow_texture(inner_col: Color, mid_col: Color, outer_col: Color = Color(0.0, 0.0, 0.0, 0.0), tex_size: int = 128) -> GradientTexture2D:
	var key := "%s|%s|%s|%d" % [inner_col.to_html(true), mid_col.to_html(true), outer_col.to_html(true), tex_size]
	if _radial_glow_cache.has(key):
		return _radial_glow_cache[key] as GradientTexture2D
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.36, 0.72, 1.0])
	grad.colors = PackedColorArray([
		inner_col,
		mid_col,
		Color(mid_col.r, mid_col.g, mid_col.b, mid_col.a * 0.28),
		outer_col,
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = tex_size
	tex.height = tex_size
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	_radial_glow_cache[key] = tex
	return tex


static func style_console_banner(strip: PanelContainer, title_lbl: Label = null, accent: Color = Color(0.32, 0.58, 0.55, 0.92)) -> void:
	if strip == null:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = accent
	sb.border_color = accent.lightened(0.22)
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	strip.add_theme_stylebox_override("panel", sb)
	if title_lbl != null:
		title_lbl.add_theme_color_override("font_color", Color(0.03, 0.09, 0.12, 1.0))
		CicThemeType.apply_bold(title_lbl)


static func make_console_banner(title_text: String, accent: Color = Color(0.32, 0.58, 0.55, 0.92), right_widget: Control = null) -> Dictionary:
	var strip := PanelContainer.new()
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.mouse_filter = Control.MOUSE_FILTER_PASS
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	strip.add_child(hb)
	var lbl := Label.new()
	lbl.text = title_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.clip_text = true
	lbl.add_theme_font_size_override("font_size", 12)
	hb.add_child(lbl)
	if right_widget != null:
		hb.add_child(right_widget)
	style_console_banner(strip, lbl, accent)
	return {"panel": strip, "label": lbl, "hbox": hb}


static func make_header_strip(accent: Color, pad_x: float = 10.0, pad_y: float = 6.0) -> PanelContainer:
	var strip := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(accent.r * 0.30, accent.g * 0.30, accent.b * 0.30, 0.38)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.42)
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = 3
	sb.corner_radius_top_right = 3
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	strip.add_theme_stylebox_override("panel", sb)
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return strip


class SegmentedPipBar extends Control:
	var value_pct: float = 100.0
	var pip_count: int = 18
	var fill_col: Color = Color(0.34, 0.78, 0.68, 1.0)
	var empty_col: Color = Color(0.08, 0.14, 0.18, 0.95)
	var label_text: String = ""
	var show_header: bool = false
	var bar_height: float = 9.0

	func _init(p_pct: float = 100.0, p_pips: int = 18, p_fill: Color = Color(0.34, 0.78, 0.68, 1.0), p_label: String = "", p_show_header: bool = false, p_bar_h: float = 9.0) -> void:
		value_pct = clampf(p_pct, 0.0, 100.0)
		pip_count = maxi(4, p_pips)
		fill_col = p_fill
		label_text = p_label
		show_header = p_show_header
		bar_height = maxf(6.0, p_bar_h)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(96.0, (bar_height + 18.0) if show_header else (bar_height + 4.0))

	func set_state(p_pct: float, p_fill: Color = Color(0.0, 0.0, 0.0, 0.0), p_label: String = "__KEEP__") -> void:
		value_pct = clampf(p_pct, 0.0, 100.0)
		if p_fill.a > 0.01:
			fill_col = p_fill
		if p_label != "__KEEP__":
			label_text = p_label
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 18.0:
			return
		var y0: float = 2.0
		if show_header:
			var f_mono: Font = CicThemeType.mono_font()
			var f_bold: Font = CicThemeType.mono_bold_font()
			var txt_c: Color = CicThemeType.token("text_main")
			var mut_c: Color = CicThemeType.token("text_muted")
			if f_mono != null and label_text != "":
				draw_string(f_mono, Vector2(0.0, 11.0), label_text, HORIZONTAL_ALIGNMENT_LEFT, w - 42.0, 10, mut_c)
			if f_bold != null:
				draw_string(f_bold, Vector2(w - 42.0, 11.0), "%d%%" % int(roundf(value_pct)), HORIZONTAL_ALIGNMENT_RIGHT, 42.0, 10, txt_c)
			y0 = 16.0
		else:
			y0 = (h - bar_height) * 0.5
		var gap: float = 2.0
		var seg_w: float = maxf(2.0, (w - gap * float(pip_count - 1)) / float(pip_count))
		var lit_count: int = int(roundf((value_pct / 100.0) * float(pip_count)))
		var active_col: Color = fill_col
		if value_pct < 35.0:
			active_col = Color(0.94, 0.36, 0.30, 1.0)
		for i in range(pip_count):
			var sx: float = float(i) * (seg_w + gap)
			var r := Rect2(sx, y0, seg_w, bar_height)
			if i < lit_count:
				draw_rect(r, active_col, true)
				draw_rect(Rect2(sx, y0, seg_w, 1.5), active_col.lightened(0.28), true)
			else:
				draw_rect(r, empty_col, true)
				draw_rect(r, Color(active_col.r, active_col.g, active_col.b, 0.24), false, 1.0)


class ShipSilhouetteStrip extends Control:
	var hull_classes: Array = []
	var tint: Color = Color(0.68, 0.78, 0.84, 0.92)
	var max_per_row: int = 6
	var max_rows: int = 2

	func _init(p_classes: Array = [], p_tint: Color = Color(0.68, 0.78, 0.84, 0.92), p_max_per_row: int = 6, p_max_rows: int = 2) -> void:
		hull_classes = p_classes
		tint = p_tint
		max_per_row = maxi(3, p_max_per_row)
		max_rows = maxi(1, p_max_rows)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sync_height()

	func set_classes(p_classes: Array, p_tint: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
		hull_classes = p_classes
		if p_tint.a > 0.01:
			tint = p_tint
		_sync_height()
		queue_redraw()

	func _sync_height() -> void:
		var cnt: int = hull_classes.size()
		var rows: int = clampi(int(ceilf(float(maxi(1, cnt)) / float(max_per_row))), 1, max_rows)
		custom_minimum_size = Vector2(120.0, float(rows) * 16.0 + 4.0)

	func _hull_weight(hc: String) -> int:
		var u: String = hc.to_upper()
		if u.begins_with("SD") or u.begins_with("DN") or u.begins_with("CLAC") or u.begins_with("CV"):
			return 3
		if u.begins_with("BB") or u.begins_with("BC") or u.begins_with("CA"):
			return 2
		return 1

	func _draw() -> void:
		var w: float = size.x
		if w < 30.0 or hull_classes.is_empty():
			return
		var max_icons: int = max_per_row * max_rows
		var total: int = hull_classes.size()
		var show_cnt: int = mini(total, max_icons)
		var cell_w: float = minf(38.0, w / float(max_per_row))
		var row_h: float = 15.0
		var hi_col: Color = tint.lightened(0.24)
		var dark_col: Color = tint.darkened(0.42)
		for idx in range(show_cnt):
			var row: int = idx / max_per_row
			var col_i: int = idx % max_per_row
			var cx: float = float(col_i) * cell_w + cell_w * 0.46
			var cy: float = float(row) * row_h + 9.0
			var wt: int = _hull_weight(str(hull_classes[idx]))
			var half_l: float = 13.0 if wt == 3 else (10.5 if wt == 2 else 7.8)
			var half_h: float = 3.2 if wt == 3 else (2.5 if wt == 2 else 1.8)
			# Honorverse spindle-and-hammerhead side silhouette facing right
			var pts := PackedVector2Array([
				Vector2(cx - half_l, cy - half_h * 1.15),
				Vector2(cx - half_l * 0.58, cy - half_h * 0.65),
				Vector2(cx - half_l * 0.25, cy - half_h * 1.10),
				Vector2(cx + half_l * 0.12, cy - half_h * 0.72),
				Vector2(cx + half_l * 0.55, cy - half_h * 0.95),
				Vector2(cx + half_l, cy),
				Vector2(cx + half_l * 0.55, cy + half_h * 0.95),
				Vector2(cx + half_l * 0.12, cy + half_h * 0.72),
				Vector2(cx - half_l * 0.58, cy + half_h * 0.65),
				Vector2(cx - half_l, cy + half_h * 1.15),
			])
			draw_colored_polygon(pts, tint)
			draw_line(Vector2(cx - half_l * 0.85, cy - 0.5), Vector2(cx + half_l * 0.78, cy - 0.5), hi_col, 1.0, false)
			# Superstructure dorsal pip
			draw_rect(Rect2(cx - half_l * 0.22, cy - half_h * 1.65, half_l * 0.36, half_h * 0.75), hi_col, true)
			# Stern impeller glow notch
			draw_line(Vector2(cx - half_l - 1.0, cy - half_h * 0.7), Vector2(cx - half_l - 1.0, cy + half_h * 0.7), dark_col, 1.5, false)
		if total > max_icons:
			var f_mono: Font = CicThemeType.mono_bold_font()
			if f_mono != null:
				var rem_txt: String = "+%d" % (total - max_icons)
				draw_string(f_mono, Vector2(w - 28.0, float(max_rows - 1) * row_h + 13.0), rem_txt, HORIZONTAL_ALIGNMENT_RIGHT, 28.0, 10, CicThemeType.token("accent_primary"))
