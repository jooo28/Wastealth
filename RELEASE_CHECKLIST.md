# RELEASE_CHECKLIST.md — JnUWastealth

Tick each item yourself. Items marked **(audit: PASS)** were checked in the
audit container. Everything else needs your accounts or a device. For the
full owner list see OWNER_ACTION_CHECKLIST.md; for the order see
PRODUCTION_RELEASE_SEQUENCE.md.

## A. Before deploying

- [ ] Git history scanned for leaked secrets; anything real rotated (OWNER_ACTION_CHECKLIST §1)
- [ ] If `supabase/.temp` or the original archive was ever shared: Supabase DB password reset
- [ ] `flutter analyze --no-pub` clean **(audit: PASS)**
- [ ] `flutter test --no-pub` all pass **(audit: PASS, 220/220)**
- [ ] `bash release_tools/run_rules_tests.sh` 0 failures **(audit: PASS, 24/24)**
- [ ] `bash release_tools/run_policy_tests.sh` all pass **(audit: PASS, 172/172)**
- [ ] `bash release_tools/run_sql_tests.sh` on a local throwaway PostgreSQL **(audit: PASS, 2/2)**
- [ ] `npm audit` in root and `functions/` → 0 **(audit: PASS)**
- [ ] GitHub Actions `ci.yml` green after push
- [ ] Application ID chosen; new package registered in Firebase; `android_app_id.cjs --apply` run and committed
- [ ] Production keystore created **outside** the repo; SHA-1/SHA-256 added to Firebase; `wastealth.public.json` created
- [ ] Browser API key restricted (origins + APIs); Vercel domain in Firebase Auth authorized domains

## B. Deploy (in this order)

- [ ] Supabase: `db push` (new quota migration); six secrets set; `student-proof-upload` and `public-item-upload` deployed; `curl` checks give 204 / 403 / `invalid_auth`
- [ ] Vercel **Preview** deployed with the public env vars; no CSP reports in the console
- [ ] Android build with `WASTEALTH_PRODUCTION_SIGNING=1 … --dart-define-from-file=wastealth.public.json`; `release_tools/verify_release_apk.sh` prints **PASS**
- [ ] Firestore rules deployed **in the same window** as the Vercel promotion and the Android release
- [ ] Contact scrub: dry run → `--apply --expect-count N --backup-file <outside project>` → `--verify` shows `remaining: 0`
- [ ] Old Cloudinary preset retired; its `curl` upload now fails
- [ ] Android API key restricted (packages, fingerprints, APIs)

## C. Smoke test: Web (Vercel Preview), then Android device

Use two test student accounts (A and B) and one operator.

- [ ] Opens without error; deep link (e.g. `/marketplace`) loads after refresh
- [ ] Light theme = Moya olive cards; dark/system dark = Obsidian Gold
- [ ] Switch English ↔ Bangla; new error texts appear in Bangla
- [ ] Google sign-in (web popup / Android account picker)
- [ ] A submits verification with name, ID, department, batch, session and ID-card photo
- [ ] A cannot publish, order or chat while pending
- [ ] Operator console shows A's name, ID card and any duplicate-ID warning; reject with a reason → A sees "Reviewer note"
- [ ] A resubmits → operator approves → A can publish (after a fresh sign-in prompt)
- [ ] B submits A's university ID → operator sees the duplicate warning; approval is refused
- [ ] A publishes a listing with photos (web: photo preview shows); the stored image URL contains `/amt41zp1/image/upload/v…/wastealth_public_`
- [ ] The listing document in the Firestore console has **no** `sellerEmail` / `sellerPhone`
- [ ] B (approved) opens the listing, chats; A gets the unread badge; reply works both ways
- [ ] B orders; A accepts; status updates on both sides
- [ ] Lending, swap and campus giveaway work with and without a photo
- [ ] Demo payment options are clearly labelled demo; no real payment is attempted
- [ ] Web: no CORS errors and no CSP reports in the browser console during uploads
- [ ] Android: notifications arrive (web push is not configured, by design)

## D. After going live

- [ ] Promote the Vercel Preview to Production
- [ ] Watch the Supabase function logs for 403 (origin), `quota_exceeded` or `not_configured` responses
- [ ] Watch Firestore usage for denied-write spikes (old app builds)
- [ ] Ask students to update the Android app
- [ ] Shred the contact backup after the agreed retention period

## Not done in this release (tracked in FINAL_AUDIT_REPORT.md §E)

Web push; enforcing the Content-Security-Policy (report-only now); showing
the verified name instead of the self-chosen seller name; the `dart format`
commit (prepared and proven safe: `release_tools/format_dart.sh`).
