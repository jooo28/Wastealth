'use strict';
// Local source checkpoint and release diagnostics. Never deploys, restores over
// a working tree, runs a cloud command, signs an APK or reads credential files.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const ROOT = path.resolve(__dirname, '..');
const PROD = 'waste2wealth-bc2b1';
const PROD_REF = 'wvixfmdkghmkvupmxmvq';
const PROD_PACKAGE = 'com.example.waste2wealth';
const DIRS = ['lib','assets','test','functions','supabase','release_tools','android','ios','web','linux','macos','windows','.github'];
const TOP = /^(?:[A-Za-z0-9_.-]+\.(?:md|txt|ps1|bat)|\.gitignore|\.metadata|package(?:-lock)?\.json|pubspec\.(?:yaml|lock)|analysis_options\.yaml|firebase(?:\.indexes-only)?\.json|firestore(?:\.indexes\.json|\.rules)|storage\.rules|wastealth\.public\.example\.json)$/i;
const EXT = /\.(?:dart|cjs|mjs|js|ts|json|yaml|yml|toml|sql|md|txt|ps1|bat|sh|kt|kts|java|xml|plist|xcconfig|swift|pbxproj|xcworkspacedata|xcscheme|storyboard|h|m|mm|cc|cpp|rc|cmake|properties|html|css|png|jpe?g|webp|ico|svg|ttf|otf|jar|rules|lock|entitlements)$/i;
const MAX_FILES=4000, MAX_BYTES=200*1024*1024;
const sha=b=>crypto.createHash('sha256').update(b).digest('hex');
const json=(r,p)=>JSON.parse(fs.readFileSync(path.join(r,p),'utf8').replace(/^\uFEFF/,''));
const txt=(r,p)=>fs.readFileSync(path.join(r,p),'utf8');
function allowed(p) {
  if(typeof p!=='string'||p.includes('\\')||p.includes(':')||!p.split('/').every(s=>s&&s!=='.'&&s!=='..'&&!/[\x00-\x1f]/.test(s)))return false;
  const parts=p.toLowerCase().split('/'), name=parts.at(-1);
  if(parts.some(x=>['.git','.dart_tool','.gradle','.temp','.idea','.vscode','node_modules','build','coverage','ephemeral','pods','xcuserdata','captures','.cxx','private','backups','release-evidence'].includes(x)))return false;
  if(p==='release_tools/automation_credential_setup.cjs')return true;
  if(name.startsWith('.env')||/(?:^|[_.-])(?:secrets?|credentials?|service[-_]?account|keystore|password|private[-_]?key)(?:[_.-]|$)/i.test(name)&&!name.endsWith('.example')||/\.(?:pem|key|jks|p12|pfx|keystore|apk|aab|log|backup|enc\.json)$/i.test(name))return false;
  if(['wastealth.public.json','google-services.json','googleService-info.plist'.toLowerCase(),'key.properties','local.properties','generated.xcconfig','flutter_export_environment.sh','.firebaserc'].includes(name))return false;
  if(p==='lib/firebase_options.dart')return false; // environment-specific file, keep in separate private backup
  if(parts.length===1)return TOP.test(p);
  if(!DIRS.includes(p.split('/')[0]))return false;
  return EXT.test(name)||['.gitignore','cmakelists.txt','gradlew','podfile'].includes(name);
}
function inventory(root){
 const result=[];let total=0;const seen=new Set();
 function walk(dir,rel=''){
  for(const entry of fs.readdirSync(dir,{withFileTypes:true})){
   const p=rel?`${rel}/${entry.name}`:entry.name, low=entry.name.toLowerCase();
   if(entry.isDirectory()){
    if(!rel&&!DIRS.includes(entry.name))continue;
    if(['.git','.dart_tool','.gradle','.temp','.idea','.vscode','node_modules','build','coverage','ephemeral','pods','xcuserdata','captures','.cxx','private','backups','release-evidence'].includes(low))continue;
    walk(path.join(dir,entry.name),p);continue;
   }
   if(entry.isSymbolicLink()&&(rel||DIRS.includes(entry.name)||allowed(p)))throw Error('Symbolic source entry: '+p);
   if(!allowed(p))continue;
   if(!entry.isFile()||entry.isSymbolicLink())throw Error('Non-regular source entry: '+p);
   const key=p.toLowerCase();if(seen.has(key))throw Error('Case-colliding source path');seen.add(key);
   const data=fs.readFileSync(path.join(root,p));total+=data.length;
   if(result.length>=MAX_FILES||total>MAX_BYTES)throw Error('Source checkpoint limit exceeded');
   result.push({path:p,bytes:data.length,sha256:sha(data)});
  }
 }
 walk(root);return result.sort((a,b)=>a.path<b.path?-1:a.path>b.path?1:0);
}
function same(a,b){return JSON.stringify(a)===JSON.stringify(b);}
function manifest(root){return {format:'wastealth-source-checkpoint-v1',createdAt:new Date().toISOString(),files:inventory(root)};}
function validateManifest(m){
 if(m?.format!=='wastealth-source-checkpoint-v1'||!Array.isArray(m.files)||!m.files.length||m.files.length>MAX_FILES)throw Error('Invalid checkpoint manifest');
 const seen=new Set();let total=0,previous='';
 for(const f of m.files){if(!allowed(f?.path)||seen.has(f.path.toLowerCase())||f.path<=previous||!Number.isSafeInteger(f.bytes)||f.bytes<0||!/^([a-f0-9]{64})$/.test(f.sha256))throw Error('Invalid checkpoint record');seen.add(f.path.toLowerCase());previous=f.path;total+=f.bytes;if(total>MAX_BYTES)throw Error('Checkpoint size limit exceeded');}
 return m.files;
}
function isInside(parent,child){const relative=path.relative(parent,child);return relative===''||(!relative.startsWith('..'+path.sep)&&relative!=='..'&&!path.isAbsolute(relative));}
function checkpoint(root,dest){
 root=fs.realpathSync(root);dest=path.resolve(dest);const parent=fs.realpathSync(path.dirname(dest));dest=path.join(parent,path.basename(dest));
 if(isInside(root,dest))throw Error('Checkpoint must be outside source tree');
 const m=manifest(root);validateManifest(m);
 fs.mkdirSync(dest,{mode:0o700}); // must not exist; never overwrites
 try{
  const target=path.join(dest,'source');fs.mkdirSync(target,{mode:0o700});
  for(const f of m.files){const out=path.join(target,f.path);fs.mkdirSync(path.dirname(out),{recursive:true,mode:0o700});fs.copyFileSync(path.join(root,f.path),out,fs.constants.COPYFILE_EXCL);}
  if(!same(m.files,inventory(target))||!same(m.files,inventory(root)))throw Error('Source changed while copying; checkpoint not finalized');
  fs.writeFileSync(path.join(dest,'manifest.json'),JSON.stringify(m,null,2)+'\n',{flag:'wx',mode:0o600});
  return m.files.length;
 }catch(e){throw Error('Incomplete checkpoint; do not use it. '+e.message);}
}
function verify(dest){if(!fs.lstatSync(dest).isDirectory()||!fs.lstatSync(path.join(dest,'source')).isDirectory()||!fs.lstatSync(path.join(dest,'manifest.json')).isFile())throw Error('Checkpoint must contain regular source and manifest entries');const m=json(dest,'manifest.json');const expected=validateManifest(m);if(!same(expected,inventory(path.join(dest,'source'))))throw Error('Checkpoint changed, missing or extra eligible source files');return expected.length;}
function compare(root,dest){verify(dest);const expected=validateManifest(json(dest,'manifest.json'));const before=new Map(expected.map(f=>[f.path,f])),after=new Map(inventory(root).map(f=>[f.path,f]));return {added:[...after.keys()].filter(p=>!before.has(p)),removed:[...before.keys()].filter(p=>!after.has(p)),changed:[...before.keys()].filter(p=>after.has(p)&&!same(before.get(p),after.get(p)))};}
function publicKey(key){if(typeof key!=='string')return false;if(/^sb_publishable_[A-Za-z0-9_-]+$/.test(key))return true;try{const t=key.split('.');return t.length===3&&JSON.parse(Buffer.from(t[1],'base64url')).role==='anon';}catch{return false;}}
function configChecks(root,{target='development',project=PROD,ref=PROD_REF}={}){
 const failures=[],warnings=[];const check=(condition,message)=>{if(!condition)failures.push(message);};
 if(!['development','staging','production'].includes(target))throw Error('Unknown target');
 check(/^[a-z][a-z0-9-]{4,29}$/.test(project)&&!project.startsWith('demo-')&&/^[a-z0-9]{20}$/.test(ref),'Invalid Firebase/Supabase target format');
 check(target==='staging'?project!==PROD&&ref!==PROD_REF:project===PROD&&ref===PROD_REF,'Target isolation mismatch');
 const a=json(root,'android/app/google-services.json'), f=json(root,'firebase.json'), c=json(root,'wastealth.public.json'), alias=json(root,'.firebaserc'), d=txt(root,'lib/firebase_options.dart'), g=txt(root,'android/app/build.gradle.kts');
 const pkg=g.match(/applicationId\s*=\s*['"]([^'"]+)['"]/)?.[1];
 const appId=d.match(/static\s+const\s+FirebaseOptions\s+android\s*=\s*FirebaseOptions\s*\(([\s\S]*?)\);/)?.[1]?.match(/appId\s*:\s*['"]([^'"]+)['"]/)?.[1];
 const client=a.client?.find(x=>x.client_info?.android_client_info?.package_name===pkg);
 const projects=[...d.matchAll(/projectId\s*:\s*['"]([^'"]+)['"]/g)].map(x=>x[1]);
 check(a.project_info?.project_id===project&&projects.length>0&&projects.every(p=>p===project)&&alias.projects?.default===project,'Firebase Android, Dart or default alias target mismatch');
 check(!!pkg&&!!appId&&client?.client_info?.mobilesdk_app_id===appId,'Android package/Firebase application mismatch');
 check(target==='staging'?pkg!==PROD_PACKAGE:pkg===PROD_PACKAGE,'Android staging/production package isolation mismatch');
 check(f.flutter?.platforms?.android?.default?.projectId===project&&f.flutter?.platforms?.dart?.['lib/firebase_options.dart']?.projectId===project,'FlutterFire metadata target mismatch');
 check(f.firestore?.rules==='firestore.rules'&&!f.functions&&!f.storage&&f.emulators?.firestore?.host==='127.0.0.1'&&f.emulators?.firestore?.port===8085,'Unexpected Firebase deployment/emulator target');
 check(Object.keys(c).every(k=>['SUPABASE_URL','SUPABASE_PUBLISHABLE_KEY','NOTIFICATION_WORKER_URL'].includes(k))&&publicKey(c.SUPABASE_PUBLISHABLE_KEY)&&typeof c.SUPABASE_URL==='string'&&c.SUPABASE_URL.replace(/\/$/,'')===`https://${ref}.supabase.co`,'Public Supabase config missing, unsafe or mismatched');
 if(c.NOTIFICATION_WORKER_URL!==undefined){try{const u=new URL(c.NOTIFICATION_WORKER_URL);check(u.protocol==='https:'&&u.hostname===`${ref}.supabase.co`&&!u.username&&!u.password&&!u.search&&!u.hash&&!u.port,'Notification worker is not on selected Supabase target');}catch{check(false,'Invalid notification worker URL');}}
 const debug=/signingConfigs\.getByName\(\s*['"]debug['"]\s*\)/.test(g);
 const explicitProduction=/val productionSigning = providers\.environmentVariable\("WASTEALTH_PRODUCTION_SIGNING"\)\.orNull == "1"/.test(g)&&/signingConfig = if \(productionSigning\) signingConfigs\.getByName\("production"\) else signingConfigs\.getByName\("debug"\)/.test(g);
 if(debug){
   if(target==='production'&&explicitProduction){
     // Check presence only: do not read/print passwords or attest the signing certificate.
     const local=path.join(root,'android','key.properties');
     check(fs.existsSync(local)&&fs.lstatSync(local).isFile(),'Production signing requires a local regular key.properties file');
     warnings.push('Production signer is opt-in. Verify actual APK certificate and key continuity separately; presence is not signing approval.');
   }else{
     warnings.push('Release build uses debug signing by default; private test APK only. Public release blocked.');
     if(target==='production')failures.push('Production signing must be explicitly configured and verified');
   }
 }
 if(target==='development')warnings.push('Development currently targets existing live project; use synthetic accounts only in an isolated staging project for end-to-end tests.');
 if(target==='production')warnings.push('Static checks alone cannot approve production. Complete RELEASE_ACCEPTANCE.md with verified staging/device evidence.');
 return {failures,warnings};
}
function lockChecks(root){
 const counts={};for(const prefix of ['', 'functions/']){const pkg=json(root,prefix+'package.json'),lock=json(root,prefix+'package-lock.json');const main=lock.packages?.[''];if(lock.lockfileVersion!==3||!main)throw Error('Expected npm lockfile v3');
 for(const type of ['dependencies','devDependencies','optionalDependencies']){const x=pkg[type]||{},y=main[type]||{};if(Object.keys(x).length!==Object.keys(y).length||Object.keys(x).some(k=>x[k]!==y[k]))throw Error('npm manifest/lock mismatch: '+prefix+type);}
 let count=0;for(const [k,v] of Object.entries(lock.packages)){if(!k)continue;if(!v.version||typeof v.integrity!=='string'||!/^sha(?:512|384|256|1)-[A-Za-z0-9+/=]+$/.test(v.integrity)||typeof v.resolved!=='string'||!v.resolved.startsWith('https://registry.npmjs.org/'))throw Error('Unreviewed npm lock source/integrity: '+prefix+k);count++;}counts[prefix||'root']=count;
 }
 const pub=txt(root,'pubspec.lock');if(!/^packages:\s*$/m.test(pub)||!/^sdks:\s*$/m.test(pub)||/^\s+source:\s+(?:git|path)\s*$/m.test(pub))throw Error('Unexpected Flutter lock source');
 const hosted=(pub.match(/^\s+source:\s+hosted\s*$/gm)||[]).length;const hashes=(pub.match(/^\s+sha256:\s+['"]?[a-f0-9]{64}['"]?\s*$/gm)||[]).length;
 if(!hosted||hosted!==hashes)throw Error('Flutter lockfile missing hosted package hashes');
 return {...counts,flutterHosted:hosted};
}
function main(args){const [mode,...rest]=args;
 if(mode==='checkpoint'&&rest.length===1){console.log('Checkpoint copied and verified: '+checkpoint(ROOT,rest[0])+' source files. Keep private config/signing backups separately.');return;}
 if(mode==='verify'&&rest.length===1){console.log('PASS: '+verify(rest[0])+' source file checksums verified. No restore performed.');return;}
 if(mode==='compare'&&rest.length===1){const r=compare(ROOT,rest[0]);console.log(JSON.stringify(r,null,2));if(Object.values(r).some(a=>a.length))process.exitCode=1;return;}
 if(mode==='locks'&&!rest.length){console.log('PASS: lock structure and integrity metadata: '+JSON.stringify(lockChecks(ROOT)));console.log('Not a vulnerability audit.');return;}
 if(mode==='inspect'&&(rest.length===0||rest.length===1||rest.length===3)){
 const target=rest[0]||'development';if((target==='staging')!==(rest.length===3))throw Error('Staging requires explicit Firebase project and Supabase ref');
 const r=configChecks(ROOT,{target,...(rest.length===3?{project:rest[1],ref:rest[2]}:{})});for(const w of r.warnings)console.log('WARN: '+w);for(const f of r.failures)console.log('BLOCK: '+f);console.log('Lock metadata: '+JSON.stringify(lockChecks(ROOT)));console.log(r.failures.length?'Static target checks blocked.':'Static target checks passed. Not release approval.');if(r.failures.length)process.exitCode=1;return;}
 throw Error('Use: locks | inspect [development|production|staging PROJECT REF] | checkpoint NEW_EXTERNAL_DIR | verify CHECKPOINT_DIR | compare CHECKPOINT_DIR');
}
module.exports={allowed,inventory,manifest,validateManifest,checkpoint,verify,compare,configChecks,lockChecks,publicKey,isInside};
if(require.main===module){try{main(process.argv.slice(2));}catch(e){console.error('STOP: '+(e instanceof SyntaxError?'Malformed local JSON; inspect privately.':e.message));process.exitCode=1;}}
