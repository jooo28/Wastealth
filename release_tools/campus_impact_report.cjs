'use strict';
// Offline-only operator report from a previously authenticated, encrypted snapshot.
// Counts each canonical event once, not once per participant. No cloud writes.
const fs = require('node:fs');
const {unseal, ROOT, PROJECT, LIMITS} = require('./backend_backup.cjs');
const {sources, eligible} = require('../functions/trust_calculator.cjs');
const fields = ['trades','loans','swaps','giveaways','starterKits','itemsReturned','helpContributions'];
function summary(snapshot, since) {
  const m = snapshot?.summary;
  const asOf = Date.parse(m?.readTime || '');
  if (m?.project !== PROJECT || m.database !== '(default)' || !Number.isFinite(asOf) || asOf > Date.now() || !Number.isFinite(since) || since > asOf || !Array.isArray(snapshot.records) || m.documents !== snapshot.records.length || snapshot.records.length > LIMITS.entries) throw Error('Invalid snapshot or reporting period');
  const counts = Object.fromEntries(fields.map(k => [k,0]));
  const seen = new Set();
  for (const line of snapshot.records) {
    const d = JSON.parse(line);
    if (typeof d.name !== 'string' || !d.name.startsWith(ROOT + '/') || seen.has(d.name)) throw Error('Invalid or duplicate snapshot path');
    seen.add(d.name);
    const path = d.name.slice(ROOT.length+1).split('/');
    if (path.length !== 2 || !Object.hasOwn(sources,path[0])) continue;
    const [source,id] = path;
    const f = d.fields || {};
    const data = {};
    for (const key of [...sources[source], 'status', 'kind']) data[key] = f[key]?.stringValue;
    for (const key of ['createdAt','updatedAt']) data[key] = Date.parse(f[key]?.timestampValue || '');
    for (const key of ['ownerConfirmed','proposerConfirmed']) data[key] = f[key]?.booleanValue;
    if (!eligible({source,id,data},data[sources[source][0]],since,asOf)) continue;
    const category = source === 'orders' ? 'trades' : source === 'lending_loans' ? 'loans' : source === 'swap_offers' ? 'swaps' : source === 'campus_sos' ? 'helpContributions' : ({giveaway:'giveaways',kit:'starterKits',lost:'itemsReturned',found:'itemsReturned'})[data.kind];
    if (category) counts[category]++;
  }
  return {scope:'private operator report; completed records in encrypted snapshot, not unique people/items or environmental savings',since:new Date(since).toISOString(),asOf:new Date(asOf).toISOString(),counts};
}
if (require.main === module) {
  try {
    const [file, cutover, ...extra] = process.argv.slice(2);
    const pw = process.env.WASTEALTH_BACKUP_PASSWORD || '';
    if (!file || extra.length || !/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d+)?Z$/.test(cutover || '') || pw.length < 16) throw Error('Use encrypted snapshot path, explicit UTC cutover and existing private passphrase environment variable');
    if (fs.statSync(file).size > 64*1024*1024) throw Error('Snapshot file exceeds report limit');
    const data = unseal(fs.readFileSync(file,'utf8'),pw);
    console.log(JSON.stringify(summary(data,Date.parse(cutover)),null,2));
  } catch (_) { console.error('Impact report failed. Check encrypted backup, passphrase, snapshot manifest and UTC reporting period. No records printed.'); process.exitCode=1; }
}
module.exports = {summary};
