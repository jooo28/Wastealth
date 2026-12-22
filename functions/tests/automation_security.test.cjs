'use strict';
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');
const {readFileSync}=require('node:fs');const {resolve}=require('node:path');const {randomBytes}=require('node:crypto');
const firebase=require('firebase/compat/app');require('firebase/compat/firestore');
async function main(){
 if(process.env.FIRESTORE_EMULATOR_HOST!=='127.0.0.1:8085')throw Error('Use demo emulator only');
 const env=await initializeTestEnvironment({projectId:'demo-wastealth',firestore:{host:'127.0.0.1',port:8085,rules:readFileSync(resolve(__dirname,'../../firestore.rules'),'utf8')}});
 const id=randomBytes(10).toString('hex'),uid='a'+id,peer='b'+id, A=env.authenticatedContext(uid).firestore(),B=env.authenticatedContext(peer).firestore(),G=env.unauthenticatedContext().firestore();
 const paths=['campus_automation_worker/events','campus_automation_ledger/'+id], notification='notifications/auto_'+id;
 const now=firebase.firestore.Timestamp.now();let count=0;const check=async(label,fn)=>{await fn();console.log(`PASS ${++count}: ${label}`);};
 try{
 await env.withSecurityRulesDisabled(async ctx=>{const db=ctx.firestore();for(const p of paths)await db.doc(p).set({createdAt:now});await db.doc(notification).set({userId:uid,notificationId:'auto_'+id,type:'loan_due',title:'Loan return reminder',message:'Open Wastealth to view the update.',isRead:false,createdAt:now,updatedAt:now});});
 for(const p of paths){await check(`Owner cannot read ${p.split('/')[0]}`,()=>assertFails(A.doc(p).get()));await check(`Guest cannot read ${p.split('/')[0]}`,()=>assertFails(G.doc(p).get()));await check(`Cannot list ${p.split('/')[0]}`,()=>assertFails(A.collection(p.split('/')[0]).limit(5).get()));await check(`Cannot overwrite ${p.split('/')[0]}`,()=>assertFails(A.doc(p).set({createdAt:now})));await check(`Cannot delete ${p.split('/')[0]}`,()=>assertFails(A.doc(p).delete()));await check(`Cannot create ${p.split('/')[0]}`,()=>assertFails(A.collection(p.split('/')[0]).doc(id+'new').set({createdAt:now})));}
 await check('Recipient can read automation notice',()=>assertSucceeds(A.doc(notification).get()));await check('Peer cannot read notice',()=>assertFails(B.doc(notification).get()));await check('Client cannot forge automation notice',()=>assertFails(A.doc(notification+'fake').set({userId:uid,isRead:false})));await check('Cannot modify notification payload',()=>assertFails(A.doc(notification).update({message:'fake'})));await check('Recipient can mark read',()=>assertSucceeds(A.doc(notification).update({isRead:true,updatedAt:firebase.firestore.FieldValue.serverTimestamp()})));await check('Recipient can delete notice without deleting dedup ledger',()=>assertSucceeds(A.doc(notification).delete()));
 console.log(`All ${count} automation security checks passed`);
 }finally{await env.cleanup();}
}
main().catch(e=>{console.error(e);process.exitCode=1;});
