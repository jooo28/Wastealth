'use strict';
// Optional staging source only. Not exported from index.js; not part of the
// Spark runtime. Deployment of an Auth blocking function requires approval.
const {createHmac} = require('node:crypto');
const {isIP} = require('node:net');
const LIMITS = Object.freeze({ipPerHour: 10, projectPerDay: 100});
const LIVE = new Set(['waste2wealth-bc2b1', 'peeltexer']);
const COL = 'registration_gate_internal';
function stagingProject(project) {
  if (typeof project !== 'string' || !/^[a-z][a-z0-9-]{4,28}[a-z0-9]$/.test(project) || LIVE.has(project) || project.startsWith('demo-')) {
    throw new Error('Distinct staging project required');
  }
  return project;
}
function eventKeys({project, secret, event, now}) {
  stagingProject(project);
  if (typeof secret !== 'string' || secret.length < 32) throw new Error('Registration gate secret required');
  if (!event || event.resource !== `projects/${project}` || typeof event.eventId !== 'string' || event.eventId.length < 1 || event.eventId.length > 256 || typeof event.ipAddress !== 'string' || !isIP(event.ipAddress)) throw new Error('Invalid blocking event');
  if (!Number.isSafeInteger(now) || now < 0) throw new Error('Invalid clock');
  const digest = (value) => createHmac('sha256', secret).update(`${project}:${value}`).digest('hex');
  // Canonicalize IPv6 text, including common IPv4-mapped form. Global cap
  // remains effective across rotating IPs. No raw IP or email is persisted.
  let ip = event.ipAddress.toLowerCase();
  if (isIP(ip) === 6) {
    ip = new URL(`http://[${ip}]/`).hostname;
    const mapped = /^\[::ffff:([a-f0-9]{1,4}):([a-f0-9]{1,4})\]$/.exec(ip);
    if (mapped) {
      const a = parseInt(mapped[1],16), b = parseInt(mapped[2],16);
      ip = `${a >> 8}.${a & 255}.${b >> 8}.${b & 255}`;
    }
  }
  return {ipKey:`ip_${Math.floor(now/3600000)}_${digest(ip)}`, dayKey:`day_${Math.floor(now/86400000)}`,
    eventKey:`event_${digest(event.eventId)}`, expiresAt:new Date(now+7*86400000)};
}
function count(snap) {
  if (!snap.exists) return 0;
  const n = snap.data()?.count;
  if (!Number.isSafeInteger(n) || n < 0) throw new Error('Invalid quota state');
  return n;
}
async function reserveRegistration(db, options) {
  const keys = eventKeys(options);
  const ref = (key) => db.collection(COL).doc(key);
  const eventRef = ref(keys.eventKey), ipRef = ref(keys.ipKey), dayRef = ref(keys.dayKey);
  return db.runTransaction(async tx => {
    const prior = await tx.get(eventRef);
    if (prior.exists) {
      if (prior.data()?.accepted !== true) throw new Error('Invalid event state');
      return true; // one charge for retries of the same provider event
    }
    const ip = count(await tx.get(ipRef)), day = count(await tx.get(dayRef));
    if (ip >= LIMITS.ipPerHour || day >= LIMITS.projectPerDay) return false;
    tx.set(ipRef,{count:ip+1,expiresAt:keys.expiresAt});
    tx.set(dayRef,{count:day+1,expiresAt:keys.expiresAt});
    tx.set(eventRef,{accepted:true,expiresAt:keys.expiresAt});
    return true;
  });
}
// Called only in an explicitly isolated staging functions entry point. The
// existing package manifest deliberately does not install firebase-functions.
function createRegistrationGate() {
  const {beforeUserCreated,HttpsError} = require('firebase-functions/v2/identity');
  const {defineSecret} = require('firebase-functions/params');
  const {initializeApp,getApps} = require('firebase-admin/app');
  const {getFirestore} = require('firebase-admin/firestore');
  const secret = defineSecret('WASTEALTH_REGISTRATION_GATE_SECRET');
  return beforeUserCreated({secrets:[secret]}, async event => {
    try {
      const project = stagingProject(process.env.WASTEALTH_REGISTRATION_GATE_PROJECT);
      if (process.env.GCLOUD_PROJECT !== project || process.env.WASTEALTH_REGISTRATION_GATE_ENABLED !== '1') throw new Error('Staging gate not authorized');
      const app = getApps().find(a=>a.name==='registration-gate') || initializeApp({projectId:project},'registration-gate');
      if (app.options.projectId !== project) throw new Error('Unexpected database target');
      const allowed = await reserveRegistration(getFirestore(app),{project,secret:secret.value(),event,now:Date.now()});
      if (!allowed) throw new HttpsError('resource-exhausted','Registration limit reached. Try again later.');
    } catch (err) {
      if (err instanceof HttpsError) throw err;
      throw new HttpsError('unavailable','Registration temporarily unavailable.');
    }
  });
}
module.exports={LIMITS,eventKeys,reserveRegistration,stagingProject,createRegistrationGate};
