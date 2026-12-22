const aliases = {'ক্যালকুলেটর':'calculator','ক্যালকুলেটার':'calculator','বই':'book','বুক':'book','books':'book','ছাতা':'umbrella','চার্জার':'charger','ব্যাগ':'bag','হেডফোন':'headphone','headphones':'headphone','কলম':'pen','খাতা':'notebook','ল্যাপটপ':'laptop','পাওয়ার':'power','পাওয়ার':'power','ব্যাটারি':'battery','কিট':'kit','সায়েন্টিফিক':'scientific'};
export function tokens(s){return new Set(String(s).toLowerCase().replace(/[০-৯]/g,c=>'০১২৩৪৫৬৭৮৯'.indexOf(c)).split(/[^a-z0-9\u0980-\u09ff]+/).filter(Boolean).map(x=>aliases[x]??x));}
export function score(need,title,description){const n=tokens(need),t=tokens(title),d=tokens(description);if(!n.size)return 0;let points=0;for(const x of n)points+=t.has(x)?100:d.has(x)?55:0;return Math.round(points/n.size);}
export function candidate(source,id,d,uid,mode='any'){
 if(!d||typeof d!=='object'||typeof id!=='string'||!id)return null;
 const owner=d[source==='listings'?'sellerId':'ownerId'];if(typeof owner!=='string'||!owner||owner===uid||typeof d.title!=='string'||!d.title)return null;
 let price;
 if(source==='listings'){const q=d.availableQuantity??d.quantity;if(d.status!=='active'||typeof q!=='number'||!Number.isFinite(q)||q<=0||typeof d.price!=='number')return null;const count=d.initialQuantity??d.quantity;price=d.priceType==='unit'?d.price:typeof count==='number'&&count>0?d.price/count:NaN;}
 else if(source==='lending_items'){if(d.available!==true||d.activeLoanId!=='')return null;price=0;}
 else if(source==='campus_posts'){if(d.status!=='open')return null;if(['lost','found'].includes(d.kind)){if(mode!==d.kind||d.selectedUid!=='')return null;price=0;}else{if(!['giveaway','kit'].includes(d.kind))return null;price=d.price;}}
 else if(source==='swap_items'){if(mode!=='swap'||d.status!=='open'||d.swapId!=='')return null;price=0;}
 else return null;
 if(typeof price!=='number'||!Number.isFinite(price)||price<0)return null;
 return {source,id,owner,title:d.title,description:typeof d.description==='string'?d.description:'',price,mode:source==='swap_items'?'swap':source==='campus_posts'&&['lost','found'].includes(d.kind)?d.kind:'market'};
}
export function matches(n,i){
 if(!n||typeof n.query!=='string'||!i||i.owner===n.uid||!['any','buy','borrow','free','swap','lost','found'].includes(n.mode)||!Number.isFinite(n.budget)||n.budget<0)return false;
 const special=['swap','lost','found'].includes(n.mode);
 if(special?(i.mode!==n.mode||n.budget!==0):i.mode!=='market')return false;
 if(!special&&(n.mode==='buy'&&i.source!=='listings'||n.mode==='borrow'&&i.source!=='lending_items'||n.mode==='free'&&i.price!==0||i.price>n.budget))return false;
 return score(n.query,i.title,i.description)>=70;
}
export function approved(d,now=Date.now()){return d?.status==='approved'&&Date.parse(d.validUntil)>now;}
export function choose(n,items,watched){if(n.mode==='buy'&&watched?.source==='listings'&&watched.owner!==n.uid&&Number.isFinite(n.baseline)&&watched.price<n.baseline)return {kind:'drop',item:watched};const found=items.filter(i=>matches(n,i)).sort((a,b)=>score(n.query,b.title,b.description)-score(n.query,a.title,a.description)||a.price-b.price||a.id.localeCompare(b.id));return found.length?{kind:'match',item:found[0]}:null;}
