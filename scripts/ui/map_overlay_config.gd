# Build 125: Battle Map Visual De-Clutter Configuration & Smart Label De-Collision.
# Pure RefCounted logic with zero SceneTree/Control dependencies (100% headlessly testable).
#
# Three clean presets (cycled in-battle with hotkey V):
#   - "clean"   (default): Crisp tactical map — contextual range rings & firing arcs (shown while
#               aiming or holding R), compact heading ring (degree ticks only on hover), predicted
#               ghosts only while scrubbing timeline, active-only formation guides, no yellow
#               selection spiderweb, and non-overlapping ship labels.
#   - "minimal" (cinematic): Ultra-clean battlespace — ships, weapons fire, explosions, pods,
#               salvos, essential selection/target brackets, and critical callouts only.
#   - "full"    (analysis): Classic detailed SITS overlay showing all rings, arcs, 360 wheel,
#               predicted ghosts, formation stations, all labels, and perf readout.
class_name MapOverlayConfig
extends RefCounted

const PRESET_ORDER: Array[String] = ["clean", "minimal", "full"]

const PRESET_LABELS := {
	"clean": "Clean",
	"minimal": "Minimal",
	"full": "Full",
}

const PRESET_DEFAULTS := {
	"clean": {
		"range_rings": false,        # contextual: shown while aiming or holding R
		"firing_arcs": false,        # contextual: shown while aiming or holding R
		"ghost_paths": false,        # contextual: shown while scrubbing/hovering timeline
		"formation_guides": false,   # active-only: shown only for out-of-station ships
		"selection_web": false,      # off: crisp gold selection rings replace yellow spiderweb
		"wheel_full": false,         # compact heading ring; degree labels expand on hover
		"ship_labels": true,         # smart anti-overlap ship labels
		"healthy_stamina": false,    # hide stamina bar when crew stamina > 85%
		"perf_readout": false,
		"salvo_telemetry": false,
		"salvo_label_limit": 4,
	},
	"minimal": {
		"range_rings": false,
		"firing_arcs": false,
		"ghost_paths": false,
		"formation_guides": false,
		"selection_web": false,
		"wheel_full": false,
		"ship_labels": false,        # only selected & hovered ships show name labels
		"healthy_stamina": false,
		"perf_readout": false,
		"salvo_telemetry": false,
		"salvo_label_limit": 0,      # only selected/hovered/linked salvos show labels
	},
	"full": {
		"range_rings": true,
		"firing_arcs": true,
		"ghost_paths": true,
		"formation_guides": true,
		"selection_web": true,
		"wheel_full": true,
		"ship_labels": true,
		"healthy_stamina": true,
		"perf_readout": true,
		"salvo_telemetry": true,
		"salvo_label_limit": 8,
	},
}

const LAYER_KEYS: Array[String] = [
	"range_rings",
	"firing_arcs",
	"ghost_paths",
	"formation_guides",
	"selection_web",
	"wheel_full",
	"ship_labels",
	"healthy_stamina",
	"perf_readout",
	"salvo_telemetry",
]

var preset: String = "clean"
var overrides: Dictionary = {}
var names_hover_only: bool = false


func _init(initial_preset: String = "clean") -> void:
	set_preset(initial_preset)


static func normalize_preset(raw: String) -> String:
	var p := raw.strip_edges().to_lower()
	if PRESET_DEFAULTS.has(p):
		return p
	return "clean"


static func label_for(p: String) -> String:
	var norm := normalize_preset(p)
	return str(PRESET_LABELS.get(norm, "Clean"))


static func next_preset(current: String) -> String:
	var norm := normalize_preset(current)
	var idx := PRESET_ORDER.find(norm)
	if idx < 0:
		return "clean"
	return PRESET_ORDER[(idx + 1) % PRESET_ORDER.size()]


func set_preset(new_preset: String) -> String:
	preset = normalize_preset(new_preset)
	overrides.clear()
	return preset


func cycle_preset() -> String:
	return set_preset(next_preset(preset))


func set_layer(layer_key: String, enabled: bool) -> void:
	if not LAYER_KEYS.has(layer_key):
		return
	overrides[layer_key] = bool(enabled)


func layer_enabled(layer_key: String) -> bool:
	if overrides.has(layer_key):
		return bool(overrides[layer_key])
	var pdef: Dictionary = PRESET_DEFAULTS.get(preset, PRESET_DEFAULTS["clean"])
	return bool(pdef.get(layer_key, false))


func salvo_label_limit() -> int:
	var pdef: Dictionary = PRESET_DEFAULTS.get(preset, PRESET_DEFAULTS["clean"])
	return int(pdef.get("salvo_label_limit", 4))


# Context-aware visibility helpers used by playtest._draw():
func show_range_rings(is_aiming: bool, peek_held: bool) -> bool:
	if peek_held or is_aiming:
		return true
	return layer_enabled("range_rings")


func show_firing_arcs(is_aiming: bool, peek_held: bool) -> bool:
	if peek_held or is_aiming:
		return true
	return layer_enabled("firing_arcs")


func show_ghost_paths(timeline_active: bool) -> bool:
	if timeline_active and preset != "minimal":
		return true
	return layer_enabled("ghost_paths")


func show_formation_station(on_station: bool) -> bool:
	if layer_enabled("formation_guides"):
		return true
	# In Clean mode, still show station markers for ships actively maneuvering into formation.
	return preset == "clean" and not on_station


func show_ship_label(is_selected: bool, is_hovered: bool) -> bool:
	if names_hover_only:
		return is_hovered
	if is_selected or is_hovered:
		return true
	return layer_enabled("ship_labels")


func show_stamina_bar(stamina_pct: float, is_selected: bool) -> bool:
	if is_selected or stamina_pct <= 85.0:
		return true
	return layer_enabled("healthy_stamina")


# Fast screen-space label de-collision so nearby ships, stations, terrain, and tactical tags never
# draw overlapping text.
# Each item:
#   {"id": String, "pos": Vector2, "w": float, "h": float, "priority": int}
# Optional keys:
#   "alt_x": float      — alternate X coordinate (e.g. flipped left of anchor) tried before far vertical stacking
#   "droppable": bool   — if true, omit from output when no collision-free slot exists within max_iters / max_disp
#   "max_disp": float   — max allowed pixel displacement from base_pos for droppable labels (default 72.0)
# Returns Dictionary mapping id -> adjusted Vector2 baseline position (dropped items are omitted).
static func layout_non_overlapping_labels(items: Array, pad: float = 3.0, max_iters: int = 8, bounds: Rect2 = Rect2()) -> Dictionary:
	var ordered: Array = items.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := int(a.get("priority", 0))
		var pb := int(b.get("priority", 0))
		if pa != pb:
			return pa > pb
		var ya := Vector2(a.get("pos", Vector2.ZERO)).y
		var yb := Vector2(b.get("pos", Vector2.ZERO)).y
		return ya < yb
	)
	var half_pad: float = pad * 0.5
	var has_bounds: bool = bounds.size.x > 0.0 and bounds.size.y > 0.0
	var b_left: float = bounds.position.x
	var b_top: float = bounds.position.y
	var b_right: float = bounds.position.x + bounds.size.x
	var b_bottom: float = bounds.position.y + bounds.size.y
	var placed_x0 := PackedFloat32Array()
	var placed_y0 := PackedFloat32Array()
	var placed_x1 := PackedFloat32Array()
	var placed_y1 := PackedFloat32Array()
	var out: Dictionary = {}
	for raw_item in ordered:
		var it: Dictionary = raw_item
		var lid := str(it.get("id", ""))
		if lid == "":
			continue
		var base_pos := Vector2(it.get("pos", Vector2.ZERO))
		var w := maxf(24.0, float(it.get("w", 80.0)))
		var h := maxf(12.0, float(it.get("h", 16.0)))
		var step_y := h + pad + 1.0
		var orig_top := base_pos.y - h + 3.0
		var primary_x := base_pos.x
		var has_alt_x: bool = it.has("alt_x")
		var alt_x: float = float(it.get("alt_x", primary_x)) if has_alt_x else primary_x
		var droppable: bool = bool(it.get("droppable", false))
		var max_disp: float = float(it.get("max_disp", 72.0))
		if has_bounds:
			primary_x = clampf(primary_x, b_left, maxf(b_left, b_right - w))
			alt_x = clampf(alt_x, b_left, maxf(b_left, b_right - w))
			orig_top = clampf(orig_top, b_top, maxf(b_top, b_bottom - h))
		var chosen_x := primary_x
		var chosen_y := orig_top
		var found_free := false
		var p_cnt := placed_x0.size()
		var x_cands := PackedFloat32Array([primary_x])
		if has_alt_x and absf(alt_x - primary_x) >= 12.0:
			x_cands.append(alt_x)
		for k in range(max_iters + 1):
			var tries: int = 1 if k == 0 else 2
			for xi in range(x_cands.size()):
				var cx0: float = x_cands[xi]
				var cx1: float = cx0 + w
				for ti in range(tries):
					var dy: float = 0.0 if k == 0 else (float(k) * step_y if ti == 0 else -float(k) * step_y)
					var cy0: float = orig_top + dy
					if has_bounds:
						cy0 = clampf(cy0, b_top, maxf(b_top, b_bottom - h))
					if droppable and Vector2(cx0 - primary_x, cy0 - orig_top).length() > max_disp:
						continue
					var cy1: float = cy0 + h
					var collides := false
					for pi in range(p_cnt):
						if cx0 < placed_x1[pi] and cx1 > placed_x0[pi] and cy0 < placed_y1[pi] and cy1 > placed_y0[pi]:
							collides = true
							break
					if not collides:
						chosen_x = cx0
						chosen_y = cy0
						found_free = true
						break
				if found_free:
					break
			if found_free:
				break
		if not found_free and droppable:
			continue
		placed_x0.append(chosen_x - half_pad)
		placed_y0.append(chosen_y - half_pad)
		placed_x1.append(chosen_x + w + half_pad)
		placed_y1.append(chosen_y + h + half_pad)
		out[lid] = Vector2(chosen_x, chosen_y + h - 3.0)
	return out


func to_dict() -> Dictionary:
	var ov_out: Dictionary = {}
	for k in overrides.keys():
		var ks := str(k)
		if LAYER_KEYS.has(ks):
			ov_out[ks] = bool(overrides[k])
	return {"preset": preset, "overrides": ov_out}


func from_dict(data: Dictionary) -> void:
	set_preset(str(data.get("preset", "clean")))
	var raw_ov = data.get("overrides", {})
	if typeof(raw_ov) == TYPE_DICTIONARY:
		var ov: Dictionary = raw_ov
		for k in ov.keys():
			var ks := str(k)
			if LAYER_KEYS.has(ks) and typeof(ov[k]) == TYPE_BOOL:
				overrides[ks] = bool(ov[k])
