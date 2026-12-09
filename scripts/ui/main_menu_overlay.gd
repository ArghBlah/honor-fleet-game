# Build 108: Startup Main Menu Launcher so players can enter the 4X Strategic Campaign
# OR jump straight into Tactical Skirmish / Set-Piece Scenarios / Scenario Editor in one click.
class_name MainMenuOverlay
extends Control

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")

signal new_campaign_requested(faction_id: String)
signal continue_campaign_requested()
signal quick_tactical_requested()
signal scenario_editor_requested()
signal settings_requested()

var build_tag := "108"
var continue_btn: Button
var picker_panel: PanelContainer
var faction_desc_lbl: RichTextLabel
var selected_faction := "manticore"
var faction_btns: Dictionary = {}


func _init(p_build: String = "108") -> void:
	build_tag = p_build
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_build_menu()
	refresh_continue_state()


func _style_box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 16.0
	sb.content_margin_bottom = 16.0
	return sb


func _build_menu() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.015, 0.022, 0.042, 0.96)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(680.0, 0.0)
	card.add_theme_stylebox_override("panel", _style_box(Color(0.04, 0.06, 0.11, 0.96), Color(0.32, 0.68, 0.92, 0.85)))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var title_lbl := Label.new()
	title_lbl.text = "HONOR FLEET"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 32)
	title_lbl.add_theme_color_override("font_color", Color(0.45, 0.90, 1.0))
	vbox.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "Build %s  ·  4X Galactic Strategy & SITS Tactical Space Naval Warfare" % build_tag
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 13)
	sub_lbl.add_theme_color_override("font_color", Color(0.68, 0.78, 0.90))
	vbox.add_child(sub_lbl)

	vbox.add_child(HSeparator.new())

	continue_btn = Button.new()
	continue_btn.custom_minimum_size = Vector2(0.0, 42.0)
	continue_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.68))
	continue_btn.pressed.connect(func() -> void: continue_campaign_requested.emit())
	vbox.add_child(continue_btn)

	var new_btn := Button.new()
	new_btn.text = "New 4X Strategic Campaign  (Choose Star Empire)"
	new_btn.custom_minimum_size = Vector2(0.0, 42.0)
	new_btn.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
	new_btn.pressed.connect(func() -> void:
		picker_panel.visible = not picker_panel.visible
		_select_faction(selected_faction)
	)
	vbox.add_child(new_btn)

	# Inline 4-Empire Campaign Picker
	picker_panel = PanelContainer.new()
	picker_panel.add_theme_stylebox_override("panel", _style_box(Color(0.025, 0.04, 0.075, 0.95), Color(0.28, 0.52, 0.72, 0.75)))
	picker_panel.visible = false
	vbox.add_child(picker_panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	picker_panel.add_child(pv)

	var f_row := HBoxContainer.new()
	f_row.alignment = BoxContainer.ALIGNMENT_CENTER
	f_row.add_theme_constant_override("separation", 8)
	pv.add_child(f_row)
	for fid in StrategicStateType.PLAYABLE_FACTIONS:
		var fd: Dictionary = StrategicStateType.FACTION_DEFS[fid]
		var fb := Button.new()
		fb.text = "%s · %s" % [str(fd["short"]), str(fid).capitalize()]
		fb.custom_minimum_size = Vector2(142.0, 34.0)
		var cap_f := str(fid)
		fb.pressed.connect(func() -> void: _select_faction(cap_f))
		f_row.add_child(fb)
		faction_btns[cap_f] = fb

	faction_desc_lbl = RichTextLabel.new()
	faction_desc_lbl.bbcode_enabled = true
	faction_desc_lbl.fit_content = true
	faction_desc_lbl.scroll_active = false
	pv.add_child(faction_desc_lbl)

	var launch_btn := Button.new()
	launch_btn.text = "Launch Strategic Campaign"
	launch_btn.custom_minimum_size = Vector2(0.0, 38.0)
	launch_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.65))
	launch_btn.pressed.connect(func() -> void: new_campaign_requested.emit(selected_faction))
	pv.add_child(launch_btn)

	vbox.add_child(HSeparator.new())

	var tac_row := HBoxContainer.new()
	tac_row.add_theme_constant_override("separation", 12)
	vbox.add_child(tac_row)

	var quick_btn := Button.new()
	quick_btn.text = "Quick Tactical Battle / Scenarios"
	quick_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quick_btn.custom_minimum_size = Vector2(0.0, 42.0)
	quick_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	quick_btn.pressed.connect(func() -> void: quick_tactical_requested.emit())
	tac_row.add_child(quick_btn)

	var ed_btn := Button.new()
	ed_btn.text = "Scenario Editor"
	ed_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ed_btn.custom_minimum_size = Vector2(0.0, 42.0)
	ed_btn.pressed.connect(func() -> void: scenario_editor_requested.emit())
	tac_row.add_child(ed_btn)

	var set_btn := Button.new()
	set_btn.text = "Settings (UI Text Size)"
	set_btn.custom_minimum_size = Vector2(0.0, 36.0)
	set_btn.add_theme_color_override("font_color", Color(0.74, 0.88, 1.0))
	set_btn.pressed.connect(func() -> void: settings_requested.emit())
	vbox.add_child(set_btn)


func _select_faction(fid: String) -> void:
	selected_faction = fid
	for k in faction_btns.keys():
		var b: Button = faction_btns[k]
		var fc := StrategicStateType.faction_color(str(k))
		b.modulate = Color(fc.r + 0.25, fc.g + 0.25, fc.b + 0.25) if str(k) == fid else Color(0.75, 0.78, 0.85)
	var fd: Dictionary = StrategicStateType.FACTION_DEFS[fid]
	var hex_c := StrategicStateType.faction_color(fid).to_html(false)
	faction_desc_lbl.text = "[color=#%s][b]%s (%s)[/b][/color]
[color=#7aff9a]Pros:[/color] %s
[color=#ff8a75]Cons:[/color] %s
[color=#b8cde0]Annual Budget: %d Cr · Starting Missiles: %d · Approval: %d%%[/color]" % [
		hex_c, str(fd["name"]), str(fd["short"]), str(fd["pros"]), str(fd["cons"]),
		int(fd["annual_budget"]), int(fd["start_missiles"]), roundi(float(fd["start_approval"]))]


func refresh_continue_state() -> void:
	if continue_btn == null:
		return
	var info := StrategicStateType.save_summary()
	if info.is_empty():
		continue_btn.text = "Continue Strategic Campaign  (No Saved Campaign)"
		continue_btn.disabled = true
	else:
		continue_btn.text = "Continue Strategic Campaign  —  %s (%s · %d Fleets)" % [
			str(info["faction_name"]), str(info["date"]), int(info["fleets"])]
		continue_btn.disabled = false
