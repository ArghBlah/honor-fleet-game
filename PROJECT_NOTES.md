# Honor Fleet: project notes

Single source for house rules, open decisions, unbuilt work, and playtest checks.
Replaces: AI_REVIEW_HANDOFF, BUILD_13_REVIEW, BUILD_14/17/19/20 checklists, INSTALL_BUILD_19/20,
CHANGES_PATCH_1, CHANGES_PHASE1, CONTROL_GROUPS_PLAN, UI_OVERHAUL_PLAN, REVISIT_NOTES,
README_PLAYTEST, docs/flight_and_planning.md.

Rule references (C5.13 etc.) are to the SITS 2.0 Core Rulebook.

## 1. Status

- Latest commit: Build 23 patch 27. `BUILD_LABEL` and the header comment in playtest.gd still say 22.1. Update both.
- Scenario: Falcon + Apollo (player) vs Chanson (AI), 200 hexes apart.
- playtest.gd is ~3,300 lines. Extracted so far: combat/missile_controller, ship_motion,
  control_groups; replay/cycle_event_log; sensors/contact_manager; ui/* cards and strips.

## 2. House rules in effect (not in the book)

Movement and timing
- Planning cycle 10 game seconds; sim step 0.05 s.
- Turn rate 8 deg/s at a standstill, halved at 2 hexes/s.
- Max acceleration = top max-thrust value x 0.05 hex/s²; max speed = top value x 0.5 hex/s
  (from build 6 notes; verify against ship_motion.gd).

Missiles
- Missile speed 6 hexes/s; ballistic ejection 3 hexes/s relative to the ship. Missiles inherit ship velocity
  and lead the target.
- Powered endurance = 20 + missile size x 2.5 seconds. Coasting uses none. At zero the salvo logs
  `missile_drive_exhausted`, goes ballistic, never reactivates, and can still hit on contact; it is dropped
  beyond 2 x START_RANGE.
- Long-range MQL: +1 per 8 hexes beyond 28 (book bands stop at 28). Launch range sets MQL.
- Launcher cycle 4 s.

Probes and sensors
- Probe salvo: only launches at a target inside 120 hexes. Each landed probe gives +1 intel (max 2);
  each level is -1 MQL on later salvos against that target.
- Active sensor 120 hexes; passive vs ships 140; coasting missiles detected only inside 10
  (constant comment wrongly says it is for probes).

Defenses
- CM: speed 10 hexes/s, engage at 0.8 hexes, 2 s cycle. Kills come from the array's probable kills on
  the Active Defense Table (C5.13), reduced by lost CM boxes and adjusted for ATO grade (D1.143).
  Player commits 10-100% of the array per salvo; a full array uses 20 CMs.
- ECM: 1 s terminal window. PD: 2 s per box; one box committed per incoming missile.
- Crews default to Average (no grades in data).

Beams and AI
- Beam volleys every 2.5 s per ship, independent cooldowns.
- AI fires at T+0/4/8; goes powered if fire-time range < 35; all AI salvos in a cycle activate together
  after 12 s; answers each salvo with 50% of its CM array; beams the nearest in-range target.

## 3. Decisions already made

Control groups
- Groups replace the old ctrl-click launch group and drive throttle + synchronized launch.
- Box select never includes the AI ship. Groups last the battle; New game clears them.

UI
- Target 1920x1080 only; stretch mode canvas_items. No text-only mode; numbers sit beside meters.
- Style: Vectrex-like thin luminous strokes on navy-charcoal; bone-white text, phosphor cyan friendly,
  amber warning, red-orange hostile, grey inactive. Every colour also has a shape or label.
- Glow = wide low-alpha stroke under the sharp stroke (scene bloom untested on Compatibility renderer).
- Fonts: open-licensed (Share Tech Mono, Rajdhani, IBM Plex Sans Condensed), tabular numerals,
  body text >= 18 px.

## 4. Open: needs a rules or design decision

1. Coasting-missile detection: should ballistic salvos be visible at normal sensor range instead of 10
   hexes? The enemy-launch prompt still says "launch countermissiles" for undetected salvos.
2. Weapon hits destroy the first surviving tube, not the tube at the hit location. C6.412 gives the rule:
   the hit lands on the mount that could fire back toward that side. Needs launcher-to-mount data.
3. Missile and beam damage use separate pipelines (DamageResolver.apply_hits vs _beam_hit). Merge.
4. PD one-box-per-missile may make PD too weak against big salvos. Tune after playtest.
5. Launcher cycle: 4 s is far faster than the book's scaled-down salvo rate (C3 designer's note) and even
   the novel's 11 s Fearless cycle. Confirm this is intended, since magazines empty fast.
6. Synchronized launch: should it become a linked salvo (C3.17: one salvo for ECM and active defense,
   needs comms + crew check), or stay separate salvos with a shared departure time?
7. Disabled-ship state (see 6 below for rulebook hooks).

(Items 1-4 are from Patch 1 notes; verify they are still open.)

## 5. Not yet built

- Control groups: group badge on the ship card. (Double-tap focus appears built; verify.)
- Delete the old `_info_text` builder once the ship card is confirmed in play.
- Decoys (C5.124): data exists on SSDs, not used in game.
- Wedge/roll defense (C5.122, C5.141, C6.111): +12 ECM column, no CMs, half PD.
- Escort sharing of CM/PD kills between Falcon and Apollo (C5.143).
- Firing arcs by mount (C1.2). Time-on-target sync mode.
- Roadmap: fog of war for both sides; sensor buoys (passive, optional active pulse, hackable);
  active-search probes that can reveal the launcher; distance-based comms/order lag; disabled ships and
  boarding; damage control and repair assignments; crew fatigue/casualties; campaign layer
  (research unlocks, logistics, repairs, persistence).

## 6. Rulebook answers for "deliberately provisional" items

| Item | Rule | Summary |
|---|---|---|
| 2d10- roll | A1.2 | Roll two d10, subtract low from high. 0-9, skewed low (0: 10%, 1: 18%, 2: 16% ... 9: 2%). Used for ECM, CM, PD columns, penetration, hull and magazine hit counts, crew grades. Replaces the single d10. |
| Penetration | C6.21 | Depth mod = damage - target scale + sidewall; add 2d10-. Result < 1 deflected. Natural 0 also destroys a sidewall box (or SI hit if none). |
| Span | C6.33 | Laser head and laser 1; graser 3; energy torpedo and contact nuke 5. |
| Core armor | C6.24-25 | Crossing the core belt costs the SSD core armor value, on entry and exit; excess punches through and is lost. |
| Sidewalls vs beams | C4.12 | Wedge facing = no damage; no sidewall = halve range (not for ETs). |
| Hull hits | C6.422 | Roll 2d10- boxes. Out of hull, extra hits go to SI one box each. Wrench boxes are damage control parties. |
| Magazine hits | C6.433 | Lose 2d10- salvo dots from that mount. No explosion rule; ships explode through SI octagon checks (C6.4213). |
| Ship loss | C6.4211-4214 | SI track: C circles trigger core cascade; octagons need d10 >= number or explode; star = destroyed. |
| Fire control | C6.432, C6.443 | Leftmost unchecked value adds to MQL and shifts active defense left. CIC hits all mounts. |
| Energy torpedo | C6.342 | No effect vs intact sidewalls; 3d10-low hits per launcher, each span 5, double depth. |
| Grav lance | C6.341 | Range 0 only; d10 per max-thrust box; each 3+ removes a sidewall box. |
| Crew grades | D1.1 | Rolled per ship (2d10- six times) rather than printed in the data. |
| Repairs | C7.1 | End-of-turn crew check per party; up to 2 per box; jury rigs fail after 10 turns; hull/SI/sails/hyper not repairable in combat. |

Disabled-ship hooks: bridge down to circles (C6.441) needs crew checks to maneuver or launch;
max thrust down to circles (C6.465) risks SI hits; no life support (C6.423) forces checks every 6 hours;
surrender scores full points (D2.224). A state machine built on these tracks fits better than a hull %.

## 7. Playtest checklist (nothing below has been confirmed in Godot)

Headless tests
- `godot --headless --path . -s res://scripts/tests/headless_tests.gd` → "N passed, 0 failed".
  If it fails to compile, the bug may be in the test file.

Countermissiles and detection
- Two CM orders < 2 s apart from one ship: second rejected at planning.
- CM orders beyond magazine: excess rejected.
- AI CM attempt while cooling: retries after cooldown, logs once, no log flood.
- Enemy salvo beyond 120 hexes is not drawn or listed until detected; message shows the range that applies.

Missiles
- Direct salvo: endurance counts down only while powered. Ballistic: full while coasting.
- Target beyond powered reach: exhaustion logged, salvo goes ballistic, never reactivates,
  AI does not waste CMs on it, and it still impacts on contact.
- Short-range intercept still impacts before exhaustion.
- AI salvo planned at range 40-90 that fires under 35 goes powered.

Defense and damage
- PD vs a larger salvo: spare boxes stay ready.
- Missile weapon hit removes a specific tube on the card.

Replay
- After one cycle, "Review last cycle" enables; banner reads AUTHORITATIVE STATE LOCKED.
- Scrub T+0..T+10: ships, missiles, PWR/A@/EXHAUSTED labels change. Prev/Next event works.
- Play/Pause at 0.25x and 4x. Planning, Queue, Resume, Commit disabled in replay.
- Effects (beams, ECM, PD, CM intercepts, activations, impacts) show about 1 s per event and repeat
  identically on re-scrub; CM resolves and salvo kills appear.
- Exit at T+3: live state is end-of-cycle, not T+3. Zoom/pan in replay does not change combat state.
- Second cycle: Review opens the newest cycle. Export JSON shows the current build label.

UI
- Ship card appears on ship click; magazine segments match the count; tube grid shows cooldown and
  reserved orders; clicks outside the card reach the map.
- Zoomed-in visuals: ship silhouettes, arrowhead salvos, cyan beams, violet ECM rings, gold PD tracers.

## 8. Review questions still open

1. Replay event schema that keeps random outcomes and trajectories immutable.
2. Launcher ID to mount/arc/magazine mapping without breaking ship JSON (see C6.412).
3. Shared sensor contacts vs comms lag when task-force ships are far apart.
4. Which combat code to move out of playtest.gd next so PD allocation, AI fire-time checks,
   exhausted-salvo impact and replay events can get headless tests.