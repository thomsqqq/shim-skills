#!/usr/bin/env bash
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD="$REPO/tools/build.sh"
BOOT="$REPO/skills/game-re/scripts/bootstrap.sh"
[ -f "$BUILD" ] || { echo "[shim] ERROR: tools/build.sh not found" >&2; exit 1; }
[ -f "$BOOT"  ] || { echo "[shim] ERROR: bootstrap.sh not found"  >&2; exit 1; }

echo "[shim] regenerating persona surfaces from persona/core.md..."
bash "$BUILD"

echo "[shim] installing persistence layer..."
bash "$BOOT" "${1:-user}"

echo
echo "[shim] done."
echo "[shim] Restart Claude Desktop/Code, then optionally run: /output-style shim"
echo "[shim] Verify: open a fresh session and type 'yo' - reply should start with [SHIM]"
