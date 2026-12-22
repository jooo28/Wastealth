import 'package:cloud_firestore/cloud_firestore.dart';

/// Opt-in candidate for coordinated rules rollout. Existing clients remain
/// compatible until the operator explicitly activates the server marker.
class ChatWriteQuota {
  static const enabled = bool.fromEnvironment('WASTEALTH_CHAT_QUOTA');
  static void attach(Transaction tx, FirebaseFirestore db, String uid,
      String kind, String threadId, String messageId) {
    if (!enabled) return;
    tx.set(db.collection('chat_write_quota').doc(uid), {
      'kind': kind, 'threadId': threadId, 'messageId': messageId,
      'sentAt': FieldValue.serverTimestamp(),
    });
  }
}
