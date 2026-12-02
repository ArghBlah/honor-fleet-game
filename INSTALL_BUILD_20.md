# Honor Fleet Build 20: Missile Endurance and Status

## Install

1. Replace `scripts/playtest.gd`.
2. Create `scripts/combat/` if needed.
3. Copy `missile_controller.gd` to `scripts/combat/missile_controller.gd`.
4. Keep the current replay and damage support scripts.

## Powered endurance

This prototype uses an explicit HOUSE formula until authoritative values are supplied:

`powered seconds = 20 + missile size x 2.5`

A size-4 missile therefore has 30 powered seconds and approximately 180 distance units of powered travel at drive speed 6. Ballistic coasting consumes no powered endurance.

When endurance reaches zero, the salvo records a `missile_drive_exhausted` event, shuts down guidance, and continues at inherited ballistic drift. It does not reactivate.

## Missile status

Click a salvo to see powered/coasting/exhausted state, target, count, size, MQL, range, speed, endurance remaining, powered range, estimated powered time required, reachability, activation time, launch time, and inherited drift.

Replay snapshots store endurance and drive-out state and label salvos with `PWR`, `A@`, or `EXHAUSTED`.
