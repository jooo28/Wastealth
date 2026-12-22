'use strict';
const {test}=require('node:test');const assert=require('node:assert/strict');const {execFile}=require('node:child_process');const {promisify}=require('node:util');const {resolve}=require('node:path');
const run=promisify(execFile);
test('Trusted operator: dry run, apply, repeat, verification renewal and cutover guard', {timeout:90000}, async()=>{
 if(process.env.FIRESTORE_EMULATOR_HOST!=='127.0.0.1:8085')throw Error('Requires localhost demo emulator');
 const {initializeApp,deleteApp}=require('firebase-admin/app');const {getFirestore,Timestamp}=require('firebase-admin/firestore');
 const app=initializeApp({projectId:'demo-wastealth'}),db=getFirestore(app);
 const uid=`operator_${Date.now()}`,peer=`${uid}_peer`,orderId=`${uid}_order`,rid=`${orderId}_${peer}`,sub='abcdefghijklmnopqrst';
 const v=db.doc(`student_verifications/${uid}`),p=db.doc(`student_trust_passports/${uid}`),o=db.doc(`orders/${orderId}`),r=db.doc(`reviews/${rid}`);
 const now=Date.now(),since=new Date(now-86400000).toISOString(),ts=x=>Timestamp.fromMillis(x);
 const args=['--project','demo-wastealth','--since',since,'--uid',uid];
 const worker=(extra=[],base=args)=>run(process.execPath,[resolve(__dirname,'../refresh_trust_passport.cjs'),...base,...extra],{env:process.env,timeout:30000});
 const apply=['--apply','--confirm-project','demo-wastealth'];
 try{
  await v.set({status:'approved',validUntil:ts(now+3600000),submissionId:sub,reviewedAt:ts(now-10000)});
  await o.set({sellerId:uid,buyerId:peer,status:'completed',createdAt:ts(now-5000),updatedAt:ts(now-4000)});
  await r.set({reviewerId:peer,reviewedUserId:uid,orderId,reviewingSeller:true,rating:5,createdAt:ts(now-3000)});
  assert.match((await worker()).stdout,/DRY RUN: calculated/);assert.equal((await p.get()).exists,false);
  assert.match((await worker(apply)).stdout,/APPLY: calculated/);let data=(await p.get()).data();assert.equal(data.trades,1);assert.equal(data.reviewCount,1);assert.equal(data.ratingSum,5);
  await worker(apply);data=(await p.get()).data();assert.equal(data.trades,1);assert.equal(data.reviewCount,1);
  const changed=[...args];changed[3]=new Date(now-2*86400000).toISOString();await assert.rejects(worker(apply,changed));
  await v.update({submissionId:'zzzzzzzzzzzzzzzzzzzz',reviewedAt:ts(now-1000)});await worker(apply);data=(await p.get()).data();assert.equal(data.trades,0);assert.equal(data.reviewCount,0);assert.equal(data.submissionId,'zzzzzzzzzzzzzzzzzzzz');
  await v.update({status:'revoked'});assert.match((await worker(apply)).stdout,/not_approved/);
 }finally{await Promise.all([v.delete(),p.delete(),o.delete(),r.delete()]);await deleteApp(app);}
});
