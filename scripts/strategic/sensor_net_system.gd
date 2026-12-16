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
		"monthly_upkeep": 8,
		"upgrade_cr": 80,
		"upgrade_spares": 12,
		"upgrade_days": 28.0,
	},
	2: {
		"label": "Sector Early-Warning Grid",
		"short": "T2 Grid",
		"sat_count": 4,
		"ping_radius": 126.0,
		"monthly_upkeep": 20,
		"upgrade_cr": 160,
		"upgrade_spares": 24,
		"upgrade_days": 28.0,
	},
	3: {
		"label": "Core Home-System Constellation",
		"short": "T3 Core Net",
		"sat_count": 7,
		"ping_radius": 152.0,
		"monthly_upkeep": 42,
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
			var def_d_per: float = UPGRADE_DAYS_PER_SAT if w_kind == "upgrade" else (REPOSITION_DAYS_PER_SAT if w_kind == "reposition" else REPAIR_DAYS_PER_SAT)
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
				else:
					sys["sensor_sats_damaged"] = 0
					state.add_log("%s sensor satellite replacement complete — full early-warning coverage restored." % sname)
				sys["sensor_work"] = {}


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
	var raw_cs = sys.get("sensor_custom_slots", {})
	var cslots: Dictionary = raw_cs as Dictionary if typeof(raw_cs) == TYPE_DICTIONARY else {}
	var slots := constellation_slots(slot_tier, sys_id, hl_r, prim_r, wh_node, cslots)
	for idx in range(mini(alive, slots.size())):
		var sl: Dictionary = slots[idx]
		out.append({
			"id": "%s_sat_%d" % [sys_id, idx + 1],
			"name": "Recon Buoy #%d (%s)" % [idx + 1, str(sl["role"])],
			"role": str(sl["role"]),
			"owner": owner,
			"tier": ping_tier,
			"pos": Vector2(sl["pos"]),
			"ping_radius": ping_r,
			"phase": float(idx) * 0.95,
			"fouled": fouled,
			"fouled_by": fouled_by,
		})
	return out
