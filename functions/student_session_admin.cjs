'use strict';
// Explicit single-account incident response. Never call from Flutter or expose over HTTP.
const {requireProject}=require('./operator_session.cjs');
const {operatorContext}=require('./operator_audit.cjs');
const {validUid}=require('./moderation_policy.cjs');
function validateCommand(args,env){
 const [action,uid,confirmation]=args,project=env.WASTEALTH_FIREBASE_PROJECT;
 requireProject(project,env.CONFIRM_SESSION_PROJECT,env);
 if(!validUid(uid)||!['inspect','revoke'].includes(action)||(action==='inspect'&&args.length!==2)||(action==='revoke'&&(args.length!==3||confirmation!==`--confirm=${uid}`)))throw Error('Use inspect UID or revoke UID --confirm=UID; explicit target required.');
 return {action,uid,project};
}
function accountStatus(user){return {uid:user.uid,disabled:user.disabled===true,tokensValidAfterTime:user.tokensValidAfterTime||null};}
async function run({action,uid},auth,db,serverTimestamp,operator=operatorContext('session-cli')){
 if(!['inspect','revoke'].includes(action)||!validUid(uid))throw Error('Invalid account command');
 const before=await auth.getUser(uid);if(before.uid!==uid)throw Error('Account mismatch');
 if(action==='inspect')return {action,...accountStatus(before)};
 // Auth and Firestore cannot be committed atomically. First persist a private intent.
 // If outcome is uncertain leave pending; never auto-retry the revoke.
 const audit=db.collection('student_session_audit').doc();
 await audit.create({version:1,action:'revoke-refresh-tokens',uid,...operator,status:'pending',createdAt:serverTimestamp()});
 try{
  await auth.revokeRefreshTokens(uid);
  const after=await auth.getUser(uid);if(after.uid!==uid)throw Error('Account mismatch');
  await audit.update({status:'completed',completedAt:serverTimestamp()});
  return {action,...accountStatus(after),auditId:audit.id,notice:'Existing ID tokens may remain valid until expiry. This does not revoke student approval or disable the account.'};
 }catch{throw Error(`Revocation outcome uncertain. Inspect account and private audit ${audit.id} before any retry.`);}
}
async function main(){
 const command=validateCommand(process.argv.slice(2),process.env);
 const {initializeApp,applicationDefault}=require('firebase-admin/app');
 const {getFirestore,FieldValue}=require('firebase-admin/firestore');
 const {getAuth}=require('firebase-admin/auth');
 const app=initializeApp({credential:applicationDefault(),projectId:command.project});
 const result=await run(command,getAuth(app),getFirestore(app),()=>FieldValue.serverTimestamp());
 console.log(JSON.stringify(result,null,2));
}
module.exports={validateCommand,accountStatus,run};
if(require.main===module)main().catch(e=>{console.error(e.code?'Account operation failed. Check permissions and target.':e.message);process.exitCode=1;});
