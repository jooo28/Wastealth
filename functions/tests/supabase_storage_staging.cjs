'use strict';
// Run only against a dedicated staging Firebase/Supabase project using a synthetic account.
const assert=require('node:assert/strict');
const {randomBytes}=require('node:crypto');
const {project,base,readProof,assertPrivateBucket}=require('../private_proof_storage.cjs');

const pub=process.env.SUPABASE_PUBLISHABLE_KEY;
const api=process.env.WASTEALTH_TEST_FIREBASE_API_KEY;
const email=process.env.WASTEALTH_TEST_EMAIL;
const password=process.env.WASTEALTH_TEST_PASSWORD;

if(project==='waste2wealth-bc2b1'||process.env.CONFIRM_STAGING_TEST!=='YES'||!pub||!api||!email||!password) {
 throw Error('Dedicated staging project and synthetic test credentials required. Never run against the existing production Firebase project.');
}

// Small, valid 1x1 JPEG fixture held in memory; no external image file.
const image=Buffer.from('/9j/4AAQSkZJRgABAQEAYABgAAD/2wBDAAMCAgMCAgMDAwMEAwMEBQgFBQQEBQoHBwYIDAoMDAsKCwsNDhIQDQ4RDgsLEBYQERMUFRUVDA8XGBYUGBIUFRT/2wBDAQMEBAUEBQkFBQkUDQsNFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBT/wAARCAABAAEDASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD9U6KKKAP/2Q==','base64');

const id=()=>randomBytes(10).toString('hex');
let passed=0;

(async()=>{
 await assertPrivateBucket();

 const auth=await fetch(`https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${encodeURIComponent(api)}`,{
  method:'POST',
  headers:{'Content-Type':'application/json'},
  body:JSON.stringify({email,password,returnSecureToken:true}),
  signal:AbortSignal.timeout(30000)
 });
 if(!auth.ok)throw Error('Synthetic Firebase sign-in failed');

 const {idToken,localId}=await auth.json();
 const claims=JSON.parse(Buffer.from(idToken.split('.')[1],'base64url').toString('utf8'));
 assert.equal(claims.aud,project,'Test token must match staging project');

 const upload=(token,submission,bytes=image,mime='image/jpeg')=>fetch(
  `${base}/functions/v1/student-proof-upload`,
  {
   method:'POST',
   headers:{apikey:pub,...(token?{Authorization:`Bearer ${token}`}:{ }),'Content-Type':mime,'x-submission-id':submission},
   body:bytes,
   redirect:'error',
   signal:AbortSignal.timeout(30000)
  }
 );

 const check=async(label,fn)=>{await fn();console.log(`PASS ${++passed}: ${label}`);};
 const expect=async(r,status)=>assert.equal((await r).status,status);

 await check('Unauthenticated upload rejected',()=>expect(upload(null,id()),401));
 await check('Forged token rejected',()=>expect(upload('invalid.token.signature',id()),401));
 await check('Traversal submission ID rejected',()=>expect(upload(idToken,'../victim.jpg'),400));
 await check('Wrong MIME rejected',()=>expect(upload(idToken,id(),image,'image/png'),400));
 await check('Non-JPEG rejected',()=>expect(upload(idToken,id(),Buffer.from('not jpeg')),400));
 await check('Empty file rejected',async()=>{const r=await upload(idToken,id(),Buffer.alloc(0));assert.ok([400,413].includes(r.status));});
 await check('Oversized file rejected',()=>expect(upload(idToken,id(),Buffer.alloc(5242881)),413));

 const sub=id();
 const path=`student_id_proofs/${localId}/${sub}.jpg`;

 await check('Valid Firebase user can upload synthetic proof',async()=>{
  const r=await upload(idToken,sub);
  assert.equal(r.status,201);
  assert.equal((await r.json()).proofPath,path);
 });

 await check('Duplicate upload rejected',()=>expect(upload(idToken,sub),409));
 await check('Private proof readable only by privileged operator',async()=>{
  assert.deepEqual(await readProof(path),image);
 });

 const direct=`${base}/storage/v1/object/authenticated/student-id-proofs/${path}`;

 await check('Owner cannot download using Firebase token',async()=>{
  const r=await fetch(direct,{headers:{apikey:pub,Authorization:`Bearer ${idToken}`}});
  assert.equal(r.ok,false);
 });

 await check('Public download blocked',async()=>{
  const r=await fetch(`${base}/storage/v1/object/public/student-id-proofs/${path}`,{headers:{apikey:pub}});
  assert.equal(r.ok,false);
 });

 await check('Direct anonymous upload blocked',async()=>{
  const r=await fetch(`${base}/storage/v1/object/student-id-proofs/student_id_proofs/${localId}/${id()}.jpg`,{
   method:'POST',
   headers:{apikey:pub,'Content-Type':'image/jpeg'},
   body:image
  });
  assert.equal(r.ok,false);
 });

 console.log(`All ${passed} staging proof checks passed. Synthetic evidence retained for admin review/cleanup.`);
})().catch(e=>{console.error(e.message);process.exitCode=1;});
