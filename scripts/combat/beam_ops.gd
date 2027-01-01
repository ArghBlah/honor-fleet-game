# Build 107: Beam Combat subsystem extracted from playtest.gd (Section 9 codebase refactor).
# Handles laser & graser range parsing, C4.123 sidewall-down / hammerhead range halving,
# C6.33 1-column laser / 3-column graser spans, and visual + procedural audio hooks.
class_name BeamOps
extends RefCounted

const DamageResolverType = preload("res://scripts/damage_resolver.gd")
const SilentRunningType = preload("res://scripts/combat/silent_running.gd")
const StealthType = preload("res://scripts/combat/stealth.gd")

var g: Control
func _init(host: Control = null) -> void:
	g = host


# "10/7/5L" -> [10, 7, 5]: damage at range 0-1, then range 2, then range 3.
static func beam_values(text: String) -> Array:
	var out: Array = []
	var core := text.strip_edges()
	core = core.trim_suffix("L").trim_suffix("G").trim_suffix("ET")
	for part in core.split("/"):
		if part.strip_edges().is_valid_int():
			out.append(int(part))
	return out


# The longest range at which any of this ship's beams (including ET / Grav Lance) still does damage.
static func beam_reach(sh: Dictionary) -> int:
	var best := 0
	var mounts: Dictionary = (sh.get("data", {}) as Dictionary).get("mounts", {}) as Dictionary
	for mname in mounts.keys():
		var m: Dictionary = mounts[mname]
		for key in ["laser_damage", "graser_damage", "energy_torpedo_damage"]:
			if m.has(key):
				best = maxi(best, beam_values(str(m[key])).size())
		if m.has("energy_torpedoes") and int(m.get("energy_torpedoes", 0)) > 0:
			best = maxi(best, 3)
		if m.has("grav_lance_damage") or int(m.get("grav_lances", m.get("grav_lance", 0))) > 0:
			best = maxi(best, 1)
	return best


# C4.123: a target showing no sidewall (forward/aft hammerhead or dark/sidewalls down) halves beam range.
static func effective_damage_range(range_hex: int, side: String, walls_down: bool) -> int:
	if side == "forward" or side == "aft" or walls_down:
		return floori(float(range_hex) / 2.0)
	return range_hex


func try_fire_beams(shooter: Dictionary, target: Dictionary) -> void:
	var reach := beam_reach(shooter)
	if reach <= 0:
		return
	if not StealthType.weapons_on(shooter):
		return   # Build 89: no beams until fully awake from stealth
	if Vector2(shooter["pos"]).distance_to(Vector2(target["pos"])) > float(reach) + 0.5:
		return
	if float(shooter.get("beam_ready_at", 0.0)) > float(g.game_time):
		return
	# A silent ship holds its beams while the enemy hasn't found it; once found, firing costs nothing more.
	if SilentRunningType.is_silent(shooter):
		var finder_side := "friendly" if bool(g._is_hostile(shooter)) else "hostile"
		if not bool(g.contact_manager.is_currently_detected(finder_side, str(shooter["id"]))):
			return
		g._break_silence(shooter, "beam fire")
	shooter["beam_ready_at"] = float(g.game_time) + float(g.BEAM_INTERVAL)
	fire_beams(shooter, target)


func fire_beams(shooter: Dictionary, target: Dictionary) -> void:
	if bool(g._boarders_aboard(target, str(g._side_of(shooter)))):
		return   # Build 84: our Marines are aboard
	# Beams hit automatically inside their range. No active defenses apply (C4.11).
	var r := int(round(Vector2(shooter["pos"]).distance_to(Vector2(target["pos"]))))
	var side := DamageResolverType.incoming_side(target, Vector2(shooter["pos"]))
	var damage_range := effective_damage_range(r, side, DamageResolverType.sidewalls_down(target))
	var hits: Array = []
	var total := 0
	var has_graser := false
	var gl_fired: int = 0
	var et_fired: int = 0
	var mounts: Dictionary = shooter["data"].get("mounts", {})
	var tech_beam_bonus: int = int((shooter.get("strategic_tech", {}) as Dictionary).get("beam_bonus", 0)) + g.EngineeringOpsType.eng_shunt_beam_bonus(shooter, float(g.game_time))
	for mname in mounts.keys():
		var m: Dictionary = mounts[mname]
		if not bool(g._mount_bears(shooter, str(mname), target)):
			continue
		# Build 204 (SITS C6.342): Grav Lance fires FIRST at point-blank range (0-1) to strip sidewalls before ETs/beams
		if r <= 1:
			var gl_cnt: int = DamageResolverType.beams_left(shooter, str(mname), "grav_lance")
			for _gi in range(gl_cnt):
				var gl_dmg: int = maxi(1, 6 + tech_beam_bonus)
				hits.append({"damage": gl_dmg, "span": 1, "grav_lance": true, "strip_boxes": 2})
				gl_fired += 1
				has_graser = true
				total += gl_dmg
		for key in ["laser", "graser"]:
			if not m.has(key + "_damage"):
				continue
			var count := DamageResolverType.beams_left(shooter, str(mname), key)
			var vals := beam_values(str(m[key + "_damage"]))
			var idx := 0 if damage_range <= 1 else damage_range - 1
			if vals.is_empty() or idx >= vals.size():
				continue
			if key == "graser" and count > 0:
				has_graser = true
			for _i in range(count):
				var dmg: int = maxi(1, int(vals[idx]) + tech_beam_bonus)
				# C6.33: lasers span 1 column, grasers 3.
				hits.append({"damage": dmg, "span": 3 if key == "graser" else 1})
				total += dmg
		# Build 204 (SITS C6.341): Energy Torpedo — no range halving (C4.12), blocked by intact sidewalls, 3d10-low hits, span 5, double depth
		var et_cnt: int = DamageResolverType.beams_left(shooter, str(mname), "energy_torpedo")
		if et_cnt > 0:
			var et_vals: Array = beam_values(str(m.get("energy_torpedo_damage", "8/6/4ET")))
			var et_idx: int = 0 if r <= 1 else r - 1
			if not et_vals.is_empty() and et_idx < et_vals.size():
				var et_dmg: int = maxi(1, int(et_vals[et_idx]) + tech_beam_bonus)
				for _ei in range(et_cnt):
					var r1: int = g.damage_rng.randi_range(1, 10)
					var r2: int = g.damage_rng.randi_range(1, 10)
					var r3: int = g.damage_rng.randi_range(1, 10)
					var sub_hits: int = mini(r1, mini(r2, r3))
					et_fired += 1
					has_graser = true
					for _sh in range(sub_hits):
						hits.append({"damage": et_dmg, "span": 5, "energy_torpedo": true, "double_depth": true})
						total += et_dmg
	if not hits.is_empty():
		var terrain_beam_mult: float = float(g.scenario_rt.beam_accuracy_mult(Vector2(shooter["pos"]), Vector2(target["pos"]))) if g.scenario_rt != null else 1.0
		var visual_count: int = hits.size()
		var scattered_n: int = 0
		if terrain_beam_mult < 0.999:
			var kept_hits: Array = []
			var kept_total: int = 0
			for h_item in hits:
				if g.damage_rng.randf() <= terrain_beam_mult:
					kept_hits.append(h_item)
					kept_total += int((h_item as Dictionary).get("damage", 0))
				else:
					scattered_n += 1
			hits = kept_hits
			total = kept_total
		(g.beam_effects as Array).append({"from": shooter, "to": target, "age": 0.0, "duration": 0.45, "count": visual_count, "graser": has_graser, "energy_torpedo": et_fired > 0, "grav_lance": gl_fired > 0})
		if gl_fired > 0 or et_fired > 0:
			var sp_tags: PackedStringArray = PackedStringArray()
			if gl_fired > 0:
				sp_tags.append("%d Grav Lance%s" % [gl_fired, "" if gl_fired == 1 else "s"])
			if et_fired > 0:
				sp_tags.append("%d Energy Torpedo%s" % [et_fired, "" if et_fired == 1 else "es"])
			g._log("[color=#ff9cff]%s fires %s at %s (range %d)!" % [str(shooter["name"]), " + ".join(sp_tags), str(target["name"]), r] + "[/color]")
		if g.tactical_audio != null and (not bool(g._is_hostile(shooter)) or bool(g._detected_ship(shooter))):
			g.tactical_audio.play("beam_graser" if has_graser else "beam_laser", Vector2(shooter["pos"]), clampf(0.85 + float(visual_count) * 0.08, 0.85, 1.35), 0.0, float(g._ship_tons(shooter)))
		if has_graser and g.vector_vfx != null and (not bool(g._is_hostile(shooter)) or bool(g._detected_ship(shooter))):
			g.vector_vfx.add_camera_trauma(clampf(0.04 + float(visual_count) * 0.012, 0.04, 0.14), Vector2(shooter["pos"]), 0.08)
		if not bool(g._is_hostile(shooter)) and g.has_method("_chatter_emit"):
			g._chatter_emit("beams_fired", shooter, {"target_name": str(g._shown_name(target)), "count": visual_count})
		if hits.is_empty() and scattered_n > 0:
			g._log("[color=#9cc0d4]%s beams fire on %s at range %d: all %d shot(s) scattered by terrain![/color]" % [str(g._shown_name(shooter)), str(g._shown_name(target)), r, scattered_n])
			return
		var scatter_note: String = (" (%d scattered by terrain)" % scattered_n) if scattered_n > 0 else ""
		g._log("%s beams fire on %s at range %d: %d beams, %d damage total.%s" % [str(g._shown_name(shooter)), str(g._shown_name(target)), r, hits.size(), total, scatter_note])
		# Build 329: Wedge Interposition — screening ally with rolled wedge deflects half of beam shots.
		var interposer: Dictionary = g._find_wedge_interposer(target, Vector2(shooter["pos"]))
		var deflected_ip: int = 0
		if not interposer.is_empty() and not hits.is_empty():
			deflected_ip = mini(hits.size(), ceili(float(hits.size()) * 0.5))
			for _di in range(deflected_ip):
				hits.pop_back()
			g._log("[color=#66f2ff]WEDGE INTERPOSITION: %s deflects %d beam shot(s) aimed at %s onto its impeller wedge![/color]" % [str(g._shown_name(interposer)), deflected_ip, str(g._shown_name(target))])
			if g.tactical_audio != null:
				g.tactical_audio.play("sidewall_hit", Vector2(interposer["pos"]), 0.85)
		var result: Dictionary
		if hits.is_empty() and deflected_ip > 0:
			result = {"model": "book", "hits": 0, "penetrated": 0, "deflected": deflected_ip, "hull_damage": 0, "side": side, "locations": PackedStringArray()}
		else:
			var aim_m_b: String = str(shooter.get("aim_mode", ""))
			result = DamageResolverType.apply_beam_hits(target, hits, g.damage_rng, Vector2(shooter["pos"]), aim_m_b)
		var shooter_side: String = "hostile" if bool(g._is_hostile(shooter)) else "friendly"
		var hull_dmg: int = int(result.get("hull_damage", 0))
		g._record_event("beam_fire", {
			"ship_id": str(shooter["id"]),
			"target_id": str(target["id"]),
			"beams": hits.size(),
			"shots": hits.size(),
			"hits": int(result.get("penetrated", 0)),
			"hull_damage": hull_dmg,
			"damage": hull_dmg,
			"side": shooter_side,
			"mount_side": side,
		})
		g._add_shimmer(target, str(result["side"]), hits.size())
		if int(result["hull_damage"]) > 0:
			g._flash(target, "-%d" % int(result["hull_damage"]))
			g._stamina_hit(target, hits.size())
			if g.vector_vfx != null:
				g.vector_vfx.record_hull_breach(target, str(result["side"]), int(result["hull_damage"]), hits.size())
			if g.tactical_audio != null:
				g.tactical_audio.play("hull_impact", Vector2(target["pos"]), clampf(0.75 + float(result["hull_damage"]) * 0.02, 0.75, 1.3), 0.0, float(g._ship_tons(target)))
				g.tactical_audio.notify_combat_hit(not bool(g._is_hostile(target)), 0.85)
			if not bool(g._is_hostile(target)):
				g._push_tactical_alert("hull_hit", "BEAM HULL HIT: %s (-%d)" % [str(g._shown_name(target)), int(result["hull_damage"])], Vector2(target.get("pos", Vector2.ZERO)), str(target.get("id", "")))
				g._trigger_auto_pause("friendly_hull_hit", "%s took %d beam hull damage" % [str(g._shown_name(target)), int(result["hull_damage"])])
		elif g.tactical_audio != null:
			g.tactical_audio.play("sidewall_hit", Vector2(target["pos"]), 0.9)
			g.tactical_audio.notify_combat_hit(not bool(g._is_hostile(target)), 0.40)
		var locations: PackedStringArray = result["locations"]
		g._log_damage(target, result, ", ".join(locations) if not locations.is_empty() else "none")
	elif beam_reach(shooter) > 0:
		g._log("%s beams cannot reach %s at range %d (reach %d)." % [str(g._shown_name(shooter)), str(g._shown_name(target)), r, beam_reach(shooter)])
