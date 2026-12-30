# Build 112 (Slice 4): Physical Military Logistics Convoys (Escortable & Raidable).
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
class_name LogisticsConvoys
extends RefCounted

const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const BuLogType = preload("res://scripts/strategic/bulog_system.gd")
const OniSystemType = preload("res://scripts/strategic/oni_system.gd")
const FleetSyncType = preload("res://scripts/strategic/fleet_sync.gd")
const MinorPolitiesType = preload("res://scripts/strategic/minor_polities.gd")
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")
const PirateOpsType = preload("res://scripts/strategic/pirate_ops.gd")
const SystemOrreryDataType = preload("res://scripts/strategic/system_orrery_data.gd")

const CONVOY_SPEED_MULT := 0.85
const PAX_SPEED_MULT := 1.15
const COURIER_SPEED_MULT := 1.35
const IN_SYSTEM_BASE_SPEED := 96.0
const ARRIVAL_DOCK_RADIUS := 14.0
const CUSTOM_ORDNANCE_CAP := 400
const CARGO_ORDER := ["missiles", "custom_ordnance", "spares", "personnel", "mixed"]

const CARGO_LOAD_DAYS := {
	"personnel": 3.0,
	"spares": 4.0,
	"missiles": 5.0,
	"mixed": 6.0,
	"custom_ordnance": 5.0,
	"officer_transfer": 1.5,
	"crew_transfer": 1.5,
	"admiral_transfer": 1.5,
	"resupply_courier": 0.0,
	"polity_delivery": 3.0,
	"polity_feeder": 2.0,
}


static func compute_load_days(cargo_kind: String, manifest: Dictionary = {}) -> float:
	if cargo_kind == "custom_ordnance":
		var tot := MissileTypesType.total_stocks(manifest)
		var spec_cnt := int(manifest.get("stealth", 0)) + int(manifest.get("ew", 0)) + int(manifest.get("extended", 0))
		# Scale 3.0..8.0 days by total volume & delicate specialty warhead handling
		return snappedf(clampf(2.5 + float(tot) * 0.011 + (1.5 if spec_cnt > 0 else 0.0), 3.0, 8.0), 0.5)
	return float(CARGO_LOAD_DAYS.get(cargo_kind, 4.0))

const CARGO_PACKAGES := {
	"missiles": {
		"label": "Standard Munitions Convoy",
		"ship_class": "starhauler",
		"missiles": 300,
		"spares": 0,
		"crew": 0,
		"desc": "300 Standard Missiles carried by a Starhauler freighter (rearms magazines & countermissiles).",
	},
	"custom_ordnance": {
		"label": "Custom Specialty Ordnance Manifest",
		"ship_class": "starhauler",
		"missiles": 0,
		"spares": 0,
		"crew": 0,
		"desc": "Load exact quantities of Standard, Extended, Stealth, EW & Probe missiles (up to 400 rounds) for precision front-line delivery!",
	},
	"spares": {
		"label": "Spares & Repair Convoy",
		"ship_class": "starhauler",
		"missiles": 0,
		"spares": 75,
		"crew": 0,
		"desc": "75 Spares carried by a Starhauler freighter (performs +35% field hull repair).",
	},
	"personnel": {
		"label": "Personnel Replacement Convoy",
		"ship_class": "pegasus",
		"missiles": 0,
		"spares": 0,
		"crew": 60,
		"desc": "60 Trained Ratings aboard a Pegasus transport (restores battle crew losses).",
	},
	"mixed": {
		"label": "Mixed Fleet Resupply",
		"ship_class": "daedalus",
		"missiles": 200,
		"spares": 45,
		"crew": 30,
		"desc": "200 Standard Missiles + 45 Spares + 30 Ratings aboard a Daedalus Tender.",
	},
	"officer_transfer": {
		"label": "BuPers Officer PAX Shuttle",
		"ship_class": "pegasus",
		"missiles": 0,
		"spares": 0,
		"crew": 0,
		"desc": "High-speed Pegasus personnel courier carrying a commissioned officer to a forward warship.",
	},
	"crew_transfer": {
		"label": "BuPers Crew Replacement PAX Shuttle",
		"ship_class": "pegasus",
		"missiles": 0,
		"spares": 0,
		"crew": 0,
		"desc": "High-speed Pegasus personnel shuttle carrying replacement ratings to a forward warship.",
	},
	"admiral_transfer": {
		"label": "BuPers Flag Officer PAX Shuttle",
		"ship_class": "pegasus",
		"missiles": 0,
		"spares": 0,
		"crew": 0,
		"desc": "High-speed Pegasus courier carrying a Rear Admiral to hoist their flag aboard a forward fleet.",
	},
	"resupply_courier": {
		"label": "Post-Battle Resupply Courier",
		"ship_class": "pegasus",
		"missiles": 0,
		"spares": 0,
		"crew": 0,
		"desc": "High-speed dispatch boat carrying a post-battle resupply request to the nearest friendly BuLog depot.",
	},
	"polity_delivery": {
		"label": "Minor Polity Supply Transport",
		"ship_class": "starhauler",
		"missiles": 0,
		"spares": 0,
		"crew": 0,
		"desc": "Dedicated Starhauler freighter fulfilling a Minor Polity supply request from your nearest depot.",
	},
	"polity_feeder": {
		"label": "Depot Consolidation Transport",
		"ship_class": "starhauler",
		"missiles": 0,
		"spares": 0,
		"crew": 0,
		"desc": "Inter-depot feeder freighter shipping supplies to the nearest staging depot to consolidate a Minor Polity delivery.",
	},
}


static func cargo_summary(convoy: Dictionary) -> String:
	var ckind := str(convoy.get("cargo_kind", ""))
	if ckind == "resupply_courier":
		return "Dispatch: %s resupply req." % str(convoy.get("requested_cargo", "mixed")).capitalize()
	if ckind == "officer_transfer":
		var od: Dictionary = convoy.get("officer_data", {})
		return "PAX: %s (%s)" % [str(od.get("name", "Officer")), str(od.get("role", "CO"))]
	if ckind == "admiral_transfer":
		var ad: Dictionary = convoy.get("officer_data", {})
		return "PAX: RADM %s (%s)" % [str(ad.get("name", "Admiral")), str(ad.get("doctrine_label", "Flag"))]
	if ckind == "crew_transfer":
		return "PAX: %d Ratings" % int(convoy.get("crew", 0))
	var bits := PackedStringArray()
	var man: Dictionary = convoy.get("missile_manifest", {})
	if not man.is_empty():
		var m_bits := PackedStringArray()
		for mt in MissileTypesType.ORDER:
			var cnt := int(man.get(mt, 0))
			if cnt > 0:
				var tag := "Std" if mt == "standard" else MissileTypesType.short_tag(mt)
				m_bits.append("%d %s" % [cnt, tag])
		if not m_bits.is_empty():
			bits.append(" ".join(m_bits))
	else:
		var m := int(convoy.get("missiles", 0))
		if m > 0:
			bits.append("%d Msl" % m)
	var s := int(convoy.get("spares", 0))
	var c := int(convoy.get("crew", 0))
	if s > 0:
		bits.append("%d Spr" % s)
	if c > 0:
		bits.append("%d Crew" % c)
	return " · ".join(bits) if not bits.is_empty() else "Empty"


static func _convoy_leg_days(state, from_s: String, next_s: String, faction_id: String, base_speed_mult: float, is_pax: bool) -> Dictionary:
	var leg: Dictionary = state.leg_travel_days(from_s, next_s, faction_id)
	var raw_d := float(leg["days"])
	if raw_d == INF:
		return {"days": INF, "wormhole": false}
	if bool(leg["wormhole"]):
		return {"days": raw_d, "wormhole": true}
	var boons: Dictionary = MinorPolitiesType.boons_for(state, faction_id)
	var boon_spd := float(boons.get("convoy_speed_mult", 1.0))
	var eff_spd := maxf(0.25, base_speed_mult * boon_spd)
	var min_d := 1.2 if is_pax else 1.5
	return {"days": maxf(min_d, raw_d / eff_spd), "wormhole": false}


static func estimate_route_days(state, faction_id: String, origin_sys_id: String, route: Array, base_speed_mult: float, is_pax: bool, load_days: float = 0.0) -> float:
	var tot := maxf(0.0, load_days)
	var cur := origin_sys_id
	for hop in route:
		var nxt := str(hop)
		var leg := _convoy_leg_days(state, cur, nxt, faction_id, base_speed_mult, is_pax)
		if float(leg["days"]) == INF:
			return INF
		tot += float(leg["days"])
		cur = nxt
	return tot


static func remaining_convoy_eta_days(state, cnv: Dictionary) -> float:
	var fid := str(cnv.get("faction", ""))
	var is_pax := bool(cnv.get("is_pax", false))
	var base_spd := float(cnv.get("speed_mult", PAX_SPEED_MULT if is_pax else CONVOY_SPEED_MULT))
	var rem := 0.0
	var st_s := str(cnv.get("status", "transit"))
	if st_s == "approaching":
		var raw_sp = cnv.get("sys_pos", null)
		var raw_tp = cnv.get("approach_target_pos", null)
		if typeof(raw_sp) == TYPE_VECTOR2 and typeof(raw_tp) == TYPE_VECTOR2:
			var dist_a: float = (raw_sp as Vector2).distance_to(raw_tp as Vector2)
			var spd_a: float = maxf(24.0, IN_SYSTEM_BASE_SPEED * maxf(0.5, base_spd))
			return snappedf(maxf(0.1, dist_a / spd_a), 0.1)
		return 1.5
	if st_s == "consolidating":
		var max_f := 0.0
		for fcid_raw in (cnv.get("pending_feeder_ids", []) as Array):
			var fcid := str(fcid_raw)
			if state.convoys.has(fcid):
				max_f = maxf(max_f, remaining_convoy_eta_days(state, state.convoys[fcid]))
		rem += max_f + 1.5
	elif st_s == "loading":
		rem += maxf(0.0, float(cnv.get("load_days_left", 0.0)))
	var cur := str(cnv.get("system_id", ""))
	var t_to := str(cnv.get("transit_to", ""))
	if t_to != "":
		rem += maxf(0.0, float(cnv.get("transit_days", 0.0)) - float(cnv.get("transit_progress", 0.0)))
		cur = t_to
	var route: Array = cnv.get("route", [])
	for hop in route:
		var nxt := str(hop)
		var leg := _convoy_leg_days(state, cur, nxt, fid, base_spd, is_pax)
		if float(leg["days"]) != INF:
			rem += float(leg["days"])
		cur = nxt
	# Account for physical in-system docking approach from Hyper-Limit to destination
	if t_to != "" or not route.is_empty():
		rem += 2.2 / maxf(0.5, base_spd)
	return snappedf(rem, 0.1)


static func dispatch_personnel_transport(state, faction_id: String, origin_sys_id: String, kind: String, target_fleet_id: String, target_ship_uid: String, officer_data: Dictionary = {}, crew_count: int = 0) -> Dictionary:
	if not state.empires.has(faction_id) or not state.systems.has(origin_sys_id):
		return {"ok": false, "msg": "Invalid origin system or faction."}
	if kind != "officer_transfer" and kind != "crew_transfer":
		return {"ok": false, "msg": "Invalid personnel transport kind."}
	if target_fleet_id == "" or not state.fleets.has(target_fleet_id):
		return {"ok": false, "msg": "Target fleet no longer exists."}
	var tflt: Dictionary = state.fleets[target_fleet_id]
	if str(tflt.get("faction", "")) != faction_id:
		return {"ok": false, "msg": "Target fleet must belong to your empire."}
	var dest_sys := str(tflt["transit_to"]) if str(tflt.get("transit_to", "")) != "" else str(tflt.get("system_id", ""))
	if dest_sys == "" or not state.systems.has(dest_sys):
		return {"ok": false, "msg": "Target fleet has no valid destination system."}
	var path: Array = [] if dest_sys == origin_sys_id else state.shortest_path(origin_sys_id, dest_sys, faction_id)
	if dest_sys != origin_sys_id and path.is_empty():
		return {"ok": false, "msg": "No hyper-lane route exists for PAX shuttle."}
	var orig_sys: Dictionary = state.systems[origin_sys_id]
	var cid_num := int(state.next_convoy_id)
	state.next_convoy_id = cid_num + 1
	var cid := "cnv_%d" % cid_num
	var uid := "ship_%d" % int(state.next_ship_uid)
	state.next_ship_uid = int(state.next_ship_uid) + 1
	var fdef: Dictionary = state.FACTION_DEFS.get(faction_id, state.FACTION_DEFS["neutral"])
	var short_tag := str(fdef.get("short", "NAV"))
	var shuttle := {
		"uid": uid,
		"name": "%s PAX %d" % [short_tag, cid_num],
		"class_id": "pegasus",
		"hull_pct": 100.0,
		"mag_pct": 100.0,
		"cm_pct": 100.0,
		"impeller_damage": 0,
		"kills": 0,
	}
	var origin_pos := Vector2(orig_sys["pos"])
	var load_d := float(CARGO_LOAD_DAYS.get(kind, 1.5))
	var convoy := {
		"id": cid,
		"name": "%s PAX #%d" % [short_tag, cid_num],
		"faction": faction_id,
		"cargo_kind": kind,
		"is_pax": true,
		"speed_mult": PAX_SPEED_MULT,
		"target_ship_uid": target_ship_uid,
		"officer_data": officer_data.duplicate(true),
		"missiles": 0,
		"missile_manifest": {},
		"spares": 0,
		"crew": maxi(0, crew_count),
		"origin_sys_id": origin_sys_id,
		"system_id": origin_sys_id,
		"target_fleet_id": target_fleet_id,
		"target_sys_id": dest_sys,
		"escort_fleet_id": "",
		"auto_repeat": false,
		"status": "loading",
		"load_days_total": load_d,
		"load_days_left": load_d,
		"route": path,
		"transit_from": "",
		"transit_to": "",
		"transit_progress": 0.0,
		"transit_days": 0.0,
		"transit_wormhole": false,
		"world_pos": origin_pos,
		"ships": [shuttle],
	}
	state.convoys[cid] = convoy
	var eta := estimate_route_days(state, faction_id, origin_sys_id, path, PAX_SPEED_MULT, true, load_d)
	var dst_name := str((state.systems[dest_sys] as Dictionary)["name"])
	if faction_id == str(state.player_faction):
		state.add_log("BuPers PAX BOARDING: %s [%s] embarking at %s -> %s (~%.1fd)." % [
			str(convoy["name"]), cargo_summary(convoy), str(orig_sys["name"]), dst_name, eta], "info")
	return {
		"ok": true,
		"convoy": convoy,
		"convoy_id": cid,
		"load_days": load_d,
		"eta_days": eta,
		"msg": "%s embarking at %s -> %s (~%.1fd)." % [str(convoy["name"]), str(orig_sys["name"]), dst_name, eta],
	}


static func dispatch_admiral_transport(state, faction_id: String, origin_sys_id: String, target_fleet_id: String, adm_data: Dictionary) -> Dictionary:
	if not state.empires.has(faction_id) or not state.systems.has(origin_sys_id):
		return {"ok": false, "msg": "Invalid origin system or faction."}
	if target_fleet_id == "" or not state.fleets.has(target_fleet_id):
		return {"ok": false, "msg": "Target fleet no longer exists."}
	var tflt: Dictionary = state.fleets[target_fleet_id]
	if str(tflt.get("faction", "")) != faction_id:
		return {"ok": false, "msg": "Target fleet must belong to your empire."}
	var dest_sys := str(tflt["transit_to"]) if str(tflt.get("transit_to", "")) != "" else str(tflt.get("system_id", ""))
	if dest_sys == "" or not state.systems.has(dest_sys):
		return {"ok": false, "msg": "Target fleet has no valid destination system."}
	var path: Array = [] if dest_sys == origin_sys_id else state.shortest_path(origin_sys_id, dest_sys, faction_id)
	if dest_sys != origin_sys_id and path.is_empty():
		return {"ok": false, "msg": "No hyper-lane route exists for Admiral PAX shuttle."}
	var orig_sys: Dictionary = state.systems[origin_sys_id]
	var cid_num := int(state.next_convoy_id)
	state.next_convoy_id = cid_num + 1
	var cid := "cnv_%d" % cid_num
	var uid := "ship_%d" % int(state.next_ship_uid)
	state.next_ship_uid = int(state.next_ship_uid) + 1
	var fdef: Dictionary = state.FACTION_DEFS.get(faction_id, state.FACTION_DEFS["neutral"])
	var short_tag := str(fdef.get("short", "NAV"))
	var shuttle := {
		"uid": uid,
		"name": "%s Flag PAX %d" % [short_tag, cid_num],
		"class_id": "pegasus",
		"hull_pct": 100.0,
		"mag_pct": 100.0,
		"cm_pct": 100.0,
		"impeller_damage": 0,
		"kills": 0,
	}
	var origin_pos := Vector2(orig_sys["pos"])
	var load_d := float(CARGO_LOAD_DAYS.get("admiral_transfer", 1.5))
	var clean_adm: Dictionary = adm_data.duplicate(true)
	BuPersType.build_admiral_doctrine(clean_adm)
	var convoy := {
		"id": cid,
		"name": "%s Flag PAX #%d" % [short_tag, cid_num],
		"faction": faction_id,
		"cargo_kind": "admiral_transfer",
		"is_pax": true,
		"speed_mult": PAX_SPEED_MULT,
		"target_ship_uid": "",
		"officer_data": clean_adm,
		"missiles": 0,
		"missile_manifest": {},
		"spares": 0,
		"crew": 0,
		"origin_sys_id": origin_sys_id,
		"system_id": origin_sys_id,
		"target_fleet_id": target_fleet_id,
		"target_sys_id": dest_sys,
		"escort_fleet_id": "",
		"auto_repeat": false,
		"status": "loading",
		"load_days_total": load_d,
		"load_days_left": load_d,
		"route": path,
		"transit_from": "",
		"transit_to": "",
		"transit_progress": 0.0,
		"transit_days": 0.0,
		"transit_wormhole": false,
		"world_pos": origin_pos,
		"ships": [shuttle],
	}
	state.convoys[cid] = convoy
	var eta := estimate_route_days(state, faction_id, origin_sys_id, path, PAX_SPEED_MULT, true, load_d)
	var dst_name := str((state.systems[dest_sys] as Dictionary)["name"])
	if faction_id == str(state.player_faction):
		state.add_log("BuPers PAX BOARDING: %s [%s] embarking at %s -> %s (~%.1fd)." % [
			str(convoy["name"]), cargo_summary(convoy), str(orig_sys["name"]), dst_name, eta], "info")
	return {
		"ok": true,
		"convoy": convoy,
		"convoy_id": cid,
		"load_days": load_d,
		"eta_days": eta,
		"msg": "%s embarking at %s -> %s (~%.1fd)." % [str(convoy["name"]), str(orig_sys["name"]), dst_name, eta],
	}


const AD_HOC_CHARTER_FEE_CR := 45  # Build 142: Charter fee for manual inter-system ad-hoc convoys (0 Cr for post-battle auto-resupply)


static func dispatch_convoy(state, faction_id: String, origin_sys_id: String, cargo_kind: String, target_fleet_id: String = "", target_sys_id: String = "", escort_fleet_id: String = "", auto_repeat: bool = false, custom_missiles: Dictionary = {}, is_auto_resupply: bool = false) -> Dictionary:
	if not state.empires.has(faction_id) or not state.systems.has(origin_sys_id):
		return {"ok": false, "msg": "Invalid origin system or faction."}
	var orig_sys: Dictionary = state.systems[origin_sys_id]
	if str(orig_sys.get("owner", "")) != faction_id:
		return {"ok": false, "msg": "Convoys must depart from a star system you control."}
	if not CARGO_PACKAGES.has(cargo_kind):
		return {"ok": false, "msg": "Unknown supply cargo package."}
	var dest_sys := target_sys_id
	var dest_label := ""
	if target_fleet_id != "":
		if not state.fleets.has(target_fleet_id):
			return {"ok": false, "msg": "Target fleet no longer exists."}
		var tflt: Dictionary = state.fleets[target_fleet_id]
		if str(tflt.get("faction", "")) != faction_id:
			return {"ok": false, "msg": "Target fleet must belong to your empire."}
		dest_sys = str(tflt["transit_to"]) if str(tflt.get("transit_to", "")) != "" else str(tflt.get("system_id", ""))
		dest_label = str(tflt["name"])
	if dest_sys == "" or not state.systems.has(dest_sys):
		return {"ok": false, "msg": "Select a valid destination fleet or star system."}
	if dest_sys == origin_sys_id and target_fleet_id == "":
		return {"ok": false, "msg": "Destination system is already the convoy origin."}
	var path: Array = [] if dest_sys == origin_sys_id else state.shortest_path(origin_sys_id, dest_sys, faction_id)
	if dest_sys != origin_sys_id and path.is_empty():
		return {"ok": false, "msg": "No hyper-lane route exists to that destination."}
	# Optional escort validation
	var clean_escort := ""
	if escort_fleet_id != "":
		if not state.fleets.has(escort_fleet_id):
			return {"ok": false, "msg": "Selected escort fleet not found."}
		var eflt: Dictionary = state.fleets[escort_fleet_id]
		if str(eflt.get("faction", "")) != faction_id:
			return {"ok": false, "msg": "Escort fleet must belong to your empire."}
		if str(eflt.get("transit_to", "")) != "" or str(eflt.get("system_id", "")) != origin_sys_id:
			return {"ok": false, "msg": "Escort fleet must be stationed at %s to join the convoy." % str(orig_sys["name"])}
		for sh in (eflt.get("ships", []) as Array):
			if bool((sh as Dictionary).get("refitting", false)):
				return {"ok": false, "msg": "Escort fleet cannot depart while a ship is in drydock refit."}
		clean_escort = escort_fleet_id
	var pkg: Dictionary = CARGO_PACKAGES[cargo_kind]
	var emp: Dictionary = state.empires[faction_id]
	var emp_stocks := BuLogType.ensure_missile_stocks(emp)
	var bp: Dictionary = BuPersType.ensure_empire_bupers(state, faction_id)
	var manifest := MissileTypesType.empty_stocks()
	if cargo_kind == "custom_ordnance":
		var custom_tot := 0
		for mt in MissileTypesType.ORDER:
			var q := maxi(0, int(custom_missiles.get(mt, 0)))
			manifest[mt] = q
			custom_tot += q
		if custom_tot <= 0:
			return {"ok": false, "msg": "Load at least 1 missile onto the Custom Ordnance Convoy."}
		if custom_tot > CUSTOM_ORDNANCE_CAP:
			return {"ok": false, "msg": "Freighter ordnance manifest exceeds %d-missile capacity." % CUSTOM_ORDNANCE_CAP}
		for mt in MissileTypesType.ORDER:
			var q2 := int(manifest[mt])
			if q2 > int(emp_stocks.get(mt, 0)):
				return {"ok": false, "msg": "Need %d %s missiles in empire stockpile (have %d)." % [
					q2, MissileTypesType.display_name(mt), int(emp_stocks.get(mt, 0))]}
	else:
		manifest["standard"] = int(pkg["missiles"])
	var req_m := MissileTypesType.total_stocks(manifest)
	var req_s := int(pkg["spares"])
	var req_c := int(pkg["crew"])
	if cargo_kind != "custom_ordnance" and req_m > 0 and int(emp["missiles"]) < req_m:
		return {"ok": false, "msg": "Need %d Missiles in stockpile to load this convoy." % req_m}
	if int(emp["spares"]) < req_s:
		return {"ok": false, "msg": "Need %d Spares in stockpile to load this convoy." % req_s}
	if int(bp["crew_pool"]) < req_c:
		return {"ok": false, "msg": "Need %d trained Crew Ratings in BuPers pool." % req_c}
	var charter_fee := 0 if (is_auto_resupply or dest_sys == origin_sys_id or faction_id != str(state.player_faction)) else AD_HOC_CHARTER_FEE_CR
	if charter_fee > 0 and float(emp.get("treasury", 0.0)) < float(charter_fee):
		return {"ok": false, "msg": "Need %d Cr charter fee for an ad-hoc inter-system supply convoy." % charter_fee}
	if charter_fee > 0:
		emp["treasury"] = float(emp["treasury"]) - float(charter_fee)
	if cargo_kind == "custom_ordnance":
		for mt in MissileTypesType.ORDER:
			BuLogType.take_empire_missiles(emp, mt, int(manifest[mt]))
	elif req_m > 0:
		# Draw Standard first, spilling over to other stocks only if Standard is short
		var rem_m := req_m
		manifest = MissileTypesType.empty_stocks()
		for mt in MissileTypesType.ORDER:
			if rem_m <= 0:
				break
			var tk := BuLogType.take_empire_missiles(emp, mt, rem_m)
			manifest[mt] = tk
			rem_m -= tk
	emp["spares"] = int(emp["spares"]) - req_s
	bp["crew_pool"] = int(bp["crew_pool"]) - req_c

	var cid_num := int(state.next_convoy_id)
	state.next_convoy_id = cid_num + 1
	var cid := "cnv_%d" % cid_num
	var uid := "ship_%d" % int(state.next_ship_uid)
	state.next_ship_uid = int(state.next_ship_uid) + 1
	var fdef: Dictionary = state.FACTION_DEFS.get(faction_id, state.FACTION_DEFS["neutral"])
	var short_tag := str(fdef.get("short", "NAV"))
	var freighter := {
		"uid": uid,
		"name": "%s Supply %d" % [short_tag, cid_num],
		"class_id": str(pkg["ship_class"]),
		"hull_pct": 100.0,
		"mag_pct": 100.0,
		"cm_pct": 100.0,
		"impeller_damage": 0,
		"kills": 0,
	}
	var origin_pos := Vector2(orig_sys["pos"])
	var load_d := compute_load_days(cargo_kind, manifest)
	if dest_sys == origin_sys_id and target_fleet_id != "":
		load_d = minf(load_d, 2.0) # Short in-system orbital tender transfer
	var convoy := {
		"id": cid,
		"name": "%s Convoy #%d" % [short_tag, cid_num],
		"faction": faction_id,
		"cargo_kind": cargo_kind,
		"missiles": req_m,
		"missile_manifest": manifest,
		"spares": req_s,
		"crew": req_c,
		"origin_sys_id": origin_sys_id,
		"system_id": origin_sys_id,
		"target_fleet_id": target_fleet_id,
		"target_sys_id": dest_sys,
		"escort_fleet_id": clean_escort,
		"auto_repeat": auto_repeat,
		"status": "loading", # "loading" | "transit"
		"load_days_total": load_d,
		"load_days_left": load_d,
		"route": path,
		"transit_from": "",
		"transit_to": "",
		"transit_progress": 0.0,
		"transit_days": 0.0,
		"transit_wormhole": false,
		"world_pos": origin_pos,
		"ships": [freighter],
	}
	state.convoys[cid] = convoy
	if dest_label == "":
		dest_label = str((state.systems[dest_sys] as Dictionary)["name"])
	if faction_id == str(state.player_faction):
		var esc_txt := " (Escort: %s)" % str((state.fleets[clean_escort] as Dictionary)["name"]) if clean_escort != "" else " (Unescorted)"
		state.add_log("BuLog CONVOY LOADING: %s taking on [%s] at %s (%.1fd to load -> %s)%s." % [
			str(convoy["name"]), cargo_summary(convoy), str(orig_sys["name"]), load_d, dest_label, esc_txt], "econ")
	return {"ok": true, "convoy": convoy, "convoy_id": cid, "load_days": load_d, "msg": "%s loading cargo at %s (%.1fd before departure -> %s)." % [
		str(convoy["name"]), str(orig_sys["name"]), load_d, dest_label]}


# Build 131: Determine what post-battle resupply package a fleet needs ("" if healthy).
static func fleet_resupply_need(flt: Dictionary) -> String:
	var ships: Array = flt.get("ships", []) as Array
	if ships.is_empty():
		return ""
	var mag_sum: float = 0.0
	var hull_sum: float = 0.0
	var cm_sum: float = 0.0
	var crew_sum: float = 0.0
	for sh_i in ships:
		var sh: Dictionary = sh_i
		mag_sum += float(sh.get("mag_pct", 100.0))
		hull_sum += float(sh.get("hull_pct", 100.0))
		cm_sum += float(sh.get("cm_pct", 100.0))
		crew_sum += float(sh.get("crew_pct", 100.0))
	var n: float = float(ships.size())
	var avg_mag: float = mag_sum / n
	var avg_hull: float = hull_sum / n
	var avg_cm: float = cm_sum / n
	var avg_crew: float = crew_sum / n
	var need_ord: bool = avg_mag < 92.0 or avg_cm < 90.0
	var need_rep: bool = avg_hull < 92.0
	var need_crew: bool = avg_crew < 92.0
	if not need_ord and not need_rep and not need_crew:
		return ""
	if (need_ord and need_rep) or need_crew:
		return "mixed"
	return "missiles" if need_ord else "spares"


# Build 131: Find the nearest reachable friendly BuLog depot system (excluding from_sys_id).
static func find_nearest_friendly_depot(state, faction_id: String, from_sys_id: String) -> Dictionary:
	if not state.systems.has(from_sys_id):
		return {"ok": false}
	var best_sid: String = ""
	var best_path: Array = []
	var best_days: float = INF
	var best_tier: int = -1
	for sid_k in state.systems.keys():
		var sid: String = str(sid_k)
		if sid == from_sys_id:
			continue
		var sys_d: Dictionary = state.systems[sid]
		if str(sys_d.get("owner", "")) != faction_id:
			continue
		var path: Array = state.shortest_path(from_sys_id, sid, faction_id)
		if path.is_empty():
			continue
		var tot_days: float = 0.0
		var prev: String = from_sys_id
		var valid: bool = true
		for hop in path:
			var hs: String = str(hop)
			var leg: Dictionary = _convoy_leg_days(state, prev, hs, faction_id, COURIER_SPEED_MULT, false)
			if float(leg["days"]) == INF:
				valid = false
				break
			tot_days += float(leg["days"])
			prev = hs
		if not valid:
			continue
		var tier: int = int(sys_d.get("depot_level", 1)) + (2 if bool(sys_d.get("shipyard", false)) else 0)
		if tot_days < best_days - 0.05 or (absf(tot_days - best_days) <= 0.05 and tier > best_tier):
			best_days = tot_days
			best_sid = sid
			best_path = path
			best_tier = tier
	if best_sid == "":
		return {"ok": false}
	return {"ok": true, "depot_sys_id": best_sid, "path": best_path, "days": best_days}


# Build 359: Deterministic per-depot local stock partition of empire spares or standard missiles.
# Respects explicit sys["depot_spares"] / sys["depot_missiles"] overrides when present; otherwise
# allocates the empire stockpile across unblocked friendly depots proportionally by depot tier capacity.
static func depot_stock_allocations(state, faction_id: String, resource_kind: String) -> Dictionary:
	var alloc := {}
	if not state.empires.has(faction_id):
		return alloc
	var emp: Dictionary = state.empires[faction_id]
	var is_spares := (resource_kind == "spares")
	var override_key := "depot_spares" if is_spares else "depot_missiles"
	var total_stock := int(emp.get("spares", 0)) if is_spares else int((emp.get("missile_stocks", {}) as Dictionary).get("standard", int(emp.get("missiles", 0))))
	var depots: Array = []
	var any_override := false
	var cap_sid := ""
	for sid_k in state.systems.keys():
		var sid := str(sid_k)
		var sys_d: Dictionary = state.systems[sid]
		if str(sys_d.get("owner", "")) != faction_id:
			continue
		if bool(sys_d.get("capital", false)):
			cap_sid = sid
		if str(sys_d.get("blockaded_by", "")) != "":
			continue
		var lv := int(sys_d.get("depot_level", 0))
		var has_yard := bool(sys_d.get("shipyard", false))
		if sys_d.has(override_key):
			any_override = true
		if lv >= 1 or has_yard or sys_d.has(override_key):
			var cap_w := float(BuLogType.DEPOT_TIER_SPARES_CAP.get(maxi(1, lv), 200)) if is_spares else float(BuLogType.DEPOT_TIER_MISSILE_CAP.get(maxi(1, lv), 1200))
			if has_yard:
				cap_w *= 1.35
			depots.append({"sys_id": sid, "weight": cap_w, "override": int(sys_d.get(override_key, -1)) if sys_d.has(override_key) else -1})
	if depots.is_empty() and cap_sid != "":
		var cap_d: Dictionary = state.systems[cap_sid]
		if str(cap_d.get("blockaded_by", "")) == "":
			depots.append({"sys_id": cap_sid, "weight": 1.0, "override": int(cap_d.get(override_key, -1)) if cap_d.has(override_key) else -1})
	if depots.is_empty():
		return alloc
	if any_override:
		for d_item in depots:
			var dd: Dictionary = d_item
			alloc[str(dd["sys_id"])] = maxi(0, int(dd["override"])) if int(dd["override"]) >= 0 else 0
		return alloc
	var sum_w := 0.0
	for d_item in depots:
		sum_w += float((d_item as Dictionary)["weight"])
	var assigned := 0
	var best_w_sid := str((depots[0] as Dictionary)["sys_id"])
	var best_w := -1.0
	for d_item in depots:
		var dd: Dictionary = d_item
		var dsid := str(dd["sys_id"])
		var dw := float(dd["weight"])
		var share := int(floor(float(total_stock) * (dw / maxf(0.001, sum_w))))
		alloc[dsid] = share
		assigned += share
		if dw > best_w:
			best_w = dw
			best_w_sid = dsid
	if assigned < total_stock and alloc.has(best_w_sid):
		alloc[best_w_sid] = int(alloc[best_w_sid]) + (total_stock - assigned)
	return alloc


# Build 359: Rank all reachable unblocked friendly depots by transit days to target_sys_id (nearest first).
static func ranked_depots_for_target(state, faction_id: String, target_sys_id: String, resource_kind: String) -> Array:
	var out: Array = []
	if not state.systems.has(target_sys_id):
		return out
	var alloc := depot_stock_allocations(state, faction_id, resource_kind)
	for sid_k in alloc.keys():
		var sid := str(sid_k)
		if sid == target_sys_id:
			continue
		var path: Array = state.shortest_path(sid, target_sys_id, faction_id)
		if path.is_empty():
			continue
		var tot_days := 0.0
		var prev := sid
		var valid := true
		for hop in path:
			var hs := str(hop)
			var leg := _convoy_leg_days(state, prev, hs, faction_id, CONVOY_SPEED_MULT, false)
			if float(leg["days"]) == INF:
				valid = false
				break
			tot_days += float(leg["days"])
			prev = hs
		if not valid:
			continue
		var sys_d: Dictionary = state.systems[sid]
		var tier := int(sys_d.get("depot_level", 1)) + (2 if bool(sys_d.get("shipyard", false)) else 0)
		out.append({"sys_id": sid, "days": tot_days, "path": path, "tier": tier, "stock": int(alloc[sid])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := float(a["days"])
		var db := float(b["days"])
		if absf(da - db) > 0.05:
			return da < db
		return int(a["tier"]) > int(b["tier"])
	)
	return out


# Build 359: Check if a Minor Polity fulfillment transport is already consolidating or en route.
static func active_polity_delivery_convoy(state, faction_id: String, target_sys_id: String) -> Dictionary:
	for cid_k in state.convoys.keys():
		var cnv: Dictionary = state.convoys[cid_k]
		if str(cnv.get("faction", "")) == faction_id and str(cnv.get("cargo_kind", "")) == "polity_delivery" and str(cnv.get("polity_target_sys_id", cnv.get("target_sys_id", ""))) == target_sys_id:
			return cnv
	return {}


static func _spawn_polity_convoy(state, faction_id: String, origin_sys_id: String, dest_sys_id: String, cargo_kind: String, spares_amt: int, missiles_amt: int, extra: Dictionary = {}) -> Dictionary:
	var orig_sys: Dictionary = state.systems[origin_sys_id]
	var path: Array = [] if dest_sys_id == origin_sys_id else state.shortest_path(origin_sys_id, dest_sys_id, faction_id)
	var cid_num := int(state.next_convoy_id)
	state.next_convoy_id = cid_num + 1
	var cid := "cnv_%d" % cid_num
	var uid := "ship_%d" % int(state.next_ship_uid)
	state.next_ship_uid = int(state.next_ship_uid) + 1
	var fdef: Dictionary = state.FACTION_DEFS.get(faction_id, state.FACTION_DEFS["neutral"])
	var short_tag := str(fdef.get("short", "NAV"))
	var manifest := MissileTypesType.empty_stocks()
	manifest["standard"] = maxi(0, missiles_amt)
	var freighter := {
		"uid": uid,
		"name": "%s Supply %d" % [short_tag, cid_num],
		"class_id": "starhauler",
		"hull_pct": 100.0,
		"mag_pct": 100.0,
		"cm_pct": 100.0,
		"impeller_damage": 0,
		"kills": 0,
	}
	var load_d := float(CARGO_LOAD_DAYS.get(cargo_kind, 3.0))
	var label_prefix := "Feeder" if cargo_kind == "polity_feeder" else "Aid Transport"
	var convoy := {
		"id": cid,
		"name": "%s %s #%d" % [short_tag, label_prefix, cid_num],
		"faction": faction_id,
		"cargo_kind": cargo_kind,
		"missiles": maxi(0, missiles_amt),
		"missile_manifest": manifest,
		"spares": maxi(0, spares_amt),
		"crew": 0,
		"origin_sys_id": origin_sys_id,
		"system_id": origin_sys_id,
		"target_fleet_id": "",
		"target_sys_id": dest_sys_id,
		"escort_fleet_id": "",
		"auto_repeat": false,
		"status": str(extra.get("status", "loading")),
		"load_days_total": load_d,
		"load_days_left": float(extra.get("load_days_left", load_d)),
		"route": path,
		"transit_from": "",
		"transit_to": "",
		"transit_progress": 0.0,
		"transit_days": 0.0,
		"transit_wormhole": false,
		"world_pos": Vector2(orig_sys["pos"]),
		"ships": [freighter],
	}
	for ek in extra.keys():
		convoy[ek] = extra[ek]
	state.convoys[cid] = convoy
	return convoy


static func _deduct_depot_override(state, sys_id: String, resource_kind: String, amt: int) -> void:
	if amt <= 0 or not state.systems.has(sys_id):
		return
	var sys_d: Dictionary = state.systems[sys_id]
	var okey := "depot_spares" if resource_kind == "spares" else "depot_missiles"
	if sys_d.has(okey):
		sys_d[okey] = maxi(0, int(sys_d[okey]) - amt)


# Build 359: Dispatch a physical, interceptable transport to fulfill a Minor Polity spares/missiles request.
# 1) Nearest depot if it has enough; 2) Next nearest depot with enough; 3) Consolidate from multiple
# depots into the nearest staging depot via physical feeder transports, then depart to the polity.
static func dispatch_polity_fulfillment(state, faction_id: String, target_sys_id: String, resource_kind: String, need_amt: int, q_title: String = "Patron Request") -> Dictionary:
	if not state.empires.has(faction_id) or not state.systems.has(target_sys_id):
		return {"ok": false, "msg": "Invalid minor polity or empire."}
	var existing := active_polity_delivery_convoy(state, faction_id, target_sys_id)
	if not existing.is_empty():
		var eta_e := remaining_convoy_eta_days(state, existing)
		return {"ok": false, "msg": "%s is already %s for %s (ETA ~%.0fd)." % [
			str(existing["name"]), "consolidating" if str(existing.get("status", "")) == "consolidating" else "en route",
			str((state.systems[target_sys_id] as Dictionary)["name"]), eta_e]}
	var emp: Dictionary = state.empires[faction_id]
	var is_spares := (resource_kind == "spares")
	var unit_lbl := "Spares" if is_spares else "Standard Missiles"
	var emp_avail := int(emp.get("spares", 0)) if is_spares else int((emp.get("missile_stocks", {}) as Dictionary).get("standard", int(emp.get("missiles", 0))))
	if emp_avail < need_amt:
		return {"ok": false, "msg": "Need %d %s in empire stockpile (have %d)." % [need_amt, unit_lbl, emp_avail]}
	var depots := ranked_depots_for_target(state, faction_id, target_sys_id, resource_kind)
	if depots.is_empty():
		return {"ok": false, "msg": "No unblocked friendly BuLog depot has a hyper-lane route to %s." % str((state.systems[target_sys_id] as Dictionary)["name"])}
	var total_depot_stock := 0
	for d_item in depots:
		total_depot_stock += int((d_item as Dictionary)["stock"])
	if total_depot_stock < need_amt:
		return {"ok": false, "msg": "Reachable unblocked depots hold only %d/%d %s." % [total_depot_stock, need_amt, unit_lbl]}
	# Deduct from empire stockpile now (physical cargo is aboard transports and can be lost in ambush!)
	if is_spares:
		emp["spares"] = maxi(0, int(emp.get("spares", 0)) - need_amt)
	else:
		BuLogType.take_empire_missiles(emp, "standard", need_amt)
	var tgt_name := str((state.systems[target_sys_id] as Dictionary)["name"])
	# Case 1 & 2: Check nearest depot first, then next nearest single depot with enough supply.
	var chosen_idx := -1
	for i in range(depots.size()):
		if int((depots[i] as Dictionary)["stock"]) >= need_amt:
			chosen_idx = i
			break
	if chosen_idx >= 0:
		var chosen: Dictionary = depots[chosen_idx]
		var orig_sid := str(chosen["sys_id"])
		_deduct_depot_override(state, orig_sid, resource_kind, need_amt)
		var sp_a := need_amt if is_spares else 0
		var ms_a := 0 if is_spares else need_amt
		var cnv := _spawn_polity_convoy(state, faction_id, orig_sid, target_sys_id, "polity_delivery", sp_a, ms_a, {
			"polity_target_sys_id": target_sys_id,
			"polity_need_amt": need_amt,
			"polity_resource_kind": resource_kind,
			"polity_quest_title": q_title,
			"intercepted_losses": 0,
		})
		var orig_name := str((state.systems[orig_sid] as Dictionary)["name"])
		var eta_d := remaining_convoy_eta_days(state, cnv)
		var fallback_note := " (nearest depot short; dispatched from next-nearest depot)" if chosen_idx > 0 else ""
		if faction_id == str(state.player_faction):
			state.add_log("POLITY TRANSPORT DISPATCHED: %s loading %d %s at %s -> %s (ETA ~%.0fd)%s. Vulnerable to pirates & hostiles!" % [
				str(cnv["name"]), need_amt, unit_lbl, orig_name, tgt_name, eta_d, fallback_note], "econ")
		return {"ok": true, "mode": "direct", "convoy_id": str(cnv["id"]), "origin_sys_id": orig_sid, "eta_days": eta_d, "msg": "Dispatched %s (%d %s) from %s -> %s (ETA ~%.0fd)%s." % [
			str(cnv["name"]), need_amt, unit_lbl, orig_name, tgt_name, eta_d, fallback_note]}
	# Case 3: No single depot has enough -> consolidate from multiple depots into the nearest staging depot.
	var stage_d: Dictionary = depots[0]
	var stage_sid := str(stage_d["sys_id"])
	var stage_name := str((state.systems[stage_sid] as Dictionary)["name"])
	var stage_amt := mini(need_amt, int(stage_d["stock"]))
	_deduct_depot_override(state, stage_sid, resource_kind, stage_amt)
	var rem_need := need_amt - stage_amt
	var main_sp := stage_amt if is_spares else 0
	var main_ms := 0 if is_spares else stage_amt
	var main_cnv := _spawn_polity_convoy(state, faction_id, stage_sid, target_sys_id, "polity_delivery", main_sp, main_ms, {
		"status": "consolidating",
		"load_days_left": 1.5,
		"polity_target_sys_id": target_sys_id,
		"polity_need_amt": need_amt,
		"polity_resource_kind": resource_kind,
		"polity_quest_title": q_title,
		"pending_feeder_ids": [],
		"intercepted_losses": 0,
	})
	var main_cid := str(main_cnv["id"])
	var feeder_ids: Array = []
	var feeder_names: Array = []
	for j in range(1, depots.size()):
		if rem_need <= 0:
			break
		var fd: Dictionary = depots[j]
		var f_stock := int(fd["stock"])
		if f_stock <= 0:
			continue
		var f_sid := str(fd["sys_id"])
		if state.shortest_path(f_sid, stage_sid, faction_id).is_empty():
			continue
		var take_amt := mini(rem_need, f_stock)
		_deduct_depot_override(state, f_sid, resource_kind, take_amt)
		var f_sp := take_amt if is_spares else 0
		var f_ms := 0 if is_spares else take_amt
		var f_cnv := _spawn_polity_convoy(state, faction_id, f_sid, stage_sid, "polity_feeder", f_sp, f_ms, {
			"consolidate_for_convoy_id": main_cid,
			"polity_target_sys_id": target_sys_id,
			"polity_resource_kind": resource_kind,
		})
		feeder_ids.append(str(f_cnv["id"]))
		feeder_names.append("%s (%d)" % [str((state.systems[f_sid] as Dictionary)["name"]), take_amt])
		rem_need -= take_amt
	main_cnv["pending_feeder_ids"] = feeder_ids
	if feeder_ids.is_empty():
		main_cnv["status"] = "loading"
	var eta_c := remaining_convoy_eta_days(state, main_cnv)
	if faction_id == str(state.player_faction):
		state.add_log("POLITY CONSOLIDATION: No single depot held %d %s — %d feeder(s) [%s] shipping to %s to consolidate %s -> %s (ETA ~%.0fd)." % [
			need_amt, unit_lbl, feeder_ids.size(), ", ".join(feeder_names), stage_name, str(main_cnv["name"]), tgt_name, eta_c], "econ")
	return {"ok": true, "mode": "consolidate", "convoy_id": main_cid, "origin_sys_id": stage_sid, "feeder_ids": feeder_ids, "eta_days": eta_c, "msg": "Consolidating %d %s at %s from %d depot(s) -> %s (ETA ~%.0fd)." % [
		need_amt, unit_lbl, stage_name, feeder_ids.size() + (1 if stage_amt > 0 else 0), tgt_name, eta_c]}


# Build 131: Spawn a physical, interceptable dispatch boat after a battle to carry a resupply
# request to the nearest friendly BuLog depot. If destroyed en route, the depot never receives it.
static func dispatch_post_battle_courier(state, faction_id: String, fleet_id: String) -> Dictionary:
	if not state.empires.has(faction_id) or not state.fleets.has(fleet_id):
		return {"ok": false, "msg": "Invalid faction or fleet."}
	var flt: Dictionary = state.fleets[fleet_id]
	if str(flt.get("faction", "")) != faction_id or (flt.get("ships", []) as Array).is_empty():
		return {"ok": false, "msg": "Fleet unavailable."}
	var cur_sys: String = str(flt.get("system_id", ""))
	if not state.systems.has(cur_sys):
		return {"ok": false, "msg": "Fleet system invalid."}
	if str((state.systems[cur_sys] as Dictionary).get("owner", "")) == faction_id:
		return {"ok": false, "msg": "Fleet is already orbiting a friendly depot."}
	var need: String = fleet_resupply_need(flt)
	if need == "":
		return {"ok": false, "msg": "Fleet does not need resupply."}
	for cid_k in state.convoys.keys():
		var ec: Dictionary = state.convoys[cid_k]
		if bool(ec.get("is_courier", false)) and str(ec.get("requesting_fleet_id", "")) == fleet_id:
			return {"ok": false, "msg": "Resupply courier already en route."}
	var depot_info: Dictionary = find_nearest_friendly_depot(state, faction_id, cur_sys)
	if not bool(depot_info.get("ok", false)):
		return {"ok": false, "msg": "No reachable friendly BuLog depot."}
	var depot_sid: String = str(depot_info["depot_sys_id"])
	var path: Array = (depot_info["path"] as Array).duplicate()
	var cid_num: int = int(state.next_convoy_id)
	state.next_convoy_id = cid_num + 1
	var cid: String = "cnv_%d" % cid_num
	var uid: String = "ship_%d" % int(state.next_ship_uid)
	state.next_ship_uid = int(state.next_ship_uid) + 1
	var fdef: Dictionary = state.FACTION_DEFS.get(faction_id, state.FACTION_DEFS["neutral"])
	var short_tag: String = str(fdef.get("short", "NAV"))
	var dispatch_boat: Dictionary = {
		"uid": uid,
		"name": "%s Dispatch %d" % [short_tag, cid_num],
		"class_id": "pegasus",
		"hull_pct": 100.0,
		"mag_pct": 100.0,
		"cm_pct": 100.0,
		"impeller_damage": 0,
		"kills": 0,
	}
	var orig_sys: Dictionary = state.systems[cur_sys]
	var courier: Dictionary = {
		"id": cid,
		"name": "%s Dispatch #%d" % [short_tag, cid_num],
		"faction": faction_id,
		"cargo_kind": "resupply_courier",
		"is_courier": true,
		"is_pax": false,
		"speed_mult": COURIER_SPEED_MULT,
		"missiles": 0,
		"missile_manifest": {},
		"spares": 0,
		"crew": 0,
		"origin_sys_id": cur_sys,
		"system_id": cur_sys,
		"target_fleet_id": "",
		"target_sys_id": depot_sid,
		"requesting_fleet_id": fleet_id,
		"requesting_sys_id": cur_sys,
		"requested_cargo": need,
		"escort_fleet_id": "",
		"auto_repeat": false,
		"status": "transit",
		"load_days_total": 0.0,
		"load_days_left": 0.0,
		"route": path,
		"transit_from": "",
		"transit_to": "",
		"transit_progress": 0.0,
		"transit_days": 0.0,
		"transit_wormhole": false,
		"world_pos": Vector2(orig_sys["pos"]),
		"ships": [dispatch_boat],
	}
	state.convoys[cid] = courier
	_begin_convoy_leg(state, courier)
	var depot_name: String = str((state.systems[depot_sid] as Dictionary).get("name", depot_sid))
	if faction_id == str(state.player_faction):
		state.add_log("BuLog COURIER: %s dispatched %s from %s -> %s depot (%.1fd ETA, requesting %s)." % [
			str(flt.get("name", fleet_id)), str(courier["name"]), str(orig_sys.get("name", cur_sys)), depot_name, float(depot_info["days"]), need], "econ")
	return {"ok": true, "convoy_id": cid, "convoy": courier, "depot_sys_id": depot_sid, "requested_cargo": need, "eta_days": float(depot_info["days"])}


static func cancel_convoy(state, faction_id: String, convoy_id: String) -> Dictionary:
	if not state.convoys.has(convoy_id):
		return {"ok": false, "msg": "Convoy not found."}
	var cnv: Dictionary = state.convoys[convoy_id]
	if str(cnv.get("faction", "")) != faction_id:
		return {"ok": false, "msg": "Not your convoy."}
	var emp: Dictionary = state.empires[faction_id]
	var bp: Dictionary = BuPersType.ensure_empire_bupers(state, faction_id)
	# Refund 100% if still loading in dock; 80% if already underway in hyperspace!
	var still_loading := str(cnv.get("status", "transit")) == "loading"
	var ref_rate := 1.0 if still_loading else 0.80
	var ckind := str(cnv.get("cargo_kind", ""))
	if ckind == "resupply_courier":
		state.convoys.erase(convoy_id)
		return {"ok": true, "msg": "Recalled dispatch boat %s (resupply request cancelled)." % str(cnv["name"])}
	if ckind == "officer_transfer" or ckind == "admiral_transfer":
		var od: Dictionary = (cnv.get("officer_data", {}) as Dictionary).duplicate(true)
		var orig_s := str(cnv.get("origin_sys_id", BuPersType.capital_of(state, faction_id)))
		if not state.systems.has(orig_s):
			orig_s = BuPersType.capital_of(state, faction_id)
		var off_name := ("RADM %s" % str(od.get("name", "Admiral"))) if ckind == "admiral_transfer" else str(od.get("name", "Officer"))
		if not od.is_empty():
			od["location_sys_id"] = orig_s
			(bp["officer_pool"] as Array).append(od)
		state.convoys.erase(convoy_id)
		var orig_n := str((state.systems.get(orig_s, {}) as Dictionary).get("name", orig_s))
		return {"ok": true, "msg": "Recalled %s (%s returned to BuPers reserve at %s)." % [str(cnv["name"]), off_name, orig_n]}
	if ckind == "crew_transfer":
		var ref_pc := roundi(float(cnv.get("crew", 0)) * ref_rate)
		bp["crew_pool"] = int(bp["crew_pool"]) + ref_pc
		state.convoys.erase(convoy_id)
		return {"ok": true, "msg": "Recalled %s (+%d ratings returned to Crew Pool)." % [str(cnv["name"]), ref_pc]}
	var ref_m := 0
	var man: Dictionary = cnv.get("missile_manifest", {})
	if not man.is_empty():
		for mt in MissileTypesType.ORDER:
			var rm := roundi(float(man.get(mt, 0)) * ref_rate)
			if rm > 0:
				BuLogType.add_empire_missiles(emp, mt, rm)
				ref_m += rm
	else:
		ref_m = roundi(float(cnv.get("missiles", 0)) * ref_rate)
		BuLogType.add_empire_missiles(emp, "standard", ref_m)
	var ref_s := roundi(float(cnv.get("spares", 0)) * ref_rate)
	var ref_c := int(cnv.get("crew", 0))
	emp["spares"] = int(emp["spares"]) + ref_s
	bp["crew_pool"] = int(bp["crew_pool"]) + ref_c
	var esc_id := str(cnv.get("escort_fleet_id", ""))
	if esc_id != "" and state.fleets.has(esc_id):
		(state.fleets[esc_id] as Dictionary)["route"] = []
	state.convoys.erase(convoy_id)
	return {"ok": true, "msg": "Recalled %s (+%d Msl, +%d Spr, +%d Crew returned)." % [str(cnv["name"]), ref_m, ref_s, ref_c]}


static func _begin_convoy_leg(state, cnv: Dictionary) -> void:
	var route: Array = cnv.get("route", [])
	if route.is_empty():
		return
	var from_s := str(cnv.get("system_id", ""))
	var next_s := str(route.pop_front())
	if not state.systems.has(from_s) or not state.systems.has(next_s):
		cnv["route"] = []
		return
	var is_pax := bool(cnv.get("is_pax", false))
	var base_spd := float(cnv.get("speed_mult", PAX_SPEED_MULT if is_pax else CONVOY_SPEED_MULT))
	var leg := _convoy_leg_days(state, from_s, next_s, str(cnv["faction"]), base_spd, is_pax)
	if float(leg["days"]) == INF:
		cnv["route"] = []
		return
	var dur := float(leg["days"])
	cnv["transit_from"] = from_s
	cnv["transit_to"] = next_s
	cnv["transit_wormhole"] = bool(leg["wormhole"])
	cnv["transit_progress"] = 0.0
	cnv["transit_days"] = dur
	# Keep attached escort fleet moving in exact lockstep (only if still valid, stationary here, and not refitting)!
	var esc_id := str(cnv.get("escort_fleet_id", ""))
	if esc_id != "":
		var esc_valid := false
		if state.fleets.has(esc_id):
			var eflt: Dictionary = state.fleets[esc_id]
			if str(eflt.get("faction", "")) == str(cnv.get("faction", "")) and str(eflt.get("system_id", "")) == from_s and str(eflt.get("transit_to", "")) == "":
				var has_refit := false
				for sh_e in (eflt.get("ships", []) as Array):
					if bool((sh_e as Dictionary).get("refitting", false)):
						has_refit = true
						break
				if not has_refit and not (eflt.get("ships", []) as Array).is_empty():
					esc_valid = true
					FleetSyncType.cancel_fleet_sync(eflt)
					eflt["route"] = []
					eflt["transit_from"] = from_s
					eflt["transit_to"] = next_s
					eflt["transit_wormhole"] = bool(leg["wormhole"])
					eflt["transit_progress"] = 0.0
					eflt["transit_days"] = dur
		if not esc_valid:
			cnv["escort_fleet_id"] = ""


static func _finish_and_queue_repeat(state, cid: String, cnv: Dictionary, repeat_specs: Array) -> void:
	_deliver_convoy(state, cnv)
	state.convoys.erase(cid)
	if bool(cnv.get("auto_repeat", false)):
		repeat_specs.append({
			"faction": str(cnv["faction"]),
			"origin": str(cnv["origin_sys_id"]),
			"cargo": str(cnv["cargo_kind"]),
			"fleet_id": str(cnv["target_fleet_id"]),
			"sys_id": str(cnv["target_sys_id"]),
			"manifest": (cnv.get("missile_manifest", {}) as Dictionary).duplicate(true),
		})


static func _launch_repeats(state, repeat_specs: Array) -> void:
	for rspec in repeat_specs:
		var rd: Dictionary = rspec
		dispatch_convoy(state, str(rd["faction"]), str(rd["origin"]), str(rd["cargo"]), str(rd["fleet_id"]), str(rd["sys_id"]), "", true, rd.get("manifest", {}) as Dictionary)
	repeat_specs.clear()


static func _refresh_convoy_target_route(state, cnv: Dictionary, cur_sys: String) -> void:
	var tfid := str(cnv.get("target_fleet_id", ""))
	if bool(cnv.get("is_pax", false)) and str(cnv.get("target_ship_uid", "")) != "":
		var loc: Dictionary = BuPersType.find_ship_by_uid(state, str(cnv["faction"]), str(cnv["target_ship_uid"]))
		if not loc.is_empty():
			tfid = str((loc["fleet"] as Dictionary)["id"])
			cnv["target_fleet_id"] = tfid
	if tfid != "" and state.fleets.has(tfid):
		var tflt: Dictionary = state.fleets[tfid]
		var t_sys := str(tflt["transit_to"]) if str(tflt.get("transit_to", "")) != "" else str(tflt.get("system_id", ""))
		if t_sys != str(cnv.get("target_sys_id", "")) and state.systems.has(t_sys):
			cnv["target_sys_id"] = t_sys
			cnv["route"] = [] if t_sys == cur_sys else state.shortest_path(cur_sys, t_sys, str(cnv["faction"]))


static func _resolve_in_system_target_pos(state, cnv: Dictionary, sys_id: String, orrery: Dictionary) -> Vector2:
	var tfid: String = str(cnv.get("target_fleet_id", ""))
	if tfid != "" and state.fleets.has(tfid):
		var tflt: Dictionary = state.fleets[tfid] as Dictionary
		if str(tflt.get("transit_to", "")) == "" and str(tflt.get("system_id", "")) == sys_id:
			var fsp = tflt.get("sys_pos", null)
			if typeof(fsp) == TYPE_VECTOR2:
				return fsp as Vector2
	var best_pos := Vector2.ZERO
	var best_rank := 99
	for inst_v in (orrery.get("installations", []) as Array):
		if typeof(inst_v) != TYPE_DICTIONARY:
			continue
		var inst: Dictionary = inst_v as Dictionary
		var ik: String = str(inst.get("kind", ""))
		var rank := 99
		if ik == "depot":
			rank = 0
		elif ik == "shipyard":
			rank = 1
		elif ik == "fort":
			rank = 2
		elif ik == "claim_station":
			rank = 3
		if rank < best_rank:
			best_rank = rank
			best_pos = Vector2(inst.get("pos", Vector2.ZERO))
	if best_rank < 99:
		return best_pos
	var planets: Array = orrery.get("planets", []) as Array
	if not planets.is_empty():
		var chosen_p: Dictionary = planets[0] as Dictionary
		for p_v in planets:
			if bool((p_v as Dictionary).get("primary", false)):
				chosen_p = p_v as Dictionary
				break
		return SystemOrreryDataType.planet_pos_at(chosen_p, float(state.day_float))
	return Vector2(float(orrery.get("primary_orbit_r", 120.0)), 0.0)


static func _begin_in_system_approach(state, cnv: Dictionary, arr_sys_id: String, from_sys_id: String, was_wormhole: bool) -> bool:
	var orrery: Dictionary = SystemOrreryDataType.build_system_orrery(state, arr_sys_id)
	if orrery.is_empty():
		return true
	var target_pos: Vector2 = _resolve_in_system_target_pos(state, cnv, arr_sys_id, orrery)
	var hl_r: float = float(orrery.get("hyper_limit_radius", SystemOrreryDataType.HYPER_LIMIT_RADIUS))
	var spawn_pos := Vector2.ZERO
	var existing_sp = cnv.get("sys_pos", null)
	if typeof(existing_sp) == TYPE_VECTOR2 and from_sys_id == "":
		spawn_pos = existing_sp as Vector2
	elif from_sys_id != "" and from_sys_id != arr_sys_id:
		var wh_node: Dictionary = orrery.get("wormhole_node", {}) as Dictionary
		if was_wormhole and not wh_node.is_empty():
			spawn_pos = Vector2(wh_node.get("pos", Vector2.ZERO))
		else:
			var entry_ang: float = float(abs(hash(str(cnv.get("id", arr_sys_id)))) % 360) * (PI / 180.0)
			for ex_v in (orrery.get("hyper_exits", []) as Array):
				var ex: Dictionary = ex_v as Dictionary
				if str(ex.get("to_id", "")) == from_sys_id:
					entry_ang = float(ex.get("angle", entry_ang))
					break
			spawn_pos = Vector2.from_angle(entry_ang + 0.08) * (hl_r - 8.0)
	else:
		# Same-system dispatch: depart from local depot/shipyard/primary planet toward target fleet
		var orig_found := false
		for inst_v in (orrery.get("installations", []) as Array):
			var inst: Dictionary = inst_v as Dictionary
			var ik: String = str(inst.get("kind", ""))
			if ik == "depot" or ik == "shipyard":
				spawn_pos = Vector2(inst.get("pos", Vector2.ZERO))
				orig_found = true
				break
		if not orig_found:
			var planets: Array = orrery.get("planets", []) as Array
			if not planets.is_empty():
				spawn_pos = SystemOrreryDataType.planet_pos_at(planets[0] as Dictionary, float(state.day_float))
			else:
				spawn_pos = Vector2(float(orrery.get("primary_orbit_r", 120.0)), 0.0)
	cnv["status"] = "approaching"
	cnv["sys_pos"] = spawn_pos
	cnv["approach_target_pos"] = target_pos
	cnv["approach_from_sys"] = from_sys_id
	return spawn_pos.distance_to(target_pos) <= ARRIVAL_DOCK_RADIUS


static func step_days(state, dt_days: float) -> Dictionary:
	if dt_days <= 0.0:
		return {}
	var repeat_specs: Array = []
	var cids: Array = state.convoys.keys()
	for raw_cid in cids:
		var cid := str(raw_cid)
		if not state.convoys.has(cid):
			continue
		var cnv: Dictionary = state.convoys[cid]
		var cur_status := str(cnv.get("status", "transit"))
		if cur_status == "consolidating":
			continue
		if cur_status == "approaching":
			var app_sid := str(cnv.get("system_id", ""))
			_refresh_convoy_target_route(state, cnv, app_sid)
			if not (cnv.get("route", []) as Array).is_empty():
				cnv["status"] = "transit"
				cnv.erase("sys_pos")
				cnv.erase("approach_target_pos")
				_begin_convoy_leg(state, cnv)
				continue
			var app_amb := check_convoy_interception_for(state, cid, app_sid)
			if not app_amb.is_empty():
				_launch_repeats(state, repeat_specs)
				return app_amb
			if not state.convoys.has(cid):
				continue
			var orr_a: Dictionary = SystemOrreryDataType.build_system_orrery(state, app_sid)
			var tgt_p: Vector2 = _resolve_in_system_target_pos(state, cnv, app_sid, orr_a)
			var cur_p: Vector2 = cnv["sys_pos"] as Vector2 if typeof(cnv.get("sys_pos", null)) == TYPE_VECTOR2 else tgt_p
			var is_pax_a := bool(cnv.get("is_pax", false))
			var spd_mult_a := clampf(float(cnv.get("speed_mult", PAX_SPEED_MULT if is_pax_a else CONVOY_SPEED_MULT)), 0.5, 2.5)
			var step_dist: float = IN_SYSTEM_BASE_SPEED * spd_mult_a * dt_days
			var next_p: Vector2 = cur_p.move_toward(tgt_p, step_dist)
			cnv["sys_pos"] = next_p
			cnv["approach_target_pos"] = tgt_p
			if next_p.distance_to(tgt_p) <= ARRIVAL_DOCK_RADIUS:
				_finish_and_queue_repeat(state, cid, cnv, repeat_specs)
			continue
		if cur_status == "loading":
			cnv["load_days_left"] = float(cnv.get("load_days_left", 0.0)) - dt_days
			if float(cnv["load_days_left"]) <= 0.0:
				cnv["load_days_left"] = 0.0
				cnv["status"] = "transit"
				# Recompute route in case target fleet moved while loading
				var cur_s := str(cnv.get("system_id", ""))
				var tfid_l := str(cnv.get("target_fleet_id", ""))
				if tfid_l != "" and state.fleets.has(tfid_l):
					var tflt_l: Dictionary = state.fleets[tfid_l]
					var t_sys_l := str(tflt_l["transit_to"]) if str(tflt_l.get("transit_to", "")) != "" else str(tflt_l.get("system_id", ""))
					if state.systems.has(t_sys_l):
						cnv["target_sys_id"] = t_sys_l
						cnv["route"] = [] if t_sys_l == cur_s else state.shortest_path(cur_s, t_sys_l, str(cnv["faction"]))
				if not (cnv.get("route", []) as Array).is_empty():
					_begin_convoy_leg(state, cnv)
					if str(cnv["faction"]) == str(state.player_faction):
						var dst_n := str((state.systems.get(str(cnv["target_sys_id"]), {}) as Dictionary).get("name", "?"))
						state.add_log("BuLog CONVOY DEPARTED: %s finished loading and broke orbit for %s." % [str(cnv["name"]), dst_n], "move")
				else:
					if _begin_in_system_approach(state, cnv, cur_s, "", false):
						_finish_and_queue_repeat(state, cid, cnv, repeat_specs)
			continue
		if str(cnv.get("transit_to", "")) != "":
			cnv["transit_progress"] = float(cnv.get("transit_progress", 0.0)) + dt_days
			var frac := clampf(float(cnv["transit_progress"]) / maxf(0.05, float(cnv.get("transit_days", 1.0))), 0.0, 1.0)
			var p0 := Vector2((state.systems[str(cnv["transit_from"])] as Dictionary)["pos"])
			var p1 := Vector2((state.systems[str(cnv["transit_to"])] as Dictionary)["pos"])
			cnv["world_pos"] = p0.lerp(p1, frac)
			if frac >= 1.0:
				var arr_id := str(cnv["transit_to"])
				var prev_from := str(cnv["transit_from"])
				var was_wh := bool(cnv.get("transit_wormhole", false))
				cnv["system_id"] = arr_id
				cnv["transit_from"] = ""
				cnv["transit_to"] = ""
				cnv["transit_progress"] = 0.0
				cnv["transit_days"] = 0.0
				cnv["world_pos"] = p1
				_refresh_convoy_target_route(state, cnv, arr_id)
				var amb := check_convoy_interception_for(state, cid, arr_id)
				if not amb.is_empty():
					_launch_repeats(state, repeat_specs)
					return amb
				if state.convoys.has(cid):
					if not (cnv.get("route", []) as Array).is_empty():
						_begin_convoy_leg(state, cnv)
					else:
						if _begin_in_system_approach(state, cnv, arr_id, prev_from, was_wh):
							_finish_and_queue_repeat(state, cid, cnv, repeat_specs)
		else:
			# Survivor of a previous ambush (status == "transit" with transit_to == "") — re-check threats & resume!
			var cur_sid := str(cnv.get("system_id", ""))
			_refresh_convoy_target_route(state, cnv, cur_sid)
			var surv_amb := check_convoy_interception_for(state, cid, cur_sid)
			if not surv_amb.is_empty():
				_launch_repeats(state, repeat_specs)
				return surv_amb
			if state.convoys.has(cid):
				if not (cnv.get("route", []) as Array).is_empty():
					_begin_convoy_leg(state, cnv)
				else:
					if _begin_in_system_approach(state, cnv, cur_sid, str(cnv.get("approach_from_sys", "")), false):
						_finish_and_queue_repeat(state, cid, cnv, repeat_specs)
	_launch_repeats(state, repeat_specs)
	# Also check mid-route / in-port interceptions (e.g. a raider arriving on a loading convoy)
	for cid2 in state.convoys.keys():
		var c2: Dictionary = state.convoys[cid2]
		if str(c2.get("transit_to", "")) == "":
			var enc := check_convoy_interception_for(state, str(cid2), str(c2["system_id"]))
			if not enc.is_empty():
				return enc
	return {}


# Build 131: When a post-battle resupply courier reaches a friendly BuLog depot, auto-dispatch a replenishment convoy.
static func _deliver_resupply_courier(state, cnv: Dictionary) -> void:
	var fid: String = str(cnv.get("faction", ""))
	var depot_sid: String = str(cnv.get("system_id", ""))
	var depot_name: String = str((state.systems.get(depot_sid, {}) as Dictionary).get("name", depot_sid))
	if not state.empires.has(fid) or not state.systems.has(depot_sid):
		return
	if str((state.systems[depot_sid] as Dictionary).get("owner", "")) != fid:
		if fid == str(state.player_faction):
			state.add_log("BuLog COURIER: %s reached %s, but the depot is no longer friendly — request failed." % [str(cnv["name"]), depot_name], "alert")
		return
	var req_fid: String = str(cnv.get("requesting_fleet_id", ""))
	if not state.fleets.has(req_fid):
		if fid == str(state.player_faction):
			state.add_log("BuLog COURIER: %s reached %s, but the requesting fleet no longer exists." % [str(cnv["name"]), depot_name], "econ")
		return
	var flt: Dictionary = state.fleets[req_fid]
	if str(flt.get("faction", "")) != fid or (flt.get("ships", []) as Array).is_empty():
		return
	var req_cargo: String = str(cnv.get("requested_cargo", "mixed"))
	var try_order: Array = [req_cargo, "missiles", "spares", "personnel"]
	var tried: Dictionary = {}
	var sent_res: Dictionary = {"ok": false}
	for ck_i in try_order:
		var ck: String = str(ck_i)
		if tried.has(ck) or not CARGO_PACKAGES.has(ck):
			continue
		tried[ck] = true
		var res: Dictionary = dispatch_convoy(state, fid, depot_sid, ck, req_fid, "", "", false, {}, true)
		if bool(res.get("ok", false)):
			sent_res = res
			break
	if fid == str(state.player_faction):
		if bool(sent_res.get("ok", false)):
			var sent_cnv: Dictionary = sent_res["convoy"]
			state.add_log("BuLog REQUEST RECEIVED: %s arrived at %s — loading %s for %s." % [
				str(cnv["name"]), depot_name, str(sent_cnv["name"]), str(flt.get("name", req_fid))], "econ")
		else:
			state.add_log("BuLog REQUEST DELAYED: %s reached %s for %s, but depot stockpiles are too low to load a convoy." % [
				str(cnv["name"]), depot_name, str(flt.get("name", req_fid))], "alert")


static func _deliver_convoy(state, cnv: Dictionary) -> void:
	var fid := str(cnv["faction"])
	var sys_id := str(cnv["system_id"])
	var ckind := str(cnv.get("cargo_kind", ""))
	if ckind == "resupply_courier":
		_deliver_resupply_courier(state, cnv)
		return
	if ckind == "polity_feeder":
		_deliver_polity_feeder(state, cnv)
		return
	if ckind == "officer_transfer":
		BuPersType.complete_officer_delivery(state, fid, str(cnv.get("target_ship_uid", "")), cnv.get("officer_data", {}) as Dictionary, sys_id)
		return
	if ckind == "admiral_transfer":
		BuPersType.complete_admiral_delivery(state, fid, str(cnv.get("target_fleet_id", "")), cnv.get("officer_data", {}) as Dictionary, sys_id)
		return
	if ckind == "crew_transfer":
		BuPersType.complete_crew_delivery(state, fid, str(cnv.get("target_ship_uid", "")), int(cnv.get("crew", 0)))
		return
	var sys_name := str((state.systems.get(sys_id, {}) as Dictionary).get("name", sys_id))
	var emp: Dictionary = state.empires.get(fid, {})
	if emp.is_empty():
		return
	var bp: Dictionary = BuPersType.ensure_empire_bupers(state, fid)
	var man_left: Dictionary = (cnv.get("missile_manifest", {}) as Dictionary).duplicate(true)
	if man_left.is_empty() and int(cnv.get("missiles", 0)) > 0:
		man_left = MissileTypesType.empty_stocks()
		man_left["standard"] = int(cnv.get("missiles", 0))
	var s_left := int(cnv.get("spares", 0))
	var c_left := int(cnv.get("crew", 0))
	var is_custom_ord := str(cnv.get("cargo_kind", "")) == "custom_ordnance"
	var tfid := str(cnv.get("target_fleet_id", ""))
	var t_sys := str(cnv.get("target_sys_id", sys_id))
	if t_sys == "":
		t_sys = sys_id
	var polity_note := ""
	var sys_owner := str((state.systems.get(sys_id, {}) as Dictionary).get("owner", ""))
	var is_indep_polity := (t_sys != "" and MinorPolitiesType.is_minor_polity(sys_id) and sys_owner == "neutral")
	# Direct cargo deliveries to independent neutral Minor Polities fulfill Patron Quests (or grant capped goodwill) first
	if is_indep_polity and tfid == "" and (s_left > 0 or MissileTypesType.total_stocks(man_left) > 0):
		var total_msl_avail := MissileTypesType.total_stocks(man_left)
		var mp_res: Dictionary = {}
		if ckind == "polity_delivery":
			mp_res = MinorPolitiesType.notify_polity_fulfillment_delivery(state, fid, sys_id, s_left, total_msl_avail, int(cnv.get("polity_need_amt", 0)), int(cnv.get("intercepted_losses", 0)))
		else:
			mp_res = MinorPolitiesType.notify_convoy_delivery(state, fid, sys_id, s_left, total_msl_avail)
		if not mp_res.is_empty():
			polity_note = str(mp_res.get("msg", ""))
			var used_sp := mini(s_left, maxi(0, int(mp_res.get("consumed_spares", 0))))
			s_left -= used_sp
			var used_msl := mini(total_msl_avail, maxi(0, int(mp_res.get("consumed_missiles", 0))))
			if used_msl > 0:
				var rem_deduct := used_msl
				for mt_d in MissileTypesType.ORDER:
					if rem_deduct <= 0:
						break
					var avail_d := int(man_left.get(mt_d, 0))
					var take_d := mini(avail_d, rem_deduct)
					if take_d > 0:
						man_left[mt_d] = avail_d - take_d
						rem_deduct -= take_d
	var targets: Array = []
	if tfid != "" and state.fleets.has(tfid):
		var tflt: Dictionary = state.fleets[tfid]
		if str(tflt.get("system_id", "")) == sys_id and str(tflt.get("transit_to", "")) == "":
			targets.append(tflt)
	if targets.is_empty():
		for oflt in state.fleets_in_system(sys_id):
			if str((oflt as Dictionary).get("faction", "")) == fid:
				targets.append(oflt)
	var ships_helped := 0
	for flt_item in targets:
		var flt: Dictionary = flt_item
		# Build 248: Delivered logistics convoy grants 60 days of forward Convoy Sustained readiness
		flt["convoy_supply_until_day"] = maxf(float(flt.get("convoy_supply_until_day", 0.0)), float(state.day_float) + 60.0)
		for sh_item in (flt.get("ships", []) as Array):
			var sh: Dictionary = sh_item
			var touched := false
			var cap := BuLogType.ship_magazine_capacity(state, sh)
			var ord := BuLogType.ensure_ship_ordnance(state, sh, fid)
			if MissileTypesType.total_stocks(man_left) > 0 and cap > 0:
				var empty_slots := maxi(0, cap - MissileTypesType.total_stocks(ord))
				var loaded_on_ship := 0
				# For Custom Specialty Convoys, if a ship is already full of Standard rounds, swap Standard out so specialty missiles load aboard!
				for mt in ["stealth", "ew", "extended", "probe", "standard"]:
					var avail_mt := int(man_left.get(mt, 0))
					if avail_mt <= 0:
						continue
					var load_n := mini(avail_mt, empty_slots)
					if load_n <= 0 and is_custom_ord and mt != "standard" and int(ord.get("standard", 0)) > 0:
						var swap_n := mini(avail_mt, int(ord["standard"]))
						ord["standard"] = int(ord["standard"]) - swap_n
						BuLogType.add_empire_missiles(emp, "standard", swap_n)
						load_n = swap_n
					if load_n > 0:
						ord[mt] = int(ord.get(mt, 0)) + load_n
						man_left[mt] = avail_mt - load_n
						empty_slots = maxi(0, cap - MissileTypesType.total_stocks(ord))
						loaded_on_ship += load_n
						touched = true
				if loaded_on_ship > 0:
					sh["ordnance"] = ord
					sh["mag_pct"] = clampf(100.0 * float(MissileTypesType.total_stocks(ord)) / float(maxi(1, cap)), 0.0, 100.0)
					var cm_gain := 45.0 * minf(1.0, float(loaded_on_ship) / 40.0)
					sh["cm_pct"] = minf(100.0, float(sh.get("cm_pct", 100.0)) + cm_gain)
			if s_left > 0 and float(sh.get("hull_pct", 100.0)) < 99.5:
				var repair_cap := minf(35.0, 100.0 - float(sh.get("hull_pct", 100.0)))
				var need_s := maxi(5, roundi(repair_cap * 0.5))
				var used_s := mini(s_left, need_s)
				var gain_h := repair_cap * (float(used_s) / float(maxi(1, need_s)))
				sh["hull_pct"] = minf(100.0, float(sh.get("hull_pct", 100.0)) + gain_h)
				s_left -= used_s
				touched = true
			if c_left > 0 and float(sh.get("crew_pct", 100.0)) < 99.5:
				var c_def := 100.0 - float(sh.get("crew_pct", 100.0))
				var need_c := maxi(5, roundi(c_def * 0.45))
				var used_c := mini(c_left, need_c)
				var gain_c := c_def * (float(used_c) / float(maxi(1, need_c)))
				sh["crew_pct"] = minf(100.0, float(sh.get("crew_pct", 100.0)) + gain_c)
				c_left -= used_c
				touched = true
			if touched:
				ships_helped += 1
	# Return unused surplus safely to each matching empire stockpile
	for mt in MissileTypesType.ORDER:
		var rem_mt := int(man_left.get(mt, 0))
		if rem_mt > 0:
			BuLogType.add_empire_missiles(emp, mt, rem_mt)
	if s_left > 0:
		emp["spares"] = int(emp["spares"]) + s_left
	if c_left > 0:
		bp["crew_pool"] = int(bp["crew_pool"]) + c_left
	if fid == str(state.player_faction):
		var detail := ""
		if polity_note != "" and ships_helped > 0:
			detail = "%s; surplus resupplied %d warship(s)" % [polity_note, ships_helped]
		elif polity_note != "":
			detail = polity_note
		elif ships_helped > 0:
			detail = "Resupplied %d warship(s) in orbit" % ships_helped
		else:
			detail = "Stocked local depot"
		state.add_log("BuLog DELIVERY: %s arrived in %s — %s." % [str(cnv["name"]), sys_name, detail], "econ")


static func check_convoy_interception_for(state, convoy_id: String, sys_id: String) -> Dictionary:
	if not state.convoys.has(convoy_id) or not state.pending_encounter.is_empty():
		return {}
	var cnv: Dictionary = state.convoys[convoy_id]
	var c_fac := str(cnv["faction"])
	var orbiting: Array = state.fleets_in_system(sys_id)
	if orbiting.is_empty():
		return {}
	var friendly_flts: Array = []
	var hostile_flts: Array = []
	for flt_item in orbiting:
		var flt: Dictionary = flt_item
		var ff := str(flt.get("faction", ""))
		if ff == c_fac:
			friendly_flts.append(flt)
		elif state.is_hostile_in_system(c_fac, ff, sys_id):
			hostile_flts.append(flt)
	if hostile_flts.is_empty():
		return {}
	var pf := str(state.player_faction)
	var player_is_defender := (c_fac == pf)
	var player_is_attacker := false
	var p_flts: Array = []
	var h_flts: Array = []
	if player_is_defender:
		p_flts = friendly_flts
		h_flts = hostile_flts
	else:
		for hf in hostile_flts:
			if str((hf as Dictionary)["faction"]) == pf:
				player_is_attacker = true
				p_flts.append(hf)
		h_flts = friendly_flts
	if not player_is_defender and not player_is_attacker:
		# AI vs AI / AI vs Pirate convoy ambush — auto-resolve quietly
		_resolve_ai_convoy_ambush(state, convoy_id, friendly_flts, hostile_flts)
		return {}
	var pf_ids: Array = []
	var pp := 0.0
	for pf_i in p_flts:
		var pfd: Dictionary = pf_i
		pf_ids.append(str(pfd["id"]))
		pp += float(state.fleet_power(pfd))
	var hf_ids: Array = []
	var hp := 0.0
	for hf_i in h_flts:
		var hfd: Dictionary = hf_i
		hf_ids.append(str(hfd["id"]))
		hp += float(state.fleet_power(hfd))
	if player_is_defender:
		pp += 8.0
	else:
		hp += 8.0
	var h_fac := c_fac if player_is_attacker else str((hostile_flts[0] as Dictionary)["faction"])
	var enc := {
		"encounter_kind": "convoy_ambush",
		"convoy_id": convoy_id,
		"convoy_side": "friendly" if player_is_defender else "hostile",
		"convoy_name": str(cnv["name"]),
		"convoy_cargo": cargo_summary(cnv),
		"convoy_ships": (cnv["ships"] as Array).duplicate(true),
		"system_id": sys_id,
		"system_name": str((state.systems[sys_id] as Dictionary)["name"]),
		"player_fleet_id": str(pf_ids[0]) if not pf_ids.is_empty() else "",
		"player_fleet_ids": pf_ids,
		"hostile_fleet_id": str(hf_ids[0]) if not hf_ids.is_empty() else "",
		"hostile_fleet_ids": hf_ids,
		"hostile_faction": h_fac,
		"player_power": pp,
		"hostile_power": hp,
	}
	state.pending_encounter = enc
	return enc


static func _resolve_ai_convoy_ambush(state, convoy_id: String, escorts: Array, raiders: Array) -> void:
	if not state.convoys.has(convoy_id):
		return
	var ep := 6.0
	for e in escorts:
		ep += float(state.fleet_power(e as Dictionary))
	var rp := 0.0
	for r in raiders:
		rp += float(state.fleet_power(r as Dictionary))
	if rp >= ep * 0.9:
		var cnv_ai: Dictionary = state.convoys[convoy_id]
		var by_pirates_ai: bool = false
		for r_chk in raiders:
			if str((r_chk as Dictionary).get("faction", "")) == "pirates":
				by_pirates_ai = true
				break
		var ai_ck := str(cnv_ai.get("cargo_kind", ""))
		if bool(cnv_ai.get("is_pax", false)) or ai_ck == "officer_transfer" or ai_ck == "crew_transfer" or ai_ck == "admiral_transfer":
			if not PirateOpsType.try_capture_pax_officer(state, cnv_ai, by_pirates_ai):
				BuPersType.handle_pax_ambush_loss(state, cnv_ai)
		elif by_pirates_ai and not bool(cnv_ai.get("is_courier", false)):
			var pm_ai: int = roundi(float(cnv_ai.get("missiles", 0)) * 0.55)
			var ps_ai: int = roundi(float(cnv_ai.get("spares", 0)) * 0.55)
			if pm_ai > 0:
				PirateOpsType.record_pirate_booty(state, "missiles", pm_ai, "Seized from %s" % str(cnv_ai.get("name", "Convoy")))
			if ps_ai > 0:
				PirateOpsType.record_pirate_booty(state, "spares", ps_ai, "Seized from %s" % str(cnv_ai.get("name", "Convoy")))
		if ai_ck == "polity_feeder":
			_notify_polity_feeder_lost(state, cnv_ai)
		state.convoys.erase(convoy_id)


static func _deliver_polity_feeder(state, cnv: Dictionary) -> void:
	var fid := str(cnv.get("faction", ""))
	var parent_id := str(cnv.get("consolidate_for_convoy_id", ""))
	var f_sp := int(cnv.get("spares", 0))
	var f_ms := int(cnv.get("missiles", 0))
	if parent_id == "" or not state.convoys.has(parent_id):
		# Parent was destroyed or cancelled — return feeder cargo to empire stockpile.
		if state.empires.has(fid):
			var emp: Dictionary = state.empires[fid]
			if f_sp > 0:
				emp["spares"] = int(emp.get("spares", 0)) + f_sp
			if f_ms > 0:
				BuLogType.add_empire_missiles(emp, "standard", f_ms)
		return
	var parent: Dictionary = state.convoys[parent_id]
	parent["spares"] = int(parent.get("spares", 0)) + f_sp
	parent["missiles"] = int(parent.get("missiles", 0)) + f_ms
	var pman: Dictionary = parent.get("missile_manifest", MissileTypesType.empty_stocks())
	pman["standard"] = int(pman.get("standard", 0)) + f_ms
	parent["missile_manifest"] = pman
	var pend: Array = parent.get("pending_feeder_ids", [])
	pend.erase(str(cnv.get("id", "")))
	parent["pending_feeder_ids"] = pend
	if pend.is_empty() and str(parent.get("status", "")) == "consolidating":
		parent["status"] = "loading"
		parent["load_days_left"] = 1.5
		if fid == str(state.player_faction):
			var dst_n := str((state.systems.get(str(parent.get("target_sys_id", "")), {}) as Dictionary).get("name", "?"))
			var short_txt := " (reduced shipment due to earlier interception)" if int(parent.get("intercepted_losses", 0)) > 0 else ""
			state.add_log("CONSOLIDATION COMPLETE: %s assembled at %s and preparing to depart for %s%s." % [
				str(parent["name"]), str((state.systems.get(str(parent.get("system_id", "")), {}) as Dictionary).get("name", "?")), dst_n, short_txt], "econ")


static func _notify_polity_feeder_lost(state, feeder_cnv: Dictionary) -> void:
	var parent_id := str(feeder_cnv.get("consolidate_for_convoy_id", ""))
	if parent_id == "" or not state.convoys.has(parent_id):
		return
	var parent: Dictionary = state.convoys[parent_id]
	var pend: Array = parent.get("pending_feeder_ids", [])
	pend.erase(str(feeder_cnv.get("id", "")))
	parent["pending_feeder_ids"] = pend
	parent["intercepted_losses"] = int(parent.get("intercepted_losses", 0)) + 1
	if pend.is_empty() and str(parent.get("status", "")) == "consolidating":
		var rem_cargo := int(parent.get("spares", 0)) + int(parent.get("missiles", 0))
		var p_fac := str(parent.get("faction", ""))
		if rem_cargo > 0:
			parent["status"] = "loading"
			parent["load_days_left"] = 1.5
			if p_fac == str(state.player_faction):
				var dst_n := str((state.systems.get(str(parent.get("target_sys_id", "")), {}) as Dictionary).get("name", "?"))
				state.add_log("PARTIAL CONSOLIDATION: Feeder lost in ambush — %s departing for %s anyway with reduced cargo (rewards will scale commensurately)." % [
					str(parent["name"]), dst_n], "warn")
		else:
			state.convoys.erase(parent_id)
			if p_fac == str(state.player_faction):
				state.add_log("CONSOLIDATION FAILED: All feeder transports for %s were lost — Minor Polity supply request remains open." % str(parent["name"]), "warn")


static func resolve_convoy_after_battle(state, enc_d: Dictionary, convoy_survived: bool) -> String:
	var cid := str(enc_d.get("convoy_id", ""))
	if cid == "" or not state.convoys.has(cid):
		return ""
	var cnv: Dictionary = state.convoys[cid]
	var c_side := str(enc_d.get("convoy_side", "hostile"))
	var enemy_is_pirate: bool = (str(enc_d.get("hostile_faction", enc_d.get("enemy_faction", ""))) == "pirates")
	if convoy_survived:
		return " %s escaped intact." % str(cnv["name"])
	var ckind := str(cnv.get("cargo_kind", ""))
	if bool(cnv.get("is_courier", false)) or ckind == "resupply_courier":
		var cour_note: String = " Enemy resupply courier %s intercepted — their BuLog depot never received the request!" % str(cnv["name"]) if c_side == "hostile" else " Our resupply courier %s was destroyed — the BuLog depot never received the request!" % str(cnv["name"])
		state.convoys.erase(cid)
		return cour_note
	if bool(cnv.get("is_pax", false)) or ckind == "officer_transfer" or ckind == "crew_transfer" or ckind == "admiral_transfer":
		var captured_by_pir: bool = (c_side == "friendly" and enemy_is_pirate and PirateOpsType.try_capture_pax_officer(state, cnv, true))
		if not captured_by_pir:
			BuPersType.handle_pax_ambush_loss(state, cnv)
		var pax_note := " Enemy PAX shuttle %s destroyed!" % str(cnv["name"]) if c_side == "hostile" else (" Our PAX shuttle %s was boarded by pirates — check ONI for ransom communiqué!" % str(cnv["name"]) if captured_by_pir else " Our PAX shuttle %s was destroyed in ambush!" % str(cnv["name"]))
		state.convoys.erase(cid)
		return pax_note
	# Convoy destroyed or captured!
	var loot_m := roundi(float(cnv.get("missiles", 0)) * 0.60)
	var loot_s := roundi(float(cnv.get("spares", 0)) * 0.60)
	var note := ""
	if c_side == "hostile":
		var p_emp: Dictionary = state.empires[str(state.player_faction)]
		var man_l: Dictionary = cnv.get("missile_manifest", {})
		var loot_m_tot := 0
		if not man_l.is_empty():
			for mt in MissileTypesType.ORDER:
				var lm := roundi(float(man_l.get(mt, 0)) * 0.60)
				if lm > 0:
					BuLogType.add_empire_missiles(p_emp, mt, lm)
					loot_m_tot += lm
		else:
			loot_m_tot = loot_m
			BuLogType.add_empire_missiles(p_emp, "standard", loot_m_tot)
		p_emp["spares"] = int(p_emp["spares"]) + loot_s
		note = " Enemy %s destroyed (+%d Msl, +%d Spr captured)!" % [str(cnv["name"]), loot_m_tot, loot_s]
		OniSystemType.notify_trojan_capture(state, str(cnv.get("faction", "")))
	else:
		if enemy_is_pirate:
			if loot_m > 0:
				PirateOpsType.record_pirate_booty(state, "missiles", loot_m, "Seized from %s" % str(cnv.get("name", "Convoy")))
			if loot_s > 0:
				PirateOpsType.record_pirate_booty(state, "spares", loot_s, "Seized from %s" % str(cnv.get("name", "Convoy")))
			note = " Our supply convoy %s was plundered by pirates — seized cargo spotted on the Black Market!" % str(cnv["name"])
		else:
			note = " Our supply convoy %s was lost with all cargo!" % str(cnv["name"])
	if ckind == "polity_feeder":
		_notify_polity_feeder_lost(state, cnv)
	state.convoys.erase(cid)
	return note


static func monthly_ai_convoys(state) -> void:
	for fid in state.PLAYABLE_FACTIONS:
		var f_str := str(fid)
		if f_str == str(state.player_faction):
			continue
		# Cap at 1 active convoy per AI empire for map readability
		var active_c := 0
		for cid in state.convoys.keys():
			if str((state.convoys[cid] as Dictionary).get("faction", "")) == f_str:
				active_c += 1
		if active_c >= 1:
			continue
		var yards: Array = []
		var borders: Array = []
		for sid in state.systems.keys():
			var s: Dictionary = state.systems[sid]
			if str(s.get("owner", "")) != f_str:
				continue
			if bool(s.get("shipyard", false)):
				yards.append(str(sid))
			else:
				borders.append(str(sid))
		if yards.is_empty() or borders.is_empty():
			continue
		var orig := str(yards[int(state.rng.randi_range(0, yards.size() - 1))])
		var dest := str(borders[int(state.rng.randi_range(0, borders.size() - 1))])
		var cargo := "missiles" if float(state.rng.randf()) < 0.55 else "spares"
		dispatch_convoy(state, f_str, orig, cargo, "", dest, "", false)


static func sanitize_dict(state, raw_dict: Dictionary) -> Dictionary:
	var out := {}
	for cid in raw_dict.keys():
		if typeof(raw_dict[cid]) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = (raw_dict[cid] as Dictionary).duplicate(true)
		var sid := str(d.get("system_id", ""))
		if not state.systems.has(sid):
			continue
		var wp_raw = d.get("world_pos", null)
		if typeof(wp_raw) == TYPE_DICTIONARY:
			var wpd: Dictionary = wp_raw
			d["world_pos"] = Vector2(float(wpd.get("x", 0.0)), float(wpd.get("y", 0.0)))
		elif typeof(wp_raw) != TYPE_VECTOR2:
			d["world_pos"] = Vector2((state.systems[sid] as Dictionary)["pos"])
		d["missiles"] = clampi(int(d.get("missiles", 0)), 0, 2000)
		d["spares"] = clampi(int(d.get("spares", 0)), 0, 1000)
		d["crew"] = clampi(int(d.get("crew", 0)), 0, 500)
		if d.has("missile_manifest") and typeof(d["missile_manifest"]) == TYPE_DICTIONARY:
			d["missile_manifest"] = MissileTypesType.sanitize_stocks(d["missile_manifest"] as Dictionary, 2000)
		else:
			d["missile_manifest"] = {}
		var t_from := str(d.get("transit_from", ""))
		var t_to := str(d.get("transit_to", ""))
		if t_to != "" and (not state.systems.has(t_to) or not state.systems.has(t_from)):
			d["transit_from"] = ""
			d["transit_to"] = ""
			d["transit_progress"] = 0.0
			d["transit_days"] = 0.0
			d["world_pos"] = Vector2((state.systems[sid] as Dictionary)["pos"])
		else:
			d["transit_progress"] = maxf(0.0, float(d.get("transit_progress", 0.0)))
			d["transit_days"] = maxf(0.0, float(d.get("transit_days", 0.0)))
		var clean_route: Array = []
		if d.has("route") and typeof(d["route"]) == TYPE_ARRAY:
			for hop in (d["route"] as Array):
				var hs := str(hop)
				if state.systems.has(hs):
					clean_route.append(hs)
		d["route"] = clean_route
		d["status"] = str(d.get("status", "transit"))
		if d["status"] != "loading" and d["status"] != "transit" and d["status"] != "consolidating" and d["status"] != "approaching":
			d["status"] = "transit"
		for vk in ["sys_pos", "approach_target_pos"]:
			if d.has(vk) and typeof(d[vk]) == TYPE_DICTIONARY:
				var vd: Dictionary = d[vk] as Dictionary
				d[vk] = Vector2(float(vd.get("x", 0.0)), float(vd.get("y", 0.0)))
		d["load_days_total"] = clampf(float(d.get("load_days_total", 4.0)), 0.0, 30.0)
		d["load_days_left"] = clampf(float(d.get("load_days_left", 0.0)), 0.0, 30.0)
		var ckind_s := str(d.get("cargo_kind", ""))
		var pax_flag := bool(d.get("is_pax", false)) or ckind_s == "officer_transfer" or ckind_s == "crew_transfer" or ckind_s == "admiral_transfer"
		var courier_flag := bool(d.get("is_courier", false)) or ckind_s == "resupply_courier"
		d["is_pax"] = pax_flag
		d["is_courier"] = courier_flag
		var def_spd: float = COURIER_SPEED_MULT if courier_flag else (PAX_SPEED_MULT if pax_flag else CONVOY_SPEED_MULT)
		d["speed_mult"] = clampf(float(d.get("speed_mult", def_spd)), 0.5, 2.5)
		d["requesting_fleet_id"] = str(d.get("requesting_fleet_id", ""))
		d["requesting_sys_id"] = str(d.get("requesting_sys_id", ""))
		d["requested_cargo"] = str(d.get("requested_cargo", "mixed"))
		d["target_ship_uid"] = str(d.get("target_ship_uid", ""))
		if d.has("officer_data") and typeof(d["officer_data"]) == TYPE_DICTIONARY:
			var od_clean: Dictionary = (d["officer_data"] as Dictionary).duplicate(true)
			if ckind_s == "admiral_transfer" and not od_clean.is_empty():
				BuPersType.build_admiral_doctrine(od_clean)
			d["officer_data"] = od_clean
		else:
			d["officer_data"] = {}
		out[str(cid)] = d
	return out
