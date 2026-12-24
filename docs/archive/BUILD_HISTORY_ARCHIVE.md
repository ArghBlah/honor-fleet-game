# Honor of the Fleet — Build History & Playtest Checklist Archive (Builds 1–180)

Archived from `PROJECT_NOTES.md` on 2026-12-17 (at Build 195) to keep `PROJECT_NOTES.md` lightweight and current. Recent builds (Build 181 onward) live in `PROJECT_NOTES.md`.

## Build History (Builds 180 down to Consolidated Baseline)

- Build 180 (Ship Graphics Phase 1 — Cached Multi-Layer Faction CAD Renderer + Legacy/CAD Toggle; 2026-12-16; verified via Godot 4.8 `--check-only`, `ScrollContainer` audit, live scene boot, and hygiene checks, not yet confirmed in Godot):
  - **Cached Procedural CAD Renderer (`scripts/ui/ship_cad_renderer.gd` [NEW])**: Pre-bakes and caches 2D `ArrayMesh` geometry per `(faction, hull_tier, lod)` so every ship renders in a single `draw_mesh()` call (preserving 24v24–50v50+ frame rates). Implements 4 Honorverse faction silhouette presets (**Manticore** stepped hammerheads, **Haven** heavy blocky prow/stern, **Andermani** angular swept delta hammerheads, **Silesia/Pirates** utilitarian asymmetric hull), 7 hull tiers (`escort`, `cruiser`, `waller`, `podnought`, `clac`, `lac`, `merchant`), multi-layer detail (dark armored fill, raised spine decks, structural ribs, recessed missile/pod cell grids, turret blisters + chase mounts, bright impeller ring channels), and automatic `<15 px` zoomed-out LOD simplification.
  - **Live Comparison Toggle (`ui/game_settings.gd`, `ui/tactical_hud_ops.gd`, `ui/settings_overlay.gd`, `playtest.gd`)**: Added persisted `ship_cad_enabled` preference (`GameSettings` v10, default `true`), a 1-click **`Ships: CAD` / `Ships: Legacy`** comparison button inside the battle Options bar, a **`High-Detail CAD Ships`** checkbox in Settings, and clean `_draw_ship()` routing in `playtest.gd`.
- Build 179 (Massive Empire-Flavored Character Name Pools & Expanded High Command / Nemesis Rosters; 2026-12-16; verified via Godot 4.8 `--check-only`, live scene boot, and hygiene checks, not yet confirmed in Godot):
  - **Dedicated `CharacterNames` Name-Pool Engine (`scripts/combat/character_names.gd` [NEW])**: Replaced the single 26×24 starter table with 7 distinct Honorverse pools — `manticore` (110 first × 150 last + 8% hyphenated noble surnames), `haven` (110 × 180 Franco-American/Republican names), `andermani` (110 × 160 Prussian/Sino-Germanic fusion), `silesia` (113 × 148 Polish/Czech/Hungarian/Baltic Confederacy names), `pirates` (108 × 165 frontier spacer names + 45 callsigns like `'Iron'` / `'Viper'`), `solarian` (110 × 230 global Old-Earth Solarian League mix), and `neutral` (98 × 1,720 Diaspora/Minor Polity names) — delivering 282,304+ base first×last combinations (before noble hyphenates and pirate callsigns) with zero duplicate entries per list.
  - **Empire-Aware Officer & Battle Naming (`campaign_state.gd`, `strategic/bupers_system.gd`, `strategic/strategic_bridge_ops.gd`, `playtest.gd`)**: Routed officer recruiting, skirmish/campaign ship captains, LAC squadron commanders, reinforcement waves, and KIA acting XOs through `CharacterNames.roll_name()`, while `BuPersSystem` checks existing empire rosters to avoid duplicate names inside the same fleet/reserve.
  - **Expanded High Command & Nemesis Rosters (`strategic/high_command.gd`, `strategic/spotlight_chronicle.gd`)**: Expanded `FSL_ROSTERS` to 6–7 distinct admirals per playable empire (`manticore` 7, `haven` 7, `andermani` 6, `silesia` 6) and added `NEMESIS_POOLS` (4 distinct rival admirals/corsair lords per faction) so every new campaign draws a varied strategic cast.
- Build 178 (Fix `PortraitFrame` Godot 4.8 Parser Error; 2026-12-16; verified via Godot 4.8 `--check-only`, `ScrollContainer` audit, live scene boot, and hygiene checks):
  - **Removed Bare & Self-Referenced `PortraitFrame` Annotations (`ui/portrait_frame.gd`, `strategic/ui/bupers_panel.gd`, `strategic/ui/oni_panel.gd`)**: Replaced `get_script().new() as PortraitFrame` / `.configure(...)` inside `portrait_frame.gd` with `Control` + `.call("configure", ...)` (removing the self-reference to `class_name PortraitFrame`), and switched `fsl_portrait` / `pir_nem_pf` member types from bare `PortraitFrame` to preloaded `PortraitFrameType` so all scripts parse cleanly in Godot 4.8 even if `global_script_class_cache.cfg` is rebuilding.
- Build 177 (Bridge Comms Audio / War-SFX Polish + Full EW/ECM Sensor Fouling & Silent-Running COAST Fix; 2026-12-16; verified via Godot 4.8 `--check-only`, `ScrollContainer` audit, and live scene boot, not yet confirmed in Godot):
  - **Bridge Comms Audio & War-SFX Polish (`scripts/audio/tactical_audio.gd`, `ui/settings_overlay.gd`, `combat/countermissile_ops.gd`, `playtest.gd`)**: Added 4 distinct procedural bridge radio cue profiles by severity (`comms_order`, `comms_combat`, `comms_warning`, `comms_critical`) with deterministic bridge-station pitch tints (`CO`, `ENG`, `DC`, `HELM`, `TAC`, `EWO`) and `.wav`/`.ogg` voice-pack support; sharpened `pd_chatter` and `ew_burst` DSP; wired previously-untriggered live `pd_chatter`, `ecm_hum`, and `cm_intercept` cues into combat; added **EW Burst** and **Radio Alert** buttons to the Settings Audition row.
  - **Full Tactical EW/ECM Sensor Fouling (`combat/missile_types.gd`, `combat/bridge_chatter.gd`, `combat/countermissile_ops.gd`, `playtest.gd`)**: Expanded `sensors_fouled_until` effects to degrade passive sensor reach (`0.65x`), delay auto-CM lock (`+1.0s`), penalize terminal ECM (`-2`) and point-defense fire control (`0.70x` power while still spending full mount cooldown), worsen outgoing missile launches (`+2 MQL`), update CM planner / tactical estimate projections, emit `sensors_fouled` EWO bridge chatter, and render a rotating segmented violet ring + `EW JAM Ns` tag on fouled ships.
  - **Silent-Running / Resume Thrust `COAST` Fix (`playtest.gd`, `ui/ship_card_ops.gd`)**: Preserved `pre_coast_thrust` across Broadside/Coast orders so queued `"Resume thrust"` never records `0.0` speed, cleared formation member coast flags immediately on throttle/thrust changes, locked `thrust_slider` outside `"plan"` phase, and clarified disabled/bridge-check coast messages.
  - **Future Roadmap Ideas (`PROJECT_NOTES.md` Section 6f)**: Recorded the owner's 3 post-Build 176 strategic/AI ideas (automated fleet patrol schedules, right-click "Investigate System" active sweep orders, and pirate/raider backline skirt-past AI).

- Build 176 (4X Fleet Picking/Routing UX + Zoom-to-Cursor & Seamless Galaxy ↔ Orrery Zoom; 2026-12-16; verified via Godot 4.8 `--check-only`, `ScrollContainer` audit, and live scene boot, not yet visually verified in Godot):
  - **Clean Fleet Picking & Unblocked System Right-Clicks (`scripts/strategic/strategic_map_ui.gd`)**: Fanned multiple visible same-side fleets orbiting the same star into distinct radial slots, expanded fleet hitboxes to `24px` with a friendly tie-break bias and live hover ring + nameplate, and upgraded right-click context menus so clicking near a star with an orbiting or arriving fleet puts **`Plot Hyper Route`** and system commands at the top above a separator + fleet commands (instead of hijacking the click with fleet-only options).
  - **Zoom-to-Cursor & Seamless Galaxy ↔ Orrery Transition (`scripts/strategic/strategic_map_ui.gd`, `ui/star_system_view.gd`)**: Anchored mouse-wheel and trackpad pinch zooming to the cursor world coordinate in both Galaxy and Orrery views; added `StarSystemView.draw_orrery_preview()` so zooming in (`1.45x -> 3.55x`) smoothly expands and fades in the live star, planets, stations, sensor buoys, and ships directly on the Galaxy canvas before handing off seamlessly into `StarSystemView` (and smoothly pulls back out when zooming out past the Hyper-Limit).
- Build 175 (Orrery Buoy Repositioning & Multi-Fleet Directional Battle Deployment; 2026-12-16; verified via Godot 4.8 `--check-only`, `ScrollContainer` audit, and live scene boot, not yet visually verified in Godot):
  - **Orrery Existing-Buoy Repositioning (`scripts/strategic/sensor_net_system.gd`, `system_orrery_data.gd`, `ui/star_system_view.gd`)**: Added **`Reposition Buoys (12 Cr/buoy)`** inside any owned Tier 1–3 system's Sensor Constellation panel (including maxed Tier 3 home systems), letting you click existing buoys, preview live reach circles & tethers, queue 1 or more relocations, and dispatch an `MV Buoy Tug` (`5d/buoy`) that updates `sensor_custom_slots` as each buoy arrives.
  - **Multi-Fleet & Off-Axis Directional Battle Deployment (`scripts/strategic/fleet_sync.gd`, `battle_carryover.gd`, `strategic_bridge_ops.gd`)**: Expanded `compute_directional_zones` and battle placement to support both multi-fleet friendly AND multi-fleet hostile arrivals plus single-fleet off-axis flanks (`Flank Port -65°`, `Flank Stbd +65°`, `Deep Flank 180°`), deploying each task force in its own directional sector with preserved formation offsets while nudging carried-over stations/buoys clear of every arrival zone.
- Build 174 (Battle-Map Sensor Satellites & Orbital Infrastructure Carryover; 2026-12-16; verified via Godot 4.8 `--check-only`, `ScrollContainer` audit, and live scene boot, not yet visually verified in Godot):
  - **Pure `BattleCarryover` Module (`scripts/strategic/battle_carryover.gd` [NEW])**: Projects nearby Orrery Sensor Constellation satellites (up to 5 buoys, preserving custom-placed positions, tier-scaled `80`/`94`/`108`-hex tactical sensor reach, and ONI Telemetry Spoof fouling state) plus nearby Shipyards, BuLog Depots, Orbital Defense Stations, Claim Stations, and Wormhole Junctions/Termini onto tactical battle maps relative to the engagement geometry.
  - **Live Orbital Infrastructure Combat Mechanics (`scripts/scenarios/scenario_runtime.gd`, `scripts/playtest.gd`)**: Added distinct vector silhouettes for Shipyards, Depots, Orbital Forts, and Claim Stations; friendly/hostile stations contribute passive sensor holds, and active Orbital Defense Stations provide automated point-defense missile intercepts (`<= 32` hexes, with laser flashes) plus a `-1 MQL` fire-control bonus (`<= 36` hexes) unless fouled by ONI.
  - **Tactical <-> Strategic Satellite Sync (`scripts/combat/sensor_assets_ops.gd`, `scripts/strategic/strategic_bridge_ops.gd`, `scripts/strategic/strategic_state.gd`)**: Spawned carried-over buoys onto the tactical map (supporting `Pulse` orders when not fouled), kept standalone skirmish map satellites isolated from 4X encounters, and synced destroyed system recon buoys back to `sensor_sats_damaged` so they appear in the Star System Orrery for repair tender replacement.
- Build 173 (Wave 5: Final UI Sweep; 2026-12-16; verified via Godot 4.8 `--check-only`, `ScrollContainer` audit, and live scene boot, not yet visually verified in Godot):
  - **Ship Designer & Hit Grid Preview (`scripts/strategic/ui/ship_designer_panel.gd`, `hit_grid_preview.gd`)**: Applied `CicWidgets.make_card_style` glow frames and tinted header strips across all 3 columns, highlighted the active hull frame button, color-coded the Internal Space gauge (green/red), bolded section/component headers and steppers, and upgraded `HitGridPreview` with a vector border and `CicTheme.bold_font()`/`regular_font()` cell codes & legend labels.
  - **Star System Orrery (`scripts/strategic/ui/star_system_view.gd`)**: Added tinted header strips and styled progress bars to the ONI Telemetry Spoof banner and Sensor Constellation panel, mounted a `CicWidgets.LevelPips` tier indicator, bolded active layer toggle buttons and title readouts, and upgraded all `_draw()` map labels to `CicTheme.bold_font()`/`regular_font()`.
  - **Main Menu, Pause Menu & Settings Overlays (`scripts/ui/main_menu_overlay.gd`, `pause_menu_overlay.gd`, `settings_overlay.gd`)**: Added tinted header strips, bold typography, and full 4-palette live reactivity across all menu cards, fixed `MainMenuOverlay` invalid `"accent"` token & `4.7 -> 4.8` engine tag, highlighted `Resume`/`Done` CTAs, and added left-accented cards + amber glow highlight when capturing a hotkey in `SettingsOverlay`.
- Build 172 (Wave 4: Tactical Battle HUD Visual Cohesion; 2026-12-16; verified via Godot 4.8 `--check-only`, `ScrollContainer` audit, and live scene boot, not yet visually verified in Godot):
  - **Tactical Ship Card & Meters (`scripts/ui/ship_card.gd`, `meter.gd`)**: Switched from `ThemeDB.fallback_font` to `CicTheme.regular_font()` / `bold_font()`, added a tinted side-colored header strip across the top `52px` of `ShipCard`, bolded ship names, condition pills, group badges, `STATUS / WEAPONS / CREW` tab labels, and `ShipMeter` hull/magazine/CM bar readouts.
  - **Fleet Roster (`scripts/ui/fleet_roster.gd`)**: Added a tinted `26px` header strip (`FLEET X vs Y`) and rendered fleet headers and compact/full-row ship names with `CicTheme.bold_font()`.
  - **Tactical Header Bar & Bridge Comms (`scripts/ui/tactical_header_bar.gd`, `comms_log_panel.gd`)**: Bumped header phase/MET/force/incoming/pod telemetry to `12px` bold and toggle buttons to `11px` bold; bolded comms net filters/counts/station tags and enlarged the live speaking-officer portrait to `52×65` with station ribbons.
- Build 171 (Wave 3: Strategic Modals & Bureau Drawer Chrome Visual Polish; 2026-12-16; verified via Godot 4.8 `--check-only`, `ScrollContainer` audit, and live scene boot, not yet visually verified in Godot):
  - **Bureau Drawer Terminal Header (`scripts/strategic/ui/bureau_drawer.gd`)**: Upgraded terminal title to `16px` bold and applied `CicThemeType.apply_bold` to live feedback status text and Return-to-Map CTA.
  - **Ship Status Dossier Modal (`scripts/strategic/ui/ship_dossier_modal.gd`)**: Upgraded outer card to `CicWidgetsType.make_card_style` with cyan outer glow, wrapped main modal header in a tinted header strip with bold buttons, and framed `INTERNAL HIT-LOCATION LAYOUT` and `BRIDGE WARDROOM & SHIP'S COMPANY` inside tinted section headers.
  - **Fleet Reorganization, Quick Convoy & Victory Modals (`fleet_org_modal.gd`, `quick_convoy_modal.gd`, `victory_modal.gd`)**: Applied `CicWidgets` glow card frames (`0.24`–`0.28` outer glow), tinted header strips, and bold titles/section labels so all strategic modals match the Build 167–170 Bureau CIC visual language.
- Build 170 (Wave 2: Remaining ONI Tabs Visual Polish & Flush Portraits; 2026-12-16; verified via Godot 4.8 `--check-only`, `ScrollContainer` audit, and live scene boot, not yet visually verified in Godot):
  - **Monthly Intel Dossiers (`scripts/strategic/ui/oni_panel.gd`)**: Upgraded dossier cards with flush full-height `4:5` rival leader portraits (`set_fill_height_aspect` + faction ribbons + hover dossiers), tinted header strips with intent and freshness pills, 5-pill telemetry rows (Systems/Shipyards, Fleets/Ships, Power, Treasury, R&D Focus), and home-front fissure glows.
  - **Covert Ops & Naval Prep Quests (`scripts/strategic/ui/oni_panel.gd`)**: Added tinted section headers to staging, active operations, and after-action report panels; upgraded staged op cards with tinted headers, `% Success` and `% Risk` telemetry pills, live infiltration `ProgressBar`s while executing, and status glows.
  - **Pirate Ops & Black Market (`scripts/strategic/ui/oni_panel.gd`)**: Added Pirate Nemesis `PortraitFrame` + escalation `ProgressBar` (`TIER N` ribbon) to the Syndicate Escalation banner, upgraded Ransom & Rescue cards with flush captured-officer portraits (`HELD` / `RESCUE` ribbons) and glow highlights, and added missile/spares emblem badges to Silesian Black Market lots.
- Build 169 (Wave 1B: BuPers Flush Full-Height Portraits & BuPers / BuShips / BuLog Visual Polish; 2026-12-16; verified via Godot 4.8 `--check-only`, `ScrollContainer` audit, and live scene boot, not yet visually verified in Godot):
  - **BuPers Flush Full-Height Portraits & Card Polish (`scripts/strategic/ui/bupers_panel.gd`)**: Replaced tiny `36×45` / `34×42` / `38×48` officer thumbnails across the `2×3` Ship Wardroom grid, Officer Reserve Pool, and Academy Recruitment Desk with flush full-height `4:5` portraits (`set_fill_height_aspect` + role/status ribbons); relocated Wardroom `Promote` / `Relieve` buttons to a bottom-right footer row so officer titles, summaries, and trait badges span the full width cleanly; enlarged First Space Lord (`72×90`, `FSL` ribbon) and Fleet Admiral (`64×80`, `RADM` ribbon) portraits; upgraded main panels and rare/spotlight officer cards with tinted header strips, soft gold status glows, and bold titles.
  - **BuShips & BuLog Visual Cohesion (`scripts/strategic/ui/buships_panel.gd`, `bulog_panel.gd`)**: Applied `CicWidgets` card surfaces, tinted section header strips, and bold `14px` section headers across Shipyards, Slipway Queue, Drydock Repairs, Empire Stockpiles, Owned Star Systems, Fleet Resupply, Dispatch Convoys, and Active Convoys, plus soft status glows on custom ship classes and active building slipways.
- Build 168 (Global CIC Typography Baseline + Wave 1: BuRes & Budget Visual Overhaul; 2026-12-16; verified via Godot 4.8 `--check-only`, `ScrollContainer` audit, and live scene boot, not yet visually verified in Godot):
  - **Global Root `Theme` Typography (`scripts/ui/cic_theme.gd`)**: Wired `th.default_font = regular_font()` plus `bold_font()` on `Button`/`OptionButton`/`CheckBox`/`TabBar` and `regular_font()`/`bold_font()` on `RichTextLabel` so all strategic and tactical panels inherit crisp antialiased `SystemFont` typography.
  - **BuRes Panel Visual Overhaul (`scripts/strategic/ui/bures_panel.gd`)**: Added framed R&D budget control strip with `CicWidgets` telemetry pills (R&D funding %, Command Span, Stalled alert), rebuilt the 6 naval science disciplines into `2×3` cards with `32×32` icon emblems, tinted header strips, segmented `LevelPips`, visual momentum `ProgressBar` gauges + RP/mo readouts, imminent/mastered outer glows, and a tinted gold Breakthroughs Archive card.
  - **Budget & Ledger Panel Visual Overhaul (`scripts/strategic/ui/budget_panel.gd`)**: Upgraded the top Fiscal Health card with tinted stage header strip, severity glow, and 4 quick-scan `CicWidgets` summary pills (Treasury, Full-Year Net, Runway, Next Budget); added a proportional color-coded Annual Expenditure Breakdown bar + legend above the Budget Statement; upgraded the Fleet Hull Upkeep and Historical Settlements cards with tinted header strips and bold headers.
- Build 167 (AAA Typography, Tinted Header Strips, Soft Status Glows & Flush Full-Height Portraits; 2026-12-16; verified via Godot 4.8 `--check-only`, `ScrollContainer` audit, and live scene boot, not yet visually verified in Godot):
  - **Cached Bold & Regular `SystemFont` Helpers (`scripts/ui/cic_theme.gd`)**: Added cached `bold_font()`, `regular_font()`, and `apply_bold(ctrl)` using cross-platform `SystemFont` weights (`700` / `400`) without external `.ttf` assets.
  - **Flush Full-Height `4:5` Portraits & Bold Ribbons (`scripts/ui/portrait_frame.gd`)**: Added `set_fill_height_aspect(enabled, min_w, max_w)` with loop-safe `NOTIFICATION_RESIZED` aspect locking (`0.8 * height`) and upgraded `set_ribbon()` drawing to `CicTheme.bold_font()`.
  - **Soft Status Glows & Tinted Header Strips (`scripts/ui/cic_widgets.gd`)**: Added `make_card_style()` (deeper `#060C16` surface, optional colored `shadow_size = 6` status glow, crisp left accent bar) and `make_header_strip()`, plus bold typography on `make_stat_pill()` and `LevelPips`.
  - **ONI & Foreign Office AAA Polish (`scripts/strategic/ui/oni_panel.gd`, `diplomacy_panel.gd`)**: Applied flush full-height `4:5` portrait framing across Minor Polities (`2×3`), Rival Empires, and Coalition Blocs (`2×2`), tinted header strips, bold titles/metrics/CTAs, and status outer glows (Quest Ready amber, Allied/Trade green, At War/Crack red, Affordable ONI Upgrade accent).
- Build 166 (Mockup-Fidelity Visual Polish Pass; 2026-12-16; verified via Godot 4.8 `--check-only`, `ScrollContainer` audit, and live scene boot, not yet visually verified in Godot):
  - **Built-In Portrait Status Ribbons & Chunkier `CicWidgets` (`portrait_frame.gd`, `cic_widgets.gd`)**: Added `PortraitFrame.set_ribbon(txt, col)` rendering a crisp `20px` translucent bottom nameplate band inside the `4:5` portrait frame; bumped `CicWidgets` pill contrast/padding, `38×38` emblems, `13px` segmented `LevelPips`, `12px` `MilestoneBar`/`CabinetBar`, and `11px` `RelationsBar`.
  - **ONI `2×2` Directorates 3-Tier Progression Ladders (`oni_panel.gd`)**: Replaced empty vertical space inside each Directorate card with 3 structured tier sub-cards (`LV 1 · ACTIVE`, `NEXT · LV N`, `LV N · LOCKED`) showing cost, exact bonuses, and unlocks alongside `16px` headers and `215×36` Upgrade buttons.
  - **Heroic Foreign Office, Minor Polities & Coalition Blocs (`diplomacy_panel.gd`)**: Enlarged Minor Polity portraits (`96×120 → 132×165`), Rival Empire portraits (`88×110 → 128×160`), and Coalition Bloc portraits (`76×95 → 116×145`) with built-in status ribbons; added recessed ONI Intel Telemetry boxes to Rival cards, Next Threshold hints + `22px` Tug-Bars to Coalition Blocs, richer `#0B111E` hero card surfaces, and `32px` footer action buttons.
- Build 165 (Visual CIC Overhaul Phase 2 — Foreign Office Hero Cards, Cabinet Hemicycle & Bureau Cohesion; 2026-12-16; verified via Godot 4.8 `--check-only`, `ScrollContainer` audit, and live scene boot, not yet visually verified in Godot):
  - **Shared Bar Widgets (`scripts/ui/cic_widgets.gd`)**: Added `RelationsBar` (`-100..+100` diplomatic relations bar with `+10/+15` treaty threshold ticks) and `CabinetBar` (proportional horizontal coalition weight & loyalty-status hemicycle strip).
  - **Foreign Office — Rival Empires & Domestic Coalition Blocs (`scripts/strategic/ui/diplomacy_panel.gd`)**:
    - Rebuilt Rival Empire cards (`3` expanded cards filling the left column cleanly) with `88×110` `4:5` leader portraits (`flag_01`), active-only plain-English treaty pills (`AT WAR`, `TRUCE`, `TRADE`, `NAP`, `SENSORS`), `RelationsBar`, 1-line ONI intelligence scan-line with full hover breakdown, Honorverse mood line / active envoy strip, and fixed `28px` footer buttons.
    - Upgraded Internal Politics header with 3 telemetry pills (`Approval/Budget`, `War Auth`, `Academy`) + `CabinetBar`, and rebuilt the `2×2` Coalition Bloc cards with `76×95` portraits, weight/loyalty badges, doctrine chip boxes, and full-width `◀ Wing [Tug-Bar] Wing ▶` directive rows with live hover shift previews.
  - **Bureau Cohesion Pass (`bupers_panel.gd`, `buships_panel.gd`, `bulog_panel.gd`)**: Added top `CicWidgets` stat pills in BuPers and BuLog (`Crew / Officers / Academy` and `+Cr / +Msl / +Spr /mo`), enlarged the BuPers First Space Lord portrait (`38×48 → 64×80`) with a dedicated gold `Empire-Wide` doctrine pill, and added `LevelPips` slipway occupancy bars to BuShips.
- Build 164 (Visual CIC Overhaul Phase 1 — Shared `CicWidgets` Toolkit, ONI Directorates `2×2` & Minor Polities `2×3` Envoy Cards; 2026-12-16; verified via Godot 4.8 `--check-only`, `ScrollContainer` audit, and live scene boot, not yet visually verified in Godot):
  - **Shared CIC Toolkit & Icons (`scripts/ui/cic_widgets.gd` [NEW], `scripts/strategic/ui/strategic_icons.gd`)**: Added 7 crisp `18×18` procedural icons (`radar_dish`, `spy_mask`, `shield_check`, `lightning_ops`, `star_ally`, `clock_days`, `dock_ring`) and `CicWidgets` (`make_stat_pill` icon+label chips, `make_emblem_badge`, `LevelPips` segmented bar with hover next-level highlight, and `MilestoneBar` `0–100` bar with `50/100` ticks, rival diamond pip, and live hover gain preview).
  - **ONI Directorates `2×2` & Telemetry Strip (`scripts/strategic/ui/oni_panel.gd`)**: Replaced plain top telemetry text with 4 compact `CicWidgets` pills (`Sensors Lv`, `Intel ±%`, `Ops X/Y`, `Treasury Cr`) and rebuilt the 4 Directorate cards (`SIGINT`, `Deep-Cover`, `Counter-Intel`, `Black-Ops`) with a 3-zone vertical layout: emblem + 3-segment `LevelPips` header, Active Pills + `NEXT: LEVEL N` preview box + concise role description, and a fixed-height `32px` footer with unlock pills and hover-previewed Upgrade button.
  - **Minor Polities `2×3` Envoy Cards (`scripts/strategic/ui/diplomacy_panel.gd`)**: Enlarged `PortraitFrame` envoy portraits to `96×120` (`4:5`) with status ribbons and preserved hover dossiers; added status/quest-ready left edge accents, header Patron/Rival readouts, `MilestoneBar`, single-row Next-Milestone icon+label boon pills, compact amber Quest strips with inline `Fulfill`, and fixed-height `28px` footer buttons wired to live `MilestoneBar` hover gain previews.
- Build 163 (No-Scroll CIC Polish Pass — Zero Strategic ScrollContainers; 2026-12-16; verified via Godot 4.8 `--check-only`, `ScrollContainer` audit, and live scene boot, not yet visually verified in Godot):
  - **Reusable `CicPagedList` Widget (`scripts/ui/cic_paged_list.gd`)**: Added mil-spec paged VBox/Grid widget with compact `◀ 1 / N ▶` header pagination, automatic hide when `<= 1` page, and mouse-wheel page flipping.
  - **BuPers, BuShips, Ship Designer & BuLog (`bupers_panel.gd`, `buships_panel.gd`, `ship_designer_panel.gd`, `bulog_panel.gd`)**: Removed all 11 `ScrollContainer`s — converted Ship Wardroom's 6 station billets into a compact 2-column grid (zero scroll, zero paging) and paged Active Warships (`13/pg`), Officer Reserve (`3/pg`), Academy Desk (`3/pg`), BuShips Catalog (`7/pg`), Slipways Queue (`4/pg`), Drydock (`4/pg`), Saved Ship Designs (`6/pg`), BuLog Owned Systems (`5/pg`), Orbiting Resupply (`3/pg`), and Active Convoys (`6/pg`).
  - **Diplomacy, Internal Politics, ONI & Dispatch History (`diplomacy_panel.gd`, `oni_panel.gd`, `dispatch_bubble_bar.gd`)**: Removed all 11 `ScrollContainer`s — split Internal Politics into **`Coalition Blocs (2×2)`** vs. **`Mandates & Petitions`** (with live attention count badge), laid out all 6 Minor Polities in a `2×3` grid and all 4 ONI Directorates in a `2×2` grid, and converted Foreign Dispatches, Empires, Dossiers, Staged Ops, ONI Reports, Ransoms, Black Market, and Dispatch History to `CicPagedList`.
  - **Star Map Docks, Modals & Settings Hotkeys (`strategic_map_ui.gd`, `victory_modal.gd`, `fleet_org_modal.gd`, `settings_overlay.gd`)**: Removed all 7 remaining `ScrollContainer`s — mounted System Infra Telemetry directly without scrolling, converted Fleet Reorg into a `2×6` ship grid (`12/pg`), converted Settings Hotkeys into a `2`-column `CicPagedList` (`10/pg`), and paged Active Task Forces, Fleet OOB, Orbiting Fleets, and Victory/History Ledger.
- Build 162 (Hover Character Dossier Larger Text & Modular `playtest.gd` Cleanup Extraction; 2026-12-16; verified via Godot 4.8 `--check-only` & live scene boot, not yet visually verified in Godot):
  - **Larger, Text-Scaled Hover Dossier Cards (`scripts/ui/portrait_frame.gd`)**: Raised all Hover-Popout Character Dossier tooltip font sizes (Title `14 -> 17`, Subtitle `11 -> 14`, Body/Effects/Battle Record `11 -> 14`, Section Headers & Meta `10 -> 13`, Caption `10 -> 12`) and routed them through `GameSettingsType.scaled_px(...)`, widening the dossier text column (`370 * clampf(sc, 0.95, 1.35)`) so larger text wraps cleanly.
  - **`playtest.gd` 3,006-Line Modular Extraction (`14,957 -> 11,951` lines)**:
    - Created `scripts/ui/tactical_hud_ops.gd` (`1,735` lines): Extracted Tactical HUD construction (`_build_ui`, `_style_*`, `_compartment*`), floating HUD frames setup (`_build_panel_frames`), and responsive 1080p viewport clamping (`_layout_tactical_hud`).
    - Created `scripts/ui/ship_card_ops.gd` (`938` lines): Extracted Selected Ship & Salvo Card payload builders (`_ship_card_data`, `_sidewall_card_data`, `_co_card_data`, `_crew_card_data`, `_boarding_card_data`, `_salvo_card_data`), status text, signature caching, and `_update_status()`.
    - Created `scripts/combat/countermissile_ops.gd` (`553` lines): Extracted Countermissile flight, Auto-CM posture logic, manual incoming-salvo prompts, and AI CM defense response (`_step_cms`, `_auto_cm_respond`, `_launch_cm`, `_ai_respond`, etc.).
    - Wired all 3 host-reference modules cleanly into `scripts/playtest.gd` with thin delegating wrappers while retaining shared host constants (`CMD_ICON_PX`, `CMD_QUEUED_COL`, `CMD_SILENT_COL`, `ALERT_LAMP`, `ROSTER_W`, `AUTO_CM_RANGE`) and frame references.
- Build 161 (Tactical Battle Portraits, Live Bridge Comms Speaker & After-Action Officer Debrief; 2026-12-16; hotfixes `045d7a4` & `3bb863c` pushed, ready for Godot verification):
  - **Tactical Portrait & Battle Record Transfer (`strategic_bridge_ops.gd`, `playtest.gd`)**: Preserves `faction`, `portrait_id`, `scarred`, `is_spotlight`, `battles`, and `battle_record` for Captains, station officers (`TAC`/`EWO`/`ATO`/`HELM`/`ENG`), and Task Force Admirals into SITS tactical battles, with deterministic `PortraitLibrary` fallback in Quick Skirmish / standalone scenarios.
  - **Selected Ship Card CREW Tab Portraits (`ship_card.gd`, `playtest.gd`)**: Adds `44x55` CO portrait + `36x45` Task Force Admiral portrait with live scar/WIA overlays and full `160x200` Hover-Popout Character Dossier Cards on the `CREW` tab (leaving `STATUS` and `WEAPONS` tabs uncluttered).
  - **Live Bridge Comms Speaker Portrait (`comms_log_panel.gd`, `playtest.gd`)**: Adds a `44x55` speaking-officer `PortraitFrame` beside the Bridge Comms ticker that updates live to the latest speaking CO or bridge station officer (`TAC`/`EWO`/`ATO`/`HELM`/`ENG`), supports hover dossiers, and focuses the speaking ship on click.
  - **Post-Battle Command & Officer Honors Debrief (`strategic_bridge_ops.gd`, `playtest.gd`)**: Expands the after-action modal with a centered Command & Officer Portrait Strip (Friendly Admiral, Enemy Commander/Pirate Nemesis, and standout ship Captains with `★ KILLS`, `WIA · SCARRED`, `KIA · LOST`, or `FLAGSHIP CO` badges + hover dossiers) alongside a `COMMAND & OFFICER HONORS / CASUALTIES` summary.
  - **Build 161 Hotfixes (`045d7a4`, `3bb863c`)**: Fixed `PortraitLibraryType.assign_officer_portrait_id(...)` static call name in `playtest.gd` and `strategic_bridge_ops.gd` (`045d7a4`), and fixed `state.neighbors(den_sys)` -> `state.neighbors_of(den_sys)` in `scripts/strategic/pirate_ops.gd` (`compute_rescue_odds`) that crashed ONI Black Market (`3bb863c`).
- Build 160 (Randomized 4X Galaxy Maps, Expanded Frontier & Admiralty Command Span; 2026-12-15; verified in Godot):
  - **New Campaign Galaxy Setup (`main_menu_overlay.gd`, `strategic_bridge_ops.gd`)**: Added a `Canonical (30)` vs. `Randomized` galaxy toggle on the New Campaign briefing card, plus Star Systems presets (`24 / 36 / 50 / 64 / 80`), `-`/`+` fine-adjust (`24..80`, default `50`), and optional numeric Seed input.
  - **Procedural Galaxy Generator & Expanded Frontier (`strategic_state.gd`)**: Persists `galaxy_mode` and `galaxy_target_systems` in saves; places the 4 empire clusters in shuffled quadrants (trimming to 3 core stars on compact `24..29` maps), 6 Minor Polities in neutral pockets, and leaner outer-rim Expanded Frontier stars up to target count with Prim's MST + local cross-links, scaling Manticore Wormhole Junction termini (3–5), secondary wormhole bridges, and scaling pirate packs.
  - **Admiralty Command Span Soft Sprawl (`strategic_state.gd`, `budget_ledger.gd`, `budget_panel.gd`, `bures_system.gd`, `bures_panel.gd`)**: Base Command Span of `7` owned systems; each excess system adds `+8%` BuRes research threshold and `+45 Cr/yr` Imperial Administration overhead (`+65 Cr/yr` beyond `+8` excess), surfaced cleanly in `BudgetPanel` and `BuResPanel` with no extra scrolling.
  - **Active AI Frontier Claiming & Map Camera (`frontier_ops.gd`, `strategic_map_ui.gd`)**: AI empires organically dispatch patrol fleets and build Claim Stations on adjacent unclaimed frontier stars (respecting treasury, spares, debt, and Command Span), completing a Claim Station applies `-3` border friction to adjacent rival empires, and `StrategicMapUI` widens zoom-out to `0.34` with wider initial framing on 41–80 star maps.
- Build 159 (Hover Character Dossier Cards, Per-Officer Battle Records, Live Scar/WIA Overlays & Auto-Scanning Portrait Pools; 2026-12-15; verified in Godot):
  - **Hover-Popout Character Dossier Cards & Live Scar/WIA Overlays (`scripts/ui/portrait_frame.gd`)**: Upgraded `PortraitFrame` with a custom `_make_custom_tooltip()` CIC dossier card displaying a `160x200` expanded portrait alongside rank/grade, alignment, salary, personality/doctrine/perk/drawback, traits, recent Battle Record entries, and Spotlight Ties/Nemeses/Chronicle highlights; added live deterministic Godot visual overlays for `scarred`/`wia` states (facial scar, dermal patch/bandage, or ocular-implant trace + WIA diagnostic framing) and subtle per-officer rim-light tint variation.
  - **Auto-Scanning Drop-In Portrait Folders (`scripts/ui/portrait_library.gd`)**: Upgraded `PortraitLibrary` with `scan_faction_portraits()` and `list_tier_portraits()` so newly added `.webp`/`.png`/`.jpg`/`.jpeg` portraits matching `flag_*`, `line_*`, `wing_*`, or `nemesis_*` in `assets/portraits/<faction>/` are automatically discovered and randomized with zero code edits (while skipping `_scarred` variants for automatic scar lookup).
  - **Per-Officer Battle Records (`scripts/strategic/bupers_system.gd`, `scripts/strategic/strategic_state.gd`)**: Extended `award_post_battle_officer_growth()` and added `record_fleet_admiral_battle()` + `append_battle_record()` to log up to 8 recent combat engagements (`{date, system, ship, outcome, opponent}`) on every participating CO, station officer, and embarked Fleet Admiral across both tactical and auto-resolved battles.
  - **Full Dossier & Portrait Wiring (`scripts/strategic/ui/bupers_panel.gd`, `scripts/strategic/ui/diplomacy_panel.gd`)**: Added `PortraitFrame` widgets to Fleet Admiral cards and BuPers Reserve officer cards, and wired full `set_dossier()` data across First Space Lords, Fleet Admirals, Ship Wardroom officers, Reserve officers, Academy candidates, Domestic Coalition Blocs, and Minor Polities.
- Build 158 (Character Portraits Phase 1 — 3-Layer Portrait Engine, UI Integration & Starter Oil-on-Linen Pack; 2026-12-15; verified in Godot after hotfix `248e857`):
  - **3-Layer Portrait Engine & Widget (`scripts/ui/portrait_library.gd`, `scripts/ui/portrait_frame.gd`)**: Built `PortraitLibrary` (resolves `portrait_id` to `res://assets/portraits/<id>.webp` with `_scarred` injury variant lookup, faction Tier 1 anchor fallback, runtime `Image.load_from_file` resilience, and deterministic officer pool assignment) and reusable `4:5` `PortraitFrame` widget with faction-colored borders, Spotlight/scar badges, and a clean CIC bust silhouette fallback for ungenerated slots.
  - **Simulation & UI Wiring (`bupers_system.gd`, `high_command.gd`, `minor_polities.gd`, `bupers_panel.gd`, `diplomacy_panel.gd`)**: Assigned and backfilled `portrait_id` on BuPers officers/candidates, First Space Lords, and all 6 Minor Polities; wired compact `4:5` `PortraitFrame` widgets into the BuPers First Space Lord banner, ship wardroom rows, candidate cards, Diplomacy Domestic Coalition Bloc cards, and Minor Polity cards (zero scrolling introduced).
  - **Starter Oil-on-Linen WebP Portrait Pack (`assets/portraits/`)**: Generated and installed 8 `320x400` `4:5` chiaroscuro oil-on-linen `.webp` portraits (~25–30 KB each): `manticore/flag_01`, `haven/flag_01`, `andermani/flag_01`, `silesia/flag_01`, plus `civilians/merchants_01`, `civilians/nobility_01`, `civilians/admiralty_01`, and `civilians/parliament_01`.
- Build 157 (Minor Polity Quest Charm Fix, Day-1 Budget Calibration & Organic Cold-War Start; 2026-12-15; not yet run in Godot):
  - **Star-Map Quest Charm Fix (`strategic_map_ui.gd`)**: Fixed `_minor_polity_delivery_quest_info()` reading `q.get("target_amount", 0)` instead of `q.get("need_amt", 50)`, resolving `★ 0 Msl (+35)` / `★ 0 Spr (+35)` labels and restoring accurate green/amber affordability coloring.
  - **Day-1 Naval Appropriation Calibration (`strategic_state.gd`)**: Raised default `annual_budget` across all 4 playable empires (`manticore: 1800`, `haven: 3850`, `andermani: 2350`, `silesia: 1600`) so every empire starts right around breakeven (`~0 Cr/yr` combined full-year net) under Build 156's higher hull, depot, and stockpile upkeep.
  - **Organic Manticore–Haven Cold-War Start (`strategic_state.gd`, `diplomacy_system.gd`)**: Removed the hardcoded Day-1 `manticore <-> haven` war state; both empires now begin at peace with `-35` frosty relations so Haven decides whether to go to war on its own.
- Build 156 (Buildable Timed Naval Depots, Economy & Shipbuilding Rebalance, Stockpile Storage Upkeep, ONI Intel Freshness & Plain-English Bloc Ladders; 2026-12-15; not yet run in Godot):
  - **ONI Intel Freshness & Slipway Sabotage Fix (`oni_system.gd`, `oni_panel.gd`)**: Recorded `updated_day` on generated dossiers and appended `(Fresh · Xd ago)` / `(Aging · Xd ago)` / `(Stale · Xd ago)` to the Home-Front report line; fixed `slipway_sabotage` to delay `ts_sl["build_queue"]` via `days_total += 45.0`.
  - **Buildable Timed Naval Depots (`bulog_system.gd`, `bulog_panel.gd`, `strategic_state.gd`)**: Non-shipyard systems now start at Tier 0 (`No Depot`); building/upgrading Tier 1–3 depots costs `1800/2800/4400 Cr` and `360/520/840 Spares` with `150/180/240d` timed construction (`BuLogSystem.step_days`) and `180/360/540 Cr/yr` upkeep.
  - **Costlier & Longer Shipbuilding (`buships_system.gd`, `ship_designer.gd`)**: Raised catalog and custom-designer ship costs `~1.8x–2.0x`, annual upkeep `~1.5x`, and build times `~1.30x–1.35x` so every hull feels precious; raised AI build reserve floor to `1000 Cr / 220 Spares`.
  - **Economy Squeeze & Stockpile Maintenance (`bulog_system.gd`, `budget_ledger.gd`, `budget_panel.gd`)**: Added annual storage maintenance (`12 Cr / 100 missiles`, `15 Cr / 100 spares`) for all empires, zeroed missile output and cut spares to `55%` on Tier 0 systems, trimmed base `econ_cr` (`0.25 -> 0.19`) and missile yield (`* 0.75`), and displayed Stockpile Storage in the Budget Ledger.
  - **Plain-English Tug-of-War UI (`domestic_factions.gd`, `diplomacy_panel.gd`)**: Added compact functional wing tags (`Spares/Msl`, `Trade Cr`, `Yards/Cr`, `BuRes R&D`, `Yards/Wear`, `R&D/Msl`, `Econ Cr`, `Crew/Msl`), `±35 / ±70 / ±90` threshold ticks on `_LeanTugBar`, and full per-wing ladder tooltips (`wing_ladder_tooltip`).
- Build 155 (Tiered Domestic Bloc Doctrines, Institutional Blind Spots & Annual Policy Directives; 2026-12-15; not yet run in Godot):
  - **Tiered Bloc Doctrines & Institutional Blind Spots (`scripts/strategic/domestic_factions.gd`)**: Added symmetric doctrine ladders for all 4 Domestic Blocs (`merchants`, `nobility`, `admiralty`, `public`): **Pragmatic Consensus** (`-24..+24`, `+4%` loyalty cushion, zero blind spots), **Tier 1** (`±35`, clean specialty bonus), **Tier 2** (`±70`, stronger bonus + mild thematic friction), and **Apex** (`±90–100`, signature Honorverse doctrine capstone + real institutional blind spot so players weigh specialization vs. balance).
  - **Empire-Wide Mechanical Wiring (`bulog_system.gd`, `bures_system.gd`, `bupers_system.gd`, `strategic_state.gd`)**: Routed `DomesticFactions.empire_doctrine_modifiers()` directly into monthly economy/trade/spares/missiles/shipyard output (`BuLog`), research velocity (`BuRes`), academy & volunteer manpower (`BuPers`), and operational hull wear away from friendly ports (`StrategicState`).
  - **Annual Policy Directive Lever & Compact Doctrine UI (`scripts/strategic/ui/diplomacy_panel.gd`)**: Added `issue_policy_directive()` (`360d` shared cooldown, `75 Cr`, `±18` lean shift, `-2%` loyalty friction) wired to compact `◀` / `▶` wing buttons flanking each bloc's tug-of-war bar, plus a single `10pt` color-coded active doctrine summary line per bloc card (zero scrolling).

- Build 154 (Bouncing Dispatch Bubbles for Diplomatic Proposals & Admiralty Mandates; 2026-12-15; not yet run in Godot):
  - **Attention-Grabbing Dispatch Bounce (`scripts/strategic/ui/dispatch_bubble_bar.gd`)**: Incoming empire diplomatic proposals (`DIPLOMATIC DISPATCH`) and new Admiralty Mandates (`NEW ADMIRALTY MANDATE`) now bounce smoothly (~6px hop with subtle highlight pulse) in the top dispatch bar until clicked or dismissed.

- Build 153 (Officer Political Alignments, Slower Trade Lanes, Operational Hull Wear, BuRes Breakthrough Pause/Blink & Quarterly ONI Dossiers; 2026-12-15; confirmed working in Godot):
  - **Officer Political Alignments & Faction Ire (`scripts/strategic/bupers_system.gd`, `scripts/strategic/ui/bupers_panel.gd`)**: COs and Fleet Admirals now carry `[Old Guard]` (Conservative) or `[Modernizer]` alignments (~60% aligned, deterministic fallback for existing saves). Relieving an aligned officer and replacing them with the opposite alignment shifts the **Admiralty Board** and **Nobility / Great Houses** tug-of-war bars (`±8` CO / `±14` Admiral), and repeated opposite-alignment replacements trigger **Faction Ire** (`-5%` to `-8%` loyalty hit + political dispatch).
  - **Slower Trade Lane Promotions (`scripts/strategic/trade_lanes.gd`)**: Raised stage thresholds (`25 / 55 / 85 / 115`, max `120`) and trimmed per-transit gain (`1.8` base, `+0.9` wormhole, `+0.7` trade treaty) so lanes mature over years of sustained commerce rather than promoting too early.
  - **Gradual Operational Component Wear (`scripts/strategic/strategic_state.gd`)**: Active ships away from a friendly port (`-1.5%/mo`) or while empire Spares are at `0` (`-3.0%/mo`) gradually lose hull readiness down to a `55%` floor until returning to a friendly port or receiving Spares, logging a clean `BuLog WEAR` alert once fleet average hull drops below `85%`.
  - **Convoy Ambush System Name (`scripts/strategic/strategic_map_ui.gd`)**: Convoy intercept modal header now displays `CONVOY AMBUSH — <SYSTEM NAME>!`.
  - **BuRes Breakthrough Auto-Pause & Blinking Dispatch (`scripts/strategic/bures_system.gd`, `scripts/strategic/strategic_map_ui.gd`, `scripts/strategic/ui/dispatch_bubble_bar.gd`)**: Research breakthroughs automatically pause the strategic clock and make the breakthrough dispatch bubble blink until clicked or dismissed.
  - **Quarterly ONI Dossiers & Banner Mute Toggle (`scripts/strategic/oni_system.gd`, `scripts/ui/game_settings.gd`, `scripts/strategic/strategic_map_ui.gd`, `scripts/strategic/ui/dispatch_bubble_bar.gd`)**: Switched ONI Dossiers from monthly to quarterly (every 3 months) and added a persistent **Quarterly ONI Dossier Banner** checkbox in the **Alerts** filter popover so players can mute the top-center ONI cue anytime.

- Build 152 (Flashpoint Rank Filter & The Admiralty Chronicle — Slice D: Grounded 3-Act Galactic Events; 2026-12-15; not yet run in Godot):
  - **Flashpoint Rank Filter (`scripts/strategic/flashpoint_ops.gd`)**: Excluded Flag Officers (`ADMIRAL`, `FSL`, or `rank_title` containing `"Admiral"` / `"Space Lord"`) from small-unit detached Flashpoints so Admirals no longer captain Q-ships or destroyer sweeps; prioritizes Spotlight ship COs and light/detached warship COs instead.
  - **The Admiralty Chronicle — Slice D: Grounded 3-Act Galactic Events (`scripts/strategic/galactic_events.gd` [NEW], `spotlight_chronicle.gd`, `strategic_state.gd`, `strategic_map_ui.gd`)**: Implemented 4 rare, grounded 3-Act Honorverse narrative sagas (*The Torch Slave-World Uprising*, *Frontier Refugee Armada*, *Solarian League 'Fact-Finding' Commission*, and *Wormhole Junction Gravity Anomaly*; max 1 active, first eligible around day `120`, `240–320d` cooldown between arcs, `55–85d` between Acts). Surfaces with zero new Bureaus via a slim top-center gold **Galactic Event Cue Banner** (`✦ GALACTIC EVENT (ACT I/II/III)`) and a compact **Galactic Event Decision Modal** with Act progress pips (`● ○ ○`) and explicit Credits/Spares/Missiles/Crew/Domestic Bloc loyalty & lean trade-offs; completed arcs write permanently to the `[GALACTIC CHRONICLE]` section of the shareable **Admiralty Service Chronicle**.

- Build 151 (BuShips Designer No-Scroll Layout & The Admiralty Chronicle — Slice C: Detached Character Flashpoints; 2026-12-15; confirmed working in Godot):
  - **BuShips Ship Designer Center-Column No-Scroll Fix (`scripts/strategic/ui/ship_designer_panel.gd`, `scripts/strategic/ui/hit_grid_preview.gd`)**: Removed the `ScrollContainer` from the center column's component list, tightened component stepper row sizing (`11pt` labels, `24x22` buttons), and reduced the hit-location grid preview below it to `360x145` so all component steppers are visible at once with zero scrolling.
  - **The Admiralty Chronicle — Slice C: Detached Character Flashpoints (`scripts/strategic/flashpoint_ops.gd` [NEW], `spotlight_chronicle.gd`, `strategic_state.gd`, `strategic_bridge_ops.gd`, `strategic_map_ui.gd`, `bupers_panel.gd`)**: Added rare, voluntary small-unit Honorverse Flashpoint adventures (max 1 active, `170–220d` cooldown, first eligible at day `55`, `90d` response window) starring a Spotlight Cast officer (or active CO) in 4 quick 3–5 min scenarios (`Customs Intercept`, `Diplomatic Gauntlet`, `Q-Ship Sting`, `Stealth Extraction`). Surfaces with zero new Bureaus via a clickable pulsing cyan **Flashpoint Charm** (`⚡ <Title> (<N>d)`) above the target star on the Star Map, an inline action button in the Bottom System Dock, and a compact **Flashpoint Briefing Modal** offering **Command Mission (Tactical)**, **Auto-Resolve (~XX%)**, and **Stand Down (Decline)**. Defeats trigger story-hook consequences instead of RNG permadeath: **Capture** (creates a live `PirateOps` ransom/rescue entry), **Scar** (sets `scarred = true` + `[SCARRED]` badge in BuPers Spotlight drawer and chronicle export), or **Political Scandal** (`-6%` domestic bloc loyalty + Old Guard `+8` lean shift).

- Build 150 (All-Bloc Center-Zero Tug-of-War Bars & Mandate Deadline Tooltips; 2026-12-15; confirmed working in Godot):
  - **Center-Zero Internal Pressure Bars for All 4 Blocs (`scripts/strategic/domestic_factions.gd`, `scripts/strategic/ui/diplomacy_panel.gd`)**: Added per-bloc `lean_score` (`-100..+100`) and live center-zero tug-of-war bars to all 4 Domestic Blocs: **Merchant Cartels** (`Protectionist` vs. `Free Trade`), **Nobility / Great Houses** (`Conservative` vs. `Modernizers`), **Admiralty Board** (`Old Guard` vs. `Reformers`), and **Public & Frontier Worlds** (`Doves` vs. `Hawks`), drifting naturally with wars, trade lanes, raids, BuRes progress, and Mandate/Inquiry choices.
  - **Admiralty Mandate Deadline & Lapse Clarity (`scripts/strategic/ui/diplomacy_panel.gd`)**: Added exact remaining days and lapse consequence (`-5%` if accepted and missed vs. `-3%` if ignored) to the `Comply` button mouseover tooltip and active Mandate progress line.

- Build 149 (The Admiralty Chronicle — Slice B + Center-Zero Admiralty Lean Bar & Instant Dispatch Hover; 2026-12-14; not yet run in Godot):
  - **Center-Zero Admiralty Tug-of-War Bar (`scripts/strategic/domestic_factions.gd`, `scripts/strategic/ui/diplomacy_panel.gd`)**: Added numeric `admiralty_lean_score` (`-100` Old Guard .. `0` Balanced .. `+100` Reformers) drifting with BuRes progress and shifting on Mandate/Inquiry choices, rendered as a custom center-zero tug-of-war bar (`◀ Old Guard | 0 | Reformers ▶`) directly inside the Admiralty bloc card while preserving the `0–100%` Loyalty bar on all 4 blocs.
  - **Instant 0ms Dispatch Circle Hover Preview (`scripts/strategic/ui/dispatch_bubble_bar.gd`)**: Replaced Godot's 0.5s native tooltip on circular dispatch bubbles with a zero-delay Milspec hover popover card (`mouse_entered` / `mouse_exited`) appearing immediately below the hovered circle.
  - **The Admiralty Chronicle — Slice B (`scripts/strategic/spotlight_chronicle.gd` [NEW], `strategic_state.gd`, `bupers_system.gd`, `bupers_panel.gd`, `ship_dossier_modal.gd`, `diplomacy_panel.gd`, `victory_modal.gd`, `strategic_bridge_ops.gd`)**: Implemented the capped **Spotlight Cast** (max 8 active: First Space Lord, Admirals, Rare COs, plus ordinary COs promoted via `<30%` hull survival, Rear Admiral promotion, or `ELITE` grade), **3 recurring Enemy/Pirate Nemeses**, **3 relationship ties** (`Patronage`, `Rivalry`, `Mentor / Nemesis`), low-frequency quarterly **WAC Political Inquiries** (max 1 active inside Diplomacy -> Internal Politics with **Back Officer / Formal Hearing / Yield**), ambient **`BRIDGE COMMS`** Nemesis callouts at tactical battle start, inline **Spotlight & Nemesis** drawer in BuPers + CO timeline in Ship Dossier, and a shareable **Admiralty Service Chronicle** (`Copy Chronicle`) rolled into `VictoryModal` Naval History Ledger.

- Build 148 (Zero-Scroll System Dock, Star-Map Quest Charms & Opt-In Dispatch Alert Filters; 2026-12-14; not yet run in Godot):
  - **Zero-Scroll `ADMIRALTY ORDERS` & Clickable Star-Map Quest Charms (`scripts/strategic/strategic_map_ui.gd`)**: Removed the `ScrollContainer` from Column 3 of `bottom_system_panel`, paired `System View` + `BuLog Convoys` and player-owned `Sensor Net` + `BuShips Shipyard` into compact side-by-side rows, and bumped panel height slightly (`198..248px`) so Minor Polity actions and `★ Fulfill:` quest buttons never clip or scroll off-screen. Added clickable floating **Quest Charm** pills (`★ 55 Spr (+35)`) directly above Minor Polity stars on the Galaxy Map (pulsing emerald when affordable, muted amber when short on stock, with hover tooltip) so delivery quests can be fulfilled with a single click on the map.
  - **Opt-In Dispatch Alert Filters & Spam Reduction (`scripts/ui/game_settings.gd`, `scripts/strategic/ui/dispatch_bubble_bar.gd`)**: Split dispatch alerts into 7 persistent opt-in categories (`threat [!]`, `politics [PL]`, `intel [IN]`, `yard [YD]`, `logistics [LG]`, `trade_routine [TR]`, `fleet_moves [MV]`, settings schema `v8`). Routine merchant trade arrivals, monthly BuLog digests, and routine convoy dispatches now route to `trade_routine` (OFF by default; still recorded in `Log (N)`), eliminating the amber `TR` bubble flood. Capped active bubbles at `8` and added a compact **`Alerts (X/7)`** popover with per-category checkboxes and **`Essential Only` / `Balanced` / `All Alerts`** presets that live-filter existing bubbles.

- Build 147 (The Admiralty Chronicle — Slice A: Domestic Factions, Admiralty Mandates & AI Home-Front Cracks; 2026-12-14; not yet run in Godot):
  - **4 Domestic Coalition Blocs (`scripts/strategic/domestic_factions.gd` [NEW], `strategic_state.gd`, `politics_system.gd`, `trade_lanes.gd`)**: Replaced abstract `Gov Approval %` with a weighted blend of **Merchant Cartels**, **Nobility / Great Houses**, **Admiralty Board** (`Old Guard` / `Balanced` / `Reformers`), and **Public & Frontier Worlds** (preserving `portrait_id` rep fields for the upcoming Portrait track). Added **75-day telegraphed crack fuses** (`< 32%` loyalty) and **120-day rally circuit breakers** (`36%` recovery, `15%` floor) to prevent unwinnable political death spirals. Routed battle outcomes, trade lane promotions/raids, petitions, and ONI Parliamentary Pressure through bloc loyalties.
  - **Market-Driven Admiralty Mandates (`domestic_factions.gd`, `scripts/strategic/ui/diplomacy_panel.gd`)**: Added quarterly (~85d) map-triggered mandates (max 2 active, 240d windows driven by raided trade lanes, unclaimed frontier/claim corridors, rival borders, or fleet readiness), always offering **Comply**, **Improvise** (Credits/Spares/ONI), or **Push Back** directly inside the existing Diplomacy & Internal Politics panel (**zero new top-level Bureaus**).
  - **AI Empire Home-Front Cracks (`oni_system.gd`, `scripts/strategic/ui/oni_panel.gd`)**: Exposed rival empire domestic stability (`Cohesive` / `Strained` / `Fractured`) and active bloc cracks inside **ONI Monthly Intel Dossiers** so commerce raiding, defeats, and ONI Parliamentary Pressure visibly fracture rival home fronts too.

- Build 146 (`playtest.gd` Modularization & Cleanup Pass; 2026-12-14; not yet run in Godot):
  - Extracted 6 self-contained systems (`117` functions, `3,069` lines of module code) out of `scripts/playtest.gd` using the Build 80 host-reference `*_ops.gd` pattern (`extends RefCounted`, `var g`, `func _init(host)`), reducing `scripts/playtest.gd` from **`17,786` to `14,816` lines (`-2,970` lines, `-16.7%`)** with no gameplay or UI behavior changes:
    1. `scripts/combat/sensor_assets_ops.gd` (`570` lines, `28` funcs): light-speed signals, recon satellites/probes, and minefields/mine strikes.
    2. `scripts/combat/damage_control_ops.gd` (`283` lines, `9` funcs): C7.1 damage control parties, repair priority, and jury-rigging.
    3. `scripts/ui/deployment_ops.gd` (`559` lines, `20` funcs): ship catalog loading, deployment dialog, and fleet/scenario pickers.
    4. `scripts/strategic/strategic_bridge_ops.gd` (`750` lines, `23` funcs): Main Menu, Pause/Settings overlays, UI text scaling, 4X strategic <-> tactical battle bridge & after-action modal, and scenario launch/reinforcements.
    5. `scripts/ui/wardroom_campaign_ops.gd` (`639` lines, `23` funcs): standalone campaign officer persistence, XP, drydock repairs, and Wardroom transfer/requisition/appointment UI.
    6. `scripts/ui/light_show_ops.gd` (`268` lines, `14` funcs): Geometry-Wars-style defensive sparks, neon rings, and ECM/PD/decoy/CM bursts.
  - Kept 14 minimal 1-line forwarding wrappers in `scripts/playtest.gd` for external callers and `call_deferred(...)` hooks (`_add_light_signal`, `_load_ship_catalog`, `_catalog_index`, `_refresh_scenario_picker`, `_start_scenario_battle`, `_spawn_scenario_reinforcement`, `_apply_ui_text_scale`, `_open_main_menu`, `_xp`, `_refresh_wardroom`, `_campaign_after_battle`, `_fx_burst`, `_fx_ring`, `_fx_centre`).
  - Statically verified tabs-only indentation, LF line endings, zero Variant `:=` inference issues on `g.` expressions, and zero broken internal/external references.

- Build 145 (CLAC Carriers & Customizable Multi-Crew LAC Squadrons + Quick Tactical Test Scenario; 2026-12-14; not yet run in Godot):
  - **CLAC & Multi-Crew LAC Hulls (`data/rmn/minotaur_clac_pilot.json`, `basic_lac_pilot.json`, `shrike_lac_pilot.json`, `ferret_lac_pilot.json`, `katana_lac_pilot.json`)**: Added the *Minotaur*-class CLAC (`6` hangar bays, launch rate `3`/turn, `160` control links, Apollo FTL fire-control, spine `"bay"` hit-grid cells) and 4 six-craft multi-crew LAC squadrons (*Patrol LAC* at Lv 0 for merchant defense/customs; *Shrike* graser assault, *Ferret* missile boat, and *Katana* PD/ECM escort unlocked with CLACs).
  - **4X Tech Tree, Ship Designer & Wing Logistics (`bures_system.gd`, `ship_designer.gd`, `ship_designer_panel.gd`, `buships_system.gd`, `bulog_system.gd`, `strategic_state.gd`, `ship_dossier_modal.gd`, `hit_grid_preview.gd`)**: Split tech progression (`basic_lac` & basic custom LACs at Lv 0; CLACs & advanced graser/carrier LACs at BuRes `Propulsion Lv 3 + Logistics Lv 2`); added customizable `lac` & `clac` frames with bay/launch-rate steppers and emerald `BY` hit-grid cells; added empire `lac_pool`, docked CLAC wing replenishment, `lac_wings` battle persistence, and interactive Embark/Disembark Wing Roster in `ShipDossierModal`.
  - **Tactical CLAC/LAC Ops & Quick Scenario (`scripts/combat/lac_ops.gd`, `playtest.gd`, `damage_resolver.gd`, `fire_control_links.gd`, `ship_silhouette.gd`, `ship_card.gd`, `scenario_data.gd`)**: Added `LacOps` for carrier launch/6-hex recovery & rearming, 6-craft squadron attrition pips, carrier-loss orphaning, AI carrier launches, hangar `"bay"` damage, LAC link-capacity scaling with `craft_alive`, custom CLAC/LAC silhouettes, `ShipCard` `LAC BAYS` / `LAC SQN` bars, and Quick Tactical scenario **"The Minotaur's Wing (CLAC & LAC Ops)"**.

- Build 144 (Apollo FTL Fire-Control & Escort/Fleet Missile Control Links; 2026-12-14; not yet run in Godot):
  - **Pure Logic Module (`scripts/combat/fire_control_links.gd`)**: Added `FireControlLinks` modeling per-ship missile control-link capacity (`12`–`160` base links by hull class, modified by TAC officer grade and fire-control damage), escort/formation link pooling (`45 hx` standard / `140 hx` with Apollo), over-budget saturation MQL penalties (`+1..+3`), and Apollo FTL Grav-Relay bonuses (`+75%` link capacity, `-1/-2/-3` MQL at `<60` / `60–139` / `140+` hexes, and `24 s` linked-salvo coordination window).
  - **4X Research Unlock (`scripts/strategic/bures_system.gd`)**: Added `apollo_unlocked(emp)` (`Sensors Lv 4 + Missiles Lv 3`) passed via `tactical_mods(emp)["apollo"]`; also auto-enabled on late-war RMN Podnoughts (`Medusa SD(P)`) in standalone skirmishes.
  - **Tactical HUD & Integration (`scripts/playtest.gd`, `scripts/ui/ship_card.gd`)**: Applied Apollo & control-link MQL modifiers in `_launch_mql`, extended `LINK_MAX_COORD_S` to `24 s` when Apollo is active, and added `APOLLO FTL` + live `LINKS own (used/cap)` chips with tooltips on `ShipCard`.

- Build 143 (ONI Institutional Capability Upgrades & Expanded Covert Operations; 2026-12-14; not yet run in Godot):
  - **4 Upgradeable ONI Directorates (`oni_system.gd`, `oni_panel.gd`)**: Added Levels 0–3 upgrades persisted in `state.oni["capabilities"]` with a dedicated **Directorates & Upgrades** tab in `OniPanel`: **SIGINT & FTL Recon Nets** (`-4%` dossier error/lv down to `+/-3%`, `+20%` intercept duration/lv), **Deep-Cover Station Chiefs** (`+5%` success/lv, `+1` concurrent op slot at Lv 1 & `+2` at Lv 3, unlocks False-Flag Lure), **Counter-Intelligence Directorate** (`-6%` risk/lv, `-25%` retaliation & diplomatic blowback/lv), and **Black-Ops & Covert Action Directorate** (`+6%` black-ops/sabotage success/lv, unlocks Slipway Sabotage & Parliamentary Pressure).
  - **3 New High-Stakes Covert Operations (`oni_system.gd`)**: Added **Shipyard Slipway Sabotage** (delays active enemy builds `+45d` & `-50%` yard throughput for 6 mo), **False-Flag Diplomatic Lure** (`-18` relations between target empire and other rival powers), and **Parliamentary & Media Pressure** (`-12%` enemy Gov Approval, `+5%` player Gov Approval).

- Build 142 (4X Strategic Depth Pack; 2026-12-14; not yet run in Godot):
  - **Off-Axis / Alternate-Angle System Entry Vectors (`in_system_movement.gd`, `strategic_state.gd`, `strategic_map_ui.gd`)**: Fleets can now select `Direct (1.0x)`, `Flank Port -65° (1.35x)`, `Flank Stbd +65° (1.35x)`, or `Deep Flank 180° (1.70x)` in the Fleet Inspector; off-axis arrivals take proportionally longer on the final hyper-lane leg and emerge on the chosen flank of the target system's Hyper-Limit.
  - **Variable Fleet Transit Speeds (`in_system_movement.gd`, `strategic_state.gd`, `strategic_map_ui.gd`)**: Task-force hyper-lane and in-system speeds now scale by the slowest hull class in the fleet (`DD/FF 1.22x`, `CL 1.15x`, `CA 1.08x`, `BC 1.05x`, `BB 0.95x`, `SD/SD(P) 0.84x–0.85x`, `Freighter 0.78x`, plus `-15%` if any ship has impeller damage), displayed in the Fleet Inspector.
  - **Manpower Cap, War Weariness & Retirement Attrition (`bupers_system.gd`)**: Added population/shipyard-scaled manpower ceiling (`manpower_status()`), monthly war-weariness drift (rises during major wars, recovers in peace), modest monthly veteran retirement attrition, and capped volunteer/academy enlistment.
  - **Depot-Tier Missile & Spares Storage Caps (`bulog_system.gd`, `strategic_state.gd`)**: Added `storage_caps()` scaling empire missile & spares vaults by owned systems and BuLog Depot Tiers (`Tier 1–3`), halting excess monthly stockpiling at cap with a monthly report notice.
  - **Ad-Hoc Convoy Charter Fee (`logistics_convoys.gd`)**: Manual inter-system player supply convoys now cost a `45 Cr` charter fee (waived for in-system orbital transfers and automated post-battle BuLog resupply couriers).

- Build 141 (Tactical UI Fixes, Remappable Hotkeys, Titanic Perf Pass, Orrery Transit Fix & QoL Pack; 2026-12-14; not yet run in Godot):
  - **Tactical UI & Input Fixes (`ship_card.gd`, `fleet_roster.gd`, `comms_log_panel.gd`, `playtest.gd`, `tactical_header_bar.gd`)**: Added Medusa pod magazine/roll-rate display to `ShipCard` `STATUS`; added hull class tags (`SD(P)`, `BB`, `BC`, etc.) to `FleetRoster`; fixed mouse-wheel scrolling in `CommsLogPanel`; fixed mixed-missile fleet launch queueing when switching warhead types mid-cycle; clamped bottom incoming-salvo strip so wide salvo lists can never push Commit/Controls offscreen.
  - **Remappable Hotkeys with Full NUMPAD Support (`hotkey_config.gd`, `game_settings.gd`, `settings_overlay.gd`, `playtest.gd`, `strategic_map_ui.gd`)**: Added a dedicated **Hotkeys** tab in Settings (accessible via `ESC` / Menu) listing all tactical & strategic bindings with click-to-remap support for every key including NUMPAD keys and Reset Defaults.
  - **Titanic Battle Bugfix & Performance Pass (`playtest.gd`, `pod_ops.gd`, `contact_manager.gd`)**: Guarded empty missile targets and empty `light_signals[-1]`; batched `_queue_add` / `_on_launch` UI refreshes; hoisted `SpatialGrid` rebuilds to the top of `_step(dt)`; throttled `_update_contacts` to 5 Hz with hoisted watcher multipliers and 60 s sighting pruning; added O(1) dead-salvo early exit; skipped `salvo-*` entries in replay snapshots; converted `debris_pieces`, `cms`, `active_pods`, and `pod_launch_streaks` pruning to in-place compaction.
  - **Orrery Fleet Transit Fix (`scripts/strategic/system_orrery_data.gd`)**: Gated in-transit fleet/convoy/civilian visibility so departing traffic only appears in the origin system (`frac <= 0.22` hyper-lane / `< 0.50` wormhole) and arriving traffic only emerges in the destination system near arrival (`frac >= 0.85` hyper-lane / `>= 0.50` wormhole), preventing newly dispatched fleets from appearing prematurely in the target system's Orrery.
  - **QoL Pack (`strategic_state.gd`, `conquest_system.gd`, `pause_menu_overlay.gd`, `victory_modal.gd`, `game_settings.gd`, `playtest.gd`)**:
    - *Pre-Battle Auto-Save Checkpoint:* Automatically saves `user://strategic_campaign_prebattle.json` right before launching any 4X tactical battle, with a `Load Pre-Battle Checkpoint` button in `PauseMenuOverlay`.
    - *1-Click Tactical Formation Presets:* Built-in presets (`Wall of Battle`, `Tight Escort Screen`, `Assault Wedge`, `Breakthrough Column`) plus `+ Save Current as Preset` persisted in `GameSettings` (v7), exposed via `Presets ▾` in both tactical `form_box` and pre-battle `place_row`.
    - *Campaign Naval History Ledger:* Chronological war log (`naval_history`) recording battles, casualties, prizes, system conquests/losses, and Top Distinguished Officers & Admirals in a new `Naval History Ledger` tab inside `VictoryModal`.

- Build 140 (Titanic Fleet Fights — 24v24 to 48v48+ Wall of Battle Scale; 2026-12-13; not yet run in Godot):
  - **48-Ship Cap & Multi-Rank Wall of Battle (`scripts/playtest.gd`, `scripts/strategic/fleet_ops.gd`, `scripts/strategic/buships_system.gd`, `scripts/strategic/ui/fleet_org_modal.gd`)**: Lifted `MAX_SHIPS_PER_SIDE` and `MAX_FLEET_SHIPS` from `12` to `48` (including strategic battle assembly and shipyard auto-join). Fleets with `> 10` ships automatically deploy in staggered multi-rank Honorverse Walls of Battle (`10` ships per rank, `16` hexes between ranks), and the deployment screen now includes 1-click `Fill 12`, `Fill 24`, and `Fill All (48)` buttons.
  - **2D Spatial Hash Grid (`scripts/combat/spatial_grid.gd`)**: New `SpatialGrid` (`cell_size = 24.0` hexes) rebuilt once per tick in `_step_missiles()` for friendly and hostile fleets, accelerating `_screen_passing_salvo()` PD screening and `_nearest_living_friendly()` proximity lookups from O(N²) to O(1)-amortized.
  - **GPU `MultiMeshInstance2D` Glow Layer & Crowded-Map LOD (`scripts/ui/titanic_multimesh_layer.gd`, `scripts/playtest.gd`)**: New `TitanicMultiMeshLayer` uses two `MultiMeshInstance2D` buffers with a custom additive soft-radial `CanvasItem` shader to batch all ship impeller wedge glows and powered missile salvo halos into 2 GPU draw calls. Added crowded-map label LOD (`fleet.size() >= 20` and `px < 4.5`) so zoomed-out Titanic battles only show labels for selected, hovered, launch-group, and flagship hulls.
  - **Showcase Scenario (`scripts/scenarios/scenario_data.gd`)**: Added built-in **Titanic Wall of Battle (24v24)** scenario pitting 24 RMN warships (4 Medusa SD(P)s, 4 Reliant SDs, 4 Star Knight BCs, 6 Crusader CAs, 4 Courageous CLs, 2 Falcon DDs) against 24 Havenite warships at 220 hexes.
- Build 139 (Heavy-Investment System Claiming & Colony Convoys; 2026-12-13; not yet run in Godot):
  - **Heavy-Investment Claiming (`scripts/strategic/frontier_ops.gd`)**: Raised Claim Space Station cost to `2400 Cr`, `480 Spares`, and `360d` base build time. Active guarded claim projects dispatch a physical **Colony Convoy** every `22` days from the nearest owned hub/capital to the frontier site.
  - **Physical Colony Convoys & Escort Stakes (`scripts/strategic/civilian_traffic.gd`, `scripts/strategic/pirate_ops.gd`)**: Added `kind = "colony"` civilian vessels (`COLONY_SPEED_MULT = 0.42`). Safe arrivals accelerate claim construction by `+24d` and mature trade lanes along the corridor; raided colony convoys delay construction by `-18d`, cost `-2%` Gov Approval, and feed `+45 spares` & `+60 missiles` into the Silesian Black Market (or grant `+85 Cr / +25 Spares` when the player raids an enemy colony convoy). Smart pirate AI now weights colony convoys (`+42`) and active claim sites (`+25`) heavily.
  - **Star Map Visuals (`scripts/strategic/strategic_map_ui.gd`)**: Rendered Colony Convoys with bright emerald-gold ringed diamond markers.
- Build 138 (High Command & First Space Lord + Physical Admiral Flagship Embarkation; 2026-12-13; not yet run in Godot):
  - **Government-Appointed First Space Lord (`scripts/strategic/high_command.gd`)**: Every playable empire receives an authentic Honorverse-styled naval chief (e.g. *First Space Lord* Sir Thomas Caparelli / Earl of White Haven / Lady Patricia Givens / Sir Edward Janacek for Manticore; *Chief of Naval Operations* Thomas Theisman / Esther McQueen / Amos Parnell for Haven; *Grossadmiral* Chien-Lu Anderman for Andermani) appointed by Parliament/Government rather than the player. Applies empire-wide `power_mult`, `transit_mult`, and `yard_mult` across every fleet and shipyard, with 36–48 month term rotations and low-approval (`< 36%`) parliamentary no-confidence reshuffles (where low approval risks political appointees like Janacek). Persisted in `to_dict()` / `from_dict()`.
  - **Physical Admiral Flagship Embarkation (`high_command.gd`, `strategic_state.gd`, `bupers_panel.gd`)**: Fleet Admirals physically embark aboard a designated **Flagship** (`flt["flagship_uid"]`, auto-selecting the heaviest active ship or changeable anytime in BuPers without replacing the ship's Captain). If that flagship is destroyed in tactical combat or auto-resolve, the Admiral faces a real casualty roll (`45%` KIA / `55%` WIA for normal admirals; `20%` KIA / `80%` WIA for rare characters) with Government Approval impact.
  - **BuPers UI (`scripts/strategic/ui/bupers_panel.gd`)**: Added gold-trimmed **First Space Lord** High Command banner and an **Embarked Flagship** selector dropdown on the Flag Officer card.
- Build 137 (Orbital Station/Depot Docking for Resupply & Repair + Neutral-System Commercial Supply Markup; 2026-12-13; not yet run in Godot):
  - **Orbital Docking & Auto-Routing (`scripts/strategic/in_system_movement.gd`)**: Added `DOCK_ORBIT_RADIUS = 36.0`, `fleet_docked_station()`, `pick_best_service_station()`, `fleet_needs_repair()`, and `fleet_needs_supplies()`. Starting friendly fleets spawn docked at their home station; on hyper-arrival in any non-hostile system, fleets automatically burn to the station best equipped for their needs (`shipyard` priority if damaged, `depot` priority if only low on ordnance; hostile systems hold at arrival edge).
  - **Station-Gated Repairs & Resupply (`scripts/strategic/buships_system.gd`, `scripts/strategic/bulog_system.gd`, `scripts/strategic/strategic_state.gd`)**: Daily drydock repairs (`BuShipsSystem`), manual rearming (`BuLogSystem.resupply_fleet_now`), and monthly field repairs/rearming now all require orbiting a station/depot via `state.is_fleet_docked_at_station(flt)`.
  - **Neutral-System Rules & Player Markup Prompt (`scripts/strategic/bulog_system.gd`, `scripts/strategic/strategic_map_ui.gd`)**: Neutral ports prohibit free naval supplies while permitting self-repair (`+5%/mo` using spares or `+3%/mo` organic). When a player fleet needing ordnance docks at a neutral station, a CIC confirmation modal pauses the clock and offers to buy replenishment at a `+65%` commercial markup (`BuLogSystem.purchase_neutral_supplies`) or decline for self-repair only.
- Build 136 (Smarter Pirates, Officer Ransoms, ONI Rescue Ops & Escalating Black Market + 4X Input/FoW Fixes; 2026-12-13; not yet run in Godot):
  - **PirateOps Simulation (`scripts/strategic/pirate_ops.gd`)**:
	- **Smart Pirate Target Scoring (`pick_pirate_target`)**: Preserves Q-ship lures while scoring adjacent systems for unescorted `PAX` shuttles (`+48`), supply convoys (`+34`), Stage 2+ trade hubs (`+12 × stage`), weakly defended depots/blockade targets (`+20..+28`), and avoiding fortified shipyards or superior naval garrisons (`-35..-45`).
	- **Officer Capture, ONI Ransoms & 14-Day Rescue Ops**: Pirate ambushes on player `PAX` officer/admiral shuttles capture the officer and issue a 60-day ONI ransom communiqué. Players can **Pay Ransom** (safe release, `+10` pirate escalation) or **Launch ONI/Navy Rescue** (`90 Cr`, `14 days`, base `58%` odds boosted by `+18%` with a fleet at the holding den / `+8%` adjacent + BuRes sensor tech; success frees the officer with `+2%` Gov Approval and `-6` escalation; failure risks WIA/KIA and approval loss).
	- **Escalating 4-Tier Black Market**: Booty seized by pirates from raided depots (`frontier_ops.gd`) and plundered convoys (`logistics_convoys.gd`) appears as discounted Black Market lots. Buying lots (or paying ransoms) raises `escalation_score` (`0..100`) across 4 tiers (`Ragtag Corsairs` -> `Funded Privateers` -> `Syndicate Heavy Raiders` -> `Silesian Dreadnought Cartel`), upgrading newly spawned pirate packs to heavier hulls (`wroclaw`, `telmach` CA, `jarmon` BC), specialty missiles (`extended`/`ew`/`stealth`), and `veteran`/`crack` crews.
  - **ONI Panel 3rd Tab (`scripts/strategic/ui/oni_panel.gd`)**: Added **Pirate Ops & Black Market** tab (with live pending ransom count badge) displaying Syndicate Escalation status, interactive Ransom/Rescue cards, and Black Market lots.
  - **4X UX & FoW Fixes (`scripts/strategic/strategic_map_ui.gd`)**: Single-press Spacebar pause/unpause restoring previous speed, arrow keys locked strictly to camera panning (no UI button focus bouncing), and System Inspector `FLEETS IN ORBIT` filtered through `FogOfWarType`.
- Build 135 (Living Civilian Trade Lanes — 5-Stage Maturation, Hard Visual Cap & Mutual Empire Benefits; 2026-12-13; not yet run in Godot):
  - **5-Stage Trade Lane System (`scripts/strategic/trade_lanes.gd`)**: Tracks a `0..100` richness score per hyper-lane/wormhole link across 5 discrete stages (`S0` Frontier Trail `0–14.9`, `S1` Local Route `15–34.9`, `S2` Regional Corridor `35–59.9`, `S3` Bustling Arterial `60–84.9`, `S4` Imperial Lifeline `85–100`) with a **hard visual cap** at `3.0px` core / `5.8px` glow (`0.18` alpha) so lanes never clutter the map.
  - **Mutual Empire Benefits (`scripts/strategic/trade_lanes.gd`, `scripts/strategic/bulog_system.gd`, `scripts/strategic/civilian_traffic.gd`)**: Every active Stage 1–4 lane pays **both** endpoint empires monthly Credits (`+6` to `+38 Cr/mo`), Spares (`+2` to `+14/mo`), trader customs bonuses (`+5%` to `+22%`), Government Approval (`+0.15%` to `+0.25%/mo` at Stages 3–4, capped at `+1.0%/mo` empire-wide), and Minor Polity Influence (`+0.5 * stage/mo` when linking an empire to an independent minor polity).
  - **Living Dynamics & Pirate AI (`scripts/strategic/civilian_traffic.gd`, `scripts/strategic/strategic_state.gd`)**: Safe trader transits grow lanes (`+3.5`, plus `+2.0` for wormhole/hub links and `+1.5` under a Trade Pact); pirate raids hit connected lanes (`-10.0`); war (`-8.0/mo`), blockades (`-6.0/mo`), and disuse (`-1.2/mo`) decay lanes; pirate raiders now weight Stage 2+ trade hubs higher. Full `to_dict()` / `from_dict()` persistence with `sanitize_dict()`.
  - **Strategic Map Rendering & System Inspector (`scripts/strategic/strategic_map_ui.gd`)**: Batched per-stage hyper-lane rendering with stage-scaled emerald-gold traffic pulses, subtle emerald halo on rich Stage 2+ wormhole links, and a `Trade Lanes:` summary line in the System Inspector.
- Build 134 (Tactical Bottom Command Console UX Overhaul, Working `[R] ARCS`, Honorverse Transport Models & Objectives HUD Fix; 2026-12-13; not yet run in Godot):
  - **Centered 3-Tier Flag Bridge Bottom Console (`scripts/playtest.gd`)**: Consolidated the 6 ragged left-aligned rows into a compact, symmetric, centered 3-tier CIC Command Console with zero right-side dead space:
	- **Tier 1**: Centered `WEAPONS` + `SENSORS` strip.
	- **Tier 2**: Centered `Thrust` + `Maneuver` + `Orders` + compact dynamic `GROUPS` (auto-hides unused groups beyond `max_used + 1`, min 3 slots, and hides `L` lead buttons on empty/single-ship groups) + tucked `Replay [Cycle ▼]` button. Full `replay_section_panel` stays hidden unless actively reviewing a replay.
	- **Tier 3**: Unified bottom-center WEGO Execution Deck flanking `TimelineStrip` with `[Resume]` + prominent `[Commit 10 s]` on the left and `[0.5x][1x][2x][4x][8x]` + `[Auto 1x]` + `[⚑]` on the right.
  - **Working `[R] ARCS` Toggle & Tactical Firing Arc Envelopes (`scripts/playtest.gd`)**: Fixed `[R] ARCS` (header button and `R` key) to toggle `arcs_pinned` and override `map_overlay` firing-arc/range-ring layers in every view preset (including `[V] FULL`), and upgraded `_draw_arcs()` from a tiny 36px circle to clearly legible tactical firing arc envelopes (`BOW`, `STERN`, `PORT`, `STBD` for missile tubes + beams) with shaded wedges, boundary radials, and sector labels.
  - **Honorverse Transport / Merchant Freighter Models (`scripts/ui/ship_silhouette.gd`, `scripts/scenarios/scenario_runtime.gd`)**: Added `ShipSilhouetteType.transport_outline()` and `transport_cargo_ribs()` (wide segmented cargo bay hull, command prow, engine waist, flared impeller stern, bow navigation light, and subtle VIP escort ring) replacing the plain yellow diamonds on VIP and neutral/suspicious transports in scenarios like *The Silesian Escort Gauntlet*.
  - **Objectives HUD & Compact Comms Startup (`scripts/scenarios/scenario_runtime.gd`, `scripts/playtest.gd`)**: Positioned `draw_objectives_hud()` dynamically below `FLEET` (`roster_frame`) with `CicTheme` Milspec styling so it is never obscured behind the fleet roster, and enforced compact `104px` 3-line ticker height for `BRIDGE COMMS` on startup.
- Build 133 (UI Overhaul Phase 5 Completion — Tactical Battle Map Flag Bridge Plot Tank & Repo Cleanup; 2026-12-13; confirmed in Godot):
  - **Docked Bottom-Center WEGO Time Meter (`scripts/ui/timeline_strip.gd`, `scripts/playtest.gd`)**: Moved `TimelineStrip` (`EARLY / MIDDLE / LATE`) from top-center to docked bottom-center directly beneath the contextual Command Rail inside `cmd_panel`. Upgraded to `CicTheme` + Milspec corner ticks, and kept it visible during `exec` so the playhead sweeps live across the 10-second cycle.
  - **Unified 30px Top Tactical Header (`scripts/ui/tactical_header_bar.gd`)**: New `TacticalHeaderBar` matching the 4X strategic ribbon — displays phase & cycle badge, `MET MM:SS.s` clock, force tally (`RMN vs PRN`), live incoming salvo & armed cold pod badges, and clickable `[V]` View preset, `[R] ARCS` persistent arc toggle, `[H] CLEAR` toggle, and `☰ MENU` button.
  - **Floating Top-Center Target Telemetry Pill (`scripts/ui/readout_strip.gd`)**: Relocated `estimate_strip` directly below the 30px header with centered `CicTheme` Milspec tiles (auto-hiding when no target estimate is active).
  - **Bottom-Left 3-Line Fade Bridge Comms Ticker (`scripts/ui/comms_log_panel.gd`)**: Starts compact at 3 fading lines (`▲ Log` expands to full `All / Alerts / Clear` scrollable history and resizes `comms_frame` smoothly).
  - **Unified `SalvoCard` (`scripts/ui/salvo_card.gd`)**: Wired to `CicTheme` palettes + Milspec corner ticks matching `ShipCard`, and wired live `palette_changed` re-theming across all tactical widgets.
  - **Repo Cleanup**: Removed obsolete copied Antigravity discussion folders (`2f8020f1-*`, `48b751a5-*`, `fc9c4107-*`) and `.DS_Store`.
- Build 132 (Hold LMB+RMB Camera Pan Fix & UI Overhaul Phase 4 — Tactical Battle Map CIC Re-Do; 2026-12-13; confirmed working in Godot):
  - **Hold BOTH Mouse Buttons (`LMB + RMB`) Camera Pan Fix** (`scripts/playtest.gd`, `scripts/strategic/ui/star_system_view.gd`, `scripts/strategic/strategic_map_ui.gd`):
	- Replaced Build 130's hold-RMB camera pan with **hold BOTH Left + Right mouse buttons (`LMB + RMB`) + drag** across Tactical Battles, Star System Orrery, and the 4X Galaxy Map (while keeping Arrow/WASD and Middle-mouse drag intact).
    - Restored **hold-RMB + drag** on the Tactical Battle Map so players can once again order selected ship(s) to move to a point and face the dragged direction without camera panning interfering.
  - **UI Overhaul Phase 4 — Tactical Battle Map CIC Re-Do** (`scripts/ui/ship_card.gd`, `scripts/ui/fleet_roster.gd`, `scripts/ui/floating_panel.gd`, `scripts/playtest.gd`):
    - Upgraded `FloatingPanel` and `FleetRoster` to live `CicTheme` palette tokens with Milspec corner brackets `[ ]` and `refresh_cic_theme()` wired into `_on_ui_palette_changed()`.
    - Added a collapsible left-edge **Fleet Roster drawer toggle** (`◀` / `▶`) next to `roster_frame`.
    - Replaced the execution speed dropdown with instant 1-click CIC speed toggle buttons (**`0.5x | 1x | 2x | 4x | 8x`**, adding `0.5x` slow-mo and `speed_label()` formatting alongside `[` / `]` hotkeys and `Auto 1x`).
    - Rebuilt `ShipCard` into a **Tabbed CIC Ship Card** (`STATUS` | `WEAPONS` | `CREW`) featuring a live top-down Hammerhead **Wedge & Sidewall Tactical Schematic** (color-coded Port/Starboard sidewall arcs, Bow/Stern armor, Bubble sidewall arc, and glowing active Wedge presentation / rolling indicator, strictly respecting enemy identification fog-of-war).
  - Bumped `BUILD_LABEL` to `132` and added `_test_build_132_tactical_cic_and_camera()` in `scripts/tests/headless_tests.gd`.

- Build 131 (Universal Surrender Beacon, Hardened Station Capture & Physical Interceptable Post-Battle Resupply Couriers; 2026-12-13; not yet run in Godot):
  - **Universal Surrender Beacon** (`scripts/combat/strike_ops.gd`, `scripts/playtest.gd`):
	- Replaced Build 77's two-hop flagship `strike_notices` relay with a direct one-hop light-speed `SURRENDER` beacon from the striking ship straight to every in-flight missile salvo homing on it (`beacon_lag_seconds`, `resolve_beacon_action`).
	- On receipt, salvos retarget onto remaining non-struck hostiles; if no valid hostile target remains, salvos safely **self-destruct** (`SELF-DESTRUCT` flash + `missile_self_destruct` event) instead of drifting into the surrendered hulk.
  - **Hardened Station Capture** (`scripts/combat/boarding.gd`, `scripts/combat/boarding_ops.gd`, `scripts/playtest.gd`):
	- Hardened orbital stations/forts (`SB`/`FORT`/`STATION`/`OF`, e.g., *Schronienie*) now defend against boarding craft out to `36` hexes with heavy layered PD (`2.6x` multiplier, `48%/s` cap) that negates lone craft self-ECM and halves decoy saves (`25%`) when unscreened.
	- Active **EW/ECM jamming** (`sensors_fouled_until` / `ew_burst_effects`), **friendly decoy/CM screens**, or **suppressive offensive salvos** (`pd_suppressed_until` / nearby inbound salvos) degrade station PD down to `0.18x`, restore craft ECM & decoy saves, and tag screened craft with cyan `SCREENED` on the tactical map.
  - **Physical Interceptable Post-Battle Resupply Couriers** (`scripts/strategic/logistics_convoys.gd`, `scripts/strategic/strategic_state.gd`, `scripts/strategic/system_orrery_data.gd`, `scripts/strategic/ui/star_system_view.gd`, `scripts/strategic/strategic_map_ui.gd`):
	- Surviving fleets needing ordnance, spares, or crew after a commanded or auto-resolved battle in a non-owned system automatically spawn a fast (`1.35x`) physical Pegasus **Dispatch Boat** (`is_courier: true`, `cargo_kind: resupply_courier`) routed to the nearest friendly BuLog depot.
	- Rendered as emerald-mint darts (`COUR` on Galaxy Map, `DISPATCH BOAT` in Star System Orrery), fully serialized in campaign saves, and interceptable by hostiles/pirates: if destroyed en route, the depot never receives the request; if it arrives, BuLog automatically begins loading a replenishment convoy.
  - Bumped `BUILD_LABEL` to `131` and added `_test_build_131_tactical_and_couriers()` in `scripts/tests/headless_tests.gd`.

- Build 128 (System Sensor Satellite Arrays, Active Ping Coverage, ONI Sensor Net Fouling & UI Polish; 2026-12-13):
  - **System Sensor Satellite Arrays (`scripts/strategic/sensor_net_system.gd` [NEW], `scripts/strategic/strategic_state.gd`, `scripts/strategic/budget_ledger.gd`):**
	- Added Tier 0–3 per-system sensor satellite constellations (dense Tier 3 7-sat arrays in home systems, Tier 2 on shipyards/wormhole hubs, Tier 1 on regular owned worlds, Tier 0 on unclaimed/newly claimed frontier systems) with monthly Cr upkeep wired into `BudgetLedger` and upgrade/repair APIs.
  - **Orrery Active Ping Coverage & System Dock Controls (`scripts/strategic/system_orrery_data.gd`, `scripts/strategic/ui/star_system_view.gd`, `scripts/strategic/strategic_map_ui.gd`):**
	- Rendered physical sensor buoys with translucent coverage domes and animated expanding active-ping waves in `StarSystemView` plus a new `Sensors` toggle button.
	- Added Sensor Net tier readout, ONI fouling warning, **Upgrade Sensor Net**, and **Replace Sensor Satellites** buttons in the Bottom System Dock.
  - **ONI Pre-Attack Sensor Net Fouling (`scripts/strategic/oni_system.gd`, `scripts/strategic/strategic_state.gd`):**
	- Added `Foul Early-Warning Sensor Net` (`foul_sensors`) to ONI Covert Ops: blinds a target system's sensor constellation for 28 days, visualizes fouled interference rings in Orrery View, and tags encounters with `sensor_fouled_surprise`.
  - **UI Polish & Smooth Zoom (`main_menu_overlay.gd`, `bureau_drawer.gd`, `ship_designer_panel.gd`, `hit_grid_preview.gd`, `civilian_traffic.gd`, `strategic_map_ui.gd`, `star_system_view.gd`):**
    - Main Menu defaults to clean ship schematic view; removed duplicate Bureau tab row inside `BureauDrawer`; reorganized BuShips Modular Ship Designer into 2 aligned columns with a large central 11x19 Hit-Location Grid; cleared Orrery dispatch bubble overlap; slowed merchant/wormhole speeds; added smooth damped zoom + trackpad pinch.

- Build 127 (CIC Milspec UI Overhaul Phase 3 — Star System View / Strategic Orbital Orrery; 2026-12-13; not yet run visually in Godot):
  - **Pure System Orrery Data Module** (`scripts/strategic/system_orrery_data.gd` [NEW]):
    - `RefCounted` generator with zero scene-tree dependencies: curated Honorverse systems (`manticore` binary Manticore A/B + 4 worlds + Manticore Wormhole Junction + HMSS Hephaestus, `haven`, `grayson`, `basilisk`, `new_berlin`, `trevors_star`) plus deterministic seed-based procedural star systems for every other star on the map.
    - Models primary/binary stars, elliptical planet orbits (`planet_pos_at()`), Hyper-Limit ring, Wormhole Junction/Terminus nodes, orbital installations (shipyards, BuLog depots, orbital fortresses, active claim stations, discovered pirate bases), asteroid/nebula hazards, directional `hyper_exits` aligned to real neighbor bearings, and live orbiting fleets, convoys, and civilian traffic (`collect_live_entities()`).
  - **Full-Bleed Star System View** (`scripts/strategic/ui/star_system_view.gd` [NEW]):
    - Vector CIC orbital orrery canvas with `← GALAXY [M]` breadcrumb bar, `Orbits | Traffic | Hyper-Limit | Center` toggles, pan/zoom camera, clickable directional Hyper-Lane Exit Arrows to jump straight to adjacent systems, zoom-out return to Galaxy Map, and live `CicTheme` palette synchronization.
  - **Strategic Map Integration** (`scripts/strategic/strategic_map_ui.gd`, `scripts/playtest.gd`, `scripts/tests/headless_tests.gd`):
    - Mounted behind the existing top ribbon, `DispatchBubbleBar`, Left Fleet Inspector, Bottom System Dock, and modals so all fleet/system/BuLog controls work seamlessly inside Star System View.
    - Dual entry triggers: double-click any star on the Galaxy Map OR zoom in tightly while hovering over a star (`map_zoom >= 2.30`), plus `Enter Star System View` in the Bottom System Dock (`ADMIRALTY ORDERS:`) and right-click system context menu. Return via `← GALAXY [M]`, `M`, `ESC`, or zooming out past minimum zoom.
    - Bumped `BUILD_LABEL` to `127` and added `_test_build_127_star_system_orrery()` headless test coverage.

- Build 126 (CIC Milspec UI Overhaul Part 1 — Foundation, "Honor of the Fleet" Rename, Main Menu CIC & Full-Bleed 4X Strategic View; 2026-12-12; verified headlessly, not yet run visually in Godot):
  - **Foundation & Game Rename** (`scripts/ui/cic_theme.gd` [NEW], `scripts/ui/milspec_panel.gd` [NEW], `scripts/ui/game_settings.gd`, `scripts/ui/settings_overlay.gd`, `scripts/ui/pause_menu_overlay.gd`, `project.godot`):
    - Added pure `CicTheme` 4-palette engine (`manticore` default, `grayson`, `haven`, `phosphor`), persisted `ui_palette` in `user://honor_fleet_settings.json`, and added live palette switcher to `SettingsOverlay`.
    - Added procedural `MilspecPanel` corner targeting brackets `[ ]` automatically following the active `CicTheme`.
	- Renamed display title to **"Honor of the Fleet"** while keeping all `user://` save paths 100% backward-compatible.
  - **Screen 1 — Main Menu CIC Overhaul** (`scripts/ui/main_menu_overlay.gd`):
    - Live animated deep-space Manticore Wormhole Junction & Honorverse hammerhead Superdreadnought vector schematic `_draw()` backdrop.
    - Asymmetric left Admiralty navigation bar (`Continue Campaign` telemetry, `New 4X Campaign`, `Quick Tactical Battle`, `Scenario Editor`, `Settings`, `Exit`) paired with right-stage `MilspecPanel` 4-Empire Commission Dossier (`RMN`, `PN`, `IAN`, `SCN`) with `Trade Income`, `Yard Output`, and `Crew Quality` bars, plus top live palette switcher.
  - **Screen 2 — 4X Strategic View CIC Overhaul** (`scripts/strategic/strategic_map_ui.gd`, `scripts/strategic/ui/dispatch_bubble_bar.gd` [NEW], `scripts/strategic/ui/quick_convoy_modal.gd` [NEW], `scripts/strategic/ui/bureau_drawer.gd`):
    - Replaced permanent floating windows with an uncluttered full-bleed galaxy map at campaign launch, ultra-thin `MilspecPanel` top ribbon, and palette-aware tactical azimuth grid toggle.
    - Added Stellaris-style `DispatchBubbleBar` beneath top ribbon (left-click opens inspect card + camera focus, right-click dismisses, `Log` button shows recent dispatch history).
    - Added auto-retracting Left Fleet Inspector (Flag Officer, Hull/Missile readiness gauges, clickable warship roster, quick actions) and Bottom Star System Dock (3-column infrastructure, clickable orbiting fleets, contextual Admiralty orders); clicking empty space or `Clear View` / `Esc` retracts cleanly.
    - Added right-click map Context Menu (`Plot Route`, `Dispatch Transports (BuLog)`, `Inspect`, `Split/Reorganize`) and in-situ `QuickConvoyModal` for launching `LogisticsConvoys` right over the map.
    - Upgraded `BureauDrawer` to a full-screen Milspec CIC Terminal with `Return to Tactical Map (ESC)`.
  - Verified headlessly at 617/617 (`headless_tests.gd`), 15/15 (`fire_distribution_tests.gd`), 26/26 (`silent_running_tests.gd`), `--check-only` 0 errors, and live `playtest.tscn` scene smoke test (`SMOKE_126_OK`).

- Build 125 (Battle Map De-Clutter & Hold-Fire Cold Pod Stacking / Minefield Staging; 2026-12-10;
  verified headlessly, not yet run visually in Godot):
  - **Track 1 — Battle Map De-Clutter** (`scripts/ui/map_overlay_config.gd` [NEW],
    `scripts/ui/game_settings.gd`, `scripts/ui/settings_overlay.gd`, `scripts/playtest.gd`):
    - Added pure `MapOverlayConfig` module with 3 presets cycled via hotkey **`V`** (`Clean`
      [default], `Minimal`, `Full`) + persisted `map_preset` in `GameSettings` / `SettingsOverlay`.
    - In `Clean` mode: removes always-on range rings, firing arcs, predicted ghost paths, yellow
      multi-selection spiderweb, settled formation rings, healthy stamina bars (`> 85%`), and
      crowded compass degree labels. Hold **`R`** anytime to peek range rings & firing arcs; hover
      near the heading ring to expand degree numbers; hover the timeline strip to preview ghost
	  paths; press **`H`** ("Clear View") to collapse/restore all floating HUD panels in 1 tap.
    - Added O(N) non-overlapping ship label layout (`layout_non_overlapping_labels`) so ships in
      tight formations never draw text on top of each other, plus granular checkboxes in Weapons
      Options → `Orders & Visuals`.
  - **Track 2 — Hold-Fire Cold Pod Stacking & Minefield Staging** (`scripts/combat/pod_ops.gd`,
    `scripts/playtest.gd`):
    - Pod-Layers now default to **`Hold`** mode (`Roll Hold`): deployed pods wait silently in space
      with **unlimited standby** until explicitly ordered via **`Ignite Pods`** (works even before
      an enemy target is locked; 1-click toggle still supports timed `+Xs` auto-ignite).
	- **Newtonian Momentum & Heading Inheritance:** Rolled pods inherit the deploying ship's exact
	  velocity vector (`base_vel`) and heading (`facing`). Rolling pods underway sends a coasting
	  ambush cloud along your launch vector; coming to a complete stop (`< 0.15 hx/s`) deploys a
	  stationary stealth **`MINEFIELD`**!
	- Added `Ignite (N / M msl)` / `Ignite All` command button (queues ignition at `T+X` in Plan
	  mode or fires live in Exec mode, retargeting all staged pods onto your current target — even
	  firing orphaned friendly pods if their mother ship was destroyed), timeline/order-queue
	  cancellation (`I#`), and ONE compact cluster badge per pod cloud (`12 PODS · MINEFIELD (120)`
	  / `12 PODS · HOLD (120)`).
  - **Tests**: added 14 targeted Build 125 assertions (`headless_tests.gd` 595/595,
	`fire_distribution_tests.gd` 15/15, `silent_running_tests.gd` 26/26, `--check-only` 0 errors,
	live `playtest.tscn` smoke test 0 script errors).

- Build 124 (Tactical Selection Overhaul, Unified Tactical Fleets = Control Groups & Vocal Ships /
  Bridge Chatter; 2026-12-10; verified headlessly, not yet run visually in Godot):
  - **Track 1 — Battle Map Selection Overhaul** (`scripts/combat/control_groups.gd`,
	`scripts/ui/fleet_roster.gd`, `scripts/playtest.gd`):
	- Fixed invisible marquee-box draw bug (was misplaced inside `_update_replay_event_detail()`
	  instead of `_draw()`). Left-click + drag now draws a live glowing cyan marquee box with
	  highlight preview rings on ships inside and a live ship count / mode badge (`+ add` / `- remove`).
	- Standardized cross-platform selection on both the map and `FleetRoster`: plain Left-click
	  selects 1 ship; double-click (or `1`–`9` / group chip) selects its full Tactical Fleet /
	  Control Group; `Cmd`/`Ctrl` (+ `Shift`) + Left-click adds/toggles individual ships;
	  `Alt` + Left-click removes ships from the selection; marquee drag never auto-expands to
	  grab unselected ships.
  - **Track 2 — Unified Tactical Fleets = Control Groups** (`scripts/combat/control_groups.gd`,
	`scripts/playtest.gd`, `scripts/ui/fleet_roster.gd`):
	- Enforced exclusive membership (each ship belongs to at most one Control Group `1`–`9` or
	  Independent) with 1-to-1 dedicated formation anchors per group (`group_formations`).
	- Assigning ships to Group `N` mid-battle or during placement immediately transfers them out of
	  old groups and reconciles formations; moving a partial subset of a larger group cleanly
	  detaches those ships instead of hijacking the parent anchor or pulling ships back.
	- Strategic 4X battles auto-assign each arriving strategic fleet to Control Groups `1..N` with
	  its real strategic fleet name; skirmishes default to `Fleet 1` (Group 1). Added `[1]`–`[9]`
	  fleet badges and `*` lead markers on map labels and Fleet Roster rows.
  - **Track 3 — Vocal Ships / Bridge Chatter (Voice-Ready)** (`scripts/combat/bridge_chatter.gd` [NEW],
	`scripts/ui/comms_log_panel.gd` [NEW], `scripts/audio/tactical_audio.gd`,
	`scripts/ui/game_settings.gd`, `scripts/ui/settings_overlay.gd`, `scripts/combat/pod_ops.gd`,
	`scripts/combat/beam_ops.gd`, `scripts/combat/strike_ops.gd`, `scripts/playtest.gd`):
	- Built pure `BridgeChatter` module with 16 canonical voice-ready event IDs (`contact_new`,
	  `contact_identified`, `salvo_incoming`, `salvo_launched`, `pods_rolled`, `pods_ignited`,
	  `beams_fired`, `qship_unmasked`, `sidewall_down`, `damage_heavy`, `system_crippled`,
	  `ammo_low`, `strike_colors`, `abandon_ship`, `enemy_destroyed`, `order_ack`), captain
	  personality flavor, anti-spam rate limiting with critical-event bypass, strict voice path
	  sanitization (`res://audio/voices/`), and `to_dict()` / `from_dict()` serialization.
	- Added collapsible/movable `BRIDGE COMMS` HUD panel (`CommsLogPanel`) in the lower-left with
	  `All` / `Alerts` filter, BBCode-safe procedural rendering, and clickable ship names that
	  focus the camera — plus brief floating radio callout pills above speaking ships with vertical
	  anti-overlap stacking.
	- Added lowest-priority procedural `"comms_chirp"` radio squelch + voice-pack loader hook in
	  `TacticalAudio` and persisted **Floating Ship Callouts** & **Bridge Radio Chirp / Voice**
	  toggles in `GameSettings` / `SettingsOverlay`.
  - **Tests**: added 25 targeted Build 124 assertions (`headless_tests.gd` 581/581,
	`fire_distribution_tests.gd` 15/15, `silent_running_tests.gd` 26/26, `--check-only` 0 errors).

- Build 123 (Unified ESC / Hamburger Pause Menu, Collapsible 4X Floating Windows & BuPers Officer
  UX Overhaul; 2026-12-10; verified headlessly, not yet run visually in Godot):
  - **Track 1 — Unified `ESC` / Hamburger (`☰`) Game Menu** (`scripts/ui/pause_menu_overlay.gd` [NEW],
	`scripts/strategic/strategic_map_ui.gd`, `scripts/playtest.gd`):
	- Created scaled `PauseMenuOverlay` (`Resume`, `Save Campaign`, `Load Campaign`, `Settings`,
	  `Quick Skirmish / Scenario Picker`, `Main Menu`, and 2-click safety `Exit to Desktop`).
	- Removed standalone Save, Skirmish, and Settings buttons from the 4X top bar (decluttering
	  1080p) and wired the rightmost **`☰`** hamburger button + `ESC` to open `PauseMenuOverlay`
	  in both 4X Star Map and Tactical Battles (with strict `ESC` priority: `Settings` ->
	  `PauseMenu` -> open modals/drawers/aiming -> open `PauseMenu`, auto-pausing active simulation).
  - **Track 2 — Collapsible 4X Floating Windows** (`scripts/ui/floating_panel.gd`):
	- Fixed height-loss bug where collapsing a `user_sized` 4X floating window overwrote `size.y`
	  with the title-bar height and restored squashed to `70px`. Added persisted `expanded_h` and
	  `set_minimized(state_min)` + upgraded the collapse toggle to a clear bordered **`▾` / `▸`**
	  button with hover styling and tooltips.
  - **Track 3 — BuPers Officer UX & Blank-Slate Fast Learner Growth** (`scripts/combat/officer_traits.gd`,
	`scripts/strategic/ui/strategic_icons.gd`, `scripts/strategic/bupers_system.gd`,
	`scripts/strategic/strategic_state.gd`, `scripts/strategic/ui/bupers_panel.gd`):
	- Added 7 crisp procedural 18×18 trait & potential icons (`StrategicIcons`) and
	  `OfficerTraits.trait_badge_info()` covering all 11 officer traits; rendered traits across
	  BuPers Wardroom, Reserve, and Academy as color-coded **`[Icon] [Value]`** badge pills with
	  detailed mouseover tooltips.
	- Added **Blank-Slate ("Fast Learner")** progression (`BuPersSystem.is_fast_learner()` +
	  `award_post_battle_officer_growth()` wired into both real tactical and auto-resolved 4X
	  battles): un-traited AVG/VETERAN officers gain `+1` bonus combat XP per battle and earn
	  positive station traits nearly twice as fast (`38%` vs `20%`), highlighted with a cyan-gold
	  `[⚡ +50%]` badge.
	- Added non-mutating `BuPersSystem.preview_admiral_promotion()` and `preview_crew_drill()`
	  tooltips showing exact before -> after rank, Fleet Doctrine, bonuses, and salary before clicking.
	- Disabled horizontal scrolling (`SCROLL_MODE_DISABLED`) on BuPers Wardroom, Reserve, and
	  Academy lists and rebuilt Reserve officer rows into smart-wrapped 2-row cards with
	  `HFlowContainer` badge/action wrapping.
  - **Verification:** `headless_tests.gd` **556/556 passed** (+15 Build 123 tests),
	`fire_distribution_tests.gd` **15/15**, `silent_running_tests.gd` **26/26**, `--check-only`
	clean, `0` CRLF / leading-space hygiene issues.

- Build 122 (Heavy CIWS PD Gatling Audio, Fleet Reorganization, Flag Officers / Fleet Admirals &
  Star Map Visual Atmosphere; 2026-12-09; verified headlessly, not yet run visually in Godot):
  - **Track A — Heavy 3-Layer CIWS Point-Defense Gatling Audio** (`scripts/audio/tactical_audio.gd`):
	- Upgraded `"pd_chatter"` to `0.52s` at `44.1 kHz` with `BASE_GAINS = 0.64`, `38 Hz` rotary
	  cadence (~19 heavy overlapping rounds), electric drive spin-up/wind-down, `58–145 Hz` sub-bass
	  recoil & `76 Hz` hull rumble, hard-clipped `175–420 Hz` rotary bark, and `1050–3200 Hz`
	  metallic muzzle crack + early-reflection resonance.
  - **Track B — Fleet Reorganization (Split, Merge, Transfer & Rename)** (`scripts/strategic/fleet_ops.gd`,
	`scripts/strategic/ui/fleet_org_modal.gd`, `scripts/strategic/strategic_map_ui.gd`):
	- Added pure `FleetOps` module enforcing `MAX_FLEET_SHIPS := 12`, same-system stationary checks,
	  automatic `PAX` shuttle retargeting, `FleetSync` cleanup, Q-Ship disguise validation, and safe
	  Admiral return to reserve on merge/empty fleet.
	- Added scaled `FleetOrgModal` (`Reorganize / Rename` button in Fleet Inspector) with Rename,
	  multi-ship Split, same-system Transfer, and Merge (`X/12`) controls.
  - **Track C — Flag Officers & Fleet Admirals (`RADM`)** (`scripts/strategic/bupers_system.gd`,
	`scripts/strategic/logistics_convoys.gd`, `scripts/strategic/strategic_state.gd`,
	`scripts/strategic/conquest_system.gd`, `scripts/strategic/ui/bupers_panel.gd`,
	`scripts/strategic/strategic_map_ui.gd`, `scripts/playtest.gd`):
	- Added `promote_to_admiral()` (`100 Cr` commission for Veteran/Elite COs -> dedicated `RADM`
	  slot installing an Acting CO on their former ship) with 4 Fleet Doctrines (*Offensive*: `-1`
	  MQL & `+15–20%` Orbital Siege speed; *Wall of Battle*: `+12–16%` fleet combat power & `+1.0–1.3`
	  tactical PD power; *Maneuver & Recon*: `+12–16%` hyper-lane transit speed & `+15–20%` tactical
	  sensor reach; *Fleet Logistics & DC*: `+15–22%` tactical DC & `-25–35%` post-battle casualty
	  risk), ELITE/Rare boosts, same-system instant vs. Pegasus `PAX` shuttle transfers, WIA escape-pod
	  rescue on fleet wipeout/ambush, BuPers Flag Officer card, and tactical CIC banner/bonus wiring.
  - **Track D — Star Map Visual Atmosphere** (`scripts/strategic/strategic_map_ui.gd`):
	- Added soft 2-ring faction territory halos, 3-puff violet/indigo nebula clouds around nebula
	  worlds, rotating 12-pip asteroid belt rings around asteroid worlds, golden-cyan Wormhole
	  Junction coronas, and single-draw-call batched animated hyper-lane & wormhole traffic pulses.
  - **Tests**: added 12 targeted Build 122 regression assertions (`headless_tests.gd` 541/541,
	`fire_distribution_tests.gd` 15/15, `silent_running_tests.gd` 26/26, `--check-only` 0 errors).

- Build 121 (44.1 kHz FreeSpace 2-Inspired War Audio Overhaul, Q-Ships [HMS Wayfarer] & 3-Stage
  Escalating Fiscal Crisis + Ship Mothballing & Scrapping; 2026-12-09; verified headlessly, not yet
  run visually in Godot):
  - **Track A — Gritty Military War Audio Overhaul (`TacticalAudio` 2.0)** (`scripts/audio/tactical_audio.gd`,
	`scripts/ui/game_settings.gd`, `scripts/ui/settings_overlay.gd`):
	- Upgraded synthesis engine to `44,100 Hz` 16-bit PCM with 2-pole Chamberlin SVF filters, 3-pole
	  pink noise, `tanh` overdrive, and early-reflection comb delay across all 17 clips (added
	  `"qship_unmask"`): FreeSpace 2–style charge-crack-roar `beam_graser` (`1.05s`) & ionized sear
	  `beam_laser`, swept bandpass thruster whooshes (`missile_launch`, `pod_ignite`, `cm_launch`),
	  `28 Hz` rotary CIWS electric gatling BRRRT (`pd_chatter`), dry flak cracks (`cm_intercept`),
	  concussive sub-bass impacts/breakups/explosions, and dry military CIC switch (`ui_commit`).
	- Added persisted `sfx_volume` (`0–100%`) in `GameSettings` and a **Combat Audio Volume** slider +
	  4 **Audition Sound Test** buttons (`Graser Beam`, `Missile Whoosh`, `PD Gatling`, `Core Explosion`)
	  inside `SettingsOverlay`.
  - **Track B — Q-Ships (*HMS Wayfarer* AMC — Disguised Anti-Pirate Traps)** (`scripts/combat/qship_ops.gd`,
	`data/rmn/wayfarer_q_pilot.json`, `scripts/scenarios/scenario_data.gd`, `scripts/ui/vector_vfx.gd`,
	`scripts/ui/ship_card.gd`, `scripts/playtest.gd`, `scripts/strategic/buships_system.gd`,
	`scripts/strategic/strategic_state.gd`, `scripts/strategic/bulog_system.gd`,
	`scripts/strategic/strategic_map_ui.gd`):
	- Added buildable `wayfarer_q` (`240 Cr / 52 Spr / 165d` at Tier 1+ shipyards) with Star Map
	  **Merchant Transponder Disguise** toggle (`Q-MERCH` amber diamond badge), suppressing perceived
	  power (`5.0`) so nearby Pirate AI raiders actively divert to intercept it!
	- Built pure `QShipOps` module: disguised Q-Ships appear as boxy merchant freighters (`[MERCH]`),
	  luring enemy raiders into rushing inside `<= 14` hexes to board; clicking **`UNMASK Q-SHIP!`**
	  (or opening fire) jettisons hull plates (`spawn_qship_unmask_flash` + `"qship_unmask"` SFX) and
	  triggers **1 cycle of Surprise Alpha-Strike** (`-2` MQL, `+25%` missile/beam shock, enemy stamina
	  shock within 40 hexes), while enemies closing within `<= 8` hexes auto-spot the disguise.
	- Added 12th Quick Tactical showcase scenario **"The Wayfarer Trap (Q-Ship Ambush)"**.
  - **Track C — 3-Stage Escalating Fiscal Crisis + Ship Mothballing & Scrapping**
	(`scripts/strategic/budget_ledger.gd`, `scripts/strategic/buships_system.gd`,
	`scripts/strategic/bures_system.gd`, `scripts/strategic/strategic_state.gd`,
	`scripts/strategic/ui/budget_panel.gd`, `scripts/strategic/ui/ship_dossier_modal.gd`,
	`scripts/strategic/strategic_map_ui.gd`):
	- Year-end shortfalls roll into **Imperial Debt** (`debt_cr`, `10%` annual interest) escalating
	  across 3 monthly stages: **Stage 1: Imperial Debt** (Months 1–3, `-0.5%` Approval/mo grace
	  window), **Stage 2: Emergency Austerity** (Months 4–6, `-1.2%` Approval/mo, BuRes R&D paused,
	  new shipyard keels frozen), and **Stage 3: Fleet Decay & Desertion** (Months 7+, `-2.0%`
	  Approval/mo, active non-mothballed ships decay `-4%` hull & `-5%` crew/mo until solvency is
	  restored via **Pay Down Debt** or annual surplus!).
	- Added **Mothball Ship** (`-65%` annual upkeep, returns crew to pool, blocks movement, spared
	  from Stage 3 decay), **Reactivate Ship** (`15d` workup), and two-click **Scrap Hull** (`40% Cr`,
	  `35% Spares`, surviving crew, officers & ordnance recovered) inside `ShipDossierModal`, plus a
	  **Fiscal Health & Imperial Debt** banner in `BudgetPanel` and crimson `DEBT` top-bar indicator.
  - **Tests**: added 21 targeted Build 121 regression assertions (`headless_tests.gd` 529/529,
	`fire_distribution_tests.gd` 15/15, `silent_running_tests.gd` 26/26, `--check-only` 0 errors).

- Build 120 (The Pod-Layer / Podnought Era & Minor Polity Physical Convoy Quest Delivery Fix;
  2026-12-09; verified headlessly, not yet run visually in Godot):
  - **Minor Polity Physical Convoy Quest Fix** (`scripts/strategic/minor_polities.gd`,
	`scripts/strategic/logistics_convoys.gd`):
	- Added `MinorPolities.notify_convoy_delivery()` called automatically when physical BuLog Spares
	  or Missiles convoys arrive at an independent neutral Minor Polity — accumulating/completing
	  `"deliver_spares"` and `"deliver_missiles"` Patron Quests (`+35` Influence, `+2%` Approval) and
	  granting a capped goodwill bonus (`+4` Inf up to 60) if no delivery quest is active!
  - **Strategic 4X Pod-Layer / Podnought Architecture** (`scripts/strategic/bures_system.gd`,
	`scripts/strategic/ship_designer.gd`, `scripts/strategic/bulog_system.gd`,
	`scripts/strategic/buships_system.gd`, `scripts/strategic/ui/ship_designer_panel.gd`,
	`scripts/strategic/ui/hit_grid_preview.gd`, `scripts/strategic/ui/ship_dossier_modal.gd`):
	- Unlocked `Pod-Layer (P)` hull architecture mid-campaign at **BuRes Missiles Level 3**
	  (`External Missile Pod Doctrine`).
	- Added `Pod-Layer (P)` rules across all 6 frames (`DD(P)`..`SD(P)`): halved internal broadside
	  tubes, dedicated `Pod Roll Rate` (`1–12` pods/cycle) & `Pod Capacity` (`8–140` pods × 10 msl),
	  spine `"pod"` hit-location grid cells (cyan-gold `PO` in HitGridPreview), BuLog external pod
	  magazine accounting, strict conventional→pod-layer refit lock preserved, Ship Designer
	  Architecture toggle & pod steppers, Ship Dossier `Pod-Layer Bay` readout, and late-game AI
	  signature Podnought construction.
  - **Tactical Pod-Rolling Animation, Programming UI & Showcase Scenario** (`scripts/combat/pod_ops.gd`,
	`data/rmn/medusa_sdp_pilot.json`, `data/rmn/roland_ddp_pilot.json`, `scripts/scenarios/scenario_data.gd`,
	`scripts/damage_resolver.gd`, `scripts/ui/vector_vfx.gd`, `scripts/audio/tactical_audio.gd`,
	`scripts/ui/ship_card.gd`, `scripts/playtest.gd`):
	- Built pure `PodOps` module managing hexagonal pod ejection (`0.18s` stagger + cold-gas thruster
	  puffs), fanned drift & target orientation, stealthy un-ignited pods (`25%` enemy sensor range,
	  shootable by enemy PD/lasers inside `12` hexes), simultaneous multi-wave ignition into grouped
	  wave salvos with bright white-gold converging launch streaks, 12s fading spent casings, and 100%
	  GPU-batched `RenderingServer` rendering.
	- Added `PODS` spinner & `Roll Pods` button in tactical `WEAPONS` (visible ONLY on Pod-Layers,
	  sharing Missile Type / `Activate after` / `Impact after` / `Sync launch`), gold hex timeline
	  markers, `"pod"` cell damage reducing `pod_roll_rate`, procedural `"pod_roll"` & `"pod_ignite"`
	  SFX, cyan `PODS` bar on `ShipCard`, and Quick Tactical scenario **"The Podnought Revolution"**
	  (*HMS Medusa* `SD(P)` ×2 + *HMS Roland* `DD(P)` ×2 vs. Havenite Wall of Battle).
  - **Tests**: added 14 targeted Build 120 regression assertions (`headless_tests.gd` 506/506,
	`fire_distribution_tests.gd` 15/15, `silent_running_tests.gd` 26/26, `--check-only` 0 errors).

- Build 119 (Tactical 1920x1080 Battle HUD Re-Architecture, Physical BuPers PAX Personnel & Crew
  Transports & Neutral Minor Polities / City-States; 2026-12-09; verified headlessly, not yet run
  visually in Godot):
  - **Track A — Tactical Battle Map 1920×1080 UI Re-Architecture** (`scripts/playtest.gd`,
	`scripts/ui/ship_card.gd`):
	- Anchored `cmd_panel` strictly across the viewport width (`offset_left = 8`, `offset_right = -8`)
	  with wrapping `HFlowContainer` rows (`WEAPONS / SENSORS / TURN`, `GROUPS / SHIP / FORMATION`,
	  `Thrust / Maneuver`, `INCOMING`, `REPLAY`) and compact `GROUPS 1..9` chips so zero controls ever
	  clip off the right edge of 1920×1080 even at `145%` text scale.
	- Rebuilt `WEAPONS OPTIONS` into a compact `<= 700px` **3-Tab Drawer** (`Missile Fire` |
	  `Defenses & Escort` | `Orders & Visuals`), closed by default behind the `Options` button to
	  reclaim vertical battlefield view.
	- Separated `Retreat to Star Map` cleanly to the right of `timeline_strip` (`EARLY..LATE`), added
	  viewport resize & text-scale clamping via `_layout_tactical_hud()`, and capped `ShipCard`
	  `pd_grid.columns` at `16` with dynamic height shifting so 32-PD capital ships render in 2 crisp
	  rows inside the `340px` card border.
  - **Track B — Physical BuPers Officer & Crew Transports (`PAX` Shuttles)** (`scripts/strategic/bupers_system.gd`,
	`scripts/strategic/logistics_convoys.gd`, `scripts/strategic/ui/bupers_panel.gd`,
	`scripts/strategic/ui/ship_dossier_modal.gd`, `scripts/strategic/strategic_map_ui.gd`):
	- Tracked `location_sys_id` on reserve officers: same-system assignments remain instant, while
	  cross-system officer assignments and forward non-yard crew replenishments dispatch a fast
	  physical **Pegasus Personnel Transport (`PAX`)** (`1.5d` embarkation, `1.15x` courier speed).
	- Displayed cyan diamond `PAX` shuttles on the Star Map, `@ System` location badges & `Assign (PAX)`
	  buttons in BuPers, and live `PAX EN ROUTE (ETA X.Xd)` banners in BuPers & Ship Dossier.
	- `PAX` shuttles track moving fleets, return officers safely to reserve if cancelled or if the
	  target ship is lost, and trigger commandable escape ambushes if intercepted by raiders (with
	  WIA/casualty handling if the shuttle is destroyed).
  - **Track C — Neutral Minor Polities / City-States** (`scripts/strategic/minor_polities.gd`,
	wired into `strategic_state.gd`, `conquest_system.gd`, `bulog_system.gd`, `bures_system.gd`,
	`bupers_system.gd`, `oni_system.gd`, `playtest.gd`, `diplomacy_panel.gd`, `strategic_map_ui.gd`):
	- Implemented all 6 Honorverse minor polities (**Grayson**, **Erewhon**, **Zanzibar**, **Alizon**,
	  **Trevor's Star**, **Torch**) with `0..100` Influence tracks, Friendly (`50+`) & Ally (`100`
      highest patron) tiers, rotating **Patron Quests** (Deliver Spares/Missiles, Patrol Orbit, Clear
      Pirates, ONI Op), Diplomatic Envoys (`80 Cr`, `12d`, `+14` Inf), Material Aid (`150 Cr` or `50 Spr`,
      `14d`, `+22` Inf), and rival AI courting competition.
    - Wired all 6 unique Honorverse Ally Boons: Grayson (`+15%` tactical hull/sidewalls, `+20%`
      Def/Msl R&D, annual free veteran officer), Erewhon (`+18%` econ credits + `150 Cr/yr`), Zanzibar
      (`+25%` Spares & `+15%` convoy speed), Alizon (`+20%` ONI op success & `+20%` Sensors R&D),
	  Trevor's Star (`+35` Academy grads/yr & `+15%` crew power), and Torch (`+25%` Stealth/EW output &
	  `+20%` marine boarding strength), plus free docking/rearming at allied ports.
	- Added **Subjugation War & Conquest** (`-8%` Gov Approval, `-20` major empire relations, spawns
	  the polity's Home Guard Squadron, opens `ConquestSystem` orbital siege, and permanently forfeits
      the voluntary Patron Boon upon conquest).
	- Added dedicated **"Minor Polities (City-States)"** sub-tab in Diplomacy Bureau + Ally Halos &
      Inspector courting/quest actions on the Star Map.
  - **Tests**: added 15 targeted Build 119 regression assertions (`headless_tests.gd` 492/492,
    `fire_distribution_tests.gd` 15/15, `silent_running_tests.gd` 26/26, `--check-only` 0 errors).

- Build 118 (Star System Conquest, Orbital Blockades & Campaign Victory Conditions; 2026-12-09;
  verified headlessly, not yet run visually in Godot):
  - **Pure Conquest & Victory Simulation** (`scripts/strategic/conquest_system.gd`, wired into
    `strategic_state.gd`, `bulog_system.gd`, `diplomacy_system.gd`):
    - **Orbital Blockades:** Uncontested hostile major-empire warships orbiting an enemy star system
      automatically establish an Orbital Blockade, cutting local Credits/Missiles/Spares output by
      **-75%** (`0.25x`) and shipyard construction/repair speed by **-50%** (`0.50x`).
    - **Orbital Sieges & Planetary Conquest:** While holding uncontested orbit at War (with >= 2
      warships or >= 45 combat power, >= 40% Gov Approval for player, and `120 Cr + 30 Spares`
      occupation logistics), empires can launch an Orbital Siege (`45d` standard / `75d` shipyard /
      `110d` capital or wormhole hub, accelerated `0.85x–1.80x` by fleet power). Leaving orbit pauses
      and slowly decays progress (`-1.5d/d`); relief fleets or peace treaties break sieges immediately.
      AI empires also automatically besiege undefended enemy worlds.
    - **System Flip, Shipyard Capture & Empire Collapse:** Capitulating worlds transfer ownership,
      enter a 6-month **Occupation Stabilization** phase (`50%` output, `65%` yard speed), award war
      spoils (`+180 Cr` / `+400 Cr` capital/yard) and Gov Approval (`+6%` / `+12%` capital), clear
      enemy shipyard queues with 1 slipway of scuttling damage (min 1), and trigger **Empire
      Collapse** (disbanding orphaned fleets/convoys) if a rival loses its last star system.
    - **Three Campaign Victory Paths + Defeat:** Galactic Dominion (`16+` systems or all rivals
      eliminated), Commercial & Naval Hegemony (`10+` systems, `>= 2,800 Cr/yr` gross revenue,
      `>= 75%` Approval, `>= 3` shipyards), Grand Coalition Diplomatic Triumph (`8+` systems, `>= 80%`
      Approval, `0` Pirate Bases left, Trade/NAP pacts with all surviving rivals), plus Campaign
      Defeat on `0` owned systems — with full JSON save/load persistence (`victory_state`).
  - **Star Map Visuals & Objectives/Victory Modal** (`scripts/strategic/strategic_map_ui.gd`,
    `scripts/strategic/ui/victory_modal.gd`, `scripts/strategic/ui/bulog_panel.gd`):
    - Added pulsing red-orange `BLOCKADED` warning rings and filling crimson/gold `SIEGE XX%` arcs
      on the Star Map, System Inspector blockade/siege/stabilization status + `Orbital Siege & Conquer`
      / `Cancel Orbital Siege` buttons, and `[BLOCKADED -75%]` / `[OCCUPIED Xmo -50%]` badges in BuLog.
    - Added top-bar `Goals XX%` button opening the new `VictoryModal` (live progress bars for all 3
      Victory Paths + Imperial Ledger stats) which also triggers automatically on Campaign Victory or
	  Defeat with a **"Continue Sandbox Campaign"** option.
  - **Tests**: added 16 targeted Build 118 regression assertions (`headless_tests.gd` 477/477,
    `fire_distribution_tests.gd` 15/15, `silent_running_tests.gd` 26/26, `--check-only` 0 errors).

- Build 117 (Full Codebase Audit: Gameplay & Simulation Bug Fixes, GPU/UI Performance Optimization,
  Text-Scaling/Modal Polish, Missing Prospector Alerts, Pirate Missile Scarcity & Security Hardening;
  2026-12-09; verified headlessly, not yet run visually in Godot):
  - **Tactical Combat & 4X Battle Bridge Fixes** (`scripts/playtest.gd`, `scripts/damage_resolver.gd`,
    `scripts/combat/firing_arcs.gd`, `scripts/combat/ship_menu_ops.gd`, `scripts/combat/boarding_ops.gd`,
    `scripts/ui/ship_card.gd`, `scripts/ui/salvo_card.gd`):
    - Scaled `mount_mags` proportionally to strategic `mag_pct` on battle entry and clamped `DamageResolver.take_ammo()` so partially depleted strategic ships never refill to ~100% on their first salvo.
	- Registered `"weapon_mount": [0.0, 180.0]` in `FiringArcs` and handled it in `_mount_direction()` / `_draw_arcs()` so Pirate Base (*Schronienie*) lasers bear 360° and launchers take no off-bore penalty.
    - Applied `MissileTypes.detect_mult` inside `_detected()` so enemy Stealth missiles stay hidden until 30% sensor range.
    - Prioritized `convoy_ships` and `base_ships` before escort/garrison ships at the 12-ship battle cap so objective freighters and Pirate Bases are never silently dropped.
    - Synced finite `missile_stocks` with salvo queueing, Extended-Range `mag_cost = 2` tube reloads, and proportional ammo loss on combat magazine hits.
    - Fixed enemy right-click menu fog-of-war name leak (`_shown_name()`), disabled `Board` with `0` shuttles/stealth, focused multi-ship right-click fire on the clicked enemy, allowed Standing Orders to fall back to available specialty missiles, added clean fallback for missing `custom:<id>` designs, preserved saved formations on multi-vector arrival, stopped audio/secured boardings on retreat, fixed `ShipCard` CO/boarding text overlap, and added specialty badges (`EXT`/`STL`/`EW`/`PRB`) to `SalvoCard`.
  - **Strategic 4X Simulation Fixes, Missing Prospector Alerts & Pirate Missile Scarcity** (all 14 modules
    under `scripts/strategic/*.gd`):
    - Fixed multi-hop fleets phasing through hostile blockades by checking arrival encounters before starting the next hyper-lane leg; advanced military convoys before encounter checks so escorts & convoys arrive together in the same ambush.
    - Fixed ambush-surviving convoys freezing permanently (and early-return cargo duplication exploit), scaled convoy CM refill proportionally, and detached refitting escorts cleanly before departure.
	- Fixed monthly auto-rearm fabricating free specialty missiles (strict conservation from empire stockpiles), and gave `"pirates"` drastically fewer specialty missiles (~94% Standard).
    - Restricted Prize Ship capture & Approval to actual player victories with surviving fleets, stripped `INS ` / duplicate `[Prize]`, started prize crew at 55%, and marked boarded/captured Pirate Bases cleared.
	- Fixed save/load downgrading custom Lv 5 Sidewalls / Lv 3 Drives, resetting `"custom"` BuLog ordnance lines, re-rolling ONI dossiers, and spawning 3 free officers / Rare COs on empty pools; persisted 64-bit `rng.state` and protected in-use `custom_*` designs from in-place overwrite.
    - Fixed WIA officer permanent deletion on direct replacement, blocked hyperspace crew/officer swaps, gave non-Rare CO grade & KIA status real combat weight, and stopped Rare CO entourage officer farming.
    - Fixed Diplomacy threat infinite-credit / approval exploit (capped at actual victim treasury + 120d cooldown + treaty break), purged/rejected stale inbox proposals on war/peace, blocked envoys to pirates/neutral, and immediately reverted Accelerated Academy at peace.
    - Fixed infinite battle loop on refitting ships (force-abort refit on retreat), cleaned up orphaned refit/repair jobs, added ownership check to `cancel_refit()`, reconciled ordnance on refit completion, and fixed `FleetSync` sibling stranding / launch-tick double movement / 3+ fleet angle collisions / Auto-Resolve `[SYNC]` cleanup.
    - Fixed ONI `syndicate_sweep` blaming innocent major empires, blocked self-sabotage, skipped Lv-5 Mastered fields in `steal_research` & BuRes budget burn, implemented Sensors Lv 3/5 2-hop/3-hop pirate sweeps, and made autonomous prospectors neutral while logging prominent `[MISSING PROSPECTOR] <Name> last seen at <Sys> on <Date>` alerts.
  - **Graphics, VFX, Audio & Star Map Performance** (`scripts/playtest.gd`, `scripts/ui/vector_vfx.gd`,
    `scripts/audio/tactical_audio.gd`, `scripts/strategic/strategic_map_ui.gd`, `scripts/strategic/ui/bureau_drawer.gd`,
    `scripts/strategic/strategic_state.gd`):
    - Batched all tactical CM diamonds and missile darts into single `RenderingServer.canvas_item_add_triangle_array()` GPU calls; precomputed `VectorVfx` hull breach crack offsets and `unit_circle()` shockwave vertices; viewport-culled offscreen sensor rings; eliminated duplicate beam pass; removed hot-loop `.filter()` closures and 10 Hz deep Dictionary diffs; added priority-aware `TacticalAudio` voice stealing (explosions > beams/launches > PD pings).
    - Added hyper-lane adjacency & Star Map hover-route caching, single-pass per-tick `system -> fleets` map, lightweight `BuLog.system_yard_mult()`, cached `ShipDesigner` JSON/evals, active-tab-only `BureauDrawer` refreshes, throttled `4x`/`8x` list rebuilds, and debounced slider/Settings disk writes.
  - **UI/UX Scaling Polish & Save/Data Security Hardening** (`scripts/strategic/ui/*`, `scripts/ui/floating_panel.gd`,
    `scripts/ui/game_settings.gd`, `scripts/ui/settings_overlay.gd`, `scripts/hit_location_grid.gd`):
    - Added clickable amber Missing Prospector alert banner on Star Map; fixed modal z-order (`Encounter` above `ShipDossierModal`) and blocked background hotkeys behind modals/Settings; added inline feedback & live `Selected: X / Y` readout inside `ShipDossierModal`; clipped `BureauDrawer` feedback so `Close (Esc)` never shifts off-screen; made `Diplomacy` AI Inbox scrollable + two-click `Declare War` confirmation; scaled `PopupMenu`/`SpinBox`/`TextEdit`, `top_bar`, `oni_dossier_cue_btn`, and `FloatingPanel` titles dynamically; fixed `BuLog` live `%` slider drag, `BuLog`/`ONI` dropdown preservation, `BuPers` custom class names, `ShipDesigner` tech-locked buttons, `BuShips` zero-yard cleanup, and native `HitGridPreview._get_tooltip()`.
    - Enforced `res://data/` path whitelisting (rejecting `..`), clamped `HitLocationGrid.from_rows()` bounds to `2..20`, added `is_finite()` checks in `FloatingPanel._load()`, and hardened strategic `from_dict()` with `typeof()` checks, valid system/transit verification, refund/credit clamping, and `force_*` roll resets.
  - **Tests**: added 23 targeted Build 117 regression assertions (`headless_tests.gd` 461/461, `fire_distribution_tests.gd` 15/15, `silent_running_tests.gd` 26/26, `--check-only` 0 errors).

- Build 116 (BuLog Per-System Missile % Sliders, Convoy Cargo Loading Times & Working Specialty
  Tooltips; 2026-12-09; verified headlessly, not yet run visually in Godot):
  - **Per-System Missile Production % Sliders** (`scripts/strategic/bulog_system.gd`,
    `scripts/strategic/ui/bulog_panel.gd`): replaced the single-choice Ordnance Line dropdown with
    5 auto-normalizing `%` sliders (`Std`, `EXT`, `STL`, `EW`, `PRB` summing to 100%, just like
    BuRes) plus live monthly round yields and quick `Std` / `Mix` presets.
  - **Military Convoy Cargo Loading Times** (`scripts/strategic/logistics_convoys.gd`,
    `scripts/strategic/ui/bulog_panel.gd`, `scripts/strategic/strategic_map_ui.gd`): dispatched
    military convoys now take realistic time to load cargo in dock before departing (`3.0d` Personnel,
    `4.0d` Spares, `5.0d` Standard Munitions, `6.0d` Mixed Resupply, `3.0-8.0d` Custom Specialty
    scaled by volume & specialty handling), show `LOAD` on the Star Map and live loading countdowns
    in BuLog, hold attached escorts until departure, and grant a **100% full refund** if cancelled
    before breaking orbit.
  - **Working Mouseover Tooltips on Custom Specialty Manifest & Dossier Inputs**
    (`scripts/strategic/ui/bulog_panel.gd`, `scripts/strategic/ui/ship_dossier_modal.gd`): fixed
    Godot 4 `Label.mouse_filter` (`MOUSE_FILTER_STOP`) and attached tooltips to both `SpinBox` and
    its inner `LineEdit`, showing missile descriptions, trade-offs, and live empire stockpile counts.
  - Bonus Save Fidelity Fix (`scripts/strategic/strategic_state.gd`): avoided respawning raided
    civilian traders on load when a save already has active civilian traffic.
  - Headless verification: `headless_tests.gd` 438/438 (+4 new Build 116 checks),
    `fire_distribution_tests.gd` 15/15, `silent_running_tests.gd` 26/26, `playtest.gd --check-only`
    0 errors.

- Build 115 (Right-Click Enemy Engage Orders, 4X Captured Prize Ships & Individual Specialty Missile
  Stockpiles / Production / Custom Convoys; 2026-12-09; verified headlessly, not yet run visually in
  Godot):
  - **Right-Click Enemy Target Command Menu** (`scripts/combat/ship_menu_ops.gd`,
    `scripts/playtest.gd`): selecting 1+ friendly warships and right-clicking any detected (or struck/
    boardable) enemy ship opens a dedicated Target Command Menu: `Attack / Engage Target`,
    `Stand-Off Attack (Kite)`, `Fire Missile Salvo Now`, `Launch EW / Jammer Salvo`, `Board with
    Marines`, `Demand Surrender`, `Active Ping / Illuminate`, and `Clear Standing Orders`.
  - **Captured Prize Ships Join 4X Strategic Fleets** (`scripts/strategic/strategic_state.gd`,
    `scripts/playtest.gd`): enemy warships captured by Marines during a strategic battle transfer
	into the player's victorious fleet as real `[Prize]` warships (keeping true `class_id`, damage,
	remaining ordnance, and receiving BuPers prize crew staffing + `+3.5%` Gov Approval).
  - **5 Individual Empire Missile Stockpiles & BuLog Specialty Production**
	(`scripts/combat/missile_types.gd`, `scripts/strategic/bulog_system.gd`,
	`scripts/strategic/ui/bulog_panel.gd`, `scripts/strategic/strategic_map_ui.gd`): empires track
	separate inventories for `Standard`, `Extended-Range (EXT)`, `Stealth (STL)`, `EW / Jammer`, and
	`Intel Probe`. Every owned star system has a selectable **Ordnance Line** manufacturing specialty
	rounds at slower realistic rates (`EXT 0.55x`, `STL 0.40x`, `EW 0.45x`, `PRB 0.60x`).
  - **Custom Per-Missile-Type Convoys & Finite Per-Ship Loadouts**
	(`scripts/strategic/logistics_convoys.gd`, `scripts/strategic/ui/ship_dossier_modal.gd`,
	`scripts/playtest.gd`, `scripts/combat/enemy_fire_ops.gd`): BuLog Military Convoys now offer a
	**Custom Specialty Ordnance Manifest** (exact `Std / EXT / STL / EW / PRB` quantities up to 400);
	warships carry finite per-type magazines (default ~75% Standard / ~25% specialty, customizable
	up to 100% Stealth in Ship Status Dossier when orbiting a friendly system, enforced & shown live
	in the tactical missile dropdown for both player and AI).
  - Upgraded `StrategicState` saves to `version: 6` with seamless `v1-v5 -> v6` migration.
  - Headless verification: `headless_tests.gd` 434/434 (+13 new Build 115 checks),
	`fire_distribution_tests.gd` 15/15, `silent_running_tests.gd` 26/26, `playtest.gd --check-only`
	0 errors.

- Build 114 (Slice 5 Timing Realism & ONI Dossier Notification Cue; 2026-12-09; verified headlessly,
  not yet run visually in Godot):
  - **Timed Government Petitions** (`scripts/strategic/politics_system.gd`,
	`scripts/strategic/ui/diplomacy_panel.gd`): Admiralty petitions now enter legislative
	deliberation scaled by the size of the ask (`Naval Triumph` 14d, `Maritime Trade Protection Act`
	25d, `Emergency War Bonds` 35d, `Wartime Accelerated Naval Academy` 45d) with live countdowns
	and automatic refund/shelving if denied or if peace arrives mid-debate.
  - **Timed Diplomatic Envoys** (`scripts/strategic/diplomacy_system.gd`,
	`scripts/strategic/ui/diplomacy_panel.gd`): Sending entreaties to rival empires dispatches
	envoys taking realistic transit & negotiation time scaled by treaty weight (`Border Ultimatum`
	10d, `Non-Aggression Pact` 18d, `Trade Pact` 28d, `Peace Summit` 35d), persisted in
	`pending_diplomacy` with live "ENVOY IN TALKS" countdown badges.
  - **Timed ONI Covert Execution** (`scripts/strategic/oni_system.gd`,
	`scripts/strategic/ui/oni_panel.gd`): Launching a staged covert op begins an infiltration timer
	scaled by complexity (`Syndicate Sweep` 15d, `Industrial R&D Espionage` 25d, `Munitions Depot
	Sabotage` 32d, `Spares & Yard Sabotage` 38d) with live infiltration progress before results land.
  - **Clickable ONI Dossiers Visual Cue** (`scripts/strategic/strategic_map_ui.gd`,
	`scripts/strategic/ui/bureau_drawer.gd`): When fresh Monthly ONI Intelligence Dossiers are
	published, a pulsing purple **`NEW ONI INTEL DOSSIERS READY — Click to Review`** banner appears
	below the top bar; clicking jumps straight to `ONI · Intel -> Monthly Intel Dossiers` and clears
	the unread flag.
  - Headless verification: `headless_tests.gd` 421/421 (+9 new Build 114 checks),
	`fire_distribution_tests.gd` 15/15, `silent_running_tests.gd` 26/26, `playtest.gd --check-only`
	0 errors.

- Build 113 (Strategic 4X Slice 5: Inter-Empire Diplomacy, Internal Politics & Admiralty Petitions,
  and Office of Naval Intelligence [ONI] with Monthly/Pre-Battle Dossiers, Funded Covert Ops &
  Timed Naval Prep Quests; 2026-12-09; verified headlessly, not yet run visually in Godot):
  Pure Statecraft & Intelligence Simulation (`scripts/strategic/diplomacy_system.gd` [NEW],
  `scripts/strategic/politics_system.gd` [NEW], `scripts/strategic/oni_system.gd` [NEW],
  `scripts/strategic/bupers_system.gd`, `scripts/strategic/bulog_system.gd`,
  `scripts/strategic/civilian_traffic.gd`, `scripts/strategic/logistics_convoys.gd`,
  `scripts/strategic/strategic_state.gd`):
  - **Inter-Empire Diplomacy** (`DiplomacySystem`): full bilateral relations (`-100..+100`),
	treaties (`Peace`, `Trade Pact` [+12% monthly trade Cr], `Non-Aggression`, `Truce` [180d],
	`War`), offensive War Declarations strictly gated below **35% Gov Approval** (defensive wars
	always allowed), Threats/Demands, and **Active & Reactive AI Diplomacy** (AI sends Peace
	Offers, Trade Pacts, Border Demands, and War Declarations into `diplomatic_inbox`).
  - **Internal Politics & Admiralty-to-Government Petitions** (`PoliticsSystem` + `BuPersSystem`):
	the Fleet petitions its Government (*Parliament & Prime Minister*, *Committee of Public Safety*,
	*Imperial Chancellery*, *Confederacy Diet*) for **Wartime Accelerated Naval Academy** (6-month
	mid-year graduations while at war at `-18` starting crew/officer quality, auto-reverts on
	peace), **Emergency War Bonds**, **Maritime Trade Protection Act** (+20% trade for 12 mo), and
	**Fleet Morale & Public Address**. Government approves or denies based on Approval + Urgency!
  - **Office of Naval Intelligence — ONI** (`OniSystem`):
	- **Monthly Intelligence Dossiers** on rival empires with fog-of-war error band tightened by
	  **BuRes Sensors** (`+/-28%` at Lv 0 down to `+/-6%` at Lv 5), plus **Pre-Battle ONI Dossiers**
	  embedded directly in the Encounter Modal.
	- **High-Stakes Funded Covert Operations** (`Standard` 120 Cr / `Heavy` 240 Cr / `Black-Budget`
	  380 Cr) covering **Munitions Depot Sabotage**, **Spares & Yard Sabotage**, **Industrial R&D
	  Espionage**, and **Deep-Space Syndicate Sweeps**.
	- **Optional Timed Naval Prep Quests** (`55d` deadline) issued whenever an ONI op is staged
	  (*Trojan Horse Capture* of enemy merchant/convoy, *5-day Electronic Recon Loiter*, or
	  *Informant Courier Drop*) massively boosting success (`+24..28%`) & slashing blown-cover risk;
	  blown cover drops relations (`-25`) and triggers **enemy counter-intel depot retaliation**.
  - Upgraded `StrategicState` saves to `version: 5` with seamless `v1-v4 -> v5` migration.
  UI Integration (`scripts/strategic/ui/diplomacy_panel.gd` [NEW],
  `scripts/strategic/ui/oni_panel.gd` [NEW], `scripts/strategic/ui/bureau_drawer.gd`,
  `scripts/strategic/ui/strategic_icons.gd`, `scripts/strategic/strategic_map_ui.gd`,
  `scripts/playtest.gd` [+0 lines, `BUILD_LABEL := "113"`]):
  - Added `Diplo · Politics` and `ONI · Intel` tabs to `BureauDrawer` (7 tabs total) and wired top-bar
	**Diplo** & **ONI** buttons with live incoming-proposal / quest-ready alert badges.
  - Star Map renders pulsing **`ONI QUEST`** target reticles on active quest stars and embeds the
	**Pre-Battle ONI Brief** into the Encounter Modal.
  - Tactical UI Crash Fix (`scripts/ui/ship_card.gd`, `scripts/ui/salvo_card.gd`): guarded child
	`queue_redraw()` loops with `if child is CanvasItem:` so hovering tooltips during live combat
	(when Godot 4.7 temporarily attaches an internal `PopupPanel` child window) never crashes with
	`Nonexistent function 'queue_redraw' in base 'PopupPanel'`.
  - Headless verification: `headless_tests.gd` 412/412 (+21 new Build 113 checks),
	`fire_distribution_tests.gd` 15/15, `silent_running_tests.gd` 26/26, `playtest.gd --check-only`
	0 errors.

- Build 112 (Strategic 4X Slice 4: Living Galaxy — Autonomous Civilian Traders & Prospectors,
  Physical Military Logistics Convoys, Targeted Depot Raiding, Claim Space Stations & Hidden
  Pirate Bases; 2026-12-09; verified headlessly, not yet run visually in Godot):
  Pure Simulation Modules (`scripts/strategic/civilian_traffic.gd` [NEW],
  `scripts/strategic/logistics_convoys.gd` [NEW], `scripts/strategic/frontier_ops.gd` [NEW],
  `scripts/strategic/bulog_system.gd`, `scripts/strategic/strategic_state.gd`):
  - **Autonomous Civilian Traders & Frontier Prospectors** (`CivilianTraffic`): 7 autonomous
	*Starhauler*/*Pegasus* merchants traverse hyper-lanes & Wormhole Junction earning bonus trade Cr
	(raidable by pirates/hostiles if unguarded), while 3 Frontier Prospectors survey unclaimed
	frontier systems to discover permanent Spares/Econ veins or unmask hidden Pirate Bases.
  - **Physical Military Logistics Convoys** (`LogisticsConvoys`): BuLog now dispatches physical
	*Starhauler*/*Pegasus*/*Daedalus* supply convoys (Missiles, Spares, Personnel, or Mixed
	Resupply) to forward fleets or depots with optional lockstep **Escort Fleets** and
	**Auto-Repeat**. AI empires also run supply convoys; intercepting a convoy triggers a real
	`convoy_ambush` **Command Battle (Tactical) vs. Auto-Resolve** encounter with 60% cargo loot!
  - **Targeted Enemy Depot Raiding** (`FrontierOps` + `BuLogSystem`): fleets controlling orbit over
	an undefended hostile system can raid **Munitions** (`-180..320` enemy missiles, `-50%` local
	missile output for 4 mo) or **Spares** (`-45..85` enemy spares, `-50%` local spares & `-35%`
	local shipyard speed for 4 mo), with 30-day cooldown and reciprocal AI border raids.
  - **Claim Space Stations & Hidden Pirate Bases** (`FrontierOps`): claiming an unclaimed frontier
	system costs `950 Cr + 220 Spares + 180 days` with a friendly guard fleet on station (pauses if
	unguarded, flips ownership + adds station & `+4%` Approval on completion). Hidden Pirate Bases
	periodically spawn Corsair packs until scouted and assaulted (`pirate_base` encounter featuring
	the armed **`Schronienie`** Pirate Transfer Station + Corsair escorts), yielding `+350 Cr`,
	`+90 Spares`, `+250 Missiles`, `+6%` Approval, and clearing the system to claim.
  - Upgraded `StrategicState` saves to `version: 4` with seamless `v1/v2/v3 -> v4` migration.
  UI & Tactical Integration (`scripts/strategic/strategic_map_ui.gd`,
  `scripts/strategic/ui/bulog_panel.gd`, `scripts/playtest.gd`):
  - Star Map renders amber Civilian Traders, teal Frontier Prospectors (with survey pulses),
	faction Military Convoys with dotted routes, Claim Station progress arcs, pulsing Pirate Base
	markers, contextual System Inspector action buttons, and tailored Convoy Ambush / Pirate Base
	Encounter modals.
  - **BuLog** adds a `World Production & Depots` | `Military Supply Convoys` toggle with full
	Convoy Dispatch form, Active Convoys list, Recall (80% refund), Raid Damage badges, and
	Civilian Traffic summary.
  - `playtest.gd` (+20 lines): spawns real *Starhauler*/*Pegasus*/*Daedalus* convoy freighters and
	armed *Schronienie* Pirate Base stations in tactical strategic battles, and fixed
	`_resolve_fleet_list()` so Build 111 `custom:` player designs also spawn cleanly in tactical
	strategic engagements.
  - Headless verification: `headless_tests.gd` 391/391 (+21 new Slice 4 checks),
	`fire_distribution_tests.gd` 15/15, `silent_running_tests.gd` 26/26, `playtest.gd --check-only`
	0 errors.

- Build 111 (Strategic 4X Slice 3: Modular Ship Designer, Drydock Refits, Ship Status Dossier,
  Movable Star Map Panels & Directional Multi-Vector Deployment; 2026-12-09; verified headlessly,
  not yet run visually in Godot):
  Modular Ship Designer & Drydock Refits (`scripts/strategic/ship_designer.gd` [NEW],
  `scripts/strategic/ui/hit_grid_preview.gd` [NEW], `scripts/strategic/ui/ship_designer_panel.gd`
  [NEW], `scripts/strategic/buships_system.gd`, `scripts/strategic/ui/buships_panel.gd`,
  `scripts/strategic/strategic_state.gd`, `scripts/playtest.gd`):
  - Added pure `ShipDesigner` engine covering 6 hull frames (`DD`, `CL`, `CA`, `BC`, `BB`, `SD`),
	cloning historical Ship Book classes, modular slot/counter budgets (broadside & chase
	missiles/lasers/grasers, salvo depth, CM storage, PD, CM launchers, ECM, decoys, sidewalls,
	core armor, impeller drive tier), BuRes tech perks, and procedural **11x19 SITS hit-location
	grid** generation (`HitLocationGrid.is_valid()` & `supports_depth()` verified on all 6 frames).
  - Embedded `ShipDesignerPanel` inside **BuShips** (`Shipyards & Drydock` | `Modular Ship Designer`
	toggle) with live specs and a color-coded `HitGridPreview`. Saved per-campaign custom designs
	appear immediately in the shipyard catalog and fight in tactical battles with full SITS book
	damage physics (`custom:<id>` inline pilot JSON loader in `playtest.gd`, zero external CSVs).
  - Added **Drydock Refits** (`BuShipsSystem.queue_refit()` / `cancel_refit()`): warships orbiting
	a friendly shipyard can refit to compatible custom designs of the **same hull frame &
	architecture** (35% Cr/Spares, 30% build time), preserving ship name, veteran crew, and BuPers
	officers while strictly blocking conventional -> future `pod_layer` refits.
  - Upgraded `StrategicState` saves to `version: 3` persisting `custom_designs` & `refit_queue`
	with automatic migration of Build 108-110 saves.
  Detailed Ship Status Dossier & Movable Star Map Panels (`scripts/strategic/ui/ship_dossier_modal.gd`
  [NEW], `scripts/ui/floating_panel.gd`, `scripts/strategic/strategic_map_ui.gd`,
  `scripts/strategic/ui/bureau_drawer.gd`):
  - Added `ShipDossierModal` (accessible by clicking any ship in the Star Map Inspector or BuShips
	Drydock) showing hull/missile/CM/crew bars, armament & defense profile, 11x19 hit-location
	mini-grid, full Bridge Wardroom & traits, one-click `Manage Wardroom (BuPers)`, and inline
	`Queue Drydock Refit` controls.
  - Wrapped Star Map **Active Fleets**, **System/Fleet Inspector**, and **Admiralty Dispatches**
	in drag-and-drop, resizable, minimizable, auto-saved `FloatingPanel` windows.
  Directional Multi-Vector Tactical Deployment (`scripts/strategic/fleet_sync.gd`,
  `scripts/strategic/strategic_state.gd`, `scripts/playtest.gd`):
  - Fleets record `last_from_sys` on arrival; when 2+ coordinated fleets join a battle from
	different star systems, `FleetSync.compute_directional_zones()` generates distinct inward-facing
	tactical deployment zones along each fleet's true galaxy approach vector.
  Headless tests (`scripts/tests/headless_tests.gd`): added `_test_build_111_ship_designer_and_polish()`
  (370 passed, 0 failed; `fire_distribution_tests.gd` 15/15; `silent_running_tests.gd` 26/26).
  Files: scripts/strategic/ship_designer.gd (NEW), scripts/strategic/ui/hit_grid_preview.gd (NEW),
  scripts/strategic/ui/ship_designer_panel.gd (NEW), scripts/strategic/ui/ship_dossier_modal.gd
  (NEW), scripts/strategic/buships_system.gd, scripts/strategic/ui/buships_panel.gd,
  scripts/strategic/ui/bureau_drawer.gd, scripts/strategic/fleet_sync.gd,
  scripts/strategic/strategic_state.gd, scripts/strategic/strategic_map_ui.gd,
  scripts/ui/floating_panel.gd, scripts/playtest.gd, scripts/tests/headless_tests.gd, and notes.

- Build 110 (Global Settings Menu [UI Text Size Scale] & Coordinated Multi-Fleet Simultaneous
  Arrival; 2026-12-09; verified headlessly, not yet run visually in Godot):
  Global Display & UI Text-Size Settings (`scripts/ui/game_settings.gd` [NEW],
  `scripts/ui/settings_overlay.gd` [NEW], `scripts/ui/main_menu_overlay.gd`,
  `scripts/strategic/strategic_map_ui.gd`, `scripts/strategic/ui/bureau_drawer.gd`,
  `scripts/playtest.gd`):
  - Added pure `GameSettings` persistence (`user://honor_fleet_settings.json`, strictly clamped
    `0.85..1.60`, comfortable `115%` default for 1920x1080) with non-drifting baseline metadata
    so scaling both the root `Theme` and per-control `font_size` overrides resizes every menu,
    Star Map label, Bureau panel, tooltip, and Tactical readout cleanly with zero per-frame cost.
  - Added `SettingsOverlay` modal with 5 one-click presets (`Small 95%`, `Standard 100%`,
    `Comfortable 115%`, `Large 130%`, `Extra Large 145%`), a fine-tune `85%-160%` slider, and
    a live text preview—accessible from the Main Menu, the Star Map top bar (new `settings`
    icon), and the Tactical HUD.
  Coordinated Multi-Fleet Simultaneous Arrival & Combined Battles (`scripts/strategic/fleet_sync.gd`
  [NEW], `scripts/strategic/strategic_state.gd`, `scripts/strategic/strategic_map_ui.gd`,
  `scripts/playtest.gd`):
  - Added pure `FleetSync` simulation: check 2 or more friendly fleets in the Fleet Outliner and
    right-click any target star system to plot a synchronized Time-on-Target strike. Closer/faster
    fleets automatically hold in orbit (`HOLD X.Xd -> Target`) and launch on the exact sub-day
    window so all participating fleets drop into the target system together.
  - Upgraded Star Map rendering to preview multi-fleet synchronized dashed routes + arrival ETA
    on hover, highlight holding fleets with golden-cyan rings, and display combined forces in the
    Encounter Modal.
  - Upgraded `StrategicState` (`pending_encounter`, `auto_resolve_pending`, `apply_tactical_result`
    — also fixing a subtle reference-aliasing bug when clearing `pending_encounter`) and
    `playtest.gd` (`_start_strategic_battle`) so ALL friendly (and hostile) fleets in the system
    fight together in one combined tactical battle (up to 12 ships per side) and return exact
	post-battle damage, ammo, losses, and officer casualties to each ship's parent fleet.
  Headless tests (`scripts/tests/headless_tests.gd`): added `_test_build_110_settings_and_fleet_sync()`
  (355 passed, 0 failed; `fire_distribution_tests.gd` 15/15; `silent_running_tests.gd` 26/26).
  Files: scripts/ui/game_settings.gd (NEW), scripts/ui/settings_overlay.gd (NEW),
  scripts/strategic/fleet_sync.gd (NEW), scripts/ui/main_menu_overlay.gd,
  scripts/strategic/ui/strategic_icons.gd, scripts/strategic/ui/bureau_drawer.gd,
  scripts/strategic/strategic_map_ui.gd, scripts/strategic/strategic_state.gd,
  scripts/playtest.gd, scripts/tests/headless_tests.gd, and these notes.

- Build 109 (Strategic 4X Campaign Layer — Slice 2: Four Bureaus, Annual Budget Ledger,
  After-Action Battle Return Fix & Zero-Failure Test Baseline; 2026-12-09; verified headlessly,
  not yet run visually in Godot):
  Project Standards & Bug Fixes (AGENTS.md [NEW], scripts/scenarios/scenario_data.gd,
  scripts/playtest.gd, scripts/tests/headless_tests.gd):
  - Added lean root `AGENTS.md` (4.3 KB) capturing Godot 4.7 strict typing rules, tab/LF
	hygiene, file boundaries, single-owner concurrency rules, and headless test commands.
  - Fixed tactical-to-strategic battle completion: added a centered **After-Action Battle
	Report** modal brought to the top of the UI hierarchy when any strategic battle ends
	(showing Victory/Defeat/Withdrawn, friendly & enemy ship fates, and wiped-out enemy fleet
	status) with **`Apply Results & Return to Strategic Map`** and **`Stay & Review Replay`**
	(keeping a guaranteed-on-top Return banner visible), plus canonical `ScenarioData` zone/
	terrain wiring so star-system asteroids, nebulae, stations, and wormhole junctions appear
	in strategic battles.
  - Fixed `ScenarioData.clamp_to_nearest_zone()` upper-edge boundary bug (`rect.end - 0.01`)
	and reconciled 13 pre-Build-93 legacy test assertions so all 3 test suites hit **0 failures**.
  Pure Strategic Bureau Simulation Modules (`scripts/strategic/`):
  - **BuPers** (`bupers_system.gd` [NEW]): Empire Crew Pool, Naval Academy tiers (`Austerity` /
	`Standard` / `Expanded`), recruitable officers (`CO`, `TAC`, `EWO`, `ATO`, `HELM`, `ENG`),
	galaxy-wide unique Rare/Legendary COs from `OfficerTraits` (with perks, drawbacks, and
	entourages), ship wardroom assignments, crew replenishment & drills, WIA recovery, and
	live officer/casualty sync across the tactical battle bridge.
  - **BuShips** (`buships_system.gd` [NEW]): 24-class construction catalog from `data/ships.tsv`
	& `data/class_mass.tsv`, Tier 1/Tier 2 shipyards, **Expand Slipways (+1 concurrent berth,
	up to 6 per yard)**, **Upgrade to Capital Yard (Tier 1 -> Tier 2)**, parallel slipway
	build queues (queue, reorder, cancel/refund), commissioning into fleets, smooth daily
	drydock repairs with 2x priority toggles, and AI replacement builds.
  - **BuLog** (`bulog_system.gd` [NEW]): Per-system production focuses (`Balanced`, `Munitions`,
	`Spares & Refit`, `Commerce`, `Hull Foundry`), upgradable Naval Depots (Tiers 1-3),
	emergency market procurement, and instant fleet rearming at friendly systems.
  - **BuRes** (`bures_system.gd` [NEW]): Undirected 6-field R&D % sliders (`Propulsion`,
	`Missiles`, `Energy`, `Defenses`, `Sensors`, `Logistics`) with lock-aware auto-normalization
	to 100%, qualitative breakthrough momentum bands, 30 named Honorverse breakthroughs, passive
	Sensors pirate-base sweeps, and both Star Map & tactical in-battle research modifiers.
  - **Annual Government Budget & Upkeep Ledger** (`budget_ledger.gd` [NEW]): Itemized annual
	statement & live cashflow forecast (Approval-scaled appropriation, monthly trade, fleet
	hull upkeep by squadron, BuPers payroll/academy, shipyard & depot maintenance, R&D spend),
	deficit shortfall penalties, and 20-year history archive.
  - Upgraded `StrategicState` saves to `version: 2` with bounds validation and automatic
	`v1 -> v2` migration for Build 108 campaigns.
  Admiralty Bureau UI (`scripts/strategic/ui/` [NEW], `scripts/strategic/strategic_map_ui.gd`):
  - Added tabbed `BureauDrawer` (`bureau_drawer.gd`), procedural vector HUD icons
	(`strategic_icons.gd`), and 5 event-driven panels (`bupers_panel.gd`, `buships_panel.gd`,
	`bulog_panel.gd`, `bures_panel.gd`, `budget_panel.gd`), wired to a compact icon-driven top
	bar (`BuPers`, `BuShips`, `BuLog`, `BuRes`, `Budget`, `ONI` + clickable stat icons with rich
	mouseovers so nothing clips at 1920x1080 or 1280x720).
  - Tuned Naval Academy graduation & Recruitment Desk refresh to occur once per year, hid `Hull
	Foundry` focus on non-shipyard worlds, and increased warship build times (~7-8 mo DD up to
	~2.5 yr SD) so every hull is a treasured asset.
  Headless tests (`scripts/tests/headless_tests.gd`): added `_test_build_109_strategic_slice2()`
  (344 passed, 0 failed; `fire_distribution_tests.gd` 15/15; `silent_running_tests.gd` 26/26).
  Files: AGENTS.md (NEW), scripts/strategic/bupers_system.gd (NEW),
  scripts/strategic/buships_system.gd (NEW), scripts/strategic/bulog_system.gd (NEW),
  scripts/strategic/bures_system.gd (NEW), scripts/strategic/budget_ledger.gd (NEW),
  scripts/strategic/ui/bureau_drawer.gd (NEW), scripts/strategic/ui/bupers_panel.gd (NEW),
  scripts/strategic/ui/buships_panel.gd (NEW), scripts/strategic/ui/bulog_panel.gd (NEW),
  scripts/strategic/ui/bures_panel.gd (NEW), scripts/strategic/ui/budget_panel.gd (NEW),
  scripts/strategic/strategic_state.gd, scripts/strategic/strategic_map_ui.gd,
  scripts/combat/beam_ops.gd, scripts/scenarios/scenario_data.gd, scripts/playtest.gd,
  scripts/tests/headless_tests.gd, and these notes.

- Build 108 (Strategic 4X Campaign Layer — Slice 1: Main Menu Launcher, Living Star Map &
  Tactical Battle Bridge; 2026-12-08; not yet run in Godot):
  Startup Main Menu Launcher (scripts/ui/main_menu_overlay.gd [NEW], scripts/playtest.gd):
  - Game now opens to a sleek launcher letting players jump straight into **Continue Strategic
	Campaign**, **New 4X Strategic Campaign** (with an inline 4-empire picker displaying pros,
	cons, annual budget, missiles, and approval for Manticore, Haven, Andermani, and Silesia),
	**Quick Tactical Battle / Scenarios** (1-click access to Deployment for tactical testing),
	or the **Scenario Editor**.
  Pure 4X Strategic State (scripts/strategic/strategic_state.gd [NEW]):
  - Procedurally seeds a **30-system Honorverse galaxy**: 4-5 core systems per major empire
	with 1-2 rare, high-value Shipyards per empire, 6 independent neutral minor polities
	(Grayson, Erewhon, Zanzibar, Alizon, Trevor's Star, Torch), and 6 unclaimed frontier
    systems (including 2 hidden pirate hideouts).
  - Interconnects systems via **Hyper-Lanes** (distance-weighted multi-day transit) and the
    **Manticore Wormhole Junction** (near-instantaneous `0.25 day` golden-cyan transit links),
    with Dijkstra shortest-time multi-hop pathfinding (`shortest_path()`).
  - Spawns starting Shipyard Guard, Border Patrol, Trade Escort, and roving Pirate Raider
    fleets with per-ship persistent `uid`, `name`, `class_id`, `hull_pct`, `mag_pct`, `cm_pct`.
  - Pausable real-time simulation (`step_days()`): advances fleets, runs monthly economy/missile/
    spare production and shipyard drydock repairs/rearming, processes the **Annual Government
    Budget** scaled by Political Approval, drives AI patrol/raider movement, and detects hostile
    system encounters. Persists to `user://strategic_campaign.json`.
  Interactive Vector Galaxy Map & Battle Bridge (scripts/strategic/strategic_map_ui.gd [NEW],
  scripts/playtest.gd):
  - Full-screen dark-space vector star map with territory halos, hyper-lanes, pulsing wormhole
    junctions, shipyard diamonds, pan/zoom camera, Fleet Outliner, System/Fleet Inspector,
    right-click multi-hop fleet dispatch with dashed route previews, pausable real-time speed
    bar (`|| / 1x / 2x / 4x / 8x` + `Space`), Admiralty Dispatches log, and upcoming Bureau
    tab bar (`BuPers`, `BuShips`, `BuLog`, `BuRes`, `ONI`).
  - **Encounter Modal & Tactical Bridge**: meeting hostile or pirate fleets pauses the galaxy
    and offers **Command Battle (Tactical)** (launches a system-matched tactical scenario with
    exact ship names, persistent hull %, and magazine %, returning surviving ships & battle
    results back to the star map via the top-right `Return to Strategic Map` button) or
    **Auto-Resolve**.
  Headless tests (scripts/tests/headless_tests.gd): added `_test_build_108_strategic_slice1()`.
  Files: scripts/strategic/strategic_state.gd (NEW), scripts/strategic/strategic_map_ui.gd
  (NEW), scripts/ui/main_menu_overlay.gd (NEW), scripts/playtest.gd,
  scripts/tests/headless_tests.gd, and these notes.

- Build 107 (Procedural Tactical Audio Engine & Beam Combat Refactor; 2026-12-08; not yet run in
  Godot):
  Procedural Tactical Audio (scripts/audio/tactical_audio.gd [NEW], scripts/ui/vector_vfx.gd,
  scripts/playtest.gd):
  - Synthesizes 14 distinct 22,050 Hz 16-bit PCM `AudioStreamWAV` clips once at startup in pure
    GDScript (zero external assets): `missile_launch`, `cm_launch`, `cm_intercept`, `pd_chatter`,
    `ecm_hum`, `ew_burst`, `beam_laser`, `beam_graser`, `sidewall_hit`, `hull_impact`,
    `ship_breakup`, `ship_explode`, `sensor_ping`, and `ui_commit`.
  - Plays through a fixed 14-voice `AudioStreamPlayer` pool with per-effect cooldown throttling
    (65-200 ms), pitch micro-variation, and viewport/zoom spatial attenuation (fuller presence
    when zoomed in on the fight; gentle roll-off for distant off-screen skirmishes; zero sound
    spam in 12v12 brawls). Also triggers muffled `hull_impact` pops on secondary wreck cook-offs.
  - Added `SFX` mute checkbox and `Vol` (0-100%) slider in Options alongside `Neon Glow` and
    `Warp Grid`, plus `M` keyboard mute toggle (disabled while typing in text fields).
  Beam Combat Subsystem Extraction (scripts/combat/beam_ops.gd [NEW], scripts/playtest.gd,
  scripts/ui/vector_vfx.gd):
  - Extracted `_beam_values()`, `_beam_reach()`, `_try_fire_beams()`, and `_fire_beams()` out of
    `playtest.gd` into `BeamOps` (`scripts/combat/beam_ops.gd`, Section 9 refactor candidate) with
    pure static helpers (`beam_values`, `beam_reach`, `effective_damage_range`).
  - Distinguished grasers vs. lasers both sonically (`beam_graser` vs. `beam_laser`) and visually
    in `VectorVfx.draw_neon_layer()` (thicker golden-white HDR graser beams vs. cyan lasers).
  Headless tests (scripts/tests/headless_tests.gd): added `_test_build_107_audio_and_beams()`.
  Files: scripts/audio/tactical_audio.gd (NEW), scripts/combat/beam_ops.gd (NEW),
  scripts/ui/vector_vfx.gd, scripts/playtest.gd, scripts/tests/headless_tests.gd, and these notes.

- Build 106 (Zoomed-In Close-Combat Draw & Sim Optimization Pass; 2026-12-08; not yet run in
  Godot; profiled from owner's Build 105 23-cycle replay where Cycle 20 spiked `draw` to ~60 ms
  and `sim` to 15-20 ms at 31 hx range):
  Drawing optimizations (scripts/ui/vector_vfx.gd, scripts/playtest.gd):
  - Replaced `_draw_dotted_link()`'s unclipped 12 px `while` loop of `draw_line()` calls (up to
    2,500-5,000+ calls/frame when zoomed in with 12-ship launch groups and enemy escort links)
    with Liang-Barsky viewport clipping (`VectorVfx.clip_segment_to_rect()`) + a single native
    `draw_dashed_line()` call.
  - Short-circuited `_ship_sighting_info()` on direct self-sighting (`lag == 0.0`) and
    `_viewer_sighting_info()` on `lag <= 0.0`, and added an auto-invalidating per-frame
    `frame_detected_cache` in `_draw()` so `_detected_ship()` is O(1) across all draw sub-passes
    and `NeonCanvas`.
  - Batched all 24 ship motion trails (`_append_trail_batch()`) and all escape pod blips into
    single `draw_multiline_colors()` calls, and culled zoomed-in range/probe circles whose
    perimeter lies completely off-screen (`VectorVfx.circle_perimeter_intersects_rect()`).
  Simulation & UI optimizations (scripts/playtest.gd):
  - Added O(1) `salvo_index` Dictionary for `_find_salvo()` (replacing O(C * M) linear scans
    inside `_step_cms()` during heavy 69-CM turns).
  - Throttled `_step_continuous_intel_pulses()` to 5 Hz (`INTEL_PULSE_SCAN_INTERVAL = 0.20 s`)
    and replaced `distance_to()` with `distance_squared_to()` in `_update_contacts()`.
  - Reduced `_update_status()` cadence during `exec` from 10 Hz to 4 Hz (`0.25 s`) and skipped
    rebuilding static group chips / button styles while a cycle is executing.
  Headless tests (scripts/tests/headless_tests.gd): added `_test_build_106_draw_cull()`.
  Files: scripts/ui/vector_vfx.gd, scripts/playtest.gd, scripts/tests/headless_tests.gd, and
  these notes.

- Build 105 (12v12 Simulation, Rendering & Replay-Export Optimization Pass; 2026-12-08; not yet
  run in Godot; profiled from owner's 25-cycle 12v12 Build 104 replay where 100+ active salvos
  dropped framerate to 2 fps):
  Simulation CPU optimizations (scripts/combat/defense_resolver.gd, scripts/playtest.gd):
  - Added per-tick O(M + C) defense caches (`_refresh_tick_defense_caches()`): precomputes
	in-flight CM expected kills (`tick_cm_kills_by_salvo`), ship threat flags
	(`tick_threat_auto_cm`, `tick_threat_screen_pd`), and shares `_queued_leakers(target)` across
	all ships (`tick_queued_leakers`, invalidated incrementally in `_launch_cm()`), eliminating
	the O(S^2 * M^2) bottleneck in `_cm_options()` and `_screen_passing_salvo()`.
  - Throttled AI/auto CM and auto-wedge decision scans to `CM_DECISION_INTERVAL = 0.20 s` (5 Hz
	instead of 20 Hz, firing immediately at T+0 of every cycle).
  - Added O(1) signature-safe memoization caches to `DefenseResolver.ecm_kills()` and
	`active_kills()`, and replaced `ecm_track.duplicate()` + `pop_front()` in `ecm_strength()`
	with direct indexing.
  - Added a `FRAME_SIM_BUDGET_US = 25000` (25 ms) frame-budget guard in `_process()` so extreme
	12v12 bursts gracefully slow sim speed instead of locking the game into a 2 fps catch-up loop.
  Rendering & GPU optimizations (scripts/playtest.gd, scripts/ui/vector_vfx.gd):
  - Batched all missile drive trails in `_draw()` into a single `draw_multiline_colors()` call
	(replacing 100+ per-missile antialiased `draw_polyline_colors()` allocations) and removed AA
	from hostile missile outlines.
  - Optimized `VectorVfx.draw_warp_grid()`: draws ~30 full-span static lines when no shockwaves
	are active, and uses a coarsened 20x14 grid with precomputed wave bounds & AABB rejection
	when ripples are active. Trimmed HDR 2D glow from 4 mip levels down to 2 (levels 0 & 1) and
	throttled idle planning-phase ember redraws to ~20 Hz.
  Replay sampling & export (scripts/playtest.gd):
  - Reduced in-battle snapshot frequency from 10 Hz (`0.1 s`) to 4 Hz (`REPLAY_SAMPLE_STEP = 0.25 s`,
	`REPLAY_EXPORT_EVERY = 2` keeping identical `0.5 s` export spacing) to cut deep-copy churn.
  - Added `replay_cycle_json_cache` so each finished cycle is stringified ONCE and concatenated
	incrementally into `honor_fleet_battle_replay.json`, eliminating multi-second end-of-turn
	freezes on 20+ cycle battles.
  Headless tests (scripts/tests/headless_tests.gd): added `_test_build_105_perf_caches()`.
  Files: scripts/combat/defense_resolver.gd, scripts/ui/vector_vfx.gd, scripts/playtest.gd,
  scripts/tests/headless_tests.gd, and these notes.

- Build 104 (Vector Glow, Geometry Wars Flair & Visible Hull Destruction; 2026-12-08; not yet run
  in Godot):
  GPU HDR 2D Bloom & Additive Neon Layer (scripts/ui/vector_vfx.gd [NEW], scripts/playtest.gd):
  enables `get_viewport().use_hdr_2d = true` paired with a `WorldEnvironment` (`BG_CANVAS`,
  `GLOW_BLEND_MODE_ADDITIVE`, `glow_hdr_threshold = 1.05`) so UI text and panels stay razor-sharp
  while HDR vector effects (>1.05) emit true GPU bloom. Added a dedicated `BLEND_MODE_ADD` child
  `NeonCanvas` node placed behind all UI controls (`move_child(neon_canvas, 0)`) rendering HDR
  beams, missile drive flares, Overthrust impeller surges, and the batched Geometry Wars neon
  light show. Added `Neon Glow` and `Warp Grid` toggles in Options.
  Reactive Space-Time Warp Grid (scripts/ui/vector_vfx.gd): subtle batched tactical vector grid
  that ripples outward on penetrating hits, EW bursts, ship destruction, and reactor explosions.
  Visible Hull Damage & Multi-Piece Breakup (scripts/ui/vector_vfx.gd, scripts/playtest.gd):
  - Penetrating missile, beam, and blast hits carve persistent jagged dark void craters into the
	struck broadside/end of the ship's vector silhouette, ringed by an incandescent molten rim
    that cools to scorched steel over 18 s.
  - Damaged hulls burn with flickering vector flames, intermittent electrical arcs, and trailing
    fire embers swept along ship velocity; when zoomed in close (`px >= 32`), fresh breaches vent
    white atmosphere frost and tiny tumbling EVA/crew silhouettes.
  - Destroyed ships split along 3-4 jagged fracture planes (forward hammerhead, central spine,
    aft hammerhead, plus a sheared armor slab on explosions) into independent drifting, spinning
    vector hull pieces with active compartment fires and staggered secondary cook-off explosions.
  Headless tests (scripts/tests/headless_tests.gd): added `_test_build_104_vector_vfx()`.
  Files: scripts/ui/vector_vfx.gd (NEW), scripts/playtest.gd, scripts/tests/headless_tests.gd,
  and these notes.

- Build 103 (Close-In Combat Rendering & Stutter Fix Pass; 2026-12-08; not yet run in Godot):
  Batched 2D vector drawing (scripts/playtest.gd): collapsed `_draw_light_show()` sparks & rings
  (previously up to 1,500+ individual `draw_line`/`draw_arc`/`draw_polyline` calls per frame) into
  4 batched `draw_multiline_colors()` calls; batched all countermissile trails, halos & crosshairs
  and all tumbling wreckage debris lines into `draw_multiline_colors()` calls.
  Capped O(1) FX ring buffers & overdraw clamps (scripts/playtest.gd): capped `fx_rings` at
  `FX_RING_MAX = 120`, replaced `fx_sparks.pop_front()` array shifts with O(1) ring-buffer
  overwrites (`fx_spark_cursor`, `fx_ring_cursor`), and clamped zoomed-in explosion/EW/ring fill
  radii to stop zoomed-in alpha overdraw from choking GPU fill rate.
  Baked parallax starfield (scripts/playtest.gd): replaced the 420-star per-frame GDScript
  `draw_rect()` loop with two baked RGBA8 GPU textures (`star_tex_far`, `star_tex_near`) scrolled
  with 8 wrapped `draw_texture_rect()` quads.
  Frame-batched combat log & `draw ms` readout (scripts/playtest.gd): `_log()` now buffers into
  `pending_log_lines` and `_flush_log()` pushes one batch per frame to `RichTextLabel` (running
  the BBCode strip regex once per batch instead of twice per line). Added smoothed `draw %.1f ms`
  next to `sim %.1f ms` in the bottom-right performance readout.
  Files: scripts/playtest.gd and these notes.

- Build 102 (Pre-defined Scenario Fleets + Override Toggle & Distinct Deployment Layouts; 2026-12-08;
  not yet run in Godot):
  Pre-defined fleets for all 10 built-in scenarios (scripts/scenarios/scenario_data.gd, playtest.gd):
  every built-in set-piece scenario now starts with curated, lore-appropriate fleets for both sides
  (e.g., *The Basilisk Station Sweep* starts with 1x Courageous CL + 2x Falcon DD pickets vs. 1x
  Conqueror CA + 1x Bastogne DD; *The Admiral's Trap* pits a 6-ship RMN strike wall against
  Mercer's Astra SD + escorts + First-Contact reinforcements). Enhanced `_catalog_index()` and
  added `_resolve_ship_path()` so scenarios can reference clean class IDs or full paths cleanly.
  Added an `Override scenario fleets` checkbox on the Deployment screen (unchecked by default so
  selecting a scenario uses its curated fleets; check it to unlock all fleet pickers and customize).
  Distinct deployment zone layouts & placement fixes (scenario_data.gd, scenario_runtime.gd,
  scenario_editor_ops.gd, playtest.gd): redesigned all 10 built-in scenarios with varied tactical
  geometries (North-vs-South, SW-to-NE diagonal convoy, central garrison vs. 2-axis assault,
  split far-west pickets vs. central dust ambush, Basilisk station orbit vs. NE ambush, etc.);
  fixed `_draw()` placement camera framing, `_fit_formation()`, `_on_place_form_pressed()`, and
  formation re-anchoring after `apply_after_fleet_build()` so custom deployment zones always
  display in their exact world locations and never snap back to the old default box.
  Headless tests (scripts/tests/headless_tests.gd): added `_test_build_102_scenario_fleets_and_zones()`.
  Files: scripts/scenarios/scenario_data.gd, scripts/scenarios/scenario_runtime.gd,
  scripts/scenarios/scenario_editor_ops.gd, scripts/playtest.gd, scripts/tests/headless_tests.gd,
  and these notes.

- Build 101 (Scenario Editor Overhaul & 6 New Set-Piece Missions; 2026-12-08; not yet run in Godot):
  Right-click context menus & customizable terrain (scripts/scenarios/scenario_editor_ops.gd,
  scenario_data.gd, scenario_runtime.gd): right-clicking any placed object in the Scenario Editor
  now opens a tailored context menu (Rename, Duplicate, Delete, plus type-specific options:
  Circle/Ellipse shape toggle, rotation, size presets up to 220 hx, Light/Standard/Dense density
  for nebulae & asteroids; Flip Side & Starting Facing for zones; Flip Owner, Pod Count 3/6/12,
  and Known/Hidden for minefields; Role/Truth/Speed for traders; Trigger config for reinforcements;
  Survivor count for crippled ships; Set Primary / Optional Objective Target right from the map).
  Asteroid belts and gas nebulae support click-and-drag sizing up to 250 hexes, rotated elliptical
  geometry, and live drag-edge resize handles under the new `Select / Move / Resize` tool.
  Editor QoL & deep customization (scenario_editor_ops.gd, scenario_runtime.gd, playtest.gd):
  added 30-step Undo (`Cmd+Z` / `Ctrl+Z` + Undo button), middle-mouse / `Space+Left-drag` camera
  panning, toggleable tactical measurement rings (`28 / 90 / 140 / 180 hx`), Delete custom scenario
  buttons (in both Deployment and Scenario Editor), **Timed Reinforcements & Triggers** (`Turn X`,
  `On First Contact`, `VIP Halfway`) with live hyper-translation spawning (`_spawn_scenario_reinforcement`),
  **Fleets & Per-Ship Starting Overrides** popup (Hull %, Impeller damage, Mag %, Loud/Silent/Dark
  start, and assigning any Rare Commander to any ship), and a **Quick-Test Loop** (`Test Scenario`
  + in-battle `Back to Scenario Editor` HUD button preserving your draft).
  6 New Set-Piece Scenarios (10 total built-in; scenario_data.gd, scenario_runtime.gd): added
  *The Basilisk Station Sweep*, *Double-Blind in the Dust*, *The Silesian Escort Gauntlet*,
  *Operation Broken Spear*, *The Admiral's Trap* (with new `capture_ship` boarding-capture objective),
  and *Wormhole Junction Attrition*.
  Headless tests (scripts/tests/headless_tests.gd): added `_test_build_101_editor_and_scenarios()`.
  Files: scripts/scenarios/scenario_data.gd, scripts/scenarios/scenario_runtime.gd,
  scripts/scenarios/scenario_editor_ops.gd, scripts/playtest.gd, scripts/tests/headless_tests.gd,
  and these notes.

- Build 100 (Set-Piece Scenarios & Visual In-Map Scenario Editor, section 6d item 4; 2026-12-08;
  not yet run in Godot):
  Scenario data & persistence (scripts/scenarios/scenario_data.gd [NEW]): added a complete JSON
  scenario format saved in `user://scenarios/*.json`, 4 built-in starter set-piece scenarios
  (`Convoy Run to Station Meridian`, `Hold the Silesia Jump Point`, `Operation Lifeboat`, and
  `Duel of the Iron Duke`), and pure multi-zone deployment geometry helpers (`contains_any_zone`,
  `clamp_to_nearest_zone`, `distribute_positions`).
  Visual In-Map Scenario Editor (scripts/scenarios/scenario_editor_ops.gd [NEW]): accessible via
  the `Scenario Editor...` button on the pre-battle Deployment screen. Lets the player click-drag
  multiple Friendly (yellow) and Hostile (red) deployment zones, place Asteroid Fields, Gas
  Nebulae, Neutral Space Stations, Jump Points, Minefields (toggleable Friendly or Hostile owner),
  Crippled Ships, and multi-waypoint Neutral / VIP / Suspicious Trading Craft routes, configure
  Primary & Optional objectives + Requisition rewards, optionally lock default fleets, and save
  scenarios straight into the pre-battle Scenario pick list.
  Scenario runtime & objectives (scripts/scenarios/scenario_runtime.gd [NEW], playtest.gd):
  - Multi-zone deployment: both friendly and enemy fleets distribute evenly across all custom
	deployment zones for their side, and friendly ships can be dragged freely between friendly zones.
  - Space terrain: Gas Nebulae cut passive sensor range to 40%, Asteroid Fields cut passive sensor
	range to 55% and add +2 MQL on shots through/into them, Neutral Stations provide docking rings,
	Jump Points track uncontested turn control, and scenario minefields spawn pre-armed for either side.
  - Primary & Optional objectives + live Objectives HUD: supports Defeat Enemy Fleet, Escort VIP
	to Station, Hold Jump Point for X Turns, Rescue Crippled Crew & Extract (board crippled ship
	within 22 hexes, then withdraw rescuing ship off the map edge—battle stays open until extracted),
	Duel Named Enemy Commander, and Investigate Suspicious Neutral Ship (board & inspect reveals
	Smuggler / Pirate Q-Ship / Innocent Merchant with a Captain's Decision popup: Release, Detain,
    or Destroy).
  Headless tests (scripts/tests/headless_tests.gd): added `_test_build_100_scenarios()`.
  Files: scripts/scenarios/scenario_data.gd (NEW), scripts/scenarios/scenario_runtime.gd (NEW),
  scripts/scenarios/scenario_editor_ops.gd (NEW), scripts/playtest.gd,
  scripts/tests/headless_tests.gd, and these notes.

- Build 99 (Options A, B, and C — Escape Pods & Officer Rescue + Wreckage Debris, Special Missile
  Types for both sides, Engineer Abilities, Alert & Surprise Polish, and Maneuver Carryover;
  2026-12-08; not yet run in Godot):
  Option A — Escape Pods, Officer Rescue & Drifting Debris (combat/escape_pods.gd [NEW], playtest.gd):
  destroyed ships now launch 4-10 visible blinking escape pods (scaled by tonnage, halved if the
  wreck exploded) and scatter 8-20 tumbling hull debris fragments that drift and cool over 45 s.
  In `_campaign_after_battle()`, surviving (non-KIA) named officers and COs (including Rare
  Commanders) on lost friendly ships roll for rescue (85% / 60% exploded when holding the field;
  25% / 10% when defeated), preserving their grades, XP, and officer traits onto the replacement
  hull (+2 requisition per rescued crew when holding the field).
  Option B — Special Missile Types, Both Sides (combat/missile_types.gd [NEW], combat/enemy_fire_ops.gd,
  playtest.gd): added a loadout selector on the Weapons bar (`Standard`, `Extended-Range` +60%
  endurance / 2 mag per tube / +1 MQL / +25% reload, `Stealth` 30% detection range / -35%
  endurance, `EW / Jammer` detonating at 14 hexes to foul sensors for 15 s and disrupt enemy CMs
  inside an 18-hex violet EM bubble, and `Intel Probe`). Enemy AI uses Extended-Range at long reach,
  leads waves with unlinked EW jammer packets, and slips Stealth salvos in from light ships.
  Option C — Tactical Mechanics Polish (combat/engineering_ops.gd, combat/ship_menu_ops.gd,
  playtest.gd): added Engineer Abilities (`Emergency Overthrust` +25%-+50% drive by ENG grade with
  5%-30% end-of-cycle impeller burnout risk; `Priority Impeller Repair` sorting drive nodes first
  at +2 DC roll / -1 non-drive), available via right-click Engineering submenu, Options checkboxes,
  and enemy AI. Polished Alert & Surprise: first spotting an enemy ship within 100 hexes while At
  Ease triggers a 10 s surprise vulnerability window and automatic wedge roll toward the threat;
  Tired amber stamina (<25%) drops Action Stations +1 to 0, adds +2 fumble chance, and slows wedge
  rolls 1.15x. Added Maneuver Timeline Carryover (`+10s Next` toggle + automatic carryover of
  fumble-delayed maneuvers into next turn's timeline). Also cleaned up the 4 unused `holds` local
  variable warnings in `playtest.gd`.
  Headless tests (scripts/tests/headless_tests.gd): added `_test_build_99_options_abc()`.
  Files: scripts/combat/missile_types.gd (NEW), scripts/combat/escape_pods.gd (NEW),
  scripts/combat/engineering_ops.gd, scripts/combat/enemy_fire_ops.gd,
  scripts/combat/ship_menu_ops.gd, scripts/playtest.gd, scripts/tests/headless_tests.gd,
  and these notes.

- Build 98 (full-battle multi-cycle replay export & salvo contact pruning; 2026-12-08; not yet run
  in Godot):
  Full-battle replay export (scripts/playtest.gd): `_export_replay_debug()` now writes both
  `user://honor_fleet_last_replay.json` (single most recent cycle) and
  `user://honor_fleet_battle_replay.json` (`format: "full_battle"`, containing every cycle in
  `replay_history` from Turn 1 through the latest turn) so the standalone replay viewer (v2) can
  play an entire engagement continuously from start to finish. `_ship_snapshot()` now also includes
  an explicit `"side"` field (`"friendly"` / `"hostile"`).
  Salvo contact pruning (scripts/sensors/contact_manager.gd, scripts/playtest.gd): added
  `ContactManager.prune_salvos(active_salvo_ids)` and called it each tick in `_update_contacts()` so
  dead and merged salvos no longer accumulate in `contacts_by_side` (eliminating ~250 stale salvo
  entries per 12v12 battle and keeping full-battle replay exports compact). Also prevented
  never-seen contacts (`last_seen < 0`) from dead-reckoning off-map.
  Headless tests (scripts/tests/headless_tests.gd): added `_test_build_98_salvo_pruning()`.
  Files: scripts/sensors/contact_manager.gd, scripts/playtest.gd, scripts/tests/headless_tests.gd,
  and these notes.

- Build 97 (Ship Card tooltips & 4-tier trait UI, officer traits, bridge-hit officer casualties,
  Wardroom rare commanders, and full enemy offense/defense system parity; 2026-12-08; not yet run
  in Godot):
  Ship Card tooltips & 4-tier trait separation (ui/ship_card.gd, playtest.gd, combat/officer_traits.gd):
  switched `ShipCard` to `MOUSE_FILTER_PASS` with native `_get_tooltip()` hit-boxes across the
  **CO / Character** row (gold accent), all 6 **station pips** (`TAC`, `EWO`, `ATO`, `HELM`, `ENG`,
  `CREW` — showing officer name, grade, XP, exact mechanical effect, officer traits, and casualty
  status), and all **Crew (`C·`)** and **Ship Hull (`H·`)** trait chips (distinct colors + full
  effect and earn/clear tooltips).
  Officer traits & hull quirks (combat/officer_traits.gd, damage_resolver.gd, combat/defense_resolver.gd,
  playtest.gd): added 11 per-post officer traits (`Sharp Salvo`, `Ghost Weaver`, `Quick Lock`,
  `Steady Track`, `Born Helmsman`, `Miracle Worker`, plus negative quirks) rolled for both friendly
  and enemy officers and displayed as gold/red corner dots on station pips + in the Wardroom. Added
  2 physical hull traits (`Nimble hull` -10% wedge roll time; `Hard-luck mag` +1 missile lost on
  magazine hits) separated from crew traits via `scope`.
  Bridge-hit officer casualties (combat/officer_traits.gd, playtest.gd): `brg` and `flg` hits on
  either side now roll for officer casualties (35% per hit; 25% KIA, 75% WIA). A fallen CO promotes
  an acting CO (XO) and recomputes command succession; a wounded/killed station officer drops that
  post by 1 effective grade for the battle (with KIA friendly officers replaced after battle).
  Named Rare / Legendary Commanders (combat/officer_traits.gd, combat/strike_ops.gd, playtest.gd):
  added 6 named rare/legendary COs (each with a strong perk and a real drawback such as `Entourage`,
  `Strict Taskmaster`, `Die-Hard`, or `Overprotective`), recruitable for Requisition in the Wardroom
  and occasionally commanding enemy flagships (35% chance).
  Enemy system parity — offense & defense (combat/enemy_fire_ops.gd, playtest.gd): enemy fleets now
  coordinate **Linked Salvos with Rendezvous** (C3.17, obeying light-speed comms range), use
  **off-bore combined tubes** (Build 90 Option 1) when turning or linking, roll **officer/crew/hull
  traits** and **rare enemy flag commanders** using identical combat modifiers, dynamically share
  **formation CM cover** and **C5.143 escort PD reserves**, and let undetected light ships **run
  silent** on long-range approach.
  Headless tests (scripts/tests/headless_tests.gd): added `_test_build_97_officers_and_parity()`.
  Files: scripts/combat/officer_traits.gd (NEW), scripts/damage_resolver.gd,
  scripts/combat/defense_resolver.gd, scripts/combat/strike_ops.gd,
  scripts/combat/enemy_fire_ops.gd, scripts/ui/ship_card.gd, scripts/playtest.gd,
  scripts/tests/headless_tests.gd, and these notes.

- Build 96 (tactical depth & rulebook completion: C6.113 sidewall leakage, C6.4212 SI core
  cascades, C5.143 escort PD reserves & donation caps, auto-wedge postures, and standing orders;
  2026-12-07; not yet run in Godot):
  Sidewall leakage (C6.113; damage_resolver.gd, playtest.gd): oblique broadside shots on the forward
  or aft shoulders (30–60° or 120–150° off bow) shift the 2d10+ hit location roll by -10 (forward)
  or +10 (aft); rolls < 2 or > 20 leak around the sidewall and re-roll onto the Forward or Aft end
  of the hit location table, noted in `_log_damage()`.
  SI Core Cascade (C6.4212; hit_location_grid.gd, damage_resolver.gd, playtest.gd): hitting a
  circular `'C'` box on a ship's Structural Integrity track rolls 2d10+ on the broadside table and
  applies every unique non-SI Core hit in that column (`core_cascade_codes()`; columns 2, 3, 19 and
  20 produce no cascade), logged clearly in amber.
  Escort PD reserve & kill donation cap (C5.143; combat/defense_resolver.gd, playtest.gd): added
  per-mount PD power budgeting (`pd_mount_budget`, `mount_pd_remaining_fraction()`,
  `escort_pd_donation_fraction()`). Escorts can now hold back 0–75% of their facing PD mount for
  self-defense (remaining share stays ready within the same 2 s cooldown window) and cap donated
  kills per salvo (`Hold PD` and `Max donate` controls in Defense Options). Threatened AI escorts
  automatically hold back 25%.
  Auto-defense wedge postures & standing orders (combat/defense_resolver.gd, combat/ship_menu_ops.gd,
  playtest.gd): unified AI and player auto-wedge logic (`Manual`, `Aggressive` 10+ msl / 24 hx,
  `Balanced` 6+ / 30 hx, `Cautious` 3+ / 40 hx; AI picks posture from captain personality) and added
  friendly Standing Orders (`Manual`, `Engage`, `Screen flagship`, `Stand off`) with `Aggressive /
  Balanced / Cautious` range postures in both the right-click ship menu and the new `AUTOMATION`
  compartment in Defense Options. Added Ship Card chips (`AUTO-WEDGE ...`, `ORDER: ...`,
  `ESCORT (HOLD XX%)`).
  Headless tests (scripts/tests/headless_tests.gd): added `_test_build_96_rulebook()` covering
  C6.113 leakage geometry, C6.4212 core cascade columns, C5.143 partial PD budgets, and auto-wedge
  postures.
  Files: scripts/hit_location_grid.gd, scripts/damage_resolver.gd, scripts/combat/defense_resolver.gd,
  scripts/combat/ship_menu_ops.gd, scripts/playtest.gd, scripts/tests/headless_tests.gd, and these
  notes.

- Build 95 (deployment drag fix, distinct missiles & countermissiles, and continuous light-speed
  fleet intel; 2026-12-07; not yet run in Godot):
  Deployment drag fix (playtest.gd): dragging a whole starting formation during placement now shifts
  its formation anchor with the ships (no tether lines back to the start position), and dragging a
  single ship or subset out of a starting formation cleanly detaches it (`_leave_formation`) so it
  stays where dropped instead of trying to fly back. `_begin_placement()` also reanchors formations
  if zone clamping nudged any starting ship.
  Distinct ordnance visuals (playtest.gd): friendly offensive salvos render as sleek **cyan swept
  darts** with cyan-blue drive trails; enemy offensive salvos render as broader **crimson/orange
  barbed spearheads** with fiery orange-red drive trails and a hot warning outline inside 28 hexes
  (both live and in replays); countermissiles now render as distinct **small interceptor diamonds
  with crosshairs** in **mint-emerald** (friendly CMs) and **violet-magenta** (enemy CMs), so CMs
  never blend into friendly cyan missiles or enemy crimson missiles.
  Continuous light-speed fleet intel (playtest.gd): added `target_history` (`0.5 s` samples up to
  120 s / 1,200 hexes), `sensor_holds` (origin-tagged holds for pings, probes, satellites, and
  minefields so distant fleets learn of them at light speed too), `_step_continuous_intel_pulses()`
  (streams periodic light-speed `INTEL` pulses every 8 s from spotting ships to distant friendly
  formations/ships > 40 hexes away), and `_viewer_sighting_info()` / `_displayed_ship_pos()`.
  Friendly ships always show live positions; when viewing through a distant fleet that relies on
  light-speed intel from another fleet across the map, enemy contacts plot at their **light-lagged
  reported position and heading** with a subtle cyan relay halo and `(-Xs)` lag tag.
  Files: scripts/playtest.gd and these notes.

- Build 94 (one-click fleet firing fix + clickable struck/captured hulks with boarding readout;
  2026-12-07; not yet run in Godot):
  One-click fleet firing (playtest.gd): fixed the bug from Build 93 replay where queuing a fleet
  salvo (both Sync launch and Linked salvo) required clicking Fire twice. Added `launch_spin.apply()`
  (and `activation_spin`/`impact_delay_spin`) at the start of `_on_launch()` so typed counts commit
  immediately on click; replaced destructive clamping in `_update_status()`, `_try_select_ship()`,
  and `_on_roster_picked()` with `_sync_launch_spin()` (`launch_spin_auto_full` / `launch_spin_user_val`
  with `set_value_no_signal()`). Selecting a formation, control group, or box selection now sets the
  salvo spinner to the **group's** full ready capacity instead of clamping to a single ship's tubes,
  never fights focus while typing, and stops snapping the spinner permanently to `1` after queuing a
  full volley.
  Clickable struck/captured hulks & boarding status card (playtest.gd, ui/ship_card.gd):
  `_try_select_ship()` now picks struck and captured hulks on the map (with a 4 px tie-breaker
  preferring living ships when overlapping), opening them on the Ship Card without changing your
  missile targets or active launch group; `_active_friendly()` guards `alive` so inspecting a
  friendly hulk never breaks helm/weapons controls; `_detected_ship()` keeps any ship with your
  Marines aboard or captured by you visible on the plot. `_ship_chips()` now keeps status chips on
  hulks (`STRUCK COLORS`, `PRIZE CREW`, `HOLDOUTS`, `BOARDERS %`, `BRIDGE TAKEN`, `INBOUND CRAFT`,
  disabled reason, `SI`), and `ShipCard` adds a dedicated **BOARDING** section with a 0–100% control
  bar (with 50% bridge tick), Marines vs. Defenders (or Prize Crew vs. Holdouts), inbound craft,
  boarding bonus, and next-round timer.
  Files: scripts/playtest.gd, scripts/ui/ship_card.gd, and these notes.

- Build 93 (ballistic inertia for exhausted missiles, linked salvos with rendezvous, AI surrender
  rework + Battle Stakes + flagship strike fix, and adjustable game speed; 2026-12-07; not yet run
  in Godot):
  Ballistic inertia for exhausted missiles (combat/missile_controller.gd, playtest.gd): when a
  salvo runs out of powered endurance, it no longer snaps to the launcher's slow drift velocity; it
  keeps its current flight velocity and heading (`powered = false`, `drive_exhausted = true`),
  checks segment collision against any ship in its path (`_ballistic_hit_ship`), and continues
  ballistically until it hits a ship or crosses the map edge (`withdraw_ops.edge_margin < 0`).
  Linked salvos with rendezvous (C3.17, section 6d item 9; playtest.gd): added `Linked salvo` as a
  3rd option on `sync_mode_option` (`Sync launch` / `Sync impact` / `Linked salvo`). Ships in the
  selected group within light-speed coordination range (`LINK_MAX_COORD_S = 8 s` / 80 hexes of the
  lead ship) launch on the same target toward a shared rendezvous point (`RV` ring on map). Closer
  sub-salvos arrive and wait without burning drive endurance; once siblings arrive (or after
  `LINK_RV_TIMEOUT = 14 s`), they merge into ONE combined salvo (`salvo_linked` event, `LINK`
  marker) with summed missile count and weighted MQL/warhead size that meets ECM, CMs, and PD as a
  single salvo.
  AI surrender rework & flagship fleet-strike fix (section 6d item 10; combat/officer_personality.gd,
  combat/strike_ops.gd, playtest.gd): fixed the Build 92 replay bug where crippled `Mars-B II`
  automatically surrendered 9 undamaged cruisers when it struck. Individual crippled AI ships now
  strike only themselves (`fleet_order = false`) and hand command to the next senior healthy ship;
  a separate `_ai_consider_fleet_surrender()` check orders a fleet-wide strike only when the whole
  fleet is beaten (`ratio < 0.35` with real fleet losses). Added a **Battle stakes** selector
  (`Ordinary` vs `Must hold`) on the Deployment screen (saved with deployment): under `Ordinary`,
  regular officers value their people's lives; under `Must hold`, striking is rare (`-4` on d10
  individual strike, `-35%` on fleet surrender); Hard-liners and Glory-seekers rarely strike under
  either setting.
  Adjustable game speed (section 6d item 12; playtest.gd): added a `1x / 2x / 4x / 8x` dropdown and
  `Auto 1x` checkbox next to `Commit 10 s` (plus `[` and `]` hotkeys), running the same `0.05 s`
  physics step faster during quiet approaches and automatically dropping back to `1x` on new enemy
  ship detections or incoming salvos within 40 hexes.
  Files: scripts/combat/missile_controller.gd, scripts/combat/officer_personality.gd,
  scripts/combat/strike_ops.gd, scripts/playtest.gd, and these notes.

- Build 92 (combat durability & long-range balance tuning + randomized enemy starting formations;
  2026-12-07; not yet run in Godot):
  Continuous ECM with soft saturation (combat/defense_resolver.gd, playtest.gd): replaced the hard
  1 s ECM blackout (which let synchronized high-MQL ballistic waves hit at ECM 0) with continuous
  ECM that engages every incoming salvo, losing -1 ECM strength per extra salvo arriving inside the
  same 1.0 s window (floor 0; wedge +12 unaffected). `_queued_leakers` uses the same saturation
  model so countermissile planning matches resolution.
  Plain SI boxes & natural-0 bow/stern guard (damage_resolver.gd, 14 heavy/capital `*_pilot.json`
  files): restored leading plain square SI boxes (`0`, no explosion check per C6.4211) on CAs (+1),
  BCs/AUX (+2), and AMC/SB (+4), and guarded natural-0 penetration rolls on bow/stern/sidewall-down
  hits so heavily out-scaled missiles (`damage < scale - 1`) damage outer hull instead of scoring
  free direct SI hits.
  Missile penetration dial (damage_resolver.gd): added `MISSILE_DEPTH_MOD = -1` on missile warhead
  penetration depth (also reflected in `expected_penetration`) so ships take heavier exterior
  sidewall/weapon/hull battering before core SI kills break them up.
  Enemy counter-fire & randomized starting formations (combat/enemy_fire_ops.gd, playtest.gd):
  lowered `LONG_SHOT_MIN_THROUGH` (0.25 -> 0.10), `AI_LONG_MIN_CLOSING` (1.0 -> 0.5 hex/s so slow
  capital ships like Astra can fire back), and raised `AI_LONG_DRIFT_MAX` (60 -> 85 s); enemies
  under fire always return ballistic fire and stay at full burn until inside `AI_FIRE_RANGE` instead
  of coasting broadside out of range. `_ai_form_up(true)` now randomly picks from all 5 fleet
  formations (`abreast`, `ahead`, `wedge`, `echelon`, `screen`) at battle start and spawns enemy
  ships directly on station (spacing 8 hexes for `screen`, 10 for others; `AI_FORMATION_MIN = 2`).
  Files: scripts/playtest.gd, scripts/damage_resolver.gd, scripts/combat/defense_resolver.gd,
  scripts/combat/enemy_fire_ops.gd, 14 CA/BC/AUX/AMC/SB `data/*/*_pilot.json` files, and these notes.

- Build 91 (SITS per-mount point defense fix, allied screening against passing salvos, maximized
  window fit for Turn 1 bottom HUD, and compact submenu ship menu; 2026-12-07; not yet run in Godot):
  SITS Point Defense fix (combat/defense_resolver.gd, damage_resolver.gd, playtest.gd): the old PD
  code summed every box across every mount on the ship (giving Reliant 32 boxes / 62.67 power—~15x
  the rulebook—which let PD solo 11-missile salvos and starved countermissiles of leakers). Now
  only the facing mount (`pd_mount_for`, or nearer hammerhead on a wedge hit) defends, rolling once
  at its leftmost surviving `pd_track` value (Reliant broadside 4, Star Knight 3, Falcon/Chanson 1;
  +1 Elite ATO) on a per-mount 2 s cooldown. `DamageResolver._lose_pd` tracks PD hits per mount
  (synced with damage-control repairs), and `_queued_leakers` / `_estimate` use the same per-mount
  math so countermissiles fire whenever waves actually threaten to leak.
  Allied screening (owner request, 2026-12-07; playtest.gd): ships not aimed at and not under threat
  themselves automatically screen allies. (1) Screening CMs (`_cm_options`): unthreatened ships
  engage enemy salvos aimed at allies that come within `AUTO_CM_RANGE` (40 hexes) even without
  "Cover escorts" ticked (logged as "screen CM"). (2) Passing-salvo PD (`_screen_passing_salvo` in
  `_step_missiles`): unthreatened allies (no salvo aimed at them within `SCREEN_SELF_THREAT_RANGE`
  = 25 hexes, defenses on, not at ease, wedge clear) fire their facing mount's PD at enemy salvos
  flying within `SCREEN_PD_RANGE` (5 hexes) on the way to another friendly ship.
  Bottom HUD Turn 1 fix (project.godot, playtest.gd): Build 90's screenshots proved the bottom ~50
  virtual pixels of the 1920x1080 window were hanging off the bottom of the screen (hiding `row3`
  and Messages on Turn 1 until `replay_section_panel` pushed `row3` up). `project.godot` now sets
  `window/size/mode=2` (Maximized), and `_fit_window_to_screen()` re-checks after 0.2 s and switches
  oversized windowed frames to Maximized so the full 1080p canvas fits inside the visible desktop.
  Right-click ship menu fix (combat/ship_menu_ops.gd): collapsed the 32-row flat menu (~800 px tall)
  into 9 compact top-level rows (~290 px) with hover submenus (`Formation`, `Spacing`, `Wedge`,
  `Countermissiles`, `Crew alert`) showing the current choice right in each submenu title, plus
  true OS screen-space coordinate conversion and deferred post-`popup()` clamping.
  Files: project.godot, scripts/playtest.gd, scripts/damage_resolver.gd,
  scripts/combat/defense_resolver.gd, scripts/combat/ship_menu_ops.gd, and these notes.

- Build 90 (owner playtest fixes, light-speed packet persistence, Option 1 missile volume, and full
  ship-data spec alignment; 2026-12-07; not yet run in Godot):
  Bottom HUD fit (playtest.gd): added `_fit_window_to_screen()` in `_ready()` so the 1920x1080
  window clamps to the usable desktop rect (accounting for title bar/menu bar/dock) and gave the
  bottom command bar a 6 px bottom margin. Fixes `row3` (Thrust / Maneuvers / Remove) and Messages
  being clipped below the window edge on Turn 1 until the Replay row pushed `row3` upward.
  Right-click ship menu clamp (combat/ship_menu_ops.gd): clamps `ship_menu` inside the viewport
  (8 px margin, `max_size` capped to viewport height) before and after `popup()`, so Emissions /
  Go dark never clip off the bottom of the screen.
  In-flight light-speed packets survive source destruction (playtest.gd, combat/strike_ops.gd):
  probe and satellite reports now travel in a battle-level `probe_reports` queue (with `probe_known`
  tracking and `_report_receiver` fallback to the surviving flagship) instead of living inside each
  probe dictionary, so destroying or exhausting a probe never deletes packets already in transit
  (logged with "(final transmission)" when the source is gone). Ship-to-ship sighting spans now
  snapshot the transmitter's position (`_note_sighting` / `_ship_holds`) and keep `contact_manager`
  live while delayed packets from a lost scout are still arriving. `light_signals` retain their last
  known `dest_pos` instead of snapping back to origin, and in-flight surrender replies re-route to
  the surviving flagship if the hailing ship is lost.
  Missile volume — Option 1 (combat/enemy_fire_ops.gd, playtest.gd): removed the AI's hardcoded
  10-missile salvo cap in `_ai_plan`, `_ai_cycle_volley`, and `_ai_fire_decision` (new
  `_ai_salvo_cap` uses the ship's best bearing broadside, e.g. Astra 20, Mars-B 11, Reliant 22).
  Player Off-bore launches now merge bearing and off-bore tubes into ONE combined salvo (powered MQL
  penalty scaled by off-bore share; ballistic +0) instead of splitting into two smaller salvos.
  Options 2 (full-hull fire ignoring arcs) and 3 (hybrid off-bore combined by default) recorded in
  section 6d for future consideration.
  Ship data spec alignment (all 30 `data/*/*_pilot.json` files + `_bridge_state` / `_mount_for_tube`
  fallbacks in playtest.gd): normalized `internals.bridge` across all 30 classes (25 previously
  stored it under `command`); added missing `life_support`, `communications`, and `hyper_generator`
  fields; added missing impeller tracks to Pegasus, Starhauler, and Mazur (`max_thrust_track: [0]`
  for stationary Schronienie); populated exact Ship Book 1 & 2 `magazines_total` (including
  countermissiles: Reliant 9632, Star Knight 1534, Astra 12960, Mars-B 1568, Mendelssohn 4160, etc.)
  and Telmach's 127 Marines; added standard `officers_and_crew` tables where omitted; fixed mount
  and range-band schemas on Liberator, Schronienie, and Mazur. Preserves each empire's canonical
  1905 PD tech differences.
  Files: scripts/playtest.gd, scripts/combat/ship_menu_ops.gd, scripts/combat/enemy_fire_ops.gd,
  scripts/combat/strike_ops.gd, all 30 `data/*/*_pilot.json` files, and these notes.

- Build 89 (item 5 of the owner's 2026-12-06 list: stealth, plus the owner's ECM / countermeasure
  light show; owner approved the plan 2026-12-07; not yet run in Godot):
  Stealth (new combat/stealth.gd, rules only; hooks in playtest.gd). Ship menu > Emissions > "Go
  dark" (planning only, acts on the selection like Run silent). A dark ship: drive and wedge off,
  coasts on its velocity with its heading held (no turning), wedge roll cancelled, move order
  cancelled; sidewalls down (DamageResolver.sidewall_value returns the track's last value, natural 0s
  burn no generator, beams get the C4.123 half range on every side); no ECM, decoys, point defense
  (own or as an escort, nor against boarding craft) or countermissiles; no missiles, beams, pings,
  probes or boarding craft. Enemy passive sensors find it at a tenth of range (14 hexes; probes and
  satellites 8). Pings still find it. Its passive sensors keep working and it still shares contacts.
  Satellites, minefields, pulses of probes already out and the surrender demand still work.
  "Wake up" takes 30 s in steps: 0-10 s reactors (found at 70 hexes), 10 s drive and wedge (full 140;
  the ship still coasts until the throttle moves), 20 s sidewalls and active defences, 30 s weapons,
  pings, probes and craft. Firing never ends stealth; it can't be done until fully awake (owner).
  "Go dark again" works part-way through waking. Silent running can't be changed while dark or
  waking (going dark clears it). Map: pale steel ring at the current detection range and a DARK or
  "WAKING: drive in N s" tag; card chip DARK / WAKING; throttle readout DARK: NO DRIVE. The escorts'
  countermissile planner expects everything aimed at a dark ship to leak. Player only. Known small
  gap: the planning preview ghosts use the current time, so a waking ship's ghost keeps coasting.
  Light show (playtest.gd, "light show" section at the end; Geometry Wars inspiration): ECM spins out
  three neon polygons (hexagon, square, triangle) with a spray of sparks, and a small burst on the
  threat side for each missile it defeats (blue-white when the wedge takes it); a decoy is a comet
  streaking off its mount with a flare at the end; point defense streams gold tracers toward the
  threat with a burst per kill; countermissile kills are an ice-blue starburst at the salvo (a grey
  fizzle on a miss). Friendly palette cyan/magenta/green/blue, enemy orange/rose/yellow/pink. Shown
  for your ships, and for enemy ships and salvos only while you can see them (the old ECM rings were
  drawn even for unseen enemies). Not in replay review (the replay keeps its old effects). Constants
  FX_* at the top of the section; at most 700 sparks.
  Files: NEW scripts/combat/stealth.gd; scripts/playtest.gd, scripts/damage_resolver.gd,
  scripts/combat/ship_menu_ops.gd, scripts/combat/boarding_ops.gd; these notes.
  Fix (2026-12-07, owner's crash on a boarding capture): boarding_ops._capture_ship called
  g._send_strike_notice, which had moved to strike_ops.gd in the playtest.gd split; it now calls
  g.strike_ops._send_strike_notice (with a warning if missing). Also renamed the local "ready" in
  _queued_leakers to pd_ready (shadowed Node's ready signal). The "path" shadow warning in
  hit_location_grid.gd:18 is harmless and left for the playtest.gd consolidation pass.

- Build 88 (item 4 of the owner's 2026-12-06 list: contact-sharing pulses; not yet run in Godot):
  When a ship's own sensors see an enemy for the first time, or again after losing it (a new sighting
  span in _note_sighting, gaps over SIGHT_JOIN_S = 0.5 s), a faint pulse leaves the detecting ship for
  every ship of its side that does not yet hold the contact (_spawn_contact_pulses, run at the end of
  the ship part of _update_contacts). It uses the same 10 hexes/s lag as _ship_holds, so it arrives
  exactly when that ship learns of the contact. Each receiver gets one pulse per contact from the
  nearest ship that saw it, and none again for CONTACT_PULSE_GAP_S = 6 s (so a flickering edge-of-range
  contact or a 12 v 12 fleet does not become a tangle). Drawn as a thin trail and a small soft dot with
  no label (light signal flag "faint"): blue-white for your side; orange for the enemy's, shown only
  while you can see the enemy ship that sent it. Ping echoes and probe/satellite reports are not pulsed
  (they reach the whole side at once). Not shown in replay review.
  Check in Godot: send the Falcon out to detect the enemy; pulses fan back to the other ships and each
  ship's picture updates as its pulse lands.

- Build 87 (not yet run in Godot): map edge 25% smaller (HALF_FACTOR 12 -> 9, so 18 x the starting
  distance across, 3600 hexes at 200). Countermissile fix (owner playtest 2026-12-07, "hardly any
  countermissiles fired"): the auto-CM planner judged each inbound salvo alone against the ship's whole
  ECM and PD, so Reliant (32 PD boxes) saw every salvo as harmless; but ECM handles one salvo per 1 s
  window and a PD box needs 2 s to fire again, so salvos arriving together ran both dry (the log shows
  10 missiles hitting at "ECM 0, PD 0" after earlier salvos used them). New _queued_leakers(target):
  walks every salvo aimed at the ship in arrival order, spending the ECM window and the ready PD boxes
  (best first, one per missile) exactly as the real resolution does, minus countermissiles already in
  flight, and returns expected leakers per salvo. _cm_options uses it (cached per target per call);
  _terminal_leakers is no longer called. The enemy's escort CMs use the same options, so they also fire
  more often. Check in Godot: log lines "(auto CM, standard): engages salvo" appear when several salvos
  arrive close together, and Reliant takes fewer saturation hits.

- Build 86 (owner changes after the Build 85 playtest, 2026-12-06; not yet run in Godot):
  Map edge 8 times larger: HALF_FACTOR 1.5 -> 12 in withdraw_ops.gd, so the square is 24 x the
  starting distance across (4800 hexes at 200). ZOOM_MIN 0.5 -> 0.03 so the whole map can be seen.
  Withdrawn ships now score the other side a quarter of their points, half if they left disabled
  (_ship_victory_points; withdrawn_disabled is recorded when the ship leaves).
  Speed by tonnage (HOUSE): book thrust is 3 for almost every warship, so all moved alike
  (max_speed = thrust x 0.5 hex/s, accel = thrust x 0.05). Now both are multiplied by
  clamp((250,000 / tons)^0.25, 0.7, 1.5) using data/class_mass.tsv: Falcon 2.06 hex/s, Chanson
  2.01, Courageous 1.95, Apollo 1.78, Crusader 1.51, Star Knight 1.43, Mars-B 1.28, Reliant 1.09.
  Unknown mass keeps the book speed. Constants SPEED_* above _ship_tons in playtest.gd. Formations
  still move at their slowest ship's speed.

- Build 85 (item 3 of the owner's 2026-12-06 list: map edge and withdrawal; not yet run in Godot):
  New combat/withdraw_ops.gd. Map edge: a white square, 3 x the starting distance across (600 at
  the usual 200), centred between the sides. A ship touching it (within 1 hex) leaves as withdrawn:
  alive = false and withdrawn = true, out of formations, drawn nowhere, roster says WITHDRAWN. The
  other side scores 0 for it (_ship_victory_points), salvos aimed at it retarget, and a friendly
  withdrawn ship keeps its officers (campaign treats it as a survivor). End of battle: all enemy
  gone or withdrawn is a Victory with a note; whole friendly fleet withdrawn logs "Withdrawn", not
  Defeat (the enemy holds the field, and takes hulks and satellites as before).
  Withdraw order: the "Withdraw fleet" button (campaign row; reads "Cancel withdrawal" while
  active). The flagship sends it to each ship at light speed (a WITHDRAW pulse, like STRIKE). On
  arrival a ship goes full burn to the closest edge that does not face the enemy (an edge is
  excluded when its direction is within 60 degrees of the enemy's: dot > 0.5). Enemy position:
  contacts you hold, else where it started. A formation shares one edge, chosen from its anchor, so
  it stays together. Cancel travels the same way; ships then coast. New helm orders on a ship end its
  withdrawal at the next commit. Dashed line to the edge point for withdrawing friendlies.
  Enemy commander (_ai_consider_withdraw, each commit from turn 3): needs fleet strength under 0.5 of
  yours AND under 75% of its starting strength; chance = (0.5 - ratio) x 150 + up to 25 for
  crippled ships + personality (cautious +20, compassionate +15, honourable -10, hard-liner and
  glory-seeker never), logged like the surrender weigh-up. Withdrawing enemies fire nothing and
  skip AI planning/steering. Constants at the top of withdraw_ops.gd.
  Note: ships that run from damage (ai_withdraw) can now reach the edge and leave too.
  Check in Godot: white square; press Withdraw, pulses go out, formations leave together and not
  toward the enemy; ships vanish at the edge and are listed WITHDRAWN; Cancel works; enemy log
  "weighs withdrawing" once it is losing.

- Build 84 (item 2 of the owner's 2026-12-06 list: the Marines rule; not yet run in Godot):
  A ship with your Marines aboard (a boarding fight under way, or taken as a prize) is off every
  target list for your side, and the same holds for the enemy: _enemies_of() filters her out (so
  nearest-enemy, held contacts, blind-salvo seekers and retargeting skip her), _target_of / fleet
  target / manual fire targets skip her, both spread-fire lists leave her out, minefields skip her,
  and _launch() and _fire_beams() refuse as a last check ("X holds fire: our Marines are aboard Y").
  Helper: _boarders_aboard(ship, side). If the boarders are repelled the protection ends.
  Turn-away order: when a craft docks (boarding_ops._send_turn_away) it signals every salvo of its
  side still homing on that ship. The signal leaves the craft's position at light speed (10 hexes/s,
  faster than missiles at 6) to each salvo, drawn as a green "TURN AWAY" pulse, with a flash at the
  craft. A salvo that hears it retargets (the usual retarget MQL penalty) or drifts if nothing is in
  reach; one too close to hear it in time still hits, risk to your own Marines included. Enemy
  craft do the same for enemy salvos; their pulses draw only within sensor range of your ships.
  Check in Godot: dock a craft while salvos are inbound; pulses fan out; salvos turn onto other
  ships; no new salvo or beam fires at the boarded ship; Marines repelled, she is a target again.

- Build 83 (item 1 of the owner's 2026-12-06 list: fixes; not yet run in Godot):
  Free repairs (owner answer 4): CampaignState.FREE_REPAIRS = true. A battle no longer saves destroyed
  systems to the drydock list, so no ship starts damaged or Jinxed. A save from before Build 83 that
  still lists broken systems is repaired at the next deployment (log line; Jinxed removed). The
  Drydock button stays, and the old rule comes back by setting the constant to false. To revisit
  when the campaign mode exists.
  Carried-over satellites: one left from an earlier battle now reads "left from an earlier battle"
  beside its id (it was only "S1"). Red = enemy-owned, as before.
  Enemy turns broadside (combat/enemy_fire_ops.gd): inside AI_FIRE_RANGE + 45 hexes a ship checks
  every 5 degrees for the heading that brings the most tubes to bear; if that beats bow-on it turns
  to it and coasts (a formation's anchor takes the lead ship's heading). Beyond firing range it only
  does so while closing at 1 hex/s or more. A salvo planned for the cycle waits (retried every 2 s)
  until 60% of those tubes bear, then fires; a ship that cannot get there (3 cycles) fires with what
  bears. Log: "X turns broadside to bring N of M tubes to bear on Y".
  Hopeless long shots: a long ballistic shot (beyond 90 hexes) is held unless at least 25% of a
  10-missile salvo is expected to get past the target's ECM, decoys and point defense at launch
  range (the Build 81 replay: 9 of 10 stopped at 110-130 hexes, MQL 14-16). Hold reason says why.
  New constants at the top of enemy_fire_ops.gd (BROADSIDE_*, LONG_SHOT_MIN_THROUGH).
  Check in Godot: enemy log line "turns broadside"; salvos start about one cycle later than before,
  from a side-on ship; no long salvos at a Falcon behind full ECM; Crusader starts whole; "S1" label.

- Build 82 (bug fixes from the owner's Build 81 playtest, 2026-12-06; no new features):
  Daedalus showed "simple damage": the hand-made CSV wasn't being found or read. Pilot JSON can now
  carry its hit table inline (hit_location.rows: [{"roll": "2-3", "cells": [...]}, ...], cells
  forward to aft, as in the CSV); Daedalus uses that. A missing CSV now gives a Godot warning.
  Clicks and drawing near the bottom: the code treated the bottom PANEL_H (330 px) as the command
  panel, but the visible rows are shorter, so on a 1041 px window about a third of the map ignored
  clicks, and ships there were skipped by the draw cut-off (only their trail dot showed). Now only
  the visible rows block clicks (_over_cmd_panel), the map is framed above the rows' real height
  (_cmd_panel_h), and ships behind the panel are still drawn under it.
  One ship acting alone: Option-click picks one formation ship (it already did), and now its helm
  orders go to that ship, not the formation guide; at its first move, heading, throttle, maneuver
  or broadside order it leaves the formation (_is_solo, _detach_solo). Shift/Cmd-click messages now
  say "added to / removed from the selection" (they said "synchronized launch group").
  No-contact readout: SALVO / TUBES READY / MISSILES tiles, and the salvo count limit keeps
  updating (Build 81 skipped the whole strip without a target).
  Aiming line stuck after Commit (a Build 81 bug): Manual Fire aiming wasn't cleared at the commit
  and the line drew outside the plan phase. Commit now clears every aiming mode; Esc cancels them.
  Blind salvos (owner: missiles have their own, weaker sensors): seekers (30 hexes; ships 140,
  probes 80) work the whole flight, also passively while coasting (a coasting salvo that finds a
  ship lights its drive). At the aim point with nothing found it cuts its drive, keeps what is left,
  and waits 30 s (BLIND_LOITER_S) with seekers on before it is lost.
  Checkboxes: white outlined boxes (generated icons) on every checkbox.
  Crusader starting damaged and the probe destroyed at the start (not confirmed from code):
  likely saved campaign state, a drydock list on the first Crusader's record and a satellite left
  on this map in an earlier battle that the enemy fleet starts on top of. Reset campaign now also
  clears every ship record and map record explicitly; an inherited satellite that is shot down is
  removed from the map record at once (so a restart doesn't bring it back). Campaign > Drydock
  (before the first cycle) also clears a drydock list.
  Broadside with no contact now says so and leaves heading and throttle alone.
- Build 81 (owner's requests and answers of 2026-12-06):
  Each ship's own sensor picture. Every tick the game notes which of a side's ships sees each enemy
  (sightings). A ship knows an enemy when its own sensors see it, or when a sighting report from
  another ship of its side has had time to reach it at light speed (10 hexes/s: news from a ship
  140 hexes away is 14 s old). The map, roster and click-selection show what the selected ship (or
  the selected linked group) knows; with nothing selected, the flagship. Select a ship that hasn't
  had the report yet and the contact disappears (owner's rule). Ping echoes and probe or satellite
  pulses still count for the whole side at once.
  Blind fire (owner: with no contact, firing must be done by hand). A friendly ship now only aims at
  enemies it holds itself (_target_of, _ship_holds). With no contact in the firing group the Fire
  button reads "Fire blind": press it, a dashed orange line runs from each firing ship to the cursor
  with a crosshair and the range, and a right-click queues the salvo at that point with the usual
  missile count, launch time, ballistic and activation settings (sync impact falls back to a common
  launch time). Manual Fire with no contact does the same at the commit (powered, full salvo). A
  blind salvo flies to its point; once its drive is lit its seekers lock on to any enemy ship within
  30 hexes (+2 MQL); at the point, or out of drive, with nothing found, it cuts its drive and drifts
  like a lost salvo. Queued blind salvos show a dashed orange line and crosshair. A queued salvo
  whose target the ship no longer holds at launch flies blind to the last reported position.
  The enemy: an enemy ship only launches at a ship it holds itself (same light-lag rule); otherwise
  it holds its fire. It never fires blind (added to the parity gaps, 6e item 11).
  Daedalus rebuilt as a fleet support and logistics ship (owner: light, mostly defensive armament,
  large, modern): 1.9M t on a Starhauler-size hull, 16 size-7 tubes and deep magazines, heavier CM,
  PD, decoy and ECM tracks than the Reliant, scale 5, core armor 2, thrust 3, 6 minefields and 8
  satellites, 140 points. Its own hit table: data/rmn/daedalus_hit_location.csv (the Starhauler grid
  with weapons, defenses, magazines and sidewall generators on the outer rows). class_mass.tsv row:
  1,900,000 t.
  Answers recorded (section 4 and 6a): coasting-missile detection stays 40 hexes; PD strength stays;
  synchronized launches become one linked salvo (now planned after the Build 82 fixes, section 6d item 9); AI surrender to
  value lives over victory unless the battle must be won (planned after that, section 6d item 10); fight
  length: keep the book numbers; scout search: 5-10 game minutes; replay format question closed.
  Found while reading the data: the code reads a ship's bridge from internals.bridge, but
  reliant_pilot.json has it under command.bridge, so Reliant's bridge may never take damage
  (section 5).
- Build 80 (+ data): added the Daedalus engineering class (data/rmn/daedalus_pilot.json, class_mass.tsv row).
  Otherwise refactor only. Five blocks moved out of playtest.gd into combat/*_ops.gd: boarding_ops (boarding
  craft, fights, captures, AI boarding, boarding drawing), strike_ops (strike colours, fleet strikes, strike
  notices, demands, AI surrender), ship_menu_ops (right-click menu), enemy_fire_ops (_ai_plan_all, _ai_plan,
  cycle volley, fire spreading, fire decision, fire plan), engineering_ops (engineering stores). Pattern: each
  is a RefCounted with `var g` (the playtest scene); code reads `g.some_var` / `g._some_func()`. State and
  constants stay in playtest.gd. Playtest holds one typed instance per module (`boarding_ops` etc., made at the
  top of `_ready`) and calls `boarding_ops._launch_queued_boarding()`. Inside the modules, `var x := ...` became
  `var x = ...` (calls through `g` return Variant, which `:=` rejects). To move another block the same way: the
  script is scratch work, not kept in the repo; ask for it again, or do it by hand following this pattern.
  Playtest 11,661 -> 10,639 lines. If a module function fails at run time with "Invalid access to property or
  key" it is a missed `g.` prefix: add it.
- Build 23: replay crash fix; all rolls use 2d10- (A1.2); ECM table rows combined for odd salvo sizes
  (C5.125); weapon hits land on the mount facing the attacker (C6.412-413); magazine hits lose 2d10-
  missiles (C6.433); firing-arc tests run.
- Build 24: book damage model (C6.2); per-mount magazines; decoys (C5.124); wedge roll defense
  (C5.122, C5.141, C6.111); CIC hits count as fire control (C6.443).
- Build 25: planning panel shows how many hits should get through the sidewall; ship card shows
  structure left, sidewall values and wedge state; "state" shadowing warning fixed.
- Build 26: queued salvos reserve the tubes that will bear at the planned heading; tubes swap in if
  the ship turned; TUBES BEAR planning tile; clearer arc messages; fixed a missed T+4 launch.
- Build 27: Broadside button (plans the heading with the most tubes bearing); fire-when-ready holds
  queued salvos until tubes bear (linked salvos wait together); off-bore tube launch (house rule).
- Build 28: Broadside also cuts the drive. Ships coast at their current velocity (status COASTING)
  so formations stay together; moving the throttle resumes thrust.
- Build 29: maneuver orders on the time bar (Broadside, Turn to planned heading, Turn back, Coast,
  Resume thrust, Wedge port/stbd/level). Path preview follows queued maneuvers. Queuing a turn logs
  how long it takes and warns if it runs past T+10.
- Build 30: coasting enemy salvos are detected inside 40 hexes (was 10). The countermissile prompt
  waits until a salvo is actually tracked, picks a friendly ship that can fire, and lists why any
  ship cannot. Countermissiles are drawn larger, with a tail.
- Build 31: order list beside Clear queue; pick a queued order and press Remove to take it off the
  time bar (its tubes or CMs are freed).
- Build 32: bridge damage and crew checks (C6.441); disabled ships drift; AI may strike its colors;
  player Strike colors button; victory points at the end (D2.223-224, partial).
- Build 33: automatic countermissiles. CM posture per ship (manual / light / standard / heavy),
  CM reserve, Cover escorts. Ships launch once their track is good enough; pause prompt only on manual.
- Build 34: escort point defense (C5.143). "Escort partner" option; crew check each cycle; an
  escorting ship within 3 hexes, on the incoming side, adds its own PD roll.
- Build 35: officer and crew grades rolled per ship each battle (D1.12) with their effects; adjusted
  point costs (D1.112); enemy grades revealed after the battle.
- Build 36: crew mistakes (orders delayed or lost, logged, counted per officer); helm grade speeds
  or slows the wedge roll.
- Build 37: damage control (C7.1) at the end of each cycle, engineer bonus, drydock-only destroyed
  systems, jury rigs that fail after 10 cycles; Mac trackpad pinch and two-finger scroll zoom.
- Build 38: campaign save (scripts/campaign_state.gd): named officers with grades and XP, promotion
  and demotion, ship XP, drydock list carried between battles, requisition points. Typing in number
  boxes no longer triggers map hotkeys.
- Build 39: fix. campaign_state.gd no longer declares class_name (its self-reference failed to
  compile); playtest.gd creates it with new() then load_from_disk(). Renamed locals that shadowed the
  `state` and `turn` members. Delivery note: artifact Download buttons don't work for the user; use Copy.
- Build 40: Wardroom (officer roster): BuPers transfers and requisitions. Arrow keys: they move the
  cursor while a box is being typed in, otherwise they only pan the camera and never move focus
  between buttons, sliders or dropdowns.
- Build 41: crew alert levels and stamina; time bar resets to T+0 each turn; log scrolls (wheel and
  trackpad), keeps your place when you scroll back, and lists officers one per line; UI declutter
  (shorter labels, 3-4 readout tiles instead of 8, incoming row and replay controls appear only
  when needed, Early/Middle/Late buttons hidden in favour of the time bar).
- Build 42: ship traits; Options drawer split into MISSILES and DEFENSE rows; campaign buttons moved
  to a Campaign menu; missile labels on the map show only the count (details on hover or select);
  "SYNC LAUNCH" text removed from the map link line.
- Build 43: ship card and fleet panel redrawn (ui/ship_card.gd, ui/fleet_roster.gd). Card: one
  condition word with a dot, status chips (wedge, coast, escort, bridge, SI, sidewalls) coloured by
  severity, and a CREW section (alert + stamina bar, one pip per post coloured by grade, trait
  chips). Fleet panel: hull bar coloured by damage with a percentage, thin missile bar, a crew
  stamina mark with alert ticks, and a word only when a ship is disabled, gone or undetected.
  Fixed the "ready" shadow warning in ship_card.gd.
- Build 44: deployment screen at start (and Campaign > Deploy...): pick the class for Friendly 1,
  Friendly 2 and the Enemy from every *_pilot.json under data/, and the starting distance
  (20-400 hexes). Campaign records are now kept per class (file name), so each class has its own
  officers and traits; Falcon/Apollo saves carry over. Fixed the tube_grid.gd integer-division and
  salvo_card.gd "ready" warnings.
- Build 45: sidewall tracks for every class from Ship Books 1 and 2 (damage_resolver.gd), plus
  +2 end armor for Astra/Pegasus/Starhauler and the Schronienie bubble sidewall. Deployment list
  shows "detailed damage" or "simple damage" per class. New headless test for the tables.
- Build 46: fleets. The three fixed ship slots (player, apollo, ai) are gone; playtest.gd now keeps
  `fleet` (every ship), `friendlies`, `hostiles` and `ship_index` (id -> ship), and every system loops
  over them: sensors, beams, orders, countermissiles, wedges, damage control, stamina, campaign,
  map, prediction ghosts, replay colours, roster. Deployment takes up to 4 ships per side (any slot
  can be "none"; at least one per side). Each enemy ship runs its own AI. Click an enemy (map or
  roster) to make it the fleet target. The roster grows with the fleet and switches to one-line
  rows above 8 ships. Older deployment saves are converted automatically.
- Build 47: enemy fleet commander (new scripts/combat/fleet_commander.gd, pure logic with headless
  tests). Once per cycle it splits or concentrates the enemy's fire, sends a healthy ship to escort
  a damaged one (escort station keeping, shared point defense, countermissiles for the ward) and
  turns badly hurt ships away. Enemy ships now ease off inside 50 hexes instead of charging
  straight through. Commander orders appear in the log in orange when they change; a visible
  enemy escort is joined to its ward by a dotted line; WITHDRAWING chip on the ship card.
- Build 48: formations and group orders. New Formation menu and spacing box in the command row:
  line abreast, line ahead, wedge, echelon, screen. The flagship guides; the others keep station
  every tick (also in the prediction ghosts). Wheel, throttle and queued helm orders for any
  formation member go to the guide; in a linked group without a formation the wheel turns every
  ship. Clicking an enemy now targets it with the selected ship, group or formation;
  Cmd/Ctrl/Shift-click gives the whole fleet that target. Faint station rings on the map and a
  formation chip on the ship card.
- Build 49: enemy crews and the time bar. Enemy officers can now fumble salvos and countermissiles
  (same chances as yours); you see "fumbles a missile launch" only while your sensors hold the
  ship. Each enemy ship picks its own alert level every cycle and may start a battle at ease, so a
  dark (ballistic) salvo can catch it by surprise. Time bar (timeline_strip.gd): maneuvers have
  their own violet triangle, each marker is underlined in its ship's colour, other ships' orders
  are dimmed, and markers stack in up to three rows instead of overlapping.
  Formations: user reported a ship misbehaving in Echelon; left as is pending more testing.
- Build 50: formation steering rewritten after the user's Wedge screenshot (Courageous stopped,
  Apollo and Reliant circling). Cause: followers approached their stations faster than they could
  brake, with an 8 deg/s turn rate, so they overshot and orbited. Now they approach at a speed they
  can stop from, turn before thrusting when far off course, and once on station hold the guide's
  heading and speed with a little slack. Amber station rings and a per-cycle "Formation on X" log
  line while ships are forming up. Default spacing 12 (same as the starting line).
- Build 51: least-movement formations (new scripts/combat/formation_planner.gd, with headless
  tests). A formation is now steered as one body: an invisible formation centre takes the helm and
  throttle, and every ship, the flagship included, keeps station on it. Forming up, changing
  formation or spacing in flight, or losing a ship re-plans who goes where so the total movement is
  smallest (user request 2026-12-04: "the flagship could easily have been the one to move").
  Starting formation and spacing on the deployment screen. Small cross marks the formation centre.
- Build 52: bigger fleets. Deployment takes up to 12 ships a side, in two scrolling columns with
  "Fill with slot 1" and "Clear" buttons. The enemy forms up when it has 3+ ships (wedge up to 5,
  line abreast beyond) and steers the formation as one body; ships it detaches to escort or pull
  back leave the formation. Performance readout at the bottom right of the map (fps, ms per sim
  step, ms per movement preview, ships in play). Eight colours per side.
- Build 53: drawing speed-ups after a 12v12 ran at 15-20 fps zoomed in with many missiles (sim
  step 1.0 ms, so the cost was drawing). Nebula painted once into a texture; stars drawn as tiny
  squares; each ship trail is one fading line instead of up to 140 circles, and keeps 3 cycles
  (60 points), fading out from the oldest (user request); ships, salvos, countermissiles, beams,
  ECM and PD effects off the map are skipped; with more than 12 salvos on screen only the selected
  ship's, the selected and the hovered salvo get labels; fleet list and cards only redraw when
  their contents change.
- Builds 54-55: developed outside these notes' build log (placement step, deployment zone, command
  chain, light speed, ship mass, defense_resolver and missile_controller extraction; see sections
  0, 1 and 6a). BUILD_LABEL was left at 53 in those builds.
- Build 56: full active ping (section 6a item B). New Ping button in the command row, beside the
  alert menu: the selected ship pings at T+0 of the next cycle (press again to cancel). The pulse
  spreads at light speed (10 hexes/s) out to 180 hexes, drawn as a cyan ring. Each enemy ship it
  touches is tracked once the echo gets back (out and back: 36 s for the full 180 hexes) and stays
  tracked for 20 s. Every enemy ship the pulse touches learns where the pinging ship is and goes to
  action stations. One ping per ship per minute (button shows "Ping in N s"). The enemy pings too,
  after 3 cycles in a row with nothing on its sensors; its ring (orange) shows once it reaches one
  of your ships, and its echoes reveal your ships to it. New LightSpeed.front_radius and
  echo_seconds with headless tests. Wardroom fix: the officer table no longer collapses into a
  column of single letters (table cells don't wrap, and the roster no longer scrolls sideways).
- Build 57: move orders and formation selection (section 6c). Right-click the map (two-finger click
  on a trackpad) in planning to send the selection there; right-drag to also set the heading it
  faces on arrival. A formation moves as one (the order goes to its anchor and every member keeps
  station); other selected ships keep their spacing. The helm steers with the formation rules
  (brake-limited approach, turn first beyond 45 deg), stops within 2 hexes and turns to the arrival
  heading. Green dashed line, diamond marker, heading arrow and the members' arrival stations show
  on the map; the prediction ghosts follow the order. The heading wheel or a queued helm order
  replaces a move order; a plain right-click on one of your ships cancels it (Build 77: it opens
  the ship menu instead, which has "Cancel move orders"). Clicking (or boxing)
  one member of a formation now selects the whole formation; Option-click picks a single ship.
  Wardroom popup has a solid opaque background.
- Build 58: commanding officers with personalities, and the demand to surrender (section 6a item C).
  Every ship now has a commanding officer (name, rank, personality). Yours are saved in the campaign
  and shown in the wardroom; the enemy's are rolled each battle and stay hidden until they answer
  a demand or the battle ends. Six personalities (officer_personality.gd): Steady, Honourable,
  Cautious, Compassionate, Hard-liner, Glory-seeker. New "Demand surrender" button (campaign row):
  at the commit your flagship hails the enemy's senior officer (CommandChain: their flagship, then
  heaviest ship); the message and the answer each travel at light speed. They decide on both fleets'
  strength when the message arrives; on acceptance every enemy ship strikes (D2.224 points). Each
  refusal makes the next demand harder; one demand per 30 s. Personality also shifts a single
  enemy ship's own surrender roll. Headless tests: officer personality checks, and the command chain,
  light speed, deployment zone and ship mass tests, which were defined but never called, now run.
- Build 59: recon probes (section 6a item D). New Probe and Pulse buttons in the command row. Probe:
  press, right-click the map to aim; the probe launches at the commit with the ship's velocity plus
  2.5 hex/s along the aim and then coasts (no drive). The enemy only notices a probe within 10 hexes.
  Its passive sensor (80 hexes, faint cyan circle) reports down a laser link (dashed line) to its
  ship, or the senior surviving ship; each report arrives after the light lag for the current
  distance. Pulse: the order reaches the probe at light speed, the probe pings from where it is
  (same code as ship pings), the echoes are relayed back with the probe-to-ship lag, and the enemy
  learns where the probe is, not the ship. Two probes per ship, one pulse each, ten minutes of power.
  The enemy launches a probe at your fleet after two blind cycles and pulses it a minute later;
  it pings only once its probes are used. The missile-row "Probe" checkbox is renamed "Probe salvo".
- Build 60: fixes and probe defence (owner feedback on Build 59). The Pulse button (and the other
  command-row buttons) now refresh when a new planning phase starts; before, they kept the state
  they had during the cycle until something else refreshed them. Ships now shoot down probes they
  detect: a probe spotted close (10 hexes) or revealed by its own pulse draws a countermissile
  (one from the ship's CM magazine) from the nearest enemy ship within 60 hexes; 85% to destroy
  it, and another goes out on a miss. Both sides do this automatically. The "Probe salvo" option
  in the missile row is hidden; special missile types are now a planned feature (section 6d item 6).
- Build 61: light-speed signals on the map, and enemy commanders who answer your pings (owner
  requests). Your laser messages are drawn as a bright pulse travelling from sender to receiver at
  light speed, with a countdown label: pulse orders to probes (PULSE), the surrender demand
  (DEMAND) and its answer (REPLY), and probe sensor reports (small unlabelled dots down the link).
  A message to or from an enemy ship you can't see is not drawn, so it doesn't give that ship away.
  Enemy reaction: an enemy ship that hears one of your pings (or a probe pulse) has been found, so
  it pings back at once (or another enemy ship does, if it can't). If that ping comes back empty,
  the enemy sends a probe toward where your ping came from; the probe pulses once it is within 60
  hexes of that point, or after two minutes.
- Build 62: deployable recon satellites (first part of section 6d item 7) and a crew reaction delay
  for enemy ping answers (owner: yes). New Satellite button in the command row: the selected ship
  drops one at the commit, where it is then. It holds station (no drift), lasts the whole battle,
  is only noticed within 3 hexes, watches 80 hexes and reports by laser like a probe (small cyan
  square on the map). Pulse works on it too, once a minute ("recharging" on its label); each pulse
  gives its position away and so draws countermissiles if an enemy ship is within 60 hexes. One per
  ship. Enemy ships now answer a heard ping 4 s after it reaches them instead of instantly.
- Build 63: satellites stay on the map (owner request), and the enemy uses satellites. Every
  satellite still in place when a battle ends (yours and the enemy's) is saved in the campaign
  under the battle map and put back where it was at the start of the next battle there. Yours report
  to your flagship (log line at the start); the enemy's are hidden as usual, so an old enemy
  satellite can be watching from the start. There is one battle map for now ("open_space"); named
  maps come with set-piece missions. Enemy: its flagship drops a satellite at the first commit, and
  when the enemy is blind it pulses a charged satellite before launching a probe.
- Build 64: minefields (section 6d item 8, owner spec) and satellite takeover on victory. New
  Minefield button in the command row: the selected ship lays a field at the commit where it is.
  A field is 4 missile pods of 6 normal missiles (the laying ship's missile type and range table).
  It arms after 10 s, identifies enemy ships within 90 hexes (the red ring) and fires one pod at
  the nearest every 10 s; what it sees is shared with your side. Partly stealthy: the enemy finds
  it only within 100 hexes (a ship is found at 140) or once it fires. An enemy commander who knows
  of a field and expects one of its ships to pass within its range in the next minute fires 6
  missiles at it from the nearest able ship; each wrecks a pod on 35%. A field with no pods left
  is gone. On the map: small hexagons (one per pod), the red 90-hex ring, the 100-hex detection
  ring, and "found" once the enemy knows. Satellites: the side that wins a battle takes over the
  loser's satellites on that map.
- Build 65: run silent (section 6d item 5, owner's choice of drawbacks: low drive, time to go loud,
  firing gives you away). New Run silent button in the command row after Ping, for the selected
  ship or linked group. A silent ship is found by enemy passive sensors only within 70 hexes (half
  of 140), and by enemy probes and satellites within 40 (half of 80); pings still find it. Its drive
  is held to a quarter of top speed and acceleration; a formation with a silent member slows to
  match. Go loud takes 10 s: the ship can be seen at full range at once, but the drive stays low and
  the crew is at -1 (ECM, point defense, CM lock time, crew checks) until it is done. Firing a
  missile salvo, firing beams or pinging ends silent running at once and starts the 10 s. A silent
  ship holds its automatic beams until the enemy has found it. Countermissiles, point defense,
  probes, satellites, minefields and the surrender demand stay quiet. Map: a faint violet ring at
  70 hexes round each silent ship and a SILENT tag (GOING LOUD N s while waking); ship card chip;
  throttle readout says SILENT DRIVE. New module combat/silent_running.gd with its own headless test
  script (scripts/tests/silent_running_tests.gd), because headless_tests.gd was not attached.
  Enemy change needed for this to work: enemy ships no longer steer for your ships' true positions.
  They steer for where they believe you are: the real position while held, the last position seen
  carried along its last course for up to 60 s once lost, and your fleet's starting centre if never
  seen. The enemy commander's target choice uses the same believed positions. The enemy does not run
  silent yet (owner: player only for now).
- Build 66: missile retargeting and manual fire (section 6e items 3 and 4). A salvo whose target is
  destroyed or strikes turns on the nearest enemy ship its remaining drive can reach, at +2 MQL; a
  salvo with its drive spent, or with nothing in reach, cuts its drive and drifts on along its
  course ("LOST, DRIFTING" on the salvo card) until it leaves the area or 120 s pass. A retargeted
  salvo that runs dry before reaching its new target goes ballistic as before. Both sides' salvos
  retarget. New Fire button after Run silent: press, right-click an enemy ship (or anywhere else for
  each ship's own target), and the selected ship or linked group fires a full salvo at the commit
  from every ready, loaded tube that bears (off-bore too if that option is ticked when you aim).
  Tubes held for queued time-bar salvos are left alone. A dashed red line shows each queued manual
  salvo. No change to silent running.
- Build 67: command bar polish (owner: it had run out of room; more show-don't-tell, icons, better
  compartments) and the Pulse fix. The bar is now two lines of labelled compartments, each with a
  coloured caption and left edge: WEAPONS (salvo size, sync, Fire for the time bar, Manual Fire,
  options), SENSORS (Ping, Run silent, Probe, Pulse, Sat, Mines), TURN (Resume, Commit, campaign
  menu) on the first line; GROUPS (chips with the lead button tucked against each), SHIP (wedge, CM
  posture, alert) and FORMATION (formation, spacing, Broadside) on the second, where the groups row
  used to be, so the bar is no taller. Every button and dropdown item has a drawn icon
  (ui/command_icons.gd: thin glowing strokes, no image files). State is shown by colour, not words:
  amber = set for the commit (queued probe, ping, pulse, satellite, minefield, manual salvo, or an
  aim in progress), violet = running silent. Labels are short with counts ("Probe 3", "Sat 1",
  "Mines 1", "Ping 12s", "Loud in 8s"); the full explanations stay in the tooltips. The second Fire
  is relabelled "Manual Fire" (owner). Options and Campaign are icon-only toggles. Alert levels are
  coloured lamps (red action, amber high, green ease). Pulse is now a menu listing every one of
  your probes and satellites that can still pulse (the selected ship's first, then the rest), with
  a check mark on each one set to pulse, its light lag or why it can't ("order on its way",
  "recharging N s"), and "Pulse all ready" at the top. Before, Pulse only reached the selected
  ship's newest probe. A probe set to pulse shows "PULSE SET" on the map.
- Build 68: fleet fire distribution (section 6e item 2). Ships firing together spread their
  missiles so each target gets about enough to destroy it, aiming to destroy at least 30% of the
  enemy group (owner took the suggested 30%), instead of all piling onto one ship. Player: applies
  when a linked group queues a salvo with Fire, and when several ships get the same Manual Fire
  order; the chosen target is always engaged first; a log line shows the split ("Fire spread over 2
  of 4 known enemy ships ... Falcon on X; Apollo, Nike on Y"). New Options setting "Spread fire"
  (0-100%, default 30; 0 = everyone on the chosen target). A single ship firing alone is unchanged.
  Enemy: after the commander chooses targets each cycle, its ships with missiles spread the same
  way over the friendly ships it holds, the commander's focus target first; orange log line when
  the split changes. New module combat/fire_distribution.gd and its test script
  scripts/tests/fire_distribution_tests.gd. Also noted (owner, for soon): ship size on the map and
  Honorverse "dumbbell" silhouettes (section 6e item 9).
- Build 69: ship silhouettes by mass (section 6e item 9). Every ship on the battle map and in the
  replay is now a dumbbell: a hammerhead at each end, a narrow spine, a short nose tick. Size comes
  from class mass (data/class_mass.tsv) on a log scale: about x0.8 at 70,000 t, x1.4 at 900,000 t,
  x1.9 at 7.5 million t, against the old size; heavier ships are also drawn
  chunkier. Rings, name label and stamina bar move out with the hull. New module
  ui/ship_silhouette.gd. Owner asked to stop writing headless tests; none added from this build on.
- Build 70: smarter countermissiles and catastrophic explosions (section 6e items 1 and 5).
  Countermissiles: each ship (both sides) on an automatic posture, whenever its launchers are
  ready, looks at every incoming salvo it may engage and picks the one most likely to hurt: the
  missiles expected to get past ECM and point defense, minus what countermissiles already in flight
  should kill, counted up to double as the salvo nears impact and half again if aimed at itself.
  It commits just enough of its array to kill the posture's share of those (light 50%, standard
  80%, heavy all), up to the posture's cap (light 50% of the array, standard and heavy 100%), and
  never into the reserve. Ships no longer double up on a salvo already covered, and may engage the
  same salvo again if it still leaks. An array can lose lock on the way in (12% for an average ATO,
  25% poor, 6% veteran, 3% elite; +25% with fouled sensors, for the ECM missiles to come); a lost
  lock leaves 35-75% of the array effective, and the log says so. The enemy now uses the same
  choice on the standard posture instead of a flat 50% array. Explosions: a destroyed ship
  explodes if the book's SI roll says so, otherwise 25% of the time; a ship at 25% health or less
  that takes a core hit has a 10% chance per core hit of a fusion plant breach, which destroys it
  and blows it up. The blast hits every other ship within 28 hexes (the green ring), friend or foe,
  as beam hits from the wreck: 3 hits of 8 at the centre for a light ship up to 10 hits of 18 for a
  superdreadnought, thinning to 0 at the edge (at least 1 inside 14 hexes). Sidewalls and armour
  facing the blast get their usual chance to stop each hit; a wedge facing it stops them all.
  Salvos and countermissiles within 14 hexes are destroyed. Blasts can chain. On the map: a white
  flash, an orange fireball and a shock ring running out to 28 hexes; also in the replay. New
  modules combat/cm_planner.gd and combat/ship_explosion.gd.
- Build 71: explosion fix, smaller replay files, and a data warning. Owner's Build 70 playtest: one
  explosion took out several ships in line abreast, and it happened again the next turn. The log
  showed why: every book-damage kill counted as an explosion, and blast hits on already damaged
  ships set off their SI rolls, so ships 11-24 hexes apart went up one after another (8 ships in
  two chains, turns 10-11). Now 10% of kills explode, breaches 5% per core hit, no chains, and the
  blast is weaker and falls off faster (section 2). Replay export: only
  user://honor_fleet_last_replay.json is written (no more one file per cycle; old ones are deleted
  once), without indentation, numbers rounded to 2 decimals, one sample every 0.5 s instead of
  0.1 s (the in-game replay still uses them all); the log line gives the size. The Build 70 file
  was about 15 MB for one cycle. Not compressed on purpose: a .gz file couldn't be read when
  attached here. Data warning: the Build 70 log shows 105 Courageous launches at MQL 99, meaning
  that class has no range_bands in its ship data, so its missiles could never hit (also 3 from a
  Bastogne). The game now logs a warning at battle start naming any class with missiles but no
  range bands. Not fixed: the data itself (open data bug in section 1).
- Build 72: Courageous MQL 99 fix. The owner attached the Courageous and Falcon files. The data was
  fine; the Build 71 diagnosis was wrong. Courageous's size-3 missile bands end at 26 (book: 15-17,
  18-22, 23-26), Falcon's size-4 bands at 28. `_launch_mql` and `_mine_mql` capped the range at
  NEAR_RANGE (28) before looking up the band, so any Courageous shot at 27 hexes or more found no
  band and returned 99. Both now cap at the ship's own top band (new `_band_top`), and the
  far-range penalty (+1 MQL per 40 hexes) counts from that band. No data files changed. The Build
  71 warning stays; it only names classes with no bands at all, so it should now stay quiet.
- Build 73: battle map effects, first pass of 6e item 10 (owner: "proceed with further
  development"). Impeller ring marks: two dark bars across each hammerhead, on hulls drawn at least
  9 px half-length (IMPELLER_MARK_MIN_PX), also in the replay. Wedge glow: a soft blue band over the
  hull, wider at the bow, drawn under the silhouette while the drive is on; brightness follows the
  throttle (35% to 100%), none when coasting, silent or going loud; pulses slowly while the battle
  runs (still while paused, since the map only redraws then). Unidentified contacts: an enemy ship
  you detect but haven't identified is a plain diamond of one size labelled "Unidentified", with no
  facing tick or glow. It becomes its silhouette and name once your track reaches target quality
  (the same test that lets you fire at it), and stays identified after that. New in
  ui/ship_silhouette.gd: place_points, impeller_bars, wedge, diamond. Not changed: the enemy's name
  still shows in the log, target lists and cards, and the after-cycle replay draws every ship's
  silhouette.
- Build 74: identification in stages, and enemy names hidden until identified. The owner attached
  sensors/contact_manager.gd. Its tracks already climb through stages by seconds of tracking
  (cumulative, kept through losses): 1 s detected, 3 s classified, 5 s identified, 8 s target
  quality. Build 73 waited for target quality; Build 74 uses the earlier stages. Before classified,
  the ship is a diamond named "Contact N" (numbered in the order first seen). At classified it gets
  its silhouette and the name "Courageous-class contact 3". At identified it gets its own name. A
  blue log line announces each step. New helpers in playtest.gd: _id_stage, _contact_number,
  _note_identification, _class_label, _shown_name (ID_NONE / ID_CLASSED / ID_NAMED). _shown_name
  replaces the enemy's name in about 50 log lines, the map label, the LOST marker, the roster and
  the ship card (which says "class unknown" before classification). A ship that strikes her colours
  is identified at once. Not changed: the roster still shows an unidentified ship's hull numbers;
  the after-cycle replay and the saved replay file use real names; the enemy side has no
  identification limit. A backup of the Build 73 file is in work/tools (Dia's sandbox only).
- Build 75: identification finished, and three battle map effects (section 6e item 10). The owner
  attached ui/fleet_roster.gd, ui/ship_silhouette.gd and sensors/contact_manager.gd.
  Identification: the roster hides an enemy's hull bar and percentage ("?") until the ship is
  identified (decided: identified rather than classified, so both sides learn damage at the same
  stage). The enemy now identifies your ships in the same stages (owner: yes). New
  enemy_identified, _note_enemy_identification, _seen_stage, _apparent_health and _apparent_threat
  in playtest.gd. The enemy commander, and fire spreading on both sides, judge each target by what
  that side knows: unclassified = 6 tubes assumed (AI_UNKNOWN_THREAT) and undamaged; classified =
  the class's full tube count, still undamaged; identified = real tubes and damage. Nothing is
  logged about what the enemy knows. A ship that strikes is identified by both sides.
  Name leaks fixed: about 25 more lines showed real enemy names before identification (enemy
  commander orders, fire spread lines, retargeting, fumbles, wedge rolls, ECM and PD lines, damage
  control, the manual Fire line, the enemy ping line, the salvo card's target). The opening log
  lines now give the enemy's ship count instead of their names.
  Map effects: a sidewall shimmer, a pale flickering band standing off the flank that takes a hit,
  lifting away as it fades (0.7 s), or a flare over the whole wedge when the wedge takes it; none
  for hits on the hammerheads. Missile drive trails: a fading 2 s line behind every powered salvo
  that shrinks away once the drive is off. Beam muzzle flash: beams now leave from the side of the
  hull facing the target (the hammerhead face if it is ahead or astern, otherwise the broadside),
  with a short white-blue flash there. Decided: from the facing side rather than always the bow,
  since most beams sit in the broadsides. All three also show in the replay (missiles there get a
  short streak, as the replay has no trail history). Replay events missile_impact, beam_fire and
  blast_damage now carry "side". New in ui/ship_silhouette.gd: sidewall_band, muzzle_point.
  Not changed: the ship card still shows an enemy's hull, magazine and tubes before it is
  identified (needs ui/ship_card.gd); the after-cycle replay labels still use real names.
  Confirmed by the owner in Godot (2026-12-05): "looks great and works well".
- Build 76: Marine boarding craft and the fight aboard (section 6e item 6), with the owner's
  decisions of 2026-12-05. New scripts/combat/boarding.gd (rules and numbers only); everything else
  is in playtest.gd ("Marine boarding craft" section). Board button in the Weapons compartment
  (uses the probe icon until ui/command_icons.gd gets a "board" icon). Press Board, right-click an
  enemy ship (struck ones count); at the commit every craft of the selected ship launches if the
  target is within 60 hexes. Craft fly to the target, get shot at by nearby point defence, dock,
  and the Marines fight the crew in rounds every 5 s. Owner's choices: running fight with
  counterattacks; a captured ship is out of the battle, kept as a prize after it, and gives intel on
  enemy locations (in battle now, strategic layer later); point defence fires at craft.
  Decided here (all tunable in boarding.gd): craft per ship = Marines / 40, at most 6; craft speed
  3 hex/s on top of the target's velocity, 90 s of reaction mass; 2 decoy CMs (50% to spoil a
  killing hit) and ECM (x0.7 to hit). Defence: each ship within 25 hexes of a craft that is not at
  ease, not struck and not disabled rolls once a second, 1.5% per working PD box, at most 18%.
  The fight: ratings count as 0.2 of a Marine; each round each side loses 12% of the other's
  strength (x0.75-1.25 random); control (share of the ship held, starts at 15%) swings by up to 30
  points a round toward the stronger side. At 50% the boarders hold the bridge (a new disabled
  reason: the ship drifts, and the AI may strike); at 100%, or no defenders left, the ship is
  captured; at 0%, or no Marines left, they are thrown off. Bonus x1.2 (not stacking) if the target
  has struck, is disabled (bridge gone or no impellers), or was at ease when the craft launched.
  After a capture, half the remaining defenders hide as holdouts; for 40 s they may rise (25% each
  round) and fight the prize crew to the end; if they win, the ship goes back to its side (and back
  into the battle if it was fighting when taken). A capture shows the capturing side every ship of
  the other fleet, identified, for 60 s (the captured tactical plot). Your captures are written to
  the campaign file as "prizes" and "intel" (for the strategic layer). At the end of a battle, the
  side holding the field takes any struck ship its Marines are aboard or flying to. The enemy sends
  craft (50% a cycle) at your struck or disabled ships within 60 hexes. Craft show in the replay.
  Ship card chips: BOARDERS n%, CRAFT n. Roster condition: CAPTURED.
  Not built: people-level combat detail, the enemy boarding healthy ships, prizes joining your
  fleet in later battles, a "board" icon, victory points for a capture (counts as struck).
  Build 76 fix round (2026-12-05, same build number): Godot error "Cannot infer the type of
  fighting" fixed (explicit types). Warnings fixed: integer division in the replay export size,
  "tr" shadowing Object.tr (now "history"), "missiles" parameter in _through_fraction (now
  "salvo_size"). Owner's bug: struck ships vanished (enemy) or turned into a gray "destroyed" dot
  (yours), because sensors only tracked living ships. Now struck and captured ships are hulks
  (_is_hulk): tracked within passive range (140) without the silent-running reduction, drawn as a
  dimmed silhouette labelled "(struck)" or "(captured)", and drifting on their last velocity
  (_drift_hulks; before, they stopped dead). Destroyed ships still drop off. The owner attached
  ui/command_icons.gd and ui/ship_card.gd: new "board" icon (a craft chevron with a grapple line to
  a hull), now on the Board button. Ship card: a new "intel" field ("none" / "class" / "full").
  Unidentified enemy: hull, missiles, countermissiles "unknown", no tube or PD grid, ECM unknown.
  Classified: "? / <class hull>  damage unknown", class tube and PD-station counts, readiness
  unknown. Identified, or out of the fight: everything, as before.
  Owner integrated the fix round (2026-12-05). silent_running.gd checked: it is not the cause of
  disappearing ships (it only halves detection range for silent ships); the hulk fix covers it.
- Build 77 (owner's ideas of 2026-12-05 afternoon; decisions via questions):
  Strike notices (owner: redirect if possible). When a ship strikes (or is captured while still
  fighting), a "STRUCK" laser message goes at light speed to the other side's flagship (the
  decider). On arrival the flagship sends a "RETARGET" order at light speed to each of its salvos
  still flying at her (drawn as pale yellow pulses; enemy messages only when their flagship is
  detected). Until its order arrives a salvo keeps homing on the hulk and can hit it; a struck ship
  doesn't defend (no ECM, PD or CMs). On the order: _retarget_salvo as before (nearest enemy in
  drive reach, +2 MQL, else drifts). Destroyed targets still retarget at once. A hulk that is
  finished off breaks up ("The struck hulk of ... breaks up"), leaves the map, and counts as
  destroyed; craft flying to it turn back. Only salvos launched before she struck get orders.
  Ship menu (owner: movement and formations, ship status). Right-click one of your ships (no drag)
  for a menu: Cancel move orders, Broadside, formation type, spacing (3/5/8/12/20/30), wedge
  level/port/starboard, CM posture, crew alert, run silent / go loud. Current choices are ticked.
  It acts on the linked selection if the ship is in it, otherwise selects that ship first. The
  SHIP and FORMATION compartments and the Run silent button are hidden from the bar (still built,
  holding the choices). Right-click empty space still gives a move order; the throttle, time bar
  and maneuver row are unchanged.
  Engineering ships (owner: a new class, data drafted by Dia). Code side done: a class with
  "engineering": true in its data carries the minefields and satellites ("mines" and "satellites"
  in the data, defaults 3 and 4); every other ship carries none. Until a fleet has an engineering
  ship, it keeps the old allowance (1 and 1 per ship), with a gray log line. The class file is
  data/rmn/daedalus_pilot.json (Build 80+, HOUSE: an Apollo hull copy with engineering true, 3 mines, 4
  satellites, class_mass row added). Not yet confirmed in Godot. Lighter armament and its own hit table
  are still to do if wanted.
  Enemy parity (owner: later, with the campaign): gaps recorded in section 6e item 11.
- Build 78 (owner's report and request, 2026-12-05 afternoon):
  FIX (not yet confirmed in Godot): at the start of a battle the fleet steered back to where it was
  first deployed, and a new move order took a long time to get organised. Cause: a formation's
  anchor (the point its stations hang from) was set when the formation was made, before or during
  placement (_deploy_start_formation, Form up), and placement then moved the ships: clamped into
  the zone at the start of placement, or dragged. Start battle never moved the anchor, so every
  member steered back to its station around the old spot, and the anchor started any move order
  from there. Now Start battle (_reanchor_formations) plans each of your formations again around
  the ships as placed, facing the lead's heading, at rest, members on station. Gray-blue log line:
  "N formations set up where you placed them."
  Weapons Options drawer facelift: header (options icon, WEAPONS OPTIONS, a one-line hint, a close
  ×), then labelled compartments with a coloured edge like the command bar. Missiles row (weapons
  colour): LAUNCH (Ballistic coast, Off-bore tubes, Wait until tubes bear), TIMING (Activate after,
  Impact after), FLEET FIRE (Spread fire). Defense row (amber, CMD_DEFENSE_COL): COUNTERMISSILES
  (Reserve, Cover escorts), ESCORT (Escort partner). Every option has a tinted icon. New icons in
  ui/command_icons.gd: ballistic, off_bore, wait_bear, timer, spread, reserve, escort. New helpers
  _style_check and _option_caption. Behaviour of every option unchanged; Activate after and
  Impact after gained tooltips.
  Owner confirmed the anchor fix works (2026-12-05).
- Build 79 (owner's playtest of battle 8, 12 v 12, and requests; decisions via questions):
  Why your missiles dominated (from the owner's log): (1) the enemy never launched a missile in 8
  cycles: it only fired inside AI_FIRE_RANGE (90), and you fired ballistic from 219 hexes; (2) the
  fleets were unequal: Reliant (52 tubes, 1,560 missiles) and ten 14-18-tube ships against nine
  Bastogne DDs, a Conqueror CL and an Astra AMC: 244 missiles at each launch time; (3) retargeting
  never wasted an overkill: salvos turned on ships up to 125 hexes away for +2 MQL; (4) enemy CMs did
  fire (9 times) but a DD's array kills about 3 missiles of a 22-missile salvo; (5) enemy ships never
  covered each other.
  Enemy fire judgement (owner: the commander should judge). _ai_fire_decision: inside 90 hexes as
  before; beyond, a long ballistic shot timed to light the drives once the target is back inside
  ~81 hexes, if the ship is closing at 1 hex/s or more, the drift is 60 s or less, and its magazine
  is at least 40% full. Otherwise it holds and keeps closing. Hearing one of your pings puts the
  whole enemy fleet at action stations (ai_fleet_alerted) and re-forms it if it has scattered.
  Enemy cover: ships the enemy forms up set cm_cover, and the enemy's CM code now honours it, so
  formation mates' CMs engage salvos aimed at each other (within AUTO_CM_RANGE).
  Retargeting (owner: penalty grows with distance): +2 MQL plus 1 per 10 hexes to the new target
  (_retarget_penalty; RETARGET_MQL_PER_HEXES). 6 hexes: +2; 40: +6; 114: +13.
  Flagship strikes (owner: both sides). When a side's flagship strikes (not through a fleet
  surrender, which already strikes everyone), a light-speed orange "STRIKE" order goes to each of its
  other ships. On arrival each strikes, unless its captain is a Hard-liner or Glory-seeker, who
  fights on. Your own fleet follows the same rule.
  Control groups at deployment (owner): at Start battle, a formation whose ships belong to
  different control groups is split; each group of 2+ ships becomes its own formation of the same
  type and spacing, then every formation is re-anchored where it sits. Single ships sail alone;
  ungrouped ships stay together. A ship in two groups goes with the lower number.
  Movable panels (owner: roster, ship/salvo cards, weapons options). New ui/floating_panel.gd: a
  frame with a title bar; drag it to move, corner grip to resize (content scrolls), "-" to
  minimise, Lock to fix it, double-click the title to reset. Saved in user://honor_fleet_layout.cfg.
  Until resized, a frame follows its content (roster up to 60% of the free height). The drawer's
  own title moved to the frame's title bar.
  Zoom: ZOOM_MAX 12 -> 60, and ships grow with the zoom past about 25 px per hex (_ship_scale; the
  cap was 24 px, now 160).

---

## 8. Playtest checklist (nothing below has been confirmed in Godot)

Each item is a check for the next Godot session. Record a result only after running it in the editor.

Headless tests (owner has stopped running these, Build 69; kept for reference)

- `godot --headless --path . -s res://scripts/tests/headless_tests.gd` → "N passed, 0 failed".
  If it fails to compile, the bug may be in the test file.

Strategic 4X Campaign Layer — Slice 1 (Build 108)

- Files: delivered in `honor_fleet_build_108.zip` (`PROJECT_NOTES.md`,
  `scripts/strategic/strategic_state.gd` [NEW], `scripts/strategic/strategic_map_ui.gd` [NEW],
  `scripts/ui/main_menu_overlay.gd` [NEW], `scripts/playtest.gd`,
  `scripts/tests/headless_tests.gd`). Merge cleanly on macOS with
  `ditto <unzipped-folder> <honor-fleet-game-folder>`.
- Readout says Build 108 and headless tests (`_test_build_108_strategic_slice1`) pass.
- Launch game -> Main Menu appears: verify **Quick Tactical Battle / Scenarios** opens the
  Deployment screen in 1 click, and **New 4X Strategic Campaign** lets you choose Manticore,
  Haven, Andermani, or Silesia and launches the 30-system vector Star Map.
- On the Star Map: unpause (`1x`/`4x`), select a friendly fleet, right-click a system with
  pirates (e.g., Marsh Drift or Hancock Station) or Haven ships, intercept them, and test both
  **Auto-Resolve** and **Command Battle (Tactical)** -> **Return to Star Map**.

Procedural Tactical Audio Engine & Beam Combat Refactor (Build 107)

- Files: delivered in `honor_fleet_build_107.zip` (`PROJECT_NOTES.md`,
  `scripts/audio/tactical_audio.gd` [NEW], `scripts/combat/beam_ops.gd` [NEW],
  `scripts/ui/vector_vfx.gd`, `scripts/playtest.gd`, `scripts/tests/headless_tests.gd`).
  Merge cleanly on macOS with `ditto <unzipped-folder> <honor-fleet-game-folder>`.
- Readout says Build 107 and headless tests (`_test_build_107_audio_and_beams`) pass.
- Commit a turn (bridge chime), fire an active Ping (gravitic sonar ring), launch salvos and CMs,
  watch close-in ECM/PD/beam/explosion exchanges, and verify crisp layered audio with zero
  clipping or fps drops; test the Options `SFX` checkbox, `Vol` slider, and `M` mute hotkey.

Zoomed-In Close-Combat Draw & Sim Optimization Pass (Build 106)

- Files: delivered in `honor_fleet_build_106.zip` (`PROJECT_NOTES.md`,
  `scripts/ui/vector_vfx.gd`, `scripts/playtest.gd`, `scripts/tests/headless_tests.gd`).
  Merge cleanly on macOS with `ditto <unzipped-folder> <honor-fleet-game-folder>`.
- Readout says Build 106 and headless tests (`_test_build_106_draw_cull`) pass.
- Zoom in tightly during a 12v12 close-range brawl (under 40 hx with 12-ship launch groups,
  enemy escorts, escape pods, and 60+ CMs flying): verify `draw ms` drops well below 15 ms (no
  more 60 ms spikes) and `sim ms` drops into single digits.

12v12 Simulation, Rendering & Export Optimization Pass (Build 105)

- Files: delivered in `honor_fleet_build_105.zip` (`PROJECT_NOTES.md`,
  `scripts/combat/defense_resolver.gd`, `scripts/ui/vector_vfx.gd`, `scripts/playtest.gd`,
  `scripts/tests/headless_tests.gd`). Merge cleanly on macOS with
  `ditto <unzipped-folder> <honor-fleet-game-folder>`.
- Readout says Build 105 and headless tests (`_test_build_105_perf_caches`) pass.
- Run a heavy 12v12 engagement into cycles 17-20 (100+ salvos in flight) zoomed in: verify
  `sim ms` and `draw ms` stay low, the 2 fps slideshow is gone, and turn-end replay export
  completes almost instantaneously even on Turn 20+.

Vector Glow, Geometry Wars Flair & Visible Hull Destruction (Build 104)

- Files: delivered in `honor_fleet_build_104.zip` (`PROJECT_NOTES.md`,
  `scripts/ui/vector_vfx.gd` [NEW], `scripts/playtest.gd`, `scripts/tests/headless_tests.gd`).
  Merge cleanly on macOS with `ditto <unzipped-folder> <honor-fleet-game-folder>`.
- Readout says Build 104 and headless tests (`_test_build_104_vector_vfx`) pass.
- Neon Bloom & Warp Grid: confirm beams, missile drives, PD/ECM/CM light shows, and Overthrust
  impellers glow crisply while UI text remains sharp; test toggling `Neon Glow` and `Warp Grid`
  under Options and watch the grid ripple on heavy impacts and ship explosions.
- Visible Hull Damage & Multi-Piece Breakup: zoom in on a ship taking penetrating hits to see
  jagged blown-out chunks with cooling molten rims, active flames/arcs/trailing embers, and
  close-zoom atmosphere venting + tumbling EVA figures (`px >= 32`); destroy a ship to watch its
  hull shear into 3-4 drifting, spinning burning sections with staggered secondary explosions.

Close-In Combat Rendering & Stutter Fix Pass (Build 103)

- Files: delivered in `honor_fleet_build_103.zip` (`PROJECT_NOTES.md`, `scripts/playtest.gd`).
  Merge cleanly on macOS with `ditto <unzipped-folder> <honor-fleet-game-folder>` (or copy both
  files into their matching folders).
- Readout says Build 103 and now includes `draw X.X ms` next to `sim X.X ms`.
- Zoom all the way in during a heavy close-in salvo exchange with CMs, ECM, and PD firing: verify
  stuttering is gone and `draw ms` stays well below 12 ms while the neon light show, stars, CMs,
  and combat log all render identically.

Pre-defined Scenario Fleets, Override Toggle & Distinct Deployment Zones (Build 102)

- Files: delivered in `honor_fleet_build_102.zip` (`PROJECT_NOTES.md`,
  `scripts/scenarios/scenario_data.gd`, `scripts/scenarios/scenario_runtime.gd`,
  `scripts/scenarios/scenario_editor_ops.gd`, `scripts/playtest.gd`,
  `scripts/tests/headless_tests.gd`). Merge cleanly on macOS with
  `ditto <unzipped-folder> <honor-fleet-game-folder>`.
- Readout says Build 102 and headless tests pass.
- Pre-defined fleets & override: open Deployment, select *The Basilisk Station Sweep*, verify the
  slot pickers automatically populate with Courageous + 2x Falcon vs. Conqueror + Bastogne and stay
  locked until you check `Override scenario fleets`.
- Distinct deployment zones: deploy *Duel of the Iron Duke* (South vs. North), *The Silesian
  Escort Gauntlet* (North-to-South convoy), *The Basilisk Station Sweep* (central orbit + NW
  picket), and *Convoy Run to Station Meridian* (SW-to-NE diagonal) and verify each frames its
  distinct yellow deployment zones cleanly.

Scenario Editor Overhaul & 6 New Set-Piece Scenarios (Build 101)

- Files: delivered in `honor_fleet_build_101.zip` (`PROJECT_NOTES.md`,
  `scripts/scenarios/scenario_data.gd`, `scripts/scenarios/scenario_runtime.gd`,
  `scripts/scenarios/scenario_editor_ops.gd`, `scripts/playtest.gd`,
  `scripts/tests/headless_tests.gd`). Merge cleanly on macOS with
  `ditto <unzipped-folder> <honor-fleet-game-folder>`.
- Readout says Build 101 and headless tests pass.
- Right-click context menus: open `Scenario Editor...`, right-click a deployment zone, nebula,
  asteroid belt, minefield, trader, or station to verify tailored options (Rename, Duplicate,
  Circle/Ellipse, Rotate, Density, Flip Side/Owner, Delete).
- Resizable terrain & drag handles: click-drag a Gas Nebula or Asteroid Belt up to 250 hx; switch
  to `Select / Move / Resize`, click any zone or terrain, and drag the cyan edge handle to resize
  or drag its body to move. Test `Cmd+Z` Undo, `Space+drag` pan, and `Measure Rings`.
- Delete custom scenarios: save a test scenario, then verify `Delete` works in both the Editor and
  Deployment (and stays greyed out for built-in set-piece missions).
- Fleets, Reinforcements & Quick-Test: open `Fleets & Staff...` to set a Dark start or Rare CO,
  click `Test Scenario`, and verify `Back to Scenario Editor` returns with your draft intact.
- 6 new set-piece missions: try *The Basilisk Station Sweep*, *Double-Blind in the Dust*, *The
  Silesian Escort Gauntlet*, *Operation Broken Spear*, *The Admiral's Trap*, and *Wormhole
  Junction Attrition* from the Deployment `Scenario:` dropdown.

Set-Piece Scenarios & Visual Scenario Editor (Build 100)

- Files: delivered in `honor_fleet_build_100.zip` (`PROJECT_NOTES.md`,
  `scripts/scenarios/scenario_data.gd` [NEW], `scripts/scenarios/scenario_runtime.gd` [NEW],
  `scripts/scenarios/scenario_editor_ops.gd` [NEW], `scripts/playtest.gd`,
  `scripts/tests/headless_tests.gd`). Merge cleanly on macOS with
  `ditto <unzipped-folder> <honor-fleet-game-folder>` (creates `scripts/scenarios/`).
- Readout says Build 100.
- Scenario Picker: open Deployment and check the `Scenario:` dropdown at the top—try any of the
  4 built-in set-piece missions (e.g. `Convoy Run to Station Meridian` or `Operation Lifeboat`).
- Multi-zone placement: in `Hold the Silesia Jump Point`, verify your ships start distributed across
  both yellow deployment zones and can be dragged freely between them.
- Visual Scenario Editor: click `Scenario Editor...` from Deployment, drag new Friendly/Hostile
  zones, place an Asteroid Field, Nebula, Station, Jump Point, Friendly/Hostile Minefield, Crippled
  Ship, and a multi-waypoint Trader route (right-click to finish), open `Objectives...` to set a
  Primary + Optional objective, click `Save Scenario`, and verify it appears in the Deployment
  `Scenario:` pick list.
- Live Objectives HUD: fly within 22 hexes of a crippled ship or suspicious neutral freighter and
  click the `Board & Rescue` / `Board & Inspect` button on the top-left Objectives HUD.

Escape pods & debris, Special missile types, Engineer abilities, Surprise polish & Carryover (Build 99)

- Files: delivered in `honor_fleet_build_99.zip` (`PROJECT_NOTES.md`,
  `scripts/combat/missile_types.gd` [NEW], `scripts/combat/escape_pods.gd` [NEW],
  `scripts/combat/engineering_ops.gd`, `scripts/combat/enemy_fire_ops.gd`,
  `scripts/combat/ship_menu_ops.gd`, `scripts/playtest.gd`, `scripts/tests/headless_tests.gd`).
  Merge cleanly on macOS with `ditto <unzipped-folder> <honor-fleet-game-folder>` (or copy each file
  into its matching folder).
- Readout says Build 99 (and zero UNUSED_VARIABLE warnings for `holds` in Godot).
- Option A (Escape Pods & Debris): when any ship is destroyed, verify blinking escape pods and
  tumbling hull debris scatter from the wreck; finish a battle where a friendly ship was lost to
  see `ESCAPE POD RESCUE` log lines preserving surviving officers/COs onto the replacement hull.
- Option B (Special Missiles): pick `Extended-Range`, `Stealth`, `EW / Jammer`, or `Intel Probe` on
  the Weapons bar; watch `EW` salvos burst 14 hexes out in a violet EM ring (fouling enemy sensors
  and disrupting CMs), and verify enemy salvos also mix `EXT`, `EW`, and `STL` types.
- Option C (Engineering, Surprise & Carryover): right-click a friendly ship -> `Engineering` to
  toggle `Emergency Overthrust` or `Priority Impeller Repair`; test `+10s Next` maneuver carryover
  across cycle boundaries; check `TIRED` chip when stamina dips under 25%.

Full-battle replay export & salvo contact pruning (Build 98)

- Files: delivered in `honor_fleet_build_98.zip` (`PROJECT_NOTES.md`,
  `scripts/sensors/contact_manager.gd`, `scripts/playtest.gd`, `scripts/tests/headless_tests.gd`).
  Merge cleanly on macOS with `ditto <unzipped-folder> <honor-fleet-game-folder>` (or copy each file
  into its matching folder).
- Readout says Build 98.
- Play 2+ cycles and check the log: verify it reports exporting `honor_fleet_battle_replay.json`
  with all cycles (`2 cycles`, `3 cycles`, etc.) at a compact file size.
- Drag `honor_fleet_battle_replay.json` into `honor_fleet_replay_viewer-v2.html` and verify the
  entire battle plays continuously from Cycle 1 through the final turn with cycle markers on the
  timeline and a cumulative Full-Battle AAR.

Ship Card tooltips, 4-tier traits, officer casualties, rare COs & enemy parity (Build 97)

- Files: delivered in `honor_fleet_build_97.zip` (`PROJECT_NOTES.md`,
  `scripts/combat/officer_traits.gd` [NEW], `scripts/combat/defense_resolver.gd`,
  `scripts/combat/enemy_fire_ops.gd`, `scripts/combat/strike_ops.gd`,
  `scripts/damage_resolver.gd`, `scripts/playtest.gd`, `scripts/ui/ship_card.gd`,
  `scripts/tests/headless_tests.gd`). Merge cleanly on macOS with
  `ditto <unzipped-folder> <honor-fleet-game-folder>` (or copy each file into its matching folder).
- Readout says Build 97.
- Ship Card tooltips & 4-tier traits: click a friendly ship and hover over the **CO** line, each of
  the 6 station pips (`TAC`, `EWO`, `ATO`, `HELM`, `ENG`, `CREW`), and any `C·` (crew) or `H·`
  (hull) trait chip. Verify native tooltips appear with exact mechanical effects and officer traits
  (gold/red corner dots on pips).
- Wardroom rare commanders: open **Wardroom** before Turn 1 (or after a battle), check Officer
  Traits beside officer names, and verify the new **NAMED COMMANDERS** section at the bottom.
- Bridge casualties: when a `brg` or `flg` hit lands in combat, watch for `BRIDGE CASUALTY:` log
  lines and the red slash on the affected station pip / CO row.
- Enemy parity: watch enemy groups coordinate crimson **`LINK`** salvos at rendezvous, fire off-bore
  combined waves when turning, run silent on long-range light approaches, and share CM/PD escorts.

Tactical depth & rulebook completion: C6.113, C6.4212, C5.143, Auto-wedge & Standing Orders (Build 96)

- Files: delivered in `honor_fleet_build_96.zip` (`PROJECT_NOTES.md`, `scripts/hit_location_grid.gd`,
  `scripts/damage_resolver.gd`, `scripts/combat/defense_resolver.gd`, `scripts/combat/ship_menu_ops.gd`,
  `scripts/playtest.gd`, `scripts/tests/headless_tests.gd`). Copy each file into its matching folder
  (or merge cleanly on macOS with `ditto <unzipped-folder> <honor-fleet-game-folder>`).
- Readout says Build 96.
- Sidewall leakage (C6.113) & SI Core Cascade (C6.4212): fire oblique broadside shots on a capital
  ship (e.g. *Astra* or *Mars-B*) and watch the combat log for `(%d leaked around sidewall!)` and,
  once hits reach the `'C'` boxes on the SI track, `SI Core Cascade (C6.4212, x1): ...`.
- Escort PD reserve & kill donation cap (C5.143): open Options -> `ESCORT`, tick `Escort partner`,
  set `Hold PD` to `50%` (and optionally a `Max donate` cap). Verify the Ship Card shows
  `ESCORT (HOLD 50%)` and that the escort donates half its PD while keeping the other half ready
  within the same 2 s window.
- Auto-wedge & Standing Orders: right-click a friendly ship (or open Options -> `AUTOMATION`), set
  `Auto-wedge` to `Balanced` or `Cautious` and `Standing order` to `Engage`, `Screen flagship`, or
  `Stand off`. Verify Ship Card chips (`AUTO-WEDGE BAL`, `ORDER: ENGAGE`), automatic wedge rolls
  against incoming salvos, and autonomous maneuvering/firing when no manual orders are queued.

Deployment drag fix, distinct missiles/CMs & continuous light-speed fleet intel (Build 95)

- Files: delivered in `honor_fleet_build_95.zip` (`PROJECT_NOTES.md`, `scripts/playtest.gd`). Copy
  the 2 individual files into their matching folders (`honor-fleet-game/` and `honor-fleet-game/scripts/`)
  or merge with `ditto`.
- Readout says Build 95.
- Deployment drag fix: deploy with a starting formation, then drag the whole formation—verify zero
  lines back to the start position. Option-click (or box-select a subset) and drag a few ships away;
  verify they detach cleanly with no lines pulling them back to start.
- Distinct missiles & countermissiles: fire salvos and watch enemy return fire + CMs:
  - Friendly missiles = **cyan swept darts** with cyan-blue trails.
  - Enemy missiles = **crimson/orange barbed spearheads** with fiery trails (+ bright warning
    outline inside 28 hexes).
  - Countermissiles = **small diamonds with crosshairs** (**mint-emerald** for friendly CMs,
    **violet-magenta** for enemy CMs).
- Continuous light-speed fleet intel: split your fleet into two distant groups on a large map. Once
  Fleet A spots an enemy, watch periodic light-speed `INTEL` pulses stream to Fleet B every 8 s;
  select Fleet B and verify enemies on Fleet A's side stay hidden until the first light pulse
  arrives, then appear at their light-lagged positions with a cyan halo and `(-Xs)` lag tag.

One-click fleet firing & clickable struck/captured hulks with boarding card (Build 94)

- Files: delivered in `honor_fleet_build_94.zip` (`PROJECT_NOTES.md`, `scripts/playtest.gd`,
  `scripts/ui/ship_card.gd`). Copy the 3 individual files into their matching folders (on macOS,
  avoid replacing the whole `scripts/` folder—drag each file into its folder, or use `ditto`).
- Readout says Build 94.
- One-click fleet Fire: select a formation or control group, verify the salvo count box automatically
  fills to the group's full ready tube count, and click **Fire** once (test both `Sync launch` and
  `Linked salvo`, plus typing a custom count and clicking **Fire** directly without pressing Enter).
  Confirm every ship queues on the first click and the next turn starts ready at full fleet capacity.
- Clickable struck/captured hulks: click a struck enemy ship (like *Astra*) on the map or in the
  Fleet Roster while boarding is underway. Confirm the Ship Card opens without reassigning your
  fleet's missile target, displays status chips (`STRUCK COLORS`, `BOARDERS XX%`, `SI`), and shows
  the new **BOARDING** section (control bar with 50% bridge tick, Marines vs. Defenders, bonus,
  next-round timer, and Prize Crew / Holdouts once captured).

Ballistic inertia, linked salvos, AI surrender rework + Battle Stakes, adjustable speed (Build 93)

- Files: delivered in `honor_fleet_build_93.zip` (`PROJECT_NOTES.md`,
  `scripts/combat/missile_controller.gd`, `scripts/combat/officer_personality.gd`,
  `scripts/combat/strike_ops.gd`, `scripts/playtest.gd`). Drag and drop into the project folder and
  replace those 5 files (keep everything else from Build 92).
- Readout says Build 93. On the Deployment screen, verify the new **Battle stakes** dropdown
  (`Ordinary` / `Must hold`).
- Adjustable game speed: next to `Commit 10 s`, switch speed to `4x` or `8x` (or press `]` / `[`)
  with `Auto 1x` ticked. Quiet approach cycles run fast; confirm it drops back to `1x` when a new
  enemy ship is spotted or an enemy salvo appears within 40 hexes.
- Linked salvos: select 2+ friendly ships, switch `Sync launch` to **`Linked salvo`**, and queue
  **Fire**. Watch the cyan `RV #1` marker appear ahead of your ships: sub-salvos fly to the
  rendezvous, wait for slower siblings, and merge into ONE `LINK` salvo (check the log for
  `Linked salvo #... formed at rendezvous`).
- Exhausted missiles: fire a long powered shot that runs out of drive endurance. Confirm the salvo
  keeps flying straight along its heading at speed until it hits a ship or leaves the map.
- AI surrender fix: damage the enemy flagship while other enemy ships are healthy—when the flagship
  strikes on its own, its undamaged consorts now keep fighting instead of surrendering the fleet.

ECM soft saturation, SI durability, -1 missile depth, enemy counter-fire & random formations (Build 92)

- Files: delivered in `honor_fleet_build_92.zip` (`PROJECT_NOTES.md`, `scripts/playtest.gd`,
  `scripts/damage_resolver.gd`, `scripts/combat/defense_resolver.gd`,
  `scripts/combat/enemy_fire_ops.gd`, and 14 CA/BC/AUX/AMC/SB `data/*/*_pilot.json` files). Drag
  and drop into the project folder and replace existing files (keep everything else from Build 91).
- Readout says Build 92. Start a couple of battles with 2+ enemy ships: once detected, verify the
  enemy fleet spawned in varied formations (line abreast, line ahead, wedge, echelon, or screen)
  rather than always line abreast/wedge.
- Fire a synchronized long-range ballistic wave (MQL 18–25+): every salvo now meets ECM (with
  `(-N sat)` in the log for tight waves) instead of later salvos bypassing ECM at `ECM 0`.
- Watch heavy ships (Astra, Mars-B, Reliant, Star Knight) under fire: they should absorb exterior
  sidewall/weapon/hull damage rather than popping at 95% hull from bow natural-0 SI crits.
- Enemy fleet under long-range bombardment should now answer with ballistic counter-fire and close
  at full burn instead of sitting passively with full magazines.

SITS PD fix, allied screening, Turn 1 HUD fit, compact ship menu (Build 91)

- Files: delivered in `honor_fleet_build_91.zip` (`project.godot`, `PROJECT_NOTES.md`,
  `scripts/playtest.gd`, `scripts/damage_resolver.gd`, `scripts/combat/defense_resolver.gd`,
  `scripts/combat/ship_menu_ops.gd`). Drag and drop into the project folder and replace existing
  files (keep Build 90's updated `data/*/*_pilot.json` and all other scripts).
- Readout says Build 91. The game launches maximized inside the screen; on Turn 1 BEFORE committing,
  verify the Thrust slider, Maneuvers dropdown, Remove button, and bottom-right Messages button are
  all visible.
- Right-click any friendly ship (including near the bottom edge of the screen): the menu is compact
  with submenus showing current values (`Formation: ...`, `Spacing: ...`, `Wedge: ...`,
  `Countermissiles: ...`, `Crew alert: ...`) plus `Run silent` and `Go dark` fully visible.
- Run a battle where enemy cruisers/destroyers launch a wave at Reliant in a Screen formation:
  - Reliant's port/stbd PD now fires at power ~4.0 (not 25.0) on a 2 s mount cooldown.
  - Reliant and unthreatened screening ships fire auto/screen countermissiles (`(screen CM, standard)`)
	when waves exceed ECM + facing-mount PD.
  - Enemy salvos flying within 5 hexes of unthreatened screening Falcons/cruisers draw gold PD
	tracers and log `screens ...: ... PD engages passing salvo`.
- Remember to tick `Off-bore` in Weapons Options (or turn broadside) if you want bow-on friendly
  ships to throw full-hull salvos!

Build 90 fixes, light-speed packets, Option 1 missile volume, ship data spec (Build 90)

- Files: delivered in `honor_fleet_build_90.zip` matching the repo folders (`PROJECT_NOTES.md`,
  `scripts/playtest.gd`, `scripts/combat/ship_menu_ops.gd`, `scripts/combat/enemy_fire_ops.gd`,
  `scripts/combat/strike_ops.gd`, and all 30 `data/*/*_pilot.json` files). Drag and drop into the
  project folder and replace existing files.
- Readout says Build 90. On Turn 1 (before committing a cycle), verify the Thrust slider, Maneuvers
  dropdown, Remove button, and bottom-right Messages button are all visible inside the window.
- Right-click a friendly ship near the bottom of the screen: the ship menu shifts upward so
  Emissions ("Run silent" and "Go dark") are completely visible and clickable.
- Launch a probe far toward the enemy, pulse or let it spot ships, and let an enemy countermissile
  destroy it while blue report dots are still traveling back: the dots continue to your ship and
  deliver the contact ("(final transmission)" in the log).
- Start a battle with heavy ships on both sides (e.g. Reliant / Star Knight vs Astra / Mars-B /
  Mendelssohn): verify Reliant shows 9,632 CMs (not 100), enemy broadside salvos exceed 10 missiles,
  your ships fire auto-CMs against threatening salvos, and player Off-bore launches combine into a
  single salvo rather than two separate salvos.
- Check Deployment list: all 30 classes load cleanly without JSON warnings, and previously un-hittable
  bridges (e.g. Reliant, Star Knight, Mars-B) can take bridge hits and trigger crew checks.

Stealth and the light show (Build 89)

- Files: NEW scripts/combat/stealth.gd (create it first: playtest.gd and ship_menu_ops.gd preload
  it), then scripts/damage_resolver.gd, scripts/combat/ship_menu_ops.gd,
  scripts/combat/boarding_ops.gd, scripts/playtest.gd, and these notes.
- Readout says Build 89. Right-click one of your ships: Emissions has "Go dark (stealth ...)" under
  Run silent. Pick it: a steel-blue log line, a pale ring at 14 hexes and a DARK tag, card chip DARK,
  throttle readout DARK: NO DRIVE. The ship coasts straight on; the wheel and throttle do nothing.
- Let an enemy pass 20-140 hexes away: it doesn't find the dark ship. Inside 14 it does.
- Fire, Manual Fire, Ping, Probe and Board from a dark ship: each says it holds or waits. Beams
  stay quiet. A satellite or minefield still drops.
- Get a dark ship shot at: impact lines show ECM 0, PD 0, no countermissiles, and the card's SW
  values read the worst sidewall value.
- Wake up: log lines at 10 s (drive lit; raise the throttle to move), 20 s (defences back) and 30 s
  (fully awake). The tag counts down each step.
- Light show: ECM throws spinning neon shapes and sparks; decoys streak off with a flare; point
  defense fires gold tracers toward the salvo with bursts; countermissile kills burst ice-blue at
  the salvo. Enemy shows are orange/pink, and only while you can see that ship.
- Performance: in a 12 v 12 missile exchange, compare fps with Build 88.

Bug fixes from the Build 81 playtest (Build 82)

- Files: scripts/playtest.gd; data/rmn/daedalus_pilot.json; these notes. The separate
  daedalus_hit_location.csv is no longer used (delete it if you made it).
- Deployment list: Daedalus now says "detailed damage".
- Map clicks: ships low on the screen (above the command buttons) can be clicked, box-selected and
  given orders, and are drawn as ships, not dots.
- Option-click one ship of a formation, then right-click a destination (or turn the wheel, move the
  throttle, add a maneuver): the log says it leaves its formation and only that ship moves.
  Shift-click and Cmd-click still add/remove ships from the selection.
- With no contact the readout strip shows SALVO, TUBES READY and MISSILES for the selected ships.
- Fire blind (or Manual Fire with no contact), then Commit: the aiming line is gone. Esc cancels any
  aiming mode.
- Blind salvo: watch for "its seekers find ..." (it homes) or "reaches its aim point ... waits 30 s"
  then, if nothing comes within 30 hexes, it is lost. A ballistic blind salvo that passes within 30
  hexes of an enemy while coasting lights its drive.
- Weapons options: every checkbox has a white outlined box.
- Reset campaign, then New game: no ship starts damaged and no old satellite appears.
- Broadside with no contact: log says it needs a contact; heading and throttle are unchanged.

Sensor pictures, blind fire, Daedalus support ship (Build 81)

- Files: scripts/playtest.gd; data/rmn/daedalus_pilot.json; NEW data/rmn/daedalus_hit_location.csv
  (create before starting the game; replaced in Build 82 by rows in the JSON); data/class_mass.tsv; these notes.
- Deployment list: Daedalus shows as RMN AUX, 16 tubes, "detailed damage". If it says "simple
  damage", the sidewall format in its JSON is wrong (send damage_resolver.gd).
- Start a battle at 200 hexes. Before contact the Fire button reads "Fire blind". Press it: a dashed
  orange line follows the cursor from each ship in the linked group, with a crosshair and the range.
  Right-click: the log says the blind salvo is queued; an orange line marks the aim point.
- Try ballistic with an activation delay, and powered. A blind salvo that comes within 30 hexes of
  an enemy logs "its seekers find ..."; one that finds nothing logs "reaches its aim point ... drifts".
- Manual Fire with no contact: "Aim blind...", right-click a point, commit.
- Sensor pictures: once one ship sees an enemy, select a ship far behind it. The contact should
  appear on that ship's map a few seconds later (10 hexes of distance per second).
- The enemy should no longer hit you from far outside its own sensor range.
- Daedalus: 6 minefields and 8 satellites; slow to turn, thrust 3; heavy CM and PD answer.

Enemy judgement, retargeting, flag strikes, groups, panels, zoom (Build 79)

- Files: NEW scripts/ui/floating_panel.gd (install first: playtest.gd preloads it), then
  scripts/playtest.gd, and these notes.
- Replay the owner's battle setup. Expect enemy "plans N ballistic salvos" lines well before 90
  hexes once it holds your ships (after your ping it pings back), and enemy salvos arriving.
- Retargeting: "+N for the new target" now grows with distance (114 hexes: +13).
- Enemy CMs: "Countermissiles (Bastogne ...)" lines against salvos aimed at a neighbour.
- Flag strikes: get the enemy flagship to strike on its own. Orange STRIKE pulses to each enemy
  ship; on arrival they strike, except "refuses the order to strike" for Hard-liners and
  Glory-seekers.
- Groups: in placement, set control groups 1 and 2 from the starting formation, Start battle. The
  log says "Control groups now sail as separate formations"; a move order to group 1 moves only it.
- Panels: drag each title bar, resize with the corner, minimise, Lock (no dragging), double-click
  to reset. Quit and restart Godot: the layout is kept. Ship card and salvo card share a frame.
- Zoom: wheel in well past the old limit; hulls get big.

Formation start fix and options drawer (Build 78)

- Files: scripts/ui/command_icons.gd (new icons; install first), scripts/playtest.gd, these notes.
- Start fix: deploy with a starting formation, drag the fleet somewhere else in the zone, press
  Start battle, commit with no orders. The ships should stay where you put them (no drift back).
  Then give a move order: the formation should set off straight away, in shape.
- Also try: Form up during placement, then drag the group; and a fleet with no formation (single
  ships should behave exactly as before).
- Options drawer: press Options. Header with a close ×, two rows of labelled compartments with
  icons. Check each control still works (log lines and the queued salvo use the settings).
- The × and the Options button both close it.

Strike notices, ship menu, engineering rule (Build 77)

- Files: scripts/playtest.gd and these notes only.
- Ship menu: right-click one of your ships (don't drag). The menu shows the ship's name, then
  movement, formation, spacing, wedge, CM posture, alert and silent running, with current choices
  ticked. Try each one; the log should say the same thing the old bar control said. With a linked
  group selected, right-click a member: the header says "(N ships)" and the choice applies to all.
  The bottom bar no longer has the SHIP and FORMATION sections or Run silent.
- Right-click empty space: still a move order. Right-click-drag: move with facing, as before.
- Strike notices: get an enemy ship to strike while your salvos are inbound. A pale yellow
  "STRUCK" pulse runs from it to your flagship, then "RETARGET" pulses run out to each salvo. A
  salvo that arrives first still hits the hulk (no ECM/PD against it); later ones turn on another
  enemy (yellow "loses ... and turns on" line) or drift. Enough damage: "The struck hulk of ...
  breaks up" and it leaves the map.
- Enemy salvos at your ship that strikes: they keep coming for a while, then turn away. You only
  see the enemy's pulses if its flagship is on your sensors.
- Engineering rule: with today's ships, a gray line says no fleet has an engineering ship and
  every ship keeps its old minefield and satellite. Nothing else should change.

Boarding craft (Build 76)

- Files: NEW scripts/combat/boarding.gd (install first: playtest.gd preloads it), then
  scripts/playtest.gd, and these notes. Nothing else changes.
- Deployment log: a gray "Boarding craft (one per 40 Marines): ..." line lists each of your ships.
  If every ship shows 0 craft, the ship data has no Marines under crew; tell me the numbers.
- Board button (Weapons, probe icon) reads "Board N". Press, right-click an enemy ship: green line
  says the craft will launch at the commit. Too far (over 60 hexes): it says so at the commit.
- Craft: green chevrons with their Marine count, a faint dashed line to the target. Near the target
  its point defence shoots: gray "decoy spoils" lines, orange "destroys boarding craft" lines.
- Docking: green "Marines ... dock with ... and fight their way aboard". A green ring around the
  target fills with your share of the ship; gray progress lines every 5 s.
- At 50%: the target is disabled ("boarders hold the bridge"), drifts, and may strike.
- Capture: bold green "Your Marines take ...!", a "CAPTURED" flash, "PRIZE" under the ship, then a
  cyan line: the captured plot shows every enemy ship, identified, for 60 s (they appear on the map
  even out of sensor range).
- Holdouts: within 40 s you may see "Holdouts ... rise" (beaten, or the ship is lost again).
- Thrown off: orange "The boarders aboard ... are thrown back".
- Best first test: board a struck enemy ship (no point defence, bonus). Then a disabled one. Then a
  healthy one at close range, and expect to lose craft.
- Enemy: disable or strike one of your ships near an enemy ship with Marines; orange "launches N
  boarding craft" lines, an orange ring on your ship, and your crew fighting back.
- After the battle: green "taken into your service as a prize" and a cyan intelligence line. The
  campaign file gains "prizes" and "intel" lists.
- Replay: craft show as chevrons.
- Fix round: Godot opens with no errors and no warnings from lines 493, 6281, 8754. A ship that
  strikes stays on the map, dimmed, "(struck)", drifting; it can be picked with Board. The Board
  button has its own icon. Select an enemy as soon as it appears: the card says "unknown"; at
  "classified" it shows class counts only; at "identified" everything.

Identification for both sides, name leaks, map effects (Build 75)

- Files changed: scripts/playtest.gd, scripts/ui/fleet_roster.gd, scripts/ui/ship_silhouette.gd
  (and these notes). Replace ship_silhouette.gd before playtest.gd: playtest.gd calls its new
  functions. No new files.
- Roster: a newly seen enemy shows "?" instead of its hull percentage and no hull bar. Its
  percentage and bar appear when the blue "identified" log line appears (about 5 s of tracking).
- Opening log says "Enemy: N ships" instead of naming them.
- Watch the log for any real enemy name before its "identified" line, especially the orange
  enemy commander lines, fire spread lines and retargeting lines.
- Enemy behaviour: early in a battle the enemy should spread its fire more evenly (it can't see
  damage yet); once it has held your ships for a few seconds, a damaged ship of yours draws focus
  fire as before.
- Sidewall shimmer: a ship hit on a broadside gets a pale flickering band along that side that lifts
  away and fades in under a second. A hit on the wedge flares the wedge instead. Hits on the ends:
  no shimmer.
- Missile trails: powered salvos have a fading pale line behind them, curving as they lead the
  target. Ballistic salvos show none until they light their drives; a spent drive's trail shrinks away.
- Beams: the beam line starts at the hull edge facing the target with a short white flash there
  (broadside or hammerhead face), not at the ship's centre.
- Replay: shimmers, muzzle flashes and a short streak behind powered missiles.
- Performance: in a 12v12 with many salvos, compare fps with Build 74 (trails add one line per salvo).

Identification stages (Build 74)

- Only playtest.gd changed (and these notes). Build 73's ship_silhouette.gd must already be in.
- A new enemy contact appears as a diamond named "Contact 1" (2, 3 ... in the order first seen),
  and the log and roster use that name too.
- About 3 s of tracking later, a blue log line reads "Contact 1 classified: <Class>-class <type>",
  and the map shows its silhouette as "<Class>-class contact 1".
- About 2 s after that: "Contact 1 identified: <name>, ...", and the real name appears everywhere.
- Lose the track and regain it: the ship stays at the stage it reached; no new log lines.
- Select an unidentified enemy: the card's name is "Contact N" and its type line says "class unknown".
- An enemy that strikes shows its real name in the strike line.
- Watch for any log line that still shows a real enemy name too early (I changed about 50; some
  rarely used lines may have been missed), and for any script error mentioning _shown_name.

Battle map effects (Build 73)

- Build 74 changes the diamond rule below: diamonds now last 3 s of tracking, not 8, and are named
  "Contact N" rather than "Unidentified".
- Replace ship_silhouette.gd before playtest.gd: playtest.gd calls its new functions.
- Zoom in on one of your ships: two dark bars cross each hammerhead. Zoomed far out they disappear
  rather than clutter.
- With the throttle up, a faint blue band lies over the hull, wider at the bow, slowly pulsing while
  the battle runs. Lower throttle dims it; Coast or Silent removes it.
- A newly detected enemy is a diamond labelled "Unidentified", the same size for every class. Once
  your contact on it reaches target quality, it turns into its silhouette with its name, and stays
  that way even if you lose and regain the track.
- Selection and launch-group rings still work on the diamond.
- The replay shows the impeller marks too.

Courageous missile range (Build 72)

- Only playtest.gd changed; no ship data files need replacing.
- Put a Courageous in the fleet and launch at an enemy beyond 26 hexes (e.g. 60-150). The launch
  line shows a real MQL (about 12-15 plus officer and damage modifiers), not 99, and some salvos hit.
- No orange "Data warning" at battle start for the standard classes.
- Falcon and Apollo launches show the same MQLs as before (their bands reach 28, so nothing changes).
- Minefields laid by a Courageous also launch at a normal MQL.
- Watch any Bastogne launches: the Build 70 log had 3 at MQL 99. They should now be normal too.

Explosion retune, replay size, range-band warning (Build 71)

- Explosions should be rare: about 1 kill in 10. A line abreast at 12 hexes loses at most the
  ship that blew up plus some damage on its neighbours; no "X explodes" lines following one blast.
- SI kills now read "fails a structural integrity check and breaks up!"; the card says DESTROYED.
- After a cycle, the gray log line shows the replay export size in KB (expect roughly 1-2 MB for a
  busy cycle, against about 15 MB before). Only honor_fleet_last_replay.json remains in the
  Godot user folder; the old honor_fleet_cycle_NNN files are gone after the first export.
- At battle start, an orange "Data warning" appears only for a class with missiles and no range
  bands at all. (Build 71 expected it to name Courageous. That was a wrong diagnosis; see Build 72.)

Countermissile targeting and explosions (Build 70)

- New files first: scripts/combat/cm_planner.gd and scripts/combat/ship_explosion.gd. playtest.gd
  won't load without both.
- Two enemy salvos inbound at once, ships on standard: each ship's log line names the salvo it
  engages and "about N of M missiles expected to leak past ECM and PD". The nearer or bigger threat
  goes first; a second ship picks the other salvo rather than doubling up.
- Light posture commits smaller arrays than before against big salvos; heavy can commit the whole
  array. The reserve is still respected.
- Now and then (about 1 in 8 for an average crew): "the array lost lock; only about N% reached the
  salvo". More often with a poor ATO.
- Enemy countermissiles vary in size with the threat instead of always 50%.
- Destroy a ship: sometimes "X explodes (the wreck)!" with a flash and an orange ring out to 28
  hexes; ships inside take "The blast reaches ..." hits, fewer further out. A ship whose wedge faces
  the blast takes nothing. Your own ships near an exploding friend are hit too.
- A badly hurt ship hit in the core may get "fusion plant breaches!" and blow up.
- Salvos close to an explosion are destroyed. Chain explosions are possible in tight formations.
- Replay: the blast ring shows there too.

Ship silhouettes by mass (Build 69)

- New file first: scripts/ui/ship_silhouette.gd must exist before playtest.gd will load.
- Ships are dumbbells: a hammerhead at each end, a narrow spine between, a short white nose tick.
  The forward hammerhead is slightly wider than the aft one.
- Size follows class mass: in a mixed scenario a destroyer is clearly smaller than a light cruiser,
  and a battlecruiser or bigger clearly larger again. Bigger ships also look chunkier (wider
  hammerheads and spine).
- A ship with no row in data/class_mass.tsv draws at the old middle size. If every ship is the same
  size, the table isn't loading or the class ids don't match; tell me.
- Selection and group rings, the name label and the stamina bar sit outside the hull at every size.
- Replay draws the same shapes.
- Things to judge for the next pass: overall size at your usual zoom, how big the size gap feels,
  and whether the shape reads as a ship.

Fleet fire distribution (Build 68)

- New files first: scripts/combat/fire_distribution.gd (playtest.gd won't load without it) and
  scripts/tests/fire_distribution_tests.gd.
- `godot --headless --path . -s res://scripts/tests/fire_distribution_tests.gd` → "fire
  distribution: N passed, 0 failed".
- Options drawer, MISSILES row: "Spread fire 30%" after "Wait until tubes bear".
- 3 or more friendlies vs 3 or more enemies, all held on sensors. Link the group, Fire: a salmon log
  line "Fire spread over N of M known enemy ships ..." and the time bar shows salvos on different
  targets. The chosen target always gets fire. Early in the battle (before 3 hits have landed) the
  planner guesses damage low, so it tends to concentrate; after the first impacts it should spread.
- Set Spread fire to 0% and fire again: everyone on the chosen target, no spread line.
- Manual Fire with a linked group: the same spread at the commit.
- Enemy with 2+ ships in range of 2+ of yours: orange "Enemy commander spreads fire: ..." when the
  split changes; its salvos land on more than one of your ships.
- One ship firing alone: unchanged.

Command bar and Pulse menu (Build 67)

- New file first: scripts/ui/command_icons.gd must exist before playtest.gd will load.
- The bar fits on screen at 1920 wide with a 12-ship fleet selected: two lines of compartments
  (WEAPONS, SENSORS, TURN; GROUPS, SHIP, FORMATION), every button with an icon. Nothing cut off.
- Icons are sharp, not blurry or oversized (20 px). If they show at 40 px, icon_max_width is not
  being applied; tell me.
- Second Fire button reads "Manual Fire". Pressing it turns it amber ("Pick target..."), and it stays
  amber once a target is set. Probe, Ping, Sat and Mines go amber when queued; Run silent goes violet
  ("Go loud"), then amber "Loud in Ns".
- Launch two probes from one ship (two cycles), then open Pulse: both are listed, oldest first.
  Tick both: both get "PULSE SET" on the map and both pulse at the commit. "Pulse all ready" ticks
  every ready probe and satellite, including other ships'.
- A satellite that just pulsed shows "(recharging N s)" in the menu, greyed out.
- Dropdowns: wedge (Level/Port/Stbd), CM posture and alert (coloured lamps) show their icons, and
  picking an item still changes the ship as before.

Missile retargeting and manual fire (Build 66)

- Kill a ship with salvos still inbound: each gets "Salvo #N loses X and turns on Y" (MQL +2) if
  another enemy is in its reach, or "loses X with nothing else in reach ... drifts on" otherwise.
  The salvo card reads RETARGETED or LOST, DRIFTING. Drifting salvos fade out after 120 s.
- Same from the enemy side: when one of your ships dies, its incoming enemy salvos turn on another
  of your ships (yellow log line) and your auto countermissiles answer them as usual.
- Fire button: press, right-click an enemy: button reads "Fire: <name>", a dashed red line to it.
  Commit: a full salvo from every bearing tube. Right-click empty space: each ship uses its own
  target. With a linked group selected, every ship in it fires.
- Queue a time-bar salvo for later in the cycle, then a manual Fire: the manual salvo leaves the
  held tubes for the queued one.
- Fire when no tube bears: "no free tube bears ... not fired". Press Fire again to cancel.

Silent running and enemy believed positions (Build 65)

- New file first: scripts/combat/silent_running.gd must exist before playtest.gd will load.
- `godot --headless --path . -s res://scripts/tests/silent_running_tests.gd` → "silent running:
  N passed, 0 failed". The main headless_tests.gd run should be unchanged.
- Command row: Run silent after Ping. Press it: log line in violet, the button reads Go loud, a faint
  violet ring (70 hexes) and SILENT tag on the map, SILENT chip on the card, throttle readout says
  SILENT DRIVE and the speed tops out at a quarter.
- Start at 200 hexes, go silent at once and hold course: enemy ships that pass within 140 but beyond
  70 do not find you (they don't turn toward your ship, plan no salvos at it, and the enemy keeps
  pinging and probing as if blind). Inside 70 they find you.
- Queue a salvo from a silent ship: at launch an orange "gives itself away with a missile launch"
  line, GOING LOUD 10 s, then "fully loud again" after 10 s; speed picks up by itself.
- Go loud by the button: the button reads Going loud 10 s for that planning phase; during the next
  cycle the ship's crew works at -1, so ECM, point defense and countermissile lock are a little worse.
- Ping from a silent ship: it goes loud. An enemy ping still finds a silent ship.
- A silent ship with an enemy inside beam range that has not found it holds its beams; once found,
  it fires and goes loud.
- Formation with one silent ship: the whole formation slows to the silent ship's quarter speed.
- Enemy behaviour change: an enemy that loses you steers for where it last saw you, then loiters
  there and falls back on pings and probes after its blind cycles. Starting beyond 140 hexes, it
  heads for where your fleet began. Check that ordinary (loud) battles still close as before.

Minefields and satellite takeover (Build 64)

- Command row: Minefield (1) after Satellite. Press it, commit: a cluster of four green hexagons
  M1 stays where the ship was, with a faint red 90-hex ring and a fainter 100-hex ring.
- Lure an enemy ship within 90 hexes: after the 10 s arming time the log says "Minefield M1 fires
  a pod: 6 missiles at ..." and a salvo leaves the field; another follows every 10 s until the four
  pods are used or the enemy leaves the ring. The pod count on the label drops.
- When an enemy ship comes within 100 hexes (or after the first volley) the label adds "(found)".
  If the enemy is heading into the ring, the log says "... fires 6 missiles at your minefield M1",
  an orange streak flies to it, and "-N pods" or "miss" shows on arrival.
- Win a battle with an enemy satellite on the map: the log says you take it over, and next battle
  it is a cyan square reporting to your flagship.

Satellites that stay on the map (Build 63)

- Drop a satellite, win (or end) the battle: the log says it stays on this map. Start a new battle:
  the log says it is still in place and reports to your flagship, and the cyan square is where you
  left it.
- Enemy ships passing near it in the new battle are reported from turn 1.
- The enemy drops a satellite where its flagship starts. When it pulses (orange ring), it can be
  shot down by your nearest ship within 60 hexes; one that survives is back in the next battle.
- Campaign > Reset campaign clears all saved satellites.

Satellites and ping answer delay (Build 62)

- Command row: Satellite (1) after Pulse. Press it ("Satellite: queued"), commit: a small cyan
  square S1 stays where the ship was, with the faint 80-hex circle and the dashed laser link.
  The ship moves on; S1 does not move.
- Enemy ships passing within 80 hexes of S1 are reported ("Satellite S1 reports ...") and shown.
- Select the ship that dropped it; Pulse reads "Pulse S1". Pulse: the PULSE dot travels out, S1
  pings, its label reads "recharging 60 s" and counts down; Pulse is lit again after a minute.
- An enemy ship within 60 hexes when S1 pulses fires a countermissile at it.
- Ping the enemy: their orange answer ring starts about 4 s after your ring reaches them.

Light-speed signals and ping answers (Build 61)

- Launch a probe far out, then Pulse it: at the commit a white dot with a cyan halo leaves your
  ship and travels to the probe, labelled "PULSE 12.3s" counting down; the probe pulses when the
  dot arrives.
- While a probe sees an enemy ship, small cyan dots stream down the dashed link to your ship.
- Demand surrender: a gold DEMAND dot travels to the enemy flagship (only drawn if you can see it),
  then a gold REPLY dot comes back; the answer is logged as it arrives.
- Ping while the enemy is within 180 hexes: as soon as your ring reaches them, an orange "ENEMY
  PING" ring starts from that enemy ship.
- Pulse a probe far from your ships, near an enemy: the enemy pings back; its ping misses your
  ships, so some time later an enemy probe pulses (orange ring) near where your probe was.

Probe fixes (Build 60)

- Launch a probe; when the next planning phase starts, Pulse P1 is lit without clicking anything.
- Pulse a probe within 60 hexes of an enemy ship: the log says the enemy fires a countermissile at
  it, an orange streak flies at the probe (once it is within 140 hexes of one of your ships), and
  "Probe P1 destroyed" (or "misses", then another one) follows. The Pulse button goes away.
- A probe that pulses from more than 60 hexes away survives.
- An enemy probe that pulses near your ships draws a cyan countermissile from your nearest ship.
- The Options row no longer shows the Probe salvo checkbox.

Recon probes (Build 59)

- Command row: Probe (2) and Pulse buttons after Ping. Press Probe: "Aim: right-click". Right-click
  the map: a short cyan line shows the aim and the button reads "Probe: queued". Commit: a cyan
  diamond P1 leaves the ship with a faint 80-hex circle and a dashed line back to the ship.
- Start 200+ hexes apart with the enemy undetected. Send a probe toward them: once it gets within
  80 hexes of an enemy ship, the log says "Probe P1 reports 1 new enemy ship (the data took N s)"
  and the ship appears; it stays visible while the probe can see it.
- Press Pulse ("Pulse P1: queued"), commit: the log gives the order's travel time, then a cyan ring
  from the probe. Echoes come back late (ring time plus relay). The enemy goes to action stations
  but does not learn where your ship is.
- Stay hidden for two cycles: an enemy probe launches (not shown); a minute later its orange pulse
  ring appears and the probe's diamond shows for 20 s.
- The Options row checkbox now reads "Probe salvo" and still works as before.

Commanding officers and the surrender demand (Build 58)

- Headless tests: the count goes up (personality checks plus four older tests that now run). If one
  of the older ones (command chain, light speed, deployment zone, ship mass) fails, it is an old bug
  the tests never caught, not a new one.
- First battle on this build: the log says who takes command of each ship ("Commander X takes
  command (Cautious)"). Campaign > Wardroom shows the commanding officer line under each ship.
  Next battle: same captains (saved).
- With no enemy on sensors, Demand surrender is greyed out. Once one is detected, press it ("Demand:
  queued"), commit: the log gives the light-speed delay; the button reads "Awaiting reply".
- Early in a battle, the answer is a refusal with "needed 0". Cripple or destroy most of the enemy
  and demand again: a non-zero chance, the commander's personality is named, and on acceptance
  every enemy ship strikes and the battle ends in victory with prizes.
- After the battle, the log names each enemy ship's commander and personality.

Move orders and formation selection (Build 57)

- Form two or three ships up (wedge). Click one member: all of them highlight as the selection.
  Option-click one member: only that ship.
- In planning, right-click (two-finger click) empty space: a green dashed line to a diamond, small
  circles where each member will sit, and "MOVE N hx". Log: "Move order: ... N hexes".
- Right-drag instead: a yellow arrow while dragging, then the diamond gets a heading arrow and the
  stations turn to match. Drag the time slider: the ghosts head for the point.
- Commit and run cycles: the formation travels, slows, stops on the point and turns to the arrow;
  the log says "has reached its move point". No orbiting or overshoot loops.
- Click the heading wheel, or queue a Turn: the move order disappears. Right-click one of your own
  ships: "Move order cancelled".
- A ship with no formation moves on its own the same way. Two loose ships selected keep their spacing.
- Campaign > Wardroom: solid dark background, text easy to read.

Active ping and wardroom (Build 56)

- Ping button sits right of the alert menu. Select a ship, press Ping: it reads "Ping: queued" and the
  log says the ship will ping. Press again to cancel. Commit: a cyan ring grows from the ship to the
  faint 180-hex circle in about 18 s.
- Start a battle at 200+ hexes with the enemy undetected. Ping: enemy ships within 180 hexes appear
  once their echo is back (a ship 100 hexes out appears 20 s after the ping), stay for about 20 s,
  then go back to undetected or lost. The log reports "ping is back: N enemy ships found".
- After pinging, the button reads "Ping in N s" and is greyed for a minute.
- Wait 3 cycles out of sensor range: the enemy pings; an orange ring and "Enemy ping from ..." appear
  once its pulse reaches one of your ships, and that enemy ship shows for about 20 s.
- Campaign > Wardroom: the officer table shows Post / Name / Grade / XP / Battles in readable columns
  with the buttons on the right; no column of single letters. Nothing is cut off on the right.

Ship card and fleet panel (Build 43)

- Ship card top right: a dot and OPERATIONAL / DISABLED / DESTROYED. Under the type line, chips for
  what is true now (e.g. WEDGE PORT, COAST, SI 18/20, SW P+4 S+4); SI turns amber at two thirds and
  red at one third.
- CREW section at the bottom: alert and stamina bar, six pips (TAC EWO ATO HELM ENG CREW) coloured
  red Poor, grey Average, green Veteran, gold Elite, and trait chips. The enemy's crew reads
  "unknown" until the battle ends.
- Fleet panel: hull bar turns amber then red as damage builds; thin yellow missile bar with "N msl";
  a small stamina bar with alert ticks on Falcon and Apollo.
- The Godot warning about "ready" in ship_card.gd is gone.

Layout and traits (Build 42)

- Options + opens two rows: MISSILES (probe, ballistic, off-bore, wait, activate after, impact after)
  and DEFENSE (CM reserve, cover escorts, escort partner). Nothing is cut off at the right.
- Campaign + (command row) opens a small panel on the right with New game, Strike colors, Drydock,
  Wardroom and Reset campaign.
- Missile labels read "×N"; hover over a salvo or select it for "#id ×N hexes s".
- Linking ships shows the dotted gold line with no "SYNC LAUNCH" text.
- After a battle with 3+ mistakes on one ship, the log says it earned Sloppy; the next battle's
  opening log lists the trait under that ship's wardroom.

Alert levels, log and layout (Build 41)

- Each turn starts with the time bar at T+0.
- Messages: wheel or two-finger scroll goes back through the log; new lines don't jump you to the
  bottom until you scroll back down. Each wardroom lists one officer per line.
- With no enemy salvo tracked, the INCOMING row is hidden; the Replay row appears after cycle 1,
  and its playback controls only while replaying.
- Set Falcon to At ease and let a salvo appear within 100 hexes: red "Surprise attack!" line, the
  impact shows ECM 0 and PD 0 from Falcon, and Falcon switches to Action stations.
- Hold Action stations for 30 cycles: the bar empties, the log says the crew is worn out, and the
  card shows WORN OUT.

Wardroom and arrow keys (Build 40)

- Click into "Activate after" and use the arrow keys: the cursor moves and the camera stays put.
- Click a button or dropdown, then press the arrows: the camera pans and nothing in the panel changes.
- Wardroom before the first cycle: transfer one officer, close; the battle restarts and the log shows
  the new officer in the wardroom line. A second transfer on the same ship is greyed out.
- Requisition buttons are greyed out without enough points, or when the officer is already that good.

Damage (builds 24-25)

- Impact log names the side hit and shows penetrated / deflected counts.
- Ship card status line shows SI left and sidewall values; sidewall values rise as boxes burn.
- Ships die on SI; an "EXPLODED" status appears on some kills.
- Planning panel GET THROUGH tile drops when firing at a fresh broadside and rises against ends.

Wedge, decoys, magazines

- Wedge menu: dashed band while rolling, solid band when up. That broadside cannot fire.
- ECM log says "the wedge (+12)" for salvos on the wedge; CM launch toward the wedge is refused.
- Decoy log line appears for salvos of 4+; each mount runs out of decoys separately.
- When the tubes that bear are empty, the log says so even with missiles left in other mounts.

Countermissiles and detection

- Two CM orders < 2 s apart from one ship: second rejected at planning.
- CM orders beyond magazine: excess rejected.
- AI CM attempt while cooling: retries after cooldown, logs once, no log flood.
- Enemy salvo beyond 120 hexes is not drawn or listed until detected; message shows the range that applies.

Missiles

- Direct salvo: endurance counts down only while powered. Ballistic: full while coasting.
- Target beyond powered reach: exhaustion logged, salvo goes ballistic, never reactivates,
  AI does not waste CMs on it, and it still impacts on contact.
- Short-range intercept still impacts before exhaustion.
- AI salvo planned at range 40-90 that fires under 35 goes powered.

Defense and damage

- PD vs a larger salvo: spare boxes stay ready.
- Missile weapon hit removes a tube on the side facing the attacker.

Replay

- After one cycle, "Review last cycle" enables; banner reads AUTHORITATIVE STATE LOCKED.
- Scrub T+0..T+10: ships, missiles, PWR/A@/EXHAUSTED labels change. Prev/Next event works.
- Play/Pause at 0.25x and 4x. Planning, Queue, Resume, Commit disabled in replay.
- Effects (beams, ECM, PD, CM intercepts, activations, impacts) show about 1 s per event and repeat
  identically on re-scrub; CM resolves and salvo kills appear.
- Exit at T+3: live state is end-of-cycle, not T+3. Zoom/pan in replay does not change combat state.
- Second cycle: Review opens the newest cycle. Export JSON shows the current build label.
- Wedge orders and decoy use are logged as events, but replay may not redraw the wedge band; check it.

UI

- Ship card appears on ship click; magazine segments match the count; tube grid shows cooldown and
  reserved orders; clicks outside the card reach the map.
- Zoomed-in visuals: ship silhouettes, arrowhead salvos, cyan beams, violet ECM rings, gold PD tracers.

Fleets (Build 46)

- Deployment: 4 slots per side, "none" works, Deploy is disabled until each side has a ship.
- 1v1, 2v2, 4v4 and 1v4 battles start, run and end (victory and defeat).
- Same class twice on one side: "Falcon" and "Falcon II", separate wardrooms.
- Click an enemy: "Fleet target" log line, red bracket, roster marker; salvos go to it.
- Each enemy logs its own plan and fires its own salvos; each answers salvos aimed at it.
- Roster height fits the ship count; with 9+ ships rows go to one line.
- An old save (Build 45 deployment) loads as Falcon + Apollo vs Chanson or whatever was saved.

Enemy fleet commander (Build 47)

- Headless tests: the seven "fleet commander" checks pass.
- 2v2 with both friendlies healthy: orange "splitting fire" line, each enemy on a different ship.
- Hurt one friendly below about half: "all ships concentrate fire on ..." and both enemies shoot it.
- Hurt an enemy below half: another enemy "closes up to cover" it, a dotted line joins them, and
  it fires countermissiles at salvos aimed at the damaged ship.
- Below 30%: "turns away to open the range", WITHDRAWING chip; the last enemy never runs.
- Enemy ships slow down inside 50 hexes rather than flying through your formation.

Formations and group orders (Build 48)

- With 3-4 friendlies, pick Wedge: a log line, station rings appear, the ships move into them.
- Turn the wheel and change the throttle: the guide turns and the others swing round with it.
- Change the spacing box: the stations move at once.
- Lose the guide: the next ship takes over and the formation closes up.
- Broadside in formation: everyone turns to the guide's heading and coasts.
- Select one ship, click an enemy: only that ship (or its formation) targets it. Cmd-click: all.
- The prediction ghosts show the followers holding station.

Enemy crews and time bar (Build 49)

- Long-range start (200+): occasionally a dark ballistic salvo produces the green "Surprise!" line.
- Over a long battle, an occasional green "X fumbles a missile launch" line for a visible enemy.
- Time bar with 2+ ships: underline colours match the ships; the selected ship's orders are bright;
  four orders at the same second stack instead of overlapping; maneuvers are violet triangles.
- Headless: the two new "timeline" checks pass.

Formation steering (Build 50)

- Repeat the user's test: 3 ships, flagship stopped, Wedge at 12. Followers should turn, move to
  the amber rings, slow down, stop, and turn to the flagship's heading; the rings go faint blue and
  the "Formation on ..." log line stops. Expect 2-4 cycles (ships turn at most 8 deg/s).
- Then 40% throttle and a 30 deg turn: followers keep station without circling.
- Echelon at 12 while moving.

Least-movement formations (Build 51)

- Deploy 3 ships with Starting formation: Wedge. They start in a wedge; no "Formation on" line.
- Deploy in line abreast, then pick Wedge at 12 while stopped: only the middle ship moves (12
  hexes forward); the log says "Longest move 12 hexes".
- Change Wedge to Line ahead at speed: ships swap to the nearest stations, no one loops round.
- Lose a ship: the others re-plan and close up.
- Headless: the five "formation planner" checks pass.

Bigger fleets (Build 52)

- Deployment: 12 slots a side, both columns scroll; Fill with slot 1 and Clear work.
- 8v8 and 12v12: note the fps / sim / preview numbers at the bottom right during planning and
  during a cycle with lots of missiles in flight, and report them.
- 3+ enemies start in a wedge (6+ in a line abreast) and move together; one detached to escort
  peels off.

Drawing speed-ups (Build 53)

- Same 12v12, zoomed in, lots of missiles: report fps (Build 52 was 15-20).
- Trails: about 3 cycles long, fading out toward the tail.
- With 13+ salvos on screen, unlabelled salvos still show their label on hover.
- The background looks the same as before (nebula colours, stars drifting as you pan).
