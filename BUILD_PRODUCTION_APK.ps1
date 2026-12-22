# Public-release build is intentionally separate from the unchanged private test builder.
# Do not run until staging/device testing and release acceptance are reviewed.
param([Parameter(Mandatory=$true)][switch]$ReleaseApproved)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if (!$ReleaseApproved) { throw 'Explicit release approval required.' }
if ($env:WASTEALTH_PRODUCTION_SIGNING) { throw 'Unexpected inherited production signing mode.' }
if (!(Test-Path -LiteralPath .\android\key.properties -PathType Leaf)) { throw 'Configure private Android signing locally first.' }
node release_tools/production_engineering.cjs inspect production
if ($LASTEXITCODE -ne 0) { throw 'Production target/signing preflight blocked.' }
# Human evidence remains mandatory; the script never certifies the release.
if ((Read-Host 'Confirm reviewed staging/device evidence and signing continuity: type BUILD-PRODUCTION') -cne 'BUILD-PRODUCTION') { throw 'Cancelled.' }
$env:WASTEALTH_PRODUCTION_SIGNING = '1'
try {
    flutter pub get --enforce-lockfile
    if ($LASTEXITCODE -ne 0) { throw 'Frozen dependency resolution failed.' }
    flutter analyze --no-pub
    if ($LASTEXITCODE -ne 0) { throw 'Analyzer blocked build.' }
    flutter build apk --release --no-pub --dart-define-from-file=wastealth.public.json
    if ($LASTEXITCODE -ne 0) { throw 'Production APK build failed.' }
    Write-Host 'APK built. Independently verify signing certificate and target before distributing. Not production release approval.'
} finally {
    Remove-Item Env:\WASTEALTH_PRODUCTION_SIGNING -ErrorAction SilentlyContinue
}
