'use strict';
const fs=require('node:fs'),os=require('node:os'),path=require('node:path'),crypto=require('node:crypto');
const {spawnSync}=require('node:child_process');
const REF='wvixfmdkghmkvupmxmvq',NAME='wastealth-qa-credential-probe',SECRET='WASTEALTH_QA_PROBE_SECRET',ROOT=path.resolve(__dirname,'..');
const URL=`https://${REF}.supabase.co/functions/v1/${NAME}`;
function ps(command,dir){const r=spawnSync('powershell.exe',['-NoProfile','-NonInteractive','-Command',command],{cwd:dir,stdio:['ignore','pipe','pipe'],encoding:'utf8',timeout:180000,windowsHide:true,shell:false});if(r.error||r.status!==0)throw Error('CLI operation failed');return r.stdout||'';}
function cli(args,dir=ROOT){return ps(`$env:SUPABASE_YES='true'; & npx.cmd --yes supabase@2 ${args} --project-ref ${REF}; exit $LASTEXITCODE`,dir);}
function parseList(raw){const a=JSON.parse(raw.replace(/^\uFEFF/,''));if(!Array.isArray(a)||a.some(x=>!x||typeof x!=='object'))throw Error('CLI inventory invalid');return a;}
function functionExists(rows){return rows.some(r=>r.slug===NAME||r.name===NAME||r.Slug===NAME||r.Name===NAME);}
function secretExists(rows){return rows.some(r=>r.name===SECRET||r.Name===SECRET);}
function inventories(){const functions=parseList(cli('functions list --output json')),secrets=parseList(cli('secrets list --output json'));if(!functions.some(r=>r.slug==='campus-automation'||r.name==='campus-automation')||!functions.some(r=>r.slug==='smart-campus-alerts'||r.name==='smart-campus-alerts'))throw Error('expected worker inventory missing');if(!secrets.some(r=>r.name==='SMART_ALERT_GOOGLE_SERVICE_ACCOUNT'||r.Name==='SMART_ALERT_GOOGLE_SERVICE_ACCOUNT'))throw Error('credential secret inventory missing');return {functions,secrets};}
function protectedDir(){const dir=fs.mkdtempSync(path.join(os.tmpdir(),'wastealth-runtime-qa-'));try{ps("$ErrorActionPreference='Stop'; $p=(Get-Location).Path; $sid=[System.Security.Principal.WindowsIdentity]::GetCurrent().User; $acl=New-Object System.Security.AccessControl.DirectorySecurity; $acl.SetOwner($sid); $acl.SetAccessRuleProtection($true,$false); $rule=New-Object System.Security.AccessControl.FileSystemAccessRule($sid,'FullControl','ContainerInherit,ObjectInherit','None','Allow'); $acl.AddAccessRule($rule); Set-Acl -LiteralPath $p -AclObject $acl; if(-not (Get-Acl -LiteralPath $p).AreAccessRulesProtected){throw 'ACL not protected'}",dir);return dir;}catch(e){fs.rmSync(dir,{recursive:true,force:true});throw e;}}
const codes=new Set(['method_not_allowed','unauthorized','flags_not_disabled','project_mismatch','credential_mismatch','credential_parse_failed','oauth_failed','firestore_failed','fcm_failed','credential_probe_pass']);
async function probe(key,secret,request=fetch){const r=await request(URL,{method:'POST',headers:{apikey:key,...(secret?{'x-cron-secret':secret}:{})},signal:AbortSignal.timeout(35000),redirect:'error'});const b=await r.json().catch(()=>null);return {status:r.status,code:codes.has(b?.code)?b.code:'unconfirmed'};}
async function main(){
 if(process.argv.length!==3||process.argv[2]!=='--temporary-probe'){console.log('NO CHANGES. Explicit --temporary-probe required.');return;}
 if(process.platform!=='win32')throw Error('Windows required');
 if(require('./automation_preflight.cjs').audit(ROOT)!==4)throw Error('source mismatch');
 const key=require('./proof_no_account.cjs').config(ROOT);
 const before=inventories();if(functionExists(before.functions)||secretExists(before.secrets))throw Error('QA resources already exist; stop and inspect');
 console.log('PROJECT: waste2wealth-bc2b1 | TEMPORARY EDGE CREDENTIAL PROBE | no enable or scheduler changes');
 const secret=crypto.randomBytes(32).toString('hex'),dir=protectedDir();let secretAttempt=false,deployAttempt=false,pass=false,cleanup=true;
 try{
  fs.writeFileSync(path.join(dir,'probe.env'),`${SECRET}=${secret}\n`,{flag:'wx',mode:0o600});
  secretAttempt=true;cli('secrets set --env-file probe.env',dir);console.log('QA: temporary secret set.');
  deployAttempt=true;cli(`functions deploy ${NAME} --no-verify-jwt --use-api`);console.log('QA: temporary function deployed.');
  const deny=await probe(key,null);if(deny.status!==401||deny.code!=='unauthorized')throw Error(`negative guard HTTP ${deny.status} ${deny.code}`);console.log('PASS: unauthenticated probe rejected');
  const result=await probe(key,secret);if(result.status!==200||result.code!=='credential_probe_pass')throw Error(`authorized probe HTTP ${result.status} ${result.code}`);
  console.log('PASS: both flags false + dedicated credential parsed in Edge runtime');console.log('PASS: JOSE OAuth + Firestore read + FCM validate_only in Edge runtime');pass=true;
 }finally{
  if(deployAttempt){try{const rows=parseList(cli('functions list --output json'));if(functionExists(rows))cli(`functions delete ${NAME}`);if(functionExists(parseList(cli('functions list --output json'))))throw Error('function remains');console.log('CLEANUP: QA function absent.');}catch{cleanup=false;console.error('CLEANUP UNCONFIRMED: inspect temporary function '+NAME);}}
  if(secretAttempt){try{const rows=parseList(cli('secrets list --output json'));if(secretExists(rows))cli(`secrets unset ${SECRET}`);if(secretExists(parseList(cli('secrets list --output json'))))throw Error('secret remains');console.log('CLEANUP: QA secret absent.');}catch{cleanup=false;console.error('CLEANUP UNCONFIRMED: inspect temporary secret '+SECRET);}}
  try{fs.rmSync(dir,{recursive:true,force:true});}catch{cleanup=false;console.error('CLEANUP UNCONFIRMED: private local temporary directory.');}
  if(!cleanup)process.exitCode=1;
 }
 if(pass&&cleanup)console.log('RESULT: EDGE RUNTIME CREDENTIAL PROBE PASS; TEMPORARY QA RESOURCES REMOVED.');
 console.log('Original worker execution, Firestore writes, actual delivery and scheduler NOT TESTED.');
}
if(require.main===module)main().catch(e=>{const m=e?.message||'';console.error('STOP: '+(/^(CLI operation failed|CLI inventory invalid|expected worker inventory missing|credential secret inventory missing|QA resources already exist; stop and inspect|Windows required|source mismatch|(negative guard|authorized probe) HTTP \d{3} [a-z_]+)$/.test(m)?m:'local or network failure')+'. Do not rerun before checking cleanup.');process.exitCode=1;});
module.exports={parseList,functionExists,secretExists,probe};
