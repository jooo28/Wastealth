'use strict';
const fs = require('node:fs');
const path = require('node:path');
const PROJECT = 'waste2wealth-bc2b1';
const targets = [['messages','createdAt'],['moderation_case_entries','status']];
const base = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)`;
function stateOf(body, field) {
  const matches = (body?.indexConfig?.indexes || []).filter(i => i.queryScope === 'COLLECTION_GROUP' && i.fields?.some(f=>f.fieldPath===field && f.order==='ASCENDING'));
  if (!matches.length) return 'NOT_FOUND';
  if (matches.length !== 1) return 'AMBIGUOUS';
  const state = matches[0].state;
  return ['READY','CREATING','NEEDS_REPAIR','STATE_UNSPECIFIED'].includes(state) ? state : 'STATE_NOT_REPORTED';
}
function safeStatus(b) {return /^[A-Z_]{1,50}$/.test(b?.error?.status || '') ? b.error.status : 'UNKNOWN';}
async function main(){
  const root=path.resolve(__dirname,'..');
  if(process.env.FIRESTORE_EMULATOR_HOST || process.env.FIREBASE_AUTH_EMULATOR_HOST) throw Error('Emulator');
  const cfg=JSON.parse(fs.readFileSync(path.join(root,'android/app/google-services.json'),'utf8'));
  if(cfg.project_info?.project_id!==PROJECT)throw Error('Project mismatch');
  const {applicationDefault}=require('node:module').createRequire(path.join(root,'functions/package.json'))('firebase-admin/app');
  const {access_token}=await applicationDefault().getAccessToken();
  console.log('PROJECT: '+PROJECT+' | READ-ONLY INDEX METADATA');
  let ready=0;
  for(const [group,field] of targets){
    const label=`${group} / ${field}`;
    try {
      const r=await fetch(`${base}/collectionGroups/${group}/fields/${field}`,{method:'GET',redirect:'error',signal:AbortSignal.timeout(15000),headers:{Authorization:`Bearer ${access_token}`}});
      const b=await r.json();
      if(!r.ok){console.log(`${label}: HTTP ${r.status} ${safeStatus(b)}`);continue;}
      const state=stateOf(b,field);
      console.log(`${label}: ${state}`);
      if(state==='READY')ready++;
    }catch{console.log(`${label}: NETWORK_OR_RESPONSE_ERROR`);}
  }
  console.log(`RESULT: ${ready}/2 INDEXES READY. No data or configuration changed.`);
  if(ready!==2)process.exitCode=1;
}
module.exports={stateOf,safeStatus};
if(require.main===module)main().catch(()=>{console.error('STOPPED: local project, credentials or emulator check failed.');process.exitCode=1;});
