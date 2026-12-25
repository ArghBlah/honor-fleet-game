# Build 322: Compact clickable ship row using real top-down 1024px ship sprites + Hull/Ammo micro-bars.
# Designed for the docked right-edge Selected Fleet Panel (zero ScrollContainers).
class_name FleetShipRow
extends Button

const ShipSpriteLibraryType = preload("res://scripts/ui/ship_sprite_library.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")

var _hull_frac: float = 1.0
var _ammo_frac: float = 1.0
var _hull_fill_rect: ColorRect = null
var _ammo_fill_rect: ColorRect = null


static func resolve_strategic_tier(class_id: String, class_label: String) -> String:
	var cid: String = class_id.strip_edges().to_lower()
	var lbl: String = class_label.strip_edges().to_upper()
	if cid.contains("clac") or lbl.contains("(CLAC)"):
		return "clac"
	if cid.contains("lac") or lbl.contains("(LAC)"):
		return "lac"
	if cid.contains("sdp") or cid.contains("pod") or lbl.contains("SD(P)") or lbl.contains("SDP"):
		return "podnought"
	if cid.contains("wayfarer") or cid.contains("liberator") or cid.contains("freighter") or cid.contains("tender") or cid.contains("daedalus") or cid.contains("minelayer"):
		return "merchant"
	if lbl.contains("(SD)") or lbl.contains("(DN)") or lbl.contains("(BB)") or cid in ["reliant", "astra", "mars_b", "mendelssohn", "silesia"]:
		return "waller"
	if lbl.contains("(BC)") or lbl.contains("BC(P)") or cid in ["star_knight", "sword", "jarmon"]:
		return "battlecruiser"
	if lbl.contains("(CA)") or lbl.contains("(CL)") or lbl.contains("CL(P)") or cid in ["crusader", "prince_consort", "telmach", "emden", "courageous", "brilliance", "nachtschatten", "wroclaw", "apollo", "conqueror"]:
		return "cruiser"
	return "escort"


static func short_class_code(class_label: String) -> String:
	var lp: int = class_label.find("(")
	var rp: int = class_label.find(")")
	if lp >= 0 and rp > lp + 1:
		return class_label.substr(lp + 1, rp - lp - 1)
	return class_label.substr(0, mini(6, class_label.length())).to_upper()


func _init(
	ship_dict: Dictionary,
	faction_id: String,
	class_label: String,
	status_tags: String = "",
	accent_col: Color = Color(0.455, 0.898, 0.835, 1.0),
	warn_col: Color = Color(0.0, 0.0, 0.0, 0.0)
) -> void:
	text = ""
	custom_minimum_size = Vector2(0.0, 34.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = Color(0.032, 0.072, 0.098, 0.88)
	sb_n.border_color = Color(accent_col.r, accent_col.g, accent_col.b, 0.24)
	sb_n.set_border_width_all(1)
	sb_n.border_width_left = 2
	sb_n.set_corner_radius_all(2)
	var sb_h := sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.062, 0.130, 0.168, 0.96)
	sb_h.border_color = Color(accent_col.r, accent_col.g, accent_col.b, 0.72)
	var sb_p := sb_n.duplicate() as StyleBoxFlat
	sb_p.bg_color = Color(0.088, 0.175, 0.215, 0.98)
	sb_p.border_color = accent_col
	add_theme_stylebox_override("normal", sb_n)
	add_theme_stylebox_override("hover", sb_h)
	add_theme_stylebox_override("pressed", sb_p)
	add_theme_stylebox_override("focus", sb_h)

	var h_pct: float = clampf(float(ship_dict.get("hull_pct", 100.0)), 0.0, 100.0)
	var m_pct: float = clampf(float(ship_dict.get("mag_pct", 100.0)), 0.0, 100.0)
	var cm_pct: float = clampf(float(ship_dict.get("cm_pct", 100.0)), 0.0, 100.0)
	var crew_pct: float = clampf(float(ship_dict.get("crew_pct", 100.0)), 0.0, 100.0)
	var fat_pct: float = clampf(float(ship_dict.get("fatigue_pct", 0.0)), 0.0, 100.0)
	_hull_frac = h_pct / 100.0
	_ammo_frac = m_pct / 100.0

	var cid: String = str(ship_dict.get("class_id", ""))
	var tier: String = resolve_strategic_tier(cid, class_label)
	var sh_name: String = str(ship_dict.get("name", "Ship"))
	var cap_raw: Variant = ship_dict.get("captain", {})
	var cap_name: String = "Assigned CO"
	if typeof(cap_raw) == TYPE_DICTIONARY and not (cap_raw as Dictionary).is_empty():
		cap_name = "%s %s" % [str((cap_raw as Dictionary).get("rank", "Capt")), str((cap_raw as Dictionary).get("name", ""))]
	tooltip_text = "%s — %s\nHull: %d%%  ·  Missiles: %d%%  ·  CM: %d%%\nCrew: %d%%  ·  Fatigue: %d%%\nCO: %s%s\nClick to open full Ship Status Dossier." % [
		sh_name,
		class_label,
		roundi(h_pct),
		roundi(m_pct),
		roundi(cm_pct),
		roundi(crew_pct),
		roundi(fat_pct),
		cap_name.strip_edges(),
		("\nStatus: " + status_tags.strip_edges()) if status_tags.strip_edges() != "" else "",
	]

	var mg := MarginContainer.new()
	mg.set_anchors_preset(Control.PRESET_FULL_RECT)
	mg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mg.add_theme_constant_override("margin_left", 6)
	mg.add_theme_constant_override("margin_right", 6)
	mg.add_theme_constant_override("margin_top", 2)
	mg.add_theme_constant_override("margin_bottom", 2)
	add_child(mg)

	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 6)
	mg.add_child(hb)

	# Real top-down 1024px ship sprite thumbnail
	var sprite_box := Control.new()
	sprite_box.custom_minimum_size = Vector2(46.0, 26.0)
	sprite_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sprite_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(sprite_box)

	var spr := TextureRect.new()
	spr.set_anchors_preset(Control.PRESET_FULL_RECT)
	spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex: Texture2D = ShipSpriteLibraryType.load_sprite(faction_id, tier, cid)
	if tex != null:
		spr.texture = tex
	var spr_tint := Color(0.95, 0.99, 1.0, 0.96)
	if h_pct < 50.0:
		spr_tint = Color(1.0, 0.72, 0.64, 0.94)
	elif h_pct < 80.0:
		spr_tint = Color(1.0, 0.90, 0.76, 0.96)
	spr.modulate = spr_tint
	sprite_box.add_child(spr)

	# Name + compact class / tag line
	var info_v := VBoxContainer.new()
	info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_v.add_theme_constant_override("separation", -1)
	hb.add_child(info_v)

	var name_l := Label.new()
	name_l.text = sh_name
	name_l.clip_text = true
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_l.add_theme_font_size_override("font_size", 11)
	var name_col: Color = warn_col if warn_col.a > 0.1 else CicThemeType.token("text_main")
	name_l.add_theme_color_override("font_color", name_col)
	CicThemeType.apply_bold(name_l)
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_v.add_child(name_l)

	var sub_l := Label.new()
	var code_s: String = short_class_code(class_label)
	var trimmed_tags: String = status_tags.strip_edges()
	sub_l.text = ("%s · %s" % [code_s, trimmed_tags]) if trimmed_tags != "" else code_s
	sub_l.clip_text = true
	sub_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub_l.add_theme_font_size_override("font_size", 9)
	sub_l.add_theme_color_override("font_color", warn_col if warn_col.a > 0.1 else CicThemeType.token("text_muted"))
	CicThemeType.apply_mono(sub_l)
	sub_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_v.add_child(sub_l)

	# Stacked Hull & Ammo micro-bars on right
	var bars_v := VBoxContainer.new()
	bars_v.custom_minimum_size = Vector2(76.0, 22.0)
	bars_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bars_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars_v.add_theme_constant_override("separation", 3)
	hb.add_child(bars_v)

	var hull_col: Color = Color(0.32, 0.88, 0.78, 0.96) if h_pct >= 70.0 else (Color(0.96, 0.74, 0.24, 0.96) if h_pct >= 40.0 else Color(0.94, 0.36, 0.32, 0.96))
	var ammo_col: Color = Color(0.96, 0.66, 0.22, 0.96) if m_pct >= 35.0 else Color(0.94, 0.36, 0.32, 0.96)

	var h_row := _make_micro_bar_row("H", _hull_frac, hull_col, roundi(h_pct))
	_hull_fill_rect = h_row["fill"] as ColorRect
	bars_v.add_child(h_row["row"] as Control)

	var a_row := _make_micro_bar_row("M", _ammo_frac, ammo_col, roundi(m_pct))
	_ammo_fill_rect = a_row["fill"] as ColorRect
	bars_v.add_child(a_row["row"] as Control)


func _make_micro_bar_row(tag_ch: String, frac: float, fill_col: Color, pct_i: int) -> Dictionary:
	var rhb := HBoxContainer.new()
	rhb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rhb.add_theme_constant_override("separation", 3)

	var tl := Label.new()
	tl.text = tag_ch
	tl.custom_minimum_size = Vector2(9.0, 0.0)
	tl.add_theme_font_size_override("font_size", 8)
	tl.add_theme_color_override("font_color", Color(0.60, 0.72, 0.76))
	CicThemeType.apply_mono(tl)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rhb.add_child(tl)

	var track := ColorRect.new()
	track.color = Color(0.06, 0.11, 0.15, 0.95)
	track.custom_minimum_size = Vector2(40.0, 5.0)
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rhb.add_child(track)

	var fill := ColorRect.new()
	fill.color = fill_col
	fill.anchor_left = 0.0
	fill.anchor_top = 0.0
	fill.anchor_bottom = 1.0
	fill.anchor_right = clampf(frac, 0.0, 1.0)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(fill)

	var pl := Label.new()
	pl.text = "%d" % pct_i
	pl.custom_minimum_size = Vector2(21.0, 0.0)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pl.add_theme_font_size_override("font_size", 8)
	pl.add_theme_color_override("font_color", fill_col.lightened(0.18))
	CicThemeType.apply_mono(pl)
	pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rhb.add_child(pl)

	return {"row": rhb, "fill": fill}
