// The Supabase gateway JWT check is disabled ONLY because we verify Firebase JWTs here.
// Never deploy without this signature, issuer and audience check.
import { createRemoteJWKSet, jwtVerify } from "npm:jose@6.2.18";
import { withCors } from "../_shared/cors.ts";
const project = Deno.env.get("FIREBASE_PROJECT_ID");
const url = Deno.env.get("SUPABASE_URL");
const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
const max = 5 * 1024 * 1024;
const jwks = createRemoteJWKSet(new URL("https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com"));
const headers = {"Content-Type":"application/json", "Cache-Control":"no-store", "X-Content-Type-Options":"nosniff"};
const reply = (status:number, code:string, extra:Record<string,string>={}) => new Response(JSON.stringify({code,...extra}),{status,headers});
Deno.serve(withCors('authorization, apikey, content-type, x-submission-id', async (req: Request) => {
  if (req.method !== "POST") return reply(405,"method_not_allowed");
  if (!project || !url || !serviceKey) return reply(503,"not_configured");
  const token = /^Bearer ([^\s]+)$/.exec(req.headers.get("Authorization") ?? "")?.[1];
  if (!token || token.length > 12000) return reply(401,"invalid_auth");
  let uid: string;
  try {
    const {payload, protectedHeader} = await jwtVerify(token,jwks,{algorithms:["RS256"],issuer:`https://securetoken.google.com/${project}`,audience:project,requiredClaims:["sub","iat","exp","auth_time"]});
    const now = Math.floor(Date.now()/1000);
    if (typeof protectedHeader.kid !== "string" || payload.aud !== project || !Number.isInteger(payload.iat) || (payload.iat as number)>now || !Number.isInteger(payload.auth_time) || (payload.auth_time as number)>now || typeof payload.sub!=="string" || !/^[A-Za-z0-9_-]{1,128}$/.test(payload.sub)) return reply(401,"invalid_auth");
    const provider = (payload.firebase as {sign_in_provider?:string}|undefined)?.sign_in_provider;
    if (provider !== "password" && provider !== "google.com") return reply(403,"provider_not_allowed");
    uid = payload.sub;
  } catch { return reply(401,"invalid_auth"); }
  const submission = req.headers.get("x-submission-id") ?? "";
  if (!/^[A-Za-z0-9]{20}$/.test(submission) || req.headers.get("content-type") !== "image/jpeg") return reply(400,"invalid_upload");
  const length = req.headers.get("content-length");
  if (length !== null && (!/^\d+$/.test(length) || Number(length)>max || Number(length)<4)) return reply(413,"invalid_size");
  if (!req.body) return reply(400,"invalid_upload");
  try {
    const reader = req.body.getReader();
    const chunks: Uint8Array[] = []; let size=0;
    while (true) {
      const {done,value}=await reader.read(); if(done)break;
      size+=value.byteLength;
      if(size>max){await reader.cancel();return reply(413,"invalid_size");}
      chunks.push(value);
    }
    const bytes=new Uint8Array(size); let offset=0;
    for(const chunk of chunks){bytes.set(chunk,offset);offset+=chunk.byteLength;}
    if(size<4||bytes[0]!==255||bytes[1]!==216||bytes[2]!==255||bytes[size-2]!==255||bytes[size-1]!==217)return reply(400,"invalid_jpeg");
    const adminHeaders={apikey:serviceKey,Authorization:`Bearer ${serviceKey}`};
    const reservation=await fetch(`${url}/rest/v1/rpc/wastealth_reserve_proof`,{method:"POST",headers:{...adminHeaders,"Content-Type":"application/json"},body:JSON.stringify({p_uid:uid,p_submission:submission,p_bytes:size}),redirect:"error",signal:AbortSignal.timeout(15000)});
    if(!reservation.ok)return reply(503,"reservation_failed");
    const data=await reservation.json();
    if(data!=="ok")return reply(data==="duplicate"?409:data==="quota"?429:400,"upload_not_reserved");
    const path=`student_id_proofs/${uid}/${submission}.jpg`;
    const upload=await fetch(`${url}/storage/v1/object/student-id-proofs/${path}`,{method:"POST",headers:{...adminHeaders,"Content-Type":"image/jpeg","Cache-Control":"max-age=0","x-upsert":"false"},body:bytes,redirect:"error",signal:AbortSignal.timeout(30000)});
    if(!upload.ok)return reply(503,"upload_failed");
    return reply(201,"uploaded",{proofPath:path});
  } catch { return reply(503,"upload_failed"); }
}));
