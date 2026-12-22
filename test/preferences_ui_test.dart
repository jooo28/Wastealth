import 'package:flutter/material.dart' as material;
import 'package:flutter/material.dart' hide Text, Icon;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waste2wealth/core/constants/app_appearance.dart';
import 'package:waste2wealth/core/localization/app_language.dart';
import 'package:waste2wealth/core/localization/localized_text.dart';
import 'package:waste2wealth/core/localization/ui_translations.dart';
import 'package:waste2wealth/core/widgets/app_preference_actions.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppLanguage.locale.value = const Locale('en');
    AppAppearance.mode.value = ThemeMode.system;
  });

  test('language and appearance persist, including rapid changes', () async {
    await Future.wait([AppLanguage.setLanguage('bn'), AppLanguage.setLanguage('en'), AppLanguage.setLanguage('bn')]);
    await Future.wait([AppAppearance.setMode(ThemeMode.dark), AppAppearance.setMode(ThemeMode.light), AppAppearance.setMode(ThemeMode.dark)]);
    AppLanguage.locale.value = const Locale('en');
    AppAppearance.mode.value = ThemeMode.system;
    await AppLanguage.initialize();
    await AppAppearance.initialize();
    expect(AppLanguage.locale.value.languageCode, 'bn');
    expect(AppAppearance.mode.value, ThemeMode.dark);
  });

  test('known labels and generated formats are translated without changing data', () {
    expect(UiTranslations.translate('Home', languageCode: 'en'), 'Home');
    expect(UiTranslations.translate('Home', languageCode: 'bn'), 'হোম');
    expect(UiTranslations.translate('5 kg', languageCode: 'bn'), '৫ কেজি');
    expect(UiTranslations.translate('৫ kg', languageCode: 'bn'), '৫ কেজি');
    expect(UiTranslations.translate('3 saved materials', languageCode: 'bn'), '৩ সংরক্ষিত পণ্য');
    expect(UiTranslations.translate('26 Nov 2026', languageCode: 'bn'), '২৬ নভে ২০২৬');
    expect(UiTranslations.translate('A1B2C3', languageCode: 'bn'), 'A1B2C3');
  });

  test('legacy Sage aliases restore Moya without altering dark tokens', () {
    const aliases = <int, int>{
      0xFF2F6B4F: 0xFF596047,
      0xFF18352A: 0xFF343A2B,
      0xFFF7F5EE: 0xFFF3EBDD,
      0xFFDDEBDD: 0xFFD9D7C4,
      0xFF6B726D: 0xFF777468,
      0xFFC8CEC9: 0xFFDCD1C1,
      0xFFF5EFE4: 0xFFF8F2E8,
      0xFF5F625B: 0xFF596047,
      0xFF59675D: 0xFF596047,
      0xFF536046: 0xFF596047,
      0xFF466553: 0xFF596047,
      0xFF4C6042: 0xFF596047,
      0xFF7B827E: 0xFF777468,
      0xFF8B918D: 0xFF777468,
      0xFF929894: 0xFF777468,
      0xFF9A9F9B: 0xFF777468,
      0xFFA1A6A2: 0xFFA39B8A,
      0xFFC5CAC6: 0xFFDCD1C1,
      0xFFC9CECA: 0xFFDCD1C1,
      0xFFD8DCC7: 0xFFD9D7C4,
      0xFFD8DDD3: 0xFFDDD8C6,
      0xFFD8DED3: 0xFFDDD8C6,
      0xFFD8DFD5: 0xFFDDD8C6,
      0xFFD9DFD5: 0xFFDDD8C6,
      0xFFDCE0C9: 0xFFD9D7C4,
      0xFFDCE2D1: 0xFFD9D7C4,
      0xFFDDE0C8: 0xFFD9D7C4,
      0xFFE0E3DF: 0xFFE8E4D5,
      0xFFE1E4E0: 0xFFE8E4D5,
      0xFFE3E7E4: 0xFFE8E4D5,
      0xFFE6E8E4: 0xFFE8E4D5,
      0xFFE7E8E4: 0xFFE8E4D5,
      0xFFE8E9E5: 0xFFF8F2E8,
    };
    for (final entry in aliases.entries) {
      expect(AppAppearance.color(entry.key, dark: false).toARGB32(), entry.value);
    }
    expect(AppAppearance.color(0xFF2F6B4F, dark: true).toARGB32(), 0xFFDDBB7D);
    expect(AppAppearance.color(0xFF18352A, dark: true).toARGB32(), 0xFFF8F2E7);
    expect(AppAppearance.color(0xFFDDEBDD, dark: true).toARGB32(), 0xFF304A37);
    expect(AppAppearance.color(0xFFF7F5EE, dark: true).toARGB32(), 0xFF121212);
    expect(AppAppearance.color(0xFF6B726D, dark: true).toARGB32(), 0xFFBDB3A2);
    expect(AppAppearance.color(0xFFC8CEC9, dark: true).toARGB32(), 0xFF756C60);
    expect(AppAppearance.color(0x19596047, dark: false).toARGB32(), 0x19596047);
    expect(AppAppearance.color(0xFFF3EBDD, dark: false).toARGB32(), 0xFFF3EBDD);
    expect(AppAppearance.effectiveMode(ThemeMode.system), ThemeMode.dark);
    expect(AppAppearance.effectiveMode(ThemeMode.dark), ThemeMode.dark);
    expect(AppAppearance.effectiveMode(ThemeMode.light), ThemeMode.light);
    expect(UiTranslations.translate('System Default', languageCode: 'bn'), 'অ্যাপের ডিফল্ট থিম');
  });

  test('base palettes and low contrast repair', () {
    expect(AppAppearance.color(0xFFF3EBDD, dark: false).toARGB32(), 0xFFF3EBDD);
    expect(AppAppearance.color(0xFFF3EBDD, dark: true).toARGB32(), 0xFF121212);
    expect(AppAppearance.color(0xFFF8F2E8, dark: true).toARGB32(), 0xFF242321);
    expect(AppAppearance.color(0xFF596047, dark: true).toARGB32(), 0xFFDDBB7D);
    expect(AppAppearance.color(0xFF34372E, dark: true).toARGB32(), 0xFFF8F2E7);
    expect(AppAppearance.color(0xFF777468, dark: true).toARGB32(), 0xFFBDB3A2);
    final background = AppAppearance.color(0xFFF8F2E8, dark: true);
    final ink = AppAppearance.color(0xFF34372E, dark: true);
    expect(AppAppearance.contrast(ink, background), greaterThanOrEqualTo(4.5));
    final foreground = AppAppearance.readableColor(background, background);
    expect(AppAppearance.contrast(foreground, background), greaterThanOrEqualTo(4.5));
  });

  testWidgets('language and theme change without losing entered text', (tester) async {
    final controller = TextEditingController(text: 'My listing 123');
    addTearDown(controller.dispose);
    await tester.pumpWidget(ValueListenableBuilder<Locale>(
      valueListenable: AppLanguage.locale,
      builder: (_, locale, _) => ValueListenableBuilder<ThemeMode>(
        valueListenable: AppAppearance.mode,
        builder: (_, mode, _) => MaterialApp(
          locale: locale,
          supportedLocales: const [Locale('en'), Locale('bn')],
          localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
          theme: ThemeData.light(), darkTheme: ThemeData.dark(), themeMode: AppAppearance.effectiveMode(mode),
          themeAnimationDuration: Duration.zero,
          home: Scaffold(body: Column(children: [
            const AppPreferenceActions(),
            const Text('Home', key: ValueKey('localized')),
            const Text.raw('Home', key: ValueKey('raw')),
            TextField(controller: controller),
            Builder(builder: (context) => Text.raw(Theme.of(context).brightness.name, key: const ValueKey('brightness'))),
          ])),
        ),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.runAsync(() async {
      await AppLanguage.setLanguage('bn');
      await AppAppearance.setMode(ThemeMode.dark);
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    String rendered(String key) {
      final target = find.descendant(of: find.byKey(ValueKey(key)), matching: find.byWidgetPredicate((w) => w is material.Text && w.runtimeType == material.Text));
      final widget = tester.widget<material.Text>(target);
      return widget.data ?? widget.textSpan!.toPlainText();
    }
    expect(rendered('localized'), 'হোম');
    expect(rendered('raw'), 'Home');
    expect(rendered('brightness'), 'dark');
    expect(controller.text, 'My listing 123');
    await tester.runAsync(() async {
      await AppLanguage.setLanguage('en');
      await AppAppearance.setMode(ThemeMode.light);
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(rendered('localized'), 'Home');
    expect(rendered('brightness'), 'light');
    expect(controller.text, 'My listing 123');
    await tester.runAsync(() async {
      await AppAppearance.setMode(ThemeMode.system);
      await AppLanguage.setLanguage('bn');
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(rendered('brightness'), 'dark');
    expect(rendered('localized'), 'হোম');
    expect(controller.text, 'My listing 123');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
