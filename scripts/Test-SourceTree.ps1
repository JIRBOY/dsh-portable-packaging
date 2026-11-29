[CmdletBinding()]
param([string]$Root = '')
$ErrorActionPreference = 'Stop'
if (-not $Root) { $Root = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..')) }
$rootPath = [System.IO.Path]::GetFullPath($Root).TrimEnd('\', '/')
if (-not (Test-Path -LiteralPath $rootPath -PathType Container)) { throw "Repository root is missing: $rootPath" }
$gitDir = Join-Path $rootPath '.git'
$failed = 0
$checked = 0

function Fail([string]$Rule, [string]$RelativePath) {
  $script:failed++
  Write-Output ("FAIL  {0}  {1}" -f $Rule, $RelativePath)
}
function Relative([string]$FullName) {
  return $FullName.Substring($rootPath.Length).TrimStart('\', '/')
}

$bannedSegments = @(
  '\.git\', '\node_modules\', '\app\', '\desktop\', '\runtime\', '\release\', '\cache\',
  '\tmp\', '\logs\', '\shell-profile\', '\sessions\', '\storages\', '\_work\', '\_recovery\'
)
$bannedExtensions = @(
  '.exe', '.dll', '.asar', '.zip', '.7z', '.tgz', '.nupkg', '.msi', '.cab',
  '.png', '.jpg', '.jpeg', '.gif', '.ico', '.woff', '.woff2',
  '.pem', '.pfx', '.p12', '.key', '.bak', '.part', '.tmp'
)
$bannedNames = @('.env', '.credentials.yaml', 'cookies', 'local state')
$secretRules = @(
  @{ Rule = 'github-token'; Pattern = 'ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}' },
  @{ Rule = 'api-key'; Pattern = 'sk-[A-Za-z0-9_-]{20,}|AKIA[0-9A-Z]{16}' },
  @{ Rule = 'private-key'; Pattern = ('-----BEGIN ' + '(RSA |EC |OPENSSH )?PRIVATE KEY-----') },
  @{ Rule = 'url-token'; Pattern = '[?&]token=[A-Za-z0-9_-]{12,}' },
  @{ Rule = 'credential-url'; Pattern = 'https?://[^/\s:@]+:[^/\s@]+@[^/\s]+' },
  @{ Rule = 'generic-secret'; Pattern = '(?i)(api[_-]?key|secret|password)\s*[:=]\s*["'']?[A-Za-z0-9_\-]{24,}' },
  @{ Rule = 'local-user-path'; Pattern = '(?i)[A-Za-z]:\\(?:Users|Documents and Settings)\\[^\\\r\n]+' },
  @{ Rule = 'local-build-path'; Pattern = '(?i)[A-Za-z]:\\DSH-Portable\\(?:_work|_recovery|release|opensource|home|app|desktop|runtime)\\' }
)

$files = @(Get-ChildItem -LiteralPath $rootPath -Recurse -File -Force)
foreach ($file in $files) {
  $full = [System.IO.Path]::GetFullPath($file.FullName)
  if ($full.StartsWith($gitDir + [System.IO.Path]::DirectorySeparatorChar, [System.StringComparison]::OrdinalIgnoreCase)) { continue }
  $checked++
  $relative = Relative $full
  $normalized = '\' + $relative.Replace('/', '\')
  $lowerName = $file.Name.ToLowerInvariant()
  $extension = $file.Extension.ToLowerInvariant()

  if (($file.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) { Fail 'reparse-point' $relative; continue }
  foreach ($segment in $bannedSegments) {
    if ($normalized.IndexOf($segment, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) { Fail 'forbidden-directory' $relative; continue }
  }
  if ($extension -in $bannedExtensions) { Fail 'forbidden-file-type' $relative; continue }
  if ($lowerName -in $bannedNames) { Fail 'secret-like-file' $relative; continue }
  if ($file.Length -gt 4MB) { Fail 'oversized-file' $relative; continue }

  $bytes = [System.IO.File]::ReadAllBytes($full)
  $probe = if ($bytes.Length -gt 8192) { $bytes[0..8191] } else { $bytes }
  if (@($probe | Where-Object { $_ -eq 0 }).Count -gt 0) { Fail 'binary-content' $relative; continue }
  $text = [System.Text.Encoding]::UTF8.GetString($bytes)
  foreach ($rule in $secretRules) {
    if ([regex]::IsMatch($text, $rule.Pattern)) { Fail $rule.Rule $relative }
  }
}

$git = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if ($git -and (Test-Path -LiteralPath $gitDir -PathType Container)) {
  & $git.Source -C $rootPath diff --check | Out-Host
  if ($LASTEXITCODE -ne 0) { $failed++ }
  & $git.Source -C $rootPath diff --cached --check | Out-Host
  if ($LASTEXITCODE -ne 0) { $failed++ }
  $tracked = @(& $git.Source -C $rootPath ls-files)
  if ($LASTEXITCODE -ne 0) { $failed++ }
  foreach ($entry in $tracked) {
    if ($entry -match '(^|/)(node_modules|app|desktop|runtime|release|cache|tmp|logs|shell-profile|sessions|storages|_work|_recovery)(/|$)') {
      Fail 'tracked-dependency-path' $entry
    }
  }
} else {
  Write-Output 'SKIP  Git working-tree checks (git or .git is not available)'
}

Write-Output ''
Write-Output ("Checked {0} files; failures: {1}" -f $checked, $failed)
if ($failed -gt 0) { exit 1 }
Write-Output 'Source tree contains only text source/documentation and no scan-detectable credentials or local build paths.'
exit 0
