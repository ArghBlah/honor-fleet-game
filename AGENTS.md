# Honor Fleet — Agent Engineering Standards

Honor of the Fleet is a Godot 4.8 2D vector-graphics Honorverse naval warfare game combining a SITS-inspired tactical engine (`scripts/playtest.gd`, `scripts/combat/*`) with a 4X grand-strategy campaign layer (`scripts/strategic/*`).

## 1. Context & Documentation Hygiene
- `PROJECT_NOTES.md` is a ~448 KB archive (~4,400 lines). **Never load the full file into context.** Read only the top ~250–300 lines for current status and recent builds, or `grep` for specific sections. Use `GEMINI_HANDOFF.md` as the compact current-state summary for new chats.
- Keep project rules in this local `AGENTS.md` (under 8 KB); do not rely on global `~/.gemini/GEMINI.md`.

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
- **Decouple 4X simulation from UI:** All new strategic 4X rules and simulation logic MUST live in pure `RefCounted` classes under `scripts/strategic/` with zero `SceneTree`/`Control` dependencies and full JSON serialization (`to_dict()` / `from_dict()`), so it stays testable without writing new headless test scripts.
- **Keep strategic UI modular:** Place Bureau overlays and sub-panels in `scripts/strategic/ui/` rather than inflating `scripts/strategic/strategic_map_ui.gd`.
- **Protect `scripts/playtest.gd` (~10.0k lines, down from ~14.5k):** Avoid growing `scripts/playtest.gd` except for minimal integration hooks (wiring strategic signals, tactical battle bridge sync, bumping `BUILD_LABEL`). Extract non-trivial logic into `scripts/combat/` or `scripts/strategic/`.
- **Single-owner concurrency rule:** Never let two parallel agents edit `scripts/playtest.gd` or `scripts/strategic/strategic_state.gd` at the same time. Treat both as single-owner files and assign explicit non-overlapping folders/files to parallel workers.

## 4. Build Verification, Git & Completion Checklist
- **No new headless tests (Owner standing rule):** Keep pure strategic/combat logic in decoupled modules so it stays testable, but do **not** write new headless test scripts or list headless test runs in playtest checklists.
- **Git workflow:** Push commits via `git push ssh-origin main` (leave `origin` untouched). Never commit `.godot/` cache files or untracked `.import`/`.uid` churn unless intentionally adding new assets.

Before marking any build complete:
1. Check all modified `.gd` files for CRLF line endings (Unix LF only) and leading-space indentation (tabs only).
2. Bump `BUILD_LABEL` in `scripts/playtest.gd`.
3. Prepend a concise build history entry and update the "Latest build" line in `PROJECT_NOTES.md`.
4. Remember visual/UI behavior is only confirmed once the user runs the game in Godot — always say so and provide a short, plain-English "What to check in Godot" list.
