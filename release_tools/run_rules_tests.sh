#!/usr/bin/env bash
# Cross-platform (Linux/macOS/CI) equivalent of run_demo_regression.ps1.
# Runs the Firestore security-rules regression suite against the local
# emulator with a demo-* project ID, so no real Firebase project is touched.
set -euo pipefail
cd "$(dirname "$0")/.."
for v in FIRESTORE_EMULATOR_HOST FIREBASE_AUTH_EMULATOR_HOST GOOGLE_APPLICATION_CREDENTIALS FIREBASE_TOKEN; do
  if [ -n "${!v:-}" ]; then echo "Unexpected inherited environment: $v" >&2; exit 2; fi
done
command -v java >/dev/null || { echo "Java 21+ is required for the Firestore emulator" >&2; exit 2; }
command -v firebase >/dev/null || { echo "Install firebase-tools (npm i -g firebase-tools)" >&2; exit 2; }
[ -f functions/node_modules/@firebase/rules-unit-testing/package.json ] || { echo "Run: (cd functions && npm ci --ignore-scripts)" >&2; exit 2; }
TESTS="${RULES_TESTS_ONLY:-functions/tests/firestore_security.test.cjs functions/tests/spark_orders.test.cjs functions/tests/lending_security.test.cjs functions/tests/academic_profile_security.test.cjs functions/tests/campus_phase1_security.test.cjs functions/tests/discovery_security.test.cjs functions/tests/swap_security.test.cjs functions/tests/trust_passport_security.test.cjs functions/tests/trust_operator_emulator.test.cjs functions/tests/shared_inventory_security.test.cjs functions/tests/communication_security.test.cjs functions/tests/automation_security.test.cjs functions/tests/advanced_security.test.cjs functions/tests/phase7_chat_security.test.cjs functions/tests/final_candidate_security.test.cjs functions/tests/delegated_operator_security.test.cjs functions/tests/cart_cursor_security.test.cjs functions/tests/publication_quota_security.test.cjs functions/tests/interaction_quota_security.test.cjs functions/tests/order_quota_security.test.cjs functions/tests/market_chat_integrity.test.cjs functions/tests/scrub_listing_contacts.test.cjs} ${EXTRA_RULES_TESTS:-}"
exec firebase emulators:exec --only firestore --project demo-wastealth "node --test --test-concurrency=1 $TESTS"
