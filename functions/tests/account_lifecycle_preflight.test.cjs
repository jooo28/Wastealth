'use strict';
const {test}=require('node:test');const assert=require('node:assert/strict');
const {validate,classify,inspect,SOURCES,PAGE}=require('../account_lifecycle_preflight.cjs');
test('account lifecycle preflight is read-only, requires exact target and rejects destructive modes',()=>{
 const env={WASTEALTH_FIREBASE_PROJECT:'wastealth-staging',CONFIRM_REMOVAL_PROJECT:'wastealth-staging'};
 assert.equal(validate(['inspect','synthetic'],env).uid,'synthetic');
 assert.throws(()=>validate(['delete','synthetic'],env));assert.throws(()=>validate(['inspect','../x'],env));
 assert.throws(()=>validate(['inspect','synthetic'],{...env,CONFIRM_REMOVAL_PROJECT:'different'}));
 assert.throws(()=>validate(['inspect','synthetic'],{...env,FIRESTORE_EMULATOR_HOST:'127.0.0.1:8085'}));
});
test('unknown states fail closed and active lending reservation is recognized',()=>{
 assert.equal(classify('lending_items',{available:false,activeLoanId:'loan'},[]),'active');
 assert.equal(classify('lending_items',{available:false},[]),'unknown');
 assert.equal(classify('orders',{status:'unrecognized'},['pending']),'unknown');
 assert.equal(classify('orders',{status:'completed'},['pending']),'inactive');
});
test('bounded account queries report truncation and collisions without authorization or mutation',async()=>{
 const calls=[]; const uid='synthetic';
 const db={collection(collection){return {doc(){return {get:async()=>({exists:collection!=='lending_borrower_locks',data:()=>({status:'pending'})})}},where(field,op,who){assert.equal(who,uid);assert.equal(op,'==');return {orderBy(){return {limit(n){assert.equal(n,PAGE+1);calls.push([collection,field]);return {get:async()=>({docs:collection==='listings'?Array.from({length:PAGE+1},(_,i)=>({id:i?'id'+i:'same',data:()=>({[field]:uid,status:'active'})})):collection==='swap_items'?[{id:'same',data:()=>({[field]:uid,status:'open'})}]:[]})}}}}}}}}};
 const report=await inspect(db,'id',uid);assert.equal(calls.length,SOURCES.length);assert.equal(report.partial,true);assert.equal(report.activeOrUnknown,true);assert.equal(report.possibleInventoryConflicts.length,1);assert.equal(report.deletionAuthorized,false);assert.equal(report.deletionPerformed,false);assert.equal(report.inventoryChanged,false);
});
test('bounded multipage account inspection finds late active rows and stops at budget',async()=>{
 const uid='synthetic',rows=Array.from({length:PAGE*2+1},(_,i)=>({id:String(i).padStart(3,'0'),data:()=>({buyerId:uid,status:i===PAGE*2?'accepted':'completed'})}));
 const query=(collection,field,cursor)=>({orderBy:()=>query(collection,field,cursor),startAfter:id=>query(collection,field,id),limit:n=>({get:async()=>({docs:collection==='orders'&&field==='buyerId'?rows.filter(r=>cursor===undefined||r.id>cursor).slice(0,n):[]})})});
 const db={collection:collection=>({doc:()=>({get:async()=>({exists:collection!=='lending_borrower_locks',data:()=>({status:'pending'})})}),where:field=>query(collection,field)})};
 const short=await inspect(db,'id',uid,{maxPages:2});assert.equal(short.partial,true);assert.equal(short.activeOrUnknown,false);
 const full=await inspect(db,'id',uid,{maxPages:3});assert.equal(full.partial,false);assert.equal(full.activeOrUnknown,true);assert.equal(full.scopedQueries.find(r=>r.collection==='orders'&&r.role==='buyerId').inspected,PAGE*2+1);
 await assert.rejects(inspect(db,'id',uid,{maxPages:999}));
});

test('open wanted requests and even stale borrower locks block eligibility',async()=>{
 const uid='synthetic';
 assert.equal(classify('lending_wanted',{open:true},[]),'active');
 assert.equal(classify('lending_wanted',{open:false},[]),'inactive');
 assert.equal(classify('lending_wanted',{},[]),'unknown');
 const db={collection:collection=>({doc:()=>({get:async()=>({exists:collection==='lending_borrower_locks',data:()=>({loanId:'stale'})})}),where:()=>({orderBy:()=>({limit:()=>({get:async()=>({docs:[]})})})})})};
 const result=await inspect(db,'id',uid);
 assert.equal(result.borrowerLockPresent,true);assert.equal(result.activeOrUnknown,true);
});
