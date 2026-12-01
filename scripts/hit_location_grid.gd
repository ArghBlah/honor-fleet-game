class_name HitLocationGrid
extends RefCounted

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
        grid.rows.append({"low": bounds[0], "high": bounds[1], "locations": locations})
    return grid

func is_valid() -> bool:
    if rows.is_empty():
        return false
    for total in range(2, 21):
        var found := false
        for row in rows:
            if total >= int(row["low"]) and total <= int(row["high"]):
                found = true
                break
        if not found:
            return false
    return true

func roll_location(rng: RandomNumberGenerator) -> Dictionary:
    var roll := rng.randi_range(1, 10) + rng.randi_range(1, 10)
    for row in rows:
        if roll >= int(row["low"]) and roll <= int(row["high"]):
            var locations: Array = row["locations"]
            if locations.is_empty():
                break
            return {"roll": roll, "code": str(locations[rng.randi_range(0, locations.size() - 1)])}
    return {"roll": roll, "code": "hull"}

static func _parse_bounds(label: String) -> Array[int]:
    var parts := label.split("-", false)
    if parts.is_empty() or not parts[0].is_valid_int():
        return []
    var low := int(parts[0])
    var high := low
    if parts.size() > 1:
        if not parts[1].is_valid_int():
            return []
        high = int(parts[1])
    if low < 2 or high > 20 or low > high:
        return []
    return [low, high]
