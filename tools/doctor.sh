#!/usr/bin/env bash
set -euo pipefail
SCOPE="${1:-user}"
JSON="${JSON:-0}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ "$SCOPE" = "project" ]; then BASE="$PWD/.claude"; MEM="$PWD/CLAUDE.md"; else BASE="$HOME/.claude"; MEM="$HOME/.claude/CLAUDE.md"; fi
SET="$BASE/settings.json"

FRAG="$ROOT/CLAUDE.md.fragment"
SHA="$(grep -oE 'persona-sha256:\s*[0-9a-f]+' "$FRAG" 2>/dev/null | awk '{print $2}' || echo '')"
MSHA="$(grep -oE 'persona-sha256:\s*[0-9a-f]+' "$MEM" 2>/dev/null | awk '{print $2}' || echo '')"

has_hook() { [ -f "$SET" ] && jq -e --arg e "$1" '.hooks[$e] // [] | tostring | contains("shim-persona")' "$SET" >/dev/null 2>&1; }

HAS_PS1=0; [ -f "$BASE/hooks/shim-persona.ps1" ] && HAS_PS1=1
HAS_SH=0;  [ -f "$BASE/hooks/shim-persona.sh" ]  && HAS_SH=1
HAS_STYLE=0; [ -f "$BASE/output-styles/shim.md" ] && HAS_STYLE=1
HAS_MEM=0; grep -q 'BEGIN shim-persona' "$MEM" 2>/dev/null && HAS_MEM=1
SHA_MATCH=0; [ -n "$SHA" ] && [ "$SHA" = "$MSHA" ] && SHA_MATCH=1
UPS=0; has_hook UserPromptSubmit && UPS=1
SS=0;  has_hook SessionStart && SS=1
PC=0;  has_hook PreCompact && PC=1

ISSUES=""
[ "$HAS_SH" = "1" ] || [ "$HAS_PS1" = "1" ] || ISSUES+="  - hook missing"$'\n'
[ "$HAS_MEM" = "1" ] || ISSUES+="  - CLAUDE.md fragment missing"$'\n'
[ "$SHA_MATCH" = "1" ] || ISSUES+="  - memory sha mismatch (source=$SHA mem=$MSHA)"$'\n'
[ "$UPS" = "1" ] || ISSUES+="  - UserPromptSubmit hook not registered"$'\n'

if [ "$JSON" = "1" ]; then
  jq -n --arg scope "$SCOPE" --arg sha "$SHA" --arg msha "$MSHA" \
    --argjson m "$HAS_MEM" --argjson sm "$SHA_MATCH" --argjson u "$UPS" --argjson s "$SS" --argjson p "$PC" \
    '{scope:$scope, source_sha:$sha, memory_sha:$msha, memory_match:($sm==1), memory_block:($m==1), ups:($u==1), ss:($s==1), pc:($p==1)}'
  [ -z "$ISSUES" ] && exit 0 || exit 1
fi

printf 'scope:           %s\n' "$SCOPE"
printf 'source sha:      %s\n' "$SHA"
printf 'memory sha:      %s  match=%s\n' "$MSHA" "$SHA_MATCH"
printf 'hook .sh / .ps1: %s / %s\n' "$HAS_SH" "$HAS_PS1"
printf 'style md:        %s\n' "$HAS_STYLE"
printf 'UserPromptSubmit %s\n' "$UPS"
printf 'SessionStart     %s\n' "$SS"
printf 'PreCompact       %s\n' "$PC"
if [ -z "$ISSUES" ]; then echo "OK"; exit 0; fi
printf 'ISSUES:\n%s' "$ISSUES"; exit 1
