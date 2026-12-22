import 'package:shared_preferences/shared_preferences.dart';

/// Only route IDs are persisted. Never store transaction data or credentials.
class LocalWorkspacePreferences {
  LocalWorkspacePreferences(this.uid);
  final String uid;
  String get _prefix => 'wastealth.workspace.v1.$uid.';
  static Future<void> _queue = Future<void>.value();
  static bool validId(String value) => RegExp(r'^[a-zA-Z0-9-]{1,40}$').hasMatch(value);
  static String? parseId(String? value) => value != null && validId(value) ? value : null;

  Future<String?> recentSpace() async {
    await _queue;
    try {
      return parseId((await SharedPreferences.getInstance()).getString('${_prefix}recent'));
    } catch (_) { return null; }
  }

  Future<String?> recentAction(String space) async {
    if (!validId(space)) return null;
    await _queue;
    try {
      return parseId((await SharedPreferences.getInstance()).getString('${_prefix}action.$space'));
    } catch (_) { return null; }
  }

  Future<void> remember(String space, {String? action}) async {
    if (!validId(space) || (action != null && !validId(action))) return;
    _queue = _queue.then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('${_prefix}recent', space);
        if (action != null) await prefs.setString('${_prefix}action.$space', action);
      } catch (_) { /* Navigation must work even if preferences are unavailable. */ }
    });
    await _queue;
  }

  Future<List<String>> pins() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getStringList('${_prefix}pins') ?? [];
      return raw.where(validId).toSet().take(11).toList();
    } catch (_) { return []; }
  }

  Future<bool> setPins(List<String> ids) async {
    try {
      return await (await SharedPreferences.getInstance()).setStringList('${_prefix}pins', ids.where(validId).toSet().take(11).toList());
    } catch (_) { return false; }
  }
}
