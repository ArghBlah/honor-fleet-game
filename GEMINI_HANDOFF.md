# Honor of the Fleet — Evergreen Architecture & Prompt Playbook

> **Looking for the current build #, Playtest Inbox, or Active Work Queue?**  
> Read **[`STATUS.md`](STATUS.md)** — it is the single live scoreboard. This file is strictly an **evergreen** reference map and workflow guide so it never goes stale between builds.

---

## 1. "One Fact, One File" Doc Map

| File | Single Job |
|---|---|
| `STATUS.md` | **Live scoreboard** — Build #, Playtest Inbox, Active Work Queue (`[Gemini]` / `[Antigravity]`), In-Progress Handoff, Last 5 Builds |
| `AGENTS.md` | **Immutable rules** — Godot 4.8 strict typing, tabs/LF, UI boundaries, mandatory build closeout |
| `GEMINI_HANDOFF.md` *(this file)* | **Evergreen architecture map + copy-paste boilerplate prompts** |
| `PROJECT_NOTES.md` | **Append-only build history** (Builds 181+; top 50 lines only!) |
| `docs/MASTER_ROADMAP.md` | **High-level future milestones & completed eras** |
| `docs/HONORVERSE_LORE_BIBLE.md` | Canonical ship/uniform/character lore reference |
| `docs/archive/` | Completed design plans & Builds 1–180 archive (**do not treat as unfinished work**) |
| `tools/check_build.py` | Automated build-number sync, LF/tabs hygiene, clean staging & Godot `--check-only` gatekeeper |

---

## 2. Copy-Paste Boilerplate Prompts

### A. Session Opener *(Paste before every request in a new Gemini or Antigravity chat — or save as a Gemini Gem!)*
```text
PROJECT WORKFLOW RULES — READ BEFORE DOING ANYTHING:
1. Context First: Read `AGENTS.md` and `STATUS.md` before proposing or changing code. Do NOT read all of `PROJECT_NOTES.md` (only top 50 lines if needed) and do NOT treat files in `docs/archive/` as unfinished work.
2. Verify Against Reality: Before claiming any feature is missing or built, check the actual source files on disk (trust code + `STATUS.md` over older docs).
3. One Clean Scope: Work strictly on the task(s) I name below. If I mention a "note for future," log it under `## Playtest Inbox` in `STATUS.md` so it is never lost.
4. No Silent Drift (Mandatory Build Closeout): A build is NOT done until you have completed ALL of the following:
   - Bump `BUILD_LABEL` in `scripts/playtest.gd`.
   - Update `STATUS.md`: update Live Build #, mark finished tasks `[x]` (or remove resolved Playtest Inbox items), update `Last 5 Builds`, and note any unfinished follow-up under `## In-Progress Handoff`.
   - Prepend a 1-bullet summary to `PROJECT_NOTES.md` (and update `docs/MASTER_ROADMAP.md` ONLY if a major milestone finished).
   - Run `python3 tools/check_build.py` (LF/tabs, doc build-number sync, Godot `--check-only`, clean git staging) and fix any failures.
   - Commit ONLY intended files (never `.godot/`, `*.import`, `*.uid`, `*.translation`, `.DS_Store`, `data/rmn/daedalus_pilot.json`, `docs/Honor_Harrington_ePub/`) and push via `git push ssh-origin main`.
5. Plain-English Closeout Receipt: End with (a) what changed, (b) confirmation of `check_build.py` + commit hash, and (c) a short "What to Check in Godot" list (reminding me visual/runtime behavior is verified in Godot).

MY REQUEST FOR THIS SESSION:
[Write your task here]
```

### B. Token-Saver / Emergency Handoff Closer *(Paste when a chat gets long or tokens run low)*
```text
PAUSE & HANDOFF: Do not start new work. Update the `## In-Progress Handoff` section at the top of `STATUS.md` with: (1) exact current build & commit, (2) what is half-done or verified, (3) exact next step + files to touch, and (4) any open bugs/decisions. Commit `STATUS.md` if changed, then stop so I can continue cleanly in a fresh chat.
```

---

## 3. Working With the Owner
- **Plain English:** The owner is not a software developer. Keep explanations clear and non-technical, ask before major design changes, and make reasonable small choices directly (stating what you chose).
- **Division of Labor:**
  - **Google Gemini (`[Gemini]`):** Incremental single-area features, tuning, content/scenarios, small bugs, UI tweaks.
  - **Google Antigravity (`[Antigravity]`):** Multi-file refactors, shaders/VFX/sprites/audio pipelines, performance passes, full audits, reconciliation sweeps every ~10 Gemini builds.
- **Read Local Source First:** Always read the exact current `.gd` file(s) from disk before editing — never guess code from memory or copy from GitHub web UI (which strips tabs).

---

## 4. Evergreen Architecture & Module Map
- **Entry Scene:** `scenes/playtest.tscn` → `scripts/playtest.gd` (tactical canvas + host wiring).
- **Tactical Combat (`scripts/combat/`):** `battle_state.gd`, `battle_aar.gd`, `ship_breakup_vfx.gd`, `flagship_signals.gd`, `formation_ops.gd`, `formation_planner.gd`, `salvo_ops.gd`, `missile_controller.gd`, `defense_resolver.gd`, `sensor_contact_ops.gd`, `countermissile_ops.gd`, `sensor_assets_ops.gd`, `fire_control_links.gd`, `lac_ops.gd`, `pod_ops.gd`, `beam_ops.gd`, `boarding_ops.gd`, `strike_ops.gd`, `ship_menu_ops.gd`, `enemy_fire_ops.gd`, `engineering_ops.gd`, `damage_control_ops.gd`, `cm_planner.gd`, `fire_distribution.gd`, `escape_pods.gd`, `missile_types.gd`, `officer_traits.gd`, `stealth.gd`, `silent_running.gd`, `spatial_grid.gd`, `character_names.gd`.
- **Core Rules (`scripts/`):** `damage_resolver.gd`, `hit_location_grid.gd`, `ship_damage_state.gd`, `campaign_state.gd`.
- **Replay & Audio:** `scripts/replay/` (`replay_ops.gd`, `cycle_event_log.gd`), `scripts/audio/tactical_audio.gd`.
- **Scenarios:** `scripts/scenarios/` (`scenario_data.gd`, `scenario_runtime.gd`, `scenario_editor_ops.gd`).
- **Tactical UI & Art Loaders (`scripts/ui/`):** `main_menu_overlay.gd`, `tactical_input_ops.gd`, `battlespace_backdrop.gd`, `tactical_terrain_ops.gd`, `ship_cad_renderer.gd`, `ship_sprite_library.gd`, `ship_sprite_layer.gd`, `ship_art_library.gd`, `texture_cache_loader.gd`, `ship_plate_preview.gd`, `ship_card.gd`, `ship_card_ops.gd`, `fleet_silhouette_dock.gd`, `tactical_radar.gd`, `tactical_hud_ops.gd`, `tactical_map_draw_ops.gd`, `titanic_multimesh_layer.gd`, `vector_vfx.gd`, `deployment_ops.gd`, `portrait_library.gd`, `portrait_frame.gd`, `cic_theme.gd`, `cic_paged_list.gd`, `cic_widgets.gd`, `floating_panel.gd`, `map_overlay_config.gd`, `game_settings.gd`.
- **Forward+/Metal Shaders (`shaders/`):** `ship_hull.gdshader` (`instance uniform` single-material batching), `impeller_wedge.gdshader`, `sidewall_ripple.gdshader`, `missile_body.gdshader`, `explosion_fireball.gdshader`, `smoke_puff.gdshader`, `shockwave_overlay.gdshader`.
- **4X Campaign Core (`scripts/strategic/`):** `strategic_state.gd`, `strategic_bridge_ops.gd`, `command_cycle.gd`, `campaign_bookmarks.gd`, `convoy_warfare.gd`, `autonomous_detachments.gd`, `empire_ai.gd`, `patrol_ops.gd`, `in_system_movement.gd`, `system_orrery_data.gd`, `fog_of_war.gd`, `sensor_net_system.gd`, `trade_lanes.gd`, `budget_ledger.gd`, `buships_system.gd`, `bupers_system.gd`, `bulog_system.gd`, `bures_system.gd`, `diplomacy_system.gd`, `frontier_ops.gd`, `logistics_convoys.gd`, `battle_dossier.gd`, `galactic_events.gd`, `flashpoint_ops.gd`, `character_cast.gd`, `oni_system.gd`, `pirate_ops.gd`, `ship_designer.gd`, `civilian_traffic.gd`, `fleet_ops.gd`.
- **4X UI Panels (`scripts/strategic/ui/`):** `strategic_map_ui.gd` + modular overlays (`cycle_briefing_modal.gd`, `star_system_view.gd`, `bupers_panel.gd`, `ship_designer_panel.gd`, `buships_panel.gd`, `battle_dossier_panel.gd`, `diplomacy_panel.gd`, `oni_panel.gd`, `bulog_panel.gd`, `budget_panel.gd`, `dispatch_bubble_bar.gd`, `fleet_org_modal.gd`, `ship_dossier_modal.gd`).
- **Offline Utilities (`tools/`):** `check_build.py` (build gatekeeper), `process_ship_sprite.py` (sprite cutout/WebP processor), `generate_cic_chatter.py` (VHF radio chatter generator), `ui_audit.gd` / `run_ui_audit.sh`.
- **Installed Assets (`assets/`):** `portraits/` (`74/74` Keith Parkinson oil-on-linen `.webp`), `ships/` (`19/19` hero plates), `ship_sprites/` (`52/52` top-down hulls — 100% faction × tier coverage), `intro/` (`4/4` fleet paintings), `audio/cic_chatter/` (`48` VHF radio intercom `.wav` clips), `terrain/`, `fonts/`.
