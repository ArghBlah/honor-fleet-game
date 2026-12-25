# Honor of the Fleet — Live Status Scoreboard

> **Single Source of Truth:** Every new Gemini or Antigravity chat reads **`AGENTS.md` + `STATUS.md`** first and updates **`STATUS.md` + `PROJECT_NOTES.md`** at the end of every build. Never duplicate backlog/status across other docs.

- **Live Build:** 323
- **Last Feature Commit:** Build 323 (`main` → `ssh-origin/main`)
- **Installed Assets:** `74/74` portraits · `19/19` hero plates · `52/52` ship sprites (100% faction × tier coverage; `52/52` hi-res `1024px`) · `4/4` intro paintings · `48` VHF CIC radio clips
- **Code Audit Status (168 files):** **0 Critical Bugs · 0 High Bugs · 0 High Perf · 0 Remaining Medium Perf** (Medium/Low bug & code cleanup remaining)
- **Automated Gatekeeper:** `python3 tools/check_build.py` (checks build sync, LF/tabs, clean staging, Godot `--check-only`)

---

## In-Progress Handoff

- **Current Build & Commit:** **Build 323** (hotfix on top of Build 322 `0d4a637`, pending push on `main` → `ssh-origin/main`; clean working tree except untouched `M data/rmn/daedalus_pilot.json` and `M docs/HONORVERSE_LORE_BIBLE.md` — never commit or revert either).
- **Verified / Half-Done:**
  - **Build 323 — Zoom-Dive Flashbang & Growing Orrery Chrome Bars Fix:** Fixed cumulative `offset_bottom` growth on `breadcrumb_panel` & `toggles_panel` inside `star_system_view.gd` (verified rock-solid `47.0px`/`46.0px` after 3 full dive cycles in Metal 4.0 GPU audit at both `1920x1080` and `1280x720`), replaced the giant full-screen white dive bloom with a subtle star-local corona shimmer (`r <= 118px`, `alpha <= 0.30`), pre-initialized `star_system_view` at dive start, and kept the Galaxy canvas drawing cleanly underneath during the cross-dissolve.
  - **Build 322 (`0d4a637`) — Visual Polish Pass A:** Pacing (`0.50 d/s` Galaxy, `0.25 d/s` Orrery), auto-slow callout, living Galaxy Map, smooth rocky Orrery, Selected Fleet Panel, and `0.45s` zoom-dive all live-confirmed / updated by Build 323.
  - Nothing is half-done on disk.
- **Exact Next Step + Files to Touch:**
  - **Visual Polish Pass B** (`docs/VISUAL_POLISH_PASS_SPEC.md`): Unified edge-docked SITS left rail (`FLEET` / wrapped `SCENARIO` / bottom-left docked `BRIDGE COMMS`), leader-line callout pills, collapsed `5 BUOYS` cluster badge, real rocky 2D asteroid fields in SITS tactical view, and **mandatory hover tooltips on all abstracted readouts** (`scripts/ui/{tactical_hud_ops,tactical_map_draw_ops,comms_log_panel,ship_card}.gd`, `scripts/scenarios/scenario_runtime.gd`).
  - Also live-verify Build 322 motion/feel (0.5d/s Galaxy / 0.25d/s Orrery pacing, smooth kinematics, `0.45s` zoom-dive, Esc/click skip, auto-slow callout) and Build 321 Quick Play Drills 1 & 2 in Godot.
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
- [ ] **[Antigravity · Milestone]** **4-Pass 2D Visual & UX Polish Masterwork (`docs/VISUAL_POLISH_PASS_SPEC.md`)** — ~~**Pass A:** 4X pacing (`~0.5` d/s Galaxy, `~0.25` d/s Orrery), smooth orrery kinematics & real rocky asteroid belts, centered Galaxy Map + Voronoi faction washes + whisper-faint (`3–5%`) grid + label de-clutter + convoy pips, Selected Fleet right-edge panel, and `0.45s` Galaxy ↔ Orrery zoom-dive transition~~ *(Done Build 322)* · **Pass B (Next):** Unified SITS left rail (`FLEET`/`SCENARIO` wrapped/`BRIDGE COMMS` docked), leader-line labels, collapsed `5 BUOYS`, real rocky asteroid fields, & **mandatory hover tooltips on all abstracted readouts** · **Pass C:** Unified `Frontier CIC` Deploy/Bureau glassmorphism, camera easing, drawer transitions, & `--shots` UI audit expansion · **Pass D:** Wedge glow arcs, curved missile trails, diamond intercepts, crippled sprite life, & Build 322–327 visual tie-ins.
- [ ] **[Gemini · Incremental]** **Build 305+ — Remaining Medium & Low Code Review Cleanup** — Systematically clear verified Medium Bug & Low items from the Build 299 audit in small focused builds.
- [x] **[Gemini · Small]** **4X Right-Click Menu Cleanup (Critic Fix #3)** — Grouped secondary fleet/system right-click commands into native `Special Ops ▸` and `Fleet Doctrine ▸` sub-menus in `strategic_map_ui.gd`.
- [x] **[Antigravity · Milestone]** **ONI / Espionage & Mesan Shadow-Ops** — Deepened counter-intel, disinformation/mole-hunt espionage, and Mesan Alignment covert cell destabilization + exposure inside existing ONI & Diplomacy views (zero new top-level Bureaus, zero scrollbars).
- [x] **[Antigravity · Milestone]** **Solarian League & Late-War Endgame** — Full SLN Frontier Fleet & OFS escalation arcs (`solarian_crisis.gd`), Talbott Cluster annexation plebiscite & 3-Act Galactic Event crisis, 1919/1921 PD Grand Alliance coalition diplomacy (+6% joint BuRes R&D per ally, tariff offset), and Diplomacy Solarian sub-tab.
- [x] **[Gemini · Incremental]** **Final 4X + SITS Balance & 4-Bookmark QA Pass** — Completed across Builds 316–318 (`1900 / 1905 / 1919 / 1921 PD` 4X 3-year QA & balance, defense industry/yard charter & frontier claim tuning, and `24v24–48v48` SITS tactical stress & hot-path optimization pass).

---

## Last 5 Builds

*(Older build history: Builds 181–298 in `PROJECT_NOTES.md`, Builds 1–180 in `docs/archive/BUILD_HISTORY_ARCHIVE.md`.)*

- **Build 323:** Zoom-Dive Flashbang & Growing Orrery Chrome Bars Fix — stopped `breadcrumb_panel` & `toggles_panel` in `star_system_view.gd` from stretching vertically on repeated enter/exit by anchoring `_base_bar_top` and setting explicit `offset_top`/`offset_bottom` via `_position_top_bar_ctrl()` instead of mutating `position.y` cumulatively (verified `47.0px`/`46.0px` after 3 full dive cycles in `tools/ui_audit.gd` at `1920x1080` & `1280x720`); replaced the full-screen white dive bloom in `strategic_map_ui.gd` with a subtle star-local corona shimmer (`r <= 118px`, `alpha <= 0.30`), pre-initialized `star_system_view` at dive start (zero mid-dive hitch), and kept the Galaxy canvas drawing cleanly underneath during the cross-dissolve.
- **Build 322 (`0d4a637`):** Visual Polish Pass A — 4X Pacing, Living Galaxy Map, Smooth Rocky Orrery, Selected Fleet Panel & `0.45s` Zoom-Dive Transition — extended `tools/ui_audit.gd` with `--shots` filtering + Manticore Orrery overview & fleet-selected captures (`1920x1080` & `1280x720`, `overflows=0`); recalibrated 4X pacing (`0.50 d/s` Galaxy, `0.25 d/s` Orrery, `0.5x/1x/2x/4x` steps, `24.0 u/d` hyperlanes with `1.8d` min, `0.50d` wormhole transit pulse rings) with smart auto-slow/soft-pause corner callouts; added `galaxy_map_geometry.gd` for zoom-to-fit centering, Voronoi faction territory washes, whisper-faint (`3–5%`) polar grid + dust wisps, screen-space label de-cluttering (separating `TREVOR'S STAR`/`ENDICOTT BELT`, tucked quest badges), glowing convoy pips, concentric Wormhole Hub lensing rings, and *Falling Frontier* leader-line telemetry brackets; upgraded `in_system_movement.gd`, `system_orrery_data.gd`, and `star_system_view.gd` with smooth heading slerp/accel/braking/loiter orbits, curved dashed Bézier trajectories with ETA ticks & drive-plume wakes, real rocky sunlit 2D asteroid belts (`Unicorn Belt`), sunlit crescent planets, hairline orbits with ticks, glowing dashed `HYPER-LIMIT`, translucent cyan radial sensor domes, bottom-left `sensor_panel` docking when a fleet is selected, and `fleet_ship_row.gd` top-down `1024px` sprite rows + `SUPPLY` pill + `Intercept | Patrol | Dock | Hyper-Jump` strip; and implemented the symmetrical `0.45s` 3-phase Galaxy ↔ Orrery 2D zoom-dive transition with star-corona bloom and instant click/`Esc` skip.
- **Build 321:** Guided Drill Objectives HUD, Swap Broadside (180° Fresh Sidewall), Wayfarer Q-Ship Hidden LAC Bay & Quick Play Drills 1–2 — added validated `sidewall_lost` ship overrides, optional `guided_steps` auto-evaluation with cyan CIC completion callouts, and a compact no-scroll `TACTICAL DRILL` checklist inside `scenario_runtime.gd`; upgraded `_best_broadside_heading()` in `playtest.gd` to tie-break on surviving sidewall boxes before turn angle and added right-click `Swap Broadside (180° Fresh Sidewall)` (`MENU_SWAP_BROADSIDE`) in `ship_menu_ops.gd` & `playtest.gd`; equipped `wayfarer_q` (`data/rmn/wayfarer_q_pilot.json` & `buships_system.gd`) with an Era-1 concealed 2-squadron `basic_lac` bay sealed while disguised (`lac_ops.gd` + `_refresh_lac_controls()` / `_trigger_qship_unmask()`); and appended Quick Play Drills `drill_fresh_broadside` and `drill_qship_ambush` to `scenario_data.gd`.
- **Build 320 (`802e716`):** BuLog Tab-Switch Crash Fix (`upkeep_cr` → `upkeep_per_lv`) — fixed `Invalid access to property or key 'upkeep_cr' on a base object of type 'Dictionary'` in `scripts/strategic/ui/bulog_panel.gd` (`_refresh_production()`) when opening BuLog on any empire with an industrial hub (switched to safe `idef.get("upkeep_per_lv", 0)` and `.get(...)` lookups on `idef`/`ic`), and added descriptive `"desc"` strings to `BuLogSystem.INDUSTRY_DEFS` (`ordnance` & `spares`) in `scripts/strategic/bulog_system.gd` so Defense Industry tooltips display live per-level bonuses cleanly. Verified via headless Godot 4.8 across all 4 bookmarks, all 7 Bureau tabs (`BuPers → BuLog` sequence), and all 3 `BuLogPanel` modes (`0` `SCRIPT ERROR`s).
- **Build 319 (`7aacf1e`):** Drifted Missile Pod 2D Spatial Clustering & Launch Origin Fix — replaced 1D cross-track-only pod grouping in `pod_ops.gd` (`_ignite_pod_group()`) with true 2D connected-component spatial clustering (`POD_CLUSTER_RADIUS = 14.0` hx) plus recursive dominant-axis bisection (`POD_CLUSTER_MAX_SPAN = 14.0` hx), so pods drifted far ahead of the fleet always spawn wave salvos directly at the forward pods instead of averaging down-range with newer rear pods near the ship; passed each pod cluster's actual average `base_vel` into `salvo_ops.gd` (`_spawn_pod_wave_salvo()`) for `drift_velocity` instead of the mother ship's current velocity; spatially clustered friendly `HOLD`/`MINEFIELD` cloud badges in `draw_pods()`; and widened `pod_wave` launch eruption zoom visibility (`px >= 0.45`) with forward-clamped Bezier curves and longer `1.25s` ignition streaks in `tactical_map_draw_ops.gd` and `pod_ops.gd`.
- **Build 318 (`37673ca`):** SITS `24v24–48v48` Tactical Stress, Balance & Performance QA Pass — ran headless Godot 4.8 stress & profiling benchmarks across `24v24 Titanic Wall of Battle`, `First Battle of Manticore (1921 PD)`, and synthetic `48v48` (96-ship, 568-salvo, 122-pod) Wall-of-Battle clashes (`0` runtime errors; `98/98` pod waves verified with `pod_origins`), then eliminated 4 major hot-path bottlenecks: deferred eager replay JSON serialization in `replay_ops.gd` (`cache_sealed_cycle()` `150.9→0.01 ms`), added `_mount_arc_specs()` mount-grouped pure-float heading searches in `playtest.gd` & `enemy_fire_ops.gd` (`48x _ai_plan` `177.9→22.8 ms`, `_best_broadside_heading` ~500x faster, `_sync_launch_spin` `14.1→5.6 ms`), and pre-bucketed live salvos by target & side in `countermissile_ops.gd` with hoisted ship-invariant CM lock lookups (`48x _ai_wedge` `11.5→0.12 ms`, `_auto_cm_respond` `10.3→0.86 ms`, `48x _ai_respond` `11.6→5.8 ms`, cutting `48v48` max tick spike `243→149 ms` and max Commit `250→162 ms` even at 568 active salvos).

---

## Explicitly Retired / Do Not Re-Add

- In-battle fleet resupply (logistics stays strictly on the 4X layer)
- Boards of Inquiry / Courts-Martial
- Institutional Doctrine
