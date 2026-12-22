'use strict';
// Local read-only recovery aid. No deployment, restore, or cloud mutation.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const PROJECT = 'waste2wealth-bc2b1';
const ROOT = `projects/${PROJECT}/databases/(default)/documents`;
const RULES = 'https://firebaserules.googleapis.com/v1/';
const DATA = 'https://firestore.googleapis.com/v1/';
const LIMITS = Object.freeze({ entries: 500, requests: 1500, bytes: 32*1024*1024, milliseconds: 10*60*1000 });
const encPath = p => p.split('/').map(encodeURIComponent).join('/');
const sha = b => crypto.createHash('sha256').update(b).digest('hex');
const normalize = s => s.replace(/^\uFEFF/, '').replace(/\r\n/g,'\n');
function checkConfig(root, env) {
  if (env.FIRESTORE_EMULATOR_HOST || env.FIREBASE_AUTH_EMULATOR_HOST) throw Error('Stop/remove emulator environment settings in this terminal first.');
  if (env.WASTEALTH_FIREBASE_PROJECT && env.WASTEALTH_FIREBASE_PROJECT !== PROJECT) throw Error('Unexpected operator project.');
  const config = JSON.parse(fs.readFileSync(path.join(root,'android/app/google-services.json'),'utf8'));
  if (config.project_info?.project_id !== PROJECT) throw Error('Android project mismatch.');
  const firebase = JSON.parse(fs.readFileSync(path.join(root,'firebase.json'),'utf8'));
  if (firebase.firestore?.rules !== 'firestore.rules') throw Error('Unexpected rules target.');
  return fs.readFileSync(path.join(root,'firestore.rules'),'utf8');
}
function isSegment(s) { return typeof s === 'string' && s.length > 0 && s !== '.' && s !== '..' && !s.includes('/'); }
async function getRules(request, local) {
  const release = await request(RULES + `projects/${PROJECT}/releases/cloud.firestore`);
  if (release.name !== `projects/${PROJECT}/releases/cloud.firestore` || typeof release.rulesetName !== 'string' || !new RegExp(`^projects/${PROJECT}/rulesets/[A-Za-z0-9_-]+$`).test(release.rulesetName)) throw Error('Unexpected live rules release.');
  const ruleset = await request(RULES + release.rulesetName);
  if (ruleset.name !== release.rulesetName || !Array.isArray(ruleset.source?.files) || !ruleset.source.files.length || ruleset.source.files.some(f=>typeof f.content !== 'string')) throw Error('Live rules source unavailable.');
  const files = ruleset.source.files;
  return {release, ruleset, local, equal: files.length===1 && normalize(files[0].content)===normalize(local)};
}
async function snapshot(request, readTime, limits=LIMITS) {
  let requests=0, entries=0, bytes=0, missing=0;
  const records=[], seen=new Set(), start=Date.now();
  const call=async (url,body)=>{
    if(++requests>limits.requests || Date.now()-start>limits.milliseconds) throw Error('Snapshot request/time limit reached; no complete snapshot saved.');
    return request(url,body);
  };
  async function* pages(url, makeBody, field) {
    let pageToken; const tokens=new Set();
    do {
      const args=makeBody(pageToken);
      const r=await call(url,args);
      if (r[field]!==undefined && !Array.isArray(r[field])) throw Error('Unexpected list response.');
      for(const item of r[field]||[]) yield item;
      pageToken=r.nextPageToken;
      if(pageToken){ if(typeof pageToken!=='string'||tokens.has(pageToken)) throw Error('Invalid page token.'); tokens.add(pageToken); }
    } while(pageToken);
  }
  async function walk(parent) {
    for await(const id of pages(DATA+encPath(parent)+':listCollectionIds',t=>({pageSize:100,readTime,...(t?{pageToken:t}:{})}),'collectionIds')) {
      if(!isSegment(id)) throw Error('Unexpected collection identifier.');
      const collection=parent+'/'+id;
      let token; const tokens=new Set();
      do {
        const q=new URLSearchParams({pageSize:'50',showMissing:'true',readTime,...(token?{pageToken:token}:{})});
        const r=await call(DATA+encPath(collection)+'?'+q);
        if(r.documents!==undefined&&!Array.isArray(r.documents)) throw Error('Unexpected documents response.');
        for(const doc of r.documents||[]) {
          if(typeof doc.name!=='string'||!doc.name.startsWith(collection+'/')||!isSegment(doc.name.slice(collection.length+1))||seen.has(doc.name)) throw Error('Unexpected or duplicate document path.');
          if(++entries>limits.entries) throw Error('Snapshot entry limit reached; no complete snapshot saved.');
          seen.add(doc.name);
          // showMissing includes parent paths with descendants but no stored document.
          if(!doc.createTime&&!doc.updateTime&&!doc.fields) missing++;
          else {
            if(!doc.createTime||!doc.updateTime) throw Error('Unexpected document metadata.');
            const line=JSON.stringify(doc); bytes+=Buffer.byteLength(line)+1;
            if(bytes>limits.bytes) throw Error('Snapshot byte limit reached; no complete snapshot saved.');
            records.push(line);
          }
          await walk(doc.name);
        }
        token=r.nextPageToken;
        if(token){if(typeof token!=='string'||tokens.has(token)) throw Error('Invalid page token.'); tokens.add(token);}
      }while(token);
    }
  }
  await walk(ROOT);
  return {records, summary:{project:PROJECT,database:'(default)',readTime,documents:records.length,missingParents:missing,requests,bytes}};
}
function seal(value, password) {
  if(typeof password!=='string'||password.length<16) throw Error('Use a private passphrase of at least 16 characters.');
  const salt=crypto.randomBytes(16), iv=crypto.randomBytes(12);
  const key=crypto.scryptSync(password,salt,32,{N:32768,r:8,p:1,maxmem:64*1024*1024});
  try {
    const cipher=crypto.createCipheriv('aes-256-gcm',key,iv);
    cipher.setAAD(Buffer.from('wastealth-backup-v1'));
    const ciphertext=Buffer.concat([cipher.update(JSON.stringify(value),'utf8'),cipher.final()]);
    return JSON.stringify({format:'wastealth-backup-v1',salt:salt.toString('base64'),iv:iv.toString('base64'),tag:cipher.getAuthTag().toString('base64'),ciphertext:ciphertext.toString('base64')});
  }finally{key.fill(0);}
}
function unseal(text,password) {
  const d=JSON.parse(text); if(d.format!=='wastealth-backup-v1') throw Error('Unknown backup format.');
  const key=crypto.scryptSync(password,Buffer.from(d.salt,'base64'),32,{N:32768,r:8,p:1,maxmem:64*1024*1024});
  try{ const dec=crypto.createDecipheriv('aes-256-gcm',key,Buffer.from(d.iv,'base64')); dec.setAAD(Buffer.from(d.format));dec.setAuthTag(Buffer.from(d.tag,'base64'));return JSON.parse(Buffer.concat([dec.update(Buffer.from(d.ciphertext,'base64')),dec.final()]).toString('utf8')); }finally{key.fill(0);}
}
function requestWith(credential) {
  return async (url, body) => {
    const u=new URL(url);
    if(u.protocol!=='https:'||!['firestore.googleapis.com','firebaserules.googleapis.com'].includes(u.hostname)||u.port||u.username||u.password||!u.pathname.startsWith('/v1/projects/'+PROJECT+'/')) throw Error('Unexpected API target.');
    // Only GET or the documented read-only listCollectionIds method.
    if(body!==undefined&&!(u.hostname==='firestore.googleapis.com'&&u.pathname.endsWith(':listCollectionIds'))) throw Error('Write endpoint blocked.');
    const token=await credential.getAccessToken();
    const response=await fetch(u,{method:body===undefined?'GET':'POST',headers:{Authorization:`Bearer ${token.access_token}`,...(body===undefined?{}:{'Content-Type':'application/json'})},...(body===undefined?{}:{body:JSON.stringify(body)}),redirect:'error',signal:AbortSignal.timeout(30000)});
    if(!response.ok) throw Error(`Read-only API request failed (HTTP ${response.status}). Check ADC/IAM/API access or quota. No deployment needed.`);
    return response.json();
  };
}
async function main(){
  const root=path.resolve(__dirname,'..');
  const mode=process.argv[2]||'--rules';
  if(mode==='--verify'){
    const p=process.argv[3];if(!p)throw Error('Provide the encrypted backup path.');
    const value=unseal(fs.readFileSync(p,'utf8'),process.env.WASTEALTH_BACKUP_PASSWORD||'');
    if(value.summary?.project!==PROJECT || !Array.isArray(value.records)||value.records.length!==value.summary.documents)throw Error('Invalid backup manifest.');
    console.log(`PASS: encrypted snapshot verified; ${value.records.length} documents. No contents printed.`);return;
  }
  if(!['--rules','--snapshot'].includes(mode))throw Error('Use --rules, --snapshot, or --verify.');
  const local=checkConfig(root,process.env);
  const password=process.env.WASTEALTH_BACKUP_PASSWORD||'';
  if(mode==='--snapshot'&&(process.env.WASTEALTH_CONFIRM_BACKUP!==PROJECT||password.length<16))throw Error('Snapshot requires explicit project confirmation and private passphrase.');
  const {applicationDefault}=require('node:module').createRequire(path.join(root,'functions/package.json'))('firebase-admin/app');
  const request=requestWith(applicationDefault());
  const result=await getRules(request,local);
  const backupRoot=path.resolve(root,'..','Wastealth_Private_Backups');
  fs.mkdirSync(backupRoot,{recursive:true,mode:0o700});
  const output=fs.mkdtempSync(path.join(backupRoot,'backend-'));
  fs.writeFileSync(path.join(output,'deployed-rules.json'),JSON.stringify({release:result.release,ruleset:result.ruleset},null,2),{flag:'wx',mode:0o600});
  if(result.ruleset.source.files.length===1)fs.writeFileSync(path.join(output,'deployed-firestore.rules'),result.ruleset.source.files[0].content,{flag:'wx',mode:0o600});
  fs.writeFileSync(path.join(output,'candidate-firestore.rules'),local,{flag:'wx',mode:0o600});
  console.log('PROJECT: '+PROJECT);
  console.log('PASS: deployed rules and candidate rules saved separately.');
  console.log('LIVE RULES SHA256: '+sha(result.ruleset.source.files.length===1?result.ruleset.source.files[0].content:JSON.stringify(result.ruleset.source.files)));
  console.log('LOCAL RULES SHA256: '+sha(local));
  console.log('RULES COMPARISON: '+(result.equal?'MATCH':'DIFFERENT (no deployment performed)'));
  console.log('LOCAL BACKUP DIRECTORY: '+output);
  if(mode==='--snapshot'){
    const readTime=new Date(Date.now()-10000).toISOString();
    const data=await snapshot(request,readTime);
    const sealed=seal(data,password); const target=path.join(output,'firestore-snapshot.enc.json');
    fs.writeFileSync(target,sealed,{flag:'wx',mode:0o600});
    const verified=unseal(fs.readFileSync(target,'utf8'),password);
    if(JSON.stringify(verified)!==JSON.stringify(data))throw Error('Local encrypted verification failed.');
    console.log('PASS: encrypted Firestore snapshot locally verified.');console.log(JSON.stringify(data.summary));
  }
  console.log('RESULT: '+(mode==='--rules'?'RULES BACKUP PASS; data/auth/storage backups pending.':'FIRESTORE SNAPSHOT PASS; auth/storage/database configuration backups pending.'));
}
module.exports={getRules,snapshot,seal,unseal,requestWith,checkConfig,PROJECT,ROOT,LIMITS};
if(require.main===module)main().catch(e=>{ // Never print arbitrary SDK errors or secrets.
  const msg=String(e.message||'');
  const safe=/^(Stop\/remove|Unexpected |Android project mismatch|Use |Provide |Unknown backup|Invalid backup|Snapshot |Live rules|Read-only API|Write endpoint|Local encrypted|Cannot find module)/.test(msg);
  console.error('BACKUP STOPPED: '+(safe?msg:'Local credential, filesystem or network error; check existing ADC and local folder permissions.'));process.exitCode=1;
});
