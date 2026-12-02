@echo off
setlocal
chcp 65001 >nul
cd /d "%~dp0"
title Flutter - iPhone size on Windows l

where flutter >nul 2>nul
if errorlevel 1 (
  if exist "D:\FLUTTER\flutter\bin\flutter.bat" (
    set "PATH=D:\FLUTTER\flutter\bin;%PATH%"
  ) else (
    echo Khong tim thay Flutter. Hay them Flutter SDK vao PATH.
    pause
    exit /b 1
  )
)

if not exist "windows\runner\main.cpp" (
  echo Dang tao phan chay Windows...
  call flutter create --platforms=windows --no-pub .
  if errorlevel 1 goto :failed
)

echo Dang chay app Windows. Chon khung iPhone ngay trong giao dien.
set "APP_BUILD_MODE=--release"
if /i "%~1"=="debug" set "APP_BUILD_MODE=--debug"
echo Che do %APP_BUILD_MODE%. Dung runwindow.bat debug neu can hot reload.
call flutter run -d windows %APP_BUILD_MODE%
if errorlevel 1 goto :failed
exit /b 0

:failed
echo.
echo Khong chay duoc app. Xem loi o tren.
echo Neu thieu bo bien dich Windows, cai Visual Studio voi Desktop development with C++.
pause
exit /b 1
