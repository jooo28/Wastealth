/// UI-only guard against accidental rapid repeat sends. It is not a server
/// quota or a substitute for Firestore authorization. Stopwatch is monotonic.
class MessageSendGuard {
  MessageSendGuard({Duration Function()? elapsed}) : this._(elapsed);
  MessageSendGuard._(this._elapsed);
  final Duration Function()? _elapsed;
  final Stopwatch _clock = Stopwatch()..start();
  Duration? _last;
  bool tryStart() {
    final now = _elapsed?.call() ?? _clock.elapsed;
    final last = _last;
    if (last != null && now - last < const Duration(seconds: 2)) return false;
    _last = now;
    return true;
  }
}
