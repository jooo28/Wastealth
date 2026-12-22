import 'package:flutter_test/flutter_test.dart';
import 'package:waste2wealth/core/release/confirmed_bulk_action.dart';

void main() {
  test('bulk actions commit bounded chunks and count only confirmed records', () async {
    final sizes = <int>[];
    final result = await runConfirmedBulk<int>(
      items: List.generate(45, (i) => i),
      canContinue: () => true,
      commit: (chunk) async { sizes.add(chunk.length); },
    );
    expect(sizes, [20, 20, 5]);
    expect(result.confirmed, 45);
    expect(result.complete, isTrue);
  });
  test('failed or ambiguous chunk stops without retry or false success', () async {
    var calls = 0;
    final result = await runConfirmedBulk<int>(
      items: List.generate(50, (i) => i),
      canContinue: () => true,
      commit: (_) async {
        if (++calls == 2) {
          throw StateError('unconfirmed');
        }
      },
    );
    expect(calls, 2);
    expect(result.confirmed, 20);
    expect(result.total, 50);
    expect(result.complete, isFalse);
  });
  test('account change stops subsequent chunks', () async {
    var active = true;
    final result = await runConfirmedBulk<int>(
      items: List.generate(30, (i) => i),
      canContinue: () => active,
      commit: (_) async { active = false; },
    );
    expect(result.confirmed, 20);
    expect(result.complete, isFalse);
  });
  test('no operation runs without an active account or with empty items', () async {
    Future<void> unexpected(List<int> _) async { fail('Unexpected commit'); }
    final stopped = await runConfirmedBulk<int>(items: [1], canContinue: () => false, commit: unexpected);
    final empty = await runConfirmedBulk<int>(items: [], canContinue: () => true, commit: unexpected);
    expect(stopped.confirmed, 0);
    expect(stopped.complete, isFalse);
    expect(empty.complete, isTrue);
  });
}
