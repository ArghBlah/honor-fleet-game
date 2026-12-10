# Build 107: Beam Combat subsystem extracted from playtest.gd (Section 9 codebase refactor).
# Handles laser & graser range parsing, C4.123 sidewall-down / hammerhead range halving,
# C6.33 1-column laser / 3-column graser spans, and visual + procedural audio hooks.
class_name BeamOps
extends RefCounted

const DamageResolverType = preload("res://scripts/damage_resolver.gd")
const SilentRunningType = preload("res://scripts/combat/silent_running.gd")
const StealthType = preload("res://scripts/combat/stealth.gd")

var g


func _init(host = null) -> void:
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


# The longest range at which any of this ship's beams still does damage.
static func beam_reach(sh: Dictionary) -> int:
	var best := 0
	var mounts: Dictionary = sh.get("data", {}).get("mounts", {})
	for mname in mounts.keys():
		var m: Dictionary = mounts[mname]
		for key in ["laser_damage", "graser_damage"]:
			if m.has(key):
				best = maxi(best, beam_values(str(m[key])).size())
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
	var mounts: Dictionary = shooter["data"].get("mounts", {})
	for mname in mounts.keys():
		var m: Dictionary = mounts[mname]
		if not bool(g._mount_bears(shooter, str(mname), target)):
			continue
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
			var tech_beam_bonus := int((shooter.get("strategic_tech", {}) as Dictionary).get("beam_bonus", 0))
			for _i in range(count):
				var dmg: int = int(vals[idx]) + tech_beam_bonus
				# C6.33: lasers span 1 column, grasers 3.
				hits.append({"damage": dmg, "span": 3 if key == "graser" else 1})
				total += dmg
	if not hits.is_empty():
		(g.beam_effects as Array).append({"from": shooter, "to": target, "age": 0.0, "duration": 0.45, "count": hits.size(), "graser": has_graser})
		if g.tactical_audio != null and (not bool(g._is_hostile(shooter)) or bool(g._detected_ship(shooter))):
			g.tactical_audio.play("beam_graser" if has_graser else "beam_laser", Vector2(shooter["pos"]), clampf(0.85 + float(hits.size()) * 0.08, 0.85, 1.35))
		if not bool(g._is_hostile(shooter)) and g.has_method("_chatter_emit"):
			g._chatter_emit("beams_fired", shooter, {"target_name": str(g._shown_name(target)), "count": hits.size()})
		g._record_event("beam_fire", {"ship_id": str(shooter["id"]), "target_id": str(target["id"]), "beams": hits.size(), "damage": total, "side": side})
		g._log("%s beams fire on %s at range %d: %d beams, %d damage total." % [str(g._shown_name(shooter)), str(g._shown_name(target)), r, hits.size(), total])
		var result := DamageResolverType.apply_beam_hits(target, hits, g.damage_rng, Vector2(shooter["pos"]))
		g._add_shimmer(target, str(result["side"]), hits.size())
		if int(result["hull_damage"]) > 0:
			g._flash(target, "-%d" % int(result["hull_damage"]))
			g._stamina_hit(target, hits.size())
			if g.vector_vfx != null:
				g.vector_vfx.record_hull_breach(target, str(result["side"]), int(result["hull_damage"]), hits.size())
			if g.tactical_audio != null:
				g.tactical_audio.play("hull_impact", Vector2(target["pos"]), clampf(0.75 + float(result["hull_damage"]) * 0.02, 0.75, 1.3))
		elif g.tactical_audio != null:
			g.tactical_audio.play("sidewall_hit", Vector2(target["pos"]), 0.9)
		var locations: PackedStringArray = result["locations"]
		g._log_damage(target, result, ", ".join(locations) if not locations.is_empty() else "none")
	elif beam_reach(shooter) > 0:
		g._log("%s beams cannot reach %s at range %d (reach %d)." % [str(g._shown_name(shooter)), str(g._shown_name(target)), r, beam_reach(shooter)])
