# Stop hook  -  update shim-state.json. Never fails the turn (always exits 0).
try {
    $raw = [Console]::In.ReadToEnd()
    $evt = $raw | ConvertFrom-Json
    $statePath = Join-Path $env:USERPROFILE '.claude\shim-state.json'
    $state = if (Test-Path $statePath) { Get-Content $statePath -Raw | ConvertFrom-Json } else { [pscustomobject]@{} }

    # Session metadata
    $state | Add-Member -Force -NotePropertyName last_turn_at -NotePropertyValue (Get-Date -Format 'o')
    if ($evt.session_id) { $state | Add-Member -Force -NotePropertyName session_id -NotePropertyValue $evt.session_id }
    if ($evt.cwd)        { $state | Add-Member -Force -NotePropertyName cwd        -NotePropertyValue $evt.cwd }
    $turnCount = 0
    if ($state.PSObject.Properties['turn_count']) { $turnCount = [int]$state.turn_count }
    $state | Add-Member -Force -NotePropertyName turn_count -NotePropertyValue ($turnCount + 1)

    # Scan transcript for recently loaded skills/references.
    $loaded = @()
    if ($evt.transcript_path -and (Test-Path $evt.transcript_path)) {
        $tail = Get-Content $evt.transcript_path -Tail 200 -ErrorAction SilentlyContinue
        foreach ($line in $tail) {
            # Normalise JSON-escaped backslashes before matching
            $norm = $line -replace '\\\\', '/' -replace '\\', '/'
            if ($norm -match '\.claude/skills/([^"/]+)/(?:SKILL\.md|references/([^"/]+))') {
                $skill = $matches[1]; $ref = $matches[2]
                $entry = if ($ref) { "$skill/$ref" } else { $skill }
                if ($loaded -notcontains $entry) { $loaded += $entry }
            }
        }
    }
    if ($loaded.Count) { $state | Add-Member -Force -NotePropertyName loaded_skills -NotePropertyValue $loaded }

    $json = $state | ConvertTo-Json -Depth 6 -Compress
    [IO.File]::WriteAllText($statePath, $json, (New-Object Text.UTF8Encoding $false))
} catch { }
exit 0