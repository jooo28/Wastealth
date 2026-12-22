import '../../core/widgets/campus_empty_state.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../../core/widgets/adaptive_feed.dart';
import '../../core/widgets/scoped_live_pages.dart';
import '../campus/campus_screen.dart';
import '../discovery/discovery_screen.dart';
import '../lending/lending_screen.dart';
import '../swap/swap_screen.dart';
import 'notification_order_destination.dart';

String _t(BuildContext c, String en, String bn) =>
    Localizations.localeOf(c).languageCode == 'bn' ? bn : en;

/// Only the selected group is subscribed. No new collections or writes.
enum ActivityGroup {
  orders('orders', 'buyerId', 'sellerId'),
  loans('lending_loans', 'lenderId', 'borrowerId'),
  swaps('swap_offers', 'ownerId', 'proposerId'),
  posts('campus_posts', 'ownerId', 'selectedUid'),
  sos('campus_sos', 'ownerId', 'selectedUid');

  const ActivityGroup(this.collection, this.left, this.right);
  final String collection, left, right;
  String label(BuildContext c) => switch (this) {
    ActivityGroup.orders => _t(c, 'Orders', 'অর্ডার'),
    ActivityGroup.loans => _t(c, 'Loans', 'ধার'),
    ActivityGroup.swaps => _t(c, 'Swaps', 'বিনিময়'),
    ActivityGroup.posts => _t(c, 'Campus posts', 'ক্যাম্পাস পোস্ট'),
    ActivityGroup.sos => _t(c, 'Campus SOS', 'ক্যাম্পাস সাহায্য'),
  };
}

enum ActivityStage { pending, active, completed, closed, unknown;
  String label(BuildContext c) => switch (this) {
    ActivityStage.pending => _t(c, 'Pending', 'অপেক্ষমাণ'),
    ActivityStage.active => _t(c, 'Active', 'সক্রিয়'),
    ActivityStage.completed => _t(c, 'Completed', 'সম্পন্ন'),
    ActivityStage.closed => _t(c, 'Closed / expired', 'বন্ধ / মেয়াদ শেষ'),
    ActivityStage.unknown => _t(c, 'Other status', 'অন্যান্য অবস্থা'),
  };
}

class ActivityRecord {
  const ActivityRecord(this.id, this.title, this.stage, this.updatedAt);
  final String id, title;
  final ActivityStage stage;
  final DateTime? updatedAt;
  static ActivityStage classify(ActivityGroup group, Map<String, dynamic> data, DateTime now) {
    final status = data['status'];
    if (status == 'cancelled' || status == 'rejected' || status == 'expired') {
      return ActivityStage.closed;
    }
    if (group == ActivityGroup.sos && (status == 'open' || status == 'selected')) {
      final expiry = data['expiresAt'];
      if (expiry is! Timestamp) return ActivityStage.unknown;
      if (!expiry.toDate().isAfter(now)) return ActivityStage.closed;
    }
    return switch (group) {
      ActivityGroup.orders => switch (status) {'pending' => ActivityStage.pending, 'accepted' => ActivityStage.active, 'completed' => ActivityStage.completed, _ => ActivityStage.unknown},
      ActivityGroup.loans => switch (status) {'pending' => ActivityStage.pending, 'accepted' || 'handover' || 'borrowed' || 'returning' => ActivityStage.active, 'returned' => ActivityStage.completed, _ => ActivityStage.unknown},
      ActivityGroup.swaps => switch (status) {'pending' => ActivityStage.pending, 'accepted' => ActivityStage.active, 'completed' => ActivityStage.completed, _ => ActivityStage.unknown},
      ActivityGroup.posts => switch (status) {'open' => ActivityStage.pending, 'reserved' || 'handed' => ActivityStage.active, 'completed' => ActivityStage.completed, _ => ActivityStage.unknown},
      ActivityGroup.sos => switch (status) {'open' => ActivityStage.pending, 'selected' => ActivityStage.active, 'resolved' => ActivityStage.completed, _ => ActivityStage.unknown},
    };
  }
  static ActivityRecord? fromData(ActivityGroup group, String id, Map<String, dynamic> data, String uid, DateTime now) {
    if (uid.isEmpty || !NotificationOrderDestination.validId(id) || (data[group.left] != uid && data[group.right] != uid)) return null;
    final title = data[group == ActivityGroup.orders ? 'itemTitle' : 'title'];
    final stamp = data['updatedAt'];
    return ActivityRecord(id, title is String ? title : '', classify(group, data, now), stamp is Timestamp ? stamp.toDate() : null);
  }
  static List<ActivityRecord> merge(Iterable<ActivityRecord> records) {
    final unique = {for (final record in records) record.id: record};
    return unique.values.toList()..sort((a,b) {
      final stamp = (b.updatedAt?.millisecondsSinceEpoch ?? 0).compareTo(a.updatedAt?.millisecondsSinceEpoch ?? 0);
      return stamp != 0 ? stamp : a.id.compareTo(b.id);
    });
  }
}

class LiveActivityCenter extends StatefulWidget {
  const LiveActivityCenter({super.key, this.initialGroup = ActivityGroup.orders});
  final ActivityGroup initialGroup;
  @override State<LiveActivityCenter> createState() => _LiveActivityCenterState();
}
class _LiveActivityCenterState extends State<LiveActivityCenter> {
  late ActivityGroup _group = widget.initialGroup;
  FirebaseAuth? get _auth { try { return FirebaseAuth.instance; } catch (_) { return null; } }
  late final Stream<User?>? _users = _auth?.authStateChanges();
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_t(context, 'Live activity', 'লাইভ কার্যক্রম'), maxLines: 2), toolbarHeight: MediaQuery.textScalerOf(context).scale(16)>20?80:56, actions: const [AppPreferenceActions()]),
    body: StreamBuilder<User?>(stream: _users, initialData: _auth?.currentUser, builder: (c,s) {
      final uid = _auth?.currentUser?.uid;
      if (uid == null || s.data?.uid != uid) return Center(child: Text(_t(c,'Sign in to view your activity.','নিজের কার্যক্রম দেখতে লগইন করুন।'),textAlign: TextAlign.center));
      return Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16,8,16,8), child: DropdownButton<ActivityGroup>(isExpanded: true, value: _group, items: [for(final g in ActivityGroup.values) DropdownMenuItem(value:g,child:Text(g.label(c)))], onChanged:(g){if(g!=null)setState(()=>_group=g);})),
        Expanded(child: _ActivityFeed(key: ValueKey((uid,_group)), uid: uid, group: _group)),
      ]);
    }),
  );
}
class _ActivityFeed extends StatefulWidget {
  const _ActivityFeed({super.key, required this.uid, required this.group});
  final String uid;
  final ActivityGroup group;
  @override State<_ActivityFeed> createState()=>_ActivityFeedState();
}
class _ActivityFeedState extends State<_ActivityFeed> {
  ActivityStage? _filter;
  Timer? _expiryClock;
  @override void initState() {
    super.initState();
    if(widget.group==ActivityGroup.sos) {
      _expiryClock=Timer.periodic(const Duration(minutes:1),(_){if(mounted)setState((){});});
    }
  }
  @override void dispose() {
    _expiryClock?.cancel();
    super.dispose();
  }
  String _recordSubtitle(BuildContext c,ActivityRecord record) {
    final label=record.stage.label(c);
    final stamp=record.updatedAt;
    if(stamp==null)return label;
    return '$label · ${MaterialLocalizations.of(c).formatShortDate(stamp.toLocal())}';
  }
  Query<Map<String,dynamic>> _query(String field) => FirebaseFirestore.instance.collection(widget.group.collection).where(field,isEqualTo:widget.uid);
  bool get _same => FirebaseAuth.instance.currentUser?.uid == widget.uid;
  void _open(ActivityRecord record) {
    if (!_same) return;
    final page = switch(widget.group) {
      ActivityGroup.orders => NotificationOrderDestination(orderId:record.id,recipient:widget.uid),
      ActivityGroup.loans => LendingTransactionDetails(id:record.id),
      ActivityGroup.swaps => SwapTransactionDetails(id:record.id),
      ActivityGroup.posts => CampusPostDetails(id:record.id),
      ActivityGroup.sos => SosTransactionDetails(id:record.id),
    };
    Navigator.of(context).push<void>(MaterialPageRoute(builder:(_)=>page));
  }
  @override Widget build(BuildContext context) => ScopedLivePages(
    uid: widget.uid, scope: widget.group.collection,
    sources: [LivePageSource(_query(widget.group.left), 'Initiator / first role', 'প্রথম ভূমিকা'),
      LivePageSource(_query(widget.group.right), 'Participant / second role', 'দ্বিতীয় ভূমিকা')],
    builder: (c, docs, cached, controls) {
    final now=DateTime.now();
    final records=ActivityRecord.merge(docs.map((d)=>ActivityRecord.fromData(widget.group,d.id,d.data(),widget.uid,now)).whereType<ActivityRecord>());
    final visible=records.where((r)=>_filter==null||r.stage==_filter).toList();
    return ListView(padding:const EdgeInsets.all(16),children:[
      Text(_t(c,'Your activity','আপনার কার্যক্রমের সারসংক্ষেপ'),style:Theme.of(c).textTheme.headlineSmall),
      const SizedBox(height:8),
      DataFreshnessNotice(cached:cached),
      Text(_t(c,'Shown activity only','দেখানো কার্যক্রমের হিসাব'), style: Theme.of(c).textTheme.labelSmall),
      const SizedBox(height:12),
      Wrap(spacing:8,runSpacing:8,children:[ChoiceChip(label:Text(_t(c,'All','সব')),selected:_filter==null,onSelected:(_)=>setState(()=>_filter=null)),for(final stage in ActivityStage.values) ChoiceChip(label:Text('${stage.label(c)} (${records.where((r)=>r.stage==stage).length})'),selected:_filter==stage,onSelected:(_)=>setState(()=>_filter=stage))]),
      const SizedBox(height:12),
      if(!cached&&visible.isEmpty) const CampusEmptyState(titleEn:'No activity here',titleBn:'এখানে কার্যক্রম নেই',icon:Icons.history_rounded),
      for(final r in visible) Card(child:ListTile(title:Text(r.title.isEmpty?widget.group.label(c):r.title),subtitle:Text(_recordSubtitle(c,r)),trailing:const Icon(Icons.chevron_right),onTap:cached?null:()=>_open(r))),
      controls,
    ]);
  });
}
