# Headless tests

Run from the project folder with the Godot 4 binary:

    godot --headless --path . -s res://scripts/tests/headless_tests.gd

Exit code 0 means all checks passed. Failures print as "FAIL: ..." to the error output.

These tests cover logic that does not need the scene: missile endurance and flight-time estimates, damage and core-hit doubling, weapon-tube destruction, seeded determinism of hit rolls, hit-grid validity, contact quality progression, and damage-state counts.

Not yet covered (these need the playtest scene or a refactor first): point-defense allocation, AI fire-time range re-check, exhausted-salvo impact, and replay events. Those are the next candidates once the combat code moves out of playtest.gd.
