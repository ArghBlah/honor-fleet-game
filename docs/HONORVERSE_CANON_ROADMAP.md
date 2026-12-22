# Honorverse Canon Integration Roadmap (*Honor of the Fleet*)

*Source Reference: `docs/HONORVERSE_LORE_BIBLE.md` (extracted from 16 Honorverse ebooks in `docs/Honor_Harrington_ePub/`).*  
*Design Principle: Modular phases (`C1`–`C6`) designed to slot cleanly into any existing build sequence without violating GDScript 4.8 rules, zero-new-top-level-Bureau UI constraints, or the locked portrait pipeline.*

---

## Phase C1 — Canon 4X Galaxy, Orrery & Ship Naming Foundation
**Scope:** High-impact, low-risk data expansion in `scripts/strategic/strategic_state.gd` and `scripts/strategic/system_orrery_data.gd`.
- **Canon `SHIP_NAMES` Expansion:** Expand faction ship name pools using verified book registries (`HMS`, `PNS`/`RHNS`, `GNS`, `SMS`, `SLNS`, `ENS`, `SCS`, and Pirate raiders) so fleets stop recycling generic names early in a campaign.
- **Canon `RANDOM_FRONTIER_NAMES` Overhaul:** Replace non-canon historical Earth battle names (`Trafalgar`, `Jutland`, `Midway`, `Leyte`, etc.) with 50+ verified Honorverse star systems (`Cerberus`, `Adler`, `Gaston`, `Hera`, `Fordyce`, `Chantilly`, `Augusta`, `Meyers`, `Solon`, `Monica`, `Rembrandt`, `Tequila`, `Zoraster`, `Melchor`, `Maslow`, `Ranier`, `Dolist`, `Walther`, `Congo`, `Mesa`, `Beowulf`, etc.).
- **Manticore Binary & Wormhole Junction Fidelity:** Enrich system orrery metadata for key canon hubs (Manticore-A/B with Manticore/Hephaestus, Sphinx/Vulcan, Gryphon/Weyland, Unicorn Belt; Basilisk/Medusa; Trevor's Star/San Martin; Yeltsin/Grayson; Lynx/Talbott) and optionally support all 7 canonical Junction termini in large/expanded galaxy presets.

## Phase C2 — Canon Uniform & Character Portrait Pipeline
**Scope:** Asset production & deterministic `portrait_id` wiring (`assets/portraits/<faction>/`) following the locked Keith Parkinson chiaroscuro oil-on-linen `4:5` style anchor and 3-layer Godot mapping.
- **Wave C2-A — Remaining Faction, Polity, Pirate & Civilian Templates:** Generate remaining uniform-accurate generic/tier portraits using the canon uniform bible (RMN/RMMC, Haven PN green-and-gray / StateSec black-and-red, Grayson blue-on-blue, Andermani gray/crimson, Silesian variable/patchwork, Solarian gilded blue/white, Pirate combat skinsuits, Domestic Nobility/Parliament/Merchants).
- **Wave C2-B — Named Canon Character Portraits:** Generate pinned portraits for iconic Honorverse characters matching their verbatim book descriptions:
  - *RMN / Manticore:* Honor Harrington (standard + `_scarred.webp` Flashpoint variant), Hamish Alexander (White Haven), Michelle Henke, Alistair McKeon, Mark Sarnow, Aivars Terekhov, Abigail Hearns, Queen Elizabeth III, Klaus Hauptman, Baron High Ridge.
  - *Haven (PN / RHN / StateSec):* Thomas Theisman, Lester Tourville (mustache + cigar), Javier Giscard, Eloise Pritchart (dark skin, platinum hair), Oscar Saint-Just (StateSec black & red), Cordelia Ransom, Shannon Foraker.
  - *Allies, Rivals & Pirates:* Protector Benjamin Mayhew, High Admiral Wesley Matthews, Alfredo Yu, Grand Duke Chien-lu Anderman, Admiral Sandra Crandall, Admiral Josef Byng, Andre Warnecke, Anton Zilwicki, Victor Cachat, Albrecht Detweiler.

## Phase C3 — Canon Officers, Leaders & Rivalries in 4X + SITS
**Scope:** Wire canon characters and their pinned `portrait_id`s into `BuPersSystem`, `SpotlightChronicle`, `HighCommand`, `DomesticFactions`, `MinorPolities`, and `PirateOps`.
- **Canon Rare Officers & Admirals:** Add canon COs and Admirals to faction rare-officer / Spotlight pools with book-faithful Standing Order doctrine affinities (e.g., Honor Harrington -> `Hunter-Killer` / `Wall & PD`; Lester Tourville -> `Raider & Recon`; Thomas Theisman -> `Standard Doctrine`; Aivars Terekhov -> `Hunter-Killer`), short canon bios, and preferred flagship names.
- **Canon Political & Polity Leadership:** Pin canon leaders to First Space Lord candidates (White Haven, Janacek, Caparelli, Theisman), Domestic Bloc representatives (Klaus Hauptman for Merchants, High Ridge for Parliament/Nobility), Minor Polity leaders (Protector Benjamin for Grayson, Queen Berry / Zilwicki for Torch), and Pirate Nemeses (Andre Warnecke).
- **Canon Rivalry & Flashpoint Hooks:** Add book-inspired rivalry tags and Flashpoint events (e.g., Honor vs. Tourville, Q-Ship hunt for Warnecke, POW capture/exchange with Warner Caslet or StateSec).

## Phase C4 — Iconic Honorverse Battle Scenarios (`scenario_data.gd`)
**Scope:** Expand SITS Quick Scenarios with 10 playable historical recreations in two waves, each featuring canon ship names, commanders, and distinct tactical puzzles.
- **Wave C4-A (Early/Mid-War & Skirmish Classics):**
  1. *First Battle of Basilisk* (`HMS Fearless` vs. `PNS Sirius` Q-ship knife-fight)
  2. *First Battle of Yeltsin* (`HMS Fearless` CA + escorts + GSN defending Grayson stations vs. `Thunder of God`)
  3. *Battle of Hancock Station* (Sarnow's battlecruiser ambush & sensor feint)
  4. *The Silesian Q-Ship Trap* (`HMAMC Wayfarer` disguised merchantman vs. Warnecke's raiders)
  5. *Battle of Monica* (`HMS Hexapuma` + light squadron defeating heavier ex-SLN battlecruisers)
- **Wave C4-B (Fleet & Late-War Blockbusters):**
  6. *Fourth Battle of Yeltsin* (Grayson/RMN Wall + orbital forts vs. massive Havenite assault)
  7. *Breakout from Cerberus* (fighting withdrawal in a captured/damaged hull past StateSec pickets)
  8. *Battle of Sidemore* (outnumbered delaying action covering station evacuation)
  9. *Battle of Spindle* (MDM + Ghost Rider long-range showcase vs. SLN Admiral Crandall)
  10. *First Battle of Manticore* (grand multi-squadron Wall-of-Battle climax with SD(P)s & CLACs)

## Phase C5 — Canon Tech Milestones & Faction Flavor Mechanics
**Scope:** Deepen `BuRes`, `Politics`, `Diplomacy`, and `DomesticFactions` with asymmetric Honorverse flavor (zero new top-level Bureaus—integrated into existing tabs/cards).
- **Canon BuRes Tech Naming & Lore:** Anchor key R&D breakthroughs to book milestones (Grayson High-G Compensators, Ghost Rider Recon Drones, Keyhole/Apollo FTL Fire Control, Multi-Drive Missiles, Podnoughts, CLACs, Bow Walls).
- **Asymmetric Faction Flavor:**
  - *Manticore:* Parliamentary budget fights (war footing vs. High Ridge austerity) & rare **Treecat Adoption** officer perk (+ambush/surprise defense).
  - *Haven:* **StateSec Commissars** (suppresses domestic unrest/mutiny at the cost of tactical initiative and risk of officer defection like Alfredo Yu).
  - *Grayson:* **Steadholder Patronage & Lend-Lease** (allied GSN squadrons + compensator tech sharing).
  - *Silesia:* **Privateer Letters of Marque & Anti-Piracy Bounties** (Q-ship hunter contracts in Breslau/Sidemore).

## Phase C6 — Historical 4X Campaign Start Bookmarks
**Scope:** Optional era presets on the New Campaign screen (`strategic_state.gd`) altering start year, borders, starting fleets, tech tiers, and diplomatic state:
1. **1900 PD — The Basilisk Crisis** (Cold war, small fleets, heavy Silesian piracy, pre-pod tech)
2. **1905 PD — First Havenite War** *(Current Default)* (Full buildup, Grayson alliance race, PRH expansion)
3. **1919 PD — Operation Thunderbolt** (Renewed Manticore–Republic of Haven war, Podnoughts/CLACs/MDMs active)
4. **1921 PD — The Solarian Crisis** (Talbott Cluster flashpoint, SLN Frontier Fleet crisis, Mesan shadow-ops)

---

## Recommended Integration Order with Gameplay Builds
- **Immediate Quick Win (1 small build):** **Phase C1** (zero gameplay-risk canon immersion boost across galaxy + ship names).
- **Parallel Art Track (offline/between code builds):** **Phase C2** (generate portrait batches using `docs/HONORVERSE_LORE_BIBLE.md` and drop into `assets/portraits/`).
- **Interleaved Feature Builds:** Slot **C3** (canon characters/rivalries), **C4-A / C4-B** (battle scenarios, 2–3 scenarios per build), **C5** (faction flavor & tech lore), and **C6** (campaign bookmarks) between core SITS/4X mechanical builds.
