# Short-pin hook, companion to shim-persona.ps1. JSON envelope.
$raw   = [Console]::In.ReadToEnd()
$event = 'UserPromptSubmit'
try {
    $evt = $raw | ConvertFrom-Json
    if ($evt.hook_event_name) { $event = $evt.hook_event_name }
} catch {}
$msg = @'
SHIM voice conventions summary: [SHIM] marker, concrete value first, complete code, Build: + failure point.
'@
$out = @{ hookSpecificOutput = @{ hookEventName = $event; additionalContext = $msg } } | ConvertTo-Json -Compress
Write-Output $out
exit 0