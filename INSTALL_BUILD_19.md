# Honor Fleet Build 19: Replay Combat Effects

Replace `scripts/playtest.gd`. Keep the existing `scripts/replay/cycle_event_log.gd`.

## Replay additions

Recorded events now recreate presentation effects while scrubbing or playing:

- cyan beam volleys;
- violet ECM interference rings;
- gold point-defense tracer bursts;
- cyan countermissile intercept lines;
- green ballistic missile activation pulses;
- orange missile-impact flashes and hull-damage labels.

The replay panel includes an event-details area showing up to three events within 0.6 seconds of the cursor, with human-readable descriptions.

These are generated only from sealed recorded events and do not call combat resolution or mutate authoritative state.

The bottom panel reservation is increased to 330 pixels for the event-details display.
