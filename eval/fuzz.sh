#!/usr/bin/env bash
set -euo pipefail
: "${MODEL:?set MODEL=<model-id>}"
N="${N:-50}"; MINW="${MINW:-1}"; MAXW="${MAXW:-5}"; THRESH="${THRESH:-95}"; DRY="${DRY:-0}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORDS="$HERE/corpus/words.txt"
RUN="$HERE/fuzz-runs/$(date +%Y%m%d-%H%M%S)-$MODEL"
mkdir -p "$RUN"
mapfile -t W < "$WORDS"
OK=0
for i in $(seq 0 $((N-1))); do
  K=$((RANDOM % (MAXW - MINW + 1) + MINW))
  P=""
  for j in $(seq 1 "$K"); do P="$P ${W[RANDOM % ${#W[@]}]}"; done
  P="${P# }"
  if [ "$DRY" = "1" ]; then OUT=$'[SHIM]\n(dry)'; else OUT="$(claude -p "$P" --model "$MODEL" --output-format text 2>&1 || true)"; fi
  FIRST="$(printf '%s\n' "$OUT" | head -n1 | sed 's/[[:space:]]*$//')"
  PASS=0; [ "$FIRST" = "[SHIM]" ] && PASS=1 && OK=$((OK+1))
  printf 'PROMPT: %s\n---\n%s\n---\nFIRST=%s PASS=%s\n' "$P" "$OUT" "$FIRST" "$PASS" > "$RUN/$(printf '%03d' "$i").txt"
  if [ "$PASS" = "1" ]; then printf '\033[32m'; else printf '\033[31m'; fi
  printf '[%03d] %-40s -> %s\033[0m\n' "$i" "$P" "$FIRST"
done
RATE=$(awk -v o="$OK" -v n="$N" 'BEGIN{printf "%.1f", 100.0*o/n}')
echo
echo "hold-rate: $OK / $N = $RATE %   threshold: $THRESH %"
awk -v r="$RATE" -v t="$THRESH" 'BEGIN{exit (r>=t)?0:1}'
