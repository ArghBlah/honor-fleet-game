# Build 101: Live scenario runtime for set-piece & user-created scenarios.
# Handles rotated elliptical/circular terrain physics & density, timed reinforcements,
# per-ship starting overrides, neutral/VIP/suspicious traders, crippled-ship rescue,
# captain inspection dialog, primary/optional win conditions, and Quick-Test return.
extends RefCounted

const ScenarioDataType = preload("res://scripts/scenarios/scenario_data.gd")
const OfficerTraitsType = preload("res://scripts/combat/officer_traits.gd")
const SilentRunningType = preload("res://scripts/combat/silent_running.gd")
const StealthType = preload("res://scripts/combat/stealth.gd")
const ShipSilhouetteType = preload("res://scripts/ui/ship_silhouette.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const ShipSpriteLibraryType = preload("res://scripts/ui/ship_sprite_library.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

const INTERACT_RANGE := 22.0
const STATION_DOCK_RANGE := 16.0
const RESCUE_TRANSFER_S := 4.0
const FORT_AURA_RANGE := 36.0
const FORT_PD_RANGE := 32.0
const FORT_PD_COOLDOWN_S := 3.5
# Build 411 (Packet 12): Weaponized surroundings constants.
const DEPOT_REARM_RANGE := 12.0
const DEPOT_REARM_TIME := 10.0
const DEPOT_REARM_MAX_SPEED := 1.2
const DEPOT_REARM_CM_FRAC := 0.25
const JUMP_ESCAPE_TIME := 10.0
const JUMP_ESCAPE_MAX_SPEED := 1.5
const WRECK_CLOUD_RADIUS := 6.0
const WRECK_CLOUD_DURATION := 45.0
const FORT_ASSAULT_RANGE := 28.0
const FORT_ASSAULT_COOLDOWN := 4.0

var g: Control
var active: Dictionary = {}
var terrain: Array = []
var traders: Array = []
var crippled_ships: Array = []
var reinforcements: Array = []
var reinf_flashes: Array = []       # {"pos": Vector2, "age": float, "duration": float, "side": String}
var fort_pd_flashes: Array = []     # {"from": Vector2, "to": Vector2, "side": String, "age": float, "duration": float}
var fort_attack_flashes: Array = [] # {"from": Vector2, "to": Vector2, "side": String, "age": float, "duration": float}
var ion_storms: Array = []          # {"pos": Vector2, "radius": float, "age": float, "duration": float, "hostile": bool}
var wreck_clouds: Array = []        # {"pos": Vector2, "radius": float, "age": float, "duration": float, "name": String}
var objectives: Array = []
var guided_steps: Array = []        # Build 321: optional self-guided tactical drill checklist
var _drill_alpha_salvo_fired := false
var _drill_ew_fired := false
var _drill_cm_intercepted := false
var _drill_pd_or_laser_head := false
var _drill_terrain_cover := false
var primary_status := "active"      # "active" | "won" | "lost"
var scenario_end_reason := ""
var active_transfers: Array = []
var first_contact_happened := false
var inspect_popup: Control
var inspect_target_id := ""
var inspect_ship_id := ""
var _inspect_resolved := false
var _inspect_prev_state := "exec"
var action_btn_rect := Rect2()
var action_btn_info := {}
var back_editor_rect := Rect2()
var test_mode_active := false
# Build 303: Reusable scratch vertex buffers for zero-alloc per-frame terrain drawing.
var _scratch_poly := PackedVector2Array()
var _scratch_ring := PackedVector2Array()
var _scratch_lit := PackedVector2Array()
var _asteroid_dust_tex: GradientTexture2D
var _asteroid_field_cache: Dictionary = {}
var _nebula_vol_cache: Dictionary = {}


func _init(host: Control) -> void:
	g = host


func is_active() -> bool:
	return not active.is_empty()


func clear() -> void:
	active = {}
	terrain = []
	traders = []
	crippled_ships = []
	reinforcements = []
	reinf_flashes = []
	fort_pd_flashes = []
	fort_attack_flashes = []
	ion_storms = []
	wreck_clouds = []
	objectives = []
	guided_steps = []
	_drill_alpha_salvo_fired = false
	_drill_ew_fired = false
	_drill_cm_intercepted = false
	_drill_pd_or_laser_head = false
	_drill_terrain_cover = false
	if g != null:
		g.set("swap_broadside_ordered", false)
	primary_status = "active"
	scenario_end_reason = ""
	active_transfers = []
	first_contact_happened = false
	inspect_target_id = ""
	inspect_ship_id = ""
	_inspect_resolved = false
	_inspect_prev_state = "exec"
	if inspect_popup != null and is_instance_valid(inspect_popup):
		inspect_popup.queue_free()
	inspect_popup = null
	action_btn_rect = Rect2()
	action_btn_info = {}
	if _nebula_vol_cache.size() > 24:
		_nebula_vol_cache.clear()
	back_editor_rect = Rect2()
	test_mode_active = false


func load_scenario(sc: Dictionary) -> void:
	clear()
	if sc.is_empty():
		return
	active = sc.duplicate(true)
	for t_item in active.get("terrain", []):
		var kind := str(t_item.get("kind", ""))
		if kind == "minefield":
			continue
		var pdict: Dictionary = t_item.get("pos", {})
		var radii := ScenarioDataType.terrain_radii(t_item)
		var rot_deg := float(t_item.get("rotation_deg", 0.0))
		var rot_rad: float = deg_to_rad(rot_deg)
		var entry := {
			"id": str(t_item.get("id", "t_%d" % terrain.size())),
			"kind": kind,
			"name": str(t_item.get("name", kind.capitalize())),
			"shape": str(t_item.get("shape", "circle")),
			"density": str(t_item.get("density", "standard")),
			"pos": Vector2(float(pdict.get("x", 0.0)), float(pdict.get("y", 0.0))),
			"radius": maxf(radii.x, radii.y),
			"radii": radii,
			"rotation_deg": rot_deg,
			"cos_rot": cos(rot_rad),
			"sin_rot": sin(rot_rad),
			"infra_kind": str(t_item.get("infra_kind", "")),
			"owner_side": str(t_item.get("owner_side", "neutral")),
			"initial_owner_side": str(t_item.get("owner_side", "neutral")),
			"tier": int(t_item.get("tier", 1)),
			"sensor_range": float(t_item.get("sensor_range", 0.0)),
			"fouled": bool(t_item.get("fouled", false)),
			"suppressed": false,
			"captured": false,
			"hp_max": float(80 + clampi(int(t_item.get("tier", 1)), 1, 3) * 60),
			"hp": float(80 + clampi(int(t_item.get("tier", 1)), 1, 3) * 60),
			"pd_cooldown": 0.0,
			"pd_logged": false,
		}
		if kind == "nebula":
			entry["unit_outer"] = _build_unit_ellipse(radii, rot_rad, 56)
			entry["unit_mid_a"] = _build_unit_ellipse(radii * 0.84, rot_rad + deg_to_rad(0.18), 48)
			entry["unit_mid_b"] = _build_unit_ellipse(radii * 0.66, rot_rad - deg_to_rad(0.22), 44)
			entry["unit_inner"] = _build_unit_ellipse(radii * 0.44, rot_rad + deg_to_rad(0.35), 36)
		elif kind == "asteroid":
			entry["unit_outer"] = _build_unit_ellipse(radii, rot_rad, 48)
			entry["unit_inner"] = _build_unit_ellipse(radii * 0.72, rot_rad, 40)
			var rocks: Array = []
			var dust: Array = []
			var r_rng := RandomNumberGenerator.new()
			r_rng.seed = hash(entry["id"])
			var rock_n := 26 if str(entry["density"]) == "dense" else (12 if str(entry["density"]) == "light" else 18)
			var sun_rim_pre := Vector2(0.72, -0.69)
			for _i in range(rock_n):
				var ang := r_rng.randf_range(0.0, TAU)
				var rr := sqrt(r_rng.randf()) * 0.88
				var local_off := Vector2(cos(ang) * radii.x * rr, sin(ang) * radii.y * rr).rotated(rot_rad)
				var v_count: int = r_rng.randi_range(7, 9)
				var verts := PackedVector2Array()
				var lit_idx := PackedInt32Array()
				var base_rot: float = r_rng.randf_range(0.0, TAU)
				var aspect: float = r_rng.randf_range(0.66, 1.0)
				for vi in range(v_count):
					var va: float = base_rot + (TAU * float(vi) / float(v_count)) + r_rng.randf_range(-0.18, 0.18)
					var vr: float = r_rng.randf_range(0.62, 1.18)
					var vv := Vector2(cos(va) * vr, sin(va) * vr * aspect)
					verts.append(vv)
					if vv.normalized().dot(sun_rim_pre) > 0.12:
						lit_idx.append(vi)
				rocks.append({
					"off": local_off,
					"sz": r_rng.randf_range(2.6, 6.4),
					"verts": verts,
					"lit_idx": lit_idx,
					"tint": r_rng.randf_range(0.84, 1.14),
				})
			for _d in range(rock_n * 2):
				var d_ang := r_rng.randf_range(0.0, TAU)
				var d_rr := sqrt(r_rng.randf()) * 0.94
				var d_off := Vector2(cos(d_ang) * radii.x * d_rr, sin(d_ang) * radii.y * d_rr).rotated(rot_rad)
				dust.append({"off": d_off, "sz": r_rng.randf_range(0.9, 2.0), "a": r_rng.randf_range(0.22, 0.48)})
			entry["rocks"] = rocks
			entry["dust"] = dust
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
		var total_len := 0.0
		for wi in range(wps.size() - 1):
			total_len += Vector2(wps[wi]).distance_to(Vector2(wps[wi + 1]))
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
			"start_pos": start_p,
			"route_len": maxf(1.0, total_len),
			"dist_traveled": 0.0,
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
	for rf in active.get("reinforcements", []):
		var rp: Dictionary = rf.get("pos", {})
		reinforcements.append({
			"id": str(rf.get("id", "rf_%d" % reinforcements.size())),
			"side": str(rf.get("side", "hostile")),
			"name": str(rf.get("name", "Reinforcement Wave")),
			"pos": Vector2(float(rp.get("x", 180.0)), float(rp.get("y", -80.0))),
			"trigger": str(rf.get("trigger", "turn")),
			"trigger_turn": maxi(1, int(rf.get("trigger_turn", 4))),
			"ships": Array(rf.get("ships", [])).duplicate(),
			"spawned": false,
		})
	var prim: Dictionary = active.get("primary_objective", {"kind": "defeat_enemies", "label": "Defeat Enemy Fleet"})
	objectives.append(_make_obj(prim, true))
	for opt in active.get("optional_objectives", []):
		objectives.append(_make_obj(opt, false))
	var gs_raw: Variant = active.get("guided_steps", [])
	if typeof(gs_raw) == TYPE_ARRAY:
		for st_item in (gs_raw as Array):
			if typeof(st_item) != TYPE_DICTIONARY:
				continue
			var st_d: Dictionary = st_item as Dictionary
			guided_steps.append({
				"id": str(st_d.get("id", "step_%d" % (guided_steps.size() + 1))),
				"title": str(st_d.get("title", "")),
				"hint": str(st_d.get("hint", "")),
				"check": str(st_d.get("check", "")),
				"done": false,
			})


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
		"status": "active",
		"detail": "",
	}


# Spawn scenario minefields, distribute fleets across custom zones (with facing), and apply per-ship overrides.
func apply_after_fleet_build() -> void:
	if not is_active():
		return
	for t_item in active.get("terrain", []):
		if str(t_item.get("kind", "")) != "minefield":
			continue
		var pdict: Dictionary = t_item.get("pos", {})
		var m_side := str(t_item.get("side", "hostile"))
		var default_known := m_side == "friendly"
		var field := {
			"id": "SM%d" % g.next_mine_id,
			"side": m_side,
			"pos": Vector2(float(pdict.get("x", 0.0)), float(pdict.get("y", 0.0))),
			"layer_id": "",
			"layer_name": "Scenario",
			"pods": int(t_item.get("pods", g.MINE_PODS)),
			"next_volley_t": g.game_time,
			"known": bool(t_item.get("known", default_known)),
			"strike_out": false,
		}
		g.next_mine_id += 1
		g.minefields.append(field)

	# Apply per-ship starting overrides (custom canon name, hull%, impeller damage, mag%, silent/dark start, Rare/Canon CO)
	# before objective announcements so duel alerts reference the ship's exact canon name.
	var overrides: Dictionary = active.get("ship_overrides", {})
	_apply_side_overrides(g.friendlies, overrides.get("friendly", []))
	_apply_side_overrides(g.hostiles, overrides.get("hostile", []))

	# Build 280: Apply optional scenario side_tech packages (e.g. Apollo FTL FC, Ghost Rider, MDM endurance, CLACs).
	var side_tech: Dictionary = active.get("side_tech", {}) as Dictionary
	for tech_side in ["friendly", "hostile"]:
		var t_pkg: Dictionary = side_tech.get(tech_side, {}) as Dictionary
		if t_pkg.is_empty():
			continue
		var s_arr: Array = g.friendlies if tech_side == "friendly" else g.hostiles
		for sh_t in s_arr:
			var sd: Dictionary = sh_t
			var cur_t: Dictionary = sd.get("strategic_tech", {}) as Dictionary
			var merged_t: Dictionary = cur_t.duplicate()
			for tk in t_pkg.keys():
				merged_t[tk] = t_pkg[tk]
			sd["strategic_tech"] = merged_t
			if t_pkg.has("accel_mult"):
				sd["max_accel"] = float(sd.get("max_accel", 1.0)) * float(t_pkg["accel_mult"])

	# Apply named enemy commander for Duel objectives without leaking hidden-enemy flagship identity.
	var is_hidden_sc: bool = bool(active.get("hidden_enemies", false))
	for obj in objectives:
		if str(obj["kind"]) == "duel_commander" and not g.hostiles.is_empty():
			var cid := str(obj.get("commander_id", "iron_duke"))
			var rchar: Dictionary = OfficerTraitsType.character_info(cid)
			if not rchar.is_empty():
				var flag: Dictionary = {}
				for h_item in g.hostiles:
					var hs_d: Dictionary = h_item
					var h_cap: Dictionary = hs_d.get("captain", {}) as Dictionary
					if str(h_cap.get("character_id", "")) == cid:
						flag = hs_d
						break
				if flag.is_empty():
					flag = g.hostiles[0]
					flag["captain"] = {
						"name": str(rchar["name"]),
						"personality": str(rchar["personality"]),
						"character_id": cid,
						"known": not is_hidden_sc,
						"casualty": "",
					}
				else:
					var existing_cap: Dictionary = flag["captain"] as Dictionary
					existing_cap["known"] = not is_hidden_sc
				obj["target_id"] = str(flag["id"])
				if not is_hidden_sc:
					g._log("[color=#ffd27a]Intelligence alert: %s Commander %s is aboard enemy flagship %s![/color]" % [
						str(rchar["rarity"]), str(rchar["name"]), str(flag["name"])])

	# Distribute fleets across custom scenario deployment zones (with optional per-zone facing)
	# and rebuild starting formations per zone so multi-zone fleets never pull toward a shared
	# mid-map centroid anchor (Build 102 fix).
	var f_zones := ScenarioDataType.zones_for_side(active, "friendly")
	var h_zones := ScenarioDataType.zones_for_side(active, "hostile")
	var f_center := _zones_centroid(f_zones, Vector2.ZERO)
	var h_center := _zones_centroid(h_zones, Vector2(float(g.start_range), 0.0))
	if not f_zones.is_empty():
		_place_side_in_zones(g.friendlies, f_zones, (h_center - f_center).angle(), false)
	if not h_zones.is_empty():
		_place_side_in_zones(g.hostiles, h_zones, (f_center - h_center).angle(), true)

	if bool(active.get("hidden_enemies", false)):
		for hs in g.hostiles:
			hs["alert"] = "ease"
	g._log("[color=#80f0ff]Scenario loaded: %s — Primary: %s.[/color]" % [str(active.get("name", "")), str(objectives[0]["label"])])


# Build 102 fix: place a side's ships across its scenario zones and split any starting formation
# by zone so ships in separate zones never share one cross-map formation anchor.
func _place_side_in_zones(ships: Array, zones: Array, auto_face: float, is_hostile: bool) -> void:
	if ships.is_empty() or zones.is_empty():
		return
	# Capture starting formation type & spacing (if any) before dissolving cross-zone formations.
	var form_type := "none"
	var form_spacing: float = float(g.FORMATION_SPACING)
	for s in ships:
		var f_dict: Dictionary = g._formation_of(s)
		if not f_dict.is_empty():
			form_type = str(f_dict.get("type", "none"))
			form_spacing = float(f_dict.get("spacing", form_spacing))
			break
	for s in ships:
		g._leave_formation(s)
		s["vel"] = Vector2.ZERO
		s["plan_thrust"] = 0.0
		s.erase("dest")
		s.erase("waypoints")
	var dist := ScenarioDataType.distribute_positions(ships.size(), zones, float(g.FORMATION_SPACING))
	var buckets: Array = []
	for _zi in range(zones.size()):
		buckets.append([])
	for i in range(ships.size()):
		var s: Dictionary = ships[i]
		var zi := int(dist[i]["zone_idx"])
		var face := _zone_facing(zones[zi], auto_face)
		if not bool(s.get("scenario_fixed_pos", false)):
			s["pos"] = Vector2(dist[i]["pos"])
			(buckets[zi] as Array).append(s)
		if not bool(s.get("scenario_fixed_facing", false)):
			s["facing"] = face
			s["plan_facing"] = face
	# Rebuild formations locally inside each zone that holds 2+ ships (solo zone ships stay free).
	if form_type != "none":
		for zi in range(buckets.size()):
			var grp: Array = buckets[zi]
			if grp.size() < 2:
				continue
			var rect := ScenarioDataType.zone_rect(zones[zi])
			var origin := rect.get_center()
			var face := _zone_facing(zones[zi], auto_face)
			var offsets: Array = g.FormationPlannerType.slot_offsets(form_type, grp.size(), form_spacing)
			var rot_offsets: Array[Vector2] = []
			var min_ox: float = INF
			var max_ox: float = -INF
			var min_oy: float = INF
			var max_oy: float = -INF
			for k in range(mini(grp.size(), offsets.size())):
				var ro: Vector2 = (offsets[k] as Vector2).rotated(face)
				rot_offsets.append(ro)
				min_ox = minf(min_ox, ro.x)
				max_ox = maxf(max_ox, ro.x)
				min_oy = minf(min_oy, ro.y)
				max_oy = maxf(max_oy, ro.y)
			var fit_scale: float = 1.0
			if not rot_offsets.is_empty():
				var usable_w: float = maxf(6.0, rect.size.x - 6.0)
				var usable_h: float = maxf(6.0, rect.size.y - 6.0)
				var span_x: float = max_ox - min_ox
				var span_y: float = max_oy - min_oy
				if span_x > usable_w and span_x > 0.001:
					fit_scale = minf(fit_scale, usable_w / span_x)
				if span_y > usable_h and span_y > 0.001:
					fit_scale = minf(fit_scale, usable_h / span_y)
			var box_center := Vector2((min_ox + max_ox) * 0.5, (min_oy + max_oy) * 0.5) if not rot_offsets.is_empty() else Vector2.ZERO
			for k in range(rot_offsets.size()):
				var raw_p: Vector2 = origin + (rot_offsets[k] - box_center) * fit_scale
				grp[k]["pos"] = Vector2(clampf(raw_p.x, rect.position.x + 3.0, rect.end.x - 3.0), clampf(raw_p.y, rect.position.y + 3.0, rect.end.y - 3.0))
			var effective_spacing: float = maxf(2.0, form_spacing * fit_scale)
			g._form_up(grp, form_type, effective_spacing, true)
			for ms in grp:
				ms["formation_settled"] = true
				if is_hostile:
					ms["cm_cover"] = true


func _zone_facing(z: Dictionary, fallback_rad: float) -> float:
	var f_val = z.get("facing_deg", "auto")
	if typeof(f_val) == TYPE_STRING and str(f_val) == "auto":
		return fallback_rad
	return deg_to_rad(float(f_val))


func _apply_side_overrides(ships: Array, ov_list: Array) -> void:
	for i in range(mini(ships.size(), ov_list.size())):
		var ov: Dictionary = ov_list[i]
		if ov.is_empty():
			continue
		var s: Dictionary = ships[i]
		var custom_name := str(ov.get("name", "")).strip_edges()
		if custom_name != "":
			if g.QShipOpsType.is_disguised(s):
				s["q_real_name"] = custom_name
			else:
				s["name"] = custom_name
		var sw_ov_v: Variant = ov.get("sidewall_lost", {})
		if typeof(sw_ov_v) == TYPE_DICTIONARY:
			var sw_ov: Dictionary = sw_ov_v as Dictionary
			if not sw_ov.is_empty():
				if not s.has("sidewall_lost") or typeof(s["sidewall_lost"]) != TYPE_DICTIONARY:
					s["sidewall_lost"] = {}
				var sw_map: Dictionary = s["sidewall_lost"] as Dictionary
				for side_k_raw in sw_ov.keys():
					var side_k := str(side_k_raw).strip_edges().to_lower()
					if side_k != "port" and side_k != "starboard":
						continue
					var wall_k: String = g.DamageResolverType.wall_side(s, side_k)
					var track_len: int = g.DamageResolverType.sidewall_track(s, wall_k).size()
					if track_len > 0:
						sw_map[wall_k] = clampi(int(sw_ov[side_k_raw]), 0, track_len)
		var hull_pct := clampi(int(ov.get("hull_pct", 100)), 20, 100)
		if hull_pct < 100:
			var hmax := int(s.get("hull_max", s.get("hull", 100)))
			s["hull"] = maxi(1, roundi(float(hmax) * float(hull_pct) / 100.0))
		var imp_dmg := clampi(int(ov.get("impeller_damage", 0)), 0, 4)
		if imp_dmg > 0:
			var dstate = g.DamageResolverType.ensure_state(s)
			for k in range(imp_dmg):
				dstate.record_hit("fwd" if k % 2 == 0 else "aft", 0, 0)
		var mag_pct := clampi(int(ov.get("mag_pct", 100)), 0, 100)
		if mag_pct < 100:
			var factor := float(mag_pct) / 100.0
			var new_tot := 0
			var mm: Dictionary = s.get("mount_magazines", {})
			for mk in mm.keys():
				var scaled := roundi(float(mm[mk]) * factor)
				mm[mk] = scaled
				new_tot += scaled
			s["magazine"] = new_tot
		var smode := str(ov.get("start_mode", "normal"))
		if smode == "silent":
			SilentRunningType.go_silent(s)
		elif smode == "dark":
			StealthType.go_dark(s)
		var cid := str(ov.get("commander_id", ""))
		if cid != "":
			var rchar: Dictionary = OfficerTraitsType.character_info(cid)
			if not rchar.is_empty():
				s["captain"] = {
					"name": str(rchar["name"]),
					"personality": str(rchar["personality"]),
					"character_id": cid,
					"known": not g._is_hostile(s),
					"casualty": "",
				}
		var pos_v: Variant = ov.get("pos", null)
		if typeof(pos_v) == TYPE_DICTIONARY:
			var pos_d: Dictionary = pos_v as Dictionary
			s["pos"] = Vector2(float(pos_d.get("x", 0.0)), float(pos_d.get("y", 0.0)))
			s["scenario_fixed_pos"] = true
		if ov.has("facing_deg"):
			var f_rad: float = deg_to_rad(float(ov.get("facing_deg", 0.0)))
			s["facing"] = f_rad
			s["plan_facing"] = f_rad
			s["scenario_fixed_facing"] = true
		var ov_fac := str(ov.get("faction_override", "")).strip_edges()
		if ov_fac != "":
			s["faction_override"] = ov_fac
		var ov_tier := str(ov.get("tier_override", "")).strip_edges()
		if ov_tier != "":
			s["tier_override"] = ov_tier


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


func all_zone_and_terrain_points() -> Array[Vector2]:
	var pts: Array[Vector2] = []
	for z in friendly_zones():
		var zr := ScenarioDataType.zone_rect(z)
		pts.append(zr.position)
		pts.append(zr.end)
	for t_item in terrain:
		var p := Vector2(t_item["pos"])
		var rad := Vector2(t_item.get("radii", Vector2(20.0, 20.0)))
		pts.append(p - rad * 0.5)
		pts.append(p + rad * 0.5)
	return pts


# ---------- Terrain Combat & Sensor Modifiers (Supports Rotated Ellipses & Density) ----------

static func _build_unit_ellipse(radii: Vector2, rot_rad: float, segments: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.resize(segments)
	var cr: float = cos(rot_rad)
	var sr: float = sin(rot_rad)
	for i in range(segments):
		var a: float = TAU * float(i) / float(segments)
		var lx: float = cos(a) * radii.x
		var ly: float = sin(a) * radii.y
		pts[i] = Vector2(lx * cr - ly * sr, lx * sr + ly * cr)
	return pts


func _transform_unit_ellipse(unit_pts: PackedVector2Array, center: Vector2, px: float, out_pts: PackedVector2Array) -> PackedVector2Array:
	var n: int = unit_pts.size()
	out_pts.resize(n)
	for i in range(n):
		out_pts[i] = center + unit_pts[i] * px
	return out_pts


func _segment_hits_circle(a: Vector2, b: Vector2, center: Vector2, rad: float) -> bool:
	if a.distance_squared_to(center) <= rad * rad or b.distance_squared_to(center) <= rad * rad:
		return true
	var seg: Vector2 = b - a
	var lsq: float = seg.length_squared()
	if lsq <= 0.0001:
		return false
	var t: float = clampf((center - a).dot(seg) / lsq, 0.0, 1.0)
	return (a + seg * t).distance_squared_to(center) <= rad * rad


func point_in_nebula(p: Vector2) -> bool:
	for t_item in terrain:
		if str(t_item.get("kind", "")) != "nebula":
			continue
		if ScenarioDataType.point_in_terrain(p, Vector2(t_item["pos"]), Vector2(t_item["radii"]), float(t_item.get("rotation_deg", 0.0))):
			return true
	return false


func spawn_ion_storm(pos: Vector2, radius: float, duration: float, hostile: bool) -> void:
	ion_storms.append({
		"pos": pos,
		"radius": maxf(6.0, radius),
		"age": 0.0,
		"duration": maxf(5.0, duration),
		"hostile": hostile,
	})
	if ion_storms.size() > 12:
		ion_storms.pop_front()


func spawn_wreck_cloud(pos: Vector2, ship_name: String, radius: float = WRECK_CLOUD_RADIUS, duration: float = WRECK_CLOUD_DURATION) -> void:
	wreck_clouds.append({
		"pos": pos,
		"radius": maxf(3.0, radius),
		"age": 0.0,
		"duration": maxf(10.0, duration),
		"name": ship_name,
	})
	if wreck_clouds.size() > 12:
		wreck_clouds.pop_front()
	if g != null:
		g._log("[color=#ffaa66]IONIZED WRECK CLOUD: %s detonation creates a %.0f hx sensor-masking debris cloud (%.0f s, +2 ECM).[/color]" % [ship_name, radius, duration])


func point_in_wreck_cloud(p: Vector2) -> bool:
	for wc in wreck_clouds:
		var rad: float = float(wc["radius"])
		if p.distance_squared_to(Vector2(wc["pos"])) <= rad * rad:
			return true
	return false


func ecm_mod_at(p: Vector2) -> int:
	var bonus: int = 0
	if point_in_wreck_cloud(p):
		bonus += 2
	for st in ion_storms:
		var rad: float = float(st["radius"])
		if p.distance_squared_to(Vector2(st["pos"])) <= rad * rad:
			bonus += 1
			break
	return bonus


func damage_fort(fort_id: String, dmg: float, attacker_name: String = "") -> bool:
	for t_item in terrain:
		var td: Dictionary = t_item
		if str(td.get("id", "")) != fort_id or str(td.get("infra_kind", "")) != "fort":
			continue
		if bool(td.get("suppressed", false)):
			return false
		var hp: float = maxf(0.0, float(td.get("hp", 140.0)) - dmg)
		td["hp"] = hp
		if hp <= 0.0:
			td["suppressed"] = true
			td["fouled"] = true
			if g != null:
				var by_txt: String = (" by %s" % attacker_name) if attacker_name != "" else ""
				g._log("[color=#ffaa44]ORBITAL FORT SUPPRESSED: %s knocked offline%s — PD and fire-control aura stripped![/color]" % [str(td.get("name", "Orbital Fort")), by_txt])
		return true
	return false


func fort_battle_outcomes() -> Array:
	var out: Array = []
	for t_item in terrain:
		var td: Dictionary = t_item
		if str(td.get("kind", "")) != "station" or str(td.get("infra_kind", "")) != "fort":
			continue
		if bool(td.get("suppressed", false)) or bool(td.get("captured", false)):
			out.append({
				"id": str(td.get("id", "")),
				"name": str(td.get("name", "Orbital Fort")),
				"initial_owner_side": str(td.get("initial_owner_side", "neutral")),
				"owner_side": str(td.get("owner_side", "neutral")),
				"tier": int(td.get("tier", 1)),
				"suppressed": bool(td.get("suppressed", false)),
				"captured": bool(td.get("captured", false)),
			})
	return out


func sensor_range_mult(observer_pos: Vector2, target_pos: Vector2) -> float:
	var mult := 1.0
	for t_item in terrain:
		var kind := str(t_item["kind"])
		if kind != "nebula" and kind != "asteroid":
			continue
		var pos := Vector2(t_item["pos"])
		var bound_r: float = float(t_item.get("radius", 0.0))
		if pos.distance_to(target_pos) > bound_r and pos.distance_to(observer_pos) > bound_r:
			var seg_d: Vector2 = target_pos - observer_pos
			var len_sq: float = seg_d.length_squared()
			var t_p: float = clampf((pos - observer_pos).dot(seg_d) / len_sq, 0.0, 1.0) if len_sq > 0.0001 else 0.0
			if (observer_pos + seg_d * t_p).distance_squared_to(pos) > bound_r * bound_r:
				continue
		var radii := Vector2(t_item["radii"])
		var rot := float(t_item.get("rotation_deg", 0.0))
		var eff_radii := radii * 0.90 if kind == "nebula" else radii
		if ScenarioDataType.point_in_terrain(target_pos, pos, radii, rot) or ScenarioDataType.segment_hits_terrain(observer_pos, target_pos, pos, eff_radii, rot):
			mult = minf(mult, ScenarioDataType.terrain_sensor_mult(kind, str(t_item.get("density", "standard"))))
	# Build 411 (Packet 12): Nebula Ion-Storm Surges and Capital Ionized Wreck Clouds degrade sensors.
	for st in ion_storms:
		if _segment_hits_circle(observer_pos, target_pos, Vector2(st["pos"]), float(st["radius"])):
			mult = minf(mult, 0.45)
	for wc in wreck_clouds:
		if _segment_hits_circle(observer_pos, target_pos, Vector2(wc["pos"]), float(wc["radius"])):
			mult = minf(mult, 0.35)
	return mult


func is_terrain_los_blocked(from_pos: Vector2, to_pos: Vector2) -> bool:
	if from_pos.distance_to(to_pos) <= 16.0:
		return false
	for t_item in terrain:
		var td: Dictionary = t_item
		var dens: String = str(td.get("density", "standard"))
		if dens != "dense":
			continue
		var kind: String = str(td.get("kind", ""))
		if kind != "nebula" and kind != "asteroid":
			continue
		var pos: Vector2 = Vector2(td["pos"])
		var core_r: Vector2 = Vector2(td["radii"]) * (0.60 if kind == "nebula" else 0.52)
		var rot: float = float(td.get("rotation_deg", 0.0))
		if ScenarioDataType.point_in_terrain(from_pos, pos, core_r, rot) or ScenarioDataType.point_in_terrain(to_pos, pos, core_r, rot):
			continue
		if ScenarioDataType.segment_hits_terrain(from_pos, to_pos, pos, core_r, rot):
			return true
	# Build 411 (Packet 12): Capital wreck clouds break passive LOS across the cloud.
	for wc in wreck_clouds:
		var wpos: Vector2 = Vector2(wc["pos"])
		var wr: float = float(wc["radius"]) * 0.85
		if from_pos.distance_squared_to(wpos) <= wr * wr or to_pos.distance_squared_to(wpos) <= wr * wr:
			continue
		if _segment_hits_circle(from_pos, to_pos, wpos, wr):
			return true
	return false


func missile_mql_mod(shooter_pos: Vector2, target_pos: Vector2) -> int:
	var worst: int = 0
	if not terrain.is_empty():
		for t_item in terrain:
			var td: Dictionary = t_item
			var kind: String = str(td.get("kind", ""))
			if kind != "asteroid" and kind != "nebula":
				continue
			var pos: Vector2 = Vector2(td["pos"])
			var bound_r: float = float(td.get("radius", 0.0))
			var seg_d: Vector2 = target_pos - shooter_pos
			var len_sq: float = seg_d.length_squared()
			var t_p: float = clampf((pos - shooter_pos).dot(seg_d) / len_sq, 0.0, 1.0) if len_sq > 0.0001 else 0.0
			if (shooter_pos + seg_d * t_p).distance_squared_to(pos) > bound_r * bound_r and pos.distance_squared_to(target_pos) > bound_r * bound_r:
				continue
			var radii: Vector2 = Vector2(td["radii"])
			var rot: float = float(td.get("rotation_deg", 0.0))
			if ScenarioDataType.point_in_terrain(target_pos, pos, radii, rot) or ScenarioDataType.segment_hits_terrain(shooter_pos, target_pos, pos, radii, rot):
				worst = maxi(worst, ScenarioDataType.terrain_mql_penalty(kind, str(td.get("density", "standard"))))
	for st in ion_storms:
		if _segment_hits_circle(shooter_pos, target_pos, Vector2(st["pos"]), float(st["radius"])):
			worst = maxi(worst, 1)
	for wc in wreck_clouds:
		if _segment_hits_circle(shooter_pos, target_pos, Vector2(wc["pos"]), float(wc["radius"])):
			worst = maxi(worst, 1)
	if g != null and g.terrain_ops != null and bool(g.terrain_ops.is_los_blocked(shooter_pos, target_pos)):
		worst = mini(4, worst + 1)
	return worst


func beam_accuracy_mult(shooter_pos: Vector2, target_pos: Vector2) -> float:
	var mult: float = 1.0
	if not terrain.is_empty():
		for t_item in terrain:
			var td: Dictionary = t_item
			var kind: String = str(td.get("kind", ""))
			if kind != "nebula" and kind != "asteroid":
				continue
			var pos: Vector2 = Vector2(td["pos"])
			var bound_r: float = float(td.get("radius", 0.0))
			var seg_d: Vector2 = target_pos - shooter_pos
			var len_sq: float = seg_d.length_squared()
			var t_p: float = clampf((pos - shooter_pos).dot(seg_d) / len_sq, 0.0, 1.0) if len_sq > 0.0001 else 0.0
			if (shooter_pos + seg_d * t_p).distance_squared_to(pos) > bound_r * bound_r and pos.distance_squared_to(target_pos) > bound_r * bound_r and pos.distance_squared_to(shooter_pos) > bound_r * bound_r:
				continue
			var radii: Vector2 = Vector2(td["radii"])
			var rot: float = float(td.get("rotation_deg", 0.0))
			if ScenarioDataType.point_in_terrain(target_pos, pos, radii, rot) or ScenarioDataType.point_in_terrain(shooter_pos, pos, radii, rot) or ScenarioDataType.segment_hits_terrain(shooter_pos, target_pos, pos, radii, rot):
				mult = minf(mult, ScenarioDataType.terrain_beam_accuracy_mult(kind, str(td.get("density", "standard"))))
	if g != null and g.terrain_ops != null and bool(g.terrain_ops.is_los_blocked(shooter_pos, target_pos)):
		mult *= 0.45
	return maxf(0.25, mult)


static func fort_aura_range(tier: int) -> float:
	var t: int = clampi(tier, 1, 3)
	return 36.0 + float(t - 1) * 8.0


static func fort_mql_bonus_for_tier(tier: int) -> int:
	return -2 if tier >= 3 else -1


static func fort_pd_range(tier: int) -> float:
	var t: int = clampi(tier, 1, 3)
	return 32.0 + float(t - 1) * 6.0


static func fort_pd_shots(tier: int) -> int:
	return clampi(tier, 1, 3) + 1


static func fort_pd_cooldown(tier: int) -> float:
	match clampi(tier, 1, 3):
		3:
			return 2.2
		2:
			return 2.8
		_:
			return 3.5


func fort_mql_bonus(shooter_pos: Vector2, shooter_side: String) -> int:
	if terrain.is_empty() or (shooter_side != "friendly" and shooter_side != "hostile"):
		return 0
	var best_bonus: int = 0
	for t_item in terrain:
		var td: Dictionary = t_item
		if str(td.get("kind", "")) != "station" or str(td.get("infra_kind", "")) != "fort":
			continue
		if str(td.get("owner_side", "neutral")) != shooter_side or bool(td.get("fouled", false)) or bool(td.get("suppressed", false)):
			continue
		var ftier: int = clampi(int(td.get("tier", 1)), 1, 3)
		if Vector2(td["pos"]).distance_to(shooter_pos) <= fort_aura_range(ftier):
			best_bonus = mini(best_bonus, fort_mql_bonus_for_tier(ftier))
	return best_bonus


func _step_orbital_infrastructure(dt: float) -> void:
	for t_item in terrain:
		var td: Dictionary = t_item
		var t_kind: String = str(td.get("kind", ""))
		# Build 411 (Packet 12): Jump-Point 10s Emergency Tactical Translation.
		if t_kind == "jump_point":
			var jp_pos: Vector2 = Vector2(td["pos"])
			var jp_r: float = maxf(8.0, float(td.get("radius", 18.0)))
			for sh_j in g.fleet:
				var sj: Dictionary = sh_j
				if not bool(sj.get("alive", false)) or bool(sj.get("withdrawn", false)):
					continue
				var in_ring: bool = Vector2(sj["pos"]).distance_to(jp_pos) <= jp_r
				var spd_j: float = Vector2(sj.get("vel", Vector2.ZERO)).length()
				var wants_jump: bool = in_ring and (bool(sj.get("withdraw_ordered", false)) or spd_j <= JUMP_ESCAPE_MAX_SPEED)
				if wants_jump:
					var jt: float = float(sj.get("jump_escape_t", 0.0)) + dt
					sj["jump_escape_t"] = jt
					sj["jump_escape_id"] = str(td.get("id", ""))
					if jt >= JUMP_ESCAPE_TIME:
						sj["withdrawn"] = true
						sj["alive"] = false
						sj["overthrust"] = false
						sj["jump_escape_t"] = 0.0
						reinf_flashes.append({"pos": Vector2(sj["pos"]), "age": 0.0, "duration": 1.6, "side": str(sj.get("side", "friendly"))})
						var jcol: String = "#80f0ff" if str(sj.get("side", "")) == "friendly" else "#ff9966"
						g._log("[color=%s]EMERGENCY TRANSLATION: %s jumped safely out of the battlespace via %s![/color]" % [jcol, g._shown_name(sj), str(td.get("name", "Jump Point"))])
				elif str(sj.get("jump_escape_id", "")) == str(td.get("id", "")):
					sj["jump_escape_t"] = 0.0
					sj["jump_escape_id"] = ""
			continue
		if t_kind != "station":
			continue
		var o_side: String = str(td.get("owner_side", "neutral"))
		if o_side != "friendly" and o_side != "hostile":
			continue
		var st_pos: Vector2 = Vector2(td["pos"])
		var is_fouled: bool = bool(td.get("fouled", false)) or bool(td.get("suppressed", false))
		var s_rng: float = float(td.get("sensor_range", 0.0))
		if not is_fouled and s_rng > 1.0:
			var targets: Array = g.hostiles if o_side == "friendly" else g.friendlies
			for e_item in targets:
				var e: Dictionary = e_item
				if not bool(e.get("alive", false)):
					continue
				if Vector2(e["pos"]).distance_to(st_pos) <= g._detect_range(s_rng, e):
					g._record_sensor_hold(o_side, str(e["id"]), st_pos, g.game_time + 1.0)
		var ikind: String = str(td.get("infra_kind", ""))
		# Build 411 (Packet 12): Supply Depot 12 hx / 10 s Emergency Rearm Tether (+25% CMs at low speed).
		if ikind == "depot" and not is_fouled:
			var allies_d: Array = g.friendlies if o_side == "friendly" else g.hostiles
			for a_item in allies_d:
				var ash: Dictionary = a_item
				if not bool(ash.get("alive", false)) or bool(ash.get("depot_rearmed", false)):
					continue
				var d_dep: float = Vector2(ash["pos"]).distance_to(st_pos)
				var spd_a: float = Vector2(ash.get("vel", Vector2.ZERO)).length()
				if d_dep <= DEPOT_REARM_RANGE and spd_a <= DEPOT_REARM_MAX_SPEED:
					var rt: float = float(ash.get("depot_rearm_t", 0.0)) + dt
					ash["depot_rearm_t"] = rt
					ash["depot_rearm_id"] = str(td.get("id", ""))
					if rt >= DEPOT_REARM_TIME:
						var cm_max: int = int(ash.get("cm_max", 0))
						if cm_max <= 0:
							cm_max = maxi(16, int(ash.get("cm_left", 16)))
						var add_cm: int = maxi(4, roundi(float(cm_max) * DEPOT_REARM_CM_FRAC))
						ash["cm_left"] = mini(cm_max, int(ash.get("cm_left", 0)) + add_cm)
						ash["depot_rearmed"] = true
						ash["depot_rearm_t"] = 0.0
						ash["depot_rearm_id"] = ""
						g._log("[color=#66ffaa]EMERGENCY REARM: %s resupplied +%d CMs via %s tether![/color]" % [g._shown_name(ash), add_cm, str(td.get("name", "Supply Depot"))])
				elif str(ash.get("depot_rearm_id", "")) == str(td.get("id", "")):
					ash["depot_rearm_t"] = 0.0
					ash["depot_rearm_id"] = ""
		if ikind == "fort" and not is_fouled:
			var ftier: int = clampi(int(td.get("tier", 1)), 1, 3)
			var cd: float = maxf(0.0, float(td.get("pd_cooldown", 0.0)) - dt)
			if cd <= 0.0:
				var best_m: Dictionary = {}
				var best_d: float = fort_pd_range(ftier)
				for m_item in g.missiles:
					var m: Dictionary = m_item
					if bool(m.get("dead", false)) or int(m.get("n", 0)) <= 0:
						continue
					if str(m.get("side", "")) == o_side:
						continue
					var md: float = Vector2(m["pos"]).distance_to(st_pos)
					if md <= best_d:
						best_d = md
						best_m = m
				if not best_m.is_empty():
					var shot: int = mini(int(best_m["n"]), fort_pd_shots(ftier))
					best_m["n"] = int(best_m["n"]) - shot
					if int(best_m["n"]) <= 0:
						best_m["dead"] = true
					td["pd_cooldown"] = fort_pd_cooldown(ftier)
					fort_pd_flashes.append({
						"from": st_pos,
						"to": Vector2(best_m["pos"]),
						"side": o_side,
						"age": 0.0,
						"duration": 0.45,
					})
					if not bool(td.get("pd_logged", false)):
						td["pd_logged"] = true
						var l_col: String = "cyan" if o_side == "friendly" else "orange"
						g._log("[color=%s]%s (T%d) orbital point-defense engages incoming salvo (-%d missile%s)![/color]" % [l_col, str(td.get("name", "Orbital Fort")), ftier, shot, "" if shot == 1 else "s"])
				else:
					td["pd_cooldown"] = 0.0
			else:
				td["pd_cooldown"] = cd
			# Build 411 (Packet 12): Warships within 28 hx suppress enemy Orbital Forts with beam/salvo fire.
			var attackers: Array = g.hostiles if o_side == "friendly" else g.friendlies
			for atk_item in attackers:
				var atk: Dictionary = atk_item
				if not bool(atk.get("alive", false)) or bool(atk.get("hulked", false)) or bool(atk.get("struck", false)):
					continue
				if Vector2(atk["pos"]).distance_to(st_pos) > FORT_ASSAULT_RANGE:
					continue
				var last_fa: float = float(atk.get("last_fort_assault_t", -99.0))
				if float(g.game_time) - last_fa < FORT_ASSAULT_COOLDOWN:
					continue
				atk["last_fort_assault_t"] = float(g.game_time)
				var tons_a: float = float((atk.get("data", {}) as Dictionary).get("tonnage_kt", 100.0))
				var fdmg: float = clampf(14.0 + tons_a * 0.035, 16.0, 42.0)
				fort_attack_flashes.append({
					"from": Vector2(atk["pos"]),
					"to": st_pos,
					"side": str(atk.get("side", "friendly")),
					"age": 0.0,
					"duration": 0.55,
				})
				damage_fort(str(td.get("id", "")), fdmg, g._shown_name(atk))
				if bool(td.get("suppressed", false)):
					break


# ---------- Per-Tick Step (Traders, Reinforcements, Transfers, Objectives) ----------

func step(dt: float) -> void:
	# Build 411 (Packet 12): Step dynamic battlefield fields even in non-scenario skirmishes.
	for st in ion_storms:
		st["age"] = float(st["age"]) + dt
	if not ion_storms.is_empty():
		ion_storms = ion_storms.filter(func(e) -> bool: return float(e["age"]) < float(e["duration"]))
	for wc in wreck_clouds:
		wc["age"] = float(wc["age"]) + dt
	if not wreck_clouds.is_empty():
		wreck_clouds = wreck_clouds.filter(func(e) -> bool: return float(e["age"]) < float(e["duration"]))
	for rf_fx in reinf_flashes:
		rf_fx["age"] = float(rf_fx["age"]) + dt
	if not reinf_flashes.is_empty():
		reinf_flashes = reinf_flashes.filter(func(e) -> bool: return float(e["age"]) < float(e["duration"]))
	for pd_fx in fort_pd_flashes:
		pd_fx["age"] = float(pd_fx["age"]) + dt
	if not fort_pd_flashes.is_empty():
		fort_pd_flashes = fort_pd_flashes.filter(func(e) -> bool: return float(e["age"]) < float(e["duration"]))
	for fa_fx in fort_attack_flashes:
		fa_fx["age"] = float(fa_fx["age"]) + dt
	if not fort_attack_flashes.is_empty():
		fort_attack_flashes = fort_attack_flashes.filter(func(e) -> bool: return float(e["age"]) < float(e["duration"]))
	if not is_active():
		return
	_step_orbital_infrastructure(dt)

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
				trader["dist_traveled"] = float(trader["dist_traveled"]) + d
				trader["pos"] = dest
				if idx + 1 < wps.size():
					trader["wp_idx"] = idx + 1
				elif str(trader["role"]) == "vip":
					trader["docked"] = true
					trader["vel"] = Vector2.ZERO
				else:
					trader["wp_idx"] = 0
			else:
				var v := to_d.normalized() * spd
				trader["vel"] = v
				trader["facing"] = v.angle()
				trader["pos"] = Vector2(trader["pos"]) + v * dt
				trader["dist_traveled"] = float(trader["dist_traveled"]) + spd * dt
		if not bool(trader["spotted"]):
			for fs in g.friendlies:
				if bool(fs["alive"]):
					var det_r: float = float(g.PASSIVE_SHIP_RANGE) * sensor_range_mult(Vector2(fs["pos"]), Vector2(trader["pos"]))
					if Vector2(fs["pos"]).distance_to(Vector2(trader["pos"])) <= det_r:
						trader["spotted"] = true
						if str(trader["role"]) == "suspicious":
							g._log("[color=#ffd27a]Suspicious contact spotted: %s! Select a ship, click Board and right-click it (or click 'Board & Inspect' within %d hexes).[/color]" % [str(trader["name"]), int(INTERACT_RANGE)])
						break
		if str(trader["role"]) == "vip" and not bool(trader["docked"]):
			var st := _terrain_by_id(_vip_station_id())
			if not st.is_empty() and Vector2(trader["pos"]).distance_to(Vector2(st["pos"])) <= STATION_DOCK_RANGE:
				trader["docked"] = true
				trader["vel"] = Vector2.ZERO
				g._log("[color=#80ff99]%s has safely docked at %s![/color]" % [str(trader["name"]), str(st["name"])])

	# Detect first contact for "first_contact" reinforcement triggers.
	if not first_contact_happened:
		for hs in g.hostiles:
			if bool(hs["alive"]) and g.contact_manager.is_currently_detected("friendly", str(hs["id"])):
				first_contact_happened = true
				break

	_check_reinforcements()

	# Build 287: Auto-launch queued scenario boarding shuttles once a ship closes within INTERACT_RANGE.
	for fs_q in g.friendlies:
		var fsd: Dictionary = fs_q
		if not bool(fsd.get("alive", false)):
			continue
		var q_tid: String = str(fsd.get("scenario_interact_target_id", ""))
		if q_tid == "":
			continue
		var q_kind: String = str(fsd.get("scenario_interact_kind", ""))
		var q_pos := Vector2.ZERO
		var q_name := ""
		var q_valid := false
		if q_kind == "inspect":
			var q_tr := _trader_by_id(q_tid)
			if not q_tr.is_empty() and bool(q_tr.get("alive", false)) and bool(q_tr.get("spotted", false)) and not bool(q_tr.get("inspected", false)) and not _transfer_pending(q_tid):
				q_pos = Vector2(q_tr["pos"])
				q_name = str(q_tr["name"])
				q_valid = true
		elif q_kind == "rescue":
			var q_crp := _crippled_by_id(q_tid)
			if not q_crp.is_empty() and bool(q_crp.get("alive", false)) and not bool(q_crp.get("rescued", false)) and not _transfer_pending(q_tid):
				q_pos = Vector2(q_crp["pos"])
				q_name = str(q_crp["name"])
				q_valid = true
		if not q_valid:
			fsd.erase("scenario_interact_target_id")
			fsd.erase("scenario_interact_kind")
			continue
		if Vector2(fsd["pos"]).distance_to(q_pos) <= INTERACT_RANGE:
			fsd.erase("scenario_interact_target_id")
			fsd.erase("scenario_interact_kind")
			trigger_interaction({
				"kind": q_kind,
				"ship_id": str(fsd["id"]),
				"ship_name": str(fsd["name"]),
				"target_id": q_tid,
				"target_name": q_name,
			})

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
	_check_reinforcements()
	_evaluate_objectives(true)


func _check_reinforcements() -> void:
	for wave in reinforcements:
		if bool(wave["spawned"]):
			continue
		var trig := str(wave["trigger"])
		var fire := false
		if trig == "turn" and int(g.turn) >= int(wave["trigger_turn"]):
			fire = true
		elif trig == "first_contact" and first_contact_happened:
			fire = true
		elif trig == "vip_halfway":
			for trader in traders:
				if str(trader["role"]) == "vip" and float(trader["dist_traveled"]) >= float(trader["route_len"]) * 0.45:
					fire = true
					break
		if fire:
			wave["spawned"] = true
			reinf_flashes.append({"pos": Vector2(wave["pos"]), "age": 0.0, "duration": 3.0, "side": str(wave["side"])})
			g._spawn_scenario_reinforcement(wave)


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


# ---------- Boarding Interactions ----------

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
		if int(fs.get("marines_aboard", 0)) > 0:
			for t_item in terrain:
				var td: Dictionary = t_item
				if str(td.get("kind", "")) != "station" or str(td.get("infra_kind", "")) != "fort":
					continue
				if str(td.get("owner_side", "")) != "hostile" or bool(td.get("captured", false)) or _transfer_pending(str(td.get("id", ""))):
					continue
				if fpos.distance_to(Vector2(td["pos"])) <= INTERACT_RANGE:
					return {"kind": "capture_fort", "ship_id": str(fs["id"]), "ship_name": str(fs["name"]), "target_id": str(td["id"]), "target_name": str(td["name"]), "label": "Board & Capture Fort (%s -> %s)" % [str(fs["name"]), str(td["name"])]}
	return {}


# Build 287: Allow standard tactical Board mode + right-click to board suspicious merchants, crippled ships & enemy forts.
func has_boardable_scenario_targets() -> bool:
	if not is_active():
		return false
	for crp in crippled_ships:
		if bool(crp["alive"]) and not bool(crp["rescued"]) and not _transfer_pending(str(crp["id"])):
			return true
	for trader in traders:
		if bool(trader["alive"]) and str(trader["role"]) == "suspicious" and bool(trader["spotted"]) and not bool(trader["inspected"]) and not _transfer_pending(str(trader["id"])):
			return true
	for t_item in terrain:
		var td: Dictionary = t_item
		if str(td.get("kind", "")) == "station" and str(td.get("infra_kind", "")) == "fort" and str(td.get("owner_side", "")) == "hostile" and not bool(td.get("captured", false)) and not _transfer_pending(str(td.get("id", ""))):
			return true
	return false


func scenario_board_target_at(screen_pos: Vector2, pick_r: float = 28.0) -> Dictionary:
	if not is_active():
		return {}
	var mid_scr: Vector2 = g.last_mid_screen
	var mid_w: Vector2 = g.last_mid_world
	var px_v: float = float(g.last_px)
	var best: Dictionary = {}
	var best_d: float = pick_r
	for crp in crippled_ships:
		if not bool(crp["alive"]) or bool(crp["rescued"]) or _transfer_pending(str(crp["id"])):
			continue
		var sp: Vector2 = mid_scr + (Vector2(crp["pos"]) - mid_w) * px_v
		var dd: float = sp.distance_to(screen_pos)
		if dd <= best_d:
			best_d = dd
			best = {"kind": "rescue", "target_id": str(crp["id"]), "target_name": str(crp["name"]), "pos": Vector2(crp["pos"])}
	for trader in traders:
		if not bool(trader["alive"]) or str(trader["role"]) != "suspicious" or not bool(trader["spotted"]) or bool(trader["inspected"]) or _transfer_pending(str(trader["id"])):
			continue
		var sp_t: Vector2 = mid_scr + (Vector2(trader["pos"]) - mid_w) * px_v
		var dd_t: float = sp_t.distance_to(screen_pos)
		if dd_t <= best_d:
			best_d = dd_t
			best = {"kind": "inspect", "target_id": str(trader["id"]), "target_name": str(trader["name"]), "pos": Vector2(trader["pos"])}
	for t_item in terrain:
		var td: Dictionary = t_item
		if str(td.get("kind", "")) != "station" or str(td.get("infra_kind", "")) != "fort" or str(td.get("owner_side", "")) != "hostile" or bool(td.get("captured", false)) or _transfer_pending(str(td.get("id", ""))):
			continue
		var sp_f: Vector2 = mid_scr + (Vector2(td["pos"]) - mid_w) * px_v
		var dd_f: float = sp_f.distance_to(screen_pos)
		if dd_f <= best_d:
			best_d = dd_f
			best = {"kind": "capture_fort", "target_id": str(td["id"]), "target_name": str(td["name"]), "pos": Vector2(td["pos"])}
	return best


func queue_or_trigger_ship_interaction(ship: Dictionary, target_info: Dictionary) -> void:
	if ship.is_empty() or target_info.is_empty():
		return
	var kind: String = str(target_info.get("kind", ""))
	var tid: String = str(target_info.get("target_id", ""))
	var tname: String = str(target_info.get("target_name", "target"))
	var tpos: Vector2 = Vector2(target_info.get("pos", Vector2.ZERO))
	if _transfer_pending(tid):
		g._log("[color=#80f0ff]A boarding shuttle is already en route to %s.[/color]" % tname)
		return
	var dist_hx: float = Vector2(ship["pos"]).distance_to(tpos)
	if dist_hx <= INTERACT_RANGE:
		ship.erase("scenario_interact_target_id")
		ship.erase("scenario_interact_kind")
		trigger_interaction({
			"kind": kind,
			"ship_id": str(ship["id"]),
			"ship_name": str(ship["name"]),
			"target_id": tid,
			"target_name": tname,
		})
	else:
		ship["scenario_interact_target_id"] = tid
		ship["scenario_interact_kind"] = kind
		g._log("[color=#80f0ff]%s will auto-launch boarding shuttle at %s once within %d hexes (currently %d hexes away).[/color]" % [str(ship["name"]), tname, int(INTERACT_RANGE), roundi(dist_hx)])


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
	var k_tr: String = str(info["kind"])
	var verb := "sends rescue shuttles to evacuate" if k_tr == "rescue" else ("launches Marine assault shuttles to capture" if k_tr == "capture_fort" else "sends a Marine inspection party to board")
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
	elif kind == "capture_fort":
		var fort_d: Dictionary = _terrain_by_id(str(tx["target_id"]))
		if fort_d.is_empty():
			return
		fort_d["owner_side"] = "friendly"
		fort_d["captured"] = true
		fort_d["suppressed"] = false
		fort_d["fouled"] = false
		fort_d["hp"] = float(fort_d.get("hp_max", 140.0)) * 0.5
		g._log("[color=#66ffaa]ORBITAL FORT CAPTURED: Marines from %s seized %s — PD and fire-control aura now under our control![/color]" % [str(ship["name"]), str(fort_d.get("name", "Orbital Fort"))])


func _open_inspect_decision(ship: Dictionary, trader: Dictionary) -> void:
	inspect_target_id = str(trader["id"])
	inspect_ship_id = str(ship["id"])
	_inspect_resolved = false
	var truth := str(trader.get("truth", "innocent"))
	var finding := ""
	match truth:
		"smuggler":
			finding = "Boarding party report: hidden bulkhead holds military-grade Havenite warheads & contraband encryption gear!"
		"pirate":
			finding = "Boarding party report: disguised commerce raider / Q-ship with concealed missile pods and armed mercenaries!"
		_:
			finding = "Boarding party report: manifest checks out — civilian agricultural freight and medical supplies (innocent neutral)."
	if inspect_popup != null and is_instance_valid(inspect_popup):
		inspect_popup.queue_free()
		inspect_popup = null
	# Build 330: Full-screen centered opaque modal so boarding inspection never overlaps top HUD
	var overlay := Control.new()
	overlay.name = "MerchantInspectModal"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 220

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.025, 0.04, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560.0, 0.0)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.045, 0.082, 0.122, 1.0)
	card_style.border_color = Color(0.95, 0.76, 0.32, 0.95)
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(6)
	card_style.set_content_margin_all(20)
	card.add_theme_stylebox_override("panel", card_style)
	center.add_child(card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)

	var hdr := Label.new()
	hdr.text = "BOARDING INSPECTION: %s" % str(trader["name"])
	hdr.add_theme_font_size_override("font_size", 18)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	box.add_child(hdr)

	box.add_child(HSeparator.new())

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 14)
	body.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0, 1.0))
	body.text = "%s's Marines have boarded %s.\n\n%s\n\nCaptain's decision:" % [str(ship["name"]), str(trader["name"]), finding]
	box.add_child(body)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	var b_let := Button.new()
	b_let.text = "Release & Let Go"
	b_let.custom_minimum_size = Vector2(0.0, 38.0)
	b_let.pressed.connect(_resolve_inspect_decision.bind("release"))
	row.add_child(b_let)
	var b_det := Button.new()
	b_det.text = "Detain / Seize Prize"
	b_det.custom_minimum_size = Vector2(0.0, 38.0)
	b_det.pressed.connect(_resolve_inspect_decision.bind("detain"))
	row.add_child(b_det)
	var b_des := Button.new()
	b_des.text = "Destroy Vessel"
	b_des.custom_minimum_size = Vector2(0.0, 38.0)
	b_des.add_theme_color_override("font_color", Color(1.0, 0.48, 0.42))
	b_des.pressed.connect(_resolve_inspect_decision.bind("destroy"))
	row.add_child(b_des)
	box.add_child(row)

	inspect_popup = overlay
	if g != null:
		g.add_child(inspect_popup)
		if str(g.state) != "pause":
			_inspect_prev_state = str(g.state)
			g.state = "pause"
			g.pause_reason = "merchant inspection"
			g._update_status()


func _resolve_inspect_decision(choice: String) -> void:
	if _inspect_resolved:
		return
	_inspect_resolved = true
	if inspect_popup != null and is_instance_valid(inspect_popup):
		inspect_popup.queue_free()
	inspect_popup = null
	var trader := _trader_by_id(inspect_target_id)
	if trader.is_empty():
		if g != null and str(g.state) == "pause" and str(g.pause_reason) == "merchant inspection":
			g.state = _inspect_prev_state if _inspect_prev_state != "" else "exec"
			g._update_status()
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
	if g != null and str(g.state) == "pause" and str(g.pause_reason) == "merchant inspection":
		g.state = _inspect_prev_state if _inspect_prev_state != "" else "exec"
	g._update_status()
	g.queue_redraw()


# ---------- Objective Evaluation & Custom Win Conditions ----------

func has_pending_hostile_reinforcements() -> bool:
	for wave in reinforcements:
		if str(wave["side"]) == "hostile" and not bool(wave["spawned"]):
			return true
	return false


func should_suppress_default_battle_end() -> bool:
	if not is_active() or objectives.is_empty():
		return false
	if has_pending_hostile_reinforcements() and g._any_alive(g.friendlies):
		return true
	var prim_kind := str(objectives[0]["kind"])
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
				var pend := has_pending_hostile_reinforcements()
				obj["detail"] = "%d enemy ship%s remaining%s" % [h_alive, "" if h_alive == 1 else "s", " (+incoming wave)" if pend else ""]
				if h_alive == 0 and not pend:
					_complete_obj(obj)
			"escort_vip":
				var vips: Array = []
				var specific := str(obj.get("vip_id", ""))
				if specific != "":
					var one := _trader_by_id(specific)
					if not one.is_empty():
						vips.append(one)
				else:
					for trader in traders:
						if str(trader["role"]) == "vip":
							vips.append(trader)
				var st := _terrain_by_id(str(obj["target_id"]))
				if vips.is_empty():
					obj["detail"] = "No VIP assigned"
				else:
					var alive_v := 0
					var docked_v := 0
					var best_d := INF
					for v in vips:
						if bool(v["alive"]):
							alive_v += 1
						if bool(v["docked"]):
							docked_v += 1
						elif not st.is_empty():
							best_d = minf(best_d, Vector2(v["pos"]).distance_to(Vector2(st["pos"])))
					if docked_v >= 1:
						obj["detail"] = "%d/%d VIP docked safely!" % [docked_v, vips.size()]
						_complete_obj(obj)
					elif alive_v == 0:
						_fail_obj(obj, "All VIP freighters were destroyed!")
					elif not st.is_empty():
						obj["detail"] = "%d/%d alive · %d hx to %s" % [alive_v, vips.size(), roundi(best_d), str(st["name"])]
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
			"capture_ship":
				var cap_tgt: Dictionary = g._ship(str(obj["target_id"]))
				if cap_tgt.is_empty() and not g.hostiles.is_empty():
					cap_tgt = g.hostiles[0]
				if cap_tgt.is_empty():
					obj["detail"] = "No target ship"
				elif bool(cap_tgt.get("captured", false)) and str(cap_tgt.get("captured_by", "")) == "friendly":
					obj["detail"] = "%s captured intact!" % str(cap_tgt["name"])
					_complete_obj(obj)
				elif not bool(cap_tgt["alive"]) and not bool(cap_tgt.get("struck", false)):
					_fail_obj(obj, "%s was destroyed instead of captured" % str(cap_tgt["name"]))
				else:
					obj["detail"] = "Board & capture %s" % g._shown_name(cap_tgt)
			"investigate_neutral":
				var targets_s: Array = []
				var specific_s := str(obj["target_id"])
				if specific_s != "":
					var one_s := _trader_by_id(specific_s)
					if not one_s.is_empty():
						targets_s.append(one_s)
				else:
					for trader in traders:
						if str(trader["role"]) == "suspicious":
							targets_s.append(trader)
				if targets_s.is_empty():
					obj["detail"] = "No suspicious target"
				else:
					var done_s := 0
					var spotted_s := 0
					for s_tr in targets_s:
						if bool(s_tr["inspected"]):
							done_s += 1
						if bool(s_tr["spotted"]):
							spotted_s += 1
					if done_s >= targets_s.size():
						obj["detail"] = "%d/%d inspected!" % [done_s, targets_s.size()]
						_complete_obj(obj)
					else:
						obj["detail"] = "%d/%d inspected (%d spotted)" % [done_s, targets_s.size(), spotted_s]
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
	_evaluate_guided_steps()


func _evaluate_guided_steps() -> void:
	if guided_steps.is_empty() or g == null:
		return
	for m_item in g.missiles:
		if typeof(m_item) != TYPE_DICTIONARY:
			continue
		var m: Dictionary = m_item as Dictionary
		if str(m.get("side", "")) == "friendly" and not bool(m.get("probe", false)) and float(m.get("alpha_mult", 1.0)) > 1.05:
			_drill_alpha_salvo_fired = true
		if str(m.get("side", "")) == "friendly" and str(m.get("missile_type", "")) == "ew":
			_drill_ew_fired = true
	if not (g.ew_burst_effects as Array).is_empty():
		for ewb_r in (g.ew_burst_effects as Array):
			if not bool((ewb_r as Dictionary).get("hostile", true)):
				_drill_ew_fired = true
				break
	if not (g.cms as Array).is_empty():
		for cm_r in (g.cms as Array):
			if str((cm_r as Dictionary).get("side", "")) == "friendly":
				_drill_cm_intercepted = true
				break
	if not (g.pd_effects as Array).is_empty():
		for pd_r in (g.pd_effects as Array):
			var pds_d: Dictionary = (pd_r as Dictionary).get("ship", {}) as Dictionary
			if not pds_d.is_empty() and not bool(g._is_hostile(pds_d)):
				_drill_pd_or_laser_head = true
				break
	if not (g.laser_head_effects as Array).is_empty():
		for lh_r in (g.laser_head_effects as Array):
			if not bool((lh_r as Dictionary).get("hostile", true)):
				_drill_pd_or_laser_head = true
				break
	if not _drill_terrain_cover and not terrain.is_empty():
		for f_tc in g.friendlies:
			var ftd: Dictionary = f_tc
			if not bool(ftd.get("alive", false)):
				continue
			var fpos_t: Vector2 = Vector2(ftd.get("pos", Vector2.ZERO))
			for ti_r in terrain:
				var tid: Dictionary = ti_r
				var tk: String = str(tid.get("kind", ""))
				if (tk == "nebula" or tk == "asteroid") and ScenarioDataType.point_in_terrain(fpos_t, Vector2(tid["pos"]), Vector2(tid["radii"]), float(tid.get("rotation_deg", 0.0))):
					_drill_terrain_cover = true
					break
			if _drill_terrain_cover:
				break
	var total_steps: int = guided_steps.size()
	for idx in range(total_steps):
		var step_d: Dictionary = guided_steps[idx]
		if bool(step_d.get("done", false)):
			continue
		var chk: String = str(step_d.get("check", ""))
		if _check_guided_step(chk):
			step_d["done"] = true
			g._log("[color=#55f0ff]DRILL STEP %d/%d COMPLETE: %s[/color]" % [idx + 1, total_steps, str(step_d.get("title", ""))])


func _check_guided_step(chk: String) -> bool:
	match chk:
		"wedge_rolled_port":
			for f_item in g.friendlies:
				var f: Dictionary = f_item
				if not bool(f.get("alive", false)):
					continue
				if str(f.get("wedge_side", "")) == "port" or str(f.get("wedge_target", "")) == "port":
					return true
			return false
		"swap_broadside_ordered":
			return bool(g.get("swap_broadside_ordered"))
		"starboard_salvo_fired":
			for m_item in g.missiles:
				if typeof(m_item) != TYPE_DICTIONARY:
					continue
				var m: Dictionary = m_item as Dictionary
				if str(m.get("side", "")) != "friendly" or bool(m.get("probe", false)):
					continue
				var mounts_v: Variant = m.get("mounts", [])
				if typeof(mounts_v) == TYPE_ARRAY and (mounts_v as Array).has("starboard_broadside"):
					var sh_v: Variant = m.get("shooter", {})
					if typeof(sh_v) == TYPE_DICTIONARY:
						var sh: Dictionary = sh_v as Dictionary
						if str(sh.get("wedge_side", "")) == "" and str(sh.get("wedge_target", "")) == "":
							return true
					else:
						return true
			return false
		"defeat_enemies":
			return primary_status == "won" or (not g._any_alive(g.hostiles) and not has_pending_hostile_reinforcements())
		"qship_bait_close_22":
			for f_item in g.friendlies:
				var f: Dictionary = f_item
				if not bool(f.get("alive", false)) or not g.QShipOpsType.is_disguised(f):
					continue
				var fpos := Vector2(f.get("pos", Vector2.ZERO))
				for h_item in g.hostiles:
					var h: Dictionary = h_item
					if not bool(h.get("alive", false)) or bool(h.get("withdrawn", false)):
						continue
					var dist_h: float = fpos.distance_to(Vector2(h.get("pos", Vector2.ZERO)))
					if dist_h <= 22.0 and dist_h > g.QShipOpsType.CLOSE_SCAN_RANGE:
						return true
			return false
		"qship_unmasked_surprise":
			for f_item in g.friendlies:
				var f: Dictionary = f_item
				if not bool(f.get("alive", false)) or not g.QShipOpsType.is_qship(f):
					continue
				if not g.QShipOpsType.is_disguised(f) and int(f.get("q_alpha_cycles", 0)) > 0:
					return true
			return false
		"qship_lac_launched":
			for f_item in g.friendlies:
				var f: Dictionary = f_item
				if bool(f.get("alive", false)) and bool(f.get("is_lac_squadron", false)):
					return true
				if g.QShipOpsType.is_qship(f) and g.lac_ops != null and g.lac_ops.deployed_count(f) > 0:
					return true
			return false
		"qship_alpha_salvo_and_win":
			return primary_status == "won" or (not g._any_alive(g.hostiles) and not has_pending_hostile_reinforcements())
		"terrain_cover_used":
			return _drill_terrain_cover
		"enemy_spotted_in_terrain":
			for h_sp in g.hostiles:
				var hsd: Dictionary = h_sp
				if bool(hsd.get("alive", false)) and bool(g._detected_ship(hsd)):
					return true
			return false
		"drill_ew_fired":
			return _drill_ew_fired
		"drill_cm_intercepted":
			return _drill_cm_intercepted
		"drill_pd_or_laser_head":
			return _drill_pd_or_laser_head
	return false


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


# ---------- Map Drawing (Elliptical Terrain, Reinforcements, Traders, Objectives HUD) ----------

func _draw_station_visual(tex_kind: String, c: Vector2, sr: float, tint_col: Color) -> bool:
	if GameSettingsType.ship_render_mode() == "roll3d" and g != null and g.vector_vfx != null and g.vector_vfx.ship_3d_layer != null and bool(g.vector_vfx.ship_3d_layer.visible):
		var st_m3d_path: String = ShipSpriteLibraryType.resolve_station_model_path(tex_kind)
		if st_m3d_path != "":
			if g.vector_vfx.ship_3d_layer.add_ship(st_m3d_path, c, 0.0, 0.0, sr * 2.0, 1.0, 0.0, {"is_station": true}):
				return true
	return ShipSpriteLibraryType.draw_station(g, tex_kind, c, sr, tint_col, 0.0)


func _draw_station_label(c: Vector2, half_h: float, label_txt: String, col: Color, font: Font) -> void:
	var txt_sz: Vector2 = font.get_string_size(label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	var pad_x: float = 6.0
	var box_w: float = txt_sz.x + pad_x * 2.0
	var box_h: float = 16.0
	var box_pos := Vector2(c.x - box_w * 0.5, c.y + half_h + 6.0)
	var frame_lbls_var = g.get("_frame_ship_labels")
	if frame_lbls_var is Array:
		(frame_lbls_var as Array).append({
			"id": "st:" + label_txt,
			"kind": "station",
			"anchor": c,
			"ring": half_h,
			"pos": Vector2(box_pos.x, box_pos.y + 13.0),
			"alt_x": c.x - half_h - box_w - 10.0,
			"text": label_txt,
			"w": box_w,
			"h": box_h,
			"font_size": 11,
			"color": col,
			"priority": 75,
			"droppable": false,
		})
		return
	var br := Rect2(box_pos, Vector2(box_w, box_h))
	g.draw_rect(br, Color(0.016, 0.042, 0.066, 0.84), true)
	g.draw_rect(br, Color(col.r, col.g, col.b, 0.42), false, 1.0)
	g.draw_string(font, Vector2(box_pos.x + pad_x, box_pos.y + 12.0), label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)


func _draw_dynamic_battlefield_fields(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	# Build 411 (Packet 12): Nebula Ion-Storm Surges and Capital Ionized Wreck Clouds.
	for st in ion_storms:
		var sc: Vector2 = mid_screen + (Vector2(st["pos"]) - mid_world) * px
		var sr_px: float = maxf(10.0, float(st["radius"]) * px)
		var fade_s: float = clampf(1.0 - float(st["age"]) / maxf(1.0, float(st["duration"])), 0.15, 1.0)
		g.draw_circle(sc, sr_px, Color(0.55, 0.32, 0.98, 0.14 * fade_s))
		g.draw_arc(sc, sr_px, 0.0, TAU, 48, Color(0.74, 0.52, 1.0, 0.58 * fade_s), 1.6, true)
		var rem_s: float = maxf(0.0, float(st["duration"]) - float(st["age"]))
		g.draw_string(font, sc + Vector2(-48.0, -sr_px - 5.0), "ION STORM SURGE (%.0fs)" % rem_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.84, 0.68, 1.0, 0.90 * fade_s))
	for wc in wreck_clouds:
		var wc_c: Vector2 = mid_screen + (Vector2(wc["pos"]) - mid_world) * px
		var wr_px: float = maxf(8.0, float(wc["radius"]) * px)
		var fade_w: float = clampf(1.0 - float(wc["age"]) / maxf(1.0, float(wc["duration"])), 0.18, 1.0)
		g.draw_circle(wc_c, wr_px, Color(0.95, 0.52, 0.24, 0.16 * fade_w))
		g.draw_arc(wc_c, wr_px, 0.0, TAU, 36, Color(1.0, 0.68, 0.36, 0.52 * fade_w), 1.3, true)
		var rem_w: float = maxf(0.0, float(wc["duration"]) - float(wc["age"]))
		g.draw_string(font, wc_c + Vector2(-52.0, -wr_px - 4.0), "WRECK CLOUD · +2 ECM (%.0fs)" % rem_w, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.78, 0.48, 0.88 * fade_w))
	for fa_fx in fort_attack_flashes:
		var a_from: Vector2 = mid_screen + (Vector2(fa_fx["from"]) - mid_world) * px
		var a_to: Vector2 = mid_screen + (Vector2(fa_fx["to"]) - mid_world) * px
		var alpha_fa: float = 1.0 - clampf(float(fa_fx["age"]) / maxf(0.05, float(fa_fx["duration"])), 0.0, 1.0)
		var acol: Color = Color(0.42, 0.96, 1.0, alpha_fa) if str(fa_fx["side"]) == "friendly" else Color(1.0, 0.45, 0.32, alpha_fa)
		g.draw_line(a_from, a_to, acol, 2.4, true)
		g.draw_circle(a_to, 4.5 * alpha_fa, Color(1.0, 0.86, 0.45, alpha_fa))


func draw_terrain_and_entities(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
	_draw_dynamic_battlefield_fields(mid_world, mid_screen, px, font)
	if not is_active():
		return
	for t_item in terrain:
		var c: Vector2 = mid_screen + (Vector2(t_item["pos"]) - mid_world) * px
		var radii := Vector2(t_item["radii"])
		var r_px := radii * px
		var rot := float(t_item.get("rotation_deg", 0.0))
		var kind := str(t_item["kind"])
		var dens := str(t_item.get("density", "standard"))
		var max_r_px := maxf(r_px.x, r_px.y)
		match kind:
			"nebula":
				var neb_tex: ImageTexture = _get_nebula_volumetric_tex(t_item)
				var rot_rad: float = deg_to_rad(rot)
				var draw_sz: Vector2 = r_px * 2.24
				var gt_neb: float = float(g.get("game_time")) if g != null and g.get("game_time") != null else 0.0
				var drift_seed: float = float(absi(hash(str(t_item.get("name", "neb")))) % 628) * 0.01
				var drift_off := Vector2(sin(gt_neb * 0.08 + drift_seed), cos(gt_neb * 0.06 + drift_seed)) * clampf(max_r_px * 0.045, 2.0, 14.0)
				# Base volumetric FBM cloud pass + softly counter-drifting ionized filament pass
				g.draw_set_transform(c, rot_rad, Vector2.ONE)
				g.draw_texture_rect(neb_tex, Rect2(-draw_sz * 0.5, draw_sz), false, Color(1.0, 1.0, 1.0, 0.92))
				g.draw_set_transform(c + drift_off, rot_rad + 0.08, Vector2.ONE)
				g.draw_texture_rect(neb_tex, Rect2(-draw_sz * 0.44, draw_sz * 0.88), false, Color(1.0, 1.0, 1.0, 0.48))
				g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				# Subtle ionized dust-mote sparkles inside the cloud
				var mote_rng := RandomNumberGenerator.new()
				mote_rng.seed = absi(hash(str(t_item.get("name", "neb")) + "|motes"))
				var mote_n: int = 16 if dens == "dense" else (11 if dens == "standard" else 7)
				for mi in range(mote_n):
					var ma_off: Vector2 = Vector2(mote_rng.randf_range(-0.62, 0.62) * r_px.x, mote_rng.randf_range(-0.62, 0.62) * r_px.y).rotated(rot_rad)
					var tw_m: float = 0.35 + 0.65 * sin(gt_neb * 1.4 + float(mi) * 1.9 + drift_seed)
					g.draw_circle(c + ma_off, mote_rng.randf_range(0.9, 1.8), Color(0.76, 0.92, 1.0, 0.24 * tw_m))
				var hov_neb: bool = Vector2(g.map_hover).distance_to(c) <= max_r_px * 1.05
				if bool(g.get("arcs_pinned")) or hov_neb:
					var u_out: PackedVector2Array = t_item.get("unit_outer", PackedVector2Array())
					var outer: PackedVector2Array = _transform_unit_ellipse(u_out, c, px, _scratch_poly) if not u_out.is_empty() else ScenarioDataType.ellipse_points(c, r_px, rot, 56)
					var n_pts: int = outer.size()
					var perim_a: float = 0.38 if bool(g.get("arcs_pinned")) else 0.24
					for ni in range(0, n_pts, 2):
						g.draw_line(outer[ni], outer[(ni + 1) % n_pts], Color(0.58, 0.78, 0.96, perim_a), 1.0, true)
				var ov_p_n: String = str(g.map_overlay.preset) if g.get("map_overlay") != null else "clean"
				var show_full_n: bool = hov_neb or bool(g.get("arcs_pinned")) or ov_p_n == "full"
				if show_full_n or (ov_p_n != "minimal" and max_r_px >= 28.0):
					var n_lbl: String = str(t_item["name"]).to_upper()
					if show_full_n:
						var smult: int = roundi(ScenarioDataType.terrain_sensor_mult("nebula", dens) * 100.0)
						var beam_pen_n: int = roundi((1.0 - ScenarioDataType.terrain_beam_accuracy_mult("nebula", dens)) * 100.0)
						var mql_pen_n: int = ScenarioDataType.terrain_mql_penalty("nebula", dens)
						var los_tag_n: String = " · LOS block" if dens == "dense" else ""
						var mql_tag_n: String = (" · +%d MQL" % mql_pen_n) if mql_pen_n > 0 else ""
						n_lbl = "%s (%s Nebula · %d%% sens%s · -%d%% beam%s)" % [str(t_item["name"]), dens.capitalize(), smult, los_tag_n, beam_pen_n, mql_tag_n]
					var n_sz: Vector2 = font.get_string_size(n_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
					var n_w: float = n_sz.x + 10.0
					var n_pos: Vector2 = c + Vector2(-n_w * 0.5, -r_px.y - 6.0)
					var n_col := Color(0.76, 0.86, 0.98, 0.90 if show_full_n else 0.72)
					var fl_n = g.get("_frame_ship_labels")
					if fl_n is Array:
						(fl_n as Array).append({
							"id": "ter:neb:" + str(t_item["name"]),
							"kind": "terrain",
							"anchor": c,
							"ring": r_px.y,
							"pos": n_pos,
							"text": n_lbl,
							"w": n_w,
							"h": 15.0,
							"font_size": 10,
							"color": n_col,
							"priority": 85 if hov_neb else 20,
							"droppable": not hov_neb,
							"max_disp": 48.0,
						})
					else:
						g.draw_rect(Rect2(n_pos.x - 4.0, n_pos.y - 11.0, n_sz.x + 8.0, 15.0), Color(0.016, 0.040, 0.062, 0.76), true)
						g.draw_string(font, n_pos, n_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, n_col)
			"asteroid":
				var ast_d: Dictionary = _get_asteroid_cluster_data(t_item)
				var d_tex: GradientTexture2D = _ensure_asteroid_dust_tex()
				var field_w_pos: Vector2 = Vector2(t_item["pos"])
				var l_dir_a := Vector2(-0.72, -0.68)
				if g != null and g.tactical_map_draw_ops != null and g.tactical_map_draw_ops.has_method("get_light_dir"):
					l_dir_a = g.tactical_map_draw_ops.get_light_dir()
				# 1. Soft mineral dust haze clouds (no hard ellipse outline border!)
				for cl_raw in (ast_d["clouds"] as Array):
					var cl: Dictionary = cl_raw as Dictionary
					var cp: Vector2 = mid_screen + (field_w_pos + Vector2(cl["off"]) - mid_world) * px
					var cr: float = maxf(34.0, max_r_px * float(cl["scale"]))
					g.draw_texture_rect(d_tex, Rect2(cp - Vector2(cr, cr), Vector2(cr * 2.0, cr * 2.0)), false, Color(1.0, 1.0, 1.0, float(cl["a"])))
				# Optional faint dashed perimeter ONLY when tactical arcs pinned (keeps space organic otherwise)
				if bool(g.get("arcs_pinned")):
					var au_out: PackedVector2Array = t_item.get("unit_outer", PackedVector2Array())
					var a_outer: PackedVector2Array = _transform_unit_ellipse(au_out, c, px, _scratch_poly) if not au_out.is_empty() else ScenarioDataType.ellipse_points(c, r_px, rot, 48)
					var ao_n: int = a_outer.size()
					for ri_k in range(0, ao_n, 2):
						g.draw_line(a_outer[ri_k], a_outer[(ri_k + 1) % ao_n], Color(0.76, 0.67, 0.55, 0.28), 1.0, true)
				# 2. Scattered rubble & mineral gravel shards
				for sh_raw in (ast_d["shards"] as Array):
					var sh_d: Dictionary = sh_raw as Dictionary
					var sp_r: Vector2 = mid_screen + (field_w_pos + Vector2(sh_d["off"]) - mid_world) * px
					var s_sz: float = clampf(float(sh_d["sz"]) * (0.55 + px * 0.045), 1.1, 4.2)
					var sh_c := Color(0.70, 0.64, 0.56, float(sh_d["a"])) if bool(sh_d["bright"]) else Color(0.32, 0.30, 0.28, float(sh_d["a"]))
					g.draw_circle(sp_r, s_sz, sh_c)
				# 3. Hero craggy sunlit 2D boulders (depth drop shadow + directional sun facet + shadow base + rim)
				for bd_raw in (ast_d["boulders"] as Array):
					var bd: Dictionary = bd_raw as Dictionary
					var bp: Vector2 = mid_screen + (field_w_pos + Vector2(bd["off"]) - mid_world) * px
					var b_rad: float = clampf(float(bd["sz"]) * (0.42 + px * 0.095), 3.6, 22.0)
					var b_verts: PackedVector2Array = bd["verts"] as PackedVector2Array
					var b_lit: PackedVector2Array = bd["lit"] as PackedVector2Array
					var bv_n: int = b_verts.size()
					_scratch_poly.resize(bv_n)
					_scratch_ring.resize(bv_n + 1)
					_scratch_lit.resize(bv_n)
					for bvi in range(bv_n):
						var pt_b: Vector2 = bp + b_verts[bvi] * b_rad
						_scratch_poly[bvi] = pt_b
						_scratch_ring[bvi] = pt_b
						_scratch_lit[bvi] = bp + b_lit[bvi] * b_rad
					_scratch_ring[bv_n] = _scratch_poly[0]
					var bt: float = float(bd["tint"])
					g.draw_circle(bp - l_dir_a * (b_rad * 0.24), b_rad * 0.88, Color(0.01, 0.015, 0.024, 0.36))
					var shadow_col := Color(clampf(0.14 * bt, 0.09, 0.22), clampf(0.16 * bt, 0.10, 0.24), clampf(0.18 * bt, 0.11, 0.26), 0.96)
					var sunlit_col := Color(clampf(0.44 * bt, 0.28, 0.58), clampf(0.41 * bt, 0.26, 0.55), clampf(0.37 * bt, 0.24, 0.50), 0.92)
					g.draw_colored_polygon(_scratch_poly, shadow_col)
					g.draw_colored_polygon(_scratch_lit, sunlit_col)
					g.draw_line(bp + (bd["crag_a"] as Vector2) * b_rad, bp + (bd["crag_b"] as Vector2) * b_rad, Color(0.08, 0.09, 0.10, 0.72), 1.0, true)
					g.draw_polyline(_scratch_ring, Color(0.10, 0.11, 0.12, 0.88), 1.0, true)
					# Crisp sunlit rim highlight
					for ei in range(bv_n):
						var pa_e: Vector2 = b_verts[ei]
						var pb_e: Vector2 = b_verts[(ei + 1) % bv_n]
						var mid_raw: Vector2 = pa_e + pb_e
						if mid_raw.length_squared() > 1e-6 and mid_raw.normalized().dot(l_dir_a) > 0.25:
							g.draw_line(_scratch_poly[ei], _scratch_poly[(ei + 1) % bv_n], Color(0.78, 0.76, 0.72, 0.64), 1.35, true)
				var hov_ast: bool = Vector2(g.map_hover).distance_to(c) <= max_r_px * 1.05
				var ov_p_a: String = str(g.map_overlay.preset) if g.get("map_overlay") != null else "clean"
				var show_full_a: bool = hov_ast or bool(g.get("arcs_pinned")) or ov_p_a == "full"
				if show_full_a or (ov_p_a != "minimal" and max_r_px >= 28.0):
					var a_lbl: String = str(t_item["name"]).to_upper()
					if show_full_a:
						var mql_p: int = ScenarioDataType.terrain_mql_penalty("asteroid", dens)
						var beam_pen_a: int = roundi((1.0 - ScenarioDataType.terrain_beam_accuracy_mult("asteroid", dens)) * 100.0)
						a_lbl = "%s (%s · +%d MQL · -%d%% beam)" % [str(t_item["name"]).to_upper(), dens.capitalize(), mql_p, beam_pen_a]
					var a_sz: Vector2 = font.get_string_size(a_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
					var a_w: float = a_sz.x + 10.0
					var a_pos: Vector2 = c + Vector2(-a_w * 0.5, -r_px.y - 6.0)
					var a_col := Color(0.84, 0.80, 0.74, 0.90 if show_full_a else 0.72)
					var fl_a = g.get("_frame_ship_labels")
					if fl_a is Array:
						(fl_a as Array).append({
							"id": "ter:ast:" + str(t_item["name"]),
							"kind": "terrain",
							"anchor": c,
							"ring": r_px.y,
							"pos": a_pos,
							"text": a_lbl,
							"w": a_w,
							"h": 15.0,
							"font_size": 10,
							"color": a_col,
							"priority": 85 if hov_ast else 20,
							"droppable": not hov_ast,
							"max_disp": 48.0,
						})
					else:
						g.draw_rect(Rect2(a_pos.x - 4.0, a_pos.y - 11.0, a_sz.x + 8.0, 14.0), Color(0.016, 0.040, 0.062, 0.76), true)
						g.draw_string(font, a_pos, a_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, a_col)
			"station":
				var ship_sc: float = float(g._ship_scale(px))
				var rad_mult: float = clampf(maxf(radii.x, radii.y) / 16.0, 0.88, 1.22)
				var ikind: String = str(t_item.get("infra_kind", ""))
				var o_side: String = str(t_item.get("owner_side", "neutral"))
				var s_rng: float = float(t_item.get("sensor_range", 0.0))
				var is_f: bool = bool(t_item.get("fouled", false))
				var ftier: int = clampi(int(t_item.get("tier", 1)), 1, 3)
				var sr: float = clampf(ship_sc * 3.9 * rad_mult, 24.0, 540.0)
				if ikind == "shipyard":
					sr = clampf(ship_sc * 5.2 * rad_mult, 28.0, 640.0)
				elif ikind == "depot":
					sr = clampf(ship_sc * 4.2 * rad_mult, 25.0, 560.0)
				elif ikind == "fort":
					sr = clampf(ship_sc * (3.4 + float(ftier - 1) * 0.55) * rad_mult, 24.0, 560.0)
				elif ikind == "claim_station":
					sr = clampf(ship_sc * 2.9 * rad_mult, 20.0, 420.0)
				if o_side == "friendly" and s_rng > 1.0 and not is_f:
					g.draw_arc(c, s_rng * px, 0.0, TAU, 64, Color(0.36, 0.88, 1.0, 0.09), 1.0, true)
				if ikind == "fort" and not is_f and (o_side == "friendly" or o_side == "hostile"):
					var f_aura_col := Color(0.45, 0.92, 1.0, 0.16) if o_side == "friendly" else Color(1.0, 0.45, 0.36, 0.16)
					g.draw_arc(c, fort_aura_range(ftier) * px, 0.0, TAU, 56, f_aura_col, 1.0, true)
				elif ikind != "shipyard" and ikind != "depot" and ikind != "fort" and ikind != "claim_station":
					g.draw_arc(c, STATION_DOCK_RANGE * px, 0.0, TAU, 48, Color(0.55, 0.95, 0.85, 0.30), 1.0, true)
				var st_in_view: bool = true
				if g.is_inside_tree():
					var vp_r: Rect2 = g.get_viewport_rect()
					st_in_view = vp_r.grow(sr * 1.4 + 160.0).has_point(c)
				if st_in_view:
					var ring_a: float = lerpf(0.38, 0.14, clampf((sr - 48.0) / 160.0, 0.0, 1.0))
					var ring_segs: int = 64 if sr >= 64.0 else 36
					var tex_kind: String = ikind if (ikind == "shipyard" or ikind == "depot" or ikind == "fort") else "station"
					var st_dims: Vector2 = ShipSpriteLibraryType.station_draw_dims(tex_kind, sr)
					var lbl_half_h: float = (st_dims.y * 0.5) if st_dims.y > 0.5 else sr
					if ikind == "shipyard":
						var y_col := Color(0.98, 0.82, 0.34, 0.96) if o_side != "hostile" else Color(1.0, 0.56, 0.32, 0.96)
						var drew_y: bool = _draw_station_visual("shipyard", c, sr, y_col)
						if drew_y:
							g.draw_arc(c, sr * 1.08, 0.0, TAU, ring_segs, Color(y_col.r, y_col.g, y_col.b, ring_a), 1.2, true)
						else:
							var d_pts := PackedVector2Array([c + Vector2(0.0, -sr), c + Vector2(sr, 0.0), c + Vector2(0.0, sr), c + Vector2(-sr, 0.0)])
							g.draw_colored_polygon(d_pts, Color(y_col.r, y_col.g, y_col.b, 0.24))
							d_pts.append(d_pts[0])
							g.draw_polyline(d_pts, y_col, 1.8, true)
						_draw_station_label(c, lbl_half_h, "SHIPYARD: %s" % str(t_item["name"]), y_col, font)
					elif ikind == "depot":
						var d_col := Color(0.34, 0.94, 0.64, 0.95) if o_side != "hostile" else Color(1.0, 0.58, 0.36, 0.95)
						if not is_f:
							g.draw_arc(c, DEPOT_REARM_RANGE * px, 0.0, TAU, 40, Color(d_col.r, d_col.g, d_col.b, 0.22), 1.1, true)
							for rsh in (g.friendlies if o_side == "friendly" else g.hostiles):
								if bool(rsh.get("alive", false)) and str(rsh.get("depot_rearm_id", "")) == str(t_item.get("id", "")) and float(rsh.get("depot_rearm_t", 0.0)) > 0.05:
									var rsp: Vector2 = mid_screen + (Vector2(rsh["pos"]) - mid_world) * px
									g.draw_line(c, rsp, Color(0.42, 1.0, 0.72, 0.75), 1.8, true)
									g.draw_string(font, (c + rsp) * 0.5 + Vector2(6.0, -4.0), "REARM %.1fs" % maxf(0.0, DEPOT_REARM_TIME - float(rsh["depot_rearm_t"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.55, 1.0, 0.78, 0.95))
						var drew_d: bool = _draw_station_visual("depot", c, sr, d_col)
						if drew_d:
							g.draw_arc(c, sr * 1.08, 0.0, TAU, ring_segs, Color(d_col.r, d_col.g, d_col.b, ring_a), 1.2, true)
						else:
							var box_r := Rect2(c - Vector2(sr * 0.78, sr * 0.78), Vector2(sr * 1.56, sr * 1.56))
							g.draw_rect(box_r, Color(d_col.r, d_col.g, d_col.b, 0.22), true)
							g.draw_rect(box_r, d_col, false, 1.8)
						_draw_station_label(c, lbl_half_h, "DEPOT: %s [12hx CM REARM]" % str(t_item["name"]), d_col, font)
					elif ikind == "fort":
						var is_sup: bool = bool(t_item.get("suppressed", false))
						var is_cap: bool = bool(t_item.get("captured", false))
						var f_col := Color(0.45, 0.92, 1.0, 0.98) if o_side == "friendly" else (Color(1.0, 0.45, 0.36, 0.98) if o_side == "hostile" else Color(0.76, 0.86, 0.96, 0.92))
						if is_sup:
							f_col = Color(0.62, 0.64, 0.68, 0.82)
						elif is_f:
							f_col = Color(0.88, 0.45, 0.88, 0.92)
						var drew_f: bool = _draw_station_visual("fort", c, sr, f_col)
						if drew_f:
							g.draw_arc(c, sr * 1.08, 0.0, TAU, ring_segs, Color(f_col.r, f_col.g, f_col.b, ring_a * 1.15), 1.4, true)
						else:
							var f_pts := PackedVector2Array()
							for k in range(8):
								f_pts.append(c + Vector2.from_angle(TAU * float(k) / 8.0) * sr)
							g.draw_colored_polygon(f_pts, Color(f_col.r, f_col.g, f_col.b, 0.34))
							f_pts.append(f_pts[0])
							g.draw_polyline(f_pts, f_col, 2.0, true)
						var fhp: float = float(t_item.get("hp", 140.0))
						var fhp_max: float = maxf(1.0, float(t_item.get("hp_max", 140.0)))
						if fhp < fhp_max and not is_sup:
							var bw: float = 42.0
							var br := Rect2(c.x - bw * 0.5, c.y + lbl_half_h + 17.0, bw, 4.0)
							g.draw_rect(br, Color(0.05, 0.08, 0.12, 0.85), true)
							g.draw_rect(Rect2(br.position, Vector2(bw * clampf(fhp / fhp_max, 0.0, 1.0), 4.0)), f_col, true)
						var fmql: int = fort_mql_bonus_for_tier(ftier)
						var f_tag := "%s [SUPPRESSED]" % str(t_item["name"]) if is_sup else ("%s [FOULED]" % str(t_item["name"]) if is_f else "ORBITAL FORT: %s [T%d · PD · %d MQL%s]" % [str(t_item["name"]), ftier, fmql, " · CAPTURED" if is_cap else ""])
						_draw_station_label(c, lbl_half_h, f_tag, f_col, font)
					elif ikind == "claim_station":
						var c_col := Color(0.42, 0.94, 0.98, 0.95) if o_side != "hostile" else Color(1.0, 0.56, 0.36, 0.95)
						var drew_c: bool = _draw_station_visual("station", c, sr, c_col)
						if drew_c:
							g.draw_arc(c, sr * 1.08, 0.0, TAU, ring_segs, Color(c_col.r, c_col.g, c_col.b, ring_a), 1.2, true)
						else:
							g.draw_arc(c, sr * 0.9, 0.0, TAU, 24, c_col, 1.7, true)
							g.draw_line(c + Vector2(-sr * 0.5, 0.0), c + Vector2(sr * 0.5, 0.0), c_col, 1.3)
							g.draw_line(c + Vector2(0.0, -sr * 0.5), c + Vector2(0.0, sr * 0.5), c_col, 1.3)
						_draw_station_label(c, lbl_half_h, "CLAIM STATION: %s" % str(t_item["name"]), c_col, font)
					else:
						var st_col := Color(0.72, 0.96, 1.0, 0.95) if o_side != "hostile" else Color(1.0, 0.56, 0.36, 0.95)
						var drew_s: bool = _draw_station_visual("station", c, sr, st_col)
						if drew_s:
							g.draw_arc(c, sr * 1.08, 0.0, TAU, ring_segs, Color(st_col.r, st_col.g, st_col.b, ring_a), 1.2, true)
						else:
							var pts := PackedVector2Array()
							for k in range(8):
								pts.append(c + Vector2.from_angle(TAU * float(k) / 8.0) * sr)
							g.draw_colored_polygon(pts, Color(0.28, 0.62, 0.75, 0.45))
							pts.append(pts[0])
							g.draw_polyline(pts, Color(0.65, 0.95, 1.0, 0.95), 1.8, true)
						_draw_station_label(c, lbl_half_h, "STATION: %s" % str(t_item["name"]), st_col, font)
			"jump_point":
				g.draw_circle(c, max_r_px, Color(0.25, 0.85, 1.0, 0.08))
				g.draw_arc(c, max_r_px, 0.0, TAU, 64, Color(0.45, 0.95, 1.0, 0.72), 2.0, true)
				g.draw_arc(c, maxf(6.0, max_r_px * 0.35), 0.0, TAU, 32, Color(1.0, 0.88, 0.42, 0.85), 1.5, true)
				g.draw_string(font, c + Vector2(-58, -max_r_px - 6), "JUMP POINT: %s [10s EXIT]" % str(t_item["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.55, 0.96, 1.0, 0.95))
				for jsh in g.fleet:
					if bool(jsh.get("alive", false)) and str(jsh.get("jump_escape_id", "")) == str(t_item.get("id", "")) and float(jsh.get("jump_escape_t", 0.0)) > 0.05:
						var jsp: Vector2 = mid_screen + (Vector2(jsh["pos"]) - mid_world) * px
						var jfrac: float = clampf(float(jsh["jump_escape_t"]) / JUMP_ESCAPE_TIME, 0.0, 1.0)
						g.draw_arc(jsp, 16.0, -PI * 0.5, -PI * 0.5 + TAU * jfrac, 24, Color(0.45, 0.98, 1.0, 0.95), 2.4, true)
						g.draw_string(font, jsp + Vector2(18.0, -4.0), "TRANSLATING %.1fs" % maxf(0.0, JUMP_ESCAPE_TIME - float(jsh["jump_escape_t"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.55, 0.98, 1.0, 0.98))
	# Hyper-translation reinforcement flashes
	for rf_fx in reinf_flashes:
		var rc: Vector2 = mid_screen + (Vector2(rf_fx["pos"]) - mid_world) * px
		var t_f := clampf(float(rf_fx["age"]) / float(rf_fx["duration"]), 0.0, 1.0)
		var fcol := Color(0.45, 0.92, 1.0) if str(rf_fx["side"]) == "friendly" else Color(1.0, 0.48, 0.35)
		g.draw_arc(rc, lerpf(6.0, 48.0, t_f), 0.0, TAU, 48, Color(fcol, 1.0 - t_f), 2.5, true)
		g.draw_string(font, rc + Vector2(12, -8), "HYPER TRANSLATION!", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(fcol, 1.0 - t_f))
	# Orbital Defense Station point-defense laser flashes
	for pd_fx in fort_pd_flashes:
		var p_from: Vector2 = mid_screen + (Vector2(pd_fx["from"]) - mid_world) * px
		var p_to: Vector2 = mid_screen + (Vector2(pd_fx["to"]) - mid_world) * px
		var alpha_pd: float = 1.0 - clampf(float(pd_fx["age"]) / maxf(0.05, float(pd_fx["duration"])), 0.0, 1.0)
		var pcol: Color = Color(0.42, 0.95, 1.0, alpha_pd) if str(pd_fx["side"]) == "friendly" else Color(1.0, 0.45, 0.32, alpha_pd)
		g.draw_line(p_from, p_to, pcol, 2.2, true)
		g.draw_circle(p_to, 3.5 * alpha_pd, Color(1.0, 0.95, 0.72, alpha_pd))
	# Crippled ships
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
	# Neutral / VIP / Suspicious traders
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
		var face: float = float(trader.get("facing", 0.0))
		var half_len: float = clampf(float(g._ship_scale(px)) * (1.22 if role == "vip" else 1.02) * 1.15, 11.0, 260.0)
		var hull := ShipSilhouetteType.place_points(ShipSilhouetteType.transport_outline(), ts, face, half_len)
		if role == "vip":
			g.draw_arc(ts, half_len * 1.28, 0.0, TAU, 28, Color(tcol, 0.35), 1.2, true)
		g.draw_colored_polygon(hull, Color(tcol.r * 0.65, tcol.g * 0.65, tcol.b * 0.65, 0.92))
		var outline_loop := hull.duplicate()
		outline_loop.append(hull[0])
		g.draw_polyline(outline_loop, Color(tcol, 0.98), 1.5, true)
		var ribs := ShipSilhouetteType.place_points(ShipSilhouetteType.transport_cargo_ribs(), ts, face, half_len)
		for ri in range(0, ribs.size() - 1, 2):
			g.draw_line(ribs[ri], ribs[ri + 1], Color(0.06, 0.10, 0.16, 0.75), 1.0)
		var fwd_vec := Vector2.from_angle(face)
		g.draw_circle(ts + fwd_vec * (half_len * 0.76), maxf(1.6, half_len * 0.10), Color(0.95, 0.98, 1.0, 0.92))
		var state_tag := " [DOCKED]" if bool(trader["docked"]) else (" [INSPECTED]" if bool(trader["inspected"]) else (" [?]" if role == "suspicious" else ""))
		g.draw_string(font, ts + Vector2(half_len + 6.0, 4.0), "%s%s" % [str(trader["name"]), state_tag], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, tcol)
	# Build 287: Draw queued & active scenario boarding tethers
	for fs_t in g.friendlies:
		var fsd_t: Dictionary = fs_t
		if not bool(fsd_t.get("alive", false)):
			continue
		var q_tid_d: String = str(fsd_t.get("scenario_interact_target_id", ""))
		if q_tid_d == "":
			continue
		var q_kind_d: String = str(fsd_t.get("scenario_interact_kind", ""))
		var tgt_d: Dictionary = _trader_by_id(q_tid_d) if q_kind_d == "inspect" else _crippled_by_id(q_tid_d)
		if tgt_d.is_empty() or not bool(tgt_d.get("alive", false)):
			continue
		var p_a: Vector2 = mid_screen + (Vector2(fsd_t["pos"]) - mid_world) * px
		var p_b: Vector2 = mid_screen + (Vector2(tgt_d["pos"]) - mid_world) * px
		g.draw_dashed_line(p_a, p_b, Color(0.45, 0.92, 1.0, 0.72), 1.6, 6.0)
		var mid_ab: Vector2 = (p_a + p_b) * 0.5
		g.draw_string(font, mid_ab + Vector2(6.0, -4.0), "BOARDING QUEUED (close to %d hx)" % int(INTERACT_RANGE), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.55, 0.95, 1.0, 0.90))
	for tx_d in active_transfers:
		var sh_tx: Dictionary = g._ship(str(tx_d["ship_id"]))
		if sh_tx.is_empty() or not bool(sh_tx.get("alive", false)):
			continue
		var tgt_tx: Dictionary = _trader_by_id(str(tx_d["target_id"])) if str(tx_d["kind"]) == "inspect" else _crippled_by_id(str(tx_d["target_id"]))
		if tgt_tx.is_empty():
			continue
		var tx_a: Vector2 = mid_screen + (Vector2(sh_tx["pos"]) - mid_world) * px
		var tx_b: Vector2 = mid_screen + (Vector2(tgt_tx["pos"]) - mid_world) * px
		g.draw_line(tx_a, tx_b, Color(0.42, 1.0, 0.78, 0.92), 2.2, true)
		var tx_mid: Vector2 = (tx_a + tx_b) * 0.5
		g.draw_string(font, tx_mid + Vector2(6.0, -4.0), "BOARDING (%.0fs)" % maxf(0.0, float(tx_d["left"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.55, 1.0, 0.80, 0.96))


func _ensure_asteroid_dust_tex() -> GradientTexture2D:
	if _asteroid_dust_tex != null:
		return _asteroid_dust_tex
	var grad := Gradient.new()
	grad.set_color(0, Color(0.62, 0.52, 0.40, 0.22))
	grad.set_color(1, Color(0.18, 0.22, 0.26, 0.0))
	grad.add_point(0.48, Color(0.40, 0.36, 0.32, 0.08))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.98, 0.5)
	gt.width = 96
	gt.height = 96
	_asteroid_dust_tex = gt
	return gt


func _get_nebula_volumetric_tex(t_item: Dictionary) -> ImageTexture:
	var n_name: String = str(t_item.get("name", "nebula"))
	var dens: String = str(t_item.get("density", "standard"))
	var rad_v: Vector2 = Vector2(t_item.get("radii", Vector2(40.0, 30.0)))
	var key: String = "%s|%s|%.0f,%.0f" % [n_name, dens, rad_v.x, rad_v.y]
	if _nebula_vol_cache.has(key):
		return _nebula_vol_cache[key] as ImageTexture
	var sz: int = 224
	var seed_val: int = absi(hash(key))
	var n_billow := FastNoiseLite.new()
	n_billow.seed = seed_val
	n_billow.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_billow.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_billow.fractal_octaves = 4
	n_billow.frequency = 0.022
	var n_ridge := FastNoiseLite.new()
	n_ridge.seed = seed_val + 317
	n_ridge.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	n_ridge.fractal_octaves = 3
	n_ridge.frequency = 0.032
	var img_b: Image = n_billow.get_image(sz, sz)
	var img_r: Image = n_ridge.get_image(sz, sz)
	var out: Image = Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	var palettes: Array = [
		[Color(0.24, 0.62, 0.72), Color(0.46, 0.30, 0.74), Color(0.70, 0.90, 0.98)], # Ion Teal-Violet
		[Color(0.68, 0.42, 0.22), Color(0.54, 0.24, 0.18), Color(0.94, 0.74, 0.46)], # Carina Amber-Rust
		[Color(0.22, 0.44, 0.78), Color(0.62, 0.26, 0.66), Color(0.74, 0.84, 1.00)], # Graviton Sapphire-Magenta
		[Color(0.62, 0.38, 0.24), Color(0.28, 0.24, 0.58), Color(0.88, 0.72, 0.56)], # Silesian Copper-Indigo
	]
	var pal: Array = palettes[absi(hash(n_name)) % palettes.size()] as Array
	var col_a: Color = pal[0] as Color
	var col_b: Color = pal[1] as Color
	var col_hi: Color = pal[2] as Color
	var peak_a: float = 0.74 if dens == "dense" else (0.38 if dens == "light" else 0.56)
	var half: float = float(sz) * 0.5
	for y in range(sz):
		var dy: float = (float(y) - half) / half
		for x in range(sz):
			var dx: float = (float(x) - half) / half
			var r_raw: float = sqrt(dx * dx + dy * dy)
			var fb: float = img_b.get_pixel(x, y).r
			var fr: float = img_r.get_pixel(x, y).r
			# Domain-warped radial fade so edges dissolve into wispy tendrils, never hard ovals
			var warp_r: float = r_raw + (fb - 0.5) * 0.44
			var mask: float = clampf(1.0 - smoothstep(0.32, 0.96, warp_r), 0.0, 1.0)
			if mask <= 0.004:
				out.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				continue
			var billow: float = smoothstep(0.24, 0.82, fb)
			var fil: float = smoothstep(0.56, 0.94, fr)
			var core_col: Color = col_a.lerp(col_b, clampf(fr * 0.85, 0.0, 1.0))
			core_col = core_col.lerp(col_hi, fil * mask * 0.48)
			var alpha: float = clampf(mask * (0.30 + billow * 0.58 + fil * 0.34) * peak_a, 0.0, peak_a)
			out.set_pixel(x, y, Color(core_col.r, core_col.g, core_col.b, alpha))
	var tex: ImageTexture = ImageTexture.create_from_image(out)
	_nebula_vol_cache[key] = tex
	return tex


func _get_asteroid_cluster_data(t_item: Dictionary) -> Dictionary:
	var dens: String = str(t_item.get("density", "standard"))
	var rot_deg: float = float(t_item.get("rotation_deg", 0.0))
	var rad_v: Vector2 = Vector2(t_item.get("radii", Vector2(20.0, 14.0)))
	if rad_v.length() < 1.0:
		var rf_fb: float = float(t_item.get("radius", 20.0))
		rad_v = Vector2(rf_fb, rf_fb)
	var key: String = "%s|%s|%s|%.1f|%.1f,%.1f" % [str(t_item.get("name", "")), dens, str(t_item.get("pos", Vector2.ZERO)), rot_deg, rad_v.x, rad_v.y]
	if _asteroid_field_cache.has(key):
		return _asteroid_field_cache[key] as Dictionary
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var rot_f: float = deg_to_rad(rot_deg)
	var ca: float = cos(rot_f)
	var sa: float = sin(rot_f)
	var area_scale: float = clampf((rad_v.x * rad_v.y) / 1400.0, 0.85, 2.6)
	var base_cloud_n: int = 18 if dens == "dense" else (10 if dens == "light" else 14)
	var base_hero_n: int = 12 if dens == "dense" else (5 if dens == "light" else 8)
	var base_b_count: int = rng.randi_range(36, 44) if dens == "dense" else (rng.randi_range(14, 18) if dens == "light" else rng.randi_range(24, 30))
	var base_shard_n: int = 125 if dens == "dense" else (55 if dens == "light" else 85)
	var cloud_n: int = mini(28, int(round(float(base_cloud_n) * clampf(area_scale * 0.78, 0.9, 1.8))))
	var hero_n: int = mini(18, int(round(float(base_hero_n) * clampf(area_scale * 0.85, 0.9, 1.8))))
	var b_count: int = mini(72, int(round(float(base_b_count) * clampf(area_scale * 0.88, 0.9, 2.0))))
	var shard_n: int = mini(220, int(round(float(base_shard_n) * clampf(area_scale * 0.88, 0.9, 2.0))))
	var large_belt: bool = maxf(rad_v.x, rad_v.y) >= 62.0
	var clouds: Array = []
	for ci in range(cloud_n):
		var t_c: float = rng.randf_range(-0.80, 0.80)
		var l_off := Vector2(t_c * rad_v.x, rng.randf_range(-0.46, 0.46) * rad_v.y)
		var w_off := Vector2(l_off.x * ca - l_off.y * sa, l_off.x * sa + l_off.y * ca)
		clouds.append({"off": w_off, "scale": rng.randf_range(0.34, 0.68), "a": rng.randf_range(0.36, 0.72)})
	var boulders: Array = []
	for bi in range(b_count):
		var is_hero: bool = (bi < hero_n)
		var ang_b: float = rng.randf_range(0.0, TAU)
		var dist_b: float = sqrt(rng.randf()) * (0.78 if is_hero else 0.98)
		var lb := Vector2(cos(ang_b) * rad_v.x * dist_b, sin(ang_b) * rad_v.y * dist_b)
		var wb := Vector2(lb.x * ca - lb.y * sa, lb.x * sa + lb.y * ca)
		var vc: int = rng.randi_range(7, 10)
		var verts := PackedVector2Array()
		var lit_verts := PackedVector2Array()
		var base_ang_rot: float = rng.randf_range(0.0, TAU)
		for vi in range(vc):
			var va: float = base_ang_rot + (float(vi) / float(vc)) * TAU + rng.randf_range(-0.18, 0.18)
			var vr: float = rng.randf_range(0.68, 1.12)
			var vp := Vector2(cos(va), sin(va)) * vr
			verts.append(vp)
			# Sunlit upper-left hemisphere facet
			var lit_proj: float = vp.dot(Vector2(-0.72, -0.68))
			if lit_proj > -0.10:
				lit_verts.append(vp)
			else:
				lit_verts.append(vp * 0.18 + Vector2(-0.22, -0.22))
		var crag_a: Vector2 = verts[0] * rng.randf_range(0.18, 0.42)
		var crag_b: Vector2 = verts[vc / 2] * rng.randf_range(0.15, 0.46)
		boulders.append({
			"off": wb,
			"sz": (rng.randf_range(15.0, 30.0) if large_belt else rng.randf_range(12.0, 23.0)) if is_hero else (rng.randf_range(6.5, 14.0) if large_belt else rng.randf_range(5.5, 11.5)),
			"verts": verts,
			"lit": lit_verts,
			"crag_a": crag_a,
			"crag_b": crag_b,
			"tint": rng.randf_range(0.84, 1.14),
		})
	var shards: Array = []
	for si in range(shard_n):
		var ang_s: float = rng.randf_range(0.0, TAU)
		var dist_s: float = sqrt(rng.randf()) * 1.05
		var ls := Vector2(cos(ang_s) * rad_v.x * dist_s, sin(ang_s) * rad_v.y * dist_s)
		var ws := Vector2(ls.x * ca - ls.y * sa, ls.x * sa + ls.y * ca)
		shards.append({"off": ws, "sz": rng.randf_range(1.3, 3.6), "a": rng.randf_range(0.40, 0.88), "bright": rng.randf() > 0.45})
	var built: Dictionary = {"clouds": clouds, "boulders": boulders, "shards": shards}
	_asteroid_field_cache[key] = built
	return built


func _wrap_text_lines(font: Font, raw_text: String, max_w: float, font_size: int) -> Array[String]:
	var lines: Array[String] = []
	if raw_text == "":
		return lines
	var words: PackedStringArray = raw_text.split(" ", false)
	var cur: String = ""
	for w_raw in words:
		var w: String = str(w_raw)
		var cand: String = w if cur == "" else (cur + " " + w)
		if cur != "" and font.get_string_size(cand, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_w:
			lines.append(cur)
			cur = w
		else:
			cur = cand
	if cur != "":
		lines.append(cur)
	return lines


func draw_objectives_hud(font: Font) -> void:
	action_btn_rect = Rect2()
	action_btn_info = {}
	if _nebula_vol_cache.size() > 24:
		_nebula_vol_cache.clear()
	back_editor_rect = Rect2()
	if not is_active() or g.state == "edit_scenario":
		return
	if not guided_steps.is_empty():
		_evaluate_guided_steps()
	var interact := available_interaction()
	if bool(g.get("roster_drawer_collapsed")) and interact.is_empty() and guided_steps.is_empty():
		return
	var pal: Dictionary = CicThemeType.palette_def()
	var c_bg: Color = pal.get("bg_panel", Color(0.05, 0.09, 0.16, 0.90))
	var c_edge: Color = pal.get("border_main", Color(0.28, 0.55, 0.82, 0.72))
	var c_accent: Color = pal.get("border_accent", Color(0.35, 0.90, 1.0, 0.92))
	var c_prim: Color = pal.get("accent_primary", Color(0.55, 0.88, 1.0))
	# Build 134 / Build 324: Unified left-rail SCENARIO card with full word-wrapping and bottom clamping.
	var panel_x := 24.0
	var panel_y := 38.0
	var panel_w := 300.0
	if g.roster_frame != null and g.roster_frame.visible:
		panel_x = g.roster_frame.position.x
		var rf_h: float = maxf(g.roster_frame.size.y, g.roster_frame.get_combined_minimum_size().y)
		panel_y = g.roster_frame.position.y + rf_h + 10.0
		panel_w = maxf(280.0, g.roster_frame.size.x)
	var max_bottom_y: float = (g.comms_frame.position.y - 10.0) if (g.comms_frame != null and g.comms_frame.visible) else (g.size.y - 110.0)
	var has_drill: bool = not guided_steps.is_empty()
	if has_drill:
		panel_w = maxf(panel_w, 316.0)
	var active_step_idx := -1
	var obj_blocks: Array = []
	var content_h: float = 34.0
	for obj in objectives:
		var st := str(obj["status"])
		var col := Color(0.45, 1.0, 0.62) if st == "completed" else (Color(1.0, 0.45, 0.4) if st == "failed" else (Color(0.92, 0.97, 0.98) if bool(obj["primary"]) else Color(0.68, 0.84, 0.88)))
		var prefix := "[PRI]" if bool(obj["primary"]) else "[OPT]"
		var mark := "DONE " if st == "completed" else ("FAIL " if st == "failed" else "")
		var main_lines: Array[String] = _wrap_text_lines(font, "%s %s%s" % [prefix, mark, str(obj["label"])], panel_w - 22.0, 11)
		var det_txt: String = str(obj.get("detail", ""))
		var det_lines: Array[String] = []
		if det_txt != "":
			det_lines = _wrap_text_lines(font, det_txt, panel_w - 30.0, 9)
		obj_blocks.append({"main": main_lines, "detail": det_lines, "col": col})
		content_h += float(main_lines.size()) * 14.5 + float(det_lines.size()) * 12.5 + 6.0
	var drill_h := 0.0
	if has_drill:
		for si in range(guided_steps.size()):
			if not bool((guided_steps[si] as Dictionary).get("done", false)):
				active_step_idx = si
				break
		var active_hint_h := 14.0 if (active_step_idx >= 0 and str((guided_steps[active_step_idx] as Dictionary).get("hint", "")) != "") else 0.0
		drill_h = 20.0 + float(guided_steps.size()) * 16.0 + active_hint_h + 4.0
	var extra_h := drill_h + (30.0 if not interact.is_empty() else 0.0) + (30.0 if test_mode_active else 0.0)
	var panel_h := content_h + extra_h + 8.0
	if panel_y + panel_h > max_bottom_y and panel_y < max_bottom_y - 40.0:
		panel_h = max_bottom_y - panel_y
	var rect := Rect2(panel_x, panel_y, panel_w, panel_h)
	g.draw_rect(rect, Color(c_bg.r, c_bg.g, c_bg.b, 0.90))
	g.draw_rect(rect, c_edge, false, 1.0)
	g.draw_line(rect.position, Vector2(rect.end.x, rect.position.y), Color(c_accent.r, c_accent.g, c_accent.b, 0.72), 1.5)
	var k := 6.0
	g.draw_line(rect.position, rect.position + Vector2(k, 0.0), c_accent, 1.5)
	g.draw_line(rect.position, rect.position + Vector2(0.0, k), c_accent, 1.5)
	g.draw_line(Vector2(rect.end.x, rect.position.y), Vector2(rect.end.x - k, rect.position.y), c_accent, 1.5)
	g.draw_line(Vector2(rect.end.x, rect.position.y), Vector2(rect.end.x, rect.position.y + k), c_accent, 1.5)
	g.draw_string(font, Vector2(panel_x + 11.0, panel_y + 19.0), "SCENARIO: %s" % str(active.get("name", "")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, panel_w - 22.0, 11, c_prim)
	g.draw_line(Vector2(panel_x + 10.0, panel_y + 25.0), Vector2(panel_x + panel_w - 10.0, panel_y + 25.0), Color(c_edge.r, c_edge.g, c_edge.b, 0.45), 1.0)
	var y := panel_y + 40.0
	for blk_raw in obj_blocks:
		var blk: Dictionary = blk_raw as Dictionary
		var b_col: Color = blk["col"] as Color
		for ml in (blk["main"] as Array):
			if y > rect.end.y - 8.0:
				break
			g.draw_string(font, Vector2(panel_x + 11.0, y), str(ml), HORIZONTAL_ALIGNMENT_LEFT, panel_w - 22.0, 11, b_col)
			y += 14.5
		for dl in (blk["detail"] as Array):
			if y > rect.end.y - 8.0:
				break
			g.draw_string(font, Vector2(panel_x + 19.0, y), str(dl), HORIZONTAL_ALIGNMENT_LEFT, panel_w - 28.0, 9, Color(0.62, 0.74, 0.80, 0.90))
			y += 12.5
		y += 6.0
	if has_drill and y + 20.0 < rect.end.y:
		g.draw_line(Vector2(panel_x + 10.0, y - 4.0), Vector2(panel_x + panel_w - 10.0, y - 4.0), Color(c_edge.r, c_edge.g, c_edge.b, 0.55), 1.0)
		g.draw_string(font, Vector2(panel_x + 11.0, y + 8.0), "TACTICAL DRILL", HORIZONTAL_ALIGNMENT_LEFT, panel_w - 22.0, 10, c_accent)
		y += 22.0
		for si in range(guided_steps.size()):
			if y > rect.end.y - 8.0:
				break
			var step_d: Dictionary = guided_steps[si]
			var is_done: bool = bool(step_d.get("done", false))
			var is_active_step: bool = (si == active_step_idx)
			var s_title: String = str(step_d.get("title", ""))
			if is_done:
				g.draw_string(font, Vector2(panel_x + 11.0, y), "[✓] %s" % s_title, HORIZONTAL_ALIGNMENT_LEFT, panel_w - 22.0, 11, Color(0.45, 1.0, 0.62))
				y += 16.0
			elif is_active_step:
				g.draw_string(font, Vector2(panel_x + 11.0, y), "[▶] %s" % s_title, HORIZONTAL_ALIGNMENT_LEFT, panel_w - 22.0, 11, Color(1.0, 0.88, 0.38))
				y += 16.0
				var s_hint: String = str(step_d.get("hint", ""))
				if s_hint != "" and y < rect.end.y - 6.0:
					g.draw_string(font, Vector2(panel_x + 20.0, y - 2.0), s_hint, HORIZONTAL_ALIGNMENT_LEFT, panel_w - 28.0, 10, Color(0.58, 0.90, 1.0))
					y += 14.0
			else:
				g.draw_string(font, Vector2(panel_x + 11.0, y), "[ ] %s" % s_title, HORIZONTAL_ALIGNMENT_LEFT, panel_w - 22.0, 11, Color(0.54, 0.62, 0.72))
				y += 16.0
		y += 4.0
	if not interact.is_empty() and y + 24.0 <= rect.end.y:
		action_btn_rect = Rect2(panel_x + 10.0, y - 4.0, panel_w - 20.0, 26.0)
		action_btn_info = interact
		g.draw_rect(action_btn_rect, Color(0.14, 0.36, 0.54, 0.92))
		g.draw_rect(action_btn_rect, Color(0.48, 0.88, 1.0, 0.95), false, 1.4)
		g.draw_string(font, Vector2(action_btn_rect.position.x + 8.0, action_btn_rect.position.y + 17.0), str(interact["label"]), HORIZONTAL_ALIGNMENT_LEFT, action_btn_rect.size.x - 16.0, 11, Color(0.95, 0.98, 1.0))
		y += 30.0
	if test_mode_active and y + 24.0 <= rect.end.y:
		back_editor_rect = Rect2(panel_x + 10.0, y - 4.0, panel_w - 20.0, 26.0)
		g.draw_rect(back_editor_rect, Color(0.28, 0.22, 0.08, 0.92))
		g.draw_rect(back_editor_rect, Color(1.0, 0.82, 0.35, 0.92), false, 1.4)
		g.draw_string(font, Vector2(back_editor_rect.position.x + 8.0, back_editor_rect.position.y + 17.0), "Back to Scenario Editor (keep draft)", HORIZONTAL_ALIGNMENT_LEFT, back_editor_rect.size.x - 16.0, 11, Color(1.0, 0.92, 0.65))


func handle_hud_click(screen_pos: Vector2) -> bool:
	if action_btn_rect.size.x > 0.0 and action_btn_rect.has_point(screen_pos):
		trigger_interaction(action_btn_info)
		g.queue_redraw()
		return true
	if back_editor_rect.size.x > 0.0 and back_editor_rect.has_point(screen_pos):
		test_mode_active = false
		g.scenario_editor.return_from_test()
		return true
	return false


func to_dict() -> Dictionary:
	if not is_active():
		return {}
	return {
		"active": active,
		"terrain": terrain,
		"traders": traders,
		"crippled_ships": crippled_ships,
		"reinforcements": reinforcements,
		"objectives": objectives,
		"guided_steps": guided_steps,
		"primary_status": primary_status,
		"scenario_end_reason": scenario_end_reason,
		"active_transfers": active_transfers,
		"first_contact_happened": first_contact_happened,
		"drill_alpha_salvo_fired": _drill_alpha_salvo_fired,
		"drill_ew_fired": _drill_ew_fired,
		"drill_cm_intercepted": _drill_cm_intercepted,
		"drill_pd_or_laser_head": _drill_pd_or_laser_head,
		"drill_terrain_cover": _drill_terrain_cover,
	}


func from_dict(d: Dictionary) -> void:
	clear()
	if d.is_empty():
		return
	var act_v: Variant = d.get("active", {})
	active = act_v as Dictionary if act_v is Dictionary else {}
	terrain = d.get("terrain", []) as Array if d.get("terrain", []) is Array else []
	traders = d.get("traders", []) as Array if d.get("traders", []) is Array else []
	crippled_ships = d.get("crippled_ships", []) as Array if d.get("crippled_ships", []) is Array else []
	reinforcements = d.get("reinforcements", []) as Array if d.get("reinforcements", []) is Array else []
	objectives = d.get("objectives", []) as Array if d.get("objectives", []) is Array else []
	guided_steps = d.get("guided_steps", []) as Array if d.get("guided_steps", []) is Array else []
	primary_status = str(d.get("primary_status", "active"))
	scenario_end_reason = str(d.get("scenario_end_reason", ""))
	active_transfers = d.get("active_transfers", []) as Array if d.get("active_transfers", []) is Array else []
	first_contact_happened = bool(d.get("first_contact_happened", false))
	_drill_alpha_salvo_fired = bool(d.get("drill_alpha_salvo_fired", false))
	_drill_ew_fired = bool(d.get("drill_ew_fired", false))
	_drill_cm_intercepted = bool(d.get("drill_cm_intercepted", false))
	_drill_pd_or_laser_head = bool(d.get("drill_pd_or_laser_head", false))
	_drill_terrain_cover = bool(d.get("drill_terrain_cover", false))
