/// Keeps a single unconfirmed send's ID within its current route. No message
/// contents are written to disk. A repeated submit with the same text/account/
/// thread can check the exact immutable server message before sending again.
class MessageRetryKey {
  String? _uid, _thread, _text, _id;

  String forAttempt(String uid, String thread, String text, String Function() newId) {
    if (_id == null || _uid != uid || _thread != thread || _text != text) {
      _uid = uid;
      _thread = thread;
      _text = text;
      _id = newId();
    }
    return _id!;
  }

  void confirmed(String id) {
    if (_id != id) return;
    _uid = _thread = _text = _id = null;
  }

  static void verify(Map<String, dynamic> existing, String uid, String text) {
    if (existing['senderId'] != uid || existing['text'] != text ||
        existing['createdAt'] == null) {
      throw StateError('Message identity conflict');
    }
  }
}
