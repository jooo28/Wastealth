const fs = require('node:fs');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { serverTimestamp } = require('firebase/firestore');

(async () => {
  const rules = fs.readFileSync('firestore.rules', 'utf8');
  const env = await initializeTestEnvironment({
    projectId: 'waste2wealth-bc2b1',
    firestore: { host: '127.0.0.1', port: 8080, rules },
  });
  const buyer = env.authenticatedContext('buyer-001').firestore();
  const seller = env.authenticatedContext('seller-001').firestore();
  const stranger = env.authenticatedContext('stranger-001').firestore();
  const guest = env.unauthenticatedContext().firestore();
  let pass = 0, fail = 0;
  async function test(name, fn) {
    try { await fn(); console.log('PASS', name); pass++; return true; }
    catch (e) { console.error('FAIL', name, e.message); fail++; return false; }
  }
  const listingId = 'spark-test-listing';
  const orderId = 'spark-test-order';
  const lp = `listings/${listingId}`;
  const op = `orders/${orderId}`;
  const listing = {
    sellerId: 'seller-001', title: 'Banana peel', price: 1000,
    quantity: 10, initialQuantity: 10, availableQuantity: 10,
    unit: 'kg', location: 'Dhaka', category: 'Fruit Waste',
    imageUrls: [], status: 'active',
  };
  const order = () => ({
    orderId, listingId, buyerId: 'buyer-001', buyerName: 'Buyer',
    buyerEmail: 'buyer@example.com', sellerId: 'seller-001',
    sellerName: 'Seller', itemTitle: 'Banana peel', quantity: '2 kg',
    quantityValue: 2, quantityUnit: 'kg', itemPrice: 200,
    listingLocation: 'Dhaka', category: 'Fruit Waste', imageUrls: [],
    deliveryMethod: 'pickup', deliveryAddress: '', deliveryFee: 0,
    paymentMethod: 'cash', totalPrice: 200, status: 'pending',
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
  });
  try {
    // Reset both fixtures so repeated test runs do not inherit old order state.
    await env.withSecurityRulesDisabled(async ctx => {
      const db = ctx.firestore();
      await db.doc(op).delete();
      await db.doc(lp).set(listing);
    });
    await test('Reject unauthenticated listing read', () => assertFails(guest.doc(lp).get()));
    await test('Allow authenticated listing read', () => assertSucceeds(buyer.doc(lp).get()));
    await test('Reject stranger direct inventory change', () => assertFails(stranger.doc(lp).update({availableQuantity: 1})));
    await test('Reject complete standalone order creation (no stock update)', () => assertFails(buyer.doc(op).set(order())));

    const created = await test('Allow atomic buyer order and stock deduction', async () => {
      const batch = buyer.batch();
      batch.set(buyer.doc(op), order());
      batch.update(buyer.doc(lp), {
        availableQuantity: 8, initialQuantity: 10,
        lastOrderId: orderId, status: 'active', updatedAt: serverTimestamp(),
      });
      await assertSucceeds(batch.commit());
    });
    if (created) {
      await test('Reject stranger accepting order', () => assertFails(stranger.doc(op).update({status: 'accepted', updatedAt: serverTimestamp()})));
      await test('Reject buyer accepting order', () => assertFails(buyer.doc(op).update({status: 'accepted', updatedAt: serverTimestamp()})));
      const accepted = await test('Allow seller accepting order', () => assertSucceeds(seller.doc(op).update({status: 'accepted', updatedAt: serverTimestamp()})));
      if (accepted) {
        await test('Reject buyer completing accepted order', () => assertFails(buyer.doc(op).update({status: 'completed', updatedAt: serverTimestamp()})));
        const completed = await test('Allow seller completing accepted order', () => assertSucceeds(seller.doc(op).update({status: 'completed', updatedAt: serverTimestamp()})));
        if (completed) {
          await test('Reject completed order cancellation', () => assertFails(buyer.doc(op).update({status: 'cancelled', updatedAt: serverTimestamp()})));
        }
      }
    } else {
      console.log('SKIP dependent order-status tests: atomic order creation failed');
    }
  } finally { await env.cleanup(); }
  console.log(`\nRESULT: ${pass} passed, ${fail} failed`);
  process.exitCode = fail ? 1 : 0;
})().catch(e => { console.error(e); process.exitCode = 1; });
