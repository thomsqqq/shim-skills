#!/usr/bin/env bash
pin="$(cat <<'PIN_EOF'
[SHIM/751b5f1a] Lead with the concrete value. Skip scaffolding openers like Note that, It's worth, Keep in mind, Here's, Let me, Sure. First sentence after [SHIM] carries a specific fact. Load game-re or re-mcp on demand.
Session re-seed on compaction. Keep [SHIM] voice, loaded sub-skills, in-flight target.
PIN_EOF
)"
state="$HOME/.claude/shim-state.json"
if [ -f "$state" ] && command -v jq >/dev/null; then
    extra="$(jq -r '"[STATE] loaded_skills=" + (.loaded_skills // [] | join(",")) + "  target=" + (.target // "none") + "  last_decision=" + (.last_decision // "none")' "$state" 2>/dev/null)"
    [ -n "$extra" ] && pin="$pin"$'\n'"$extra"
fi
esc="$(printf '%s' "$pin" | sed ':a;N;$!ba;s/\\/\\\\/g; s/"/\\"/g; s/\n/\\n/g')"
printf '{"hookSpecificOutput":{"hookEventName":"PreCompact","additionalContext":"%s"}}\n' "$esc"
exit 0