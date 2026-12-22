# PRODUCTION_RELEASE_SEQUENCE.md — JnUWastealth

The order in which to take this release live. Every step is run **by the
project owner** on their own workstation with their own accounts. Nothing
here has been run against the live Firebase, Supabase, Cloudinary, Vercel or
Google Play accounts during the audit.

Why the order matters:

- The new Firestore rules reject listings and chats created by **old** app
  builds (they still send `sellerEmail` / `sellerPhone` and unsigned photo
  URLs). Rules and new apps go live together, in one short window (phase 3).
- The new apps upload photos only through the `public-item-upload` Edge
  Function. It must be live **before** the new apps (phase 1).
- The contact clean-up runs only after old builds can no longer write
  (phase 4).
- The old Cloudinary preset is retired last, once nothing uses it (phase 5).

Commands with real values come from the planner (print-only, never runs
anything):

```bash
node release_tools/owner_release_plan.cjs --supabase-ref YOUR_REF --web-origin https://YOUR-APP.vercel.app --android-package YOUR.PACKAGE --release-sha1 … --release-sha256 … --test-sha1 …
```

Its sections A–G are referred to below. Record each step's evidence (command
output or screenshot) in your release notes. That evidence is the live
verification this audit could not provide.

---

## Phase 0 — Prepare (no live changes)

1. **Repository.** Put this source into your real Git repository on a new
   branch. Scan the full history for secrets (`gitleaks detect` or GitHub
   secret scanning). If a real Supabase service key, Cloudinary secret or
   service-account JSON was ever committed, rotate it now (OWNER_ACTION_CHECKLIST.md §1).
2. **Local checks** (all must pass; see TEST_RESULTS.md for the commands):
   `flutter analyze`, `flutter test`, `bash release_tools/run_rules_tests.sh`,
   `bash release_tools/run_policy_tests.sh`, `bash release_tools/run_sql_tests.sh`
   (local throwaway Postgres).
3. **Choose the Android application ID.** Recommended:
   `bd.ac.jnu.wastealth` if Jagannath University agrees to its domain being
   used, otherwise a reverse domain the team controls. It cannot be changed
   after the first Google Play upload.
4. **Create the production signing key** outside the project folder. Keep the
   keystore and both passwords in a password manager plus an offline backup.
   Losing them means you can never update the app under the same listing.

   ```bash
   mkdir -p ~/wastealth-keys && chmod 700 ~/wastealth-keys
   ```

   ```bash
   keytool -genkeypair -v -keystore ~/wastealth-keys/wastealth-upload.jks -alias upload -keyalg RSA -keysize 4096 -validity 10000
   ```

   ```bash
   keytool -list -v -keystore ~/wastealth-keys/wastealth-upload.jks -alias upload
   ```

   Note the SHA-1 and SHA-256. Copy `android/key.properties.example` to
   `android/key.properties` (git-ignored) and fill it in.
5. **Public app settings for Android.** Copy `wastealth.public.example.json`
   to `wastealth.public.json` (git-ignored) and fill in the Supabase project
   URL and the **publishable** (or anon) key. Every Android build below uses
   it. Without it, verification and photo uploads are switched off in the
   app, and the APK verifier blocks the build.
6. **Generate the plan** with your real values (command above). Keep the
   output; it contains no secrets.

## Phase 1 — Backend that old and new apps both tolerate

None of these steps changes what the current app sees.

1. **Supabase database** (plan section D):
   `supabase db push --dry-run` must list only
   `202612210001_public_upload_production_limits.sql` (plus any earlier
   migration not yet applied). Then `supabase db push`.
2. **Supabase secrets and functions** (section D): write the env file
   outside the project, `supabase secrets set --env-file …`, delete the file,
   deploy `student-proof-upload` and `public-item-upload`. Run the three
   `curl` checks: expect `204`, `403` and `{"code":"invalid_auth"}`.
3. **Firebase Android app for the new package** (section A1–A2): register
   it in the **same** Firebase project, add the release SHA-1 and SHA-256,
   download the new `google-services.json` (it lists both packages).
4. **Switch the source to the new package** (section A3):

   ```bash
   node release_tools/android_app_id.cjs --package YOUR.PACKAGE
   ```

   ```bash
   node release_tools/android_app_id.cjs --package YOUR.PACKAGE --apply
   ```

   Commit, then run `flutter test` and `bash release_tools/run_policy_tests.sh`.
5. **Firebase Web app, browser key and domains** (sections B browser key, C):
   register the Web app if not done, restrict its browser key to your Vercel
   origin(s) and the Firebase auth domains, and add the Vercel domain to
   Authentication → Authorized domains.
6. **Vercel environment variables** (section E). Public values only.

Do **not** deploy `firestore.rules` yet.

## Phase 2 — Build and check the release candidates

1. **Web preview.** Push the branch; let Vercel build a **preview** (not
   production). In the browser console check that there are no
   `Content-Security-Policy` reports while signing in, opening a listing and
   chatting. Optionally also run the local probe with the policy enforced:

   ```bash
   node release_tools/csp_probe.cjs build/web vercel.json enforce /tmp/csp.png
   ```

2. **Android.** Build with production signing and verify the result:

   ```bash
   WASTEALTH_PRODUCTION_SIGNING=1 flutter build appbundle --release --dart-define-from-file=wastealth.public.json
   ```

   ```bash
   WASTEALTH_PRODUCTION_SIGNING=1 flutter build apk --release --dart-define-from-file=wastealth.public.json
   ```

   ```bash
   bash release_tools/verify_release_apk.sh build/app/outputs/flutter-apk/app-release.apk --package YOUR.PACKAGE --cert-sha256 YOUR_RELEASE_SHA256
   ```

   It must end with `PASS`. A debug-signed or wrongly signed APK, or one
   built without `wastealth.public.json`, prints `BLOCKED`. (On Windows the
   existing `BUILD_PRODUCTION_APK.ps1 -ReleaseApproved` does the same APK build.)
3. **Google Play (if used).** Upload the bundle to **internal testing** first.
   After the first upload, add the Play App Signing SHA-1/SHA-256 (Play
   Console → App integrity) to the Firebase Android app and to the Android API
   key restriction. Without this, Google sign-in fails in Play-installed
   builds.

## Phase 3 — Coordinated switch (short window)

1. Tell students that marketplace and chat writes pause for a few minutes and
   that they must update the app.
2. Keep a copy of the currently deployed rules for rollback (Firebase
   console → Firestore → Rules shows history), then deploy the new rules:

   ```bash
   bash release_tools/run_rules_tests.sh
   ```

   ```bash
   firebase deploy --only firestore:rules --project YOUR_FIREBASE_PROJECT_ID
   ```

3. Promote the Vercel preview to production. Publish the Android build
   (Play production track, or your APK distribution channel).
4. **Smoke test on the live system** with two approved test students (one
   Android, one web) and an operator. Record evidence for each:
   - sign in with Google on web and Android;
   - submit a verification with an ID photo; operator approves it with
     `functions/student_admin.cjs`; a second submission with the same student
     ID shows the duplicate warning; a rejection shows its reason;
   - publish a listing **with a photo** (goes through `public-item-upload`);
     the stored URL looks like `…/amt41zp1/image/upload/v…/wastealth_public_<32 hex>.jpg`;
   - a second student sees the listing without any email or phone number;
   - start a chat, exchange messages both ways, unread counts update;
   - lending, swap and campus giveaway with and without a photo;
   - an unverified account cannot publish or chat;
   - Bangla and English, light (Moya) and dark (Obsidian Gold) themes.
5. **Rollback, if a core flow fails:** redeploy the previous rules from the
   console history and roll back the Vercel deployment. This also brings back
   the old security problems, so fix forward as soon as possible.

## Phase 4 — Remove contact details from old listings

When old builds can no longer write (they are rejected by the rules from
phase 3), follow DATABASE_MIGRATION_GUIDE.md step 2 exactly: dry run → apply
with `--expect-count` and a backup file outside the project → `--verify`.
Keep the backup encrypted and delete it after the agreed period (suggested 30
days).

## Phase 5 — Retire old access and tighten

1. **Cloudinary** (section G): set the old unsigned preset to signed or delete
   it; the `curl` test must now fail. New photo uploads in the app must keep
   working (they use the server-signed path).
2. **Android API key** (section B): restrict it to your package(s) and
   certificate fingerprints. Keep the `com.example.waste2wealth` debug
   fingerprint (`--test-sha1`) only while old test builds still need it.
3. **Content-Security-Policy:** after a clean preview test (phase 2.1) and a
   week without unexpected reports, rename the `vercel.json` header from
   `Content-Security-Policy-Report-Only` to `Content-Security-Policy`, update
   `release_tools/deploy_surface.test.cjs` accordingly, and deploy.
4. **Formatting** (optional, separate commit after the release is tagged):

   ```bash
   bash release_tools/format_dart.sh --apply
   ```

   It proves the result is layout-only and restores everything if any check
   fails.
5. **Clean up:** delete the listing-contacts backup after its retention
   period; remove `~/wastealth-edge.env` if it still exists; confirm
   `android/key.properties` is not tracked (`git status`).
