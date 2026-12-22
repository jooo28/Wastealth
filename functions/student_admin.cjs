'use strict';
// Run only on a trusted operator workstation; never deploy as a public service.
const http = require('node:http');
const {requireProject,createSession,readForm,securityHeaders,gate,finishSession,RequestError}=require('./operator_session.cjs');
const {operatorContext}=require('./operator_audit.cjs');
const {shell,auditRows}=require('./operator_dashboard.cjs');
const {reviewStudent} = require('./review_student.cjs');
const {initializeApp,applicationDefault} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const {project,readProof,assertPrivateBucket} = require('./private_proof_storage.cjs');
requireProject(project,process.env.CONFIRM_STUDENT_PROJECT);
initializeApp({credential:applicationDefault(),projectId:project});
const db=getFirestore();
const session=createSession({port:8765,cookieName:'wastealth_student'});
const operator=operatorContext('student-console',session.auditSessionId);
const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const page=body=>shell({title:'Student review',project,body});
function send(res,status,body,type='text/html; charset=utf-8'){res.writeHead(status,securityHeaders(type));res.end(body);}
const link=(uid,sub)=>`uid=${encodeURIComponent(uid)}&submission=${encodeURIComponent(sub)}`;
async function record(uid,sub){if(!/^[\w-]{1,128}$/.test(uid||'')||!/^[A-Za-z0-9]{20}$/.test(sub||''))throw Error('Invalid record');const d=(await db.collection('student_verifications').doc(uid).get()).data();if(!d||d.submissionId!==sub||d.proofPath!==`student_id_proofs/${uid}/${sub}.jpg`)throw Error('Record changed');return d;}
// Only display recognized, fixed messages and fixed stage names.
function safeReviewDiagnostic(e){
 const lines=String(e.message||'').split(/\r?\n/).map(x=>x.trim().replace(/^Error: /,''));
 const known=[
  ['Enter independently verified student full name (2–120 characters)','VERIFIED_NAME_REQUIRED'],
  ['Specify verified enrollment expiry YYYY-MM-DD','EXPIRY_REQUIRED'],
  ['Expiry must be in the next year','EXPIRY_INVALID_OR_OUT_OF_RANGE'],
  ['Check official enrollment and card first; then set CONFIRM_STUDENT_REVIEW=YES','INDEPENDENT_VERIFICATION_REQUIRED'],
  ['Independent verification required','INDEPENDENT_VERIFICATION_REQUIRED'],
  ['Submission changed or missing','RECORD_CHANGED_OR_MISSING'],['Submission changed','RECORD_CHANGED_OR_MISSING'],['Record changed','RECORD_CHANGED_OR_MISSING'],
  ['Invalid record','INVALID_RECORD'],['Invalid proof path','INVALID_PROOF_PATH'],
  ['Invalid proof type','INVALID_PROOF_TYPE'],['Proof too large','PROOF_TOO_LARGE'],['Invalid JPEG','INVALID_JPEG'],
  ['Bucket must be private, JPEG-only, max 5 MB. Run the supplied SQL.','BUCKET_POLICY_MISMATCH'],
  ['Not pending','RECORD_NOT_PENDING'],['Not approved','RECORD_NOT_APPROVED'],
  ['Active approval required; reverify expired records','ACTIVE_APPROVAL_REQUIRED'],
  ['Already published; revoke and reverify to correct identity','PROFILE_ALREADY_PUBLISHED'],
  ['Invalid canonical student ID','INVALID_CANONICAL_STUDENT_ID'],
  ['Student ID already linked to another account. Investigate; do not approve.','DUPLICATE_STUDENT_ID'],
  ['Reason must be at most 300 plain-text characters','REASON_INVALID'],
  ['Invalid action','INVALID_ACTION'],['Invalid status','INVALID_STATUS'],['fetch failed','NETWORK_FETCH_FAILED']
 ];
 for(const [message,code] of known) if(lines.includes(message))return code;
 for(const line of lines){
  const storage=line.match(/^(Private proof unavailable|Supabase bucket check failed) \(([1-5][0-9]{2})\)$/);
  if(storage)return (storage[1]==='Private proof unavailable'?'PROOF_HTTP_':'BUCKET_HTTP_')+storage[2];
  const grpc=line.match(/^(?:[0-9]+\s+)?(PERMISSION_DENIED|UNAUTHENTICATED|FAILED_PRECONDITION|NOT_FOUND|ABORTED|UNAVAILABLE|DEADLINE_EXCEEDED|RESOURCE_EXHAUSTED|INVALID_ARGUMENT|INTERNAL|ALREADY_EXISTS)(?=[:\s]|$)/);
  if(grpc)return 'FIRESTORE_'+grpc[1];
  if(/Could not load the default credentials|Unable to detect a Project Id|Could not refresh access token/i.test(line))return 'GOOGLE_CREDENTIAL_ERROR';
 }
 const codes={1:'CANCELLED',2:'UNKNOWN',3:'INVALID_ARGUMENT',4:'DEADLINE_EXCEEDED',5:'NOT_FOUND',6:'ALREADY_EXISTS',7:'PERMISSION_DENIED',8:'RESOURCE_EXHAUSTED',9:'FAILED_PRECONDITION',10:'ABORTED',11:'OUT_OF_RANGE',12:'UNIMPLEMENTED',13:'INTERNAL',14:'UNAVAILABLE',15:'DATA_LOSS',16:'UNAUTHENTICATED'};
 const code=String(e.code??'');
 if(/^[0-9]{1,2}$/.test(code)&&Object.hasOwn(codes,code))return 'GOOGLE_RPC_'+codes[code];
 if(['ENOENT','EACCES','EPERM','ETIMEDOUT','ECONNRESET','ENOTFOUND','ECONNREFUSED','ERR_INVALID_ARG_TYPE','ERR_INVALID_ARG_VALUE'].includes(code))return 'RUNTIME_'+code;
 if(e.name==='TypeError')return 'REVIEW_TYPE_ERROR';
 if(e.name==='RangeError')return 'REVIEW_RANGE_ERROR';
 return 'REVIEW_REQUEST_FAILED_UNCLASSIFIED';
}
const server=http.createServer(async(req,res)=>{try{
 const u=gate(req,res,session);if(!u)return;
 if(finishSession(req,res,session,u))return;
 const uid=u.searchParams.get('uid'),sub=u.searchParams.get('submission');
 if(req.method==='GET'&&u.pathname==='/audit'){const rows=await db.collection('student_review_audit').orderBy('createdAt','desc').limit(25).get();return send(res,200,page(`<h2>Recent student decisions</h2><p>Latest 25 events, not a complete history. Audit IDs are private and session references are not verified operator identities.</p>${auditRows(rows.docs,'student')}`));}
 if(req.method==='GET'&&u.pathname==='/'){
 const status=u.searchParams.get('status')||'pending'; if(!['pending','approved','rejected','revoked'].includes(status))throw Error('Invalid status');
 const after=u.searchParams.get('after'); let q=db.collection('student_verifications').where('status','==',status).orderBy('__name__').limit(50);if(after){if(!/^[A-Za-z0-9_-]{1,128}$/.test(after))throw Error('Invalid cursor');q=q.startAfter(after);}const list=await q.get();
 const tabs=['pending','approved','rejected','revoked'].map(s=>`<a href="/?status=${s}">${s}</a>`).join(' · ');
 return send(res,200,page(`<p>${tabs}</p><h2>${esc(status)} submissions</h2><p class="panel"><span class="tag">This page</span><br><span class="metric">${list.size}</span> records · maximum 50 per page</p>${list.docs.map(x=>{const d=x.data();return `<article><b>${esc(d.studentId)}</b> · ${esc(d.studentName||'')} · ${esc(d.department)}<p>Batch ${esc(d.batch)} · Session ${esc(d.session)}</p><a href="/review?${link(x.id,d.submissionId)}">Review record</a></article>`}).join('')||'<p>No records.</p>'}${list.size===50?`<a href="/?status=${status}&after=${encodeURIComponent(list.docs.at(-1).id)}">Next page</a>`:''}`));}
 if(req.method==='GET'&&u.pathname==='/review'){const d=await record(uid,sub);const args=link(uid,sub);const others=(await db.collection('student_verifications').where('studentId','==',d.studentId).limit(10).get()).docs.filter(x=>x.id!==uid);const dup=others.length?`<p class="panel"><b>Warning:</b> ${others.length} other account(s) submitted this student ID (statuses: ${others.map(x=>esc(x.data().status)).join(', ')}). Investigate before approving; approval is blocked if the ID is already linked to another account.</p>`:'';return send(res,200,page(`<a href="/">Back</a><article><h2>${esc(d.studentId)}</h2><p>Name as submitted: <b>${esc(d.studentName||'(not provided by older app version)')}</b></p><p>${esc(d.department)} · ${esc(d.batch)} · ${esc(d.session)}</p><p>Status: ${esc(d.status)}</p>${dup}<img alt="Private student ID evidence" src="/proof?${args}"><p>Confirm current enrollment and identity using trusted university records or an authorized in-person check. A card alone is not sufficient.</p><form method="post" action="/action?${args}"><label>Full name independently verified against official records <input name="verifiedName" maxlength="120" value="${esc(d.verifiedName||'')}"></label><p>Confirm that the submitted ID, department, batch and session match trusted records. Reject incorrect submissions.</p><label>Verified expiry <input type="date" name="expiry"></label><p><label><input type="checkbox" name="confirmed" value="yes"> I independently verified current enrollment and identity.</label></p><label>Reason shown to the student (reject/revoke only, optional, max 300 characters) <input name="reason" maxlength="300"></label>${d.status==='pending'?'<button name="action" value="approve">Approve</button><button name="action" value="reject">Reject</button>':d.status==='approved'?'<button name="action" value="publish-profile">Publish academic profile (legacy approval)</button><button name="action" value="revoke">Revoke</button>':''}</form></article>`));}
 if(req.method==='GET'&&u.pathname==='/proof'){const d=await record(uid,sub);const b=await readProof(d.proofPath);return send(res,200,b,'image/jpeg');}
 if(req.method==='POST'&&u.pathname==='/action'){const p=await readForm(req,{maxBytes:4096,allowed:['action','expiry','verifiedName','confirmed','reason']});await record(uid,sub);const action=p.get('action');if(!['approve','reject','revoke','publish-profile'].includes(action))throw Error('Invalid action');if(['approve','publish-profile'].includes(action)&&p.get('confirmed')!=='yes')throw Error('Independent verification required');try{await reviewStudent({action,uid,submission:sub,extra:p.get('expiry')||'',verifiedName:p.get('verifiedName')||'',confirmed:p.get('confirmed')==='yes',reason:p.get('reason')||'',operator},db);}catch(e){const diagnostic=safeReviewDiagnostic(e);const allowedStages=['INPUT_VALIDATION','RECORD_READ','BUCKET_CHECK','REASON_VALIDATION','IDENTITY_INPUT','PROOF_READ','EXPIRY_VALIDATION','TRANSACTION_START','TRANSACTION_RECORD_READ','TRANSACTION_RECORD_VALIDATE','ACADEMIC_PROFILE_READ','CANONICAL_ID_VALIDATION','ID_REGISTRY_READ','TRANSACTION_WRITE_PREPARE','TRANSACTION_COMMIT'];const stage=allowedStages.includes(e.reviewStage)?e.reviewStage:'REVIEW_CALL';console.error('Review action diagnostic:',stage,diagnostic);return send(res,400,page(`<p>Review request failed.</p><p>Stage: <b>${esc(stage)}</b></p><p>Diagnostic: <b>${esc(diagnostic)}</b></p><p>Check the current record status before attempting another action.</p><a href="/">Back to queue</a>`));}return send(res,200,page(`<p>Review saved.</p><a href="/">Back to queue</a>`));}
 return send(res,404,'Not found');
 }catch(e){if(e instanceof RequestError)return send(res,e.status,e.message,'text/plain; charset=utf-8');const diagnostic=safeReviewDiagnostic(e);console.error('Review request diagnostic:',diagnostic);send(res,400,page(`<p>Request failed. Diagnostic: <b>${esc(diagnostic)}</b>. Check record status.</p><a href="/">Back</a>`));}});
server.requestTimeout=15000;server.headersTimeout=10000;
(async()=>{await assertPrivateBucket();await db.collection('student_verifications').limit(1).get();server.listen(8765,'127.0.0.1',()=>console.log(`Open privately: ${session.startUrl}\nDo not share this URL. Ctrl+C to stop.`));})().catch(e=>{console.error('Admin startup failed:',e.code||e.message);process.exitCode=1;});
