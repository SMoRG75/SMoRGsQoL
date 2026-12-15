[CmdletBinding()]
param([string] $Lua)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$tests = @(Get-ChildItem -LiteralPath $PSScriptRoot -File -Filter '*.lua' | Sort-Object Name)
if (!$tests.Count) { throw 'No Lua tests found.' }
$prefix = @()
if ($Lua) {
    $runner = $Lua
} elseif ($env:OS -eq 'Windows_NT') {
    $native = Get-Command lua.exe -CommandType Application -ErrorAction SilentlyContinue
    if ($native) {
        $runner = $native.Source
    } else {
        $runner = 'wsl.exe'
        $binary = Get-Command lua -CommandType Application -ErrorAction SilentlyContinue
        if ($binary -and !$binary.Extension) {
            $linuxPath = & $runner --exec wslpath -a -u $binary.Source
            if ($LASTEXITCODE -ne 0) { throw 'Cannot resolve the Lua executable in WSL.' }
            $prefix = @('--exec', $linuxPath)
        } else {
            $prefix = @('--exec', 'lua')
        }
    }
} else {
    $runner = 'lua'
}
Push-Location -LiteralPath $root
try {
    $failed = @()
    foreach ($test in $tests) {
        Write-Host "Running $($test.Name)"
        & $runner @prefix "tests/$($test.Name)"
        if ($LASTEXITCODE -ne 0) { $failed += $test.Name }
    }
    if ($failed.Count) { throw "Failed Lua tests: $($failed -join ', ')" }
    Write-Host "Passed all $($tests.Count) Lua test files."
} finally {
    Pop-Location
}
