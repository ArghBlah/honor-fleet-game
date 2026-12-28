# Honor of the Fleet — Live Status Scoreboard

> **Single Source of Truth:** Every new Gemini or Antigravity chat reads **`AGENTS.md` + `STATUS.md`** first and updates **`STATUS.md` + `PROJECT_NOTES.md`** at the end of every build. Never duplicate backlog/status across other docs.

- **Live Build:** 363
- **Last Feature Commit:** Build 363 (local `main` — Engine Code Review Bug/Perf Pass + AAA Polish #1: Unified Tactical Label De-Overlap & Smart Zoom Declutter)
- **Installed Assets:** `154/154` portraits · `19/19` hero plates · `52/52` 2D ship sprites (strict `1024px` max edge) · `52/52` real-time 3D `.glb` warships & stations (100% fleet coverage) · `52/52` 3D roll atlases (fallback) · `4/4` ordnance sprites (`1024px`) · `3/3` terrain sprites (`1024×1024`) · `4/4` intro paintings · `48` VHF CIC radio clips · `16` mastered orchestral soundtrack tracks (`3 Intro`, `5 4X`, `8 Battle`; `assets/music/*.mp3`)
- **Code Audit Status (168 files):** **0 Critical Bugs · 0 High Bugs · 0 High Perf · 0 Remaining Medium Perf · 0 Open Audit Findings** (Passes #1–#4 complete across Builds 309, 310, 315, 327)
- **Automated Gatekeeper:** `python3 tools/check_build.py` (checks build sync, LF/tabs, clean staging, Godot `--check-only`)

---

## In-Progress Handoff

- **Current Build & Commit:** **Build 363** on local `main` (Engine Code Review Bug/Perf Pass + AAA Polish #1: Unified Tactical Label De-Overlap & Smart Zoom Declutter + Dual-Mode Testing Standard).
- **Verified / Completed:**
  - **Build 363 — Complete & Pushed (Code Review Fixes + AAA Polish #1):** Applied all 18 Senior Engine Code Review bug & performance fixes across 23 combat/strategic/UI/shader files, added the standing Dual-Mode Tactical Testing rule (`10s WeGo` + `Continuous Pause-and-Order`) to `AGENTS.md`, and shipped **AAA Polish #1**: unified all tactical world-space labels (ships, stations, terrain, `SENSOR LOS`, `INTEL EST. BEARING`, `FLAG AURA`, `JAM UMBRELLA`, formation cohesion, ghosts, hulks, contacts) into a single priority-ordered de-overlap solver (`MapOverlayConfig.layout_non_overlapping_labels`) with left/right flip (`alt_x`), bi-directional leader stems, viewport safe bounds, and smart zoom declutter for nebula/asteroid badges.
  - **Build 362 — Complete & Verified Locally (3D Overthrust Alignment & Battle-Damage Cleanup):** Fixed two visual defects on 3D warships reported from Build 361 playtesting: (1) anchored `SternPlume` in `scripts/ui/ship_3d_layer.gd` flush to each `.glb` hull's true local aft engine-bell AABB (`_compute_hull_min_x`, `-0.50`) with crossed quads extending strictly aft (`-X`) so thrust and overthrust plumes stay locked to the engine bells at every zoom level and roll angle, boosted overthrust plumes to vivid golden-amber-white even at zero nominal throttle, and suppressed the legacy 2D screen-space overthrust streaks in `scripts/ui/vector_vfx.gd` when 3D ships are active; (2) suppressed legacy 2D silhouette hull-breach void polygons (`draw_hull_breaches`) and floating 2D breach flame/arc sticks on active 3D hulls in `vector_vfx.gd`, while calibrating the 3D object-space battle-damage shader (`_damage_shader`) so carbonized scorch, molten hull breaches, and electrical arcs read cleanly on damaged and struck 3D ships.
- **Exact Next Step + Files to Touch:**
  - **Playtest Sweep (Builds 354–362):** Complete (owner-verified).
  - **Next Track (Paused on Owner Hold):** ECM / PD / CM Combat VFX Polish Pass, or Release & Packaging Prep (standalone macOS `.app` export).
- **Open Bugs / Decisions:**
  - **Temp raw backup:** `/tmp/hf_music_raw_backup` holds copies of the 10 original Build 337 raw MP3s plus the 6 Build 339 raw MP3s if needed before reboot.
  - **Note:** `data/rmn/daedalus_pilot.json` remains modified unstaged locally (never commit per `AGENTS.md`).

---

## Playtest Inbox (Owner Notes)

Drop quick bugs, visual tweaks, or ideas here after running the game in Godot. Move to **Last 5 Builds** once shipped.

- **[Owner note — Future VFX Pass]:** Further polish ECM / PD / CM combat VFX (directional arcs, intercept feel, missile clusters) in a future pass after remaining 4X milestones.

---

## Active Work Queue

Routing tags: **`[Gemini · Small]`** = incremental single-area change · **`[Antigravity · Milestone]`** = multi-file refactor, shader/art pipeline, perf pass, or cross-system milestone.

- [x] **[Gemini · Small]** **Tactical Ship Name Visibility Toggle (Default On → Hover-Only)** — *(Done Build 352)* Added top-right `NAMES: ALL` / `NAMES: HOVER` toggle button in `TacticalHeaderBar` wired through `MapOverlayConfig.names_hover_only` and `show_ship_label()` across living ships, hulks, unidentified contacts, and wrecks (`tactical_header_bar.gd`, `tactical_hud_ops.gd`, `tactical_map_draw_ops.gd`, `vector_vfx.gd`, `map_overlay_config.gd`, `playtest.gd`).
- [x] **[Gemini · Small]** **Remove Bottom-Left Fleet Silhouette Dock Next to Radar** — *(Done Build 352)* Removed the redundant `FleetSilhouetteDock` instance, layout, hit-test, and refresh plumbing beside the tactical radar (`tactical_hud_ops.gd`, `playtest.gd`).
- [x] **[Gemini · Small]** **Subtle Engine-Focused Overthrust VFX Polish** — *(Done Build 352)* Replaced the bright full-hull orange overthrust polygon wash with subtle stern engine thruster plumes, tight fore/aft impeller-emitter node accents, and softer impeller wedge shader tinting (`vector_vfx.gd`, `tactical_map_draw_ops.gd`).
- [x] **[Antigravity · Milestone]** **BuRes Tech Upgrade Refits & Per-Ship Refit Indicator** — *(Done Build 353)* Existing ships retain their per-ship `tech_levels` snapshot (`propulsion`, `missiles`, `energy`, `defenses`, `sensors`) until completing a quick Shipyard or Supply Depot tech refit (`8–22d`), with cyan `[TECH ↑N]` roster badges, fleet & right-click quick-refit actions, and per-ship Ship Dossier refit controls (`bures_system.gd`, `buships_system.gd`, `strategic_state.gd`, `strategic_bridge_ops.gd`, `strategic_map_ui.gd`, `ship_dossier_modal.gd`).
- [x] **[Antigravity · Milestone]** **Major Portrait Roster Expansion (`74 → 150+` Portraits)** — *(Done Build 344)* More than doubled the `320×400` WEBP chiaroscuro portrait roster (`74 → 154`, +80 new portraits across `manticore`, `haven`, `andermani`, `silesia`, `solarian`, `polities`, `civilians`, `pirates`), registered all 153 base keys with verified gender in `PORTRAIT_GENDER`, wired anti-repeat BuPers portrait tracking (`bupers_system.gd`), expanded `NEMESIS_POOLS` (`spotlight_chronicle.gd`), and added faction-specific civilian bloc variety (`domestic_factions.gd`).
- [x] **[Antigravity · Milestone]** **Honorverse Ship Maneuvering & Pivot/Inertia Overhaul + Event-Triggered Showcase Beats** — *(Done Build 343)* Decoupled hull yaw/pivot speed from linear velocity using authentic SITS `pivot.track` ratings + hull-class inertia (`ShipMotion.pivot_rate_rad()`) while keeping Newtonian velocity inertia (`ShipMotion.next_velocity()`), added AI sidewall-flip hysteresis + close-range slashing passes, formation anchor slowest-pivot pacing + smoothed slot-frame rotation, subtle dashed drift-vector arrow + pivot tooltip, and hybrid event-triggered Watch & Learn beats with mid-cycle instant pauses (`showcase_director.gd`, `playtest.gd`).
- [x] **[Antigravity · Milestone]** **Automated "Watch & Learn" Guided Showcase Scenarios** — *(Done Builds 341–342)* Pure `RefCounted` `ShowcaseDirector` + zero-scrollbar `ShowcaseOverlay` under Quick Battle `WATCH (6)` with 3 System Lessons and 3 Famous Book Battle Spectacles, pause-and-read tactical beats (`What's Happening` + `How to Pull It Off`), automated friendly tactical pilot, `Continue ▶` / `Space` advance, `1×`/`2×` speed, and one-click **Take Command** anytime.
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

- **Build 363:** Engine Code Review Bug/Perf Pass + AAA Polish #1 (Unified Tactical Label De-Overlap & Smart Zoom Declutter) — applied 18 bug/perf fixes across 23 files, added Dual-Mode Tactical Testing standard to `AGENTS.md`, and routed all tactical world-space labels (ships, stations, terrain, `SENSOR LOS`, `INTEL EST. BEARING`, `FLAG AURA`, `JAM UMBRELLA`, formation cohesion, ghosts, hulks, contacts) through an upgraded priority-ordered de-overlap solver with left/right flip, bi-directional leader stems, viewport bounds, and smart zoom declutter (`map_overlay_config.gd`, `tactical_map_draw_ops.gd`, `scenario_runtime.gd`, `tactical_terrain_ops.gd`).
- **Build 362 (`291beff`):** 3D Overthrust Engine Alignment & Legacy 2D Battle-Damage Cleanup — anchored 3D `SternPlume` flush to each `.glb` hull's exact local aft AABB (`-0.50`) with aft-extending crossed quads (`scripts/ui/ship_3d_layer.gd`), ensured overthrust lights a vivid golden-amber-white 3D jet even at zero nominal throttle, calibrated `_damage_shader` scorch/breach/arc thresholds, and suppressed legacy 2D screen-space overthrust streaks, hull-breach void cutouts, and floating 2D breach flames when 3D hulls are active (`scripts/ui/vector_vfx.gd`).
- **Build 361 (`adb807b`):** 3D Tactical Polish — object-space 3D battle-damage & stealth overlay shader, roll-synced dorsal/ventral 3D impeller-wedge shimmer bands, crossed 3D stern thruster plumes with crippled flicker, and `game_time`-synced naval rim lighting (`scripts/ui/ship_3d_layer.gd`, `tactical_map_draw_ops.gd`, `scenario_runtime.gd`).
- **Build 360 (`d76a6f9`):** Fix Premature Pause on Unheard Enemy Active Pings — gated Approach to Contact enemy-ping interrupts on `p["heard"] == true` and moved hostile ping audio to `_ping_heard()` (`scripts/playtest.gd`, `scripts/combat/sensor_contact_ops.gd`).
- **Build 359 (`7e4e577`):** Missile Retargeting Momentum Turn Arcs & Minor Polity Depot-Consolidating Transports — replaced instantaneous retarget velocity snapping with finite lateral turn acceleration (`3.0s` / 90°) and routed Minor Polity fulfillment through physical depot-sourced, consolidating, interceptable convoys with commensurate partial-delivery rewards.
- **Build 358 (`5a88299`):** Hold Vector Drift-Pivoting — added arbitrary-heading fleet drift-pivoting so walls of battle can roll and present broadsides in place while maintaining their drift vector.

---

## Explicitly Retired / Do Not Re-Add

- In-battle fleet resupply (logistics stays strictly on the 4X layer)
- Boards of Inquiry / Courts-Martial
- Institutional Doctrine
