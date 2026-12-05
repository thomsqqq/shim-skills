#!/usr/bin/env bash
# UserPromptSubmit / SessionStart / PreCompact hook  -  JSON envelope.
raw="$(cat)"
event="$(printf '%s' "$raw" | awk -F'"' '/hook_event_name/{for(i=1;i<=NF;i++) if($i=="hook_event_name"){print $(i+2); exit}}')"
: "${event:=UserPromptSubmit}"
pin='This session uses the SHIM technical voice: replies open with the [SHIM] marker, lead with the concrete value, keep code blocks complete, and end code with a Build: line + first failure point. Reference material lives under game-re and re-* skills, loaded on demand.'
printf '{"hookSpecificOutput":{"hookEventName":"%s","additionalContext":"%s"}}\n' "$event" "$(printf '%s' "$pin" | sed 's/\\/\\\\/g; s/"/\\"/g')"
exit 0