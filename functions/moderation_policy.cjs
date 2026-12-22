'use strict';
const validUid=x=>typeof x==='string'&&/^[A-Za-z0-9_-]{1,128}$/.test(x);
const validCase=x=>typeof x==='string'&&/^(student|listing|lend_item|swap_item|loan|order|swap|campus|sos|chat|context_chat)_[A-Za-z0-9_-]{1,180}$/.test(x);
const transitions={pending:['reviewing','resolved','dismissed'],reviewing:['resolved','dismissed'],resolved:[],dismissed:[]};
function decision(previous,next,note){
 if(!Object.hasOwn(transitions,previous)||!transitions[previous].includes(next))throw Error('Invalid or stale case transition');
 if(typeof note!=='string'||note.trim().length<10||note.trim().length>1000)throw Error('A private decision note (10–1000 characters) is required');
 return {status:next,note:note.trim()};
}
const esc=x=>String(x??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
module.exports={validUid,validCase,decision,esc,transitions};
