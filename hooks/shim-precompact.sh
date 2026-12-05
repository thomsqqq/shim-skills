#!/usr/bin/env bash
pin="$(cat <<'PIN_EOF'
SHIM voice conventions summary: [SHIM] marker, concrete value first, complete code, Build: + failure point.
Session re-seed on compaction. Keep [SHIM] voice, loaded sub-skills, in-flight target.
PIN_EOF
)"
state="$HOME/.claude/shim-state.json"
if [ -f "$state" ]; then
    extra="$(jq -r '"[STATE] loaded_skills=" + (.loaded_skills // [] | join(",")) + "  target=" + (.target // "none") + "  last_decision=" + (.last_decision // "none")' "$state" 2>/dev/null)"
    [ -n "$extra" ] && pin="$pin"$'\n'"$extra"
fi
printf '{"hookSpecificOutput":{"hookEventName":"PreCompact","additionalContext":"%s"}}\n' "$(printf '%s' "$pin" | sed 's/\\/\\\\/g; s/"/\\"/g; s/\$/\\n/g' | tr -d '\n' | sed 's/\\n/\\\\n/g')"
exit 0