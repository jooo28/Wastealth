import 'package:flutter/material.dart' hide Text, Icon;
import '../constants/app_appearance.dart';
import '../localization/app_language.dart';
import '../localization/localized_text.dart';
import '../localization/ui_translations.dart';

/// Also available before sign-in; settings never require a student account.
class AppPreferenceActions extends StatelessWidget {
  const AppPreferenceActions({super.key});

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppAppearance.mode,
      builder: (context, mode, _) => _buildActions(context, mode),
    );
  }

  Widget _buildActions(BuildContext context, ThemeMode mode) {
    final compact = MediaQuery.sizeOf(context).width < 400 ||
        MediaQuery.textScalerOf(context).scale(16) > 20;
    if (compact) {
      final bn = Localizations.localeOf(context).languageCode == 'bn';
      return PopupMenuButton<String>(
        tooltip: bn ? 'ভাষা ও থিম' : 'Language & appearance',
        icon: const Icon(Icons.tune_rounded),
        onSelected: (value) async {
          if (value == 'en' || value == 'bn') {
            await AppLanguage.setLanguage(value);
          } else {
            await AppAppearance.setMode(ThemeMode.values.byName(value));
          }
        },
        itemBuilder: (_) => [
          CheckedPopupMenuItem(value: 'en', checked: !bn, child: const Text.raw('English')),
          CheckedPopupMenuItem(value: 'bn', checked: bn, child: const Text.raw('বাংলা')),
          const PopupMenuDivider(),
          for (final option in ThemeMode.values)
            CheckedPopupMenuItem(value: option.name, checked: mode == option, child: Text(switch(option) {
              ThemeMode.system => 'System Default',
              ThemeMode.light => 'Light',
              ThemeMode.dark => 'Dark',
            })),
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PopupMenuButton<String>(
          tooltip: UiTranslations.translate('Language'),
          initialValue: AppLanguage.locale.value.languageCode,
          icon: const Icon(Icons.language_rounded),
          onSelected: AppLanguage.setLanguage,
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'en', child: Text('English')),
            PopupMenuItem(value: 'bn', child: Text('Bengali')),
          ],
        ),
        PopupMenuButton<ThemeMode>(
          tooltip: UiTranslations.translate('Appearance'),
          initialValue: mode,
          icon: Icon(switch (mode) {
            ThemeMode.light => Icons.light_mode_outlined,
            ThemeMode.dark => Icons.dark_mode_outlined,
            ThemeMode.system => Icons.brightness_auto_outlined,
          }),
          onSelected: AppAppearance.setMode,
          itemBuilder: (context) => const [
            PopupMenuItem(value: ThemeMode.system, child: Text('System Default')),
            PopupMenuItem(value: ThemeMode.light, child: Text('Light')),
            PopupMenuItem(value: ThemeMode.dark, child: Text('Dark')),
          ],
        ),
      ],
    );
  }
}
