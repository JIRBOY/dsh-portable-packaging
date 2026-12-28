[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)][string]$KernelRoot,
  [string]$BackupRoot = '',
  [switch]$Apply
)
$ErrorActionPreference = 'Stop'

$repoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..')).TrimEnd('\', '/')
$target = [System.IO.Path]::GetFullPath($KernelRoot).TrimEnd('\', '/')
$patch = Join-Path $repoRoot 'patches\kernel-v0.4.3\portable-enhancements.patch'
$runtimePatch = Join-Path $repoRoot 'patches\dsh-0.4.0\verify-shell-1.89.1.patch'
$overlay = Join-Path $repoRoot 'overlay'

if (-not (Test-Path -LiteralPath $target -PathType Container)) { throw "KernelRoot does not exist: $target" }
if (-not (Test-Path -LiteralPath $patch -PathType Leaf)) { throw "Patch is missing: $patch" }
if (-not (Test-Path -LiteralPath $runtimePatch -PathType Leaf)) { throw "Runtime patch is missing: $runtimePatch" }
if (-not (Test-Path -LiteralPath $overlay -PathType Container)) { throw "Overlay is missing: $overlay" }
$targetPrefix = $target + [System.IO.Path]::DirectorySeparatorChar
if ($target -eq $repoRoot -or $targetPrefix.StartsWith($repoRoot + [System.IO.Path]::DirectorySeparatorChar, [System.StringComparison]::OrdinalIgnoreCase)) {
  throw 'Refusing to apply the overlay inside the source repository.'
}
$git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $git) { throw 'Git is required to apply the pinned source patch.' }

$manifestPath = Join-Path $target 'shell-version.json'
if (-not (Test-Path -LiteralPath $manifestPath)) { throw 'Target is not a DSH Portable Kernel tree: shell-version.json is missing.' }
$manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
if ([string]$manifest.shellVersion -ne '0.4.3') {
  throw "This overlay is pinned to kernel 0.4.3; target reports $($manifest.shellVersion)."
}

# Refuse to patch a tree that already contains local edits to any touched source file.
$patchFiles = @(
  'dsh-portable.ps1',
  'env.cmd',
  'preflight.cmd',
  'tools\verify-shell.mjs',
  'home\cordis.patch.yml'
)
foreach ($relative in $patchFiles) {
  $file = Join-Path $target $relative
  if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Target file is missing: $relative" }
  $expected = [string]$manifest.files.($relative.Replace('\', '/'))
  if (-not $expected) { throw "The upstream manifest has no hash for $relative." }
  $actual = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
  if ($actual -ne $expected.ToLowerInvariant()) {
    throw "Target file differs from pristine kernel v0.4.3: $relative. Apply the overlay to a fresh upstream tree."
  }
}

# Only text source files are accepted. This also prevents a future accidental
# commit from being copied into a build tree as an executable payload.
$allowedExtensions = @('.cmd', '.ps1', '.py', '.txt', '.ini', '.json', '.config', '.mjs')
$overlayFiles = @(
  Get-ChildItem -LiteralPath (Join-Path $overlay 'portable-tools') -Recurse -File -Force
  Get-ChildItem -LiteralPath (Join-Path $overlay 'portable-config') -Recurse -File -Force
  Get-ChildItem -LiteralPath (Join-Path $overlay 'tools') -Recurse -File -Force
)
if (-not $overlayFiles.Count) { throw 'The overlay contains no files.' }
foreach ($file in $overlayFiles) {
  $full = [System.IO.Path]::GetFullPath($file.FullName)
  if (-not $full.StartsWith($overlay + [System.IO.Path]::DirectorySeparatorChar, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Overlay file escapes its root: $($file.FullName)"
  }
  if ($file.Extension.ToLowerInvariant() -notin $allowedExtensions) { throw "Unsupported overlay file type: $($file.FullName)" }
  if ($file.Length -gt 4MB) { throw "Overlay file is unexpectedly large: $($file.FullName)" }
}

Write-Output "Kernel:  $target"
Write-Output "Patch:   $patch"
Write-Output "Runtime: $runtimePatch"
Write-Output "Overlay: $($overlayFiles.Count) text files"
foreach ($file in $overlayFiles) {
  Write-Output ("  " + $file.FullName.Substring($overlay.Length + 1))
}

& $git.Source -C $target apply --check --whitespace=error $patch
if ($LASTEXITCODE -ne 0) { throw 'git apply --check failed; the target is not a clean, compatible v0.4.3 tree.' }
& $git.Source -C $target apply --check --whitespace=error $runtimePatch
if ($LASTEXITCODE -ne 0) { throw 'Runtime patch check failed; apply the kernel overlay to a clean v0.4.3 tree first.' }

if (-not $Apply) {
  Write-Output ''
  Write-Output 'DRY RUN: no files changed. Re-run with -Apply to patch and copy the overlay.'
  exit 0
}

if (-not $BackupRoot) {
  $parent = Split-Path -Parent $target
  $leaf = Split-Path -Leaf $target
  $BackupRoot = Join-Path $parent ($leaf + '.overlay-backup-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
}
$backup = [System.IO.Path]::GetFullPath($BackupRoot).TrimEnd('\', '/')
if ($backup -eq $target -or $backup.StartsWith($targetPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
  throw 'BackupRoot must be outside the kernel tree.'
}
if (Test-Path -LiteralPath $backup) { throw "BackupRoot already exists: $backup" }
New-Item -ItemType Directory -Path $backup -Force | Out-Null

$patched = @()
foreach ($relative in $patchFiles) {
  $source = Join-Path $target $relative
  $destination = Join-Path $backup $relative
  New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
  Copy-Item -LiteralPath $source -Destination $destination
  $patched += $relative
}
$copied = @()

& $git.Source -C $target apply --whitespace=error $patch
if ($LASTEXITCODE -ne 0) {
  throw "git apply failed. The pre-change files are recoverable from: $backup"
}
& $git.Source -C $target apply --whitespace=error $runtimePatch
if ($LASTEXITCODE -ne 0) {
  throw "Runtime patch failed after the kernel patch. The pre-change files are recoverable from: $backup"
}

# The patch itself is LF, while the .cmd files must remain CRLF. git apply may
# materialize LF source as CRLF under a Windows autocrlf setting, so restore the
# byte-level line endings used by the verified build for the non-CMD sources.
$lfFiles = @(
  'dsh-portable.ps1',
  'tools\verify-shell.mjs',
  'home\cordis.patch.yml'
)
foreach ($relative in $lfFiles) {
  $file = Join-Path $target $relative
  $bytes = [System.IO.File]::ReadAllBytes($file)
  $out = New-Object System.Collections.Generic.List[byte]
  for ($i = 0; $i -lt $bytes.Length; $i++) {
    if ($bytes[$i] -eq 13 -and ($i + 1) -lt $bytes.Length -and $bytes[$i + 1] -eq 10) { continue }
    $out.Add($bytes[$i])
  }
  [System.IO.File]::WriteAllBytes($file, $out.ToArray())
}

# Copy the independent tools/config only after the patch has applied cleanly, so
# a rejected patch cannot leave a half-installed overlay behind.
foreach ($file in $overlayFiles) {
  $relative = $file.FullName.Substring($overlay.Length + 1)
  $destination = Join-Path $target $relative
  if (Test-Path -LiteralPath $destination) {
    $backupFile = Join-Path $backup $relative
    New-Item -ItemType Directory -Path (Split-Path -Parent $backupFile) -Force | Out-Null
    Copy-Item -LiteralPath $destination -Destination $backupFile
  }
  New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
  Copy-Item -LiteralPath $file.FullName -Destination $destination
  $copied += $relative
}

$record = [ordered]@{
  appliedAt = (Get-Date).ToString('o')
  kernel = $target
  patch = 'portable-enhancements.patch'
  runtimePatch = 'verify-shell-1.89.1.patch'
  patched = $patched
  overlay = $copied
}
$record | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath (Join-Path $backup 'overlay-backup.json') -Encoding UTF8

Write-Output ''
Write-Output "Applied kernel patch, DSH 0.4.0 runtime patch, and $($copied.Count) overlay files."
Write-Output "Recovery copy: $backup"
Write-Output 'Next: bootstrap official dependencies on a networked build machine, then run its self-checks.'
