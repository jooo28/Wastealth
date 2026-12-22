import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

typedef MessageRecord = QueryDocumentSnapshot<Map<String, dynamic>>;

/// Extends a server-confirmed live head with older immutable messages.
/// Older pages are in memory only, scoped to the existing authorized route.
/// Each request uses a server cursor and at most 100 documents.
class PagedMessageHistory extends StatefulWidget {
  const PagedMessageHistory({super.key, required this.uid, required this.head,
    required this.messages, required this.buildMessage});
  final String uid;
  final List<MessageRecord> head;
  final CollectionReference<Map<String, dynamic>> messages;
  final Widget Function(BuildContext, MessageRecord) buildMessage;
  @override
  State<PagedMessageHistory> createState() => _PagedMessageHistoryState();
}

class _PagedMessageHistoryState extends State<PagedMessageHistory> {
  static const _pageSize = 100;
  static const _maxOlder = 400;
  List<MessageRecord> _older = [];
  bool _busy = false;
  bool _end = false;
  bool _error = false;
  int _generation = 0;
  bool get _same => FirebaseAuth.instance.currentUser?.uid == widget.uid;
  String _t(String en, String bn) => Localizations.localeOf(context).languageCode == 'bn' ? bn : en;

  @override
  void didUpdateWidget(covariant PagedMessageHistory oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldIds = oldWidget.head.map((d) => d.id).toList();
    final ids = widget.head.map((d) => d.id).toSet();
    if (oldWidget.uid != widget.uid || oldWidget.messages.path != widget.messages.path ||
        (oldIds.isNotEmpty && !oldIds.any(ids.contains))) {
      _generation++;
      _older = [];
      _end = false;
      _busy = false;
      _error = false;
      return;
    }
    // A live head can move as new messages arrive. Preserve previously
    // visible immutable messages only when an older page has been loaded.
    if (_older.isNotEmpty) {
      final seen = {...ids};
      final merged = <MessageRecord>[
        for (final d in [...oldWidget.head, ..._older]) if (seen.add(d.id)) d,
      ];
      if (merged.length > _maxOlder) _end = false;
      _older = merged.take(_maxOlder).toList();
    }
  }

  Future<void> _load() async {
    if (_busy || _end || !_same || widget.head.isEmpty || _older.length >= _maxOlder) return;
    final cursor = _older.isEmpty ? widget.head.last : _older.last;
    final generation = ++_generation;
    final remaining = _maxOlder - _older.length;
    final size = remaining < _pageSize ? remaining : _pageSize;
    setState(() { _busy = true; _error = false; });
    try {
      final page = await widget.messages.orderBy('createdAt', descending: true)
          .startAfterDocument(cursor).limit(size).get(const GetOptions(source: Source.server));
      if (!mounted || generation != _generation || !_same) return;
      final currentCursor = _older.isEmpty ? (widget.head.isEmpty ? null : widget.head.last) : _older.last;
      if (currentCursor?.id != cursor.id || page.metadata.isFromCache || page.metadata.hasPendingWrites) {
        setState(() => _error = true);
        return;
      }
      final seen = {for (final d in [...widget.head, ..._older]) d.id};
      setState(() {
        _older = [..._older, for (final d in page.docs) if (seen.add(d.id)) d];
        _end = page.docs.length < size;
      });
    } catch (_) {
      if (mounted && generation == _generation) setState(() => _error = true);
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_same) return const SizedBox.shrink();
    final all = [...widget.head, ..._older];
    final showMore = !_end && (widget.head.length >= _pageSize || _older.isNotEmpty);
    return ListView.builder(reverse: true, padding: const EdgeInsets.all(12),
      itemCount: all.length + (showMore ? 1 : 0), itemBuilder: (c, index) {
        if (index < all.length) {
          final d = all[index];
          return KeyedSubtree(key: ValueKey(d.id), child: widget.buildMessage(c, d));
        }
        if (_older.length >= _maxOlder) {
          return Text(_t('Older history limit reached for this session (500 messages).', 'এই সেশনে পুরোনো বার্তার সীমা পূর্ণ (৫০০টি)।'), textAlign: TextAlign.center);
        }
        return OutlinedButton.icon(onPressed: _busy ? null : _load, icon: const Icon(Icons.history),
          label: Text(_busy ? _t('Loading…', 'লোড হচ্ছে…') : _error ? _t('Retry older messages', 'পুরোনো বার্তা আবার চেষ্টা করুন') : _t('Load earlier messages', 'আগের বার্তা লোড করুন')));
      });
  }
}
