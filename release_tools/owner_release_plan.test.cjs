'use strict';
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { validate, plan, parse, validateOrigin, fingerprint, rulesCloud } = require('./owner_release_plan.cjs');
const base = { supabaseRef: 'abcdefghijklmnopqrst', webOrigins: ['https://wastealth.vercel.app'] };

test('origins must be exact production https hosts', () => {
  assert.equal(validateOrigin('https://wastealth.vercel.app'), 'https://wastealth.vercel.app');
  for (const bad of ['http://wastealth.vercel.app', 'https://wastealth.vercel.app/', 'https://*.vercel.app', 'https://wastealth.vercel.app:8443', 'https://localhost', 'https://Wastealth.vercel.app', 'https://wastealth.vercel.app/path', 'https://-bad.vercel.app', 'wastealth.vercel.app'])
    assert.throws(() => validateOrigin(bad), undefined, bad);
});

test('every planner-accepted origin is also accepted by the Edge Function CORS parser', () => {
  const cors = fs.readFileSync(path.join(__dirname, '../supabase/functions/_shared/cors.ts'), 'utf8');
  const edge = new RegExp(/const ORIGIN = \/(.+)\/;/.exec(cors)[1]);
  for (const o of ['https://wastealth.vercel.app', 'https://market.example.edu.bd']) assert.ok(edge.test(validateOrigin(o)), o);
});

test('fingerprints are normalised and length checked', () => {
  assert.equal(fingerprint('aa'.repeat(20), 20, 'x'), Array(20).fill('AA').join(':'));
  assert.throws(() => fingerprint('aa'.repeat(19), 20, 'x'));
  assert.throws(() => fingerprint('zz'.repeat(20), 20, 'x'));
});

test('cloud name and Android package are checked against the repository', () => {
  assert.equal(rulesCloud(), 'amt41zp1');
  assert.throws(() => validate({ ...base, cloudinaryCloud: 'othercloud' }), /trustedPhoto/);
  assert.throws(() => validate({ ...base, androidPackage: 'com.example.other' }), /placeholder/);
  assert.throws(() => validate({ ...base, supabaseRef: 'short' }), /supabase-ref/);
  assert.throws(() => validate({ ...base, webOrigins: [] }), /web-origin/);
  assert.throws(() => parse(['--supabase-ref']), /Missing value/);
  assert.throws(() => parse(['--service-role-key', 'x']), /Unknown argument/);
});

test('plan prints commands only, never secret values, and covers every owner step', () => {
  const v = validate({ ...base, androidPackage: 'bd.ac.jnu.wastealth', releaseSha1: 'AB'.repeat(20), releaseSha256: 'CD'.repeat(32) });
  assert.equal(v.pkgReady, false, 'source not switched yet');
  const out = plan(v);
  for (const needle of ['firebase apps:create ANDROID', 'android_app_id.cjs --package bd.ac.jnu.wastealth --apply', '--allowed-application=sha1_fingerprint=AB:AB', 'package_name=bd.ac.jnu.wastealth',
    '--allowed-referrers="https://wastealth.vercel.app/*,https://waste2wealth-bc2b1.firebaseapp.com/*', 'ALLOWED_WEB_ORIGINS=https://wastealth.vercel.app',
    'WASTEALTH_PUBLIC_UPLOAD_PRODUCTION=waste2wealth-bc2b1', 'CLOUDINARY_CLOUD_NAME=amt41zp1', 'supabase functions deploy public-item-upload', 'firebase deploy --only firestore:rules', 'waste2wealth_unsigned'])
    assert.ok(out.includes(needle), 'missing: ' + needle);
  assert.doesNotMatch(out, /AIza[0-9A-Za-z_-]{35}/, 'API key value printed');
  assert.doesNotMatch(out, /sb_secret_|service_role/i);
  assert.match(out, /CLOUDINARY_API_SECRET=<from Cloudinary console/);
  assert.match(out, /WARNING: without --test-sha1/);
  const keep = plan(validate({ ...base, androidPackage: 'bd.ac.jnu.wastealth', testSha1: 'EF'.repeat(20) }));
  assert.match(keep, /sha1_fingerprint=EF(:EF){19},package_name=com\.example\.waste2wealth/);
  const unswitched = plan(validate(base));
  assert.match(unswitched, /SKIPPED: choose the production package/);
  assert.doesNotMatch(unswitched, /apps:create ANDROID/);
});
