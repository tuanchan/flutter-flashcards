$ErrorActionPreference = 'Stop'
$publisherRoot = Split-Path $PSScriptRoot -Parent
$publisherState = Join-Path $env:LOCALAPPDATA 'FlashCardsPublisher'
$publisherPython = Join-Path $publisherState 'venv\Scripts\python.exe'
$publisherScript = Join-Path $PSScriptRoot 'telegram_release.py'
$publisherPidFile = Join-Path $publisherState 'watch.pid'
if (-not (Test-Path (Join-Path $publisherState 'telegram.dpapi'))) {
    throw 'Run setup_telegram.bat to connect Telegram first.'
}
if (Test-Path $publisherPidFile) {
    $existingPublisherId = [int](Get-Content $publisherPidFile)
    $existingPublisher = Get-CimInstance Win32_Process -Filter "ProcessId=$existingPublisherId"
    if ($existingPublisher -and $existingPublisher.CommandLine.Contains($publisherScript) -and
        $existingPublisher.CommandLine.Contains(' watch')) {
        Write-Output 'Telegram IPA watcher is already running.'
        exit 0
    }
}
$publisherProcess = Start-Process -FilePath $publisherPython `
    -ArgumentList @('-u', ('"' + $publisherScript + '"'), 'watch') `
    -WorkingDirectory $publisherRoot -WindowStyle Hidden -PassThru `
    -RedirectStandardOutput (Join-Path $publisherState 'upload.log') `
    -RedirectStandardError (Join-Path $publisherState 'upload-error.log')
Set-Content -LiteralPath $publisherPidFile -Value $publisherProcess.Id
Write-Output 'Telegram IPA watcher started without Chrome.'
