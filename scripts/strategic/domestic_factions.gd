# Build 147 (Admiralty Chronicle — Slice A): Domestic Factions, Market-Driven Admiralty Mandates & AI Empire Cracks.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
class_name DomesticFactions
extends RefCounted

const EmpireIdentityType = preload("res://scripts/strategic/empire_identity.gd")

const BLOC_ORDER := ["merchants", "nobility", "admiralty", "public"]
const BLOC_ALIASES := {
	"navy": "admiralty",
	"merchant": "merchants",
	"crown": "nobility",
	"populist": "public",
	"frontier": "public",
}
const MAX_ACTIVE_MANDATES := 2
const MANDATE_CADENCE_DAYS := 85.0
const CRACK_THRESHOLD := 32.0
const RALLY_CLEAR_THRESHOLD := 36.0
const CRACK_FUSE_DAYS := 75.0
const RALLY_SHIELD_DAYS := 120.0
const LOYALTY_FLOOR := 15.0

const BLOC_LEAN_AXES := {
	"merchants": {
		"left": "Protectionist",
		"right": "Free Trade",
		"left_tag": "Spares/Msl",
		"right_tag": "Trade Cr",
		"desc": "Shifts toward Free Trade with thriving trade corridors and peace; toward Protectionist after pirate raids, wars, or blockades.",
	},
	"nobility": {
		"left": "Conservative",
		"right": "Modernizers",
		"left_tag": "Yards/Cr",
		"right_tag": "BuRes R&D",
		"desc": "Shifts with Mandate compliance vs. improvisation, Admiralty Petitions, and Political Inquiries.",
	},
	"admiralty": {
		"left": "Old Guard",
		"right": "Reformers",
		"left_tag": "Yards/Wear",
		"right_tag": "R&D/Msl",
		"desc": "Shifts toward Reformers with BuRes breakthroughs and Mandate improvisation; toward Old Guard under traditional doctrine.",
	},
	"public": {
		"left": "Doves",
		"right": "Hawks",
		"left_tag": "Econ Cr",
		"right_tag": "Crew/Msl",
		"desc": "Shifts toward Hawks during wars, pirate raids, and fleet victories; drifts toward Doves during long peace or heavy losses.",
	},
}

const BLOC_PORTRAITS := {
	"merchants": "civilians/merchants_01",
	"nobility": "civilians/nobility_01",
	"admiralty": "civilians/admiralty_01",
	"public": "civilians/parliament_01",
}

# Build 283 (Phase C2) / Build 344: Faction-specific canon & expanded Domestic Bloc portraits.
const EMPIRE_BLOC_PORTRAITS := {
	"manticore": {
		"merchants": "civilians/klaus_hauptman",
		"nobility": "civilians/high_ridge",
		"admiralty": "manticore/queen_elizabeth",
		"public": "civilians/parliament_01",
	},
	"haven": {
		"merchants": "civilians/merchants_02",
		"nobility": "haven/oscar_saint_just",
		"admiralty": "haven/thomas_theisman",
		"public": "haven/eloise_pritchart",
	},
	"andermani": {
		"merchants": "civilians/merchants_03",
		"nobility": "civilians/nobility_02",
		"admiralty": "andermani/chien_lu_anderman",
		"public": "civilians/parliament_02",
	},
	"silesia": {
		"merchants": "civilians/merchants_01",
		"nobility": "civilians/nobility_03",
		"admiralty": "civilians/admiralty_02",
		"public": "civilians/parliament_01",
	},
}


static func portrait_for_bloc(faction_id: String, bloc_id: String) -> String:
	var fmap: Dictionary = EMPIRE_BLOC_PORTRAITS.get(faction_id, {}) as Dictionary
	if fmap.has(bloc_id):
		return str(fmap[bloc_id])
	return str(BLOC_PORTRAITS.get(bloc_id, ""))

const EMPIRE_BLOC_META := {
	"manticore": {
		"merchants": {"name": "Merchant Cartels (Klaus Hauptman)", "weight": 0.30},
		"nobility": {"name": "House of Lords (Baron High Ridge)", "weight": 0.25},
		"admiralty": {"name": "Admiralty Board (Crown & RMN)", "weight": 0.20},
		"public": {"name": "Commons & Frontier Worlds", "weight": 0.25},
	},
	"haven": {
		"merchants": {"name": "Commercial Syndicates", "weight": 0.20},
		"nobility": {"name": "Committee of Public Safety (Saint-Just)", "weight": 0.20},
		"admiralty": {"name": "Naval High Command (Theisman)", "weight": 0.30},
		"public": {"name": "Citizens & Frontier (Pritchart)", "weight": 0.30},
	},
	"andermani": {
		"merchants": {"name": "Imperial Trade Guilds", "weight": 0.20},
		"nobility": {"name": "Imperial Aristocracy (Gustav XI)", "weight": 0.30},
		"admiralty": {"name": "Grossadmiralitat", "weight": 0.30},
		"public": {"name": "Imperial Subjects", "weight": 0.20},
	},
	"silesia": {
		"merchants": {"name": "Confederacy Merchant Houses", "weight": 0.35},
		"nobility": {"name": "Sector Magnates", "weight": 0.20},
		"admiralty": {"name": "Confederacy Naval Council", "weight": 0.20},
		"public": {"name": "Frontier Worlds", "weight": 0.25},
	},
}

const CRACK_EFFECT_LABELS := {
	"merchants": "Trade Friction (-15% trade revenue)",
	"nobility": "Parliamentary Obstruction (budget & treaty drag)",
	"admiralty": "High Command Rift (slower yard readiness)",
	"public": "War Weariness (higher peace pressure)",
}


static func _meta_for(faction_id: String, bloc_id: String) -> Dictionary:
	var f_map: Dictionary = EMPIRE_BLOC_META.get(faction_id, EMPIRE_BLOC_META["manticore"])
	return f_map.get(bloc_id, {"name": bloc_id.capitalize(), "weight": 0.25})


static func ensure_empire_factions(state, faction_id: String) -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {}
	if typeof(state.domestic_factions) != TYPE_DICTIONARY:
		state.domestic_factions = {}
	var root: Dictionary = state.domestic_factions
	var emp: Dictionary = state.empires[faction_id]
	var base_appr := clampf(float(emp.get("approval", 60.0)), LOYALTY_FLOOR, 100.0)
	if not root.has(faction_id) or typeof(root[faction_id]) != TYPE_DICTIONARY:
		var blocs_init: Dictionary = {}
		for bk in BLOC_ORDER:
			var bid := str(bk)
			var meta := _meta_for(faction_id, bid)
			var jitter := 0.0
			if bid == "merchants" and faction_id == "manticore":
				jitter = 4.0
			elif bid == "admiralty" and faction_id == "andermani":
				jitter = 4.0
			elif bid == "public" and faction_id == "haven":
				jitter = -4.0
			var init_b_lean := 0.0
			if bid == "merchants":
				init_b_lean = 18.0 if faction_id in ["manticore", "silesia"] else -10.0
			elif bid == "nobility":
				init_b_lean = -20.0 if faction_id in ["manticore", "andermani"] else 5.0
			elif bid == "admiralty":
				init_b_lean = 10.0 if faction_id == "silesia" else -15.0
			elif bid == "public":
				init_b_lean = 12.0 if faction_id == "haven" else -8.0
			blocs_init[bid] = {
				"id": bid,
				"name": str(meta["name"]),
				"loyalty": clampf(base_appr + jitter, LOYALTY_FLOOR, 100.0),
				"weight": float(meta["weight"]),
				"lean_score": init_b_lean,
				"portrait_id": portrait_for_bloc(faction_id, bid),
				"crack_fuse_days": 0.0,
				"crack_active": false,
				"crack_days_left": 0.0,
				"rally_shield_days": 0.0,
			}
		var init_lean := 10.0 if faction_id == "silesia" else -15.0
		root[faction_id] = {
			"blocs": blocs_init,
			"admiralty_lean": "balanced",
			"admiralty_lean_score": init_lean,
			"mandates": [],
			"next_mandate_id": 1,
			"next_mandate_day": 35.0,
			"last_raided_sys_id": "",
			"last_raided_day": -999.0,
		}
	var df: Dictionary = root[faction_id]
	if not df.has("blocs") or typeof(df["blocs"]) != TYPE_DICTIONARY:
		df["blocs"] = {}
	var blocs: Dictionary = df["blocs"]
	for bk2 in BLOC_ORDER:
		var bid2 := str(bk2)
		var meta2 := _meta_for(faction_id, bid2)
		if not blocs.has(bid2) or typeof(blocs[bid2]) != TYPE_DICTIONARY:
			blocs[bid2] = {
				"id": bid2,
				"name": str(meta2["name"]),
				"loyalty": base_appr,
				"weight": float(meta2["weight"]),
				"lean_score": 0.0,
				"portrait_id": portrait_for_bloc(faction_id, bid2),
				"crack_fuse_days": 0.0,
				"crack_active": false,
				"crack_days_left": 0.0,
				"rally_shield_days": 0.0,
			}
		else:
			var bd: Dictionary = blocs[bid2]
			bd["id"] = bid2
			bd["name"] = str(bd.get("name", meta2["name"]))
			bd["loyalty"] = clampf(float(bd.get("loyalty", base_appr)), LOYALTY_FLOOR, 100.0)
			bd["weight"] = clampf(float(bd.get("weight", meta2["weight"])), 0.10, 0.50)
			var def_l := float(df.get("admiralty_lean_score", -15.0)) if bid2 == "admiralty" else 0.0
			bd["lean_score"] = clampf(float(bd.get("lean_score", def_l)), -100.0, 100.0)
			var cur_bpid := str(bd.get("portrait_id", ""))
			if cur_bpid == "" or cur_bpid == str(BLOC_PORTRAITS.get(bid2, "")):
				bd["portrait_id"] = portrait_for_bloc(faction_id, bid2)
			bd["crack_fuse_days"] = clampf(float(bd.get("crack_fuse_days", 0.0)), 0.0, 120.0)
			bd["crack_active"] = bool(bd.get("crack_active", false))
			bd["crack_days_left"] = clampf(float(bd.get("crack_days_left", 0.0)), 0.0, 180.0)
			bd["rally_shield_days"] = clampf(float(bd.get("rally_shield_days", 0.0)), 0.0, 180.0)
	df["admiralty_lean_score"] = clampf(float(df.get("admiralty_lean_score", -15.0)), -100.0, 100.0)
	var lsc := float(df["admiralty_lean_score"])
	df["admiralty_lean"] = "reformers" if lsc >= 20.0 else ("old_guard" if lsc <= -20.0 else "balanced")
	if not df.has("mandates") or typeof(df["mandates"]) != TYPE_ARRAY:
		df["mandates"] = []
	df["next_mandate_id"] = maxi(1, int(df.get("next_mandate_id", 1)))
	df["next_mandate_day"] = maxf(0.0, float(df.get("next_mandate_day", 35.0)))
	df["last_raided_sys_id"] = str(df.get("last_raided_sys_id", ""))
	df["last_raided_day"] = float(df.get("last_raided_day", -999.0))
	return df


static func init_all(state) -> void:
	if state == null:
		return
	for fid in state.PLAYABLE_FACTIONS:
		var f_str := str(fid)
		if state.empires.has(f_str):
			ensure_empire_factions(state, f_str)
			sync_empire_approval(state, f_str)


static func sanitize_state(state, d: Dictionary) -> void:
	var raw = d.get("domestic_factions", {})
	if typeof(raw) == TYPE_DICTIONARY and not (raw as Dictionary).is_empty():
		state.domestic_factions = (raw as Dictionary).duplicate(true)
	else:
		state.domestic_factions = {}
	for fid in state.PLAYABLE_FACTIONS:
		var f_str := str(fid)
		if not state.empires.has(f_str):
			continue
		var df := ensure_empire_factions(state, f_str)
		var clean_m: Array = []
		for item in (df["mandates"] as Array):
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var md: Dictionary = (item as Dictionary).duplicate(true)
			md["progress_days"] = maxf(0.0, float(md.get("progress_days", 0.0)))
			md["need_days"] = maxf(1.0, float(md.get("need_days", 10.0)))
			md["expires_day"] = maxf(0.0, float(md.get("expires_day", float(state.day_float) + 180.0)))
			var tsid := str(md.get("target_sys_id", ""))
			if tsid != "" and not state.systems.has(tsid):
				md["target_sys_id"] = ""
			clean_m.append(md)
		if clean_m.size() > MAX_ACTIVE_MANDATES:
			clean_m = clean_m.slice(0, MAX_ACTIVE_MANDATES)
		df["mandates"] = clean_m
		sync_empire_approval(state, f_str)


static func weighted_approval(state, faction_id: String) -> float:
	var df := ensure_empire_factions(state, faction_id)
	if df.is_empty():
		return 60.0
	var blocs: Dictionary = df["blocs"]
	var total := 0.0
	var w_sum := 0.0
	for bk in BLOC_ORDER:
		var bd: Dictionary = blocs[str(bk)]
		var w := float(bd.get("weight", 0.25))
		total += float(bd.get("loyalty", 60.0)) * w
		w_sum += w
	if w_sum <= 0.001:
		return 60.0
	return clampf(total / w_sum, 5.0, 100.0)


static func sync_empire_approval(state, faction_id: String) -> float:
	if state == null or not state.empires.has(faction_id):
		return 60.0
	var appr := weighted_approval(state, faction_id)
	var emp: Dictionary = state.empires[faction_id]
	emp["approval"] = appr
	return appr


static func nudge_bloc_lean(state, faction_id: String, bloc_id: String, delta: float) -> void:
	if state == null or absf(delta) < 0.001:
		return
	var df := ensure_empire_factions(state, faction_id)
	var blocs: Dictionary = df["blocs"]
	if not blocs.has(bloc_id):
		return
	var bd: Dictionary = blocs[bloc_id]
	var lsc := clampf(float(bd.get("lean_score", 0.0)) + delta, -100.0, 100.0)
	bd["lean_score"] = lsc
	if bloc_id == "admiralty":
		df["admiralty_lean_score"] = lsc
		df["admiralty_lean"] = "reformers" if lsc >= 20.0 else ("old_guard" if lsc <= -20.0 else "balanced")


static func nudge_admiralty_lean(state, faction_id: String, delta: float) -> void:
	nudge_bloc_lean(state, faction_id, "admiralty", delta)


const DIRECTIVE_COOLDOWN_DAYS := 360.0
const DIRECTIVE_COST_CR := 75.0
const DIRECTIVE_SHIFT := 18.0


static func bloc_doctrine_info(bloc_id: String, lean_score: float) -> Dictionary:
	var out: Dictionary = {
		"tier_tag": "Neutral",
		"title": "Transitional",
		"summary": "No active ideological doctrine (shift past ±35 for Tier 1, or hold -24..+24 for Consensus).",
		"econ_mult": 1.0,
		"trade_mult": 1.0,
		"spares_mult": 1.0,
		"msl_mult": 1.0,
		"bures_mult": 1.0,
		"yard_mult": 1.0,
		"crew_mult": 1.0,
		"wear_mult": 1.0,
		"is_consensus": false,
		"is_apex": false,
	}
	if absf(lean_score) <= 24.0:
		out["tier_tag"] = "Consensus"
		out["title"] = "Pragmatic Consensus"
		out["summary"] = "Balanced stability (+4% loyalty cushion, zero institutional blind spots)"
		out["is_consensus"] = true
		return out
	if bloc_id == "merchants":
		if lean_score <= -90.0:
			out["tier_tag"] = "APEX"
			out["title"] = "Autarkic Fortress"
			out["summary"] = "+30% Spares & Missiles · -18% Trade-Lane Cr (Blind Spot)"
			out["spares_mult"] = 1.30
			out["msl_mult"] = 1.30
			out["trade_mult"] = 0.82
			out["is_apex"] = true
		elif lean_score <= -70.0:
			out["tier_tag"] = "T2"
			out["title"] = "Protected Industry"
			out["summary"] = "+20% Spares & Missiles · -10% Trade-Lane Cr"
			out["spares_mult"] = 1.20
			out["msl_mult"] = 1.20
			out["trade_mult"] = 0.90
		elif lean_score <= -35.0:
			out["tier_tag"] = "T1"
			out["title"] = "Domestic Tariffs"
			out["summary"] = "+10% Spares & Missiles"
			out["spares_mult"] = 1.10
			out["msl_mult"] = 1.10
		elif lean_score >= 90.0:
			out["tier_tag"] = "APEX"
			out["title"] = "Mercantile Hegemony"
			out["summary"] = "+40% Trade-Lane Cr · +10% Econ Cr · -15% Spares (Blind Spot)"
			out["trade_mult"] = 1.40
			out["econ_mult"] = 1.10
			out["spares_mult"] = 0.85
			out["is_apex"] = true
		elif lean_score >= 70.0:
			out["tier_tag"] = "T2"
			out["title"] = "Open Shipping Lanes"
			out["summary"] = "+26% Trade-Lane Cr · -8% Spares"
			out["trade_mult"] = 1.26
			out["spares_mult"] = 0.92
		elif lean_score >= 35.0:
			out["tier_tag"] = "T1"
			out["title"] = "Free Trade Charters"
			out["summary"] = "+14% Trade-Lane Cr"
			out["trade_mult"] = 1.14
	elif bloc_id == "nobility":
		if lean_score <= -90.0:
			out["tier_tag"] = "APEX"
			out["title"] = "Old Money Patronage"
			out["summary"] = "+18% Yard Speed · +10% Econ Cr · -15% BuRes R&D (Blind Spot)"
			out["yard_mult"] = 1.18
			out["econ_mult"] = 1.10
			out["bures_mult"] = 0.85
			out["is_apex"] = true
		elif lean_score <= -70.0:
			out["tier_tag"] = "T2"
			out["title"] = "Estates & Yards"
			out["summary"] = "+12% Yard Speed · +6% Econ Cr · -8% BuRes R&D"
			out["yard_mult"] = 1.12
			out["econ_mult"] = 1.06
			out["bures_mult"] = 0.92
		elif lean_score <= -35.0:
			out["tier_tag"] = "T1"
			out["title"] = "Conservative Stewardship"
			out["summary"] = "+6% Yard Speed · +4% Econ Cr"
			out["yard_mult"] = 1.06
			out["econ_mult"] = 1.04
		elif lean_score >= 90.0:
			out["tier_tag"] = "APEX"
			out["title"] = "Avant-Garde Patronage"
			out["summary"] = "+28% BuRes R&D · -10% Econ Cr (Blind Spot)"
			out["bures_mult"] = 1.28
			out["econ_mult"] = 0.90
			out["is_apex"] = true
		elif lean_score >= 70.0:
			out["tier_tag"] = "T2"
			out["title"] = "Industrial Modernizers"
			out["summary"] = "+18% BuRes R&D · -5% Econ Cr"
			out["bures_mult"] = 1.18
			out["econ_mult"] = 0.95
		elif lean_score >= 35.0:
			out["tier_tag"] = "T1"
			out["title"] = "Reform Grants"
			out["summary"] = "+10% BuRes R&D"
			out["bures_mult"] = 1.10
	elif bloc_id == "admiralty":
		if lean_score <= -90.0:
			out["tier_tag"] = "APEX"
			out["title"] = "Wall of Battle Dogma"
			out["summary"] = "+24% Yard Speed · -50% Deep-Space Wear · -15% BuRes (Blind Spot)"
			out["yard_mult"] = 1.24
			out["wear_mult"] = 0.50
			out["bures_mult"] = 0.85
			out["is_apex"] = true
		elif lean_score <= -70.0:
			out["tier_tag"] = "T2"
			out["title"] = "Battleline Discipline"
			out["summary"] = "+16% Yard Speed · -25% Deep-Space Wear · -8% BuRes"
			out["yard_mult"] = 1.16
			out["wear_mult"] = 0.75
			out["bures_mult"] = 0.92
		elif lean_score <= -35.0:
			out["tier_tag"] = "T1"
			out["title"] = "Old Guard Refits"
			out["summary"] = "+10% Yard Speed"
			out["yard_mult"] = 1.10
		elif lean_score >= 90.0:
			out["tier_tag"] = "APEX"
			out["title"] = "Pod & Sensor Revolution"
			out["summary"] = "+26% BuRes R&D · +12% Missiles · +25% Deep-Space Wear (Blind Spot)"
			out["bures_mult"] = 1.26
			out["msl_mult"] = 1.12
			out["wear_mult"] = 1.25
			out["is_apex"] = true
		elif lean_score >= 70.0:
			out["tier_tag"] = "T2"
			out["title"] = "Tactical Reformers"
			out["summary"] = "+18% BuRes R&D · +6% Missiles · +12% Wear"
			out["bures_mult"] = 1.18
			out["msl_mult"] = 1.06
			out["wear_mult"] = 1.12
		elif lean_score >= 35.0:
			out["tier_tag"] = "T1"
			out["title"] = "Doctrine Modernization"
			out["summary"] = "+10% BuRes R&D"
			out["bures_mult"] = 1.10
	elif bloc_id == "public":
		if lean_score <= -90.0:
			out["tier_tag"] = "APEX"
			out["title"] = "Peace Dividend"
			out["summary"] = "+20% Econ Cr · -18% Crew Graduation (Blind Spot)"
			out["econ_mult"] = 1.20
			out["crew_mult"] = 0.82
			out["is_apex"] = true
		elif lean_score <= -70.0:
			out["tier_tag"] = "T2"
			out["title"] = "Civilian Prosperity"
			out["summary"] = "+14% Econ Cr · -10% Crew Graduation"
			out["econ_mult"] = 1.14
			out["crew_mult"] = 0.90
		elif lean_score <= -35.0:
			out["tier_tag"] = "T1"
			out["title"] = "Frontier Commerce"
			out["summary"] = "+8% Econ Cr"
			out["econ_mult"] = 1.08
		elif lean_score >= 90.0:
			out["tier_tag"] = "APEX"
			out["title"] = "Total War Mobilization"
			out["summary"] = "+40% Crew Graduation · +12% Missiles · -12% Econ Cr (Blind Spot)"
			out["crew_mult"] = 1.40
			out["msl_mult"] = 1.12
			out["econ_mult"] = 0.88
			out["is_apex"] = true
		elif lean_score >= 70.0:
			out["tier_tag"] = "T2"
			out["title"] = "Wartime Conscription"
			out["summary"] = "+26% Crew Graduation · -6% Econ Cr"
			out["crew_mult"] = 1.26
			out["econ_mult"] = 0.94
		elif lean_score >= 35.0:
			out["tier_tag"] = "T1"
			out["title"] = "Patriotic Enlistment"
			out["summary"] = "+14% Crew Graduation"
			out["crew_mult"] = 1.14
	return out


static func wing_ladder_tooltip(bloc_id: String, is_right: bool) -> String:
	var axis: Dictionary = BLOC_LEAN_AXES.get(bloc_id, {})
	var wname := str(axis.get("right" if is_right else "left", "Right" if is_right else "Left"))
	var sgn := 1.0 if is_right else -1.0
	var d1 := bloc_doctrine_info(bloc_id, sgn * 40.0)
	var d2 := bloc_doctrine_info(bloc_id, sgn * 75.0)
	var d3 := bloc_doctrine_info(bloc_id, sgn * 95.0)
	var dc := bloc_doctrine_info(bloc_id, 0.0)
	var sym := "+" if is_right else "-"
	return "%s Wing Ladder:\n• T1 (%s35): %s — %s\n• T2 (%s70): %s — %s\n• APEX (%s90): %s — %s\n• Center (-24..+24): %s — %s" % [
		wname,
		sym, str(d1.get("title", "")), str(d1.get("summary", "")),
		sym, str(d2.get("title", "")), str(d2.get("summary", "")),
		sym, str(d3.get("title", "")), str(d3.get("summary", "")),
		str(dc.get("title", "Consensus")), str(dc.get("summary", ""))
	]


static func empire_doctrine_modifiers(state, faction_id: String) -> Dictionary:
	var agg: Dictionary = {
		"econ_mult": 1.0,
		"trade_mult": 1.0,
		"spares_mult": 1.0,
		"msl_mult": 1.0,
		"bures_mult": 1.0,
		"yard_mult": 1.0,
		"crew_mult": 1.0,
		"wear_mult": 1.0,
		"consensus_count": 0,
	}
	if state == null or not state.empires.has(faction_id):
		return agg
	var df := ensure_empire_factions(state, faction_id)
	var blocs: Dictionary = df.get("blocs", {})
	for bid_raw in BLOC_ORDER:
		var bid := str(bid_raw)
		var b: Dictionary = blocs.get(bid, {})
		if b.is_empty():
			continue
		var lsc: float = float(b.get("lean_score", 0.0))
		var di := bloc_doctrine_info(bid, lsc)
		agg["econ_mult"] = float(agg["econ_mult"]) * float(di["econ_mult"])
		agg["trade_mult"] = float(agg["trade_mult"]) * float(di["trade_mult"])
		agg["spares_mult"] = float(agg["spares_mult"]) * float(di["spares_mult"])
		agg["msl_mult"] = float(agg["msl_mult"]) * float(di["msl_mult"])
		agg["bures_mult"] = float(agg["bures_mult"]) * float(di["bures_mult"])
		agg["yard_mult"] = float(agg["yard_mult"]) * float(di["yard_mult"])
		agg["crew_mult"] = float(agg["crew_mult"]) * float(di["crew_mult"])
		agg["wear_mult"] = float(agg["wear_mult"]) * float(di["wear_mult"])
		if bool(di.get("is_consensus", false)):
			agg["consensus_count"] = int(agg["consensus_count"]) + 1
	return agg


static func directive_cooldown_left(state, faction_id: String) -> float:
	if state == null or not state.empires.has(faction_id):
		return 0.0
	var df := ensure_empire_factions(state, faction_id)
	var ready_day: float = float(df.get("directive_ready_day", 0.0))
	return maxf(0.0, ready_day - float(state.day_float))


static func issue_policy_directive(state, faction_id: String, bloc_id: String, direction: int) -> Dictionary:
	if state == null or not state.empires.has(faction_id) or not BLOC_ORDER.has(bloc_id):
		return {"ok": false, "msg": "Invalid bloc directive."}
	var rem: float = directive_cooldown_left(state, faction_id)
	if rem > 0.5:
		return {"ok": false, "msg": "Annual Policy Directive on cooldown (%d days remaining)." % ceili(rem)}
	var emp: Dictionary = state.empires[faction_id]
	var treas: float = float(emp.get("treasury", 0.0))
	if treas < DIRECTIVE_COST_CR:
		return {"ok": false, "msg": "Need %d Cr to issue a Policy Directive." % roundi(DIRECTIVE_COST_CR)}
	emp["treasury"] = maxf(0.0, treas - DIRECTIVE_COST_CR)
	var df := ensure_empire_factions(state, faction_id)
	df["directive_ready_day"] = float(state.day_float) + DIRECTIVE_COOLDOWN_DAYS
	var delta: float = DIRECTIVE_SHIFT if direction >= 0 else -DIRECTIVE_SHIFT
	nudge_bloc_lean(state, faction_id, bloc_id, delta)
	adjust_bloc(state, faction_id, bloc_id, -2.0)
	var axis: Dictionary = BLOC_LEAN_AXES.get(bloc_id, {})
	var wing: String = str(axis.get("right", "Right")) if direction >= 0 else str(axis.get("left", "Left"))
	var bname: String = str((df["blocs"][bloc_id] as Dictionary).get("name", bloc_id.capitalize()))
	var msg: String = "POLICY DIRECTIVE: Steered %s toward %s (%+.0f lean, -%d Cr, -2%% friction)." % [bname, wing, delta, roundi(DIRECTIVE_COST_CR)]
	if faction_id == str(state.player_faction):
		state.add_log(msg, "politics")
	return {"ok": true, "msg": msg}


static func _statesec_active(state, faction_id: String) -> bool:
	if state == null or not state.empires.has(faction_id):
		return false
	var emp: Dictionary = state.empires[faction_id]
	var pol: Dictionary = emp.get("politics", {}) as Dictionary
	return int(pol.get("statesec_commissar_months", 0)) > 0


static func _effective_loyalty_floor(state, faction_id: String) -> float:
	return LOYALTY_FLOOR + 10.0 if _statesec_active(state, faction_id) else LOYALTY_FLOOR


static func adjust_bloc(state, faction_id: String, bloc_id: String, delta: float) -> void:
	if state == null or not state.empires.has(faction_id):
		return
	var use_bloc: String = bloc_id
	var use_delta: float = delta
	if use_bloc == "reformers":
		nudge_bloc_lean(state, faction_id, "admiralty", use_delta * 1.5)
		use_bloc = "admiralty"
		use_delta = use_delta * 0.5
	elif use_bloc == "old_guard":
		nudge_bloc_lean(state, faction_id, "admiralty", -use_delta * 1.5)
		use_bloc = "admiralty"
		use_delta = use_delta * 0.5
	elif BLOC_ALIASES.has(use_bloc):
		use_bloc = str(BLOC_ALIASES[use_bloc])
	if not BLOC_ORDER.has(use_bloc):
		push_warning("DomesticFactions.adjust_bloc: unknown bloc_id '%s'" % bloc_id)
		return
	var df := ensure_empire_factions(state, faction_id)
	var blocs: Dictionary = df["blocs"]
	var bd: Dictionary = blocs[use_bloc]
	var cur := float(bd.get("loyalty", 60.0))
	var nxt := clampf(cur + use_delta, _effective_loyalty_floor(state, faction_id), 100.0)
	bd["loyalty"] = nxt
	# If rallied above threshold, clear any active crack warning fuse cleanly
	if nxt >= RALLY_CLEAR_THRESHOLD and float(bd.get("crack_fuse_days", 0.0)) > 0.0:
		bd["crack_fuse_days"] = 0.0
		if faction_id == str(state.player_faction):
			state.add_log("POLITICS: %s confidence stabilized (%d%%) — home-front crisis averted." % [str(bd["name"]), roundi(nxt)], "econ")
	sync_empire_approval(state, faction_id)


static func apply_approval_delta(state, faction_id: String, delta: float, bloc_multipliers: Dictionary = {}) -> void:
	if state == null or not state.empires.has(faction_id) or absf(delta) < 0.001:
		return
	var df := ensure_empire_factions(state, faction_id)
	var blocs: Dictionary = df["blocs"]
	for bk in BLOC_ORDER:
		var bid := str(bk)
		var mult := float(bloc_multipliers.get(bid, 1.0)) if not bloc_multipliers.is_empty() else 1.0
		if absf(mult) < 0.001:
			continue
		var bd: Dictionary = blocs[bid]
		var nxt := clampf(float(bd.get("loyalty", 60.0)) + delta * mult, _effective_loyalty_floor(state, faction_id), 100.0)
		bd["loyalty"] = nxt
		if nxt >= RALLY_CLEAR_THRESHOLD and float(bd.get("crack_fuse_days", 0.0)) > 0.0:
			bd["crack_fuse_days"] = 0.0
	sync_empire_approval(state, faction_id)


# Event hooks from TradeLanes, Battles, ONI, and Petitions
static func on_trade_promoted(state, faction_id: String, stage: int) -> void:
	if not state.PLAYABLE_FACTIONS.has(faction_id):
		return
	adjust_bloc(state, faction_id, "merchants", 1.5 + float(stage) * 0.5)
	nudge_bloc_lean(state, faction_id, "merchants", 5.0)


static func on_trade_disrupted(state, faction_id: String, sys_id: String) -> void:
	if not state.PLAYABLE_FACTIONS.has(faction_id):
		return
	var df := ensure_empire_factions(state, faction_id)
	df["last_raided_sys_id"] = sys_id
	df["last_raided_day"] = float(state.day_float)
	nudge_bloc_lean(state, faction_id, "merchants", -6.0)
	nudge_bloc_lean(state, faction_id, "public", 5.0)
	adjust_bloc(state, faction_id, "merchants", -4.5)
	adjust_bloc(state, faction_id, "public", -1.5)


static func on_battle_outcome(state, faction_id: String, won: bool, ships_lost: int, enemy_faction: String, prizes: int = 0) -> void:
	if not state.PLAYABLE_FACTIONS.has(faction_id):
		return
	var base := (4.5 if enemy_faction != "pirates" else 3.5) if won else -6.0
	var loss_pen := float(ships_lost) * 2.5 * EmpireIdentityType.get_float(faction_id, "casualty_scrutiny_mult", 1.0)
	var prize_b := float(prizes) * 3.5
	var net := base - loss_pen + prize_b
	var weights := {
		"merchants": 1.3 if enemy_faction == "pirates" else 0.7,
		"nobility": 1.2 if won else 1.0,
		"admiralty": 1.3 if won else 1.2,
		"public": 1.0 if won else 1.3,
	}
	apply_approval_delta(state, faction_id, net, weights)
	# Also apply home-front pressure to a major rival who suffered a defeat!
	if won and state.PLAYABLE_FACTIONS.has(enemy_faction):
		apply_approval_delta(state, enemy_faction, -4.0, {"admiralty": 1.3, "public": 1.2, "nobility": 1.0, "merchants": 0.6})


static func on_oni_parliamentary_pressure(state, target_faction: String, attacker_faction: String) -> void:
	if state.PLAYABLE_FACTIONS.has(target_faction):
		apply_approval_delta(state, target_faction, -10.0, {"public": 1.3, "nobility": 1.2, "merchants": 0.9, "admiralty": 0.7})
	if state.PLAYABLE_FACTIONS.has(attacker_faction):
		apply_approval_delta(state, attacker_faction, 4.5, {"public": 1.2, "nobility": 1.0, "admiralty": 0.8, "merchants": 0.8})


static func on_petition_passed(state, faction_id: String, petition_id: String) -> void:
	if not state.PLAYABLE_FACTIONS.has(faction_id):
		return
	if petition_id == "war_bonds":
		apply_approval_delta(state, faction_id, -6.0, {"merchants": 1.2, "public": 1.3, "nobility": 0.8, "admiralty": 0.4})
	elif petition_id == "trade_subsidy":
		apply_approval_delta(state, faction_id, 4.5, {"merchants": 1.6, "public": 0.8, "nobility": 0.6, "admiralty": 0.4})
	elif petition_id == "naval_triumph":
		apply_approval_delta(state, faction_id, 8.0, {"public": 1.3, "nobility": 1.1, "admiralty": 1.0, "merchants": 0.7})
	elif petition_id == "accelerated_academy":
		adjust_bloc(state, faction_id, "admiralty", -2.5)
		adjust_bloc(state, faction_id, "public", 2.0)
	elif petition_id == "war_footing_act":
		adjust_bloc(state, faction_id, "admiralty", 10.0)
		adjust_bloc(state, faction_id, "nobility", -4.0)
	elif petition_id == "statesec_commissars":
		var df_ss := ensure_empire_factions(state, faction_id)
		var blocs_ss: Dictionary = df_ss["blocs"]
		var floor_ss := LOYALTY_FLOOR + 10.0
		for bk_ss in BLOC_ORDER:
			var bd_ss: Dictionary = blocs_ss[str(bk_ss)]
			bd_ss["crack_active"] = false
			bd_ss["crack_days_left"] = 0.0
			bd_ss["crack_fuse_days"] = 0.0
			if float(bd_ss.get("loyalty", 60.0)) < floor_ss:
				bd_ss["loyalty"] = floor_ss
		sync_empire_approval(state, faction_id)
	elif petition_id == "letters_of_marque":
		adjust_bloc(state, faction_id, "merchants", 5.0)


static func trade_crack_mult(state, faction_id: String) -> float:
	if state == null or not state.PLAYABLE_FACTIONS.has(faction_id):
		return 1.0
	var df := ensure_empire_factions(state, faction_id)
	var bd: Dictionary = (df["blocs"] as Dictionary)["merchants"]
	return 0.85 if bool(bd.get("crack_active", false)) else 1.0


static func ai_peace_willingness_bonus(state, faction_id: String) -> int:
	if state == null or not state.PLAYABLE_FACTIONS.has(faction_id):
		return 0
	var df := ensure_empire_factions(state, faction_id)
	var blocs: Dictionary = df["blocs"]
	var bonus := 0
	for bk in BLOC_ORDER:
		var bd: Dictionary = blocs[str(bk)]
		if bool(bd.get("crack_active", false)):
			bonus += 10
		elif float(bd.get("loyalty", 60.0)) < 38.0:
			bonus += 5
	return mini(25, bonus)


static func step_days(state, dt_days: float) -> void:
	if state == null or dt_days <= 0.0:
		return
	var pf := str(state.player_faction)
	for fid in state.PLAYABLE_FACTIONS:
		var f_str := str(fid)
		if not state.empires.has(f_str):
			continue
		var df := ensure_empire_factions(state, f_str)
		var blocs: Dictionary = df["blocs"]
		var statesec_on := _statesec_active(state, f_str)
		var changed_any := false
		for bk in BLOC_ORDER:
			var bid := str(bk)
			var bd: Dictionary = blocs[bid]
			if float(bd["rally_shield_days"]) > 0.0:
				bd["rally_shield_days"] = maxf(0.0, float(bd["rally_shield_days"]) - dt_days)
			if statesec_on:
				bd["crack_fuse_days"] = 0.0
				if bool(bd["crack_active"]):
					bd["crack_active"] = false
					bd["crack_days_left"] = 0.0
			if bool(bd["crack_active"]):
				bd["crack_days_left"] = maxf(0.0, float(bd["crack_days_left"]) - dt_days)
				if float(bd["crack_days_left"]) <= 0.0:
					bd["crack_active"] = false
					if f_str == pf:
						state.add_log("POLITICS: %s home-front disruption has subsided." % str(bd["name"]), "info")
			var loy := float(bd["loyalty"])
			if not statesec_on and loy < CRACK_THRESHOLD and float(bd["rally_shield_days"]) <= 0.0 and not bool(bd["crack_active"]):
				var fuse := float(bd["crack_fuse_days"])
				if fuse <= 0.0:
					bd["crack_fuse_days"] = CRACK_FUSE_DAYS
					if f_str == pf:
						state.add_log("POLITICS WARNING: %s loyalty fell to %d%% — telegraphed home-front crack in %d days unless rallied!" % [
							str(bd["name"]), roundi(loy), roundi(CRACK_FUSE_DAYS)], "alert")
				else:
					fuse -= dt_days
					if fuse <= 0.0:
						_trigger_bloc_crack(state, f_str, bd)
						changed_any = true
					else:
						bd["crack_fuse_days"] = fuse
			elif loy >= RALLY_CLEAR_THRESHOLD and float(bd["crack_fuse_days"]) > 0.0:
				bd["crack_fuse_days"] = 0.0
		if changed_any:
			sync_empire_approval(state, f_str)
		if f_str == pf:
			_step_player_mandates(state, df, dt_days)


static func _trigger_bloc_crack(state, faction_id: String, bd: Dictionary) -> void:
	var bid := str(bd["id"])
	var emp: Dictionary = state.empires[faction_id]
	bd["crack_fuse_days"] = 0.0
	bd["crack_active"] = true
	bd["crack_days_left"] = 90.0
	# Anti-death-spiral Rally Circuit Breaker: emergency settlement lifts loyalty back to 36% + 120d shield!
	bd["rally_shield_days"] = RALLY_SHIELD_DAYS
	bd["loyalty"] = maxf(float(bd["loyalty"]), RALLY_CLEAR_THRESHOLD)
	var pen_note := str(CRACK_EFFECT_LABELS.get(bid, "Political friction"))
	if bid == "nobility":
		var fine := minf(80.0, float(emp.get("treasury", 0.0)))
		emp["treasury"] = maxf(0.0, float(emp.get("treasury", 0.0)) - fine)
		pen_note = "-%d Cr political settlement" % roundi(fine)
	if faction_id == str(state.player_faction):
		state.add_log("HOME-FRONT CRACK: %s forced an emergency compromise (%s; 90d effect, 120d rally shield active)." % [
			str(bd["name"]), pen_note], "alert")


static func _step_player_mandates(state, df: Dictionary, dt_days: float) -> void:
	var pf := str(state.player_faction)
	var mandates: Array = df["mandates"]
	if mandates.is_empty():
		return
	var kept: Array = []
	for item in mandates:
		var md: Dictionary = item
		var st := str(md.get("status", "offered"))
		if float(state.day_float) >= float(md.get("expires_day", 0.0)):
			var bid := str(md.get("bloc_id", "merchants"))
			var pen := -5.0 if st == "accepted" else -3.0
			adjust_bloc(state, pf, bid, pen)
			state.add_log("MANDATE EXPIRED: '%s' lapsed unfulfilled (%+.0f%% %s loyalty)." % [
				str(md.get("title", "Mandate")), pen, str(((df["blocs"] as Dictionary)[bid] as Dictionary)["name"])], "alert")
			continue
		if st == "accepted":
			var kind := str(md.get("kind", ""))
			var tsid := str(md.get("target_sys_id", ""))
			var completed := false
			if kind == "secure_trade" or kind == "frontier_flag" or kind == "deter_rival":
				if tsid != "" and _player_has_fleet_at(state, pf, tsid):
					md["progress_days"] = float(md.get("progress_days", 0.0)) + dt_days
					if float(md["progress_days"]) >= float(md.get("need_days", 12.0)):
						completed = true
			elif kind == "readiness_audit":
				if _player_fleet_readiness_ok(state, pf):
					md["progress_days"] = float(md.get("progress_days", 0.0)) + dt_days
					if float(md["progress_days"]) >= float(md.get("need_days", 5.0)):
						completed = true
			if completed:
				_complete_mandate_comply(state, pf, md)
				continue
		kept.append(md)
	df["mandates"] = kept


static func _player_has_fleet_at(state, faction_id: String, sys_id: String) -> bool:
	for flt_item in state.fleets_in_system(sys_id):
		if str((flt_item as Dictionary).get("faction", "")) == faction_id:
			return true
	return false


static func _player_fleet_readiness_ok(state, faction_id: String) -> bool:
	var ships_total := 0
	var ready := 0
	for flt_id in state.fleets.keys():
		var flt: Dictionary = state.fleets[flt_id]
		if str(flt.get("faction", "")) != faction_id:
			continue
		for sh_i in (flt.get("ships", []) as Array):
			var sh: Dictionary = sh_i
			if bool(sh.get("mothballed", false)):
				continue
			ships_total += 1
			if float(sh.get("hull_pct", 100.0)) >= 85.0 and float(sh.get("mag_pct", 100.0)) >= 70.0:
				ready += 1
	return ships_total == 0 or (float(ready) / float(ships_total)) >= 0.75


static func _complete_mandate_comply(state, faction_id: String, md: Dictionary) -> void:
	var bid := str(md.get("bloc_id", "merchants"))
	var sec_bid := str(md.get("secondary_bloc_id", "public"))
	var rew_cr := float(md.get("reward_cr", 100.0))
	var emp: Dictionary = state.empires[faction_id]
	emp["treasury"] = float(emp.get("treasury", 0.0)) + rew_cr
	adjust_bloc(state, faction_id, bid, 10.0)
	if sec_bid != "" and sec_bid != bid:
		adjust_bloc(state, faction_id, sec_bid, 4.0)
	state.add_log("MANDATE FULFILLED: '%s' completed (+10%% bloc loyalty, +%d Cr)!" % [
		str(md.get("title", "Mandate")), roundi(rew_cr)], "econ")


static func respond_to_mandate(state, faction_id: String, mandate_id: String, choice: String) -> Dictionary:
	if state == null or not state.empires.has(faction_id):
		return {"ok": false, "msg": "Unknown empire."}
	var df := ensure_empire_factions(state, faction_id)
	var mandates: Array = df["mandates"]
	var idx := -1
	var md: Dictionary = {}
	for i in range(mandates.size()):
		if str((mandates[i] as Dictionary).get("id", "")) == mandate_id:
			idx = i
			md = mandates[i]
			break
	if idx < 0:
		return {"ok": false, "msg": "Mandate no longer active."}
	var bid := str(md.get("bloc_id", "merchants"))
	var bname := str(((df["blocs"] as Dictionary)[bid] as Dictionary)["name"])
	var emp: Dictionary = state.empires[faction_id]

	if choice == "comply":
		if str(md.get("status", "offered")) == "accepted":
			return {"ok": false, "msg": "Already complying with this Mandate."}
		md["status"] = "accepted"
		var msg := "COMPLY: Accepted '%s' — %s." % [str(md["title"]), str(md["comply_desc"])]
		state.add_log("ADMIRALTY MANDATE: %s" % msg, "info")
		return {"ok": true, "msg": msg}

	if choice == "improvise":
		var imp_cr := float(md.get("improvise_cr", 70.0))
		var imp_spr := int(md.get("improvise_spares", 10))
		if float(emp.get("treasury", 0.0)) < imp_cr or int(emp.get("spares", 0)) < imp_spr:
			return {"ok": false, "msg": "Need %d Cr and %d Spares to improvise this Mandate." % [roundi(imp_cr), imp_spr]}
		emp["treasury"] = maxf(0.0, float(emp["treasury"]) - imp_cr)
		emp["spares"] = maxi(0, int(emp["spares"]) - imp_spr)
		mandates.remove_at(idx)
		adjust_bloc(state, faction_id, bid, 5.0)
		nudge_bloc_lean(state, faction_id, "admiralty", 8.0)
		nudge_bloc_lean(state, faction_id, "nobility", 5.0)
		var msg_i := "IMPROVISED: '%s' satisfied via low-footprint auxiliaries (-%d Cr, -%d Spares; +5%% %s loyalty)." % [
			str(md["title"]), roundi(imp_cr), imp_spr, bname]
		state.add_log("ADMIRALTY MANDATE: %s" % msg_i, "econ")
		return {"ok": true, "msg": msg_i}

	if choice == "push_back":
		mandates.remove_at(idx)
		adjust_bloc(state, faction_id, bid, -5.0)
		var alt_bid := "admiralty" if bid != "admiralty" else "public"
		adjust_bloc(state, faction_id, alt_bid, 3.0)
		var alt_n := str(((df["blocs"] as Dictionary)[alt_bid] as Dictionary)["name"])
		var msg_p := "PUSHED BACK: Declined '%s' (-5%% %s, +3%% %s)." % [str(md["title"]), bname, alt_n]
		state.add_log("ADMIRALTY MANDATE: %s" % msg_p, "info")
		return {"ok": true, "msg": msg_p}

	return {"ok": false, "msg": "Unknown response."}


static func _empire_has_wormhole_hub(state, fid: String) -> bool:
	if state == null or fid == "" or typeof(state.systems) != TYPE_DICTIONARY:
		return false
	for sid in state.systems.keys():
		var s_d: Dictionary = state.systems[sid]
		if str(s_d.get("owner", "")) == fid and bool(s_d.get("wormhole_hub", false)):
			return true
	return false


# Build 334/335: Pure leaf-module helper evaluating domestic bloc war pressure against a specific rival.
# Reads state.grievances / state.escalation_levels / state.tariff_squeezes / state.systems directly (zero circular preloads).
static func compute_bloc_war_pressure(state, faction_id: String, rival_id: String) -> Dictionary:
	var fallback := {
		"pressure": 0.0,
		"label": "Calm",
		"driving_blocs": [],
		"summary": "Calm (0%)",
	}
	if state == null or faction_id == "" or rival_id == "" or faction_id == rival_id:
		return fallback
	if not state.empires.has(faction_id):
		return fallback
	var emp: Dictionary = state.empires[faction_id]
	var df: Dictionary = ensure_empire_factions(state, faction_id)
	var blocs: Dictionary = df.get("blocs", {})
	var p_d: Dictionary = blocs.get("public", {})
	var m_d: Dictionary = blocs.get("merchants", {})
	var a_d: Dictionary = blocs.get("admiralty", {})

	var p_lean: float = float(p_d.get("lean_score", 0.0))
	var m_lean: float = float(m_d.get("lean_score", 0.0))
	var a_loy: float = float(a_d.get("loyalty", float(emp.get("approval", 60.0))))

	var dk: String = str(state.diplo_key(faction_id, rival_id))
	var g_score: float = 0.0
	if typeof(state.grievances) == TYPE_DICTIONARY:
		var raw_g = (state.grievances as Dictionary).get(dk, {})
		if typeof(raw_g) == TYPE_DICTIONARY:
			g_score = clampf(float((raw_g as Dictionary).get("score", 0.0)), 0.0, 100.0)
	var stage: int = 0
	if typeof(state.escalation_levels) == TYPE_DICTIONARY:
		stage = clampi(int((state.escalation_levels as Dictionary).get(dk, 0)), 0, 4)
	var tariff_active: bool = false
	if typeof(state.tariff_squeezes) == TYPE_DICTIONARY:
		tariff_active = bool((state.tariff_squeezes as Dictionary).get(dk, false))

	var driving: Array[String] = []
	var in_fiscal_strain: bool = int(emp.get("debt_months", 0)) >= 1 or float(emp.get("treasury", 0.0)) < 450.0
	var rival_has_hub: bool = _empire_has_wormhole_hub(state, rival_id) and not _empire_has_wormhole_hub(state, faction_id)
	var p_hawk: float = maxf(0.0, p_lean) * 0.42
	if p_hawk >= 10.0:
		driving.append("Public Hawks")
	var m_prot: float = maxf(0.0, -m_lean) * 0.28 + (10.0 if tariff_active else 0.0) + (8.0 if (in_fiscal_strain and rival_has_hub) else 0.0)
	if m_prot >= 10.0:
		driving.append("Protectionist Cartels")
	var a_push: float = 0.0
	if g_score >= 15.0:
		a_push = clampf((a_loy - 45.0) * 0.30, 0.0, 16.0) + (8.0 if stage >= 2 else 0.0)
	if a_push >= 10.0:
		driving.append("Admiralty")
	var n_push: float = (14.0 if in_fiscal_strain else 0.0) + (10.0 if (in_fiscal_strain and rival_has_hub) else 0.0) + (12.0 if g_score >= 30.0 else 0.0)
	if n_push >= 10.0:
		driving.append("Legislaturalists" if faction_id == "haven" else "Great Houses")

	var context_mult: float = clampf(0.20 + g_score / 55.0 + float(stage) * 0.22, 0.20, 1.25)
	var pressure: float = clampf((p_hawk + m_prot + a_push + n_push) * context_mult, 0.0, 100.0)
	var lbl: String = "Calm"
	if pressure >= 70.0:
		lbl = "War Fever"
	elif pressure >= 45.0:
		lbl = "Hawkish Pressure"
	elif pressure >= 25.0:
		lbl = "Restive"
	var dr_txt: String = ", ".join(PackedStringArray(driving)) if not driving.is_empty() else "No dominant bloc"
	var summary: String = "%s (%d%% — %s)" % [lbl, roundi(pressure), dr_txt]
	return {
		"pressure": pressure,
		"label": lbl,
		"driving_blocs": driving,
		"summary": summary,
	}


static func monthly_tick(state) -> void:
	if state == null:
		return
	var pf := str(state.player_faction)
	for fid in state.PLAYABLE_FACTIONS:
		var f_str := str(fid)
		if not state.empires.has(f_str):
			continue
		var df := ensure_empire_factions(state, f_str)
		var emp: Dictionary = state.empires[f_str]
		var blockaded_cnt := 0
		var owned_cnt := 0
		for sid in state.systems.keys():
			var s: Dictionary = state.systems[sid]
			if str(s.get("owner", "")) == f_str:
				owned_cnt += 1
				if str(s.get("blockaded_by", "")) != "":
					blockaded_cnt += 1
		if blockaded_cnt > 0:
			adjust_bloc(state, f_str, "merchants", -3.5 * float(blockaded_cnt))
			adjust_bloc(state, f_str, "public", -2.0 * float(blockaded_cnt))
		# Fiscal debt strains Merchants & Nobility
		if float(emp.get("debt_cr", 0.0)) > 1.0:
			adjust_bloc(state, f_str, "merchants", -1.5)
			adjust_bloc(state, f_str, "nobility", -1.2)
		# Gentle peacetime stabilization when un-blockaded and solvent
		if blockaded_cnt == 0 and float(emp.get("debt_cr", 0.0)) <= 0.1:
			var blocs: Dictionary = df["blocs"]
			for bk in BLOC_ORDER:
				var bd: Dictionary = blocs[str(bk)]
				var cur_l := float(bd["loyalty"])
				if cur_l < 58.0:
					bd["loyalty"] = minf(58.0, cur_l + 0.8)
		# Drift Admiralty Old Guard (-100) vs Reformers (+100) lean smoothly from BuRes progress
		var br: Dictionary = emp.get("bures", {})
		var lvls: Dictionary = br.get("levels", {})
		var tech_sum := 0
		for lk in lvls.keys():
			tech_sum += int(lvls[lk])
		var target_lean := clampf((float(tech_sum) - 5.0) * 14.0, -75.0, 85.0)
		var cur_lean := float(df.get("admiralty_lean_score", -15.0))
		var next_lean := clampf(cur_lean + clampf(target_lean - cur_lean, -4.0, 4.0), -100.0, 100.0)
		df["admiralty_lean_score"] = next_lean
		df["admiralty_lean"] = "reformers" if next_lean >= 20.0 else ("old_guard" if next_lean <= -20.0 else "balanced")
		var b_map: Dictionary = df["blocs"]
		if b_map.has("admiralty"):
			(b_map["admiralty"] as Dictionary)["lean_score"] = next_lean
		# Drift Merchants (Protectionist vs Free Trade), Nobility (Conservative vs Modernizers), Public (Doves vs Hawks)
		var at_war := false
		for of_k in state.empires.keys():
			var of_s := str(of_k)
			if of_s != f_str and of_s != "pirates" and state.is_hostile(f_str, of_s):
				at_war = true
				break
		# Build 334: Check highest peaceful bilateral grievance & escalation stage without circular preloads
		var max_g: float = 0.0
		var max_stg: int = 0
		if state != null and typeof(state.grievances) == TYPE_DICTIONARY and typeof(state.escalation_levels) == TYPE_DICTIONARY:
			for rival_v in state.PLAYABLE_FACTIONS:
				var r_str := str(rival_v)
				if r_str == f_str:
					continue
				var dk: String = str(state.diplo_key(f_str, r_str))
				if str(state.treaties.get(dk, "peace")) == "war":
					continue
				var g_rec_v = (state.grievances as Dictionary).get(dk, {})
				if typeof(g_rec_v) == TYPE_DICTIONARY:
					max_g = maxf(max_g, float((g_rec_v as Dictionary).get("score", 0.0)))
				max_stg = maxi(max_stg, int((state.escalation_levels as Dictionary).get(dk, 0)))
		var fiscal_stress: bool = (float(emp.get("debt_cr", 0.0)) > 0.1 or float(emp.get("treasury", 0.0)) < 500.0)
		if at_war:
			nudge_bloc_lean(state, f_str, "merchants", -3.0)
			nudge_bloc_lean(state, f_str, "public", 4.0)
		elif max_g >= 18.0 or max_stg >= 1 or fiscal_stress:
			var hawk_push: float = clampf(2.2 + max_g * 0.04 + float(max_stg) * 0.6, 2.2, 4.5)
			var prot_push: float = clampf(1.8 + float(max_stg) * 0.45, 1.8, 3.2)
			nudge_bloc_lean(state, f_str, "public", hawk_push)
			nudge_bloc_lean(state, f_str, "merchants", -prot_push)
		elif max_g < 12.0 and max_stg == 0:
			nudge_bloc_lean(state, f_str, "merchants", 2.0)
			nudge_bloc_lean(state, f_str, "public", -2.5 if float(emp.get("debt_cr", 0.0)) > 0.1 else -1.5)
		else:
			nudge_bloc_lean(state, f_str, "merchants", -3.0 if blockaded_cnt > 0 else 1.8)
			nudge_bloc_lean(state, f_str, "public", -2.5 if float(emp.get("debt_cr", 0.0)) > 0.1 else -1.2)
		nudge_bloc_lean(state, f_str, "nobility", 1.5 if tech_sum >= 6 else -1.0)
		sync_empire_approval(state, f_str)
		# Quarterly market-driven Mandate generation for the player empire
		if f_str == pf and owned_cnt > 0:
			_maybe_spawn_mandate(state, f_str, df)


static func _maybe_spawn_mandate(state, faction_id: String, df: Dictionary) -> void:
	var mandates: Array = df["mandates"]
	if mandates.size() >= MAX_ACTIVE_MANDATES:
		return
	if float(state.day_float) < float(df.get("next_mandate_day", 35.0)):
		return
	var active_kinds: Array = []
	for m_item in mandates:
		active_kinds.append(str((m_item as Dictionary).get("kind", "")))

	var chosen: Dictionary = {}
	# 1. Raided trade corridor -> Merchant Cartels Mandate
	var raid_sid := str(df.get("last_raided_sys_id", ""))
	if not active_kinds.has("secure_trade") and raid_sid != "" and state.systems.has(raid_sid) and (float(state.day_float) - float(df.get("last_raided_day", -999.0))) <= 120.0:
		var rname := str((state.systems[raid_sid] as Dictionary).get("name", raid_sid))
		chosen = {
			"kind": "secure_trade",
			"bloc_id": "merchants",
			"secondary_bloc_id": "public",
			"title": "Secure Raided Corridor: %s" % rname,
			"reason": "Recent raiding near %s rattled shipping insurers and Merchant Cartels." % rname,
			"target_sys_id": raid_sid,
			"need_days": 12.0,
			"reward_cr": 140.0,
			"improvise_cr": 75.0,
			"improvise_spares": 12,
			"comply_desc": "Patrol %s with a naval fleet for 12 days (+10%% Merchants, +140 Cr)" % rname,
			"improvise_desc": "Charter Q-ship / patrol auxiliaries (75 Cr, 12 Spr -> +5%% Merchants)",
		}
	# 2. Unguarded frontier / claim system -> Public & Frontier Worlds Mandate
	if chosen.is_empty() and not active_kinds.has("frontier_flag"):
		var f_sid := _pick_frontier_mandate_system(state, faction_id)
		if f_sid != "":
			var fname := str((state.systems[f_sid] as Dictionary).get("name", f_sid))
			chosen = {
				"kind": "frontier_flag",
				"bloc_id": "public",
				"secondary_bloc_id": "nobility",
				"title": "Show the Flag: %s" % fname,
				"reason": "Frontier colonists and press are demanding a visible naval presence in %s." % fname,
				"target_sys_id": f_sid,
				"need_days": 10.0,
				"reward_cr": 100.0,
				"improvise_cr": 60.0,
				"improvise_spares": 10,
				"comply_desc": "Station a friendly fleet in %s for 10 days (+10%% Public, +100 Cr)" % fname,
				"improvise_desc": "Dispatch fast courier & LAC patrol packet (60 Cr, 10 Spr -> +5%% Public)",
			}
	# 3. Rival border deterrence -> Nobility / Great Houses Mandate
	if chosen.is_empty() and not active_kinds.has("deter_rival"):
		var b_sid := _pick_border_system(state, faction_id)
		if b_sid != "":
			var bname := str((state.systems[b_sid] as Dictionary).get("name", b_sid))
			var deter_reason := "Great House peers demand a visible naval deterrent guarding the approaches to %s." % bname
			if typeof(state.escalation_levels) == TYPE_DICTIONARY:
				for rv_v in state.PLAYABLE_FACTIONS:
					var rv_s := str(rv_v)
					if rv_s == faction_id:
						continue
					var dkr: String = str(state.diplo_key(faction_id, rv_s))
					if str(state.treaties.get(dkr, "peace")) != "war" and int((state.escalation_levels as Dictionary).get(dkr, 0)) >= 2:
						deter_reason = "Hawks and Great House peers demand naval deterrence at %s amid the active border crisis." % bname
						break
			chosen = {
				"kind": "deter_rival",
				"bloc_id": "nobility",
				"secondary_bloc_id": "admiralty",
				"title": "Border Deterrence: %s" % bname,
				"reason": deter_reason,
				"target_sys_id": b_sid,
				"need_days": 14.0,
				"reward_cr": 120.0,
				"improvise_cr": 80.0,
				"improvise_spares": 10,
				"comply_desc": "Hold a naval squadron in %s for 14 days (+10%% Nobility, +120 Cr)" % bname,
				"improvise_desc": "Fund ONI shadow-patrol & diplomatic cover (80 Cr, 10 Spr -> +5%% Nobility)",
			}
	# 4. Readiness audit fallback -> Admiralty Board Mandate
	if chosen.is_empty() and not active_kinds.has("readiness_audit"):
		chosen = {
			"kind": "readiness_audit",
			"bloc_id": "admiralty",
			"secondary_bloc_id": "public",
			"title": "Fleet Readiness Inspection",
			"reason": "The Admiralty Board requests verification that active hulls maintain >=85% hull & >=70% magazine readiness.",
			"target_sys_id": "",
			"need_days": 5.0,
			"reward_cr": 90.0,
			"improvise_cr": 55.0,
			"improvise_spares": 15,
			"comply_desc": "Maintain >=75%% of active ships at full readiness for 5 days (+10%% Admiralty, +90 Cr)",
			"improvise_desc": "Conduct accelerated dockyard drills (55 Cr, 15 Spr -> +5%% Admiralty)",
		}
	if chosen.is_empty():
		df["next_mandate_day"] = float(state.day_float) + 45.0
		return

	var mid := int(df["next_mandate_id"])
	df["next_mandate_id"] = mid + 1
	chosen["id"] = "mnd_%d" % mid
	chosen["status"] = "offered"
	chosen["progress_days"] = 0.0
	chosen["issued_day"] = float(state.day_float)
	chosen["expires_day"] = float(state.day_float) + 240.0
	mandates.append(chosen)
	df["next_mandate_day"] = float(state.day_float) + MANDATE_CADENCE_DAYS
	var bname_lbl := str(((df["blocs"] as Dictionary)[str(chosen["bloc_id"])] as Dictionary)["name"])
	state.add_log("NEW ADMIRALTY MANDATE (%s): %s — review in Diplo · Politics (Comply / Improvise / Push Back)." % [
		bname_lbl, str(chosen["title"])], "info")


static func _pick_frontier_mandate_system(state, faction_id: String) -> String:
	for c_sid in state.claim_projects.keys():
		var cp: Dictionary = state.claim_projects[c_sid]
		if str(cp.get("faction", "")) == faction_id and state.systems.has(str(c_sid)):
			return str(c_sid)
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		if str(s.get("owner", "")) != faction_id:
			continue
		for nb in state.neighbors_of(str(sid)):
			var tid := str((nb as Dictionary)["to"])
			var ts: Dictionary = state.systems.get(tid, {})
			if str(ts.get("owner", "")) == "":
				return tid
	return ""


static func _pick_border_system(state, faction_id: String) -> String:
	for sid in state.systems.keys():
		var s: Dictionary = state.systems[sid]
		if str(s.get("owner", "")) != faction_id:
			continue
		for nb in state.neighbors_of(str(sid)):
			var tid := str((nb as Dictionary)["to"])
			var towner := str((state.systems.get(tid, {}) as Dictionary).get("owner", ""))
			if towner != "" and towner != faction_id and towner != "neutral":
				return str(sid)
	return ""


# Lightweight AI Empire Home-Front Crack summary exposed inside ONI Monthly Intel Dossiers!
static func ai_crack_dossier_summary(state, faction_id: String, intel_error_pct: int) -> Dictionary:
	if state == null or not state.PLAYABLE_FACTIONS.has(faction_id):
		return {"status": "Unknown", "summary": "No domestic intel available.", "cracked_count": 0}
	var df := ensure_empire_factions(state, faction_id)
	var blocs: Dictionary = df["blocs"]
	var cracked := PackedStringArray()
	var strained := PackedStringArray()
	for bk in BLOC_ORDER:
		var bid := str(bk)
		var bd: Dictionary = blocs[bid]
		var loy := float(bd.get("loyalty", 60.0))
		if bool(bd.get("crack_active", false)):
			cracked.append("%s (%s)" % [str(bd["name"]), str(CRACK_EFFECT_LABELS.get(bid, "cracking"))])
		elif loy < 40.0 or float(bd.get("crack_fuse_days", 0.0)) > 0.0:
			strained.append("%s (~%d%%)" % [str(bd["name"]), roundi(loy)])
	if not cracked.is_empty():
		return {
			"status": "Home-Front Crisis",
			"summary": "ACTIVE CRACKS: %s" % "; ".join(cracked),
			"cracked_count": cracked.size(),
		}
	if intel_error_pct > 20 and strained.is_empty():
		return {
			"status": "Cohesive (Low Visibility)",
			"summary": "No major unrest detected (upgrade BuRes Sensors / ONI SIGINT for deeper bloc intel).",
			"cracked_count": 0,
		}
	if not strained.is_empty():
		return {
			"status": "Strained",
			"summary": "Emerging Faction Strain: %s" % ", ".join(strained),
			"cracked_count": 0,
		}
	return {
		"status": "Cohesive",
		"summary": "Domestic blocs stable (raid trade lanes, blockade worlds, or run ONI Pressure to open cracks).",
		"cracked_count": 0,
	}
