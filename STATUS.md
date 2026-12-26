# Honor of the Fleet — Live Status Scoreboard

> **Single Source of Truth:** Every new Gemini or Antigravity chat reads **`AGENTS.md` + `STATUS.md`** first and updates **`STATUS.md` + `PROJECT_NOTES.md`** at the end of every build. Never duplicate backlog/status across other docs.

- **Live Build:** 339
- **Last Feature Commit:** Build 339 (`main` → `ssh-origin/main`)
- **Installed Assets:** `74/74` portraits · `19/19` hero plates · `52/52` ship sprites (strict `1024px` max edge) · `4/4` ordnance sprites (`1024px`) · `3/3` terrain sprites (`1024×1024`) · `4/4` intro paintings · `48` VHF CIC radio clips · `16` mastered orchestral soundtrack tracks (`3 Intro`, `5 4X`, `8 Battle`; `assets/music/*.mp3`)
- **Code Audit Status (168 files):** **0 Critical Bugs · 0 High Bugs · 0 High Perf · 0 Remaining Medium Perf · 0 Open Audit Findings** (Passes #1–#4 complete across Builds 309, 310, 315, 327)
- **Automated Gatekeeper:** `python3 tools/check_build.py` (checks build sync, LF/tabs, clean staging, Godot `--check-only`)

---

## In-Progress Handoff

- **Current Build & Commit:** **Build 339** (on `main` & `ssh-origin/main`), working over Build 338 (`ba68f42`).
- **Verified / Half-Done:**
  - **Nothing half-done from Build 339** — Build 339 is complete, verified via `tools/check_build.py`, `scripts/tests/headless_tests.gd` (`738 passed, 0 failed`), and `tools/ui_audit.gd --shots settings_audio` (`MUSIC_TRACKS_CHECK total=16 loaded_ok=16`, `card_h=626.0`, `overflows=0`, `sparse_pagers=0`), committed, and pushed.
  - **Build 339 — Master & Integrate 6 New Soundtrack Tracks (16 Total) + Roman Numeral Suffixes:** Audited, backed up raw originals to `/tmp/hf_music_raw_backup/`, and mastered all 6 newly dropped untracked MP3s (`4X_Windswept Frontier.mp3`, `Battle_Apex Tactical.mp3`, `Battle_Clockwork Ostinato.mp3`, `Battle_Stalking Protocol.mp3`, `Battle_Stalking Protocol (2).mp3`, `Intro_Windswept Frontier (2).mp3`) to the exact Build 337 mastering chain (`-16.0 LUFS / -1.5 dBTP`, silence trim, `25ms`/`0.40s` edge fades, `44.1 kHz` VBR MP3 `libmp3lame -q:a 3`, `23.10 MB → 20.94 MB`) without touching the 10 already-committed Build 337 tracks; upgraded `tools/prepare_music.py` to support `--only-untracked` (now default), positional file paths, and `--all`; and extended `MusicManager._parse_context_and_title()` in `scripts/audio/music_manager.gd` to normalize parenthesized duplicate suffixes ` (2)`–` (5)` into Roman numerals (`II`–`V`).
  - **Build 338 (`ba68f42`) — `1024px` Ordnance & Terrain Sprites, Unified Sprites vs. Vector Toggle & 4 Ship Sprite Upscales:** Complete and pushed.
  - **Build 337 (`ddae393`) — Adaptive Orchestral Soundtrack (10 Mastered Tracks), 4-Channel Audio Mixer & Stellaris-Style Music Manager:** Complete and pushed.
- **Exact Next Step + Files to Touch:**
  - **3 new milestones queued** in Active Work Queue (awaiting design sign-off on scope & order):
    1. **Asymmetric 4-Empire Identity & Doctrine Overhaul** (distinct diplomatic, economic, intel, naval-industrial, and domestic playstyles for Manticore, Haven, Andermani, and Silesia).
    2. **Major Portrait Roster Expansion (`74 → 150+` Portraits)** (at least doubling the current 74-portrait library across all empires, minor polities, civilians, and pirates).
    3. **Automated "Watch & Learn" Guided Showcase Scenarios** (pause-and-read automated quick-play lessons teaching game systems & recreating famous Honorverse book battles).
  - Optional Playtest Inbox item: **ECM / PD / CM Combat VFX Polish Pass** (`scripts/ui/light_show_ops.gd`, `scripts/ui/tactical_map_draw_ops.gd`, `scripts/combat/countermissile_ops.gd`).
- **Open Bugs / Decisions:**
  - **Temp raw backup:** `/tmp/hf_music_raw_backup` holds copies of the 10 original Build 337 raw MP3s plus the 6 Build 339 raw MP3s if needed before reboot.
  - **Live Godot Verification:** All builds through **Build 339** confirmed live in Godot (0 pending).

---

## Playtest Inbox (Owner Notes)

Drop quick bugs, visual tweaks, or ideas here after running the game in Godot. Move to **Last 5 Builds** once shipped.

- **[Owner note — Future VFX Pass]:** Further polish ECM / PD / CM combat VFX (directional arcs, intercept feel, missile clusters) in a future pass after remaining 4X milestones.

---

## Active Work Queue

Routing tags: **`[Gemini · Small]`** = incremental single-area change · **`[Antigravity · Milestone]`** = multi-file refactor, shader/art pipeline, perf pass, or cross-system milestone.

- [ ] **[Antigravity · Milestone]** **Asymmetric 4-Empire Identity & Doctrine Overhaul** — Give the 4 playable empires (Star Kingdom of Manticore, People's Republic of Haven, Andermani Empire, Silesian Confederacy) sharper, distinct strategic strengths, trade-offs, and signature mechanics across Diplomacy, Economy/Trade, Intelligence/ONI, Naval Industry/Logistics, and Domestic Politics inside existing Bureaus (zero new top-level tabs, zero scrollbars).
- [ ] **[Antigravity · Milestone]** **Major Portrait Roster Expansion (`74 → 150+` Portraits)** — At least double the `320×400` WEBP chiaroscuro portrait roster across all empires (`manticore`, `haven`, `andermani`, `silesia`, `solarian`, `polities`, `civilians`, `pirates`) so fleet COs, admirals, and political actors rarely repeat across long 4X campaigns.
- [ ] **[Antigravity · Milestone]** **Automated "Watch & Learn" Guided Showcase Scenarios** — Fully automated quick-play scenarios that pause at key tactical beats with clear commentary and advance when the player signals readiness, covering (1) **Game System Lessons** (step-by-step live demonstrations of mechanics) and (2) **Famous Honorverse Book Battles** (hands-free narrated spectacles explaining what is happening and how players can pull off the same tactics themselves).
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

- **Build 339:** Master & Integrate 6 New Soundtrack Tracks (16 Total) + Roman Numeral Suffixes — backed up raw originals to `/tmp/hf_music_raw_backup/` and mastered all 6 newly added untracked MP3s (`4X_Windswept Frontier.mp3`, `Battle_Apex Tactical.mp3`, `Battle_Clockwork Ostinato.mp3`, `Battle_Stalking Protocol.mp3`, `Battle_Stalking Protocol (2).mp3`, `Intro_Windswept Frontier (2).mp3`) to the exact Build 337 standard (silence trim below `-55 dB`, 2-pass linear EBU R128 `-16.0 LUFS / -1.5 dBTP` eliminating `+0.3 dBFS` clipping, `25ms`/`0.40s` fades, `44.1 kHz` stereo VBR MP3 `libmp3lame -q:a 3` with Xing headers, `23.10 → 20.94 MB`) without touching the 10 already-committed Build 337 tracks; updated `tools/prepare_music.py` with `--only-untracked` (safe default), positional file paths, and `--all`; and extended `MusicManager._parse_context_and_title()` (`scripts/audio/music_manager.gd`) to normalize ` (2)`–` (5)` suffixes into Roman numerals (`II`–`V`) (`MUSIC_TRACKS_CHECK total=16 loaded_ok=16`, `738 passed / 0 failed`).
- **Build 338 (`ba68f42`):** `1024px` Ordnance & Terrain Sprites, Unified Sprites vs. Vector Toggle & 4 Ship Sprite Upscales — upgraded `assets/terrain/{asteroid_a,asteroid_b,moon_cratered}.webp` to `1024×1024`; added 4 painted `1024px` ordnance sprites (`assets/ordnance/{missile_antiship,missile_cm,missile_probe,missile_pod}.webp`) rendered via new `OrdnanceSpriteLibrary` (`scripts/ui/ordnance_sprite_library.gd`) with HDR exhaust plumes and pod state tinting in `Sprites` mode (`tactical_map_draw_ops.gd`, `pod_ops.gd`); gated tactical terrain sprites vs. crisp vector asteroid polygons & cratered moon contours (`tactical_terrain_ops.gd`); renamed Settings `Ship Graphics` → `Tactical Graphics` (`Vector (CAD)` | `Sprites` | `Legacy`; `settings_overlay.gd`); and upscaled the final 4 under-1024px ship sprites (`solarian/lac`, `grayson/cruiser`, `andermani/lac`, `solarian/escort`) to strict `1024px` max edge.
- **Build 337 (`ddae393`):** Adaptive Orchestral Soundtrack, 4-Channel Audio Mixer & Stellaris-Style Music Manager — created `tools/prepare_music.py` and mastered all 10 user-supplied tracks (`2 Intro`, `4 4X`, `4 Battle`; trimmed dead leading/trailing silence, 2-pass EBU R128 `-16.0 LUFS / -1.5 dBTP` eliminating 4 peak-clipping tracks, gentle head/tail fades, 44.1 kHz VBR MP3 `libmp3lame -q:a 3` with Xing headers, `41.04 → 36.33 MB`); added dual-deck equal-power crossfading `scripts/audio/music_manager.gd` (`INTRO`/`4X GALAXY`/`BATTLE` auto-switching, graceful `2.4s` loop crossfade, no `.import` dependency); expanded `scripts/ui/game_settings.gd` and `scripts/audio/tactical_audio.gd` to 4 independent persisted channels (`Master`, `Music`, `SFX`, `Radio Chatter`) plus track enable/disable, `Context: Auto/All`, and `Loop: Playlist/Track`; upgraded `scripts/ui/settings_overlay.gd` to a 3-tab modal (`Display` | `Audio & Music` | `Hotkeys & Keybindings`) with Now Playing console, transport controls, and 2×5 full playlist; and wired `music_manager` in `scripts/playtest.gd`, `scripts/ui/tactical_hud_ops.gd`, and `tools/ui_audit.gd` (`MUSIC_TRACKS_CHECK total=10 loaded_ok=10`, `738 passed / 0 failed`).
- **Build 336 (`fafbfe0`):** Diplomacy Bureau Vertical Height Polish & `MASTER_ROADMAP.md` Sync — eliminated bottom clipping on the 3rd rival card (`Silesian Confederacy`) and bottom Coalition Bloc row (`Admiralty Board` / `Commons & Frontier Worlds`) by removing `set_fill_height_aspect` vertical ratcheting on rival (`124×155`), Coalition Bloc (`112×140`), and Minor Polity (`116×145`) portrait frames, tightening card padding/separations/headers/action buttons (`26px`), paging incoming dispatches `1/page`, and adding `clip_contents` guards (`scripts/strategic/ui/diplomacy_panel.gd`); added a 3-subtab `DIPLOMACY_LAYOUT_CHECK` regression check (`tools/ui_audit.gd`, verified `clipped_buttons=0` at `1920x1080` and `1280x720`); and synced `docs/MASTER_ROADMAP.md` through Build 335.
- **Build 335 (`7c2883f`):** Universal Fiscal Desperation Curve & Wormhole Junction Economic Gravity — added Wormhole Junction transit tolls (`1.28×` base econ + `+18 Cr/mo`, scaled by blockade/occupation; `bulog_system.gd`); generalized `BudgetLedger.fiscal_desperation_info()` so **any** empire facing deficits, thin reserves, debt, or lacking a Wormhole Junction climbs the desperation curve and drives expansionism (`budget_ledger.gd`, canonical Haven dole overhead only applies when not randomized & lacking a hub); weighted Escalation Ladder grievances, `junction_envy`, instigator selection, and Domestic Bloc War Pressure toward seizing wealthy **Wormhole Junction** holders (`diplomacy_system.gd`, `domestic_factions.gd`); and updated Diplomacy tooltips (`diplomacy_panel.gd`).

---

## Explicitly Retired / Do Not Re-Add

- In-battle fleet resupply (logistics stays strictly on the 4X layer)
- Boards of Inquiry / Courts-Martial
- Institutional Doctrine
