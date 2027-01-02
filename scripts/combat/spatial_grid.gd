class_name SpatialGrid
extends RefCounted

# Build 140 / Build 423 (Phase 3): Zero-allocation flat linked-index 2D spatial
# hash grid for O(1)-amortized proximity queries in 24v24-100v100+ tactical actions.
# Public API preserved 100%; internal per-cell Arrays replaced by packed int lists.

const CELL_BIAS: int = 32768
const CELL_STRIDE: int = 65536
const INITIAL_CAP: int = 128

var cell_size: float = 24.0
var _inv_cell_size: float = 1.0 / 24.0
var _cell_head: Dictionary = {}
var _next: PackedInt32Array = PackedInt32Array()
var _positions: PackedVector2Array = PackedVector2Array()
var _items: Array = []
var _cap: int = 0
var _count: int = 0


func _init(p_cell_size: float = 24.0) -> void:
	cell_size = maxf(4.0, p_cell_size)
	_inv_cell_size = 1.0 / cell_size
	_ensure_cap(INITIAL_CAP)


func _ensure_cap(min_cap: int) -> void:
	if min_cap <= _cap:
		return
	var new_cap: int = maxi(INITIAL_CAP, _cap * 2)
	while new_cap < min_cap:
		new_cap *= 2
	_next.resize(new_cap)
	_positions.resize(new_cap)
	_items.resize(new_cap)
	_cap = new_cap


func clear() -> void:
	_cell_head.clear()
	_count = 0


func size() -> int:
	return _count


func _pack_key(gx: int, gy: int) -> int:
	return (gx + CELL_BIAS) * CELL_STRIDE + (gy + CELL_BIAS)


func insert(pos: Vector2, item: Dictionary) -> void:
	if _count >= _cap:
		_ensure_cap(_count + 64)
	var idx: int = _count
	_count = idx + 1
	_positions[idx] = pos
	_items[idx] = item
	var gx: int = int(floor(pos.x * _inv_cell_size))
	var gy: int = int(floor(pos.y * _inv_cell_size))
	var key: int = (gx + CELL_BIAS) * CELL_STRIDE + (gy + CELL_BIAS)
	var prev_head: int = int(_cell_head.get(key, -1))
	_next[idx] = prev_head
	_cell_head[key] = idx


func rebuild_from_ships(ships: Array) -> void:
	_cell_head.clear()
	_count = 0
	var n: int = ships.size()
	if n > _cap:
		_ensure_cap(n)
	for si in range(n):
		var s: Dictionary = ships[si] as Dictionary
		if not bool(s.get("alive", false)) or bool(s.get("withdrawn", false)):
			continue
		var pos: Vector2 = Vector2(s.get("pos", Vector2.ZERO))
		var idx: int = _count
		_count = idx + 1
		_positions[idx] = pos
		_items[idx] = s
		var gx: int = int(floor(pos.x * _inv_cell_size))
		var gy: int = int(floor(pos.y * _inv_cell_size))
		var key: int = (gx + CELL_BIAS) * CELL_STRIDE + (gy + CELL_BIAS)
		_next[idx] = int(_cell_head.get(key, -1))
		_cell_head[key] = idx


func query_radius(center: Vector2, radius: float) -> Array:
	var out: Array = []
	if _count == 0 or radius < 0.0:
		return out
	var min_x: int = int(floor((center.x - radius) * _inv_cell_size))
	var max_x: int = int(floor((center.x + radius) * _inv_cell_size))
	var min_y: int = int(floor((center.y - radius) * _inv_cell_size))
	var max_y: int = int(floor((center.y + radius) * _inv_cell_size))
	var r2: float = radius * radius
	var cell_span: int = (max_x - min_x + 1) * (max_y - min_y + 1)
	if _count <= 64 or cell_span > _count:
		for i in range(_count):
			if center.distance_squared_to(_positions[i]) <= r2:
				out.append(_items[i])
		return out
	for gx in range(min_x, max_x + 1):
		var gx_part: int = (gx + CELL_BIAS) * CELL_STRIDE
		for gy in range(min_y, max_y + 1):
			var idx: int = int(_cell_head.get(gx_part + (gy + CELL_BIAS), -1))
			while idx >= 0:
				if center.distance_squared_to(_positions[idx]) <= r2:
					out.append(_items[idx])
				idx = _next[idx]
	return out


func nearest(center: Vector2, max_radius: float = 240.0) -> Dictionary:
	if _count == 0 or max_radius < 0.0:
		return {}
	var best_idx: int = -1
	var best_d2: float = max_radius * max_radius
	if _count <= 64:
		for i in range(_count):
			var d2: float = center.distance_squared_to(_positions[i])
			if d2 < best_d2:
				best_d2 = d2
				best_idx = i
		return (_items[best_idx] as Dictionary) if best_idx >= 0 else {}
	var span: int = maxi(1, int(ceil(max_radius * _inv_cell_size)))
	var ckx: int = int(floor(center.x * _inv_cell_size))
	var cky: int = int(floor(center.y * _inv_cell_size))
	for ring in range(span + 1):
		for gx in range(ckx - ring, ckx + ring + 1):
			var gx_part: int = (gx + CELL_BIAS) * CELL_STRIDE
			var is_x_edge: bool = (ring == 0 or absi(gx - ckx) == ring)
			for gy in range(cky - ring, cky + ring + 1):
				if not is_x_edge and absi(gy - cky) < ring:
					continue
				var idx: int = int(_cell_head.get(gx_part + (gy + CELL_BIAS), -1))
				while idx >= 0:
					var d2: float = center.distance_squared_to(_positions[idx])
					if d2 < best_d2:
						best_d2 = d2
						best_idx = idx
					idx = _next[idx]
		if best_idx >= 0:
			var min_next_d: float = maxf(0.0, (float(ring) - 0.5) * cell_size)
			if best_d2 <= min_next_d * min_next_d:
				break
	return (_items[best_idx] as Dictionary) if best_idx >= 0 else {}


func nearest_fast(center: Vector2, max_radius: float = 240.0) -> Dictionary:
	return nearest(center, max_radius)
