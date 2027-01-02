# Build 239: Formation steering, Control Group formation sync, move orders, target
# assignment, and formation preset UI handlers extracted from scripts/playtest.gd.
extends RefCounted

const ControlGroupsType = preload("res://scripts/combat/control_groups.gd")
const FormationPlannerType = preload("res://scripts/combat/formation_planner.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const SilentRunningType = preload("res://scripts/combat/silent_running.gd")

# Build 407 (Packet 10): Waypoint arrival trigger actions.
const WAYPOINT_ACTIONS := ["none", "broadside_coast", "go_silent", "roll_wedge", "drop_cold_pods"]
const WAYPOINT_ACTION_BADGES := {
	"broadside_coast": "BRDSD+COAST",
	"go_silent": "SILENT",
	"roll_wedge": "ROLL WEDGE",
	"drop_cold_pods": "COLD PODS",
}
const WAYPOINT_ACTION_LABELS := {
	"none": "Clear Arrival Action",
	"broadside_coast": "Broadside & Coast",
	"go_silent": "Go Silent",
	"roll_wedge": "Roll Wedge",
	"drop_cold_pods": "Drop Cold Pods",
}

var g: Control


func _init(host: Control) -> void:
	g = host


# Steers every formation member toward its slot: approach no faster than the drive can stop from
# in the distance left; turn toward the station before thrusting when far off course; and once on
# station, hold the formation's heading and speed instead of chasing the exact point.
func _steer_formations(lookup: Dictionary, live: bool, anchors: Dictionary) -> void:
	var fids: Array = (g.formations as Dictionary).keys()
	for fid in fids:
		var form: Dictionary = g.formations[fid]
		var members: Array = g._formation_members(form, lookup)
		if live and members.size() != (form.get("offsets", []) as Array).size():
			# Someone was lost: re-plan the stations for the ships that are left.
			if members.size() < 2:
				for s in members:
					(s as Dictionary)["formation_id"] = 0
				(g.formations as Dictionary).erase(fid)
				continue
			_plan_formation(int(fid), members, true)
			members = g._formation_members(form, lookup)
			anchors[fid] = form["anchor"]
		var anchor: Dictionary = anchors.get(fid, {})
		if anchor.is_empty():
			continue
		var offsets: Array = form["offsets"]
		var form_vel: Vector2 = Vector2(anchor["vel"])
		var form_heading: float = float(anchor["plan_facing"])
		var anchor_facing: float = float(anchor["facing"])
		var slot_facing: float = float(anchor.get("slot_facing", anchor_facing))
		if bool(anchor.get("coast", false)):
			slot_facing = anchor_facing
			anchor["slot_facing"] = slot_facing
		else:
			var max_slot_step: float = deg_to_rad(8.0) * float(g.SIM_STEP)
			var slot_diff: float = wrapf(anchor_facing - slot_facing, -PI, PI)
			slot_facing = wrapf(slot_facing + clampf(slot_diff, -max_slot_step, max_slot_step), -PI, PI)
			anchor["slot_facing"] = slot_facing
		for k in range(mini(members.size(), offsets.size())):
			var s: Dictionary = members[k]
			if live and str(g._disabled_reason(s)) != "":
				continue
			# The formation cut its drive (Broadside): everyone turns with it and coasts.
			if bool(anchor.get("coast", false)):
				s["plan_facing"] = form_heading
				s["coast"] = true
				continue
			s["coast"] = false
			var station: Vector2 = Vector2(anchor["pos"]) + (offsets[k] as Vector2).rotated(slot_facing)
			var to_station: Vector2 = station - Vector2(s["pos"])
			var d: float = to_station.length()
			var top: float = maxf(0.001, float(s["max_speed"]))
			var settled: bool = bool(s.get("formation_settled", false))
			if settled and d > float(g.FORMATION_DRIFT):
				settled = false
			elif not settled and d < float(g.FORMATION_ARRIVE) and (Vector2(s["vel"]) - form_vel).length() < float(g.FORMATION_MATCH):
				settled = true
			s["formation_settled"] = settled
			if settled:
				var ahead: Vector2 = Vector2.from_angle(form_heading)
				s["plan_facing"] = form_heading
				s["plan_thrust"] = clampf((form_vel.length() + to_station.dot(ahead) * float(g.FORMATION_NUDGE)) / top, 0.0, 1.0)
				continue
			# Getting there: close at a speed the drive can still stop from in the distance left.
			var drive_fac: float = float(g._drive_factor(s))
			var accel: float = maxf(0.001, float(s["max_accel"]) * float(g._remaining_impeller_fraction(s)) * drive_fac)
			var closing: float = minf(top * drive_fac, sqrt(2.0 * accel * d) * float(g.FORMATION_BRAKE_MARGIN))
			var desired: Vector2 = form_vel + to_station.normalized() * closing
			if desired.length() > top:
				desired = desired.normalized() * top
			if desired.length() < float(g.FORMATION_SETTLE):
				s["plan_facing"] = form_heading
				s["plan_thrust"] = 0.0
				continue
			s["plan_facing"] = desired.angle()
			var off_course: float = absf(wrapf(desired.angle() - float(s["facing"]), -PI, PI))
			if off_course > deg_to_rad(float(g.FORMATION_TURN_FIRST)):
				# Far off course: turn first, keeping only the share of the formation's speed that points the right way.
				s["plan_thrust"] = clampf(form_vel.length() * maxf(0.0, cos(off_course)) / top, 0.0, 1.0)
			else:
				s["plan_thrust"] = clampf(desired.length() / top, 0.0, 1.0)


func _live_anchors() -> Dictionary:
	var out: Dictionary = {}
	for fid in g.formations:
		out[fid] = (g.formations[fid] as Dictionary)["anchor"]
	return out


# Ids of the ship and every living member of its formation, the ship first.
func _formation_keys(s: Dictionary) -> Array[String]:
	var keys: Array[String] = []
	if s.is_empty():
		return keys
	keys.append(str(s["id"]))
	var form: Dictionary = g._formation_of(s)
	var mates: Array = g._formation_members(form, g.ship_index)
	for mate in mates:
		var mid: String = str((mate as Dictionary)["id"])
		if not keys.has(mid):
			keys.append(mid)
	return keys


# Build 124: Safe typed assignment helper for launch_group (prevents Godot 4 Array -> Array[String] runtime errors).
func _set_launch_group(ids: Array) -> void:
	var typed: Array[String] = []
	for raw_k in ids:
		var sid: String = str(raw_k)
		if sid != "" and not typed.has(sid):
			typed.append(sid)
	g.launch_group = typed


# Build 124: Returns the selected living friendly ship IDs for helm/move/order operations.
func _selected_friendly_keys() -> Array[String]:
	var alive: Dictionary = g._alive_map()
	var keys: Array[String] = ControlGroupsType.living_members(g.launch_group, alive)
	if not keys.is_empty():
		return keys
	var act: Dictionary = g._active_friendly()
	var aid: String = str(act.get("id", ""))
	if aid != "" and bool(alive.get(aid, false)):
		return [aid]
	return []


# Build 124: Reconciles Control Group `group_num`'s dedicated formation strictly with its current
# living members so a group NEVER shares an anchor with another fleet or pulls detached ships back.
func _sync_group_formation(group_num: int, keep_course: bool = true) -> void:
	var grp_forms: Dictionary = g.group_formations
	var grp_layouts: Dictionary = g.group_formation_layouts
	var ctrl_groups: Dictionary = g.control_groups
	var grp_leads: Dictionary = g.group_leads
	var forms: Dictionary = g.formations
	var old_fid: int = int(grp_forms.get(group_num, 0))
	var old_type: String = str((g.deploy as Dictionary).get("formation", "abreast"))
	if old_type == "none" or old_type == "line_abreast":
		old_type = "abreast"
	var old_spacing: float = float((g.deploy as Dictionary).get("formation_spacing", float(g.FORMATION_DEFAULT_SPACING)))
	if grp_layouts.has(group_num):
		var saved_lay: Dictionary = grp_layouts[group_num]
		old_type = str(saved_lay.get("type", old_type))
		old_spacing = float(saved_lay.get("spacing", old_spacing))
	var old_anchor: Dictionary = {}
	if old_fid > 0 and forms.has(old_fid):
		var old_form: Dictionary = forms[old_fid]
		old_type = str(old_form.get("type", old_type))
		old_spacing = float(old_form.get("spacing", old_spacing))
		old_anchor = (old_form.get("anchor", {}) as Dictionary).duplicate()
		for fm in g._formation_members(old_form, g.ship_index):
			(fm as Dictionary)["formation_id"] = 0
		forms.erase(old_fid)
	grp_forms.erase(group_num)
	if not ctrl_groups.has(group_num):
		return
	var alive: Dictionary = g._alive_map()
	var living_ids: Array[String] = ControlGroupsType.living_members(ctrl_groups[group_num], alive)
	if living_ids.size() < 2:
		if living_ids.size() == 1:
			var solo_s: Dictionary = g._ship(living_ids[0])
			if not solo_s.is_empty():
				_leave_formation(solo_s)
				if keep_course and not old_anchor.is_empty() and old_anchor.has("dest") and not solo_s.has("dest"):
					solo_s["dest"] = Vector2(old_anchor["dest"])
					solo_s["dest_has_facing"] = bool(old_anchor.get("dest_has_facing", false))
					solo_s["dest_facing"] = float(old_anchor.get("dest_facing", 0.0))
					if old_anchor.has("waypoints"):
						solo_s["waypoints"] = _copy_waypoints(old_anchor["waypoints"] as Array)
					solo_s["coast"] = false
		return
	var members: Array = []
	for sid in living_ids:
		var sh: Dictionary = g._ship(sid)
		if not sh.is_empty() and bool(sh["alive"]) and not bool(g._is_hostile(sh)):
			_leave_formation(sh)
			_clear_move_route(sh)
			members.append(sh)
	if members.size() < 2:
		return
	var lead_id: String = str(grp_leads.get(group_num, living_ids[0]))
	if not living_ids.has(lead_id):
		lead_id = living_ids[0]
		grp_leads[group_num] = lead_id
	var fid: int = int(g.next_formation_id)
	g.next_formation_id = fid + 1
	for sh in members:
		(sh as Dictionary)["formation_id"] = fid
	forms[fid] = {
		"type": old_type,
		"spacing": old_spacing,
		"members": [],
		"lead_id": lead_id,
		"group_num": group_num,
		"anchor": old_anchor if keep_course else {},
	}
	grp_forms[group_num] = fid
	grp_layouts[group_num] = {"type": old_type, "spacing": old_spacing}
	_plan_formation(fid, members, keep_course and not old_anchor.is_empty())
	if str(g.state) == "place":
		for sh in members:
			(sh as Dictionary)["formation_settled"] = true


# Build 124: Default starting Tactical Fleet (Control Group 1) for skirmish/scenario battles.
func _init_default_control_group() -> void:
	var fr: Array = g.friendlies
	if fr.is_empty():
		return
	var alive: Dictionary = g._alive_map()
	var ids: Array[String] = []
	for s in fr:
		var sid: String = str((s as Dictionary)["id"])
		if bool(alive.get(sid, false)):
			ids.append(sid)
	if ids.is_empty():
		return
	var flag: Dictionary = g._flagship()
	var flag_id: String = str(flag.get("id", ids[0]))
	ControlGroupsType.assign_exclusive(g.control_groups, g.group_leads, g.group_names, 1, ids, alive, flag_id, "Fleet 1")
	# Link existing starting formation (if any) directly to Group 1 so they share one source of truth.
	var first_fid: int = int((fr[0] as Dictionary).get("formation_id", 0))
	if first_fid > 0 and (g.formations as Dictionary).has(first_fid):
		(g.formations[first_fid] as Dictionary)["group_num"] = 1
		(g.formations[first_fid] as Dictionary)["lead_id"] = flag_id
		(g.group_formations as Dictionary)[1] = first_fid
	elif ids.size() >= 2:
		_sync_group_formation(1, false)
	_set_launch_group(ids)


# Build 124: Detaches any partial subset of a larger Control Group before applying a helm/move order
# so those ships NEVER hijack the parent group's anchor or turn back toward old formation slots.
func _detach_partial_group_selection() -> void:
	var alive: Dictionary = g._alive_map()
	var keys: Array[String] = _selected_friendly_keys()
	if keys.is_empty():
		return
	var part: Dictionary = ControlGroupsType.selection_partition(g.control_groups, keys, alive)
	var det_ids: Array = part.get("partial_detaches", [])
	if det_ids.is_empty():
		return
	var rep: Dictionary = ControlGroupsType.detach_ships(g.control_groups, g.group_leads, g.group_names, det_ids, alive)
	for raw_sid in det_ids:
		var sh: Dictionary = g._ship(str(raw_sid))
		if not sh.is_empty():
			_leave_formation(sh)
			_clear_move_route(sh)
	for raw_gn in (rep.get("affected_groups", []) as Array):
		_sync_group_formation(int(raw_gn), true)
	g.solo_pick = ""
	var det_names: String = str(g._group_names(det_ids))
	g._log("[color=#9fd8ff]%s detached from parent fleet for independent orders.[/color]" % det_names)


# The helms a move order goes to: one per complete Control Group in the selection, plus each independent ship.
# Ships whose bridge is out (or whose group lead's bridge is out) can't take the order.
func _move_helms() -> Array:
	var alive: Dictionary = g._alive_map()
	var keys: Array[String] = _selected_friendly_keys()
	var part: Dictionary = ControlGroupsType.selection_partition(g.control_groups, keys, alive)
	var out: Array = []
	for raw_gn in (part.get("whole_groups", []) as Array):
		var gn: int = int(raw_gn)
		var g_living: Array[String] = ControlGroupsType.living_members((g.control_groups as Dictionary).get(gn, []), alive)
		if g_living.is_empty():
			continue
		var lead_id: String = str((g.group_leads as Dictionary).get(gn, g_living[0]))
		var bridge: Dictionary = g._ship(lead_id if g_living.has(lead_id) else g_living[0])
		if bridge.is_empty():
			continue
		var reason: String = str(g._disabled_reason(bridge))
		if reason != "":
			g._log("%s cannot take a move order: %s." % [bridge["name"], reason])
			continue
		var fid: int = int((g.group_formations as Dictionary).get(gn, int(bridge.get("formation_id", 0))))
		if g_living.size() >= 2 and fid > 0 and (g.formations as Dictionary).has(fid):
			out.append((g.formations[fid] as Dictionary)["anchor"])
		else:
			out.append(bridge)
	var solos: Array = []
	for raw_sid in (part.get("partial_detaches", []) as Array):
		solos.append(str(raw_sid))
	for raw_sid in (part.get("independent", []) as Array):
		solos.append(str(raw_sid))
	for raw_sid in solos:
		var s: Dictionary = g._ship(str(raw_sid))
		if s.is_empty() or not bool(s["alive"]) or bool(g._is_hostile(s)):
			continue
		var reason_s: String = str(g._disabled_reason(s))
		if reason_s != "":
			g._log("%s cannot take a move order: %s." % [s["name"], reason_s])
			continue
		out.append(s)
	return out


func _copy_waypoints(raw_wps: Array) -> Array:
	var out: Array = []
	for wp_item in raw_wps:
		if typeof(wp_item) == TYPE_DICTIONARY:
			out.append((wp_item as Dictionary).duplicate())
	return out


func _clear_move_route(hd: Dictionary) -> void:
	hd.erase("dest")
	hd.erase("dest_has_facing")
	hd.erase("dest_facing")
	hd.erase("dest_action")
	hd.erase("waypoints")


static func waypoint_action_badge(action: String) -> String:
	return str(WAYPOINT_ACTION_BADGES.get(action, ""))


func move_waypoint_pos(helm: Dictionary, wp_idx: int, new_world: Vector2) -> void:
	if helm.is_empty():
		return
	if wp_idx < 0:
		if helm.has("dest"):
			helm["dest"] = new_world
			helm.erase("move_arrived")
	else:
		var wps: Array = helm.get("waypoints", [])
		if wp_idx >= 0 and wp_idx < wps.size():
			var wpd: Dictionary = wps[wp_idx] as Dictionary
			wpd["pos"] = new_world
			wps[wp_idx] = wpd
			helm["waypoints"] = wps


func set_waypoint_action(helm: Dictionary, wp_idx: int, action: String) -> void:
	if helm.is_empty():
		return
	var act: String = action if action in WAYPOINT_ACTIONS else "none"
	if wp_idx < 0:
		if act == "none":
			helm.erase("dest_action")
		else:
			helm["dest_action"] = act
	else:
		var wps: Array = helm.get("waypoints", [])
		if wp_idx >= 0 and wp_idx < wps.size():
			var wpd: Dictionary = wps[wp_idx] as Dictionary
			if act == "none":
				wpd.erase("action")
			else:
				wpd["action"] = act
			wps[wp_idx] = wpd
			helm["waypoints"] = wps
	var hname: String = str(helm.get("name", "Formation"))
	var wp_tag: String = "WP1" if wp_idx < 0 else ("WP%d" % (wp_idx + 2))
	if act == "none":
		g._log("Cleared arrival trigger on %s (%s)." % [hname, wp_tag])
	else:
		g._log("[color=#80f5d8]%s (%s) arrival trigger set: %s.[/color]" % [hname, wp_tag, str(WAYPOINT_ACTION_LABELS.get(act, act))])


func remove_waypoint_at(helm: Dictionary, wp_idx: int) -> void:
	if helm.is_empty():
		return
	var wps: Array = helm.get("waypoints", [])
	if wp_idx < 0:
		if not wps.is_empty():
			var nxt: Dictionary = wps.pop_front() as Dictionary
			helm["dest"] = Vector2(nxt["pos"])
			helm["dest_has_facing"] = bool(nxt.get("has_facing", false))
			helm["dest_facing"] = float(nxt.get("facing", 0.0))
			var nact: String = str(nxt.get("action", ""))
			if nact != "" and nact != "none":
				helm["dest_action"] = nact
			else:
				helm.erase("dest_action")
			if wps.is_empty():
				helm.erase("waypoints")
			else:
				helm["waypoints"] = wps
		else:
			_clear_move_route(helm)
			helm["plan_thrust"] = 0.0
	elif wp_idx >= 0 and wp_idx < wps.size():
		wps.remove_at(wp_idx)
		if wps.is_empty():
			helm.erase("waypoints")
		else:
			helm["waypoints"] = wps
	g._log("Removed waypoint for %s." % str(helm.get("name", "Formation")))


func _helm_route_tail(hd: Dictionary) -> Vector2:
	var wps: Array = hd.get("waypoints", [])
	if not wps.is_empty():
		return Vector2((wps[wps.size() - 1] as Dictionary)["pos"])
	if hd.has("dest"):
		return Vector2(hd["dest"])
	return Vector2(hd["pos"])


func _issue_move_order(dest: Vector2, has_facing: bool, facing: float, append_waypoint: bool = false) -> void:
	_detach_partial_group_selection()
	_detach_solo()
	var helms: Array = _move_helms()
	if helms.is_empty():
		return
	var any_active_route: bool = false
	if append_waypoint:
		for h in helms:
			if (h as Dictionary).has("dest"):
				any_active_route = true
				break
	if append_waypoint and any_active_route:
		var tail_centre: Vector2 = Vector2.ZERO
		for h in helms:
			tail_centre += _helm_route_tail(h as Dictionary)
		tail_centre /= float(helms.size())
		var wp_names: PackedStringArray = PackedStringArray()
		var wp_leg_dist: float = 0.0
		var max_legs: int = 0
		var capped: bool = false
		var wp_cap: int = int(g.MAX_WAYPOINTS)
		for h in helms:
			var hd: Dictionary = h
			var prev_pt: Vector2 = _helm_route_tail(hd)
			var spot: Vector2 = dest + (prev_pt - tail_centre) if helms.size() > 1 else dest
			if not hd.has("dest"):
				hd["dest"] = spot
				hd["dest_has_facing"] = has_facing
				hd["dest_facing"] = facing
				hd["coast"] = false
				hd.erase("move_arrived")
				wp_names.append(str(hd["name"]))
				wp_leg_dist = maxf(wp_leg_dist, prev_pt.distance_to(spot))
				max_legs = maxi(max_legs, 1)
			else:
				var wps: Array = hd.get("waypoints", [])
				if wps.size() >= wp_cap:
					capped = true
					continue
				wps.append({"pos": spot, "has_facing": has_facing, "facing": facing})
				hd["waypoints"] = wps
				wp_names.append(str(hd["name"]))
				wp_leg_dist = maxf(wp_leg_dist, prev_pt.distance_to(spot))
				max_legs = maxi(max_legs, wps.size() + 1)
		if wp_names.is_empty():
			g._log("[color=#ffd088]Waypoint limit reached (%d max legs). Right-click without Shift to start a new course.[/color]" % (wp_cap + 1))
			return
		var heading_wp: String = ", then face %d deg" % int(round(rad_to_deg(wrapf(facing, 0.0, TAU)))) if has_facing else ""
		var cap_note: String = " (max legs reached on some units)" if capped else ""
		g._log("[color=#8fffa0]Waypoint #%d plotted for %s (+%d hx%s)%s.[/color]" % [max_legs, ", ".join(wp_names), roundi(wp_leg_dist), heading_wp, cap_note])
		return
	# Several helms keep their spacing: each goes to the destination plus its offset from the group's centre.
	var centre: Vector2 = Vector2.ZERO
	for h in helms:
		centre += Vector2((h as Dictionary)["pos"])
	centre /= float(helms.size())
	var names: PackedStringArray = PackedStringArray()
	var farthest: float = 0.0
	for h in helms:
		var hd: Dictionary = h
		var spot: Vector2 = dest + (Vector2(hd["pos"]) - centre)
		hd["dest"] = spot
		hd["dest_has_facing"] = has_facing
		hd["dest_facing"] = facing
		hd["coast"] = false
		hd.erase("move_arrived")
		hd.erase("dest_action")
		hd.erase("waypoints")
		names.append(str(hd["name"]))
		farthest = maxf(farthest, Vector2(hd["pos"]).distance_to(spot))
	var heading_text: String = ", then face %d deg" % int(round(rad_to_deg(wrapf(facing, 0.0, TAU)))) if has_facing else ""
	g._log("[color=#8fffa0]Move order: %s to the marked point, %d hexes%s. Hold Shift+Right-Click to chain waypoints.[/color]" % [", ".join(names), roundi(farthest), heading_text])
	var ack_ship: Dictionary = g._active_friendly()
	if not ack_ship.is_empty() and bool(ack_ship.get("alive", false)):
		g._chatter_emit("order_ack", ack_ship, {"detail": "coming to new course (%d hexes)" % roundi(farthest)})


func _undo_last_waypoint() -> void:
	var undone: PackedStringArray = PackedStringArray()
	var had_any_wp: bool = false
	for h in _move_helms():
		var hd: Dictionary = h
		var wps: Array = hd.get("waypoints", [])
		if not wps.is_empty():
			had_any_wp = true
			wps.pop_back()
			if wps.is_empty():
				hd.erase("waypoints")
			else:
				hd["waypoints"] = wps
			undone.append(str(hd["name"]))
	if had_any_wp:
		g._log("Removed last waypoint for %s." % ", ".join(undone))
		g._update_status()
		g.queue_redraw()
	else:
		_cancel_move_orders()


func _cancel_move_orders() -> void:
	var cancelled: PackedStringArray = PackedStringArray()
	for h in _move_helms():
		var hd: Dictionary = h
		if hd.has("dest") or hd.has("waypoints"):
			_clear_move_route(hd)
			hd["plan_thrust"] = 0.0
			cancelled.append(str(hd["name"]))
	if cancelled.is_empty():
		g._log("No move order to cancel (right-click empty space to give one).")
	else:
		g._log("Course & waypoints cleared: %s (throttle to zero)." % ", ".join(cancelled))


# Steers every helm that has a move order (live ships and anchors, or the prediction's copies).
func _steer_destinations(lookup: Dictionary, live: bool, anchors: Dictionary) -> void:
	for fid in anchors:
		var anchor: Dictionary = anchors[fid]
		if anchor.has("dest"):
			_steer_to_destination(anchor, live)
	for sid in lookup:
		var s: Dictionary = lookup[sid]
		if not s.has("dest") or not bool(s.get("alive", true)):
			continue
		if (g.formations as Dictionary).has(int(s.get("formation_id", 0))):
			continue
		if live and str(g._disabled_reason(s)) != "":
			continue
		_steer_to_destination(s, live)


func _steer_to_destination(h: Dictionary, live: bool) -> void:
	var to_dest: Vector2 = Vector2(h["dest"]) - Vector2(h["pos"])
	var d: float = to_dest.length()
	var speed: float = Vector2(h["vel"]).length()
	var top: float = maxf(0.001, float(h["max_speed"]))
	h["coast"] = false
	var wps: Array = h.get("waypoints", [])
	var has_next_wp: bool = not wps.is_empty()
	# Build 261/407: pass smoothly through intermediate waypoints and fire any bound arrival trigger.
	if has_next_wp and d <= float(g.WAYPOINT_PASS_RADIUS):
		var passed_action: String = str(h.get("dest_action", ""))
		var next_wp: Dictionary = wps.pop_front()
		h["dest"] = Vector2(next_wp["pos"])
		h["dest_has_facing"] = bool(next_wp.get("has_facing", false))
		h["dest_facing"] = float(next_wp.get("facing", 0.0))
		var next_act: String = str(next_wp.get("action", ""))
		if next_act != "" and next_act != "none":
			h["dest_action"] = next_act
		else:
			h.erase("dest_action")
		if wps.is_empty():
			h.erase("waypoints")
		else:
			h["waypoints"] = wps
		if live:
			g._log("[color=#8fffa0]%s passed waypoint — turning onto next leg (%d leg%s remaining).[/color]" % [h.get("name", "ship"), wps.size() + 1, "s" if wps.size() > 0 else ""])
			if passed_action != "" and passed_action != "none":
				_execute_waypoint_action(h, passed_action)
		to_dest = Vector2(h["dest"]) - Vector2(h["pos"])
		d = to_dest.length()
		has_next_wp = not wps.is_empty()
	if not has_next_wp and d < float(g.MOVE_ARRIVE):
		# Final destination reached: cut throttle, align arrival heading, trigger arrival action once.
		h["plan_thrust"] = 0.0
		if bool(h.get("dest_has_facing", false)):
			h["plan_facing"] = float(h["dest_facing"])
		if live and not bool(h.get("move_arrived", false)):
			h["move_arrived"] = true
			var final_action: String = str(h.get("dest_action", ""))
			if final_action != "" and final_action != "none":
				_execute_waypoint_action(h, final_action)
		if speed < float(g.MOVE_STOPPED) or bool(h.get("coast", false)):
			_clear_move_route(h)
			if live:
				g._log("[color=#8fffa0]%s has reached its move point.[/color]" % h.get("name", "ship"))
		return
	var drive_fac: float = float(g._drive_factor(h))
	var accel: float = maxf(0.001, float(h["max_accel"]) * float(g._remaining_impeller_fraction(h)) * drive_fac)
	var closing: float = top * drive_fac
	if has_next_wp:
		# Cruise through intermediate waypoints, easing slightly only for sharp corner turns.
		var next_pos: Vector2 = Vector2((wps[0] as Dictionary)["pos"])
		var next_seg: Vector2 = next_pos - Vector2(h["dest"])
		if d < 18.0 and next_seg.length() > 0.1 and d > 0.1:
			var corner_cos: float = clampf(to_dest.normalized().dot(next_seg.normalized()), -1.0, 1.0)
			var corner_fac: float = lerpf(0.45, 1.0, clampf((corner_cos + 1.0) * 0.5, 0.0, 1.0))
			var approach_t: float = clampf(d / 18.0, 0.0, 1.0)
			closing = top * drive_fac * lerpf(corner_fac, 1.0, approach_t)
	else:
		closing = minf(top * drive_fac, sqrt(2.0 * accel * d) * float(g.FORMATION_BRAKE_MARGIN))
	var heading: float = to_dest.angle()
	# Build 411 (Packet 12): Tangent rock-avoidance steering so ships never clip through solid moons/asteroids.
	if g.terrain_ops != null and not g.terrain_ops.get_occluders().is_empty():
		var av: Dictionary = g.terrain_ops.avoid_occluders_heading(Vector2(h["pos"]), Vector2(h["vel"]), heading, 22.0)
		if bool(av.get("adjusted", false)):
			heading = float(av["heading"])
	h["plan_facing"] = heading
	var off_course: float = absf(wrapf(heading - float(h["facing"]), -PI, PI))
	if off_course > deg_to_rad(float(g.FORMATION_TURN_FIRST)):
		# Far off course: turn first, keeping only the share of the speed that already points the right way.
		h["plan_thrust"] = clampf(speed * maxf(0.0, cos(off_course)) / top, 0.0, 1.0)
	else:
		h["plan_thrust"] = clampf(closing / top, 0.0, 1.0)


func _execute_waypoint_action(h: Dictionary, action: String) -> void:
	var ships: Array = []
	var forms: Dictionary = g.formations
	var matched_form: bool = false
	for fid in forms.keys():
		var form_d: Dictionary = forms[fid]
		if form_d.get("anchor", null) == h:
			matched_form = true
			for s_item in (g.friendlies as Array):
				var sd: Dictionary = s_item
				if bool(sd.get("alive", false)) and int(sd.get("formation_id", 0)) == int(fid):
					ships.append(sd)
			break
	if not matched_form and bool(h.get("alive", false)):
		ships.append(h)
	if ships.is_empty():
		return
	var names: PackedStringArray = PackedStringArray()
	match action:
		"broadside_coast":
			h["coast"] = true
			h["plan_thrust"] = 0.0
			for sh_i in ships:
				var sh: Dictionary = sh_i
				sh["coast"] = true
				sh["plan_thrust"] = 0.0
				var tgt: Dictionary = g._target_of(sh)
				if tgt.is_empty():
					tgt = g._nearest_enemy(sh, true, false)
				if not tgt.is_empty():
					var to_e: float = (Vector2(tgt["pos"]) - Vector2(sh["pos"])).angle()
					var cur_f: float = float(sh.get("facing", 0.0))
					var p_opt: float = wrapf(to_e + PI * 0.5, -PI, PI)
					var s_opt: float = wrapf(to_e - PI * 0.5, -PI, PI)
					var best_f: float = p_opt if absf(wrapf(p_opt - cur_f, -PI, PI)) <= absf(wrapf(s_opt - cur_f, -PI, PI)) else s_opt
					sh["plan_facing"] = best_f
					if matched_form:
						h["plan_facing"] = best_f
				names.append(str(sh.get("name", "ship")))
			g._log("[color=#80f5d8]Waypoint trigger (Broadside & Coast): %s.[/color]" % ", ".join(names))
		"go_silent":
			for sh_i in ships:
				var sh: Dictionary = sh_i
				if not SilentRunningType.is_silent(sh):
					if SilentRunningType.go_silent(sh):
						names.append(str(sh.get("name", "ship")))
			if not names.is_empty():
				g._log("[color=#b090ff]Waypoint trigger (Go Silent): %s running silent.[/color]" % ", ".join(names))
		"roll_wedge":
			for sh_i in ships:
				var sh: Dictionary = sh_i
				var tgt: Dictionary = g._target_of(sh)
				if tgt.is_empty():
					tgt = g._nearest_enemy(sh, true, false)
				var side: String = "port"
				if not tgt.is_empty():
					var rel: float = wrapf((Vector2(tgt["pos"]) - Vector2(sh["pos"])).angle() - float(sh.get("facing", 0.0)), -PI, PI)
					side = "starboard" if rel >= 0.0 else "port"
				elif str(sh.get("wedge_target", "")) == "port":
					side = "starboard"
				g._order_wedge(sh, side)
				names.append(str(sh.get("name", "ship")))
			if not names.is_empty():
				g._log("[color=#80d8ff]Waypoint trigger (Roll Wedge): %s.[/color]" % ", ".join(names))
		"drop_cold_pods":
			var rolled_total: int = 0
			for sh_i in ships:
				var sh: Dictionary = sh_i
				if bool(sh.get("pod_layer", false)) and g.pod_ops != null and int(sh.get("pods_left", 0)) > 0:
					var rate: int = maxi(1, int(g.pod_ops.effective_roll_rate(sh)))
					var cnt: int = mini(rate, int(sh.get("pods_left", 0)))
					var mtype: String = str(g._selected_missile_type())
					var rolled: int = int(g.pod_ops.roll_pods_now(sh, {}, cnt, mtype, 0.0, 0, true))
					if rolled > 0:
						rolled_total += rolled
						names.append(str(sh.get("name", "ship")))
			if rolled_total > 0:
				g._log("[color=#ffe070]Waypoint trigger (Drop Cold Pods): %s deployed %d cold pod%s.[/color]" % [", ".join(names), rolled_total, "" if rolled_total == 1 else "s"])


# Your helms with a move order, as [helm, formation id or 0].
func _friendly_move_orders() -> Array:
	var out: Array = []
	for fid in g.formations:
		var form: Dictionary = g.formations[fid]
		var anchor: Dictionary = form["anchor"]
		var lead: Dictionary = g._ship(str(form.get("lead_id", "")))
		if anchor.has("dest") and not lead.is_empty() and not bool(g._is_hostile(lead)):
			out.append([anchor, fid])
	for s in g.friendlies:
		var sd: Dictionary = s
		if bool(sd["alive"]) and sd.has("dest") and not (g.formations as Dictionary).has(int(sd.get("formation_id", 0))):
			out.append([sd, 0])
	return out


# Build 261: Formation cohesion summary for tactical map badges and HUD readouts.
func _formation_cohesion(fid: int) -> Dictionary:
	var forms: Dictionary = g.formations
	if not forms.has(fid):
		return {"total": 0, "on_station": 0, "avg_gap": 0.0, "formed": false, "type": "none", "label": ""}
	var form: Dictionary = forms[fid]
	var members: Array = g._formation_members(form, g.ship_index)
	var total: int = members.size()
	if total == 0:
		return {"total": 0, "on_station": 0, "avg_gap": 0.0, "formed": false, "type": str(form.get("type", "none")), "label": ""}
	var on_station: int = 0
	var sum_gap: float = 0.0
	var drift: float = float(g.FORMATION_DRIFT)
	for m_i in members:
		var m: Dictionary = m_i
		var gap: float = _formation_gap(m)
		sum_gap += gap
		if gap <= drift:
			on_station += 1
	var ft: String = str(form.get("type", "none"))
	var short_tag: String = ft.to_upper()
	if ft == "wall":
		short_tag = "WALL"
	elif ft == "diamond":
		short_tag = "DIAMOND"
	elif ft == "abreast":
		short_tag = "ABREAST"
	elif ft == "ahead":
		short_tag = "COLUMN"
	var formed: bool = on_station == total
	var lbl: String = "%s · FORMED (%d/%d)" % [short_tag, on_station, total] if formed else "%s · FORMING %d/%d" % [short_tag, on_station, total]
	return {"total": total, "on_station": on_station, "avg_gap": sum_gap / float(total), "formed": formed, "type": ft, "label": lbl}


# How far each member is from its station, for the map ring and the cycle report.
func _formation_gap(s: Dictionary) -> float:
	var station: Variant = g._formation_station(s)
	if station == null:
		return 0.0
	return Vector2(s["pos"]).distance_to(Vector2(station))


# One log line per formation per cycle while anyone is still forming up, so you can see it working.
func _log_formation_status() -> void:
	for fid in g.formations:
		var members: Array = g._formation_members(g.formations[fid], g.ship_index)
		if members.size() < 2 or bool(g._is_hostile(members[0])):
			continue
		var parts: PackedStringArray = PackedStringArray()
		var anyone_out: bool = false
		for s in members:
			var sd: Dictionary = s
			if bool(sd.get("formation_settled", false)):
				parts.append("%s on station" % sd["name"])
			else:
				anyone_out = true
				parts.append("%s %d hexes off" % [sd["name"], roundi(_formation_gap(sd))])
		if anyone_out:
			var lead: Dictionary = g._formation_guide(members[0])
			g._log("[color=#9fd8ff]Formation on %s: %s.[/color]" % [lead.get("name", "?"), ", ".join(parts)])


func _leave_formation(s: Dictionary) -> void:
	var fid: int = int(s.get("formation_id", 0))
	s["formation_id"] = 0
	s["formation_settled"] = false
	if not (g.formations as Dictionary).has(fid):
		return
	var form: Dictionary = g.formations[fid]
	(form["members"] as Array).erase(str(s["id"]))
	var left: Array = g._formation_members(form, g.ship_index)
	if left.size() < 2:
		for other in left:
			(other as Dictionary)["formation_id"] = 0
		(g.formations as Dictionary).erase(fid)
	else:
		_plan_formation(fid, left, true)


# Decides where the formation sits and who takes which station (least total movement), then
# (re)builds its anchor. keep_course: carry the old anchor's heading and orders over (in flight).
func _plan_formation(fid: int, ships: Array, keep_course: bool) -> void:
	var form: Dictionary = g.formations[fid]
	var lead: Dictionary = {}
	for s in ships:
		var sd: Dictionary = s
		if str(sd["id"]) == str(form.get("lead_id", "")):
			lead = sd
	if lead.is_empty():
		lead = ships[0]
		form["lead_id"] = str(lead["id"])
	var old_anchor: Dictionary = form.get("anchor", {})
	if old_anchor.is_empty():
		keep_course = false
	var heading: float = float(old_anchor.get("facing", 0.0)) if keep_course else float(lead["facing"])
	var positions: Array = []
	var mean_vel: Vector2 = Vector2.ZERO
	for s in ships:
		var sd: Dictionary = s
		positions.append(Vector2(sd["pos"]))
		mean_vel += Vector2(sd["vel"])
	mean_vel /= float(ships.size())
	var moving: bool = mean_vel.length() > float(g.FORMATION_MOVING)
	var result: Dictionary = FormationPlannerType.plan(positions, str(form["type"]), float(form["spacing"]), heading, moving)
	var slot_of: Array = result["slot_of"]
	var ordered: Array = []
	ordered.resize(ships.size())
	for i in range(ships.size()):
		ordered[int(slot_of[i])] = str((ships[i] as Dictionary)["id"])
	form["members"] = ordered
	form["offsets"] = FormationPlannerType.slot_offsets(str(form["type"]), ships.size(), float(form["spacing"]))
	form["longest_move"] = float(result["longest"])
	# The anchor turns like the slowest-turning member and is held below the slowest ship's limits.
	var slow_turner: Dictionary = ships[0]
	var weakest_accel: float = INF
	for s in ships:
		var sd: Dictionary = s
		if float(g._pivot_rate_rad(sd, false)) < float(g._pivot_rate_rad(slow_turner, false)):
			slow_turner = sd
		weakest_accel = minf(weakest_accel, float(sd["max_accel"]) * float(g._remaining_impeller_fraction(sd)))
	var cap: float = _formation_speed_cap(ships)
	var anchor: Dictionary = {
		"id": "formation-%d" % fid, "name": "%s formation" % lead["name"], "alive": true, "_is_form_anchor": true,
		"pos": Vector2(result["anchor"]), "vel": mean_vel, "facing": heading,
		"slot_facing": heading,
		"plan_facing": float(lead["plan_facing"]), "plan_thrust": clampf(mean_vel.length() / maxf(0.001, cap), 0.0, 1.0),
		"coast": bool(lead.get("coast", false)),
		"max_speed": cap, "max_accel": maxf(0.001, weakest_accel * float(g.FORMATION_ACCEL_MARGIN)),
		"hull_max": int(slow_turner.get("hull_max", 180)),
		"data": slow_turner["data"], "damage_state": slow_turner.get("damage_state"), "grades": slow_turner.get("grades", {}),
	}
	if keep_course:
		anchor["slot_facing"] = float(old_anchor.get("slot_facing", heading))
		anchor["plan_facing"] = float(old_anchor.get("plan_facing", anchor["plan_facing"]))
		anchor["plan_thrust"] = float(old_anchor.get("plan_thrust", anchor["plan_thrust"]))
		anchor["coast"] = bool(old_anchor.get("coast", false))
		# A move order carries over too (a ship lost or the formation re-planned on the way).
		if old_anchor.has("dest"):
			anchor["dest"] = Vector2(old_anchor["dest"])
			anchor["dest_has_facing"] = bool(old_anchor.get("dest_has_facing", false))
			anchor["dest_facing"] = float(old_anchor.get("dest_facing", 0.0))
		if old_anchor.has("waypoints"):
			anchor["waypoints"] = _copy_waypoints(old_anchor["waypoints"] as Array)
	form["anchor"] = anchor
	for s in ships:
		(s as Dictionary)["formation_settled"] = false


# Forms these ships up. The flagship leads if it is among them, otherwise the first in fleet order.
func _form_up(ships: Array, type: String, spacing: float, quiet: bool = false) -> void:
	var side_of_first: bool = bool(g._is_hostile(ships[0])) if not ships.is_empty() else false
	var members: Array = []
	for s in ships:
		var sd: Dictionary = s
		if bool(sd["alive"]) and bool(g._is_hostile(sd)) == side_of_first:
			members.append(sd)
	# Re-forming exactly the same formation in flight keeps its course and orders.
	var old_anchor: Dictionary = {}
	var prev_group_num: int = 0
	if not members.is_empty():
		var shared: Dictionary = g._formation_of(members[0])
		var shared_members: Array = g._formation_members(shared, g.ship_index)
		var same: bool = not shared.is_empty() and shared_members.size() == members.size()
		var first_fid: int = int((members[0] as Dictionary).get("formation_id", 0))
		for s in members:
			if int((s as Dictionary).get("formation_id", 0)) != first_fid:
				same = false
		if same:
			old_anchor = shared.get("anchor", {})
			prev_group_num = int(shared.get("group_num", 0))
	for s in members:
		var sd: Dictionary = s
		_leave_formation(sd)
		# Joining (or leaving) a formation ends a ship's own move order: the formation moves as one.
		_clear_move_route(sd)
	if type == "none" or members.size() < 2:
		return
	members.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["slot"]) < int(b["slot"]))
	var flag: Dictionary = g._flagship()
	var lead: Dictionary = members[0]
	for s in members:
		var sd: Dictionary = s
		if str(sd["id"]) == str(flag.get("id", "")):
			lead = sd
	var fid: int = int(g.next_formation_id)
	g.next_formation_id = fid + 1
	for s in members:
		(s as Dictionary)["formation_id"] = fid
	var f_rec: Dictionary = {"type": type, "spacing": spacing, "members": [], "lead_id": str(lead["id"]), "anchor": old_anchor}
	if prev_group_num > 0:
		f_rec["group_num"] = prev_group_num
		(g.group_formations as Dictionary)[prev_group_num] = fid
		(g.group_formation_layouts as Dictionary)[prev_group_num] = {"type": type, "spacing": spacing}
	(g.formations as Dictionary)[fid] = f_rec
	_plan_formation(fid, members, not old_anchor.is_empty())
	if not quiet:
		g._log("[color=#9fd8ff]%s form %s, %d hexes apart, led by %s. Longest move %d hexes.[/color]" % [
			str(g._ship_names(members)), str(g._formation_name(type)).to_lower(), int(spacing), lead["name"], roundi(float((g.formations[fid] as Dictionary)["longest_move"]))])


func _formation_speed_cap(members: Array) -> float:
	var slowest: float = INF
	for s in members:
		slowest = minf(slowest, float((s as Dictionary)["max_speed"]))
	return slowest * float(g.FORMATION_SPEED_MARGIN)


# Build 124: Returns true if the active ship is in a multi-ship Control Group AND only a partial
# subset of that group is currently selected (so helm controls address the ship, not the parent fleet).
func _is_partial_group_selection() -> bool:
	var active: Dictionary = g._active_friendly()
	var aid: String = str(active.get("id", ""))
	if aid == "":
		return false
	var gn: int = ControlGroupsType.group_of(g.control_groups, aid)
	if gn <= 0:
		return false
	var alive: Dictionary = g._alive_map()
	var g_living: Array[String] = ControlGroupsType.living_members((g.control_groups as Dictionary).get(gn, []), alive)
	if g_living.size() < 2:
		return false
	var sel: Array[String] = _selected_friendly_keys()
	for sid in g_living:
		if not sel.has(sid):
			return true
	return false


# What takes helm and throttle orders for the selected ship: its Control Group's formation anchor
# when the whole group is selected, otherwise the ship itself.
func _helm_ship() -> Dictionary:
	var active: Dictionary = g._active_friendly()
	if _is_solo() or _is_partial_group_selection():
		return active
	var form: Dictionary = g._formation_of(active)
	if not form.is_empty() and not (form.get("anchor", {}) as Dictionary).is_empty():
		return form["anchor"]
	return active


# Build 82 / 124: true when one formation ship is picked on its own.
func _is_solo() -> bool:
	var lg: Array = g.launch_group
	var sp: String = str(g.solo_pick)
	return sp != "" and sp == str(g.selected_ship) and lg.size() == 1 and str(lg[0]) == sp \
		and not (g._formation_of(g._active_friendly()) as Dictionary).is_empty()


# Build 82 / 124: detaches a solo or partial-group selection before a manual helm/throttle order.
func _detach_solo() -> void:
	_detach_partial_group_selection()
	if not _is_solo():
		return
	var s: Dictionary = g._active_friendly()
	_leave_formation(s)
	_clear_move_route(s)
	g.solo_pick = ""
	g._log("[color=#9fd8ff]%s leaves its formation to act on its own. To rejoin, select it with the fleet and assign its Control Group.[/color]" % s["name"])


# The ships a group order (target, formation) applies to: the working selection, or the selected
# ship's whole formation when only one ship is selected.
func _order_group() -> Array:
	var ships: Array = []
	for key in g.launch_group:
		var s: Dictionary = g._ship(str(key))
		if not s.is_empty() and bool(s["alive"]) and not bool(g._is_hostile(s)):
			ships.append(s)
	if ships.is_empty():
		ships = [g._active_friendly()]
	if ships.size() == 1 and not (g._formation_of(ships[0]) as Dictionary).is_empty():
		ships = g._formation_members(g._formation_of(ships[0]), g.ship_index)
	return ships


# Targets an enemy. whole_fleet (Cmd/Ctrl/Shift-click) sets the fleet target and clears group
# targets; a plain click gives it to the selected ship, group or formation.
func _assign_target(e: Dictionary, whole_fleet: bool) -> void:
	if e.is_empty() or not bool(g._is_hostile(e)):
		return
	var group: Array = _order_group()
	var living_fr: Array = g._living(g.friendlies)
	if whole_fleet or group.size() >= living_fr.size():
		g.player_target_id = str(e["id"])
		for s in g.friendlies:
			(s as Dictionary).erase("order_target_id")
		g._log("Fleet target: %s (every ship)." % str(g._shown_name(e)))
		return
	for s in group:
		(s as Dictionary)["order_target_id"] = str(e["id"])
	g._log("%s now target %s. Cmd/Ctrl-click an enemy to give the whole fleet one target." % [str(g._ship_names(group)), str(g._shown_name(e))])
	var ack_t: Dictionary = g._active_friendly()
	if not ack_t.is_empty() and bool(ack_t.get("alive", false)):
		g._chatter_emit("order_ack", ack_t, {"detail": "targeting %s" % str(g._shown_name(e))})


func _on_formation_selected(index: int) -> void:
	var ftypes: Array = g.FORMATION_TYPES
	if str(g.state) != "plan" or index < 0 or index >= ftypes.size():
		return
	var type: String = str((ftypes[index] as Array)[0])
	var active: Dictionary = g._active_friendly()
	var ships: Array = []
	if type == "none":
		ships = g._posture_ships()
		for s in ships:
			var sd: Dictionary = s
			var cur_f: Dictionary = g._formation_of(sd)
			if not cur_f.is_empty():
				var cur_gn: int = int(cur_f.get("group_num", 0))
				if cur_gn > 0:
					(g.group_formation_layouts as Dictionary).erase(cur_gn)
				g._log("%s leaves its formation." % sd["name"])
			_leave_formation(sd)
	else:
		if (g.launch_group as Array).size() > 1:
			ships = g._posture_ships()
		elif not (g._formation_of(active) as Dictionary).is_empty():
			ships = g._formation_members(g._formation_of(active), g.ship_index)
		else:
			ships = g._living(g.friendlies)
		if ships.size() < 2:
			g._log("A formation needs at least two ships.")
		else:
			_form_up(ships, type, float((g.formation_spacing_spin as SpinBox).value))
	g._update_status()
	g.queue_redraw()


func _on_formation_spacing_changed(v: float) -> void:
	var active: Dictionary = g._active_friendly()
	var form: Dictionary = g._formation_of(active)
	if form.is_empty() or str(g.state) != "plan":
		return
	form["spacing"] = v
	var gn: int = int(form.get("group_num", 0))
	if gn > 0:
		(g.group_formation_layouts as Dictionary)[gn] = {"type": str(form.get("type", "abreast")), "spacing": v}
	# New spacing, new stations: re-plan so the change costs the least movement.
	var fid: int = int(active["formation_id"])
	_plan_formation(fid, g._formation_members(form, g.ship_index), true)
	g.queue_redraw()


func _formation_type_label(ft: String) -> String:
	for entry in (g.FORMATION_TYPES as Array):
		if str((entry as Array)[0]) == ft:
			return str((entry as Array)[1])
	return ft.capitalize()


func _refresh_formation_presets_menu(btn: MenuButton, is_place: bool) -> void:
	if btn == null:
		return
	var pop: PopupMenu = btn.get_popup()
	pop.clear()
	var presets: Array = GameSettingsType.formation_presets()
	for i in range(presets.size()):
		var p: Dictionary = presets[i]
		var tag: String = "" if bool(p.get("builtin", false)) else "★ "
		pop.add_item("%s%s  (%s · %d hx)" % [
			tag, str(p.get("name", "Preset")), _formation_type_label(str(p.get("type", "abreast"))), roundi(float(p.get("spacing", 10.0)))
		], i)
	if not is_place:
		pop.add_separator()
		pop.add_item("+ Save Current as Preset", 1000)


func _on_formation_preset_picked(id: int, is_place: bool) -> void:
	var presets: Array = GameSettingsType.formation_presets()
	var ftypes: Array = g.FORMATION_TYPES
	if id == 1000:
		var idx: int = (g.formation_option as OptionButton).selected
		if idx <= 0 or idx >= ftypes.size():
			g._log("Select a formation first before saving it as a preset.")
			return
		var ft: String = str((ftypes[idx] as Array)[0])
		var sp: float = float((g.formation_spacing_spin as SpinBox).value)
		var nm: String = "%s %dhx" % [_formation_type_label(ft), roundi(sp)]
		GameSettingsType.add_formation_preset(nm, ft, sp)
		g._log("Saved formation preset: %s." % nm)
		return
	if id < 0 or id >= presets.size():
		return
	var p: Dictionary = presets[id]
	_apply_formation_preset(str(p.get("type", "abreast")), float(p.get("spacing", 10.0)), str(p.get("name", "Preset")), is_place)


func _apply_formation_preset(form_type: String, spacing: float, label: String, is_place: bool) -> void:
	var ftypes: Array = g.FORMATION_TYPES
	var type_idx: int = -1
	for i in range(1, ftypes.size()):
		if str((ftypes[i] as Array)[0]) == form_type:
			type_idx = i
			break
	if type_idx < 0:
		return
	if is_place:
		(g.place_formation_option as OptionButton).select(type_idx - 1)
		var ps: SpinBox = g.place_spacing_spin
		ps.value = clampf(spacing, ps.min_value, ps.max_value)
		g._on_place_form_pressed()
		g._log("Applied formation preset: %s." % label)
		return
	if str(g.state) != "plan":
		return
	var fs: SpinBox = g.formation_spacing_spin
	fs.set_value_no_signal(clampf(spacing, fs.min_value, fs.max_value))
	(g.formation_option as OptionButton).select(type_idx)
	_on_formation_selected(type_idx)
	g._log("Applied formation preset: %s (%s · %d hx)." % [label, _formation_type_label(form_type), roundi(spacing)])
