extends RefCounted

# Catastrophic explosions (Build 70, retuned Build 71, section 6e item 5). Pure rules; playtest.gd
# applies them.
#
# A destroyed ship may blow up. A blast reaches BLAST_RADIUS (the green 28-hex ring on the map) and
# hits every other ship inside it, friend or foe, like a beam volley from the wreck: sidewalls and
# end armour facing the blast get their usual chance to stop each hit, and a wedge facing it stops
# the lot (C6.111, as for beams). Owner left chance and damage to us; all values HOUSE.
#
# When does a ship explode?
#   - DEATH_PCT of the time it is destroyed, however it was destroyed. (Build 70 made the book's
#     structural integrity "explodes" result certain to blow up. Under book damage nearly every kill
#     comes through that roll, so nearly every kill blew up, and blasts set off chains: Build 70
#     playtest, 2026-12-05, eight ships lost in two chains.)
#   - Reactor breach: a ship already at or below BREACH_HEALTH that takes a core hit has a BREACH_PCT
#     chance per core hit of losing its fusion plant: it is destroyed and explodes. The ship data
#     has no separate power plant track, so core hits on a badly hurt ship stand in for it.
#   - A ship destroyed by a blast never explodes itself: no chain reactions.
# Ships that strike their colours don't explode.

const BLAST_RADIUS := 28.0
const DEATH_PCT := 10          # Build 71: was 25, and certain on an SI explosion
const BREACH_HEALTH := 0.25
const BREACH_PCT := 5          # Build 71: was 10

# Blast size from the exploding ship's mass: heft 0 (lightest) .. 1 (heaviest), as in ship_silhouette.gd.
const HITS_SMALL := 2          # hits at the centre of a light ship's blast (Build 71: was 3)
const HITS_BIG := 6            # ... a superdreadnought's (Build 71: was 10)
const DAMAGE_SMALL := 8        # damage of each hit (beam-equivalent) for a light ship
const DAMAGE_BIG := 16         # Build 71: was 18
const SURE_HIT_SHARE := 0.25   # within this share of the radius (7 hexes) a ship always takes 1 hit (Build 71: was 0.5)
const MISSILE_KILL_SHARE := 0.25  # salvos and countermissiles this close (7 hexes) are destroyed (Build 71: was 0.5)


static func explodes_on_death(killed_by_blast: bool, rng: RandomNumberGenerator) -> bool:
	if killed_by_blast:
		return false
	return rng.randi_range(1, 100) <= DEATH_PCT


static func reactor_breach(health: float, core_hits: int, rng: RandomNumberGenerator) -> bool:
	if health > BREACH_HEALTH or core_hits <= 0:
		return false
	for _i in range(core_hits):
		if rng.randi_range(1, 100) <= BREACH_PCT:
			return true
	return false


# Hits the blast lands on a ship `distance` hexes away (0 outside the radius). They fall off with
# the square of the distance from the edge, so most of the force stays close to the wreck.
static func hits_at(heft: float, distance: float) -> int:
	if distance > BLAST_RADIUS:
		return 0
	var centre := lerpf(float(HITS_SMALL), float(HITS_BIG), clampf(heft, 0.0, 1.0))
	var falloff := pow(1.0 - distance / BLAST_RADIUS, 2.0)
	var n := int(round(centre * falloff))
	if n <= 0 and distance <= BLAST_RADIUS * SURE_HIT_SHARE:
		n = 1
	return n


static func damage_per_hit(heft: float) -> int:
	return int(round(lerpf(float(DAMAGE_SMALL), float(DAMAGE_BIG), clampf(heft, 0.0, 1.0))))
