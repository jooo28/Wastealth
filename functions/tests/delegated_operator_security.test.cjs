'use strict';
const {test}=require('node:test');const {readFileSync}=require('node:fs');const {resolve}=require('node:path');const {randomBytes}=require('node:crypto');
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');const firebase=require('firebase/compat/app');require('firebase/compat/firestore');
const now=()=>firebase.firestore.FieldValue.serverTimestamp();const TS=firebase.firestore.Timestamp;
test('demo: delegated role isolation, revocation and atomic private case audit',async()=>{
 if(process.env.FIRESTORE_EMULATOR_HOST!=='127.0.0.1:8085')throw Error('Local demo emulator required');
 const env=await initializeTestEnvironment({projectId:'demo-wastealth',firestore:{host:'127.0.0.1',port:8085,rules:readFileSync(resolve(__dirname,'../../firestore.rules'),'utf8')}});
 const [reporter,moderator,privacy,outsider,expired]=Array.from({length:5},()=>randomBytes(10).toString('hex'));const cid=`student_${outsider}`;
 const client=(uid,age=2)=>env.authenticatedContext(uid,{auth_time:Math.floor(Date.now()/1000)-age}).firestore();const M=client(moderator),P=client(privacy),R=client(reporter),O=client(outsider),E=client(expired),G=env.unauthenticatedContext().firestore();
 const seed=fn=>env.withSecurityRulesDisabled(ctx=>fn(ctx.firestore()));const marker='runtime_controls/delegated_ops_v1';const role=u=>`operator_roles/${u}`;const casePath=`moderation_cases/${reporter}/moderation_case_entries/${cid}`;const req=`account_deletion_requests/${reporter}`;const review=`account_removal_reviews/${reporter}`;
 const assign=(db,u,r,expiry=Date.now()+3600000)=>db.doc(role(u)).set({role:r,enabled:true,expiresAt:TS.fromMillis(expiry)});
 const audit=(db,u,prev,next,extra={})=>({operatorUid:u,previousStatus:prev,nextStatus:next,note:'Synthetic decision',createdAt:now(),...extra});
 const transition=(db,u,prev,next,extra={},changes={})=>{const b=db.batch();b.update(db.doc(casePath),{status:next,reviewedAt:now(),...changes});b.set(db.doc(`${casePath}/operator_decisions/${next}`),audit(db,u,prev,next,extra));return b.commit();};
 try{
  await seed(async db=>{await db.doc(marker).delete();await assign(db,moderator,'moderator');await assign(db,privacy,'privacy_reviewer');await assign(db,expired,'moderator',Date.now()-10000);await db.doc(casePath).set({kind:'student',targetId:outsider,category:'spam',reason:'Synthetic report',status:'pending',createdAt:TS.now()});await db.doc(req).set({status:'pending',requestedAt:TS.now()});});
  await assertFails(M.doc(casePath).get());await assertSucceeds(R.doc(casePath).get());
  await seed(db=>db.doc(marker).set({version:1}));
  await assertFails(O.doc(role(outsider)).set({role:'moderator',enabled:true,expiresAt:TS.fromMillis(Date.now()+3600000)}));await assertFails(M.doc(role(moderator)).get());
  await assertFails(G.doc(casePath).get());await assertFails(E.doc(casePath).get());await assertFails(client(moderator,600).doc(casePath).get());await assertFails(P.doc(casePath).get());await assertSucceeds(M.doc(casePath).get());
  await assertFails(M.doc(casePath).update({status:'resolved',reviewedAt:now()}));await assertFails(M.doc(`${casePath}/operator_decisions/resolved`).set(audit(M,moderator,'pending','resolved')));
  await assertFails(transition(M,moderator,'pending','reviewing',{operatorUid:outsider}));await assertFails(transition(M,moderator,'pending','reviewing',{}, {reason:'forged'}));await assertFails(transition(R,reporter,'pending','reviewing'));
  await assertSucceeds(transition(M,moderator,'pending','reviewing'));await assertFails(R.doc(`${casePath}/operator_decisions/reviewing`).get());await assertSucceeds(M.doc(`${casePath}/operator_decisions/reviewing`).get());await assertFails(M.doc(`${casePath}/operator_decisions/reviewing`).delete());
  await seed(db=>db.doc(role(moderator)).update({enabled:false}));await assertFails(transition(M,moderator,'reviewing','resolved'));
  await seed(db=>assign(db,moderator,'moderator'));await assertSucceeds(transition(M,moderator,'reviewing','resolved'));await assertFails(transition(M,moderator,'resolved','reviewing'));
  await assertFails(M.doc(req).get());await assertFails(O.doc(req).get());await assertSucceeds(P.doc(req).get());await assertFails(P.collection('account_deletion_requests').get());await assertSucceeds(P.collection('account_deletion_requests').limit(25).get());
  const requestTimestamp=(await P.doc(req).get()).data().requestedAt;
  const reviewData={operatorUid:privacy,status:'manual_followup_required',reviewedAt:now(),requestTimestamp};
  await assertFails(P.doc(review).set({...reviewData,requestTimestamp:TS.fromMillis(0)}));await assertFails(O.doc(review).set(reviewData));await assertFails(P.doc(review).set({...reviewData,status:'deleted'}));await assertFails(P.doc(req).delete());await assertSucceeds(P.doc(review).set(reviewData));await assertFails(P.doc(review).set(reviewData));await assertFails(R.doc(review).get());
  await seed(db=>db.doc(marker).delete());await assertFails(P.doc(req).get());await assertSucceeds(R.doc(req).get());
 }finally{await seed(db=>db.doc(marker).delete());await env.cleanup();}
});

test('demo: dispute reviewer reads only disputes and can triage but not resolve',async()=>{
 if(process.env.FIRESTORE_EMULATOR_HOST!=='127.0.0.1:8085')throw Error('Local demo emulator required');
 const env=await initializeTestEnvironment({projectId:'demo-wastealth',firestore:{host:'127.0.0.1',port:8085,rules:readFileSync(resolve(__dirname,'../../firestore.rules'),'utf8')}});
 const [reporter,reviewer,other]=Array.from({length:3},()=>randomBytes(10).toString('hex'));
 const client=(uid,age=2)=>env.authenticatedContext(uid,{auth_time:Math.floor(Date.now()/1000)-age}).firestore();
 const D=client(reviewer),root=`moderation_cases/${reporter}/moderation_case_entries`,dispute=`${root}/order_${other}`,spam=`${root}/student_${other}`,role=`operator_roles/${reviewer}`,marker='runtime_controls/delegated_ops_v1';
 const seed=fn=>env.withSecurityRulesDisabled(ctx=>fn(ctx.firestore()));
 const transition=(next,previous='pending')=>{const b=D.batch();b.update(D.doc(dispute),{status:next,reviewedAt:now()});b.set(D.doc(`${dispute}/operator_decisions/${next}`),{operatorUid:reviewer,previousStatus:previous,nextStatus:next,note:'Synthetic triage note',createdAt:now()});return b.commit();};
 try{
  await seed(async db=>{await db.doc(marker).set({version:1});await db.doc(role).set({role:'dispute_reviewer',enabled:true,expiresAt:TS.fromMillis(Date.now()+3600000)});await db.doc(dispute).set({kind:'order',category:'dispute',targetId:other,status:'pending',reason:'Synthetic dispute',createdAt:TS.now()});await db.doc(spam).set({kind:'student',category:'spam',targetId:other,status:'pending',reason:'Synthetic spam report',createdAt:TS.now()});});
  await assertSucceeds(D.doc(dispute).get());await assertFails(D.doc(spam).get());await assertFails(D.collection(root).limit(30).get());await assertSucceeds(D.collection(root).where('category','==','dispute').limit(30).get());
  await assertFails(D.doc(`account_deletion_requests/${reporter}`).get());await assertFails(client(reviewer,600).doc(dispute).get());
  await assertFails(transition('resolved'));await assertFails(D.doc(dispute).update({status:'reviewing',reviewedAt:now()}));await assertSucceeds(transition('reviewing'));await assertFails(transition('resolved','reviewing'));
  await seed(db=>db.doc(role).update({enabled:false}));await assertFails(D.doc(dispute).get());
 }finally{await seed(db=>db.doc(marker).delete());await env.cleanup();}
});
