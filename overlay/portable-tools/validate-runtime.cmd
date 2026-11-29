@echo off
setlocal
if /i "%~1"=="--isolated" (
  set "PATH=%SystemRoot%\System32"
  set "DSH_PORTABLE_PATH_DONE="
)
set "ROOT=%~dp0..\"
call "%ROOT%env.cmd"
if errorlevel 1 goto fail
echo === Resolved tools ===
where node
if errorlevel 1 goto fail
where pnpm
if errorlevel 1 goto fail
where dsh
if errorlevel 1 goto fail
where powershell
if errorlevel 1 goto fail
where pwsh
if errorlevel 1 goto fail
where git
if errorlevel 1 goto fail
where bash
if errorlevel 1 goto fail
where python
if errorlevel 1 goto fail
where pip
if errorlevel 1 goto fail
where dotnet
if errorlevel 1 goto fail
echo === Versions ===
node --version
if errorlevel 1 goto fail
call pnpm --version
if errorlevel 1 goto fail
call dsh --version
if errorlevel 1 goto fail
powershell -NoLogo -NoProfile -Command "$PSVersionTable.PSVersion.ToString()"
if errorlevel 1 goto fail
git --version
if errorlevel 1 goto fail
bash -c "printf 'Bash: '; bash --version | head -n 1; printf 'Git in Bash: '; command -v git; printf 'Python in Bash: '; command -v python"
if errorlevel 1 goto fail
python -c "import os,sys,requests,yaml,jsonschema,dotenv,bs4,openpyxl,docx,pypdf; print('Python:',sys.version); print('Executable:',sys.executable); print('HOME:',os.environ['HOME']); print('DSH_HOME:',os.environ['DSH_HOME']); print('TEMP:',os.environ['TEMP']); print('Python imports: OK')"
if errorlevel 1 goto fail
call pip --version
if errorlevel 1 goto fail
dotnet --version
if errorlevel 1 goto fail
node -p "process.execPath + '\nDSH_HOME: ' + process.env.DSH_HOME"
if errorlevel 1 goto fail
pwsh -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%ROOT%portable-tools\validate-paths.ps1" -Root "%ROOT%."
if errorlevel 1 goto fail
pwsh -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%ROOT%portable-tools\validate-syntax.ps1" -Root "%ROOT%."
if errorlevel 1 goto fail
python -I "%ROOT%portable-tools\validate-skills.py" "%ROOT%.agents\skills" --summary
if errorlevel 1 goto fail
echo === Portable runtime validation passed ===
exit /b 0
:fail
echo [FAIL] Portable runtime validation failed with exit code %ERRORLEVEL%.
exit /b 1
