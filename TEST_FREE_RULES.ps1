$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
# Use the reviewed demo-only runner. Never stop unrelated Java processes.
& powershell -NoProfile -ExecutionPolicy Bypass -File .\release_tools\run_demo_regression.ps1
exit $LASTEXITCODE
