'use strict';
// Pure deterministic aggregation. Input is supplied ONLY by the trusted operator.
const ms = v => typeof v?.toMillis === 'function' ? v.toMillis() : v instanceof Date ? v.getTime() : typeof v === 'number' ? v : NaN;
const validUid = v => typeof v === 'string' && /^[A-Za-z0-9_-]{1,128}$/.test(v);
const sources = Object.freeze({orders:['sellerId','buyerId'],lending_loans:['lenderId','borrowerId'],swap_offers:['ownerId','proposerId'],campus_posts:['ownerId','selectedUid'],campus_sos:['ownerId','selectedUid']});
function eligible(row, uid, since, now) {
  const d=row.data, pair=sources[row.source];
  if(!d||!pair||!row.id||!pair.every(k=>validUid(d[k]))||d[pair[0]]===d[pair[1]]||!pair.some(k=>d[k]===uid)) return null;
  const created=ms(d.createdAt), finished=ms(d.updatedAt);
  if(!Number.isFinite(created)||!Number.isFinite(finished)||created<since||finished<created||finished>now) return null;
  if(row.source==='lending_loans' ? d.status!=='returned' : row.source==='campus_sos' ? d.status!=='resolved' : d.status!=='completed') return null;
  if(row.source==='swap_offers' && (d.ownerConfirmed!==true||d.proposerConfirmed!==true)) return null;
  if(row.source==='campus_posts' && !['giveaway','kit','lost','found'].includes(d.kind)) return null;
  return {peer:d[pair.find(k=>d[k]!==uid)],created,finished};
}
function reviewPath(row,uid,peer){
  if(row.source==='orders'&&row.data.sellerId===uid)return `reviews/${row.id}_${peer}`;
  if(row.source==='lending_loans')return `lending_reviews/${row.id}_${peer}`;
  if(row.source==='swap_offers')return `swap_offers/${row.id}/reviews/${peer}`;
  return null;
}
function summarize(uid, rows, reviews, since, now){
  if(!validUid(uid)||!Number.isFinite(since)||!Number.isFinite(now)||since>now)throw Error('Invalid aggregation window');
  const out={trades:0,loans:0,borrowedReturns:0,onTimeReturns:0,returnTimingKnown:0,swaps:0,giveaways:0,itemsReturned:0,starterKits:0,studentsHelped:0,completedActivities:0,distinctPeers:0,reviewCount:0,ratingSum:0,distinctReviewers:0,level:'verified'};
  const seen=new Set(), peers=new Set(), reviewers=new Set();
  for(const row of rows){
    const e=eligible(row,uid,since,now);if(!e)continue;
    const key=`${row.source}/${row.id}`;if(seen.has(key))continue;seen.add(key);
    const d=row.data;let counted=true;
    switch(row.source){
      case 'orders':out.trades++;break;
      case 'lending_loans':{
        out.loans++;
        if(d.borrowerId===uid){out.borrowedReturns++;const received=ms(d.receivedAt);if(Number.isFinite(received)&&received>=e.created&&received<=e.finished&&Number.isInteger(d.days)&&d.days>=1&&d.days<=90){out.returnTimingKnown++;if(e.finished<=received+d.days*86400000)out.onTimeReturns++;}}
        break;
      }
      case 'swap_offers':out.swaps++;break;
      case 'campus_posts':{
        const giver=d.kind==='lost'?d.selectedUid:d.ownerId;
        if(giver!==uid){counted=false;break;}
        if(d.kind==='giveaway')out.giveaways++;else if(d.kind==='kit')out.starterKits++;else out.itemsReturned++;
        break;
      }
      case 'campus_sos':if(d.selectedUid===uid)out.studentsHelped++;else counted=false;break;
    }
    if(counted){out.completedActivities++;peers.add(e.peer);}
    const path=reviewPath(row,uid,e.peer), r=path&&reviews.get(path);
    if(!r||r.reviewerId!==e.peer||!Number.isInteger(r.rating)||r.rating<1||r.rating>5||!(ms(r.createdAt)>=e.finished&&ms(r.createdAt)<=now))continue;
    if(row.source==='orders'&&(r.orderId!==row.id||r.reviewedUserId!==uid||r.reviewingSeller!==true))continue;
    if(row.source==='lending_loans'&&(r.loanId!==row.id||r.reviewedId!==uid))continue;
    out.reviewCount++;out.ratingSum+=r.rating;reviewers.add(e.peer);
  }
  out.distinctPeers=peers.size;out.distinctReviewers=reviewers.size;
  // Conservative tiers: no official endorsement, not a fraud-proof score.
  const good=out.reviewCount>=3&&out.distinctReviewers>=3&&out.ratingSum/out.reviewCount>=4;
  if(out.completedActivities>=25&&peers.size>=10&&good&&out.returnTimingKnown>=3&&out.returnTimingKnown===out.borrowedReturns&&out.onTimeReturns===out.returnTimingKnown)out.level='contributor';
  else if(out.completedActivities>=10&&peers.size>=5&&good)out.level='trusted';
  else if(out.completedActivities>=3&&peers.size>=2)out.level='active';
  return out;
}
module.exports={ms,validUid,sources,eligible,reviewPath,summarize};
