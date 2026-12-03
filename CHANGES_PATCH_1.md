# Patch 1: fixes from the Build 22.1 test log

Changed file: scripts/playtest.gd (only file touched). Diff: playtest_fixes.diff.

## Fixed

1. Log flood and status cost. The AI countermissile response retried every 0.05 s step during the 2 s launcher cooldown and logged each refusal (2,921 of 3,075 log lines). It now waits silently for the launchers, and logs once per salvo only if the magazine is too short. The per-frame status refresh that bypassed the 0.1 s throttle is removed, and the RegEx used for the message banner is compiled once.
2. Stale AI ballistic decision. Ballistic vs powered was chosen at cycle start and executed up to 8 s later. The fire-time range is now checked, and a salvo that would launch inside AI_BALLISTIC_MIN_RANGE goes powered.
3. Point defense over-commit. Each PD fire used every ready box, locking the whole array for 2 s to stop a couple of missiles. Now one box is committed per incoming missile (HOUSE), and spare boxes stay ready.
4. Drive-exhausted salvos never impacted. They now resolve on contact with their target, and are dropped once they drift more than 2 x START_RANGE away.
5. Replay gaps. countermissile_resolve and salvo_destroyed events are now recorded, so interceptions appear in the replay.
6. Replay build label. The export now uses one BUILD_LABEL constant (22.1) instead of a hard-coded "17.2".
7. Detection message. "not detected yet (sensor range 120)" now reports the range that actually applies (10 hexes for coasting missiles).

## Not changed (need a rules or design decision)

- Coasting missiles are detected only within 10 hexes, which uses PASSIVE_BALLISTIC_MISSILE_RANGE, a constant commented as applying to probe salvos. Decide whether ballistic salvos should be visible at sensor range. The enemy-launch pause prompt still says "launch countermissiles" even when the salvo is not detected.
- Weapon hits destroy the first surviving tube rather than the tube matching the hit location. Needs the launcher-to-mount mapping.
- Missile and beam damage use two separate pipelines (DamageResolver.apply_hits and _beam_hit). Should be merged.
- PD kill power drops when fewer boxes fire. The one-box-per-missile rule may need tuning so PD still stops enough missiles.

## Not yet verified

Nothing here has been run in Godot. Test with the Build 20 checklist plus: a point-defense salvo against a larger salvo, an AI salvo planned at range 40 to 90 that fires at range under 35, and a salvo whose drive runs out before impact.
