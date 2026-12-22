'use strict';
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');
const {readFileSync}=require('node:fs');const {resolve}=require('node:path');
const firebase=require('firebase/compat/app');require('firebase/compat/firestore');
async function main(){
 if(process.env.FIRESTORE_EMULATOR_HOST&&process.env.FIRESTORE_EMULATOR_HOST!=='127.0.0.1:8085')throw Error('Unexpected emulator');
 const env=await initializeTestEnvironment({projectId:'demo-wastealth',firestore:{host:'127.0.0.1',port:8085,rules:readFileSync(resolve(__dirname,'../../firestore.rules'),'utf8')}});
 const uid='trust_'+Date.now(),peer=uid+'_peer',other=uid+'_unverified',missing=uid+'_missing';const sub='abcdefghijklmnopqrst';
 const ts=v=>firebase.firestore.Timestamp.fromMillis(v), now=Date.now(),expiry=ts(now+3600000),expired=ts(now-1000);
 const owner=env.authenticatedContext(uid).firestore(),viewer=env.authenticatedContext(peer).firestore(),outsider=env.authenticatedContext(other).firestore(),guest=env.unauthenticatedContext().firestore();
 const c='student_trust_passports',v='student_verifications',w='trust_worker';const record={version:1,submissionId:sub,asOf:ts(now-1000),since:ts(now-86400000),level:'verified',trades:0,reviewCount:0,ratingSum:0};
 const seed=fn=>env.withSecurityRulesDisabled(ctx=>fn(ctx.firestore()));let n=0;const check=async(label,fn)=>{await fn();console.log(`PASS ${++n}: ${label}`);};
 const updateV=(id,d)=>seed(db=>db.collection(v).doc(id).update(d));const updateP=d=>seed(db=>db.collection(c).doc(uid).update(d));const ref=db=>db.collection(c).doc(uid);
 try{
 await seed(async db=>{for(const id of [uid,peer,missing])await db.collection(v).doc(id).set({status:'approved',validUntil:expiry,submissionId:sub});await ref(db).set(record);await db.collection(w).doc('cursor').set({after:'private'});});
 await check('Verified owner reads current passport',()=>assertSucceeds(ref(owner).get()));
 await check('Verified peer reads aggregate without academic consent or private identity',async()=>{const s=await assertSucceeds(ref(viewer).get());if('studentId'in s.data()||'proofPath'in s.data())throw Error('Private fields');});
 await check('Guest denied',()=>assertFails(ref(guest).get()));
 await check('Unverified viewer denied',()=>assertFails(ref(outsider).get()));
 await check('Owner cannot create fake passport',()=>assertFails(owner.collection(c).doc(peer).set(record)));
 await check('Owner cannot modify counters',()=>assertFails(ref(owner).update({trades:100})));
 await check('Owner cannot change level',()=>assertFails(ref(owner).update({level:'contributor'})));
 await check('Owner cannot delete passport',()=>assertFails(ref(owner).delete()));
 await check('Peer cannot modify passport',()=>assertFails(ref(viewer).update({ratingSum:100})));
 await check('Peer cannot delete passport',()=>assertFails(ref(viewer).delete()));
 await check('Bulk passport listing denied',()=>assertFails(viewer.collection(c).limit(10).get()));
 await check('Missing aggregate not publicly readable',()=>assertFails(viewer.collection(c).doc(missing).get()));
 await check('Private worker cursor denied',()=>assertFails(owner.collection(w).doc('cursor').get()));
 await check('Private worker state cannot be modified',()=>assertFails(owner.collection(w).doc('cursor').set({after:'fake'})));
 await check('Expired viewer denied',async()=>{await updateV(peer,{validUntil:expired});await assertFails(ref(viewer).get());await updateV(peer,{validUntil:expiry});});
 await check('Expired subject denied to both',async()=>{await updateV(uid,{validUntil:expired});await assertFails(ref(owner).get());await assertFails(ref(viewer).get());await updateV(uid,{validUntil:expiry});});
 await check('Revoked subject denied',async()=>{await updateV(uid,{status:'revoked'});await assertFails(ref(viewer).get());await updateV(uid,{status:'approved'});});
 await check('Stale submission denied after re-verification',async()=>{await updateV(uid,{submissionId:'zzzzzzzzzzzzzzzzzzzz'});await assertFails(ref(viewer).get());await updateV(uid,{submissionId:sub});});
 await check('Stale aggregate denied after seven days',async()=>{await updateP({asOf:ts(now-8*86400000)});await assertFails(ref(viewer).get());await updateP({asOf:record.asOf});});
 await check('Future timestamp denied',async()=>{await updateP({asOf:ts(now+86400000)});await assertFails(ref(owner).get());await updateP({asOf:record.asOf});});
 await check('Unsupported schema version denied',async()=>{await updateP({version:2});await assertFails(ref(owner).get());await updateP({version:1});});
 await check('Current aggregate readable again',()=>assertSucceeds(ref(viewer).get()));
 console.log(`All ${n} trust passport security checks passed`);
 }finally{await env.cleanup();}
}
main().catch(e=>{console.error(e);process.exitCode=1;});
