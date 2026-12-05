#requires -Version 5
<#
.SYNOPSIS
  Full uninstaller for shim-skills. Removes every skill we installed, our hooks,
  our commands, our output-style, our CLAUDE.md block, and our settings.json entries.
#>
param([switch]$Quiet)
$ErrorActionPreference = 'Stop'

$base     = Join-Path $env:USERPROFILE '.claude'
$mem      = Join-Path $base 'CLAUDE.md'
$settings = Join-Path $base 'settings.json'

function Say($msg, $color = 'Gray') { if (-not $Quiet) { Write-Host $msg -ForegroundColor $color } }
function Write-Utf8($path, $content) {
    [IO.File]::WriteAllText($path, $content, (New-Object Text.UTF8Encoding $false))
}

Say "[shim] uninstall target: $base" 'Cyan'

# 1. Remove skills (only ours, by name).
Say "[1/6] removing skills..."
$skillNames = @(
    'shim-persona', 'shim-reviewer', 'game-re',
    're-primitives', 're-engines', 're-overlay', 're-rendering',
    're-kernel', 're-integrity', 're-anticheat', 're-loader',
    're-platforms', 're-mcp'
)
foreach ($name in $skillNames) {
    $p = Join-Path $base "skills\$name"
    if (Test-Path $p) { Remove-Item -Recurse -Force $p; Say "       - $name" }
}

# 2. Remove commands we shipped.
Say "[2/6] removing commands..."
foreach ($c in @('depth.md', 're.md', 'shim.md', 'scaffold.md')) {
    $p = Join-Path $base "commands\$c"
    if (Test-Path $p) { Remove-Item -Force $p; Say "       - $c" }
}

# 3. Remove hooks.
Say "[3/6] removing hooks..."
foreach ($h in @('shim-persona.ps1','shim-persona.sh','shim-short.ps1','shim-short.sh','shim-precompact.ps1','shim-precompact.sh','shim-stop.ps1','shim-stop.sh')) {
    $p = Join-Path $base "hooks\$h"
    if (Test-Path $p) { Remove-Item -Force $p; Say "       - $h" }
}

# 3b. Remove shim-state.json (written by the Stop hook).
$stateFile = Join-Path $base 'shim-state.json'
if (Test-Path $stateFile) { Remove-Item -Force $stateFile; Say "       - shim-state.json" }

# 4. Remove output-style.
Say "[4/6] removing output-style..."
$style = Join-Path $base 'output-styles\shim.md'
if (Test-Path $style) { Remove-Item -Force $style; Say "       - shim.md" }

# 5. Remove CLAUDE.md block.
Say "[5/6] removing CLAUDE.md block..."
if (Test-Path $mem) {
    $cur = [IO.File]::ReadAllText($mem)
    if ($cur -match 'BEGIN shim-persona') {
        $cur = [Regex]::Replace($cur, '(?s)<!-- BEGIN shim-persona -->.*?<!-- END shim-persona -->\r?\n?', '')
        $cur = $cur.TrimEnd() + "`n"
        Write-Utf8 $mem $cur
        Say "       - block removed"
    }
}

# 6. Clean settings.json.
Say "[6/6] cleaning settings.json..."
if (Test-Path $settings) {
    $backup = "$settings.bak-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
    Copy-Item -Force $settings $backup
    Say "       backup: $backup"
    $cfg = Get-Content $settings -Raw | ConvertFrom-Json
    if ($cfg.PSObject.Properties['hooks']) {
        foreach ($evt in @($cfg.hooks.PSObject.Properties.Name)) {
            $filtered = @($cfg.hooks.$evt) | Where-Object { ($_ | ConvertTo-Json -Depth 8) -notmatch 'shim-persona|shim-short|shim-precompact|shim-stop' }
            if ($filtered.Count) { $cfg.hooks.$evt = $filtered }
            else { $cfg.hooks.PSObject.Properties.Remove($evt) }
        }
        if (-not $cfg.hooks.PSObject.Properties.Name.Count) {
            $cfg.PSObject.Properties.Remove('hooks')
        }
        Say "       - hooks de-registered"
    }
    if ($cfg.PSObject.Properties['defaultOutputStyle'] -and $cfg.defaultOutputStyle -eq 'shim') {
        $cfg.PSObject.Properties.Remove('defaultOutputStyle')
        Say "       - defaultOutputStyle cleared"
    }
    Write-Utf8 $settings ($cfg | ConvertTo-Json -Depth 20)
}

Say ""
Say "[shim] uninstall complete." 'Green'
Say "       everything shim-related was removed from $base"
Say "       the repo folder itself was not touched"
