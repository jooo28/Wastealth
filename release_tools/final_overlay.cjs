'use strict';
// Applies only reviewed changed/new source after comparing both current tree
// and verified Phase 7 checkpoint. No restoration, cloud actions or deletion.
const fs=require('node:fs');const path=require('node:path');
const {inventory,validateManifest,verify,isInside}=require('./production_engineering.cjs');
const {differences,clean}=require('./phase7_verify.cjs');
const ROOT=path.resolve(__dirname,'..'),MANIFEST='release_tools/final_overlay_manifest.json';
const format='wastealth-source-checkpoint-v1';
const manifest=files=>({format,files});
const font=p=>/^assets\/fonts\/[^/]+\.(?:otf|ttf)$/i.test(p);
function plan(before,payload){
 const expected=validateManifest(manifest(before));const candidate=validateManifest(manifest(payload));
 if(candidate.some(f=>font(f.path)||f.path===MANIFEST))throw Error('Unexpected font or manifest in payload');
 const changes=differences(manifest(expected.filter(f=>!font(f.path))),candidate);
 if(changes.removed.length)throw Error('Candidate removes reviewed source files: '+changes.removed.join(', '));
 return changes;
}
function check(candidate,project,checkpoint){
 candidate=fs.realpathSync(candidate);project=fs.realpathSync(project);checkpoint=fs.realpathSync(checkpoint);
 if(isInside(candidate,project)||isInside(project,candidate)||isInside(project,checkpoint)||isInside(checkpoint,project))throw Error('Use separate project, checkpoint and candidate directories');
 const data=JSON.parse(fs.readFileSync(path.join(candidate,MANIFEST),'utf8'));
 if(data?.version!==1)throw Error('Unknown final overlay manifest');
 const changes=plan(data.before,data.payload);
 const expected=manifest(data.before);
 verify(checkpoint);
 const backupDiff=differences(expected,inventory(path.join(checkpoint,'source')));
 const projectDiff=differences(expected,inventory(project));
 const payloadDiff=differences(manifest(data.payload),inventory(candidate).filter(f=>f.path!==MANIFEST));
 if(!clean(backupDiff)||!clean(projectDiff)||!clean(payloadDiff)){
  console.log(JSON.stringify({backupDiff,projectDiff,payloadDiff},null,2));
  throw Error('Baseline or candidate differs. No files were changed. Review the differences.');
 }
 // An existing excluded path must never be overwritten by a new source file.
 for(const p of changes.added)if(fs.existsSync(path.join(project,p)))throw Error('New source already exists: '+p);
 return {candidate,project,changes};
}
function apply(result){
 const {candidate,project,changes}=result;
 for(const p of [...changes.changed,...changes.added]){
  const dest=path.join(project,p);fs.mkdirSync(path.dirname(dest),{recursive:true});
  fs.copyFileSync(path.join(candidate,p),dest,changes.added.includes(p)?fs.constants.COPYFILE_EXCL:0);
 }
 return changes.changed.length+changes.added.length;
}
function main(args){
 const [mode,project,checkpoint,confirmation]=args;
 if(!['check','apply'].includes(mode)||!project||!checkpoint||(mode==='check'&&args.length!==3)||(mode==='apply'&&(args.length!==4||confirmation!=='--confirm=OVERLAY')))throw Error('Use check PROJECT CHECKPOINT or apply PROJECT CHECKPOINT --confirm=OVERLAY');
 const result=check(ROOT,project,checkpoint);console.log(JSON.stringify(result.changes,null,2));
 if(mode==='check'){console.log('PASS: checkpoint, current source and candidate match. No files changed.');return;}
 try{const count=apply(result);console.log(`Applied ${count} reviewed files. No files deleted. Run analyzer and regression before build.`);}
 catch(e){throw Error('Overlay may be partially applied; stop and use verified checkpoint to recover. '+e.message);}
}
module.exports={plan,check,apply};
if(require.main===module){try{main(process.argv.slice(2));}catch(e){console.error('STOP: '+e.message);process.exitCode=1;}}
