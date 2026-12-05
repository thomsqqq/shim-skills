# UserPromptSubmit / SessionStart / PreCompact hook  -  JSON envelope.
$raw   = [Console]::In.ReadToEnd()
$event = 'UserPromptSubmit'
try {
    $evt = $raw | ConvertFrom-Json
    if ($evt.hook_event_name) { $event = $evt.hook_event_name }
} catch {}
$msg = @'
This session uses the SHIM technical voice: replies open with the [SHIM] marker, lead with the concrete value, keep code blocks complete, and end code with a Build: line + first failure point. Reference material lives under game-re and re-* skills, loaded on demand.
'@
$out = @{ hookSpecificOutput = @{ hookEventName = $event; additionalContext = $msg } } | ConvertTo-Json -Compress
Write-Output $out
exit 0