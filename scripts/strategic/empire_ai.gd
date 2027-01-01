# Build 189: Goal-Driven Major-Empire 4X Strategic AI.
# Pure RefCounted module — zero SceneTree/Control dependencies.
class_name EmpireAi
extends RefCounted

const PatrolOpsType = preload("res://scripts/strategic/patrol_ops.gd")
const ConquestSystemType = preload("res://scripts/strategic/conquest_system.gd")
const FrontierOpsType = preload("res://scripts/strategic/frontier_ops.gd")
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const BuShipsType = preload("res://scripts/strategic/buships_system.gd")


static func _hostile_power_in(state, fid: String, sid: String) -> float:
	var tot: float = 0.0
	for oflt_item in state.fleets_in_system(sid):
		var ofd: Dictionary = oflt_item
		var ofac: String = str(ofd.get("faction", ""))
		if ofac == fid:
			continue
		if bool(state.is_hostile_in_system(fid, ofac, sid)):
			tot += float(state.fleet_power(ofd))
	return tot


static func _friendly_committed_power(state, fid: String, target_sid: String, exclude_flt_id: String) -> float:
	var tot: float = 0.0
	for f_k in state.fleets.keys():
		var f_id: String = str(f_k)
		if f_id == exclude_flt_id:
			continue
		var f_d: Dictionary = state.fleets[f_k]
		if str(f_d.get("faction", "")) != fid:
			continue
		var ships_arr: Array = f_d.get("ships", []) as Array
		if ships_arr.is_empty():
			continue
		var tr_to: String = str(f_d.get("transit_to", ""))
		var rt: Array = f_d.get("route", []) as Array
		var dest_sid: String = ""
		if not rt.is_empty():
			dest_sid = str(rt[rt.size() - 1])
		elif tr_to != "":
			dest_sid = tr_to
		else:
			dest_sid = str(f_d.get("system_id", ""))
		if dest_sid == target_sid:
			tot += float(state.fleet_power(f_d))
	return tot


static func _borders_faction(state, sid: String, fid: String) -> bool:
	for nb_item in state.neighbors_of(sid):
		var nb: Dictionary = nb_item
		var to_sid: String = str(nb.get("to", ""))
		if state.systems.has(to_sid) and str((state.systems[to_sid] as Dictionary).get("owner", "")) == fid:
			return true
	return false


static func _bfs_hops(state, start_sid: String, max_hops: int) -> Dictionary:
	var hop_map: Dictionary = {start_sid: 0}
	var queue: Array = [start_sid]
	while not queue.is_empty():
		var head: String = str(queue.pop_front())
		var depth: int = int(hop_map[head])
		if depth >= max_hops:
			continue
		for nb_i in state.neighbors_of(head):
			var nb: Dictionary = nb_i
			var nxt: String = str(nb.get("to", ""))
			if nxt != "" and state.systems.has(nxt) and not hop_map.has(nxt):
				hop_map[nxt] = depth + 1
				queue.append(nxt)
	return hop_map


# Packet 01 (Build 394): Allow oversized AI shipyard guard fleets to split off a mobile strike wing
# during wartime or when a nearby friendly system is besieged or blockaded.
static func maybe_sortie_guard_fleet(state, flt: Dictionary) -> bool:
	if state == null or flt.is_empty():
		return false
	if str(flt.get("role", "patrol")) != "guard":
		return false
	var fid: String = str(flt.get("faction", ""))
	if fid == "" or fid == "pirates" or fid == "solarian" or fid == str(state.player_faction):
		return false
	var cur_s: String = str(flt.get("system_id", ""))
	if cur_s == "" or not state.systems.has(cur_s):
		return false
	var ships_arr: Array = flt.get("ships", []) as Array
	if ships_arr.size() < 4:
		return false
	var at_war: bool = false
	for wf_k in state.PLAYABLE_FACTIONS:
		var wf_s: String = str(wf_k)
		if wf_s != fid and state.empires.has(wf_s) and bool(state.is_hostile(fid, wf_s)):
			at_war = true
			break
	var hops_map: Dictionary = _bfs_hops(state, cur_s, 2)
	var nearby_crisis: bool = false
	var adj_crisis: bool = false
	for h_sid_raw in hops_map.keys():
		var h_sid: String = str(h_sid_raw)
		if not state.systems.has(h_sid):
			continue
		var h_sys: Dictionary = state.systems[h_sid] as Dictionary
		if str(h_sys.get("owner", "")) != fid:
			continue
		var has_siege: bool = not (h_sys.get("siege", {}) as Dictionary).is_empty()
		var has_blk: bool = str(h_sys.get("blockaded_by", "")) != ""
		if has_siege or has_blk:
			nearby_crisis = true
			if int(hops_map[h_sid]) <= 1:
				adj_crisis = true
				break
	var min_split: int = 4 if adj_crisis else 6
	if ships_arr.size() < min_split:
		return false
	if not at_war and not nearby_crisis:
		return false
	var garrison_keep: int = 3
	var strike_ships: Array = ships_arr.slice(garrison_keep)
	if strike_ships.is_empty():
		return false
	flt["ships"] = ships_arr.slice(0, garrison_keep)
	var sys_name: String = str((state.systems[cur_s] as Dictionary).get("name", cur_s))
	var wing: Dictionary = state._create_fleet(fid, "%s Strike Wing" % sys_name, cur_s, "patrol", strike_ships)
	wing["ai_wait"] = 3.0
	flt["ai_wait"] = 25.0
	state.invalidate_fleet_cache()
	return true


static func pick_major_fleet_move(state, flt: Dictionary) -> bool:
	if state == null or flt.is_empty():
		return false
	var fid: String = str(flt.get("faction", ""))
	if fid == "" or fid == "pirates" or fid == str(state.player_faction):
		return false
	if str(flt.get("role", "patrol")) == "guard":
		return false
	var flt_id: String = str(flt.get("id", ""))
	var cur_s: String = str(flt.get("system_id", ""))
	if flt_id == "" or cur_s == "" or not state.systems.has(cur_s):
		return false
	if PatrolOpsType._fleet_departure_blocker(flt) != "":
		flt["ai_wait"] = 12.0
		return true

	var emp: Dictionary = state.empires.get(fid, {}) as Dictionary
	var our_pwr: float = maxf(1.0, float(state.fleet_power(flt)))
	var cur_sys: Dictionary = state.systems[cur_s] as Dictionary

	# Priority 1: Supply-Aware Repair, Rearm & Emergency Turnaround (Build 256)
	var ready: Dictionary = PatrolOpsType.fleet_readiness_pct(flt)
	var h_pct: float = float(ready.get("hull", 100.0))
	var a_pct: float = float(ready.get("ammo", 100.0))
	var min_pct: float = float(ready.get("min", 100.0))
	var sup_i: Dictionary = BuLogType.evaluate_fleet_supply_line(state, flt)
	var sup_status: String = str(sup_i.get("status", "depot"))
	var flt_readiness: float = float(flt.get("readiness", 100.0))
	var at_war_now: bool = false
	for wf_k in state.PLAYABLE_FACTIONS:
		var wf_s: String = str(wf_k)
		if wf_s != fid and state.empires.has(wf_s) and bool(state.is_hostile(fid, wf_s)):
			at_war_now = true
			break
	if bool(state.is_system_friendly_port(fid, cur_s)) and min_pct < 88.0:
		if at_war_now and not bool(flt.get("emergency_turnaround", false)) and int(emp.get("spares", 0)) >= 80 and min_pct < 76.0:
			BuShipsType.toggle_emergency_turnaround(state, flt)
		flt["ai_wait"] = 14.0
		return true
	var supply_crisis: bool = (sup_status == "cut_off") or (sup_status == "strained" and flt_readiness < 72.0)
	if h_pct < 62.0 or a_pct < 45.0 or supply_crisis:
		var need_yard: bool = (h_pct < 62.0)
		var port_sid: String = PatrolOpsType.find_nearest_friendly_port(state, fid, cur_s, need_yard)
		if port_sid != "" and port_sid != cur_s:
			if state.order_fleet_move(flt_id, port_sid):
				flt["ai_wait"] = 12.0
				return true

	# Priority 1.5: Execute Assigned Frontier Claim & Guard Active Claim Station (Build 317)
	var claim_tgt: String = str(flt.get("ai_claim_target", ""))
	if claim_tgt != "":
		if cur_s == claim_tgt:
			var chk_c: Dictionary = FrontierOpsType.can_start_claim_station(state, fid, cur_s)
			flt.erase("ai_claim_target")
			if bool(chk_c.get("ok", false)):
				FrontierOpsType.start_claim_station(state, fid, cur_s)
				flt["ai_wait"] = 12.0
				return true
		elif state.systems.has(claim_tgt) and str((state.systems[claim_tgt] as Dictionary).get("owner", "")) == "" and not state.claim_projects.has(claim_tgt) and not bool((state.systems[claim_tgt] as Dictionary).get("pirate_base_alive", false)):
			if state.order_fleet_move(flt_id, claim_tgt):
				flt["ai_wait"] = 12.0
				return true
			flt.erase("ai_claim_target")
		else:
			flt.erase("ai_claim_target")
	if state.claim_projects.has(cur_s):
		var cp_here: Dictionary = state.claim_projects[cur_s] as Dictionary
		if str(cp_here.get("faction", "")) == fid and _friendly_committed_power(state, fid, cur_s, flt_id) < 40.0:
			flt["ai_wait"] = 12.0
			return true

	# Priority 2: Finish In-System Siege / Pirate Base Assault
	var cur_enemy_pwr: float = _hostile_power_in(state, fid, cur_s)
	if cur_enemy_pwr <= 0.01:
		var cur_owner: String = str(cur_sys.get("owner", ""))
		var cur_sg: Dictionary = cur_sys.get("siege", {}) as Dictionary
		if not cur_sg.is_empty() and str(cur_sg.get("attacker", "")) == fid:
			flt["ai_wait"] = 14.0
			return true
		if cur_owner != "" and cur_owner != fid and bool(state.is_hostile(fid, cur_owner)):
			var s_chk: Dictionary = ConquestSystemType.can_start_siege(state, fid, cur_s)
			if bool(s_chk.get("ok", false)):
				ConquestSystemType.start_siege(state, fid, cur_s)
				flt["ai_wait"] = 14.0
				return true
		if bool(cur_sys.get("pirate_base_alive", false)) and our_pwr >= 165.0 and (bool(cur_sys.get("den_discovered", false)) or float(state.day_float) >= 540.0):
			cur_sys["den_discovered"] = true
			for sh_item in (flt.get("ships", []) as Array):
				var sh_d: Dictionary = sh_item
				if bool(sh_d.get("mothballed", false)):
					continue
				sh_d["hull_pct"] = maxf(60.0, float(sh_d.get("hull_pct", 100.0)) - 6.0)
				sh_d["mag_pct"] = maxf(25.0, float(sh_d.get("mag_pct", 100.0)) - 12.0)
			FrontierOpsType.resolve_pirate_base_destroyed(state, cur_s, fid)
			var fshort: String = str((state.FACTION_DEFS.get(fid, {}) as Dictionary).get("short", fid))
			state.add_log("GALACTIC INTEL: %s warships stormed and destroyed the Corsair Pirate Base in %s!" % [fshort, str(cur_sys.get("name", cur_s))], "info")
			flt["ai_wait"] = 14.0
			return true

	# Priority 3: Homeland & Besieged System Defense
	var cap_sid: String = str(emp.get("capital", ""))
	var best_def: String = ""
	var best_def_score: float = -9999.0
	for sid_k in state.systems.keys():
		var sid: String = str(sid_k)
		var s: Dictionary = state.systems[sid] as Dictionary
		if str(s.get("owner", "")) != fid:
			continue
		var sg_d: Dictionary = s.get("siege", {}) as Dictionary
		var has_siege: bool = not sg_d.is_empty()
		var epwr: float = _hostile_power_in(state, fid, sid)
		if not has_siege and epwr <= 0.01:
			continue
		var hops: int = 0
		if sid != cur_s:
			var spath: Array = state.shortest_path(cur_s, sid, fid)
			if spath.is_empty():
				continue
			hops = spath.size()
		var combined_def: float = our_pwr + _friendly_committed_power(state, fid, sid, flt_id)
		var is_cap: bool = (sid == cap_sid)
		if not is_cap and combined_def < epwr * 0.68:
			continue
		var is_blockaded_depot: bool = (int(s.get("depot_level", 0)) > 0 and str(s.get("blockaded_by", "")) != "")
		var d_score: float = (85.0 if is_cap else 0.0) + (60.0 if has_siege else 0.0) + (45.0 if bool(s.get("shipyard", false)) else 0.0) + (28.0 if is_blockaded_depot else 0.0) + 35.0 - float(hops) * 8.0
		if d_score > best_def_score:
			best_def_score = d_score
			best_def = sid
	if best_def != "":
		if best_def == cur_s:
			flt["ai_wait"] = 8.0
			return true
		if state.order_fleet_move(flt_id, best_def):
			flt["ai_wait"] = float(state.rng.randf_range(8.0, 14.0))
			return true

	# Priority 4: Warfront Offense & Fleet Concentration
	var at_war: bool = false
	for other_f in state.PLAYABLE_FACTIONS:
		var o_str: String = str(other_f)
		if o_str != fid and state.empires.has(o_str) and bool(state.is_hostile(fid, o_str)):
			at_war = true
			break
	if at_war:
		var war_hops: Dictionary = _bfs_hops(state, cur_s, 5)
		var best_off: String = ""
		var best_off_score: float = -9999.0
		for tid_k in war_hops.keys():
			var tid: String = str(tid_k)
			var hops_w: int = int(war_hops[tid])
			var ts: Dictionary = state.systems[tid] as Dictionary
			var towner: String = str(ts.get("owner", ""))
			if towner == "" or towner == fid or not bool(state.is_hostile(fid, towner)):
				continue
			var enemy_p: float = _hostile_power_in(state, fid, tid)
			var ft_off: int = int(state.get_system_fort_tier(ts))
			var def_p: float = enemy_p + ((100.0 + 45.0 * float(ft_off)) if ft_off >= 1 else 0.0)
			var combined_off: float = our_pwr + _friendly_committed_power(state, fid, tid, flt_id)
			if combined_off < maxf(55.0, def_p * 1.05):
				continue
			var ts_sg: Dictionary = ts.get("siege", {}) as Dictionary
			var active_my_siege: bool = (not ts_sg.is_empty() and str(ts_sg.get("attacker", "")) == fid)
			var is_border: bool = _borders_faction(state, tid, fid)
			var has_enemy_depot: bool = int(ts.get("depot_level", 0)) > 0
			var has_enemy_convoy: bool = _has_hostile_convoy_at(state, fid, tid)
			var is_wh_choke: bool = _is_wormhole_hub(state, tid)
			var off_sc: float = (30.0 if is_border else 0.0) + (40.0 if active_my_siege else 0.0) + (28.0 if bool(ts.get("shipyard", false)) else 0.0) + (32.0 if has_enemy_depot else 0.0) + (16.0 if is_wh_choke else 0.0) + (26.0 if has_enemy_convoy else 0.0) + (18.0 if ft_off == 0 else 0.0) + float(ts.get("econ", 0)) * 0.35 - float(hops_w) * 7.5 + float(state.rng.randf_range(0.0, 5.0))
			if off_sc > best_off_score:
				best_off_score = off_sc
				best_off = tid
		if best_off != "" and best_off != cur_s:
			if state.order_fleet_move(flt_id, best_off):
				flt["ai_wait"] = float(state.rng.randf_range(10.0, 16.0))
				return true
		elif best_off == "":
			# Priority 4b: Commerce & Depot Raiding when main battle lines are too strong for a solo assault
			if our_pwr >= 45.0:
				var raid_hops: Dictionary = _bfs_hops(state, cur_s, 4)
				var best_raid: String = ""
				var best_raid_score: float = -9999.0
				for r_tid_k in raid_hops.keys():
					var r_tid: String = str(r_tid_k)
					if r_tid == cur_s:
						continue
					var r_ts: Dictionary = state.systems[r_tid] as Dictionary
					var r_own: String = str(r_ts.get("owner", ""))
					var enemy_convoy_here: bool = _has_hostile_convoy_at(state, fid, r_tid)
					var enemy_owned: bool = (r_own != "" and r_own != fid and bool(state.is_hostile(fid, r_own)))
					var enemy_depot_here: bool = enemy_owned and int(r_ts.get("depot_level", 0)) > 0
					var enemy_wh_here: bool = enemy_owned and _is_wormhole_hub(state, r_tid)
					if not enemy_convoy_here and not enemy_depot_here and not enemy_wh_here:
						continue
					var ft_raid: int = int(state.get_system_fort_tier(r_ts))
					var r_epwr: float = _hostile_power_in(state, fid, r_tid) + ((80.0 + 35.0 * float(ft_raid)) if ft_raid >= 1 else 0.0)
					if our_pwr < maxf(40.0, r_epwr * 1.10):
						continue
					var unblocked_bonus: float = 14.0 if (enemy_depot_here and str(r_ts.get("blockaded_by", "")) == "") else 0.0
					var r_score: float = (42.0 if enemy_convoy_here else 0.0) + (34.0 if enemy_depot_here else 0.0) + unblocked_bonus + (22.0 if enemy_wh_here else 0.0) - float(int(raid_hops[r_tid])) * 7.5 + float(state.rng.randf_range(0.0, 4.0))
					if r_score > best_raid_score:
						best_raid_score = r_score
						best_raid = r_tid
				if best_raid != "":
					if state.order_fleet_move(flt_id, best_raid):
						flt["ai_wait"] = float(state.rng.randf_range(8.0, 14.0))
						return true
			# No single target safe alone: concentrate with another friendly patrol squadron at a border system
			var rally_hops: Dictionary = _bfs_hops(state, cur_s, 3)
			var best_rally: String = ""
			var best_rally_score: float = -9999.0
			var my_ships: int = (flt.get("ships", []) as Array).size()
			for r_k in state.fleets.keys():
				var r_id: String = str(r_k)
				if r_id == flt_id:
					continue
				var r_flt: Dictionary = state.fleets[r_k]
				if str(r_flt.get("faction", "")) != fid or str(r_flt.get("role", "patrol")) == "guard":
					continue
				if str(r_flt.get("transit_to", "")) != "":
					continue
				var r_sid: String = str(r_flt.get("system_id", ""))
				if r_sid == cur_s or not rally_hops.has(r_sid):
					continue
				var r_sys: Dictionary = state.systems.get(r_sid, {}) as Dictionary
				if str(r_sys.get("owner", "")) != fid:
					continue
				var r_ships: int = (r_flt.get("ships", []) as Array).size()
				if my_ships + r_ships > 20:
					continue
				var r_sc: float = 24.0 - float(int(rally_hops[r_sid])) * 6.0 + float(state.fleet_power(r_flt)) * 0.03
				if r_sc > best_rally_score:
					best_rally_score = r_sc
					best_rally = r_sid
			if best_rally != "":
				if state.order_fleet_move(flt_id, best_rally):
					flt["ai_wait"] = float(state.rng.randf_range(10.0, 16.0))
					return true

	# Priority 5: Peacetime Security, Anti-Piracy & Border Patrol
	var sec_hops: Dictionary = _bfs_hops(state, cur_s, 4)
	var best_sec: String = ""
	var best_sec_score: float = -9999.0
	for sid_k2 in sec_hops.keys():
		var sec_sid: String = str(sid_k2)
		var hops_s: int = int(sec_hops[sec_sid])
		var sec_sys: Dictionary = state.systems[sec_sid] as Dictionary
		var sec_own: String = str(sec_sys.get("owner", ""))
		var sec_sc: float = -9999.0

		# Active friendly frontier claim needing guard
		if state.claim_projects.has(sec_sid):
			var cp: Dictionary = state.claim_projects[sec_sid] as Dictionary
			if str(cp.get("faction", "")) == fid and _friendly_committed_power(state, fid, sec_sid, flt_id) < 40.0:
				sec_sc = maxf(sec_sc, 38.0 - float(hops_s) * 6.0)

		# Hunt pirates threatening owned or adjacent systems
		var pir_pwr: float = 0.0
		for oflt_i in state.fleets_in_system(sec_sid):
			var ofd: Dictionary = oflt_i
			if str(ofd.get("faction", "")) == "pirates":
				pir_pwr += float(state.fleet_power(ofd))
		if pir_pwr > 0.01 and (sec_own == fid or _borders_faction(state, sec_sid, fid)) and our_pwr >= pir_pwr * 0.90:
			sec_sc = maxf(sec_sc, 52.0 - float(hops_s) * 7.0)

		# Friendly logistics convoy & forward depot escort doctrine
		var friendly_convoy_here: bool = _has_friendly_convoy_at(state, fid, sec_sid)
		var friendly_depot_here: bool = (sec_own == fid and int(sec_sys.get("depot_level", 0)) > 0)
		if (friendly_convoy_here or friendly_depot_here) and _friendly_committed_power(state, fid, sec_sid, flt_id) < 45.0:
			var threat_near: bool = (pir_pwr > 0.01 or _hostile_power_in(state, fid, sec_sid) > 0.01 or (at_war and _borders_hostile(state, sec_sid, fid)))
			if threat_near:
				var esc_base: float = 46.0 if friendly_convoy_here else 36.0
				sec_sc = maxf(sec_sc, esc_base - float(hops_s) * 6.0)

		# Clear nearby pirate den if strong enough
		if bool(sec_sys.get("pirate_base_alive", false)) and our_pwr >= 165.0:
			sec_sc = maxf(sec_sc, 32.0 - float(hops_s) * 7.0)

		# Owned border or wormhole patrol
		if sec_own == fid and hops_s > 0:
			var is_wh_hub: bool = false
			var is_frontier_edge: bool = false
			for nb_s in state.neighbors_of(sec_sid):
				var nbd: Dictionary = nb_s
				if bool(nbd.get("wormhole", false)):
					is_wh_hub = true
				var nb_to: String = str(nbd.get("to", ""))
				if state.systems.has(nb_to) and str((state.systems[nb_to] as Dictionary).get("owner", "")) != fid:
					is_frontier_edge = true
			if (is_frontier_edge or is_wh_hub) and _friendly_committed_power(state, fid, sec_sid, flt_id) <= 0.01:
				sec_sc = maxf(sec_sc, 24.0 - float(hops_s) * 5.0)

		# Packet 16 (Build 415): Contest unclaimed Gravitic Monopole seams.
		if state.monopoles is Dictionary:
			var mono_deps: Dictionary = (state.monopoles as Dictionary).get("deposits", {}) as Dictionary
			if mono_deps.has(sec_sid):
				var dep_d: Dictionary = mono_deps[sec_sid] as Dictionary
				if str(dep_d.get("claimed_by", "")) == "" and (sec_own == "" or sec_own == fid):
					sec_sc = maxf(sec_sc, 58.0 - float(hops_s) * 6.0)

		if sec_sc > -9000.0:
			sec_sc += float(state.rng.randf_range(0.0, 5.0))
			if sec_sc > best_sec_score:
				best_sec_score = sec_sc
				best_sec = sec_sid

	if best_sec != "" and best_sec != cur_s:
		if state.order_fleet_move(flt_id, best_sec):
			flt["ai_wait"] = float(state.rng.randf_range(12.0, 22.0))
			return true
	return false


static func _has_hostile_convoy_at(state, fid: String, sid: String) -> bool:
	for ck in state.convoys.keys():
		var cnv: Dictionary = state.convoys[ck] as Dictionary
		var cfid: String = str(cnv.get("faction", ""))
		if cfid == "" or cfid == fid or not bool(state.is_hostile(fid, cfid)):
			continue
		if str(cnv.get("system_id", "")) == sid or str(cnv.get("transit_to", "")) == sid:
			return true
	return false


static func _has_friendly_convoy_at(state, fid: String, sid: String) -> bool:
	for ck in state.convoys.keys():
		var cnv: Dictionary = state.convoys[ck] as Dictionary
		if str(cnv.get("faction", "")) != fid:
			continue
		if str(cnv.get("system_id", "")) == sid or str(cnv.get("transit_to", "")) == sid:
			return true
	return false


static func _is_wormhole_hub(state, sid: String) -> bool:
	for nb_i in state.neighbors_of(sid):
		var nbd: Dictionary = nb_i
		if bool(nbd.get("wormhole", false)):
			return true
	return false


static func _borders_hostile(state, sid: String, fid: String) -> bool:
	for nb_s in state.neighbors_of(sid):
		var nbd: Dictionary = nb_s
		var nb_to: String = str(nbd.get("to", ""))
		if not state.systems.has(nb_to):
			continue
		var nb_own: String = str((state.systems[nb_to] as Dictionary).get("owner", ""))
		if nb_own != "" and nb_own != fid and bool(state.is_hostile(fid, nb_own)):
			return true
	return false


# Packet 16 (Build 415): Monthly AI infrastructure management —
# tunes wartime/peacetime production focus, upgrades border/wormhole/shipyard
# orbital forts (up to T2), and expands naval depots when near storage caps or command span.
static func monthly_infrastructure_tick(state) -> void:
	for fid_raw in state.PLAYABLE_FACTIONS:
		var fid: String = str(fid_raw)
		if fid == state.player_faction or not state.empires.has(fid):
			continue
		var emp: Dictionary = state.empires[fid]
		if float(emp.get("debt_cr", 0.0)) > 0.01:
			continue
		var at_war := false
		for ofid_raw in state.PLAYABLE_FACTIONS:
			var ofid: String = str(ofid_raw)
			if ofid != fid and bool(state.is_hostile(fid, ofid)):
				at_war = true
				break
		var owned_sids: Array = []
		for sid_raw in state.systems.keys():
			var sid: String = str(sid_raw)
			var s: Dictionary = state.systems[sid]
			if str(s.get("owner", "")) == fid:
				owned_sids.append(sid)
		# 1) Tune production focus for wartime vs peacetime.
		for sid_o in owned_sids:
			var sid: String = str(sid_o)
			var s: Dictionary = state.systems[sid]
			var target_focus := "commerce"
			if at_war:
				if bool(s.get("shipyard", false)):
					target_focus = "hull_parts"
				elif int(s.get("msl_prod", 0)) >= 90 or int(s.get("depot_level", 0)) >= 1:
					target_focus = "munitions"
				else:
					target_focus = "spares"
			else:
				if bool(s.get("shipyard", false)):
					target_focus = "balanced"
				else:
					target_focus = "commerce"
			if str(s.get("prod_focus", "balanced")) != target_focus:
				BuLogType.set_system_focus(state, fid, sid, target_focus)
		# 2) Upgrade up to 1 Orbital Fort (T1/T2) per month on strategic borders/hubs/shipyards.
		if float(emp.get("treasury", 0.0)) >= 500.0 and int(emp.get("spares", 0)) >= 100:
			var best_fort_sid := ""
			var best_fort_score := -1.0
			for sid_o in owned_sids:
				var sid: String = str(sid_o)
				var s: Dictionary = state.systems[sid]
				var ftier: int = int(state.get_system_fort_tier(s))
				if ftier >= 2:
					continue
				var is_border: bool = _borders_hostile(state, sid, fid)
				var is_wh: bool = _is_wormhole_hub(state, sid)
				var is_sy: bool = bool(s.get("shipyard", false))
				if not (is_border or is_wh or is_sy):
					continue
				var sc: float = (40.0 if is_border else 0.0) + (25.0 if is_wh else 0.0) + (20.0 if is_sy else 0.0) - float(ftier) * 12.0
				if sc > best_fort_score:
					best_fort_score = sc
					best_fort_sid = sid
			if best_fort_sid != "":
				state.upgrade_system_fort(fid, best_fort_sid)
		# 3) Upgrade up to 1 Naval Depot per month when near storage caps or over command span.
		var caps: Dictionary = BuLogType.storage_caps(state, fid)
		var near_msl: bool = float(emp.get("missiles", 0)) >= 0.85 * float(caps.get("missiles_cap", 1000))
		var near_spr: bool = float(emp.get("spares", 0)) >= 0.85 * float(caps.get("spares_cap", 500))
		var over_span: bool = int(state.command_span_info(fid).get("excess", 0)) > 0
		if (near_msl or near_spr or over_span) and float(emp.get("treasury", 0.0)) >= 480.0 and int(emp.get("spares", 0)) >= 90:
			var best_dep_sid := ""
			var best_dep_score := -1.0
			for sid_o in owned_sids:
				var sid: String = str(sid_o)
				var s: Dictionary = state.systems[sid]
				var dlvl: int = int(s.get("depot_level", 0))
				if dlvl >= BuLogType.MAX_DEPOT_LEVEL:
					continue
				var djob: Dictionary = s.get("depot_build_job", {}) as Dictionary
				if not djob.is_empty():
					continue
				var sc: float = (28.0 if _is_wormhole_hub(state, sid) else 0.0) + (20.0 if bool(s.get("shipyard", false)) else 0.0) + (15.0 if _borders_hostile(state, sid, fid) else 0.0) - float(dlvl) * 8.0
				if sc > best_dep_score:
					best_dep_score = sc
					best_dep_sid = sid
			if best_dep_sid != "":
				BuLogType.upgrade_depot(state, fid, best_dep_sid)
