'use strict';
// Delegated client, not Admin SDK. Rules are the authority. Staging only.
const {validUid,validCase,decision}=require('./moderation_policy.cjs');
const {summarize}=require('./account_removal_intake.cjs');
const {configChecks}=require('../release_tools/production_engineering.cjs');
const path=require('node:path');
function parse(args){
 const [project,ref,op,...rest]=args;
 if(!/^[a-z][a-z0-9-]{4,29}$/.test(project||'')||['waste2wealth-bc2b1','peeltexer'].includes(project)||project.startsWith('demo-')||!/^[a-z0-9]{20}$/.test(ref||'')||ref==='wvixfmdkghmkvupmxmvq')throw Error('Separate staging project and Supabase ref required');
 const [uid,id,expected,next]=rest;
 if(op==='removal-list' && (rest.length===0||(rest.length===1&&validUid(uid))))return {project,ref,op,uid};
 if(['removal-inspect','removal-review'].includes(op)&&rest.length===1&&validUid(uid))return {project,ref,op,uid};
 if(['case-list','dispute-list'].includes(op)&&(rest.length===1||rest.length===2)&&validUid(uid)&&(id===undefined||validCase(id)))return {project,ref,op,uid,id};
 if(op==='case-inspect'&&rest.length===2&&validUid(uid)&&validCase(id))return {project,ref,op,uid,id};
 if(op==='case-review'&&rest.length===4&&validUid(uid)&&validCase(id)){decision(expected,next,'validate transition');return {project,ref,op,uid,id,expected,next};}
 throw Error('Invalid delegated operator operation or target');
}
function input(raw,op){
 const d=JSON.parse(raw);const allowed=op==='case-review'?['email','password','note']:['email','password'];
 if(!d||typeof d!=='object'||Object.keys(d).length!==allowed.length||Object.keys(d).some(k=>!allowed.includes(k))||typeof d.email!=='string'||!/^\S+@\S+\.\S+$/.test(d.email)||d.email.length>254||typeof d.password!=='string'||!d.password.length||d.password.length>4096|| (op==='case-review'&&(typeof d.note!=='string'||d.note.trim().length<10||d.note.trim().length>1000)))throw Error('Invalid credentials or note input');
 return d;
}
function moderationProjection(doc,detail=false){const d=doc.data();if(!d||!validCase(doc.id)||!['pending','reviewing','resolved','dismissed'].includes(d.status))throw Error('Invalid case record');return {id:doc.id,kind:d.kind,category:d.category,status:d.status,...(detail?{targetId:d.targetId,reason:d.reason}:{})};}
async function execute(db,fs,user,p,note){
 const {doc,collection,getDocFromServer,getDocsFromServer,query,where,orderBy,documentId,limit,startAfter,runTransaction,serverTimestamp}=fs;
 if(p.op==='removal-list'){
  const constraints=[where('status','==','pending'),orderBy(documentId())];if(p.uid)constraints.push(startAfter(p.uid));constraints.push(limit(25));
  const snap=await getDocsFromServer(query(collection(db,'account_deletion_requests'),...constraints));
  return {records:snap.docs.map(x=>summarize(x.id,x.data())),nextAfter:snap.size===25?snap.docs.at(-1).id:null,deletionPerformed:false};
 }
 if(p.op.startsWith('removal-')){
  const req=doc(db,'account_deletion_requests',p.uid),review=doc(db,'account_removal_reviews',p.uid);
  if(p.op==='removal-inspect'){
   const [a,b]=await Promise.all([getDocFromServer(req),getDocFromServer(review)]);
   return {...summarize(p.uid,a.data()),manualFollowupRecorded:b.exists()};
  }
  if(user.uid===p.uid)throw Error('Self review forbidden');
  await runTransaction(db,async tx=>{const a=await tx.get(req),b=await tx.get(review);if(!a.exists()||a.data().status!=='pending'||b.exists())throw Error('Request missing, changed or already reviewed');tx.set(review,{operatorUid:user.uid,status:'manual_followup_required',requestTimestamp:a.data().requestedAt,reviewedAt:serverTimestamp()});});
  return {manualFollowupRecorded:true,deletionPerformed:false};
 }
 const col=collection(db,'moderation_cases',p.uid,'moderation_case_entries');
 if(['case-list','dispute-list'].includes(p.op)){
  const c=[...(p.op==='dispute-list'?[where('category','==','dispute')]:[]),orderBy(documentId())];if(p.id)c.push(startAfter(p.id));c.push(limit(30));const snap=await getDocsFromServer(query(col,...c));return {records:snap.docs.map(x=>moderationProjection(x)),nextAfter:snap.size===30?snap.docs.at(-1).id:null};
 }
 const target=doc(col,p.id);
 if(p.op==='case-inspect')return moderationProjection(await getDocFromServer(target),true);
 if(user.uid===p.uid)throw Error('Self review forbidden');
 const next=decision(p.expected,p.next,note);const audit=doc(target,'operator_decisions',next.status);
 await runTransaction(db,async tx=>{const old=await tx.get(target);if(!old.exists()||old.data().status!==p.expected)throw Error('Case changed');tx.update(target,{status:next.status,reviewedAt:serverTimestamp()});tx.set(audit,{operatorUid:user.uid,previousStatus:p.expected,nextStatus:next.status,note:next.note,createdAt:serverTimestamp()});});
 return {status:next.status,decisionRecorded:true};
}
async function main(){
 const p=parse(process.argv.slice(2));const root=path.resolve(__dirname,'..');
 const env=process.env;if(['FIRESTORE_EMULATOR_HOST','FIREBASE_AUTH_EMULATOR_HOST','GOOGLE_APPLICATION_CREDENTIALS','FIREBASE_CONFIG','GCLOUD_PROJECT','GOOGLE_CLOUD_PROJECT','FIREBASE_TOKEN'].some(k=>env[k]))throw Error('Use a clean staging shell');
 const check=configChecks(root,{target:'staging',project:p.project,ref:p.ref});if(check.failures.length)throw Error('Staging target preflight failed');
 const apiKey=env.WASTEALTH_OPERATOR_WEB_API_KEY;if(!/^AIza[A-Za-z0-9_-]{30,60}$/.test(apiKey||''))throw Error('Staging public Web API key required');
 if(process.stdin.isTTY)throw Error('Use the secure PowerShell launcher, not interactive stdin');
 let raw='';for await(const b of process.stdin){raw+=b;if(Buffer.byteLength(raw)>16384)throw Error('Input too large');}const credentials=input(raw,p.op);raw='';
 const {initializeApp,deleteApp}=require('firebase/app');const authSdk=require('firebase/auth');const fs=require('firebase/firestore');
 const app=initializeApp({apiKey,projectId:p.project,authDomain:`${p.project}.firebaseapp.com`});const auth=authSdk.getAuth(app);
 try{const result=await authSdk.signInWithEmailAndPassword(auth,credentials.email,credentials.password);credentials.password='';const token=await result.user.getIdTokenResult();if(token.claims.aud!==p.project||token.claims.iss!==`https://securetoken.google.com/${p.project}`)throw Error('Token project mismatch');const db=fs.getFirestore(app);console.log(JSON.stringify(await execute(db,fs,result.user,p,credentials.note),null,2));}
 finally{credentials.password='';try{await authSdk.signOut(auth);}finally{await deleteApp(app);}}
}
module.exports={parse,input,moderationProjection,execute};
if(require.main===module)main().catch(()=>{console.error('Delegated operation not confirmed. Verify staging configuration, authentication, role, rules and server status before retrying.');process.exitCode=1;});
