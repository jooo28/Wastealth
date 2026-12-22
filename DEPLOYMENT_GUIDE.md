# DEPLOYMENT_GUIDE.md — JnUWastealth

This guide covers GitHub, Firestore rules, Supabase, the Flutter Web build on
Vercel, and the Android APK. Nothing here was run against your live projects
during the audit. Do each step yourself and check the result.

> **Order matters.** Follow PRODUCTION_RELEASE_SEQUENCE.md for the full
> order; this guide explains each component. In short: Supabase (migration,
> secrets, functions) first; then the new rules together with the new apps;
> then the contact scrub (DATABASE_MIGRATION_GUIDE.md); then retire the old
> Cloudinary preset. The new `firestore.rules` rejects listing and chat
> documents in the old shapes and photos that did not come from the signed
> upload function.
> Students on old Android builds will not be able to publish listings or
> start chats until they update. Verification submission still works on old
> builds.

Placeholders: `YOUR_FIREBASE_PROJECT_ID` (currently `waste2wealth-bc2b1`),
`YOUR_PROJECT_REF` (Supabase), `your-app.vercel.app`.

## 1. GitHub repository

1. Check that the private files are not there (they are ignored by `.gitignore`):
   `android/key.properties`, `*.jks`, `.env*` (except `.env.example`),
   `wastealth.public.json`, `.firebaserc`, `supabase/.temp/`,
   service-account JSON, `functions/node_modules/`, `build/`.
2. `android/app/google-services.json` is **not** committed (it is git-ignored;
   `android/app/google-services.json.example` shows its shape). Each developer
   downloads it from the Firebase console. If an earlier commit already tracks
   it, run `git rm --cached android/app/google-services.json` before pushing.
   `lib/firebase_options.dart` stays committed: the app cannot compile without
   it, and it holds only the public Android client key (restrict that key).
3. **Scan the existing history** before pushing this release on top of it
   (this could not be done in the audit because the upload had no `.git`).
   Run Gitleaks 8.30.1 **from the repository root**, so `.gitleaks.toml` and
   `.gitleaksignore` apply (run elsewhere, they do not, and extra findings show):

   ```bash
   gitleaks git --log-opts="--all" --redact=100 .
   ```
   ```bash
   gitleaks dir --redact=100 .
   ```

   In the working folder, `gitleaks dir .` still reports your local
   `android/app/google-services.json`: it is real and git-ignored, so that
   finding is expected and is not published. Review every other finding;
   CI runs the same scan (`secret-scan` job) on every push and pull request.

   If it finds a real service-role key, Cloudinary secret, service-account
   JSON or keystore password, **rotate that credential first**. Then remove it
   from history (`git filter-repo`) and force-push. Rotation is what matters:
   rewriting history does not un-leak a key.
4. Push. GitHub Actions runs `.github/workflows/ci.yml`: the Gitleaks secret
   scan (full history and tree), analyze, unit tests,
   web build, the CSP hash check, the Firestore rules suite on the local
   emulator, the policy and release-tool tests, and the SQL tests on a
   throwaway PostgreSQL. It needs no secrets. The formatting step is
   informational until the separate formatting commit.

## 2. Firestore rules and indexes

You need the Firebase CLI (`npm i -g firebase-tools`) and owner or editor
access to the project.

```bash
firebase login
```

Run the emulator suite locally first. It must report 0 failures:

```bash
(cd functions && npm ci --ignore-scripts)
```

```bash
bash release_tools/run_rules_tests.sh
```

Deploy the rules:

```bash
firebase deploy --only firestore:rules --project YOUR_FIREBASE_PROJECT_ID
```

Indexes are unchanged in this release. Deploy them only if they are not
already deployed:

```bash
firebase deploy --only firestore:indexes --config firebase.indexes-only.json --project YOUR_FIREBASE_PROJECT_ID
```

Rollback: Firebase console → Firestore → Rules → History → restore the
previous version.

Then run the listing contact scrub (DATABASE_MIGRATION_GUIDE.md).

## 3. Supabase (private verification uploads)

You need the Supabase CLI and access to the project. This release adds one
migration, `202612210001_public_upload_production_limits.sql` (replaces the
photo-quota function body; no table or data change).

### 3.1 Secrets

```bash
supabase link --project-ref YOUR_PROJECT_REF
```

Put the secrets in a file **outside** the project (the planner,
`node release_tools/owner_release_plan.cjs`, prints it with your values),
then load it and delete it:

```bash
supabase secrets set --env-file ~/wastealth-edge.env
```

| Secret | Value |
|---|---|
| `FIREBASE_PROJECT_ID` | `waste2wealth-bc2b1` |
| `ALLOWED_WEB_ORIGINS` | `https://your-app.vercel.app` (comma-separated, exact origins) |
| `CLOUDINARY_CLOUD_NAME` | `amt41zp1` (must match `trustedPhoto()` in `firestore.rules`) |
| `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET` | from the Cloudinary console; **only** here |
| `WASTEALTH_PUBLIC_UPLOAD_PRODUCTION` | the Firebase project ID again; this explicit switch turns on production photo uploads |

`ALLOWED_WEB_ORIGINS` is a comma-separated list of exact origins (scheme +
host, no trailing slash). Add a preview domain only when you need to test it.
Browsers from any other origin are refused. The Android app sends no `Origin`
and is unaffected.

### 3.2 Migrations

```bash
supabase db push --dry-run
```

```bash
supabase db push
```

`202611260001_student_proofs.sql` (private bucket, restrictive RLS, quota
RPC) and `202612010001_public_upload_quota.sql` are unchanged.
`202612210001_public_upload_production_limits.sql` is new. All three were
tested on a throwaway PostgreSQL 16 (`release_tools/run_sql_tests.sh`).

### 3.3 Functions

```bash
supabase functions deploy student-proof-upload
```

```bash
supabase functions deploy public-item-upload
```

`verify_jwt = false` in `supabase/config.toml` is intentional. These
functions verify **Firebase** ID tokens themselves; Supabase's JWT check
would reject them.

Check, without uploading anything: an allowed origin gets `204` on
`OPTIONS`, another origin `403`, and a `POST` without a token
`{"code":"invalid_auth"}` (the planner prints these `curl` commands).
`{"code":"not_configured"}` means a secret is missing.

## 4. Flutter Web on Vercel

1. Firebase console → Project settings → Your apps → **Add app → Web**. Copy
   the web `apiKey` and `appId`. Under Authentication → Settings → Authorized
   domains, add `your-app.vercel.app`.
2. Restrict the browser API key to your origins and the Firebase auth
   domains, and to the Firebase APIs it needs. The planner prints the exact
   `gcloud services api-keys update` command.
3. Vercel → New Project → import the GitHub repo. Framework preset **Other**.
   `vercel.json` already sets:
   - install: `bash scripts/vercel-install.sh` (downloads Flutter 3.47.5 and checks its SHA-256, then runs `flutter pub get --enforce-lockfile`)
   - build: `bash scripts/vercel-build.sh`
   - output: `build/web`, SPA rewrite to `index.html`, security headers,
     cache rules.
4. Vercel → Settings → Environment Variables (Production and Preview). These
   are **public** values only:

   | Name | Required | Value |
   |---|---|---|
   | `FIREBASE_WEB_API_KEY` | yes | web API key from step 1 |
   | `FIREBASE_WEB_APP_ID` | yes | `1:<sender>:web:<hex>` |
   | `FIREBASE_PROJECT_ID` | no | defaults to the Android project |
   | `FIREBASE_AUTH_DOMAIN`, `FIREBASE_STORAGE_BUCKET`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_MEASUREMENT_ID` | no | from the web app config |
   | `SUPABASE_URL` | yes for Production (the build stops without it) | `https://YOUR_PROJECT_REF.supabase.co` (verification and photo uploads) |
   | `SUPABASE_PUBLISHABLE_KEY` | yes for Production | `sb_publishable_…` or the legacy anon key. **Never** the service_role/secret key; the build refuses it. |
   | `WASTEALTH_*_QUOTA`, `WASTEALTH_REMOTE_UI_FLAGS`, `WASTEALTH_DELETION_REQUESTS` | match the Android build | `true` only if enabled for Android |

5. Deploy a **Preview** first and test it (RELEASE_CHECKLIST.md §Web).
   Promote to Production only after that. The audit did not deploy anything.

Notes: the build uses `--no-web-resources-cdn`, so CanvasKit is served from
your domain (no dependency on Google's CDN for rendering). Firebase JS SDK
files are still loaded from `www.gstatic.com`. Web push notifications are not
configured and are skipped on web.

`vercel.json` sends a **report-only** Content-Security-Policy. Watch the
browser console on the preview for CSP reports. After `flutter pub upgrade`,
run `node release_tools/csp_flutterfire_hashes.cjs --check` (CI does too).
How to switch to enforcement: PRODUCTION_RELEASE_SEQUENCE.md phase 5.

## 5. Android release

1. One time: create an upload keystore **outside the repo**, then write
   `android/key.properties` (ignored by git):

   ```bash
   keytool -genkeypair -v -keystore ~/keys/wastealth-upload.jks -keyalg RSA -keysize 4096 -validity 10000 -alias upload
   ```

   ```properties
   storePassword=...
   keyPassword=...
   keyAlias=upload
   storeFile=/absolute/path/to/wastealth-upload.jks
   ```

   Add the keystore's SHA-1 and SHA-256 to the Firebase Android app (needed for
   Google sign-in), then download the new `google-services.json`.
2. Create `wastealth.public.json` from `wastealth.public.example.json`
   (public Supabase URL and publishable key only).
3. Build. On Windows, use the existing guarded script:
   `.\BUILD_PRODUCTION_APK.ps1 -ReleaseApproved`. On Linux or macOS:

   ```bash
   WASTEALTH_PRODUCTION_SIGNING=1 flutter build apk --release --dart-define-from-file=wastealth.public.json
   ```

   Without `WASTEALTH_PRODUCTION_SIGNING=1` the release build is signed with
   the **debug** key. That is fine for testing but must never be distributed.
   Production signing refuses a keystore inside the project folder and the
   debug key.
4. Check the APK before distributing (signer, package, debuggable, backups,
   Supabase settings):

   ```bash
   bash release_tools/verify_release_apk.sh build/app/outputs/flutter-apk/app-release.apk --package YOUR.PACKAGE --cert-sha256 YOUR_RELEASE_SHA256
   ```

5. Google Play: the application ID `com.example.waste2wealth` is rejected by
   Play. Register the new package as an Android app in the **same** Firebase
   project, download the new `google-services.json`, then:

   ```bash
   node release_tools/android_app_id.cjs --package YOUR.PACKAGE --apply
   ```

   Run it without `--apply` first to see the changes. It refuses until the
   new package is in `google-services.json`.
