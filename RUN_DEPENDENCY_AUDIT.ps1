# Explicit opt-in: contacts npm advisory registry with package/version metadata.
# Does not install or upgrade dependencies, sign, deploy or print credentials.
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
node release_tools/production_engineering.cjs locks
if ($LASTEXITCODE -ne 0) { throw 'Lock metadata verification failed.' }
$failed = @()
foreach ($dir in @('.', 'functions')) {
  Push-Location $dir
  try {
    Write-Host "`n=== npm advisory audit: $dir ===" -ForegroundColor Cyan
    & npm.cmd audit --package-lock-only --ignore-scripts --audit-level=high --registry=https://registry.npmjs.org/ --fetch-retries=0 --fetch-timeout=30000
    if ($LASTEXITCODE -ne 0) { $failed += $dir }
  } finally { Pop-Location }
}
Write-Host '`nFlutter outdated is version information, not a vulnerability audit.'
& flutter pub outdated --no-dependency-overrides
if ($LASTEXITCODE -ne 0) { $failed += 'Flutter version review' }
if ($failed.Count -gt 0) { throw ('Audit blocked or findings need review: ' + ($failed -join ', ')) }
Write-Host 'Commands completed. Review all reported findings, Flutter/Gradle and Deno advisories separately; this is not release approval.'
