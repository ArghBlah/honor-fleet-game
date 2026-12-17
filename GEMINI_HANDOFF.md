# Honor of the Fleet — Compact Handoff Guide (Build 195)

Use this lightweight file alongside `AGENTS.md` when starting a new chat (such as basic Gemini) so you do **not** have to attach the ~448 KB `PROJECT_NOTES.md`.

## 1. Project Overview & Current State
- **Game:** *Honor of the Fleet* — Godot 4.8 2D vector-graphics Honorverse naval warfare game combining a SITS 2.0 tactical engine (`scripts/playtest.gd`, `scripts/combat/*`, `scripts/ui/*`) with a 4X grand-strategy campaign layer (`scripts/strategic/*`, `scripts/strategic/ui/*`).
- **Repository:** `eriksr/honor-fleet-game` (private), local path `~/Documents/GitHub/honor-fleet-game`.
- **Current Build:** `BUILD_LABEL := "195"` in `scripts/playtest.gd` (Build 195 code at commit `9721156`, pushed to `ssh-origin/main`).

## 2. How to Work With the Owner (Basic Gemini Workflow)
- **Plain English:** The owner is not a software developer. Keep explanations clear and non-technical, ask before making major design changes, and make reasonable small choices directly (stating what you chose).
- **Always Get Attached Source First:** Basic Gemini cannot read the local workspace directly. Ask the owner to attach the exact current `.gd` files before editing them — never guess code from memory or copy from GitHub web UI (which strips tabs).
- **Deliver Whole Files (Ideally as a `.zip`):** Never deliver partial diffs or snippets. Deliver complete replacement `.gd` files (and an updated `PROJECT_NOTES.md` top block if needed), ideally bundled in a `.zip` matching the repository folder layout (`scripts/...`) so the owner can drag-and-drop into `~/Documents/GitHub/honor-fleet-game` and commit via GitHub Desktop.
- **New File Instructions:** If adding a new script, tell the owner the exact folder path (`res://scripts/...`) where it belongs.
- **Every Build Checklist:**
  1. Bump `BUILD_LABEL` in `scripts/playtest.gd` (e.g., `"195"` -> `"196"`).
  2. Provide a concise Build History bullet + updated `Latest build:` line to prepend to `PROJECT_NOTES.md`.
  3. Explicitly note that visual/runtime behavior is unconfirmed until run in Godot, and include a short, plain-English **"What to Check in Godot"** list.

## 3. Strict Engineering & UI Rules (Non-Negotiable)
- **Godot 4.8 Strict Typing:** Never use `:=` on untyped `Dictionary.get()`, untyped `Array`/`Dictionary` indexing (`arr[i]`, `dict["k"]`), or untyped host references (`g.*`). Always declare explicit types or wrap in casts (`str()`, `int()`, `float()`, `bool()`, `Vector2()`, `Color()`).
- **Formatting:** **Tabs only** for indentation in all `.gd` files. Never spaces, never CRLF (`\r\n`) — Unix LF (`\n`) only.
- **No Shadowing / No Self-Ref:** Never shadow built-in `Object`/`Node`/`Control` names (`tr`, `get`, `set`, `name`, `position`, `size`, `visible`, `scale`, `rotation`, `modulate`) or member variables. Never reference a script's own `class_name` inside itself; preload peers via `const FooType = preload("res://scripts/...")`.
- **No-Scroll UI Policy:** Minimize scrolling across all strategic Bureaus, docks, and modals. The **only** permitted scrollable lists are in **battle mode**: (1) ship lists when many ships are present, (2) ship bridge squawks, and (3) action logs.
- **Zero New Top-Level Bureaus:** Integrate new 4X features into existing Bureaus (`Fleets`, `BuPers`, `BuShips`, `BuLog`, `BuRes`, `Budget`, `Diplo`, `ONI`).
- **Character & Flashpoint Rules:** Never assign Flag Officers to small-unit Flashpoints. Preserve `portrait_id`, `scarred`, `is_spotlight`, `battles`, and `battle_record` on officers, Nemeses, Minor Polity envoys, and Domestic Bloc reps.
- **Architecture & Safety:** Keep new 4X simulation logic in pure `RefCounted` classes under `scripts/strategic/` (`to_dict()` / `from_dict()`), keep strategic UI modular under `scripts/strategic/ui/`, and avoid growing `scripts/playtest.gd`. Do **not** write new headless tests (Owner standing rule).

## 4. Architecture & Module Map
- **Tactical Core:** `scripts/playtest.gd` (`10,012` lines), `scripts/combat/` (`missile_controller.gd`, `defense_resolver.gd`, `sensor_contact_ops.gd`, `countermissile_ops.gd`, `fire_control_links.gd`, `lac_ops.gd`, `pod_ops.gd`, `beam_ops.gd`, `cm_planner.gd`, `spatial_grid.gd`, `character_names.gd`, etc.).
- **Tactical UI & Art Loaders:** `scripts/ui/` (`ship_cad_renderer.gd`, `ship_art_library.gd`, `ship_plate_preview.gd`, `ship_card.gd`, `ship_card_ops.gd`, `tactical_hud_ops.gd`, `tactical_map_draw_ops.gd`, `deployment_ops.gd`, `portrait_library.gd`, `portrait_frame.gd`, `cic_theme.gd`, `cic_paged_list.gd`, `cic_widgets.gd`, `game_settings.gd`, etc.).
- **4X Campaign Core:** `scripts/strategic/` (`strategic_state.gd`, `empire_ai.gd`, `patrol_ops.gd`, `in_system_movement.gd`, `system_orrery_data.gd`, `fog_of_war.gd`, `sensor_net_system.gd`, `trade_lanes.gd`, `budget_ledger.gd`, `buships_system.gd`, `diplomacy_system.gd`, `frontier_ops.gd`, `logistics_convoys.gd`, `battle_dossier.gd`, `galactic_events.gd`, `flashpoint_ops.gd`, `character_cast.gd`).
- **4X UI Panels:** `scripts/strategic/strategic_map_ui.gd` + modular overlays in `scripts/strategic/ui/` (`star_system_view.gd`, `bupers_panel.gd`, `ship_designer_panel.gd`, `battle_dossier_panel.gd`, `diplomacy_panel.gd`, `oni_panel.gd`, `bulog_panel.gd`, `budget_panel.gd`, etc.).
- **Installed Assets:** `assets/portraits/` (`38` Keith Parkinson oil-on-linen `.webp` portraits, 4:5); `assets/ships/` (`13 of 19` Keith Parkinson oil-on-linen `640x360` `.webp` hero plates installed for `manticore/`, `haven/`, `andermani/` + `misc/clac.webp`).

## 5. Recently Built (Builds 180–195)
- **Builds 180–183 & 188 (Ship Graphics):** Cached procedural Holographic Blueprint CAD renderer (`ship_cad_renderer.gd`) with live throttle/pod/hit FX + Legacy/CAD toggle; `ShipArtLibrary` + click-to-toggle CAD Status vs. full-clarity 16:9 oil-on-linen art in `ShipCard` & BuShips; `13/19` hero plates installed; max-zoom ship name clearance fixed.
- **Builds 184–187 (Patrols, Investigation & Raider AI):** `patrol_ops.gd` Loop/Ping-Pong automated patrols (`10.0d` dwell, `60°` circumnavigation, sublight `depart_burn`), right-click **Investigate System** active-sensor sweeps, pirate/raider backline skirt-past AI, `1.6d` hyper-limit spool-up indicator, Navy `1.18x` intercept pursuit, and anti-blink-out hyper cooldown.
- **Build 189 (4X Campaign AI & Balance):** Goal-driven `empire_ai.gd` (RTB, sieges, defense, warfront pushes, frontier guard), dynamic fleet caps/keel doctrine, AI-vs-AI wars/peace/mothballing, deployment screen ship previews, and tactical AI surrender tuning.
- **Build 190 (`playtest.gd` Cleanup):** Extracted `sensor_contact_ops.gd` and `tactical_map_draw_ops.gd` (`12,109 -> 9,941` lines).
- **Builds 191–192 (Tactical Combat Depth):** `Sync impact (ToT)` + `Auto ToT` solver + automatic ballistic-coast fuel range extension (`min_coast_for_endurance()`), Emergency Overthrust turn boost (`+15%..+30%`) & thermal stress, and `CM custom` (`CM Rules` modal).
- **Build 193 (Pre-Battle ONI Intel Dossiers):** Fog-of-War `battle_dossier.gd` + 2-column zero-scroll `battle_dossier_panel.gd`.
- **Build 194 (Polish Pass 1):** Fixed sparse `CicPagedList` card stretching & `PortraitFrame` aspect clipping, ONI multi-slot staging, modal backdrops/ESC/pan locks, `<30%` heroic Spotlight threshold, and faction-key mismatches.
- **Build 195 (Polish Pass 2 — Performance):** Fixed `SpatialGrid.nearest()` ring early-out, memoized light-lag sensor checks, cached salvo `_det_f`, moved replay JSON export to battle end (`40`-cycle cap), cached `fleets_in_system()`, cached static Orrery geometry & patrol exit hops, sped up `TradeLanes`, and culled off-screen/paused 4X map/Orrery work.

## 6. Remaining Backlog & Decisions
- **Ship Graphics Phase 4 (Part 2):** Generate/install final `6` `.webp` plates (`assets/ships/silesia/{escort,cruiser,waller,podnought}.webp`, `assets/ships/misc/{lac,merchant}.webp`), re-render `manticore/podnought.webp` & `haven/podnought.webp` to look truly colossal vs. escorts/LACs, and paint out tiny `"150"` hull mark on `assets/ships/andermani/escort.webp`.
- **Further `playtest.gd` Modularization:** Extract replay capture/export, pre-battle placement/input handlers, and core per-ship missile/CM simulation loops (`_step`, `_step_missiles`, `_launch`, `_spawn_salvo`).
- **Unscheduled Tactical / Campaign Polish:** Maneuver carry-over across turn boundary, surprise-attack & amber-stamina crew alert rules, officer bridge casualties & escape pods, ship/officer XP trait expansion, enemy tactical parity (mines/silent running/pulses/ToT), and 4X campaign balance tuning after Builds 189–195 playtesting.
- **Explicitly Dropped:** In-battle fleet resupply/repair (supply ships may appear in battle, but must **not** resupply missiles or repair ships mid-battle).

## 7. Quick "Which Files to Attach" Guide
- **Finishing Ship Art Plates (`13/19 -> 19/19`):** Attach `GEMINI_HANDOFF.md` + `AGENTS.md` + `scripts/ui/ship_art_library.gd` (no `playtest.gd` edit needed unless bumping `BUILD_LABEL`).
- **`playtest.gd` Modularization / Tactical Combat:** Attach `GEMINI_HANDOFF.md` + `AGENTS.md` + `scripts/playtest.gd` + target `scripts/combat/*.gd` or `scripts/ui/*.gd` file(s).
- **4X Campaign / AI / Bureau UI Tuning:** Attach `GEMINI_HANDOFF.md` + `AGENTS.md` + `scripts/strategic/strategic_state.gd` + relevant `scripts/strategic/*.gd` or `scripts/strategic/ui/*.gd`.
