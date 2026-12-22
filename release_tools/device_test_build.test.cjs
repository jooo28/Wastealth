'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const crypto = require('node:crypto');
const {verifyOverlay,apkState,verifyNewApk,checkEnvironment,runSteps,OVERLAY_FILES,APK} = require('./device_test_build.cjs');
function fixture(t) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(),'device-test-build-'));
  t.after(()=>fs.rmSync(root,{recursive:true,force:true}));
  const files = OVERLAY_FILES.map(p=>{
    const target=path.join(root,p);fs.mkdirSync(path.dirname(target),{recursive:true});fs.writeFileSync(target,p);
    return {path:p,sha256:crypto.createHash('sha256').update(p).digest('hex')};
  });
  return {root,manifest:{version:1,files}};
}
test('exact overlay passes',t=>{const {root,manifest}=fixture(t);assert.doesNotThrow(()=>verifyOverlay(root,manifest));});
test('changed source blocks before build',t=>{const {root,manifest}=fixture(t);fs.appendFileSync(path.join(root,OVERLAY_FILES[0]),'changed');assert.throws(()=>verifyOverlay(root,manifest),/mismatch/);});
test('missing source blocks before build',t=>{const {root,manifest}=fixture(t);fs.unlinkSync(path.join(root,OVERLAY_FILES[0]));assert.throws(()=>verifyOverlay(root,manifest),/Missing/);});
test('unreviewed, traversal and duplicate entries rejected',t=>{const {root,manifest}=fixture(t);for(const p of ['../secret.json','android/key.properties',OVERLAY_FILES[1]]){const files=manifest.files.map(x=>({...x}));files[0].path=p;assert.throws(()=>verifyOverlay(root,{version:1,files}),/Unexpected/);}});
test('production signing and inherited emulator env blocked',()=>{for(const key of ['WASTEALTH_PRODUCTION_SIGNING','FIRESTORE_EMULATOR_HOST','GOOGLE_APPLICATION_CREDENTIALS'])assert.throws(()=>checkEnvironment({[key]:'value'}),/Unexpected/);assert.doesNotThrow(()=>checkEnvironment({}));});
test('failure prevents build and subsequent steps',()=>{let calls=0,builds=0;assert.throws(()=>runSteps(()=>++calls===2?1:0,()=>{},()=>builds++),/failed/);assert.equal(calls,2);assert.equal(builds,0);});
test('success executes all steps in order',()=>{const seen=[];runSteps(s=>{seen.push(s.name);return 0;},()=>{},()=>seen.push('before build'));assert.deepEqual(seen,['Runner self-tests','Flutter regression','Demo-only Firestore tests','before build','Private device-test APK']);});
test('missing and stale APK are rejected',t=>{const {root}=fixture(t);assert.throws(()=>verifyNewApk(root,null,Date.now()),/No fresh/);const p=path.join(root,APK);fs.mkdirSync(path.dirname(p),{recursive:true});fs.writeFileSync(p,Buffer.from([80,75,3,4,0]));const old=apkState(root);assert.throws(()=>verifyNewApk(root,old,Date.now()),/No fresh/);});
test('fresh ZIP-format APK candidate yields matching hash; invalid prefix blocked',t=>{const {root}=fixture(t);const p=path.join(root,APK);fs.mkdirSync(path.dirname(p),{recursive:true});const started=Date.now();fs.writeFileSync(p,Buffer.from([80,75,3,4,1]));assert.equal(verifyNewApk(root,null,started).sha256,apkState(root).sha256);fs.writeFileSync(p,'invalid');assert.throws(()=>verifyNewApk(root,null,started),/ZIP-format/);});
