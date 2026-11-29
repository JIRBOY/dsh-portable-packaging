@echo off
setlocal
set "ROOT=%~dp0..\..\"
call "%ROOT%env.cmd"
cd /d "%ROOT%"
set "LANG=C"
set "LC_ALL=C"
"%DSH_BASH%" -i
