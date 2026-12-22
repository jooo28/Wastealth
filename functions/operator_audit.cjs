'use strict';
const {randomUUID}=require('node:crypto');
const {validUid}=require('./moderation_policy.cjs');
const states={approve:['pending','approved'],reject:['pending','rejected'],revoke:['approved','revoked'],'publish-profile':['approved','approved']};
const sources=['student-console','student-cli','moderation-console','session-cli'];
function operatorContext(source,sessionId=randomUUID()){
 if(!sources.includes(source)||typeof sessionId!=='string'||!/^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/.test(sessionId))throw Error('Invalid operator context');
 return {operatorSource:source,operatorSessionId:sessionId};
}
function studentAudit({action,uid,submission,previousStatus,operator,createdAt}){
 const state=Object.hasOwn(states,action)?states[action]:null;
 if(!state||state[0]!==previousStatus||!validUid(uid)||!/^[A-Za-z0-9]{20}$/.test(submission||'')||!['student-console','student-cli'].includes(operator?.operatorSource))throw Error('Invalid student audit event');
 return {version:1,action,uid,submissionId:submission,previousStatus,nextStatus:state[1],...operatorContext(operator.operatorSource,operator.operatorSessionId),createdAt};
}
function writeStudentAudit(tx,ref,event){tx.create(ref,studentAudit(event));}
module.exports={operatorContext,studentAudit,writeStudentAudit};
