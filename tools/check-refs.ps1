#requires -Version 5
# Validate reference headers: required front-matter (requires:/unlocks:), no cycles,
# and every RE example in SKILL.md cites at least one primitives.md symbol.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$refDir = Join-Path $root 'skills\game-re\references'
$files = Get-ChildItem $refDir -Filter '*.md'
$graph = @{}
$errors = @()

foreach ($f in $files) {
    $t = Get-Content $f.FullName -Raw
    $req = [Regex]::Match($t, '(?m)^<!--\s*requires:\s*([^\s-][^\n]*?)\s*-->')
    $unl = [Regex]::Match($t, '(?m)^<!--\s*unlocks:\s*([^\s-][^\n]*?)\s*-->')
    if (-not $req.Success) { $errors += "$($f.Name): missing <!-- requires: ... --> header" }
    if (-not $unl.Success) { $errors += "$($f.Name): missing <!-- unlocks: ... --> header" }
    $deps = if ($req.Success) { $req.Groups[1].Value -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne 'none' } } else { @() }
    $graph[$f.Name] = $deps
}

function Has-Cycle($node, $seen, $path) {
    if ($seen.ContainsKey($node)) { return $seen[$node] }
    if ($path -contains $node) { return $true }
    $seen[$node] = $false
    foreach ($d in $graph[$node]) {
        if ($graph.ContainsKey($d) -and (Has-Cycle $d $seen ($path + $node))) { $seen[$node] = $true; return $true }
    }
    return $false
}
$seen = @{}
foreach ($n in $graph.Keys) { if (Has-Cycle $n $seen @()) { $errors += "cycle involving $n" } }

$primPath = Join-Path $refDir 'primitives.md'
$primSyms = @()
if (Test-Path $primPath) {
    $primSyms = [Regex]::Matches((Get-Content $primPath -Raw), '(?m)^\s*(?:template[^\n]*\n\s*)?(?:[A-Za-z_][\w<>:]*\s+)?([A-Za-z_]\w+)\s*\(') | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique
}
$skillPath = Join-Path $root 'skills\game-re\SKILL.md'
if ((Test-Path $skillPath) -and ($primSyms.Count -gt 0)) {
    $examples = [Regex]::Matches((Get-Content $skillPath -Raw), '(?s)<example>(.*?)</example>')
    $idx = 0
    foreach ($m in $examples) {
        $idx++
        $hit = $false
        foreach ($s in $primSyms) { if ($m.Value -match "\b$s\b") { $hit = $true; break } }
        if (-not $hit) { $errors += "SKILL.md example #$idx cites no primitives.md symbol" }
    }
}

# expires_after check: warn on stale pages (ac/exec landscape, blocklist etc.)
$today = Get-Date
foreach ($f in $files) {
    $t = Get-Content $f.FullName -Raw
    $m = [Regex]::Match($t, '(?m)^<!--\s*expires_after:\s*(\d{4}-\d{2}(?:-\d{2})?)\s*-->')
    if ($m.Success) {
        $raw = $m.Groups[1].Value
        $date = if ($raw.Length -eq 7) { [datetime]::ParseExact("$raw-01",'yyyy-MM-dd',$null) } else { [datetime]::ParseExact($raw,'yyyy-MM-dd',$null) }
        if ($date -lt $today) {
            $errors += "$($f.Name): expired $raw - re-verify facts, bump marker"
        }
    }
}

if ($errors.Count) {
    Write-Host 'check-refs FAIL' -ForegroundColor Red
    $errors | ForEach-Object { Write-Host "  - $_" }
    exit 1
}
Write-Host 'check-refs OK' -ForegroundColor Green
exit 0
