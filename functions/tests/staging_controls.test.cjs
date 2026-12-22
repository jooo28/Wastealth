'use strict';
const {test}=require('node:test');const assert=require('node:assert/strict');
const {parse,guard,execute,MARKERS}=require('../staging_controls.cjs');
const target=['wastealth-staging','abcdefghijklmnopqrst'];
const op=(...a)=>parse([...target,...a]);const now=1700000000000;
function fixture(initial={}){
 const data=new Map(Object.entries(initial));let committed=0;
 const snap=(p)=>({exists:data.has(p),data:()=>data.get(p)});
 const db={doc(p){return {p,get:async()=>snap(p)}},async runTransaction(fn){const changes=[];const tx={get:async r=>snap(r.p),set:(r,d)=>changes.push(['set',r.p,d]),create:(r,d)=>{if(data.has(r.p))throw Error('exists');changes.push(['set',r.p,d]);},delete:r=>changes.push(['delete',r.p])};const result=await fn(tx);for(const [a,p,d] of changes){if(a==='delete')data.delete(p);else data.set(p,d);}committed++;return result;}};
 const auth={getUser:async uid=>({uid,emailVerified:true,disabled:false})};let seq=0;
 const services={now:()=>now,timestampFromMillis:ms=>({toMillis:()=>ms}),serverTimestamp:()=>({server:true}),uuid:()=>`synthetic-audit-${++seq}`};
 return {data,db,auth,services,commits:()=>committed,run:p=>execute(db,auth,p,services)};
}
test('staging control rejects both live projects, arbitrary markers, roles and unconfirmed writes',()=>{
 for(const p of ['waste2wealth-bc2b1','peeltexer','demo-wastealth'])assert.throws(()=>parse([p,target[1],'inspect']));
 for(const a of [['role-grant','u','admin','1','0','--apply'],['role-grant','u','moderator','169','0','--apply'],['role-revoke','u','0'],['marker','unknown','off','on','--apply'],['marker',MARKERS[0],'off','on']])assert.throws(()=>op(...a));
 const p=op('marker',MARKERS[0],'off','on','--apply');assert.throws(()=>guard(p,{}));assert.throws(()=>guard(p,{CONFIRM_STAGING_PROJECT:target[0]}));guard(p,{CONFIRM_STAGING_PROJECT:target[0],CONFIRM_STAGING_CLIENT_COMPATIBILITY:target[0]});
 assert.throws(()=>guard(op('inspect'),{FIRESTORE_EMULATOR_HOST:'localhost:8085'}));
});
test('role provision and revoke are revision-checked and audited atomically',async()=>{
 const f=fixture();assert.deepEqual(await f.run(op('role-inspect','u')),{uid:'u',exists:false,revision:0});
 const grant=await f.run(op('role-grant','u','moderator','2','0','--apply'));assert.equal(grant.revision,1);assert.equal(f.data.get('operator_roles/u').expiresAt.toMillis(),now+7200000);
 await assert.rejects(f.run(op('role-revoke','u','0','--apply')));assert.equal(f.commits(),1);
 const revoked=await f.run(op('role-revoke','u','1','--apply'));assert.equal(revoked.enabled,false);assert.equal(revoked.revision,2);assert.equal([...f.data.keys()].filter(k=>k.startsWith('staging_control_audit/')).length,2);
 f.auth.getUser=async uid=>({uid,emailVerified:false,disabled:false});await assert.rejects(f.run(op('role-grant','u','moderator','1','2','--apply')));assert.equal(f.commits(),2);
});
test('marker transitions reject stale expected state and flags preserve the exact cosmetic allowlist',async()=>{
 const f=fixture();const key=MARKERS[1];await f.run(op('marker',key,'off','on','--apply'));assert.equal(f.data.get(`runtime_controls/${key}`).version,1);
 await assert.rejects(f.run(op('marker',key,'off','off','--apply')));await f.run(op('marker',key,'on','off','--apply'));assert.equal(f.data.has(`runtime_controls/${key}`),false);
 const result=await f.run(op('ui-flags','off','on','0','--apply'));assert.equal(result.revision,1);assert.deepEqual(f.data.get('runtime_ui_flags/current'),{version:1,workspaceHaptics:false,notificationSwipe:true});
 await assert.rejects(f.run(op('ui-flags','on','off','0','--apply')));const inspect=await f.run(op('inspect'));assert.equal(inspect.flags.revision,1);assert.equal(inspect.controls[key],false);
});

test('staged order quota is an explicit allowlisted marker with compatibility gate',async()=>{
 const f=fixture();const p=op('marker','order_quota_v1','off','on','--apply');
 assert.throws(()=>guard(p,{CONFIRM_STAGING_PROJECT:target[0]}));
 guard(p,{CONFIRM_STAGING_PROJECT:target[0],CONFIRM_STAGING_CLIENT_COMPATIBILITY:target[0]});
 await f.run(p);assert.equal(f.data.get('runtime_controls/order_quota_v1').version,1);
 await f.run(op('marker','order_quota_v1','on','off','--apply'));
 assert.equal(f.data.has('runtime_controls/order_quota_v1'),false);
});
