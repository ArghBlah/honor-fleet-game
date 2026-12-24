# Honor of the Fleet

A 2D Honorverse grand-strategy (4X WEGO) and SITS 2.0 tactical naval warfare game built with **Godot 4.8** (Forward+ / Metal 4).

## Running It

1. Open **Godot 4.8** and choose **Import**.
2. Select `project.godot` in this folder.
3. Press **F5** (Run). The first run may take a moment while Godot builds its local cache.

## Folder Layout

- `scenes/` — Scene files (`.tscn`), including `playtest.tscn` (the main game entry point).
- `scripts/` — Strictly-typed GDScript 4.8 source (`combat/`, `strategic/`, `ui/`, `audio/`, `scenarios/`, `replay/`, `sensors/`).
- `shaders/` — Forward+/Metal 4 CanvasItem shaders (hull lighting, impeller wedges, sidewall ripples, GPU missiles, explosions, smoke, shockwaves).
- `data/` — Ship specs, pilot JSONs, and rules data (`ships.tsv`, per-faction JSONs).
- `assets/` — Installed art and audio (`portraits/` 74, `ships/` 19 hero plates, `ship_sprites/` 52 top-down hulls, `intro/` 4 fleet paintings, `audio/cic_chatter/` 48 VHF radio clips).
- `tools/` — Offline utilities (`check_build.py` gatekeeper, `process_ship_sprite.py`, `generate_cic_chatter.py`, `ui_audit.gd`).
- `docs/` — Long-term roadmap, canon lore bible, reference PDFs/design doc, and `docs/archive/` (completed plans & Builds 1–180).

## Key Documentation ("One Fact, One File")

- **`STATUS.md`** — **Single live scoreboard** (current Build #, Playtest Inbox, Active Work Queue, Last 5 Builds).
- **`AGENTS.md`** — Engineering, GDScript 4.8 strict typing, formatting, and mandatory build closeout rules.
- **`GEMINI_HANDOFF.md`** — Evergreen architecture/module map and copy-paste session prompts.
- **`PROJECT_NOTES.md`** — Append-only build history (Builds 181+; older Builds 1–180 live in `docs/archive/BUILD_HISTORY_ARCHIVE.md`).
- **`docs/MASTER_ROADMAP.md`** — High-level long-term milestones and completed era summaries.

## Automated Build Gatekeeper

Run before committing any build:

```bash
python3 tools/check_build.py
```

Verifies build-number sync across `playtest.gd`, `STATUS.md`, and `PROJECT_NOTES.md`, Unix LF + tabs-only hygiene, clean git staging, and Godot 4.8 `--check-only` compilation on modified scripts.
