'use strict';
// Tests the actual Spark client transaction path, not the retired callable.
const assert=require('node:assert/strict');
const {readFileSync}=require('node:fs');
const {resolve}=require('node:path');
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');
const firebase=require('firebase/compat/app');require('firebase/compat/firestore');
const projectId='demo-wastealth';
const prefix=`spark_${Date.now()}_${Math.random().toString(36).slice(2,8)}`;
const buyer=`${prefix}_buyer`,seller=`${prefix}_seller`,outsider=`${prefix}_outsider`,listingId=`${prefix}_listing`;
const FV=firebase.firestore.FieldValue, TS=firebase.firestore.Timestamp;
const approved=()=>({status:'approved',validUntil:TS.fromMillis(Date.now()+3600000)});
(async()=>{
 if(process.env.FIRESTORE_EMULATOR_HOST && process.env.FIRESTORE_EMULATOR_HOST!=='127.0.0.1:8085')throw Error('Refusing non-local emulator host');
 const env=await initializeTestEnvironment({projectId,firestore:{host:'127.0.0.1',port:8085,rules:readFileSync(resolve(__dirname,'../../firestore.rules'),'utf8')}});
 const context=(uid,stale=false)=>env.authenticatedContext(uid,{email:`${uid}@example.test`,auth_time:Math.floor(Date.now()/1000)-(stale?600:0)}).firestore();
 const b=context(buyer),s=context(seller),x=context(outsider),stale=context(buyer,true);let count=0;
 const admin=fn=>env.withSecurityRulesDisabled(ctx=>fn(ctx.firestore()));
 const check=async(label,fn)=>{await fn();console.log(`PASS ${++count}: ${label}`);};
 const setVerification=(uid,data)=>admin(async db=>{const ref=db.collection('student_verifications').doc(uid);if(data===null)await ref.delete();else await ref.set(data);});
 const order=(id,qty=2,override={})=>({orderId:id,listingId,buyerId:buyer,buyerName:'Test Buyer',buyerEmail:`${buyer}@example.test`,sellerId:seller,sellerName:'Test Seller',itemTitle:'Used textbook',quantity:`${qty} piece`,quantityValue:qty,quantityUnit:'piece',itemPrice:100*qty,listingLocation:'Campus',category:'Books',imageUrls:[],deliveryMethod:'pickup',deliveryAddress:'',deliveryFee:0,paymentMethod:'cash',totalPrice:100*qty,status:'pending',createdAt:FV.serverTimestamp(),updatedAt:FV.serverTimestamp(),...override});
 const place=(db,id,qty=2,override={})=>db.runTransaction(async tx=>{const o=db.collection('orders').doc(id),l=db.collection('listings').doc(listingId);const prev=await tx.get(o);if(prev.exists)throw Error('Existing order');const data=(await tx.get(l)).data();const remaining=data.availableQuantity-qty;tx.update(l,{initialQuantity:10,availableQuantity:remaining,status:remaining===0?'sold_out':'active',lastOrderId:id,updatedAt:FV.serverTimestamp()});tx.set(o,order(id,qty,override));});
 const restore=(db,id,status)=>db.runTransaction(async tx=>{const o=db.collection('orders').doc(id),l=db.collection('listings').doc(listingId);const old=(await tx.get(o)).data(),d=(await tx.get(l)).data();tx.update(l,{availableQuantity:d.availableQuantity+old.quantityValue,status:d.status==='sold_out'?'active':d.status,lastOrderId:id,updatedAt:FV.serverTimestamp()});tx.update(o,{status,updatedAt:FV.serverTimestamp()});});
 const stock=async()=> (await b.collection('listings').doc(listingId).get()).data().availableQuantity;
 const missing=async id=>admin(async db=>assert.equal((await db.collection('orders').doc(id).get()).exists,false));
 try{
  await admin(async db=>{await db.collection('listings').doc(listingId).set({sellerId:seller,sellerName:'Test Seller',title:'Used textbook',unit:'piece',location:'Campus',category:'Books',imageUrls:[],price:100,priceType:'unit',quantity:10,initialQuantity:10,availableQuantity:10,status:'active'});});
  await setVerification(buyer,approved());await setVerification(seller,approved());
  const states=[['unverified',null],['pending',{status:'pending'}],['rejected',{status:'rejected'}],['revoked',{status:'revoked'}],['expired',{status:'approved',validUntil:TS.fromMillis(Date.now()-10000)}],['missing expiry',{status:'approved'}]];
  for(const [role,uid] of [['buyer',buyer],['seller',seller]])for(const [label,state] of states){const id=`${prefix}_blocked_${count}`;await check(`${label} ${role}: atomic order blocked`,async()=>{await setVerification(uid,state);try{await assertFails(place(b,id));assert.equal(await stock(),10);await missing(id);}finally{await setVerification(uid,approved());}});}
  await check('Stale authentication blocked',async()=>{const id=`${prefix}_stale`;await assertFails(place(stale,id));assert.equal(await stock(),10);await missing(id);});
  await check('Wrong price blocked',async()=>{const id=`${prefix}_wrong`;await assertFails(place(b,id,2,{itemPrice:1,totalPrice:1}));assert.equal(await stock(),10);await missing(id);});
  await check('Order without inventory update blocked',async()=>{const id=`${prefix}_direct`;await assertFails(b.collection('orders').doc(id).set(order(id)));await missing(id);});
  const first=`${prefix}_first`;
  await check('Valid buyer/seller: atomic order succeeds',async()=>{await assertSucceeds(place(b,first));assert.equal(await stock(),8);assert.equal((await b.collection('orders').doc(first).get()).data().status,'pending');});
  await check('Existing ID cannot reduce stock again',async()=>{const batch=b.batch();batch.update(b.collection('listings').doc(listingId),{availableQuantity:6,lastOrderId:first,updatedAt:FV.serverTimestamp()});batch.set(b.collection('orders').doc(first),order(first));await assertFails(batch.commit());assert.equal(await stock(),8);});
  await check('Outsider cannot accept order',()=>assertFails(x.collection('orders').doc(first).update({status:'accepted',updatedAt:FV.serverTimestamp()})));
  await check('Buyer cancellation restores stock',async()=>{await assertSucceeds(restore(b,first,'cancelled'));assert.equal(await stock(),10);});
  await check('Duplicate cancellation rejected',async()=>{await assertFails(restore(b,first,'cancelled'));assert.equal(await stock(),10);});
  const second=`${prefix}_second`;
  await check('Full stock order becomes sold_out',async()=>{await assertSucceeds(place(b,second,10));assert.equal(await stock(),0);assert.equal((await b.collection('listings').doc(listingId).get()).data().status,'sold_out');});
  await check('Seller rejection restores stock and active status',async()=>{await assertSucceeds(restore(s,second,'rejected'));assert.equal(await stock(),10);assert.equal((await b.collection('listings').doc(listingId).get()).data().status,'active');});
  const third=`${prefix}_third`;
  await check('Seller can accept and complete existing order',async()=>{await assertSucceeds(place(b,third));const ref=s.collection('orders').doc(third);await assertSucceeds(ref.update({status:'accepted',updatedAt:FV.serverTimestamp()}));await assertSucceeds(ref.update({status:'completed',updatedAt:FV.serverTimestamp()}));assert.equal((await ref.get()).data().status,'completed');assert.equal(await stock(),8);});
  console.log(`All ${count} Spark order checks passed.`);
 }finally{await env.cleanup();}
})().catch(e=>{console.error(e);process.exitCode=1;});
