# Build 193: Pre-Battle ONI Intel Dossiers (Strategic -> Tactical Handoff).
# Pure RefCounted simulation module — zero SceneTree/Control dependencies.
# Synthesizes enemy CO dossiers, Nemesis recognition, estimated OOB/odds, special threat flags,
# and realistic Fog of War redaction/noise driven by ONI SIGINT, BuRes Sensors, Traffic Intercepts,
# system sensor nets, and active reconnaissance sweeps.
class_name BattleDossier
extends RefCounted

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const OniSystemType = preload("res://scripts/strategic/oni_system.gd")
const FogOfWarType = preload("res://scripts/strategic/fog_of_war.gd")
const SensorNetSystemType = preload("res://scripts/strategic/sensor_net_system.gd")
const PatrolOpsType = preload("res://scripts/strategic/patrol_ops.gd")
const SpotlightChronicleType = preload("res://scripts/strategic/spotlight_chronicle.gd")
const BuPersType = preload("res://scripts/strategic/bupers_system.gd")
const OfficerPersonalityType = preload("res://scripts/combat/officer_personality.gd")
const CharacterNamesType = preload("res://scripts/combat/character_names.gd")
const ShipDesignerType = preload("res://scripts/strategic/ship_designer.gd")

const MAX_ENEMY_ROWS := 5
const MAX_THREAT_CHIPS := 4


static func _admiral_rank_score(adm: Dictionary) -> int:
	if adm.is_empty():
		return -1
	var rank_w: int = int({"CDRE": 1, "RADM": 2, "VADM": 3, "ADM": 4, "FADM": 5}.get(str(adm.get("rank", "RADM")).to_upper(), 2))
	var grade_w: int = int({"POOR": 0, "AVG": 1, "VETERAN": 2, "ELITE": 3}.get(str(adm.get("grade", "VETERAN")).to_upper(), 2))
	return rank_w * 10 + grade_w


static func _coarse_hull_role(state, cid: String) -> String:
	var frame: String = ShipDesignerType.hull_frame_of(cid, state.custom_designs)
	match frame:
		"lac", "clac":
			return "CLAC / LAC Carrier Wedge" if frame == "clac" else "LAC Striker Wedge"
		"dd", "ff":
			return "Destroyer / Escort Wedge"
		"cl":
			return "Light Cruiser Wedge"
		"ca":
			return "Heavy Cruiser Wedge"
		"bc":
			return "Battlecruiser Wedge"
		"bb", "sd", "dn":
			return "Capital Waller Wedge"
		_:
			if StrategicStateType.is_qship_class(cid):
				return "Commercial / Q-Ship Signature"
			var lbl: String = state.class_label_for(cid)
			if lbl.contains("Base") or lbl.contains("Station"):
				return "Fortified Orbital Station"
			if lbl.contains("Freighter") or lbl.contains("Transport"):
				return "Merchant Freighter"
			return "Unclassified Warship Wedge"


static func _make_drng(state, enc: Dictionary) -> RandomNumberGenerator:
	var drng := RandomNumberGenerator.new()
	var day_bucket: int = int(floor(float(state.day_float) / 3.0))
	var seed_str: String = "%d|%s|%s|%s|%s" % [
		day_bucket,
		str(enc.get("system_id", "")),
		str(enc.get("hostile_faction", "")),
		str(enc.get("hostile_fleet_id", "")),
		str(enc.get("encounter_kind", "fleet")),
	]
	drng.seed = absi(seed_str.hash()) + 19307
	return drng


static func _find_active_nemesis(state, hostile_faction: String) -> Dictionary:
	if state == null:
		return {}
	var ch: Dictionary = SpotlightChronicleType.ensure_chronicle(state)
	var nems: Array = ch.get("nemeses", []) as Array
	for n_item in nems:
		if typeof(n_item) != TYPE_DICTIONARY:
			continue
		var nem: Dictionary = n_item
		if str(nem.get("status", "active")) == "active" and str(nem.get("faction", "")) == hostile_faction:
			return nem
	return {}


static func _collect_hostile_truth(state, enc: Dictionary) -> Dictionary:
	var enc_kind: String = str(enc.get("encounter_kind", "fleet"))
	var h_fac: String = str(enc.get("hostile_faction", "pirates"))
	var hf_ids: Array = state._encounter_fleet_ids(enc, "hostile_fleet_ids", "hostile_fleet_id")
	var ships_truth: Array = []
	var h_names: PackedStringArray = PackedStringArray()
	var best_adm: Dictionary = {}
	var any_skirt: bool = false
	var any_disguised_q: bool = false
	var has_pod_waller: bool = false
	var has_clac: bool = false
	var has_fort: bool = (enc_kind == "pirate_base")
	var has_qship: bool = false
	var damaged_cnt: int = 0
	var low_ammo_cnt: int = 0
	var heaviest_pow: float = -1.0
	var heaviest_cap: Dictionary = {}
	var heaviest_ship_name: String = ""

	if enc_kind == "convoy_ambush" and str(enc.get("convoy_side", "hostile")) == "hostile":
		h_names.append(str(enc.get("convoy_name", "Supply Convoy")))
		for csh_raw in (enc.get("convoy_ships", []) as Array):
			if typeof(csh_raw) != TYPE_DICTIONARY:
				continue
			var csh: Dictionary = csh_raw
			var cid: String = str(csh.get("class_id", "starhauler"))
			ships_truth.append({
				"ship": csh,
				"class_id": cid,
				"class_label": state.class_label_for(cid),
				"is_garrison": false,
				"is_convoy": true,
				"disguised": false,
			})
	elif enc_kind == "pirate_base":
		h_names.append("Pirate Base Garrison")
		for bsh_raw in (enc.get("base_ships", []) as Array):
			if typeof(bsh_raw) != TYPE_DICTIONARY:
				continue
			var bsh: Dictionary = bsh_raw
			var cid_b: String = str(bsh.get("class_id", "schronienie"))
			if cid_b == "schronienie":
				has_fort = true
			ships_truth.append({
				"ship": bsh,
				"class_id": cid_b,
				"class_label": state.class_label_for(cid_b),
				"is_garrison": true,
				"is_convoy": false,
				"disguised": false,
			})
	elif enc_kind == "flashpoint":
		h_names.append(str(enc.get("flashpoint_hostile_label", "Hostile Detachment")))
		for fsh_raw in (enc.get("flashpoint_hostile_ships", []) as Array):
			if typeof(fsh_raw) != TYPE_DICTIONARY:
				continue
			var fsh: Dictionary = fsh_raw
			var cid_f: String = str(fsh.get("class_id", "falcon"))
			ships_truth.append({
				"ship": fsh,
				"class_id": cid_f,
				"class_label": state.class_label_for(cid_f),
				"is_garrison": false,
				"is_convoy": false,
				"disguised": false,
			})

	for fid_raw in hf_ids:
		var hf: Dictionary = state.fleets.get(str(fid_raw), {})
		if hf.is_empty():
			continue
		h_names.append(str(hf.get("name", "Hostile Task Force")))
		if str(hf.get("raider_mode", "")) == "skirt":
			any_skirt = true
		var flt_disguised: bool = bool(hf.get("qship_disguised", false))
		if flt_disguised:
			any_disguised_q = true
		var raw_adm: Variant = hf.get("admiral", {})
		if typeof(raw_adm) == TYPE_DICTIONARY and not (raw_adm as Dictionary).is_empty():
			var h_adm: Dictionary = raw_adm as Dictionary
			if _admiral_rank_score(h_adm) > _admiral_rank_score(best_adm):
				best_adm = h_adm
		for sh_raw in (hf.get("ships", []) as Array):
			if typeof(sh_raw) != TYPE_DICTIONARY:
				continue
			var sh: Dictionary = sh_raw
			var cid: String = str(sh.get("class_id", "falcon"))
			var is_q: bool = StrategicStateType.is_qship_class(cid) or bool(sh.get("q_ship", false))
			if is_q:
				has_qship = true
			var c_frame: String = ShipDesignerType.hull_frame_of(cid, state.custom_designs)
			if cid in ["astra", "reliant", "mars_b", "mendelssohn", "silesia"] or c_frame in ["bb", "sd", "dn"]:
				has_pod_waller = true
			if cid == "minotaur_clac" or c_frame == "clac":
				has_clac = true
			if float(sh.get("hull_pct", 100.0)) < 85.0:
				damaged_cnt += 1
			if float(sh.get("mag_pct", 100.0)) < 65.0:
				low_ammo_cnt += 1
			var spow: float = float(StrategicStateType.CLASS_POWER.get(cid, 28.0))
			var cap_raw: Variant = sh.get("captain", {})
			if spow > heaviest_pow and typeof(cap_raw) == TYPE_DICTIONARY and not (cap_raw as Dictionary).is_empty():
				heaviest_pow = spow
				heaviest_cap = cap_raw as Dictionary
				heaviest_ship_name = str(sh.get("name", ""))
			ships_truth.append({
				"ship": sh,
				"class_id": cid,
				"class_label": state.class_label_for(cid),
				"is_garrison": false,
				"is_convoy": false,
				"disguised": flt_disguised and is_q,
			})

	var nem: Dictionary = _find_active_nemesis(state, h_fac)
	var cmd_kind: String = "co"
	var true_cmd: Dictionary = {}
	if not best_adm.is_empty():
		cmd_kind = "admiral"
		true_cmd = {
			"name": str(best_adm.get("name", "Fleet Commander")),
			"rank_title": "%s (%s)" % [str(best_adm.get("rank", "RADM")), str(best_adm.get("grade", "VETERAN"))],
			"portrait_id": str(best_adm.get("portrait_id", "")),
			"scarred": bool(best_adm.get("scarred", false)),
			"is_spotlight": bool(best_adm.get("is_spotlight", false)),
			"faction_id": h_fac,
			"personality": str(best_adm.get("personality", "steady")),
			"doctrine_label": str(best_adm.get("doctrine_label", "Wall of Battle")),
			"battles": int(best_adm.get("battles", 0)),
			"battle_record": (best_adm.get("battle_record", []) as Array).duplicate(true) if typeof(best_adm.get("battle_record", [])) == TYPE_ARRAY else [],
			"tagline": str(nem.get("tagline", "")) if not nem.is_empty() else "",
			"is_nemesis": not nem.is_empty(),
			"ship_name": heaviest_ship_name,
		}
	elif not nem.is_empty():
		cmd_kind = "nemesis"
		var enc_n: int = int(nem.get("encounters", 0))
		var w_n: int = int(nem.get("wins_against_player", 0))
		var l_n: int = int(nem.get("losses_to_player", 0))
		true_cmd = {
			"name": str(nem.get("name", "Corsair Commander")),
			"rank_title": str(nem.get("title", "Nemesis Commander")),
			"portrait_id": str(nem.get("portrait_id", "")),
			"scarred": int(nem.get("notoriety", 1)) >= 3,
			"is_spotlight": true,
			"faction_id": h_fac,
			"personality": "hardline" if h_fac == "haven" else ("glory" if h_fac == "pirates" else "steady"),
			"doctrine_label": str(nem.get("title", "Raider Doctrine")),
			"battles": enc_n,
			"battle_record": [],
			"tagline": str(nem.get("tagline", "")),
			"nemesis_summary": "%d prior clashes (%dW / %dL vs us)" % [enc_n, w_n, l_n] if enc_n > 0 else "Active Priority Target on ONI Watchlist",
			"is_nemesis": true,
			"ship_name": heaviest_ship_name,
		}
	elif not heaviest_cap.is_empty():
		cmd_kind = "co"
		var c_grade: String = str(heaviest_cap.get("grade", "AVG"))
		true_cmd = {
			"name": str(heaviest_cap.get("name", "Task Force CO")),
			"rank_title": "Senior Captain (%s)" % c_grade,
			"portrait_id": str(heaviest_cap.get("portrait_id", "")),
			"scarred": bool(heaviest_cap.get("scarred", false)),
			"is_spotlight": bool(heaviest_cap.get("is_spotlight", false)),
			"faction_id": h_fac,
			"personality": str(heaviest_cap.get("personality", "steady")),
			"doctrine_label": "%s Squadron Command" % str((StrategicStateType.FACTION_DEFS.get(h_fac, {}) as Dictionary).get("short", h_fac.to_upper())),
			"battles": int(heaviest_cap.get("battles", 0)),
			"battle_record": (heaviest_cap.get("battle_record", []) as Array).duplicate(true) if typeof(heaviest_cap.get("battle_record", [])) == TYPE_ARRAY else [],
			"tagline": "Commanding %s" % heaviest_ship_name if heaviest_ship_name != "" else "",
			"is_nemesis": false,
			"ship_name": heaviest_ship_name,
		}
	else:
		cmd_kind = "none"
		true_cmd = {
			"name": "Garrison Commander" if enc_kind == "pirate_base" else "Enemy Squadron CO",
			"rank_title": "Detached Command",
			"portrait_id": "",
			"scarred": false,
			"is_spotlight": false,
			"faction_id": h_fac,
			"personality": "steady",
			"doctrine_label": "Standard Doctrine",
			"battles": 0,
			"battle_record": [],
			"tagline": "",
			"is_nemesis": false,
			"ship_name": "",
		}

	return {
		"ships": ships_truth,
		"fleet_names": h_names,
		"cmd_kind": cmd_kind,
		"commander": true_cmd,
		"any_skirt": any_skirt,
		"any_disguised_q": any_disguised_q,
		"has_pod_waller": has_pod_waller,
		"has_clac": has_clac,
		"has_fort": has_fort,
		"has_qship": has_qship,
		"damaged_cnt": damaged_cnt,
		"low_ammo_cnt": low_ammo_cnt,
		"has_nemesis": not nem.is_empty(),
	}


static func _compute_intel_score(state, enc: Dictionary, truth: Dictionary) -> Dictionary:
	var pf: String = str(state.player_faction)
	var sys_id: String = str(enc.get("system_id", ""))
	var h_fac: String = str(enc.get("hostile_faction", "pirates"))
	var enc_kind: String = str(enc.get("encounter_kind", "fleet"))
	var sys_d: Dictionary = state.systems.get(sys_id, {})
	var is_ambushed: bool = bool(enc.get("caught_off_guard", false)) or (bool(enc.get("convoy_ambush", false)) and str(enc.get("convoy_side", "")) == "friendly")
	var score: int = 4 if is_ambushed else 14
	var sources: Array = []

	var sig_lv: int = OniSystemType.capability_level(state, "sigint")
	if sig_lv > 0:
		var sig_pts: int = 14 * sig_lv
		score += sig_pts
		sources.append("ONI SIGINT Lv %d (+%d)" % [sig_lv, sig_pts])

	var sens_lv: int = OniSystemType.sensors_level(state, pf)
	if sens_lv > 0:
		var sens_pts: int = 7 * sens_lv
		score += sens_pts
		sources.append("BuRes Sensors Lv %d (+%d)" % [sens_lv, sens_pts])

	if FogOfWarType.has_active_intercept(state, pf, sys_id, h_fac):
		score += 32
		sources.append("Traffic Intercept (+32)")

	if OniSystemType.has_recon_beacon(state, pf, sys_id):
		score += 20
		sources.append("ONI Recon Beacon (+20)")

	var net_tier: int = int(sys_d.get("sensor_net_tier", 0))
	if str(sys_d.get("owner", "")) == pf and SensorNetSystemType.effective_sat_count(sys_d) > 0 and not SensorNetSystemType.is_system_fouled_for(sys_d, h_fac):
		var net_pts: int = 14 + 4 * maxi(0, net_tier - 1)
		score += net_pts
		sources.append("System Sensor Net (+%d)" % net_pts)

	var pf_ids: Array = state._encounter_fleet_ids(enc, "player_fleet_ids", "player_fleet_id")
	var has_sweep: bool = false
	var has_patrol: bool = false
	var has_flag_sens: bool = false
	for fid_raw in pf_ids:
		var pfd: Dictionary = state.fleets.get(str(fid_raw), {})
		if pfd.is_empty():
			continue
		if PatrolOpsType.is_actively_sweeping_system(pfd, sys_id):
			has_sweep = true
		elif PatrolOpsType.is_patrolling(pfd):
			has_patrol = true
		var adm_b: Dictionary = BuPersType.admiral_bonuses_for_fleet(pfd)
		if float(adm_b.get("sensor_mult", 1.0)) > 1.01:
			has_flag_sens = true

	if has_sweep:
		score += 20
		sources.append("Active Sweep Recon (+20)")
	elif has_patrol:
		score += 8
		sources.append("Patrol Picket (+8)")
	if has_flag_sens:
		score += 10
		sources.append("Flag Sensor Staff (+10)")

	if enc_kind == "pirate_base" and bool(sys_d.get("den_discovered", false)):
		score += 15
		sources.append("Base Recon File (+15)")

	if is_ambushed:
		score -= 16
		sources.append("Ambushed / Blind Contact (-16)")
	if bool(truth.get("any_skirt", false)) or bool(truth.get("any_disguised_q", false)):
		score -= 18
		sources.append("Stealth / Disguised Profile (-18)")
	if h_fac == "pirates":
		score -= 10
		sources.append("Corsair Forged IFF (-10)")

	var final_score: int = clampi(score, 0, 100)
	var tier_id: String = "blackout"
	var tier_rank: int = 0
	var tier_label: String = "BLACKOUT"
	var error_pct: int = 48
	var tier_color: Color = Color(1.0, 0.42, 0.38)
	if final_score >= 72:
		tier_id = "confirmed"
		tier_rank = 3
		tier_label = "CONFIRMED"
		error_pct = 6
		tier_color = Color(0.36, 0.96, 0.64)
	elif final_score >= 46:
		tier_id = "partial"
		tier_rank = 2
		tier_label = "PARTIAL"
		error_pct = 18
		tier_color = Color(0.38, 0.88, 1.0)
	elif final_score >= 22:
		tier_id = "fragmentary"
		tier_rank = 1
		tier_label = "FRAGMENTARY"
		error_pct = 34
		tier_color = Color(1.0, 0.76, 0.34)

	return {
		"score": final_score,
		"tier_id": tier_id,
		"tier_rank": tier_rank,
		"tier_label": tier_label,
		"error_pct": error_pct,
		"tier_color": tier_color,
		"sources": sources,
	}


static func _build_commander_brief(state, truth: Dictionary, intel: Dictionary, drng: RandomNumberGenerator) -> Dictionary:
	var tier_rank: int = int(intel["tier_rank"])
	var tier_color: Color = intel["tier_color"] as Color
	var h_fac: String = str((truth["commander"] as Dictionary).get("faction_id", "pirates"))
	var tc: Dictionary = truth["commander"] as Dictionary
	var pers_id: String = str(tc.get("personality", "steady"))
	var pers_label: String = OfficerPersonalityType.display_name(pers_id)
	var doc_label: String = str(tc.get("doctrine_label", "Standard Doctrine"))
	var bat_cnt: int = int(tc.get("battles", 0))
	var cmd_kind: String = str(truth.get("cmd_kind", "co"))

	var hover_d: Dictionary = {
		"title": str(tc.get("name", "Enemy Commander")),
		"subtitle": "%s · %s" % [str(tc.get("rank_title", "CO")), doc_label],
		"meta": "Temperament: %s · %d logged actions" % [pers_label, bat_cnt],
		"stats": [
			{"text": str(tc.get("tagline", "")) if str(tc.get("tagline", "")) != "" else str(tc.get("nemesis_summary", "Active hostile command dossier.")), "color": Color(0.84, 0.92, 0.98)},
		],
		"battle_record": (tc.get("battle_record", []) as Array).duplicate(true),
		"show_battle_record": bat_cnt > 0 or not (tc.get("battle_record", []) as Array).is_empty(),
		"battles_total": bat_cnt,
	}

	if tier_rank >= 3:
		var rec_line: String = str(tc.get("nemesis_summary", ""))
		if rec_line == "" and str(tc.get("tagline", "")) != "":
			rec_line = str(tc.get("tagline", ""))
		elif rec_line == "" and bat_cnt > 0:
			rec_line = "%d logged fleet actions on ONI watchfile." % bat_cnt
		elif rec_line == "":
			rec_line = "Verified ONI identification and tactical profile."
		var rib: String = "NEMESIS" if bool(tc.get("is_nemesis", false)) else ("FLAG" if cmd_kind == "admiral" else "CO")
		return {
			"known": true,
			"verified": true,
			"name": str(tc.get("name", "Enemy Commander")),
			"rank_title": str(tc.get("rank_title", "CO")),
			"portrait_id": str(tc.get("portrait_id", "")),
			"scarred": bool(tc.get("scarred", false)),
			"is_spotlight": bool(tc.get("is_spotlight", false)),
			"faction_id": h_fac,
			"trait_line": "Doctrine: %s · Temperament: %s" % [doc_label, pers_label],
			"note": rec_line,
			"ribbon": rib,
			"hover_dossier": hover_d,
			"border_color": tier_color,
		}

	if tier_rank == 2:
		var id_hit: bool = bool(tc.get("is_nemesis", false)) or cmd_kind == "admiral" or drng.randf() < 0.72
		if id_hit:
			var show_pers: bool = drng.randf() < 0.5
			var trait_txt: String = ("Temperament: %s · Doctrine: [UNCONFIRMED]" % pers_label) if show_pers else ("Doctrine: %s · Temperament: [UNCONFIRMED]" % doc_label)
			var p_hover: Dictionary = hover_d.duplicate(true)
			p_hover["meta"] = "Partial ONI Dossier — Unverified fields withheld"
			return {
				"known": true,
				"verified": false,
				"name": str(tc.get("name", "Enemy Commander")),
				"rank_title": str(tc.get("rank_title", "CO")),
				"portrait_id": str(tc.get("portrait_id", "")),
				"scarred": bool(tc.get("scarred", false)),
				"is_spotlight": bool(tc.get("is_spotlight", false)),
				"faction_id": h_fac,
				"trait_line": trait_txt,
				"note": "Partial ONI match — secondary behavioral profile unconfirmed.",
				"ribbon": "PARTIAL",
				"hover_dossier": p_hover,
				"border_color": tier_color,
			}
		return {
			"known": false,
			"verified": false,
			"name": "UNIDENTIFIED COMMANDER",
			"rank_title": "[ONI OFFICER MATCH INCOMPLETE]",
			"portrait_id": "",
			"scarred": false,
			"is_spotlight": false,
			"faction_id": h_fac,
			"trait_line": "Doctrine: %s · Temperament: [REDACTED]" % doc_label,
			"note": "Insufficient SIGINT to isolate opposing flagship commander.",
			"ribbon": "REDACTED",
			"hover_dossier": {},
			"border_color": tier_color,
		}

	if tier_rank == 1:
		var has_rumor: bool = drng.randf() < 0.42
		if has_rumor:
			var is_true_name: bool = drng.randf() < 0.50
			var rumor_name: String = str(tc.get("name", "Commander")) if is_true_name else CharacterNamesType.roll_name(h_fac, drng)
			var rumor_pers: String = OfficerPersonalityType.display_name(str(OfficerPersonalityType.ORDER[int(drng.randi_range(0, OfficerPersonalityType.ORDER.size() - 1))]))
			return {
				"known": false,
				"verified": false,
				"name": "RUMOR: %s" % rumor_name,
				"rank_title": "[UNVERIFIED COMMS INTERCEPT]",
				"portrait_id": "",
				"scarred": false,
				"is_spotlight": false,
				"faction_id": h_fac,
				"trait_line": "Unconfirmed Temperament: %s?" % rumor_pers,
				"note": "UNVERIFIED SIGINT — intercepted callsign may be spoofed or outdated.",
				"ribbon": "UNVERIFIED",
				"hover_dossier": {},
				"border_color": tier_color,
			}
		return {
			"known": false,
			"verified": false,
			"name": "UNKNOWN COMMANDER",
			"rank_title": "[NO ONI COMMANDER FILE]",
			"portrait_id": "",
			"scarred": false,
			"is_spotlight": false,
			"faction_id": h_fac,
			"trait_line": "Doctrine: [REDACTED] · Temperament: [REDACTED]",
			"note": "Fragmentary passive telemetry only — command roster unreadable.",
			"ribbon": "REDACTED",
			"hover_dossier": {},
			"border_color": tier_color,
		}

	return {
		"known": false,
		"verified": false,
		"name": "UNKNOWN COMMANDER",
		"rank_title": "[BLACKOUT — NO ONI FILE]",
		"portrait_id": "",
		"scarred": false,
		"is_spotlight": false,
		"faction_id": h_fac,
		"trait_line": "Doctrine: [BLACKOUT] · Temperament: [BLACKOUT]",
		"note": "ONI has zero confirmed files on enemy command staff in this sector.",
		"ribbon": "BLACKOUT",
		"hover_dossier": {},
		"border_color": tier_color,
	}


static func _build_threat_chips(enc: Dictionary, truth: Dictionary, intel: Dictionary) -> Array:
	var chips: Array = []
	var tier_rank: int = int(intel["tier_rank"])
	var enc_kind: String = str(enc.get("encounter_kind", "fleet"))
	var hp: float = float(enc.get("hostile_power", 1.0))

	if tier_rank >= 3:
		if bool(truth.get("has_qship", false)):
			chips.append({"label": "Q-SHIP UNMASKED", "color": Color(1.0, 0.56, 0.34), "tip": "Masked auxiliary warship with concealed heavy missile batteries."})
		if bool(truth.get("has_pod_waller", false)):
			chips.append({"label": "WALLER / PODS", "color": Color(1.0, 0.44, 0.40), "tip": "Heavy capital ship or pod-layer detected."})
		if bool(truth.get("has_clac", false)):
			chips.append({"label": "CLAC CARRIER", "color": Color(0.98, 0.72, 0.32), "tip": "LAC carrier capable of fielding strikecraft squadrons."})
		if bool(truth.get("has_fort", false)):
			chips.append({"label": "ORBITAL FORT", "color": Color(1.0, 0.42, 0.88), "tip": "Heavily armed fixed orbital fortress."})
		if bool(truth.get("has_nemesis", false)):
			chips.append({"label": "NEMESIS ACTIVE", "color": Color(1.0, 0.82, 0.34), "tip": "Notorious enemy commander tracked on ONI watchlist."})
		if int(truth.get("damaged_cnt", 0)) > 0 or int(truth.get("low_ammo_cnt", 0)) > 0:
			chips.append({"label": "DEGRADED READY", "color": Color(0.45, 1.0, 0.72), "tip": "Sensors detect battle damage or depleted enemy magazines."})
	elif tier_rank == 2:
		if bool(truth.get("any_disguised_q", false)):
			chips.append({"label": "MERCHANT IFF?", "color": Color(0.95, 0.80, 0.42), "tip": "Hostile signature mimics commercial freighter IFF — exercise caution."})
		if bool(truth.get("has_pod_waller", false)):
			chips.append({"label": "HEAVY CAPITAL", "color": Color(1.0, 0.52, 0.42), "tip": "Large gravitic wedge indicates battleship or dreadnought tonnage."})
		if bool(truth.get("has_clac", false)):
			chips.append({"label": "CARRIER SIG", "color": Color(0.98, 0.72, 0.32), "tip": "Probable LAC carrier bay signature."})
		if bool(truth.get("has_fort", false)):
			chips.append({"label": "FORTIFIED BASE", "color": Color(1.0, 0.42, 0.88), "tip": "Fixed station defenses present."})
		if int(truth.get("damaged_cnt", 0)) > 0:
			chips.append({"label": "HULLS DAMAGED", "color": Color(0.45, 1.0, 0.72), "tip": "Some hostile hulls show pre-battle damage."})
	elif tier_rank == 1:
		if enc_kind == "pirate_base" or bool(truth.get("has_fort", false)):
			chips.append({"label": "BASE FORTIFICATION", "color": Color(1.0, 0.42, 0.88), "tip": "Orbital station defenses expected."})
		elif hp >= 140.0:
			chips.append({"label": "HEAVY WEDGES", "color": Color(1.0, 0.62, 0.36), "tip": "Strong gravitic emissions suggest major tonnage."})
		chips.append({"label": "INTEL UNRELIABLE", "color": Color(1.0, 0.76, 0.34), "tip": "Low ONI intel — class IDs & counts are rough estimates."})
	else:
		if enc_kind == "pirate_base":
			chips.append({"label": "FORTIFIED BASE", "color": Color(1.0, 0.42, 0.88), "tip": "Attacking fixed pirate base defenses."})
		chips.append({"label": "INTEL BLACKOUT", "color": Color(1.0, 0.42, 0.38), "tip": "No actionable ONI file before engagement."})

	if chips.size() > MAX_THREAT_CHIPS:
		chips.resize(MAX_THREAT_CHIPS)
	return chips


static func _build_enemy_rows(state, enc: Dictionary, truth: Dictionary, intel: Dictionary, drng: RandomNumberGenerator) -> Dictionary:
	var tier_rank: int = int(intel["tier_rank"])
	var ships_t: Array = truth["ships"] as Array
	var h_fac: String = str(enc.get("hostile_faction", "pirates"))
	var enc_kind: String = str(enc.get("encounter_kind", "fleet"))
	var rows: Array = []
	var overflow: int = 0

	if tier_rank >= 3:
		for i in range(ships_t.size()):
			if i >= MAX_ENEMY_ROWS:
				overflow = ships_t.size() - MAX_ENEMY_ROWS
				break
			var item: Dictionary = ships_t[i] as Dictionary
			var sh: Dictionary = item["ship"] as Dictionary
			var is_gar: bool = bool(item["is_garrison"])
			var is_conv: bool = bool(item["is_convoy"])
			var cap: Dictionary = sh.get("captain", {}) if typeof(sh.get("captain", {})) == TYPE_DICTIONARY else {}
			var co_str: String = "[Base Garrison]" if is_gar else ("[Merchant Master]" if is_conv else str(cap.get("name", "Standard CO")))
			if not is_gar and not is_conv and not cap.is_empty():
				var plbl: String = OfficerPersonalityType.display_name(str(cap.get("personality", "steady")))
				co_str = "%s · %s" % [str(cap.get("name", "CO")), plbl]
			var hp_pct: int = roundi(float(sh.get("hull_pct", 100.0)))
			var mag_pct: int = roundi(float(sh.get("mag_pct", 100.0)))
			var st_str: String = "%d%% hull" % hp_pct
			if mag_pct < 65:
				st_str += " · low msl"
			rows.append({
				"ship_text": "%s (%s)" % [str(sh.get("name", "Contact")), str(item["class_label"])],
				"co_text": co_str,
				"status_text": st_str,
				"tint": Color(1.0, 0.72, 0.66) if not is_conv else Color(1.0, 0.86, 0.45),
			})
		return {"rows": rows, "overflow": overflow}

	if tier_rank == 2:
		for i in range(ships_t.size()):
			if i >= MAX_ENEMY_ROWS:
				overflow = ships_t.size() - MAX_ENEMY_ROWS
				break
			var item2: Dictionary = ships_t[i] as Dictionary
			var sh2: Dictionary = item2["ship"] as Dictionary
			var cid2: String = str(item2["class_id"])
			var ship_lbl: String = ""
			if bool(item2["disguised"]):
				ship_lbl = "%s (Merchant Freighter?)" % str(sh2.get("name", "Freighter"))
			elif drng.randf() < 0.82:
				ship_lbl = "%s (%s)" % [str(sh2.get("name", "Contact")), str(item2["class_label"])]
			else:
				ship_lbl = "Unconfirmed %s" % _coarse_hull_role(state, cid2)
			var cap2: Dictionary = sh2.get("captain", {}) if typeof(sh2.get("captain", {})) == TYPE_DICTIONARY else {}
			var co2: String = "[CO Redacted]"
			if bool(item2["is_garrison"]):
				co2 = "[Base Garrison]"
			elif bool(item2["is_convoy"]) or bool(item2["disguised"]):
				co2 = "[Commercial Crew?]"
			elif not cap2.is_empty():
				var roll_c: float = drng.randf()
				if roll_c < 0.62:
					co2 = str(cap2.get("name", "CO"))
				elif roll_c < 0.76:
					co2 = "%s? (Unverified)" % CharacterNamesType.roll_name(h_fac, drng)
			var st2: String = "Damaged (~%d%%)" % roundi(float(sh2.get("hull_pct", 100.0))) if float(sh2.get("hull_pct", 100.0)) < 85.0 else "Nominal (~)"
			rows.append({
				"ship_text": ship_lbl,
				"co_text": co2,
				"status_text": st2,
				"tint": Color(0.76, 0.88, 0.98),
			})
		return {"rows": rows, "overflow": overflow}

	if tier_rank == 1:
		var cap_cnt: int = 0
		var esc_cnt: int = 0
		for item3 in ships_t:
			var d3: Dictionary = item3 as Dictionary
			var fr3: String = ShipDesignerType.hull_frame_of(str(d3["class_id"]), state.custom_designs)
			if fr3 in ["bb", "sd", "dn", "bc", "clac"]:
				cap_cnt += 1
			else:
				esc_cnt += 1
		if cap_cnt > 0:
			var c_lo: int = maxi(1, cap_cnt - 1)
			var c_hi: int = cap_cnt + 1
			var rumor_co: String = "[CO Redacted]"
			if drng.randf() < 0.35:
				rumor_co = "%s? (Rumor)" % CharacterNamesType.roll_name(h_fac, drng)
			rows.append({
				"ship_text": "~%d–%d Heavy / Capital Wedges" % [c_lo, c_hi],
				"co_text": rumor_co,
				"status_text": "Rough estimate",
				"tint": Color(1.0, 0.82, 0.48),
			})
		if esc_cnt > 0:
			var e_lo: int = maxi(1, esc_cnt - 1)
			var e_hi: int = esc_cnt + 2
			rows.append({
				"ship_text": "~%d–%d Cruiser / Escort Wedges" % [e_lo, e_hi],
				"co_text": "[COs Redacted]",
				"status_text": "Unconfirmed",
				"tint": Color(0.92, 0.78, 0.56),
			})
		if enc_kind == "pirate_base":
			rows.append({
				"ship_text": "Fixed Pirate Station Defense",
				"co_text": "[Garrison Unknown]",
				"status_text": "Active",
				"tint": Color(1.0, 0.56, 0.88),
			})
		elif rows.is_empty():
			rows.append({
				"ship_text": "Unclassified Hostile Contacts",
				"co_text": "[COs Redacted]",
				"status_text": "Passive track",
				"tint": Color(1.0, 0.78, 0.44),
			})
		return {"rows": rows, "overflow": 0}

	# tier_rank == 0 (BLACKOUT)
	rows.append({
		"ship_text": "Unidentified Gravitic Contacts (?)",
		"co_text": "[NO ONI FILE]",
		"status_text": "Blackout",
		"tint": Color(1.0, 0.54, 0.50),
	})
	if enc_kind == "pirate_base":
		rows.append({
			"ship_text": "Pirate Base Perimeter",
			"co_text": "[Garrison Redacted]",
			"status_text": "Armament unknown",
			"tint": Color(1.0, 0.56, 0.88),
		})
	else:
		rows.append({
			"ship_text": "Ship Count & Classes Unknown",
			"co_text": "[REDACTED]",
			"status_text": "No telemetry",
			"tint": Color(0.76, 0.62, 0.64),
		})
	return {"rows": rows, "overflow": 0}


# Build 253: Translate ONI intel tier & active covert ops into concrete SITS pre-battle modifiers.
static func compute_tactical_intel_modifiers(state, enc: Dictionary, intel: Dictionary) -> Dictionary:
	var tier_rank: int = int(intel.get("tier_rank", 0))
	var p_fac: String = str(state.player_faction) if state != null else ""
	var h_fac: String = str(enc.get("hostile_faction", ""))
	var sys_id: String = str(enc.get("system_id", ""))
	var sys_d: Dictionary = (state.systems.get(sys_id, {}) as Dictionary) if (state != null and sys_id != "") else {}
	var has_intercept: bool = (state != null and FogOfWarType.has_active_intercept(state, p_fac, sys_id, h_fac))
	var has_foul: bool = (not sys_d.is_empty() and SensorNetSystemType.is_system_fouled_for(sys_d, p_fac))
	var has_msl_sab: bool = (not sys_d.is_empty() and str(sys_d.get("owner", "")) == h_fac and int(sys_d.get("raid_msl_months", 0)) > 0)
	var start_id_stage: int = 0
	if tier_rank >= 3 or has_intercept:
		start_id_stage = 2
	elif tier_rank == 2:
		start_id_stage = 1
	var friendly_intel_bonus: int = 0
	if tier_rank >= 3:
		friendly_intel_bonus += 1
	if has_intercept:
		friendly_intel_bonus += 1
	friendly_intel_bonus = mini(2, friendly_intel_bonus)
	var hostile_foul_s: float = 24.0 if has_foul else 0.0
	var hostile_ammo_mult: float = 0.85 if has_msl_sab else 1.0
	var tags := PackedStringArray()
	if start_id_stage == 2:
		tags.append("Pre-ID'd Hostile Contacts")
	elif start_id_stage == 1:
		tags.append("Pre-Classed Hull Profiles")
	if friendly_intel_bonus > 0:
		tags.append("+%d Opening Fire-Control Intel" % friendly_intel_bonus)
	if hostile_foul_s > 0.0:
		tags.append("Enemy Sensors Fouled (%ds)" % int(roundf(hostile_foul_s)))
	if hostile_ammo_mult < 0.99:
		tags.append("Sabotaged Enemy Magazines (-15%%)")
	return {
		"tier_rank": tier_rank,
		"has_intercept": has_intercept,
		"has_foul": has_foul,
		"has_msl_sab": has_msl_sab,
		"start_id_stage": start_id_stage,
		"friendly_intel_bonus": friendly_intel_bonus,
		"hostile_foul_s": hostile_foul_s,
		"hostile_ammo_mult": hostile_ammo_mult,
		"summary_tags": tags,
	}


static func build_dossier(state, enc: Dictionary) -> Dictionary:
	if state == null or enc.is_empty():
		return {}
	var drng: RandomNumberGenerator = _make_drng(state, enc)
	var truth: Dictionary = _collect_hostile_truth(state, enc)
	var intel: Dictionary = _compute_intel_score(state, enc, truth)
	var tier_rank: int = int(intel["tier_rank"])
	var tier_label: String = str(intel["tier_label"])
	var error_pct: int = int(intel["error_pct"])
	var score: int = int(intel["score"])

	var pp: float = maxf(1.0, float(enc.get("player_power", 1.0)))
	var hp: float = maxf(1.0, float(enc.get("hostile_power", 1.0)))
	var jitter: float = 1.0 + drng.randf_range(-float(error_pct) / 100.0, float(error_pct) / 100.0)
	var est_hp: float = maxf(1.0, hp * jitter)
	var est_odds: int = clampi(roundi(100.0 * pp / maxf(1.0, pp + est_hp)), 5, 95)
	var low_odds: int = clampi(roundi(100.0 * pp / maxf(1.0, pp + est_hp * (1.0 + float(error_pct) / 100.0))), 5, 95)
	var high_odds: int = clampi(roundi(100.0 * pp / maxf(1.0, pp + est_hp * maxf(0.25, 1.0 - float(error_pct) / 100.0))), 5, 95)

	var odds_text: String = ""
	var odds_color: Color = Color(0.45, 0.96, 0.72)
	if tier_rank >= 3:
		odds_text = "Est. %d%% friendly advantage (±%d%%)" % [est_odds, error_pct]
		odds_color = Color(0.45, 1.0, 0.72) if est_odds >= 55 else (Color(1.0, 0.84, 0.40) if est_odds >= 42 else Color(1.0, 0.48, 0.42))
	elif tier_rank == 2:
		odds_text = "Est. %d%%–%d%% friendly odds (±%d%%)" % [low_odds, high_odds, error_pct]
		odds_color = Color(0.45, 0.90, 1.0)
	elif tier_rank == 1:
		odds_text = "Roughly %d%%–%d%% odds (Unverified)" % [low_odds, high_odds]
		odds_color = Color(1.0, 0.76, 0.36)
	else:
		odds_text = "UNKNOWN — Force balance unverified (±%d%%)" % error_pct
		odds_color = Color(1.0, 0.46, 0.42)

	var h_fac: String = str(enc.get("hostile_faction", "pirates"))
	var hf_def: Dictionary = StrategicStateType.FACTION_DEFS.get(h_fac, StrategicStateType.FACTION_DEFS["neutral"]) as Dictionary
	var hf_name: String = str(hf_def.get("name", "Hostiles"))
	var h_names: PackedStringArray = truth["fleet_names"] as PackedStringArray
	var ships_t: Array = truth["ships"] as Array
	var enemy_hdr: String = ""
	if tier_rank >= 2:
		var base_hn: String = ", ".join(h_names) if not h_names.is_empty() else "Hostile Force"
		enemy_hdr = "%s (%s · %d ships)" % [base_hn, hf_name, ships_t.size()]
	elif tier_rank == 1:
		enemy_hdr = "Unconfirmed %s Force (~%d contacts)" % [hf_name, ships_t.size()]
	else:
		enemy_hdr = "Unidentified %s Contacts" % hf_name

	var commander: Dictionary = _build_commander_brief(state, truth, intel, drng)
	var threat_chips: Array = _build_threat_chips(enc, truth, intel)
	var tac_mods: Dictionary = compute_tactical_intel_modifiers(state, enc, intel)
	var mod_tags: PackedStringArray = tac_mods.get("summary_tags", PackedStringArray()) as PackedStringArray
	if not mod_tags.is_empty() and threat_chips.size() < MAX_THREAT_CHIPS:
		threat_chips.append({"text": "ONI EDGE: " + str(mod_tags[0]), "col": Color(0.55, 0.92, 1.0)})
	var rows_res: Dictionary = _build_enemy_rows(state, enc, truth, intel, drng)
	var sources: Array = intel["sources"] as Array
	var src_txt: String = ", ".join(PackedStringArray(sources)) if not sources.is_empty() else "Passive long-range intercept only"
	var analyst_note: String = "ONI Sources: %s." % src_txt
	if not mod_tags.is_empty():
		analyst_note += " SITS Tactical Edge: %s." % ", ".join(mod_tags)
	if tier_rank <= 1:
		analyst_note += " Upgrade ONI SIGINT, BuRes Sensors, deploy system sensor nets, or run Traffic Intercepts for clearer pre-battle dossiers."

	var cmd_short: String = str(commander.get("name", "Unknown Commander"))
	var tac_log_line: String = "[color=#c888ff][b]ONI DOSSIER (%s · %d/100):[/b][/color] Opposing CO: %s — %s" % [
		tier_label, score, cmd_short, odds_text
	]

	return {
		"score": score,
		"tier_id": str(intel["tier_id"]),
		"tier_rank": tier_rank,
		"tier_label": tier_label,
		"tier_color": intel["tier_color"] as Color,
		"error_pct": error_pct,
		"sources": sources,
		"sources_tooltip": "Intel Factors:\n• " + "\n• ".join(PackedStringArray(sources)) if not sources.is_empty() else "Base passive gravitic contact only.",
		"odds_text": odds_text,
		"odds_color": odds_color,
		"enemy_header": enemy_hdr,
		"commander": commander,
		"threat_chips": threat_chips,
		"enemy_rows": rows_res["rows"] as Array,
		"enemy_overflow": int(rows_res["overflow"]),
		"analyst_note": analyst_note,
		"tactical_log_line": tac_log_line,
		"tactical_mods": tac_mods,
	}
