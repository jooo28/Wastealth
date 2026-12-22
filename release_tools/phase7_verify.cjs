'use strict';
// Read-only verification of the reconstructed Phase 6 baseline before overlay.
// No copying/restoring, signing, deployment, credential reads or network access.
const fs=require('node:fs');
const path=require('node:path');
const {inventory,validateManifest,verify}=require('./production_engineering.cjs');
const baseline=()=>JSON.parse(fs.readFileSync(path.join(__dirname,'phase7_baseline.json'),'utf8'));
function differences(expected,actual){
 const before=new Map(validateManifest(expected).map(x=>[x.path,x]));
 const after=new Map(validateManifest({format:'wastealth-source-checkpoint-v1',files:actual}).map(x=>[x.path,x]));
 return {added:[...after.keys()].filter(p=>!before.has(p)),removed:[...before.keys()].filter(p=>!after.has(p)),changed:[...before.keys()].filter(p=>after.has(p)&&(before.get(p).bytes!==after.get(p).bytes||before.get(p).sha256!==after.get(p).sha256))};
}
function checkProject(root,expected=baseline()){return differences(expected,inventory(root));}
function checkCheckpoint(root,expected=baseline()){
 verify(root);
 return differences(expected,inventory(path.join(root,'source')));
}
function clean(d){return Object.values(d).every(x=>x.length===0);}
function main(args){const [mode,root]=args;if(args.length!==2||!['project','checkpoint'].includes(mode))throw Error('Use: project PROJECT_ROOT | checkpoint CHECKPOINT_DIR');const d=mode==='project'?checkProject(root):checkCheckpoint(root);console.log(JSON.stringify(d,null,2));if(!clean(d)){console.error('STOP: baseline differs. Review before overlay; no files changed.');process.exitCode=1;}else console.log('PASS: reconstructed Phase 6 baseline matches all 376 source records. No files changed.');}
module.exports={differences,checkProject,checkCheckpoint,clean};
if(require.main===module){try{main(process.argv.slice(2));}catch(e){console.error('STOP: '+(e instanceof SyntaxError?'Invalid source manifest':e.message));process.exitCode=1;}}
