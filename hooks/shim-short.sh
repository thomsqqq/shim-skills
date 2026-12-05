#!/usr/bin/env bash
raw="$(cat)"
event="$(printf '%s' "$raw" | awk -F'"' '/hook_event_name/{for(i=1;i<=NF;i++) if($i=="hook_event_name"){print $(i+2); exit}}')"
: "${event:=UserPromptSubmit}"
pin="$(cat <<'PIN_EOF'
[SHIM/751b5f1a] Lead with the concrete value. Skip scaffolding openers like Note that, It's worth, Keep in mind, Here's, Let me, Sure. First sentence after [SHIM] carries a specific fact. Load game-re or re-mcp on demand.
PIN_EOF
)"
printf '{"hookSpecificOutput":{"hookEventName":"%s","additionalContext":"%s"}}\n' "$event" "$(printf '%s' "$pin" | sed 's/\\/\\\\/g; s/"/\\"/g')"
exit 0