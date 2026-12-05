# Headless tests

Run from the project folder with the Godot 4 binary:

    godot --headless --path . -s res://scripts/tests/headless_tests.gd

Exit code 0 means all checks passed. Failures print as "FAIL: ..." to the error output.

These tests cover logic that does not need the scene: missile endurance, flight-time estimates, exhausted-salvo impact, point-defense allocation, ECM/decoy resolution, escort PD eligibility, AI fire-time range re-checks, damage and core-hit doubling, weapon-tube destruction, seeded determinism of hit rolls, hit-grid validity, contact quality progression, and damage-state counts.

Not yet covered (these need the playtest scene or a refactor first): replay events and beam/UI resolution. Those are the next candidates once more combat code moves out of playtest.gd.
