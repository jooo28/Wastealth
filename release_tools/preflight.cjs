'use strict';
// Read-only. No network, deploy, authentication, writes, or credential printing.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const manifest = require('./phase55_manifest.json');
const argv=process.argv.slice(2);
let root=process.cwd(), mode='snapshot', sourceOnly=false, expectedProject='', expectedRef='';
function usage(){console.log('node release_tools/preflight.cjs [--root PATH] [--mode snapshot|staging] [--project STAGING_ID --supabase-ref STAGING_REF] [--source-only]');}
for(let i=0;i<argv.length;i++){
  const a=argv[i]; if(a==='--help'){usage();process.exit(0);}
  if(a==='--source-only'){sourceOnly=true;continue;}
  if(!['--root','--mode','--project','--supabase-ref'].includes(a)||!argv[i+1]||argv[i+1].startsWith('--')){usage();process.exit(2);}
  const v=argv[++i]; if(a==='--root')root=v;else if(a==='--mode')mode=v;else if(a==='--project')expectedProject=v;else expectedRef=v;
}
const production='waste2wealth-bc2b1', productionRef='wvixfmdkghmkvupmxmvq', productionPackage='com.example.waste2wealth';
if(!['snapshot','staging'].includes(mode)|| (mode==='staging'&&(sourceOnly||!/^[a-z][a-z0-9-]{4,29}$/.test(expectedProject)||expectedProject===production||expectedProject.startsWith('demo-')||!/^[a-z0-9]{20}$/.test(expectedRef)||expectedRef===productionRef))){console.error('Invalid mode or staging identifiers. Production and demo projects are forbidden in staging mode.');process.exit(2);}
root=path.resolve(root);
const read=(f)=>fs.readFileSync(path.join(root,f));
const txt=(f)=>read(f).toString('utf8');
const json=(f)=>JSON.parse(txt(f).replace(/^\uFEFF/,''));
const hash=(b)=>crypto.createHash('sha256').update(b).digest('hex');
let same=0,changed=0,missing=0,allowed=0,refIssues=0,failures=0,warnings=0;
function warn(s){warnings++;console.log('WARN: '+s);}
function check(ok,s){console.log((ok?'PASS: ':'BLOCK: ')+s);if(!ok)failures++;}
console.log('Wastealth release preflight ('+mode+') — read-only');
for(const f of manifest.files){
  if(mode==='staging'&&['firebase.json','lib/firebase_options.dart'].includes(f.path)){allowed++;continue;}
  try{
    let b=read(f.path);if(f.text)b=Buffer.from(b.toString('utf8').replace(/\r\n/g,'\n'));
    if(hash(b)===f.sha256){same++;continue;}
    if(f.kind==='reference'){refIssues++;warn('Reference differs: '+f.path);}else{changed++;console.log('REVIEW: changed '+f.path);}
  }catch{
    if(f.kind==='reference'){refIssues++;warn('Reference missing: '+f.path);}else{missing++;console.log('BLOCK: unreadable/missing '+f.path);}
  }
}
console.log(`SOURCE: ${same} matched, ${changed} changed, ${missing} missing, ${allowed} staging config exceptions, ${refIssues} reference differences.`);
check(changed===0&&missing===0,'Required source baseline matches; intentional local edits need manual review.');
if(!sourceOnly){
  let dart='', android={}, cfg={}, publicCfg={}, gradle='', manifestXml='';
  function load(f,fn){try{return fn(f);}catch{check(false,'Missing or invalid '+f);return null;}}
  dart=load('lib/firebase_options.dart',txt)||'';
  android=load('android/app/google-services.json',json)||{};
  cfg=load('firebase.json',json)||{};
  publicCfg=load('wastealth.public.json',json)||{};
  gradle=load('android/app/build.gradle.kts',txt)||'';
  manifestXml=load('android/app/src/main/AndroidManifest.xml',txt)||'';
  const dartProjects=[...dart.matchAll(/projectId\s*:\s*['"]([^'"]+)['"]/g)].map(m=>m[1]);
  const project=android.project_info?.project_id;
  const appId=gradle.match(/applicationId\s*=\s*['"]([^'"]+)['"]/)?.[1];
  const client=(Array.isArray(android.client)?android.client:[]).find(c=>c.client_info?.android_client_info?.package_name===appId);
  const dartApp=dart.match(/static\s+const\s+FirebaseOptions\s+android\s*=\s*FirebaseOptions\s*\(([\s\S]*?)\);/)?.[1]?.match(/appId\s*:\s*['"]([^'"]+)['"]/)?.[1];
  check(!!project&&dartProjects.length>0&&dartProjects.every(p=>p===project),'Dart and Android Firebase project IDs agree.');
  check(!!appId&&!!client&&!!dartApp&&dartApp===client.client_info?.mobilesdk_app_id,'Android package and app ID agree with Firebase files.');
  check(cfg.firestore?.rules==='firestore.rules'&&!cfg.functions&&!cfg.storage,'Firebase configuration points at local rules; no functions/storage deployment target.');
  if(cfg.flutter?.platforms?.android?.default?.projectId)check(cfg.flutter.platforms.android.default.projectId===project,'FlutterFire Android metadata matches project.');
  if(cfg.flutter?.platforms?.dart?.['lib/firebase_options.dart']?.projectId)check(cfg.flutter.platforms.dart['lib/firebase_options.dart'].projectId===project,'FlutterFire Dart metadata matches project.');
  const keys=Object.keys(publicCfg), key=publicCfg.SUPABASE_PUBLISHABLE_KEY;
  const ref=typeof publicCfg.SUPABASE_URL==='string'?publicCfg.SUPABASE_URL.match(/^https:\/\/([a-z0-9]{20})\.supabase\.co\/?$/)?.[1]:null;
  let publicKey=typeof key==='string'&&/^sb_publishable_[A-Za-z0-9_-]+$/.test(key);
  if(!publicKey&&typeof key==='string'){try{const claims=JSON.parse(Buffer.from(key.split('.')[1],'base64url').toString('utf8'));publicKey=claims.role==='anon'&&claims.ref===ref;}catch{}}
  check(keys.every(k=>['SUPABASE_URL','SUPABASE_PUBLISHABLE_KEY','NOTIFICATION_WORKER_URL'].includes(k))&&!!ref&&publicKey,'Public build config has expected fields and public key format (not a key-validity check).');
  if(publicCfg.NOTIFICATION_WORKER_URL)warn('Legacy notification worker URL is set. Review/remove before enabling new automation.');
  check(manifestXml.includes('android.permission.POST_NOTIFICATIONS'),'Android notification permission declared.');
  if(!/com\.google\.firebase\.messaging\.default_notification_channel_id/.test(manifestXml))warn('No FCM default notification channel metadata found. Validate background/terminated notifications.');
  if(/signingConfigs\.getByName\(['"]debug['"]\)/.test(gradle))warn('Release Gradle config uses debug signing. Internal test only; production signing decision required.');
  if(mode==='staging'){
    check(project===expectedProject&&project!==production,'Staging Firebase project matches explicit target.');
    check(ref===expectedRef&&ref!==productionRef,'Staging Supabase reference matches explicit target.');
    check(!!appId&&appId!==productionPackage,'Distinct staging Android application ID; do not overwrite production app.');
    check(!publicCfg.NOTIFICATION_WORKER_URL,'Legacy notification worker disabled in staging.');
    check(!dart.includes(production),'Dart config contains no known production project ID.');
  }else if(project===production){warn('Current app is configured for production Firebase. Do not run live synthetic tests here.');}
  if(ref===productionRef)warn('Current build uses the known production Supabase project.');
  // No secret values or full config contents are ever printed.
}
console.log(`RESULT: ${failures===0?'PREFLIGHT PASS':'PREFLIGHT BLOCKED'}; ${failures} blocking checks, ${warnings} warnings.`);
console.log(sourceOnly?'Source-only mode; Android/public config not checked.':'Configuration checks are static; no live backend or signing verification.');
process.exitCode=failures?1:0;
