import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waste2wealth/core/constants/app_appearance.dart';
import 'package:waste2wealth/core/localization/app_language.dart';
import 'package:waste2wealth/features/spaces/campus_spaces.dart';
import 'package:waste2wealth/features/spaces/workspace_ui.dart';
import 'onboarding_ui_test.dart' as harness;

Finder actionKey(String space, String action) =>
    find.byKey(ValueKey('workspace-$space-$action'));

Future<void> reveal(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(target, 110,
        scrollable: find.byType(Scrollable).first, maxScrolls: 50);
  } else {
    await tester.ensureVisible(target);
  }
  await tester.pumpAndSettle();
}

Widget exampleGrid(ScrollController controller, {bool reduced = false}) =>
    MaterialApp(home: Builder(builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: Scaffold(body: ListView(controller: controller, children: [
        WorkspaceActionGrid(cards: [
          for (var i = 0; i < 8; i++) WorkspaceActionCard(
            key: ValueKey('example-$i'), title: 'Action $i',
            subtitle: 'Details', icon: Icons.inventory_2_outlined,
            boxed: true, onTap: () {},
          ),
        ]),
      ])),
    )));

Finder exampleReveal(int index) => find.ancestor(
    of: find.byKey(ValueKey('example-$index')),
    matching: find.byType(WorkspaceScrollReveal));

double opacity(WidgetTester tester, int index) => tester.widget<Opacity>(
    find.descendant(of: exampleReveal(index), matching: find.byType(Opacity)).first).opacity;

double horizontalShift(WidgetTester tester, int index) => tester.widget<Transform>(
    find.descendant(of: exampleReveal(index), matching: find.byType(Transform)).first)
    .transform.storage[12];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppLanguage.locale.value = const Locale('en');
    AppAppearance.mode.value = ThemeMode.light;
  });

  testWidgets('all 11 workspaces use two-column boxed actions with original keys', (tester) async {
    harness.size(tester, const Size(390, 780));
    for (final space in campusSpaces) {
      await tester.pumpWidget(harness.host(home: CampusSpacePage(space: space)));
      await tester.pumpAndSettle();
      final actions = workspaceDefinition(space.id).actions;
      final first = actionKey(space.id, actions[0].id);
      final second = actionKey(space.id, actions[1].id);
      await reveal(tester, first);
      expect(find.byType(WorkspaceActionGrid), findsOneWidget);
      final left = tester.getRect(first), right = tester.getRect(second);
      expect(left.top, closeTo(right.top, 1));
      expect(left.height, closeTo(right.height, 1));
      expect(left.right, lessThan(right.left));
      for (final action in actions) {
        final card = tester.widget<WorkspaceActionCard>(actionKey(space.id, action.id));
        expect(card.boxed, isTrue);
        expect(card.title, action.title.$1);
        expect(card.subtitle, action.subtitle.$1);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
  });

  testWidgets('unseen rows slide from opposite sides only on viewport entry and do not replay', (tester) async {
    harness.size(tester, const Size(390, 280));
    final controller = ScrollController();
    await tester.pumpWidget(exampleGrid(controller));
    await tester.pumpAndSettle();
    expect(opacity(tester, 0), 1);
    expect(opacity(tester, 1), 1);
    expect(opacity(tester, 6), 0);
    expect(opacity(tester, 7), 0);
    expect(horizontalShift(tester, 6), lessThan(0));
    expect(horizontalShift(tester, 7), greaterThan(0));
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 80));
    expect(opacity(tester, 6), greaterThan(0));
    expect(opacity(tester, 6), lessThan(1));
    expect(horizontalShift(tester, 6), lessThan(0));
    expect(horizontalShift(tester, 7), greaterThan(0));
    await tester.pumpAndSettle();
    expect(opacity(tester, 6), 1);
    expect(opacity(tester, 7), 1);
    controller.jumpTo(0);
    await tester.pumpAndSettle();
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pump();
    expect(opacity(tester, 6), 1);
    expect(opacity(tester, 7), 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('large Bengali text reflows into one column with live theme and language switching', (tester) async {
    harness.size(tester, const Size(320, 480));
    final space = campusSpaces.singleWhere((s) => s.id == 'borrow');
    final actions = workspaceDefinition(space.id).actions;
    await tester.pumpWidget(harness.host(scale: 1.6, home: CampusSpacePage(space: space)));
    await tester.pumpAndSettle();
    final first = actionKey(space.id, actions[0].id);
    final second = actionKey(space.id, actions[1].id);
    await reveal(tester, first);
    AppLanguage.locale.value = const Locale('bn');
    AppAppearance.mode.value = ThemeMode.dark;
    await tester.pumpAndSettle();
    await reveal(tester, first);
    final a = tester.getRect(first), b = tester.getRect(second);
    expect(a.left, closeTo(b.left, 1));
    expect(a.bottom, lessThan(b.top));
    expect(tester.widget<WorkspaceActionCard>(first).title, actions[0].title.$2);
    expect(Theme.of(tester.element(first)).brightness, Brightness.dark);
    expect(first.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion keeps even unseen cards fully visible without translation', (tester) async {
    harness.size(tester, const Size(390, 280));
    final controller = ScrollController();
    await tester.pumpWidget(exampleGrid(controller, reduced: true));
    await tester.pumpAndSettle();
    for (var i = 0; i < 8; i++) {
      expect(opacity(tester, i), 1);
      expect(horizontalShift(tester, i), 0);
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });
}
