# Deployment zone for one side: a band behind the side's start point, facing away from the enemy.
# Depth 60 hexes toward the rear, 120 hexes wide (60 either side of the start line). Depth doubled after playtest.
class_name DeploymentZone
extends RefCounted

const DEPTH := 60.0
const WIDTH := 120.0


# True if point lies in the zone for a side that starts at start_pos with the enemy at enemy_pos.
static func contains(point: Vector2, start_pos: Vector2, enemy_pos: Vector2) -> bool:
	var toward := enemy_pos - start_pos
	if toward.length() < 0.001:
		return false
	var rear := -toward.normalized()
	var side := Vector2(-rear.y, rear.x)
	var rel := point - start_pos
	var along := rel.dot(rear)
	var lateral := absf(rel.dot(side))
	return along >= 0.0 and along <= DEPTH and lateral <= WIDTH / 2.0


# Nearest point inside the zone: point is clamped along the rear direction and across the side.
static func clamp_to(point: Vector2, start_pos: Vector2, enemy_pos: Vector2) -> Vector2:
	var toward := enemy_pos - start_pos
	if toward.length() < 0.001:
		return point
	var rear := -toward.normalized()
	var side := Vector2(-rear.y, rear.x)
	var rel := point - start_pos
	var along := clampf(rel.dot(rear), 0.0, DEPTH)
	var lateral := clampf(rel.dot(side), -WIDTH / 2.0, WIDTH / 2.0)
	return start_pos + rear * along + side * lateral
