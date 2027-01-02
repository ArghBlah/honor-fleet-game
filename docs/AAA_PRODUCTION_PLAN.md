# Honor of the Fleet — 20-Packet AAA Production Plan

> **Master Technical Blueprint (Build 393 → Build 413)**  
> Companion to **`AGENTS.md`** (engineering rules), **`STATUS.md`** (single live scoreboard & active baton pointer), and **`GEMINI_HANDOFF.md`** (evergreen architecture map & Antigravity ↔ Gemini relay prompts).

---

## Baton Rules ("One Fact, One File")

1. **Single Live Scoreboard:** `STATUS.md` always holds the live `Build #`, `In-Progress Handoff`, and **one** active baton pointer (`Exact Next Step + Files to Touch`). Never duplicate the full 20-packet backlog inside `STATUS.md`.
2. **Master Blueprint:** This file (`docs/AAA_PRODUCTION_PLAN.md`) holds the full 20-packet spec, exact file/line anchors, owner routing, and acceptance checks. Check off `[x] Done (Build N)` directly on each packet header as it ships.
3. **Antigravity vs. Gemini Routing (Token Conservation):**
   - **`[Antigravity]` (8 packets):** Reserved for multi-file engine refactors, Forward+ 3D/shader/Blender pipelines, determinism/architecture work, and live Metal screenshot verification (`tools/ui_audit.gd`).
   - **`[Gemini]` (12 packets):** Self-contained gameplay, UI/UX, 4X economy/diplomacy/narrative, audio mix, and asset-generation builds. Splitting 8 / 12 stretches Antigravity tokens roughly **3×** further while keeping visual/architectural quality gated by Antigravity.
4. **Zero Half-Done Handovers:** Never switch tools mid-edit on a dirty working tree. When ending a session (or running low on tokens), run **Prompt B** (`GEMINI_HANDOFF.md`) to log exact sub-tasks done vs. remaining in `STATUS.md` → `## In-Progress Handoff` and commit/push any clean checkpoint.
5. **Mandatory Per-Packet Closeout Checklist:**
   - [ ] Check off `[x] Done (Build N)` on the packet header in this file.
   - [ ] Bump `BUILD_LABEL` in `scripts/playtest.gd`.
   - [ ] Update `STATUS.md` (Live Build #, Last Feature Commit notes, Last 5 Builds, and advance the baton pointer in `## In-Progress Handoff` to the next packet).
   - [ ] Prepend a 1-bullet summary & update `Latest build:` in `PROJECT_NOTES.md` (update `docs/MASTER_ROADMAP.md` only when a whole Phase finishes).
   - [ ] Run `python3 tools/check_build.py` (must pass 4/4 — build sync, LF/tabs, clean staging, Godot `--check-only`).
   - [ ] Commit strictly intended files (`Build <N> [Antigravity|Gemini]: ...`) — never `.godot/`, `*.import`, `*.uid`, `*.translation`, `.DS_Store`, `docs/Honor_Harrington_ePub/`, or `data/rmn/daedalus_pilot.json` — and push via `git push ssh-origin main`.
   - [ ] For visual/3D/shader/UI packets handled by `[Antigravity]`, capture and inspect live Metal screenshots via `tools/ui_audit.gd` at `1920×1080` (and `1280×720` when layout changes).

---

## Packet Overview

| Phase | Packets | Builds | Antigravity | Gemini | Focus |
|---|---|---|---|---|---|
| **Phase 1 — Foundation** | 01–04 | 394–397 | 3 (`01, 03, 04`) | 1 (`02`) | Critical bug fixes, UI overlaps, save safety, determinism, mid-battle save |
| **Phase 2 — Vertical Slice ("Homeworld Leap")** | 05–11 | 398–404 | 3 (`05, 06, 07`) | 4 (`08, 09, 10, 11`) | 3D HDR/IBL/shadows, GPU nebula & contrails, Blender surface pass, game feel, zoom audio, pause UX, 4X outliner & Day-1 advisor |
| **Phase 3 — Clever Play, Deep 4X & Scaling** | 12–20 | 405–413 | 2 (`12, 20`) | 7 (`13–19`) | Weaponized terrain, ship tricks, crew overclocks, 4X economy/tech/diplomacy, faction voice, neural TTS, vertical music stems, data-driven sign-off |

---

## Phase 1 — Foundation, Critical Bugs & Stability

### [x] Done (Build 394) — Packet 01 — Critical "Silent Sabotage" Bug Fixes & Live Build 393 UI Overlap Fixes
- **Target Build:** `Build 394` · **Owner:** `[Antigravity]` · **Effort:** `M`
- **Goal:** Fix every confirmed live bug that silently disables existing features across 4X AI, Narrative Chains, Tactical VFX, Audio/Music, Accessibility, and live Build 393 HUD layout overlaps.
- **Exact Tasks & Files/Line Anchors:**
  1. **Unfreeze AI Navies:**
     - `scripts/strategic/buships_system.gd:1653` — in `_complete_build()`, for AI factions route newly commissioned ships to an active mobile `"patrol"` fleet in-system (or spawn a new `"patrol"` fleet) once the local `"guard"` fleet reaches garrison cap (`3–4` ships).
     - `scripts/strategic/empire_ai.gd:83` & `scripts/strategic/strategic_state.gd:1997` — allow `"guard"` fleets to sortie or auto-split a mobile strike wing via `FleetOpsType.split_fleet()` when a neighboring owned system is besieged/blockaded, or when at war with `>= 6` ships in the garrison.
  2. **Fix Invalid Bloc IDs in All 12 Narrative Chains & Monopole Tiers:**
     - `scripts/strategic/narrative_chains.gd:1453-1949` & `scripts/strategic/monopole_system.gd:302-308` — remap `"navy" -> "admiralty"`, `"merchant" -> "merchants"`, `"crown" -> "nobility"`, populist/frontier -> `"public"`, and convert `"reformers"` / `"old_guard"` calls into `DomesticFactionsType.nudge_bloc_lean(state, pf, "admiralty", ±delta)` + `adjust_bloc(..., "admiralty", ...)`.
     - `scripts/strategic/domestic_factions.gd` (`adjust_bloc()`) — add a defensive alias/warning guard so invalid bloc IDs never silently no-op in future events.
  3. **Wire Missing Strategic Modifiers, Treaty Checks & Anomaly Burn Bug:**
     - `scripts/strategic/strategic_state.gd:fleet_power()` (`~1466`) — multiply by empire relics' `combat_mult` product (and carry into battle).
     - `scripts/strategic/sensor_net_system.gd` & `scripts/strategic/fog_of_war.gd` — apply `sys["modifiers"]` `sensor_bonus` to station/sensor-net ping reach.
     - `scripts/strategic/gunboat_diplomacy.gd:123`, `scripts/strategic/autonomous_detachments.gd:173`, `scripts/strategic/strategic_state.gd:1499` — replace broken `get_treaty(...) == "alliance"` checks with `SolarianCrisisType.is_in_grand_alliance(...)` (until Packet 16 introduces a full bilateral `"alliance"` treaty tier).
     - `scripts/strategic/galactic_events.gd:411-416` — move `surveyed[sys_id] = true` to **after** checking active-event slot availability and cooldown so frontier systems don't permanently lose anomaly eligibility.
  4. **Restore Build 332 EW / PD / CM VFX Under `NeonCanvas`:**
     - `scripts/ui/vector_vfx.gd:1049-1112` (and verify `scripts/ui/tactical_map_draw_ops.gd:1132`) — port directional `arc_center` / `arc_half` jamming wavefront arcs, radar-static ticks, and `is_intercept` 4-point white/cyan diamond PD/CM intercept bursts from `light_show_ops.gd:220-344` into `VectorVfx.draw_neon_layer()` with HDR multipliers, and scale `grow = clampf(px / 28.0, 0.35, 2.2)` so zoomed-out battles stay crisp.
  5. **Fix Orchestral Stinger Ducking/Muffling, Permanent Music Locks & Audio Glitches:**
     - `scripts/audio/tactical_audio.gd` & `scripts/audio/music_manager.gd:111-118` — create a dedicated `Music_Stingers` bus (sends to `Master`) exempt from `_explosion_duck` and pause LPF; update `scripts/playtest.gd:4603` so `tac_paused_mix` is disabled when `state == "over"` or `SettingsOverlayType.is_open()`.
     - `scripts/playtest.gd:4619, 7418, 8793` — add clean decay timers to `_music_recent_4x_defeat` (`14` campaign days or `240s` real time, reset on new/load campaign) and `_music_battle_capital_lost` (`75s` climax boost); fix the dead duplicate `has_contact` branch in `music_manager.gd:169-177`; normalize `(1)` suffix in `music_manager.gd:215-225` so `Clockwork Ostinato(1)` displays cleanly.
     - `scripts/ui/settings_overlay.gd:1481-1488` — load `assets/audio/sfx/<kind>_01.wav` variants when auditioning SFX instead of calling legacy `TacticalAudioType.synth_clip()`.
     - `scripts/audio/tactical_audio.gd:411-415` — stop mid-word radio truncation on pause (let playing clip finish; block only new clips while paused).
     - `scripts/playtest.gd:4564` / `tactical_audio.gd:494-495` — fade ambience smoothly over `0.25s` (or keep gently ducked) instead of hard-stopping on Esc/Settings.
  6. **Colorblind Bypass, Wedge Interposition Cone & Fallback Font Leaks:**
     - `scripts/ui/cic_theme.gd:206-214` — apply `COLORBLIND_TOKEN_OVERRIDES` inside `palette_def()` (returning a merged dictionary) so all 7 direct callers inherit colorblind tokens.
     - `scripts/ui/tactical_radar.gd:113-124` — use `CicTheme.token("alert")` / `CicTheme.token("accent_primary")` and draw hostile **diamonds** vs. friendly **circles/chevrons**.
     - `scripts/playtest.gd:6902` (`_find_wedge_interposer`) — enforce actual geometric interposition (escort lies within `±35°` of the incoming threat vector from `_from_point` within `6 hx`).
     - `scripts/ui/tactical_transition_overlay.gd:92-96` & `scripts/ui/timeline_strip.gd:85` — replace `ThemeDB.fallback_font` with `CicThemeType.bold_font()` / `mono_font()`.
  7. **Fix All 4 Live Build 393 UI Overlaps (Caught in Metal Captures):**
     - Relocate the `0–100` CIC Zoom Meter (`scripts/ui/tactical_map_draw_ops.gd`) clear of left `FLEET` and `SCENARIO` panels (dock beside the right edge of the left rail or above the bottom-left bar with zero text overlap).
     - Fix placement-phase `SCENARIO` card overlapping behind `FLEET` (`04_tactical_basilisk.png`).
     - Subtract the docked right `SELECTED` panel width from `MapOverlayConfig.layout_non_overlapping_labels()` viewport safe bounds so world labels never clip under `SELECTED` (`04d_tactical_station_zoom.png`).
     - Fix Build 392 BuPers single-line officer header truncation (`[M:75%] [Merchants]`) by moving morale/bloc chips onto a compact second sub-line or shortened pills, and resolve `sparse_pagers=1` reported on BuPers (`scripts/strategic/ui/bupers_panel.gd`).
- **Verification Criteria:**
  - `python3 tools/check_build.py` passes 4/4.
  - 365-day campaign confirms AI sorties newly built capitals, narrative chains shift real bloc loyalty/lean, and relics/sensor bonuses apply.
  - Dual-Mode (`10s WeGo` + `Continuous`) battle check: directional EW wavefronts + diamond PD/CM bursts visible; stingers stay bright on capital loss & battle end; `_music_recent_4x_defeat` decays; deuteranopia mode recolors header/timeline/radar; wedge interposition respects threat bearing.
  - Live `1920×1080` Metal `tools/ui_audit.gd` captures show zero Zoom Meter / `SCENARIO` / `SELECTED` overlaps and `sparse_pagers=0` + clean officer headers on BuPers.

---

### [x] Done (Build 395) — Packet 02 — PC Settings Completeness, Save Safety & Custom Control Scaling
- **Target Build:** `Build 395` · **Owner:** `[Gemini]` · **Effort:** `M`
- **Goal:** Ship standard PC video/camera/accessibility settings, eliminate silent save-loss traps, and make custom `_draw()` tactical HUD controls respect `GameSettings.text_scale()`.
- **Exact Tasks & Files/Line Anchors:**
  1. **PC Video, Performance & Camera Settings (`scripts/ui/game_settings.gd`, `scripts/ui/settings_overlay.gd`):**
     - Add persisted settings + UI controls (Display tab, zero scrollbars): **Window Mode** (`Windowed` / `Borderless Fullscreen` / `Fullscreen` via `DisplayServer.window_set_mode`), **VSync**, **Max FPS Cap** (`30 / 60 / 120 / Unlimited`), **3D MSAA** (`Off / 2x / 4x` wired to `Ship3DLayer`), **Edge-Scroll toggle**, **Pan Speed** & **Zoom Speed / Invert Wheel** sliders, **Screen-Shake toggle**, and **Flash/Strobe Reduction toggle**.
  2. **Save Safety & Error Boundaries:**
     - `scripts/strategic/strategic_bridge_ops.gd:48-52` — when `load_from_disk()` fails on **Continue Campaign**, show an explicit error modal offering **Open Save Browser** (`.bak`/autosaves) instead of silently launching a brand-new Manticore campaign.
     - `scripts/ui/save_browser_overlay.gd:199-221` — add two-click confirmation for **Delete** and **Overwrite**, and disable **Load** when `sd.get("corrupt", false)` is true.
     - `scripts/strategic/strategic_state.gd:3468` (`from_dict()`) — validate `"version"` (reject incompatible future versions with a clear message; log a toast when `.bak` recovery is used).
  3. **Custom `_draw()` Scaling & Dynamic Subtitle Height:**
     - Route `scripts/ui/readout_strip.gd:9-10`, `scripts/ui/timeline_strip.gd:15-16`, and `scripts/ui/ship_card.gd:17-24` font sizes & key Y-offsets through `GameSettings.text_scale()` / `scaled_px()` and `CicTheme` fonts.
     - Make `scripts/ui/radio_subtitle_banner.gd:34-37` height grow cleanly to fit wrapped lines at `130–145%` text scale without clipping.
- **Verification Criteria:**
  - `check_build.py` passes 4/4.
  - All new Video/Camera/Accessibility toggles persist across restart.
  - Corrupting a test save slot disables `Load` and surfaces recovery modal on `Continue`; Delete and Overwrite require 2 clicks.
  - Dual-Mode (`10s WeGo` + `Continuous`): verify `ReadoutStrip`, `TimelineStrip`, `ShipCard`, and `RadioSubtitleBanner` remain legible and unclipped at `100%` and `135%` text scale.

---

### [x] Done (Build 396) — Packet 03 — Fixed-Timestep Determinism, VFX Time-Scale Sync, Renderer-Decoupled LOS & Exit Leak Cleanup
- **Target Build:** `Build 396` · **Owner:** `[Antigravity]` · **Effort:** `M`
- **Goal:** Make tactical combat deterministic across refresh rates, freeze/scale all VFX accurately under pause and `0.5x–8x`, decouple simulation LOS from `_draw()`, trim 3D pools between battles, and eliminate live exit RID leaks.
- **Exact Tasks & Files/Line Anchors:**
  1. **Fixed-Timestep Accumulator & Seeded Tactical RNG:**
     - `scripts/playtest.gd:4695-4706` — convert `_process` simulation stepping to a strict `_sim_accum += exec_dt; while _sim_accum >= SIM_STEP: _step(SIM_STEP); _sim_accum -= SIM_STEP` accumulator (capping steps per frame without silently dropping fractional remainder).
     - `scripts/playtest.gd:917, 7594` & `scripts/combat/ship_breakup_vfx.gd:38` — replace non-seeded `randomize()` / global `randi()` with a deterministic per-battle seed stored on battle state.
  2. **Unified VFX Time-Scale & Pause Freeze:**
     - `scripts/playtest.gd:4656, 4709-4718` & `scripts/ui/vector_vfx.gd:680` & `scripts/combat/ship_breakup_vfx.gd:479` — pass `vfx_dt` (`sim_speed`-scaled, `0.0` when paused) to `vector_vfx.step()` so `warp_waves`, `embers`, `impact_puffs`, `detonations`, `shockwaves`, `fireballs`, and `smoke_puffs` freeze cleanly when paused and match blast rings at `0.5x–8x`.
     - Replace wall-clock `cad_hit_until_ms` (`playtest.gd:9100`, `tactical_map_draw_ops.gd:2957`) with sim-time `cad_hit_until_t = game_time + 0.36` so pausing on a hull hit freezes the flash.
     - Decay active camera shake smoothly over `0.15s` when pausing instead of snapping to `Vector2.ZERO` in 1 frame.
  3. **Decouple `TacticalTerrainOps` From `_draw()`:**
     - Move `TacticalTerrainOps` ownership out of `tactical_map_draw_ops.gd:295` into `BattleState` / battle initialization so `sensor_contact_ops.gd:567` queries simulation state directly (even before frame 1 or headlessly).
  4. **Memory Hygiene & Live Exit Leaks:**
     - Add `Ship3DLayer.trim_unused_pools(warm_floor := 4)` called on battle exit (`scripts/ui/ship_3d_layer.gd`).
     - Audit and resolve the live Build 393 exit leaks (`37 ObjectDB instances`, `6 Texture RIDs`, `1 CanvasItem RID`, `9 ShapedTextData`, `2 FontAdvanced`).
- **Verification Criteria:**
  - `check_build.py` passes 4/4.
  - Same battle seed produces consistent opening trajectories across frames.
  - Dual-Mode (`10s WeGo` + `Continuous`): pausing mid-explosion freezes fireballs/smoke/embers/hit-flash cleanly; camera shake settles smoothly; `0.5x` and `4x` keep VFX in lockstep with blast rings.
  - Running `tools/ui_audit.gd` prints **0 leaked ObjectDB / Texture / CanvasItem RIDs** on exit.

---

### [x] Done (Build 397) — Packet 04 — Mid-Battle Save/Load & Expanded Before/After Visual Audit Suite
- **Target Build:** `Build 397` · **Owner:** `[Antigravity]` · **Effort:** `M`
- **Goal:** Allow players to save and resume long tactical battles mid-fight, and upgrade `tools/ui_audit.gd` so every Phase 2/3 visual build gets crisp automated before/after screenshots.
- **Exact Tasks & Files/Line Anchors:**
  1. **Mid-Battle Save/Load (`scripts/combat/battle_state.gd`, `scripts/playtest.gd`, `scripts/ui/pause_menu_overlay.gd`):**
     - Implement `BattleState.to_dict()` / `from_dict()` persisting ship positions/velocities/facings/rolls/damage/magazines/crew/orders, active salvos, pods, LAC wings, probes/satellites/mines, contacts, control groups, formations, cycle timer, `damage_rng.state`, and mutiny/boarding timers.
     - Wire **Save Battle** / **Load Battle** into `PauseMenuOverlay` during tactical battles (hardcoded `user://battle_save.json` with atomic `.tmp` write, data-only `JSON.parse_string()` + numeric clamping per `AGENTS.md`).
  2. **Expanded `tools/ui_audit.gd` Capture Targets:**
     - Add `--shots review_pack` targets: `closeup_3d_warships` (close-up hull + station + damage shader + active VFX), `mid_battle_paused` (active salvos, beams, contrails, paused amber frame), `large_battle_lod` (First Battle of Manticore zoomed out showing Tier 2/3 icons & clusters), and `victory_aar` (after-action report modal).
- **Verification Criteria:**
  - `check_build.py` passes 4/4.
  - Dual-Mode (`10s WeGo` + `Continuous`): save mid-battle during an active 12v12 missile exchange, exit/reload, and verify identical ship positions, vectors, salvos, damage, and replay state.
  - Run `tools/ui_audit.gd -- --res 1920x1080 --shots review_pack` and confirm all 4 new PNGs save cleanly with zero leaks.

---

## Phase 2 — Vertical Slice Polish: *"The Homeworld Leap"*

### [x] Done (Build 398) — Packet 05 — 3D Ship Lighting, HDR Bloom, Space IBL, Self-Shadows & Blown-Out Shipyard Fix
- **Target Build:** `Build 398` · **Owner:** `[Antigravity]` · **Effort:** `M`
- **Goal:** Eliminate flat plastic shading and the pure-white blown-out 3D shipyard (`HMSS Hephaestus`), unlock true optical HDR bloom on 3D emissives, add space-tinted metallic reflections + crisp solar self-shadows, and kill triple-stacked wedges.
- **Exact Tasks & Files/Line Anchors:**
  1. **Fix Overexposure & Unblock 3D HDR Bloom (`scripts/ui/ship_3d_layer.gd:74-127`, `scripts/ui/vector_vfx.gd:141-158`):**
     - Enable HDR pass-through on `_sub_vp` (`use_hdr_2d = true` with linear internal tonemap `TONE_MAPPER_LINEAR` so emissive values `> 1.12` survive compositing into the main viewport's glow pass).
     - Rebalance 3-point light rig intensities so white RMN armor and `HMSS Hephaestus` retain crisp gantry contrast and sunlit/shadowed facets instead of blowing out pure white (`04d_tactical_station_zoom.png`).
     - Move `TONE_MAPPER_ACES` (or `TONE_MAPPER_AGX` in Godot 4.8) onto the **main** `WorldEnvironment` (`vector_vfx.gd`), expand glow to **5 smooth mip levels** (`0=0.25, 1=0.55, 2=0.80, 3=0.45, 4=0.20`), add subtle filmic color grading (`adjustment_enabled = true`, `contrast = 1.06`, `saturation = 1.08`) and a light edge vignette `CanvasLayer` shader.
  2. **Space IBL Reflections & Directional Self-Shadows (`scripts/ui/ship_3d_layer.gd:88-127`):**
     - Replace flat `AMBIENT_SOURCE_COLOR` with a procedural `Sky` (`ProceduralSkyMaterial` tinted by `BattlespaceBackdrop`'s `neb_col_a` / `neb_col_b` / `sun_color`) with `AMBIENT_SOURCE_SKY` + `REFLECTION_SOURCE_SKY`.
     - Enable `shadow_enabled = true` on `_key_light` (`SHADOW_ORTHOGONAL`, tight distance, `shadow_bias = 0.05`, `shadow_blur = 0.6`).
  3. **Kill Triple-Stacked Impeller Wedges & Brighten Locked BuShips Thumbnails:**
     - `scripts/ui/tactical_map_draw_ops.gd:3108, 3157` — when `is_3d_ships_active()`, suppress duplicate 2D `_draw_wedge_glow()` and `titanic_vfx_layer.add_impeller_wedge()`, and upgrade `ship_3d_layer.gd`'s `_wedge_shader` to crisp dual-filament curved ribbons.
     - `scripts/strategic/ui/buships_panel.gd` — lighten dark dim on locked Era II/III ship catalog thumbnails so silhouettes remain readable (`08_1_bureau_buships.png`).
- **Verification Criteria:**
  - Live `1920×1080` Metal `ui_audit.gd` before/after comparison on `04d_tactical_station_zoom`, `closeup_3d_warships`, and `08_1_bureau_buships`: `HMSS Hephaestus` shows crisp dark steel gantry depth, 3D impeller rings/plumes/molten seams bloom softly, metal reflects sky hue, towers cast crisp hull shadows, and only one crisp impeller wedge renders per ship.

---

### [x] Done (Build 399) — Packet 06 — Homeworld Battlespace: GPU Nebula Shader, Parallax Dust, Tapered HDR Contrails & Beam Overhaul
- **Target Build:** `Build 399` · **Owner:** `[Antigravity]` · **Effort:** `M`
- **Goal:** Transform tactical space from a dark radar grid into luminous *Homeworld*-grade vistas with kinetic glowing contrails, dramatic flank-anchored beams, smooth LOD transitions, and 48v48 VFX headroom.
- **Exact Tasks & Files/Line Anchors:**
  1. **Full-Res GPU Nebula Backdrop + Parallax Space Dust (`shaders/space_nebula_backdrop.gdshader`, `scripts/ui/battlespace_backdrop.gd:10-11, 919`):**
     - Replace `480×270` CPU nebula baking with a full-res GPU domain-warped fBM color-field nebula shader with dark dust absorption rifts and disciplined luminance (`0.08–0.38` peak, capped `<= 0.42`), strictly driven by `sim_time` (never `TIME`).
     - Add `60–90` subtle multi-depth foreground drifting parallax dust motes (`alpha 0.06–0.16`, parallax `1.15×–1.35×`).
  2. **Homeworld Tapered HDR Engine Contrails (`scripts/playtest.gd:5859`, `scripts/ui/tactical_map_draw_ops.gd:2734-2749`, `scripts/ui/vector_vfx.gd`):**
     - Anchor trail samples to each ship's **stern** every `0.25s` (`TRAIL_MAX = 80`) storing `{pos, width_mult, power_state}`.
     - Render as a tapered quad-strip ribbon with an HDR core in `NeonCanvas` that brightens/widens on `overthrust`, cools/dims on `coast`, and cuts cleanly when `StealthType.is_dark(s)`.
  3. **Theatrical Beam / Graser & Laser-Head Overhaul (`scripts/ui/vector_vfx.gd:982-1025`, `scripts/ui/tactical_map_draw_ops.gd:3816-3939`):**
     - Replace screen-Y parallel beam offset with **beam-perpendicular** offset; anchor hits onto the **target's struck flank/sidewall** with slight hull-walk drift.
     - Add a 3-phase beam envelope (`0.00–0.05s` white-hot `2.2×` punch → `0.05–0.28s` plasma lance → `0.28–0.45s` cooling filament).
     - Route `_draw_laser_head_detonations` pinch flashes and X-ray lances into `NeonCanvas` with HDR `1.8×`.
  4. **48v48 Cap Scaling & Smooth LOD Crossfade (`scripts/combat/ship_breakup_vfx.gd`, `scripts/ui/vector_vfx.gd`, `scripts/ui/tactical_lod_cluster.gd`):**
     - Raise caps (`MAX_FIREBALLS = 192`, `MAX_SMOKE_PUFFS = 512`, `MAX_EMBERS = 800`, `MAX_SHOCKWAVES = 12`), skip micro-particles off-screen or at `px < 1.5`, and add `0.15s` alpha crossfade bands across `TacticalLodCluster` zoom meters `55 / 50 / 40`.
- **Verification Criteria:**
  - Live Metal screenshots (`review_pack`) showing painterly full-res nebula depth, tapered HDR ship contrails reacting to thrust/overthrust/stealth, distinct multi-barrel flank-anchored beams, and zero mid-life particle popping in *First Battle of Manticore*.
  - Dual-Mode (`10s WeGo` + `Continuous`): verify shader `sim_time` freezes cleanly while paused.

---

### [x] Done (Build 400) — Packet 07 — Blender 3D Surface Realism, Distinct Faction Hulls & Clean-Alpha Terrain/Ordnance
- **Target Build:** `Build 400` · **Owner:** `[Antigravity]` · **Effort:** `L`
- **Goal:** Upgrade all 52 `.glb` ships from untextured solid colors to believable miniature capital warships with panel seams, crevice AO, deck windows, and nav lights; differentiate faction silhouettes; and eliminate Swiss-cheese asteroid/missile alpha cutouts.
- **Exact Tasks & Files/Line Anchors:**
  1. **Shared Naval Trim Sheet, Baked AO, Windows & Nav Lights (`tools/blender_ships/hull_kit.py`):**
     - Generate one shared `1024×1024` seamless armor-panel trim set (albedo micro-variation, panel-seam normal map, scuffed metallic/roughness map).
     - Add `apply_naval_trim_uvs_and_bake()` (box-projected `TEXCOORD_0` + baked ambient occlusion into vertex colors `COLOR_0`), recessed warm-amber **deck-window strip quads** along midship flanks, and 3 tiny emissive **navigation running lights** (port `#FF2A2A`, starboard `#2AFF55`, dorsal white strobe).
     - Darken gantry/interior steel values on station/shipyard `.glb` builders so `HMSS Hephaestus` and orbital forts look monumental.
     - Re-export all 52 fleet/station `.glb` models.
  2. **Distinct Faction Silhouettes (`tools/blender_ships/build_all_ships_glb.py:296-320`):**
     - Break **Grayson** (wider armored double-chine hull + faceted prow shield, slate-blue/ochre), **Solarian** (elongated cathedral-white needle-spindle + gilded spine ribs), and **Pirates** (asymmetric kitbashed merchant hull + rust/primer plates + boxy external pods) out of the shared Manticore `else:` loft branch.
  3. **Clean-Alpha Asteroids, Moons & Ordnance (`assets/terrain/`, `assets/ordnance/`, `tools/process_ship_sprite.py`):**
     - Render `asteroid_a`, `asteroid_b`, and `moon_cratered` directly in Blender with `film_transparent = True` (optional matching normal maps) — zero black-background keying holes!
     - Clean up `assets/ordnance/missile_antiship.webp` (remove white fringes & trapped nozzle white) and upgrade `tools/process_ship_sprite.py` to HSV chroma-key (`#FF00FF`) + interior-hole keying + 2px edge RGB decontamination.
- **Verification Criteria:**
  - Live Metal close-up captures (`closeup_3d_warships`, `04d_tactical_station_zoom`, `04_tactical_basilisk`): panel detail & crevice AO read sharply, deck windows + nav lights sell massive scale, Grayson/Solarian/Pirate hulls are distinct at mid-zoom, and asteroids/missiles have zero transparency holes or white fringes.

---

### [x] Done (Build 401) — Packet 08 — Kinetic Game Feel, Smooth Tactical Camera & 4X Map Visual Polish
- **Target Build:** `Build 401` · **Owner:** `[Gemini]` · **Effort:** `M`
- **Goal:** Give tactical ships, camera, orders, and the 4X galaxy map tactile AAA weight and responsiveness.
- **Exact Tasks & Files/Line Anchors:**
  1. **Smooth Tactical Camera & Capital Hitstop (`scripts/playtest.gd:2880, 4072, 4148, 4658-4685`, `scripts/combat/ship_breakup_vfx.gd`):**
     - Port `strategic_map_ui.gd`'s damped exponential pan inertia (`_cam_pan_vel`) to tactical WASD/arrow panning.
     - Add critically-damped `_cam_target_pos` fly-to interpolation for ship-focus, `_zoom_to_cluster`, and `cam_follow` (cancelled immediately on manual pan).
     - Add optional `0.07s` real-time micro-hitstop + `1.04×` micro-zoom pulse + directional blast shake (using smooth value noise instead of pure sine sums) on onscreen capital (`>= 450 kt`) detonations, respecting the Packet 02 Screen-Shake toggle.
  2. **Ship Weight, Micro-Juice & Tactical Drawer Tweens (`scripts/ui/tactical_map_draw_ops.gd`, `scripts/ui/tactical_hud_ops.gd`):**
     - Exponential easing on visual roll + tiny cyan-white bow/stern **RCS attitude puffs** on active pivots/rolls (`px >= 6.0`) + `0.18s` damped hull impact shudder.
     - Upgrade floating `flash` damage text (dark outline, `1.35→1.0` pop-scale, severity color/size hierarchy, horizontal anti-stack jitter).
     - Add `0.35s` expanding reticle ripples on right-click move/waypoint/target orders, and `0.12s` cubic slide/fade tweens on tactical drawers (`orders_drawer_panel`, `roster_frame`).
  3. **4X Galaxy Map, Orrery & Transition Polish (`scripts/strategic/strategic_map_ui.gd`, `scripts/strategic/ui/star_system_view.gd`, `scripts/ui/tactical_transition_overlay.gd`):**
     - Replace the 5 `128×128` radial blobs (`strategic_map_ui.gd:6457-6475`) with a lightweight GPU spiral-galaxy & dust-lane shader `ColorRect`; animate hyper-lane transit chevrons (`_draw_transit_chevrons`) along `anim_t`.
     - Add `strategic_map_pulses` expanding rings + floating `"+FORT T2"` / `"+HMS ..."` callouts on construction/upgrades/commissioning + circular progress arcs around active shipyards.
     - Replace flat 2-tone planet polygons in `star_system_view.gd:1487-1505` with cached shaded planet textures (bands/continents, soft terminator, atmospheric Fresnel rim, nightside city lights for inhabited worlds).
     - Chain a `0.35s` camera zoom into the contested star before `TacticalTransitionOverlay` reveals the battle.
- **Verification Criteria:**
  - `check_build.py` passes 4/4.
  - Dual-Mode (`10s WeGo` + `Continuous`): verify smooth pan/fly-to, RCS puffs, pop-text hierarchy, order ripples, hitstop on capital kill, and smooth freeze under pause.
  - Verify animated 4X transit chevrons, build ring pulses, shipyard progress arcs, and Orrery shaded planets.

---

### [x] Done (Build 405) — Packet 09 — Homeworld Soundscape: Zoom Audio, 4X UI SFX, Biome Ambience & Audio Mix
- **Target Build:** `Build 402` · **Owner:** `[Gemini]` · **Effort:** `M`
- **Goal:** Give the game *Homeworld*'s signature acoustic zoom contrast, clean 24v24 battle mixing, tactile 4X Bureau audio, biome-aware space ambience, and dramatic musical breathing room.
- **Exact Tasks & Files/Line Anchors:**
  1. **Zoom Audio, Spatial Cooldowns & Mix Polish (`scripts/audio/tactical_audio.gd`):**
     - Drive continuous logarithmic zoom LPF (`3.2–4.5 kHz` overview ↔ `20 kHz` close-up) + `-5 dB` far rolloff on `SFX_Weapons`/`SFX_Explosions` while keeping `Radio`/`SFX_UI` crystal-clear.
     - Add `SFX_Far` pre-filtered bus for off-screen/edge combat, **3-zone spatial cooldown buckets** (`left/center/right` thirds) so 24v24 flanks never mute each other, and a **Battle Density bed** when `>= 5` events fire within `250ms`.
     - Fix `SFX_Weapons` compressor `attack_us` (`15.0` → `8000.0`), add compressor to `SFX_Explosions` (`-8 dB`, `3.5:1`, `10 ms` attack), expand spatial pool to `24` with click-free voice-steal fade, add capital tonnage pitch/sub weighting (`tons >= 450000`), and subtle pause `AudioEffectReverb` wet blend (`0.0 → 0.22`).
  2. **4X Strategic, Bureau & Orrery UI Audio (`bureau_drawer.gd`, `star_system_view.gd`, `strategic_map_ui.gd`, `diplomacy_panel.gd`, `buships_panel.gd`, `bures_panel.gd`):**
     - Add a lightweight `UiAudio` helper with 12–15 subtle naval-CIC cues (hover tick, toggle click, drawer pneumatic open/close, confirm chime, reject thud, keel-laid weld/bell, diplomacy seal, breakthrough ping, galaxy↔orrery dive whoosh).
  3. **Biome/View Ambience & Musical Silence + 4X Stingers (`tactical_audio.gd`, `music_manager.gd`, `music_stingers.gd`):**
     - Replace single 8s mono sine drone with 5 stereo ambient loops/layers (`4x_galaxy`, `4x_orrery`, `tac_deep_space`, `tac_nebula`, `tac_asteroids/junction`) driven by `battlespace_backdrop.gd` metadata + `system_view_active` + close-zoom impeller hum.
     - Add intentional **silence/breathing gaps** (`12–28s` in 4X peace, `6–14s` pre-contact battle opening) so orchestral cues bloom out of silence.
     - Add 5 short 4X orchestral stingers (`war_declared`, `peace_treaty`, `tech_breakthrough`, `capital_commissioned`, `system_captured_lost`) with fallback synth until Packet 19 MP3s land.
- **Verification Criteria:**
  - `check_build.py` passes 4/4.
  - Dual-Mode (`10s WeGo` + `Continuous`): zooming hull-cam ↔ overview produces clear Sensor-Manager audio shift; 24v24 flanking fire plays cleanly in stereo without pumping; pause reverb settles smoothly; 4X bureaus/orrery/dive all play crisp subtle cues.

---

### [x] Done (Build 407) — Packet 10 — Tactical Pause UX, Waypoint Actions, Hotkeys & Compact HUD
- **Target Build:** `Build 403` · **Owner:** `[Gemini]` · **Effort:** `M`
- **Goal:** Eliminate the WeGo pause lockout, empower precise waypoint chaining and paused firing previews, expand combat hotkeys, and offer a sleeker *Homeworld*-style Compact HUD option.
- **Exact Tasks & Files/Line Anchors:**
  1. **Unlock WeGo `Space` Inspect-Pause & Auto-Pause Reactions (`scripts/playtest.gd`, `scripts/ui/tactical_input_ops.gd`, `scripts/ui/tactical_hud_ops.gd`):**
     - In `10s WeGo` mode, pressing `Space` during `exec` toggles manual inspect-pause cleanly.
     - During WeGo `state == "pause"` (Auto-Pause), allow immediate defensive reactions (Wedge Roll, EW Mode, CM/Decoy posture, Pod Ignite) **plus** a 1-click **"Drop to Planning Now"** button mirroring Continuous mode.
  2. **Draggable Waypoints With Arrival Actions & Paused Previews (`scripts/ui/tactical_input_ops.gd`, `scripts/ui/tactical_map_draw_ops.gd`):**
     - Allow dragging existing `Shift+Right-Click` waypoint diamonds and right-clicking a waypoint node to bind an arrival trigger (`Broadside & Coast`, `Go Silent`, `Roll Wedge`, `Drop Cold Pods`).
     - Render curved Newtonian turn-radius + braking distance + live ETA while dragging a right-click move order.
     - Render an on-map **Firing Solution Ghost** when hovering an enemy while paused (bearing tubes count, aspect/wedge warning, LOS/terrain MQL penalty, ToT window).
  3. **`0.25x` Slow-Mo, 10 Core Combat Hotkeys, Alert Jump Stack & Compact HUD (`hotkey_config.gd`, `tactical_hud_ops.gd`, `tactical_header_bar.gd`):**
     - Add `0.25x` to `SPEED_CHOICES`.
     - Add 10 remappable tactical hotkeys: `Broadside`, `Swap Broadside`, `Wedge Port`, `Wedge Stbd`, `Wedge Level`, `Coast/Stop`, `Silent/Dark`, `EW Mode Cycle`, `Pod Roll/Ignite`, `Undo Waypoint`, and `Prev/Next Ship`.
     - Add a clickable top-right **Tactical Alert Jump Stack** (hull hit, ammo low, mutiny, new contact, bridge hit) that snaps the camera smoothly to the event.
     - Add a persistent **Compact / Full HUD** toggle shrinking panel footprints so the battlespace fills ~80% of the screen.
- **Verification Criteria:**
  - `check_build.py` passes 4/4.
  - Dual-Mode (`10s WeGo` + `Continuous`): verify `Space` inspect-pause, WeGo defensive reactions, draggable waypoints with arrival actions, live turn/ETA & Firing Solution previews, `0.25x` slow-mo, all new hotkeys, alert-chip camera jumps, and Compact HUD toggle.

---

### [x] Done (Build 410) — Packet 11 — 4X UX & First-10-Minute Polish: Outliner, Day-1 Advisor, Lockable Tooltips & Lore Tab
- **Target Build:** `Build 404` · **Owner:** `[Gemini]` · **Effort:** `M`
- **Goal:** Eliminate the steep Day-1 4X cliff, give players an at-a-glance empire status outliner, add nested glossary tooltips, onboard non-readers to Honorverse lore, and remove the last stray `ScrollContainer`s outside battle mode.
- **Exact Tasks & Files/Line Anchors:**
  1. **Collapsible Right-Edge 4X Admiralty Outliner (`scripts/strategic/strategic_map_ui.gd` + new `scripts/strategic/ui/admiralty_outliner.gd`):**
     - Zero-scrollbar collapsible right-edge rail with compact live sections: **Fleets**, **Shipyards**, **Research**, **Convoys & ONI** — click any row to focus system/fleet or jump directly to the Bureau tab.
  2. **1-Screen Commission Orders Briefing & 4-Step First Command Advisor (`scripts/strategic/strategic_bridge_ops.gd`, `scripts/strategic/ui/`):**
     - On `new_campaign`, display a crisp 1-screen **Commission Orders** modal (faction situation, 1905 PD stakes, 3 quick-start buttons).
     - Show a dismissible 4-step **First Command Advisor** checklist card: (1) Inspect Home Fleet & Orrery, (2) Queue a keel in BuShips, (3) Adjust BuRes R&D, (4) Advance your first `10d` Command Cycle.
  3. **Lockable Rich Tooltips & 5th Lore Tab (`scripts/ui/rich_tooltip_panel.gd`, `scripts/ui/glossary_overlay.gd`):**
     - Build a shared `_make_custom_tooltip` / lockable `RichTooltipPanel` parsing `[term:...]` tags backed by `GlossaryOverlay.CATEGORIES` so Honorverse & 4X terms explain themselves inline.
     - Add a 5th **"Star Nations & Lore"** tab to `GlossaryOverlay` (`F1`) with 8 concise cards (Manticore & Junction, Haven & Dole, Andermani, Silesia & Corsairs, Grayson, Solarian League/OFS, Mesan Alignment/Torch, Treecats & 1900–1921 PD timeline).
  4. **No-Scroll Policy Cleanup:**
     - Replace `ScrollContainer` in `scripts/ui/deployment_ops.gd:352` and `scripts/ui/wardroom_campaign_ops.gd:380` with `CicPagedListType` pagination.
- **Verification Criteria:**
  - `check_build.py` passes 4/4.
  - Starting a new 4X campaign surfaces Commission Orders + First Command Advisor; Outliner tracks live fleet/build/research/convoy state cleanly; hovering & locking tooltips opens linked glossary terms; F1 shows the 5th Lore tab; `ui_audit` reports zero non-battle `ScrollContainer`s.

---

## Phase 3 — Clever Battle Play, Deep 4X & Content Scaling

### [x] Done (Build 411) — Packet 12 — Weaponized Surroundings & Terrain-Aware Tactical AI
- **Target Build:** `Build 405` (Shipped: `Build 411`) · **Owner:** `[Gemini]` · **Effort:** `L`
- **Goal:** Turn asteroids, moons, nebulae, orbital forts, depots, jump points, and wrecks into active tactical weapons—and teach ships and AI to navigate and exploit them.
- **Exact Tasks & Files/Line Anchors:**
  1. **Hard-Cover Missile Scraping, Terrain Ambush & Gravity-Assist Slingshot (`scripts/ui/tactical_terrain_ops.gd`, `scripts/combat/salvo_ops.gd`, `scripts/combat/ship_motion.gd`):**
     - If a homing salvo's LOS crosses a solid moon/asteroid occluder, force a wide skirt burn (draining endurance + `+2 MQL`) or risk smashing warheads into rock.
     - Grant **Terrain Ambush (`-2 MQL` for `10s`)** when firing immediately after breaking LOS from behind rock or dense nebula.
     - Render dashed **Gravity Well Bands** (`1.0×–2.2×` radius) around moons/planetary limbs granting `+35%` free Δv / turn-rate boost with zero impeller signature (works while Silent/Dark!).
  2. **Nebula Ion-Storm Surge, Wreck Plasma Clouds & Interactive Infrastructure (`scripts/scenarios/scenario_runtime.gd`, `scripts/combat/ship_breakup_vfx.gd`, `scripts/combat/sensor_contact_ops.gd`, `scripts/strategic/battle_carryover.gd`):**
     - Detonating an **EW/Jammer salvo** inside a nebula triggers a `2×` radius / `25s` **Ion Storm Surge**; running Overthrust/Burn-Through inside a nebula spikes signature `1.5×`.
     - Capital detonations leave a `6 hx` / `45s` **Ionized Wreck Cloud** (`+2 ECM`, breaks passive lock).
     - Make **Orbital Forts** targetable/suppressible/boardable (disable radar to strip their `-2 MQL` umbrella); give **Supply Depots** a `12 hx` / `10s` **Emergency Rearm Tether** (`+25%` CMs at low speed).
     - Give **Jump Points** **Emergency Tactical Translation** (`10s` safe exit inside the ring) and **Translation Shock** (`10s` degraded sensors/down sidewalls on hyper-arriving reinforcements).
  3. **Tangent Rock-Avoidance Steering & Terrain-Aware AI (`scripts/combat/formation_ops.gd`, `scripts/combat/enemy_fire_ops.gd`, `scripts/combat/fleet_commander.gd`):**
     - Add tangent-repulsion steering around solid occluders so ships never fly through moons/asteroids.
     - Upgrade tactical AI to anchor near friendly Orbital Forts, skirt dense belts, duck wounded ships behind LOS occluders, use Bow Wall on bow-on approach, and occasionally stage 1 cold-pod flank wave.
- **Verification Criteria:**
  - `check_build.py` passes 4/4.
  - Dual-Mode (`10s WeGo` + `Continuous`): verify rock-scraping salvos, Terrain Ambush bonus, moon gravity-assist slingshot while Dark, Nebula EW surge, Fort suppression, Depot rearm tether, Jump-Point escape, Wreck Plasma cloud, and zero ships clipping through solid rocks.

---

### [x] Done (Build 412) — Packet 13 — Asymmetric Ship Tricks & Non-Annihilation Wins
- **Target Build:** `Build 406` (Shipped: `Build 412`) · **Owner:** `[Gemini]` · **Effort:** `M`
- **Goal:** Reward clever multi-axis setups, screening geometry, indirect spotting, subsystem sniping, deception, and surgical raid victories.
- **Exact Tasks & Files/Line Anchors:**
  1. **Two-Axis Pod Crossfires & Proximity Cold Pods (`scripts/combat/pod_ops.gd`, `scripts/combat/salvo_ops.gd`):**
     - Add a **Proximity Ambush Trigger** toggle on `HOLD` cold pods (auto-ignite when any hostile enters `45 hx`).
     - Award **Crossfire Bonus (`+15%` leakers; cannot wedge-roll both vectors)** when two waves hit a target from bearings `> 90°` apart within `4s`.
  2. **Wedge Shadow Cone, Ghost Rider Spotting, Throat Shots & Mission-Kill Cascades (`scripts/ui/tactical_map_draw_ops.gd`, `scripts/combat/sensor_contact_ops.gd`, `scripts/damage_resolver.gd`):**
     - Render a crisp cyan **Wedge Shadow Cone** behind interposing ships (paired with Packet 01's fixed `±35°` geometry).
     - Enable **Ghost Rider Over-the-Horizon Spotting**: stealthed `SC` / Recon Probe / `Standoff Recon` LAC with LOS relays normal-MQL target data to allies hiding behind asteroids/nebulae.
     - Display a high-contrast **`THROAT OPEN`** badge when sitting inside an enemy's unshielded `±30°` bow/stern cone.
     - Add **`AIM: SEN`** (Bridge/Sensors/FC) and wire **Mission-Kill Cascades**: wrecking an enemy flagship's bridge/comms disables its `45 hx` **Command Aura**; wrecking an Apollo ship's FC collapses their pooled link budget (`+3 MQL`).
  3. **EWO Signature Spoof, `Hunter-Killer` LAC Doctrine & Raid/Intel Wins (`scripts/combat/lac_ops.gd`, `scripts/combat/withdraw_ops.gd`, `scripts/strategic/battle_carryover.gd`):**
     - Add **Signature Spoof** EWO toggle (project Dreadnought signature from a fast Destroyer to bait AI focus fire).
     - Add 4th LAC doctrine **`Hunter-Killer`** (hunts enemy cold pods, probes, satellites, and stragglers).
     - Add **Raid & Extract Victory** in convoy/station/raider encounters (destroy objective + withdraw off map/jump-point) and **Capture-for-Intel** on war-fleet flagships/couriers (`60d` enemy fleet route reveal in 4X).
- **Verification Criteria:**
  - `check_build.py` passes 4/4.
  - Dual-Mode (`10s WeGo` + `Continuous`): verify proximity cold-pod ignition, two-axis crossfire banner/bonus, Wedge Shadow Cone, indirect over-the-horizon firing, `THROAT OPEN` & `AIM: SEN` cascades, Signature Spoof baiting AI, `Hunter-Killer` LACs, and Raid & Extract victory trigger.

---

### [x] Done (Build 413) — Packet 14 — Active Crew & Officer Agency ("Push the Crew" Overclocks + Manual Flagship Calls)
- **Target Build:** `Build 407` (Shipped: `Build 413`) · **Owner:** `[Gemini]` · **Effort:** `M`
- **Goal:** Promote officers and crews from passive stat sheets into high-stakes, player-timed tactical levers and morale-shock win conditions.
- **Exact Tasks & Files/Line Anchors:**
  1. **5 Player-Timed Station Overclocks (`scripts/combat/engineering_ops.gd`, `scripts/combat/officer_traits.gd`, `scripts/ui/ship_card_ops.gd`):**
     - Shared `60s` cooldown, grade/trait-scaled, spending Crew Stamina with authentic risk:
       - **TAC (*Rapid Cycle*):** `-40%` reload for `10s` (`+12` stamina, `+1 MQL`).
       - **EWO (*Barrage Whiteout*):** Instant `25 hx` terminal-lock jam burst for `8s` (breaks stealth, `20%` ECM burnout risk).
       - **HELM (*Snap-Roll / Jink*):** Halves next wedge roll or `2×` drift-pivot (`+10%` impeller wear).
       - **ATO (*PD Overcharge*):** `1.8×` facing PD for 1 intercept, then `2×` PD cooldown.
       - **ENG (*Power Shunt*, `15s`):** Divert reactor to **Sidewalls (`+1` shift)**, **Beams (`+2` dmg)**, or **Drive (`+35%` accel)** with penalty to the opposing system.
  2. **Manual Flagship Command Moments & Morale-Shock Decapitation (`scripts/combat/officer_personality.gd`, `scripts/combat/strike_ops.gd`):**
     - Convert `Rally`, `Press Advantage`, and `Second Wind` into player-triggered `1/battle` Flagship Call buttons with immediate CIC voice callouts.
     - Surface enemy **Morale / Resolve** indicator once classified; flagship destruction / Q-ship alpha / stripped drives spike shock so outnumbered players can win cleanly via **Surrender Demand + Prize Capture**.
  3. **Promote Buried Stances to Orders Drawer (`scripts/ui/tactical_hud_ops.gd`):**
     - Surface **Bow/Stern Wall**, **Subsystem Aim (`DRV`/`WPN`/`SEN`)**, and **Flagship Signals** directly in the Orders Drawer (no longer hidden only inside nested right-click menus).
- **Verification Criteria:**
  - `check_build.py` passes 4/4.
  - Dual-Mode (`10s WeGo` + `Continuous`): verify each Station Overclock's stamina cost, buff, cooldown, and drawback; verify manual Flagship Calls & enemy Resolve drop on flagship kill; confirm clean reset between battles.

---

### [x] Done (Build 414) — Packet 15 — 4X Economy Anti-Snowball, Branching `BuRes` Doctrines & Faithful Auto-Resolve
- **Target Build:** `Build 408` (Shipped: `Build 414`) · **Owner:** `[Gemini]` · **Effort:** `L`
- **Goal:** Keep 4X mid/late games tense on any galaxy size, replace linear tech with meaningful mutually exclusive choices, and make Auto-Resolve respect real strategic preparation.
- **Exact Tasks & Files/Line Anchors:**
  1. **Galaxy-Scaled Economy, Span, Victory & AI Race (`scripts/strategic/budget_ledger.gd`, `scripts/strategic/strategic_state.gd:318`, `scripts/strategic/conquest_system.gd`):**
     - Scale `annual_budget` dynamically with current vs. starting core GDP (`clamp(0.35, 2.25)`) so losing core worlds hurts and growing empires scale cleanly.
     - Scale `COMMAND_SPAN_BASE` to `max(7, roundi(systems.size() * 0.24))`; allow **BuRes Logistics** (`+1 span/lv`) and **Naval Depots T2/T3** to raise span; apply real `%` admin/upkeep drag on excess systems.
     - Scale Dominion (`52%`), Hegemony (`34%`), and Diplomatic (`27%`) victory bars to `state.systems.size()`; evaluate `check_victory_or_defeat()` for AI empires too (with UI alert at `>= 75%`).
  2. **Branching `BuRes` Naval Doctrines & Repeatables (`scripts/strategic/bures_system.gd`, `scripts/strategic/ui/bures_panel.gd`):**
     - Add mutually exclusive **Era II/III Doctrine Forks** on major tracks (e.g., Missiles Lv 3: *Podnought Saturation* vs *Extended-Range MDM Precision*; Prop/Log: *CLAC Strike Swarms* vs *Heavy Battleline Wallers*; Sensors: *Ghost-Rider Offensive* vs *Stealth/ECM Ambush Net*).
     - Add repeatable `Lv 6+` incremental breakthroughs (`+2%` scaling cost) and faction-authentic milestone naming (no Havenite *"Grayson Compensators"* or *"Apollo"*).
  3. **Tactically Faithful Auto-Resolve (`scripts/strategic/strategic_state.gd:2639-2900`):**
     - Include **Orbital Defense Forts**, system terrain modifiers, ONI sensor fouling, admiral traits, ammo state, and morale/mutiny inside both `preview_auto_resolve()` and `auto_resolve_pending()`.
     - Remove unfair `8%` damage floor on overwhelming wins and allow a small surrender/prize-capture chance on decisive victories (keeping manual play decisively more rewarding).
- **Verification Criteria:**
  - `check_build.py` passes 4/4.
  - Check 30-star and 60-star campaigns confirm scaled victory thresholds, overextension drag, branching Doctrine selection + Lv 6+ repeatables, and `preview_auto_resolve()` matching actual outcomes including forts/terrain/prizes.

---

### [x] Done (Build 415) — Packet 16 — 4X Diplomacy Depth, Scaled Endgame Crisis, AI Infrastructure & Late-Game Anti-Tedium QOL
- **Target Build:** `Build 409` · **Owner:** `[Gemini]` · **Effort:** `L`
- **Goal:** Give wars real territorial endings, make coalitions/alliances real, give the Solarian Crisis genuine endgame teeth, teach AI to manage infrastructure, and remove 30+ system micromanagement chores.
- **Exact Tasks & Files/Line Anchors:**
  1. **War-Leverage Peace Table & True Defensive Alliances (`scripts/strategic/diplomacy_system.gd`, `scripts/strategic/ui/diplomacy_panel.gd`):**
     - Add peace terms gated by `war_leverage()`: Demand Occupied/Border System (`>= 45`), War Reparations (`>= 20`), Force Sensor/Trade Access (`>= 30`), Liberate Conquered Minor Polity (`>= 35`).
     - Add true **Defensive Alliance** (`"alliance"`, `rel >= 45` + NAP/Trade) where allies automatically join defensive wars; add bilateral resource/tech trade & Lend-Lease.
  2. **AI Infrastructure, Ship Cap & Scaled Solarian Endgame (`scripts/strategic/empire_ai.gd`, `scripts/strategic/buships_system.gd:1808`, `scripts/strategic/solarian_crisis.gd:584`):**
     - Add monthly AI logic to tune `prod_focus`, build T1/T2 Orbital Forts on border chokepoints, upgrade Depots when full, and contest **Gravitic Monopole** seams.
     - Raise AI `cap_ships` scaling (`clampi(12 + owned_sys_cnt * 3, 18, 56)`).
     - Scale Tier 3 SLN invasion task forces to `max(2, roundi(player_fleet_power / 450.0))` with heavier Wall-of-Battle compositions, and grant a **Crisis Victory** milestone after repelling `3–4` SLN waves.
  3. **Late-Game Anti-Tedium QOL (`buships_system.gd`, `bupers_system.gd`, `bulog_system.gd`, `fleet_org_modal.gd`, `bulog_panel.gd`):**
     - Add **Fleet Reinforce All** ("Rebuild Lost Hulls"), **Auto-Shakedown on Commission** toggle, **Auto-Staff Reserve Officers** button (Capital/Frontline priority), **Empire Focus Presets** (*Wartime Mobilization* / *Peacetime Commerce*), and **Fleet Ordnance Loadout Presets**.
- **Verification Criteria:**
  - `check_build.py` passes 4/4.
  - Test territorial peace demand, Defensive Alliance war-join, AI building a border fort & contesting a monopole, scaled SLN wave spawning, and 1-click Fleet Reinforce / Auto-Staff / Focus Preset flows.

---

### [x] Done (Build 416) — Packet 17 — Narrative Voice, Physical Nemeses, Ship Battle Honors & Event Expansion
- **Target Build:** `Build 410` (Shipped: `Build 416`) · **Owner:** `[Gemini]` · **Effort:** `M`
- **Goal:** Give every star nation its own authentic voice, put Nemeses physically on the star map to hunt/capture, honor legendary warships, and deepen event variety and endings.
- **Exact Tasks & Files/Line Anchors:**
  1. **`FactionVoice` Token Helper & Missing Faction Content (`scripts/strategic/galactic_events.gd`, `narrative_chains.gd`, `politics_system.gd`, `buships_system.gd:336`, `scripts/combat/bridge_chatter.gd`):**
     - Introduce `FactionVoice` tokens (`gov_body`, `intel_agency`, `bureau_ships`, `bureau_res`, `honorific`) so Haven reads *Committee / StateSec / BuPlan / Citizen-Captain*, Andermani reads *Chancellery / Grossadmiralität / Kaiserswerft*, Silesia reads *Confederacy Diet / Guilds*.
     - Add 1 **Andermani** petition in `politics_system.gd` plus Haven/Andermani narrative flavor arcs; add faction idiom pools in `bridge_chatter.gd:_compose_line()`.
  2. **Physical Nemeses, Memorial Cast, Ship Battle Honors & Epilogue (`scripts/strategic/spotlight_chronicle.gd`, `scripts/strategic/ui/ship_dossier_modal.gd`, `scripts/strategic/ui/victory_modal.gd`):**
     - Embark each active Nemesis directly into an enemy fleet's `admiral` slot (with a map crest icon when spotted) resolving escape vs. WIA vs. **KIA / Captured POW** on flagship defeat/capture.
     - Move KIA/retired Spotlight officers to `memorial_cast` so `MAX_SPOTLIGHT_CAST = 8` stays reserved for living heroes.
     - Award **Ship Battle Honors** (3/5/8 battles survived or capital kills) shown in `ship_dossier_modal.gd` and a multi-paragraph **Campaign Epilogue** in `victory_modal.gd`.
  3. **Concurrency & Variety (`galactic_events.gd`, `flashpoint_ops.gd`, `spotlight_chronicle.gd`):**
     - Allow 1 concurrent Anomaly/Leviathan alongside 1 long-running Galactic Crisis.
     - Add 4 wartime Flashpoints (vs. active war enemies, not just pirates) and 4 more WAC Inquiry templates; wire original 9 `galactic_events.gd` arcs to real world state (e.g., `torch_liberation` shifts Torch influence, `ghost_rider_breakthrough` awards Sensors RP/relic).
- **Verification Criteria:**
  - `check_build.py` passes 4/4.
  - Spot-check Haven/Andermani/Silesia events & chatter show zero RMN prose leaks; Nemesis appears on an enemy fleet and resolves KIA/POW cleanly; Ship Dossier renders Battle Honors; Victory modal displays multi-paragraph epilogue.

---

### [x] Done (Build 417) — Packet 18 — Neural-TTS Event-Matched Radio Voices & Layered Foley/AI Combat SFX
- **Target Build:** `Build 411` (Shipped: `Build 417`) · **Owner:** `[Gemini]` · **Effort:** `M`
- **Goal:** Replace robotic macOS `say` random chatter and the remaining 24 GDScript synth cues with emotionally directed, event-matched VHF voices and organic-transient studio SFX.
- **Exact Tasks & Files/Line Anchors:**
  1. **Event-Matched Neural VHF Radio (`tools/generate_cic_chatter.py`, `scripts/combat/bridge_chatter.gd`, `scripts/audio/tactical_audio.gd`):**
     - Upgrade pipeline using **Gemini TTS** (see Appendix Recipe E) with faction accents & stress direction, processed through the existing `process_radio_dsp()` VHF bandpass + PTT squelch chain into `res://audio/voices/chatter/<event_id>/<personality>/01..02.ogg` for the top 16 `BridgeChatter` events so spoken audio matches `RadioSubtitleBanner` 1:1.
     - Demote generic timer `cic_chatter` to subtle `-18 dB` background bridge murmur.
  2. **Organic-Transient SFX Library (`tools/build_combat_sfx.py`, `assets/audio/sfx/`, `scripts/audio/tactical_audio.gd`):**
     - Replace the remaining 24 live GDScript synth cues (keeping `synth_clip()` strictly as headless/missing-file fallback) with 3–5 variant normalized 44.1 kHz WAVs + dedicated capital-ship tonnage sub-tail variants (`ship_explode_capital_01..03`).
- **Verification Criteria:**
  - `check_build.py` passes 4/4.
  - Trigger sidewall hit, new contact, hull breach, and capital detonation in Godot and verify spoken VHF voice matches the subtitle banner word-for-word and all SFX play organic transients cleanly.

---

### [x] Done (Build 418) — Packet 19 — Faction 4X Themes & Vertical-Stem Battle Suites (`AudioStreamSynchronized`)
- **Target Build:** `Build 412` (Shipped: `Build 418`) · **Owner:** `[Gemini]` · **Effort:** `M`
- **Goal:** Give each star nation its own musical identity and replace cross-key battle crossfades with beat-locked vertical stem escalation.
- **Exact Tasks & Files/Line Anchors:**
  1. **Faction-Weighted 4X Themes & Real 4X Stingers (`scripts/audio/music_manager.gd`, `scripts/audio/music_stingers.gd`, `assets/music/`, `assets/audio/stingers/`):**
     - Add `faction` metadata tags and `60%` faction / `40%` universal shuffle-bag weighting across 4 new signature faction 4X tracks (Manticore, Haven, Andermani, Silesia) mastered via `tools/prepare_music.py` (preferring `.ogg` Vorbis for gapless loops & smaller footprint).
     - Replace/install real orchestral MP3 stingers for the 5 4X events (`war_declared`, `peace_treaty`, `tech_breakthrough`, `capital_commissioned`, `system_captured_lost`).
  2. **Vertical-Stem Battle Suites (`scripts/audio/music_manager.gd`):**
     - Wire Godot 4.8's native **`AudioStreamSynchronized`** for 3 phase-locked 3-stem Battle Suites (`stalk` / `engaged` / `climax` stems faded cleanly on the same beat & key — see Appendix Recipe F), plus a `1.0s` timpani/brass bridge fallback for legacy single-track MP3s.
- **Verification Criteria:**
  - `check_build.py` passes 4/4.
  - Launch each faction and verify faction-weighted 4X playlist; escalate a battle `stalk → engaged → climax` and confirm seamless beat-locked stem entry with zero harmonic clash; verify 4X stingers trigger cleanly.

---

### [x] Packet 20 — Data-Driven Balance, Architecture Hygiene & Full AAA Visual/Perf Sign-Off — **Done (Build 419)**
- **Target Build:** `Build 413` → **Shipped:** `Build 419` · **Owner:** `[Gemini]` · **Effort:** `L`
- **Goal:** Externalize 4X balance data for tuning/modding, trim the two biggest god-class scripts, and perform a final full-resolution Metal visual & 48v48 performance sign-off.
- **Exact Tasks & Files/Line Anchors:**
  1. **Data-Driven 4X Balance Tables (`data/strategic/*.json`):**
     - Externalize `FACTION_DEFS`, `CLASS_POWER`, `COMMAND_SPAN_*`, `FORT_TIERS`, `SHIP_CATALOG`, and `BuRes` multipliers into validated JSON files under `data/strategic/`.
  2. **Incremental Monolith Decomposition:**
     - Extract `TacticalSimLoop` & `TacticalAudioOrchestrator` out of `scripts/playtest.gd` and `GalaxyCanvasRenderer` out of `scripts/strategic/strategic_map_ui.gd` (preserving clean signals & zero regressions).
  3. **Final QA, 48v48 Stress & Live Visual Sign-Off:**
     - Run `tools/ui_audit.gd` at both `1280×720` and `1920×1080` including `--shots review_pack`; verify zero overflows, zero non-battle `ScrollContainer`s, zero `sparse_pagers`, zero exit RID leaks.
     - Run a `48v48` battle stress check in both `10s WeGo` and `Continuous` modes confirming steady frame pacing.
     - Run `python3 tools/check_build.py --all` (4/4 PASS).
- **Verification Criteria:**
  - `check_build.py --all` passes 4/4; both `1280×720` and `1920×1080` Metal audits visually signed off; zero exit leaks; clean `git push ssh-origin main`.

---

## Appendix — Locked AI Asset, Shader, 3D & Audio Prompt Cookbook

Keep every Gemini and Antigravity asset generation call locked to these standards so the whole game looks, sounds, and feels like one studio shipped it.

### Recipe A — Chroma-Key 2D Sprite / Ordnance Prompt Lock
Append verbatim to any Gemini image-gen prompt for ships, ordnance, stations, or props:
> `Isolated single object centered on a completely flat, solid unlit #FF00FF magenta chroma-key background. ZERO drop shadow, ZERO outer glow, ZERO background haze, hard crisp silhouette edges.`
Process via `tools/process_ship_sprite.py` (HSV magenta keying + interior nozzle hole removal + 2px outward edge RGB decontamination). **For asteroids and moons, prefer Blender renders with `film_transparent = True`.**

### Recipe B — Faction Visual Bible Prefix (Events, Hero Art, Ship References)
Always attach `assets/intro/<faction>.webp` as an image-to-image reference and prepend:
> `Classical naval oil painting on fine linen canvas, chiaroscuro lighting, restrained painterly brushwork, David Mattingly sci-fi naval cover art aesthetic, zero neon cyberpunk glow. Ship anatomy: Honorverse cylindrical-spindle starship with flared fore and aft hammerhead impeller rings and broadside casemate galleries (NEVER swept fighter wings or Star Destroyer wedges). Faction livery: [RMN: titanium-white hull, deep forest-green #1F5E48 armor bands, brass-gold trim, cyan impellers | HAVEN: cast iron-grey hull, oxide-crimson #8C2626 bands, amber impellers | ANDERMANI: Prussian slate-blue, burgundy trim, open circular aft impeller ring | SILESIA: weathered olive-drab, ochre hazard stripes, asymmetric wing sponsons | GRAYSON: matte slate-blue, white trim, heavy faceted prow shield | SOLARIAN: ceremonial ivory/platinum needle-spindle, royal cobalt, ornate gold spine ribs].`

### Recipe C — Godot 4.8 Forward+ Shader Prompt Template
> `Godot 4.8 Forward+ shader with HDR2D enabled (linear glow threshold 1.12). Drive all time uniforms strictly from sim_time (never TIME) so tactical pause freezes cleanly. Keep luminance disciplined: backdrop nebulae 0.08–0.38 (max 0.42) in deep analogous palettes with dark dust absorption rifts so emissive ships and contrails (>1.2 HDR) pop naturally without blowing out UI readability. Avoid pure RGB primary neon; use blackbody/thermal ramps (white-gold → amber → burnt crimson, or ice-white → teal-cyan → deep cerulean).`

### Recipe D — Blender 3D Ship Surface Pass (`tools/blender_ships/hull_kit.py`)
- Shared `1024×1024` seamless armor-panel trim sheet (albedo micro-variation + subtle seam normal map + scuffed metallic/roughness map).
- Box-projected UVs (`TEXCOORD_0`) + baked ambient occlusion into vertex colors (`COLOR_0`) so turrets, casemates, and necks gain contact shadows at ~20 KB/model.
- Recessed warm-amber flank **deck-window strip quads** + 3 tiny emissive **navigation running lights** (port red, starboard green, dorsal white strobe).

### Recipe E — Event-Matched Neural VHF Radio (`tools/generate_cic_chatter.py` v2)
- Use **Gemini TTS** with faction & stress direction:
  - *RMN:* `"Crisp British Royal Navy tactical officer under heavy combat stress, urgent clipped delivery."`
  - *Haven:* `"Tense American naval CIC officer, brisk direct radio cadence."`
  - *Andermani:* `"Disciplined German/Prussian naval officer, formal clipped precision."`
  - *Silesia:* `"Pragmatic frontier privateer captain, gravelly dry calm under fire."`
- Run through `process_radio_dsp()` (VHF bandpass, soft-clip, subtle static, PTT squelch) and save to `res://audio/voices/chatter/<event_id>/<personality>/01..02.ogg`.

### Recipe F — Vertical-Stem Battle Suites (`AudioStreamSynchronized`)
- Generate 3 flagship Battle Suites in 3 phase-locked stems (`stalk`: pulse/pad/bass; `engaged`: +percussion/ostinato strings; `climax`: +brass/choir) via DAW export or stem separation (`htdemucs_6s`), normalized through `tools/prepare_music.py` (`-16.0 LUFS / -1.5 dBTP`, Vorbis `.ogg` for gapless loop). Load into Godot 4.8 `AudioStreamSynchronized` so combat escalation fades stems in on the exact same beat and key.
