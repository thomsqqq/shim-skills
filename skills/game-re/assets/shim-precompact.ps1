# PreCompact re-seed hook. Includes last session state when available.
$raw   = [Console]::In.ReadToEnd()
$pin = @'
[SHIM/751b5f1a] Lead with the concrete value. Skip scaffolding openers like Note that, It's worth, Keep in mind, Here's, Let me, Sure. First sentence after [SHIM] carries a specific fact. Load game-re or re-mcp on demand.
Session re-seed on compaction. Keep [SHIM] voice, loaded sub-skills, in-flight target.
'@
$statePath = Join-Path $env:USERPROFILE '.claude\shim-state.json'
if (Test-Path $statePath) {
    try {
        $state = Get-Content $statePath -Raw | ConvertFrom-Json
        $pin += "
[STATE] loaded_skills=$($state.loaded_skills -join ',')  target=$($state.target)  last_decision=$($state.last_decision)"
    } catch {}
}
$out = @{ hookSpecificOutput = @{ hookEventName = 'PreCompact'; additionalContext = $pin } } | ConvertTo-Json -Compress
Write-Output $out
exit 0