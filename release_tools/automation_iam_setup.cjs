'use strict';
const fs=require('node:fs'),path=require('node:path');
const PROJECT='waste2wealth-bc2b1', ID='wastealth-automation', EMAIL=`${ID}@${PROJECT}.iam.gserviceaccount.com`, MEMBER=`serviceAccount:${EMAIL}`;
const ROLES=['roles/datastore.user','roles/firebasecloudmessaging.admin'];
const IAM=`https://iam.googleapis.com/v1/projects/${PROJECT}/serviceAccounts`, CRM=`https://cloudresourcemanager.googleapis.com/v1/projects/${PROJECT}`;
function plan(policy){
 if(!policy||typeof policy.etag!=='string'||!policy.etag||!Array.isArray(policy.bindings)||policy.bindings.some(b=>typeof b.role!=='string'||!Array.isArray(b.members))) throw Error('invalid IAM policy');
 if(policy.bindings.some(b=>b.members.includes(MEMBER)&&(b.condition||!ROLES.includes(b.role))))throw Error('target has unexpected direct bindings; review manually');
 const p=structuredClone(policy); let changed=0;
 for(const role of ROLES){const b=p.bindings.find(b=>b.role===role&&!b.condition);if(b?.members.includes(MEMBER))continue;if(b)b.members.push(MEMBER);else p.bindings.push({role,members:[MEMBER]});changed++;}
 return {policy:p,changed};
}
async function main(){
 if(process.argv.length!==3||process.argv[2]!=='--create-and-grant'){console.log('NO CHANGES. Explicit --create-and-grant required to create dedicated account and grant two project roles.');return;}
 const root=path.resolve(__dirname,'..');
 if(process.env.FIRESTORE_EMULATOR_HOST||process.env.FIREBASE_AUTH_EMULATOR_HOST)throw Error('emulator configured');
 const cfg=JSON.parse(fs.readFileSync(path.join(root,'android/app/google-services.json'),'utf8'));
 if(cfg.project_info?.project_id!==PROJECT)throw Error('project mismatch');
 const {applicationDefault}=require('node:module').createRequire(path.join(root,'functions/package.json'))('firebase-admin/app');
 const {access_token}=await applicationDefault().getAccessToken();
 async function call(url,body,allow404=false){const r=await fetch(url,{method:body===undefined?'GET':'POST',headers:{Authorization:`Bearer ${access_token}`,...(body===undefined?{}:{'Content-Type':'application/json'})},...(body===undefined?{}:{body:JSON.stringify(body)}),redirect:'error',signal:AbortSignal.timeout(20000)});const b=await r.json().catch(()=>({}));if(allow404&&r.status===404)return null;if(!r.ok){const s=b?.error?.status;throw Error(`API HTTP ${r.status} ${/^[A-Z_]{1,50}$/.test(s||'')?s:'UNKNOWN'}`);}return b;}
 console.log(`PROJECT: ${PROJECT} | DEDICATED SERVICE ACCOUNT SETUP | IAM CHANGES ONLY`);
 const perms=['iam.serviceAccounts.create','resourcemanager.projects.getIamPolicy','resourcemanager.projects.setIamPolicy'];
 const granted=await call(`${CRM}:testIamPermissions`,{permissions:perms});
 if(!perms.every(p=>granted.permissions?.includes(p)))throw Error('operator missing required IAM permission; no changes attempted');
 const getPolicy=()=>call(`${CRM}:getIamPolicy`,{options:{requestedPolicyVersion:3}});
 plan(await getPolicy());
 let account=await call(`${IAM}/${EMAIL}`,undefined,true);
 if(!account){account=await call(IAM,{accountId:ID,serviceAccount:{displayName:'Wastealth Automation',description:'Dedicated Firestore and FCM identity for Wastealth Supabase workers'}});console.log('ACCOUNT CREATE: API accepted');}else console.log('ACCOUNT: already exists');
 if(account.email!==EMAIL||account.disabled===true)throw Error('unexpected or disabled service account');
 const p=plan(await getPolicy());
 if(p.changed){await call(`${CRM}:setIamPolicy`,{policy:p.policy,updateMask:'bindings,etag'});console.log('IAM: requested role additions applied');}else console.log('IAM: required direct roles already present');
 const check=plan(await getPolicy());if(check.changed)throw Error('role verification incomplete');
 console.log('RESULT: dedicated account exists; 2/2 required unconditional direct roles verified.');
 console.log('No private key created, no Supabase secret changed, no worker enabled. Inherited permissions and actual execution not tested.');
}
module.exports={plan,ROLES,MEMBER};
if(require.main===module)main().catch(e=>{console.error('STOP: '+(/^(API HTTP \d{3} [A-Z_]+|operator missing required IAM permission; no changes attempted|invalid IAM policy|target has unexpected direct bindings; review manually|unexpected or disabled service account|role verification incomplete|emulator configured|project mismatch)$/.test(e.message)?e.message:'local credential or request failure'));console.error('A partial change may have occurred; run automation_iam_preflight.cjs before retrying.');process.exitCode=1;});
