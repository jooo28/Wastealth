'use strict';
// Staging-only local source integration, after the local Flutter resolver succeeds.
const fs=require('node:fs');const path=require('node:path');const {configChecks,lockChecks}=require('./production_engineering.cjs');
const IMPORT="import 'core/release/runtime_ui_flags.dart';";
const HOOK='    // Notifications are best-effort and must never block app startup.';
const plugins=['firebase_app_check','firebase_crashlytics','firebase_performance'];
function wire(source){
 if(typeof source!=='string'||source.includes('CloudStagingAdapter')||source.includes('cloud_staging_adapter.dart'))throw Error('Already integrated or unexpected startup source');
 for(const anchor of [IMPORT,HOOK])if(source.split(anchor).length!==2)throw Error('Startup source changed; manual review required');
 const nl=source.includes('\r\n')?'\r\n':'\n';
 return source.replace(IMPORT,IMPORT+nl+"import 'core/release/cloud_staging_adapter.dart';").replace(HOOK,['    if (!_useFirebaseEmulators) {','      await CloudStagingAdapter.start().timeout(const Duration(seconds: 20));','    }','',HOOK].join(nl));
}
function verifyDependencies(pub,lock){for(const p of plugins){if(!new RegExp(`^  ${p}:\\s+[^\\r\\n]+$`,'m').test(pub)||!new RegExp(`^  ${p}:\\s*$`,'m').test(lock))throw Error('Resolve staging cloud packages first');}}
function main(args){
 const [project,ref]=args;if(args.length!==2)throw Error('Use STAGING_PROJECT STAGING_SUPABASE_REF');const root=path.resolve(__dirname,'..');
 const c=configChecks(root,{target:'staging',project,ref});if(c.failures.length)throw Error('Staging preflight failed');lockChecks(root);
 const r=p=>fs.readFileSync(path.join(root,p),'utf8');verifyDependencies(r('pubspec.yaml'),r('pubspec.lock'));
 const main=path.join(root,'lib/main.dart'),adapter=path.join(root,'lib/core/release/cloud_staging_adapter.dart');
 if(fs.existsSync(adapter))throw Error('Existing cloud adapter; manual review required');
 const next=wire(r('lib/main.dart'));const template=r('release_tools/cloud_staging_adapter.dart.txt');
 const manifest=r('android/app/src/main/AndroidManifest.xml');for(const name of ['firebase_crashlytics_collection_enabled','firebase_performance_collection_enabled'])if(!manifest.includes(`android:name="${name}" android:value="false"`))throw Error('Native collection must default off');
 fs.writeFileSync(adapter,template,{flag:'wx'});fs.writeFileSync(main,next);console.log('Staging startup integration written. SDK compilation, Gradle plugins and console verification still required. No deploy or build performed.');
}
module.exports={wire,verifyDependencies};
if(require.main===module){try{main(process.argv.slice(2));}catch(e){console.error('Cloud staging wiring failed: '+e.message);process.exitCode=1;}}
