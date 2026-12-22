'use strict';
const fs = require('node:fs');
const {initializeTestEnvironment,assertFails,assertSucceeds}=require('@firebase/rules-unit-testing');
const {serverTimestamp}=require('firebase/firestore');

(async()=>{
 const env=await initializeTestEnvironment({projectId:'waste2wealth-bc2b1',firestore:{host:'127.0.0.1',port:8080,rules:fs.readFileSync('firestore.rules','utf8')}});
 const buyer=env.authenticatedContext('buyer-001').firestore();
 const buyer2=env.authenticatedContext('buyer-002').firestore();
 const seller=env.authenticatedContext('seller-001').firestore();
 let pass=0,fail=0;
 async function test(label,fn){try{await fn();console.log('PASS',label);pass++;}catch(e){console.error('FAIL',label,'\n ',e.message);fail++;}}
 const listing=id=>({sellerId:'seller-001',title:'Banana peel',price:1000,quantity:10,initialQuantity:10,availableQuantity:10,unit:'kg',location:'Dhaka',category:'Fruit Waste',imageUrls:[],status:'active'});
 const order=(oid,lid,uid,q)=>({orderId:oid,listingId:lid,buyerId:uid,buyerName:'Buyer',buyerEmail:'buyer@example.com',sellerId:'seller-001',sellerName:'Seller',itemTitle:'Banana peel',quantity:`${q} kg`,quantityValue:q,quantityUnit:'kg',itemPrice:100*q,listingLocation:'Dhaka',category:'Fruit Waste',imageUrls:[],deliveryMethod:'pickup',deliveryAddress:'',deliveryFee:0,paymentMethod:'cash',totalPrice:100*q,status:'pending',createdAt:serverTimestamp(),updatedAt:serverTimestamp()});
 async function seed(lid){await env.withSecurityRulesDisabled(async c=>{const db=c.firestore();await db.doc(`listings/${lid}`).set(listing(lid));});}
 async function purchase(db,lid,oid,uid,q,available=10){const b=db.batch();b.set(db.doc(`orders/${oid}`),order(oid,lid,uid,q));b.update(db.doc(`listings/${lid}`),{availableQuantity:available-q,initialQuantity:10,lastOrderId:oid,status:available-q===0?'sold_out':'active',updatedAt:serverTimestamp()});return b.commit();}
 async function restore(db,lid,oid,status,available){const b=db.batch();b.update(db.doc(`orders/${oid}`),{status,updatedAt:serverTimestamp()});b.update(db.doc(`listings/${lid}`),{availableQuantity:available+2,initialQuantity:10,lastOrderId:oid,status:'active',updatedAt:serverTimestamp()});return b.commit();}
 try{
  await seed('advanced-cancel');
  await test('Setup: buyer places cancellable order',()=>assertSucceeds(purchase(buyer,'advanced-cancel','advanced-order-cancel','buyer-001',2)));
  await test('Buyer cancellation atomically restores 2 units',async()=>{
   await assertSucceeds(restore(buyer,'advanced-cancel','advanced-order-cancel','cancelled',8));
   const l=await buyer.doc('listings/advanced-cancel').get();const o=await buyer.doc('orders/advanced-order-cancel').get();
   if(l.data().availableQuantity!==10||o.data().status!=='cancelled')throw Error('Stock or status incorrect');
  });
  await test('Reject double restoration of cancelled order',()=>assertFails(buyer.doc('listings/advanced-cancel').update({availableQuantity:12,initialQuantity:10,lastOrderId:'advanced-order-cancel',status:'active',updatedAt:serverTimestamp()})));
  await seed('advanced-reject');
  await test('Setup: buyer places rejectable order',()=>assertSucceeds(purchase(buyer,'advanced-reject','advanced-order-reject','buyer-001',2)));
  await test('Seller rejection atomically restores 2 units',async()=>{
   await assertSucceeds(restore(seller,'advanced-reject','advanced-order-reject','rejected',8));
   const l=await buyer.doc('listings/advanced-reject').get();const o=await seller.doc('orders/advanced-order-reject').get();
   if(l.data().availableQuantity!==10||o.data().status!=='rejected')throw Error('Stock or status incorrect');
  });
  await seed('advanced-overstock');
  await test('Reject atomic order exceeding available stock',()=>assertFails(purchase(buyer,'advanced-overstock','advanced-order-overstock','buyer-001',11)));
  await seed('advanced-race');
  await test('Prevent two buyers purchasing same last 10 units',async()=>{
   // Both clients attempt 7 units using the same initial stock of 10.
   const results=await Promise.allSettled([
    purchase(buyer,'advanced-race','advanced-race-1','buyer-001',7),
    purchase(buyer2,'advanced-race','advanced-race-2','buyer-002',7)
   ]);
   const successes=results.filter(r=>r.status==='fulfilled').length;
   const l=(await buyer.doc('listings/advanced-race').get()).data();
   if(successes!==1||l.availableQuantity!==3)throw Error(`Expected one success and 3 remaining; got ${successes} successes and ${l.availableQuantity} remaining`);
  });
 }finally{await env.cleanup();}
 console.log(`\nRESULT: ${pass} passed, ${fail} failed`);process.exitCode=fail?1:0;
})().catch(e=>{console.error(e);process.exitCode=1});
