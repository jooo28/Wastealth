'use strict';
// Only run via the isolated Firestore demo emulator. No live project calls.
const { test } = require('node:test');
const { readFileSync } = require('node:fs');
const { resolve } = require('node:path');
const { randomBytes } = require('node:crypto');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const firebase = require('firebase/compat/app'); require('firebase/compat/firestore');
const id=()=>randomBytes(10).toString('hex');
const TS=firebase.firestore.Timestamp, now=()=>firebase.firestore.FieldValue.serverTimestamp();
test('demo: verified chat writes, revoked/expired peer and sender denial, legacy history preserved', async()=>{
 if(process.env.FIRESTORE_EMULATOR_HOST!=='127.0.0.1:8085') throw Error('Local demo emulator required');
 const env=await initializeTestEnvironment({projectId:'demo-wastealth',firestore:{host:'127.0.0.1',port:8085,rules:readFileSync(resolve(__dirname,'../../firestore.rules'),'utf8')}});
 const a=id(),b=id(),c=id(),chat=id(),loan=id(),listing=id();
 const client=uid=>env.authenticatedContext(uid).firestore(); const A=client(a),B=client(b),C=client(c);
 const seed=fn=>env.withSecurityRulesDisabled(ctx=>fn(ctx.firestore()));
 const verification=(status='approved',validUntil=Date.now()+3600000)=>({status,validUntil:TS.fromMillis(validUntil)});
 const legacy=(db,from,to)=>{const r=db.collection(`conversations/${chat}/messages`).doc(id());return r.set({messageId:r.id,conversationId:chat,senderId:from,receiverId:to,text:'Synthetic message',type:'text',createdAt:now()});};
 const lend=(db,from)=>db.collection(`lending_loans/${loan}/messages`).doc(id()).set({senderId:from,text:'Synthetic loan message',createdAt:now()});
 // Deterministic ID and complete first-message shape, as written by the Flutter client.
 const newChat=(db,from,to)=>{const x=`${listing}_${[from,to].sort().join('_')}`;return db.doc(`conversations/${x}`).set({conversationId:x,buyerId:from,sellerId:to,listingId:listing,participantIds:[from,to],lastMessage:'Hello',lastMessageSenderId:from,lastMessageAt:now(),buyerUnreadCount:0,sellerUnreadCount:1,createdAt:now(),updatedAt:now()});};
 try{
   await seed(async db=>{
     await db.doc(`student_verifications/${a}`).set(verification());await db.doc(`student_verifications/${b}`).set(verification());
     await db.doc(`listings/${listing}`).set({sellerId:b});
     await db.doc(`conversations/${chat}`).set({conversationId:chat,buyerId:a,sellerId:b,participantIds:[a,b],listingId:listing,buyerUnreadCount:0,sellerUnreadCount:0});
     await db.doc(`lending_loans/${loan}`).set({lenderId:a,borrowerId:b,status:'borrowed'});
   });
   await assertSucceeds(legacy(A,a,b));await assertSucceeds(lend(B,b));await assertSucceeds(newChat(A,a,b));
   await assertFails(newChat(C,c,b));await assertFails(legacy(C,c,b));
   await seed(db=>db.doc(`student_verifications/${b}`).set(verification('revoked')));
   await assertFails(legacy(A,a,b));await assertFails(legacy(B,b,a));await assertFails(lend(A,a));await assertFails(lend(B,b));await assertFails(newChat(A,a,b));
   await assertSucceeds(A.collection(`conversations/${chat}/messages`).limit(100).get());
   await assertSucceeds(B.collection(`lending_loans/${loan}/messages`).limit(100).get());
   await assertFails(C.collection(`conversations/${chat}/messages`).limit(100).get());
   await seed(db=>db.doc(`student_verifications/${b}`).set(verification('approved',Date.now()-1000)));
   await assertFails(legacy(A,a,b));await assertFails(lend(A,a));
   await seed(db=>db.doc(`student_verifications/${b}`).set(verification()));
   await assertSucceeds(legacy(A,a,b));await assertSucceeds(lend(A,a));
 }finally{await env.cleanup();}
});
