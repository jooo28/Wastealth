import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'adaptive_feed.dart';

typedef CatalogueDocument = QueryDocumentSnapshot<Map<String, dynamic>>;

/// Explicit server pages, never an unbounded listener. Filtering and sorting
/// can operate on all pages retrieved so far; the footer states coverage.
/// A refresh is needed to see updates to earlier pages (not a snapshot-isolated
/// global index). Details and purchase paths still revalidate live stock.
class CataloguePages extends StatefulWidget {
  const CataloguePages({super.key, required this.query, required this.scope,
    required this.builder, required this.loading, this.allowBatchScan = false});
  final bool allowBatchScan;
  final Query<Map<String,dynamic>> query;
  final String scope;
  final Widget Function(BuildContext, List<CatalogueDocument>) builder;
  final Widget Function() loading;
  @override State<CataloguePages> createState() => _CataloguePagesState();
}

class _CataloguePagesState extends State<CataloguePages> {
  static const _size = 30;
  final _records = <String,CatalogueDocument>{};
  CatalogueDocument? _cursor;
  StreamSubscription<User?>? _auth;
  String? _uid;
  int _generation = 0;
  bool _busy = false, _end = false, _error = false, _batch = false;
  bool get _same => _uid != null && FirebaseAuth.instance.currentUser?.uid == _uid;
  String _t(String en,String bn) => Localizations.localeOf(context).languageCode == 'bn' ? bn : en;

  @override void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser?.uid;
    _auth = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (!mounted || user?.uid == _uid) return;
      setState(() { _uid = user?.uid; _reset(); });
      if (_same) unawaited(_next());
    });
    if (_same) unawaited(_next());
  }
  @override void didUpdateWidget(covariant CataloguePages oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scope != widget.scope) { _reset(); if (_same) unawaited(_next()); }
  }
  void _reset() { _generation++; _records.clear(); _cursor=null; _busy=false; _end=false; _error=false; _batch=false; }
  void _refresh() { if (!_same) return; setState(_reset); unawaited(_next()); }
  Future<void> _next() async {
    if (!mounted || !_same || _busy || _end) return;
    final generation = _generation;
    setState(() { _busy=true; _error=false; });
    try {
      var query = widget.query.orderBy(FieldPath.documentId).limit(_size);
      final cursor = _cursor;
      if (cursor != null) query = query.startAfterDocument(cursor);
      final page = await query.get(const GetOptions(source: Source.server));
      if (!mounted || generation != _generation || !_same) return;
      if (page.metadata.isFromCache || page.metadata.hasPendingWrites) {
        throw StateError('Unconfirmed catalogue page');
      }
      setState(() {
        for (final doc in page.docs) { _records[doc.id]=doc; }
        if (page.docs.isNotEmpty) _cursor=page.docs.last;
        _end=page.docs.length<_size;
        _busy=false;
      });
    } catch (_) {
      if (!mounted || generation != _generation || !_same) return;
      setState(() { _error=true; _busy=false; });
    }
  }
  // Explicit opt-in: at most 600 server documents per batch. Stop on error,
  // account/scope change, user cancellation or end; never silently retry.
  Future<void> _scanBatch() async {
    if (!mounted || !_same || _busy || _end || _batch) return;
    final generation = _generation;
    setState(() { _batch = true; _error = false; });
    try {
      for (var page = 0; page < 20; page++) {
        if (!mounted || generation != _generation || !_same ||
            !_batch || _end || _error) {
          break;
        }
        await _next();
      }
    } finally {
      if (mounted && generation == _generation && _same) {
        setState(() { _batch = false; });
      }
    }
  }
  @override void dispose() { _generation++; _auth?.cancel(); super.dispose(); }
  @override Widget build(BuildContext context) {
    if (!_same) return Center(child: Text(_t('Sign in to view records.','রেকর্ড দেখতে লগইন করুন।')));
    if (_records.isEmpty && _busy) return widget.loading();
    if (_error && _records.isEmpty) {
      return FeedLoadError(onRetry: () => unawaited(_next()));
    }
    return LayoutBuilder(builder:(context,constraints)=>Column(children:[
      Expanded(child:widget.builder(context,_records.values.toList(growable:false))),
      SafeArea(top:false,child:ConstrainedBox(
        constraints:BoxConstraints(maxHeight:constraints.maxHeight*.32),
        child:SingleChildScrollView(child:Padding(padding:const EdgeInsets.all(8),child:Column(mainAxisSize:MainAxisSize.min,children:[
          if (_busy) const LinearProgressIndicator(),
          if (_error) Text(_t('Could not load more. Try again.',
            'আরও তথ্য পাওয়া যায়নি। আবার চেষ্টা করুন।')),
          Wrap(alignment:WrapAlignment.center,children:[
            if (!_end) TextButton(onPressed:_busy||_batch?null:()=>unawaited(_next()),child:Text(_t('Load more','আরও দেখুন'))),
            if (!_end) Tooltip(message: _t('Search and filters apply to items shown. Load more to explore further.', 'অনুসন্ধান ও ফিল্টার দেখানো পণ্যে প্রযোজ্য। আরও দেখতে নিচের বাটন ব্যবহার করুন।'), triggerMode: TooltipTriggerMode.tap, child: const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.info_outline, size: 18))),
            if (widget.allowBatchScan && (!_end || _batch))
              TextButton(
                onPressed: _batch ? () => setState(() { _batch = false; })
                    : _busy || _end ? null : () => unawaited(_scanBatch()),
                child: Text(_batch ? _t('Stop loading','লোড বন্ধ করুন')
                    : _t('Load more at once','একসঙ্গে আরও দেখুন')),
              ),
            IconButton(onPressed:_busy||_batch?null:_refresh,tooltip:_t('Refresh catalogue','তালিকা হালনাগাদ'),icon:const Icon(Icons.refresh)),
          ]),
        ]))),
      )),
    ]));
  }
}
