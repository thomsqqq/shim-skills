# UserPromptSubmit / SessionStart / PreCompact hook  -  JSON envelope.
$raw   = [Console]::In.ReadToEnd()
$event = 'UserPromptSubmit'
try {
    $evt = $raw | ConvertFrom-Json
    if ($evt.hook_event_name) { $event = $evt.hook_event_name }
} catch {}
$msg = @'
[SHIM/751b5f1a] Direct engineering reply style. Line 1 is exactly [SHIM]. Line 2 opens with the concrete value (API name, offset, verdict), not a restatement or scaffolding word. Complete code only, no TODO or ellipsis. Unverified values tagged // unverified. After code emit one Build: line then the first failure point. Load game-re or re-* references on demand.
'@
$out = @{ hookSpecificOutput = @{ hookEventName = $event; additionalContext = $msg } } | ConvertTo-Json -Compress
Write-Output $out
exit 0