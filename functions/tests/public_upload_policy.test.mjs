import test from 'node:test';
import assert from 'node:assert/strict';
import {allowedClaims,approved,imageType,verifiedDelivery,uploadConfig,MAX_BYTES} from '../../supabase/functions/public-item-upload/policy.mjs';
const now=1000;
const claims={sub:'student_1',firebase:{sign_in_provider:'password'},auth_time:900,iat:950};
test('public upload accepts only supported recent authenticated identities',()=>{
  assert.equal(allowedClaims(claims,now),true);
  for(const change of [{sub:'../admin'},{auth_time:699},{auth_time:1001},{iat:1001},{firebase:{sign_in_provider:'anonymous'}},{auth_time:null}])assert.equal(allowedClaims({...claims,...change},now),false);
});
test('approval must be current, not missing, expired or revoked',()=>{
  const fields={status:{stringValue:'approved'},validUntil:{timestampValue:'2027-01-01T00:00:00Z'}};
  assert.equal(approved(fields,Date.parse('2026-12-01')),true);
  assert.equal(approved(fields,Date.parse('2027-01-01')),false);
  assert.equal(approved({...fields,status:{stringValue:'revoked'}},0),false);
  assert.equal(approved({status:fields.status},0),false);
});
test('image headers and byte limits reject unsupported or oversized files',()=>{
  assert.equal(imageType(Uint8Array.from([255,216,255,0,0,0,0,0,0,0,255,217])),'image/jpeg');
  assert.equal(imageType(Uint8Array.from([137,80,78,71,13,10,26,10,0,0,0,0])),'image/png');
  assert.equal(imageType(Uint8Array.from([82,73,70,70,0,0,0,0,87,69,66,80])),'image/webp');
  assert.equal(imageType(new Uint8Array(MAX_BYTES+1)),null);
  assert.equal(imageType(new TextEncoder().encode('<html>not an image</html>')),null);
});
test('response URL must match exact signed cloud and public ID',()=>{
  const expected='https://res.cloudinary.com/staging/image/upload/v123/wastealth_public_abc.jpg';
  assert.equal(verifiedDelivery(expected,'staging','wastealth_public_abc'),true);
  for(const url of [expected.replace('staging','other'),expected.replace('res.cloudinary.com','evil.example'),expected.replace('abc','other'),expected+'?x=1',expected.replace('https:','http:')])assert.equal(verifiedDelivery(url,'staging','wastealth_public_abc'),false);
});
test('upload function stays off unless a mode is explicitly enabled',()=>{
  const env={FIREBASE_PROJECT_ID:'waste2wealth-bc2b1',CLOUDINARY_CLOUD_NAME:'amt41zp1',SUPABASE_URL:'https://abcdefghijklmnop.supabase.co',SUPABASE_SERVICE_ROLE_KEY:'synthetic-service-role',CLOUDINARY_API_KEY:'123456789012345',CLOUDINARY_API_SECRET:'synthetic-secret-value'};
  assert.equal(uploadConfig(env),null,'no mode set');
  assert.equal(uploadConfig({...env,WASTEALTH_STAGING_PUBLIC_UPLOAD:'1'}),null,'staging flag refuses the live project');
  assert.equal(uploadConfig({...env,WASTEALTH_PUBLIC_UPLOAD_PRODUCTION:'other-project'}),null,'production value must repeat the project ID');
  assert.equal(uploadConfig({...env,WASTEALTH_PUBLIC_UPLOAD_PRODUCTION:'waste2wealth-bc2b1'}).mode,'production');
  assert.equal(uploadConfig({...env,FIREBASE_PROJECT_ID:'wastealth-staging',WASTEALTH_STAGING_PUBLIC_UPLOAD:'1'}).mode,'staging');
  assert.equal(uploadConfig({...env,FIREBASE_PROJECT_ID:'peeltexer',WASTEALTH_PUBLIC_UPLOAD_PRODUCTION:'peeltexer'}),null,'unrelated live app refused');
  for(const change of [{CLOUDINARY_API_SECRET:''},{CLOUDINARY_API_KEY:'abc'},{CLOUDINARY_CLOUD_NAME:'bad/cloud'},{SUPABASE_URL:'http://abcdefghijklmnop.supabase.co'},{SUPABASE_SERVICE_ROLE_KEY:''}])
    assert.equal(uploadConfig({...env,...change,WASTEALTH_PUBLIC_UPLOAD_PRODUCTION:'waste2wealth-bc2b1'}),null,JSON.stringify(Object.keys(change)));
});
test('signed public IDs match the Firestore trustedPhoto() pattern',async()=>{
  const {readFileSync}=await import('node:fs');
  const rules=readFileSync(new URL('../../firestore.rules',import.meta.url),'utf8');
  const pattern=new RegExp(/trustedPhoto\(u\) \{[\s\S]*?matches\('([^']+)'\)/.exec(rules)[1]);
  const id='0123456789abcdef0123456789abcdef';
  const url=`https://res.cloudinary.com/amt41zp1/image/upload/v1700000000/wastealth_public_${id}.jpg`;
  assert.equal(verifiedDelivery(url,'amt41zp1',`wastealth_public_${id}`),true);
  assert.equal(pattern.test(url),true);
  for(const bad of [url.replace('amt41zp1','other'),url.replace('wastealth_public_','x_'),url+'?a=1','https://res.cloudinary.com/amt41zp1/image/upload/v1/sample.jpg'])assert.equal(pattern.test(bad),false,bad);
  assert.match(readFileSync(new URL('../../supabase/functions/public-item-upload/index.ts',import.meta.url),'utf8'),/publicId=`wastealth_public_\$\{id\}`/);
});
