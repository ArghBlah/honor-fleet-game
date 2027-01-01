# Build 410 (Packet 11): Shared Lockable Rich Tooltip Panel & [term:...] Glossary Linker.
# Parses [term:key] or [term:key|Label] tags backed by GlossaryOverlay.lookup_term().
# Hovering shows a formatted CIC tooltip; middle-clicking (or pressing T while hovering)
# opens a lockable floating card with clickable [term:...] links that expand inline!
class_name RichTooltipPanel
extends PanelContainer

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const GlossaryOverlayType = preload("res://scripts/ui/glossary_overlay.gd")

static var _locked_cards: Array = []

var _title_lbl: Label
var _tag_lbl: Label
var _body_rtl: RichTextLabel
var _hint_lbl: Label
var _close_btn: Button
var _term_card: PanelContainer
var _term_title: Label
var _term_body: Label
var _is_locked: bool = false


func _init(p_title: String = "", p_tag: String = "", p_raw_text: String = "", p_locked: bool = false) -> void:
	_is_locked = p_locked
	mouse_filter = Control.MOUSE_FILTER_STOP if p_locked else Control.MOUSE_FILTER_IGNORE
	z_index = 260
	var sb: StyleBoxFlat = CicThemeType.make_panel_style(true, true, 12.0, 9.0)
	sb.border_color = CicThemeType.token("accent_secondary") if p_locked else CicThemeType.token("accent_primary")
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(310.0, 0.0)

	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(290.0, 0.0)
	vb.add_theme_constant_override("separation", 5)
	add_child(vb)

	if p_title != "" or p_tag != "" or p_locked:
		var hdr := HBoxContainer.new()
		hdr.add_theme_constant_override("separation", 6)
		vb.add_child(hdr)

		_title_lbl = Label.new()
		_title_lbl.text = p_title if p_title != "" else "CIC BRIEF"
		_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_title_lbl.add_theme_font_size_override("font_size", 13)
		_title_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_primary"))
		CicThemeType.apply_bold(_title_lbl)
		hdr.add_child(_title_lbl)

		if p_tag != "":
			_tag_lbl = Label.new()
			_tag_lbl.text = p_tag
			_tag_lbl.add_theme_font_size_override("font_size", 10)
			_tag_lbl.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
			CicThemeType.apply_mono(_tag_lbl, true)
			hdr.add_child(_tag_lbl)

		if p_locked:
			_close_btn = Button.new()
			_close_btn.text = "✕"
			_close_btn.custom_minimum_size = Vector2(22.0, 20.0)
			_close_btn.focus_mode = Control.FOCUS_NONE
			_close_btn.add_theme_font_size_override("font_size", 11)
			_close_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", false))
			_close_btn.pressed.connect(func() -> void: close_card())
			hdr.add_child(_close_btn)

	_body_rtl = RichTextLabel.new()
	_body_rtl.bbcode_enabled = true
	_body_rtl.fit_content = true
	_body_rtl.scroll_active = false
	_body_rtl.custom_minimum_size = Vector2(290.0, 0.0)
	_body_rtl.mouse_filter = Control.MOUSE_FILTER_STOP if p_locked else Control.MOUSE_FILTER_IGNORE
	_body_rtl.add_theme_font_size_override("normal_font_size", 12)
	_body_rtl.add_theme_font_size_override("bold_font_size", 12)
	_body_rtl.add_theme_color_override("default_color", CicThemeType.token("text_main"))
	_body_rtl.text = format_bbcode(p_raw_text, p_locked)
	if p_locked:
		_body_rtl.meta_clicked.connect(_on_term_clicked)
	vb.add_child(_body_rtl)

	# Inline glossary drawer inside locked cards when clicking a [term:...] link
	_term_card = PanelContainer.new()
	_term_card.visible = false
	var tsb: StyleBoxFlat = CicThemeType.make_panel_style(false, false, 8.0, 6.0)
	tsb.border_color = CicThemeType.token("accent_secondary")
	tsb.border_width_left = 3
	_term_card.add_theme_stylebox_override("panel", tsb)
	vb.add_child(_term_card)

	var tvb := VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 3)
	_term_card.add_child(tvb)

	_term_title = Label.new()
	_term_title.add_theme_font_size_override("font_size", 12)
	_term_title.add_theme_color_override("font_color", CicThemeType.token("accent_secondary"))
	CicThemeType.apply_bold(_term_title)
	tvb.add_child(_term_title)

	_term_body = Label.new()
	_term_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_term_body.custom_minimum_size = Vector2(272.0, 0.0)
	_term_body.add_theme_font_size_override("font_size", 11)
	_term_body.add_theme_color_override("font_color", CicThemeType.token("text_main"))
	tvb.add_child(_term_body)

	# Auto-preview the first [term:...] inside hover tooltips so players learn terms on sight
	if not p_locked:
		var first_key: String = extract_first_term_key(p_raw_text)
		if first_key != "":
			_show_term_preview(first_key)

	_hint_lbl = Label.new()
	_hint_lbl.add_theme_font_size_override("font_size", 10)
	_hint_lbl.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
	CicThemeType.apply_mono(_hint_lbl, false)
	_hint_lbl.text = "LOCKED · Click highlighted terms · ESC / ✕ to close" if p_locked else "Middle-click to lock & inspect glossary links · F1 Glossary"
	vb.add_child(_hint_lbl)


func _on_term_clicked(meta: Variant) -> void:
	var key: String = str(meta)
	if key.begins_with("term:"):
		_show_term_preview(key.trim_prefix("term:"))


func _show_term_preview(term_key: String) -> void:
	var info: Dictionary = GlossaryOverlayType.lookup_term(term_key)
	if info.is_empty():
		return
	_term_title.text = "%s  [%s]" % [str(info["term"]), str(info["tag"])]
	_term_body.text = str(info["body"])
	_term_card.visible = true


func close_card() -> void:
	_locked_cards.erase(self)
	queue_free()


static func close_all_locked() -> int:
	var count: int = 0
	var copy: Array = _locked_cards.duplicate()
	_locked_cards.clear()
	for c_raw in copy:
		if is_instance_valid(c_raw):
			(c_raw as Node).queue_free()
			count += 1
	return count


static func has_locked_cards() -> bool:
	var alive: Array = []
	for c_raw in _locked_cards:
		if is_instance_valid(c_raw):
			alive.append(c_raw)
	_locked_cards = alive
	return not _locked_cards.is_empty()


static func extract_first_term_key(raw: String) -> String:
	var re := RegEx.new()
	re.compile("\\[term:([^\\]|]+)(?:\\|[^\\]]+)?\\]")
	var m: RegExMatch = re.search(raw)
	if m != null:
		return str(m.get_string(1)).strip_edges()
	return ""


static func format_bbcode(raw: String, clickable: bool = true) -> String:
	var re := RegEx.new()
	re.compile("\\[term:([^\\]|]+)(?:\\|([^\\]]+))?\\]")
	var out: String = raw
	var matches: Array[RegExMatch] = re.search_all(raw)
	# Replace from right to left so offsets remain valid
	for i in range(matches.size() - 1, -1, -1):
		var m: RegExMatch = matches[i]
		var key: String = str(m.get_string(1)).strip_edges()
		var custom_lbl: String = str(m.get_string(2)).strip_edges()
		var info: Dictionary = GlossaryOverlayType.lookup_term(key)
		var disp: String = custom_lbl if custom_lbl != "" else (str(info.get("term", key)) if not info.is_empty() else key.replace("_", " ").capitalize())
		var rep: String = "[url=term:%s][color=#7ce8ff][u]%s[/u][/color][/url]" % [key, disp] if clickable else "[color=#7ce8ff][b]%s[/b][/color]" % disp
		out = out.substr(0, m.get_start()) + rep + out.substr(m.get_end())
	return out


static func strip_term_tags(raw: String) -> String:
	var re := RegEx.new()
	re.compile("\\[term:([^\\]|]+)(?:\\|([^\\]]+))?\\]")
	var out: String = raw
	var matches: Array[RegExMatch] = re.search_all(raw)
	for i in range(matches.size() - 1, -1, -1):
		var m: RegExMatch = matches[i]
		var key: String = str(m.get_string(1)).strip_edges()
		var custom_lbl: String = str(m.get_string(2)).strip_edges()
		var disp: String = custom_lbl if custom_lbl != "" else key.replace("_", " ").capitalize()
		out = out.substr(0, m.get_start()) + disp + out.substr(m.get_end())
	return out


# Factory for Godot's Control._make_custom_tooltip(for_text) override.
# Accepts structured strings: "Title|TAG|Body with [term:key] links" or plain text with [term:...].
static func make_tooltip_control(for_text: String) -> Control:
	if for_text.strip_edges() == "":
		return null
	var title: String = ""
	var tag: String = ""
	var body: String = for_text
	if for_text.begins_with("RICH::"):
		var parts: PackedStringArray = for_text.trim_prefix("RICH::").split("::", true, 2)
		if parts.size() >= 3:
			title = parts[0]
			tag = parts[1]
			body = parts[2]
		elif parts.size() == 2:
			title = parts[0]
			body = parts[1]
	return new(title, tag, body, false)


# Spawns a locked, interactive tooltip card anchored near screen_pos inside host_layer.
static func spawn_locked_card(host_layer: Control, title: String, tag: String, raw_text: String, screen_pos: Vector2) -> Control:
	if host_layer == null:
		return null
	close_all_locked()
	var card: Control = new(title, tag, raw_text, true)
	host_layer.add_child(card)
	var vp: Vector2 = host_layer.get_viewport_rect().size
	var cx: float = clampf(screen_pos.x + 14.0, 14.0, maxf(14.0, vp.x - 340.0))
	var cy: float = clampf(screen_pos.y + 14.0, 14.0, maxf(14.0, vp.y - 240.0))
	card.position = Vector2(cx, cy)
	_locked_cards.append(card)
	return card


# Convenience binder: attaches a rich tooltip + middle-click lock to any existing Control.
static func attach_to(ctrl: Control, host_layer: Control, title: String, tag: String, raw_text: String) -> void:
	if ctrl == null:
		return
	var plain: String = strip_term_tags(raw_text)
	var first_key: String = extract_first_term_key(raw_text)
	var extra: String = ""
	if first_key != "":
		var info: Dictionary = GlossaryOverlayType.lookup_term(first_key)
		if not info.is_empty():
			extra = "\n\n%s: %s" % [str(info["term"]), str(info["body"])]
	ctrl.tooltip_text = "%s\n%s%s\n\n[Middle-click to lock & inspect glossary terms]" % [title, plain, extra]
	ctrl.set_meta("rich_tt_title", title)
	ctrl.set_meta("rich_tt_tag", tag)
	ctrl.set_meta("rich_tt_body", raw_text)
	if not ctrl.has_meta("rich_tt_bound"):
		ctrl.set_meta("rich_tt_bound", true)
		ctrl.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton:
				var mb: InputEventMouseButton = ev as InputEventMouseButton
				if mb.pressed and mb.button_index == MOUSE_BUTTON_MIDDLE:
					var t: String = str(ctrl.get_meta("rich_tt_title", title))
					var g_tag: String = str(ctrl.get_meta("rich_tt_tag", tag))
					var b: String = str(ctrl.get_meta("rich_tt_body", raw_text))
					spawn_locked_card(host_layer, t, g_tag, b, ctrl.get_viewport().get_mouse_position())
					ctrl.accept_event()
		)
