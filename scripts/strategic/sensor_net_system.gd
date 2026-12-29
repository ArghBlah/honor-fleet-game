# Build 128: System Sensor Satellite Arrays, Active Ping Coverage, Timed Maintenance Tenders & ONI Sensor Net Fouling.
# Pure RefCounted simulation & geometry module — zero SceneTree/Control dependencies.
class_name SensorNetSystem
extends RefCounted

const MAX_TIER := 3

const TIER_DEFS := {
	0: {
		"label": "No Sensor Net",
		"short": "None",
		"sat_count": 0,
		"ping_radius": 0.0,
		"monthly_upkeep": 0,
		"upgrade_cr": 0,
		"upgrade_spares": 0,
		"upgrade_days": 0.0,
	},
	1: {
		"label": "Frontier Picket Array",
		"short": "T1 Picket",
		"sat_count": 2,
		"ping_radius": 98.0,
		"monthly_upkeep": 3,
		"upgrade_cr": 80,
		"upgrade_spares": 12,
		"upgrade_days": 28.0,
	},
	2: {
		"label": "Sector Early-Warning Grid",
		"short": "T2 Grid",
		"sat_count": 4,
		"ping_radius": 126.0,
		"monthly_upkeep": 7,
		"upgrade_cr": 160,
		"upgrade_spares": 24,
		"upgrade_days": 28.0,
	},
	3: {
		"label": "Core Home-System Constellation",
		"short": "T3 Core Net",
		"sat_count": 7,
		"ping_radius": 152.0,
		"monthly_upkeep": 14,
		"upgrade_cr": 300,
		"upgrade_spares": 42,
		"upgrade_days": 42.0,
	},
}

const UPGRADE_DAYS_PER_SAT := 14.0
const REPAIR_COST_CR_PER_SAT := 24
const REPAIR_COST_SPARES_PER_SAT := 4
const REPAIR_DAYS_PER_SAT := 10.0
const REPOSITION_COST_CR_PER_SAT := 12
const REPOSITION_DAYS_PER_SAT := 5.0
const DEFAULT_FOULING_DAYS := 28.0
const GRAVITIC_CONVERT_CR := 60
const GRAVITIC_CONVERT_SPARES := 8
const GRAVITIC_CONVERT_DAYS := 10.0
const HACK_PURGE_CR := 20
const HACK_DURATION_DAYS := 45.0


static func tier_def(tier: int) -> Dictionary:
	var cl := clampi(tier, 0, MAX_TIER)
	return TIER_DEFS[cl] as Dictionary


static func default_tier_for_system(state, sys_id: String, sys: Dictionary) -> int:
	var owner := str(sys.get("owner", ""))
	if owner == "":
		return 0
	var is_cap := false
	if state != null and state.empires.has(owner):
		var emp: Dictionary = state.empires[owner]
		if str(emp.get("capital", "")) == sys_id:
			is_cap = true
	if is_cap or sys_id in ["manticore", "haven", "new_berlin", "grayson"]:
		return 3
	if bool(sys.get("shipyard", false)) or bool(sys.get("wormhole_hub", false)):
		return 2
	return 1


static func init_system_nets(state) -> void:
	if state == null:
		return
	for sid_k in state.systems.keys():
		var sid := str(sid_k)
		var sys: Dictionary = state.systems[sid]
		if not sys.has("sensor_net_tier"):
			sys["sensor_net_tier"] = default_tier_for_system(state, sid, sys)
		else:
			sys["sensor_net_tier"] = clampi(int(sys["sensor_net_tier"]), 0, MAX_TIER)
		if not sys.has("sensor_sats_damaged"):
			sys["sensor_sats_damaged"] = 0
		if not sys.has("sensor_fouled_days"):
			sys["sensor_fouled_days"] = 0.0
		if not sys.has("sensor_fouled_total_days"):
			sys["sensor_fouled_total_days"] = 0.0
		if not sys.has("sensor_fouled_by"):
			sys["sensor_fouled_by"] = ""
		if not sys.has("sensor_gravitic_pulse"):
			sys["sensor_gravitic_pulse"] = false
		if not sys.has("sensor_hacked_by"):
			sys["sensor_hacked_by"] = ""
		if not sys.has("sensor_hack_mode"):
			sys["sensor_hack_mode"] = ""
		if not sys.has("sensor_hack_days_left"):
			sys["sensor_hack_days_left"] = 0.0
		if not sys.has("sensor_hack_detected"):
			sys["sensor_hack_detected"] = false
		if not sys.has("sensor_hack_op") or typeof(sys["sensor_hack_op"]) != TYPE_DICTIONARY:
			sys["sensor_hack_op"] = {}
		if not sys.has("sensor_work") or typeof(sys["sensor_work"]) != TYPE_DICTIONARY:
			sys["sensor_work"] = {}
		if not sys.has("sensor_custom_slots") or typeof(sys["sensor_custom_slots"]) != TYPE_DICTIONARY:
			sys["sensor_custom_slots"] = {}


static func sanitize_state(state) -> void:
	init_system_nets(state)


static func effective_sat_count(sys: Dictionary) -> int:
	var tier := clampi(int(sys.get("sensor_net_tier", 0)), 0, MAX_TIER)
	var base_cnt := int(tier_def(tier)["sat_count"])
	var dmg := clampi(int(sys.get("sensor_sats_damaged", 0)), 0, base_cnt)
	var alive := maxi(0, base_cnt - dmg)
	var work := active_work(sys)
	if not work.is_empty() and str(work.get("kind", "")) == "upgrade":
		var deployed := maxi(0, int(work.get("sats_deployed", 0)))
		var tgt_t := clampi(int(work.get("target_tier", tier + 1)), 1, MAX_TIER)
		var tgt_max := int(tier_def(tgt_t)["sat_count"])
		alive = mini(tgt_max, alive + deployed)
	return alive


static func active_work(sys: Dictionary) -> Dictionary:
	var w = sys.get("sensor_work", {})
	if typeof(w) == TYPE_DICTIONARY and not (w as Dictionary).is_empty():
		return w as Dictionary
	return {}


static func next_upgrade_cost(sys: Dictionary) -> Dictionary:
	var cur := clampi(int(sys.get("sensor_net_tier", 0)), 0, MAX_TIER)
	if cur >= MAX_TIER:
		return {}
	var nxt := cur + 1
	var td := tier_def(nxt)
	var base_cnt := int(tier_def(cur)["sat_count"])
	var new_sats := maxi(1, int(td["sat_count"]) - base_cnt)
	return {
		"next_tier": nxt,
		"label": str(td["label"]),
		"cr": int(td["upgrade_cr"]),
		"spares": int(td["upgrade_spares"]),
		"days": float(new_sats) * UPGRADE_DAYS_PER_SAT,
		"sat_count": int(td["sat_count"]),
		"new_sats": new_sats,
		"monthly_upkeep": int(td["monthly_upkeep"]),
	}


static func repair_cost(sys: Dictionary) -> Dictionary:
	var dmg := maxi(0, int(sys.get("sensor_sats_damaged", 0)))
	if dmg <= 0:
		return {}
	return {
		"count": dmg,
		"cr": dmg * REPAIR_COST_CR_PER_SAT,
		"spares": dmg * REPAIR_COST_SPARES_PER_SAT,
		"days": float(dmg) * REPAIR_DAYS_PER_SAT,
	}


static func reposition_cost(count: int) -> Dictionary:
	var n: int = maxi(0, count)
	return {
		"count": n,
		"cr": n * REPOSITION_COST_CR_PER_SAT,
		"days": float(n) * REPOSITION_DAYS_PER_SAT,
	}


static func upgrade_sensor_net(state, faction_id: String, sys_id: String, custom_positions: Array = []) -> Dictionary:
	if state == null or not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid system or empire."}
	var sys: Dictionary = state.systems[sys_id]
	if str(sys.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "Only owned systems can upgrade their sensor satellite array."}
	if not active_work(sys).is_empty():
		return {"ok": false, "msg": "%s already has a sensor maintenance tender deployed." % str(sys["name"])}
	var cur := clampi(int(sys.get("sensor_net_tier", 0)), 0, MAX_TIER)
	if cur >= MAX_TIER:
		return {"ok": false, "msg": "%s Sensor Net is already at maximum Tier %d." % [str(sys["name"]), MAX_TIER]}
	var nxt := cur + 1
	var td := tier_def(nxt)
	var cost_cr := int(td["upgrade_cr"])
	var cost_sp := int(td["upgrade_spares"])
	var base_cnt := int(tier_def(cur)["sat_count"])
	var tgt_cnt := int(td["sat_count"])
	var buoy_queue: Array = []
	for slot_i in range(base_cnt, tgt_cnt):
		buoy_queue.append(slot_i)
	var new_cnt := maxi(1, buoy_queue.size())
	var build_days := float(new_cnt) * UPGRADE_DAYS_PER_SAT
	var emp: Dictionary = state.empires[faction_id]
	if float(emp.get("treasury", 0.0)) < float(cost_cr):
		return {"ok": false, "msg": "Insufficient Treasury (%d Cr required)." % cost_cr}
	if int(emp.get("spares", 0)) < cost_sp:
		return {"ok": false, "msg": "Insufficient Spares (%d Sp required)." % cost_sp}
	emp["treasury"] = float(emp["treasury"]) - float(cost_cr)
	emp["spares"] = int(emp["spares"]) - cost_sp
	if not sys.has("sensor_custom_slots") or typeof(sys["sensor_custom_slots"]) != TYPE_DICTIONARY:
		sys["sensor_custom_slots"] = {}
	var cslots: Dictionary = sys["sensor_custom_slots"]
	for ci in range(mini(custom_positions.size(), buoy_queue.size())):
		var cp_raw = custom_positions[ci]
		if typeof(cp_raw) == TYPE_VECTOR2:
			var cp := cp_raw as Vector2
			cslots[str(int(buoy_queue[ci]))] = {"x": cp.x, "y": cp.y}
	var sname := str(sys["name"])
	sys["sensor_work"] = {
		"kind": "upgrade",
		"faction": faction_id,
		"target_tier": nxt,
		"buoy_queue": buoy_queue,
		"buoy_idx": 0,
		"sats_deployed": 0,
		"sats_to_deploy": new_cnt,
		"days_per_buoy": UPGRADE_DAYS_PER_SAT,
		"buoy_days_done": 0.0,
		"days_done": 0.0,
		"days_total": build_days,
		"ship_name": "MV %s Sensor Tender" % sname,
		"target_angle": float(abs(hash(sys_id + "_upg")) % 360) * (PI / 180.0),
	}
	var msg := "%s dispatched MV %s Sensor Tender to deploy %d new Tier %d buoys (%d Cr, %d Sp · %.0fd)." % [
		sname, sname, new_cnt, nxt, cost_cr, cost_sp, build_days
	]
	state.add_log(msg)
	return {"ok": true, "msg": msg, "target_tier": nxt, "days": build_days, "new_sats": new_cnt}


static func repair_sensor_net(state, faction_id: String, sys_id: String) -> Dictionary:
	if state == null or not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid system or empire."}
	var sys: Dictionary = state.systems[sys_id]
	if str(sys.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "Only owned systems can replace sensor satellites."}
	if not active_work(sys).is_empty():
		return {"ok": false, "msg": "%s already has a sensor maintenance tender deployed." % str(sys["name"])}
	var dmg := maxi(0, int(sys.get("sensor_sats_damaged", 0)))
	if dmg <= 0:
		return {"ok": false, "msg": "%s Sensor Net has no damaged satellites." % str(sys["name"])}
	var cur_t := clampi(int(sys.get("sensor_net_tier", 1)), 1, MAX_TIER)
	var max_cnt := int(tier_def(cur_t)["sat_count"])
	var alive_cnt := maxi(0, max_cnt - dmg)
	var buoy_queue: Array = []
	for slot_i in range(alive_cnt, max_cnt):
		buoy_queue.append(slot_i)
	var cost_cr := dmg * REPAIR_COST_CR_PER_SAT
	var cost_sp := dmg * REPAIR_COST_SPARES_PER_SAT
	var rep_days := float(dmg) * REPAIR_DAYS_PER_SAT
	var emp: Dictionary = state.empires[faction_id]
	if float(emp.get("treasury", 0.0)) < float(cost_cr):
		return {"ok": false, "msg": "Insufficient Treasury (%d Cr required)." % cost_cr}
	if int(emp.get("spares", 0)) < cost_sp:
		return {"ok": false, "msg": "Insufficient Spares (%d Sp required)." % cost_sp}
	emp["treasury"] = float(emp["treasury"]) - float(cost_cr)
	emp["spares"] = int(emp["spares"]) - cost_sp
	var sname := str(sys["name"])
	sys["sensor_work"] = {
		"kind": "repair",
		"faction": faction_id,
		"target_tier": cur_t,
		"buoy_queue": buoy_queue,
		"buoy_idx": 0,
		"sats_deployed": 0,
		"sats_to_deploy": dmg,
		"days_per_buoy": REPAIR_DAYS_PER_SAT,
		"buoy_days_done": 0.0,
		"days_done": 0.0,
		"days_total": rep_days,
		"ship_name": "MV %s Repair Tender" % sname,
		"target_angle": float(abs(hash(sys_id + "_rep")) % 360) * (PI / 180.0),
	}
	var msg := "%s dispatched MV %s Repair Tender to replace %d satellite%s (%d Cr, %d Sp · %.0fd)." % [
		sname, sname, dmg, "" if dmg == 1 else "s", cost_cr, cost_sp, rep_days
	]
	state.add_log(msg)
	return {"ok": true, "msg": msg, "days": rep_days}


static func reposition_sensor_buoys(state, faction_id: String, sys_id: String, slot_positions: Dictionary) -> Dictionary:
	if state == null or not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid system or empire."}
	var sys: Dictionary = state.systems[sys_id]
	if str(sys.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "Only owned systems can reposition sensor buoys."}
	if not active_work(sys).is_empty():
		return {"ok": false, "msg": "%s already has a sensor maintenance tender deployed." % str(sys["name"])}
	var cur_t: int = clampi(int(sys.get("sensor_net_tier", 0)), 0, MAX_TIER)
	var alive: int = effective_sat_count(sys)
	if cur_t <= 0 or alive <= 0:
		return {"ok": false, "msg": "%s has no active sensor buoys to reposition." % str(sys["name"])}
	if slot_positions.is_empty():
		return {"ok": false, "msg": "No valid buoys selected to reposition."}
	var slot_indices: Array[int] = []
	var pending_targets: Dictionary = {}
	for raw_k in slot_positions.keys():
		var si: int = int(raw_k)
		if si < 0 or si >= alive or pending_targets.has(str(si)):
			continue
		var p_val = slot_positions[raw_k]
		var wx: float = 0.0
		var wy: float = 0.0
		if typeof(p_val) == TYPE_VECTOR2:
			var pv: Vector2 = p_val as Vector2
			wx = pv.x
			wy = pv.y
		elif typeof(p_val) == TYPE_DICTIONARY:
			var pd: Dictionary = p_val as Dictionary
			wx = float(pd.get("x", 0.0))
			wy = float(pd.get("y", 0.0))
		else:
			continue
		slot_indices.append(si)
		pending_targets[str(si)] = {"x": wx, "y": wy}
	if slot_indices.is_empty():
		return {"ok": false, "msg": "No valid buoys selected to reposition."}
	slot_indices.sort()
	var buoy_queue: Array = []
	for si in slot_indices:
		buoy_queue.append(si)
	var cost_cr: int = buoy_queue.size() * REPOSITION_COST_CR_PER_SAT
	var repo_days: float = float(buoy_queue.size()) * REPOSITION_DAYS_PER_SAT
	var emp: Dictionary = state.empires[faction_id]
	if float(emp.get("treasury", 0.0)) < float(cost_cr):
		return {"ok": false, "msg": "Insufficient Treasury (%d Cr required)." % cost_cr}
	emp["treasury"] = float(emp["treasury"]) - float(cost_cr)
	var sname: String = str(sys["name"])
	sys["sensor_work"] = {
		"kind": "reposition",
		"faction": faction_id,
		"target_tier": cur_t,
		"buoy_queue": buoy_queue,
		"pending_targets": pending_targets,
		"buoy_idx": 0,
		"sats_deployed": 0,
		"sats_to_deploy": buoy_queue.size(),
		"days_per_buoy": REPOSITION_DAYS_PER_SAT,
		"buoy_days_done": 0.0,
		"days_done": 0.0,
		"days_total": repo_days,
		"ship_name": "MV %s Buoy Tug" % sname,
		"target_angle": float(abs(hash(sys_id + "_repo")) % 360) * (PI / 180.0),
	}
	var msg: String = "%s dispatched MV %s Buoy Tug to reposition %d sensor buoy%s (%d Cr · %.0fd)." % [
		sname, sname, buoy_queue.size(), "" if buoy_queue.size() == 1 else "s", cost_cr, repo_days
	]
	state.add_log(msg)
	return {"ok": true, "msg": msg, "days": repo_days, "count": buoy_queue.size()}


static func intercept_maintenance_ship(state, sys_id: String, attacker_name: String = "Hostile Raider") -> bool:
	if state == null or not state.systems.has(sys_id):
		return false
	var sys: Dictionary = state.systems[sys_id]
	var work := active_work(sys)
	if work.is_empty():
		return false
	var sname := str(work.get("ship_name", "Sensor Tender"))
	sys["sensor_work"] = {}
	state.add_log("INTERCEPTED: %s destroyed %s in %s — sensor deployment aborted!" % [attacker_name, sname, str(sys["name"])])
	return true


static func damage_satellites(state, sys_id: String, count: int = 1) -> int:
	if state == null or not state.systems.has(sys_id) or count <= 0:
		return 0
	var sys: Dictionary = state.systems[sys_id]
	var alive := effective_sat_count(sys)
	var hit := mini(alive, count)
	if hit > 0:
		sys["sensor_sats_damaged"] = int(sys.get("sensor_sats_damaged", 0)) + hit
	return hit


static func apply_sensor_fouling(state, target_sys_id: String, attacker_faction: String, duration_days: float = DEFAULT_FOULING_DAYS) -> void:
	if state == null or not state.systems.has(target_sys_id):
		return
	var sys: Dictionary = state.systems[target_sys_id]
	var dur := maxf(float(sys.get("sensor_fouled_days", 0.0)), duration_days)
	sys["sensor_fouled_days"] = dur
	sys["sensor_fouled_total_days"] = maxf(float(sys.get("sensor_fouled_total_days", 0.0)), dur)
	sys["sensor_fouled_by"] = attacker_faction


static func is_system_fouled_for(sys: Dictionary, attacker_faction: String = "") -> bool:
	if float(sys.get("sensor_fouled_days", 0.0)) <= 0.01:
		return false
	var by := str(sys.get("sensor_fouled_by", ""))
	if attacker_faction == "" or by == "":
		return true
	return by == attacker_faction


static func step_days(state, dt_days: float) -> void:
	if state == null or dt_days <= 0.0:
		return
	for sid_k in state.systems.keys():
		var sid := str(sid_k)
		var sys: Dictionary = state.systems[sid]
		# 1. Tick down ONI sensor fouling window
		var rem := float(sys.get("sensor_fouled_days", 0.0))
		if rem > 0.0:
			rem = maxf(0.0, rem - dt_days)
			sys["sensor_fouled_days"] = rem
			if rem <= 0.001:
				sys["sensor_fouled_days"] = 0.0
				sys["sensor_fouled_total_days"] = 0.0
				sys["sensor_fouled_by"] = ""
		# 2. Advance active satellite upgrade / repair maintenance tender (Build 130: sequential buoy-by-buoy)
		var work := active_work(sys)
		if not work.is_empty():
			var w_fac := str(work.get("faction", str(sys.get("owner", ""))))
			# Check if an unescorted tender is intercepted by a hostile fleet in system
			var has_friendly := false
			var hostile_raider := ""
			for flt_item in state.fleets_in_system(sid):
				var fd: Dictionary = flt_item
				var f_fac := str(fd.get("faction", ""))
				if f_fac == w_fac:
					has_friendly = true
				elif bool(state.is_hostile(w_fac, f_fac)):
					hostile_raider = str(fd.get("name", f_fac.capitalize()))
			if hostile_raider != "" and not has_friendly:
				intercept_maintenance_ship(state, sid, hostile_raider)
				continue
			var w_kind := str(work.get("kind", "upgrade"))
			var sname := str(sys["name"])
			work["days_done"] = float(work.get("days_done", 0.0)) + dt_days
			var b_queue: Array = work.get("buoy_queue", []) as Array
			var def_d_per: float = UPGRADE_DAYS_PER_SAT if w_kind == "upgrade" else (REPOSITION_DAYS_PER_SAT if w_kind == "reposition" else (GRAVITIC_CONVERT_DAYS if w_kind == "gravitic" else REPAIR_DAYS_PER_SAT))
			var d_per := maxf(1.0, float(work.get("days_per_buoy", def_d_per)))
			var b_idx := int(work.get("buoy_idx", 0))
			var b_done := float(work.get("buoy_days_done", 0.0)) + dt_days
			var total_q := maxi(1, b_queue.size()) if not b_queue.is_empty() else maxi(1, int(work.get("sats_to_deploy", 1)))
			while b_done >= d_per - 0.0001 and b_idx < total_q:
				b_done = maxf(0.0, b_done - d_per)
				if w_kind == "reposition" and b_idx < b_queue.size():
					var slot_key: String = str(int(b_queue[b_idx]))
					var pend_raw = work.get("pending_targets", {})
					if typeof(pend_raw) == TYPE_DICTIONARY and (pend_raw as Dictionary).has(slot_key):
						if not sys.has("sensor_custom_slots") or typeof(sys["sensor_custom_slots"]) != TYPE_DICTIONARY:
							sys["sensor_custom_slots"] = {}
						var cslots_r: Dictionary = sys["sensor_custom_slots"]
						var pt_val: Dictionary = (pend_raw as Dictionary)[slot_key] as Dictionary
						cslots_r[slot_key] = pt_val.duplicate(true)
				b_idx += 1
				work["buoy_idx"] = b_idx
				work["sats_deployed"] = int(work.get("sats_deployed", 0)) + 1
				if w_kind == "repair":
					sys["sensor_sats_damaged"] = maxi(0, int(sys.get("sensor_sats_damaged", 0)) - 1)
				if b_idx < total_q:
					var act_str := "deployed" if w_kind == "upgrade" else ("repositioned" if w_kind == "reposition" else "replaced")
					state.add_log("%s: %s %s buoy %d/%d — active ping online." % [
						sname, str(work.get("ship_name", "Sensor Tender")), act_str, b_idx, total_q
					])
			work["buoy_days_done"] = b_done
			var d_tot := maxf(1.0, float(work.get("days_total", 14.0)))
			if b_idx >= total_q or float(work["days_done"]) >= d_tot - 0.0001:
				if w_kind == "upgrade":
					var tgt_t := clampi(int(work.get("target_tier", 1)), 1, MAX_TIER)
					sys["sensor_net_tier"] = tgt_t
					sys["sensor_sats_damaged"] = 0
					var td := tier_def(tgt_t)
					state.add_log("%s Sensor Net upgrade complete: Tier %d (%s · %d active satellites online)." % [
						sname, tgt_t, str(td["label"]), int(td["sat_count"])
					])
				elif w_kind == "reposition":
					var pend_fin = work.get("pending_targets", {})
					if typeof(pend_fin) == TYPE_DICTIONARY:
						if not sys.has("sensor_custom_slots") or typeof(sys["sensor_custom_slots"]) != TYPE_DICTIONARY:
							sys["sensor_custom_slots"] = {}
						var cslots_fin: Dictionary = sys["sensor_custom_slots"]
						for pk in (pend_fin as Dictionary).keys():
							var p_d: Dictionary = (pend_fin as Dictionary)[pk] as Dictionary
							cslots_fin[str(pk)] = p_d.duplicate(true)
					state.add_log("%s sensor buoy repositioning complete — updated constellation coverage online." % sname)
				elif w_kind == "gravitic":
					sys["sensor_gravitic_pulse"] = true
					state.add_log("%s Sensor Net converted to Gravitic Pulse tech — zero-lag FTL telemetry & hardened encryption online!" % sname)
				else:
					sys["sensor_sats_damaged"] = 0
					state.add_log("%s sensor satellite replacement complete — full early-warning coverage restored." % sname)
				sys["sensor_work"] = {}
		# 3. Build 203: Advance 4X system sensor-net hacking ops, discovery, and pirate/AI parity
		_step_system_hacking(state, sid, sys, dt_days)


static func monthly_upkeep_for_faction(state, faction_id: String) -> int:
	if state == null:
		return 0
	var total := 0
	for sid_k in state.systems.keys():
		var sys: Dictionary = state.systems[sid_k]
		if str(sys.get("owner", "")) == faction_id:
			var tier := clampi(int(sys.get("sensor_net_tier", 0)), 0, MAX_TIER)
			total += int(tier_def(tier)["monthly_upkeep"])
	return total


static func annual_upkeep_for_faction(state, faction_id: String) -> int:
	return monthly_upkeep_for_faction(state, faction_id) * 12


static func constellation_slots(tier: int, sys_id: String, hl_r: float, prim_r: float, wh_node: Dictionary, custom_slots: Dictionary = {}) -> Array:
	var cl_t := clampi(tier, 0, MAX_TIER)
	var need := int(tier_def(cl_t)["sat_count"])
	if need <= 0:
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = int(abs(hash("%s::sensor_slots_v2" % sys_id))) + 31
	var base_rot := rng.randf_range(0.0, TAU)
	var inner_r := clampf(prim_r + 32.0, 92.0, hl_r * 0.54)
	var mid_r := clampf(hl_r * 0.64, inner_r + 28.0, hl_r * 0.74)
	var outer_r := hl_r * 0.83
	var all_slots: Array = []
	# Slots 0..1 (Tier 1 Picket Array — stable prefix)
	if not wh_node.is_empty():
		var wh_p := Vector2(wh_node["pos"])
		var wh_dir := wh_p.normalized() if wh_p.length() > 1.0 else Vector2.RIGHT
		all_slots.append({"pos": wh_p - wh_dir * 38.0, "role": "Wormhole Picket"})
		all_slots.append({"pos": Vector2.from_angle(wh_dir.angle() + PI) * inner_r, "role": "Inner Orbit Array"})
	else:
		all_slots.append({"pos": Vector2.from_angle(base_rot) * inner_r, "role": "Inner Orbit Array"})
		all_slots.append({"pos": Vector2.from_angle(base_rot + PI) * inner_r, "role": "Inner Orbit Array"})
	# Slots 2..3 (Tier 2 Sector Early-Warning Grid additions)
	all_slots.append({"pos": Vector2.from_angle(base_rot + PI * 0.5) * mid_r, "role": "Sector Buoy"})
	all_slots.append({"pos": Vector2.from_angle(base_rot + PI * 1.5) * mid_r, "role": "Sector Buoy"})
	# Slots 4..6 (Tier 3 Core Home-System Constellation additions)
	for j in range(3):
		var oa := base_rot + 0.42 + float(j) * (TAU / 3.0) + rng.randf_range(-0.12, 0.12)
		var orad := outer_r + rng.randf_range(-14.0, 12.0)
		all_slots.append({"pos": Vector2.from_angle(oa) * orad, "role": "Hyper-Limit Picket"})
	var out: Array = []
	for idx in range(mini(need, all_slots.size())):
		var sl_d: Dictionary = all_slots[idx]
		var ckey := str(idx)
		if custom_slots.has(ckey) and typeof(custom_slots[ckey]) == TYPE_DICTIONARY:
			var cs: Dictionary = custom_slots[ckey]
			sl_d = {"pos": Vector2(float(cs.get("x", 0.0)), float(cs.get("y", 0.0))), "role": "Custom Buoy"}
		out.append(sl_d)
	return out


static func build_orrery_satellites(sys: Dictionary, sys_id: String, hl_r: float, prim_r: float, wh_node: Dictionary, _rng: RandomNumberGenerator = null) -> Array:
	var out: Array = []
	var tier := clampi(int(sys.get("sensor_net_tier", 0)), 0, MAX_TIER)
	var alive := effective_sat_count(sys)
	if alive <= 0:
		return out
	var slot_tier := tier
	var work := active_work(sys)
	if not work.is_empty() and str(work.get("kind", "")) == "upgrade":
		slot_tier = maxi(slot_tier, clampi(int(work.get("target_tier", tier + 1)), 1, MAX_TIER))
	var ping_tier := maxi(1, tier) if tier > 0 else slot_tier
	var td := tier_def(ping_tier)
	var ping_r := float(td["ping_radius"])
	var owner := str(sys.get("owner", ""))
	var fouled := float(sys.get("sensor_fouled_days", 0.0)) > 0.01
	var fouled_by := str(sys.get("sensor_fouled_by", ""))
	var gp_net: bool = bool(sys.get("sensor_gravitic_pulse", false))
	var hacked_by: String = str(sys.get("sensor_hacked_by", ""))
	var hack_det: bool = bool(sys.get("sensor_hack_detected", false))
	var raw_cs = sys.get("sensor_custom_slots", {})
	var cslots: Dictionary = raw_cs as Dictionary if typeof(raw_cs) == TYPE_DICTIONARY else {}
	var slots := constellation_slots(slot_tier, sys_id, hl_r, prim_r, wh_node, cslots)
	for idx in range(mini(alive, slots.size())):
		var sl: Dictionary = slots[idx]
		out.append({
			"id": "%s_sat_%d" % [sys_id, idx + 1],
			"name": "%s #%d (%s)" % ["Gravitic Buoy" if gp_net else "Recon Buoy", idx + 1, str(sl["role"])],
			"role": str(sl["role"]),
			"owner": owner,
			"tier": ping_tier,
			"pos": Vector2(sl["pos"]),
			"ping_radius": ping_r,
			"phase": float(idx) * 0.95,
			"fouled": fouled,
			"fouled_by": fouled_by,
			"gravitic_pulse": gp_net,
			"hacked_by": hacked_by,
			"hack_detected": hack_det,
		})
	return out


# --- Build 203: Gravitic Pulse Net Conversion & 4X System Sensor-Net Hacking ---

static func _emp_has_gravitic_pulse(state, faction_id: String) -> bool:
	if state == null or not state.empires.has(faction_id):
		return false
	var emp: Dictionary = state.empires[faction_id]
	if not emp.has("bures") or typeof(emp["bures"]) != TYPE_DICTIONARY:
		return false
	var br: Dictionary = emp["bures"]
	var levels: Dictionary = br.get("levels", {}) if typeof(br.get("levels", null)) == TYPE_DICTIONARY else {}
	return int(levels.get("sensors", 0)) >= 2


static func convert_to_gravitic_pulse(state, faction_id: String, sys_id: String) -> Dictionary:
	if state == null or not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid system or empire."}
	var sys: Dictionary = state.systems[sys_id]
	if str(sys.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "Only owned systems can convert their sensor net to Gravitic Pulse."}
	if not _emp_has_gravitic_pulse(state, faction_id):
		return {"ok": false, "msg": "Requires BuRes Sensors Lv 2 (FTL Graviton Pulse Filtering)."}
	if clampi(int(sys.get("sensor_net_tier", 0)), 0, MAX_TIER) <= 0:
		return {"ok": false, "msg": "Deploy at least a Tier 1 Sensor Net first."}
	if bool(sys.get("sensor_gravitic_pulse", false)):
		return {"ok": false, "msg": "%s Sensor Net already uses Gravitic Pulse tech." % str(sys["name"])}
	if not active_work(sys).is_empty():
		return {"ok": false, "msg": "%s already has a sensor maintenance tender deployed." % str(sys["name"])}
	var emp: Dictionary = state.empires[faction_id]
	if float(emp.get("treasury", 0.0)) < float(GRAVITIC_CONVERT_CR):
		return {"ok": false, "msg": "Insufficient Treasury (%d Cr required)." % GRAVITIC_CONVERT_CR}
	if int(emp.get("spares", 0)) < GRAVITIC_CONVERT_SPARES:
		return {"ok": false, "msg": "Insufficient Spares (%d Sp required)." % GRAVITIC_CONVERT_SPARES}
	emp["treasury"] = float(emp["treasury"]) - float(GRAVITIC_CONVERT_CR)
	emp["spares"] = int(emp["spares"]) - GRAVITIC_CONVERT_SPARES
	var sname: String = str(sys["name"])
	sys["sensor_work"] = {
		"kind": "gravitic",
		"faction": faction_id,
		"target_tier": clampi(int(sys.get("sensor_net_tier", 1)), 1, MAX_TIER),
		"buoy_queue": [0],
		"buoy_idx": 0,
		"sats_deployed": 0,
		"sats_to_deploy": 1,
		"days_per_buoy": GRAVITIC_CONVERT_DAYS,
		"buoy_days_done": 0.0,
		"days_done": 0.0,
		"days_total": GRAVITIC_CONVERT_DAYS,
		"ship_name": "MV %s Gravitic Tender" % sname,
		"target_angle": float(abs(hash(sys_id + "_gp")) % 360) * (PI / 180.0),
	}
	var msg: String = "%s dispatched MV %s Gravitic Tender to convert sensor net to Gravitic Pulse (%d Cr, %d Sp · %.0fd)." % [sname, sname, GRAVITIC_CONVERT_CR, GRAVITIC_CONVERT_SPARES, GRAVITIC_CONVERT_DAYS]
	state.add_log(msg)
	return {"ok": true, "msg": msg, "days": GRAVITIC_CONVERT_DAYS}


static func best_fleet_ewo_officer(flt: Dictionary) -> Dictionary:
	var best_name: String = "Fleet EWO"
	var best_skill: float = 1.0
	var adm: Dictionary = flt.get("admiral", {}) if typeof(flt.get("admiral", null)) == TYPE_DICTIONARY else {}
	if not adm.is_empty():
		var ask: float = float(adm.get("skill", adm.get("level", 1.0)))
		if ask > best_skill:
			best_skill = ask
			best_name = str(adm.get("name", "Flag EWO"))
	for sh_raw in (flt.get("ships", []) as Array):
		if typeof(sh_raw) != TYPE_DICTIONARY:
			continue
		var sh: Dictionary = sh_raw
		var crew_d: Dictionary = sh.get("crew", {}) if typeof(sh.get("crew", null)) == TYPE_DICTIONARY else {}
		var ewo_v: float = float(crew_d.get("ewo", sh.get("ewo_grade", 0.0)))
		var cap_d: Dictionary = sh.get("captain", {}) if typeof(sh.get("captain", null)) == TYPE_DICTIONARY else {}
		var cap_sk: float = float(cap_d.get("skill", cap_d.get("level", 1.0)))
		var eff_sk: float = maxf(ewo_v + 1.0, cap_sk)
		if eff_sk > best_skill:
			best_skill = eff_sk
			best_name = "%s EWO" % str(sh.get("name", "Ship")) if ewo_v + 1.0 >= cap_sk else str(cap_d.get("name", str(sh.get("name", "Ship"))))
	return {"name": best_name, "skill": clampf(best_skill, 0.5, 4.5)}


static func intel_apparatus_score(state, faction_id: String, is_defender: bool) -> int:
	if state == null:
		return 1
	if faction_id == "pirates":
		return 2
	var score: int = 0
	if state.empires.has(faction_id):
		var emp: Dictionary = state.empires[faction_id]
		if emp.has("bures") and typeof(emp["bures"]) == TYPE_DICTIONARY:
			var levels: Dictionary = (emp["bures"] as Dictionary).get("levels", {}) as Dictionary
			score += int(levels.get("sensors", 0))
	if faction_id == str(state.player_faction) and typeof(state.oni) == TYPE_DICTIONARY:
		var caps: Dictionary = (state.oni as Dictionary).get("capabilities", {}) as Dictionary
		score += int(caps.get("counter_intel" if is_defender else "sigint", 0))
	else:
		score += 1
	return score


static func is_sat_bypassed_for(sys: Dictionary, attacker_faction: String) -> bool:
	if is_system_fouled_for(sys, attacker_faction):
		return true
	if attacker_faction == "":
		return false
	return str(sys.get("sensor_hacked_by", "")) == attacker_faction and float(sys.get("sensor_hack_days_left", 0.0)) > 0.01


static func has_traffic_tap(sys: Dictionary, viewer_faction: String) -> bool:
	if viewer_faction == "":
		return false
	var hm: String = str(sys.get("sensor_hack_mode", ""))
	return str(sys.get("sensor_hacked_by", "")) == viewer_faction and float(sys.get("sensor_hack_days_left", 0.0)) > 0.01 and (hm == "tap" or hm == "tamper")


static func has_signal_tamper(sys: Dictionary, viewer_faction: String) -> bool:
	if viewer_faction == "":
		return false
	return str(sys.get("sensor_hacked_by", "")) == viewer_faction and float(sys.get("sensor_hack_days_left", 0.0)) > 0.01 and str(sys.get("sensor_hack_mode", "")) == "tamper"


static func active_tamper_faction(sys: Dictionary, victim_faction: String) -> String:
	if victim_faction == "":
		return ""
	var by: String = str(sys.get("sensor_hacked_by", ""))
	if by == "" or by == victim_faction:
		return ""
	if float(sys.get("sensor_hack_days_left", 0.0)) <= 0.01:
		return ""
	if str(sys.get("sensor_hack_mode", "")) != "tamper":
		return ""
	return by


static func can_traffic_tap(state, faction_id: String) -> bool:
	if state == null:
		return false
	if faction_id == str(state.player_faction) and typeof(state.oni) == TYPE_DICTIONARY:
		var caps: Dictionary = (state.oni as Dictionary).get("capabilities", {}) as Dictionary
		return int(caps.get("sigint", 0)) >= 2
	if faction_id != "" and faction_id != "pirates" and state.empires.has(faction_id):
		var emp: Dictionary = state.empires[faction_id]
		var br: Dictionary = emp.get("bures", {}) if typeof(emp.get("bures", null)) == TYPE_DICTIONARY else {}
		var lvls: Dictionary = br.get("levels", {}) if typeof(br.get("levels", null)) == TYPE_DICTIONARY else {}
		return int(lvls.get("sensors", 0)) >= 2
	return false


static func can_signal_tamper(state, faction_id: String) -> bool:
	if state == null:
		return false
	if faction_id == str(state.player_faction) and typeof(state.oni) == TYPE_DICTIONARY:
		var caps: Dictionary = (state.oni as Dictionary).get("capabilities", {}) as Dictionary
		var sig_lv: int = int(caps.get("sigint", 0))
		var bo_lv: int = int(caps.get("black_ops", 0))
		return sig_lv >= 3 or (sig_lv >= 2 and bo_lv >= 1)
	if faction_id != "" and faction_id != "pirates" and state.empires.has(faction_id):
		var emp: Dictionary = state.empires[faction_id]
		var br: Dictionary = emp.get("bures", {}) if typeof(emp.get("bures", null)) == TYPE_DICTIONARY else {}
		var lvls: Dictionary = br.get("levels", {}) if typeof(br.get("levels", null)) == TYPE_DICTIONARY else {}
		return int(lvls.get("sensors", 0)) >= 3
	return false


static func start_system_hack(state, fleet_id: String, sys_id: String, mode: String = "ghost") -> Dictionary:
	if state == null or not state.fleets.has(fleet_id) or not state.systems.has(sys_id):
		return {"ok": false, "msg": "Invalid fleet or star system."}
	var flt: Dictionary = state.fleets[fleet_id]
	var sys: Dictionary = state.systems[sys_id]
	var f_fac: String = str(flt.get("faction", ""))
	var s_owner: String = str(sys.get("owner", ""))
	if s_owner == "" or s_owner == f_fac:
		return {"ok": false, "msg": "No foreign sensor net to hack in %s." % str(sys["name"])}
	if effective_sat_count(sys) <= 0:
		return {"ok": false, "msg": "%s has no active sensor satellites to hack." % str(sys["name"])}
	if str(flt.get("system_id", "")) != sys_id or str(flt.get("transit_to", "")) != "":
		return {"ok": false, "msg": "%s must be in %s to hack a system sensor buoy." % [str(flt["name"]), str(sys["name"])]}
	var cur_op: Dictionary = sys.get("sensor_hack_op", {}) as Dictionary
	if not cur_op.is_empty():
		return {"ok": false, "msg": "A sensor-net intrusion is already underway in %s." % str(sys["name"])}
	var clean_m: String = "tamper" if mode == "tamper" else ("tap" if mode == "tap" else "ghost")
	if clean_m == "tap" and not can_traffic_tap(state, f_fac):
		return {"ok": false, "msg": "Level 2 Traffic Tap requires ONI SIGINT & FTL Recon Nets Lv 2."}
	if clean_m == "tamper" and not can_signal_tamper(state, f_fac):
		return {"ok": false, "msg": "Level 3 Signal Tampering requires ONI SIGINT Lv 3 (or SIGINT Lv 2 + Black-Ops Lv 1)."}
	var off: Dictionary = best_fleet_ewo_officer(flt)
	var sk: float = float(off["skill"])
	var att_i: int = intel_apparatus_score(state, f_fac, false)
	var def_i: int = intel_apparatus_score(state, s_owner, true) + (2 if bool(sys.get("sensor_gravitic_pulse", false)) else 0)
	var mode_extra_d: float = 2.0 if clean_m == "tamper" else (1.0 if clean_m == "tap" else 0.0)
	var mode_pen: float = 0.10 if clean_m == "tamper" else (0.05 if clean_m == "tap" else 0.0)
	var days_tot: float = clampf(7.0 + mode_extra_d - 0.9 * sk - 0.5 * float(att_i), 2.0, 11.5)
	var chance: float = clampf(0.45 + 0.10 * sk + 0.08 * float(att_i - def_i) - mode_pen, 0.12, 0.95)
	sys["sensor_hack_op"] = {
		"fleet_id": fleet_id,
		"faction": f_fac,
		"officer_name": str(off["name"]),
		"officer_skill": sk,
		"mode": clean_m,
		"days_done": 0.0,
		"days_total": days_tot,
		"chance": chance,
	}
	var m_desc: String = "Lv 3 Ghost + Traffic Tap + Signal Tampering" if clean_m == "tamper" else ("Lv 2 Ghost + Traffic Tap" if clean_m == "tap" else "Lv 1 Ghost Transit (satellites only)")
	var msg: String = "%s (%s) began %s hack on %s satellites (%.1fd · ~%d%% odds)." % [str(flt["name"]), str(off["name"]), m_desc, str(sys["name"]), days_tot, roundi(chance * 100.0)]
	if f_fac == str(state.player_faction):
		state.add_log(msg, "intel")
	return {"ok": true, "msg": msg, "days": days_tot, "chance": chance}


static func reveal_system_hack(state, sys_id: String, via_sweep: bool = false) -> bool:
	if state == null or not state.systems.has(sys_id):
		return false
	var sys: Dictionary = state.systems[sys_id]
	var by: String = str(sys.get("sensor_hacked_by", ""))
	if by == "" or bool(sys.get("sensor_hack_detected", false)):
		return false
	sys["sensor_hack_detected"] = true
	if str(sys.get("owner", "")) == str(state.player_faction):
		var src: String = "Active Sweep" if via_sweep else "ONI Counter-Intel"
		state.add_log("%s ALERT: %s sensor net compromised (%s by %s)! Purge & re-key in System Inspector." % [src, str(sys["name"]), str(sys.get("sensor_hack_mode", "tap")).to_upper(), by.capitalize()], "alert")
	return true


static func purge_sensor_hack(state, faction_id: String, sys_id: String) -> Dictionary:
	if state == null or not state.systems.has(sys_id) or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Invalid system or empire."}
	var sys: Dictionary = state.systems[sys_id]
	if str(sys.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "Only the system owner can purge its sensor net."}
	if str(sys.get("sensor_hacked_by", "")) == "":
		return {"ok": false, "msg": "%s sensor net has no active intrusion to purge." % str(sys["name"])}
	var emp: Dictionary = state.empires[faction_id]
	if float(emp.get("treasury", 0.0)) < float(HACK_PURGE_CR):
		return {"ok": false, "msg": "Insufficient Treasury (%d Cr required to re-key sensor net)." % HACK_PURGE_CR}
	emp["treasury"] = float(emp["treasury"]) - float(HACK_PURGE_CR)
	var old_by: String = str(sys.get("sensor_hacked_by", "unknown"))
	sys["sensor_hacked_by"] = ""
	sys["sensor_hack_mode"] = ""
	sys["sensor_hack_days_left"] = 0.0
	sys["sensor_hack_detected"] = false
	sys["sensor_fouled_days"] = 0.0
	sys["sensor_fouled_by"] = ""
	var msg: String = "%s sensor net purged & re-keyed (%d Cr) — %s intrusion neutralized!" % [str(sys["name"]), HACK_PURGE_CR, old_by.capitalize()]
	if faction_id == str(state.player_faction):
		state.add_log(msg, "intel")
	return {"ok": true, "msg": msg}


static func _step_system_hacking(state, sid: String, sys: Dictionary, dt_days: float) -> void:
	# A. Advance active fleet hacking operation
	var op: Dictionary = sys.get("sensor_hack_op", {}) as Dictionary
	if not op.is_empty():
		var fid: String = str(op.get("fleet_id", ""))
		if not state.fleets.has(fid):
			sys["sensor_hack_op"] = {}
		else:
			var flt: Dictionary = state.fleets[fid]
			if str(flt.get("system_id", "")) != sid or str(flt.get("transit_to", "")) != "":
				sys["sensor_hack_op"] = {}
			else:
				op["days_done"] = float(op.get("days_done", 0.0)) + dt_days
				if float(op["days_done"]) >= float(op.get("days_total", 5.0)):
					var att_fac: String = str(op.get("faction", ""))
					var h_mode: String = str(op.get("mode", "ghost"))
					var chance: float = float(op.get("chance", 0.5))
					sys["sensor_hack_op"] = {}
					if state.rng.randf() < chance:
						sys["sensor_hacked_by"] = att_fac
						sys["sensor_hack_mode"] = h_mode
						sys["sensor_hack_days_left"] = HACK_DURATION_DAYS
						sys["sensor_hack_detected"] = false
						if att_fac == str(state.player_faction):
							var m_txt: String = "LV 3 GHOST + TRAFFIC TAP + SIGNAL TAMPERING" if h_mode == "tamper" else ("GHOST + TRAFFIC TAP" if h_mode == "tap" else "GHOST TRANSIT (satellites bypassed; avoid planets & stations)")
							state.add_log("SATELLITES COMPROMISED: %s hacked %s's sensor net (%s · %.0fd)!" % [str(flt["name"]), str(sys["name"]), m_txt, HACK_DURATION_DAYS], "intel")
					else:
						if att_fac == str(state.player_faction):
							state.add_log("%s failed to breach the %s sensor net — encryption held." % [str(flt["name"]), str(sys["name"])], "alert")
	# B. Tick down active hack duration & run passive Counter-Intel discovery
	var h_rem: float = float(sys.get("sensor_hack_days_left", 0.0))
	if h_rem > 0.0:
		h_rem = maxf(0.0, h_rem - dt_days)
		sys["sensor_hack_days_left"] = h_rem
		if h_rem <= 0.001:
			sys["sensor_hacked_by"] = ""
			sys["sensor_hack_mode"] = ""
			sys["sensor_hack_days_left"] = 0.0
			sys["sensor_hack_detected"] = false
		else:
			var s_owner: String = str(sys.get("owner", ""))
			if not bool(sys.get("sensor_hack_detected", false)):
				var ci_sc: int = intel_apparatus_score(state, s_owner, true)
				var gp_mult: float = 2.0 if bool(sys.get("sensor_gravitic_pulse", false)) else 1.0
				var det_p: float = clampf((0.04 + 0.025 * float(ci_sc)) * gp_mult * dt_days, 0.0, 0.45)
				if state.rng.randf() < det_p:
					reveal_system_hack(state, sid, false)
			elif s_owner != str(state.player_faction) and state.empires.has(s_owner):
				if state.rng.randf() < 0.22 * dt_days:
					purge_sensor_hack(state, s_owner, sid)
	# C. Pirates & hostile AI fleets attempt to hack uncompromised system sensor nets
	if effective_sat_count(sys) > 0 and str(sys.get("sensor_hacked_by", "")) == "" and (sys.get("sensor_hack_op", {}) as Dictionary).is_empty():
		var s_own: String = str(sys.get("owner", ""))
		if s_own != "":
			for flt_item in state.fleets_in_system(sid):
				var fd: Dictionary = flt_item
				var f_fac: String = str(fd.get("faction", ""))
				if f_fac == str(state.player_faction) or f_fac == s_own:
					continue
				if f_fac == "pirates" or bool(state.is_hostile(f_fac, s_own)):
					if state.rng.randf() < 0.14 * dt_days:
						var ai_mode: String = "tamper" if (f_fac != "pirates" and can_signal_tamper(state, f_fac)) else ("tap" if (f_fac != "pirates" and can_traffic_tap(state, f_fac)) else "ghost")
						start_system_hack(state, str(fd["id"]), sid, ai_mode)
						break
