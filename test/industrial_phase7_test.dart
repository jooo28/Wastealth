import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waste2wealth/core/widgets/message_send_guard.dart';
import 'package:waste2wealth/core/constants/app_appearance.dart';
import 'package:waste2wealth/core/localization/app_language.dart';
import 'onboarding_ui_test.dart' as harness;
import 'package:waste2wealth/features/profile/device_privacy_screen.dart';
import 'package:waste2wealth/features/campus_tools/local_text_draft.dart';
import 'package:waste2wealth/features/campus_tools/sell_draft_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('send guard uses two-second monotonic cooldown per screen', () {
    var elapsed = Duration.zero;
    final a = MessageSendGuard(elapsed: () => elapsed);
    final b = MessageSendGuard(elapsed: () => elapsed);
    expect(a.tryStart(), isTrue);
    expect(a.tryStart(), isFalse);
    expect(b.tryStart(), isTrue);
    elapsed = const Duration(milliseconds: 1999);
    expect(a.tryStart(), isFalse);
    elapsed = const Duration(seconds: 2);
    expect(a.tryStart(), isTrue);
    expect(a.tryStart(), isFalse);
  });
  test('device draft removal is account-scoped and preserves unrelated keys', () async {
    SharedPreferences.setMockInitialValues({'theme': 'dark', 'wastealth.workspace.v1.alice.pins': ['sell']});
    expect(await SellDraftStore('alice').save({'title': 'Example'}), isTrue);
    expect(await SellDraftStore('bob').save({'title': 'Other'}), isTrue);
    for (final kind in LocalTextDraftStore.kinds) {
      expect(await LocalTextDraftStore('alice', kind).save({'title': 'Example'}), isTrue);
    }
    expect(await DeviceDraftPrivacy.count('alice'), 7);
    expect(await DeviceDraftPrivacy.clear('alice'), isTrue);
    expect(await DeviceDraftPrivacy.count('alice'), 0);
    expect(await DeviceDraftPrivacy.count('bob'), 1);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme'), 'dark');
    expect(prefs.getStringList('wastealth.workspace.v1.alice.pins'), ['sell']);
  });
  test('invalid UID cannot target another preference namespace', () async {
    SharedPreferences.setMockInitialValues({'theme': 'dark'});
    for (final uid in ['', '../alice', 'alice.bob', 'a/b']) {
      expect(DeviceDraftPrivacy.keys(uid), isEmpty);
      expect(await DeviceDraftPrivacy.clear(uid), isFalse);
    }
    expect((await SharedPreferences.getInstance()).getString('theme'), 'dark');
  });
  for (final dark in [false,true]) {
    for (final bn in [false,true]) {
      testWidgets('guest device privacy read-only at 320x480 1.6x: $bn $dark', (tester) async {
        harness.size(tester, const Size(320,480));
        AppLanguage.locale.value = Locale(bn?'bn':'en');
        AppAppearance.mode.value = dark?ThemeMode.dark:ThemeMode.light;
        await tester.pumpWidget(harness.host(scale:1.6,home:const DevicePrivacyScreen()));
        await tester.pumpAndSettle();
        final message = find.text(bn?'খসড়া পরিচালনা করতে লগইন করুন।':'Sign in to manage your drafts.');
        final scrollable = find.descendant(of:find.byType(DevicePrivacyScreen),matching:find.byType(Scrollable));
        await tester.scrollUntilVisible(message.hitTestable(),120,scrollable:scrollable,maxScrolls:20);
        expect(message.hitTestable(),findsOneWidget);
        expect(find.byKey(const ValueKey('remove-device-drafts')),findsNothing);
        expect(tester.takeException(),isNull);
      });
    }
  }
}
