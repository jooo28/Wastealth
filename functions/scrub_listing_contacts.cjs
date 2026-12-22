'use strict';
// Trusted operator only. One-time data migration for the 2026 audit.
//
// Older app builds copied the seller's email address and phone number into
// every public `listings` document (fields `sellerEmail` and `sellerPhone`).
// Listings are readable by every signed-in account, so those fields exposed
// students' personal contact details. The current app no longer writes them
// and firestore.rules now rejects them on create. This script removes the two
// fields from listings that already exist. Nothing else is changed.
//
// Modes (see DATABASE_MIGRATION_GUIDE.md for the full procedure):
//
// 1. Dry run (default, read-only). Prints counts only.
//      node functions/scrub_listing_contacts.cjs --project P
//
// 2. Apply. Needs the count from the dry run and a NEW backup file outside
//    the project folder. The backup holds the removed values (personal data):
//    it is written with mode 0600, synced and read back before any listing is
//    changed. Each listing is updated only if it has not changed since the
//    scan (update-time precondition).
//      node functions/scrub_listing_contacts.cjs --project P --apply \
//        --confirm-project P --expect-count N --backup-file /secure/dir/contacts-backup.json
//
// 3. Verify (read-only). Exit code 0 when no listing still has the fields,
//    3 when some remain.
//      node functions/scrub_listing_contacts.cjs --project P --verify
//
// 4. Restore (rollback). Puts the backed-up fields back on listings that
//    still exist and do not have them. Use only to undo a mistaken apply.
//      node functions/scrub_listing_contacts.cjs --project P --restore /secure/dir/contacts-backup.json \
//        --confirm-project P
//
// Values are never printed. Uses Application Default Credentials
// (gcloud auth application-default login). Against the emulator: set
// FIRESTORE_EMULATOR_HOST and use a demo-* project.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');

const FIELDS = ['sellerEmail', 'sellerPhone'];
const FLAGS = ['--apply', '--verify'];
const VALUED = ['--project', '--confirm-project', '--page-size', '--backup-file', '--expect-count', '--restore'];
const BACKUP_FORMAT = 'wastealth-listing-contacts-backup';
const PROJECT_ROOT = path.resolve(__dirname, '..');
const FAILED_PRECONDITION = 9;
const NOT_FOUND = 5;

function insideProject(p) {
  const rel = path.relative(PROJECT_ROOT, path.resolve(p));
  return rel === '' || (!rel.startsWith('..') && !path.isAbsolute(rel));
}

function parseArgs(argv, env = process.env) {
  const seen = new Set();
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (!FLAGS.includes(a) && !VALUED.includes(a)) throw Error(`Unknown argument: ${a}`);
    if (seen.has(a)) throw Error(`Repeated argument: ${a}`);
    seen.add(a);
    if (VALUED.includes(a)) {
      if (!argv[i + 1] || argv[i + 1].startsWith('--')) throw Error(`Missing value for ${a}`);
      i++;
    }
  }
  const get = (name) => { const i = argv.indexOf(name); return i < 0 ? undefined : argv[i + 1]; };
  const project = get('--project');
  const restore = get('--restore');
  const mode = argv.includes('--apply') ? 'apply' : argv.includes('--verify') ? 'verify' : restore ? 'restore' : 'dry-run';
  if ([argv.includes('--apply'), argv.includes('--verify'), restore !== undefined].filter(Boolean).length > 1) {
    throw Error('Choose one of --apply, --verify or --restore');
  }
  const pageSize = get('--page-size') === undefined ? 300 : Number(get('--page-size'));
  if (typeof project !== 'string' || !/^[a-z][a-z0-9-]{4,29}$/.test(project)) throw Error('--project is required');
  if (!Number.isInteger(pageSize) || pageSize < 1 || pageSize > 500) throw Error('--page-size must be 1-500');
  if (env.FIRESTORE_EMULATOR_HOST && !project.startsWith('demo-')) throw Error('The emulator requires a demo-* project');
  if (!env.FIRESTORE_EMULATOR_HOST && project.startsWith('demo-')) throw Error('A demo-* project requires the emulator');

  const writes = mode === 'apply' || mode === 'restore';
  if (writes && get('--confirm-project') !== project) throw Error(`--${mode} requires a matching --confirm-project`);
  if (!writes && get('--confirm-project') !== undefined) throw Error('--confirm-project is only used with --apply or --restore');
  if (mode !== 'apply' && (get('--backup-file') !== undefined || get('--expect-count') !== undefined)) {
    throw Error('--backup-file and --expect-count are only used with --apply');
  }

  const out = { mode, project, pageSize };
  if (mode === 'apply') {
    const backupFile = get('--backup-file');
    const expect = get('--expect-count');
    if (!backupFile) throw Error('--apply requires --backup-file (a new file outside the project folder)');
    if (insideProject(backupFile)) throw Error('--backup-file must be outside the project folder (it holds personal data and must never be committed)');
    if (fs.existsSync(backupFile)) throw Error('--backup-file already exists; choose a new file name');
    if (expect === undefined || !/^[0-9]{1,7}$/.test(expect)) throw Error('--apply requires --expect-count N (the count from the dry run)');
    out.backupFile = path.resolve(backupFile);
    out.expectCount = Number(expect);
  }
  if (mode === 'restore') out.backupFile = path.resolve(restore);
  return out;
}

function hasContacts(data) {
  return FIELDS.some((f) => Object.prototype.hasOwnProperty.call(data, f));
}

// Scans every listing in document-ID order. Calls onMatch(doc) for each
// listing that still has a contact field.
async function scan(db, pageSize, onMatch) {
  let scanned = 0;
  let last = null;
  for (;;) {
    let query = db.collection('listings').orderBy('__name__').limit(pageSize);
    if (last) query = query.startAfter(last);
    const page = await query.get();
    if (page.empty) break;
    for (const doc of page.docs) {
      scanned++;
      if (hasContacts(doc.data())) await onMatch(doc);
    }
    last = page.docs[page.docs.length - 1];
    if (page.size < pageSize) break;
  }
  return scanned;
}

function sha256(text) {
  return crypto.createHash('sha256').update(text).digest('hex');
}

// Writes the backup with exclusive create and mode 0600, syncs it to disk,
// then reads it back and checks it before anything is changed.
function writeBackup(file, project, entries) {
  const body = JSON.stringify({
    format: BACKUP_FORMAT, version: 1, project, createdAt: new Date().toISOString(),
    fields: FIELDS, count: entries.length, entries,
  });
  const fd = fs.openSync(file, 'wx', 0o600);
  try {
    fs.writeSync(fd, body);
    fs.fsyncSync(fd);
  } finally {
    fs.closeSync(fd);
  }
  try { const dir = fs.openSync(path.dirname(file), 'r'); fs.fsyncSync(dir); fs.closeSync(dir); } catch (_) { /* best effort */ }
  const again = fs.readFileSync(file, 'utf8');
  if (again !== body) throw Error('Backup read-back mismatch; nothing was changed');
  const parsed = readBackup(file, project);
  if (parsed.entries.length !== entries.length) throw Error('Backup entry count mismatch; nothing was changed');
  return sha256(again);
}

function readBackup(file, project) {
  const parsed = JSON.parse(fs.readFileSync(file, 'utf8'));
  if (parsed.format !== BACKUP_FORMAT || parsed.version !== 1) throw Error('Not a listing contacts backup file');
  if (parsed.project !== project) throw Error('Backup belongs to a different project');
  if (!Array.isArray(parsed.entries) || parsed.entries.length !== parsed.count) throw Error('Backup is incomplete');
  for (const e of parsed.entries) {
    if (typeof e.id !== 'string' || !e.id || e.id.includes('/')) throw Error('Backup has an invalid listing id');
    for (const k of Object.keys(e.fields || {})) if (!FIELDS.includes(k)) throw Error('Backup has an unexpected field');
  }
  return parsed;
}

async function dryRun(db, { pageSize }) {
  let withContacts = 0;
  const scanned = await scan(db, pageSize, async () => { withContacts++; });
  return { scanned, withContacts };
}

async function verify(db, { pageSize }) {
  const { scanned, withContacts } = await dryRun(db, { pageSize });
  return { scanned, remaining: withContacts };
}

async function apply(db, { pageSize, project, backupFile, expectCount, FieldValue, afterBackup }) {
  const found = [];
  const scanned = await scan(db, pageSize, async (doc) => { found.push(doc); });
  if (found.length !== expectCount) {
    throw Error(`Found ${found.length} listings with contact fields but --expect-count is ${expectCount}. Nothing was changed. Run the dry run again.`);
  }
  if (found.length === 0) return { scanned, withContacts: 0, backedUp: 0, scrubbed: 0, changedSinceScan: 0, missing: 0 };
  const entries = found.map((doc) => {
    const data = doc.data();
    const fields = {};
    for (const f of FIELDS) if (Object.prototype.hasOwnProperty.call(data, f)) fields[f] = data[f];
    return { id: doc.id, updateTime: doc.updateTime.toDate().toISOString(), fields };
  });
  const backupSha256 = writeBackup(backupFile, project, entries);
  if (afterBackup) await afterBackup(); // test hook: simulates an edit made during the run

  const counts = { scanned, withContacts: found.length, backedUp: entries.length, backupSha256, scrubbed: 0, changedSinceScan: 0, missing: 0 };
  const update = {};
  for (const f of FIELDS) update[f] = FieldValue.delete();
  for (let i = 0; i < found.length; i += 20) {
    await Promise.all(found.slice(i, i + 20).map(async (doc) => {
      try {
        await doc.ref.update(update, { lastUpdateTime: doc.updateTime });
        counts.scrubbed++;
      } catch (e) {
        if (e.code === FAILED_PRECONDITION) counts.changedSinceScan++;
        else if (e.code === NOT_FOUND) counts.missing++;
        else throw e;
      }
    }));
  }
  return counts;
}

async function restore(db, { project, backupFile }) {
  const backup = readBackup(backupFile, project);
  const counts = { entries: backup.entries.length, restored: 0, alreadyPresent: 0, missing: 0, changedDuringRestore: 0 };
  for (const e of backup.entries) {
    const ref = db.collection('listings').doc(e.id);
    const snap = await ref.get();
    if (!snap.exists) { counts.missing++; continue; }
    const data = snap.data();
    const put = {};
    for (const [k, v] of Object.entries(e.fields)) if (!Object.prototype.hasOwnProperty.call(data, k)) put[k] = v;
    if (Object.keys(put).length === 0) { counts.alreadyPresent++; continue; }
    try {
      await ref.update(put, { lastUpdateTime: snap.updateTime });
      counts.restored++;
    } catch (e2) {
      if (e2.code === FAILED_PRECONDITION) counts.changedDuringRestore++;
      else throw e2;
    }
  }
  return counts;
}

// Kept for callers of the first version: dry run, or apply without a backup
// is no longer possible through the command line.
async function scrubListingContacts(db, opts) {
  if (opts.apply) return apply(db, opts);
  return dryRun(db, opts);
}

module.exports = { parseArgs, scrubListingContacts, dryRun, verify, apply, restore, readBackup, insideProject, FIELDS };

if (require.main === module) {
  (async () => {
    const args = parseArgs(process.argv.slice(2));
    const { initializeApp, applicationDefault } = require('firebase-admin/app');
    const { getFirestore, FieldValue } = require('firebase-admin/firestore');
    initializeApp(process.env.FIRESTORE_EMULATOR_HOST ? { projectId: args.project } : { projectId: args.project, credential: applicationDefault() });
    const db = getFirestore();
    const run = { 'dry-run': dryRun, verify, apply, restore }[args.mode];
    const counts = await run(db, { ...args, FieldValue });
    console.log(JSON.stringify({ mode: args.mode, project: args.project, ...counts }));
    if (args.mode === 'verify' && counts.remaining > 0) process.exitCode = 3;
    if (args.mode === 'apply' && (counts.changedSinceScan || counts.missing)) process.exitCode = 4;
  })().catch((e) => { console.error(e.message); process.exitCode = 1; });
}
