'use strict';
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');
const {readFileSync}=require('node:fs');
const {resolve}=require('node:path');
const {randomBytes}=require('node:crypto');
const assert=require('node:assert/strict');
const firebase=require('firebase/compat/app');
require('firebase/compat/firestore');
const id=()=>randomBytes(10).toString('hex');
async function main(){
  if(process.env.FIRESTORE_EMULATOR_HOST!=='127.0.0.1:8085')throw Error('Run only via local demo emulator on 127.0.0.1:8085');
  const env=await initializeTestEnvironment({projectId:'demo-wastealth',firestore:{host:'127.0.0.1',port:8085,rules:readFileSync(resolve(__dirname,'../../firestore.rules'),'utf8')}});
  const a=id(),b=id(),c=id(),u=id();
  const auth=x=>env.authenticatedContext(x,{auth_time:Math.floor(Date.now()/1000)-5}).firestore();
  const A=auth(a),B=auth(b),C=auth(c),U=auth(u),G=env.unauthenticatedContext().firestore();
  const now=()=>firebase.firestore.FieldValue.serverTimestamp();
  const t=(db,k,s)=>db.collection('campus_conversations').doc(`${k}_${s}`);
  const envelope=(k,s,sender,mid,over={})=>({kind:k,sourceId:s,participantIds:[a,b],lastMessageId:mid,lastMessage:'Synthetic test message',lastSenderId:sender,lastMessageAt:now(),...over});
  const msg=(sender,over={})=>({senderId:sender,text:'Synthetic test message',createdAt:now(),...over});
  const send=(db,k,s,sender,over={},mOver={},mid=id())=>{const thread=t(db,k,s),batch=db.batch();batch.set(thread,envelope(k,s,sender,mid,over));batch.set(thread.collection('messages').doc(mid),msg(sender,mOver));return batch.commit();};
  const seed=async(fn)=>env.withSecurityRulesDisabled(ctx=>fn(ctx.firestore()));
  const swap=id(),campus=id(),kit=id(),lost=id(),found=id(),sos=id(),unselected=id(),missing=id(),other=id(),loan=id(),legacy=`${id()}_legacy`;
  let count=0;const check=async(label,fn)=>{await fn();console.log(`PASS ${++count}: ${label}`);};
  try{
    await seed(async db=>{
      for(const uid of [a,b,c])await db.collection('student_verifications').doc(uid).set({status:'approved',validUntil:firebase.firestore.Timestamp.fromMillis(Date.now()+3600000)});
      await db.collection('swap_offers').doc(swap).set({ownerId:a,proposerId:b,status:'pending'});
      await db.collection('swap_offers').doc(other).set({ownerId:a,proposerId:c,status:'pending'});
      await db.collection('swap_offers').doc(legacy).set({ownerId:a,proposerId:b,status:'pending'});
      await db.collection('campus_posts').doc(campus).set({ownerId:a,selectedUid:b,kind:'giveaway',status:'reserved'});
      for(const [key,kind] of [[kit,'kit'],[lost,'lost'],[found,'found']])await db.collection('campus_posts').doc(key).set({ownerId:a,selectedUid:b,kind,status:'reserved'});
      await db.collection('campus_posts').doc(unselected).set({ownerId:a,selectedUid:'',kind:'lost',status:'open'});
      await db.collection('campus_sos').doc(sos).set({ownerId:a,selectedUid:b,status:'selected'});
      await db.collection('lending_loans').doc(loan).set({lenderId:a,borrowerId:b,status:'pending'});
    });
    await check('Guest cannot start chat',()=>assertFails(send(G,'swap',swap,a)));
    await check('Unverified outsider cannot start chat',()=>assertFails(send(U,'swap',swap,u)));
    await check('Verified outsider cannot start chat',()=>assertFails(send(C,'swap',swap,c)));
    await check('Missing source denied',()=>assertFails(send(A,'swap',missing,a)));
    await check('Wrong participant list denied',()=>assertFails(send(A,'swap',other,a)));
    await check('Non-selected campus claimant cannot open thread',()=>assertFails(send(A,'campus',unselected,a)));
    await check('Fake sender denied',()=>assertFails(send(A,'swap',swap,b)));
    await check('Forged preview denied',()=>assertFails(send(A,'swap',swap,a,{lastMessage:'fake'})));
    await check('Preview without message denied',()=>assertFails(t(A,'swap',swap).set(envelope('swap',swap,a,id()))));
    await check('Message without thread denied',()=>assertFails(t(A,'swap',swap).collection('messages').doc(id()).set(msg(a))));
    await check('Initial empty bounded inbox query works',async()=>{const s=await assertSucceeds(A.collection('campus_conversations').where('participantIds','array-contains',a).limit(40).get());assert.equal(s.size,0);});
    await check('Owner can directly observe absent canonical thread',async()=>{const s=await assertSucceeds(t(A,'swap',swap).get());assert.equal(s.exists,false);});
    await check('Peer can directly observe absent canonical thread',async()=>{const s=await assertSucceeds(t(B,'swap',swap).get());assert.equal(s.exists,false);});
    await check('Verified outsider cannot get absent thread',()=>assertFails(t(C,'swap',swap).get()));
    await check('Unverified outsider cannot get absent thread',()=>assertFails(t(U,'swap',swap).get()));
    await check('Guest cannot get absent thread',()=>assertFails(t(G,'swap',swap).get()));
    await check('Absent source cannot authorize a thread get',()=>assertFails(t(A,'swap',missing).get()));
    await check('Malformed thread kind cannot authorize a get',()=>assertFails(t(A,'invalid',swap).get()));
    await check('Non-selected campus post cannot authorize absent thread',()=>assertFails(t(A,'campus',unselected).get()));
    await check('Source ID containing underscores remains supported',async()=>{const s=await assertSucceeds(t(A,'swap',legacy).get());assert.equal(s.exists,false);});
    await check('Atomic first swap message allowed',()=>assertSucceeds(send(A,'swap',swap,a)));
    await check('Counterparty receives thread',()=>assertSucceeds(t(B,'swap',swap).get()));
    await check('Outsider cannot read thread',()=>assertFails(t(C,'swap',swap).get()));
    await check('Guest cannot read thread',()=>assertFails(t(G,'swap',swap).get()));
    await check('Own bounded inbox query allowed',()=>assertSucceeds(B.collection('campus_conversations').where('participantIds','array-contains',b).limit(40).get()));
    await check('Direct get of existing thread returns canonical participants',async()=>{const s=await assertSucceeds(t(B,'swap',swap).get());assert.deepEqual(s.data().participantIds,[a,b]);});
    await check('Unbounded inbox denied',()=>assertFails(B.collection('campus_conversations').where('participantIds','array-contains',b).get()));
    await check('Unfiltered inbox denied',()=>assertFails(B.collection('campus_conversations').limit(40).get()));
    await check('Outsider querying another inbox denied',()=>assertFails(C.collection('campus_conversations').where('participantIds','array-contains',b).limit(40).get()));
    await check('Peer can reply atomically',()=>assertSucceeds(send(B,'swap',swap,b)));
    await check('Both real messages readable',async()=>{const s=await assertSucceeds(t(A,'swap',swap).collection('messages').orderBy('createdAt','desc').limit(100).get());assert.equal(s.size,2);});
    await check('Outsider message listing denied',()=>assertFails(t(C,'swap',swap).collection('messages').limit(100).get()));
    await check('Unbounded message listing denied',()=>assertFails(t(A,'swap',swap).collection('messages').get()));
    const thread=(await t(A,'swap',swap).get()).data();const mid=thread.lastMessageId;
    await check('Message mutation denied',()=>assertFails(t(B,'swap',swap).collection('messages').doc(mid).update({text:'changed'})));
    await check('Message deletion denied',()=>assertFails(t(B,'swap',swap).collection('messages').doc(mid).delete()));
    await check('Thread deletion denied',()=>assertFails(t(A,'swap',swap).delete()));
    await check('Last message replay denied',()=>assertFails(send(B,'swap',swap,b,{}, {},mid)));
    await check('Member cannot change participant list',()=>assertFails(send(A,'swap',swap,a,{participantIds:[a,c]})));
    await check('Empty message denied',()=>assertFails(send(A,'swap',swap,a,{lastMessage:''},{text:''})));
    const long='x'.repeat(2001);
    await check('Oversized message denied',()=>assertFails(send(A,'swap',swap,a,{lastMessage:long},{text:long})));
    await check('Extra notification field denied',()=>assertFails(send(A,'swap',swap,a,{notification:'fake'})));
    const read=(db,user)=>t(db,'swap',swap).collection('read_state').doc(user);
    await check('Own read timestamp accepted',()=>assertSucceeds(read(A,a).set({readAt:thread.lastMessageAt})));
    await check('Own read timestamp readable',()=>assertSucceeds(read(A,a).get()));
    await check('Peer cannot read private read state',()=>assertFails(read(B,a).get()));
    await check('Peer cannot mark other participant read',()=>assertFails(read(B,a).set({readAt:thread.lastMessageAt})));
    await check('Future read timestamp denied',()=>assertFails(read(A,a).set({readAt:firebase.firestore.Timestamp.fromMillis(Date.now()+3600000)})));
    await check('Read timestamp rollback denied',()=>assertFails(read(A,a).set({readAt:firebase.firestore.Timestamp.fromMillis(0)})));
    await check('Selected campus chat succeeds',()=>assertSucceeds(send(B,'campus',campus,b)));
    await check('Selected starter kit chat succeeds',()=>assertSucceeds(send(A,'campus',kit,a)));
    await check('Selected lost item chat succeeds',()=>assertSucceeds(send(B,'campus',lost,b)));
    await check('Selected found item chat succeeds',()=>assertSucceeds(send(A,'campus',found,a)));
    await check('Selected SOS chat succeeds',()=>assertSucceeds(send(A,'sos',sos,a)));
    await check('Swap participant history query succeeds',()=>assertSucceeds(B.collection('swap_offers').where('proposerId','==',b).limit(30).get()));
    await check('Borrower history query returns own loan',async()=>{const s=await assertSucceeds(B.collection('lending_loans').where('borrowerId','==',b).limit(30).get());assert.deepEqual(s.docs.map(d=>d.id),[loan]);});
    await check('Lender history query returns own loan',async()=>{const s=await assertSucceeds(A.collection('lending_loans').where('lenderId','==',a).limit(30).get());assert.deepEqual(s.docs.map(d=>d.id),[loan]);});
    await check('Guest loan history denied',()=>assertFails(G.collection('lending_loans').where('borrowerId','==',b).limit(30).get()));
    await check('Unfiltered loan history denied',()=>assertFails(A.collection('lending_loans').limit(30).get()));
    await check('Outsider cannot query another lender history',()=>assertFails(C.collection('lending_loans').where('lenderId','==',a).limit(30).get()));
    await check('Outsider cannot query another borrower history',()=>assertFails(C.collection('lending_loans').where('borrowerId','==',b).limit(30).get()));
    await check('Own empty loan history query works',async()=>{const s=await assertSucceeds(C.collection('lending_loans').where('borrowerId','==',c).limit(30).get());assert.equal(s.size,0);});
    await check('Campus selected history query succeeds',()=>assertSucceeds(B.collection('campus_posts').where('selectedUid','==',b).limit(30).get()));
    await check('SOS selected history query succeeds',()=>assertSucceeds(B.collection('campus_sos').where('selectedUid','==',b).limit(30).get()));
    await check('Cannot use loan ID as swap context',()=>assertFails(send(A,'swap',loan,a)));
    await check('Original lending messages still writable',()=>assertSucceeds(A.collection('lending_loans').doc(loan).collection('messages').doc(id()).set(msg(a))));
    await check('Original lending outsider read denied',()=>assertFails(C.collection('lending_loans').doc(loan).collection('messages').limit(10).get()));
    await check('Client cannot forge notification',()=>assertFails(A.collection('notifications').doc(id()).set({userId:b,isRead:false,createdAt:now()})));
    // Cursor regression: use dedicated accounts so earlier exact-count tests
    // and the existing demo data do not change the expected page lengths.
    const pageOwner=id(),pagePeer=id(),pageOutsider=id();
    const P=auth(pageOwner),Q=auth(pagePeer),X=auth(pageOutsider);
    const fp=firebase.firestore.FieldPath.documentId();
    const prefix=id();
    await seed(async db=>{
      const batch=db.batch();
      for(const uid of [pageOwner,pagePeer,pageOutsider])batch.set(db.doc(`student_verifications/${uid}`),{status:'approved',validUntil:firebase.firestore.Timestamp.fromMillis(Date.now()+3600000)});
      for(let i=0;i<35;i++){
        const key=prefix+String(i).padStart(2,'0');
        batch.set(db.doc(`campus_conversations/swap_${key}`),{participantIds:[pageOwner,pagePeer],kind:'swap',sourceId:key});
        batch.set(db.doc(`swap_offers/${key}`),{ownerId:pageOwner,proposerId:pagePeer,status:'pending'});
        batch.set(db.doc(`lending_loans/${key}`),{lenderId:pageOwner,borrowerId:pagePeer,status:'pending'});
        batch.set(db.doc(`orders/${key}`),{buyerId:pageOwner,sellerId:pagePeer,status:'pending'});
        batch.set(db.doc(`campus_posts/${key}`),{ownerId:pageOwner,selectedUid:pagePeer,kind:'giveaway',status:'reserved'});
        batch.set(db.doc(`campus_sos/${key}`),{ownerId:pageOwner,selectedUid:pagePeer,status:'selected'});
      }
      await batch.commit();
    });
    async function verifyCursor(query,size){
      const first=await assertSucceeds(query.limit(size).get());assert.equal(first.size,size);
      const next=await assertSucceeds(query.startAfter(first.docs.at(-1)).limit(size).get());
      assert.equal(next.size,35-size);
      assert.equal(new Set([...first.docs,...next.docs].map(d=>d.id)).size,35);
      const previous=await assertSucceeds(query.limit(size).get());
      assert.deepEqual(previous.docs.map(d=>d.id),first.docs.map(d=>d.id));
    }
    const inbox=(client,uid)=>client.collection('campus_conversations').where('participantIds','array-contains',uid).orderBy(fp);
    await check('Campus inbox cursor reaches all 35 threads',()=>verifyCursor(inbox(P,pageOwner),30));
    await check('Campus inbox cursor rejects outsider',()=>assertFails(inbox(X,pageOwner).limit(30).get()));
    for(const [collection,left,right] of [['orders','buyerId','sellerId'],['lending_loans','lenderId','borrowerId'],['swap_offers','ownerId','proposerId'],['campus_posts','ownerId','selectedUid'],['campus_sos','ownerId','selectedUid']]){
      const role=(client,field,uid)=>client.collection(collection).where(field,'==',uid).orderBy(fp);
      await check(`${collection} first role cursor reaches older records`,()=>verifyCursor(role(P,left,pageOwner),20));
      await check(`${collection} second role cursor reaches older records`,()=>verifyCursor(role(Q,right,pagePeer),30));
      // Campus posts and SOS are intentionally public to approved students.
      if(!['campus_posts','campus_sos'].includes(collection))await check(`${collection} private cursor rejects outsider`,()=>assertFails(role(X,left,pageOwner).limit(20).get()));
    }
    await seed(db=>db.collection('student_verifications').doc(b).update({status:'revoked'}));
    await check('Revoked student cannot send',()=>assertFails(send(B,'swap',swap,b)));
    await check('Verified peer cannot send to revoked student',()=>assertFails(send(A,'swap',swap,a)));
    await check('Revoked student cannot list inbox',()=>assertFails(B.collection('campus_conversations').where('participantIds','array-contains',b).limit(40).get()));
    await check('Revoked participant blocks detailed message access',()=>assertFails(t(A,'swap',swap).collection('messages').limit(100).get()));
    console.log(`All ${count} communication security checks passed`);
  }finally{await env.cleanup();}
}
main().catch(e=>{console.error(e);process.exitCode=1;});
