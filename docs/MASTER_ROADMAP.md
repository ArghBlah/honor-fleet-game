# *Honor of the Fleet* — Long-Term Milestones & Completed Era Archive

> **Looking for the current live Build #, Playtest Inbox, or Active Work Queue?**  
> See **[`STATUS.md`](../STATUS.md)** (the single live scoreboard). This file holds **high-level long-term milestones and completed era summaries** only.

*Canonical References: `docs/HONORVERSE_LORE_BIBLE.md` · `docs/archive/HONORVERSE_CANON_ROADMAP.md`*

### Standing Rules
- Engineering, typing, formatting, and build-closeout rules live in `AGENTS.md`.
- Explicitly retired/dropped ideas (do not re-add): in-battle fleet resupply, Boards of Inquiry / Courts-Martial, Institutional Doctrine.

---

## Parallel Art Track — Phase C2 (Canon Uniform & Character Portraits) *(Completed — Build 283)*
*36 new `320x400` WEBP chiaroscuro oil-on-linen portraits (74 total in `assets/portraits/`) wired into `PortraitLibrary`, `OfficerTraits`, `HighCommand`, `DomesticFactions`, `MinorPolities`, and `SpotlightChronicle`.*
- **Wave C2-A *(Completed — Build 283)*:** 8 remaining uniform-accurate generic/tier templates aligned to `docs/HONORVERSE_LORE_BIBLE.md` Section 1 (`manticore/rmmc_01`, `haven/statesec_01`, `haven/rhn_01`, `solarian/line_01`, `solarian/line_02`, `polities/grayson_02`, `pirates/raider_01`, `silesia/corsair_01`).
- **Wave C2-B *(Completed — Build 283)*:** 28 named canon character portraits matching verbatim book descriptions (Honor Harrington + `_scarred.webp`, White Haven, Michelle Henke, Alistair McKeon, Mark Sarnow, Aivars Terekhov, Abigail Hearns, Queen Elizabeth III, Klaus Hauptman, High Ridge, Thomas Theisman, Lester Tourville, Javier Giscard, Eloise Pritchart, Oscar Saint-Just, Cordelia Ransom, Shannon Foraker, Protector Benjamin, Wesley Matthews, Alfredo Yu, Chien-lu Anderman, Sandra Crandall, Josef Byng, Andre Warnecke, Anton Zilwicki, Victor Cachat, Albrecht Detweiler).

---

## Sequenced Build Roadmap

### Near-Term Quick Wins & UX / QoL Wave (Builds 268–272)

- **Build 268 — Phase C1: Canon 4X Galaxy, Orrery & Ship Naming Foundation** *(Completed — Build 268)*
  - Expand `SHIP_NAMES` across all factions in `strategic_state.gd` with verified book registries (`HMS`, `PNS`/`RHNS`, `GNS`, `SLNS`, `ENS`, `MNS`, Pirate raiders).
  - Replace non-canon Earth battle names in `RANDOM_FRONTIER_NAMES` with 50+ verified Honorverse star systems.
  - Enrich Manticore Binary & Wormhole Junction orrery metadata (`system_orrery_data.gd`: Manticore/Hephaestus, Sphinx/Vulcan, Gryphon/Weyland, Unicorn Belt, Basilisk/Medusa, Trevor's Star/San Martin, Yeltsin/Grayson, Lynx/Talbott) and support all 7 canonical Junction termini in large galaxy presets.

- **Build 269 — Tactical & 4X Input/Visual Polish Pack + Crew Experience Benchmark** *(Completed — Build 269)*
  - Keep the SITS Missile Fire dialog open after pressing **Fire** (refreshing remaining tubes/salvos) until explicitly dismissed or `Esc`.
  - Remove the inner glow halo on ships in Battle View while preserving crisp selection/target/EW indicators.
  - Click empty space in both **4X Galaxy Map** and **SITS Battle View** to deselect current fleet/ship/system.
  - Add a dedicated **Veteran vs. Raw** Quick Battle scenario (`scenario_data.gd`) with mirrored ships (`VETERAN`/`ELITE` vs. `RAW`/`POOR` officers & crew) to benchmark crew experience impact.

- **Build 270 — 4X Multi-Fleet Selection & 3-Tier Undercrewed Indicators** *(Completed — Build 270)*
  - Left-click-and-drag marquee box selection + `Shift+Click` additive/subtractive multi-fleet selection on the 4X Galaxy Map.
  - 3-tier **Insufficient Ratings / Undercrewed** visual alerts: Galaxy Map amber/red `!CREW` fleet badge, Fleet Command Card / Roster `[XX% CREW]` tags, and BuShips/BuPers hull staffing badges.

- **Build 271 — Expanded Ship Classifications, Custom Renaming & Commission Delivery** *(Completed — Build 271)*
  - Expand ship class abbreviations (`DD` → `Destroyer (DD)`, `CL` → `Light Cruiser (CL)`, `SD` → `Superdreadnought (SD)`, etc.) in ship names, tooltips, and BuShips.
  - Inline rename support for player ships and officers (persisted in saves and battle carryover).
  - Update BuShips **"Assign To"** in Commission New Warships to list all active player fleets, automatically plotting a delivery transit on completion — with automatic fallback to a **Reserve Fleet** if the target fleet no longer exists.

- **Build 272 — BuPers Veteran Recall (Custom Former-Military Officers)** *(Completed — Build 272)*
  - Add **"Recall Veteran (Custom)"** inside the existing BuPers Recruit/Pool tab (zero new Bureau tabs): pick exact Role, Grade (`AVG`/`VETERAN`/`ELITE`), Personality, Trait, and optional Name for a premium recall fee + quarterly recall cap.

---

### Canon Integration & Deep 4X / SITS Wave (Builds 273–283)

- **Build 273 — Phase C3: Canon Officers, Leaders & Rivalries (4X + SITS)** *(Completed — Build 273)*
  - Wire canon COs/Admirals into `BuPersSystem` & `SpotlightChronicle` with Build 266 Standing Order affinities, canon bios, preferred flagships, and pinned C2 `portrait_id`s.
  - Pin canon leaders to First Space Lord candidates, Domestic Blocs, Minor Polities, and Pirate Nemeses, plus book-inspired rivalry/Flashpoint arcs.

- **Build 274 — Phase C4-A (Part 1): Early-War Canon Scenarios (3 Battles)** *(Completed — Build 274)*
  - *First Battle of Basilisk* (`HMS Fearless` vs. `PNS Sirius`), *First Battle of Yeltsin* (Grayson orbital defense vs. `Thunder of God`), *Battle of Hancock Station* (Sarnow's BC ambush & sensor feint).

- **Build 275 — 4X System Fortification, Orbital Defenses & Station Sprite Models** *(Completed — Build 275)*
  - Upgradeable orbital forts, persistent system minefield postures, and fortification upkeep inside existing system/bureau views.
  - Generate and wire painted top-down sprite models for orbital stations, forts, and supply depots so they render as real models in Battle View instead of vector shapes.

- **Build 276 — Phase C4-A (Part 2): Q-Ship & Light Cruiser Canon Scenarios (2 Battles)** *(Completed — Build 276)*
  - *The Silesian Q-Ship Trap* (`HMAMC Wayfarer` disguised merchantman vs. Warnecke's raiders) and *Battle of Monica* (`HMS Hexapuma` + light squadron vs. Monican ex-SLN battlecruisers).

- **Build 277 — SITS Escort Screening, Consort Protection Orders & Active Ping Missile Detection** *(Completed — Build 277)*
  - Assign destroyers/cruisers to actively screen a capital ship's vulnerable aspect and maintain automatic 6-hex EW Jamming Umbrella & PD overlap.
  - Active sensor pings immediately reveal any undetected enemy missiles caught inside the active ping radius on the tactical map.

- **Build 278 — Phase C4-B (Part 1): Mid/Late-War Blockbuster Scenarios (3 Battles)** *(Completed — Build 278)*
  - *Fourth Battle of Yeltsin* (Grayson/RMN Wall + orbital forts vs. Havenite wave), *Breakout from Cerberus* (fighting withdrawal in a captured/damaged hull), *Battle of Sidemore* (outnumbered delaying action covering station evacuation).

- **Build 279 — Phase C5: Canon BuRes Tech Milestones & Asymmetric Faction Flavor** *(Completed — Build 279)*
  - Anchor BuRes breakthroughs to book milestones (Grayson High-G Inertial Compensators, Bow Walls & Layered Sidewall Harmonics, Ghost Rider Recon Drones, Apollo / Keyhole FTL Fire-Control, Multi-Drive Missiles, Podnoughts `SD(P)`/`DD(P)`, and CLACs / Shrike & Ferret LACs).
  - Add asymmetric faction flavor inside existing Bureaus: Manticore Parliamentary War Footing Act & rare Treecat Bond CO trait, Haven StateSec Commissars, Grayson Steadholder Lend-Lease (High-G Compensator RP + tactical accel), and Silesian Privateer Letters of Marque.

- **Build 280 — Phase C4-B (Part 2): Late-War Climax Scenarios (2 Battles) + SITS Flagship Signals** *(Completed — Build 280)*
  - *Battle of Spindle* (MDM + Ghost Rider showcase vs. SLN Crandall) and *First Battle of Manticore* (grand multi-squadron Wall-of-Battle climax with SD(P)s & CLACs), paired with SITS Flagship Signals (coordinated turn-together, synchronized broadside rolls, emergency disengage).

- **Build 281 — Phase C6: Historical 4X Campaign Start Bookmarks** *(Completed — Build 281)*
  - Optional New Campaign era presets: **1900 PD** (*The Basilisk Crisis*), **1905 PD** (*First Havenite War*, default), **1919 PD** (*Operation Thunderbolt*), and **1921 PD** (*The Solarian Crisis*).

- **Build 282 — 4X Defense Industry Investment & Private Yard Charters** *(Completed — Build 282)*
  - "Ships now vs. industrial base later": Ordnance Works & Spares Foundry upgrades on major hubs (`BuLog`) + 1-year Private Yard Charters (`BuShips`, faction-named cartels/guilds) + Budget Ledger upkeep & AI wartime/peacetime economic behavior (zero new top-level tabs/scrollbars).

- **Build 283 — Phase C2: Complete Canon Uniform & Character Portrait Pipeline (Wave C2-A + C2-B)** *(Completed — Build 283)*
  - Generated and verified all 36 remaining `320x400` WEBP portraits (8 uniform-accurate faction/polity/pirate templates + 28 named canon character portraits including `honor_harrington_scarred.webp`), bringing `assets/portraits/` to 74 portraits total.
  - Wired deterministic `CANON_CHARACTER_PORTRAITS` & `PORTRAIT_GENDER` registries in `PortraitLibrary` and pinned canon portrait IDs across `OfficerTraits`, `HighCommand`, `DomesticFactions`, `MinorPolities`, and `SpotlightChronicle`.

---

### Wave 2 Completed (Builds 284–295)

- **Build 284 — SITS Missile Telemetry, Layered PD Breakdown & Ghost Rider / Apollo Relay Arcs** *(Completed — Build 284)*
  - Live dashed lead-intercept salvo flight paths, time-to-impact (`T-Xs`) intercept reticles, and amber drive burn-out (`BO`) ticks on the tactical map (`salvo_telemetry` toggleable overlay layer).
  - Full layered interception breakdown in the combat log and impact telemetry events (`Launched -> Arrived: CM -X · Screen PD -X · ECM -X · Ship PD -X · Escort PD -X => N hits, XX% intercepted`).
  - Clean curved FTL telemetry arcs for **Apollo** fire-control relays (`-2`/`-3 MQL`) and **Ghost Rider / Recon Probe** spotting & data-link nets.

- **Build 285 — SITS LAC & Carrier Wing Command** *(Completed — Build 285)*
  - Dedicated CLAC wing doctrines (**CAP Screen** 4.4-hx PD/CM/EW orbit, **Alpha Strike** V-chevron attack run with `-1 MQL` coherent wing strike bonus, **Standoff Recon** 18-hx forward picket with `+35%` sensor reach & `-25%` signature) plus **Wing Recall (RTB)** with automatic 6-hex carrier recovery & rearming.
  - Visual wing formation geometry, carrier-to-wing tethers, doctrine zone overlays, RTB return vectors, and per-squadron doctrine badges on the tactical map and ship cards, paired with smart AI carrier doctrine switching.

- **Build 286 — Battle After-Action Report (AAR) Overhaul** *(Completed — Build 286)*
  - New `scripts/combat/battle_aar.gd` engine powering both skirmish and 4X strategic AAR modals with per-ship damage dealt/taken, missile & CM expenditure, layered CM/ECM/PD intercept rates, officer XP & grade promotion highlights, faction-flavored Medal & Citation awards (`PMV`/`MC`/`SC`, `HR`/`SO`, `EKI`/`KVK`, `CSC`/`BS`) persisted on officers and fed into `SpotlightChronicle` timelines and War Ledger, plus bundled `lac_ops.gd` Godot 4.8 strict-typing fix (`L477`/`L810`).

- **Build 287 — 4X Convoy Warfare, Commerce Raiding & Q-Ship Patrols** *(Completed — Build 287)*
  - New `scripts/strategic/convoy_warfare.gd` ledger & BuLog **Convoy Warfare & Q-Ships** mode (zero scrollbars) displaying real-time commerce-raider pressure, active freighter lane threat status, structured raid & escort interception reports, and one-click automated **Q-Ship Ambush Patrols** (`wayfarer_q` squadrons auto-routed onto raided/high-value trade lanes with disguised merchant transponders).
  - Expanded Silesian/Havenite/Pirate commerce-raider AI in `patrol_ops.gd` & `strategic_state.gd` to actively hunt matured freighter lanes and unescorted traders while taking disguised Q-Ship bait for surprise ambush battles and prize bounties.
  - Bundled Basilisk Station Sweep fix in `boarding_ops.gd`, `scenario_runtime.gd`, and `playtest.gd`: standard **Board** button + right-click now targets suspicious merchants and crippled ships directly on the tactical map (auto-queuing shuttle launch once within 22 hexes, even for ships without assault craft).

- **Build 288 — Ship Explosion VFX, UV-Sliced Hull Breakup, GPU Smoke/Shockwave Shaders & Clean-Mode Polish (Pass #1 / Build 291 pulled forward)** *(Completed — Build 288)*
  - Added `shaders/explosion_fireball.gdshader`, `shaders/smoke_puff.gdshader`, and `shaders/shockwave_overlay.gdshader` (`hint_screen_texture`, up to 8 waves in 1 draw call behind HUD Controls).
  - New pure `scripts/combat/ship_breakup_vfx.gd` slicing destroyed painted hulls into 3–6 spinning UV-mapped textured sections with glowing molten fracture seams, multi-stage reactor detonations, staggered secondary cook-offs, and decaying camera micro-shake.
  - Upgraded `TitanicMultiMeshLayer` with GPU smoke & HDR fireball passes, replaced missile launch / damage plume / breach flat circles with turbulent GPU smoke & incandescent impact bursts, removed flat vector turrets & static nav dots from painted ship sprites (firing-only flashes & PD tracers instead), and defaulted `Clean` mode `salvo_telemetry` + `perf_readout` OFF (lead-intercept shown strictly on selected/hovered salvo).

- **Build 289 — Shader-Lit Ship Hulls, Animated Impeller Wedges, Sidewall Ripple Shader & Faction Routing (Pass #2A)** *(Completed — Build 289)*
  - Added `shaders/ship_hull.gdshader`, `shaders/impeller_wedge.gdshader`, and `shaders/sidewall_ripple.gdshader` plus pooled `scripts/ui/ship_sprite_layer.gd`.
  - Dynamic Sobel starlight lighting driven by `BattlespaceBackdrop.get_light_dir()`, alpha edge-defringing, HDR emissive strip isolation, progressive battle scorch/molten cracks, curved flank sidewall ripples tinted by emitter loss, exterior impeller shimmer bands, deferred crisp `LabelOverlayCanvas`, and `grayson/` + `solarian/` sprite routing with sister-navy fallbacks.

- **Build 290 — High-Res `1024px` Ship Sprite Pipeline: Wave 1 (`solarian/` & `grayson/`) + Pause-Freeze Fix & GPU Missiles** *(Completed — Build 290)*
  - Added reusable `tools/process_ship_sprite.py` (pure Python stdlib + `sips` + `cwebp`: edge-seeded BFS alpha removal, soft feathering, speckle-safe tight crop, WebP encoding).
  - Generated and visually verified 8 new `~1024px` right-facing top-down hulls: `solarian/{waller,battlecruiser,cruiser,escort}.webp` and `grayson/{waller,battlecruiser,cruiser,escort}.webp` (34 sprites total on disk, up from 26), auto-routed via Build 289's `ShipSpriteLibrary`.
  - Fixed pause-mode mouse-move animation twitching by driving `ship_hull`, `impeller_wedge`, `missile_body`, and `draw_neon_layer` strictly from `g.game_time` (and freezing idle `vector_vfx` drift); reshaped `impeller_wedge.gdshader` into sleek concentric curved shimmer arcs; added `shaders/missile_body.gdshader` multi-missile clusters/CMs/probes + smoke trails in **Hull Sprites** mode while preserving classic vector triangles/diamonds in **Vector (CAD)** / **Legacy** modes.
- **Build 291 — Ship Sprite Expansion Wave 2A: 8 New `1024px` Podnought, CLAC, LAC & Raider Hulls** *(Completed — Build 291)*
  - Generated, processed (`--hard-thresh 12 --soft-thresh 28`), and visually verified 8 new right-facing top-down hulls: `haven/{podnought,clac,lac}.webp`, `andermani/{waller,podnought}.webp`, `grayson/podnought.webp`, `solarian/podnought.webp`, and `pirates/cruiser.webp` (**42** sprites total on disk, up from 34).
  - *Completed in Build 292:* `andermani/lac.webp` (**43** sprites total on disk). *Remaining Wave 2B (image quota reset ~4h48m):* `andermani/clac`, `silesia/{waller,podnought,clac}`, `solarian/{clac,lac}`, `grayson/{clac,lac}`, `pirates/battlecruiser` (9 sprites) + optional `1024px` remaster of the original 26 `512px`/`256px` Manticore/Haven/Station assets.

- **Build 292 — Quick Tactical UI Full-Height List & Larger Fonts, Ambient CIC & War Audio Polish, Drawer Anti-Auto-Close QoL & `andermani/lac` Sprite** *(Completed — Build 292)*
  - Quick Tactical Battle screen: `10` vertically-expanding rows fill 100% height (`30` scenarios = 3 exact full pages) with larger readable fonts (`14pt` list, `14–24pt` dossier, `82×100` portrait) and `CicPagedList.set_pager_font_size()`.
  - `scripts/audio/tactical_audio.gd`: Added seamless 8s looping procedural **Ambient CIC** warship soundscape synced to battle view + 5 new cues (`wedge_roll`, `lac_launch`, `cookoff`, `flag_signal`, `contact_alert`) wired into `playtest.gd`, `lac_ops.gd`, and `vector_vfx.gd`.
  - Kept tactical `ORDERS` drawers open while chaining multi-ship orders (Critic Fix #4; closes on `Commit 10 s`, `Esc`, tab click, or `×`).
  - Added visually verified `assets/ship_sprites/andermani/lac.webp` (`959×686`, **43** total sprites on disk).

- **Build 293 — Tactical Drawer Overlap Fix, Static Options Drawer, Dynamic 4-Tier Muted CIC Bridge Chatter Audio & First-Contact Alert** *(Completed — Build 293)*
  - Fixed `MOVE & FORMATION ORDERS` drawer overlapping the right-side `MOVE`/`SENSORS` buttons (guaranteed `14px` clearance left of `card_frame`, deferred layout measurement, raised max width to `680px`).
  - Converted `OPTIONS` into a static, non-movable 5th drawer page (`DISPLAY & AUDIO OPTIONS`) inside `orders_drawer_panel`, keeping `options_frame` hidden.
  - Added dedicated `chatter_bg_player` in `scripts/audio/tactical_audio.gd` scaling dynamically across 4 tiers: **Calm** → **Missiles Flying** → **Hitting Enemy** → **Friendly Ships Hit**, plus wired `contact_alert` on first enemy warship detection.

- **Build 294 — AAR Crash Fix, Probe Triangulation Fix, Restored Display & Audio Drawer, Authentic Radio Intercom CIC Chatter & Class-Scaled Fleet Dock** *(Completed — Build 294)*
  - Fixed `BattleAar.evaluate_battle_summary()` `bool(String)` crash via `_is_officer_casualty()` handling `""`/`"wia"`/`"kia"` cleanly.
  - Fixed `_draw_probe()` triangulation errors with finiteness & off-screen culling guards in `scripts/playtest.gd`.
  - Restored `DISPLAY & AUDIO OPTIONS` static drawer by reparenting `DISPLAY & VISUALS` controls directly (no nested tab bar/hidden parent clash) and adding a `CIC Chatter` toggle.
  - Fixed lower-left `FleetSilhouetteDock` / radar overlap above the bottom `GRP | Replay | Intelligence` bar (`_effective_bottom_bar_h()` + auto-relayout on row changes) and upgraded icons to class-scaled silhouettes (`LAC`, `CLAC`, `SD(P)`, Merchant/Q-Ship, warship log scale `9.5–24.0px` with class tags & impeller ticks).
  - Replaced synthetic formant murmurs with 28 real spoken military VHF radio-intercom CIC clips (`tools/generate_cic_chatter.py`, `assets/audio/cic_chatter/`, direct RIFF/WAVE loader in `TacticalAudio`), strictly muted/stopped while paused (`not sim_running`) and escalating smoothly across `calm` → `active` → `enemy_hit` → `friendly_hit`.

- **Build 295 — 50% Quieter Point Defense Audio & Light-Speed Missile Stand-Down on Surrender** *(Completed — Build 295)*
  - Reduced `pd_chatter` base gain by 50% (`0.68` → `0.34`) in `scripts/audio/tactical_audio.gd`.
  - Added light-speed `DISARM` stand-down broadcasts from surrendering ships (`scripts/combat/strike_ops.gd`, `scripts/combat/sensor_assets_ops.gd`) to their active salvos (all side salvos on fleet surrender / last ship) and staged missile pods (`scripts/combat/pod_ops.gd`).
  - Deactivates salvos and unignited pods safely upon light-speed signal arrival (`scripts/combat/salvo_ops.gd`, `scripts/combat/pod_ops.gd`), and holds battle end briefly (`stand_down_resolve_until` in `scripts/playtest.gd` / `scripts/combat/battle_state.gd`) so final enemy stand-down signals visibly finish resolving.

- **Build 296 — Mockup-Style Tactical VFX, Starlight Asteroid Shading, Dynamic Combat Ambient CIC & Incoming Vampire Alarm** *(Completed — Build 296)*
  - Multi-barrel broadside/chase beam muzzle starbursts (2–4 staggered firing batteries) and multi-cluster PD tracer fans in `scripts/ui/tactical_map_draw_ops.gd`.
  - Richer 12-step curved missile launch smoke wakes with sunlit vapor ribbons, GPU puff trails, and directional launch-port starburst flares; persistent hull damage smoke plumes lowered to standard tactical zoom (`half_len >= 12px`, `hull < 84%`).
  - Twin-layer plasma detonation splashes, 2–3 billowing smoke clouds, and 8–18 flying molten debris streaks with hot leading tips on hull breaches and beam impacts (`scripts/ui/vector_vfx.gd`, `scripts/ui/tactical_map_draw_ops.gd`).
  - Unified starlight rim crescents, nightside terminator shading, and directional drop shadows on tactical asteroids/moons driven by `BattlespaceBackdrop.get_light_dir()` (`scripts/ui/tactical_terrain_ops.gd`).
  - Dynamic combat intensity modulation on the Ambient CIC soundscape (gentle volume/pitch swell under active missiles, close threats, and overthrust) plus a new crisp submarine/CIC dual-tone `incoming_alarm` warning chime (`scripts/audio/tactical_audio.gd`, `scripts/combat/salvo_ops.gd`, `scripts/playtest.gd`).

- **Build 297 — 48-Clip Multi-Station VHF CIC Radio Chatter + 4X Admiralty Soundscape & UI Audio Cues** *(Completed — Build 297)*
  - Expanded authentic spoken VHF intercom chatter from `28` → `48` clips (`12` per intensity tier) with Honorverse callouts and alternating close-bridge vs. distant engineering/DC handset EQ profiles (`tools/generate_cic_chatter.py --only-missing`, `scripts/audio/tactical_audio.gd`).
  - Added gentle Admiralty CIC ambient hum on the 4X Galaxy Map (`0.085` gain, `0.965` pitch) plus subtle 4X audio feedback cues (`ui_click`, `ui_commit`, `comms_order`, `comms_chirp`, `contact_alert`) wired into `scripts/strategic/strategic_map_ui.gd`.

- **Build 298 — Ship Sprite Library Wave 2B: 9 New `1024px` Hull Sprites (`52/52`, 100% Coverage)** *(Completed — Build 298)*
  - Generated, processed, and visually verified the final 9 faction×tier hulls: `andermani/clac`, `silesia/{waller,podnought,clac}`, `solarian/{clac,lac}`, `grayson/{clac,lac}`, and `pirates/battlecruiser` (`43 → 52` total `.webp` sprites on disk; auto-routed via `ShipSpriteLibrary`).

- **Build 299 — Hull Shader Clarity & Warm/Cool 3D Lighting, Close-Zoom Sidewall Callout, Polar 4X Chart Grid & Surrender/Disarm Audio Cues** *(Completed — Build 299)*
  - Added zero-extra-fetch interior unsharp-mask clarity pass and warm-starlight key / cool-fill 3D shading in `shaders/ship_hull.gdshader`.
  - Added mockup-style close-zoom `SIDEWALL XX%` leader-line callout bar on the selected friendly warship in `scripts/ui/tactical_map_draw_ops.gd`.
  - Enhanced optional 4X `Grid` toggle with Honorverse polar naval chart range rings, cardinal spokes, and degree ticks around the wormhole hub (`scripts/strategic/strategic_map_ui.gd`).
  - Added dedicated `surrender_chime` and `missile_disarm` cues wired into `scripts/combat/strike_ops.gd` and `scripts/combat/salvo_ops.gd`.

- **Build 300 — Senior Code Review Audit Pass #1: Critical Pass-Ordering/Crash Fixes & High-Severity Combat/UI Soft-Locks** *(Completed — Build 300)*
  - Fixed 2D `z_index = 1` pass-ordering breakage (`ShipSpriteLayer` split into `_shadows_root`/`_hulls_root` at `z_index = 0`, `TitanicMultiMeshLayer` passes at `z_index = 0`, `VectorVfx.setup_gpu_bloom()` order `ship_sprite_layer → titanic_vfx_layer → neon_canvas → back_buffer_copy → shockwave_canvas → label_overlay_canvas`), hid live overlays during Replay snapshots, guarded empty `_helm_ship()`/`_active_friendly()` draw calls, and stabilized skirmish backdrop context keys across LAC launches.
  - Fixed Main Menu Scenario Editor crash (`scenario_editor.enter_editor` → `open({})`) and battle-end replay export crash (`PackedStringArray` cache typing in `replay_ops.gd`).
  - Fixed `DamageResolver._resolve_book()` downed/exhausted sidewall track lookup and mid-salvo `pending_burns` stepping; moved `beam_fire` telemetry emission after `apply_beam_hits()` with true attacker side, `mount_side`, `shots`, `hits`, and post-mitigation hull damage; added opt-in `skip_boarded` guard to `_nearest_enemy()` across firing/targeting paths; extracted `_process_destroyed_ships()` so blast victims resolve immediately after `_resolve_blast()`.
  - Fixed 4X `_input()` modal guard (`_is_modal_blocking()`), stale galaxy context IDs in `_open_poi_context_menu()`, `StarSystemView` seamless zoom-out reachability (`ZOOM_MIN := 0.32`, clamped `exit_z_p`), `ScenarioRuntime` merchant inspection popup dismiss/clear soft-lock, and `StrikeOps` partial-surrender pause soft-lock.

- **Build 301 — All 14 Remaining 4X High-Severity Bugs (Shards 08–10) + Gradual Missile Trail Fade-Out** *(Completed — Build 301)*
  - **4X Layer 100% High-Bug-Free (Shards 08–12):** Fixed `StrategicBridgeOps` dead `"heading"` writes (`facing`/`plan_facing`) & Q-ship disguise pass-through; fixed `PatrolOps` radio/courier order-delay freeze & log spam + dead `"fort"` key; fixed `CampaignBookmarks` 1919/1921 war treaty persistence & capital `fort_tier` upgrades; reset `pow_roster`/`next_pow_id` & fixed dead `"wardroom"` key in `StrategicState`; fixed `EmpireAi` dead `"fort"` key & `SystemOrreryData` `"depot_level"` mismatch; fixed `DiplomacySystem` POW exchange `treasury`/`officer_pool` keys; fixed `ShipDesigner.BOOK_CLASS_FRAME` BC/BB/Pathfinder classifications; fixed `BuPersSystem._existing_names_map()` keys & `fleets.values()` iteration; fixed `GalacticEvents._spend_or_grant()` treasury/spares/missiles/crew sync; fixed `CivilianTraffic` 1-hop colony convoy spawning & idle fallback; fixed `FlashpointOps` `"commerce"` → `"merchants"` bloc ID & capture-hook CO relief without duplication; fixed `PirateOps.compute_rescue_odds()` to read `BuResType.field_level(emp, "sensors")`.
  - **Gradual Missile Trail Fade-Out:** Expanded `MISSILE_TRAIL_MAX` (`10 → 24`, `4.8s` wake) with per-point `trail_times` timestamps, smooth quadratic age falloff (`age_frac * age_frac`) for coasting/powered wakes, and batched `fading_missile_trails` snapshots so impacted, disarmed, and intercepted missile wakes dissolve gradually instead of popping off.

- **Build 302 — Pod Ignition Animation Origin Fix + All 17 Remaining Tactical High-Severity Bugs (Shards 01–07)** *(Completed — Build 302)*
  - **0 Critical & 0 High-Severity Bugs Across All 168 Audited Files!**
  - **Pod Ignition Origin Fix:** Stamped `"launch_origin": spawn_pos` and `"launch_out_dir": dir` on pod wave salvos (`SalvoOps._spawn_pod_wave_salvo`) and gave pod waves compact cluster-centered ignition plumes & starburst flares in `TacticalMapDrawOps._draw_missile_launch_eruption()` (never falling back to `shooter["pos"]`).
  - **Tactical High-Bug Sweep:** Fixed `playtest.gd` (`_ready()` load/init ordering, `_enemy_at()`/`_enemy_at_for_menu()` `_displayed_ship_pos()`, CM dead-shooter guard); `DamageResolver` (mount-decoupled `incoming_side()`, bubble sidewall facings); `SalvoOps` (silent undetected hostile pod waves, off-bore `retarget_mql` preservation); `LacOps` (`magazine_max`); `CountermissileOps` (dead/empty shooter & salvo guard); `SensorAssetsOps` (hijacked satellite ownership & side-verified `_probe_receiver()`); `FlagshipSignals` (clear `"dest"` keys, no stacking `sync_roll_*` bonus); `FormationOps`/`FormationPlanner` (`"abreast"` fallback); `SensorContactOps` (LAC standoff-recon multiplier in `_update_contacts()`); `TacticalInputOps` (no box-select throttle mutation, modal hotkey blocking, `Esc` drawer close); `ShipCardOps`/`ShipCard` (safe `alive` `.get()`, full palette-switch refresh); `ScenarioEditorOps` (drag release over panel, dynamic >6-ship fleet popup + clean import); `ScenarioRuntime` (`duel_commander` hidden-enemy leak & `ship_overrides` respect).

- **Build 303 — Apple Silicon M3 60 FPS Performance Pass (All 8 High + 5 Core Tactical Medium Findings)** *(Completed — Build 303)*
  - **0 Critical Bugs, 0 High Bugs, & 0 High Performance Bottlenecks Across All 168 Audited Files!**
  - **Rendering & Shader Batching:** Converted `shaders/ship_hull.gdshader` to `instance uniform`s so `ShipSpriteLayer` uses **1 single shared `ShaderMaterial`** across all ships with per-slot dirty-checked uniform updates; pre-indexed `beam_effects` and `pd_effects` by `ship_id` per frame; hoisted CM kill sums & cached projected leakers in `TacticalMapDrawOps`; capped launch-eruption smoke puffs (`260/frame`) and clamped close-zoom `breakup_vfx` fireball/smoke radii in `VectorVfx`.
  - **CPU & Allocations:** Throttled `_predict()` during interactive drags (`85 ms` / adaptive `5 Hz` substep for `>24` ships); cached probe `spotted_cnt` inside `_step_probes()` instead of running `O(probes * hostiles)` LOS inside `_draw_probe()`; cached hostile pod detection (`0.2 s`), culled off-screen pods first, and reused `_hex_pts` + trig tables in `PodOps`; added linear fast path to `SpatialGrid.query_radius()` for wide sensor sweeps; serialized sealed replay cycles incrementally in `ReplayOps` and removed redundant snapshot deep copies in `CycleEventLog`; precomputed unit ellipses, trig, bounding-radius rejects, and lit rock masks + reused scratch buffers in `ScenarioRuntime`; replaced `Rect2.grow().intersects()` + temp arrays with flat float AABBs in `MapOverlayConfig.layout_non_overlapping_labels()`; guarded `FloatingPanel._layout_children()` with dirty-state checks.

- **Build 304 — Remaining Medium Performance Pass** *(Completed — Build 304, `8bfc859`)*
  - **0 Remaining Medium Performance Bottlenecks Across All 168 Audited Files!**
  - Cached 4X Frontier nebula & per-faction starbloom textures in `StrategicMapUI._draw()`, added `_custom_power_cache` and single-source Dijkstra (`shortest_paths_from()` / `reconstruct_path()`) in `StrategicState` & `PatrolOps`, guarded `DispatchBubbleBar.sync_from_state()` and `DiplomacyPanel` hidden subtabs, switched Bureau panels/modals/MainMenuOverlay to `CicWidgetsType.clear_children()`, hoisted tactical loops in `LacOps`/`CountermissileOps`/`SensorContactOps`, and state-guarded `TacticalHudOps._sync_order_tile_styles()`.

- **Build 305 — Diplomacy Coalition Bloc Card Header Fix & Bureau Ellipsis Polish** *(Completed — Build 305, `11f60eb`)*
  - Promoted 2×2 Coalition Bloc headers in `DiplomacyPanel` to a full-width strip above the portrait/body row, splitting bloc title and representative subtitle so names never clip next to portraits; added `TextServer.OVERRUN_TRIM_ELLIPSIS` + full tooltips across clipped headers in `diplomacy_panel.gd`, `budget_panel.gd`, `bures_panel.gd`, and `oni_panel.gd`.

- **Build 306 — ONI / Espionage & Mesan Shadow-Ops** *(Completed — Build 306, `08530e2`)*
  - Added bookmark-scaled Mesan Alignment Shadow-Ops (`state.oni["mesa_shadow"]`) with 4 organic covert cell types (`manpower_cell`, `diplomatic_provocateur`, `whisper_campaign`, `yard_mole`), 100% Alignment Exposure milestone, direct counter-intel cell purge, 2 new ONI covert counter-ops (`mesa_counter_sweep`, `tech_counter_leak`), a compact 1-row `MESA SHADOW-OPS` strip in `OniPanel`, and live `Mesa Cell` warning pills in `DiplomacyPanel`.

- **Build 307 — Solarian League & Late-War Endgame** *(Completed — Build 307, `1c9f37e`)*
  - Added `scripts/strategic/solarian_crisis.gd` tracking bookmark-scaled Solarian League OFS Pressure (`0–100%`, Tiers 0–3), BuLog trade tariff penalties offset by Grand Alliance allies (`+4%` recovery per ally), joint Grand Alliance BuRes R&D bonus (`+6%` per ally), Old Chicago Envoy (`120 Cr`, `90d` cd, `-16%` OFS pressure), Talbott Cluster constitutional plebiscite (`Annex` vs `Autonomous Trade Protectorate`), Tier 2+ OFS Inbox Ultimata (`Pay Indemnity` vs `Defy OFS`), 2 new late-war 3-Act Galactic Event arcs (`talbott_annexation_crisis` & `grand_alliance_summit`, plus OFS hooks in `solarian_intervention`), and a zero-scroll `Solarian League & Grand Alliance` sub-tab in `DiplomacyPanel`.

- **Build 308 — Solarian League 4X Map Invasion Fleets & Kow-Tow Stances** *(Completed — Build 308, `6587df3`)*
  - Added live Tier 3 `"solarian"` (`SLN`) Frontier Fleet invasion expeditions onto the 4X map (`FACTION_DEFS["solarian"]` + `SHIP_NAMES["solarian"]`) that hunt and attack every major empire that refused to kow-tow to Old Chicago, AI + player Kow-Tow / Repudiate OFS Tribute stances (`-15%` tribute trade tariff vs. full defiance), SLN fleet defeat rewards (`-12%` OFS pressure, `+5%` Admiralty, `+4%` Public), and live SLN invasion fleet tracking + `[DEFIANT]`/`[KOW-TOWED]` stance badges in `DiplomacyPanel`.

- **Builds 309–311 — Code Review Cleanup Passes #1–#2 & 4X Right-Click Menu Cleanup (Critic Fix #3)** *(Completed — Builds 309–311)*
  - Cleared verified 4X Strategic & Tactical Combat Medium/Low bugs (`conquest_system`, `solarian_crisis`, `strategic_state`, `patrol_ops`, `strategic_bridge_ops`, and 7 zero-vector `.normalized()` guards across combat ops; 0 Godot `--check-only` warnings across all 94 tactical/UI/scenario/replay scripts).
  - Grouped secondary 4X fleet/system right-click commands into native `Special Ops ▸` and `Fleet Doctrine ▸` sub-menus in `strategic_map_ui.gd` (Critic Fix #3).

- **Builds 312–314 — 26-Sprite `1024px` Legacy Remaster (Waves 3A / 3B / 3C, `52/52` Hi-Res Complete)** *(Completed — Builds 312–314)*
  - Faithfully remastered all 26 legacy `512px`/`256px` ship and station sprites at 2K into crisp `1024px` transparent RGBA `.webp` sprites: Wave 3A (7 RMN Manticore hulls, Build 312), Wave 3B (11 Haven/Andermani/Silesia core hulls + pod-cloud launch origin fix & pre-battle placement formation sync, Build 313), and Wave 3C (8 Stations/Misc/Pirates + `--no-rotate` station preservation in `tools/process_ship_sprite.py`, Build 314). All `52/52` ship & station sprites are now hi-res `1024px`.

- **Builds 315–318 — Code Review Pass #3, 4-Bookmark QA & SITS `24v24–48v48` Stress Pass** *(Completed — Builds 315–318)*
  - Cleared runtime errors and zero-vector edge cases (Build 315); ran 365-day & 3-year headless QA across `1900 / 1905 / 1919 / 1921 PD` bookmarks fixing Mesan cell spawning, sensor net upkeep, mobilization budgets, AI frontier claims, and industry/charter tuning (Builds 316–317); and profiled/optimized `24v24–48v48` SITS combat hot paths (`replay_ops`, `_mount_arc_specs`, per-target salvo bucketing, Build 318).

- **Builds 319–321 — Pod 2D Spatial Clustering, BuLog Crash Fix, Guided Drills, Swap Broadside & Wayfarer LAC Bay** *(Completed — Builds 319–321)*
  - Upgraded missile pod grouping to true 2D spatial clustering at drifted cloud origins (Build 319); fixed BuLog `upkeep_cr` crash (Build 320); added Quick Play Drills 1–2, `Swap Broadside (180° Fresh Sidewall)`, and `HMAMC Wayfarer` concealed LAC bay unlocked on unmasking (Build 321).

- **Builds 322–326 — 4-Pass 2D Visual & UX Polish Masterwork (`docs/VISUAL_POLISH_PASS_SPEC.md`)** *(Completed — Builds 322–326)*
  - **Pass A (Builds 322–323):** Deliberate 4X pacing (`0.50 d/s` Galaxy / `0.25 d/s` Orrery), Voronoi territory washes, living convoy pips, rocky sunlit 2D asteroid belts, right-docked Selected Fleet Panel with real top-down ship rows, and `0.45s` zoom-dive transition without flashbang or chrome growth.
  - **Pass B (Build 324):** Paused-hover stability, 3-line Mockup 3 callout brackets, unified SITS left rail, clustered `N BUOYS` pills, rocky sunlit boulders, and live-numeric ShipCard tooltips.
  - **Pass C (Build 325):** Unified Deployment Overlay & Scenario Editor onto `Frontier CIC` glassmorphism, tightened pagination (`sparse_pagers=0`), Bureau drawer slide/fade transitions, damped camera easing, and expanded `tools/ui_audit.gd`.
  - **Pass D (Build 326):** Permanent `BuPersPanel` layout lock (`clipped_buttons=0`), directional impeller/bow-stern/interposition arcs, `AIM: DRV`/`AIM: WPN` reticle tags, diamond PD bursts, crippled hull sparks, `WH LOCKED` rings, and covert `Bolthole` brackets.

- **Build 327 — Final Medium & Low Code Review Cleanup Pass (#4)** *(Completed — Build 327)*
  - Cleared all remaining audit items across 16 scripts (**0 Open Audit Findings** across all 168 audited files).

- **Build 328 — Tactical Station & Shipyard Zoom Scaling + Ship-to-Station Scale Rebalance** *(Completed — Build 328)*
  - Unlocked `_ship_scale(px)`-driven zoom scaling (up to `640px`) for orbital stations, shipyards, forts, and depots, added `ShipSpriteLibrary.station_draw_dims()` / `draw_station()`, rebalanced ship-to-station mass curves, and added 8 missing `data/class_mass.tsv` entries.

- **Build 329 — Orrery Label De-Collision, 4 Forward Tie-In Gameplay Mechanics & Legacy Test Suite Repair** *(Completed — Build 329)*
  - Registered `MANTICORE WORMHOLE JUNCTION` and central star labels with `_place_orrery_label_rect()` (plus horizontal fallback shifts and stable non-pulsing offsets) so orbiting bodies like `Unicorn IV` never overlap.
  - Wired all 4 Build 326 forward tie-in visual hooks into real gameplay: **Targeted Subsystem Aim** (`AIM: DRV`/`AIM: WPN` in `DamageResolver`/`SalvoOps`/`BeamOps`/`ShipMenuOps`), **Bow/Stern Wall** aspect hardening (Defenses Lv 1 / Era II+ chase-mount trade-off), **Wedge Interposition** (escort wedge deflection for screened consorts), and **Wormhole Lockout** interdiction (80 Cr / 30d lockout blocking non-allied routing & transit with Orrery/Galaxy visuals).
  - Repaired all 39 stale assertions in `scripts/tests/headless_tests.gd` (733 passed, 0 failed).

- **Build 330 — Centered Solid Merchant Inspection Modal, Civilian Spaceships & Quick Battle `TUTORIALS` Category** *(Completed — Build 330)*
  - Replaced Basilisk's translucent popup with a centered, opaque, battle-pausing `PanelContainer` modal; upgraded close-orbit civilian background traffic to 3 spaceship silhouettes with ion plumes; and added a `TUTORIALS` switcher in Quick Tactical Battle.

- **Build 331 — Honorverse Combat VFX Overhaul + Tutorial Drills 3 & 4** *(Completed — Build 331)*
  - Upgraded countermissiles to proportional V-chevron multi-missile volleys with smoke plumes, added canon standoff bomb-pumped X-ray laser warhead detonations, rapid laser-cluster PD strobe webs, crackling EW jammer bursts, and Tutorial Drills 3–4 (`Nebula & Asteroid LOS Ambush`, `Layered Defense, EW & Laser Heads`).

- **Build 332 — `playtest.gd` Crash Fix, Honorverse EW Wavefront VFX & 4X Battle Map Richness / Volumetric Terrain** *(Completed — Build 332)*
  - Hardened empty/missing Dictionary `id` reads in `playtest.gd`/`salvo_ops.gd`, replaced spinning polygon EW visuals with directed EM jamming wavefront arcs and radar-static ticks, and shipped Orrery-anchored volumetric FBM nebulae, density-scaled asteroid clusters with solid rock LOS occluders, `toxic_venusian`/`crimson_dusk` themes, secondary moons, and full terrain combat modifiers.

- **Build 333 — Massive Battlespace Terrain Scaling + Scarce Trade-Driven Pirates & Capture-for-Intel Den Hunt** *(Completed — Build 333)*
  - Scaled procedural 4X and key scenario nebulae & asteroid fields (`2×–2.5×` radii), reduced Day-1 pirate spawns tied to the Galactic Trade-Wealth Index with elusive hit-and-fade commerce-raider AI, and implemented the **Capture-for-Intel Pirate Den Hunt** (`DEN SUSPECT ?` triangulation reticles, `Investigate System`, `Interrogate Crew`, ONI Den Hunt strip).

- **Builds 334–335 — 4X Economic Cause & Effect, Domestic Bloc War Pressure & Wormhole Junction Economic Gravity** *(Completed — Builds 334–335)*
  - Added the bilateral Grievance/Casus Belli ledger, punitive Tariff Squeeze, 4-step Escalation Ladder (`L0 Normal → L4 Open War`), and Domestic Bloc War Pressure motions (`budget_ledger.gd`, `diplomacy_system.gd`, `domestic_factions.gd`, `diplomacy_panel.gd`).
  - Generalized `BudgetLedger.fiscal_desperation_info()` to every empire, added Wormhole Junction transit tolls (`1.28×` base econ + `+18 Cr/mo`, scaled by blockade/occupation; `bulog_system.gd`), and weighted `junction_envy`, instigator selection, and Domestic Bloc War Pressure toward wealthy Wormhole Junction holders.

- **Build 336 — Diplomacy Bureau Vertical Height Polish & `MASTER_ROADMAP.md` Sync** *(Completed — Build 336)*
  - Removed portrait `set_fill_height_aspect` ratcheting, tightened card vertical budgets across Rival Empire, Coalition Bloc, and Minor Polity cards, paged incoming dispatches `1/page`, and added a 3-subtab `DIPLOMACY_LAYOUT_CHECK` regression check (`clipped_buttons=0` at `1920x1080` and `1280x720`).

- **Build 337 — Adaptive Orchestral Soundtrack, 4-Channel Audio Mixer & Stellaris-Style Music Manager** *(Completed — Build 337)*
  - Mastered 10 user-supplied tracks (`2 Intro`, `4 4X`, `4 Battle`; `-16.0 LUFS / -1.5 dBTP`, dead silence trimmed, gentle fades, `libmp3lame` VBR MP3) via `tools/prepare_music.py`, wired dual-deck equal-power crossfading `MusicManager` directly from `assets/music/`, added independent `Master` / `Music` / `SFX` / `Radio Chatter` volume channels, and shipped the 3-tab **Audio & Music** Settings console with transport controls and full playlist toggles.

- **Build 338 — `1024px` Ordnance & Terrain Sprites, Unified Sprites vs. Vector Toggle & 4 Ship Sprite Upscales** *(Completed — Build 338)*
  - Upgraded `assets/terrain/{asteroid_a,asteroid_b,moon_cratered}.webp` to `1024×1024`, added 4 painted `1024px` ordnance sprites (`assets/ordnance/{missile_antiship,missile_cm,missile_probe,missile_pod}.webp`) via `OrdnanceSpriteLibrary`, unified the `Tactical Graphics` (`Vector (CAD)` | `Sprites` | `Legacy`) toggle across ships, ordnance, and terrain, and upscaled the final 4 under-1024px ship sprites (`solarian/lac`, `grayson/cruiser`, `andermani/lac`, `solarian/escort`) to strict `1024px` max edge.

- **Build 339 — 6 New Mastered Soundtrack Tracks (`16` Total) + Roman Numeral Suffixes & Incremental Mastering** *(Completed — Build 339)*
  - Mastered 6 newly added soundtrack MP3s (`3 Intro`, `5 4X`, `8 Battle` total) to `-16.0 LUFS / -1.5 dBTP` without re-encoding prior tracks, upgraded `tools/prepare_music.py` with `--only-untracked` as the safe default, and normalized ` (2)`–` (5)` suffixes into Roman numerals (`II`–`V`) in `MusicManager._parse_context_and_title()`.

- **Build 340 — Asymmetric 4-Empire Identity & Doctrine Overhaul** *(Completed — Build 340)*
  - Added pure `RefCounted` `EmpireIdentity` (`scripts/strategic/empire_identity.gd`) giving **Manticore** (Coalition Diplomat & Tech-Trade Hub), **Haven** (Industrial Mass & Covert Escalation), **Andermani** (Precision Logistics & Realpolitik), and **Silesia** (Mercantile Wealth & Shadow Fleet, with **Hire Privateer Squadron** & **License Foreign Tech**) distinct strategic strengths, trade-offs, and signature levers across all 4X Bureaus with zero new top-level tabs and zero scrollbars.

- **Build 341 — Automated "Watch & Learn" Guided Showcase Scenarios** *(Completed — Build 341)*
  - Added pure `RefCounted` `ShowcaseDirector` (`scripts/scenarios/showcase_director.gd`) and zero-scrollbar `ShowcaseOverlay` (`scripts/ui/showcase_overlay.gd`) under Quick Battle `WATCH (6)` with 3 **System Lessons** (*Broadside Rolls & Salvo Discipline*, *Stealth & Nebula Ambush*, *Pod-Layers & LAC Wings*) and 3 **Famous Book Battle Spectacles** (*On Basilisk Station*, *Battle of Yeltsin's Star*, *Hancock Station Pod-Layer Ambush*) that pause at key tactical beats with **What's Happening** & **How to Pull It Off** commentary, pilot the friendly fleet automatically, advance on `Continue ▶` / `Space`, and support `1×`/`2×` speed and one-click **Take Command** anytime.

---

## Upcoming Long-Term Milestones *(Tracked Live in `STATUS.md`)*

1. **Major Portrait Roster Expansion (`74 → 150+` Portraits)**
   - At least double the `320×400` WEBP chiaroscuro portrait roster across all empires (`manticore`, `haven`, `andermani`, `silesia`, `solarian`, `polities`, `civilians`, `pirates`) so fleet COs, admirals, and political actors stay varied throughout long campaigns.
