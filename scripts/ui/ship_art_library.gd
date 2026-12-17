# Build 182 (Option 3 Phase 3): Ship Hero-Plate Art Library & Fallback Loader.
# Mirrors PortraitLibrary: resolves assets/ships/<faction>/<class_id>.webp -> <faction>/<tier>.webp
# -> misc/<tier>.webp -> null (clean procedural CAD fallback) with caching & aspect-cover draw helper.
class_name ShipArtLibrary
extends RefCounted

const SHIP_ART_ROOT := "res://assets/ships/"
const EXTENSIONS := [".webp", ".png", ".jpg", ".jpeg"]
const VALID_TIERS := ["escort", "cruiser", "waller", "podnought", "clac", "lac", "merchant"]

static var _tex_cache: Dictionary = {}


static func clear_cache() -> void:
	_tex_cache.clear()


static func sanitize_token(raw: String) -> String:
	var s := raw.strip_edges().to_lower()
	if s == "" or s.contains("..") or s.contains("/") or s.contains("\\"):
		return ""
	var out := ""
	for i in range(s.length()):
		var ch := s.unicode_at(i)
		var ok := (ch >= 97 and ch <= 122) or (ch >= 48 and ch <= 57) or ch == 95 or ch == 45
		if ok:
			out += s.substr(i, 1)
	return out


static func normalize_faction(raw: String) -> String:
	var s := raw.strip_edges().to_lower()
	match s:
		"rmn", "manticore", "grayson", "gsn":
			return "manticore"
		"prn", "rhn", "haven":
			return "haven"
		"ian", "andermani":
			return "andermani"
		"scn", "silesia":
			return "silesia"
		"pir", "pirate", "pirates", "corsair":
			return "pirates"
		"sln", "solarian", "solarian_league":
			return "solarian"
		_:
			return "misc"


static func normalize_tier(raw_tier: String, is_pod: bool = false, is_clac: bool = false, is_lac: bool = false) -> String:
	if is_lac:
		return "lac"
	if is_clac:
		return "clac"
	var s := raw_tier.strip_edges().to_lower()
	if s in VALID_TIERS:
		if is_pod and (s == "waller" or s == "cruiser"):
			return "podnought"
		return s
	if s.begins_with("sdp") or s.begins_with("sd(p)"):
		return "podnought"
	if is_pod and (s.begins_with("sd") or s.begins_with("dn") or s.begins_with("bb") or s.begins_with("ca") or s.begins_with("bc")):
		return "podnought"
	if s.begins_with("sd") or s.begins_with("dn") or s.begins_with("bb"):
		return "waller"
	if s.begins_with("bc") or s.begins_with("ca"):
		return "cruiser"
	if s in ["merch", "freighter", "transport", "tender", "collier", "qship"]:
		return "merchant"
	if s == "clac":
		return "clac"
	if s == "lac":
		return "lac"
	return "escort"


static func _try_load_exact(rel_id: String) -> Texture2D:
	if rel_id == "":
		return null
	if _tex_cache.has(rel_id):
		var cached = _tex_cache[rel_id]
		return cached as Texture2D if cached != null else null
	for ext in EXTENSIONS:
		var res_path := "%s%s%s" % [SHIP_ART_ROOT, rel_id, ext]
		if ResourceLoader.exists(res_path):
			var loaded := ResourceLoader.load(res_path)
			if loaded is Texture2D:
				_tex_cache[rel_id] = loaded
				return loaded as Texture2D
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.new()
			if img.load(abs_path) == OK:
				var tex := ImageTexture.create_from_image(img)
				_tex_cache[rel_id] = tex
				return tex
	_tex_cache[rel_id] = null
	return null


static func load_ship_plate(faction_id: String, tier_id: String, class_id: String = "") -> Texture2D:
	var fac := normalize_faction(faction_id)
	var tier := normalize_tier(tier_id)
	var cid := sanitize_token(class_id)
	if cid != "":
		var class_tex := _try_load_exact("%s/%s" % [fac, cid])
		if class_tex != null:
			return class_tex
	var tier_tex := _try_load_exact("%s/%s" % [fac, tier])
	if tier_tex != null:
		return tier_tex
	if fac == "pirates":
		var sil_tex := _try_load_exact("silesia/%s" % tier)
		if sil_tex != null:
			return sil_tex
	elif fac == "solarian":
		var hav_tex := _try_load_exact("haven/%s" % tier)
		if hav_tex != null:
			return hav_tex
	return _try_load_exact("misc/%s" % tier)


static func tier_label(tier_id: String) -> String:
	match normalize_tier(tier_id):
		"podnought":
			return "PODNOUGHT"
		"waller":
			return "WALL OF BATTLE"
		"cruiser":
			return "CRUISER CLASS"
		"clac":
			return "LAC CARRIER"
		"lac":
			return "LAC SQUADRON"
		"merchant":
			return "MERCHANT / AUX"
		_:
			return "ESCORT / SCREEN"


static func draw_cover_texture(canvas: CanvasItem, tex: Texture2D, dest: Rect2, modulate: Color = Color.WHITE) -> void:
	if canvas == null or tex == null or dest.size.x <= 1.0 or dest.size.y <= 1.0:
		return
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	if tw <= 0.0 or th <= 0.0:
		return
	var dest_aspect := dest.size.x / dest.size.y
	var tex_aspect := tw / th
	var src := Rect2(0.0, 0.0, tw, th)
	if tex_aspect > dest_aspect:
		var want_w := th * dest_aspect
		src.position.x = (tw - want_w) * 0.5
		src.size.x = want_w
	elif tex_aspect < dest_aspect:
		var want_h := tw / dest_aspect
		src.position.y = (th - want_h) * 0.5
		src.size.y = want_h
	canvas.draw_texture_rect_region(tex, dest, src, modulate)


static func draw_contained_texture(canvas: CanvasItem, tex: Texture2D, dest: Rect2, modulate: Color = Color.WHITE) -> void:
	if canvas == null or tex == null or dest.size.x <= 1.0 or dest.size.y <= 1.0:
		return
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	if tw <= 0.0 or th <= 0.0:
		return
	var dest_aspect := dest.size.x / dest.size.y
	var tex_aspect := tw / th
	var fit := dest
	if tex_aspect > dest_aspect:
		var fit_h := dest.size.x / tex_aspect
		fit.position.y = dest.position.y + (dest.size.y - fit_h) * 0.5
		fit.size.y = fit_h
	elif tex_aspect < dest_aspect:
		var fit_w := dest.size.y * tex_aspect
		fit.position.x = dest.position.x + (dest.size.x - fit_w) * 0.5
		fit.size.x = fit_w
	canvas.draw_texture_rect(tex, fit, false, modulate)
