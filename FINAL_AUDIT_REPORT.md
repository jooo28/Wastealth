# FINAL_AUDIT_REPORT.md — JnUWastealth (December 2026, after second-stage hardening)

## Verdict

**The source is release-ready on the code side, but the live system is not
certified as production-ready.** Every code-side blocker from the first audit
is now resolved in source and covered by automated tests. What remains is
owner-only configuration (category C: keys, secrets, registrations,
deployments) and live verification (category B), which need your accounts
and were not attempted. No live service was contacted, nothing was deployed,
and no real credential was created or seen.

Read next:

- OWNER_ACTION_CHECKLIST.md: what you must do, item by item.
- PRODUCTION_RELEASE_SEQUENCE.md: the order to do it in.
- SECURITY_AUDIT_REPORT.md, TEST_RESULTS.md and BUG_FIX_REPORT.md: the details.

## Second stage, in one paragraph

Production photo uploads no longer use the unsigned Cloudinary preset. They
go through a server-signed Edge Function with SQL quotas, and the Firestore
rules now accept only photos that came out of it. The owner steps for Firebase
API-key restrictions, Supabase `ALLOWED_WEB_ORIGINS`, Edge secrets, Vercel and
Firebase registration are generated, with validation, by one print-only
planner. The Android application ID switch is one tested command, to run
after you register the new package. Release signing now refuses unsafe
keystores, and a verifier checks every APK before distribution. A shared
payload builder ties the app's listing and chat writes to the rules, with
tests that read `firestore.rules` itself. The contact clean-up cannot delete
anything without the exact expected count and a verified private backup, and
it can verify and restore. A Content-Security-Policy ships in report-only
mode; the release build was shown to run with zero violations under it, even
when enforced. Formatting was proven layout-only and packaged as a separate,
self-verifying step. CI now also runs the policy, release-tool and SQL tests.

## Brief, item by item

| # | Requested | Done in code (verified here) | Owner-only (not done) |
|---|---|---|---|
| 1 | Cloudinary unsigned upload risk | Unsigned path removed from the app; `public-item-upload` signs on the server after checking the token, recent sign-in and approval; SQL quota 20/student, 300 total, 100 MB per 24 h (new migration); explicit production switch bound to the project ID; rules accept only `wastealth_public_<32 hex>` URLs in cloud `amt41zp1` | Set the six Supabase secrets, push the migration, deploy the function, then retire the `waste2wealth_unsigned` preset |
| 2 | Firebase API key restrictions | Planner prints exact `gcloud services api-keys update` commands: Android key (packages + SHA-1 + five APIs), browser key (origins + Firebase auth domains + four APIs) | Run them; add Play App Signing fingerprints after the first upload |
| 3 | Supabase `ALLOWED_WEB_ORIGINS` and deployment | Planner validates origins with the same rule as the Edge CORS parser (tested) and prints the env file, `db push --dry-run`, secrets, deploy and three `curl` checks; Vercel production builds refuse to run without Supabase settings | Run them with your project ref and domain |
| 4 | Production Android application ID | `release_tools/android_app_id.cjs` updates Gradle, `firebase_options.dart`, `firebase.json` and both release tools; refuses until `google-services.json` lists the new package in the same project; dry run by default | Choose the ID (recommended `bd.ac.jnu.wastealth` with JnU's agreement), register it in Firebase, download the config, run `--apply` |
| 5 | Secure Android release signing | Gradle refuses a keystore inside the project, the debug keystore and the `androiddebugkey` alias; `key.properties` template uses an outside path; `verify_release_apk.sh` blocks debug, wrong-certificate, multi-signer, wrong-package, debuggable or backup-enabled APKs. Tested with throwaway keystores (deleted) | Create the real keystore with `keytool`, keep it and its passwords safe |
| 6 | Rules and app released together | Rules tightened (photos) and re-tested (24/24); app payloads built by `WriteShapes` and checked against the rules' key lists (5 tests); release order fixed in PRODUCTION_RELEASE_SEQUENCE.md (backend first, rules + apps together, clean-up after) | Deploy in that order; run the live smoke test |
| 7 | Contact clean-up script | Dry run stays default; `--apply` needs `--confirm-project`, `--expect-count` and a new backup file outside the project (0600, fsynced, read back, checksum); per-document update preconditions; `--verify` and `--restore`; emulator-tested; guide rewritten | Run it on live data after phase 3; keep and later shred the backup |
| 8 | Remaining security findings | S-11 fixed in code; S-13 report-only CSP; S-14 deploy surface locked by test; new S-16 to S-19 fixed; S-12 and R1 reviewed and left as documented decisions | Decide S-12 and R1; enforce the CSP after a preview test |
| 9 | 141 unformatted Dart files | Proven layout-only (token checker, 18,427 strings identical), found and fixed the 283 lint issues formatting would cause, tests pass on the formatted copy; `format_dart.sh --apply` with automatic rollback | Run it as a separate commit after tagging (not applied in this ZIP, to keep the security diff reviewable) |
| 10 | Re-run all automated tests | Everything re-run; see Numbers | — |

## Numbers

| Check | First audit | Second stage |
|---|---|---|
| `flutter analyze` | clean | clean |
| Flutter tests | 213/213 | 220/220 |
| Firestore rules emulator suite | 24/24 | 24/24 (stricter photo rules, more negative cases) |
| Policy, operator and release-tool tests | 159/159 (22 files) | 172/172 (25 files) |
| SQL tests (local PostgreSQL 16) | — | 2/2 |
| Deno type-check / CORS tests | PASS / 5/5 | PASS / 5/5 |
| npm audit (root / functions) | 0 / 0 | 0 / 0 |
| Web release build | PASS | PASS, and 0 CSP violations with the policy enforced |
| Android release APK | builds (debug-signed) | builds (debug-signed); verifier correctly blocks it |
| `dart format` check | FAIL (141 files) | FAIL (unchanged on purpose; safe procedure provided) |
| Clean-ZIP re-verification | PASS | see TEST_RESULTS.md §5 |

## A. Fixed and verified (automated evidence in this container)

From the first audit (still passing): the shared-inventory `getAfter` defect;
listing, conversation and message schemas; seller contact details no longer
written; verification safeguards (no self-approval, duplicate-ID warning,
private proofs, reviewer note); Supabase public-key guard; CORS allow-list;
friendly English and Bangla errors; npm advisories; web start-up;
`allowBackup=false`.

Second stage:

1. Signed photo uploads end to end in code: Edge policy, SQL quota, rules pattern and app client (S-11, S-16).
2. App write payloads tied to the rules by tests (S-19).
3. Contact clean-up with backup, count, preconditions, verify and restore (S-18).
4. Android signing guards and APK verifier (S-17).
5. Application-ID switch tool (dry run, refuses until registered).
6. Print-only owner planner for API keys, origins, secrets, Vercel, rules and the preset.
7. Report-only CSP that runs clean when enforced, with a hash generator checked in CI (S-13).
8. Deploy surface locked to Firestore rules (S-14).
9. Proven-safe formatting procedure.
10. CI: policy and release-tool tests, SQL tests, CSP hash check, informational format check.

## B. Fixed but not verified in a live environment

1. Google sign-in and re-authentication on Web and Android with the real projects.
2. Photo upload through the deployed `public-item-upload` to Cloudinary; preset retirement.
3. Verification upload through `student-proof-upload` from Web with CORS.
4. The new rules on `waste2wealth-bc2b1` together with the new apps.
5. API-key restrictions in Google Cloud (and that nothing needed is blocked).
6. The CSP on a real Vercel deployment (sign-in popup, Firestore, uploads).
7. The contact clean-up on real data.
8. Vercel hosting, GitHub Actions on GitHub, Google Play, a physical device, push notifications.

## C. Requires owner configuration

All of it is in OWNER_ACTION_CHECKLIST.md (19 sections), in the order of
PRODUCTION_RELEASE_SEQUENCE.md. In short: scan git history and rotate if
needed; choose the app ID; create the keystore; push the Supabase migration,
set the secrets and deploy the functions; register the Android and Web apps;
restrict the browser key; set the Vercel variables; build and verify signed
releases; deploy the rules together with the apps; run the clean-up; retire
the preset; restrict the Android key; then enforce the CSP and apply the
formatting commit.

## D. Blocking issues

No code-side blocker is known. These block **going live** until the owner
completes them:

1. **Photo uploads** in the new apps need the Supabase secrets, the migration
   and the deployed `public-item-upload` (OWNER_ACTION_CHECKLIST.md §4).
   Without them, photo uploads fail with a friendly message ("not available
   right now" or "upload failed"); listings without photos still work.
2. **Coordinated rollout:** the new rules reject listing and chat creation
   from old builds. Deploy them only together with the new apps (phase 3).
3. **Google Play only:** the application ID is still `com.example.waste2wealth`
   until you register the new one and run the switch tool. Sideloaded APKs and
   the web app are not affected.

## E. Optional future improvements

1. Show the reviewer-verified name on listings and chats (S-12).
2. Web push notifications (VAPID key and service worker).
3. Enforce the CSP after the preview test.
4. Revisit the 100-per-day proof cap if demand grows (R1).
5. Apply the formatting commit.
6. Retire `functions/index.js` and `functions/legacy/` if Cloud Functions will never be used.
7. ID-card image moderation or OCR assistance for reviewers.
8. Wire up or remove the unrouted prototype screens `PaymentMethodsScreen` / `WalletScreen`.

## What was not changed, on purpose

- Architecture (Flutter + Firebase + Supabase + Cloudinary) and the Spark-plan design.
- Themes (Moya / Obsidian Gold), branding, navigation, Bangla and English, business logic.
- Existing schemas and data. Earlier SQL migrations are byte-identical; the one new migration only replaces a function body.
- No security rule, RLS policy or authentication check was loosened.
- No live database was touched; nothing was deployed; no payment integration was added.
- No signing key or other real credential was generated, requested or included.
