# Tonnage per class, read from data/class_mass.tsv (values from the Jayne's ship books).
# Used for the command order: heavier ships rank higher when the flagship is gone.
class_name ShipMass
extends RefCounted


# Parses the TSV text into class_id -> tons. Header and malformed lines are skipped.
static func parse(text: String) -> Dictionary:
	var masses := {}
	var first := true
	for line in text.split("\n"):
		var clean := line.strip_edges()
		if clean == "":
			continue
		var cols := clean.split("\t")
		if first:
			first = false
			continue
		if cols.size() < 2 or not cols[1].is_valid_int():
			continue
		masses[cols[0]] = int(cols[1])
	return masses
