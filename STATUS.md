# Honor of the Fleet — Live Status Scoreboard

> **Single Source of Truth:** Every new Gemini or Antigravity chat reads **`AGENTS.md` + `STATUS.md`** first and updates **`STATUS.md` + `PROJECT_NOTES.md`** at the end of every build. Never duplicate backlog/status across other docs.

- **Live Build:** 315
- **Last Feature Commit:** Build 315 (`main` → `ssh-origin/main`)
- **Installed Assets:** `74/74` portraits · `19/19` hero plates · `52/52` ship sprites (100% faction × tier coverage; `52/52` hi-res `1024px`) · `4/4` intro paintings · `48` VHF CIC radio clips
- **Code Audit Status (168 files):** **0 Critical Bugs · 0 High Bugs · 0 High Perf · 0 Remaining Medium Perf** (Medium/Low bug & code cleanup remaining)
- **Automated Gatekeeper:** `python3 tools/check_build.py` (checks build sync, LF/tabs, clean staging, Godot `--check-only`)

---

## In-Progress Handoff

*(Empty — last build `315` completed cleanly and pushed. When pausing mid-task or low on tokens, write: current build/commit, half-done work, exact next step + files, and open decisions here.)*

---

## Playtest Inbox (Owner Notes)

Drop quick bugs, visual tweaks, or ideas here after running the game in Godot. Move to **Last 5 Builds** once shipped.

*(Inbox clear — pod-cloud launch origin fix & pre-battle placement formation/spacing sync shipped in Build 313; 26-Sprite `1024px` Legacy Remaster completed in Build 314!)*

---

## Active Work Queue

Routing tags: **`[Gemini · Small]`** = incremental single-area change · **`[Antigravity · Milestone]`** = multi-file refactor, shader/art pipeline, perf pass, or cross-system milestone.

- [x] **[Antigravity · Milestone]** **26-Sprite `1024px` Legacy Remaster** — ~~Wave 3A: 7 RMN Manticore hulls~~ *(Done Build 312)* · ~~Wave 3B: 11 Haven/Andermani/Silesia core hulls~~ *(Done Build 313)* · ~~Wave 3C: 8 Stations/Misc/Pirates~~ *(Done Build 314 — `52/52` hi-res `1024px` complete!)*.
- [x] **[Antigravity · Milestone]** **Build 304 — Remaining Medium Performance Pass** — 4X map `_draw()` texture caching & dispatch bar rebuild guards (`strategic_map_ui.gd`, `dispatch_bubble_bar.gd`), `diplomacy_panel.gd` duplicate refreshes + subtab gating, `CicWidgetsType.clear_children()` across Bureau panels & modals, single-source Dijkstra (`strategic_state.gd`, `patrol_ops.gd`), `fleet_power()` custom-design cache, plus `lac_ops`, `countermissile_ops`, `sensor_contact_ops`, `tactical_hud_ops`, and `main_menu_overlay` Medium Perf items.
- [ ] **[Gemini · Incremental]** **Build 305+ — Remaining Medium & Low Code Review Cleanup** — Systematically clear verified Medium Bug & Low items from the Build 299 audit in small focused builds.
- [x] **[Gemini · Small]** **4X Right-Click Menu Cleanup (Critic Fix #3)** — Grouped secondary fleet/system right-click commands into native `Special Ops ▸` and `Fleet Doctrine ▸` sub-menus in `strategic_map_ui.gd`.
- [x] **[Antigravity · Milestone]** **ONI / Espionage & Mesan Shadow-Ops** — Deepened counter-intel, disinformation/mole-hunt espionage, and Mesan Alignment covert cell destabilization + exposure inside existing ONI & Diplomacy views (zero new top-level Bureaus, zero scrollbars).
- [x] **[Antigravity · Milestone]** **Solarian League & Late-War Endgame** — Full SLN Frontier Fleet & OFS escalation arcs (`solarian_crisis.gd`), Talbott Cluster annexation plebiscite & 3-Act Galactic Event crisis, 1919/1921 PD Grand Alliance coalition diplomacy (+6% joint BuRes R&D per ally, tariff offset), and Diplomacy Solarian sub-tab.
- [ ] **[Gemini · Incremental]** **Final 4X + SITS Balance & 4-Bookmark QA Pass** — Live playtest tuning across `1900 / 1905 / 1919 / 1921 PD`, defense industry/yard charters, and `24v24–48v48` M3 checks.

---

## Last 5 Builds

*(Older build history: Builds 181–298 in `PROJECT_NOTES.md`, Builds 1–180 in `docs/archive/BUILD_HISTORY_ARCHIVE.md`.)*

- **Build 315:** Medium & Low Code Review Cleanup Pass #3 (Runtime Error Elimination & Zero-Vector Hardening) — eliminated all 4 production runtime `SCRIPT ERROR`/Engine errors surfaced by `headless_tests.gd` (`comms_log_panel.gd` non-Dict `speaker_portrait` guard, `buships_panel.gd` `is_inside_tree()` guard before `get_viewport_rect()`, `bulog_panel.gd` `.get("desc", "")` safe lookups, and `strategic_state.gd` missing `system_id` guard in `apply_tactical_result()`) and hardened 6 remaining unguarded `.normalized()` zero-vector edge cases across `withdraw_ops.gd`, `patrol_ops.gd`, `tactical_map_draw_ops.gd`, and `playtest.gd`.
- **Build 314 (`d4d9d65`):** Ship Sprite Remaster Wave 3C (Final 8 Stations, Misc & Pirates — `52/52` Hi-Res Complete) — faithfully remastered the final 8 legacy `512px`/`256px` sprites (`misc/{merchant,platform}`, `pirates/{escort,station}`, `stations/{depot,fort,shipyard,station}`) at 2K into crisp `1024px` transparent RGBA `.webp` sprites (with enclosed interior space voids cleanly opened on `pirates/station` and `stations/depot`), and added `--no-rotate` to `tools/process_ship_sprite.py` so vertical/square orbital stations and drydocks preserve exact orientation (`52/52` sprites now hi-res `1024px`).
- **Build 313 (`cc58520`):** Pod-Cloud Launch Origin Fix, Pre-Battle Placement Formation Sync & Ship Sprite Remaster Wave 3B — spatially clustered igniting pods into 1–4 real pod-cloud wave salvos with per-pod eruption plumes (`pod_origins`) and forward ignition streaks (`pod_ops.gd`, `salvo_ops.gd`, `tactical_map_draw_ops.gd`, `playtest.gd`); wired pre-battle placement formation/spacing dropdowns to immediately arrange selected ships, active control group, or full friendly fleet and persist into battle layouts (`tactical_input_ops.gd`, `tactical_hud_ops.gd`); faithfully remastered all 11 Haven, Andermani, and Silesia core hull sprites to `1024px` (`44/52` sprites now hi-res).
- **Build 312 (`906d05b`):** Ship Sprite Remaster Wave 3A — faithfully remastered all 7 legacy `512px` RMN Manticore hull sprites (`waller`, `podnought`, `clac`, `battlecruiser`, `cruiser`, `escort`, `lac`) at 2K and processed them via `tools/process_ship_sprite.py` (`--hard-thresh 12 --soft-thresh 28`) into crisp `1024px` transparent RGBA `.webp` sprites (`33/52` sprites now hi-res).
- **Build 311 (`a1bdf34`):** 4X Right-Click Menu Cleanup (Critic Fix #3) — grouped secondary fleet/system right-click commands in `strategic_map_ui.gd` into native `Special Ops ▸` (satellite hacks, shakedown cruise, messenger boat intercept/board, mine sweeping, sensor hack purge, false flag, detachment recall) and `Fleet Doctrine ▸` (patrol route/pause/auto-rotate/clear, autonomous detachments, ROE selector) sub-menus while keeping core movement/dock/supply/inspect actions 1 click away.

---

## Explicitly Retired / Do Not Re-Add

- In-battle fleet resupply (logistics stays strictly on the 4X layer)
- Boards of Inquiry / Courts-Martial
- Institutional Doctrine
