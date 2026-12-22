
"use strict";

const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");

initializeApp();

const db = getFirestore();

const DELIVERY_FEE = 80;
const EPSILON = 0.00001;

function fail(code, message) {
  throw new HttpsError(code, message);
}

function requireUser(request) {
  const uid = request.auth?.uid;

  if (!uid) {
    fail("unauthenticated", "Please log in to continue.");
  }

  return uid;
}

function requireObject(value) {
  if (
    value === null ||
    typeof value !== "object" ||
    Array.isArray(value)
  ) {
    fail("invalid-argument", "Invalid request data.");
  }

  return value;
}

function requireString(value, fieldName, maxLength = 500) {
  if (
    typeof value !== "string" ||
    !value.trim() ||
    value.length > maxLength
  ) {
    fail("invalid-argument", `Invalid ${fieldName}.`);
  }

  return value.trim();
}

function requireDocumentId(value, fieldName) {
  const id = requireString(value, fieldName, 128);

  if (!/^[A-Za-z0-9_-]{1,128}$/.test(id)) {
    fail("invalid-argument", `Invalid ${fieldName}.`);
  }

  return id;
}

function requireQuantity(value) {
  if (
    typeof value !== "number" ||
    !Number.isFinite(value) ||
    value <= 0
  ) {
    fail("invalid-argument", "Quantity must be greater than zero.");
  }

  const rounded = Math.round(value * 10000) / 10000;

  if (Math.abs(value - rounded) > EPSILON) {
    fail(
      "invalid-argument",
      "Quantity supports a maximum of four decimal places."
    );
  }

  return rounded;
}

function requireNonNegativeNumber(value, fieldName) {
  if (
    typeof value !== "number" ||
    !Number.isFinite(value) ||
    value < 0
  ) {
    fail("failed-precondition", `Invalid ${fieldName}.`);
  }

  return value;
}

function roundQuantity(value) {
  return Math.round(value * 10000) / 10000;
}

function formatQuantity(value) {
  return Number(value.toFixed(2)).toString();
}

function safeString(value, fallback = "") {
  return typeof value === "string" ? value.trim() : fallback;
}

function safeImages(value) {
  if (!Array.isArray(value)) {
    return [];
  }

  return value
    .filter((item) => typeof item === "string" && item.trim())
    .map((item) => item.trim());
}

function statusError() {
  fail(
    "failed-precondition",
    "This order can no longer be updated to the requested status."
  );
}

exports.placeOrder = onCall(
  {
    region: "us-central1",
    timeoutSeconds: 60,
    memory: "256MiB",
  },
  async (request) => {
    const buyerId = requireUser(request);
    const authTime = request.auth.token.auth_time;
    if (!Number.isInteger(authTime) || authTime < Date.now() / 1000 - 300) {
      fail("permission-denied", "Confirm your identity again.");
    }
    const input = requireObject(request.data);

    const listingId = requireDocumentId(
      input.listingId,
      "listingId"
    );

    const orderId = requireDocumentId(
      input.orderId,
      "orderId"
    );

    const requestedQuantity = requireQuantity(
      input.quantityValue
    );

    const deliveryMethod = requireString(
      input.deliveryMethod,
      "deliveryMethod",
      20
    );

    if (
      deliveryMethod !== "pickup" &&
      deliveryMethod !== "delivery"
    ) {
      fail("invalid-argument", "Invalid delivery method.");
    }

    const deliveryAddress =
      deliveryMethod === "delivery"
        ? requireString(
            input.deliveryAddress,
            "deliveryAddress",
            1000
          )
        : "";

    if (
      input.paymentMethod !== undefined &&
      input.paymentMethod !== "cash"
    ) {
      fail(
        "invalid-argument",
        "Only cash payment is supported."
      );
    }

    const listingRef = db.collection("listings").doc(listingId);
    const orderRef = db.collection("orders").doc(orderId);
    const buyerRef = db.collection("users").doc(buyerId);
    const notificationRef = db.collection("notifications").doc();

    const result = await db.runTransaction(async (transaction) => {
      // All reads happen before any writes.
      const orderSnapshot = await transaction.get(orderRef);

      // A retry with the same orderId must not reduce stock twice.
      if (orderSnapshot.exists) {
        const existingOrder = orderSnapshot.data() || {};

        // Idempotent retries are safe only when the payload is identical.
        // Do not silently treat a changed quantity or delivery as success.
        if (
          existingOrder.buyerId === buyerId &&
          existingOrder.listingId === listingId &&
          existingOrder.quantityValue === requestedQuantity &&
          existingOrder.deliveryMethod === deliveryMethod &&
          safeString(existingOrder.deliveryAddress) === deliveryAddress &&
          safeString(existingOrder.paymentMethod, "cash") === "cash"
        ) {
          return {
            success: true,
            orderId,
            alreadyExists: true,
          };
        }

        fail(
          "already-exists",
          "This order ID belongs to another request."
        );
      }

      const listingSnapshot = await transaction.get(listingRef);
      const buyerSnapshot = await transaction.get(buyerRef);
      const buyerVerification = await transaction.get(db.collection("student_verifications").doc(buyerId));
      function approved(snap) {
        const d = snap.data();
        return d?.status === "approved" && typeof d.validUntil?.toMillis === "function" && d.validUntil.toMillis() > Date.now();
      }
      if (!approved(buyerVerification)) fail("permission-denied", "Student verification required.");

      if (!listingSnapshot.exists) {
        fail("not-found", "Listing not found.");
      }

      const listing = listingSnapshot.data() || {};
      const buyer = buyerSnapshot.exists
        ? buyerSnapshot.data() || {}
        : {};

      const sellerId = safeString(listing.sellerId);

      if (!sellerId) {
        fail(
          "failed-precondition",
          "This listing has no valid seller."
        );
      }

      const sellerVerification = await transaction.get(db.collection("student_verifications").doc(sellerId));
      if (!approved(sellerVerification)) fail("permission-denied", "Seller verification required.");
      if (sellerId === buyerId) {
        fail(
          "permission-denied",
          "You cannot purchase your own listing."
        );
      }

      const listingStatus = safeString(
        listing.status,
        "active"
      );

      if (listingStatus !== "active") {
        fail(
          "failed-precondition",
          "This listing is not available."
        );
      }

      const initialQuantity = requireNonNegativeNumber(
        listing.initialQuantity ?? listing.quantity,
        "initial quantity"
      );

      const availableQuantity = requireNonNegativeNumber(
        listing.availableQuantity ?? listing.quantity,
        "available quantity"
      );

      const listingPrice = requireNonNegativeNumber(
        listing.price,
        "listing price"
      );

      if (initialQuantity <= 0) {
        fail(
          "failed-precondition",
          "Invalid listing quantity."
        );
      }

      if (
        availableQuantity > initialQuantity + EPSILON
      ) {
        fail(
          "failed-precondition",
          "Listing stock is inconsistent."
        );
      }

      if (
        requestedQuantity > availableQuantity + EPSILON
      ) {
        fail(
          "failed-precondition",
          "Not enough stock is available."
        );
      }

      const remainingQuantity = Math.max(
        0,
        roundQuantity(
          availableQuantity - requestedQuantity
        )
      );

      const itemPrice = Math.round(
        (listingPrice * requestedQuantity) /
          initialQuantity
      );

      const deliveryFee =
        deliveryMethod === "delivery" ? DELIVERY_FEE : 0;

      const totalPrice = itemPrice + deliveryFee;

      const title = safeString(
        listing.title,
        "Untitled listing"
      );

      const unit = safeString(
        listing.unit,
        "unit"
      );

      const buyerName = safeString(
        buyer.fullName,
        safeString(
          request.auth?.token?.name,
          "A buyer"
        )
      );

      const buyerEmail = safeString(
        buyer.email,
        safeString(request.auth?.token?.email)
      );

      const sellerName = safeString(
        listing.sellerName,
        "Seller"
      );

      const orderData = {
        orderId,
        listingId,

        buyerId,
        buyerName,
        buyerEmail,

        sellerId,
        sellerName,

        itemTitle: title,

        quantity: `${formatQuantity(requestedQuantity)} ${unit}`,
        quantityValue: requestedQuantity,
        quantityUnit: unit,

        itemPrice,
        listingLocation: listing.location ?? "",
        category: listing.category ?? "",
        imageUrls: safeImages(listing.imageUrls),

        deliveryMethod,
        deliveryAddress,
        deliveryFee,

        paymentMethod: "cash",
        totalPrice,

        status: "pending",

        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      };

      transaction.update(listingRef, {
        initialQuantity,
        availableQuantity: remainingQuantity,
        status:
          remainingQuantity <= EPSILON
            ? "sold_out"
            : "active",
        updatedAt: FieldValue.serverTimestamp(),
      });

      transaction.create(orderRef, orderData);

      transaction.create(notificationRef, {
        notificationId: notificationRef.id,

        userId: sellerId,
        actorId: buyerId,

        orderId,
        listingId,

        type: "order_placed",
        category: "Orders",
        title: "New Order",

        message:
          `${buyerName} placed an order for ${title}.`,

        isRead: false,

        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });

      return {
        success: true,
        orderId,
        alreadyExists: false,
        itemPrice,
        deliveryFee,
        totalPrice,
        remainingQuantity,
      };
    });

    return result;
  }
);

exports.updateOrderStatus = onCall(
  {
    region: "us-central1",
    timeoutSeconds: 60,
    memory: "256MiB",
  },
  async (request) => {
    const userId = requireUser(request);
    const input = requireObject(request.data);

    const orderId = requireDocumentId(
      input.orderId,
      "orderId"
    );

    const newStatus = requireString(
      input.newStatus,
      "newStatus",
      20
    );

    const allowedStatuses = [
      "accepted",
      "rejected",
      "cancelled",
      "completed",
    ];

    if (!allowedStatuses.includes(newStatus)) {
      fail(
        "invalid-argument",
        "Invalid order status."
      );
    }

    const orderRef = db.collection("orders").doc(orderId);
    const notificationRef = db
      .collection("notifications")
      .doc();

    return db.runTransaction(async (transaction) => {
      const orderSnapshot = await transaction.get(orderRef);

      if (!orderSnapshot.exists) {
        fail("not-found", "Order not found.");
      }

      const order = orderSnapshot.data() || {};

      const buyerId = safeString(order.buyerId);
      const sellerId = safeString(order.sellerId);
      const listingId = safeString(order.listingId);

      const currentStatus = safeString(order.status);

      const isBuyer = userId === buyerId;
      const isSeller = userId === sellerId;

      if (!isBuyer && !isSeller) {
        fail(
          "permission-denied",
          "You are not allowed to update this order."
        );
      }

      let validTransition = false;

      if (isBuyer) {
        validTransition =
          currentStatus === "pending" &&
          newStatus === "cancelled";
      }

      if (isSeller) {
        validTransition =
          (currentStatus === "pending" &&
            (newStatus === "accepted" ||
              newStatus === "rejected")) ||
          (currentStatus === "accepted" &&
            newStatus === "completed");
      }

      if (!validTransition) {
        statusError();
      }

      const shouldRestock =
        newStatus === "cancelled" ||
        newStatus === "rejected";

      let listingRef = null;
      let listingSnapshot = null;

      if (shouldRestock) {
        if (!listingId) {
          fail(
            "failed-precondition",
            "Order has no listing ID."
          );
        }

        listingRef = db.collection("listings").doc(listingId);
        listingSnapshot = await transaction.get(listingRef);

        if (!listingSnapshot.exists) {
          fail(
            "failed-precondition",
            "Cannot restore stock because the listing is missing."
          );
        }
      }

      const buyerName = safeString(
        order.buyerName,
        "Buyer"
      );

      const sellerName = safeString(
        order.sellerName,
        "Seller"
      );

      const itemTitle = safeString(
        order.itemTitle,
        "the item"
      );

      let recipientId;
      let notificationType;
      let notificationTitle;
      let notificationMessage;

      switch (newStatus) {
        case "cancelled":
          recipientId = sellerId;
          notificationType = "order_cancelled";
          notificationTitle = "Order Cancelled";
          notificationMessage =
            `${buyerName} cancelled the order for ${itemTitle}.`;
          break;

        case "accepted":
          recipientId = buyerId;
          notificationType = "order_accepted";
          notificationTitle = "Order Accepted";
          notificationMessage =
            `${sellerName} accepted your order for ${itemTitle}.`;
          break;

        case "rejected":
          recipientId = buyerId;
          notificationType = "order_rejected";
          notificationTitle = "Order Rejected";
          notificationMessage =
            `${sellerName} rejected your order for ${itemTitle}.`;
          break;

        case "completed":
          recipientId = buyerId;
          notificationType = "order_completed";
          notificationTitle = "Order Completed";
          notificationMessage =
            `Your order for ${itemTitle} has been marked as completed.`;
          break;

        default:
          statusError();
      }

      if (!recipientId) {
        fail(
          "failed-precondition",
          "Notification recipient is missing."
        );
      }

      if (shouldRestock) {
        const listing = listingSnapshot.data() || {};

        if (
          safeString(listing.sellerId) !== sellerId
        ) {
          fail(
            "failed-precondition",
            "Order and listing seller do not match."
          );
        }

        const quantityToRestore = requireQuantity(
          order.quantityValue
        );

        const initialQuantity = requireNonNegativeNumber(
          listing.initialQuantity ?? listing.quantity,
          "initial quantity"
        );

        const availableQuantity = requireNonNegativeNumber(
          listing.availableQuantity ?? listing.quantity,
          "available quantity"
        );

        const restoredQuantity = roundQuantity(
          availableQuantity + quantityToRestore
        );

        if (
          restoredQuantity >
          initialQuantity + EPSILON
        ) {
          fail(
            "failed-precondition",
            "Restoring this order would exceed the original stock."
          );
        }

        const listingStatus = safeString(
          listing.status,
          "active"
        );

        transaction.update(listingRef, {
          availableQuantity: Math.min(
            initialQuantity,
            restoredQuantity
          ),

          // Do not reactivate a manually inactive listing.
          status:
            listingStatus === "sold_out"
              ? "active"
              : listingStatus,

          updatedAt: FieldValue.serverTimestamp(),
        });
      }

      transaction.update(orderRef, {
        status: newStatus,
        updatedAt: FieldValue.serverTimestamp(),
      });

      transaction.create(notificationRef, {
        notificationId: notificationRef.id,

        userId: recipientId,
        actorId: userId,

        orderId,
        listingId,

        type: notificationType,
        category: "Orders",

        title: notificationTitle,
        message: notificationMessage,

        isRead: false,

        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });

      return {
        success: true,
        orderId,
        status: newStatus,
      };
    });
  }
);
