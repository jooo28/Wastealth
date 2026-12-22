# OWNER_ACTION_CHECKLIST.md — JnUWastealth

Everything below needs **your** accounts, keys or decisions. None of it can be
done, or was done, from the audit environment. Do the items in the order of
PRODUCTION_RELEASE_SEQUENCE.md; the "Phase" column says where each one fits.

Most commands are printed, with your values filled in, by:

```bash
node release_tools/owner_release_plan.cjs --help
```

## What is already done in code (no action needed)

| Area | Done in this source | Your part |
|---|---|---|
| Cloudinary uploads | Unsigned upload removed from the app; server-signed `public-item-upload` with SQL quota; rules accept only signed URLs | Secrets, migration, deploy, retire the preset (items 4, 5, 14) |
| Firebase API keys | Planner prints exact restriction commands and API lists | Run them (items 8, 15) |
| Supabase CORS | Allow-list module; planner validates and prints `ALLOWED_WEB_ORIGINS` | Set the secret (item 4) |
| Android application ID | `release_tools/android_app_id.cjs` switches every file (dry run by default) | Choose the ID, register it in Firebase (items 2, 6) |
| Android signing | Gradle refuses keystores inside the project and the debug key; APK verifier | Create and guard the keystore (item 3) |
| Firestore rules | Rules and app payloads tested together (emulator + rule-shape tests) | Deploy together with the apps (item 11) |
| Contact clean-up | Dry run by default; apply needs expected count and a verified 0600 backup; verify and restore modes | Run it, keep and later delete the backup (items 12, 13) |
| CSP | Report-only header with verified FlutterFire hashes; local probe | Preview test, then enforce (item 16) |
| Formatting | Proven layout-only procedure with automatic rollback | Optional separate commit (item 17) |

## Checklist

### 1. Secrets and history — Phase 0
- [ ] Scan the real Git history for secrets (`gitleaks detect --source . --log-opts="--all"` or GitHub secret scanning). **Not verified by the audit**: the upload had no `.git`.
- [ ] If any Supabase `service_role`/`sb_secret_` key, Cloudinary API secret or Google service-account JSON was ever committed or shared: rotate it in its console.
- [ ] If the original ZIP or `supabase/.temp/` was shared: reset the Supabase database password.
- [ ] Turn on GitHub secret scanning and push protection for the repository.

### 2. Android application ID decision — Phase 0
- [ ] Choose the permanent ID. Recommended `bd.ac.jnu.wastealth` with the university's agreement; otherwise a reverse domain the team owns. It cannot change after the first Google Play upload.

### 3. Production signing key — Phase 0
- [ ] Create the keystore **outside** the project (`keytool` command in PRODUCTION_RELEASE_SEQUENCE.md phase 0.4). Never send it or its passwords to anyone, including AI tools.
- [ ] Store the keystore and passwords in a password manager plus one offline backup.
- [ ] Create `android/key.properties` from the example (git-ignored). Check that `git status` does not list it.
- [ ] Record the SHA-1 and SHA-256 fingerprints (needed in items 6, 8, 10).

### 4. Supabase — Phase 1 (planner section D)
- [ ] `supabase db push --dry-run` lists only the expected migration; then `supabase db push`.
- [ ] Set the six function secrets from an env file **outside** the project, then delete the file: `FIREBASE_PROJECT_ID`, `ALLOWED_WEB_ORIGINS`, `CLOUDINARY_CLOUD_NAME` (`amt41zp1`, must match the rules), `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET`, `WASTEALTH_PUBLIC_UPLOAD_PRODUCTION` (= the Firebase project ID).
- [ ] `supabase secrets list` shows all six names.
- [ ] Deploy `student-proof-upload` and `public-item-upload`.
- [ ] `curl` checks: allowed origin → `204`; other origin → `403`; no token → `{"code":"invalid_auth"}` (`not_configured` means a secret is missing).

### 5. Cloudinary credentials — Phase 1
- [ ] Copy the API key and secret from the Cloudinary console **only** into the Supabase env file of item 4. Never into the app, Vercel, GitHub or chat.

### 6. Firebase Android registration — Phase 1 (planner section A)
- [ ] Register the new package as an Android app in the **same** project (`waste2wealth-bc2b1`).
- [ ] Add the release SHA-1 and SHA-256.
- [ ] Download the new `google-services.json` into `android/app/` (it must list the old and new packages).
- [ ] `node release_tools/android_app_id.cjs --package YOUR.PACKAGE` (dry run), then with `--apply`; commit; run the tests.

### 7. Firebase Web — Phase 1 (planner section C)
- [ ] Register a Web app if not done; note its public API key and app ID.
- [ ] Add the Vercel production domain under Authentication → Settings → Authorized domains.

### 8. Browser API key restriction — Phase 1 (planner section B)
- [ ] Restrict the browser key to your HTTPS origins plus `PROJECT.firebaseapp.com` and `PROJECT.web.app`, and to the four listed APIs.

### 9. Vercel — Phase 1 and 3 (planner section E)
- [ ] Set `FIREBASE_WEB_API_KEY`, `FIREBASE_WEB_APP_ID`, `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` (publishable or anon key only; the build refuses others). A production build fails without the Supabase values, on purpose.
- [ ] Test a **preview** deployment first (phase 2); promote it to production in phase 3.

### 10. Android release builds — Phase 2
- [ ] Create `wastealth.public.json` from the example (public Supabase URL and publishable key only).
- [ ] Build with `WASTEALTH_PRODUCTION_SIGNING=1` and `--dart-define-from-file=wastealth.public.json` (app bundle for Play, APK for sideloading).
- [ ] `release_tools/verify_release_apk.sh … --package YOUR.PACKAGE --cert-sha256 YOUR_SHA256` prints `PASS`.
- [ ] Google Play: upload to internal testing; then add the **Play App Signing** SHA-1/SHA-256 to the Firebase Android app and to the Android key restriction (item 15).

### 11. Firestore rules — Phase 3 (planner section F)
- [ ] `bash release_tools/run_rules_tests.sh` passes on your machine.
- [ ] Deploy with `firebase deploy --only firestore:rules`, **in the same window** as the new web and Android releases.
- [ ] Complete the live smoke test in PRODUCTION_RELEASE_SEQUENCE.md phase 3.4 and keep the evidence.

### 12. Contact clean-up — Phase 4
- [ ] Follow DATABASE_MIGRATION_GUIDE.md step 2: dry run → apply with `--expect-count` and `--backup-file` outside the project → `--verify` returns `remaining: 0`.
- [ ] Record the printed `backupSha256` in the release notes.

### 13. Backup retention — after Phase 4
- [ ] Keep the backup encrypted for the agreed period (suggested 30 days), then `shred -u` it.

### 14. Retire the unsigned Cloudinary preset — Phase 5 (planner section G)
- [ ] Set `waste2wealth_unsigned` to signed or delete it; the planner's `curl` must fail; in-app photo upload still works.

### 15. Android API key restriction — Phase 5 (planner section B)
- [ ] Restrict to your package(s), release and Play signing fingerprints, and the five listed APIs. Keep the `com.example` debug fingerprint only while old test builds need it.

### 16. Enforce the Content-Security-Policy — Phase 5 (optional, recommended)
- [ ] No unexpected CSP reports on the preview and in production for about a week.
- [ ] Rename the header to `Content-Security-Policy` in `vercel.json`, update `release_tools/deploy_surface.test.cjs`, deploy, re-test sign-in, chat and photo upload.
- [ ] After any `flutter pub upgrade`, run `node release_tools/csp_flutterfire_hashes.cjs --check` (CI does this too).

### 17. Formatting — after the release is tagged (optional)
- [ ] `bash release_tools/format_dart.sh --apply` on a clean tree; commit the result on its own.

### 18. Decisions left to you
- [ ] R1: watch daily proof submissions; raise the 100-per-day total cap in a new migration only if real demand needs it.
- [ ] S-12: decide whether listings and chats should show the reviewer-verified name (needs a new server-written field and a backfill).
- [ ] Keep or delete `functions/index.js` and `functions/legacy/` (not deployable from this `firebase.json`).

### 19. GitHub CI — any time
- [ ] Push and confirm the three CI jobs pass on GitHub's runners (`flutter`, `firestore-rules`, `supabase-sql`). **Not verified by the audit.** The formatting step is informational and is expected to report changes until item 17.
- [ ] Protect the default branch: require the CI jobs before merging.
