class_name OrdnanceSpriteLibrary
extends RefCounted
## Cached loader and renderer for top-down painted 1024px ordnance sprites
## (anti-ship missiles, counter-missiles, recon probes, and missile pods).

const TextureCacheLoaderType = preload("res://scripts/ui/texture_cache_loader.gd")
const SPRITE_ROOT := "res://assets/ordnance/"
const EXTENSIONS := [".webp", ".png"]

const KIND_ANTISHIP := 0
const KIND_CM := 1
const KIND_PROBE := 2
const KIND_POD := 3
const ATLAS_SIZE := 1024
const ATLAS_BAND_H := 256
const ATLAS_PAD_Y := 8

static var _tex_cache: Dictionary = {}
static var _atlas_tex: ImageTexture = null
static var _atlas_aspects: PackedFloat32Array = PackedFloat32Array([4.02, 4.79, 3.47, 2.16])


static func clear_cache() -> void:
	_tex_cache.clear()
	_atlas_tex = null


static func kind_aspect(kind_idx: int) -> float:
	if kind_idx >= 0 and kind_idx < _atlas_aspects.size():
		return _atlas_aspects[kind_idx]
	return 3.5


static func get_atlas_texture() -> Texture2D:
	if _atlas_tex != null:
		return _atlas_tex
	var kinds: Array[String] = ["antiship", "cm", "probe", "pod"]
	var atlas_img: Image = Image.create_empty(ATLAS_SIZE, ATLAS_SIZE, false, Image.FORMAT_RGBA8)
	var loaded_any: bool = false
	for ki in range(kinds.size()):
		var tex: Texture2D = load_sprite(kinds[ki])
		if tex == null:
			continue
		var src: Image = tex.get_image()
		if src == null or src.is_empty():
			continue
		var work: Image = src.duplicate() as Image
		if work.is_compressed():
			work.decompress()
		if work.get_format() != Image.FORMAT_RGBA8:
			work.convert(Image.FORMAT_RGBA8)
		var sw: float = float(work.get_width())
		var sh: float = float(work.get_height())
		if sw > 1.0 and sh > 1.0:
			_atlas_aspects[ki] = clampf(sw / sh, 1.0, 8.0)
		var target_h: int = ATLAS_BAND_H - ATLAS_PAD_Y * 2
		work.resize(ATLAS_SIZE, target_h, Image.INTERPOLATE_BILINEAR)
		atlas_img.blit_rect(work, Rect2i(0, 0, ATLAS_SIZE, target_h), Vector2i(0, ki * ATLAS_BAND_H + ATLAS_PAD_Y))
		loaded_any = true
	if not loaded_any:
		return null
	atlas_img.generate_mipmaps()
	_atlas_tex = ImageTexture.create_from_image(atlas_img)
	return _atlas_tex


static func load_sprite(kind: String) -> Texture2D:
	var rel_id: String = ""
	match kind:
		"antiship":
			rel_id = "missile_antiship"
		"cm":
			rel_id = "missile_cm"
		"probe":
			rel_id = "missile_probe"
		"pod":
			rel_id = "missile_pod"
		_:
			return null
	return TextureCacheLoaderType.try_load_cached(_tex_cache, SPRITE_ROOT, rel_id, EXTENSIONS)


static func draw_missile(
	canvas: CanvasItem,
	kind: String,
	center: Vector2,
	angle: float,
	length_px: float,
	tint_col: Color,
	powered: bool,
	pulse_t: float
) -> bool:
	var tex: Texture2D = load_sprite(kind)
	if tex == null:
		return false
	var tex_sz: Vector2 = tex.get_size()
	if tex_sz.x <= 1.0 or tex_sz.y <= 1.0:
		return false

	var draw_w: float = maxf(6.0, length_px)
	var draw_h: float = maxf(2.2, draw_w * (tex_sz.y / tex_sz.x))
	var half_rect: Rect2 = Rect2(-draw_w * 0.5, -draw_h * 0.5, draw_w, draw_h)

	if powered:
		var fwd: Vector2 = Vector2.from_angle(angle)
		var perp: Vector2 = Vector2(-fwd.y, fwd.x)
		var flick: float = 0.84 + 0.16 * sin(pulse_t * 14.0)
		var tail_pt: Vector2 = center - fwd * (draw_w * 0.48)
		var plume_len: float = draw_w * (0.58 if kind == "cm" else 0.72) * flick
		var plume_w: float = maxf(1.2, draw_h * 0.42)
		var outer_col: Color = Color(
			lerpf(1.0, tint_col.r, 0.35),
			lerpf(0.68, tint_col.g, 0.35),
			lerpf(0.28, tint_col.b, 0.35),
			0.24 * tint_col.a
		)
		var inner_col: Color = Color(1.0, 0.96, 0.82, 0.72 * tint_col.a)
		canvas.draw_circle(tail_pt - fwd * (plume_len * 0.16), plume_w * 0.95, Color(outer_col.r, outer_col.g, outer_col.b, 0.11 * tint_col.a))
		canvas.draw_colored_polygon(
			PackedVector2Array([
				tail_pt + perp * plume_w,
				tail_pt - perp * plume_w,
				tail_pt - fwd * plume_len,
			]),
			outer_col
		)
		canvas.draw_colored_polygon(
			PackedVector2Array([
				tail_pt + perp * (plume_w * 0.48),
				tail_pt - perp * (plume_w * 0.48),
				tail_pt - fwd * (plume_len * 0.56),
			]),
			inner_col
		)

	canvas.draw_set_transform(center + Vector2(1.2, 1.4), angle, Vector2.ONE)
	canvas.draw_texture_rect(tex, half_rect, false, Color(0.0, 0.0, 0.0, 0.36 * tint_col.a))

	var mod_col: Color = Color(
		lerpf(1.04, tint_col.r * 1.04, 0.22),
		lerpf(1.04, tint_col.g * 1.04, 0.22),
		lerpf(1.04, tint_col.b * 1.04, 0.22),
		tint_col.a
	)
	canvas.draw_set_transform(center, angle, Vector2.ONE)
	canvas.draw_texture_rect(tex, half_rect, false, mod_col)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true


static func draw_pod(
	canvas: CanvasItem,
	center: Vector2,
	facing: float,
	pod_r: float,
	tint_col: Color,
	edge_col: Color,
	draw_nose: bool
) -> bool:
	var tex: Texture2D = load_sprite("pod")
	if tex == null:
		return false
	var tex_sz: Vector2 = tex.get_size()
	if tex_sz.x <= 1.0 or tex_sz.y <= 1.0:
		return false

	var draw_w: float = maxf(9.0, pod_r * 2.85)
	var draw_h: float = maxf(4.0, draw_w * (tex_sz.y / tex_sz.x))
	var half_rect: Rect2 = Rect2(-draw_w * 0.5, -draw_h * 0.5, draw_w, draw_h)

	canvas.draw_set_transform(center + Vector2(1.4, 1.6), facing, Vector2.ONE)
	canvas.draw_texture_rect(tex, half_rect, false, Color(0.0, 0.0, 0.0, 0.38 * tint_col.a))

	var mod_col: Color = Color(
		lerpf(0.95, tint_col.r * 1.08, 0.42),
		lerpf(0.95, tint_col.g * 1.08, 0.42),
		lerpf(0.95, tint_col.b * 1.08, 0.42),
		tint_col.a
	)
	canvas.draw_set_transform(center, facing, Vector2.ONE)
	canvas.draw_texture_rect(tex, half_rect, false, mod_col)
	if edge_col.a > 0.05:
		canvas.draw_line(
			Vector2(-draw_w * 0.24, 0.0),
			Vector2(draw_w * 0.24, 0.0),
			Color(edge_col.r, edge_col.g, edge_col.b, minf(0.65, edge_col.a)),
			maxf(1.0, draw_h * 0.10),
			true
		)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if draw_nose:
		var fwd: Vector2 = Vector2.from_angle(facing)
		canvas.draw_line(
			center + fwd * (draw_w * 0.52),
			center + fwd * (draw_w * 0.52 + pod_r * 0.72),
			Color(1.0, 0.94, 0.55, 0.95),
			1.5,
			true
		)
	return true
