import 'package:cloud_firestore/cloud_firestore.dart';

/// Opt-in client half of the staged order quota. The server timestamp and
/// Firestore rules are authoritative; a client-clock mismatch may cause a
/// safe rejection but cannot authorize an early reset.
/// Read before any other transaction writes; an idempotent existing-order
/// retry must return before reading or attaching a quota.
class OrderWriteQuota {
  static const enabled = bool.fromEnvironment('WASTEALTH_ORDER_QUOTA');
  static const maximum = 20;

  static Future<void> attach(Transaction tx, FirebaseFirestore db,
      String uid, String orderId) async {
    if (!enabled) return;
    final ref = db.collection('order_write_quota').doc(uid);
    final old = (await tx.get(ref)).data();
    final count = old?['count'];
    final window = old?['windowStart'];
    if (old != null && (count is! int || count < 1 || count > maximum || window is! Timestamp)) {
      throw StateError('Order quota state unavailable. Refresh before retrying.');
    }
    final expired = window is Timestamp &&
        DateTime.now().difference(window.toDate()) >= const Duration(minutes: 1);
    final nextCount = count is int && count < maximum && !expired ? count + 1 : 1;
    final reset = nextCount == 1;
    tx.set(ref, {
      'orderId': orderId,
      'count': nextCount,
      'windowStart': reset ? FieldValue.serverTimestamp() : window,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
