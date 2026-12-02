@echo off
setlocal
cd /d "%~dp0"
set "PUBLISH_PYTHON=%LOCALAPPDATA%\FlashCardsPublisher\venv\Scripts\python.exe"
if not exist "%PUBLISH_PYTHON%" (
  echo Run setup_telegram.bat first.
  pause
  exit /b 1
)
if /i "%~1"=="watch" (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tool\start_telegram_watch.ps1"
) else (
  "%PUBLISH_PYTHON%" "%~dp0tool\telegram_release.py" upload
)
if errorlevel 1 pause
