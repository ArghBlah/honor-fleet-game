# Control groups: plan

## Goal
RTS-style command groups. Select friendly ships, assign them to a number, and recall the group by pressing that number. Groups persist for the whole campaign until changed.

## Proposed controls
- Select: left-click a ship (already works). Left-drag on empty map draws a box and selects every friendly ship inside it.
- Add to selection: Shift+click or Ctrl/Cmd+click (already works for the ship group), and Shift+drag for box add.
- Assign: Ctrl+1 to Ctrl+9 (Cmd+1 to Cmd+9 on Mac) stores the current selection as that group. Assigning replaces the old group.
- Recall: 1 to 9 selects the group. Pressing the same number twice moves the camera to the group, as in most RTS games.
- Clear: Ctrl+0 clears the group, or Ctrl+number on an empty selection clears it.

## Interaction with existing features
- The throttle and the synchronized launch both use the ctrl-click launch group today. A control group would become the one place those groups come from, so choosing a group sets both the throttle and the launch group. This needs a decision (see below).
- Destroyed ships stay in their group, greyed out, so you can see what you lost, and they drop out of the selection.

## Visual
- The command bar shows nine small chips, numbered 1 to 9. Filled chips have a group, the active group is highlighted, and each chip shows its member count.
- The ship card shows a group badge, such as "G2", when the ship belongs to a group.

## Implementation steps
1. Store groups as a dictionary from number to an array of ship keys in playtest.gd. Clear them on a new game, and do not save them in replay data.
2. Handle number keys in `_input`, with Ctrl/Cmd for assign and plain for recall.
3. Add box select in `_gui_input`: track a drag start, draw a rectangle, and select on release.
4. Build the chip row in the command bar.
5. Move the throttle and launch groups onto the active control group, once the decision below is made.
6. Add headless tests for group assignment and for removing destroyed ships.

## Decisions needed
- Should a control group replace the ctrl-click launch group entirely, or should the two stay separate?
- Should box select include the AI ship when it is detected? My suggestion is no, since groups are for friendly command.
- Should a group be kept between turns and campaign fights, or cleared at the start of each battle?

## Status: complete

Decisions recorded:
1. Control groups replace the ctrl-click launch group. A group drives the throttle and the synchronized launch, as the launch group did.
2. Box select never includes the AI ship.
3. Groups last the whole battle, and a new game clears them.

Controls as built:
- Left-drag on empty ground selects every friendly ship inside the box. Shift-drag adds to the current selection.
- Plain click selects one ship. Ctrl/Cmd-click adds or removes a ship from the selection.
- Ctrl/Cmd+1 to 9 assigns the selection to a group. Plain 1 to 9 selects the group.
- Double-tap 1 to 9 focuses the camera on the group (`_recall_group` -> `_focus_on_group` in `scripts/playtest.gd`).
- Alt+1 to 9 (Option on Mac), or right-clicking a chip, clears a group.
- Destroyed ships stay in a group, so the chip shows how many are alive, for example "3 (2/3)". They are skipped when the group is selected.
- Group badges display on the ship card (`_group_badge` in `scripts/ui/ship_card_ops.gd`).
- Saved formation layouts (`group_formation_layouts`, Build 200) persist per control group across recalls.
