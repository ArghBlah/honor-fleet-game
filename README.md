# Honor Fleet Campaign

A personal 2D turn-based naval campaign set in the Honorverse, built with Godot 4.

## Running it

1. Open Godot 4.7 and choose Import.
2. Select the project.godot file in this folder.
3. Press F5 (Run). The first run may take a moment while Godot creates its cache.

## Folder layout

- project.godot: project settings. Edit through Godot, not by hand.
- scenes/: scene files (.tscn). main.tscn is the starting scene.
- scripts/: game code (.gd).
- data/: game data as tab-separated files. Edit these in Numbers or Excel, then rerun.

## Data files

- ships.tsv: one row per ship class, transcribed from the summary tables in Jayne's Fighting Ships of the Galaxy (Ship Book 1 and Ship Book 2, 1905 PD). Blank cells are values not printed in the books or classified.

## Status

Phase 0 (data and rules transcription). The fleet browser only reads and displays the data. Combat and movement start in Phase 2.
