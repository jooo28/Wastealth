// Protected public item photo upload (listings, lending, swap, campus).
// Never use for student ID evidence. Firebase ID tokens are verified below
// because the Supabase gateway expects a different JWT issuer. Secrets are
// configured only in the Edge environment. Off unless explicitly enabled; see
// uploadConfig() in policy.mjs for the staging and production modes.
import { createRemoteJWKSet, jwtVerify } from 'npm:jose@6.2.18';
import { withCors } from '../_shared/cors.ts';
import { allowedClaims, approved, imageType, MAX_BYTES, uploadConfig, verifiedDelivery } from './policy.mjs';
const config = uploadConfig(Deno.env.toObject());
const jwks = createRemoteJWKSet(new URL('https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com'));
const headers = {'Content-Type':'application/json','Cache-Control':'no-store','X-Content-Type-Options':'nosniff'};
const reply = (status:number,code:string,extra:Record<string,string>={}) => new Response(JSON.stringify({code,...extra}),{status,headers});
Deno.serve(withCors('authorization, apikey, content-type', async(req:Request)=>{
  if(req.method !== 'POST') return reply(405,'method_not_allowed');
  if(!config) return reply(503,'not_configured');
  const {project,supabase,serviceKey,cloud,key,secret}=config;
  const token = /^Bearer ([^\s]+)$/.exec(req.headers.get('Authorization')??'')?.[1];
  if(!token || token.length>12000) return reply(401,'invalid_auth');
  let uid:string;
  try {
    const {payload,protectedHeader}=await jwtVerify(token,jwks,{algorithms:['RS256'],issuer:`https://securetoken.google.com/${project}`,audience:project,requiredClaims:['sub','iat','exp','auth_time']});
    if(typeof protectedHeader.kid!=='string' || payload.aud!==project || !allowedClaims(payload,Math.floor(Date.now()/1000))) return reply(403,'recent_auth_required');
    uid=payload.sub as string;
  } catch {return reply(401,'invalid_auth');}
  try {
    // Access as this user, not as a Firebase administrator. Firestore rules
    // permit only the owner's verification record. Never expose its contents.
    const verification=await fetch(`https://firestore.googleapis.com/v1/projects/${project}/databases/(default)/documents/student_verifications/${encodeURIComponent(uid)}`,{headers:{Authorization:`Bearer ${token}`},redirect:'error',signal:AbortSignal.timeout(10000)});
    if(!verification.ok || !approved((await verification.json()).fields,Date.now())) return reply(403,'student_not_approved');
    const length=req.headers.get('content-length');
    if(length!==null && (!/^\d+$/.test(length)||Number(length)>MAX_BYTES||Number(length)<12))return reply(413,'invalid_size');
    if(!req.body || req.headers.get('content-type')!=='application/octet-stream')return reply(400,'invalid_upload');
    // Reserve BEFORE accepting the body into memory or contacting Cloudinary.
    // If the gateway strips Content-Length, conservatively reserve the maximum.
    // Failed/aborted uploads still consume quota; no client can reset it.
    const allowance=length===null?MAX_BYTES:Number(length);
    const id=crypto.randomUUID().replaceAll('-','');
    const reserved=await fetch(`${supabase}/rest/v1/rpc/wastealth_reserve_public_upload`,{method:'POST',headers:{apikey:serviceKey,Authorization:`Bearer ${serviceKey}`,'Content-Type':'application/json'},body:JSON.stringify({p_uid:uid,p_request:id,p_bytes:allowance}),redirect:'error',signal:AbortSignal.timeout(10000)});
    if(!reserved.ok)return reply(503,'reservation_failed');
    if(await reserved.json()!=='ok')return reply(429,'quota_exceeded');
    const reader=req.body.getReader();
    const chunks:Uint8Array[]=[];let size=0;
    let timedOut=false;
    const timer=setTimeout(()=>{timedOut=true;void reader.cancel().catch(()=>{});},20000);
    try {
      while(true){const {done,value}=await reader.read();if(done)break;size+=value.byteLength;if(size>allowance){await reader.cancel();return reply(413,'invalid_size');}chunks.push(value);}
    } finally {clearTimeout(timer);}
    if(timedOut)return reply(408,'upload_timeout');
    if(length!==null && size!==allowance)return reply(400,'invalid_size');
    const bytes=new Uint8Array(size);let offset=0;for(const chunk of chunks){bytes.set(chunk,offset);offset+=chunk.length;}
    const mime=imageType(bytes);if(!mime)return reply(400,'unsupported_image');
    // Only the server submits the signed file. A signature is never returned
    // to the client, and no unsigned upload preset is used by this endpoint.
    const publicId=`wastealth_public_${id}`;
    const timestamp=String(Math.floor(Date.now()/1000));
    const params=`overwrite=false&public_id=${publicId}&timestamp=${timestamp}`;
    const hash=await crypto.subtle.digest('SHA-256',new TextEncoder().encode(params+secret));
    const signature=Array.from(new Uint8Array(hash),b=>b.toString(16).padStart(2,'0')).join('');
    const form=new FormData();form.set('file',new Blob([bytes],{type:mime}),'item');
    form.set('api_key',key);form.set('timestamp',timestamp);form.set('public_id',publicId);form.set('overwrite','false');form.set('signature',signature);
    const result=await fetch(`https://api.cloudinary.com/v1_1/${cloud}/image/upload`,{method:'POST',body:form,redirect:'error',signal:AbortSignal.timeout(30000)});
    if(!result.ok)return reply(503,'provider_failed');
    const uploaded=await result.json();
    if(uploaded.public_id!==publicId || !verifiedDelivery(uploaded.secure_url,cloud,publicId))return reply(503,'invalid_provider_response');
    return reply(201,'uploaded',{url:uploaded.secure_url});
  } catch {return reply(503,'upload_failed');}
}));
