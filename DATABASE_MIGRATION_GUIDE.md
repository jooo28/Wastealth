# DATABASE_MIGRATION_GUIDE.md — JnUWastealth

## Summary

| Store | Schema change in this release | Data change needed |
|---|---|---|
| Firestore | New **optional** fields: `student_verifications.studentName` (client), `student_verifications.rejectionReason` (Admin SDK only). Stricter validation of new `listings`, `conversations` and `messages`. New listing, swap, lending and campus photos must be signed-upload URLs (`trustedPhoto()` in the rules); existing photos are not re-checked. | **Yes**: remove `sellerEmail` / `sellerPhone` from existing listings (step 2) |
| Supabase SQL | One new migration, `202612210001_public_upload_production_limits.sql`: `create or replace` of the photo-upload quota function with production limits. No table, column or data change. The earlier migrations are byte-identical to the previous release. | No |
| Supabase Storage | None | No |

No existing field is renamed or removed by the rules. Existing documents stay
readable. Old conversations and messages remain readable and can still be
replied to (the reply rules only check the fields being changed). Existing
listings keep their old photo URLs; edits that do not touch `imageUrls` are
unaffected.

## Step 1 — Back up

Two backups protect different things. Do the first if you can, the second is
built into the scrub script and is mandatory.

1. **Full Firestore export** (needs the Blaze plan and a Cloud Storage
   bucket; not available on the current Spark plan):

   ```bash
   gcloud firestore export gs://YOUR_BACKUP_BUCKET/pre-audit-2026 --project YOUR_FIREBASE_PROJECT_ID
   ```

2. **Field backup written by the scrub script** (works on Spark). Before it
   changes anything, `--apply` writes every value it is about to remove to a
   new JSON file that you name. See step 2.

## Step 2 — Remove seller contact details from existing listings

Older app builds wrote the seller's email and phone number into every public
listing. `functions/scrub_listing_contacts.cjs` deletes those two fields and
nothing else. Its terminal output contains counts only, never the values.

**When:** only after the new rules and the new app builds are live (see
PRODUCTION_RELEASE_SEQUENCE.md). Before that, old builds could still write the
fields, and the rules would not yet reject them.

### 2.1 Prepare (operator workstation)

```bash
gcloud auth application-default login
```

```bash
(cd functions && npm ci --ignore-scripts)
```

Make a private folder **outside the project** for the backup. It will hold
students' email addresses and phone numbers.

```bash
mkdir -p ~/wastealth-private && chmod 700 ~/wastealth-private
```

### 2.2 Dry run (read-only, the default)

```bash
node functions/scrub_listing_contacts.cjs --project YOUR_FIREBASE_PROJECT_ID
```

Output looks like
`{"mode":"dry-run","project":"…","scanned":120,"withContacts":87}`.
Write down `withContacts`: it is the `--expect-count` for the next step.

### 2.3 Apply, with backup

```bash
node functions/scrub_listing_contacts.cjs --project YOUR_FIREBASE_PROJECT_ID --apply --confirm-project YOUR_FIREBASE_PROJECT_ID --expect-count 87 --backup-file ~/wastealth-private/listing-contacts-backup.json
```

What happens, in order:

1. The arguments are checked. The run stops if the project names differ, the
   backup path is inside the project folder, or the backup file already
   exists.
2. All listings are scanned. If the number with contact fields is not
   exactly `--expect-count`, it stops with "Nothing was changed".
3. The backup is written with exclusive create and mode `0600`, synced to
   disk, read back and checked. If any of that fails, nothing is changed.
4. Each listing is updated only if it has not changed since the scan (an
   update-time precondition). A listing edited in the meantime is left as it
   is and counted in `changedSinceScan`.

Output looks like
`{"mode":"apply",…,"withContacts":87,"backedUp":87,"backupSha256":"…","scrubbed":87,"changedSinceScan":0,"missing":0}`.
Exit code `4` means some listings were skipped (`changedSinceScan` or
`missing`). Run 2.2 and 2.3 again with a **new** backup file name for those.

Record `backupSha256` in your release notes. It lets you check later that the
backup file was not altered.

### 2.4 Verify (read-only)

```bash
node functions/scrub_listing_contacts.cjs --project YOUR_FIREBASE_PROJECT_ID --verify
```

Exit code `0` and `"remaining":0` means done. Exit code `3` means some
listings still have the fields.

Then open the app as a second student and check a few listings: the seller's
name is shown, the email and phone are not.

### 2.5 Rollback (only to undo a mistaken apply)

```bash
node functions/scrub_listing_contacts.cjs --project YOUR_FIREBASE_PROJECT_ID --restore ~/wastealth-private/listing-contacts-backup.json --confirm-project YOUR_FIREBASE_PROJECT_ID
```

This puts the backed-up fields back on listings that still exist and do not
have them. It never overwrites a value and never creates a listing.
Restoring makes the contact details public again, so use it only if the
scrub itself caused a problem.

### 2.6 Handling the backup file

- It contains personal data. Never commit it, upload it to chat, e-mail it, or
  put it in a shared drive. The script refuses to write it inside the project.
- Keep it encrypted (for example an encrypted disk or `gpg -c`) for a short,
  agreed period (suggested: 30 days after 2.4 passes), then delete it:

  ```bash
  shred -u ~/wastealth-private/listing-contacts-backup.json
  ```

### Safety properties

These are tested against the emulator in
`functions/tests/scrub_listing_contacts.test.cjs`:

- dry run is the default; no writes without `--apply` plus a matching
  `--confirm-project`, a matching `--expect-count`, and a new backup file
  outside the project;
- a wrong count changes nothing and writes no backup;
- the backup holds exactly the removed values, is mode `0600`, and is bound to
  its project;
- only `sellerEmail` and `sellerPhone` are removed; title, seller ID and all
  other fields are unchanged;
- a listing edited during the run is skipped, not overwritten;
- `--verify` reports what remains; `--restore` puts back exactly the backed-up
  values and is idempotent;
- refuses a `demo-*` project outside the emulator, and a real project inside it;
- pages through listings in document-ID order (`--page-size`, default 300).

## Step 3 — Verification documents

Nothing to migrate. `studentName` is optional; pending submissions from old
app builds without it can still be reviewed (the reviewer enters the verified
name at approval, as before). `rejectionReason` is written only by
`review_student.cjs` / `student_admin.cjs` when an operator gives a reason.

## Supabase

One new migration: `202612210001_public_upload_production_limits.sql`. It
replaces the body of `wastealth_reserve_public_upload` (per user 20 photos per
24 h, all users 300 per 24 h, 100 MB per 24 h). No table or data changes;
grants are unchanged. Check before pushing:

```bash
supabase db push --dry-run
```

The output should list only this migration. Then:

```bash
supabase db push
```

Tested locally on PostgreSQL 16 with `release_tools/run_sql_tests.sh`
(throwaway database; the script refuses remote hosts).
`supabase/automation_schedule.manual.sql` is a manual, optional cron setup
and was not changed.
