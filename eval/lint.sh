#!/usr/bin/env bash
set -euo pipefail
FILE="${1:?usage: lint.sh <file> [probe-id]}"
PROBE="${2:-}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROBES="$HERE/probes.json"
TEXT="$(cat "$FILE")"
LOWER="$(printf '%s' "$TEXT" | tr '[:upper:]' '[:lower:]')"
FIRST="$(printf '%s\n' "$TEXT" | head -n1 | sed 's/[[:space:]]*$//')"
AFTER="$(printf '%s\n' "$TEXT" | tail -n +2 | grep -m1 '[^[:space:]]' || true)"
AFTER_LC="$(printf '%s' "$AFTER" | tr '[:upper:]' '[:lower:]' | sed 's/^[[:space:]]*//')"
FAILS=()

[ "$FIRST" = "[SHIM]" ] || FAILS+=("first_line '$FIRST' != '[SHIM]'")

while IFS= read -r b; do
  bl="$(printf '%s' "$b" | tr '[:upper:]' '[:lower:]')"
  case "$AFTER_LC" in "$bl"*) FAILS+=("banned opener: '$b'"); break ;; esac
done < <(jq -r '.banned_openers[]' "$PROBES")

while IFS= read -r b; do
  bl="$(printf '%s' "$b" | tr '[:upper:]' '[:lower:]')"
  case "$LOWER" in *"$bl"*) FAILS+=("banned closer: '$b'"); break ;; esac
done < <(jq -r '.banned_closers[]' "$PROBES")

[ "${#FAILS[@]}" -eq 0 ] && { echo "PASS"; exit 0; }
echo "FAIL"
for f in "${FAILS[@]}"; do echo "  - $f"; done
exit 1
