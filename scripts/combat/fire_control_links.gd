# Build 144: Apollo FTL Fire-Control & Escort/Fleet Missile Control-Link Budgets.
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
class_name FireControlLinks
extends RefCounted

const LINK_SHARE_RANGE_HEX := 45.0        # Standard laser/grav-link sharing radius for escorts & formation mates
const APOLLO_SHARE_RANGE_HEX := 140.0     # Apollo FTL grav-relay sharing radius across the fleet
const APOLLO_COORD_LAG_S := 24.0          # Extended linked-salvo coordination window with Apollo (vs 8.0s light-speed)

const CLASS_BASE_LINKS := {
	"lac": 12,
	"dd": 24,
	"ff": 24,
	"scout": 24,
	"cl": 40,
	"cl_p": 44,
	"ca": 56,
	"bc": 72,
	"bc_p": 80,
	"bb": 96,
	"dn": 104,
	"sd": 120,
	"sd_p": 140,
	"clac": 160,
	"freighter": 12,
	"tender": 12,
	"colony_ship": 8,
	"qship": 28,
}


static func _is_apollo_fitted(ship: Dictionary) -> bool:
	var st_tech: Dictionary = ship.get("strategic_tech", {}) if typeof(ship.get("strategic_tech", {})) == TYPE_DICTIONARY else {}
	if bool(st_tech.get("apollo", false)):
		return true
	if bool(ship.get("apollo_fire_control", false)) or bool((ship.get("data", {}) as Dictionary).get("apollo_fire_control", false)):
		return true
	# In standalone skirmish (no strategic_tech dict), late-war RMN Podnoughts & Minotaur CLACs carry Apollo FTL links.
	if st_tech.is_empty() and ((bool(ship.get("pod_layer", false)) and int(ship.get("pods_max", 0)) >= 20) or bool(ship.get("clac_carrier", false))):
		return true
	return false


static func _apollo_fc_wrecked(ship: Dictionary) -> bool:
	var ds = ship.get("damage_state", null)
	return (ds != null and ds.has_method("fire_control_penalty") and int(ds.fire_control_penalty()) >= 2) or bool(ship.get("bridge_destroyed", false))


static func has_apollo(ship: Dictionary) -> bool:
	if not _is_apollo_fitted(ship):
		return false
	# Build 412 (Packet 13): Mission-Kill Cascade — wrecked fire control/bridge knocks Apollo relay offline.
	if _apollo_fc_wrecked(ship):
		return false
	return true


static func fleet_has_apollo(ships: Array) -> bool:
	for s_item in ships:
		var s: Dictionary = s_item
		if bool(s.get("alive", false)) and has_apollo(s):
			return true
	return false


static func ship_link_capacity(ship: Dictionary) -> int:
	if not bool(ship.get("alive", true)):
		return 0
	var sdata: Dictionary = ship.get("data", {}) if typeof(ship.get("data", {})) == TYPE_DICTIONARY else {}
	var base := int(ship.get("control_links", sdata.get("control_links", 0)))
	if base <= 0:
		var htype := str(ship.get("hull_type", ship.get("class_type", sdata.get("type", "")))).to_lower().strip_edges()
		if htype == "sd(p)":
			htype = "sd_p"
		elif htype == "bc(p)":
			htype = "bc_p"
		elif htype == "cl(p)":
			htype = "cl_p"
		if bool(ship.get("is_lac_squadron", false)) or bool(sdata.get("is_lac_squadron", false)) or htype == "lac":
			base = int(CLASS_BASE_LINKS["lac"])
		elif bool(ship.get("clac_carrier", false)) or bool(sdata.get("clac_carrier", false)) or htype == "clac":
			base = int(CLASS_BASE_LINKS["clac"])
		elif CLASS_BASE_LINKS.has(htype):
			base = int(CLASS_BASE_LINKS[htype])
		else:
			var tons := int(ship.get("tonnage", sdata.get("mass_tons", 0)))
			if bool(ship.get("pod_layer", false)) and int(ship.get("pods_max", 0)) >= 20:
				base = 140
			elif tons >= 6000000:
				base = 120
			elif tons >= 2500000:
				base = 96
			elif tons >= 800000:
				base = 72
			elif tons >= 350000:
				base = 56
			elif tons >= 150000:
				base = 40
			else:
				base = 24
	# TAC officer grade modifies fire-control channel discipline
	var tac_grade := ""
	var crew_d: Dictionary = ship.get("crew", {}) if typeof(ship.get("crew", {})) == TYPE_DICTIONARY else {}
	if not crew_d.is_empty():
		var tac_v = crew_d.get("TAC", {})
		if typeof(tac_v) == TYPE_DICTIONARY:
			tac_grade = str((tac_v as Dictionary).get("grade", ""))
	var mult := 1.0
	if tac_grade == "ELITE":
		mult *= 1.30
	elif tac_grade == "VETERAN":
		mult *= 1.15
	elif tac_grade == "POOR":
		mult *= 0.80
	# Build 145: LAC squadrons scale own link capacity proportionally with surviving craft (1..6)
	if bool(ship.get("is_lac_squadron", false)) or bool(sdata.get("is_lac_squadron", false)):
		var c_max := maxi(1, int(ship.get("craft_max", sdata.get("craft_max", 6))))
		var c_alive := clampi(int(ship.get("craft_alive", c_max)), 0, c_max)
		mult *= float(c_alive) / float(c_max)
	# Apollo FTL grav-relay drones expand active guidance capacity by +75%
	if has_apollo(ship):
		mult *= 1.75
	# Hull/bridge impairment reduces link bandwidth cleanly (floor 40%)
	var dmg_pen := 0
	if ship.has("damage_state") and ship["damage_state"] != null and ship["damage_state"].has_method("fire_control_penalty"):
		dmg_pen = maxi(0, int(ship["damage_state"].fire_control_penalty()))
	if dmg_pen > 0:
		mult *= maxf(0.40, 1.0 - 0.15 * float(dmg_pen))
	return maxi(4, roundi(float(base) * mult))


static func active_missiles_for_side(missiles: Array, side: String) -> int:
	var total := 0
	for m_item in missiles:
		var m: Dictionary = m_item
		if str(m.get("side", "")) == side and int(m.get("n", 0)) > 0:
			total += int(m.get("n", 0))
	return total


static func pooled_link_budget(anchor: Dictionary, all_friendly_ships: Array, missiles: Array) -> Dictionary:
	var side := str(anchor.get("side", "friendly"))
	var own_cap := ship_link_capacity(anchor)
	var apollo_on := has_apollo(anchor)
	var share_r := APOLLO_SHARE_RANGE_HEX if apollo_on else LINK_SHARE_RANGE_HEX
	var anchor_pos := Vector2(anchor.get("pos", Vector2.ZERO))
	var pool_cap := 0
	var contributors := 0
	for s_item in all_friendly_ships:
		var s: Dictionary = s_item
		if not bool(s.get("alive", false)):
			continue
		if str(s.get("id", "")) == str(anchor.get("id", "")) or Vector2(s.get("pos", Vector2.ZERO)).distance_to(anchor_pos) <= share_r:
			pool_cap += ship_link_capacity(s)
			contributors += 1
			if has_apollo(s):
				apollo_on = true
	var used := active_missiles_for_side(missiles, side)
	var free := maxi(0, pool_cap - used)
	return {
		"own_cap": own_cap,
		"pool_cap": maxi(own_cap, pool_cap),
		"used": used,
		"free": free,
		"contributors": contributors,
		"apollo": apollo_on,
	}


# MQL modifier (remember SITS: lower MQL is better accuracy!).
# - Apollo FTL Grav-Relay removes long-range light-speed telemetry lag: -2 MQL at 60-139 hx, -3 MQL at 140+ hx.
# - Over-budget missile saturation degrades guidance: +1 MQL when 100-150% saturated, +2 at 150-220%, +3 above 220%.
static func mql_modifier(shooter: Dictionary, all_friendly_ships: Array, missiles: Array, range_hex: int, launching_count: int = 0) -> Dictionary:
	var budget := pooled_link_budget(shooter, all_friendly_ships, missiles)
	var apollo_bonus := 0
	var apollo_collapse_penalty := 0
	if bool(budget["apollo"]):
		if range_hex >= 140:
			apollo_bonus = -3
		elif range_hex >= 60:
			apollo_bonus = -2
		else:
			apollo_bonus = -1
	elif _is_apollo_fitted(shooter) and _apollo_fc_wrecked(shooter):
		# Build 412 (Packet 13): Wrecking an Apollo ship's FC collapses its pooled link budget (+3 MQL).
		apollo_collapse_penalty = 3
	var sat_penalty := 0
	var pool_cap := maxi(1, int(budget["pool_cap"]))
	var projected := int(budget["used"]) + maxi(0, launching_count)
	if projected > pool_cap:
		var ratio := float(projected) / float(pool_cap)
		if ratio > 2.2:
			sat_penalty = 3
		elif ratio > 1.5:
			sat_penalty = 2
		else:
			sat_penalty = 1
	return {
		"total_mod": apollo_bonus + sat_penalty + apollo_collapse_penalty,
		"apollo_bonus": apollo_bonus,
		"apollo_collapse_penalty": apollo_collapse_penalty,
		"sat_penalty": sat_penalty,
		"budget": budget,
	}
