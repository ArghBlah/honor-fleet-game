# Build 135: Living Civilian Trade Lanes — Staged Maturation, Visual Cap & Mutual Empire Benefits.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
class_name TradeLanes
extends RefCounted

const MinorPolitiesType = preload("res://scripts/strategic/minor_polities.gd")
const DomesticFactionsType = preload("res://scripts/strategic/domestic_factions.gd")

const MAX_VALUE := 120.0
const MAX_APPROVAL_PER_MONTH := 1.0

# Discrete improvement stages with strictly capped visual width/glow so lanes never crowd the map.
# Both endpoint systems receive the stage's monthly trade Cr & Spares dividend.
const STAGE_DEFS := [
	{
		"stage": 0,
		"name": "Frontier Trail",
		"short": "S0",
		"min_val": 0.0,
		"cr_per_side": 0.0,
		"spares_per_side": 0,
		"approval_per_side": 0.0,
		"customs_bonus": 0.0,
		"line_width": 1.3,
		"glow_width": 0.0,
		"glow_alpha": 0.0,
		"color": Color(0.26, 0.42, 0.58, 0.42),
		"pulse_color": Color(0.48, 0.82, 0.98, 0.44),
		"pulse_speed": 0.12,
	},
	{
		"stage": 1,
		"name": "Local Route",
		"short": "S1",
		"min_val": 25.0,
		"cr_per_side": 6.0,
		"spares_per_side": 2,
		"approval_per_side": 0.0,
		"customs_bonus": 0.05,
		"line_width": 1.6,
		"glow_width": 0.0,
		"glow_alpha": 0.0,
		"color": Color(0.24, 0.66, 0.52, 0.62),
		"pulse_color": Color(0.42, 0.90, 0.68, 0.62),
		"pulse_speed": 0.16,
	},
	{
		"stage": 2,
		"name": "Regional Corridor",
		"short": "S2",
		"min_val": 55.0,
		"cr_per_side": 14.0,
		"spares_per_side": 5,
		"approval_per_side": 0.0,
		"customs_bonus": 0.10,
		"line_width": 2.1,
		"glow_width": 3.8,
		"glow_alpha": 0.11,
		"color": Color(0.24, 0.84, 0.56, 0.78),
		"pulse_color": Color(0.54, 1.0, 0.72, 0.76),
		"pulse_speed": 0.20,
	},
	{
		"stage": 3,
		"name": "Bustling Arterial",
		"short": "S3",
		"min_val": 85.0,
		"cr_per_side": 24.0,
		"spares_per_side": 9,
		"approval_per_side": 0.15,
		"customs_bonus": 0.15,
		"line_width": 2.6,
		"glow_width": 4.8,
		"glow_alpha": 0.15,
		"color": Color(0.32, 0.96, 0.62, 0.88),
		"pulse_color": Color(0.74, 1.0, 0.62, 0.88),
		"pulse_speed": 0.25,
	},
	{
		"stage": 4,
		"name": "Imperial Lifeline",
		"short": "S4",
		"min_val": 115.0,
		"cr_per_side": 38.0,
		"spares_per_side": 14,
		"approval_per_side": 0.25,
		"customs_bonus": 0.22,
		"line_width": 3.0,
		"glow_width": 5.8,
		"glow_alpha": 0.18,
		"color": Color(0.46, 1.0, 0.66, 0.95),
		"pulse_color": Color(1.0, 0.94, 0.54, 0.95),
		"pulse_speed": 0.30,
	},
]


static func lane_key(a: String, b: String) -> String:
	return "%s|%s" % ([a, b] if a < b else [b, a])


static func stage_for_value(val: float) -> int:
	var v := clampf(val, 0.0, MAX_VALUE)
	for i in range(STAGE_DEFS.size() - 1, -1, -1):
		if v >= float((STAGE_DEFS[i] as Dictionary)["min_val"]):
			return i
	return 0


static func stage_def(stage: int) -> Dictionary:
	var idx := clampi(stage, 0, STAGE_DEFS.size() - 1)
	return STAGE_DEFS[idx] as Dictionary


static func lane_value(state, a: String, b: String) -> float:
	if state == null or typeof(state.trade_lanes) != TYPE_DICTIONARY:
		return 0.0
	var k := lane_key(a, b)
	if not (state.trade_lanes as Dictionary).has(k):
		return 0.0
	var rec: Dictionary = state.trade_lanes[k]
	return clampf(float(rec.get("value", 0.0)), 0.0, MAX_VALUE)


static func lane_stage_info(state, a: String, b: String) -> Dictionary:
	var val := lane_value(state, a, b)
	var stg := stage_for_value(val)
	var def := stage_def(stg).duplicate()
	def["value"] = val
	return def


static func lane_stage_readonly(state, a: String, b: String) -> Dictionary:
	var val := lane_value(state, a, b)
	var stg := stage_for_value(val)
	return {"stage": stg, "value": val, "sdef": stage_def(stg)}


static func init_lanes(state) -> void:
	if state == null:
		return
	if typeof(state.trade_lanes) != TYPE_DICTIONARY:
		state.trade_lanes = {}
	var tlanes: Dictionary = state.trade_lanes
	var had_existing := not tlanes.is_empty()
	for lane in state.hyper_lanes:
		if typeof(lane) != TYPE_DICTIONARY:
			continue
		var ld: Dictionary = lane
		var a := str(ld.get("a", ""))
		var b := str(ld.get("b", ""))
		if not state.systems.has(a) or not state.systems.has(b):
			continue
		var k := lane_key(a, b)
		if tlanes.has(k):
			continue
		var sa: Dictionary = state.systems[a]
		var sb: Dictionary = state.systems[b]
		var owa := str(sa.get("owner", ""))
		var owb := str(sb.get("owner", ""))
		var init_v := 0.0
		if not had_existing:
			var is_wh := bool(ld.get("wormhole", false))
			var peaceful: bool = (owa != "" and owb != "" and not bool(state.is_hostile(owa, owb)))
			if is_wh and peaceful:
				init_v = 42.0
			elif peaceful and (bool(sa.get("shipyard", false)) or bool(sb.get("shipyard", false))):
				init_v = 22.0
			elif peaceful:
				init_v = 8.0
		tlanes[k] = {
			"a": a if a < b else b,
			"b": b if a < b else a,
			"value": init_v,
			"stage": stage_for_value(init_v),
			"transits": 0,
			"wormhole": bool(ld.get("wormhole", false)),
		}


static func record_trader_transit(state, from_s: String, to_s: String, is_wormhole: bool = false) -> void:
	if state == null or from_s == "" or to_s == "" or from_s == to_s:
		return
	if not state.systems.has(from_s) or not state.systems.has(to_s):
		return
	if typeof(state.trade_lanes) != TYPE_DICTIONARY:
		state.trade_lanes = {}
	var k := lane_key(from_s, to_s)
	var sa: Dictionary = state.systems[from_s]
	var sb: Dictionary = state.systems[to_s]
	var owa := str(sa.get("owner", ""))
	var owb := str(sb.get("owner", ""))
	# No trade lane growth if either endpoint is blockaded or endpoints are at war
	if str(sa.get("blockaded_by", "")) != "" or str(sb.get("blockaded_by", "")) != "":
		return
	if owa != "" and owb != "" and state.is_hostile(owa, owb):
		return
	var tlanes: Dictionary = state.trade_lanes
	if not tlanes.has(k):
		tlanes[k] = {
			"a": from_s if from_s < to_s else to_s,
			"b": to_s if from_s < to_s else from_s,
			"value": 0.0,
			"stage": 0,
			"transits": 0,
			"wormhole": is_wormhole,
		}
	var rec: Dictionary = tlanes[k]
	var old_stage := stage_for_value(float(rec.get("value", 0.0)))
	var gain := 1.8
	if is_wormhole or bool(sa.get("wormhole_hub", false)) or bool(sb.get("wormhole_hub", false)):
		gain += 0.9
	if owa != "" and owb != "" and owa != owb:
		var dk: String = str(state.diplo_key(owa, owb))
		if str(state.treaties.get(dk, "")) == "trade":
			gain += 0.7
	var new_val := clampf(float(rec.get("value", 0.0)) + gain, 0.0, MAX_VALUE)
	var new_stage := stage_for_value(new_val)
	rec["value"] = new_val
	rec["stage"] = new_stage
	rec["transits"] = int(rec.get("transits", 0)) + 1
	if new_stage > old_stage:
		if state.PLAYABLE_FACTIONS.has(owa):
			DomesticFactionsType.on_trade_promoted(state, owa, new_stage)
		if owb != owa and state.PLAYABLE_FACTIONS.has(owb):
			DomesticFactionsType.on_trade_promoted(state, owb, new_stage)
		var pf := str(state.player_faction)
		if owa == pf or owb == pf:
			var sdef := stage_def(new_stage)
			state.add_log("TRADE LANE PROMOTED: %s <-> %s reached Stage %d (%s) — both sides gain +%d Cr & +%d Spares/mo!" % [
				str(sa.get("name", from_s)), str(sb.get("name", to_s)), new_stage,
				str(sdef["name"]), roundi(float(sdef["cr_per_side"])), int(sdef["spares_per_side"])], "econ")


static func on_system_raided(state, sys_id: String) -> void:
	if state == null or typeof(state.trade_lanes) != TYPE_DICTIONARY or sys_id == "":
		return
	var pf := str(state.player_faction)
	var tlanes: Dictionary = state.trade_lanes
	for k in tlanes.keys():
		var rec: Dictionary = tlanes[k]
		var a := str(rec.get("a", ""))
		var b := str(rec.get("b", ""))
		if a != sys_id and b != sys_id:
			continue
		var old_val := float(rec.get("value", 0.0))
		if old_val <= 0.01:
			continue
		var old_stage := stage_for_value(old_val)
		var new_val := maxf(0.0, old_val - 10.0)
		var new_stage := stage_for_value(new_val)
		rec["value"] = new_val
		rec["stage"] = new_stage
		if new_stage < old_stage and state.systems.has(a) and state.systems.has(b):
			var sa: Dictionary = state.systems[a]
			var sb: Dictionary = state.systems[b]
			var oa := str(sa.get("owner", ""))
			var ob := str(sb.get("owner", ""))
			if state.PLAYABLE_FACTIONS.has(oa):
				DomesticFactionsType.on_trade_disrupted(state, oa, sys_id)
			if ob != oa and state.PLAYABLE_FACTIONS.has(ob):
				DomesticFactionsType.on_trade_disrupted(state, ob, sys_id)
			if oa == pf or ob == pf:
				var sdef := stage_def(new_stage)
				state.add_log("TRADE DISRUPTED: Raiding in %s degraded %s <-> %s to Stage %d (%s)!" % [
					str((state.systems[sys_id] as Dictionary).get("name", sys_id)),
					str(sa.get("name", a)), str(sb.get("name", b)), new_stage, str(sdef["name"])], "alert")


static func monthly_tick(state) -> void:
	if state == null or typeof(state.trade_lanes) != TYPE_DICTIONARY:
		return
	var tlanes: Dictionary = state.trade_lanes
	var approval_gains: Dictionary = {}
	for k in tlanes.keys():
		var rec: Dictionary = tlanes[k]
		var a := str(rec.get("a", ""))
		var b := str(rec.get("b", ""))
		if not state.systems.has(a) or not state.systems.has(b):
			continue
		var sa: Dictionary = state.systems[a]
		var sb: Dictionary = state.systems[b]
		var owa := str(sa.get("owner", ""))
		var owb := str(sb.get("owner", ""))
		var blk_a := str(sa.get("blockaded_by", "")) != ""
		var blk_b := str(sb.get("blockaded_by", "")) != ""
		var at_war: bool = (owa != "" and owb != "" and bool(state.is_hostile(owa, owb)))
		var tariffed: bool = false
		if owa != "" and owb != "" and owa != owb and typeof(state.tariff_squeezes) == TYPE_DICTIONARY:
			var tdk: String = str(state.diplo_key(owa, owb))
			tariffed = bool((state.tariff_squeezes as Dictionary).get(tdk, false))
		var decay := 1.2
		if at_war:
			decay = 8.0
		elif blk_a or blk_b:
			decay = 6.0
		elif tariffed:
			decay = 3.2
		var new_val := maxf(0.0, float(rec.get("value", 0.0)) - decay)
		var stg := stage_for_value(new_val)
		rec["value"] = new_val
		rec["stage"] = stg
		if stg <= 0 or at_war:
			continue
		var sdef := stage_def(stg)
		var appr_b := float(sdef["approval_per_side"])
		if appr_b > 0.0:
			if not blk_a and state.PLAYABLE_FACTIONS.has(owa):
				approval_gains[owa] = float(approval_gains.get(owa, 0.0)) + appr_b
			if not blk_b and state.PLAYABLE_FACTIONS.has(owb):
				approval_gains[owb] = float(approval_gains.get(owb, 0.0)) + appr_b
		# Commercial ties: active trade lanes linking a playable empire to an independent Minor Polity build goodwill!
		var inf_gain := 0.5 * float(stg)
		if not blk_a and not blk_b:
			if state.PLAYABLE_FACTIONS.has(owa) and owb == "neutral" and MinorPolitiesType.is_minor_polity(b):
				var pol_b: Dictionary = MinorPolitiesType.get_polity(state, b)
				if not pol_b.is_empty():
					MinorPolitiesType._add_influence(state, pol_b, owa, inf_gain)
			elif state.PLAYABLE_FACTIONS.has(owb) and owa == "neutral" and MinorPolitiesType.is_minor_polity(a):
				var pol_a: Dictionary = MinorPolitiesType.get_polity(state, a)
				if not pol_a.is_empty():
					MinorPolitiesType._add_influence(state, pol_a, owb, inf_gain)
	for fid in approval_gains.keys():
		if state.empires.has(fid):
			var add_a := minf(MAX_APPROVAL_PER_MONTH, float(approval_gains[fid]))
			DomesticFactionsType.apply_approval_delta(state, str(fid), add_a, {"merchants": 1.35, "public": 1.0, "nobility": 0.7, "admiralty": 0.4})


# Returns monthly mutual trade-lane Cr, Spares, and connected matured lane summaries for one star system.
static func system_trade_bonus(state, sys_id: String, faction_id: String) -> Dictionary:
	var out := {
		"econ_cr": 0.0,
		"spares": 0,
		"approval": 0.0,
		"customs_bonus": 0.0,
		"active_count": 0,
		"best_stage": 0,
		"lanes": [],
	}
	if state == null or typeof(state.trade_lanes) != TYPE_DICTIONARY or not state.systems.has(sys_id):
		return out
	var sys: Dictionary = state.systems[sys_id]
	if str(sys.get("blockaded_by", "")) != "":
		return out
	var tlanes: Dictionary = state.trade_lanes
	var seen_other: Dictionary = {}
	for nb_item in state.neighbors_of(sys_id):
		var nb: Dictionary = nb_item
		var other_id := str(nb.get("to", ""))
		if other_id == "" or other_id == sys_id or seen_other.has(other_id) or not state.systems.has(other_id):
			continue
		seen_other[other_id] = true
		var k := lane_key(sys_id, other_id)
		if not tlanes.has(k):
			continue
		var rec: Dictionary = tlanes[k]
		var other_sys: Dictionary = state.systems[other_id]
		var other_owner := str(other_sys.get("owner", ""))
		if other_owner != "" and faction_id != "" and state.is_hostile(faction_id, other_owner):
			continue
		var val := clampf(float(rec.get("value", 0.0)), 0.0, MAX_VALUE)
		var stg := stage_for_value(val)
		if stg <= 0:
			continue
		var sdef := stage_def(stg)
		var cr_side: float = float(sdef["cr_per_side"])
		if other_owner != "" and faction_id != "" and other_owner != faction_id and typeof(state.tariff_squeezes) == TYPE_DICTIONARY:
			var sdk: String = str(state.diplo_key(faction_id, other_owner))
			if bool((state.tariff_squeezes as Dictionary).get(sdk, false)):
				cr_side *= 0.65
		out["econ_cr"] = float(out["econ_cr"]) + cr_side
		out["spares"] = int(out["spares"]) + int(sdef["spares_per_side"])
		out["approval"] = float(out["approval"]) + float(sdef["approval_per_side"])
		out["customs_bonus"] = maxf(float(out["customs_bonus"]), float(sdef["customs_bonus"]))
		out["active_count"] = int(out["active_count"]) + 1
		out["best_stage"] = maxi(int(out["best_stage"]), stg)
		(out["lanes"] as Array).append({
			"other_id": other_id,
			"other_name": str(other_sys.get("name", other_id)),
			"stage": stg,
			"stage_short": str(sdef["short"]),
			"stage_name": str(sdef["name"]),
			"value": val,
			"cr": cr_side,
			"spares": int(sdef["spares_per_side"]),
		})
	return out


static func sanitize_dict(state, raw_dict: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k in raw_dict.keys():
		if typeof(raw_dict[k]) != TYPE_DICTIONARY:
			continue
		var rec: Dictionary = (raw_dict[k] as Dictionary).duplicate(true)
		var a := str(rec.get("a", ""))
		var b := str(rec.get("b", ""))
		if not state.systems.has(a) or not state.systems.has(b) or a == b:
			continue
		var ck := lane_key(a, b)
		var val := clampf(float(rec.get("value", 0.0)), 0.0, MAX_VALUE)
		out[ck] = {
			"a": a if a < b else b,
			"b": b if a < b else a,
			"value": val,
			"stage": stage_for_value(val),
			"transits": maxi(0, int(rec.get("transits", 0))),
			"wormhole": bool(rec.get("wormhole", false)),
		}
	return out
