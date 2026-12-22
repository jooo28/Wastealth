/// Runs bounded, sequential online operations. Each callback must complete only
/// after server confirmation. Never retries a failed/ambiguous commit blindly.
class ConfirmedBulkResult {
  const ConfirmedBulkResult({required this.total, required this.confirmed});
  final int total;
  final int confirmed;
  bool get complete => confirmed == total;
}

Future<ConfirmedBulkResult> runConfirmedBulk<T>({
  required List<T> items,
  required bool Function() canContinue,
  required Future<void> Function(List<T>) commit,
}) async {
  final snapshot = List<T>.unmodifiable(items);
  const chunkSize = 20;
  var confirmed = 0;
  while (confirmed < snapshot.length) {
    if (!canContinue()) break;
    final end = confirmed + chunkSize < snapshot.length
        ? confirmed + chunkSize
        : snapshot.length;
    try {
      await commit(snapshot.sublist(confirmed, end));
    } catch (_) {
      break;
    }
    confirmed = end;
  }
  return ConfirmedBulkResult(total: snapshot.length, confirmed: confirmed);
}
