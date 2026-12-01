class_name DamageResolver
extends RefCounted

const ShipDamageStateType = preload("res://scripts/ship_damage_state.gd")

static func ensure_state(ship: Dictionary):
    if not ship.has("damage_state") or ship["damage_state"] == null:
        ship["damage_state"] = ShipDamageStateType.new()
    return ship["damage_state"]

static func apply_hits(ship: Dictionary, hit_count: int, missile_size: int, rng: RandomNumberGenerator) -> Dictionary:
    var state: ShipDamageState = ensure_state(ship)
    var grid = ship.get("hit_grid")
    var per_hit := maxi(1, ceili(float(missile_size) / 4.0))
    var result := {
        "hits": hit_count,
        "hull_damage": 0,
        "core_hits": 0,
        "weapon_hits": 0,
        "magazine_hits": 0,
        "locations": PackedStringArray(),
    }
    for _index in range(hit_count):
        var rolled := {"roll": 0, "code": "hull"}
        if grid != null and grid.has_method("roll_location"):
            rolled = grid.roll_location(rng)
        var code := str(rolled["code"])
        var damage := per_hit * (2 if code in ShipDamageStateType.CORE_CODES else 1)
        state.record_hit(code, int(rolled["roll"]), damage)
        result["hull_damage"] += damage
        result["locations"].append(code)
        if code in ShipDamageStateType.CORE_CODES:
            result["core_hits"] += 1
        elif code in ShipDamageStateType.WEAPON_CODES:
            result["weapon_hits"] += 1
            ship["launchers_lost"] = int(ship.get("launchers_lost", 0)) + 1
        elif code == "mag":
            result["magazine_hits"] += 1
            ship["magazine"] = maxi(0, int(ship.get("magazine", 0)) - 4)
    ship["hull"] = int(ship.get("hull", 0)) - int(result["hull_damage"])
    return result
