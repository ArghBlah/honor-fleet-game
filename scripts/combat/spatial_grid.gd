class_name SpatialGrid
extends RefCounted

# Build 140 (Titanic Fleet Fights): Lightweight 2D spatial hash grid for O(1)-amortized
# proximity queries in 24v24-50v50+ scale tactical fleet actions.

var cell_size: float = 24.0
var _cells: Dictionary = {}
var _items: Array = []
var _positions: PackedVector2Array = PackedVector2Array()
var _count: int = 0


func _init(p_cell_size: float = 24.0) -> void:
	cell_size = maxf(4.0, p_cell_size)


func clear() -> void:
	_cells.clear()
	_items.clear()
	_positions.clear()
	_count = 0


func size() -> int:
	return _count


func _cell_key(pos: Vector2) -> Vector2i:
	return Vector2i(int(floor(pos.x / cell_size)), int(floor(pos.y / cell_size)))


func insert(pos: Vector2, item: Dictionary) -> void:
	var k := _cell_key(pos)
	if not _cells.has(k):
		_cells[k] = []
	(_cells[k] as Array).append(item)
	_items.append(item)
	_positions.append(pos)
	_count += 1


func rebuild_from_ships(ships: Array) -> void:
	clear()
	for s_raw in ships:
		var s: Dictionary = s_raw
		if not bool(s.get("alive", false)) or bool(s.get("withdrawn", false)):
			continue
		insert(Vector2(s.get("pos", Vector2.ZERO)), s)


func query_radius(center: Vector2, radius: float) -> Array:
	var out: Array = []
	if _count == 0 or radius < 0.0:
		return out
	var min_x := int(floor((center.x - radius) / cell_size))
	var max_x := int(floor((center.x + radius) / cell_size))
	var min_y := int(floor((center.y - radius) / cell_size))
	var max_y := int(floor((center.y + radius) / cell_size))
	var r2 := radius * radius
	var cell_span: int = (max_x - min_x + 1) * (max_y - min_y + 1)
	if _count <= 64 or cell_span > _count:
		for i in range(_count):
			if center.distance_squared_to(_positions[i]) <= r2:
				out.append(_items[i])
		return out
	for gx in range(min_x, max_x + 1):
		for gy in range(min_y, max_y + 1):
			var bucket_v = _cells.get(Vector2i(gx, gy), null)
			if bucket_v == null:
				continue
			for item_raw in (bucket_v as Array):
				var item: Dictionary = item_raw
				var p := Vector2(item.get("pos", Vector2.ZERO))
				if center.distance_squared_to(p) <= r2:
					out.append(item)
	return out


func nearest(center: Vector2, max_radius: float = 240.0) -> Dictionary:
	if _count == 0 or max_radius < 0.0:
		return {}
	var best: Dictionary = {}
	var best_d2 := max_radius * max_radius
	if _count <= 64:
		for i in range(_count):
			var d2: float = center.distance_squared_to(_positions[i])
			if d2 < best_d2:
				best_d2 = d2
				best = _items[i] as Dictionary
		return best
	var span := maxi(1, int(ceil(max_radius / cell_size)))
	var ckey := _cell_key(center)
	# Expand in concentric cell rings so nearby hits terminate quickly.
	for ring in range(span + 1):
		for gx in range(ckey.x - ring, ckey.x + ring + 1):
			for gy in range(ckey.y - ring, ckey.y + ring + 1):
				if ring > 0 and absi(gx - ckey.x) < ring and absi(gy - ckey.y) < ring:
					continue
				var bucket_v = _cells.get(Vector2i(gx, gy), null)
				if bucket_v == null:
					continue
				for item_raw in (bucket_v as Array):
					var item: Dictionary = item_raw
					var d2 := center.distance_squared_to(Vector2(item.get("pos", Vector2.ZERO)))
					if d2 < best_d2:
						best_d2 = d2
						best = item
		if not best.is_empty():
			# One extra ring check guarantees true Euclidean nearest across cell corners.
			var min_next_d := maxf(0.0, (float(ring) - 0.5) * cell_size)
			if best_d2 <= min_next_d * min_next_d:
				break
	return best
