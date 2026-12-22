import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'adaptive_feed.dart';
import 'quiet_page_actions.dart';

/// A live, bounded document-ID page. Existing row/layout builders remain in
/// charge of their appearance. Counts, search and client sorting are per-page;
/// global search/ranking needs a separately indexed search model.
class PagedQueryPanel extends StatefulWidget {
  const PagedQueryPanel({super.key, required this.uid, required this.query,
    required this.scope, required this.builder, this.locked = false});
  final String? uid;
  final Query<Map<String,dynamic>> query;
  final String scope;
  final AsyncWidgetBuilder<QuerySnapshot<Map<String,dynamic>>> builder;
  final bool locked;
  @override
  State<PagedQueryPanel> createState() => _PagedQueryPanelState();
}

class _PagedQueryPanelState extends State<PagedQueryPanel> {
  static const _size = 30;
  final _cursors = <QueryDocumentSnapshot<Map<String,dynamic>>>[];
  Stream<QuerySnapshot<Map<String,dynamic>>>? _stream;
  StreamSubscription<User?>? _auth;
  bool _invalid = false;
  bool get _same => !_invalid && widget.uid != null && FirebaseAuth.instance.currentUser?.uid == widget.uid;
  String _t(String en,String bn) => Localizations.localeOf(context).languageCode=='bn'?bn:en;

  @override
  void initState() {
    super.initState();
    _bind();
    _auth = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (mounted && user?.uid != widget.uid) {
        setState(() { _invalid = true; _stream = null; _cursors.clear(); });
      }
    });
  }
  @override
  void didUpdateWidget(covariant PagedQueryPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid || oldWidget.scope != widget.scope) {
      _cursors.clear();
      _invalid = false;
      _bind();
    }
  }
  void _bind() {
    if (!_same) { _stream = null; return; }
    var query = widget.query.orderBy(FieldPath.documentId).limit(_size);
    if (_cursors.isNotEmpty) query = query.startAfterDocument(_cursors.last);
    _stream = query.snapshots(includeMetadataChanges:true);
  }
  void _move(VoidCallback update) {
    if (!_same || widget.locked) return;
    setState(() { update(); _bind(); });
  }
  @override
  void dispose() { _auth?.cancel(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    if (!_same) return Center(child: Text(_t('Sign in or reopen this screen.', 'লগইন করুন অথবা স্ক্রিনটি আবার খুলুন।')));
    return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
      key:ObjectKey(_stream), stream:_stream,
      builder:(context,snapshot) {
        if (!_same) return const SizedBox.shrink();
        final data = snapshot.data;
        final confirmed = !snapshot.hasError && data != null && !data.metadata.isFromCache && !data.metadata.hasPendingWrites;
        final pageDocs = data?.docs ?? const <QueryDocumentSnapshot<Map<String,dynamic>>>[];
        final hasNext = confirmed && pageDocs.length == _size;
        // Do not show account-private cached results or enable old mutations.
        final content = snapshot.hasError ? FeedLoadError(onRetry:()=>_move((){})) : data != null && !confirmed
          ? CachedTransactionView(title:_t('Results not confirmed','ফলাফল নিশ্চিত নয়'),pending:data.metadata.hasPendingWrites,onRetry:()=>_move((){}))
          : widget.builder(context,snapshot);
        // Live snapshots already refresh a confirmed single page. Keep navigation
        // available for earlier/later pages and retain explicit retry for errors.
        final hasPrevious = _cursors.isNotEmpty;
        return LayoutBuilder(builder: (context, constraints) => Column(children: [
          Expanded(child: content),
          if (!widget.locked && (hasPrevious || hasNext))
            SafeArea(top: false, child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight * .28),
            child: SingleChildScrollView(child: QuietPageActions(
              pageScoped: hasPrevious || hasNext,
              onPrevious: hasPrevious ? () => _move(() { _cursors.removeLast(); }) : null,
              onNext: hasNext ? () => _move(() { _cursors.add(pageDocs.last); }) : null,
              onRefresh: () => _move(_cursors.clear),
            )),
          )),
        ]));
      },
    );
  }
}
