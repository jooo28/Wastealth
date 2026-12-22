'use strict';
// Local-only operator queue. No public API or automatic sanctions.
const http=require('node:http');
const {requireProject,createSession,readForm,securityHeaders,gate,finishSession,RequestError}=require('./operator_session.cjs');
const {operatorContext}=require('./operator_audit.cjs');
const {shell,auditRows}=require('./operator_dashboard.cjs');
const {initializeApp,applicationDefault}=require('firebase-admin/app');
const {getFirestore,FieldValue}=require('firebase-admin/firestore');
const {validUid,validCase,decision,esc,transitions}=require('./moderation_policy.cjs');
const project=process.env.WASTEALTH_FIREBASE_PROJECT||'';
requireProject(project,process.env.CONFIRM_MODERATION_PROJECT);
initializeApp({credential:applicationDefault(),projectId:project});const db=getFirestore();
const session=createSession({port:8766,cookieName:'wastealth_moderation'});
const operator=operatorContext('moderation-console',session.auditSessionId);
const page=body=>shell({title:'Moderation queue',project,body:`<p class="warning">Reports are allegations, not verified facts. Review evidence independently.</p>${body}`});
function send(res,status,body){res.writeHead(status,securityHeaders());res.end(body);}
const statuses=['pending','reviewing','resolved','dismissed'];
function caseRef(uid,id){if(!validUid(uid)||!validCase(id))throw Error('Invalid case reference');return db.doc(`moderation_cases/${uid}/moderation_case_entries/${id}`);}
const args=(uid,id)=>`uid=${encodeURIComponent(uid)}&id=${encodeURIComponent(id)}`;
const server=http.createServer(async(req,res)=>{try{
 const u=gate(req,res,session);if(!u)return;
 if(finishSession(req,res,session,u))return;
 if(req.method==='GET'&&u.pathname==='/audit'){const rows=await db.collection('moderation_audit').orderBy('createdAt','desc').limit(25).get();return send(res,200,page(`<h2>Recent moderation decisions</h2><p>Latest 25 events, not a complete history. No private decision notes are shown here.</p>${auditRows(rows.docs,'moderation')}`));}
 if(req.method==='GET'&&u.pathname==='/'){
  const status=u.searchParams.get('status')||'pending';if(!statuses.includes(status))throw Error('Invalid status');
  // Collection group index may be needed; see README. Bound every request.
  let q=db.collectionGroup('moderation_case_entries').where('status','==',status).orderBy('__name__').limit(30);
  const after=u.searchParams.get('after');if(after){const parts=after.split('/');if(parts.length!==4||parts[0]!=='moderation_cases'||parts[2]!=='moderation_case_entries'||!validUid(parts[1])||!validCase(parts[3]))throw Error('Invalid cursor');q=q.startAfter(db.doc(after));}
  const rows=await q.get();return send(res,200,page(`<nav>${statuses.map(s=>`<a href="/?status=${s}">${s}</a>`).join(' · ')}</nav><h2>${esc(status)} cases</h2><p class="panel"><span class="tag">This page</span><br><span class="metric">${rows.size}</span> records · maximum 30 per page</p>${rows.docs.map(x=>{const d=x.data(),uid=x.ref.parent.parent.id;return `<article><b>${esc(d.kind)} · ${esc(d.category)}</b><p>Target ${esc(d.targetId)}</p><p>Reporter ${esc(uid)}</p><a href="/case?${args(uid,x.id)}">Review case</a></article>`;}).join('')||'<p>No cases.</p>'}${rows.size===30?`<a href="/?status=${status}&after=${encodeURIComponent(rows.docs.at(-1).ref.path)}">Next page</a>`:''}`));
 }
 const uid=u.searchParams.get('uid'),id=u.searchParams.get('id');
 if(req.method==='GET'&&u.pathname==='/case'){
  const snap=await caseRef(uid,id).get(),d=snap.data();if(!d)throw Error('Missing case');
  const choices=transitions[d.status]||[];return send(res,200,page(`<a href="/">Back to queue</a><article><h2>${esc(d.kind)} · ${esc(d.category)}</h2><p>Reporter: ${esc(uid)}<br>Target: ${esc(d.targetId)}<br>Status: ${esc(d.status)}</p><pre>${esc(d.reason)}</pre>${choices.length?`<form method="post" action="/decision?${args(uid,id)}"><label>Expected state <input name="expected" value="${esc(d.status)}" readonly></label><p><label>Private decision note<textarea name="note" minlength="10" maxlength="1000" required></textarea></label></p>${choices.map(s=>`<button name="action" value="${s}">${s}</button>`).join('')}</form>`:'<p>Closed case. Audit retained privately.</p>'}</article>`));
 }
 if(req.method==='POST'&&u.pathname==='/decision'){
  const form=await readForm(req,{maxBytes:8192,allowed:['expected','note','action']});const ref=caseRef(uid,id),audit=db.collection('moderation_audit').doc();
  await db.runTransaction(async tx=>{const d=(await tx.get(ref)).data();if(!d||d.status!==form.get('expected'))throw Error('Case changed. Reload.');const next=decision(d.status,form.get('action'),form.get('note'));tx.update(ref,{status:next.status,reviewedAt:FieldValue.serverTimestamp()});tx.create(audit,{reporterId:uid,caseId:id,previousStatus:d.status,nextStatus:next.status,note:next.note,...operator,createdAt:FieldValue.serverTimestamp()});});
  return send(res,200,page(`<p>Decision saved. No transaction or student verification was automatically changed.</p><a href="/">Back to queue</a>`));
 }
 return send(res,404,'Not found');
 }catch(e){if(e instanceof RequestError)return send(res,e.status,esc(e.message));console.error('Moderation request failed:',e.code||'REQUEST_FAILED');return send(res,400,page(`<p>Request failed. Check the terminal, record status and required index.</p><a href="/">Back</a>`));}});
server.requestTimeout=15000;server.headersTimeout=10000;
server.listen(8766,'127.0.0.1',()=>console.log(`Open privately: ${session.startUrl}\nCtrl+C to stop. Do not share the URL.`));
