import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:waste2wealth/core/constants/app_appearance.dart';
import 'package:waste2wealth/core/localization/app_language.dart';
import 'package:waste2wealth/features/splash/splash_screen.dart';
import 'package:waste2wealth/main.dart';

void main() {
  setUp(() {
    AppLanguage.locale.value = const Locale('en');
    AppAppearance.mode.value = ThemeMode.light;
  });

  testWidgets('Wastealth app launches successfully', (tester) async {
    await tester.pumpWidget(const Waste2WealthApp());
    expect(find.byType(Waste2WealthApp), findsOneWidget);
    // Dispose the splash timer before it attempts real Firebase sign-in.
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets('production root switches both palettes and locales without replacing the splash route', (tester) async {
    tester.binding.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.binding.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(const Waste2WealthApp());
    final splash = find.byType(SplashScreen);
    final originalState = tester.state(splash);
    void verify(Brightness brightness, String language, int background) {
      final context = tester.element(splash);
      expect(Theme.of(context).brightness, brightness);
      expect(Localizations.localeOf(context).languageCode, language);
      final theme = Theme.of(context);
      expect(theme.scaffoldBackgroundColor, Color(background));
      final dark = brightness == Brightness.dark;
      expect(theme.colorScheme.surface, Color(dark ? 0xFF242321 : 0xFFF8F2E8));
      expect(theme.colorScheme.primary, Color(dark ? 0xFFDDBB7D : 0xFF596047));
      expect(theme.textTheme.bodyMedium?.color, Color(dark ? 0xFFF8F2E7 : 0xFF34372E));
      if (!dark) {
        expect(theme.colorScheme.primaryContainer, const Color(0xFFD9D7C4));
        expect(theme.colorScheme.surfaceContainerHigh, const Color(0xFFE7DCCB));
        expect(theme.colorScheme.surfaceContainerHighest, const Color(0xFFDDD8C6));
        expect(theme.colorScheme.outlineVariant, const Color(0xFFDCD1C1));
      }
      expect(AppAppearance.isDark, dark);
      expect(tester.state(splash), same(originalState));
    }
    verify(Brightness.light, 'en', 0xFFF3EBDD);
    AppAppearance.mode.value = ThemeMode.dark;
    AppLanguage.locale.value = const Locale('bn');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    verify(Brightness.dark, 'bn', 0xFF121212);
    AppAppearance.mode.value = ThemeMode.system;
    await tester.pump();
    verify(Brightness.dark, 'bn', 0xFF121212);
    tester.binding.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pump();
    verify(Brightness.dark, 'bn', 0xFF121212);
    AppLanguage.locale.value = const Locale('en');
    AppAppearance.mode.value = ThemeMode.light;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    verify(Brightness.light, 'en', 0xFFF3EBDD);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}
