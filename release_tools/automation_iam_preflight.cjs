'use strict';
const fs=require('node:fs'),path=require('node:path');
const PROJECT='waste2wealth-bc2b1';
const TARGET=`wastealth-automation@${PROJECT}.iam.gserviceaccount.com`;
const ROLES=['roles/datastore.user','roles/firebasecloudmessaging.admin'];
function summarize(accounts,policy){
 return accounts.map(a=>{
  const bs=(policy.bindings||[]).filter(b=>Array.isArray(b.members)&&b.members.includes(`serviceAccount:${a.email}`));
  const direct=[...new Set(bs.filter(b=>!b.condition).map(b=>b.role))];
  const conditional=bs.filter(b=>b.condition).length;
  return {id:a.email.split('@')[0],disabled:a.disabled===true,target:a.email===TARGET,required:ROLES.filter(r=>direct.includes(r)).length,extra:direct.filter(r=>!ROLES.includes(r)).length,conditional};
 });
}
function status(b){return /^[A-Z_]{1,50}$/.test(b?.error?.status||'')?b.error.status:'UNKNOWN';}
async function call(url,token,body){
 const r=await fetch(url,{method:body?'POST':'GET',headers:{Authorization:`Bearer ${token}`,...(body?{'Content-Type':'application/json'}:{})},...(body?{body:JSON.stringify(body)}:{}),redirect:'error',signal:AbortSignal.timeout(15000)});
 const b=await r.json().catch(()=>({}));
 if(!r.ok){console.log(`API UNCONFIRMED: HTTP ${r.status} ${status(b)}`);return null;}return b;
}
async function main(){
 const root=path.resolve(__dirname,'..');
 if(process.env.FIRESTORE_EMULATOR_HOST||process.env.FIREBASE_AUTH_EMULATOR_HOST)throw Error('emulator');
 const cfg=JSON.parse(fs.readFileSync(path.join(root,'android/app/google-services.json'),'utf8'));
 if(cfg.project_info?.project_id!==PROJECT)throw Error('project');
 const {applicationDefault}=require('node:module').createRequire(path.join(root,'functions/package.json'))('firebase-admin/app');
 const {access_token}=await applicationDefault().getAccessToken();
 console.log(`PROJECT: ${PROJECT} | READ-ONLY IAM PREFLIGHT`);
 const accounts=[];let next='';
 for(let i=0;i<10;i++){
  const u=new URL(`https://iam.googleapis.com/v1/projects/${PROJECT}/serviceAccounts`);u.searchParams.set('pageSize','100');if(next)u.searchParams.set('pageToken',next);
  const b=await call(u.toString(),access_token);if(!b){console.log('SERVICE ACCOUNT INVENTORY UNCONFIRMED');process.exitCode=1;return;}
  if(b.accounts!==undefined&&!Array.isArray(b.accounts))throw Error('response');
  for(const a of b.accounts||[]){if(typeof a.email!=='string'||!a.email.includes('@'))throw Error('response');accounts.push(a);}
  next=b.nextPageToken||'';if(!next)break;
 }
 if(next)throw Error('pagination cap');
 console.log(`SERVICE ACCOUNTS FOUND: ${accounts.length}`);
 console.log(`PROPOSED DEDICATED ACCOUNT: ${accounts.some(a=>a.email===TARGET)?'EXISTS':'NOT_FOUND'}`);
 const p=await call(`https://cloudresourcemanager.googleapis.com/v1/projects/${PROJECT}:getIamPolicy`,access_token,{options:{requestedPolicyVersion:3}});
 if(!p){console.log('DIRECT PROJECT ROLES UNCONFIRMED');process.exitCode=1;return;}
 for(const a of summarize(accounts,p)) console.log(`ACCOUNT: ${a.id} | ${a.disabled?'DISABLED':'ENABLED'} | required direct roles ${a.required}/2 | other direct roles ${a.extra} | conditional bindings ${a.conditional}`);
 console.log('RESULT: inventory complete; inherited/group/custom permissions and credential execution NOT verified. No IAM, keys, secrets, scheduler or data changes.');
}
module.exports={summarize,status};
if(require.main===module)main().catch(()=>{console.error('STOP: local credential/project check or API request failed. No changes made.');process.exitCode=1;});
