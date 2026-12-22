'use strict';
// Print the owner-only production configuration commands, validated against
// this repository. PRINT ONLY: this script never runs gcloud, firebase,
// supabase, vercel or curl, never contacts a server, and never asks for or
// prints a secret value. Secrets are referenced by name; you supply them in a
// file outside the project or in your shell.
//
//   node release_tools/owner_release_plan.cjs \
//     --supabase-ref YOUR_PROJECT_REF \
//     --web-origin https://your-app.vercel.app \
//     [--android-package bd.ac.jnu.wastealth] \
//     [--release-sha1 AA:BB:...] [--release-sha256 AA:BB:...] [--play-sha1 AA:BB:...]
//     [--test-sha1 AA:BB:...]   (debug/test certificate of com.example.waste2wealth builds to keep working)
//
// See PRODUCTION_RELEASE_SEQUENCE.md for the order to run them in.
const fs = require('node:fs');
const path = require('node:path');
const { validatePackage } = require('./android_app_id.cjs');

const ROOT = path.resolve(__dirname, '..');
// APIs the Firebase client SDKs in this app call with the API key.
const ANDROID_APIS = ['identitytoolkit.googleapis.com', 'securetoken.googleapis.com', 'firestore.googleapis.com', 'firebaseinstallations.googleapis.com', 'fcmregistrations.googleapis.com'];
const BROWSER_APIS = ['identitytoolkit.googleapis.com', 'securetoken.googleapis.com', 'firestore.googleapis.com', 'firebaseinstallations.googleapis.com'];
const LABEL = '[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?';
const ORIGIN = new RegExp(`^https://(${LABEL}\\.)+[a-z]{2,63}$`);

function validateOrigin(o) {
  if (typeof o !== 'string' || !ORIGIN.test(o)) throw Error(`Web origin must be exactly https://host (no path, port, wildcard or trailing slash): ${o}`);
  if (/^https:\/\/(localhost|127\.)/.test(o)) throw Error('localhost is not a production origin');
  return o;
}
function fingerprint(value, bytes, label) {
  if (value === undefined) return undefined;
  const hex = String(value).replace(/:/g, '').toUpperCase();
  if (!new RegExp(`^[0-9A-F]{${bytes * 2}}$`).test(hex)) throw Error(`${label} must be ${bytes} bytes of hex (colons optional)`);
  return hex.match(/../g).join(':');
}
function rulesCloud(root = ROOT) {
  const rules = fs.readFileSync(path.join(root, 'firestore.rules'), 'utf8');
  const m = /trustedPhoto\(u\) \{[\s\S]*?res\[\.\]cloudinary\[\.\]com\/([A-Za-z0-9_-]+)\/image/.exec(rules);
  if (!m) throw Error('trustedPhoto() not found in firestore.rules');
  return m[1];
}
function currentPackage(root = ROOT) {
  return /applicationId = "([^"]+)"/.exec(fs.readFileSync(path.join(root, 'android/app/build.gradle.kts'), 'utf8'))[1];
}
function firebaseProject(root = ROOT) {
  return JSON.parse(fs.readFileSync(path.join(root, 'firebase.json'), 'utf8')).flutter.platforms.android.default.projectId;
}

function validate(input, root = ROOT) {
  const project = input.firebaseProject || firebaseProject(root);
  if (!/^[a-z][a-z0-9-]{5,29}$/.test(project) || project.startsWith('demo-')) throw Error('Invalid Firebase project ID');
  if (!/^[a-z0-9]{20}$/.test(input.supabaseRef || '')) throw Error('--supabase-ref must be the 20-character Supabase project reference');
  const origins = [...new Set((input.webOrigins || []).map(validateOrigin))];
  if (!origins.length) throw Error('Give at least one --web-origin (your production Vercel or custom domain)');
  const cloud = rulesCloud(root);
  if (input.cloudinaryCloud && input.cloudinaryCloud !== cloud) throw Error(`firestore.rules trustedPhoto() accepts only cloud "${cloud}". Use that cloud, or change the rules and this value together.`);
  const pkg = input.androidPackage ? validatePackage(input.androidPackage) : currentPackage(root);
  return {
    project, ref: input.supabaseRef, origins, cloud, pkg,
    pkgReady: currentPackage(root) === pkg && !pkg.startsWith('com.example.'),
    releaseSha1: fingerprint(input.releaseSha1, 20, '--release-sha1'),
    releaseSha256: fingerprint(input.releaseSha256, 32, '--release-sha256'),
    playSha1: fingerprint(input.playSha1, 20, '--play-sha1'),
    testSha1: fingerprint(input.testSha1, 20, '--test-sha1'),
  };
}

function plan(v) {
  const L = [];
  const p = (s = '') => L.push(s);
  const sha1 = v.releaseSha1 || '<RELEASE_CERT_SHA1>';
  const sha256 = v.releaseSha256 || '<RELEASE_CERT_SHA256>';
  p('# Wastealth owner release plan (generated; nothing below has been run)');
  p(`# Firebase project: ${v.project} | Supabase ref: ${v.ref} | Android package: ${v.pkg}`);
  p(`# Web origins: ${v.origins.join(', ')} | Cloudinary cloud (from firestore.rules): ${v.cloud}`);
  if (!v.pkgReady) p(`# NOTE: the source still uses ${currentPackage()}. Run step A3 before building for Google Play.`);
  p();
  p('## A. Android app registration (Firebase CLI; run once)');
  if (v.pkg.startsWith('com.example.')) {
    p('# SKIPPED: choose the production package (e.g. bd.ac.jnu.wastealth) and rerun with --android-package.');
    p('# Google Play rejects com.example.*; sideloaded APKs can keep it.');
  } else {
  p(`firebase apps:create ANDROID "Wastealth" --package-name ${v.pkg} --project ${v.project}   # A1, skip if it exists`);
  p(`firebase apps:list ANDROID --project ${v.project}   # note the new App ID (1:...:android:...)`);
  p(`firebase apps:android:sha:create <NEW_ANDROID_APP_ID> ${sha1} --project ${v.project}`);
  p(`firebase apps:android:sha:create <NEW_ANDROID_APP_ID> ${sha256} --project ${v.project}`);
  if (v.playSha1) p(`firebase apps:android:sha:create <NEW_ANDROID_APP_ID> ${v.playSha1} --project ${v.project}   # Play App Signing key`);
  else p('# After the first Play upload, also add the Play App Signing SHA-1 and SHA-256 (Play Console > Setup > App signing).');
  p('# A2: Firebase console > Project settings > Your apps > download google-services.json to android/app/.');
  p(`#     It must list BOTH ${currentPackage()} and ${v.pkg}; step A3 checks this and warns otherwise.`);
  p(`node release_tools/android_app_id.cjs --package ${v.pkg}            # A3 dry run`);
  p(`node release_tools/android_app_id.cjs --package ${v.pkg} --apply    # A3 apply, then commit`);
  }
  p();
  p('## B. Restrict the Firebase API keys (Google Cloud CLI)');
  p(`gcloud services enable apikeys.googleapis.com --project ${v.project}`);
  p(`gcloud services api-keys list --project ${v.project} --format="table(uid,displayName,restrictions)"`);
  p('# Find which key the Android app uses without printing it:');
  p(`gcloud services api-keys lookup "$(node -e "console.log(require('./android/app/google-services.json').client.find(c=>c.client_info.android_client_info.package_name==='${v.pkg}').api_key[0].current_key)")" --project ${v.project}`);
  const apps = [`--allowed-application=sha1_fingerprint=${sha1},package_name=${v.pkg}`];
  if (v.playSha1) apps.push(`--allowed-application=sha1_fingerprint=${v.playSha1},package_name=${v.pkg}`);
  const testPkg = 'com.example.waste2wealth';
  if (v.testSha1) apps.push(`--allowed-application=sha1_fingerprint=${v.testSha1},package_name=${testPkg}`);
  p('# One Android key is shared by every Android app in the project, so list every (certificate, package) that must keep working.');
  if (!v.testSha1) p(`# WARNING: without --test-sha1, existing ${testPkg} test builds (debug key) will be blocked by this restriction.`);
  p(`gcloud services api-keys update <ANDROID_KEY_UID> --project ${v.project} \\`);
  p(`  ${apps.join(' \\\n  ')} \\`);
  p(`  ${ANDROID_APIS.map((s) => `--api-target=service=${s}`).join(' \\\n  ')}`);
  p('# Browser key: create a separate key for the web app (Firebase console > Project settings > Web app shows it).');
  const referrers = [...v.origins.map((o) => `${o}/*`), `https://${v.project}.firebaseapp.com/*`, `https://${v.project}.web.app/*`];
  p(`gcloud services api-keys update <BROWSER_KEY_UID> --project ${v.project} \\`);
  p(`  --allowed-referrers="${referrers.join(',')}" \\`);
  p(`  ${BROWSER_APIS.map((s) => `--api-target=service=${s}`).join(' \\\n  ')}`);
  p('# If a Firebase feature then fails with API_KEY_SERVICE_BLOCKED, add the service it names; never remove the restriction.');
  p();
  p('## C. Firebase Authentication authorized domains (console only)');
  for (const o of v.origins) p(`# Add ${o.replace('https://', '')} under Authentication > Settings > Authorized domains.`);
  p();
  p('## D. Supabase Edge Function secrets and deploy (Supabase CLI)');
  p('# Write this file OUTSIDE the project folder, fill the two Cloudinary values, chmod 600, delete after use:');
  p('cat > ~/wastealth-edge.env <<EOF');
  p(`FIREBASE_PROJECT_ID=${v.project}`);
  p(`ALLOWED_WEB_ORIGINS=${v.origins.join(',')}`);
  p(`CLOUDINARY_CLOUD_NAME=${v.cloud}`);
  p('CLOUDINARY_API_KEY=<from Cloudinary console > API Keys>');
  p('CLOUDINARY_API_SECRET=<from Cloudinary console > API Keys>');
  p(`WASTEALTH_PUBLIC_UPLOAD_PRODUCTION=${v.project}`);
  p('EOF');
  p(`supabase link --project-ref ${v.ref}`);
  p('supabase db push --dry-run    # expect only 202612210001_public_upload_production_limits.sql if earlier ones are applied');
  p('supabase db push');
  p('supabase secrets set --env-file ~/wastealth-edge.env && rm ~/wastealth-edge.env');
  p('supabase secrets list         # names only; check all six are present');
  p(`supabase functions deploy student-proof-upload --project-ref ${v.ref}`);
  p(`supabase functions deploy public-item-upload --project-ref ${v.ref}`);
  p('# Read-only checks (no token: nothing is uploaded):');
  const fn = `https://${v.ref}.supabase.co/functions/v1/public-item-upload`;
  p(`curl -s -o /dev/null -w "%{http_code}\\n" -X OPTIONS ${fn} -H "Origin: ${v.origins[0]}" -H "Access-Control-Request-Method: POST"   # expect 204`);
  p(`curl -s -o /dev/null -w "%{http_code}\\n" -X OPTIONS ${fn} -H "Origin: https://example.com" -H "Access-Control-Request-Method: POST"   # expect 403`);
  p(`curl -s -X POST ${fn} -H "Content-Type: application/octet-stream"   # expect {"code":"invalid_auth"}; "not_configured" means a secret is missing`);
  p();
  p('## E. Vercel environment variables (public values only)');
  for (const name of ['FIREBASE_WEB_API_KEY', 'FIREBASE_WEB_APP_ID', 'SUPABASE_URL', 'SUPABASE_PUBLISHABLE_KEY']) p(`vercel env add ${name} production`);
  p(`# SUPABASE_URL=https://${v.ref}.supabase.co ; SUPABASE_PUBLISHABLE_KEY must be sb_publishable_... or the anon key (the build refuses others).`);
  p();
  p('## F. Firestore rules (only together with the new app; see PRODUCTION_RELEASE_SEQUENCE.md)');
  p('bash release_tools/run_rules_tests.sh');
  p(`firebase deploy --only firestore:rules --project ${v.project}`);
  p();
  p('## G. Cloudinary: retire the unsigned preset (after the new app is live and photo uploads work)');
  p('# Cloudinary console > Settings > Upload > Upload presets > waste2wealth_unsigned > set to Signed, or delete it.');
  p(`curl -s -X POST https://api.cloudinary.com/v1_1/${v.cloud}/image/upload -F upload_preset=waste2wealth_unsigned -F file=@/path/to/any-small.jpg   # must now FAIL`);
  return L.join('\n') + '\n';
}

function parse(argv) {
  const out = { webOrigins: [] };
  const map = { '--test-sha1': 'testSha1', '--firebase-project': 'firebaseProject', '--supabase-ref': 'supabaseRef', '--android-package': 'androidPackage', '--release-sha1': 'releaseSha1', '--release-sha256': 'releaseSha256', '--play-sha1': 'playSha1', '--cloudinary-cloud': 'cloudinaryCloud' };
  for (let i = 0; i < argv.length; i += 2) {
    const k = argv[i], val = argv[i + 1];
    if (val === undefined || val.startsWith('--')) throw Error('Missing value for ' + k);
    if (k === '--web-origin') out.webOrigins.push(...val.split(',').map((s) => s.trim()));
    else if (map[k]) out[map[k]] = val;
    else throw Error('Unknown argument: ' + k);
  }
  return out;
}

module.exports = { validate, plan, parse, validateOrigin, fingerprint, rulesCloud, ANDROID_APIS, BROWSER_APIS };

if (require.main === module) {
  if (process.argv.includes('--help') || process.argv.length <= 2) {
    process.stdout.write(fs.readFileSync(__filename, 'utf8').split('\n').slice(1, 16).map((l) => l.replace(/^\/\/ ?/, '')).join('\n') + '\n');
    process.exit(process.argv.includes('--help') ? 0 : 2);
  }
  try { process.stdout.write(plan(validate(parse(process.argv.slice(2))))); }
  catch (e) { console.error(e.message); process.exitCode = 1; }
}
