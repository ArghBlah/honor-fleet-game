> **Historical Archive Note:** This file documents the original **Playtest Build 1** prototype. All listed simplifications (momentum/pivots, Early/Middle/Late salvos, firing arcs, 2d10 defenses, C6 damage tables, beams, crews, officers, sensors, stealth) have long since been implemented. See `README.md`, `GEMINI_HANDOFF.md`, and `docs/MASTER_ROADMAP.md` for current **Build 295** status.

# Playtest build 1

Opens straight into a one-on-one fight: your Falcon against an AI Chanson.

## What to copy into your project

- project.godot (replaces your current one; this sets the playtest as the start scene)
- scenes/playtest.tscn (new)
- scripts/playtest.gd (new)

Your existing data folders (data/rmn, data/rules) are used as they are. Keep main.tscn and fleet_browser.gd; they're harmless.

## How to play

1. Choose a heading and a thrust, then press Commit turn.
2. Both ships move, then fire at the end of movement.
3. The log shows what each salvo did. The fight ends when a hull reaches zero.

## Simplifications (on purpose, to get something playable today)

- Movement has no momentum or pivots. Each turn you set heading and thrust.
- Only Late salvos are fired. Early and Middle salvos come later.
- Every mount fires. There are no firing arcs yet.
- The 2d10- roll is replaced by a single d10 in the active defense step.
- Damage is a placeholder: each surviving missile removes hull boxes (missile size / 4, rounded up). The real damage tables (C6) come next.
- No beams, no crews, no officers, no sensors or stealth.

## If it doesn't run

Copy the red or yellow text from Godot's Output panel (the bottom of the editor) and send it to me.
