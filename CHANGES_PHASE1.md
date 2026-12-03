# Phase 1: ship context card

Replaces the ship text in the top-right panel with a visual card. Missile details stay as text for now (later phase).

## Added
- scripts/ui/meter.gd (ShipMeter): segmented or continuous bar with a label and a number beside it. Segments round up, so any stock left shows at least one lit segment.
- scripts/ui/tube_grid.gd (TubeGrid): one cell per launcher or PD box, coloured by state (ready, cooling with a draining fill, reserved with its order number, destroyed with a cross).
- scripts/ui/ship_card.gd (ShipCard): hull meter, missile magazine (24 segments, "n / max"), countermissile magazine (16 segments), launcher grid, PD grid, and ECM and CM lamps.
- playtest.gd: _ship_card_data() builds a plain snapshot, so the card never reads live state.
- Ship dictionaries now carry cm_magazine_max, so the countermissile meter has a true maximum.
- Tests: fill-count checks for the segmented meter.

## Changed
- Selecting a ship shows the card. Selecting a salvo shows the missile text, as before.
- The ship text builder (_info_text) is no longer called. It is kept for reference and can be deleted once the card is verified in play.

## Not yet verified
Nothing has been run in Godot. Check in play: the card appears on ship selection, the magazine segments match the number, the tube grid shows cooldown and reserved orders, and clicks outside the card still reach the map.
