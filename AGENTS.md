# Honor Fleet — Agent Engineering Standards

Honor of the Fleet is a Godot 4.8 2D Honorverse naval warfare game combining a SITS 2.0 tactical engine (`scripts/playtest.gd`, `scripts/combat/*`) with a 4X grand-strategy campaign layer (`scripts/strategic/*`).

## 1. Context & Documentation Hygiene ("One Fact, One File")
- **Read `AGENTS.md` + `STATUS.md` first** at the start of every new chat (~10 KB total). `STATUS.md` is the **single live scoreboard** (live build #, Playtest Inbox, Active Work Queue, Last 5 Builds, In-Progress Handoff).
- **`GEMINI_HANDOFF.md`** is the evergreen architecture/module map and copy-paste prompt playbook (no duplicated build status or backlog).
- **`PROJECT_NOTES.md`** is an append-only build history log (Builds 181+). **Never load the full file** — read only the top ~50 lines or `grep` for specific builds.
- **`docs/MASTER_ROADMAP.md`** holds high-level long-term milestones and completed-era summaries only.
- **`docs/archive/`** holds completed historical design plans and Builds 1–180 (`BUILD_HISTORY_ARCHIVE.md`). **Never treat archived files as unfinished work.**
- Keep this local `AGENTS.md` under 8 KB; do not rely on global `~/.gemini/GEMINI.md`.

## 2. Strict GDScript & File Rules (Godot 4.8)
- **Strict typing — no unsafe `:=` inference:** Never use `:=` on untyped `Dictionary.get()`, bracket indexing on untyped `Array`/`Dictionary` (`arr[i]`, `dict["k"]`), or untyped host references (`g.*`). Always declare an explicit type (`var emp: Dictionary = empires[fid]`, `var ships: Array = flt["ships"]`) or wrap in an explicit cast (`str()`, `int()`, `float()`, `bool()`, `Vector2()`, `Color()`).
- **Indentation & line endings:** **Tabs only** for indentation in all `.gd` files. Never spaces for indentation, never CRLF (`\r\n`) line endings — always Unix LF (`\n`).
- **No shadowing:** Never shadow `Object`, `Node`, or `Control` built-in methods or properties (`tr`, `get`, `set`, `name`, `position`, `size`, `visible`, `scale`, `rotation`, `modulate`). Never give local variables or loop counters the same name as a member variable.
- **Module preloads:** Do not self-reference a script's own `class_name` inside that script. Preload peer modules as constants (`const FooType = preload("res://scripts/...")`) and call static helpers via the constant.
- **Godot 4 idioms:**
  - `String.join()` requires a `PackedStringArray`.
  - `Dictionary ==` performs deep comparison; compare stable string IDs (`uid`, `id`) instead.
  - Use `Image.create_empty(...)`, not `Image.create(...)`.
  - Prefer explicit `\n` escapes over raw multi-line string literals in formatted strings.
- **Safety & Security:** Use data-only `JSON.parse_string()` on hardcoded `user://` paths (never load executable `.tres` scripts from user saves or accept arbitrary file paths), and validate/clamp all deserialized numeric values.

## 3. Architecture, Design & UI Boundaries
- **No-Scroll UI Policy:** Minimize scrolling across all strategic Bureaus, docks, and modals. The **only** permitted scrollable lists are in **battle mode**: (1) ship lists when many ships are present, (2) ship bridge squawks, and (3) action logs.
- **Zero new top-level Bureaus:** Integrate new strategic systems into existing Bureaus rather than adding new top-level Bureau tabs.
- **Flashpoint rank rule:** Never assign Flag Officers to small-unit Flashpoints.
- **Portrait preservation:** Preserve `portrait_id`, `scarred`, `is_spotlight`, `battles`, and `battle_record` on officers, Nemeses, Minor Polity envoys, and Domestic Bloc reps.
- **Decouple 4X simulation from UI:** All new strategic 4X rules and simulation logic MUST live in pure `RefCounted` classes under `scripts/strategic/` with zero `SceneTree`/`Control` dependencies and full JSON serialization (`to_dict()` / `from_dict()`).
- **Keep strategic UI modular:** Place Bureau overlays and sub-panels in `scripts/strategic/ui/` rather than inflating `scripts/strategic/strategic_map_ui.gd`.
- **Protect `scripts/playtest.gd`:** Avoid growing `scripts/playtest.gd` except for minimal integration hooks (wiring strategic signals, tactical battle bridge sync, bumping `BUILD_LABEL`). Extract non-trivial logic into `scripts/combat/` or `scripts/strategic/`.
- **Single-owner concurrency rule:** Never let two parallel agents edit `scripts/playtest.gd` or `scripts/strategic/strategic_state.gd` at the same time. Treat both as single-owner files.
- **Dual-Mode Tactical Testing (`10s WeGo` + `Continuous Pause-and-Order`):** Tactical combat supports both classic `10s WeGo` (pause at each 10s cycle boundary) and `Continuous Pause-and-Order` (a thin Auto-Continue layer sharing the same 10s tactical heartbeat). Every future tactical combat, UI, pause/auto-pause, or order-execution change MUST be verified in **both** modes — confirming manual Space pause/resume, mid-cycle order edits, auto-pause interrupts, and battle-end transitions work cleanly with zero mode-specific regressions.

## 4. Build Verification, Git & Mandatory Closeout Checklist
- **No new headless tests (Owner standing rule):** Keep pure strategic/combat logic decoupled, but do **not** write new headless test scripts or list headless test runs in playtest checklists.
- **Git workflow:** Push commits via `git push ssh-origin main` (leave `origin` untouched). Prefix commits with `Build <N> [Antigravity]: ...` or `Build <N> [Gemini]: ...`. Never commit `.godot/`, `*.import`, `*.uid`, `*.translation`, `.DS_Store`, `docs/Honor_Harrington_ePub/`, or `data/rmn/daedalus_pilot.json`.

Before marking ANY build complete:
1. Bump `BUILD_LABEL` in `scripts/playtest.gd`.
2. Update `STATUS.md` (Live Build #, Last Feature Commit placeholder/notes, check off `[x]` completed queue/inbox items, update **Last 5 Builds**, and update **In-Progress Handoff** if anything remains).
3. Prepend a 1-bullet summary and update `Latest build:` in `PROJECT_NOTES.md` (update `docs/MASTER_ROADMAP.md` only when a major milestone finishes).
4. Run `python3 tools/check_build.py` (verifies build-number sync, LF/tabs hygiene, clean staging, and Godot `--check-only`) and fix any failure.
5. Commit strictly intended files and push via `git push ssh-origin main`.
6. Present a short plain-English closeout receipt: what changed, `check_build.py` result + commit hash, and a **"What to check in Godot"** list (explicitly noting visual/runtime behavior is confirmed once run live in Godot, and including checks for both `10s WeGo` and `Continuous Pause-and-Order` whenever tactical combat or pause UX is touched).
