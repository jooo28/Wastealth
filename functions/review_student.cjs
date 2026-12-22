'use strict';
// Trusted operator only. Uses Application Default Credentials, not a client token.
const { initializeApp, applicationDefault } = require('firebase-admin/app');
const { getFirestore, Timestamp, FieldValue } = require('firebase-admin/firestore');
const { project: projectId, readProof, assertPrivateBucket } = require('./private_proof_storage.cjs');
const { createHash } = require('node:crypto');
const { writeFileSync } = require('node:fs');
const {requireProject}=require('./operator_session.cjs');
const {operatorContext,writeStudentAudit}=require('./operator_audit.cjs');
// Shared by the localhost dashboard and the standalone operator CLI.
// Dashboard passes its existing Firestore instance; do not initialize a second app.
async function reviewStudent({action, uid, submission, extra, verifiedName: suppliedName, confirmed, reason, operator=operatorContext('student-cli')}, db) {
  let stage = 'INPUT_VALIDATION';
  try {
  if (!['inspect','approve','reject','revoke','publish-profile'].includes(action) || !/^[A-Za-z0-9_-]{1,128}$/.test(uid||'') || !/^[A-Za-z0-9]{20}$/.test(submission||'')) throw Error('Usage: node review_student.cjs inspect|approve|reject|revoke|publish-profile UID SUBMISSION_ID [output.jpg|expiry YYYY-MM-DD]; approval/profile publication requires VERIFIED_STUDENT_NAME and CONFIRM_STUDENT_REVIEW=YES');
  const ref = db.collection('student_verifications').doc(uid);
  stage = 'RECORD_READ';
  const snap = await ref.get(); const d = snap.data();
  if (!d || d.submissionId !== submission) throw Error('Submission changed or missing');
  const path = `student_id_proofs/${uid}/${submission}.jpg`;
  if (d.proofPath !== path) throw Error('Invalid proof path');
  stage = 'BUCKET_CHECK';
  await assertPrivateBucket();
  if (action === 'inspect') {
    if (!extra || !extra.toLowerCase().endsWith('.jpg')) throw Error('Specify private local output .jpg path');
    stage = 'PROOF_READ';
    const bytes = await readProof(path);
    stage = 'LOCAL_INSPECT_WRITE';
    writeFileSync(extra, bytes, {flag:'wx',mode:0o600});
    console.log(JSON.stringify({studentName:d.studentName??null,studentId:d.studentId,department:d.department,batch:d.batch,session:d.session,status:d.status},null,2));
    return;
  }
  let validUntil;
  stage = 'REASON_VALIDATION';
  // Optional note shown to the student after a rejection or revocation.
  const note = typeof reason === 'string' ? reason.trim().replace(/\s+/g, ' ') : '';
  if (note.length > 300 || /[\x00-\x1f\x7f<>]/.test(note)) throw Error('Reason must be at most 300 plain-text characters');
  stage = 'IDENTITY_INPUT';
  const verifiedName = (suppliedName || '').trim();
  if (['approve','publish-profile'].includes(action)) {
    if (verifiedName.length < 2 || verifiedName.length > 120 || /[\x00-\x1f\x7f]/.test(verifiedName)) throw Error('Enter independently verified student full name (2–120 characters)');
    if (confirmed !== true) throw Error('Check official enrollment and card first; then set CONFIRM_STUDENT_REVIEW=YES');
    stage = 'PROOF_READ';
    await readProof(path);
  }
  stage = 'EXPIRY_VALIDATION';
  if (action === 'approve') {
    if (!extra || !/^\d{4}-\d{2}-\d{2}$/.test(extra)) throw Error('Specify verified enrollment expiry YYYY-MM-DD');
    const end = new Date(`${extra}T23:59:59+06:00`);
    if (!Number.isFinite(end.getTime()) || new Date(end.getTime()+6*3600000).toISOString().slice(0,10) !== extra || end <= new Date() || end.getTime() > Date.now()+366*86400000) throw Error('Expiry must be in the next year');
    validUntil = Timestamp.fromDate(end);
  }
  stage = 'TRANSACTION_START';
  const auditRef=db.collection('student_review_audit').doc();
  await db.runTransaction(async tx => {
    stage = 'TRANSACTION_RECORD_READ';
    const fresh = (await tx.get(ref)).data();
    if (!fresh || fresh.submissionId !== submission || fresh.proofPath !== path) throw Error('Submission changed');
    stage = 'TRANSACTION_RECORD_VALIDATE';
    const academic = db.collection('student_academic_profiles').doc(uid);
    const consent = db.collection('student_academic_consent').doc(uid);
    const audit=()=>writeStudentAudit(tx,auditRef,{action,uid,submission,previousStatus:fresh.status,operator,createdAt:FieldValue.serverTimestamp()});
    const profile = expiry => ({verifiedName, studentId:fresh.studentId, department:fresh.department, batch:fresh.batch, session:fresh.session, submissionId:submission, validUntil:expiry});
    if (action === 'publish-profile') {
      if (fresh.status !== 'approved' || !fresh.validUntil || fresh.validUntil.toMillis() <= Date.now()) throw Error('Active approval required; reverify expired records');
      stage = 'ACADEMIC_PROFILE_READ';
      const existing = (await tx.get(academic)).data();
      if (existing && existing.submissionId === submission) throw Error('Already published; revoke and reverify to correct identity');
      stage = 'TRANSACTION_WRITE_PREPARE';
      tx.set(academic, profile(fresh.validUntil));
      tx.update(ref,{verifiedName});
      audit();
      stage = 'TRANSACTION_COMMIT';
      return;
    }
    if (action === 'revoke') {
      if (fresh.status !== 'approved') throw Error('Not approved');
      stage = 'TRANSACTION_WRITE_PREPARE';
      tx.update(ref,{status:'revoked',reviewedAt:FieldValue.serverTimestamp(),rejectionReason:note||FieldValue.delete()}); tx.delete(academic); tx.delete(consent); audit(); stage = 'TRANSACTION_COMMIT'; return;
    }
    if (fresh.status !== 'pending') throw Error('Not pending');
    if (action === 'reject') { stage = 'TRANSACTION_WRITE_PREPARE'; tx.update(ref,{status:'rejected',reviewedAt:FieldValue.serverTimestamp(),rejectionReason:note||FieldValue.delete()}); audit(); stage = 'TRANSACTION_COMMIT'; return; }
    stage = 'CANONICAL_ID_VALIDATION';
    if (typeof fresh.studentId !== 'string') throw Error('Invalid canonical student ID');
    const canonical = fresh.studentId.toUpperCase().replace(/-/g,'');
    if (!/^[A-Z0-9]{1,40}$/.test(canonical)) throw Error('Invalid canonical student ID');
    const hash = createHash('sha256').update(canonical).digest('hex');
    const registry = db.collection('student_id_registry').doc(hash);
    stage = 'ID_REGISTRY_READ';
    const owner = (await tx.get(registry)).data();
    if (owner && owner.uid !== uid) throw Error('Student ID already linked to another account. Investigate; do not approve.');
    stage = 'TRANSACTION_WRITE_PREPARE';
    tx.set(registry,{uid,updatedAt:FieldValue.serverTimestamp()});
    tx.update(ref,{status:'approved',validUntil,verifiedName,reviewedAt:FieldValue.serverTimestamp()});
    tx.set(academic, profile(validUntil));
    tx.delete(consent);
    audit();
    stage = 'TRANSACTION_COMMIT';
  });
  } catch (error) {
    const e = error instanceof Error ? error : new Error('Unknown review error');
    e.reviewStage = stage;
    throw e;
  }
}
module.exports = {reviewStudent};
if (require.main === module) {
  const [action, uid, submission, extra] = process.argv.slice(2);
  requireProject(projectId,process.env.CONFIRM_STUDENT_PROJECT);
  initializeApp({credential: applicationDefault(), projectId});
  reviewStudent({action, uid, submission, extra, verifiedName: process.env.VERIFIED_STUDENT_NAME, confirmed: process.env.CONFIRM_STUDENT_REVIEW === 'YES', reason: process.env.REVIEW_REASON}, getFirestore())
    .then(()=>console.log(`${action} complete`))
    .catch(e=>{ console.error(e.message); process.exitCode=1; });
}
