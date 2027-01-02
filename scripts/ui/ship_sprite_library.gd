# Build 221 (Option 1): Top-Down Orthographic Hull Sprite Library & Tactical Map Renderer.
# Loads transparent RGBA WebP hull sprites from assets/ship_sprites/<faction>/<class_or_tier>.webp
# with deterministic fallback chains so every class/type/faction renders cleanly at 24v24-50v50+.
class_name ShipSpriteLibrary
extends RefCounted

const TextureCacheLoaderType = preload("res://scripts/ui/texture_cache_loader.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const SPRITE_ROOT := "res://assets/ship_sprites/"
const ROLL3D_ROOT := "res://assets/ship_sprites_3d/"
const MODEL3D_ROOT := "res://assets/ship_models/"
const ROLL3D_COLS := 6
const ROLL3D_ROWS := 6
const ROLL3D_FRAMES := 36
const EXTENSIONS := [".webp", ".png"]

static var _tex_cache: Dictionary = {}
static var _roll3d_cache: Dictionary = {}
static var _model3d_path_cache: Dictionary = {}


static func clear_cache() -> void:
	_tex_cache.clear()
	_roll3d_cache.clear()
	_model3d_path_cache.clear()


# Build 424 (Phase 4): Drop heavy 1920x768 3D roll spritesheets when leaving battle for 4X.
static func trim_roll3d_cache() -> void:
	_roll3d_cache.clear()


static func sanitize_token(raw: String) -> String:
	var s: String = raw.strip_edges().to_lower()
	if s == "" or s.contains("..") or s.contains("/") or s.contains("\\"):
		return ""
	var out: String = ""
	for i in range(s.length()):
		var ch: int = s.unicode_at(i)
		var ok: bool = (ch >= 97 and ch <= 122) or (ch >= 48 and ch <= 57) or ch == 95 or ch == 45
		if ok:
			out += s.substr(i, 1)
	return out


static func resolve_faction(ship: Dictionary, fallback_faction: String = "manticore") -> String:
	var ov_fac: String = _normalize_navy_key(str(ship.get("faction_override", "")).strip_edges().to_lower())
	if ov_fac != "":
		return ov_fac
	var data_raw = ship.get("data", {})
	var data_d: Dictionary = data_raw if typeof(data_raw) == TYPE_DICTIONARY else {}
	var raw_navy: String = str(data_d.get("navy", ship.get("faction", ""))).strip_edges().to_lower()
	var fk: String = _normalize_navy_key(raw_navy)
	if fk != "":
		return fk
	var fb: String = _normalize_navy_key(fallback_faction.strip_edges().to_lower())
	return fb if fb != "" else "manticore"


static func _normalize_navy_key(raw: String) -> String:
	if raw.contains("pirate") or raw.contains("lif") or raw == "pir" or raw == "corsair":
		return "pirates"
	if raw.contains("civilian") or raw.contains("registered") or raw == "civ" or raw == "misc":
		return "misc"
	match raw:
		"grayson", "gsn":
			return "grayson"
		"sln", "solarian", "solarian_league":
			return "solarian"
		"rmn", "manticore":
			return "manticore"
		"prn", "rhn", "haven", "pn":
			return "haven"
		"ian", "andermani":
			return "andermani"
		"scn", "silesia":
			return "silesia"
		_:
			return ""


static func resolve_tier(ship: Dictionary, tons: int, is_disguised_qship: bool = false) -> String:
	if is_disguised_qship:
		return "merchant"
	var ov_tier: String = sanitize_token(str(ship.get("tier_override", "")))
	if ov_tier != "":
		return ov_tier
	if bool(ship.get("is_lac_squadron", false)):
		return "lac"
	if bool(ship.get("clac_carrier", false)):
		return "clac"
	var data_raw = ship.get("data", {})
	var data_d: Dictionary = data_raw if typeof(data_raw) == TYPE_DICTIONARY else {}
	var stype: String = str(data_d.get("type", "")).strip_edges().to_upper()
	var sname: String = str(data_d.get("name", ship.get("name", ""))).strip_edges().to_lower()
	if stype == "SB" or sname.contains("station") or sname.contains("schronienie"):
		return "station"
	if sname.contains("missile platform") or sname.contains("platform"):
		return "platform"
	if stype == "LAC":
		return "lac"
	if stype == "CLAC":
		return "clac"
	if stype in ["M", "P", "AMC", "MERCH", "FREIGHTER", "TRANSPORT", "TENDER", "COLLIER", "QSHIP"]:
		return "merchant"
	if stype.begins_with("SDP") or stype.begins_with("SD(P)") or (bool(ship.get("pod_layer", false)) and (tons >= 1200000 or stype.begins_with("SD") or stype.begins_with("DN"))):
		return "podnought"
	if stype.begins_with("SD") or stype.begins_with("DN") or stype.begins_with("BB") or tons >= 1500000:
		return "waller"
	if stype.begins_with("BC") or tons >= 650000:
		return "battlecruiser"
	if stype.begins_with("CA") or stype == "CL" or tons >= 180000:
		return "cruiser"
	return "escort"


static func _try_load_exact(rel_id: String) -> Texture2D:
	return TextureCacheLoaderType.try_load_cached(_tex_cache, SPRITE_ROOT, rel_id, EXTENSIONS)


static func load_sprite(faction_id: String, tier_id: String, class_id: String = "") -> Texture2D:
	var fac: String = _normalize_navy_key(faction_id.strip_edges().to_lower())
	if fac == "":
		fac = "manticore"
	var tier: String = sanitize_token(tier_id)
	var cid: String = sanitize_token(class_id)
	# 1. Exact class override (<faction>/<class_id>.webp)
	if cid != "":
		var exact_tex: Texture2D = _try_load_exact("%s/%s" % [fac, cid])
		if exact_tex != null:
			return exact_tex
	# 2. Exact faction + tier
	var ft_tex: Texture2D = _try_load_exact("%s/%s" % [fac, tier])
	if ft_tex != null:
		return ft_tex
	# 3. Special shared types (merchant, platform, station)
	if tier == "merchant" or tier == "platform":
		var shared_tex: Texture2D = _try_load_exact("misc/%s" % tier)
		if shared_tex != null:
			return shared_tex
	if tier == "station":
		var st_tex: Texture2D = _try_load_exact("pirates/station")
		if st_tex != null:
			return st_tex
	# 4. Tier downgrade chain within the same faction
	var fallbacks: Array = []
	match tier:
		"podnought":
			fallbacks = ["waller", "battlecruiser", "cruiser", "escort"]
		"waller":
			fallbacks = ["battlecruiser", "cruiser", "escort"]
		"battlecruiser":
			fallbacks = ["cruiser", "escort"]
		"cruiser":
			fallbacks = ["escort"]
		"clac":
			fallbacks = ["waller", "battlecruiser", "cruiser"]
		"lac":
			fallbacks = []
	for fb_item in fallbacks:
		var fb_tier: String = str(fb_item)
		var fb_tex: Texture2D = _try_load_exact("%s/%s" % [fac, fb_tier])
		if fb_tex != null:
			return fb_tex
	# 5. Allied/sister-navy fallback before generic Manticore fallback (Grayson -> Manticore, Solarian -> Haven)
	if fac == "grayson":
		if cid != "":
			var g_cid_tex: Texture2D = _try_load_exact("manticore/%s" % cid)
			if g_cid_tex != null:
				return g_cid_tex
		var g_ft_tex: Texture2D = _try_load_exact("manticore/%s" % tier)
		if g_ft_tex != null:
			return g_ft_tex
	elif fac == "solarian":
		if cid != "":
			var s_cid_tex: Texture2D = _try_load_exact("haven/%s" % cid)
			if s_cid_tex != null:
				return s_cid_tex
		var s_ft_tex: Texture2D = _try_load_exact("haven/%s" % tier)
		if s_ft_tex != null:
			return s_ft_tex
		for sfb_item in fallbacks:
			var sfb_tex: Texture2D = _try_load_exact("haven/%s" % str(sfb_item))
			if sfb_tex != null:
				return sfb_tex
	# 6. Cross-faction fallback for rare specialized classes (CLAC / LAC / podnought)
	var m_tex: Texture2D = _try_load_exact("manticore/%s" % tier)
	if m_tex != null:
		return m_tex
	if tier == "merchant" or tier == "platform":
		return _try_load_exact("misc/merchant")
	return _try_load_exact("manticore/escort")


static func sprite_draw_dims(tier: String, tex: Texture2D, half_len: float) -> Vector2:
	var tw: float = float(tex.get_width())
	var th: float = float(tex.get_height())
	if tw <= 0.0 or th <= 0.0:
		return Vector2.ZERO
	var draw_w: float = half_len * 2.55
	var draw_h: float = draw_w * (th / tw)
	if tier == "station":
		var side: float = half_len * 3.35
		draw_w = side
		draw_h = side * (th / tw)
	elif tier == "platform":
		var pside: float = half_len * 2.15
		draw_w = pside
		draw_h = pside * (th / tw)
	elif tier == "lac":
		var lac_side: float = half_len * 2.25
		draw_w = lac_side
		draw_h = lac_side * (th / tw)
	return Vector2(draw_w, draw_h)


static func _try_load_roll3d(rel_id: String) -> Texture2D:
	return TextureCacheLoaderType.try_load_cached(_roll3d_cache, ROLL3D_ROOT, rel_id, EXTENSIONS)


# Build 345: Load 36-frame (6x6) 3D longitudinal roll atlas if built for this faction/class;
# returns null for unmodeled factions so they cleanly fall back to their own 2D sprites.
static func load_roll3d_sheet(faction_id: String, tier_id: String, class_id: String = "") -> Texture2D:
	var fac: String = _normalize_navy_key(faction_id.strip_edges().to_lower())
	if fac == "":
		fac = "manticore"
	var tier: String = sanitize_token(tier_id)
	var cid: String = sanitize_token(class_id)
	if cid != "":
		var exact_tex: Texture2D = _try_load_roll3d("%s/%s" % [fac, cid])
		if exact_tex != null:
			return exact_tex
	var ft_tex: Texture2D = _try_load_roll3d("%s/%s" % [fac, tier])
	if ft_tex != null:
		return ft_tex
	if tier == "merchant" or tier == "platform":
		var shared_tex: Texture2D = _try_load_roll3d("misc/%s" % tier)
		if shared_tex != null:
			return shared_tex
	if tier == "station":
		var st_tex: Texture2D = _try_load_roll3d("pirates/station")
		if st_tex != null:
			return st_tex
	var fallbacks: Array = []
	match tier:
		"podnought":
			fallbacks = ["waller", "battlecruiser", "cruiser", "escort"]
		"waller":
			fallbacks = ["battlecruiser", "cruiser", "escort"]
		"battlecruiser":
			fallbacks = ["cruiser", "escort"]
		"cruiser":
			fallbacks = ["escort"]
		"clac":
			fallbacks = ["waller", "battlecruiser", "cruiser"]
		"lac":
			fallbacks = []
	for fb_item in fallbacks:
		var fb_tex: Texture2D = _try_load_roll3d("%s/%s" % [fac, str(fb_item)])
		if fb_tex != null:
			return fb_tex
	if fac == "grayson":
		if cid != "":
			var g_cid: Texture2D = _try_load_roll3d("manticore/%s" % cid)
			if g_cid != null:
				return g_cid
		var g_ft: Texture2D = _try_load_roll3d("manticore/%s" % tier)
		if g_ft != null:
			return g_ft
	return null


static func roll3d_region_rect(tex: Texture2D, roll_deg: float) -> Rect2:
	if tex == null:
		return Rect2()
	var tw: float = float(tex.get_width())
	var th: float = float(tex.get_height())
	if tw <= 0.0 or th <= 0.0:
		return Rect2()
	var cw: float = tw / float(ROLL3D_COLS)
	var ch: float = th / float(ROLL3D_ROWS)
	var ang: float = fposmod(roll_deg, 360.0)
	var idx: int = int(round(ang / 10.0)) % ROLL3D_FRAMES
	var col: int = idx % ROLL3D_COLS
	var row: int = int(idx / ROLL3D_COLS)
	return Rect2(float(col) * cw, float(row) * ch, cw, ch)


static func roll3d_draw_dims(tier: String, region_size: Vector2, half_len: float) -> Vector2:
	if region_size.x <= 0.0 or region_size.y <= 0.0:
		return Vector2.ZERO
	var draw_w: float = half_len * 2.55
	if tier == "station":
		draw_w = half_len * 3.35
	elif tier == "platform":
		draw_w = half_len * 2.15
	elif tier == "lac":
		draw_w = half_len * 2.25
	return Vector2(draw_w, draw_w * (region_size.y / region_size.x))


static func _model3d_exists(res_path: String) -> bool:
	if _model3d_path_cache.has(res_path):
		return bool(_model3d_path_cache[res_path])
	var ok: bool = ResourceLoader.exists(res_path) or FileAccess.file_exists(ProjectSettings.globalize_path(res_path))
	_model3d_path_cache[res_path] = ok
	return ok


# Build 355: Resolve real-time .glb warship model for all 52 fleet/station/misc models.
# Uses exact class -> faction/tier -> shared misc/station -> tier downgrade -> allied fallback.
static func resolve_model_path(faction_id: String, tier_id: String, class_id: String = "") -> String:
	var fac: String = _normalize_navy_key(faction_id.strip_edges().to_lower())
	if fac == "":
		fac = "manticore"
	var tier: String = sanitize_token(tier_id)
	var cid: String = sanitize_token(class_id)
	if cid != "":
		var exact_p: String = "%s%s/%s.glb" % [MODEL3D_ROOT, fac, cid]
		if _model3d_exists(exact_p):
			return exact_p
	if tier != "":
		var tier_p: String = "%s%s/%s.glb" % [MODEL3D_ROOT, fac, tier]
		if _model3d_exists(tier_p):
			return tier_p
	if tier == "merchant" or tier == "platform":
		var shared_p: String = "%smisc/%s.glb" % [MODEL3D_ROOT, tier]
		if _model3d_exists(shared_p):
			return shared_p
	if tier == "station":
		var st_p: String = "%spirates/station.glb" % MODEL3D_ROOT
		if _model3d_exists(st_p):
			return st_p
	var fallbacks: Array = []
	match tier:
		"podnought":
			fallbacks = ["waller", "battlecruiser", "cruiser", "escort"]
		"waller":
			fallbacks = ["battlecruiser", "cruiser", "escort"]
		"battlecruiser":
			fallbacks = ["cruiser", "escort"]
		"cruiser":
			fallbacks = ["escort"]
		"clac":
			fallbacks = ["waller", "battlecruiser", "cruiser"]
		"lac":
			fallbacks = []
	for fb_item in fallbacks:
		var fb_p: String = "%s%s/%s.glb" % [MODEL3D_ROOT, fac, str(fb_item)]
		if _model3d_exists(fb_p):
			return fb_p
	if fac == "grayson" and tier != "":
		var g_p: String = "%smanticore/%s.glb" % [MODEL3D_ROOT, tier]
		if _model3d_exists(g_p):
			return g_p
	elif fac == "solarian" and tier != "":
		var s_p: String = "%shaven/%s.glb" % [MODEL3D_ROOT, tier]
		if _model3d_exists(s_p):
			return s_p
	return ""


static func resolve_station_model_path(infra_kind: String) -> String:
	var key: String = "station"
	match infra_kind.strip_edges().to_lower():
		"fort":
			key = "fort"
		"shipyard":
			key = "shipyard"
		"depot":
			key = "depot"
		_:
			key = "station"
	var p: String = "%sstations/%s.glb" % [MODEL3D_ROOT, key]
	if _model3d_exists(p):
		return p
	var fallback_p: String = "%sstations/station.glb" % MODEL3D_ROOT
	return fallback_p if _model3d_exists(fallback_p) else ""


static func model3d_draw_length(tier: String, half_len: float) -> float:
	if tier == "station":
		return half_len * 2.85
	elif tier == "platform":
		return half_len * 1.85
	elif tier == "lac":
		return half_len * 1.95
	return half_len * 2.20


static func draw_ship(
	canvas: CanvasItem,
	ship: Dictionary,
	tons: int,
	center: Vector2,
	facing: float,
	half_len: float,
	tint_col: Color,
	fallback_faction: String = "manticore",
	is_disguised_qship: bool = false,
	_wedge_frac: float = 0.0,
	hit_flash: float = 0.0,
	hull_frac: float = 1.0
) -> bool:
	if canvas == null or half_len <= 0.5:
		return false
	var fac: String = resolve_faction(ship, fallback_faction)
	var tier: String = resolve_tier(ship, tons, is_disguised_qship)
	var data_raw = ship.get("data", {})
	var data_d: Dictionary = data_raw if typeof(data_raw) == TYPE_DICTIONARY else {}
	var cid: String = str(data_d.get("id", ship.get("class_id", "")))
	var tex: Texture2D = load_sprite(fac, tier, cid)
	if tex == null:
		return false
	var tw: float = float(tex.get_width())
	var th: float = float(tex.get_height())
	if tw <= 0.0 or th <= 0.0:
		return false

	# Keep sprite proportions exact while scaling longest axis to match tactical half_len
	var draw_w: float = half_len * 2.55
	var draw_h: float = draw_w * (th / tw)
	if tier == "station":
		var side: float = half_len * 3.35
		draw_w = side
		draw_h = side * (th / tw)
	elif tier == "platform":
		var pside: float = half_len * 2.15
		draw_w = pside
		draw_h = pside * (th / tw)
	elif tier == "lac":
		var lac_side: float = half_len * 2.25
		draw_w = lac_side
		draw_h = lac_side * (th / tw)

	# High-contrast stark lighting modulation so metallic armor plates catch directional starlight cleanly
	var mod := Color(
		lerpf(1.08, tint_col.r * 1.06, 0.22),
		lerpf(1.08, tint_col.g * 1.06, 0.22),
		lerpf(1.10, tint_col.b * 1.06, 0.22),
		clampf(tint_col.a, 0.25, 1.0)
	)
	if hull_frac < 0.75:
		var dmg: float = clampf((0.75 - hull_frac) / 0.75, 0.0, 1.0)
		mod.r = lerpf(mod.r, mod.r * 0.84, dmg)
		mod.g = lerpf(mod.g, mod.g * 0.56, dmg)
		mod.b = lerpf(mod.b, mod.b * 0.50, dmg)
	if hit_flash > 0.01:
		var hf: float = clampf(hit_flash, 0.0, 1.0)
		mod.r = minf(2.2, mod.r + hf * 1.15)
		mod.g = minf(2.2, mod.g + hf * 1.05)
		mod.b = minf(2.2, mod.b + hf * 0.85)

	var dest := Rect2(Vector2(-draw_w * 0.5, -draw_h * 0.5), Vector2(draw_w, draw_h))
	# 1. Subtle 2.5D floating contact shadow opposite upper-right sunlight
	var shadow_off := Vector2(-clampf(half_len * 0.10, 1.2, 4.5), clampf(half_len * 0.12, 1.5, 5.2))
	canvas.draw_set_transform(center + shadow_off, facing, Vector2.ONE)
	canvas.draw_texture_rect(tex, dest, false, Color(0.0, 0.012, 0.022, 0.44 * mod.a))
	# 2. Main starkly lit hull sprite
	canvas.draw_set_transform(center, facing, Vector2.ONE)
	canvas.draw_texture_rect(tex, dest, false, mod)
	# 3. Crisp impact rim flash when zoomed in
	if half_len >= 13.0 and mod.a > 0.5 and hit_flash > 0.05:
		canvas.draw_circle(Vector2.ZERO, half_len * 0.36, Color(1.0, 0.84, 0.56, 0.24 * clampf(hit_flash, 0.0, 1.0)))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true


static func load_station_sprite(infra_kind: String) -> Texture2D:
	var key: String = "station"
	match infra_kind.strip_edges().to_lower():
		"fort":
			key = "fort"
		"shipyard":
			key = "shipyard"
		"depot":
			key = "depot"
		_:
			key = "station"
	var tex: Texture2D = _try_load_exact("stations/%s" % key)
	if tex != null:
		return tex
	if key != "station":
		return _try_load_exact("stations/station")
	return null


static func station_draw_dims(infra_kind: String, radius_px: float) -> Vector2:
	if radius_px <= 0.5:
		return Vector2.ZERO
	var tex: Texture2D = load_station_sprite(infra_kind)
	if tex == null:
		return Vector2.ZERO
	var tw: float = float(tex.get_width())
	var th: float = float(tex.get_height())
	if tw <= 0.0 or th <= 0.0:
		return Vector2.ZERO
	var max_dim: float = maxf(tw, th)
	var max_side: float = radius_px * 2.0
	return Vector2(max_side * (tw / max_dim), max_side * (th / max_dim))


static func load_station_roll3d(infra_kind: String) -> Texture2D:
	var key: String = "station"
	match infra_kind.strip_edges().to_lower():
		"fort":
			key = "fort"
		"shipyard":
			key = "shipyard"
		"depot":
			key = "depot"
		_:
			key = "station"
	var tex: Texture2D = _try_load_roll3d("stations/%s" % key)
	if tex != null:
		return tex
	if key != "station":
		return _try_load_roll3d("stations/station")
	return null


static func draw_station(
	canvas: CanvasItem,
	infra_kind: String,
	center: Vector2,
	radius_px: float,
	tint_col: Color,
	rot_rad: float = 0.0
) -> bool:
	if canvas == null or radius_px <= 0.5:
		return false
	var use_roll3d: bool = (GameSettingsType.ship_render_mode() == "roll3d")
	var roll_tex: Texture2D = load_station_roll3d(infra_kind) if use_roll3d else null
	var src_rect := Rect2()
	var tw: float = 0.0
	var th: float = 0.0
	var tex: Texture2D = null
	if roll_tex != null:
		tex = roll_tex
		src_rect = roll3d_region_rect(roll_tex, 0.0)
		tw = src_rect.size.x
		th = src_rect.size.y
	else:
		tex = load_station_sprite(infra_kind)
		if tex == null:
			return false
		tw = float(tex.get_width())
		th = float(tex.get_height())
	if tw <= 0.0 or th <= 0.0:
		return false
	var max_dim: float = maxf(tw, th)
	var max_side: float = radius_px * 2.0
	var draw_w: float = max_side * (tw / max_dim)
	var draw_h: float = max_side * (th / max_dim)
	var mod := Color(
		lerpf(1.06, tint_col.r * 1.06, 0.26),
		lerpf(1.06, tint_col.g * 1.06, 0.26),
		lerpf(1.08, tint_col.b * 1.06, 0.26),
		clampf(tint_col.a, 0.25, 1.0)
	)
	var dest := Rect2(Vector2(-draw_w * 0.5, -draw_h * 0.5), Vector2(draw_w, draw_h))
	var shadow_off := Vector2(-clampf(radius_px * 0.08, 2.0, 12.0), clampf(radius_px * 0.10, 2.5, 14.0))
	canvas.draw_set_transform(center + shadow_off, rot_rad, Vector2.ONE)
	if roll_tex != null:
		canvas.draw_texture_rect_region(tex, dest, src_rect, Color(0.0, 0.012, 0.022, 0.44 * mod.a))
	else:
		canvas.draw_texture_rect(tex, dest, false, Color(0.0, 0.012, 0.022, 0.44 * mod.a))
	canvas.draw_set_transform(center, rot_rad, Vector2.ONE)
	if roll_tex != null:
		canvas.draw_texture_rect_region(tex, dest, src_rect, mod)
	else:
		canvas.draw_texture_rect(tex, dest, false, mod)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

