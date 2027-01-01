extends RefCounted
# Campaign persistence (officers, XP, drydock) and Wardroom UI (extracted from playtest.gd, Build 146).

const CicPagedListType = preload("res://scripts/ui/cic_paged_list.gd")

var g: Control
var _wardroom_paged: CicPagedListType
var _wardroom_hdr_row: HBoxContainer
var _wardroom_page_idx: int = 0

func _init(host: Control) -> void:
	g = host

# ---------- campaign: named officers, XP, drydock (saved between battles) ----------

# Campaign records are kept per ship (its id, e.g. "falcon", or "falcon_2" for a second Falcon), so
# each friendly ship has its own wardroom, traits and drydock list. Enemy ships have no record.
func _campaign_key(s: Dictionary) -> String:
	if not s.is_empty() and not g._is_hostile(s):
		return str(s["id"])
	return ""


# Saved officer grades for a friendly ship, used instead of rolling.
func _campaign_preset(s: Dictionary) -> Dictionary:
	var key := _campaign_key(s)
	if key == "" or g.campaign == null or not g.campaign.has_ship(key):
		return {}
	var preset := {}
	var officers: Dictionary = g.campaign.ship(key).get("officers", {})
	for role in officers.keys():
		preset[role] = str(officers[role].get("grade", "AVG"))
	return preset


# After grades are set: create officers for empty posts, put back systems still waiting for a
# drydock, and log the roster.
func _campaign_load_ships() -> void:
	for s in g.friendlies:
		var key := _campaign_key(s)
		var record: Dictionary = g.campaign.ship(key)
		var officers: Dictionary = record.get("officers", {})
		var new_posts := PackedStringArray()
		for role in g.GRADE_ROLES:
			if not officers.has(role):
				officers[role] = g.CampaignStateType.new_officer(g._grade(s, role))
				new_posts.append(role)
		record["officers"] = officers
		s["battle_xp"] = {}
		s["fumbles"] = {}
		s["traits"] = Array(record.get("traits", [])).duplicate()
		s["hits_taken"] = 0
		s["surprised"] = false
		if g.CampaignStateType.FREE_REPAIRS and not Dictionary(record.get("drydock", {})).is_empty():
			# A save from before Build 83 still lists broken systems: the dockyard fixes them now.
			g._log("[color=#80ff99]%s: the dockyard repairs %s from the last battle. The ship starts whole.[/color]" % [s["name"], _drydock_summary(record["drydock"])])
			record["drydock"] = {}
			if Array(record.get("traits", [])).has("jinxed"):
				var kept_traits: Array = Array(record["traits"]).duplicate()
				kept_traits.erase("jinxed")
				record["traits"] = kept_traits
				s["traits"] = kept_traits.duplicate()
		_apply_drydock_list(s, record.get("drydock", {}))
		for role in g.GRADE_ROLES:
			var off_r: Dictionary = officers.get(role, {})
			if off_r.is_empty():
				continue
			off_r["casualty"] = ""
			if role != "CREW" and not off_r.has("traits_rolled"):
				if Array(off_r.get("traits", [])).is_empty():
					off_r["traits"] = g.OfficerTraitsType.roll_starting_traits(role, str(off_r.get("grade", "AVG")), g.damage_rng)
				off_r["traits_rolled"] = true
		s["officers"] = officers
		s["max_accel"] = float(s["max_accel"]) * g.OfficerTraitsType.accel_mult(s)
		if not new_posts.is_empty() and new_posts.size() < g.GRADE_ROLES.size():
			g._log("%s: new officers report aboard for %s." % [s["name"], ", ".join(new_posts)])
	# Build 97 enemy parity: roll enemy station officers (with officer traits) and occasional crew/ship traits.
	for e in g.hostiles:
		var e_offs := {}
		for role in g.GRADE_ROLES:
			var e_grade = g._grade(e, role)
			var eo = g.CampaignStateType.new_officer(e_grade)
			eo["casualty"] = ""
			if role != "CREW":
				eo["traits"] = g.OfficerTraitsType.roll_starting_traits(role, e_grade, g.damage_rng)
			e_offs[role] = eo
		e["officers"] = e_offs
		var e_traits: Array = []
		if g.damage_rng.randi_range(1, 100) <= 22:
			var pool_et := ["deadeye", "hawkeye", "tight_ship", "iron_crew", "handy_engineers", "nimble_hull"]
			e_traits.append(str(pool_et[g.damage_rng.randi_range(0, pool_et.size() - 1)]))
		e["traits"] = e_traits
		e["max_accel"] = float(e["max_accel"]) * g.OfficerTraitsType.accel_mult(e)
	g.campaign.save()


func _officer(s: Dictionary, role: String) -> Dictionary:
	if s.has("officers") and (s["officers"] as Dictionary).has(role):
		return (s["officers"] as Dictionary)[role]
	var key := _campaign_key(s)
	if key == "" or g.campaign == null:
		return {}
	return g.campaign.ship(key).get("officers", {}).get(role, {})


func _roster_text(s: Dictionary) -> String:
	# One officer per line, indented, with the grade coloured: red Poor, green Veteran or Elite.
	var lines := PackedStringArray()
	for role in g.GRADE_ROLES:
		var o := _officer(s, role)
		if o.is_empty():
			continue
		var grade := str(o["grade"])
		var color := "#ff8070" if grade == "POOR" else ("#80ff99" if grade in ["VETERAN", "ELITE"] else "#d8dde6")
		var who := "ship's company" if role == "CREW" else str(o["name"])
		var post = str(g.ROLE_TITLES.get(role, role))
		post = post.substr(0, 1).to_upper() + post.substr(1)
		lines.append("    %s  [b]%s[/b]  [color=%s]%s[/color]  [color=gray]%d XP[/color]" % [
			post, who, color, g.GRADE_NAMES.get(grade, "Average"), int(o.get("xp", 0))])
	return "\n".join(lines)


# XP earned this battle by one officer. Only friendly ships keep XP.
func _xp(s: Dictionary, role: String, amount: int) -> void:
	if amount == 0 or _campaign_key(s) == "":
		return
	var earned: Dictionary = s.get("battle_xp", {})
	earned[role] = int(earned.get(role, 0)) + amount
	s["battle_xp"] = earned


# Systems destroyed in an earlier battle stay broken until the ship visits a drydock.
func _apply_drydock_list(s: Dictionary, list: Dictionary) -> void:
	if list.is_empty():
		return
	var dstate = g.DamageResolverType.ensure_state(s)
	for tube_id in list.get("tubes", []):
		for launcher in s.get("launcher_boxes", []):
			if str(launcher["id"]) == str(tube_id) and not bool(launcher.get("destroyed", false)):
				launcher["destroyed"] = true
				s["launchers_lost"] = int(s.get("launchers_lost", 0)) + 1
	var beams: Dictionary = list.get("beams", {})
	for mount in beams.keys():
		for kind in (beams[mount] as Dictionary).keys():
			for i in range(int(beams[mount][kind])):
				g.DamageResolverType.destroy_beam(s, str(mount), str(kind))
	var codes: Dictionary = list.get("codes", {})
	for code in codes.keys():
		dstate.hits_by_code[str(code)] = int(dstate.hit_count(str(code))) + int(codes[code])
	var walls: Dictionary = list.get("sidewalls", {})
	if not walls.is_empty():
		if not s.has("sidewall_lost"):
			s["sidewall_lost"] = {}
		for side in walls.keys():
			s["sidewall_lost"][side] = int(s["sidewall_lost"].get(side, 0)) + int(walls[side])
	g._log("[color=orange]%s still has systems awaiting a drydock: %s.[/color]" % [s["name"], _drydock_summary(list)])


func _drydock_summary(list: Dictionary) -> String:
	var parts := PackedStringArray()
	if not (list.get("tubes", []) as Array).is_empty():
		parts.append("%d launch tubes" % (list["tubes"] as Array).size())
	for mount in list.get("beams", {}).keys():
		for kind in (list["beams"][mount] as Dictionary).keys():
			parts.append("%d %s (%s)" % [int(list["beams"][mount][kind]), str(kind), str(mount).replace("_", " ")])
	for code in list.get("codes", {}).keys():
		parts.append("%s x%d" % [str(code), int(list["codes"][code])])
	for side in list.get("sidewalls", {}).keys():
		parts.append("%s sidewall x%d" % [str(side), int(list["sidewalls"][side])])
	return ", ".join(parts) if not parts.is_empty() else "nothing"


# Destroyed systems at the end of a battle (whole track gone). Everything else is repaired
# permanently between battles (C7.16).
func _destroyed_list(s: Dictionary) -> Dictionary:
	var list := {"tubes": [], "beams": {}, "codes": {}, "sidewalls": {}}
	for item in _repair_candidates_all(s):
		if not bool(item["destroyed"]):
			continue
		var parts := str(item["key"]).split(":")
		match parts[0]:
			"tube":
				(list["tubes"] as Array).append(parts[1])
			"beam":
				if not list["beams"].has(parts[1]):
					list["beams"][parts[1]] = {}
				list["beams"][parts[1]][parts[2]] = int(list["beams"][parts[1]].get(parts[2], 0)) + 1
			"sdwl":
				list["sidewalls"][parts[1]] = int(list["sidewalls"].get(parts[1], 0)) + 1
			"code":
				list["codes"][parts[1]] = int(list["codes"].get(parts[1], 0)) + 1
	return list


# Every damaged box, including ones whose repair already failed this battle.
func _repair_candidates_all(s: Dictionary) -> Array:
	var saved: Dictionary = s.get("dc_failed", {})
	s["dc_failed"] = {}
	var all = g.damage_control_ops._repair_candidates(s)
	s["dc_failed"] = saved
	return all


func _campaign_after_battle() -> void:
	if g.campaign == null:
		return
	g.sensor_assets_ops._save_map_satellites()
	var won = not g._any_alive(g.hostiles)
	g.campaign.data["battles"] = int(g.campaign.data.get("battles", 0)) + 1
	var req := 0
	if won:
		req += g.CampaignStateType.REQ_VICTORY
		for prize in g.hostiles:
			if bool(prize.get("struck", false)):
				req += g.CampaignStateType.REQ_CAPTURE
	g.campaign.data["requisition"] = int(g.campaign.data.get("requisition", 0)) + req
	for s in g.friendlies:
		var key := _campaign_key(s)
		var record: Dictionary = g.campaign.ship(key)
		if not bool(s["alive"]) and not bool(s.get("withdrawn", false)):
			# Build 99 (Option A): roll escape-pod rescues for officers & CO (including Rare Commanders).
			if bool(s.get("struck", false)):
				g._log("[color=orange]%s's officers are captured. A replacement %s and wardroom will report next battle.[/color]" % [s["name"], s["name"]])
				g.campaign.data["ships"][key] = {"officers": {}, "xp": 0, "battles": 0, "drydock": {}, "traits": []}
			else:
				var rescued = g.EscapePodsType.resolve_rescue(record.get("officers", {}), s.get("captain", record.get("captain", {})), won, bool(s.get("exploded", false)), g.damage_rng)
				var new_rec = {"officers": rescued["officers"], "xp": 0, "battles": 0, "drydock": {}, "traits": []}
				if not (rescued["captain"] as Dictionary).is_empty():
					new_rec["captain"] = rescued["captain"]
				g.campaign.data["ships"][key] = new_rec
				var r_names: PackedStringArray = rescued["rescued_names"]
				if not r_names.is_empty():
					if won:
						g.campaign.data["requisition"] = int(g.campaign.data.get("requisition", 0)) + g.EscapePodsType.REQ_PER_RESCUED_CREW
					g._log("[color=#80ff99]ESCAPE POD RESCUE (%s, %d%% chance): recovered %s! They transfer to the replacement %s.[/color]" % [
						s["name"], int(rescued["chance"]), ", ".join(r_names), s["name"]])
				else:
					g._log("[color=orange]%s's escape pods could not be recovered (%d%% chance). A fresh wardroom will report next battle.[/color]" % [s["name"], int(rescued["chance"])])
			continue
		var lines := PackedStringArray()
		var ship_xp := 0
		var fumbles: Dictionary = s.get("fumbles", {})
		# Build 97: if a ship's CO was KIA on a bridge hit, save the acting replacement CO.
		var battle_cap: Dictionary = s.get("captain", {})
		if not battle_cap.is_empty():
			var clean_cap := battle_cap.duplicate()
			clean_cap["casualty"] = ""
			record["captain"] = clean_cap
		for role in g.GRADE_ROLES:
			var o: Dictionary = record["officers"].get(role, {})
			if o.is_empty():
				continue
			if str(o.get("casualty", "")) == "kia" and role != "CREW":
				var repl = g.CampaignStateType.new_officer(g._roll_one_grade())
				repl["traits"] = g.OfficerTraitsType.roll_starting_traits(role, str(repl["grade"]), g.damage_rng)
				repl["traits_rolled"] = true
				record["officers"][role] = repl
				lines.append("%s KIA -> %s (%s) reports aboard" % [role, str(repl["name"]), g.GRADE_NAMES.get(str(repl["grade"]), "")])
				continue
			o["casualty"] = ""
			var gain = g.CampaignStateType.XP_BATTLE + (g.CampaignStateType.XP_VICTORY if won else 0)
			gain += int(s.get("battle_xp", {}).get(role, 0))
			var slips := int(fumbles.get(role, 0))
			gain += slips * g.CampaignStateType.XP_FUMBLE
			if slips > 1:
				gain += (slips - 1) * g.CampaignStateType.XP_REPEAT_FUMBLE
			o["battles"] = int(o.get("battles", 0)) + 1
			var change = g.CampaignStateType.add_xp(o, gain)
			ship_xp += maxi(0, gain)
			var note := ""
			if change == "promoted":
				note = " [color=green]promoted to %s[/color]" % g.GRADE_NAMES.get(str(o["grade"]), "")
			elif change == "demoted":
				note = " [color=orange]demoted to %s[/color]" % g.GRADE_NAMES.get(str(o["grade"]), "")
			lines.append("%s %s %+d XP%s" % [role, str(o["name"]) if role != "CREW" else "crew", gain, note])
		record["xp"] = int(record.get("xp", 0)) + ship_xp
		record["battles"] = int(record.get("battles", 0)) + 1
		record["transfers_used"] = 0
		var destroyed := _destroyed_list(s)
		# Build 83: repairs are free between battles for now (CampaignState.FREE_REPAIRS).
		record["drydock"] = {} if g.CampaignStateType.FREE_REPAIRS else destroyed
		for trait_line in g._update_ship_traits(s, record):
			g._log(trait_line)
		g._log("%s after action: %s. Ship XP %d." % [s["name"], "; ".join(lines), int(record["xp"])])
		var dd := _drydock_summary(destroyed)
		if dd != "nothing":
			if g.CampaignStateType.FREE_REPAIRS:
				g._log("[color=#80ff99]%s lost %s this battle. Repairs are free between battles: the ship will start the next one whole.[/color]" % [s["name"], dd])
			else:
				g._log("[color=orange]%s needs a drydock for: %s. Everything else has been repaired.[/color]" % [s["name"], dd])
	# Build 76: ships your Marines took join your prizes, and their tactical plots are filed as
	# intelligence for the strategic layer (not built yet). Both are kept in the campaign file.
	var prize_list: Array = g.campaign.data.get("prizes", [])
	for e in g.hostiles:
		if bool(e.get("captured", false)) and str(e.get("captured_by", "")) == "friendly":
			prize_list.append({"name": str(e["name"]), "type": str(e["data"].get("type", "")), "navy": str(e["data"].get("navy", "")),
				"battle": int(g.campaign.data["battles"]), "prize_crew": roundi(float(e.get("prize_crew", 0.0)))})
			g._log("[color=#80ff99]%s is taken into your service as a prize (battle %d), with a prize crew of %d Marines.[/color]" % [e["name"], int(g.campaign.data["battles"]), roundi(float(e.get("prize_crew", 0.0)))])
	g.campaign.data["prizes"] = prize_list
	if not g.battle_intel.is_empty():
		var intel: Array = g.campaign.data.get("intel", [])
		for entry in g.battle_intel:
			entry["battle"] = int(g.campaign.data["battles"])
			intel.append(entry)
		g.campaign.data["intel"] = intel
		g._log("[color=cyan]Intelligence from %d captured tactical plot%s is filed for the strategic layer.[/color]" % [g.battle_intel.size(), "" if g.battle_intel.size() == 1 else "s"])
	if req > 0:
		g._log("Requisition points earned: %d (total %d)." % [req, int(g.campaign.data["requisition"])])
	if g.campaign.save():
		g._log("[color=gray]Campaign saved (battle %d).[/color]" % int(g.campaign.data["battles"]))
	else:
		g._log("[color=red]Could not save the campaign file.[/color]")


func _on_drydock_pressed() -> void:
	if g.state != "plan" or g.turn > 1 or g.campaign == null:
		g._log("Drydock is only available before the first cycle of a battle.")
		return
	var fixed := PackedStringArray()
	for s in g.friendlies:
		var record: Dictionary = g.campaign.ship(_campaign_key(s))
		if _drydock_summary(record.get("drydock", {})) != "nothing":
			fixed.append(str(s["name"]))
			record["drydock"] = {}
	if fixed.is_empty():
		g._log("Nothing is waiting for a drydock.")
		return
	g.campaign.save()
	g._new_game()
	g._log("[color=green]Drydock repairs complete for %s. The battle has restarted with the repaired ships.[/color]" % ", ".join(fixed))


func _on_reset_campaign_pressed() -> void:
	var now := Time.get_ticks_msec()
	if now < g.reset_campaign_armed_until:
		g.reset_campaign_armed_until = 0
		g.reset_campaign_btn.text = "Reset campaign..."
		g.campaign.reset()
		# Build 82: make sure every saved ship record (drydock list, traits) and every map's
		# satellites are gone too, whatever the campaign file held.
		g.campaign.data["ships"] = {}
		g.campaign.data["maps"] = {}
		g.campaign.data["prizes"] = []
		g.campaign.save()
		g._new_game()
		g._log("[color=yellow]Campaign reset: new officers, no XP, no requisition points, no drydock list, no satellites left on maps.[/color]")
		return
	g.reset_campaign_armed_until = now + 3000
	g.reset_campaign_btn.text = "Confirm reset"
	g._log("Press again within 3 seconds to erase the campaign (officers, XP, drydock list, requisition points).")



# ---------- wardroom: officer roster, BuPers transfers, requisitions (house rules) ----------

# HOUSE: requisition prices for a replacement of a guaranteed grade, and free BuPers transfers
# per ship between battles (the replacement's grade is rolled the D1.12 way).
const REQ_COST := {"AVG": 5, "VETERAN": 15, "ELITE": 30}
const FREE_TRANSFERS_PER_BATTLE := 1


func _ship_for_key(key: String) -> Dictionary:
	return g._ship(key)


# Roster changes are allowed before the first cycle (the battle restarts with the new wardroom)
# or after the battle ends (they apply next battle).
func _wardroom_can_edit() -> bool:
	return g.state == "over" or (g.state == "plan" and g.turn <= 1)


func _on_wardroom_pressed() -> void:
	if g.campaign == null:
		return
	if g.wardroom_popup == null:
		g.wardroom_popup = PopupPanel.new()
		g.wardroom_popup.popup_hide.connect(_on_wardroom_closed)
		# A solid, opaque backing so the long roster text reads cleanly over the battle map.
		var backing := StyleBoxFlat.new()
		backing.bg_color = Color(0.07, 0.09, 0.12, 1.0)
		backing.border_color = Color(0.32, 0.42, 0.55)
		backing.set_border_width_all(1)
		backing.set_corner_radius_all(6)
		backing.set_content_margin_all(14.0)
		g.wardroom_popup.add_theme_stylebox_override("panel", backing)
		# Build 410: Zero-scrollbar CicPagedList layout (1 ship roster or Named Commanders roster per page).
		g.wardroom_box = VBoxContainer.new()
		g.wardroom_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.wardroom_box.custom_minimum_size = Vector2(820, 480)
		g.wardroom_box.add_theme_constant_override("separation", 8)
		g.wardroom_popup.add_child(g.wardroom_box)
		g.add_child(g.wardroom_popup)
	g.wardroom_changed = false
	_wardroom_page_idx = 0
	_refresh_wardroom()
	g.wardroom_popup.popup_centered()


func _wardroom_label(text: String, color: Color = Color(0.85, 0.88, 0.92)) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


# A roster table cell. Table cells never wrap: inside a grid, a wrapping label lets its column shrink
# to one letter wide, which stacked the headings and names letter by letter down the window.
func _wardroom_cell(text: String, color: Color = Color(0.85, 0.88, 0.92)) -> Label:
	var label := _wardroom_label(text, color)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	return label


func _refresh_wardroom() -> void:
	if _wardroom_paged != null and is_instance_valid(_wardroom_paged):
		_wardroom_page_idx = _wardroom_paged.page_idx
	_wardroom_paged = null
	_wardroom_hdr_row = null
	for child in g.wardroom_box.get_children():
		g.wardroom_box.remove_child(child)
		child.queue_free()
	var editable := _wardroom_can_edit()
	var req = int(g.campaign.data.get("requisition", 0))
	_wardroom_hdr_row = HBoxContainer.new()
	_wardroom_hdr_row.add_theme_constant_override("separation", 8)
	g.wardroom_box.add_child(_wardroom_hdr_row)
	var title = _wardroom_label("WARDROOM  ·  Requisition points: %d  ·  Battles fought: %d" % [req, int(g.campaign.data.get("battles", 0))], Color(1.0, 0.85, 0.4))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	_wardroom_hdr_row.add_child(title)
	g.wardroom_box.add_child(_wardroom_label("Transfer to BuPers: the officer leaves and BuPers sends a replacement whose grade is rolled the usual way (%d free transfer per ship between battles). Requisition: spend points on a replacement of a guaranteed grade. For the crew, a requisition is a training draft that raises the whole ship's company." % FREE_TRANSFERS_PER_BATTLE, Color(0.65, 0.7, 0.78)))
	if not editable:
		g.wardroom_box.add_child(_wardroom_label("View only: the roster can change before the first cycle of a battle or after it ends.", Color(1.0, 0.6, 0.3)))
	_wardroom_paged = CicPagedListType.new(1, 1, 6)
	_wardroom_paged.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_wardroom_paged.attach_pager_to(_wardroom_hdr_row)
	g.wardroom_box.add_child(_wardroom_paged)
	for s in g.friendlies:
		var key := _campaign_key(s)
		var record: Dictionary = g.campaign.ship(key)
		var transfers_left := FREE_TRANSFERS_PER_BATTLE - int(record.get("transfers_used", 0))
		var ship_card := VBoxContainer.new()
		ship_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ship_card.add_theme_constant_override("separation", 6)
		_wardroom_paged.content_box.add_child(ship_card)
		ship_card.add_child(HSeparator.new())
		var head := _wardroom_label("%s  ·  ship XP %d  ·  %d battles  ·  transfers left %d" % [s["name"], int(record.get("xp", 0)), int(record.get("battles", 0)), maxi(0, transfers_left)], Color(0.55, 0.85, 1.0))
		head.add_theme_font_size_override("font_size", 16)
		ship_card.add_child(head)
		var cap: Dictionary = record.get("captain", {})
		if not cap.is_empty():
			var personality := str(cap.get("personality", "steady"))
			var co_cid := str(cap.get("character_id", ""))
			var co_rc: Dictionary = g.OfficerTraitsType.character_info(co_cid)
			var co_extra := "" if co_rc.is_empty() else "  |  [%s] Perk: %s · Drawback: %s" % [str(co_rc["rarity"]), str(co_rc["perk"]), str(co_rc["drawback"])]
			ship_card.add_child(_wardroom_label("Commanding officer: %s %s  ·  %s: %s%s" % [g._captain_rank(s, g.friendlies), str(cap.get("name", "")), g.OfficerPersonalityType.display_name(personality), str(g.OfficerPersonalityType.field(personality, "blurb")), co_extra], Color(1.0, 0.92, 0.7)))
		var trait_label := RichTextLabel.new()
		trait_label.bbcode_enabled = true
		trait_label.fit_content = true
		trait_label.scroll_active = false
		trait_label.custom_minimum_size = Vector2(780, 0)
		trait_label.text = "Traits:  " + g._traits_text(record.get("traits", []))
		ship_card.add_child(trait_label)
		var grid := GridContainer.new()
		grid.columns = 6
		grid.add_theme_constant_override("h_separation", 14)
		for heading in ["Post", "Name", "Grade", "XP", "Battles", ""]:
			grid.add_child(_wardroom_cell(heading, Color(0.6, 0.65, 0.72)))
		var officers: Dictionary = record.get("officers", {})
		for role in g.GRADE_ROLES:
			var o: Dictionary = officers.get(role, {})
			if o.is_empty():
				continue
			var grade := str(o.get("grade", "AVG"))
			var grade_index: int = g.CampaignStateType.GRADE_ORDER.find(grade)
			var post = str(g.ROLE_TITLES.get(role, role))
			grid.add_child(_wardroom_cell(post.substr(0, 1).to_upper() + post.substr(1)))
			var o_t_names := PackedStringArray()
			for otid in Array(o.get("traits", [])):
				var oti: Dictionary = g.OfficerTraitsType.trait_info(str(otid))
				if not oti.is_empty():
					o_t_names.append(str(oti["name"]))
			var name_txt := "ship's company" if role == "CREW" else str(o.get("name", ""))
			if not o_t_names.is_empty():
				name_txt += " [%s]" % ", ".join(o_t_names)
			grid.add_child(_wardroom_cell(name_txt))
			var grade_color := Color(1.0, 0.5, 0.4) if grade == "POOR" else (Color(0.5, 1.0, 0.6) if grade_index >= 2 else Color(0.85, 0.88, 0.92))
			grid.add_child(_wardroom_cell(str(g.GRADE_NAMES.get(grade, grade)), grade_color))
			grid.add_child(_wardroom_cell("%d / %d" % [int(o.get("xp", 0)), g.CampaignStateType.XP_PER_GRADE]))
			grid.add_child(_wardroom_cell(str(int(o.get("battles", 0)))))
			var actions := HBoxContainer.new()
			var transfer := Button.new()
			transfer.text = "Transfer"
			if role == "CREW":
				transfer.disabled = true
				transfer.tooltip_text = "The ship's company can't be transferred; requisition a training draft instead."
			else:
				transfer.disabled = not editable or transfers_left <= 0
				transfer.tooltip_text = "Send %s to BuPers. The replacement's grade is rolled: usually Average, sometimes Poor, Veteran or Elite. Their XP is lost." % str(o.get("name", ""))
				transfer.pressed.connect(_on_wardroom_transfer.bind(key, role))
			actions.add_child(transfer)
			for target in ["AVG", "VETERAN", "ELITE"]:
				var cost := int(REQ_COST[target])
				var buy := Button.new()
				buy.text = "%s %d" % [g.GRADE_NAMES[target], cost]
				var better: bool = g.CampaignStateType.GRADE_ORDER.find(target) > grade_index
				buy.disabled = not editable or not better or req < cost
				if not better:
					buy.tooltip_text = "Already %s or better." % g.GRADE_NAMES[target]
				elif req < cost:
					buy.tooltip_text = "Needs %d requisition points (you have %d)." % [cost, req]
				else:
					buy.tooltip_text = "Spend %d requisition points for a %s %s." % [cost, g.GRADE_NAMES[target], "training draft" if role == "CREW" else str(g.ROLE_TITLES.get(role, role))]
				buy.pressed.connect(_on_wardroom_requisition.bind(key, role, target))
				actions.add_child(buy)
			grid.add_child(actions)
		ship_card.add_child(grid)
	# Build 97 / Build 410: Named Rare / Legendary Commanders on their own paged card.
	var rare_card := VBoxContainer.new()
	rare_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rare_card.add_theme_constant_override("separation", 6)
	_wardroom_paged.content_box.add_child(rare_card)
	rare_card.add_child(HSeparator.new())
	var rare_head := _wardroom_label("NAMED COMMANDERS (RARE / LEGENDARY)  ·  Each brings a signature perk and a drawback", Color(1.0, 0.84, 0.35))
	rare_head.add_theme_font_size_override("font_size", 15)
	rare_card.add_child(rare_head)
	var appointed_cids := {}
	for s_chk in g.friendlies:
		var rec_chk: Dictionary = g.campaign.ship(_campaign_key(s_chk))
		var cap_chk: Dictionary = rec_chk.get("captain", {})
		var cid_chk := str(cap_chk.get("character_id", ""))
		if cid_chk != "":
			appointed_cids[cid_chk] = str(s_chk["name"])
	for cid_opt in g.OfficerTraitsType.RARE_ORDER:
		var rdef: Dictionary = g.OfficerTraitsType.character_info(str(cid_opt))
		var row_c := HBoxContainer.new()
		row_c.add_theme_constant_override("separation", 8)
		var desc_lbl := _wardroom_label("[%s] %s (%s) — Perk: %s | Drawback: %s" % [
			str(rdef["rarity"]), str(rdef["name"]), g.OfficerPersonalityType.display_name(str(rdef["personality"])), str(rdef["perk"]), str(rdef["drawback"])], Color(0.92, 0.88, 0.74))
		desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_c.add_child(desc_lbl)
		var already_on := str(appointed_cids.get(str(cid_opt), ""))
		if already_on != "":
			row_c.add_child(_wardroom_cell("Commands %s" % already_on, Color(0.5, 1.0, 0.6)))
		else:
			var ship_pick := OptionButton.new()
			for fs in g.friendlies:
				ship_pick.add_item(str(fs["name"]))
			row_c.add_child(ship_pick)
			var rcost := int(rdef["cost"])
			var hire_btn := Button.new()
			hire_btn.text = "Appoint (%d)" % rcost
			hire_btn.disabled = not editable or req < rcost or g.friendlies.is_empty()
			hire_btn.pressed.connect(func() -> void:
				var s_idx = clampi(ship_pick.selected, 0, g.friendlies.size() - 1)
				_on_wardroom_appoint_character(_campaign_key(g.friendlies[s_idx]), str(cid_opt))
			)
			row_c.add_child(hire_btn)
		rare_card.add_child(row_c)
	_wardroom_paged.page_idx = _wardroom_page_idx
	_wardroom_paged.sync_pages()
	g.wardroom_box.add_child(HSeparator.new())
	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(func() -> void: g.wardroom_popup.hide())
	g.wardroom_box.add_child(close)


func _on_wardroom_transfer(key: String, role: String) -> void:
	if not _wardroom_can_edit():
		return
	var record: Dictionary = g.campaign.ship(key)
	if int(record.get("transfers_used", 0)) >= FREE_TRANSFERS_PER_BATTLE:
		return
	var old: Dictionary = record["officers"].get(role, {})
	var fresh = g.CampaignStateType.new_officer(g._roll_one_grade())
	fresh["traits"] = g.OfficerTraitsType.roll_starting_traits(role, str(fresh["grade"]), g.damage_rng)
	fresh["traits_rolled"] = true
	record["officers"][role] = fresh
	record["transfers_used"] = int(record.get("transfers_used", 0)) + 1
	g._log("%s: %s %s transferred to BuPers. Replacement %s: %s (%s)." % [_ship_for_key(key)["name"], str(g.ROLE_TITLES.get(role, role)), str(old.get("name", "")), str(g.ROLE_TITLES.get(role, role)), str(fresh["name"]), g.GRADE_NAMES.get(str(fresh["grade"]), "")])
	g.campaign.save()
	g.wardroom_changed = true
	_refresh_wardroom()


func _on_wardroom_requisition(key: String, role: String, grade: String) -> void:
	if not _wardroom_can_edit():
		return
	var cost := int(REQ_COST[grade])
	var req = int(g.campaign.data.get("requisition", 0))
	if req < cost:
		return
	var record: Dictionary = g.campaign.ship(key)
	var old: Dictionary = record["officers"].get(role, {})
	g.campaign.data["requisition"] = req - cost
	var ship_name := str(_ship_for_key(key)["name"])
	if role == "CREW":
		old["grade"] = grade
		old["xp"] = 0
		record["officers"][role] = old
		g._log("%s: a training draft brings the crew up to %s (%d requisition points)." % [ship_name, g.GRADE_NAMES[grade], cost])
	else:
		var fresh = g.CampaignStateType.new_officer(grade)
		fresh["traits"] = g.OfficerTraitsType.roll_starting_traits(role, grade, g.damage_rng)
		fresh["traits_rolled"] = true
		record["officers"][role] = fresh
		g._log("%s: %s %s reassigned; %s %s %s reports aboard (%d requisition points)." % [ship_name, str(g.ROLE_TITLES.get(role, role)), str(old.get("name", "")), g.GRADE_NAMES[grade], str(g.ROLE_TITLES.get(role, role)), str(fresh["name"]), cost])
	g.campaign.save()
	g.wardroom_changed = true
	_refresh_wardroom()


func _on_wardroom_appoint_character(key: String, char_id: String) -> void:
	if not _wardroom_can_edit():
		return
	var rdef: Dictionary = g.OfficerTraitsType.character_info(char_id)
	if rdef.is_empty():
		return
	var cost := int(rdef["cost"])
	var req = int(g.campaign.data.get("requisition", 0))
	if req < cost:
		return
	g.campaign.data["requisition"] = req - cost
	var record: Dictionary = g.campaign.ship(key)
	record["captain"] = {
		"name": str(rdef["name"]),
		"personality": str(rdef["personality"]),
		"character_id": char_id,
		"battles": 0,
		"casualty": "",
	}
	var entourage: Dictionary = rdef.get("entourage", {})
	if not entourage.is_empty():
		var officers: Dictionary = record.get("officers", {})
		for e_role in entourage.keys():
			var eg := str(entourage[e_role])
			var staff = g.CampaignStateType.new_officer(eg)
			staff["traits"] = g.OfficerTraitsType.roll_starting_traits(str(e_role), eg, g.damage_rng)
			staff["traits_rolled"] = true
			officers[str(e_role)] = staff
		record["officers"] = officers
	var s_obj := _ship_for_key(key)
	g._log("[color=#ffd27a]%s %s appointed to command %s (%d req). Perk: %s.[/color]" % [
		g._captain_rank(s_obj, g.friendlies), str(rdef["name"]), str(s_obj.get("name", key)), cost, str(rdef["perk"])])
	g.campaign.save()
	g.wardroom_changed = true
	_refresh_wardroom()


func _on_wardroom_closed() -> void:
	if not g.wardroom_changed:
		return
	g.wardroom_changed = false
	if g.state == "plan" and g.turn <= 1:
		g._new_game()
		g._log("[color=green]Wardroom changes take effect: the battle has restarted with the new officers.[/color]")
	else:
		g._log("Wardroom changes saved. They take effect next battle.")


