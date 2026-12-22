/// A common unread indicator, expressed in conversations, not message counts.
/// Unknown metadata is not treated as read.
bool? unreadConversation({required String uid, required Object? sender,
    required int? latestMicros, required int? readMicros}) {
  if (uid.isEmpty || sender is! String || sender.isEmpty || latestMicros == null || latestMicros <= 0) return null;
  if (sender == uid) return false;
  return readMicros == null || readMicros < latestMicros;
}

/// Counts unique conversations, never individual messages. A bounded,
/// multi-query scan is not an atomic snapshot. Unknown states are explicit.
class InboxUnreadScan {
  final Map<String, bool?> _seen = {};
  void add(String key, bool? unread) {
    if (key.isEmpty) throw ArgumentError('Missing conversation key');
    if (_seen.containsKey(key) && _seen[key] != unread) {
      _seen[key] = null; // a moving record cannot be confirmed consistently
    } else {
      _seen[key] = unread;
    }
  }
  int get unread => _seen.values.where((v) => v == true).length;
  int get unknown => _seen.values.where((v) => v == null).length;
  int get conversations => _seen.length;
}
