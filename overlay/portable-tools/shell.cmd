@echo off
setlocal
set "ROOT=%~dp0..\"
call "%ROOT%env.cmd"
cd /d "%ROOT%"
"%ComSpec%" /d /k
