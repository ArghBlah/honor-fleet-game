# Build 109b: Procedural 18x18 Vector-Style Strategic HUD Icons (zero external assets).
# Uses Image.create_empty() + ImageTexture caching for crisp show-vs-tell UI.
class_name StrategicIcons
extends RefCounted

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func get_icon(kind: String, tint: Color = Color.WHITE) -> ImageTexture:
	var key := "%s_%s" % [kind, tint.to_html(true)]
	if _cache.has(key):
		return _cache[key] as ImageTexture
	var sz := 18
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	match kind:
		"credits":
			_draw_ring(img, 9, 9, 7, 2, tint)
			_draw_rect(img, 8, 4, 2, 10, tint)
			_draw_rect(img, 6, 6, 6, 2, tint)
			_draw_rect(img, 6, 10, 6, 2, tint)
		"missiles":
			_draw_line(img, 3, 14, 14, 3, tint, 2)
			_draw_rect(img, 12, 3, 3, 3, tint)
			_draw_line(img, 3, 11, 6, 14, tint, 1)
			_draw_rect(img, 2, 14, 2, 2, Color(1.0, 0.72, 0.30, 1.0))
		"spares":
			_draw_ring(img, 9, 9, 6, 2, tint)
			_draw_rect(img, 8, 1, 2, 3, tint)
			_draw_rect(img, 8, 14, 2, 3, tint)
			_draw_rect(img, 1, 8, 3, 2, tint)
			_draw_rect(img, 14, 8, 3, 2, tint)
		"crew":
			_draw_disc(img, 9, 5, 3, tint)
			_draw_rect(img, 4, 10, 10, 2, tint)
			_draw_rect(img, 3, 12, 12, 4, tint)
		"approval":
			_draw_line(img, 9, 2, 15, 5, tint, 2)
			_draw_line(img, 9, 2, 3, 5, tint, 2)
			_draw_line(img, 3, 5, 4, 12, tint, 2)
			_draw_line(img, 15, 5, 14, 12, tint, 2)
			_draw_line(img, 4, 12, 9, 16, tint, 2)
			_draw_line(img, 14, 12, 9, 16, tint, 2)
			_draw_disc(img, 9, 8, 2, tint)
		"bupers":
			_draw_line(img, 4, 13, 9, 8, tint, 2)
			_draw_line(img, 14, 13, 9, 8, tint, 2)
			_draw_line(img, 4, 8, 9, 3, tint, 2)
			_draw_line(img, 14, 8, 9, 3, tint, 2)
		"buships":
			_draw_line(img, 9, 2, 15, 9, tint, 2)
			_draw_line(img, 15, 9, 9, 16, tint, 2)
			_draw_line(img, 9, 16, 3, 9, tint, 2)
			_draw_line(img, 3, 9, 9, 2, tint, 2)
			_draw_rect(img, 7, 7, 4, 4, tint)
		"bulog":
			_draw_rect(img, 3, 4, 12, 10, tint)
			_draw_rect(img, 5, 6, 8, 6, Color(0.03, 0.05, 0.09, 1.0))
			_draw_rect(img, 3, 8, 12, 2, tint)
			_draw_rect(img, 8, 4, 2, 10, tint)
		"bures":
			_draw_ring(img, 9, 9, 6, 1, tint)
			_draw_line(img, 3, 5, 15, 13, tint, 1)
			_draw_line(img, 3, 13, 15, 5, tint, 1)
			_draw_disc(img, 9, 9, 2, tint)
		"budget":
			_draw_rect(img, 3, 10, 3, 6, tint)
			_draw_rect(img, 8, 6, 3, 10, tint)
			_draw_rect(img, 13, 3, 3, 13, tint)
		"oni":
			_draw_line(img, 2, 9, 9, 4, tint, 2)
			_draw_line(img, 9, 4, 16, 9, tint, 2)
			_draw_line(img, 16, 9, 9, 14, tint, 2)
			_draw_line(img, 9, 14, 2, 9, tint, 2)
			_draw_disc(img, 9, 9, 2, tint)
		"diplomacy":
			_draw_ring(img, 9, 9, 7, 1, tint)
			_draw_line(img, 4, 9, 14, 9, tint, 2)
			_draw_line(img, 9, 3, 9, 15, tint, 1)
			_draw_disc(img, 9, 9, 2, tint)
		"save":
			_draw_rect(img, 3, 2, 12, 14, tint)
			_draw_rect(img, 5, 3, 8, 4, Color(0.03, 0.05, 0.09, 1.0))
			_draw_rect(img, 6, 10, 6, 5, Color(0.03, 0.05, 0.09, 1.0))
		"skirmish":
			_draw_ring(img, 9, 9, 6, 1, tint)
			_draw_rect(img, 8, 1, 2, 16, tint)
			_draw_rect(img, 1, 8, 16, 2, tint)
		"menu":
			_draw_rect(img, 3, 4, 12, 2, tint)
			_draw_rect(img, 3, 8, 12, 2, tint)
			_draw_rect(img, 3, 12, 12, 2, tint)
		"settings":
			_draw_rect(img, 2, 4, 14, 2, tint)
			_draw_rect(img, 5, 2, 3, 6, tint)
			_draw_rect(img, 2, 12, 14, 2, tint)
			_draw_rect(img, 10, 10, 3, 6, tint)
		"trait_salvo":
			# Sleek diagonal missile with crosshair ticks
			_draw_line(img, 3, 14, 13, 4, tint, 2)
			_draw_rect(img, 12, 3, 3, 3, tint)
			_draw_line(img, 3, 10, 6, 13, tint, 1)
			_draw_line(img, 4, 14, 7, 14, tint, 1)
			_draw_rect(img, 2, 3, 4, 1, tint)
			_draw_rect(img, 3, 2, 1, 4, tint)
			_draw_rect(img, 12, 14, 4, 1, tint)
			_draw_rect(img, 14, 12, 1, 4, tint)
		"trait_ecm":
			# Concentric signal / jamming arcs radiating left & right from emitter
			_draw_disc(img, 9, 9, 2, tint)
			_draw_side_arcs(img, 9, 9, 5, 1, tint)
			_draw_side_arcs(img, 9, 9, 8, 1, tint)
		"trait_lock":
			# Target reticle with corner brackets
			_draw_rect(img, 2, 2, 5, 2, tint)
			_draw_rect(img, 2, 2, 2, 5, tint)
			_draw_rect(img, 11, 2, 5, 2, tint)
			_draw_rect(img, 14, 2, 2, 5, tint)
			_draw_rect(img, 2, 14, 5, 2, tint)
			_draw_rect(img, 2, 11, 2, 5, tint)
			_draw_rect(img, 11, 14, 5, 2, tint)
			_draw_rect(img, 14, 11, 2, 5, tint)
			_draw_disc(img, 9, 9, 2, tint)
			_draw_rect(img, 8, 4, 2, 2, tint)
			_draw_rect(img, 8, 12, 2, 2, tint)
			_draw_rect(img, 4, 8, 2, 2, tint)
			_draw_rect(img, 12, 8, 2, 2, tint)
		"trait_pd":
			# 8-point flak starburst / defensive shield burst
			_draw_line(img, 9, 2, 9, 15, tint, 1)
			_draw_line(img, 2, 9, 15, 9, tint, 1)
			_draw_line(img, 4, 4, 13, 13, tint, 1)
			_draw_line(img, 13, 4, 4, 13, tint, 1)
			_draw_disc(img, 9, 9, 2, tint)
			_draw_rect(img, 8, 1, 2, 2, tint)
			_draw_rect(img, 8, 15, 2, 2, tint)
			_draw_rect(img, 1, 8, 2, 2, tint)
			_draw_rect(img, 15, 8, 2, 2, tint)
		"trait_helm":
			# Naval helm wheel with protruding spokes
			_draw_ring(img, 9, 9, 5, 2, tint)
			_draw_disc(img, 9, 9, 2, tint)
			_draw_line(img, 9, 1, 9, 16, tint, 1)
			_draw_line(img, 1, 9, 16, 9, tint, 1)
			_draw_line(img, 3, 3, 14, 14, tint, 1)
			_draw_line(img, 14, 3, 3, 14, tint, 1)
		"trait_dc":
			# Repair wrench + bright cross-spark
			_draw_line(img, 3, 14, 11, 6, tint, 2)
			_draw_disc(img, 13, 5, 3, tint)
			_draw_rect(img, 13, 2, 4, 3, Color(0.0, 0.0, 0.0, 0.0))
			_draw_rect(img, 4, 2, 1, 5, tint)
			_draw_rect(img, 2, 4, 5, 1, tint)
		"trait_potential":
			# Double upward chevron + rising star spark (Blank-Slate Fast Learner)
			_draw_line(img, 3, 14, 8, 9, tint, 2)
			_draw_line(img, 13, 14, 8, 9, tint, 2)
			_draw_line(img, 3, 9, 8, 4, tint, 2)
			_draw_line(img, 13, 9, 8, 4, tint, 2)
			_draw_rect(img, 14, 1, 1, 5, Color(1.0, 0.90, 0.45, 1.0))
			_draw_rect(img, 12, 3, 5, 1, Color(1.0, 0.90, 0.45, 1.0))
		"radar_dish":
			# SIGINT & FTL Recon Nets — angled dish + signal arcs
			_draw_line(img, 4, 14, 10, 8, tint, 2)
			_draw_rect(img, 3, 14, 6, 2, tint)
			_draw_line(img, 3, 7, 10, 14, tint, 2)
			_draw_line(img, 10, 4, 13, 4, tint, 1)
			_draw_line(img, 13, 4, 14, 8, tint, 1)
			_draw_line(img, 12, 2, 16, 2, tint, 1)
			_draw_line(img, 16, 2, 16, 6, tint, 1)
			_draw_disc(img, 9, 8, 2, tint)
		"spy_mask":
			# Deep-Cover Station Chiefs — hooded visor silhouette
			_draw_line(img, 9, 2, 15, 7, tint, 2)
			_draw_line(img, 9, 2, 3, 7, tint, 2)
			_draw_rect(img, 3, 7, 2, 8, tint)
			_draw_rect(img, 13, 7, 2, 8, tint)
			_draw_rect(img, 4, 14, 10, 2, tint)
			_draw_rect(img, 5, 8, 3, 2, Color(0.98, 0.84, 0.42, 1.0))
			_draw_rect(img, 10, 8, 3, 2, Color(0.98, 0.84, 0.42, 1.0))
		"shield_check":
			# Counter-Intelligence & Grayson Armor — armored shield with bright chevron
			_draw_line(img, 9, 2, 15, 5, tint, 2)
			_draw_line(img, 9, 2, 3, 5, tint, 2)
			_draw_rect(img, 3, 5, 2, 6, tint)
			_draw_rect(img, 13, 5, 2, 6, tint)
			_draw_line(img, 3, 11, 9, 16, tint, 2)
			_draw_line(img, 14, 11, 9, 16, tint, 2)
			_draw_line(img, 6, 9, 8, 11, tint, 2)
			_draw_line(img, 8, 11, 12, 7, tint, 2)
		"lightning_ops":
			# Black-Ops & Covert Action — sharp covert lightning bolt
			_draw_line(img, 11, 2, 5, 9, tint, 2)
			_draw_rect(img, 5, 8, 7, 2, tint)
			_draw_line(img, 11, 9, 6, 15, tint, 2)
			_draw_rect(img, 10, 2, 2, 2, tint)
		"star_ally":
			# Minor Polity Ally / Milestone Star
			_draw_line(img, 9, 2, 9, 15, tint, 2)
			_draw_line(img, 2, 9, 15, 9, tint, 2)
			_draw_line(img, 4, 4, 13, 13, tint, 1)
			_draw_line(img, 13, 4, 4, 13, tint, 1)
			_draw_disc(img, 9, 9, 3, tint)
		"clock_days":
			# Duration / Countdown Clock
			_draw_ring(img, 9, 9, 7, 2, tint)
			_draw_rect(img, 8, 4, 2, 6, tint)
			_draw_rect(img, 8, 8, 5, 2, tint)
		"dock_ring":
			# Orbital Docking Starbase Ring
			_draw_ring(img, 9, 9, 6, 2, tint)
			_draw_rect(img, 1, 8, 16, 2, tint)
			_draw_disc(img, 9, 9, 2, tint)
		_:
			_draw_disc(img, 9, 9, 5, tint)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func _put(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


static func _draw_rect(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	for dy in range(h):
		for dx in range(w):
			_put(img, x + dx, y + dy, col)


static func _draw_disc(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var r2 := r * r
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy <= r2:
				_put(img, cx + dx, cy + dy, col)


static func _draw_ring(img: Image, cx: int, cy: int, r: int, thick: int, col: Color) -> void:
	var r_out := float(r) + 0.4
	var r_in := maxf(0.0, float(r - thick) - 0.1)
	for dy in range(-r - 1, r + 2):
		for dx in range(-r - 1, r + 2):
			var d := sqrt(float(dx * dx + dy * dy))
			if d <= r_out and d >= r_in:
				_put(img, cx + dx, cy + dy, col)


static func _draw_side_arcs(img: Image, cx: int, cy: int, r: int, thick: int, col: Color) -> void:
	var r_out := float(r) + 0.4
	var r_in := maxf(0.0, float(r - thick) - 0.1)
	for dy in range(-r - 1, r + 2):
		for dx in range(-r - 1, r + 2):
			if absi(dx) >= absi(dy):
				var d := sqrt(float(dx * dx + dy * dy))
				if d <= r_out and d >= r_in:
					_put(img, cx + dx, cy + dy, col)


static func _draw_line(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color, thick: int = 1) -> void:
	var steps := maxi(absi(x1 - x0), absi(y1 - y0))
	if steps == 0:
		_put(img, x0, y0, col)
		return
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var px := roundi(lerpf(float(x0), float(x1), t))
		var py := roundi(lerpf(float(y0), float(y1), t))
		_draw_rect(img, px, py, thick, thick, col)
