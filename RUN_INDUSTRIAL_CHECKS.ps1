param([switch]$RunRulesEmulator)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
function Invoke-Checked([string]$Name, [scriptblock]$Run) {
  Write-Host "`n=== $Name ===" -ForegroundColor Cyan
  & $Run
  if ($LASTEXITCODE -ne 0) { throw "$Name failed (exit $LASTEXITCODE). Stop and fix before release." }
}
Invoke-Checked 'Static dependency lock metadata' { node release_tools/production_engineering.cjs locks }
Invoke-Checked 'Flutter analyze' { flutter analyze --no-pub }
Invoke-Checked 'Flutter regression' { flutter test --no-pub --concurrency=1 --reporter expanded }
Invoke-Checked 'Local policy and backup tests' { node --test functions/tests/automation_policy.test.mjs functions/tests/phase6_notification_routes.test.mjs functions/tests/moderation_policy.test.cjs functions/tests/operator_security.test.cjs functions/tests/smart_matching.test.mjs functions/tests/trust_calculator.test.cjs release_tools/backend_backup.test.cjs release_tools/campus_impact_report.test.cjs release_tools/production_engineering.test.cjs release_tools/phase7_verify.test.cjs functions/tests/final_intake.test.cjs release_tools/final_overlay.test.cjs functions/tests/account_removal_queue.test.cjs functions/tests/account_lifecycle_preflight.test.cjs functions/tests/delegated_operator.test.cjs functions/tests/staging_controls.test.cjs functions/tests/swap_dispute_recovery.test.cjs release_tools/wire_cloud_staging.test.cjs functions/tests/public_upload_policy.test.mjs functions/tests/staging_registration_gate.test.cjs functions/tests/exchange_dispute_recovery.test.cjs functions/tests/staged_account_erasure.test.cjs release_tools/android_app_id.test.cjs release_tools/owner_release_plan.test.cjs release_tools/deploy_surface.test.cjs }
if ($RunRulesEmulator) {
  Invoke-Checked 'Demo-only Firestore rules regression' { powershell -NoProfile -ExecutionPolicy Bypass -File .\release_tools\run_demo_regression.ps1 }
} else { Write-Warning 'Firestore emulator tests skipped. Run again with -RunRulesEmulator after reviewing emulator prerequisites.' }
Write-Host 'Local checks passed. This is not production release approval. Complete RELEASE_ACCEPTANCE.md with staging and device evidence.' -ForegroundColor Green
