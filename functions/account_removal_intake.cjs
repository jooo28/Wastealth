'use strict';
// Read-only, single-account operator intake. No account or record is deleted.
const {requireProject}=require('./operator_session.cjs');
const {validUid}=require('./moderation_policy.cjs');
function validate(args,env){
  requireProject(env.WASTEALTH_FIREBASE_PROJECT,env.CONFIRM_REMOVAL_PROJECT,env);
  if(args.length!==2||args[0]!=='inspect'||!validUid(args[1]))throw Error('Use inspect UID, with explicit project confirmation.');
  return {uid:args[1],project:env.WASTEALTH_FIREBASE_PROJECT};
}
function summarize(uid,data){
 if(!validUid(uid))throw Error('Invalid UID');
 if(!data)return {uid,status:'not-found',deletionPerformed:false};
 if(data.status!=='pending'||typeof data.requestedAt?.toDate!=='function')throw Error('Unexpected request record; manual review required.');
 const date=data.requestedAt.toDate();if(!(date instanceof Date)||!Number.isFinite(date.getTime()))throw Error('Invalid request timestamp');
 return {uid,status:'pending',requestedAt:date.toISOString(),deletionPerformed:false};
}
async function main(){
 const {uid,project}=validate(process.argv.slice(2),process.env);
 const {initializeApp,applicationDefault}=require('firebase-admin/app');
 const {getFirestore}=require('firebase-admin/firestore');
 const db=getFirestore(initializeApp({credential:applicationDefault(),projectId:project}));
 console.log(JSON.stringify(summarize(uid,(await db.collection('account_deletion_requests').doc(uid).get()).data()),null,2));
}
module.exports={validate,summarize};
if(require.main===module)main().catch(e=>{console.error(e.code?'Request inspection failed. Check project and IAM permissions.':e.message);process.exitCode=1;});
