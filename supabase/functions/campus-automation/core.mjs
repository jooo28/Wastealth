// Pure policy. Never use client-provided notification recipients or preview text.
export const validUid = x => typeof x==='string' && /^[A-Za-z0-9_-]{1,128}$/.test(x);
export const validId = x => typeof x==='string' && /^[A-Za-z0-9_-]{1,100}$/.test(x);
export const time = x => typeof x==='string' ? Date.parse(x) : NaN;
export const approved = (d, now) => d?.status==='approved' && time(d.validUntil)>now;
export const fresh = (at,now,since,maxAge=86400000) => Number.isFinite(time(at)) && time(at)>=Math.max(since,now-maxAge) && time(at)<=now;
export const eligibleToken = (d, now) => typeof d?.fcmToken==='string' && d.fcmToken.length>30 && d.fcmToken.length<=4096 && fresh(d.fcmTokenUpdatedAt,now,0,14*86400000);
const pairs={orders:['sellerId','buyerId'],lending_loans:['lenderId','borrowerId'],swap_offers:['ownerId','proposerId'],campus_posts:['ownerId','selectedUid'],campus_sos:['ownerId','selectedUid']};
const states={orders:['pending','accepted','rejected','cancelled','completed'],lending_loans:['pending','accepted','rejected','cancelled','handover','borrowed','returning','returned'],swap_offers:['pending','accepted','rejected','cancelled','completed'],campus_posts:['reserved','handed','completed','cancelled'],campus_sos:['selected','resolved','cancelled']};
export function participants(source,d){const p=pairs[source]?.map(k=>d?.[k]);return p?.every(validUid)&&p[0]!==p[1]?p:null;}
export function statusEvents(source,id,d,now,since){
 const p=participants(source,d);if(!p||!validId(id)||!states[source]?.includes(d.status)||!fresh(d.updatedAt,now,since))return [];
 if(source==='campus_posts'&&!['giveaway','kit','lost','found'].includes(d.kind))return [];
 if(source==='swap_offers'&&d.status==='completed'&&!(d.ownerConfirmed===true&&d.proposerConfirmed===true))return [];
 const version=source==='swap_offers'&&d.status==='pending'?d.revision:0;
 if(!Number.isInteger(version)||version<0||version>10000)return [];
 const recipients=d.status==='pending'?[source==='swap_offers'?d.turnUid:p[0]]:p;
 return recipients.filter(u=>p.includes(u)).map(uid=>({uid,peer:p.find(x=>x!==uid),source,id,kind:source==='orders'?(d.status==='pending'?'order_placed':`order_${d.status}`):'campus_activity',key:`${source}/${id}/${d.status}/${version}/${uid}`}));
}
export function messageEvent(path,m,parent,canonical,now,since,createdAt){
 const [source,id,sub,mid,...extra]=path.split('/');
 if(extra.length||sub!=='messages'||!validId(id)||!validId(mid)||!validUid(m?.senderId)||typeof m.text!=='string'||!m.text.trim()||m.text.length>2000||!fresh(m.createdAt,now,since)||!fresh(createdAt,now,since)||Math.abs(time(m.createdAt)-time(createdAt))>60000)return null;
 let p;
 if(source==='conversations'){
  p=[parent?.sellerId,parent?.buyerId];
  if(parent?.conversationId!==id||m.conversationId!==id||m.messageId!==mid||!Array.isArray(parent?.participantIds)||parent.participantIds.length!==2||!p.every(u=>parent.participantIds.includes(u)))return null;
 }else if(source==='lending_loans')p=participants(source,parent);
 else if(source==='campus_conversations'){
  const kind=parent?.kind, actual=({swap:'swap_offers',campus:'campus_posts',sos:'campus_sos'})[kind];
  if(!actual||!validId(parent?.sourceId)||id!==`${kind}_${parent.sourceId}`)return null;
  p=participants(actual,canonical);
  if(!p||!Array.isArray(parent.participantIds)||parent.participantIds.length!==2||p.some((u,i)=>u!==parent.participantIds[i]))return null;
 }else return null;
 if(!p?.every(validUid)||p[0]===p[1]||!p.includes(m.senderId))return null;
 const uid=p.find(u=>u!==m.senderId);if(source==='conversations'&&m.receiverId!==uid)return null;
 return {uid,peer:m.senderId,source,id,kind:'new_message',key:`${path}/${uid}`};
}
export function reminderEvents(id,d,now,since){
 const p=participants('lending_loans',d);const at=time(d?.receivedAt);
 if(!p||!validId(id)||!['borrowed','returning'].includes(d.status)||!Number.isInteger(d.days)||d.days<1||d.days>90||!Number.isFinite(at)||at<since||at>now)return [];
 const due=at+d.days*86400000,delta=due-now;
 if(delta>86400000)return [];
 const kind=delta<=0?'loan_overdue':'loan_due';
 return (kind==='loan_due'?[p[1]]:p).map(uid=>({uid,peer:p.find(x=>x!==uid),source:'lending_loans',id,kind,key:`loan/${id}/${due}/${kind}/${uid}`}));
}
export function sosEvent(id,d,uid,now,since){if(!validId(id)||!validUid(uid)||!validUid(d?.ownerId)||uid===d.ownerId||d.status!=='open'||!fresh(d.createdAt,now,since,7200000)||!(time(d.expiresAt)>now))return null;return {uid,peer:d.ownerId,source:'campus_sos',id,kind:'campus_sos',key:`sos/${id}/${uid}`};}
export function notification(e,id,at){
 const title=({new_message:'New message',loan_due:'Loan return reminder',loan_overdue:'Loan overdue',campus_sos:'Campus SOS',campus_activity:'Campus activity update',order_placed:'New Order',order_accepted:'Order Accepted',order_rejected:'Order Rejected',order_cancelled:'Order Cancelled',order_completed:'Order Completed'})[e.kind]??'Notification';
 const targetAllowed=validId(e.id)&&((['loan_due','loan_overdue'].includes(e.kind)&&e.source==='lending_loans')||(e.kind==='campus_sos'&&e.source==='campus_sos')||(e.kind==='campus_activity'&&['lending_loans','swap_offers','campus_posts','campus_sos'].includes(e.source)));
 return {notificationId:id,userId:e.uid,actorId:'',orderId:e.source==='orders'?e.id:'',listingId:'',type:e.kind,category:e.kind==='new_message'?'Messages':'Orders',title,message:'Open Wastealth to view the update.',isRead:false,createdAt:at,updatedAt:at,...(targetAllowed?{targetSource:e.source,targetId:e.id}:{})};
}
export function pushPayload(token){return {message:{token,notification:{title:'Wastealth',body:'New update / নতুন আপডেট'},android:{ttl:'300s',notification:{channel_id:'wastealth_updates'}}}};}
