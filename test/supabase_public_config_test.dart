import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:waste2wealth/core/release/supabase_public_config.dart';

String _jwt(Map<String, Object?> claims) {
  String part(Object v) => base64Url.encode(utf8.encode(jsonEncode(v))).replaceAll('=', '');
  return '${part({'alg': 'HS256'})}.${part(claims)}.signature';
}

void main() {
  test('only publishable or anon keys are accepted in the client', () {
    expect(SupabasePublicConfig.isPublicKey('sb_publishable_abc123'), isTrue);
    expect(SupabasePublicConfig.isPublicKey(_jwt({'role': 'anon', 'ref': 'x'})), isTrue);
    expect(SupabasePublicConfig.isPublicKey(_jwt({'role': 'service_role', 'ref': 'x'})), isFalse);
    expect(SupabasePublicConfig.isPublicKey(_jwt({'role': 'authenticated'})), isFalse);
    expect(SupabasePublicConfig.isPublicKey('sb_secret_abc123'), isFalse);
    expect(SupabasePublicConfig.isPublicKey(''), isFalse);
    expect(SupabasePublicConfig.isPublicKey('not.a.jwt'), isFalse);
  });

  test('project URL must be a bare https supabase.co origin', () {
    expect(SupabasePublicConfig.projectUrl('https://abcd1234.supabase.co'), isNotNull);
    expect(SupabasePublicConfig.projectUrl('https://abcd1234.supabase.co/'), isNotNull);
    for (final bad in [
      '', 'http://abcd.supabase.co', 'https://evil.example', 'https://abcd.supabase.co.evil.example',
      'https://abcd.supabase.co:8443', 'https://abcd.supabase.co/functions', 'https://u:p@abcd.supabase.co',
      'https://abcd.supabase.co?x=1', 'https://abcd.supabase.co#f',
    ]) {
      expect(SupabasePublicConfig.projectUrl(bad), isNull, reason: bad);
    }
  });
}
