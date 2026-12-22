import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Best-effort client signal. Firestore writes always finish before this call.
/// Worker independently verifies Firebase identity and persisted event data.
class NotificationEventService {
  static const String _endpoint = String.fromEnvironment('NOTIFICATION_WORKER_URL');

  static Future<void> send({
    required String kind,
    required String documentId,
    String? status,
  }) async {
    if (_endpoint.isEmpty) return; // Set at build time after deploying Worker.
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final token = await user.getIdToken();
      if (token == null) return;
      final response = await http.post(
        Uri.parse(_endpoint),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({
          'kind': kind,
          'documentId': documentId,
          'status': ?status,
        }),
      ).timeout(const Duration(seconds: 8));
      if (response.statusCode >= 400) {
        debugPrint('Notification event rejected: ${response.statusCode}');
      }
    } catch (error) {
      debugPrint('Notification event deferred/unavailable: $error');
    }
  }
}
