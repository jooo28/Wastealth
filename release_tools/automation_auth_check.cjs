'use strict';
const crypto=require('node:crypto');
const BASE='https://wvixfmdkghmkvupmxmvq.supabase.co';
const names=['campus-automation','smart-campus-alerts'];
async function probes(key,request=fetch,print=console.log){
 let passed=0,blocked=0,failed=0;
 for(const name of names){
  for(const [label,secret] of [['Missing secret',null],['Random invalid secret',crypto.randomBytes(48).toString('hex')],['Oversized invalid secret','x'.repeat(257)]]){
   try{
    const headers={apikey:key,...(secret===null?{}:{'x-cron-secret':secret}),...(name==='campus-automation'?{'x-worker-mode':'qa-invalid-mode'}:{})};
    const r=await request(`${BASE}/functions/v1/${name}`,{method:'POST',headers,redirect:'error',signal:AbortSignal.timeout(30000)});
    const b=await r.json().catch(()=>null);
    if(r.status===401&&b?.code==='unauthorized'){passed++;print(`PASS: ${name} / ${label} (HTTP 401; exact worker response)`);}
    else if([401,403].includes(r.status)){blocked++;print(`BLOCKED: ${name} / ${label} (HTTP ${r.status}; worker response unconfirmed)`);}
    else{failed++;print(`FAIL: ${name} / ${label} (HTTP ${r.status}; unexpected response)`);}
   }catch{failed++;print(`FAIL: ${name} / ${label} (request or response error)`);}
   if(failed){print('STOP: unexpected response; remaining probes skipped.');return {passed,blocked,failed};}
  }
 }
 return {passed,blocked,failed};
}
async function main(){
 const {config}=require('./proof_no_account.cjs');
 const {audit}=require('./automation_preflight.cjs');
 const key=config();
 if(audit(require('node:path').resolve(__dirname,'..'))!==4)throw Error('source mismatch');
 console.log('PROJECT: waste2wealth-bc2b1 | AUTOMATION NEGATIVE AUTH TEST ONLY');
 const r=await probes(key);
 console.log(`RESULT: ${r.passed}/6 EXACT WORKER AUTH CHECKS PASS; ${r.blocked} blocked but unconfirmed; ${r.failed} failed.`);
 console.log('No valid secret used. Enabled flags, authorized execution, IAM, FCM and scheduler NOT TESTED.');
 if(r.passed!==6)process.exitCode=1;
}
if(require.main===module)main().catch(()=>{console.error('STOP: required local configuration or source verification failed.');process.exitCode=1;});
module.exports={probes};
