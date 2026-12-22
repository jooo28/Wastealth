'use strict';
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const {spawnSync} = require('node:child_process');
const ROOT = path.resolve(__dirname, '..');
const MANIFEST = 'release_tools/device_test_overlay.json';
const APK = 'build/app/outputs/flutter-apk/app-release.apk';
const sha = bytes => crypto.createHash('sha256').update(bytes).digest('hex');

// Restrict manifest paths to the exact, reviewed source/test overlay. No secrets.
const OVERLAY_FILES = [
  'lib/core/widgets/scoped_live_pages.dart',
  'lib/features/campus_tools/live_activity_center.dart',
  'lib/features/campus_tools/campus_search.dart',
  'lib/features/communication/activity_hub.dart',
  'lib/features/safety/safety_screen.dart',
  'lib/features/spaces/workspace_personal_activity.dart',
  'functions/tests/communication_security.test.cjs',
  'functions/tests/advanced_security.test.cjs',
];
function verifyOverlay(root, manifest) {
  if (!manifest || manifest.version !== 1 || !Array.isArray(manifest.files) ||
      manifest.files.length !== OVERLAY_FILES.length) throw Error('Invalid overlay manifest.');
  const allowed = new Set(OVERLAY_FILES);
  for (const entry of manifest.files) {
    if (!entry || !allowed.delete(entry.path) || !/^[0-9a-f]{64}$/.test(entry.sha256)) {
      throw Error('Unexpected or duplicate overlay manifest entry.');
    }
  }
  for (const entry of manifest.files) {
    const filename = path.join(root, entry.path);
    if (!fs.existsSync(filename) || !fs.statSync(filename).isFile()) throw Error(`Missing overlay file: ${entry.path}`);
    if (sha(fs.readFileSync(filename)) !== entry.sha256) throw Error(`Overlay mismatch: ${entry.path}. Review your local changes before replacing.`);
  }
}
function apkState(root) {
  const filename = path.join(root, APK);
  if (!fs.existsSync(filename)) return null;
  const stat = fs.statSync(filename);
  if (!stat.isFile()) throw Error('Expected APK path is not a file.');
  return {size: stat.size, mtimeMs: stat.mtimeMs, sha256: sha(fs.readFileSync(filename))};
}
function verifyNewApk(root, before, startedAt) {
  const after = apkState(root);
  if (!after || after.size < 4 || after.mtimeMs < startedAt - 2000 ||
      (before && before.mtimeMs === after.mtimeMs && before.sha256 === after.sha256)) {
    throw Error('No fresh APK confirmed. An old APK must not be mistaken for the new build.');
  }
  const fd = fs.openSync(path.join(root, APK), 'r');
  try {
    const prefix = Buffer.alloc(4);
    fs.readSync(fd, prefix, 0, 4, 0);
    if (!prefix.equals(Buffer.from([0x50, 0x4b, 0x03, 0x04]))) throw Error('APK is not a ZIP-format file.');
  } finally { fs.closeSync(fd); }
  return after;
}
function checkEnvironment(env) {
  for (const name of ['WASTEALTH_PRODUCTION_SIGNING','FIRESTORE_EMULATOR_HOST','FIREBASE_AUTH_EMULATOR_HOST','FIREBASE_STORAGE_EMULATOR_HOST','GCLOUD_PROJECT','GOOGLE_CLOUD_PROJECT','GOOGLE_APPLICATION_CREDENTIALS','FIREBASE_CONFIG','FIREBASE_TOKEN']) {
    if (env[name]) throw Error(`Unexpected inherited environment: ${name}. Use a clean shell.`);
  }
}
const steps = [
  {name:'Runner self-tests', exe:'node', args:['--test','release_tools/device_test_build.test.cjs']},
  {name:'Flutter regression', exe:'cmd.exe', args:['/d','/c','flutter.bat test --no-pub --concurrency=1 --reporter expanded']},
  {name:'Demo-only Firestore tests', exe:'powershell.exe', args:['-NoProfile','-ExecutionPolicy','Bypass','-File','release_tools/run_demo_regression.ps1']},
  {name:'Private device-test APK', exe:'powershell.exe', args:['-NoProfile','-ExecutionPolicy','Bypass','-File','BUILD_FREE_APK.ps1']},
];
function runSteps(run, print=console.log, beforeBuild=()=>{}) {
  for (const [i, step] of steps.entries()) {
    print(`\n=== ${i+1}/${steps.length}: ${step.name} ===`);
    if (i === steps.length-1) beforeBuild();
    const status = run(step);
    if (status !== 0) throw Error(`${step.name} failed or did not run (exit ${status}). No further steps executed.`);
    print(`PASS: ${step.name}`);
  }
}
function main() {
  if (process.platform !== 'win32') throw Error('Run this launcher on your existing Windows Flutter project.');
  if (process.argv.length !== 2) throw Error('No options supported.');
  checkEnvironment(process.env);
  verifyOverlay(ROOT, JSON.parse(fs.readFileSync(path.join(ROOT, MANIFEST),'utf8')));
  for (const file of ['BUILD_FREE_APK.ps1','release_tools/run_demo_regression.ps1','wastealth.public.json']) {
    if (!fs.existsSync(path.join(ROOT,file))) throw Error(`Missing local prerequisite: ${file}. Preserve your current config.`);
  }
  console.log('Overlay verified. Local tests and demo-only emulator; no deployment, live probing, or production signing.');
  let before, startedAt;
  runSteps(step => {
    const result = spawnSync(step.exe === 'node' ? process.execPath : step.exe, step.args, {cwd:ROOT, stdio:'inherit', windowsHide:true});
    if (result.error) throw Error(`Unable to launch ${step.name}.`);
    return result.status;
  }, console.log, () => { before = apkState(ROOT); startedAt = Date.now(); });
  const result = verifyNewApk(ROOT,before,startedAt);
  console.log(`\nPRIVATE TEST APK: ${path.join(ROOT,APK)}\nBytes: ${result.size}\nSHA-256: ${result.sha256}`);
  console.log('Local gates passed; real-device tests, staging compatibility and release approval remain separate. Do not distribute or deploy automatically.');
}
if (require.main === module) {
  try { main(); } catch(e) { console.error('STOP: '+e.message); process.exitCode=1; }
}
module.exports = {verifyOverlay,apkState,verifyNewApk,checkEnvironment,runSteps,OVERLAY_FILES,APK};
