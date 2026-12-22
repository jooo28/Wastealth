import '../../core/release/online_mutation.dart';
import '../../core/release/pending_operation.dart';
import '../../services/public_item_upload.dart';
import '../../core/release/publication_write_quota.dart';
import '../../core/release/interaction_write_quota.dart';
import '../safety/pin_attempt.dart';
import '../inventory/shared_inventory.dart';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

typedef LendingDoc = QueryDocumentSnapshot<Map<String, dynamic>>;

class LendingStore {
  LendingStore._();
  static FirebaseFirestore get db => FirebaseFirestore.instance;
  static String get uid => FirebaseAuth.instance.currentUser!.uid;
  static CollectionReference<Map<String, dynamic>> get items => db.collection('lending_items');
  static CollectionReference<Map<String, dynamic>> get loans => db.collection('lending_loans');
  static CollectionReference<Map<String, dynamic>> get wanted => db.collection('lending_wanted');
  static CollectionReference<Map<String, dynamic>> get reviews => db.collection('lending_reviews');
  static DocumentReference<Map<String, dynamic>> lock(String user) => db.collection('lending_borrower_locks').doc(user);
  static DocumentReference<Map<String, dynamic>> code(String id, String stage) => db.collection('lending_codes').doc('${id}_$stage');
  static FieldValue get now => FieldValue.serverTimestamp();
  static String newCode() {
    final random = Random.secure();
    return List.generate(12, (_) => random.nextInt(10)).join();
  }
  static Future<String> uploadPhoto(XFile image, String account) =>
      PublicItemUpload.upload(image, account);
  static Future<void> postItem({required String title, required String description, required String condition, required String location, required int maxDays, required String imageUrl, String wantedId = '', required String inventoryId}) async {
    await SharedInventory.create(items.doc(inventoryId), {'ownerId':uid,'title':title,'description':description,'condition':condition,'location':location,'maxDays':maxDays,'imageUrl':imageUrl,'wantedId':wantedId,'activeLoanId':'','available':true,'createdAt':now,'updatedAt':now});
  }
  static Future<void> postWanted(String title,String description,int days) async {
    final owner = uid;
    await PendingOperation.run<void>(project: db.app.options.projectId, uid: owner,
      scope: ['lending-wanted-publication'], newId: () => wanted.doc().id, submit: (id) async {
      final ref = wanted.doc(id);
      final matched = await OnlineMutation.runResult<bool>(owner, (tx) async {
        final existing = (await tx.get(ref)).data();
        if (existing != null) {
          return PendingOperation.matchesExisting(existing, {'ownerId':owner},
              {'title':title,'description':description,'days':days});
        }
        tx.set(ref, {'ownerId':owner,'title':title,'description':description,'days':days,'open':true,'createdAt':now,'updatedAt':now});
        PublicationWriteQuota.attach(tx, db, owner, 'lending_wanted', ref.id);
        return true;
      });
      if (!matched) throw const PreviousOperationCommitted();
    });
  }
  static Future<void> setAvailability(String id, bool available, String expectedUid, Map<String,dynamic> shown) =>
      OnlineMutation.run(expectedUid, (tx) async {
        final ref = items.doc(id);
        final data = await OnlineMutation.read(tx, ref);
        if (data['ownerId'] != expectedUid || data['activeLoanId'] != '') {
          throw StateError('Item is unavailable');
        }
        OnlineMutation.expectFields(data,shown,['ownerId','available','activeLoanId','updatedAt']);
        if (data['available'] != available) {
          tx.update(ref, {'available': available, 'updatedAt': now});
        }
      });
  static Future<void> closeWanted(String id, String expectedUid) =>
      OnlineMutation.run(expectedUid, (tx) async {
        final ref = wanted.doc(id);
        final data = await OnlineMutation.read(tx, ref);
        if (data['ownerId'] != expectedUid) throw StateError('Request unavailable');
        if (data['open'] == true) {
          tx.update(ref, {'open': false, 'updatedAt': now});
        }
      });
  static Future<void> regenerateCode(String id, String stage, String expectedUid) {
    if (!['handover', 'return'].contains(stage)) throw ArgumentError('Invalid stage');
    final pin = newCode();
    return OnlineMutation.run(expectedUid, (tx) async {
      final loan = await OnlineMutation.read(tx, loans.doc(id));
      final handover = stage == 'handover';
      if (loan['status'] != (handover ? 'handover' : 'returning') ||
          loan[handover ? 'lenderId' : 'borrowerId'] != expectedUid) {
        throw StateError('Loan changed');
      }
      tx.set(code(id, stage), {'loanId': id, 'stage': stage,
        'issuerId': expectedUid, 'code': pin, 'createdAt': now});
    });
  }
  static Future<void> request(String itemId,int days,String reason,Map<String,dynamic> shown,String borrower) async {
    await PendingOperation.run<void>(project: db.app.options.projectId, uid: borrower,
      scope: ['loan-request', itemId], newId: () => loans.doc().id, submit: (id) async {
      final ref = loans.doc(id);
      final previous = await OnlineMutation.readCreateReceipt(borrower, ref);
      if (previous != null) {
        PendingOperation.verifyExisting(previous, {'borrowerId':borrower,'itemId':itemId},
            {'days':days,'reason':reason});
        return;
      }
      await OnlineMutation.run(borrower, (tx) async {
      final itemRef = items.doc(itemId);
      final item = (await tx.get(itemRef)).data();
      final currentLock = await tx.get(lock(borrower));
      if (item != null) {
        OnlineMutation.expectFields(item,shown,['ownerId','available','activeLoanId','maxDays','updatedAt']);
      }
      if (currentLock.exists || item == null || item['ownerId'] == borrower || item['available'] != true || item['activeLoanId'] != '' || days < 1 || days > (item['maxDays'] as int)) throw StateError('unavailable');
      tx.set(ref, {'itemId':itemId,'title':item['title'],'lenderId':item['ownerId'],'borrowerId':borrower,'days':days,'maxDays':item['maxDays'],'reason':reason,'status':'pending','createdAt':now,'updatedAt':now,'receivedAt':null,'requestedDays':0,'confirmation':''});
      tx.update(itemRef, {'activeLoanId':ref.id,'updatedAt':now});
      tx.set(lock(borrower), {'loanId':ref.id});
      InteractionWriteQuota.attach(tx,db,borrower,'loan',ref.id);
      });
    });
  }
  static void _expectLoan(Map<String,dynamic> current, Map<String,dynamic> shown) {
    for (final key in ['itemId','lenderId','borrowerId','status','days','requestedDays','updatedAt']) {
      if (current[key] != shown[key]) throw StateError('Loan changed. Refresh first.');
    }
  }
  static Future<void> transition(String id,Map<String,dynamic> loan,String status,{String? confirmation}) async {
    final user = uid;
    if (status == 'borrowed' || status == 'returned') {
      await PinAttempt.register('loan',id,status == 'borrowed' ? 'handover' : 'return',confirmation ?? '');
    }
    final pin = newCode();
    await OnlineMutation.run(user, (tx) async {
      final ref = loans.doc(id);
      final current = await OnlineMutation.read(tx, ref);
      _expectLoan(current,loan);
      if (![current['lenderId'],current['borrowerId']].contains(user)) throw StateError('Not participant');
      final updates = <String,dynamic>{'status':status,'updatedAt':now};
      if (status == 'borrowed') { updates['receivedAt'] = now; updates['confirmation'] = confirmation; }
      if (status == 'returned') { updates['confirmation'] = confirmation; }
      if (status == 'handover' || status == 'returning') {
        final stage = status == 'handover' ? 'handover' : 'return';
        tx.set(code(id,stage), {'loanId':id,'stage':stage,'issuerId':user,'code':pin,'createdAt':now});
        if (status == 'returning') updates['requestedDays'] = 0;
      }
      if (['returned','rejected','cancelled'].contains(status)) {
        tx.update(items.doc(current['itemId'] as String), {'activeLoanId':'','updatedAt':now});
        tx.delete(lock(current['borrowerId'] as String));
      }
      tx.update(ref,updates);
    });
  }
  static Future<void> extend(String id,int days,Map<String,dynamic> shown) {
    final user = uid;
    return OnlineMutation.run(user, (tx) async {
      final ref=loans.doc(id);
      final current=await OnlineMutation.read(tx,ref);
      _expectLoan(current,shown);
      tx.update(ref,{'requestedDays':days,'updatedAt':now});
    });
  }
  static Future<void> decideExtension(String id,Map<String,dynamic> loan,bool accept) {
    final user=uid;
    return OnlineMutation.run(user, (tx) async {
      final ref=loans.doc(id);
      final current=await OnlineMutation.read(tx,ref);
      _expectLoan(current,loan);
      tx.update(ref,{'days':accept ? current['requestedDays'] : current['days'],'requestedDays':0,'updatedAt':now});
    });
  }
  static Future<void> rate(String id,Map<String,dynamic> loan,int rating,String comment) {
    final user=uid;
    return OnlineMutation.run(user, (tx) async {
      final current=await OnlineMutation.read(tx,loans.doc(id));
      _expectLoan(current,loan);
      final ref=reviews.doc('${id}_$user');
      if ((await tx.get(ref)).exists) throw StateError('Already reviewed');
      tx.set(ref,{'loanId':id,'reviewerId':user,'reviewedId':current['lenderId']==user ? current['borrowerId'] : current['lenderId'],'rating':rating,'comment':comment,'createdAt':now});
    });
  }
  static DateTime? due(Map<String,dynamic> loan) {
    final timestamp = loan['receivedAt'];
    return timestamp is Timestamp ? timestamp.toDate().add(Duration(days:loan['days'] as int)) : null;
  }
  static bool isOpen(Map<String,dynamic> loan) => !['returned','rejected','cancelled'].contains(loan['status']);
  static bool overdue(Map<String,dynamic> loan,DateTime time) { final end = due(loan); return isOpen(loan) && end != null && !time.isBefore(end); }
}
