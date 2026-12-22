import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waste2wealth/core/constants/app_appearance.dart';
import 'package:waste2wealth/core/localization/app_language.dart';
import 'package:waste2wealth/features/auth/login_screen.dart';
import 'package:waste2wealth/features/onboarding/onboarding_screen.dart';

// Isolated host uses the same public color mapping as the production theme.
ThemeData palette(bool dark, bool bn) {
  Color c(int v) => AppAppearance.color(v, dark: dark);
  return ThemeData(useMaterial3: true, fontFamily: bn ? 'AnekBangla' : 'Gyst',
    scaffoldBackgroundColor: c(0xFFF3EBDD),
    colorScheme: ColorScheme.fromSeed(seedColor: c(0xFF596047),
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: c(0xFF596047), secondary: c(0xFFC5A56A), surface: c(0xFFF8F2E8),
      onPrimary: dark ? c(0xFFF3EBDD) : c(0xFFF8F2E8), onSurface: c(0xFF34372E)));
}
Widget host({double scale = 1, Widget home = const OnboardingScreen()}) => ValueListenableBuilder<Locale>(
  valueListenable: AppLanguage.locale,
  builder: (_, locale, _) => ValueListenableBuilder<ThemeMode>(
    valueListenable: AppAppearance.mode,
    builder: (_, mode, _) => MaterialApp(
      locale: locale, supportedLocales: const [Locale('en'), Locale('bn')],
      localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
      theme: palette(false, locale.languageCode == 'bn'), darkTheme: palette(true, locale.languageCode == 'bn'),
      themeMode: AppAppearance.effectiveMode(mode), themeAnimationDuration: Duration.zero,
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)), child: child!),
      home: home,
    ),
  ),
);
Finder key(String value) => find.byKey(ValueKey(value));
void size(WidgetTester tester, Size value) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = value;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppLanguage.locale.value = const Locale('en');
    AppAppearance.mode.value = ThemeMode.light;
  });
  testWidgets('four pages, swipe, back, dot and final login navigation', (tester) async {
    size(tester, const Size(390, 780));
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    expect(key('onboarding-title-0'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(key('onboarding-next'));
    await tester.pumpAndSettle();
    expect(key('onboarding-title-1').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.drag(key('onboarding-pages'), const Offset(-330, 0));
    await tester.pumpAndSettle();
    expect(key('onboarding-title-2').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(key('onboarding-back'));
    await tester.pumpAndSettle();
    expect(key('onboarding-title-1').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(key('onboarding-dot-3'));
    await tester.pumpAndSettle();
    expect(find.text('Get Started'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(key('onboarding-next'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('global theme and language switching preserves current page', (tester) async {
    size(tester, const Size(320, 480));
    await tester.pumpWidget(host(scale: 1.6));
    await tester.pumpAndSettle();
    await tester.tap(key('onboarding-dot-2'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Language & appearance'));
    await tester.pumpAndSettle();
    // The localized Text wrapper contains another Material Text. Match the
    // actual menu entry once, rather than traversing both text widgets.
    final darkItem = find.byWidgetPredicate((widget) =>
      widget is CheckedPopupMenuItem<String> && widget.value == 'dark').hitTestable();
    expect(darkItem, findsOneWidget);
    await tester.tap(darkItem);
    await tester.pumpAndSettle();
    expect(AppAppearance.mode.value, ThemeMode.dark);
    expect(tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor, const Color(0xFF121212));
    final art = tester.widget<Container>(key('onboarding-art-2'));
    expect((art.decoration as BoxDecoration).color, const Color(0xFF304A37));
    expect(key('onboarding-counter-2'), findsOneWidget);
    await tester.tap(find.byTooltip('Language & appearance'));
    await tester.pumpAndSettle();
    final banglaItem = find.byWidgetPredicate((widget) =>
      widget is CheckedPopupMenuItem<String> && widget.value == 'bn').hitTestable();
    expect(banglaItem, findsOneWidget);
    await tester.tap(banglaItem);
    await tester.pumpAndSettle();
    expect(find.text('০৩ / ০৪'), findsOneWidget);
    expect(key('onboarding-next').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('ভাষা ও থিম'));
    await tester.pumpAndSettle();
    final systemItem = find.byWidgetPredicate((widget) =>
      widget is CheckedPopupMenuItem<String> && widget.value == 'system').hitTestable();
    expect(systemItem, findsOneWidget);
    await tester.tap(systemItem);
    await tester.pumpAndSettle();
    expect(AppAppearance.mode.value, ThemeMode.system);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpAndSettle();
    expect(tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor, const Color(0xFF121212));
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor, const Color(0xFF121212));
    AppAppearance.mode.value = ThemeMode.light;
    await tester.pumpAndSettle();
    expect(tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor, const Color(0xFFF3EBDD));
    expect(find.text('০৩ / ০৪'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('skip goes to existing login', (tester) async {
    size(tester, const Size(360, 640));
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(key('onboarding-skip'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final language in ['en', 'bn']) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('login fits narrow viewport at 1.6x: $language ${mode.name}', (tester) async {
        size(tester, const Size(320, 480));
        AppLanguage.locale.value = Locale(language);
        AppAppearance.mode.value = mode;
        await tester.pumpWidget(host(scale: 1.6, home: const LoginScreen()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final accountActions = key('login-account-actions');
        expect(accountActions, findsOneWidget);
        final registerButton = find.descendant(of: accountActions, matching: find.byType(TextButton));
        await tester.ensureVisible(registerButton);
        await tester.pumpAndSettle();
        expect(registerButton.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
