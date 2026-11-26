$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$problems = 0

function Report([string]$msg) {
    Write-Output "PROBLEM: $msg"
    $script:problems++
}

# 1. XML / plist validity
$plists = Get-ChildItem -Path $root -Recurse -Filter *.plist
foreach ($f in $plists) {
    try {
        $null = [xml](Get-Content -Raw -Encoding UTF8 $f.FullName)
        Write-Output "OK plist: $($f.FullName.Substring($root.Length + 1))"
    } catch {
        Report "invalid XML in $($f.FullName): $($_.Exception.Message)"
    }
}

# 2. Bracket balance in sources
$sources = Get-ChildItem -Path $root -Recurse -Include *.m, *.h
foreach ($f in $sources) {
    $text = [System.IO.File]::ReadAllText($f.FullName)
    $stripped = [regex]::Replace($text, '/\*.*?\*/', '', 'Singleline')
    $stripped = [regex]::Replace($stripped, '//[^\n]*', '')
    $stripped = [regex]::Replace($stripped, '"(?:\\.|[^"\\])*"', '""')
    $stripped = [regex]::Replace($stripped, "'(?:\\.|[^'\\])*'", "''")

    $pairs = @{ '(' = ')'; '[' = ']'; '{' = '}' }
    $stack = New-Object System.Collections.Stack
    $bad = $false
    for ($i = 0; $i -lt $stripped.Length; $i++) {
        $c = [string]$stripped[$i]
        if ($pairs.ContainsKey($c)) {
            $stack.Push($c)
        } elseif ($c -eq ')' -or $c -eq ']' -or $c -eq '}') {
            if ($stack.Count -eq 0) {
                Report "unmatched '$c' in $($f.Name) at offset $i"
                $bad = $true
                break
            }
            $open = [string]$stack.Pop()
            if ($pairs[$open] -ne $c) {
                Report "mismatched '$open' vs '$c' in $($f.Name) at offset $i"
                $bad = $true
                break
            }
        }
    }
    if (-not $bad -and $stack.Count -ne 0) {
        Report "unclosed bracket in $($f.Name) (remaining: $($stack.Count))"
    }
    if (-not $bad -and $stack.Count -eq 0) {
        Write-Output "OK brackets: $($f.Name)"
    }
}

# 3. @interface / @implementation / @end balance
foreach ($f in $sources) {
    $text = [System.IO.File]::ReadAllText($f.FullName)
    $starts = ([regex]::Matches($text, '@(interface|implementation|protocol)\b')).Count
    $ends = ([regex]::Matches($text, '@end\b')).Count
    if ($starts -ne $ends) {
        Report "@interface/@implementation ($starts) != @end ($ends) in $($f.Name)"
    }
}

# 4. Every action in Root.plist must exist in the controller
$rootPlist = Join-Path $root 'layout\Library\PreferenceBundles\LingDongPrefs.bundle\Root.plist'
$controller = Join-Path $root 'prefs\LDRootListController.m'
if ((Test-Path $rootPlist) -and (Test-Path $controller)) {
    [xml]$xml = Get-Content -Raw -Encoding UTF8 $rootPlist
    $code = [System.IO.File]::ReadAllText($controller)
    foreach ($node in $xml.plist.dict.array.dict) {
        $children = @($node.ChildNodes)
        for ($i = 0; $i -lt ($children.Count - 1); $i++) {
            if ($children[$i].Name -eq 'key' -and $children[$i].InnerText -eq 'action') {
                $sel = $children[$i + 1].InnerText
                if ($code -notmatch [regex]::Escape($sel)) {
                    Report "action '$sel' not implemented in LDRootListController.m"
                } else {
                    Write-Output "OK action: $sel"
                }
            }
        }
    }
}

# 5. Tweak filter bundle id
$filter = Join-Path $root 'LingDong.plist'
if (Test-Path $filter) {
    [xml]$xml = Get-Content -Raw -Encoding UTF8 $filter
    $bundle = $xml.plist.dict.dict.array.string
    if ($bundle -ne 'com.apple.springboard') {
        Report "filter bundle is '$bundle'"
    } else {
        Write-Output "OK filter: $bundle"
    }
}

# 6. Makefile file list exists
$makefile = Join-Path $root 'Makefile'
$text = [System.IO.File]::ReadAllText($makefile)
$match = [regex]::Match($text, 'LingDong_FILES\s*=\s*(.+)')
if ($match.Success) {
    foreach ($name in ($match.Groups[1].Value -split '\s+')) {
        if ($name -and -not (Test-Path (Join-Path $root $name))) {
            Report "Makefile references missing file: $name"
        }
    }
    Write-Output "OK Makefile file list"
}

Write-Output "----"
if ($problems -eq 0) {
    Write-Output "ALL CHECKS PASSED"
} else {
    Write-Output "$problems PROBLEM(S)"
    exit 1
}
