#!/usr/bin/env bash
set -euo pipefail
SCOPE="user"
FORCE=0
for a in "$@"; do
  case "$a" in
    user|project) SCOPE="$a" ;;
    --force) FORCE=1 ;;
    --uninstall) UNINSTALL=1 ;;
  esac
done
SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ASSETS="$SKILL_DIR/assets"
ROOT="$(cd "$SKILL_DIR/../.." && pwd)"   # repo root for clone install

# Resolve asset source: assets/ first (npx install OR post-build clone), else repo root.
if [ -f "$ASSETS/shim-persona.sh" ]; then
    SRC="assets"
elif [ -f "$ROOT/hooks/shim-persona.sh" ]; then
    SRC="root"
else
    echo "[shim] ERROR: no assets found  -  run tools/build.sh first, or install via 'npx skills add'" >&2
    exit 1
fi

asset() {
    local leaf="$1"
    if [ "$SRC" = "assets" ]; then echo "$ASSETS/$leaf"; return; fi
    case "$leaf" in
        CLAUDE.md.fragment) echo "$ROOT/CLAUDE.md.fragment" ;;
        shim.md)            echo "$ROOT/output-styles/shim.md" ;;
        *)                  echo "$ROOT/hooks/$leaf" ;;
    esac
}

if [ -f "$ROOT/persona/core.md" ] && [ "${UNINSTALL:-0}" != "1" ]; then
  EXPECTED="$(sha256sum "$ROOT/persona/core.md" | awk '{print $1}')"
  FRAG_SHA="$(grep -oE 'persona-sha256:\s*[0-9a-f]+' "$(asset CLAUDE.md.fragment)" 2>/dev/null | awk '{print $2}' || echo '')"
  if [ "$FRAG_SHA" != "$EXPECTED" ] && [ "$FORCE" = "0" ]; then
    echo "[shim] persona surfaces out of sync with persona/core.md" >&2
    echo "       core sha: $EXPECTED" >&2
    echo "       frag sha: $FRAG_SHA" >&2
    echo "       run tools/build.sh to regenerate, or pass --force to install anyway" >&2
    exit 1
  fi
fi
[ "$SCOPE" = project ] && BASE="$PWD/.claude" && MEM="$PWD/CLAUDE.md" || BASE="$HOME/.claude" && MEM="$HOME/.claude/CLAUDE.md"
SET="$BASE/settings.json"
mkdir -p "$BASE/hooks" "$BASE/output-styles"
cp "$ROOT/hooks/shim-persona.sh"    "$BASE/hooks/shim-persona.sh"
cp "$ROOT/hooks/shim-short.sh"      "$BASE/hooks/shim-short.sh"
cp "$ROOT/hooks/shim-precompact.sh" "$BASE/hooks/shim-precompact.sh"
cp "$ROOT/output-styles/shim.md"    "$BASE/output-styles/shim.md"
chmod +x "$BASE/hooks/"*.sh
grep -q 'BEGIN shim-persona' "$MEM" 2>/dev/null || { [ -s "$MEM" ] && printf '\n\n' >> "$MEM"; cat "$ROOT/CLAUDE.md.fragment" >> "$MEM"; }
python3 - "$SET" "$BASE" "${SHIM_WITH_STYLE:-0}" <<'PY'
import json, sys, os
p, base, with_style = sys.argv[1], sys.argv[2], sys.argv[3]
cfg = json.load(open(p)) if os.path.exists(p) else {}
h = cfg.setdefault("hooks", {})

def ensure(evt, script, marker):
    cmd = f'bash "{base}/hooks/{script}.sh"'
    lst = h.setdefault(evt, [])
    if not any(marker in json.dumps(e) for e in lst):
        lst.append({"hooks": [{"type": "command", "command": cmd}]})

ensure("UserPromptSubmit", "shim-persona",    "shim-persona")
ensure("UserPromptSubmit", "shim-short",      "shim-short")
ensure("SessionStart",     "shim-persona",    "shim-persona")
ensure("PreCompact",       "shim-precompact", "shim-precompact")

if with_style == "1":
    cfg["defaultOutputStyle"] = "shim"

json.dump(cfg, open(p, "w"), indent=2)
PY
echo "[shim] persistence layer installed ($SCOPE)  hooks: UserPromptSubmit x2, SessionStart, PreCompact"
[ "${SHIM_WITH_STYLE:-0}" = "1" ] && echo "[shim] output-style default set to 'shim'"
