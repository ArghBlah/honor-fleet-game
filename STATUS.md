# Honor of the Fleet — Live Status Scoreboard

> **Single Source of Truth:** Every new Gemini or Antigravity chat reads **`AGENTS.md` + `STATUS.md`** first and updates **`STATUS.md` + `PROJECT_NOTES.md`** at the end of every build. Never duplicate backlog/status across other docs.

- **Live Build:** 325
- **Last Feature Commit:** Build 325 (`main` → `ssh-origin/main`)
- **Installed Assets:** `74/74` portraits · `19/19` hero plates · `52/52` ship sprites (100% faction × tier coverage; `52/52` hi-res `1024px`) · `4/4` intro paintings · `48` VHF CIC radio clips
- **Code Audit Status (168 files):** **0 Critical Bugs · 0 High Bugs · 0 High Perf · 0 Remaining Medium Perf** (Medium/Low bug & code cleanup remaining)
- **Automated Gatekeeper:** `python3 tools/check_build.py` (checks build sync, LF/tabs, clean staging, Godot `--check-only`)

---

## In-Progress Handoff

- **Current Build & Commit:** **Build 325** (pending push on `main` → `ssh-origin/main`; clean working tree except untouched `M data/rmn/daedalus_pilot.json` and `M docs/HONORVERSE_LORE_BIBLE.md` — never commit or revert either).
- **Verified / Half-Done:**
  - **Build 325 — Visual Polish Pass C (Frontier CIC Unification, Bureau Glassmorphism/Transitions, Camera Easing & Expanded UI Audit):** Unified Deployment Overlay (starfield + dual nebula + faint polar grid + `MilspecPanel` + unclipped `12 hx apart` SpinBox) & Scenario Editor (panel + Fleets/Objectives popups) onto `Frontier CIC` glassmorphism; tightened Quick Battle scenario browser (`1 / 3` dense pages, `sparse_pagers=0`) and BuShips catalog pagination (`sparse_pagers=0`); upgraded `BureauDrawer` to translucent `Frontier CIC` glassmorphism (`bg_panel` @ `90%`, `offset_bottom = -28.0` clear above bottom telemetry bar) with `140ms` open / `110ms` close slide+fade transitions and `90ms` tab cross-fade; added critically damped inertial keyboard panning + smooth focus lerp on Galaxy Map & Orrery plus damped wheel zoom easing in SITS tactical view; and expanded `tools/ui_audit.gd` with `tactical_combat_vfx`, `scenario_editor`, and all 5 Bureau drawers (`bureau_buships`, `bureau_bulog`, `bureau_bupers`, `bureau_diplomacy`, `bureau_oni`). Verified on Metal 4.0 GPU screenshots at `1920x1080` and `1280x720` (`overflows=0`, `sparse_pagers=0`, zero `SCRIPT ERROR`s).
  - **Build 324 (`4e24918`) — 4X Hover Stability & Mockup 3 Callout + Visual Polish Pass B:** Verified on Metal 4.0 GPU screenshots at `1920x1080` & `1280x720`.
  - **Build 323 (`7c218f6`) / Build 322 (`0d4a637`) — Visual Polish Pass A + Zoom-Dive Hotfix:** Complete.
  - Nothing is half-done on disk.
- **Exact Next Step + Files to Touch:**
  - **Visual Polish Pass D** (`docs/VISUAL_POLISH_PASS_SPEC.md`): Soft directional cyan/amber impeller wedge glow arcs along ship broadsides, sweeping curved luminous missile salvo trails + geometric white/cyan diamond PD/CM intercept bursts, subtle venting sparks / flicker damage states on crippled `1024px` ship sprites, and 2D visual language tie-ins (Bow-Wall/Stern-Wall shimmer, Wedge Interposition arcs, `AIM: DRV/WPN` reticle tags, Wormhole Lockout barrier rings, covert `Bolthole` yard markers).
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
- [ ] **[Antigravity · Milestone]** **4-Pass 2D Visual & UX Polish Masterwork (`docs/VISUAL_POLISH_PASS_SPEC.md`)** — ~~**Pass A:** 4X pacing, smooth orrery kinematics, real rocky asteroid belts, living Galaxy Map, Selected Fleet Panel, and `0.45s` zoom-dive~~ *(Done Builds 322–323)* · ~~**Pass B:** Unified SITS left rail, leader-line labels, collapsed `N BUOYS`, real rocky asteroid fields, 4X hover stability + Mockup 3 3-line callout, & hover tooltips on all abstracted readouts~~ *(Done Build 324)* · ~~**Pass C:** Unified `Frontier CIC` Deploy/Scenario Editor/Bureau glassmorphism, dense Quick Battle & BuShips pagination, camera easing, Bureau drawer transitions, & expanded `--shots` UI audit~~ *(Done Build 325)* · **Pass D (Next):** Wedge glow arcs, curved missile trails, diamond intercepts, crippled sprite life, & Build 322–327 visual tie-ins.
- [ ] **[Gemini · Incremental]** **Build 305+ — Remaining Medium & Low Code Review Cleanup** — Systematically clear verified Medium Bug & Low items from the Build 299 audit in small focused builds.
- [x] **[Gemini · Small]** **4X Right-Click Menu Cleanup (Critic Fix #3)** — Grouped secondary fleet/system right-click commands into native `Special Ops ▸` and `Fleet Doctrine ▸` sub-menus in `strategic_map_ui.gd`.
- [x] **[Antigravity · Milestone]** **ONI / Espionage & Mesan Shadow-Ops** — Deepened counter-intel, disinformation/mole-hunt espionage, and Mesan Alignment covert cell destabilization + exposure inside existing ONI & Diplomacy views (zero new top-level Bureaus, zero scrollbars).
- [x] **[Antigravity · Milestone]** **Solarian League & Late-War Endgame** — Full SLN Frontier Fleet & OFS escalation arcs (`solarian_crisis.gd`), Talbott Cluster annexation plebiscite & 3-Act Galactic Event crisis, 1919/1921 PD Grand Alliance coalition diplomacy (+6% joint BuRes R&D per ally, tariff offset), and Diplomacy Solarian sub-tab.
- [x] **[Gemini · Incremental]** **Final 4X + SITS Balance & 4-Bookmark QA Pass** — Completed across Builds 316–318 (`1900 / 1905 / 1919 / 1921 PD` 4X 3-year QA & balance, defense industry/yard charter & frontier claim tuning, and `24v24–48v48` SITS tactical stress & hot-path optimization pass).

---

## Last 5 Builds

*(Older build history: Builds 181–298 in `PROJECT_NOTES.md`, Builds 1–180 in `docs/archive/BUILD_HISTORY_ARCHIVE.md`.)*

- **Build 325:** Visual Polish Pass C — Frontier CIC Unification, Bureau Glassmorphism/Transitions, Camera Easing & Expanded UI Audit — unified Deployment Overlay (starfield + dual nebula + faint polar grid + `MilspecPanel` + unclipped `12 hx apart` SpinBox) and Scenario Editor (main panel + Fleets/Objectives popups) onto `Frontier CIC` glassmorphism; tightened Quick Battle scenario browser (`1 / 3` dense pages, `sparse_pagers=0`) and BuShips catalog pagination (`sparse_pagers=0`); upgraded `BureauDrawer` to translucent `Frontier CIC` glassmorphism (`bg_panel` @ `90%`, `offset_bottom = -28.0` clear above the bottom telemetry bar) with `140ms` open / `110ms` close slide+fade transitions and `90ms` tab cross-fade; added critically damped inertial keyboard panning + smooth focus lerp on Galaxy Map & Orrery plus damped tactical wheel zoom easing in `playtest.gd`; and expanded `tools/ui_audit.gd` with `tactical_combat_vfx`, `scenario_editor`, and all 5 Bureau drawers (`bureau_buships`, `bureau_bulog`, `bureau_bupers`, `bureau_diplomacy`, `bureau_oni`). Verified on Metal 4.0 GPU screenshots at `1920x1080` and `1280x720` (`overflows=0`, `sparse_pagers=0`, zero `SCRIPT ERROR`s).
- **Build 324 (`4e24918`):** 4X Hover Stability & Mockup 3 Callout + Visual Polish Pass B (SITS Left Rail, Rocky Asteroids, Buoy Clustering & Hover Tooltips) — eliminated paused hover jumps (`anim_t` world timers, hover-independent star label priority, fixed-width Orrery label measurement, hover-change redraw gating), made Voronoi territory borders watertight with rounded outer corners, upgraded `_draw_telemetry_leader_bracket()` to the large 3-line Mockup 3 callout (`<NAME> SYSTEM` / role & yard / plain-English capabilities), unified the SITS left rail (`FLEET` / wrapped `SCENARIO` / slim 2-line `BRIDGE COMMS`, radar & silhouette dock placed beside it), upgraded ship callout pills (` · ` separator, 3-tier zoom LOD, angled leader lines), clustered friendly orbital buoys into `N BUOYS` pills with hover tooltips (replacing `"left from an earlier battle"`), replaced hard ellipse asteroid rings with real craggy sunlit 2D boulders + warm radial dust haze, and added live-numeric hover tooltips to every ShipCard chip and `ECM`/`CM LAUNCHERS` lamp. Verified on Metal 4.0 GPU screenshots at `1920x1080` and `1280x720` (`overflows=0`, zero `SCRIPT ERROR`s).
- **Build 323 (`7c218f6`):** Zoom-Dive Flashbang & Growing Orrery Chrome Bars Fix — stopped `breadcrumb_panel` & `toggles_panel` in `star_system_view.gd` from stretching vertically on repeated enter/exit by anchoring `_base_bar_top` and setting explicit `offset_top`/`offset_bottom` via `_position_top_bar_ctrl()` instead of mutating `position.y` cumulatively (verified `47.0px`/`46.0px` after 3 full dive cycles in `tools/ui_audit.gd` at `1920x1080` & `1280x720`); replaced the full-screen white dive bloom in `strategic_map_ui.gd` with a subtle star-local corona shimmer (`r <= 118px`, `alpha <= 0.30`), pre-initialized `star_system_view` at dive start (zero mid-dive hitch), and kept the Galaxy canvas drawing cleanly underneath during the cross-dissolve.
- **Build 322 (`0d4a637`):** Visual Polish Pass A — 4X Pacing, Living Galaxy Map, Smooth Rocky Orrery, Selected Fleet Panel & `0.45s` Zoom-Dive Transition — extended `tools/ui_audit.gd` with `--shots` filtering + Manticore Orrery overview & fleet-selected captures (`1920x1080` & `1280x720`, `overflows=0`); recalibrated 4X pacing (`0.50 d/s` Galaxy, `0.25 d/s` Orrery, `0.5x/1x/2x/4x` steps, `24.0 u/d` hyperlanes with `1.8d` min, `0.50d` wormhole transit pulse rings) with smart auto-slow/soft-pause corner callouts; added `galaxy_map_geometry.gd` for zoom-to-fit centering, Voronoi faction territory washes, whisper-faint (`3–5%`) polar grid + dust wisps, screen-space label de-cluttering (separating `TREVOR'S STAR`/`ENDICOTT BELT`, tucked quest badges), glowing convoy pips, concentric Wormhole Hub lensing rings, and *Falling Frontier* leader-line telemetry brackets; upgraded `in_system_movement.gd`, `system_orrery_data.gd`, and `star_system_view.gd` with smooth heading slerp/accel/braking/loiter orbits, curved dashed Bézier trajectories with ETA ticks & drive-plume wakes, real rocky sunlit 2D asteroid belts (`Unicorn Belt`), sunlit crescent planets, hairline orbits with ticks, glowing dashed `HYPER-LIMIT`, translucent cyan radial sensor domes, bottom-left `sensor_panel` docking when a fleet is selected, and `fleet_ship_row.gd` top-down `1024px` sprite rows + `SUPPLY` pill + `Intercept | Patrol | Dock | Hyper-Jump` strip; and implemented the symmetrical `0.45s` 3-phase Galaxy ↔ Orrery 2D zoom-dive transition with star-corona bloom and instant click/`Esc` skip.
- **Build 321:** Guided Drill Objectives HUD, Swap Broadside (180° Fresh Sidewall), Wayfarer Q-Ship Hidden LAC Bay & Quick Play Drills 1–2 — added validated `sidewall_lost` ship overrides, optional `guided_steps` auto-evaluation with cyan CIC completion callouts, and a compact no-scroll `TACTICAL DRILL` checklist inside `scenario_runtime.gd`; upgraded `_best_broadside_heading()` in `playtest.gd` to tie-break on surviving sidewall boxes before turn angle and added right-click `Swap Broadside (180° Fresh Sidewall)` (`MENU_SWAP_BROADSIDE`) in `ship_menu_ops.gd` & `playtest.gd`; equipped `wayfarer_q` (`data/rmn/wayfarer_q_pilot.json` & `buships_system.gd`) with an Era-1 concealed 2-squadron `basic_lac` bay sealed while disguised (`lac_ops.gd` + `_refresh_lac_controls()` / `_trigger_qship_unmask()`); and appended Quick Play Drills `drill_fresh_broadside` and `drill_qship_ambush` to `scenario_data.gd`.

---

## Explicitly Retired / Do Not Re-Add

- In-battle fleet resupply (logistics stays strictly on the 4X layer)
- Boards of Inquiry / Courts-Martial
- Institutional Doctrine
