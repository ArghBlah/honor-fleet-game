class_name HitLocationGrid
extends RefCounted

# A ship's hit location table (rulebook C6.2). Each CSV row is one row of the printed table,
# top (starboard edge) to bottom (port edge). Its label is the 2d10+ band used for hits from
# forward or aft (2-3, 4-5, ... 19-20). Its cells run forward (column 2) to aft (column 20).
# Outer rows are shorter than the full 19 columns; they sit centred under the full rows,
# which is how the printed silhouette is drawn.

const FULL_WIDTH := 19
const CORE_CODES := ["SI", "brg", "com", "lif", "CIC", "hyp", "flg"]

var rows: Array[Dictionary] = []
var source_path: String = ""
var warnings: PackedStringArray = []


static func load_from_csv(path: String) -> HitLocationGrid:
	var grid := HitLocationGrid.new()
	grid.source_path = path
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		grid.warnings.append("Could not open hit-location table: %s" % path)
		return grid
	var header_skipped := false
	while not file.eof_reached():
		var cells := file.get_csv_line()
		if cells.is_empty() or (cells.size() == 1 and cells[0].strip_edges().is_empty()):
			continue
		if not header_skipped:
			header_skipped = true
			continue
		var label := cells[0].strip_edges()
		var bounds := _parse_bounds(label)
		if bounds.is_empty():
			grid.warnings.append("Ignored invalid row label '%s' in %s" % [label, path])
			continue
		var locations: Array[String] = []
		for index in range(1, cells.size()):
			var code := cells[index].strip_edges()
			if not code.is_empty():
				locations.append(code)
		if locations.is_empty():
			grid.warnings.append("Row %s has no hit locations in %s" % [label, path])
			continue
		grid.rows.append({"low": clampi(bounds[0], 2, 20), "high": clampi(bounds[1], 2, 20), "locations": locations})
	return grid


# Builds a validated HitLocationGrid from inline pilot JSON rows ({"roll": "2-3", "cells": [...]}).
# Malformed labels or out-of-range roll bounds are safely rejected or clamped to 2..20.
static func from_rows(raw_rows: Array, source_label: String = ""):
	var grid = new()
	grid.source_path = "%s (pilot JSON rows)" % source_label if source_label != "" else "(inline rows)"
	for row_item in raw_rows:
		if typeof(row_item) != TYPE_DICTIONARY:
			grid.warnings.append("Ignored non-dictionary row in %s" % grid.source_path)
			continue
		var row: Dictionary = row_item
		var label := str(row.get("roll", "")).strip_edges()
		var bounds := _parse_bounds_clamped(label)
		if bounds.is_empty():
			grid.warnings.append("Ignored invalid row label '%s' in %s" % [label, grid.source_path])
			continue
		var locations: Array[String] = []
		var raw_cells = row.get("cells", [])
		if typeof(raw_cells) == TYPE_ARRAY:
			for cell in (raw_cells as Array):
				var code := str(cell).strip_edges()
				if code != "":
					locations.append(code)
		if locations.is_empty():
			grid.warnings.append("Row '%s' has no hit locations in %s" % [label, grid.source_path])
			continue
		grid.rows.append({"low": bounds[0], "high": bounds[1], "locations": locations})
	return grid


func is_valid() -> bool:
	if rows.is_empty():
		return false
	for total in range(2, 21):
		if row_for_roll(total) < 0:
			return false
	return true


# True when the table has the printed shape the depth model needs: at least one full-width row
# and no row wider than the silhouette. Otherwise the game falls back to the simple model.
func supports_depth() -> bool:
	if not is_valid():
		return false
	var has_full := false
	for row in rows:
		var n: int = (row["locations"] as Array).size()
		if n > FULL_WIDTH:
			return false
		if n == FULL_WIDTH:
			has_full = true
	return has_full


# Simple model: a random cell from the row picked by 2d10+. Kept for tables without depth support.
func roll_location(rng: RandomNumberGenerator) -> Dictionary:
	var roll := rng.randi_range(1, 10) + rng.randi_range(1, 10)
	var index := row_for_roll(roll)
	if index >= 0:
		var locations: Array = rows[index]["locations"]
		if not locations.is_empty():
			return {"roll": roll, "code": str(locations[rng.randi_range(0, locations.size() - 1)])}
	return {"roll": roll, "code": "hull"}


func row_for_roll(roll: int) -> int:
	for index in range(rows.size()):
		if roll >= int(rows[index]["low"]) and roll <= int(rows[index]["high"]):
			return index
	return -1


# Cell code at a printed column (2-20) of a row, or "" if that column is outside the silhouette.
func cell_at(row_index: int, column: int) -> String:
	if row_index < 0 or row_index >= rows.size():
		return ""
	var locations: Array = rows[row_index]["locations"]
	var offset := floori(float(FULL_WIDTH - locations.size()) / 2.0)
	var index := column - 2 - offset
	if index < 0 or index >= locations.size():
		return ""
	return str(locations[index])


# Whether a cell lies inside the core: between the first and last core system in its row.
func is_core(row_index: int, column: int) -> bool:
	if row_index < 0 or row_index >= rows.size():
		return false
	var first := -1
	var last := -1
	for c in range(2, 21):
		if cell_at(row_index, c) in CORE_CODES:
			if first < 0:
				first = c
			last = c
	return first >= 0 and column >= first and column <= last


# The cells a hit passes through, in order, entering from one side (C6.23).
# side: "starboard" (top edge, read downward), "port" (bottom edge, read upward),
# "forward" (left end, read rightward) or "aft" (right end, read leftward).
# lane: the printed column (2-20) for broadside hits, or the 2d10+ roll for end hits.
# lane_shift moves to an adjacent column or row, for weapons with span (C6.33).
func path(side: String, lane: int, lane_shift: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if side == "starboard" or side == "port":
		var column := lane + lane_shift
		if column < 2 or column > 20:
			return out
		var order: Array = range(rows.size())
		if side == "port":
			order.reverse()
		for r in order:
			var code := cell_at(int(r), column)
			if code != "":
				out.append({"code": code, "core": is_core(int(r), column)})
	else:
		var row_index := row_for_roll(lane)
		if row_index < 0:
			return out
		row_index += lane_shift
		if row_index < 0 or row_index >= rows.size():
			return out
		var columns: Array = range(2, 21)
		if side == "aft":
			columns.reverse()
		for c in columns:
			var code := cell_at(row_index, int(c))
			if code != "":
				out.append({"code": code, "core": is_core(row_index, int(c))})
	return out


# Build 96 (SITS C6.4212): unique non-SI cells inside the core belt of a broadside column.
# Columns 2, 3, 19 and 20 have no core hits and return an empty array.
func core_cascade_codes(column: int) -> Array[String]:
	var out: Array[String] = []
	if column <= 3 or column >= 19:
		return out
	for r in range(rows.size()):
		if not is_core(r, column):
			continue
		var code := cell_at(r, column)
		if code != "" and code != "SI" and not (code in out):
			out.append(code)
	return out


static func _parse_bounds(label: String) -> Array[int]:
	var parts := label.strip_edges().split("-", false)
	if parts.is_empty() or parts.size() > 2 or not parts[0].strip_edges().is_valid_int():
		return []
	var low := int(parts[0].strip_edges())
	var high := low
	if parts.size() > 1:
		var hi_s := parts[1].strip_edges()
		if not hi_s.is_valid_int():
			return []
		high = int(hi_s)
	if low < 2 or high > 20 or low > high:
		return []
	return [clampi(low, 2, 20), clampi(high, 2, 20)]


static func _parse_bounds_clamped(label: String) -> Array[int]:
	var parts := label.strip_edges().split("-", false)
	if parts.is_empty() or parts.size() > 2 or not parts[0].strip_edges().is_valid_int():
		return []
	var low := clampi(int(parts[0].strip_edges()), 2, 20)
	var high := low
	if parts.size() > 1:
		var hi_s := parts[1].strip_edges()
		if not hi_s.is_valid_int():
			return []
		high = clampi(int(hi_s), 2, 20)
	if low > high:
		var tmp := low
		low = high
		high = tmp
	return [low, high]
