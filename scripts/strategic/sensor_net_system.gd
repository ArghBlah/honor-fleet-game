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
		"upgrade_days": 12.0,
	},
	2: {
		"label": "Sector Early-Warning Grid",
		"short": "T2 Grid",
		"sat_count": 4,
		"ping_radius": 126.0,
		"monthly_upkeep": 20,
		"upgrade_cr": 160,
		"upgrade_spares": 24,
		"upgrade_days": 18.0,
	},
	3: {
		"label": "Core Home-System Constellation",
		"short": "T3 Core Net",
		"sat_count": 7,
		"ping_radius": 152.0,
		"monthly_upkeep": 42,
		"upgrade_cr": 300,
		"upgrade_spares": 42,
		"upgrade_days": 26.0,
	},
}

const REPAIR_COST_CR_PER_SAT := 24
const REPAIR_COST_SPARES_PER_SAT := 4
const REPAIR_DAYS_PER_SAT := 6.0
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


static func sanitize_state(state) -> void:
	init_system_nets(state)


static func effective_sat_count(sys: Dictionary) -> int:
	var tier := clampi(int(sys.get("sensor_net_tier", 0)), 0, MAX_TIER)
	var base_cnt := int(tier_def(tier)["sat_count"])
	var dmg := clampi(int(sys.get("sensor_sats_damaged", 0)), 0, base_cnt)
	return maxi(0, base_cnt - dmg)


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
	return {
		"next_tier": nxt,
		"label": str(td["label"]),
		"cr": int(td["upgrade_cr"]),
		"spares": int(td["upgrade_spares"]),
		"days": float(td["upgrade_days"]),
		"sat_count": int(td["sat_count"]),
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


static func upgrade_sensor_net(state, faction_id: String, sys_id: String) -> Dictionary:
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
	var build_days := float(td["upgrade_days"])
	var emp: Dictionary = state.empires[faction_id]
	if float(emp.get("treasury", 0.0)) < float(cost_cr):
		return {"ok": false, "msg": "Insufficient Treasury (%d Cr required)." % cost_cr}
	if int(emp.get("spares", 0)) < cost_sp:
		return {"ok": false, "msg": "Insufficient Spares (%d Sp required)." % cost_sp}
	emp["treasury"] = float(emp["treasury"]) - float(cost_cr)
	emp["spares"] = int(emp["spares"]) - cost_sp
	var sname := str(sys["name"])
	sys["sensor_work"] = {
		"kind": "upgrade",
		"faction": faction_id,
		"target_tier": nxt,
		"sats_to_deploy": int(td["sat_count"]) - effective_sat_count(sys),
		"days_done": 0.0,
		"days_total": build_days,
		"ship_name": "MV %s Sensor Tender" % sname,
		"target_angle": float(abs(hash(sys_id + "_upg")) % 360) * (PI / 180.0),
	}
	var msg := "%s dispatched MV %s Sensor Tender to deploy Tier %d constellation (%d Cr, %d Sp · %.0fd)." % [
		sname, sname, nxt, cost_cr, cost_sp, build_days
	]
	state.add_log(msg)
	return {"ok": true, "msg": msg, "target_tier": nxt, "days": build_days}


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
		"target_tier": int(sys.get("sensor_net_tier", 1)),
		"sats_to_deploy": dmg,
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
		# 2. Advance active satellite upgrade / repair maintenance tender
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
			work["days_done"] = float(work.get("days_done", 0.0)) + dt_days
			var d_tot := maxf(1.0, float(work.get("days_total", 12.0)))
			if float(work["days_done"]) >= d_tot:
				var w_kind := str(work.get("kind", "upgrade"))
				var sname := str(sys["name"])
				if w_kind == "upgrade":
					var tgt_t := clampi(int(work.get("target_tier", 1)), 1, MAX_TIER)
					sys["sensor_net_tier"] = tgt_t
					sys["sensor_sats_damaged"] = 0
					var td := tier_def(tgt_t)
					state.add_log("%s Sensor Net upgrade complete: Tier %d (%s · %d active satellites online)." % [
						sname, tgt_t, str(td["label"]), int(td["sat_count"])
					])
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


static func build_orrery_satellites(sys: Dictionary, sys_id: String, hl_r: float, prim_r: float, wh_node: Dictionary, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	var tier := clampi(int(sys.get("sensor_net_tier", 0)), 0, MAX_TIER)
	var alive := effective_sat_count(sys)
	if tier <= 0 or alive <= 0:
		return out
	var td := tier_def(tier)
	var ping_r := float(td["ping_radius"])
	var owner := str(sys.get("owner", ""))
	var fouled := float(sys.get("sensor_fouled_days", 0.0)) > 0.01
	var fouled_by := str(sys.get("sensor_fouled_by", ""))

	var slots: Array = []
	var base_rot := rng.randf_range(0.0, TAU)
	if not wh_node.is_empty():
		var wh_p := Vector2(wh_node["pos"])
		var wh_dir := wh_p.normalized() if wh_p.length() > 1.0 else Vector2.RIGHT
		slots.append({"pos": wh_p - wh_dir * 38.0, "role": "Wormhole Picket"})
	var inner_r := clampf(prim_r + 32.0, 92.0, hl_r * 0.56)
	var outer_r := hl_r * 0.82
	if alive <= 2:
		for i in range(alive):
			if slots.size() >= alive:
				break
			var a := base_rot + float(i) * PI
			slots.append({"pos": Vector2.from_angle(a) * clampf(hl_r * 0.60, inner_r, outer_r), "role": "Sector Buoy"})
	else:
		var inner_cnt := 2 if alive >= 4 else 1
		for i in range(inner_cnt):
			if slots.size() >= alive:
				break
			var ia := base_rot + float(i) * (TAU / float(maxi(1, inner_cnt))) + 0.35
			slots.append({"pos": Vector2.from_angle(ia) * inner_r, "role": "Inner Orbit Array"})
		var rem := maxi(0, alive - slots.size())
		for j in range(rem):
			var oa := base_rot + float(j) * (TAU / float(maxi(1, rem))) + rng.randf_range(-0.14, 0.14)
			var orad := outer_r + rng.randf_range(-18.0, 14.0)
			slots.append({"pos": Vector2.from_angle(oa) * orad, "role": "Hyper-Limit Picket"})

	for idx in range(mini(alive, slots.size())):
		var sl: Dictionary = slots[idx]
		out.append({
			"id": "%s_sat_%d" % [sys_id, idx + 1],
			"name": "Recon Buoy #%d (%s)" % [idx + 1, str(sl["role"])],
			"role": str(sl["role"]),
			"owner": owner,
			"tier": tier,
			"pos": Vector2(sl["pos"]),
			"ping_radius": ping_r,
			"phase": float(idx) * 0.95,
			"fouled": fouled,
			"fouled_by": fouled_by,
		})
	return out
