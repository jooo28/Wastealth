import 'package:flutter/material.dart' as material;
import 'package:flutter/widgets.dart' hide Text, Icon;
import '../constants/app_appearance.dart';
import 'ui_translations.dart';

/// Const-compatible UI text. Reads the active locale and theme, including on
/// retained routes, tabs, dialogs and sheets. Raw user text uses Text.raw.
class Text extends material.Text {
  final bool _localize;

  const Text(super.data, {
    super.key, super.style, super.strutStyle, super.textAlign,
    super.textDirection, super.locale, super.softWrap,
    super.overflow, super.textScaler, super.maxLines,
    super.semanticsLabel, super.textWidthBasis,
    super.textHeightBehavior, super.selectionColor,
  }) : _localize = true;

  const Text.raw(super.data, {
    super.key, super.style, super.strutStyle, super.textAlign,
    super.textDirection, super.locale, super.softWrap,
    super.overflow, super.textScaler, super.maxLines,
    super.semanticsLabel, super.textWidthBasis,
    super.textHeightBehavior, super.selectionColor,
  }) : _localize = false;

  const Text.rich(super.textSpan, {
    super.key, super.style, super.strutStyle, super.textAlign,
    super.textDirection, super.locale, super.softWrap,
    super.overflow, super.textScaler, super.maxLines,
    super.semanticsLabel, super.textWidthBasis,
    super.textHeightBehavior, super.selectionColor,
  }) : _localize = true, super.rich();

  String _display(String value, String code) => _localize
      ? UiTranslations.translate(value, languageCode: code) : value;

  InlineSpan _translateSpan(InlineSpan span, BuildContext context, String code) {
    if (span is TextSpan) {
      final spanStyle = span.style;
      return TextSpan(
        text: span.text == null ? null : _display(span.text!, code),
        children: span.children?.map((child) => _translateSpan(child, context, code)).toList(),
        style: spanStyle == null ? null : AppAppearance.readableStyle(context, spanStyle),
        recognizer: span.recognizer,
        mouseCursor: span.mouseCursor, onEnter: span.onEnter,
        onExit: span.onExit,
        semanticsLabel: span.semanticsLabel == null ? null : _display(span.semanticsLabel!, code),
        locale: span.locale, spellOut: span.spellOut,
      );
    }
    return span;
  }

  @override
  Widget build(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    final bangla = code == 'bn';
    final brand = data == 'Wastealth' && style?.fontFamily == 'Erhofa';
    // DefaultTextStyle supplies the current button, field or body style.
    final inherited = DefaultTextStyle.of(context).style;
    final effective = (style == null ? inherited : inherited.merge(style)).copyWith(
      fontFamily: brand ? 'Erhofa' : (bangla ? 'AnekBangla' : 'Gyst'),
      fontFamilyFallback: bangla ? const ['Gyst'] : const ['AnekBangla'],
    );
    final readable = AppAppearance.readableStyle(context, effective);
    return material.Text.rich(
      textSpan == null
          ? TextSpan(text: _display(data ?? '', code))
          : _translateSpan(textSpan!, context, code),
      style: readable, strutStyle: strutStyle,
      textAlign: textAlign, textDirection: textDirection,
      locale: locale, softWrap: softWrap, overflow: overflow,
      textScaler: textScaler, maxLines: maxLines,
      semanticsLabel: semanticsLabel == null ? null : _display(semanticsLabel!, code),
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior, selectionColor: selectionColor,
    );
  }
}

/// Legacy custom cards set icon colors explicitly. Repair low contrast in
/// dark mode while retaining the original brand colors in light mode.
class Icon extends material.Icon {
  const Icon(super.icon, {
    super.key, super.size, super.color, super.semanticLabel,
    super.textDirection, super.shadows, super.fill, super.weight,
    super.grade, super.opticalSize,
  });

  @override
  Widget build(BuildContext context) {
    final theme = material.Theme.of(context);
    final ink = color ?? IconTheme.of(context).color ?? theme.colorScheme.onSurface;
    final explicit = color;
    final adjusted = theme.brightness == material.Brightness.dark &&
        (explicit == null || explicit.a >= .35)
        ? AppAppearance.readableColor(ink, AppAppearance.surfaceBehind(context), minimum: 3)
        : color;
    return material.Icon(icon, size: size, color: adjusted,
      semanticLabel: semanticLabel, textDirection: textDirection,
      shadows: shadows, fill: fill, weight: weight, grade: grade,
      opticalSize: opticalSize,
    );
  }
}
