import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waste2wealth/core/release/device_unlock.dart';
import 'package:waste2wealth/core/release/runtime_ui_flags.dart';
import 'package:waste2wealth/core/release/chat_write_quota.dart';
import 'package:waste2wealth/features/profile/account_removal_request.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('runtime flags are a strict cosmetic allowlist with safe defaults', () {
    final disabled = RuntimeUiFlags.parse({'version': 1, 'workspaceHaptics': false, 'notificationSwipe': false});
    expect(disabled.workspaceHaptics, isFalse);
    expect(disabled.notificationSwipe, isFalse);
    for (final bad in <Map<String, dynamic>?>[
      null, {}, {'version': 2, 'workspaceHaptics': false, 'notificationSwipe': false},
      {'version': 1, 'workspaceHaptics': 'false', 'notificationSwipe': false},
      {'version': 1, 'workspaceHaptics': false, 'notificationSwipe': false, 'allowUnverified': true},
    ]) {
      expect(RuntimeUiFlags.parse(bad).workspaceHaptics, isTrue);
      expect(RuntimeUiFlags.parse(bad).notificationSwipe, isTrue);
    }
  });
  test('optional backend features default off in unconfigured build', () {
    expect(ChatWriteQuota.enabled, isFalse);
    expect(RuntimeUiFlags.remoteEnabled, isFalse);
    expect(AccountRemovalRequest.enabled, isFalse);
  });
  test('biometric preference is scoped and invalid paths are rejected', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    SharedPreferences.setMockInitialValues({});
    expect(await DeviceUnlock.isEnabled('account_a'), isFalse);
    expect(await DeviceUnlock.setEnabled('account_a', true), isTrue);
    expect(await DeviceUnlock.isEnabled('account_a'), isTrue);
    expect(await DeviceUnlock.isEnabled('account_b'), isFalse);
    expect(DeviceUnlock.preferenceKey('../account_a'), isNull);
    expect(await DeviceUnlock.setEnabled('../account_a', false), isFalse);
    expect(await DeviceUnlock.isEnabled('account_a'), isTrue);
  });
  test('native biometric false and failure never report authentication', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      messenger.setMockMethodCallHandler(DeviceUnlock.channel, null);
    });
    messenger.setMockMethodCallHandler(DeviceUnlock.channel, (call) async {
      if (call.method == 'available') return true;
      return false;
    });
    expect(await DeviceUnlock.available(), isTrue);
    expect(await DeviceUnlock.authenticate(), isFalse);
    messenger.setMockMethodCallHandler(DeviceUnlock.channel, (_) async { throw PlatformException(code: 'cancelled'); });
    expect(await DeviceUnlock.authenticate(), isFalse);
    expect(await DeviceUnlock.available(), isFalse);
  });
}
