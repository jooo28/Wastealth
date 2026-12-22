'use strict';
// Deploy only the reviewed Firestore rules, never data or indexes.
const fs=require('node:fs');
const path=require('node:path');
const crypto=require('node:crypto');
const {spawnSync}=require('node:child_process');
const EXPECTED_PROJECT='waste2wealth-bc2b1';
const OLD='d2a7d418414aab47566f55360a8da87901d56fb31464da1a2131c616a611aa4a';
const NEXT='0a9d19d32b7587c8116ad95d36a7bb3a0489823df13ea9ee70f039de8ef1b5d2';
const norm=s=>s.replace(/^\uFEFF/,'').replace(/\r\n/g,'\n');
const sha=s=>crypto.createHash('sha256').update(norm(s)).digest('hex');
function requireHash(s,h,label){if(sha(s)!==h)throw Error(label+' hash mismatch. No automatic overwrite.');}
function validateConfig(c){if(c.firestore?.rules!=='firestore.rules'||c.firestore?.database&&c.firestore.database!=='(default)'||c.firestore?.predeploy||c.firestore?.postdeploy||c.firestore?.target)throw Error('Unexpected Firestore config.');}
function currentHash(r){if(r.ruleset.source.files.length!==1)throw Error('Unexpected live rules source count.');return sha(r.ruleset.source.files[0].content);}
async function main(){
 const mode=process.argv[2];
 if(!['--deploy-preserve-data','--verify'].includes(mode)||process.argv.length!==3)throw Error('Use --deploy-preserve-data or --verify.');
 const root=path.resolve(__dirname,'..');
 if(process.cwd()!==root)throw Error('Run from project root.');
 const {PROJECT,checkConfig,getRules,requestWith}=require('./backend_backup.cjs');
 if(PROJECT!==EXPECTED_PROJECT)throw Error('Unexpected project.');
 const local=checkConfig(root,process.env);
 requireHash(local,NEXT,'Candidate');
 validateConfig(JSON.parse(fs.readFileSync(path.join(root,'firebase.json'),'utf8')));
 const backup=path.resolve(root,'..','Wastealth_Private_Backups','cutover-XHckxO');
 requireHash(fs.readFileSync(path.join(backup,'deployed-firestore.rules'),'utf8'),OLD,'Rollback');
 requireHash(fs.readFileSync(path.join(backup,'candidate-firestore.rules'),'utf8'),NEXT,'Backup candidate');
 const manifest=JSON.parse(fs.readFileSync(path.join(backup,'deployed-rules.json'),'utf8'));
 if(manifest.release?.name!==`projects/${PROJECT}/releases/cloud.firestore`||currentHash(manifest)!==OLD)throw Error('Unexpected backup manifest.');
 const encrypted=JSON.parse(fs.readFileSync(path.join(backup,'firestore-snapshot.enc.json'),'utf8'));
 if(encrypted.format!=='wastealth-backup-v1'||!encrypted.ciphertext||!encrypted.tag)throw Error('Invalid backup envelope.');
 console.log('PASS: tested candidate, rollback hashes and encrypted backup envelope. Prior decryption test not repeated.');
 const {applicationDefault}=require('node:module').createRequire(path.join(root,'functions/package.json'))('firebase-admin/app');
 const request=requestWith(applicationDefault());
 const before=currentHash(await getRules(request,local));
 console.log('LIVE RULES SHA256: '+before);
 if(before===NEXT){console.log('RESULT: TESTED CANDIDATE IS LIVE. No deployment performed.');return;}
 if(mode==='--verify')throw Error('Candidate not confirmed live.');
 if(before!==OLD)throw Error('Unexpected live rules hash.');
 // Isolate the deployment from hooks/other services in local firebase.json.
 const config=path.join(root,'firebase.cutover-rules-only.json');
 fs.writeFileSync(config,JSON.stringify({firestore:{rules:'firestore.rules'}},null,2),{flag:'wx'});
 try{
  console.log('DEPLOY: Firestore rules only; existing documents and indexes are not modified by this command.');
  const command='firebase.cmd deploy --only firestore:rules --config firebase.cutover-rules-only.json --project waste2wealth-bc2b1 --non-interactive';
  const child=process.platform==='win32'?spawnSync('cmd.exe',['/d','/s','/c',command],{cwd:root,stdio:'inherit',shell:false}):spawnSync('firebase',['deploy','--only','firestore:rules','--config','firebase.cutover-rules-only.json','--project',EXPECTED_PROJECT,'--non-interactive'],{cwd:root,stdio:'inherit',shell:false});
  if(child.error||child.status!==0)throw Error('Deployment CLI did not report success. Verify live state before retrying.');
  const after=currentHash(await getRules(request,local));
  console.log('LIVE RULES SHA256 AFTER: '+after);
  if(after!==NEXT)throw Error('Candidate not confirmed live.');
  console.log('RESULT: RULES CUTOVER PASS; TESTED CANDIDATE IS LIVE.');
 }finally{fs.unlinkSync(config);}
 console.log('No document writes, index changes or worker activation requested. Actual client flows and restore still untested.');
}
module.exports={sha,requireHash,validateConfig,currentHash};
if(require.main===module)main().catch(e=>{const m=String(e.message||'');console.error('STOP: '+(/^(Use --|Run from|Unexpected |Candidate |Rollback |Backup candidate |Invalid backup|Deployment CLI|Read-only API)/.test(m)?m:'Local filesystem, CLI or credential failure. Verify state before retry.'));process.exitCode=1;});
