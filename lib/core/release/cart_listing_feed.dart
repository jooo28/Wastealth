import 'dart:async';
import 'dart:convert';

/// Stable query groups; no arbitrary truncation of a shopper's cart.
List<List<String>> cartListingGroups(Iterable<String> ids) {
  final sorted = ids.toSet().toList()..sort();
  if (sorted.any((id) => id.isEmpty || id == '.' || id == '..' ||
      id.contains('/') || utf8.encode(id).length > 1500)) {
    throw ArgumentError('Invalid listing document ID');
  }
  const size = 10;
  return [for (var i = 0; i < sorted.length; i += size)
    List<String>.unmodifiable(sorted.skip(i).take(size))];
}

class CartListingBatch {
  const CartListingBatch(this.listings, {required this.confirmed});
  final Map<String, Map<String, dynamic>> listings;
  final bool confirmed;
}

/// Wait for every group, reject out-of-scope records and preserve the real
/// distinction between cache results and server-confirmed results. Cancelling
/// the combined stream cancels every underlying listener.
Stream<CartListingBatch> watchCartListingGroups(
  List<List<String>> groups,
  Stream<CartListingBatch> Function(List<String>) watch,
) {
  if (groups.isEmpty) {
    return Stream.value(const CartListingBatch({}, confirmed: true));
  }
  final latest = <int, CartListingBatch>{};
  final subscriptions = <StreamSubscription<CartListingBatch>>[];
  var stopped = false;
  late final StreamController<CartListingBatch> controller;
  void failed(int index, Object error, [StackTrace? stack]) {
    latest.remove(index);
    if (!stopped) controller.addError(error, stack);
  }
  controller = StreamController<CartListingBatch>(
    onListen: () {
      for (var i = 0; i < groups.length; i++) {
        final index = i;
        try {
          subscriptions.add(watch(groups[index]).listen((batch) {
            if (stopped) return;
            if (batch.listings.keys.any((id) => !groups[index].contains(id))) {
              failed(index, StateError('Unexpected listing result'));
              return;
            }
            latest[index] = batch;
            if (latest.length != groups.length) return;
            controller.add(CartListingBatch(Map.unmodifiable({
              for (final value in latest.values) ...value.listings,
            }), confirmed: latest.values.every((value) => value.confirmed)));
          }, onError: (Object e, StackTrace stack) => failed(index, e, stack),
          onDone: () => failed(index, StateError('Listing listener ended'))));
        } catch (e, stack) {
          failed(index, e, stack);
        }
      }
    },
    onCancel: () async {
      stopped = true;
      await Future.wait(subscriptions.map((s) => s.cancel()));
    },
  );
  return controller.stream;
}
