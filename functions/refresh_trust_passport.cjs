'use strict';
// Trusted local operator only. No secrets in app or this file. Dry run by default.
const {ms,validUid,sources,eligible,reviewPath,summarize}=require('./trust_calculator.cjs');
const argv=process.argv.slice(2);const get=k=>{const i=argv.indexOf(k);return i<0?null:argv[i+1];};
const apply=argv.includes('--apply'),project=get('--project'),since=Date.parse(get('--since')||''),uid=get('--uid');
const batch=argv.includes('--batch'),max=Number(get('--limit')||'2');
const allowed=['--project','--since','--uid','--batch','--limit','--apply','--confirm-project'];
function validate(){
 for(let i=0;i<argv.length;i++){if(!allowed.includes(argv[i]))throw Error('Unknown argument');if(!['--batch','--apply'].includes(argv[i])){if(!argv[i+1]||argv[i+1].startsWith('--'))throw Error('Missing argument value');i++;}}
 if(!/^[a-z][a-z0-9-]{4,62}$/.test(project||'')||!Number.isFinite(since)||since>Date.now()||!/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d+)?Z$/.test(get('--since')||''))throw Error('Explicit project and UTC cutover required');
 if(Boolean(uid)===batch||(uid&&!validUid(uid))||!Number.isInteger(max)||max<1||max>5)throw Error('Choose --uid UID or --batch [--limit 1..5]');
 if(apply&&get('--confirm-project')!==project)throw Error('Apply requires matching --confirm-project');
 if(process.env.FIRESTORE_EMULATOR_HOST&&!project.startsWith('demo-'))throw Error('Emulator requires demo project');
 if(!process.env.FIRESTORE_EMULATOR_HOST&&project.startsWith('demo-'))throw Error('Demo project requires emulator');
}
async function main(){
 validate();
 const {initializeApp,applicationDefault}=require('firebase-admin/app');
 const {getFirestore,FieldValue,Timestamp,FieldPath}=require('firebase-admin/firestore');
 initializeApp(process.env.FIRESTORE_EMULATOR_HOST?{projectId:project}:{projectId:project,credential:applicationDefault()});
 const db=getFirestore(), stateRef=db.doc('trust_worker/cursor');
 async function refresh(id){
  return db.runTransaction(async tx=>{
   const now=Date.now(),v=(await tx.get(db.doc(`student_verifications/${id}`))).data();
   if(v?.status!=='approved'||!(ms(v.validUntil)>now)||!/^[A-Za-z0-9]{20}$/.test(v.submissionId||''))return 'not_approved';
   const approvedAt=ms(v.reviewedAt);
   if(!Number.isFinite(approvedAt)||approvedAt>now)return 'not_approved';
   // Re-verification starts a new history window rather than attaching another identity's old activity.
   const effectiveSince=Math.max(since,approvedAt);
   const passport=db.doc(`student_trust_passports/${id}`),old=(await tx.get(passport)).data();
   if(old&&ms(old.cutover)!==since)throw Error('Cutover differs from existing passport; operator migration required');
   const queries=Object.entries(sources).flatMap(([source,fields])=>fields.map(field=>({source,q:db.collection(source).where(field,'==',id).limit(81)})));
   const rows=[];let total=0;
   for(const {source,q} of queries){const result=await tx.get(q);total+=result.size;if(total>80||result.size===81)return 'history_limit';for(const doc of result.docs)rows.push({source,id:doc.id,data:doc.data()});}
   const paths=new Set();for(const row of rows){const e=eligible(row,id,effectiveSince,now);if(e){const p=reviewPath(row,id,e.peer);if(p)paths.add(p);}}
   const reviews=new Map();if(paths.size){for(const doc of await tx.getAll(...[...paths].map(p=>db.doc(p))))if(doc.exists)reviews.set(doc.ref.path,doc.data());}
   const result=summarize(id,rows,reviews,effectiveSince,now);
   if(apply)tx.set(passport,{...result,version:1,submissionId:v.submissionId,since:Timestamp.fromMillis(effectiveSince),cutover:Timestamp.fromMillis(since),asOf:FieldValue.serverTimestamp()});
   return 'calculated';
  },{maxAttempts:1});
 }
 if(uid){console.log(`${apply?'APPLY':'DRY RUN'}: ${await refresh(uid)}`);return;}
 // Single operator process at a time. Cursor is advanced only after successful processing.
 const state=(await stateRef.get()).data()||{};
 if(state.since&&ms(state.since)!==since)throw Error('Batch cutover differs; operator migration required');
 let q=db.collection('student_verifications').where('status','==','approved').orderBy(FieldPath.documentId()).limit(max);
 if(state.after)q=q.startAfter(state.after);
 const page=await q.get();const counts={calculated:0,not_approved:0,history_limit:0};
 for(const d of page.docs){const status=await refresh(d.id);counts[status]++;if(apply)await stateRef.set({since:Timestamp.fromMillis(since),after:d.id,updatedAt:FieldValue.serverTimestamp()});}
 if(apply&&page.size<max)await stateRef.set({since:Timestamp.fromMillis(since),after:'',updatedAt:FieldValue.serverTimestamp()});
 console.log(JSON.stringify({mode:apply?'apply':'dry-run',...counts,cycleEnd:page.size<max}));
}
main().catch(e=>{console.error('Trust refresh failed:',e.message);process.exitCode=1;});
