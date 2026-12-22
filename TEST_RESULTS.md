# TEST_RESULTS.md — JnUWastealth (December 2026, second-stage hardening)

Every check below was actually run in an isolated Linux container (Ubuntu,
Node 22.23.5, Java 21, Flutter 3.47.5 stable / Dart 3.13.4, firebase-tools
14.27.0, Deno 2.5.6, PostgreSQL 16.15, Android SDK platform 36 / build-tools
36.0.0, headless Chromium via Playwright). No check was run against the live
Firebase project, the live Supabase project, Cloudinary, Vercel, Google Play,
GitHub's runners or a physical device. Those are marked **NOT VERIFIED**.

Status meanings: **PASS** (ran, met expectation) · **FAIL** (ran, did not
meet expectation) · **SKIPPED** (deliberately not run) · **NOT VERIFIED**
(cannot be checked without live credentials, a device or network access the
audit did not have). No test was deleted, weakened or marked as passed
without running.

## 1. Summary

"Stage 1" = the first audit's final ZIP. "Stage 2" = this release.

| Suite | Command | Stage 1 | Stage 2 |
|---|---|---|---|
| Static analysis | `flutter analyze --no-pub` | PASS | PASS (no issues) |
| Flutter unit/widget | `flutter test --no-pub` | 213/213 | **220/220** (+2 photo-upload messages, +5 write-shape/rules agreement) |
| Firestore rules (emulator, demo project) | `bash release_tools/run_rules_tests.sh` | 24/24 | **24/24** (new negative cases inside existing tests; scrub test rewritten, see 2.3) |
| Policy, operator and release-tool tests | `bash release_tools/run_policy_tests.sh` | 159/159 (22 files) | **172/172** (25 files) + format-checker self-test PASS |
| SQL (throwaway local PostgreSQL 16) | `bash release_tools/run_sql_tests.sh` | not run | **2/2 PASS** (new) |
| Deno type-check (5 functions + CORS) and tests | `deno check …`, `deno test …/cors_test.ts` | PASS, 5/5 | PASS, 5/5 |
| npm audit (root, functions) | `npm audit` | 0 / 0 | 0 / 0 |
| Lockfile integrity | `node release_tools/production_engineering.cjs locks` | PASS | PASS |
| Web release build | `bash scripts/vercel-build.sh` (placeholder public config) | PASS | PASS (compile 73 s, `main.dart.js` 5.8 MB) |
| Web under the CSP, **enforced** (local probe) | `node release_tools/csp_probe.cjs build/web vercel.json enforce …` | — | PASS: 0 violations, Flutter view mounted (see 2.6) |
| CSP hash check | `node release_tools/csp_flutterfire_hashes.cjs --check` | — | PASS |
| Android release APK | `flutter build apk --release --no-pub` | PASS (debug-signed) | PASS (94.8 MB, debug-signed); `verify_release_apk.sh` correctly reports **BLOCKED** for it |
| Production signing guards (throwaway keystores, deleted) | Gradle + `verify_release_apk.sh` | — | PASS (see 2.5) |
| `dart format` check | `dart format --output=none --set-exit-if-changed lib test` | FAIL (141 files) | FAIL, **deliberately unchanged**; a proven-safe procedure is provided (see 2.7) |
| Shell syntax | `bash -n scripts/*.sh release_tools/*.sh` | PASS | PASS (7 scripts) |
| Live services, device, GitHub CI, git history | — | NOT VERIFIED | NOT VERIFIED |

## 2. Stage 2 checks in detail

### 2.1 Cloudinary signed uploads (S-11, S-16)

| # | Check | Result |
|---|---|---|
| U1 | `node --test functions/tests/public_upload_policy.test.mjs` | PASS 6/6: recent authenticated identity required; approval must be current; image type and size checked; Cloudinary's response must carry the exact signed cloud and public ID; the function stays off unless a mode is set (production needs `WASTEALTH_PUBLIC_UPLOAD_PRODUCTION` equal to the project ID, staging refuses the live project, `peeltexer` is always refused, any missing or malformed secret keeps it off); the public ID it generates matches `trustedPhoto()` in `firestore.rules` (read from both files) |
| U2 | `deno check supabase/functions/public-item-upload/index.ts` | PASS |
| U3 | Rules: unsigned-preset URL, another Cloudinary account, query string appended | all **denied** (firestore_security, lending, swap, campus tests) |
| U4 | Rules: signed `wastealth_public_<32 hex>` URL in listing, lending, swap, campus giveaway | **allowed** |
| U5 | `flutter test test/public_item_upload_test.dart` | PASS 2/2: every server error code maps to a friendly English message with a Bangla translation; uploads report "not configured" when the build has no Supabase settings |
| U6 | `public_upload_limits_test.sql` on PostgreSQL 16 | PASS: invalid input and files over 8 MB refused before any write; duplicate request IDs refused; 20 per student, 300 in total and 100 MB per 24 h; older rows stop counting after 24 h and are pruned after 7 days; `anon` cannot call the function and `authenticated` cannot read the reservations table |
| U7 | `student_proofs_test.sql` | PASS: bucket forced private; the restrictive policy wins over a deliberately careless permissive one |
| U8 | Live upload through the deployed function to Cloudinary | NOT VERIFIED (needs Supabase and Cloudinary secrets) |

### 2.2 App ↔ rules agreement (S-19)

| # | Check | Result |
|---|---|---|
| W1 | `flutter test test/write_shapes_rules_test.dart` | PASS 5/5: listing, conversation and message payload keys equal the `hasOnly`/`hasAll` lists parsed from `firestore.rules`; text limits and image count match; the photo pattern matches the rules |
| W2 | Full Flutter suite after moving `sell_screen.dart` and `chat_screen.dart` to the shared builders | PASS 220/220 |

### 2.3 Contact clean-up script (S-18)

`RULES_TESTS_ONLY=functions/tests/scrub_listing_contacts.test.cjs bash release_tools/run_rules_tests.sh` — PASS 2/2:

- argument guards: missing or mismatched `--confirm-project`, missing `--expect-count`, missing backup, backup inside the project, existing backup file, mixed modes, write-only options in read-only modes: all refused;
- dry run: exact counts, no values printed, nothing changed;
- `--verify` before apply: exit code 3 and `remaining: 4`;
- wrong `--expect-count`: "Nothing was changed", **no backup file written**, data intact;
- apply: backup mode `0600`, holds exactly the removed values, bound to its project, checksum printed; only the two contact fields removed;
- `--verify` after apply: `remaining: 0`; a second apply with a stale count is refused;
- `--restore`: exact values back, nothing else touched; a second restore changes nothing;
- a listing edited after the backup is skipped (`changedSinceScan: 1`), not overwritten.

Live run against `waste2wealth-bc2b1`: NOT VERIFIED (owner, phase 4).

### 2.4 Owner tooling (print-only or dry-run)

| # | Check | Result |
|---|---|---|
| T1 | `node --test release_tools/owner_release_plan.test.cjs` | PASS 5/5: origins must be exact HTTPS hosts (no path, port, wildcard, capitals or `localhost`); every accepted origin is also accepted by the Edge CORS parser; fingerprints normalised and length-checked; cloud name and package checked against the repository; the plan covers every owner step, prints no API key, `sb_secret_` or service-role value, warns when `--test-sha1` is missing and keeps the debug fingerprint when given |
| T2 | `node --test release_tools/android_app_id.test.cjs` | PASS 4/4: refuses placeholders, reserved prefixes and bad syntax; refuses before the new package is registered in Firebase, and refuses a `google-services.json` from another project; dry run writes nothing; `--apply` updates every place consistently; a re-run changes nothing |
| T3 | `node --test release_tools/deploy_surface.test.cjs` | PASS 2/2: `firebase.json` can deploy only Firestore rules; the CSP stays report-only and keeps its strict directives |

### 2.5 Android signing guards (throwaway keystores, deleted afterwards)

| # | Check | Result |
|---|---|---|
| K1 | `WASTEALTH_PRODUCTION_SIGNING=1` with the keystore inside the project | build **refused** with "Move the production keystore outside the project folder…" |
| K2 | same with the alias `androiddebugkey` | build **refused** |
| K3 | same with a keystore outside the project | APK built; `verify_release_apk.sh --cert-sha256 <that cert>` → PASS (with the expected `com.example` warning) |
| K4 | K3 APK checked against `--package bd.ac.jnu.wastealth` | BLOCKED (wrong package) |
| K5 | Final debug-signed APK (§1) checked with the verifier | BLOCKED: "signed with the Android DEBUG key" |
| K6 | `node release_tools/preflight.cjs` | BLOCKED, as in the original upload. The three blocking checks are owner-local inputs (`wastealth.public.json` not present; the two Windows `START_*_ADMIN.bat` launchers were not in the upload) and the source-baseline hash, which changes whenever code is edited. Not a defect in this release |
| K7 | Verifier: Supabase settings compiled in | the §1 APK built without `wastealth.public.json` has no Supabase project URL in `libapp.so` (would FAIL); an arm64 build with a placeholder `SUPABASE_URL` define → `OK: Supabase project … compiled in` |
| K8 | Real production keystore, Google Play upload, Play App Signing | NOT VERIFIED (owner) |

### 2.6 Content-Security-Policy (S-13)

| # | Check | Result |
|---|---|---|
| P1 | First-version policy, enforced, on the release build | **FAIL (caught before release):** blocked the FlutterFire inline loader and `https://www.gstatic.com/firebasejs/…`; would have broken the live web app if enforced |
| P2 | Hash generator validated against the browser | The generated hash for the `firebase-app.js` loader equals the hash Chromium reported for the blocked script |
| P3 | Final policy, **enforced**, on the release build | PASS: 0 CSP violations, Flutter view mounted. Loading the SDK itself then failed only because this container's proxy blocks `www.gstatic.com` (network, not CSP) |
| P4 | Final policy as shipped (`Report-Only`) | PASS: same, 0 reports |
| P5 | Sign-in popup, Firestore traffic, photo upload and push under the policy on a real deployment | NOT VERIFIED (owner, phase 2 preview) |

### 2.7 Dart formatting (task 9 of the brief)

| # | Check | Result |
|---|---|---|
| D1 | `dart format` on a copy | 147 of 151 files change (+34,947 / −20,819 lines) |
| D2 | Token comparison of every file before and after (`release_tools/dart_format_equivalence.py`) | **0 differences**: all 18,427 string literals identical; code differs only in whitespace and trailing commas |
| D3 | `flutter analyze` on the formatted copy | **FAIL: 283 infos** (`curly_braces_in_flow_control_structures`). The formatter splits one-line `if (x) return;` statements, which this existing lint then reports. Formatting alone would turn CI red |
| D4 | `dart fix --code=curly_braces_in_flow_control_structures` + `dart format` | 283 fixes in 59 files; analyze: no issues |
| D5 | Equivalence after D4 | 0 differences except 283 brace pairs, each around exactly one statement after `if`/`for`/`while`/`else`/`do` |
| D6 | `flutter test` on the formatted copy | PASS 220/220 |
| D7 | `python3 -I release_tools/dart_format_equivalence_test.py` | PASS: the checker catches changed string text, operators, comments, arguments, a moved brace, a widened block and the dangling-else case |
| D8 | `bash release_tools/format_dart.sh --apply` on a clean clone | PASS (formats, proves equivalence, analyzes, tests); with a forced checker failure it restored `lib/` and `test/` exactly (0 changed files) |

**Decision:** formatting is safe to apply but was **not** applied in this
ZIP. A diff of about 55,000 lines in 147 files would hide the security changes
from review. The owner runs `format_dart.sh --apply` as a separate commit
after the release is tagged. CI reports formatting as informational until
then.

## 3. Live environment (all NOT VERIFIED)

Google sign-in on Android and Web; student verification upload to the real
private bucket; operator approval against the real project; signed photo
upload through the deployed Edge Function; Cloudinary preset retirement;
API-key restrictions; push notifications; `firebase deploy --only
firestore:rules`; the contact clean-up on real data; Vercel preview and
production; Google Play; GitHub Actions on GitHub's runners. These need the
owner's accounts and are listed, with the evidence to record, in
OWNER_ACTION_CHECKLIST.md and PRODUCTION_RELEASE_SEQUENCE.md.

## 4. Repository history

The uploaded ZIP contained **no `.git` directory**, so git history could not
be scanned for previously committed secrets. **NOT VERIFIED.**

## 5. Final ZIP verification (clean extraction)

The archive was built with `git archive` from the final commit (tracked files
only), extracted to an empty directory, and checked there with fresh
dependency installs (no reuse of the working copy's `node_modules`,
`.dart_tool` or build outputs). The only file that differs between that
verified candidate and the delivered archive is this `TEST_RESULTS.md` (this
section). The delivered archive's size and SHA-256 are in
`JnUWastealth-FINAL-PRODUCTION-READY.zip.sha256` next to the ZIP, because a
file cannot contain its own hash.

| # | Check (inside the extracted `JnUWastealth/`) | Expected | Result |
|---|---|---|---|
| Z1 | Archive listing filtered for `node_modules`, `.dart_tool`, `build/`, logs, `key.properties`, keystores, `local.properties`, `supabase/.temp`, real `.env`, service-account JSON, backups, IDE files, `wastealth.public.json`, `.firebaserc`, `*.p12`/`*.pem`, APK/AAB, contact backups | only templates | PASS: only `.env.example` (and `android/key.properties.example`); 570 files |
| Z2 | Secret patterns: private keys, `sb_secret_…`, JWTs, AWS/GitHub/Slack/Stripe tokens, Postgres URLs with passwords, Cloudinary secrets, filled-in `storePassword` | no real credential | PASS: only the fake fixture `sb_secret_abc123` and the `storePassword=...` placeholder in DEPLOYMENT_GUIDE.md. `AIza…` keys appear only in `google-services.json` and `firebase_options.dart` (public client config) |
| Z3 | `flutter pub get --enforce-lockfile` | resolves | PASS |
| Z4 | `flutter analyze --no-pub` | no issues | PASS |
| Z5 | `flutter test --no-pub` | all pass | PASS 220/220 |
| Z6 | `npm ci --ignore-scripts` and `npm audit`, root and `functions/` | 0 / 0 | PASS 0 / 0 |
| Z7 | `node release_tools/production_engineering.cjs locks` | PASS | PASS |
| Z8 | `bash release_tools/run_policy_tests.sh` | all pass | PASS 172/172, format-checker self-test PASS |
| Z9 | `bash release_tools/run_rules_tests.sh` | 0 failures | PASS 24/24 (0 fail, 0 skipped, 0 cancelled) |
| Z10 | `bash release_tools/run_sql_tests.sh` (local PostgreSQL 16) | both pass | PASS 2/2 |
| Z11 | `deno check` (5 functions + `_shared/cors.ts`), `deno test _shared/cors_test.ts` | PASS | PASS 6/6, 5/5 |
| Z12 | `node release_tools/csp_flutterfire_hashes.cjs --check` | match | PASS (Firebase JS SDK 12.19.0) |
| Z13 | `bash scripts/vercel-build.sh` (placeholder public config) | `build/web` | PASS (compile 53 s, 46 MB) |
| Z14 | `node release_tools/csp_probe.cjs build/web vercel.json enforce …` | 0 violations | PASS (0 violations; SDK fetch blocked by this container's network only) |
| Z15 | `flutter build apk --release --no-pub`, then `verify_release_apk.sh` | builds; verifier blocks a debug-signed APK without Supabase settings | PASS: 94.8 MB APK; verifier: DEBUG key, certificate mismatch and missing Supabase URL → **BLOCKED** (correct) |

## Appendix — Stage 1 record

Kept for traceability. Where stage 2 repeats a check, section 1 above is the
current result.

### S1-1. Flutter

| # | Command | Expected | Baseline | Final | Notes / required action |
|---|---|---|---|---|---|
| F1 | `flutter pub get --enforce-lockfile` | resolves exactly `pubspec.lock` | PASS | PASS | — |
| F2 | `flutter analyze --no-pub` | "No issues found" | PASS | PASS | — |
| F3 | `flutter test --no-pub --concurrency=4` | all tests pass | PASS (211/211) | PASS (213/213) | +2 tests: `test/supabase_public_config_test.dart` |
| F4 | `dart format --output=none --set-exit-if-changed lib test` | no files changed | FAIL (141 of 146 files would be reformatted) | FAIL (unchanged) | The project has never been run through `dart format`. Not reformatted in this release to keep the security diff reviewable. Owner action (optional): run `dart format lib test` in a separate commit. Not a functional defect. |
| F5 | `flutter build web --release --no-pub --no-web-resources-cdn` with placeholder `FIREBASE_WEB_*` defines | build succeeds, `build/web/index.html` and `canvaskit/canvaskit.wasm` exist | not possible (web had no Firebase options; app threw on start) | PASS (~57 s) | — |
| F6 | Headless Chromium (Playwright) smoke of the F5 build served with SPA fallback: `/`, deep link `/marketplace/item/abc` | HTTP 200, Flutter view renders, no crash | n/a | PASS | Root and deep link both returned 200 and rendered the JnU crest splash in the Obsidian Gold dark theme. With placeholder keys and no access to Google's script CDN, the app then showed the graceful "Wastealth could not start / Retry" screen. That screen is the intended behaviour. |
| F7 | Flutter Web against the **real** Firebase project (sign-in, Firestore reads) | works | — | NOT VERIFIED | Needs the real web app ID and API key and network access to Google. Owner must test the Vercel preview (see RELEASE_CHECKLIST.md). |
| F8 | `flutter build apk --release --no-pub` | APK produced | — | see §6 | Release signing falls back to the debug key unless `WASTEALTH_PRODUCTION_SIGNING=1` and `android/key.properties` exist. The debug-signed APK is for testing only. |
| F9 | Install/run on a physical Android device | app works | — | NOT VERIFIED | No device available. |

### S1-2. Firestore security rules (local emulator, demo project only)

Command (new Linux runner, same 20 test files as the original
`release_tools/run_demo_regression.ps1`, plus the new files):

```bash
bash release_tools/run_rules_tests.sh
```

Runs `firebase emulators:exec --only firestore --project demo-wastealth`.
It never contacts a real project.

| Test file | Baseline | Final |
|---|---|---|
| academic_profile_security | PASS | PASS |
| advanced_security | PASS | PASS (fixture adds `createdAt` to legacy message) |
| automation_security | PASS | PASS |
| campus_phase1_security | **FAIL** | PASS |
| cart_cursor_security | **FAIL** | PASS |
| communication_security | PASS | PASS |
| delegated_operator_security | PASS | PASS |
| discovery_security | PASS | PASS |
| final_candidate_security | PASS | PASS |
| firestore_security | **FAIL** | PASS (+9 listing negatives, +10 verification checks) |
| interaction_quota_security | **FAIL** | PASS |
| lending_security | **FAIL** | PASS |
| order_quota_security | **FAIL** | PASS |
| phase7_chat_security | PASS | PASS (fixture uses the deterministic conversation ID) |
| publication_quota_security | **FAIL** | PASS |
| shared_inventory_security | **FAIL** | PASS |
| spark_orders | **FAIL** | PASS |
| swap_security | **FAIL** | PASS |
| trust_operator_emulator | PASS | PASS |
| trust_passport_security | PASS | PASS |
| market_chat_integrity (**new**, 22 checks) | — | PASS |
| scrub_listing_contacts (**new**, 2 tests) | — | PASS |

Baseline: 11 of 21 PASS, 10 FAIL. Every failure was
`Service call error. Function: [getAfter]`: the shared-inventory helpers
called `getAfter()` on documents that do not exist. The emulator treats that
as an evaluation error, so the rule denied the write. This blocked
legitimate listing, lending, swap, campus and order writes (see
BUG_FIX_REPORT.md, BUG-01). Final: **24/24 node tests PASS, 0 fail, 0 skipped**.

No failing test was deleted or weakened. Where a test fixture changed, it was
because the rules now require the full listing/conversation/message shape the
real app sends. The minimal legacy shapes are kept (`legacySale`) wherever
the test seeds old data.

### S1-3. Node policy and operator tests (no emulator)

| # | Command | Expected | Baseline | Final |
|---|---|---|---|---|
| N1 | the 22 policy test files listed in `RUN_INDUSTRIAL_CHECKS.ps1` (`node --test …`) | all pass | PASS (158/158) | PASS (159/159, includes the new operator test) |
| N2 | `node --test functions/tests/operator_security.test.cjs` | all pass | PASS (19/19) | PASS (20/20, +1 test for rejection reasons) |
| N3 | `node --test functions/tests/public_upload_policy.test.mjs` | all pass | PASS (4/4) | PASS (4/4) |
| N4 | `node release_tools/production_engineering.cjs locks` | lock integrity PASS | PASS | PASS |
| N5 | `npm audit` (root) | 0 vulnerabilities | FAIL (1 critical: `websocket-driver` via test-only `@firebase/rules-unit-testing`) | PASS (0) after `npm audit fix` (lockfile only, no major upgrades) |
| N6 | `cd functions && npm audit` | 0 vulnerabilities | FAIL (1 critical `websocket-driver`, 1 moderate `semver`) | PASS (0) |

### S1-4. Supabase Edge Functions (Deno)

| # | Command | Expected | Final |
|---|---|---|---|
| D1 | `deno check` on `student-proof-upload`, `public-item-upload`, `campus-automation`, `smart-campus-alerts`, `wastealth-qa-credential-probe`, `_shared/cors.ts` | type-checks | PASS (run on an isolated copy because the repo-root `package.json` confuses Deno's npm resolution) |
| D2 | `deno test supabase/functions/_shared/cors_test.ts` | 5 tests pass | PASS (5/5) |
| D3 | Edge Functions deployed and called with a real Firebase ID token | uploads succeed, CORS allows only the configured origins | NOT VERIFIED (needs Supabase access) |

### S1-5. Configuration and script checks

| # | Check | Expected | Final |
|---|---|---|---|
| C1 | `scripts/vercel-build.sh` with a JWT whose role is `service_role` | refuses | PASS |
| C2 | same with an `anon` JWT | accepts | PASS |
| C3 | same with `sb_secret_…` | refuses | PASS |
| C4 | same with `sb_publishable_…` | accepts | PASS |
| C5 | `bash -n` on all new shell scripts | no syntax errors | PASS |
| C6 | GitHub Actions `.github/workflows/ci.yml` runs on GitHub | green | NOT VERIFIED (not pushed; the commands it runs are the ones above) |
| C7 | Vercel deployment of `vercel.json` | site served with SPA rewrites and headers | NOT VERIFIED (no deployment was authorised; local SPA-fallback smoke F6 PASS) |

### S1-6. Android release build

| # | Command | Expected | Final |
|---|---|---|---|
| A1 | `flutter build apk --release --no-pub` | `build/app/outputs/flutter-apk/app-release.apk` | PASS: 94.8 MB APK in 10 min 46 s (first build, including NDK/CMake download) |
| A2 | `apksigner verify --print-certs` / `aapt2 dump badging` on A1 | package and signer reported | PASS: package `com.example.waste2wealth`, version 1.0.0 (1), target SDK 36, label "Wastealth", `allowBackup=false`. Signer is **Android Debug**, expected without `WASTEALTH_PRODUCTION_SIGNING=1`. **Do not distribute this APK** (not included in the ZIP). |

### S1-7. Live environment (all NOT VERIFIED)

Google sign-in on Android and Web; student verification upload to the real
private bucket; operator approval through `functions/student_admin.cjs`
against the real project; Cloudinary photo upload; push notifications;
`firebase deploy --only firestore:rules` to the real project; Vercel
production deployment. These need the owner's credentials and are listed
in RELEASE_CHECKLIST.md.

### S1-8. Repository history

The uploaded ZIP contained **no `.git` directory**, so git history could not
be scanned for previously committed secrets. **NOT VERIFIED.** The owner must
run a history scan on the real GitHub repository (DEPLOYMENT_GUIDE.md §1).

