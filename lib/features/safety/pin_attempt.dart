import '../../core/release/online_mutation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Commit a bounded guess before attempting the actual handover/return.
/// Firestore rules enforce the same policy; this is not a client-only limit.
class PinAttempt {
  static Future<void> register(String kind,String id,String stage,String guess) async {
    final digits=kind=='swap'?16:12;
    if(guess.length!=digits||!RegExp(r'^[0-9]+$').hasMatch(guess)){throw StateError('Invalid PIN format');}
    final uid=FirebaseAuth.instance.currentUser!.uid;
    final db=FirebaseFirestore.instance;
    final ref=db.collection('pin_attempts').doc(uid).collection('stages').doc('${kind}_${stage}_$id');
    await OnlineMutation.run(uid, (tx) async {
      final old=(await tx.get(ref)).data();
      final start=old?['windowStart'];
      final reset=start is! Timestamp||DateTime.now().difference(start.toDate())>=const Duration(minutes:15);
      final count=reset?1:(old?['count'] as int)+1;
      if(count>5){throw StateError('PIN attempts exhausted; try after the 15-minute window');}
      tx.set(ref,{'kind':kind,'sourceId':id,'stage':stage,'guess':guess,'count':count,
        'windowStart':reset?FieldValue.serverTimestamp():start,'updatedAt':FieldValue.serverTimestamp()});
    });
  }
}
