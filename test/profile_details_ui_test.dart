import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waste2wealth/core/constants/app_appearance.dart';
import 'package:waste2wealth/core/localization/app_language.dart';
import 'package:waste2wealth/core/localization/ui_translations.dart';
import 'package:waste2wealth/core/widgets/app_preference_actions.dart';
import 'package:waste2wealth/features/profile/profile_details_screen.dart';
import 'package:waste2wealth/features/profile/settings_screen.dart';
import 'onboarding_ui_test.dart' as harness;

Finder rendered(String value) => find.byWidgetPredicate((w) =>
    w.runtimeType == Text && w is Text &&
    (w.data ?? w.textSpan?.toPlainText()) == value);

Widget details(VoidCallback edit) => Scaffold(
  appBar: AppBar(title: Builder(builder: (context) => Text(Localizations.localeOf(context).languageCode == 'bn' ? 'প্রোফাইলের তথ্য' : 'Profile Details')), actions: const [AppPreferenceActions()]),
  body: ProfileDetailsContent(
    academic: Builder(builder: (context) => Text(
      Localizations.localeOf(context).languageCode == 'bn'
        ? 'যাচাইকৃত একাডেমিক তথ্য' : 'Verified academic details')),
    displayName: 'Demo Student', email: 'demo.student@example.invalid',
    phone: '+880 1000000000', location: 'Dhaka',
    bio: 'A long synthetic campus profile that should wrap without losing the original words.',
    avatarType: 'female', onEdit: edit,
  ),
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppLanguage.locale.value = const Locale('en');
    AppAppearance.mode.value = ThemeMode.light;
  });

  for (final language in ['en', 'bn']) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('private details fit 320x480 at 1.6x: $language ${mode.name}', (tester) async {
        harness.size(tester, const Size(320, 480));
        AppLanguage.locale.value = Locale(language);
        AppAppearance.mode.value = mode;
        var edits = 0;
        await tester.pumpWidget(harness.host(scale: 1.6, home: details(() => edits++)));
        await tester.pumpAndSettle();
        expect(rendered(language == 'bn' ? 'যোগাযোগের তথ্য' : 'Contact information'), findsOneWidget);
        expect(rendered('demo.student@example.invalid'), findsOneWidget);
        expect(rendered('+880 1000000000'), findsOneWidget);
        expect(tester.takeException(), isNull);
        final edit = find.byKey(const ValueKey('profile-details-edit'));
        await tester.ensureVisible(edit);
        await tester.pumpAndSettle();
        await tester.tap(edit);
        expect(edits, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('details retains raw contact data and scroll state on live switches', (tester) async {
    harness.size(tester, const Size(390, 780));
    await tester.pumpWidget(harness.host(home: details(() {})));
    await tester.pumpAndSettle();
    final list = find.byKey(const PageStorageKey('profile-details-scroll'));
    final state = tester.state<ScrollableState>(find.descendant(of: list, matching: find.byType(Scrollable)).first);
    await tester.drag(list, const Offset(0, -120));
    await tester.pumpAndSettle();
    AppLanguage.locale.value = const Locale('bn');
    AppAppearance.mode.value = ThemeMode.dark;
    await tester.pumpAndSettle();
    expect(rendered('যোগাযোগের তথ্য'), findsOneWidget);
    expect(rendered('demo.student@example.invalid'), findsOneWidget);
    expect(rendered('+880 1000000000'), findsOneWidget);
    expect(tester.state<ScrollableState>(find.descendant(of: list, matching: find.byType(Scrollable)).first), same(state));
    expect(Theme.of(tester.element(list)).brightness, Brightness.dark);
    AppLanguage.locale.value = const Locale('en');
    AppAppearance.mode.value = ThemeMode.light;
    await tester.pumpAndSettle();
    expect(rendered('Contact information'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('theme selector updates even when system and light have same brightness', (tester) async {
    harness.size(tester, const Size(800, 600));
    tester.binding.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.binding.platformDispatcher.clearPlatformBrightnessTestValue);
    // No MaterialApp rebuild on mode changes: proves direct preference listening.
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: AppPreferenceActions())));
    final menu = find.byType(PopupMenuButton<ThemeMode>);
    expect(tester.widget<PopupMenuButton<ThemeMode>>(menu).initialValue, ThemeMode.light);
    AppAppearance.mode.value = ThemeMode.system;
    await tester.pumpAndSettle();
    expect(tester.widget<PopupMenuButton<ThemeMode>>(menu).initialValue, ThemeMode.system);
    AppAppearance.mode.value = ThemeMode.dark;
    await tester.pumpAndSettle();
    expect(tester.widget<PopupMenuButton<ThemeMode>>(menu).initialValue, ThemeMode.dark);
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings reflects same-brightness mode preference changes', (tester) async {
    harness.size(tester, const Size(800, 1000));
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();
    final scroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(rendered('Light'), 240, scrollable: scroll);
    expect(rendered('Light'), findsOneWidget);
    AppAppearance.mode.value = ThemeMode.system;
    await tester.pumpAndSettle();
    expect(rendered('System Default'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('new interface translations do not modify raw email or ID values', () {
    for (final value in ['Confirm demo', 'Please sign in to view your cart',
      'Thanks for rating your purchased product.', 'Wastealth could not start',
      'Order history options', 'Enter price for 1 unit']) {
      expect(UiTranslations.translate(value, languageCode: 'bn'), isNot(value));
      expect(UiTranslations.translate(value, languageCode: 'en'), value);
    }
    expect(UiTranslations.translate('DEMO-001', languageCode: 'bn'), 'DEMO-001');
  });
}
