import 'dart:convert';

/// Client-side guard for the Supabase configuration that is compiled into the
/// app with `--dart-define`. Only a publishable (`sb_publishable_…`) or legacy
/// `anon` JWT key may ever be used by Flutter code; a `service_role` key or
/// any other JWT is rejected so it can never be sent from a device or browser.
class SupabasePublicConfig {
  const SupabasePublicConfig._();

  static bool isPublicKey(String key) {
    if (key.startsWith('sb_publishable_')) return true;
    if (key.startsWith('sb_secret_')) return false;
    try {
      final parts = key.split('.');
      if (parts.length != 3) return false;
      final claims = jsonDecode(
          utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      return claims is Map && claims['role'] == 'anon';
    } catch (_) {
      return false;
    }
  }

  /// Accepts only `https://<ref>.supabase.co` with no path, port, query,
  /// fragment or credentials.
  static Uri? projectUrl(String value) {
    final base = Uri.tryParse(value);
    if (base == null || base.scheme != 'https' ||
        !RegExp(r'^[a-z0-9]+\.supabase\.co$').hasMatch(base.host) ||
        base.userInfo.isNotEmpty || base.hasPort ||
        (base.path.isNotEmpty && base.path != '/') ||
        base.hasQuery || base.hasFragment) {
      return null;
    }
    return base;
  }
}
