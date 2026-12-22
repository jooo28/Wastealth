'use strict';
// Guards what a `firebase deploy` or a Vercel deploy can change.
// Run: node --test release_tools/deploy_surface.test.cjs
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const root = path.join(__dirname, '..');
const read = (p) => JSON.parse(fs.readFileSync(path.join(root, p), 'utf8'));

test('firebase.json deploys Firestore rules only (no functions, hosting or storage)', () => {
  const cfg = read('firebase.json');
  for (const key of ['functions', 'hosting', 'storage', 'database', 'remoteconfig', 'extensions']) {
    assert.equal(key in cfg, false, `firebase.json must not declare "${key}"`);
  }
  assert.equal(cfg.firestore.rules, 'firestore.rules');
});

test('Vercel CSP is report-only until tested on a preview, and keeps the strict parts', () => {
  const v = read('vercel.json');
  const all = v.headers.flatMap((h) => h.headers);
  assert.equal(all.some((h) => h.key === 'Content-Security-Policy'), false,
    'enforcing CSP must only be switched on after a preview test (see PRODUCTION_RELEASE_SEQUENCE.md)');
  const csp = all.find((h) => h.key === 'Content-Security-Policy-Report-Only');
  assert.ok(csp, 'report-only CSP present');
  for (const part of ["object-src 'none'", "frame-ancestors 'none'", "base-uri 'self'"]) {
    assert.ok(csp.value.includes(part), part);
  }
  assert.equal(/'unsafe-eval'/.test(csp.value), false, 'no unsafe-eval');
  assert.ok(all.some((h) => h.key === 'X-Frame-Options' && h.value === 'DENY'));
});
