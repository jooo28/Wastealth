'use strict';
// Staging only. The trusted privacy operator must independently stop workers,
// disable/revoke the account and review shared history, proofs and providers.
// This implements bounded private-data erasure and Auth finalization, NOT an
// automatic cross-provider deletion guarantee or production retention policy.
const path=require('node:path');
const {parse:target,guard}=require('./staging_controls.cjs');
const {validUid}=require('./moderation_policy.cjs');
const {stamp}=require('./swap_dispute_recovery.cjs');
const {inspect,MAX_PAGES}=require('./account_lifecycle_preflight.cjs');
const {configChecks}=require('../release_tools/production_engineering.cjs');
const PAGE=25;
const ROOTS=Object.freeze(['users','public_profiles','student_academic_profiles','student_academic_consent','student_trust_passports']);
const CHILDREN=Object.freeze([['users','cart'],['users','hiddenOrders'],['student_blocks','peers'],['smart_wishlists','campus_needs'],['smart_wishlists','need_receipts'],['smart_alerts','events'],['pin_attempts','stages']]);
const SCOPED=Object.freeze([['favorites','userId'],['notifications','userId']]);
function parse(args){
 const [project,ref,op,uid,...tail]=args;target([project,ref,'inspect']);
 if(!validUid(uid))throw Error('Invalid account');
 if(op==='inspect'&&!tail.length)return {project,ref,op,uid};
 if(['erase-page','finalize-auth'].includes(op)&&tail.length===2&&/^\d+:\d{1,9}$/.test(tail[0])&&tail[1]==='--apply')return {project,ref,op,uid,expected:tail[0],apply:true};
 throw Error('Explicit inspect or apply with reviewed request revision required');
}
function evidence(raw,op){
 const d=JSON.parse(raw),keys=['accountIdentityConfirmed','workersPaused','otherOperatorsExcluded','retentionReviewed'];
 if(op==='finalize-auth')keys.push('sharedHistoryReviewed','proofsAndRegistryReviewed','externalProvidersReviewed','backupsAndRetentionReviewed');
 if(!d||Object.keys(d).length!==keys.length||!keys.every(k=>d[k]===true))throw Error('Required independent review missing');
 return true;
}
async function eligible(db,uid,docId,expected){
 const req=(await db.doc(`account_deletion_requests/${uid}`).get()).data();
 const review=(await db.doc(`account_removal_reviews/${uid}`).get()).data();
 const role=(await db.doc(`operator_roles/${uid}`).get()).data();
 if(req?.status!=='pending'||review?.status!=='manual_followup_required'||!validUid(review.operatorUid)||review.operatorUid===uid||role?.enabled===true)throw Error('Pending request and independent privacy review required; operator account excluded');
 const rev=stamp(req.requestedAt);
 if(stamp(review.requestTimestamp)!==rev)throw Error('Privacy review does not match current request');
 if(expected!==undefined&&rev!==expected)throw Error('Request changed');
 const state=await inspect(db,docId,uid,{maxPages:MAX_PAGES});
 if(!state.requestPending||state.partial||state.activeOrUnknown||state.possibleInventoryConflicts.length)throw Error('Incomplete or active transaction inventory');
 return rev;
}
async function account(auth,uid){try{return await auth.getUser(uid);}catch(e){if(e?.code==='auth/user-not-found')return null;throw e;}}
function quiescent(u,uid,now){
 const revoked=Date.parse(u?.tokensValidAfterTime||'');
 if(u?.uid!==uid||u.disabled!==true||!Number.isFinite(revoked)||revoked>now-2*3600000)throw Error('Disable and revoke account, then verify expired sessions before erasure');
}
async function page(db,uid,docId){
 // Delete known, account-local leaves first; no recursive deletion or collection
 // scans. One bounded page per invocation. The operator must repeat until empty.
 for(const [root,child] of CHILDREN){
  const snap=await db.collection(`${root}/${uid}/${child}`).orderBy(docId).limit(PAGE).get();
  if(snap.docs.length)return {kind:`${root}/${child}`,docs:snap.docs};
 }
 for(const [root,field] of SCOPED){
  const snap=await db.collection(root).where(field,'==',uid).orderBy(docId).limit(PAGE).get();
  if(snap.docs.some(x=>x.data()[field]!==uid))throw Error('Unexpected account in query');
  if(snap.docs.length)return {kind:root,docs:snap.docs};
 }
 const roots=[];
 for(const root of ROOTS){const s=await db.doc(`${root}/${uid}`).get();if(s.exists)roots.push(s);}
 return {kind:'private-roots',docs:roots};
}
async function execute(db,auth,p,{documentId,serverTimestamp,now=Date.now,reviewed=false}){
 const rev=await eligible(db,p.uid,documentId,p.expected);
 const jobRef=db.doc(`account_erasure_jobs/${p.uid}`);
 const job=(await jobRef.get()).data();
 const u=await account(auth,p.uid);
 const next=await page(db,p.uid,documentId);
 if(p.op==='inspect')return {expected:rev,accountExists:!!u,disabled:u?.disabled===true,nextPrivatePage:next.kind,records:next.docs.length,jobStatus:job?.status??null,authDeleted:false};
 if(!p.apply||!reviewed)throw Error('Explicit independent review required');
 if(p.op==='erase-page'){
  quiescent(u,p.uid,now());
  if(job)throw Error('Auth finalization already started; inspect');
  if(next.docs.length>PAGE)throw Error('Unexpected page size');
  if(next.docs.length){
   const batch=db.batch();for(const s of next.docs)batch.delete(s.ref,{lastUpdateTime:s.updateTime});await batch.commit();
  }
  return {privateRecordsDeleted:next.docs.length,scope:next.kind,authDeleted:false,repeatUntilEmpty:true};
 }
 if(p.op!=='finalize-auth'||next.docs.length)throw Error('Private records remain');
 // Verification, proof and student-ID registry need separate approved handling.
 // Do not silently delete those records or shared transaction history here.
 if((await db.doc(`student_verifications/${p.uid}`).get()).exists)throw Error('Student verification retention/erasure not reconciled');
 if(job&&(job.requestVersion!==rev||!['finalizing','auth_deleted'].includes(job.status)))throw Error('Unexpected existing job');
 if(job?.status==='auth_deleted'){
  if(u)throw Error('Account exists after finalization; investigate');
  return {authDeleted:true,alreadyConfirmed:true,fullDataErasureConfirmed:false};
 }
 if(!job){
  quiescent(u,p.uid,now());
  await jobRef.create({requestVersion:rev,status:'finalizing',startedAt:serverTimestamp()});
 }else if(u){quiescent(u,p.uid,now());}
 // If the previous call crashed after deleteUser, a durable finalizing job lets
 // an operator recheck absence and complete without inventing success.
 if(u){try{await auth.deleteUser(p.uid);}catch(e){if(e?.code!=='auth/user-not-found')throw e;}}
 if(await account(auth,p.uid))throw Error('Auth deletion not confirmed');
 await jobRef.update({status:'auth_deleted',completedAt:serverTimestamp()});
 return {authDeleted:true,fullDataErasureConfirmed:false};
}
async function main(){
 const p=parse(process.argv.slice(2));guard(p,process.env);
 if(configChecks(path.resolve(__dirname,'..'),{target:'staging',project:p.project,ref:p.ref}).failures.length)throw Error('Staging preflight failed');
 let reviewed=false;if(p.apply){if(process.stdin.isTTY)throw Error('Private stdin required');let raw='';for await(const b of process.stdin){raw+=b;if(Buffer.byteLength(raw)>8192)throw Error('Review input too large');}reviewed=evidence(raw,p.op);}
 const {initializeApp,applicationDefault,deleteApp}=require('firebase-admin/app');const {getFirestore,FieldPath,FieldValue}=require('firebase-admin/firestore');const {getAuth}=require('firebase-admin/auth');
 const app=initializeApp({credential:applicationDefault(),projectId:p.project});try{console.log(JSON.stringify(await execute(getFirestore(app),getAuth(app),p,{documentId:FieldPath.documentId(),serverTimestamp:()=>FieldValue.serverTimestamp(),reviewed}),null,2));}finally{await deleteApp(app);}
}
module.exports={parse,evidence,quiescent,execute,PAGE,ROOTS,CHILDREN,SCOPED};
if(require.main===module)main().catch(()=>{console.error('Erasure not confirmed. Inspect request, account, privacy review and external retention state; do not retry blindly.');process.exitCode=1;});
