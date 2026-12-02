param(
    [string]$Target = "192.168.10.20:38151",
    [int]$DurationSeconds = 15
)

$adb = (Resolve-Path ".\Tools\platform-tools\adb.exe").Path
Write-Host "Connecting to $Target..."
& $adb connect $Target

$deviceCheck = & $adb devices
Write-Host $deviceCheck

if ($deviceCheck -notmatch "$Target\s+device") {
    Write-Warning "Device is not connected as 'device'. Current status may be offline or unauthorized."
    exit 1
}

Write-Host "Clearing logcat buffer..."
& $adb -s $Target logcat -c

Write-Host "Recording errors (*:E) for $DurationSeconds seconds into crash_log.txt..."
$proc = Start-Process -FilePath $adb -ArgumentList "-s", $Target, "logcat", "-v", "time", "*:E" -RedirectStandardOutput "crash_log.txt" -PassThru -NoNewWindow

Start-Sleep -Seconds $DurationSeconds

if (-not $proc.HasExited) {
    Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
}

Write-Host "Stopped recording. Analyzing crash_log.txt for fatal errors..."

if (Test-Path "crash_log.txt") {
    $matches = Get-Content "crash_log.txt" | Select-String -Pattern "FATAL EXCEPTION|AndroidRuntime|SIGSEGV|SIGABRT"
    if ($matches) {
        Write-Host "=== CRASH / FATAL LOGS FOUND ===" -ForegroundColor Red
        $matches | ForEach-Object { $_.Line }
    } else {
        Write-Host "No FATAL EXCEPTION, AndroidRuntime, SIGSEGV, or SIGABRT entries found." -ForegroundColor Green
    }
} else {
    Write-Warning "crash_log.txt was not created."
}
