'use strict';
const { test } = require('node:test');
const assert = require('node:assert/strict');
const { execFile } = require('node:child_process');
const { promisify } = require('node:util');
const fs = require('node:fs');
const os = require('node:os');
const { resolve, join } = require('node:path');
const { parseArgs, apply, readBackup } = require('../scrub_listing_contacts.cjs');
const run = promisify(execFile);

const tmp = fs.mkdtempSync(join(os.tmpdir(), 'wastealth-scrub-'));
const backupPath = (name) => join(tmp, `${name}-${Date.now()}-${Math.random().toString(16).slice(2)}.json`);

test('listing contact scrub: argument guards', () => {
  const emu = { FIRESTORE_EMULATOR_HOST: '127.0.0.1:8085' };
  const b = backupPath('args');
  assert.throws(() => parseArgs([], {}), /--project/);
  assert.throws(() => parseArgs(['--project', 'real-project', '--apply'], {}), /confirm-project/);
  assert.throws(() => parseArgs(['--project', 'real-project', '--apply', '--confirm-project', 'other-project'], {}), /confirm-project/);
  assert.throws(() => parseArgs(['--project', 'real-project'], emu), /demo/);
  assert.throws(() => parseArgs(['--project', 'demo-wastealth'], {}), /emulator/);
  assert.throws(() => parseArgs(['--project', 'real-project', '--delete-all'], {}), /Unknown/);
  assert.throws(() => parseArgs(['--project', 'real-project', '--page-size', '0'], {}), /page-size/);
  assert.throws(() => parseArgs(['--project', 'real-project', '--project', 'real-project'], {}), /Repeated/);
  // Apply needs a backup outside the project and the expected count.
  const confirm = ['--project', 'real-project', '--apply', '--confirm-project', 'real-project'];
  assert.throws(() => parseArgs([...confirm, '--expect-count', '3'], {}), /backup-file/);
  assert.throws(() => parseArgs([...confirm, '--backup-file', b], {}), /expect-count/);
  assert.throws(() => parseArgs([...confirm, '--backup-file', b, '--expect-count', '-1'], {}), /expect-count/);
  assert.throws(() => parseArgs([...confirm, '--backup-file', resolve(__dirname, '../../contacts.json'), '--expect-count', '3'], {}), /outside the project/);
  assert.throws(() => parseArgs([...confirm, '--backup-file', 'contacts.json', '--expect-count', '3'], {}), process.cwd().startsWith(resolve(__dirname, '../..')) ? /outside the project/ : /./);
  fs.writeFileSync(b, '{}');
  assert.throws(() => parseArgs([...confirm, '--backup-file', b, '--expect-count', '3'], {}), /already exists/);
  fs.unlinkSync(b);
  // Modes are exclusive; write-only options are refused elsewhere.
  assert.throws(() => parseArgs(['--project', 'real-project', '--verify', '--apply'], {}), /Choose one/);
  assert.throws(() => parseArgs(['--project', 'real-project', '--verify', '--confirm-project', 'real-project'], {}), /only used/);
  assert.throws(() => parseArgs(['--project', 'real-project', '--expect-count', '3'], {}), /only used with --apply/);
  assert.throws(() => parseArgs(['--project', 'real-project', '--restore', b], {}), /confirm-project/);
  // Defaults: dry run.
  assert.deepEqual(parseArgs(['--project', 'real-project'], {}), { mode: 'dry-run', project: 'real-project', pageSize: 300 });
  assert.deepEqual(parseArgs(['--project', 'real-project', '--verify'], {}), { mode: 'verify', project: 'real-project', pageSize: 300 });
  const ok = parseArgs([...confirm, '--backup-file', b, '--expect-count', '3'], {});
  assert.equal(ok.mode, 'apply');
  assert.equal(ok.expectCount, 3);
  assert.equal(ok.backupFile, b);
});

test('listing contact scrub: dry run, refused apply, backed-up apply, verify and restore', { timeout: 120000 }, async () => {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8085') throw Error('Requires localhost demo emulator');
  const { initializeApp, deleteApp } = require('firebase-admin/app');
  const { getFirestore, FieldValue } = require('firebase-admin/firestore');
  const app = initializeApp({ projectId: 'demo-wastealth' }, `scrub_${Date.now()}`);
  const db = getFirestore(app);
  const prefix = `scrub_${Date.now()}`;
  const refs = [0, 1, 2, 3, 4].map((i) => db.doc(`listings/${prefix}_${i}`));
  const script = resolve(__dirname, '../scrub_listing_contacts.cjs');
  const worker = (extra = []) => run(process.execPath, [script, '--project', 'demo-wastealth', '--page-size', '2', ...extra], { env: process.env, timeout: 30000 });
  const fails = async (extra) => { try { await worker(extra); } catch (e) { return e; } throw Error('expected the command to fail'); };
  const confirm = ['--confirm-project', 'demo-wastealth'];
  const original = {
    0: { sellerEmail: 'a@example.invalid', sellerPhone: '0100' },
    1: { sellerPhone: '0200' },
    3: { sellerEmail: 'd@example.invalid' },
    4: { sellerEmail: null },
  };
  try {
    // Start from a clean collection for exact counts.
    const stale = await db.collection('listings').get();
    await Promise.all(stale.docs.map((d) => d.ref.delete()));
    await refs[0].set({ title: 'a', sellerId: 'u1', ...original[0] });
    await refs[1].set({ title: 'b', sellerId: 'u2', ...original[1] });
    await refs[2].set({ title: 'c', sellerId: 'u3' });
    await refs[3].set({ title: 'd', sellerId: 'u4', ...original[3] });
    await refs[4].set({ title: 'e', sellerId: 'u5', ...original[4] });

    // Dry run: counts only, nothing changed.
    const dry = await worker();
    assert.doesNotMatch(dry.stdout, /example\.invalid|0100|0200/);
    const dryCounts = JSON.parse(dry.stdout);
    assert.equal(dryCounts.mode, 'dry-run');
    assert.equal(dryCounts.withContacts, 4);
    assert.equal(dryCounts.scanned, 5);
    assert.equal((await refs[0].get()).data().sellerEmail, 'a@example.invalid');

    // Verify before apply reports the remaining listings with exit code 3.
    const before = await fails(['--verify']);
    assert.equal(before.code, 3);
    assert.equal(JSON.parse(before.stdout).remaining, 4);

    // Apply with the wrong expected count changes nothing and writes no backup.
    const wrongBackup = backupPath('wrong');
    const wrong = await fails(['--apply', ...confirm, '--expect-count', '3', '--backup-file', wrongBackup]);
    assert.match(wrong.stderr, /Found 4 .*--expect-count is 3.*Nothing was changed/);
    assert.equal(fs.existsSync(wrongBackup), false);
    assert.equal((await refs[1].get()).data().sellerPhone, '0200');

    // Apply without a backup file is refused before any read.
    const noBackup = await fails(['--apply', ...confirm, '--expect-count', '4']);
    assert.match(noBackup.stderr, /backup-file/);

    // Correct apply: backup first (0600, complete), then only contact fields removed.
    const backup = backupPath('ok');
    const applied = JSON.parse((await worker(['--apply', ...confirm, '--expect-count', '4', '--backup-file', backup])).stdout);
    assert.equal(applied.mode, 'apply');
    assert.equal(applied.backedUp, 4);
    assert.equal(applied.scrubbed, 4);
    assert.equal(applied.changedSinceScan, 0);
    assert.match(applied.backupSha256, /^[a-f0-9]{64}$/);
    if (process.platform !== 'win32') assert.equal(fs.statSync(backup).mode & 0o777, 0o600);
    const saved = readBackup(backup, 'demo-wastealth');
    assert.equal(saved.count, 4);
    assert.deepEqual(saved.entries.find((e) => e.id === `${prefix}_0`).fields, original[0]);
    assert.deepEqual(saved.entries.find((e) => e.id === `${prefix}_4`).fields, original[4]);
    assert.equal(saved.entries.some((e) => e.id === `${prefix}_2`), false);
    assert.throws(() => readBackup(backup, 'demo-other'), /different project/);
    for (const ref of refs) {
      const d = (await ref.get()).data();
      assert.equal('sellerEmail' in d, false);
      assert.equal('sellerPhone' in d, false);
      assert.ok(d.title && d.sellerId);
    }

    // Verify: nothing remains, exit code 0.
    const after = await worker(['--verify']);
    assert.equal(JSON.parse(after.stdout).remaining, 0);

    // A second apply with a stale count is refused; with 0 it is a no-op.
    assert.match((await fails(['--apply', ...confirm, '--expect-count', '4', '--backup-file', backupPath('again')])).stderr, /Found 0/);

    // Restore puts the exact values back on the listings, nothing else.
    const restored = JSON.parse((await worker(['--restore', backup, ...confirm])).stdout);
    assert.equal(restored.restored, 4);
    assert.equal(restored.missing, 0);
    for (const i of [0, 1, 3, 4]) {
      const d = (await refs[i].get()).data();
      for (const [k, v] of Object.entries(original[i])) assert.deepEqual(d[k], v);
    }
    assert.equal('sellerEmail' in (await refs[2].get()).data(), false);
    const again = JSON.parse((await worker(['--restore', backup, ...confirm])).stdout);
    assert.equal(again.alreadyPresent, 4);
    assert.equal(again.restored, 0);

    // A listing edited after the backup was taken is left alone and reported.
    const race = backupPath('race');
    const raced = await apply(db, {
      pageSize: 2, project: 'demo-wastealth', backupFile: race, expectCount: 4, FieldValue,
      afterBackup: () => refs[1].update({ title: 'edited meanwhile' }),
    });
    assert.equal(raced.scrubbed, 3);
    assert.equal(raced.changedSinceScan, 1);
    assert.equal((await refs[1].get()).data().sellerPhone, '0200');
    assert.equal((await refs[1].get()).data().title, 'edited meanwhile');
  } finally {
    await Promise.all(refs.map((r) => r.delete()));
    await deleteApp(app);
  }
});

test.after(() => fs.rmSync(tmp, { recursive: true, force: true }));
