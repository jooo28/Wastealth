'use strict';
// Switch the Android application ID (Play Store package name) in one step.
//
// Google Play rejects `com.example.*`. The ID is permanent once published, so
// it is the owner's decision. Recommended: `bd.ac.jnu.wastealth` if the
// university allows its domain to be used; otherwise a reverse domain the
// team controls (e.g. `com.yourdomain.wastealth`).
//
// Prerequisite (owner, Firebase console or CLI): register the new Android app
// in the SAME Firebase project, add the release and Play App Signing SHA-1 and
// SHA-256 fingerprints, then download google-services.json. It will list the
// old and the new app; keep both so existing test builds still work.
//
// Dry run (default; prints what would change, writes nothing):
//   node release_tools/android_app_id.cjs --package bd.ac.jnu.wastealth
// Apply:
//   node release_tools/android_app_id.cjs --package bd.ac.jnu.wastealth --apply
//
// The Kotlin namespace / MainActivity package stays `com.example.waste2wealth`.
// Android allows namespace and applicationId to differ; Play only sees the
// application ID. Nothing here reads or prints API keys or credentials.
const fs = require('node:fs');
const path = require('node:path');

const CURRENT = 'com.example.waste2wealth';
const PACKAGE = /^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$/;

function validatePackage(pkg) {
  if (typeof pkg !== 'string' || pkg.length > 150 || !PACKAGE.test(pkg)) throw Error('Package must look like bd.ac.jnu.wastealth (lowercase segments, at least two)');
  if (pkg.startsWith('com.example.') || pkg.startsWith('android.') || pkg.startsWith('com.android.') || pkg.startsWith('com.google.')) throw Error('Reserved or placeholder package prefix: ' + pkg);
  for (const seg of pkg.split('.')) if (['java', 'kotlin', 'new', 'class', 'package', 'import', 'return'].includes(seg)) throw Error('Package segment is a reserved word: ' + seg);
  return pkg;
}

function replaceOnce(text, from, to, label) {
  const count = text.split(from).length - 1;
  if (count !== 1) throw Error(`${label}: expected exactly one "${from.slice(0, 60)}", found ${count}`);
  return text.replace(from, to);
}

function plan(root, { pkg, googleServices = 'android/app/google-services.json' }) {
  validatePackage(pkg);
  const read = (p) => fs.readFileSync(path.join(root, p), 'utf8');
  const gs = JSON.parse(read(googleServices));
  const firebaseJson = JSON.parse(read('firebase.json'));
  const project = firebaseJson.flutter?.platforms?.android?.default?.projectId;
  if (!project || gs.project_info?.project_id !== project) throw Error('google-services.json is for a different Firebase project than firebase.json');
  const client = (gs.client || []).find((c) => c.client_info?.android_client_info?.package_name === pkg);
  if (!client) throw Error(`google-services.json has no Android app for ${pkg}. Register it in Firebase first, add its SHA fingerprints, then download the file again.`);
  const appId = client.client_info.mobilesdk_app_id;
  if (!/^1:[0-9]+:android:[0-9a-f]+$/.test(appId || '')) throw Error('Invalid mobilesdk_app_id for the new app');
  if (!(gs.client || []).some((c) => c.client_info?.android_client_info?.package_name === CURRENT)) {
    console.warn(`WARN: google-services.json no longer lists ${CURRENT}; existing test builds of the old app would stop building.`);
  }
  const newKey = client.api_key?.[0]?.current_key;
  const edits = [];

  const gradlePath = 'android/app/build.gradle.kts';
  const gradle = read(gradlePath);
  const idLine = /applicationId = "([^"]+)"/.exec(gradle);
  if (!idLine) throw Error('applicationId line not found in build.gradle.kts');
  if (idLine[1] !== pkg) edits.push({ file: gradlePath, summary: `applicationId ${idLine[1]} -> ${pkg}`, after: replaceOnce(gradle, idLine[0], `applicationId = "${pkg}"`, gradlePath) });

  const optionsPath = 'lib/firebase_options.dart';
  const options = read(optionsPath);
  const block = /static const FirebaseOptions android = FirebaseOptions\(([\s\S]*?)\);/.exec(options);
  if (!block) throw Error('Android FirebaseOptions block not found');
  let newBlock = block[1];
  const oldApp = /appId: '([^']+)'/.exec(newBlock)?.[1];
  if (oldApp !== appId) newBlock = replaceOnce(newBlock, `appId: '${oldApp}'`, `appId: '${appId}'`, optionsPath);
  const oldKey = /apiKey: '([^']+)'/.exec(newBlock)?.[1];
  let keyChanged = false;
  if (newKey && oldKey && newKey !== oldKey) { newBlock = replaceOnce(newBlock, `apiKey: '${oldKey}'`, `apiKey: '${newKey}'`, optionsPath); keyChanged = true; }
  if (newBlock !== block[1]) edits.push({ file: optionsPath, summary: `android appId ${oldApp} -> ${appId}${keyChanged ? ' (Android API key value updated from google-services.json)' : ''}`, after: options.replace(block[1], newBlock) });

  const fj = read('firebase.json');
  const oldFjApp = firebaseJson.flutter?.platforms?.android?.default?.appId;
  if (oldFjApp && oldFjApp !== appId) {
    const after = fj.split(`"${oldFjApp}"`).join(`"${appId}"`);
    edits.push({ file: 'firebase.json', summary: `FlutterFire android appId ${oldFjApp} -> ${appId}`, after });
  }

  for (const [file, pattern] of [['release_tools/production_engineering.cjs', /const PROD_PACKAGE = '([^']+)';/], ['release_tools/preflight.cjs', /productionPackage='([^']+)'/]]) {
    const text = read(file);
    const m = pattern.exec(text);
    if (!m) throw Error(`${file}: production package constant not found`);
    if (m[1] !== pkg) edits.push({ file, summary: `production package ${m[1]} -> ${pkg}`, after: text.replace(m[0], m[0].replace(m[1], pkg)) });
  }
  return { pkg, appId, edits };
}

function apply(root, result) {
  for (const e of result.edits) fs.writeFileSync(path.join(root, e.file), e.after);
  return result.edits.length;
}

module.exports = { validatePackage, plan, apply, CURRENT };

if (require.main === module) {
  try {
    const argv = process.argv.slice(2);
    const allowed = ['--package', '--google-services', '--apply'];
    for (let i = 0; i < argv.length; i++) {
      if (!allowed.includes(argv[i])) throw Error('Unknown argument: ' + argv[i]);
      if (argv[i] !== '--apply') { if (!argv[i + 1] || argv[i + 1].startsWith('--')) throw Error('Missing value for ' + argv[i]); i++; }
    }
    const get = (n) => { const i = argv.indexOf(n); return i < 0 ? undefined : argv[i + 1]; };
    const root = path.resolve(__dirname, '..');
    const result = plan(root, { pkg: get('--package'), googleServices: get('--google-services') });
    for (const e of result.edits) console.log(`${argv.includes('--apply') ? 'CHANGE' : 'WOULD CHANGE'} ${e.file}: ${e.summary}`);
    if (!result.edits.length) console.log('Nothing to change: already using ' + result.pkg);
    if (argv.includes('--apply')) {
      apply(root, result);
      console.log('Applied. Next: flutter build apk/appbundle with production signing, then release_tools/verify_release_apk.sh.');
    } else {
      console.log('Dry run only. Re-run with --apply to write these changes.');
    }
  } catch (e) { console.error(e.message); process.exitCode = 1; }
}
