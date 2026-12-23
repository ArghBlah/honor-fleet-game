class_name BattleAar
extends RefCounted

## Build 286 — Battle After-Action Report (AAR) Overhaul
## Tracks per-ship damage dealt/taken, missile/CM expenditure, layered PD/CM/ECM
## defense hit rates, officer XP/promotion highlights, and faction-flavored
## Medal & Citation awards feeding back into 4X Chronicles.

const GRADE_ORDER: Array = ["POOR", "AVG", "VETERAN", "ELITE"]
const OFFICER_ROLES: Array = ["TAC", "EWO", "ATO", "HELM", "ENG"]
const XP_PER_GRADE: int = 100

const FACTION_MEDALS: Dictionary = {
	"manticore": {
		"multi_kill": {"name": "Parliamentary Medal of Valor", "short": "PMV"},
		"battle_mvp": {"name": "Conspicuous Gallantry Medal", "short": "CGM"},
		"heroic_survival": {"name": "Manticore Cross", "short": "MC"},
		"defense_ace": {"name": "Queen's Point-Defense Commendation", "short": "QPC"},
		"prize_capture": {"name": "Admiralty Prize Citation", "short": "APC"},
	},
	"haven": {
		"multi_kill": {"name": "Medal of Honor of the Republic", "short": "MHR"},
		"battle_mvp": {"name": "Republican Navy Cross", "short": "RNC"},
		"heroic_survival": {"name": "Bronze Star of Haven", "short": "BSH"},
		"defense_ace": {"name": "Tactical Defense Citation", "short": "TDC"},
		"prize_capture": {"name": "Corsair & Prize Ribbon", "short": "CPR"},
	},
	"andermani": {
		"multi_kill": {"name": "Imperial Star of the Reich", "short": "ISR"},
		"battle_mvp": {"name": "Order of the Iron Eagle", "short": "OIE"},
		"heroic_survival": {"name": "Imperial Valor Clasp", "short": "IVC"},
		"defense_ace": {"name": "Aegis Clasp of Potsdam", "short": "ACP"},
		"prize_capture": {"name": "Imperial Boarding Clasp", "short": "IBC"},
	},
	"silesia": {
		"multi_kill": {"name": "Confederacy Star of Valor", "short": "CSV"},
		"battle_mvp": {"name": "Meritorious Combat Cross", "short": "MCC"},
		"heroic_survival": {"name": "Iron Hull Citation", "short": "IHC"},
		"defense_ace": {"name": "Shield of the Confederacy", "short": "SOC"},
		"prize_capture": {"name": "Privateer's Star", "short": "PRS"},
	},
}


static func reset_telemetry() -> Dictionary:
	return {
		"salvos_friendly": 0,
		"salvos_hostile": 0,
		"missiles_launched_friendly": 0,
		"missiles_launched_hostile": 0,
		"missiles_incoming_friendly": 0,
		"missiles_incoming_hostile": 0,
		"missiles_arrived_friendly": 0,
		"missiles_arrived_hostile": 0,
		"cm_kills_friendly": 0,
		"cm_kills_hostile": 0,
		"ecm_kills_friendly": 0,
		"ecm_kills_hostile": 0,
		"pd_kills_friendly": 0,
		"pd_kills_hostile": 0,
		"hits_friendly": 0,
		"hits_hostile": 0,
		"damage_dealt_friendly": 0,
		"damage_dealt_hostile": 0,
		"energy_shots_friendly": 0,
		"energy_shots_hostile": 0,
		"energy_hits_friendly": 0,
		"energy_hits_hostile": 0,
		"energy_dmg_friendly": 0,
		"energy_dmg_hostile": 0,
		"ship_stats": {},
	}


static func _ensure_ship_stat(ship_stats: Dictionary, ship_id: String) -> Dictionary:
	if ship_id == "":
		return {}
	if not ship_stats.has(ship_id):
		ship_stats[ship_id] = {
			"salvos_fired": 0,
			"missiles_fired": 0,
			"pod_missiles_fired": 0,
			"energy_shots": 0,
			"energy_hits": 0,
			"missile_hits_dealt": 0,
			"damage_dealt": 0,
			"damage_taken": 0,
			"incoming_missiles": 0,
			"cm_intercepts": 0,
			"ecm_intercepts": 0,
			"pd_intercepts": 0,
			"kills": 0,
			"captures": 0,
		}
	return ship_stats[ship_id] as Dictionary


static func _ship_side(g: Control, ship_id: String) -> String:
	if ship_id == "" or g == null:
		return ""
	var fleet_arr: Array = g.get("fleet") if g.get("fleet") is Array else []
	for item in fleet_arr:
		if item is Dictionary and str((item as Dictionary).get("id", "")) == ship_id:
			return str((item as Dictionary).get("side", ""))
	return ""


static func _norm_side(s: String) -> String:
	return "friendly" if s == "friendly" else "hostile"


static func accumulate_event(g: Control, event_type: String, payload: Dictionary) -> void:
	if g == null:
		return
	var bt_var: Variant = g.get("battle_telemetry")
	if not (bt_var is Dictionary):
		return
	var bt: Dictionary = bt_var as Dictionary
	if not bt.has("ship_stats"):
		bt["ship_stats"] = {}
	var ship_stats: Dictionary = bt["ship_stats"] as Dictionary

	if event_type == "salvo_launch":
		var sid: String = str(payload.get("ship_id", ""))
		var side_str: String = _norm_side(str(payload.get("side", _ship_side(g, sid))))
		var cnt: int = int(payload.get("count", 0))
		var is_pod: bool = bool(payload.get("pod_wave", false))
		bt["salvos_" + side_str] = int(bt.get("salvos_" + side_str, 0)) + 1
		bt["missiles_launched_" + side_str] = int(bt.get("missiles_launched_" + side_str, 0)) + cnt
		var st: Dictionary = _ensure_ship_stat(ship_stats, sid)
		if not st.is_empty():
			st["salvos_fired"] = int(st.get("salvos_fired", 0)) + 1
			st["missiles_fired"] = int(st.get("missiles_fired", 0)) + cnt
			if is_pod:
				st["pod_missiles_fired"] = int(st.get("pod_missiles_fired", 0)) + cnt
		return

	if event_type == "missile_impact":
		var shooter_id: String = str(payload.get("shooter_id", ""))
		var target_id: String = str(payload.get("target_id", ""))
		var atk_raw: String = _ship_side(g, shooter_id)
		var def_raw: String = _ship_side(g, target_id)
		if atk_raw == "" and def_raw != "":
			atk_raw = "hostile" if def_raw == "friendly" else "friendly"
		elif def_raw == "" and atk_raw != "":
			def_raw = "hostile" if atk_raw == "friendly" else "friendly"
		var atk_side: String = _norm_side(atk_raw)
		var def_side: String = _norm_side(def_raw)

		var cm_k: int = int(payload.get("cm_kills", 0))
		var scr_k: int = int(payload.get("screen_pd_kills", 0))
		var ecm_k: int = int(payload.get("ecm_kills", 0))
		var pd_k: int = int(payload.get("pd_kills", 0))
		var total_pd_k: int = scr_k + pd_k
		var arrived: int = int(payload.get("arrived", 0))
		var launched: int = int(payload.get("launched", arrived + cm_k + ecm_k + total_pd_k))
		if launched < arrived + cm_k + ecm_k + total_pd_k:
			launched = arrived + cm_k + ecm_k + total_pd_k
		var hits: int = int(payload.get("hits", 0))
		var dmg: int = int(round(float(payload.get("hull_damage", 0.0))))

		bt["missiles_incoming_" + def_side] = int(bt.get("missiles_incoming_" + def_side, 0)) + launched
		bt["missiles_arrived_" + def_side] = int(bt.get("missiles_arrived_" + def_side, 0)) + arrived
		bt["cm_kills_" + def_side] = int(bt.get("cm_kills_" + def_side, 0)) + cm_k
		bt["ecm_kills_" + def_side] = int(bt.get("ecm_kills_" + def_side, 0)) + ecm_k
		bt["pd_kills_" + def_side] = int(bt.get("pd_kills_" + def_side, 0)) + total_pd_k
		bt["hits_" + atk_side] = int(bt.get("hits_" + atk_side, 0)) + hits
		bt["damage_dealt_" + atk_side] = int(bt.get("damage_dealt_" + atk_side, 0)) + dmg

		var atk_st: Dictionary = _ensure_ship_stat(ship_stats, shooter_id)
		if not atk_st.is_empty():
			atk_st["missile_hits_dealt"] = int(atk_st.get("missile_hits_dealt", 0)) + hits
			atk_st["damage_dealt"] = int(atk_st.get("damage_dealt", 0)) + dmg
		var def_st: Dictionary = _ensure_ship_stat(ship_stats, target_id)
		if not def_st.is_empty():
			def_st["incoming_missiles"] = int(def_st.get("incoming_missiles", 0)) + launched
			def_st["cm_intercepts"] = int(def_st.get("cm_intercepts", 0)) + cm_k
			def_st["ecm_intercepts"] = int(def_st.get("ecm_intercepts", 0)) + ecm_k
			def_st["pd_intercepts"] = int(def_st.get("pd_intercepts", 0)) + total_pd_k
			def_st["damage_taken"] = int(def_st.get("damage_taken", 0)) + dmg
		return

	if event_type == "energy_fire" or event_type == "energy_hit" or event_type == "beam_fire":
		var shooter_id: String = str(payload.get("shooter_id", payload.get("ship_id", "")))
		var target_id: String = str(payload.get("target_id", ""))
		var atk_side: String = _norm_side(str(payload.get("side", _ship_side(g, shooter_id))))
		var shots: int = maxi(1, int(payload.get("shots", payload.get("count", 1))))
		var hits: int = int(payload.get("hits", 1 if event_type == "energy_hit" else 0))
		var dmg: int = int(round(float(payload.get("hull_damage", payload.get("damage", 0.0)))))
		bt["energy_shots_" + atk_side] = int(bt.get("energy_shots_" + atk_side, 0)) + shots
		bt["energy_hits_" + atk_side] = int(bt.get("energy_hits_" + atk_side, 0)) + hits
		bt["energy_dmg_" + atk_side] = int(bt.get("energy_dmg_" + atk_side, 0)) + dmg
		bt["damage_dealt_" + atk_side] = int(bt.get("damage_dealt_" + atk_side, 0)) + dmg
		var atk_st: Dictionary = _ensure_ship_stat(ship_stats, shooter_id)
		if not atk_st.is_empty():
			atk_st["energy_shots"] = int(atk_st.get("energy_shots", 0)) + shots
			atk_st["energy_hits"] = int(atk_st.get("energy_hits", 0)) + hits
			atk_st["damage_dealt"] = int(atk_st.get("damage_dealt", 0)) + dmg
		var def_st: Dictionary = _ensure_ship_stat(ship_stats, target_id)
		if not def_st.is_empty():
			def_st["damage_taken"] = int(def_st.get("damage_taken", 0)) + dmg
		return

	if event_type == "ship_destroyed":
		var killer_id: String = str(payload.get("killer_id", payload.get("shooter_id", "")))
		var k_st: Dictionary = _ensure_ship_stat(ship_stats, killer_id)
		if not k_st.is_empty():
			k_st["kills"] = int(k_st.get("kills", 0)) + 1
		return

	if event_type == "ship_captured":
		var captor_id: String = str(payload.get("captor_id", payload.get("captured_by", "")))
		var c_st: Dictionary = _ensure_ship_stat(ship_stats, captor_id)
		if not c_st.is_empty():
			c_st["captures"] = int(c_st.get("captures", 0)) + 1
		return


static func _faction_key(g: Control) -> String:
	if g != null:
		var st_var: Variant = g.get("strategic_state")
		if st_var != null:
			var pf: Variant = st_var.get("player_faction")
			if pf is String and str(pf) != "":
				var low: String = str(pf).to_lower()
				if FACTION_MEDALS.has(low):
					return low
		var gpf: Variant = g.get("player_faction")
		if gpf is String and str(gpf) != "":
			var low2: String = str(gpf).to_lower()
			if FACTION_MEDALS.has(low2):
				return low2
	return "manticore"


static func _grade_idx(grade: String) -> int:
	var idx: int = GRADE_ORDER.find(grade.to_upper())
	return idx if idx >= 0 else 1


static func _is_officer_casualty(off: Dictionary) -> bool:
	var v: Variant = off.get("casualty", "")
	if typeof(v) == TYPE_BOOL:
		return bool(v)
	var s: String = str(v).strip_edges().to_lower()
	return s != "" and s != "false" and s != "none" and s != "0"


static func _project_officer_xp(off: Dictionary, xp_gain: int) -> Dictionary:
	var old_grade: String = str(off.get("grade", "AVG")).to_upper()
	if GRADE_ORDER.find(old_grade) < 0:
		old_grade = "AVG"
	var xp_before: int = int(off.get("xp", 0))
	var g_idx: int = _grade_idx(old_grade)
	var xp_after: int = xp_before + xp_gain
	var new_idx: int = g_idx
	while xp_after >= XP_PER_GRADE and new_idx < GRADE_ORDER.size() - 1:
		xp_after -= XP_PER_GRADE
		new_idx += 1
	var new_grade: String = str(GRADE_ORDER[new_idx])
	return {
		"old_grade": old_grade,
		"new_grade": new_grade,
		"promoted": new_idx > g_idx,
		"xp_before": xp_before,
		"xp_gain": xp_gain,
		"xp_after": xp_after,
	}


static func _infer_won(g: Control, won_override: Variant) -> bool:
	if won_override is bool:
		return bool(won_override)
	var f_alive: int = 0
	var h_alive: int = 0
	var fleet_arr: Array = g.get("fleet") if g.get("fleet") is Array else []
	for item in fleet_arr:
		if not (item is Dictionary):
			continue
		var s: Dictionary = item as Dictionary
		var active: bool = bool(s.get("alive", false)) and not bool(s.get("withdrawn", false)) and not bool(s.get("struck", false)) and not bool(s.get("captured", false))
		if active:
			if str(s.get("side", "")) == "friendly":
				f_alive += 1
			else:
				h_alive += 1
	return f_alive > 0 and h_alive == 0


static func evaluate_battle_summary(g: Control, won_override: Variant = null) -> Dictionary:
	var won: bool = _infer_won(g, won_override)
	var fkey: String = _faction_key(g)
	var medal_bank: Dictionary = FACTION_MEDALS.get(fkey, FACTION_MEDALS["manticore"]) as Dictionary
	var bt: Dictionary = g.get("battle_telemetry") as Dictionary if (g != null and g.get("battle_telemetry") is Dictionary) else reset_telemetry()
	var ship_stats: Dictionary = bt.get("ship_stats", {}) as Dictionary
	var fleet_arr: Array = g.get("fleet") as Array if (g != null and g.get("fleet") is Array) else []

	var f_rows: Array = []
	var h_rows: Array = []
	var mvp_row: Dictionary = {}
	var mvp_score: float = 0.0
	var f_kills_total: int = 0
	var h_kills_total: int = 0
	var f_dmg_total: int = int(bt.get("damage_dealt_friendly", 0))
	var h_dmg_total: int = int(bt.get("damage_dealt_hostile", 0))

	for item in fleet_arr:
		if not (item is Dictionary):
			continue
		var s: Dictionary = item as Dictionary
		var sid: String = str(s.get("id", ""))
		var side_str: String = _norm_side(str(s.get("side", "hostile")))
		var st: Dictionary = ship_stats.get(sid, {}) as Dictionary
		var hull: float = float(s.get("hull", 0.0))
		var hull_max: float = maxf(1.0, float(s.get("hull_max", 100.0)))
		var hull_pct: int = clampi(int(round(100.0 * hull / hull_max)), 0, 100)
		var alive: bool = bool(s.get("alive", false))
		var withdrawn: bool = bool(s.get("withdrawn", false))
		var struck: bool = bool(s.get("struck", false))
		var captured: bool = bool(s.get("captured", false))
		var sdata: Dictionary = s.get("data", {}) as Dictionary
		var cls: String = str(sdata.get("type", s.get("class", "")))
		var cap: Dictionary = s.get("captain", {}) as Dictionary
		var cap_name: String = str(cap.get("name", "CO"))
		var cap_id: String = str(cap.get("id", ""))

		var dmg_dealt: int = int(st.get("damage_dealt", 0))
		var dmg_taken: int = int(st.get("damage_taken", 0))
		if dmg_taken == 0 and hull < hull_max:
			dmg_taken = int(round(hull_max - hull))
		var msl_fired: int = int(st.get("missiles_fired", 0))
		var pod_fired: int = int(st.get("pod_missiles_fired", 0))
		var inc_msl: int = int(st.get("incoming_missiles", 0))
		var cm_i: int = int(st.get("cm_intercepts", 0))
		var ecm_i: int = int(st.get("ecm_intercepts", 0))
		var pd_i: int = int(st.get("pd_intercepts", 0))
		var def_kills: int = cm_i + ecm_i + pd_i
		var def_pct: float = (100.0 * float(def_kills) / float(inc_msl)) if inc_msl > 0 else -1.0
		var kills: int = int(st.get("kills", 0))
		var captures: int = int(st.get("captures", 0))
		var e_hits: int = int(st.get("energy_hits", 0))

		var status_lbl: String = "OK"
		if captured:
			status_lbl = "CAPTURED"
		elif struck:
			status_lbl = "STRUCK"
		elif not alive:
			status_lbl = "DESTROYED"
		elif withdrawn:
			status_lbl = "WITHDRAWN"
		elif hull_pct <= 35:
			status_lbl = "CRITICAL"
		elif hull_pct <= 70:
			status_lbl = "DAMAGED"

		var row: Dictionary = {
			"id": sid,
			"ship_uid": str(s.get("strategic_uid", s.get("strategic_ship_uid", sid))),
			"name": str(s.get("name", sid)),
			"cls": cls,
			"side": side_str,
			"alive": alive,
			"withdrawn": withdrawn,
			"struck": struck,
			"captured": captured,
			"status": status_lbl,
			"hull": int(round(hull)),
			"hull_max": int(round(hull_max)),
			"hull_pct": hull_pct,
			"damage_dealt": dmg_dealt,
			"damage_taken": dmg_taken,
			"missiles_fired": msl_fired,
			"pod_missiles_fired": pod_fired,
			"energy_hits": e_hits,
			"incoming_missiles": inc_msl,
			"cm_intercepts": cm_i,
			"ecm_intercepts": ecm_i,
			"pd_intercepts": pd_i,
			"def_kills": def_kills,
			"def_pct": def_pct,
			"kills": kills,
			"captures": captures,
			"captain_name": cap_name,
			"captain_id": cap_id,
			"ship_ref": s,
		}

		if side_str == "friendly":
			f_rows.append(row)
			f_kills_total += kills
			var score: float = float(dmg_dealt) + float(kills) * 250.0 + float(captures) * 200.0 + float(def_kills) * 4.0
			if score > mvp_score:
				mvp_score = score
				mvp_row = row
		else:
			h_rows.append(row)
			h_kills_total += kills

	f_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa: int = int(a.get("damage_dealt", 0)) + int(a.get("kills", 0)) * 250 + int(a.get("def_kills", 0)) * 4
		var sb: int = int(b.get("damage_dealt", 0)) + int(b.get("kills", 0)) * 250 + int(b.get("def_kills", 0)) * 4
		return sa > sb
	)
	h_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa: int = int(a.get("damage_dealt", 0)) + int(a.get("kills", 0)) * 250
		var sb: int = int(b.get("damage_dealt", 0)) + int(b.get("kills", 0)) * 250
		return sa > sb
	)

	# Compute Officer XP & Promotion previews + Faction-flavored Medal Awards
	var officer_highlights: Array = []
	var medals: Array = []
	var mvp_id: String = str(mvp_row.get("id", ""))
	var awarded_keys: Dictionary = {}

	for r_var in f_rows:
		var row: Dictionary = r_var as Dictionary
		var s: Dictionary = row.get("ship_ref", {}) as Dictionary
		var alive: bool = bool(row.get("alive", false)) and not bool(row.get("captured", false))
		var kills: int = int(row.get("kills", 0))
		var captures: int = int(row.get("captures", 0))
		var is_mvp: bool = (mvp_id != "" and str(row.get("id", "")) == mvp_id)
		var base_xp: int = 45 if won else 22
		if not alive:
			base_xp = int(round(float(base_xp) * 0.5))
		var cap_xp_gain: int = base_xp + kills * 25 + captures * 20 + (20 if is_mvp else 0)

		var cap: Dictionary = s.get("captain", {}) as Dictionary
		var cap_dead: bool = _is_officer_casualty(cap) or not alive
		if not cap.is_empty() and not cap_dead:
			var proj: Dictionary = _project_officer_xp(cap, cap_xp_gain)
			officer_highlights.append({
				"officer_name": str(cap.get("name", "CO")),
				"officer_id": str(cap.get("id", "")),
				"role": "CO",
				"ship_id": str(row.get("id", "")),
				"ship_uid": str(row.get("ship_uid", "")),
				"ship_name": str(row.get("name", "")),
				"old_grade": str(proj["old_grade"]),
				"new_grade": str(proj["new_grade"]),
				"promoted": bool(proj["promoted"]),
				"xp_before": int(proj["xp_before"]),
				"xp_gain": int(proj["xp_gain"]),
				"xp_after": int(proj["xp_after"]),
			})

			# Medal: Multi-kill CO
			if kills >= 2:
				_add_medal(medals, awarded_keys, medal_bank, "multi_kill", row, str(cap.get("name", "CO")), str(cap.get("id", "")), "CO",
					"Destroyed %d hostile warships aboard %s" % [kills, str(row.get("name", ""))])
			# Medal: Battle MVP
			elif is_mvp and (won or int(row.get("damage_dealt", 0)) >= 150):
				_add_medal(medals, awarded_keys, medal_bank, "battle_mvp", row, str(cap.get("name", "CO")), str(cap.get("id", "")), "CO",
					"Battle MVP (%d dmg, %d kills) commanding %s" % [int(row.get("damage_dealt", 0)), kills, str(row.get("name", ""))])

			# Medal: Heroic survival (<30% hull)
			var hpct: int = int(row.get("hull_pct", 100))
			if alive and hpct > 0 and hpct <= 30 and (int(row.get("damage_dealt", 0)) > 0 or int(row.get("def_kills", 0)) >= 8):
				_add_medal(medals, awarded_keys, medal_bank, "heroic_survival", row, str(cap.get("name", "CO")), str(cap.get("id", "")), "CO",
					"Fought %s through catastrophic damage (%d%% hull remaining)" % [str(row.get("name", "")), hpct])

			# Medal: Prize capture
			if captures >= 1:
				_add_medal(medals, awarded_keys, medal_bank, "prize_capture", row, str(cap.get("name", "CO")), str(cap.get("id", "")), "CO",
					"Secured %d enemy prize vessel%s aboard %s" % [captures, "s" if captures > 1 else "", str(row.get("name", ""))])

		# Bridge officers
		var offs: Dictionary = s.get("officers", {}) as Dictionary
		var def_kills: int = int(row.get("def_kills", 0))
		var inc_msl: int = int(row.get("incoming_missiles", 0))
		var def_pct: float = float(row.get("def_pct", -1.0))
		for role in OFFICER_ROLES:
			if not offs.has(role) or not (offs[role] is Dictionary):
				continue
			var off: Dictionary = offs[role] as Dictionary
			if _is_officer_casualty(off) or not alive:
				continue
			var r_xp: int = int(round(float(base_xp) * 0.8))
			if role == "TAC":
				r_xp += kills * 20 + int(mini(25, int(row.get("damage_dealt", 0)) / 30))
			elif role == "EWO" or role == "ATO":
				r_xp += int(mini(30, def_kills / 2))
			elif role == "ENG" and int(row.get("damage_taken", 0)) > 0:
				r_xp += 15
			var oproj: Dictionary = _project_officer_xp(off, r_xp)
			if bool(oproj["promoted"]) or r_xp >= 45:
				officer_highlights.append({
					"officer_name": str(off.get("name", role)),
					"officer_id": str(off.get("id", "")),
					"role": role,
					"ship_id": str(row.get("id", "")),
					"ship_uid": str(row.get("ship_uid", "")),
					"ship_name": str(row.get("name", "")),
					"old_grade": str(oproj["old_grade"]),
					"new_grade": str(oproj["new_grade"]),
					"promoted": bool(oproj["promoted"]),
					"xp_before": int(oproj["xp_before"]),
					"xp_gain": int(oproj["xp_gain"]),
					"xp_after": int(oproj["xp_after"]),
				})

			# Medal: Exceptional PD/CM/ECM defense (award to EWO or TAC)
			if (role == "EWO" or role == "TAC") and ((inc_msl >= 12 and def_pct >= 75.0) or def_kills >= 20):
				var def_key: String = "defense_ace|" + str(row.get("id", ""))
				if not awarded_keys.has(def_key):
					awarded_keys[def_key] = true
					_add_medal(medals, awarded_keys, medal_bank, "defense_ace", row, str(off.get("name", role)), str(off.get("id", "")), role,
						"Intercepted %d/%d incoming missiles (%.0f%%) aboard %s" % [def_kills, inc_msl, maxf(0.0, def_pct), str(row.get("name", ""))])

	officer_highlights.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: int = 1 if bool(a.get("promoted", false)) else 0
		var pb: int = 1 if bool(b.get("promoted", false)) else 0
		if pa != pb:
			return pa > pb
		return int(a.get("xp_gain", 0)) > int(b.get("xp_gain", 0))
	)

	var f_inc: int = int(bt.get("missiles_incoming_friendly", 0))
	var f_def_kills: int = int(bt.get("cm_kills_friendly", 0)) + int(bt.get("ecm_kills_friendly", 0)) + int(bt.get("pd_kills_friendly", 0))
	var f_def_pct: float = (100.0 * float(f_def_kills) / float(f_inc)) if f_inc > 0 else 0.0

	var h_inc: int = int(bt.get("missiles_incoming_hostile", 0))
	var h_def_kills: int = int(bt.get("cm_kills_hostile", 0)) + int(bt.get("ecm_kills_hostile", 0)) + int(bt.get("pd_kills_hostile", 0))
	var h_def_pct: float = (100.0 * float(h_def_kills) / float(h_inc)) if h_inc > 0 else 0.0

	return {
		"won": won,
		"faction": fkey,
		"telemetry": bt,
		"friendly_rows": f_rows,
		"hostile_rows": h_rows,
		"mvp": {
			"ship_id": str(mvp_row.get("id", "")),
			"ship_uid": str(mvp_row.get("ship_uid", "")),
			"ship_name": str(mvp_row.get("name", "")),
			"cls": str(mvp_row.get("cls", "")),
			"captain_name": str(mvp_row.get("captain_name", "")),
			"damage_dealt": int(mvp_row.get("damage_dealt", 0)),
			"kills": int(mvp_row.get("kills", 0)),
			"def_kills": int(mvp_row.get("def_kills", 0)),
		} if not mvp_row.is_empty() else {},
		"officer_highlights": officer_highlights,
		"medals": medals,
		"f_msl_fired": int(bt.get("missiles_launched_friendly", 0)),
		"h_msl_fired": int(bt.get("missiles_launched_hostile", 0)),
		"f_inc": f_inc,
		"h_inc": h_inc,
		"f_def_kills": f_def_kills,
		"h_def_kills": h_def_kills,
		"f_def_pct": f_def_pct,
		"h_def_pct": h_def_pct,
		"f_dmg_dealt": f_dmg_total,
		"h_dmg_dealt": h_dmg_total,
		"f_kills": f_kills_total,
		"h_kills": h_kills_total,
	}


static func _add_medal(medals: Array, awarded_keys: Dictionary, medal_bank: Dictionary, medal_id: String,
		row: Dictionary, officer_name: String, officer_id: String, role: String, reason: String) -> void:
	var dedupe: String = medal_id + "|" + str(row.get("id", "")) + "|" + role
	if awarded_keys.has(dedupe):
		return
	awarded_keys[dedupe] = true
	var info: Dictionary = medal_bank.get(medal_id, {"name": "Navy Commendation", "short": "NC"}) as Dictionary
	medals.append({
		"id": medal_id,
		"name": str(info.get("name", "Navy Commendation")),
		"short": str(info.get("short", "NC")),
		"reason": reason,
		"ship_id": str(row.get("id", "")),
		"ship_uid": str(row.get("ship_uid", "")),
		"ship_name": str(row.get("name", "")),
		"officer_name": officer_name,
		"officer_id": officer_id,
		"role": role,
	})


static func build_chronicle_payload(g: Control, won: bool) -> Dictionary:
	var ev: Dictionary = evaluate_battle_summary(g, won)
	return {
		"won": bool(ev.get("won", won)),
		"faction": str(ev.get("faction", "manticore")),
		"mvp": (ev.get("mvp", {}) as Dictionary).duplicate(true),
		"medals": (ev.get("medals", []) as Array).duplicate(true),
		"f_msl_fired": int(ev.get("f_msl_fired", 0)),
		"h_msl_fired": int(ev.get("h_msl_fired", 0)),
		"f_def_pct": snappedf(float(ev.get("f_def_pct", 0.0)), 0.1),
		"h_def_pct": snappedf(float(ev.get("h_def_pct", 0.0)), 0.1),
		"f_dmg_dealt": int(ev.get("f_dmg_dealt", 0)),
		"h_dmg_dealt": int(ev.get("h_dmg_dealt", 0)),
		"f_kills": int(ev.get("f_kills", 0)),
		"h_kills": int(ev.get("h_kills", 0)),
	}


static func build_tactical_aar_bbcode(g: Control, won_override: Variant = null) -> String:
	var ev: Dictionary = evaluate_battle_summary(g, won_override)
	var bt: Dictionary = ev.get("telemetry", {}) as Dictionary
	var lines: PackedStringArray = PackedStringArray()

	# Section 1: Fleet Ordnance & Layered Defense Summary
	lines.append("[color=#7cc4ff][b]ORDNANCE & LAYERED DEFENSE TELEMETRY[/b][/color]")
	var f_cm: int = int(bt.get("cm_kills_friendly", 0))
	var f_ecm: int = int(bt.get("ecm_kills_friendly", 0))
	var f_pd: int = int(bt.get("pd_kills_friendly", 0))
	var h_cm: int = int(bt.get("cm_kills_hostile", 0))
	var h_ecm: int = int(bt.get("ecm_kills_hostile", 0))
	var h_pd: int = int(bt.get("pd_kills_hostile", 0))
	var f_inc: int = int(ev.get("f_inc", 0))
	var h_inc: int = int(ev.get("h_inc", 0))
	var f_def_str: String = ("%.0f%% (%d CM / %d ECM / %d PD)" % [float(ev.get("f_def_pct", 0.0)), f_cm, f_ecm, f_pd]) if f_inc > 0 else "—"
	var h_def_str: String = ("%.0f%% (%d CM / %d ECM / %d PD)" % [float(ev.get("h_def_pct", 0.0)), h_cm, h_ecm, h_pd]) if h_inc > 0 else "—"

	lines.append("  [color=#86efac]Friendly:[/color] %d msl fired (%d salvos) | %d hits | %d dmg dealt | Def: %s" % [
		int(ev.get("f_msl_fired", 0)), int(bt.get("salvos_friendly", 0)),
		int(bt.get("hits_friendly", 0)) + int(bt.get("energy_hits_friendly", 0)),
		int(ev.get("f_dmg_dealt", 0)), f_def_str])
	lines.append("  [color=#fca5a5]Hostile:[/color]  %d msl fired (%d salvos) | %d hits | %d dmg dealt | Def: %s" % [
		int(ev.get("h_msl_fired", 0)), int(bt.get("salvos_hostile", 0)),
		int(bt.get("hits_hostile", 0)) + int(bt.get("energy_hits_hostile", 0)),
		int(ev.get("h_dmg_dealt", 0)), h_def_str])

	var mvp: Dictionary = ev.get("mvp", {}) as Dictionary
	if not mvp.is_empty() and str(mvp.get("ship_name", "")) != "":
		lines.append("  [color=#fde047]★ Battle MVP:[/color] [b]%s[/b] (%s, CO %s) — %d dmg dealt, %d kills, %d intercepts" % [
			str(mvp.get("ship_name", "")), str(mvp.get("cls", "")), str(mvp.get("captain_name", "CO")),
			int(mvp.get("damage_dealt", 0)), int(mvp.get("kills", 0)), int(mvp.get("def_kills", 0))])

	# Section 2: Per-Ship Performance Ledger
	lines.append("")
	lines.append("[color=#7cc4ff][b]PER-SHIP PERFORMANCE LEDGER[/b][/color]")
	var mvp_id: String = str(mvp.get("ship_id", ""))
	var f_rows: Array = ev.get("friendly_rows", []) as Array
	for r_var in f_rows:
		var r: Dictionary = r_var as Dictionary
		var star: String = "★ " if (mvp_id != "" and str(r.get("id", "")) == mvp_id) else "  "
		var scol: String = "#86efac" if bool(r.get("alive", false)) and not bool(r.get("struck", false)) and not bool(r.get("captured", false)) else "#f87171"
		var def_s: String = ("%.0f%% (%d/%d)" % [float(r.get("def_pct", 0.0)), int(r.get("def_kills", 0)), int(r.get("incoming_missiles", 0))]) if int(r.get("incoming_missiles", 0)) > 0 else "—"
		var extra: String = ""
		if int(r.get("kills", 0)) > 0:
			extra += " | [color=#fde047]%dK[/color]" % int(r.get("kills", 0))
		if int(r.get("captures", 0)) > 0:
			extra += " | [color=#67e8f9]%dP[/color]" % int(r.get("captures", 0))
		lines.append("%s[color=%s][b]%s[/b] (%s)[/color] [%s %d%%]  Dmg: %d/%d  Msl: %d  Def: %s%s" % [
			star, scol, str(r.get("name", "")), str(r.get("cls", "")),
			str(r.get("status", "OK")), int(r.get("hull_pct", 0)),
			int(r.get("damage_dealt", 0)), int(r.get("damage_taken", 0)),
			int(r.get("missiles_fired", 0)), def_s, extra])

	var h_rows: Array = ev.get("hostile_rows", []) as Array
	if not h_rows.is_empty():
		lines.append("[color=#94a3b8]  — Hostile Units —[/color]")
		var shown_h: int = 0
		for r_var in h_rows:
			if shown_h >= 8:
				lines.append("  [color=#94a3b8]... +%d additional hostile units[/color]" % (h_rows.size() - shown_h))
				break
			var r: Dictionary = r_var as Dictionary
			var scol: String = "#fca5a5" if bool(r.get("alive", false)) else "#94a3b8"
			var def_s: String = ("%.0f%%" % float(r.get("def_pct", 0.0))) if int(r.get("incoming_missiles", 0)) > 0 else "—"
			lines.append("  [color=%s]%s (%s)[/color] [%s %d%%]  Dmg: %d/%d  Msl: %d  Def: %s" % [
				scol, str(r.get("name", "")), str(r.get("cls", "")),
				str(r.get("status", "OK")), int(r.get("hull_pct", 0)),
				int(r.get("damage_dealt", 0)), int(r.get("damage_taken", 0)),
				int(r.get("missiles_fired", 0)), def_s])
			shown_h += 1

	# Section 3: Officer XP & Promotions
	var o_hi: Array = ev.get("officer_highlights", []) as Array
	if not o_hi.is_empty():
		lines.append("")
		lines.append("[color=#7cc4ff][b]OFFICER XP & PROMOTIONS[/b][/color]")
		var shown_o: int = 0
		for o_var in o_hi:
			if shown_o >= 6:
				break
			var o: Dictionary = o_var as Dictionary
			if bool(o.get("promoted", false)):
				lines.append("  [color=#fde047]▲ PROMOTED:[/color] [b]%s[/b] (%s, %s)  %s → [b]%s[/b] (+%d XP)" % [
					str(o.get("officer_name", "")), str(o.get("role", "")), str(o.get("ship_name", "")),
					str(o.get("old_grade", "")), str(o.get("new_grade", "")), int(o.get("xp_gain", 0))])
			else:
				lines.append("  • %s (%s, %s)  %s  [color=#86efac]+%d XP[/color] (%d/%d)" % [
					str(o.get("officer_name", "")), str(o.get("role", "")), str(o.get("ship_name", "")),
					str(o.get("old_grade", "")), int(o.get("xp_gain", 0)),
					int(o.get("xp_after", 0)), XP_PER_GRADE])
			shown_o += 1

	# Section 4: Medals & Citations Awarded
	var medals: Array = ev.get("medals", []) as Array
	if not medals.is_empty():
		lines.append("")
		lines.append("[color=#fde047][b]MEDALS & CITATIONS AWARDED[/b][/color]")
		for m_var in medals:
			var m: Dictionary = m_var as Dictionary
			lines.append("  [color=#fde047]🏅 [%s] %s[/color] — [b]%s[/b] (%s, %s): %s" % [
				str(m.get("short", "")), str(m.get("name", "")),
				str(m.get("officer_name", "")), str(m.get("role", "")),
				str(m.get("ship_name", "")), str(m.get("reason", ""))])

	return "\n".join(lines)
