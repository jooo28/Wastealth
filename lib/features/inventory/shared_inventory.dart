import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/release/publication_write_quota.dart';
import '../../core/release/pending_operation.dart';
import '../../core/release/online_mutation.dart';
import '../../core/widgets/cursor_page_feed.dart';

/// A registered inventory ID is the document ID, shared by the four channels.
/// Eligibility here is only a UI hint; Firestore checks the final write state.
class SharedInventory {
  SharedInventory._();
  static const channels = ['listings', 'lending_items', 'swap_items', 'campus_posts'];
  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static String _t(BuildContext context, String en, String bn) =>
      Localizations.localeOf(context).languageCode == 'bn' ? bn : en;

  static bool canMove(String channel, Map<String, dynamic> data) {
    switch (channel) {
      case 'listings':
        final initial = data['initialQuantity'];
        final available = data['availableQuantity'];
        return data['status'] == 'inactive' && initial is num && initial > 0 && available == initial;
      case 'lending_items':
        return data['available'] == false && data['activeLoanId'] == '';
      case 'swap_items':
        return data['status'] == 'withdrawn' && data['swapId'] == '';
      case 'campus_posts':
        return ['giveaway', 'kit'].contains(data['kind']) && data['status'] == 'cancelled';
      default:
        return false;
    }
  }

  static String _channelName(BuildContext context, String channel) {
    switch (channel) {
      case 'listings': return _t(context, 'Buy / Sell', 'কেনা / বেচা');
      case 'lending_items': return _t(context, 'Lend / Borrow', 'ধার দেওয়া / নেওয়া');
      case 'swap_items': return _t(context, 'Swap', 'বিনিময়');
      default: return _t(context, 'Giveaway / Kit', 'উপহার / কিট');
    }
  }

  static Future<String?> pick(BuildContext context, String target) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || !channels.contains(target)) {
      throw StateError('Inventory unavailable');
    }
    final pending = await PendingOperation.peekInventory(
        _db.app.options.projectId, uid, publicationScope(target));
    if (!context.mounted || FirebaseAuth.instance.currentUser?.uid != uid) return null;
    if (pending != null) {
      final resume = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
        title: Text(_t(c, 'Recover previous publication', 'আগের পোস্ট পুনরুদ্ধার')),
        content: Text(_t(c,
          'An earlier attempt is unresolved. Continue only for the same physical item. If it was already posted, review your activity before posting again. ID: $pending',
          'আগের চেষ্টা নিশ্চিত হয়নি। শুধু একই বাস্তব পণ্যের জন্য চালিয়ে যান। পোস্ট হয়ে থাকলে আবার পোস্টের আগে নিজের কার্যক্রম দেখুন। আইডি: $pending')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(_t(c, 'Cancel', 'বাতিল'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(_t(c, 'Recover', 'পুনরুদ্ধার'))),
        ],
      ));
      if (resume != true || !context.mounted || FirebaseAuth.instance.currentUser?.uid != uid) return null;
      // Check the old commit before uploading any images again. If absent,
      // preserve the journal and let the same explicit publication proceed.
      try {
        await PendingOperation.run<void>(project: _db.app.options.projectId, uid: uid,
          scope: publicationScope(target), newId: () => pending, inventory: true,
          submit: (id) async {
            if (id != pending) throw StateError('Recovery selection changed');
            final exists = await OnlineMutation.runResult<bool>(uid, (tx) async {
              final old = (await tx.get(_db.collection(target).doc(id))).data();
              if (old == null) return false;
              verifyReceipt(target, uid, old);
              return true;
            });
            if (exists) throw const PreviousOperationCommitted();
            throw const _PublicationNotCommitted();
          });
      } on _PublicationNotCommitted {
        if (!context.mounted || FirebaseAuth.instance.currentUser?.uid != uid) return null;
        return pending;
      }
      // The submit callback never returns success without checking a receipt.
      throw StateError('Unexpected recovery outcome');
    }
    return Navigator.of(context).push<String>(MaterialPageRoute(
      builder: (_) => _RegisteredInventoryPicker(uid: uid, target: target),
    ));
  }

  /// The chooser checks every channel for the selected ID, even when another
  /// channel's matching record is on a different page. Create still rechecks
  /// atomically; this result is only a UI eligibility hint.
  static bool canSelect(String target, String uid,
      Map<String, Map<String,dynamic>> records) {
    return channels.contains(target) && uid.isNotEmpty && records.isNotEmpty &&
        !records.containsKey(target) && records.entries.every((e) =>
          channels.contains(e.key) &&
          e.value[e.key == 'listings' ? 'sellerId' : 'ownerId'] == uid &&
          canMove(e.key, e.value));
  }

  static List<String> publicationScope(String target, {String? kind}) =>
      ['inventory-publication', target, if (kind != null && (kind == 'lost' || kind == 'found')) kind];

  /// A committed target is a receipt, never an invitation to overwrite it.
  /// A different payload or an item subsequently edited/closed still requires
  /// review; no second publication or quota charge may occur on recovery.
  static void verifyReceipt(String target, String uid, Map<String, dynamic> old) {
    final owner = target == 'listings' ? 'sellerId' : 'ownerId';
    if (!channels.contains(target) || old[owner] != uid || old['createdAt'] is! Timestamp) {
      throw StateError('Inventory receipt identity conflict');
    }
  }

  /// Never overwrite a historical listing, even if the chooser data is stale.
  static Future<void> create(DocumentReference<Map<String,dynamic>> ref, Map<String,dynamic> data) async {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final target = ref.parent.id;
      if (uid == null || !channels.contains(target) ||
          data[target == 'listings' ? 'sellerId' : 'ownerId'] != uid) {
        throw StateError('Inventory unavailable');
      }
      final kind = target == 'campus_posts' ? data['kind'] as String? : null;
      final newLostFound = kind == 'lost' || kind == 'found';
      await PendingOperation.run<void>(project: _db.app.options.projectId, uid: uid,
        scope: publicationScope(target, kind: kind), newId: () => ref.id,
        inventory: true, submit: (id) async {
      // Registered items must be explicitly selected/recovered. Never silently
      // substitute an older physical item when another form chose a new ID.
      if (!newLostFound && id != ref.id) throw StateError('Reopen and recover the previous inventory publication');
      final targetRef = _db.collection(target).doc(id);
      final committed = await OnlineMutation.runResult<bool>(uid, (tx) async {
        if (FirebaseAuth.instance.currentUser?.uid != uid) {
          throw StateError('Account changed');
        }
        final receipt = (await tx.get(targetRef)).data();
        if (receipt != null) {
          verifyReceipt(target, uid, receipt);
          if (newLostFound && receipt['kind'] != kind) throw StateError('Publication kind changed');
          return true;
        }
        // Explicit transaction reads also make app-side competing publishes retry.
        for (final channel in channels.where((c) => c != target)) {
          final existing = await tx.get(_db.collection(channel).doc(id));
          if (!existing.exists) continue;
          final old = existing.data()!;
          if (old[channel == 'listings' ? 'sellerId' : 'ownerId'] != uid || !canMove(channel, old)) {
            throw StateError('Inventory is not available for this channel');
          }
        }
        if (FirebaseAuth.instance.currentUser?.uid != uid) {
          throw StateError('Account changed');
        }
        tx.set(targetRef, data);
        PublicationWriteQuota.attach(tx, _db, uid, target, id);
        return false;
      });
      if (committed) throw const PreviousOperationCommitted();
      });
  }
}

class _PublicationNotCommitted implements Exception {
  const _PublicationNotCommitted();
}

/// Full cursor navigation through existing registered IDs. No limited first
/// page is treated as the complete inventory; no cross-owner data is shown.
class _RegisteredInventoryPicker extends StatefulWidget {
  const _RegisteredInventoryPicker({required this.uid,required this.target});
  final String uid,target;
  @override State<_RegisteredInventoryPicker> createState()=>_RegisteredInventoryPickerState();
}
class _RegisteredInventoryPickerState extends State<_RegisteredInventoryPicker> {
  late String _channel=SharedInventory.channels.firstWhere((c)=>c!=widget.target);
  StreamSubscription<User?>? _auth;
  bool _invalid=false,_busy=false;
  bool get _same=>!_invalid&&FirebaseAuth.instance.currentUser?.uid==widget.uid;
  String _t(String en,String bn)=>SharedInventory._t(context,en,bn);
  @override void initState(){
    super.initState();
    _auth=FirebaseAuth.instance.authStateChanges().listen((user){
      if(mounted&&user?.uid!=widget.uid) setState(()=>_invalid=true);
    });
  }
  @override void dispose(){_auth?.cancel();super.dispose();}
  Future<void> _select(String id) async {
    if(!_same||_busy)return;
    setState(()=>_busy=true);
    try {
      final snapshots=await Future.wait(SharedInventory.channels.map((channel)=>
        SharedInventory._db.collection(channel).doc(id).get(const GetOptions(source:Source.server))));
      if(!mounted||!_same)return;
      final records=<String,Map<String,dynamic>>{};
      for(var i=0;i<snapshots.length;i++){
        final snap=snapshots[i];
        if(snap.metadata.isFromCache||snap.metadata.hasPendingWrites)throw StateError('Unconfirmed inventory');
        final data=snap.data();
        if(data!=null) records[SharedInventory.channels[i]]=data;
      }
      if(!SharedInventory.canSelect(widget.target,widget.uid,records))throw StateError('Unavailable inventory');
      if(mounted&&_same&&ModalRoute.of(context)?.isCurrent==true)Navigator.pop(context,id);
    }catch(_){
      if(mounted&&_same)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_t('Item is unavailable or could not be confirmed. Refresh and try again.','পণ্যটি অনুপলভ্য অথবা নিশ্চিত করা যায়নি। হালনাগাদ করে আবার চেষ্টা করুন।'))));
    }finally{if(mounted)setState(()=>_busy=false);}
  }
  @override Widget build(BuildContext context){
    return Scaffold(appBar:AppBar(title:Text(_t('Registered inventory','নিবন্ধিত পণ্য'))),body:!_same
      ?Center(child:Text(_t('Account changed. Reopen this screen.','অ্যাকাউন্ট বদলেছে। আবার খুলুন।')))
      :Column(children:[
        Flexible(child:SingleChildScrollView(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(_t('Use the same registered ID for the same physical item. Close its old publication first. A kit remains one complete bundle.','একই বাস্তব পণ্যের জন্য একই নিবন্ধিত আইডি ব্যবহার করুন। আগে পুরোনো পোস্ট বন্ধ করুন। একটি কিট সম্পূর্ণ বান্ডেল।')),
          FilledButton.icon(onPressed:_busy?null:(){if(_same)Navigator.pop(context,SharedInventory._db.collection(widget.target).doc().id);},icon:const Icon(Icons.add),label:Text(_t('Register a different physical item','ভিন্ন বাস্তব পণ্য নিবন্ধন করুন'))),
          DropdownButton<String>(value:_channel,isExpanded:true,items:[for(final c in SharedInventory.channels.where((c)=>c!=widget.target)) DropdownMenuItem(value:c,child:Text(SharedInventory._channelName(context,c)))],onChanged:_busy?null:(v){if(v!=null)setState(()=>_channel=v);}),
          if(_busy)const LinearProgressIndicator(),
        ]))),
        Expanded(flex:2,child:CursorPageFeed(key:ValueKey('${widget.uid}/$_channel'),uid:widget.uid,
          query:SharedInventory._db.collection(_channel).where(_channel=='listings'?'sellerId':'ownerId',isEqualTo:widget.uid),
          include:(doc)=>_channel!='campus_posts'||['giveaway','kit'].contains(doc.data()['kind']),
          emptyEn:'No items on this page.',emptyBn:'এই পাতায় পণ্য নেই।',
          buildRow:(c,d,confirmed)=>ListTile(leading:const Icon(Icons.inventory_2_outlined),title:Text('${d.data()['title']??d.id}'),subtitle:Text(d.id),
            enabled:confirmed&&!_busy&&SharedInventory.canMove(_channel,d.data()),
            onTap:confirmed&&!_busy&&SharedInventory.canMove(_channel,d.data())?()=>_select(d.id):null),
        )),
      ]));
  }
}
