# Build 138: High Command — Government-Appointed First Space Lord & Physical Admiral Flagship Embarkation.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
class_name HighCommand
extends RefCounted

const BuPersType = preload("res://scripts/strategic/bupers_system.gd")

const TITLE_BY_FACTION := {
	"manticore": "First Space Lord",
	"haven": "Chief of Naval Operations",
	"andermani": "Grossadmiral of the Imperial Fleet",
	"silesia": "Confederacy Fleet Marshal",
}

const APPOINTING_BODY := {
	"manticore": "Parliament & the Crown",
	"haven": "the Republic/Committee Government",
	"andermani": "Emperor Gustav XI",
	"silesia": "the Silesian Assembly",
}

const FSL_ROSTERS := {
	"manticore": [
		{
			"id": "fsl_caparelli",
			"name": "Admiral Sir Thomas Caparelli",
			"trait": "Strategic Visionary",
			"style": "warfighter",
			"power_mult": 1.06,
			"transit_mult": 1.05,
			"yard_mult": 1.08,
			"upkeep_mult": 0.96,
			"summary": "Fleet Power +6% · Transit +5% · Shipyards +8% · Upkeep -4%",
		},
		{
			"id": "fsl_whitehaven",
			"name": "Admiral Hamish Alexander, Earl of White Haven",
			"portrait_id": "manticore/white_haven",
			"trait": "Master of Fleet Battle",
			"style": "warfighter",
			"power_mult": 1.10,
			"transit_mult": 1.04,
			"yard_mult": 1.04,
			"upkeep_mult": 1.00,
			"summary": "Fleet Power +10% · Transit +4% · Shipyards +4%",
		},
		{
			"id": "fsl_givens",
			"name": "Admiral Lady Patricia Givens",
			"trait": "Intelligence & Logistics Director",
			"style": "balanced",
			"power_mult": 1.04,
			"transit_mult": 1.07,
			"yard_mult": 1.06,
			"upkeep_mult": 0.93,
			"summary": "Fleet Power +4% · Transit +7% · Shipyards +6% · Upkeep -7%",
		},
		{
			"id": "fsl_janacek",
			"name": "Admiral Sir Edward Janacek",
			"trait": "Political Bureaucrat",
			"style": "political",
			"power_mult": 0.96,
			"transit_mult": 0.96,
			"yard_mult": 0.94,
			"upkeep_mult": 0.95,
			"summary": "Fleet Power -4% · Transit -4% · Shipyards -6% · Upkeep -5% (Peacetime Cost-Cutter)",
		},
		{
			"id": "fsl_pendelton",
			"name": "Admiral Sir Arthur Pendelton",
			"trait": "Convoy & Trade Protector",
			"style": "balanced",
			"power_mult": 1.03,
			"transit_mult": 1.08,
			"yard_mult": 1.05,
			"upkeep_mult": 0.94,
			"summary": "Fleet Power +3% · Transit +8% · Shipyards +5% · Upkeep -6%",
		},
		{
			"id": "fsl_bainbridge",
			"name": "Admiral Lady Eleanor Bainbridge",
			"trait": "Wall of Battle Tactician",
			"style": "warfighter",
			"power_mult": 1.09,
			"transit_mult": 1.03,
			"yard_mult": 1.06,
			"upkeep_mult": 0.99,
			"summary": "Fleet Power +9% · Transit +3% · Shipyards +6% · Upkeep -1%",
		},
		{
			"id": "fsl_macleod",
			"name": "Admiral Sir Alistair MacLeod",
			"trait": "Grand Alliance Admiral",
			"style": "warfighter",
			"power_mult": 1.07,
			"transit_mult": 1.06,
			"yard_mult": 1.04,
			"upkeep_mult": 0.97,
			"summary": "Fleet Power +7% · Transit +6% · Shipyards +4% · Upkeep -3%",
		},
	],
	"haven": [
		{
			"id": "fsl_theisman",
			"name": "Admiral Thomas Theisman",
			"portrait_id": "haven/thomas_theisman",
			"trait": "Reformer & Tactician",
			"style": "warfighter",
			"power_mult": 1.08,
			"transit_mult": 1.05,
			"yard_mult": 1.06,
			"upkeep_mult": 0.96,
			"summary": "Fleet Power +8% · Transit +5% · Shipyards +6% · Upkeep -4%",
		},
		{
			"id": "fsl_mcqueen",
			"name": "Admiral Esther McQueen",
			"trait": "Relentless Offensive",
			"style": "warfighter",
			"power_mult": 1.10,
			"transit_mult": 1.06,
			"yard_mult": 1.05,
			"upkeep_mult": 1.02,
			"summary": "Fleet Power +10% · Transit +6% · Shipyards +5% · Upkeep +2%",
		},
		{
			"id": "fsl_parnell",
			"name": "Admiral Amos Parnell",
			"trait": "Steady Traditionalist",
			"style": "balanced",
			"power_mult": 1.04,
			"transit_mult": 1.02,
			"yard_mult": 1.04,
			"upkeep_mult": 0.96,
			"summary": "Fleet Power +4% · Transit +2% · Shipyards +4% · Upkeep -4%",
		},
		{
			"id": "fsl_stjust",
			"name": "Commissioner-Admiral Henri Danton",
			"portrait_id": "haven/oscar_saint_just",
			"trait": "Political Commissar",
			"style": "political",
			"power_mult": 0.95,
			"transit_mult": 0.96,
			"yard_mult": 0.95,
			"upkeep_mult": 1.04,
			"summary": "Fleet Power -5% · Transit -4% · Shipyards -5% · Upkeep +4% (Political Appointee)",
		},
		{
			"id": "fsl_rousseau",
			"name": "Admiral Camille Rousseau",
			"trait": "Operational Security Specialist",
			"style": "balanced",
			"power_mult": 1.05,
			"transit_mult": 1.06,
			"yard_mult": 1.05,
			"upkeep_mult": 0.95,
			"summary": "Fleet Power +5% · Transit +6% · Shipyards +5% · Upkeep -5%",
		},
		{
			"id": "fsl_delacroix",
			"name": "Admiral Sebastien Delacroix",
			"trait": "Missile Saturation Architect",
			"style": "warfighter",
			"power_mult": 1.09,
			"transit_mult": 1.04,
			"yard_mult": 1.07,
			"upkeep_mult": 1.01,
			"summary": "Fleet Power +9% · Transit +4% · Shipyards +7% · Upkeep +1%",
		},
		{
			"id": "fsl_beaumont",
			"name": "Admiral Nathalie Beaumont",
			"trait": "Republican Fleet Mobilizer",
			"style": "balanced",
			"power_mult": 1.04,
			"transit_mult": 1.07,
			"yard_mult": 1.06,
			"upkeep_mult": 0.94,
			"summary": "Fleet Power +4% · Transit +7% · Shipyards +6% · Upkeep -6%",
		},
	],
	"andermani": [
		{
			"id": "fsl_chienlu",
			"name": "Grossadmiral Chien-Lu Anderman",
			"portrait_id": "andermani/chien_lu_anderman",
			"trait": "Imperial Strategist",
			"style": "warfighter",
			"power_mult": 1.08,
			"transit_mult": 1.06,
			"yard_mult": 1.05,
			"upkeep_mult": 0.97,
			"summary": "Fleet Power +8% · Transit +6% · Shipyards +5% · Upkeep -3%",
		},
		{
			"id": "fsl_rabenstrange",
			"name": "Admiral Gustav von Rabenstrange",
			"trait": "Cruiser Warfare Master",
			"style": "balanced",
			"power_mult": 1.05,
			"transit_mult": 1.08,
			"yard_mult": 1.03,
			"upkeep_mult": 0.95,
			"summary": "Fleet Power +5% · Transit +8% · Shipyards +3% · Upkeep -5%",
		},
		{
			"id": "fsl_steuben",
			"name": "Grossadmiral Friedrich von Steuben",
			"trait": "Prussian-School Disciplinarian",
			"style": "warfighter",
			"power_mult": 1.09,
			"transit_mult": 1.04,
			"yard_mult": 1.05,
			"upkeep_mult": 0.98,
			"summary": "Fleet Power +9% · Transit +4% · Shipyards +5% · Upkeep -2%",
		},
		{
			"id": "fsl_chen",
			"name": "Admiral Mei-Ling Chen",
			"trait": "Long-Range Flank Planner",
			"style": "balanced",
			"power_mult": 1.06,
			"transit_mult": 1.07,
			"yard_mult": 1.04,
			"upkeep_mult": 0.94,
			"summary": "Fleet Power +6% · Transit +7% · Shipyards +4% · Upkeep -6%",
		},
		{
			"id": "fsl_kreutz",
			"name": "Admiral Dieter von Kreutz",
			"trait": "Heavy Battleline Commander",
			"style": "warfighter",
			"power_mult": 1.07,
			"transit_mult": 1.03,
			"yard_mult": 1.06,
			"upkeep_mult": 0.99,
			"summary": "Fleet Power +7% · Transit +3% · Shipyards +6% · Upkeep -1%",
		},
		{
			"id": "fsl_zimmermann",
			"name": "Court-Admiral Otto Zimmermann",
			"trait": "Imperial Palace Favorit",
			"style": "political",
			"power_mult": 0.96,
			"transit_mult": 0.97,
			"yard_mult": 0.95,
			"upkeep_mult": 0.94,
			"summary": "Fleet Power -4% · Transit -3% · Shipyards -5% · Upkeep -6% (Court Appointee)",
		},
	],
	"silesia": [
		{
			"id": "fsl_silesia_1",
			"name": "Fleet Marshal Kazimierz Kowalski",
			"trait": "Confederacy Coordinator",
			"style": "balanced",
			"power_mult": 1.03,
			"transit_mult": 1.03,
			"yard_mult": 1.02,
			"upkeep_mult": 0.96,
			"summary": "Fleet Power +3% · Transit +3% · Shipyards +2% · Upkeep -4%",
		},
		{
			"id": "fsl_silesia_kowalczyk",
			"name": "Fleet Marshal Agnieszka Kowalczyk",
			"trait": "Anti-Corsair Pacifier",
			"style": "warfighter",
			"power_mult": 1.07,
			"transit_mult": 1.05,
			"yard_mult": 1.03,
			"upkeep_mult": 0.97,
			"summary": "Fleet Power +7% · Transit +5% · Shipyards +3% · Upkeep -3%",
		},
		{
			"id": "fsl_silesia_zielinski",
			"name": "Admiral Tomasz Zielinski",
			"trait": "Silesian Frontier Warden",
			"style": "warfighter",
			"power_mult": 1.06,
			"transit_mult": 1.06,
			"yard_mult": 1.04,
			"upkeep_mult": 0.98,
			"summary": "Fleet Power +6% · Transit +6% · Shipyards +4% · Upkeep -2%",
		},
		{
			"id": "fsl_silesia_dvorak",
			"name": "Admiral Katarzyna Dvorak",
			"trait": "Privateer Fleet Wrangler",
			"style": "balanced",
			"power_mult": 1.04,
			"transit_mult": 1.08,
			"yard_mult": 1.03,
			"upkeep_mult": 0.93,
			"summary": "Fleet Power +4% · Transit +8% · Shipyards +3% · Upkeep -7%",
		},
		{
			"id": "fsl_silesia_lewandowski",
			"name": "Admiral Janusz Lewandowski",
			"trait": "Sector Defense Architect",
			"style": "balanced",
			"power_mult": 1.05,
			"transit_mult": 1.04,
			"yard_mult": 1.06,
			"upkeep_mult": 0.95,
			"summary": "Fleet Power +5% · Transit +4% · Shipyards +6% · Upkeep -5%",
		},
		{
			"id": "fsl_silesia_varga",
			"name": "Marshal Miklos Varga",
			"trait": "Factional Baronet",
			"style": "political",
			"power_mult": 0.95,
			"transit_mult": 0.96,
			"yard_mult": 0.95,
			"upkeep_mult": 1.02,
			"summary": "Fleet Power -5% · Transit -4% · Shipyards -5% · Upkeep +2% (Factional Appointee)",
		},
	],
}


static func title_for_faction(faction_id: String) -> String:
	return str(TITLE_BY_FACTION.get(faction_id, "First Space Lord"))


static func appointing_body(faction_id: String) -> String:
	return str(APPOINTING_BODY.get(faction_id, "Government"))


static func _default_fsl_for(faction_id: String, rng: RandomNumberGenerator, favor_political: bool = false, exclude_id: String = "") -> Dictionary:
	var roster: Array = FSL_ROSTERS.get(faction_id, FSL_ROSTERS["manticore"]) as Array
	var pool: Array = []
	for item in roster:
		var d: Dictionary = item
		if exclude_id != "" and str(d.get("id", "")) == exclude_id:
			continue
		if favor_political and str(d.get("style", "")) == "political":
			pool.append(d)
			pool.append(d)
		elif not favor_political and str(d.get("style", "")) != "political":
			pool.append(d)
	if pool.is_empty():
		pool = roster.duplicate()
	var pick: Dictionary = (pool[int(rng.randi_range(0, pool.size() - 1))] as Dictionary).duplicate(true)
	pick["tenure_months"] = 0
	pick["term_limit_months"] = int(rng.randi_range(36, 48))
	if str(pick.get("portrait_id", "")) == "":
		pick["portrait_id"] = "%s/flag_01" % faction_id
	return pick


static func init_high_command(state) -> void:
	if state == null:
		return
	if typeof(state.high_command) != TYPE_DICTIONARY:
		state.high_command = {}
	for fid in state.PLAYABLE_FACTIONS:
		var f_s: String = str(fid)
		if not state.high_command.has(f_s) or typeof(state.high_command[f_s]) != TYPE_DICTIONARY or (state.high_command[f_s] as Dictionary).is_empty():
			# Campaign starts with a competent initial appointment (non-political)
			state.high_command[f_s] = _default_fsl_for(f_s, state.rng, false, "")


static func get_fsl(state, faction_id: String) -> Dictionary:
	if state == null or typeof(state.high_command) != TYPE_DICTIONARY:
		return {}
	if not state.high_command.has(faction_id):
		return {}
	var fsl: Dictionary = state.high_command[faction_id] as Dictionary
	if not fsl.is_empty() and str(fsl.get("portrait_id", "")) == "":
		fsl["portrait_id"] = "%s/flag_01" % faction_id
	return fsl


static func fsl_bonuses(state, faction_id: String) -> Dictionary:
	var fsl: Dictionary = get_fsl(state, faction_id)
	if fsl.is_empty():
		return {"power_mult": 1.0, "transit_mult": 1.0, "yard_mult": 1.0, "upkeep_mult": 1.0}
	return {
		"power_mult": float(fsl.get("power_mult", 1.0)),
		"transit_mult": float(fsl.get("transit_mult", 1.0)),
		"yard_mult": float(fsl.get("yard_mult", 1.0)),
		"upkeep_mult": float(fsl.get("upkeep_mult", 1.0)),
	}


static func monthly_tick(state) -> void:
	if state == null or typeof(state.high_command) != TYPE_DICTIONARY:
		return
	for fid in state.PLAYABLE_FACTIONS:
		var f_s: String = str(fid)
		if not state.empires.has(f_s):
			continue
		var emp: Dictionary = state.empires[f_s]
		var fsl: Dictionary = get_fsl(state, f_s)
		if fsl.is_empty():
			state.high_command[f_s] = _default_fsl_for(f_s, state.rng, false, "")
			continue
		var tenure: int = int(fsl.get("tenure_months", 0)) + 1
		fsl["tenure_months"] = tenure
		var limit_m: int = int(fsl.get("term_limit_months", 42))
		var appr: float = float(emp.get("approval", 60.0))
		var reshuffle: bool = false
		var reason: String = ""
		if tenure >= limit_m:
			reshuffle = true
			reason = "scheduled leadership rotation"
		elif tenure >= 12 and appr < 36.0 and float(state.rng.randf()) < 0.28:
			reshuffle = true
			reason = "parliamentary no-confidence reshuffle"
		if reshuffle:
			var old_id: String = str(fsl.get("id", ""))
			var favor_pol: bool = (appr < 44.0)
			var next_fsl: Dictionary = _default_fsl_for(f_s, state.rng, favor_pol, old_id)
			state.high_command[f_s] = next_fsl
			if f_s == str(state.player_faction):
				state.add_log("HIGH COMMAND (%s): %s appointed %s as %s (%s) — %s." % [
					reason.capitalize(), appointing_body(f_s), str(next_fsl["name"]),
					title_for_faction(f_s), str(next_fsl["trait"]), str(next_fsl["summary"])], "intel")


# --- PHYSICAL ADMIRAL FLAGSHIP EMBARKATION ---
static func ensure_fleet_flagship(state, flt: Dictionary) -> String:
	if flt.is_empty():
		return ""
	var adm: Dictionary = flt.get("admiral", {}) as Dictionary
	if adm.is_empty() or str(adm.get("casualty", "")) == "kia":
		flt["flagship_uid"] = ""
		return ""
	var ships_arr: Array = flt.get("ships", []) as Array
	var cur_uid: String = str(flt.get("flagship_uid", ""))
	if cur_uid != "":
		for sh_i in ships_arr:
			var sh: Dictionary = sh_i
			if str(sh.get("uid", "")) == cur_uid and not bool(sh.get("mothballed", false)):
				return cur_uid
	# Auto-embark aboard the heaviest / highest-power active ship in the fleet
	var best_uid: String = ""
	var best_pwr: float = -1.0
	for sh_i in ships_arr:
		var sh: Dictionary = sh_i
		if bool(sh.get("mothballed", false)):
			continue
		var cid: String = str(sh.get("class_id", ""))
		var pwr: float = float(state.CLASS_POWER.get(cid, 20.0)) if state != null else 20.0
		if pwr > best_pwr:
			best_pwr = pwr
			best_uid = str(sh.get("uid", ""))
	flt["flagship_uid"] = best_uid
	return best_uid


static func set_fleet_flagship(state, faction_id: String, fleet_id: String, ship_uid: String) -> Dictionary:
	if state == null or not state.fleets.has(fleet_id):
		return {"ok": false, "msg": "Fleet not found."}
	var flt: Dictionary = state.fleets[fleet_id]
	if str(flt.get("faction", "")) != faction_id:
		return {"ok": false, "msg": "Not your fleet."}
	var adm: Dictionary = flt.get("admiral", {}) as Dictionary
	if adm.is_empty():
		return {"ok": false, "msg": "Assign a Flag Officer to this fleet first."}
	var found_name: String = ""
	for sh_i in (flt.get("ships", []) as Array):
		var sh: Dictionary = sh_i
		if str(sh.get("uid", "")) == ship_uid and not bool(sh.get("mothballed", false)):
			found_name = str(sh.get("name", ship_uid))
			break
	if found_name == "":
		return {"ok": false, "msg": "Selected ship is not an active vessel in this fleet."}
	flt["flagship_uid"] = ship_uid
	var msg: String = "Flagship Designated: RADM %s shifted flag aboard %s (%s)." % [
		str(adm.get("name", "Admiral")), found_name, str(flt.get("name", fleet_id))]
	if faction_id == str(state.player_faction):
		state.add_log(msg, "intel")
	return {"ok": true, "msg": msg}


static func handle_flagship_destroyed(state, flt: Dictionary, lost_ship_uid: String, lost_ship_name: String) -> void:
	if state == null or flt.is_empty() or lost_ship_uid == "":
		return
	var adm: Dictionary = flt.get("admiral", {}) as Dictionary
	if adm.is_empty() or str(adm.get("casualty", "")) == "kia":
		return
	var cur_flag_uid: String = str(flt.get("flagship_uid", ""))
	if cur_flag_uid != lost_ship_uid:
		return
	var fid: String = str(flt.get("faction", ""))
	var adm_name: String = str(adm.get("name", "Admiral"))
	var is_rare: bool = str(adm.get("character_id", "")) != ""
	var kia_chance: float = 0.20 if is_rare else 0.45
	var emp: Dictionary = state.empires.get(fid, {})
	flt["admiral"] = {}
	flt["flagship_uid"] = ""
	if float(state.rng.randf()) < kia_chance:
		if not emp.is_empty():
			emp["approval"] = clampf(float(emp.get("approval", 60.0)) - 3.0, 5.0, 100.0)
		if fid == str(state.player_faction):
			state.add_log("FLAGSHIP LOST: %s was destroyed with RADM %s's flag aboard — Admiral KILLED IN ACTION! (-3%% Gov Approval)" % [
				lost_ship_name, adm_name], "alert")
	else:
		var adm_copy: Dictionary = adm.duplicate(true)
		var cap_sys: String = BuPersType.capital_of(state, fid)
		adm_copy["location_sys_id"] = cap_sys
		adm_copy["casualty"] = "wia"
		adm_copy["wia_months"] = 4
		var bp: Dictionary = BuPersType.ensure_empire_bupers(state, fid)
		(bp["officer_pool"] as Array).append(adm_copy)
		if not emp.is_empty():
			emp["approval"] = clampf(float(emp.get("approval", 60.0)) - 1.5, 5.0, 100.0)
		if fid == str(state.player_faction):
			state.add_log("FLAGSHIP LOST: %s destroyed — RADM %s evacuated via pinnace WIA (4 mo recovery at BuPers, -1.5%% Gov Approval)." % [
				lost_ship_name, adm_name], "alert")


static func sanitize_dict(state, raw_dict: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for fid in state.PLAYABLE_FACTIONS:
		var f_s: String = str(fid)
		if raw_dict.has(f_s) and typeof(raw_dict[f_s]) == TYPE_DICTIONARY and not (raw_dict[f_s] as Dictionary).is_empty():
			var d: Dictionary = (raw_dict[f_s] as Dictionary).duplicate(true)
			d["tenure_months"] = maxi(0, int(d.get("tenure_months", 0)))
			d["term_limit_months"] = clampi(int(d.get("term_limit_months", 42)), 24, 60)
			out[f_s] = d
		else:
			out[f_s] = _default_fsl_for(f_s, state.rng, false, "")
	return out
