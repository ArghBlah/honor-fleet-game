# Honor of the Fleet — Live Status Scoreboard

> **Single Source of Truth:** Every new Gemini or Antigravity chat reads **`AGENTS.md` + `STATUS.md`** first and updates **`STATUS.md` + `PROJECT_NOTES.md`** at the end of every build. Never duplicate backlog/status across other docs.

- **Live Build:** 303
- **Last Feature Commit:** `67c0565` (`main` → `ssh-origin/main`)
- **Installed Assets:** `74/74` portraits · `19/19` hero plates · `52/52` ship sprites (100% faction × tier coverage) · `4/4` intro paintings · `48` VHF CIC radio clips
- **Code Audit Status (168 files):** **0 Critical Bugs · 0 High Bugs · 0 High Perf Bottlenecks** (Medium/Low cleanup remaining)
- **Automated Gatekeeper:** `python3 tools/check_build.py` (checks build sync, LF/tabs, clean staging, Godot `--check-only`)

---

## In-Progress Handoff

*(Empty — last build `303` completed cleanly and pushed. When pausing mid-task or low on tokens, write: current build/commit, half-done work, exact next step + files, and open decisions here.)*

---

## Playtest Inbox (Owner Notes)

Drop quick bugs, visual tweaks, or ideas here after running the game in Godot. Move to **Last 5 Builds** once shipped.

*(Inbox clear — gradual missile trail fade-out shipped in Build 301; pod ignition animation origin fix shipped in Build 302.)*

---

## Active Work Queue

Routing tags: **`[Gemini · Small]`** = incremental single-area change · **`[Antigravity · Milestone]`** = multi-file refactor, shader/art pipeline, perf pass, or cross-system milestone.

- [ ] **[Antigravity · Milestone]** **26-Sprite `1024px` Legacy Remaster** *(Queued after image quota reset ~5:17 PM local)* — Wave 3A: 7 RMN Manticore hulls · Wave 3B: 11 Haven/Andermani/Silesia core hulls · Wave 3C: 8 Stations/Misc/Pirates.
- [ ] **[Antigravity · Milestone]** **Build 304 — Remaining Medium Performance Pass** — 4X map/orrery `_draw()` caching & daily UI rebuild guards (`strategic_map_ui.gd`, `dispatch_bubble_bar.gd`), `diplomacy_panel.gd` duplicate refreshes, `CicWidgetsType.clear_children()` across 6 Bureau panels, single-source Dijkstra (`strategic_state.gd`, `patrol_ops.gd`), `fleet_power()` custom-design cache, plus `lac_ops`, `countermissile_ops`, `sensor_contact_ops`, `formation_ops`, `tactical_hud_ops`, `main_menu_overlay` Medium Perf items.
- [ ] **[Gemini · Incremental]** **Build 305+ — Remaining Medium & Low Code Review Cleanup** — Systematically clear verified Medium Bug & Low items from the Build 299 audit in small focused builds.
- [ ] **[Gemini · Small]** **4X Right-Click Menu Cleanup (Critic Fix #3)** — Group secondary fleet right-click commands into `Special Ops ▸` and `Fleet Doctrine ▸` sub-menus (pending owner sign-off on exact split).
- [ ] **[Antigravity · Milestone]** **ONI / Espionage & Mesan Shadow-Ops** — Deepen recon/counter-intel/tech espionage and Mesan destabilization inside existing ONI & Diplomacy views (zero new top-level Bureaus, no scrollbars).
- [ ] **[Antigravity · Milestone]** **Solarian League & Late-War Endgame** — Full SLN Frontier Fleet & OFS escalation arcs, Talbott Cluster crises, and 1919/1921 PD coalition diplomacy.
- [ ] **[Gemini · Incremental]** **Final 4X + SITS Balance & 4-Bookmark QA Pass** — Live playtest tuning across `1900 / 1905 / 1919 / 1921 PD`, defense industry/yard charters, and `24v24–48v48` M3 checks.

---

## Last 5 Builds

*(Older build history: Builds 181–298 in `PROJECT_NOTES.md`, Builds 1–180 in `docs/archive/BUILD_HISTORY_ARCHIVE.md`.)*

- **Build 303 (`67c0565`):** Apple Silicon M3 60 FPS Performance Pass — all 8 High + 5 core tactical Medium perf bottlenecks cleared; single shared-material `instance uniform` `ship_hull.gdshader` batching.
- **Build 302 (`87c860e`):** Pod ignition animation origin fix (flares/smoke now erupt at the pods, not mother ship) + all 17 remaining tactical High bugs (**0 Critical / 0 High Bugs left**).
- **Build 301 (`13ee86b`):** All 14 remaining 4X High bugs (Shards 08–10, 4X layer 100% High-bug-free) + gradual timestamped missile trail fade-out (`MISSILE_TRAIL_MAX = 24`).
- **Build 300 (`298f4b0`):** All 3 Critical audit bugs (`z_index = 0` pass ordering, Scenario Editor `open({})`, Replay `PackedStringArray` cache) + top combat & UI soft-lock fixes.
- **Build 299 (`6f56188`):** Hull shader clarity & warm/cool 3D lighting, close-zoom `SIDEWALL XX%` callout, polar 4X chart range rings on `Grid` toggle, `surrender_chime` & `missile_disarm` audio cues.

---

## Explicitly Retired / Do Not Re-Add

- In-battle fleet resupply (logistics stays strictly on the 4X layer)
- Boards of Inquiry / Courts-Martial
- Institutional Doctrine
