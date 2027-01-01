# Build 149: The Admiralty Chronicle — Slice B:
# Spotlight Cast (capped 6-10 officers), 2-3 Recurring Enemy/Pirate Nemeses,
# 3 Crisp Relationship Ties (Patronage / Rivalry / Mentor-Nemesis),
# Low-Frequency WAC Political Inquiry Chains, and Per-Officer Service Chronicles.
# Zero new top-level Bureaus: surfaces in BuPers, Ship Dossier, Diplomacy, BRIDGE COMMS & Victory Ledger.
class_name SpotlightChronicle
extends RefCounted

const HighCommandType = preload("res://scripts/strategic/high_command.gd")
const DomesticFactionsType = preload("res://scripts/strategic/domestic_factions.gd")
const DiplomacySystemType = preload("res://scripts/strategic/diplomacy_system.gd")
const OfficerTraitsType = preload("res://scripts/combat/officer_traits.gd")
const OfficerPersonalityType = preload("res://scripts/combat/officer_personality.gd")

const MAX_SPOTLIGHT_CAST := 8
const MAX_NEMESES := 3
const MAX_TIMELINE_ENTRIES := 12
const MAX_ACTIVE_INQUIRIES := 1
const INQUIRY_COOLDOWN_DAYS := 95.0
const INQUIRY_WINDOW_DAYS := 90.0

const TIE_LABELS := {
	"patronage": "Patronage",
	"rivalry": "Rivalry",
	"mentor_nemesis": "Nemesis / Mentor",
}

const NEMESIS_PRESETS := {
	"pirates": {
		"name": "Commodore Andre Warnecke",
		"title": "Silesian Pirate Commodore",
		"portrait_id": "pirates/andre_warnecke",
		"tagline": "Ruthless Silesian raider who commands disguised commerce raiders against hyper-limit freighters.",
	},
	"haven": {
		"name": "Admiral Lester Tourville",
		"title": "Havenite Task Force Commander",
		"portrait_id": "haven/lester_tourville",
		"tagline": "Cigar-chomping Havenite tactician famous for audacious missile ambushes and unorthodox gambits.",
	},
	"manticore": {
		"name": "Admiral Hamish Alexander",
		"title": "Earl of White Haven",
		"portrait_id": "manticore/white_haven",
		"tagline": "Cool-headed Manticoran strategist who excels at disciplined Wall-of-Battle salvo duels.",
	},
	"andermani": {
		"name": "Grand Duke Chien-lu Anderman",
		"title": "Imperial Cruiser Chief",
		"portrait_id": "andermani/chien_lu_anderman",
		"tagline": "Aristocratic Andermani duelist who punishes overextended frontier patrols.",
	},
	"silesia": {
		"name": "Admiral Marek Kowalski",
		"title": "Confederacy Warlord",
		"portrait_id": "silesia/flag_02",
		"tagline": "Cunning Silesian privateer-admiral who fights on his own terms.",
	},
}

const NEMESIS_POOLS := {
	"pirates": [
		{
			"name": "Commodore Andre Warnecke",
			"title": "Silesian Pirate Commodore",
			"portrait_id": "pirates/andre_warnecke",
			"tagline": "Ruthless Silesian raider who commands disguised commerce raiders against hyper-limit freighters.",
		},
		{
			"name": "Captain Orla 'Ghost' Briggs",
			"title": "Shadow Syndicate Queen",
			"portrait_id": "pirates/nemesis_02",
			"tagline": "Stealth-running commerce raider who vanishes into Silesian belt debris.",
		},
		{
			"name": "Warlord Drago 'Iron' Korr",
			"title": "Cartel Dreadnought Master",
			"portrait_id": "pirates/nemesis_03",
			"tagline": "Former Confederacy officer commanding a ruthless heavy-cruiser pack.",
		},
		{
			"name": "Admiral Maren 'Viper' Locke",
			"title": "Freebooter Commodore",
			"portrait_id": "pirates/nemesis_04",
			"tagline": "Cold-blooded mercenary known for ECM ambushes along frontier trade lanes.",
		},
	],
	"haven": [
		{
			"name": "Citizen-Admiral Henri Moreau",
			"title": "Task Force Commander",
			"portrait_id": "haven/flag_02",
			"tagline": "Relentless Havenite wolfpack tactician known for bold missile ambushes.",
		},
		{
			"name": "Admiral Claire Vasseur",
			"title": "Battlecruiser Squadron Chief",
			"portrait_id": "haven/flag_03",
			"tagline": "Aggressive Republican fast-raider specialist who hunts outlying pickets.",
		},
		{
			"name": "Citizen-Admiral Marcel Beaumont",
			"title": "Wall of Battle Strategist",
			"portrait_id": "haven/flag_04",
			"tagline": "Hard-driving artillery officer who favors crushing long-range salvo duels.",
		},
		{
			"name": "Admiral Sabine Deschamps",
			"title": "Frontier Assault Commander",
			"portrait_id": "haven/flag_05",
			"tagline": "Calculating Havenite tactician adept at EW saturation and flank sweeps.",
		},
	],
	"manticore": [
		{
			"name": "Vice Admiral Alistair Vance",
			"title": "Home Fleet Strategist",
			"portrait_id": "manticore/flag_02",
			"tagline": "Cool-headed Manticoran tactician who excels at long-range salvo duels.",
		},
		{
			"name": "Rear Admiral Fiona MacAllister",
			"title": "Royal Cruiser Force Commander",
			"portrait_id": "manticore/flag_01",
			"tagline": "Audacious Manticoran scout admiral famous for precision off-axis approaches.",
		},
		{
			"name": "Vice Admiral Lord Duncan Ashworth",
			"title": "Junction Defense Commander",
			"portrait_id": "manticore/flag_03",
			"tagline": "Aristocratic RMN perfectionist whose ships drill relentless point defense.",
		},
		{
			"name": "Admiral Lady Catriona Sinclair",
			"title": "Strike Squadron Leader",
			"portrait_id": "manticore/flag_04",
			"tagline": "Disciplined Royal Navy veteran who turns defensive ambushes into routs.",
		},
	],
	"andermani": [
		{
			"name": "Konteradmiral Katrin von Falken",
			"title": "Imperial Cruiser Chief",
			"portrait_id": "andermani/flag_02",
			"tagline": "Aristocratic Andermani duelist who punishes overextended frontier patrols.",
		},
		{
			"name": "Vizeadmiral Wei-Ming Huang",
			"title": "Imperial Battle Squadron",
			"portrait_id": "andermani/flag_01",
			"tagline": "Methodical Imperial strategist who breaks lines with synchronized missile waves.",
		},
		{
			"name": "Konteradmiral Lukas von Kreutz",
			"title": "Prussian-School Tactician",
			"portrait_id": "andermani/flag_03",
			"tagline": "Unflinching close-action officer who closes rapidly to energy broadside range.",
		},
		{
			"name": "Admiral Xiao-Lan Zhang",
			"title": "Border March Commander",
			"portrait_id": "andermani/flag_04",
			"tagline": "Resourceful Imperial fleet commander who defends marchworlds with iron resolve.",
		},
	],
	"silesia": [
		{
			"name": "Admiral Marek Kowalski",
			"title": "Confederacy Warlord",
			"portrait_id": "silesia/flag_02",
			"tagline": "Cunning Silesian privateer-admiral who fights on his own terms.",
		},
		{
			"name": "Marshal Zofia Zielinska",
			"title": "Independent League Commander",
			"portrait_id": "silesia/flag_01",
			"tagline": "Fierce Silesian coalition commander guarding frontier trade corridors.",
		},
		{
			"name": "Admiral Vaclav Dvorak",
			"title": "Sector Escort Admiral",
			"portrait_id": "silesia/flag_03",
			"tagline": "Hardened anti-pirate veteran turned defiant Confederacy line commander.",
		},
		{
			"name": "Commodore Ewa Kaminska",
			"title": "Frontier Raider Chief",
			"portrait_id": "silesia/flag_04",
			"tagline": "Elusive Silesian tactician specializing in feints and ambush trajectories.",
		},
	],
}


static func _pick_nemesis_def(faction_id: String, rng: RandomNumberGenerator) -> Dictionary:
	var pool: Array = NEMESIS_POOLS.get(faction_id, []) as Array
	if not pool.is_empty():
		var idx: int = rng.randi_range(0, pool.size() - 1) if rng != null else (randi() % pool.size())
		return pool[idx] as Dictionary
	return NEMESIS_PRESETS.get(faction_id, NEMESIS_PRESETS["pirates"]) as Dictionary


static func _date_str(state) -> String:
	if state != null and state.has_method("date_string"):
		return str(state.date_string())
	return "1905.01.01"


static func ensure_chronicle(state) -> Dictionary:
	if state == null:
		return {}
	if not (state.chronicle is Dictionary):
		state.chronicle = {}
	var ch: Dictionary = state.chronicle
	if not ch.has("cast") or typeof(ch["cast"]) != TYPE_DICTIONARY:
		ch["cast"] = {}
	if not ch.has("nemeses") or typeof(ch["nemeses"]) != TYPE_ARRAY:
		ch["nemeses"] = []
	if not ch.has("inquiries") or typeof(ch["inquiries"]) != TYPE_ARRAY:
		ch["inquiries"] = []
	ch["next_inquiry_day"] = float(ch.get("next_inquiry_day", 65.0))
	ch["next_inquiry_id"] = maxi(1, int(ch.get("next_inquiry_id", 1)))
	ch["resolved_inquiries"] = maxi(0, int(ch.get("resolved_inquiries", 0)))
	if typeof(ch.get("flashpoint", null)) != TYPE_DICTIONARY:
		ch["flashpoint"] = {}
	ch["next_flashpoint_day"] = float(ch.get("next_flashpoint_day", 55.0))
	ch["next_flashpoint_id"] = maxi(1, int(ch.get("next_flashpoint_id", 1)))
	ch["completed_flashpoints"] = maxi(0, int(ch.get("completed_flashpoints", 0)))
	if typeof(ch.get("galactic_event", null)) != TYPE_DICTIONARY:
		ch["galactic_event"] = {}
	if typeof(ch.get("side_event", null)) != TYPE_DICTIONARY:
		ch["side_event"] = {}
	if typeof(ch.get("memorial_cast", null)) != TYPE_ARRAY:
		ch["memorial_cast"] = []
	ch["next_galactic_event_day"] = float(ch.get("next_galactic_event_day", 120.0))
	ch["next_galactic_event_id"] = maxi(1, int(ch.get("next_galactic_event_id", 1)))
	if typeof(ch.get("galactic_history", null)) != TYPE_ARRAY:
		ch["galactic_history"] = []
	if typeof(ch.get("empire_relics", null)) != TYPE_ARRAY:
		ch["empire_relics"] = []
	if typeof(ch.get("surveyed_anomaly_systems", null)) != TYPE_DICTIONARY:
		ch["surveyed_anomaly_systems"] = {}
	if typeof(ch.get("triggered_event_arcs", null)) != TYPE_ARRAY:
		ch["triggered_event_arcs"] = []
	if typeof(ch.get("event_cooldowns", null)) != TYPE_DICTIONARY:
		ch["event_cooldowns"] = {}
	if typeof(ch.get("war_ledger", null)) != TYPE_DICTIONARY:
		ch["war_ledger"] = {}
	var wl: Dictionary = ch["war_ledger"]
	wl["battles_fought"] = maxi(0, int(wl.get("battles_fought", 0)))
	wl["victories"] = maxi(0, int(wl.get("victories", 0)))
	wl["defeats"] = maxi(0, int(wl.get("defeats", 0)))
	wl["friendly_ships_lost"] = maxi(0, int(wl.get("friendly_ships_lost", 0)))
	wl["hostile_ships_destroyed"] = maxi(0, int(wl.get("hostile_ships_destroyed", 0)))
	wl["prizes_captured"] = maxi(0, int(wl.get("prizes_captured", 0)))
	if typeof(wl.get("by_faction", null)) != TYPE_DICTIONARY:
		wl["by_faction"] = {}
	if typeof(wl.get("battles", null)) != TYPE_ARRAY:
		wl["battles"] = []
	if (ch["nemeses"] as Array).is_empty():
		_seed_nemeses(state, ch)
	return ch


static func init_chronicle(state) -> void:
	if state == null:
		return
	ensure_chronicle(state)
	sync_cast_from_state(state)


static func _seed_nemeses(state, ch: Dictionary) -> void:
	var nems: Array = []
	var pf := str(state.player_faction)
	# Always seed 1 Pirate Corsair Nemesis
	var pdef: Dictionary = _pick_nemesis_def("pirates", state.rng)
	nems.append({
		"id": "nem_pirates",
		"name": str(pdef["name"]),
		"title": str(pdef["title"]),
		"faction": "pirates",
		"portrait_id": str(pdef["portrait_id"]),
		"status": "active",
		"encounters": 0,
		"wins_against_player": 0,
		"losses_to_player": 0,
		"last_seen_sys": "Silesian Frontier",
		"last_seen_date": "",
		"rivalry_officer_id": "",
		"notoriety": 1,
		"tagline": str(pdef["tagline"]),
	})
	# Seed up to 2 Rival Navy Flag Nemeses (excluding player faction)
	var rival_order: Array = ["haven", "andermani", "manticore", "silesia"]
	var added_rivals := 0
	for rf_raw in rival_order:
		var rf := str(rf_raw)
		if rf == pf or not NEMESIS_PRESETS.has(rf):
			continue
		var rdef: Dictionary = _pick_nemesis_def(rf, state.rng)
		nems.append({
			"id": "nem_%s" % rf,
			"name": str(rdef["name"]),
			"title": str(rdef["title"]),
			"faction": rf,
			"portrait_id": str(rdef["portrait_id"]),
			"status": "active",
			"encounters": 0,
			"wins_against_player": 0,
			"losses_to_player": 0,
			"last_seen_sys": "",
			"last_seen_date": "",
			"rivalry_officer_id": "",
			"notoriety": 1,
			"tagline": str(rdef["tagline"]),
		})
		added_rivals += 1
		if added_rivals >= 2 or nems.size() >= MAX_NEMESES:
			break
	ch["nemeses"] = nems


static func sync_cast_from_state(state) -> void:
	if state == null or not state.empires.has(state.player_faction):
		return
	var pf := str(state.player_faction)
	var ch: Dictionary = ensure_chronicle(state)
	var cast: Dictionary = ch["cast"]
	var emp: Dictionary = state.empires[pf]

	# 1. Seed / sync First Space Lord from HighCommand
	var fsl: Dictionary = HighCommandType.get_fsl(state, pf)
	if not fsl.is_empty():
		var fsl_id := "fsl_%s" % pf
		var fsl_name := str(fsl.get("name", "First Space Lord"))
		var fsl_title := HighCommandType.title_for_faction(pf)
		if not cast.has(fsl_id):
			var ties: Array = [
				{"kind": "patronage", "target_id": "admiralty", "label": "Patron: Admiralty Board"},
			]
			var nems: Array = ch.get("nemeses", [])
			if nems.size() >= 2:
				var rn: Dictionary = nems[1]
				ties.append({"kind": "mentor_nemesis", "target_id": str(rn["id"]), "label": "Strategic Foil: %s" % str(rn["name"])})
			cast[fsl_id] = {
				"id": fsl_id,
				"name": fsl_name,
				"role": "FSL",
				"rank_title": fsl_title,
				"ship_name": "Admiralty House",
				"faction": pf,
				"portrait_id": str(fsl.get("portrait_id", "%s/flag_01" % pf)),
				"scarred": false,
				"promoted_reason": "Appointed %s" % fsl_title,
				"promoted_date": _date_str(state),
				"ties": ties,
				"timeline": [
					{"date": _date_str(state), "text": "Assumed command as %s." % fsl_title},
				],
			}
		else:
			var rec: Dictionary = cast[fsl_id]
			rec["name"] = fsl_name
			rec["rank_title"] = fsl_title
			rec["portrait_id"] = str(fsl.get("portrait_id", "%s/flag_01" % pf))

	# 2. Sync Fleet Admirals & Rare COs aboard player fleets (Build 416: track living IDs for memorial retirement)
	var living_ids: Dictionary = {}
	var kia_ids: Dictionary = {}
	for fid in state.fleets.keys():
		var flt: Dictionary = state.fleets[fid]
		if str(flt.get("faction", "")) != pf:
			continue
		var fl_adm: Dictionary = flt.get("admiral", {})
		if not fl_adm.is_empty() and str(fl_adm.get("id", "")) != "":
			var aid := str(fl_adm["id"])
			if str(fl_adm.get("casualty", "")) == "kia":
				kia_ids[aid] = true
			else:
				living_ids[aid] = true
				var fl_lbl := str(flt.get("name", "Task Force"))
				var f_uid := HighCommandType.ensure_fleet_flagship(state, flt)
				for f_sh in (flt.get("ships", []) as Array):
					if str((f_sh as Dictionary).get("uid", "")) == f_uid:
						fl_lbl = "%s · %s" % [str((f_sh as Dictionary).get("name", "Flagship")), fl_lbl]
						break
				if cast.has(aid):
					(cast[aid] as Dictionary)["ship_name"] = fl_lbl
					(cast[aid] as Dictionary)["role"] = "ADMIRAL"
					(cast[aid] as Dictionary)["rank_title"] = "Rear Admiral"
				elif cast.size() < MAX_SPOTLIGHT_CAST:
					promote_to_spotlight(state, fl_adm, "ADMIRAL", "Flag Officer Command", fl_lbl, "", true)
		var ships: Array = flt.get("ships", [])
		for s_item in ships:
			var ship: Dictionary = s_item
			var sh_offs = ship.get("officers", {})
			if typeof(sh_offs) == TYPE_DICTIONARY:
				for ok in (sh_offs as Dictionary).keys():
					var od = (sh_offs as Dictionary)[ok]
					if typeof(od) == TYPE_DICTIONARY:
						var o_id := str((od as Dictionary).get("id", ""))
						if o_id != "":
							if str((od as Dictionary).get("casualty", "")) == "kia":
								kia_ids[o_id] = true
							else:
								living_ids[o_id] = true
			var cap: Dictionary = ship.get("captain", {})
			if cap.is_empty() or str(cap.get("id", "")) == "":
				continue
			var cid := str(cap["id"])
			if str(cap.get("casualty", "")) == "kia":
				kia_ids[cid] = true
				continue
			living_ids[cid] = true
			if cast.has(cid):
				(cast[cid] as Dictionary)["ship_name"] = str(ship.get("name", "Warship"))
			elif str(cap.get("character_id", "")) != "" and cast.size() < MAX_SPOTLIGHT_CAST:
				promote_to_spotlight(state, cap, "CO", "Notable Commission (%s)" % str(cap.get("rarity", "Rare")), str(ship.get("name", "Warship")), "", true)

	# 3. Sync Spotlight officers currently in BuPers Officer Reserve so location never shows stale ships
	var bp_raw = emp.get("bupers", {})
	if typeof(bp_raw) == TYPE_DICTIONARY:
		var pool_arr: Array = (bp_raw as Dictionary).get("officer_pool", [])
		for p_item in pool_arr:
			if typeof(p_item) != TYPE_DICTIONARY:
				continue
			var po: Dictionary = p_item
			var pid := str(po.get("id", ""))
			if pid != "":
				if str(po.get("casualty", "")) == "kia":
					kia_ids[pid] = true
				else:
					living_ids[pid] = true
				if cast.has(pid):
					var loc_sid := str(po.get("location_sys_id", ""))
					var loc_name := str((state.systems.get(loc_sid, {}) as Dictionary).get("name", ""))
					(cast[pid] as Dictionary)["ship_name"] = "BuPers Reserve @ %s" % loc_name if loc_name != "" else "BuPers Reserve"

	# 4. Build 416: Retire fallen / missing non-FSL Spotlight officers into memorial_cast to free active slots
	var memorial: Array = ch["memorial_cast"]
	var to_retire: Array = []
	for oid_k in cast.keys():
		var rec_k: Dictionary = cast[oid_k]
		if str(rec_k.get("role", "")) == "FSL":
			continue
		var oid_s := str(oid_k)
		if kia_ids.has(oid_s) or not living_ids.has(oid_s):
			to_retire.append(oid_s)
	for r_oid in to_retire:
		var r_rec: Dictionary = (cast[r_oid] as Dictionary).duplicate(true)
		r_rec["status"] = "kia" if kia_ids.has(r_oid) else "retired"
		r_rec["ended_date"] = _date_str(state)
		memorial.append(r_rec)
		cast.erase(r_oid)
	sync_nemesis_embarkations(state)


static func sync_nemesis_embarkations(state) -> void:
	# Build 416 (Packet 17): Physically embark active Nemeses onto their faction's strongest living fleet.
	if state == null:
		return
	var ch := ensure_chronicle(state)
	var nems: Array = ch["nemeses"]
	for n_item in nems:
		if typeof(n_item) != TYPE_DICTIONARY:
			continue
		var nem: Dictionary = n_item
		if str(nem.get("status", "active")) != "active":
			continue
		var nid := str(nem.get("id", ""))
		var nfac := str(nem.get("faction", ""))
		if nid == "" or nfac == "" or nfac == str(state.player_faction):
			continue
		var already_embarked := false
		var best_fid := ""
		var best_ships := -1
		for fid in state.fleets.keys():
			var flt: Dictionary = state.fleets[fid]
			if str(flt.get("faction", "")) != nfac:
				continue
			var sh_cnt: int = (flt.get("ships", []) as Array).size()
			if sh_cnt <= 0:
				continue
			var adm_raw = flt.get("admiral", {})
			var adm: Dictionary = adm_raw as Dictionary if typeof(adm_raw) == TYPE_DICTIONARY else {}
			if str(adm.get("nemesis_id", "")) == nid:
				already_embarked = true
				break
			if bool(adm.get("is_nemesis", false)):
				continue
			if sh_cnt > best_ships:
				best_ships = sh_cnt
				best_fid = str(fid)
		if not already_embarked and best_fid != "" and state.fleets.has(best_fid):
			var target_flt: Dictionary = state.fleets[best_fid]
			target_flt["admiral"] = {
				"id": nid,
				"nemesis_id": nid,
				"is_nemesis": true,
				"name": str(nem.get("name", "Nemesis")),
				"title": str(nem.get("title", "Admiral")),
				"rank": str(nem.get("title", "Admiral")),
				"portrait_id": str(nem.get("portrait_id", "")),
				"faction": nfac,
				"doctrine_label": "Nemesis Commander",
				"grade": "ELITE",
			}


static func is_spotlight(state, officer_id: String) -> bool:
	if state == null or officer_id == "":
		return false
	var ch := ensure_chronicle(state)
	var cast: Dictionary = ch.get("cast", {})
	return cast.has(officer_id)


static func get_spotlight_officer(state, officer_id: String) -> Dictionary:
	if state == null or officer_id == "":
		return {}
	var ch := ensure_chronicle(state)
	var cast: Dictionary = ch.get("cast", {})
	if cast.has(officer_id):
		return cast[officer_id] as Dictionary
	return {}


static func resolve_officer_dossier(state, officer_id: String) -> Dictionary:
	if state == null or officer_id == "":
		return {}
	var pf: String = str(state.player_faction)
	var spot: Dictionary = get_spotlight_officer(state, officer_id)
	var live_off: Dictionary = {}
	var assignment: String = str(spot.get("ship_name", ""))
	var is_fsl: bool = false
	var fsl_d: Dictionary = HighCommandType.get_fsl(state, pf)
	if officer_id == ("fsl_%s" % pf) or (not fsl_d.is_empty() and str(fsl_d.get("id", "")) == officer_id):
		is_fsl = true
		live_off = fsl_d
		assignment = "Admiralty House"
	# Search active player fleets (Admirals, Ship COs, Station Officers)
	if live_off.is_empty():
		for fid in state.fleets.keys():
			var flt: Dictionary = state.fleets[fid]
			if str(flt.get("faction", "")) != pf:
				continue
			var flt_name: String = str(flt.get("name", "Task Force"))
			var sys_id: String = str(flt.get("system_id", ""))
			var sys_name: String = str((state.systems.get(sys_id, {}) as Dictionary).get("name", ""))
			var raw_adm: Variant = flt.get("admiral", {})
			if typeof(raw_adm) == TYPE_DICTIONARY and str((raw_adm as Dictionary).get("id", "")) == officer_id:
				live_off = raw_adm as Dictionary
				var f_uid: String = str(flt.get("flagship_uid", ""))
				var flag_name: String = ""
				for f_sh in (flt.get("ships", []) as Array):
					if str((f_sh as Dictionary).get("uid", "")) == f_uid:
						flag_name = str((f_sh as Dictionary).get("name", ""))
						break
				var loc_suf: String = (" @ %s" % sys_name) if sys_name != "" else ""
				assignment = ("%s · %s%s" % [flag_name, flt_name, loc_suf]) if flag_name != "" else ("%s%s" % [flt_name, loc_suf])
				break
			for sh_raw in (flt.get("ships", []) as Array):
				if typeof(sh_raw) != TYPE_DICTIONARY:
					continue
				var sh: Dictionary = sh_raw
				var sh_name: String = str(sh.get("name", "Warship"))
				var raw_cap: Variant = sh.get("captain", {})
				if typeof(raw_cap) == TYPE_DICTIONARY and str((raw_cap as Dictionary).get("id", "")) == officer_id:
					live_off = raw_cap as Dictionary
					assignment = "%s · %s" % [sh_name, flt_name]
					break
				var raw_offs: Variant = sh.get("officers", {})
				if typeof(raw_offs) == TYPE_DICTIONARY:
					for rk in (raw_offs as Dictionary).keys():
						var ro: Variant = (raw_offs as Dictionary)[rk]
						if typeof(ro) == TYPE_DICTIONARY and str((ro as Dictionary).get("id", "")) == officer_id:
							live_off = ro as Dictionary
							assignment = "%s (%s) · %s" % [sh_name, str(rk), flt_name]
							break
				if not live_off.is_empty():
					break
			if not live_off.is_empty():
				break
	# Search BuPers Reserve
	if live_off.is_empty() and state.empires.has(pf):
		var emp: Dictionary = state.empires[pf]
		var raw_bp: Variant = emp.get("bupers", {})
		if typeof(raw_bp) == TYPE_DICTIONARY:
			for p_item in ((raw_bp as Dictionary).get("officer_pool", []) as Array):
				if typeof(p_item) == TYPE_DICTIONARY and str((p_item as Dictionary).get("id", "")) == officer_id:
					live_off = p_item as Dictionary
					var lsid: String = str(live_off.get("location_sys_id", ""))
					var lname: String = str((state.systems.get(lsid, {}) as Dictionary).get("name", ""))
					assignment = ("BuPers Reserve @ %s" % lname) if lname != "" else "BuPers Reserve"
					break
	if live_off.is_empty() and spot.is_empty():
		return {}
	var role_s: String = "FSL" if is_fsl else str(live_off.get("role", spot.get("role", "CO")))
	var rank_title: String = HighCommandType.title_for_faction(pf) if is_fsl else str(spot.get("rank_title", "Rear Admiral" if role_s == "ADM" else "Captain"))
	var oname: String = str(live_off.get("name", spot.get("name", "Officer")))
	var pid: String = str(live_off.get("portrait_id", spot.get("portrait_id", "")))
	if pid == "":
		pid = "%s/flag_01" % pf if (is_fsl or role_s == "ADM" or role_s == "ADMIRAL") else "%s/co_01" % pf
	var grade_s: String = "HIGH COMMAND" if is_fsl else str(live_off.get("grade", "VETERAN"))
	var pers_id: String = str(live_off.get("personality", ""))
	var pers_lbl: String = OfficerPersonalityType.display_name(pers_id) if pers_id != "" else ""
	var align_s: String = str(live_off.get("alignment", ""))
	var align_lbl: String = "Old Guard" if align_s == "conservative" else ("Modernizer" if align_s == "modernizer" else "Non-Aligned")
	var trait_names: Array = []
	var raw_tr: Variant = live_off.get("traits", [])
	if typeof(raw_tr) == TYPE_ARRAY:
		for tid_raw in (raw_tr as Array):
			var tinfo: Dictionary = OfficerTraitsType.trait_info(str(tid_raw))
			var tname: String = str(tinfo.get("name", str(tid_raw)))
			var teff: String = str(tinfo.get("effect", ""))
			trait_names.append(("%s (%s)" % [tname, teff]) if teff != "" else tname)
	var brec: Array = live_off.get("battle_record", []) as Array if typeof(live_off.get("battle_record", null)) == TYPE_ARRAY else []
	var wins: int = 0
	var losses: int = 0
	for br_v in brec:
		if typeof(br_v) == TYPE_DICTIONARY:
			if str((br_v as Dictionary).get("outcome", "")) == "VICTORY":
				wins += 1
			else:
				losses += 1
	var ties_lbls: Array = []
	for t_raw in (spot.get("ties", []) as Array):
		if typeof(t_raw) == TYPE_DICTIONARY:
			ties_lbls.append(str((t_raw as Dictionary).get("label", "")))
	return {
		"id": officer_id,
		"name": oname,
		"rank_title": rank_title,
		"role": role_s,
		"is_fsl": is_fsl,
		"grade": grade_s,
		"rarity": str(live_off.get("rarity", "Standard")),
		"personality": pers_lbl,
		"alignment": align_lbl,
		"portrait_id": pid,
		"faction": pf,
		"assignment": assignment if assignment != "" else "Active Duty",
		"scarred": bool(spot.get("scarred", false)),
		"casualty": str(live_off.get("casualty", "")),
		"wia_months": int(live_off.get("wia_months", 0)),
		"battles": int(live_off.get("battles", brec.size())),
		"wins": wins,
		"losses": losses,
		"xp": int(live_off.get("xp", 0)),
		"salary": int(live_off.get("salary", 0)),
		"traits": trait_names,
		"perk": str(live_off.get("perk", "")),
		"drawback": str(live_off.get("drawback", "")),
		"doctrine_label": str(live_off.get("doctrine_label", "")),
		"doctrine_summary": str(live_off.get("doctrine_summary", "")),
		"fsl_trait": str(live_off.get("trait", "")),
		"fsl_summary": str(live_off.get("summary", "")),
		"ties": ties_lbls,
		"timeline": spot.get("timeline", []) as Array,
		"battle_record": brec,
		"medals": Array(live_off.get("medals", spot.get("medals", []))).duplicate(true),
	}


static func _pick_patron_bloc(state, officer_id: String) -> String:
	var h := absi(officer_id.hash()) % 4
	var order: Array = DomesticFactionsType.BLOC_ORDER
	if h < order.size():
		return str(order[h])
	return "admiralty"


static func _bloc_display_name(state, bloc_id: String) -> String:
	var df := DomesticFactionsType.ensure_empire_factions(state, str(state.player_faction))
	var blocs: Dictionary = df.get("blocs", {})
	var bd: Dictionary = blocs.get(bloc_id, {})
	return str(bd.get("name", bloc_id.capitalize()))


static func promote_to_spotlight(state, off: Dictionary, role_kind: String, reason: String, ship_name: String = "", sys_name: String = "", silent: bool = false) -> bool:
	if state == null or off.is_empty():
		return false
	var oid := str(off.get("id", ""))
	if oid == "" or bool(off.get("acting", false)):
		return false
	var ch := ensure_chronicle(state)
	var cast: Dictionary = ch["cast"]
	var pf := str(state.player_faction)
	if cast.has(oid):
		var ex: Dictionary = cast[oid]
		if ship_name != "":
			ex["ship_name"] = ship_name
		if role_kind == "ADMIRAL":
			ex["role"] = "ADMIRAL"
			ex["rank_title"] = "Rear Admiral"
		add_timeline_entry(state, oid, "%s%s." % [reason, " at %s" % sys_name if sys_name != "" else ""])
		return true
	if cast.size() >= MAX_SPOTLIGHT_CAST:
		return false
	var oname := str(off.get("name", "Officer"))
	var rtitle := "Rear Admiral" if role_kind == "ADMIRAL" else ("First Space Lord" if role_kind == "FSL" else "Captain")
	var patron_id := _pick_patron_bloc(state, oid)
	var patron_name := _bloc_display_name(state, patron_id)
	var ties: Array = [
		{"kind": "patronage", "target_id": patron_id, "label": "Patron: %s" % patron_name},
	]
	# Add a second tie: either a Rivalry with an existing Spotlight officer or a Mentor/Nemesis tie
	var existing_ids: Array = cast.keys()
	if not existing_ids.is_empty():
		var other_id := str(existing_ids[absi(oid.hash()) % existing_ids.size()])
		var other_rec: Dictionary = cast[other_id]
		var is_rival := (absi((oid + oname).hash()) % 2) == 0
		if is_rival:
			ties.append({"kind": "rivalry", "target_id": other_id, "label": "Rivalry: %s" % str(other_rec.get("name", "Peer"))})
		else:
			ties.append({"kind": "mentor_nemesis", "target_id": other_id, "label": "Protégé of %s" % str(other_rec.get("name", "Senior Officer"))})
	var p_slot := (cast.size() % 4) + 1
	var p_id := str(off.get("portrait_id", ""))
	if p_id == "":
		p_id = "%s/%s_%02d" % [pf, "flag" if role_kind == "ADMIRAL" else "co", p_slot]
	var loc_txt := " at %s" % sys_name if sys_name != "" else ""
	var entry := {
		"id": oid,
		"name": oname,
		"role": role_kind,
		"rank_title": rtitle,
		"ship_name": ship_name if ship_name != "" else "Reserve",
		"faction": pf,
		"portrait_id": p_id,
		"scarred": false,
		"promoted_reason": reason,
		"promoted_date": _date_str(state),
		"ties": ties,
		"timeline": [
			{"date": _date_str(state), "text": "Entered Spotlight Cast: %s%s (%s)." % [reason, loc_txt, ship_name if ship_name != "" else "Admiralty"]},
		],
	}
	cast[oid] = entry
	if not silent:
		state.add_log("Spotlight Cast: %s %s (%s) earned fleet renown — %s!" % [rtitle, oname, ship_name if ship_name != "" else "Flag Staff", reason], "politics")
	return true


static func add_timeline_entry(state, officer_id: String, text: String) -> void:
	if state == null or officer_id == "" or text == "":
		return
	var ch := ensure_chronicle(state)
	var cast: Dictionary = ch["cast"]
	if not cast.has(officer_id):
		return
	var rec: Dictionary = cast[officer_id]
	if not rec.has("timeline") or typeof(rec["timeline"]) != TYPE_ARRAY:
		rec["timeline"] = []
	var tl: Array = rec["timeline"]
	tl.append({"date": _date_str(state), "text": text})
	if tl.size() > MAX_TIMELINE_ENTRIES:
		rec["timeline"] = tl.slice(tl.size() - MAX_TIMELINE_ENTRIES)


static func mark_officer_scarred(state, officer_id: String, reason: String) -> bool:
	if state == null or officer_id.is_empty():
		return false
	var ch := ensure_chronicle(state)
	var cast: Dictionary = ch["cast"]
	if not cast.has(officer_id):
		return false
	var rec: Dictionary = cast[officer_id]
	rec["scarred"] = true
	cast[officer_id] = rec
	add_timeline_entry(state, officer_id, reason)
	return true


static func on_admiral_promoted(state, off: Dictionary, ship_name: String) -> void:
	if state == null or off.is_empty():
		return
	promote_to_spotlight(state, off, "ADMIRAL", "Promoted to Rear Admiral", ship_name, "", false)


static func on_officer_promoted_elite(state, off: Dictionary, ship_name: String) -> void:
	if state == null or off.is_empty():
		return
	if str(off.get("role", "")) != "CO":
		return
	promote_to_spotlight(state, off, "CO", "Promoted to ELITE Command Grade", ship_name, "", false)


static func on_battle_resolved(state, sys_name: String, hostile_faction: String, won: bool, survived_ships: Array, hero_low_hull_ships: Array, battle_meta: Dictionary = {}) -> void:
	if state == null:
		return
	var ch := ensure_chronicle(state)
	var cast: Dictionary = ch["cast"]
	var nems: Array = ch["nemeses"]
	var outcome_lbl := "Victory" if won else "Hard-Fought Action"

	# Build 258: Record engagement in persistent 4X Campaign War Ledger & Battle History.
	var wl: Dictionary = ch["war_ledger"]
	var p_lost_n: int = maxi(0, int(battle_meta.get("p_lost", 0)))
	var h_lost_n: int = maxi(0, int(battle_meta.get("h_lost", 0)))
	var prizes_n: int = maxi(0, int(battle_meta.get("prizes", 0)))
	var mode_s: String = str(battle_meta.get("mode", "Tactical"))
	var flag_s: String = str(battle_meta.get("flagship", ""))
	if flag_s == "" and not survived_ships.is_empty() and typeof(survived_ships[0]) == TYPE_DICTIONARY:
		flag_s = str((survived_ships[0] as Dictionary).get("name", ""))
	wl["battles_fought"] = int(wl.get("battles_fought", 0)) + 1
	if won:
		wl["victories"] = int(wl.get("victories", 0)) + 1
	else:
		wl["defeats"] = int(wl.get("defeats", 0)) + 1
	wl["friendly_ships_lost"] = int(wl.get("friendly_ships_lost", 0)) + p_lost_n
	wl["hostile_ships_destroyed"] = int(wl.get("hostile_ships_destroyed", 0)) + h_lost_n
	wl["prizes_captured"] = int(wl.get("prizes_captured", 0)) + prizes_n
	var hf_key: String = hostile_faction.strip_edges().to_lower()
	if hf_key == "":
		hf_key = "unknown"
	var by_fac: Dictionary = wl["by_faction"]
	var frow: Dictionary = by_fac.get(hf_key, {"wins": 0, "losses": 0, "f_lost": 0, "h_lost": 0, "prizes": 0})
	frow["wins"] = int(frow.get("wins", 0)) + (1 if won else 0)
	frow["losses"] = int(frow.get("losses", 0)) + (0 if won else 1)
	frow["f_lost"] = int(frow.get("f_lost", 0)) + p_lost_n
	frow["h_lost"] = int(frow.get("h_lost", 0)) + h_lost_n
	frow["prizes"] = int(frow.get("prizes", 0)) + prizes_n
	by_fac[hf_key] = frow
	var aar_summary: Dictionary = battle_meta.get("aar_summary", {}) as Dictionary
	var aar_mvp: Dictionary = aar_summary.get("mvp", {}) as Dictionary
	var aar_medals: Array = aar_summary.get("medals", []) as Array
	var b_list: Array = wl["battles"]
	b_list.append({
		"date": _date_str(state),
		"system": sys_name,
		"hostile_faction": hf_key,
		"won": won,
		"mode": mode_s,
		"p_lost": p_lost_n,
		"h_lost": h_lost_n,
		"prizes": prizes_n,
		"flagship": flag_s,
		"mvp": str(aar_mvp.get("ship_name", "")),
		"medals_awarded": aar_medals.size(),
		"f_msl_fired": int(aar_summary.get("f_msl_fired", 0)),
		"f_def_pct": float(aar_summary.get("f_def_pct", 0.0)),
		"f_dmg_dealt": int(aar_summary.get("f_dmg_dealt", 0)),
	})
	if b_list.size() > 40:
		b_list.remove_at(0)
	# Build 260: Tie major-empire battle casualties directly into War Exhaustion.
	var pf_wl: String = str(state.player_faction)
	if (state.PLAYABLE_FACTIONS as Array).has(hf_key) and hf_key != pf_wl:
		var win_fac: String = pf_wl if won else hf_key
		var los_fac: String = hf_key if won else pf_wl
		var win_lost: int = p_lost_n if won else h_lost_n
		var los_lost: int = h_lost_n if won else p_lost_n
		DiplomacySystemType.record_battle_exhaustion(state, win_fac, los_fac, win_lost, los_lost, prizes_n if won else 0, sys_name)

	# 1. Promote <30% hull survivors into Spotlight Cast (within cap)
	for hs_item in hero_low_hull_ships:
		if typeof(hs_item) != TYPE_DICTIONARY:
			continue
		var ship: Dictionary = hs_item
		var cap: Dictionary = ship.get("captain", {})
		if not cap.is_empty() and str(cap.get("casualty", "")) == "":
			promote_to_spotlight(state, cap, "CO", "Heroic Survival (<30%% Hull)", str(ship.get("name", "Warship")), sys_name, false)

	# 2. Log battle milestone for any Spotlight CO participating + Build 416 Ship Battle Honors
	var first_spot_oid := ""
	for s_item in survived_ships:
		if typeof(s_item) != TYPE_DICTIONARY:
			continue
		var ship: Dictionary = s_item
		# Build 416 (Packet 17): Track ship battles_survived & award permanent battle honors
		var b_surv: int = int(ship.get("battles_survived", 0)) + 1
		ship["battles_survived"] = b_surv
		if typeof(ship.get("battle_honors", null)) != TYPE_ARRAY:
			ship["battle_honors"] = []
		var honors: Array = ship["battle_honors"]
		var newly_earned := PackedStringArray()
		if b_surv >= 3 and not honors.has("Blooded"):
			honors.append("Blooded")
			newly_earned.append("Blooded")
		if b_surv >= 5 and not honors.has("Line of Battle Veteran"):
			honors.append("Line of Battle Veteran")
			newly_earned.append("Line of Battle Veteran")
		if b_surv >= 8 and not honors.has("Immortal Warship"):
			honors.append("Immortal Warship")
			newly_earned.append("Immortal Warship")
		if won and h_lost_n >= 3 and not honors.has("Capital Slayer"):
			honors.append("Capital Slayer")
			newly_earned.append("Capital Slayer")
		if won and float(ship.get("hull_pct", 100.0)) < 30.0 and not honors.has("Wallbreaker"):
			honors.append("Wallbreaker")
			newly_earned.append("Wallbreaker")
		if not newly_earned.is_empty():
			state.add_log("BATTLE HONOR: %s earned [%s] at %s (%d battles survived)." % [
				str(ship.get("name", "Warship")), ", ".join(newly_earned), sys_name, b_surv], "battle")
		var cap: Dictionary = ship.get("captain", {})
		var cid := str(cap.get("id", ""))
		if cid != "" and cast.has(cid):
			if first_spot_oid == "":
				first_spot_oid = cid
			var rec: Dictionary = cast[cid]
			rec["ship_name"] = str(ship.get("name", rec.get("ship_name", "Warship")))
			add_timeline_entry(state, cid, "%s at %s aboard %s." % [outcome_lbl, sys_name, str(ship.get("name", "Warship"))])

	# 2b. Build 286: Record AAR Medal & Citation awards into Spotlight Cast & timelines
	if not aar_medals.is_empty():
		var award_date_s: String = _date_str(state)
		for am_item in aar_medals:
			if typeof(am_item) != TYPE_DICTIONARY:
				continue
			var am: Dictionary = am_item
			var am_id: String = str(am.get("id", ""))
			var am_oid: String = str(am.get("officer_id", ""))
			var am_name: String = str(am.get("name", "Citation"))
			var am_short: String = str(am.get("short", "CIT"))
			var am_reason: String = str(am.get("reason", ""))
			var am_uid: String = str(am.get("ship_uid", ""))
			var am_role: String = str(am.get("role", "CO"))
			if (am_oid == "" or not cast.has(am_oid)) and (am_id == "multi_kill" or am_id == "battle_mvp") and am_role == "CO" and cast.size() < MAX_SPOTLIGHT_CAST:
				for s_cand in survived_ships:
					if typeof(s_cand) != TYPE_DICTIONARY:
						continue
					var sc_d: Dictionary = s_cand
					if str(sc_d.get("uid", "")) == am_uid:
						var sc_cap: Dictionary = sc_d.get("captain", {}) as Dictionary
						if not sc_cap.is_empty() and str(sc_cap.get("casualty", "")) == "":
							promote_to_spotlight(state, sc_cap, "CO", "%s (%s)" % [am_name, am_short], str(sc_d.get("name", "Warship")), sys_name, false)
							am_oid = str(sc_cap.get("id", ""))
						break
			if am_oid != "" and cast.has(am_oid):
				var spot_rec: Dictionary = cast[am_oid]
				if not spot_rec.has("medals") or typeof(spot_rec["medals"]) != TYPE_ARRAY:
					spot_rec["medals"] = []
				var sm_arr: Array = spot_rec["medals"]
				sm_arr.append({
					"id": am_id,
					"name": am_name,
					"short": am_short,
					"reason": am_reason,
					"date": award_date_s,
					"system": sys_name,
				})
				add_timeline_entry(state, am_oid, "Awarded %s (%s) at %s: %s." % [am_name, am_short, sys_name, am_reason])

	# 3. Update matching Enemy / Pirate Nemesis dossier (Build 416: physical embarkation match & KIA/POW/WIA fate)
	var target_nem_id: String = str(battle_meta.get("hostile_nemesis_id", ""))
	var nem_wiped: bool = bool(battle_meta.get("nemesis_fleet_wiped", false))
	var nem_captured: bool = bool(battle_meta.get("nemesis_captured", false))
	var matched_nem: Dictionary = {}
	for n_item in nems:
		var nem_c: Dictionary = n_item
		if str(nem_c.get("status", "active")) != "active":
			continue
		if target_nem_id != "" and str(nem_c.get("id", "")) == target_nem_id:
			matched_nem = nem_c
			break
	if matched_nem.is_empty() and target_nem_id == "":
		for n_item in nems:
			var nem_c: Dictionary = n_item
			if str(nem_c.get("status", "active")) == "active" and str(nem_c.get("faction", "")) == hostile_faction:
				matched_nem = nem_c
				break
	if not matched_nem.is_empty():
		var nem: Dictionary = matched_nem
		nem["encounters"] = int(nem.get("encounters", 0)) + 1
		nem["last_seen_sys"] = sys_name
		nem["last_seen_date"] = _date_str(state)
		if won:
			nem["losses_to_player"] = int(nem.get("losses_to_player", 0)) + 1
		else:
			nem["wins_against_player"] = int(nem.get("wins_against_player", 0)) + 1
			nem["notoriety"] = mini(5, int(nem.get("notoriety", 1)) + 1)
		if first_spot_oid != "" and cast.has(first_spot_oid):
			nem["rivalry_officer_id"] = first_spot_oid
			var srec: Dictionary = cast[first_spot_oid]
			var ties: Array = srec.get("ties", [])
			var has_nem_tie := false
			for t_item in ties:
				if str((t_item as Dictionary).get("target_id", "")) == str(nem["id"]):
					has_nem_tie = true
					break
			if not has_nem_tie:
				if ties.size() >= 3:
					ties.pop_back()
				ties.append({"kind": "mentor_nemesis", "target_id": str(nem["id"]), "label": "Nemesis: %s" % str(nem["name"])})
				srec["ties"] = ties
			add_timeline_entry(state, first_spot_oid, "Clashed with %s at %s (%s)." % [str(nem["name"]), sys_name, "Besting them" if won else "Vowing rematch"])
		if won and (nem_wiped or nem_captured):
			var fate_roll: float = state.rng.randf()
			if nem_captured or fate_roll < 0.25:
				nem["status"] = "captured"
				state.add_log("NEMESIS CAPTURED: %s %s was taken prisoner of war after the battle of %s!" % [
					str(nem["title"]), str(nem["name"]), sys_name], "battle")
				state.record_naval_history("chronicle", "Nemesis Captured: %s" % str(nem["name"]),
					"%s %s (%s) was captured as a POW at %s." % [str(nem["title"]), str(nem["name"]), str(nem.get("faction", "")).to_upper(), sys_name],
					{"nemesis_id": str(nem["id"])})
				(ch["memorial_cast"] as Array).append({
					"id": str(nem["id"]), "name": str(nem["name"]), "rank_title": str(nem["title"]),
					"role": "NEMESIS", "faction": str(nem.get("faction", "")), "status": "captured",
					"ended_date": _date_str(state), "ship_name": "POW (%s)" % sys_name,
				})
			elif fate_roll < 0.70:
				nem["status"] = "kia"
				state.add_log("NEMESIS KILLED IN ACTION: %s %s went down with their flagship at %s!" % [
					str(nem["title"]), str(nem["name"]), sys_name], "battle")
				state.record_naval_history("chronicle", "Nemesis Fallen: %s" % str(nem["name"]),
					"%s %s (%s) was killed in action at %s." % [str(nem["title"]), str(nem["name"]), str(nem.get("faction", "")).to_upper(), sys_name],
					{"nemesis_id": str(nem["id"])})
				(ch["memorial_cast"] as Array).append({
					"id": str(nem["id"]), "name": str(nem["name"]), "rank_title": str(nem["title"]),
					"role": "NEMESIS", "faction": str(nem.get("faction", "")), "status": "kia",
					"ended_date": _date_str(state), "ship_name": "KIA (%s)" % sys_name,
				})
			else:
				state.add_log("NEMESIS ESCAPED (WIA): %s %s escaped the destruction of their flagship in an emergency pinnace at %s — vows vengeance!" % [
					str(nem["title"]), str(nem["name"]), sys_name], "intel")
				sync_nemesis_embarkations(state)
		else:
			state.add_log("Nemesis Sighted: %s %s engaged our forces at %s (%s)." % [
				str(nem["title"]), str(nem["name"]), sys_name, "forced to retreat" if won else "claimed tactical victory"], "intel")


static func step_days(state, dt_days: float) -> void:
	if state == null or dt_days <= 0.0:
		return
	var ch := ensure_chronicle(state)
	sync_nemesis_embarkations(state)
	var inqs: Array = ch["inquiries"]
	# Tick active WAC Political Inquiry window
	if not inqs.is_empty():
		var kept: Array = []
		for inq_item in inqs:
			var inq: Dictionary = inq_item
			var left := float(inq.get("days_left", 0.0)) - dt_days
			inq["days_left"] = left
			if left <= 0.0:
				_apply_inquiry_outcome(state, ch, inq, "hearing", true)
			else:
				kept.append(inq)
		ch["inquiries"] = kept
		return
	# Low-frequency (~quarterly) WAC Political Inquiry spawn
	if float(state.day_float) >= float(ch.get("next_inquiry_day", 65.0)):
		_maybe_spawn_inquiry(state, ch)


static func _maybe_spawn_inquiry(state, ch: Dictionary) -> void:
	var inqs: Array = ch["inquiries"]
	if inqs.size() >= MAX_ACTIVE_INQUIRIES:
		return
	sync_cast_from_state(state)
	var cast: Dictionary = ch["cast"]
	if cast.is_empty():
		ch["next_inquiry_day"] = float(state.day_float) + 45.0
		return
	# Prefer a ship CO or Admiral over FSL if available
	var pool_ids: Array = []
	for oid_k in cast.keys():
		var rec: Dictionary = cast[oid_k]
		if str(rec.get("role", "")) != "FSL":
			pool_ids.append(str(oid_k))
	if pool_ids.is_empty():
		pool_ids = cast.keys()
	var pick_idx: int = int(state.rng.randi_range(0, pool_ids.size() - 1))
	var oid := str(pool_ids[pick_idx])
	var rec: Dictionary = cast[oid]
	var oname := "%s %s" % [str(rec.get("rank_title", "Captain")), str(rec.get("name", "Officer"))]
	var patron_bloc := "admiralty"
	for t_item in (rec.get("ties", []) as Array):
		var td: Dictionary = t_item
		if str(td.get("kind", "")) == "patronage":
			patron_bloc = str(td.get("target_id", "admiralty"))
			break
	var rival_candidates: Array = []
	for bk in DomesticFactionsType.BLOC_ORDER:
		if str(bk) != patron_bloc:
			rival_candidates.append(str(bk))
	var rival_bloc := str(rival_candidates[state.rng.randi_range(0, rival_candidates.size() - 1)])
	var p_name := _bloc_display_name(state, patron_bloc)
	var r_name := _bloc_display_name(state, rival_bloc)

	var roll: int = int(state.rng.randi_range(0, 6))
	var title := ""
	var want_txt := ""
	var obs_txt := ""
	if roll == 0:
		title = "Admiralty Inquiry: %s" % str(rec.get("name", "Officer"))
		want_txt = "%s seeks a public commendation and expanded command latitude for %s." % [p_name, oname]
		obs_txt = "%s objects, citing irregular rules of engagement and demanding a formal board review." % r_name
	elif roll == 1:
		title = "Doctrine Dispute: %s" % str(rec.get("name", "Officer"))
		want_txt = "%s is lobbying to adopt %s's unorthodox tactical playbook across the fleet." % [p_name, oname]
		obs_txt = "%s warns the shift undermines established fleet doctrine and budget priorities." % r_name
	elif roll == 2:
		title = "Patronage Petition: %s" % str(rec.get("name", "Officer"))
		want_txt = "%s backs %s for priority refit and station honours following recent operations." % [p_name, oname]
		obs_txt = "%s accuses the Admiralty of political favoritism and threatens a floor inquiry." % r_name
	elif roll == 3:
		title = "Prize Money Audit: %s" % str(rec.get("name", "Officer"))
		want_txt = "%s champions expedited prize-court payouts for %s and their surviving crews." % [p_name, oname]
		obs_txt = "%s demands a treasury audit of salvage valuations and prize-share disbursements." % r_name
	elif roll == 4:
		title = "Press Leak Investigation: %s" % str(rec.get("name", "Officer"))
		want_txt = "%s defends %s's candid briefing to war correspondents as vital for public morale." % [p_name, oname]
		obs_txt = "%s alleges an operational-security breach and calls for immediate censorship hearings." % r_name
	elif roll == 5:
		title = "Logistics Requisition Dispute: %s" % str(rec.get("name", "Officer"))
		want_txt = "%s backs %s's emergency requisition of fleet pod-stock and yard drydock priority." % [p_name, oname]
		obs_txt = "%s protests that bypassing BuShips allocation queues starves other home squadrons." % r_name
	else:
		title = "Hero's Promotion Fast-Track: %s" % str(rec.get("name", "Officer"))
		want_txt = "%s pushes a brevet promotion and senior command posting for %s ahead of the seniority list." % [p_name, oname]
		obs_txt = "%s insists skipping senior officers on the BuPers list will fracture wardroom cohesion." % r_name

	var iid := int(ch.get("next_inquiry_id", 1))
	ch["next_inquiry_id"] = iid + 1
	ch["next_inquiry_day"] = float(state.day_float) + INQUIRY_COOLDOWN_DAYS + float(state.rng.randf_range(0.0, 25.0))
	var inq := {
		"id": "inq_%d" % iid,
		"officer_id": oid,
		"officer_name": oname,
		"title": title,
		"want": want_txt,
		"obstacle": obs_txt,
		"patron_bloc": patron_bloc,
		"rival_bloc": rival_bloc,
		"created_date": _date_str(state),
		"days_left": INQUIRY_WINDOW_DAYS,
		"back_label": "Back Officer",
		"back_desc": "Stand behind %s (+8%% %s, -5%% %s, Reformers +8)" % [str(rec.get("name", "")), p_name, r_name],
		"hearing_label": "Formal Hearing (45 Cr)",
		"hearing_desc": "Convene a bipartisan board (45 Cr -> +3%% %s, +2%% %s)" % [p_name, r_name],
		"yield_label": "Yield to %s" % r_name,
		"yield_desc": "Reprimand privately to appease critics (+7%% %s, -6%% %s, Old Guard +8)" % [r_name, p_name],
	}
	inqs.append(inq)
	state.add_log("Political Inquiry: %s — review in Diplomacy -> Internal Politics (%dd window)." % [title, int(INQUIRY_WINDOW_DAYS)], "politics")


static func resolve_inquiry(state, inq_id: String, choice: String) -> Dictionary:
	if state == null:
		return {"ok": false, "msg": "No active campaign."}
	var ch := ensure_chronicle(state)
	var inqs: Array = ch["inquiries"]
	var found_idx := -1
	for i in range(inqs.size()):
		if str((inqs[i] as Dictionary).get("id", "")) == inq_id:
			found_idx = i
			break
	if found_idx < 0:
		return {"ok": false, "msg": "Inquiry already resolved."}
	var inq: Dictionary = inqs[found_idx]
	var pf := str(state.player_faction)
	var emp: Dictionary = state.empires[pf]
	if choice == "hearing" and float(emp.get("treasury", 0.0)) < 45.0:
		return {"ok": false, "msg": "Need 45 Cr to convene a Formal Bipartisan Hearing."}
	inqs.remove_at(found_idx)
	return _apply_inquiry_outcome(state, ch, inq, choice, false)


static func _apply_inquiry_outcome(state, ch: Dictionary, inq: Dictionary, choice: String, timed_out: bool) -> Dictionary:
	var pf := str(state.player_faction)
	var emp: Dictionary = state.empires[pf]
	var oid := str(inq.get("officer_id", ""))
	var oname := str(inq.get("officer_name", "Officer"))
	var p_bloc := str(inq.get("patron_bloc", "admiralty"))
	var r_bloc := str(inq.get("rival_bloc", "nobility"))
	var p_name := _bloc_display_name(state, p_bloc)
	var r_name := _bloc_display_name(state, r_bloc)
	var msg := ""
	var tl_txt := ""
	if choice == "back":
		DomesticFactionsType.adjust_bloc(state, pf, p_bloc, 8.0)
		DomesticFactionsType.adjust_bloc(state, pf, r_bloc, -5.0)
		DomesticFactionsType.nudge_admiralty_lean(state, pf, 8.0)
		msg = "Backed %s — %s +8%%, %s -5%%." % [oname, p_name, r_name]
		tl_txt = "Vindicated by Admiralty backing in %s." % str(inq.get("title", "Inquiry"))
	elif choice == "yield":
		DomesticFactionsType.adjust_bloc(state, pf, r_bloc, 7.0)
		DomesticFactionsType.adjust_bloc(state, pf, p_bloc, -6.0)
		DomesticFactionsType.nudge_admiralty_lean(state, pf, -8.0)
		msg = "Yielded to %s on %s — %s +7%%, %s -6%%." % [r_name, oname, r_name, p_name]
		tl_txt = "Censured to appease %s during %s." % [r_name, str(inq.get("title", "Inquiry"))]
	else:
		if not timed_out:
			emp["treasury"] = maxf(0.0, float(emp.get("treasury", 0.0)) - 45.0)
		DomesticFactionsType.adjust_bloc(state, pf, p_bloc, 3.0)
		DomesticFactionsType.adjust_bloc(state, pf, r_bloc, 2.0)
		msg = "Formal Hearing closed %s (%s +3%%, %s +2%%)." % [str(inq.get("title", "Inquiry")), p_name, r_name]
		tl_txt = "Cleared by bipartisan Formal Hearing (%s)." % str(inq.get("title", "Inquiry"))
	DomesticFactionsType.sync_empire_approval(state, pf)
	add_timeline_entry(state, oid, tl_txt)
	ch["resolved_inquiries"] = int(ch.get("resolved_inquiries", 0)) + 1
	state.add_log("Inquiry Resolved: %s" % msg, "politics")
	state.record_naval_history("chronicle", str(inq.get("title", "Admiralty Inquiry")), "%s — %s" % [oname, msg], {"officer_id": oid})
	return {"ok": true, "msg": msg}


static func ambient_bridge_comm_line(state, cap_id: String, hostile_faction: String) -> String:
	if state == null:
		return ""
	var ch := ensure_chronicle(state)
	var cast: Dictionary = ch["cast"]
	if cap_id != "" and cast.has(cap_id):
		var rec: Dictionary = cast[cap_id]
		for t_item in (rec.get("ties", []) as Array):
			var td: Dictionary = t_item
			if str(td.get("kind", "")) == "mentor_nemesis" and str(td.get("label", "")).begins_with("Nemesis:"):
				return "%s (%s): \"Confirming hostile IFF — %s is in-system. Steady on the plot, people.\"" % [
					str(rec["name"]), str(rec["ship_name"]), str(td["label"]).replace("Nemesis: ", "")]
	var nems: Array = ch["nemeses"]
	for n_item in nems:
		var nem: Dictionary = n_item
		if str(nem.get("status", "active")) == "active" and str(nem.get("faction", "")) == hostile_faction:
			return "CIC INTEL: \"Signature match on enemy flagship — %s %s is commanding the opposing formation!\"" % [
				str(nem["title"]), str(nem["name"])]
	return ""


static func build_shareable_chronicle_text(state) -> String:
	if state == null:
		return ""
	var ch := ensure_chronicle(state)
	var lines := PackedStringArray()
	lines.append("=== HONOR OF THE FLEET — ADMIRALTY SERVICE CHRONICLE (%s) ===" % _date_str(state))
	var cast: Dictionary = ch["cast"]
	lines.append("\n[SPOTLIGHT CAST (%d / %d)]" % [cast.size(), MAX_SPOTLIGHT_CAST])
	for oid in cast.keys():
		var rec: Dictionary = cast[oid]
		var tie_parts := PackedStringArray()
		for t_item in (rec.get("ties", []) as Array):
			tie_parts.append(str((t_item as Dictionary).get("label", "")))
		var ties_s := " | ".join(tie_parts) if not tie_parts.is_empty() else "Independent"
		var scar_tag := " [SCARRED]" if bool(rec.get("scarred", false)) else ""
		var m_shorts := PackedStringArray()
		for mr in (rec.get("medals", []) as Array):
			if typeof(mr) == TYPE_DICTIONARY:
				m_shorts.append(str((mr as Dictionary).get("short", "CIT")))
		var medal_tag := (" [%s]" % ", ".join(m_shorts)) if not m_shorts.is_empty() else ""
		lines.append("- %s %s%s%s (%s) — %s" % [str(rec.get("rank_title", "CO")), str(rec.get("name", "?")), medal_tag, scar_tag, str(rec.get("ship_name", "?")), ties_s])
		for ev in (rec.get("timeline", []) as Array):
			var ed: Dictionary = ev
			lines.append("    [%s] %s" % [str(ed.get("date", "")), str(ed.get("text", ""))])
	var nems: Array = ch["nemeses"]
	lines.append("\n[RECURRING NEMESES]")
	for n_item in nems:
		var nem: Dictionary = n_item
		lines.append("- %s %s [%s] — Encounters: %d (W:%d / L:%d) · Status: %s" % [
			str(nem.get("title", "")), str(nem.get("name", "?")), str(nem.get("faction", "")).to_upper(),
			int(nem.get("encounters", 0)), int(nem.get("wins_against_player", 0)), int(nem.get("losses_to_player", 0)),
			str(nem.get("status", "active")).to_upper()])
	var relics: Array = ch.get("empire_relics", [])
	if not relics.is_empty():
		lines.append("\n[EMPIRE RELICS & DOCTRINES]")
		for rel_item in relics:
			if typeof(rel_item) != TYPE_DICTIONARY:
				continue
			var rd: Dictionary = rel_item
			lines.append("- [%s] %s — %s" % [str(rd.get("date", "")), str(rd.get("name", "Relic")), str(rd.get("desc", ""))])
	var ghist: Array = ch.get("galactic_history", [])
	if not ghist.is_empty():
		lines.append("\n[GALACTIC CHRONICLE]")
		for gh_item in ghist:
			if typeof(gh_item) != TYPE_DICTIONARY:
				continue
			var gd: Dictionary = gh_item
			lines.append("- [%s] %s (%s) — %s" % [str(gd.get("date", "")), str(gd.get("title", "Event")), str(gd.get("system_name", "Frontier")), str(gd.get("ending", ""))])
	var wl: Dictionary = ch.get("war_ledger", {})
	var fought: int = int(wl.get("battles_fought", 0))
	if fought > 0:
		var w_n: int = int(wl.get("victories", 0))
		var l_n: int = int(wl.get("defeats", 0))
		var wpct: int = roundi(100.0 * float(w_n) / maxf(1.0, float(fought)))
		lines.append("\n[CAMPAIGN WAR LEDGER]")
		lines.append("Record: %dW-%dL (%d%%) | Friendly Lost: %d | Hostiles Destroyed: %d | Prizes Captured: %d" % [
			w_n, l_n, wpct, int(wl.get("friendly_ships_lost", 0)), int(wl.get("hostile_ships_destroyed", 0)), int(wl.get("prizes_captured", 0))])
		var by_fac: Dictionary = wl.get("by_faction", {})
		for fk in by_fac.keys():
			var fr: Dictionary = by_fac[fk]
			lines.append("  vs %s: %dW-%dL (Lost %d / Sunk %d / Prizes %d)" % [
				str(fk).to_upper(), int(fr.get("wins", 0)), int(fr.get("losses", 0)),
				int(fr.get("f_lost", 0)), int(fr.get("h_lost", 0)), int(fr.get("prizes", 0))])
		var b_arr: Array = wl.get("battles", [])
		if not b_arr.is_empty():
			lines.append("\n[BATTLE HISTORY]")
			for bi in range(b_arr.size() - 1, -1, -1):
				var bd: Dictionary = b_arr[bi]
				var res_s: String = "VICTORY" if bool(bd.get("won", false)) else "DEFEAT"
				var pz_s: String = " · %d prize%s" % [int(bd.get("prizes", 0)), "" if int(bd.get("prizes", 0)) == 1 else "s"] if int(bd.get("prizes", 0)) > 0 else ""
				var mvp_s: String = (" · MVP: %s" % str(bd.get("mvp", ""))) if str(bd.get("mvp", "")) != "" else ""
				var med_n: int = int(bd.get("medals_awarded", 0))
				var med_s: String = (" · %d medal%s" % [med_n, "" if med_n == 1 else "s"]) if med_n > 0 else ""
				lines.append("- [%s] %s vs %s (%s) — %s | Lost %d / Sunk %d%s%s%s" % [
					str(bd.get("date", "")), str(bd.get("system", "?")), str(bd.get("hostile_faction", "?")).to_upper(),
					str(bd.get("mode", "Tactical")), res_s, int(bd.get("p_lost", 0)), int(bd.get("h_lost", 0)), pz_s, mvp_s, med_s])
	return "\n".join(lines)


# Build 258: Compact BBCode War Ledger & Recent Battle History for BuPers Chronicle Drawer & Victory Modal.
static func format_war_ledger_bbcode(state, max_battles: int = 8) -> String:
	if state == null:
		return ""
	var ch: Dictionary = ensure_chronicle(state)
	var wl: Dictionary = ch.get("war_ledger", {})
	var fought: int = int(wl.get("battles_fought", 0))
	if fought <= 0:
		return ""
	var w_n: int = int(wl.get("victories", 0))
	var l_n: int = int(wl.get("defeats", 0))
	var wpct: int = roundi(100.0 * float(w_n) / maxf(1.0, float(fought)))
	var lines: PackedStringArray = PackedStringArray()
	lines.append("[color=#7ee0ff][b]CAMPAIGN WAR LEDGER[/b][/color]  [color=#ffe680]%dW-%dL (%d%%)[/color]  ·  Lost [color=#ff8a7a]%d[/color]  ·  Destroyed [color=#7ff2a6]%d[/color]  ·  Prizes [color=#ffd966]%d[/color]" % [
		w_n, l_n, wpct, int(wl.get("friendly_ships_lost", 0)), int(wl.get("hostile_ships_destroyed", 0)), int(wl.get("prizes_captured", 0))])
	var by_fac: Dictionary = wl.get("by_faction", {})
	var fparts: PackedStringArray = PackedStringArray()
	for fk in by_fac.keys():
		var fr: Dictionary = by_fac[fk]
		fparts.append("%s %dW-%dL (Sunk %d / Lost %d)" % [
			str(fk).to_upper(), int(fr.get("wins", 0)), int(fr.get("losses", 0)),
			int(fr.get("h_lost", 0)), int(fr.get("f_lost", 0))])
	if not fparts.is_empty():
		lines.append("[color=#9eb6cc]By Theater: %s[/color]" % "  |  ".join(fparts))
	var b_arr: Array = wl.get("battles", [])
	var shown: int = 0
	for bi in range(b_arr.size() - 1, -1, -1):
		if shown >= max_battles:
			break
		var bd: Dictionary = b_arr[bi]
		var won_b: bool = bool(bd.get("won", false))
		var col_s: String = "#7ff2a6" if won_b else "#ff8a7a"
		var res_s: String = "WIN" if won_b else "LOSS"
		var pz_n: int = int(bd.get("prizes", 0))
		var pz_s: String = " · [color=#ffd966]+%d prize%s[/color]" % [pz_n, "" if pz_n == 1 else "s"] if pz_n > 0 else ""
		var flg_s: String = " · Flag: %s" % str(bd.get("flagship", "")) if str(bd.get("flagship", "")) != "" else ""
		var mvp_s: String = " · [color=#ffd657]★ MVP: %s[/color]" % str(bd.get("mvp", "")) if str(bd.get("mvp", "")) != "" else ""
		var med_n: int = int(bd.get("medals_awarded", 0))
		var med_s: String = " · [color=#ffe082]🏅 %d medal%s[/color]" % [med_n, "" if med_n == 1 else "s"] if med_n > 0 else ""
		lines.append("• [color=%s][b]%s[/b][/color] [color=#84a2bc][%s][/color] %s vs %s (%s) — Sunk %d / Lost %d%s%s%s%s" % [
			col_s, res_s, str(bd.get("date", "")), str(bd.get("system", "?")),
			str(bd.get("hostile_faction", "?")).to_upper(), str(bd.get("mode", "Tactical")),
			int(bd.get("h_lost", 0)), int(bd.get("p_lost", 0)), pz_s, flg_s, mvp_s, med_s])
		shown += 1
	return "\n".join(lines)
