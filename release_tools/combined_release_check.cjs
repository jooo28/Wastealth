'use strict';
const fs = require('node:fs');
const path = require('node:path');
const {spawnSync} = require('node:child_process');
const ROOT = path.resolve(__dirname, '..');
const LOCAL = ['firestore_security','spark_orders','lending_security','academic_profile_security','campus_phase1_security','discovery_security','swap_security','trust_passport_security','trust_operator_emulator','shared_inventory_security','communication_security','automation_security','advanced_security'].map(x=>`functions/tests/${x}.test.cjs`);
const UNIT = ['functions/tests/automation_policy.test.mjs','functions/tests/moderation_policy.test.cjs','functions/tests/smart_matching.test.mjs','functions/tests/trust_calculator.test.cjs'];
const LIVE = ['preflight','proof_no_account','index_state','index_preflight','automation_preflight','automation_auth_check','automation_iam_preflight'].map(x=>`release_tools/${x}.cjs`);
function plan(){return [
 ...LIVE.map(file=>({name:file,kind:'node',args:[file]})),
 {name:'Node policy/unit tests',kind:'node',args:['--test',...UNIT]},
 {name:'Flutter analyze',kind:'command',command:'flutter.bat analyze'},
 {name:'Flutter unit/widget tests',kind:'command',command:'flutter.bat test'},
 {name:'Firestore demo emulator regression (13 files)',kind:'emulator'}
];}
function guard(root,env){
 if(env.FIRESTORE_EMULATOR_HOST||env.FIREBASE_AUTH_EMULATOR_HOST)throw Error('Close inherited emulator environment before running this combined check.');
 const cfg=JSON.parse(fs.readFileSync(path.join(root,'firebase.json'),'utf8'));
 const f=cfg.emulators?.firestore;
 if(f?.host!=='127.0.0.1'||f?.port!==8085||cfg.firestore?.rules!=='firestore.rules'||cfg.functions||cfg.storage)throw Error('Unexpected emulator or Firebase configuration; review manually.');
 const p=JSON.parse(fs.readFileSync(path.join(root,'android/app/google-services.json'),'utf8'));
 if(p.project_info?.project_id!=='waste2wealth-bc2b1')throw Error('Unexpected Firebase project.');
 for(const file of [...LOCAL,...UNIT,...LIVE,'firestore.rules','pubspec.yaml','release_tools/run_demo_regression.ps1'])if(!fs.statSync(path.join(root,file)).isFile())throw Error('Missing required test file.');
}
function runAll(steps,run,print=console.log){let pass=0;for(const [i,s] of steps.entries()){
 print(`\n=== ${i+1}/${steps.length} ${s.name} ===`);
 let ok=false;try{ok=run(s)===0;}catch{}
 print(`${ok?'PASS':'STOP'}: ${s.name}`);
 if(!ok){print(`RESULT: ${pass}/${steps.length} GROUPS PASS; stopped at ${s.name}.`);return false;}pass++;
 }print(`RESULT: ${pass}/${steps.length} GROUPS PASS.`);return true;}
function execute(s){
 const opt={cwd:ROOT,stdio:'inherit',env:process.env,windowsHide:true};
 let r;
 if(s.kind==='node')r=spawnSync(process.execPath,s.args,opt);
 else if(s.kind==='emulator')r=spawnSync('powershell.exe',['-NoProfile','-ExecutionPolicy','Bypass','-File',path.join(ROOT,'release_tools','run_demo_regression.ps1')],opt);
 else if(s.kind==='command')r=spawnSync('cmd.exe',['/d','/c',s.command],opt);
 else throw Error('Unknown step');
 return r.status;
}
if(require.main===module){try{
 const args=process.argv.slice(2);
 if(args.length>1||(args.length===1&&args[0]!=='--resume-local'))throw Error('Only --resume-local is supported.');
 const resume=args[0]==='--resume-local';
 if(process.platform!=='win32')throw Error('This launcher is intended for the existing Windows project.');
 guard(ROOT,process.env);
 console.log('WASTEALTH COMBINED QA | LIVE READ-ONLY / NEGATIVE PROBES + LOCAL TESTS | NO DEPLOY');
 const steps=plan();
 if(resume)console.log('RESUME LOCAL: prior live/unit results are not rerun or counted; recheck source, analyze, Flutter tests and demo emulator.');
 if(!runAll(resume?[steps[0],...steps.slice(8)]:steps,execute))process.exitCode=1;
 console.log('Scope: static source, live operator probes, negative auth, local Flutter and demo rules only. No key rotation, secret changes, production writes, worker enable, scheduler, signing or release. Actual worker execution, authenticated student proof, device push and backup restore remain untested by this launcher. IAM inventory is direct bindings only.');
 }catch(e){console.error('STOP: '+(e.code==='ENOENT'?'A required local file is missing.':e.message));process.exitCode=1;}}
module.exports={plan,guard,runAll};
