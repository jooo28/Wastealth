import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

typedef LivePageDoc = QueryDocumentSnapshot<Map<String, dynamic>>;

/// A bounded, independent, document-ID cursor for each authorized query.
/// Callers must key/scope this widget by account and semantic query identity.
/// No cached or optimistic result may advance a cursor.
class LivePageSource {
  const LivePageSource(this.query, this.en, this.bn);
  final Query<Map<String, dynamic>> query;
  final String en, bn;
}

class ScopedLivePages extends StatefulWidget {
  const ScopedLivePages({super.key, required this.uid, required this.scope,
    required this.sources, required this.builder, this.pageSize = 20})
      : assert(pageSize > 0 && pageSize <= 30);
  final String uid, scope;
  final List<LivePageSource> sources;
  final int pageSize;
  final Widget Function(BuildContext, List<LivePageDoc>, bool cached, Widget controls) builder;
  @override
  State<ScopedLivePages> createState() => _ScopedLivePagesState();
}

class _ScopedLivePagesState extends State<ScopedLivePages> {
  late List<List<LivePageDoc>> _cursors;
  late List<Stream<QuerySnapshot<Map<String, dynamic>>>> _streams;
  StreamSubscription<User?>? _auth;
  bool _invalid = false;
  bool get _same => !_invalid && FirebaseAuth.instance.currentUser?.uid == widget.uid;
  String _t(BuildContext c, String en, String bn) =>
      Localizations.localeOf(c).languageCode == 'bn' ? bn : en;

  @override
  void initState() {
    super.initState();
    _reset();
    _auth = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (mounted && user?.uid != widget.uid && !_invalid) {
        setState(() { _invalid = true; for (final c in _cursors) { c.clear(); } });
      }
    });
  }
  @override
  void didUpdateWidget(covariant ScopedLivePages oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid || oldWidget.scope != widget.scope ||
        oldWidget.sources.length != widget.sources.length || oldWidget.pageSize != widget.pageSize) {
      _invalid = false;
      _reset();
    }
  }
  Stream<QuerySnapshot<Map<String, dynamic>>> _bind(int i) {
    var query = widget.sources[i].query.orderBy(FieldPath.documentId).limit(widget.pageSize);
    if (_cursors[i].isNotEmpty) query = query.startAfterDocument(_cursors[i].last);
    return query.snapshots(includeMetadataChanges: true);
  }
  void _reset() {
    _cursors = List.generate(widget.sources.length, (_) => <LivePageDoc>[]);
    _streams = List.generate(widget.sources.length, _bind);
  }
  void _navigate(int i, VoidCallback change) {
    if (!_same) return;
    setState(() { change(); _streams[i] = _bind(i); });
  }
  @override
  void dispose() { _auth?.cancel(); super.dispose(); }

  Widget _read(int i, List<AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>>> collected) {
    if (i == _streams.length) return _render(collected);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _streams[i], key: ObjectKey(_streams[i]),
      builder: (context, snapshot) => _read(i + 1, [...collected, snapshot]),
    );
  }
  Widget _render(List<AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>>> snapshots) {
    if (!_same) return const SizedBox.shrink();
    final loading = snapshots.any((s) => !s.hasData && !s.hasError);
    final failed = snapshots.any((s) => s.hasError);
    if (loading || failed) {
      return Column(mainAxisSize: MainAxisSize.min, children: [
        if (loading) const LinearProgressIndicator(),
        if (failed) ...[
          Text(_t(context, 'Unable to load this page.', 'এই পাতা লোড করা যায়নি।')),
          OutlinedButton(onPressed: () { if (_same) setState(() { _streams = List.generate(widget.sources.length, _bind); }); },
            child: Text(_t(context, 'Retry page', 'পাতা আবার লোড করুন'))),
        ],
      ]);
    }
    final pages = snapshots.map((s) => s.data!).toList();
    final cached = pages.any((p) => p.metadata.isFromCache || p.metadata.hasPendingWrites);
    final unique = <String, LivePageDoc>{
      for (final page in pages) for (final doc in page.docs)
        if (!doc.metadata.hasPendingWrites) doc.reference.path: doc,
    };
    final controls = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < pages.length; i++) _controls(i, pages[i]),
      if (cached || List.generate(pages.length, (i) => _cursors[i].isNotEmpty || pages[i].docs.length == widget.pageSize).any((value) => value))
        Align(alignment: Alignment.center, child: IconButton(onPressed: () { if (_same) setState(_reset); },
        icon: const Icon(Icons.refresh), tooltip: _t(context, 'Refresh', 'হালনাগাদ'))),
    ]);
    return widget.builder(context, unique.values.toList(growable: false), cached, controls);
  }
  Widget _controls(int i, QuerySnapshot<Map<String, dynamic>> page) {
    final source = widget.sources[i];
    final confirmed = !page.metadata.isFromCache && !page.metadata.hasPendingWrites;
    if (_cursors[i].isEmpty && page.docs.length < widget.pageSize) return const SizedBox.shrink();
    return Wrap(alignment: WrapAlignment.center, spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
      Text(_t(context, source.en, source.bn), style: Theme.of(context).textTheme.labelMedium),
      if (_cursors[i].isNotEmpty) TextButton(onPressed: _cursors[i].isEmpty ? null : () => _navigate(i, () { _cursors[i].removeLast(); }),
        child: Text(_t(context, 'Previous', 'আগের পাতা'))),
      if (page.docs.length == widget.pageSize) TextButton(onPressed: confirmed && page.docs.length == widget.pageSize
          ? () => _navigate(i, () { _cursors[i].add(page.docs.last); }) : null,
        child: Text(_t(context, 'Next', 'পরের পাতা'))),
    ]);
  }
  @override
  Widget build(BuildContext context) {
    if (!_same) return Text(_t(context, 'Account changed. Reopen this screen.', 'অ্যাকাউন্ট বদলেছে। স্ক্রিনটি আবার খুলুন।'));
    return _read(0, const []);
  }
}
