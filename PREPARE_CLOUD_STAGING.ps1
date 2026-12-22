param([Parameter(Mandatory=$true)][string]$Project,[Parameter(Mandatory=$true)][string]$Ref,[Parameter(Mandatory=$true)][string]$BackupDir,[switch]$ConfirmStaging)
$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
if (!$ConfirmStaging) { throw 'Explicit staging-only confirmation required. This changes dependency and source files in the isolated copy.' }
if ($env:WASTEALTH_PRODUCTION_SIGNING -or $env:FIRESTORE_EMULATOR_HOST -or $env:FIREBASE_AUTH_EMULATOR_HOST) { throw 'Use a clean staging shell.' }
& node release_tools/production_engineering.cjs inspect staging $Project $Ref
if ($LASTEXITCODE -ne 0) { throw 'Staging preflight failed. No files changed.' }
if (Test-Path .\lib\core\release\cloud_staging_adapter.dart) { throw 'Already wired; do not reinstall.' }
if (!(Get-Command flutter -ErrorAction SilentlyContinue)) { throw 'Local Flutter SDK required.' }
& node release_tools/production_engineering.cjs checkpoint $BackupDir
if ($LASTEXITCODE -ne 0) { throw 'Checkpoint failed. No dependency change performed.' }
& flutter pub add firebase_app_check firebase_crashlytics firebase_performance
if ($LASTEXITCODE -ne 0) { throw 'Dependency resolution failed. Review and restore staging source from checkpoint if needed; never use pub upgrade.' }
& node release_tools/wire_cloud_staging.cjs $Project $Ref
if ($LASTEXITCODE -ne 0) { throw 'Startup wiring failed. Review the separate staging copy and checkpoint.' }
& flutter analyze --no-pub
if ($LASTEXITCODE -ne 0) { throw 'Staging analyzer failed; resolve SDK compatibility before building.' }
Write-Host 'Staging source integrated. Review lockfile diff, configure native plugins for the explicit staging project, then test. No build, deployment or cloud enforcement performed.'
