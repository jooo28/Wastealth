# BUG_FIX_REPORT.md — JnUWastealth (December 2026)

Each entry gives the symptom, the root cause, the fix, the files changed and
how the fix was verified. Severity: **Critical** (blocks core use or exposes
private data), **High**, **Medium**, **Low**.

"Verified" names the automated test or check from TEST_RESULTS.md. Nothing
here was verified against the live Firebase or Supabase projects.

---

### BUG-01 — Critical — Listing, lending, swap, campus and order writes were denied by the Firestore rules

- **Symptom.** In the baseline rules suite, 10 of 21 test files failed with
  `Service call error. Function: [getAfter]`. These cover publishing
  listings, lending, swaps, campus giveaways/kits, carts and orders.
- **Root cause.** The shared-inventory helpers in `firestore.rules` ran
  `let item = getAfter(path); return item == null || …`. In Firestore rules,
  `get()`/`getAfter()` on a document that does not exist is an evaluation
  error, not `null`. Any write that checked a sibling inventory document
  that did not exist (the normal case) was therefore denied.
- **Fix.** Each check is now `!existsAfter(path) || <closed>(getAfter(path).data, uid)`.
  The checks are factored into small helpers (`saleClosed`, `lendClosed`,
  `swapClosed`, `campusClosed`, `sharedSaleFree`, …) so the rules stay well
  under the 1000-expression evaluation limit. No permission was widened: the
  "closed" conditions are identical to the original intent.
- **Files.** `firestore.rules`.
- **Verified.** Rules suite 24/24 PASS (was 11/21).

### BUG-02 — Critical — Listing creation had no server-side schema

- **Symptom.** Any signed-in, verified student could create a listing with
  arbitrary fields and values: negative or zero prices, already-sold status,
  mismatched stock, any image URL (including tracking pixels or other hosts),
  a different `sellerId`, unlimited text.
- **Root cause.** The create rule checked authentication, verification and
  quotas but not the document shape.
- **Fix.** New `validListingCreate()` in `firestore.rules`: exact required and
  allowed keys; `listingId` equals the document ID; `sellerId` equals the
  caller; text length bounds (title 1–150, description 1–2000, location 1–200,
  name 1–120, category 1–60, unit 1–20, condition 1–60); quantity 0 < q ≤ 1e6
  with initial = available = quantity; price 0 < p ≤ 1e8, `priceType` `unit`;
  status `active`; 1–5 images, each a Cloudinary `image/upload` HTTPS URL;
  `createdAt`/`updatedAt` must equal server time. The edit rule now also
  bounds title/description/location length. The app's form fields enforce the
  same limits (`maxLength`).
- **Files.** `firestore.rules`, `lib/features/sell/sell_screen.dart`,
  `lib/features/sell/edit_listing_screen.dart`.
- **Verified.** 9 new negative tests in `firestore_security.test.cjs`
  (phone, email, starts sold, partial stock, zero price, foreign image URL,
  no images, ID mismatch, other seller) and the publish tests: PASS.

### BUG-03 — Critical (privacy) — Seller email and phone number were published in every listing

- **Symptom.** `sell_screen.dart` copied the seller's email and phone number
  into the public `listings` document, which every signed-in account can read.
- **Fix.** The app no longer reads or sends them. The rules reject both fields
  on create. Buyers contact sellers through the in-app chat, which already
  exists. A one-time, dry-run-by-default operator script removes the fields
  from listings that already exist:
  `functions/scrub_listing_contacts.cjs` (see DATABASE_MIGRATION_GUIDE.md).
- **Files.** `lib/features/sell/sell_screen.dart`, `firestore.rules`,
  `functions/scrub_listing_contacts.cjs`,
  `functions/tests/scrub_listing_contacts.test.cjs`.
- **Verified.** Rules negatives PASS; scrub script emulator test PASS (dry run
  changes nothing; apply removes only the two fields; never prints values;
  re-run finds nothing). **Running it on live data: NOT VERIFIED (owner action).**

### BUG-04 — High — Conversation documents could be forged

- **Symptom.** A participant could create a conversation with any ID, forge
  `lastMessageSenderId`, set the other person's unread count to any number
  (e.g. 99), or set timestamps in the future. On reply, the peer's unread
  count could be set arbitrarily.
- **Fix.** `validConversationCreate()`: exact keys; ID must be
  `<listingId>_<sorted uid pair>` (one conversation per listing and pair, no
  duplicates); `lastMessageSenderId` is the caller; buyer unread 0, seller
  unread 1; text 1–2000; server timestamps; bounded name/title/category/images.
  Sender updates must increase the peer's unread count by exactly 1 and use
  server time. Participants cannot be changed. Outsiders still cannot read or
  write. "Mark as unread" on your own count still works.
  `chat_screen.dart` clamps names, titles and images to the same bounds.
- **Files.** `firestore.rules`, `lib/features/chat/chat_screen.dart`.
- **Verified.** New `market_chat_integrity.test.cjs` (22 checks) and existing
  `phase7_chat_security.test.cjs`: PASS.

### BUG-05 — High — Chat messages accepted extra fields and client-chosen timestamps

- **Fix.** Message create now allows only
  `messageId, conversationId, senderId, receiverId, text, type, createdAt` and
  requires `createdAt == request.time`, so messages cannot be back-dated or
  carry hidden payloads. Messages stay immutable.
- **Files.** `firestore.rules`. **Verified.** `market_chat_integrity` PASS.

### BUG-06 — Critical (web) — Flutter Web could not start

- **Symptom.** `DefaultFirebaseOptions.currentPlatform` threw on web, so the
  web build showed a blank or error screen.
- **Fix.** `lib/firebase_options.dart` builds the web options from
  `--dart-define` values (public client configuration, set in Vercel). If they
  are missing, the splash screen shows "Wastealth could not start" with Retry
  instead of crashing.
- **Verified.** Web build PASS; headless browser smoke PASS (with placeholder
  values). Real sign-in on web: NOT VERIFIED.

### BUG-07 — High (web) — Google sign-in and re-authentication did not work on web

- **Root cause.** `google_sign_in` 7.x's interactive `authenticate()` flow is
  not available on web. Verification submission and account-removal requests
  re-authenticate before the sensitive action, which also failed on web.
- **Fix.** `GoogleAuthService.signIn()` uses Firebase Auth's Google popup on
  web. New `reauthenticate(user)` uses `reauthenticateWithPopup` on web and the
  existing native credential flow on Android. Used by student verification and
  account removal.
- **Files.** `lib/services/google_auth_service.dart`,
  `lib/features/verification/student_verification.dart`,
  `lib/features/profile/account_removal_request.dart`.
- **Verified.** Analyzer and unit tests PASS. Live popup sign-in: NOT VERIFIED.

### BUG-08 — High (web) — Selling with photos crashed on web

- **Root cause.** The photo preview used `Image.file(File(path))` and the
  Cloudinary upload read the file by path. Neither works in a browser.
- **Fix.** Preview uses `Image.network(blob URL)` on web; upload sends bytes
  (`MultipartFile.fromBytes`) on every platform, with the existing size check.
- **Files.** `lib/features/sell/sell_screen.dart`,
  `lib/services/public_item_upload.dart`.

### BUG-09 — Medium (web) — Push notification start-up errors on web

- **Fix.** `PushNotificationService.start()` returns early on web. Web push
  needs a VAPID key and a service worker, which are not configured. This is
  listed as a future improvement.
- **Files.** `lib/core/notifications/push_notification_service.dart`.

### BUG-10 — Medium — Students saw developer error text

- **Symptom.** Messages such as "Permission denied. Please check your
  Firestore rules." and raw exception strings (`$e`) were shown in snackbars.
- **Fix.** Friendly, localized English and Bangla messages (e.g. "This action
  is not permitted. Make sure your student verification is approved, then try
  again.") in the sell, my listings, favourites, edit listing, edit profile,
  item details and orders screens.
- **Files.** listed screens and `lib/core/localization/ui_translations.dart`.

### BUG-11 — Medium — Verification review gaps

- **Symptom.** The student's name was never submitted, so the reviewer had no
  name to compare against the ID card. A rejected student never learned why.
  Two accounts claiming the same university ID were only detected at approval.
- **Fix.**
  - Verification form adds "Full name (as on ID card)" (2–120 characters).
    The rules accept it as an optional field (so older app builds can still
    submit), bound to the same validation.
  - Operator tools accept an optional plain-text rejection reason (≤300
    characters, no control characters or `<>`). It is stored as
    `rejectionReason` and shown to the student as "Reviewer note". Students
    cannot write it (rules tested).
  - The admin review page shows the submitted name and warns when another
    account has submitted the same university ID. The existing hashed
    `student_id_registry` check still blocks approval of a duplicate.
- **Files.** `lib/features/verification/student_verification.dart`,
  `firestore.rules`, `functions/review_student.cjs`,
  `functions/student_admin.cjs`.
- **Verified.** 9 new verification rule checks (name bounds, cannot self-set
  `verifiedName`, `rejectionReason`, `status: approved`, `validUntil`, foreign
  proof path, other account, valid submission, pending cannot resubmit) and a
  new operator test for reason validation: PASS.

### BUG-12 — High (web) — Supabase Edge Functions rejected browser calls (no CORS)

- **Fix.** New `supabase/functions/_shared/cors.ts`: answers preflight, and
  allows only origins listed in the `ALLOWED_WEB_ORIGINS` function secret.
  Other origins get 403. Native (no `Origin`) calls are unchanged.
  Authentication inside the functions is unchanged.
- **Files.** `_shared/cors.ts`, `_shared/cors_test.ts`,
  `student-proof-upload/index.ts`, `public-item-upload/index.ts`.
- **Verified.** `deno check` PASS, `deno test` 5/5 PASS. Deployed behaviour:
  NOT VERIFIED (owner must set the secret and redeploy).

### BUG-13 — Medium — Vulnerable npm dependencies

- `websocket-driver` (critical, via test-only `@firebase/rules-unit-testing`)
  and `semver` (moderate, via `firebase-admin`). Fixed with `npm audit fix`
  (lockfile-only, within declared ranges). `npm audit` now reports 0.

### BUG-14 — Low — Android app data included in device/cloud backups

- **Fix.** `android:allowBackup="false"` and `android:fullBackupContent="false"`
  so cached sign-in state is not copied to backups or extracted with adb.

### BUG-15 — Low — Generic web metadata

- `web/index.html` and `web/manifest.json` said "A new Flutter project".
  They now carry the Wastealth name and a JnU marketplace description.

### BUG-16 — Low — Duplicated public-key checks

- Two services each had a private copy of the "is this Supabase key public?"
  check. They now share `lib/core/release/supabase_public_config.dart`, which
  has unit tests (secret/service_role keys refused).

### Repository hygiene (not code bugs)

Removed from the delivered source: two JVM crash logs (~20 MB, contained local
machine paths), `.backup` copies of tests, an IDE `.iml` file, IDE/OS ephemeral
files with local Windows paths, `android/local.properties`,
`supabase/.temp` (contained the project ref and a database pooler URL with
user name), `functions/node_modules` (266 MB), `build/`, `.dart_tool/`.
`.gitignore` was extended so these do not return.

## Second-stage hardening (December 2026)

### BUG-17 — High (security) — Production photos used an unsigned Cloudinary preset

- Cause: `lib/services/public_item_upload.dart` posted straight to Cloudinary
  with a public, unsigned preset name. Anyone could reuse it.
- Fix: the app always uploads through the `public-item-upload` Edge Function,
  which checks the Firebase token, recent sign-in and approval, reserves
  quota in SQL, and signs the upload on the server. Production use needs an
  explicit `WASTEALTH_PUBLIC_UPLOAD_PRODUCTION=<project>` secret. New
  migration `202612210001_public_upload_production_limits.sql` (20 per
  student, 300 in total, 100 MB per 24 h). Errors map to friendly English and
  Bangla messages (`PublicUploadException`).
- Files: `lib/services/public_item_upload.dart`, `lib/features/sell/sell_screen.dart`,
  `lib/core/localization/ui_translations.dart`,
  `supabase/functions/public-item-upload/{index.ts,policy.mjs}`, the migration,
  `.env.example`, `scripts/vercel-build.sh`.
- Tests: `public_upload_policy.test.mjs` (6), `test/public_item_upload_test.dart` (2),
  `supabase/tests/public_upload_limits_test.sql`.

### BUG-18 — Medium (security) — Rules accepted any Cloudinary URL as a photo

- Fix: `trustedPhoto()` in `firestore.rules` accepts only signed-upload URLs
  (`amt41zp1`, `wastealth_public_<32 hex>`) for listings, swaps, lending and
  campus giveaways, on create. Emulator tests added for unsigned,
  foreign-cloud and query-string URLs.

### BUG-19 — Medium — App payloads could drift from the rules

- Fix: `lib/core/release/write_shapes.dart` builds listing, conversation and
  message payloads (with the rules' length limits). `sell_screen.dart` and
  `chat_screen.dart` use it. `test/write_shapes_rules_test.dart` (5) reads
  `firestore.rules` and fails if the key lists or limits disagree.

### BUG-20 — Medium (data safety) — Contact scrub could delete without a backup

- Fix: `functions/scrub_listing_contacts.cjs` `--apply` needs `--expect-count`
  and a new 0600 backup file outside the project (synced and read back first);
  per-document update preconditions; new `--verify` and `--restore`. Emulator
  test rewritten to cover each path.

### BUG-21 — Low — Unsafe release-signing configurations were accepted

- Fix: `android/app/build.gradle.kts` refuses a production keystore inside
  the project and the debug key/alias; `release_tools/verify_release_apk.sh`
  blocks APKs that are debug-signed, wrongly signed, wrong package,
  debuggable, backup-enabled or built without the public Supabase settings.

### BUG-22 — Low (web) — A first CSP draft would have broken Firebase on web

- Found by loading the release build under the enforced policy in headless
  Chromium: the FlutterFire SDK loader (inline) and `www.gstatic.com` were
  blocked. Fixed with verified sha256 hashes
  (`release_tools/csp_flutterfire_hashes.cjs`, checked in CI). The policy ships
  as report-only.

### Tooling added

`release_tools/owner_release_plan.cjs` (print-only owner commands),
`android_app_id.cjs` (application-ID switch), `verify_release_apk.sh`,
`run_policy_tests.sh`, `run_sql_tests.sh`, `csp_probe.cjs`,
`csp_flutterfire_hashes.cjs`, `format_dart.sh` with
`dart_format_equivalence.py`, and `deploy_surface.test.cjs`. All have tests
or were exercised as described in TEST_RESULTS.md.
