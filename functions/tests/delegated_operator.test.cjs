'use strict';
const {test}=require('node:test');const assert=require('node:assert/strict');
const {parse,input,moderationProjection}=require('../delegated_operator.cjs');
const prefix=['wastealth-staging','abcdefghijklmnopqrst'];
test('delegated operator targets staging only and accepts explicit bounded operations',()=>{
 assert.equal(parse([...prefix,'case-review','reporter','student_target','pending','reviewing']).next,'reviewing');
 assert.equal(parse([...prefix,'removal-list']).op,'removal-list');
 assert.throws(()=>parse(['waste2wealth-bc2b1',prefix[1],'removal-list']));assert.throws(()=>parse(['peeltexer',prefix[1],'removal-list']));assert.throws(()=>parse(['demo-wastealth',prefix[1],'removal-list']));assert.throws(()=>parse([prefix[0],'wvixfmdkghmkvupmxmvq','removal-list']));
 for(const args of [['delete','abc'],['removal-review','../abc'],['case-review','reporter','student_target','resolved','reviewing'],['case-inspect','reporter','bad/path'],['case-list','reporter','bad/path']])assert.throws(()=>parse([...prefix,...args]));
});
test('operator credential input is narrow and rejects unexpected fields and invalid review notes',()=>{
 const credentials={email:'synthetic@example.test',password:'fake-test-only'};
 assert.deepEqual(input(JSON.stringify(credentials),'removal-list'),credentials);
 assert.throws(()=>input(JSON.stringify({...credentials,role:'admin'}),'removal-list'));
 assert.throws(()=>input(JSON.stringify({...credentials,note:'short'}),'case-review'));
 assert.equal(input(JSON.stringify({...credentials,note:'Synthetic review note'}),'case-review').note,'Synthetic review note');
});
test('moderation queue projection omits private reason and extraneous record fields',()=>{
 const doc={id:'student_target',data:()=>({kind:'student',category:'spam',status:'pending',targetId:'target',reason:'Synthetic allegation',email:'synthetic@example.test',proofPath:'private'})};
 assert.deepEqual(moderationProjection(doc),{id:'student_target',kind:'student',category:'spam',status:'pending'});
 assert.equal(moderationProjection(doc,true).reason,'Synthetic allegation');assert.equal(moderationProjection(doc,true).proofPath,undefined);
});

test('dispute list is explicitly scoped and accepts only safe cursor IDs',()=>{
 assert.equal(parse([...prefix,'dispute-list','reporter']).op,'dispute-list');
 assert.throws(()=>parse([...prefix,'dispute-list','reporter','../unsafe']));
});
