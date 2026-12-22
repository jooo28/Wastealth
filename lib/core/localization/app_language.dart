import 'package:flutter/material.dart';

import 'package:shared_preferences/shared_preferences.dart';

/// App-wide, persisted language preference. English is the default.
class AppLanguage {
  AppLanguage._();
  static final ValueNotifier<Locale> locale = ValueNotifier(const Locale('en'));
  static const String _key = 'wastealth_language';
  static Future<void> _saveQueue = Future<void>.value();

  static Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_key);
      locale.value = Locale(code == 'bn' ? 'bn' : 'en');
    } catch (error) {
      // A native shared_preferences mismatch must not block app startup.
      // Language falls back to English until the Android plugin is repaired.
      debugPrint('Language preference unavailable: $error');
      locale.value = const Locale('en');
    }
  }

  static Future<void> setLanguage(String code) async {
    if (code != 'bn' && code != 'en') return;
    locale.value = Locale(code);
    _saveQueue = _saveQueue.then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_key, locale.value.languageCode);
      } catch (error) {
        debugPrint('Could not persist language preference: $error');
      }
    });
    await _saveQueue;
  }

  static bool get isBangla => locale.value.languageCode == 'bn';
}
