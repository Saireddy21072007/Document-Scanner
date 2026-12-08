@echo off
rem FinFlow AI - start the local development stack on Windows.
rem First run: creates the Python venv, installs packages, migrates the SQLite
rem database and seeds fictional demo data. Later runs just start the servers.
rem   run.bat          set up if needed, start API + web, open the browser
rem   run.bat setup    set up only, do not start anything

setlocal
cd /d "%~dp0"
set "ROOT=%CD%"
set "PY=%ROOT%\backend\.venv\Scripts\python.exe"

rem ---- prerequisites -------------------------------------------------------
where python >nul 2>&1 || (echo [x] Python 3.12+ is not on PATH. Install it from python.org. & goto fail)
where npm >nul 2>&1 || (echo [x] Node.js 20+ is not on PATH. Install it from nodejs.org. & goto fail)

rem ---- backend -------------------------------------------------------------
if not exist "%PY%" (
    echo [1/4] Creating Python virtual environment...
    python -m venv backend\.venv || goto fail
    echo       Installing backend packages ^(a few minutes the first time^)...
    "%PY%" -m pip install --disable-pip-version-check -q -r backend\requirements.lock || goto fail
) else (
    echo [1/4] Python environment found.
)

echo [2/4] Applying database migrations...
pushd backend
"%PY%" -m alembic upgrade head || (popd & goto fail)
popd

if not exist backend\.seed-credentials (
    echo       Seeding fictional demo data...
    "%PY%" scripts\seed_database.py || goto fail
)

rem ---- frontend ------------------------------------------------------------
if not exist frontend\node_modules (
    echo [3/4] Installing frontend packages...
    call npm --prefix frontend install || goto fail
) else (
    echo [3/4] Frontend packages found.
)

if /i "%~1"=="setup" (
    echo Setup complete. Run run.bat to start FinFlow AI.
    goto end
)

rem ---- start ---------------------------------------------------------------
echo [4/4] Starting servers...
call :listening 8000 && (
    echo       Port 8000 is already in use - assuming the API is running.
) || (
    start "FinFlow API (port 8000)" /d "%ROOT%" cmd /k ""%PY%" -m uvicorn app.main:app --app-dir backend --reload --port 8000"
)
call :listening 3000 && (
    echo       Port 3000 is already in use - assuming the web app is running.
) || (
    start "FinFlow Web (port 3000)" /d "%ROOT%" cmd /k "npm --prefix frontend run dev"
)

echo       Waiting for the web app...
for /l %%i in (1,1,60) do (
    call :listening 3000 && goto ready
    ping -n 3 127.0.0.1 >nul
)
echo [!] The web app did not start within 2 minutes. Check the "FinFlow Web" window.
goto fail

:ready
echo.
echo   FinFlow AI is running:  http://localhost:3000
echo   API docs:               http://127.0.0.1:8000/docs
echo   Demo logins:            backend\.seed-credentials
echo   Stop: close the two server windows.
echo.
start "" http://localhost:3000
goto end

:listening
netstat -ano | findstr /r /c:":%1 .*LISTENING" >nul
exit /b %errorlevel%

:fail
echo.
echo Setup or start failed - see the message above.
pause
exit /b 1

:end
endlocal
