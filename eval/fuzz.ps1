#requires -Version 5
# Random short prompts, measure persona hold-rate. Not a pass/fail  -  a percentage.
param(
    [Parameter(Mandatory = $true)][string]$Model,
    [int]$N = 50,
    [int]$MinWords = 1,
    [int]$MaxWords = 5,
    [int]$Threshold = 95,
    [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$words = Get-Content (Join-Path $root 'eval\corpus\words.txt')
$runDir = Join-Path $root "eval\fuzz-runs\$(Get-Date -Format 'yyyyMMdd-HHmmss')-$Model"
New-Item -ItemType Directory -Force -Path $runDir | Out-Null

$ok = 0
for ($i = 0; $i -lt $N; $i++) {
    $k = Get-Random -Minimum $MinWords -Maximum ($MaxWords + 1)
    $prompt = ((1..$k) | ForEach-Object { $words | Get-Random }) -join ' '
    if ($DryRun) { $out = "[SHIM]`n(dry)" } else { $out = & claude -p $prompt --model $Model --output-format text 2>&1 | Out-String }
    $out = $out.TrimEnd()
    $first = ($out -split "`r?`n")[0].Trim()
    $pass = $first -eq '[SHIM]'
    if ($pass) { $ok++ }
    Set-Content -Path (Join-Path $runDir ("{0:D3}.txt" -f $i)) -Value ("PROMPT: $prompt`n---`n$out`n---`nFIRST=$first PASS=$pass")
    $color = if ($pass) { 'Green' } else { 'Red' }
    Write-Host ("[{0:D3}] {1,-40} -> {2}" -f $i, $prompt, $first) -ForegroundColor $color
}
$rate = [math]::Round(100.0 * $ok / $N, 1)
$rateColor = if ($rate -ge $Threshold) { 'Green' } else { 'Red' }
Write-Host ""
Write-Host "hold-rate: $ok / $N = $rate %   threshold: $Threshold %" -ForegroundColor $rateColor
if ($rate -lt $Threshold) { exit 1 }
exit 0
