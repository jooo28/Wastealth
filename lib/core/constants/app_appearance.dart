import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One persisted appearance preference for the entire app. No per-page state.
class AppAppearance {
  AppAppearance._();
  static final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.system);
  static const _key = 'wastealth_theme_mode';
  static Future<void> _saveQueue = Future<void>.value();

  static Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      mode.value = switch (prefs.getString(_key)) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
    } catch (e) {
      debugPrint('Appearance preference unavailable: $e');
    }
  }

  static Future<void> setMode(ThemeMode value) async {
    mode.value = value;
    _saveQueue = _saveQueue.then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_key, mode.value.name);
      } catch (e) {
        debugPrint('Appearance preference could not be saved: $e');
      }
    });
    await _saveQueue;
  }

  // Product appearance policy: only explicit Light uses Moya. The saved
  // System Default option selects the application's Obsidian Gold default,
  // even on a light OS. Keep the persisted preference and UI selection intact.
  static ThemeMode effectiveMode(ThemeMode preference) =>
      preference == ThemeMode.light ? ThemeMode.light : ThemeMode.dark;

  static bool get isDark => effectiveMode(mode.value) == ThemeMode.dark;

  // Moya colors recovered from the approved reference screenshots.
  static const moyaCard = Color(0xFFE7DCCB);
  static const moyaCardSoft = Color(0xFFDDD8C6);
  static const moyaInk = Color(0xFF343A2B);
  static Color heroSurface({required bool dark, bool seller = false}) =>
      dark ? const Color(0xFF302A23) : seller ? const Color(0xFF596047) : moyaInk;
  static Color heroInk({required bool dark}) =>
      dark ? const Color(0xFFF8F2E7) : const Color(0xFFF8F2E8);
  static Color heroMuted({required bool dark}) =>
      dark ? const Color(0xFFD2C4AF) : const Color(0xFFE8E4D5);
  static Color heroAccent({required bool dark}) =>
      dark ? const Color(0xFFE6C58B) : const Color(0xFFE5D4BC);
  static Color heroShadow({required bool dark}) =>
      dark ? const Color(0x33000000) : const Color(0x23343A2B);

  static const moyaOutline = Color(0xFFDCD1C1);

  // Legacy Sage / green-grey UI tokens, resolved ONLY for light mode.
  // Do not rewrite the original tokens: they still feed the established
  // Obsidian Gold dark mapping (including its category/status variations).
  static const _moyaLightAliases = <int, int>{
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

  /// Registers both inherited dependencies so retained tabs and routes rebuild.
  static void watch(BuildContext context) {
    Theme.of(context);
    Localizations.localeOf(context);
  }

  // The original light palette is preserved. Dark surfaces use Obsidian Gold
  // neutrals; foreground and accent colors are raised in luminance.
  static const _dark = <int, int>{
    0xFFF3EBDD: 0xFF121212,
    0xFFF7F5EE: 0xFF121212,
    0xFFF8F2E8: 0xFF242321,
    0xFFF8F1E5: 0xFF242321,
    0xFFF5EEDF: 0xFF292724,
    0xFFF5EFE4: 0xFF292724,
    0xFFE7DCCB: 0xFF33302B,
    0xFFD9D7C4: 0xFF3C352B,
    0xFFE8E4D5: 0xFF302D28,
    0xFFE5D4BC: 0xFF453827,
    0xFFDCD1C1: 0xFF827565,
    0xFF596047: 0xFFDDBB7D,
    0xFF343A2B: 0xFFF8F2E7,
    0xFF34372E: 0xFFF8F2E7,
    0xFF777468: 0xFFBDB3A2,
    0xFFC5A56A: 0xFFE6C58B,
    0xFF2F6B4F: 0xFFDDBB7D,
    0xFF18352A: 0xFFF8F2E7,
    0xFF6B726D: 0xFFBDB3A2,
    0xFFDDEBDD: 0xFF304A37,
    0xFFF1E6C9: 0xFF443B29,
    0xFFC8CEC9: 0xFF756C60,
    0xFF9B7425: 0xFFE6C58B,
    0xFF9C514B: 0xFFF0AAA1,
    0xFF9A5A50: 0xFFF0AAA1,
    0xFFF1D9D3: 0xFF51332F,
    0xFFF2DDD7: 0xFF51332F,
    0xFFFFFFFF: 0xFF242321,
  };

  static Color color(int value, {bool? dark}) {
    final original = Color(value);
    if ((value >> 24) != 0xFF) return original;
    if (!(dark ?? isDark)) {
      return Color(_moyaLightAliases[value] ?? value);
    }
    final explicit = _dark[value];
    if (explicit != null) return Color(explicit);
    // Preserve the hue of legacy category and status colors while moving
    // pastel surfaces and dark ink to their dark-mode equivalents.
    final hsl = HSLColor.fromColor(original);
    final lightness = hsl.lightness;
    if (lightness >= .72) {
      return hsl.withSaturation((hsl.saturation * .45).clamp(.06, .32).toDouble())
          .withLightness(lightness >= .91 ? .15 : .23).toColor();
    }
    return hsl.withSaturation((hsl.saturation * .68).clamp(.08, .52).toDouble())
        .withLightness(lightness < .30 ? .88 : .74).toColor();
  }

  static double contrast(Color foreground, Color background) {
    final rendered = Color.alphaBlend(foreground, background);
    final a = rendered.computeLuminance();
    final b = background.computeLuminance();
    return a >= b ? (a + .05) / (b + .05) : (b + .05) / (a + .05);
  }

  // Nearest opaque painted surface (or composited translucent surface).
  // Kept for text contrast repair on the legacy custom cards and hero panels.
  static Color surfaceBehind(BuildContext context) {
    final theme = Theme.of(context);
    final fills = <Color>[];
    context.visitAncestorElements((element) {
      final w = element.widget;
      Color? c;
      if (w is DecoratedBox && w.decoration is BoxDecoration) {
        final d = w.decoration as BoxDecoration;
        final gradient = d.gradient;
        if (gradient != null && gradient.colors.isNotEmpty) {
          c = gradient.colors[gradient.colors.length ~/ 2];
        } else {
          c = d.color;
        }
      } else if (w is ColoredBox) {
        c = w.color;
      } else if (w is Material && w.type != MaterialType.transparency) {
        c = w.color ?? theme.colorScheme.surface;
      } else if (w is Scaffold) {
        c = w.backgroundColor ?? theme.scaffoldBackgroundColor;
      }
      if (c != null && c.a > 0) {
        fills.add(c);
        if (c.a >= 1) return false;
      }
      return true;
    });
    var background = theme.scaffoldBackgroundColor;
    for (final fill in fills.reversed) {
      background = Color.alphaBlend(fill, background);
    }
    return background;
  }

  static Color readableColor(Color foreground, Color background, {double minimum = 4.5}) {
    if (contrast(foreground, background) >= minimum) return foreground;
    const lightInk = Color(0xFFF8F2E7);
    const darkInk = Color(0xFF121212);
    return contrast(lightInk, background) >= contrast(darkInk, background)
        ? lightInk : darkInk;
  }

  static TextStyle readableStyle(BuildContext context, TextStyle style) {
    if (Theme.of(context).brightness != Brightness.dark || style.foreground != null) return style;
    final foreground = style.color;
    if (foreground == null) return style;
    final background = surfaceBehind(context);
    return style.copyWith(color: readableColor(foreground, background));
  }
}
