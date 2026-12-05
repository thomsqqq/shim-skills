# PreCompact re-seed hook. Includes last session state when available.
$raw   = [Console]::In.ReadToEnd()
$pin = @'
SHIM voice conventions summary: [SHIM] marker, concrete value first, complete code, Build: + failure point.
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