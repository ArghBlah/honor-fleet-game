# Honor Fleet: project notes

Single source for house rules, open decisions, unbuilt work, and playtest checks.
Replaces: AI_REVIEW_HANDOFF, BUILD_13_REVIEW, BUILD_14/17/19/20 checklists, INSTALL_BUILD_19/20,
CHANGES_PATCH_1, CHANGES_PHASE1, CONTROL_GROUPS_PLAN, UI_OVERHAUL_PLAN, REVISIT_NOTES,
README_PLAYTEST, docs/flight_and_planning.md.

Rule references (C5.13 etc.) are to the SITS 2.0 Core Rulebook.

## 1. Status

- Latest build: 29. `BUILD_LABEL` in playtest.gd reads 29.
- Scenario: Falcon + Apollo (player) vs Chanson (AI), 200 hexes apart.
- playtest.gd is ~3,600 lines. Extracted so far: combat/missile_controller, ship_motion,
  control_groups, firing_arcs; damage_resolver, hit_location_grid, ship_damage_state;
  replay/cycle_event_log; sensors/contact_manager; ui/* cards and strips.

### Build history since the notes were consolidated

- Build 23: replay crash fix; all rolls use 2d10- (A1.2); ECM table rows combined for odd salvo sizes
  (C5.125); weapon hits land on the mount facing the attacker (C6.412-413); magazine hits lose 2d10-
  missiles (C6.433); firing-arc tests run.
- Build 24: book damage model (C6.2); per-mount magazines; decoys (C5.124); wedge roll defense
  (C5.122, C5.141, C6.111); CIC hits count as fire control (C6.443).
- Build 25: planning panel shows how many hits should get through the sidewall; ship card shows
  structure left, sidewall values and wedge state; "state" shadowing warning fixed.
- Build 26: queued salvos reserve the tubes that will bear at the planned heading; tubes swap in if
  the ship turned; TUBES BEAR planning tile; clearer arc messages; fixed a missed T+4 launch.
- Build 27: Broadside button (plans the heading with the most tubes bearing); fire-when-ready holds
  queued salvos until tubes bear (linked salvos wait together); off-bore tube launch (house rule).
- Build 28: Broadside also cuts the drive. Ships coast at their current velocity (status COASTING)
  so formations stay together; moving the throttle resumes thrust.
- Build 29: maneuver orders on the time bar (Broadside, Turn to planned heading, Turn back, Coast,
  Resume thrust, Wedge port/stbd/level). Path preview follows queued maneuvers. Queuing a turn logs
  how long it takes and warns if it runs past T+10.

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
- Launcher cycle 4 s (decided: keep, even though it is faster than the book's rate).
- Each mount has its own magazine: launchers x salvo dots on that mount. If the ship data gives a
  total, it is spread across mounts in proportion. Only tubes that bear on the target can fire, and
  they draw from their own mount.
- Off-bore launch (option): tubes that do not bear also fire, as a separate salvo. Powered: +2 MQL
  (OFF_BORE_MQL_PENALTY). Ballistic: the missiles drift out along their tubes, then at activation
  turn on the target with MQL set by the range at that moment. Not in SITS; the book only lets
  launchers that bear fire (C1.21, C3.144).
- Wait until tubes bear (option, on by default): a due salvo order waits until enough ready tubes
  bear, then fires. At T+10 it fires with whatever bears. Linked orders wait for each other.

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
- Decoys: used automatically, one per salvo of 4 or more missiles, from the mount facing the salvo
  (either broadside for hits from ahead, astern or on the wedge).
- Crews default to Average (no grades in data).

Wedge roll (2D adaptation of C5.122 / C5.141 / C6.111)

- The book's wedge covers the top and bottom of the ship. A 2D map has no top or bottom, so the ship
  instead rolls to put its wedge over one broadside (Wedge menu: level / port / stbd).
- The roll takes time based on the ship's roll rating; the ship is uncovered while rolling.
- While up: beams on that side are fully blocked; missiles use the +12 ECM column and ignore ECM;
  no countermissiles toward that side; PD kills halved; missile hits go to the nearer end.
  That broadside cannot fire.
- AI rolls its wedge toward salvos of 6+ missiles inside 30 hexes.

Damage

- Damage follows the book model (C6.2) when a ship has a depth-capable hit table, a scale and a
  sidewall track. Otherwise it uses the old simple model.
- Hull hits at 0 hull cascade to SI. Ships are lost on SI, not hull, under the book model.
- Hammerhead (end) armor defaults to +1 if the data has none.
- Sidewall tracks come from the ship book (Falcon/Apollo -3,-1,1,3; Chanson -4,-2,1,3) unless the
  data has `hit_location.sidewall`.

Beams and AI

- Beam volleys every 2.5 s per ship, independent cooldowns. Beam range halved against fore/aft
  (no sidewall, C4.123). Lasers span 1, grasers span 3.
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

Rules

- Weapon hits land on the mount facing the attacker (C6.412). Done in build 23.
- Missile and beam damage share one resolver. Done in build 24.

## 4. Open: needs a rules or design decision

1. Coasting-missile detection: should ballistic salvos be visible at normal sensor range instead of 10
   hexes? The enemy-launch prompt still says "launch countermissiles" for undetected salvos.
1. PD one-box-per-missile may make PD too weak against big salvos. Tune after playtest.
1. Synchronized launch: should it become a linked salvo (C3.17: one salvo for ECM and active defense,
   needs comms + crew check), or stay separate salvos with a shared departure time?
1. Disabled-ship state (see 6 below for rulebook hooks).
1. Fight length: with the book model, destroyer missiles get through a fresh destroyer sidewall about
   42% of the time (size 4 vs scale 3, sidewall -4). Fights may be much longer. Decide after playtest.

## 5. Data to verify

- Hit table CSVs: the game assumes the top row is the starboard edge and rows are listed top to
  bottom as printed on the SSD. Check each ship's CSV against its SSD.
- SI track in ship JSON: every number is treated as an octagon (explosion check, C6.4213). If the
  SSD has plain boxes or C circles, the JSON needs a way to mark them, or ships explode too often.
- Decoy values per mount, and bow/stern armor values, against the ship book.

## 6. Not yet built

- Control groups: group badge on the ship card. (Double-tap focus appears built; verify.)
- Delete the old `_info_text` builder once the ship card is confirmed in play.
- Damage leaking around the sidewall (C6.113) and the SI core cascade (C circles, C6.4211).
- Escort sharing of CM/PD kills between Falcon and Apollo (C5.143).
- Time-on-target sync mode.
- Maneuver timeline: built in Build 29. Still to do: remove a single queued order (only "Clear
  queue" today); show maneuver markers in their own colour on the time bar; let a maneuver order
  carry into the next cycle instead of finishing late.
- Ship automation, after playtest: auto-defense wedge roll with an Aggressive / Balanced / Cautious
  posture (reuse the AI wedge logic), then full standing orders ("Engage X, Balanced").
- Godot warnings: integer division in ui/tube_grid.gd:39; "ready" shadowing in ui/ship_card.gd:123
  and ui/salvo_card.gd:141.
- Roadmap: fog of war for both sides; sensor buoys (passive, optional active pulse, hackable);
  active-search probes that can reveal the launcher; distance-based comms/order lag; disabled ships and
  boarding; damage control and repair assignments; crew fatigue/casualties; campaign layer
  (research unlocks, logistics, repairs, persistence).

## 7. Rulebook answers for "deliberately provisional" items

| Item | Rule | Summary |
| --- | --- | --- |
| 2d10- roll | A1.2 | Roll two d10, subtract low from high. 0-9, skewed low (0: 10%, 1: 18%, 2: 16% ... 9: 2%). Used for ECM, CM, PD columns, penetration, hull and magazine hit counts, crew grades. Built. |
| Penetration | C6.21 | Depth mod = damage - target scale + sidewall; add 2d10-. Result < 1 deflected. Natural 0 also destroys a sidewall box (or SI hit if none). Built. |
| Span | C6.33 | Laser head and laser 1; graser 3; energy torpedo and contact nuke 5. Built for lasers, grasers, laser heads. |
| Core armor | C6.24-25 | Crossing the core belt costs the SSD core armor value, on entry and exit; excess punches through and is lost. Built. |
| Sidewalls vs beams | C4.12 | Wedge facing = no damage; no sidewall = halve range (not for ETs). Built. |
| Hull hits | C6.422 | Roll 2d10- boxes. Out of hull, extra hits go to SI one box each. Wrench boxes are damage control parties. Built. |
| Magazine hits | C6.433 | Lose 2d10- salvo dots from that mount. No explosion rule; ships explode through SI octagon checks (C6.4213). Built. |
| Ship loss | C6.4211-4214 | SI track: C circles trigger core cascade; octagons need d10 >= number or explode; star = destroyed. Octagons and star built; C circles not. |
| Fire control | C6.432, C6.443 | Leftmost unchecked value adds to MQL and shifts active defense left. CIC hits all mounts. |
| Energy torpedo | C6.342 | No effect vs intact sidewalls; 3d10-low hits per launcher, each span 5, double depth. |
| Grav lance | C6.341 | Range 0 only; d10 per max-thrust box; each 3+ removes a sidewall box. |
| Crew grades | D1.1 | Rolled per ship (2d10- six times) rather than printed in the data. |
| Repairs | C7.1 | End-of-turn crew check per party; up to 2 per box; jury rigs fail after 10 turns; hull/SI/sails/hyper not repairable in combat. |

Disabled-ship hooks: bridge down to circles (C6.441) needs crew checks to maneuver or launch;
max thrust down to circles (C6.465) risks SI hits; no life support (C6.423) forces checks every 6 hours;
surrender scores full points (D2.224). A state machine built on these tracks fits better than a hull %.

## 8. Playtest checklist (nothing below has been confirmed in Godot)

Headless tests

- `godot --headless --path . -s res://scripts/tests/headless_tests.gd` → "N passed, 0 failed".
  If it fails to compile, the bug may be in the test file.

Damage (builds 24-25)

- Impact log names the side hit and shows penetrated / deflected counts.
- Ship card status line shows SI left and sidewall values; sidewall values rise as boxes burn.
- Ships die on SI; an "EXPLODED" status appears on some kills.
- Planning panel GET THROUGH tile drops when firing at a fresh broadside and rises against ends.

Wedge, decoys, magazines

- Wedge menu: dashed band while rolling, solid band when up. That broadside cannot fire.
- ECM log says "the wedge (+12)" for salvos on the wedge; CM launch toward the wedge is refused.
- Decoy log line appears for salvos of 4+; each mount runs out of decoys separately.
- When the tubes that bear are empty, the log says so even with missiles left in other mounts.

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
- Missile weapon hit removes a tube on the side facing the attacker.

Replay

- After one cycle, "Review last cycle" enables; banner reads AUTHORITATIVE STATE LOCKED.
- Scrub T+0..T+10: ships, missiles, PWR/A@/EXHAUSTED labels change. Prev/Next event works.
- Play/Pause at 0.25x and 4x. Planning, Queue, Resume, Commit disabled in replay.
- Effects (beams, ECM, PD, CM intercepts, activations, impacts) show about 1 s per event and repeat
  identically on re-scrub; CM resolves and salvo kills appear.
- Exit at T+3: live state is end-of-cycle, not T+3. Zoom/pan in replay does not change combat state.
- Second cycle: Review opens the newest cycle. Export JSON shows the current build label.
- Wedge orders and decoy use are logged as events, but replay may not redraw the wedge band; check it.

UI

- Ship card appears on ship click; magazine segments match the count; tube grid shows cooldown and
  reserved orders; clicks outside the card reach the map.
- Zoomed-in visuals: ship silhouettes, arrowhead salvos, cyan beams, violet ECM rings, gold PD tracers.

## 9. Review questions still open

1. Replay event schema that keeps random outcomes and trajectories immutable.
1. Shared sensor contacts vs comms lag when task-force ships are far apart.
1. Which combat code to move out of playtest.gd next so PD allocation, AI fire-time checks,
   exhausted-salvo impact and replay events can get headless tests.
