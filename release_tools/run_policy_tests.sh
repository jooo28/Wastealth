#!/usr/bin/env bash
# Local policy, tooling and backup tests (no emulator, no network, no credentials).
# Linux/macOS/CI twin of the list in RUN_INDUSTRIAL_CHECKS.ps1; keep both in step.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f functions/node_modules/firebase-admin/package.json ] || { echo "Run: (cd functions && npm ci --ignore-scripts)" >&2; exit 2; }
node --test \
  functions/tests/automation_policy.test.mjs \
  functions/tests/phase6_notification_routes.test.mjs \
  functions/tests/moderation_policy.test.cjs \
  functions/tests/operator_security.test.cjs \
  functions/tests/smart_matching.test.mjs \
  functions/tests/trust_calculator.test.cjs \
  release_tools/backend_backup.test.cjs \
  release_tools/campus_impact_report.test.cjs \
  release_tools/production_engineering.test.cjs \
  release_tools/phase7_verify.test.cjs \
  functions/tests/final_intake.test.cjs \
  release_tools/final_overlay.test.cjs \
  functions/tests/account_removal_queue.test.cjs \
  functions/tests/account_lifecycle_preflight.test.cjs \
  functions/tests/delegated_operator.test.cjs \
  functions/tests/staging_controls.test.cjs \
  functions/tests/swap_dispute_recovery.test.cjs \
  release_tools/wire_cloud_staging.test.cjs \
  functions/tests/public_upload_policy.test.mjs \
  functions/tests/staging_registration_gate.test.cjs \
  functions/tests/exchange_dispute_recovery.test.cjs \
  functions/tests/staged_account_erasure.test.cjs \
  release_tools/android_app_id.test.cjs \
  release_tools/owner_release_plan.test.cjs \
  release_tools/deploy_surface.test.cjs
python3 -I release_tools/dart_format_equivalence_test.py
