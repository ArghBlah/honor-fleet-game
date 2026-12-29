extends RefCounted
# Damage control & in-battle system repairs (C7.1) (extracted from playtest.gd, Build 146).

var g: Control
func _init(host: Control) -> void:
	g = host

# ---------- damage control (C7.1) ----------

const DC_HULL_PER_PARTY := 40     # HOUSE: one damage control party per 40 hull boxes (min 2) until the data has wrench counts
const DC_JURY_RIG_CYCLES := 10    # C7.13: jury-rigged repairs fail 10 turns later
const ENG_REPAIR_BONUS := {"POOR": -1, "AVG": 0, "VETERAN": 1, "ELITE": 2}  # HOUSE: engineer adds to the repair check
# Codes combat damage control cannot fix (C7.15). Their boxes wait for a drydock.
const DC_EXCLUDED := ["hull", "SI", "hyp", "sail", "mag", "dcy"]


func _dc_parties(s: Dictionary) -> int:
	if s["data"].has("damage_control_parties"):
		return int(s["data"]["damage_control_parties"])
	return maxi(2, floori(float(s["data"].get("hull_boxes", 80)) / float(DC_HULL_PER_PARTY)))


func _track_total(s: Dictionary, key: String) -> int:
	var total := 0
	for mname in s["data"].get("mounts", {}).keys():
		total += (s["data"]["mounts"][mname].get(key, []) as Array).size()
	return total


# Boxes a system has in all, or -1 when the data doesn't say (then it is never counted as destroyed).
func _system_capacity(s: Dictionary, code: String) -> int:
	var data: Dictionary = s["data"]
	var movement: Dictionary = data.get("movement", {})
	var internals: Dictionary = data.get("internals", {})
	match code:
		"brg": return (internals.get("bridge", []) as Array).size()
		"fwd": return int(movement.get("forward_impeller", {}).get("boxes", -1))
		"aft": return int(movement.get("aft_impeller", {}).get("boxes", -1))
		"piv": return (movement.get("pivot", {}).get("track", []) as Array).size()
		"rol": return (movement.get("roll", {}).get("track", []) as Array).size()
		"ECM": return (data.get("defenses_ship", {}).get("ecm_track", []) as Array).size()
		"CM": return _track_total(s, "cm_track")
		"PD": return _track_total(s, "pd_track")
		"fcon": return _track_total(s, "fire_control_track")
		"com": return int(internals.get("communications", -1))
		"lif": return int(internals.get("life_support", -1))
	return -1


# Boxes lost for a code, counting double impeller hits ("2fwd") as two.
func _code_hits(s: Dictionary, code: String) -> int:
	var dstate = g.DamageResolverType.ensure_state(s)
	var hits = int(dstate.hit_count(code))
	if code == "fwd" or code == "aft":
		hits += 2 * int(dstate.hit_count("2" + code))
	return hits


# Every damaged box that damage control could work on, best first. Each entry:
# {key, label, priority, destroyed}. Destroyed = the whole track is gone: drydock only.
func _repair_candidates(s: Dictionary) -> Array:
	var out: Array = []
	var failed: Dictionary = s.get("dc_failed", {})
	var dstate = g.DamageResolverType.ensure_state(s)
	# Launch tubes, by mount. A mount with every tube gone is destroyed.
	var by_mount := {}
	for launcher in s.get("launcher_boxes", []):
		var mount = g._mount_for_tube(s, str(launcher["id"]))
		if not by_mount.has(mount):
			by_mount[mount] = {"lost": [], "total": 0}
		by_mount[mount]["total"] = int(by_mount[mount]["total"]) + 1
		if bool(launcher.get("destroyed", false)):
			(by_mount[mount]["lost"] as Array).append(str(launcher["id"]))
	var threat = g._nearest_enemy(s)
	var facing_mount = g.DamageResolverType.facing_mount(s, Vector2(threat["pos"])) if not threat.is_empty() else ""
	for mount in by_mount.keys():
		var lost: Array = by_mount[mount]["lost"]
		var whole = lost.size() >= int(by_mount[mount]["total"])
		for tube_id in lost:
			out.append({"key": "tube:" + str(tube_id), "label": "launcher %s (%s)" % [tube_id, str(mount).replace("_", " ")],
				"priority": 2 if mount == facing_mount else 3, "destroyed": whole})
	# Beams, by mount and kind.
	var beam_lost: Dictionary = s.get("beam_lost", {})
	for mount in beam_lost.keys():
		for kind in (beam_lost[mount] as Dictionary).keys():
			var n = int(beam_lost[mount][kind])
			var whole = g.DamageResolverType.beams_left(s, str(mount), str(kind)) <= 0
			for i in range(n):
				out.append({"key": "beam:%s:%s:%d" % [mount, kind, i], "label": "%s (%s)" % [str(kind), str(mount).replace("_", " ")], "priority": 7, "destroyed": whole})
	# Sidewall boxes.
	for side in ["port", "starboard"]:
		var gone := int(s.get("sidewall_lost", {}).get(side, 0))
		var whole = gone >= g.DamageResolverType.sidewall_track(s, side).size()
		for i in range(gone):
			out.append({"key": "sdwl:%s:%d" % [side, i], "label": "%s sidewall generator" % side, "priority": 8, "destroyed": whole})
	# Everything else that is counted by hit code.
	var priority := {"fwd": 1, "aft": 1, "brg": 1, "ECM": 4, "CM": 4, "PD": 4, "fcon": 5, "CIC": 5, "piv": 6, "rol": 6}
	var names := {"fwd": "forward impeller", "aft": "aft impeller", "brg": "bridge", "ECM": "ECM", "CM": "countermissile", "PD": "point defense",
		"fcon": "fire control", "CIC": "CIC", "piv": "pivot thrusters", "rol": "roll thrusters", "com": "communications", "lif": "life support"}
	for code in dstate.hits_by_code.keys():
		var c := str(code)
		if c in DC_EXCLUDED or c in ["M", "MB", "L", "G", "sdwl", "2fwd", "2aft", "fwd", "aft"] or c in ShipDamageState.WEAPON_CODES:
			continue
		var n := _code_hits(s, c)
		var cap := _system_capacity(s, c)
		for i in range(n):
			out.append({"key": "code:%s:%d" % [c, i], "label": str(names.get(c, c)), "priority": int(priority.get(c, 9)), "destroyed": cap > 0 and n >= cap})
	for c in ["fwd", "aft"]:
		var n := _code_hits(s, c)
		var cap := _system_capacity(s, c)
		for i in range(n):
			out.append({"key": "code:%s:%d" % [c, i], "label": str(names[c]), "priority": 1, "destroyed": cap > 0 and n >= cap})
	# Boxes that already failed a repair this battle can't be tried again (C7.121).
	var kept: Array = []
	var failed_used := {}
	for item in out:
		var group := _repair_group(str(item["key"]))
		var used := int(failed_used.get(group, 0))
		if used < int(failed.get(group, 0)):
			failed_used[group] = used + 1
			continue
		kept.append(item)
	kept.sort_custom(func(a, b) -> bool: return int(a["priority"]) < int(b["priority"]))
	return kept


# Repair keys without their box index, so failures count against the system rather than one box.
func _repair_group(key: String) -> String:
	var parts := key.split(":")
	if parts[0] == "tube":
		return key
	return ":".join(parts.slice(0, parts.size() - 1))


# Undo one box of damage. Returns true if something was repaired.
func _apply_repair(s: Dictionary, key: String) -> bool:
	var parts := key.split(":")
	var dstate = g.DamageResolverType.ensure_state(s)
	match parts[0]:
		"tube":
			for launcher in s.get("launcher_boxes", []):
				if str(launcher["id"]) == parts[1] and bool(launcher.get("destroyed", false)):
					launcher["destroyed"] = false
					launcher["ready_at"] = g.game_time
					s["launchers_lost"] = maxi(0, int(s.get("launchers_lost", 0)) - 1)
					return true
		"beam":
			var per_mount: Dictionary = s.get("beam_lost", {}).get(parts[1], {})
			if int(per_mount.get(parts[2], 0)) > 0:
				per_mount[parts[2]] = int(per_mount[parts[2]]) - 1
				return true
		"sdwl":
			var lost: Dictionary = s.get("sidewall_lost", {})
			if int(lost.get(parts[1], 0)) > 0:
				lost[parts[1]] = int(lost[parts[1]]) - 1
				return true
		"code":
			var code := parts[1]
			if (code == "fwd" or code == "aft") and int(dstate.hit_count(code)) <= 0 and int(dstate.hit_count("2" + code)) > 0:
				dstate.hits_by_code["2" + code] = int(dstate.hit_count("2" + code)) - 1
				dstate.hits_by_code[code] = 1
				return true
			if int(dstate.hit_count(code)) > 0:
				dstate.hits_by_code[code] = int(dstate.hit_count(code)) - 1
				if int(dstate.hits_by_code[code]) <= 0:
					dstate.hits_by_code.erase(code)
				if code == "PD" and s.has("pd_lost"):
					var pd_map: Dictionary = s["pd_lost"]
					for pm in pd_map.keys():
						if int(pd_map[pm]) > 0:
							pd_map[pm] = int(pd_map[pm]) - 1
							break
				return true
	return false


# Put a jury rig's damage back when it fails (C7.13).
func _undo_repair(s: Dictionary, key: String) -> void:
	var parts := key.split(":")
	var dstate = g.DamageResolverType.ensure_state(s)
	match parts[0]:
		"tube":
			for launcher in s.get("launcher_boxes", []):
				if str(launcher["id"]) == parts[1]:
					launcher["destroyed"] = true
					s["launchers_lost"] = int(s.get("launchers_lost", 0)) + 1
		"beam":
			g.DamageResolverType.destroy_beam(s, parts[1], parts[2])
		"sdwl":
			if not s.has("sidewall_lost"):
				s["sidewall_lost"] = {}
			s["sidewall_lost"][parts[1]] = int(s["sidewall_lost"].get(parts[1], 0)) + 1
		"code":
			dstate.hits_by_code[parts[1]] = int(dstate.hit_count(parts[1])) + 1
			if parts[1] == "PD":
				g.DamageResolverType._lose_pd(s, "")


# End of each cycle (C7.12): each damage control party gets one box. Spare parties double up on the
# most important boxes (C7.122). Each try is a crew check with the engineer's bonus; a box that fails
# can't be tried again this battle (C7.121). Repairs are jury rigs that fail 10 cycles later (C7.13).
func _damage_control(s: Dictionary) -> void:
	if not bool(s["alive"]):
		return
	var triage: String = g.EngineeringOpsType.dc_triage_mode(s)
	var eng_grade_s: String = str(g._grade(s, "ENG"))
	var stam_now: float = float(s.get("stamina", 100.0))
	var surge_active: bool = false
	if triage == "surge":
		if stam_now < g.EngineeringOpsType.DC_SURGE_MIN_STAMINA:
			s["dc_triage_mode"] = "standard"
			triage = "standard"
			g._log("[color=orange]%s crew too exhausted (%.0f%% stamina) for All-Hands DC Surge — reverting to Standard triage.[/color]" % [g._shown_name(s), stam_now])
		else:
			surge_active = true
	# Stabilize & Reinforce extends active jury-rigged repairs before expiry check (Build 267).
	var rigs: Array = s.get("jury_rigs", [])
	var reinforced_n: int = 0
	if triage == "stabilize" and not rigs.is_empty():
		for rig_raw in rigs:
			var rig_d: Dictionary = rig_raw as Dictionary
			var ext_so_far: int = int(rig_d.get("extended", 0))
			var room: int = int(g.EngineeringOpsType.DC_STABILIZE_MAX_EXTEND) - ext_so_far
			if room > 0 and g.turn < int(rig_d.get("fails_on", 0)):
				var add_c: int = mini(int(g.EngineeringOpsType.DC_STABILIZE_RIG_EXTEND), room)
				rig_d["fails_on"] = int(rig_d.get("fails_on", g.turn)) + add_c
				rig_d["extended"] = ext_so_far + add_c
				reinforced_n += 1
		if reinforced_n > 0:
			g._log("[color=#74d8ff]%s damage control reinforces %d active jury-rigged repair%s (+%d cycles).[/color]" % [g._shown_name(s), reinforced_n, "" if reinforced_n == 1 else "s", int(g.EngineeringOpsType.DC_STABILIZE_RIG_EXTEND)])
	# Jury rigs coming due fail first.
	var keep_rigs: Array = []
	for rig in rigs:
		if g.turn >= int(rig["fails_on"]):
			_undo_repair(s, str(rig["key"]))
			g._log("%s: the jury-rigged %s fails again." % [g._shown_name(s), str(rig["label"])])
		else:
			keep_rigs.append(rig)
	s["jury_rigs"] = keep_rigs
	var dc_prio: String = g.EngineeringOpsType.dc_priority(s)
	if dc_prio == "sensors" and bool(g._sensors_fouled(s)):
		var new_until: float = float(s.get("sensors_fouled_until", 0.0)) - 5.0
		s["sensors_fouled_until"] = new_until
		if new_until <= float(g.game_time):
			g._log("[color=#74d8ff]%s damage control scrubs EW sensor fouling clean ahead of schedule.[/color]" % g._shown_name(s))
	var candidates := _repair_candidates(s)
	var fixable: Array = []
	var drydock := PackedStringArray()
	for item in candidates:
		if bool(item["destroyed"]):
			if not drydock.has(str(item["label"])):
				drydock.append(str(item["label"]))
		else:
			fixable.append(item)
	if not drydock.is_empty() and not bool(s.get("dc_drydock_logged_%s" % ",".join(drydock), false)):
		s["dc_drydock_logged_%s" % ",".join(drydock)] = true
		g._log("%s: destroyed, needs a drydock: %s." % [g._shown_name(s), ", ".join(drydock)])
	if fixable.is_empty():
		return
	if dc_prio != "balanced":
		var prio_first: Array = []
		var other_items: Array = []
		for item in fixable:
			if g.EngineeringOpsType.matches_dc_priority(dc_prio, str(item["key"])):
				prio_first.append(item)
			else:
				other_items.append(item)
		fixable = prio_first
		fixable.append_array(other_items)
	var surge_bonus_p: int = g.EngineeringOpsType.dc_triage_party_bonus(s, eng_grade_s) if surge_active else 0
	if surge_active:
		stam_now = maxf(0.0, stam_now - float(g.EngineeringOpsType.DC_SURGE_STAMINA_COST))
		s["stamina"] = stam_now
	var parties: int = _dc_parties(s) + surge_bonus_p
	var assignments: Array = []
	for item in fixable:
		if assignments.size() >= parties:
			break
		assignments.append({"item": item, "tries": 1})
	var spare := parties - assignments.size()
	for a in assignments:
		if spare <= 0:
			break
		a["tries"] = 2
		spare -= 1
	var adm_dc: int = 1 if float(g.strategic_bridge_ops._active_admiral_for(s).get("dc_bonus", 1.0)) > 1.05 else 0
	var flag_aura_dc: Dictionary = g._flagship_aura_for(s)
	var flag_dc: int = int(flag_aura_dc.get("dc_bonus", 0)) if bool(flag_aura_dc.get("active", false)) else 0
	var cmd_dc: int = int(g._active_command_moment(s).get("dc_mod", 0))
	var stam_dc_mod: int = -1 if stam_now < 30.0 else 0
	var rig_life: int = DC_JURY_RIG_CYCLES + (2 if (eng_grade_s in ["VETERAN", "ELITE"] and stam_now >= 60.0) else 0)
	var need: int = g._crew_number(s) + int(ENG_REPAIR_BONUS.get(eng_grade_s, 0)) + g._trait_repair_mod(s) + g.OfficerTraitsType.eng_dc_mod(s) + adm_dc + flag_dc + cmd_dc + stam_dc_mod
	var lines := PackedStringArray()
	for a in assignments:
		var item: Dictionary = a["item"]
		var success := false
		var rolls := PackedStringArray()
		var item_need: int = need + g.EngineeringOpsType.dc_priority_mod(s, str(item["key"])) + g.EngineeringOpsType.dc_triage_roll_mod(s, str(item["key"]))
		for i in range(int(a["tries"])):
			var roll: int = g.damage_rng.randi_range(1, 10)
			rolls.append(str(roll))
			if roll <= item_need:
				success = true
				break
		if success and _apply_repair(s, str(item["key"])):
			var rigs_now: Array = s.get("jury_rigs", [])
			rigs_now.append({"key": str(item["key"]), "label": str(item["label"]), "fails_on": g.turn + rig_life, "extended": 0})
			s["jury_rigs"] = rigs_now
			lines.append("%s repaired (rolled %s)" % [item["label"], ", ".join(rolls)])
			g.wardroom_campaign_ops._xp(s, "ENG", 2)
		else:
			var failed: Dictionary = s.get("dc_failed", {})
			var group := _repair_group(str(item["key"]))
			failed[group] = int(failed.get(group, 0)) + 1
			s["dc_failed"] = failed
			lines.append("%s failed (rolled %s), can't be fixed this battle" % [item["label"], ", ".join(rolls)])
		g._record_event("damage_control", {"ship_id": str(s["id"]), "system": str(item["label"]), "repaired": success, "need": item_need})
	var prio_tag: String = (", focus: %s" % g.EngineeringOpsType.dc_priority_label(dc_prio)) if dc_prio != "balanced" else ""
	var triage_tag: String = (", triage: %s" % g.EngineeringOpsType.dc_triage_label(triage)) if triage != "standard" else ""
	g._log("%s damage control (%d parties, %s engineer%s%s, base %d): %s." % [
		s["name"], parties, g.GRADE_NAMES.get(eng_grade_s, "Average"), prio_tag, triage_tag, need, "; ".join(lines)])


