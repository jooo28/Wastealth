'use strict';
const {test}=require('node:test');const assert=require('node:assert/strict');
const {validate,projectPage,list,PAGE}=require('../account_removal_queue.cjs');
const env={WASTEALTH_FIREBASE_PROJECT:'wastealth-staging',CONFIRM_REMOVAL_PROJECT:'wastealth-staging'};
const record=(id,status='pending')=>({id,data:()=>({status,requestedAt:{toDate:()=>new Date('2026-01-01T00:00:00Z')},email:'private@example.test',proofPath:'secret'})});
test('account removal queue requires explicit project and a safe cursor',()=>{
 assert.deepEqual(validate(['list'],env),{project:'wastealth-staging',after:null});
 assert.equal(validate(['list','student_a'],env).after,'student_a');
 for(const args of [['delete','student_a'],['list','../other'],['list','a','b']])assert.throws(()=>validate(args,env));
 assert.throws(()=>validate(['list'],{...env,CONFIRM_REMOVAL_PROJECT:'other'}));
 assert.throws(()=>validate(['list'],{...env,FIRESTORE_EMULATOR_HOST:'127.0.0.1:8085'}));
});
test('queue projection is bounded, private and never claims deletion',()=>{
 const page=projectPage(Array.from({length:PAGE+1},(_,i)=>record(`student_${i}`)));
 assert.equal(page.records.length,PAGE);assert.equal(page.nextAfter,`student_${PAGE-1}`);
 assert.equal(page.deletionPerformed,false);assert.ok(page.records.every(r=>r.deletionPerformed===false&&!('email'in r)&&!('proofPath'in r)));
 assert.equal(projectPage([record('a')]).nextAfter,null);
 assert.throws(()=>projectPage([record('a'),record('a')]));
 assert.throws(()=>projectPage([record('a','complete')]));
 assert.throws(()=>projectPage(Array.from({length:PAGE+2},(_,i)=>record(`a${i}`))));
});
test('queue performs only bounded pending query, with cursor when supplied',async()=>{
 const calls=[];const q={where(...x){calls.push(['where',...x]);return this;},orderBy(...x){calls.push(['orderBy',...x]);return this;},limit(...x){calls.push(['limit',...x]);return this;},startAfter(...x){calls.push(['startAfter',...x]);return this;},async get(){calls.push(['get']);return {docs:[record('student_b')]};}};
 const db={collection(name){calls.push(['collection',name]);return q;}};
 assert.equal((await list(db,'document-id','student_a')).records[0].uid,'student_b');
 assert.deepEqual(calls,[['collection','account_deletion_requests'],['where','status','==','pending'],['orderBy','document-id'],['limit',PAGE+1],['startAfter','student_a'],['get']]);
});
