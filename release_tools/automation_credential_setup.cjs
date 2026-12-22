'use strict';
const fs=require('node:fs'),path=require('node:path'),os=require('node:os'),crypto=require('node:crypto');
const {spawnSync}=require('node:child_process');
const PROJECT='waste2wealth-bc2b1',REF='wvixfmdkghmkvupmxmvq',EMAIL=`wastealth-automation@${PROJECT}.iam.gserviceaccount.com`;
const IAM=`https://iam.googleapis.com/v1/projects/${PROJECT}/serviceAccounts/${EMAIL}`,ROOT=path.resolve(__dirname,'..');
const SECRET='SMART_ALERT_GOOGLE_SERVICE_ACCOUNT';
const SCOPE='https://www.googleapis.com/auth/datastore https://www.googleapis.com/auth/firebase.messaging';
function credential(key){
 const sa=JSON.parse(Buffer.from(key.privateKeyData,'base64').toString('utf8'));
 if(sa.type!=='service_account'||sa.project_id!==PROJECT||sa.client_email!==EMAIL||!/^[a-f0-9]{40}$/.test(sa.private_key_id||'')||key.name?.split('/').pop()!==sa.private_key_id||typeof sa.private_key!=='string')throw Error('unexpected credential');
 if(crypto.createPrivateKey(sa.private_key).asymmetricKeyType!=='rsa')throw Error('unexpected key type');
 return {type:sa.type,project_id:sa.project_id,client_email:sa.client_email,private_key_id:sa.private_key_id,private_key:sa.private_key};
}
function jwt(sa,now=Math.floor(Date.now()/1000)){
 const encode=v=>Buffer.from(JSON.stringify(v)).toString('base64url');
 const data=encode({alg:'RS256',typ:'JWT',kid:sa.private_key_id})+'.'+encode({iss:sa.client_email,scope:SCOPE,aud:'https://oauth2.googleapis.com/token',iat:now,exp:now+300});
 return data+'.'+crypto.sign('RSA-SHA256',Buffer.from(data),sa.private_key).toString('base64url');
}
function envText(sa){const raw=JSON.stringify(sa);if(/[\r\n'$#]/.test(raw))throw Error('unexpected env encoding');return `${SECRET}='${raw}'\nCAMPUS_AUTOMATION_ENABLED=false\nSMART_ALERT_ENABLED=false\n`;}
function apiDiagnostic(url,status,j,date,now=Date.now()){
 const oauth=url==='https://oauth2.googleapis.com/token';
 const raw=oauth?j?.error:j?.error?.status;
 const code=(oauth?['invalid_grant','invalid_scope','invalid_client','unauthorized_client','invalid_request','unsupported_grant_type','access_denied','temporarily_unavailable','server_error']:['INVALID_ARGUMENT','PERMISSION_DENIED','UNAUTHENTICATED','FAILED_PRECONDITION','NOT_FOUND','RESOURCE_EXHAUSTED','UNAVAILABLE','INTERNAL']).includes(raw)?raw:'UNCLASSIFIED';
 const desc=typeof j?.error_description==='string'?j.error_description:'';
 const skew=Math.abs(Date.parse(date||'')-now);
 let reason='unspecified';
 if(oauth&&code==='invalid_grant'){
  if((Number.isFinite(skew)&&skew>120000)||/reasonable timeframe|clock skew|iat.*exp|short-lived token/i.test(desc))reason='clock_or_jwt_time';
  else if(/invalid jwt signature/i.test(desc))reason='signature_or_key_propagation';
  else if(/disabled|deleted|not found|expired|revoked/i.test(desc))reason='account_or_key_status';
 }
 const e=new Error(`HTTP ${status} ${code} ${reason}`);e.safeApi=true;e.oauthRetry=oauth&&status===400&&code==='invalid_grant'&&['signature_or_key_propagation','unspecified'].includes(reason);return e;
}
async function exchange(sa,{request=req,sleep=ms=>new Promise(r=>setTimeout(r,ms)),log=console.log}={}){
 log('OAUTH: allowing new key propagation (65 seconds).');await sleep(65000);
 for(let n=1;n<=3;n++){
  try{return await request('https://oauth2.googleapis.com/token',{method:'POST',form:{grant_type:'urn:ietf:params:oauth:grant-type:jwt-bearer',assertion:jwt(sa)}});}
  catch(e){if(!e.oauthRetry||n===3)throw e;log(`OAUTH: ${e.message}; retrying SAME key after 30 seconds (${n}/2).`);await sleep(30000);}
 }
}
function fcmBody(){return {validate_only:true,message:{topic:'wastealth-qa-validation-only',data:{qa:'validation-only'}}};}
function ps(command,dir){const r=spawnSync('powershell.exe',['-NoProfile','-NonInteractive','-Command',command],{cwd:dir,stdio:['ignore','pipe','pipe'],encoding:'utf8',timeout:180000,windowsHide:true,shell:false});if(r.error||r.status!==0)throw Error('local PowerShell or CLI command failed');return r.stdout||'';}
function prepareDir(){const dir=fs.mkdtempSync(path.join(os.tmpdir(),'wastealth-credential-'));try{ps("$ErrorActionPreference='Stop'; $p=(Get-Location).Path; $sid=[System.Security.Principal.WindowsIdentity]::GetCurrent().User; $acl=New-Object System.Security.AccessControl.DirectorySecurity; $acl.SetOwner($sid); $acl.SetAccessRuleProtection($true,$false); $rule=New-Object System.Security.AccessControl.FileSystemAccessRule($sid,'FullControl','ContainerInherit,ObjectInherit','None','Allow'); $acl.AddAccessRule($rule); Set-Acl -LiteralPath $p -AclObject $acl; $check=Get-Acl -LiteralPath $p; if(-not $check.AreAccessRulesProtected){throw 'ACL not protected'}",dir);return dir;}catch(e){fs.rmSync(dir,{recursive:true,force:true});throw e;}}
async function req(url,{token,method='GET',body,form}={}){const r=await fetch(url,{method,headers:{...(token?{Authorization:`Bearer ${token}`}:{ }),...(body?{'Content-Type':'application/json'}:{}),...(form?{'Content-Type':'application/x-www-form-urlencoded'}:{})},...(body?{body:JSON.stringify(body)}:{}),...(form?{body:new URLSearchParams(form)}:{}),signal:AbortSignal.timeout(20000),redirect:'error'});const j=await r.json().catch(()=>null);if(!r.ok)throw apiDiagnostic(url,r.status,j,r.headers.get('date'));return j;}
async function main(){
 if(process.argv.length!==3||process.argv[2]!=='--create-key-and-configure-disabled'){console.log('NO CHANGES. Explicit --create-key-and-configure-disabled required.');return;}
 if(process.platform!=='win32')throw Error('Windows required');
 if(process.env.FIRESTORE_EMULATOR_HOST||process.env.FIREBASE_AUTH_EMULATOR_HOST)throw Error('emulator configured');
 const cfg=JSON.parse(fs.readFileSync(path.join(ROOT,'android/app/google-services.json'),'utf8'));if(cfg.project_info?.project_id!==PROJECT)throw Error('project mismatch');
 if(require('./automation_preflight.cjs').audit(ROOT)!==4)throw Error('source mismatch');
 const {applicationDefault}=require('node:module').createRequire(path.join(ROOT,'functions/package.json'))('firebase-admin/app');
 const {access_token:operator}=await applicationDefault().getAccessToken();
 console.log(`PROJECT: ${PROJECT} | DEDICATED KEY SETUP | BOTH WORKERS DISABLED`);
 const account=await req(IAM,{token:operator});if(account.email!==EMAIL||account.disabled)throw Error('unexpected service account');
 const policy=await req(`https://cloudresourcemanager.googleapis.com/v1/projects/${PROJECT}:getIamPolicy`,{token:operator,method:'POST',body:{options:{requestedPolicyVersion:3}}});
 if(require('./automation_iam_setup.cjs').plan(policy).changed)throw Error('required direct roles missing');
 const keys=await req(`${IAM}/keys?keyTypes=USER_MANAGED`,{token:operator});if(!keys||!Array.isArray(keys.keys??[]))throw Error('key inventory invalid');if((keys.keys??[]).length)throw Error('existing user-managed key; do not create another');
 const dir=prepareDir();let keyName=null,createAttempt=false,uploadAttempt=false,stage='CLI preflight';
 try{
  // Confirm CLI access before generating any long-lived key. Never print its output.
  ps(`& npx.cmd --yes supabase@2 secrets list --project-ref ${REF}; exit $LASTEXITCODE`,dir);
  stage='IAM key creation';createAttempt=true;const k=await req(`${IAM}/keys`,{token:operator,method:'POST',body:{privateKeyType:'TYPE_GOOGLE_CREDENTIALS_FILE',keyAlgorithm:'KEY_ALG_RSA_2048'}});
  const id=k?.name?.split('/').pop();if(/^[a-f0-9]{40}$/.test(id||''))keyName=`${IAM}/keys/${id}`;
  const sa=credential(k);console.log('KEY: dedicated user-managed key created; never printed.');
  stage='OAuth token exchange';const t=await exchange(sa);
  if(typeof t?.access_token!=='string'||!t.access_token)throw Error('OAuth token missing');const token=t.access_token;console.log('PASS: dedicated service account OAuth token');
  stage='Firestore read-only probe';const query=await req(`https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents:runQuery`,{token,method:'POST',body:{structuredQuery:{from:[{collectionId:'orders'}],limit:1,select:{fields:[{fieldPath:'__name__'}]}}}});if(!Array.isArray(query))throw Error('unexpected Firestore query result');console.log('PASS: Firestore read-only probe (limit 1; no contents printed)');
  stage='FCM validation-only probe';const fcm=await req(`https://fcm.googleapis.com/v1/projects/${PROJECT}/messages:send`,{token,method:'POST',body:fcmBody()});if(!fcm||typeof fcm.name!=='string'||!fcm.name)throw Error('unexpected FCM validation result');console.log('PASS: FCM validate_only request (no delivery)');
  stage='Private env preparation';fs.writeFileSync(path.join(dir,'worker.env'),envText(sa),{flag:'wx',mode:0o600});
  stage='Supabase secret upload';uploadAttempt=true;const out=ps(`& npx.cmd --yes supabase@2 secrets set --env-file worker.env --project-ref ${REF}; exit $LASTEXITCODE`,dir);
  // CLI confirmation may be on stderr; successful process exit is the confirmation used here.
  console.log('CONFIG: Supabase CLI exited successfully; credential set requested; both flags false.');
  console.log('RESULT: 3/3 LOCAL CREDENTIAL LIVE CHECKS PASS; secret upload command succeeded.');
  console.log('Actual worker-side credential parsing, writes, device delivery and scheduler NOT TESTED. No local key retained intentionally; rotate via IAM when needed.');
 }catch(e){
  console.error('FAILED STAGE: '+stage);
  if(keyName&&!uploadAttempt){try{await req(keyName,{token:operator,method:'DELETE'});console.log('ROLLBACK: newly created key deleted before upload.');}catch{console.error('WARNING: new key deletion not confirmed. Review dedicated account keys.');}}
  else if(createAttempt)console.error('WARNING: a key may exist or secret upload may have occurred. Do not retry; inspect dedicated account key inventory.');
  throw e;
 }finally{try{fs.rmSync(dir,{recursive:true,force:true});}catch{console.error('WARNING: private temporary directory cleanup failed. Do not share it; remove locally: '+dir);process.exitCode=1;}}
}
if(require.main===module)main().catch(e=>{const msg=e?.message||'';console.error('STOP: '+(e?.safeApi?msg:/^(HTTP \d{3}( [A-Z_]+)?|Windows required|emulator configured|project mismatch|source mismatch|unexpected service account|required direct roles missing|key inventory invalid|existing user-managed key; do not create another|local PowerShell or CLI command failed|unexpected credential|unexpected key type|OAuth token missing|unexpected Firestore query result|unexpected FCM validation result|unexpected env encoding)$/.test(msg)?msg:'local credential or API failure'));process.exitCode=1;});
module.exports={credential,jwt,envText,fcmBody,PROJECT,EMAIL,SCOPE,apiDiagnostic,exchange};
