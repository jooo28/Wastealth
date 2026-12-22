import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:waste2wealth/core/constants/app_appearance.dart';
import 'package:waste2wealth/core/localization/app_language.dart';
import 'package:waste2wealth/core/localization/ui_translations.dart';
import 'package:waste2wealth/core/widgets/wastealth_brand.dart';
import 'package:waste2wealth/features/splash/splash_screen.dart';
import 'package:waste2wealth/main.dart';

void main() {
  setUp(() {
    AppLanguage.locale.value = const Locale('en');
    AppAppearance.mode.value = ThemeMode.light;
  });

  double wordOpacity(WidgetTester tester, int i) => tester.widget<Opacity>(
      find.byKey(ValueKey('splash-slogan-word-$i'))).opacity;

  testWidgets('crest first, then name and individual slogan words', (tester) async {
    Future<void> show(double elapsed) => tester.pumpWidget(MaterialApp(
      home: Scaffold(body: WastealthBrandIntro(elapsed: elapsed,
        slogan: 'Reuse More. Spend Less.'))));
    await show(1200);
    expect(find.byKey(const ValueKey('thread-crest')), findsOneWidget);
    expect(wordOpacity(tester, 0), 0);
    await show(3600);
    expect(wordOpacity(tester, 0), greaterThan(0));
    expect(wordOpacity(tester, 1), 0);
    await show(4700);
    for (var i = 0; i < 4; i++) {
      expect(wordOpacity(tester, i), 1);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('theme and language switch without restarting startup animation', (tester) async {
    final pending = Completer<void>();
    await tester.pumpWidget(Waste2WealthApp(startup: pending.future));
    await tester.pump(const Duration(milliseconds: 1800));
    final route = find.byType(SplashScreen);
    final state = tester.state(route);
    final elapsed = tester.widget<WastealthBrandIntro>(find.byType(WastealthBrandIntro)).elapsed;
    expect(elapsed, greaterThan(0));
    AppAppearance.mode.value = ThemeMode.dark;
    AppLanguage.locale.value = const Locale('bn');
    await tester.pump();
    final intro = tester.widget<WastealthBrandIntro>(find.byType(WastealthBrandIntro));
    expect(intro.elapsed, greaterThanOrEqualTo(elapsed));
    expect(intro.slogan, UiTranslations.translate('Reuse More. Spend Less.', languageCode: 'bn'));
    expect(Theme.of(tester.element(route)).scaffoldBackgroundColor, const Color(0xFF121212));
    expect(tester.state(route), same(state));
    AppAppearance.mode.value = ThemeMode.system;
    await tester.pump();
    expect(Theme.of(tester.element(route)).brightness, Brightness.dark);
    AppAppearance.mode.value = ThemeMode.light;
    AppLanguage.locale.value = const Locale('en');
    await tester.pump();
    expect(Theme.of(tester.element(route)).scaffoldBackgroundColor, const Color(0xFFF3EBDD));
    await tester.pump(const Duration(seconds: 5));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(tester.widget<WastealthBrandIntro>(find.byType(WastealthBrandIntro)).waiting, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion completes artwork but does not bypass pending services', (tester) async {
    final pending = Completer<void>();
    await tester.pumpWidget(MaterialApp(home: MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: SplashScreen(startup: pending.future))));
    expect(tester.widget<WastealthBrandIntro>(find.byType(WastealthBrandIntro)).elapsed, 4700);
    expect(wordOpacity(tester, 0), 1);
    expect(find.byType(SplashScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed initialization retains the retry screen', (tester) async {
    final pending = Completer<void>();
    var retries = 0;
    await tester.pumpWidget(Waste2WealthApp(startup: pending.future, onRetry: () => retries++));
    pending.completeError(StateError('test startup failure'));
    await tester.pump();
    expect(find.text('Wastealth could not start'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retries, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets('shared brand uses the transparent theme asset', (tester) async {
    // Match the production app's immediate theme switching policy. Test both
    // directions on the retained widget tree, not an intermediate theme tween.
    for (final brightness in [Brightness.light, Brightness.dark, Brightness.light]) {
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(brightness: brightness),
        themeAnimationDuration: Duration.zero,
        home: const Scaffold(body: WastealthBrandMark(size: 80))));
      await tester.pumpAndSettle();
      expect(Theme.of(tester.element(find.byType(WastealthBrandMark))).brightness,
          brightness);
      final image = tester.widget<Image>(find.byType(Image));
      final asset = image.image as AssetImage;
      expect(asset.assetName, brightness == Brightness.dark
        ? 'assets/images/wastealth_splash_logo_dark.png'
        : 'assets/images/wastealth_splash_logo.png');
    }
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}
