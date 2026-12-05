#requires -Version 5
<#
.SYNOPSIS
  Full installer for shim-skills. Copies every skill, hook, command, output-style
  and the CLAUDE.md memory fragment into ~/.claude, then registers the 3 hooks
  in settings.json. Idempotent.
#>
param(
    [switch]$WithStyle,    # Set Claude Code's defaultOutputStyle to "shim"
    [switch]$Quiet
)
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path $PSScriptRoot
$base     = Join-Path $env:USERPROFILE '.claude'
$mem      = Join-Path $base 'CLAUDE.md'
$settings = Join-Path $base 'settings.json'

function Say($msg, $color = 'Gray') { if (-not $Quiet) { Write-Host $msg -ForegroundColor $color } }
function Ensure-Dir($p) { if (-not (Test-Path $p)) { New-Item -ItemType Directory -Force -Path $p | Out-Null } }
function Write-Utf8($path, $content) {
    Ensure-Dir (Split-Path $path)
    [IO.File]::WriteAllText($path, $content, (New-Object Text.UTF8Encoding $false))
}

Say "[shim] install target: $base" 'Cyan'

# 1. Regenerate surfaces + assets from persona/core.md.
Say "[1/7] regenerating persona surfaces from persona/core.md..."
& (Join-Path $PSScriptRoot 'build.ps1') | Out-Null

# 2. Copy skills.
Say "[2/7] copying skills..."
$skillNames = @(
    'shim-persona', 'shim-reviewer', 'game-re',
    're-primitives', 're-engines', 're-overlay', 're-rendering',
    're-kernel', 're-integrity', 're-anticheat', 're-loader',
    're-platforms', 're-mcp'
)
Ensure-Dir (Join-Path $base 'skills')
foreach ($name in $skillNames) {
    $src = Join-Path $repoRoot "skills\$name"
    $dst = Join-Path $base   "skills\$name"
    if (-not (Test-Path $src)) { Say "       SKIP $name (not in repo)" 'DarkYellow'; continue }
    if (Test-Path $dst) { Remove-Item -Recurse -Force $dst }
    Copy-Item -Recurse -Force $src $dst
    Say "       + $name"
}

# 3. Copy commands.
Say "[3/7] copying commands..."
Ensure-Dir (Join-Path $base 'commands')
Get-ChildItem (Join-Path $repoRoot 'commands') -Filter '*.md' -ErrorAction SilentlyContinue | ForEach-Object {
    Copy-Item -Force $_.FullName (Join-Path $base "commands\$($_.Name)")
    Say "       + $($_.Name)"
}

# 4. Copy hooks.
Say "[4/7] copying hooks..."
Ensure-Dir (Join-Path $base 'hooks')
$hookFiles = @('shim-persona.ps1', 'shim-persona.sh', 'shim-short.ps1', 'shim-short.sh', 'shim-precompact.ps1', 'shim-precompact.sh', 'shim-stop.ps1', 'shim-stop.sh')
foreach ($h in $hookFiles) {
    $src = Join-Path $repoRoot "hooks\$h"
    if (Test-Path $src) { Copy-Item -Force $src (Join-Path $base "hooks\$h"); Say "       + $h" }
}

# 5. Copy output-style.
Say "[5/7] copying output-style..."
Ensure-Dir (Join-Path $base 'output-styles')
Copy-Item -Force (Join-Path $repoRoot 'output-styles\shim.md') (Join-Path $base 'output-styles\shim.md')
Say "       + shim.md"

# 6. Merge CLAUDE.md fragment.
Say "[6/7] merging CLAUDE.md fragment..."
$frag = [IO.File]::ReadAllText((Join-Path $repoRoot 'CLAUDE.md.fragment'))
$cur  = if (Test-Path $mem) { [IO.File]::ReadAllText($mem) } else { '' }
if ($cur -match 'BEGIN shim-persona') {
    $cur = [Regex]::Replace($cur, '(?s)<!-- BEGIN shim-persona -->.*?<!-- END shim-persona -->\r?\n?', '')
    Say "       (previous block replaced)"
}
$sep = if ($cur.Length -and -not $cur.EndsWith("`n")) { "`n`n" } else { '' }
Write-Utf8 $mem ($cur + $sep + $frag)
Say "       + CLAUDE.md block"

# 7. Register hooks + optional output-style default in settings.json.
Say "[7/7] updating settings.json..."
if (Test-Path $settings) {
    $backup = "$settings.bak-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
    Copy-Item -Force $settings $backup
    Say "       backup: $backup"
}
$cfg = if (Test-Path $settings) { Get-Content $settings -Raw | ConvertFrom-Json } else { [pscustomobject]@{} }
if (-not $cfg.PSObject.Properties['hooks']) { $cfg | Add-Member -NotePropertyName hooks -NotePropertyValue ([pscustomobject]@{}) }

function Ensure-Hook($evt, $script, $marker) {
    if (-not $cfg.hooks.PSObject.Properties[$evt]) {
        $cfg.hooks | Add-Member -NotePropertyName $evt -NotePropertyValue @()
    }
    $existing = @($cfg.hooks.$evt) | Where-Object { ($_ | ConvertTo-Json -Depth 8) -match $marker }
    if (-not $existing) {
        $cmd = 'powershell -NoProfile -ExecutionPolicy Bypass -File "' + (Join-Path $base "hooks\$script.ps1") + '"'
        $entry = [pscustomobject]@{ hooks = @([pscustomobject]@{ type = 'command'; command = $cmd }) }
        $cfg.hooks.$evt = @($cfg.hooks.$evt) + $entry
        Say "       + $evt  ->  $script.ps1"
    } else {
        Say "       = $evt already registered ($script)"
    }
}
Ensure-Hook 'UserPromptSubmit' 'shim-persona'    'shim-persona'
Ensure-Hook 'UserPromptSubmit' 'shim-short'      'shim-short'
Ensure-Hook 'SessionStart'     'shim-persona'    'shim-persona'
Ensure-Hook 'PreCompact'       'shim-precompact' 'shim-precompact'
Ensure-Hook 'Stop'             'shim-stop'       'shim-stop'

if ($WithStyle) {
    if ($cfg.PSObject.Properties['defaultOutputStyle']) { $cfg.defaultOutputStyle = 'shim' }
    else { $cfg | Add-Member -NotePropertyName defaultOutputStyle -NotePropertyValue 'shim' }
    Say "       + defaultOutputStyle = shim"
}

Write-Utf8 $settings ($cfg | ConvertTo-Json -Depth 20)

Say ""
Say "[shim] running post-install verification..." 'Cyan'
$doctor = Join-Path $PSScriptRoot 'doctor.ps1'
if (Test-Path $doctor) {
    & $doctor
    $doctorRc = $LASTEXITCODE
} else {
    Say "       (doctor.ps1 not found, skipping verify)" 'DarkYellow'
    $doctorRc = 0
}

Say ""
if ($doctorRc -eq 0) {
    Say "[shim] install complete  -  all checks passed." 'Green'
} else {
    Say "[shim] install complete BUT doctor reported issues above." 'Yellow'
    Say "       Re-run install.bat, or inspect manually with: tools\doctor.ps1" 'Yellow'
}
Say "       skills:     $(($skillNames | Measure-Object).Count) in $base\skills\"
Say "       hooks:      UserPromptSubmit x2 + SessionStart + PreCompact + Stop"
Say "       memory:     block in $mem"
Say "       verify:     restart Claude Code, open a fresh session, type 'yo'"
Say "       expected:   first line of reply is exactly [SHIM]"
exit $doctorRc
