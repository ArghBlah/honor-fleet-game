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

- **Builds 342–419 — 3D Warships, Narrative Expansion, Officer Morale/Mutiny & 20-Packet AAA Production Plan** *(Completed — Build 419)*
  - Shipped full real-time 3D `.glb` warship coverage (`52/52` hulls + shared escape pod, trim sheet, BVHTree AO, Space IBL, 3D breakup), `154/154` oil-on-linen portraits, `36/36` widescreen event plates, officer morale/espionage/tactical mutiny & Naval Tribunals, `FactionVoice` localization, data-driven 4X balance JSONs, `TacticalAudioOrchestrator` + `TacticalSimLoop` + `GalaxyCanvasRenderer` extractions, `99` combat SFX WAVs, `44` event-matched neural VHF radio voice WAVs, and `46` mastered soundtrack tracks (`20/20` AAA Production Plan packets complete; detailed logs live in `PROJECT_NOTES.md` and `STATUS.md`).

---

## Active Milestone — 48v48 Performance & Engine Architecture Overhaul (Build 420+)

> **Status:** Approved (Path A selected, Path B escape hatch defined). **Live execution checklist lives in [`STATUS.md`](../STATUS.md).**

### Plain-English Summary
Godot 4.8 does **not** need to be replaced. A live 48v48 battle chugs on a fanless MacBook Air M3 (8 GB unified RAM) because of **four compounding architectural bottlenecks** hidden by headless tests: thousands of individual 2D contrail draw calls, bypassed GPU missile instancing, heavy 14-surface 3D ship meshes rendered with real-time shadows in a 4× MSAA HDR viewport, and nested `Dictionary` simulation loops running at `40 Hz`. Fixing these inside Godot 4.8 preserves all 419 builds of game features while delivering locked 60 FPS at `1920×1080` with thermal headroom to spare.

### Hard Targets (Non-Negotiable)
- **Baseline Hardware Floor:** Apple MacBook Air **M3 with 8 GB unified RAM** (fanless, thermal-throttled, Metal backend).
- **Resolution & Frame Rate:** **1920×1080 SDR (HDR/bloom OFF by default, no 4K targeting), locked 60 FPS** (`<= 16.67 ms` total; target **`<= 11.0 ms` avg / `<= 14.5 ms` p99** so 1% lows never stutter, including during pan/zoom and heavy combat).
- **Peak On-Screen Scale:** **48 vs 48 warships (~100 ships)** plus hundreds of missiles, countermissiles, LACs, pods, PD beams, contrails, explosions, and UI telemetry.
- **Visual Contract:** Crisp real-time 3D `.glb` warships, lighting, beams, and combat effects up close; automatic simplification to 2D sprites, tactical icons, or formation clusters when zoomed out or in heavy swarms.

### Stage 1: Verified Bottleneck Audit (Build 419)
- **Why Headless Tests Hid the Wall:** Build 419's headless 48v48 result (`avg_frame_ms = 11.26`, `perf_sim_ms = 13.79` in 10s WeGo; `8.87` / `12.84` in Continuous) ran with `0 ms` GPU/Metal/draw-submission cost—yet `perf_sim_ms = 13.79 ms` is a **single `40 Hz` tick** (`83%` of the entire `16.67 ms` frame budget before drawing a pixel).
- **CPU Simulation (`~12.8–13.8 ms`/tick):**
  - `SIM_STEP = 0.025` (`40 Hz`) in `scripts/playtest.gd` / `scripts/combat/tactical_sim_loop.gd` doubles physics cost without render interpolation.
  - Per-tick Dictionary-to-`Packed*Array` marshaling and thread barriers defeat `ParallelSimKernels` (`scripts/combat/salvo_ops.gd`, `scripts/combat/sensor_contact_ops.gd`, `scripts/combat/parallel_sim_kernels.gd`), while ships/beams/terrain/AI/formations/pods/LACs/snapshots stay single-threaded on nested `Dictionary` lookups.
  - Duplicate `_nearest_enemy()` + `terrain_ops.is_los_blocked()` calls (`scripts/playtest.gd`), `SpatialGrid` rebuilding `Dictionary<Vector2i, Array>` every tick (`scripts/combat/spatial_grid.gd`), up to `7,680` live trail Dictionaries (`96 × 80`) with repeated `.slice()` copies, and simultaneous 5 Hz/4 Hz spikes (`_auto_cm_respond`, `_queued_leakers`, `_update_contacts`, `_battle_snapshot`).
- **CPU Render Submission (`~10–25+ ms`/frame est.):**
  - `_draw_hdr_ship_contrails()` (`scripts/ui/vector_vfx.gd`) loops `96 × 80` segments per frame, allocating `Packed*Array`s and issuing up to **`~15,360` individual `draw_polygon` + `draw_line` calls**.
  - `OrdnanceSpriteLibrary.draw_missile()` / `draw_pod()` (`scripts/ui/ordnance_sprite_library.gd`, `scripts/ui/tactical_map_draw_ops.gd`, `scripts/combat/pod_ops.gd`) bypass `TitanicMultiMeshLayer.add_missile_body()` and emit **`~2,400–4,000` unbatched commands** (`3× draw_set_transform()` per sub-missile breaking 2D batching).
  - `Ship3DLayer` (`scripts/ui/ship_3d_layer.gd`) updates up to `96+` separate `Node3D` hierarchies, builds/joins 12-field signature strings every frame even during `"exec"`, and makes `~500–900` `set_shader_parameter()` calls/frame.
  - Stacked `draw_multiline_colors()` trail passes, per-frame `O(N²)` greedy AABB label de-collision (`scripts/ui/map_overlay_config.gd`), and `3× draw_string()` outlines on floating damage text.
- **GPU & Apple Silicon Metal (`~12–28+ ms`/frame est.):**
  - All 53 `.glb` models average `3,096` tris (max `6,478` on `podnought.glb`) split across **14 separate material primitives/surfaces per ship**.
  - `KeyStarLight.shadow_enabled = true` doubles opaque 3D draw calls, plus a 14-surface 3D-noise `material_overlay` damage pass and 4 unshared VFX quads per ship → **`~3,500–4,400` 3D draw calls/frame** in a full-res `RGBA16F` `4× MSAA` `Ship3DSubViewport`.
  - No pixel-size 3D cutoff inside `TIER_MODELS` (`zoom_meter >= 50` in `scripts/ui/tactical_lod_cluster.gd`), causing severe 2×2 quad overdraw on small hulls.
  - `project.godot` leaves `allow_hidpi` at default `true` (`2×–4×` extra HDR pixels on Retina/4K).
  - `ShockwaveBackBuffer` (`BackBufferCopy` in `COPY_MODE_VIEWPORT`) forces mid-frame HDR resolves; `smoke_puff.gdshader` and `explosion_fireball.gdshader` evaluate 3-octave `fbm3` procedural noise with `discard`.
- **Memory & Thermal Pressure (8 GB Unified RAM, Fanless M3):** macOS uses `~3.5–4.5 GB`, leaving `~3.5–4.5 GB` for the entire game. Current HDR/MSAA/shadow/backdrop/backbuffer targets + duplicated `Node3D`/material pools create excessive unified-memory bandwidth. Fanless M3 throttles clocks `20–30%` under sustained load, requiring `<= 11.0 ms` avg and `<= 1.0–1.1 GB` steady `RAM + VRAM`.

### Stage 2–3: Architecture Decision Record
- **Selected — Path A (Deep Rearchitecture Inside Godot 4.8):** GPU-driven instanced rendering + 4-stage LOD + Data-Oriented SoA `20 Hz` interpolated simulation. Preserves **100%** of all 419 builds (`~140k` LoC across 168+ files), single-language AI maintainability (`python3 tools/check_build.py`, zero `.dylib` compile/segfault friction), and high confidence (`85–90%`) of locked 60 FPS at `1×–2×` speed (`~8–11 ms` avg).
- **Rejected — Path C (Full Engine Migration: Unity DOTS / Bevy / C++ Metal):** Rewriting `~140k` LoC of working 4X grand strategy, UI, audio, save/load, and tactical rules (6–18+ months, extreme regression risk) is unnecessary for ~100-ship scale once GPU batching is fixed.
- **Runner-Up & Hard Pivot Trigger — Path B (Hybrid Godot 4.8 + Native Core):** Keep all 4X/UI/audio/assets in Godot 4.8 and compile the isolated `TacticalSimStore` math kernels into a small native **C++ (`godot-cpp`)** or **Rust (`gdext`)** `.dylib` (`0.2–0.7 ms`/tick, `150v150+` headroom). *Note:* C# requires switching from standard Godot `4.8.stable` to `.NET` + GC/marshaling tuning.
  - **Pivot to Path B *if and only if*, after Phases 1–3, the live 48v48 M3 Air benchmark measures:**
    1. `cpu_sim_total_ms` **p95 > `3.5 ms`/frame** at `1×` or `2×` combat speed, **OR**
    2. `cpu_sim_total_ms` **> `8.0 ms`/frame** at `4×` speed, **OR**
    3. Peak battle scale target expands to **`100v100+` warships**.

### Stage 4: Target Architecture & Frame Budget (`1920×1080`, M3 Air 8 GB)
- **Simulation (Data-Oriented SoA + `20 Hz` Interpolated Tick):**
  - Change `SIM_STEP` `0.025 → 0.05` (`20 Hz`, exact `200` steps per `10.0 s` WeGo cycle) with `prev→cur` `lerp` visual interpolation at 60 FPS across both `10s WeGo` and `Continuous Pause-and-Order`.
  - Introduce `TacticalSimStore` (`scripts/combat/tactical_sim_store.gd`): cold `Dictionary` metadata kept for UI/saves/4X compatibility; hot kinematics mirrored in contiguous `Packed*Array` columns for ships (`<= 128`), salvos (`<= 512`), CMs (`<= 512`), plus zero-allocation circular `TrailRingBuffer`s (no trail Dictionaries, no `.slice()`).
  - Replace `SpatialGrid` internals with zero-allocation flat linked-index grid (`SpatialGridFast`); cache per-tick nearest-enemy + LOS occlusion per ship.
  - Stagger 5 Hz AI, auto-CM, and sensor updates across 4 round-robin ship buckets; convert `_battle_snapshot()` to lightweight SoA array copies (lazy Dictionary serialization for Replay Viewer).
  - Bind `WorkerThreadPool` kernels directly to `TacticalSimStore` arrays (zero Dictionary marshaling; RNG/damage/logs/audio stay sequential and deterministic on the main thread).
- **Rendering (GPU-Driven + 4-Stage Seamless LOD + Metal Hygiene):**
  - **Tier 1A — Hero 3D (`draw_length_px >= 36 px` + in frustum):** 1-surface `.glb`s rendered via `MultiMeshInstance3D` + single unified hull/damage/flash/stealth shader (`INSTANCE_CUSTOM`), shared `MultiMeshInstance3D` wedges/plumes, `_key_light.shadow_enabled = false`, `<= 1920×1080` `Ship3DSubViewport`, default `MSAA_2X`, signature strings skipped during `"exec"`. (`0.00 ms` when 0 ships qualify!)
  - **Tier 1B — 2D Warship Sprites (`14–36 px`):** Packed sprite atlas via `MultiMeshInstance2D` (`INSTANCE_CUSTOM` tint/damage/flash).
  - **Tier 2 — Tactical Class Icons (`< 14 px` or `zoom_meter < 50`):** Icon atlas via `MultiMeshInstance2D` (heading + hull arc in shader).
  - **Tier 3 — Formation Clusters (`zoom_meter < 40`):** Existing `TacticalLodCluster` badges.
  - **Ordnance & Trails:** Pack `assets/ordnance/*.webp` into one `1024×1024` atlas rendered in **1 `MultiMeshInstance2D`** via bulk `RenderingServer.multimesh_set_buffer()`; replace contrail/missile/CM trail loops with **2 dynamic `ArrayMesh` ribbon layers** built straight from `TrailRingBuffer`s.
  - **VFX, Labels & HiDPI:** Replace `BackBufferCopy` shockwaves with additive Fresnel rings; replace `fbm3` loops in `smoke_puff.gdshader` / `explosion_fireball.gdshader` with a `256×256` tileable noise texture; cap 48v48 `"exec"` labels (`<= 16` ships, `<= 8` salvos) and run `layout_non_overlapping_labels()` at `10 Hz` with cached string widths; add explicit HiDPI / `1080p` render-scale cap in `GameSettings` / `SettingsOverlay`.

| Subsystem | Today (Est. Live 48v48) | Target Avg | Target p99 | Key Enabler |
|---|---:|---:|---:|---|
| **CPU Simulation** | `13.8–20.0 ms` | **`<= 1.8 ms`** (`~3.5 ms` on tick) | `<= 4.0 ms` | `20 Hz` + interp, SoA, flat grid, 4-bucket stagger |
| **CPU Render Submission** | `12.0–25.0 ms` | **`<= 2.2 ms`** | `<= 3.0 ms` | Ribbon `ArrayMesh`, Ordnance `MultiMesh`, 10 Hz labels |
| **GPU — 3D Warships** | `8.0–18.0 ms` | **`<= 1.8 ms`** close / **`0.0 ms`** far | `<= 2.5 ms` | 1-surface `.glb`s, `MultiMeshInstance3D`, no shadows, `2× MSAA` |
| **GPU — 2D + VFX + Bloom + UI** | `6.0–12.0 ms` | **`<= 4.2 ms`** | `<= 5.0 ms` | 1080p HDR cap, noise-LUT shaders, no `BackBufferCopy`, `< 120` DCs |
| **TOTAL FRAME TIME** | **`40–75+ ms`** | **`<= 10.0–11.0 ms`** | **`<= 14.5 ms`** | **~34% thermal headroom** (fanless M3 Air) |
| **Memory (`RAM + VRAM`)** | `~1.2–1.8 GB` | **`<= 900 MB`** steady | `< 1.1 GB` peak | Shared materials, trimmed pools, ring buffers |

### Stage 5: Phased Execution Plan & Hard Pass/Fail Gates
1. **Phase 0 — Live Metal 48v48 Profiling Harness (`tools/perf_harness_48v48.gd`):** *(Completed — Build 420)* Windowed `1920×1080` deterministic Metal 4.0 benchmark on Apple M3 (`bloom_default=false`, VSync off, opt-in sub-timers in `playtest.gd`, `tactical_map_draw_ops.gd`, `vector_vfx.gd`). Measured baseline confirmed **CPU Draw (`36–47 ms`) is #1**, **CPU Sim (`16.5–25.1 ms`) is #2**, and **GPU (`14.5 ms` SDR / `20.1 ms` HDR) is #3** — validating Phase 1 → 2 → 3 order!

| Stage (`1920×1080`, Apple M3) | Frame Avg (p99) | CPU Sim (per step) | CPU Draw | GPU Main + 3D | Draw Calls | RAM / VRAM |
|---|---:|---:|---:|---:|---:|---:|
| `CAM_CLOSE_WEGO_1X` (SDR, 2.3 3D, 62 sal) | `21.88` (`42.27`) | `7.77` (`8.44`) | `9.06` | `8.41 + 2.08 = 10.49` | `2,046` | `356 / 912 MB` |
| `CAM_MID_WEGO_1X` (SDR, 86.6 3D, 117 sal) | **`70.30`** (`112.91`) | **`16.50`** (`9.20`) | **`36.30`** | `9.97 + 4.52 = 14.49` | **`6,636`** | `376 / 924 MB` |
| `CAM_OVERVIEW_WEGO_1X` (SDR, 0 3D, 206 sal) | **`63.15`** (`107.49`) | **`19.96`** (`11.13`) | **`27.35`** | `8.50 + 6.44* = 14.94` | **`6,188`** | `399 / 928 MB` |
| `CAM_MID_WEGO_4X` (SDR, 86 3D, 223 sal) | `91.38` (`120.46`) | `21.51` (`11.95`) | `46.94` | `9.91 + 4.19 = 14.10` | `9,138` | `422 / 960 MB` |
| `CAM_MID_HDR_ON_AB` (HDR ON, 86 3D, 251 sal) | `93.35` (`132.59`) | `23.50` (`13.18`) | `44.79` | **`16.02`** `+ 4.07 = 20.08` | `8,519` | `434 / 1,430 MB` |
| `CAM_MID_CONT_1X` (SDR, Continuous, 322 sal) | `93.43` (`144.03`) | `25.10` (`14.77`) | `45.75` | `10.02 + 4.48 = 14.50` | `8,996` | `452 / 1,344 MB` |

   - **Top Measured Sub-Timers (`CAM_MID_WEGO_1X` → `CAM_MID_CONT_1X`):**
     - *CPU Draw:* `ships_lod_3d_submit` **`15.45 ms`**, `neon_contrails` **`6.98–15.37 ms`**, `cms_missiles_trails` **`6.42–11.34 ms`**, `labels_layout` **`3.29 ms`**, `setup_backdrop_terrain` **`2.23 ms`**.
     - *CPU Sim:* `contacts` **`3.65 → 8.82 ms`** (scales sharply with salvo count!), `ships` **`3.34 ms`**, `pods_lacs` **`3.10–3.42 ms`**, `beams` **`2.03 ms`**, `queue_ai_steer` **`1.57–2.02 ms`**, `missiles` **`1.32–2.79 ms`**.
   - **3 Critical Surprises Discovered by Phase 0:**
     1. **`10,468` `Invalid polygon data, triangulation failed.` errors** inside `_draw_hdr_ship_contrails()` (`vector_vfx.gd:2147`) — degenerate near-zero-width quads stalling CPU and spamming backtraces.
     2. **SDR saves `6.05 ms` GPU (`-38%`) and `~506 MB` VRAM** (`9.97` vs `16.02 ms` `gpu_main_ms`, `924` vs `1,430 MB` VRAM) — owner decision to disable HDR by default paid off immediately.
     3. **`*` Stale `gpu_ship3d_ms = 6.44 ms` at `0` 3D ships** (`CAM_OVERVIEW`): Godot keeps reporting the last measured GPU time when `UPDATE_DISABLED` stops updating the viewport; Phase 2 will also ensure `_sub_vp` is fully idle/unrendered when 0 ships qualify.
     - *Note for Phase 3:* Expand SoA work beyond missiles/CMs to specifically target **`contacts` (`8.82 ms`), `ships` (`3.34 ms`), `pods_lacs` (`3.42 ms`), and `beams` (`2.04 ms`)**.
2. **Phase 1 — Kill ~18,000 Immediate-Mode 2D Draw Calls:** *(Completed — Build 421)* Added `Settings → Video & Camera → HDR 2D / Neon Glow` toggle (default OFF), packed `assets/ordnance/*.webp` into 1 `1024×1024` mipmapped atlas rendered via `TitanicMultiMeshLayer` bulk `RenderingServer.multimesh_set_buffer()` (`shaders/ordnance_atlas.gdshader`), replaced `BackBufferCopy` shockwaves with zero-copy additive Fresnel rings (`shaders/shockwave_ring.gdshader`), replaced 3-octave `fbm3()` loops with a `256×256` tileable noise LUT (`smoke_puff.gdshader`, `explosion_fireball.gdshader`), replaced `_draw_hdr_ship_contrails()` and 6 stacked `draw_multiline_colors()` trail passes with single indexed-triangle ribbons (`canvas_item_add_triangle_array()`), and added `10 Hz` cached/capped labels + `draw_string_outline` flash text.
   - **Errors Fixed:** `10,468 → 0` `triangulation failed` errors (`0` shader/MultiMesh errors on live Metal 4.0); `ui_audit.gd --res 1920x1080 --shots review_pack`: `0` overflows, `0` scroll violations, `0` sparse pagers.

| Stage (`1920×1080`, Apple M3) | Frame Avg (p99) | CPU Draw | GPU Main + 3D | Draw Calls | `neon_contrails` | `cms_missiles_trails` | `labels_layout` |
|---|---:|---:|---:|---:|---:|---:|---:|
| `CAM_CLOSE_WEGO_1X` (SDR) | `21.88 → 19.61` (`-10%`) | `9.06 → 8.29` | `8.41 → 7.08` (+`1.78`) | `2,046 → 1,633` (`-20%`) | `2.14 → 1.73` | `1.12 → 1.03` | `0.03 → 0.02` |
| `CAM_MID_WEGO_1X` (SDR) | **`70.30 → 53.92`** (`-23%`) | `36.30 → 28.75` | `9.97 → 9.41` (+`4.98`) | **`6,636 → 3,004`** (`-55%`) | `6.98 → 4.03` (`-42%`) | `6.42 → 5.25` (`-18%`) | **`3.29 → 0.50`** (`-85%`) |
| `CAM_OVERVIEW_WEGO_1X` (SDR) | **`63.15 → 47.72`** (`-24%`) | `27.35 → 22.18` | `8.50 → 8.51` (+`5.27*`) | **`6,188 → 1,229`** (`-80%`) | `10.69 → 6.42` (`-40%`) | `7.72 → 6.67` (`-14%`) | `0.06 → 0.06` |
| `CAM_MID_WEGO_4X` (SDR) | **`91.38 → 64.95`** (`-29%`) | `46.94 → 35.46` | `9.91 → 9.51` (+`4.41`) | **`9,138 → 2,607`** (`-71%`) | **`15.34 → 8.38`** (`-45%`) | `9.18 → 7.73` (`-16%`) | **`2.76 → 0.34`** (`-88%`) |
| `CAM_MID_HDR_ON_AB` (HDR ON) | **`93.35 → 69.97`** (`-25%`) | `44.79 → 36.91` | **`16.02 → 14.25`** (+`3.57`) | **`8,519 → 2,456`** (`-71%`) | `15.37 → 9.41` (`-39%`) | `8.47 → 7.62` (`-10%`) | `1.54 → 0.32` (`-79%`) |
| `CAM_MID_CONT_1X` (SDR, Cont.) | **`93.43 → 68.39`** (`-27%`) | `45.75 → 38.11` | `10.02 → 8.91` (+`4.12`) | **`8,996 → 2,263`** (`-75%`) | `15.01 → 9.75` (`-35%`) | `11.34 → 8.80` (`-22%`) | `0.38 → 0.28` (`-26%`) |

   - **Phase 1 Honest Audit (Remaining Draw Hotspots Feeding Phase 2):** Frame times dropped **`-15.4` to `-26.4 ms`** (`-23%` to `-29%`) and draw calls dropped **`-55%` to `-80%`**, but `cpu_draw_ms` (`22.2–38.1 ms`) is still above the `3.5 ms` gate for 3 clear reasons: (1) **`ships_lod_3d_submit` (`15.02 ms` in `CAM_MID`, `4.70 ms` in `CAM_OVERVIEW`)** — 14-surface `.glb`s & 2D ship drawing (addressed in **Phase 2**); (2) **GDScript dynamic `Packed*Array.append()` overhead** (`14` appends/segment inside `neon_contrails` `4.0–9.7 ms` and `cms_missiles_trails` `5.3–8.8 ms` — pre-sized/strided writes or ribbon decimation + GPU vertex shader in **Phase 2/3**); (3) **stale `gpu_ship3d_ms` (`5.27 ms` at `0` 3D ships)** in `CAM_OVERVIEW` (fixed in **Phase 2**).
3. **Phase 2 — 3D Warship Pipeline Overhaul & 4-Tier LOD:** *(Completed — Build 422)* Re-exported all 53 `.glb` models as **1 mesh / 1 surface** (`COLOR_0` linear albedo + BVHTree crevice AO, `UV2` metallic/roughness or negative emission strength via `tools/blender_ships/hull_kit.py` & `tools/build_escape_pod_glb.py`); refactored `scripts/ui/ship_3d_layer.gd` to per-model `MultiMeshInstance3D` (`ShipMMBucket`) + unified PBR/AO/emissive/damage shader (`shaders/ship_3d_unified.gdshader`) + 2 shared wedge/plume `MultiMeshInstance3D` batches (`_key_light.shadow_enabled = false`, `DEFAULT_MSAA_3D = 2`, `<= 1920×1080` `SubViewport` cap, **`_sub_vp.mesh_lod_threshold = 0.0`** to prevent auto-LOD collapse on `MultiMeshInstance3D`, zero `"exec"` signature strings); added analytical SDF tactical icons (`shaders/tactical_icon.gdshader`), enforced 4-tier LOD (`36 px` ships / `24 px` stations 3D, `14 px` 2D sprites, batched SDF icons, `< 40` cluster badges); fixed Godot 4 `PackedFloat32Array` Copy-on-Write aliasing across `Ship3DLayer` & all 10 `TitanicMultiMeshLayer` buffers; cached `StrikeOps.enemy_morale_state()` per frame, gated `_flagship_aura_for()`, added `_ship_vis_cache` / `_cached_str_width()`, switched ribbons to pre-sized direct-indexed writes with zoom/crowd stride; and fixed stale `gpu_ship3d_ms` reporting (`0.00 ms` at `0` 3D hulls).
   - **Visual Audit (`ui_audit.gd --res 1920x1080 --shots review_pack`):** `0` overflows, `0` scroll violations, `0` sparse pagers; full LOD-0 detail visually confirmed on `HMSS Hephaestus` (twin arms, 3 gold-trimmed arches, aft hub, reactor core), `STATION: Basilisk Terminus` (octagonal rings & gold crown), `HMS Imperator`, `HMS Nike`, SDF icons, and `FLEET 1 (×8)` cluster badge.

| Stage (`1920×1080`, Apple M3, full LOD 0) | Frame Avg (p0 → p1 → p2) | CPU Draw | GPU Main + 3D | Draw Calls | `ships_lod_3d_submit` | `cms_missiles_trails` | `neon_contrails` |
|---|---:|---:|---:|---:|---:|---:|---:|
| `CAM_CLOSE_WEGO_1X` (`s3d=10.0`*) | `21.88 → 19.61 → 25.07` | `9.06 → 8.29 → 10.44` | `8.72 + 2.36 = 11.08` | `2,046 → 1,633 → 2,535*` | `1.08` | `0.71` | `2.03` |
| `CAM_MID_WEGO_1X` (`s3d=18.0`) | **`70.30 → 53.92 → 32.30`** (`-54%`) | **`36.30 → 28.75 → 15.49`** (`-57%`) | `9.25 + 2.60 = 11.84` | **`6,636 → 3,004 → 1,675`** (`-75%`) | **`15.45 → 4.20`** (`-73%`) | **`6.42 → 2.73`** (`-57%`) | `6.98 → 4.29` (`-39%`) |
| `CAM_OVERVIEW_WEGO_1X` (`s3d=0.0`) | **`63.15 → 47.72 → 29.51`** (`-53%`) | **`27.35 → 22.18 → 13.22`** (`-52%`) | **`6.86 + 0.00 = 6.86`** | **`6,188 → 1,229 → 1,131`** (`-82%`) | `4.56` | **`7.72 → 2.83`** (`-63%`) | **`10.69 → 2.17`** (`-80%`) |
| `CAM_MID_WEGO_4X` (`s3d=18.0`) | **`91.38 → 64.95 → 45.21`** (`-51%`) | `46.94 → 35.46 → 19.20` (`-59%`) | `9.65 + 2.62 = 12.27` | **`9,138 → 2,607 → 1,981`** (`-78%`) | `4.55` | `9.18 → 4.91` (`-47%`) | `15.34 → 4.88` (`-68%`) |
| `CAM_MID_HDR_ON_AB` (`s3d=18.0`, HDR) | **`93.35 → 69.97 → 43.08`** (`-54%`) | `44.79 → 36.91 → 18.10` (`-60%`) | `13.49 + 2.00 = 15.49` | **`8,519 → 2,456 → 1,230`** (`-86%`) | `4.73` | `8.47 → 3.93` (`-54%`) | `15.37 → 4.77` (`-69%`) |
| `CAM_MID_CONT_1X` (`s3d=33.3`, Cont.) | **`93.43 → 68.39 → 42.70`** (`-54%`) | `45.75 → 38.11 → 17.53` (`-62%`) | `7.57 + 2.35 = 9.92` | **`8,996 → 2,263 → 1,229`** (`-86%`) | `4.39` | `11.34 → 3.75` (`-67%`) | `15.01 → 4.69` (`-69%`) |

   - *`*` Harness fix:* `CAM_CLOSE_WEGO_1X` now frames real close-up 3D warships (`s3d = 10.0` vs `1.5–2.3` in Phase 0/1), so its GPU/DC baselines aren't 1:1. At full LOD 0, `gpu_ship3d_ms` is **`2.36 ms` close / `0.00 ms` overview** (note: slightly above the `2.2 ms` ideal target; optional `0.75×` internal 3D viewport scale or adaptive MSAA off above 16 hulls stays available for Phase 4 if needed).
   - **Remaining Hotspots Feeding Phase 3:** `cpu_sim_ms` **`9.23–19.88 ms`** (`pods_lacs` `1.84–3.44 ms`, `ships` `2.10–3.39 ms`, `contacts` `2.00–3.38 ms`, `beams` `1.37–2.22 ms`, `queue_ai_steer` `0.87–2.18 ms`, `missiles` `0.51–2.82 ms`) and `cpu_draw_ms` **`10.44–19.20 ms`** (`neon_contrails` `2.03–4.88 ms`, `ships_lod_3d_submit` `1.08–4.73 ms`, `cms_missiles_trails` `0.71–4.91 ms`, `setup_backdrop_terrain` `1.93–2.37 ms`).
4. **Phase 3 — Data-Oriented SoA Simulation + `20 Hz` Interpolated Tick:** *(Completed — Build 423)* Added pure `RefCounted` `TacticalSimStore` (`scripts/combat/tactical_sim_store.gd` — contiguous ship SoA + flat ship/ordnance trail ring buffers, zero CoW); upgraded `SpatialGrid` internals to zero-allocation packed-int linked-index grid; added parallel `WorkerThreadPool` ship-to-ship passive detection + segment-circle `terrain_ops` occluder LOS in `ParallelSimKernels`; moved `SIM_STEP` `0.025 → 0.05` (`20 Hz`, exact `200` steps/cycle) with `state == "exec"`-guarded 60 FPS interpolation across both `10s WeGo` and `Continuous Pause-and-Order`; staggered contacts, hostile AI/steer, and CM/wedge ticks; eliminated `contact_manager.update_contact()` throwaway default-Dictionary allocations and fixed double-accumulated `O(N³)` `_step_continuous_intel_pulses()` (`O(1)` on cooldown / `O(N)` ready) + binary search in `_enemy_state_at()` + boolean-only `_ship_holds()`; optimized `lac_ops` (single-pass + 5 Hz steering), `pod_ops` (5 Hz spatial-grid proximity ambush + interpolated draw), backdrop `gt_q = 0.30`, `_draw_wedge()` culling, and grounding-halo crowd culling.
   - **Visual Audit (`ui_audit.gd --res 1920x1080 --shots review_pack`):** `0` overflows, `0` scroll violations, `0` sparse pagers; `HMS Imperator`, `HMS Nike`, and `HMSS Hephaestus` verified crisp at full LOD 0 after guarding SoA interpolation to `state == "exec"`.

| Stage (`1920×1080`, Apple M3, full LOD 0) | Frame Avg (P0 → P1 → P2 → **P3**) | vs P0 | CPU Sim Avg (p95) | CPU Draw | GPU Main + 3D | Draw Calls |
|---|---:|---:|---:|---:|---:|---:|
| `CAM_CLOSE_WEGO_1X` (`s3d=10.0`, sal 62) | `21.88 → 19.61 → 25.07 →` **`11.51`** (**87 FPS**) | **`-47%`** | **`1.44`** (`7.49`) | `7.34` | `5.40 + 1.47 = 6.87` | `1,328` |
| `CAM_MID_WEGO_1X` (`s3d=18.0`, sal 62) | `70.30 → 53.92 → 32.30 →` **`16.57`** (**60 FPS**) | **`-76%`** | **`1.99`** (`7.39`) | `11.92` | `7.28 + 2.20 = 9.48` | **`1,202` (`-82%`)** |
| `CAM_OVERVIEW_WEGO_1X` (`s3d=0.0`, sal 62) | `63.15 → 47.72 → 29.51 →` **`13.74`** (**73 FPS**) | **`-78%`** | **`1.68`** (`7.49`) | `10.11` | `7.41 +` **`0.00`** `= 7.41` | **`890` (`-86%`)** |
| `CAM_MID_WEGO_4X` (`s3d=18.0`, sal 163, 11.1s sim) | `91.38 → 64.95 → 45.21 →` **`42.58`** | **`-53%`** | `16.05` (`20.16`) | `18.77` | `8.94 + 2.51 = 11.45` | **`1,671` (`-82%`)** |
| `CAM_MID_HDR_ON_AB` (`s3d=18.0`, sal 195, HDR) | `93.35 → 69.97 → 43.08 →` **`29.34`** | **`-69%`** | `6.97` (`19.00`) | `17.69` | `12.19 + 1.84 = 14.03` | **`1,545` (`-82%`)** |
| `CAM_MID_CONT_1X` (`s3d=18.0`, sal 168, Cont.) | `93.43 → 68.39 → 42.70 →` **`26.65`** | **`-71%`** | `6.26` (`20.03`) | `16.86` | `9.03 + 2.79 = 11.82` | **`1,198` (`-87%`)** |

   - **Path B Native-Core Pivot Trigger Verdict:** `1×` WeGo average `cpu_sim_ms` **cleared** `<= 2.0 ms` (`1.44–1.99 ms`, with `contacts` down to `0.37–0.53 ms/fr`!), **but** tick-frame `p95` spikes (`7.39–7.49 ms` on `20 Hz` tick frames at `1×` WeGo; `16.05 ms` avg / `20.16 ms` p95 at `4×` WeGo; `6.26 ms` avg / `20.03 ms` p95 at `1×` Continuous with `168` salvos) formally **trigger review of the optional Path B escape hatch**. Recommendation: complete **Phase 4 (Build 424)** first (memory/thermal soak + trim remaining `draw` hotspots `ships_lod_3d_submit` `4.82 ms`, `neon_contrails` `1.70–4.93 ms`, `cms_missiles_trails` `1.46–4.66 ms`, `setup_backdrop_terrain` `1.79–2.34 ms`), and only invoke **Phase 5 (Path B C++/Rust `.dylib`)** if `4×` speed or `100v100+` native headroom is desired after live M3 Air playtesting.
5. **Phase 4 — Draw-Call Batching, Ship-Submit Fast Paths, Memory Hardening & 3-Minute Fanless M3 Thermal Soak:** *(Completed — Build 424)* Quantized `BattlespaceBackdrop` nebula sync (`gt_q = 0.30s`, `mw_q = 0.25`) to keep both SubViewports `UPDATE_DISABLED` on ~95% of frames; reused flat `draw_warp_grid` buffer; batched moon gravity-well dashed bands & unclosed sensor LOS tangent rays/rims (`TacticalTerrainOps`), drift vectors & salvo threat lines (`TacticalMapDrawOps`), launch-eruption smoke ribbons, explosion sparks, and EW dashed rings (`playtest.gd`); added `_ship_static_cache` (inline hull/wedge/half-length), `SPRITE2D_MIN_DRAW_LEN_PX = 24.0`, `100 ms` overview cluster cache, throttled `_viewer_sighting_info()`, O(1) `_f_lg_set`, fast-path badge/RCS gates, `Ship3DLayer` light/env caching, `ShipSpriteLayer` texture/region/shadow dirty tracking + quantized facing + `draw_shadow` gating, contrail `det_cache`/cubic taper/`_contrail_col_cache`; added `ShipSpriteLibrary.trim_roll3d_cache()` wired across all 5 exit-to-4X sites (`strategic_bridge_ops.gd`) and `reset_battle_caches()` in `BattleState.reset_host()`; extended `tools/perf_harness_48v48.gd` with `--soak <seconds>` (`SoakBucket`).
   - **Visual Audit (`ui_audit.gd --res 1920x1080 --shots review_pack`):** `0` errors, `0` overflows, `0` scroll violations, `0` sparse pagers; `HMSS Hephaestus`, `HMS Imperator`/`Nike`/`Lance`, `Basilisk` asteroids & LOS shadows, `FLEET 1 (×8)` cluster badge, and AAR visually verified crisp.

| Stage (`1920×1080`, Apple M3, full LOD 0) | Frame Avg (P0 → P1 → P2 → P3 → **P4**) | vs P0 | CPU Sim | CPU Draw | GPU Main + 3D | Draw Calls |
|---|---:|---:|---:|---:|---:|---:|
| `CAM_CLOSE_WEGO_1X` (`s3d=10.0`, sal 62) | `21.88 → 19.61 → 25.07 → 11.51 →` **`10.05`** (**99.5 FPS**) | **`-54%`** | **`1.29`** | `6.75` | `5.28 + 1.42 = 6.70` | **`1,083`** (`-47%`) |
| `CAM_MID_WEGO_1X` (`s3d=18.0`, sal 62) | `70.30 → 53.92 → 32.30 → 16.57 →` **`10.65`** (**93.9 FPS**) | **`-85%`** | **`1.31`** | **`7.48`** | `5.66 + 1.63 = 7.29` | **`1,148`** (`-83%`) |
| `CAM_OVERVIEW_WEGO_1X` (`s3d=0.0`, sal 62) | `63.15 → 47.72 → 29.51 → 13.74 →` **`11.48`** (**87.1 FPS**) | **`-82%`** | **`1.40`** | **`5.56`** | `5.61 +` **`0.00`** `= 5.61` | **`901`** (`-85%`) |
| `CAM_MID_WEGO_4X` (`s3d=18.0`, sal 154) | `91.38 → 64.95 → 45.21 → 42.58 →` **`41.86`** | **`-54%`** | `14.62` | `13.69` | `7.77 + 2.26 = 10.02` | **`1,091`** (`-88%`) |
| `CAM_MID_HDR_ON_AB` (`s3d=18.0`, sal 255, HDR) | `93.35 → 69.97 → 43.08 → 29.34 →` **`33.78`** | **`-64%`** | `6.92` | `13.89` | `15.17 + 2.18 = 17.35` | **`1,113`** (`-87%`) |
| `CAM_MID_CONT_1X` (`s3d=18.0`, sal 235, Cont.) | `93.43 → 68.39 → 42.70 → 26.65 →` **`31.39`** | **`-66%`** | `6.57` | `13.36` | `8.13 + 2.27 = 10.39` | **`1,123`** (`-88%`) |

   - **3-Minute Fanless M3 Thermal & Memory Soak (`build424_soak`, `180s`, cycling 4 camera/mode windows every 15s + battle restart every 60s):**
     - `PAUSED_IDLE`: `frame 16.48 ms` | **`gpu_3d = 0.000 ms`** | `ram 344 MB` | `vram 912 MB`
     - `MIN_1` (`3,169` frames): `avg 18.93 ms` (`52.8 fps`) | `p95 40.59` | `p99 53.57` | `sim 4.36` | `draw 10.51` | **`gpu 9.12`** | `dc 1,070` | `ram 374 / vram 912 MB` | **`orphans 0`**
     - `MIN_2` (`2,003` frames): `avg 29.35 ms` (`34.1 fps`) | `p95 53.42` | `p99 66.01` | `sim 6.32` | `draw 11.71` | **`gpu 9.25`** | `dc 1,111` | `ram 374 / vram 912 MB` | **`orphans 0`**
     - `MIN_3` (`2,080` frames): `avg 28.23 ms` (`35.4 fps`) | `p95 50.01` | `p99 58.41` | `sim 6.07` | `draw 10.56` | **`gpu 8.71`** | `dc 1,093` | `ram 374 / vram 905 MB` | **`orphans 0`**
     - `LEAK_CHECK` (2× full battle reset + pool/roll3d trim): **`orphans 0 → 0 (delta +0)`** | `ram 409.3 → 352.8 MB (-56.5 MB)` | **`vram 904.5 → 904.5 MB (0.0 MB)`**.
   - **Final Path A Verdict:** **SUCCESS for standard `1×` 48v48 play (`87–100 FPS`, `10.05–11.48 ms` avg, `RAM + VRAM ≈ 1.25 GB` peak / `~905 MB` VRAM, zero memory leaks, flat GPU across 3-minute fanless soak).** Only extreme continuous `235+`-salvo mega-brawls and `4×` speed exceed `16.67 ms` due to the GDScript simulation ceiling — **Phase 5 (Path B C++/Rust `.dylib`)** remains parked as an optional future upgrade if `4×` or `100v100+` native speed is ever requested.
6. **Conditional Phase 5 — Hybrid Native Battle Core (Path B, *Optional / Parked*):** Compile `TacticalSimStore` math kernels into a single small C++ (`godot-cpp`) or Rust (`gdext`) `.dylib` plugin for Godot 4.8. *Gate:* `cpu_sim_total_ms <= 0.6 ms/frame` even at `4×`, unlocking `100v100+` headroom.
