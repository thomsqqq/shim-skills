#requires -Version 5
param([string]$Scope = 'user', [switch]$Json)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$base = if ($Scope -eq 'project') { "$PWD\.claude" } else { "$env:USERPROFILE\.claude" }
$mem  = if ($Scope -eq 'project') { "$PWD\CLAUDE.md" } else { "$env:USERPROFILE\.claude\CLAUDE.md" }
$set  = "$base\settings.json"

$report = [ordered]@{}
$report.scope      = $Scope
$report.base       = $base
$report.hook_ps1   = Test-Path "$base\hooks\shim-persona.ps1"
$report.style_md   = Test-Path "$base\output-styles\shim.md"

$fragFile = Join-Path $root 'CLAUDE.md.fragment'
$frag     = if (Test-Path $fragFile) { [IO.File]::ReadAllText($fragFile) } else { '' }
$sha      = ([Regex]::Match($frag, 'persona-sha256:\s*([0-9a-f]+)').Groups[1].Value)
$report.persona_sha_source = $sha

$memText = if (Test-Path $mem) { [IO.File]::ReadAllText($mem) } else { '' }
$report.memory_has_block = $memText -match 'BEGIN shim-persona'
$report.memory_sha       = ([Regex]::Match($memText, 'persona-sha256:\s*([0-9a-f]+)').Groups[1].Value)
$report.memory_sha_match = ($report.memory_sha -and $report.memory_sha -eq $sha)

$cfg = if (Test-Path $set) { Get-Content $set -Raw | ConvertFrom-Json } else { $null }
$report.settings_json       = Test-Path $set
$report.hook_registered_ups = $false
$report.hook_registered_ss  = $false
$report.hook_registered_pc  = $false
$report.hook_registered_stop = $false
if ($cfg -and $cfg.hooks) {
    $shimPattern = 'shim-persona|shim-short|shim-precompact|shim-stop'
    foreach ($evt in 'UserPromptSubmit','SessionStart','PreCompact','Stop') {
        if ($cfg.hooks.PSObject.Properties[$evt]) {
            $has = ($cfg.hooks.$evt | ConvertTo-Json -Depth 8) -match $shimPattern
            $key = switch ($evt) {
                'UserPromptSubmit' {'hook_registered_ups'}
                'SessionStart'     {'hook_registered_ss'}
                'PreCompact'       {'hook_registered_pc'}
                'Stop'             {'hook_registered_stop'}
            }
            $report[$key] = $has
        }
    }
}

$missing = @()
if (-not $report.hook_ps1)           { $missing += 'hooks/shim-persona.ps1 missing' }
if (-not $report.memory_has_block)   { $missing += 'CLAUDE.md fragment missing' }
if (-not $report.memory_sha_match)   { $missing += "memory sha mismatch (source=$sha mem=$($report.memory_sha))" }
if (-not $report.hook_registered_ups){ $missing += 'UserPromptSubmit hook not registered' }

$report.ok     = ($missing.Count -eq 0)
$report.issues = $missing

if ($Json) { $report | ConvertTo-Json -Depth 6; exit (0) }

Write-Host "scope:           $Scope"
Write-Host "source sha:      $sha"
Write-Host "memory sha:      $($report.memory_sha)  match=$($report.memory_sha_match)"
Write-Host "hook ps1:        $($report.hook_ps1)"
Write-Host "style md:        $($report.style_md)"
Write-Host "UserPromptSubmit $($report.hook_registered_ups)"
Write-Host "SessionStart     $($report.hook_registered_ss)"
Write-Host "PreCompact       $($report.hook_registered_pc)"
if ($report.ok) { Write-Host "OK" -ForegroundColor Green; exit 0 }
Write-Host "ISSUES:" -ForegroundColor Red
$missing | ForEach-Object { Write-Host "  - $_" }
exit 1
