import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/release/online_mutation.dart';

/// Create only missing documents. Never overwrite a profile that another
/// signed-in device has initialized or edited in the meantime.
class ProfileBootstrap {
  static Future<void> ensure({required String uid, required String name,
      required String email, required String phone}) async {
    final db = FirebaseFirestore.instance;
    final privateRef = db.collection('users').doc(uid);
    final publicRef = db.collection('public_profiles').doc(uid);
    await OnlineMutation.run(uid, (tx) async {
      final existing = await tx.get(privateRef);
      final public = await tx.get(publicRef);
      final fields = existing.data();
      if (!existing.exists) {
        tx.set(privateRef, {
          'uid': uid, 'fullName': name, 'email': email, 'phone': phone,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      if (!public.exists) {
        tx.set(publicRef, {
          'uid': uid, 'fullName': fields?['fullName'] ?? name,
          if (fields != null) 'location': fields['location'] ?? '',
          if (fields != null) 'bio': fields['bio'] ?? '',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }
}
