import 'package:cloud_firestore/cloud_firestore.dart';

/// Coordinated rollout only. The matching server marker must remain off until
/// all supported clients use this atomic attachment and emulator tests pass.
class InteractionWriteQuota {
  static const enabled = bool.fromEnvironment('WASTEALTH_INTERACTION_QUOTA');
  static void attach(Transaction tx,FirebaseFirestore db,String uid,String kind,String targetId){
    if(!enabled)return;
    tx.set(db.collection('interaction_write_quota').doc(uid),{
      'kind':kind,'targetId':targetId,'createdAt':FieldValue.serverTimestamp(),
    });
  }
}
