@echo off
setlocal
set "ROOT=%~dp0..\..\"
call "%ROOT%env.cmd"
"%VIRTUAL_ENV%\Scripts\python.exe" %*
set "RC=%ERRORLEVEL%"
endlocal & exit /b %RC%
