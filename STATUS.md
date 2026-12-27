# Honor of the Fleet — Live Status Scoreboard

> **Single Source of Truth:** Every new Gemini or Antigravity chat reads **`AGENTS.md` + `STATUS.md`** first and updates **`STATUS.md` + `PROJECT_NOTES.md`** at the end of every build. Never duplicate backlog/status across other docs.

- **Live Build:** 342
- **Last Feature Commit:** Build 342 (`main` → `ssh-origin/main`)
- **Installed Assets:** `74/74` portraits · `19/19` hero plates · `52/52` ship sprites (strict `1024px` max edge) · `4/4` ordnance sprites (`1024px`) · `3/3` terrain sprites (`1024×1024`) · `4/4` intro paintings · `48` VHF CIC radio clips · `16` mastered orchestral soundtrack tracks (`3 Intro`, `5 4X`, `8 Battle`; `assets/music/*.mp3`)
- **Code Audit Status (168 files):** **0 Critical Bugs · 0 High Bugs · 0 High Perf · 0 Remaining Medium Perf · 0 Open Audit Findings** (Passes #1–#4 complete across Builds 309, 310, 315, 327)
- **Automated Gatekeeper:** `python3 tools/check_build.py` (checks build sync, LF/tabs, clean staging, Godot `--check-only`)

---

## In-Progress Handoff

- **Current Build & Commit:** **Build 342 (`9c1995f`)** on `main` & `ssh-origin/main` (pushed cleanly).
- **Verified / Half-Done:**
  - **Build 342 (`9c1995f`) — Complete & Pushed:** Verified via `tools/check_build.py` and `scripts/tests/headless_tests.gd` (`738 passed, 0 failed`). Live Godot playtest confirmed Escape → Quick Skirmish Watch & Learn activation and Battle of Basilisk Beat 2 live beam exchange (both ships exchanged fire, `HMS Fearless` survived), **but** Basilisk Beats 3–4 desynced from what was happening on screen.
  - **Root Cause Identified (Handing Off to Antigravity):** Live playtesting exposed a fundamental SITS ship-maneuvering physics mismatch vs. the Honorverse books. In `scripts/playtest.gd`, wedge rolling is fast (`WEDGE_ROLL_BASE = 12.0`, ~1.3–2.0s), but **hull yaw/turning** uses `BASE_TURN_DEG = 8.0°/s` divided by `(1.0 + speed / SPEED_KNEE)` (`SPEED_KNEE = 2.0`), while Build 226 lifted `max_speed` 2.3× (`top_thrust * 1.15`). At combat speeds (4–6 hex/s), cruisers turn at only ~2.5°–3.5°/s (20–28s to snap a 75° broadside; 50–65s to come about 180°), behaving like ocean ships with rudder drag instead of Honorverse starships whose hull pivot/roll is independent of linear velocity while momentum carries the flight vector. In addition, `ShowcaseDirector` beats currently advance on fixed cycle timers instead of tactical range/event triggers.
- **Exact Next Step + Files to Touch:**
  - **Immediate Next Milestone (`[Antigravity · Milestone]`):** **Honorverse Ship Maneuvering & Pivot/Inertia Overhaul + Event-Triggered Showcase Beats** — start with a design discussion with Erik before coding.
    - Primary files: `scripts/playtest.gd` (lines 204–205, 1431–1432, 3449–3455, 6229–6295), `scripts/combat/ship_motion.gd`, `scripts/combat/engineering_ops.gd`, `scripts/combat/enemy_fire_ops.gd`, `scripts/combat/formation_ops.gd`, `scripts/scenarios/showcase_director.gd`.
  - **Queued After Maneuvering Overhaul:** **Major Portrait Roster Expansion (`74 → 150+` Portraits)** (at least doubling the current 74-portrait library across all empires, minor polities, civilians, and pirates).
  - Optional Playtest Inbox item: **ECM / PD / CM Combat VFX Polish Pass** (`scripts/ui/light_show_ops.gd`, `scripts/ui/tactical_map_draw_ops.gd`, `scripts/combat/countermissile_ops.gd`).
- **Open Bugs / Decisions:**
  - **Design Decision (Antigravity):** How to decouple hull pivot/yaw rate from linear speed (and scale by hull class `DD/CL/CA/BC/DN/SD` + pivot damage) while keeping authentic Newtonian velocity inertia (`max_accel`), ensuring AI broadside/pursuit logic, formation turns, and UI turn-time estimates stay coherent, and upgrading `ShowcaseDirector` to event/range-triggered beats.
  - **Temp raw backup:** `/tmp/hf_music_raw_backup` holds copies of the 10 original Build 337 raw MP3s plus the 6 Build 339 raw MP3s if needed before reboot.
  - **Live Godot Verification:** Builds 340–342 partially verified in Godot (Watch & Learn Basilisk Beats 3–4 awaiting Maneuvering Overhaul + event-triggered beats; all builds through Build 339 confirmed live).

---

## Playtest Inbox (Owner Notes)

Drop quick bugs, visual tweaks, or ideas here after running the game in Godot. Move to **Last 5 Builds** once shipped.

- **[Owner note — Future VFX Pass]:** Further polish ECM / PD / CM combat VFX (directional arcs, intercept feel, missile clusters) in a future pass after remaining 4X milestones.

---

## Active Work Queue

Routing tags: **`[Gemini · Small]`** = incremental single-area change · **`[Antigravity · Milestone]`** = multi-file refactor, shader/art pipeline, perf pass, or cross-system milestone.

- [ ] **[Antigravity · Milestone]** **Honorverse Ship Maneuvering & Pivot/Inertia Overhaul + Event-Triggered Showcase Beats** — Decouple hull yaw/pivot speed from linear velocity (replacing the `BASE_TURN_DEG = 8.0 / (1 + speed / 2.0)` rudder-drag bottleneck in `playtest.gd` with Honorverse-authentic fast hull pivoting/rolling + real Newtonian flight-vector momentum scaled by hull class), tune AI/formation handling, and convert `ShowcaseDirector` beats from fixed cycle timers to tactical event/range triggers so book spectacles like Battle of Basilisk stay tightly synced.
- [x] **[Antigravity · Milestone]** **Automated "Watch & Learn" Guided Showcase Scenarios** — *(Done Builds 341–342)* Pure `RefCounted` `ShowcaseDirector` + zero-scrollbar `ShowcaseOverlay` under Quick Battle `WATCH (6)` with 3 System Lessons and 3 Famous Book Battle Spectacles, pause-and-read tactical beats (`What's Happening` + `How to Pull It Off`), automated friendly tactical pilot, `Continue ▶` / `Space` advance, `1×`/`2×` speed, and one-click **Take Command** anytime.
- [ ] **[Antigravity · Milestone]** **Major Portrait Roster Expansion (`74 → 150+` Portraits)** — At least double the `320×400` WEBP chiaroscuro portrait roster across all empires (`manticore`, `haven`, `andermani`, `silesia`, `solarian`, `polities`, `civilians`, `pirates`) so fleet COs, admirals, and political actors rarely repeat across long 4X campaigns.
- [x] **[Antigravity · Milestone]** **Asymmetric 4-Empire Identity & Doctrine Overhaul** — *(Done Build 340)* Distinct strategic strengths, trade-offs, and signature levers for Manticore, Haven, Andermani, and Silesia via `empire_identity.gd` across Diplomacy, Minor Polities, BuLog, BuShips, BuRes, BuPers, ONI, Conquest, and Domestic Factions, surfaced cleanly in New Campaign, Budget, BuShips, BuRes, BuLog, and ONI panels.
- [x] **[Antigravity · Milestone]** **4X Economic Cause & Effect + Domestic Bloc War Pressure** — *(Done Build 334)* Calder/Haven fiscal desperation curve, visible Casus Belli / Grievance ledger, 4-step Escalation Ladder (`Normal → Economic Strain → Tariff Squeeze → Border Crisis → Open War`), Tariff Squeeze trade penalties, and **Domestic Blocs actively pressuring governments toward war** (Admiralty/Hawks/Protectionists pushing Parliamentary/Senate war motions & sanctions when grievances mount; `budget_ledger.gd`, `strategic_state.gd`, `diplomacy_system.gd`, `bulog_system.gd`, `trade_lanes.gd`, `oni_system.gd`, `domestic_factions.gd`, `diplomacy_panel.gd`).
- [x] **[Antigravity · Milestone]** **Scarce Trade-Driven Pirates + Capture-for-Intel Den Hunt** — *(Done Build 333)* Reduced Day-1 spawns (`3×3` → 1 scarce 2-ship raider pack; 2 on large random maps), tied pirate count/interval/escalation to the Galactic Trade-Wealth Index, tightened hit-and-fade evasion AI, and required **capturing at least one pirate ship** (nav-log clue → 3 candidate systems with `DEN SUSPECT ?` reticles → `Investigate System` sweep / `Interrogate Crew` / cross-triangulate → unmask base; `strategic_state.gd`, `pirate_ops.gd`, `frontier_ops.gd`, `patrol_ops.gd`, `civilian_traffic.gd`, `bures_system.gd`, `oni_system.gd`, `oni_panel.gd`, `strategic_map_ui.gd`).
- [x] **[Antigravity · Milestone]** **4X Battle Map Richness & Volumetric Terrain** — *(Done Build 332)* Orrery-anchored scenery (planetary limbs, ringed horizons, `toxic_venusian`/`crimson_dusk` themes, secondary moons, 12 faction-weighted palettes), multi-feature procedural 4X terrain, FBM volumetric nebulae + fixed/denser multi-cluster asteroid fields & solid rock occluders degrading LOS, sensor reach, beam scatter/accuracy, and missile MQL (`battle_carryover.gd`, `battlespace_backdrop.gd`, `tactical_terrain_ops.gd`, `scenario_runtime.gd`, `scenario_data.gd`, `sensor_contact_ops.gd`, `beam_ops.gd`).
- [x] **[Antigravity · Milestone]** **Honorverse Combat VFX Overhaul + Tutorial Drills 3 & 4** — *(Done Build 331)* Standoff **bomb-pumped X-ray laser warheads** (pinch flash + sheaf of X-ray laser lances), **proportional multi-countermissile volleys** rendered as smaller missiles with smoke plumes (scaled to incoming salvo size within ship launcher caps), tiny **laser-cluster PD beams** lancing at missiles, crackling static/chaff **EW jammer bursts**, plus **Tutorial Drill 3 (Nebula & Asteroid LOS Ambush)** and **Tutorial Drill 4 (Layered CM/PD/EW & Laser Heads)** under `TUTORIALS` (`countermissile_ops.gd`, `tactical_map_draw_ops.gd`, `light_show_ops.gd`, `playtest.gd`, `scenario_data.gd`).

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

- **Build 342:** Watch & Learn Basilisk Beam-Charge & Escape Quick Skirmish Fix — updated `ShowcaseDirector` (`scripts/scenarios/showcase_director.gd`) and `playtest.gd` with `prepare_battle()` (unmasking `PNS Sirius (Q-Ship)`, disabling anachronistic Book-6 Wayfarer LACs, applying initial closing velocity), calibrated starting distances (`62` hexes for Basilisk, `110–135` hexes for other showcases), and proportional `tick_guidance()` beam-range intercept with `>= 35°` sidewall protection so `HMS Fearless` closes to range-3 beam duels (`min_dist=2.05` hexes verified in headless physics); wired `strategic_bridge_ops._on_deploy_confirmed()` to start `ShowcaseDirector` + `ShowcaseOverlay` when launching Watch & Learn scenarios from **Escape → Quick Skirmish** (`738 passed / 0 failed`).
- **Build 341 (`0dad0db`):** Automated "Watch & Learn" Guided Showcase Scenarios — created pure `RefCounted` `ShowcaseDirector` (`scripts/scenarios/showcase_director.gd`) and zero-scrollbar `ShowcaseOverlay` (`scripts/ui/showcase_overlay.gd`), wired into `scenario_data.gd`, `main_menu_overlay.gd` (`WATCH (6)` category under Quick Battle), `strategic_bridge_ops.gd`, and `playtest.gd`. Ships 6 curated automated showcases (3 **System Lessons** and 3 **Famous Book Battles**) with pause-and-read tactical beats, automated friendly fleet pilot, `1×`/`2×` speed, and one-click **Take Command** (`738 passed / 0 failed`, `overflows=0`).
- **Build 340 (`bc85a21`):** Asymmetric 4-Empire Identity & Doctrine Overhaul — created pure `RefCounted` `EmpireIdentity` (`scripts/strategic/empire_identity.gd`) defining distinct strategic doctrines and trade-offs for all 4 playable empires wired across `diplomacy_system.gd`, `minor_polities.gd`, `bulog_system.gd`, `buships_system.gd`, `bures_system.gd`, `bupers_system.gd`, `oni_system.gd`, `conquest_system.gd`, `domestic_factions.gd`, and `strategic_state.gd`, plus signature **Hire Privateer Squadron** (BuShips) and **License Foreign Tech (+45 RP)** (BuRes) for Silesia and doctrine badges/tooltips across New Campaign, Budget, BuLog, and ONI (`738 passed / 0 failed`).
- **Build 339 (`7190a41`):** Master & Integrate 6 New Soundtrack Tracks (16 Total) + Roman Numeral Suffixes — mastered all 6 newly added untracked MP3s to the Build 337 EBU R128 standard (`-16.0 LUFS / -1.5 dBTP`, `23.10 → 20.94 MB`) without touching the 10 committed tracks; added `--only-untracked` to `tools/prepare_music.py`; normalized ` (2)`–` (5)` suffixes to Roman numerals in `music_manager.gd` (`MUSIC_TRACKS_CHECK total=16 loaded_ok=16`, `738 passed / 0 failed`).
- **Build 338 (`ba68f42`):** `1024px` Ordnance & Terrain Sprites, Unified Sprites vs. Vector Toggle & 4 Ship Sprite Upscales — upgraded terrain sprites to `1024×1024`, added 4 painted `1024px` ordnance sprites via `ordnance_sprite_library.gd`, gated tactical terrain sprites vs. crisp vector polygons, renamed Settings `Tactical Graphics`, and upscaled the final 4 under-1024px ship sprites to strict `1024px` max edge.

---

## Explicitly Retired / Do Not Re-Add

- In-battle fleet resupply (logistics stays strictly on the 4X layer)
- Boards of Inquiry / Courts-Martial
- Institutional Doctrine
