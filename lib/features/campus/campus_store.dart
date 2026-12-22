import 'kit_components.dart';
import '../../core/release/interaction_write_quota.dart';
import '../../core/release/online_mutation.dart';
import '../safety/pin_attempt.dart';
import '../inventory/shared_inventory.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../lending/lending_store.dart';

class CampusStore {
  static CollectionReference<Map<String, dynamic>> get posts =>
      FirebaseFirestore.instance.collection('campus_posts');
  static String get uid => FirebaseAuth.instance.currentUser!.uid;
  static FieldValue get now => FieldValue.serverTimestamp();
  static DocumentReference<Map<String, dynamic>> claim(String id, String applicant) => posts.doc(id).collection('claims').doc(applicant);
  static DocumentReference<Map<String, dynamic>> secret(String id, String stage) => posts.doc(id).collection('private').doc(stage);
  static Future<void> post({required String kind, required String title, required String description, required String location, required String department, required String question, required int price, String imageUrl = '', String? inventoryId, List<KitComponent> kitComponents = const []}) => SharedInventory.create(posts.doc(inventoryId), {
    'ownerId': uid, 'kind': kind, 'title': title, 'description': description,
    'location': location, 'department': department, 'question': question, 'price': price,
    if (imageUrl.isNotEmpty) 'imageUrl': imageUrl,
    if (kind == 'kit' && kitComponents.isNotEmpty) 'kitComponents': kitComponents.map((c) => c.toMap()).toList(),
    'status': 'open', 'selectedUid': '', 'createdAt': now, 'updatedAt': now,
  });
  static Future<void> apply(String id, String answer) {
    final user = uid;
    return OnlineMutation.run(user, (tx) async {
      await OnlineMutation.read(tx, posts.doc(id));
      final target = claim(id,user);
      if ((await tx.get(target)).exists) throw StateError('Application already exists');
      tx.set(target, {'applicantId':user,'answer':answer,'active':true,'createdAt':now,'updatedAt':now});
      InteractionWriteQuota.attach(tx,FirebaseFirestore.instance,user,'claim',id);
    });
  }
  static Future<void> withdraw(String id) {
    final user = uid;
    return OnlineMutation.run(user, (tx) async {
      await OnlineMutation.read(tx, posts.doc(id));
      final target = claim(id,user);
      final old = await OnlineMutation.read(tx, target);
      if (old['active'] != true) throw StateError('Application changed');
      tx.update(target, {'active':false,'updatedAt':now});
    });
  }
  static Future<void> select(String id, String applicant, Map<String,dynamic> shown, String account) => _status(id, shown, account, {'status':'reserved','selectedUid':applicant});
  static Future<void> cancel(String id, Map<String,dynamic> shown, String account) => _status(id, shown, account, {'status':'cancelled'});
  static Future<void> _status(String id, Map<String,dynamic> shown, String user, Map<String,dynamic> updates) {
    return OnlineMutation.run(user, (tx) async {
      final ref = posts.doc(id);
      final old = await OnlineMutation.read(tx, ref);
      if (old['ownerId'] != user) throw StateError('Not owner');
      OnlineMutation.expectFields(old,shown,['ownerId','status','selectedUid','updatedAt']);
      if (updates['status']=='reserved') {
        final applicant=await OnlineMutation.read(tx,claim(id,updates['selectedUid'] as String));
        if (applicant['active'] != true) throw StateError('Application changed');
      }
      tx.update(ref, {...updates,'updatedAt':now});
    });
  }
  static String giver(Map<String,dynamic> p) => (p['kind']=='lost' ? p['selectedUid'] : p['ownerId']) as String;
  static String receiver(Map<String,dynamic> p) => (p['kind']=='lost' ? p['ownerId'] : p['selectedUid']) as String;
  static Future<void> handover(String id) {
    final user = uid;
    final pin = LendingStore.newCode();
    return OnlineMutation.run(user, (tx) async {
      final ref = posts.doc(id);
      final old = await OnlineMutation.read(tx, ref);
      if (old['status'] != 'reserved' || giver(old) != user) throw StateError('Handover changed');
      tx.set(secret(id,'handover'),{'issuerId':user,'pin':pin,'createdAt':now});
      tx.update(ref,{'status':'handed','updatedAt':now});
    });
  }
  static Future<void> receive(String id, String pin) async {
    final user = uid;
    await PinAttempt.register('campus',id,'receipt',pin);
    await OnlineMutation.run(user, (tx) async {
      final ref = posts.doc(id);
      final old = await OnlineMutation.read(tx, ref);
      if (old['status'] != 'handed' || receiver(old) != user) throw StateError('Receipt changed');
      tx.set(secret(id,'receipt'),{'receiverId':user,'pin':pin,'createdAt':now});
      tx.update(ref,{'status':'completed','updatedAt':now});
    });
  }
  static Future<void> report(String id,String reason) {
    final user = uid;
    return OnlineMutation.run(user, (tx) async {
      await OnlineMutation.read(tx, posts.doc(id));
      final ref = posts.doc(id).collection('reports').doc(user);
      if ((await tx.get(ref)).exists) throw StateError('Already reported');
      tx.set(ref,{'reason':reason,'createdAt':now});
    });
  }
}
