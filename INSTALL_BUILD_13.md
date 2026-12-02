# Honor Fleet Playtest Build 13

## Install

Replace `scripts/playtest.gd` with the supplied `playtest.gd`.

This package does not replace the existing Build 7 support modules:

- `scripts/hit_location_grid.gd`
- `scripts/ship_damage_state.gd`
- `scripts/damage_resolver.gd`

## Stabilization changes

- Queued countermissile orders now remember and use the selected firing ship.
- Friendly sensor detection is shared between Falcon and Apollo instead of depending on the currently selected ship.
- Queued missile orders reserve ammunition as well as tubes.
- Orders at T+10 use an epsilon and receive a final deterministic queue pass before cycle completion.
- Countermissile launchers receive a 2-second cycle and kills are capped by the number of countermissiles launched.
- Falcon and Apollo both participate in beam combat.
- Chanson selects the nearest living friendly beam target in range.
- Beam cooldown is tracked per ship rather than globally.
- AI keeps a target until that target is destroyed.
- Weapon hits destroy a specific stable tube ID instead of only trimming an aggregate count.
- Status UI refreshes every 0.1 real seconds during execution.
- Salvo quantity is limited by tubes available at the selected time and unreserved ammunition.
- Sync UI is explicitly labeled `SYNC LAUNCH`, distinguishing departure synchronization from future synchronized impact.

## Still provisional

Missile firing arcs, penetration depth, weapon span, core armor, sidewall rules, magazine critical effects, roll/altitude combat effects, and special energy-weapon rules require authoritative rules/data and were not invented in this build.
