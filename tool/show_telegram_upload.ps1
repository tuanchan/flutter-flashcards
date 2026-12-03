$ErrorActionPreference = 'Stop'
$publisherState = Join-Path $env:LOCALAPPDATA 'FlashCardsPublisher'
$publisherScript = Join-Path $PSScriptRoot 'telegram_release.py'
$publisherPidFile = Join-Path $publisherState 'watch.pid'
$watcher = $null
if (Test-Path -LiteralPath $publisherPidFile) {
    $watcherId = 0
    if ([int]::TryParse((Get-Content -LiteralPath $publisherPidFile -Raw).Trim(), [ref]$watcherId)) {
        $watcher = Get-CimInstance Win32_Process -Filter "ProcessId=$watcherId"
    }
}
if ($watcher -and $watcher.CommandLine -and
    $watcher.CommandLine.Contains($publisherScript) -and
    $watcher.CommandLine.Contains(' watch')) {
    Write-Host 'Following the background IPA uploader. Progress below is reported by the uploader.'
    Write-Host 'Published = upload complete. Close this window or press Ctrl+C to stop viewing; upload continues.'
    $uploadLog = Join-Path $publisherState 'upload.log'
    while (-not (Test-Path -LiteralPath $uploadLog)) { Start-Sleep -Seconds 1 }
    Get-Content -LiteralPath $uploadLog -Tail 20 -Wait
} else {
    $publisherPython = Join-Path $publisherState 'venv\Scripts\python.exe'
    & $publisherPython -u $publisherScript upload
    exit $LASTEXITCODE
}
