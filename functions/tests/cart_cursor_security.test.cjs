'use strict';
// Demo-only integration: actual rules for scoped queries and cart consumption.
const {test}=require('node:test');
const assert=require('node:assert/strict');
const {readFileSync}=require('node:fs');
const {resolve}=require('node:path');
const {randomBytes}=require('node:crypto');
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');
const firebase=require('firebase/compat/app');require('firebase/compat/firestore');
const FV=firebase.firestore.FieldValue,TS=firebase.firestore.Timestamp,FP=firebase.firestore.FieldPath;
test('demo: atomic cart consumption and bounded swap cursor queries',async()=>{
 if(process.env.FIRESTORE_EMULATOR_HOST!=='127.0.0.1:8085')throw Error('Local demo emulator required');
 const env=await initializeTestEnvironment({projectId:'demo-wastealth',firestore:{host:'127.0.0.1',port:8085,rules:readFileSync(resolve(__dirname,'../../firestore.rules'),'utf8')}});
 const tag=randomBytes(10).toString('hex'),buyer=tag+'buyer',seller=tag+'seller',outsider=tag+'other',listing=tag+'listing';
 const db=u=>env.authenticatedContext(u,{auth_time:Math.floor(Date.now()/1000)-2}).firestore();
 const B=db(buyer),X=db(outsider),guest=env.unauthenticatedContext().firestore();
 const seed=fn=>env.withSecurityRulesDisabled(c=>fn(c.firestore()));
 const cartPath=`users/${buyer}/cart/${listing}`,listingPath=`listings/${listing}`;
 const order=(id,price=200)=>({orderId:id,listingId:listing,buyerId:buyer,buyerName:'Test buyer',buyerEmail:'buyer@example.test',sellerId:seller,sellerName:'Test seller',itemTitle:'Textbook',quantity:'2 piece',quantityValue:2,quantityUnit:'piece',itemPrice:price,listingLocation:'Campus',category:'Books',imageUrls:[],deliveryMethod:'pickup',deliveryAddress:'',deliveryFee:0,paymentMethod:'cash',totalPrice:price,status:'pending',createdAt:FV.serverTimestamp(),updatedAt:FV.serverTimestamp()});
 const place=(client,id,price)=>client.runTransaction(async tx=>{
   const o=client.doc(`orders/${id}`),l=client.doc(listingPath),c=client.doc(cartPath);
   const existing=await tx.get(o);if(existing.exists)return;
   const cart=await tx.get(c),stock=await tx.get(l);
   if(!cart.exists||cart.data().quantity!==2)throw Error('Cart changed');
   tx.update(l,{initialQuantity:10,availableQuantity:stock.data().availableQuantity-2,status:'active',lastOrderId:id,updatedAt:FV.serverTimestamp()});
   tx.set(o,order(id,price));tx.delete(c);
 });
 try{
   await seed(async admin=>{
     const batch=admin.batch();
     for(const uid of [buyer,seller])batch.set(admin.doc(`student_verifications/${uid}`),{status:'approved',validUntil:TS.fromMillis(Date.now()+3600000)});
     batch.set(admin.doc(listingPath),{sellerId:seller,sellerName:'Test seller',title:'Textbook',unit:'piece',location:'Campus',category:'Books',imageUrls:[],price:100,priceType:'unit',quantity:10,initialQuantity:10,availableQuantity:10,status:'active'});
     batch.set(admin.doc(cartPath),{listingId:listing,quantity:2,updatedAt:TS.now()});
     for(let i=0;i<35;i++){
       const key=tag+String(i).padStart(2,'0');
       batch.set(admin.doc(`swap_items/${key}`),{ownerId:buyer,status:'open',title:'Synthetic item'});
       batch.set(admin.doc(`swap_offers/${key}`),{ownerId:buyer,proposerId:seller,status:'pending'});
     }
     await batch.commit();
   });
   const targetQuery=client=>client.collection('listings').where(FP.documentId(),'in',[listing]);
   assert.equal((await assertSucceeds(targetQuery(B).get())).size,1);
   await assertFails(targetQuery(guest).get());
   await assertFails(X.doc(cartPath).get());
   await assertFails(place(B,tag+'wrong',1));
   assert.equal((await B.doc(cartPath).get()).exists,true);
   assert.equal((await B.doc(listingPath).get()).data().availableQuantity,10);
   const id=tag+'order';await assertSucceeds(place(B,id));
   assert.equal((await B.doc(cartPath).get()).exists,false);
   assert.equal((await B.doc(listingPath).get()).data().availableQuantity,8);
   await assertSucceeds(place(B,id));
   assert.equal((await B.doc(listingPath).get()).data().availableQuantity,8);
   await assert.rejects(place(B,tag+'duplicate'),/Cart changed/);
   for(const coll of ['swap_items','swap_offers']){
     const q=B.collection(coll).where('ownerId','==',buyer).orderBy(FP.documentId());
     const first=await assertSucceeds(q.limit(30).get());assert.equal(first.size,30);
     const next=await assertSucceeds(q.startAfter(first.docs.at(-1)).limit(30).get());assert.equal(next.size,5);
     assert.equal(new Set([...first.docs,...next.docs].map(d=>d.id)).size,35);
     await assertFails(q.limit(31).get());
     await assertFails(X.collection(coll).where('ownerId','==',buyer).orderBy(FP.documentId()).limit(30).get());
   }
 }finally{await env.cleanup();}
});
