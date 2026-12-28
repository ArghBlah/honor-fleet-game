# Build 119 (Track C): Neutral Minor Polities / City-States —
# Courting, Rotating Patron Quests, Unique Empire Boons, Rival AI Competition & Subjugation Conquest.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
class_name MinorPolities
extends RefCounted

const MissileTypesType = preload("res://scripts/combat/missile_types.gd")
const EmpireIdentityType = preload("res://scripts/strategic/empire_identity.gd")

static var _lc_cache: Script = null


static func _logistics_convoys(state) -> Script:
	if state != null and "LogisticsConvoysType" in state:
		return state.LogisticsConvoysType
	if _lc_cache == null:
		_lc_cache = load("res://scripts/strategic/logistics_convoys.gd") as Script
	return _lc_cache

const POLITY_ORDER := ["grayson", "erewhon", "zanzibar", "alizon", "trevors_star", "torch"]

const FRIENDLY_THRESHOLD := 50.0
const ALLY_THRESHOLD := 100.0
const ENVOY_COST_CR := 80
const ENVOY_TRANSIT_DAYS := 12.0
const ENVOY_INF_GAIN := 14.0
const ENVOY_COOLDOWN_DAYS := 60.0
const AID_CREDITS_COST := 150
const AID_SPARES_COST := 50
const AID_TRANSIT_DAYS := 14.0
const AID_INF_GAIN := 22.0
const AID_COOLDOWN_DAYS := 90.0
const QUEST_REWARD_INF := 35.0
const QUEST_REWARD_APPROVAL := 2.0
const QUEST_PATROL_DAYS := 15.0
const QUEST_LIFETIME_DAYS := 150.0
const SUBJUGATION_MIN_APPROVAL := 45.0
const SUBJUGATION_APPROVAL_HIT := -8.0
const SUBJUGATION_REL_HIT := -20
const EREWHON_ANNUAL_TARIFF_CR := 150
const CONVOY_GOODWILL_INF := 4.0
const CONVOY_GOODWILL_CAP := 60.0

const QUEST_KINDS := ["deliver_spares", "deliver_missiles", "patrol_orbit", "clear_pirates", "oni_op"]

const POLITY_DEFS := {
	"grayson": {
		"name": "Protectorate of Grayson",
		"short": "Grayson",
		"leader": "Protector Benjamin Mayhew IX",
		"portrait_id": "polities/protector_benjamin",
		"flavor": "Steadfast orbital engineers and hard-charging missile-defense tacticians led by Protector Benjamin Mayhew IX.",
		"ally_summary": "+15% Tactical Sidewall & Hull Armor · +5% Tactical Accel (High-G Compensators) · +20% BuRes Def/Msl & +15% Prop RP · +1 Free Veteran Officer/yr",
		"friendly_summary": "+10% BuRes Def/Msl & +8% Prop RP (Grayson Compensator Lend-Lease)",
		"defenders": ["star_knight", "courageous", "falcon"],
	},
	"erewhon": {
		"name": "Republic of Erewhon",
		"short": "Erewhon",
		"portrait_id": "polities/erewhon_01",
		"flavor": "Wealthy wormhole mercantile republic and interstellar banking hub.",
		"ally_summary": "+18% Monthly Trade Credits · +150 Cr/yr Tariff Grant",
		"friendly_summary": "+9% Monthly Trade Credits",
		"defenders": ["prince_consort", "apollo", "falcon"],
	},
	"zanzibar": {
		"name": "Zanzibar League",
		"short": "Zanzibar",
		"portrait_id": "polities/zanzibar_01",
		"flavor": "Industrial supply hub and high-speed courier freight guild.",
		"ally_summary": "+25% Empire-wide Spares Production · +15% Military Convoy Speed",
		"friendly_summary": "+12% Empire-wide Spares Production",
		"defenders": ["crusader", "courageous", "falcon"],
	},
	"alizon": {
		"name": "Alizon System Union",
		"short": "Alizon",
		"portrait_id": "polities/alizon_01",
		"flavor": "Deep-space signals listening posts and clandestine intelligence brokers.",
		"ally_summary": "+20% ONI Covert Op Success · +20% BuRes Sensors/Comms RP",
		"friendly_summary": "+10% BuRes Sensors/Comms RP",
		"defenders": ["apollo", "courageous", "falcon"],
	},
	"trevors_star": {
		"name": "Free Havenite Remnant",
		"short": "Trevor's Star",
		"portrait_id": "polities/trevors_star_01",
		"flavor": "Veteran naval exiles running an elite officer and ratings training school.",
		"ally_summary": "+35 Annual Naval Academy Graduates/yr · +15% Crew Combat Effectiveness",
		"friendly_summary": "+15 Annual Naval Academy Graduates/yr",
		"defenders": ["sword", "brilliance", "bastogne"],
	},
	"torch": {
		"name": "Kingdom of Torch",
		"short": "Torch",
		"portrait_id": "polities/anton_zilwicki",
		"flavor": "Clandestine specialty ordnance workshops and elite assault marine cadres.",
		"ally_summary": "+25% Stealth & EW Missile Production · +20% Marine Boarding Strength",
		"friendly_summary": "+12% Stealth & EW Missile Production",
		"defenders": ["conqueror", "courageous", "falcon"],
	},
}


static func is_minor_polity(sys_id: String) -> bool:
	return POLITY_DEFS.has(sys_id)


static func _default_polity_entry(state, sid: String) -> Dictionary:
	var pdef: Dictionary = POLITY_DEFS[sid]
	var inf: Dictionary = {}
	for fid in state.PLAYABLE_FACTIONS:
		inf[str(fid)] = 0.0
	var sys_owner := str((state.systems.get(sid, {}) as Dictionary).get("owner", "neutral"))
	var st_val := "independent" if sys_owner == "neutral" else "conquered"
	return {
		"sys_id": sid,
		"name": str(pdef["name"]),
		"status": st_val,
		"patron_faction": "",
		"influence": inf,
		"envoy_cd_day": {},
		"aid_cd_day": {},
		"pending_envoys": [],
		"active_quest": {},
		"hostile_to": {},
		"defense_spawned": false,
	}


static func init_polities(state) -> void:
	if typeof(state.minor_polities) != TYPE_DICTIONARY:
		state.minor_polities = {}
	var mp: Dictionary = state.minor_polities
	for sid in POLITY_ORDER:
		if not state.systems.has(sid):
			continue
		if not mp.has(sid) or typeof(mp[sid]) != TYPE_DICTIONARY:
			mp[sid] = _default_polity_entry(state, sid)
		var p: Dictionary = mp[sid]
		_ensure_polity_fields(state, sid, p)
		var sys_owner := str((state.systems[sid] as Dictionary).get("owner", "neutral"))
		if sys_owner != "neutral":
			p["status"] = "conquered"
			p["patron_faction"] = ""
			p["active_quest"] = {}
		elif str(p.get("status", "independent")) == "independent":
			if (p["active_quest"] as Dictionary).is_empty():
				_roll_quest(state, p, "")
			_refresh_patron(state, p, false)


static func _ensure_polity_fields(state, sid: String, p: Dictionary) -> void:
	var pdef: Dictionary = POLITY_DEFS[sid]
	p["sys_id"] = sid
	p["name"] = str(pdef["name"])
	var st_val := str(p.get("status", "independent"))
	if st_val != "independent" and st_val != "conquered":
		st_val = "independent"
	p["status"] = st_val
	var pat := str(p.get("patron_faction", ""))
	if pat != "" and not state.PLAYABLE_FACTIONS.has(pat):
		pat = ""
	p["patron_faction"] = pat
	if not p.has("influence") or typeof(p["influence"]) != TYPE_DICTIONARY:
		p["influence"] = {}
	var inf: Dictionary = p["influence"]
	for fid in state.PLAYABLE_FACTIONS:
		var f_s := str(fid)
		inf[f_s] = clampf(float(inf.get(f_s, 0.0)), 0.0, 100.0)
	if not p.has("envoy_cd_day") or typeof(p["envoy_cd_day"]) != TYPE_DICTIONARY:
		p["envoy_cd_day"] = {}
	if not p.has("aid_cd_day") or typeof(p["aid_cd_day"]) != TYPE_DICTIONARY:
		p["aid_cd_day"] = {}
	if not p.has("pending_envoys") or typeof(p["pending_envoys"]) != TYPE_ARRAY:
		p["pending_envoys"] = []
	if not p.has("active_quest") or typeof(p["active_quest"]) != TYPE_DICTIONARY:
		p["active_quest"] = {}
	if not p.has("hostile_to") or typeof(p["hostile_to"]) != TYPE_DICTIONARY:
		p["hostile_to"] = {}
	p["defense_spawned"] = bool(p.get("defense_spawned", false))


static func get_polity(state, sys_id: String) -> Dictionary:
	if typeof(state.minor_polities) != TYPE_DICTIONARY:
		return {}
	var mp: Dictionary = state.minor_polities
	if mp.has(sys_id) and typeof(mp[sys_id]) == TYPE_DICTIONARY:
		return mp[sys_id] as Dictionary
	return {}


static func get_influence(state, faction_id: String, sys_id: String) -> float:
	var p := get_polity(state, sys_id)
	if p.is_empty():
		return 0.0
	var inf: Dictionary = p.get("influence", {})
	return clampf(float(inf.get(faction_id, 0.0)), 0.0, 100.0)


static func is_allied(state, faction_id: String, sys_id: String) -> bool:
	var p := get_polity(state, sys_id)
	if p.is_empty() or str(p.get("status", "")) != "independent":
		return false
	if state.systems.has(sys_id) and str((state.systems[sys_id] as Dictionary).get("owner", "")) != "neutral":
		return false
	return str(p.get("patron_faction", "")) == faction_id


static func is_friendly(state, faction_id: String, sys_id: String) -> bool:
	var p := get_polity(state, sys_id)
	if p.is_empty() or str(p.get("status", "")) != "independent":
		return false
	if state.systems.has(sys_id) and str((state.systems[sys_id] as Dictionary).get("owner", "")) != "neutral":
		return false
	return get_influence(state, faction_id, sys_id) >= FRIENDLY_THRESHOLD


static func is_subjugation_hostile(state, faction_id: String, sys_id: String) -> bool:
	var p := get_polity(state, sys_id)
	if p.is_empty() or str(p.get("status", "")) != "independent":
		return false
	var hmap: Dictionary = p.get("hostile_to", {})
	return bool(hmap.get(faction_id, false))


static func envoy_cooldown_left(state, faction_id: String, sys_id: String) -> float:
	var p := get_polity(state, sys_id)
	if p.is_empty():
		return 0.0
	var cds: Dictionary = p.get("envoy_cd_day", {})
	return maxf(0.0, float(cds.get(faction_id, -1.0)) - float(state.day_float))


static func aid_cooldown_left(state, faction_id: String, sys_id: String) -> float:
	var p := get_polity(state, sys_id)
	if p.is_empty():
		return 0.0
	var cds: Dictionary = p.get("aid_cd_day", {})
	return maxf(0.0, float(cds.get(faction_id, -1.0)) - float(state.day_float))


static func _has_pending_envoy(p: Dictionary, faction_id: String, kind_prefix: String) -> bool:
	for item in (p.get("pending_envoys", []) as Array):
		var d: Dictionary = item
		if str(d.get("faction", "")) == faction_id and str(d.get("kind", "")).begins_with(kind_prefix):
			return true
	return false


static func envoy_cost_for(faction_id: String) -> int:
	return maxi(20, roundi(float(ENVOY_COST_CR) * EmpireIdentityType.get_float(faction_id, "polity_cost_mult", 1.0)))


static func envoy_days_for(faction_id: String) -> float:
	return maxf(4.0, ENVOY_TRANSIT_DAYS * EmpireIdentityType.get_float(faction_id, "envoy_days_mult", 1.0))


static func envoy_inf_for(faction_id: String) -> float:
	return ENVOY_INF_GAIN * EmpireIdentityType.get_float(faction_id, "polity_inf_mult", 1.0)


static func aid_credits_cost_for(faction_id: String) -> int:
	return maxi(40, roundi(float(AID_CREDITS_COST) * EmpireIdentityType.get_float(faction_id, "polity_cost_mult", 1.0)))


static func aid_spares_cost_for(faction_id: String) -> int:
	return maxi(15, roundi(float(AID_SPARES_COST) * EmpireIdentityType.get_float(faction_id, "polity_cost_mult", 1.0)))


static func aid_days_for(faction_id: String) -> float:
	return maxf(4.0, AID_TRANSIT_DAYS * EmpireIdentityType.get_float(faction_id, "envoy_days_mult", 1.0))


static func aid_inf_for(faction_id: String) -> float:
	return AID_INF_GAIN * EmpireIdentityType.get_float(faction_id, "polity_inf_mult", 1.0)


static func send_envoy(state, faction_id: String, sys_id: String) -> Dictionary:
	if not POLITY_DEFS.has(sys_id) or not state.empires.has(faction_id) or not state.PLAYABLE_FACTIONS.has(faction_id):
		return {"ok": false, "msg": "Invalid minor polity or empire."}
	var p := get_polity(state, sys_id)
	if p.is_empty():
		init_polities(state)
		p = get_polity(state, sys_id)
	if str(p.get("status", "")) != "independent":
		return {"ok": false, "msg": "%s is no longer an independent polity." % str(p["name"])}
	if bool((p.get("hostile_to", {}) as Dictionary).get(faction_id, false)):
		return {"ok": false, "msg": "%s refuses diplomatic envoys while under subjugation war." % str(p["name"])}
	var cd := envoy_cooldown_left(state, faction_id, sys_id)
	if cd > 0.5:
		return {"ok": false, "msg": "Envoy mission to %s is on cooldown (%dd left)." % [str(p["name"]), ceili(cd)]}
	if _has_pending_envoy(p, faction_id, "envoy"):
		return {"ok": false, "msg": "An envoy is already en route to %s." % str(p["name"])}
	var emp: Dictionary = state.empires[faction_id]
	var e_cost: int = envoy_cost_for(faction_id)
	var e_days: float = envoy_days_for(faction_id)
	var e_inf: float = envoy_inf_for(faction_id)
	if float(emp.get("treasury", 0.0)) < float(e_cost):
		return {"ok": false, "msg": "Need %d Cr to dispatch a diplomatic envoy." % e_cost}
	emp["treasury"] = float(emp["treasury"]) - float(e_cost)
	var cds: Dictionary = p["envoy_cd_day"]
	cds[faction_id] = float(state.day_float) + ENVOY_COOLDOWN_DAYS
	var pend: Array = p["pending_envoys"]
	pend.append({
		"faction": faction_id,
		"kind": "envoy",
		"days_left": e_days,
		"days_total": e_days,
		"inf_gain": e_inf,
	})
	if faction_id == str(state.player_faction):
		state.add_log("POLITY DIPLOMACY: Dispatched envoy to %s (%d Cr · arrives in %dd for +%d Influence)." % [
			str(p["name"]), e_cost, roundi(e_days), roundi(e_inf)], "info")
	return {"ok": true, "days": e_days, "msg": "Dispatched envoy to %s (%dd transit, +%d Influence)." % [
		str(p["name"]), roundi(e_days), roundi(e_inf)]}


static func send_aid(state, faction_id: String, sys_id: String, aid_kind: String) -> Dictionary:
	if not POLITY_DEFS.has(sys_id) or not state.empires.has(faction_id) or not state.PLAYABLE_FACTIONS.has(faction_id):
		return {"ok": false, "msg": "Invalid minor polity or empire."}
	if aid_kind != "credits" and aid_kind != "spares":
		return {"ok": false, "msg": "Aid kind must be 'credits' or 'spares'."}
	var p := get_polity(state, sys_id)
	if p.is_empty():
		init_polities(state)
		p = get_polity(state, sys_id)
	if str(p.get("status", "")) != "independent":
		return {"ok": false, "msg": "%s is no longer an independent polity." % str(p["name"])}
	if bool((p.get("hostile_to", {}) as Dictionary).get(faction_id, false)):
		return {"ok": false, "msg": "%s refuses aid shipments while under subjugation war." % str(p["name"])}
	var cd := aid_cooldown_left(state, faction_id, sys_id)
	if cd > 0.5:
		return {"ok": false, "msg": "Aid shipment to %s is on cooldown (%dd left)." % [str(p["name"]), ceili(cd)]}
	if _has_pending_envoy(p, faction_id, "aid_"):
		return {"ok": false, "msg": "An aid shipment is already en route to %s." % str(p["name"])}
	var emp: Dictionary = state.empires[faction_id]
	var a_cr: int = aid_credits_cost_for(faction_id)
	var a_sp: int = aid_spares_cost_for(faction_id)
	var a_days: float = aid_days_for(faction_id)
	var a_inf: float = aid_inf_for(faction_id)
	var cost_label := ""
	if aid_kind == "credits":
		if float(emp.get("treasury", 0.0)) < float(a_cr):
			return {"ok": false, "msg": "Need %d Cr to send financial aid." % a_cr}
		emp["treasury"] = float(emp["treasury"]) - float(a_cr)
		cost_label = "%d Cr" % a_cr
	else:
		if int(emp.get("spares", 0)) < a_sp:
			return {"ok": false, "msg": "Need %d Spares to send industrial aid." % a_sp}
		emp["spares"] = int(emp["spares"]) - a_sp
		cost_label = "%d Spares" % a_sp
	var cds: Dictionary = p["aid_cd_day"]
	cds[faction_id] = float(state.day_float) + AID_COOLDOWN_DAYS
	var pend: Array = p["pending_envoys"]
	pend.append({
		"faction": faction_id,
		"kind": "aid_%s" % aid_kind,
		"days_left": a_days,
		"days_total": a_days,
		"inf_gain": a_inf,
	})
	if faction_id == str(state.player_faction):
		state.add_log("POLITY AID: Dispatched %s aid package to %s (arrives in %dd for +%d Influence)." % [
			cost_label, str(p["name"]), roundi(a_days), roundi(a_inf)], "econ")
	return {"ok": true, "days": a_days, "msg": "Sent %s aid to %s (%dd transit, +%d Influence)." % [
		cost_label, str(p["name"]), roundi(a_days), roundi(a_inf)]}


static func fulfill_delivery_quest(state, faction_id: String, sys_id: String) -> Dictionary:
	if not POLITY_DEFS.has(sys_id) or not state.empires.has(faction_id) or not state.PLAYABLE_FACTIONS.has(faction_id):
		return {"ok": false, "msg": "Invalid minor polity or empire."}
	var p := get_polity(state, sys_id)
	if p.is_empty() or str(p.get("status", "")) != "independent":
		return {"ok": false, "msg": "Polity is not independent."}
	if bool((p.get("hostile_to", {}) as Dictionary).get(faction_id, false)):
		return {"ok": false, "msg": "%s will not accept deliveries while hostile." % str(p["name"])}
	var q: Dictionary = p.get("active_quest", {})
	if q.is_empty():
		return {"ok": false, "msg": "%s has no active patron quest." % str(p["name"])}
	var qk := str(q.get("kind", ""))
	if qk != "deliver_spares" and qk != "deliver_missiles":
		return {"ok": false, "msg": "Current patron quest (%s) is not a supply delivery contract." % str(q.get("title", qk))}
	var need := maxi(1, int(q.get("need_amt", 50)))
	var q_title := str(q.get("title", "Patron Request"))
	var res_kind := "spares" if qk == "deliver_spares" else "missiles"
	# Build 359: Dispatch a physical, interceptable transport from the nearest depot (or consolidate across depots).
	var lc_script: Script = _logistics_convoys(state)
	return lc_script.dispatch_polity_fulfillment(state, faction_id, sys_id, res_kind, need, q_title)


# Build 359: Complete a Minor Polity supply request when a physical polity_delivery transport arrives.
# If earlier interception reduced the shipment below the requested amount, deliver anyway and scale rewards commensurately.
static func notify_polity_fulfillment_delivery(state, faction_id: String, sys_id: String, spares_delivered: int, missiles_delivered: int, requested_amt: int, intercepted_losses: int = 0) -> Dictionary:
	if not is_minor_polity(sys_id) or not state.PLAYABLE_FACTIONS.has(faction_id) or not state.empires.has(faction_id):
		return {}
	if spares_delivered <= 0 and missiles_delivered <= 0:
		return {}
	var p := get_polity(state, sys_id)
	if p.is_empty() or str(p.get("status", "")) != "independent":
		return {}
	if bool((p.get("hostile_to", {}) as Dictionary).get(faction_id, false)):
		return {}
	var pname := str(p.get("name", sys_id))
	var q: Dictionary = p.get("active_quest", {})
	var qk := str(q.get("kind", ""))
	if q.is_empty() or (qk != "deliver_spares" and qk != "deliver_missiles"):
		return notify_convoy_delivery(state, faction_id, sys_id, spares_delivered, missiles_delivered)
	var is_spares := (qk == "deliver_spares")
	var delivered := spares_delivered if is_spares else missiles_delivered
	if delivered <= 0:
		return notify_convoy_delivery(state, faction_id, sys_id, spares_delivered, missiles_delivered)
	var need := maxi(1, requested_amt if requested_amt > 0 else int(q.get("need_amt", 50)))
	var used_amt := mini(delivered, need)
	var ratio := clampf(float(used_amt) / float(need), 0.05, 1.0)
	var base_inf := float(q.get("reward_inf", QUEST_REWARD_INF))
	var scaled_inf := maxf(1.0, base_inf * ratio)
	var scaled_appr := QUEST_REWARD_APPROVAL * ratio
	var q_title := str(q.get("title", "Patron Request"))
	_complete_quest(state, p, faction_id, scaled_inf, q_title, scaled_appr, ratio)
	var c_spares := used_amt if is_spares else 0
	var c_missiles := 0 if is_spares else used_amt
	var pct := roundi(ratio * 100.0)
	var msg := "Completed %s Patron Quest (%s) via transport! (+%d Inf)" % [pname, q_title, roundi(scaled_inf)]
	if ratio < 0.999:
		var loss_txt := " after ambush losses" if intercepted_losses > 0 else ""
		msg = "Delivered %d/%d (%d%%) for %s%s — commensurate rewards (+%d Inf, +%.1f%% Approval)" % [
			used_amt, need, pct, pname, loss_txt, roundi(scaled_inf), scaled_appr]
	return {
		"completed": true,
		"partial": ratio < 0.999,
		"ratio": ratio,
		"goodwill": false,
		"inf_gain": scaled_inf,
		"approval_gain": scaled_appr,
		"consumed_spares": c_spares,
		"consumed_missiles": c_missiles,
		"msg": msg,
	}


static func notify_convoy_delivery(state, faction_id: String, sys_id: String, spares_delivered: int, missiles_delivered: int) -> Dictionary:
	if not is_minor_polity(sys_id) or not state.PLAYABLE_FACTIONS.has(faction_id) or not state.empires.has(faction_id):
		return {}
	if spares_delivered <= 0 and missiles_delivered <= 0:
		return {}
	var p := get_polity(state, sys_id)
	if p.is_empty() or str(p.get("status", "")) != "independent":
		return {}
	if state.systems.has(sys_id) and str((state.systems[sys_id] as Dictionary).get("owner", "")) != "neutral":
		return {}
	if bool((p.get("hostile_to", {}) as Dictionary).get(faction_id, false)):
		return {}
	var pname := str(p.get("name", sys_id))
	var q: Dictionary = p.get("active_quest", {})
	var qk := str(q.get("kind", ""))
	if not q.is_empty() and ((qk == "deliver_spares" and spares_delivered > 0) or (qk == "deliver_missiles" and missiles_delivered > 0)):
		var need := maxi(1, int(q.get("need_amt", 50)))
		var reward_inf := float(q.get("reward_inf", QUEST_REWARD_INF))
		var q_title := str(q.get("title", "Patron Request"))
		var is_spares := (qk == "deliver_spares")
		var delivered := spares_delivered if is_spares else missiles_delivered
		if not q.has("progress_by_faction") or typeof(q["progress_by_faction"]) != TYPE_DICTIONARY:
			q["progress_by_faction"] = {}
		var pmap: Dictionary = q["progress_by_faction"]
		var prev_prog := float(pmap.get(faction_id, float(q.get("progress", 0.0))))
		var rem_need := maxi(0, need - int(floor(prev_prog)))
		var used_amt := mini(delivered, maxi(1, rem_need))
		var new_prog := prev_prog + float(used_amt)
		pmap[faction_id] = new_prog
		q["progress"] = new_prog
		var c_spares := used_amt if is_spares else 0
		var c_missiles := 0 if is_spares else used_amt
		if new_prog >= float(need) - 0.001:
			_complete_quest(state, p, faction_id, reward_inf, q_title)
			return {
				"completed": true,
				"partial": false,
				"goodwill": false,
				"inf_gain": reward_inf,
				"consumed_spares": c_spares,
				"consumed_missiles": c_missiles,
				"msg": "Completed %s Patron Quest (%s) via BuLog Convoy! (+%d Inf)" % [pname, q_title, roundi(reward_inf)],
			}
		var unit_lbl := "Spares" if is_spares else "Missiles"
		var prog_msg := "Delivered %d/%d %s toward %s Patron Quest!" % [roundi(new_prog), need, unit_lbl, pname]
		return {
			"completed": false,
			"partial": true,
			"goodwill": false,
			"inf_gain": 0.0,
			"consumed_spares": c_spares,
			"consumed_missiles": c_missiles,
			"progress": new_prog,
			"need_amt": need,
			"msg": prog_msg,
		}
	# No matching delivery quest active: grant a capped goodwill Influence bonus for direct aid convoys
	var cur_inf := get_influence(state, faction_id, sys_id)
	if cur_inf < CONVOY_GOODWILL_CAP - 0.01:
		var gw_gain := minf(CONVOY_GOODWILL_INF, CONVOY_GOODWILL_CAP - cur_inf)
		_add_influence(state, p, faction_id, gw_gain)
		var gw_spares := mini(spares_delivered, 25) if spares_delivered > 0 else 0
		var gw_missiles := mini(missiles_delivered, 50) if (gw_spares == 0 and missiles_delivered > 0) else 0
		return {
			"completed": false,
			"partial": false,
			"goodwill": true,
			"inf_gain": gw_gain,
			"consumed_spares": gw_spares,
			"consumed_missiles": gw_missiles,
			"msg": "Goodwill supply delivery to %s (+%d Inf)" % [pname, roundi(gw_gain)],
		}
	return {
		"completed": false,
		"partial": false,
		"goodwill": false,
		"inf_gain": 0.0,
		"consumed_spares": 0,
		"consumed_missiles": 0,
		"msg": "Goodwill aid noted by %s (convoy goodwill capped at %d Inf — use Envoys or Patron Quests)" % [pname, roundi(CONVOY_GOODWILL_CAP)],
	}


static func declare_subjugation(state, faction_id: String, sys_id: String) -> Dictionary:
	if not POLITY_DEFS.has(sys_id) or not state.systems.has(sys_id) or not state.empires.has(faction_id) or not state.PLAYABLE_FACTIONS.has(faction_id):
		return {"ok": false, "msg": "Invalid minor polity or empire."}
	var p := get_polity(state, sys_id)
	if p.is_empty():
		init_polities(state)
		p = get_polity(state, sys_id)
	var sys: Dictionary = state.systems[sys_id]
	if str(p.get("status", "")) != "independent" or str(sys.get("owner", "")) != "neutral":
		return {"ok": false, "msg": "%s is no longer an independent polity." % str(p["name"])}
	var hmap: Dictionary = p["hostile_to"]
	if bool(hmap.get(faction_id, false)):
		return {"ok": false, "msg": "Already conducting a subjugation war against %s." % str(p["name"])}
	var emp: Dictionary = state.empires[faction_id]
	var appr := float(emp.get("approval", 60.0))
	if faction_id == str(state.player_faction) and appr < SUBJUGATION_MIN_APPROVAL:
		return {"ok": false, "msg": "Government Approval must be at least %.0f%% to declare subjugation war on an independent polity (currently %.0f%%)." % [
			SUBJUGATION_MIN_APPROVAL, appr]}
	hmap[faction_id] = true
	var inf: Dictionary = p["influence"]
	inf[faction_id] = 0.0
	# Cancel pending envoys from the aggressor
	var kept_pend: Array = []
	for item in (p.get("pending_envoys", []) as Array):
		var d: Dictionary = item
		if str(d.get("faction", "")) != faction_id:
			kept_pend.append(d)
	p["pending_envoys"] = kept_pend
	if str(p.get("patron_faction", "")) == faction_id:
		p["patron_faction"] = ""
	_refresh_patron(state, p, false)
	# Domestic & international diplomatic fallout
	emp["approval"] = clampf(appr + SUBJUGATION_APPROVAL_HIT, 5.0, 100.0)
	for other in state.PLAYABLE_FACTIONS:
		var o_str := str(other)
		if o_str != faction_id:
			var rk: String = str(state.diplo_key(faction_id, o_str))
			state.relations[rk] = clampi(int(state.relations.get(rk, 0)) + SUBJUGATION_REL_HIT, -100, 100)
	# Spawn Home Defense Squadron guarding the polity if not already present
	var has_defenders := false
	for flt_i in state.fleets_in_system(sys_id):
		if str((flt_i as Dictionary).get("faction", "")) == "neutral":
			has_defenders = true
			break
	if not bool(p.get("defense_spawned", false)) or not has_defenders:
		var pdef: Dictionary = POLITY_DEFS[sys_id]
		var hulls: Array = (pdef["defenders"] as Array).duplicate()
		state._create_fleet("neutral", "%s Home Guard" % str(pdef["short"]), sys_id, "guard", hulls)
		p["defense_spawned"] = true
	var a_short := str((state.FACTION_DEFS.get(faction_id, {}) as Dictionary).get("short", faction_id))
	if faction_id == str(state.player_faction):
		state.add_log("SUBJUGATION WAR: Declared war on %s (%.0f%% Gov Approval, %d Relations with major powers)! Defeat their Home Guard to besiege the system." % [
			str(p["name"]), SUBJUGATION_APPROVAL_HIT, SUBJUGATION_REL_HIT], "alert")
	else:
		state.add_log("GALACTIC NEWS: %s declared subjugation war on %s!" % [a_short, str(p["name"])], "alert")
	return {"ok": true, "msg": "Declared subjugation war on %s! Defeat their Home Defense Squadron before initiating orbital siege." % str(p["name"])}


static func mark_conquered(state, sys_id: String, winner_id: String) -> void:
	var p := get_polity(state, sys_id)
	if p.is_empty():
		return
	var prev_pat := str(p.get("patron_faction", ""))
	p["status"] = "conquered"
	p["patron_faction"] = ""
	p["active_quest"] = {}
	p["pending_envoys"] = []
	p["hostile_to"] = {}
	if prev_pat == str(state.player_faction) and winner_id != prev_pat:
		state.add_log("PATRON BOON LOST: %s was conquered and its unique Ally Boon has been permanently forfeited!" % str(p["name"]), "alert")


static func notify_event(state, faction_id: String, event_kind: String) -> void:
	if not state.PLAYABLE_FACTIONS.has(faction_id) or typeof(state.minor_polities) != TYPE_DICTIONARY:
		return
	var mp: Dictionary = state.minor_polities
	for sid in POLITY_ORDER:
		if not mp.has(sid):
			continue
		var p: Dictionary = mp[sid]
		if str(p.get("status", "")) != "independent":
			continue
		if bool((p.get("hostile_to", {}) as Dictionary).get(faction_id, false)):
			continue
		var q: Dictionary = p.get("active_quest", {})
		if q.is_empty():
			continue
		if str(q.get("kind", "")) == event_kind:
			var reward_inf := float(q.get("reward_inf", QUEST_REWARD_INF))
			var q_title := str(q.get("title", "Patron Request"))
			_complete_quest(state, p, faction_id, reward_inf, q_title)


static func _complete_quest(state, p: Dictionary, faction_id: String, reward_inf: float, q_title: String, approval_gain: float = QUEST_REWARD_APPROVAL, delivery_ratio: float = 1.0) -> void:
	var prev_kind := str((p.get("active_quest", {}) as Dictionary).get("kind", ""))
	if state.empires.has(faction_id):
		var emp: Dictionary = state.empires[faction_id]
		emp["approval"] = clampf(float(emp.get("approval", 60.0)) + approval_gain, 5.0, 100.0)
	if faction_id == str(state.player_faction):
		if delivery_ratio < 0.999:
			state.add_log("POLITY QUEST PARTIAL DELIVERY (%s): %s fulfilled at %d%% (+%d Influence, +%.1f%% Gov Approval)." % [
				str(p["name"]), q_title, roundi(delivery_ratio * 100.0), roundi(reward_inf), approval_gain], "econ")
		else:
			state.add_log("POLITY QUEST COMPLETE (%s): %s fulfilled (+%d Influence, +%.0f%% Gov Approval)!" % [
				str(p["name"]), q_title, roundi(reward_inf), approval_gain], "econ")
	_add_influence(state, p, faction_id, reward_inf)
	_roll_quest(state, p, prev_kind)


static func _add_influence(state, p: Dictionary, faction_id: String, delta: float) -> void:
	if str(p.get("status", "")) != "independent":
		return
	if bool((p.get("hostile_to", {}) as Dictionary).get(faction_id, false)):
		return
	var inf: Dictionary = p["influence"]
	var old_pat := str(p.get("patron_faction", ""))
	var old_v := float(inf.get(faction_id, 0.0))
	var new_v := clampf(old_v + delta, 0.0, 100.0)
	inf[faction_id] = new_v
	# If challenger hits 100 while another empire held Patron Ally status, oust the former patron cleanly
	if new_v >= ALLY_THRESHOLD and old_pat != "" and old_pat != faction_id:
		inf[old_pat] = minf(float(inf.get(old_pat, 0.0)), 88.0)
	_refresh_patron(state, p, true)


static func _refresh_patron(state, p: Dictionary, announce: bool) -> void:
	if str(p.get("status", "")) != "independent":
		p["patron_faction"] = ""
		return
	var old_pat := str(p.get("patron_faction", ""))
	var inf: Dictionary = p["influence"]
	var hmap: Dictionary = p.get("hostile_to", {})
	var best_fac := ""
	var best_val := ALLY_THRESHOLD - 0.001
	for fid in state.PLAYABLE_FACTIONS:
		var f_s := str(fid)
		if bool(hmap.get(f_s, false)):
			continue
		var v := float(inf.get(f_s, 0.0))
		if v >= ALLY_THRESHOLD and (v > best_val or (is_equal_approx(v, best_val) and f_s == old_pat)):
			best_val = v
			best_fac = f_s
	p["patron_faction"] = best_fac
	if announce and best_fac != old_pat:
		var pname := str(p["name"])
		var pf := str(state.player_faction)
		if best_fac == pf:
			var pdef: Dictionary = POLITY_DEFS.get(str(p["sys_id"]), {})
			state.add_log("POLITY ALLIANCE FORMED: %s named us their Sole Patron! Boon active: %s" % [
				pname, str(pdef.get("ally_summary", ""))], "econ")
		elif old_pat == pf:
			var rival_n := str((state.FACTION_DEFS.get(best_fac, {}) as Dictionary).get("name", best_fac)) if best_fac != "" else "none"
			state.add_log("PATRONAGE LOST: %s broke our Patron Alliance (new Patron: %s)!" % [pname, rival_n], "alert")
		elif best_fac != "":
			var w_short := str((state.FACTION_DEFS.get(best_fac, {}) as Dictionary).get("short", best_fac))
			state.add_log("GALACTIC DIPLOMACY: %s became Patron Ally of %s." % [w_short, pname], "info")


static func _roll_quest(state, p: Dictionary, exclude_kind: String) -> void:
	var sid := str(p["sys_id"])
	var pdef: Dictionary = POLITY_DEFS.get(sid, {})
	var pshort := str(pdef.get("short", sid.capitalize()))
	var pool: Array = []
	for qk in QUEST_KINDS:
		if qk != exclude_kind:
			pool.append(qk)
	var pick := str(pool[int(state.rng.randi_range(0, pool.size() - 1))])
	var qid := "pq_%s_%d" % [sid, int(floor(float(state.day_float))) + int(state.rng.randi_range(1, 999))]
	var title := ""
	var desc := ""
	var need_amt := 1
	if pick == "deliver_spares":
		need_amt = int(state.rng.randi_range(40, 60))
		title = "Orbital Spares Shipment"
		desc = "Deliver %d Spares to %s shipworks." % [need_amt, pshort]
	elif pick == "deliver_missiles":
		need_amt = int(state.rng.randi_range(12, 20)) * 10
		title = "Defense Munitions Contract"
		desc = "Deliver %d Standard Missiles to bolster %s orbital defenses." % [need_amt, pshort]
	elif pick == "patrol_orbit":
		need_amt = int(QUEST_PATROL_DAYS)
		title = "Show-the-Flag Naval Patrol"
		desc = "Station a friendly fleet in %s orbit for %d days." % [pshort, need_amt]
	elif pick == "clear_pirates":
		need_amt = 1
		title = "Anti-Piracy Sweep"
		desc = "Destroy a Pirate Base or win a fleet engagement against Silesian Corsairs."
	else:
		need_amt = 1
		title = "Intelligence Cooperation"
		desc = "Successfully complete any ONI covert operation to share sector intelligence."
	p["active_quest"] = {
		"id": qid,
		"kind": pick,
		"title": title,
		"desc": desc,
		"target_sys": sid,
		"need_amt": need_amt,
		"progress": 0.0,
		"progress_by_faction": {},
		"reward_inf": QUEST_REWARD_INF,
		"expires_day": float(state.day_float) + QUEST_LIFETIME_DAYS,
	}


static func step_days(state, dt_days: float) -> void:
	if dt_days <= 0.0 or typeof(state.minor_polities) != TYPE_DICTIONARY:
		return
	var mp: Dictionary = state.minor_polities
	var pf := str(state.player_faction)
	for sid in POLITY_ORDER:
		if not mp.has(sid):
			continue
		var p: Dictionary = mp[sid]
		if str(p.get("status", "")) != "independent":
			continue
		if state.systems.has(sid) and str((state.systems[sid] as Dictionary).get("owner", "")) != "neutral":
			p["status"] = "conquered"
			p["patron_faction"] = ""
			p["active_quest"] = {}
			continue
		# 1. Advance pending diplomatic envoys & aid shipments
		var pend: Array = p.get("pending_envoys", [])
		if not pend.is_empty():
			var kept: Array = []
			var arrived: Array = []
			for item in pend:
				var d: Dictionary = item
				d["days_left"] = float(d.get("days_left", 0.0)) - dt_days
				if float(d["days_left"]) <= 0.0:
					arrived.append(d)
				else:
					kept.append(d)
			p["pending_envoys"] = kept
			for arr_item in arrived:
				var ad: Dictionary = arr_item
				var afac := str(ad.get("faction", ""))
				var again := float(ad.get("inf_gain", ENVOY_INF_GAIN))
				var akind := str(ad.get("kind", "envoy"))
				if afac == pf and not bool((p.get("hostile_to", {}) as Dictionary).get(afac, false)):
					var lbl := "diplomatic envoy" if akind == "envoy" else "aid shipment"
					state.add_log("POLITY ARRIVAL: Our %s reached %s (+%d Influence)!" % [lbl, str(p["name"]), roundi(again)], "econ")
				_add_influence(state, p, afac, again)
		# 2. Advance active patron quest (patrol_orbit progress & expiration)
		var q: Dictionary = p.get("active_quest", {})
		if not q.is_empty():
			if float(state.day_float) >= float(q.get("expires_day", 0.0)):
				_roll_quest(state, p, str(q.get("kind", "")))
			elif str(q.get("kind", "")) == "patrol_orbit":
				var hmap: Dictionary = p.get("hostile_to", {})
				var present_factions: Dictionary = {}
				for flt_i in state.fleets_in_system(sid):
					var ff := str((flt_i as Dictionary).get("faction", ""))
					if state.PLAYABLE_FACTIONS.has(ff) and not bool(hmap.get(ff, false)):
						present_factions[ff] = true
				if not q.has("progress_by_faction") or typeof(q["progress_by_faction"]) != TYPE_DICTIONARY:
					q["progress_by_faction"] = {}
				var pmap: Dictionary = q["progress_by_faction"]
				var need_d := float(maxi(1, int(q.get("need_amt", int(QUEST_PATROL_DAYS)))))
				var winner_fac := ""
				for ff_k in present_factions.keys():
					var ffs := str(ff_k)
					var nv := float(pmap.get(ffs, 0.0)) + dt_days
					pmap[ffs] = nv
					if nv >= need_d and (winner_fac == "" or ffs == pf):
						winner_fac = ffs
				q["progress"] = minf(need_d, float(pmap.get(pf, 0.0)))
				if winner_fac != "":
					_complete_quest(state, p, winner_fac, float(q.get("reward_inf", QUEST_REWARD_INF)), str(q.get("title", "Show-the-Flag Naval Patrol")))
		else:
			_roll_quest(state, p, "")
		_refresh_patron(state, p, true)


static func monthly_tick(state) -> void:
	if typeof(state.minor_polities) != TYPE_DICTIONARY:
		return
	var mp: Dictionary = state.minor_polities
	var pf := str(state.player_faction)
	for sid in POLITY_ORDER:
		if not mp.has(sid):
			continue
		var p: Dictionary = mp[sid]
		if state.systems.has(sid) and str((state.systems[sid] as Dictionary).get("owner", "")) != "neutral":
			p["status"] = "conquered"
			p["patron_faction"] = ""
			p["active_quest"] = {}
			continue
		if str(p.get("status", "")) != "independent":
			continue
		# Subtle rival AI courting: solvent neighboring / peaceful AI empires gain +3..+6 Influence/month
		var hmap: Dictionary = p.get("hostile_to", {})
		for other in state.PLAYABLE_FACTIONS:
			var ai_f := str(other)
			if ai_f == pf or bool(hmap.get(ai_f, false)):
				continue
			if not state.empires.has(ai_f):
				continue
			var emp: Dictionary = state.empires[ai_f]
			if float(emp.get("treasury", 0.0)) < 250.0:
				continue
			# Check if AI owns a neighbor or is within 2 hops (or small chance anywhere)
			var is_near := false
			for nb in state.neighbors_of(sid):
				var nsid := str((nb as Dictionary).get("to", ""))
				if str((state.systems.get(nsid, {}) as Dictionary).get("owner", "")) == ai_f:
					is_near = true
					break
			var court_chance := 0.55 if is_near else 0.18
			if float(state.rng.randf()) <= court_chance:
				var gain := float(state.rng.randi_range(3, 6))
				_add_influence(state, p, ai_f, gain)
		_refresh_patron(state, p, true)


static func annual_tick(state, year_num: int) -> void:
	if typeof(state.minor_polities) != TYPE_DICTIONARY:
		return
	for fid in state.PLAYABLE_FACTIONS:
		var f_s := str(fid)
		if not state.empires.has(f_s):
			continue
		var boons := boons_for(state, f_s)
		var grant := int(boons.get("erewhon_annual_grant", 0))
		if grant > 0:
			var emp: Dictionary = state.empires[f_s]
			emp["treasury"] = float(emp.get("treasury", 0.0)) + float(grant)
			if f_s == str(state.player_faction):
				state.add_log("EREWHON ALLY BOON (%d PD): +%d Cr annual wormhole tariff grant deposited into Treasury!" % [year_num, grant], "econ")


static func boons_for(state, faction_id: String) -> Dictionary:
	var out := {
		"econ_mult": 1.0,
		"erewhon_annual_grant": 0,
		"spares_mult": 1.0,
		"convoy_speed_mult": 1.0,
		"stealth_ew_prod_mult": 1.0,
		"res_def_msl_mult": 1.0,
		"res_prop_mult": 1.0,
		"res_sens_mult": 1.0,
		"oni_succ_bonus": 0,
		"acad_grads_bonus": 0,
		"crew_power_mult": 1.0,
		"tactical_sidewall_mult": 1.0,
		"tactical_accel_mult": 1.0,
		"tactical_boarding_mult": 1.0,
		"grayson_annual_officer": false,
		"ally_names": [],
		"friendly_names": [],
	}
	if state == null or faction_id == "" or typeof(state.minor_polities) != TYPE_DICTIONARY:
		return out
	var mp: Dictionary = state.minor_polities
	var allies: Array = out["ally_names"]
	var friendlies: Array = out["friendly_names"]
	for sid in POLITY_ORDER:
		if not mp.has(sid) or typeof(mp[sid]) != TYPE_DICTIONARY:
			continue
		var p: Dictionary = mp[sid]
		if str(p.get("status", "")) != "independent":
			continue
		if state.systems.has(sid) and str((state.systems[sid] as Dictionary).get("owner", "")) != "neutral":
			continue
		var is_ally := str(p.get("patron_faction", "")) == faction_id
		var inf_v := float((p.get("influence", {}) as Dictionary).get(faction_id, 0.0))
		var is_fr := (not is_ally) and (inf_v >= FRIENDLY_THRESHOLD)
		if not is_ally and not is_fr:
			continue
		var pshort := str((POLITY_DEFS[sid] as Dictionary)["short"])
		if is_ally:
			allies.append(pshort)
		else:
			friendlies.append(pshort)
		match sid:
			"grayson":
				if is_ally:
					out["tactical_sidewall_mult"] = 1.15
					out["tactical_accel_mult"] = 1.05
					out["res_def_msl_mult"] = 1.20
					out["res_prop_mult"] = 1.15
					out["grayson_annual_officer"] = true
				else:
					out["res_def_msl_mult"] = 1.10
					out["res_prop_mult"] = 1.08
			"erewhon":
				if is_ally:
					out["econ_mult"] = 1.18
					out["erewhon_annual_grant"] = EREWHON_ANNUAL_TARIFF_CR
				else:
					out["econ_mult"] = 1.09
			"zanzibar":
				if is_ally:
					out["spares_mult"] = 1.25
					out["convoy_speed_mult"] = 1.15
				else:
					out["spares_mult"] = 1.12
			"alizon":
				if is_ally:
					out["oni_succ_bonus"] = 20
					out["res_sens_mult"] = 1.20
				else:
					out["res_sens_mult"] = 1.10
			"trevors_star":
				if is_ally:
					out["acad_grads_bonus"] = 35
					out["crew_power_mult"] = 1.15
				else:
					out["acad_grads_bonus"] = 15
			"torch":
				if is_ally:
					out["stealth_ew_prod_mult"] = 1.25
					out["tactical_boarding_mult"] = 1.20
				else:
					out["stealth_ew_prod_mult"] = 1.12
	return out


static func sanitize_dict(state, raw) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var raw_d: Dictionary = raw
	for sid in POLITY_ORDER:
		if not state.systems.has(sid):
			continue
		if not raw_d.has(sid) or typeof(raw_d[sid]) != TYPE_DICTIONARY:
			continue
		var src: Dictionary = raw_d[sid]
		var entry := _default_polity_entry(state, sid)
		var st_val := str(src.get("status", "independent"))
		entry["status"] = st_val if (st_val == "independent" or st_val == "conquered") else "independent"
		var pat := str(src.get("patron_faction", ""))
		entry["patron_faction"] = pat if state.PLAYABLE_FACTIONS.has(pat) else ""
		var raw_inf = src.get("influence", {})
		if typeof(raw_inf) == TYPE_DICTIONARY:
			var inf_map: Dictionary = entry["influence"]
			for fid in state.PLAYABLE_FACTIONS:
				var f_s := str(fid)
				inf_map[f_s] = clampf(float((raw_inf as Dictionary).get(f_s, 0.0)), 0.0, 100.0)
		var raw_ecd = src.get("envoy_cd_day", {})
		if typeof(raw_ecd) == TYPE_DICTIONARY:
			var ecd: Dictionary = {}
			for fk in (raw_ecd as Dictionary).keys():
				var fks := str(fk)
				if state.PLAYABLE_FACTIONS.has(fks):
					ecd[fks] = clampf(float((raw_ecd as Dictionary)[fk]), 0.0, 99999.0)
			entry["envoy_cd_day"] = ecd
		var raw_acd = src.get("aid_cd_day", {})
		if typeof(raw_acd) == TYPE_DICTIONARY:
			var acd: Dictionary = {}
			for fk2 in (raw_acd as Dictionary).keys():
				var fks2 := str(fk2)
				if state.PLAYABLE_FACTIONS.has(fks2):
					acd[fks2] = clampf(float((raw_acd as Dictionary)[fk2]), 0.0, 99999.0)
			entry["aid_cd_day"] = acd
		var raw_pe = src.get("pending_envoys", [])
		var clean_pe: Array = []
		if typeof(raw_pe) == TYPE_ARRAY:
			for pe_item in (raw_pe as Array):
				if clean_pe.size() >= 8:
					break
				if typeof(pe_item) != TYPE_DICTIONARY:
					continue
				var pd: Dictionary = pe_item
				var pfac := str(pd.get("faction", ""))
				if not state.PLAYABLE_FACTIONS.has(pfac):
					continue
				clean_pe.append({
					"faction": pfac,
					"kind": str(pd.get("kind", "envoy")),
					"days_left": clampf(float(pd.get("days_left", 10.0)), 0.0, 90.0),
					"days_total": clampf(float(pd.get("days_total", 12.0)), 1.0, 90.0),
					"inf_gain": clampf(float(pd.get("inf_gain", ENVOY_INF_GAIN)), 0.0, 100.0),
				})
		entry["pending_envoys"] = clean_pe
		var raw_q = src.get("active_quest", {})
		if typeof(raw_q) == TYPE_DICTIONARY and not (raw_q as Dictionary).is_empty():
			var qd: Dictionary = (raw_q as Dictionary).duplicate(true)
			var qk := str(qd.get("kind", ""))
			if QUEST_KINDS.has(qk):
				qd["need_amt"] = clampi(int(qd.get("need_amt", 1)), 1, 500)
				qd["progress"] = clampf(float(qd.get("progress", 0.0)), 0.0, 500.0)
				qd["reward_inf"] = clampf(float(qd.get("reward_inf", QUEST_REWARD_INF)), 1.0, 100.0)
				qd["expires_day"] = clampf(float(qd.get("expires_day", float(state.day_float) + QUEST_LIFETIME_DAYS)), 0.0, 99999.0)
				if not qd.has("progress_by_faction") or typeof(qd["progress_by_faction"]) != TYPE_DICTIONARY:
					qd["progress_by_faction"] = {}
				entry["active_quest"] = qd
		var raw_h = src.get("hostile_to", {})
		if typeof(raw_h) == TYPE_DICTIONARY:
			var hm: Dictionary = {}
			for hk in (raw_h as Dictionary).keys():
				var hks := str(hk)
				if state.PLAYABLE_FACTIONS.has(hks) and bool((raw_h as Dictionary)[hk]):
					hm[hks] = true
			entry["hostile_to"] = hm
		entry["defense_spawned"] = bool(src.get("defense_spawned", false))
		out[sid] = entry
	return out
