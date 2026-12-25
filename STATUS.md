# Honor of the Fleet — Live Status Scoreboard

> **Single Source of Truth:** Every new Gemini or Antigravity chat reads **`AGENTS.md` + `STATUS.md`** first and updates **`STATUS.md` + `PROJECT_NOTES.md`** at the end of every build. Never duplicate backlog/status across other docs.

- **Live Build:** 329
- **Last Feature Commit:** Build 329 (`main` → `ssh-origin/main`)
- **Installed Assets:** `74/74` portraits · `19/19` hero plates · `52/52` ship sprites (100% faction × tier coverage; `52/52` hi-res `1024px`) · `4/4` intro paintings · `48` VHF CIC radio clips
- **Code Audit Status (168 files):** **0 Critical Bugs · 0 High Bugs · 0 High Perf · 0 Remaining Medium Perf · 0 Open Audit Findings** (Passes #1–#4 complete across Builds 309, 310, 315, 327)
- **Automated Gatekeeper:** `python3 tools/check_build.py` (checks build sync, LF/tabs, clean staging, Godot `--check-only`)

---

## In-Progress Handoff

- **Current Build & Commit:** **Build 329**, working over Build 328 (`e9a8c81`) (untouched `M data/rmn/daedalus_pilot.json` and `M docs/HONORVERSE_LORE_BIBLE.md` — never commit or revert either).
- **Verified / Half-Done:**
  - **Build 329 — Orrery Label De-Collision, 4 Forward Tie-In Mechanics, Legacy Test Suite Repair & Doc Sync:** Implemented and verified via `check_build.py`, `headless_tests.gd` (all checks green), and Metal 4.0 GPU Orrery/Tactical audit shots.
  - **Build 328 (`e9a8c81`) — Tactical Station & Shipyard Zoom Scaling + Ship-to-Station Scale Rebalance:** Verified on Metal 4.0 GPU screenshots and confirmed live by owner.
  - **Build 327 (`8184eaf`) — Final Medium & Low Code Review Cleanup Pass (#4):** Complete (0 Open Audit Findings across 168 files).
  - **Builds 322–326 — Visual Polish Masterwork (Passes A–D) + Permanent BuPers Layout Fix:** Complete and pushed (`0d4a637`, `7c218f6`, `4e24918`, `4046da1`, `0d4102a`).
  - **Soundtrack Pre-Production — PAUSED per owner request:** Blueprint complete (8-track adaptive orchestral plan, 3 starter Suno/Udio prompts delivered); paused with no files created in `assets/audio/music/`.
- **Exact Next Step + Files to Touch:**
  - None queued. Await owner playtest notes on Build 321 & Build 329 mechanics (or signal to unpause the soundtrack track).
- **Open Bugs / Decisions:**
  - **Soundtrack track (paused):** Resume when owner chooses to proceed with Suno/Udio takes or a fallback option (local M3 AI, CC-BY orchestral, or MIDI + FluidSynth).
  - **Pending live confirmation:** Build 321 Quick Play Drills 1 & 2, Swap Broadside, and Wayfarer Hidden LAC Bay; Build 329 Orrery label spacing, Targeted Aim (`AIM: DRV`/`AIM: WPN`), Bow/Stern Wall, Wedge Interposition, and Wormhole Lockout.
  - **Known untouched local files:** `data/rmn/daedalus_pilot.json` and `docs/HONORVERSE_LORE_BIBLE.md` — exclude from all commits.

---

## Playtest Inbox (Owner Notes)

Drop quick bugs, visual tweaks, or ideas here after running the game in Godot. Move to **Last 5 Builds** once shipped.

- [ ] **[Future · 4X Economy & War Causality]** Revisit economic cause-and-effect so empires never declare war arbitrarily (inspired by *The Grainbound* "Why Your Fantasy War Feels Fake" / Calder economic fracture model). Add visible **Casus Belli / Grievance** chains (debt desperation, wormhole toll/lockout squeezes, raid pressure, frontier disputes) and an escalation ladder (`Economic Strain → Diplomatic Protest / Tariff Squeeze → Ultimatum / Skirmish → War`) instead of simple `rel <= -65` + `not in_debt` dice rolls (`scripts/strategic/diplomacy_system.gd`).
- [ ] **[Future · 4X Pirates]** Reduce starting Day-1 pirate presence (currently 3×3-ship squadrons = 9 ships in `scripts/strategic/strategic_state.gd`) to scarce/light early raiders; tie pirate count, strength, and escalation directly to trade-lane expansion & freighter prosperity (`scripts/strategic/pirate_ops.gd`); make pirate AI elusive hit-and-fade commerce raiders that avoid straight-up fleet brawls.
- [ ] **[Future · 4X Battle Maps & Volumetric Terrain]** Enrich 4X tactical battle backgrounds (star/planet/ringed horizons, system-specific scenery) and procedural multi-feature terrain based on Orrery battle location (`scripts/strategic/battle_carryover.gd`); add volumetric shader nebulae and denser multi-cluster asteroid fields that meaningfully degrade LOS, sensor range, beam reach, and missile accuracy (`scripts/scenarios/scenario_runtime.gd`, `scripts/ui/tactical_terrain_ops.gd`).
- [ ] **[Future · Tactical VFX & Honorverse Bomb-Pumped Lasers]** Overhaul missile detonation VFX into canon Honorverse standoff **bomb-pumped X-ray laser warheads** (bright standoff pinch flash + sheaf of razor-sharp X-ray laser lances hitting the sidewall/hull); replace flat purple EW burst circles with crackling static/chaff interference fields (`scripts/playtest.gd`); upgrade Point Defense into distinct outer Countermissile starbursts + inner rapid multi-battery laser-cluster strobe webs (`scripts/ui/tactical_map_draw_ops.gd`, `scripts/ui/vector_vfx.gd`).
- [ ] **[Future · Guided Tutorial Drills]** Add dedicated Quick Play drills to test & teach **Terrain/LOS** (Nebula + Asteroid Ambush) and **Layered Defense / EW / Bomb-Pumped Laser VFX** (`scripts/scenarios/scenario_data.gd`).

---

## Active Work Queue

Routing tags: **`[Gemini · Small]`** = incremental single-area change · **`[Antigravity · Milestone]`** = multi-file refactor, shader/art pipeline, perf pass, or cross-system milestone.

- [x] **[Antigravity · Milestone]** **26-Sprite `1024px` Legacy Remaster** — ~~Wave 3A: 7 RMN Manticore hulls~~ *(Done Build 312)* · ~~Wave 3B: 11 Haven/Andermani/Silesia core hulls~~ *(Done Build 313)* · ~~Wave 3C: 8 Stations/Misc/Pirates~~ *(Done Build 314 — `52/52` hi-res `1024px` complete!)*.
- [x] **[Antigravity · Milestone]** **Build 304 — Remaining Medium Performance Pass** — 4X map `_draw()` texture caching & dispatch bar rebuild guards (`strategic_map_ui.gd`, `dispatch_bubble_bar.gd`), `diplomacy_panel.gd` duplicate refreshes + subtab gating, `CicWidgetsType.clear_children()` across Bureau panels & modals, single-source Dijkstra (`strategic_state.gd`, `patrol_ops.gd`), `fleet_power()` custom-design cache, plus `lac_ops`, `countermissile_ops`, `sensor_contact_ops`, `tactical_hud_ops`, and `main_menu_overlay` Medium Perf items.
- [x] **[Antigravity · Milestone]** **4-Pass 2D Visual & UX Polish Masterwork (`docs/VISUAL_POLISH_PASS_SPEC.md`)** — ~~Pass A~~ *(Builds 322–323)* · ~~Pass B~~ *(Build 324)* · ~~Pass C~~ *(Build 325)* · ~~Pass D + Permanent BuPers Layout Fix~~ *(Done Build 326 — **100% Complete!**)*
- [x] **[Gemini · Incremental]** **Build 305+ — Remaining Medium & Low Code Review Cleanup** — ~~Passes #1–#3~~ *(Builds 309, 310, 315)* · ~~Pass #4~~ *(Done Build 327 — **0 Open Audit Findings!**)*.
- [x] **[Gemini · Small]** **4X Right-Click Menu Cleanup (Critic Fix #3)** — Grouped secondary fleet/system right-click commands into native `Special Ops ▸` and `Fleet Doctrine ▸` sub-menus in `strategic_map_ui.gd`.
- [x] **[Antigravity · Milestone]** **ONI / Espionage & Mesan Shadow-Ops** — Deepened counter-intel, disinformation/mole-hunt espionage, and Mesan Alignment covert cell destabilization + exposure inside existing ONI & Diplomacy views (zero new top-level Bureaus, zero scrollbars).
- [x] **[Antigravity · Milestone]** **Solarian League & Late-War Endgame** — Full SLN Frontier Fleet & OFS escalation arcs (`solarian_crisis.gd`), Talbott Cluster annexation plebiscite & 3-Act Galactic Event crisis, 1919/1921 PD Grand Alliance coalition diplomacy (+6% joint BuRes R&D per ally, tariff offset), and Diplomacy Solarian sub-tab.
- [x] **[Gemini · Incremental]** **Final 4X + SITS Balance & 4-Bookmark QA Pass** — Completed across Builds 316–318 (`1900 / 1905 / 1919 / 1921 PD` 4X 3-year QA & balance, defense industry/yard charter & frontier claim tuning, and `24v24–48v48` SITS tactical stress & hot-path optimization pass).

---

## Last 5 Builds

*(Older build history: Builds 181–298 in `PROJECT_NOTES.md`, Builds 1–180 in `docs/archive/BUILD_HISTORY_ARCHIVE.md`.)*

- **Build 329:** Orrery Label De-Collision, 4 Forward Tie-In Gameplay Mechanics, Legacy Test Suite Repair & Doc Sync — registered `MANTICORE WORMHOLE JUNCTION` (with stable non-pulsing offset + `WH LOCKED` display) and star labels inside `_place_orrery_label_rect()` (adding horizontal fallback shifts so `Unicorn IV` never collides); implemented all 4 Build 326 forward tie-in mechanics (**Targeted Subsystem Aim** `AIM: DRV`/`AIM: WPN` with `+1 MQL / -1 beam depth` trade-off, **Bow/Stern Wall** aspect hardening on Defenses Lv 1 / Era II+ hulls blocking chase mounts, **Wedge Interposition** deflection for screening consorts, and **Wormhole Lockout** `80 Cr / 30d` interdiction with routing bypass/reroute & Galaxy/Orrery indicators); repaired all 39 stale assertions in `scripts/tests/headless_tests.gd`; synced `docs/MASTER_ROADMAP.md` through Build 329; and marked soundtrack work paused.
- **Build 328 (`e9a8c81`):** Tactical Station & Shipyard Zoom Scaling + Ship-to-Station Scale Rebalance — unlocked `_ship_scale(px)`-driven zoom scaling (up to `640px`, viewport-culled, fading perimeter rings, bottom-center label badges) for shipyards, depots, forts, claim stations, generic stations, and traders in `scenario_runtime.gd` so the existing `1024px` WebP station sprites shine at close zoom; updated `ShipSpriteLibrary` (`station_draw_dims()`, longest-axis `draw_station()`, `tier == "station"` `1.95x→3.35x`, `platform` `1.95x→2.15x`); tuned `ShipSilhouette` mass curve (`SCALE_SMALL 0.65→0.56`, `SCALE_MIN 0.5→0.44`, `SCALE_MAX 2.0→2.45`); added 8 missing `data/class_mass.tsv` entries (`schronienie` at `15,000,000 t`, etc.); and added `tactical_station_zoom` to `tools/ui_audit.gd`.
- **Build 327 (`8184eaf`):** Final Medium & Low Code Review Cleanup Pass (#4) — cleared the final open Active Work Queue item across 16 scripts (`galactic_events.gd`, `solarian_crisis.gd`, `star_system_view.gd`, `strategic_map_ui.gd`, `fleet_silhouette_dock.gd`, `tactical_radar.gd`, `battlespace_backdrop.gd`, `tactical_map_draw_ops.gd`, `vector_vfx.gd`, `scenario_runtime.gd`, `dispatch_bubble_bar.gd`, `floating_panel.gd`, `main_menu_overlay.gd`, `campaign_state.gd`, `in_system_movement.gd`, `playtest.gd`): fixed 4 canonical system ID typos (`sidemore` → `sidmore`, `marsh_drift` → `marsh`), removed all 9 `Object.tr()` built-in shadowings, guarded 4 zero-vector `.normalized()` edge cases, added 3 `is_inside_tree()` viewport guards, replaced deprecated `Image.create()` with `Image.create_empty()`, and hardened save/load numeric clamping & finite `Vector2` deserialization. **0 Open Audit Findings** across all 168 audited files.
- **Build 326 (`0d4102a`):** Permanent BuPers Layout Fix + Visual Polish Pass D (Combat VFX, Sprite Life & Forward 2D Tie-Ins) — structurally locked `BuPersPanel` heights (`0.56`/`0.44` stretch budgets, compact portraits, single-line clipped headers, 2-line capped perks/descriptions with explicit `28–30px` min-heights and full tooltips) so `SHIP'S COMPANY` and all `RECRUITMENT DESK` pages stay 100% unclipped with zero paging shift (`panel_bottom=1030.0`, `clipped_buttons=0` across all 3 pages at `1920x1080` & `1280x720`); added directional flank impeller glow arcs, amber wedge barriers, Bow/Stern-Wall shimmer, Wedge Interposition arcs, `AIM: DRV`/`AIM: WPN` reticle tags, luminous missile trail halos, crisp 4-point white/cyan diamond PD/CM intercept bursts, crippled hull sparks (`ship_hull.gdshader` + `tactical_map_draw_ops.gd`), `WH LOCKED` wormhole containment rings, and covert `Bolthole` yard markers. Completes the 4-Pass Visual Polish Masterwork.
- **Build 325 (`4046da1`):** Visual Polish Pass C — Frontier CIC Unification, Bureau Glassmorphism/Transitions, Camera Easing & Expanded UI Audit — unified Deployment Overlay (starfield + dual nebula + faint polar grid + `MilspecPanel` + unclipped `12 hx apart` SpinBox) and Scenario Editor (main panel + Fleets/Objectives popups) onto `Frontier CIC` glassmorphism; tightened Quick Battle scenario browser (`1 / 3` dense pages, `sparse_pagers=0`) and BuShips catalog pagination (`sparse_pagers=0`); upgraded `BureauDrawer` to translucent `Frontier CIC` glassmorphism (`bg_panel` @ `90%`, `offset_bottom = -28.0` clear above the bottom telemetry bar) with `140ms` open / `110ms` close slide+fade transitions and `90ms` tab cross-fade; added critically damped inertial keyboard panning + smooth focus lerp on Galaxy Map & Orrery plus damped tactical wheel zoom easing in `playtest.gd`; and expanded `tools/ui_audit.gd` with `tactical_combat_vfx`, `scenario_editor`, and all 5 Bureau drawers (`bureau_buships`, `bureau_bulog`, `bureau_bupers`, `bureau_diplomacy`, `bureau_oni`). Verified on Metal 4.0 GPU screenshots at `1920x1080` and `1280x720` (`overflows=0`, `sparse_pagers=0`, zero `SCRIPT ERROR`s).

---

## Explicitly Retired / Do Not Re-Add

- In-battle fleet resupply (logistics stays strictly on the 4X layer)
- Boards of Inquiry / Courts-Martial
- Institutional Doctrine
