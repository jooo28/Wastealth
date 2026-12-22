param([string]$ProjectRoot = 'D:\JnUWastealth')
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $ProjectRoot).Path
if (!(Test-Path (Join-Path $root 'pubspec.yaml')) -or !(Test-Path (Join-Path $root 'lib\main.dart'))) { throw 'Target is not the Wastealth Flutter project.' }
if (!(Test-Path (Join-Path $PSScriptRoot 'lib\main.dart'))) { throw 'Extract the complete ZIP before running this script.' }
if ($root -eq $PSScriptRoot) { throw 'Extract the ZIP to a separate folder first.' }
$backup = Join-Path $root ('backup\ui-before-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
New-Item -ItemType Directory -Path $backup -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $root 'lib') -Destination $backup -Recurse
$oldTest = Join-Path $root 'test\preferences_ui_test.dart'
if (Test-Path $oldTest) { Copy-Item -LiteralPath $oldTest -Destination $backup }
Copy-Item -Path (Join-Path $PSScriptRoot 'lib\*') -Destination (Join-Path $root 'lib') -Recurse -Force
New-Item -ItemType Directory -Path (Join-Path $root 'test') -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'test\preferences_ui_test.dart') -Destination $oldTest -Force
Write-Host "UI source installed. Backup: $backup"
Write-Host 'Existing Android, assets, dependencies, Firebase and Supabase configuration not overwritten.'
Write-Host 'Next: flutter analyze; flutter test test/preferences_ui_test.dart'
