[CmdletBinding()]
param([Parameter(Mandatory = $true)][string]$Root)
$ErrorActionPreference = 'Stop'
$rootPath = [System.IO.Path]::GetFullPath($Root).TrimEnd('\', '/')
$prefix = $rootPath + [System.IO.Path]::DirectorySeparatorChar
$failed = $false

function Assert-UnderRoot([string]$Name, [string]$Path) {
  $ok = $Path -and ([System.IO.Path]::GetFullPath($Path).StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase))
  Write-Output ("{0}: {1} = {2}" -f ($(if ($ok) { 'OK' } else { 'FAIL' }), $Name, $Path))
  if (-not $ok) { $script:failed = $true }
}

Write-Output "Portable root: $rootPath"
Assert-UnderRoot 'PowerShell process' (Get-Process -Id $PID).Path
Assert-UnderRoot 'PSHOME' $PSHOME
foreach ($name in @('node', 'pnpm', 'dsh', 'powershell', 'pwsh', 'git', 'bash', 'python', 'pip', 'dotnet')) {
  $command = Get-Command $name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
  if (-not $command) {
    Write-Output "FAIL: command $name not found"
    $script:failed = $true
  } else {
    Assert-UnderRoot "command $name" $command.Path
  }
}
foreach ($name in @('HOME', 'APPDATA', 'LOCALAPPDATA', 'DSH_HOME', 'DSH_AGENTS_HOME', 'DSH_PNPM_STORE', 'DSH_STAGE', 'DSH_PORTABLE_WORKSPACE_ROOT', 'TMP', 'TEMP', 'XDG_CONFIG_HOME', 'XDG_CACHE_HOME', 'VIRTUAL_ENV', 'PIP_CACHE_DIR', 'PIP_CONFIG_FILE', 'DOTNET_ROOT', 'DOTNET_CLI_HOME', 'NUGET_PACKAGES', 'NUGET_HTTP_CACHE_PATH', 'NUGET_PLUGINS_CACHE_PATH', 'DSH_POWERSHELL', 'DSH_BASH', 'GIT_CONFIG_GLOBAL')) {
  Assert-UnderRoot "env $name" ([Environment]::GetEnvironmentVariable($name))
}
foreach ($pair in @(@('GIT_CONFIG_NOSYSTEM', '1'), @('MSYS2_PATH_TYPE', 'inherit'), @('PYTHONNOUSERSITE', '1'), @('DOTNET_CLI_TELEMETRY_OPTOUT', '1'), @('POWERSHELL_TELEMETRY_OPTOUT', '1'))) {
  $actual = [Environment]::GetEnvironmentVariable($pair[0])
  $ok = $actual -eq $pair[1]
  Write-Output ("{0}: env {1} = {2}" -f ($(if ($ok) { 'OK' } else { 'FAIL' }), $pair[0], $actual))
  if (-not $ok) { $script:failed = $true }
}
if ($failed) { exit 1 }
$agentsHome = [System.IO.Path]::GetFullPath((Join-Path $rootPath '.agents'))
$agentsEnv = [Environment]::GetEnvironmentVariable('DSH_AGENTS_HOME')
$agentsOk = $false
if ($agentsEnv) {
  $agentsOk = [string]::Equals($agentsHome, [System.IO.Path]::GetFullPath($agentsEnv), [System.StringComparison]::OrdinalIgnoreCase)
}
Write-Output ("{0}: DSH_AGENTS_HOME maps to portable .agents" -f $(if ($agentsOk) { 'OK' } else { 'FAIL' }))
if (-not $agentsOk) { $failed = $true }
$skillRoot = Join-Path $agentsHome 'skills'
$skills = @(Get-ChildItem -LiteralPath $skillRoot -Directory -ErrorAction SilentlyContinue)
$manifests = @(Get-ChildItem -LiteralPath $skillRoot -Recurse -File -Filter 'SKILL.md' -ErrorAction SilentlyContinue)
$skillsOk = $skills.Count -gt 0 -and $manifests.Count -gt 0
Write-Output ("{0}: skill library: {1} top-level directories, {2} SKILL.md files" -f $(if ($skillsOk) { 'OK' } else { 'FAIL' }), $skills.Count, $manifests.Count)
if (-not $skillsOk) { $failed = $true }
if ($failed) { exit 1 }
Write-Output 'All resolved tools, redirected paths and the skill library are inside the portable root.'
