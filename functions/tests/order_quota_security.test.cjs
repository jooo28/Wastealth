'use strict';
const {test}=require('node:test');
const assert=require('node:assert/strict');
const {readFileSync}=require('node:fs');
const {resolve}=require('node:path');
const {randomBytes}=require('node:crypto');
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');
const firebase=require('firebase/compat/app');require('firebase/compat/firestore');
const FV=firebase.firestore.FieldValue,TS=firebase.firestore.Timestamp;
test('demo: order quota binds one new order and preserves multi-item cart and cancellation',async()=>{
 if(process.env.FIRESTORE_EMULATOR_HOST!=='127.0.0.1:8085')throw Error('Local demo emulator required');
 const env=await initializeTestEnvironment({projectId:'demo-wastealth',firestore:{host:'127.0.0.1',port:8085,rules:readFileSync(resolve(__dirname,'../../firestore.rules'),'utf8')}});
 const tag=randomBytes(10).toString('hex'),buyer=tag+'buyer',seller=tag+'seller',outsider=tag+'other',l1=tag+'item1',l2=tag+'item2';
 const B=env.authenticatedContext(buyer,{auth_time:Math.floor(Date.now()/1000)-2}).firestore(),X=env.authenticatedContext(outsider,{auth_time:Math.floor(Date.now()/1000)-2}).firestore();
 const seed=fn=>env.withSecurityRulesDisabled(c=>fn(c.firestore()));
 const marker='runtime_controls/order_quota_v1',quota=`order_write_quota/${buyer}`,now=()=>FV.serverTimestamp();
 const listing={sellerId:seller,sellerName:'Seller',title:'Textbook',unit:'piece',location:'Campus',category:'Books',imageUrls:[],price:100,priceType:'unit',quantity:50,initialQuantity:50,availableQuantity:50,status:'active'};
 const order=(id,item)=>({orderId:id,listingId:item,buyerId:buyer,buyerName:'Buyer',buyerEmail:'buyer@example.test',sellerId:seller,sellerName:'Seller',itemTitle:'Textbook',quantity:'1 piece',quantityValue:1,quantityUnit:'piece',itemPrice:100,listingLocation:'Campus',category:'Books',imageUrls:[],deliveryMethod:'pickup',deliveryAddress:'',deliveryFee:0,paymentMethod:'cash',totalPrice:100,status:'pending',createdAt:now(),updatedAt:now()});
 const place=(id,item,{attach=true,owner=buyer,orderId=id,reset=false,forceCount,cart=false,second}={})=>B.runTransaction(async tx=>{
   const o=B.doc(`orders/${id}`),l=B.doc(`listings/${item}`),q=B.doc(`order_write_quota/${owner}`);
   const existing=await tx.get(o);if(existing.exists)return;
   const current=(await tx.get(l)).data();
   const old=attach?(await tx.get(q)).data():null;
   const other=second?(await tx.get(B.doc(`listings/${second.item}`))).data():null;
   if(cart)await tx.get(B.doc(`users/${buyer}/cart/${item}`));
   const start=!old||reset;const count=forceCount??(start?1:old.count+1);
   if(attach)tx.set(q,{orderId,count,windowStart:start?now():old.windowStart,createdAt:now()});
   tx.update(l,{initialQuantity:50,availableQuantity:current.availableQuantity-1,lastOrderId:id,updatedAt:now()});
   tx.set(o,order(id,item));
   if(second){tx.update(B.doc(`listings/${second.item}`),{initialQuantity:50,availableQuantity:other.availableQuantity-1,lastOrderId:second.id,updatedAt:now()});tx.set(B.doc(`orders/${second.id}`),order(second.id,second.item));}
   if(cart)tx.delete(B.doc(`users/${buyer}/cart/${item}`));
 });
 const age=(count,offset)=>seed(db=>db.doc(quota).set({orderId:tag+'previous',count,windowStart:TS.fromMillis(Date.now()+offset),createdAt:TS.now()}));
 try{
   await seed(async db=>{await db.doc(marker).delete();for(const uid of [buyer,seller,outsider])await db.doc(`student_verifications/${uid}`).set({status:'approved',validUntil:TS.fromMillis(Date.now()+3600000)});for(const l of [l1,l2])await db.doc(`listings/${l}`).set(listing);await db.doc(`users/${buyer}/cart/${l2}`).set({listingId:l2,quantity:1,updatedAt:TS.now()});});
   await assertSucceeds(place(tag+'legacy',l1,{attach:false}));
   await assertFails(B.doc(marker).set({version:1}));
   await seed(db=>db.doc(marker).set({version:1}));
   await assertFails(place(tag+'noquota',l1,{attach:false}));
   await assertFails(place(tag+'wrongquota',l1,{owner:outsider}));
   await assertFails(place(tag+'wrongtarget',l1,{orderId:tag+'wrong'}));
   await assertFails(place(tag+'double',l1,{second:{id:tag+'otherorder',item:l2}}));
   await assertFails(place(tag+'badcount',l1,{forceCount:2}));
   const first=tag+'first';await assertSucceeds(place(first,l1));
   const second=tag+'second';await assertSucceeds(place(second,l2,{cart:true}));
   assert.equal((await B.doc(quota).get()).data().count,2);
   assert.equal((await B.doc(`users/${buyer}/cart/${l2}`).get()).exists,false);
   await assertSucceeds(place(second,l2));assert.equal((await B.doc(quota).get()).data().count,2);
   await assertFails(X.doc(quota).get());await assertFails(B.doc(quota).delete());
   await age(20,-1000);await assertFails(place(tag+'over',l1));await assertFails(place(tag+'early',l1,{reset:true}));
   const before=(await B.doc(`listings/${l1}`).get()).data().availableQuantity;
   await assertSucceeds(B.runTransaction(async tx=>{const o=B.doc(`orders/${first}`),l=B.doc(`listings/${l1}`);await tx.get(o);const d=(await tx.get(l)).data();tx.update(l,{availableQuantity:d.availableQuantity+1,lastOrderId:first,updatedAt:now()});tx.update(o,{status:'cancelled',updatedAt:now()});}));
   assert.equal((await B.doc(`listings/${l1}`).get()).data().availableQuantity,before+1);
   await age(3,-65000);await assertFails(place(tag+'expiredincrement',l1));
   await age(20,-65000);await assertSucceeds(place(tag+'afterwindow',l1,{reset:true}));assert.equal((await B.doc(quota).get()).data().count,1);
 }finally{try{await seed(db=>db.doc(marker).delete());}finally{await env.cleanup();}}
});
