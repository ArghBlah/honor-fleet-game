# Honor of the Fleet — Live Status Scoreboard

> **Single Source of Truth:** Every new Gemini or Antigravity chat reads **`AGENTS.md` + `STATUS.md`** first and updates **`STATUS.md` + `PROJECT_NOTES.md`** at the end of every build. Never duplicate backlog/status across other docs.

- **Live Build:** 326
- **Last Feature Commit:** Build 326 (`main` → `ssh-origin/main`)
- **Installed Assets:** `74/74` portraits · `19/19` hero plates · `52/52` ship sprites (100% faction × tier coverage; `52/52` hi-res `1024px`) · `4/4` intro paintings · `48` VHF CIC radio clips
- **Code Audit Status (168 files):** **0 Critical Bugs · 0 High Bugs · 0 High Perf · 0 Remaining Medium Perf** (Medium/Low bug & code cleanup remaining)
- **Automated Gatekeeper:** `python3 tools/check_build.py` (checks build sync, LF/tabs, clean staging, Godot `--check-only`)

---

## In-Progress Handoff

- **Current Build & Commit:** **Build 326** (pending push on `main` → `ssh-origin/main`; clean working tree except untouched `M data/rmn/daedalus_pilot.json` and `M docs/HONORVERSE_LORE_BIBLE.md` — never commit or revert either).
- **Verified / Half-Done:**
  - **Build 326 — Permanent BuPers Layout Fix + Visual Polish Pass D (4-Pass Masterwork Complete!):** Permanently eliminated BuPers bottom clipping & Recruitment Desk paging shift (`bupers_panel.gd`: strict `0.56`/`0.44` stretch budgets, compact `54×68` station / `48×60` reserve & candidate portraits, 1-line clipped headers, 2-line capped perks/descriptions with explicit `28–30px` min-heights and full hover tooltips — verified `panel_bottom=1030.0`, `clipped_buttons=0` across all 3 pages at both `1920x1080` and `1280x720` in `tools/ui_audit.gd`). Completed Pass D: soft directional cyan/crimson flank impeller glow arcs + amber locked/rolling wedge barrier + Bow/Stern-wall shimmer + Wedge Interposition arc + `AIM: DRV`/`AIM: WPN` reticle tags, luminous glow-halo missile trails, crisp 4-point white/cyan diamond PD/CM intercept bursts, subtle electrical arc/venting sparks on crippled `<60%` hulls (`ship_hull.gdshader` + `tactical_map_draw_ops.gd`), `WH LOCKED` wormhole containment rings, and covert `Bolthole` yard markers.
  - **Builds 322–325 — Visual Polish Passes A, B & C:** All complete and pushed (`0d4a637`, `7c218f6`, `4e24918`, `4046da1`).
  - Nothing is half-done on disk.
- **Exact Next Step + Files to Touch:**
  - The entire 4-Pass 2D Visual & UX Polish Masterwork (`docs/VISUAL_POLISH_PASS_SPEC.md`) is **COMPLETE**. Next priorities: owner live-playtest feedback, or **Build 327+** resuming remaining Medium/Low code review cleanup from the Build 299 audit.
- **Open Bugs / Decisions:**
  - **Pending live confirmation:** Build 322 Pass A motion/feel (`0.45s` zoom-dive, eased fleet kinematics, auto-slow corner callout) plus Build 321 Quick Play Drills 1 & 2, Swap Broadside, and Wayfarer Hidden LAC Bay.
  - **Known untouched local files:** `data/rmn/daedalus_pilot.json` and `docs/HONORVERSE_LORE_BIBLE.md` are intentionally modified locally — exclude from all commits.
  - **Optional tech debt (unscheduled):** `scripts/tests/headless_tests.gd` has 36 stale API test failures from older builds if the owner ever wants that legacy test harness modernized.

---

## Playtest Inbox (Owner Notes)

Drop quick bugs, visual tweaks, or ideas here after running the game in Godot. Move to **Last 5 Builds** once shipped.

*(Inbox clear — Visual Polish Pass A–D master spec locked in `docs/VISUAL_POLISH_PASS_SPEC.md` and queued below!)*

---

## Active Work Queue

Routing tags: **`[Gemini · Small]`** = incremental single-area change · **`[Antigravity · Milestone]`** = multi-file refactor, shader/art pipeline, perf pass, or cross-system milestone.

- [x] **[Antigravity · Milestone]** **26-Sprite `1024px` Legacy Remaster** — ~~Wave 3A: 7 RMN Manticore hulls~~ *(Done Build 312)* · ~~Wave 3B: 11 Haven/Andermani/Silesia core hulls~~ *(Done Build 313)* · ~~Wave 3C: 8 Stations/Misc/Pirates~~ *(Done Build 314 — `52/52` hi-res `1024px` complete!)*.
- [x] **[Antigravity · Milestone]** **Build 304 — Remaining Medium Performance Pass** — 4X map `_draw()` texture caching & dispatch bar rebuild guards (`strategic_map_ui.gd`, `dispatch_bubble_bar.gd`), `diplomacy_panel.gd` duplicate refreshes + subtab gating, `CicWidgetsType.clear_children()` across Bureau panels & modals, single-source Dijkstra (`strategic_state.gd`, `patrol_ops.gd`), `fleet_power()` custom-design cache, plus `lac_ops`, `countermissile_ops`, `sensor_contact_ops`, `tactical_hud_ops`, and `main_menu_overlay` Medium Perf items.
- [x] **[Antigravity · Milestone]** **4-Pass 2D Visual & UX Polish Masterwork (`docs/VISUAL_POLISH_PASS_SPEC.md`)** — ~~Pass A~~ *(Builds 322–323)* · ~~Pass B~~ *(Build 324)* · ~~Pass C~~ *(Build 325)* · ~~Pass D + Permanent BuPers Layout Fix~~ *(Done Build 326 — **100% Complete!**)*
- [ ] **[Gemini · Incremental]** **Build 305+ — Remaining Medium & Low Code Review Cleanup** — Systematically clear verified Medium Bug & Low items from the Build 299 audit in small focused builds.
- [x] **[Gemini · Small]** **4X Right-Click Menu Cleanup (Critic Fix #3)** — Grouped secondary fleet/system right-click commands into native `Special Ops ▸` and `Fleet Doctrine ▸` sub-menus in `strategic_map_ui.gd`.
- [x] **[Antigravity · Milestone]** **ONI / Espionage & Mesan Shadow-Ops** — Deepened counter-intel, disinformation/mole-hunt espionage, and Mesan Alignment covert cell destabilization + exposure inside existing ONI & Diplomacy views (zero new top-level Bureaus, zero scrollbars).
- [x] **[Antigravity · Milestone]** **Solarian League & Late-War Endgame** — Full SLN Frontier Fleet & OFS escalation arcs (`solarian_crisis.gd`), Talbott Cluster annexation plebiscite & 3-Act Galactic Event crisis, 1919/1921 PD Grand Alliance coalition diplomacy (+6% joint BuRes R&D per ally, tariff offset), and Diplomacy Solarian sub-tab.
- [x] **[Gemini · Incremental]** **Final 4X + SITS Balance & 4-Bookmark QA Pass** — Completed across Builds 316–318 (`1900 / 1905 / 1919 / 1921 PD` 4X 3-year QA & balance, defense industry/yard charter & frontier claim tuning, and `24v24–48v48` SITS tactical stress & hot-path optimization pass).

---

## Last 5 Builds

*(Older build history: Builds 181–298 in `PROJECT_NOTES.md`, Builds 1–180 in `docs/archive/BUILD_HISTORY_ARCHIVE.md`.)*

- **Build 326:** Permanent BuPers Layout Fix + Visual Polish Pass D (Combat VFX, Sprite Life & Forward 2D Tie-Ins) — structurally locked `BuPersPanel` heights (`0.56`/`0.44` stretch budgets, compact portraits, single-line clipped headers, 2-line capped perks/descriptions with explicit `28–30px` min-heights and full tooltips) so `SHIP'S COMPANY` and all `RECRUITMENT DESK` pages stay 100% unclipped with zero paging shift (`panel_bottom=1030.0`, `clipped_buttons=0` across all 3 pages at `1920x1080` & `1280x720`); added directional flank impeller glow arcs, amber wedge barriers, Bow/Stern-Wall shimmer, Wedge Interposition arcs, `AIM: DRV`/`AIM: WPN` reticle tags, luminous missile trail halos, crisp 4-point white/cyan diamond PD/CM intercept bursts, crippled hull sparks (`ship_hull.gdshader` + `tactical_map_draw_ops.gd`), `WH LOCKED` wormhole containment rings, and covert `Bolthole` yard markers. Completes the 4-Pass Visual Polish Masterwork.
- **Build 325 (`4046da1`):** Visual Polish Pass C — Frontier CIC Unification, Bureau Glassmorphism/Transitions, Camera Easing & Expanded UI Audit — unified Deployment Overlay (starfield + dual nebula + faint polar grid + `MilspecPanel` + unclipped `12 hx apart` SpinBox) and Scenario Editor (main panel + Fleets/Objectives popups) onto `Frontier CIC` glassmorphism; tightened Quick Battle scenario browser (`1 / 3` dense pages, `sparse_pagers=0`) and BuShips catalog pagination (`sparse_pagers=0`); upgraded `BureauDrawer` to translucent `Frontier CIC` glassmorphism (`bg_panel` @ `90%`, `offset_bottom = -28.0` clear above the bottom telemetry bar) with `140ms` open / `110ms` close slide+fade transitions and `90ms` tab cross-fade; added critically damped inertial keyboard panning + smooth focus lerp on Galaxy Map & Orrery plus damped tactical wheel zoom easing in `playtest.gd`; and expanded `tools/ui_audit.gd` with `tactical_combat_vfx`, `scenario_editor`, and all 5 Bureau drawers (`bureau_buships`, `bureau_bulog`, `bureau_bupers`, `bureau_diplomacy`, `bureau_oni`). Verified on Metal 4.0 GPU screenshots at `1920x1080` and `1280x720` (`overflows=0`, `sparse_pagers=0`, zero `SCRIPT ERROR`s).
- **Build 324 (`4e24918`):** 4X Hover Stability & Mockup 3 Callout + Visual Polish Pass B (SITS Left Rail, Rocky Asteroids, Buoy Clustering & Hover Tooltips) — eliminated paused hover jumps (`anim_t` world timers, hover-independent star label priority, fixed-width Orrery label measurement, hover-change redraw gating), made Voronoi territory borders watertight with rounded outer corners, upgraded `_draw_telemetry_leader_bracket()` to the large 3-line Mockup 3 callout (`<NAME> SYSTEM` / role & yard / plain-English capabilities), unified the SITS left rail (`FLEET` / wrapped `SCENARIO` / slim 2-line `BRIDGE COMMS`, radar & silhouette dock placed beside it), upgraded ship callout pills (` · ` separator, 3-tier zoom LOD, angled leader lines), clustered friendly orbital buoys into `N BUOYS` pills with hover tooltips (replacing `"left from an earlier battle"`), replaced hard ellipse asteroid rings with real craggy sunlit 2D boulders + warm radial dust haze, and added live-numeric hover tooltips to every ShipCard chip and `ECM`/`CM LAUNCHERS` lamp. Verified on Metal 4.0 GPU screenshots at `1920x1080` and `1280x720` (`overflows=0`, zero `SCRIPT ERROR`s).
- **Build 323 (`7c218f6`):** Zoom-Dive Flashbang & Growing Orrery Chrome Bars Fix — stopped `breadcrumb_panel` & `toggles_panel` in `star_system_view.gd` from stretching vertically on repeated enter/exit by anchoring `_base_bar_top` and setting explicit `offset_top`/`offset_bottom` via `_position_top_bar_ctrl()` instead of mutating `position.y` cumulatively (verified `47.0px`/`46.0px` after 3 full dive cycles in `tools/ui_audit.gd` at `1920x1080` & `1280x720`); replaced the full-screen white dive bloom in `strategic_map_ui.gd` with a subtle star-local corona shimmer (`r <= 118px`, `alpha <= 0.30`), pre-initialized `star_system_view` at dive start (zero mid-dive hitch), and kept the Galaxy canvas drawing cleanly underneath during the cross-dissolve.
- **Build 322 (`0d4a637`):** Visual Polish Pass A — 4X Pacing, Living Galaxy Map, Smooth Rocky Orrery, Selected Fleet Panel & `0.45s` Zoom-Dive Transition — extended `tools/ui_audit.gd` with `--shots` filtering + Manticore Orrery overview & fleet-selected captures (`1920x1080` & `1280x720`, `overflows=0`); recalibrated 4X pacing (`0.50 d/s` Galaxy, `0.25 d/s` Orrery, `0.5x/1x/2x/4x` steps, `24.0 u/d` hyperlanes with `1.8d` min, `0.50d` wormhole transit pulse rings) with smart auto-slow/soft-pause corner callouts; added `galaxy_map_geometry.gd` for zoom-to-fit centering, Voronoi faction territory washes, whisper-faint (`3–5%`) polar grid + dust wisps, screen-space label de-cluttering (separating `TREVOR'S STAR`/`ENDICOTT BELT`, tucked quest badges), glowing convoy pips, concentric Wormhole Hub lensing rings, and *Falling Frontier* leader-line telemetry brackets; upgraded `in_system_movement.gd`, `system_orrery_data.gd`, and `star_system_view.gd` with smooth heading slerp/accel/braking/loiter orbits, curved dashed Bézier trajectories with ETA ticks & drive-plume wakes, real rocky sunlit 2D asteroid belts (`Unicorn Belt`), sunlit crescent planets, hairline orbits with ticks, glowing dashed `HYPER-LIMIT`, translucent cyan radial sensor domes, bottom-left `sensor_panel` docking when a fleet is selected, and `fleet_ship_row.gd` top-down `1024px` sprite rows + `SUPPLY` pill + `Intercept | Patrol | Dock | Hyper-Jump` strip; and implemented the symmetrical `0.45s` 3-phase Galaxy ↔ Orrery 2D zoom-dive transition with star-corona bloom and instant click/`Esc` skip.

---

## Explicitly Retired / Do Not Re-Add

- In-battle fleet resupply (logistics stays strictly on the 4X layer)
- Boards of Inquiry / Courts-Martial
- Institutional Doctrine
