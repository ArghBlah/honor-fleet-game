extends RefCounted

# The right-click ship menu.
# Moved out of playtest.gd (Build 80). Build 91: collapsed long option groups into submenus that
# show the current setting right in the top-level label, and added proper screen-space + deferred
# clamping so the menu never clips off the bottom or right edge of the window.

const CommandIconsType = preload("res://scripts/ui/command_icons.gd")
const SilentRunningType = preload("res://scripts/combat/silent_running.gd")
const StealthType = preload("res://scripts/combat/stealth.gd")   # Build 89
const MissileTypesType = preload("res://scripts/combat/missile_types.gd") # Build 115
const EngineeringOpsType = preload("res://scripts/combat/engineering_ops.gd")
const FlagshipSignalsType = preload("res://scripts/combat/flagship_signals.gd")

const EMENU_ENGAGE := 1
const EMENU_STANDOFF := 2
const EMENU_FIRE_NOW := 3
const EMENU_FIRE_EW := 4
const EMENU_BOARD := 5
const EMENU_DEMAND := 6
const EMENU_PING := 7
const EMENU_CLEAR := 8
const EMENU_AIM_DRIVE := 9
const EMENU_AIM_WEAPONS := 10
const EMENU_AIM_SENSORS := 11

var g: Control
var enemy_menu: PopupMenu
var enemy_menu_target_id := ""
var enemy_menu_screen_pos := Vector2.ZERO
var form_sub: PopupMenu
var spacing_sub: PopupMenu
var wedge_sub: PopupMenu
var auto_wedge_sub: PopupMenu
var order_sub: PopupMenu
var screen_sub: PopupMenu
var _screen_consort_ids: Array[String] = []
var cm_sub: PopupMenu
var alert_sub: PopupMenu
var eng_sub: PopupMenu
var signal_sub: PopupMenu
var aim_sub: PopupMenu


func _init(host: Control) -> void:
	g = host


func _make_submenu(sub_name: String) -> PopupMenu:
	var sub := PopupMenu.new()
	sub.name = sub_name
	sub.add_theme_constant_override("icon_max_width", g.CMD_ICON_PX)
	sub.id_pressed.connect(_on_ship_menu)
	g.ship_menu.add_child(sub)
	return sub


func _build_ship_menu() -> void:
	g.ship_menu = PopupMenu.new()
	g.ship_menu.add_theme_constant_override("icon_max_width", g.CMD_ICON_PX)
	g.ship_menu.id_pressed.connect(_on_ship_menu)
	g.add_child(g.ship_menu)
	enemy_menu = PopupMenu.new()
	enemy_menu.add_theme_constant_override("icon_max_width", g.CMD_ICON_PX)
	enemy_menu.id_pressed.connect(_on_enemy_menu)
	g.add_child(enemy_menu)
	form_sub = _make_submenu("FormationSub")
	spacing_sub = _make_submenu("SpacingSub")
	wedge_sub = _make_submenu("WedgeSub")
	auto_wedge_sub = _make_submenu("AutoWedgeSub")
	order_sub = _make_submenu("OrderSub")
	screen_sub = _make_submenu("ScreenConsortSub")
	cm_sub = _make_submenu("CmSub")
	alert_sub = _make_submenu("AlertSub")
	eng_sub = _make_submenu("EngSub")
	signal_sub = _make_submenu("FlagshipSignalSub")
	aim_sub = _make_submenu("AimModeSub")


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
	form_sub.clear()
	spacing_sub.clear()
	wedge_sub.clear()
	auto_wedge_sub.clear()
	order_sub.clear()
	screen_sub.clear()
	_screen_consort_ids.clear()
	cm_sub.clear()
	alert_sub.clear()
	eng_sub.clear()
	signal_sub.clear()
	aim_sub.clear()

	g.ship_menu.add_separator("%s%s" % [active["name"], group_note])
	var has_wps: bool = false
	for mh_item in (g._move_helms() as Array):
		var mh: Dictionary = mh_item
		if not (mh.get("waypoints", []) as Array).is_empty():
			has_wps = true
			break
	if has_wps:
		g.ship_menu.add_item("Undo last waypoint", g.MENU_UNDO_WAYPOINT)
		g.ship_menu.add_item("Clear course & waypoints", g.MENU_CANCEL_MOVE)
	else:
		g.ship_menu.add_item("Cancel move orders", g.MENU_CANCEL_MOVE)
	g.ship_menu.add_icon_item(g._icon("broadside"), "Broadside to the enemy", g.MENU_BROADSIDE)
	g.ship_menu.add_icon_item(g._icon("broadside"), "Swap Broadside (180° Fresh Sidewall)", g.MENU_SWAP_BROADSIDE)

	# Build 280: SITS Flagship Signals submenu — coordinated fleet-wide orders.
	var sig_rcpts: Array = FlagshipSignalsType.signal_recipients(g)
	for si in range(FlagshipSignalsType.SIGNAL_ORDER.size()):
		var sid_k: String = str(FlagshipSignalsType.SIGNAL_ORDER[si])
		var sdef: Dictionary = FlagshipSignalsType.SIGNAL_DEFS[sid_k]
		signal_sub.add_icon_item(g._icon(str(sdef.get("icon", "broadside"))), str(sdef["label"]), g.MENU_FLAGSHIP_SIGNAL + si)
		var sig_idx_item: int = signal_sub.get_item_index(g.MENU_FLAGSHIP_SIGNAL + si)
		signal_sub.set_item_tooltip(sig_idx_item, str(sdef.get("desc", "")))
	g.ship_menu.add_submenu_node_item("Flagship signals (%d ships)" % sig_rcpts.size(), signal_sub)

	# Build 91: submenus keep the main menu compact (~9 rows) while showing current choices at a glance.
	g.ship_menu.add_separator("Ship & formation")
	var form = g._formation_of(active)
	var current_type = str(form.get("type", "none")) if not form.is_empty() else "none"
	var current_form_label = "None"
	for i in range(g.FORMATION_TYPES.size()):
		var flabel = str(g.FORMATION_TYPES[i][1])
		form_sub.add_radio_check_item(flabel, g.MENU_FORMATION + i)
		var is_cur = str(g.FORMATION_TYPES[i][0]) == current_type
		form_sub.set_item_checked(form_sub.get_item_index(g.MENU_FORMATION + i), is_cur)
		if is_cur:
			current_form_label = flabel
	g.ship_menu.add_submenu_node_item("Formation: %s" % current_form_label, form_sub)

	var spacing = float(form.get("spacing", g.formation_spacing_spin.value)) if not form.is_empty() else float(g.formation_spacing_spin.value)
	for i in range(g.SPACING_CHOICES.size()):
		var hx: int = g.SPACING_CHOICES[i]
		spacing_sub.add_radio_check_item("%d hexes%s" % [hx, " (screen: escorts share PD)" if hx <= 3 else ""], g.MENU_SPACING + i)
		spacing_sub.set_item_checked(spacing_sub.get_item_index(g.MENU_SPACING + i), roundi(spacing) == hx)
	g.ship_menu.add_submenu_node_item("Spacing: %d hexes" % roundi(spacing), spacing_sub)

	var wedge = str(active.get("wedge_side", ""))
	var wedge_names = ["Level", "Port", "Starboard"]
	var wedge_icons = ["wedge_level", "wedge_port", "wedge_starboard"]
	var current_wedge_label = "Level"
	for i in range(3):
		wedge_sub.add_icon_radio_check_item(g._icon(wedge_icons[i]), "Wedge: %s" % wedge_names[i], g.MENU_WEDGE + i)
		var is_w = wedge == ["", "port", "starboard"][i]
		wedge_sub.set_item_checked(wedge_sub.get_item_index(g.MENU_WEDGE + i), is_w)
		if is_w:
			current_wedge_label = wedge_names[i]
	# Build 329: Bow/Stern Wall & Wedge Interposition toggles inside Wedge submenu
	wedge_sub.add_separator("Aspect Hardening & Interposition")
	var bw_cap: bool = bool(active.get("bow_wall_capable", false))
	wedge_sub.add_check_item("Bow Wall (-2 fwd pen, blocks bow chase)" if bw_cap else "Bow Wall (Requires Defenses Lv 1 / Era II hull)", g.MENU_BOW_WALL)
	wedge_sub.set_item_checked(wedge_sub.get_item_index(g.MENU_BOW_WALL), bool(active.get("bow_wall", false)))
	wedge_sub.set_item_disabled(wedge_sub.get_item_index(g.MENU_BOW_WALL), not bw_cap)
	wedge_sub.add_check_item("Stern Wall (-2 aft pen, blocks aft chase)" if bw_cap else "Stern Wall (Requires Defenses Lv 1 / Era II hull)", g.MENU_STERN_WALL)
	wedge_sub.set_item_checked(wedge_sub.get_item_index(g.MENU_STERN_WALL), bool(active.get("stern_wall", false)))
	wedge_sub.set_item_disabled(wedge_sub.get_item_index(g.MENU_STERN_WALL), not bw_cap)
	var alive_fr_cnt: int = 0
	for f_cnt_raw in (g.friendlies as Array):
		if bool((f_cnt_raw as Dictionary).get("alive", false)):
			alive_fr_cnt += 1
	wedge_sub.add_check_item("Wedge Interpose (Roll wedge to shield consort)", g.MENU_WEDGE_INTERPOSE)
	wedge_sub.set_item_checked(wedge_sub.get_item_index(g.MENU_WEDGE_INTERPOSE), bool(active.get("wedge_interpose", false)))
	wedge_sub.set_item_disabled(wedge_sub.get_item_index(g.MENU_WEDGE_INTERPOSE), alive_fr_cnt < 2)
	g.ship_menu.add_submenu_node_item("Wedge: %s" % current_wedge_label, wedge_sub)

	# Build 329 + Build 412 (Packet 13): Targeted Subsystem Aim submenu (AIM: DRV / AIM: WPN / AIM: SEN)
	var cur_aim: String = str(active.get("aim_mode", ""))
	var aim_ids: Array[String] = ["", "drive", "weapons", "sensors"]
	var aim_labels: Array[String] = [
		"Standard (center-mass)",
		"Target Drives — AIM: DRV (+1 MQL / -1 beam depth)",
		"Target Weapons — AIM: WPN (+1 MQL / -1 beam depth)",
		"Target Bridge/Sensors/FC — AIM: SEN (+1 MQL / -1 beam depth)",
	]
	var aim_short: String = "Standard"
	for ai in range(aim_ids.size()):
		aim_sub.add_radio_check_item(aim_labels[ai], g.MENU_AIM_MODE + ai)
		var is_ai: bool = (cur_aim == aim_ids[ai])
		aim_sub.set_item_checked(aim_sub.get_item_index(g.MENU_AIM_MODE + ai), is_ai)
		if is_ai:
			aim_short = ["Standard", "Drives (DRV)", "Weapons (WPN)", "Sensors/FC (SEN)"][ai]
	g.ship_menu.add_submenu_node_item("Target aim: %s" % aim_short, aim_sub)

	var aw_cur = str(active.get("auto_wedge", "manual"))
	var aw_ids = ["manual", "aggressive", "balanced", "cautious"]
	var aw_labels = ["Manual", "Aggressive (10+ msl)", "Balanced (6+ msl)", "Cautious (3+ msl)"]
	var aw_short = "Manual"
	for i in range(aw_ids.size()):
		auto_wedge_sub.add_radio_check_item(aw_labels[i], g.MENU_AUTO_WEDGE + i)
		var is_aw = aw_cur == aw_ids[i]
		auto_wedge_sub.set_item_checked(auto_wedge_sub.get_item_index(g.MENU_AUTO_WEDGE + i), is_aw)
		if is_aw:
			aw_short = str(aw_ids[i]).capitalize()
	g.ship_menu.add_submenu_node_item("Auto-wedge: %s" % aw_short, auto_wedge_sub)

	var so_cur = str(active.get("standing_order", "none"))
	var so_ids = ["none", "engage", "screen", "standoff"]
	var so_labels = ["Manual (none)", "Engage target (auto-maneuver & fire)", "Screen flagship (escort & PD)", "Stand off (long-range kite & fire)"]
	var so_short = "Manual"
	for i in range(so_ids.size()):
		order_sub.add_radio_check_item(so_labels[i], g.MENU_STANDING_ORDER + i)
		var is_so = so_cur == so_ids[i]
		order_sub.set_item_checked(order_sub.get_item_index(g.MENU_STANDING_ORDER + i), is_so)
		if is_so:
			so_short = ["Manual", "Engage", "Screen", "Stand off"][i]
	g.ship_menu.add_submenu_node_item("Standing order: %s" % so_short, order_sub)

	# Build 277: Consort Protection submenu — assign escort to screen a specific friendly ship.
	var cur_consort_id: String = str(active.get("consort_id", ""))
	var scr_lbl: String = "None"
	var active_id: String = str(active.get("id", ""))
	_screen_consort_ids.append("")
	screen_sub.add_radio_check_item("Auto: Flagship", g.MENU_SCREEN_CONSORT)
	var is_auto_scr: bool = (so_cur == "screen" and cur_consort_id == "")
	screen_sub.set_item_checked(screen_sub.get_item_index(g.MENU_SCREEN_CONSORT), is_auto_scr)
	if is_auto_scr:
		scr_lbl = "Flagship"
	for fr_item in (g.friendlies as Array):
		var fr_d: Dictionary = fr_item
		if not bool(fr_d.get("alive", false)):
			continue
		var fid: String = str(fr_d.get("id", ""))
		if fid == active_id:
			continue
		var sidx: int = _screen_consort_ids.size()
		_screen_consort_ids.append(fid)
		var ftype: String = str((fr_d.get("data", {}) as Dictionary).get("type", ""))
		var flbl: String = "%s (%s)" % [str(fr_d.get("name", fid)), ftype] if ftype != "" else str(fr_d.get("name", fid))
		screen_sub.add_radio_check_item(flbl, g.MENU_SCREEN_CONSORT + sidx)
		var is_cur_c: bool = (so_cur == "screen" and cur_consort_id == fid)
		screen_sub.set_item_checked(screen_sub.get_item_index(g.MENU_SCREEN_CONSORT + sidx), is_cur_c)
		if is_cur_c:
			scr_lbl = str(fr_d.get("name", fid))
	g.ship_menu.add_submenu_node_item("Screen consort: %s" % scr_lbl, screen_sub)

	var posture = str(active.get("cm_posture", "standard"))
	var postures = ["manual", "light", "standard", "heavy", "custom"]
	for i in range(5):
		var icon_idx: int = mini(3, i)
		var lbl_p: String = "CM custom..." if i == 4 else "CM %s" % postures[i]
		cm_sub.add_icon_radio_check_item(g._icon("cm_%d" % icon_idx), lbl_p, g.MENU_CM + i)
		cm_sub.set_item_checked(cm_sub.get_item_index(g.MENU_CM + i), posture == postures[i])
	g.ship_menu.add_submenu_node_item("Countermissiles: %s" % posture.capitalize(), cm_sub)

	var cur_alert = g._alert(active)
	var current_alert_label = str(g.ALERT_NAMES.get(cur_alert, cur_alert))
	for i in range(g.ALERT_LEVELS.size()):
		var level: String = g.ALERT_LEVELS[i]
		alert_sub.add_icon_radio_check_item(CommandIconsType.texture("alert", g.ALERT_LAMP.get(level, Color.WHITE)), str(g.ALERT_NAMES[level]), g.MENU_ALERT + i)
		alert_sub.set_item_checked(alert_sub.get_item_index(g.MENU_ALERT + i), cur_alert == level)
	g.ship_menu.add_submenu_node_item("Crew alert: %s" % current_alert_label, alert_sub)

	var ot_on = bool(active.get("overthrust", false))
	var dp_on = bool(active.get("eng_priority_drive", false))
	var eng_g: String = str(g._grade(active, "ENG"))
	var streak_m: int = maxi(0, int(active.get("overthrust_streak", 0)))
	var drv_pct: int = roundi((EngineeringOpsType.overthrust_factor({"overthrust": true}, eng_g) - 1.0) * 100.0)
	var trn_pct: int = roundi((EngineeringOpsType.overthrust_turn_factor({"overthrust": true}, eng_g) - 1.0) * 100.0)
	var risk_pct: int = EngineeringOpsType.overthrust_burnout_chance(eng_g, streak_m)
	var hot_tag: String = " [HOT +%d%%]" % (streak_m * 10) if streak_m > 0 else ""
	eng_sub.add_check_item("Emergency Overthrust (+%d%% drive, +%d%% turn, %d%% risk%s)" % [drv_pct, trn_pct, risk_pct, hot_tag], g.MENU_ENG_OVERTHRUST)
	eng_sub.set_item_checked(eng_sub.get_item_index(g.MENU_ENG_OVERTHRUST), ot_on)
	eng_sub.add_check_item("Priority Impeller Repair (+2 drive DC, -1 other)", g.MENU_ENG_DRIVE_PRIO)
	eng_sub.set_item_checked(eng_sub.get_item_index(g.MENU_ENG_DRIVE_PRIO), dp_on)
	var eng_summary = "Overthrust" if ot_on else ("Drive DC" if dp_on else "Normal")
	g.ship_menu.add_submenu_node_item("Engineering: %s" % eng_summary, eng_sub)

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

	_popup_clamped(at)


# Build 115: Right-clicking any detected (or struck/boardable) enemy ship opens a direct Target Command Menu
# for the currently selected friendly ship(s)!
func _open_enemy_target_menu(enemy: Dictionary, screen_pos: Vector2, global_at: Vector2) -> void:
	if g.state != "plan" or g.replay_mode or enemy.is_empty():
		return
	var active: Dictionary = g._active_friendly()
	if active.is_empty() or not bool(active.get("alive", false)):
		return
	enemy_menu_target_id = str(enemy.get("id", ""))
	enemy_menu_screen_pos = screen_pos
	enemy_menu.clear()

	var grp: Array = g._posture_ships()
	var grp_tag := " (%d ships)" % grp.size() if grp.size() > 1 else ""
	var e_name := str(g._shown_name(enemy))
	var is_alive := bool(enemy.get("alive", false))
	var is_struck := bool(enemy.get("struck", false))
	var is_captured := bool(enemy.get("captured", false))
	var status_tag := " [STRUCK]" if (is_struck and not is_captured) else (" [CAPTURED]" if is_captured else "")
	enemy_menu.add_separator("TARGET: %s%s — Orders for %s%s" % [e_name, status_tag, str(active["name"]), grp_tag])

	if is_alive and not is_captured:
		enemy_menu.add_icon_item(g._icon("broadside"), "Attack / Engage Target (auto-maneuver & fire)", EMENU_ENGAGE)
		enemy_menu.add_icon_item(g._icon("broadside"), "Stand-Off Attack (long-range kite & fire)", EMENU_STANDOFF)
		var cur_mt := str(g._selected_missile_type())
		var mt_lbl := MissileTypesType.display_name(cur_mt)
		var total_cur_mt := 0
		var total_ew := 0
		for sh_i in grp:
			total_cur_mt += MissileTypesType.stock_of(sh_i as Dictionary, cur_mt)
			total_ew += MissileTypesType.stock_of(sh_i as Dictionary, "ew")
		enemy_menu.add_item("Fire %s Missile Salvo Now (%d aboard)" % [mt_lbl, total_cur_mt], EMENU_FIRE_NOW)
		enemy_menu.set_item_disabled(enemy_menu.get_item_index(EMENU_FIRE_NOW), total_cur_mt <= 0)
		enemy_menu.add_item("Launch EW / Jammer Salvo (%d aboard)" % total_ew, EMENU_FIRE_EW)
		enemy_menu.set_item_disabled(enemy_menu.get_item_index(EMENU_FIRE_EW), total_ew <= 0)
		enemy_menu.add_separator("Tactical Actions")
		enemy_menu.add_item("Aim at Drives (AIM: DRV — +1 MQL / -1 beam depth)", EMENU_AIM_DRIVE)
		enemy_menu.add_item("Aim at Weapons (AIM: WPN — +1 MQL / -1 beam depth)", EMENU_AIM_WEAPONS)
		enemy_menu.add_item("Aim at Bridge/Sensors/FC (AIM: SEN — +1 MQL / -1 beam depth)", EMENU_AIM_SENSORS)
		enemy_menu.add_item("Demand Surrender (light-speed ultimatum)", EMENU_DEMAND)
		enemy_menu.add_item("Active Ping / Illuminate Target", EMENU_PING)

	if not is_captured and (is_alive or is_struck):
		var total_craft := 0
		var can_board_any := false
		var any_silent_or_dark := false
		for sh_i in grp:
			var sh_d: Dictionary = sh_i
			var c_left := int(sh_d.get("craft_left", 0))
			total_craft += c_left
			var dark_or_silent: bool = not bool(g._stealth_weapons_on(sh_d)) or SilentRunningType.is_silent(sh_d)
			if dark_or_silent:
				any_silent_or_dark = true
			if c_left > 0 and not dark_or_silent:
				can_board_any = true
		var is_mutiny_tgt := str(enemy.get("mutiny_state", "")) in ["bridge_fight", "defected"]
		var b_lbl := "Board with Marines — Retake Mutinous Ship! (%d craft)" % total_craft if is_mutiny_tgt else ("Board with Marines — Capture Prize! (%d craft)" % total_craft if is_struck else "Board with Marines (%d craft)" % total_craft)
		if total_craft <= 0:
			b_lbl = "Board with Marines (no craft aboard)"
		elif not can_board_any and any_silent_or_dark:
			b_lbl = "Board with Marines (unavailable while silent/dark)"
		enemy_menu.add_item(b_lbl, EMENU_BOARD)
		enemy_menu.set_item_disabled(enemy_menu.get_item_index(EMENU_BOARD), not can_board_any)

	enemy_menu.add_separator("Helm")
	enemy_menu.add_item("Clear Standing Orders (Return to Manual)", EMENU_CLEAR)
	_popup_menu_clamped(enemy_menu, global_at)


func _on_enemy_menu(id: int) -> void:
	var enemy: Dictionary = g._ship(enemy_menu_target_id)
	if enemy.is_empty():
		return
	var grp: Array = g._posture_ships()
	var e_id := str(enemy["id"])
	if id == EMENU_ENGAGE:
		g.player_target_id = e_id
		for sh_i in grp:
			(sh_i as Dictionary)["order_target_id"] = e_id
		g._set_standing_order("engage")
	elif id == EMENU_STANDOFF:
		g.player_target_id = e_id
		for sh_i in grp:
			(sh_i as Dictionary)["order_target_id"] = e_id
		g._set_standing_order("standoff")
	elif id == EMENU_FIRE_NOW:
		g.player_target_id = e_id
		for sh_i in grp:
			(sh_i as Dictionary)["order_target_id"] = e_id
		g._on_launch(null, e_id)
	elif id == EMENU_FIRE_EW:
		g.player_target_id = e_id
		for sh_i in grp:
			(sh_i as Dictionary)["order_target_id"] = e_id
		var ew_idx: int = MissileTypesType.ORDER.find("ew")
		var prev_idx: int = int(g.missile_type_option.selected) if g.missile_type_option != null else 0
		if g.missile_type_option != null and ew_idx >= 0:
			g.missile_type_option.select(ew_idx)
		g._on_launch(null, e_id)
		if g.missile_type_option != null:
			g.missile_type_option.select(prev_idx)
	elif id == EMENU_BOARD:
		g.player_target_id = e_id
		g.boarding_ops._queue_board_target(enemy, grp)
	elif id == EMENU_AIM_DRIVE:
		g.player_target_id = e_id
		g._set_aim_mode("drive")
	elif id == EMENU_AIM_WEAPONS:
		g.player_target_id = e_id
		g._set_aim_mode("weapons")
	elif id == EMENU_AIM_SENSORS:
		g.player_target_id = e_id
		g._set_aim_mode("sensors")
	elif id == EMENU_DEMAND:
		g.player_target_id = e_id
		g.strike_ops._on_demand_pressed()
	elif id == EMENU_PING:
		g._on_ping_pressed()
	elif id == EMENU_CLEAR:
		for sh_i in grp:
			(sh_i as Dictionary).erase("order_target_id")
		g._set_standing_order("none")
	g._update_status()
	g.queue_redraw()


func _popup_menu_clamped(menu: PopupMenu, at: Vector2) -> void:
	var margin := 10
	var bounds := _menu_bounds()
	var origin := _canvas_to_menu_pos(at)
	menu.max_size = Vector2i(maxi(240, bounds.size.x - margin * 2), maxi(220, bounds.size.y - margin * 2))
	menu.reset_size()
	var est := menu.get_contents_minimum_size()
	var w := maxi(int(menu.size.x), int(est.x))
	var h := mini(maxi(int(menu.size.y), int(est.y)), bounds.size.y - margin * 2)
	var px := clampi(origin.x, bounds.position.x + margin, maxi(bounds.position.x + margin, bounds.end.x - w - margin))
	var py := clampi(origin.y, bounds.position.y + margin, maxi(bounds.position.y + margin, bounds.end.y - h - margin))
	menu.position = Vector2i(px, py)
	menu.popup()


# Build 91: convert canvas click coordinates into the popup's actual coordinate space (embedded
# viewport vs native OS screen pixels) and clamp both before and after popup() lays out its size.
func _popup_clamped(at: Vector2) -> void:
	var margin := 10
	var bounds := _menu_bounds()
	var origin := _canvas_to_menu_pos(at)
	g.ship_menu.max_size = Vector2i(maxi(220, bounds.size.x - margin * 2), maxi(220, bounds.size.y - margin * 2))
	g.ship_menu.reset_size()
	var est = g.ship_menu.get_contents_minimum_size()
	var w = maxi(int(g.ship_menu.size.x), int(est.x))
	var h = mini(maxi(int(g.ship_menu.size.y), int(est.y)), bounds.size.y - margin * 2)
	var px = clampi(origin.x, bounds.position.x + margin, maxi(bounds.position.x + margin, bounds.end.x - w - margin))
	var py = clampi(origin.y, bounds.position.y + margin, maxi(bounds.position.y + margin, bounds.end.y - h - margin))
	g.ship_menu.position = Vector2i(px, py)
	g.ship_menu.popup()
	_reclamp_menu.call_deferred()


func _reclamp_menu() -> void:
	if g.ship_menu == null or not g.ship_menu.visible:
		return
	var margin := 10
	var bounds := _menu_bounds()
	var sz: Vector2i = g.ship_menu.size
	var px = clampi(g.ship_menu.position.x, bounds.position.x + margin, maxi(bounds.position.x + margin, bounds.end.x - sz.x - margin))
	var py = clampi(g.ship_menu.position.y, bounds.position.y + margin, maxi(bounds.position.y + margin, bounds.end.y - sz.y - margin))
	g.ship_menu.position = Vector2i(px, py)


func _menu_bounds() -> Rect2i:
	var win = g.get_window()
	if g.ship_menu.is_embedded() or win == null:
		var vp_sz = Vector2i(g.get_viewport_rect().size)
		return Rect2i(Vector2i.ZERO, vp_sz)
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(win.current_screen)
	var win_rect := Rect2i(win.position, win.size)
	var inter := usable.intersection(win_rect)
	if inter.size.x > 200 and inter.size.y > 200:
		return inter
	return usable if usable.size.x > 0 and usable.size.y > 0 else win_rect


func _canvas_to_menu_pos(at: Vector2) -> Vector2i:
	var win = g.get_window()
	if g.ship_menu.is_embedded() or win == null:
		return Vector2i(roundi(at.x), roundi(at.y))
	var sx = g.get_viewport().get_screen_transform() * at
	return win.position + Vector2i(roundi(sx.x), roundi(sx.y))


func _on_ship_menu(id: int) -> void:
	if id == g.MENU_CANCEL_MOVE:
		g._cancel_move_orders()
	elif id == g.MENU_UNDO_WAYPOINT:
		g._undo_last_waypoint()
	elif id == g.MENU_BROADSIDE:
		g._on_broadside()
	elif id == g.MENU_SWAP_BROADSIDE:
		g._on_swap_broadside()
	elif id == g.MENU_ENG_DRIVE_PRIO:
		g._toggle_drive_priority()
	elif id == g.MENU_ENG_OVERTHRUST:
		g._toggle_overthrust()
	elif id == g.MENU_BOW_WALL:
		g._toggle_bow_wall()
	elif id == g.MENU_STERN_WALL:
		g._toggle_stern_wall()
	elif id == g.MENU_WEDGE_INTERPOSE:
		g._toggle_wedge_interpose()
	elif id >= g.MENU_AIM_MODE:
		var a_idx: int = id - g.MENU_AIM_MODE
		var a_modes: Array[String] = ["", "drive", "weapons", "sensors"]
		if a_idx >= 0 and a_idx < a_modes.size():
			g._set_aim_mode(a_modes[a_idx])
	elif id >= g.MENU_FLAGSHIP_SIGNAL:
		var sig_idx: int = id - g.MENU_FLAGSHIP_SIGNAL
		if sig_idx >= 0 and sig_idx < FlagshipSignalsType.SIGNAL_ORDER.size():
			g._issue_flagship_signal(str(FlagshipSignalsType.SIGNAL_ORDER[sig_idx]))
	elif id >= g.MENU_SCREEN_CONSORT:
		var c_idx: int = id - g.MENU_SCREEN_CONSORT
		if c_idx >= 0 and c_idx < _screen_consort_ids.size():
			g._assign_consort_screen(_screen_consort_ids[c_idx])
	elif id >= g.MENU_STANDING_ORDER:
		g._set_standing_order(["none", "engage", "screen", "standoff"][id - g.MENU_STANDING_ORDER])
	elif id >= g.MENU_AUTO_WEDGE:
		g._set_auto_wedge(["manual", "aggressive", "balanced", "cautious"][id - g.MENU_AUTO_WEDGE])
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
