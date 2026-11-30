<#
  Wireless debugging helper for Aasha Saathi.

  Android 11+ (normal path):
    .\scripts\wireless_debug.ps1                       # prompts for pairing details
    .\scripts\wireless_debug.ps1 -Pair "192.168.31.20:37103" -Code 123456 -Connect "192.168.31.20:5555" -Run

  Android 10 or older (needs a one-time USB cable):
    .\scripts\wireless_debug.ps1 -UsbTcpip -Connect "192.168.31.20:5555" -Run
#>
param(
    [Alias("PairAddress")]
    [string]$Pair,
    [Alias("Code")]
    [string]$PairCode,
    [Alias("Connect")]
    [string]$ConnectAddress,
    [switch]$UsbTcpip,
    [switch]$Run,
    [string]$BackendUrl = "http://192.168.31.8:8000"
)

# adb writes routine messages ("daemon started successfully", etc.) to stderr;
# 'Stop' would treat those as fatal errors, so keep the default behaviour.
$ErrorActionPreference = "Continue"
Set-Location (Split-Path $PSScriptRoot -Parent)

$adb = Join-Path $env:LOCALAPPDATA "Android\Sdk\platform-tools\adb.exe"
if (-not (Test-Path $adb)) {
    throw "adb not found at $adb. Check ANDROID_HOME / SDK platform-tools."
}

# This machine has two adb copies (SDK and scrcpy). Kill every server so
# pairing and Flutter both talk to the same SDK adb instance.
# cmd /c keeps adb's "no server running" stderr from becoming a PowerShell error.
function Stop-AdbServer([string]$exe) {
    if (-not (Test-Path $exe)) { return }
    cmd /c "`"$exe`" kill-server >nul 2>&1" | Out-Null
}

Write-Host "Stopping existing adb servers..." -ForegroundColor Cyan
Get-Command adb -All -ErrorAction SilentlyContinue |
    Select-Object -ExpandProperty Source -Unique |
    ForEach-Object { Stop-AdbServer $_ }
Stop-AdbServer $adb

if ($UsbTcpip) {
    Write-Host "Plug the phone in with USB (USB debugging on), then press Enter." -ForegroundColor Yellow
    Read-Host | Out-Null
    & $adb devices -l
    & $adb tcpip 5555
    if (-not $ConnectAddress) {
        $ConnectAddress = Read-Host "Phone Wi-Fi IP (e.g. 192.168.31.20)"
    }
    if ($ConnectAddress -notmatch ":") {
        $ConnectAddress = "${ConnectAddress}:5555"
    }
} else {
    if (-not $Pair) {
        Write-Host "On the phone: Developer options > Wireless debugging > 'Pair device with pairing code'" -ForegroundColor Yellow
        $Pair = Read-Host "Pairing address shown on phone (e.g. 192.168.31.20:37103)"
    }
    if (-not $PairCode) {
        $PairCode = Read-Host "6-digit pairing code shown on phone"
    }
    & $adb pair $Pair $PairCode

    if (-not $ConnectAddress) {
        Write-Host "On the phone: look at the top of the Wireless debugging screen for IP:port" -ForegroundColor Yellow
        $ConnectAddress = Read-Host "Connection address (e.g. 192.168.31.20:5555)"
    }
}

Write-Host "Connecting to $ConnectAddress ..." -ForegroundColor Cyan
& $adb connect $ConnectAddress
& $adb devices -l

$device = (& $adb devices |
    Select-String -Pattern '^(\S+)\s+device\s*$' |
    ForEach-Object { $_.Matches[0].Groups[1].Value } |
    Where-Object { $_ -match ":" } |
    Select-Object -First 1)

if (-not $device) {
    Write-Warning "No wireless device is connected. Check Wi-Fi, pairing code, and the phone screen."
    return
}

Write-Host "Wireless device: $device" -ForegroundColor Green
flutter devices

if ($Run) {
    Write-Host "Launching app with BACKEND_URL=$BackendUrl" -ForegroundColor Cyan
    flutter run -d $device --dart-define=BACKEND_URL=$BackendUrl
} else {
    Write-Host "To launch: flutter run -d $device --dart-define=BACKEND_URL=$BackendUrl" -ForegroundColor Green
}
