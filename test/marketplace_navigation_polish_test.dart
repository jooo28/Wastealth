import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waste2wealth/core/constants/app_appearance.dart';
import 'package:waste2wealth/core/localization/app_language.dart';
import 'package:waste2wealth/features/spaces/campus_spaces.dart';
import 'package:waste2wealth/features/spaces/workspace_ui.dart';
import 'package:waste2wealth/features/lending/lending_screen.dart';
import 'onboarding_ui_test.dart' as harness;

Finder byKey(String id) => find.byKey(ValueKey(id));
CampusSpace spaceById(String id) => campusSpaces.singleWhere((s) => s.id == id);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppLanguage.locale.value = const Locale('en');
    AppAppearance.mode.value = ThemeMode.light;
  });

  for (final language in ['en', 'bn']) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('all 11 quick panels contain only their actions at 320x480 1.6x: $language ${mode.name}', (tester) async {
        harness.size(tester, const Size(320, 480));
        AppLanguage.locale.value = Locale(language);
        AppAppearance.mode.value = mode;
        for (final space in campusSpaces) {
          await tester.pumpWidget(harness.host(scale: 1.6, home: CampusSpacePage(key: ValueKey(space.id), space: space)));
          await tester.pumpAndSettle();
          final dock = byKey('workspace-quick-actions');
          final scroll = find.byKey(PageStorageKey('workspace-${space.id}-scroll'));
          expect(dock.hitTestable(), findsOneWidget);
          expect(tester.getRect(scroll).bottom, lessThanOrEqualTo(tester.getRect(dock).top));
          await tester.tap(dock);
          await tester.pumpAndSettle();
          final panel = byKey('workspace-${space.id}-quick-scroll');
          expect(panel, findsOneWidget);
          final definition = workspaceDefinition(space.id);
          final panelScrollable = find.descendant(of: panel, matching: find.byType(Scrollable));
          for (final action in definition.actions) {
            final card = byKey('workspace-quick-${space.id}-${action.id}');
            if (card.evaluate().isEmpty) {
              await tester.scrollUntilVisible(card, 100, scrollable: panelScrollable, maxScrolls: 50);
            } else {
              await tester.ensureVisible(card);
            }
            await tester.pumpAndSettle();
            expect(card.hitTestable(), findsOneWidget);
            final widget = tester.widget<WorkspaceActionCard>(card);
            expect(widget.title, language == 'bn' ? action.title.$2 : action.title.$1);
            expect(widget.subtitle, language == 'bn' ? action.subtitle.$2 : action.subtitle.$1);
            expect(tester.takeException(), isNull);
          }
          for (final other in campusSpaces.where((s) => s.id != space.id)) {
            for (final action in workspaceDefinition(other.id).actions) {
              expect(byKey('workspace-quick-${other.id}-${action.id}'), findsNothing);
            }
          }
          await tester.tap(byKey('workspace-close-quick'));
          await tester.pumpAndSettle();
          expect(panel, findsNothing);
          expect(dock.hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
        }
      });
    }
  }

  testWidgets('real create route reopens from dock and hub remembers last workspace', (tester) async {
    harness.size(tester, const Size(390, 780));
    await tester.pumpWidget(harness.host(home: const CampusMarketplace()));
    await tester.pumpAndSettle();
    final borrowTile = find.byWidgetPredicate((w) => w is CampusSpaceTile && w.space.id == 'borrow');
    await tester.ensureVisible(borrowTile);
    await tester.pumpAndSettle();
    await tester.tap(borrowTile);
    await tester.pumpAndSettle();
    await tester.tap(byKey('workspace-quick-actions'));
    await tester.pumpAndSettle();
    final create = byKey('workspace-quick-borrow-create');
    await tester.ensureVisible(create);
    await tester.pumpAndSettle();
    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(find.byType(LendingCreatePage), findsOneWidget);
    expect(tester.widget<LendingCreatePage>(find.byType(LendingCreatePage)).wanted, isTrue);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(byKey('workspace-resume-action').hitTestable(), findsOneWidget);
    await tester.tap(byKey('workspace-resume-action'));
    await tester.pumpAndSettle();
    expect(find.byType(LendingCreatePage), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(CampusMarketplace), findsOneWidget);
    await tester.tap(byKey('workspace-reopen-recent'));
    await tester.pumpAndSettle();
    expect(tester.widget<CampusSpacePage>(find.byType(CampusSpacePage)).space.id, 'borrow');
    expect(byKey('workspace-resume-action').hitTestable(), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    final swapTile = find.byWidgetPredicate((w) => w is CampusSpaceTile && w.space.id == 'swap');
    await tester.ensureVisible(swapTile);
    await tester.pumpAndSettle();
    await tester.tap(swapTile);
    await tester.pumpAndSettle();
    expect(tester.widget<CampusSpacePage>(find.byType(CampusSpacePage)).space.id, 'swap');
    expect(byKey('workspace-resume-action'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('open quick panel switches language and theme live; dismiss does not open another route', (tester) async {
    harness.size(tester, const Size(320, 480));
    await tester.pumpWidget(harness.host(scale: 1.6, home: CampusSpacePage(space: spaceById('borrow'))));
    await tester.pumpAndSettle();
    await tester.tap(byKey('workspace-quick-actions'));
    await tester.pumpAndSettle();
    final first = byKey('workspace-quick-borrow-browse');
    expect(tester.widget<WorkspaceActionCard>(first).title, 'Find items to borrow');
    final sheet = byKey('workspace-quick-surface');
    expect(tester.widget<Material>(sheet).color, Theme.of(tester.element(first)).colorScheme.surface);
    expect(tester.widget<Material>(sheet).color!.a, 1);
    AppLanguage.locale.value = const Locale('bn');
    AppAppearance.mode.value = ThemeMode.dark;
    await tester.pumpAndSettle();
    expect(tester.widget<WorkspaceActionCard>(first).title, 'ধার নেওয়ার পণ্য খুঁজুন');
    expect(Theme.of(tester.element(first)).brightness, Brightness.dark);
    expect(tester.widget<Material>(sheet).color, Theme.of(tester.element(first)).colorScheme.surface);
    expect(tester.widget<Material>(sheet).color!.a, 1);
    await tester.tap(byKey('workspace-close-quick'));
    await tester.pumpAndSettle();
    expect(byKey('workspace-borrow-quick-scroll'), findsNothing);
    expect(byKey('workspace-resume-action'), findsNothing);
    expect(find.byType(CampusSpacePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
