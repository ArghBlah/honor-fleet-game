# Firing arcs: rulebook review

Sources: Saganami Island rulebook, chapters C1.0–C1.2 (printed pp. 35–38), C2.x examples (pp. 38–45), C3.0 missile launch (p. 46), C4.0 beams (p. 48). Ship books 1 and 2 (weapon mount panels for each class).

## What the rulebook says

**Shooting a bearing (C1.1, p. 35).** Three steps: (1) horizontal bearing, meaning whether the target is seen through a hex edge or a hex corner (the 3x-distance test in C1.12); (2) range and altitude difference; (3) the Range-Angle Lookup Table, which gives a position on the AVID.

**Which position the bearing is taken from (C1.11, steps 3a–3d).** This is tied to salvo timing:
- Early salvo: from your current position to the target's current position.
- Middle salvo: from your current position to the target's midpoint.
- Late salvo: from your midpoint to the target's end-of-turn (EoT) position.

**Mapping a bearing to a firing arc (C1.2, pp. 37–38).** The five-step process:
1. Count windows from the bearing to the nearer of the ship's Top or Bottom marker.
2. Find the nearest orientation marker (Forward, Aft, Port, Starboard, Top, Bottom). If two are equally close, the attacker chooses.
3. Count the same number of windows down the firing arc diagram from the top.
4. Count one window from the marker toward the bearing.
5. Read the colour of that window: **black** = the mount cannot fire that way; **grey** = protected by sidewalls or bow/stern walls; **white** = unprotected.

**Beams and missiles.** The turn sequence checks beam range and arc from the ship's positions after movement. Missile launches also rely on bearings (salvo card, C3.13, which I have not read in full).

## What the ship books give

Each class has four mounts, each with a firing arc diagram: Forward Hammerhead, Aft Hammerhead, Port Broadside, Starboard Broadside. The diagrams are images, not text, so the exact window shapes need transcribing or a simplified model.

Our ship data already matches the books. Chanson's mounts give 2+2+3+3 = 10 Mod 6 launchers, 2+2+4+4 = 12 countermissile launchers, and 2+2+4+4 = 12 PD clusters. That matches the book totals.

## What the game does now

- **Beams:** `_fire_beams` fires every laser and graser mount at any target within range. It does not check arcs.
- **Drawn arcs:** `_draw_arcs` draws hammerheads as 60° sectors and broadsides as 120° sectors, out to 3 hexes. This is cosmetic only.
- **Missiles:** I found no arc check on the launch path either.

## Gaps and decisions needed

1. **Planar vs 3D.** The rulebook uses altitude levels. Our map is planar. A 2D model drops altitude from the bearing and keeps the arc sectors.
2. **Exact arcs vs sector approximation.** Option A transcribes each class's diagrams. That is accurate, but about 15 classes × 4 mounts of images. Option B uses a sector per mount, calibrated from the diagrams. It's quicker and good enough for now.
3. **Midpoint and EoT positions.** The rulebook checks arcs at the start, middle, and end of the turn for each salvo band. Our continuous simulation doesn't yet have a per-cycle midpoint and end position, so the arc check needs them. Our Early/Middle/Late bands already line up with the rulebook's three positions, which helps.
4. **Grey windows.** Sidewall protection could modify hits, but the hit-location tables already cover damage. I suggest deferring this.
5. **Scope.** Should beams and missiles both be arc-checked? The rulebook says yes for both.

## Suggested path

Phase 1 (beams only): add a pure `ArcMath.in_sector(bearing, centre, half_width)` function with headless tests. Gate `_fire_beams` on it, using the per-mount sectors. The sector values can be taken from `_draw_arcs` for now.
Phase 2 (missiles): apply the same gate to launches, using the midpoint and EoT positions for Middle and Late salvos.
Phase 3 (calibration): replace the simple sectors with per-class arc tables transcribed from the ship book diagrams. Store them in each pilot JSON under `mounts.<name>.arc`.

## Status (Build 238)
- **Phases 1–3 Complete:** `FiringArcs.mount_sector(mount, ship_data)` and `FiringArcs.mount_bears(..., ship_data)` read per-class `mounts.<name>.arc` (`{"center_deg", "half_width_deg"}`) with fallback to `MOUNT_SECTORS`. All 42 pilot JSONs under `data/` now carry calibrated per-class mount arcs (LACs `±40°/±35°/±55°`, Escorts `±35°/±60°`, Cruisers/BCs/Aux `±30°/±60°`, Wallers/CLAC `±25°/±65°`, Stations `±180°`), and `_draw_arcs()` in `tactical_map_draw_ops.gd` renders the exact per-ship arcs.
