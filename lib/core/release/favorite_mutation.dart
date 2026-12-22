import 'package:cloud_firestore/cloud_firestore.dart';
import 'online_mutation.dart';

/// Explicit desired state, not a read-then-toggle. A repeated request is a
/// no-op, including when the previous commit response was lost.
class FavoriteMutation {
  static Future<void> apply({required String uid, required String listingId,
    required bool desired, required Map<String, dynamic> payload, Object? shownCreatedAt}) async {
    final ref = FirebaseFirestore.instance.collection('favorites').doc('${uid}_$listingId');
    await OnlineMutation.run(uid, (tx) async {
      final existing = (await tx.get(ref)).data();
      if (existing != null && (existing['userId'] != uid || existing['listingId'] != listingId)) {
        throw StateError('Favorite ownership changed');
      }
      if (desired == (existing != null)) return;
      if (desired) {
        tx.set(ref, {...payload, 'favoriteId': ref.id, 'userId': uid,
          'listingId': listingId, 'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp()});
      } else {
        if (existing?['createdAt'] != shownCreatedAt) {
          throw StateError('Favorite changed. Refresh first.');
        }
        tx.delete(ref);
      }
    });
  }
}
