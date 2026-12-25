extends RefCounted
# Loaded by playtest.gd with preload("res://scripts/campaign_state.gd"); no class_name on purpose.

# The campaign save: named officers with grades and XP, ship experience, systems waiting for a
# drydock, requisition points and battle count. Stored as JSON in the user folder, next to the
# replay exports.

const SAVE_PATH := "user://honor_fleet_campaign.json"
const CharacterNamesType = preload("res://scripts/combat/character_names.gd")
const ROLES := ["TAC", "EWO", "ATO", "HELM", "ENG", "CREW"]
const GRADE_ORDER := ["POOR", "AVG", "VETERAN", "ELITE"]

# HOUSE: XP needed to move up one grade; a grade drop happens when XP falls below zero.
const XP_PER_GRADE := 100
const XP_BATTLE := 10          # every surviving officer, per battle fought
const XP_VICTORY := 10         # extra for a win
const XP_FUMBLE := -5          # per mistake
const XP_REPEAT_FUMBLE := -15  # extra for each mistake after the first in one battle (demotion pressure)
const XP_DEMOTED_TO := 50      # XP after dropping a grade
const REQ_VICTORY := 10        # requisition points for a win
const REQ_CAPTURE := 5         # extra when the enemy strikes rather than being destroyed
# HOUSE (owner 2026-12-06, Build 83): until the campaign layer exists, every ship is fully repaired
# between battles, destroyed systems included. The drydock list stays in the save for later; set this
# to false to bring the old rule back (destroyed systems wait for the Drydock button).
const FREE_REPAIRS := true

const FIRST_NAMES := ["Alys", "Bryce", "Cyrus", "Delia", "Emrys", "Fenna", "Garrick", "Hollis", "Ines", "Jonah",
	"Kestrel", "Linnea", "Marek", "Nadia", "Orrin", "Petra", "Quill", "Rosalind", "Soren", "Tamsin",
	"Ulric", "Vesna", "Wendell", "Xanthe", "Yusuf", "Zora"]
const LAST_NAMES := ["Abernethy", "Blackwood", "Castellan", "Drummond", "Ellery", "Fairhaven", "Granger",
	"Halloran", "Ingram", "Juniper", "Kendrick", "Lockridge", "Marchetti", "Northcote", "Okafor", "Pell",
	"Quayle", "Ravensworth", "Sandoval", "Thorne", "Underhill", "Vance", "Whitlock", "Yarrow"]

var data: Dictionary = {}


# Reads the save file into this object, or starts a fresh campaign when there is none.
func load_from_disk() -> void:
	data = {}
	if FileAccess.file_exists(SAVE_PATH):
		var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if file != null:
			var parsed = JSON.parse_string(file.get_as_text())
			file.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				data = _sanitize_data(parsed as Dictionary)
	if data.is_empty():
		data = {"battles": 0, "requisition": 0, "ships": {}}


static func _sanitize_data(raw: Dictionary) -> Dictionary:
	var clean_ships: Dictionary = {}
	var raw_ships = raw.get("ships", {})
	if typeof(raw_ships) == TYPE_DICTIONARY:
		var rsd: Dictionary = raw_ships as Dictionary
		for sk_v in rsd.keys():
			var sv = rsd[sk_v]
			if typeof(sv) != TYPE_DICTIONARY:
				continue
			var sd: Dictionary = sv as Dictionary
			var clean_offs: Dictionary = {}
			var raw_offs = sd.get("officers", {})
			if typeof(raw_offs) == TYPE_DICTIONARY:
				var rod: Dictionary = raw_offs as Dictionary
				for rk_v in rod.keys():
					var rv = rod[rk_v]
					if typeof(rv) != TYPE_DICTIONARY:
						continue
					var od: Dictionary = (rv as Dictionary).duplicate(true)
					var g_str: String = str(od.get("grade", "AVG"))
					od["grade"] = g_str if GRADE_ORDER.has(g_str) else "AVG"
					od["xp"] = maxi(0, int(od.get("xp", 0)))
					od["battles"] = clampi(int(od.get("battles", 0)), 0, 100000)
					od["traits"] = (od.get("traits", []) as Array).duplicate(true) if typeof(od.get("traits", [])) == TYPE_ARRAY else []
					clean_offs[str(rk_v)] = od
			var clean_dry: Dictionary = (sd.get("drydock", {}) as Dictionary).duplicate(true) if typeof(sd.get("drydock", {})) == TYPE_DICTIONARY else {}
			var clean_traits: Array = (sd.get("traits", []) as Array).duplicate(true) if typeof(sd.get("traits", [])) == TYPE_ARRAY else []
			clean_ships[str(sk_v)] = {
				"officers": clean_offs,
				"xp": clampi(int(sd.get("xp", 0)), 0, 1000000),
				"battles": clampi(int(sd.get("battles", 0)), 0, 100000),
				"drydock": clean_dry,
				"traits": clean_traits,
			}
	return {
		"battles": clampi(int(raw.get("battles", 0)), 0, 100000),
		"requisition": clampi(int(raw.get("requisition", 0)), 0, 999999),
		"ships": clean_ships,
	}


func save() -> bool:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "  "))
	file.close()
	return true


func reset() -> void:
	data = {"battles": 0, "requisition": 0, "ships": {}}
	save()


func has_ship(key: String) -> bool:
	return data.get("ships", {}).has(key)


func ship(key: String) -> Dictionary:
	if not data.has("ships"):
		data["ships"] = {}
	if not data["ships"].has(key):
		data["ships"][key] = {"officers": {}, "xp": 0, "battles": 0, "drydock": {}, "traits": []}
	return data["ships"][key]


static func random_name(faction_id: String = "") -> String:
	return CharacterNamesType.roll_name(faction_id)


# A fresh officer for a role, with a grade rolled the book's way (passed in by the caller).
static func new_officer(grade: String, faction_id: String = "") -> Dictionary:
	return {"name": random_name(faction_id), "grade": grade, "xp": 0, "battles": 0, "traits": []}


# Adds XP to an officer and moves the grade up or down when it crosses a threshold.
# Returns "promoted", "demoted" or "".
static func add_xp(officer: Dictionary, amount: int) -> String:
	var xp := int(officer.get("xp", 0)) + amount
	var index := GRADE_ORDER.find(str(officer.get("grade", "AVG")))
	if index < 0:
		index = 1
	var change := ""
	while xp >= XP_PER_GRADE and index < GRADE_ORDER.size() - 1:
		xp -= XP_PER_GRADE
		index += 1
		change = "promoted"
	if index == GRADE_ORDER.size() - 1:
		xp = mini(xp, XP_PER_GRADE)
	if xp < 0:
		if index > 0:
			index -= 1
			xp = XP_DEMOTED_TO
			change = "demoted"
		else:
			xp = 0
	officer["xp"] = xp
	officer["grade"] = GRADE_ORDER[index]
	return change
