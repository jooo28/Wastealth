// Cron-only worker. Never expose the service account or scheduler secret to Flutter.
import { importPKCS8, SignJWT } from 'npm:jose@6.2.18';
import { approved, candidate, choose } from './matching.mjs';
type Fields = Record<string, any>;
type Doc = {name:string;fields?:Fields;updateTime?:string};
const project=Deno.env.get('FIREBASE_PROJECT_ID')??'';
const expected=Deno.env.get('SMART_ALERT_CRON_SECRET')??'';
const root=`projects/${project}/databases/(default)/documents`;
const base=`https://firestore.googleapis.com/v1/${root}`;
const headers={'Content-Type':'application/json','Cache-Control':'no-store'};
const reply=(status:number,code:string,extra:Fields={})=>new Response(JSON.stringify({code,...extra}),{status,headers});
const hash=async(s:string)=>new Uint8Array(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(s)));
async function authorized(s:string){if(expected.length<32||s.length>256)return false;const a=await hash(s),b=await hash(expected);let diff=0;for(let i=0;i<a.length;i++)diff|=a[i]^b[i];return diff===0;}
async function accessToken(){
 const sa=JSON.parse(Deno.env.get('SMART_ALERT_GOOGLE_SERVICE_ACCOUNT')??'{}');
 if(sa.project_id!==project||typeof sa.client_email!=='string'||typeof sa.private_key!=='string')throw Error('config');
 const key=await importPKCS8(sa.private_key,'RS256');
 const assertion=await new SignJWT({scope:'https://www.googleapis.com/auth/datastore https://www.googleapis.com/auth/firebase.messaging'}).setProtectedHeader({alg:'RS256'}).setIssuer(sa.client_email).setAudience('https://oauth2.googleapis.com/token').setIssuedAt().setExpirationTime('5m').sign(key);
 const r=await fetch('https://oauth2.googleapis.com/token',{method:'POST',body:new URLSearchParams({grant_type:'urn:ietf:params:oauth:grant-type:jwt-bearer',assertion}),signal:AbortSignal.timeout(8000),redirect:'error'});
 if(!r.ok)throw Error('oauth');const j=await r.json();if(typeof j.access_token!=='string')throw Error('oauth');return j.access_token as string;
}
function decode(doc:Doc|null):Fields{const out:Fields={};for(const [k,v] of Object.entries(doc?.fields??{})){out[k]=v.stringValue??v.booleanValue??(v.integerValue!==undefined?Number(v.integerValue):v.doubleValue??v.timestampValue??null);}return out;}
function encode(d:Fields):Fields{const out:Fields={};for(const [k,v] of Object.entries(d)){out[k]=typeof v==='boolean'?{booleanValue:v}:typeof v==='number'?(Number.isInteger(v)?{integerValue:String(v)}:{doubleValue:v}):typeof v==='string'&&k.endsWith('At')?{timestampValue:v}:{stringValue:String(v)};}return out;}
const validUid=(x:string)=>/^[A-Za-z0-9_-]{1,128}$/.test(x);
const validId=(x:string)=>/^[A-Za-z0-9_-]{1,100}$/.test(x);
Deno.serve(async req=>{
 if(req.method!=='POST')return reply(405,'method_not_allowed');
 if(!await authorized(req.headers.get('x-cron-secret')??''))return reply(401,'unauthorized');
 if(!project||Deno.env.get('SMART_ALERT_ENABLED')!=='true')return reply(503,'disabled');
 const deadline=Date.now()+45000;
 let scanned=0,sent=0,failed=0;
 try{
  const token=await accessToken();
  async function request(url:string,init:RequestInit={}){return fetch(url,{...init,headers:{...headers,Authorization:`Bearer ${token}`},signal:AbortSignal.timeout(5000),redirect:'error'});}
  async function get(path:string,mask:string[]=[]):Promise<Doc|null>{const query=mask.length?`?${mask.map(k=>`mask.fieldPaths=${encodeURIComponent(k)}`).join("&")}`:"";const r=await request(`${base}/${path}${query}`);if(r.status===404)return null;if(!r.ok)throw Error('read');return await r.json();}
  async function put(path:string,data:Fields,old:Doc|null):Promise<Doc|null>{const condition=old?.updateTime?`currentDocument.updateTime=${encodeURIComponent(old.updateTime)}`:'currentDocument.exists=false';const r=await request(`${base}/${path}?${condition}`,{method:'PATCH',body:JSON.stringify({fields:encode(data)})});if([409,412].includes(r.status))return null;if(!r.ok)throw Error('write');return await r.json();}
  async function query(q:Fields):Promise<Doc[]>{const r=await request(`${base}:runQuery`,{method:'POST',body:JSON.stringify({structuredQuery:q})});if(!r.ok)throw Error('query');const rows=await r.json();return rows.flatMap((x:Fields)=>x.document?[x.document]:[]);}
  const path='smart_worker/scheduled_scan';const old=await get(path);const state=decode(old);
  if(Date.parse(state.leaseUntilAt)>Date.now()||Date.parse(state.nextRunAt)>Date.now())return reply(200,'busy');
  let cursor=typeof state.cursor==='string'&&state.cursor.startsWith(root+'/smart_wishlists/')?state.cursor:'';
  const nextRunAt=new Date(Date.now()+55*60000).toISOString();
  const lease=await put(path,{cursor,leaseUntilAt:new Date(Date.now()+90000).toISOString(),nextRunAt},old);
  if(!lease)return reply(200,'busy');
  try{
   const q:Fields={from:[{collectionId:'campus_needs',allDescendants:true}],orderBy:[{field:{fieldPath:'__name__'},direction:'ASCENDING'}],limit:12};
   if(cursor)q.startAt={values:[{referenceValue:cursor}],before:false};
   const needs=await query(q);
   if(!needs.length){cursor='';return reply(200,'cycle_complete');}
   const feed=async(collectionId:string,limit:number)=>query({from:[{collectionId}],orderBy:[{field:{fieldPath:'createdAt'},direction:'DESCENDING'}],limit});
   const hasOptIn=needs.some(n=>decode(n).pushEnabled===true);
   const wantsSwap=needs.some(n=>decode(n).pushEnabled===true&&decode(n).mode==='swap');
   const feeds=hasOptIn?await Promise.all([feed('listings',50),feed('lending_items',50),feed('campus_posts',30),wantsSwap?feed('swap_items',30):Promise.resolve([])]):[[],[],[],[]];
   const sources=['listings','lending_items','campus_posts','swap_items'];
   const approvedCache=new Map<string,boolean>();
   async function isApproved(uid:string){if(!validUid(uid))return false;if(!approvedCache.has(uid))approvedCache.set(uid,approved(decode(await get(`student_verifications/${uid}`,["status","validUntil"]))));return approvedCache.get(uid)===true;}
   for(const doc of needs){
    if(Date.now()>deadline-8000)break;
    const seg=doc.name.slice(root.length+1).split('/');const uid=seg[1],slot=seg[3];
    if(seg.length!==4||seg[0]!=='smart_wishlists'||seg[2]!=='campus_needs'||!validUid(uid)||!/^(?:[0-9]|1[0-9])$/.test(slot)){cursor=doc.name;continue;}
    scanned++;
    try{
     let n=decode(doc);if(n.pushEnabled!==true||!await isApproved(uid)){cursor=doc.name;continue;}
     n={...n,uid};
     const items=feeds.flatMap((group,i)=>group.map(d=>candidate(sources[i],d.name.split('/').at(-1)!,decode(d),uid,n.mode)).filter(Boolean));
     let watch=null;if(typeof n.watchId==='string'&&validId(n.watchId)){const d=await get(`listings/${n.watchId}`);watch=d?candidate('listings',n.watchId,decode(d),uid):null;}
     const selected=choose(n,items,watch);if(!selected||!await isApproved(selected.item.owner)){cursor=doc.name;continue;}
     // Re-read the selected listing and the opt-in immediately before alerting.
     const fresh=await get(`${selected.item.source}/${selected.item.id}`);
     const actual=fresh?candidate(selected.item.source,selected.item.id,decode(fresh),uid,n.mode):null;
     if(!actual||!validUid(actual.owner)||!approved(decode(await get(`student_verifications/${actual.owner}`,["status","validUntil"])))){cursor=doc.name;continue;}
     const current=decode(await get(`smart_wishlists/${uid}/campus_needs/${slot}`));
     if(current.pushEnabled!==true||current.createdAt!==n.createdAt||!approved(decode(await get(`student_verifications/${uid}`,["status","validUntil"])))){cursor=doc.name;continue;}
     const match=choose({...current,uid},[actual],selected.kind==='drop'?actual:null);if(!match){cursor=doc.name;continue;}
     const eventPath=`smart_alerts/${uid}/events/${slot}`;const previous=await get(eventPath);const p=decode(previous);
     const signature=`${match.kind}:${actual.source}:${actual.id}:${actual.price}`;
     if(p.needCreatedAt===n.createdAt&&(p.signature===signature||Date.now()-Date.parse(p.createdAt)<86400000)){cursor=doc.name;continue;}
     // Reserve/update the private event before push; failures remain available in-app.
     const event=await put(eventPath,{kind:match.kind,source:actual.source,itemId:actual.id,title:actual.title.slice(0,120),price:actual.price,matchMode:actual.mode,signature,needCreatedAt:n.createdAt,createdAt:new Date().toISOString()},previous);
     if(!event){cursor=doc.name;continue;}
     const u=decode(await get(`users/${uid}`,["fcmToken","fcmTokenUpdatedAt"]));
     if(typeof u.fcmToken==='string'&&u.fcmToken.length>30&&u.fcmToken.length<4096&&Date.parse(u.fcmTokenUpdatedAt)<=Date.now()&&Date.now()-Date.parse(u.fcmTokenUpdatedAt)<14*86400000){
      const result=await request(`https://fcm.googleapis.com/v1/projects/${project}/messages:send`,{method:'POST',body:JSON.stringify({message:{token:u.fcmToken,notification:{title:'Wastealth',body:'New campus update / নতুন ক্যাম্পাস আপডেট'},android:{ttl:'3600s',notification:{channel_id:'wastealth_updates'}}}})});
      if(result.ok)sent++;else failed++;
     }
    }catch{failed++;break;}
    cursor=doc.name;
   }
   return reply(200,'scan_finished',{scanned,sent,failed});
  }finally{await put(path,{cursor,leaseUntilAt:new Date(0).toISOString(),nextRunAt},lease);}
 }catch{return reply(503,'worker_failed',{scanned,sent,failed});}
});
