'use strict';
const {test}=require('node:test');const assert=require('node:assert/strict');
const {parse,evidence,execute}=require('../staged_account_erasure.cjs');
const prefix=['wastealth-staging','abcdefghijklmnopqrst'],uid='synthetic',ts={seconds:1700000000,nanoseconds:1},now=1700010000000;
const op=(...a)=>parse([...prefix,...a]);
function fixture(){
 const data=new Map(Object.entries({[`account_deletion_requests/${uid}`]:{status:'pending',requestedAt:ts},[`account_removal_reviews/${uid}`]:{status:'manual_followup_required',operatorUid:'reviewer',requestTimestamp:ts},[`users/${uid}`]:{uid},[`users/${uid}/cart/item`]:{listingId:'item'},'users/other':{uid:'other'},'favorites/other_item':{userId:'other'}}));
 let user={uid,disabled:true,tokensValidAfterTime:new Date(now-3*3600000).toUTCString()},deleted=0;
 const ref=p=>({path:p,get:async()=>snapshot(p),create:async d=>{if(data.has(p))throw Error('exists');data.set(p,d);},update:async d=>data.set(p,{...data.get(p),...d})});
 const snapshot=p=>({id:p.split('/').at(-1),exists:data.has(p),data:()=>data.get(p),ref:ref(p),updateTime:ts});
 const query=(p,filter)=>({doc:id=>ref(`${p}/${id}`),where:(field,cmp,v)=>query(p,d=>d[field]===v),orderBy:()=>query(p,filter),limit:n=>({get:async()=>({docs:[...data.keys()].filter(k=>k.startsWith(`${p}/`)&&!k.slice(p.length+1).includes('/')&&(!filter||filter(data.get(k)))).slice(0,n).map(snapshot)})})});
 const db={doc:ref,collection:p=>query(p),batch(){const paths=[];return {delete:(r,pre)=>{assert.equal(pre.lastUpdateTime,ts);paths.push(r.path);},commit:async()=>{for(const p of paths)data.delete(p);}};}};
 const auth={getUser:async()=>{if(!user)throw Object.assign(Error('not found'),{code:'auth/user-not-found'});return user;},deleteUser:async id=>{assert.equal(id,uid);deleted++;user=null;}};
 return {data,db,auth,user:()=>user,setUser:u=>user=u,deleted:()=>deleted,run:(p,reviewed=true)=>execute(db,auth,p,{documentId:'id',serverTimestamp:()=>ts,now:()=>now,reviewed})};
}
const rev='1700000000:1';
test('erasure only accepts isolated staging and complete review evidence',()=>{
 assert.throws(()=>parse(['waste2wealth-bc2b1',prefix[1],'inspect',uid]));assert.throws(()=>op('finalize-auth',uid,rev));assert.throws(()=>evidence('{}','finalize-auth'));
 assert.equal(evidence(JSON.stringify({accountIdentityConfirmed:true,workersPaused:true,otherOperatorsExcluded:true,retentionReviewed:true}),'erase-page'),true);
});
test('bounded private cleanup preserves other accounts and auth finalization is idempotent',async()=>{
 const f=fixture();const first=await f.run(op('inspect',uid));assert.equal(first.records,1);assert.equal(f.deleted(),0);
 await assert.rejects(f.run(op('finalize-auth',uid,rev,'--apply')));
 await f.run(op('erase-page',uid,rev,'--apply'));assert.equal(f.data.has(`users/${uid}/cart/item`),false);assert.equal(f.data.has(`users/${uid}`),true);
 await f.run(op('erase-page',uid,rev,'--apply'));assert.equal(f.data.has(`users/${uid}`),false);assert.equal(f.data.has('users/other'),true);assert.equal(f.data.has('favorites/other_item'),true);
 const r=await f.run(op('finalize-auth',uid,rev,'--apply'));assert.equal(r.authDeleted,true);assert.equal(r.fullDataErasureConfirmed,false);assert.equal(f.deleted(),1);
 assert.equal((await f.run(op('finalize-auth',uid,rev,'--apply'))).alreadyConfirmed,true);assert.equal(f.deleted(),1);
});
test('active transactions, unreviewed requests, recent sessions and unknown proof retention block deletion',async()=>{
 for(const change of [f=>f.data.set('orders/order',{buyerId:uid,status:'accepted'}),f=>f.data.delete(`account_removal_reviews/${uid}`),f=>{f.user().disabled=false;},f=>{f.user().tokensValidAfterTime=new Date(now).toUTCString();},f=>f.data.set(`operator_roles/${uid}`,{enabled:true})]){const f=fixture();change(f);await assert.rejects(f.run(op('erase-page',uid,rev,'--apply')));assert.equal(f.deleted(),0);assert.equal(f.data.has(`users/${uid}/cart/item`),true);}
 const f=fixture();await f.run(op('erase-page',uid,rev,'--apply'));await f.run(op('erase-page',uid,rev,'--apply'));f.data.set(`student_verifications/${uid}`,{status:'revoked'});await assert.rejects(f.run(op('finalize-auth',uid,rev,'--apply')));assert.equal(f.deleted(),0);
});
test('durable finalizing job permits confirmed absence after interrupted Auth deletion',async()=>{
 const f=fixture();f.data.delete(`users/${uid}/cart/item`);f.data.delete(`users/${uid}`);f.setUser(null);
 await assert.rejects(f.run(op('finalize-auth',uid,rev,'--apply')));
 f.data.set(`account_erasure_jobs/${uid}`,{requestVersion:rev,status:'finalizing'});
 assert.equal((await f.run(op('finalize-auth',uid,rev,'--apply'))).authDeleted,true);assert.equal(f.deleted(),0);
});

test('legacy or stale privacy review cannot authorize destructive staging operations',async()=>{
 for(const timestamp of [undefined,{seconds:ts.seconds-1,nanoseconds:ts.nanoseconds}]){
  const f=fixture();f.data.get(`account_removal_reviews/${uid}`).requestTimestamp=timestamp;
  await assert.rejects(f.run(op('erase-page',uid,rev,'--apply')));
  assert.equal(f.data.has(`users/${uid}/cart/item`),true);assert.equal(f.deleted(),0);
 }
});


test('account-local wishlist recovery receipts are erased without touching other accounts',async()=>{
 const f=fixture();const own=`smart_wishlists/${uid}/need_receipts/${'A'.repeat(20)}`,other=`smart_wishlists/other/need_receipts/${'B'.repeat(20)}`;
 f.data.set(own,{slot:'0',createdAt:ts});f.data.set(other,{slot:'0',createdAt:ts});
 await f.run(op('erase-page',uid,rev,'--apply'));assert.equal(f.data.has(own),true);
 await f.run(op('erase-page',uid,rev,'--apply'));assert.equal(f.data.has(own),false);
 assert.equal(f.data.has(other),true);assert.equal(f.deleted(),0);
});
