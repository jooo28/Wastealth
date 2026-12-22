import 'package:cloud_firestore/cloud_firestore.dart';

/// Coordinated rollout only. The server marker must remain absent until all
/// intended clients have been tested with this build flag enabled.
class PublicationWriteQuota {
  static const enabled = bool.fromEnvironment('WASTEALTH_PUBLICATION_QUOTA');

  static void attach(Transaction tx, FirebaseFirestore db, String uid,
      String channel, String targetId) {
    if (!enabled) return;
    tx.set(db.collection('publication_write_quota').doc(uid), {
      'channel': channel,
      'targetId': targetId,
      'publishedAt': FieldValue.serverTimestamp(),
    });
  }
}
