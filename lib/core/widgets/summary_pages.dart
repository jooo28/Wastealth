import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

typedef SummaryDocument = QueryDocumentSnapshot<Map<String, dynamic>>;

/// A server-confirmed summary scan. Only one 30-document request per action;
/// results are explicitly scoped and are not a snapshot-isolated total.
/// In page mode only the current page is retained (plus cursor references).
class SummaryPages extends StatefulWidget {
  const SummaryPages({super.key, required this.scope, required this.query,
    required this.labelEn, required this.labelBn, required this.builder,
    this.accumulate = true});
  final String scope, labelEn, labelBn;
  final Query<Map<String, dynamic>>? query;
  final bool accumulate;
  final Widget Function(BuildContext, List<SummaryDocument>, Widget) builder;

  @override
  State<SummaryPages> createState() => _SummaryPagesState();
}

class _SummaryPagesState extends State<SummaryPages> {
  static const _size = 30;
  final _records = <String, SummaryDocument>{};
  final _cursors = <SummaryDocument>[];
  SummaryDocument? _last;
  StreamSubscription<User?>? _auth;
  String? _uid;
  int _generation = 0;
  bool _busy = false, _loaded = false, _end = false, _error = false;
  bool get _same => _uid != null && FirebaseAuth.instance.currentUser?.uid == _uid;
  String _t(String en, String bn) => Localizations.localeOf(context).languageCode == 'bn' ? bn : en;

  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser?.uid;
    _auth = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (!mounted || user?.uid == _uid) return;
      setState(() { _uid = user?.uid; _reset(); });
      if (_same) unawaited(_load());
    });
    if (_same) unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant SummaryPages oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scope != widget.scope || oldWidget.accumulate != widget.accumulate ||
        (oldWidget.query == null) != (widget.query == null)) {
      _reset();
      if (_same) unawaited(_load());
    }
  }

  void _reset() {
    _generation++;
    _records.clear();
    _cursors.clear();
    _last = null;
    _busy = _loaded = _end = _error = false;
  }

  Future<void> _load() async {
    final source = widget.query;
    if (source == null || !_same || !mounted || _busy) return;
    final ticket = _generation;
    setState(() { _busy = true; _error = false; });
    try {
      var query = source.orderBy(FieldPath.documentId).limit(_size);
      if (_cursors.isNotEmpty) query = query.startAfterDocument(_cursors.last);
      final page = await query.get(const GetOptions(source: Source.server));
      if (!mounted || !_same || ticket != _generation) return;
      if (page.metadata.isFromCache || page.metadata.hasPendingWrites) {
        throw StateError('Unconfirmed summary');
      }
      setState(() {
        if (!widget.accumulate) _records.clear();
        for (final doc in page.docs) { _records[doc.id] = doc; }
        _last = page.docs.isEmpty ? null : page.docs.last;
        _end = page.docs.length < _size;
        _loaded = true;
        _busy = false;
      });
    } catch (_) {
      if (!mounted || !_same || ticket != _generation) return;
      setState(() { _error = true; _busy = false; });
    }
  }

  void _refresh() {
    if (!_same || _busy) return;
    setState(_reset);
    unawaited(_load());
  }

  void _next() {
    final last = _last;
    if (!_same || _busy || _end || last == null) return;
    setState(() { _cursors.add(last); });
    unawaited(_load());
  }

  void _previous() {
    if (!_same || _busy || widget.accumulate || _cursors.isEmpty) return;
    setState(() { _cursors.removeLast(); });
    unawaited(_load());
  }

  @override
  void dispose() { _generation++; _auth?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    if (!_same) return Center(child: Text(_t('Sign in to view information.', 'তথ্য দেখতে লগইন করুন।')));
    if (widget.query == null) return widget.builder(context, const [], const SizedBox.shrink());
    if (_loaded && !_busy && !_error && _end && (widget.accumulate || _cursors.isEmpty)) {
      return widget.builder(context, _records.values.toList(growable: false),
        IconButton(onPressed: _refresh,
          tooltip: _t('Refresh ${widget.labelEn.toLowerCase()}', '${widget.labelBn} হালনাগাদ'),
          icon: const Icon(Icons.refresh_rounded), iconSize: 18));
    }
    final controls = Column(mainAxisSize: MainAxisSize.min, children: [
      if (_error) Text(_t('Unable to load. Try again.', 'তথ্য পাওয়া যায়নি। আবার চেষ্টা করুন।'))
      else if (_busy) const LinearProgressIndicator(),
      Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
        if (!_loaded || _error || !_end || (!widget.accumulate && _cursors.isNotEmpty))
          Text(_t(widget.labelEn, widget.labelBn), style: Theme.of(context).textTheme.labelMedium),
        if (_loaded && (!_end || (!widget.accumulate && _cursors.isNotEmpty)))
          Text(_t('· Shown only', '· দেখানো তথ্য'), style: Theme.of(context).textTheme.labelSmall),
        if (!widget.accumulate && _cursors.isNotEmpty) TextButton(onPressed: _busy || _error || _cursors.isEmpty ? null : _previous, child: Text(_t('Previous', 'আগের পাতা'))),
        if (!_end) TextButton(onPressed: !_loaded || _busy || _error ? null : _next, child: Text(widget.accumulate ? _t('Load more', 'আরও দেখুন') : _t('Next', 'পরের পাতা'))),
        IconButton(onPressed: _busy ? null : _refresh, tooltip: _t('Refresh ${widget.labelEn.toLowerCase()}', '${widget.labelBn} হালনাগাদ'), icon: const Icon(Icons.refresh)),
      ]),
    ]);
    if (!_loaded || _error) return Center(child: controls);
    return widget.builder(context, _records.values.toList(growable: false), controls);
  }
}
