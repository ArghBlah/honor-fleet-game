# Honor Fleet Game: AI Review Handoff

## Purpose

This document gives another AI or developer enough context to review the current Godot prototype, challenge the architecture and rules assumptions, and recommend next steps. The active script is `scripts/playtest.gd` and identifies itself as Playtest Build 13.

## Current prototype

- Engine: Godot 4.x, GDScript.
- Tactical presentation: 2D plane representing Honorverse-style Newtonian space combat.
- Planning cadence: 10 game-second cycles.
- Ships in the current scenario: friendly Falcon and Apollo versus hostile Chanson.
- Continuous position, velocity, heading, thrust, and speed-dependent turning.
- Missile salvos persist in real time across cycles and lead moving targets.
- Falcon and Apollo can be selected independently.
- Cmd/Ctrl/Shift-click adds friendly ships to a synchronized launch group.
- Synchronized launch means common departure time, not common impact time.
- Ship-specific JSON data and CSV hit-location grids drive the current scenario.

## Implemented combat systems

### Missile launching

- Stable ship IDs and tube IDs.
- Four-second launcher cycle.
- Tube reservations are schedule-aware within the planning cycle.
- Queued orders reserve both tubes and ammunition.
- Explicit magazine totals take precedence over derived totals when supplied.
- Launches report remaining magazine count.
- Falcon and Apollo can queue synchronized departures.

### Missile defenses

- Countermissiles exist as moving objects and intercept salvos in flight.
- Countermissile launcher cycle: 2 game seconds in Build 13.
- CM kills come from the array's probable kills (rulebook C5.13), not from the number launched. The player commits a share of the array (10-100%) to each salvo; a full array uses 20 countermissiles (house rule). The array's probable kills are reduced by lost CM boxes and adjusted for the ATO grade (D1.143). Crew grades are not in the data, so ships default to Average.
- ECM has a one-second terminal-processing window.
- Point-defense boxes have individual two-second cooldowns.
- ECM and PD can be saturated by closely timed salvos.
- PD and ECM component damage reduces later capability.

### Damage

- Surviving missiles roll on ship-specific 2d10 hit-location tables.
- Persistent component hit counts are tracked.
- Current provisional missile hull damage is simple and is not the final rules model.
- Core hits currently double provisional hull damage.
- Fire-control hits worsen later missile MQL.
- Forward/aft impeller damage reduces acceleration.
- Pivot damage reduces turn authority.
- PD, ECM, CM, weapon, and magazine locations have partial effects.
- Weapon hits now destroy a specific stable tube ID.
- Beam damage also records component damage.

### Beam combat

- Build 13 gives each ship an independent beam cooldown.
- Both friendly ships can fire beams.
- Chanson selects the nearest living in-range friendly beam target.

### Sensors

- Current tactical sensor range is fixed and simplified.
- Friendly detection is shared between Falcon and Apollo.
- Full fog of war is not implemented.

## UI implemented

- Click a ship for a status report.
- Status includes hull, movement performance, system hits, magazine, queued launch orders, individual tube readiness, ECM state, PD readiness, CM readiness, armament, and crew counts found in source data.
- Launch-group members receive gold rings and a dotted `SYNC LAUNCH` line.
- Fullscreen bottom-panel reservation was increased for 1920x1080 clipping.
- Status refresh is throttled to 0.1 real seconds during execution.

## Bugs fixed during development

- Duplicate countermissile resolution at impact.
- ECM and PD getting unlimited fresh resolution for every closely spaced salvo.
- Absolute game clock not advancing, which caused permanent cooldowns.
- macOS Command-click not being recognized for launch-group selection.
- Launcher reservations preventing valid later volleys.
- Queued CM orders always firing from Falcon.
- Detection changing when the player selected a different friendly ship.
- Orders at exactly T+10 being vulnerable to floating-point boundary behavior.
- Apollo being omitted from beam combat.
- Shared global beam timer across ships.
- Planning queue accepting more ammunition than remained.

## User roadmap and design intentions

### Tactical missiles and timing

- Explicit Early, Middle, and Late launch controls.
- Ballistic early-launch option: missiles coast in real time without consuming powered-flight endurance until they acquire a target.
- Ballistic launch origin can be inferred by the enemy, creating a detection/intelligence risk.
- Future synchronized time-on-target mode in addition to synchronized departure.
- Firing arcs must eventually constrain mount usage.

### Command, communications, and sensors

- Distance-based communications and order lag for ships, missiles, probes, and remote assets.
- Sensor-based fog of war applies to both player and AI.
- Ships outside friendly ship/buoy sensor coverage must not be shown.
- Passive long-range sensor buoys controlled only by their owning force.
- Optional active pulses from buoys, trading concealment for detection.
- Deployable active-search probes; their ballistic track may reveal the launching force.
- Hacking/capture of sensor buoys.

### Strategic campaign and research

- Strategic research and technology unlocks.
- Example: Haven gravity-pulse real-time communication using pre-deployed stealth sensor buoys.
- Broader campaign systems will eventually include fleet organization, strategic movement, logistics, repairs, and persistence.

### Boarding and disabled ships

- Formal disabled-ship state and rules.
- Boarding actions against disabled ships and stations.
- Disabled is distinct from destroyed and should affect sensors, communications, propulsion, weapons, life support, surrender, capture, and salvage.

### Ship systems UI

- Clickable detailed ship view.
- Tube-by-tube queued fire time and cooldown.
- Defensive and offensive system cooldown/readiness.
- Damage state and repair assignments.
- Future crew readiness, fatigue, casualties, department readiness, and damage-control teams.

### Replay-only pause and rewind

- After Commit, players should be able to pause and scrub backward to inspect events.
- Rewind must never mutate authoritative state, undo committed turns, reroll randomness, change orders, or branch from an earlier point.
- Recommended architecture: immutable start snapshot, authoritative end snapshot, deterministic event list, and a presentation-only replay cursor.
- Save games should store authoritative state, not the current replay cursor.

## Architecture concern

`playtest.gd` is now roughly 1,850 lines and combines UI construction, movement, planning, rendering, missiles, defenses, damage, AI, and status reporting. Recommended extraction order:

1. `scripts/combat/weapon_scheduler.gd`
2. `scripts/combat/missile_resolver.gd`
3. `scripts/combat/defense_controller.gd`
4. `scripts/ui/ship_status_panel.gd`
5. `scripts/replay/cycle_event_log.gd`

Do the event log before interactive rewind. Stable IDs already exist for ships, missile tubes, PD boxes, orders, and salvos.

## Rules that remain deliberately provisional

Do not invent these without source rules or an explicit house-rule decision:

- Penetration depth
- Weapon span across adjacent hit boxes
- Core-armor breach
- Sidewall reduction
- Roll and altitude effects
- Energy torpedoes
- Grav lance
- Magazine critical/explosion rules
- Detailed firing arcs by mount
- Array share and the 20-countermissile full-array consumption (house rules)
- The 2d10- roll on the active defense table (approximated with a single d10 in code)

## Questions for the reviewing AI

1. Are the four-second missile-tube cycle, two-second CM cycle, one-second ECM window, and two-second PD cycle internally coherent for this 10-second planning model?
2. (Resolved from the rulebook, C5.13) CM kills are looked up on the active defense table using the array's probable kills. The review question is now whether the array-share house rule is the right player control.
3. What event schema best supports immutable replay while preserving random outcomes and object trajectories?
4. How should launcher IDs map to mount arcs and magazines without breaking existing ship JSON?
5. What is the cleanest migration path from one monolithic Control script to testable combat services?
6. Which deterministic tests should be written first for queue timing, saturation, magazine accounting, damage, and replay?
7. How should shared sensor contact and future communications lag interact when task-force ships are widely separated?
8. What disabled-ship threshold works best: hull percentage, critical-system combination, morale/surrender, or a rules-defined state machine?

## Recommended next milestone

1. Run Build 13 and clear any parser/runtime errors.
2. Add deterministic automated tests or a headless combat harness.
3. Introduce `cycle_event_log.gd` and record launches, cooldown changes, interceptions, damage, and destruction.
4. Extract the ship-status panel.
5. Add replay-only forward playback from immutable events, then add scrubbing.
6. Add named Early/Middle/Late timing and synchronized impact.
7. Implement firing arcs once launcher-to-mount mapping is authoritative.
