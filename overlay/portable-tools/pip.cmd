@echo off
setlocal
set "ROOT=%~dp0..\"
call "%ROOT%env.cmd"
"%VIRTUAL_ENV%\Scripts\python.exe" -I -m pip --cache-dir "%ROOT%cache\pip" %*
set "RC=%ERRORLEVEL%"
endlocal & exit /b %RC%
