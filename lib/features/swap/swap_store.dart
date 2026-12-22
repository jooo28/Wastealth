import '../../core/release/interaction_write_quota.dart';
import '../../core/release/online_mutation.dart';
import '../../core/release/pending_operation.dart';
import '../safety/pin_attempt.dart';
import '../inventory/shared_inventory.dart';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SwapStore {
  static FirebaseFirestore get db => FirebaseFirestore.instance;
  static String get uid => FirebaseAuth.instance.currentUser!.uid;
  static FieldValue get now => FieldValue.serverTimestamp();
  static CollectionReference<Map<String,dynamic>> get items => db.collection('swap_items');
  static CollectionReference<Map<String,dynamic>> get offers => db.collection('swap_offers');
  static String role(Map<String,dynamic> o) => o['ownerId']==uid?'owner':'proposer';
  static DocumentReference<Map<String,dynamic>> code(String id,String role) => offers.doc(id).collection('codes').doc(role);
  static DocumentReference<Map<String,dynamic>> receipt(String id,String role) => offers.doc(id).collection('receipts').doc(role);
  static Future<void> publish(Map<String,dynamic> data,String inventoryId) => SharedInventory.create(items.doc(inventoryId), {...data,'ownerId':uid,'status':'open','swapId':'','createdAt':now,'updatedAt':now});
  static Future<void> withdraw(String id) {
    final user=uid;
    return OnlineMutation.run(user,(tx) async {
      final ref=items.doc(id);
      final old=await OnlineMutation.read(tx,ref);
      if (old['ownerId']!=user || old['status']!='open') throw StateError('Item changed');
      tx.update(ref,{'status':'withdrawn','updatedAt':now});
    });
  }
  static Future<void> propose(String target,String own,String owner,int cash,String payer,String note) {
    final user=uid;
    return PendingOperation.run<void>(project: db.app.options.projectId, uid: user,
      scope: ['swap-proposal',target,own], newId: () => offers.doc().id, submit: (id) async {
      final ref = offers.doc(id);
      final previous = await OnlineMutation.readCreateReceipt(user,ref);
      if (previous != null) {
        PendingOperation.verifyExisting(previous,
            {'proposerId':user,'ownerId':owner,'ownerItem':target,'proposerItem':own},
            {'cash':cash,'payer':payer,'note':note});
        return;
      }
      await OnlineMutation.run(user,(tx) async {
      final a=await OnlineMutation.read(tx,items.doc(target));
      final b=await OnlineMutation.read(tx,items.doc(own));
      if (a['ownerId']!=owner||b['ownerId']!=user||a['status']!='open'||b['status']!='open') throw StateError('Items changed');
      tx.set(ref,{'ownerId':owner,'proposerId':user,'ownerItem':target,'proposerItem':own,'cash':cash,'payer':payer,'note':note,
        'revision':1,'turnUid':owner,'status':'pending','ownerConfirmed':false,'proposerConfirmed':false,'createdAt':now,'updatedAt':now});
      InteractionWriteQuota.attach(tx,db,user,'swap',ref.id);
      });
    });
  }
  static void expectVersion(Map<String,dynamic> current,Map<String,dynamic> shown) {
    OnlineMutation.expectFields(current,shown,['revision','status','ownerConfirmed','proposerConfirmed','ownerId','proposerId','ownerItem','proposerItem','cash','payer','note','turnUid','updatedAt']);
  }
  static Future<void> counter(String id,Map<String,dynamic> shown,int cash,String payer,String note) => OnlineMutation.run(uid,(tx) async {
    final ref=offers.doc(id),o=(await tx.get(ref)).data()!;expectVersion(o,shown);
    tx.update(ref,{'cash':cash,'payer':payer,'note':note,'revision':(o['revision'] as int)+1,'turnUid':o['ownerId']==uid?o['proposerId']:o['ownerId'],'updatedAt':now});
  });
  static void setItems(Transaction tx,Map<String,dynamic> o,String status,String id) {
    for(final key in ['ownerItem','proposerItem']) {tx.update(items.doc(o[key] as String),{'status':status,'swapId':status=='reserved'?id:'','updatedAt':now});}
  }
  static Future<void> transition(String id,Map<String,dynamic> shown,String status) => OnlineMutation.run(uid,(tx) async {
    final ref=offers.doc(id),o=(await tx.get(ref)).data()!;expectVersion(o,shown);
    if(status=='accepted')setItems(tx,o,'reserved',id);
    if(status=='cancelled'&&o['status']=='accepted')setItems(tx,o,'open',id);
    tx.update(ref,{'status':status,'updatedAt':now});
  });
  static Future<void> issue(String id,Map<String,dynamic> o) {
    final user=uid;
    final random=Random.secure();final pin=List.generate(16,(_)=>random.nextInt(10)).join();
    return OnlineMutation.run(user,(tx) async {
      final current=await OnlineMutation.read(tx,offers.doc(id));
      expectVersion(current,o);
      final mine=current['ownerId']==user?'owner':'proposer';
      final ref=code(id,mine);
      if ((await tx.get(ref)).exists) throw StateError('Code already issued');
      tx.set(ref,{'issuerId':user,'pin':pin,'createdAt':now});
    });
  }
  static Future<void> confirm(String id,Map<String,dynamic> shown,String pin) async {
    final user=uid;
    await PinAttempt.register('swap',id,role(shown),pin);
    await OnlineMutation.run(user,(tx) async {
      final ref=offers.doc(id),o=(await tx.get(ref)).data()!;expectVersion(o,shown);
      final mine=o['ownerId']==user?'owner':'proposer',other=mine=='owner'?'proposer':'owner';
      final complete=o['${other}Confirmed']==true;
      tx.set(receipt(id,mine),{'receiverId':user,'pin':pin,'createdAt':now});
      tx.update(ref,{'${mine}Confirmed':true,'status':complete?'completed':'accepted','updatedAt':now});
      if(complete)setItems(tx,o,'swapped',id);
    });
  }
  static Future<void> review(String id,int rating,String comment) {
    final user=uid;
    return OnlineMutation.run(user,(tx) async {
      final ref=offers.doc(id);
      await OnlineMutation.read(tx,ref);
      final review=ref.collection('reviews').doc(user);
      if ((await tx.get(review)).exists) throw StateError('Already reviewed');
      tx.set(review,{'reviewerId':user,'rating':rating,'comment':comment,'createdAt':now});
    });
  }
}
