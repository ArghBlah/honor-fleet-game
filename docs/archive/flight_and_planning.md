> **Historical Archive Note:** This file documents early **Playtest Build 6** design notes. All items listed under "Simplifications still in place" and "Next after this" (C6 hit-location damage, per-mount Early/Middle/Late launch timing, firing arcs, full AI planning, continuous defense resolution) have since been implemented (light speed is also now `24 hex/s` per Build 231, and fast-pass speed cap was raised `2.3x` in Build 226). See `GEMINI_HANDOFF.md` and `docs/MASTER_ROADMAP.md` for current **Build 295** status.

# Flight, planning, and long-range salvos (playtest build 6)

Decisions recorded here so we can tune them later. Items marked HOUSE are not in the book.

## Flight model
- Ships have inertia. Velocity persists until thrust changes it. Thrust acts along the facing, so reversing course means turning around first.
- HOUSE: maximum acceleration is the top value of the ship's max-thrust track times 0.05 hexes per second squared. Maximum speed is the top value times 0.5 hexes per second.
- HOUSE: turn rate falls as speed rises: 8 degrees per second at a standstill, halved at 2 hexes per second. Changing course at speed takes longer, as you wanted.

## Missiles
- HOUSE: missiles fly at 4 hexes per second, about 2.5 times the fastest ship. They inherit the launching ship's velocity.
- Missiles aim where the target will be on arrival (a lead intercept).
- At 100 hexes a salvo arrives after about 25 game seconds, inside your 20 to 40 second target.

## Long-range MQL (HOUSE)
- The book's range bands stop at 28 hexes. Beyond that, MQL worsens by 1 for every 8 hexes beyond 28.
- Launch range sets the MQL. A long-range shot is inaccurate, so launch range is a real decision.

## Planning
- Each planning cycle covers 10 game seconds. Ships and missiles only move during a cycle. You can plan between cycles.
- The heading wheel shows 12 headings in 30 degree steps. Your current facing is a blue line. Your planned facing is yellow.
- Thrust is a slider from 0 to 100 percent. Launchers are a count you choose for each salvo.
- Salvos in flight carry over between cycles.

## Probes and intelligence (HOUSE)
- A probe salvo is a normal salvo flagged as a probe. It only launches if the target is inside sensor range (120 hexes).
- When a probe lands, the shooter gains one intel level (up to 2). Each level lowers the MQL of later salvos against that target by 1.
- Probe results are logged: how many missiles the enemy's ECM, countermissiles, and point defense stopped.

## Countermissiles
- Each ship carries a countermissile magazine, taken from the spec where it's listed.
- You select an incoming salvo by clicking its dot, then launch a chosen number of countermissiles at it.
- Countermissiles fly at 10 hexes per second. On reaching the salvo, they remove missiles using the active defense table, with each countermissile counted as one probable kill.
- The AI answers each salvo that comes within 40 hexes with half its missiles, once per salvo.

## Simplifications still in place
- Magazine is one total of missiles (launchers times magazine dots, summed across mounts). It's not tracked per mount.
- Defenses (ECM, countermissiles, point defense) are applied at impact, not during the approach.
- Damage is still a placeholder. The rulebook's damage tables (C6) are next.
- Every mount fires as one group. Firing arcs and Early and Middle salvo timings are not modeled yet.
- The 2d10- roll is approximated with a single d10 for countermissile and point defense.

## Next after this
1. Damage allocation from the hit location grids (C6).
2. Launch timing per mount (Early, Middle, Late) and firing arcs.
3. A proper AI that plans its own cycles.
