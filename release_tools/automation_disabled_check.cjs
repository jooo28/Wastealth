'use strict';
// One-time QA secrets. Never print them. Workers must remain disabled.
const fs=require('node:fs'),os=require('node:os'),path=require('node:path'),crypto=require('node:crypto');
const {spawnSync}=require('node:child_process');
const REF='wvixfmdkghmkvupmxmvq',BASE=`https://${REF}.supabase.co`;
const root=path.resolve(__dirname,'..');
function makeSecrets(){return {campus:crypto.randomBytes(32).toString('hex'),smart:crypto.randomBytes(32).toString('hex')};}
function envText(s){return `CAMPUS_AUTOMATION_ENABLED=false\nSMART_ALERT_ENABLED=false\nCAMPUS_AUTOMATION_SECRET=${s.campus}\nSMART_ALERT_CRON_SECRET=${s.smart}\n`;}
function setSecrets(s,run=spawnSync){
 const dir=fs.mkdtempSync(path.join(os.tmpdir(),'wastealth-disabled-qa-'));
 try{
  fs.writeFileSync(path.join(dir,'worker.env'),envText(s),{flag:'wx',mode:0o600});
  const r=run('npx.cmd',['--yes','supabase@2','secrets','set','--env-file','worker.env','--project-ref',REF],{cwd:dir,shell:true,stdio:['ignore','pipe','pipe'],timeout:180000,windowsHide:true,encoding:'utf8'});
  if(r.error||r.status!==0||!`${r.stdout??''}\n${r.stderr??''}`.includes('Finished supabase secrets set.'))throw Error('CLI did not confirm changes; remote state may be partial.');
 }finally{fs.rmSync(dir,{recursive:true,force:true});}
}
async function probes(key,s,request=fetch,print=console.log){
 const cases=[['campus-automation','invalid mode',s.campus,'qa-invalid-mode',400,'invalid_mode'],['campus-automation','events disabled',s.campus,'events',503,'disabled'],['campus-automation','SOS disabled',s.campus,'sos',503,'disabled'],['smart-campus-alerts','smart disabled',s.smart,null,503,'disabled']];
 let pass=0;
 for(const [name,label,secret,mode,status,code] of cases){
  try{const r=await request(`${BASE}/functions/v1/${name}`,{method:'POST',headers:{apikey:key,'x-cron-secret':secret,...(mode?{'x-worker-mode':mode}:{})},redirect:'error',signal:AbortSignal.timeout(30000)});const b=await r.json().catch(()=>null);
   if(r.status!==status||b?.code!==code){print(`STOP: ${name} / ${label}: HTTP ${r.status}; expected response not confirmed. Remaining probes skipped.`);break;}
   pass++;print(`PASS: ${name} / ${label} (HTTP ${status}; exact ${code})`);
  }catch{print(`STOP: ${name} / ${label}: request failed. Remaining probes skipped.`);break;}
 }
 return pass;
}
async function main(){
 if(process.argv.length!==3||process.argv[2]!=='--configure-disabled'){console.log('No changes made. Use --configure-disabled only for the existing test backend with no active scheduler. This rotates both worker secrets and forces both enable flags false.');return;}
 if(process.platform!=='win32')throw Error('Windows CLI required.');
 const key=require('./proof_no_account.cjs').config(root);
 if(require('./automation_preflight.cjs').audit(root)!==4)throw Error('Source mismatch.');
 console.log('PROJECT: waste2wealth-bc2b1 | DISABLED WORKER QA | rotates two secrets; both flags false.');
 const s=makeSecrets();setSecrets(s);
 console.log('CONFIG: CLI confirmed both QA secrets and disabled flags set.');
 const pass=await probes(key,s);
 console.log(`RESULT: ${pass}/4 AUTHORIZED GUARD CHECKS PASS.`);
 console.log('QA secrets not retained locally; rotate again for Vault/scheduler setup. No scheduler or enable action requested. IAM, FCM, actual worker execution NOT TESTED.');
 if(pass!==4)process.exitCode=1;
}
if(require.main===module)main().catch(()=>{console.error('STOP: local check or CLI configuration failed. Do not retry blindly; remote configuration may have changed.');process.exitCode=1;});
module.exports={makeSecrets,envText,setSecrets,probes};
