'use strict';
// Marketplace buyer/seller chat integrity (audit 2026-12). Demo emulator only.
// Uses three separate accounts: buyer, seller and an approved outsider.
const { test } = require('node:test');
const { readFileSync } = require('node:fs');
const { resolve } = require('node:path');
const { randomBytes } = require('node:crypto');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const firebase = require('firebase/compat/app'); require('firebase/compat/firestore');
const id = () => randomBytes(10).toString('hex');
const TS = firebase.firestore.Timestamp, FV = firebase.firestore.FieldValue, now = () => FV.serverTimestamp();

test('demo: market chat create, send, read-state and privacy', async () => {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8085') throw Error('Local demo emulator required');
  const env = await initializeTestEnvironment({projectId: 'demo-wastealth', firestore: {host: '127.0.0.1', port: 8085,
    rules: readFileSync(resolve(__dirname, '../../firestore.rules'), 'utf8')}});
  const buyer = id(), seller = id(), outsider = id(), listing = id();
  const db = uid => env.authenticatedContext(uid).firestore();
  const B = db(buyer), S = db(seller), O = db(outsider);
  const chatId = `${listing}_${[buyer, seller].sort().join('_')}`;
  const convo = (overrides = {}, from = buyer, cid = chatId) => ({conversationId: cid, listingId: listing,
    participantIds: [buyer, seller], buyerId: buyer, buyerName: 'Buyer', sellerId: seller, sellerName: 'Seller',
    itemTitle: 'Book', itemPrice: 100, category: 'Paper', imageUrls: [], createdAt: now(),
    lastMessage: 'Is it available?', lastMessageSenderId: from, lastMessageAt: now(),
    buyerUnreadCount: 0, sellerUnreadCount: FV.increment(1), updatedAt: now(), ...overrides});
  const message = (from, to, mid, extra = {}, cid = chatId) => ({messageId: mid, conversationId: cid, senderId: from,
    receiverId: to, text: 'Is it available?', type: 'text', createdAt: now(), ...extra});
  const firstSend = (ctx, data, msg) => { const batch = ctx.batch(); const mid = id();
    batch.set(ctx.doc(`conversations/${data.conversationId}`), data);
    batch.set(ctx.doc(`conversations/${data.conversationId}/messages/${mid}`), msg(mid)); return batch.commit(); };
  const reply = (ctx, from, to, field, peerField, extra = {}) => { const batch = ctx.batch(); const mid = id();
    batch.update(ctx.doc(`conversations/${chatId}`), {lastMessage: 'Yes', lastMessageSenderId: from, lastMessageAt: now(),
      [field]: 0, [peerField]: FV.increment(1), updatedAt: now(), ...extra});
    batch.set(ctx.doc(`conversations/${chatId}/messages/${mid}`), message(from, to, mid)); return batch.commit(); };
  let n = 0;
  const ok = async p => { await assertSucceeds(p); console.log(`PASS ${++n}`); };
  const no = async p => { await assertFails(p); console.log(`PASS ${++n}`); };
  try {
    await env.withSecurityRulesDisabled(async c => { const f = c.firestore();
      for (const u of [buyer, seller, outsider]) await f.doc(`student_verifications/${u}`).set({status: 'approved', validUntil: TS.fromMillis(Date.now() + 3600000)});
      await f.doc(`listings/${listing}`).set({sellerId: seller, title: 'Book', status: 'active'}); });

    await no(firstSend(B, convo({}, buyer, `${listing}_other`), mid => message(buyer, seller, mid, {}, `${listing}_other`)));
    await no(firstSend(B, convo({sellerUnreadCount: 99}), mid => message(buyer, seller, mid)));
    await no(firstSend(B, convo({lastMessageSenderId: seller}), mid => message(buyer, seller, mid)));
    await no(firstSend(B, convo({isAdmin: true}), mid => message(buyer, seller, mid)));
    await no(firstSend(B, convo(), mid => message(buyer, seller, mid, {createdAt: TS.fromMillis(Date.now() + 86400000)})));
    await no(firstSend(B, convo(), mid => message(buyer, seller, mid, {pinned: true})));
    await no(firstSend(O, {...convo({}, outsider), buyerId: outsider, participantIds: [outsider, seller]}, mid => message(outsider, seller, mid)));
    // The legitimate first message, exactly as the Flutter client writes it.
    await ok(firstSend(B, convo(), mid => message(buyer, seller, mid)));

    await ok(S.doc(`conversations/${chatId}`).get());
    await ok(S.collection(`conversations/${chatId}/messages`).orderBy('createdAt').limitToLast(100).get());
    await no(O.doc(`conversations/${chatId}`).get());
    await no(O.collection(`conversations/${chatId}/messages`).limit(10).get());
    await no(O.collection(`conversations/${chatId}/messages`).doc(id()).set(message(outsider, seller, 'x')));

    await ok(reply(S, seller, buyer, 'sellerUnreadCount', 'buyerUnreadCount'));
    await no(reply(S, seller, buyer, 'sellerUnreadCount', 'buyerUnreadCount', {buyerUnreadCount: 50}));
    await no(reply(S, seller, buyer, 'sellerUnreadCount', 'buyerUnreadCount', {lastMessageAt: TS.fromMillis(1)}));
    // Read receipts: each participant may only change their own counter.
    await ok(B.doc(`conversations/${chatId}`).update({buyerUnreadCount: 0, updatedAt: now()}));
    await no(B.doc(`conversations/${chatId}`).update({sellerUnreadCount: 7, updatedAt: now()}));
    await no(B.doc(`conversations/${chatId}`).update({participantIds: [buyer, outsider]}));
    await no(O.doc(`conversations/${chatId}`).update({buyerUnreadCount: 0}));
    // Sent messages are immutable.
    const first = (await S.collection(`conversations/${chatId}/messages`).limit(1).get()).docs[0];
    await no(S.doc(first.ref.path).update({text: 'edited'}));
    await no(B.doc(first.ref.path).delete());
  } finally { await env.cleanup(); }
});
