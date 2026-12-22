'use strict';
const test=require('node:test');
const assert=require('node:assert/strict');
const {LIMITS,eventKeys,reserveRegistration,stagingProject}=require('../staging_registration_gate.cjs');
const project='wastealth-staging-test',secret='test-secret-that-is-longer-than-32-bytes';
const now=Date.UTC(2026,0,1,12);
const opts=(id,ip='192.0.2.1',time=now)=>({project,secret,event:{resource:`projects/${project}`,eventId:id,ipAddress:ip},now:time});
function database(){
  const rows=new Map();
  return {rows,collection:(c)=>({doc:(id)=>`${c}/${id}`}),async runTransaction(fn){
    const writes=new Map();
    const result=await fn({get:async key=>({exists:rows.has(key),data:()=>rows.get(key)}),set:(key,data)=>writes.set(key,data)});
    for(const [key,data] of writes)rows.set(key,data);
    return result;
  }};
}
test('registration staging guard rejects live, demo and mismatched resource',()=>{
  for(const p of ['waste2wealth-bc2b1','peeltexer','demo-example',''])assert.throws(()=>stagingProject(p));
  assert.throws(()=>eventKeys({...opts('a'),event:{...opts('a').event,resource:'projects/other'}}));
  assert.throws(()=>eventKeys(opts('a','invalid')));
});
test('registration keys contain no raw IP; mapped IPv4 and canonical IPv6 share quota',()=>{
  const a=eventKeys(opts('x'));const b=eventKeys(opts('x','::ffff:192.0.2.1'));
  assert.equal(a.ipKey,b.ipKey);assert.equal(a.eventKey,b.eventKey);assert.ok(!JSON.stringify(a).includes('192.0.2.1'));
  assert.equal(eventKeys(opts('x','2001:db8::1')).ipKey,eventKeys(opts('x','2001:0db8:0:0:0:0:0:1')).ipKey);
});
test('registration per-IP limit, dedup and hour reset',async()=>{
  const db=database();for(let i=0;i<LIMITS.ipPerHour;i++)assert.equal(await reserveRegistration(db,opts(`e${i}`)),true);
  assert.equal(await reserveRegistration(db,opts('e0')),true);
  assert.equal(await reserveRegistration(db,opts('extra')),false);
  assert.equal(await reserveRegistration(db,opts('extra','192.0.2.1',now+3600000)),true);
});
test('registration project cap covers distinct addresses and resets next day',async()=>{
  const db=database();for(let i=0;i<LIMITS.projectPerDay;i++)assert.equal(await reserveRegistration(db,opts(`e${i}`,`192.0.2.${i+1}`)),true);
  assert.equal(await reserveRegistration(db,opts('extra','198.51.100.1')),false);
  assert.equal(await reserveRegistration(db,opts('extra','198.51.100.1',now+86400000)),true);
});
test('registration malformed stored quota fails closed',async()=>{
  const db=database();db.rows.set(`registration_gate_internal/${eventKeys(opts('a')).dayKey}`,{count:-1});
  await assert.rejects(()=>reserveRegistration(db,opts('a')),/Invalid quota/);
});
