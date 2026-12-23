# Ship Progression, Campaign Scale & Match Setup Implementation Plan (Builds 236–237)

> **Status:** **COMPLETED** across **Builds 236–238** (Build 236: foundations, bug fixes & 4X match setup; Build 237: Era I–IV hull gating, BuRes rebalance & AI modernization; Build 238: BuRes pacing balance pass). Retained as design & tuning reference.
> **Base Build:** 235 (*Honor of the Fleet*, Godot 4.8, commit `fc6f387`).
> **Origin:** Two-phase read-only design analysis comparing open-roster vs. tech-gated ship classes.
> **Note vs. backlog:** This owner-approved *"Treaty Fleet & Wartime Modernization"* plan supersedes the earlier backlog wording in `GEMINI_HANDOFF.md` / `PROJECT_NOTES.md` (*"BuRes Tech Tree Overhaul & Early-Era Start"*). Keep the existing 6-field `BuRes` slider UI intact with the improvements below — do **not** replace it with a separate tech-tree matrix screen.

---

## 1. Locked-In Owner Decisions

1. **Hull Progression Model — "Treaty Fleet & Wartime Modernization" (Option A):**
   - Keep all 4 empires' iconic Day-1 starting fleets intact (`HMS Reliant`, `PNS Astra`, `SMS Mendelssohn`, `SCS Silesia` flagships).
   - Gate *new construction* into 4 Honorverse eras (see §3 below).
2. **Campaign Length Presets — Quick / Standard / Grand (Option A):**
   - Three presets rolled into the intro screen 4X match custom configuration panel (`scripts/ui/main_menu_overlay.gd:1230-1370`), defaulting to **Standard**.
3. **Randomize Wormhole Locations Toggle (New Owner Request):**
   - Add a button/toggle right in the same intro screen 4X match custom configuration panel so Manticore does not always start as the Wormhole Junction hub.
4. **BuRes Breakthrough Curve — "Lucky Early, Guaranteed On Time" (Option A):**
   - Small stochastic chance for an early breakthrough between `50–99%` RP threshold.
   - **100% deterministic breakthrough at `100%` RP** (no frustrating post-100% dry streaks).
5. **Immediate Bug Fixes — All Approved:**
   - Fix `scrap_prize_ship` writing to dead key `emp["credits"]` instead of `emp["treasury"]`.
   - Fix `buships_panel.gd` ignoring `requires_clac` (and all Era II/III locks) on the `Queue Hull` button.
   - Fix Day-1 pre-satisfied `VICTORY_HEGEMONY_BUDGET`.
   - Normalize all 10+ mismatched ship role labels across the 4 data/script sources (`astra` = **SD** with "Heavy Auxiliary SD" note; `conqueror` = **Heavy CL** consistently; rename Day-1 `apollo` cruiser display label to `"Apollo CL (Legacy)"`).
6. **Difficulty Presets — Approved:**
   - Add `Ensign` (relaxed AI), `Commodore` (default balanced), and `Admiral` (stronger AI R&D/build tempo) to the intro screen 4X setup panel.

---

## 2. Campaign Setup Options (Intro Screen + `StrategicState`)

### Intro Screen (`scripts/ui/main_menu_overlay.gd:1230-1370`)
Add three compact controls to the existing 4X campaign configuration block (visible for **both** Canonical and Randomized galaxies; no scrolling):
- **Campaign Scale:** `Quick` | `Standard` ★ | `Grand`
- **Difficulty:** `Ensign` | `Commodore` ★ | `Admiral`
- **Wormhole Hub:** toggle button `Randomize Wormholes: OFF / ON` (default `OFF`)

Pass all three through `_build_galaxy_opts()` (`main_menu_overlay.gd:1349-1354`):
```gdscript
"campaign_scale": campaign_scale,         # "quick" | "standard" | "grand"
"difficulty": campaign_difficulty,        # "ensign" | "commodore" | "admiral"
"randomize_wormholes": randomize_wh,      # bool (default false)
```

### Campaign Scale Preset Numbers

| Preset | Build Time Mult | BuRes RP Mult | Target Game Length | Est. Real Session | Hegemony Gross Target |
|---|---:|---:|---|---|---:|
| **Quick** (`"quick"`) | `0.55×` | `1.65×` | 3–4.5 yrs (`36–54` cycles) | ~1.5–2.5 hrs | `4,200 Cr/yr` (scale with starting gross) |
| **Standard** (`"standard"`) ★ | `0.75×` | `1.25×` | 6–8 yrs (`72–96` cycles) | ~3.5–5.5 hrs | `4,800 Cr/yr` |
| **Grand** (`"grand"`) | `1.00×` | `1.00×` | 10–14 yrs (`120–168` cycles) | ~8–14 hrs | `5,600 Cr/yr` |

*(Also scale `VICTORY_DOMINION_SYSTEMS` gently if needed on larger random maps.)*

### Difficulty Presets

| Preset | AI R&D Mult / Budget Floor | AI Build Cost / Tempo | Notes |
|---|---|---|---|
| **Ensign** (`"ensign"`) | `0.80×` RP, stays near `12–15%` | `0.90×` build speed | Relaxed onboarding |
| **Commodore** (`"commodore"`) ★ | `1.00×` RP, dynamic `15–22%` | `1.00×` build speed | Intended balanced baseline |
| **Admiral** (`"admiral"`) | `1.20×` RP, dynamic `18–26%` | `1.15×` build speed | Tough competitive pressure |

### Randomize Wormhole Locations (`scripts/strategic/strategic_state.gd:600,681-689,755,956-1008`)
- When `randomize_wormholes == true`:
  1. Clear `"wormhole_hub": false` on `"manticore"` (and any other system).
  2. Pick a random non-pirate-den system `hub_id` (using the campaign RNG/seed so seeds stay reproducible!) and set `systems[hub_id]["wormhole_hub"] = true`.
  3. **Canonical 30-system mode:** skip the hardcoded `wh_pairs` at lines `682-689`; generate `3–4` well-spaced (`>=185.0` units apart, `>=180.0` from hub, avoiding duplicate hyper-lane redundancy where possible) wormhole termini from `hub_id`, plus `1` secondary wormhole bridge between two non-hub distant systems (`>=260.0`).
  4. **Randomized galaxy mode:** replace the hardcoded `"manticore"` reference at lines `958-999` with `hub_id`.
- Persist `campaign_scale`, `difficulty`, and `randomize_wormholes` in `to_dict()` / `from_dict()` (`strategic_state.gd:2653+`) with safe defaults (`"standard"`, `"commodore"`, `false`) so existing saves load cleanly.

---

## 3. Era I–IV Hull Tier & Unlock Layout (*Standard* Scale)

| Era | Ship Classes (Normalized Display Role) | Unlock Gate (Single Source of Truth: `BuResSystem.hull_unlock_status`) | Target Unlock | Build + Shakedown (*Standard*) |
|---|---|---|---|---|
| **I — Treaty Fleet** *(Day 1)* | `basic_lac` (LAC Sqn), `pathfinder` (SC), `wayfarer_q` (AMC), `gryf` (FG), `falcon` / `bastogne` / `dolch` / `cheslav` (DD), `courageous` / `brilliance` / `nachtschatten` / `wroclaw` / `apollo` (*"Apollo CL (Legacy)"*), `telmach` / `crusader` / `prince_consort` / `emden` (CA), Custom `lac`/`dd`/`cl`/`ca` (conv.) | **None** (T1 Yard) | Day 1 | LAC `~1.9–2.5 mo` · SC `~4.9 mo` · FG/DD `~6.4–7.6 mo` · CL `~8.3–11.8 mo` · CA `~14.6–16.1 mo` (+`90d` shake) |
| **II-A — Modern Heavy Cruisers & BCs** | `conqueror` (Heavy CL), `jarmon` / `sword` / `star_knight` (BC), Custom `bc` (conv.) | **T2 Yard** + **Propulsion Lv 1** | ~Yr `0.7–1.4` | `~12–21 mo` (+`90d` shake) |
| **II-B — Fleet Wallers (BB & SD)** | `mars_b` / `silesia` / `reliant` / `mendelssohn` (BB), `astra` (SD — *"Heavy Auxiliary SD"*), Custom `bb`/`sd` (conv.) | **T2 Yard** + **Defenses Lv 1 + Logistics Lv 1** *(starting flagships stay intact!)* | ~Yr `1.3–2.2` | BB `~22–24.5 mo` · SD `~30 mo` (÷ `yard_mult`, +`90d` shake) |
| **III-A — Pod-Layer `(P)` Revolution** | `roland_ddp` (DD-P), `medusa_sdp` (SD-P), AI `(P)` designs, Custom `(P)` frames | **Missiles Lv 3** (+ T2 Yard for heavy) | ~Yr `2.5–3.8` | DD-P `~9 mo` · SD-P `~32 mo` (+`90d` shake) |
| **III-B — CLAC & Strike LACs** | `minotaur_clac` (CLAC), `shrike_lac` / `ferret_lac` / `katana_lac` (Adv. LACs), Custom `clac` & armed `lac` | **Propulsion Lv 3 + Logistics Lv 2** (+ T2 Yard for CLAC) | ~Yr `3.0–4.5` | Adv. LAC `~2.4 mo` · CLAC `~28 mo` (+`90d` shake) |
| **IV — Apollo FTL Doctrine** | `apollo_unlocked` tactical fire-control mod (fleet volley/pod bonus) | **Sensors Lv 4 + Missiles Lv 3** | ~Yr `5.0–6.5` | Instant doctrine benefit |

**Important:** Keep internal `class_id` keys unchanged for save-game compatibility. Only normalize role strings, display labels, and `BUILTIN_HULL_CLASS` lookups. Grandfather any already-built ships, saved custom designs, and in-progress keels during `from_dict()`.

---

## 4. Verified Bugs to Fix Immediately

1. **`scripts/strategic/buships_system.gd:1182`** — `scrap_prize_ship()` writes:
   `emp["credits"] = int(emp.get("credits", 0)) + cr_gain`
   Change `"credits"` → `"treasury"` (the key read by the rest of the economy).
2. **`scripts/strategic/ui/buships_panel.gd:442-451`** — `Queue Hull` only checks `yard_t >= req_t`, treasury, spares, and crew, ignoring `requires_clac` (and any new Era II/III locks). Update it to call `BuResType.hull_unlock_status()`, show an amber unlock badge (e.g. `[Era II · Needs Prop Lv 1]`, `[CLAC · Needs Prop 3 + Log 2]`, `[Pod · Needs Missiles 3]`), disable `Queue Hull` when locked, and show crew-shortfall / `"Mothball old hull to free X ratings"` hints.
3. **`scripts/strategic/conquest_system.gd:30,515,527,557`** — `VICTORY_HEGEMONY_BUDGET = 2800.0` is already exceeded on Turn 1 (`est_annual_gross = annual_budget + econ_cr * 12` gives Manticore `~2,831 Cr/yr` and Haven `~4,592 Cr/yr`). Raise and scale it with `campaign_scale` (`4,200 / 4,800 / 5,600`), updating **both** the victory check (`line 527`) and the Hegemony progress meter (`line 557`).
4. **Role-label normalization across 4 sources** (`data/ships.tsv`, `buships_system.gd` `SHIP_CATALOG`, `strategic_state.gd` `CLASS_LABELS`, `in_system_movement.gd` `BUILTIN_HULL_CLASS`):
   - `gryf`: `FG`
   - `cheslav`: `DD` (or `CL` — pick one consistently; Phase 1/2 favor `DD` or normalized light hull)
   - `conqueror`: **`Heavy CL`** (owner-approved)
   - `star_knight`, `sword`, `jarmon`: `BC`
   - `mars_b`, `silesia`, `reliant`, `mendelssohn`: `BB`
   - `astra`: **`SD`** (*"Heavy Auxiliary SD"* flavor note, owner-approved)
   - `liberator`: `Q-Ship` / `qship` (consistent with `wayfarer_q`)
   - `apollo`: display name `"Apollo CL (Legacy)"` so it never collides mentally with Era IV `"Apollo FTL Fire-Control"`.

---

## 5. BuRes Equity, Breakthrough Curve & AI Upgrades

- **`scripts/strategic/bures_system.gd`:**
  - Add a **flat base RP lab floor** + canon-accurate `rp_mult` (e.g. Manticore `1.45×`, Andermani `1.12×`, Haven `0.72×`, Silesia `0.85×`) so Haven no longer gets `1.91×`–`2.41×` free RP simply from having a bigger `annual_budget`.
  - Apply `campaign_scale` RP multiplier (`1.65× / 1.25× / 1.00×`).
  - **Guaranteed-at-100% curve:** `0%` below `50%` of threshold; ramping early-breakthrough chance between `50%` and `99%`; **100% guaranteed breakthrough at `ratio >= 1.0`**.
  - Add single-source-of-truth helpers: `era2_bc_unlocked(emp)`, `era2_bb_unlocked(emp)`, `hull_unlock_status(emp, spec)` (returning `{"unlocked": bool, "reason": String, "era": int}`).
  - Rename `apollo_unlocked` UI label/tooltip to `"Apollo FTL Fire-Control"`.
- **AI R&D (`bures_system.gd`):**
  - Replace static `15%` / frozen `FACTION_DOCTRINE_ALLOC` with a simple state machine scaled by `difficulty`:
    - *Peacetime / Behind in Era:* bump R&D `%` (`18–22%` Commodore; scaled on Ensign/Admiral) and weight the fields blocking the next locked hull era.
    - *Active War / Debt:* lower R&D to `10–12%` and focus cash on replacements & spares.
- **AI Shipbuilding (`scripts/strategic/buships_system.gd:943-1081`):**
  - Gate AI T2 yard upgrades (`line 1005`) so AI only upgrades when a T2 hull is unlocked (or treasury `> 3,000 Cr`).
  - When `ship_total >= cap_ships` (`line 980`) in peacetime at a shipyard and higher-era hulls are unlocked, let AI mothball or scrap obsolete Era I hulls so AI fleets don't freeze forever at 16–20 early ships.
  - Filter AI build candidates using `BuResType.hull_unlock_status()`.
- **Fleet AI (`scripts/strategic/empire_ai.gd:125,231,269`):**
  - Lower pirate-base storm threshold from `200.0` to `165.0` so Era I squadrons clear early pirate dens cleanly.
  - Raise rally merge cap from `16` (`line 231`) to `20` for light-hull / LAC squadrons.

---

## 6. Recommended Two-Build Split (Clean & Easy to Playtest)

### Build 236 — Foundations, Bug Fixes & 4X Match Setup *(Completed)*
1. Fix `scrap_prize_ship` (`emp["credits"]` → `emp["treasury"]`) in `scripts/strategic/buships_system.gd:1182`.
2. Fix `VICTORY_HEGEMONY_BUDGET` scaling in `scripts/strategic/conquest_system.gd:30,515,527,557` (both the win check and progress meter).
3. Normalize role labels across `data/ships.tsv`, `buships_system.gd`, `strategic_state.gd`, and `in_system_movement.gd` (including `astra`, `conqueror`, `Apollo CL (Legacy)`).
4. Add `campaign_scale`, `difficulty`, and `randomize_wormholes` fields + serialization (`to_dict()` / `from_dict()`) and randomized wormhole hub generation in `scripts/strategic/strategic_state.gd`.
5. Add **Campaign Scale**, **Difficulty**, and **Randomize Wormholes** controls to the intro screen 4X config panel in `scripts/ui/main_menu_overlay.gd:1230-1370`.
6. Fix `buships_panel.gd:442-451` so `requires_clac` (and existing gates) disable `Queue Hull` honestly.
7. Bump `BUILD_LABEL` → `"236"`, prepend `PROJECT_NOTES.md`, verify with Godot `--headless --check-only`.

### Build 237 — Era I–IV Hull Gating, BuRes Rebalance & AI Modernization *(Completed)*
1. Implement `BuResSystem` flat lab floor, faction `rp_mult`, `campaign_scale` RP mult, `"lucky early 50–99%, guaranteed at 100%"` breakthrough curve, and `hull_unlock_status()`.
2. Wire `era_tier` / `unlock_gate` into `SHIP_CATALOG`, add canonical `medusa_sdp` & `roland_ddp` blueprints (gated on `Missiles Lv 3`), apply `campaign_scale` build-time multiplier, and grandfather existing saves/designs.
3. Sync `ship_designer.gd` to `hull_unlock_status()` (keep legacy saved designs buildable/refittable when unlocked; never delete existing ships).
4. Add single no-scroll filter toggle strip (`Available | Era I | Era II | Era III | All`) above `cat_pager` in `scripts/strategic/ui/buships_panel.gd`, plus amber lock badges and crew-shortfall mothball tips.
5. Add dynamic AI R&D (`bures_system.gd`), T2 upgrade gating & obsolete-hull retirement (`buships_system.gd`), and pirate/rally threshold tweaks (`empire_ai.gd`).
6. Bump `BUILD_LABEL` → `"237"`, prepend `PROJECT_NOTES.md`, verify with Godot `--headless --check-only`.

---

## 7. Non-Negotiable Engineering Rules (`AGENTS.md`)

- **Strict GDScript typing:** No `:=` on untyped `Dictionary.get()`, bracket indexing, or `g.*`.
- **Tabs only, Unix LF (`\n`) only** in all `.gd` files.
- **No shadowing** built-in `Object`/`Node`/`Control` names or member variables; no self-referencing `class_name`.
- **Zero new top-level Bureaus** and **no-scroll UI** across strategic Bureaus (`CicPagedList`).
- **Pure `RefCounted`** simulation logic with JSON `to_dict()` / `from_dict()`.
- **Do NOT write new headless test scripts** (owner standing rule).
- **Avoid growing `scripts/playtest.gd`** (only bump `BUILD_LABEL`).
- Always verify modified `.gd` files for tabs/LF, run `/Applications/Godot.app/Contents/MacOS/Godot --headless --check-only` (if available), update `PROJECT_NOTES.md` top lines only (never load full file), and provide a plain-English **"What to Check in Godot"** list.

---

## 8. Validation Metrics & Reversal Signals (Manual Playtesting)

Track manually across a few Godot runs:
- **Time to first player-built capital ship** (target: **Yr 3.2–4.5 / ~60–110 min** on Standard).
- **Time to first Era III unlock** (`Pod` or `CLAC`) by faction (target: Manticore leads Haven by `6–12 mo`).
- **Match length** across Quick / Standard / Grand.
- **AI pressure / win rate** across `Ensign` / `Commodore` / `Admiral`.
- **Opening diversity** (Era I rush vs. R&D turtle vs. Q-ship/privateer).

Reversal triggers:
- `>50%` of Standard games finish before first Era III hull commissions → cut Era III thresholds `30%` or tighten Standard build speed to `0.60×`.
- Players ignore Era I builds completely in Year 1 → raise pirate/border pressure and Flashpoint payouts.
- Haven still reaches Era III ahead of Manticore in 2+ runs → increase Manticore `rp_mult` or lower Haven base R&D %.

---

## 9. Copy-Paste Handoff Prompt for Gemini

> Paste this directly into a fresh Gemini session pointing at `~/Documents/GitHub/honor-fleet-game`:

```text
Read AGENTS.md, GEMINI_HANDOFF.md, and docs/SHIP_PROGRESSION_IMPLEMENTATION_PLAN.md first (never load PROJECT_NOTES.md in full — only read/edit its top ~250 lines).

Note: Current base build is **Build 235** (`BUILD_LABEL := "235"`). The approved plan in docs/SHIP_PROGRESSION_IMPLEMENTATION_PLAN.md supersedes the older "BuRes Tech Tree Overhaul & Early-Era Start" backlog bullet in GEMINI_HANDOFF.md / PROJECT_NOTES.md — keep the existing 6-field BuRes slider UI intact rather than building a separate tech-tree matrix screen.

Implement **Build 236** first (and wait for my playtest go-ahead before Build 237) exactly as specified in docs/SHIP_PROGRESSION_IMPLEMENTATION_PLAN.md:
1. Fix scrap_prize_ship() in scripts/strategic/buships_system.gd:1182 (emp["credits"] -> emp["treasury"]).
2. Fix VICTORY_HEGEMONY_BUDGET in scripts/strategic/conquest_system.gd:30,515,527,557 (scaled by campaign_scale so neither Manticore nor Haven starts pre-qualified on Turn 1, updating both the win check and progress meter).
3. Normalize the mismatched ship role labels across data/ships.tsv, scripts/strategic/buships_system.gd (SHIP_CATALOG), scripts/strategic/strategic_state.gd (CLASS_LABELS), and scripts/strategic/in_system_movement.gd (BUILTIN_HULL_CLASS) — astra = SD ("Heavy Auxiliary SD"), conqueror = Heavy CL, apollo cruiser display name = "Apollo CL (Legacy)". Keep internal class_id keys unchanged for save compatibility.
4. Add campaign_scale ("quick"|"standard"|"grand"), difficulty ("ensign"|"commodore"|"admiral"), and randomize_wormholes (bool, default false) to StrategicState (serialized in to_dict/from_dict with safe defaults). Implement randomized wormhole hub generation for both Canonical and Randomized galaxies when randomize_wormholes is true so Manticore doesn't always start as the hub.
5. Add compact Campaign Scale, Difficulty, and Randomize Wormholes controls to the intro screen 4X campaign configuration panel in scripts/ui/main_menu_overlay.gd (around lines 1230-1370), visible in both Canonical and Randomized modes, zero scrolling.
6. Fix scripts/strategic/ui/buships_panel.gd:442-451 so Queue Hull checks requires_clac as well as yard tier/cost/crew and shows clear amber lock labels.

Read every exact local .gd file before editing it. Follow all AGENTS.md rules: strict GDScript typing (no unsafe :=), tabs-only indentation, Unix LF (\n), no shadowing, zero new top-level Bureaus, no-scroll UI, no new headless tests, and only bump BUILD_LABEL in scripts/playtest.gd ("235" -> "236"). Verify syntax with Godot --headless if available, check tabs/LF, update PROJECT_NOTES.md top lines (and note in backlog that Builds 236–237 supersede the old tech-tree matrix note), and give me a short plain-English "What to Check in Godot" list.
```
