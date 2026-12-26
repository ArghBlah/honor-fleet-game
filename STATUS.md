# Honor of the Fleet — Live Status Scoreboard

> **Single Source of Truth:** Every new Gemini or Antigravity chat reads **`AGENTS.md` + `STATUS.md`** first and updates **`STATUS.md` + `PROJECT_NOTES.md`** at the end of every build. Never duplicate backlog/status across other docs.

- **Live Build:** 332
- **Last Feature Commit:** Build 332 (`main` → `ssh-origin/main`)
- **Installed Assets:** `74/74` portraits · `19/19` hero plates · `52/52` ship sprites (100% faction × tier coverage; `52/52` hi-res `1024px`) · `4/4` intro paintings · `48` VHF CIC radio clips
- **Code Audit Status (168 files):** **0 Critical Bugs · 0 High Bugs · 0 High Perf · 0 Remaining Medium Perf · 0 Open Audit Findings** (Passes #1–#4 complete across Builds 309, 310, 315, 327)
- **Automated Gatekeeper:** `python3 tools/check_build.py` (checks build sync, LF/tabs, clean staging, Godot `--check-only`)

---

## In-Progress Handoff

- **Current Build & Commit:** **Build 332**, working over Build 331 (`9d475a6`).
- **Verified / Half-Done:**
  - **Build 332 — `playtest.gd` Crash Fix, Honorverse EW Wavefront VFX & 4X Battle Map Richness / Volumetric Terrain:** Hardened empty/missing `id` Dictionary reads across `playtest.gd` & `salvo_ops.gd` (eliminating `Invalid access to property or key 'id'` crash); replaced multicolored spinning polygon ECM/PD/CM light-show VFX with directed EM jamming wavefront arcs, spoofed veer-off fizzles, and smooth circular intercepts (`light_show_ops.gd`); and shipped Milestone #3 — FBM volumetric nebulae with soft tendrils & counter-drift, fixed & density-scaled asteroid fields + denser ship-cleared solid rock LOS occluders, Orrery-anchored multi-feature 4X terrain generation, 2 new planet themes (`toxic_venusian`, `crimson_dusk`) + secondary moons + 12 faction-weighted nebula palettes, and full terrain combat modifiers (dense LOS blocking, nebula/asteroid missile MQL penalties, and beam scattering).
  - **Build 331 (`9d475a6`) — Honorverse Combat VFX Overhaul + Tutorial Drills 3 & 4:** Implemented proportional multi-CM volleys (`2..12` smaller missiles with curled smoke plumes), standoff bomb-pumped X-ray laser warhead detonations, rapid laser-cluster PD strobe webs (with 4-point diamond kill pops), crackling multi-ring EW bursts + fouled-ship static shimmer, and **Tutorial Drills 3 & 4** under `TUTORIALS`.
  - **Build 330 (`6298db6`) — Centered Solid Merchant Inspection Modal, Civilian Spaceships & Quick Battle `TUTORIALS` Category:** Complete and verified on Metal 4.0 GPU screenshots.
  - **Soundtrack Pre-Production — PAUSED per owner request:** Blueprint complete; paused with no files created in `assets/audio/music/`.
- **Exact Next Step + Files to Touch:**
  - Next queued milestones under **Active Work Queue**: `#1 4X Economic Cause & Effect + Domestic Bloc War Pressure` and `#2 Scarce Trade-Driven Pirates + Capture-for-Intel Den Hunt`.
- **Open Bugs / Decisions:**
  - **Soundtrack track (paused):** Resume when owner chooses to proceed with Suno/Udio takes or a fallback option (local M3 AI, CC-BY orchestral, or MIDI + FluidSynth).
  - **Pending live confirmation:** Build 321 Drills 1–2 / Swap Broadside / Wayfarer LAC Bay; Build 329 Orrery labels & 4 tie-in mechanics; Build 330 Basilisk inspection modal, civilian spaceships & `TUTORIALS` tab; Build 331 Bomb-Pumped X-Ray Lasers, Multi-CM smoke plumes, Laser-Cluster PD beams, crackling EW bursts & Drills 3–4; Build 332 `id` crash fix, new directional EW wavefronts (no spinning polygons), volumetric nebulae, denser asteroids & 4X scenery.

---

## Playtest Inbox (Owner Notes)

Drop quick bugs, visual tweaks, or ideas here after running the game in Godot. Move to **Last 5 Builds** once shipped.

*(Inbox clear — approved future items moved into **Active Work Queue** below; Quick Battle `TUTORIALS` split, civilian spaceships, and Basilisk inspection modal shipped in Build 330!)*

---

## Active Work Queue

Routing tags: **`[Gemini · Small]`** = incremental single-area change · **`[Antigravity · Milestone]`** = multi-file refactor, shader/art pipeline, perf pass, or cross-system milestone.

- [ ] **[Antigravity · Milestone]** **4X Economic Cause & Effect + Domestic Bloc War Pressure** — Calder/Haven fiscal desperation curve, visible Casus Belli / Grievance ledger, 4-step Escalation Ladder (`Economic Strain → Protest/Tariff Squeeze → Ultimatum/Skirmish → War`), and **Domestic Blocs actively pressuring governments toward war** (Admiralty/Hawks/Protectionists pushing Parliamentary/Senate war motions & sanctions when grievances mount; `diplomacy_system.gd`, `domestic_factions.gd`, `politics_system.gd`).
- [ ] **[Antigravity · Milestone]** **Scarce Trade-Driven Pirates + Capture-for-Intel Den Hunt** — Reduce Day-1 spawns (3×3 → scarce early raiders), tie pirate count & escalation directly to trade-lane wealth, make pirate AI elusive hit-and-fade commerce raiders, and require **capturing at least one pirate ship** (nav-log clue → 2–3 candidate systems → triangulate/interrogate/investigate → unmask inside Orrery; `strategic_state.gd`, `pirate_ops.gd`, `frontier_ops.gd`).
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

- **Build 332:** `playtest.gd` Crash Fix, Honorverse EW Wavefront VFX & 4X Battle Map Richness / Volumetric Terrain — hardened empty/missing Dictionary `id` accesses across `playtest.gd` and `salvo_ops.gd` (fixing `Invalid access to property or key 'id'` crash); replaced the multicolored spinning polygon ECM/PD/CM light show with directed EM jamming wavefront arcs, radar-static ticks, spoofed veer-off fizzles, and smooth circular intercepts (`light_show_ops.gd`); and completed Milestone #3: baked FBM volumetric nebulae with wispy domain-warped tendrils & subtle counter-drift, fixed `_get_asteroid_cluster_data()` (`radii`/`rotation_deg`) and density-scaled asteroid clusters + ship-cleared solid rock LOS occluders (`scenario_runtime.gd`, `tactical_terrain_ops.gd`), expanded Orrery-anchored multi-feature 4X terrain & scenery (`battle_carryover.gd`, `battlespace_backdrop.gd` with `toxic_venusian`, `crimson_dusk`, secondary moons, 12 faction-weighted palettes, denser city lights, richer deep-space presence), and wired full terrain combat modifiers (`scenario_data.gd`, `sensor_contact_ops.gd`, `beam_ops.gd`).
- **Build 331 (`9d475a6`):** Honorverse Combat VFX Overhaul + Tutorial Drills 3 & 4 — upgraded Countermissiles into proportional multi-missile volleys (`2..12` smaller missiles in V-chevron formations scaled to incoming salvo size and surviving launcher boxes) with curled smoke plumes and archived fading wakes (`countermissile_ops.gd`, `tactical_map_draw_ops.gd`, `light_show_ops.gd`); added canon standoff **bomb-pumped X-ray laser warhead** detonations (nuclear pinch flash + 4-lance X-ray laser sheaf + sidewall vs molten hull impact flashes); replaced static PD tracers with a rapid multi-cluster **laser-cluster PD strobe web** (tiny cyan/amber-white laser beams lancing at missiles + 4-point diamond intercept bursts on kills); overhauled **EW Jammer bursts** into multi-ring crackling EMP lightning + ionized chaff motes with broken static interference rings on fouled ships (`playtest.gd`, `tactical_map_draw_ops.gd`); and added **Tutorial Drills 3 & 4** (`Nebula & Asteroid LOS Ambush`, `Layered Defense, EW & Laser Heads`) under `TUTORIALS`.
- **Build 330 (`6298db6`):** Centered Solid Merchant Inspection Modal, Civilian Traffic Spaceships & Quick Battle `TUTORIALS` Category — replaced Basilisk's translucent top-positioned `PopupPanel` with a full-screen centered, dark-dimmed, solid opaque `PanelContainer` modal that pauses battle cleanly and restores prior state on decision (`scenario_runtime.gd`); upgraded close-orbit background civilian traffic from dots/lines into 3 distinct tiny spaceship silhouettes (cargo freighter, passenger liner, orbital shuttle) with fading ion engine plumes (`battlespace_backdrop.gd`); added `"category": "tutorial"` + `ScenarioData.is_tutorial_scenario()` (`scenario_data.gd`) and a `SCENARIOS` / `TUTORIALS` toggle bar in Quick Tactical Battle (`main_menu_overlay.gd`, moving 5 drills/proving grounds into `TUTORIALS`); and queued the 4 approved future milestones in `STATUS.md`.
- **Build 329 (`4cfebc5`):** Orrery Label De-Collision, 4 Forward Tie-In Gameplay Mechanics, Legacy Test Suite Repair & Doc Sync — registered `MANTICORE WORMHOLE JUNCTION` (with stable non-pulsing offset + `WH LOCKED` display) and star labels inside `_place_orrery_label_rect()` (adding horizontal fallback shifts so `Unicorn IV` never collides); implemented all 4 Build 326 forward tie-in mechanics (**Targeted Subsystem Aim** `AIM: DRV`/`AIM: WPN` with `+1 MQL / -1 beam depth` trade-off, **Bow/Stern Wall** aspect hardening on Defenses Lv 1 / Era II+ hulls blocking chase mounts, **Wedge Interposition** deflection for screening consorts, and **Wormhole Lockout** `80 Cr / 30d` interdiction with routing bypass/reroute & Galaxy/Orrery indicators); repaired all 39 stale assertions in `scripts/tests/headless_tests.gd`; synced `docs/MASTER_ROADMAP.md` through Build 329; and marked soundtrack work paused.
- **Build 328 (`e9a8c81`):** Tactical Station & Shipyard Zoom Scaling + Ship-to-Station Scale Rebalance — unlocked `_ship_scale(px)`-driven zoom scaling (up to `640px`, viewport-culled, fading perimeter rings, bottom-center label badges) for shipyards, depots, forts, claim stations, generic stations, and traders in `scenario_runtime.gd` so the existing `1024px` WebP station sprites shine at close zoom; updated `ShipSpriteLibrary` (`station_draw_dims()`, longest-axis `draw_station()`, `tier == "station"` `1.95x→3.35x`, `platform` `1.95x→2.15x`); tuned `ShipSilhouette` mass curve (`SCALE_SMALL 0.65→0.56`, `SCALE_MIN 0.5→0.44`, `SCALE_MAX 2.0→2.45`); added 8 missing `data/class_mass.tsv` entries (`schronienie` at `15,000,000 t`, etc.); and added `tactical_station_zoom` to `tools/ui_audit.gd`.

---

## Explicitly Retired / Do Not Re-Add

- In-battle fleet resupply (logistics stays strictly on the 4X layer)
- Boards of Inquiry / Courts-Martial
- Institutional Doctrine
