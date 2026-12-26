# Honor of the Fleet — Live Status Scoreboard

> **Single Source of Truth:** Every new Gemini or Antigravity chat reads **`AGENTS.md` + `STATUS.md`** first and updates **`STATUS.md` + `PROJECT_NOTES.md`** at the end of every build. Never duplicate backlog/status across other docs.

- **Live Build:** 330
- **Last Feature Commit:** Build 330 (`main` → `ssh-origin/main`)
- **Installed Assets:** `74/74` portraits · `19/19` hero plates · `52/52` ship sprites (100% faction × tier coverage; `52/52` hi-res `1024px`) · `4/4` intro paintings · `48` VHF CIC radio clips
- **Code Audit Status (168 files):** **0 Critical Bugs · 0 High Bugs · 0 High Perf · 0 Remaining Medium Perf · 0 Open Audit Findings** (Passes #1–#4 complete across Builds 309, 310, 315, 327)
- **Automated Gatekeeper:** `python3 tools/check_build.py` (checks build sync, LF/tabs, clean staging, Godot `--check-only`)

---

## In-Progress Handoff

- **Current Build & Commit:** **Build 330**, working over Build 329 (`ed0c73a`).
- **Verified / Half-Done:**
  - **Build 330 — Centered Solid Merchant Inspection Modal, Civilian Spaceships & Quick Battle `TUTORIALS` Category:** Fixed Basilisk merchant inspection dialog (centered, paused, solid opaque backdrop above HUD); upgraded ambient close-orbit civilian traffic to 3 tiny spaceship silhouettes with ion plumes; added dedicated `SCENARIOS` / `TUTORIALS` switcher in Quick Tactical Battle (`5` drills/proving grounds moved to `TUTORIALS`).
  - **Build 329 (`4cfebc5`) — Orrery Label De-Collision, 4 Forward Tie-In Mechanics, Legacy Test Suite Repair & Doc Sync:** Complete (`headless_tests.gd` 733/733 green; Orrery labels verified on Metal 4.0 GPU).
  - **Build 328 (`e9a8c81`) — Tactical Station & Shipyard Zoom Scaling + Ship-to-Station Scale Rebalance:** Verified on Metal 4.0 GPU screenshots and confirmed live by owner.
  - **Soundtrack Pre-Production — PAUSED per owner request:** Blueprint complete (8-track adaptive orchestral plan, 3 starter Suno/Udio prompts delivered); paused with no files created in `assets/audio/music/`.
- **Exact Next Step + Files to Touch:**
  - Await owner choice on which newly queued milestone under **Active Work Queue** to start first (`#1 Economy + Blocs`, `#2 Pirates + Capture-for-Intel`, `#3 Maps & Volumetric Terrain`, or `#4 Combat VFX + Multi-CM + Laser PD + Drills 3–4`).
- **Open Bugs / Decisions:**
  - **Soundtrack track (paused):** Resume when owner chooses to proceed with Suno/Udio takes or a fallback option (local M3 AI, CC-BY orchestral, or MIDI + FluidSynth).
  - **Pending live confirmation:** Build 321 Quick Play Drills 1 & 2, Swap Broadside, and Wayfarer Hidden LAC Bay; Build 329 Orrery label spacing & 4 tie-in mechanics; Build 330 centered opaque Basilisk inspection modal, tiny civilian spaceships, and Quick Battle `TUTORIALS` tab.

---

## Playtest Inbox (Owner Notes)

Drop quick bugs, visual tweaks, or ideas here after running the game in Godot. Move to **Last 5 Builds** once shipped.

*(Inbox clear — approved future items moved into **Active Work Queue** below; Quick Battle `TUTORIALS` split, civilian spaceships, and Basilisk inspection modal shipped in Build 330!)*

---

## Active Work Queue

Routing tags: **`[Gemini · Small]`** = incremental single-area change · **`[Antigravity · Milestone]`** = multi-file refactor, shader/art pipeline, perf pass, or cross-system milestone.

- [ ] **[Antigravity · Milestone]** **4X Economic Cause & Effect + Domestic Bloc War Pressure** — Calder/Haven fiscal desperation curve, visible Casus Belli / Grievance ledger, 4-step Escalation Ladder (`Economic Strain → Protest/Tariff Squeeze → Ultimatum/Skirmish → War`), and **Domestic Blocs actively pressuring governments toward war** (Admiralty/Hawks/Protectionists pushing Parliamentary/Senate war motions & sanctions when grievances mount; `diplomacy_system.gd`, `domestic_factions.gd`, `politics_system.gd`).
- [ ] **[Antigravity · Milestone]** **Scarce Trade-Driven Pirates + Capture-for-Intel Den Hunt** — Reduce Day-1 spawns (3×3 → scarce early raiders), tie pirate count & escalation directly to trade-lane wealth, make pirate AI elusive hit-and-fade commerce raiders, and require **capturing at least one pirate ship** (nav-log clue → 2–3 candidate systems → triangulate/interrogate/investigate → unmask inside Orrery; `strategic_state.gd`, `pirate_ops.gd`, `frontier_ops.gd`).
- [ ] **[Antigravity · Milestone]** **4X Battle Map Richness & Volumetric Terrain** — Orrery-anchored scenery (planetary limbs, ringed horizons, system diversity), multi-feature procedural 4X terrain, Forward+ FBM volumetric nebulae + denser multi-cluster asteroid fields degrading LOS, sensor reach, beam scatter/accuracy, and missile MQL (`battle_carryover.gd`, `battlespace_backdrop.gd`, `tactical_terrain_ops.gd`, `scenario_runtime.gd`).
- [ ] **[Antigravity · Milestone]** **Honorverse Combat VFX Overhaul + Tutorial Drills 3 & 4** — Standoff **bomb-pumped X-ray laser warheads** (pinch flash + sheaf of X-ray laser lances), **proportional multi-countermissile volleys** rendered as smaller missiles with smoke plumes (scaled to incoming salvo size within ship launcher caps), tiny **laser-cluster PD beams** lancing at missiles, crackling static/chaff **EW jammer bursts**, plus **Tutorial Drill 3 (Nebula & Asteroid LOS Ambush)** and **Tutorial Drill 4 (Layered CM/PD/EW & Laser Heads)** under `TUTORIALS` (`countermissile_ops.gd`, `tactical_map_draw_ops.gd`, `vector_vfx.gd`, `playtest.gd`, `scenario_data.gd`).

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

- **Build 330:** Centered Solid Merchant Inspection Modal, Civilian Traffic Spaceships & Quick Battle `TUTORIALS` Category — replaced Basilisk's translucent top-positioned `PopupPanel` with a full-screen centered, dark-dimmed, solid opaque `PanelContainer` modal that pauses battle cleanly and restores prior state on decision (`scenario_runtime.gd`); upgraded close-orbit background civilian traffic from dots/lines into 3 distinct tiny spaceship silhouettes (cargo freighter, passenger liner, orbital shuttle) with fading ion engine plumes (`battlespace_backdrop.gd`); added `"category": "tutorial"` + `ScenarioData.is_tutorial_scenario()` (`scenario_data.gd`) and a `SCENARIOS` / `TUTORIALS` toggle bar in Quick Tactical Battle (`main_menu_overlay.gd`, moving 5 drills/proving grounds into `TUTORIALS`); and queued the 4 approved future milestones (Economy + Blocs, Pirates + Capture-for-Intel, Maps & Volumetric Terrain, and Bomb-Pumped Laser / Multi-CM / Laser PD VFX + Drills 3–4) in `STATUS.md`.
- **Build 329 (`4cfebc5`):** Orrery Label De-Collision, 4 Forward Tie-In Gameplay Mechanics, Legacy Test Suite Repair & Doc Sync — registered `MANTICORE WORMHOLE JUNCTION` (with stable non-pulsing offset + `WH LOCKED` display) and star labels inside `_place_orrery_label_rect()` (adding horizontal fallback shifts so `Unicorn IV` never collides); implemented all 4 Build 326 forward tie-in mechanics (**Targeted Subsystem Aim** `AIM: DRV`/`AIM: WPN` with `+1 MQL / -1 beam depth` trade-off, **Bow/Stern Wall** aspect hardening on Defenses Lv 1 / Era II+ hulls blocking chase mounts, **Wedge Interposition** deflection for screening consorts, and **Wormhole Lockout** `80 Cr / 30d` interdiction with routing bypass/reroute & Galaxy/Orrery indicators); repaired all 39 stale assertions in `scripts/tests/headless_tests.gd`; synced `docs/MASTER_ROADMAP.md` through Build 329; and marked soundtrack work paused.
- **Build 328 (`e9a8c81`):** Tactical Station & Shipyard Zoom Scaling + Ship-to-Station Scale Rebalance — unlocked `_ship_scale(px)`-driven zoom scaling (up to `640px`, viewport-culled, fading perimeter rings, bottom-center label badges) for shipyards, depots, forts, claim stations, generic stations, and traders in `scenario_runtime.gd` so the existing `1024px` WebP station sprites shine at close zoom; updated `ShipSpriteLibrary` (`station_draw_dims()`, longest-axis `draw_station()`, `tier == "station"` `1.95x→3.35x`, `platform` `1.95x→2.15x`); tuned `ShipSilhouette` mass curve (`SCALE_SMALL 0.65→0.56`, `SCALE_MIN 0.5→0.44`, `SCALE_MAX 2.0→2.45`); added 8 missing `data/class_mass.tsv` entries (`schronienie` at `15,000,000 t`, etc.); and added `tactical_station_zoom` to `tools/ui_audit.gd`.
- **Build 327 (`8184eaf`):** Final Medium & Low Code Review Cleanup Pass (#4) — cleared the final open Active Work Queue item across 16 scripts (`galactic_events.gd`, `solarian_crisis.gd`, `star_system_view.gd`, `strategic_map_ui.gd`, `fleet_silhouette_dock.gd`, `tactical_radar.gd`, `battlespace_backdrop.gd`, `tactical_map_draw_ops.gd`, `vector_vfx.gd`, `scenario_runtime.gd`, `dispatch_bubble_bar.gd`, `floating_panel.gd`, `main_menu_overlay.gd`, `campaign_state.gd`, `in_system_movement.gd`, `playtest.gd`): fixed 4 canonical system ID typos (`sidemore` → `sidmore`, `marsh_drift` → `marsh`), removed all 9 `Object.tr()` built-in shadowings, guarded 4 zero-vector `.normalized()` edge cases, added 3 `is_inside_tree()` viewport guards, replaced deprecated `Image.create()` with `Image.create_empty()`, and hardened save/load numeric clamping & finite `Vector2` deserialization. **0 Open Audit Findings** across all 168 audited files.
- **Build 326 (`0d4102a`):** Permanent BuPers Layout Fix + Visual Polish Pass D (Combat VFX, Sprite Life & Forward 2D Tie-Ins) — structurally locked `BuPersPanel` heights (`0.56`/`0.44` stretch budgets, compact portraits, single-line clipped headers, 2-line capped perks/descriptions with explicit `28–30px` min-heights and full tooltips) so `SHIP'S COMPANY` and all `RECRUITMENT DESK` pages stay 100% unclipped with zero paging shift (`panel_bottom=1030.0`, `clipped_buttons=0` across all 3 pages at `1920x1080` & `1280x720`); added directional flank impeller glow arcs, amber wedge barriers, Bow/Stern-Wall shimmer, Wedge Interposition arcs, `AIM: DRV`/`AIM: WPN` reticle tags, luminous missile trail halos, crisp 4-point white/cyan diamond PD/CM intercept bursts, crippled hull sparks (`ship_hull.gdshader` + `tactical_map_draw_ops.gd`), `WH LOCKED` wormhole containment rings, and covert `Bolthole` yard markers. Completes the 4-Pass Visual Polish Masterwork.

---

## Explicitly Retired / Do Not Re-Add

- In-battle fleet resupply (logistics stays strictly on the 4X layer)
- Boards of Inquiry / Courts-Martial
- Institutional Doctrine
