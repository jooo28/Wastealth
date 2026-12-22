'use strict';
const {test}=require('node:test');
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');
const {readFileSync}=require('node:fs');const {resolve}=require('node:path');
const {randomBytes}=require('node:crypto');
const firebase=require('firebase/compat/app');require('firebase/compat/firestore');
const id=()=>randomBytes(10).toString('hex'),now=()=>firebase.firestore.FieldValue.serverTimestamp(),ts=ms=>firebase.firestore.Timestamp.fromMillis(ms);
test('demo: staged interaction quota covers swap, loans, claims and SOS replies',async()=>{
 if(process.env.FIRESTORE_EMULATOR_HOST!=='127.0.0.1:8085')throw Error('Local demo emulator required');
 const env=await initializeTestEnvironment({projectId:'demo-wastealth',firestore:{host:'127.0.0.1',port:8085,rules:readFileSync(resolve(__dirname,'../../firestore.rules'),'utf8')}});
 const a=id(),b=id(),c=id(),target=id(),target2=id(),sos=id(),itemA=id(),itemB=id();
 const A=env.authenticatedContext(a,{auth_time:Math.floor(Date.now()/1000)-5}).firestore();
 const B=env.authenticatedContext(b,{auth_time:Math.floor(Date.now()/1000)-5}).firestore();
 const marker='runtime_controls/interaction_quota_v1',q=`interaction_write_quota/${a}`;
 const seed=fn=>env.withSecurityRulesDisabled(ctx=>fn(ctx.firestore()));
 const age=ms=>seed(db=>db.doc(q).set({kind:'claim',targetId:id(),createdAt:ts(Date.now()+ms)}));
 const claim=(db,t,u)=>db.doc(`campus_posts/${t}/claims/${u}`);
 const offer=(db,t,u)=>db.doc(`campus_sos/${t}/offers/${u}`);
 const claimData=u=>({applicantId:u,answer:'Synthetic response',active:true,createdAt:now(),updatedAt:now()});
 const swapData=()=>({ownerId:b,proposerId:a,ownerItem:itemB,proposerItem:itemA,cash:0,payer:'none',note:'Synthetic offer',revision:1,turnUid:b,status:'pending',ownerConfirmed:false,proposerConfirmed:false,createdAt:now(),updatedAt:now()});
 const commit=(kind,t,ref,data,{attach=true,quotaOwner=a,quotaTarget=t,extra}={})=>{const batch=A.batch();batch.set(ref,data);if(attach)batch.set(A.doc(`interaction_write_quota/${quotaOwner}`),{kind,targetId:quotaTarget,createdAt:now()});if(extra)batch.set(extra,claimData(a));return batch.commit();};
 try{
  await seed(async db=>{
   await db.doc(marker).delete();
   for(const u of [a,b,c])await db.doc(`student_verifications/${u}`).set({status:'approved',validUntil:ts(Date.now()+3600000)});
   for(const t of [target,target2])await db.doc(`campus_posts/${t}`).set({ownerId:b,status:'open',kind:'giveaway'});
   await db.doc(`campus_sos/${sos}`).set({ownerId:b,status:'open',expiresAt:ts(Date.now()+3600000)});
   for(const [i,u] of [[itemA,a],[itemB,b]])await db.doc(`swap_items/${i}`).set({ownerId:u,status:'open',swapId:''});
  });
  const legacy=id();await seed(db=>db.doc(`campus_posts/${legacy}`).set({ownerId:b,status:'open',kind:'giveaway'}));
  await assertSucceeds(claim(A,legacy,a).set(claimData(a)));
  await assertFails(A.doc(marker).set({version:1}));
  await seed(db=>db.doc(marker).set({version:1}));
  await assertFails(claim(A,target,a).set(claimData(a)));
  await assertFails(commit('claim',target,claim(A,target,a),claimData(a),{quotaOwner:b}));
  await assertFails(commit('claim',target,claim(A,target,a),claimData(a),{quotaTarget:target2}));
  await assertFails(commit('claim',target,claim(A,target,a),claimData(a),{extra:claim(A,target2,a)}));
  await assertSucceeds(commit('claim',target,claim(A,target,a),claimData(a)));
  await age(60000);
  await assertFails(commit('help',sos,offer(A,sos,a),{helperId:a,note:'Synthetic help',createdAt:now()}));
  await age(-60000);
  await assertFails(offer(A,sos,a).set({helperId:a,note:'Synthetic help',createdAt:now()}));
  await assertSucceeds(commit('help',sos,offer(A,sos,a),{helperId:a,note:'Synthetic help',createdAt:now()}));
  await age(-60000);
  const sid=id();await assertFails(A.doc(`swap_offers/${sid}`).set(swapData()));
  await assertSucceeds(commit('swap',sid,A.doc(`swap_offers/${sid}`),swapData()));
  // The same marker also protects a new atomic loan request; cancellations
  // and returns retain the original transaction rules and are not throttled.
  const lendId=id(),loanId=id();
  await seed(db=>db.doc(`lending_items/${lendId}`).set({ownerId:b,title:'Calculator',description:'Synthetic item',condition:'good',location:'Campus',maxDays:7,imageUrl:'',wantedId:'',activeLoanId:'',available:true,createdAt:now(),updatedAt:now()}));
  const loan=(withQuota,quotaOwner=a)=>{const batch=A.batch();batch.set(A.doc(`lending_loans/${loanId}`),{itemId:lendId,title:'Calculator',lenderId:b,borrowerId:a,days:3,maxDays:7,reason:'Study',status:'pending',createdAt:now(),updatedAt:now(),receivedAt:null,requestedDays:0,confirmation:''});batch.update(A.doc(`lending_items/${lendId}`),{activeLoanId:loanId,updatedAt:now()});batch.set(A.doc(`lending_borrower_locks/${a}`),{loanId});if(withQuota)batch.set(A.doc(`interaction_write_quota/${quotaOwner}`),{kind:'loan',targetId:loanId,createdAt:now()});return batch.commit();};
  await age(60000);await assertFails(loan(true));
  await age(-60000);await assertFails(loan(false));await assertFails(loan(true,b));
  await assertSucceeds(loan(true));
  await assertFails(A.doc(q).delete());await assertFails(B.doc(q).get());
  await age(-60000);
  await assertFails(A.doc(q).set({kind:'claim',targetId:target,createdAt:now()}));
  await seed(db=>db.doc(marker).delete());
  await assertSucceeds(claim(A,target2,a).set(claimData(a)));
 }finally{try{await seed(db=>db.doc(marker).delete());}finally{await env.cleanup();}}
});
