# Security policy

## Reporting a vulnerability

Please **do not** open a public GitHub issue for security problems, and do
not test against other students' accounts or data.

Report privately to the project maintainer through GitHub's
**Security → Report a vulnerability** (private advisory) on this repository.
Include what you found, how to reproduce it (with the local emulator if you
can), and what someone could do with it. You should get an answer within 7
days.

## Scope

In scope: `firestore.rules`, the Flutter app, Supabase Edge Functions and SQL,
the operator tools in `functions/`, and build and deployment configuration.

Especially important: anything that lets a student approve their own
verification, read another student's verification record or ID-card image,
use the marketplace without approval, or read private contact details.

## Rules for contributors

- Never commit credentials. Public client configuration (Firebase app config,
  Supabase publishable key) is fine; service-role or secret keys, Cloudinary
  API secrets, service-account JSON and signing keys are not.
  See ENVIRONMENT_SETUP.md.
- Never loosen `firestore.rules`, Supabase RLS or authentication checks to
  make a feature work. Add a test in `functions/tests/` that proves the new
  rule allows what it should and denies what it should not.
- Test rules only on the local emulator with a `demo-*` project.
