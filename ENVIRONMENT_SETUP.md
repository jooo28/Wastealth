# ENVIRONMENT_SETUP.md — JnUWastealth

## Tool versions (what the audit used)

| Tool | Version | Used for |
|---|---|---|
| Flutter | 3.47.5 stable (Dart 3.13.4) | app; pinned in `scripts/vercel-install.sh` |
| Node.js | 22.x | rules tests, operator tools |
| Java | 21 | Firestore emulator, Android build |
| firebase-tools | 14.27.0 | emulator, rules deploy |
| Android SDK | platform 36, build-tools 36.0.0, NDK r28c | APK |
| Deno | 2.5 | type-checking and testing Edge Functions |
| Supabase CLI | current | deploying Edge Functions and secrets |

## First-time setup

```bash
flutter pub get --enforce-lockfile
```

```bash
(cd functions && npm ci --ignore-scripts)
```

```bash
npm ci --ignore-scripts
```

Copy the templates and fill them in locally. They are all git-ignored:

| Template | Copy to | Contains |
|---|---|---|
| `.firebaserc.example` | `.firebaserc` | Firebase project ID (operator machine) |
| `wastealth.public.example.json` | `wastealth.public.json` | Supabase URL and **publishable** key for Android builds |
| `.env.example` | reference only | every variable, grouped by where it belongs |

## Where each value goes

`.env.example` is the master list. Summary:

1. **Public client configuration**: compiled into the app; visible to anyone.
   - Android: `android/app/google-services.json` (local, git-ignored;
     download it from the Firebase console), `lib/firebase_options.dart`
     (committed; public Android client key),
     `wastealth.public.json` (local, `--dart-define-from-file`).
   - Web: Vercel environment variables → `--dart-define` in
     `scripts/vercel-build.sh`.
   - Allowed: Firebase web/Android config, Supabase URL, Supabase
     publishable/anon key, feature flags.
2. **Supabase Edge Function secrets** (`supabase secrets set …`): server-side.
   `FIREBASE_PROJECT_ID`, `ALLOWED_WEB_ORIGINS`, `CLOUDINARY_CLOUD_NAME`,
   `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET`,
   `WASTEALTH_PUBLIC_UPLOAD_PRODUCTION` (= the Firebase project ID; turns on
   signed photo uploads in production), cron secrets, the smart-alert service
   account. Load them from an env file kept outside the project
   (`supabase secrets set --env-file …`) and delete the file afterwards.
   `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` are supplied by Supabase.
3. **Operator workstation only** (shell environment, never committed):
   `WASTEALTH_FIREBASE_PROJECT`, `CONFIRM_STUDENT_PROJECT`, `SUPABASE_URL`,
   `SUPABASE_SERVICE_ROLE_KEY` (to read private ID-card images), and Google
   Application Default Credentials:

   ```bash
   gcloud auth application-default login
   ```

**Never** put a Supabase service_role or `sb_secret_` key, a Cloudinary API
key or secret, a service-account JSON, a keystore or the listing-contacts
backup into Vercel, Flutter defines, GitHub, or any file in this repo. The app and the web build both refuse
non-public Supabase keys.

## Running locally

Android (device or emulator):

```bash
flutter run --dart-define-from-file=wastealth.public.json
```

Web (needs a Firebase web app; the localhost origin must be in Firebase
authorized domains):

```bash
flutter run -d chrome --dart-define=FIREBASE_WEB_API_KEY=... --dart-define=FIREBASE_WEB_APP_ID=...
```

Firestore rules tests (local emulator, `demo-wastealth` project, never touches
real data):

```bash
bash release_tools/run_rules_tests.sh
```

Run one file:

```bash
RULES_TESTS_ONLY=functions/tests/market_chat_integrity.test.cjs bash release_tools/run_rules_tests.sh
```

Windows users can keep using the existing PowerShell scripts
(`RUN_INDUSTRIAL_CHECKS.ps1`, `release_tools/run_demo_regression.ps1`).

## Admin (student verification review)

On a trusted computer with the operator variables above:

```bash
node functions/student_admin.cjs
```

It opens a console on `http://127.0.0.1:8765` (local only). For each pending
student you can view the ID card, compare the submitted name and ID, see any
duplicate-ID warning, then approve (with the verified name and expiry) or
reject with an optional reason (≤300 characters, shown to the student).
Every action is audited.
