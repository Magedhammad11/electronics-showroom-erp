@echo off
rem ============================================================
rem  ERP - start the backend (API + WebSocket + queue worker)
rem  Requires: E:\almas-tools (portable PHP 8.3) and MySQL/MariaDB
rem ============================================================
set "PHP=E:\almas-tools\php\php.exe"
set "BACKEND=%~dp0backend"

if not exist "%PHP%" (
  echo [X] PHP not found at %PHP%
  echo     See RUN-AR.md - step 1.
  pause
  exit /b 1
)

rem --- Start MySQL from XAMPP if it is not already running ---
netstat -ano | findstr /R /C:":3306 .*LISTENING" >nul
if errorlevel 1 (
  if exist "C:\xampp\mysql\bin\mysqld.exe" (
    echo Starting MySQL from XAMPP...
    start "ERP MySQL" /MIN "C:\xampp\mysql\bin\mysqld.exe" --defaults-file=C:\xampp\mysql\bin\my.ini --standalone
    timeout /t 5 /nobreak >nul
  ) else (
    echo [X] MySQL is not running. Start it from XAMPP Control Panel, then run this file again.
    pause
    exit /b 1
  )
)

start "ERP API  - http://127.0.0.1:8000" /D "%BACKEND%\public" "%PHP%" -S 127.0.0.1:8000 ..\..\deploy\local\api-router.php
start "ERP WebSocket (Reverb) - port 8080" /D "%BACKEND%" "%PHP%" artisan reverb:start --host=127.0.0.1 --port=8080
start "ERP Queue worker" /D "%BACKEND%" "%PHP%" artisan queue:work --sleep=1

echo.
echo  Backend is starting in 3 windows. Keep them open while you use the app.
echo  API health check: http://127.0.0.1:8000/api/v1/health
echo.
timeout /t 4 /nobreak >nul
