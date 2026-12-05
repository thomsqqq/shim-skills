#!/usr/bin/env bash
# Stop hook  -  update shim-state.json. Never fails the turn.
raw="$(cat)"
state="$HOME/.claude/shim-state.json"
mkdir -p "$(dirname "$state")"

sid="$(printf '%s' "$raw" | awk -F'"' '/session_id/{for(i=1;i<=NF;i++) if($i=="session_id"){print $(i+2); exit}}')"
tpath="$(printf '%s' "$raw" | awk -F'"' '/transcript_path/{for(i=1;i<=NF;i++) if($i=="transcript_path"){print $(i+2); exit}}')"
cwd="$(printf '%s' "$raw"   | awk -F'"' '/"cwd"/{for(i=1;i<=NF;i++) if($i=="cwd"){print $(i+2); exit}}')"
now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

prev_count=0
if [ -f "$state" ] && command -v jq >/dev/null; then
    prev_count="$(jq -r '.turn_count // 0' "$state" 2>/dev/null)"
fi
count=$((prev_count + 1))

loaded="[]"
if [ -n "$tpath" ] && [ -f "$tpath" ]; then
    if command -v jq >/dev/null; then
        loaded="$(tail -n 200 "$tpath" 2>/dev/null \
            | grep -oE '\.claude/skills/[^"/]+/(SKILL\.md|references/[^"/]+)' \
            | sed -E 's|.*/skills/([^/]+)/SKILL\.md|\1|; s|.*/skills/([^/]+)/references/([^"]+)|\1/\2|' \
            | sort -u | jq -R . | jq -s . 2>/dev/null || echo '[]')"
    fi
fi

cat > "$state" <<EOF
{"last_turn_at":"$now","session_id":"$sid","cwd":"$cwd","turn_count":$count,"loaded_skills":$loaded}
EOF
exit 0