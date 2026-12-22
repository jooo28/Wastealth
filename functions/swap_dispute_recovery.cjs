'use strict';
// Trusted staging-only recovery for a genuinely unwound partially confirmed swap.
// Never fabricates receipts, refunds, transfer or ownership evidence. The human
// operator must separately verify both actual returns and any cash settlement.
const path=require('node:path');const {randomUUID}=require('node:crypto');
const {parse:parseTarget,guard}=require('./staging_controls.cjs');
const {validUid,decision}=require('./moderation_policy.cjs');
const {configChecks}=require('../release_tools/production_engineering.cjs');
const validId=x=>typeof x==='string'&&/^[A-Za-z0-9_-]{1,100}$/.test(x);
function parse(args){
 const [project,ref,op,reporter,offer,...rest]=args;
 parseTarget([project,ref,'inspect']);if(!validUid(reporter)||!validId(offer))throw Error('Invalid case or swap ID');
 if(op==='inspect'&&!rest.length)return {project,ref,op,reporter,offer};
 if(op==='release-returned'&&rest.length===2&&/^\d+:\d{1,9}$/.test(rest[0])&&rest[1]==='--apply')return {project,ref,op,reporter,offer,expected:rest[0],apply:true};
 throw Error('Explicit inspect or release-returned operation required');
}
function stamp(v){if(!Number.isSafeInteger(v?.seconds)||!Number.isInteger(v?.nanoseconds)||v.nanoseconds<0||v.nanoseconds>=1e9)throw Error('Invalid server revision');return `${v.seconds}:${v.nanoseconds}`;}
function free(channel,record,uid){
 if(record===undefined)return true;
 if(!record||record[channel==='listings'?'sellerId':'ownerId']!==uid)return false;
 if(channel==='listings')return record.status==='inactive'&&typeof record.initialQuantity==='number'&&Number.isFinite(record.initialQuantity)&&record.initialQuantity>0&&record.availableQuantity===record.initialQuantity;
 if(channel==='lending_items')return record.available===false&&record.activeLoanId==='';
 if(channel==='campus_posts')return ['giveaway','kit'].includes(record.kind)&&record.status==='cancelled';
 return false;
}
function evidence(raw){
 const d=JSON.parse(raw);
 if(!d||Object.keys(d).length!==3||d.bothItemsReturned!==true||d.cashSettledOrNone!==true||typeof d.note!=='string')throw Error('Both physical returns and cash settlement must be reviewed');
 return decision('reviewing','resolved',d.note).note;
}
async function readPlan(db,get,p){
 const offerRef=db.doc(`swap_offers/${p.offer}`),caseRef=db.doc(`moderation_cases/${p.reporter}/moderation_case_entries/swap_${p.offer}`);
 const o=(await get(offerRef)).data(),c=(await get(caseRef)).data();
 if(!o||!c||c.kind!=='swap'||c.targetId!==p.offer||c.category!=='dispute'||!['pending','reviewing'].includes(c.status)||!validUid(o.ownerId)||!validUid(o.proposerId)||o.ownerId===o.proposerId||![o.ownerId,o.proposerId].includes(p.reporter))throw Error('Pending participant dispute required');
 if(o.status!=='accepted'||typeof o.ownerConfirmed!=='boolean'||typeof o.proposerConfirmed!=='boolean'||o.ownerConfirmed===o.proposerConfirmed||!validId(o.ownerItem)||!validId(o.proposerItem)||o.ownerItem===o.proposerItem||!Number.isInteger(o.revision)||!Number.isInteger(o.cash)||o.cash<0||o.cash>1000000||!(o.cash===0?o.payer==='none':['owner','proposer'].includes(o.payer)))throw Error('Only one-confirmation, accepted swap recovery is supported');
 const expected=stamp(o.updatedAt),items=[];
 for(const [id,uid] of [[o.ownerItem,o.ownerId],[o.proposerItem,o.proposerId]]){
  const itemRef=db.doc(`swap_items/${id}`),item=(await get(itemRef)).data();
  if(!item||item.ownerId!==uid||item.status!=='reserved'||item.swapId!==p.offer)throw Error('Reservation changed');
  for(const ch of ['listings','lending_items','campus_posts']){
   if(!free(ch,(await get(db.doc(`${ch}/${id}`))).data(),uid))throw Error('Conflicting registered inventory must be resolved separately');
  }
  items.push(itemRef);
 }
 // Verify actual recorded receipt presence, not the secret code contents.
 for(const [role,uid,confirmed] of [['owner',o.ownerId,o.ownerConfirmed],['proposer',o.proposerId,o.proposerConfirmed]]){
  const receipt=(await get(db.doc(`swap_offers/${p.offer}/receipts/${role}`))).data();
  if(confirmed?receipt?.receiverId!==uid:receipt!==undefined)throw Error('Receipt evidence inconsistent');
 }
 return {o,c,offerRef,caseRef,items,expected};
}
async function execute(db,p,{note,serverTimestamp,uuid=randomUUID}){
 if(p.op==='inspect'){
  const r=await db.runTransaction(tx=>readPlan(db,ref=>tx.get(ref),p));
  return {eligibleForReviewedRecovery:true,offer:p.offer,expected:r.expected,oneReceipt:true,cash:r.o.cash,caseStatus:r.c.status,mutated:false};
 }
 if(p.op!=='release-returned'||!p.apply||typeof note!=='string')throw Error('Review authorization required');
 const audit=db.doc(`moderation_audit/${uuid()}`);
 return db.runTransaction(async tx=>{
  const r=await readPlan(db,ref=>tx.get(ref),p);
  if(r.expected!==p.expected)throw Error('Swap changed; inspect again');
  const next=decision(r.c.status,'resolved',note);
  for(const item of r.items)tx.update(item,{status:'open',swapId:'',updatedAt:serverTimestamp()});
  // Preserve original confirmation fields and receipt records. Cancelled swaps
  // cannot be completed or count as a successful trust transaction.
  tx.update(r.offerRef,{status:'cancelled',updatedAt:serverTimestamp()});
  tx.update(r.caseRef,{status:'resolved',reviewedAt:serverTimestamp()});
  tx.create(audit,{reporterId:p.reporter,caseId:`swap_${p.offer}`,previousStatus:r.c.status,nextStatus:'resolved',note:next.note,operatorSource:'swap-recovery-cli',operatorSessionId:uuid(),action:'swap_returned_recovery',expectedSwapVersion:r.expected,createdAt:serverTimestamp()});
  return {cancelled:true,releasedItems:2,caseResolved:true,receiptsPreserved:true,refundPerformed:false};
 });
}
async function main(){
 const p=parse(process.argv.slice(2));guard(p,process.env);
 const c=configChecks(path.resolve(__dirname,'..'),{target:'staging',project:p.project,ref:p.ref});if(c.failures.length)throw Error('Staging configuration preflight failed');
 let note;if(p.apply){if(process.stdin.isTTY)throw Error('Supply reviewed evidence through private stdin');let raw='';for await(const b of process.stdin){raw+=b;if(Buffer.byteLength(raw)>8192)throw Error('Evidence too large');}note=evidence(raw);raw='';}
 const {initializeApp,applicationDefault,deleteApp}=require('firebase-admin/app');const {getFirestore,FieldValue}=require('firebase-admin/firestore');
 const app=initializeApp({credential:applicationDefault(),projectId:p.project});try{console.log(JSON.stringify(await execute(getFirestore(app),p,{note,serverTimestamp:()=>FieldValue.serverTimestamp()}),null,2));}finally{await deleteApp(app);}
}
module.exports={parse,stamp,free,evidence,readPlan,execute};
if(require.main===module)main().catch(()=>{console.error('Swap recovery not confirmed. Inspect current case, reservation and inventory before retrying.');process.exitCode=1;});
