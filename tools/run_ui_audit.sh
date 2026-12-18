#!/usr/bin/env bash
set -euo pipefail

# Runs Honor of the Fleet's automated UI/UX screenshot & bounds audit at 1280x720 and 1920x1080.
# Outputs PNG screenshots and JSON reports into tools/ui_audit_out/ (gitignored).

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"

if [[ ! -x "$GODOT_BIN" ]]; then
	echo "ERROR: Godot binary not found at $GODOT_BIN"
	echo "Set GODOT_BIN=/path/to/Godot and re-run."
	exit 1
fi

mkdir -p "$REPO_DIR/tools/ui_audit_out"

for RES in 1280x720 1920x1080; do
	echo "==> Auditing UI at $RES ..."
	"$GODOT_BIN" --path "$REPO_DIR" --windowed --resolution "$RES" --script res://tools/ui_audit.gd -- --res "$RES"
done

echo ""
echo "Audit complete! Screenshots & JSON reports saved to:"
echo "  $REPO_DIR/tools/ui_audit_out/"
