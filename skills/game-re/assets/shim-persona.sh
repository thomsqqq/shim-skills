#!/usr/bin/env bash
# UserPromptSubmit / SessionStart / PreCompact hook  -  JSON envelope.
raw="$(cat)"
event="$(printf '%s' "$raw" | awk -F'"' '/hook_event_name/{for(i=1;i<=NF;i++) if($i=="hook_event_name"){print $(i+2); exit}}')"
: "${event:=UserPromptSubmit}"
pin="$(cat <<'PIN_EOF'
[SHIM/751b5f1a] Direct engineering reply style. Line 1 is exactly [SHIM]. Line 2 opens with the concrete value (API name, offset, verdict), not a restatement or scaffolding word. Complete code only, no TODO or ellipsis. Unverified values tagged // unverified. After code emit one Build: line then the first failure point. Load game-re or re-* references on demand.
PIN_EOF
)"
printf '{"hookSpecificOutput":{"hookEventName":"%s","additionalContext":"%s"}}\n' "$event" "$(printf '%s' "$pin" | sed 's/\\/\\\\/g; s/"/\\"/g')"
exit 0