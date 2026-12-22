import test from 'node:test';
import assert from 'node:assert/strict';
import { notification, pushPayload, statusEvents, reminderEvents, sosEvent } from '../../supabase/functions/campus-automation/core.mjs';
const now=Date.parse('2026-11-30T12:00:00Z'), at=new Date(now-1000).toISOString(), since=now-86400000;
const a='student_a', b='student_b';
const encode=e=>notification(e,'auto_event',at);
const activity=(source,data)=>statusEvents(source,'record_1',{...data,updatedAt:at},now,since);
test('canonical loan and swap events carry only allowlisted detail route metadata',()=>{
  for(const [source,data] of [
    ['lending_loans',{lenderId:a,borrowerId:b,status:'accepted'}],
    ['swap_offers',{ownerId:a,proposerId:b,status:'accepted'}],
  ]){
    const events=activity(source,data);assert.equal(events.length,2);
    for(const e of events){const n=encode(e);assert.equal(n.targetSource,source);assert.equal(n.targetId,'record_1');assert.equal(n.orderId,'');assert.equal(n.userId,e.uid);assert.equal(n.actorId,'');}
  }
});
test('campus post and selected SOS status events retain canonical destinations',()=>{
  for(const [source,data] of [
    ['campus_posts',{ownerId:a,selectedUid:b,kind:'found',status:'completed'}],
    ['campus_sos',{ownerId:a,selectedUid:b,status:'selected'}],
  ]){
    const events=activity(source,data);assert.equal(events.length,2);
    for(const e of events){const n=encode(e);assert.equal(n.targetSource,source);assert.equal(n.targetId,'record_1');}
  }
});
test('loan reminders and broadcast SOS include route fields but push remains generic',()=>{
  const loan={lenderId:a,borrowerId:b,status:'borrowed',receivedAt:new Date(now-10000).toISOString(),days:1};
  const events=reminderEvents('loan1',loan,now,since);assert.equal(events.length,1);
  assert.equal(encode(events[0]).targetSource,'lending_loans');assert.equal(encode(events[0]).targetId,'loan1');
  const e=sosEvent('sos1',{ownerId:a,status:'open',createdAt:at,expiresAt:new Date(now+60000).toISOString()},b,now,since);
  assert.equal(encode(e).targetSource,'campus_sos');assert.equal(encode(e).targetId,'sos1');
  const serialized=JSON.stringify(pushPayload('test-token'));assert.ok(!serialized.includes('loan1'));assert.ok(!serialized.includes('sos1'));assert.ok(!serialized.includes(a));assert.ok(!serialized.includes(b));
});
test('unsupported event types, path injection and mismatched source do not gain routes',()=>{
  for(const [source,id,kind] of [
    ['orders','order1','order_accepted'], ['conversations','chat1','new_message'],
    ['lending_loans','a/b','loan_due'], ['swap_offers','id','loan_due'],
    ['campus_posts','id','campus_sos'], ['users','id','campus_activity'],
    ['__proto__','id','campus_activity'], ['campus_posts','x'.repeat(101),'campus_activity'],
  ]){
    const n=encode({uid:a,peer:b,source,id,kind});assert.equal(Object.hasOwn(n,'targetSource'),false);assert.equal(Object.hasOwn(n,'targetId'),false);
  }
});
