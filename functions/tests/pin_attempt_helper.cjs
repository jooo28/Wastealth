'use strict';
const firebase=require('firebase/compat/app');require('firebase/compat/firestore');
const now=()=>firebase.firestore.FieldValue.serverTimestamp();
const attemptRef=(db,uid,kind,id,stage)=>db.doc(`pin_attempts/${uid}/stages/${kind}_${stage}_${id}`);
async function attempt(db,uid,kind,id,stage,guess){
 const ref=attemptRef(db,uid,kind,id,stage);
 return db.runTransaction(async tx=>{
  const old=(await tx.get(ref)).data();
  const reset=!old||Date.now()-old.windowStart.toMillis()>=900000;
  tx.set(ref,{kind,sourceId:id,stage,guess,count:reset?1:old.count+1,windowStart:reset?now():old.windowStart,updatedAt:now()});
 });
}
module.exports={attempt,attemptRef};
