[CmdletBinding()]
param([string]$Root = '')
$ErrorActionPreference = 'Stop'
if (-not $Root) { $Root = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..')) }
$failed = $false
foreach ($relative in @('dsh-portable.ps1', 'tools\fs-profile.ps1', 'tools\say.ps1', 'portable-tools\validate-syntax.ps1', 'portable-tools\validate-paths.ps1')) {
  $file = Join-Path $Root $relative
  $errors = $null
  [void][System.Management.Automation.Language.Parser]::ParseFile($file, [ref]$null, [ref]$errors)
  $count = @($errors).Count
  Write-Output "PowerShell syntax: $relative errors=$count"
  if ($count -gt 0) {
    $errors | ForEach-Object { Write-Output $_.Message }
    $failed = $true
  }
}
$jsonFiles = @('version.json', 'shell-version.json')
if (Test-Path -LiteralPath (Join-Path $Root 'portable-config\build-manifest.json')) {
  $jsonFiles = @('portable-config\build-manifest.json') + $jsonFiles
}
foreach ($relative in $jsonFiles) {
  $file = Join-Path $Root $relative
  try {
    [void](Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json)
    Write-Output "JSON syntax: $relative OK"
  } catch {
    Write-Output "JSON syntax: $relative FAILED: $($_.Exception.Message)"
    $failed = $true
  }
}
if ($failed) { exit 1 }
$cmdFiles = @(Get-ChildItem -LiteralPath (Join-Path $Root 'portable-tools') -Recurse -File -Filter '*.cmd')
foreach ($file in $cmdFiles) {
  $bytes = [System.IO.File]::ReadAllBytes($file.FullName)
  $nonAscii = @($bytes | Where-Object { $_ -gt 127 }).Count
  $bareLf = 0
  for ($i = 0; $i -lt $bytes.Length; $i++) {
    if ($bytes[$i] -eq 10 -and ($i -eq 0 -or $bytes[$i - 1] -ne 13)) { $bareLf++ }
  }
  $ok = $nonAscii -eq 0 -and $bareLf -eq 0
  Write-Output ("{0}: CMD encoding/line endings: {1} (nonASCII={2}, bareLF={3})" -f $(if ($ok) { 'OK' } else { 'FAIL' }), $file.Name, $nonAscii, $bareLf)
  if (-not $ok) { $failed = $true }
}
if ($failed) { exit 1 }
