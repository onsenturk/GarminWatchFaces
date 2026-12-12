<#
.SYNOPSIS
    Build, run in the simulator, screenshot or package one of the dashboard faces.
.EXAMPLE
    .\build.ps1 -Face Rosso                          # debug build + run in the simulator
.EXAMPLE
    .\build.ps1 -Face Rosso -Task build              # release build for the watch: Rosso\bin\Rosso-fenix9pro47mm.prg
.EXAMPLE
    .\build.ps1 -Face Rosso -Task shot -Out r.png    # demo data, run and save a simulator screenshot
.EXAMPLE
    .\build.ps1 -Face Rosso -Task package            # store package: Rosso\bin\Rosso.iq
#>
param(
    [Parameter(Mandatory)] [string]$Face,
    [ValidateSet('run', 'build', 'shot', 'package')]
    [string]$Task = 'run',
    [string]$Device = 'fenix9pro47mm',
    [string]$Out,
    [string]$Key = (Join-Path $PSScriptRoot '..\keys\developer_key.der')
)
$ErrorActionPreference = 'Stop'

$sdk = (Get-Content (Join-Path $env:APPDATA 'Garmin\ConnectIQ\current-sdk.cfg') -Raw).Trim().TrimEnd('\')
$dir = Join-Path $PSScriptRoot $Face
$jungle = Join-Path $dir 'monkey.jungle'
if ($Task -eq 'shot') { $jungle += ';' + (Join-Path $PSScriptRoot '..\Shared\demo.jungle') }
$bin = Join-Path $dir 'bin'
New-Item -ItemType Directory -Force -Path $bin | Out-Null

function Invoke-MonkeyC([string[]]$Arguments) {
    & "$sdk\bin\monkeyc.bat" @Arguments 2>&1 | Where-Object { "$_" -notmatch 'launcher icon|^\d+ OUT OF \d+ DEVICES BUILT' } |
        ForEach-Object { Write-Host $_ }
    if ($LASTEXITCODE -ne 0) { throw "monkeyc failed with exit code $LASTEXITCODE" }
}

if ($Task -eq 'package') {
    Invoke-MonkeyC @('-e', '-r', '-w', '-f', $jungle, '-o', (Join-Path $bin "$Face.iq"), '-y', $Key)
    return
}

$prg = Join-Path $bin "$Face-$Device.prg"
$mode = if ($Task -eq 'run') { @() } else { @('-r') }
if ($Task -eq 'shot') { $prg = Join-Path $bin "$Face-demo-$Device.prg" }
Invoke-MonkeyC (@('-w', '-l', '2', '-d', $Device, '-f', $jungle, '-o', $prg, '-y', $Key) + $mode)
if ($Task -eq 'build') { return }

if (-not (Get-Process simulator -ErrorAction SilentlyContinue)) {
    throw 'Start the Connect IQ simulator first.'
}
if ($Task -eq 'run') {
    & "$sdk\bin\monkeydo.bat" $prg $Device
    return
}

$job = Start-Job { & "$using:sdk\bin\monkeydo.bat" $using:prg $using:Device }
Start-Sleep 14
Add-Type -AssemblyName System.Drawing
if (-not ('ShotWin' -as [type])) {
    Add-Type @'
using System; using System.Runtime.InteropServices;
public class ShotWin { [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
public struct RECT { public int L, T, R, B; } }
'@
}
$p = Get-Process simulator | Select-Object -First 1
$r = New-Object ShotWin+RECT
[ShotWin]::GetWindowRect($p.MainWindowHandle, [ref]$r) | Out-Null
$bmp = New-Object Drawing.Bitmap ($r.R - $r.L), ($r.B - $r.T)
$g = [Drawing.Graphics]::FromImage($bmp); $hdc = $g.GetHdc()
[ShotWin]::PrintWindow($p.MainWindowHandle, $hdc, 2) | Out-Null; $g.ReleaseHdc($hdc)
$bmp.Save($Out)
Stop-Job $job; Remove-Job $job -Force
