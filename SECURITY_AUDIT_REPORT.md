# SECURITY_AUDIT_REPORT.md — JnUWastealth (December 2026)

Scope: Flutter client (Android and Web), `firestore.rules`, `storage.rules`,
Supabase Edge Functions and SQL migrations, local operator (admin) tools in
`functions/`, build and CI configuration, and repository contents.

Method: manual review of every rule and every write path in the app, then
emulator tests that try the attack (see TEST_RESULTS.md). Nothing was tested
against the live Firebase or Supabase projects.

This report covers two passes: the first audit, and a second hardening pass
("stage 2") that closed the remaining code-side blockers. Each finding says
which parts are done in code and which need the owner (category C).

No credential values are reproduced in this report.

## 1. Architecture as found (kept unchanged)

| Concern | Where it lives |
|---|---|
| Sign-in | Firebase Authentication (Google) |
| Data, chat, marketplace | Cloud Firestore, protected only by `firestore.rules` (Spark plan: no Cloud Functions are deployed) |
| Student ID-card images | **Private** Supabase Storage bucket `student-id-proofs`, written only by Edge Function `student-proof-upload`, which verifies the Firebase ID token against Google's public keys and enforces quotas in SQL |
| Listing photos | Cloudinary (unsigned upload preset); a protected Edge Function path exists for staging |
| Admin / reviewer | Local tools run by a trusted operator with Google Application Default Credentials and the Firebase Admin SDK (`functions/student_admin.cjs`, a console bound to 127.0.0.1, and `functions/review_student.cjs`). Students cannot reach them. |

Firebase and Supabase are not interchangeable here: Firebase holds identity
and data, and Supabase holds only the private verification images. This
split was preserved.

## 2. Student verification: requirement by requirement

| Requirement | How it is enforced | Evidence |
|---|---|---|
| Students never approve their own verification | Client may only write `status: 'pending'`; the keys `verifiedName`, `validUntil`, `reviewedAt` and `rejectionReason` are not in the allowed key list. Approval is done only by the Admin SDK. | rules tests: "cannot approve own verification", "cannot submit as approved", "cannot self-set verified name", "cannot submit with expiry", "cannot self-set reviewer note" |
| Students never modify verified status directly | Update allowed only as a fresh `pending` submission with a new `submissionId`, and only after a rejection, revocation or expiry | "Pending verification cannot be resubmitted"; "Rejected student can resubmit" |
| Duplicate university IDs prevented | Approval runs in a transaction that claims `student_id_registry/{sha256(canonical ID)}` and aborts if another UID holds it. The registry is unreadable and unwritable by clients. **New:** the review page warns early when another account submitted the same ID. | operator tests; rules `student_id_registry` read/write false |
| Verification documents stay private | Bucket is `public=false` with a restrictive RLS policy that blocks all direct access; only the service role (inside the Edge Function and operator tools) can read. Proof paths are bound to the submitting UID. `student_verifications/{uid}` is readable only by that UID; `list` is denied. | migration `202611260001_student_proofs.sql`; rules tests "Other student cannot read private verification", "cannot point proof at another account" |
| Only authorised admins review documents | Proof bytes are read only by operator tools using Google ADC plus the Supabase service role on the operator's own workstation. The console listens on 127.0.0.1 only, with one-time bootstrap token, HttpOnly SameSite=Strict cookie, idle and absolute timeouts, and an explicit project confirmation. | `functions/operator_session.cjs`, `operator_security.test.cjs` (20/20) |
| Admin permission does not rely on client role claims | Clients never carry an admin claim. `operator_roles` is unreadable and unwritable by clients; delegated roles also need a server-side runtime marker. | rules line `match /operator_roles/{uid} { allow read, write: if false; }`; delegated operator tests |
| Unverified users cannot bypass marketplace restrictions | Listing, order, chat, lending, swap and campus writes call `studentApproved(uid)` (status approved and `validUntil` in the future) and, for publishing, `recentStudentAuth()` (sign-in within 5 minutes). | "Unverified user cannot publish", "Approved but stale login cannot publish", chat tests with revoked or expired peers |
| Status validated by the backend | All of the above checks are in `firestore.rules`, not in the app | — |
| Approve and reject protected against forged requests | There is no HTTP endpoint students can call. The local console requires the bootstrap token, same-origin requests and a CSRF-safe cookie; every action is written to an append-only audit collection. | `operator_security.test.cjs` |

**Residual risks (documented, not fixed):**
- R1. Proof uploads are capped at 3 per student and 100 in total per 24 hours
  (SQL). Many throwaway Google accounts could use up the total and delay real
  students for a day. Reviewed in stage 2 and left unchanged on purpose:
  raising the cap also raises how much private storage an attacker can fill.
  Owner decision: monitor `wastealth_proof_reservations`; if real demand
  exceeds 100 a day, raise the number in a new migration (same pattern as
  `202612210001_public_upload_production_limits.sql`).
- R2. Reviewers compare the ID card by eye. There is no automated document
  check. This is acceptable for a university project.

## 3. Findings and fixes

| ID | Severity | Finding | Status |
|---|---|---|---|
| S-01 | Critical | Seller email and phone were copied into public listings readable by every signed-in account | **Fixed** in app and rules. Existing data: the owner runs the scrub script, which now requires a verified backup (S-18, DATABASE_MIGRATION_GUIDE.md) |
| S-02 | High | Listing create accepted any shape: fake seller, sold status, arbitrary stock and price, any image host, unlimited text | **Fixed** (`validListingCreate`) |
| S-03 | High | Conversation documents forgeable: IDs, sender, unread counters, timestamps | **Fixed** (`validConversationCreate`, exact +1 unread) |
| S-04 | Medium | Messages accepted extra keys and back-dated timestamps | **Fixed** |
| S-05 | Critical (availability) | `getAfter` on missing docs denied legitimate writes | **Fixed** (BUG-01) |
| S-06 | Medium | Edge Functions had no CORS policy; web uploads impossible, and a naive fix would be `*` | **Fixed** with an explicit allow-list from the `ALLOWED_WEB_ORIGINS` secret; unknown origins get 403. Stage 2: `owner_release_plan.cjs` prints the exact value and validates each origin (HTTPS, no path, port or wildcard) |
| S-07 | Medium | Frontend could be built with a Supabase secret or service_role key by mistake | **Fixed**: the app refuses non-public keys at runtime (`SupabasePublicConfig`, unit tested), and `scripts/vercel-build.sh` refuses them at build time (tested). Stage 2: a Vercel *production* build also refuses to start without the Supabase URL and publishable key |
| S-08 | Medium | Raw exception text shown to users (could leak internal paths and rule names) | **Fixed** |
| S-09 | Critical (npm, dev/operator only) | `websocket-driver` and `semver` advisories | **Fixed** (`npm audit` 0) |
| S-10 | Low | Android app data included in backups | **Fixed** (`allowBackup=false`) |
| S-11 | High | Production listing photos used an unsigned Cloudinary preset. Anyone who read the app bundle could upload images to the account. | **Fixed in code (stage 2); owner configuration still required.** The unsigned path is removed from the app. Every photo goes through the `public-item-upload` Edge Function: it checks the Firebase ID token, recent sign-in and approved verification, reserves quota in SQL (20 per student, 300 in total and 100 MB per 24 h), and signs the Cloudinary upload on the server with a random `wastealth_public_<32 hex>` ID. The function refuses to run in production unless `WASTEALTH_PUBLIC_UPLOAD_PRODUCTION` equals the Firebase project ID, and always refuses the unrelated `peeltexer` project. The rules accept only such signed URLs (S-16). **Owner (C):** set the Supabase secrets, push the migration, deploy the function, then delete or sign-protect the old preset (OWNER_ACTION_CHECKLIST.md). Until the preset is retired, anyone can still upload to the Cloudinary account directly, but those images can no longer be attached to any new listing |
| S-12 | Medium | Listings are readable by any signed-in account, including unverified ones (browsing by design). `sellerName` is chosen by the client, so someone could pose as another student by display name. | **Reviewed again, still accepted by design (E).** Only approved students can publish, and every listing carries the real `sellerId`. Binding the name to the reviewer-verified name needs a new server-written profile field and a data backfill, which is a product change, not a safe code fix |
| S-13 | Low | No Content-Security-Policy header on the web app | **Done in code as Report-Only (stage 2); enforcement needs an owner preview test.** `vercel.json` sends `Content-Security-Policy-Report-Only` with `object-src 'none'`, `frame-ancestors 'none'`, `base-uri 'self'`, no `unsafe-eval`, and `script-src` limited to self, `wasm-unsafe-eval`, Google sign-in hosts, `www.gstatic.com` and eight sha256 hashes for the FlutterFire SDK loader scripts. The local probe (`release_tools/csp_probe.cjs`) loaded the release build under the **enforced** policy with zero violations; the first-version policy would have blocked the Firebase SDK, which the probe caught. `csp_flutterfire_hashes.cjs --check` runs in CI so a package upgrade cannot silently break it |
| S-14 | Info | `functions/index.js` and `functions/legacy/` are old Cloud Functions code that is not deployed (Spark plan) | Kept for reference. Stage 2: `firebase.json` declares no `functions`, `hosting` or `storage` targets, so `firebase deploy` can only publish the rules; a test (`deploy_surface.test.cjs`) keeps it that way |
| S-15 | Info | Payments: only demo methods exist (`cash`, `bkash_demo`, `nagad_demo`, `card_demo`), clearly labelled "(Demo)" with the note "Simulated payment — no money transferred". No payment provider is integrated and none was added. | No action |
| S-16 | Medium | (stage 2) Listing, swap, lending and campus rules accepted any `res.cloudinary.com` image URL, including other Cloudinary accounts and files uploaded through the unsigned preset | **Fixed**: `trustedPhoto()` accepts only `https://res.cloudinary.com/amt41zp1/image/upload/v<n>/wastealth_public_<32 hex>.(jpg|jpeg|png|webp)`, the exact shape the signing function produces (a test reads both files to keep them in step). Checked on create; existing documents and edits that do not touch photos are unaffected. Emulator tests cover unsigned, foreign-cloud and query-string URLs |
| S-17 | Low | (stage 2) Android release signing could be pointed at a keystore inside the project folder (risk of committing it) or at the debug key | **Fixed in Gradle**: production signing (`WASTEALTH_PRODUCTION_SIGNING=1`) refuses a keystore inside the project, the debug keystore and the `androiddebugkey` alias. `release_tools/verify_release_apk.sh` checks a built APK: one signer, the expected SHA-256, not the Android debug certificate, the expected package, not debuggable, backups off. Tested with throwaway keystores that were deleted afterwards. **Owner (C):** create the real keystore |
| S-18 | Medium (data safety) | (stage 2) The contact scrub could delete data without any backup, count check or protection against concurrent edits | **Fixed**: `--apply` now requires `--expect-count` (from the dry run) and a new `--backup-file` outside the project. The file is mode 0600, synced and read back before any change. Each update carries an update-time precondition. Added `--verify` (read-only) and `--restore`. Emulator tested |
| S-19 | Low | (stage 2) Client write payloads for listings and chat were assembled ad hoc, so an app change could drift from what the rules accept and fail only in production | **Fixed**: `lib/core/release/write_shapes.dart` builds them, and `test/write_shapes_rules_test.dart` parses `firestore.rules` to check the key lists, length limits and photo pattern match |

## 4. Credentials and configuration

### Public client configuration (safe to ship, still restrict it)
- **Firebase Android API key and app ID** in `android/app/google-services.json`
  (local only: git-ignored since the public-release pass, see `FIX_REPORT.md`)
  and `lib/firebase_options.dart` (committed; Gitleaks finding acknowledged by
  exact fingerprint in `.gitleaksignore`). These identify the project; they are
  not secrets. Access is controlled by `firestore.rules`.
  **Owner action (C):** restrict the keys. `node release_tools/owner_release_plan.cjs …`
  prints the exact `gcloud services api-keys update` commands. The Android key
  gets the package and SHA-1 fingerprints plus the five Firebase APIs it needs.
  The browser key gets the Vercel origins plus the Firebase auth domains, and
  the same APIs minus FCM registration.
- **Firebase web configuration** is passed at build time
  (`FIREBASE_WEB_API_KEY`, `FIREBASE_WEB_APP_ID`, …). It is public and lives in
  Vercel environment variables, not in git.
- **Supabase URL and publishable/anon key** are public by design. The app and
  the build refuse anything else.
- **Cloudinary cloud name** is public. The app no longer contains any upload
  preset. The old unsigned preset still exists in the Cloudinary account until
  the owner retires it (S-11).

### Private credentials (never in the app, Vercel, GitHub or the ZIP)
Supabase `service_role` / `sb_secret_` keys; **Cloudinary API key and secret
(now Supabase function secrets only)**; Google service-account JSON; Android
signing keystore and `key.properties` (keystore outside the project; Gradle
refuses otherwise); `WASTEALTH_QA_PROBE_SECRET`; the listing-contacts backup
file (personal data). See ENVIRONMENT_SETUP.md.

### Exposure check
- Tracked source was scanned again at the end of stage 2 for private keys,
  service-account JSON, `sb_secret_`, service_role JWTs, Cloudinary secrets,
  AWS, GitHub, Slack and Stripe tokens, and keystores. The only matches are
  deliberately fake test fixtures. **No real private credential was found in
  the source or in the delivered ZIP.** No real credential was generated
  during the audit; signing tests used throwaway keystores, which were deleted.
- The uploaded archive also contained `supabase/.temp/` with the Supabase
  project reference and a database pooler connection string that includes the
  database user name, plus local Windows paths in build and IDE files. These
  are excluded from the delivered ZIP and ignored by git. **Rotation
  recommendation:** if that archive or `supabase/.temp` was ever shared or
  pushed, reset the Supabase database password (the user name alone is not a
  credential, but treat the connection string as sensitive).
- **Git history: NOT VERIFIED.** The upload had no `.git`, so past commits
  could not be checked. The owner must scan the real repository
  (OWNER_ACTION_CHECKLIST.md). If any service-role key, Cloudinary secret or
  service-account JSON was ever committed, rotate it.

## 5. Things deliberately not changed
- No rule, RLS policy or authentication check was loosened. Every change
  narrows what a client may write, or fixes an evaluation error that blocked
  writes the rules already intended to allow.
- Live data was not touched and nothing was deployed. The one data change
  (S-01 clean-up) is a script that defaults to a dry run.
- The Android application ID is still `com.example.waste2wealth`. The switch
  is prepared (`release_tools/android_app_id.cjs`, dry run by default) but
  must wait until the owner registers the new package in the same Firebase
  project and downloads the matching `google-services.json`.
- The Content-Security-Policy is not enforced yet (S-13).
- The proof-upload cap R1 is unchanged.
