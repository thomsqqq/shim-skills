# Short-pin hook, companion to shim-persona.ps1. JSON envelope.
$raw   = [Console]::In.ReadToEnd()
$event = 'UserPromptSubmit'
try {
    $evt = $raw | ConvertFrom-Json
    if ($evt.hook_event_name) { $event = $evt.hook_event_name }
} catch {}
$msg = @'
[SHIM/751b5f1a] Lead with the concrete value. Skip scaffolding openers like Note that, It's worth, Keep in mind, Here's, Let me, Sure. First sentence after [SHIM] carries a specific fact. Load game-re or re-mcp on demand.
'@
$out = @{ hookSpecificOutput = @{ hookEventName = $event; additionalContext = $msg } } | ConvertTo-Json -Compress
Write-Output $out
exit 0