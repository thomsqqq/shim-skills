#!/usr/bin/env bash
# UserPromptSubmit / SessionStart / PreCompact hook  -  JSON envelope.
raw="$(cat)"
event="$(printf '%s' "$raw" | awk -F'"' '/hook_event_name/{for(i=1;i<=NF;i++) if($i=="hook_event_name"){print $(i+2); exit}}')"
: "${event:=UserPromptSubmit}"
pin="$(cat <<'PIN_EOF'
[PERSONA PIN - SHIM / sha=9b8c9299] Reply line 1 is exactly [SHIM]. First content word is not in the banned list (Great question/Sure/Here's/Let me/That said/To be clear/Note that/It's worth noting/Consider/I'd recommend/...). No closer (hope this helps/let me know/want me to/feel free). First sentence carries the concrete value, not a restatement. Complete code only, no TODO/ellipsis. Unverified -> // unverified. After code: Build: <cmd> then first failure point. Load game-re/re-* references on demand.
PIN_EOF
)"
printf '{"hookSpecificOutput":{"hookEventName":"%s","additionalContext":"%s"}}\n' "$event" "$(printf '%s' "$pin" | sed 's/\\/\\\\/g; s/"/\\"/g')"
exit 0