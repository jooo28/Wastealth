import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local, opt-in protection of a saved Firebase session on Android 11+.
/// This is not Firebase sign-in or reauthentication; no biometric data stored.
class DeviceUnlock {
  static const channel = MethodChannel('wastealth/device_unlock_v1');
  static bool get supportedPlatform => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  static String? preferenceKey(String uid) => RegExp(r'^[A-Za-z0-9_-]{1,128}$').hasMatch(uid)
      ? 'wastealth.device-unlock.v1.$uid' : null;
  static Future<bool> isEnabled(String uid) async {
    final key = preferenceKey(uid);
    if (key == null || !supportedPlatform) return false;
    return (await SharedPreferences.getInstance()).getBool(key) ?? false;
  }
  static Future<bool> available() async {
    if (!supportedPlatform) return false;
    try { return await channel.invokeMethod<bool>('available') == true; } catch (_) { return false; }
  }
  static Future<bool> authenticate({bool bangla = false}) async {
    if (!supportedPlatform) return false;
    try { return await channel.invokeMethod<bool>('authenticate', {'bangla': bangla}) == true; } catch (_) { return false; }
  }
  static Future<bool> setEnabled(String uid, bool enabled) async {
    final key = preferenceKey(uid);
    if (key == null || !supportedPlatform) return false;
    return (await SharedPreferences.getInstance()).setBool(key, enabled);
  }
}
