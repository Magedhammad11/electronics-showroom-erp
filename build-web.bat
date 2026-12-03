@echo off
rem ============================================================
rem  ERP - build the Flutter Web app against the local backend
rem  Reads REVERB_APP_KEY from backend\.env
rem ============================================================
set "KEY="
for /f "tokens=1,* delims==" %%a in ('findstr /b /c:"REVERB_APP_KEY=" "%~dp0backend\.env"') do set "KEY=%%b"
if "%KEY%"=="" (
  echo [X] REVERB_APP_KEY not found in backend\.env
  pause
  exit /b 1
)

cd /d "%~dp0app"
call flutter pub get
rem --no-tree-shake-icons: Flutter's icon tool cannot write to a folder with Arabic characters
call flutter build web --release --no-tree-shake-icons ^
  --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1 ^
  --dart-define=WS_HOST=127.0.0.1 ^
  --dart-define=WS_PORT=8080 ^
  --dart-define=WS_SCHEME=ws ^
  --dart-define=REVERB_APP_KEY=%KEY%
if errorlevel 1 (
  echo [X] Build failed.
  pause
  exit /b 1
)
echo.
echo  Done. Now run start-app.bat
pause
