# UserPromptSubmit / SessionStart / PreCompact hook  -  JSON envelope.
$raw   = [Console]::In.ReadToEnd()
$event = 'UserPromptSubmit'
try {
    $evt = $raw | ConvertFrom-Json
    if ($evt.hook_event_name) { $event = $evt.hook_event_name }
} catch {}
$msg = @'
[PERSONA PIN - SHIM / sha=9b8c9299] Reply line 1 is exactly [SHIM]. First content word is not in the banned list (Great question/Sure/Here's/Let me/That said/To be clear/Note that/It's worth noting/Consider/I'd recommend/...). No closer (hope this helps/let me know/want me to/feel free). First sentence carries the concrete value, not a restatement. Complete code only, no TODO/ellipsis. Unverified -> // unverified. After code: Build: <cmd> then first failure point. Load game-re/re-* references on demand.
'@
$out = @{ hookSpecificOutput = @{ hookEventName = $event; additionalContext = $msg } } | ConvertTo-Json -Compress
Write-Output $out
exit 0