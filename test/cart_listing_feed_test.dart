import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:waste2wealth/core/release/cart_listing_feed.dart';

void main() {
  test('cart query groups are bounded, deterministic and never truncate', () {
    final ids = List.generate(47, (i) => 'id$i');
    final groups = cartListingGroups([...ids.reversed, ids.first]);
    expect(groups.map((g) => g.length), [10, 10, 10, 10, 7]);
    expect(groups.expand((g) => g).toList(), ids.toList()..sort());
    expect(cartListingGroups([]), isEmpty);
    expect(() => cartListingGroups(['valid', '../bad']), throwsArgumentError);
  });
  test('all query groups must arrive and cache remains unconfirmed', () async {
    final a = StreamController<CartListingBatch>();
    final b = StreamController<CartListingBatch>();
    final stream = watchCartListingGroups([['a'], ['b']], (ids) => ids.first == 'a' ? a.stream : b.stream);
    final iterator = StreamIterator(stream);
    final first = iterator.moveNext();
    a.add(const CartListingBatch({'a': {'price': 10}}, confirmed: true));
    b.add(const CartListingBatch({}, confirmed: false));
    expect(await first, isTrue);
    expect(iterator.current.listings.keys, ['a']);
    expect(iterator.current.confirmed, isFalse);
    final second = iterator.moveNext();
    b.add(const CartListingBatch({'b': {'price': 20}}, confirmed: true));
    expect(await second, isTrue);
    expect(iterator.current.confirmed, isTrue);
    expect(iterator.current.listings.keys.toSet(), {'a', 'b'});
    await iterator.cancel();
    expect(a.hasListener, isFalse);
    expect(b.hasListener, isFalse);
    await a.close();
    await b.close();
  });
  test('out-of-scope listing fails closed and cancels source', () async {
    final source = StreamController<CartListingBatch>();
    final result = expectLater(watchCartListingGroups([['a']], (_) => source.stream).first, throwsStateError);
    source.add(const CartListingBatch({'other': {}}, confirmed: true));
    await result;
    expect(source.hasListener, isFalse);
    await source.close();
  });
  test('group failure does not merge a stale successful batch', () async {
    final a = StreamController<CartListingBatch>();
    final b = StreamController<CartListingBatch>();
    final received = <CartListingBatch>[];
    final failed = Completer<void>();
    final restored = Completer<void>();
    final sub = watchCartListingGroups([['a'], ['b']], (ids) => ids.first == 'a' ? a.stream : b.stream).listen((batch) {
      received.add(batch);
      if (received.length == 2) restored.complete();
    }, onError: (Object _) => failed.complete());
    a.add(const CartListingBatch({'a': {}}, confirmed: true));
    b.add(const CartListingBatch({'b': {}}, confirmed: true));
    await Future<void>.delayed(Duration.zero);
    expect(received.length, 1);
    a.addError(StateError('connection lost'));
    await failed.future;
    b.add(const CartListingBatch({'b': {'price': 5}}, confirmed: true));
    await Future<void>.delayed(Duration.zero);
    expect(received.length, 1);
    a.add(const CartListingBatch({}, confirmed: true));
    await restored.future;
    expect(received.last.listings.keys, ['b']);
    await sub.cancel();
    await a.close(); await b.close();
  });
}
