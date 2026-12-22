'use strict';
// Read-only cloud access; fresh encrypted LOCAL backup and aggregate schema audit.
const fs=require('node:fs'), path=require('node:path'), crypto=require('node:crypto');
const {PROJECT,ROOT,checkConfig,getRules,snapshot,seal,unseal,requestWith}=require('./backend_backup.cjs');
const root=path.resolve(__dirname,'..');
const EXPECTED='0a9d19d32b7587c8116ad95d36a7bb3a0489823df13ea9ee70f039de8ef1b5d2';
const sha=s=>crypto.createHash('sha256').update(s).digest('hex');
const normalized=s=>s.replace(/^\uFEFF/,'').replace(/\r\n/g,'\n');
function audit(data, now=Date.now()){
 const docs=new Map();
 for(const line of data.records){const d=JSON.parse(line);if(typeof d.name!=='string'||!d.name.startsWith(ROOT+'/'))throw Error('Invalid snapshot path');const p=d.name.slice(ROOT.length+1);if(docs.has(p))throw Error('Duplicate snapshot path');docs.set(p,d.fields||{});}
 const top=c=>[...docs].filter(([p])=>p.split('/').length===2&&p.startsWith(c+'/')).map(([p,f])=>[p.split('/')[1],f]);
 const str=(f,k)=>f?.[k]?.stringValue;
 const num=(f,k)=>{const v=f?.[k];return v?.integerValue!==undefined?Number(v.integerValue):typeof v?.doubleValue==='number'?v.doubleValue:NaN;};
 const current=f=>str(f,'status')==='approved'&&Date.parse(f?.validUntil?.timestampValue)>now;
 const ids=new Map(), ver=top('student_verifications'), users=top('users');
 const out={documents:docs.size,userDocuments:users.length,currentApprovals:0,approvedMissingCurrentAcademicProfile:0,approvedDuplicateStudentIdGroups:0,approvedMissingStudentId:0,approvedMissingSubmissionId:0,approvedMissingUser:0,activeListings:0,activeListingsWithoutCurrentApproval:0,activeListingsInvalidEffectiveStock:0,activeListingsWithoutExplicitStock:0,sharedInventoryIdGroups:0,sharedInventoryMultipleNonFreeGroups:0,pendingOrAcceptedOrders:0,openOrdersMissingListingOrParty:0,pendingOrdersMissingQuantity:0,unfinishedLoans:0,openSwapOffers:0,reservedOrHandedCampusPosts:0,openOrSelectedSOS:0,automationStateDocuments:0};
 for(const [uid,f] of ver){if(!current(f))continue;out.currentApprovals++;const sid=str(f,'studentId');if(!sid)out.approvedMissingStudentId++;else ids.set(sid,(ids.get(sid)||0)+1);const sub=str(f,'submissionId');if(!sub)out.approvedMissingSubmissionId++;const a=docs.get('student_academic_profiles/'+uid);if(!sub||str(a,'submissionId')!==sub||!(Date.parse(a?.validUntil?.timestampValue)>now))out.approvedMissingCurrentAcademicProfile++;if(!docs.has('users/'+uid))out.approvedMissingUser++;}
 out.approvedDuplicateStudentIdGroups=[...ids.values()].filter(n=>n>1).length;
 const channels=new Map();
 for(const c of ['listings','lending_items','swap_items','campus_posts'])for(const [id,f] of top(c)){
  let free=false;const s=str(f,'status');
  if(c==='listings'){
   const i=num(f,'initialQuantity'),a=num(f,'availableQuantity'),q=num(f,'quantity');free=s==='inactive'&&typeof str(f,'sellerId')==='string'&&i>0&&a===i;
   if(s==='active'){out.activeListings++;if(!current(docs.get('student_verifications/'+str(f,'sellerId'))))out.activeListingsWithoutCurrentApproval++;if(!Number.isFinite(i)||!Number.isFinite(a))out.activeListingsWithoutExplicitStock++;const ei=f.initialQuantity===undefined?q:i,ea=f.availableQuantity===undefined?q:a;if(!(Number.isFinite(ei)&&Number.isFinite(ea)&&ei>0&&ea>0&&ea<=ei))out.activeListingsInvalidEffectiveStock++;}
  }else if(c==='lending_items')free=typeof str(f,'ownerId')==='string'&&f.available?.booleanValue===false&&str(f,'activeLoanId')==='';
  else if(c==='swap_items')free=typeof str(f,'ownerId')==='string'&&s==='withdrawn'&&str(f,'swapId')==='';
  else free=typeof str(f,'ownerId')==='string'&&['giveaway','kit'].includes(str(f,'kind'))&&s==='cancelled';
  const v=channels.get(id)||[];v.push({free,owner:str(f,c==='listings'?'sellerId':'ownerId')});channels.set(id,v);
 }
 for(const v of channels.values())if(v.length>1){out.sharedInventoryIdGroups++;if(v.filter(x=>!x.free).length>1||new Set(v.map(x=>x.owner)).size>1||v.some(x=>!x.owner))out.sharedInventoryMultipleNonFreeGroups++;}
 for(const [,f] of top('orders'))if(['pending','accepted'].includes(str(f,'status'))){out.pendingOrAcceptedOrders++;if(!docs.has('listings/'+str(f,'listingId'))||!docs.has('users/'+str(f,'buyerId'))||!docs.has('users/'+str(f,'sellerId')))out.openOrdersMissingListingOrParty++;if(str(f,'status')==='pending'&&!(Number.isInteger(num(f,'quantityValue'))&&num(f,'quantityValue')>0))out.pendingOrdersMissingQuantity++;}
 out.unfinishedLoans=top('lending_loans').filter(([,f])=>!['returned','rejected','cancelled'].includes(str(f,'status'))).length;
 out.openSwapOffers=top('swap_offers').filter(([,f])=>['pending','accepted'].includes(str(f,'status'))).length;
 out.reservedOrHandedCampusPosts=top('campus_posts').filter(([,f])=>['reserved','handed'].includes(str(f,'status'))).length;
 out.openOrSelectedSOS=top('campus_sos').filter(([,f])=>['open','selected'].includes(str(f,'status'))).length;
 out.automationStateDocuments=['campus_automation_worker','campus_automation_ledger','smart_worker','trust_worker'].reduce((n,c)=>n+top(c).length,0);
 return out;
}
async function main(){
 if(process.argv[2]!=='--snapshot-and-audit'||process.env.WASTEALTH_CONFIRM_BACKUP!==PROJECT)throw Error('Missing confirmation');
 const pw=process.env.WASTEALTH_BACKUP_PASSWORD||'';if(pw.length<16)throw Error('Passphrase too short');
 const local=checkConfig(root,process.env);if(sha(normalized(local))!==EXPECTED)throw Error('Candidate hash mismatch');
 const {applicationDefault}=require('node:module').createRequire(path.join(root,'functions/package.json'))('firebase-admin/app');
 const request=requestWith(applicationDefault());
 console.log('PROJECT: '+PROJECT+' | READ-ONLY CUTOVER AUDIT | encrypted local snapshot');
 const rules=await getRules(request,local);if(rules.ruleset.source.files.length!==1)throw Error('Unexpected rules source count');
 const live=rules.ruleset.source.files[0].content;
 console.log('PASS: tested candidate rules hash matches.');
 console.log('LIVE RULES SHA256: '+sha(live));console.log('CANDIDATE RULES SHA256: '+EXPECTED);
 const data=await snapshot(request,new Date(Date.now()-10000).toISOString());
 const after=await getRules(request,local);if(after.release.rulesetName!==rules.release.rulesetName)throw Error('Live rules changed during snapshot');
 const report=audit(data,Date.parse(data.summary.readTime));
 const backupRoot=path.resolve(root,'..','Wastealth_Private_Backups');fs.mkdirSync(backupRoot,{recursive:true,mode:0o700});
 const output=fs.mkdtempSync(path.join(backupRoot,'cutover-'));
 const write=(name,text)=>fs.writeFileSync(path.join(output,name),text,{flag:'wx',mode:0o600});
 write('deployed-rules.json',JSON.stringify({release:rules.release,ruleset:rules.ruleset},null,2));write('deployed-firestore.rules',live);write('candidate-firestore.rules',local);
 write('firestore-snapshot.enc.json',seal(data,pw));
 if(JSON.stringify(unseal(fs.readFileSync(path.join(output,'firestore-snapshot.enc.json'),'utf8'),pw))!==JSON.stringify(data))throw Error('Snapshot integrity failed');
 console.log('PASS: fresh encrypted snapshot decrypted and verified.');console.log('LOCAL BACKUP DIRECTORY: '+output);
 console.log('SNAPSHOT: '+JSON.stringify(data.summary));
 for(const [k,v] of Object.entries(report))console.log(k+': '+v);
 console.log('RESULT: CUTOVER INVENTORY COMPLETE; MANUAL REVIEW REQUIRED BEFORE DEPLOY.');
 console.log('No cloud writes or deployments. Aggregate checks only; not a migration, restore test, or full schema/permission audit. Auth and Supabase backups not refreshed.');
}
module.exports={audit};
if(require.main===module)main().catch(e=>{const msg=String(e.message||'');console.error('STOP: '+(/^(Missing confirmation|Passphrase too short|Candidate hash mismatch|Unexpected rules source count|Live rules changed during snapshot|Snapshot integrity failed|Invalid snapshot path|Duplicate snapshot path|Snapshot |Read-only API request failed)/.test(msg)?msg:'Local backup, configuration, credential or network failure.'));process.exitCode=1;});
