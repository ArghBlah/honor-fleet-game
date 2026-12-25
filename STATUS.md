# Honor of the Fleet — Live Status Scoreboard

> **Single Source of Truth:** Every new Gemini or Antigravity chat reads **`AGENTS.md` + `STATUS.md`** first and updates **`STATUS.md` + `PROJECT_NOTES.md`** at the end of every build. Never duplicate backlog/status across other docs.

- **Live Build:** 321
- **Last Feature Commit:** Build 321 (`main` → `ssh-origin/main`)
- **Installed Assets:** `74/74` portraits · `19/19` hero plates · `52/52` ship sprites (100% faction × tier coverage; `52/52` hi-res `1024px`) · `4/4` intro paintings · `48` VHF CIC radio clips
- **Code Audit Status (168 files):** **0 Critical Bugs · 0 High Bugs · 0 High Perf · 0 Remaining Medium Perf** (Medium/Low bug & code cleanup remaining)
- **Automated Gatekeeper:** `python3 tools/check_build.py` (checks build sync, LF/tabs, clean staging, Godot `--check-only`)

---

## In-Progress Handoff

- **Current Build & Commit:** **Build 321** (pending push on `main` → `ssh-origin/main`; clean working tree except untouched `M data/rmn/daedalus_pilot.json` — never commit or revert it).
- **Verified / Half-Done:**
  - **Build 321 — Guided Drill Objectives HUD, Swap Broadside (180° Fresh Sidewall), Wayfarer Hidden LAC Bay & Quick Play Drills 1–2:** Complete and verified in headless Godot 4.8 (`0` `SCRIPT ERROR`s); `python3 tools/check_build.py` passed 4/4. Awaiting live Godot playtest confirmation of Quick Play Drills 1 & 2 (`drill_fresh_broadside` and `drill_qship_ambush`).
  - **Build 320 (`802e716`) — BuLog Tab-Switch Crash Fix:** Complete and verified in headless Godot 4.8 (`0` `SCRIPT ERROR`s). Awaiting live playtest confirmation in Godot.
  - **Build 319 (`7aacf1e`) — Drifted Missile Pod 2D Spatial Clustering & Launch Origin Fix:** Complete and verified in headless Godot 4.8. Awaiting live visual confirmation in Godot.
  - Nothing is half-done on disk.
- **Exact Next Step + Files to Touch:**
  - Live-verify Build 321 Quick Play Drills 1 & 2 (`Drill: Roll Ship & Fresh Broadside` and `Drill: Wayfarer Q-Ship & Hidden LACs`), Swap Broadside right-click menu & sidewall-aware heading tie-break, and Wayfarer's disguise-locked 2-squadron LAC bay in Godot (plus Build 319/320 visuals), and address any playtest findings first.
  - Otherwise, continue the remaining queued item: **Remaining Medium & Low Code Review Cleanup (`Build 305+`)** — audit/clear the next batch of verified Medium/Low items across `scripts/` (checking `STATUS.md` + `PROJECT_NOTES.md` and running `python3 tools/check_build.py` before committing).
- **Open Bugs / Decisions:**
  - **Pending visual confirmation:** Build 321 Quick Play Drills 1 & 2 (`scripts/scenarios/{scenario_runtime,scenario_data}.gd`), Swap Broadside (`scripts/combat/ship_menu_ops.gd`, `scripts/playtest.gd`), and Wayfarer Hidden LAC Bay (`data/rmn/wayfarer_q_pilot.json`, `scripts/combat/lac_ops.gd`), plus Build 319 drifted-pod visuals and Build 320 BuLog panel.
  - **Known untouched local file:** `data/rmn/daedalus_pilot.json` is intentionally modified locally — exclude from all commits.
  - **Optional tech debt (unscheduled):** `scripts/tests/headless_tests.gd` has 36 stale API test failures from older builds if the owner ever wants that legacy test harness modernized.

---

## Playtest Inbox (Owner Notes)

Drop quick bugs, visual tweaks, or ideas here after running the game in Godot. Move to **Last 5 Builds** once shipped.

- **[Future Discussion] Next Visual Polish Pass:** Plan and scope the next visual polish pass across SITS battlespace VFX/readability and 4X galaxy map / orrery presentation (coordinate with upcoming SITS/4X tactical builds — e.g., Bow-Wall shimmer, Wedge Interposition deflection arcs, Wormhole Lockout barrier rings — plus live confirmation of Build 319 drifted pod launch streaks).

---

## Active Work Queue

Routing tags: **`[Gemini · Small]`** = incremental single-area change · **`[Antigravity · Milestone]`** = multi-file refactor, shader/art pipeline, perf pass, or cross-system milestone.

- [x] **[Antigravity · Milestone]** **26-Sprite `1024px` Legacy Remaster** — ~~Wave 3A: 7 RMN Manticore hulls~~ *(Done Build 312)* · ~~Wave 3B: 11 Haven/Andermani/Silesia core hulls~~ *(Done Build 313)* · ~~Wave 3C: 8 Stations/Misc/Pirates~~ *(Done Build 314 — `52/52` hi-res `1024px` complete!)*.
- [x] **[Antigravity · Milestone]** **Build 304 — Remaining Medium Performance Pass** — 4X map `_draw()` texture caching & dispatch bar rebuild guards (`strategic_map_ui.gd`, `dispatch_bubble_bar.gd`), `diplomacy_panel.gd` duplicate refreshes + subtab gating, `CicWidgetsType.clear_children()` across Bureau panels & modals, single-source Dijkstra (`strategic_state.gd`, `patrol_ops.gd`), `fleet_power()` custom-design cache, plus `lac_ops`, `countermissile_ops`, `sensor_contact_ops`, `tactical_hud_ops`, and `main_menu_overlay` Medium Perf items.
- [ ] **[Gemini · Incremental]** **Build 305+ — Remaining Medium & Low Code Review Cleanup** — Systematically clear verified Medium Bug & Low items from the Build 299 audit in small focused builds.
- [x] **[Gemini · Small]** **4X Right-Click Menu Cleanup (Critic Fix #3)** — Grouped secondary fleet/system right-click commands into native `Special Ops ▸` and `Fleet Doctrine ▸` sub-menus in `strategic_map_ui.gd`.
- [x] **[Antigravity · Milestone]** **ONI / Espionage & Mesan Shadow-Ops** — Deepened counter-intel, disinformation/mole-hunt espionage, and Mesan Alignment covert cell destabilization + exposure inside existing ONI & Diplomacy views (zero new top-level Bureaus, zero scrollbars).
- [x] **[Antigravity · Milestone]** **Solarian League & Late-War Endgame** — Full SLN Frontier Fleet & OFS escalation arcs (`solarian_crisis.gd`), Talbott Cluster annexation plebiscite & 3-Act Galactic Event crisis, 1919/1921 PD Grand Alliance coalition diplomacy (+6% joint BuRes R&D per ally, tariff offset), and Diplomacy Solarian sub-tab.
- [x] **[Gemini · Incremental]** **Final 4X + SITS Balance & 4-Bookmark QA Pass** — Completed across Builds 316–318 (`1900 / 1905 / 1919 / 1921 PD` 4X 3-year QA & balance, defense industry/yard charter & frontier claim tuning, and `24v24–48v48` SITS tactical stress & hot-path optimization pass).

---

## Last 5 Builds

*(Older build history: Builds 181–298 in `PROJECT_NOTES.md`, Builds 1–180 in `docs/archive/BUILD_HISTORY_ARCHIVE.md`.)*

- **Build 321:** Guided Drill Objectives HUD, Swap Broadside (180° Fresh Sidewall), Wayfarer Q-Ship Hidden LAC Bay & Quick Play Drills 1–2 — added validated `sidewall_lost` ship overrides, optional `guided_steps` auto-evaluation with cyan CIC completion callouts, and a compact no-scroll `TACTICAL DRILL` checklist inside `scenario_runtime.gd`; upgraded `_best_broadside_heading()` in `playtest.gd` to tie-break on surviving sidewall boxes before turn angle and added right-click `Swap Broadside (180° Fresh Sidewall)` (`MENU_SWAP_BROADSIDE`) in `ship_menu_ops.gd` & `playtest.gd`; equipped `wayfarer_q` (`data/rmn/wayfarer_q_pilot.json` & `buships_system.gd`) with an Era-1 concealed 2-squadron `basic_lac` bay sealed while disguised (`lac_ops.gd` + `_refresh_lac_controls()` / `_trigger_qship_unmask()`); and appended Quick Play Drills `drill_fresh_broadside` and `drill_qship_ambush` to `scenario_data.gd`.
- **Build 320 (`802e716`):** BuLog Tab-Switch Crash Fix (`upkeep_cr` → `upkeep_per_lv`) — fixed `Invalid access to property or key 'upkeep_cr' on a base object of type 'Dictionary'` in `scripts/strategic/ui/bulog_panel.gd` (`_refresh_production()`) when opening BuLog on any empire with an industrial hub (switched to safe `idef.get("upkeep_per_lv", 0)` and `.get(...)` lookups on `idef`/`ic`), and added descriptive `"desc"` strings to `BuLogSystem.INDUSTRY_DEFS` (`ordnance` & `spares`) in `scripts/strategic/bulog_system.gd` so Defense Industry tooltips display live per-level bonuses cleanly. Verified via headless Godot 4.8 across all 4 bookmarks, all 7 Bureau tabs (`BuPers → BuLog` sequence), and all 3 `BuLogPanel` modes (`0` `SCRIPT ERROR`s).
- **Build 319 (`7aacf1e`):** Drifted Missile Pod 2D Spatial Clustering & Launch Origin Fix — replaced 1D cross-track-only pod grouping in `pod_ops.gd` (`_ignite_pod_group()`) with true 2D connected-component spatial clustering (`POD_CLUSTER_RADIUS = 14.0` hx) plus recursive dominant-axis bisection (`POD_CLUSTER_MAX_SPAN = 14.0` hx), so pods drifted far ahead of the fleet always spawn wave salvos directly at the forward pods instead of averaging down-range with newer rear pods near the ship; passed each pod cluster's actual average `base_vel` into `salvo_ops.gd` (`_spawn_pod_wave_salvo()`) for `drift_velocity` instead of the mother ship's current velocity; spatially clustered friendly `HOLD`/`MINEFIELD` cloud badges in `draw_pods()`; and widened `pod_wave` launch eruption zoom visibility (`px >= 0.45`) with forward-clamped Bezier curves and longer `1.25s` ignition streaks in `tactical_map_draw_ops.gd` and `pod_ops.gd`.
- **Build 318 (`37673ca`):** SITS `24v24–48v48` Tactical Stress, Balance & Performance QA Pass — ran headless Godot 4.8 stress & profiling benchmarks across `24v24 Titanic Wall of Battle`, `First Battle of Manticore (1921 PD)`, and synthetic `48v48` (96-ship, 568-salvo, 122-pod) Wall-of-Battle clashes (`0` runtime errors; `98/98` pod waves verified with `pod_origins`), then eliminated 4 major hot-path bottlenecks: deferred eager replay JSON serialization in `replay_ops.gd` (`cache_sealed_cycle()` `150.9→0.01 ms`), added `_mount_arc_specs()` mount-grouped pure-float heading searches in `playtest.gd` & `enemy_fire_ops.gd` (`48x _ai_plan` `177.9→22.8 ms`, `_best_broadside_heading` ~500x faster, `_sync_launch_spin` `14.1→5.6 ms`), and pre-bucketed live salvos by target & side in `countermissile_ops.gd` with hoisted ship-invariant CM lock lookups (`48x _ai_wedge` `11.5→0.12 ms`, `_auto_cm_respond` `10.3→0.86 ms`, `48x _ai_respond` `11.6→5.8 ms`, cutting `48v48` max tick spike `243→149 ms` and max Commit `250→162 ms` even at 568 active salvos).
- **Build 317 (`b7b2123`):** 4-Bookmark QA & Balance Pass #2 (AI Frontier Expansion, Claim Station Cost Rebalance & AI Defense Industry/Charter Tuning) — ran 3-year (`1,095`-day) headless QA across all 4 bookmarks (4,380 simulated days, 0 runtime errors), fixing two blockers that kept AI frontier expansion at 0 systems: rebalanced Claim Space Station costs (`2400→750 Cr`, `480→160 Spares`, `360→180d`) so claims fit within starting empire depot spares caps (`360–500`), tagged dispatched AI claim fleets (`ai_claim_target`) in `frontier_ops.gd` with Priority 1.5 execution + active claim guard in `empire_ai.gd`, and tuned AI Tier-2 shipyard, Private Yard Charter, and Defense Industry thresholds in `buships_system.gd` (`2400→1400 Cr`, `1400→950 Cr`, `1800→1050 Cr`).
- **Build 316 (`5957454`):** 4-Bookmark QA & Balance Pass #1 (Mesan Cell Spawning Fix, Sensor Net Upkeep Rebalance & Late-War Mobilization Budgets) — ran 365-day headless QA simulations across all 4 historical bookmarks (`1900 / 1905 / 1919 / 1921 PD`), fixing a silent array-aliasing bug in `oni_system.gd` (`ensure_mesa_shadow()` replacing `ms["cells"]` mid-`_spawn_mesa_cell()`) that prevented Mesan Shadow Cells from ever persisting; rebalanced `SensorNetSystem.TIER_DEFS` monthly upkeep (`8/20/42 → 3/7/14 Cr/mo`) so starting sensor nets no longer push all major empires into structural Day-0 deficit; and added `budget_mult` wartime mobilization scaling (`0.94x / 1.00x / 1.22x / 1.32x`) in `campaign_bookmarks.gd` so late-war capital fleets start fiscally healthy with 0 AI bankruptcies across all 4 bookmarks.

---

## Explicitly Retired / Do Not Re-Add

- In-battle fleet resupply (logistics stays strictly on the 4X layer)
- Boards of Inquiry / Courts-Martial
- Institutional Doctrine
