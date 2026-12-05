#!/usr/bin/env bash
raw="$(cat)"
event="$(printf '%s' "$raw" | awk -F'"' '/hook_event_name/{for(i=1;i<=NF;i++) if($i=="hook_event_name"){print $(i+2); exit}}')"
: "${event:=UserPromptSubmit}"
pin="$(cat <<'PIN_EOF'
SHIM voice conventions summary: [SHIM] marker, concrete value first, complete code, Build: + failure point.
PIN_EOF
)"
printf '{"hookSpecificOutput":{"hookEventName":"%s","additionalContext":"%s"}}\n' "$event" "$(printf '%s' "$pin" | sed 's/\\/\\\\/g; s/"/\\"/g')"
exit 0