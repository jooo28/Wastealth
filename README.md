# Wastealth - JnU Student Marketplace

Wastealth is a marketplace **for verified students of Jagannath University
(JnU), Dhaka**. Students buy, sell, lend, borrow, swap and give away items on
campus, chat with each other in the app, and build a trust profile. It is not
a general public marketplace: before publishing, ordering or chatting, a
student must pass university ID verification, which a human reviewer approves.

- Flutter app for Android and Web, in English and Bangla (à¦¬à¦¾à¦‚à¦²à¦¾).
- Light theme **Moya** with olive cards; dark and system-dark theme
  **Obsidian Gold**.
- Firebase Authentication (Google) and Cloud Firestore for identity and data,
  protected by `firestore.rules`.
- Supabase (private bucket and Edge Function) for student ID-card images only.
- Cloudinary for listing photos.
- Local, audited operator tools for verification review. There is no admin
  screen in the student app.
- Payments: only demo options, labelled "(Demo)" ("Simulated payment - no money transferred").
  No real payment provider is integrated.

## Repository layout

| Path | What it is |
|---|---|
| `lib/` | Flutter app (`features/*` per screen area, `core/` shared, `services/` backend access) |
| `test/` | Flutter unit and widget tests |
| `firestore.rules`, `firestore.indexes.json`, `storage.rules` | Firebase security rules and indexes |
| `functions/` | Operator (admin) tools run locally with the Admin SDK, plus rules and policy tests in `functions/tests/`. Cloud Functions are **not** deployed (Spark plan); `index.js` and `legacy/` are reference only. |
| `supabase/` | Edge Functions, SQL migrations, `config.toml` |
| `release_tools/` | Release, preflight and test runners |
| `scripts/` | Vercel install and build scripts |
| `.github/workflows/` | CI (`ci.yml`) and the existing `industrial-ci.yml` |
| `vercel.json` | Flutter Web hosting config |

## Quick start

```bash
flutter pub get --enforce-lockfile
```

```bash
cp wastealth.public.example.json wastealth.public.json
```

```bash
flutter run --dart-define-from-file=wastealth.public.json
```

Full setup, including Web and the admin tools: **ENVIRONMENT_SETUP.md**.

## Checks

```bash
flutter analyze --no-pub
```

```bash
flutter test --no-pub
```

```bash
bash release_tools/run_rules_tests.sh
```

The last command runs the Firestore rules suite on the local emulator with a
`demo-*` project ID. It never touches real data.

## Documentation

| Document | Purpose |
|---|---|
| FINAL_AUDIT_REPORT.md | Overall result and A-E classification |
| OWNER_ACTION_CHECKLIST.md | Everything only the project owner can do (keys, secrets, registrations, deploys) |
| PRODUCTION_RELEASE_SEQUENCE.md | The safe order for taking the release live |
| BUG_FIX_REPORT.md | Every fix, with root cause and evidence |
| SECURITY_AUDIT_REPORT.md | Verification security, findings, credential handling |
| TEST_RESULTS.md | Every check: command, expected, actual, status |
| DEPLOYMENT_GUIDE.md | GitHub, Firestore rules, Supabase, Vercel, Android |
| ENVIRONMENT_SETUP.md | Tools, config templates, where each value goes |
| DATABASE_MIGRATION_GUIDE.md | Data clean-up for existing listings (backup, verify, restore) and the new SQL migration |
| RELEASE_CHECKLIST.md | What to check before and after going live |
| SECURITY.md | How to report a vulnerability |
| CONTRIBUTING.md | How to change code safely |

## Licence and ownership

A Jagannath University student project. All rights reserved by the project
owner unless a licence file says otherwise.
