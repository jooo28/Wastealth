# Contributing

1. Branch from `main`. Keep each change focused.
2. Keep the architecture: Flutter + Firebase (Auth, Firestore) + Supabase
   (private verification images only) + Cloudinary (listing photos).
3. Keep the design: Moya light theme with olive cards, Obsidian Gold dark
   theme, JnU branding, English and Bangla. Add a Bangla translation for every
   new user-visible string (`lib/core/localization/ui_translations.dart`).
4. Show students friendly messages, never raw exceptions or rule names.
5. Before opening a pull request, run:

   ```bash
   flutter analyze --no-pub
   ```

   ```bash
   flutter test --no-pub
   ```

   ```bash
   bash release_tools/run_rules_tests.sh
   ```

   ```bash
   bash release_tools/run_policy_tests.sh
   ```

6. Any change to `firestore.rules` needs emulator tests for both the allowed
   and the denied case. Do not delete or weaken a failing test; fix the cause.
   If you change a listing, conversation or message field, update
   `lib/core/release/write_shapes.dart` too; `test/write_shapes_rules_test.dart`
   fails when the app and the rules disagree.
7. Any data change to existing documents goes in a script that defaults to a
   dry run, needs `--apply --confirm-project <id>` and an expected count, and
   writes a private backup before changing anything (see
   `functions/scrub_listing_contacts.cjs`), plus a note in
   DATABASE_MIGRATION_GUIDE.md.
8. No credentials in commits (see SECURITY.md).
9. Photos: only the signed `public-item-upload` path. If the Cloudinary cloud
   or public-ID format changes, update `trustedPhoto()` in `firestore.rules`;
   `public_upload_policy.test.mjs` checks that they match.
10. After `flutter pub upgrade`, run `node release_tools/csp_flutterfire_hashes.cjs`
    and update the CSP hashes in `vercel.json` if `--check` fails.
