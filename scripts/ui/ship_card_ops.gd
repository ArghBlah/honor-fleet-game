extends RefCounted
# Tactical ship/salvo card data builders and HUD status refresh (extracted from playtest.gd).

const DamageResolverType = preload("res://scripts/damage_resolver.gd")
const MissileControllerType = preload("res://scripts/combat/missile_controller.gd")
const CampaignStateType = preload("res://scripts/campaign_state.gd")
const DefenseResolverType = preload("res://scripts/combat/defense_resolver.gd")
const LightSpeedType = preload("res://scripts/combat/light_speed.gd")
const OfficerPersonalityType = preload("res://scripts/combat/officer_personality.gd")
const OfficerTraitsType = preload("res://scripts/combat/officer_traits.gd")
const MissileTypesType = preload("res://scripts/combat/missile_types.gd")
const QShipOpsType = preload("res://scripts/combat/qship_ops.gd")
const FireControlLinksType = preload("res://scripts/combat/fire_control_links.gd")
const PortraitLibraryType = preload("res://scripts/ui/portrait_library.gd")
const ShipCadRendererType = preload("res://scripts/ui/ship_cad_renderer.gd")
const BoardingType = preload("res://scripts/combat/boarding.gd")
const SilentRunningType = preload("res://scripts/combat/silent_running.gd")
const StealthType = preload("res://scripts/combat/stealth.gd")
const EngineeringOpsType = preload("res://scripts/combat/engineering_ops.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

var g: Control
func _init(host: Control) -> void:
	g = host


# ---------- display ----------

func _ship_card_data(sh: Dictionary) -> Dictionary:
	var d: Dictionary = sh["data"]
	var ship_orders: Array = []
	for order in g.queue:
		if order.get("kind") == "salvo" and str(order.get("ship_id", "")) == str(sh["id"]):
			ship_orders.append(order)
	var tubes: Array = []
	for launcher in sh.get("launcher_boxes", []):
		var tube_id: String = str(launcher["id"])
		var cell: Dictionary = {"label": tube_id.trim_prefix("tube-"), "state": "ready", "fraction": 0.0, "detail": ""}
		if bool(launcher.get("destroyed", false)):
			cell["state"] = "destroyed"
		else:
			var remaining: float = maxf(0.0, float(launcher["ready_at"]) - float(g.game_time))
			var reserved: String = ""
			for order in ship_orders:
				if tube_id in order.get("launcher_ids", []):
					reserved = "#%d" % int(order["order_id"])
					break
			if remaining > 0.0:
				cell["state"] = "cooling"
				cell["fraction"] = remaining / float(g.LAUNCHER_COOLDOWN)
				cell["detail"] = "%.1fs" % remaining
			elif reserved != "":
				cell["state"] = "reserved"
				cell["detail"] = reserved
		tubes.append(cell)
	var pd: Array = []
	for box in DefenseResolverType.effective_pd_boxes(sh):
		var pd_remaining: float = maxf(0.0, float(box["ready_at"]) - float(g.game_time))
		pd.append({"label": str(box["id"]).trim_prefix("pd-"), "state": "cooling" if pd_remaining > 0.0 else "ready", "fraction": pd_remaining / float(g.PD_COOLDOWN), "detail": ""})
	var ecm: Dictionary = DefenseResolverType.ecm_status(sh, float(g.game_time))
	var launcher_status: Dictionary = g._launcher_status(sh)
	var pd_status: Dictionary = DefenseResolverType.pd_status(sh, float(g.game_time))
	var cm_remaining: float = maxf(0.0, float(sh.get("cm_ready_at", 0.0)) - float(g.game_time))
	# Build 76: an enemy's numbers follow identification. None: nothing. Classified: the class's
	# hull, tube and PD counts, but not its damage or stores. Identified (or out of the fight): all.
	var intel: String = "full"
	if bool(g._is_hostile(sh)) and bool(sh["alive"]):
		var id_stg: int = int(g._id_stage(sh))
		if id_stg == int(g.ID_NONE):
			intel = "none"
		elif id_stg == int(g.ID_CLASSED):
			intel = "class"
	if intel != "full":
		tubes = []
		pd = []
	var link_fleet: Array = g.friendlies if str(sh.get("side", "friendly")) == "friendly" else g.hostiles
	var link_budget: Dictionary = FireControlLinksType.pooled_link_budget(sh, link_fleet, g.missiles)
	return {
		"intel": intel,
		"class_tubes": (sh.get("launcher_boxes", []) as Array).size(),
		"class_pd": (sh.get("pd_boxes", []) as Array).size(),
		"name": str(g._shown_name(sh)),
		"alive": bool(sh["alive"]),
		"side": str(sh.get("side", "friendly")),
		"status": _ship_status_text(sh),
		"condition": _ship_condition(sh),
		"chips": _ship_chips(sh),
		"crew": _crew_card_data(sh),
		"boarding": _boarding_card_data(sh),
		"groups": str(g._group_badge(sh)),
		"navy_type": "%s  %s   %.2f hex/s" % [str(d.get("navy", "")) if int(g._id_stage(sh)) != int(g.ID_NONE) else "", str(d.get("type", "")) if int(g._id_stage(sh)) != int(g.ID_NONE) else "class unknown", float(Vector2(sh["vel"]).length())],
		"hull": int(sh["hull"]), "hull_max": int(sh["hull_max"]),
		"magazine": int(sh["magazine"]), "magazine_max": int(sh["magazine_max"]),
		"cm": int(sh["cm_magazine"]), "cm_max": int(sh.get("cm_magazine_max", sh["cm_magazine"])),
		"tubes": tubes,
		"ready_launchers": int(launcher_status["ready"]), "total_launchers": tubes.size(),
		"pd": pd, "ready_pd": int(pd_status["ready"]), "total_pd": pd.size(),
		"ecm_ready": bool(ecm["ready"]), "ecm_remaining": float(ecm["remaining"]),
		"cm_remaining": cm_remaining,
		"pod_layer": bool(sh.get("pod_layer", false)),
		"pods_left": int(sh.get("pods_left", 0)),
		"pods_max": int(sh.get("pods_max", 0)),
		"pod_roll_rate": int(sh.get("pod_roll_rate", 0)),
		"pod_roll_rate_max": int(sh.get("pod_roll_rate_max", 0)),
		"pod_bays_damaged": int(sh.get("pod_bays_damaged", 0)),
		"clac_carrier": bool(sh.get("clac_carrier", false)),
		"lac_bays_max": int(sh.get("lac_bays_max", 0)),
		"lac_embarked_cnt": (sh.get("lac_embarked", []) as Array).size(),
		"lac_deployed_cnt": int(g.lac_ops.deployed_count(sh)) if g.lac_ops != null else 0,
		"lac_launch_rate": int(sh.get("lac_launch_rate", 0)),
		"lac_launch_rate_max": int(sh.get("lac_launch_rate_max", 0)),
		"lac_bays_damaged": int(sh.get("lac_bays_damaged", 0)),
		"lac_doctrine": g.LacOpsType.wing_doctrine(sh),
		"lac_rtb": bool(sh.get("lac_rtb", false)),
		"lac_alpha_coherent": bool(sh.get("lac_alpha_coherent", false)),
		"is_lac_squadron": bool(sh.get("is_lac_squadron", false)),
		"craft_alive": int(sh.get("craft_alive", 6)),
		"craft_max": int(sh.get("craft_max", 6)),
		"lac_role": str(sh.get("lac_role", "")),
		"links_own": int(link_budget["own_cap"]),
		"links_pool_used": int(link_budget["used"]),
		"links_pool_cap": int(link_budget["pool_cap"]),
		"links_contributors": int(link_budget["contributors"]),
		"apollo_active": bool(link_budget["apollo"]),
		"q_ship": QShipOpsType.is_qship(sh),
		"q_disguised": QShipOpsType.is_disguised(sh),
		"q_alpha_cycles": int(sh.get("q_alpha_cycles", 0)),
		"sidewalls": _sidewall_card_data(sh),
		"wedge_side": str(sh.get("wedge_side", "")),
		"wedge_rolling": float(sh.get("wedge_roll_left", 0.0)) > 0.0,
		"wedge_target": str(sh.get("wedge_target", "")),
		"class_id": str(d.get("class_id", "")),
		"ship_faction": ShipCadRendererType.resolve_faction(sh, str(g._side_faction(bool(g._is_hostile(sh))))),
		"ship_tier": ShipCadRendererType.resolve_tier(sh, int(g._ship_tons(sh)), QShipOpsType.is_disguised(sh)),
		"ship_tons": int(g._ship_tons(sh)),
		"subsystems": _subsystems_card_data(sh, intel, launcher_status, tubes.size(), pd_status, pd.size(), ecm, link_budget),
	}


func _subsystems_card_data(sh: Dictionary, intel: String, launcher_status: Dictionary, total_tubes: int, pd_status: Dictionary, total_pd: int, ecm: Dictionary, link_budget: Dictionary) -> Array:
	if intel != "full":
		return []
	var alive: bool = bool(sh.get("alive", true))
	var hull_cur: int = int(sh["hull"])
	var hull_max: int = maxi(1, int(sh["hull_max"]))
	var hull_f: float = clampf(float(hull_cur) / float(hull_max), 0.0, 1.0) if alive else 0.0
	var imp_f: float = clampf(float(g._remaining_impeller_fraction(sh)), 0.0, 1.0) if alive else 0.0
	var sw: Dictionary = _sidewall_card_data(sh)
	var sw_down: bool = bool(sw.get("down", false)) or not alive
	var sw_f: float = 0.0 if sw_down else clampf((float(sw.get("port_frac", 1.0)) + float(sw.get("stbd_frac", 1.0))) * 0.5, 0.0, 1.0)
	var r_tubes: int = int(launcher_status.get("ready", 0))
	var tubes_f: float = (clampf(float(r_tubes) / float(maxi(1, total_tubes)), 0.0, 1.0) if total_tubes > 0 else 0.0) if alive else 0.0
	var msl_cur: int = int(sh["magazine"])
	var msl_max: int = maxi(1, int(sh["magazine_max"]))
	var msl_f: float = clampf(float(msl_cur) / float(msl_max), 0.0, 1.0) if alive else 0.0
	var r_pd: int = int(pd_status.get("ready", 0))
	var pd_f: float = (clampf(float(r_pd) / float(maxi(1, total_pd)), 0.0, 1.0) if total_pd > 0 else 0.0) if alive else 0.0
	var cm_cur: int = int(sh["cm_magazine"])
	var cm_max: int = maxi(1, int(sh.get("cm_magazine_max", cm_cur)))
	var fouled: bool = bool(g._sensors_fouled(sh))
	var ecm_ok: bool = bool(ecm.get("ready", true))
	var sen_f: float = 0.0 if not alive else (0.25 if fouled else (0.68 if not ecm_ok else 1.0))
	var br: Dictionary = g._bridge_state(sh)
	var br_f: float = 0.0 if (not alive or bool(br.get("gone", false))) else (0.50 if bool(br.get("impaired", false)) else 1.0)
	var l_used: int = int(link_budget.get("used", 0))
	var l_cap: int = maxi(1, int(link_budget.get("pool_cap", 1)))
	var fc_f: float = 0.0 if not alive else (1.0 if l_used <= l_cap else clampf(float(l_cap) / float(maxi(1, l_used)), 0.25, 0.90))
	var piv_deg: float = rad_to_deg(float(g._pivot_rate_rad(sh, true))) if alive else 0.0
	var t90: float = 90.0 / maxf(1.0, piv_deg)
	var imp_tip: String = ("Impeller Drive Nodes: %d%% thrust · Pivot %.0f°/s (90° in %.1fs)" % [roundi(imp_f * 100.0), piv_deg, t90]) if alive else "Impeller Drive Nodes: offline"
	return [
		{"name": "Hull Integrity", "frac": hull_f, "val": "%d/%d" % [hull_cur, hull_max], "tip": "Hull Integrity: %d / %d (%d%%)" % [hull_cur, hull_max, roundi(hull_f * 100.0)]},
		{"name": "Impellers", "frac": imp_f, "val": "%d%%" % roundi(imp_f * 100.0), "tip": imp_tip},
		{"name": "Sidewalls", "frac": sw_f, "val": "OFF" if sw_down else "P%+d S%+d" % [int(sw.get("port", 0)), int(sw.get("starboard", 0))], "tip": "Sidewall Emitters: Port %+d · Stbd %+d" % [int(sw.get("port", 0)), int(sw.get("starboard", 0))]},
		{"name": "Launchers", "frac": tubes_f, "val": "%d/%d" % [r_tubes, total_tubes], "tip": "Missile Launchers Ready: %d / %d" % [r_tubes, total_tubes]},
		{"name": "Missile Bays", "frac": msl_f, "val": "%d/%d" % [msl_cur, msl_max], "tip": "Missile Magazine Stock: %d / %d (%d%%)" % [msl_cur, msl_max, roundi(msl_f * 100.0)]},
		{"name": "Point Defense", "frac": pd_f, "val": "%d/%d · %d" % [r_pd, total_pd, cm_cur], "tip": "Point Defense: %d / %d ready · Countermissiles: %d / %d" % [r_pd, total_pd, cm_cur, cm_max]},
		{"name": "Sensors / EW", "frac": sen_f, "val": "JAM" if fouled else ("CYC" if not ecm_ok else DefenseResolverType.ew_mode_short(DefenseResolverType.ew_mode(sh))), "tip": "Sensors & Electronic Warfare (%s): %s · Reach %d hx · Signature %d hx%s%s" % [DefenseResolverType.ew_mode_label(DefenseResolverType.ew_mode(sh)), ("Fouled / Jammed" if fouled else ("ECM Cycling" if not ecm_ok else "Nominal · ECM Ready")), roundi(float(g.sensor_contact_ops.effective_sensor_range(sh))), roundi(float(g.sensor_contact_ops.effective_signature_range(sh))), (" · Scout (+25% reach, +60% track, +15% stealth pen)" if bool(g.sensor_contact_ops._is_scout_ship(sh)) else ""), (" · Burn-Through (+40% track)" if DefenseResolverType.ew_mode(sh) == "burn_through" else "")]},
		{"name": "Bridge / FC", "frac": minf(br_f, fc_f), "val": "OUT" if bool(br.get("gone", false)) else ("%d/%d" % [l_used, l_cap]), "tip": "Bridge: %s · Fire Control Links: %d / %d" % ["Destroyed" if bool(br.get("gone", false)) else ("Impaired" if bool(br.get("impaired", false)) else "Intact"), l_used, l_cap]},
	]


func _sidewall_card_data(sh: Dictionary) -> Dictionary:
	var sw_down: bool = DamageResolverType.sidewalls_down(sh)
	var sw_lost_d: Dictionary = sh.get("sidewall_lost", {})
	var pt: Array = DamageResolverType.sidewall_track(sh, "port")
	var st: Array = DamageResolverType.sidewall_track(sh, "starboard")
	var ft: Array = DamageResolverType.sidewall_track(sh, "forward")
	var p_steps: int = maxi(1, pt.size() - 1)
	var s_steps: int = maxi(1, st.size() - 1)
	var p_frac: float = 0.0 if sw_down else clampf(1.0 - float(mini(int(sw_lost_d.get("port", 0)), p_steps)) / float(p_steps), 0.0, 1.0)
	var s_frac: float = 0.0 if sw_down else clampf(1.0 - float(mini(int(sw_lost_d.get("starboard", 0)), s_steps)) / float(s_steps), 0.0, 1.0)
	return {
		"port": DamageResolverType.sidewall_value(sh, "port"),
		"starboard": DamageResolverType.sidewall_value(sh, "starboard"),
		"forward": DamageResolverType.sidewall_value(sh, "forward"),
		"aft": DamageResolverType.sidewall_value(sh, "aft"),
		"port_frac": p_frac,
		"stbd_frac": s_frac,
		"down": sw_down,
		"bubble": ft.size() > 1,
	}


# Short status line for the ship card. On the book damage model it also shows structure left,
# the current sidewall values and the wedge, since those decide how much damage gets through.
# One word for the top-right of the ship card.
func _ship_condition(sh: Dictionary) -> String:
	if not bool(sh["alive"]):
		if bool(sh.get("withdrawn", false)):
			return "WITHDRAWN"
		if bool(sh.get("captured", false)):
			return "CAPTURED"
		if bool(sh.get("struck", false)):
			return "STRUCK COLORS"
		return "EXPLODED" if bool(sh.get("exploded", false)) else "DESTROYED"
	return "DISABLED" if str(g._disabled_reason(sh)) != "" else "OPERATIONAL"


# Status chips for the ship card: only what is true right now, coloured by how much it matters.
func _ship_chips(sh: Dictionary) -> Array:
	var chips: Array = []
	if not bool(sh["alive"]):
		if not bool(g._is_hulk(sh)):
			return chips
		# Build 94: show struck/captured status, damage, SI, and boarding progress on hulks.
		if bool(sh.get("captured", false)):
			var cap_by: String = str(sh.get("captured_by", "friendly"))
			var pc_n: int = roundi(float(sh.get("prize_crew", 0.0)))
			chips.append({"text": "PRIZE CREW %d" % pc_n, "kind": "good" if cap_by == "friendly" else "bad", "tooltip": "Captured vessel held by %d prize-crew Marines (%s)." % [pc_n, "friendly" if cap_by == "friendly" else "hostile"]})
			if float(sh.get("holdouts", 0.0)) >= 1.0 and float(g.game_time) < float(sh.get("holdout_until", 0.0)):
				var ho_n: int = roundi(float(sh.get("holdouts", 0.0)))
				chips.append({"text": "HOLDOUTS ~%d" % ho_n, "kind": "warn", "tooltip": "Estimated %d surviving enemy defenders resisting inside the hull." % ho_n})
		else:
			chips.append({"text": "STRUCK COLORS", "kind": "warn", "tooltip": "Ship has surrendered and stopped fighting; safe to board and claim as a prize."})
		if sh.has("boarding"):
			var bf: Dictionary = sh["boarding"]
			var b_pct: int = roundi(float(bf.get("control", 0.0)))
			var b_kind: String = "good" if str(bf.get("side", "")) == "friendly" else "bad"
			chips.append({"text": "BOARDERS %d%%" % b_pct, "kind": b_kind, "tooltip": "Internal boarding control: %d%% held by %s Marines (50%% takes the bridge)." % [b_pct, str(bf.get("side", "friendly"))]})
			if float(bf.get("control", 0.0)) >= 50.0:
				chips.append({"text": "BRIDGE TAKEN", "kind": b_kind, "tooltip": "Boarding party controls the bridge (50%+ control); victory imminent."})
		var in_craft: int = 0
		for bc in g.boarding_craft:
			if str(bc.get("target_id", "")) == str(sh["id"]) and str(bc.get("mode", "")) == "attack":
				in_craft += 1
		if in_craft > 0:
			chips.append({"text": "INBOUND %d CRAFT" % in_craft, "kind": "info", "tooltip": "%d boarding assault craft currently en route to this hull." % in_craft})
		var h_dis: String = str(g._disabled_reason(sh))
		if h_dis != "":
			chips.append({"text": h_dis.to_upper(), "kind": "bad", "tooltip": "Critical casualty: %s." % h_dis})
		if DamageResolverType.uses_book_model(sh):
			var h_si: Array = sh["data"].get("internals", {}).get("structural_integrity", [])
			var h_si_left: int = maxi(0, h_si.size() - int(sh.get("si_hits", 0)))
			chips.append({"text": "SI %d/%d" % [h_si_left, h_si.size()], "kind": "bad" if h_si_left * 3 <= h_si.size() else "warn", "tooltip": "Structural Integrity: %d / %d boxes intact. Reaching 0 destroys the hull." % [h_si_left, h_si.size()]})
		return chips
	var disabled: String = str(g._disabled_reason(sh))
	if disabled != "":
		chips.append({"text": disabled.to_upper(), "kind": "bad", "tooltip": "Critical ship casualty: %s." % disabled})
	var rolling: bool = float(sh.get("wedge_roll_left", 0.0)) > 0.0
	if rolling:
		chips.append({"text": "ROLLING", "kind": "warn", "tooltip": "Impeller wedge actively rolling (%.1f s left) to protect the exposed broadside." % float(sh.get("wedge_roll_left", 0.0))})
	elif str(sh.get("wedge_side", "")) != "":
		var ws_txt: String = "PORT" if str(sh["wedge_side"]) == "port" else "STBD"
		chips.append({"text": "WEDGE %s" % ws_txt, "kind": "info", "tooltip": "Impeller wedge tilted to %s — impenetrable against attacks on that flank, opening the opposite broadside." % ws_txt})
	if bool(sh.get("coast", false)):
		chips.append({"text": "COAST", "kind": "info", "tooltip": "Holding vector (ballistic drift): forward thrust cut so the ship drifts on its current velocity while pivoting in place. Impeller wedge and sidewalls remain active for wedge rolls (use Go Dark / Stealth to power down the wedge)."})
	if sh.has("boarding"):
		var bf_live: Dictionary = sh["boarding"]
		var b_live_pct: int = roundi(float(bf_live.get("control", 0.0)))
		var b_live_kind: String = "good" if str(bf_live.get("side", "")) == "friendly" else "bad"
		chips.append({"text": "BOARDERS %d%%" % b_live_pct, "kind": b_live_kind, "tooltip": "Active boarding combat: %d%% ship control held by %s Marines." % [b_live_pct, str(bf_live.get("side", "friendly"))]})
		if float(bf_live.get("control", 0.0)) >= 50.0:
			chips.append({"text": "BRIDGE TAKEN", "kind": b_live_kind, "tooltip": "Boarding party controls the bridge (50%+ control)."})
	if int(sh.get("craft_left", 0)) > 0 and (not bool(g._is_hostile(sh)) or int(g._id_stage(sh)) >= int(g.ID_NAMED)):
		var cr_n: int = int(sh["craft_left"])
		chips.append({"text": "CRAFT %d" % cr_n, "kind": "info", "tooltip": "Embarked Boarding Craft / Pinnaces: %d ready to launch against crippled or struck targets." % cr_n})
	if SilentRunningType.is_silent(sh):
		chips.append({"text": "SILENT", "kind": "info", "tooltip": "Silent Running active: emissions minimized to shrink detection signature radius."})
	elif SilentRunningType.is_waking(sh):
		var wl_s: int = int(ceil(SilentRunningType.wake_left(sh, float(g.game_time))))
		chips.append({"text": "GOING LOUD %ds" % wl_s, "kind": "warn", "tooltip": "Exiting Silent Running: active sensors & full systems online in %d s." % wl_s})
	if StealthType.is_dark(sh) and not bool(g._is_hostile(sh)):
		chips.append({"text": "DARK", "kind": "info", "tooltip": "Full Stealth Dark Mode: weapons, wedge, and active sensors offline for minimum signature."})
	elif StealthType.is_waking(sh) and not bool(g._is_hostile(sh)):
		var wake_step: Dictionary = StealthType.next_step(sh, float(g.game_time))
		var wk_s: int = int(ceil(float(wake_step.get("left", 0.0))))
		chips.append({"text": "WAKING: %s %ds" % [str(wake_step.get("what", "")).to_upper(), wk_s], "kind": "warn", "tooltip": "Bringing %s online from Dark Mode (%d s remaining)." % [str(wake_step.get("what", "systems")), wk_s]})
	if bool(sh.get("escort_ok", false)):
		var e_res: int = int(sh.get("escort_pd_reserve", 0))
		chips.append({"text": "ESCORT" if e_res <= 0 else "ESCORT (HOLD %d%%)" % e_res, "kind": "good", "tooltip": "Escort Point-Defense Screen active — shares PD & CM fire with nearby consort ships%s." % (" (holding %d%% CM reserve)." % e_res if e_res > 0 else ".")})
	if bool(sh.get("overthrust", false)):
		chips.append({"text": "OVERTHRUST", "kind": "warn", "tooltip": "Impeller Overthrust active: higher acceleration & turn rate at risk of node stress."})
	if int(sh.get("overthrust_streak", 0)) > 0 and not bool(g._is_hostile(sh)):
		var hot_pct: int = int(sh["overthrust_streak"]) * 10
		chips.append({"text": "NODES HOT (+%d%%)" % hot_pct, "kind": "warn", "tooltip": "Overheated impeller nodes: +%d%% cumulative burnout risk on continued overthrust." % hot_pct})
	var dc_p: String = EngineeringOpsType.dc_priority(sh)
	if dc_p != "balanced" and not bool(g._is_hostile(sh)):
		chips.append({"text": EngineeringOpsType.dc_priority_chip(dc_p), "kind": "info", "tooltip": "Damage Control priority focus: %s." % dc_p.capitalize()})
	if not bool(g._is_hostile(sh)):
		var dc_tm: String = EngineeringOpsType.dc_triage_mode(sh)
		if dc_tm == "stabilize":
			chips.append({"text": "DC: STABILIZE", "kind": "info", "tooltip": "Damage Control Stabilize triage: reduces secondary shock and keeps crippled systems online."})
		elif dc_tm == "surge":
			var sb_n: int = EngineeringOpsType.dc_triage_party_bonus(sh, str(g._grade(sh, "ENG")))
			chips.append({"text": "DC: SURGE +%dP" % sb_n, "kind": "warn", "tooltip": "Damage Control Surge: +%d temporary repair parties deployed at elevated fatigue cost." % sb_n})
	var rig_cnt: int = (sh.get("jury_rigs", []) as Array).size()
	if rig_cnt > 0 and not bool(g._is_hostile(sh)):
		chips.append({"text": "RIGS %d" % rig_cnt, "kind": "warn", "tooltip": "%d active jury-rigged field repair%s — monitor for imminent stress failure." % [rig_cnt, "" if rig_cnt == 1 else "s"]})
	if bool(g._sensors_fouled(sh)):
		var fl_s: int = int(ceil(float(sh["sensors_fouled_until"]) - float(g.game_time)))
		chips.append({"text": "FOULED %ds" % fl_s, "kind": "bad", "tooltip": "Sensors jammed/fouled for %d s — target lock & detection range severely degraded." % fl_s})
	var ewm: String = DefenseResolverType.ew_mode(sh)
	if ewm == "jamming" and (not bool(g._is_hostile(sh)) or int(g._id_stage(sh)) >= 2):
		chips.append({"text": "EW: JAMMING", "kind": "good" if not bool(g._is_hostile(sh)) else "warn", "tooltip": "Active EW Jamming: +2 self ECM & +1 umbrella ECM to nearby friendly ships."})
	elif ewm == "burn_through" and (not bool(g._is_hostile(sh)) or int(g._id_stage(sh)) >= 2):
		chips.append({"text": "EW: BURN-THRU", "kind": "info", "tooltip": "EW Burn-Through mode: +40% target track strength against stealth/jamming."})
	if not bool(g._is_hostile(sh)):
		var dec_m: String = DefenseResolverType.decoy_mode(sh)
		if dec_m == "heavy":
			chips.append({"text": "DECOY: HVY", "kind": "info", "tooltip": "Heavy Decoy doctrine: deploys extra counter-seeker decoys against incoming salvos."})
		elif dec_m == "hold":
			chips.append({"text": "DECOY: HOLD", "kind": "warn", "tooltip": "Hold Decoy doctrine: conserves decoy launchers until critical threats."})
	if bool(g._is_tired(sh)) and not bool(g._is_hostile(sh)):
		chips.append({"text": "TIRED", "kind": "warn", "tooltip": "Crew fatigue elevated — reaction time and fire-control accuracy slightly degraded."})
	var aw_chip: String = str(sh.get("auto_wedge", "manual"))
	if aw_chip != "manual" and not bool(g._is_hostile(sh)):
		chips.append({"text": "AUTO-WEDGE %s" % aw_chip.substr(0, 3).to_upper(), "kind": "info", "tooltip": "Automatic impeller wedge rolling mode: %s." % aw_chip.capitalize()})
	var so_chip: String = str(sh.get("standing_order", "none"))
	if so_chip != "none" and not bool(g._is_hostile(sh)):
		if so_chip == "screen":
			var scr_ward: Dictionary = g._escort_partner(sh)
			var ward_lbl: String = str(scr_ward.get("name", "FLAG")).to_upper() if not scr_ward.is_empty() else "FLAG"
			chips.append({"text": "SCRN: %s" % ward_lbl, "kind": "good", "tooltip": "Standing Order: Screening %s with escort point-defense coverage." % ward_lbl})
		else:
			chips.append({"text": "ORDER: %s" % so_chip.to_upper(), "kind": "good", "tooltip": "Active standing order: %s." % so_chip.capitalize()})
	if bool(sh.get("ai_withdraw", false)):
		chips.append({"text": "WITHDRAWING", "kind": "warn", "tooltip": "Ship is disengaging toward the map boundary to exit battle."})
	var form: Dictionary = g._formation_of(sh)
	if not form.is_empty():
		var lead: Dictionary = g._formation_guide(sh)
		var is_guide: bool = not lead.is_empty() and str(lead["id"]) == str(sh["id"])
		var fm_name: String = str(g._formation_name(str(form["type"]))).to_upper()
		chips.append({"text": "%s%s" % [fm_name, "  LEAD" if is_guide else ""], "kind": "info", "tooltip": "Formation: %s (%s). Coordinated station-keeping for mutual PD & fire control." % [fm_name, "Formation Guide" if is_guide else "Follower"]})
	var bridge: Dictionary = g._bridge_state(sh)
	if not bool(bridge["gone"]) and bool(bridge["impaired"]):
		var b_pen: int = int(bridge["penalty"])
		chips.append({"text": "BRIDGE %+d" % b_pen, "kind": "warn", "tooltip": "Bridge damaged: %+d modifier to command checks and fire-control coordination." % b_pen})
	if DamageResolverType.uses_book_model(sh):
		var si_track: Array = sh["data"].get("internals", {}).get("structural_integrity", [])
		var si_left: int = maxi(0, si_track.size() - int(sh.get("si_hits", 0)))
		var si_kind: String = "info"
		if si_left * 3 <= si_track.size():
			si_kind = "bad"
		elif si_left * 3 <= si_track.size() * 2:
			si_kind = "warn"
		chips.append({"text": "SI %d/%d" % [si_left, si_track.size()], "kind": si_kind, "tooltip": "Structural Integrity (SI): %d / %d intact. Reaching 0 breaks the ship's spine." % [si_left, si_track.size()]})
		var port: int = DamageResolverType.sidewall_value(sh, "port")
		var stbd: int = DamageResolverType.sidewall_value(sh, "starboard")
		chips.append({"text": "SW P%+d  S%+d" % [port, stbd], "kind": "warn" if mini(port, stbd) < 0 else "info", "tooltip": "Sidewall Strength (SW): Port %+d · Starboard %+d hit-roll modifier against incoming beams & missiles." % [port, stbd]})
	return chips


# Build 97: Crew section of the ship card with full 4-tier tooltips (CO/Character, Officer, Crew, Ship).
func _co_card_data(sh: Dictionary) -> Dictionary:
	var cap: Dictionary = sh.get("captain", {})
	if cap.is_empty():
		return {}
	var hostile_sh: bool = bool(g._is_hostile(sh))
	var co_known: bool = (not hostile_sh) or str(g.state) == "over" or bool(cap.get("known", false))
	if not co_known:
		return {}
	var side_ships: Array = g.hostiles if hostile_sh else g.friendlies
	var rank_str: String = str(g._captain_rank(sh, side_ships))
	var pname_id: String = str(cap.get("personality", "steady"))
	var pname: String = OfficerPersonalityType.display_name(pname_id)
	var blurb: String = str(OfficerPersonalityType.field(pname_id, "blurb"))
	var cid: String = str(cap.get("character_id", ""))
	var rchar: Dictionary = OfficerTraitsType.character_info(cid)
	var is_rare: bool = not rchar.is_empty()
	var cas: String = str(cap.get("casualty", ""))
	var tip_lines: PackedStringArray = PackedStringArray()
	tip_lines.append("[CHARACTER / CO] %s %s" % [rank_str, str(cap.get("name", ""))])
	tip_lines.append("Personality: %s — %s" % [pname, blurb])
	var aura_prof: Dictionary = OfficerPersonalityType.flagship_aura_profile(pname_id)
	tip_lines.append("Flagship Aura (within %d hx): %s (%s)" % [int(OfficerPersonalityType.FLAGSHIP_AURA_RANGE), str(aura_prof.get("name", "Steady Hand")), str(aura_prof.get("short", ""))])
	if OfficerPersonalityType.can_trigger_command_moment(cap):
		tip_lines.append("Command Moments: Unlocked (Veteran/Elite CO — Rally, Surge, Second Wind)")
	else:
		tip_lines.append("Command Moments: Locked (requires Veteran/Elite CO or 3+ battles)")
	if is_rare:
		tip_lines.append("Rarity: %s" % str(rchar.get("rarity", "Rare")))
		tip_lines.append("Perk: %s" % str(rchar.get("perk", "")))
		tip_lines.append("Drawback: %s" % str(rchar.get("drawback", "")))
	if cas == "wia":
		tip_lines.append("Status: Wounded on the bridge (character perk offline this battle).")
	elif cas == "acting":
		tip_lines.append("Status: Acting CO (assumed command after CO fell on the bridge).")
	var sh_fac: String = str(g._tactical_ship_faction(sh))
	var cname: String = str(cap.get("name", "Captain"))
	var pid: String = str(cap.get("portrait_id", ""))
	if pid == "":
		pid = PortraitLibraryType.assign_officer_portrait_id(sh_fac, "CO", cid, cname)
	var doss_stats: Array = ["Personality: %s — %s" % [pname, blurb]]
	if is_rare:
		doss_stats.append("Perk: %s" % str(rchar.get("perk", "")))
		doss_stats.append("Drawback: %s" % str(rchar.get("drawback", "")))
	if cas != "":
		doss_stats.append({"text": "Bridge Status: %s" % ("Wounded (WIA)" if cas == "wia" else "Acting CO"), "color": Color(1.0, 0.45, 0.38)})
	var doss: Dictionary = {
		"title": "%s %s" % [rank_str, cname],
		"subtitle": "CO · %s" % str(g._shown_name(sh)),
		"portrait_caption": "WIA" if cas == "wia" else (str(rchar.get("rarity", "Rare")) if is_rare else pname),
		"stats": doss_stats,
		"show_battle_record": true,
		"battles_total": int(cap.get("battles", (cap.get("battle_record", []) as Array).size())),
		"battle_record": Array(cap.get("battle_record", [])),
	}
	var adm_out: Dictionary = {}
	var adm_src: Dictionary = g.active_hostile_admiral if hostile_sh else g.active_friendly_admiral
	if not adm_src.is_empty():
		var aname: String = str(adm_src.get("name", "Admiral"))
		var arank: String = str(adm_src.get("rank", "Adm."))
		var apid: String = str(adm_src.get("portrait_id", ""))
		if apid == "":
			apid = PortraitLibraryType.assign_officer_portrait_id(sh_fac, "ADMIRAL", "", aname)
		adm_out = {
			"name": "%s %s" % [arank, aname],
			"portrait_id": apid,
			"faction": sh_fac,
			"scarred": bool(adm_src.get("scarred", false)),
			"is_spotlight": true,
			"casualty": str(adm_src.get("casualty", "")),
			"dossier": {
				"title": "%s %s" % [arank, aname],
				"subtitle": "Task Force Commander",
				"portrait_caption": str(adm_src.get("trait_name", adm_src.get("trait", "Flag Officer"))),
				"stats": ["Command Doctrine: %s" % str(adm_src.get("trait_name", adm_src.get("trait", "Steady")))],
				"show_battle_record": true,
				"battles_total": int(adm_src.get("battles", (adm_src.get("battle_record", []) as Array).size())),
				"battle_record": Array(adm_src.get("battle_record", [])),
			},
		}
	return {
		"known": true,
		"label": "%s %s" % [rank_str, cname],
		"personality": pname,
		"rare": is_rare,
		"casualty": cas,
		"portrait_id": pid,
		"faction": sh_fac,
		"scarred": bool(cap.get("scarred", false)),
		"is_spotlight": bool(cap.get("is_spotlight", false)) or is_rare,
		"dossier": doss,
		"admiral": adm_out,
		"tooltip": "\n".join(tip_lines),
	}


func _crew_card_data(sh: Dictionary) -> Dictionary:
	var co_data: Dictionary = _co_card_data(sh)
	if bool(g._is_hostile(sh)) and str(g.state) != "over":
		return {"known": false, "co": co_data}
	var officers: Array = []
	for role in g.GRADE_ROLES:
		var role_s: String = str(role)
		var eff_grade: String = str(g._grade(sh, role_s))
		var off: Dictionary = g.wardroom_campaign_ops._officer(sh, role_s)
		var oname: String = "Ship's Company" if role_s == "CREW" else str(off.get("name", "Assigned Officer"))
		var cas: String = str(off.get("casualty", ""))
		var o_traits: Array = Array(off.get("traits", []))
		var has_good: bool = false
		var has_bad: bool = false
		var tip_lines: PackedStringArray = PackedStringArray()
		tip_lines.append("[%s] %s — %s" % [role_s, OfficerTraitsType.role_title(role_s), oname])
		tip_lines.append("Grade: %s (%s)" % [str((g.GRADE_NAMES as Dictionary).get(eff_grade, eff_grade)), OfficerTraitsType.role_grade_effect(role_s, eff_grade)])
		if not bool(g._is_hostile(sh)) and not off.is_empty():
			tip_lines.append("Career: %d / %d XP · %d battles" % [int(off.get("xp", 0)), CampaignStateType.XP_PER_GRADE, int(off.get("battles", 0))])
		if cas != "":
			tip_lines.append("Status: %s on the bridge (deputy at -1 grade; officer traits offline)" % ("KIA" if cas == "kia" else "WIA"))
		for tid in o_traits:
			var tinfo: Dictionary = OfficerTraitsType.trait_info(str(tid))
			if tinfo.is_empty():
				continue
			if bool(tinfo["good"]):
				has_good = true
			else:
				has_bad = true
			tip_lines.append("Officer Trait — %s: %s" % [str(tinfo["name"]), str(tinfo["effect"])])
		officers.append({
			"role": role_s,
			"grade": eff_grade,
			"casualty": cas,
			"has_good_trait": has_good and cas == "",
			"has_bad_trait": has_bad and cas == "",
			"tooltip": "\n".join(tip_lines),
		})
	var traits: Array = []
	var ship_traits_tbl: Dictionary = g.SHIP_TRAITS
	for trait_id in sh.get("traits", []):
		var tid_s: String = str(trait_id)
		if ship_traits_tbl.has(tid_s):
			var tdef: Dictionary = ship_traits_tbl[tid_s]
			var scope_s: String = str(tdef.get("scope", "crew"))
			var scope_hdr: String = "SHIP HULL TRAIT" if scope_s == "ship" else "CREW TRAIT"
			var tip_s: String = "[%s] %s\nEffect: %s\nHow: %s" % [scope_hdr, str(tdef["name"]), str(tdef["effect"]), str(g._trait_how(tid_s))]
			traits.append({
				"name": str(tdef["name"]),
				"scope": scope_s,
				"good": bool(tdef["good"]),
				"tooltip": tip_s,
			})
	return {
		"known": true,
		"co": co_data,
		"alert": str((g.ALERT_TAGS as Dictionary).get(g._alert(sh), "")),
		"stamina": float(g._stamina(sh)),
		"worn": int(g._alert_level_mod(sh)) < 0,
		"officers": officers,
		"traits": traits,
	}


# Build 94: boarding status snapshot for the ship card (active fight, inbound craft, or prize crew).
func _boarding_card_data(sh: Dictionary) -> Dictionary:
	var in_craft: int = 0
	var in_marines: int = 0
	var in_eta: float = INF
	var in_side: String = "friendly"
	var sid: String = str(sh["id"])
	for bc in g.boarding_craft:
		if str(bc.get("target_id", "")) == sid and str(bc.get("mode", "")) == "attack":
			in_craft += 1
			in_marines += int(bc.get("marines", 0))
			in_side = str(bc.get("side", "friendly"))
			var d: float = Vector2(bc["pos"]).distance_to(Vector2(sh["pos"]))
			var spd: float = maxf(0.1, float(BoardingType.CRAFT_SPEED))
			in_eta = minf(in_eta, d / spd)
	if sh.has("boarding"):
		var f: Dictionary = sh["boarding"]
		var br_st: Dictionary = g._bridge_state(sh)
		var crippled: bool = bool(sh["alive"]) and (bool(br_st["gone"]) or float(g._remaining_impeller_fraction(sh)) <= 0.0)
		var bonus_str: String = BoardingType.bonus_reason(bool(sh.get("struck", false)), crippled, bool(f.get("surprised", false)))
		return {
			"mode": "active",
			"side": str(f.get("side", "friendly")),
			"control": float(f.get("control", 0.0)),
			"marines": roundi(float(f.get("marines", 0.0))),
			"defenders": roundi(float(sh.get("defenders_left", 0.0))),
			"bonus": bonus_str,
			"next_s": maxf(0.0, float(f.get("next_t", float(g.game_time))) - float(g.game_time)),
			"inbound_craft": in_craft,
			"inbound_marines": in_marines,
		}
	if bool(sh.get("captured", false)):
		var holdout_left: float = maxf(0.0, float(sh.get("holdout_until", 0.0)) - float(g.game_time))
		return {
			"mode": "captured",
			"captured_by": str(sh.get("captured_by", "friendly")),
			"side": str(sh.get("captured_by", "friendly")),
			"prize_crew": roundi(float(sh.get("prize_crew", 0.0))),
			"holdouts": roundi(float(sh.get("holdouts", 0.0))) if holdout_left > 0.0 else 0,
			"holdout_left": holdout_left,
			"inbound_craft": in_craft,
		}
	if in_craft > 0:
		return {
			"mode": "inbound",
			"side": in_side,
			"inbound_craft": in_craft,
			"inbound_marines": in_marines,
			"inbound_eta": 0.0 if in_eta == INF else in_eta,
		}
	return {}


func _ship_status_text(sh: Dictionary) -> String:
	if not bool(sh["alive"]):
		if bool(sh.get("captured", false)):
			return "CAPTURED"
		if bool(sh.get("struck", false)):
			return "STRUCK COLORS"
		return "EXPLODED" if bool(sh.get("exploded", false)) else "DESTROYED"
	var disabled: String = str(g._disabled_reason(sh))
	var parts: PackedStringArray = PackedStringArray(["DISABLED" if disabled != "" else "OPERATIONAL"])
	if not bool(g._is_hostile(sh)):
		# Short tags for officers who are not Average, e.g. "EWO+ HELM-" (+ Veteran, ++ Elite, - Poor).
		var tags: PackedStringArray = PackedStringArray()
		for role in g.GRADE_ROLES:
			var role_s: String = str(role)
			var gr: String = str(g._grade(sh, role_s))
			if gr != "AVG":
				tags.append(role_s + str({"POOR": "-", "VETERAN": "+", "ELITE": "++"}.get(gr, "")))
		if not tags.is_empty():
			parts.append(" ".join(tags))
		parts.append("%s %d%%%s" % [str((g.ALERT_TAGS as Dictionary).get(g._alert(sh), "")), int(round(float(g._stamina(sh)))), "  WORN OUT" if int(g._alert_level_mod(sh)) < 0 else ""])
		var faura: Dictionary = g._flagship_aura_for(sh)
		if bool(faura.get("active", false)):
			if bool(faura.get("is_flagship", false)):
				parts.append("★ FLAG AURA: %s" % str(faura.get("name", "")))
			else:
				parts.append("AURA: %s" % str(faura.get("name", "")))
		var cm_act: Dictionary = g._active_command_moment(sh)
		if not cm_act.is_empty():
			parts.append("[%s]" % str(cm_act.get("label", "")))
	var bridge: Dictionary = g._bridge_state(sh)
	if not bool(bridge["gone"]) and bool(bridge["impaired"]):
		parts.append("BRIDGE %+d" % int(bridge["penalty"]))
	if DamageResolverType.uses_book_model(sh):
		var si_track: Array = sh["data"].get("internals", {}).get("structural_integrity", [])
		parts.append("SI %d/%d" % [maxi(0, si_track.size() - int(sh.get("si_hits", 0))), si_track.size()])
		parts.append("SW P%+d S%+d" % [DamageResolverType.sidewall_value(sh, "port"), DamageResolverType.sidewall_value(sh, "starboard")])
	var rolling: bool = float(sh.get("wedge_roll_left", 0.0)) > 0.0
	if bool(sh.get("coast", false)):
		parts.append("COASTING")
	if StealthType.is_dark(sh) and not bool(g._is_hostile(sh)):
		parts.append("DARK")
	elif StealthType.is_waking(sh) and not bool(g._is_hostile(sh)):
		parts.append("WAKING %ds" % int(ceil(StealthType.ready_left(sh, float(g.game_time)))))
	if bool(sh.get("escort_ok", false)):
		parts.append("ESCORTING")
	if rolling:
		parts.append("ROLLING")
	elif str(sh.get("wedge_side", "")) != "":
		parts.append("WEDGE %s" % ("PORT" if str(sh["wedge_side"]) == "port" else "STBD"))
	return "  ".join(parts)


# Snapshot for the salvo card: plain values only.
func _salvo_card_data(m: Dictionary) -> Dictionary:
	var target: Dictionary = m.get("target", {})
	var distance: float = Vector2(m.get("pos", Vector2.ZERO)).distance_to(Vector2(target.get("pos", Vector2.ZERO)))
	var powered: bool = bool(m.get("powered", true))
	var exhausted: bool = bool(m.get("drive_exhausted", false))
	var remaining: float = float(m.get("powered_seconds_remaining", 0.0))
	var maximum: float = float(m.get("powered_seconds_max", 0.0))
	var available: float = remaining if powered else maximum
	var msl_speed: float = float(g.MISSILE_SPEED)
	var required: float = MissileControllerType.estimated_powered_time(distance, msl_speed)
	var flight_state: String = "POWERED" if powered else ("DRIVE EXHAUSTED" if exhausted else "BALLISTIC COAST")
	if int(m.get("link_id", 0)) > 0 and not bool(m.get("link_merged", false)):
		flight_state = "RV WAITING" if bool(m.get("rv_waiting", false)) else "TO RENDEZVOUS"
	elif bool(m.get("linked", false)):
		flight_state = "LINKED, " + flight_state
	if bool(m.get("lost", false)):
		flight_state = "LOST, DRIFTING"
	elif int(m.get("retargeted", 0)) > 0:
		flight_state += ", RETARGETED"
	var contact: String = "OWN SALVO"
	if bool(g._is_hostile_salvo(m)):
		contact = str(g.contact_manager.quality_name("friendly", "salvo-%d" % int(m["id"])))
	var activation_in: float = -1.0
	if not powered and not exhausted:
		activation_in = maxf(0.0, float(m.get("activation_time", 0.0)) - float(g.game_time))
	return {
		"id": int(m["id"]),
		"owner": str(m.get("owner", "")),
		"target": str(g._shown_name(target)),
		"side": str(m.get("side", "friendly")),
		"state": flight_state,
		"count": int(m.get("n", 0)), "count_initial": int(m.get("n_initial", m.get("n", 0))),
		"endurance_remaining": remaining if powered else 0.0, "endurance_max": maximum,
		"available": available, "required": required,
		"reachable": MissileControllerType.can_reach(distance, available, msl_speed),
		"distance": distance, "distance_max": float(g.start_range),
		"eta": distance / msl_speed,
		"activation_in": activation_in,
		"probe": bool(m.get("probe", false)),
		"missile_type": str(m.get("missile_type", "standard")),
		"ballistic": not powered and not exhausted,
		"contact": contact,
	}


func _salvo_card_sig(m: Dictionary) -> String:
	var target: Dictionary = m.get("target", {})
	var dist: float = Vector2(m.get("pos", Vector2.ZERO)).distance_to(Vector2(target.get("pos", Vector2.ZERO)))
	var powered: bool = bool(m.get("powered", true))
	var exhausted: bool = bool(m.get("drive_exhausted", false))
	var act_in: float = maxf(0.0, float(m.get("activation_time", 0.0)) - float(g.game_time)) if (not powered and not exhausted) else -1.0
	var cq: int = int(g.contact_manager.quality("friendly", "salvo-%d" % int(m["id"]))) if bool(g._is_hostile_salvo(m)) else -1
	return "%d|%d|%d|%s|%s|%s|%d|%d|%s|%s|%s|%s|%d|%.1f|%.1f|%.1f|%s" % [
		int(m["id"]), int(m.get("n", 0)), int(m.get("n_initial", 0)),
		"1" if powered else "0", "1" if exhausted else "0", "1" if bool(m.get("lost", false)) else "0",
		int(m.get("retargeted", 0)), int(m.get("link_id", 0)),
		"1" if bool(m.get("link_merged", false)) else "0", "1" if bool(m.get("rv_waiting", false)) else "0",
		"1" if bool(m.get("linked", false)) else "0", str(m.get("missile_type", "standard")),
		cq, snappedf(float(m.get("powered_seconds_remaining", 0.0)), 0.1),
		snappedf(dist, 0.2), snappedf(act_in, 0.1), str(g._shown_name(target)),
	]


func _ship_card_sig(sh: Dictionary) -> String:
	var gt: float = float(g.game_time)
	var ticking: bool = float(sh.get("cm_ready_at", 0.0)) > gt or float(sh.get("ecm_ready_at", 0.0)) > gt or bool(g._sensors_fouled(sh)) or SilentRunningType.is_waking(sh) or StealthType.is_waking(sh) or float(sh.get("wedge_roll_left", 0.0)) > 0.0 or sh.has("boarding") or (bool(sh.get("captured", false)) and gt < float(sh.get("holdout_until", 0.0)))
	if not ticking:
		for launcher in sh.get("launcher_boxes", []):
			if float((launcher as Dictionary)["ready_at"]) > gt:
				ticking = true
				break
	if not ticking:
		for box in sh.get("pd_boxes", []):
			if float((box as Dictionary)["ready_at"]) > gt:
				ticking = true
				break
	var sw_lost: Dictionary = sh.get("sidewall_lost", {})
	var pd_lost_tot: int = 0
	for pv in (sh.get("pd_lost", {}) as Dictionary).values():
		pd_lost_tot += int(pv)
	var b_sig: String = ""
	if sh.has("boarding"):
		var bf: Dictionary = sh["boarding"]
		b_sig = "%s:%.0f:%.0f:%.0f" % [str(bf.get("side", "")), float(bf.get("control", 0.0)), float(bf.get("marines", 0.0)), float(sh.get("defenders_left", 0.0))]
	return "%s|%s|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%.2f|%d|%d|%s|%d|%s|%s|%s|%s|%d|%d|%d|%d|%s|%s|%d|%d|%d|%d|%d|%d|%d|%s|%s|%d" % [
		str(sh["id"]), str(g.state), int(g._id_stage(sh)),
		1 if bool(sh["alive"]) else 0, 1 if bool(sh.get("struck", false)) else 0,
		1 if bool(sh.get("captured", false)) else 0, 1 if bool(sh.get("withdrawn", false)) else 0,
		1 if bool(sh.get("exploded", false)) else 0,
		int(sh["hull"]), int(sh["magazine"]), int(sh["cm_magazine"]),
		int(sh.get("launchers_lost", 0)), int(sh.get("si_hits", 0)),
		snappedf(Vector2(sh["vel"]).length(), 0.01),
		(g.queue as Array).size(), int(g.next_order_id), str(sh.get("alert", "")), roundi(float(sh.get("stamina", 100.0))),
		str(sh.get("wedge_side", "")), str(sh.get("standing_order", "none")),
		str(sh.get("auto_wedge", "manual")), str(g._group_badge(sh)),
		1 if bool(sh.get("coast", false)) else 0, 1 if bool(sh.get("overthrust", false)) else 0,
		EngineeringOpsType.DC_PRIORITIES.find(EngineeringOpsType.dc_priority(sh)) * 64 + EngineeringOpsType.DC_TRIAGE_MODES.find(EngineeringOpsType.dc_triage_mode(sh)) * 16 + (sh.get("jury_rigs", []) as Array).size(), int(sh.get("formation_id", 0)),
		SilentRunningType.mode(sh), StealthType.mode(sh) + "|" + DefenseResolverType.ew_mode(sh) + "|" + DefenseResolverType.decoy_mode(sh),
		int(sh.get("craft_left", 0)), (g.boarding_craft as Array).size(),
		int(sw_lost.get("port", 0)), int(sw_lost.get("starboard", 0)), pd_lost_tot,
		int(sh.get("pods_left", 0)), int(sh.get("pod_roll_rate", 0)),
		str(g._disabled_reason(sh)), b_sig + ("|qd:%d|qa:%d|ld:%s|lr:%d|lc:%d" % [1 if QShipOpsType.is_disguised(sh) else 0, int(sh.get("q_alpha_cycles", 0)), str(sh.get("lac_doctrine", "")), 1 if bool(sh.get("lac_rtb", false)) else 0, 1 if bool(sh.get("lac_alpha_coherent", false)) else 0]), int(floor(gt * 10.0)) if ticking else 0,
	]


func _update_info() -> void:
	var selected_salvo: Dictionary = g._find_salvo(g.selected_id)
	if str(g.selection_focus) == "salvo" and not selected_salvo.is_empty() and not bool(selected_salvo.get("dead", false)):
		g.ship_card.visible = false
		g.salvo_card.visible = true
		var s_sig: String = _salvo_card_sig(selected_salvo)
		if s_sig != str(g.last_salvo_card_sig):
			g.last_salvo_card_sig = s_sig
			g.salvo_card.set_data(_salvo_card_data(selected_salvo))
		return
	if str(g.selected_ship) == "":
		g.ship_card.visible = false
		g.salvo_card.visible = false
		return
	var sh: Dictionary = g._ship(g.selected_ship)
	if sh.is_empty():
		g.ship_card.visible = false
		g.salvo_card.visible = false
		return
	g.salvo_card.visible = false
	g.ship_card.visible = true
	var c_sig: String = _ship_card_sig(sh)
	if c_sig != str(g.last_ship_card_sig):
		g.last_ship_card_sig = c_sig
		g.ship_card.set_data(_ship_card_data(sh))


func _update_status() -> void:
	_update_info()
	var st: String = str(g.state)
	var rep_mode: bool = bool(g.replay_mode)
	var sel: Dictionary = g._find_salvo(g.selected_id)
	var incoming_items: Array = []
	var msl_speed: float = float(g.MISSILE_SPEED)
	for m in g.missiles:
		if not bool(m["dead"]) and not bool(m.get("lost", false)) and bool(g._is_hostile_salvo(m)) and bool(g._detected(m)):
			var m_tgt: Dictionary = m.get("target", {})
			if m_tgt.is_empty():
				continue
			var eta: float = Vector2(m["pos"]).distance_to(Vector2(m_tgt.get("pos", Vector2.ZERO))) / msl_speed
			incoming_items.append({"id": int(m["id"]), "n": int(m["n"]), "eta": eta, "surprise": bool(m.get("surprise", false))})
	incoming_items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["eta"]) < float(b["eta"]))
	var incoming: PackedStringArray = PackedStringArray()
	for inc in incoming_items:
		incoming.append("#%d %d msl %.0fs%s" % [int(inc["id"]), int(inc["n"]), float(inc["eta"]), " SURPRISE" if bool(inc["surprise"]) else ""])
	var shown_inc: PackedStringArray = PackedStringArray()
	var max_inline: int = mini(incoming.size(), 5)
	for ii in range(max_inline):
		shown_inc.append(incoming[ii])
	var inc_summary: String = ""
	if incoming.size() > 0:
		var more_str: String = " (+%d more)" % (incoming.size() - max_inline) if incoming.size() > max_inline else ""
		inc_summary = "%d salvos: %s%s" % [incoming.size(), " · ".join(shown_inc), more_str]
	if not sel.is_empty():
		g.selected_label.text = "#%d (%d msl)" % [int(sel["id"]), int(sel["n"])] + (("  |  " + inc_summary) if inc_summary != "" else "")
	else:
		g.selected_label.text = inc_summary
	g.selected_label.tooltip_text = "Incoming salvos (sorted by ETA):\n" + "\n".join(incoming) if not incoming.is_empty() else ""
	# The incoming row only shows while there is something incoming (or stays visible inside the POINT DEF drawer).
	var is_cm_pause: bool = st == "pause" and str(g.get("pause_reason")) == "countermissile decision"
	var has_incoming: bool = not incoming.is_empty() or not sel.is_empty() or is_cm_pause
	if g.cm_section_panel != null:
		g.cm_section_panel.visible = true if g.orders_drawer_panel != null else has_incoming
	g.time_label.text = "T+%.1f" % float(g.time_slider.value)
	g.throttle_label.text = str(g._throttle_readout())
	if g.missile_type_option != null:
		var grp_ships: Array = g._launch_group_ships()
		if not grp_ships.is_empty():
			for mi in range(MissileTypesType.ORDER.size()):
				var mt_id: String = str(MissileTypesType.ORDER[mi])
				var cnt_m: int = 0
				for g_entry in grp_ships:
					var g_ship: Dictionary = g_entry["ship"]
					var g_sid: String = str(g_ship["id"])
					cnt_m += maxi(0, MissileTypesType.stock_of(g_ship, mt_id) - int(g._reserved_missiles_of_type(g_sid, mt_id)))
				g.missile_type_option.set_item_text(mi, "%s (%d)" % [MissileTypesType.display_name(mt_id), cnt_m])
	if st != "exec":
		g._refresh_group_chips()
		g._refresh_new_game_button()
		g._style_replay_section(rep_mode)
	g._refresh_pod_controls()
	g._refresh_lac_controls()
	g._refresh_qship_controls()
	g._refresh_timeline()
	var active_f: Dictionary = g._active_friendly()
	var estimate_target: Dictionary = g._target_of(active_f)
	if st == "plan" and bool(active_f.get("alive", false)) and not estimate_target.is_empty():
		var estimate_shooter: Dictionary = active_f
		var group_capacity: int = 0
		if g.sync_mode_option.selected == 1:
			for entry in g._launch_group_ships():
				var plan: Dictionary = g._impact_plan_for_ship(entry["ship"])
				if bool(plan["feasible"]) and bool(plan["within_cycle"]) and bool(plan["within_endurance"]):
					group_capacity += int(g._ship_launch_capacity_at(entry["ship"], float(plan["launch_delay"])))
		else:
			group_capacity = int(g._group_launch_capacity_at(float(g.time_slider.value)))
		g._sync_launch_spin(group_capacity, false)
		var bear_plan: Dictionary = g._tubes_bearing(estimate_shooter, estimate_target, float(estimate_shooter.get("plan_facing", estimate_shooter["facing"])))
		var est_n: int = int(g.launch_spin.value) if (bool(g.off_bore_check.button_pressed) or g.sync_mode_option.selected == 2) else mini(int(g.launch_spin.value), int(bear_plan["count"]))
		var e: Dictionary = g._estimate(estimate_shooter, estimate_target, est_n)
		var cm_cost: int = int(g._cm_cost(int(g.cm_spin.value)))
		var cm_reserved: int = int(g._reserved_countermissiles(str(estimate_shooter["id"])))
		var cm_available: int = maxi(0, int(estimate_shooter["cm_magazine"]) - cm_reserved)
		var cm_ready_at_selected: bool = float(estimate_shooter.get("cm_ready_at", 0.0)) <= float(g.game_time) + float(g.time_slider.value) and not bool(g._cm_order_conflicts(str(estimate_shooter["id"]), float(g.time_slider.value)))
		var endurance: float = MissileControllerType.powered_endurance_for_size(int(estimate_shooter["missile_size"]))
		var powered_needed: float = MissileControllerType.estimated_powered_time(float(g._range()), msl_speed)
		# Only the numbers that change a firing decision; the time is on the time bar, the CM
		# numbers appear when a salvo is incoming, and warnings turn their tile amber.
		var cm_visible: bool = has_incoming
		var estimate_tiles: Array = [
			{"label": "SALVO", "value": "%d / %d   MQL %d" % [int(g.launch_spin.value), group_capacity, int(e["mql"])]},
			{"label": "TUBES BEAR", "value": "%d / %d%s" % [int(bear_plan["count"]), int(bear_plan["total"]), " +off" if bool(g.off_bore_check.button_pressed) else ""], "warn": int(bear_plan["count"]) < int(g.launch_spin.value) and not bool(g.off_bore_check.button_pressed)},
			{"label": "HITS > THROUGH", "value": "~%d > ~%d   %d%%%s" % [int(e["hits"]), int(e["through"]), int(round(float(e["chance"]) * 100.0)), " wedge" if bool(e["wedge"]) else ""], "warn": int(e["through"]) == 0 and int(e["hits"]) > 0},
		]
		if cm_visible:
			estimate_tiles.append({"label": "CM %d%%" % int(g.cm_spin.value), "value": "%d of %d   ~%.1f kills" % [cm_cost, cm_available, float(g._cm_probable(estimate_shooter, float(g.cm_spin.value)))], "warn": not cm_ready_at_selected})
		var tot_auto_coasted: bool = false
		var impact_summary: String = ""
		if g.sync_mode_option.selected == 1:
			var cur_plan: Dictionary = g._impact_plan_for_ship(estimate_shooter)
			if bool(cur_plan["feasible"]) and bool(cur_plan["within_cycle"]) and bool(cur_plan["within_endurance"]) and str(cur_plan.get("stagger_mode", "")) == "coast":
				tot_auto_coasted = true
			impact_summary = str(g._impact_plan_summary())
		if not bool(g.ballistic_check.button_pressed) and powered_needed > endurance and not tot_auto_coasted:
			estimate_tiles.append({"label": "POWER SHORT", "value": "%.0f / %.0f s" % [endurance, powered_needed], "warn": true})
		if g.sync_mode_option.selected == 1:
			var tot_warn: bool = ("OUT OF FUEL" in impact_summary) or ("TOO FAR" in impact_summary) or ("LATE" in impact_summary) or ("UNAVAILABLE" in impact_summary)
			estimate_tiles.append({"label": "ToT SYNC", "value": impact_summary, "warn": tot_warn})
		elif g.sync_mode_option.selected == 2:
			var link_ok: int = 0
			var link_group: Array = g._launch_group_ships()
			var link_all: int = link_group.size()
			for l_entry in link_group:
				if LightSpeedType.lag_seconds(Vector2(l_entry["ship"]["pos"]).distance_to(Vector2(estimate_shooter["pos"]))) <= float(g.LINK_MAX_COORD_S):
					link_ok += 1
			estimate_tiles.append({"label": "LINKED SALVO", "value": "%d/%d ships in comms" % [link_ok, link_all], "warn": link_ok < 2})
		g.estimate_strip.set_tiles((g._phase_tiles() as Array) + estimate_tiles)
	elif st == "plan" and bool(active_f.get("alive", false)):
		# Build 82: no contact (blind fire): still show how many tubes are ready and the salvo size.
		var blind_capacity: int = int(g._group_launch_capacity_at(float(g.time_slider.value)))
		g._sync_launch_spin(blind_capacity, false)
		var tubes_ready: int = 0
		var tubes_total: int = 0
		var ammo_left: int = 0
		for entry in g._launch_group_ships():
			var tube_ship: Dictionary = entry["ship"]
			tubes_ready += (g._reserve_launchers(tube_ship, 999, float(g.time_slider.value)) as Array).size()
			tubes_total += maxi(0, int(tube_ship["total_launchers"]) - int(tube_ship["launchers_lost"]))
			ammo_left += maxi(0, int(tube_ship["magazine"]) - int(g._reserved_missiles(str(tube_ship["id"]))))
		var blind_tiles: Array = [
			{"label": "SALVO", "value": "%d / %d   no contact" % [int(g.launch_spin.value), blind_capacity]},
			{"label": "TUBES READY", "value": "%d / %d" % [tubes_ready, tubes_total], "warn": tubes_ready == 0},
			{"label": "MISSILES", "value": "%d left" % ammo_left, "warn": ammo_left == 0},
		]
		g.estimate_strip.set_tiles((g._phase_tiles() as Array) + blind_tiles)
	else:
		g.estimate_strip.set_tiles(g._phase_tiles())
	g._refresh_roster()
	if rep_mode and g.replay_log != null:
		g.replay_label.text = "T+%.2f / %.2f" % [float(g.replay_time), float(g.replay_log.duration)]
	else:
		g.replay_label.text = "Last cycle ready" if not (g.replay_history as Array).is_empty() else "Replay unavailable"
	g.replay_review_btn.disabled = (g.replay_history as Array).is_empty() or st not in ["plan", "over"] or rep_mode
	g.replay_cycle_option.disabled = (g.replay_history as Array).is_empty() or rep_mode
	g.replay_reset_camera_btn.disabled = not rep_mode
	g.replay_exit_btn.disabled = not rep_mode
	g.replay_slider.editable = rep_mode
	g.replay_play_btn.disabled = not rep_mode
	g.replay_prev_btn.disabled = not rep_mode
	g.replay_next_btn.disabled = not rep_mode
	g.replay_start_btn.disabled = not rep_mode
	g.replay_end_btn.disabled = not rep_mode
	var is_cont_mode: bool = GameSettingsType.is_continuous_mode()
	if g.flow_mode_btn != null:
		g.flow_mode_btn.text = "MODE: LIVE" if is_cont_mode else "MODE: WEGO"
		g.flow_mode_btn.modulate = Color(0.50, 0.96, 0.78, 1.0) if is_cont_mode else Color(0.84, 0.90, 0.98, 1.0)
		g.flow_mode_btn.disabled = rep_mode
	if is_cont_mode:
		if st == "exec":
			g.commit_btn.text = "❚❚ Pause"
			g.commit_btn.tooltip_text = "Pause live battle immediately to issue or adjust fleet orders (hotkey: Space)."
			g.commit_btn.disabled = rep_mode
		elif st == "pause":
			g.commit_btn.text = "▶ Resume"
			g.commit_btn.tooltip_text = "Resume live battle execution (hotkey: Space)."
			g.commit_btn.disabled = rep_mode
		else:
			g.commit_btn.text = "▶ Resume" if str(g.pause_reason).strip_edges() != "" else "▶ Play"
			g.commit_btn.tooltip_text = "Run live battle continuously across 10s cycles. Press Space or click Pause anytime to issue orders."
			g.commit_btn.disabled = st != "plan" or rep_mode
	else:
		if st == "exec":
			g.commit_btn.text = "❚❚ Inspect"
			g.commit_btn.tooltip_text = "Pause mid-cycle to inspect battlespace or issue defensive reactions (hotkey: Space)."
			g.commit_btn.disabled = rep_mode
		else:
			g.commit_btn.text = "Commit 10 s"
			g.commit_btn.tooltip_text = "Run the next 10 s with the orders you have set. Amber buttons are what happens at the commit."
			g.commit_btn.disabled = st != "plan" or rep_mode
	if g.to_contact_btn != null:
		var app_on: bool = bool(g.approach_active)
		g.to_contact_btn.text = "■ Stop" if app_on else "▶ To Contact"
		g.to_contact_btn.disabled = rep_mode or (not app_on and (st != "plan" or g._approach_interrupt_reason() != ""))
	g.launch_btn.disabled = st != "plan" or rep_mode
	# Build 81: with no contact held by the firing ship(s), Fire aims a blind salvo at a point.
	var blind_now: bool = true
	for blind_entry in g._launch_group_ships():
		if not (blind_entry["ship"] as Dictionary).is_empty() and bool(g._held_any(blind_entry["ship"])):
			blind_now = false
			break
	g.launch_btn.text = "Aim blind..." if bool(g.blind_aiming) else ("Fire blind" if blind_now else "Fire")
	g._tint_button(g.launch_btn, Color(g.BLIND_AIM_COL) if bool(g.blind_aiming) else Color(0, 0, 0, 0))
	g.cm_btn.text = "Launch CM" if st != "plan" else "Queue CM"
	g.cm_btn.disabled = rep_mode
	g.resume_btn.disabled = st != "pause" or rep_mode
	g.resume_btn.visible = (not is_cont_mode) or (st == "pause")
	if g.drop_to_plan_btn != null:
		g.drop_to_plan_btn.visible = (not is_cont_mode) and (st == "pause") and (not rep_mode)
		g.drop_to_plan_btn.disabled = rep_mode
	g.thrust_slider.editable = (not rep_mode) and (st == "plan")
	g.launch_spin.editable = not rep_mode
	g.time_slider.editable = not rep_mode
	g.probe_check.disabled = rep_mode
	g.ballistic_check.disabled = rep_mode
	g.off_bore_check.disabled = rep_mode
	if g.broadside_btn != null:
		g.broadside_btn.disabled = rep_mode or st != "plan" or not bool(active_f.get("alive", false))
	if g.coast_btn != null:
		g.coast_btn.disabled = rep_mode or st != "plan" or not bool(active_f.get("alive", false))
		var helm_c: Dictionary = g._helm_ship()
		var is_coasting: bool = bool(helm_c.get("coast", false)) or bool(active_f.get("coast", false))
		g.coast_btn.text = "Hold Vector: ON" if is_coasting else "Hold Vector"
		g.coast_btn.modulate = Color(0.55, 0.95, 1.0, 1.0) if is_coasting else Color.WHITE
	if g.strike_btn != null:
		g.strike_btn.disabled = rep_mode or st != "plan" or not bool(active_f.get("alive", false))
	if g.withdraw_btn != null:
		var flag_ship: Dictionary = g._side_decider(g.friendlies)
		g.withdraw_btn.text = "Cancel withdrawal" if bool(g.withdraw_ops._any_withdrawing("friendly")) else "Withdraw fleet"
		g.withdraw_btn.disabled = rep_mode or st != "plan" or flag_ship.is_empty() or not bool(flag_ship["alive"])
	if g.demand_btn != null:
		var demand_wait: int = int(g.strike_ops._demand_wait())
		if bool(g.demand_queued):
			g.demand_btn.text = "Demand: queued"
		elif not (g.pending_demand as Dictionary).is_empty():
			g.demand_btn.text = "Awaiting reply"
		elif demand_wait > 0:
			g.demand_btn.text = "Demand in %d s" % demand_wait
		else:
			g.demand_btn.text = "Demand surrender"
		g.demand_btn.disabled = rep_mode or st != "plan" or not (g.pending_demand as Dictionary).is_empty() or (not bool(g.demand_queued) and (demand_wait > 0 or not bool(g._enemy_on_sensors())))
	if g.maneuver_btn != null:
		g.maneuver_btn.disabled = rep_mode or st != "plan" or not bool(active_f.get("alive", false))
		g.maneuver_option.disabled = rep_mode
	g.wait_arc_check.disabled = rep_mode
	g.activation_spin.editable = not rep_mode
	g.sync_mode_option.disabled = rep_mode
	g.impact_delay_spin.editable = not rep_mode
	if g.tot_auto_btn != null:
		g.tot_auto_btn.disabled = rep_mode or g.sync_mode_option.selected != 1
	g.early_btn.disabled = rep_mode
	g.middle_btn.disabled = rep_mode
	g.late_btn.disabled = rep_mode
	if g.cm_posture_option != null:
		var pf: Dictionary = active_f
		var want: int = ["manual", "light", "standard", "heavy", "custom"].find(str(pf.get("cm_posture", "manual")))
		if want >= 0 and g.cm_posture_option.selected != want:
			g.cm_posture_option.select(want)
		g.cm_posture_option.disabled = rep_mode
		if g.cm_rules_btn != null:
			g.cm_rules_btn.disabled = rep_mode
		g.cm_reserve_spin.set_value_no_signal(float(pf.get("cm_reserve", 0)))
		g.cm_reserve_spin.visible = str(pf.get("cm_posture", "manual")) != "custom"
		g.cm_cover_check.set_pressed_no_signal(bool(pf.get("cm_cover", false)))
		g.escort_check.set_pressed_no_signal(bool(pf.get("escort_partner", false)))
		g.escort_check.disabled = rep_mode
		if g.escort_pd_reserve_spin != null:
			g.escort_pd_reserve_spin.set_value_no_signal(float(pf.get("escort_pd_reserve", 0)))
			g.escort_pd_reserve_spin.editable = not rep_mode
		if g.escort_pd_cap_spin != null:
			g.escort_pd_cap_spin.set_value_no_signal(float(pf.get("escort_pd_cap", 0)))
			g.escort_pd_cap_spin.editable = not rep_mode
		if g.auto_wedge_option != null:
			var aw_i: int = ["manual", "aggressive", "balanced", "cautious"].find(str(pf.get("auto_wedge", "manual")))
			if aw_i >= 0 and g.auto_wedge_option.selected != aw_i:
				g.auto_wedge_option.select(aw_i)
			g.auto_wedge_option.disabled = rep_mode
		if g.standing_order_option != null:
			var so_i: int = ["none", "engage", "screen", "standoff"].find(str(pf.get("standing_order", "none")))
			if so_i >= 0 and g.standing_order_option.selected != so_i:
				g.standing_order_option.select(so_i)
			g.standing_order_option.disabled = rep_mode
		if g.standing_posture_option != null:
			var sp_i: int = ["aggressive", "balanced", "cautious"].find(str(pf.get("standing_posture", "balanced")))
			if sp_i >= 0 and g.standing_posture_option.selected != sp_i:
				g.standing_posture_option.select(sp_i)
			g.standing_posture_option.disabled = rep_mode
		if g.overthrust_check != null:
			g.overthrust_check.set_pressed_no_signal(bool(pf.get("overthrust", false)))
			g.overthrust_check.disabled = rep_mode
			var eng_g: String = str(g._grade(pf, "ENG"))
			var streak_o: int = maxi(0, int(pf.get("overthrust_streak", 0)))
			var drv_pct: int = roundi((EngineeringOpsType.overthrust_factor({"overthrust": true}, eng_g) - 1.0) * 100.0)
			var trn_pct: int = roundi((EngineeringOpsType.overthrust_turn_factor({"overthrust": true}, eng_g) - 1.0) * 100.0)
			var risk_pct: int = EngineeringOpsType.overthrust_burnout_chance(eng_g, streak_o)
			var hot_note: String = "\nThermal stress streak %d (+%d%% risk — rest 1 cycle to cool)." % [streak_o, streak_o * 10] if streak_o > 0 else ""
			g.overthrust_check.tooltip_text = "Emergency Overthrust (%s ENG): +%d%% speed/accel, +%d%% turn rate, %d%% burnout risk at cycle end.%s" % [eng_g, drv_pct, trn_pct, risk_pct, hot_note]
		if g.drive_prio_check != null:
			g.drive_prio_check.set_pressed_no_signal(EngineeringOpsType.dc_priority(pf) == "drive")
			g.drive_prio_check.disabled = rep_mode
		if g.dc_priority_option != null:
			var dc_idx: int = EngineeringOpsType.DC_PRIORITIES.find(EngineeringOpsType.dc_priority(pf))
			if dc_idx >= 0 and g.dc_priority_option.selected != dc_idx:
				g.dc_priority_option.select(dc_idx)
			g.dc_priority_option.disabled = rep_mode
		if g.dc_triage_option != null:
			var tm_idx: int = EngineeringOpsType.DC_TRIAGE_MODES.find(EngineeringOpsType.dc_triage_mode(pf))
			if tm_idx >= 0 and g.dc_triage_option.selected != tm_idx:
				g.dc_triage_option.select(tm_idx)
			g.dc_triage_option.disabled = rep_mode
		if g.missile_type_option != null:
			g.missile_type_option.disabled = rep_mode
		if g.carryover_check != null:
			g.carryover_check.disabled = rep_mode or st != "plan"
		g.cm_reserve_spin.editable = not rep_mode
		g.cm_cover_check.disabled = rep_mode
	if g.alert_option != null:
		var alert_index: int = (g.ALERT_LEVELS as Array).find(g._alert(active_f))
		if alert_index >= 0 and g.alert_option.selected != alert_index:
			g.alert_option.select(alert_index)
		g.alert_option.disabled = rep_mode or not bool(active_f.get("alive", false))
	if g.ping_btn != null:
		g._refresh_probe_buttons()
		var pinger: Dictionary = active_f
		var ping_queued: bool = bool(pinger.get("ping_queued", false))
		var ping_wait: int = int(g._ping_wait(pinger))
		if ping_wait > 0 and bool(pinger.get("alive", false)) and not ping_queued:
			g.ping_btn.text = "Ping %ds" % ping_wait
		else:
			g.ping_btn.text = "Ping"
		g._tint_button(g.ping_btn, Color(g.CMD_QUEUED_COL) if ping_queued else Color(0, 0, 0, 0))
		g.ping_btn.disabled = rep_mode or st != "plan" or not bool(pinger.get("alive", false)) or (not ping_queued and ping_wait > 0)
	if g.silent_btn != null:
		var quiet: Dictionary = active_f
		# Silent: violet "Go loud". Going loud: amber countdown. Loud: "Run silent".
		if SilentRunningType.is_silent(quiet):
			g.silent_btn.text = "Go loud"
			g.silent_btn.icon = g._icon("ping")
			g._tint_button(g.silent_btn, Color(g.CMD_SILENT_COL))
		elif SilentRunningType.is_waking(quiet):
			g.silent_btn.text = "Loud in %ds" % int(ceil(SilentRunningType.wake_left(quiet, float(g.game_time))))
			g.silent_btn.icon = g._icon("silent")
			g._tint_button(g.silent_btn, Color(g.CMD_QUEUED_COL))
		else:
			g.silent_btn.text = "Run silent"
			g.silent_btn.icon = g._icon("silent")
			g._tint_button(g.silent_btn, Color(0, 0, 0, 0))
		g.silent_btn.disabled = rep_mode or st != "plan" or not bool(quiet.get("alive", false))
	if g.ew_mode_option != null:
		var ew_idx: int = DefenseResolverType.EW_MODES.find(DefenseResolverType.ew_mode(active_f))
		if ew_idx >= 0 and g.ew_mode_option.selected != ew_idx:
			g.ew_mode_option.select(ew_idx)
		g.ew_mode_option.disabled = rep_mode or (st != "plan" and st != "pause") or not bool(active_f.get("alive", false))
	if g.decoy_mode_option != null:
		var dec_idx: int = DefenseResolverType.DECOY_MODES.find(DefenseResolverType.decoy_mode(active_f))
		if dec_idx >= 0 and g.decoy_mode_option.selected != dec_idx:
			g.decoy_mode_option.select(dec_idx)
		g.decoy_mode_option.disabled = rep_mode or (st != "plan" and st != "pause") or not bool(active_f.get("alive", false))
	if g.formation_option != null:
		var form: Dictionary = g._formation_of(active_f)
		var form_index: int = 0
		var form_types: Array = g.FORMATION_TYPES
		for i in range(form_types.size()):
			if str(form_types[i][0]) == str(form.get("type", "none")):
				form_index = i
		if g.formation_option.selected != form_index:
			g.formation_option.select(form_index)
		if not form.is_empty():
			g.formation_spacing_spin.set_value_no_signal(float(form["spacing"]))
		g.formation_option.disabled = rep_mode or st != "plan" or (g._living(g.friendlies) as Array).size() < 2
	# Replay: the row appears once a cycle has been recorded; the playback controls only while replaying.
	if g.replay_section_panel != null:
		g.replay_section_panel.visible = rep_mode
		for replay_control in [g.replay_start_btn, g.replay_prev_btn, g.replay_play_btn, g.replay_next_btn, g.replay_end_btn, g.replay_slider, g.replay_label, g.replay_speed_option, g.replay_reset_camera_btn, g.replay_exit_btn]:
			replay_control.visible = rep_mode
		g.replay_review_btn.visible = not rep_mode
		g.replay_event_detail.visible = rep_mode
	if g.wedge_option != null:
		var wf: Dictionary = active_f
		g.wedge_option.disabled = rep_mode or not bool(wf.get("alive", false))
		var wanted: int = ["", "port", "starboard"].find(str(wf.get("wedge_target", "")))
		if wanted >= 0 and g.wedge_option.selected != wanted:
			g.wedge_option.select(wanted)
	if g.tactical_hud_ops != null:
		g.tactical_hud_ops.refresh_orders_grid(incoming.size(), is_cm_pause)
