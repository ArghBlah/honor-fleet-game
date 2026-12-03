# UI overhaul plan

## Diagnosis of the current interface
- Roughly 40 lines of text appear in the ship panel, and most of it is numbers in sentences ("Launchers ready 14/14 next cycle 2.0 s").
- The bottom of the screen has four rows of controls plus two text estimates, so the planning interface competes with the map.
- The message log is always one click away and is the only place some state is visible.
- Colour is used inconsistently: friendly, hostile, and warning states are not shown with one shared palette.
- Tubes, magazines, and defences are each described in words. Nothing is shown as a shape or a bar.

## Principles
1. Selection drives the screen. One context card shows whatever was clicked most recently, so the player never has to read a long list.
2. Glanceable first, detail second. Show hull, magazine, tubes, and defences as meters and grids. Keep numbers in the meters, not in sentences.
3. One colour language. Friendly is blue, hostile is red, and warnings are amber. Every colour also has a shape or label, so it doesn't rely on colour alone.
4. Progressive disclosure. Show the common stats by default and put the rest behind a tab.
5. One primary action per phase. Planning, committing, and replay each get a single obvious button.
6. The timeline is visual. Early, Middle, and Late become a strip across the top, with each queued order drawn as a marker.

## Target layout
- Top-left: turn, mission time, and the timeline strip (Early, Middle, and Late bands with order markers).
- Top-right: the context card, with tabs for Ship, Tubes, Defence, and Magazine. Meters show hull, magazine, and launchers.
- Map: centre, unchanged.
- Bottom: a command bar with the sync toggle, salvo size, the Queue salvo and Countermissile buttons, and Commit. Advanced options (probe, ballistic, activation delay) sit in a collapsible drawer.
- Bottom-right: a log toggle. The log is closed by default and shows the last few lines as a single line.

## Components
- `scripts/ui/meter.gd`: a bar with a label, a value, and a colour rule. Used for hull, magazine, launchers, and defence.
- `scripts/ui/tube_grid.gd`: one cell per tube, showing ready, cooling, reserved (with the order number), or destroyed. Builds on the readout in `tube_status.gd`.
- `scripts/ui/context_card.gd`: the top-right card, built from meters and tube grids. Takes data from the existing `_info_text` and `_missile_info_text` builders.
- `scripts/ui/timeline_strip.gd`: the timing bands and order markers.
- `scripts/ui/command_bar.gd`: the bottom action row.

## Phases
- Phase 0 (done in this patch): the info panel follows the most recent click. Ship clicks no longer get stuck on a missile.
- Phase 1: the context card. Replace the ship text with meters and tube grids. Keep the same data, so the change is presentational only and easy to check against the old text.
- Phase 2: the command bar. Move the planning controls into one row and collapse the advanced options.
- Phase 3: the timeline strip, with markers for queued orders.
- Phase 4: the log and replay panel. Use the single-line log and the same colour language in replay.

## Risks
- `playtest.gd` builds all of the UI itself. Each phase should move one component out, so each change stays small and reviewable.
- Nothing here has been run in Godot yet. Each phase needs a playtest before the next one starts.

## Decisions (resolved)

### Screen size
- Target: 1920x1080 for the foreseeable future. The layout is authored and tested at this size only.
- Smaller (1280x800) and 16:10 displays (including the MacBook Air M3) are out of scope for now. Revisit only if that changes.
- Keep the 1920x1080 base and the existing stretch settings. No UI scale option is needed yet.

### Text view
- No text-only mode. Information is shown visually.
- Numbers appear wherever the player needs a quantity to decide. Example: the magazine is a segmented bar that is filled to match the stock, with the count beside it ("96 / 240"), because throw weight matters.

### Visual direction
- Traditional naval and professional: restrained, legible, functional rather than decorative.
- Vector-line graphics in the spirit of the Vectrex: thin luminous strokes on a dark ground.
- Modern finish: soft bloom or glow on lines, subtle reflective gradients on panels, and a faint glass sheen on the context card.
- Palette: deep navy-charcoal ground, bone-white primary text, phosphor cyan for friendly, amber for warnings, red-orange for hostile, muted grey for inactive or cooling.
- Each colour also carries a shape or label, so the meaning survives colour-blindness and dim screens.
- The Steam page text does not describe the visuals of Battlestar Galactica: Scattered Hopes, so use its screenshots or trailer as the reference for mood. I haven't assessed its art from the page.

### Implementation notes for the visual style
- Glow on lines can be done with a wide, low-alpha stroke drawn under the sharp stroke. This works on any renderer.
- Scene-wide bloom via the Environment glow setting is possible, but needs testing under the Compatibility renderer the project uses.
- Fonts should be open-licensed. Candidates: Share Tech Mono, Rajdhani, IBM Plex Sans Condensed (all under the SIL Open Font License). Use tabular numerals for all changing numbers so they don't jitter.
- Minimum legible text at 1920x1080: 18 px or larger for body text.

### Display notes
- Project already uses stretch mode canvas_items with a 1920x1080 base. Keep that setting.
- Anchor panels to edges and corners anyway. It costs little, and it protects the layout if a window is ever resized.
