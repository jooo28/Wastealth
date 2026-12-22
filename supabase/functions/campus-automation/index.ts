// Cron-only. Service account never leaves this worker. No user-supplied targets.
import {importPKCS8, SignJWT} from 'npm:jose@6.2.18';
import {validUid,validId,approved,eligibleToken,statusEvents,messageEvent,reminderEvents,sosEvent,notification,pushPayload} from './core.mjs';
type F=Record<string,any>;
type Doc={name:string;fields?:F;createTime?:string;updateTime?:string};
const project=Deno.env.get('FIREBASE_PROJECT_ID')??'';
const secret=Deno.env.get('CAMPUS_AUTOMATION_SECRET')??'';
const root=`projects/${project}/databases/(default)/documents`, base=`https://firestore.googleapis.com/v1/${root}`;
const headers={'Content-Type':'application/json','Cache-Control':'no-store'};
const reply=(status:number,code:string,extra:F={})=>new Response(JSON.stringify({code,...extra}),{status,headers});
const iso=(n:number)=>new Date(n).toISOString();
const digest=async(s:string)=>new Uint8Array(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(s)));
const hex=async(s:string)=>Array.from(await digest(s),x=>x.toString(16).padStart(2,'0')).join('');
async function auth(s:string){if(secret.length<32||s.length>256)return false;const a=await digest(s),b=await digest(secret);let n=0;for(let i=0;i<a.length;i++)n|=a[i]^b[i];return n===0;}
async function token(){const sa=JSON.parse(Deno.env.get('SMART_ALERT_GOOGLE_SERVICE_ACCOUNT')??'{}');if(sa.project_id!==project||typeof sa.client_email!=='string'||typeof sa.private_key!=='string')throw Error('config');const key=await importPKCS8(sa.private_key,'RS256');const assertion=await new SignJWT({scope:'https://www.googleapis.com/auth/datastore https://www.googleapis.com/auth/firebase.messaging'}).setProtectedHeader({alg:'RS256'}).setIssuer(sa.client_email).setAudience('https://oauth2.googleapis.com/token').setIssuedAt().setExpirationTime('5m').sign(key);const r=await fetch('https://oauth2.googleapis.com/token',{method:'POST',body:new URLSearchParams({grant_type:'urn:ietf:params:oauth:grant-type:jwt-bearer',assertion}),signal:AbortSignal.timeout(8000),redirect:'error'});if(!r.ok)throw Error('oauth');const j=await r.json();if(typeof j.access_token!=='string')throw Error('oauth');return j.access_token;}
function val(v:F):any{if(v.arrayValue)return (v.arrayValue.values??[]).map(val);return v.stringValue??v.booleanValue??(v.integerValue!==undefined?Number(v.integerValue):v.doubleValue??v.timestampValue??null);}
function decode(d:Doc|null):F{return Object.fromEntries(Object.entries(d?.fields??{}).map(([k,v])=>[k,val(v)]));}
function encode(d:F):F{return Object.fromEntries(Object.entries(d).map(([k,v])=>[k,typeof v==='boolean'?{booleanValue:v}:typeof v==='number'?{integerValue:String(v)}:k.endsWith('At')?{timestampValue:v}:{stringValue:String(v)}]));}
const docPath=(d:Doc)=>d.name.slice(root.length+1);
const sources=['orders','lending_loans','swap_offers','campus_posts','campus_sos','messages','reminders'];
class BudgetError extends Error{}
Deno.serve(async req=>{
 if(req.method!=='POST')return reply(405,'method_not_allowed');
 if(!await auth(req.headers.get('x-cron-secret')??''))return reply(401,'unauthorized');
 const mode=req.headers.get('x-worker-mode')??'events';
 if(!['events','sos'].includes(mode))return reply(400,'invalid_mode');
 const since=Date.parse(Deno.env.get('CAMPUS_AUTOMATION_SINCE')??'');
 const now=Date.now(),deadline=now+45000;
 if(Deno.env.get('CAMPUS_AUTOMATION_ENABLED')!=='true'||! /^[a-z][a-z0-9-]{4,62}$/.test(project)||!Number.isFinite(since)||since>now)return reply(503,'disabled');
 let reads=0,created=0,sent=0,failed=0,errors=0;
 const cap=mode==='sos'?25:65;
 try{
 const access=await token();
 const request=(url:string,init:RequestInit={})=>fetch(url,{...init,headers:{...headers,Authorization:`Bearer ${access}`},signal:AbortSignal.timeout(5000),redirect:'error'});
 function spend(n:number){if(reads+n>cap||Date.now()>deadline-6000)throw new BudgetError('budget');reads+=n;}
 async function get(path:string,mask:string[]=[]):Promise<Doc|null>{spend(1);const q=mask.length?'?'+mask.map(k=>`mask.fieldPaths=${encodeURIComponent(k)}`).join('&'):'';const r=await request(`${base}/${path}${q}`);if(r.status===404)return null;if(!r.ok)throw Error('read');return r.json();}
 async function put(path:string,data:F,old:Doc|null){const condition=old?.updateTime?`currentDocument.updateTime=${encodeURIComponent(old.updateTime)}`:'currentDocument.exists=false';const r=await request(`${base}/${path}?${condition}`,{method:'PATCH',body:JSON.stringify({fields:encode(data)})});if([409,412].includes(r.status))return null;if(!r.ok)throw Error('write');return await r.json() as Doc;}
 async function query(q:F):Promise<Doc[]>{spend(q.limit);const r=await request(`${base}:runQuery`,{method:'POST',body:JSON.stringify({structuredQuery:q})});if(!r.ok)throw Error('query');const a=await r.json();return a.flatMap((v:F)=>v.document?[v.document]:[]);}
 const statePath=`campus_automation_worker/${mode}`,old=await get(statePath),oldData=decode(old);
 if(Date.parse(oldData.leaseUntilAt)>now||Date.parse(oldData.nextRunAt)>now)return reply(200,'busy');
 if(old&&oldData.cutoverAt!==iso(since))return reply(409,'cutover_changed');
 const state:F=JSON.parse(oldData.cursor||'{}');
 const interval=mode==='sos'?4*60000:9*60000;
 const lease=await put(statePath,{cutoverAt:iso(since),cursor:JSON.stringify(state),leaseUntilAt:iso(now+90000),nextRunAt:iso(now+interval)},old);
 if(!lease)return reply(200,'busy');
 const verification=new Map<string,boolean>();
 async function isApproved(uid:string){if(!validUid(uid))return false;if(!verification.has(uid))verification.set(uid,approved(decode(await get(`student_verifications/${uid}`,['status','validUntil'])),Date.now()));return verification.get(uid)===true;}
 async function deliver(e:F){
  if(!await isApproved(e.uid)||(e.peer&&!await isApproved(e.peer)))return;
  // Check quota before committing; a cursor may safely retry an already committed event.
  const u=decode(await get(`users/${e.uid}`,['fcmToken','fcmTokenUpdatedAt']));
  if(mode==='sos'&&!eligibleToken(u,Date.now()))return; // SOS fanout only to registered devices; all verified can see feed.
  const id='auto_'+await hex(e.key);const marker=`campus_automation_ledger/${id}`;
  const at=iso(Date.now());
  const writes=[{update:{name:`${root}/${marker}`,fields:encode({createdAt:at})},currentDocument:{exists:false}},{update:{name:`${root}/notifications/${id}`,fields:encode(notification(e,id,at))},currentDocument:{exists:false}}];
  const res=await request(`${base}:commit`,{method:'POST',body:JSON.stringify({writes})});
  if([409,412].includes(res.status)){if(await get(marker))return;throw Error('collision');}
  if(!res.ok)throw Error('commit');created++;
  // At most one push attempt. The in-app record is durable even if FCM fails.
  if(eligibleToken(u,Date.now())){try{const r=await request(`https://fcm.googleapis.com/v1/projects/${project}/messages:send`,{method:'POST',body:JSON.stringify(pushPayload(u.fcmToken))});if(r.ok)sent++;else failed++;}catch{failed++;}}
 }
 const order=(field:string)=>({field:{fieldPath:field},direction:'ASCENDING'});
 const collection=(id:string,group=false)=>[{collectionId:id,...(group?{allDescendants:true}:{})}];
 function ordered(source:string,field:string,limit:number,cursor:F|undefined,group=false){const q:F={from:collection(source,group),orderBy:[order(field),order('__name__')],limit,endAt:{values:[{timestampValue:iso(now)}],before:false}};if(cursor?.at&&cursor?.name&&Date.parse(cursor.at)>=Math.max(since,now-86400000))q.startAt={values:[{timestampValue:cursor.at},{referenceValue:cursor.name}],before:false};else q.startAt={values:[{timestampValue:iso(Math.max(since,now-86400000))}],before:true};return q;}
 async function lane(source:string){
  if(source==='reminders'){
   const q:F={from:collection('lending_loans'),orderBy:[order('__name__')],where:{fieldFilter:{field:{fieldPath:'status'},op:'IN',value:{arrayValue:{values:[{stringValue:'borrowed'},{stringValue:'returning'}]}}}},limit:3};if(state.reminders)q.startAt={values:[{referenceValue:state.reminders}],before:false};
   const rows=await query(q);for(const d of rows){for(const e of reminderEvents(docPath(d).split('/')[1],decode(d),Date.now(),since))await deliver(e);state.reminders=d.name;}if(rows.length<3)state.reminders='';return;
  }
  const isMessage=source==='messages',field=isMessage?'createdAt':'updatedAt';const rows=await query(ordered(source,field,3,state[source],isMessage));
  for(const d of rows){const data=decode(d),path=docPath(d);
   if(isMessage){const [parent,id,sub,mid,...rest]=path.split('/');if(!rest.length&&sub==='messages'&&validId(id)&&validId(mid)&&['conversations','lending_loans','campus_conversations'].includes(parent)){
    const p=decode(await get(`${parent}/${id}`));const s=({swap:'swap_offers',campus:'campus_posts',sos:'campus_sos'} as F)[p.kind];const canonical=parent==='campus_conversations'&&s&&validId(p.sourceId)?decode(await get(`${s}/${p.sourceId}`)):null;
    const e=messageEvent(path,data,p,canonical,Date.now(),since,d.createTime);if(e){const read=parent==='campus_conversations'?decode(await get(`${parent}/${id}/read_state/${e.uid}`)):{};if(!(Date.parse(read.readAt)>=Date.parse(data.createdAt)))await deliver(e);}
   }}else{for(const e of statusEvents(source,path.split('/')[1],data,Date.now(),since))await deliver(e);}
   state[source]={at:data[field],name:d.name};
  }
 }
 async function sos(){
  // One active SOS at a time, page verified users; expiry prevents late alerts.
  if(!state.sosJob){const q=ordered('campus_sos','createdAt',3,state.sosCursor);const rows=await query(q);for(const d of rows){const p=decode(d);state.sosCursor={at:p.createdAt,name:d.name};if(p.status==='open'&&Date.parse(p.expiresAt)>Date.now()){state.sosJob={id:docPath(d).split('/')[1],after:''};break;}}}
  const job=state.sosJob;if(!job)return;
  const p=decode(await get(`campus_sos/${job.id}`));if(!validUid(p.ownerId)||p.status!=='open'||!(Date.parse(p.expiresAt)>Date.now())||!(Date.parse(p.createdAt)>=since)){delete state.sosJob;return;}
  if(!await isApproved(p.ownerId)){delete state.sosJob;return;}
  const q:F={from:collection('student_verifications'),where:{fieldFilter:{field:{fieldPath:'status'},op:'EQUAL',value:{stringValue:'approved'}}},orderBy:[order('__name__')],select:{fields:[{fieldPath:'status'},{fieldPath:'validUntil'}]},limit:10};if(job.after)q.startAt={values:[{referenceValue:job.after}],before:false};
  const rows=await query(q);for(const d of rows){const uid=docPath(d).split('/')[1],e=sosEvent(job.id,p,uid,Date.now(),since);if(e&&approved(decode(d),Date.now())){verification.set(uid,true);await deliver(e);}job.after=d.name;}if(rows.length<10)delete state.sosJob;
 }
 try{if(mode==='sos')await sos();else{const start=Number.isInteger(state.rotation)?state.rotation%sources.length:0;for(let i=0;i<sources.length;i++){const idx=(start+i)%sources.length;try{await lane(sources[idx]);}catch(e){if(e instanceof BudgetError)break;errors++;}finally{state.rotation=(idx+1)%sources.length;}}}}
 catch(e){if(!(e instanceof BudgetError))errors++;}
 finally{if(!await put(statePath,{cutoverAt:iso(since),cursor:JSON.stringify(state),leaseUntilAt:iso(0),nextRunAt:iso(now+interval)},lease))throw Error('lost_lease');}
 return reply(errors?503:200,errors?'partial_error':'finished',{readsReserved:reads,created,sent,failed,errors});
 }catch{return reply(503,'worker_failed',{readsReserved:reads,created,sent,failed,errors});}
});
