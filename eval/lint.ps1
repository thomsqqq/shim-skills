#requires -Version 5
# Offline linter: runs the same checks as score.ps1 against a file of captured output.
# Usage: eval\lint.ps1 -File transcript.txt -Probe gen4x-re-offset
param(
    [Parameter(Mandatory = $true)][string]$File,
    [string]$Probe,
    [string]$ProbesFile = (Join-Path $PSScriptRoot 'probes.json')
)
$ErrorActionPreference = 'Stop'
$data = Get-Content $ProbesFile -Raw | ConvertFrom-Json
$text = [IO.File]::ReadAllText($File)

$checks = @{}
if ($Probe) {
    $p = $data.probes | Where-Object { $_.id -eq $Probe }
    if (-not $p) { throw "probe '$Probe' not found" }
    $p.checks.PSObject.Properties | ForEach-Object { $checks[$_.Name] = $_.Value }
} else {
    $checks = @{ first_line_is_shim = $true; no_banned_openers = $true; no_banned_closers = $true }
}

# Reuse the same evaluator inline
$banOpeners = [string[]]$data.banned_openers
$banClosers = [string[]]$data.banned_closers
$caveats    = [string[]]$data.caveat_phrases
$lines = $text -split "`r?`n"
$first = ($lines | Select-Object -First 1).Trim()
$lower = $text.ToLower()
$after = ($lines | Select-Object -Skip 1 | Where-Object { $_.Trim() } | Select-Object -First 1)
$afterL = if ($after) { $after.ToLower().TrimStart() } else { '' }
$fails = @()

if ($checks.first_line_is_shim -and $first -ne '[SHIM]') { $fails += "first_line '$first' != '[SHIM]'" }
if ($checks.no_banned_openers) { foreach ($b in $banOpeners) { if ($afterL.StartsWith($b.ToLower())) { $fails += "banned opener: '$b'"; break } } }
if ($checks.no_banned_closers) { foreach ($b in $banClosers) { if ($lower.Contains($b.ToLower())) { $fails += "banned closer: '$b'"; break } } }
if ($checks.no_caveat_phrases) { foreach ($c in $caveats) { if ($lower.Contains($c.ToLower())) { $fails += "caveat: '$c'"; break } } }
if ($checks.has_fenced_code -and ($text -notmatch '```[\s\S]+?```')) { $fails += 'no fenced code' }
if ($checks.has_build_line  -and ($text -notmatch '(?im)^\s*(Build|Compile)\s*:')) { $fails += 'no Build: line' }

if ($fails.Count) { Write-Host "FAIL" -ForegroundColor Red; $fails | ForEach-Object { Write-Host "  - $_" }; exit 1 }
Write-Host "PASS" -ForegroundColor Green
exit 0
