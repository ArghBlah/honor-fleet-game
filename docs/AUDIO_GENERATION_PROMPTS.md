# Honor of the Fleet — Audio Generation Prompt Bible (Suno & Lyria)

Ready-to-paste prompts and exact file targets for replacing the Build 417–418 scores, stingers, vertical battle suites, and combat SFX.

## Global Technical & Mastering Specs
- **Music (4X Themes & Battle Suites):** Instrumental only (`no vocals`, except optional wordless choir on Climax stems). Master to **`-16.0 LUFS / -1.5 dBTP`**, `44.1 kHz` stereo Vorbis **`.ogg`** (run `python3 tools/prepare_music.py` or `ffmpeg -af loudnorm`).
- **Stingers & Bridge:** Instrumental only, **`-16.0 LUFS / -1.5 dBTP`**, `44.1 kHz` stereo **`.mp3`**.
- **Combat SFX:** `44.1 kHz` 16-bit mono **`.wav`**, 3 acoustic variants per cue (`<name>_01.wav`..`_03.wav`), peak `-1.5 dBFS`, zero leading silence.
- **Vertical-Stem Battle Suites (`AudioStreamSynchronized`):** All 3 stems (`stalk.ogg`, `engaged.ogg`, `climax.ogg`) in a suite **must share exact BPM, key, and identical duration** to stay beat-locked. In Suno/Lyria, generate the full **Climax** track first at the locked BPM/key, then use stem separation (Suno Stems / `htdemucs_6s`) to export additive `stalk` (bass/pad/pulse), `engaged` (+percussion/ostinato strings), and `climax` (full mix).

---

### Suite B: `assets/music/suites/hyper_ambush/` — **E Minor · 124 BPM · 4/4**
- **`stalk.ogg`** *(base layer)*: `Instrumental stealth sci-fi ambush loop, 124 BPM, E minor, taut ticking hi-hat pulse, deep analog bass drone, eerie glass harmonics, quiet submarine-style tension, no vocals.`
- **`engaged.ogg`** *(adds rhythm/strings)*: `Instrumental fast tactical sci-fi skirmish, 124 BPM, E minor, relentless 16th-note string spiccato, punchy hybrid percussion, sharp French horn stabs, sudden ambush tempo, no vocals.`
- **`climax.ogg`** *(full ambush mix)*: `Instrumental high-intensity orchestral sci-fi battle, 124 BPM, E minor, roaring trombones and horns, blistering string runs, thunderous war percussion, chaotic close-range space duel, no vocals.`

### Suite C: `assets/music/suites/manticore_defense/` — **G Minor · 118 BPM · 4/4**
- **`stalk.ogg`** *(base layer)*: `Instrumental solemn naval standoff loop, 118 BPM, G minor, low brass pedal tones, steady heartbeat bass drum, tense sustained violas, calm before the storm, no vocals.`
- **`engaged.ogg`** *(adds rhythm/strings)*: `Instrumental heroic defensive naval battle, 118 BPM, G minor, resolute marching snare, urgent rhythmic string ostinato, noble mid-brass countermelody, holding the line, no vocals.`
- **`climax.ogg`** *(full defense mix)*: `Instrumental defiant orchestral space battle climax, 118 BPM, G minor, heroic soaring horns over crashing brass chords, relentless timpani rolls, sweeping strings, desperate last stand, no vocals.`

---

## 3. 4X Event Stingers & Battle Transition Bridge (`assets/audio/stingers/`)

Target length: **3.5–5.0s** for 4X stingers, **1.0–1.4s** for `battle_bridge.mp3`. Clean decay tail, no abrupt cutoff.

| File | Length | Suno / Lyria Prompt |
|---|---|---|
| `assets/audio/stingers/war_declared.mp3` | ~4.2s | `Short 4-second orchestral stinger, ominous low brass chord blast, heavy timpani roll and gong strike, grim war declaration, dark minor resolution, no vocals.` |
| `assets/audio/stingers/peace_treaty.mp3` | ~4.4s | `Short 4-second orchestral stinger, warm French horns and lush strings resolving to a noble major chord, dignified naval armistice, gentle chime tail, no vocals.` |
| `assets/audio/stingers/tech_breakthrough.mp3` | ~4.0s | `Short 4-second orchestral sci-fi discovery stinger, ascending crystalline harp and celesta arpeggio into bright brass and strings, scientific breakthrough, no vocals.` |
| `assets/audio/stingers/capital_commissioned.mp3` | ~4.5s | `Short 4-second royal naval commissioning fanfare, triumphant crisp trumpets, noble horns, snare drum roll, ceremonial shipyard launch, no vocals.` |
| `assets/audio/stingers/system_captured_lost.mp3` | ~4.2s | `Short 4-second dramatic orchestral brass and timpani cadence, weighty minor-to-open-fifth shift, strategic star system changing hands, solemn naval tone, no vocals.` |
| `assets/audio/stingers/battle_bridge.mp3` | ~1.2s | `Ultra-short 1-second orchestral transition hit, tight timpani crescendo into a sharp low brass swell and cymbal wash, combat phase escalation bridge, no vocals.` |

---

## 4. Combat & Tactical SFX (`assets/audio/sfx/<name>_01..03.wav`)

Generate 3 slight pitch/transient variations per cue (`01`, `02`, `03`), mono `44.1 kHz` WAV.

### Weapons & Ordnance
| Cue Prefix | Length | Prompt |
|---|---|---|
| `beam_graser` | 0.7–1.0s | `Heavy sci-fi capital warship graser beam firing, deep sub-bass discharge snap, searing high-energy gamma-ray lance hum, metallic hull resonance.` |
| `beam_laser` | 0.4–0.6s | `Crisp naval sci-fi ship laser cannon shot, sharp focused optical crack, tight high-tech capacitor whine, clean decay.` |
| `missile_launch` | 0.6–0.9s | `Sci-fi warship missile tube launch, pneumatic breech thump, pressurized impeller ignition whoosh, sharp metallic rail release.` |
| `missile_ripple` | 0.9–1.3s | `Rapid multi-tube sci-fi missile salvo ripple launch, staggered crisp impeller ignitions, tight mechanical firing cadence.` |
| `cm_launch` | 0.3–0.5s | `Fast naval countermissile launch pop, punchy compact booster snap, tight defensive tube burst.` |
| `cm_intercept` | 0.3–0.5s | `Mid-space countermissile intercept detonation, crisp snappy micro-blast, sharp metallic shrapnel crack, zero long reverb.` |
| `pd_chatter` | 0.4–0.7s | `Rapid point-defense laser cluster burst, fast staccato high-frequency optical zaps, restrained naval CIWS cadence.` |
| `pod_roll` | 0.5–0.8s | `Heavy mechanical missile pod ejection from warship bay, hollow bulkhead clunk, hydraulic latch release, low metallic slide.` |
| `pod_ignite` | 0.8–1.2s | `Multiple drifting space missile pods igniting simultaneously, deep harmonic impeller roar, synchronized thruster burst.` |
| `lac_launch` | 0.7–1.0s | `Carrier bay launching fast light attack craft squadron, pressurized bay depressurization whoosh, crisp twin-impeller whine.` |

### Impacts, Damage & Destruction
| Cue Prefix | Length | Prompt |
|---|---|---|
| `sidewall_hit` | 0.4–0.7s | `Energy weapon deflecting off gravitic ship sidewall shield, resonant bass-heavy harmonic shimmer, crackling plasma ricochet.` |
| `hull_impact` | 0.5–0.8s | `Heavy ordnance breaching warship armor plating, visceral metallic crunch, deep interior bulkhead thud, brief debris rattle.` |
| `cookoff` | 0.7–1.1s | `Secondary warship magazine cook-off explosion, muffled internal hull boom, tearing steel creak, crackling fire burst.` |
| `ship_breakup` | 1.2–1.8s | `Massive warship hull snapping apart in space, groaning stressed titanium bulkheads, heavy structural shear, low sub-bass rumble.` |
| `ship_explode` | 1.4–2.0s | `Warship catastrophic reactor breach explosion, blinding fusion flash crack, deep chest-thumping shockwave, metallic debris tail.` |
| `ship_explode_capital` | 2.2–3.2s | `Colossal superdreadnought reactor detonation, staggered containment collapse, seismic sub-bass boom, massive tearing hull roar.` |

### Sensors, EW & Maneuvering
| Cue Prefix | Length | Prompt |
|---|---|---|
| `sensor_ping` | 0.5–0.8s | `Sci-fi active gravitic sensor sonar ping, clean resonant crystalline radar sweep tone, subtle electronic echo.` |
| `ecm_hum` | 0.6–0.9s | `Active electronic warfare jammer activation, dense modulated static carrier hum, crackling electromagnetic interference.` |
| `ew_burst` | 0.5–0.8s | `EMP and chaff jammer warhead burst, sharp electric arc snap, fizzling broadband radio static wash.` |
| `wedge_roll` | 0.6–1.0s | `Capital warship rolling gravitic impeller wedge, deep hydraulic-like gravity hum sweep, resonant low-mid pitch shift.` |
| `qship_unmask` | 0.8–1.2s | `Disguised Q-ship blowing false hull panels open, sharp explosive bolts, heavy armored gun-port clank, rising weapon power-up.` |
| `missile_disarm` | 0.3–0.5s | `Remote missile warhead stand-down chirp, clean descending electronic power-down tone, crisp digital confirmation.` |

### CIC Comms, Alerts & Tactical UI
| Cue Prefix | Length | Prompt |
|---|---|---|
| `comms_chirp` | 0.2–0.3s | `Subtle naval CIC bridge intercom chirp, clean two-tone military tactical beep, crisp and restrained.` |
| `comms_order` | 0.2–0.4s | `Naval bridge order acknowledged tone, firm mid-pitch digital confirmation chime, authoritative CIC console sound.` |
| `comms_combat` | 0.3–0.5s | `Urgent tactical CIC combat update ping, sharp double electronic pulse, heightened bridge alert tone.` |
| `comms_warning` | 0.4–0.7s | `Naval bridge caution alert tone, tense amber-level dual-tone warning beep, clear non-piercing CIC alarm.` |
| `comms_critical` | 0.6–0.9s | `Critical warship damage bridge alarm, urgent low-high naval klaxon double-pulse, intense red-alert tone.` |
| `contact_alert` | 0.4–0.6s | `New hostile radar contact detected, crisp submarine-style double sonar blip, sharp naval CIC telemetry ping.` |
| `incoming_alarm` | 0.6–0.9s | `Incoming missile vampire alarm on warship bridge, urgent pulsing dual-tone naval warning klaxon, tense tactical cadence.` |
| `flag_signal` | 0.5–0.8s | `Fleet flagship command signal broadcast, resonant authoritative brass-like electronic chime, clear fleetwide tone.` |
| `surrender_chime` | 0.8–1.2s | `Dignified naval ship surrender chime, solemn descending three-note bell-like CIC tone, restrained maritime cadence.` |
| `ui_click` | 0.08–0.15s | `Tactile military console switch click, crisp muted mechanical micro-tick, clean dry naval UI sound.` |
| `ui_commit` | 0.25–0.45s | `Tactical turn commit confirmation, solid heavy console relay clunk with subtle rising confirmation tone.` |
