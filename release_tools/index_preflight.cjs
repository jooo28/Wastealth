'use strict';
// Read-only production query probes. No writes, no index creation, no user login.
const fs=require('node:fs');
const path=require('node:path');
const PROJECT='waste2wealth-bc2b1';
const URL_QUERY=`https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents:runQuery`;
const order=(fieldPath,direction='ASCENDING')=>({field:{fieldPath},direction});
const eq=(fieldPath,value)=>({fieldFilter:{field:{fieldPath},op:'EQUAL',value:{stringValue:value}}});
const query=(collectionId,orderBy,extra={},group=false)=>({from:[{collectionId,...(group?{allDescendants:true}:{})}],orderBy,...extra,limit:1});
function probes(now=Date.now()){
 const timeWindow={startAt:{values:[{timestampValue:new Date(now-86400000).toISOString()}],before:true},endAt:{values:[{timestampValue:new Date(now).toISOString()}],before:false}};
 return [
 ...['orders','lending_loans','swap_offers','campus_posts','campus_sos'].map(c=>[`${c} event scan`,query(c,[order('updatedAt'),order('__name__')],timeWindow)]),
 ['messages collection-group scan',query('messages',[order('createdAt'),order('__name__')],timeWindow,true)],
 ['loan reminders',query('lending_loans',[order('__name__')],{where:{fieldFilter:{field:{fieldPath:'status'},op:'IN',value:{arrayValue:{values:['borrowed','returning'].map(stringValue=>({stringValue}))}}}}})],
 ['SOS discovery',query('campus_sos',[order('createdAt'),order('__name__')],timeWindow)],
 ['approved students',query('student_verifications',[order('__name__')],{where:eq('status','approved')})],
 ['wishlist collection-group scan',query('campus_needs',[order('__name__')],{},true)],
 ...['listings','lending_items','campus_posts'].map(c=>[`${c} recent feed`,query(c,[order('createdAt','DESCENDING')])]),
 ['moderation collection-group queue',query('moderation_case_entries',[order('__name__')],{where:eq('status','pending')},true)],
 ];
}
function getError(body){
 if(Array.isArray(body))return body.find(x=>x?.error)?.error;
 return body?.error;
}
function classify(status,body){
 const e=getError(body);
 if(status===200&&Array.isArray(body)&&!e)return 'PASS';
 const msg=String(e?.message||'');
 if(/requires? (?:an? |the )?(?:[A-Z_]+ )?index|missing (?:an? )?index|index (?:is |are )?(?:not ready|building|currently building|not yet built)|index is required|no matching index/i.test(msg))return 'INDEX REQUIRED OR BUILDING';
 return `UNCONFIRMED (HTTP ${status})`;
}
function diagnostic(body){
 const e=getError(body);
 if(!e)return 'No structured API error returned.';
 const status=/^[A-Z_]{1,50}$/.test(e.status||'')?e.status:'UNKNOWN';
 // Only print recognized index metadata; omit links, document paths and raw unknown messages.
 const msg=String(e.message||'');
 const idx=msg.match(/(COLLECTION_GROUP_ASC|COLLECTION_GROUP_DESC|COLLECTION_GROUP_ARRAY|COLLECTION_GROUP)/i);
 const field=msg.match(/field [`"']?(createdAt|status)\b/i);
 const group=msg.match(/collection [`"']?(messages|moderation_case_entries)\b/i);
 const hint=classify(400,body).startsWith('INDEX')?'Index requirement or build reported.':/invalid|must|cannot|unsupported/i.test(msg)?'API reports invalid or unsupported query parameters.':'Other API error; details withheld.';
 return [status,hint,idx?.[1],group?.[1],field?.[1]].filter(Boolean).join(' | ');
}
async function main(){
 const root=path.resolve(__dirname,'..');
 if(process.env.FIRESTORE_EMULATOR_HOST||process.env.FIREBASE_AUTH_EMULATOR_HOST)throw Error('Emulator environment detected. Use a fresh terminal.');
 const c=JSON.parse(fs.readFileSync(path.join(root,'android/app/google-services.json'),'utf8'));
 if(c.project_info?.project_id!==PROJECT)throw Error('Project mismatch.');
 const {applicationDefault}=require('node:module').createRequire(path.join(root,'functions/package.json'))('firebase-admin/app');
 const credential=applicationDefault();
 const {access_token}=await credential.getAccessToken();
 console.log('PROJECT: '+PROJECT);console.log('READ-ONLY QUERY PROBES — limit 1 per query; no document contents printed.');
 const selected=process.argv.includes('--retry-two')?probes().filter(([label])=>label==='messages collection-group scan'||label==='moderation collection-group queue'):probes();
 let pass=0,index=0,other=0;
 for(const [label,structuredQuery] of selected){
  try{
   const r=await fetch(URL_QUERY,{method:'POST',redirect:'error',signal:AbortSignal.timeout(15000),headers:{Authorization:`Bearer ${access_token}`,'Content-Type':'application/json'},body:JSON.stringify({structuredQuery})});
   const body=await r.json();
   const result=classify(r.status,body);
   console.log(`${result}: ${label}`);
   if(result!=='PASS')console.log('  DIAGNOSTIC: '+diagnostic(body));
   if(result==='PASS')pass++;else if(result.startsWith('INDEX'))index++;else other++;
  }catch{console.log(`UNCONFIRMED (network/response): ${label}`);other++;}
 }
 console.log(`RESULT: ${pass}/${selected.length} QUERY PROBES PASS; ${index} index-related; ${other} unconfirmed.`);
 console.log('Operator IAM only; client rules, worker credentials, pagination, FCM and actual transactions not tested. No index deployment performed.');
 if(index||other)process.exitCode=1;
}
module.exports={probes,classify,diagnostic};
if(require.main===module)main().catch(()=>{console.error('STOPPED: project/configuration, emulator, credential or network check failed. No deployment performed.');process.exitCode=1;});
