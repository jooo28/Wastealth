'use strict';
// Read-only trusted operator preflight. No data erasure, account suspension,
// inventory migration, registry release or eligibility approval is performed.
const {requireProject}=require('./operator_session.cjs');
const {validUid}=require('./moderation_policy.cjs');
const PAGE=30;
const MAX_PAGES=20;
const SOURCES=Object.freeze([
 ['listings','sellerId',['active','sold_out']],
 ['lending_items','ownerId',[]],
 ['lending_wanted','ownerId',[]],
 ['swap_items','ownerId',['open','reserved']],
 ['campus_posts','ownerId',['open','reserved','handed']],
 ['campus_posts','selectedUid',['reserved','handed']],
 ['orders','buyerId',['pending','accepted']],
 ['orders','sellerId',['pending','accepted']],
 ['lending_loans','lenderId',['pending','accepted','handover','borrowed','returning']],
 ['lending_loans','borrowerId',['pending','accepted','handover','borrowed','returning']],
 ['swap_offers','ownerId',['pending','accepted']],
 ['swap_offers','proposerId',['pending','accepted']],
 ['campus_sos','ownerId',['open','selected']],
 ['campus_sos','selectedUid',['selected']],
]);
const inventory=new Set(['listings','lending_items','swap_items','campus_posts']);
function validate(args,env){
 requireProject(env.WASTEALTH_FIREBASE_PROJECT,env.CONFIRM_REMOVAL_PROJECT,env);
 if(args.length!==2||args[0]!=='inspect'||!validUid(args[1]))throw Error('Use inspect UID, with explicit matching project confirmation.');
 return {project:env.WASTEALTH_FIREBASE_PROJECT,uid:args[1]};
}
function classify(collection,data,states){
 if(!data||typeof data!=='object')return 'unknown';
 if(collection==='lending_wanted')return typeof data.open==='boolean'?(data.open?'active':'inactive'):'unknown';
 if(collection==='lending_items'){
  if(typeof data.available!=='boolean'||typeof data.activeLoanId!=='string')return 'unknown';
  return data.available||data.activeLoanId!==''?'active':'inactive';
 }
 if(typeof data.status!=='string')return 'unknown';
 if(states.includes(data.status))return 'active';
 const terminal={listings:['inactive'],swap_items:['withdrawn','swapped'],campus_posts:['completed','cancelled'],orders:['completed','cancelled','rejected'],lending_loans:['returned','rejected','cancelled'],swap_offers:['completed','cancelled','rejected'],campus_sos:['resolved','cancelled','expired']};
 return terminal[collection]?.includes(data.status)?'inactive':'unknown';
}
async function inspect(db,documentId,uid,{maxPages=1}={}){
 if(!Number.isInteger(maxPages)||maxPages<1||maxPages>MAX_PAGES)throw Error('Invalid bounded scan budget');
 if(!validUid(uid))throw Error('Invalid UID');
 const request=await db.collection('account_deletion_requests').doc(uid).get();
 const verification=await db.collection('student_verifications').doc(uid).get();
 const lock=await db.collection('lending_borrower_locks').doc(uid).get();
 const rows=[],groups=new Map();
 for(const [collection,field,states] of SOURCES){
  const row={collection,role:field,inspected:0,truncated:false,active:0,inactive:0,unknown:0};
  let cursor;
  const seen=new Set();
  for(let i=0;i<maxPages;i++){
   let q=db.collection(collection).where(field,'==',uid).orderBy(documentId);
   if(cursor!==undefined)q=q.startAfter(cursor);
   const snap=await q.limit(PAGE+1).get();
   if(snap.docs.length>PAGE+1)throw Error('Unexpected query result');
   for(const doc of snap.docs.slice(0,PAGE)){
    const d=doc.data();if(d[field]!==uid||typeof doc.id!=='string'||!doc.id||seen.has(doc.id))throw Error('Unexpected account or cursor in result');
    seen.add(doc.id);cursor=doc.id;row.inspected++;
    const state=classify(collection,d,states);row[state]++;
    if(inventory.has(collection)&&field!=='selectedUid'){
     const g=groups.get(doc.id)||[];g.push({collection,state});groups.set(doc.id,g);
    }
   }
   row.truncated=snap.docs.length>PAGE;
   if(!row.truncated)break;
  }
  rows.push(row);
 }
 const collisions=[];
 for(const [id,records] of groups){if(records.length>1&&records.filter(x=>x.state!=='inactive').length>1)collisions.push({id,records});}
 return {uid,requestPending:request.exists&&request.data()?.status==='pending',verificationRecordPresent:verification.exists,
  scopedQueries:rows,possibleInventoryConflicts:collisions,partial:rows.some(r=>r.truncated),
  borrowerLockPresent:lock.exists,
  activeOrUnknown:lock.exists||rows.some(r=>r.active||r.unknown),
  deletionAuthorized:false,deletionPerformed:false,inventoryChanged:false,
  note:'Bounded inspection only; not a complete data inventory or proof of deletion eligibility. Cross-owner legacy IDs, chats, claims, reports, reviews, storage, Auth and backups require separate review.'};
}
async function main(){
 const {project,uid}=validate(process.argv.slice(2),process.env);
 const {initializeApp,applicationDefault}=require('firebase-admin/app');
 const {getFirestore,FieldPath}=require('firebase-admin/firestore');
 const db=getFirestore(initializeApp({credential:applicationDefault(),projectId:project}));
 console.log(JSON.stringify(await inspect(db,FieldPath.documentId(),uid),null,2));
}
module.exports={validate,classify,inspect,SOURCES,PAGE,MAX_PAGES};
if(require.main===module)main().catch(()=>{console.error('Preflight not confirmed. Check project, account and IAM. No records changed.');process.exitCode=1;});
