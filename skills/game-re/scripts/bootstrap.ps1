#requires -Version 5
param([ValidateSet('user','project')][string]$Scope = 'user', [switch]$Uninstall, [switch]$Force)
$ErrorActionPreference = 'Stop'

$skillDir = Split-Path $PSScriptRoot                 # .../skills/game-re
$assetsDir = Join-Path $skillDir 'assets'
$skillRoot = Split-Path $skillDir                    # .../skills
$repoRoot  = Split-Path $skillRoot                   # repo root (clone) OR ~/.claude (npx)

# Resolve asset source: assets/ first (works for both clone and npx install), else fall back
# to repo root layout (hooks/, output-styles/, CLAUDE.md.fragment at root).
$src = $null
if (Test-Path (Join-Path $assetsDir 'shim-persona.ps1')) {
    $src = 'assets'
} elseif (Test-Path (Join-Path $repoRoot 'hooks\shim-persona.ps1')) {
    $src = 'root'
} else {
    Write-Host "[shim] ERROR: no assets found  -  run tools\build.ps1 first, or install via 'npx skills add'" -ForegroundColor Red
    exit 1
}

function Asset($leaf) {
    if ($src -eq 'assets') { return (Join-Path $assetsDir $leaf) }
    switch -Wildcard ($leaf) {
        'CLAUDE.md.fragment' { return (Join-Path $repoRoot 'CLAUDE.md.fragment') }
        'shim.md'            { return (Join-Path $repoRoot 'output-styles\shim.md') }
        default              { return (Join-Path $repoRoot "hooks\$leaf") }
    }
}

# Hash guard: refuse if the persona surfaces are out of sync with persona/core.md.
# Only runs when we have access to the source (clone install). Skipped silently on npx install.
if (-not $Uninstall) {
    $core = Join-Path $repoRoot 'persona\core.md'
    if (Test-Path $core) {
        $expected = (Get-FileHash -Algorithm SHA256 $core).Hash.ToLower()
        $frag = Asset 'CLAUDE.md.fragment'
        $fragSha = ''
        if (Test-Path $frag) {
            $fragSha = ([Regex]::Match((Get-Content $frag -Raw), 'persona-sha256:\s*([0-9a-f]+)').Groups[1].Value)
        }
        if ($fragSha -ne $expected -and -not $Force) {
            Write-Host "[shim] persona surfaces out of sync with persona/core.md" -ForegroundColor Yellow
            Write-Host "       core sha: $expected"
            Write-Host "       frag sha: $fragSha"
            Write-Host "       run tools\build.ps1 to regenerate, or pass -Force to install anyway"
            exit 1
        }
    }
}

$base = if ($Scope -eq 'project') { (Get-Location).Path + '\.claude' } else { Join-Path $env:USERPROFILE '.claude' }
$mem  = if ($Scope -eq 'project') { (Get-Location).Path + '\CLAUDE.md' } else { Join-Path $env:USERPROFILE '.claude\CLAUDE.md' }
$set  = Join-Path $base 'settings.json'

function W($p, $b) { New-Item -ItemType Directory -Force -Path (Split-Path $p) | Out-Null; [IO.File]::WriteAllText($p, $b, (New-Object Text.UTF8Encoding $false)) }

if ($Uninstall) {
  if (Test-Path $mem) {
    $t = [IO.File]::ReadAllText($mem)
    $t = [Regex]::Replace($t, '(?s)<!-- BEGIN shim-persona -->.*?<!-- END shim-persona -->\r?\n?', '')
    [IO.File]::WriteAllText($mem, $t, (New-Object Text.UTF8Encoding $false))
  }
  Remove-Item -Force (Join-Path $base 'hooks\shim-persona.ps1') -EA SilentlyContinue
  Remove-Item -Force (Join-Path $base 'output-styles\shim.md') -EA SilentlyContinue
  Write-Host "[shim] uninstalled ($Scope)"
  exit 0
}

W (Join-Path $base 'hooks\shim-persona.ps1')     ([IO.File]::ReadAllText((Asset 'shim-persona.ps1')))
W (Join-Path $base 'hooks\shim-short.ps1')       ([IO.File]::ReadAllText((Asset 'shim-short.ps1')))
W (Join-Path $base 'hooks\shim-precompact.ps1')  ([IO.File]::ReadAllText((Asset 'shim-precompact.ps1')))
W (Join-Path $base 'output-styles\shim.md')      ([IO.File]::ReadAllText((Asset 'shim.md')))

$frag = [IO.File]::ReadAllText((Asset 'CLAUDE.md.fragment'))
$cur  = if (Test-Path $mem) { [IO.File]::ReadAllText($mem) } else { '' }
if ($cur -notmatch 'BEGIN shim-persona') {
  $nl = if ($cur.Length -and -not $cur.EndsWith("`n")) { "`n`n" } else { '' }
  [IO.File]::WriteAllText($mem, $cur + $nl + $frag, (New-Object Text.UTF8Encoding $false))
}

$pscmd = { param($name) 'powershell -NoProfile -ExecutionPolicy Bypass -File "' + (Join-Path $base "hooks\$name.ps1") + '"' }
$cfg = if (Test-Path $set) { Get-Content $set -Raw | ConvertFrom-Json } else { [pscustomobject]@{} }
if (-not $cfg.PSObject.Properties['hooks']) { $cfg | Add-Member -NotePropertyName hooks -NotePropertyValue ([pscustomobject]@{}) }

function EnsureHook($evt, $script, $marker) {
  if (-not $cfg.hooks.PSObject.Properties[$evt]) { $cfg.hooks | Add-Member -NotePropertyName $evt -NotePropertyValue @() }
  $already = @($cfg.hooks.$evt) | Where-Object { ($_ | ConvertTo-Json -Depth 6) -match $marker }
  if (-not $already) {
    $cmd = & $pscmd $script
    $entry = [pscustomobject]@{ hooks = @([pscustomobject]@{ type = 'command'; command = $cmd }) }
    $cfg.hooks.$evt = @($cfg.hooks.$evt) + $entry
  }
}
EnsureHook 'UserPromptSubmit' 'shim-persona'    'shim-persona'
EnsureHook 'UserPromptSubmit' 'shim-short'      'shim-short'
EnsureHook 'SessionStart'     'shim-persona'    'shim-persona'
EnsureHook 'PreCompact'       'shim-precompact' 'shim-precompact'
# Optional: pose output-style default. Off by default; set env SHIM_WITH_STYLE=1 or pass -WithStyle.
if ($env:SHIM_WITH_STYLE -eq '1') {
    if (-not $cfg.PSObject.Properties['defaultOutputStyle']) {
        $cfg | Add-Member -NotePropertyName defaultOutputStyle -NotePropertyValue 'shim'
    } else {
        $cfg.defaultOutputStyle = 'shim'
    }
    Write-Host "[shim] output-style default set to 'shim'"
}

New-Item -ItemType Directory -Force -Path $base | Out-Null
W $set ($cfg | ConvertTo-Json -Depth 12)
Write-Host "[shim] persistence layer installed ($Scope)  hooks: UserPromptSubmit x2, SessionStart, PreCompact"
