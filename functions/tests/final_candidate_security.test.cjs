'use strict';
// Isolated demo project only. No production reads, writes or deployments.
const {test}=require('node:test');const {readFileSync}=require('node:fs');const {resolve}=require('node:path');const {randomBytes}=require('node:crypto');
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');
const firebase=require('firebase/compat/app');require('firebase/compat/firestore');
const id=()=>randomBytes(10).toString('hex');
const now=()=>firebase.firestore.FieldValue.serverTimestamp();
const TS=firebase.firestore.Timestamp;
test('demo: staged global message quota, private deletion intake and cosmetic flags',async()=>{
 if(process.env.FIRESTORE_EMULATOR_HOST!=='127.0.0.1:8085')throw Error('Local demo emulator required');
 const env=await initializeTestEnvironment({projectId:'demo-wastealth',firestore:{host:'127.0.0.1',port:8085,rules:readFileSync(resolve(__dirname,'../../firestore.rules'),'utf8')}});
 const a=id(),b=id(),c=id(),chat=id(),loan=id(),source=id(),thread=`swap_${source}`;
 const user=(u,age=5)=>env.authenticatedContext(u,{auth_time:Math.floor(Date.now()/1000)-age}).firestore();
 const A=user(a),B=user(b),C=user(c),guest=env.unauthenticatedContext().firestore();
 const seed=fn=>env.withSecurityRulesDisabled(ctx=>fn(ctx.firestore()));
 const quota=(db,uid,kind,threadId,messageId,batch)=>batch.set(db.doc(`chat_write_quota/${uid}`),{kind,threadId,messageId,sentAt:now()});
 const market=(db,from,to,attach=true,wrong=false)=>{const mid=id(),batch=db.batch();batch.set(db.doc(`conversations/${chat}/messages/${mid}`),{messageId:mid,conversationId:chat,senderId:from,receiverId:to,text:'Synthetic market message',type:'text',createdAt:now()});if(attach)quota(db,from,'market',chat,wrong?id():mid,batch);return batch.commit();};
 const lend=(db,from,attach=true)=>{const mid=id(),batch=db.batch();batch.set(db.doc(`lending_loans/${loan}/messages/${mid}`),{senderId:from,text:'Synthetic loan message',createdAt:now()});if(attach)quota(db,from,'loan',loan,mid,batch);return batch.commit();};
 const context=(db,from)=>{const mid=id(),batch=db.batch();batch.set(db.doc(`campus_conversations/${thread}`),{kind:'swap',sourceId:source,participantIds:[a,b],lastMessageId:mid,lastMessage:'Synthetic context message',lastSenderId:from,lastMessageAt:now()});batch.set(db.doc(`campus_conversations/${thread}/messages/${mid}`),{senderId:from,text:'Synthetic context message',createdAt:now()});quota(db,from,'context',thread,mid,batch);return batch.commit();};
 try{
  await seed(async db=>{
   await db.doc('runtime_controls/chat_quota_v1').delete();
   for(const u of [a,b])await db.doc(`student_verifications/${u}`).set({status:'approved',validUntil:TS.fromMillis(Date.now()+3600000)});
   await db.doc(`conversations/${chat}`).set({buyerId:a,sellerId:b,participantIds:[a,b]});
   await db.doc(`lending_loans/${loan}`).set({lenderId:a,borrowerId:b,status:'borrowed'});
   await db.doc(`swap_offers/${source}`).set({ownerId:a,proposerId:b,status:'pending'});
  });
  // No forced cutover: old clients remain compatible before the marker exists.
  await assertSucceeds(market(A,a,b,false));
  await assertFails(A.doc('runtime_controls/chat_quota_v1').set({enabled:true}));
  await seed(db=>db.doc('runtime_controls/chat_quota_v1').set({version:1}));
  await assertFails(market(A,a,b,false));await assertFails(market(A,a,b,true,true));
  await assertFails(lend(A,a,false));
  await assertSucceeds(market(A,a,b));
  // Future server timestamp seeded to avoid a flaky wall-clock race between tests.
  await seed(db=>db.doc(`chat_write_quota/${a}`).set({kind:'market',threadId:chat,messageId:id(),sentAt:TS.fromMillis(Date.now()+60000)}));
  await assertFails(lend(A,a));await assertFails(context(A,a));
  await assertFails(A.doc(`chat_write_quota/${a}`).delete());
  await assertFails(C.doc(`chat_write_quota/${a}`).get());
  await assertSucceeds(lend(B,b));
  await seed(db=>db.doc(`chat_write_quota/${a}`).update({sentAt:TS.fromMillis(Date.now()-60000)}));
  await assertSucceeds(context(A,a));
  await assertFails(market(C,c,a));
  await seed(db=>db.doc('runtime_controls/chat_quota_v1').delete());
  await assertSucceeds(lend(A,a,false));
  // Unverified account may request removal, but fresh Firebase authentication is required.
  const req=uid=>`account_deletion_requests/${uid}`;
  const data=()=>({status:'pending',requestedAt:now()});
  await assertFails(guest.doc(req(c)).set(data()));await assertFails(A.doc(req(c)).set(data()));
  await assertFails(user(c,600).doc(req(c)).set(data()));
  await assertFails(C.doc(req(c)).set({...data(),email:'synthetic@example.test'}));
  await assertSucceeds(C.doc(req(c)).set(data()));await assertSucceeds(C.doc(req(c)).get());
  await assertFails(C.doc(req(c)).update({status:'complete'}));await assertFails(A.doc(req(c)).get());
  await assertFails(C.collection('account_deletion_requests').get());
  await seed(db=>db.doc('runtime_ui_flags/current').set({version:1,workspaceHaptics:false,notificationSwipe:false}));
  await assertSucceeds(A.doc('runtime_ui_flags/current').get());await assertFails(guest.doc('runtime_ui_flags/current').get());
  await assertFails(A.collection('runtime_ui_flags').get());await assertFails(A.doc('runtime_ui_flags/current').update({workspaceHaptics:true}));
 }finally{
  await seed(async db=>{await db.doc('runtime_controls/chat_quota_v1').delete();await db.doc('runtime_ui_flags/current').delete();});
  await env.cleanup();
 }
});
