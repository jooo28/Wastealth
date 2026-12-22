import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:waste2wealth/core/constants/app_appearance.dart';
import 'package:waste2wealth/core/localization/app_language.dart';
import 'package:waste2wealth/core/widgets/order_empty_state.dart';

import 'onboarding_ui_test.dart' as harness;

const illustration = ValueKey('order-empty-illustration');

OrderEmptyIllustrationPainter artwork(WidgetTester tester) =>
    tester.widget<CustomPaint>(find.byKey(illustration)).painter!
        as OrderEmptyIllustrationPainter;

Widget screen({bool selling = false, bool filtered = false}) => Scaffold(
  body: Center(child: SingleChildScrollView(
    child: OrderEmptyState(selling: selling, filtered: filtered),
  )),
);

/// Check actual raster alpha, not just the color properties of the painter.
/// A black (or any opaque) rectangular backdrop fails this regression.
Future<void> expectTransparentArtwork(WidgetTester tester) async {
  final finder = find.byKey(const ValueKey('order-empty-artwork-layer'));
  expect(finder, findsOneWidget);
  final boundary = tester.renderObject<RenderRepaintBoundary>(finder);
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      int alpha(int x, int y) => bytes.getUint8((y * image.width + x) * 4 + 3);
      for (final x in [1, image.width - 2]) {
        for (final y in [1, image.height - 2]) {
          expect(alpha(x, y), 0, reason: 'Backdrop must remain transparent');
        }
      }
      expect(alpha(image.width ~/ 2, (image.height * .76).floor()), 255,
        reason: 'Parcel itself must still be painted');
    } finally {
      image.dispose();
    }
  });
}

void main() {
  setUp(() {
    AppLanguage.locale.value = const Locale('en');
    AppAppearance.mode.value = ThemeMode.light;
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark, ThemeMode.system]) {
    for (final language in ['en', 'bn']) {
      for (final selling in [false, true]) {
        testWidgets('receipt entrance fits $mode $language selling=$selling', (tester) async {
          harness.size(tester, const Size(320, 480));
          AppLanguage.locale.value = Locale(language);
          AppAppearance.mode.value = mode;
          await tester.pumpWidget(harness.host(scale: 1.6, home: screen(selling: selling)));
          await tester.pump(const Duration(milliseconds: 500));
          expect(artwork(tester).progress, greaterThan(0));
          expect(artwork(tester).progress, lessThan(1));
          await tester.pumpAndSettle();
          final finished = artwork(tester);
          expect(finished.progress, 1);
          final dark = mode != ThemeMode.light;
          expect(Theme.of(tester.element(find.byKey(illustration))).scaffoldBackgroundColor,
            dark ? const Color(0xFF121212) : const Color(0xFFF3EBDD));
          await expectTransparentArtwork(tester);
          expect(finished.paper, AppAppearance.color(0xFFF8F2E8, dark: dark));
          expect(finished.body, AppAppearance.color(0xFFE5D4BC, dark: dark));
          expect(finished.flap, AppAppearance.color(0xFFE7DCCB, dark: dark));
          expect(AppAppearance.contrast(finished.ink, finished.paper), greaterThanOrEqualTo(4.5));
          expect(AppAppearance.contrast(finished.ink, Color.lerp(finished.paper, finished.tint, .5)!), greaterThanOrEqualTo(3));
          expect(find.text(language == 'bn'
              ? (selling ? 'এখনো কোনো বিক্রয় নেই' : 'এখনো কোনো কেনাকাটা নেই')
              : (selling ? 'No sales yet' : 'No purchases yet')), findsOneWidget);
          await tester.pump(const Duration(seconds: 3));
          expect(artwork(tester).progress, 1);
          expect(tester.binding.hasScheduledFrame, isFalse);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('theme and language change live without restarting the receipt entrance', (tester) async {
    await tester.pumpWidget(harness.host(home: screen()));
    await tester.pumpAndSettle();
    final before = artwork(tester);
    AppLanguage.locale.value = const Locale('bn');
    AppAppearance.mode.value = ThemeMode.dark;
    await tester.pumpAndSettle();
    final after = artwork(tester);
    await expectTransparentArtwork(tester);
    expect(after.progress, 1);
    expect(after.paper, isNot(before.paper));
    expect(after.shouldRepaint(before), isTrue);
    expect(find.text('এখনো কোনো কেনাকাটা নেই'), findsOneWidget);
    AppAppearance.mode.value = ThemeMode.system;
    await tester.pumpAndSettle();
    expect(artwork(tester).paper, after.paper);
    AppAppearance.mode.value = ThemeMode.light;
    AppLanguage.locale.value = const Locale('en');
    await tester.pumpAndSettle();
    expect(artwork(tester).paper, before.paper);
    await expectTransparentArtwork(tester);
    expect(artwork(tester).progress, 1);
    expect(find.text('No purchases yet'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('switching mode and locale during entrance preserves progress', (tester) async {
    await tester.pumpWidget(harness.host(home: screen()));
    await tester.pump(const Duration(milliseconds: 700));
    final before = artwork(tester);
    expect(before.progress, greaterThan(0));
    AppAppearance.mode.value = ThemeMode.dark;
    AppLanguage.locale.value = const Locale('bn');
    await tester.pump();
    expect(artwork(tester).progress, greaterThanOrEqualTo(before.progress));
    expect(artwork(tester).paper, isNot(before.paper));
    await tester.pumpAndSettle();
    expect(artwork(tester).progress, 1);
    expect(find.text('এখনো কোনো কেনাকাটা নেই'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion shows the final pose immediately', (tester) async {
    await tester.pumpWidget(harness.host(home: Builder(builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: true),
      child: screen(selling: true),
    ))));
    expect(artwork(tester).progress, 1);
    await tester.pumpAndSettle();
    expect(find.text('No sales yet'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filtered result uses accurate localized empty-state copy', (tester) async {
    await tester.pumpWidget(harness.host(home: screen(filtered: true)));
    await tester.pumpAndSettle();
    expect(find.text('No orders in this status.'), findsOneWidget);
    expect(find.text('No purchases yet'), findsNothing);
    AppLanguage.locale.value = const Locale('bn');
    await tester.pumpAndSettle();
    expect(find.text('এই অবস্থায় কোনো অর্ডার নেই।'), findsOneWidget);
    expect(artwork(tester).progress, 1);
    expect(tester.takeException(), isNull);
  });
}
