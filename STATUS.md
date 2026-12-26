# Honor of the Fleet — Live Status Scoreboard

> **Single Source of Truth:** Every new Gemini or Antigravity chat reads **`AGENTS.md` + `STATUS.md`** first and updates **`STATUS.md` + `PROJECT_NOTES.md`** at the end of every build. Never duplicate backlog/status across other docs.

- **Live Build:** 335
- **Last Feature Commit:** Build 335 (`main` → `ssh-origin/main`)
- **Installed Assets:** `74/74` portraits · `19/19` hero plates · `52/52` ship sprites (100% faction × tier coverage; `52/52` hi-res `1024px`) · `4/4` intro paintings · `48` VHF CIC radio clips
- **Code Audit Status (168 files):** **0 Critical Bugs · 0 High Bugs · 0 High Perf · 0 Remaining Medium Perf · 0 Open Audit Findings** (Passes #1–#4 complete across Builds 309, 310, 315, 327)
- **Automated Gatekeeper:** `python3 tools/check_build.py` (checks build sync, LF/tabs, clean staging, Godot `--check-only`)

---

## In-Progress Handoff

- **Current Build & Commit:** **Build 335** (`7c2883f` on `main` & `ssh-origin/main`), working over Build 334 (`1663a55`).
- **Verified / Half-Done:**
  - **Nothing half-done** — all 4 approved 4X/VFX milestones + Build 335 refinement are complete, committed, and pushed.
  - **Build 335 (`7c2883f`) — Universal Fiscal Desperation Curve & Wormhole Junction Economic Gravity:** Verified (`check_build.py` passed, `738 passed / 0 failed` headless, Metal 4.0 GPU `bureau_diplomacy` & `strategic_4x` audit `0` script errors, `overflows=0`). Added Wormhole Junction transit tolls (`1.28×` base econ + `+18 Cr/mo`, scaled by blockade/occupation; `bulog_system.gd`), generalized `fiscal_desperation_info()` to **every** empire (`budget_ledger.gd`), added `junction_envy` & target-gravity weighting in Escalation Ladder and Domestic Bloc War Pressure (`diplomacy_system.gd`, `domestic_factions.gd`), and updated Diplomacy tooltips (`diplomacy_panel.gd`).
  - **Build 334 (`1663a55`) — 4X Economic Cause & Effect + Domestic Bloc War Pressure:** Verified (`738 passed / 0 failed`, GPU audit clean). Shipped bilateral Grievance/Casus Belli ledger, Tariff Squeeze, 4-step Escalation Ladder (`L0–L4`), Domestic Bloc War Pressure motions, and Diplomacy UI integration.
  - **Builds 331–333 (`9d475a6`, `ea97709`, `1c8e377`):** Shipped Honorverse combat VFX overhaul + Drills 3–4, crash fix + directional EM wavefronts + volumetric FBM nebulae / 4X battle map richness, massive terrain scaling, and scarce trade-driven pirates + Capture-for-Intel den hunt.
  - **Soundtrack Pre-Production — PAUSED per owner request:** Blueprint complete; no files created in `assets/audio/music/`.
- **Exact Next Step + Files to Touch:**
  - **Active Work Queue is 100% cleared (0 open items).** Pick any one of these clean next tasks in the fresh chat:
    1. **Diplomacy Bureau Vertical Height Polish** (`scripts/strategic/ui/diplomacy_panel.gd`): Tighten card/grid vertical budgets so the 3rd rival card (`Silesian Confederacy`) and bottom Coalition Bloc row (`Admiralty Board` / `Commons & Frontier Worlds`) fit cleanly inside `BureauDrawer` at `1920x1080` with zero bottom clipping (same style as Build 326's `BuPersPanel` fix).
    2. **ECM / PD / CM Combat VFX Polish Pass** (*Playtest Inbox item*; `scripts/ui/light_show_ops.gd`, `scripts/ui/tactical_map_draw_ops.gd`, `scripts/combat/countermissile_ops.gd`): Further refine directional EW arcs, intercept feel, and missile/CM clusters once live-tested.
    3. **Tiny Doc Sync** (`docs/MASTER_ROADMAP.md`): Fold Builds 330–335 into the completed-era archive (currently synced through Build 329).
- **Open Bugs / Decisions:**
  - **Minor pre-existing UI polish note:** In `bureau_diplomacy` at `1920x1080`, `scroll_violations=3` and slight bottom clipping on the 3rd rival card + bottom row of Coalition Bloc cards (logged above as next task #1; unrelated to Builds 334–335 logic).
  - **Soundtrack track (paused):** Resume when owner chooses to proceed with Suno/Udio takes or a fallback option (local M3 AI, CC-BY orchestral, or MIDI + FluidSynth).
  - **Untouched local file:** `data/rmn/daedalus_pilot.json` remains unstaged in working tree (do not stage unless explicitly requested).
  - **Pending live confirmation in Godot:** Build 321 (Drills 1–2, Swap Broadside, Wayfarer LAC bay); Build 329 (Orrery labels & 4 tie-in mechanics); Build 330 (Basilisk solid centered modal & `TUTORIALS`); Builds 331–333 (combat VFX, massive nebulae/asteroids, scarce trade-driven pirates & Capture-for-Intel den hunt); Builds 334–335 (universal fiscal desperation curve, Wormhole Junction transit tolls/target gravity, escalation ladder, Tariff Squeeze & domestic bloc war pressure).

---

## Playtest Inbox (Owner Notes)

Drop quick bugs, visual tweaks, or ideas here after running the game in Godot. Move to **Last 5 Builds** once shipped.

- **[Owner note — Future VFX Pass]:** Further polish ECM / PD / CM combat VFX (directional arcs, intercept feel, missile clusters) in a future pass after remaining 4X milestones.

---

## Active Work Queue

Routing tags: **`[Gemini · Small]`** = incremental single-area change · **`[Antigravity · Milestone]`** = multi-file refactor, shader/art pipeline, perf pass, or cross-system milestone.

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

- **Build 335:** Universal Fiscal Desperation Curve & Wormhole Junction Economic Gravity — added Wormhole Junction transit tolls (`1.28×` base econ + `+18 Cr/mo`, scaled by blockade/occupation; `bulog_system.gd`); generalized `BudgetLedger.fiscal_desperation_info()` so **any** empire facing deficits, thin reserves, debt, or lacking a Wormhole Junction climbs the desperation curve and drives expansionism (`budget_ledger.gd`, canonical Haven dole overhead only applies when not randomized & lacking a hub); weighted Escalation Ladder grievances, `junction_envy`, instigator selection, and Domestic Bloc War Pressure toward seizing wealthy **Wormhole Junction** holders (`diplomacy_system.gd`, `domestic_factions.gd`); and updated Diplomacy tooltips (`diplomacy_panel.gd`).
- **Build 334 (`1663a55`):** 4X Economic Cause & Effect + Domestic Bloc War Pressure — added the Calder/Haven fiscal desperation curve (`budget_ledger.gd`), persistent bilateral `grievances`, `escalation_levels`, `tariff_squeezes`, and `bloc_motion_cooldowns` (`strategic_state.gd`), the 4-step Escalation Ladder (`L0 Normal → L1 Economic Strain → L2 Tariff Squeeze → L3 Border Crisis → L4 Open War`) replacing random AI war rolls (`diplomacy_system.gd`), punitive Tariff Squeeze penalties (`bulog_system.gd`, `trade_lanes.gd`) & espionage grievances (`oni_system.gd`), preload-free Domestic Bloc War Pressure driving Hawk/Protectionist parliamentary motions (`domestic_factions.gd`), and compact no-scroll Diplomacy UI integration (`diplomacy_panel.gd`: live Escalation/Grievance line + rich hover tooltip, `Tariffs`/`End Tariffs` toggle, `bloc_war_motion` inbox cards, and Fiscal/Hawk politics pills).
- **Build 333 (`1c8e377`):** Massive Battlespace Terrain Scaling + Scarce Trade-Driven Pirates & Capture-for-Intel Den Hunt — enlarged procedural 4X and key scenario nebulae & asteroid fields (`2×–2.5×` radii, area-scaled dust/boulders/shards, larger solid rock LOS occluders; `battle_carryover.gd`, `scenario_data.gd`, `scenario_runtime.gd`, `tactical_terrain_ops.gd`); reduced Day-1 pirate spawns to 1 scarce 2-ship pack (`2` on large random maps) and tied fleet caps, spawn timers, and monthly escalation directly to the Galactic Trade-Wealth Index (`pirate_ops.gd`, `strategic_state.gd`, `frontier_ops.gd`); made pirate AI elusive hit-and-fade commerce raiders (`patrol_ops.gd`, `civilian_traffic.gd`); and implemented the **Capture-for-Intel Pirate Den Hunt** requiring captured pirate ships to decrypt nav-logs → triangulate 3 candidate systems with `DEN SUSPECT ?` Galaxy Map reticles → `Investigate System` / `Interrogate Crew (75 Cr)` / second capture to unmask bases (gating legacy auto-discovery bypasses across `patrol_ops.gd`, `civilian_traffic.gd`, `bures_system.gd`, `oni_system.gd`, `empire_ai.gd`, plus ONI Den Hunt strip in `oni_panel.gd` and capture tip in `strategic_bridge_ops.gd`).
- **Build 332 (`ea97709`):** `playtest.gd` Crash Fix, Honorverse EW Wavefront VFX & 4X Battle Map Richness / Volumetric Terrain — hardened empty/missing Dictionary `id` accesses across `playtest.gd` and `salvo_ops.gd` (fixing `Invalid access to property or key 'id'` crash); replaced the multicolored spinning polygon ECM/PD/CM light show with directed EM jamming wavefront arcs, radar-static ticks, spoofed veer-off fizzles, and smooth circular intercepts (`light_show_ops.gd`); and completed Milestone #3: baked FBM volumetric nebulae with wispy domain-warped tendrils & subtle counter-drift, fixed `_get_asteroid_cluster_data()` (`radii`/`rotation_deg`) and density-scaled asteroid clusters + ship-cleared solid rock LOS occluders (`scenario_runtime.gd`, `tactical_terrain_ops.gd`), expanded Orrery-anchored multi-feature 4X terrain & scenery (`battle_carryover.gd`, `battlespace_backdrop.gd` with `toxic_venusian`, `crimson_dusk`, secondary moons, 12 faction-weighted palettes, denser city lights, richer deep-space presence), and wired full terrain combat modifiers (`scenario_data.gd`, `sensor_contact_ops.gd`, `beam_ops.gd`).
- **Build 331 (`9d475a6`):** Honorverse Combat VFX Overhaul + Tutorial Drills 3 & 4 — upgraded Countermissiles into proportional multi-missile volleys (`2..12` smaller missiles in V-chevron formations scaled to incoming salvo size and surviving launcher boxes) with curled smoke plumes and archived fading wakes (`countermissile_ops.gd`, `tactical_map_draw_ops.gd`, `light_show_ops.gd`); added canon standoff **bomb-pumped X-ray laser warhead** detonations (nuclear pinch flash + 4-lance X-ray laser sheaf + sidewall vs molten hull impact flashes); replaced static PD tracers with a rapid multi-cluster **laser-cluster PD strobe web** (tiny cyan/amber-white laser beams lancing at missiles + 4-point diamond intercept bursts on kills); overhauled **EW Jammer bursts** into multi-ring crackling EMP lightning + ionized chaff motes with broken static interference rings on fouled ships (`playtest.gd`, `tactical_map_draw_ops.gd`); and added **Tutorial Drills 3 & 4** (`Nebula & Asteroid LOS Ambush`, `Layered Defense, EW & Laser Heads`) under `TUTORIALS`.

---

## Explicitly Retired / Do Not Re-Add

- In-battle fleet resupply (logistics stays strictly on the 4X layer)
- Boards of Inquiry / Courts-Martial
- Institutional Doctrine
