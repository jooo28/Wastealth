'use strict';
const {test}=require('node:test');
const assert=require('node:assert/strict');
const {summary}=require('./campus_impact_report.cjs');
const {ROOT,PROJECT}=require('./backend_backup.cjs');
const since=Date.parse('2025-01-01T00:00:00Z'), asOf='2025-02-01T00:00:00Z';
function row(source,id,values){const fields={};for(const [k,v] of Object.entries({createdAt:'2025-01-02T00:00:00Z',updatedAt:'2025-01-03T00:00:00Z',...values}))fields[k]=k.endsWith('At')?{timestampValue:v}:typeof v==='boolean'?{booleanValue:v}:{stringValue:v};return JSON.stringify({name:`${ROOT}/${source}/${id}`,fields});}
function snap(records){return {summary:{project:PROJECT,database:'(default)',readTime:asOf,documents:records.length},records};}
test('counts completed events once and never includes identifiers',()=>{
 const r=summary(snap([row('orders','order_private',{sellerId:'a',buyerId:'b',status:'completed'}),row('lending_loans','loan',{lenderId:'a',borrowerId:'b',status:'returned'}),row('swap_offers','swap',{ownerId:'a',proposerId:'b',status:'completed',ownerConfirmed:true,proposerConfirmed:true}),row('campus_posts','gift',{ownerId:'a',selectedUid:'b',status:'completed',kind:'giveaway'}),row('campus_posts','lost',{ownerId:'a',selectedUid:'b',status:'completed',kind:'lost'}),row('campus_posts','kit',{ownerId:'a',selectedUid:'b',status:'completed',kind:'kit'}),row('campus_sos','help',{ownerId:'a',selectedUid:'b',status:'resolved'})]),since);
 assert.deepEqual(Object.values(r.counts),[1,1,1,1,1,1,1]);assert(!JSON.stringify(r).includes('order_private'));
});
test('rejects pending, self, missing participants, unconfirmed swap and future or old events',()=>{
 const r=summary(snap([row('orders','a',{sellerId:'a',buyerId:'b',status:'pending'}),row('orders','b',{sellerId:'a',buyerId:'a',status:'completed'}),row('orders','c',{sellerId:'a',status:'completed'}),row('swap_offers','d',{ownerId:'a',proposerId:'b',status:'completed',ownerConfirmed:true}),row('orders','e',{sellerId:'a',buyerId:'b',status:'completed',updatedAt:'2025-03-01T00:00:00Z'}),row('orders','f',{sellerId:'a',buyerId:'b',status:'completed',createdAt:'2024-01-01T00:00:00Z'})]),since);assert(Object.values(r.counts).every(v=>v===0));
});
test('nested records do not contribute and duplicate paths fail closed',()=>{const a=row('orders','a',{sellerId:'a',buyerId:'b',status:'completed'});const d=JSON.parse(a);d.name+='/reviews/a';assert.equal(summary(snap([JSON.stringify(d)]),since).counts.trades,0);assert.throws(()=>summary(snap([a,a]),since));});
test('wrong project, incomplete manifest and future reporting window fail closed',()=>{const s=snap([]);assert.throws(()=>summary({...s,summary:{...s.summary,project:'wrong'}},since));assert.throws(()=>summary({...s,summary:{...s.summary,documents:1}},since));assert.throws(()=>summary(s,Date.parse('2025-03-01')));});
