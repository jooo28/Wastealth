'use strict';
const assert = require('node:assert/strict');
const {randomBytes} = require('node:crypto');
// Match lending rules: exactly 20 ASCII alphanumeric characters.
const newId = () => randomBytes(10).toString('hex');
const {initializeTestEnvironment,assertSucceeds,assertFails} = require('@firebase/rules-unit-testing');
const {readFileSync} = require('node:fs');
const {resolve} = require('node:path');
const firebase = require('firebase/compat/app');
require('firebase/compat/firestore');

async function main() {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8085') throw Error('Local emulator only');
  const env = await initializeTestEnvironment({projectId:'demo-wastealth',firestore:{host:'127.0.0.1',port:8085,rules:readFileSync(resolve(__dirname,'../../firestore.rules'),'utf8')}});
  const prefix = `shared_${Date.now()}`;
  const a=prefix+'_a', b=prefix+'_b', c=prefix+'_c';
  const auth = uid => env.authenticatedContext(uid,{auth_time:Math.floor(Date.now()/1000)-5}).firestore();
  const A=auth(a), B=auth(b), C=auth(c);
  const now=()=>firebase.firestore.FieldValue.serverTimestamp();
  const ref=(db,channel,id)=>db.collection(channel).doc(id);
  // Full listing shape required by validListingCreate; listingId must equal the document ID.
  const sale=(uid,id)=>({...(id?{listingId:id}:{}),sellerId:uid,sellerName:'Synthetic Seller',title:'Synthetic sale',category:'Paper',description:'Test item',quantity:1,initialQuantity:1,availableQuantity:1,unit:'unit',price:100,priceType:'unit',condition:'Used',location:'Campus',negotiable:false,pickupAvailable:true,deliveryAvailable:false,imageUrls:['https://res.cloudinary.com/amt41zp1/image/upload/v1700000000/wastealth_public_0123456789abcdef0123456789abcdef.jpg'],status:'active',createdAt:now(),updatedAt:now()});
  // Pre-existing (seeded, rules disabled) listing in the original minimal shape.
  const legacySale=(uid)=>({sellerId:uid,title:'Synthetic sale',status:'active',quantity:1,initialQuantity:1,availableQuantity:1,price:100,priceType:'unit',createdAt:now(),updatedAt:now()});
  const lend=(uid)=>({ownerId:uid,title:'Synthetic loan',description:'Test item',condition:'good',location:'Campus',maxDays:5,imageUrl:'',wantedId:'',activeLoanId:'',available:true,createdAt:now(),updatedAt:now()});
  const swap=(uid)=>({ownerId:uid,title:'Synthetic swap',description:'Test item',wanted:'Book',condition:'good',location:'Campus',imageUrl:'',estimatedValue:100,status:'open',swapId:'',createdAt:now(),updatedAt:now()});
  const campus=(uid,kind='giveaway')=>({ownerId:uid,kind,title:'Synthetic campus item',description:'Test item',location:'Campus',department:'',question:['lost','found'].includes(kind)?'Describe hidden mark':'',price:kind==='kit'?100:0,status:'open',selectedUid:'',createdAt:now(),updatedAt:now()});
  const channels=['listings','lending_items','swap_items','campus_posts'];
  const shapes=[sale,lend,swap,campus];
  const make=(db,channel,id,uid)=>ref(db,channels[channel],id).set(channel===0?sale(uid,id):shapes[channel](uid));
  const seed=(channel,id,data)=>env.withSecurityRulesDisabled(ctx=>ref(ctx.firestore(),channel,id).set(data));
  let n=0;
  const check=async(label,fn)=>{await fn();console.log(`PASS ${++n}: ${label}`);};
  try {
    await env.withSecurityRulesDisabled(async ctx=>{for(const uid of [a,b,c]) await ctx.firestore().collection('student_verifications').doc(uid).set({status:'approved',validUntil:firebase.firestore.Timestamp.fromMillis(Date.now()+3600000)});});
    // Exercise every directed pair, not just the Flutter publishing path.
    for(let from=0;from<4;from++){
      const id=newId();
      await check(`Publish registered ID in ${channels[from]}`,()=>assertSucceeds(make(A,from,id,a)));
      for(let to=0;to<4;to++)if(to!==from)await check(`${channels[from]} blocks ${channels[to]}`,()=>assertFails(make(A,to,id,a)));
    }
    const s=newId();
    await check('Create sale for mode change',()=>assertSucceeds(make(A,0,s,a)));
    await check('Hide sale with full stock',()=>assertSucceeds(ref(A,'listings',s).update({status:'inactive',updatedAt:now()})));
    await check('Different student cannot reuse inactive sale ID',()=>assertFails(make(B,1,s,b)));
    await check('Same owner moves inactive full-stock sale to lending',()=>assertSucceeds(make(A,1,s,a)));
    await check('Old sale cannot reactivate during lending publication',()=>assertFails(ref(A,'listings',s).update({status:'active',updatedAt:now()})));
    await check('Disable unreserved lending listing',()=>assertSucceeds(ref(A,'lending_items',s).update({available:false,updatedAt:now()})));
    await check('Reuse ID in swap after lending disabled',()=>assertSucceeds(make(A,2,s,a)));
    await check('Old lending cannot reactivate while swap open',()=>assertFails(ref(A,'lending_items',s).update({available:true,updatedAt:now()})));
    await check('Old sale cannot reactivate while swap open',()=>assertFails(ref(A,'listings',s).update({status:'active',updatedAt:now()})));
    await check('Withdraw unreserved swap',()=>assertSucceeds(ref(A,'swap_items',s).update({status:'withdrawn',updatedAt:now()})));
    await check('Same ID moves to paid kit as a single registered bundle',()=>assertSucceeds(ref(A,'campus_posts',s).set(campus(a,'kit'))));
    await check('Old sale still cannot reactivate while kit open',()=>assertFails(ref(A,'listings',s).update({status:'active',updatedAt:now()})));
    await check('Cancel open kit',()=>assertSucceeds(ref(A,'campus_posts',s).update({status:'cancelled',updatedAt:now()})));
    await check('Original sale can reactivate after all others closed',()=>assertSucceeds(ref(A,'listings',s).update({status:'active',updatedAt:now()})));
    const partial=newId(), reserved=newId(), transferred=newId(), given=newId(), lost=newId();
    await seed('listings',partial,{...legacySale(a),status:'inactive',initialQuantity:2,quantity:2,availableQuantity:1});
    await check('Inactive sale with committed stock cannot move',()=>assertFails(make(A,2,partial,a)));
    await seed('lending_items',reserved,{...lend(a),available:false,activeLoanId:newId()});
    await check('Disabled but reserved lending cannot move',()=>assertFails(make(A,0,reserved,a)));
    await seed('swap_items',transferred,{...swap(a),status:'swapped'});
    await check('Completed swap ID cannot be reused',()=>assertFails(make(A,0,transferred,a)));
    await seed('campus_posts',given,{...campus(a),status:'completed',selectedUid:b});
    await check('Completed giveaway ID cannot be reused',()=>assertFails(make(A,2,given,a)));
    await check('Lost post still supported',()=>assertSucceeds(ref(A,'campus_posts',lost).set(campus(a,'lost'))));
    await check('Lost post ID cannot be converted to sale',()=>assertFails(make(A,0,lost,a)));
    const batchId=newId();
    await check('Atomic two-channel creation of same ID denied',async()=>{const batch=A.batch();batch.set(ref(A,'listings',batchId),sale(a,batchId));batch.set(ref(A,'swap_items',batchId),swap(a));await assertFails(batch.commit());});
    await check('Rejected batch leaves neither listing',async()=>{assert.equal((await ref(A,'listings',batchId).get()).exists,false);assert.equal((await ref(A,'swap_items',batchId).get()).exists,false);});
    const race=newId();
    await check('Concurrent publications permit exactly one channel',async()=>{const results=await Promise.allSettled([make(A,0,race,a),make(A,1,race,a)]);assert.equal(results.filter(r=>r.status==='fulfilled').length,1);});
    const collision=newId();
    await seed('listings',collision,legacySale(a));await seed('campus_posts',collision,campus(a));
    await check('Legacy collision still permits application without reservation',()=>assertSucceeds(ref(B,'campus_posts',collision).collection('claims').doc(b).set({applicantId:b,answer:'Synthetic',active:true,createdAt:now(),updatedAt:now()})));
    await check('Legacy colliding campus reservation denied',()=>assertFails(ref(A,'campus_posts',collision).update({status:'reserved',selectedUid:b,updatedAt:now()})));
    await check('Close colliding sale before campus reservation',()=>assertSucceeds(ref(A,'listings',collision).update({status:'inactive',updatedAt:now()})));
    await check('Campus reservation succeeds after collision resolved',()=>assertSucceeds(ref(A,'campus_posts',collision).update({status:'reserved',selectedUid:b,updatedAt:now()})));
    const lendCollision=newId(), loanId=newId();
    await seed('lending_items',lendCollision,lend(a));await seed('swap_items',lendCollision,swap(a));
    const loanBatch=()=>{const batch=C.batch();batch.set(ref(C,'lending_loans',loanId),{itemId:lendCollision,title:'Synthetic loan',lenderId:a,borrowerId:c,days:2,maxDays:5,reason:'Synthetic request',status:'pending',createdAt:now(),updatedAt:now(),receivedAt:null,requestedDays:0,confirmation:''});batch.update(ref(C,'lending_items',lendCollision),{activeLoanId:loanId,updatedAt:now()});batch.set(ref(C,'lending_borrower_locks',c),{loanId});return batch.commit();};
    await check('Legacy colliding loan reservation denied',()=>assertFails(loanBatch()));
    await check('Close colliding swap before loan reservation',()=>assertSucceeds(ref(A,'swap_items',lendCollision).update({status:'withdrawn',updatedAt:now()})));
    await check('Loan reservation succeeds after collision resolved',()=>assertSucceeds(loanBatch()));
    const saleCollision=newId(), orderId=newId();
    await seed('listings',saleCollision,legacySale(a));await seed('lending_items',saleCollision,lend(a));
    const orderBatch=()=>{const batch=B.batch();batch.update(ref(B,'listings',saleCollision),{initialQuantity:1,availableQuantity:0,status:'sold_out',lastOrderId:orderId,updatedAt:now()});batch.set(ref(B,'orders',orderId),{orderId,listingId:saleCollision,buyerId:b,buyerName:'Buyer',buyerEmail:'buyer@example.test',sellerId:a,sellerName:'Seller',itemTitle:'Synthetic sale',quantity:'1 unit',quantityValue:1,quantityUnit:'unit',itemPrice:100,listingLocation:'',category:'',imageUrls:[],deliveryMethod:'pickup',deliveryAddress:'',deliveryFee:0,paymentMethod:'cash',totalPrice:100,status:'pending',createdAt:now(),updatedAt:now()});return batch.commit();};
    await check('Legacy colliding sale reservation denied',()=>assertFails(orderBatch()));
    await check('Close colliding lending publication',()=>assertSucceeds(ref(A,'lending_items',saleCollision).update({available:false,updatedAt:now()})));
    await check('Sale reservation succeeds after collision resolved',()=>assertSucceeds(orderBatch()));
    const sx=newId(), sy=newId(), offerId=newId();
    await seed('listings',sx,legacySale(a));await seed('swap_items',sx,swap(a));await seed('swap_items',sy,swap(b));
    const offer=ref(A,'swap_offers',offerId);
    await check('Legacy collision can negotiate but cannot reserve',()=>assertSucceeds(ref(B,'swap_offers',offerId).set({ownerId:a,proposerId:b,ownerItem:sx,proposerItem:sy,cash:0,payer:'none',note:'Synthetic',revision:1,turnUid:a,status:'pending',ownerConfirmed:false,proposerConfirmed:false,createdAt:now(),updatedAt:now()})));
    const accept=()=>{const batch=A.batch();batch.update(offer,{status:'accepted',updatedAt:now()});for(const id of [sx,sy])batch.update(ref(A,'swap_items',id),{status:'reserved',swapId:offerId,updatedAt:now()});return batch.commit();};
    await check('Legacy colliding swap reservation denied',()=>assertFails(accept()));
    await check('Close colliding full-stock sale',()=>assertSucceeds(ref(A,'listings',sx).update({status:'inactive',updatedAt:now()})));
    await check('Swap reserve succeeds after collision resolved',()=>assertSucceeds(accept()));
    const oldStock=newId();
    await seed('listings',oldStock,{sellerId:a,title:'Old sale',status:'inactive',quantity:1});
    await check('Unreconciled legacy sale cannot move with missing explicit stock',()=>assertFails(make(A,1,oldStock,a)));
    const atomicMove=newId();
    await seed('lending_items',atomicMove,lend(a));
    await check('Atomic close and publish in a different channel succeeds',async()=>{const batch=A.batch();batch.update(ref(A,'lending_items',atomicMove),{available:false,updatedAt:now()});batch.set(ref(A,'swap_items',atomicMove),swap(a));await assertSucceeds(batch.commit());});
    console.log(`All ${n} shared inventory security checks passed`);
  } finally { await env.cleanup(); }
}
main().catch(e=>{console.error(e);process.exitCode=1;});
