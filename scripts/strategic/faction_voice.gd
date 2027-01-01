# Build 416 (Packet 17): Faction Voice & Institutional Localization Helper.
# Pure RefCounted module — zero SceneTree/Control dependencies.
class_name FactionVoice
extends RefCounted

const VOICE_TOKENS := {
	"manticore": {
		"gov_body": "Parliament",
		"intel_agency": "ONI",
		"bureau_ships": "BuShips",
		"bureau_res": "BuRes",
		"bureau_pers": "BuPers",
		"honorific": "Captain",
		"fleet_title": "Royal Manticoran Navy",
		"navy_short": "RMN",
		"monarch_title": "Crown",
	},
	"haven": {
		"gov_body": "Committee of Public Safety",
		"intel_agency": "StateSec",
		"bureau_ships": "BuPlan",
		"bureau_res": "Tech Directorate",
		"bureau_pers": "Personnel Directorate",
		"honorific": "Citizen-Captain",
		"fleet_title": "People's Navy",
		"navy_short": "PN",
		"monarch_title": "Committee",
	},
	"andermani": {
		"gov_body": "Imperial Chancellery",
		"intel_agency": "Imperial Intelligence",
		"bureau_ships": "Kaiserswerft",
		"bureau_res": "Kaiserliche Forschung",
		"bureau_pers": "Grossadmiralität",
		"honorific": "Kapitän",
		"fleet_title": "Imperial Andermani Navy",
		"navy_short": "IAN",
		"monarch_title": "Emperor",
	},
	"silesia": {
		"gov_body": "Confederacy Diet",
		"intel_agency": "Guild Intelligence",
		"bureau_ships": "Syndicate Yards",
		"bureau_res": "Free Guild Tech",
		"bureau_pers": "Captains' Guild",
		"honorific": "Commodore",
		"fleet_title": "Silesian Confederacy Navy",
		"navy_short": "SCN",
		"monarch_title": "High Council",
	},
}


static func tokens_for(faction_id: String) -> Dictionary:
	var fid := faction_id.strip_edges().to_lower()
	if VOICE_TOKENS.has(fid):
		return VOICE_TOKENS[fid] as Dictionary
	return VOICE_TOKENS["manticore"] as Dictionary


static func token(faction_id: String, key: String, fallback: String = "") -> String:
	var td := tokens_for(faction_id)
	if td.has(key):
		return str(td[key])
	return fallback


static func apply(text: String, faction_id: String) -> String:
	if text == "" or not text.contains("{"):
		return text
	var td := tokens_for(faction_id)
	var out := text
	for k in td.keys():
		var ph := "{%s}" % str(k)
		if out.contains(ph):
			out = out.replace(ph, str(td[k]))
	return out


static func localize_prose(text: String, faction_id: String) -> String:
	var out := apply(text, faction_id)
	var fid := faction_id.strip_edges().to_lower()
	if out == "" or fid == "" or fid == "manticore" or not VOICE_TOKENS.has(fid):
		return out
	var td := tokens_for(fid)
	# Order longest phrases first to avoid partial collisions.
	var pairs := [
		["Royal Manticoran Navy", str(td["fleet_title"])],
		["House of Lords", str(td["gov_body"])],
		["Parliament", str(td["gov_body"])],
		["BuShips", str(td["bureau_ships"])],
		["BuRes", str(td["bureau_res"])],
		["BuPers", str(td["bureau_pers"])],
		["ONI", str(td["intel_agency"])],
		["RMN", str(td["navy_short"])],
	]
	for p in pairs:
		var src: String = str(p[0])
		var dst: String = str(p[1])
		if src != dst and out.contains(src):
			out = out.replace(src, dst)
	return out
