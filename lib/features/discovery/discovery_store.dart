import '../../core/release/interaction_write_quota.dart';
import '../../core/release/online_mutation.dart';
import '../../core/release/pending_operation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'smart_match.dart';

class DiscoveryItem {
  final String source,id,owner,title,description;
  final double price;
  final Map<String,dynamic> data;
  const DiscoveryItem(this.source,this.id,this.owner,this.title,this.description,this.price,this.data);
  static DiscoveryItem? from(String source,DocumentSnapshot<Map<String,dynamic>> doc,String uid, {bool special = false}) {
    final d=doc.data(); if(d==null)return null;
    final owner=d[source=='listings'?'sellerId':'ownerId'];
    final title=d['title']; if(owner is! String||owner.isEmpty||owner==uid||title is! String||title.isEmpty)return null;
    double? price;
    if(source=='listings') {
      final qty=d['availableQuantity']??d['quantity'];
      if(d['status']!='active'||qty is! num||!qty.isFinite||qty<=0)return null;
      price=SmartMatch.unitPrice(d);
    } else if(source=='lending_items') {
      if(d['available']!=true||d['activeLoanId']!='')return null;
      price=0;
    } else if(source=='campus_posts') {
      if(d['status']!='open')return null;
      if(['lost','found'].contains(d['kind'])) {
        if(!special || d['selectedUid']!='')return null;
        price=0;
      } else {
        if(!['giveaway','kit'].contains(d['kind']))return null;
        final p=d['price'];if(p is num)price=p.toDouble();
      }
    } else if(source=='swap_items') {
      if(!special || d['status']!='open' || d['swapId']!='')return null;
      price=0;
    }
    if(price==null||!price.isFinite||price<0)return null;
    return DiscoveryItem(source,doc.id,owner,title,'${d['description']??''}',price,d);
  }
  String get matchMode => source=='swap_items'?'swap':source=='campus_posts'&&['lost','found'].contains(data['kind'])?data['kind'] as String:'market';
  bool matches(Map<String,dynamic> need) => SmartMatch.matches(need, source:source, matchMode:matchMode, price:price, title:title, description:description);
}
class DiscoveryStore {
  static FirebaseFirestore get db=>FirebaseFirestore.instance;
  static String get uid=>FirebaseAuth.instance.currentUser!.uid;
  static FieldValue get now=>FieldValue.serverTimestamp();
  static CollectionReference<Map<String,dynamic>> needs(String user)=>db.collection('smart_wishlists').doc(user).collection('campus_needs');
  static CollectionReference<Map<String,dynamic>> alerts(String user)=>db.collection('smart_alerts').doc(user).collection('events');
  static CollectionReference<Map<String,dynamic>> get sos=>db.collection('campus_sos');
  static DocumentReference<Map<String,dynamic>> quota(String user)=>db.collection('campus_sos_quota').doc(user);
  static Future<void> saveNeed({required String query,required int budget,required String mode,required bool push,DiscoveryItem? watch}) async {
    final user=uid;final ref=needs(user);
    final receipts=db.collection('smart_wishlists').doc(user).collection('need_receipts');
    final payload=<String,dynamic>{'query':query,'budget':budget,'mode':mode,
      'pushEnabled':push,'watchId':watch?.id??'','baseline':watch?.price??0};
    await PendingOperation.run<void>(project: db.app.options.projectId, uid: user,
      scope: ['wishlist-creation'], newId: () => receipts.doc().id, submit: (id) async {
      final receiptRef=receipts.doc(id);
      final matched=await OnlineMutation.runResult<bool>(user,(tx) async {
        final receipt=(await tx.get(receiptRef)).data();
        if(receipt!=null){
          final slot=receipt['slot'];
          if(slot is! String || !RegExp(r'^([0-9]|1[0-9])$').hasMatch(slot) || receipt['createdAt'] is! Timestamp){
            throw StateError('Invalid wishlist receipt');
          }
          final old=(await tx.get(ref.doc(slot))).data();
          // Deletion/reuse of the slot never makes a committed operation new.
          if(old==null || old['operationId']!=id || old['createdAt']!=receipt['createdAt'])return false;
          return PendingOperation.matchesExisting(old, {'operationId':id},payload);
        }
        DocumentReference<Map<String,dynamic>>? target;
        for(var i=0;i<20;i++){
          final candidate=ref.doc('$i');
          if(!(await tx.get(candidate)).exists){target=candidate;break;}
        }
        if(target==null)throw StateError('limit');
        OnlineMutation.requireAccount(user,FirebaseAuth.instance.currentUser?.uid);
        tx.set(target,{...payload,'operationId':id,'createdAt':now,'updatedAt':now});
        tx.set(receiptRef,{'slot':target.id,'createdAt':now});
        return true;
      });
      if(!matched)throw const PreviousOperationCommitted();
    });
  }
  static Future<List<DiscoveryItem>> scan(String user, {bool includeSwap = false}) async {
    if(FirebaseAuth.instance.currentUser?.uid!=user)throw StateError('Account changed');
    final results=await Future.wait([
      db.collection('listings').orderBy('createdAt',descending:true).limit(50).get(const GetOptions(source:Source.server)),
      db.collection('lending_items').orderBy('createdAt',descending:true).limit(50).get(const GetOptions(source:Source.server)),
      db.collection('campus_posts').orderBy('createdAt',descending:true).limit(30).get(const GetOptions(source:Source.server)),
      if(includeSwap)db.collection('swap_items').orderBy('createdAt',descending:true).limit(30).get(const GetOptions(source:Source.server)),
    ]);
    if(FirebaseAuth.instance.currentUser?.uid!=user)throw StateError('Account changed');
    const sources=['listings','lending_items','campus_posts','swap_items'];
    final items=<DiscoveryItem>[];
    for(var i=0;i<results.length;i++){for(final doc in results[i].docs){final item=DiscoveryItem.from(sources[i],doc,user,special:true);if(item!=null)items.add(item);}}
    return items;
  }
  static Future<DiscoveryItem?> watched(String user,String id) async {
    if(id.isEmpty)return null;
    return DiscoveryItem.from('listings',await db.collection('listings').doc(id).get(const GetOptions(source:Source.server)),user);
  }
  static Future<void> postSos({required String title,required String description,required String location,required int minutes})async {
    final user=uid;final q=quota(user);
    // Server time validates the client's approximate expiry; no clock-based bypass.
    await PendingOperation.run<void>(project: db.app.options.projectId, uid: user,
      scope: ['sos-publication'], newId: () => sos.doc().id, submit: (id) async {
      final ref = sos.doc(id);
      final matched = await OnlineMutation.runResult<bool>(user,(tx)async{
      final existing = (await tx.get(ref)).data();
      if (existing != null) {
        return PendingOperation.matchesExisting(existing, {'ownerId':user},
            {'title':title,'description':description,'location':location,'minutes':minutes});
      }
      final old=await tx.get(q);final d=old.data();final current=DateTime.now();
      final start=d?['windowStart'];final reset=start is! Timestamp||!start.toDate().add(const Duration(hours:24)).isAfter(current);
      final previous=d?['lastId'];
      if(previous is String&&previous.isNotEmpty){final oldPost=(await tx.get(sos.doc(previous))).data();if(oldPost!=null&&['open','selected'].contains(oldPost['status'])&&(oldPost['expiresAt'] as Timestamp).toDate().isAfter(current))throw StateError('active request');}
      final count=reset?1:(d?['count'] as int)+1;if(count>3)throw StateError('quota');
      tx.set(q,{'windowStart':reset?now:start,'count':count,'lastId':ref.id});
      tx.set(ref,{'ownerId':user,'title':title,'description':description,'location':location,'minutes':minutes,
        'expiresAt':Timestamp.fromDate(current.add(Duration(minutes:minutes))), 'status':'open','selectedUid':'','createdAt':now,'updatedAt':now});
      return true;
      });
      if (!matched) throw const PreviousOperationCommitted();
    });
  }
  static Future<void> changeNeed(String user,String id,Map<String,dynamic> shown,{bool delete=false,bool? push}) {
    return OnlineMutation.run(user,(tx) async {
      final ref=needs(user).doc(id);
      final current=await OnlineMutation.read(tx,ref);
      OnlineMutation.expectFields(current,shown,['createdAt','updatedAt','query','budget','mode','pushEnabled','watchId','baseline','operationId']);
      if(delete) { tx.delete(ref); }
      else if(push!=null) { tx.update(ref,{'pushEnabled':push,'updatedAt':now}); }
      else { throw StateError('Missing change'); }
    });
  }
  static Future<void> help(String id,String note) {
    final user=uid;
    return OnlineMutation.run(user,(tx) async {
      await OnlineMutation.read(tx,sos.doc(id));
      final ref=sos.doc(id).collection('offers').doc(user);
      if((await tx.get(ref)).exists)throw StateError('Already offered');
      tx.set(ref,{'helperId':user,'note':note,'createdAt':now});
      InteractionWriteQuota.attach(tx,FirebaseFirestore.instance,user,'help',id);
    });
  }
  static Future<void> select(String id,String helper,Map<String,dynamic> shown,String account)=>_status(id,shown,account,{'status':'selected','selectedUid':helper});
  static Future<void> finish(String id,String status,Map<String,dynamic> shown,String account)=>_status(id,shown,account,{'status':status});
  static Future<void> _status(String id,Map<String,dynamic> shown,String user,Map<String,dynamic> updates) {
    return OnlineMutation.run(user,(tx) async {
      final ref=sos.doc(id);
      final old=await OnlineMutation.read(tx,ref);
      if(old['ownerId']!=user)throw StateError('Not owner');
      OnlineMutation.expectFields(old,shown,['ownerId','status','selectedUid','expiresAt','updatedAt']);
      tx.update(ref,{...updates,'updatedAt':now});
    });
  }
  static Future<void> report(String id,String reason) {
    final user=uid;
    return OnlineMutation.run(user,(tx) async {
      await OnlineMutation.read(tx,sos.doc(id));
      final ref=sos.doc(id).collection('reports').doc(user);
      if((await tx.get(ref)).exists)throw StateError('Already reported');
      tx.set(ref,{'reason':reason,'createdAt':now});
    });
  }
}
