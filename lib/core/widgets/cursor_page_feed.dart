import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'adaptive_feed.dart';
import 'campus_empty_state.dart';
import 'quiet_page_actions.dart';

typedef FeedDocument = QueryDocumentSnapshot<Map<String, dynamic>>;

/// One live page at a time, ordered by document ID (includes legacy records
/// without timestamps). Old pages are not kept as stale mutable records.
/// Callers must use a key containing the account and query/filter scope.
class CursorPageFeed extends StatefulWidget {
  const CursorPageFeed({super.key, required this.uid, required this.query,
    required this.include, required this.buildRow, required this.emptyEn,
    required this.emptyBn, this.emptyIcon = Icons.inventory_2_outlined, this.padding = const EdgeInsets.all(12)});
  final String uid;
  final Query<Map<String, dynamic>> query;
  final bool Function(FeedDocument) include;
  final Widget Function(BuildContext, FeedDocument, bool confirmed) buildRow;
  final String emptyEn, emptyBn;
  final IconData emptyIcon;
  final EdgeInsets padding;
  @override
  State<CursorPageFeed> createState() => _CursorPageFeedState();
}
class _CursorPageFeedState extends State<CursorPageFeed> {
  static const _pageSize = 30;
  final List<FeedDocument> _cursors = [];
  late Stream<QuerySnapshot<Map<String, dynamic>>> _stream;
  StreamSubscription<User?>? _auth;
  bool _invalid = false;
  bool get _same => !_invalid && FirebaseAuth.instance.currentUser?.uid == widget.uid;
  String _t(String en, String bn) => Localizations.localeOf(context).languageCode == 'bn' ? bn : en;
  @override
  void initState() {
    super.initState();
    _bind();
    _auth = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (mounted && user?.uid != widget.uid) {
        setState(() { _invalid = true; _cursors.clear(); });
      }
    });
  }
  void _bind() {
    var query = widget.query.orderBy(FieldPath.documentId).limit(_pageSize);
    if (_cursors.isNotEmpty) query = query.startAfterDocument(_cursors.last);
    _stream = query.snapshots(includeMetadataChanges: true);
  }
  void _navigate(VoidCallback update) {
    if (!_same) return;
    setState(() { update(); _bind(); });
  }
  @override
  void dispose() { _auth?.cancel(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    if (!_same) return Center(child: Text(_t('Account changed. Reopen this screen.', 'অ্যাকাউন্ট বদলেছে। স্ক্রিনটি আবার খুলুন।')));
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      key: ObjectKey(_stream), stream: _stream,
      builder: (context, snapshot) {
        if (!_same) return const SizedBox.shrink();
        if (snapshot.hasError) return FeedLoadError(onRetry: () => _navigate(() {}));
        if (!snapshot.hasData) return const FeedSkeleton();
        final data = snapshot.data!;
        final confirmed = !data.metadata.isFromCache && !data.metadata.hasPendingWrites;
        final page = data.docs.take(_pageSize).toList();
        final visible = page.where(widget.include).toList();
        // Rules allow at most 30 records. A full page may have a next page;
        // a final full page can therefore lead to an empty page.
        final hasNext = data.docs.length == _pageSize;
        return ListView.builder(padding: widget.padding, itemCount: visible.length + 2,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                DataFreshnessNotice(cached: !confirmed),
                if (visible.isEmpty && confirmed) CampusEmptyState(
                  icon: widget.emptyIcon,
                  titleEn: hasNext || _cursors.isNotEmpty ? 'No matches here' : widget.emptyEn,
                  titleBn: hasNext || _cursors.isNotEmpty ? 'এখানে মিল নেই' : widget.emptyBn,
                ),
              ]);
            }
            if (index <= visible.length) {
              final doc = visible[index - 1];
              return KeyedSubtree(key: ValueKey(doc.id), child: widget.buildRow(context, doc, confirmed));
            }
            return QuietPageActions(
              pageScoped: hasNext || _cursors.isNotEmpty,
              onPrevious: _cursors.isNotEmpty ? () => _navigate(() { _cursors.removeLast(); }) : null,
              onNext: confirmed && hasNext ? () => _navigate(() { _cursors.add(page.last); }) : null,
              onRefresh: !confirmed || hasNext || _cursors.isNotEmpty ? () => _navigate(_cursors.clear) : null,
            );
          });
      },
    );
  }
}
