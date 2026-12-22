'use strict';
const {test}=require('node:test');const assert=require('node:assert/strict');
const {parse,evidence,execute}=require('../exchange_dispute_recovery.cjs');
const prefix=['wastealth-staging','abcdefghijklmnopqrst'],when={seconds:1700000000,nanoseconds:1};
const op=(...a)=>parse([...prefix,...a]);
function fixture(kind='order'){
 const data=new Map(Object.entries(kind==='order'?{
  'orders/o':{orderId:'o',status:'accepted',buyerId:'b',sellerId:'a',listingId:'l',quantityValue:2,updatedAt:when},
  'listings/l':{sellerId:'a',status:'sold_out',initialQuantity:5,availableQuantity:0},
 }:{'campus_posts/o':{kind:'kit',status:'handed',ownerId:'a',selectedUid:'b',updatedAt:when},'campus_posts/o/private/handover':{issuerId:'a'}}));
 data.set(`moderation_cases/b/moderation_case_entries/${kind}_o`,{kind,targetId:'o',category:'dispute',status:'reviewing'});
 let writes=0;const db={doc:p=>({p}),async runTransaction(fn){const changes=[];const tx={get:async r=>({data:()=>data.get(r.p)}),update:(r,d)=>changes.push([r.p,{...data.get(r.p),...d}]),create:(r,d)=>changes.push([r.p,d]),delete:r=>changes.push([r.p,undefined])};const result=await fn(tx);for(const [p,d] of changes){if(d===undefined)data.delete(p);else data.set(p,d);writes++;}return result;}};return {data,db,writes:()=>writes};
}
const run=(f,p)=>execute(f.db,p,{note:'Synthetic confirmed returned goods',serverTimestamp:()=>when,uuid:()=> 'synthetic-audit'});
test('exchange recovery requires staging, reviewed goods, cash and explicit revision',()=>{
 assert.throws(()=>parse(['waste2wealth-bc2b1',prefix[1],'inspect','order','b','o']));assert.throws(()=>op('recover','order','b','o','1700000000:1'));assert.throws(()=>evidence(JSON.stringify({goodsReturnedOrNeverTransferred:true,cashSettledOrNone:false,note:'Synthetic evidence'})));
 assert.equal(evidence(JSON.stringify({goodsReturnedOrNeverTransferred:true,cashSettledOrNone:true,note:'Synthetic evidence'})),'Synthetic evidence');
});
test('accepted order restocks exactly once and closes the dispute atomically',async()=>{
 const f=fixture(),p=await run(f,op('inspect','order','b','o'));assert.equal(f.writes(),0);assert.equal(p.quantityToRestore,2);
 const r=await run(f,op('recover','order','b','o',p.expected,'--apply'));assert.equal(r.refundPerformed,false);assert.equal(f.data.get('listings/l').availableQuantity,2);assert.equal(f.data.get('orders/o').status,'cancelled');assert.equal(f.writes(),4);
 await assert.rejects(run(f,op('recover','order','b','o',p.expected,'--apply')));assert.equal(f.writes(),4);
});
test('campus recovery cancels handed bundle without inventing or erasing receipts',async()=>{
 const f=fixture('campus');const p=await run(f,op('inspect','campus','b','o'));await run(f,op('recover','campus','b','o',p.expected,'--apply'));assert.equal(f.data.get('campus_posts/o').status,'cancelled');assert.equal(f.data.get('campus_posts/o/private/handover').issuerId,'a');assert.equal(f.data.has('campus_posts/o/private/receipt'),false);assert.equal(f.writes(),3);
});
test('stale state, overflow, existing receipt and cross-channel conflicts prevent writes',async()=>{
 for(const change of [f=>f.data.get('listings/l').availableQuantity=5,f=>f.data.set('swap_items/l',{ownerId:'a',status:'open',swapId:''}),f=>f.data.get('orders/o').status='completed']){const f=fixture();change(f);await assert.rejects(run(f,op('recover','order','b','o','1700000000:1','--apply')));assert.equal(f.writes(),0);}
 const f=fixture('campus');f.data.set('campus_posts/o/private/receipt',{receiverId:'b'});await assert.rejects(run(f,op('recover','campus','b','o','1700000000:1','--apply')));assert.equal(f.writes(),0);
 const g=fixture();await assert.rejects(run(g,op('recover','order','b','o','1700000000:2','--apply')));assert.equal(g.writes(),0);
});
function loanFixture(status='returning'){
 const f=fixture('loan');f.data.set('lending_loans/o',{status,lenderId:'a',borrowerId:'b',itemId:'l',updatedAt:when,receivedAt:status==='handover'?null:when,confirmation:status==='handover'?'':'123456'});
 f.data.set('lending_items/l',{ownerId:'a',available:true,activeLoanId:'o'});
 f.data.set('lending_borrower_locks/b',{loanId:'o'});
 f.data.set('lending_codes/o_handover',{loanId:'o',stage:'handover',issuerId:'a',code:'123456'});
 if(status==='returning')f.data.set('lending_codes/o_return',{loanId:'o',stage:'return',issuerId:'b',code:'654321'});
 return f;
}
test('reviewed loan recovery releases both locks and pauses relending, preserving evidence',async()=>{
 for(const state of ['handover','borrowed','returning']){
  const f=loanFixture(state);const p=await run(f,op('inspect','loan','b','o'));assert.equal(f.writes(),0);
  await run(f,op('recover','loan','b','o',p.expected,'--apply'));
  assert.equal(f.data.get('lending_loans/o').status,'cancelled');assert.equal(f.data.get('lending_items/l').available,false);assert.equal(f.data.get('lending_items/l').activeLoanId,'');assert.equal(f.data.has('lending_borrower_locks/b'),false);assert.equal(f.data.get('lending_codes/o_handover').code,'123456');assert.equal(f.data.has('lending_codes/o_return'),state==='returning');assert.equal(f.writes(),5);
  await assert.rejects(run(f,op('recover','loan','b','o',p.expected,'--apply')));assert.equal(f.writes(),5);
 }
});
test('loan recovery rejects missing or conflicting locks, receipt and other active inventory',async()=>{
 for(const change of [f=>f.data.delete('lending_borrower_locks/b'),f=>f.data.get('lending_items/l').activeLoanId='other',f=>f.data.get('lending_loans/o').confirmation='wrong',f=>f.data.delete('lending_codes/o_return'),f=>f.data.set('swap_items/l',{ownerId:'a',status:'open',swapId:''}),f=>f.data.get('lending_loans/o').status='returned']){
  const f=loanFixture();change(f);await assert.rejects(run(f,op('recover','loan','b','o','1700000000:1','--apply')));assert.equal(f.writes(),0);
 }
});
test('SOS recovery requires distinct reviewed help outcome and preserves selected offer',async()=>{
 assert.throws(()=>evidence(JSON.stringify({goodsReturnedOrNeverTransferred:true,cashSettledOrNone:true,note:'Synthetic evidence'}),'sos'));
 assert.throws(()=>evidence(JSON.stringify({helpEnded:true,noOutstandingCommitment:false,note:'Synthetic evidence'}),'sos'));
 assert.equal(evidence(JSON.stringify({helpEnded:true,noOutstandingCommitment:true,note:'Synthetic evidence'}),'sos'),'Synthetic evidence');
 const f=fixture('sos');f.data.set('campus_sos/o',{status:'selected',ownerId:'a',selectedUid:'b',updatedAt:when});f.data.set('campus_sos/o/offers/b',{helperId:'b'});
 const p=await run(f,op('inspect','sos','b','o'));await run(f,op('recover','sos','b','o',p.expected,'--apply'));
 assert.equal(f.data.get('campus_sos/o').status,'cancelled');assert.equal(f.data.get('campus_sos/o/offers/b').helperId,'b');assert.equal(f.writes(),3);
});
test('SOS recovery rejects missing offer or nonselected case',async()=>{
 const f=fixture('sos');f.data.set('campus_sos/o',{status:'selected',ownerId:'a',selectedUid:'b',updatedAt:when});await assert.rejects(run(f,op('recover','sos','b','o','1700000000:1','--apply')));assert.equal(f.writes(),0);
 f.data.set('campus_sos/o/offers/b',{helperId:'b'});f.data.get('campus_sos/o').status='open';await assert.rejects(run(f,op('recover','sos','b','o','1700000000:1','--apply')));assert.equal(f.writes(),0);
});
