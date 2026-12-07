extends RefCounted

# The right-click ship menu.
# Moved out of playtest.gd (Build 80). Same rules, same code; the only change is that it reaches
# the battle state through `g` (the playtest scene). Calls and variables of playtest.gd read as g.something.

const CommandIconsType = preload("res://scripts/ui/command_icons.gd")
const SilentRunningType = preload("res://scripts/combat/silent_running.gd")
const StealthType = preload("res://scripts/combat/stealth.gd")   # Build 89

var g


func _init(host) -> void:
	g = host

func _build_ship_menu() -> void:
	g.ship_menu = PopupMenu.new()
	g.ship_menu.add_theme_constant_override("icon_max_width", g.CMD_ICON_PX)
	g.ship_menu.id_pressed.connect(_on_ship_menu)
	g.add_child(g.ship_menu)

func _open_ship_menu(key: String, at: Vector2) -> void:
	if g.state != "plan" or g.replay_mode:
		return
	var s = g._ship(key)
	if s.is_empty() or not bool(s["alive"]):
		return
	if not (key in g.launch_group):
		g._on_roster_picked(key)
	var active = g._active_friendly()
	var group_note = " (%d ships)" % g.launch_group.size() if g.launch_group.size() > 1 else ""
	g.ship_menu.clear()
	g.ship_menu.add_separator("%s%s" % [active["name"], group_note])
	g.ship_menu.add_item("Cancel move orders", g.MENU_CANCEL_MOVE)
	g.ship_menu.add_icon_item(g._icon("broadside"), "Broadside to the enemy", g.MENU_BROADSIDE)
	g.ship_menu.add_separator("Formation")
	var form = g._formation_of(active)
	var current_type = str(form.get("type", "none")) if not form.is_empty() else "none"
	for i in range(g.FORMATION_TYPES.size()):
		g.ship_menu.add_radio_check_item(str(g.FORMATION_TYPES[i][1]), g.MENU_FORMATION + i)
		g.ship_menu.set_item_checked(g.ship_menu.get_item_index(g.MENU_FORMATION + i), str(g.FORMATION_TYPES[i][0]) == current_type)
	var spacing = float(form.get("spacing", g.formation_spacing_spin.value)) if not form.is_empty() else float(g.formation_spacing_spin.value)
	for i in range(g.SPACING_CHOICES.size()):
		var hx: int = g.SPACING_CHOICES[i]
		g.ship_menu.add_radio_check_item("Spacing %d hexes%s" % [hx, " (screen: escorts share PD)" if hx <= 3 else ""], g.MENU_SPACING + i)
		g.ship_menu.set_item_checked(g.ship_menu.get_item_index(g.MENU_SPACING + i), roundi(spacing) == hx)
	g.ship_menu.add_separator("Wedge")
	var wedge = str(active.get("wedge_side", ""))
	var wedge_names = ["Level", "Wedge to port", "Wedge to starboard"]
	var wedge_icons = ["wedge_level", "wedge_port", "wedge_starboard"]
	for i in range(3):
		g.ship_menu.add_icon_radio_check_item(g._icon(wedge_icons[i]), wedge_names[i], g.MENU_WEDGE + i)
		g.ship_menu.set_item_checked(g.ship_menu.get_item_index(g.MENU_WEDGE + i), wedge == ["", "port", "starboard"][i])
	g.ship_menu.add_separator("Countermissiles")
	var posture = str(active.get("cm_posture", "standard"))
	var postures = ["manual", "light", "standard", "heavy"]
	for i in range(4):
		g.ship_menu.add_icon_radio_check_item(g._icon("cm_%d" % i), "CM %s" % postures[i], g.MENU_CM + i)
		g.ship_menu.set_item_checked(g.ship_menu.get_item_index(g.MENU_CM + i), posture == postures[i])
	g.ship_menu.add_separator("Crew alert")
	for i in range(g.ALERT_LEVELS.size()):
		var level: String = g.ALERT_LEVELS[i]
		g.ship_menu.add_icon_radio_check_item(CommandIconsType.texture("alert", g.ALERT_LAMP.get(level, Color.WHITE)), str(g.ALERT_NAMES[level]), g.MENU_ALERT + i)
		g.ship_menu.set_item_checked(g.ship_menu.get_item_index(g.MENU_ALERT + i), g._alert(active) == level)
	g.ship_menu.add_separator("Emissions")
	var silent_text = "Run silent"
	if SilentRunningType.is_silent(active):
		silent_text = "Go loud (%d s to full drive)" % int(SilentRunningType.WAKE_S)
	elif SilentRunningType.is_waking(active):
		silent_text = "Run silent again"
	g.ship_menu.add_icon_item(g._icon("silent"), silent_text, g.MENU_SILENT)
	# Build 89: stealth. Silent running can't be changed while the ship is dark or waking.
	var dark = StealthType.active(active)
	g.ship_menu.set_item_disabled(g.ship_menu.get_item_index(g.MENU_SILENT), dark)
	var stealth_text = "Go dark (stealth: coast, found at %d hexes)" % int(round(g.PASSIVE_SHIP_RANGE * StealthType.DETECT_FACTOR))
	if StealthType.is_dark(active):
		stealth_text = "Wake up (%d s to full readiness)" % int(StealthType.READY_AT_S)
	elif StealthType.is_waking(active):
		stealth_text = "Go dark again"
	g.ship_menu.add_icon_item(g._icon("silent"), stealth_text, g.MENU_STEALTH)
	# Build 90: clamp the menu inside the visible viewport so it moves up rather than clipping off the bottom.
	var vp = g.get_viewport_rect().size
	var margin = 8.0
	g.ship_menu.max_size = Vector2i(maxi(200, int(vp.x - margin * 2.0)), maxi(200, int(vp.y - margin * 2.0)))
	g.ship_menu.reset_size()
	var cur_msz = Vector2(g.ship_menu.size)
	var min_msz = Vector2(g.ship_menu.get_contents_minimum_size())
	var est_sz = Vector2(maxf(cur_msz.x, min_msz.x), minf(maxf(cur_msz.y, min_msz.y), vp.y - margin * 2.0))
	var px = clampf(at.x, margin, maxf(margin, vp.x - est_sz.x - margin))
	var py = clampf(at.y, margin, maxf(margin, vp.y - est_sz.y - margin))
	g.ship_menu.position = Vector2i(roundi(px), roundi(py))
	g.ship_menu.popup()
	# Re-clamp after popup() finishes laying out icons and separators.
	var real_sz = Vector2(g.ship_menu.size)
	var px2 = clampf(float(g.ship_menu.position.x), margin, maxf(margin, vp.x - real_sz.x - margin))
	var py2 = clampf(float(g.ship_menu.position.y), margin, maxf(margin, vp.y - real_sz.y - margin))
	g.ship_menu.position = Vector2i(roundi(px2), roundi(py2))

func _on_ship_menu(id: int) -> void:
	if id == g.MENU_CANCEL_MOVE:
		g._cancel_move_orders()
	elif id == g.MENU_BROADSIDE:
		g._on_broadside()
	elif id >= g.MENU_STEALTH:
		g._on_stealth_pressed()
	elif id >= g.MENU_SILENT:
		g._on_silent_pressed()
	elif id >= g.MENU_ALERT:
		g.alert_option.select(id - g.MENU_ALERT)
		g._on_alert_selected(id - g.MENU_ALERT)
	elif id >= g.MENU_CM:
		g.cm_posture_option.select(id - g.MENU_CM)
		g._on_cm_posture_selected(id - g.MENU_CM)
	elif id >= g.MENU_WEDGE:
		g.wedge_option.select(id - g.MENU_WEDGE)
		g._order_wedge(g._active_friendly(), ["", "port", "starboard"][id - g.MENU_WEDGE])
	elif id >= g.MENU_SPACING:
		g.formation_spacing_spin.value = float(g.SPACING_CHOICES[id - g.MENU_SPACING])
		g._log("Formation spacing: %d hexes." % int(g.SPACING_CHOICES[id - g.MENU_SPACING]))
	elif id >= g.MENU_FORMATION:
		g.formation_option.select(id - g.MENU_FORMATION)
		g._on_formation_selected(id - g.MENU_FORMATION)
	g._update_status()
	g.queue_redraw()
