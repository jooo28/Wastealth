/**
 * Waste2Wealth Firestore security smoke tests.
 * Run from the functions directory while the Firestore emulator is running:
 *   node tests/firestore_security.test.cjs
 * Local emulator only. Does not deploy or modify production data.
 */
"use strict";

const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require("@firebase/rules-unit-testing");

const { readFileSync } = require("node:fs");
const { resolve } = require("node:path");
const firebase = require("firebase/compat/app");
require("firebase/compat/firestore");

const PROJECT_ID = "demo-wastealth";
const PREFIX = `audit12_${Date.now()}_${Math.random().toString(36).slice(2, 8)}`;
const buyer = `${PREFIX}_buyer`;
const seller = `${PREFIX}_seller`;
const outsider = `${PREFIX}_outsider`;
const listingId = `${PREFIX}_listing`;
const orderId = `${PREFIX}_order`;
const notificationId = `${PREFIX}_notification`;
const favoriteId = `${PREFIX}_favorite`;

async function main() {
  const rulesPath = resolve(__dirname, "../../firestore.rules");
  const rules = readFileSync(rulesPath, "utf8");

  const env = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { host: "127.0.0.1", port: 8085, rules },
  });

  let passed = 0;
  async function check(label, callback) {
    await callback();
    passed++;
    console.log(`PASS ${passed}: ${label}`);
  }

  try {
    const buyerDb = env.authenticatedContext(buyer, {
      email: "buyer@example.test",
    }).firestore();
    const sellerDb = env.authenticatedContext(seller, {
      email: "seller@example.test",
    }).firestore();
    const outsiderDb = env.authenticatedContext(outsider, {
      email: "outsider@example.test",
    }).firestore();
    const guestDb = env.unauthenticatedContext().firestore();

    await env.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await db.collection("users").doc(buyer).set({
        uid: buyer, email: "buyer@example.test", phone: "01000000000",
      });
      await db.collection("listings").doc(listingId).set({
        sellerId: seller,
        status: "active",
        quantity: 10,
        availableQuantity: 10,
        price: 100,
      });
      await db.collection("orders").doc(orderId).set({
        buyerId: buyer,
        sellerId: seller,
        listingId,
        status: "pending",
      });
      await db.collection("notifications").doc(notificationId).set({
        userId: buyer,
        isRead: false,
        type: "order_placed",
      });
    });

    const proofId = 'abcdefghijklmnopqrst';
    // Complete listing as written by the Flutter sell form (no contact fields).
    const newListing = (id, extra={}) => ({listingId:id,sellerId:buyer,sellerName:'Buyer',title:'Synthetic sale',category:'Paper',description:'Test item',quantity:2,initialQuantity:2,availableQuantity:2,unit:'kg',price:50,priceType:'unit',condition:'Used',location:'Campus',negotiable:false,pickupAvailable:true,deliveryAvailable:false,imageUrls:['https://res.cloudinary.com/amt41zp1/image/upload/v1700000000/wastealth_public_0123456789abcdef0123456789abcdef.jpg'],status:'active',createdAt:firebase.firestore.FieldValue.serverTimestamp(),updatedAt:firebase.firestore.FieldValue.serverTimestamp(),...extra});
    const verification = {studentId:'B2200000000',department:'CSE',batch:'17',session:'2022-23',submissionId:proofId,proofPath:`student_id_proofs/${buyer}/${proofId}.jpg`,status:'pending',submittedAt:firebase.firestore.FieldValue.serverTimestamp()};
    await check('Unverified user cannot publish', () => assertFails(buyerDb.collection('listings').doc(`${PREFIX}_blocked`).set(newListing(`${PREFIX}_blocked`))));
    await check('Verification name must be 2-120 characters', () => assertFails(buyerDb.collection('student_verifications').doc(buyer).set({...verification, studentName:'A'})));
    await check('Student cannot self-set verified name', () => assertFails(buyerDb.collection('student_verifications').doc(buyer).set({...verification, verifiedName:'Anyone'})));
    await check('Student cannot self-set reviewer note', () => assertFails(buyerDb.collection('student_verifications').doc(buyer).set({...verification, rejectionReason:'ok'})));
    await check('Student cannot submit as approved', () => assertFails(buyerDb.collection('student_verifications').doc(buyer).set({...verification, status:'approved'})));
    await check('Student cannot submit with expiry', () => assertFails(buyerDb.collection('student_verifications').doc(buyer).set({...verification, validUntil:firebase.firestore.Timestamp.fromMillis(Date.now()+86400000)})));
    await check('Student cannot point proof at another account', () => assertFails(buyerDb.collection('student_verifications').doc(buyer).set({...verification, proofPath:`student_id_proofs/${seller}/${proofId}.jpg`})));
    await check('Student cannot submit for another account', () => assertFails(sellerDb.collection('student_verifications').doc(buyer).set(verification)));
    await check('Student can submit pending verification with name', () => assertSucceeds(buyerDb.collection('student_verifications').doc(buyer).set({...verification, studentName:'Synthetic Student'})));
    await check('Pending verification cannot be resubmitted', () => assertFails(buyerDb.collection('student_verifications').doc(buyer).set({...verification, submissionId:'bcdefghijklmnopqrstu', proofPath:`student_id_proofs/${buyer}/bcdefghijklmnopqrstu.jpg`})));
    await check('Student cannot approve own verification', () => assertFails(buyerDb.collection('student_verifications').doc(buyer).update({status:'approved'})));
    await check('Other student cannot read private verification', () => assertFails(sellerDb.collection('student_verifications').doc(buyer).get()));
    await env.withSecurityRulesDisabled(async ctx => {await ctx.firestore().collection('student_verifications').doc(buyer).update({status:'rejected',rejectionReason:'Photo unreadable'});});
    await check('Rejected student can resubmit (reviewer note replaced)', () => assertSucceeds(buyerDb.collection('student_verifications').doc(buyer).set({...verification, studentName:'Synthetic Student', submissionId:'cdefghijklmnopqrstuv', proofPath:`student_id_proofs/${buyer}/cdefghijklmnopqrstuv.jpg`})));
    await env.withSecurityRulesDisabled(async ctx => {await ctx.firestore().collection('student_verifications').doc(buyer).update({status:'approved',validUntil:firebase.firestore.Timestamp.fromMillis(Date.now()+3600000)});});
    await check('Approved but stale login cannot publish', () => assertFails(buyerDb.collection('listings').doc(`${PREFIX}_stale`).set(newListing(`${PREFIX}_stale`))));
    const recentDb = env.authenticatedContext(buyer,{email:'buyer@example.test',auth_time:Math.floor(Date.now()/1000)}).firestore();
    await check('Approved recent login can publish', () => assertSucceeds(recentDb.collection('listings').doc(`${PREFIX}_verified`).set(newListing(`${PREFIX}_verified`))));
    // Listing create schema (audit fix): listings are readable by every signed-in
    // account, so private contact details and forged stock/status are rejected.
    await check('Listing cannot publish seller phone', () => assertFails(recentDb.collection('listings').doc(`${PREFIX}_phone`).set(newListing(`${PREFIX}_phone`, {sellerPhone:'01700000000'}))));
    await check('Listing cannot publish seller email', () => assertFails(recentDb.collection('listings').doc(`${PREFIX}_email`).set(newListing(`${PREFIX}_email`, {sellerEmail:'a@example.test'}))));
    await check('Listing cannot start sold', () => assertFails(recentDb.collection('listings').doc(`${PREFIX}_sold`).set(newListing(`${PREFIX}_sold`, {status:'sold'}))));
    await check('Listing cannot start with partial stock', () => assertFails(recentDb.collection('listings').doc(`${PREFIX}_stock`).set(newListing(`${PREFIX}_stock`, {availableQuantity:1}))));
    await check('Listing cannot have zero price', () => assertFails(recentDb.collection('listings').doc(`${PREFIX}_price`).set(newListing(`${PREFIX}_price`, {price:0}))));
    await check('Listing image must be the photo provider', () => assertFails(recentDb.collection('listings').doc(`${PREFIX}_img`).set(newListing(`${PREFIX}_img`, {imageUrls:['https://evil.example/x.jpg']}))));
    await check('Listing photo must come from the signed server upload', () => assertFails(recentDb.collection('listings').doc(`${PREFIX}_unsigned`).set(newListing(`${PREFIX}_unsigned`, {imageUrls:['https://res.cloudinary.com/amt41zp1/image/upload/v1/sample.jpg']}))));
    await check('Listing photo must be in the project cloud', () => assertFails(recentDb.collection('listings').doc(`${PREFIX}_cloud`).set(newListing(`${PREFIX}_cloud`, {imageUrls:['https://res.cloudinary.com/othercloud/image/upload/v1700000000/wastealth_public_0123456789abcdef0123456789abcdef.jpg']}))));
    await check('Listing photo URL cannot carry a query', () => assertFails(recentDb.collection('listings').doc(`${PREFIX}_query`).set(newListing(`${PREFIX}_query`, {imageUrls:['https://res.cloudinary.com/amt41zp1/image/upload/v1700000000/wastealth_public_0123456789abcdef0123456789abcdef.jpg?x=1']}))));
    await check('Listing requires at least one photo', () => assertFails(recentDb.collection('listings').doc(`${PREFIX}_noimg`).set(newListing(`${PREFIX}_noimg`, {imageUrls:[]}))));
    await check('Listing ID field must match document', () => assertFails(recentDb.collection('listings').doc(`${PREFIX}_idm`).set(newListing(`${PREFIX}_other`))));
    await check('Listing cannot be published for another seller', () => assertFails(recentDb.collection('listings').doc(`${PREFIX}_imp`).set(newListing(`${PREFIX}_imp`, {sellerId:seller}))));
    await check("Guest cannot read listing", () =>
      assertFails(guestDb.collection("listings").doc(listingId).get()));

    await check("Signed-in buyer can read listing", () =>
      assertSucceeds(buyerDb.collection("listings").doc(listingId).get()));

    await check("Buyer cannot read seller-private user document", () =>
      assertFails(sellerDb.collection("users").doc(buyer).get()));

    await check("Buyer can read own private user document", () =>
      assertSucceeds(buyerDb.collection("users").doc(buyer).get()));

    await check("User can create own public profile", () =>
      assertSucceeds(buyerDb.collection("public_profiles").doc(buyer).set({
        uid: buyer, fullName: "Buyer Test",
      })));

    await check("Other user can read public profile", () =>
      assertSucceeds(sellerDb.collection("public_profiles").doc(buyer).get()));

    await check("Public profile cannot contain private email", () =>
      assertFails(buyerDb.collection("public_profiles").doc(buyer).update({
        email: "exposed@example.test",
      })));

    await check("Buyer cannot create order directly", () =>
      assertFails(buyerDb.collection("orders").doc(`${PREFIX}_neworder`).set({
        buyerId: buyer, sellerId: seller, listingId, status: "pending",
      })));

    await check("Buyer cannot change order status directly", () =>
      assertFails(buyerDb.collection("orders").doc(orderId).update({
        status: "cancelled",
      })));

    await check("Seller cannot change order status directly", () =>
      assertFails(sellerDb.collection("orders").doc(orderId).update({
        status: "accepted",
      })));

    await check("Buyer and seller can read their order", async () => {
      await assertSucceeds(buyerDb.collection("orders").doc(orderId).get());
      await assertSucceeds(sellerDb.collection("orders").doc(orderId).get());
    });

    await check("Outsider cannot read order", () =>
      assertFails(outsiderDb.collection("orders").doc(orderId).get()));

    await check("Buyer cannot change listing stock", () =>
      assertFails(buyerDb.collection("listings").doc(listingId).update({
        availableQuantity: 0,
      })));

    await check("Seller cannot change listing stock directly", () =>
      assertFails(sellerDb.collection("listings").doc(listingId).update({
        availableQuantity: 0,
      })));

    await check("Seller can hide own listing", () =>
      assertSucceeds(sellerDb.collection("listings").doc(listingId).update({
        status: "inactive",
      })));

    await check("Buyer cannot create order notification directly", () =>
      assertFails(buyerDb.collection("notifications").doc(`${PREFIX}_fake`).set({
        userId: seller, isRead: false, type: "order_placed",
      })));

    await check("Notification owner can read notification", () =>
      assertSucceeds(buyerDb.collection("notifications").doc(notificationId).get()));

    await check("Outsider cannot read notification", () =>
      assertFails(outsiderDb.collection("notifications").doc(notificationId).get()));

    await check("Owner can mark notification read", () =>
      assertSucceeds(buyerDb.collection("notifications").doc(notificationId).update({
        isRead: true,
        updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
      })));
    console.log(`\nAll ${passed} tests passed.`);
  } finally {
    await env.cleanup();
  }
}

main().catch((error) => {
  console.error("\nTEST FAILED:", error.message || error);
  process.exitCode = 1;
});
