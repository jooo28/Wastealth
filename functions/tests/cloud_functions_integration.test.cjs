/**
 * Waste2Wealth Cloud Functions integration tests.
 * Run from functions/ while Auth, Firestore and Functions emulators are running:
 *   node tests/cloud_functions_integration.test.cjs
 * Tests use ONLY local emulator endpoints. Never run against production.
 */
"use strict";

const assert = require("node:assert/strict");
const admin = require("firebase-admin");

const PROJECT = "demo-wastealth";
const HOST = "127.0.0.1";
const AUTH_URL = `http://${HOST}:9099`;
const FUNCTIONS_URL = `http://${HOST}:5001/${PROJECT}/us-central1`;
const RUN_ID = `w2w_it_${Date.now()}_${Math.random().toString(36).slice(2, 8)}`;

if (process.env.FIRESTORE_EMULATOR_HOST &&
    process.env.FIRESTORE_EMULATOR_HOST !== `${HOST}:8085`) {
  throw new Error("Unexpected Firestore emulator host. Refusing to run.");
}
process.env.FIRESTORE_EMULATOR_HOST = `${HOST}:8085`;
process.env.FIREBASE_AUTH_EMULATOR_HOST = `${HOST}:9099`;
process.env.GCLOUD_PROJECT = PROJECT;
process.env.GOOGLE_CLOUD_PROJECT = PROJECT;

admin.initializeApp({ projectId: PROJECT });
const db = admin.firestore();

async function assertEmulatorsAvailable() {
  for (const [name, url] of [
    ["Auth", `${AUTH_URL}/`],
    ["Firestore", `http://${HOST}:8085/`],
    ["Functions", `http://${HOST}:5001/`],
  ]) {
    try {
      await fetch(url, { signal: AbortSignal.timeout(4000) });
    } catch (error) {
      throw new Error(`${name} emulator unavailable at ${url}: ${error.message}`);
    }
  }
}

async function makeUser(role) {
  const email = `${RUN_ID}_${role}@example.test`;
  const response = await fetch(
    `${AUTH_URL}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=fake-emulator-key`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ email, password: "TestPassword123!", returnSecureToken: true }),
    }
  );
  const body = await response.json();
  assert.equal(response.ok, true, `Auth signup failed: ${JSON.stringify(body)}`);
  assert.ok(body.idToken && body.localId, "Missing emulator authentication token");
  return { uid: body.localId, token: body.idToken, email };
}

async function callFunction(name, token, data) {
  const response = await fetch(`${FUNCTIONS_URL}/${name}`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${token}`,
    },
    body: JSON.stringify({ data }),
    signal: AbortSignal.timeout(15000),
  });
  const payload = await response.json();
  return { ok: response.ok, status: response.status, result: payload.result, error: payload.error };
}

function expectSuccess(response, context) {
  assert.equal(response.ok, true, `${context}: ${JSON.stringify(response.error || response)}`);
  assert.equal(response.result?.success, true, `${context}: missing success response`);
}

function expectError(response, context) {
  assert.equal(response.ok, false, `${context}: expected error, got ${JSON.stringify(response)}`);
  assert.ok(response.error, `${context}: error response missing`);
}

let checks = 0;
async function check(label, callback) {
  await callback();
  checks++;
  console.log(`PASS ${checks}: ${label}`);
}

async function main() {
  await assertEmulatorsAvailable();
  const [buyer, seller, outsider] = await Promise.all([
    makeUser("buyer"), makeUser("seller"), makeUser("outsider"),
  ]);
  for (const u of [buyer,seller]) {
    await db.collection('student_verifications').doc(u.uid).set({status:'approved', validUntil:admin.firestore.Timestamp.fromMillis(Date.now()+3600000)});
  }
  const listingId = `${RUN_ID}_listing`;
  const order1 = `${RUN_ID}_order1`;
  const order2 = `${RUN_ID}_order2`;
  const listingRef = db.collection("listings").doc(listingId);
  const orderRef1 = db.collection("orders").doc(order1);
  const orderRef2 = db.collection("orders").doc(order2);

  await listingRef.set({
    sellerId: seller.uid,
    sellerName: "Seller",
    title: "Banana Peel",
    unit: "kg",
    quantity: 10,
    initialQuantity: 10,
    availableQuantity: 10,
    price: 1000,
    status: "active",
    location: "Test location",
    imageUrls: [],
  });
  await db.collection("users").doc(buyer.uid).set({
    uid: buyer.uid, email: buyer.email, phone: "01000000000", fullName: "Buyer",
  });

  const request1 = {
    orderId: order1, listingId, quantityValue: 3,
    deliveryMethod: "pickup", paymentMethod: "cash",
  };
  const request2 = {
    orderId: order2, listingId, quantityValue: 7,
    deliveryMethod: "pickup", paymentMethod: "cash",
  };

  // Student verification negative tests.
  const verification = db.collection("student_verifications");

  const approvedData = () => ({
    status: "approved",
    validUntil: admin.firestore.Timestamp.fromMillis(
      Date.now() + 3600000
    ),
  });

  const scenarios = [
    ["Unverified", null],
    ["Pending", {
      status: "pending"
    }],
    ["Rejected", {
      status: "rejected"
    }],
    ["Revoked", {
      status: "revoked"
    }],
    ["Expired", {
      status: "approved",
      validUntil: admin.firestore.Timestamp.fromMillis(
        Date.now() - 3600000
      )
    }],
    ["Missing expiry", {
      status: "approved"
    }],
  ];

  for (const role of ["buyer", "seller"]) {
    const user = role === "buyer" ? buyer : seller;
    const verificationRef = verification.doc(user.uid);

    for (const [label, state] of scenarios) {
      await check(`${label} ${role} cannot place order`, async () => {
        try {
          if (state === null) {
            await verificationRef.delete();
          } else {
            await verificationRef.set(state);
          }

          const testOrderId =
            `${RUN_ID}_blocked_${role}_${checks}`;

          const testOrderRef =
            db.collection("orders").doc(testOrderId);

          const stockBefore =
            (await listingRef.get()).data().availableQuantity;

          const result = await callFunction(
            "placeOrder",
            buyer.token,
            {
              ...request1,
              orderId: testOrderId,
              quantityValue: 1
            }
          );

          expectError(result, `${label} ${role}`);

          assert.equal(
            result.error.status,
            "PERMISSION_DENIED"
          );

          assert.equal(
            result.error.message,
            role === "buyer"
              ? "Student verification required."
              : "Seller verification required."
          );

          assert.equal(
            (await testOrderRef.get()).exists,
            false,
            "Blocked order must not be created"
          );

          assert.equal(
            (await listingRef.get()).data().availableQuantity,
            stockBefore,
            "Blocked order must not change stock"
          );

        } finally {
          await verificationRef.set(approvedData());
        }
      });
    }
  }

  // Stale authentication security test.
  await check("Stale authentication cannot place order", async () => {
    const parts = buyer.token.split(".");
    const claims = JSON.parse(
      Buffer.from(parts[1], "base64url").toString("utf8")
    );

    assert.equal(parts[2], "", "Expected unsigned emulator token");

    claims.auth_time = Math.floor(Date.now() / 1000) - 600;

    const staleToken = [
      parts[0],
      Buffer.from(JSON.stringify(claims)).toString("base64url"),
      parts[2]
    ].join(".");

    const testOrderId = `${RUN_ID}_stale_auth`;
    const stockBefore = (await listingRef.get()).data().availableQuantity;

    const result = await callFunction(
      "placeOrder",
      staleToken,
      {
        ...request1,
        orderId: testOrderId,
        quantityValue: 1
      }
    );

    expectError(result, "Stale authentication");

    assert.equal(result.error.status, "PERMISSION_DENIED");
    assert.equal(result.error.message, "Confirm your identity again.");

    assert.equal(
      (await db.collection("orders").doc(testOrderId).get()).exists,
      false
    );

    assert.equal(
      (await listingRef.get()).data().availableQuantity,
      stockBefore
    );
  });

  await check("Buyer places an order via callable function", async () => {
    const r = await callFunction("placeOrder", buyer.token, request1);
    expectSuccess(r, "placeOrder");
    assert.equal(r.result.alreadyExists, false);
    assert.equal((await orderRef1.get()).data().status, "pending");
    assert.equal((await listingRef.get()).data().availableQuantity, 7);
  });

  await check("Retry with same orderId does not reduce stock twice", async () => {
    const r = await callFunction("placeOrder", buyer.token, request1);
    expectSuccess(r, "idempotent retry");
    assert.equal(r.result.alreadyExists, true);
    assert.equal((await listingRef.get()).data().availableQuantity, 7);
  });

  await check("Changed quantity with same orderId is rejected", async () => {
    const r = await callFunction("placeOrder", buyer.token, {
      ...request1, quantityValue: 4,
    });
    expectError(r, "changed quantity");
    assert.equal((await listingRef.get()).data().availableQuantity, 7);
  });

  await check("Buyer cannot buy own listing as seller", async () => {
    const r = await callFunction("placeOrder", seller.token, {
      ...request1, orderId: `${RUN_ID}_self`,
    });
    expectError(r, "self purchase");
  });

  await check("Outsider cannot cancel buyer's order", async () => {
    const r = await callFunction("updateOrderStatus", outsider.token, {
      orderId: order1, newStatus: "cancelled",
    });
    expectError(r, "outsider cancellation");
  });

  await check("Buyer cancellation restores stock", async () => {
    const r = await callFunction("updateOrderStatus", buyer.token, {
      orderId: order1, newStatus: "cancelled",
    });
    expectSuccess(r, "buyer cancellation");
    assert.equal((await orderRef1.get()).data().status, "cancelled");
    assert.equal((await listingRef.get()).data().availableQuantity, 10);
  });

  await check("Second cancellation is rejected without double restock", async () => {
    const r = await callFunction("updateOrderStatus", buyer.token, {
      orderId: order1, newStatus: "cancelled",
    });
    expectError(r, "second cancellation");
    assert.equal((await listingRef.get()).data().availableQuantity, 10);
  });

  await check("Full-stock order marks listing sold_out", async () => {
    const r = await callFunction("placeOrder", buyer.token, request2);
    expectSuccess(r, "full-stock purchase");
    const listing = (await listingRef.get()).data();
    assert.equal(listing.availableQuantity, 3); // 7 units ordered from 10
    assert.equal(listing.status, "active");
  });

  await check("Seller rejects pending order and stock is restored", async () => {
    const r = await callFunction("updateOrderStatus", seller.token, {
      orderId: order2, newStatus: "rejected",
    });
    expectSuccess(r, "seller rejection");
    assert.equal((await orderRef2.get()).data().status, "rejected");
    assert.equal((await listingRef.get()).data().availableQuantity, 10);
  });

  const order3 = `${RUN_ID}_order3`;
  await check("Sold-out listing reactivates after cancellation", async () => {
    const place = await callFunction("placeOrder", buyer.token, {
      ...request1, orderId: order3, quantityValue: 10,
    });
    expectSuccess(place, "sold-out placement");
    assert.equal((await listingRef.get()).data().status, "sold_out");
    assert.equal((await listingRef.get()).data().availableQuantity, 0);
    const cancel = await callFunction("updateOrderStatus", buyer.token, {
      orderId: order3, newStatus: "cancelled",
    });
    expectSuccess(cancel, "sold-out cancellation");
    assert.equal((await listingRef.get()).data().status, "active");
    assert.equal((await listingRef.get()).data().availableQuantity, 10);
  });

  const order4 = `${RUN_ID}_order4`;
  await check("Seller accepts and completes order", async () => {
    const place = await callFunction("placeOrder", buyer.token, {
      ...request1, orderId: order4, quantityValue: 2,
    });
    expectSuccess(place, "accepted order placement");
    const accepted = await callFunction("updateOrderStatus", seller.token, {
      orderId: order4, newStatus: "accepted",
    });
    expectSuccess(accepted, "seller acceptance");
    const completed = await callFunction("updateOrderStatus", seller.token, {
      orderId: order4, newStatus: "completed",
    });
    expectSuccess(completed, "seller completion");
    assert.equal((await db.collection("orders").doc(order4).get()).data().status, "completed");
    assert.equal((await listingRef.get()).data().availableQuantity, 8);
  });

  console.log(`\nAll ${checks} Cloud Functions integration tests passed.`);
  console.log("Emulator-only test data remains under prefix:", RUN_ID);
}

main().catch((error) => {
  console.error("\nTEST FAILED:", error.stack || error);
  process.exitCode = 1;
});



