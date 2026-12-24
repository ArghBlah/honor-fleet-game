# Honor of the Fleet — Live Status Scoreboard

> **Single Source of Truth:** Every new Gemini or Antigravity chat reads **`AGENTS.md` + `STATUS.md`** first and updates **`STATUS.md` + `PROJECT_NOTES.md`** at the end of every build. Never duplicate backlog/status across other docs.

- **Live Build:** 310
- **Last Feature Commit:** Build 310 (`main` → `ssh-origin/main`)
- **Installed Assets:** `74/74` portraits · `19/19` hero plates · `52/52` ship sprites (100% faction × tier coverage) · `4/4` intro paintings · `48` VHF CIC radio clips
- **Code Audit Status (168 files):** **0 Critical Bugs · 0 High Bugs · 0 High Perf · 0 Remaining Medium Perf** (Medium/Low bug & code cleanup remaining)
- **Automated Gatekeeper:** `python3 tools/check_build.py` (checks build sync, LF/tabs, clean staging, Godot `--check-only`)

---

## In-Progress Handoff

*(Empty — last build `310` completed cleanly and pushed. When pausing mid-task or low on tokens, write: current build/commit, half-done work, exact next step + files, and open decisions here.)*

---

## Playtest Inbox (Owner Notes)

Drop quick bugs, visual tweaks, or ideas here after running the game in Godot. Move to **Last 5 Builds** once shipped.

*(Inbox clear — Solarian League 4X map invasion fleets & kow-tow defiance stances shipped immediately in Build 308!)*

---

## Active Work Queue

Routing tags: **`[Gemini · Small]`** = incremental single-area change · **`[Antigravity · Milestone]`** = multi-file refactor, shader/art pipeline, perf pass, or cross-system milestone.

- [ ] **[Antigravity · Milestone]** **26-Sprite `1024px` Legacy Remaster** *(Queued after image quota reset ~5:17 PM local)* — Wave 3A: 7 RMN Manticore hulls · Wave 3B: 11 Haven/Andermani/Silesia core hulls · Wave 3C: 8 Stations/Misc/Pirates.
- [x] **[Antigravity · Milestone]** **Build 304 — Remaining Medium Performance Pass** — 4X map `_draw()` texture caching & dispatch bar rebuild guards (`strategic_map_ui.gd`, `dispatch_bubble_bar.gd`), `diplomacy_panel.gd` duplicate refreshes + subtab gating, `CicWidgetsType.clear_children()` across Bureau panels & modals, single-source Dijkstra (`strategic_state.gd`, `patrol_ops.gd`), `fleet_power()` custom-design cache, plus `lac_ops`, `countermissile_ops`, `sensor_contact_ops`, `tactical_hud_ops`, and `main_menu_overlay` Medium Perf items.
- [ ] **[Gemini · Incremental]** **Build 305+ — Remaining Medium & Low Code Review Cleanup** — Systematically clear verified Medium Bug & Low items from the Build 299 audit in small focused builds.
- [ ] **[Gemini · Small]** **4X Right-Click Menu Cleanup (Critic Fix #3)** — Group secondary fleet right-click commands into `Special Ops ▸` and `Fleet Doctrine ▸` sub-menus (pending owner sign-off on exact split).
- [x] **[Antigravity · Milestone]** **ONI / Espionage & Mesan Shadow-Ops** — Deepened counter-intel, disinformation/mole-hunt espionage, and Mesan Alignment covert cell destabilization + exposure inside existing ONI & Diplomacy views (zero new top-level Bureaus, zero scrollbars).
- [x] **[Antigravity · Milestone]** **Solarian League & Late-War Endgame** — Full SLN Frontier Fleet & OFS escalation arcs (`solarian_crisis.gd`), Talbott Cluster annexation plebiscite & 3-Act Galactic Event crisis, 1919/1921 PD Grand Alliance coalition diplomacy (+6% joint BuRes R&D per ally, tariff offset), and Diplomacy Solarian sub-tab.
- [ ] **[Gemini · Incremental]** **Final 4X + SITS Balance & 4-Bookmark QA Pass** — Live playtest tuning across `1900 / 1905 / 1919 / 1921 PD`, defense industry/yard charters, and `24v24–48v48` M3 checks.

---

## Last 5 Builds

*(Older build history: Builds 181–298 in `PROJECT_NOTES.md`, Builds 1–180 in `docs/archive/BUILD_HISTORY_ARCHIVE.md`.)*

- **Build 310:** Medium & Low Code Review Cleanup Pass #2 (Tactical Combat Layer) — verified 0 Godot `--check-only` warnings across all 94 combat/UI/scenario/replay scripts and guarded zero-vector `.normalized()` edge cases in `countermissile_ops.gd`, `missile_controller.gd`, `salvo_ops.gd`, `sensor_assets_ops.gd`, and `enemy_fire_ops.gd`.
- **Build 309 (`9715c1a`):** Medium & Low Code Review Cleanup Pass #1 (4X Strategic Layer) — fixed invalid `none` treaty writes/defaults in `conquest_system.gd`, restored `state.treaties` lookup for Grand Alliance Trade/NAP relation discount in `solarian_crisis.gd`, guarded POW captures to `PLAYABLE_FACTIONS` in `strategic_state.gd`, prevented `PatrolOps.is_raider_fleet()` from hijacking `solarian` invasion fleets, and detached debrief portrait children before `queue_free()` in `strategic_bridge_ops.gd`.
- **Build 308 (`6587df3`):** Solarian League 4X Map Invasion Fleets & Kow-Tow Stances — Tier 3 OFS spawns live `solarian` SLN Battle Fleet / Frontier Fleet expeditions (`FACTION_DEFS`) that hunt and attack every major empire that refused to kow-tow, player & AI Kow-Tow / Repudiate OFS Tribute diplomacy, SLN defeat rewards (`-12%` OFS pressure), and live SLN fleet tracker in `DiplomacyPanel`.
- **Build 307 (`1c9f37e`):** Solarian League & Late-War Endgame — OFS Pressure & Tier 0–3 escalation (`solarian_crisis.gd`), Old Chicago Envoy, Talbott Cluster plebiscite & 3-Act Galactic Events (`talbott_annexation_crisis`, `grand_alliance_summit`), 1919/1921 PD Grand Alliance coalition (+6% BuRes R&D per ally, OFS trade tariff offset), OFS Inbox Ultimata, and Diplomacy Solarian League sub-tab.
- **Build 306 (`08530e2`):** ONI / Espionage & Mesan Shadow-Ops — bookmark-scaled Mesan Alignment covert cells (`manpower_cell`, `diplomatic_provocateur`, `whisper_campaign`, `yard_mole`), 100% Alignment Exposure milestone, 2 new ONI covert counter-ops (`mesa_counter_sweep`, `tech_counter_leak`), direct ONI purge strip, and Diplomacy Mesa Cell warning pills.

---

## Explicitly Retired / Do Not Re-Add

- In-battle fleet resupply (logistics stays strictly on the 4X layer)
- Boards of Inquiry / Courts-Martial
- Institutional Doctrine
