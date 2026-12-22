import '../../core/widgets/campus_empty_state.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../../core/widgets/scoped_live_pages.dart';
import '../campus/campus_screen.dart';
import '../discovery/discovery_screen.dart';
import 'workspace_ui.dart';

typedef _ActivityRecord = (LivePageDoc, Map<String,dynamic>?);

/// Direct owner/selected histories and a separate bounded application scan.
/// Only the current student's own private claim/offer can be checked.
/// No collection-group enumeration, background scan, or new permissions.
class WorkspacePersonalActivity extends StatefulWidget {
  const WorkspacePersonalActivity({super.key, required this.kind});
  final String kind;
  @override
  State<WorkspacePersonalActivity> createState() => _WorkspacePersonalActivityState();
}

class _WorkspacePersonalActivityState extends State<WorkspacePersonalActivity> {
  static const pageSize = 20;
  late final String? _uid;
  StreamSubscription<User?>? _auth;
  bool _invalid = false, _busy = false, _failed = false, _loaded = false;
  int _generation = 0;
  final _cursors = <LivePageDoc>[];
  List<_ActivityRecord> _records = [];
  LivePageDoc? _last;
  bool _end = false;
  bool get _same => !_invalid && _uid != null && FirebaseAuth.instance.currentUser?.uid == _uid;
  bool get _sos => widget.kind == 'sos';
  CollectionReference<Map<String,dynamic>> get _collection => FirebaseFirestore.instance.collection(_sos ? 'campus_sos' : 'campus_posts');
  Query<Map<String,dynamic>> _query() {
    Query<Map<String,dynamic>> q = _collection;
    if (!_sos) {
      q = widget.kind == 'lostFound' ? q.where('kind', whereIn: ['lost','found']) : q.where('kind', isEqualTo: widget.kind);
    }
    return q.orderBy(FieldPath.documentId).limit(pageSize);
  }
  bool _matchesKind(Map<String,dynamic> d) => _sos || (widget.kind == 'lostFound' ? ['lost','found'].contains(d['kind']) : d['kind'] == widget.kind);

  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser?.uid;
    _auth = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (mounted && user?.uid != _uid && !_invalid) {
        setState(() { _invalid = true; _reset(); });
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _same) {
        unawaited(_load());
      }
    });
  }

  @override
  void didUpdateWidget(covariant WorkspacePersonalActivity oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind != widget.kind) {
      _reset();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _same) {
          unawaited(_load());
        }
      });
    }
  }

  @override
  void dispose() {
    _generation++;
    _auth?.cancel();
    super.dispose();
  }

  void _reset() {
    _generation++;
    _cursors.clear();
    _records = [];
    _last = null;
    _busy = _failed = _loaded = _end = false;
  }

  Future<void> _load() async {
    if (!_same || _busy || !mounted) return;
    final uid = _uid!, generation = ++_generation;
    final childCollection = _sos ? 'offers' : 'claims';
    bool valid() => mounted && _same && generation == _generation;
    setState(() { _busy = true; _failed = false; _loaded = false; _records = []; _last = null; });
    try {
      var q = _query();
      if (_cursors.isNotEmpty) {
        q = q.startAfterDocument(_cursors.last);
      }
      final page = await q.get(const GetOptions(source: Source.server)).timeout(const Duration(seconds: 15));
      if (!valid()) return;
      if (page.metadata.isFromCache || page.metadata.hasPendingWrites) {
        throw StateError('Unconfirmed activity page');
      }
      // Owner and selected rows are covered by the direct histories; do not
      // duplicate them or read any other student's private subdocument.
      final found = await Future.wait<_ActivityRecord?>(page.docs.map((doc) async {
        if (!valid()) return null;
        final d = doc.data();
        if (d['ownerId'] == uid || d['selectedUid'] == uid) return null;
        final own = await doc.reference.collection(childCollection).doc(uid)
            .get(const GetOptions(source: Source.server)).timeout(const Duration(seconds: 15));
        if (own.metadata.isFromCache || own.metadata.hasPendingWrites) {
          throw StateError('Unconfirmed application');
        }
        final data = own.data();
        return data == null ? null : (doc, data);
      }));
      if (!valid()) return;
      setState(() {
        _records = found.whereType<_ActivityRecord>().toList();
        _last = page.docs.isEmpty ? null : page.docs.last;
        _end = page.docs.length < pageSize;
        _loaded = true;
      });
    } catch (_) {
      if (valid()) {
        setState(() => _failed = true);
      }
    } finally {
      if (valid()) {
        setState(() => _busy = false);
      }
    }
  }

  void _next() {
    final last = _last;
    if (!_same || _busy || !_loaded || _end || last == null) return;
    setState(() => _cursors.add(last));
    unawaited(_load());
  }

  void _previous() {
    if (!_same || _busy || _cursors.isEmpty) return;
    setState(() => _cursors.removeLast());
    unawaited(_load());
  }

  void _refresh() {
    if (!_same || _busy) return;
    setState(_reset);
    unawaited(_load());
  }

  String _status(BuildContext c, Map<String,dynamic> d, Map<String,dynamic>? own, String uid) {
    String tr(String en,String bn)=>workspaceText(c,en,bn);
    if (own != null && !_sos && own['active'] == false) return tr('Application withdrawn','আবেদন প্রত্যাহৃত');
    if (_sos && ['open','selected'].contains(d['status']) && d['expiresAt'] is Timestamp && (d['expiresAt'] as Timestamp).toDate().isBefore(DateTime.now())) return tr('Expired','সময় শেষ');
    if (own != null && d['status'] == 'open') return _sos ? tr('Help offered','সাহায্যের প্রস্তাব দেওয়া হয়েছে') : tr('Application submitted','আবেদন জমা হয়েছে');
    if (own != null && d['selectedUid'] != uid && d['status'] != 'open' && d['status'] != 'cancelled') return tr('Another participant selected','অন্য অংশগ্রহণকারী নির্বাচিত');
    return switch(d['status']) {
      'open'=>tr('Open','চলমান'),'reserved'=>tr('Reserved','সংরক্ষিত'),'selected'=>tr('Helper selected','সহায়তাকারী নির্বাচিত'),'handed'=>tr('Handover confirmation','হস্তান্তর নিশ্চয়ন'),'completed'=>tr('Completed','সম্পন্ন'),'resolved'=>tr('Resolved','সমাধান হয়েছে'),'cancelled'=>tr('Cancelled','বাতিল'),_=>tr('Unknown status','অজানা অবস্থা'),
    };
  }
  int _stamp(dynamic value) => value is Timestamp ? value.millisecondsSinceEpoch : 0;
  Widget _record(BuildContext c, _ActivityRecord record) {
    final doc = record.$1, data = doc.data();
    return Padding(key: ValueKey(doc.id), padding: const EdgeInsets.only(bottom: 8), child: WorkspaceActionCard(
      title: '${data['title']}', subtitle: '${_status(c,data,record.$2,_uid!)}\n${data['location'] ?? ''}', icon: Icons.receipt_long_outlined,
      onTap: () {
        if (_same) {
          Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => _sos ? SosTransactionDetails(id: doc.id) : CampusPostDetails(id: doc.id)));
        }
      },
    ));
  }

  Widget _directHistory() => ScopedLivePages(
    key: ValueKey((_uid, widget.kind)), uid: _uid!, scope: 'personal-${widget.kind}',
    pageSize: 30,
    // Keep the previous single-field query shapes; no composite index required.
    // Kind filtering is page-local and explicit, so no record is silently capped.
    sources: [
      LivePageSource(_collection.where('ownerId',isEqualTo:_uid),'My posts','আমার পোস্ট'),
      LivePageSource(_collection.where('selectedUid',isEqualTo:_uid),'Selected exchanges','নির্বাচিত আদান-প্রদান'),
    ],
    builder: (c, docs, cached, controls) {
      final visible = docs.where((d) => _matchesKind(d.data())).toList()
        ..sort((a,b) => _stamp(b.data()['updatedAt']).compareTo(_stamp(a.data()['updatedAt'])));
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(workspaceText(c,'Posts and exchanges','পোস্ট ও আদান-প্রদান'),style:Theme.of(c).textTheme.titleMedium),
        if (cached) Text(workspaceText(c,'Waiting for an update…','হালনাগাদের অপেক্ষায়…'))
        else ...[
          if (visible.isEmpty) const CampusEmptyState(titleEn:'No posts or exchanges here',titleBn:'এখানে পোস্ট বা আদান-প্রদান নেই',icon:Icons.history_rounded,compact:true),
          for (final d in visible) _record(c,(d,null)),
        ],
        controls,
      ]);
    },
  );

  @override
  Widget build(BuildContext context) {
    final records = [..._records]..sort((a,b) => _stamp(b.$1.data()['updatedAt']).compareTo(_stamp(a.$1.data()['updatedAt'])));
    return Scaffold(appBar: AppBar(title: Text(workspaceText(context,'My activity','আমার কার্যক্রম')),actions: const [AppPreferenceActions()]),
      body: !_same ? Center(child: Text(workspaceText(context,'Sign in and reopen this screen.','লগইন করে স্ক্রিনটি আবার খুলুন।'))) :
      ListView(padding: const EdgeInsets.all(16), children: [
        WorkspaceSection(title: workspaceText(context,'Your posts and requests','আপনার পোস্ট ও আবেদন'),icon: Icons.history_rounded,children: [
          Text(workspaceText(context,'Keep track of your posts, exchanges and applications.', 'আপনার পোস্ট, আদান-প্রদান ও আবেদন দেখুন।')),
        ]),
        _directHistory(),
        const Divider(),
        Text(workspaceText(context,'Other applications and offers','অন্যান্য আবেদন ও প্রস্তাব'),style: Theme.of(context).textTheme.titleMedium),
        if (_busy) const LinearProgressIndicator(),
        if (_failed) Text(workspaceText(context,'Unable to confirm this page. Retry after reconnecting.','এই পাতা নিশ্চিত হয়নি। সংযোগ দিয়ে আবার চেষ্টা করুন।')),
        if (_loaded && !_failed && !_busy && records.isEmpty) const CampusEmptyState(titleEn:'No applications here',titleBn:'এখানে আবেদন নেই',icon:Icons.assignment_outlined,compact:true),
        if (_loaded) for (final record in records) _record(context,record),
        Wrap(spacing: 8,runSpacing: 8,children: [
          if (_cursors.isNotEmpty) OutlinedButton(onPressed: _busy || _cursors.isEmpty ? null : _previous,child: Text(workspaceText(context,'Previous','আগের পাতা'))),
          if (!_end) OutlinedButton(onPressed: _busy || !_loaded || _end ? null : _next,child: Text(workspaceText(context,'Next','পরের পাতা'))),
          if (_failed) OutlinedButton(onPressed: _busy ? null : _load,child: Text(workspaceText(context,'Retry page','পাতা আবার চেষ্টা করুন'))),
          IconButton(onPressed: _busy ? null : _refresh,tooltip: workspaceText(context,'Refresh','হালনাগাদ'),icon: const Icon(Icons.refresh)),
        ]),
      ]));
  }
}
