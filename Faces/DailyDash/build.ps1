<#
.SYNOPSIS
    Build, run in the simulator, or package the DailyDash watch face.
.EXAMPLE
    .\build.ps1                                  # build + run on fēnix 9 Pro 47mm in the simulator
.EXAMPLE
    .\build.ps1 -Task build -Device fr965        # release build to copy to a watch: bin\DailyDash-fr965.prg
.EXAMPLE
    .\build.ps1 -Task package                    # store package for all devices: bin\DailyDash.iq
.EXAMPLE
    .\build.ps1 -Task test                       # run the unit tests in the simulator
#>
param(
    [ValidateSet('run', 'build', 'package', 'test')]
    [string]$Task = 'run',
    [string]$Device = 'fenix9pro47mm',
    [string]$Key = (Join-Path $PSScriptRoot '..\..\keys\developer_key.der')
)
$ErrorActionPreference = 'Stop'

$sdk = (Get-Content (Join-Path $env:APPDATA 'Garmin\ConnectIQ\current-sdk.cfg') -Raw).Trim().TrimEnd('\')
$jungle = Join-Path $PSScriptRoot 'monkey.jungle'
$bin = Join-Path $PSScriptRoot 'bin'
if (-not (Test-Path $Key)) { throw "Developer key not found: $Key" }
New-Item -ItemType Directory -Force -Path $bin | Out-Null

# The single launcher icon is scaled per device; that warning and per-device progress are noise.
# Output goes straight to the host so compiler errors stay visible when the build fails.
function Invoke-MonkeyC([string[]]$Arguments) {
    & "$sdk\bin\monkeyc.bat" @Arguments 2>&1 | Where-Object { "$_" -notmatch 'launcher icon|^\d+ OUT OF \d+ DEVICES BUILT' } |
        ForEach-Object { Write-Host $_ }
    if ($LASTEXITCODE -ne 0) { throw "monkeyc failed with exit code $LASTEXITCODE" }
}

if ($Task -eq 'package') {
    Invoke-MonkeyC @('-e', '-r', '-w', '-f', $jungle, '-o', (Join-Path $bin 'DailyDash.iq'), '-y', $Key)
    return
}

$prg = Join-Path $bin "DailyDash-$Device.prg"
$modeArgs = @()
if ($Task -eq 'build') {
    # The build task makes the file that goes on a watch; the simulator tasks keep debug info.
    $modeArgs = @('-r')
}
if ($Task -eq 'test') {
    $prg = Join-Path $bin "DailyDash-test-$Device.prg"
    $modeArgs = @('-t')
}
Invoke-MonkeyC (@('-w', '-l', '3', '-d', $Device, '-f', $jungle, '-o', $prg, '-y', $Key) + $modeArgs)

if ($Task -eq 'run' -or $Task -eq 'test') {
    if (-not (Get-Process simulator -ErrorAction SilentlyContinue)) {
        Start-Process -FilePath "$sdk\bin\simulator.exe" -WorkingDirectory "$sdk\bin"
        Start-Sleep -Seconds 8
    }
    if ($Task -eq 'test') {
        & "$sdk\bin\monkeydo.bat" $prg $Device /t
    } else {
        & "$sdk\bin\monkeydo.bat" $prg $Device
    }
}
