'use strict';
// Staging-only recovery. No money is moved; no receipts or returns are invented.
const path=require('node:path');
const {randomUUID}=require('node:crypto');
const {parse:target,guard}=require('./staging_controls.cjs');
const {validUid,decision}=require('./moderation_policy.cjs');
const {stamp,free}=require('./swap_dispute_recovery.cjs');
const {configChecks}=require('../release_tools/production_engineering.cjs');
const idOk=x=>typeof x==='string'&&/^[A-Za-z0-9_-]{1,100}$/.test(x);
function parse(args){
 const [project,ref,op,kind,reporter,id,...tail]=args;
 target([project,ref,'inspect']);
 if(!['order','campus','loan','sos'].includes(kind)||!validUid(reporter)||!idOk(id))throw Error('Invalid dispute target');
 if(op==='inspect'&&!tail.length)return {project,ref,op,kind,reporter,id};
 if(op==='recover'&&tail.length===2&&/^\d+:\d{1,9}$/.test(tail[0])&&tail[1]==='--apply')return {project,ref,op,kind,reporter,id,expected:tail[0],apply:true};
 throw Error('Inspect first; recovery requires a revision and --apply');
}
function evidence(raw,kind){
 const d=JSON.parse(raw);
 if(kind==='sos'){
  if(!d||Object.keys(d).length!==3||d.helpEnded!==true||d.noOutstandingCommitment!==true)throw Error('Review actual help outcome and outstanding commitments first');
 }else if(!d||Object.keys(d).length!==3||d.goodsReturnedOrNeverTransferred!==true||d.cashSettledOrNone!==true)throw Error('Review actual goods and cash settlement first');
 return decision('reviewing','resolved',d.note).note;
}
function isFree(channel,d,uid){
 if(channel==='swap_items')return d===undefined||!!d&&d.ownerId===uid&&d.status==='withdrawn'&&d.swapId==='';
 return free(channel,d,uid);
}
async function plan(db,tx,p){
 const collections={order:'orders',campus:'campus_posts',loan:'lending_loans',sos:'campus_sos'};
 if(!Object.hasOwn(collections,p.kind)||!validUid(p.reporter)||!idOk(p.id))throw Error('Invalid dispute target');
 const get=async ref=>(await tx.get(ref)).data();
 const caseRef=db.doc(`moderation_cases/${p.reporter}/moderation_case_entries/${p.kind}_${p.id}`);
 const caseData=await get(caseRef);
 if(!caseData||caseData.kind!==p.kind||caseData.targetId!==p.id||caseData.category!=='dispute'||!['pending','reviewing'].includes(caseData.status))throw Error('Open dispute required');
 const source=db.doc(`${collections[p.kind]}/${p.id}`),d=await get(source);
 if(!d)throw Error('Missing transaction');
 const version=stamp(d.updatedAt);
 const mutations=[],deletions=[];
 let quantity=0;
 if(p.kind==='order'){
  if(d.orderId!==p.id||d.status!=='accepted'||!validUid(d.buyerId)||!validUid(d.sellerId)||d.buyerId===d.sellerId||![d.buyerId,d.sellerId].includes(p.reporter)||!idOk(d.listingId)||!Number.isSafeInteger(d.quantityValue)||d.quantityValue<=0)throw Error('Accepted participant order required');
  const listing=db.doc(`listings/${d.listingId}`),l=await get(listing);
  if(!l||l.sellerId!==d.sellerId||!['active','sold_out'].includes(l.status)||!Number.isSafeInteger(l.initialQuantity)||!Number.isSafeInteger(l.availableQuantity)||l.availableQuantity<0||l.initialQuantity<=0||l.availableQuantity+d.quantityValue>l.initialQuantity|| (l.status==='sold_out')!==(l.availableQuantity===0))throw Error('Inventory needs manual reconciliation');
  for(const ch of ['lending_items','swap_items','campus_posts'])if(!isFree(ch,await get(db.doc(`${ch}/${d.listingId}`)),d.sellerId))throw Error('Cross-marketplace stock conflict');
  quantity=d.quantityValue;
  mutations.push([listing,{availableQuantity:l.availableQuantity+quantity,status:'active',lastOrderId:p.id}]);
 }else if(p.kind==='campus'){
  if(!['kit','giveaway'].includes(d.kind)||d.status!=='handed'||!validUid(d.ownerId)||!validUid(d.selectedUid)||d.ownerId===d.selectedUid||![d.ownerId,d.selectedUid].includes(p.reporter))throw Error('Handed kit or giveaway participant required');
  const code=await get(db.doc(`campus_posts/${p.id}/private/handover`));
  if(code?.issuerId!==d.ownerId||await get(db.doc(`campus_posts/${p.id}/private/receipt`))!==undefined)throw Error('Handover or receipt evidence inconsistent');
  for(const ch of ['listings','lending_items','swap_items'])if(!isFree(ch,await get(db.doc(`${ch}/${p.id}`)),d.ownerId))throw Error('Cross-marketplace stock conflict');
 }else if(p.kind==='loan'){
  if(!['handover','borrowed','returning'].includes(d.status)||!validUid(d.lenderId)||!validUid(d.borrowerId)||d.lenderId===d.borrowerId||![d.lenderId,d.borrowerId].includes(p.reporter)||!idOk(d.itemId))throw Error('Participant loan requiring recovery expected');
  const item=db.doc(`lending_items/${d.itemId}`),lock=db.doc(`lending_borrower_locks/${d.borrowerId}`);
  const l=await get(item),b=await get(lock);
  if(!l||l.ownerId!==d.lenderId||l.available!==true||l.activeLoanId!==p.id||b?.loanId!==p.id)throw Error('Loan inventory or borrower lock changed');
  const handover=await get(db.doc(`lending_codes/${p.id}_handover`));
  if(handover?.loanId!==p.id||handover.stage!=='handover'||handover.issuerId!==d.lenderId)throw Error('Handover evidence inconsistent');
  if(d.status==='handover'){
   if(d.receivedAt!==null||d.confirmation!=='')throw Error('Unexpected receipt before handover');
  }else{
   stamp(d.receivedAt);
   if(typeof d.confirmation!=='string'||!d.confirmation||d.confirmation!==handover.code)throw Error('Handover receipt inconsistent');
  }
  const returned=await get(db.doc(`lending_codes/${p.id}_return`));
  if(d.status==='returning'?(returned?.loanId!==p.id||returned.stage!=='return'||returned.issuerId!==d.borrowerId):returned!==undefined)throw Error('Return evidence inconsistent');
  for(const ch of ['listings','swap_items','campus_posts'])if(!isFree(ch,await get(db.doc(`${ch}/${d.itemId}`)),d.lenderId))throw Error('Cross-marketplace stock conflict');
  // A reviewed cancellation is not a normal PIN-confirmed successful return.
  // Preserve the evidence and pause relending until the owner chooses to reopen.
  mutations.push([item,{activeLoanId:'',available:false}]);
  deletions.push(lock);
 }else{
  if(d.status!=='selected'||!validUid(d.ownerId)||!validUid(d.selectedUid)||d.ownerId===d.selectedUid||![d.ownerId,d.selectedUid].includes(p.reporter))throw Error('Selected participant SOS required');
  const offer=await get(db.doc(`campus_sos/${p.id}/offers/${d.selectedUid}`));
  if(offer?.helperId!==d.selectedUid)throw Error('Selected help evidence missing');
 }
 mutations.push([source,{status:'cancelled'}]);
 return {version,caseRef,caseData,mutations,deletions,quantity};
}
async function execute(db,p,{note,serverTimestamp,uuid=randomUUID}){
 if(p.op==='inspect')return db.runTransaction(async tx=>{const r=await plan(db,tx,p);return {kind:p.kind,id:p.id,expected:r.version,quantityToRestore:r.quantity,mutated:false};});
 if(p.op!=='recover'||!p.apply)throw Error('Explicit recovery authorization required');
 const audit=db.doc(`moderation_audit/${uuid()}`);
 return db.runTransaction(async tx=>{
  const r=await plan(db,tx,p);
  if(r.version!==p.expected)throw Error('Transaction changed; inspect again');
  const reviewed=decision(r.caseData.status,'resolved',note);
  for(const [ref,fields] of r.mutations)tx.update(ref,{...fields,updatedAt:serverTimestamp()});
  for(const ref of r.deletions)tx.delete(ref);
  tx.update(r.caseRef,{status:reviewed.status,reviewedAt:serverTimestamp()});
  tx.create(audit,{reporterId:p.reporter,caseId:`${p.kind}_${p.id}`,previousStatus:r.caseData.status,nextStatus:reviewed.status,note:reviewed.note,operatorSource:'exchange-recovery-cli',operatorSessionId:uuid(),action:p.kind==='sos'?'sos_reviewed_cancellation':`${p.kind}_returned_recovery`,expectedVersion:r.version,createdAt:serverTimestamp()});
  return {cancelled:true,quantityRestored:r.quantity,caseResolved:true,refundPerformed:false,existingEvidencePreserved:true};
 });
}
async function main(){
 const p=parse(process.argv.slice(2));guard(p,process.env);
 if(configChecks(path.resolve(__dirname,'..'),{target:'staging',project:p.project,ref:p.ref}).failures.length)throw Error('Staging preflight failed');
 let note;if(p.apply){if(process.stdin.isTTY)throw Error('Private stdin evidence required');let raw='';for await(const b of process.stdin){raw+=b;if(Buffer.byteLength(raw)>8192)throw Error('Evidence too large');}note=evidence(raw,p.kind);}
 const {initializeApp,applicationDefault,deleteApp}=require('firebase-admin/app');const {getFirestore,FieldValue}=require('firebase-admin/firestore');
 const app=initializeApp({credential:applicationDefault(),projectId:p.project});
 try{console.log(JSON.stringify(await execute(getFirestore(app),p,{note,serverTimestamp:()=>FieldValue.serverTimestamp()}),null,2));}finally{await deleteApp(app);}
}
module.exports={parse,evidence,execute};
if(require.main===module)main().catch(()=>{console.error('Recovery not confirmed. Inspect current state and evidence before retrying.');process.exitCode=1;});
