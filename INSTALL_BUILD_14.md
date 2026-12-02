# Honor Fleet Playtest Build 14

## Install

Replace both files:

- `scripts/playtest.gd`
- `scripts/damage_resolver.gd`

Keep the existing:

- `scripts/hit_location_grid.gd`
- `scripts/ship_damage_state.gd`

## Build 14 changes

### Countermissiles

- Failed CM launches no longer consume cooldown.
- `_launch_cm()` reports success/failure.
- Chanson marks a salvo answered only after a successful CM launch and may retry after cooldown.
- Planning reserves CM ammunition and rejects overlapping CM orders within the 2-second cycle.
- CM planning feedback shows percentage, ammunition cost, probable kills, unreserved ammunition, and selected-time readiness.

### Sensors and information control

- Undetected hostile salvos are hidden from drawing, clicking, the incoming list, and Select Next.
- Select Next sorts by distance to each salvo's actual target.

### Stable damage

- Missile weapon hits and beam weapon hits both destroy a specific stable tube ID.

### Combat visuals

- Vector ship silhouettes scale as the player zooms in.
- Missile salvos use oriented vector arrowhead models that grow with zoom.
- Beam volleys draw short-lived cyan beam animations.
- ECM draws expanding violet interference rings.
- Point defense draws short-lived gold defensive tracer bursts. Zoom in to inspect them.

### UI clarity

- Missile estimate is explicitly labeled a fresh-defense estimate.
- The armament panel states that beam arcs are display-only until mount mapping is implemented.
- The queue epsilon comment is corrected.
- Obsolete shared beam-timer variables were removed.

## Current limitations

The visual models are tactical vector placeholders, not final ship or missile art. PD tracers indicate a defensive burst around the ship; they do not yet track individual projectiles to individual missile models. Beam mount arcs are still not enforced.
