# Revisit notes

## Revisit: run the headless tests (deferred)
Run on a machine with the Godot 4 console executable:

    "C:\Path\To\Godot_v4.7-stable_win64_console.exe" --headless --path . -s res://scripts/tests/headless_tests.gd

Expected last line: "Headless tests: N passed, 0 failed."
If it fails to compile, the bug may be in headless_tests.gd rather than the game.

## Revisit: verify patch 1 in the game
Patch 1 changes (PD allocation, AI fire-time ballistic check, exhausted-salvo impact, replay events, log throttling) are untested in Godot. Use the checks in CHANGES_PATCH_1.md.
