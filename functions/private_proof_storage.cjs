'use strict';
// Local trusted reviewer only. Never bundle the service-role key in Flutter.
const project = process.env.WASTEALTH_FIREBASE_PROJECT;
if (!project || !/^[a-z][a-z0-9-]{4,29}$/.test(project) || project.startsWith('demo-')) {
  throw Error('Set WASTEALTH_FIREBASE_PROJECT explicitly to the staging or production Firebase project ID.');
}
const rawUrl = process.env.SUPABASE_URL || '';
const key = process.env.SUPABASE_SERVICE_ROLE_KEY || '';
const url = new URL(rawUrl);
if (url.protocol !== 'https:' || !/^[a-z0-9]+\.supabase\.co$/.test(url.hostname) || url.username || url.password || url.port || url.pathname !== '/' || url.search || url.hash) throw Error('Set a valid HTTPS SUPABASE_URL.');
// Legacy service_role JWT supported by the Storage API. Never accept a publishable key.
let claims;
try { claims=JSON.parse(Buffer.from(key.split('.')[1],'base64url').toString('utf8')); } catch { throw Error('Set the private Supabase legacy service_role key.'); }
if (claims.role !== 'service_role' || claims.ref !== url.hostname.split('.')[0]) throw Error('Supabase key must be a service_role JWT for the selected project.');
const base=url.origin;
const bucket='student-id-proofs';
const headers={apikey:key,Authorization:`Bearer ${key}`};
const validPath=/^student_id_proofs\/[A-Za-z0-9_-]{1,128}\/[A-Za-z0-9]{20}\.jpg$/;
function objectUrl(path){if(!validPath.test(path))throw Error('Invalid proof path');return `${base}/storage/v1/object/authenticated/${bucket}/${path.split('/').map(encodeURIComponent).join('/')}`;}
async function request(path,options={}){return fetch(`${base}${path}`,{...options,headers:{...headers,...options.headers},redirect:'error',signal:AbortSignal.timeout(30000)});}
async function readProof(path){
  const response=await fetch(objectUrl(path),{headers,redirect:'error',signal:AbortSignal.timeout(30000)});
  if(!response.ok)throw Error(`Private proof unavailable (${response.status})`);
  if((response.headers.get('content-type')||'').split(';')[0]!=='image/jpeg')throw Error('Invalid proof type');
  const chunks=[];let length=0;
  for await(const chunk of response.body){length+=chunk.length;if(length>5242880)throw Error('Proof too large');chunks.push(Buffer.from(chunk));}
  const b=Buffer.concat(chunks);
  if(b.length<4||b[0]!==255||b[1]!==216||b[2]!==255||b.at(-2)!==255||b.at(-1)!==217)throw Error('Invalid JPEG');
  return b;
}
async function assertPrivateBucket(){
  const r=await request(`/storage/v1/bucket/${bucket}`);
  if(!r.ok)throw Error(`Supabase bucket check failed (${r.status})`);
  const data=await r.json();
  if(data.public!==false||Number(data.file_size_limit)!==5242880||!Array.isArray(data.allowed_mime_types)||data.allowed_mime_types.length!==1||data.allowed_mime_types[0]!=='image/jpeg')throw Error('Bucket must be private, JPEG-only, max 5 MB. Run the supplied SQL.');
}
module.exports={project,bucket,base,request,readProof,assertPrivateBucket,validPath};
