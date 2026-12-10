# Build 124: Unified Tactical Fleets = Control Groups & Battle Map Selection Rules.
# Pure simulation logic with zero SceneTree/Control dependencies (100% headlessly testable).
#
# Core invariant:
#   - Every living friendly ship belongs to AT MOST ONE Control Group (1..9), or 0 (Independent).
#   - Assigning ships to Group N automatically transfers them out of any previous group so two
#     tactical fleets can NEVER share a ship or fight over a parent formation anchor.
#   - Issuing a move order to a partial subset of a Control Group cleanly detaches those ships
#     instead of hijacking the parent fleet's anchor or causing ships to turn back.
class_name ControlGroups
extends RefCounted

const MIN_GROUP := 1
const MAX_GROUP := 9


# Living members of a group, in stored order, without duplicates. alive maps ship key -> bool.
static func living_members(members: Array, alive: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for key in members:
		var sid := str(key)
		if sid != "" and bool(alive.get(sid, false)) and not result.has(sid):
			result.append(sid)
	return result


# Group number for a number-row keycode: 1 to 9, or 0 for any other key.
static func digit_for_keycode(keycode: int) -> int:
	if keycode >= KEY_1 and keycode <= KEY_9:
		return keycode - KEY_0
	return 0


# Returns the Control Group number (1..9) owning ship_id, or 0 if Independent.
static func group_of(groups: Dictionary, ship_id: String) -> int:
	if ship_id == "":
		return 0
	var nums: Array = groups.keys()
	nums.sort()
	for raw_n in nums:
		var n := int(raw_n)
		if n < MIN_GROUP or n > MAX_GROUP:
			continue
		var mem: Array = groups.get(raw_n, [])
		for raw_k in mem:
			if str(raw_k) == ship_id:
				return n
	return 0


# Display name for a Tactical Fleet / Control Group.
static func fleet_label(names: Dictionary, group_num: int) -> String:
	var custom := str(names.get(group_num, "")).strip_edges()
	if custom != "":
		return custom
	return "Fleet %d" % group_num


# Assigns ship_ids exclusively to group_num (1..9), removing them from any prior group so
# no ship ever belongs to two tactical fleets at once. Mutates groups/leads/names in place
# and returns a reconciliation report for formation updates.
static func assign_exclusive(
	groups: Dictionary,
	leads: Dictionary,
	names: Dictionary,
	group_num: int,
	ship_ids: Array,
	alive: Dictionary,
	preferred_lead: String = "",
	fleet_name: String = ""
) -> Dictionary:
	var n := clampi(group_num, MIN_GROUP, MAX_GROUP)
	var clean_ids: Array[String] = living_members(ship_ids, alive)
	if clean_ids.is_empty():
		var empty_m: Array[String] = []
		var empty_g: Array[int] = []
		return {
			"ok": false,
			"group_num": n,
			"members": empty_m,
			"lead": "",
			"affected_groups": empty_g,
			"emptied_groups": empty_g,
			"removed_from_target": empty_m,
		}
	var assigned_set: Dictionary = {}
	for sid in clean_ids:
		assigned_set[sid] = true

	var affected_map: Dictionary = {}
	var emptied_groups: Array[int] = []
	var removed_from_target: Array[String] = []

	# Track ships previously in target group_num that are no longer part of it.
	if groups.has(n):
		var old_target: Array = groups[n]
		for raw_k in old_target:
			var old_k := str(raw_k)
			if not assigned_set.has(old_k):
				removed_from_target.append(old_k)

	# Strip assigned ships from every other group (1..9).
	var existing_keys: Array = groups.keys()
	existing_keys.sort()
	for raw_other in existing_keys:
		var other_n := int(raw_other)
		if other_n == n:
			continue
		var old_list: Array = groups[raw_other]
		var kept: Array[String] = []
		var changed := false
		for raw_k in old_list:
			var sid := str(raw_k)
			if assigned_set.has(sid):
				changed = true
			elif bool(alive.get(sid, false)) and not kept.has(sid):
				kept.append(sid)
		if not changed:
			continue
		affected_map[other_n] = true
		if kept.is_empty():
			groups.erase(raw_other)
			leads.erase(raw_other)
			names.erase(raw_other)
			emptied_groups.append(other_n)
		else:
			groups[raw_other] = kept
			var other_lead := str(leads.get(raw_other, ""))
			if not kept.has(other_lead):
				leads[raw_other] = kept[0]

	groups[n] = clean_ids
	var cur_lead := str(leads.get(n, ""))
	var next_lead := ""
	if preferred_lead != "" and clean_ids.has(preferred_lead):
		next_lead = preferred_lead
	elif cur_lead != "" and clean_ids.has(cur_lead):
		next_lead = cur_lead
	else:
		next_lead = clean_ids[0]
	leads[n] = next_lead

	var clean_name := fleet_name.strip_edges()
	if clean_name != "":
		names[n] = clean_name

	var affected_groups: Array[int] = []
	for raw_a in affected_map.keys():
		affected_groups.append(int(raw_a))
	affected_groups.sort()
	emptied_groups.sort()

	return {
		"ok": true,
		"group_num": n,
		"members": clean_ids,
		"lead": next_lead,
		"affected_groups": affected_groups,
		"emptied_groups": emptied_groups,
		"removed_from_target": removed_from_target,
	}


# Cleanly removes ship_ids from whichever Control Groups they belong to (making them Independent).
static func detach_ships(
	groups: Dictionary,
	leads: Dictionary,
	names: Dictionary,
	ship_ids: Array,
	alive: Dictionary
) -> Dictionary:
	var detach_set: Dictionary = {}
	for raw_k in ship_ids:
		var sid := str(raw_k)
		if sid != "":
			detach_set[sid] = true
	var detached: Array[String] = []
	var affected_groups: Array[int] = []
	var emptied_groups: Array[int] = []

	var existing_keys: Array = groups.keys()
	existing_keys.sort()
	for raw_n in existing_keys:
		var n := int(raw_n)
		var old_list: Array = groups[raw_n]
		var kept: Array[String] = []
		var removed_here := false
		for raw_k in old_list:
			var sid := str(raw_k)
			if detach_set.has(sid):
				removed_here = true
				if not detached.has(sid):
					detached.append(sid)
			elif bool(alive.get(sid, false)) and not kept.has(sid):
				kept.append(sid)
		if not removed_here:
			continue
		affected_groups.append(n)
		if kept.is_empty():
			groups.erase(raw_n)
			leads.erase(raw_n)
			names.erase(raw_n)
			emptied_groups.append(n)
		else:
			groups[raw_n] = kept
			var lead_id := str(leads.get(raw_n, ""))
			if not kept.has(lead_id):
				leads[raw_n] = kept[0]

	return {
		"detached": detached,
		"affected_groups": affected_groups,
		"emptied_groups": emptied_groups,
	}


# Clears a Control Group completely and returns its former ship IDs.
static func clear_group(groups: Dictionary, leads: Dictionary, names: Dictionary, group_num: int) -> Array[String]:
	var former: Array[String] = []
	if groups.has(group_num):
		for raw_k in (groups[group_num] as Array):
			var sid := str(raw_k)
			if sid != "" and not former.has(sid):
				former.append(sid)
		groups.erase(group_num)
	leads.erase(group_num)
	names.erase(group_num)
	return former


# Keeps leads valid after ships are destroyed or withdrawn. Returns groups whose lead changed or
# that have no living ships remaining.
static func prune_dead(groups: Dictionary, leads: Dictionary, alive: Dictionary) -> Array[int]:
	var changed: Array[int] = []
	var nums: Array = groups.keys()
	nums.sort()
	for raw_n in nums:
		var n := int(raw_n)
		var living := living_members(groups[raw_n], alive)
		if living.is_empty():
			if leads.has(raw_n):
				leads.erase(raw_n)
				changed.append(n)
			continue
		var cur_lead := str(leads.get(raw_n, ""))
		if not living.has(cur_lead):
			leads[raw_n] = living[0]
			changed.append(n)
	return changed


# Partitions a working selection before a move/helm order is issued:
#   - whole_groups: Control Groups where EVERY living member is selected -> order moves that group's anchor.
#   - partial_detaches: ships that are only a PARTIAL subset of a larger group -> must detach cleanly so
#     they NEVER hijack the parent group's anchor or get pulled back by its formation!
#   - independent: living selected ships not in any multi-ship group.
static func selection_partition(groups: Dictionary, selected_ids: Array, alive: Dictionary) -> Dictionary:
	var sel := living_members(selected_ids, alive)
	var sel_set: Dictionary = {}
	for sid in sel:
		sel_set[sid] = true

	var by_group: Dictionary = {}
	var independent: Array[String] = []
	for sid in sel:
		var gn := group_of(groups, sid)
		if gn <= 0:
			independent.append(sid)
		else:
			if not by_group.has(gn):
				by_group[gn] = []
			(by_group[gn] as Array).append(sid)

	var whole_groups: Array[int] = []
	var partial_detaches: Array[String] = []
	var gkeys: Array = by_group.keys()
	gkeys.sort()
	for raw_gn in gkeys:
		var gn := int(raw_gn)
		var picked_in_g: Array = by_group[raw_gn]
		var all_living_in_g := living_members(groups.get(gn, []), alive)
		if all_living_in_g.size() <= 1:
			# Solo 1-ship group behaves cleanly as its own single helm without needing detachment.
			whole_groups.append(gn)
		elif picked_in_g.size() >= all_living_in_g.size():
			whole_groups.append(gn)
		else:
			for raw_sid in picked_in_g:
				var sid := str(raw_sid)
				if not partial_detaches.has(sid):
					partial_detaches.append(sid)

	return {
		"whole_groups": whole_groups,
		"partial_detaches": partial_detaches,
		"independent": independent,
	}


# Pure battle-map / roster click selection resolver:
#   mode == "single": plain left-click -> selects just ship_id.
#   mode == "group":  double-click -> selects all living members of ship's Control Group.
#   mode == "toggle": Cmd/Ctrl + left-click -> adds ship_id if absent, removes if already selected
#                     (keeping the ship if it is the sole selected ship).
#   mode == "remove": Alt + left-click -> removes ship_id from current selection.
static func apply_selection_click(
	current: Array,
	current_focus: String,
	ship_id: String,
	mode: String,
	alive: Dictionary,
	group_members: Array = []
) -> Dictionary:
	if ship_id == "" or not bool(alive.get(ship_id, false)):
		var kept_cur := living_members(current, alive)
		return {"selection": kept_cur, "focus": current_focus, "changed": false, "action": "none"}

	var cur := living_members(current, alive)
	if cur.is_empty() and current_focus != "" and bool(alive.get(current_focus, false)):
		cur.append(current_focus)

	if mode == "group":
		var grp := living_members(group_members, alive)
		if grp.is_empty():
			grp = [ship_id]
		elif not grp.has(ship_id):
			grp.insert(0, ship_id)
		return {"selection": grp, "focus": ship_id, "changed": true, "action": "group"}

	if mode == "toggle":
		if cur.has(ship_id):
			if cur.size() <= 1:
				return {"selection": cur, "focus": ship_id, "changed": false, "action": "kept_last"}
			cur.erase(ship_id)
			var next_focus := current_focus if cur.has(current_focus) else cur[0]
			return {"selection": cur, "focus": next_focus, "changed": true, "action": "removed"}
		cur.append(ship_id)
		var focus_out := current_focus if (current_focus != "" and cur.has(current_focus)) else ship_id
		return {"selection": cur, "focus": focus_out, "changed": true, "action": "added"}

	if mode == "remove":
		if not cur.has(ship_id):
			return {"selection": cur, "focus": current_focus, "changed": false, "action": "not_in_selection"}
		if cur.size() <= 1:
			# Removing the sole ship clears multi-selection cleanly back to empty (focus stays for inspection).
			var empty_sel: Array[String] = []
			return {"selection": empty_sel, "focus": current_focus, "changed": true, "action": "cleared"}
		cur.erase(ship_id)
		var next_f := current_focus if cur.has(current_focus) else cur[0]
		return {"selection": cur, "focus": next_f, "changed": true, "action": "removed"}

	# Default: "single"
	var single_sel: Array[String] = [ship_id]
	return {"selection": single_sel, "focus": ship_id, "changed": true, "action": "single"}


# Pure marquee box selection resolver (never auto-expands into unselected ships):
#   mode == "replace": plain drag -> selects only boxed_ids.
#   mode == "add":     Cmd/Ctrl/Shift + drag -> adds boxed_ids to current selection.
#   mode == "remove":  Alt + drag -> removes boxed_ids from current selection.
static func apply_box_selection(
	current: Array,
	current_focus: String,
	boxed_ids: Array,
	mode: String,
	alive: Dictionary
) -> Dictionary:
	var cur := living_members(current, alive)
	var boxed := living_members(boxed_ids, alive)

	if mode == "remove":
		if boxed.is_empty():
			return {"selection": cur, "focus": current_focus, "changed": false, "action": "empty"}
		var out_rem: Array[String] = []
		var removed_any := false
		for sid in cur:
			if boxed.has(sid):
				removed_any = true
			else:
				out_rem.append(sid)
		var focus_rem := current_focus
		if not out_rem.is_empty() and not out_rem.has(focus_rem):
			focus_rem = out_rem[0]
		return {"selection": out_rem, "focus": focus_rem, "changed": removed_any, "action": "removed" if removed_any else "unchanged"}

	if mode == "add":
		if boxed.is_empty():
			return {"selection": cur, "focus": current_focus, "changed": false, "action": "empty"}
		var out_add: Array[String] = []
		out_add.assign(cur)
		var added_any := false
		for sid in boxed:
			if not out_add.has(sid):
				out_add.append(sid)
				added_any = true
		var focus_add := current_focus if (current_focus != "" and out_add.has(current_focus)) else out_add[0]
		return {"selection": out_add, "focus": focus_add, "changed": added_any, "action": "added" if added_any else "unchanged"}

	# Default: "replace"
	if boxed.is_empty():
		var empty_box: Array[String] = []
		return {"selection": empty_box, "focus": current_focus, "changed": not cur.is_empty(), "action": "empty"}
	var focus_rep := current_focus if boxed.has(current_focus) else boxed[0]
	return {"selection": boxed, "focus": focus_rep, "changed": true, "action": "replaced"}


# JSON-safe serialization of Control Group state.
static func to_dict(groups: Dictionary, leads: Dictionary, names: Dictionary) -> Dictionary:
	var g_out: Dictionary = {}
	var l_out: Dictionary = {}
	var n_out: Dictionary = {}
	for raw_n in groups.keys():
		var n := clampi(int(raw_n), MIN_GROUP, MAX_GROUP)
		var arr: Array = []
		for raw_k in (groups[raw_n] as Array):
			var sid := str(raw_k)
			if sid != "" and not arr.has(sid):
				arr.append(sid)
		if not arr.is_empty():
			g_out[str(n)] = arr
			if leads.has(raw_n):
				l_out[str(n)] = str(leads[raw_n])
			if names.has(raw_n) and str(names[raw_n]).strip_edges() != "":
				n_out[str(n)] = str(names[raw_n]).strip_edges()
	return {"groups": g_out, "leads": l_out, "names": n_out}


# Validated deserialization enforcing exclusive membership and valid 1..9 group keys.
static func from_dict(data: Dictionary) -> Dictionary:
	var groups: Dictionary = {}
	var leads: Dictionary = {}
	var names: Dictionary = {}
	var claimed: Dictionary = {}
	var raw_groups = data.get("groups", {})
	var raw_leads = data.get("leads", {})
	var raw_names = data.get("names", {})
	if typeof(raw_groups) == TYPE_DICTIONARY:
		var rg: Dictionary = raw_groups
		for n in range(MIN_GROUP, MAX_GROUP + 1):
			var k_str := str(n)
			var val = rg.get(k_str, rg.get(n, null))
			if typeof(val) != TYPE_ARRAY:
				continue
			var clean: Array[String] = []
			for raw_id in (val as Array):
				var sid := str(raw_id)
				if sid != "" and not claimed.has(sid):
					claimed[sid] = true
					clean.append(sid)
			if clean.is_empty():
				continue
			groups[n] = clean
			var lead_id := ""
			if typeof(raw_leads) == TYPE_DICTIONARY:
				var rl: Dictionary = raw_leads
				lead_id = str(rl.get(k_str, rl.get(n, "")))
			leads[n] = lead_id if clean.has(lead_id) else clean[0]
			if typeof(raw_names) == TYPE_DICTIONARY:
				var rn: Dictionary = raw_names
				var nm := str(rn.get(k_str, rn.get(n, ""))).strip_edges()
				if nm != "":
					names[n] = nm
	return {"groups": groups, "leads": leads, "names": names}
