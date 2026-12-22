'use strict';
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { validatePackage, plan, apply } = require('./android_app_id.cjs');

const REPO = path.resolve(__dirname, '..');
const FILES = ['android/app/build.gradle.kts', 'lib/firebase_options.dart', 'firebase.json', 'release_tools/production_engineering.cjs', 'release_tools/preflight.cjs', 'android/app/google-services.json'];
// google-services.json is git-ignored, so a fresh clone (and CI) has none.
// Build a synthetic one from the tracked FlutterFire configuration instead of
// copying the developer's local file.
const SYNTHETIC = new Set(['android/app/google-services.json']);
function syntheticGoogleServices(root) {
  const fj = JSON.parse(fs.readFileSync(path.join(root, 'firebase.json'), 'utf8')).flutter.platforms.android.default;
  const apiKey = /static const FirebaseOptions android = FirebaseOptions\([\s\S]*?apiKey: '([^']+)'/.exec(fs.readFileSync(path.join(root, 'lib/firebase_options.dart'), 'utf8'))[1];
  return {
    project_info: { project_number: fj.appId.split(':')[1], project_id: fj.projectId, storage_bucket: `${fj.projectId}.firebasestorage.app` },
    client: [{
      client_info: { mobilesdk_app_id: fj.appId, android_client_info: { package_name: 'com.example.waste2wealth' } },
      oauth_client: [], api_key: [{ current_key: apiKey }], services: { appinvite_service: { other_platform_oauth_client: [] } },
    }],
    configuration_version: '1',
  };
}
const NEW_PKG = 'bd.ac.jnu.wastealth';
const NEW_APP = '1:521328177262:android:0123456789abcdef0123';

function fixture(t, { addClient = true, project } = {}) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'appid-'));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  for (const f of FILES) { fs.mkdirSync(path.dirname(path.join(root, f)), { recursive: true }); if (!SYNTHETIC.has(f)) fs.copyFileSync(path.join(REPO, f), path.join(root, f)); }
  fs.writeFileSync(path.join(root, 'android/app/google-services.json'), JSON.stringify(syntheticGoogleServices(root), null, 2));
  const gsPath = path.join(root, 'android/app/google-services.json');
  const gs = JSON.parse(fs.readFileSync(gsPath, 'utf8'));
  if (addClient) {
    const copy = JSON.parse(JSON.stringify(gs.client[0]));
    copy.client_info.mobilesdk_app_id = NEW_APP;
    copy.client_info.android_client_info.package_name = NEW_PKG;
    gs.client.push(copy);
  }
  if (project) gs.project_info.project_id = project;
  fs.writeFileSync(gsPath, JSON.stringify(gs, null, 2));
  return root;
}

test('package validation refuses placeholders, reserved prefixes and bad syntax', () => {
  assert.equal(validatePackage(NEW_PKG), NEW_PKG);
  for (const bad of ['com.example.waste2wealth', 'wastealth', 'Bd.ac.jnu', 'bd..jnu', 'bd.ac.jnu.', 'android.wastealth', 'com.google.x', 'bd.new.app', '1bd.app', 'bd.ac-jnu.app'])
    assert.throws(() => validatePackage(bad), undefined, bad);
});

test('refuses to switch before the new app is registered in Firebase', (t) => {
  const root = fixture(t, { addClient: false });
  assert.throws(() => plan(root, { pkg: NEW_PKG }), /Register it in Firebase first/);
});

test('refuses a google-services.json from another Firebase project', (t) => {
  const root = fixture(t, { project: 'some-other-project' });
  assert.throws(() => plan(root, { pkg: NEW_PKG }), /different Firebase project/);
});

test('dry run writes nothing; apply updates every place consistently; rerun is a no-op', (t) => {
  const root = fixture(t);
  const before = Object.fromEntries(FILES.map((f) => [f, fs.readFileSync(path.join(root, f), 'utf8')]));
  const result = plan(root, { pkg: NEW_PKG });
  assert.deepEqual(result.edits.map((e) => e.file).sort(), ['android/app/build.gradle.kts', 'firebase.json', 'lib/firebase_options.dart', 'release_tools/preflight.cjs', 'release_tools/production_engineering.cjs']);
  for (const f of FILES) assert.equal(fs.readFileSync(path.join(root, f), 'utf8'), before[f], 'dry run changed ' + f);
  apply(root, result);
  const read = (f) => fs.readFileSync(path.join(root, f), 'utf8');
  assert.match(read('android/app/build.gradle.kts'), /applicationId = "bd\.ac\.jnu\.wastealth"/);
  assert.match(read('android/app/build.gradle.kts'), /namespace = "com\.example\.waste2wealth"/, 'namespace kept');
  assert.match(read('lib/firebase_options.dart'), new RegExp(`appId: '${NEW_APP}'`));
  assert.equal(JSON.parse(read('firebase.json')).flutter.platforms.android.default.appId, NEW_APP);
  assert.match(read('release_tools/production_engineering.cjs'), /const PROD_PACKAGE = 'bd\.ac\.jnu\.wastealth';/);
  assert.match(read('release_tools/preflight.cjs'), /productionPackage='bd\.ac\.jnu\.wastealth'/);
  // The repository's own static release check agrees with the switched files.
  fs.writeFileSync(path.join(root, '.firebaserc'), JSON.stringify({ projects: { default: 'waste2wealth-bc2b1' } }));
  fs.writeFileSync(path.join(root, 'wastealth.public.json'), JSON.stringify({ SUPABASE_URL: 'https://wvixfmdkghmkvupmxmvq.supabase.co', SUPABASE_PUBLISHABLE_KEY: 'sb_publishable_example' }));
  const { configChecks } = require(path.join(root, 'release_tools/production_engineering.cjs'));
  const failures = configChecks(root, { target: 'production' }).failures;
  assert.ok(!failures.some((f) => /package|Firebase application|FlutterFire/.test(f)), failures.join('; '));
  assert.equal(plan(root, { pkg: NEW_PKG }).edits.length, 0, 'second run changes nothing');
});
