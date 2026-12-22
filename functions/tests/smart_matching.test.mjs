import test from 'node:test';import assert from 'node:assert/strict';
import {tokens,score,candidate,matches,choose,approved} from '../../supabase/functions/smart-campus-alerts/matching.mjs';
const sale={sellerId:'a',title:'Scientific Calculator',description:'good condition',price:900,priceType:'unit',status:'active',quantity:1};
const item=candidate('listings','x',sale,'b');const need={uid:'b',query:'ক্যালকুলেটর',mode:'buy',budget:1000,baseline:1200};
test('Bengali aliases and digits',()=>{assert.deepEqual([...tokens('ক্যালকুলেটর ৯৯১')],['calculator','991']);assert.equal(score('ক্যালকুলেটর','Scientific calculator',''),100);});
test('No false exact prefix or irrelevant match',()=>{assert.equal(score('pen','pencil',''),0);assert.equal(score('calculator','book','calculator'),55);});
test('Budget and mode are hard filters',()=>{assert.equal(matches(need,item),true);assert.equal(matches({...need,budget:899},item),false);assert.equal(matches({...need,mode:'borrow'},item),false);});
test('Sold, unavailable, own listing rejected',()=>{assert.equal(candidate('listings','x',{...sale,status:'sold'},'b'),null);assert.equal(candidate('listings','x',{...sale,quantity:0},'b'),null);assert.equal(candidate('listings','x',sale,'a'),null);});
test('Free borrowing and giveaways, exclude lost posts',()=>{assert.equal(candidate('lending_items','x',{ownerId:'a',title:'Calculator',available:true,activeLoanId:''},'b').price,0);assert.equal(candidate('campus_posts','x',{ownerId:'a',title:'Calculator',kind:'lost',status:'open',price:0},'b'),null);assert.equal(candidate('campus_posts','x',{ownerId:'a',title:'Calculator',kind:'giveaway',status:'open',price:0},'b').price,0);});
test('Actual per-unit pricing',()=>{assert.equal(candidate('listings','x',{...sale,priceType:'total',quantity:3,price:900},'b').price,300);});
test('Price drop takes priority',()=>{assert.equal(choose(need,[item],item).kind,'drop');assert.equal(choose({...need,baseline:800},[item],item).kind,'match');});
test('Expired and revoked verification blocked',()=>{const t=Date.now();assert.equal(approved({status:'approved',validUntil:new Date(t+1000).toISOString()},t),true);assert.equal(approved({status:'approved',validUntil:new Date(t-1000).toISOString()},t),false);assert.equal(approved({status:'revoked',validUntil:new Date(t+1000).toISOString()},t),false);});
test('Special modes are explicit, never free or generic market items',()=>{
 const lost={ownerId:'a',title:'Calculator',description:'public description',kind:'lost',status:'open',selectedUid:'',price:0,question:'private challenge'};
 const swap={ownerId:'a',title:'Calculator',description:'public description',status:'open',swapId:'',estimatedValue:900};
 const l=candidate('campus_posts','lost1',lost,'b','lost');
 const s=candidate('swap_items','swap1',swap,'b','swap');
 assert.equal(matches({...need,mode:'lost',budget:1},l),false);
 assert.equal(matches({...need,mode:'swap',budget:1},s),false);
 assert.equal(l.mode,'lost');assert.equal(s.mode,'swap');assert.equal('question' in l,false);
 for(const mode of ['any','buy','borrow','free','found']){assert.equal(matches({...need,mode},l),false);assert.equal(matches({...need,mode},s),false);}
 assert.equal(matches({...need,mode:'lost',budget:0},l),true);assert.equal(matches({...need,mode:'swap',budget:0},s),true);
 assert.equal(choose({...need,mode:'swap',budget:0},[l,s],s).kind,'match');
 assert.equal(candidate('campus_posts','lost1',{...lost,selectedUid:'c'},'b','lost'),null);
 assert.equal(candidate('swap_items','swap1',{...swap,swapId:'s'},'b','swap'),null);
 assert.equal(candidate('swap_items','swap1',swap,'a','swap'),null);
 assert.equal(candidate('swap_items','swap1',swap,'b'),null);
 assert.equal(candidate('campus_posts','lost1',lost,'b','found'),null);
 assert.equal(candidate('unknown','x',swap,'b','swap'),null);
});
test('Malformed budget and unsupported mode never match',()=>{
 assert.equal(matches({...need,budget:Infinity},item),false);
 assert.equal(matches({...need,budget:-1},item),false);
 assert.equal(matches({...need,mode:'fake'},item),false);
});
