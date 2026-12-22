'use strict';
const {test}=require('node:test');const assert=require('node:assert/strict');
const {validate,summarize}=require('../account_removal_intake.cjs');
const env={WASTEALTH_FIREBASE_PROJECT:'wastealth-staging',CONFIRM_REMOVAL_PROJECT:'wastealth-staging'};
test('account removal inspector is explicitly targeted and read-only',()=>{
 assert.deepEqual(validate(['inspect','student_A'],env),{uid:'student_A',project:'wastealth-staging'});
 for(const args of [['delete','student_A'],['inspect','../other'],['inspect','student_A','extra']])assert.throws(()=>validate(args,env));
 assert.throws(()=>validate(['inspect','student_A'],{...env,CONFIRM_REMOVAL_PROJECT:'other-project'}));
 assert.throws(()=>validate(['inspect','student_A'],{...env,FIRESTORE_EMULATOR_HOST:'localhost:8085'}));
});
test('intake projection never claims deletion or returns private profile fields',()=>{
 const result=summarize('student_A',{status:'pending',requestedAt:{toDate:()=>new Date('2026-01-01T00:00:00Z')},email:'test@example.test',proofPath:'secret'});
 assert.deepEqual(result,{uid:'student_A',status:'pending',requestedAt:'2026-01-01T00:00:00.000Z',deletionPerformed:false});
 assert.equal(summarize('student_A',null).deletionPerformed,false);
 for(const bad of [{status:'completed'},{status:'pending',requestedAt:{toDate:()=>new Date('invalid')}},{status:'pending'}])assert.throws(()=>summarize('student_A',bad));
});
