@echo off
rem ============================================================
rem  ERP - serve the built web app at http://127.0.0.1:5000
rem  Run start-backend.bat first, and build-web.bat once.
rem ============================================================
set "PHP=E:\almas-tools\php\php.exe"

if not exist "%~dp0app\build\web\index.html" (
  echo [X] The web app is not built yet. Run build-web.bat first.
  pause
  exit /b 1
)

start "ERP Web App - http://127.0.0.1:5000" /D "%~dp0app\build\web" "%PHP%" -S 127.0.0.1:5000 ..\..\..\deploy\local\spa-router.php
timeout /t 2 /nobreak >nul
start "" http://127.0.0.1:5000
