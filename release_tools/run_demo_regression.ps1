$ErrorActionPreference = 'Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
foreach ($name in @('FIRESTORE_EMULATOR_HOST','FIREBASE_AUTH_EMULATOR_HOST','FIREBASE_STORAGE_EMULATOR_HOST','GCLOUD_PROJECT','GOOGLE_CLOUD_PROJECT','GOOGLE_APPLICATION_CREDENTIALS','FIREBASE_CONFIG','FIREBASE_TOKEN')) {
  if ([Environment]::GetEnvironmentVariable($name)) { throw ('Unexpected inherited environment: ' + $name + '. Use a fresh clean PowerShell session.') }
}
if (!(Get-Command java -ErrorAction SilentlyContinue) -or !(Get-Command firebase.cmd -ErrorAction SilentlyContinue)) { throw 'Java and Firebase CLI must be installed and reviewed.' }
if (!(Test-Path .\functions\node_modules\@firebase\rules-unit-testing\package.json -PathType Leaf)) { throw 'Install locked functions dependencies in the isolated local project first (npm ci --ignore-scripts).' }
if (Get-NetTCPConnection -State Listen -LocalPort 8085 -ErrorAction SilentlyContinue) { throw 'Port 8085 is occupied; inspect the process manually. No process was stopped.' }
$config = Get-Content -Raw .\firebase.json | ConvertFrom-Json
if ($config.emulators.firestore.host -ne '127.0.0.1' -or $config.emulators.firestore.port -ne 8085 -or $config.firestore.rules -ne 'firestore.rules' -or $config.functions -or $config.storage) { throw 'Unexpected emulator configuration.' }
# Deliberately do not stop any existing Java processes. If the port is busy, stop and review.
$testCommand = 'node --test --test-concurrency=1 functions/tests/firestore_security.test.cjs functions/tests/spark_orders.test.cjs functions/tests/lending_security.test.cjs functions/tests/academic_profile_security.test.cjs functions/tests/campus_phase1_security.test.cjs functions/tests/discovery_security.test.cjs functions/tests/swap_security.test.cjs functions/tests/trust_passport_security.test.cjs functions/tests/trust_operator_emulator.test.cjs functions/tests/shared_inventory_security.test.cjs functions/tests/communication_security.test.cjs functions/tests/automation_security.test.cjs functions/tests/advanced_security.test.cjs functions/tests/phase7_chat_security.test.cjs functions/tests/final_candidate_security.test.cjs functions/tests/delegated_operator_security.test.cjs functions/tests/cart_cursor_security.test.cjs functions/tests/publication_quota_security.test.cjs functions/tests/interaction_quota_security.test.cjs functions/tests/order_quota_security.test.cjs'
& firebase.cmd emulators:exec --only firestore --project demo-wastealth $testCommand
exit $LASTEXITCODE
