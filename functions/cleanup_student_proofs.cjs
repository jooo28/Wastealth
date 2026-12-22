'use strict';
// Explicit orphan-only cleanup; dry-run by default. Never delete referenced evidence.
const {initializeApp,applicationDefault}=require('firebase-admin/app');
const {getFirestore}=require('firebase-admin/firestore');
const {project,bucket,request,validPath,assertPrivateBucket}=require('./private_proof_storage.cjs');
initializeApp({credential:applicationDefault(),projectId:project});
const db=getFirestore();
(async()=>{
  const [uid,submission,...flags]=process.argv.slice(2);
  const path=`student_id_proofs/${uid}/${submission}.jpg`;
  if(!validPath.test(path)||flags.some(f=>f!=='--apply'))throw Error('Usage: node cleanup_student_proofs.cjs UID SUBMISSION_ID [--apply]');
  await assertPrivateBucket();
  const filter=`uid=eq.${encodeURIComponent(uid)}&submission_id=eq.${encodeURIComponent(submission)}`;
  const r=await request(`/rest/v1/wastealth_proof_reservations?${filter}&select=created_at`);
  if(!r.ok)throw Error(`Reservation lookup failed (${r.status})`);
  const rows=await r.json();
  if(rows.length!==1||!(Date.parse(rows[0].created_at)<Date.now()-30*86400000))throw Error('Not an eligible reservation older than 30 days');
  const d=(await db.collection('student_verifications').doc(uid).get()).data();
  if(d?.proofPath===path)throw Error('Proof is referenced; no deletion allowed');
  if(!flags.includes('--apply'))return console.log('Eligible orphan reservation (dry run). Disable uploads before applying.');
  if(process.env.CONFIRM_PROOF_MAINTENANCE!=='YES')throw Error('Disable uploads and confirm maintenance first.');
  const del=await request(`/storage/v1/object/${bucket}`,{method:'DELETE',headers:{'Content-Type':'application/json'},body:JSON.stringify({prefixes:[path]})});
  if(!del.ok)throw Error(`Storage deletion failed (${del.status})`);
  const check=await request(`/storage/v1/object/authenticated/${bucket}/${path}`);
  if(check.ok||![400,404].includes(check.status))throw Error('Deletion not confirmed; reservation retained');
  if(check.status===400){const data=await check.json().catch(()=>({}));if(!/not found/i.test(String(data.message||data.error||'')))throw Error('Deletion not confirmed; reservation retained');}
  const release=await request(`/rest/v1/wastealth_proof_reservations?${filter}`,{method:'DELETE'});
  if(!release.ok)throw Error('Proof deleted; quota reservation not released. Investigate.');
  console.log('Orphan proof/reservation removed.');
})().catch(e=>{console.error(e.message);process.exitCode=1;});
