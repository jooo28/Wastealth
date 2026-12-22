import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:waste2wealth/core/constants/app_appearance.dart';
import 'package:waste2wealth/core/localization/app_language.dart';
import 'package:waste2wealth/core/widgets/campus_empty_state.dart';
import 'package:waste2wealth/core/widgets/quiet_page_actions.dart';
import 'onboarding_ui_test.dart' as harness;

void main() {
  setUp(() {
    AppLanguage.locale.value = const Locale('en');
    AppAppearance.mode.value = ThemeMode.light;
  });

  test('hero role colors maintain readable contrast in both themes', () {
    for (final dark in [false, true]) {
      for (final seller in [false, true]) {
        final panel = AppAppearance.heroSurface(dark: dark, seller: seller);
        expect(AppAppearance.contrast(AppAppearance.heroInk(dark: dark), panel), greaterThanOrEqualTo(4.5));
        expect(AppAppearance.contrast(AppAppearance.heroMuted(dark: dark), panel), greaterThanOrEqualTo(4.5));
        if (dark) {
          expect(panel.computeLuminance(), lessThan(.1));
        }
      }
    }
    expect(AppAppearance.effectiveMode(ThemeMode.system), ThemeMode.dark);
    expect(AppAppearance.heroSurface(dark: false), AppAppearance.moyaInk);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark, ThemeMode.system]) {
    for (final language in ['en', 'bn']) {
      testWidgets('quiet controls and completed animation fit $mode $language', (tester) async {
        harness.size(tester, const Size(320, 480));
        AppLanguage.locale.value = Locale(language);
        AppAppearance.mode.value = mode;
        final bn = language == 'bn';
        var next = 0;
        await tester.pumpWidget(harness.host(scale: 1.6, home: Scaffold(body: ListView(children: [
          const QuietPageActions(),
          QuietPageActions(pageScoped: true, onNext: () => next++),
          const CampusEmptyState(titleEn: 'No offers here', titleBn: 'এখানে কোনো প্রস্তাব নেই', icon: Icons.swap_horiz_rounded),
        ]))));
        await tester.pumpAndSettle();
        expect(find.text(bn ? 'আগের পাতা' : 'Previous'), findsNothing);
        expect(find.text(bn ? 'পরের পাতা' : 'Next'), findsOneWidget);
        expect(find.text(bn ? 'এখানে কোনো প্রস্তাব নেই' : 'No offers here'), findsOneWidget);
        expect(find.byIcon(Icons.refresh), findsNothing);
        await tester.tap(find.text(bn ? 'পরের পাতা' : 'Next'));
        expect(next, 1);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(tester.binding.hasScheduledFrame, isFalse);
      });
    }
  }

  testWidgets('confirmed single page has no permanent pagination bar', (tester) async {
    await tester.pumpWidget(harness.host(home: const Scaffold(body: QuietPageActions())));
    await tester.pumpAndSettle();
    expect(find.byType(TextButton), findsNothing);
    expect(find.byType(IconButton), findsNothing);
  });

  testWidgets('empty-state title and palette switch live without animation looping', (tester) async {
    harness.size(tester, const Size(320, 480));
    await tester.pumpWidget(harness.host(scale: 1.6, home: const Scaffold(body: SingleChildScrollView(child: CampusEmptyState(titleEn: 'No requests here', titleBn: 'এখানে কোনো আবেদন নেই')))));
    await tester.pumpAndSettle();
    expect(find.text('No requests here'), findsOneWidget);
    AppLanguage.locale.value = const Locale('bn');
    AppAppearance.mode.value = ThemeMode.dark;
    await tester.pumpAndSettle();
    expect(find.text('এখানে কোনো আবেদন নেই'), findsOneWidget);
    final context = tester.element(find.byType(CampusEmptyState));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion displays the finished empty state immediately', (tester) async {
    await tester.pumpWidget(harness.host(home: Builder(builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: true),
      child: const Scaffold(body: CampusEmptyState(titleEn: 'No history here', titleBn: 'এখানে ইতিহাস নেই')),
    ))));
    await tester.pumpAndSettle();
    expect(find.text('No history here'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });
}
