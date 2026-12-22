'use strict';
const fs=require('node:fs');
const path=require('node:path');
const crypto=require('node:crypto');
const {config}=require('./proof_no_account.cjs');
const root=path.resolve(__dirname,'..');
const base='https://wvixfmdkghmkvupmxmvq.supabase.co';
const files={
 'supabase/functions/campus-automation/core.mjs':'3d109f9227bbd40cd6b0d1cb57477f4d66004cc70f05f28b395b4cef6076e5b5',
 'supabase/functions/campus-automation/index.ts':'4e14005d1aaaa1313b6e0c0d483196299ea9f636abe71a0ac091d00fc1c070dc',
 'supabase/functions/smart-campus-alerts/index.ts':'4f8d9025b7a09a49195ccce32973cab545dfa0b296b39268214e1a917fc4f337',
 'supabase/functions/smart-campus-alerts/matching.mjs':'b0231e985eab7ba59111505c48f785771e2bb6d9b6a70fad8eab70ba355c0d4c'
};
function audit(dir,print=console.log){let pass=0;for(const [f,h] of Object.entries(files)){try{const data=fs.readFileSync(path.join(dir,f),'utf8').replace(/\r\n/g,'\n');const actual=crypto.createHash('sha256').update(data).digest('hex');if(actual===h){print('MATCH: '+f);pass++;}else print('CHANGED: '+f);}catch{print('MISSING OR UNREADABLE: '+f);}}return pass;}
async function endpoints(key,request=fetch,print=console.log){const results=[];for(const name of ['campus-automation','smart-campus-alerts']){let state;try{const r=await request(`${base}/functions/v1/${name}`,{method:'GET',headers:{apikey:key},redirect:'error',signal:AbortSignal.timeout(30000)});const b=await r.json().catch(()=>null);state=r.status===405&&b?.code==='method_not_allowed'?'EXPECTED_METHOD_REJECTION':r.status===404?'HTTP_404_NOT_FOUND':`UNCONFIRMED_HTTP_${r.status}`;}catch{state='REQUEST_FAILED';}print(`${name}: ${state}`);results.push(state);}return results;}
async function main(){const key=config(root);console.log('PROJECT: waste2wealth-bc2b1 | READ-ONLY AUTOMATION PREFLIGHT');const pass=audit(root);console.log(`SOURCE: ${pass}/4 worker files match Phase 5.5 baseline.`);const states=await endpoints(key);console.log(`ENDPOINTS: ${states.filter(s=>s==='EXPECTED_METHOD_REJECTION').length}/2 expected GET rejection.`);console.log('No worker execution requested (GET only). No deployment, secret changes or scheduler activation. Enabled flags, IAM and FCM not verified.');if(pass!==4||states.some(s=>s!=='EXPECTED_METHOD_REJECTION'))process.exitCode=1;}
if(require.main===module)main().catch(()=>{console.error('STOP: local public configuration could not be verified, or dependency missing.');process.exitCode=1;});
module.exports={audit,endpoints};
