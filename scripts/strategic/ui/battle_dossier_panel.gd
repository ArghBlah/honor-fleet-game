# Build 193: Zero-Scroll ONI Pre-Battle Intel Dossier UI Widget.
# Mounted inside the Pre-Battle Encounter Modal in StrategicMapUI.
# Built strictly without scrolling — caps ship/contact lists cleanly with overflow summaries.
class_name BattleDossierPanel
extends VBoxContainer

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const PortraitFrameType = preload("res://scripts/ui/portrait_frame.gd")
const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const FrontierOpsType = preload("res://scripts/strategic/frontier_ops.gd")
const OfficerPersonalityType = preload("res://scripts/combat/officer_personality.gd")
const SpotlightChronicleType = preload("res://scripts/strategic/spotlight_chronicle.gd")

const MAX_FRIENDLY_ROWS := 6


func _init() -> void:
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _admiral_rank_score(adm: Dictionary) -> int:
	if adm.is_empty():
		return -1
	var rank_w: int = int({"CDRE": 1, "RADM": 2, "VADM": 3, "ADM": 4, "FADM": 5}.get(str(adm.get("rank", "RADM")).to_upper(), 2))
	var grade_w: int = int({"POOR": 0, "AVG": 1, "VETERAN": 2, "ELITE": 3}.get(str(adm.get("grade", "VETERAN")).to_upper(), 2))
	return rank_w * 10 + grade_w


func _clear_children() -> void:
	CicWidgetsType.clear_children(self)


func _make_badge_lbl(txt: String, col: Color, tip: String = "") -> PanelContainer:
	var pill := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col.r, col.g, col.b, 0.16)
	sb.border_color = Color(col.r, col.g, col.b, 0.78)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	pill.add_theme_stylebox_override("panel", sb)
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if tip != "":
		pill.tooltip_text = tip
		pill.mouse_filter = Control.MOUSE_FILTER_STOP
	var lbl := Label.new()
	lbl.text = txt
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", Color(minf(1.0, col.r + 0.15), minf(1.0, col.g + 0.15), minf(1.0, col.b + 0.15)))
	CicThemeType.apply_bold(lbl)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(lbl)
	return pill


func populate(state, enc: Dictionary, dossier: Dictionary) -> void:
	_clear_children()
	if state == null or enc.is_empty():
		return

	var tier_col: Color = Color(dossier.get("tier_color", Color(0.38, 0.88, 1.0)))
	var tier_lbl: String = str(dossier.get("tier_label", "PARTIAL"))
	var intel_score: int = int(dossier.get("score", 40))
	var odds_txt: String = str(dossier.get("odds_text", "Force balance unknown"))
	var odds_col: Color = Color(dossier.get("odds_color", Color(0.45, 0.90, 1.0)))
	var src_tip: String = str(dossier.get("sources_tooltip", ""))

	# Row 1: Top Telemetry Bar
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	add_child(top_bar)

	var sys_lbl := Label.new()
	sys_lbl.text = "Sector: %s" % str(enc.get("system_name", "Deep Space"))
	sys_lbl.add_theme_font_size_override("font_size", 13)
	sys_lbl.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	CicThemeType.apply_bold(sys_lbl)
	sys_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_bar.add_child(sys_lbl)

	var odds_pill: PanelContainer = CicWidgetsType.make_stat_pill("skirmish", odds_txt, odds_col, "Estimated balance factoring ONI Intel uncertainty")
	top_bar.add_child(odds_pill)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(sp)

	var oni_pill: PanelContainer = CicWidgetsType.make_stat_pill("oni", "ONI INTEL: %s (%d/100)" % [tier_lbl, intel_score], tier_col, src_tip)
	top_bar.add_child(oni_pill)

	# Row 2: Situation / Ambush / Mission Strip (conditional)
	var enc_kind: String = str(enc.get("encounter_kind", "fleet"))
	var is_ambushed: bool = bool(enc.get("caught_off_guard", false)) or (bool(enc.get("convoy_ambush", false)) and str(enc.get("convoy_side", "")) == "friendly")
	var sit_parts: PackedStringArray = PackedStringArray()
	var sit_col: Color = Color(0.38, 0.88, 1.0)
	if enc_kind == "convoy_ambush":
		if str(enc.get("convoy_side", "hostile")) == "friendly":
			sit_parts.append("CONVOY DEFENSE: Protect friendly supply freighter [%s] until it escapes or raiders break." % str(enc.get("convoy_cargo", "")))
			sit_col = Color(1.0, 0.80, 0.32)
		else:
			sit_parts.append("RAIDING OPPORTUNITY: Destroy enemy convoy to seize 60%% of its cargo (%s)." % str(enc.get("convoy_cargo", "")))
			sit_col = Color(0.45, 1.0, 0.68)
	elif enc_kind == "pirate_base":
		sit_parts.append("BOUNTY: Destroying base yields +%d Cr, +%d Spares, +%d Missiles & opens %s to claim." % [
			FrontierOpsType.PIRATE_BASE_LOOT_CR, FrontierOpsType.PIRATE_BASE_LOOT_SPARES, FrontierOpsType.PIRATE_BASE_LOOT_MISSILES,
			str(enc.get("system_name", "System"))])
		sit_col = Color(1.0, 0.45, 0.88)
	if is_ambushed:
		var a_rsn: String = str(enc.get("caught_off_guard_reason", "Hostiles closed inside disengagement range."))
		sit_parts.append("CAUGHT OFF GUARD: %s Retreat requires a Fighting Withdrawal." % a_rsn)
		sit_col = Color(1.0, 0.50, 0.32)
	else:
		var s_tier: String = str(enc.get("surprise_tier", "prepared"))
		var s_rsn: String = str(enc.get("surprise_reason", ""))
		if s_tier == "unaware":
			sit_parts.append("SURPRISE — ENEMY UNAWARE (At Ease): %s" % s_rsn)
			sit_col = Color(0.45, 1.0, 0.68)
		elif s_tier == "alerted":
			sit_parts.append("PARTIAL SURPRISE — ENEMY ALERTED: %s" % s_rsn)
			sit_col = Color(1.0, 0.84, 0.38)
		elif bool(enc.get("micro_drop_flash", false)):
			sit_parts.append("HYPER-DROP FLASH: %s" % s_rsn)
			sit_col = Color(1.0, 0.58, 0.32)
	if not sit_parts.is_empty():
		var sit_card := PanelContainer.new()
		sit_card.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(sit_col.r, sit_col.g, sit_col.b, 0.85), 0.10, 3, 10.0, 5.0))
		add_child(sit_card)
		var sit_lbl := Label.new()
		sit_lbl.text = "  |  ".join(sit_parts)
		sit_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sit_lbl.add_theme_font_size_override("font_size", 11)
		sit_lbl.add_theme_color_override("font_color", sit_col)
		sit_card.add_child(sit_lbl)

	# Row 3: Two-Column Force & ONI Dossier Split
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 10)
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)

	# Left Column: Friendly Force
	var f_card := PanelContainer.new()
	f_card.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.28, 0.74, 0.96, 0.78), 0.12, 2, 10.0, 8.0))
	f_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	f_card.size_flags_stretch_ratio = 0.88
	split.add_child(f_card)

	var f_vb := VBoxContainer.new()
	f_vb.add_theme_constant_override("separation", 6)
	f_card.add_child(f_vb)

	var pf_ids: Array = state._encounter_fleet_ids(enc, "player_fleet_ids", "player_fleet_id")
	var p_names: PackedStringArray = PackedStringArray()
	var p_rows: PackedStringArray = PackedStringArray()
	var best_p_adm: Dictionary = {}
	for fid_raw in pf_ids:
		var pf: Dictionary = state.fleets.get(str(fid_raw), {})
		if pf.is_empty():
			continue
		p_names.append(str(pf.get("name", "Task Force")))
		var p_adm_v: Variant = pf.get("admiral", {})
		if typeof(p_adm_v) == TYPE_DICTIONARY and not (p_adm_v as Dictionary).is_empty():
			var padm: Dictionary = p_adm_v as Dictionary
			if _admiral_rank_score(padm) > _admiral_rank_score(best_p_adm):
				best_p_adm = padm
		for sh_raw in (pf.get("ships", []) as Array):
			var sh: Dictionary = sh_raw as Dictionary
			p_rows.append("%s (%s) — %d%% hull · %d%% msl" % [
				str(sh.get("name", "Warship")),
				state.class_label_for(str(sh.get("class_id", ""))),
				roundi(float(sh.get("hull_pct", 100.0))),
				roundi(float(sh.get("mag_pct", 100.0))),
			])
	if enc_kind == "convoy_ambush" and str(enc.get("convoy_side", "")) == "friendly":
		p_names.append(str(enc.get("convoy_name", "Supply Convoy")))
		p_rows.append("[CARGO] %s (%s)" % [str(enc.get("convoy_name", "Convoy")), str(enc.get("convoy_cargo", ""))])
	elif enc_kind == "flashpoint":
		p_names.append(str(enc.get("flashpoint_friendly_label", "Detached Squadron")))
		for fsh_raw in (enc.get("flashpoint_friendly_ships", []) as Array):
			var fsh: Dictionary = fsh_raw as Dictionary
			p_rows.append("%s (%s) — %d%% hull" % [
				str(fsh.get("name", "Warship")),
				state.class_label_for(str(fsh.get("class_id", ""))),
				roundi(float(fsh.get("hull_pct", 100.0))),
			])

	var f_hdr_strip := CicWidgetsType.make_header_strip(Color(0.35, 0.84, 1.0), 8.0, 4.0)
	f_vb.add_child(f_hdr_strip)
	var f_hdr_lbl := Label.new()
	var p_title: String = ", ".join(p_names) if not p_names.is_empty() else "Friendly Force"
	if p_names.size() >= 2:
		p_title = "COMBINED FORCE (%d Groups)" % p_names.size()
	f_hdr_lbl.text = "OUR TASK FORCE — %s (%d)" % [p_title, p_rows.size()]
	f_hdr_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	f_hdr_lbl.add_theme_font_size_override("font_size", 12)
	f_hdr_lbl.add_theme_color_override("font_color", Color(0.56, 0.90, 1.0))
	CicThemeType.apply_bold(f_hdr_lbl)
	f_hdr_strip.add_child(f_hdr_lbl)

	if not best_p_adm.is_empty():
		var p_adm_row := HBoxContainer.new()
		p_adm_row.add_theme_constant_override("separation", 8)
		f_vb.add_child(p_adm_row)
		var p_adm_sp: Dictionary = SpotlightChronicleType.get_spotlight_officer(state, str(best_p_adm.get("id", "")))
		var p_pf := PortraitFrameType.new()
		var p_scar: bool = bool(best_p_adm.get("scarred", false)) or bool(p_adm_sp.get("scarred", false))
		var p_spot: bool = bool(best_p_adm.get("is_spotlight", false)) or not p_adm_sp.is_empty()
		var p_wia: bool = str(best_p_adm.get("casualty", "")) == "wia"
		var p_fac: String = str(state.player_faction)
		var p_col: Color = StrategicStateType.faction_color(p_fac)
		p_pf.configure(
			str(best_p_adm.get("portrait_id", "%s/flag_01" % p_fac)),
			p_fac,
			str(best_p_adm.get("name", "Admiral")),
			p_col,
			Vector2(36.0, 45.0),
			p_scar,
			p_spot,
			p_wia,
			str(best_p_adm.get("id", best_p_adm.get("name", "ADM")))
		)
		p_pf.set_dossier({
			"title": "%s %s" % [str(best_p_adm.get("rank", "RADM")), str(best_p_adm.get("name", "Admiral"))],
			"subtitle": "Friendly Task Force Commander · %s" % str(best_p_adm.get("doctrine_label", "Wall of Battle")),
			"meta": "Grade: %s · Temperament: %s" % [str(best_p_adm.get("grade", "VETERAN")), OfficerPersonalityType.display_name(str(best_p_adm.get("personality", "steady")))],
			"battle_record": (best_p_adm.get("battle_record", []) as Array).duplicate(true) if typeof(best_p_adm.get("battle_record", [])) == TYPE_ARRAY else [],
			"show_battle_record": int(best_p_adm.get("battles", 0)) > 0,
			"battles_total": int(best_p_adm.get("battles", 0)),
		})
		p_adm_row.add_child(p_pf)
		var p_adm_vb := VBoxContainer.new()
		p_adm_vb.add_theme_constant_override("separation", 1)
		p_adm_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p_adm_row.add_child(p_adm_vb)
		var p_aname := Label.new()
		p_aname.text = "%s %s" % [str(best_p_adm.get("rank", "RADM")), str(best_p_adm.get("name", "Admiral"))]
		p_aname.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		p_aname.add_theme_font_size_override("font_size", 12)
		p_aname.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0))
		CicThemeType.apply_bold(p_aname)
		p_adm_vb.add_child(p_aname)
		var p_adoc := Label.new()
		p_adoc.text = "%s · %s" % [str(best_p_adm.get("grade", "VETERAN")), str(best_p_adm.get("doctrine_label", "Fleet Command"))]
		p_adoc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		p_adoc.add_theme_font_size_override("font_size", 10)
		p_adoc.add_theme_color_override("font_color", Color(0.66, 0.86, 0.98))
		p_adm_vb.add_child(p_adoc)

	var f_list := VBoxContainer.new()
	f_list.add_theme_constant_override("separation", 3)
	f_vb.add_child(f_list)
	var f_cap: int = mini(p_rows.size(), MAX_FRIENDLY_ROWS)
	for i in range(f_cap):
		var rl := Label.new()
		rl.text = "• %s" % str(p_rows[i])
		rl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		rl.add_theme_font_size_override("font_size", 11)
		rl.add_theme_color_override("font_color", Color(0.84, 0.92, 0.98))
		f_list.add_child(rl)
	if p_rows.size() > MAX_FRIENDLY_ROWS:
		var more_f := Label.new()
		more_f.text = "+ %d additional friendly vessel(s)" % (p_rows.size() - MAX_FRIENDLY_ROWS)
		more_f.add_theme_font_size_override("font_size", 10)
		more_f.add_theme_color_override("font_color", Color(0.56, 0.78, 0.92))
		f_list.add_child(more_f)

	# Right Column: ONI Enemy Intel Dossier
	var e_card := PanelContainer.new()
	e_card.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(tier_col.r, tier_col.g, tier_col.b, 0.76), 0.16, 2, 10.0, 8.0))
	e_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	e_card.size_flags_stretch_ratio = 1.22
	split.add_child(e_card)

	var e_vb := VBoxContainer.new()
	e_vb.add_theme_constant_override("separation", 6)
	e_card.add_child(e_vb)

	var e_hdr_strip := CicWidgetsType.make_header_strip(tier_col, 8.0, 4.0)
	e_vb.add_child(e_hdr_strip)
	var e_hdr_lbl := Label.new()
	e_hdr_lbl.text = str(dossier.get("enemy_header", "Hostile Contact"))
	e_hdr_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	e_hdr_lbl.add_theme_font_size_override("font_size", 12)
	e_hdr_lbl.add_theme_color_override("font_color", Color(1.0, 0.68, 0.62))
	CicThemeType.apply_bold(e_hdr_lbl)
	e_hdr_strip.add_child(e_hdr_lbl)

	# Threat Chips Row
	var chips: Array = dossier.get("threat_chips", []) as Array
	if not chips.is_empty():
		var chip_row := HBoxContainer.new()
		chip_row.add_theme_constant_override("separation", 5)
		e_vb.add_child(chip_row)
		for ch_raw in chips:
			var chd: Dictionary = ch_raw as Dictionary
			chip_row.add_child(_make_badge_lbl(str(chd.get("label", "THREAT")), Color(chd.get("color", tier_col)), str(chd.get("tip", ""))))

	# Enemy Commander Dossier Sub-Card
	var cmd: Dictionary = dossier.get("commander", {}) as Dictionary
	var cmd_hb := HBoxContainer.new()
	cmd_hb.add_theme_constant_override("separation", 10)
	e_vb.add_child(cmd_hb)

	var e_pf := PortraitFrameType.new()
	var cmd_name: String = str(cmd.get("name", "UNKNOWN COMMANDER"))
	var cmd_pid: String = str(cmd.get("portrait_id", ""))
	var cmd_fac: String = str(cmd.get("faction_id", enc.get("hostile_faction", "pirates")))
	var cmd_known: bool = bool(cmd.get("known", false))
	e_pf.configure(
		cmd_pid,
		cmd_fac,
		cmd_name if cmd_known else "??",
		Color(cmd.get("border_color", tier_col)),
		Vector2(56.0, 70.0),
		bool(cmd.get("scarred", false)),
		bool(cmd.get("is_spotlight", false)),
		false,
		cmd_name
	)
	e_pf.set_ribbon(str(cmd.get("ribbon", tier_lbl)), tier_col)
	var cmd_hover: Variant = cmd.get("hover_dossier", {})
	if cmd_known and typeof(cmd_hover) == TYPE_DICTIONARY and not (cmd_hover as Dictionary).is_empty():
		e_pf.set_dossier(cmd_hover as Dictionary)
	cmd_hb.add_child(e_pf)

	var cmd_vb := VBoxContainer.new()
	cmd_vb.add_theme_constant_override("separation", 2)
	cmd_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cmd_hb.add_child(cmd_vb)

	var c_name_lbl := Label.new()
	c_name_lbl.text = cmd_name
	c_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	c_name_lbl.add_theme_font_size_override("font_size", 13)
	c_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56) if bool(cmd.get("verified", false)) else tier_col)
	CicThemeType.apply_bold(c_name_lbl)
	cmd_vb.add_child(c_name_lbl)

	var c_rank_lbl := Label.new()
	c_rank_lbl.text = str(cmd.get("rank_title", "[NO ONI FILE]"))
	c_rank_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	c_rank_lbl.add_theme_font_size_override("font_size", 11)
	c_rank_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.94))
	cmd_vb.add_child(c_rank_lbl)

	var c_trait_lbl := Label.new()
	c_trait_lbl.text = str(cmd.get("trait_line", ""))
	c_trait_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	c_trait_lbl.add_theme_font_size_override("font_size", 11)
	c_trait_lbl.add_theme_color_override("font_color", Color(0.58, 0.90, 1.0) if cmd_known else Color(0.74, 0.72, 0.66))
	cmd_vb.add_child(c_trait_lbl)

	var c_note_lbl := Label.new()
	c_note_lbl.text = str(cmd.get("note", ""))
	c_note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c_note_lbl.add_theme_font_size_override("font_size", 10)
	c_note_lbl.add_theme_color_override("font_color", Color(0.78, 0.82, 0.88))
	cmd_vb.add_child(c_note_lbl)

	var sep := HSeparator.new()
	sep.add_theme_stylebox_override("separator", CicThemeType.make_separator_style())
	e_vb.add_child(sep)

	# Enemy Order of Battle & Reported CO Table
	var col_hdr := HBoxContainer.new()
	col_hdr.add_theme_constant_override("separation", 6)
	e_vb.add_child(col_hdr)
	for ch_spec in [
		{"txt": "CONTACT / CLASS", "ratio": 1.35},
		{"txt": "REPORTED CO", "ratio": 1.05},
		{"txt": "STATUS", "ratio": 0.72},
	]:
		var sd: Dictionary = ch_spec
		var cl := Label.new()
		cl.text = str(sd["txt"])
		cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cl.size_flags_stretch_ratio = float(sd["ratio"])
		cl.add_theme_font_size_override("font_size", 10)
		cl.add_theme_color_override("font_color", Color(0.58, 0.70, 0.82))
		CicThemeType.apply_bold(cl)
		col_hdr.add_child(cl)

	var e_rows: Array = dossier.get("enemy_rows", []) as Array
	for r_raw in e_rows:
		var rd: Dictionary = r_raw as Dictionary
		var row_hb := HBoxContainer.new()
		row_hb.add_theme_constant_override("separation", 6)
		e_vb.add_child(row_hb)

		var l1 := Label.new()
		l1.text = "• %s" % str(rd.get("ship_text", "Unknown"))
		l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l1.size_flags_stretch_ratio = 1.35
		l1.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l1.add_theme_font_size_override("font_size", 11)
		l1.add_theme_color_override("font_color", Color(rd.get("tint", Color(0.92, 0.84, 0.84))))
		row_hb.add_child(l1)

		var l2 := Label.new()
		l2.text = str(rd.get("co_text", "[REDACTED]"))
		l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l2.size_flags_stretch_ratio = 1.05
		l2.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l2.add_theme_font_size_override("font_size", 11)
		l2.add_theme_color_override("font_color", Color(0.84, 0.90, 0.96))
		row_hb.add_child(l2)

		var l3 := Label.new()
		l3.text = str(rd.get("status_text", ""))
		l3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l3.size_flags_stretch_ratio = 0.72
		l3.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l3.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l3.add_theme_font_size_override("font_size", 10)
		l3.add_theme_color_override("font_color", Color(0.70, 0.78, 0.86))
		row_hb.add_child(l3)

	var e_over: int = int(dossier.get("enemy_overflow", 0))
	if e_over > 0:
		var more_e := Label.new()
		more_e.text = "+ %d additional hostile contact(s)" % e_over
		more_e.add_theme_font_size_override("font_size", 10)
		more_e.add_theme_color_override("font_color", Color(1.0, 0.72, 0.66))
		e_vb.add_child(more_e)

	# Row 3.5: Build 371 (AAA Polish #10) — Pre-Battle Auto-Resolve Forecast Strip
	if state.has_method("preview_auto_resolve"):
		var ar_prev: Dictionary = state.call("preview_auto_resolve", enc) as Dictionary
		if not ar_prev.is_empty():
			var ar_pct: int = int(ar_prev.get("win_prob_pct", 50))
			var ar_verdict: String = str(ar_prev.get("verdict", "CONTESTED"))
			var ar_tone: String = str(ar_prev.get("verdict_tone", "accent_secondary"))
			var ar_col: Color = CicThemeType.token(ar_tone)
			var ar_card := PanelContainer.new()
			ar_card.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(ar_col.r, ar_col.g, ar_col.b, 0.78), 0.10, 3, 10.0, 5.0))
			var ar_mods: String = str(ar_prev.get("modifiers_note", ""))
			ar_card.tooltip_text = "Auto-Resolve Simulation Forecast\n• Fleet Power: %.0f Friendly vs %.0f Hostile (%.2f:1)\n• Expected Hull Damage: ~%d%% Friendly vs ~%d%% Hostile\n• Expected Ship Losses: %s Friendly vs %s Hostile%s\nCommanding the battle tactically lets you outperform auto-resolve." % [
				float(ar_prev.get("friendly_power", 0.0)),
				float(ar_prev.get("hostile_power", 0.0)),
				float(ar_prev.get("power_ratio", 1.0)),
				int(ar_prev.get("friendly_dmg_pct", 25)),
				int(ar_prev.get("hostile_dmg_pct", 50)),
				str(ar_prev.get("friendly_loss_text", "0")),
				str(ar_prev.get("hostile_loss_text", "0")),
				("\n• Modifiers: " + ar_mods) if ar_mods != "" else "",
			]
			add_child(ar_card)

			var ar_hb := HBoxContainer.new()
			ar_hb.add_theme_constant_override("separation", 10)
			ar_card.add_child(ar_hb)

			var ar_tag := Label.new()
			ar_tag.text = "AUTO-RESOLVE"
			ar_tag.add_theme_font_size_override("font_size", 10)
			ar_tag.add_theme_color_override("font_color", CicThemeType.token("text_muted"))
			CicThemeType.apply_mono(ar_tag, true)
			ar_hb.add_child(ar_tag)

			var ar_v_lbl := Label.new()
			ar_v_lbl.text = "%d%% · %s" % [ar_pct, ar_verdict]
			ar_v_lbl.add_theme_font_size_override("font_size", 11)
			ar_v_lbl.add_theme_color_override("font_color", ar_col)
			CicThemeType.apply_bold(ar_v_lbl)
			ar_hb.add_child(ar_v_lbl)

			var ar_pip := CicWidgetsType.SegmentedPipBar.new(float(ar_pct), 10, ar_col, "", false, 7.0)
			ar_hb.add_child(ar_pip)

			var ar_sp := Control.new()
			ar_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ar_hb.add_child(ar_sp)

			var ar_loss := Label.new()
			ar_loss.text = "EST. LOSSES: %s Friendly  |  %s Hostile  (PWR %.2f:1)" % [
				str(ar_prev.get("friendly_loss_text", "0")),
				str(ar_prev.get("hostile_loss_text", "0")),
				float(ar_prev.get("power_ratio", 1.0)),
			]
			ar_loss.add_theme_font_size_override("font_size", 10)
			ar_loss.add_theme_color_override("font_color", CicThemeType.token("text_main"))
			CicThemeType.apply_mono(ar_loss, false)
			ar_hb.add_child(ar_loss)

	# Row 4: ONI Analyst Footer Note
	var foot_lbl := Label.new()
	foot_lbl.text = str(dossier.get("analyst_note", ""))
	foot_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot_lbl.add_theme_font_size_override("font_size", 11)
	foot_lbl.add_theme_color_override("font_color", Color(0.78, 0.72, 0.98))
	add_child(foot_lbl)
