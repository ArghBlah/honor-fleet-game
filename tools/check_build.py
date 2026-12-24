#!/usr/bin/env python3
"""Honor of the Fleet — Automated Build Gatekeeper.

Checks:
  1. Build number sync across scripts/playtest.gd, STATUS.md, and PROJECT_NOTES.md.
  2. Unix LF line endings and tabs-only indentation on modified .gd/.gdshader files (or --all).
  3. Zero forbidden cache/generated/private files staged in git.
  4. Godot 4.8 --headless --check-only on modified .gd files (unless --skip-godot).

Usage:
  python3 tools/check_build.py
  python3 tools/check_build.py --skip-godot
  python3 tools/check_build.py --all
"""

import argparse
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

FORBIDDEN_EXACT = {
    "data/rmn/daedalus_pilot.json",
}
FORBIDDEN_PREFIXES = (
    ".godot/",
    "docs/Honor_Harrington_ePub/",
    "tools/ui_audit_out/",
)
FORBIDDEN_SUFFIXES = (
    ".import",
    ".uid",
    ".translation",
    ".DS_Store",
)


def run_git(args: list[str]) -> str:
    res = subprocess.run(
        ["git", *args],
        cwd=ROOT,
        capture_output=True,
        text=True,
        check=False,
    )
    if res.returncode != 0:
        raise RuntimeError(f"git {' '.join(args)} failed: {res.stderr.strip()}")
    return res.stdout


def extract_build(path: Path, pattern: str, max_lines: int | None = None) -> str | None:
    if not path.exists():
        return None
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    if max_lines is not None:
        lines = lines[:max_lines]
    text = "\n".join(lines)
    m = re.search(pattern, text)
    return m.group(1) if m else None


def check_build_sync() -> list[str]:
    errors: list[str] = []
    b_code = extract_build(ROOT / "scripts/playtest.gd", r'const\s+BUILD_LABEL\s*:=\s*"(\d+)"')
    b_status = extract_build(ROOT / "STATUS.md", r"\*\*Live Build:\*\*\s*(\d+)", max_lines=20)
    b_notes = extract_build(ROOT / "PROJECT_NOTES.md", r"Latest build:\s*(\d+)", max_lines=30)

    print(f"[1/4] Build Sync: playtest.gd={b_code} | STATUS.md={b_status} | PROJECT_NOTES.md={b_notes}")
    if b_code is None:
        errors.append("Could not find BUILD_LABEL in scripts/playtest.gd.")
    if b_status is None:
        errors.append("Could not find '**Live Build:** <N>' in top 20 lines of STATUS.md.")
    if b_notes is None:
        errors.append("Could not find 'Latest build: <N>' in top 30 lines of PROJECT_NOTES.md.")
    if b_code and b_status and b_notes and not (b_code == b_status == b_notes):
        errors.append(
            f"Build number mismatch! playtest.gd={b_code}, STATUS.md={b_status}, "
            f"PROJECT_NOTES.md={b_notes}. Sync all three before committing."
        )
    return errors


def list_changed_files() -> list[str]:
    out = run_git(["status", "--porcelain", "-uall"])
    paths: list[str] = []
    for line in out.splitlines():
        if len(line) < 4:
            continue
        status = line[:2]
        if "D" in status:
            continue
        rel = line[3:].strip()
        if " -> " in rel:
            rel = rel.split(" -> ", 1)[1].strip()
        rel = rel.strip('"')
        paths.append(rel)
    return paths


def check_hygiene(check_all: bool) -> tuple[list[str], list[str]]:
    errors: list[str] = []
    gd_targets: list[str] = []
    if check_all:
        candidates = []
        for ext in ("*.gd", "*.gdshader"):
            candidates.extend(
                str(p.relative_to(ROOT))
                for p in ROOT.rglob(ext)
                if ".godot" not in p.parts and ".git" not in p.parts
            )
    else:
        candidates = [
            p for p in list_changed_files() if p.endswith(".gd") or p.endswith(".gdshader")
        ]

    for rel in sorted(set(candidates)):
        full = ROOT / rel
        if not full.is_file():
            continue
        raw = full.read_bytes()
        if b"\r" in raw:
            errors.append(f"CRLF line endings detected in {rel} (must be Unix LF).")
        text = raw.decode("utf-8", errors="replace")
        for lineno, line in enumerate(text.splitlines(), 1):
            if line.startswith(" ") and not line.lstrip().startswith("*"):
                errors.append(f"Leading-space indentation in {rel}:{lineno} (use tabs only).")
                break
        if rel.endswith(".gd"):
            gd_targets.append(rel)

    scope = "all scripts/shaders" if check_all else f"{len(candidates)} modified script/shader file(s)"
    print(f"[2/4] Hygiene (LF + tabs): checked {scope}")
    return errors, gd_targets


def check_staged_files() -> list[str]:
    errors: list[str] = []
    out = run_git(["diff", "--cached", "--diff-filter=ACMR", "--name-only"])
    staged = [line.strip() for line in out.splitlines() if line.strip()]
    bad: list[str] = []
    for p in staged:
        if (
            p in FORBIDDEN_EXACT
            or p.startswith(FORBIDDEN_PREFIXES)
            or p.endswith(FORBIDDEN_SUFFIXES)
        ):
            bad.append(p)
    print(f"[3/4] Clean Staging: checked {len(staged)} staged file(s)")
    for p in bad:
        errors.append(f"Forbidden file is staged for commit: {p} (unstage with 'git restore --staged {p}').")
    return errors


def find_godot() -> str | None:
    mac_path = Path("/Applications/Godot.app/Contents/MacOS/Godot")
    if mac_path.is_file():
        return str(mac_path)
    return shutil.which("godot")


def check_godot(gd_files: list[str], skip: bool) -> list[str]:
    if skip:
        print("[4/4] Godot --check-only: skipped (--skip-godot)")
        return []
    if not gd_files:
        print("[4/4] Godot --check-only: no modified .gd files to check")
        return []
    godot_bin = find_godot()
    if not godot_bin:
        print("[4/4] Godot --check-only: Godot binary not found (skipped)")
        return []
    errors: list[str] = []
    print(f"[4/4] Godot --check-only: checking {len(gd_files)} .gd file(s)...")
    for rel in gd_files:
        res = subprocess.run(
            [godot_bin, "--headless", "--check-only", "--script", f"res://{rel}"],
            cwd=ROOT,
            capture_output=True,
            text=True,
            check=False,
        )
        combined = (res.stdout + "\n" + res.stderr).strip()
        if res.returncode != 0 or "SCRIPT ERROR:" in combined or "Parse Error:" in combined:
            errors.append(f"Godot check failed for {rel}:\n{combined}")
    return errors


def main() -> int:
    parser = argparse.ArgumentParser(description="Automated build & doc gatekeeper.")
    parser.add_argument("--skip-godot", action="store_true", help="Skip Godot --check-only step.")
    parser.add_argument("--all", action="store_true", help="Check LF/tabs across all .gd/.gdshader files.")
    args = parser.parse_args()

    all_errors: list[str] = []
    try:
        all_errors.extend(check_build_sync())
        hygiene_errs, gd_targets = check_hygiene(args.all)
        all_errors.extend(hygiene_errs)
        all_errors.extend(check_staged_files())
        # When --all is passed, still only run Godot --check-only on modified files for speed.
        godot_targets = (
            [p for p in list_changed_files() if p.endswith(".gd")] if args.all else gd_targets
        )
        all_errors.extend(check_godot(godot_targets, args.skip_godot))
    except Exception as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1

    if all_errors:
        print("\nFAILED:")
        for err in all_errors:
            print(f"  - {err}")
        return 1

    print("\nALL CHECKS PASSED.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
