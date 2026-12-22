'use strict';
// Private, bounded operator queue. No write or deletion capability.
const {requireProject}=require('./operator_session.cjs');
const {validUid}=require('./moderation_policy.cjs');
const {summarize}=require('./account_removal_intake.cjs');
const PAGE=25;
function validate(args,env){
  requireProject(env.WASTEALTH_FIREBASE_PROJECT,env.CONFIRM_REMOVAL_PROJECT,env);
  if((args.length!==1&&args.length!==2)||args[0]!=='list'||(args.length===2&&!validUid(args[1])))throw Error('Use list [afterUID] with explicit project confirmation.');
  return {project:env.WASTEALTH_FIREBASE_PROJECT,after:args[1]||null};
}
function projectPage(docs){
  if(!Array.isArray(docs)||docs.length>PAGE+1)throw Error('Invalid queue page');
  const ids=new Set();
  const rows=docs.map(doc=>{
    if(!validUid(doc.id)||ids.has(doc.id))throw Error('Invalid queue record ID');
    ids.add(doc.id);
    return summarize(doc.id,doc.data());
  });
  const records=rows.slice(0,PAGE);
  return {records,nextAfter:rows.length>PAGE?records.at(-1).uid:null,deletionPerformed:false};
}
async function list(db,documentId,after){
  let query=db.collection('account_deletion_requests').where('status','==','pending').orderBy(documentId).limit(PAGE+1);
  if(after!==null){if(!validUid(after))throw Error('Invalid cursor');query=query.startAfter(after);}
  return projectPage((await query.get()).docs);
}
async function main(){
  const {project,after}=validate(process.argv.slice(2),process.env);
  const {initializeApp,applicationDefault}=require('firebase-admin/app');
  const {getFirestore,FieldPath}=require('firebase-admin/firestore');
  const db=getFirestore(initializeApp({credential:applicationDefault(),projectId:project}));
  console.log(JSON.stringify(await list(db,FieldPath.documentId(),after),null,2));
}
module.exports={validate,projectPage,list,PAGE};
if(require.main===module)main().catch(()=>{console.error('Queue read failed. Check explicit target, local credentials and IAM permissions. No data changed.');process.exitCode=1;});
