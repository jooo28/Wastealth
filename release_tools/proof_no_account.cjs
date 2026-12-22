'use strict';
// Read-only security probes: no sign-up, sign-in, valid upload or reservation.
const fs = require('node:fs');
const path = require('node:path');
const PROJECT = 'waste2wealth-bc2b1';
const BASE = 'https://wvixfmdkghmkvupmxmvq.supabase.co';
const ROOT = path.resolve(__dirname, '..');
const read = p => JSON.parse(fs.readFileSync(p,'utf8').replace(/^\uFEFF/,''));
function config(root = ROOT) {
  const c = read(path.join(root,'wastealth.public.json'));
  const g = read(path.join(root,'android/app/google-services.json'));
  if (g.project_info?.project_id !== PROJECT || c.SUPABASE_URL?.replace(/\/$/,'') !== BASE) throw Error('Project mismatch; no requests sent.');
  const key = c.SUPABASE_PUBLISHABLE_KEY;
  if (typeof key !== 'string') throw Error('Missing public key.');
  let ok = /^sb_publishable_[A-Za-z0-9_-]+$/.test(key);
  if (!ok) {
    try { const p = JSON.parse(Buffer.from(key.split('.')[1],'base64url').toString()); ok = p.role === 'anon' && p.ref === 'wvixfmdkghmkvupmxmvq' && key.split('.').length === 3; } catch {}
  }
  if (!ok) throw Error('Expected publishable or matching legacy anon key only; no requests sent.');
  return key;
}
async function probes(key, request = fetch, print = console.log) {
  const cases = [
    ['Unsupported GET','GET',null,405,'method_not_allowed'],
    ['Missing Firebase token','POST',null,401,'invalid_auth'],
    ['Forged Firebase token','POST','invalid.token.signature',401,'invalid_auth'],
    ['Supabase public key cannot act as Firebase identity','POST',key,401,'invalid_auth'],
  ];
  let passed=0, gateway=0, failed=0;
  for (const [label,method,token,status,code] of cases) {
    try {
      const headers = {apikey:key,...(token ? {Authorization:`Bearer ${token}`} : {})};
      // No submission ID and no JPEG body; cannot create a reservation even on auth bypass.
      const r = await request(`${BASE}/functions/v1/student-proof-upload`, {method,headers,redirect:'error',signal:AbortSignal.timeout(30000)});
      const b = await r.json().catch(()=>null);
      if (r.status === status && b?.code === code) { passed++; print(`PASS: ${label} (HTTP ${r.status}; expected function response)`); }
      else if (method==='POST' && (r.status===401 || r.status===403)) { gateway++; print(`BLOCKED: ${label} (HTTP ${r.status}; exact function response unconfirmed)`); }
      else { failed++; print(`FAIL: ${label} (HTTP ${r.status}; unexpected response)`); }
    } catch { failed++; print(`FAIL: ${label} (request or response error)`); }
  }
  print(`RESULT: ${passed}/4 EXACT LIVE CHECKS PASS; ${gateway} blocked but unconfirmed; ${failed} failed.`);
  print('Authenticated upload, actual object access, admin approval and cleanup: NOT TESTED.');
  return {passed,gateway,failed};
}
async function main(){const key=config();console.log(`PROJECT: ${PROJECT}`);console.log('NO-ACCOUNT NEGATIVE TEST ONLY — no valid upload payload.');const r=await probes(key);if(r.passed!==4)process.exitCode=1;}
if(require.main===module)main().catch(e=>{console.error('STOP: '+e.message);process.exitCode=1;});
module.exports={config,probes};
