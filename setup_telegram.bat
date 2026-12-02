@echo off
setlocal
cd /d "%~dp0"
set "TASK_PYTHON=%LOCALAPPDATA%\Programs\Python\Python311\python.exe"
set "PUBLISH_PYTHON=%LOCALAPPDATA%\FlashCardsPublisher\venv\Scripts\python.exe"
if not exist "%PUBLISH_PYTHON%" (
  "%TASK_PYTHON%" -m venv "%LOCALAPPDATA%\FlashCardsPublisher\venv"
  if errorlevel 1 goto failed
)
"%PUBLISH_PYTHON%" -m pip install "Telethon==1.45.0"
if errorlevel 1 goto failed
"%PUBLISH_PYTHON%" "%~dp0tool\telegram_release.py" setup
if errorlevel 1 goto failed
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tool\start_telegram_watch.ps1"
if errorlevel 1 goto failed
echo Connected. New IPA files will be uploaded automatically while the watcher is running.
pause
exit /b 0
:failed
echo Telegram setup was not completed. No IPA was sent.
pause
exit /b 1
