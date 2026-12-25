# Honor of the Fleet — 2D Visual & UX Polish Pass Specification

> **Design Specification Only:** Live build numbers and queue tracking live strictly in `STATUS.md`.

## Core Art Direction
- **Palette:** Unified `Frontier CIC` (`#060e15` petrol-slate space, `#0b161c` translucent glassmorphic panels, `#74e5d5` seafoam-cyan friendly/FTL, `#f5a42a` kinetic amber alerts/salvos/selected, `#e05a52` muted crimson hostile, `#eaf4f4` crisp off-white typography).
- **Aesthetic Target:** Strictly **2D layered aerospace cartography & tactical UI** inspired by *Falling Frontier* (aerospace clarity, leader-line telemetry brackets, physicalized logistics, sunlit crescent shading) and *Endless Space 2* / *Stellaris* (political territory washes, deep-space atmosphere, deliberate pacing), showcasing existing `1024px` top-down ship sprites and Keith Parkinson–inspired oil portraits.

## Global Standing Rules
1. **Whisper-Faint Background Grids (`3–5%` opacity max):** Keep polar/tactical grids barely perceptible across the Galaxy Map, Star System Orrery, and SITS Battle View so they add subtle atmosphere without ever competing with lanes, orbits, ships, or labels.
2. **Mandatory Mouseover Tooltips on All Abstracted Data:** Anytime data is abstracted into icons, pip bars, compact badges, or collapsed map clusters (e.g., SITS right-hand `SELECTED` ship subsystem readout, `LINKS`/`CRAFT`/`SI`/`SW` pills, collapsed `5 BUOYS` tag), it MUST provide a crisp mouseover tooltip explaining what each indicator represents alongside its live numeric value.
3. **Automated Visual Verification Loop:** Every visual polish pass runs windowed GPU captures via `tools/ui_audit.gd` (Metal `Forward+`, outputting to gitignored `tools/ui_audit_out/` at `1280x720` and `1920x1080`) to inspect real before/after pixels rather than guessing blind.

---

## Pass A — 4X Pacing, Smooth Orrery Kinematics, Living Galaxy Map & Zoom-Dive Transition
- **Deliberate 4X Time Pacing & Smart Auto-Slow:**
  - Recalibrate `1x` speed to `~0.5` game-days/sec on the Galaxy Map (`0.5x / 1x / 2x / 4x` steps), auto-scaling slower (`~0.25` days/sec) when zoomed inside the Star System Orrery.
  - Give hyperlane transits slightly heavier multi-day pacing and give wormhole transits a visible `0.5d` transit pulse ring.
  - Smart auto-slow / soft-pause with a crisp corner callout when hostile fleets enter sensor coverage or cross a border lane.
- **Living 4X Galaxy Map:**
  - Auto-center and zoom-to-fit the star network cleanly on campaign start and `Center` click (fixing bottom-right cramping).
  - Translucent Voronoi / polygonal faction territory washes (`Manticore` cyan, `Haven` crimson, `Andermani` amber, `Silesia` emerald, `Neutral` slate).
  - Subtle deep-space dust wisps beneath a whisper-faint (`3–5%`) polar coordinate grid.
  - Screen-space label de-clutterer (separating `TREVOR'S STAR` / `ENDICOTT BELT`, keeping floating loot/production chips from colliding over unrelated stars).
  - Living logistics: animated glowing convoy pips gliding along active Trade Lanes & BuLog routes + luminous concentric lensing rings on Wormhole Junction hubs.
  - Quiet *Falling Frontier*–style thin angled leader-line hover telemetry bracket for the selected/hovered system.
- **Star System Orrery (Overview + Fleet Selected):**
  - Smooth fleet kinematics (eased acceleration/braking, heading slerp, calm station loiter orbits — eliminating waypoint snapping/stuttering).
  - Curved dashed maneuver trajectory arcs with ETA tick marks (`ETA 1.8d`) and soft drive-plume wakes behind moving fleets.
  - Directional sunlit crescent shading on planets facing the central star + hairline orbital ellipses with fine degree ticks.
  - **Real rocky sunlit 2D asteroid belts** (e.g., `Unicorn Belt` rendered as hundreds of varied, directionally lit boulders, rubble shards, and mineral dust wisps — replacing dashed placeholder rings).
  - Glowing dashed `HYPER-LIMIT` perimeter boundary ring + translucent cyan radial sensor-coverage domes around recon buoys.
  - Sleek docked right-edge **Selected Fleet Panel** (flag admiral portrait, `SUPPLY` badge, compact ship rows using real **top-down** `1024px` ship silhouettes/sprites + hull/ammo bars with tightened vertical rhythm, and compact `Intercept | Patrol | Dock | Hyper-Jump` strip).
- **Seamless `0.45s` Galaxy ↔ Orrery 2D Zoom-Dive Transition:**
  - `0.00–0.18s`: Optical cubic-out zoom toward the clicked star while adjacent labels/lanes fade to `25%`.
  - `0.18–0.32s`: Star-corona glow blooms and cross-dissolves while the Orrery expands `0.72x → 1.0x`.
  - `0.32–0.45s`: Orbits, planets, and Hyper-Limit settle at `1.0x` as chrome fades/slides in.
  - Symmetrical zoom-out reverse on `close_system_view()`, scroll-wheel continuity on hovered stars, and instant click/`Esc` skip with zero stuck input state.

## Pass B — Unified SITS Tactical Perimeter HUD & Decluttered Battlespace
- **Unified Edge-Docked Left Rail (`12px` margin, zero overlaps):** Lock `FLEET` roster (top), `SCENARIO / DRILL` card (middle, `10px` gap, fully wrapped text — no horizontal clipping), and a slim 2-line docked `BRIDGE COMMS` ticker (bottom-left) into one coordinated column across `1280x720` and `1920x1080`.
- **Battlespace Clarity & De-Cluttering:**
  - Shared screen-space label de-clutterer + thin angled *Falling Frontier* leader lines to compact non-overlapping callout pills (`COURAGEOUS · CL`, `FALCON · DD`, `CONTACT 01 · CA`).
  - Collapse clustered orbital buoy sentences (`S2/S3/S5/S6 left from an earlier battle`) into one compact muted badge (`5 BUOYS`), expanding only on hover or close zoom.
  - Zoom-adaptive 3-tier LOD so secondary telemetry fades out cleanly when zoomed out.
- **Real Clustered Rocky 2D Asteroid Fields:** Craggy, directionally lit boulder clusters with rubble fragments and soft mineral dust haze (replacing empty dashed ovals), paired with subtle ringed-planet crescent horizons.
- **Complete Abstracted-Data Hover Tooltips:** Audit and wire clear mouseover tooltips on every pip bar, status icon, sidewall diagram, subsystem row, `LINKS`/`CRAFT`/`SI`/`SW` badge, `ORDERS` button, and collapsed map tag inside the SITS battle view.

## Pass C — Art-Direction Unification & Camera/UI Juice
- Bring Deployment Overlay, Scenario Editor, and Bureau drawers onto the unified translucent `Frontier CIC` glassmorphic styling + subtle starfield backdrop (retiring legacy black-void `#0088ff` borders).
- Tighten Quick Battle scenario browser pagination (`sparse_pagers` `60.6%` fill → ~2–3 denser pages).
- Critically damped pan/zoom camera easing on both maps + crisp `120–160ms` slide/fade transitions on Bureau drawers.
- Expand `tools/ui_audit.gd` with `--shots` filtering covering mid-action SITS combat VFX, Orrery (Overview & Fleet-Selected), and Bureau drawers (`BuShips`, `BuLog`, `BuPers`, `Diplomacy`, `ONI`).

## Pass D — Combat VFX, Sprite Life & Forward Tactical Tie-Ins
- Soft directional cyan/amber impeller wedge glow arcs along ship broadsides.
- Sweeping curved luminous missile salvo trails + crisp geometric white/cyan diamond PD/CM intercept bursts.
- Subtle venting sparks / flicker damage states right on crippled `1024px` ship sprites.
- Unified 2D visual language ready for upcoming tactical/4X builds: Bow-Wall/Stern-Wall directional shimmer, Wedge Interposition deflection arcs, `AIM: DRV/WPN` reticle tags, Wormhole Lockout barrier rings, and covert `Bolthole` yard markers.
