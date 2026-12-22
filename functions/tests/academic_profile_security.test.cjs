'use strict';
const {initializeTestEnvironment, assertSucceeds, assertFails} = require('@firebase/rules-unit-testing');
const {readFileSync} = require('node:fs');
const {resolve} = require('node:path');
const firebase = require('firebase/compat/app');
require('firebase/compat/firestore');
const projectId = 'demo-wastealth';
async function main() {
  const env = await initializeTestEnvironment({projectId,firestore:{host:'127.0.0.1',port:8085,rules:readFileSync(resolve(__dirname,'../../firestore.rules'),'utf8')}});
  const prefix = `academic_${Date.now()}`;
  const owner = prefix+'_owner', viewer = prefix+'_viewer', outsider = prefix+'_outsider';
  const sub = 'abcdefghijklmnopqrst';
  const expiry = firebase.firestore.Timestamp.fromMillis(Date.now()+3600000);
  const expired = firebase.firestore.Timestamp.fromMillis(Date.now()-1000);
  const timestamp = () => firebase.firestore.FieldValue.serverTimestamp();
  const ownerDb = env.authenticatedContext(owner,{email:'owner@example.test'}).firestore();
  const viewerDb = env.authenticatedContext(viewer).firestore();
  const outsiderDb = env.authenticatedContext(outsider).firestore();
  const guestDb = env.unauthenticatedContext().firestore();
  const col = 'student_academic_profiles', cc = 'student_academic_consent', vc = 'student_verifications';
  const identity = {verifiedName:'Synthetic Student',studentId:'TEST-12345',department:'Test department',batch:'Test batch',session:'Test session',submissionId:sub,validUntil:expiry};
  const seed = fn => env.withSecurityRulesDisabled(ctx => fn(ctx.firestore()));
  let passed = 0;
  const check = async (label, fn) => { await fn(); console.log(`PASS ${++passed}: ${label}`); };
  try {
    await seed(async db => {
      await db.collection(vc).doc(owner).set({...identity,status:'approved',proofPath:`student_id_proofs/${owner}/${sub}.jpg`});
      await db.collection(vc).doc(viewer).set({status:'approved',validUntil:expiry,submissionId:sub});
      await db.collection(col).doc(owner).set(identity);
      await db.collection('users').doc(owner).set({uid:owner,email:'owner@example.test',phone:'01000000000',fullName:'Synthetic alias'});
      await db.collection('public_profiles').doc(owner).set({uid:owner,fullName:'Synthetic alias'});
    });
    await check('Owner reads approved academic profile',()=>assertSucceeds(ownerDb.collection(col).doc(owner).get()));
    await check('Other verified student denied before consent',()=>assertFails(viewerDb.collection(col).doc(owner).get()));
    await check('Owner cannot edit verified name',()=>assertFails(ownerDb.collection(col).doc(owner).update({verifiedName:'Fake'})));
    await check('Owner cannot edit verified ID, department, batch or session',()=>assertFails(ownerDb.collection(col).doc(owner).update({studentId:'FAKE',department:'Fake',batch:'Fake',session:'Fake'})));
    await check('Owner cannot create a fake academic profile',()=>assertFails(outsiderDb.collection(col).doc(outsider).set(identity)));
    await check('Owner cannot delete authoritative profile',()=>assertFails(ownerDb.collection(col).doc(owner).delete()));
    await check('Cannot modify private approved verification',()=>assertFails(ownerDb.collection(vc).doc(owner).update({studentId:'FAKE'})));
    await check('Wrong consent submission rejected',()=>assertFails(ownerDb.collection(cc).doc(owner).set({submissionId:'zzzzzzzzzzzzzzzzzzzz',updatedAt:timestamp()})));
    await check('Another student cannot grant consent for owner',()=>assertFails(viewerDb.collection(cc).doc(owner).set({submissionId:sub,updatedAt:timestamp()})));
    await check('Owner opts in',()=>assertSucceeds(ownerDb.collection(cc).doc(owner).set({submissionId:sub,updatedAt:timestamp()})));
    await check('Verified viewer can read full identity without proof path',async()=>{const snap=await assertSucceeds(viewerDb.collection(col).doc(owner).get());const d=snap.data();if(d.studentId!==identity.studentId||d.verifiedName!==identity.verifiedName||'proofPath'in d||'email'in d||'phone'in d)throw Error('Incorrect projection');});
    await check('Unverified viewer denied despite consent',()=>assertFails(outsiderDb.collection(col).doc(owner).get()));
    await check('Guest denied',()=>assertFails(guestDb.collection(col).doc(owner).get()));
    await check('Bulk academic directory denied',()=>assertFails(viewerDb.collection(col).get()));
    await check('Private verification including proof path remains unreadable',()=>assertFails(viewerDb.collection(vc).doc(owner).get()));
    await check('Other student cannot read consent document',()=>assertFails(viewerDb.collection(cc).doc(owner).get()));
    await check('Approved user cannot edit private display name',()=>assertFails(ownerDb.collection('users').doc(owner).update({fullName:'Fake'})));
    await check('Approved user cannot edit public display name',()=>assertFails(ownerDb.collection('public_profiles').doc(owner).update({fullName:'Fake'})));
    await check('Approved user can still edit bio',()=>assertSucceeds(ownerDb.collection('public_profiles').doc(owner).update({bio:'Synthetic bio'})));
    await check('Expired viewer denied',async()=>{await seed(db=>db.collection(vc).doc(viewer).update({validUntil:expired}));await assertFails(viewerDb.collection(col).doc(owner).get());await seed(db=>db.collection(vc).doc(viewer).update({validUntil:expiry}));});
    await check('Expired subject denied',async()=>{await seed(db=>db.collection(vc).doc(owner).update({validUntil:expired}));await assertFails(viewerDb.collection(col).doc(owner).get());await seed(db=>db.collection(vc).doc(owner).update({validUntil:expiry}));});
    await check('Stale academic projection denied after new submission',async()=>{await seed(db=>db.collection(vc).doc(owner).update({submissionId:'zzzzzzzzzzzzzzzzzzzz'}));await assertFails(viewerDb.collection(col).doc(owner).get());await seed(db=>db.collection(vc).doc(owner).update({submissionId:sub}));});
    await check('Revoked subject denied',async()=>{await seed(db=>db.collection(vc).doc(owner).update({status:'revoked'}));await assertFails(viewerDb.collection(col).doc(owner).get());await seed(db=>db.collection(vc).doc(owner).update({status:'approved'}));});
    await check('Owner withdraws consent',()=>assertSucceeds(ownerDb.collection(cc).doc(owner).delete()));
    await check('Other verified student denied after withdrawal',()=>assertFails(viewerDb.collection(col).doc(owner).get()));
    for(const audit of ['student_review_audit','student_session_audit','moderation_audit']){
      await seed(db=>db.collection(audit).doc(prefix).set({uid:owner,action:'synthetic',createdAt:timestamp()}));
      for(const [label,client] of [['owner',ownerDb],['verified peer',viewerDb],['unverified',outsiderDb],['guest',guestDb]]){
        await check(`${audit}: ${label} cannot read`,()=>assertFails(client.collection(audit).doc(prefix).get()));
        await check(`${audit}: ${label} cannot list`,()=>assertFails(client.collection(audit).limit(1).get()));
        await check(`${audit}: ${label} cannot create`,()=>assertFails(client.collection(audit).doc(prefix+'_new').set({action:'fake'})));
        await check(`${audit}: ${label} cannot update`,()=>assertFails(client.collection(audit).doc(prefix).update({action:'fake'})));
        await check(`${audit}: ${label} cannot delete`,()=>assertFails(client.collection(audit).doc(prefix).delete()));
      }
    }
    console.log(`All ${passed} academic profile checks passed`);
  } finally {await env.cleanup();}
}
main().catch(e=>{console.error(e);process.exitCode=1;});
