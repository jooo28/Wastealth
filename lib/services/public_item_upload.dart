import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../core/release/online_mutation.dart';
import '../core/release/supabase_public_config.dart';
import '../core/widgets/item_photo.dart';

/// A photo upload that failed for a reason the student can act on.
/// [message] is English; screens translate it through UiTranslations.
class PublicUploadException implements Exception {
  const PublicUploadException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Item photos for listings, lending, swap and campus posts.
///
/// Every upload goes through the protected `public-item-upload` Supabase Edge
/// Function: it checks the Firebase ID token, a recent sign-in and an approved
/// student verification, applies per-student and project quotas, sniffs the
/// image type and performs a server-signed Cloudinary upload. The Cloudinary
/// API secret never reaches the app, and no unsigned upload preset is used.
/// `firestore.rules` (trustedPhoto) accepts only the URLs this path produces.
///
/// Identity proofs use StudentProofStorage instead, with a private bucket.
class PublicItemUpload {
  static const _base = String.fromEnvironment('SUPABASE_URL');
  static const _key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const maxBytes = 8 * 1024 * 1024;

  /// True when this build carries the public Supabase configuration needed
  /// for photo uploads.
  static bool get configured =>
      SupabasePublicConfig.projectUrl(_base) != null &&
      SupabasePublicConfig.isPublicKey(_key);

  /// Maps the Edge Function's status and `code` to a student-facing message.
  static String messageFor(int status, String? code) {
    switch (code) {
      case 'quota_exceeded':
        return 'Photo upload limit reached. Try again tomorrow.';
      case 'recent_auth_required':
      case 'invalid_auth':
        return 'Please sign in again, then retry the photo upload.';
      case 'student_not_approved':
        return 'Photo uploads need an approved student verification.';
      case 'invalid_size':
        return 'Invalid photo size.';
      case 'unsupported_image':
        return 'Use a JPEG, PNG or WebP photo.';
      case 'not_configured':
        return 'Photo uploads are not available right now. Please try again later.';
    }
    if (status == 429) return 'Photo upload limit reached. Try again tomorrow.';
    return 'Photo upload failed. Please try again.';
  }

  static Future<String> upload(XFile image, String account) async {
    OnlineMutation.requireAccount(account, FirebaseAuth.instance.currentUser?.uid);
    final size = await image.length();
    if (size < 12 || size > maxBytes) throw const PublicUploadException('Invalid photo size.');
    final base = SupabasePublicConfig.projectUrl(_base);
    if (base == null || !SupabasePublicConfig.isPublicKey(_key)) {
      throw const PublicUploadException(
          'Photo uploads are not available right now. Please try again later.');
    }
    // Bytes work on Android and the web (file paths need dart:io).
    final bytes = await image.readAsBytes();
    if (bytes.length < 12 || bytes.length > maxBytes) {
      throw const PublicUploadException('Invalid photo size.');
    }
    OnlineMutation.requireAccount(account, FirebaseAuth.instance.currentUser?.uid);
    final token = await FirebaseAuth.instance.currentUser!.getIdToken(true);
    OnlineMutation.requireAccount(account, FirebaseAuth.instance.currentUser?.uid);
    if (token == null) {
      throw const PublicUploadException('Please sign in again, then retry the photo upload.');
    }
    final client = http.Client();
    try {
      final request = http.Request('POST', base.replace(path: '/functions/v1/public-item-upload'))
        ..followRedirects = false
        ..headers.addAll({
          'Authorization': 'Bearer $token',
          'apikey': _key,
          'Content-Type': 'application/octet-stream',
        })
        ..bodyBytes = bytes;
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 75));
      OnlineMutation.requireAccount(account, FirebaseAuth.instance.currentUser?.uid);
      Object? data;
      try {
        data = jsonDecode(response.body);
      } catch (_) {
        data = null;
      }
      final code = data is Map && data['code'] is String ? data['code'] as String : null;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw PublicUploadException(messageFor(response.statusCode, code));
      }
      final url = data is Map ? data['url'] : null;
      if (!ItemPhoto.isPublicUrl(url)) {
        throw const PublicUploadException('Photo upload failed. Please try again.');
      }
      return url as String;
    } finally {
      client.close();
    }
  }
}
