@echo off
setlocal
set "ROOT=%~dp0..\..\"
if /I "%~1"=="web" goto web
if /I "%~1"=="menu" goto menu
if /I "%~1"=="check" goto check
if /I "%~1"=="desktop" goto desktop
goto desktop

:desktop
call "%ROOT%start-desktop.cmd"
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" (
  echo.
  echo [DSH] Desktop launcher failed with exit %RC%.
  echo [DSH] Run preflight.cmd or this file with "menu" for diagnostics.
  pause
)
endlocal & exit /b %RC%

:web
shift
call "%ROOT%start-web.cmd" %*
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" (
  echo.
  echo [DSH] Web launcher exited with %RC%.
  pause
)
endlocal & exit /b %RC%

:menu
call "%ROOT%preflight.cmd"
set "RC=%ERRORLEVEL%"
endlocal & exit /b %RC%

:check
call "%ROOT%portable-tools\validate-runtime.cmd" --isolated
set "RC=%ERRORLEVEL%"
endlocal & exit /b %RC%
