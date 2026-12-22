# Exercise -File argument binding offline, without loading the real VPN module.
$ErrorActionPreference = 'Stop'
$shell = if ($PSVersionTable.PSEdition -eq 'Desktop') { 'powershell.exe' } else { 'pwsh.exe' }
$exe = Join-Path $PSHOME $shell
$dir = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N'))
$script = Join-Path $dir 'nv.ps1'
$module = Join-Path $dir 'NordVpnCli.psm1'
$config = Join-Path $dir 'config.json'

New-Item -ItemType Directory -Path $dir | Out-Null
try {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'nv.ps1') -Destination $script
    Set-Content -LiteralPath $module -Value 'function Get-NordStatus { Write-Host "status stub" }'
    Set-Content -LiteralPath $config -Value '{"settings":{},"locations":{}}'

    $expected = & $exe -NoProfile -NonInteractive -File $script help
    if ($LASTEXITCODE -ne 0 -or ($expected -join "`n") -notmatch 'COMMANDS\.md') {
        throw 'Missing help text'
    }
    foreach ($flag in '-h', '--help') {
        $actual = & $exe -NoProfile -NonInteractive -File $script $flag
        if ($LASTEXITCODE -ne 0 -or ($actual -join "`n") -cne ($expected -join "`n")) {
            throw "$flag did not print the same text as help"
        }
    }
    $default = & $exe -NoProfile -NonInteractive -File $script
    if ($LASTEXITCODE -ne 0 -or ($default -join '') -ne 'status stub') {
        throw 'Expected status when no command is given'
    }
    Write-Host 'PASS: help, -h, --help and default status'
} finally {
    Remove-Item -LiteralPath $script, $module, $config -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $dir
}
