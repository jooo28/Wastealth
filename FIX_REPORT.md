# FIX_REPORT: public GitHub release security pass

Project: Wastealth (Flutter + Firebase + Supabase student marketplace)
Firebase project `waste2wealth-bc2b1` | Android application ID `com.example.waste2wealth`
Date: 2026-12-21 | Tool: Gitleaks 8.30.1 (release tarball, SHA-256 verified against the release's checksum file)

> **Status: NOT production-ready and NOT yet cleared for a public push.** The
> code-side work in this pass is done and tested. Four owner-only checks
> remain open (section 10): Firebase API key restrictions, retiring the old
> Cloudinary preset, GitHub protections, and final pre-push review.

No secret value appears anywhere in this report, in the scan output or in the overlay ZIP.

---

## 1. Scope and method

1. **Original audit environment.** The initial audit ran on a fresh extraction
   of `JnUWastealth-FINAL-PRODUCTION-READY.zip` (SHA-256 checked against its
   sidecar). The owner's Windows project folder was not directly accessible
   during that initial audit.
2. **Subsequent owner-side verification.** The owner later checked the local
   Git ignore rules and scanned a temporary copy of 572 Git candidate files
   (approximately 4.81 MB) with Gitleaks 8.30.1. The scan returned
   `no leaks found`. This result applies to that candidate copy, not to every
   ignored or generated file in the working directory.
3. **Scope limitations.** Ignored local files such as `google-services.json`,
   build outputs, logs and `supabase/.temp/` were not part of the candidate
   scan. Their exclusion was checked separately with Git ignore commands.
4. **Changes after the initial audit.** The owner subsequently initialized
   Git and made local documentation/example updates, including this report.
   No files were staged or committed during these checks.


## 2. Findings and severity

| ID | Severity | Finding | Status |
|----|----------|---------|--------|
| F-1 | **Medium** | The previous audit pass changed `.gitignore` so that `android/app/google-services.json` would be committed. A public push would publish the Android API key, both OAuth client IDs, the signing-certificate SHA-1 and the project number. This contradicted the owner's original `.gitignore` and the owner's own release tooling, which treats the file as private. | **Fixed:** git-ignored again; placeholder template added |
| F-2 | Low (accepted, conditional) | `lib/firebase_options.dart:88` holds the Firebase **Android client API key** (Gitleaks `gcp-api-key`). It is a real key, but it is public client configuration, not a secret. | **Acknowledged** by exact fingerprint. **Requires owner key restriction** (section 6) |
| F-3 | Info | `.agents/skills/firebase-ai-logic-basics/SKILL.md:228` (`generic-api-key`): a documentation placeholder UUID | **False positive**, allowlisted narrowly |
| F-4 | Info | `release_tools/automation_credential_setup.cjs:62` (`generic-api-key`): the Google IAM enum constant `KEY_ALG_RSA_2048` | **False positive**, allowlisted narrowly |
| F-5 | Low | `.gitignore` gaps, all now ignored: `key.properties` outside `android/`; `*.env` files such as `worker.env`; `*firebase-adminsdk*.json`; `**/.firebaserc`; `.npmrc` / `.netrc`; `*.p8`, `*.mobileprovision`, `*.ppk`, SSH keys; `*.ipa` / `*.dSYM`; `*.bak` / `*.dump` / `*.sql.gz`; Firebase emulator exports; `.firebase/`; `supabase/.branches/` | **Fixed** |
| F-6 | Low | No automated secret scanning in CI | **Fixed:** new `secret-scan` job in `ci.yml` |
| F-7 | Low | `DEPLOYMENT_GUIDE.md` said `google-services.json` is committed and recommended an unpinned `gitleaks:latest` Docker image with the deprecated `detect` command | **Fixed** (docs) |
| F-8 | Low | `release_tools/android_app_id.test.cjs` copied the developer's local `google-services.json`. Once that file is ignored, 3 of its tests would fail in CI and in any fresh clone (reproduced: 169/172). | **Fixed:** synthetic fixture; 172/172 |
| F-9 | **Medium** (owner action) | The old Cloudinary **unsigned** upload preset `waste2wealth_unsigned` was used by the original app. Its live state is **NOT VERIFIED**. Any old APK or web build still in use contains the preset name, and a public repo makes it easy to find. | **Open:** owner action (section 10) |
| F-10 | Info | Firestore and Storage rules, the Supabase Edge Functions and the credential-handling scripts were reviewed for unsafe exposure | No exposure found (section 7) |
| F-11 | Low | A pull request can edit `.gitleaks.toml` / `.gitleaksignore` to hide its own leak | **Open:** owner should require review of these files (section 10) |
| F-12 | Info | The owner's operator tool `release_tools/production_engineering.cjs` (source backup/overlay allowlist) does not carry the new top-level `.gitleaks.toml` / `.gitleaksignore` | Left unchanged on purpose: `final_overlay_manifest.json` pins that file's hash. The owner can add both names to its `TOP` pattern later. |

**Correction to the previous audit pass.** That report attributed F-4 to
`TYPE_GOOGLE_CREDENTIALS_FILE`. The value Gitleaks actually captures on that
line is `KEY_ALG_RSA_2048`, verified this pass. Both are public Google API
enum constants, so the classification (false positive) does not change.

## 3. Gitleaks findings: evidence and decision

**Allowlist policy.** Every suppression is scoped to **one rule + one exact
file + one exact non-secret value** (`condition = "AND"`). Fingerprint entries
are scoped to file + rule + line. No directory, rule or path pattern is
allowlisted. The default ruleset is fully kept (`[extend] useDefault = true`).

### 3.1 `android/app/google-services.json:31` (`gcp-api-key`)
- **What it is:** the Firebase Android API key in the platform config file
  downloaded from the Firebase console. The same key value is in
  `lib/firebase_options.dart` (identical hash).
- **Classification:** a real Google API key, used as public Firebase client
  configuration. It is not a server secret. The file also holds OAuth client
  IDs and a certificate SHA-1, which are identifiers, not credentials.
- **Decision:** **not allowlisted.** The file is now **git-ignored** (F-1), so
  it is never published.
  - A Gitleaks scan of the *working folder* still reports it. This is expected
    and correct, because the file really is on disk.
  - Scans of what would be *published* (Git mode, or a `git archive` export)
    do not report it.
- **Rotation:** not required on this evidence. The key ships in every APK by
  design; restrict it instead (section 6).

### 3.2 `lib/firebase_options.dart:88` (`gcp-api-key`)
- **What it is:** the FlutterFire-generated `FirebaseOptions.android.apiKey`.
- **Evidence it is client configuration:**
  - The Firebase client SDK needs it at runtime.
  - It is compiled into every APK.
  - Firebase documents these API keys as identifiers, not secrets. Access
    control is enforced by `firestore.rules` and `storage.rules`.
  - The web build does **not** embed a key in source. It reads
    `FIREBASE_WEB_API_KEY` at build time.
- **Why it stays tracked:** `lib/main.dart` imports this file. Ignoring it
  would break `flutter analyze`, `flutter test` and every build, both in CI and
  in fresh clones.
- **Decision:** acknowledged in `.gitleaksignore` by the exact fingerprint
  `lib/firebase_options.dart:gcp-api-key:88`.
  - **Tested:** a different (synthetic) key added to the same file is still
    reported.
  - If this key moves or changes, Gitleaks reports it again for review.
- **Condition:** this is acceptable only once the key is restricted (section 6,
  NOT VERIFIED). GitHub's own secret scanning may still raise a "Google API
  Key" alert. Close it as "used in tests / not a secret" only after the
  restriction is in place.

### 3.3 `.agents/skills/firebase-ai-logic-basics/SKILL.md:228` (`generic-api-key`)
- **What it is:** third-party agent-skill documentation. It shows an
  *example* App Check debug-token log line containing the placeholder UUID
  that begins `123a4567-b89c-12d3-`, a documentation pattern, not a token
  issued for this project.
- **Evidence:**
  - App Check debug tokens are generated per device and registered in the
    console. None is registered from this file.
  - The value is a textbook sequential placeholder.
- **Decision:** a `.gitleaks.toml` allowlist for `generic-api-key`, this file
  only, with that exact value anchored (`^…$`). The documentation is kept
  unchanged.
- **Tested:**
  - Another value in the same file is still reported.
  - The same UUID placed in `README.md` is still reported.

### 3.4 `release_tools/automation_credential_setup.cjs:62` (`generic-api-key`)
- **What it is:** the request body of the Google IAM
  `serviceAccounts.keys.create` call. The flagged text is the **enum value**
  for the `keyAlgorithm` field (`KEY_ALG_RSA_2048`, a constant published in
  Google's API reference). It matched only because the property name contains
  "key".
- **Evidence:**
  - The value is a fixed API constant.
  - The script never writes the generated key to the repository. It holds the
    key in memory, writes a temporary env file with mode 0600 and exclusive
    create (`wx`) inside an owner-only ACL temp directory, uploads it to
    Supabase secrets, then deletes the directory.
  - It never prints the key, and it deletes a newly created key if the upload
    step is not reached.
- **Decision:** a `.gitleaks.toml` allowlist for `generic-api-key`, this file
  only, with that exact value anchored.
- **Tested:**
  - The same constant in `release_tools/owner_release_plan.cjs` is still
    reported.
  - A different synthetic `apiKey` value in this file is still reported.

## 4. Files changed (the overlay ZIP contains exactly these 10)

| File | Type | What changed and why |
|------|------|----------------------|
| `.gitignore` | modified | **F-1:** `google-services.json` and `GoogleService-Info.plist` are ignored at any depth (the `*.example` template stays trackable). **F-5:** the patterns listed in section 2. The outdated comment saying the file is "intentionally tracked" was replaced. |
| `.gitleaks.toml` | **new** | Extends the full default ruleset. Two value-scoped allowlists (F-3, F-4) with justification comments. |
| `.gitleaksignore` | **new** | One exact-fingerprint acknowledgement (F-2) with justification and the restriction condition. |
| `android/app/google-services.json.example` | **new** | Placeholder template (`REPLACE_WITH_…`) showing the file's shape and where to download the real file. Valid JSON; Gitleaks reports nothing. |
| `.github/workflows/ci.yml` | modified | **F-6:** new `secret-scan` job. Details below the table. |
| `release_tools/android_app_id.test.cjs` | modified | **F-8:** builds a synthetic `google-services.json` from tracked `firebase.json` + `lib/firebase_options.dart` instead of copying the local file. Assertions unchanged. |
| `DEPLOYMENT_GUIDE.md` | modified | **F-7:** the file is not committed; `git rm --cached` advice if an earlier commit tracks it; pinned Gitleaks commands, which must be run from the repo root. |
| `ENVIRONMENT_SETUP.md` | modified | `google-services.json` is local and ignored; `firebase_options.dart` is committed. |
| `SECURITY_AUDIT_REPORT.md` | modified | The credentials section now reflects the new handling. |
| `FIX_REPORT.md` | **new** | This report. |

**How the `secret-scan` job works:**
- It downloads Gitleaks 8.30.1 and verifies its pinned SHA-256.
- It runs `gitleaks git --log-opts="--all"` (full history; checkout uses
  `fetch-depth: 0`) and then `gitleaks dir .`, both with `--redact=100`.
- It runs with a read-only token, `persist-credentials: false`, a SHA-pinned
  checkout action and no secrets.

**Untouched.** No application feature, UI, business logic, Firebase
integration, security rule, Edge Function, migration or Dart file was
changed.

**Before you overlay: check your files.** The ZIP replaces 6 existing files.
If your `D:\JnUWastealth` copy of any of them differs from the baseline, merge
by hand instead of overwriting.

```powershell
Get-FileHash -Algorithm SHA256 D:\JnUWastealth\.gitignore
```

| File | Expected baseline SHA-256 (first 16) | New SHA-256 (first 16) |
|------|------|------|
| `.gitignore` | `02b82ab59329612f` | `a0468319375fe0cd` |
| `.github/workflows/ci.yml` | `fd3badd6b115e033` | `99f6630f41641618` |
| `DEPLOYMENT_GUIDE.md` | `ec6aa262defb22c6` | `2038184e053cd37d` |
| `ENVIRONMENT_SETUP.md` | `7213d6a8c397ceef` | `5eb338fd97244653` |
| `SECURITY_AUDIT_REPORT.md` | `fd6e3bcbd075e3c9` | `0a48e83d0e23caad` |
| `release_tools/android_app_id.test.cjs` | `03a9dc10b37a3350` | `153a250fdab15e1f` |

**The overlay deletes nothing.** Your local `android/app/google-services.json`
stays where it is: the Android build needs it, and it is now ignored by Git.

## 5. Gitleaks results: before and after

All runs used `--redact=100`, from the repository root.

| Scan | Before | After |
|------|--------|-------|
| `gitleaks dir .` on the full working folder (includes the local, ignored `google-services.json`) | **4** findings (the 4 reported) | **1** finding: `android/app/google-services.json:31`. Expected and **not suppressed**, because the real local file is on disk. It is git-ignored, so it is not published. |
| Publishable set: what `git add -A` would commit (simulated in scratch; 572 files) | would have published `google-services.json` | `google-services.json` excluded |
| `gitleaks git --log-opts="--all" .` on the simulated first commit | n/a | **0** findings |
| `gitleaks dir .` on a `git archive HEAD` export of that commit | n/a | **0** findings |
| CI `secret-scan` step, run as written on a simulated CI clone | n/a | **0** findings, exit 0 (both history and tree) |
| Same CI step after committing a synthetic fake key | n/a | **1** finding, exit 1 (the job fails as intended) |
| Allowlist narrowness: 5 synthetic values planted next to or outside the allowlisted spots | n/a | **5 of 5 detected** |

**The working folder is not "clean", by design:** one real local credential
file remains and is reported. The **publishable** content scans with 0
unacknowledged findings: 2 false positives allowlisted by exact value, and 1
public client key acknowledged by exact fingerprint, conditional on key
restriction.

**Run the scan from the repository root.** Run elsewhere (for example
`gitleaks dir D:\JnUWastealth` from another folder), Gitleaks will not find
`.gitleaksignore`, and the path-anchored allowlists will not match. The scan
then fails closed and reports all findings again.

Planted-value checks: a pattern-shaped synthetic "secret" was planted in each of:
- `lib/firebase_options.dart`
- `SKILL.md`
- `README.md`
- `release_tools/owner_release_plan.cjs`
- `automation_credential_setup.cjs`

All were synthetic random strings, generated for the test and discarded with
the scratch copy.

## 6. Firebase and Supabase credential exposure

**These are the restrictions the owner must apply in Google Cloud Console.**
Nothing cloud-side was changed in this pass. The current live state of each is
**NOT VERIFIED**. `node release_tools/owner_release_plan.cjs [arguments]` prints the
exact `gcloud services api-keys update` commands.

| Key | Where it lives | Application restriction | API restriction |
|-----|----------------|------------------------|-----------------|
| Firebase Android API key | `lib/firebase_options.dart` (tracked), `android/app/google-services.json` (local) | **Android apps:** package `com.example.waste2wealth` + the **release** signing SHA-1. After the first Play upload, add the Play App Signing SHA-1. Use a separate key for debug builds, if needed. | Identity Toolkit, Token Service (`securetoken`), Cloud Firestore, Firebase Installations, FCM Registration |
| Firebase Web API key | Vercel env `FIREBASE_WEB_API_KEY` (not in source) | **HTTP referrers:** the exact Vercel production domain(s) and the Firebase auth domain | Identity Toolkit, Token Service, Cloud Firestore, Firebase Installations |

The API list matches the SDKs in `pubspec.yaml`: `firebase_auth`,
`cloud_firestore` and `firebase_messaging`. The app has no Firebase Storage
SDK.

| Credential | In the repository? | Evidence |
|-----------|--------------------|----------|
| Supabase service-role key | **No** | Read only inside Edge Functions (`SUPABASE_SERVICE_ROLE_KEY`, provided by Supabase), used server-side for the quota RPC, and never returned. Gitleaks and pattern scans: none in the tree. |
| Supabase publishable/anon key | No (build-time `--dart-define`) | `wastealth.public.json` is git-ignored; a placeholder `wastealth.public.example.json` is tracked. |
| Cloudinary API secret | **No** | Edge secret only. It signs uploads server-side, and the signature is never returned to clients. |
| Firebase service-account JSON | **No** | It exists only as a Supabase secret (`SMART_ALERT_GOOGLE_SERVICE_ACCOUNT`), created by `automation_credential_setup.cjs` without touching disk in the repo. |
| Android signing keystore, `key.properties` | **No** | Ignored. Gradle refuses a keystore inside the project, and refuses the debug key, for production signing. A template `android/key.properties.example` is tracked. |
| Database connection URL / password | **No** | Never present in the tree or the local history. `supabase/.temp/` (CLI state) is ignored. |

**Rotation required:** none, on the evidence available here. This is
conditional on the owner's real-history scan (section 10). If that scan finds a
real server secret, rotate it **first**, then rewrite the history.

## 7. Rules, Edge Functions and scripts: review results

- **`firestore.rules` / `storage.rules`:**
  - No unconditional `allow ... if true`, `allow read;` or `allow write;`.
  - Student ID proofs: owner create-only, with size and type checks; read,
    update and delete are `false`.
  - The 24-case emulator regression suite passes (section 9).
- **Supabase Edge Functions** (`student-proof-upload`, `public-item-upload`,
  `smart-campus-alerts`, `campus-automation`, `wastealth-qa-credential-probe`):
  - Secrets are read only from the environment.
  - Responses are fixed codes (`{code}`), never raw errors or env values.
  - All `catch` blocks return generic codes.
  - CORS uses an exact-origin allowlist (`ALLOWED_WEB_ORIGINS`); there is no
    `*`.
  - Firebase ID tokens are verified with issuer, audience and required claims.
  - Worker secrets are compared in constant time.
  - `wastealth-qa-credential-probe` is marked *Temporary QA only*. It returns
    only status codes. **Do not deploy it to production.**
- **Credential-handling scripts** (`release_tools/automation_*.cjs`,
  `*.ps1`):
  - No secret values are logged. Messages say "never printed".
  - Errors are mapped to an allowlist of safe messages.
  - Temporary credential material uses restrictive ACLs or modes and is
    removed afterwards.

## 8. GitHub Actions audit

| Check | `ci.yml` | `industrial-ci.yml` |
|-------|----------|---------------------|
| Token permissions | `contents: read` | `contents: read` |
| `pull_request_target` / privileged PR runs | none | none |
| Secrets used | none (only fixed, non-secret CI placeholders) | none |
| Deployment steps | none | none |
| Actions pinned to commit SHA | yes. `checkout` v4.2.2 = `11bd7190...` and `setup-node` v4.4.0 = `49933ea5...`, both verified against the upstream tags | yes (same pins) |
| `persist-credentials: false` | all jobs | all jobs |
| Script injection from event data | none | `flutter_revision` input passed via `env` and regex-validated |
| Downloads verified | Flutter SDK (SHA-256), Gitleaks (SHA-256, new) | Flutter fetched by exact 40-hex revision |

**Remaining low-severity note (not changed):** `npm install -g
firebase-tools@14.27.0` is version-pinned but has no lockfile, so it runs
package install scripts. The token is read-only and no secrets are available,
so impact is limited.

## 9. Tests executed

Run on a copy with `android/app/google-services.json` **removed**, to mirror a
fresh public clone and CI:

| Test | Command | Result |
|------|---------|--------|
| Static analysis | `flutter analyze --no-pub` (Flutter 3.47.5, after `pub get --enforce-lockfile`) | **PASS**, no issues |
| Unit and widget tests | `flutter test --no-pub` | **PASS**, 220/220 |
| Policy, operator and release-tool tests (+ Python format-equivalence test) | `bash release_tools/run_policy_tests.sh` | **PASS**, 172/172. Before the F-8 fix: 169/172, which is how the problem was found. |
| Release-tool tests with the local `google-services.json` present | `node --test` app-id, deploy-surface, owner-plan, production-engineering | **PASS**, 21/21 |
| Firestore rules regression (local emulator, demo project) | `bash release_tools/run_rules_tests.sh` | **PASS**, 24/24 |
| Supabase SQL tests (throwaway local PostgreSQL 16) | `bash release_tools/run_sql_tests.sh` | **PASS**, 2/2 suites |
| Edge Function type-check | `deno check` on the 5 functions + `_shared/cors.ts` (isolated copy) | **PASS**, 6/6 |
| Edge Function CORS tests | `deno test _shared/cors_test.ts` | **PASS**, 5/5 |
| CSP hash check | `node release_tools/csp_flutterfire_hashes.cjs --check` | **PASS** |
| Gitleaks before/after, narrowness and CI-step checks | section 5 | as reported in section 5 |

**Not run, and why:**
- **Android APK build:** no Android, Gradle or Dart source changed, and a
  release build needs the owner's signing keystore. `.gitignore` does not
  affect local builds.
- **Web release build** (`scripts/vercel-build.sh`): no Dart, web or build
  script changed. Analyze and the test suite cover the Dart sources.
- **Formatting check:** informational only in CI.
- **Device, live Firebase, live Supabase, live Cloudinary and Vercel
  checks:** out of scope. They need owner credentials, and this pass made no
  live calls.

**Note on network.** During the rules run, the Firebase CLI's update or
metadata request to `firebase-public.firebaseio.com` was blocked by this
environment's network policy. The emulator tests do not use that request, and
they passed.

## 10. Remaining risks and manual actions (owner)

Do these in order, before making the repository public:

1. **Scan the real folder and the real history.** This audit could not see
   either. Run from `D:\JnUWastealth` (the repo root):

   ```powershell
   gitleaks dir --redact=100 .
   ```
   Expected: only `android/app/google-services.json`. Anything else must be
   reviewed.

   If the folder already has Git history, or once it is pushed to a private
   remote:
   ```powershell
   gitleaks git --log-opts="--all" --redact=100 .
   ```
   Expected: 0. Fingerprints in `.gitleaksignore` are file:rule:line, and they
   matched in Git mode in testing.

   If any real secret appears, **rotate it first**, then remove it with
   `git filter-repo`.
2. **Check what Git would publish** before the first commit:
   ```powershell
   git status --ignored --short
   ```
   Confirm that `google-services.json`, `key.properties`, keystores, `.env*`,
   `.firebaserc`, `supabase/.temp/`, `*.log` and `build/` are listed as
   ignored (`!!`).

   If a previous commit tracked `google-services.json`, run:
   ```powershell
   git rm --cached android/app/google-services.json
   ```
3. **Restrict both Firebase API keys** as listed in section 6.
4. **Retire the Cloudinary preset `waste2wealth_unsigned`**: set it to Signed,
   or delete it. Do this only after the new app and the `public-item-upload`
   function are live and photo upload works.

   Confirm with the planner's `curl` check (section G), which must then fail.
   Ideally do this **before** going public.
5. **Turn on GitHub protections** once the repository exists:
   - secret scanning and push protection
   - branch protection on `main`, with the `secret-scan` job required
   - a CODEOWNERS (or ruleset) rule requiring review of `.gitleaks.toml`,
     `.gitleaksignore` and `.github/workflows/**` (F-11)
6. **Do not deploy** `wastealth-qa-credential-probe` to production.
7. **Optional:** add `.gitleaks.toml` and `.gitleaksignore` to the `TOP`
   pattern in `release_tools/production_engineering.cjs`, so the owner's
   backup/overlay tool carries them (F-12). If you do, regenerate its pinned
   manifest.

Every item above is owner-only and **NOT VERIFIED** here.

## 11. Explicit confirmation

During this pass:
- **No deployment** was performed: Firebase, Supabase, Vercel or any other
  service.
- **Nothing was pushed to GitHub.** The local Git repository is initialized,
  but no commits exist and no files are staged.
- **No credential was rotated, deleted, disabled or created.** This includes
  Firebase keys, Supabase secrets, service-account keys, signing keys and the
  Cloudinary preset.
- **No production cloud setting was changed**, and no live API, console or
  database was contacted.
- **Git was initialized locally after the original audit.** `git log --all
  --oneline` returned no commits; `git diff --cached --name-only` confirmed
  zero staged files. No commit, push or deployment was performed.
- **No existing file was deleted from the project.**
- **No secret value was displayed** in any report, log excerpt or file. All
  Gitleaks runs used `--redact=100`.
