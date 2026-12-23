# Honor of the Fleet

A 2D Honorverse grand-strategy (4X WEGO) and SITS 2.0 tactical naval warfare game built with **Godot 4.8** (Forward+ / Metal 4).

## Running It

1. Open **Godot 4.8** and choose **Import**.
2. Select `project.godot` in this folder.
3. Press **F5** (Run). The first run may take a moment while Godot builds its local cache.

## Folder Layout

- `scenes/` — Scene files (`.tscn`), including `playtest.tscn` (the main game entry point).
- `scripts/` — Strictly-typed GDScript 4.8 source (`combat/`, `strategic/`, `ui/`, `audio/`, `scenarios/`, `replay/`).
- `shaders/` — Forward+/Metal 4 CanvasItem shaders (hull lighting, impeller wedges, sidewall ripples, GPU missiles, explosions, smoke, shockwaves).
- `data/` — Ship specs, pilot JSONs, and rules data (`ships.tsv`, per-faction JSONs).
- `assets/` — Installed art and audio (`portraits/` 74, `ships/` 19 hero plates, `ship_sprites/` 52 top-down hulls [100% faction × tier coverage], `intro/` 4 fleet paintings, `audio/cic_chatter/` 48 VHF radio clips).
- `tools/` — Offline asset & audit utilities (`process_ship_sprite.py`, `generate_cic_chatter.py`, `ui_audit.gd`).
- `docs/` — Roadmaps, canon lore bible, design references, and build history archives.

## Key Documentation

- **`docs/MASTER_ROADMAP.md`** — Current live build status (**Build 303**) and upcoming development roadmap.
- **`GEMINI_HANDOFF.md`** — Compact architecture map, asset counts, and project summary.
- **`AGENTS.md`** — Engineering, GDScript 4.8 strict typing, formatting, and UI rules.
- **`PROJECT_NOTES.md`** — Living build history and status (top section; older Builds 1–180 live in `docs/BUILD_HISTORY_ARCHIVE.md`).

## Status

**Live Build: 303** — Features a full 4X WEGO campaign across 4 historical bookmarks (`1900 / 1905 / 1919 / 1921 PD`), 30 Quick Tactical Battle scenarios, full canon Phases `C1`–`C6`, **52/52** top-down hull sprites (100% faction × tier coverage; 26 legacy sprites queued for `1024px` remaster after image quota reset), Forward+/Metal shader VFX & shared-material `instance uniform` ship batching, hull breakup physics, gradual fading missile trails, cluster-centered pod ignition flares, 48-clip multi-station VHF radio intercom chatter + 4X Admiralty soundscape, polar chart grid, light-speed missile stand-down on surrender, and **0 Critical / 0 High bugs & 0 High perf bottlenecks** across the full 168-file audit. See `docs/MASTER_ROADMAP.md` for upcoming milestones.
