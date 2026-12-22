'use strict';
// Synthetic demo records only. No Admin SDK or remote project.
const {test}=require('node:test');
const assert=require('node:assert/strict');
const {randomBytes}=require('node:crypto');
const {readFileSync}=require('node:fs');
const {resolve}=require('node:path');
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');
const firebase=require('firebase/compat/app');require('firebase/compat/firestore');
const id=()=>randomBytes(10).toString('hex');
const now=()=>firebase.firestore.FieldValue.serverTimestamp();
const TS=firebase.firestore.Timestamp;
const channels=['listings','lending_items','swap_items','campus_posts','lending_wanted'];
const shapes={
 listings:(uid,id)=>({listingId:id,sellerId:uid,sellerName:'Synthetic Seller',title:'Synthetic sale',category:'Paper',description:'Test item',quantity:1,initialQuantity:1,availableQuantity:1,unit:'piece',price:100,priceType:'unit',condition:'Used',location:'Campus',negotiable:false,pickupAvailable:true,deliveryAvailable:false,imageUrls:['https://res.cloudinary.com/amt41zp1/image/upload/v1700000000/wastealth_public_0123456789abcdef0123456789abcdef.jpg'],status:'active',createdAt:now(),updatedAt:now()}),
 lending_items:u=>({ownerId:u,title:'Synthetic loan',description:'Test item',condition:'good',location:'Campus',maxDays:5,imageUrl:'',wantedId:'',activeLoanId:'',available:true,createdAt:now(),updatedAt:now()}),
 swap_items:u=>({ownerId:u,title:'Synthetic swap',description:'Test item',wanted:'Book',condition:'good',location:'Campus',imageUrl:'',estimatedValue:100,status:'open',swapId:'',createdAt:now(),updatedAt:now()}),
 campus_posts:u=>({ownerId:u,kind:'giveaway',title:'Synthetic campus item',description:'Test item',location:'Campus',department:'',question:'',price:0,status:'open',selectedUid:'',createdAt:now(),updatedAt:now()}),
 lending_wanted:u=>({ownerId:u,title:'Synthetic need',description:'Test item',days:2,open:true,createdAt:now(),updatedAt:now()})
};
test('demo: cross-channel publication quota binds one new record, account and server time',async()=>{
 if(process.env.FIRESTORE_EMULATOR_HOST!=='127.0.0.1:8085')throw Error('Local demo emulator required');
 const env=await initializeTestEnvironment({projectId:'demo-wastealth',firestore:{host:'127.0.0.1',port:8085,rules:readFileSync(resolve(__dirname,'../../firestore.rules'),'utf8')}});
 const a=id(),b=id(),c=id();
 const auth=(u,age=5)=>env.authenticatedContext(u,{auth_time:Math.floor(Date.now()/1000)-age}).firestore();
 const A=auth(a),B=auth(b),C=auth(c),guest=env.unauthenticatedContext().firestore();
 const seed=fn=>env.withSecurityRulesDisabled(ctx=>fn(ctx.firestore()));
 const marker='runtime_controls/publication_quota_v1';
 const quota=u=>`publication_write_quota/${u}`;
 const q=(channel,targetId)=>({channel,targetId,publishedAt:now()});
 const publish=(db,u,channel,{target=id(),attach=true,quotaOwner=u,quotaChannel=channel,quotaTarget=target,extra=null}={})=>{
   const batch=db.batch();batch.set(db.doc(`${channel}/${target}`),shapes[channel](u,target));
   if(attach)batch.set(db.doc(quota(quotaOwner)),q(quotaChannel,quotaTarget));
   if(extra){const x=id();batch.set(db.doc(`${extra}/${x}`),shapes[extra](u,x));}
   return batch.commit();
 };
 const ageQuota=(u,ms)=>seed(db=>db.doc(quota(u)).set({channel:'listings',targetId:id(),publishedAt:TS.fromMillis(Date.now()+ms)}));
 try{
   await seed(async db=>{
     await db.doc(marker).delete();
     for(const u of [a,b])await db.doc(`student_verifications/${u}`).set({status:'approved',validUntil:TS.fromMillis(Date.now()+3600000)});
   });
   await assertSucceeds(publish(A,a,'listings',{attach:false}));
   await assertFails(A.doc(marker).set({version:1}));
   await seed(db=>db.doc(marker).set({version:1}));
   for(const channel of channels){
     await assertFails(publish(A,a,channel,{attach:false}));
     await ageQuota(a,-60000);
     await assertSucceeds(publish(A,a,channel));
   }
   await ageQuota(a,60000); // deterministic cooldown failure regardless of CI timing
   const blocked=id();await assertFails(publish(A,a,'swap_items',{target:blocked}));
   assert.equal((await A.doc(`swap_items/${blocked}`).get()).exists,false);
   await assertSucceeds(publish(B,b,'campus_posts')); // independent account
   await ageQuota(a,-60000);
   await assertFails(publish(A,a,'lending_items',{quotaTarget:id()}));
   await assertFails(publish(A,a,'lending_items',{quotaChannel:'listings'}));
   await assertFails(publish(A,a,'lending_items',{quotaOwner:b}));
   await assertFails(publish(A,a,'lending_items',{extra:'swap_items'}));
   await assertFails(A.doc(quota(a)).set(q('listings',id())));
   await assertFails(A.doc(quota(a)).set(q('users',id())));
   await assertFails(A.doc(quota(a)).delete());
   await assertFails(B.doc(quota(a)).get());
   await assertFails(publish(C,c,'lending_wanted'));
   await assertFails(publish(guest,a,'listings'));
   await assertFails(publish(auth(a,600),a,'listings'));
   const old=id();await assertSucceeds(publish(A,a,'listings',{target:old}));
   await ageQuota(a,-60000);
   await assertFails(A.doc(quota(a)).set(q('listings',old)));
   await seed(db=>db.doc(marker).delete());
   await assertSucceeds(publish(A,a,'lending_wanted',{attach:false}));
 }finally{
   try{await seed(db=>db.doc(marker).delete());}finally{await env.cleanup();}
 }
});
