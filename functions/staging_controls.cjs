'use strict';
// Explicit staging-only, trusted IAM operator. Default operations are read-only.
// This is not a new public admin endpoint, and never grants IAM privileges.
const path=require('node:path');
const {randomUUID}=require('node:crypto');
const {validUid}=require('./moderation_policy.cjs');
const {configChecks}=require('../release_tools/production_engineering.cjs');
const MARKERS=Object.freeze(['chat_quota_v1','publication_quota_v1','interaction_quota_v1','delegated_ops_v1','order_quota_v1']);
const ROLES=Object.freeze(['moderator','privacy_reviewer','dispute_reviewer']);
const LIVE=new Set(['waste2wealth-bc2b1','peeltexer']);
function state(v){if(v!=='on'&&v!=='off')throw Error('Use on or off');return v==='on';}
function revision(v){if(typeof v!=='string'||!/^(0|[1-9][0-9]{0,8})$/.test(v))throw Error('Invalid expected revision');return Number(v);}
function parse(args){
 const [project,ref,op,...a]=args;
 if(!/^[a-z][a-z0-9-]{4,29}$/.test(project||'')||LIVE.has(project)||project.startsWith('demo-')||!/^[a-z0-9]{20}$/.test(ref||'')||ref==='wvixfmdkghmkvupmxmvq')throw Error('Use an isolated staging Firebase project and Supabase ref');
 const base={project,ref,op};
 if(op==='inspect'&&a.length===0)return base;
 if(op==='role-inspect'&&a.length===1&&validUid(a[0]))return {...base,uid:a[0]};
 if(op==='role-grant'&&a.length===5&&validUid(a[0])&&ROLES.includes(a[1])&&/^[1-9][0-9]{0,2}$/.test(a[2])&&Number(a[2])<=168&&a[4]==='--apply')return {...base,uid:a[0],role:a[1],hours:Number(a[2]),expectedRevision:revision(a[3]),apply:true};
 if(op==='role-revoke'&&a.length===3&&validUid(a[0])&&a[2]==='--apply')return {...base,uid:a[0],expectedRevision:revision(a[1]),apply:true};
 if(op==='marker'&&a.length===4&&MARKERS.includes(a[0])&&a[3]==='--apply')return {...base,marker:a[0],expected:state(a[1]),enabled:state(a[2]),apply:true};
 if(op==='ui-flags'&&a.length===4&&a[3]==='--apply')return {...base,haptics:state(a[0]),swipe:state(a[1]),expectedRevision:revision(a[2]),apply:true};
 throw Error('Unknown operation or missing --apply; see PHASE1_CLOSEOUT.md');
}
function guard(p,env){
 if(['FIRESTORE_EMULATOR_HOST','FIREBASE_AUTH_EMULATOR_HOST','FIREBASE_STORAGE_EMULATOR_HOST','GCLOUD_PROJECT','GOOGLE_CLOUD_PROJECT','FIREBASE_CONFIG','FIREBASE_TOKEN'].some(k=>env[k]))throw Error('Use a clean staging shell with reviewed application-default credentials');
 if(p.apply&&env.CONFIRM_STAGING_PROJECT!==p.project)throw Error('Explicit matching staging project confirmation required');
 if(p.op==='marker'&&p.enabled&&env.CONFIRM_STAGING_CLIENT_COMPATIBILITY!==p.project)throw Error('Confirm the staged rules and matching client build first');
}
function oldRevision(data){
 const r=data?.revision??0;
 if(!Number.isSafeInteger(r)||r<0||r>=999999999)throw Error('Unexpected record revision');return r;
}
function roleProjection(snapshot){
 if(!snapshot.exists)return {exists:false,revision:0};
 const d=snapshot.data();if(!ROLES.includes(d.role)||typeof d.enabled!=='boolean'||typeof d.expiresAt?.toMillis!=='function')throw Error('Unrecognized role record');
 const expiry=d.expiresAt.toMillis();if(!Number.isFinite(expiry))throw Error('Invalid role expiry');
 return {exists:true,role:d.role,enabled:d.enabled,expiresAt:new Date(expiry).toISOString(),revision:oldRevision(d)};
}
function flagProjection(snapshot){
 if(!snapshot.exists)return {exists:false,workspaceHaptics:true,notificationSwipe:true,revision:0};
 const d=snapshot.data();if(d.version!==1||typeof d.workspaceHaptics!=='boolean'||typeof d.notificationSwipe!=='boolean'||Object.keys(d).some(k=>!['version','workspaceHaptics','notificationSwipe'].includes(k)))throw Error('Unknown cosmetic flags schema');
 return {exists:true,workspaceHaptics:d.workspaceHaptics,notificationSwipe:d.notificationSwipe};
}
// Keep cosmetic document exact (the client allowlist rejects extra keys).
// Revision is stored separately and both records are updated atomically.
async function execute(db,auth,p,{serverTimestamp,timestampFromMillis,now=Date.now,uuid=randomUUID}){
 if(p.op==='inspect'){
  const controls={};for(const marker of MARKERS)controls[marker]=(await db.doc(`runtime_controls/${marker}`).get()).exists;
  const flags=flagProjection(await db.doc('runtime_ui_flags/current').get());
  const meta=(await db.doc('runtime_controls/ui_flags_revision_v1').get()).data();
  return {controls,flags:{...flags,revision:oldRevision(meta)}};
 }
 if(p.op==='role-inspect')return {uid:p.uid,...roleProjection(await db.doc(`operator_roles/${p.uid}`).get())};
 if(!p.apply)throw Error('Write not authorized');
 if(p.op==='role-grant'){
  const user=await auth.getUser(p.uid);
  if(user.uid!==p.uid||user.disabled||!user.emailVerified)throw Error('Role recipient must be an active, email-verified staging account');
 }
 const audit=db.doc(`staging_control_audit/${uuid()}`);
 return db.runTransaction(async tx=>{
  if(p.op==='role-grant'||p.op==='role-revoke'){
   const ref=db.doc(`operator_roles/${p.uid}`),old=roleProjection(await tx.get(ref));
   if(old.revision!==p.expectedRevision)throw Error('Role changed; inspect again');
   if(p.op==='role-revoke'&&!old.exists)throw Error('No role to revoke');
   const next=p.op==='role-grant'?{role:p.role,enabled:true,expiresAt:timestampFromMillis(now()+p.hours*3600000)}:{role:old.role,enabled:false,expiresAt:timestampFromMillis(now())};
   const nextRevision=old.revision+1;
   tx.set(ref,{...next,revision:nextRevision,updatedAt:serverTimestamp()});
   tx.create(audit,{action:p.op,subjectUid:p.uid,previousRevision:old.revision,nextRevision,previousRole:old.role??null,nextRole:next.role,enabled:next.enabled,createdAt:serverTimestamp()});
   return {uid:p.uid,role:next.role,enabled:next.enabled,revision:nextRevision};
  }
  if(p.op==='marker'){
   const ref=db.doc(`runtime_controls/${p.marker}`),old=await tx.get(ref);
   if(old.exists!==p.expected)throw Error('Marker changed; inspect again');
   if(old.exists===p.enabled)return {marker:p.marker,enabled:p.enabled,changed:false};
   if(p.enabled)tx.create(ref,{version:1,updatedAt:serverTimestamp()});else tx.delete(ref);
   tx.create(audit,{action:'marker',marker:p.marker,previous:old.exists,enabled:p.enabled,createdAt:serverTimestamp()});
   return {marker:p.marker,enabled:p.enabled,changed:true};
  }
  if(p.op==='ui-flags'){
   const ref=db.doc('runtime_ui_flags/current'),metaRef=db.doc('runtime_controls/ui_flags_revision_v1');
   const old=flagProjection(await tx.get(ref));const rev=oldRevision((await tx.get(metaRef)).data());
   if(rev!==p.expectedRevision)throw Error('Flags changed; inspect again');
   tx.set(ref,{version:1,workspaceHaptics:p.haptics,notificationSwipe:p.swipe});
   tx.set(metaRef,{revision:rev+1,updatedAt:serverTimestamp()});
   tx.create(audit,{action:'ui-flags',previousRevision:rev,nextRevision:rev+1,previousHaptics:old.workspaceHaptics,previousSwipe:old.notificationSwipe,haptics:p.haptics,swipe:p.swipe,createdAt:serverTimestamp()});
   return {revision:rev+1,workspaceHaptics:p.haptics,notificationSwipe:p.swipe};
  }
  throw Error('Unknown operation');
 });
}
async function main(){
 const p=parse(process.argv.slice(2));guard(p,process.env);
 const c=configChecks(path.resolve(__dirname,'..'),{target:'staging',project:p.project,ref:p.ref});
 if(c.failures.length)throw Error('Staging configuration preflight failed');
 const {initializeApp,applicationDefault,deleteApp}=require('firebase-admin/app');
 const {getFirestore,FieldValue,Timestamp}=require('firebase-admin/firestore');const {getAuth}=require('firebase-admin/auth');
 const app=initializeApp({credential:applicationDefault(),projectId:p.project});
 try{console.log(JSON.stringify(await execute(getFirestore(app),getAuth(app),p,{serverTimestamp:()=>FieldValue.serverTimestamp(),timestampFromMillis:ms=>Timestamp.fromMillis(ms)}),null,2));}
 finally{await deleteApp(app);}
}
module.exports={parse,guard,roleProjection,flagProjection,execute,MARKERS,ROLES};
if(require.main===module)main().catch(()=>{console.error('Staging operation not confirmed. Check target, role, expected state and operator permissions; inspect before retrying.');process.exitCode=1;});
