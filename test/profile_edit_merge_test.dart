import 'package:flutter_test/flutter_test.dart';
import 'package:waste2wealth/core/release/profile_edit_merge.dart';
import 'package:waste2wealth/core/release/order_write_quota.dart';

void main() {
  test('unchanged local field preserves the confirmed remote edit', () {
    expect(ProfileEditMerge.resolve('old', 'remote', 'old'), 'remote');
  });
  test('local-only and identical simultaneous edits are preserved', () {
    expect(ProfileEditMerge.resolve('old', 'old', 'local'), 'local');
    expect(ProfileEditMerge.resolve('old', 'same', 'same'), 'same');
  });
  test('different simultaneous edits reject rather than overwrite', () {
    expect(() => ProfileEditMerge.resolve('old', 'remote', 'local'), throwsStateError);
    expect(ProfileEditMerge.resolve('old', 'old', ''), '');
  });
  test('order quota defaults off until the matching staged client is built', () {
    expect(OrderWriteQuota.enabled, isFalse);
    expect(OrderWriteQuota.maximum, 20);
  });
}
