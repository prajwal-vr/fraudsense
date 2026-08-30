# FraudSense — one-shot build + install + logcat for the iQOO 15.
#
# Prereqs (one-time):
#   1. Android SDK installed; NDK 27.0.12077973 present.
#   2. iQOO 15: Developer options -> USB debugging + Install via USB enabled,
#      plugged in, "Allow USB debugging" accepted.
#   3. (For real verdicts) a Gemma .task model pushed to the device:
#        adb shell mkdir -p /data/local/tmp/llm
#        adb push your-model.task /data/local/tmp/llm/gemma.task
#      Without it, a DEBUG build uses the [DEV] heuristic so the flow still works.
#
# Usage:  powershell -ExecutionPolicy Bypass -File run_on_iqoo.ps1

$ErrorActionPreference = "Stop"
$puro = "$env:USERPROFILE\.puro\bin\puro.bat"
$adb  = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
$root = $PSScriptRoot
$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"

Write-Host "== Connected devices ==" -ForegroundColor Cyan
& $adb devices -l

Write-Host "`n== Building debug APK ==" -ForegroundColor Cyan
Push-Location $root
try {
    & $puro flutter build apk --debug
    if ($LASTEXITCODE -ne 0) { throw "flutter build failed (exit $LASTEXITCODE)" }

    $apk = Join-Path $root "build\app\outputs\flutter-apk\app-debug.apk"
    if (-not (Test-Path $apk)) { throw "APK not found at $apk" }

    Write-Host "`n== Installing to device ==" -ForegroundColor Cyan
    & $adb install -r $apk
    if ($LASTEXITCODE -ne 0) { throw "adb install failed (exit $LASTEXITCODE)" }

    Write-Host "`n== Launching app ==" -ForegroundColor Cyan
    & $adb shell monkey -p com.fraudsense.app -c android.intent.category.LAUNCHER 1 | Out-Null

    Write-Host "`n== Streaming logs (Ctrl+C to stop) ==" -ForegroundColor Cyan
    & $adb logcat -c
    & $adb logcat | Select-String "fraudsense|Classifier|MediaPipe|flutter|AndroidRuntime|mlkit|tts|DevHeuristic"
}
finally {
    Pop-Location
}
