import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../core/release/supabase_public_config.dart';

/// Only public endpoint configuration is embedded in the app. Firebase ID
/// tokens authenticate requests; Supabase service credentials stay server-side.
class StudentProofStorage {
  static const _url = String.fromEnvironment('SUPABASE_URL');
  static const _key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static Future<String> upload(User user, String submission, Uint8List bytes) async {
    final base = SupabasePublicConfig.projectUrl(_url);
    if (base == null || !SupabasePublicConfig.isPublicKey(_key)) {
      throw StateError('Student proof storage is not configured.');
    }
    if (!RegExp(r'^[A-Za-z0-9]{20}$').hasMatch(submission)) {
      throw StateError('Invalid submission ID.');
    }
    final token = await user.getIdToken(true);
    if (token == null || FirebaseAuth.instance.currentUser?.uid != user.uid) {
      throw StateError('Please sign in again.');
    }
    final response = await http.post(
      base.replace(path: '/functions/v1/student-proof-upload'),
      headers: {
        'Authorization': 'Bearer $token',
        'apikey': _key,
        'Content-Type': 'image/jpeg',
        'x-submission-id': submission,
      },
      body: bytes,
    ).timeout(const Duration(seconds: 45));
    if (response.statusCode != 201) {
      throw StateError(response.statusCode == 429
          ? 'Upload limit reached. Try later or contact support.'
          : 'Private ID upload failed (${response.statusCode}).');
    }
    final expected = 'student_id_proofs/${user.uid}/$submission.jpg';
    final data = jsonDecode(response.body);
    if (data is! Map || data['proofPath'] != expected ||
        FirebaseAuth.instance.currentUser?.uid != user.uid) {
      throw StateError('Unexpected upload response.');
    }
    return expected;
  }
}
