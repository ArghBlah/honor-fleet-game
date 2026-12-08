# Build 100: Live scenario runtime for set-piece & user-created scenarios.
# Handles terrain physics/sensors, neutral/VIP/suspicious traders on waypoint routes,
# crippled-ship crew rescue, captain inspection dialog, primary/optional win conditions, and map drawing.
extends RefCounted

const ScenarioDataType = preload("res://scripts/scenarios/scenario_data.gd")
const OfficerTraitsType = preload("res://scripts/combat/officer_traits.gd")

const NEBULA_SENSOR_MULT := 0.40
const ASTEROID_SENSOR_MULT := 0.55
const ASTEROID_MQL_PENALTY := 2
const INTERACT_RANGE := 22.0
const STATION_DOCK_RANGE := 16.0
const RESCUE_TRANSFER_S := 4.0

var g
var active: Dictionary = {}
var terrain: Array = []          # live copies of asteroid/nebula/station/jump_point
var traders: Array = []          # live moving neutral/vip/suspicious craft
var crippled_ships: Array = []   # live crippled hulks awaiting crew rescue
var objectives: Array = []       # [0] = primary, [1..] = optional
var primary_status := "active"   # "active" | "won" | "lost"
var scenario_end_reason := ""
var active_transfers: Array = [] # {"kind": "rescue"|"inspect", "ship_id", "target_id", "left": float}
var inspect_popup: PopupPanel
var inspect_target_id := ""
var inspect_ship_id := ""
var action_btn_rect := Rect2()
var action_btn_info := {}


func _init(host) -> void:
	g = host


func is_active() -> bool:
	return not active.is_empty()


func clear() -> void:
	active = {}
	terrain = []
	traders = []
	crippled_ships = []
	objectives = []
	primary_status = "active"
	scenario_end_reason = ""
	active_transfers = []
	action_btn_rect = Rect2()
	action_btn_info = {}


func load_scenario(sc: Dictionary) -> void:
	clear()
	if sc.is_empty():
		return
	active = sc.duplicate(true)
	for t_item in active.get("terrain", []):
		var kind := str(t_item.get("kind", ""))
		if kind == "minefield":
			continue   # spawned into g.minefields in spawn_minefields()
		var pdict: Dictionary = t_item.get("pos", {})
		var entry := {
			"id": str(t_item.get("id", "t_%d" % terrain.size())),
			"kind": kind,
			"name": str(t_item.get("name", kind.capitalize())),
			"pos": Vector2(float(pdict.get("x", 0.0)), float(pdict.get("y", 0.0))),
			"radius": float(t_item.get("radius", 20.0)),
		}
		if kind == "asteroid":
			# Deterministic rock offsets for crisp visuals
			var rocks: Array = []
			var r_rng := RandomNumberGenerator.new()
			r_rng.seed = hash(entry["id"])
			for _i in range(14):
				var ang := r_rng.randf_range(0.0, TAU)
				var rad := sqrt(r_rng.randf()) * float(entry["radius"]) * 0.88
				rocks.append({"off": Vector2.from_angle(ang) * rad, "sz": r_rng.randf_range(2.2, 5.2)})
			entry["rocks"] = rocks
		terrain.append(entry)
	for trader in active.get("traders", []):
		var wps: Array = []
		for wp in trader.get("waypoints", []):
			wps.append(Vector2(float(wp.get("x", 0.0)), float(wp.get("y", 0.0))))
		if wps.is_empty():
			wps.append(Vector2.ZERO)
		var truth := str(trader.get("suspicious_truth", "random"))
		if truth == "random":
			var pool := ["smuggler", "pirate", "innocent"]
			truth = str(pool[g.damage_rng.randi_range(0, pool.size() - 1)])
		var start_p: Vector2 = wps[0]
		var face := (Vector2(wps[1]) - start_p).angle() if wps.size() >= 2 else 0.0
		traders.append({
			"id": str(trader.get("id", "tr_%d" % traders.size())),
			"name": str(trader.get("name", "Merchant Vessel")),
			"role": str(trader.get("role", "neutral")),
			"truth": truth,
			"speed": float(trader.get("speed", 0.85)),
			"waypoints": wps,
			"wp_idx": 1 if wps.size() >= 2 else 0,
			"pos": start_p,
			"vel": Vector2.ZERO,
			"facing": face,
			"alive": true,
			"docked": false,
			"detained": false,
			"inspected": false,
			"spotted": str(trader.get("role", "neutral")) == "vip",
			"hull": 45,
			"hull_max": 45,
		})
	for crp in active.get("crippled_ships", []):
		var cp: Dictionary = crp.get("pos", {})
		crippled_ships.append({
			"id": str(crp.get("id", "crp_%d" % crippled_ships.size())),
			"name": str(crp.get("name", "Crippled Ship")),
			"pos": Vector2(float(cp.get("x", 80.0)), float(cp.get("y", 0.0))),
			"crew_count": int(crp.get("crew_count", 120)),
			"rescued": false,
			"rescuer_id": "",
			"extracted": false,
			"alive": true,
		})
	# Build live objective trackers (index 0 = Primary, 1.. = Optional).
	var prim: Dictionary = active.get("primary_objective", {"kind": "defeat_enemies", "label": "Defeat Enemy Fleet"})
	objectives.append(_make_obj(prim, true))
	for opt in active.get("optional_objectives", []):
		objectives.append(_make_obj(opt, false))


func _make_obj(src: Dictionary, is_primary: bool) -> Dictionary:
	var kind := str(src.get("kind", "defeat_enemies"))
	var lbl := str(src.get("label", ""))
	if lbl == "":
		lbl = ScenarioDataType.objective_label(kind)
	return {
		"primary": is_primary,
		"kind": kind,
		"label": lbl,
		"target_id": str(src.get("target_id", "")),
		"vip_id": str(src.get("vip_id", "")),
		"turns_needed": maxi(1, int(src.get("turns_needed", 5))),
		"turns_held": 0,
		"commander_id": str(src.get("commander_id", "iron_duke")),
		"reward_req": int(src.get("reward_req", 10)),
		"status": "active",   # "active" | "completed" | "failed"
		"detail": "",
	}


# Spawn scenario minefields (friendly or hostile!) and apply duel named commander after fleet build.
func apply_after_fleet_build() -> void:
	if not is_active():
		return
	for t_item in active.get("terrain", []):
		if str(t_item.get("kind", "")) != "minefield":
			continue
		var pdict: Dictionary = t_item.get("pos", {})
		var m_side := str(t_item.get("side", "hostile"))
		var field := {
			"id": "SM%d" % g.next_mine_id,
			"side": m_side,
			"pos": Vector2(float(pdict.get("x", 0.0)), float(pdict.get("y", 0.0))),
			"layer_id": "",
			"layer_name": "Scenario",
			"pods": int(t_item.get("pods", g.MINE_PODS)),
			"next_volley_t": g.game_time,   # pre-armed at battle start
			"known": m_side == "friendly",
			"strike_out": false,
		}
		g.next_mine_id += 1
		g.minefields.append(field)
	# Apply named enemy commander for Duel objectives.
	for obj in objectives:
		if str(obj["kind"]) == "duel_commander" and not g.hostiles.is_empty():
			var cid := str(obj.get("commander_id", "iron_duke"))
			var rchar: Dictionary = OfficerTraitsType.character_info(cid)
			if not rchar.is_empty():
				var flag: Dictionary = g.hostiles[0]
				flag["captain"] = {
					"name": str(rchar["name"]),
					"personality": str(rchar["personality"]),
					"character_id": cid,
					"known": true,
					"casualty": "",
				}
				obj["target_id"] = str(flag["id"])
				g._log("[color=#ffd27a]Intelligence alert: %s Commander %s is aboard enemy flagship %s![/color]" % [
					str(rchar["rarity"]), str(rchar["name"]), str(flag["name"])])
	# Distribute fleets across custom scenario deployment zones (both sides!).
	var f_zones := ScenarioDataType.zones_for_side(active, "friendly")
	var h_zones := ScenarioDataType.zones_for_side(active, "hostile")
	var f_center := _zones_centroid(f_zones, Vector2.ZERO)
	var h_center := _zones_centroid(h_zones, Vector2(float(g.start_range), 0.0))
	if not f_zones.is_empty():
		var f_dist := ScenarioDataType.distribute_positions(g.friendlies.size(), f_zones, g.FORMATION_SPACING)
		var f_face := (h_center - f_center).angle()
		for i in range(g.friendlies.size()):
			var fs: Dictionary = g.friendlies[i]
			fs["pos"] = Vector2(f_dist[i]["pos"])
			fs["facing"] = f_face
			fs["plan_facing"] = f_face
	if not h_zones.is_empty():
		var h_dist := ScenarioDataType.distribute_positions(g.hostiles.size(), h_zones, g.FORMATION_SPACING)
		var h_face := (f_center - h_center).angle()
		for i in range(g.hostiles.size()):
			var hs: Dictionary = g.hostiles[i]
			hs["pos"] = Vector2(h_dist[i]["pos"])
			hs["facing"] = h_face
			hs["plan_facing"] = h_face
	# Hidden enemy option: put enemies into silent/ease if out of sensor range.
	if bool(active.get("hidden_enemies", false)):
		for hs in g.hostiles:
			hs["alert"] = "ease"
	g._log("[color=#80f0ff]Scenario loaded: %s — Primary: %s.[/color]" % [str(active.get("name", "")), str(objectives[0]["label"])])


func _zones_centroid(zones: Array, fallback: Vector2) -> Vector2:
	if zones.is_empty():
		return fallback
	var s := Vector2.ZERO
	for z in zones:
		s += ScenarioDataType.zone_rect(z).get_center()
	return s / float(zones.size())


func friendly_zones() -> Array:
	return ScenarioDataType.zones_for_side(active, "friendly") if is_active() else []


func hostile_zones() -> Array:
	return ScenarioDataType.zones_for_side(active, "hostile") if is_active() else []


# ---------- Terrain Combat & Sensor Modifiers (Symmetrical for Both Sides) ----------

func sensor_range_mult(observer_pos: Vector2, target_pos: Vector2) -> float:
	if terrain.is_empty():
		return 1.0
	var mult := 1.0
	for t_item in terrain:
		var kind := str(t_item["kind"])
		var pos := Vector2(t_item["pos"])
		var rad := float(t_item["radius"])
		if kind == "nebula":
			if ScenarioDataType.point_in_circle(target_pos, pos, rad) or ScenarioDataType.segment_hits_circle(observer_pos, target_pos, pos, rad * 0.85):
				mult = minf(mult, NEBULA_SENSOR_MULT)
		elif kind == "asteroid":
			if ScenarioDataType.point_in_circle(target_pos, pos, rad) or ScenarioDataType.segment_hits_circle(observer_pos, target_pos, pos, rad):
				mult = minf(mult, ASTEROID_SENSOR_MULT)
	return mult


func missile_mql_mod(shooter_pos: Vector2, target_pos: Vector2) -> int:
	if terrain.is_empty():
		return 0
	for t_item in terrain:
		if str(t_item["kind"]) == "asteroid":
			if ScenarioDataType.segment_hits_circle(shooter_pos, target_pos, Vector2(t_item["pos"]), float(t_item["radius"])):
				return ASTEROID_MQL_PENALTY
	return 0


# ---------- Per-Tick Step (Traders, Transfers, Objective Live Checks) ----------

func step(dt: float) -> void:
	if not is_active():
		return
	# Move neutral / VIP / suspicious traders along their waypoint routes.
	for trader in traders:
		if not bool(trader["alive"]) or bool(trader["docked"]) or bool(trader["detained"]):
			trader["vel"] = Vector2.ZERO
			continue
		var wps: Array = trader["waypoints"]
		var idx := int(trader["wp_idx"])
		if idx < wps.size():
			var dest := Vector2(wps[idx])
			var to_d := dest - Vector2(trader["pos"])
			var d := to_d.length()
			var spd := float(trader["speed"])
			if d <= maxf(1.0, spd * dt * 1.5):
				trader["pos"] = dest
				if idx + 1 < wps.size():
					trader["wp_idx"] = idx + 1
				elif str(trader["role"]) == "vip":
					trader["docked"] = true
					trader["vel"] = Vector2.ZERO
				else:
					trader["wp_idx"] = 0   # neutral / suspicious traders patrol their loop
			else:
				var v := to_d.normalized() * spd
				trader["vel"] = v
				trader["facing"] = v.angle()
				trader["pos"] = Vector2(trader["pos"]) + v * dt
		# Spot suspicious/neutral traders when a friendly ship enters passive range.
		if not bool(trader["spotted"]):
			for fs in g.friendlies:
				if bool(fs["alive"]):
					var det_r: float = float(g.PASSIVE_SHIP_RANGE) * sensor_range_mult(Vector2(fs["pos"]), Vector2(trader["pos"]))
					if Vector2(fs["pos"]).distance_to(Vector2(trader["pos"])) <= det_r:
						trader["spotted"] = true
						if str(trader["role"]) == "suspicious":
							g._log("[color=#ffd27a]Suspicious contact spotted: %s! Close within %d hexes and click 'Board & Inspect' to investigate.[/color]" % [str(trader["name"]), int(INTERACT_RANGE)])
						break
		# Check if VIP reached its destination station.
		if str(trader["role"]) == "vip" and not bool(trader["docked"]):
			var st := _terrain_by_id(_vip_station_id())
			if not st.is_empty() and Vector2(trader["pos"]).distance_to(Vector2(st["pos"])) <= STATION_DOCK_RANGE:
				trader["docked"] = true
				trader["vel"] = Vector2.ZERO
				g._log("[color=#80ff99]%s has safely docked at %s![/color]" % [str(trader["name"]), str(st["name"])])

	# Step active shuttle transfers (crew rescue / suspicious ship boarding inspection).
	var keep_tx: Array = []
	for tx in active_transfers:
		var sh: Dictionary = g._ship(str(tx["ship_id"]))
		if sh.is_empty() or not bool(sh["alive"]):
			continue
		tx["left"] = float(tx["left"]) - dt
		if float(tx["left"]) <= 0.0:
			_complete_transfer(tx, sh)
		else:
			keep_tx.append(tx)
	active_transfers = keep_tx
	_evaluate_objectives(false)


func on_cycle_end() -> void:
	if not is_active():
		return
	_evaluate_objectives(true)


func _terrain_by_id(tid: String) -> Dictionary:
	for t_item in terrain:
		if str(t_item["id"]) == tid:
			return t_item
	return {}


func _trader_by_id(tid: String) -> Dictionary:
	for trader in traders:
		if str(trader["id"]) == tid:
			return trader
	return {}


func _crippled_by_id(cid: String) -> Dictionary:
	for crp in crippled_ships:
		if str(crp["id"]) == cid:
			return crp
	return {}


func _vip_station_id() -> String:
	for obj in objectives:
		if str(obj["kind"]) == "escort_vip":
			return str(obj["target_id"])
	for t_item in terrain:
		if str(t_item["kind"]) == "station":
			return str(t_item["id"])
	return ""


# ---------- Boarding Interactions (Rescue Crippled Crew & Inspect Suspicious Trader) ----------

func available_interaction() -> Dictionary:
	if not is_active() or g.state not in ["plan", "exec"]:
		return {}
	for fs in g.friendlies:
		if not bool(fs["alive"]):
			continue
		var fpos := Vector2(fs["pos"])
		for crp in crippled_ships:
			if bool(crp["alive"]) and not bool(crp["rescued"]) and not _transfer_pending(str(crp["id"])):
				if fpos.distance_to(Vector2(crp["pos"])) <= INTERACT_RANGE:
					return {"kind": "rescue", "ship_id": str(fs["id"]), "ship_name": str(fs["name"]), "target_id": str(crp["id"]), "target_name": str(crp["name"]), "label": "Board & Rescue (%s -> %s)" % [str(fs["name"]), str(crp["name"])]}
		for trader in traders:
			if bool(trader["alive"]) and str(trader["role"]) == "suspicious" and bool(trader["spotted"]) and not bool(trader["inspected"]) and not _transfer_pending(str(trader["id"])):
				if fpos.distance_to(Vector2(trader["pos"])) <= INTERACT_RANGE:
					return {"kind": "inspect", "ship_id": str(fs["id"]), "ship_name": str(fs["name"]), "target_id": str(trader["id"]), "target_name": str(trader["name"]), "label": "Board & Inspect (%s -> %s)" % [str(fs["name"]), str(trader["name"])]}
	return {}


func _transfer_pending(target_id: String) -> bool:
	for tx in active_transfers:
		if str(tx["target_id"]) == target_id:
			return true
	return false


func trigger_interaction(info: Dictionary) -> void:
	if info.is_empty():
		return
	active_transfers.append({
		"kind": str(info["kind"]),
		"ship_id": str(info["ship_id"]),
		"target_id": str(info["target_id"]),
		"left": RESCUE_TRANSFER_S,
	})
	var verb := "sends rescue shuttles to evacuate" if str(info["kind"]) == "rescue" else "sends a Marine inspection party to board"
	g._log("[color=#80f0ff]%s %s %s (%.0f s transfer).[/color]" % [str(info["ship_name"]), verb, str(info["target_name"]), RESCUE_TRANSFER_S])


func _complete_transfer(tx: Dictionary, ship: Dictionary) -> void:
	var kind := str(tx["kind"])
	if kind == "rescue":
		var crp := _crippled_by_id(str(tx["target_id"]))
		if crp.is_empty():
			return
		crp["rescued"] = true
		crp["rescuer_id"] = str(ship["id"])
		ship["carrying_rescued_crew"] = true
		ship["rescued_from"] = str(crp["name"])
		g._record_event("scenario_crew_rescued", {"ship_id": str(ship["id"]), "crippled_id": str(crp["id"]), "crew": int(crp["crew_count"])})
		g._log("[color=#80ff99]CREW RESCUED: %s has taken aboard all %d survivors from %s! Now withdraw %s off the map edge to complete extraction![/color]" % [
			str(ship["name"]), int(crp["crew_count"]), str(crp["name"]), str(ship["name"])])
	elif kind == "inspect":
		var trader := _trader_by_id(str(tx["target_id"]))
		if trader.is_empty():
			return
		trader["inspected"] = true
		trader["detained"] = true
		_open_inspect_decision(ship, trader)


func _open_inspect_decision(ship: Dictionary, trader: Dictionary) -> void:
	inspect_target_id = str(trader["id"])
	inspect_ship_id = str(ship["id"])
	var truth := str(trader.get("truth", "innocent"))
	var finding := ""
	match truth:
		"smuggler":
			finding = "Boarding party report: hidden bulkhead holds military-grade Havenite warheads & contraband encryption gear!"
		"pirate":
			finding = "Boarding party report: disguised commerce raider / Q-ship with concealed missile pods and armed mercenaries!"
		_:
			finding = "Boarding party report: manifest checks out — civilian agricultural freight and medical supplies (innocent neutral)."
	if inspect_popup != null:
		inspect_popup.queue_free()
	inspect_popup = PopupPanel.new()
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(520, 0)
	box.add_theme_constant_override("separation", 10)
	inspect_popup.add_child(box)
	var hdr := Label.new()
	hdr.text = "BOARDING INSPECTION: %s" % str(trader["name"])
	hdr.add_theme_font_size_override("font_size", 17)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	box.add_child(hdr)
	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.text = "%s's Marines have boarded %s.

%s

Captain's decision:" % [str(ship["name"]), str(trader["name"]), finding]
	box.add_child(body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var b_let := Button.new()
	b_let.text = "Release & Let Go"
	b_let.pressed.connect(_resolve_inspect_decision.bind("release"))
	row.add_child(b_let)
	var b_det := Button.new()
	b_det.text = "Detain / Seize Prize"
	b_det.pressed.connect(_resolve_inspect_decision.bind("detain"))
	row.add_child(b_det)
	var b_des := Button.new()
	b_des.text = "Destroy Vessel"
	b_des.add_theme_color_override("font_color", Color(1.0, 0.48, 0.42))
	b_des.pressed.connect(_resolve_inspect_decision.bind("destroy"))
	row.add_child(b_des)
	box.add_child(row)
	g.add_child(inspect_popup)
	if g.state == "exec":
		g.state = "pause"
	inspect_popup.popup_centered()


func _resolve_inspect_decision(choice: String) -> void:
	if inspect_popup != null:
		inspect_popup.hide()
	var trader := _trader_by_id(inspect_target_id)
	if trader.is_empty():
		return
	var truth := str(trader.get("truth", "innocent"))
	var req_delta := 0
	match choice:
		"release":
			trader["detained"] = false
			if truth == "innocent":
				req_delta = 5
				g._log("[color=#80ff99]Captain releases innocent freighter %s (+5 Req diplomatic commendation).[/color]" % str(trader["name"]))
			else:
				g._log("[color=orange]Captain releases %s despite suspicious cargo (%s).[/color]" % [str(trader["name"]), truth])
		"detain":
			trader["detained"] = true
			if truth in ["smuggler", "pirate"]:
				req_delta = 10
				g._log("[color=#80ff99]Captain seizes %s (%s) as a lawful prize (+10 Req)! Intelligence forwarded to fleet HQ.[/color]" % [str(trader["name"]), truth])
			else:
				req_delta = -5
				g._log("[color=orange]Detaining an innocent neutral (%s) draws a diplomatic protest (-5 Req).[/color]" % str(trader["name"]))
		"destroy":
			trader["alive"] = false
			trader["detained"] = true
			g.explosion_effects.append({"pos": Vector2(trader["pos"]), "age": 0.0, "duration": 1.4, "heft": 0.35})
			if truth in ["smuggler", "pirate"]:
				req_delta = 8
				g._log("[color=#80ff99]%s (%s) destroyed by boarding demolition charges (+8 Req).[/color]" % [str(trader["name"]), truth])
			else:
				req_delta = -10
				g._log("[color=red]Destroying an innocent civilian merchant (%s) triggers an Admiralty inquiry (-10 Req).[/color]" % str(trader["name"]))
	if g.campaign != null and req_delta != 0:
		g.campaign.data["requisition"] = maxi(0, int(g.campaign.data.get("requisition", 0)) + req_delta)
		g.campaign.save()
	g._record_event("scenario_inspect", {"trader_id": str(trader["id"]), "truth": truth, "decision": choice})
	_evaluate_objectives(false)
	if g.state == "pause":
		g.state = "exec"
	g._update_status()
	g.queue_redraw()


# ---------- Objective Evaluation & Custom Win Conditions ----------

func should_suppress_default_battle_end() -> bool:
	if not is_active() or objectives.is_empty():
		return false
	var prim_kind := str(objectives[0]["kind"])
	# If enemies are all dead, still keep the battle running until rescue/VIP/hold/inspect finishes!
	if prim_kind in ["escort_vip", "hold_zone", "rescue_extract", "investigate_neutral"]:
		return g._any_alive(g.friendlies) and primary_status == "active"
	return false


func _evaluate_objectives(end_of_cycle: bool) -> void:
	for obj in objectives:
		if str(obj["status"]) != "active":
			continue
		var kind := str(obj["kind"])
		match kind:
			"defeat_enemies":
				var h_alive: int = (g._living(g.hostiles) as Array).size()
				obj["detail"] = "%d enemy ship%s remaining" % [h_alive, "" if h_alive == 1 else "s"]
				if h_alive == 0:
					_complete_obj(obj)
			"escort_vip":
				var vip := _trader_by_id(str(obj.get("vip_id", "")))
				if vip.is_empty() and not traders.is_empty():
					for trader in traders:
						if str(trader["role"]) == "vip":
							vip = trader
							break
				var st := _terrain_by_id(str(obj["target_id"]))
				if vip.is_empty():
					obj["detail"] = "No VIP assigned"
				elif not bool(vip["alive"]):
					_fail_obj(obj, "%s was destroyed!" % str(vip["name"]))
				elif bool(vip["docked"]):
					obj["detail"] = "Docked safely!"
					_complete_obj(obj)
				elif not st.is_empty():
					var dist := Vector2(vip["pos"]).distance_to(Vector2(st["pos"]))
					obj["detail"] = "%d hx to %s" % [roundi(dist), str(st["name"])]
			"hold_zone":
				var jp := _terrain_by_id(str(obj["target_id"]))
				if jp.is_empty():
					for t_item in terrain:
						if str(t_item["kind"]) == "jump_point":
							jp = t_item
							break
				if not jp.is_empty():
					var jp_pos := Vector2(jp["pos"])
					var jp_r := float(jp["radius"])
					var f_in := false
					var h_in := false
					for fs in g.friendlies:
						if bool(fs["alive"]) and Vector2(fs["pos"]).distance_to(jp_pos) <= jp_r:
							f_in = true
							break
					for hs in g.hostiles:
						if bool(hs["alive"]) and Vector2(hs["pos"]).distance_to(jp_pos) <= jp_r:
							h_in = true
							break
					if end_of_cycle and f_in and not h_in:
						obj["turns_held"] = int(obj["turns_held"]) + 1
						g._log("[color=#80ff99]Jump point held: %d / %d turns.[/color]" % [int(obj["turns_held"]), int(obj["turns_needed"])])
					var state_txt := "HELD" if (f_in and not h_in) else ("CONTESTED" if (f_in and h_in) else "UNOCCUPIED")
					obj["detail"] = "%d/%d turns (%s)" % [int(obj["turns_held"]), int(obj["turns_needed"]), state_txt]
					if int(obj["turns_held"]) >= int(obj["turns_needed"]):
						_complete_obj(obj)
			"rescue_extract":
				var crp := _crippled_by_id(str(obj["target_id"]))
				if crp.is_empty() and not crippled_ships.is_empty():
					crp = crippled_ships[0]
				if crp.is_empty():
					obj["detail"] = "No crippled ship"
				elif not bool(crp["rescued"]):
					obj["detail"] = "Board %s (<%d hx)" % [str(crp["name"]), int(INTERACT_RANGE)]
				else:
					var rescuer: Dictionary = g._ship(str(crp["rescuer_id"]))
					if rescuer.is_empty():
						_fail_obj(obj, "Rescuing vessel lost!")
					elif bool(rescuer.get("withdrawn", false)):
						crp["extracted"] = true
						obj["detail"] = "Crew extracted!"
						_complete_obj(obj)
					elif not bool(rescuer["alive"]):
						_fail_obj(obj, "%s was destroyed carrying the rescued crew!" % str(rescuer["name"]))
					else:
						obj["detail"] = "Aboard %s — withdraw off map!" % str(rescuer["name"])
			"duel_commander":
				var target_flag: Dictionary = g._ship(str(obj["target_id"]))
				if target_flag.is_empty() and not g.hostiles.is_empty():
					target_flag = g.hostiles[0]
				if target_flag.is_empty() or not bool(target_flag["alive"]):
					obj["detail"] = "Enemy commander defeated!"
					_complete_obj(obj)
				else:
					var cname := str(target_flag.get("captain", {}).get("name", "Commander"))
					obj["detail"] = "%s aboard %s" % [cname, g._shown_name(target_flag)]
			"investigate_neutral":
				var sus := _trader_by_id(str(obj["target_id"]))
				if sus.is_empty():
					for trader in traders:
						if str(trader["role"]) == "suspicious":
							sus = trader
							break
				if sus.is_empty():
					obj["detail"] = "No neutral target"
				elif bool(sus["inspected"]):
					obj["detail"] = "Inspected (%s)" % str(sus["truth"])
					_complete_obj(obj)
				elif bool(sus["spotted"]):
					obj["detail"] = "Spotted — board within %d hx" % int(INTERACT_RANGE)
				else:
					obj["detail"] = "Search & locate contact"
	if not objectives.is_empty():
		var p_st := str(objectives[0]["status"])
		if p_st == "completed" and primary_status == "active":
			primary_status = "won"
			scenario_end_reason = "Primary objective achieved: %s." % str(objectives[0]["label"])
			g.battle_end_pending = true
			g._log("[color=green]SCENARIO VICTORY: %s[/color]" % scenario_end_reason)
		elif p_st == "failed" and primary_status == "active":
			primary_status = "lost"
			g.battle_end_pending = true
			g._log("[color=red]SCENARIO DEFEAT: %s[/color]" % scenario_end_reason)


func _complete_obj(obj: Dictionary) -> void:
	obj["status"] = "completed"
	g._log("[color=#80ff99]Objective complete: %s![/color]" % str(obj["label"]))
	if not bool(obj["primary"]) and g.campaign != null and int(obj.get("reward_req", 0)) > 0:
		var bonus := int(obj["reward_req"])
		g.campaign.data["requisition"] = int(g.campaign.data.get("requisition", 0)) + bonus
		g.campaign.save()
		g._log("[color=#ffd27a]Optional objective bonus: +%d Requisition points![/color]" % bonus)


func _fail_obj(obj: Dictionary, reason: String) -> void:
	obj["status"] = "failed"
	obj["detail"] = reason
	if bool(obj["primary"]):
		scenario_end_reason = reason
	g._log("[color=red]Objective failed: %s (%s)[/color]" % [str(obj["label"]), reason])


# ---------- Map Drawing (Terrain, Traders, Crippled Ships, Custom Zones, Objectives HUD) ----------

func draw_terrain_and_entities(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	if not is_active():
		return
	for t_item in terrain:
		var c: Vector2 = mid_screen + (Vector2(t_item["pos"]) - mid_world) * px
		var r: float = float(t_item["radius"]) * px
		var kind := str(t_item["kind"])
		match kind:
			"nebula":
				g.draw_circle(c, r, Color(0.55, 0.28, 0.78, 0.14))
				g.draw_circle(c, r * 0.65, Color(0.68, 0.35, 0.92, 0.12))
				g.draw_arc(c, r, 0.0, TAU, 64, Color(0.76, 0.50, 1.0, 0.45), 1.4, true)
				g.draw_string(font, c + Vector2(-r * 0.4, -r - 5), "%s (Nebula: 40%% sensors)" % str(t_item["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.82, 0.65, 1.0, 0.85))
			"asteroid":
				g.draw_circle(c, r, Color(0.52, 0.46, 0.40, 0.10))
				g.draw_arc(c, r, 0.0, TAU, 48, Color(0.75, 0.66, 0.54, 0.45), 1.4, true)
				for rk in t_item.get("rocks", []):
					var rp: Vector2 = mid_screen + (Vector2(t_item["pos"]) + Vector2(rk["off"]) - mid_world) * px
					g.draw_circle(rp, clampf(float(rk["sz"]) * (0.4 + px * 0.04), 1.5, 6.0), Color(0.72, 0.66, 0.58, 0.8))
				g.draw_string(font, c + Vector2(-r * 0.4, -r - 5), "%s (Asteroids: +2 MQL)" % str(t_item["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.85, 0.78, 0.68, 0.85))
			"station":
				var sr := maxf(8.0, minf(22.0, r * 0.45))
				var pts := PackedVector2Array()
				for k in range(8):
					pts.append(c + Vector2.from_angle(TAU * float(k) / 8.0) * sr)
				g.draw_colored_polygon(pts, Color(0.28, 0.62, 0.75, 0.45))
				pts.append(pts[0])
				g.draw_polyline(pts, Color(0.65, 0.95, 1.0, 0.95), 1.8, true)
				g.draw_arc(c, STATION_DOCK_RANGE * px, 0.0, TAU, 48, Color(0.55, 0.95, 0.85, 0.30), 1.0, true)
				g.draw_string(font, c + Vector2(sr + 6, 4), "STATION: %s" % str(t_item["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.72, 0.96, 1.0, 0.95))
			"jump_point":
				g.draw_circle(c, r, Color(0.25, 0.85, 1.0, 0.08))
				g.draw_arc(c, r, 0.0, TAU, 64, Color(0.45, 0.95, 1.0, 0.72), 2.0, true)
				g.draw_arc(c, maxf(6.0, r * 0.35), 0.0, TAU, 32, Color(1.0, 0.88, 0.42, 0.85), 1.5, true)
				g.draw_string(font, c + Vector2(-36, -r - 6), "JUMP POINT: %s" % str(t_item["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.55, 0.96, 1.0, 0.95))
	# Draw crippled ships
	for crp in crippled_ships:
		if not bool(crp["alive"]):
			continue
		var cs: Vector2 = mid_screen + (Vector2(crp["pos"]) - mid_world) * px
		var ccol := Color(0.45, 1.0, 0.65) if bool(crp["rescued"]) else Color(1.0, 0.75, 0.25)
		g.draw_arc(cs, 9.0, 0.0, TAU, 24, Color(ccol, 0.85), 1.6, true)
		g.draw_line(cs + Vector2(-5, -5), cs + Vector2(5, 5), ccol, 1.6)
		g.draw_line(cs + Vector2(5, -5), cs + Vector2(-5, 5), ccol, 1.6)
		var tag := "%s [EVACUATED]" % str(crp["name"]) if bool(crp["rescued"]) else "%s (SOS · %d crew)" % [str(crp["name"]), int(crp["crew_count"])]
		g.draw_string(font, cs + Vector2(12, 4), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ccol)
	# Draw neutral / VIP / suspicious traders & their routes
	for trader in traders:
		if not bool(trader["alive"]):
			continue
		var role := str(trader["role"])
		if not bool(trader["spotted"]) and role != "vip":
			continue
		var wps: Array = trader["waypoints"]
		var tcol := Color(1.0, 0.85, 0.32) if role == "vip" else (Color(1.0, 0.62, 0.28) if role == "suspicious" else Color(0.82, 0.82, 0.62))
		if wps.size() >= 2 and (role == "vip" or bool(trader["spotted"])):
			for i in range(wps.size() - 1):
				var a: Vector2 = mid_screen + (Vector2(wps[i]) - mid_world) * px
				var b: Vector2 = mid_screen + (Vector2(wps[i + 1]) - mid_world) * px
				g.draw_line(a, b, Color(tcol, 0.28), 1.2)
		var ts: Vector2 = mid_screen + (Vector2(trader["pos"]) - mid_world) * px
		var r_t := 7.0 if role == "vip" else 5.5
		var poly := PackedVector2Array([ts + Vector2(0, -r_t), ts + Vector2(r_t, 0), ts + Vector2(0, r_t), ts + Vector2(-r_t, 0)])
		g.draw_colored_polygon(poly, Color(tcol, 0.85))
		g.draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), Color(1, 1, 1, 0.8), 1.2)
		var state_tag := " [DOCKED]" if bool(trader["docked"]) else (" [INSPECTED]" if bool(trader["inspected"]) else (" [?]" if role == "suspicious" else ""))
		g.draw_string(font, ts + Vector2(10, 4), "%s%s" % [str(trader["name"]), state_tag], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, tcol)


func draw_objectives_hud(font: Font) -> void:
	action_btn_rect = Rect2()
	action_btn_info = {}
	if not is_active() or g.state == "edit_scenario":
		return
	var panel_x := 14.0
	var panel_y := 54.0
	var panel_w := 355.0
	var interact := available_interaction()
	var line_h := 20.0
	var panel_h := 34.0 + float(objectives.size()) * (line_h + 14.0) + (34.0 if not interact.is_empty() else 6.0)
	var rect := Rect2(panel_x, panel_y, panel_w, panel_h)
	g.draw_rect(rect, Color(0.05, 0.09, 0.16, 0.86))
	g.draw_rect(rect, Color(0.28, 0.55, 0.82, 0.72), false, 1.2)
	g.draw_string(font, Vector2(panel_x + 10.0, panel_y + 20.0), "SCENARIO: %s" % str(active.get("name", "")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, panel_w - 20.0, 12, Color(0.55, 0.88, 1.0))
	var y := panel_y + 38.0
	for obj in objectives:
		var st := str(obj["status"])
		var col := Color(0.45, 1.0, 0.62) if st == "completed" else (Color(1.0, 0.45, 0.4) if st == "failed" else (Color(1.0, 0.88, 0.42) if bool(obj["primary"]) else Color(0.75, 0.85, 0.96)))
		var prefix := "[PRI]" if bool(obj["primary"]) else "[OPT]"
		var mark := "DONE " if st == "completed" else ("FAIL " if st == "failed" else "")
		g.draw_string(font, Vector2(panel_x + 10.0, y), "%s %s%s" % [prefix, mark, str(obj["label"])], HORIZONTAL_ALIGNMENT_LEFT, panel_w - 20.0, 11, col)
		if str(obj.get("detail", "")) != "":
			g.draw_string(font, Vector2(panel_x + 22.0, y + 14.0), str(obj["detail"]), HORIZONTAL_ALIGNMENT_LEFT, panel_w - 28.0, 10, Color(0.68, 0.76, 0.86))
		y += line_h + 14.0
	if not interact.is_empty():
		action_btn_rect = Rect2(panel_x + 10.0, y - 4.0, panel_w - 20.0, 26.0)
		action_btn_info = interact
		g.draw_rect(action_btn_rect, Color(0.14, 0.36, 0.54, 0.92))
		g.draw_rect(action_btn_rect, Color(0.48, 0.88, 1.0, 0.95), false, 1.4)
		g.draw_string(font, Vector2(action_btn_rect.position.x + 8.0, action_btn_rect.position.y + 17.0), str(interact["label"]), HORIZONTAL_ALIGNMENT_LEFT, action_btn_rect.size.x - 16.0, 11, Color(0.95, 0.98, 1.0))


func handle_hud_click(screen_pos: Vector2) -> bool:
	if action_btn_rect.size.x > 0.0 and action_btn_rect.has_point(screen_pos):
		trigger_interaction(action_btn_info)
		g.queue_redraw()
		return true
	return false
