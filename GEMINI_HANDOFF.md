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
| `docs/MASTER_ROADMAP.md` | **High-level milestones, completed eras & approved 48v48 Performance Architecture Blueprint (Phases 0–4 + Conditional Phase 5)** |
| `docs/AAA_PRODUCTION_PLAN.md` | **20-packet AAA production blueprint (`20/20 Complete`, Builds 394–419) with Antigravity/Gemini tags & prompt cookbook** |
| `docs/HONORVERSE_LORE_BIBLE.md` | Canonical ship/uniform/character lore reference |
| `docs/archive/` | Completed design plans & Builds 1–180 archive (**do not treat as unfinished work**) |
| `tools/check_build.py` | Automated build-number sync, LF/tabs hygiene, clean staging & Godot `--check-only` gatekeeper |

---

## 2. Antigravity ↔ Gemini Relay Workflow & Copy-Paste Prompts

**How the Baton Works:**
- **`docs/AAA_PRODUCTION_PLAN.md`** holds all **20 atomic work packets** (`Build 394` → `Build 413`), tagged **`[Antigravity]`** (8 packets: multi-file engine refactors, Forward+ 3D/shaders/Blender, determinism, live Metal visual QA) or **`[Gemini]`** (12 packets: gameplay, UI/UX, 4X, narrative, audio/music).
- **`STATUS.md`** holds the **single live scoreboard** (`Live Build #` + **one** baton pointer in `## In-Progress Handoff`).
- **Golden Rule:** Never switch tools on an uncommitted dirty tree. Before switching (or when Antigravity tokens run low), run **Prompt B** so the repo is cleanly checkpointed and pushed via `git push ssh-origin main`.

### A. Session Opener *(Paste before every request in a new Gemini or Antigravity chat — or save as a Gemini Gem!)*
```text
PROJECT WORKFLOW RULES — READ BEFORE DOING ANYTHING:
1. Context First: Read `AGENTS.md` and `STATUS.md` before proposing or changing code. If executing the AAA plan, also read ONLY the single active packet in `docs/AAA_PRODUCTION_PLAN.md`. Do NOT read all of `PROJECT_NOTES.md` (only top 50 lines if needed) and do NOT treat files in `docs/archive/` as unfinished work.
2. Verify Against Reality: Before claiming any feature is missing or built, check the actual source files on disk (trust code + `STATUS.md` over older docs).
3. One Clean Scope: Work strictly on the task(s) I name below. If I mention a "note for future," log it under `## Playtest Inbox` in `STATUS.md` so it is never lost.
4. No Silent Drift (Mandatory Build Closeout): A build is NOT done until you have completed ALL of the following:
   - Check off `[x] Done (Build N)` on the packet header in `docs/AAA_PRODUCTION_PLAN.md` (if executing a packet).
   - Bump `BUILD_LABEL` in `scripts/playtest.gd`.
   - Update `STATUS.md`: update Live Build #, mark finished tasks `[x]` (or remove resolved Playtest Inbox items), update `Last 5 Builds`, and advance `## In-Progress Handoff` to the next packet.
   - Prepend a 1-bullet summary to `PROJECT_NOTES.md` (and update `docs/MASTER_ROADMAP.md` ONLY if a whole Phase finished).
   - Run `python3 tools/check_build.py` (LF/tabs, doc build-number sync, Godot `--check-only`, clean git staging) and fix any failures.
   - Commit ONLY intended files (never `.godot/`, `*.import`, `*.uid`, `*.translation`, `.DS_Store`, `data/rmn/daedalus_pilot.json`, `docs/Honor_Harrington_ePub/`) and push via `git push ssh-origin main`.
5. Plain-English Closeout Receipt: End with (a) what changed, (b) confirmation of `check_build.py` + commit hash, and (c) a short "What to Check in Godot" list (reminding me visual/runtime behavior is verified in Godot, and covering both `10s WeGo` and `Continuous Pause-and-Order` if tactical combat or pause UX was touched).

MY REQUEST FOR THIS SESSION:
[Write your task here]
```

### B. Token-Saver / Emergency Handoff Closer *(Run BEFORE switching away from Antigravity or Gemini)*
```text
PAUSE & HANDOFF: Do not start new work or new edits. Record a clean relay checkpoint:
1. Check `git status` and ensure no half-broken files are left behind (either finish the tiny in-flight edit cleanly or note exactly what is uncommitted).
2. Update `## In-Progress Handoff` at the top of `STATUS.md` with:
   - Exact current Live Build # & latest pushed commit hash
   - Active Packet ID from `docs/AAA_PRODUCTION_PLAN.md` (e.g., Packet 01 / Build 394)
   - Sub-tasks already DONE vs. sub-tasks REMAINING (exact checklist numbers & file names)
   - Any live bugs, verification results, or Godot visual findings to carry forward
   - Exact next step + files to touch for the next agent
3. If you only edited docs (`STATUS.md` / `docs/AAA_PRODUCTION_PLAN.md`), run `python3 tools/check_build.py --skip-godot` and commit/push `STATUS.md` (and `docs/AAA_PRODUCTION_PLAN.md` if updated). Then stop and print a 5-line plain-English handover summary so I can open a fresh Gemini/Antigravity chat cleanly.
```

### C. Hand Over Next Packet to Gemini *(Save Antigravity tokens — run any `[Gemini]` packet or resume a partial packet)*
```text
GEMINI RELAY HANDOVER — EXECUTE ONE PACKET CLEANLY:
1. Read `AGENTS.md`, `STATUS.md` (`## In-Progress Handoff`), and ONLY the active packet in `docs/AAA_PRODUCTION_PLAN.md` (plus its referenced Appendix recipes if needed). Do NOT read all of `PROJECT_NOTES.md`.
2. Verify current git HEAD matches `STATUS.md` and read the exact local `.gd`/`.gdshader` files named in the packet before editing (never edit from memory or web-copy code that strips tabs).
3. Strictly follow `AGENTS.md`: Godot 4.8 strict typing (no unsafe `:=`), tabs only, Unix LF, no shadowing built-ins, no new headless test scripts, no new top-level Bureaus, no new non-battle `ScrollContainer`s, single-owner care on `scripts/playtest.gd` and `scripts/strategic/strategic_state.gd`.
4. Implement **strictly** Packet [XX] (`Build [NNN]`) — or strictly the remaining sub-tasks listed in `STATUS.md` → `## In-Progress Handoff` if resuming a paused Antigravity packet. Do not jump ahead into later packets.
5. Mandatory closeout:
   - Mark `[x] Done (Build N)` in `docs/AAA_PRODUCTION_PLAN.md`.
   - Bump `BUILD_LABEL` in `scripts/playtest.gd`.
   - Update `STATUS.md` (Live Build #, Last 5 Builds, and point `Exact Next Step` to the next packet).
   - Prepend 1 bullet + update `Latest build:` in `PROJECT_NOTES.md`.
   - Run `python3 tools/check_build.py` (fix every error).
   - Commit strictly intended files (`Build <N> [Gemini]: ...`) and push via `git push ssh-origin main`.
6. Finish with a plain-English receipt: what changed, `check_build.py` result + commit hash, and a short **"What to Check in Godot"** list (including both `10s WeGo` and `Continuous Pause-and-Order` if battle/pause UX changed).
```

### D. Gemini Asset / Audio / Voice Generation Session *(Keeps art, shaders, TTS & music 100% consistent)*
```text
GEMINI ASSET / AUDIO GENERATION SESSION:
1. Read `AGENTS.md`, `STATUS.md`, and the **Appendix — Locked AI Asset, Shader, 3D & Audio Prompt Cookbook** inside `docs/AAA_PRODUCTION_PLAN.md`.
2. Follow the exact locked pipeline for this packet ([Packet 07 / 18 / 19]):
   - 2D Sprites/Ordnance: append Recipe A (`#FF00FF` magenta chroma-key, zero shadow/glow/haze) and run `tools/process_ship_sprite.py`. (Asteroids/moons should be Blender transparent renders, never black-background image-gen.)
   - Event/Hero/Ship Art: attach `assets/intro/<faction>.webp` as reference and prepend Recipe B (Faction Visual Bible livery & Honorverse hammerhead-spindle anatomy).
   - Shaders: follow Recipe C (`sim_time` never `TIME`, HDR2D luminance discipline `0.08–0.38` backdrops / `>1.2` emissives).
   - Neural VHF Radio Voices: follow Recipe E (Gemini TTS + faction/stress direction → `process_radio_dsp()` → `res://audio/voices/chatter/<event_id>/<personality>/01..02.ogg`).
   - Adaptive Music Stems: follow Recipe F (`tools/prepare_music.py`, `-16.0 LUFS / -1.5 dBTP`, gapless Vorbis `.ogg` for Godot 4.8 `AudioStreamSynchronized`).
3. List every generated file path, its resolution/sample rate, and any visual/audio quirks for Antigravity to verify live in Godot. Do NOT commit forbidden cache/import/uid files.
```

### E. Hand Back to Antigravity *(Audit Gemini's builds, run live Metal screenshots & take next `[Antigravity]` packet)*
```text
ANTIGRAVITY RETURN & SWEEP HANDOVER:
1. Read `AGENTS.md`, `STATUS.md`, and recent commits via `git log -n 10 --oneline` to see every `[Gemini]` build completed since the last Antigravity session.
2. Read the current active `[Antigravity]` packet in `docs/AAA_PRODUCTION_PLAN.md` (and any carry-forward notes in `STATUS.md` → `## In-Progress Handoff`).
3. Quick reconciliation audit on Gemini's recent builds: verify build-number sync, strict typing/LF/tabs via `python3 tools/check_build.py`, check for any regressions on `playtest.gd` or `strategic_state.gd`, and capture fresh live Metal screenshots via `/Applications/Godot.app/Contents/MacOS/Godot --path /Users/eriksr/Documents/GitHub/honor-fleet-game --windowed --resolution 1920x1080 --script res://tools/ui_audit.gd -- --res 1920x1080` (inspecting PNGs directly for visual issues, overlaps, bloom, and exit RID leaks).
4. Fix any small visual/regression defects spotted, then execute Packet [XX] (`Build [NNN]`) cleanly with before/after live Metal screenshots, `check_build.py`, doc updates, commit (`Build <N> [Antigravity]: ...`), and `git push ssh-origin main`.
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
- **Tactical Combat (`scripts/combat/`):** `battle_state.gd`, `battle_aar.gd`, `tactical_sim_loop.gd`, `parallel_sim_kernels.gd`, `mutiny_ops.gd`, `ship_breakup_vfx.gd`, `flagship_signals.gd`, `formation_ops.gd`, `formation_planner.gd`, `salvo_ops.gd`, `missile_controller.gd`, `defense_resolver.gd`, `sensor_contact_ops.gd`, `countermissile_ops.gd`, `sensor_assets_ops.gd`, `fire_control_links.gd`, `lac_ops.gd`, `pod_ops.gd`, `beam_ops.gd`, `boarding_ops.gd`, `strike_ops.gd`, `ship_menu_ops.gd`, `enemy_fire_ops.gd`, `engineering_ops.gd`, `damage_control_ops.gd`, `cm_planner.gd`, `fire_distribution.gd`, `escape_pods.gd`, `missile_types.gd`, `officer_traits.gd`, `stealth.gd`, `silent_running.gd`, `spatial_grid.gd`, `character_names.gd`.
- **Core Rules (`scripts/`):** `damage_resolver.gd`, `hit_location_grid.gd`, `ship_damage_state.gd`, `campaign_state.gd`.
- **Replay & Audio:** `scripts/replay/` (`replay_ops.gd`, `cycle_event_log.gd`), `scripts/audio/` (`tactical_audio.gd`, `tactical_audio_orchestrator.gd`, `music_manager.gd`, `music_stingers.gd`, `ui_audio.gd`).
- **Scenarios:** `scripts/scenarios/` (`scenario_data.gd`, `scenario_runtime.gd`, `scenario_editor_ops.gd`, `showcase_director.gd`).
- **Tactical UI & Art Loaders (`scripts/ui/`):** `main_menu_overlay.gd`, `tactical_input_ops.gd`, `battlespace_backdrop.gd`, `tactical_terrain_ops.gd`, `tactical_lod_cluster.gd`, `ship_3d_layer.gd`, `ship_cad_renderer.gd`, `ship_sprite_library.gd`, `ship_sprite_layer.gd`, `ordnance_sprite_library.gd`, `ship_art_library.gd`, `texture_cache_loader.gd`, `ship_plate_preview.gd`, `ship_card.gd`, `ship_card_ops.gd`, `tactical_radar.gd`, `tactical_hud_ops.gd`, `tactical_map_draw_ops.gd`, `titanic_multimesh_layer.gd`, `vector_vfx.gd`, `deployment_ops.gd`, `portrait_library.gd`, `portrait_frame.gd`, `cic_theme.gd`, `cic_paged_list.gd`, `cic_widgets.gd`, `floating_panel.gd`, `map_overlay_config.gd`, `game_settings.gd`, `settings_overlay.gd`, `glossary_overlay.gd`, `rich_tooltip_panel.gd`.
- **Forward+/Metal Shaders (`shaders/`):** `ship_hull.gdshader` (`instance uniform` single-material batching), `impeller_wedge.gdshader`, `sidewall_ripple.gdshader`, `missile_body.gdshader`, `explosion_fireball.gdshader`, `smoke_puff.gdshader`, `shockwave_overlay.gdshader`, `space_nebula_backdrop.gdshader`, `galaxy_backdrop.gdshader`.
- **4X Campaign Core (`scripts/strategic/`):** `strategic_state.gd`, `strategic_balance_data.gd`, `strategic_bridge_ops.gd`, `command_cycle.gd`, `campaign_bookmarks.gd`, `convoy_warfare.gd`, `autonomous_detachments.gd`, `empire_ai.gd`, `empire_identity.gd`, `faction_voice.gd`, `officer_morale.gd`, `solarian_crisis.gd`, `patrol_ops.gd`, `in_system_movement.gd`, `system_orrery_data.gd`, `fog_of_war.gd`, `sensor_net_system.gd`, `trade_lanes.gd`, `budget_ledger.gd`, `buships_system.gd`, `bupers_system.gd`, `bulog_system.gd`, `bures_system.gd`, `diplomacy_system.gd`, `frontier_ops.gd`, `logistics_convoys.gd`, `battle_dossier.gd`, `galactic_events.gd`, `flashpoint_ops.gd`, `character_cast.gd`, `oni_system.gd`, `pirate_ops.gd`, `ship_designer.gd`, `civilian_traffic.gd`, `fleet_ops.gd`.
- **4X UI Panels (`scripts/strategic/ui/`):** `strategic_map_ui.gd`, `galaxy_canvas_renderer.gd` + modular overlays (`admiralty_outliner.gd`, `commission_orders_modal.gd`, `first_command_advisor.gd`, `cycle_briefing_modal.gd`, `star_system_view.gd`, `bupers_panel.gd`, `ship_designer_panel.gd`, `buships_panel.gd`, `battle_dossier_panel.gd`, `diplomacy_panel.gd`, `oni_panel.gd`, `bulog_panel.gd`, `budget_panel.gd`, `dispatch_bubble_bar.gd`, `fleet_org_modal.gd`, `ship_dossier_modal.gd`, `victory_modal.gd`).
- **Offline Utilities (`tools/`):** `check_build.py` (build gatekeeper), `process_ship_sprite.py` (sprite cutout/WebP processor), `generate_cic_chatter.py` (VHF radio chatter generator), `build_combat_sfx.py` (combat SFX generator), `prepare_music.py` (music mastering), `ui_audit.gd` / `run_ui_audit.sh`.
- **Installed Assets (`assets/` & `audio/`):** `portraits/` (`154/154` chiaroscuro oil-on-linen `.webp`), `ships/` (`19/19` hero plates), `events/` (`36/36` widescreen event plates), `ship_sprites/` (`52/52` `1024px` top-down hulls), `ship_models/` (`52/52` 3D `.glb` warships & stations + shared escape pod + `1024×1024` armor trim set), `ordnance/` (`4/4` `1024px` sprites), `intro/` (`4/4` fleet paintings), `audio/sfx/` (`99` studio-mastered WAVs), `audio/cic_chatter/` (`48` ambient VHF murmur clips), `audio/voices/chatter/` (`44` event-matched neural VHF voice WAVs), `music/` (`46` mastered soundtrack tracks + active 3-stem suites), `terrain/` (`3/3` clean-alpha Blender renders), `fonts/`.
